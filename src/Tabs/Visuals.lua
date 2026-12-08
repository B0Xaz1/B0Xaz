-- Visuals presentation; rendering is connected by Features/ESP.lua.
return function(context)
    local tab = context.Window:AddTab("Visuals")
    context.Tabs.Visuals = tab
    context.Controls = context.Controls or {}
    local controls = {}
    context.Controls.Visuals = controls

    local esp = tab:AddSection("ESP", { Column = 1 })
    controls.ESP = esp:AddToggle({
        Name = "Enable ESP",
        Default = false,
    })
    controls.ESPRange = esp:AddSlider({
        Name = "ESP Range",
        Min = 0,
        Max = 5000,
        Default = 1000,
        Step = 10,
        Suffix = " studs",
    })
    controls.ExcludeTeam = esp:AddToggle({
        Name = "Exclude Team",
        Default = true,
    })
    controls.ExcludeFriends = esp:AddToggle({
        Name = "Exclude Friends",
        Default = true,
    })
    controls.UseTeamColors = esp:AddToggle({
        Name = "Use Team Colors",
        Default = false,
    })
    controls.ESPColor = esp:AddColorPicker({
        Name = "ESP Color",
        Default = Color3.fromRGB(140, 130, 255),
    })

    local elements = tab:AddSection("ESP Elements", { Column = 2 })
    elements:AddLabel({
        Text = "Child options for Enable ESP.",
        Style = "Dim",
    })
    controls.Boxes = elements:AddToggle({ Name = "Boxes", Default = false })
    controls.Corners = elements:AddToggle({ Name = "Corners", Default = false })
    controls.Name = elements:AddToggle({ Name = "Name", Default = false })
    controls.Health = elements:AddToggle({ Name = "Health", Default = false })
    controls.Distance = elements:AddToggle({ Name = "Distance", Default = false })
    controls.Highlight = elements:AddToggle({ Name = "Highlight", Default = false })
    controls.HighlightColor = elements:AddColorPicker({
        Name = "Highlight Color",
        Default = Color3.fromRGB(255, 170, 80),
    })
    elements:AddLabel({
        Text = "Team colors override both pickers. Neutral players use custom colors.",
        Style = "Dim",
    })

    return tab
end
