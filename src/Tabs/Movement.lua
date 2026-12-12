-- Presentation only. Supported controls are wired by Features/Movement.lua.
return function(context)
    local tab = context.Window:AddTab("Movement")
    context.Tabs.Movement = tab

    context.Controls = context.Controls or {}
    local controls = {}
    context.Controls.Movement = controls

    local movement = tab:AddSection("Base Movement", { Column = 1 })
    controls.WalkSpeed = movement:AddSlider({
        Name = "WalkSpeed",
        Min = 0,
        Max = 200,
        Default = 16,
        Step = 1,
    })
    controls.JumpPower = movement:AddSlider({
        Name = "JumpPower",
        Min = 0,
        Max = 300,
        Default = 50,
        Step = 1,
    })
    controls.Gravity = movement:AddSlider({
        Name = "Gravity",
        Min = 0,
        Max = 500,
        Default = 196.2,
        Step = 0.1,
    })

    controls.DashDistance = movement:AddSlider({
        Name = "Dash Distance",
        Min = 1,
        Max = 200,
        Default = 20,
        Step = 1,
    })

    controls.DashKey = movement:AddKeybind({
        Name = "Dash Key",
        Default = Enum.KeyCode.X,
    })
    controls.Dash = movement:AddButton({
        Name = "Dash",
    })
    movement:AddLabel({
        Text = "Dash with the assigned key or button. Cooldown: 0.5s.",
        Style = "Dim",
    })

    controls.NoClip = movement:AddToggle({
        Name = "No Clip",
        Default = false,
    })
    controls.NoClipMode = movement:AddDropdown({
        Name = "No Clip Mode",
        Options = { "Player Collisions", "Part Collisions" },
        Default = "Player Collisions",
    })
    movement:AddLabel({
        Text = "Part mode preserves support underfoot. Player mode can pass through floors.",
        Style = "Dim",
    })

    local teleport = tab:AddSection("Click Teleport", { Column = 1 })
    controls.ClickTeleport = teleport:AddToggle({
        Name = "Click Teleport",
        Default = false,
    })
    controls.ClickTeleportKey = teleport:AddKeybind({
        Name = "Teleport Modifier",
        Default = Enum.KeyCode.LeftControl,
    })
    teleport:AddLabel({
        Text = "Hold the modifier and left-click a surface to teleport. Max reach: 5000 studs.",
        Style = "Dim",
    })

    local sprint = tab:AddSection("Sprint", { Column = 1 })
    controls.Sprint = sprint:AddToggle({
        Name = "Sprint",
        Default = true,
    })
    controls.SprintSpeed = sprint:AddSlider({
        Name = "Sprint Speed (+WalkSpeed)",
        Min = 1,
        Max = 200,
        Default = 16,
        Step = 1,
    })

    controls.SprintMode = sprint:AddDropdown({
        Name = "Activation Mode",
        Options = { "Toggle", "Hold" },
        Default = "Hold",
    })
    controls.SprintKey = sprint:AddKeybind({
        Name = "Sprint Key",
        Default = Enum.KeyCode.LeftShift,
    })

    local air = tab:AddSection("Air Movement", { Column = 2 })
    controls.WallWalk = air:AddToggle({
        Name = "Wall Walk",
        Default = false,
    })
    air:AddLabel({
        Text = "Wall Walk: approach a wall. W/S: climb, A/D: sideways, Space: detach.",
        Style = "Dim",
    })
    controls.InfiniteJump = air:AddToggle({
        Name = "Infinite Jump",
        Default = false,
    })
    controls.Float = air:AddToggle({
        Name = "Float",
        Default = false,
    })
    air:AddLabel({
        Text = "Float: Q down / E up. Release to hold height.",
        Style = "Dim",
    })
    controls.Fly = air:AddToggle({
        Name = "Fly",
        Default = true,
    })

    controls.FlyKey = air:AddKeybind({
        Name = "Fly Key",
        Default = Enum.KeyCode.F,
    })
    air:AddLabel({
        Text = "Assigned key: enter/exit. Fly toward your look direction; Q/E: down/up.",
        Style = "Dim",
    })

    controls.FlySpeed = air:AddSlider({
        Name = "Fly Speed",
        Min = 1,
        Max = 300,
        Default = 50,
        Step = 1,
    })

    local vehicle = tab:AddSection("Vehicle", { Column = 1 })
    controls.VehicleFly = vehicle:AddToggle({
        Name = "VFly",
        Default = true,
    })
    controls.VehicleFlyKey = vehicle:AddKeybind({
        Name = "VFly Key",
        Default = Enum.KeyCode.V,
    })
    controls.VehicleFlySpeed = vehicle:AddSlider({
        Name = "VFly Speed",
        Min = 1,
        Max = 300,
        Default = 50,
        Step = 1,
    })
    vehicle:AddLabel({
        Text = "Driver seat required. Assigned key: enter/exit. WASD: fly; Q/E only: down/up.",
        Style = "Dim",
    })

    local camera = tab:AddSection("Camera", { Column = 2 })
    controls.FreeCam = camera:AddToggle({
        Name = "Free Cam",
        Default = true,
    })

    controls.FreeCamKey = camera:AddKeybind({
        Name = "Free Cam Key",
        Default = Enum.KeyCode.F6,
    })
    camera:AddLabel({
        Text = "Assigned key: enter/exit. WASD: move. Q/E: down/up. Hold RMB: look.",
        Style = "Dim",
    })

    controls.FreeCamSpeed = camera:AddSlider({
        Name = "Free Cam Speed",
        Min = 1,
        Max = 300,
        Default = 50,
        Step = 1,
    })

    return tab
end
