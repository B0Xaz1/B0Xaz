-- UI only: these controls do not modify the character, physics, or camera.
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
        Callback = function()
            context.UI:Notify({
                Title = "Dash",
                Content = "UI preview only — movement is not connected yet.",
                Duration = 3,
                Type = "Info",
            })
        end,
    })
    movement:AddLabel({
        Text = "UI only: movement effects are not connected yet.",
        Style = "Dim",
    })

    local sprint = tab:AddSection("Sprint", { Column = 1 })
    controls.Sprint = sprint:AddToggle({
        Name = "Sprint",
        Default = false,
    })
    controls.AutoSprint = sprint:AddToggle({
        Name = "Auto Sprint",
        Default = false,
    })
    controls.SprintSpeed = sprint:AddSlider({
        Name = "Sprint Speed",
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
    controls.InfiniteJump = air:AddToggle({
        Name = "Infinite Jump",
        Default = false,
    })
    controls.Float = air:AddToggle({
        Name = "Float",
        Default = false,
    })
    air:AddLabel({
        Text = "Float: Q down / E up (planned)",
        Style = "Dim",
    })
    controls.Fly = air:AddToggle({
        Name = "Fly",
        Default = false,
    })

    controls.FlySpeed = air:AddSlider({
        Name = "Fly Speed",
        Min = 1,
        Max = 300,
        Default = 50,
        Step = 1,
    })

    local camera = tab:AddSection("Camera", { Column = 2 })
    controls.FreeCam = camera:AddToggle({
        Name = "Free Cam",
        Default = false,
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
