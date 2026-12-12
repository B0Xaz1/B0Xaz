-- Shared client-side targeting and camera aiming; no automatic firing.
return function(context)
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local c = context.Controls.Combat
    local friends = {}
    local connections = {}
    local destroyed = false
    local focused = true
    local aimToggled = false
    local previousAimKey
    local locked
    local renderName = "B0Xaz_Combat"

    local function cacheFriend(other)
        if other == player then return end
        task.spawn(function()
            local ok, result = pcall(function() return player:IsFriendsWith(other.UserId) end)
            if not destroyed and other.Parent then
                friends[other] = { Value = not ok or result, Expires = os.clock() + (ok and 60 or 5) }
            end
        end)
    end
    for _, other in ipairs(Players:GetPlayers()) do cacheFriend(other) end
    connections[#connections + 1] = Players.PlayerAdded:Connect(cacheFriend)
    connections[#connections + 1] = Players.PlayerRemoving:Connect(function(other)
        friends[other] = nil
        if context.CombatTarget == other then context.CombatTarget = nil end
    end)

    local function blocked()
        if not focused or Input:GetFocusedTextBox() or context.FreeCamActive then return true end
        for _, control in pairs(c) do if control.Listening then return true end end
        return false
    end
    local function held(bind)
        local key = bind:GetKey()
        if not key then return false end
        if key.EnumType == Enum.UserInputType then return Input:IsMouseButtonPressed(key) end
        return Input:IsKeyDown(key)
    end
    local function reset()
        aimToggled = false
        locked = nil
        context.CombatTarget = nil
    end

    previousAimKey = c.AimKey:GetKey()
    c.AimKey:SetCallback(function()
        if blocked() then return end
        if c.AimMode:GetValue() == "Toggle" then
            if c.Aimbot:GetValue() or c.AimAssist:GetValue() or c.TargetLock:GetValue() then
                aimToggled = not aimToggled
            end
        end
    end)
    c.AimMode:SetCallback(reset)
    for _, name in ipairs({ "Aimbot", "AimAssist", "TargetLock" }) do
        c[name]:SetCallback(reset)
    end

    local function valid(other, camera, center, enforceFov)
        if other == player or not other.Parent then return end
        local character = other.Character
        local human = character and character:FindFirstChildOfClass("Humanoid")
        local localCharacter = player.Character
        local localHuman = localCharacter and localCharacter:FindFirstChildOfClass("Humanoid")
        local root = localHuman and localHuman.RootPart
        if not human or human.Health <= 0 or not localHuman or localHuman.Health <= 0 or not root then return end
        if c.TeamCheck:GetValue() and not player.Neutral and not other.Neutral and player.Team == other.Team then return end
        if c.FriendCheck:GetValue() then
            local entry = friends[other]
            -- Unknown friendship is excluded until the async lookup completes.
            if not entry then return end
            if entry.Value then return end
        end
        local name = c.TargetPart:GetValue()
        local part = character:FindFirstChild(name)
        if name == "Torso" then part = character:FindFirstChild("UpperTorso") or part end
        if not part or not part:IsA("BasePart") then return end
        local distance = (root.Position - part.Position).Magnitude
        if distance > c.TargetRange:GetValue() then return end
        local screen, onScreen = camera:WorldToViewportPoint(part.Position)
        if not onScreen or screen.Z <= 0 then return end
        local pixels = (Vector2.new(screen.X, screen.Y) - center).Magnitude
        if enforceFov and pixels > c.AimFOV:GetValue() then return end
        if c.VisibilityCheck:GetValue() then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { localCharacter }
            local hit = Workspace:Raycast(camera.CFrame.Position, part.Position - camera.CFrame.Position, params)
            if hit and not hit.Instance:IsDescendantOf(character) then return end
        end
        return part, pixels, distance
    end

    local refreshAt = 0
    RunService:BindToRenderStep(renderName, Enum.RenderPriority.Last.Value + 2, function(dt)
        if destroyed then return end
        context.CombatTarget = nil
        if blocked() then reset() return end
        local camera = Workspace.CurrentCamera
        if not camera then reset() return end
        if os.clock() >= refreshAt then
            refreshAt = os.clock() + 5
            for _, other in ipairs(Players:GetPlayers()) do
                local entry = friends[other]
                if not entry or entry.Expires <= os.clock() then cacheFriend(other) end
            end
        end
        -- WorldToViewportPoint and the library's IgnoreGuiInset GUI use
        -- viewport/screen pixels: do not subtract the top-bar inset here.
        local center = Input:GetMouseLocation()
        local key = c.AimKey:GetKey()
        if key ~= previousAimKey then
            aimToggled = false
            previousAimKey = key
        end
        local aimActive = c.AimMode:GetValue() == "Toggle" and aimToggled
            or (c.AimMode:GetValue() == "Hold" and held(c.AimKey))
        local aiming = aimActive and (c.Aimbot:GetValue() or c.AimAssist:GetValue() or c.TargetLock:GetValue())
        if aiming then
            local chosen, chosenPart
            if c.TargetLock:GetValue() and locked then
                chosenPart = valid(locked, camera, center, true)
                if chosenPart then chosen = locked end
            end
            if not chosen then
                local best = math.huge
                for _, other in ipairs(Players:GetPlayers()) do
                    local part, pixels, distance = valid(other, camera, center, true)
                    if part then
                        local score = c.TargetPriority:GetValue() == "Closest to Player" and distance or pixels
                        if score < best then best, chosen, chosenPart = score, other, part end
                    end
                end
            end
            locked = c.TargetLock:GetValue() and chosen or nil
            if chosenPart then
                context.CombatTarget = chosen
                local v = chosenPart.AssemblyLinearVelocity
                local target = chosenPart.Position + Vector3.new(v.X * c.PredictionX:GetValue(),
                    v.Y * c.PredictionY:GetValue(), v.Z * c.PredictionX:GetValue())
                if (target - camera.CFrame.Position).Magnitude > 0.001 then
                    local desired = CFrame.lookAt(camera.CFrame.Position, target)
                    local smooth = c.AimSmoothing:GetValue()
                    -- Aim Assist alone always stays gradual, even at zero smoothing.
                    if c.AimAssist:GetValue() and not c.Aimbot:GetValue() then smooth = math.max(smooth, 15) end
                    local alpha = smooth <= 0 and 1 or 1 - math.exp(-dt * 60 / smooth)
                    camera.CFrame = camera.CFrame:Lerp(desired, alpha)
                end
            end
        else locked = nil end

    end)
    connections[#connections + 1] = Input.WindowFocusReleased:Connect(function() focused = false reset() end)
    connections[#connections + 1] = Input.WindowFocused:Connect(function() focused = true end)
    connections[#connections + 1] = player.CharacterRemoving:Connect(reset)
    context.UI:OnDestroy(function()
        destroyed = true
        RunService:UnbindFromRenderStep(renderName)
        for _, connection in ipairs(connections) do connection:Disconnect() end
        reset()
    end)
end
