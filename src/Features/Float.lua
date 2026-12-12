-- Height hold with vertical-only force: horizontal Humanoid movement is untouched.
return function(context)
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local Actions = game:GetService("ContextActionService")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local controls = context.Controls.Movement
    local actionName = "B0Xaz_FloatVertical"
    local connections = {}
    local root, attachment, align, targetY
    local up, down = false, false
    local verticalSpeed = 20 -- studs per second
    local destroyed = false

    local function blocked()
        if Input:GetFocusedTextBox() then return true end
        for _, control in pairs(controls) do
            if control.Listening then return true end
        end
        return false
    end

    local function stop()
        context.FloatActive = false
        Actions:UnbindAction(actionName)
        up, down = false, false
        if align then align:Destroy() end
        if attachment then attachment:Destroy() end
        root, align, attachment, targetY = nil, nil, nil, nil
    end

    local function start(nextRoot)
        context.FloatActive = true
        root = nextRoot
        targetY = root.Position.Y
        -- Cancel falling momentum on activation, but keep horizontal motion.
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
        attachment = Instance.new("Attachment")
        attachment.Name = "B0XazFloatAttachment"
        attachment.Parent = root
        align = Instance.new("AlignPosition")
        align.Name = "B0XazFloatHeight"
        align.Mode = Enum.PositionAlignmentMode.OneAttachment
        align.Attachment0 = attachment
        align.ApplyAtCenterOfMass = true
        align.RigidityEnabled = false
        align.ForceLimitMode = Enum.ForceLimitMode.PerAxis
        align.ForceRelativeTo = Enum.ActuatorRelativeTo.World
        -- Zero X/Z force is important: do not pull the avatar back horizontally.
        align.MaxAxesForce = Vector3.new(0, math.huge, 0)
        align.MaxVelocity = math.huge
        align.Responsiveness = 60
        align.Position = root.Position
        align.Parent = root
        Actions:BindActionAtPriority(actionName, function(_, state, input)
            local pressed = state == Enum.UserInputState.Begin and not blocked()
            if state == Enum.UserInputState.Change then return Enum.ContextActionResult.Sink end
            if input.KeyCode == Enum.KeyCode.E then up = pressed end
            if input.KeyCode == Enum.KeyCode.Q then down = pressed end
            return Enum.ContextActionResult.Sink
        end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.Q, Enum.KeyCode.E)
    end

    local function update(dt)
        if destroyed then return end
        local character = player.Character
        local human = character and character:FindFirstChildOfClass("Humanoid")
        local nextRoot = human and human.RootPart
        if not controls.Float:GetValue() or context.FreeCamActive or context.FlyActive or not human
            or human.Health <= 0 or human.Sit or not nextRoot or nextRoot.Anchored then
            if root then stop() end
            return
        end
        if nextRoot ~= root or not align or not align.Parent or not attachment.Parent then
            stop()
            start(nextRoot)
        end
        if blocked() then up, down = false, false end
        -- Recover from external teleports rather than dragging back to an old height.
        if math.abs(root.Position.Y - targetY) > 20 then targetY = root.Position.Y end
        local direction = (up and 1 or 0) - (down and 1 or 0)
        if direction ~= 0 then
            local boost = (Input:IsKeyDown(Enum.KeyCode.LeftShift) or Input:IsKeyDown(Enum.KeyCode.RightShift)) and 50 or 0
            local step = direction * (verticalSpeed + boost) * math.min(dt, 0.1)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { character }
            params.RespectCanCollide = true
            local offset = Vector3.new(0, step, 0)
            local hit = Workspace:Blockcast(root.CFrame, root.Size, offset, params)
            if hit then
                -- Do not build up a target beyond a floor or ceiling.
                targetY = root.Position.Y
            else
                targetY = targetY + step
                -- Keep the goal close to the avatar if the body hits an obstacle.
                targetY = math.clamp(targetY, root.Position.Y - 8, root.Position.Y + 8)
            end
        end
        align.Position = Vector3.new(root.Position.X, targetY, root.Position.Z)
    end

    controls.Float:SetCallback(function(enabled)
        if enabled then update(0) else stop() end
    end)
    connections[#connections + 1] = RunService.PreSimulation:Connect(update)
    connections[#connections + 1] = Input.WindowFocusReleased:Connect(function()
        up, down = false, false
    end)
    connections[#connections + 1] = Input.TextBoxFocused:Connect(function()
        up, down = false, false
    end)
    connections[#connections + 1] = player.CharacterRemoving:Connect(stop)
    context.UI:OnDestroy(function()
        destroyed = true
        for _, connection in ipairs(connections) do connection:Disconnect() end
        stop()
    end)
    update(0)
end
