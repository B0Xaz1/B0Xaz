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

    local function stop()
        if not active then return end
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
    end

    local function start()
        if destroyed or active or not controls.FreeCam:GetValue() or blocked() then return end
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
        -- Sink avatar movement only while free cam is active. Input over a
        -- textbox/key picker is ignored, and release/cancel clears held keys.
        Actions:BindActionAtPriority(actionName, function(_, state, input)
            if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                down[input.KeyCode] = nil
            elseif state == Enum.UserInputState.Begin and not blocked() then
                down[input.KeyCode] = true
            end
            return Enum.ContextActionResult.Sink
        end, false, Enum.ContextActionPriority.High.Value + 1, table.unpack(keys))

        RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, function(dt)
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
                    * controls.FreeCamSpeed:GetValue() * math.min(dt, 0.1)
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
    connect(Input.WindowFocusReleased, stop)
    connect(player.CharacterRemoving, stop)
    context.UI:OnDestroy(function()
        destroyed = true
        stop()
        for _, connection in ipairs(connections) do connection:Disconnect() end
    end)
end
