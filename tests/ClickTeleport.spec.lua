-- Guard/lifecycle smoke test; destination geometry needs Roblox validation.
local callback, cleanup
local disconnected=false
local key={EnumType="KeyCode"}
local modifier=false
local enabled=false
local services={
    Players={LocalPlayer={}}, Workspace={}, GuiService={},
    UserInputService={GetFocusedTextBox=function() end,IsKeyDown=function() return modifier end,
        InputBegan={Connect=function(_,fn) callback=fn return {Disconnect=function() disconnected=true end} end}},
}
game={GetService=function(_,name) return services[name] end}
Enum={UserInputType={MouseButton1="M1"}}
local c={ClickTeleport={GetValue=function() return enabled end},ClickTeleportKey={GetKey=function() return key end}}
assert(loadfile("src/Features/ClickTeleport.lua"))()({Controls={Movement=c},UI={OnDestroy=function(_,fn) cleanup=fn end}})
callback({UserInputType="M1"},false) -- disabled
 enabled=true
callback({UserInputType="M1"},false) -- modifier released
modifier=true
callback({UserInputType="M1"},true) -- consumed UI click
cleanup()
assert(disconnected)
callback({UserInputType="M1"},false) -- destroyed
print("PASS: click teleport disabled/modifier/processed guards and unload")
