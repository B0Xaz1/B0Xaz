-- Independent camera controller. The UI switch enables the key; it does not
-- enter free cam by itself. Exit restores the camera and explicitly frees the mouse.
return function(context)
    local Input = game:GetService("UserInputService")
    local Actions = game:GetService("ContextActionService")
    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local controls = context.Controls.Movement
    local connections = {}
    local active = false
    local destroyed = false
    local camera, saved, position, pitch, yaw, character
    local looking = false
    local releasePending = false
    local down = {}
    local actionName = "B0Xaz_FreeCamMovement"
    local renderName = "B0Xaz_FreeCamCamera"
    local releaseName = "B0Xaz_FreeCamMouseRelease"

    local function unlockMouse()
        Input.MouseBehavior = Enum.MouseBehavior.Default
        Input.MouseIconEnabled = true
        RunService:UnbindFromRenderStep(releaseName)
        -- Run after the default camera so a late camera update cannot leave
        -- the free-cam mouse lock behind. This is bounded, not a permanent override.
        local frames = 0
        RunService:BindToRenderStep(releaseName, Enum.RenderPriority.Last.Value + 1, function()
            if active then
                RunService:UnbindFromRenderStep(releaseName)
                return
            end
            Input.MouseBehavior = Enum.MouseBehavior.Default
            Input.MouseIconEnabled = true
            frames = frames + 1
            if frames >= 3 then RunService:UnbindFromRenderStep(releaseName) end
        end)
    end
    local keys = {
        Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
        Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.LeftControl,
    }

    local function connect(signal, fn)
        connections[#connections + 1] = signal:Connect(fn)
    end

    local function blocked()
        if Input:GetFocusedTextBox() then return true end
        for _, control in pairs(controls) do
            if control.Listening then return true end
        end
        return false
    end

    local function stopLooking()
        looking = false
        if saved then
            Input.MouseBehavior = Enum.MouseBehavior.Default
            Input.MouseIconEnabled = true
        end
    end

    local handoffName = "B0Xaz_FreeCamWalkHandoff"
    local walkingHandoff
    local function clearHandoff()
        walkingHandoff = nil
        RunService:UnbindFromRenderStep(handoffName)
    end
    local function handoffWalking(previousHuman, held)
        clearHandoff()
        if not previousHuman or not next(held) then return end
        walkingHandoff = function()
            local current = player.Character
            if destroyed or active or context.FlyActive or blocked() or not previousHuman.Parent
                or previousHuman.Health <= 0 or previousHuman.Sit
                or not current or current:FindFirstChildOfClass("Humanoid") ~= previousHuman then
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

    local function stop()
        if not active then return end
        local previousHuman = character and character:FindFirstChildOfClass("Humanoid")
        local held = {}
        for _, code in ipairs({ Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D }) do
            if Input:IsKeyDown(code) then held[code] = true end
        end
        active = false
        context.FreeCamActive = false
        RunService:UnbindFromRenderStep(renderName)
        Actions:UnbindAction(actionName)
        down = {}
        releasePending = looking
        stopLooking()
        if camera and saved then
            camera.CFrame = saved.CFrame
            camera.Focus = saved.Focus
            -- The original character may have despawned while free cam was on.
            local subject = saved.Subject
            if subject and subject.Parent then
                camera.CameraSubject = subject
            else
                local current = player.Character
                local human = current and current:FindFirstChildOfClass("Humanoid")
                if human then camera.CameraSubject = human end
            end
            camera.CameraType = saved.Type
        end
        camera, saved = nil, nil
        unlockMouse()
        if not destroyed and not blocked() then handoffWalking(previousHuman, held) end
    end

    local function start()
        if destroyed or active or not controls.FreeCam:GetValue() or blocked() then return end
        clearHandoff()
        camera = Workspace.CurrentCamera
        character = player.Character
        if not camera then return end
        RunService:UnbindFromRenderStep(releaseName)
        releasePending = false
        saved = {
            Type = camera.CameraType, Subject = camera.CameraSubject,
            CFrame = camera.CFrame, Focus = camera.Focus,
            MouseBehavior = Input.MouseBehavior, MouseIconEnabled = Input.MouseIconEnabled,
        }
        position = camera.CFrame.Position
        pitch, yaw = camera.CFrame:ToOrientation()
        active = true
        context.FreeCamActive = true
        camera.CameraType = Enum.CameraType.Scriptable
        for _, code in ipairs(keys) do down[code] = Input:IsKeyDown(code) end
        -- Preserve the default walking controller's WASD state. Stop avatar
        -- movement separately, without swallowing its key Begin/End events.
        Actions:BindActionAtPriority(actionName, function(_, state, input)
            if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                down[input.KeyCode] = nil
            elseif state == Enum.UserInputState.Begin and not blocked() then
                down[input.KeyCode] = true
            end
            local code = input.KeyCode
            local walkingKey = code == Enum.KeyCode.W or code == Enum.KeyCode.A
                or code == Enum.KeyCode.S or code == Enum.KeyCode.D
            return walkingKey and Enum.ContextActionResult.Pass or Enum.ContextActionResult.Sink
        end, false, Enum.ContextActionPriority.High.Value + 1, table.unpack(keys))

        RunService:BindToRenderStep(renderName, Enum.RenderPriority.Last.Value, function(dt)
            if not controls.FreeCam:GetValue() or Workspace.CurrentCamera ~= camera
                or player.Character ~= character then
                stop()
                return
            end
            local human = character and character:FindFirstChildOfClass("Humanoid")
            if human and human.Health <= 0 then
                stop()
                return
            end
            if human then human:Move(Vector3.zero, false) end
            for _, code in ipairs(keys) do down[code] = Input:IsKeyDown(code) end
            if blocked() then
                down = {}
                stopLooking()
            end
            local function key(code) return down[code] and 1 or 0 end
            local x = key(Enum.KeyCode.D) - key(Enum.KeyCode.A)
            local y = key(Enum.KeyCode.E) + key(Enum.KeyCode.Space)
                - key(Enum.KeyCode.Q) - key(Enum.KeyCode.LeftControl)
            local z = key(Enum.KeyCode.S) - key(Enum.KeyCode.W)
            local direction = Vector3.new(x, y, z)
            local rotation = CFrame.fromOrientation(pitch, yaw, 0)
            if direction.Magnitude > 0 then
                position = position + rotation:VectorToWorldSpace(direction.Unit)
                    * (controls.FreeCamSpeed:GetValue() + ((Input:IsKeyDown(Enum.KeyCode.LeftShift) or Input:IsKeyDown(Enum.KeyCode.RightShift)) and 50 or 0)) * math.min(dt, 0.1)
            end
            camera.CameraType = Enum.CameraType.Scriptable
            camera.CFrame = CFrame.new(position) * rotation
            camera.Focus = camera.CFrame * CFrame.new(0, 0, -10)
        end)
    end

    controls.FreeCamKey:SetCallback(function()
        if destroyed or not controls.FreeCam:GetValue() or blocked() then return end
        if active then stop() else start() end
    end)
    controls.FreeCam:SetCallback(function(enabled)
        if not enabled then stop() end
    end)
    connect(Input.InputBegan, function(input, processed)
        if active and not processed and not blocked()
            and input.UserInputType == Enum.UserInputType.MouseButton2 then
            looking = true
            Input.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
            Input.MouseIconEnabled = false
        end
    end)
    connect(Input.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            if active then stopLooking() end
            if releasePending then
                releasePending = false
                unlockMouse()
            end
        end
    end)
    connect(Input.InputChanged, function(input)
        if active and looking and not blocked()
            and input.UserInputType == Enum.UserInputType.MouseMovement then
            yaw = yaw - input.Delta.X * 0.003
            pitch = math.clamp(pitch - input.Delta.Y * 0.003, math.rad(-89), math.rad(89))
        end
    end)
    connect(RunService.PreSimulation, function()
        if walkingHandoff then walkingHandoff() end
        if active then
            local human = character and character:FindFirstChildOfClass("Humanoid")
            if human then human:Move(Vector3.zero, false) end
        end
    end)
    connect(Input.WindowFocusReleased, function() stop() clearHandoff() end)
    connect(player.CharacterRemoving, function() stop() clearHandoff() end)
    connect(Input.TextBoxFocused, clearHandoff)
    context.UI:OnDestroy(function()
        destroyed = true
        clearHandoff()
        stop()
        for _, connection in ipairs(connections) do connection:Disconnect() end
    end)
end
