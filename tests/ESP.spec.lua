-- ESP lifecycle smoke test; viewport geometry/Highlights require Roblox.
local function signal()
    local fn
    return {Connect=function(_, callback) fn=callback return {Disconnect=function() fn=nil end} end}
end
local made={}
Instance={new=function(class)
    local obj={ClassName=class,Destroy=function(self) self.destroyed=true end}
    made[#made+1]=obj; return obj
end}
UDim2={fromScale=function() return {} end}
Enum={RenderPriority={Camera={Value=200}}}
local localPlayer={}
local render,cleanup
local services={Players={LocalPlayer=localPlayer,GetPlayers=function() return {localPlayer} end,PlayerRemoving=signal()},
    Workspace={},RunService={BindToRenderStep=function(_,_,_,fn) render=fn end,UnbindFromRenderStep=function() render=nil end}}
game={GetService=function(_,name) return services[name] end}
local toggle={SetCallback=function(self,fn) self.callback=fn end}
local context={Controls={Visuals={ESP=toggle}},UI={GetScreenGui=function() return {} end,OnDestroy=function(_,fn) cleanup=fn end}}
assert(loadfile("src/Features/ESP.lua"))()(context)
assert(render and #made==2)
render()
toggle.callback(false)
cleanup()
assert(not render)
for _,obj in ipairs(made) do assert(obj.destroyed) end
print("PASS: ESP empty-player/missing-camera safety and render/container cleanup")
