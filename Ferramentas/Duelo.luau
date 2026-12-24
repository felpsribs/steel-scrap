-- Teste local dos pacotes recebidos por Battle e do ciclo de vida da câmera.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local env=table.clone(r)
local time,active,render,action,command=0,false
local bindings={}
local now=0
env.os={clock=function() return now end}
local function signal(cls,event)
	r.implementProperty(cls,event,function(o)
		return {Connect=function(_,fn) bindings[o:GetDebugId()..event]=fn return {Disconnect=function() end} end}
	end)
end
for _,name in {"Activated","MouseEnter","MouseLeave","InputBegan","InputEnded","SelectionGained","SelectionLost","MouseButton1Down","MouseButton1Up"} do signal("TextButton",name) end
signal("Frame","InputBegan")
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
load("CombatHUD")
load("Entrada")
load("Controls")
modules.Ring=luau.load(fs.readFile("src/ReplicatedStorage/Steel/Ring.luau"),{environment=env})()
load("PlayerCamera")
load("BoxingView")
local B=load("Battle")
local gui=r.Instance.new("ScreenGui")
local lastMove,lastPose
local remote={FireServer=function(_,...) local a,b,c=... if b=="Move" then lastMove=c elseif b=="Emote" then lastPose=c.id end command=a.."/"..b..(type(c)=="string" and "/"..c or "") end}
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
local curtain=gui:FindFirstChild("CorteEntrada",true)
local lights=world.LutadoresLocais
assert(curtain and curtain.BackgroundTransparency<.01)
time=1.8 render(.016)
assert(curtain.BackgroundTransparency==1 and lights.PrincipalEntrada.Light.Brightness>1)
local firstLight=lights.RecorteEntrada.Light.Color
assert(firstLight.B>firstLight.R)
time=3.5 render(.016)
assert(text("Sobrecarga"))
time=4.5 render(.016)
assert(curtain.BackgroundTransparency<.01)
time=7.7 render(.016)
assert(text("Guarda de aço"))
local secondLight=lights.RecorteEntrada.Light.Color
assert(secondLight.R>secondLight.B)
command=nil
press("J")
assert(not command)
time=8.56 update("Count",10.86)
assert(not gui:FindFirstChild("RodaEmotes",true).Visible and text("PRIMEIRO A 3") and text("0%%"))
assert(not lights:FindFirstChild("PrincipalEntrada") and not lights:FindFirstChild("RecorteEntrada"))
time=9.25 render(.016)
assert(not gui:FindFirstChild("CorteEntrada",true) and cam.FocoNoRingue.InFocusRadius==10)
time=10.85 render(.016)
local startShot=cam.CFrame
time=11 update("Fight",56)
assert((startShot.Position-cam.CFrame.Position).Magnitude<.001)
print("PASS | Entrada com recortes azul e vermelho, corte coberto, limpeza da luz e chegada ao ombro")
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
local emote=text("^EMOTES$")
local menu=gui:FindFirstChild("RodaEmotes",true)
local exit=gui:FindFirstChild("Sair",true)
local fightHUD=exit.Parent
local scale=menu.Disco:FindFirstChildOfClass("UIScale")
local card=gui:FindFirstChild("Levantar",true)
for _,wh in {{320,568},{390,844},{568,260},{812,375},{1280,720},{1920,1080}} do
 local w,h=wh[1],wh[2]
 fightHUD.AbsoluteSize=r.Vector2.new(w,h)
 render(.016)
 assert(360*scale.Scale<math.min(w,h))
 local ratio=card:FindFirstChildOfClass("UIScale").Scale
 assert(448*ratio<w and h-16-134*ratio>exit.Position.Y.Offset+exit.Size.Y.Offset)
end
fightHUD.AbsoluteSize=r.Vector2.new(812,375)
render(.016)
assert(exit.Position.X.Scale==.5 and exit.AnchorPoint.X==.5 and exit.Position.Y.Offset>=62)
assert(emote and #C.Emotes==4 and not menu.Visible)
local function activate(b) bindings[b:GetDebugId().."Activated"]() end
activate(emote.Parent)
assert(menu.Visible and menu.Disco and menu:FindFirstChild("Emote4",true))
press("DPadDown") press("ButtonA")
assert(command=="Fight/Emote" and lastPose==2 and not menu.Visible)
command=nil
press("X")
assert(menu.Visible and not command)
press("Q")
assert(not command)
press("Four")
assert(lastPose==4 and not menu.Visible)
press("X")
activate(menu:FindFirstChild("Emote3",true))
assert(lastPose==3 and not menu.Visible)
press("X") press("X")
press("X") press("One")
assert(lastPose==1)
assert(not menu.Visible)
press("DPadUp") press("ButtonB")
assert(not menu.Visible and not text("ABANDONAR"))
activate(exit)
assert(text("ABANDONAR"))
press("ButtonB")
assert(not text("ABANDONAR"))
local rails=0
for _,part in world.LutadoresLocais:GetChildren() do
 if part.Name=="Corda" then
  rails+=1
  assert(part.Transparency<=.53)
 end
end
assert(rails==24)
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
local function release(key) action(nil,r.Enum.UserInputState.End,{KeyCode=r.Enum.KeyCode[key]}) end
release("F")
release("Space")
local fighter,other=table.clone(state),table.clone(state)
fighter.pos,other.pos=modules.Ring.origin(1),modules.Ring.origin(2)
fighter.dir,other.dir=r.Vector3.zero,r.Vector3.zero
fighter.action,fighter.guard,fighter.finish="Block",100,time+1
local pkt={kind="State",match=1,round=1,at=time,phase="Fight",untilTime=time+210,a=fighter,b=other}
B.receive(table.clone(pkt))
render(.016)
local function guardAt(x)
 for _,o in world:GetDescendants() do
  if o:IsA("BillboardGui") and o.Name=="Guarda" and o.Enabled then
   local layer=o.Frame:GetChildren()
   local fill=layer[#layer]
   local gradient=fill:FindFirstChildOfClass("UIGradient")
   if gradient then assert(math.abs(gradient.Offset.Y-(.5-x))<.001)
   else assert(math.abs(fill.Size.Y.Scale-.55*x)<.001) end
   return
  end
 end
 error("Faltou o escudo")
end
guardAt(1)
press("Space")
assert(command=="Fight/Move/Dodge")
release("Space")
fighter.guard=63
B.receive(table.clone(pkt))
guardAt(.63)
fighter.recovery,fighter.hp,fighter.action,fighter.start,fighter.finish=0,0,"KO",time,time+C.Combat.fallTime
pkt.phase,pkt.riseAt,pkt.decision="End",fighter.finish,"DOWN!"
pkt.untilTime=pkt.riseAt+C.Combat.riseWindow
B.receive(table.clone(pkt))
render(.016)
local rise=gui:FindFirstChild("Levantar",true)
assert(not rise.Visible)
command=nil
press("Space")
assert(not command)
release("Space")
time=pkt.riseAt+.05
render(.016)
assert(rise.Visible and text("^LEVANTAR$") and text("%d%.%d s") and not text("/ 12") and not gui:FindFirstChild("Contagem",true).Visible)
press("Space")
assert(command=="Fight/Rise")
command=nil
press("Space")
assert(not command)
release("Space")
press("ButtonA")
assert(command=="Fight/Rise")
release("ButtonA")
command=nil
bindings[rise:GetDebugId().."Activated"]()
assert(command=="Fight/Rise")
fighter.recovery=.25
time=pkt.riseAt+5
B.receive(table.clone(pkt))
render(.016)
assert(text("MAIS RÁPIDO!"))
fighter.recovery=.5
time=pkt.riseAt+8.2
B.receive(table.clone(pkt))
render(.016)
assert(rise:FindFirstChild("Energia",true).Size.X.Scale==.5 and text("ÚLTIMA CHANCE"))
assert(math.abs(rise:FindFirstChild("TempoRestante",true).Size.X.Scale-.18)<.001)
fighter.rising,fighter.recovery=time,1
pkt.at=time
B.receive(table.clone(pkt))
render(.016)
assert(text("DE PÉ!") and not text("/ 12"))
command=nil
press("Space")
assert(not command)
time+=C.Combat.riseTime
render(.016)
assert(cam.CFrame.LookVector.Y>-.9)
print("PASS | Saída central, quatro emotes por X, toque e controle, recuperação confirmada e alerta final")
print("PASS | Guarda em 100% e 63%, esquiva durante a defesa, recuperação por teclado, controle e botão")
local View=modules.BoxingView
local origin=r.Vector3.new(1200,3,0)
for _,fps in {30,60,120} do
 for _,pause in {.019,.031,.057,.08} do
  local scene={freezeAt=1,pause=pause}
  local last=1
  for i=0,fps do
   local t=1+i/fps
   local vt=View.clock(scene,t)
   assert(vt>=last-.000001 and vt<=t)
   if t<=1+pause then assert(math.abs(vt-1)<.000001) end
   last=vt
  end
  assert(last==2 and not scene.freezeAt)
 end
end
for _,size in {{800,360},{874,402},{1180,820},{1920,1080},{1288,646},{390,844}} do
 local screen=r.Vector2.new(size[1],size[2])
 for side=1,2 do
  local scene={state={phase="Count"},side=side,presenting=1,pos={modules.Ring.origin(1),modules.Ring.origin(2)}}
  local previous
  for j=0,138 do
   local view,focus=View.shot(scene,origin,screen,1/60,j/60)
   if previous then assert((view.Position-previous.Position).Magnitude<.55) end
   assert((focus-view.Position).Magnitude>6)
   previous=view
  end
  scene.state.phase="Fight"
  local shoulder=View.shot(scene,origin,screen,1/60,0)
  assert((previous.Position-shoulder.Position).Magnitude<.001)
 end
end
print("PASS | Pausa sem salto no relógio e passagem para o combate em seis formatos de tela")
local n=0
for _,size in {r.Vector2.new(1280,720),r.Vector2.new(812,375),r.Vector2.new(390,844)} do
 for side=1,2 do
  for _,dist in {5.55,6.8,19,28.4} do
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
    scene.pos[1],scene.pos[2]=C.Ring.limit*u,(C.Ring.limit-6)*u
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
fighter.rising,fighter.recovery=nil,0
for _,watching in {false,true} do
 B.receive({kind="Start",a=a,b=b,side=watching and 1 or 2,pvp=true,watching=watching})
 pkt.at=time
 B.receive(table.clone(pkt))
 for i=1,10 do
  time=pkt.riseAt+i-.5
  render(.016)
  assert(gui:FindFirstChild("Contagem",true).Text==tostring(i))
  assert(not gui:FindFirstChild("Levantar",true).Visible)
 end
 command=nil
 press("Space")
 assert(not command)
 if watching then press("ButtonB") assert(command=="Fight/Cancel") end
 B.receive({kind="Exit"})
end
print("PASS | 24 cordas visíveis, emotes, contagem pública de 1 a 10 e cronômetro privado")
-- O último DOWN pode durar dez segundos antes de ser confirmado.
-- Quem assiste de qualquer canto deve ver o mesmo vencedor no mesmo tempo.
local pose=modules.Robot.pose
local calls={}
modules.Robot.pose=function(model,action,t,...)
 table.insert(calls,{action,t})
 return pose(model,action,t,...)
end
for _,winner in {1,2,0} do
 B.receive({kind="Start",a=a,b=b,side=1,pvp=true,watching=true})
 local x,y=table.clone(state),table.clone(state)
 x.pos,y.pos=modules.Ring.origin(1),modules.Ring.origin(2)
 x.dir,y.dir=r.Vector3.zero,r.Vector3.zero
 local start=time
 if winner==2 then x.hp,x.action,x.start,x.finish=0,"KO",start-11,start-10 end
 local result={kind="State",match=1,at=start,round=1,phase="End",final=true,a=x,b=y,
  decision=winner==2 and "K.O.!" or winner==1 and "POR PONTOS" or "EMPATE",
  winner=winner~=0 and winner or nil,untilTime=start+C.Combat.finish}
 B.receive(result)
 for _,p in {-.1,.1,.5,.99} do
  time=start+C.Combat.fallTime+p*(C.Combat.finish-C.Combat.fallTime)
  table.clear(calls)
  render(1/60)
  local show=p>0 and winner~=0
  assert(gui:FindFirstChild("Contagem",true).Visible==not show)
  assert(#calls==2)
  for i,call in calls do
   if show and i==winner then
    assert(call[1]=="Victory" and math.abs(call[2]-p)<.001)
    assert((cam.Focus.Position-origin-result[i==1 and "a" or "b"].pos).Magnitude<6)
   else assert(call[1]~="Victory") end
  end
 end
 B.receive({kind="Exit"})
end
modules.Robot.pose=pose
print("PASS | Câmera e gesto do vencedor por pontos e contagem, empate sem comemoração")
B.receive({kind="Start",a=a,b=b,side=1,pvp=true,watching=true})
update("Intro",time+8.55)
assert(text("01   /   AZUL") and not text("VOCÊ"))
B.receive({kind="Exit"})
input.TouchEnabled=true
input.KeyboardEnabled=false
B.receive({kind="Start",a=a,b=b,side=1,pvp=false})
update("Fight",time+100)
activate(gui:FindFirstChild("AbrirEmotes",true))
activate(gui:FindFirstChild("Emote4",true))
assert(lastPose==4)
for label,id in {LEVE="Left",FORTE="Right"} do
 local button=text("^"..label.."$").Parent
 local touch={UserInputType=r.Enum.UserInputType.Touch}
 local start=bindings[button:GetDebugId().."InputBegan"]
 start(touch)
 keys.InputEnded(touch)
 assert(lastMove==id)
 start(touch)
 now+=C.Ring.hold+.05
 render(.016)
 keys.InputEnded(touch)
 assert(lastMove==id.."Skill")
end
B.receive({kind="Exit"})
print("PASS | Toque curto e longo para os dois braços sem botões de habilidade")
print("PASS | Battle, cancelamento, legendas, bloqueio de comandos, golpe e restauração da câmera")

-- Convite direto e telas de liga, PvP e desafio em um celular de 800 × 360.
gui.AbsoluteSize=r.Vector2.new(800,360)
env.task.spawn=function(f) coroutine.wrap(f)() end
env.task.wait=coroutine.yield
local answered
local old=remote.FireServer
remote.FireServer=function(_,...) answered=table.concat({...},"/") end
B.receive({kind="Invite",from=77,name="Ana",untilAt=time+20})
local pop=assert(gui:FindFirstChild("Convite"))
assert(text("Ana desafiou você!"))
activate(pop:FindFirstChild("Aceitar",true))
assert(answered=="Fight/Accept/77" and not gui:FindFirstChild("Convite"))
B.receive({kind="Invite",from=78,name="Beto",untilAt=time+20})
activate(gui:FindFirstChild("Recusar",true))
assert(answered=="Fight/Decline/78" and not gui:FindFirstChild("Convite"))
B.receive({kind="Invite",from=79,name="Caio",untilAt=time-1})
assert(not gui:FindFirstChild("Convite"),"Convite vencido não fica na tela")
remote.FireServer=old

steel.Expansao="Expansao"
local common=table.clone(r)
common.script={Parent={Config="Config"}}
common.require=function() return C end
modules.Expansao=luau.load(fs.readFile("src/ReplicatedStorage/Steel/Expansao.luau"),{environment=common})()
env.game.GuiService={}
input.GamepadEnabled=false
local Duels=load("Duels")
local screen=r.Instance.new("Frame")
screen.Size=r.UDim2.fromOffset(800,360)
screen.AbsoluteSize=r.Vector2.new(800,360)
local starter=C.starter("Rebite")
local profile=table.clone(starter)
for k,v in {name=1,elo=1340,pvpWins=3,pvpLosses=2,campaignWins=5,campaignLosses=1,xp=0,regions={},garage={},credits=0,scrap={0,0,0,0,0},firsts={true,true,true,true,true}} do profile[k]=v end
local sent
local function show(page,chapter) Duels.show(screen,profile,function(...) sent=table.concat({...},"/") end,function() end,page,nil,chapter) end
local function get(name) return screen:FindFirstChild(name,true) end
local function touchable(name)
 local b=assert(get(name),name)
 assert(b.Size.Y.Offset*.815>=44 and b.Size.X.Offset*.815>=44,name)
 return b
end
local function has(pattern)
 for _,o in screen:GetDescendants() do if o:IsA("TextLabel") and o.Text:find(pattern) then return true end end
end
show("Home")
assert(not get("Chefe"))
profile.boss={hp=450,max=900,untilAt=0}
show("Home")
assert(has("50%%"))
activate(touchable("Chefe"))
assert(sent=="Fight/Boss")
show("Campaign")
assert(touchable("Capitulo6") and touchable("LigaAnterior") and touchable("LigaSeguinte") and not get("Lutar") and has("nível 26"))
activate(get("LigaAnterior"))
assert(get("Capitulo5") and not get("Capitulo6") and get("Lutar") and has("LIGA DE SUCATA") and not get("LigaAnterior"))
activate(get("Lutar"))
assert(sent=="Fight/Campaign/5")
show("Campaign",31)
assert(touchable("Capitulo31") and not get("LigaSeguinte") and not get("Lutar"))
show("PvP")
assert(has("Ouro") and has("160 pontos até Platina") and has("Não vale pontos"))
activate(touchable("Casual"))
assert(sent=="Fight/PvP/Casual")
env.game.Players.GetPlayers=function() return {player,{UserId=9,DisplayName="Dora"}} end
activate(touchable("Desafio"))
activate(touchable("Desafiar9"))
assert(sent=="Fight/Invite/9" and has("Dora"))
Duels.clear()
print("PASS | Convite aceito, recusado e vencido; ligas, chefe, casual e desafio com toque de 44 px em 800 × 360")
