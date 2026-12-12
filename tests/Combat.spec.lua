-- Backend lifecycle smoke test; target math and Tool behavior need Roblox tests.
local function signal()
    local entries = {}
    return { Connect = function(_, fn)
        local e = {fn=fn,live=true}; entries[#entries+1]=e
        return {Disconnect=function() e.live=false end}
    end, Fire = function() for _,e in ipairs(entries) do if e.live then e.fn() end end end }
end
local player = {CharacterRemoving=signal(),GetMouse=function() return {X=0,Y=0} end}
local focused = signal()
local lost = signal()
local render, cleanup
local services = {
    Players={LocalPlayer=player,GetPlayers=function() return {player} end,PlayerAdded=signal(),PlayerRemoving=signal()},
    UserInputService={WindowFocused=focused,WindowFocusReleased=lost,GetFocusedTextBox=function() end},
    Workspace={},
    RunService={BindToRenderStep=function(_,_,_,fn) render=fn end,UnbindFromRenderStep=function() render=nil end},
}
Enum={RenderPriority={Camera={Value=200},Last={Value=2000}}}
game={GetService=function(_,name) return services[name] end}
local function control(value)
    return {GetValue=function() return value end, GetKey=function() return value end,
        SetCallback=function(self,fn) self.callback=fn end}
end
local c={AimKey=control("C"),AimMode=control("Hold"),Aimbot=control(false),AimAssist=control(false),TargetLock=control(false)}
assert(loadfile("src/Features/Combat.lua"))()({Controls={Combat=c},UI={OnDestroy=function(_,fn) cleanup=fn end}})
assert(render)
render(0.016) -- no camera is safe
lost:Fire()
render(0.016)
focused:Fire()
player.CharacterRemoving:Fire()
cleanup()
assert(not render, "unload must unbind camera callback")
print("PASS: combat missing-camera handling, focus, respawn, and unload")
