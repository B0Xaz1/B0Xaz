-- First-pass wall traversal: approach a wall to attach, WASD on its plane,
-- Space to jump away. Does not alter global gravity or map collision.
return function(context)
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local c = context.Controls.Movement
    local connections = {}
    local human, root, attachment, velocity, orientation, saved, normal
    local cooldown = 0
    local destroyed = false
    local worldUp = Vector3.new(0, 1, 0)

    local function blocked()
        if Input:GetFocusedTextBox() then return true end
        for _, control in pairs(c) do if control.Listening then return true end end
        return false
    end

    local function stop()
        for _, obj in pairs({ velocity, orientation, attachment }) do obj:Destroy() end
        if human and human.Parent and saved then
            human.PlatformStand = saved.PlatformStand
            human.AutoRotate = saved.AutoRotate
            if human.Health > 0 and not saved.PlatformStand then
                human:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end
        if root and root.Parent then root.AssemblyAngularVelocity = Vector3.zero end
        human, root, attachment, velocity, orientation, saved, normal = nil, nil, nil, nil, nil, nil, nil
        context.WallWalkActive = false
    end

    local function valid(hit)
        if not hit or not hit.Instance:IsA("BasePart") or not hit.Instance.CanCollide then return false end
        -- Avoid attaching to other characters/NPCs.
        local parent = hit.Instance.Parent
        while parent and parent ~= Workspace do
            if parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid") then return false end
            parent = parent.Parent
        end
        return math.abs(hit.Normal.Y) < 0.65
    end

    local function attach(nextHuman, nextRoot, hit)
        human, root, normal = nextHuman, nextRoot, hit.Normal
        saved = { PlatformStand = human.PlatformStand, AutoRotate = human.AutoRotate }
        human.PlatformStand = true
        human.AutoRotate = false
        root.AssemblyLinearVelocity = Vector3.zero
        attachment = Instance.new("Attachment")
        attachment.Name = "B0XazWallWalkAttachment"
        attachment.Parent = root
        velocity = Instance.new("LinearVelocity")
        velocity.Name = "B0XazWallWalkVelocity"
        velocity.Attachment0 = attachment
        velocity.RelativeTo = Enum.ActuatorRelativeTo.World
        velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        velocity.ForceLimitsEnabled = false
        velocity.VectorVelocity = Vector3.zero
        velocity.Parent = root
        orientation = Instance.new("AlignOrientation")
        orientation.Name = "B0XazWallWalkOrientation"
        orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
        orientation.Attachment0 = attachment
        orientation.MaxTorque = math.huge
        orientation.Responsiveness = 35
        orientation.Parent = root
        context.WallWalkActive = true
    end

    local function update()
        if destroyed then return end
        local character = player.Character
        local nextHuman = character and character:FindFirstChildOfClass("Humanoid")
        local nextRoot = nextHuman and nextHuman.RootPart
        if not c.WallWalk:GetValue() or context.FreeCamActive or context.FlyActive
            or context.VehicleFlyActive or c.Float:GetValue() or c.NoClip:GetValue()
            or not nextHuman or nextHuman.Health <= 0 or nextHuman.Sit
            or not nextRoot or nextRoot.Anchored then
            if root then stop() end
            return
        end
        if root and (root ~= nextRoot or not velocity.Parent or not orientation.Parent or not attachment.Parent) then stop() end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { character }
        params.RespectCanCollide = true
        if not root then
            if blocked() or os.clock() < cooldown then return end
            local move = nextHuman.MoveDirection
            if move.Magnitude < 0.1 then return end
            local hit = Workspace:Raycast(nextRoot.Position, move.Unit * 4, params)
            if not valid(hit) then return end
            attach(nextHuman, nextRoot, hit)
        end
        local distance = human.HipHeight + root.Size.Y * 0.5
        local hit = Workspace:Raycast(root.Position, -normal * (distance + 3), params)
        if not valid(hit) then
            cooldown = os.clock() + 0.35
            stop()
            return
        end
        normal = hit.Normal
        if not blocked() and Input:IsKeyDown(Enum.KeyCode.Space) then
            local jumpRoot, away = root, normal
            cooldown = os.clock() + 0.65
            stop()
            jumpRoot.AssemblyLinearVelocity = away * 28 + worldUp * 25
            return
        end
        -- Surface normal becomes avatar up. World-up projected onto the wall
        -- gives an intuitive climbing direction, including slanted walls.
        local climb = worldUp - normal * worldUp:Dot(normal)
        if climb.Magnitude < 0.01 then stop() return end
        climb = climb.Unit
        local right = climb:Cross(normal).Unit
        local function key(code) return not blocked() and Input:IsKeyDown(code) and 1 or 0 end
        local direction = climb * (key(Enum.KeyCode.W) - key(Enum.KeyCode.S))
            + right * (key(Enum.KeyCode.D) - key(Enum.KeyCode.A))
        if direction.Magnitude > 1 then direction = direction.Unit end
        local speed = human.WalkSpeed
        -- Correct distance to the surface without teleporting through it.
        local correction = math.clamp((distance - hit.Distance) * 12, -20, 20)
        velocity.VectorVelocity = direction * speed + normal * correction
        orientation.CFrame = CFrame.lookAt(Vector3.zero, climb, normal)
        human.PlatformStand = true
        human.AutoRotate = false
    end

    c.WallWalk:SetCallback(function(enabled) if not enabled then stop() end end)
    connections[#connections + 1] = RunService.PreSimulation:Connect(update)
    connections[#connections + 1] = Input.WindowFocusReleased:Connect(function() cooldown = os.clock() + 0.5 stop() end)
    connections[#connections + 1] = player.CharacterRemoving:Connect(stop)
    context.UI:OnDestroy(function()
        destroyed = true
        stop()
        for _, connection in ipairs(connections) do connection:Disconnect() end
    end)
end
