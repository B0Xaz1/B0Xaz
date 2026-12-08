-- Instance-based ESP: no executor Drawing API required.
return function(context)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local localPlayer = Players.LocalPlayer
    local c = context.Controls.Visuals
    local records, friends, connections = {}, {}, {}
    local destroyed = false
    local gui = Instance.new("Frame")
    gui.Name = "B0XazESP"
    gui.BackgroundTransparency = 1
    gui.Size = UDim2.fromScale(1, 1)
    gui.Parent = context.UI:GetScreenGui()
    local highlights = Instance.new("Folder")
    highlights.Name = "B0XazESPHighlights"
    highlights.Parent = Workspace

    local function create(class, props, parent)
        local obj = Instance.new(class)
        for key, value in pairs(props) do obj[key] = value end
        obj.Parent = parent
        return obj
    end
    local function line(parent)
        return create("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1,1,1), ZIndex = 3 }, parent)
    end
    local function label(parent)
        return create("TextLabel", { BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 140, 0, 16), Position = UDim2.new(0,-70,0,0),
            Font = Enum.Font.Code, TextSize = 13, TextStrokeTransparency = 0.3,
            TextColor3 = Color3.new(1,1,1), ZIndex = 5 }, parent)
    end
    local function record(other)
        if records[other] then return records[other] end
        local frame = create("Frame", { Name = tostring(other.UserId), BackgroundTransparency = 1, Visible = false }, gui)
        local r = { Frame = frame, Lines = {}, Name = label(frame), HealthText = label(frame), Distance = label(frame) }
        for i = 1, 12 do r.Lines[i] = line(frame) end
        r.HealthBack = create("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(25,25,25), ZIndex = 4 }, frame)
        r.HealthFill = line(r.HealthBack)
        r.Highlight = create("Highlight", { Enabled = false, FillTransparency = 0.65,
            OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, highlights)
        records[other] = r
        return r
    end
    local function remove(other)
        local r = records[other]
        if r then r.Frame:Destroy() r.Highlight:Destroy() end
        records[other], friends[other] = nil, nil
    end
    local function cacheFriend(other)
        local entry = friends[other]
        if entry and (entry.Pending or entry.Expires > os.clock()) then return end
        friends[other] = { Pending = true, Value = entry and entry.Value }
        task.spawn(function()
            local ok, value = pcall(function() return localPlayer:IsFriendsWith(other.UserId) end)
            if not destroyed and other.Parent then
                friends[other] = { Value = not ok or value, Expires = os.clock() + (ok and 60 or 5) }
            end
        end)
    end
    local function hide(r)
        r.Frame.Visible = false
        r.Highlight.Enabled = false
    end
    local function eligible(other, origin)
        if other == localPlayer then return end
        if c.ExcludeTeam:GetValue() and not other.Neutral and not localPlayer.Neutral
            and other.Team == localPlayer.Team then return end
        if c.ExcludeFriends:GetValue() then
            cacheFriend(other)
            local entry = friends[other]
            if not entry or entry.Pending or entry.Value then return end
        end
        local character = other.Character
        local human = character and character:FindFirstChildOfClass("Humanoid")
        local root = human and human.RootPart
        if not human or human.Health <= 0 or not root then return end
        local distance = (origin - root.Position).Magnitude
        if distance > c.ESPRange:GetValue() then return end
        return character, human, distance
    end
    local function bounds(character, camera)
        local cf, size = character:GetBoundingBox()
        local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
        for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
            local point = camera:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(size.X*x/2, size.Y*y/2, size.Z*z/2)))
            -- Hide a box crossing the near plane instead of drawing huge rectangles.
            if point.Z <= 0.1 then return end
            minX, minY = math.min(minX, point.X), math.min(minY, point.Y)
            maxX, maxY = math.max(maxX, point.X), math.max(maxY, point.Y)
        end end end
        local view = camera.ViewportSize
        if maxX < 0 or maxY < 0 or minX > view.X or minY > view.Y then return end
        return minX, minY, maxX-minX, maxY-minY
    end
    local function segment(obj, x, y, w, h, color, visible)
        obj.Position = UDim2.fromOffset(x,y)
        obj.Size = UDim2.fromOffset(w,h)
        obj.BackgroundColor3 = color
        obj.Visible = visible
    end
    local function update()
        local camera = Workspace.CurrentCamera
        local character = localPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local origin = root and root.Position or (camera and camera.CFrame.Position)
        for _, other in ipairs(Players:GetPlayers()) do
            if other ~= localPlayer then
                local r = record(other)
                hide(r)
                if c.ESP:GetValue() and camera and origin then
                    local target, human, distance = eligible(other, origin)
                    if target then
                        local teamColor
                        if c.UseTeamColors:GetValue() then
                            -- Neutral/no-Team players still have a TeamColor.
                            -- Prefer the Team object's current color so team
                            -- recolors are reflected without relying on replication
                            -- timing of the player's TeamColor property.
                            local brickColor = other.Team and other.Team.TeamColor or other.TeamColor
                            teamColor = brickColor and brickColor.Color
                        end
                        local color = teamColor or c.ESPColor:GetValue()
                        local highlightColor = teamColor or c.HighlightColor:GetValue()
                        r.Highlight.Adornee = target
                        r.Highlight.FillColor, r.Highlight.OutlineColor = highlightColor, highlightColor
                        r.Highlight.Enabled = c.Highlight:GetValue()
                        local x,y,w,h = bounds(target, camera)
                        if x then
                            r.Frame.Position, r.Frame.Size = UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
                            r.Frame.Visible = true
                            segment(r.Lines[1],0,0,w,1,color,c.Boxes:GetValue())
                            segment(r.Lines[2],0,h-1,w,1,color,c.Boxes:GetValue())
                            segment(r.Lines[3],0,0,1,h,color,c.Boxes:GetValue())
                            segment(r.Lines[4],w-1,0,1,h,color,c.Boxes:GetValue())
                            local length = math.min(w,h)*0.25
                            local coords = {{0,0,length,2},{0,0,2,length},{w-length,0,length,2},{w-2,0,2,length},
                                {0,h-2,length,2},{0,h-length,2,length},{w-length,h-2,length,2},{w-2,h-length,2,length}}
                            for i, v in ipairs(coords) do segment(r.Lines[i+4],v[1],v[2],v[3],v[4],color,c.Corners:GetValue()) end
                            -- Stack all labels above the bounding box/head, without overlap.
                            local rows = {}
                            if c.Name:GetValue() then rows[#rows+1] = {r.Name, other.DisplayName .. " (@" .. other.Name .. ")"} end
                            local maxHealth = math.max(1, human.MaxHealth)
                            local health = math.clamp(human.Health/maxHealth, 0, 1)
                            if c.Health:GetValue() then rows[#rows+1] = {r.HealthText, string.format("%d / %d HP", human.Health, human.MaxHealth)} end
                            if c.Distance:GetValue() then rows[#rows+1] = {r.Distance, string.format("%d studs", distance)} end
                            r.Name.Visible, r.HealthText.Visible, r.Distance.Visible = false, false, false
                            for i, row in ipairs(rows) do
                                row[1].Visible = true
                                row[1].Text, row[1].TextColor3 = row[2], color
                                row[1].Position = UDim2.new(0,-70,0,-(#rows-i+1)*16-6)
                            end
                            r.HealthBack.Visible = c.Health:GetValue()
                            r.HealthBack.Position, r.HealthBack.Size = UDim2.new(0.1,0,0,-5), UDim2.new(0.8,0,0,3)
                            r.HealthFill.Size = UDim2.fromScale(health,1)
                            r.HealthFill.BackgroundColor3 = color
                        end
                    end
                end
            end
        end
    end
    connections[#connections+1] = Players.PlayerRemoving:Connect(remove)
    local renderName = "B0Xaz_ESP"
    RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 3, update)
    c.ESP:SetCallback(function(enabled)
        if not enabled then for _, r in pairs(records) do hide(r) end end
    end)
    context.UI:OnDestroy(function()
        destroyed = true
        RunService:UnbindFromRenderStep(renderName)
        for _, connection in ipairs(connections) do connection:Disconnect() end
        for other in pairs(records) do remove(other) end
        gui:Destroy()
        highlights:Destroy()
    end)
end
