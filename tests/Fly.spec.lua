-- Mock Fly lifecycle and movement-vector tests; not a Roblox physics test.
local function signal()
    local self = { entries = {} }
    function self:Connect(fn)
        local entry = { fn = fn, live = true }
        table.insert(self.entries, entry)
        return { Disconnect = function() entry.live = false end }
    end
    function self:Fire(...)
        for _, entry in ipairs(self.entries) do if entry.live then entry.fn(...) end end
    end
    return self
end
local vector = {}
vector.__index = function(self, key)
    local m = math.sqrt(self.X^2 + self.Y^2 + self.Z^2)
    if key == "Magnitude" then return m end
    if key == "Unit" then return Vector3.new(self.X/m, self.Y/m, self.Z/m) end
end
vector.__mul = function(v, scale) return Vector3.new(v.X*scale, v.Y*scale, v.Z*scale) end
Vector3 = { new = function(x, y, z) return setmetatable({ X=x, Y=y, Z=z }, vector) end }
Vector3.zero = Vector3.new(0, 0, 0)
CFrame = { lookAt = function(_, direction) return direction end }
math.clamp = function(v, lo, hi) return math.max(lo, math.min(hi, v)) end
Enum = {
    KeyCode = { LeftShift = "LeftShift", RightShift = "RightShift", W = "W", A = "A", S = "S", D = "D", Q = "Q", E = "E", Space = "Space", LeftControl = "Ctrl" }, UserInputState = { Begin = "Begin", End = "End", Change = "Change" },
    UserInputType = { Touch = { Name = "Touch" } },
    ContextActionResult = { Sink = "Sink", Pass = "Pass" }, ContextActionPriority = { High = { Value = 3000 } },
    PositionAlignmentMode = { OneAttachment = 1 }, ForceLimitMode = { PerAxis = 1 },
    ActuatorRelativeTo = { World = 1 }, RaycastFilterType = { Exclude = 1 },
}
RaycastParams = { new = function() return {} end }
local instances = {}
Instance = { new = function(class)
    local obj = { ClassName = class, Destroy = function(self) self.Parent = nil end }
    table.insert(instances, obj)
    return obj
end }

Enum.VelocityConstraintMode = { Vector = 1 }
Enum.OrientationAlignmentMode = { OneAttachment = 1 }
Enum.HumanoidStateType = { GettingUp = 1 }
Enum.RenderPriority = { Character = { Value = 300 }, Last = { Value = 2000 } }
local renders = {}
local pre = signal()
local heldKeys = {}
local input = { IsKeyDown = function(_, code) return heldKeys[code] == true end, WindowFocusReleased = signal(), TextBoxFocused = signal(), GetFocusedTextBox = function() return nil end, GetLastInputType = function() return { Name = "Keyboard" } end }
local root = { Parent = true, Position = Vector3.new(0, 50, 0), CFrame = { LookVector = Vector3.new(0,0,-1) } }
local human = { Parent = true, RootPart = root, Health = 100, Sit = false, PlatformStand = false, AutoRotate = true, MoveDirection = Vector3.zero, ChangeState = function() end, Move = function(self, direction, relative) self.lastMove = direction self.relative = relative end }
local player = { Character = { FindFirstChildOfClass = function() return human end }, CharacterRemoving = signal() }
local action, cleanup
local camera = { CFrame = { LookVector = Vector3.new(0,0,-1), ToOrientation = function() return 0,0,0 end } }
local services = {
    Workspace = { CurrentCamera = camera },
    Players = { LocalPlayer = player }, UserInputService = input, RunService = { PreSimulation = pre,
        BindToRenderStep = function(_, name, _, fn) renders[name] = fn end,
        UnbindFromRenderStep = function(_, name) renders[name] = nil end,
    },
    ContextActionService = {
        BindActionAtPriority = function(_, _, fn)
            action = function(name, state, event)
                if state == "Begin" then heldKeys[event.KeyCode] = true end
                if state == "End" then heldKeys[event.KeyCode] = false end
                return fn(name, state, event)
            end
        end,
        UnbindAction = function() action = nil end,
    },
}
game = { GetService = function(_, name) return services[name] end }
local function control(value)
    return { value = value, GetValue = function(self) return self.value end, SetCallback = function(self, fn) self.callback = fn end }
end
local controls = { Fly = control(false), FlyKey = control("F"), FlySpeed = control(50) }
local context = { Controls = { Movement = controls }, UI = { OnDestroy = function(_, fn) cleanup = fn end } }
assert(loadfile("src/Features/Fly.lua"))()(context)
controls.FlyKey.callback()
assert(not context.FlyActive and #instances == 0)
controls.Fly.value = true
controls.Fly.callback(true)
assert(not context.FlyActive, "enable alone does not fly")
controls.FlyKey.callback()
assert(context.FlyActive and human.PlatformStand and not human.AutoRotate)
local velocity = instances[2]
assert(velocity.VectorVelocity.Magnitude == 0, "idle hovers")
assert(action(nil, "Begin", { KeyCode = "D" }) == "Pass", "WASD reaches walking controller")
pre:Fire()
assert(velocity.VectorVelocity.X == 50)
heldKeys.LeftShift = true
pre:Fire()
assert(velocity.VectorVelocity.X == 100, "Fly Shift adds 50")
heldKeys.LeftShift = false
pre:Fire()
assert(velocity.VectorVelocity.X == 50, "Fly release restores base")
action(nil, "Begin", { KeyCode = "E" })
pre:Fire()
assert(velocity.VectorVelocity.Y > 0 and math.abs(velocity.VectorVelocity.Magnitude - 50) < 0.001)
controls.FlySpeed.value = 100
pre:Fire()
assert(math.abs(velocity.VectorVelocity.Magnitude - 100) < 0.001, "speed updates live")
action(nil, "End", { KeyCode = "E" })
pre:Fire()
assert(velocity.VectorVelocity.Y == 0)
-- Forward movement follows camera pitch; pure looking while idle does not move.
human.MoveDirection = Vector3.zero -- regression: input must work with no Humanoid movement
action(nil, "End", { KeyCode = "D" })
action(nil, "Begin", { KeyCode = "W" })
camera.CFrame.LookVector = Vector3.new(0, 0.6, -0.8)
pre:Fire()
assert(velocity.VectorVelocity.Y > 0, "look up + forward ascends")
camera.CFrame.LookVector = Vector3.new(0, -0.6, -0.8)
pre:Fire()
assert(velocity.VectorVelocity.Y < 0, "look down + forward descends")
action(nil, "End", { KeyCode = "W" })
action(nil, "Begin", { KeyCode = "S" })
pre:Fire()
assert(velocity.VectorVelocity.Y > 0, "backward reverses pitched movement")
camera.CFrame.LookVector = Vector3.new(0, 1, 0)
action(nil, "End", { KeyCode = "S" })
action(nil, "Begin", { KeyCode = "W" })
pre:Fire()
assert(velocity.VectorVelocity.Y > 0, "vertical camera angle has stable fallback")
action(nil, "End", { KeyCode = "W" })
human.MoveDirection = Vector3.new(0, 0, -1) -- stale avatar input must not cause drift
root.Position = Vector3.new(2, 80, 4)
root.AssemblyLinearVelocity = Vector3.new(0, -20, 0)
pre:Fire()
local hover = instances[4]
assert(not velocity.Enabled and hover.Enabled and hover.Position.Y == 80, "idle holds current position")
assert(velocity.VectorVelocity.Magnitude == 0 and root.AssemblyLinearVelocity.Y == 0)
root.Position = Vector3.new(2, 79.9, 4)
pre:Fire()
assert(hover.Position.Y == 80, "hover target does not drift with avatar")
action(nil, "Begin", { KeyCode = "D" })
pre:Fire()
assert(not hover.Enabled, "movement releases position hold")
controls.FlyKey.callback()
assert(not context.FlyActive and not hover.Parent and controls.Fly.value and not velocity.Parent)
assert(not human.PlatformStand and human.AutoRotate and not action)
controls.FlyKey.callback()
context.FreeCamActive = true
pre:Fire()
assert(not context.FlyActive, "free cam stops fly")
context.FreeCamActive = false
pre:Fire()
assert(not context.FlyActive, "flight requires explicit reentry")
controls.FlyKey.callback()
controls.Fly.value = false
controls.Fly.callback(false)
assert(not context.FlyActive)
controls.Fly.value = true
controls.FlyKey.callback()
player.CharacterRemoving:Fire()
assert(not context.FlyActive and not human.PlatformStand)
controls.FlyKey.callback()
input.WindowFocusReleased:Fire()
assert(not context.FlyActive)
controls.FlyKey.callback()
cleanup()
assert(not context.FlyActive and not action and not human.PlatformStand and human.AutoRotate)
local count = #instances
pre:Fire()
assert(#instances == count)
print("PASS: fly enable gate, key toggling, movement, speed, vertical input, free cam, respawn, and cleanup")

-- Starting with a key already held must not require a second key press.
assert(loadfile("src/Features/Fly.lua"))()(context)
heldKeys = {}
heldKeys.W = true
camera.CFrame.LookVector = Vector3.new(0, 0.6, -0.8)
controls.FlyKey.callback()
local seededVelocity = instances[#instances - 2]
assert(seededVelocity.VectorVelocity.Y > 0, "held W seeds pitched flight")
assert(action(nil, "End", { KeyCode = "W" }) == "Pass", "W release reaches walking controller")
heldKeys.W = false
pre:Fire()
assert(seededVelocity.VectorVelocity.Magnitude == 0, "released key does not stick")
cleanup()
print("PASS: held-key entry and walking-input pass-through")

assert(loadfile("src/Features/Fly.lua"))()(context)
heldKeys = {}
heldKeys.W = true
controls.FlyKey.callback()
controls.FlyKey.callback()
assert(not context.FlyActive and renders.B0Xaz_FlyWalkHandoff, "exit installs walking handoff")
pre:Fire()
assert(human.lastMove.Z == -1, "continuous hold survives the first physics step after exit")
renders.B0Xaz_FlyWalkHandoff()
assert(human.lastMove.Z == -1 and human.relative, "held W continues camera-relative walking")
heldKeys.W = false
renders.B0Xaz_FlyWalkHandoff()
assert(not renders.B0Xaz_FlyWalkHandoff and human.lastMove.Magnitude == 0, "release ends handoff")
cleanup()
print("PASS: flight exit reapplies physically held walking input until release")
