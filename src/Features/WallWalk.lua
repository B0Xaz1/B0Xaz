-- Surface traversal: approach a wall to attach, WASD on its plane,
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
    local tangent, walkTrack, walkAnimation
    local transition, facing
    local cooldown = 0
    local destroyed = false
    local worldUp = Vector3.new(0, 1, 0)

    local function blocked()
        if Input:GetFocusedTextBox() then return true end
        for _, control in pairs(c) do if control.Listening then return true end end
        return false
    end

    local function stop()
        if walkTrack then walkTrack:Stop(0.15) walkTrack:Destroy() end
        if walkAnimation then walkAnimation:Destroy() end
        tangent, walkTrack, walkAnimation = nil, nil, nil
        transition, facing = nil, nil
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
        return true
    end

    local function attach(nextHuman, nextRoot, hit)
        human, root, normal = nextHuman, nextRoot, hit.Normal
        saved = { PlatformStand = human.PlatformStand, AutoRotate = human.AutoRotate }
        tangent = worldUp - normal * worldUp:Dot(normal)
        if tangent.Magnitude < 0.01 then tangent = root.CFrame.LookVector end
        tangent = tangent.Unit
        -- Reuse this character's walk asset, not a hard-coded rig animation.
        local animate = human.Parent:FindFirstChild("Animate")
        local walk = animate and (animate:FindFirstChild("walk") or animate:FindFirstChild("run"))
        local source = walk and walk:FindFirstChildWhichIsA("Animation", true)
        local animator = human:FindFirstChildOfClass("Animator")
        if source and animator then
            walkAnimation = source:Clone()
            local ok, track = pcall(function() return animator:LoadAnimation(walkAnimation) end)
            if ok then
                walkTrack = track
                walkTrack.Looped = true
                walkTrack.Priority = Enum.AnimationPriority.Action
            end
        end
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
        orientation.Responsiveness = 30
        orientation.MaxAngularVelocity = math.rad(540)
        orientation.CFrame = root.CFrame.Rotation
        orientation.Parent = root
        context.WallWalkActive = true
    end

    local function update(dt)
        dt = math.min(dt or 1 / 60, 0.05)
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
            if not valid(hit) or math.abs(hit.Normal.Y) > 0.65 then return end
            attach(nextHuman, nextRoot, hit)
        end
        -- R6 HipHeight is usually zero: its leg length must be included.
        -- R15 HipHeight already includes the leg clearance.
        local leg = character:FindFirstChild("Left Leg") or character:FindFirstChild("Right Leg")
        local distance = human.HipHeight + root.Size.Y * 0.5 + (leg and leg.Size.Y or 0) - 0.1
        distance = math.max(distance, root.Size.Y * 0.5 + 0.5)
        local function key(code) return not blocked() and Input:IsKeyDown(code) and 1 or 0 end
        -- Climb vertically on walls; on floors/ceilings use camera heading.
        -- Keep screen-right independent of upside-down avatar orientation.
        local camera = Workspace.CurrentCamera
        local reference = math.abs(normal.Y) < 0.7 and worldUp
            or (camera and camera.CFrame.LookVector or tangent)
        local forward = reference - normal * reference:Dot(normal)
        if forward.Magnitude < 0.05 then forward = tangent - normal * tangent:Dot(normal) end
        if forward.Magnitude < 0.05 then forward = normal:Cross(Vector3.new(1, 0, 0)) end
        forward = forward.Unit
        local cameraRight = camera and camera.CFrame.RightVector or forward:Cross(normal)
        local right = cameraRight - normal * cameraRight:Dot(normal)
        right = right - forward * right:Dot(forward)
        if right.Magnitude < 0.05 then right = forward:Cross(normal) end
        right = right.Unit
        local direction = forward * (key(Enum.KeyCode.W) - key(Enum.KeyCode.S))
            + right * (key(Enum.KeyCode.D) - key(Enum.KeyCode.A))
        if direction.Magnitude > 1 then direction = direction.Unit end
        if not blocked() and Input:IsKeyDown(Enum.KeyCode.Space) then
            local jumpRoot, away = root, normal
            cooldown = os.clock() + 0.65
            stop()
            jumpRoot.AssemblyLinearVelocity = away * 28 + worldUp * 25
            return
        end
        if transition then
            transition.Elapsed = transition.Elapsed + dt
            local delta = transition.Position - root.Position
            local stepVelocity = delta * 8
            if stepVelocity.Magnitude > 12 then stepVelocity = stepVelocity.Unit * 12 end
            velocity.VectorVelocity = stepVelocity
            local rotation = CFrame.lookAt(Vector3.zero, transition.Forward, transition.Normal)
            orientation.CFrame = orientation.CFrame:Lerp(rotation, 1 - math.exp(-16 * dt))
            if delta.Magnitude < 0.25 or transition.Elapsed > 0.8 then
                normal, tangent, facing = transition.Normal, transition.Forward, transition.Forward
                transition = nil
            end
            return
        end
        local hit = Workspace:Raycast(root.Position, -normal * (distance + 3), params)
        local corner = false
        if direction.Magnitude > 0.01 then
            -- Concave corner: find the next wall/ceiling in front of the head.
            local ahead = Workspace:Raycast(root.Position, direction.Unit * (distance + 1), params)
            if valid(ahead) and ahead.Normal:Dot(normal) < 0.8 then
                hit = ahead
                corner = true
            elseif not valid(hit) then
                -- Convex lip: probe back around the edge from beyond the lip
                -- and inside the old surface. This finds the top of a block.
                local reach = distance + 1.5
                local origin = root.Position + direction.Unit * reach - normal * (distance + 1)
                local wrap = Workspace:Raycast(origin, -direction.Unit * (reach + 2), params)
                if valid(wrap) then hit = wrap corner = true end
            end
        end
        if not valid(hit) then
            cooldown = os.clock() + 0.35
            stop()
            return
        end
        if normal:Dot(hit.Normal) < 0.999 then
            -- Parallel-transport forward around the corner. Projecting world up
            -- fails on ceilings and reverses direction on the far side.
            local axis = normal:Cross(hit.Normal)
            if axis.Magnitude > 0.001 then
                local rotation = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(normal:Dot(hit.Normal), -1, 1)))
                tangent = rotation:VectorToWorldSpace(tangent)
                direction = rotation:VectorToWorldSpace(direction)
            end
            normal = hit.Normal
            tangent = (tangent - normal * tangent:Dot(normal)).Unit
        end
        if corner then
            -- No root CFrame teleport. Ease toward the new contact position,
            -- cap translational/angular speed, and keep that contact while turning.
            transition = { Position = hit.Position + normal * distance,
                Normal = normal, Forward = tangent, Elapsed = 0 }
            return
        end
        local speed = human.WalkSpeed
        -- Correct distance to the surface without teleporting through it.
        local correction = math.clamp((distance - hit.Distance) * 8, -8, 8)
        velocity.VectorVelocity = direction * speed + normal * correction
        if direction.Magnitude > 0.01 then facing = direction.Unit end
        facing = facing or tangent
        local surfaceFacing = facing - normal * facing:Dot(normal)
        if surfaceFacing.Magnitude < 0.01 then surfaceFacing = tangent end
        orientation.CFrame = orientation.CFrame:Lerp(
            CFrame.lookAt(Vector3.zero, surfaceFacing.Unit, normal), 1 - math.exp(-24 * dt))
        if walkTrack then
            if direction.Magnitude > 0.01 then
                if not walkTrack.IsPlaying then walkTrack:Play(0.15) end
                walkTrack:AdjustSpeed(math.max(0.1, speed / 16))
            elseif walkTrack.IsPlaying then walkTrack:Stop(0.15) end
        end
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
