-- Presentation contract: all requested controls exist without behavior callbacks.
local controls, sections = {}, {}
local section = {}
for _, kind in ipairs({ "Toggle", "Slider", "Keybind", "Dropdown", "Label", "ColorPicker" }) do
    section["Add" .. kind] = function(self, config)
        assert(config.Callback == nil, "Presentation must not own backend callbacks")
        local obj = { Kind = kind, Config = config, Section = self.title, _paint = function() end }
        controls[#controls + 1] = obj
        return obj
    end
end
local tab = { AddSection = function(_, title, config)
    sections[title] = config.Column
    return setmetatable({ title = title }, { __index = section })
end }
Color3 = { fromRGB = function(r,g,b) return {r,g,b} end }
Enum = { KeyCode = { T = "T" }, UserInputType = { MouseButton2 = "RMB" } }
local context = { Tabs = {}, Window = { AddTab = function(_, name) assert(name == "Combat") return tab end } }
assert(loadfile("src/Tabs/Combat.lua"))()(context)
assert(context.Tabs.Combat == tab)
local count = 0
for _, control in pairs(context.Controls.Combat) do
    count = count + 1
    assert(control.Config.Name)
end
assert(count == 20, "expected 8 toggles, 7 sliders, 1 keybind, 3 dropdowns, and 1 color picker")
assert(context.Controls.Combat.PredictionX.Section == "Aiming")
assert(context.Controls.Combat.PredictionY.Section == "Aiming")
assert(sections.Aiming == 1 and sections.Targeting == 2)
print("PASS: Combat UI controls, grouping, and separation from backend")

assert(context.Controls.Combat.AimKey.MouseButton == "RMB")
assert(context.Controls.Combat.AimMode.Config.Default == "Hold")
assert(not context.Controls.Combat.Aimbot.Config.Default)

assert(context.Controls.Combat.AimMethod == nil, "removed aim method selector")

assert(not context.Controls.Combat.Triggerbot and not context.Controls.Combat.TriggerbotKey and not context.Controls.Combat.TriggerDelay)

assert(not context.Controls.Combat.ShowAimFOV.Config.Default)
assert(not context.Controls.Combat.TargetIndicator.Config.Default)

assert(context.Controls.Combat.AimFOV.Section == "Aim Visuals")
assert(context.Controls.Combat.FOVTransparency.Config.Default == 20)

assert(context.Controls.Combat.FOVThickness.Config.Min == 1 and context.Controls.Combat.FOVThickness.Config.Max == 10)
