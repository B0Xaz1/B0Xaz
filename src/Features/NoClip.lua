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
            for _, part in ipairs(Workspace:GetPartBoundsInRadius(root.Position, 8, params)) do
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
                if not isCharacter then targets[part] = true end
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
