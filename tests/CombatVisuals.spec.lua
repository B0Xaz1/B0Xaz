-- Visual lifecycle/state contract; not a Roblox rendering test.
local made={}
Instance={new=function(class)
    local obj={AbsolutePosition={X=0,Y=0},AbsoluteSize={X=800,Y=600},ClassName=class,Destroy=function(self) self.destroyed=true end}
    made[#made+1]=obj; return obj
end}
UDim2={fromScale=function(x,y) return {X=x,Y=y} end,fromOffset=function(x,y) return {X=x,Y=y} end}
UDim={new=function() return {} end}
Vector2={new=function() return {} end}
Vector3={new=function() return {} end}
Color3={fromRGB=function() return {} end}
Enum={ZIndexBehavior={Sibling=1},ScreenInsets={None=1},HighlightDepthMode={AlwaysOnTop=1},RenderPriority={Camera={Value=200},Last={Value=2000}}}
local viewport=setmetatable({}, {__mul=function() return {X=400,Y=300} end})
local world={CurrentCamera={ViewportSize=viewport}}
local render,cleanup
local mouse = {X=125,Y=240}
local vec = {__sub=function(a,b) return {X=a.X-b.X,Y=a.Y-b.Y} end}
local services={Workspace=world,UserInputService={GetMouseLocation=function() return setmetatable(mouse,vec) end},
    GuiService={GetGuiInset=function() return {X=0,Y=36} end},RunService={BindToRenderStep=function(_,_,_,fn) render=fn end,UnbindFromRenderStep=function() render=nil end}}
game={GetService=function(_,name) return services[name] end}
local show,indicator=true,true
local color = {}
local transparency = 20
local thickness = 1
local context={Controls={Combat={FOVThickness={GetValue=function() return thickness end},FOVColor={GetValue=function() return color end},FOVTransparency={GetValue=function() return transparency end},ShowAimFOV={GetValue=function() return show end},AimFOV={GetValue=function() return 100 end},TargetIndicator={GetValue=function() return indicator end}}},
    UI={GetScreenGui=function() return {DisplayOrder=100,Parent={}} end,OnDestroy=function(_,fn) cleanup=fn end}}
assert(loadfile("src/Features/CombatVisuals.lua"))()(context)
render()
assert(made[5].Color == color and made[5].Transparency == 0.2)
thickness = 4
transparency = 85
color = {}
render()
assert(made[5].Color == color and made[5].Transparency == 0.85, "appearance changes apply live")
local circle, highlight, dot=made[3],made[6],made[7]
assert(circle.Visible and circle.Size.X==200 and not highlight.Enabled)
assert(circle.Position.X==125/800 and circle.Position.Y==240/600, "IgnoreGuiInset circle aligns with raw cursor")
assert(made[5].Thickness==4, "thickness updates live")
mouse = {X=700,Y=500}
render()
assert(circle.Position.X==700/800 and circle.Position.Y==500/600, "circle follows cursor")
made[2].AbsolutePosition={X=10,Y=36}
render()
assert(circle.Position.X==690/800 and circle.Position.Y==464/600, "nonzero GUI origin is accounted for")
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
