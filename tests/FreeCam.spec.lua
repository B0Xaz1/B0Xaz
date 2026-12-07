-- Mock lifecycle tests; camera movement/physics must be tested in Roblox.
local function signal()
    local self = { entries = {} }
    function self:Connect(fn)
        local entry = { fn = fn, live = true }
        table.insert(self.entries, entry)
        return { Disconnect = function() entry.live = false end }
    end
    function self:Fire(...)
        for _, entry in ipairs(self.entries) do
            if entry.live then entry.fn(...) end
        end
    end
    return self
end
local function control(value)
    return {
        value = value,
        GetValue = function(self) return self.value end,
        SetCallback = function(self, fn) self.callback = fn end,
    }
end
Enum = {
    KeyCode = { W = "W", A = "A", S = "S", D = "D", Q = "Q", E = "E", Space = "Space", LeftControl = "Ctrl" },
    CameraType = { Scriptable = "Scriptable" },
    ContextActionPriority = { High = { Value = 3000 } },
    RenderPriority = { Camera = { Value = 200 }, Last = { Value = 2000 } },
    MouseBehavior = { Default = "Default", LockCurrentPosition = "Locked" },
    UserInputType = { MouseButton2 = "RMB", MouseMovement = "Move" },
}
local input = {
    InputBegan = signal(), InputEnded = signal(), InputChanged = signal(),
    WindowFocusReleased = signal(), MouseBehavior = "Default", MouseIconEnabled = true,
    GetFocusedTextBox = function() return nil end,
}
local renders, actions = {}, {}
local function flushRelease()
    for _ = 1, 3 do
        local fn = renders.B0Xaz_FreeCamMouseRelease
        if fn then fn() end
    end
end
local frame = { Position = {}, ToOrientation = function() return 0, 0, 0 end }
local camera = { CFrame = frame, Focus = {}, CameraType = "Custom", CameraSubject = { Parent = true } }
local player = { Character = {}, CharacterRemoving = signal() }
local services = {
    UserInputService = input, Players = { LocalPlayer = player },
    Workspace = { CurrentCamera = camera },
    ContextActionService = {
        BindActionAtPriority = function(_, name, fn) actions[name] = fn end,
        UnbindAction = function(_, name) actions[name] = nil end,
    },
    RunService = {
        BindToRenderStep = function(_, name, _, fn) renders[name] = fn end,
        UnbindFromRenderStep = function(_, name) renders[name] = nil end,
    },
}
game = { GetService = function(_, name) return services[name] end }
local controls = { FreeCam = control(false), FreeCamKey = control("F6"), FreeCamSpeed = control(50) }
local cleanup
local context = { Controls = { Movement = controls }, UI = { OnDestroy = function(_, fn) cleanup = fn end } }
assert(loadfile("src/Features/FreeCam.lua"))()(context)
controls.FreeCamKey.callback()
assert(not context.FreeCamActive and camera.CameraType == "Custom", "disabled key is inert")
controls.FreeCam.value = true
controls.FreeCam.callback(true)
assert(not context.FreeCamActive, "enable switch alone does not enter")
controls.FreeCamKey.callback()
assert(context.FreeCamActive and camera.CameraType == "Scriptable")
assert(next(renders) and next(actions), "active camera captures movement")
controls.FreeCamKey.callback()
assert(not context.FreeCamActive and camera.CameraType == "Custom")
flushRelease()
assert(camera.CFrame == frame and next(renders) == nil and next(actions) == nil)
assert(controls.FreeCam.value, "key leaves enable switch unchanged")
controls.FreeCamKey.callback()
controls.FreeCam.value = false
controls.FreeCam.callback(false)
assert(not context.FreeCamActive and camera.CameraType == "Custom")
controls.FreeCam.value = true
controls.FreeCamKey.callback()
input.WindowFocusReleased:Fire()
assert(not context.FreeCamActive)
controls.FreeCamKey.callback()
player.CharacterRemoving:Fire()
assert(not context.FreeCamActive)
controls.FreeCamKey.callback()
cleanup()
flushRelease()
assert(not context.FreeCamActive and camera.CameraType == "Custom")
assert(next(renders) == nil and next(actions) == nil)
print("PASS: free cam enable gate, key toggling, disable, focus loss, respawn, and cleanup")

-- Exit while holding RMB, then emulate a camera script relocking on release.
-- This setup uses a fresh instance because cleanup disconnected the old one.
assert(loadfile("src/Features/FreeCam.lua"))()(context)
input.MouseBehavior = "Locked"
controls.FreeCamKey.callback()
input.InputBegan:Fire({ UserInputType = "RMB" }, false)
controls.FreeCamKey.callback()
assert(input.MouseBehavior == "Default" and input.MouseIconEnabled)
input.MouseBehavior = "Locked"
flushRelease()
assert(input.MouseBehavior == "Default", "post-camera release overrides stale lock")
input.MouseBehavior = "Locked"
input.InputEnded:Fire({ UserInputType = "RMB" })
flushRelease()
assert(input.MouseBehavior == "Default", "RMB released after exit is also unlocked")
cleanup()
print("PASS: free cam exit mouse unlock and late RMB release")
