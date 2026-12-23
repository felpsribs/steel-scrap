-- Teste local dos pacotes recebidos por Battle e do ciclo de vida da câmera.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local env=table.clone(r)
local time,active,render,action,command=0,false
local bindings={}
local function signal(cls,event)
	r.implementProperty(cls,event,function(o)
		return {Connect=function(_,fn) bindings[o:GetDebugId()..event]=fn return {Disconnect=function() end} end}
	end)
end
for _,name in {"Activated","MouseLeave","InputBegan","InputEnded"} do signal("TextButton",name) end
env.Instance={new=function(name)
	local obj=r.Instance.new(name)
	if name=="Frame" then obj.AbsoluteSize=r.Vector2.new(812,375) end
	return obj
end}
local world=r.Instance.new("Workspace")
env.workspace=world
local cam=world.CurrentCamera
cam.CameraType=r.Enum.CameraType.Fixed
cam.FieldOfView=70
cam.CFrame=r.CFrame.new(1,3,7)
cam.Focus=r.CFrame.identity
cam.ViewportSize=r.Vector2.new(812,375)
r.implementMethod("Workspace","GetServerTimeNow",function() return time end)
r.implementMethod("Sound","Play",function() end)
local function child(t,k) return t[k] or k end
local steel={WaitForChild=child,Config="Config"}
local storage={WaitForChild=child,Steel=steel}
local prompts={Enabled=true}
local input={KeyboardEnabled=true,GetFocusedTextBox=function() end}
local keys={}
for _,k in {"InputBegan","InputEnded","WindowFocusReleased","TextBoxFocused","InputChanged"} do
 input[k]={Connect=function(_,f) keys[k]=f return {Disconnect=function()end} end}
end
local controls={BindActionAtPriority=function(_,_,f) action=f end,UnbindAction=function() action=nil end}
local player={WaitForChild=function() end,Character=r.Instance.new("Model")}
local body=r.Instance.new("Humanoid")
body.Parent=player.Character
local run={Heartbeat={Connect=function() return {Disconnect=function() end} end},RenderStepped={Connect=function(_,f)
	render=f
	return {Disconnect=function() render=nil end}
end},IsStudio=function() return false end}
local tween={Create=function(_,obj,_,props)
	return {Play=function() for k,v in props do obj[k]=v end end}
end}
env.game={GetService=child,RunService=run,ReplicatedStorage=storage,Players={LocalPlayer=player,GetPlayers=function() return {} end},
	UserInputService=input,GuiService={},ContextActionService=controls,ProximityPromptService=prompts,
	Debris={AddItem=function() end},TweenService=tween}
env.script={Parent={WaitForChild=child,FindFirstChild=function() end},WaitForChild=function() end}
env.task={spawn=function(f) f() end,delay=function() end}
env.TweenInfo={new=function() return {} end}
local root="src/StarterPlayer/StarterPlayerScripts/"
local modules={}
env.require=function(k) return assert(modules[k],k) end
local function load(name,shared)
	local path=(shared and "src/ReplicatedStorage/Steel/" or root)..name..".luau"
	modules[name]=luau.load(fs.readFile(path),{environment=shared and table.clone(r) or env,debugName=name})()
	return modules[name]
end
local C=load("Config",true)
load("Robot",true)
load("Metal")
load("Widgets")
load("Entrada")
load("Controls")
modules.Ring=luau.load(fs.readFile("src/ReplicatedStorage/Steel/Ring.luau"),{environment=env})()
load("PlayerCamera")
load("BoxingView")
local B=load("Battle")
local gui=r.Instance.new("ScreenGui")
local remote={FireServer=function(_,...) local a,b,c=... command=a.."/"..b..(type(c)=="string" and "/"..c or "") end}
B.init(gui,remote,function(on) active=on end)
local function text(pattern)
	for _,o in gui:GetDescendants() do
		if o:IsA("TextLabel") and o.Text:match(pattern) then return o end
	end
end
local function press(key) action(nil,r.Enum.UserInputState.Begin,{KeyCode=r.Enum.KeyCode[key]}) end
B.receive({kind="Queue"})
assert(active and not prompts.Enabled and text("BUSCANDO"))
local cancel=text("CANCELAR").Parent
bindings[cancel:GetDebugId().."Activated"]()
assert(command=="Fight/CancelSearch")
B.receive({kind="Exit"})
assert(not active and prompts.Enabled and not action and #gui:GetChildren()==0)
local parts={}
for _,slot in C.Slots do parts[slot.key]=1 end
local a=C.fighter({parts=parts,style=1,paint=1,number=1,name=1,decal=1,pose=3})
local b=C.fighter({parts=parts,style=2,paint=2,number=5,name=2,decal=1})
B.receive({kind="Queue"})
B.receive({kind="Start",a=a,b=b,side=1,pvp=false})
local state={hp=120,energy=100,wins=0,action="Idle",start=0,finish=0}
local function update(phase,deadline)
	local x,y=table.clone(state),table.clone(state)
 x.pos,y.pos=modules.Ring.origin(1),modules.Ring.origin(2)
 x.dir,y.dir=r.Vector3.zero,r.Vector3.zero
 B.receive({kind="State",match=1,at=time,phase=phase,untilTime=deadline,a=x,b=y,round=1})
	render(1/60)
end
update("Intro",8.55)
assert(cam.CameraType==r.Enum.CameraType.Scriptable and text("ENTRADA"))
time=3.5 render(.016)
assert(text("Sobrecarga"))
time=7.7 render(.016)
assert(text("Guarda de aço"))
command=nil
press("J")
assert(not command)
time=8.56 update("Count",10.86)
assert(not text("Guarda de aço") and text("PRIMEIRO A 3") and text("0%%"))
time=11 update("Fight",56)
-- O placar por quedas mantém o retorno visual do dano e da carga da suprema.
local meter=text("^0%%$").Parent
assert(meter:FindFirstChild("cog"))
state.hp,state.recover,state.meter=92,8,100
time=11.1 update("Fight",56)
assert(text("^Q$") and meter:FindFirstChild("Solda") and meter:FindFirstChild("Reflexo"))
local hits=0
for _,obj in gui:GetDescendants() do
	if obj.Name=="Solda" and obj.Parent~=meter then hits+=1 end
end
assert(hits==2,"Cada barra de vida deve sinalizar o próprio dano")
print("PASS | Barras espelhadas, dano e carga da suprema no placar por quedas")
command=nil
press("J")
assert(not command)
local io={UserInputType=r.Enum.UserInputType.MouseButton1}
keys.InputBegan(io,false)
keys.InputEnded(io)
assert(command=="Fight/Move/Left")
press("Q")
assert(command=="Fight/Move/Special")
keys.InputBegan({UserInputType=r.Enum.UserInputType.MouseButton2},false)
assert(command=="Fight/Move/Right")
press("One")
assert(command=="Fight/Wind/Left")
press("Space")
assert(command=="Fight/Move/Dodge")
press("F")
assert(command=="Fight/Guard")
local View=modules.BoxingView
local origin=r.Vector3.new(1200,3,0)
local n=0
for _,size in {r.Vector2.new(1280,720),r.Vector2.new(812,375),r.Vector2.new(390,844)} do
 for side=1,2 do
  for _,dist in {5.55,6.8,16.5} do
   for angle=0,315,45 do
    local u=r.CFrame.Angles(0,math.rad(angle),0).LookVector
    local scene={side=side,pos={-u*dist/2,u*dist/2},state={phase="Fight"}}
    local view,focus,fov=View.shot(scene,origin,size,1/60,1)
    local dir=(scene.pos[3-side]-scene.pos[side]).Unit
    assert(view.LookVector:Dot(dir)>.6 and (view.Position-origin-scene.pos[side]):Dot(dir)<-8)
    for i=1,2 do
     local p=view:PointToObjectSpace(origin+scene.pos[i]+r.Vector3.new(0,4,0))
     local x=.5-p.X/p.Z*.5*size.Y/size.X/math.tan(math.rad(fov/2))
     assert(p.Z<0 and (i==side and x<.5 or i~=side and x>.5) and x>.07 and x<.93,tostring(x))
    end
    scene.pos[1],scene.pos[2]=9.5*u,3.6*u
    scene.state={phase="End",a={hp=0},b={hp=10}}
    for t=0,10,.25 do
     view=View.shot(scene,origin,size,1/60,t)
     assert(view.Position.Y<17.5 and (t<1.5 or view.LookVector.Y<-.96))
    end
    scene.state={phase="Ultimate",movie=side}
    for t=0,10,.1 do
     view,focus,fov=View.shot(scene,origin,size,1/60,t)
     assert((focus-view.Position).Magnitude>2 and fov>35 and fov<100)
    end
    n+=1
   end
  end
 end
end
print("PASS |",n,"enquadramentos de luta, nocaute sob o telão e suprema nos dois lados")
B.receive({kind="Exit"})
assert(not active and not render and not action and prompts.Enabled)
assert(not world:FindFirstChild("LutadoresLocais") and #gui:GetChildren()==0)
assert(cam.CameraSubject==body and cam.CameraType==r.Enum.CameraType.Custom and cam.FieldOfView==70 and cam.CFrame==r.CFrame.new(1,3,7))
print("PASS | Battle, cancelamento, legendas, bloqueio de comandos, golpe e restauração da câmera")
