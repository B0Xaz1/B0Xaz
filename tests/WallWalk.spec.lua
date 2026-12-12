-- Lifecycle smoke test only; wall contact/orientation require Roblox physics.
local function signal()
    local entries = {}
    return { Connect = function(_, fn)
        local e={fn=fn,live=true}; entries[#entries+1]=e
        return {Disconnect=function() e.live=false end}
    end, Fire=function() for _,e in ipairs(entries) do if e.live then e.fn() end end end }
end
local pre, focus, removing = signal(), signal(), signal()
local player={CharacterRemoving=removing}
local services={Players={LocalPlayer=player},RunService={PreSimulation=pre},
    UserInputService={WindowFocusReleased=focus},Workspace={}}
game={GetService=function(_,name) return services[name] end}
Vector3={new=function() return {} end}
local enabled=false
local toggle={GetValue=function() return enabled end,SetCallback=function(self,fn) self.callback=fn end}
local cleanup
local context={Controls={Movement={WallWalk=toggle,Float={GetValue=function() return false end},NoClip={GetValue=function() return false end}}},UI={OnDestroy=function(_,fn) cleanup=fn end}}
assert(loadfile("src/Features/WallWalk.lua"))()(context)
pre:Fire()
enabled=true
pre:Fire() -- no character is safe
focus:Fire()
removing:Fire()
toggle.callback(false)
cleanup()
pre:Fire()
assert(not context.WallWalkActive)
print("PASS: Wall Walk missing-character safety, disable, focus, respawn, and unload")
