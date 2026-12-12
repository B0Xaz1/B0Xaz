-- Client-side vehicle assembly flight. Does not change ownership, welds,
-- anchoring, collision, or the vehicle's existing controller/constraints.
return function(context)
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local Actions = game:GetService("ContextActionService")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local controls = context.Controls.Movement
    local actionName = "B0Xaz_VehicleFlyInput"
    local seat, root, attachment, velocity, orientation, hover
    local active, destroyed = false, false
    local connections = {}
    local keys = { Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
        Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.LeftControl }

    local function blocked()
        if Input:GetFocusedTextBox() then return true end
        for _, control in pairs(controls) do if control.Listening then return true end end
        return false
    end

    local function stop()
        active = false
        context.VehicleFlyActive = false
        Actions:UnbindAction(actionName)
        for _, instance in ipairs({ velocity, orientation, hover, attachment }) do
            instance:Destroy()
        end
        if root and root.Parent then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        seat, root, attachment, velocity, orientation, hover = nil, nil, nil, nil, nil, nil
    end

    local function currentSeat()
        local character = player.Character
        local human = character and character:FindFirstChildOfClass("Humanoid")
        return human and human.Health > 0 and human.SeatPart or nil
    end

    local function start()
        seat = currentSeat()
        if not seat or not seat:IsA("VehicleSeat") then
            seat = nil
            context.UI:Notify({ Title = "VFly", Content = "Sit in a vehicle's driver seat first.", Duration = 3, Type = "Info" })
            return
        end
        root = seat.AssemblyRootPart or seat
        if root.Anchored then seat, root = nil, nil return end
        attachment = Instance.new("Attachment")
        attachment.Name = "B0XazVehicleFlyAttachment"
        attachment.Parent = root
        velocity = Instance.new("LinearVelocity")
        velocity.Name = "B0XazVehicleFlyVelocity"
        velocity.Attachment0 = attachment
        velocity.RelativeTo = Enum.ActuatorRelativeTo.World
        velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        velocity.ForceLimitsEnabled = false
        velocity.VectorVelocity = Vector3.zero
        velocity.Parent = root
        orientation = Instance.new("AlignOrientation")
        orientation.Name = "B0XazVehicleFlyOrientation"
        orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
        orientation.Attachment0 = attachment
        orientation.MaxTorque = math.huge
        orientation.Responsiveness = 20
        -- Keep the car's original orientation instead of assuming every car
        -- model uses the same forward axis as its seat or assembly root.
        orientation.CFrame = root.CFrame.Rotation
        orientation.Parent = root
        hover = Instance.new("AlignPosition")
        hover.Name = "B0XazVehicleFlyHover"
        hover.Mode = Enum.PositionAlignmentMode.OneAttachment
        hover.Attachment0 = attachment
        hover.ApplyAtCenterOfMass = true
        hover.MaxForce = math.huge
        hover.MaxVelocity = math.huge
        hover.Responsiveness = 60
        hover.Position = root.Position
        hover.Parent = root
        active = true
        context.VehicleFlyActive = true
        Actions:BindActionAtPriority(actionName, function()
            return Enum.ContextActionResult.Sink
        end, false, Enum.ContextActionPriority.High.Value + 3, table.unpack(keys))
    end

    local function update()
        if not active or destroyed then return end
        if not controls.VehicleFly:GetValue() or currentSeat() ~= seat or not root.Parent
            or root.Anchored or (seat.AssemblyRootPart or seat) ~= root or context.FreeCamActive then
            stop()
            return
        end
        local function key(code) return not blocked() and Input:IsKeyDown(code) and 1 or 0 end
        local forward = key(Enum.KeyCode.W) - key(Enum.KeyCode.S)
        local strafe = key(Enum.KeyCode.D) - key(Enum.KeyCode.A)
        -- Space remains intercepted to prevent jumping out of the seat, but
        -- only Q/E provide manual vertical flight input.
        local y = key(Enum.KeyCode.E) - key(Enum.KeyCode.Q)
        local camera = Workspace.CurrentCamera
        local look = camera and camera.CFrame.LookVector or seat.CFrame.LookVector
        local right = camera and camera.CFrame.RightVector or seat.CFrame.RightVector
        right = Vector3.new(right.X, 0, right.Z)
        if right.Magnitude > 0.001 then right = right.Unit end
        local direction = look * forward + right * strafe + Vector3.new(0, y, 0)
        if direction.Magnitude > 1 then direction = direction.Unit end
        local idle = direction.Magnitude < 0.001
        velocity.Enabled = not idle
        velocity.VectorVelocity = direction * (controls.VehicleFlySpeed:GetValue() + ((Input:IsKeyDown(Enum.KeyCode.LeftShift) or Input:IsKeyDown(Enum.KeyCode.RightShift)) and 50 or 0))
        if idle then
            if not hover.Enabled then hover.Position = root.Position end
            hover.Enabled = true
            root.AssemblyLinearVelocity = Vector3.zero
        else
            hover.Enabled = false
        end
    end

    controls.VehicleFlyKey:SetCallback(function()
        if destroyed or blocked() or not controls.VehicleFly:GetValue() or context.FreeCamActive then return end
        if active then stop() else start() update() end
    end)
    controls.VehicleFly:SetCallback(function(enabled) if not enabled then stop() end end)
    connections[#connections + 1] = RunService.PreSimulation:Connect(update)
    connections[#connections + 1] = player.CharacterRemoving:Connect(stop)
    connections[#connections + 1] = Input.WindowFocusReleased:Connect(stop)
    context.UI:OnDestroy(function()
        destroyed = true
        stop()
        for _, connection in ipairs(connections) do connection:Disconnect() end
    end)
end
