-- Visual lifecycle/state contract; not a Roblox rendering test.
local made={}
Instance={new=function(class)
    local obj={ClassName=class,Destroy=function(self) self.destroyed=true end}
    made[#made+1]=obj; return obj
end}
UDim2={fromScale=function() return {} end,fromOffset=function(x,y) return {X=x,Y=y} end}
UDim={new=function() return {} end}
Vector2={new=function() return {} end}
Vector3={new=function() return {} end}
Color3={fromRGB=function() return {} end}
Enum={HighlightDepthMode={AlwaysOnTop=1},RenderPriority={Camera={Value=200}}}
local viewport=setmetatable({}, {__mul=function() return {X=400,Y=300} end})
local world={CurrentCamera={ViewportSize=viewport}}
local render,cleanup
local services={Workspace=world,RunService={BindToRenderStep=function(_,_,_,fn) render=fn end,UnbindFromRenderStep=function() render=nil end}}
game={GetService=function(_,name) return services[name] end}
local show,indicator=true,true
local color = {}
local transparency = 20
local context={Controls={Combat={FOVColor={GetValue=function() return color end},FOVTransparency={GetValue=function() return transparency end},ShowAimFOV={GetValue=function() return show end},AimFOV={GetValue=function() return 100 end},TargetIndicator={GetValue=function() return indicator end}}},
    UI={GetScreenGui=function() return {} end,OnDestroy=function(_,fn) cleanup=fn end}}
assert(loadfile("src/Features/CombatVisuals.lua"))()(context)
render()
assert(made[4].Color == color and made[4].Transparency == 0.2)
transparency = 85
color = {}
render()
assert(made[4].Color == color and made[4].Transparency == 0.85, "appearance changes apply live")
local circle, highlight, dot=made[2],made[5],made[6]
assert(circle.Visible and circle.Size.X==200 and not highlight.Enabled)
local human={Health=100}
local head={}
local character={FindFirstChildOfClass=function() return human end,FindFirstChild=function() return head end}
context.CombatTarget={Character=character}
render()
assert(highlight.Enabled and highlight.Adornee==character and dot.Enabled and dot.Adornee==head)
context.CombatTarget=nil
render()
assert(not highlight.Enabled and not dot.Enabled)
show=false
render()
assert(not circle.Visible)
cleanup()
assert(not render and highlight.destroyed and made[1].destroyed)
print("PASS: FOV diameter, target indicator state, and cleanup")
