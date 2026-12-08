-- Two client-side collision strategies. Never scan/disable the whole map.
return function(context)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local controls = context.Controls.Movement
    local changed = {}
    local connections = {}
    local destroyed = false

    local function restore(part, original)
        -- Destroyed/unloaded streamed parts may no longer be writable.
        pcall(function() part.CanCollide = original end)
    end

    local function reset()
        for part, original in pairs(changed) do restore(part, original) end
        changed = {}
    end

    local function update()
        if destroyed then return end
        local character = player.Character
        local human = character and character:FindFirstChildOfClass("Humanoid")
        if not controls.NoClip:GetValue() or not human or human.Health <= 0 then
            reset()
            return
        end
        local targets = {}
        if controls.NoClipMode:GetValue() == "Player Collisions" then
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then targets[part] = true end
            end
        else
            local root = human.RootPart
            if not root then reset() return end
            -- Exclude all player characters, not just the local avatar.
            local exclude = { character }
            for _, other in ipairs(Players:GetPlayers()) do
                if other.Character then table.insert(exclude, other.Character) end
            end
            local params = OverlapParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = exclude
            params.RespectCanCollide = false -- still find parts we disabled last frame
            local nearby = Workspace:GetPartBoundsInRadius(root.Position, 8, params)
            local collidable = {}
            for _, part in ipairs(nearby) do
                if part.CanCollide or changed[part] then table.insert(collidable, part) end
            end
            -- Probe the footprint before changing collisions. Include parts we
            -- disabled previously so stepping onto a new floor restores it.
            local support = {}
            local probe = RaycastParams.new()
            probe.FilterType = Enum.RaycastFilterType.Include
            probe.FilterDescendantsInstances = collidable
            probe.RespectCanCollide = false
            local distance = human.HipHeight + root.Size.Y * 0.5 + 2
            local halfX, halfZ = root.Size.X * 0.45, root.Size.Z * 0.45
            local offsets = {
                Vector3.new(0, 0, 0), Vector3.new(halfX, 0, halfZ),
                Vector3.new(-halfX, 0, halfZ), Vector3.new(halfX, 0, -halfZ),
                Vector3.new(-halfX, 0, -halfZ),
            }
            for _, offset in ipairs(offsets) do
                local hit = Workspace:Raycast(root.Position + offset, Vector3.new(0, -distance, 0), probe)
                if hit and hit.Normal.Y > 0.45 then support[hit.Instance] = true end
            end
            for _, part in ipairs(nearby) do
                -- Leave NPC characters alone as well.
                local parent = part.Parent
                local isCharacter = false
                while parent and parent ~= Workspace do
                    if parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid") then
                        isCharacter = true
                        break
                    end
                    parent = parent.Parent
                end
                if not isCharacter and not support[part] then targets[part] = true end
            end
        end
        for part, original in pairs(changed) do
            if not targets[part] then
                restore(part, original)
                changed[part] = nil
            end
        end
        for part in pairs(targets) do
            if changed[part] == nil and part.CanCollide then changed[part] = true end
            if part.CanCollide then part.CanCollide = false end
        end
    end

    controls.NoClip:SetCallback(function(enabled)
        if enabled then update() else reset() end
    end)
    controls.NoClipMode:SetCallback(function()
        reset()
        update()
    end)
    connections[#connections + 1] = RunService.PreSimulation:Connect(update)
    connections[#connections + 1] = player.CharacterRemoving:Connect(reset)
    context.UI:OnDestroy(function()
        destroyed = true
        for _, connection in ipairs(connections) do connection:Disconnect() end
        reset()
    end)
end
