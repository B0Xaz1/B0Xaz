-- Verify ESP presentation without creating overlays or behavior callbacks.
local sections = {}
local section = {}
for _, kind in ipairs({ "Toggle", "Slider", "ColorPicker", "Label" }) do
    section["Add" .. kind] = function(self, config)
        assert(config.Callback == nil, "Presentation must not own rendering callbacks")
        return { Kind = kind, Config = config, Section = self.title }
    end
end
local tab = { AddSection = function(_, title, config)
    sections[title] = config.Column
    return setmetatable({ title = title }, { __index = section })
end }
Color3 = { fromRGB = function(r, g, b) return { r, g, b } end }
local context = { Tabs = {}, Window = { AddTab = function(_, name) assert(name == "Visuals") return tab end } }
assert(loadfile("src/Tabs/Visuals.lua"))()(context)
assert(context.Tabs.Visuals == tab)
local c = context.Controls.Visuals
local count = 0
for _ in pairs(c) do count = count + 1 end
assert(count == 13)
assert(not c.ESP.Config.Default)
for _, name in ipairs({ "Boxes", "Corners", "Name", "Health", "Distance", "Highlight" }) do
    assert(c[name].Kind == "Toggle" and not c[name].Config.Default)
    assert(c[name].Section == "ESP Elements")
end
assert(c.ESPRange.Config.Min == 0 and c.ESPRange.Config.Max == 5000)
assert(c.ExcludeTeam.Config.Default and c.ExcludeFriends.Config.Default)
assert(c.ESPColor.Kind == "ColorPicker" and c.HighlightColor.Kind == "ColorPicker")
assert(c.ESPColor ~= c.HighlightColor)
assert(sections.ESP == 1 and sections["ESP Elements"] == 2)
print("PASS: Visuals ESP controls, defaults, color pickers, grouping, and no callbacks")

assert(not c.UseTeamColors.Config.Default)
