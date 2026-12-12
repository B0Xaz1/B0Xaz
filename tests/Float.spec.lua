-- Mock Float constraint/input lifecycle tests; not a Roblox physics test.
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
Vector3 = { new = function(x, y, z) return { X = x, Y = y, Z = z } end }
math.clamp = function(v, lo, hi) return math.max(lo, math.min(hi, v)) end
Enum = {
    KeyCode = { LeftShift = "LeftShift", RightShift = "RightShift", Q = "Q", E = "E" }, UserInputState = { Begin = "Begin", End = "End", Change = "Change" },
    ContextActionResult = { Sink = "Sink" }, ContextActionPriority = { High = { Value = 3000 } },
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
local pre = signal()
local shift = false
local input = { IsKeyDown = function(_, key) return shift and key == "LeftShift" end, WindowFocusReleased = signal(), TextBoxFocused = signal(), GetFocusedTextBox = function() return nil end }
local root = { Position = Vector3.new(0, 10, 0), AssemblyLinearVelocity = Vector3.new(4, -30, 5), CFrame = {}, Size = {} }
local human = { RootPart = root, Health = 100, Sit = false }
local character = { FindFirstChildOfClass = function() return human end }
local player = { Character = character, CharacterRemoving = signal() }
local action, cleanup
local obstacle = false
local services = {
    Players = { LocalPlayer = player }, UserInputService = input, RunService = { PreSimulation = pre },
    Workspace = { Blockcast = function() return obstacle and {} or nil end },
    ContextActionService = {
        BindActionAtPriority = function(_, _, fn) action = fn end,
        UnbindAction = function() action = nil end,
    },
}
game = { GetService = function(_, name) return services[name] end }
local toggle = { value = false, GetValue = function(self) return self.value end, SetCallback = function(self, fn) self.callback = fn end }
local context = { Controls = { Movement = { Float = toggle } }, UI = { OnDestroy = function(_, fn) cleanup = fn end } }
assert(loadfile("src/Features/Float.lua"))()(context)
assert(#instances == 0)
toggle.value = true
toggle.callback(true)
local align = instances[#instances]
assert(align.ClassName == "AlignPosition" and align.Position.Y == 10)
assert(align.MaxAxesForce.X == 0 and align.MaxAxesForce.Z == 0 and align.MaxAxesForce.Y > 0)
assert(root.AssemblyLinearVelocity.Y == 0 and root.AssemblyLinearVelocity.X == 4)
action(nil, "Begin", { KeyCode = "E" })
pre:Fire(0.05)
assert(align.Position.Y == 11, "E raises target")
action(nil, "End", { KeyCode = "E" })
pre:Fire(0.05)
assert(align.Position.Y == 11, "release holds height")
action(nil, "Begin", { KeyCode = "Q" })
pre:Fire(0.05)
assert(align.Position.Y == 10, "Q lowers target")
obstacle = true
pre:Fire(0.05)
assert(align.Position.Y == root.Position.Y, "obstacle stops target")
input.WindowFocusReleased:Fire()
context.FreeCamActive = true
pre:Fire(0.05)
assert(not align.Parent and not action, "free cam suspends float")
context.FreeCamActive = false
pre:Fire(0.05)
assert(action, "float resumes after free cam")
align = instances[#instances]
toggle.value = false
toggle.callback(false)
assert(not action and not align.Parent)
toggle.value = true
toggle.callback(true)
align = instances[#instances]
cleanup()
assert(not action and not align.Parent)
local count = #instances
pre:Fire(0.05)
assert(#instances == count, "unload disconnects simulation handler")
print("PASS: float height target, vertical force, input, collision, free cam suspension, and cleanup")
