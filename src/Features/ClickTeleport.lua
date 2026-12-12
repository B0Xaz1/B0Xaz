-- Hold the assigned modifier and left-click a surface.
return function(context)
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local Workspace = game:GetService("Workspace")
    local GuiService = game:GetService("GuiService")
    local player = Players.LocalPlayer
    local c = context.Controls.Movement
    local lastTeleport = -math.huge
    local destroyed = false

    local function modifierHeld()
        local key = c.ClickTeleportKey:GetKey()
        if not key then return false end
        if key.EnumType == Enum.UserInputType then return Input:IsMouseButtonPressed(key) end
        return Input:IsKeyDown(key)
    end
    local function blocked()
        if Input:GetFocusedTextBox() then return true end
        for _, group in pairs(context.Controls) do
            for _, control in pairs(group) do if control.Listening then return true end end
        end
        return false
    end
    local function notify(text)
        context.UI:Notify({ Title = "Click Teleport", Content = text, Duration = 2, Type = "Info" })
    end
    local connection = Input.InputBegan:Connect(function(input, processed)
        if destroyed or processed or input.UserInputType ~= Enum.UserInputType.MouseButton1
            or not c.ClickTeleport:GetValue() or not modifierHeld() or blocked()
            or os.clock() - lastTeleport < 0.25 then return end
        -- Respect menu/other interactive GUI even when processed is false.
        local cursor = Input:GetMouseLocation()
        local ok, objects = pcall(function()
            return player.PlayerGui:GetGuiObjectsAtPosition(cursor.X, cursor.Y)
        end)
        if ok then
            for _, object in ipairs(objects) do
                if object.Active or object:IsA("GuiButton") or object:IsA("TextBox") then return end
            end
        end
        local window = context.Window and context.Window.Frame
        if window and window.Visible then
            local p, s = window.AbsolutePosition, window.AbsoluteSize
            if cursor.X >= p.X and cursor.X <= p.X+s.X and cursor.Y >= p.Y and cursor.Y <= p.Y+s.Y then return end
        end
        local character = player.Character
        local human = character and character:FindFirstChildOfClass("Humanoid")
        local root = human and human.RootPart
        local camera = Workspace.CurrentCamera
        if not human or human.Health <= 0 or human.Sit or not root or root.Anchored or not camera then return end
        if context.FreeCamActive or context.FlyActive or context.WallWalkActive
            or context.VehicleFlyActive or c.Float:GetValue() then
            notify("Exit Free Cam, flight, Float, or Wall Walk before teleporting.")
            lastTeleport = os.clock()
            return
        end
        lastTeleport = os.clock()
        local inset = GuiService:GetGuiInset()
        local point = cursor - inset
        local ray = camera:ViewportPointToRay(point.X, point.Y)
        local exclude = { character }
        for _, other in ipairs(Players:GetPlayers()) do
            if other.Character then exclude[#exclude+1] = other.Character end
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = exclude
        params.RespectCanCollide = true
        local hit = Workspace:Raycast(ray.Origin, ray.Direction * 5000, params)
        if not hit then notify("No surface at that location.") return end
        local leg = character:FindFirstChild("Left Leg") or character:FindFirstChild("Right Leg")
        local clearance = human.HipHeight + root.Size.Y/2 + (leg and leg.Size.Y or 0) + 0.15
        local position = hit.Position + Vector3.new(0, clearance, 0)
        local look = root.CFrame.LookVector
        local forward = Vector3.new(look.X, 0, look.Z)
        if forward.Magnitude < 0.01 then forward = Vector3.new(0,0,-1) end
        local goal = CFrame.lookAt(position, position + forward.Unit)
        -- Check the character's actual bounds at the proposed root transform.
        local bounds, size = character:GetBoundingBox()
        local relative = root.CFrame:ToObjectSpace(bounds)
        if hit.Normal.Y < 0.55 then
            -- For walls/undersides offset the upright character along the hit
            -- normal by its projected bounding-box half-extent, not hip height.
            local rotation = CFrame.lookAt(Vector3.zero, forward.Unit)
            local box = rotation * relative
            local n = hit.Normal
            local extent = math.abs(box.RightVector:Dot(n)) * size.X/2
                + math.abs(box.UpVector:Dot(n)) * size.Y/2
                + math.abs(box.LookVector:Dot(n)) * size.Z/2
            local offset = extent + 0.2 - box.Position:Dot(n)
            position = hit.Position + n * offset
            goal = CFrame.lookAt(position, position + forward.Unit)
        end
        local overlap = OverlapParams.new()
        overlap.FilterType = Enum.RaycastFilterType.Exclude
        overlap.FilterDescendantsInstances = { character }
        overlap.RespectCanCollide = true
        local checkSize = Vector3.new(math.max(0.1,size.X-0.1), math.max(0.1,size.Y-0.1), math.max(0.1,size.Z-0.1))
        if #Workspace:GetPartBoundsInBox(goal * relative, checkSize, overlap) > 0 then
            notify("Not enough room at that destination.")
            return
        end
        root.CFrame = goal
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
    context.UI:OnDestroy(function()
        destroyed = true
        connection:Disconnect()
    end)
end
