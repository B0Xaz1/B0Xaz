-- Combat presentation; behavior is connected by Features/Combat.lua.
return function(context)
    local tab = context.Window:AddTab("Combat")
    context.Tabs.Combat = tab
    context.Controls = context.Controls or {}
    local controls = {}
    context.Controls.Combat = controls

    local aiming = tab:AddSection("Aiming", { Column = 1 })
    controls.Aimbot = aiming:AddToggle({ Name = "Aimbot", Default = false })
    controls.AimAssist = aiming:AddToggle({ Name = "Aim Assist", Default = false })
    controls.TargetLock = aiming:AddToggle({ Name = "Target Lock", Default = false })
    controls.AimMode = aiming:AddDropdown({
        Name = "Aim Activation",
        Options = { "Hold", "Toggle" },
        Default = "Hold",
    })
    controls.AimKey = aiming:AddKeybind({
        Name = "Aim Keybind",
        Default = Enum.UserInputType.MouseButton2,
    })
    -- The library constructor stores Default as a keyboard key even for mouse
    -- enums. Normalize mouse defaults so Matches() handles Toggle mode too.
    controls.AimKey.Key = nil
    controls.AimKey.MouseButton = Enum.UserInputType.MouseButton2
    controls.AimKey:_paint()
    controls.AimSmoothing = aiming:AddSlider({
        Name = "Aim Smoothing",
        Min = 0,
        Max = 100,
        Default = 10,
        Step = 1,
    })

    controls.PredictionX = aiming:AddSlider({
        Name = "X Prediction",
        Min = 0,
        Max = 1,
        Default = 0,
        Step = 0.001,
    })
    controls.PredictionY = aiming:AddSlider({
        Name = "Y Prediction",
        Min = 0,
        Max = 1,
        Default = 0,
        Step = 0.001,
    })

    local feedback = tab:AddSection("Aim Visuals", { Column = 2 })
    controls.ShowAimFOV = feedback:AddToggle({ Name = "Show Aim FOV", Default = false })
    controls.AimFOV = feedback:AddSlider({
        Name = "FOV Size (Radius)",
        Min = 0,
        Max = 500,
        Default = 100,
        Step = 1,
        Suffix = " px",
    })
    controls.FOVColor = feedback:AddColorPicker({
        Name = "FOV Circle Color",
        Default = Color3.fromRGB(230, 230, 255),
    })
    controls.FOVTransparency = feedback:AddSlider({
        Name = "FOV Transparency",
        Min = 0,
        Max = 100,
        Default = 20,
        Step = 1,
        Suffix = "%",
    })
    controls.FOVThickness = feedback:AddSlider({
        Name = "FOV Thickness",
        Min = 1,
        Max = 10,
        Default = 1,
        Step = 1,
        Suffix = " px",
    })
    controls.TargetIndicator = feedback:AddToggle({ Name = "Target Indicator", Default = false })
    feedback:AddLabel({ Text = "Active target: red highlight and dot. Independent of ESP.", Style = "Dim" })

    local targeting = tab:AddSection("Targeting", { Column = 2 })
    controls.TeamCheck = targeting:AddToggle({ Name = "Team Check", Default = true })
    controls.VisibilityCheck = targeting:AddToggle({ Name = "Visibility Check", Default = true })
    controls.FriendCheck = targeting:AddToggle({ Name = "Friend Check", Default = true })
    controls.TargetRange = targeting:AddSlider({
        Name = "Target Range",
        Min = 0,
        Max = 5000,
        Default = 1000,
        Step = 10,
        Suffix = " studs",
    })
    controls.TargetPriority = targeting:AddDropdown({
        Name = "Target Priority",
        Options = { "Closest to Mouse", "Closest to Player" },
        Default = "Closest to Mouse",
    })
    controls.TargetPart = targeting:AddDropdown({
        Name = "Target Part Selector",
        Options = { "Head", "Torso", "HumanoidRootPart" },
        Default = "Head",
    })

    return tab
end
