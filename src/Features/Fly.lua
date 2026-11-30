-- Upright, walking-style flight. Standard Roblox controls supply MoveDirection;
-- only vertical controls are intercepted. No camera detachment or noclip.
return function(context)
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local Actions = game:GetService("ContextActionService")
    local RunService = game:GetService("RunService")
    local player = Players.LocalPlayer
    local controls = context.Controls.Movement
    local actionName = "B0Xaz_FlyVertical"
    local connections = {}
    local requested = false
    local destroyed = false
    local human, root, attachment, velocity, orientation, saved
    local verticalKeys = {}

    local function blocked()
        if Input:GetFocusedTextBox() then return true end
        for _, control in pairs(controls) do
            if control.Listening then return true end
        end
        return false
    end

    local function release()
        Actions:UnbindAction(actionName)
        verticalKeys = {}
        if velocity then velocity:Destroy() end
        if orientation then orientation:Destroy() end
        if attachment then attachment:Destroy() end
        if root and root.Parent then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        if human and human.Parent and saved then
            human.PlatformStand = saved.PlatformStand
            human.AutoRotate = saved.AutoRotate
            if human.Health > 0 and not saved.PlatformStand then
                human:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end
        human, root, attachment, velocity, orientation, saved = nil, nil, nil, nil, nil, nil
        context.FlyActive = false
    end

    local function stop()
        requested = false
        release()
    end

    local function start(nextHuman, nextRoot)
        human, root = nextHuman, nextRoot
        saved = { PlatformStand = human.PlatformStand, AutoRotate = human.AutoRotate }
        human.PlatformStand = true
        human.AutoRotate = false
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        attachment = Instance.new("Attachment")
        attachment.Name = "B0XazFlyAttachment"
        attachment.Parent = root
        velocity = Instance.new("LinearVelocity")
        velocity.Name = "B0XazFlyVelocity"
        velocity.Attachment0 = attachment
        velocity.RelativeTo = Enum.ActuatorRelativeTo.World
        velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        velocity.ForceLimitsEnabled = false
        velocity.VectorVelocity = Vector3.zero
        velocity.Parent = root
        orientation = Instance.new("AlignOrientation")
        orientation.Name = "B0XazFlyUpright"
        orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
        orientation.Attachment0 = attachment
        orientation.MaxTorque = math.huge
        orientation.Responsiveness = 25
        local look = root.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.001 then flat = Vector3.new(0, 0, -1) end
        orientation.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit)
        orientation.Parent = root
        context.FlyActive = true
        Actions:BindActionAtPriority(actionName, function(_, state, input)
            if state == Enum.UserInputState.Change then return Enum.ContextActionResult.Sink end
            local pressed = state == Enum.UserInputState.Begin and not blocked()
            verticalKeys[input.KeyCode] = pressed
            return Enum.ContextActionResult.Sink
        end, false, Enum.ContextActionPriority.High.Value + 2,
            Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.LeftControl)
    end

    local function update()
        if destroyed then return end
        if not requested or not controls.Fly:GetValue() then
            if root then release() end
            return
        end
        -- Free cam has priority. Do not silently resume flight on returning.
        if context.FreeCamActive then stop() return end
        local character = player.Character
        local nextHuman = character and character:FindFirstChildOfClass("Humanoid")
        local nextRoot = nextHuman and nextHuman.RootPart
        if not nextHuman or nextHuman.Health <= 0 or nextHuman.Sit
            or not nextRoot or nextRoot.Anchored then
            stop()
            return
        end
        if human ~= nextHuman or root ~= nextRoot or not velocity or not velocity.Parent
            or not orientation.Parent or not attachment.Parent then
            release()
            start(nextHuman, nextRoot)
        end
        local direction = human.MoveDirection
        local up = verticalKeys[Enum.KeyCode.E] or verticalKeys[Enum.KeyCode.Space]
        local down = verticalKeys[Enum.KeyCode.Q] or verticalKeys[Enum.KeyCode.LeftControl]
        local vertical = (up and 1 or 0) - (down and 1 or 0)
        if blocked() then
            verticalKeys = {}
            direction, vertical = Vector3.zero, 0
        end
        -- Flatten walking direction: looking up/down does not tilt the avatar
        -- or change altitude. Q/E exclusively controls vertical movement.
        local desired = Vector3.new(direction.X, vertical, direction.Z)
        if desired.Magnitude > 1 then desired = desired.Unit end
        velocity.VectorVelocity = desired * controls.FlySpeed:GetValue()
        local flat = Vector3.new(direction.X, 0, direction.Z)
        if flat.Magnitude > 0.001 then
            orientation.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit)
        end
    end

    controls.FlyKey:SetCallback(function()
        if destroyed or not controls.Fly:GetValue() or context.FreeCamActive or blocked() then return end
        if requested then stop() else requested = true update() end
    end)
    controls.Fly:SetCallback(function(enabled)
        if not enabled then stop() end
    end)
    connections[#connections + 1] = RunService.PreSimulation:Connect(update)
    connections[#connections + 1] = Input.WindowFocusReleased:Connect(stop)
    connections[#connections + 1] = Input.TextBoxFocused:Connect(function()
        verticalKeys = {}
    end)
    connections[#connections + 1] = player.CharacterRemoving:Connect(stop)
    context.UI:OnDestroy(function()
        destroyed = true
        stop()
        for _, connection in ipairs(connections) do connection:Disconnect() end
    end)
end
