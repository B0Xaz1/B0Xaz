-- Camera-relative flight with direct keyboard input. Humanoid.MoveDirection is
-- only a fallback for non-keyboard controls, not the source of WASD intent.
return function(context)
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local Actions = game:GetService("ContextActionService")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local controls = context.Controls.Movement
    local actionName = "B0Xaz_FlyVertical"
    local connections = {}
    local requested = false
    local destroyed = false
    local human, root, attachment, velocity, orientation, hover, saved
    local flightKeys = {}
    local movementKeys = {
        Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
        Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.LeftControl,
    }
    local function horizontalKey(code)
        return code == Enum.KeyCode.W or code == Enum.KeyCode.A
            or code == Enum.KeyCode.S or code == Enum.KeyCode.D
    end

    local function blocked()
        if Input:GetFocusedTextBox() then return true end
        for _, control in pairs(controls) do
            if control.Listening then return true end
        end
        return false
    end

    local walkingHandoff
    local handoffName = "B0Xaz_FlyWalkHandoff"
    local function clearHandoff()
        walkingHandoff = nil
        RunService:UnbindFromRenderStep(handoffName)
    end

    local function handoffWalking(previousHuman, held)
        clearHandoff()
        if not next(held) then return end
        -- PlayerModule can lose its held-key state when PlatformStand ends.
        -- Bridge only keys held at exit, after the normal controller updates.
        walkingHandoff = function()
            local character = player.Character
            if destroyed or requested or context.FreeCamActive or blocked()
                or not previousHuman.Parent or previousHuman.Health <= 0
                or previousHuman.Sit
                or not character or character:FindFirstChildOfClass("Humanoid") ~= previousHuman then
                clearHandoff()
                return
            end
            for code in pairs(held) do
                if not Input:IsKeyDown(code) then held[code] = nil end
            end
            if not next(held) then
                previousHuman:Move(Vector3.zero, true)
                clearHandoff()
                return
            end
            local function key(code) return held[code] and 1 or 0 end
            local direction = Vector3.new(key(Enum.KeyCode.D) - key(Enum.KeyCode.A), 0,
                key(Enum.KeyCode.S) - key(Enum.KeyCode.W))
            if direction.Magnitude > 1 then direction = direction.Unit end
            previousHuman:Move(direction, true)
        end
        RunService:BindToRenderStep(handoffName, Enum.RenderPriority.Last.Value + 1, function()
            if walkingHandoff then walkingHandoff() end
        end)
    end

    local function release()
        Actions:UnbindAction(actionName)
        flightKeys = {}
        if velocity then velocity:Destroy() end
        if orientation then orientation:Destroy() end
        if hover then hover:Destroy() end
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
        human, root, attachment, velocity, orientation, hover, saved = nil, nil, nil, nil, nil, nil, nil
        context.FlyActive = false
    end

    local function stop()
        local previousHuman = human
        -- Capture before unbinding; unbinding actions can dispatch Cancel and
        -- invalidate the seeded flight-key table during the transition.
        local held = {}
        for _, code in ipairs({ Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D }) do
            if Input:IsKeyDown(code) then held[code] = true end
        end
        requested = false
        release()
        if previousHuman and not destroyed and not context.FreeCamActive and not blocked() then
            handoffWalking(previousHuman, held)
        end
    end

    local function start(nextHuman, nextRoot)
        clearHandoff()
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
        velocity.MaxForce = math.huge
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
        hover = Instance.new("AlignPosition")
        hover.Name = "B0XazFlyHover"
        hover.Mode = Enum.PositionAlignmentMode.OneAttachment
        hover.Attachment0 = attachment
        hover.ApplyAtCenterOfMass = true
        hover.MaxForce = math.huge
        hover.MaxVelocity = math.huge
        hover.Responsiveness = 60
        hover.Position = root.Position
        hover.Enabled = true
        hover.Parent = root
        context.FlyActive = true
        -- Seed keys held before the flight key was pressed.
        for _, code in ipairs(movementKeys) do
            flightKeys[code] = Input:IsKeyDown(code) and not blocked()
        end
        Actions:BindActionAtPriority(actionName, function(_, state, input)
            -- Let Roblox's walking controller see WASD Begin/End throughout
            -- flight so its held state remains correct when we unbind on exit.
            local result = horizontalKey(input.KeyCode)
                and Enum.ContextActionResult.Pass or Enum.ContextActionResult.Sink
            if state == Enum.UserInputState.Change then return result end
            local pressed = state == Enum.UserInputState.Begin and not blocked()
            flightKeys[input.KeyCode] = pressed
            return result
        end, false, Enum.ContextActionPriority.High.Value + 2,
            Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.LeftControl,
            Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D)
    end

    local function update()
        if destroyed then return end
        if walkingHandoff then walkingHandoff() end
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
            or not orientation.Parent or not attachment.Parent or not hover or not hover.Parent then
            release()
            start(nextHuman, nextRoot)
        end
        -- Poll physical keyboard state every physics step, including keys
        -- held before entering flight. Action Begin/Cancel history is not truth.
        if not blocked() then
            for _, code in ipairs(movementKeys) do
                flightKeys[code] = Input:IsKeyDown(code)
            end
        end
        local direction = human.MoveDirection
        local function key(code) return flightKeys[code] and 1 or 0 end
        local forwardInput = key(Enum.KeyCode.W) - key(Enum.KeyCode.S)
        local strafeInput = key(Enum.KeyCode.D) - key(Enum.KeyCode.A)
        local keyboardMoving = flightKeys[Enum.KeyCode.W] or flightKeys[Enum.KeyCode.S]
            or flightKeys[Enum.KeyCode.A] or flightKeys[Enum.KeyCode.D]
        local up = flightKeys[Enum.KeyCode.E] or flightKeys[Enum.KeyCode.Space]
        local down = flightKeys[Enum.KeyCode.Q] or flightKeys[Enum.KeyCode.LeftControl]
        local vertical = (up and 1 or 0) - (down and 1 or 0)
        if blocked() then
            flightKeys = {}
            direction, vertical = Vector3.zero, 0
            forwardInput, strafeInput, keyboardMoving = 0, 0, false
        end
        -- WASD is captured directly while flying: PlatformStand can suppress or
        -- distort Humanoid.MoveDirection. Keep its projection only as a fallback
        -- for controller/touch movement when there is no keyboard movement.
        local desired = Vector3.new(direction.X, vertical, direction.Z)
        local camera = Workspace.CurrentCamera
        if camera then
            local look = camera.CFrame.LookVector
            local forward = Vector3.new(look.X, 0, look.Z)
            if forward.Magnitude < 0.001 then
                local _, yaw = camera.CFrame:ToOrientation()
                forward = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
            else
                forward = forward.Unit
            end
            local right = Vector3.new(-forward.Z, 0, forward.X)
            local f, s = forwardInput, strafeInput
            local inputType = Input:GetLastInputType()
            local analogInput = inputType == Enum.UserInputType.Touch
                or string.sub(inputType.Name, 1, 7) == "Gamepad"
            if not keyboardMoving and analogInput then
                f = direction.X * forward.X + direction.Z * forward.Z
                s = direction.X * right.X + direction.Z * right.Z
            end
            desired = Vector3.new(look.X * f + right.X * s,
                look.Y * f + vertical, look.Z * f + right.Z * s)
        end
        if desired.Magnitude > 1 then desired = desired.Unit end
        velocity.VectorVelocity = desired * (controls.FlySpeed:GetValue() + ((Input:IsKeyDown(Enum.KeyCode.LeftShift) or Input:IsKeyDown(Enum.KeyCode.RightShift)) and 50 or 0))
        local idle = desired.Magnitude < 0.001
        -- Let position hold own idle physics instead of two constraints fighting.
        velocity.Enabled = not idle
        if idle then
            if not hover.Enabled then hover.Position = root.Position end
            -- A position target prevents accumulated downward drift while idle.
            hover.Enabled = true
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        else
            hover.Enabled = false
        end
        local flat = Vector3.new(desired.X, 0, desired.Z)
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
    connections[#connections + 1] = Input.WindowFocusReleased:Connect(function()
        stop()
        clearHandoff()
    end)
    connections[#connections + 1] = Input.TextBoxFocused:Connect(function()
        clearHandoff()
        flightKeys = {}
    end)
    connections[#connections + 1] = player.CharacterRemoving:Connect(function()
        stop()
        clearHandoff()
    end)
    context.UI:OnDestroy(function()
        destroyed = true
        clearHandoff()
        stop()
        for _, connection in ipairs(connections) do connection:Disconnect() end
    end)
end
