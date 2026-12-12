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
    KeyCode = { LeftShift = "LeftShift", RightShift = "RightShift", W = "W", A = "A", S = "S", D = "D", Q = "Q", E = "E", Space = "Space", LeftControl = "Ctrl" },
    CameraType = { Scriptable = "Scriptable" },
    ContextActionResult = { Pass = "Pass", Sink = "Sink" },
    UserInputState = { Begin = "Begin", End = "End", Cancel = "Cancel" },
    ContextActionPriority = { High = { Value = 3000 } },
    RenderPriority = { Camera = { Value = 200 }, Last = { Value = 2000 } },
    MouseBehavior = { Default = "Default", LockCurrentPosition = "Locked" },
    UserInputType = { MouseButton2 = "RMB", MouseMovement = "Move" },
}
local heldKeys = {}
local pre = signal()
Vector3 = { new = function(x,y,z) return { X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z) } end }
Vector3.zero = Vector3.new(0,0,0)
local input = {
    IsKeyDown = function(_, code) return heldKeys[code] == true end,
    TextBoxFocused = signal(),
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
local human = { Parent = true, Health = 100, Move = function(self, direction, relative) self.lastMove = direction self.relative = relative end }
local player = { Character = { FindFirstChildOfClass = function() return human end }, CharacterRemoving = signal() }
local services = {
    UserInputService = input, Players = { LocalPlayer = player },
    Workspace = { CurrentCamera = camera },
    ContextActionService = {
        BindActionAtPriority = function(_, name, fn) actions[name] = fn end,
        UnbindAction = function(_, name) actions[name] = nil end,
    },
    RunService = {
        PreSimulation = pre,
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

assert(loadfile("src/Features/FreeCam.lua"))()(context)
heldKeys.W = true
controls.FreeCamKey.callback()
assert(actions.B0Xaz_FreeCamMovement(nil, "Begin", { KeyCode = "W" }) == "Pass",
    "free cam must not swallow walking input")
assert(actions.B0Xaz_FreeCamMovement(nil, "End", { KeyCode = "W" }) == "Pass",
    "walking releases must reach the default controller")
pre:Fire()
assert(human.lastMove.Magnitude == 0, "avatar remains still in free cam")
controls.FreeCamKey.callback()
pre:Fire()
assert(human.lastMove.Z == -1 and human.relative, "uninterrupted held W resumes walking")
heldKeys.W = false
pre:Fire()
assert(human.lastMove.Magnitude == 0 and not renders.B0Xaz_FreeCamWalkHandoff)
cleanup()
flushRelease()
print("PASS: free cam uninterrupted held-key walking handoff")
