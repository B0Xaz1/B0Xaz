-- Entry point. Keep this ref aligned with the branch hosting the menu files.
local REPO = "B0Xaz1/B0Xaz"
local REF = "arena/ffcb1ff9-b0xaz"
local BASE_URL = "https://raw.githubusercontent.com/" .. REPO .. "/" .. REF .. "/"
local nonce = tostring(os.time())

local function loadModule(path)
    local source = game:HttpGet(BASE_URL .. path .. "?_=" .. nonce)
    local chunk, err = loadstring(source, "@" .. path)
    if not chunk then
        error("[B0Xaz] Failed to compile " .. path .. ": " .. tostring(err), 0)
    end
    return chunk()
end

local B0XazUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/B0Xaz1/B0XazUI/main/init.lua?_=" .. nonce
))()

-- Fetch menu modules before creating the UI.
local createWindow = loadModule("src/Window.lua")
local setupMovement = loadModule("src/Features/Movement.lua")
local setupFreeCam = loadModule("src/Features/FreeCam.lua")
local setupFloat = loadModule("src/Features/Float.lua")
local setupFly = loadModule("src/Features/Fly.lua")
local setupNoClip = loadModule("src/Features/NoClip.lua")
local setupVehicleFly = loadModule("src/Features/VehicleFly.lua")
local setupCombat = loadModule("src/Features/Combat.lua")
local setupCombatVisuals = loadModule("src/Features/CombatVisuals.lua")
local setupWallWalk = loadModule("src/Features/WallWalk.lua")
local setupESP = loadModule("src/Features/ESP.lua")
local setupClickTeleport = loadModule("src/Features/ClickTeleport.lua")
local tabBuilders = {
    loadModule("src/Tabs/Movement.lua"),
    loadModule("src/Tabs/Combat.lua"),
    loadModule("src/Tabs/Visuals.lua"),
    loadModule("src/Tabs/Games.lua"),
}

local UI = B0XazUI:Load()
local context = {
    UI = UI,
    Window = createWindow(UI),
    Tabs = {},
}

for _, buildTab in ipairs(tabBuilders) do
    buildTab(context)
end

setupMovement(context)
setupFreeCam(context)
setupFloat(context)
setupFly(context)
setupNoClip(context)
setupVehicleFly(context)
setupCombat(context)
setupCombatVisuals(context)
setupWallWalk(context)
setupESP(context)
setupClickTeleport(context)

return context
