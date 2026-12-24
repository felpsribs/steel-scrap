-- Teste sem renderização do controlador de interface e da câmera da oficina.
-- O módulo Ranking tem seu próprio teste. Aqui exercitamos HUD, sem atalhos de viagem, chat, giro e textos.
local fs,luau,r=require("@lune/fs"),require("@lune/luau"),require("@lune/roblox")
local env=table.clone(r)
local function event()
	local actions={}
	return {Connect=function(_,f) table.insert(actions,f) return {Disconnect=function() local i=table.find(actions,f) if i then table.remove(actions,i) end end} end,
		fire=function(...) for _,f in actions do f(...) end end}
end
local function loadFile(path)
	return luau.load(fs.readFile("src/"..path..".luau"),{environment=env,debugName=path})()
end
local C=loadFile("ReplicatedStorage/Steel/Config")
local X
do
	local common=table.clone(env)
	common.script={Parent={Config="Config"}}
	common.require=function(k) assert(k=="Config") return C end
	X=luau.load(fs.readFile("src/ReplicatedStorage/Steel/Expansao.luau"),{environment=common,debugName="Expansao"})()
end
-- O perfil de teste sai do servidor real, para a interface nunca depender de campos inventados.
local data
do
	local mods,server={Config=C,Expansao=X},table.clone(env)
	server.game={ReplicatedStorage={Steel={Config="Config",Expansao="Expansao"}}}
	server.script={Parent={Economy="Economy",Jornada="Jornada",Bots="Bots"}}
	server.require=function(k) return assert(mods[k],k) end
	for _,name in {"Economy","Jornada","Bots"} do
		mods[name]=luau.load(fs.readFile("src/ServerScriptService/"..name..".luau"),{environment=server,debugName=name})()
	end
	data=mods.Economy.load()
	mods.Jornada.refresh(data)
	data.capacity,data.load=C.capacity(data),C.load(data)
end
local front="StarterPlayer/StarterPlayerScripts/"
local gui,closeRank,backdrop,main,scene,rail
local resized=event()
local created,labels,buttons={}, {}, {}
local function make(class,parent,props)
	local obj=props or {}
	obj.Parent=parent
	if class=="WorldModel" then obj.GetDescendants=function() return {} end end
	obj.IsDescendantOf=function(self,root) local p=self.Parent while p do if p==root then return true end p=p.Parent end return false end
	obj.SetAttribute=function(self,key,value) self[key]=value end
	obj.ClassName=class
	obj.AbsoluteSize=obj.AbsoluteSize or r.Vector2.new(390,780)
	obj.AbsolutePosition=r.Vector2.zero
	obj.CanvasPosition=r.Vector2.zero
	for _,name in {"MouseEnter","MouseLeave","MouseButton1Down","MouseButton1Up","SelectionGained","SelectionLost","Activated"} do obj[name]=event() end
	obj.InputBegan=event()
	obj.InputChanged=event()
	obj.Destroy=function(self) self.Parent=nil self.destroyed=true end
	obj.ClearAllChildren=function(self)
		for _,o in created do if o.Parent==self then o.Parent=nil o.destroyed=true end end
	end
	obj.GetPropertyChangedSignal=function() return resized end
	if obj.Name=="MainMenu" then main=obj end
	if obj.Name=="MenuScene" then scene=obj end
	if class=="Sound" then obj.Play=function()end end
	if obj.Name=="SteelScrap" then gui=obj end
	if obj.Name=="FundoOficina" then backdrop=obj end
	if obj.Name=="RecursosHUD" then rail=obj end
	if class=="UIScale" then parent.factor=obj.Scale end
	table.insert(created,obj)
	return obj
end
local function scaleOf(o)
	local s=1
	while o do s*=o.factor or 1 o=o.Parent end
	return s
end
local function alive(o)
	while o do
		if o.destroyed then return false end
		if o==rail then return rail.Enabled end
		if o==backdrop then return backdrop.Enabled end
		if o==gui or o==main or o==scene then return true end
		o=o.Parent
	end
	return false
end
local function latest(pred)
	for i=#created,1,-1 do
		local o=created[i]
		if alive(o) and pred(o) then return o end
	end
end
local W={make=make,line=function()end,shade=function()end,animate=function()end,tween=function()end,
	enamel=function()end,screenPrint=function()end,stripes=function()end,hazard=function()end,rivets=function()end,plate=function()end}
-- Este teste controla layout, foco e entrada. O relógio e as camadas
-- visuais reais são exercitados em Ferramentas/Metal.luau.
local function nop() end
W.fx={hub=nop,motion=function() return true end,gears=nop,glint=nop,key=nop,live=nop,set=nop,slide=nop,dock=nop,case=nop,
	scope=nop,shutter=nop,deposit=nop,weld=nop,preview=nop,spin=function(obj) return obj end,
	factory=function(p) return make("Frame",p) end,sprite=function(p) return make("ImageLabel",p) end}
for _,key in {"paper","ink","deep","edge","hot","blue","ice","green","steel","metal","red","dim"} do
	W[key]=r.Color3.fromRGB(#key*20,92,122)
end
function W.frame(p,x,y,w,h) return make("Frame",p,{w=w,h=h,x=x,y=y}) end
function W.tool(p,_,x,y,s) return make("Frame",p,{x=x,y=y,w=s,h=s}) end
function W.icon(p,_,x,y,s) return make("Frame",p,{x=x,y=y,w=s,h=s}) end
function W.label(p,txt,x,y,w,h,size,color)
	local o=make("TextLabel",p,{Text=txt,w=w,h=h,size=size,x=x,y=y,color=color})
	table.insert(labels,o)
	return o
end
function W.button(p,txt,x,y,w,h,color,fn)
	local o=make("TextButton",p,{TextLabel={Text=txt},txt=txt,activate=fn,x=x,y=y,w=w,h=h,holder=p})
	table.insert(buttons,o)
	return o
end
function W.hit(p,fn,x,y,w,h) return make("TextButton",p,{activate=fn,hit=true,x=x,y=y,w=w,h=h}) end
function W.reveal(_,_,s,v) if s then s.Scale=v end end
local input={LastInputTypeChanged=event(),TouchEnabled=true,InputBegan=event(),InputChanged=event(),InputEnded=event(),
	WindowFocusReleased=event(),GetFocusedTextBox=function()end}
local run={RenderStepped=event()}
local prompts={Enabled=true,PromptShown=event(),PromptHidden=event()}
local lastInput=r.Enum.UserInputType.Keyboard
input.GetLastInputType=function() return lastInput end
local core,log={}, {}
local chat=r.Enum.CoreGuiType.Chat
local native={GetCoreGuiEnabled=function(_,k)return core[k]~=false end,
	SetCoreGuiEnabled=function(_,k,v) core[k]=v if k==chat then table.insert(log,v) end end,SetCore=function()end}
local remote={OnClientEvent=event()}
local strikes,digs={},{}
function remote:FireServer(kind,...)
	assert(kind~="Station" and kind~="Travel","Atalho de viagem ativo")
	if kind=="BuyRobot" or kind=="EquipRobot" or kind=="Craft" or kind=="ApplyBuild" or kind=="Rename" or kind=="ForgeModel" or kind=="MountModel" or kind=="Travel" or kind=="Fight" or kind=="Customize" or kind=="Claim" or kind=="SellBag" or kind=="Deposit" or kind=="UpgradeStorage" or kind=="Demo" or kind=="Ascend" or kind:match("^Pet") then self.request={kind,...} end
	if kind=="Cavar" then table.insert(digs,...) end
	if kind=="QTE" then table.insert(strikes,{...}) end
	if kind=="Ready" then self.entries=(self.entries or 0)+1 end
	if kind=="Sell" or kind=="Upgrade" then self.request={kind,...} end
	if kind=="Sync" then self.OnClientEvent.fire("Profile",data,"Yard") end
end
local function child(t,k) return t[k] or k end
-- Botão de pulo simulado em PlayerGui.TouchGui.TouchControlFrame.JumpButton.
local jump
local function finder(t) return function(_,k) return t[k] end end
local frameT={} frameT.FindFirstChild=function(_,k) return k=="JumpButton" and jump or nil end
local touchGui={Enabled=true,FindFirstChild=function(_,k) return k=="TouchControlFrame" and frameT or nil end}
local playerGui={FindFirstChild=function(_,k) return k=="TouchGui" and touchGui or nil end}
local pl={CameraMinZoomDistance=.5,PlayerScripts={WaitForChild=function() return "PlayerModule" end,FindFirstChild=function() return "PlayerModule" end},CharacterAdded=event(),WaitForChild=child,FindFirstChildOfClass=function() return playerGui end}
local bound
local controls={
 BindActionAtPriority=function(_,name,fn) assert(name=="SteelStrike") bound=fn end,
 UnbindAction=function(_,name) assert(name=="SteelStrike") bound=nil end,
}
local services={GuiService={TouchControlsEnabled=true,GetGuiInset=function() return r.Vector2.new(0,58),r.Vector2.zero end},ContextActionService=controls,Players={LocalPlayer=pl,GetPlayers=function()return {pl}end,PlayerAdded=event()},RunService=run,UserInputService=input,StarterGui=native,ProximityPromptService=prompts}
local zones={}
local modules
local storage={WaitForChild=child,Channel=remote,FindFirstChild=function(_,k) return modules[k] and k or nil end}
env.game={GetService=child,ReplicatedStorage=storage}
storage.Steel=storage
for k,v in services do env.game[k]=v end
env.script={Parent=storage}
local pending={}
env.task={spawn=function(fn)fn()end,delay=function(_,fn) table.insert(pending,fn) end,wait=function()end}
local function flush()
	local n=0
	while #pending>0 and n<200 do n+=1 table.remove(pending,1)() end
end
local cam={ViewportSize=r.Vector2.new(1440,900),CameraType=r.Enum.CameraType.Fixed,FieldOfView=70,CFrame=r.CFrame.identity,Focus=r.CFrame.identity}
local swapped=event()
env.workspace={GetPropertyChangedSignal=function(_,name) assert(name=="CurrentCamera") return swapped end,CurrentCamera=cam,GetServerTimeNow=function()return .68 end,FindFirstChild=function()end}
local function worldRobot(label)
	for i=#created,1,-1 do
		local obj=created[i]
		if obj.Name==label and obj.Parent==env.workspace then return obj end
	end
end
local setFight
modules={Widgets=W,Config=C,Robot={piece=function(parent,spec,key) return make("Model",parent,{Name=key}),2 end,build=function(parent)return make("Model",parent,{PrimaryPart={}})end,pose=function()end,entrance=function(_,_,id) remote.preview=id end},
	Ranking={draw=function(_,close) closeRank=close end,clear=function() closeRank=nil end},
	Battle={init=function(_,_,active)setFight=active end,receive=function(a) if a.kind=="Start" then setFight(true) end end},
	Ambiente={apply=function(z) table.insert(zones,z) end},
	Pa={init=function()end,start=function()end}}
env.require=function(k)return assert(modules[k],k)end
local frozen=false
modules.PlayerModule={GetControls=function() return {Disable=function() frozen=true end,Enable=function() frozen=false end} end}
modules.Entrega=loadFile(front.."Entrega")
modules.PlayerCamera=loadFile(front.."PlayerCamera")
modules.Insignia=loadFile(front.."Insignia")
modules.Hangar=loadFile(front.."Hangar")
modules.MainMenu=loadFile(front.."MainMenu")
modules.Assembly=loadFile(front.."Assembly")
modules.Resources=loadFile(front.."Resources")
modules.HUD=loadFile(front.."HUD")
modules.Forge=loadFile(front.."Forge")
local Garage=loadFile(front.."Garage")
modules.Garage=Garage
modules.Duels=loadFile(front.."Duels")
modules.Central=loadFile(front.."Central")
modules.Excavate=loadFile(front.."Excavate")
modules.Expansao=X
modules.Painel=loadFile(front.."Painel")
modules.Colecao={update=function()end,clear=function()end} -- monta robôs no mundo; conferido no Studio
loadFile(front.."SteelScrap.client")
assert(zones[1]=="Shop","O menu usa a luz da oficina")
local function key(k,used) input.InputBegan.fire({KeyCode=r.Enum.KeyCode[k],UserInputType=r.Enum.UserInputType.Keyboard},used) end
local function frame()
	run.RenderStepped.fire(1/60)
	local bot=worldRobot("RoboMontagem")
	return bot and bot.PrimaryPart.CFrame.LookVector*10
end
local function settle(n) for _=1,n or 240 do run.RenderStepped.fire(1/60) end end
local function overlap(a,b)
	return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h
end
-- Tamanho efetivo aproximado: TextScaled não passa da altura da caixa.
local function checkText(since,where)
	local worst,which=99,nil
	for i=since,#labels do
		local o=labels[i]
		if alive(o) then
			local eff=math.min(o.size,o.Size and o.Size.Y.Offset or o.h)*scaleOf(o.Parent)
			if eff<worst then worst,which=eff,o.Text end
		end
	end
	for _,o in buttons do
		if alive(o) and o.txt~="" then
			local eff=math.min(16,o.h-4)*scaleOf(o.Parent)
			if eff<worst then worst,which=eff,o.txt end
		end
	end
	assert(worst>=12,string.format("%s: texto de %.1f px em '%s'",where,worst,tostring(which)))
	return worst
end
local function element(name)
	return assert(latest(function(o) return o.Name==name end),name)
end
assert(not services.GuiService.TouchControlsEnabled)
assert(frozen and main and not rail.Enabled and not gui.Enabled and not prompts.Enabled and not remote.entries)
assert(worldRobot("RoboMenu") and cam.CameraType==r.Enum.CameraType.Scriptable)
assert(not latest(function(o) return o.ClassName=="ViewportFrame" end))
for _,size in {{568,248},{640,270},{812,333},{1280,650},{1920,1020}} do
	main.AbsoluteSize=r.Vector2.new(size[1],size[2])
	cam.ViewportSize=main.AbsoluteSize
	resized.fire()
	run.RenderStepped.fire(.12)
	local board=element("Frame")
	local factor=latest(function(o) return o.Parent==board and o.ClassName=="UIScale" end).Scale
	assert(board.h*factor<=size[2] and board.w*factor<size[1]*.42)
	local target=cam.CFrame:PointToObjectSpace(r.Vector3.new(600,5.22,-3))
	local ratio=.5+target.X/(-2*target.Z*math.tan(math.rad(cam.FieldOfView*.5))*size[1]/size[2])
	assert(ratio>.66 and ratio<.76,"Robô fora do enquadramento")
end
print("PASS | Menu na oficina real com o robô enquadrado em cinco proporções")
key("B") key("Three") key("R")
assert(not Garage.state() and not closeRank and not remote.request)
run.RenderStepped.fire(1/30)
assert(latest(function(o) return o.Text=="JOGAR" end))
lastInput=r.Enum.UserInputType.Gamepad1
input.LastInputTypeChanged.fire(lastInput)
assert(services.GuiService.SelectedObject==element("PlayButton"))
element("SettingsButton").activate()
assert(element("SettingsPanel").Visible and not element("Frame").Visible)
element("SoundsToggle").activate()
element("SwayToggle").activate()
assert(latest(function(o) return o.Text=="Câmera móvel  •  Não" end))
assert(latest(function(o) return o.Text=="Sons do menu  •  Não" end))
key("ButtonB")
element("CreditsButton").activate()
assert(element("CreditsPanel").Visible and not element("SettingsPanel").Visible)
key("ButtonB")
lastInput=r.Enum.UserInputType.Keyboard
local function avatar()
	local proxy={ChildAdded=event(),DescendantAdded=event(),GetDescendants=function() return {} end,
		FindFirstChildOfClass=function(self,name) return self[name] end,FindFirstChild=function(self,name) return self[name] end,
		HumanoidRootPart={CFrame=r.CFrame.new(0,3,76),Position=r.Vector3.new(0,3,76),Parent=true}}
	pl.Character=proxy
	pl.CharacterAdded.fire(proxy)
	return proxy
end
local function attach(char)
	local humanoid={Health=100,CameraOffset=r.Vector3.zero,Parent=char,IsA=function(_,name) return name=="Humanoid" end}
	char.Humanoid=humanoid
	char.ChildAdded.fire(humanoid)
	return humanoid
end
local first=avatar()
local firstHum=attach(first)
assert(cam.CameraType==r.Enum.CameraType.Scriptable)
element("PlayButton").activate()
element("PlayButton").activate()
flush()
assert(services.GuiService.TouchControlsEnabled)
assert(not frozen and main.destroyed and scene.destroyed and gui.Enabled and prompts.Enabled and remote.entries==1)
assert(cam.CameraType==r.Enum.CameraType.Custom and cam.FieldOfView==43 and not worldRobot("RoboMenu") and zones[#zones]=="Yard")
assert(cam.CameraSubject==firstHum and firstHum.CameraOffset.Y>2)
assert(pl.CameraMinZoomDistance==.5)
first.HumanoidRootPart.Position=r.Vector3.new(0,3,58)
run.RenderStepped.fire(.016)
assert(cam.FieldOfView==70 and firstHum.CameraOffset.Magnitude<.01)
print("PASS | Zoom de chegada, altura do avatar e campo de visão restaurados após caminhar")
local nextChar=avatar()
local nextHum=attach(nextChar)
flush()
assert(cam.CameraSubject==nextHum and cam.CameraType==r.Enum.CameraType.Custom)
cam.CameraType=r.Enum.CameraType.Fixed
cam.CameraSubject=nil
swapped.fire()
assert(cam.CameraType==r.Enum.CameraType.Custom and cam.CameraSubject==nextHum)
assert(not frozen and main.destroyed and gui.Enabled and remote.entries==1)
print("PASS | Menu UIverse, controles bloqueados, configurações, créditos, entrada única e renascimento")
do
	local arrived=0
	local session=modules.MainMenu(function(name) return make("ScreenGui",{}, {Name=name}) end,function() arrived+=1 end)
	session(data,true)
	assert(arrived==1 and main.destroyed and scene.destroyed and not frozen)
	print("PASS | Transferência para PvP dispensa a tela inicial e libera os controles")
end
local function checkHUD(size,label)
	local w,h=size[1],size[2]
	local play,bar=element("Jogar"),element("Saldo")
	local mobile=input.TouchEnabled or w<720 or h<420
	local left,bag,store=element("Robôs"),element("Inventário"),element("Loja")
	local missions,side=element("Missões"),element(mobile and "Mais" or "Ranking")
	assert(not latest(function(o) return o.Name=="Carreira" or o.Name=="PvP" or o.Name=="AbrirFabricacao" or o.Name=="BuscarDuelo" end))
	assert(math.abs(play.x+play.w/2-w/2)<1 and play.y>=h*.55,label.." jogar")
	assert(rail.Enabled and rail.ScreenInsets==r.Enum.ScreenInsets.DeviceSafeInsets)
	assert(bar.Parent==(w<452 and play.Parent or rail))
	assert(math.abs(bar.x+bar.w/2-w/2)<1 and bar.y<=14,label.." saldo central")
	local scrap,coin=element("IconeRecurso6"),element("IconeRecurso0")
	local track,amount,value=element("Trilho"),element("TotalSucata"),element("TotalCreditos")
	for _,item in {scrap,coin,track,amount,value} do
		assert(item.Parent==bar and item.x>=0 and item.x+item.w<=bar.w and item.y>=0 and item.y+item.h<=bar.h)
	end
	assert(scrap.y==coin.y and amount.y==value.y and amount.x>scrap.x+scrap.w and value.x+value.w<scrap.x)
	assert(scrap.y+scrap.h<=track.y and amount.y+amount.h<=track.y)
	assert(left.x==store.x and (missions.x==side.x or missions.y==side.y) and left.x<play.x and play.x<side.x)
	assert(left.y==missions.y and side.y>=missions.y and store.y>left.y)
	local items={play,left,missions,bar,bag,store,side}
	if mobile then
		assert(bag.y==left.y and bag.x>left.x)
		assert(not latest(function(o) return o.Name=="Ajustes" or o.Name=="Ranking" end))
	else
		local gear=element("Ajustes")
		assert(bag.x==left.x and bag.y>left.y and store.y>bag.y and gear.y>side.y)
		local more=element("Mais")
		assert(more.x==side.x and more.y>side.y)
		table.insert(items,gear)
		table.insert(items,more)
	end
	for _,o in items do
		assert(o.w>=44 and o.h>=44,label.." alvo pequeno "..o.Name)
		if o~=bar and o~=play then
			local art=element("Icone"..o.Name)
			if o.Name~="Ajustes" then assert(not overlap(art,element("Legenda"..o.Name)),o.Name.." ícone e legenda") end
		end
	end
	local dig=latest(function(o) return o.Name=="Cavar" end)
	assert(not dig,"O botão de cavar deve ser nativo")
	if input.TouchEnabled then
		local jr=jump and {x=jump.AbsolutePosition.X,y=jump.AbsolutePosition.Y,w=jump.AbsoluteSize.X,h=jump.AbsoluteSize.Y}
			or (math.min(w,h)<500 and {x=w-95,y=h-90,w=70,h=70} or {x=w-170,y=h-210,w=120,h=120})
		jr.Name="Pulo"
		table.insert(items,jr)
		local pad=math.min(w,h)<500 and 104 or 188
		table.insert(items,{x=0,y=h-pad,w=pad,h=pad,Name="Analógico"})
	end
	for i,a in items do
		assert(a.x>=0 and a.y>=0 and a.x+a.w<=w and a.y+a.h<=h,label.." fora da tela "..a.Name)
		for j=i+1,#items do
			local b=items[j]
			assert(not overlap(a,b),label.." sobreposição "..a.Name.." / "..b.Name)
		end
	end
end
-- 1. Oito tamanhos: ranking, sem atalhos de viagem fora do pulo e do analógico, chat e atalhos.
for _,size in {{320,568},{375,812},{390,780},{640,320},{812,375},{1024,768},{1440,626},{1920,1080}} do
	gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
	local mark=#labels+1
	resized.fire()
	local label=size[1].."×"..size[2]
	checkHUD(size,label)
	if size[1]==375 then checkText(mark,"HUD 375×812") end
	element("Mais").activate()
	element("Ajustes").activate()
	element("Movimento").activate()
	element("Movimento").activate()
	element("Auto").activate()
	element("Auto").activate()
	element("Ranking").activate()
	assert(closeRank and not prompts.Enabled and core[chat]==false)
	resized.fire()
	closeRank()
	assert(not closeRank and prompts.Enabled and core[chat]==true)
	key("R",true) assert(not closeRank)
	key("R") assert(closeRank)
	key("R") assert(not closeRank)
	key("B") key("R") assert(closeRank)
	key("X") assert(not closeRank)
	key("DPadUp") assert(closeRank,label..": DPadUp não abriu o ranking")
	key("ButtonB") assert(not closeRank)
end
-- Botão de pulo real, maior e mais alto que o padrão.
for _,size in {{375,812},{812,375},{1024,768}} do
	jump={Visible=true,AbsolutePosition=r.Vector2.new(size[1]-150,size[2]-190),AbsoluteSize=r.Vector2.new(120,120)}
	gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
	resized.fire()
	checkHUD(size,"Pulo simulado "..size[1].."×"..size[2])
end
jump={Visible=true,AbsolutePosition=r.Vector2.new(530,88),AbsoluteSize=r.Vector2.new(100,100)}
gui.AbsoluteSize=r.Vector2.new(677,280)
resized.fire()
checkHUD({677,280},"Pulo elevado")
assert(element("Missões").y==element("Mais").y)
jump=nil
for _,touch in {false,true} do
	input.TouchEnabled=touch
	input.KeyboardEnabled=not touch
	for _,size in {{320,568},{375,812},{480,260},{568,272},{640,270},{720,340},{812,375},{844,390},{1024,768},{1280,672},{1420,743},{1920,1032}} do
		gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
		resized.fire()
		checkHUD(size,size[1].."x"..size[2].." toque="..tostring(touch))
	end
end
element("Jogar").activate()
local watch=assert(latest(function(o) return o.txt=="ASSISTIR" end))
watch.activate()
assert(remote.request[1]=="Fight" and remote.request[2]=="Watch")
remote.request=nil
key("X")
print("PASS | Jogar abre o menu e Assistir solicita a transmissão ao servidor")
for _,k in {"One","Two","Four","DPadLeft","DPadRight"} do key(k) end
assert(prompts.Enabled and not Garage.state())
element("Inventário").activate()
assert(not prompts.Enabled and not services.GuiService.TouchControlsEnabled)
key("X")
assert(prompts.Enabled and services.GuiService.TouchControlsEnabled)
core[chat]=false
key("R") key("X") assert(core[chat]==false)
core[chat]=true
setFight(true) key("R") assert(not rail.Enabled and not closeRank and not gui.Enabled and not core[chat])
assert(not services.GuiService.TouchControlsEnabled)
setFight(false) assert(gui.Enabled and core[chat] and services.GuiService.TouchControlsEnabled)
print("PASS | Créditos e carga centralizados, navegação lateral, HUD em 12 tamanhos com toque e teclado, portais sem atalhos, pulo, analógico, atalhos, DPadUp e chat")

-- Destinos do menu lateral e navegação interna com dados do perfil.
do
	local function visit(id) element(id).activate() end
	local function missing(id) return not latest(function(o) return o.Name==id end) end
	local function beacon()
		for _,obj in created do
			if obj.ClassName=="Highlight" and not obj.destroyed then return obj.Adornee.Name end
		end
	end
	local oldFind=env.workspace.FindFirstChild
	local world={FindFirstChild=function(_,k) return {Name=k,Position=r.Vector3.zero,Parent=env.workspace} end}
	env.workspace.FindFirstChild=function(_,name) if name=="SteelWorld" then return world end end
	for _,size in {{677,280,true},{750,323,true},{1179,761,true},{1452,714,false}} do
		input.TouchEnabled=size[3]
		gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
		resized.fire()
		checkHUD(size,"Navegação")
		remote.request=nil
		visit("Robôs")
		assert(element("Piloto").Text==C.fighter(data).name and element("Atributo1").Text==tostring(C.stats(data).hp))
		visit("RobotsTab2")
		assert(element("Encaixe1").Text==C.Rarities[data.parts.Head].name)
		visit("RobotsTab3")
		resized.fire()
		assert(element("Encaixe7").Text==C.Plans[2].price.." CR  +  "..C.Plans[2].cost.." sucata")
		assert(element("Localizar").h*scaleOf(element("Localizar"))>=44)
		visit("Localizar")
		assert(rail.Enabled and element("DestinoOficina") and not remote.request)
		assert(beacon()=="Portal_Shop")
		remote.OnClientEvent.fire("Profile",data,"Shop")
		assert(beacon()=="BancadaFabricacao")
		visit("DestinoOficina")
		assert(missing("DestinoOficina") and not beacon())
		remote.OnClientEvent.fire("Profile",data,"Yard")
		visit("Inventário")
		visit("InventarioTab2")
		for _,slot in C.Slots do element("Pecas"..slot.key) end
		visit("InventarioTab3")
		visit("Loja")
		assert(element("TituloInventario").Text=="LOJA DE FERRAMENTAS")
		visit("Loja")
		assert(element("ModelosLeftArm") and element("ModelosRightLeg"))
		visit("Sair")
		visit("Loja")
		assert(element("TituloInventario").Text=="LOJA DE FERRAMENTAS")
		key("X")
		-- Missões: a próxima da trilha primeiro, com resgate só quando pronta.
		visit("Missões")
		assert(missing("Resgatar_m1"))
		data.counts.dig=1
		remote.OnClientEvent.fire("Profile",data,"Yard")
		visit("Resgatar_m1")
		assert(table.concat(remote.request,"/")=="Claim/m1")
		data.counts.dig=nil
		visit("MissionsTab2") visit("MissionsTab3") visit("MissionsTab1")
		key("X")
		if input.TouchEnabled then visit("Mais") end
		visit("Ranking")
		assert(closeRank and not rail.Enabled)
		closeRank()
	end
	input.TouchEnabled=true
	env.workspace.FindFirstChild=oldFind
	resized.fire()
end
print("PASS | Navegação desktop e toque, abas, oficina sinalizada sem viagem, coleção, loja direta e recompensas reais")
-- E e X pertencem ao ProximityPrompt. O cliente não deve enviar uma segunda ação.
do
	local pr={}
	local hint=element("Dica")
	assert(hint.Visible)
	prompts.PromptShown.fire(pr)
	assert(not hint.Visible)
	for _,kind in {r.Enum.UserInputType.Keyboard,r.Enum.UserInputType.Touch,r.Enum.UserInputType.Gamepad1} do
		lastInput=kind
		key("E") key("ButtonX")
		run.RenderStepped.fire(.09)
		assert(not latest(function(o) return o.Name=="Cavar" end) and #digs==0)
	end
	prompts.PromptHidden.fire(pr)
	assert(hint.Visible)
	lastInput=r.Enum.UserInputType.Keyboard
	key("B") assert(not prompts.Enabled) key("X") assert(prompts.Enabled)
end
print("PASS | Aviso nativo sem botão extra, sem envio duplicado de E ou X e oculto nos menus")

-- 2. Entrar na luta com um painel aberto não reexibe o chat.
key("R") assert(closeRank and core[chat]==false)
table.clear(log)
remote.OnClientEvent.fire("Battle",{kind="Start"})
assert(not table.find(log,true),"O chat voltou por um instante ao iniciar a luta")
assert(core[chat]==false and not gui.Enabled)
setFight(false) assert(core[chat]==true and gui.Enabled)
flush()
assert(core[chat]==true)
print("PASS | Chat permanece oculto entre o painel e o início da luta e volta ao final")

-- Relógio, tecla de espaço, clique e toque. O acerto é confirmado pelo servidor.
local time=0
env.workspace.GetServerTimeNow=function() return time end
local d={id=11,period=1,start=0,rounds=3,target=.44,targets={.44,.71,.45},offset=144,window=.3}
remote.OnClientEvent.fire("Dig",3,d)
assert(not rail.Enabled)
local before=#created
key("R")
assert(not closeRank and latest(function(o) return o.Name=="Aviso" end))
for i,phase in d.targets do
 time=i-1+phase
 run.RenderStepped.fire(.018)
 local hit=latest(function(o) return o.Name=="Acertar" end)
 assert(hit)
 if i==1 then bound(nil,r.Enum.UserInputState.Begin)
 elseif i==2 then hit.InputBegan.fire({UserInputType=r.Enum.UserInputType.Touch})
 else input.InputBegan.fire({UserInputType=r.Enum.UserInputType.MouseButton1},false) end
 bound(nil,r.Enum.UserInputState.Begin)
 assert(#strikes==i and strikes[i][1]==11 and strikes[i][2]==i and strikes[i][3]=="Strike")
 remote.OnClientEvent.fire("DigHit",11,i,d.targets[i+1])
end
remote.OnClientEvent.fire("DigEnd",11)
flush()
key("R") assert(closeRank) key("X")
for _,size in {{568,250},{667,280},{844,337},{1366,720}} do
 gui.AbsoluteSize=r.Vector2.new(table.unpack(size))
 time=.18
 remote.OnClientEvent.fire("Dig",3,d)
 local panel=latest(function(o) return o.Name=="Relógio" end)
 assert(panel.w*scaleOf(panel)<=size[1] and panel.h*scaleOf(panel)<=size[2])
 remote.OnClientEvent.fire("DigMiss",11)
 assert(latest(function(o) return o.Text=="ERROU" end))
 remote.OnClientEvent.fire("DigEnd",11)
 assert(not alive(panel) and prompts.Enabled and not bound)
end
print("PASS | Relógio, mouse, espaço, toque, repetição, 4 telas e encerramento")

-- 4. Contadores animados.
gui.AbsoluteSize=r.Vector2.new(1024,768)
resized.fire()
data.credits=145
remote.OnClientEvent.fire("Profile",data,"Yard")
local credit=latest(function(o) return o.ClassName=="TextLabel" and o.Text=="45 CR" end)
assert(credit,"Contador de créditos não começou no valor anterior")
settle(120)
-- O botão de pulo pode provocar uma reconstrução do HUD durante a contagem.
assert(latest(function(o) return o.ClassName=="TextLabel" and o.Text=="145 CR" end),"Saldo atualizado não aparece na tela")
do
	local previous,level=data.carga,data.storage
	data.carga,data.storage,data.credits={160,0,0,0,0},5,1234567
	remote.OnClientEvent.fire("Profile",data,"Yard")
	settle(180)
	for _,size in {{640,270},{1454,685}} do
		gui.AbsoluteSize=r.Vector2.new(table.unpack(size))
		resized.fire()
		checkHUD(size,"Capacidade máxima")
		assert(element("TotalSucata").Text=="160 / 160" and element("TotalCreditos").Text=="1234567 CR")
		assert(element("Carga").w==element("Trilho").w)
	end
	data.carga,data.storage,data.credits=previous,level,145
	remote.OnClientEvent.fire("Profile",data,"Yard")
	settle(180)
end
print("PASS | Saldos animados, carga máxima e sete dígitos em duas resoluções")

-- 5. Oficina: arraste com zona morta, pausa do giro, atualização de perfil e setas.
pl.Character=nextChar
cam.CameraType=r.Enum.CameraType.Fixed
cam.CameraSubject=firstHum
remote.OnClientEvent.fire("Profile",data,"Shop")
assert(cam.CameraSubject==nextHum and cam.CameraType==r.Enum.CameraType.Custom)
assert(zones[#zones]=="Shop")
gui.AbsoluteSize=r.Vector2.new(375,812)
resized.fire()
local mark=#labels+1
local function ceiling(text)
	assert(backdrop.Enabled and backdrop.ScreenInsets==r.Enum.ScreenInsets.None and not backdrop.ClipToDeviceSafeArea)
	local heading
	for _,o in created do if o.Name=="TituloEstacao" then heading=o end end
	assert(heading and heading.Parent.Visible and heading.Text==text and heading.Parent.Size.Y.Offset==58)
	local exit=element("Sair")
	assert(exit.Parent==heading.Parent and exit.Position==r.UDim2.new(1,-16,.5,0))
	assert(exit.AnchorPoint==r.Vector2.new(1,.5) and exit.h>=44)
	for _,b in buttons do if alive(b) and b.txt=="Sair" then assert(b==exit) end end
	assert(heading.Position==r.UDim2.fromScale(.5,.5) and heading.AnchorPoint==r.Vector2.new(.5,.5))
	assert(heading.Parent.Parent.Parent==backdrop and heading.Parent.Parent.Size==r.UDim2.fromScale(1,1))
end
for _,k in {"One","Two","Four","DPadLeft","DPadRight"} do key(k) end
assert(not backdrop.Enabled and prompts.Enabled and not Garage.state())
remote.OnClientEvent.fire("Open","Shop",2)
ceiling("MONTAGEM")
flush()
assert(cam.CameraType==r.Enum.CameraType.Scriptable,"Uma chamada atrasada do portal tomou a câmera durante a Montagem")
assert(latest(function(o) return o.Text=="Rebite #07" end))
local start=Garage.state().goal
settle(60)
assert(math.abs(Garage.state().goal-start-math.pi/15)<1e-5,"O giro precisa levar 30 segundos por volta")
local area=latest(function(o) return o.Name=="GiroManual" end)
local rotate=latest(function(o) return o.txt=="Pausar giro" end)
local scroller=latest(function(o) return o.ClassName=="ScrollingFrame" end)
assert(area and rotate and scroller)
checkText(mark,"Oficina 375×812")
for _,b in buttons do
	if alive(b) and b.holder==area then
		local s=scaleOf(area)
		assert(b.w*s>=44 and b.h*s>=44,"Seta da prévia menor que 44 px")
	end
end
local a=frame() settle(30)
assert((a-frame()).Magnitude>.1,"O giro automático deveria estar ativo")
local function point(kind,x)
	return {UserInputType=r.Enum.UserInputType[kind],Position=r.Vector3.new(x,0,0)}
end
local finger=point("Touch",100)
area.InputBegan.fire(finger)
assert(scroller.ScrollingEnabled==false,"A rolagem deveria travar durante o gesto")
finger.Position=r.Vector3.new(103,0,0)
input.InputChanged.fire(finger)
assert(Garage.state().spin and not Garage.state().dragging,"Zona morta ignorada")
finger.Position=r.Vector3.new(180,0,0)
input.InputChanged.fire(finger)
assert(not Garage.state().spin and Garage.state().dragging,"O arraste deveria pausar o giro")
assert(rotate.TextLabel.Text=="Girar")
-- Perfil novo no meio do arraste: a prévia e o gesto continuam.
data.credits=150
remote.OnClientEvent.fire("Profile",data,"Shop")
resized.fire()
local area2=latest(function(o) return o.Name=="GiroManual" end)
assert(area2==area,"A prévia foi reconstruída durante a atualização")
assert(Garage.state().dragging,"O arraste foi perdido na atualização")
local goal=Garage.state().goal
finger.Position=r.Vector3.new(260,0,0)
input.InputChanged.fire(finger)
assert(math.abs(Garage.state().goal-goal)>.3,"O arraste parou de girar após a atualização")
input.InputEnded.fire(finger)
scroller=latest(function(o) return o.ClassName=="ScrollingFrame" end)
assert(not Garage.state().dragging and scroller.ScrollingEnabled==true)
settle()
local p1=frame() settle(60)
assert((p1-frame()).Magnitude<1e-3,"O ângulo escolhido não foi mantido após soltar")
assert(latest(function(o) return o.TextLabel and o.TextLabel.Text=="Girar" end),"O botão deveria oferecer Girar")
-- Mouse sem eventos intermediários.
area.InputBegan.fire(point("MouseButton1",100))
input.InputEnded.fire(point("MouseButton1",235))
settle()
local p2=frame()
assert((p1-p2).Magnitude>3)
-- Seta: pausa e gira 45° com transição.
local side
for _,b in buttons do if alive(b) and b.holder==area and b.txt=="›" then side=b end end
side.activate()
local mid=frame()
settle()
local p3=frame()
assert((p2-p3).Magnitude>3 and (mid-p3).Magnitude>.1,"A seta deveria girar suavemente")
-- Perder o foco encerra o gesto e devolve a rolagem.
area.InputBegan.fire(point("Touch",50))
input.WindowFocusReleased.fire()
assert(not Garage.state().dragging and scroller.ScrollingEnabled==true)
-- A impressora só pode ser aberta depois de sair do painel de montagem.
local function press(id) element(id).activate() end
local function absent(id) assert(not latest(function(o) return o.Name==id or o.txt==id end),id) end
area.InputChanged.fire({UserInputType=r.Enum.UserInputType.MouseWheel,Position=r.Vector3.new(0,0,1)})
assert(Garage.state().zoom>1)
press("Restaurar")
assert(Garage.state().zoom==1)
data.models={LeftArm="Base",RightArm="Base",LeftLeg="Base",RightLeg="Base"}
data.forged={LeftArm={},RightArm={},LeftLeg={},RightLeg={}}
data.scrap={18,7,2,0,0}
remote.OnClientEvent.fire("Profile",data,"Shop")
element("Montagem")
data.robotName="Fagulha"
remote.OnClientEvent.fire("Profile",data,"Shop")
local found=0
for _,o in labels do
 if alive(o) then
  assert(not o.Text:find("BAIA 01",1,true))
  if o.Text=="Fagulha #07" then found+=1 assert(o.Parent.y==12) end
 end
end
assert(found==1)
data.robotName=nil
absent("Fabricação")
key("Four")
absent("Fabricacao")
press("Aba2")
absent("ModeloBroca")
press("Sair")
gui.AbsoluteSize=r.Vector2.new(1440,900)
resized.fire()
assert(not backdrop.Enabled)
assert(cam.CameraSubject==nextHum and cam.CameraType==r.Enum.CameraType.Custom and not frozen and not worldRobot("RoboMontagem"))
print("PASS | Câmera Custom no personagem ativo após menu, respawn, portal e Montagem")
remote.OnClientEvent.fire("Open","Shop",1)
ceiling("FABRICAÇÃO")
element("Fabricacao")
absent("Montagem")
absent("GiroManual")
assert(Garage.state().pieces>=3,Garage.state().pieces)
local function checkStock()
 local bar=element("Estoque")
 for t=0,5 do
  local value=element("Saldo"..t)
  assert(value.Parent==bar and value.Text==tostring(t==0 and data.credits or data.scrap[t]))
  local graphic=assert(latest(function(o) return o.Parent==bar and o.Name=="IconeRecurso"..t end))
  for _,item in {graphic,value} do
   assert(item.x>=0 and item.x+item.w<=bar.w and item.y>=0 and item.y+item.h<=bar.h)
  end
  assert(not overlap(graphic,value))
 end
end
checkStock()
local function cost(id,t)
 local card=element("Cartao"..id)
 return latest(function(o) return o.Parent==card and o.Name=="Quantidade"..t end)
end
assert(cost("Marreta",1).Text=="18 / 14" and cost("Marreta",2).Text=="7 / 4")
assert(cost("Marreta",0).Text=="150 / 150" and not cost("Pistao",3))
data.scrap[3]=1
remote.OnClientEvent.fire("Profile",data,"Shop")
checkStock()
assert(cost("Marreta",3).Text=="1 / 2" and cost("Broca",3).Text=="1 / 1")
assert(cost("Marreta",3).color~=cost("Broca",3).color)
assert(element("ReceitaMarreta").txt=="Falta 1 liga de cobalto")
remote.request=nil
press("ReceitaMarreta")
assert(not remote.request)
press("AmpliarBroca")
checkStock()
assert(element("Quantidade3").Text=="1 / 1" and element("Quantidade0").Text=="150 / 110")
assert(Garage.state().pieces==1 and Garage.state().detail=="Broca")
absent("GiroManual")
press("AcaoPeca")
assert(table.concat(remote.request,"/")=="ForgeModel/3/Broca")
press("Voltar")
press("ReceitaBroca")
assert(table.concat(remote.request,"/")=="ForgeModel/3/Broca")
data.forged.LeftArm.Broca=true
data.scrap={8,3,0,0,0}
data.credits=40
remote.OnClientEvent.fire("Profile",data,"Shop")
checkStock()
assert(cost("Broca",0).Text=="40 / 110" and cost("Broca",3).Text=="0 / 1")
remote.request=nil
press("ReceitaBroca")
assert(not remote.request)
data.scrap={1,1,1,1,4}
remote.OnClientEvent.fire("Profile",data,"Shop")
press("Encaixe1")
press("Familia")
press("Ampliar2")
checkStock()
assert(element("Quantidade6").Text=="8 / 7")
for t=1,5 do assert(element("Consumo"..t).Text==(t==5 and "3" or "1")) end
press("Voltar")
print("PASS | Ícones, saldos, custo por receita, falta de material, atualização e mistura de sucatas")
for i=1,7 do
 press("Encaixe"..i)
 if C.kind(C.Slots[i].key) then press("Familia") end
 press("Receita2")
 assert(table.concat(remote.request,"/")=="Craft/"..i.."/2")
 if Garage.state().pieces<5 then press("Pagina1") end
 element("Receita0")
end
key("X")
remote.OnClientEvent.fire("Open","Shop",2)
press("Aba2")
press("ModeloBroca")
press("Aba1")
press("Cor2")
press("Aba3")
frame()
assert(remote.preview==1)
press("Aba4")
press("RobotOnix")
local saldo=data.credits
data.credits=0
press("RobotRessaca")
remote.request=nil
press("AcaoRobo")
assert(not remote.request)
data.credits=900
press("RobotOnix")
press("AcaoRobo")
assert(not remote.request)
press("AcaoRobo")
assert(remote.request[1]=="BuyRobot" and remote.request[2]=="Onix")
data.credits=saldo
press("Aba3")
press("poseNext")
frame()
assert(remote.preview==2 and data.pose==1)
press("Aplicar")
assert(remote.request[1]=="ApplyBuild")
local draft=remote.request[2]
assert(draft.pose==2 and draft.paint==2 and draft.models.LeftArm=="Broca" and draft.robot=="Rebite")
remote.request=nil
press("Restaurar")
press("Aplicar")
assert(not remote.request)
press("Nome")
element("NomeDigitado").Text="  Gavião  "
press("Avancar")
assert(not remote.request)
press("Avancar")
assert(remote.request[1]=="Rename" and remote.request[2]=="Gavião" and remote.request[3]==true)
press("Sair")
for _,size in {{375,812},{812,375},{640,320},{1440,900}} do
 gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
 resized.fire()
 lastInput=r.Enum.UserInputType.Gamepad1
 remote.OnClientEvent.fire("Open","Shop",2)
 assert(services.GuiService.SelectedObject.Name=="Aba1")
 ceiling("MONTAGEM")
 assert(worldRobot("RoboMontagem") and cam.CameraType==r.Enum.CameraType.Scriptable and frozen)
 key("ButtonR2")
 assert(Garage.state().zoom>1)
 for i=1,3 do press("Aba"..i) element("Sair") checkText(1,"Montagem "..i) end
 key("ButtonB")
 remote.OnClientEvent.fire("Open","Shop",1)
 element("Fabricacao")
 assert(services.GuiService.SelectedObject.Name=="Encaixe3")
 checkText(1,"Catálogo")
 checkStock()
 press("AmpliarMarreta")
 checkText(1,"Peça ampliada")
 checkStock()
 assert(Garage.state().pieces==1)
 press("Voltar")
 if Garage.state().pieces<3 then press("Pagina1") end
 element("Peca")
 press("Sair")
 lastInput=r.Enum.UserInputType.Keyboard
end
local function inventoryHeader()
	local header,exit,title=element("CabecalhoInventario"),element("Sair"),element("TituloInventario")
	local box=element("PainelInventario")
	assert(not rail.Enabled and backdrop.Enabled and not element("TituloEstacao").Parent.Visible)
	assert(header.Parent==box and header.w==box.w and header.y==0)
	assert(title.Parent==header and title.Text=="INVENTÁRIO" and title.x*2+title.w==header.w)
	assert(exit.Parent==header and exit.x+exit.w<=header.w and exit.x>header.w*.65)
	assert(exit.y+exit.h<=header.h and not overlap(title,exit))
	local stock=element("Estoque")
	assert(stock.Parent.Parent==box and stock.Parent.y>=header.h)
	assert(stock.Parent.y+stock.y+stock.h<=element("ConteudoInventario").Position.Y.Offset)
end
print("PASS | Estações separadas, receitas, câmera, controle, rascunho e confirmação do nome")
print("PASS | Fundo em tela cheia nas duas estações, título central, nome único acima do piloto e giro de 30 s")
gui.AbsoluteSize=r.Vector2.new(375,812)
resized.fire()
key("B")
checkText(1,"Inventário 375×812")
inventoryHeader()
checkStock()
assert(element("Capacidade").Text==C.load(data).." / "..C.capacity(data))
local saved=data.scrap
data.scrap={1,2,3,4,5}
for _,size in {{375,812},{640,320},{812,375},{1440,704},{1440,900},{1920,1080}} do
	gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
	resized.fire()
	inventoryHeader()
	checkStock()
	local panel=element("PainelInventario")
	local limit=size[1]>=1440 and .78 or 1
	local ph=panel.h*scaleOf(panel)
	assert(panel.w*scaleOf(panel)<size[1]*limit and ph<(size[2]+58)*limit)
	assert(panel.Position.X.Scale==.5 and panel.AnchorPoint==r.Vector2.new(.5,.5))
	local center=size[2]*panel.Position.Y.Scale+panel.Position.Y.Offset
	assert(center-ph*.5>=8 and center+ph*.5<=size[2]-8)
	if size[1]>=1440 then assert(math.abs(center+58-(size[2]+58)*.5)<1) end
	assert(element("Sair").h*scaleOf(panel)>=44)
	assert(element("Capacidade").Text==C.load(data).." / "..C.capacity(data))
	for i=1,5 do
		assert(element("IconeRecurso"..i).Parent==element("Material"..i))
		assert(element("Quantidade"..i).Text=="×"..i)
		assert(element("Vender"..i).txt=="Vender +"..i*C.Rarities[i].value.." CR")
		press("Vender"..i)
		assert(remote.request[1]=="Sell" and remote.request[2]==i)
	end
	press("Melhorar")
	assert(remote.request[1]=="Upgrade" and remote.request[2]==2)
end
local previousCredits=data.credits
for _,size in {{375,812},{640,320},{800,302},{874,344},{1180,762},{1288,588},{1920,1022}} do
	gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
	data.credits=10
	resized.fire()
	remote.request=nil
	press("Loja")
	assert(element("TituloInventario").Text=="LOJA DE FERRAMENTAS")
	checkText(1,"Loja "..size[1])
	press("ComprarPa")
	assert(not remote.request,"Compra sem créditos")
	data.credits=9999
	resized.fire()
	press("Pa5")
	press("ComprarPa")
	assert(not remote.request,"Compra fora de ordem")
	press("Pa2")
	press("ComprarPa")
	assert(table.concat(remote.request,"/")=="Upgrade/2")
	press("Loja")
	inventoryHeader()
end
data.credits=previousCredits
print("PASS | Vitrine em sete tamanhos, comparação, bloqueios, compra válida e retorno ao inventário")
data.scrap={0,0,0,0,0}
data.shovel=#C.Tools
resized.fire()
absent("Melhorar")
checkStock()
remote.request=nil
press("Vender1")
assert(not remote.request)
data.shovel=1
data.scrap=saved
print("PASS | Inventário compacto em seis telas, título e saída no próprio painel, seis saldos, capacidade, venda e pás")
press("Sair")
assert(not backdrop.Enabled and prompts.Enabled and rail.Enabled)
for _,size in {{375,812},{812,375},{640,320},{1440,900}} do
	gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
	resized.fire()
	checkHUD(size,"Oficina")
	local duel=element("Jogar")
	duel.activate()
	local function find(name) return assert(latest(function(o) return o.Name==name end),name) end
	find("Campaign").activate()
	find("Capitulo4").activate()
	assert(not latest(function(o) return o.Name=="Lutar" end))
	find("Capitulo1").activate()
	find("Lutar").activate()
	assert(table.concat(remote.request,"/")=="Fight/Campaign/1")
	key("X")
end
remote.request=nil
element("Jogar").activate()
element("Campaign").activate()
element("Capitulo1")
assert(not remote.request)
key("X")
element("Jogar").activate()
element("PvP").activate()
element("Enfileirar")
assert(not remote.request)
key("X")
key("Three")
latest(function(o) return o.Name=="PvP" end).activate()
remote.OnClientEvent.fire("Board",{{name="Piloto",points=1220}})
latest(function(o) return o.Name=="Enfileirar" end).activate()
assert(table.concat(remote.request,"/")=="Fight/PvP")
key("X")
print("PASS | Jogar único, campanha, PvP, tecla 3 e pose equipada por confirmação do servidor")
for _,size in {{705,280},{750,323},{1179,761},{1287,587},{1919,1021}} do
 gui.AbsoluteSize=r.Vector2.new(table.unpack(size))
 resized.fire()
 checkHUD(size,"Área útil do simulador")
 remote.OnClientEvent.fire("Open","Shop",1)
 local recipe=element("ReceitaMarreta")
 if size[2]<400 then
  assert(Garage.state().pieces==1 and recipe.h*scaleOf(recipe)>=44)
  press("Pagina1")
  press("AmpliarBroca")
  assert(Garage.state().detail=="Broca")
  press("Voltar")
  element("ReceitaBroca")
 end
 press("Sair")
 assert(services.GuiService.TouchControlsEnabled)
end
print("PASS | Áreas úteis do simulador, catálogo compacto e restauração dos controles virtuais")
key("R") assert(closeRank) key("X")
print("PASS | Giro: zona morta, pausa, ângulo mantido, perfil durante o arraste, setas ≥44 px e texto ≥12 px")
