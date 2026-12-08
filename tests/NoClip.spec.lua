-- Mock collision scope, switching, and restoration regression tests.
local function signal()
    local handlers = {}
    return {
        Connect = function(_, fn)
            local entry = { fn = fn, live = true }
            handlers[#handlers + 1] = entry
            return { Disconnect = function() entry.live = false end }
        end,
        Fire = function(_, ...)
            for _, entry in ipairs(handlers) do if entry.live then entry.fn(...) end end
        end,
    }
end
local function control(value)
    return { value = value, GetValue = function(self) return self.value end,
        SetCallback = function(self, fn) self.callback = fn end }
end
local world = {}
local function part(collide)
    return { CanCollide = collide, Parent = world, IsA = function(_, class) return class == "BasePart" end }
end
local body, accessory, ghost, wall, floor = part(true), part(true), part(false), part(true), part(true)
local human = { Health = 100, RootPart = { Position = {} } }
local character = {
    FindFirstChildOfClass = function() return human end,
    GetDescendants = function() return { body, accessory, ghost } end,
}
local player = { Character = character, CharacterRemoving = signal() }
local near = { wall, floor }
world.GetPartBoundsInRadius = function() return near end
local pre = signal()
local services = { Workspace = world, Players = { LocalPlayer = player, GetPlayers = function() return { player } end }, RunService = { PreSimulation = pre } }
game = { GetService = function(_, name) return services[name] end }
OverlapParams = { new = function() return {} end }
Enum = { RaycastFilterType = { Exclude = 1 } }
local controls = { NoClip = control(false), NoClipMode = control("Player Collisions") }
local cleanup
assert(loadfile("src/Features/NoClip.lua"))()({ Controls = { Movement = controls }, UI = { OnDestroy = function(_, fn) cleanup = fn end } })
pre:Fire()
assert(body.CanCollide)
controls.NoClip.value = true
controls.NoClip.callback(true)
assert(not body.CanCollide and not accessory.CanCollide and not ghost.CanCollide and wall.CanCollide)
body.CanCollide = true
pre:Fire()
assert(not body.CanCollide, "collision reapplied before physics")
controls.NoClipMode.value = "Part Collisions"
controls.NoClipMode.callback()
assert(body.CanCollide and accessory.CanCollide and not ghost.CanCollide)
assert(not wall.CanCollide and not floor.CanCollide)
near = { wall }
pre:Fire()
assert(floor.CanCollide and not wall.CanCollide, "distant parts restored")
controls.NoClip.value = false
controls.NoClip.callback(false)
assert(wall.CanCollide)
controls.NoClip.value = true
controls.NoClip.callback(true)
player.CharacterRemoving:Fire()
assert(wall.CanCollide)
pre:Fire()
cleanup()
assert(wall.CanCollide)
pre:Fire()
assert(wall.CanCollide, "unload disconnects collision updater")
print("PASS: noclip modes, scope, switching, distant restoration, respawn cleanup, and unload")
