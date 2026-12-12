-- Character movement backend. The tab module owns presentation only.
return function(context)
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local controls = context.Controls.Movement
    local connections = {}
    local humanoid, original
    local toggled = false
    local held = false
    local heldKey
    local dash
    local lastDash = -math.huge
    local originalGravity = Workspace.Gravity
    local destroyed = false

    local function connect(signal, fn)
        connections[#connections + 1] = signal:Connect(fn)
    end

    local function restoreHumanoid()
        if humanoid and humanoid.Parent and original then
            humanoid.WalkSpeed = original.WalkSpeed
            humanoid.JumpPower = original.JumpPower
            humanoid.UseJumpPower = original.UseJumpPower
        end
        humanoid, original = nil, nil
    end

    local function resetInput()
        held, heldKey = false, nil
        toggled = false
    end

    local function attach(nextHumanoid)
        if humanoid == nextHumanoid then
            return
        end
        restoreHumanoid()
        resetInput()
        dash = nil
        humanoid = nextHumanoid
        if humanoid then
            original = {
                WalkSpeed = humanoid.WalkSpeed,
                JumpPower = humanoid.JumpPower,
                UseJumpPower = humanoid.UseJumpPower,
            }
        end
    end

    local function isTypingOrBinding()
        if Input:GetFocusedTextBox() then
            return true
        end
        for _, control in pairs(controls) do
            if control.Listening then
                return true
            end
        end
        return false
    end

    local function sprinting()
        if not controls.Sprint:GetValue() then
            return false
        end
        if controls.SprintMode:GetValue() == "Hold" then
            return held
        end
        return toggled
    end

    local function apply()
        if context.FreeCamActive or context.FlyActive then
            resetInput()
            dash = nil
        end
        Workspace.Gravity = controls.Gravity:GetValue()
        if not humanoid or humanoid.Health <= 0 then
            return
        end
        local speed = controls.WalkSpeed:GetValue()
        if context.FloatActive then
            if not isTypingOrBinding() and (Input:IsKeyDown(Enum.KeyCode.LeftShift)
                or Input:IsKeyDown(Enum.KeyCode.RightShift)) then speed = speed + 50 end
        elseif sprinting() and not isTypingOrBinding() then
            speed = speed + controls.SprintSpeed:GetValue()
        end
        if humanoid.WalkSpeed ~= speed then
            humanoid.WalkSpeed = speed
        end
        -- JumpPower is otherwise ignored in experiences using JumpHeight.
        humanoid.UseJumpPower = true
        local power = controls.JumpPower:GetValue()
        if humanoid.JumpPower ~= power then
            humanoid.JumpPower = power
        end
    end

    local function startDash()
        if destroyed or context.WallWalkActive or context.FreeCamActive or context.FlyActive or isTypingOrBinding() or not humanoid or humanoid.Health <= 0
            or humanoid.Sit or os.clock() - lastDash < 0.5 then
            return
        end
        local root = humanoid.RootPart
        if not root or root.Anchored then
            return
        end
        local forward = root.CFrame.LookVector
        local flat = Vector3.new(forward.X, 0, forward.Z)
        if flat.Magnitude < 0.001 then
            return
        end
        lastDash = os.clock()
        dash = {
            Root = root,
            Direction = flat.Unit,
            Remaining = controls.DashDistance:GetValue(),
            Speed = controls.DashDistance:GetValue() / 0.15,
        }
    end

    controls.Dash:SetCallback(startDash)
    controls.DashKey:SetCallback(startDash)
    controls.SprintKey:SetCallback(function(keybind)
        if context.FreeCamActive or context.FlyActive or isTypingOrBinding() or not controls.Sprint:GetValue() then
            return
        end
        if controls.SprintMode:GetValue() == "Toggle" then
            toggled = not toggled
        else
            held = true
            heldKey = keybind:GetKey()
        end
        apply()
    end)
    controls.SprintMode:SetCallback(function()
        resetInput()
        apply()
    end)
    for _, name in ipairs({ "WalkSpeed", "JumpPower", "Gravity", "SprintSpeed" }) do
        controls[name]:SetCallback(apply)
    end

    controls.Sprint:SetCallback(function()
        resetInput()
        apply()
    end)

    connect(Input.InputEnded, function(input)
        if input.KeyCode == heldKey or input.UserInputType == heldKey then
            resetInput()
            apply()
        end
    end)
    connect(Input.WindowFocusReleased, function()
        resetInput()
    end)
    connect(Input.TextBoxFocused, function()
        resetInput()
    end)
    connect(Input.JumpRequest, function()
        if context.WallWalkActive or context.FreeCamActive or context.FlyActive or not controls.InfiniteJump:GetValue() or isTypingOrBinding()
            or not humanoid or humanoid.Health <= 0 or humanoid.Sit then
            return
        end
        local root = humanoid.RootPart
        if root and not root.Anchored then
            -- Explicit upward velocity also works while already in Freefall.
            local velocity = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(velocity.X, controls.JumpPower:GetValue(), velocity.Z)
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    connect(RunService.Heartbeat, function(dt)
        -- Discover the current Humanoid without yielding through respawns.
        local character = player.Character
        attach(character and character:FindFirstChildOfClass("Humanoid"))
        if held and heldKey ~= controls.SprintKey:GetKey() then
            resetInput()
        end
        apply()
        if context.WallWalkActive then dash = nil end
        if not dash then
            return
        end
        local root = dash.Root
        if not humanoid or humanoid.Health <= 0 or humanoid.RootPart ~= root
            or not root.Parent or root.Anchored or humanoid.Sit then
            dash = nil
            return
        end
        local step = math.min(dash.Remaining, dash.Speed * dt)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { character }
        params.RespectCanCollide = true
        -- Sweep the root's volume, not just a center ray, to avoid clipping walls.
        local hit = Workspace:Blockcast(root.CFrame, root.Size, dash.Direction * (step + 0.25), params)
        local distance = hit and math.max(0, math.min(step, hit.Distance - 0.25)) or step
        root.CFrame = root.CFrame + dash.Direction * distance
        dash.Remaining = dash.Remaining - distance
        if hit or dash.Remaining <= 0.001 then
            dash = nil
        end
    end)

    context.UI:OnDestroy(function()
        destroyed = true
        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end
        dash = nil
        resetInput()
        restoreHumanoid()
        Workspace.Gravity = originalGravity
    end)

    attach(player.Character and player.Character:FindFirstChildOfClass("Humanoid"))
    apply()
end
