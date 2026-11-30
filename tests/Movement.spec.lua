-- Run with a Lua 5.3-compatible interpreter from the repository root.
-- Mock-based lifecycle/state checks; not a Roblox physics simulation.
local function signal()
    local self = { listeners = {} }
    function self:Connect(fn)
        local entry = { fn = fn, connected = true }
        table.insert(self.listeners, entry)
        return { Disconnect = function() entry.connected = false end }
    end
    function self:Fire(...)
        for _, entry in ipairs(self.listeners) do
            if entry.connected then entry.fn(...) end
        end
    end
    return self
end
local function control(value)
    local self = { value = value }
    function self:GetValue() return self.value end
    function self:GetKey() return self.value end
    function self:SetCallback(fn) self.callback = fn end
    function self:Set(value)
        self.value = value
        if self.callback then self.callback(self.value) end
    end
    function self:Toggle() self:Set(not self.value) end
    return self
end
local input = {
    InputEnded = signal(), WindowFocusReleased = signal(),
    TextBoxFocused = signal(), JumpRequest = signal(),
    GetFocusedTextBox = function() return nil end,
}
local heartbeat = signal()
local world = { Gravity = 150 }
local function newHumanoid()
    return {
        Parent = true, Health = 100, WalkSpeed = 20, JumpPower = 40,
        UseJumpPower = false, MoveDirection = { Magnitude = 0 },
    }
end
local human = newHumanoid()
local player = { Character = { FindFirstChildOfClass = function() return human end } }
local services = {
    Players = { LocalPlayer = player }, UserInputService = input,
    RunService = { Heartbeat = heartbeat }, Workspace = world,
}
game = { GetService = function(_, name) return services[name] end }
local controls = {}
for name, value in pairs({
    WalkSpeed = 16, JumpPower = 50, Gravity = 196.2, Sprint = false,
    AutoSprint = false, SprintSpeed = 16, SprintMode = "Hold",
    SprintKey = "Shift", InfiniteJump = false, DashDistance = 20,
    Dash = false, DashKey = "X",
}) do controls[name] = control(value) end
local cleanup
local context = {
    Controls = { Movement = controls },
    UI = { OnDestroy = function(_, fn) cleanup = fn end },
}
assert(loadfile("src/Features/Movement.lua"))()(context)
assert(human.WalkSpeed == 16 and human.JumpPower == 50 and human.UseJumpPower)
assert(world.Gravity == 196.2)
controls.WalkSpeed:Set(30)
controls.Sprint:Set(true)
assert(human.WalkSpeed == 30, "enabled alone does not sprint")
controls.SprintKey.callback(controls.SprintKey)
assert(human.WalkSpeed == 46, "hold activates enabled sprint")
controls.AutoSprint:Set(true)
human.MoveDirection.Magnitude = 1
heartbeat:Fire(0.016)
assert(human.WalkSpeed == 46, "sprint must not stack")
controls.Sprint:Set(false)
assert(human.WalkSpeed == 30, "master switch also gates auto sprint")
controls.AutoSprint:Set(false)
controls.SprintKey.callback(controls.SprintKey)
assert(human.WalkSpeed == 30, "disabled sprint ignores key")
controls.Sprint:Set(true)
controls.SprintKey.callback(controls.SprintKey)
input.InputEnded:Fire({ KeyCode = "Shift" })
assert(human.WalkSpeed == 30, "release stops held sprint")
controls.SprintMode:Set("Toggle")
controls.SprintKey.callback(controls.SprintKey)
assert(controls.Sprint:GetValue() and human.WalkSpeed == 46)
controls.SprintKey.callback(controls.SprintKey)
assert(controls.Sprint:GetValue() and human.WalkSpeed == 30, "key leaves UI enabled")
controls.Sprint:Set(false)
local old = human
human = newHumanoid()
heartbeat:Fire(0.016)
assert(old.WalkSpeed == 20 and old.JumpPower == 40 and not old.UseJumpPower)
assert(human.WalkSpeed == 30 and human.JumpPower == 50)
cleanup()
assert(human.WalkSpeed == 20 and human.JumpPower == 40 and not human.UseJumpPower)
assert(world.Gravity == 150)
controls.WalkSpeed.value = 100
heartbeat:Fire(0.016)
assert(human.WalkSpeed == 20, "cleanup disconnects heartbeat")
print("PASS: defaults, sliders, sprint modes, no stacking, respawn, and cleanup")
