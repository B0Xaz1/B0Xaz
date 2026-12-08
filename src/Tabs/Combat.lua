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
    controls.AimMethod = aiming:AddDropdown({
        Name = "Aim Method",
        Options = { "Camera Lock", "Mouse Lock" },
        Default = "Camera Lock",
    })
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
    controls.AimFOV = aiming:AddSlider({
        Name = "Aim Field of View",
        Min = 0,
        Max = 500,
        Default = 100,
        Step = 1,
        Suffix = " px",
    })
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
        Options = { "Closest to Crosshair", "Closest to Player" },
        Default = "Closest to Crosshair",
    })
    controls.TargetPart = targeting:AddDropdown({
        Name = "Target Part Selector",
        Options = { "Head", "Torso", "HumanoidRootPart" },
        Default = "Head",
    })

    local trigger = tab:AddSection("Triggerbot", { Column = 2 })
    controls.Triggerbot = trigger:AddToggle({ Name = "Triggerbot", Default = false })
    controls.TriggerbotKey = trigger:AddKeybind({
        Name = "Triggerbot Keybind",
        Default = Enum.KeyCode.T,
    })
    controls.TriggerDelay = trigger:AddSlider({
        Name = "Trigger Delay",
        Min = 0,
        Max = 1000,
        Default = 100,
        Step = 1,
        Suffix = " ms",
    })
    trigger:AddLabel({
        Text = "Aim uses Hold/Toggle mode. Hold the trigger key to fire an equipped Tool.",
        Style = "Dim",
    })

    return tab
end
