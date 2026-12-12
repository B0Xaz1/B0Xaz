-- Vehicle flight lifecycle smoke test; not a vehicle physics simulation.
local function signal()
    local callbacks = {}
    return { Connect = function(_, fn)
        local entry = { fn = fn, live = true }; callbacks[#callbacks+1] = entry
        return { Disconnect = function() entry.live = false end }
    end, Fire = function() for _, e in ipairs(callbacks) do if e.live then e.fn() end end end }
end
local v = {}
v.__add = function(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
v.__mul = function(a,b) return Vector3.new(a.X*b,a.Y*b,a.Z*b) end
v.__index = function(a,k)
    local m = math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z)
    if k == "Magnitude" then return m end
    if k == "Unit" then return Vector3.new(a.X/m,a.Y/m,a.Z/m) end
end
Vector3 = { new = function(x,y,z) return setmetatable({X=x,Y=y,Z=z},v) end }
Vector3.zero = Vector3.new(0,0,0)
math.clamp = function(x,a,b) return math.max(a,math.min(b,x)) end
Enum = { KeyCode = {}, ContextActionResult = {Sink=1}, ContextActionPriority = {High={Value=1}},
    ActuatorRelativeTo={World=1}, VelocityConstraintMode={Vector=1}, OrientationAlignmentMode={OneAttachment=1}, PositionAlignmentMode={OneAttachment=1} }
for _, k in ipairs({"W","A","S","D","Q","E","Space","LeftControl","LeftShift","RightShift"}) do Enum.KeyCode[k]=k end
local made = {}
Instance = { new = function(class)
    local obj = {ClassName=class,Enabled=true,Destroy=function(self) self.Parent=nil end}
    made[#made+1]=obj; return obj
end }
local pre, removing, focus = signal(), signal(), signal()
local pressed = {}
local root = { Parent=true, Position=Vector3.zero, CFrame={Rotation={}} }
local seat = { AssemblyRootPart=root, IsA=function(_,c) return c=="VehicleSeat" end }
local human = {Health=100}
local player = {Character={FindFirstChildOfClass=function() return human end},CharacterRemoving=removing}
local bound, cleanup
local services = {
    Players={LocalPlayer=player}, RunService={PreSimulation=pre},
    Workspace={CurrentCamera={CFrame={LookVector=Vector3.new(0,0.6,-0.8),RightVector=Vector3.new(1,0,0)}}},
    UserInputService={WindowFocusReleased=focus,GetFocusedTextBox=function() end,IsKeyDown=function(_,k) return pressed[k] end},
    ContextActionService={BindActionAtPriority=function() bound=true end,UnbindAction=function() bound=false end},
}
game={GetService=function(_,n) return services[n] end}
local function control(value) return {GetValue=function() return value end,SetCallback=function(self,fn) self.callback=fn end} end
local c={VehicleFly=control(true),VehicleFlyKey=control("V"),VehicleFlySpeed=control(50)}
local context={Controls={Movement=c},UI={Notify=function() end,OnDestroy=function(_,fn) cleanup=fn end}}
assert(loadfile("src/Features/VehicleFly.lua"))()(context)
c.VehicleFlyKey.callback()
assert(not context.VehicleFlyActive, "driver seat required")
human.SeatPart=seat
pressed.W=true
c.VehicleFlyKey.callback()
assert(context.VehicleFlyActive and bound and made[2].VectorVelocity.Y>0)
pressed.LeftShift=true
pre:Fire()
assert(math.abs(made[2].VectorVelocity.Magnitude-100)<0.001, "VFly Shift adds 50")
pressed.LeftShift=false
pre:Fire()
assert(math.abs(made[2].VectorVelocity.Magnitude-50)<0.001, "VFly release restores base")
pressed.W=false
pressed.Space=true
pressed.LeftControl=true
pre:Fire()
assert(made[2].VectorVelocity.Magnitude==0, "jump/control must not move VFly vertically")
pressed.Space=false
pressed.LeftControl=false
pressed.E=true
pre:Fire()
assert(made[2].VectorVelocity.Y==50, "E ascends")
pressed.E=false
pressed.Q=true
pre:Fire()
assert(made[2].VectorVelocity.Y==-50, "Q descends")
pressed.Q=false
pre:Fire()
assert(made[3].Parent and made[4].Enabled and not made[2].Enabled, "idle hover")
human.SeatPart=nil
pre:Fire()
assert(not context.VehicleFlyActive and not bound)
for _,obj in ipairs(made) do assert(not obj.Parent) end
cleanup()
print("PASS: VFly seat gate, camera pitch, hover, seat exit, and cleanup")
