-- Visual feedback only; target selection remains owned by Combat.lua.
return function(context)
    local Input = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local c = context.Controls.Combat
    local function create(class, props, parent)
        local obj = Instance.new(class)
        for key, value in pairs(props) do obj[key] = value end
        obj.Parent = parent
        return obj
    end
    -- Use a sibling ScreenGui: the menu's root may contain layout/scale objects
    -- or safe-area settings that shift a full-screen child overlay.
    local menuGui = context.UI:GetScreenGui()
    local screen = create("ScreenGui", { Name = "B0XazCombatVisuals", ResetOnSpawn = false,
        IgnoreGuiInset = true, DisplayOrder = menuGui.DisplayOrder + 1,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, menuGui.Parent)
    pcall(function()
        screen.ScreenInsets = Enum.ScreenInsets.None
        screen.ClipToDeviceSafeArea = false
    end)
    local overlay = create("Frame", { Name = "CombatVisuals", BackgroundTransparency = 1,
        BorderSizePixel = 0, Position = UDim2.fromOffset(0,0),
        Size = UDim2.fromScale(1,1) }, screen)
    local circle = create("Frame", { Name = "AimFOV", AnchorPoint = Vector2.new(0.5,0.5),
        BackgroundTransparency = 1, Visible = false, ZIndex = 10 }, overlay)
    create("UICorner", { CornerRadius = UDim.new(1,0) }, circle)
    local circleStroke = create("UIStroke", { Color = Color3.fromRGB(230,230,255), Thickness = 1,
        Transparency = 0.2 }, circle)
    local highlight = create("Highlight", { Name = "B0XazCombatTarget", Enabled = false,
        FillColor = Color3.fromRGB(255,50,50), OutlineColor = Color3.fromRGB(255,50,50),
        FillTransparency = 0.75, OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, Workspace)
    local dot = create("BillboardGui", { Name = "TargetDot", Enabled = false,
        AlwaysOnTop = true, Size = UDim2.fromOffset(8,8),
        StudsOffsetWorldSpace = Vector3.new(0,1.3,0) }, overlay)
    local dotFrame = create("Frame", { Size = UDim2.fromScale(1,1), BorderSizePixel = 0,
        BackgroundColor3 = Color3.fromRGB(255,40,40) }, dot)
    create("UICorner", { CornerRadius = UDim.new(1,0) }, dotFrame)
    local renderName = "B0Xaz_CombatVisuals"
    RunService:BindToRenderStep(renderName, Enum.RenderPriority.Last.Value + 3, function()
        circleStroke.Thickness = c.FOVThickness:GetValue()
        circleStroke.Color = c.FOVColor:GetValue()
        circleStroke.Transparency = c.FOVTransparency:GetValue() / 100
        local camera = Workspace.CurrentCamera
        circle.Visible = camera ~= nil and c.ShowAimFOV:GetValue() and c.AimFOV:GetValue() > 0
        if camera then
            -- AbsolutePosition already reflects the actual GUI inset/origin.
            -- Avoid subtracting the top bar twice for IgnoreGuiInset ScreenGuis.
            local center = Input:GetMouseLocation()
            -- Scale coordinates account for actual full-screen canvas dimensions
            -- without inheriting any menu UIScale or top-bar offset.
            local origin, size = overlay.AbsolutePosition, overlay.AbsoluteSize
            local x, y = center.X - origin.X, center.Y - origin.Y
            circle.Position = UDim2.fromScale(x / math.max(1,size.X), y / math.max(1,size.Y))
            local diameter = c.AimFOV:GetValue() * 2
            circle.Size = UDim2.fromOffset(diameter,diameter)
        end
        local target = context.CombatTarget
        local character = target and target.Character
        local human = character and character:FindFirstChildOfClass("Humanoid")
        local head = character and (character:FindFirstChild("Head") or human and human.RootPart)
        local enabled = c.TargetIndicator:GetValue() and camera ~= nil and human ~= nil and human.Health > 0 and head ~= nil
        highlight.Enabled = enabled
        highlight.Adornee = enabled and character or nil
        dot.Enabled = enabled
        dot.Adornee = enabled and head or nil
    end)
    context.UI:OnDestroy(function()
        RunService:UnbindFromRenderStep(renderName)
        highlight:Destroy()
        screen:Destroy()
    end)
end
