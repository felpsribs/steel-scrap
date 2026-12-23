-- Exercita o material, o relógio e as entregas reais sem depender de uma GPU.
local fs,r,luau=require("@lune/fs"),require("@lune/roblox"),require("@lune/luau")
local env=table.clone(r)
local modules={}
local function load(name,shared)
	local path=(shared and "src/ReplicatedStorage/Steel/" or "src/StarterPlayer/StarterPlayerScripts/")..name..".luau"
	modules[name]=luau.load(fs.readFile(path),{environment=shared and table.clone(r) or env,debugName=name})()
	return modules[name]
end
local function get(t,k) return t[k] or k end
local heartbeat
env.warn=function(...) error(table.concat({...}," ")) end
local function connect(_,fn)
	assert(heartbeat==nil,"Mais de um relógio")
	heartbeat=fn
	return {Disconnect=function() heartbeat=nil end}
end
local input={TouchEnabled=false}
local steel={WaitForChild=get,Config="Config"}
env.game={GetService=get,ReplicatedStorage={Steel=steel,WaitForChild=get},UserInputService=input,GuiService={},
	RunService={IsStudio=function() return false end,Heartbeat={Connect=connect}}}
env.script={Parent={WaitForChild=get}}
env.require=function(k) return assert(modules[k],k) end
local V,S,P=r.Vector2.new,r.UDim2.fromScale,r.UDim2.fromOffset
local viewport
env.Instance={new=function(kind)
	local obj=r.Instance.new(kind)
	if obj:IsA("GuiObject") then
		obj.AbsoluteSize=viewport
		obj.AbsolutePosition=V(0,0)
	end
	return obj
end}
local clicks={}
local function press(b)
	assert(b and b.Active)
	clicks[b:GetDebugId()]()
end
for _,key in {"Activated","MouseEnter","MouseLeave","SelectionGained","SelectionLost","MouseButton1Down","MouseButton1Up"} do
	r.implementProperty("TextButton",key,function(obj)
		return {Connect=function(_,fn) if key=="Activated" then clicks[obj:GetDebugId()]=fn end end}
	end)
end
local C=load("Config",true)
-- Atribuição de imagens e recortes com IDs fictícios, sem buscar rede.
C.Casco,C.ArenaAtlas,C.ForjaAtlas=123,124,125
load("Robot",true)
load("Metal")
local W=load("Widgets")
local FX=W.fx
local E=load("Entrega")
env.game.RunService.RenderStepped={Connect=function() end}
env.game.GuiService.GetGuiInset=function() return V(0,58) end
input.GetLastInputType=function() return r.Enum.UserInputType.Keyboard end
modules.Assembly={} -- A câmera da bancada tem sua própria suíte.
load("Resources")
load("Insignia")
load("Forge")
local garage=load("Garage")
local hud=load("HUD")
local duels=load("Duels")
local central=load("Central")
local function nop() end
local function profile()
	local d={parts={},bag={},forged={},models={},paint=1,style=1,decal=1,shovel=1,name=1,number=7}
	for _,slot in C.Slots do
		d.parts[slot.key]=1
		d.bag[slot.key]={1,0,0,0,0}
		d.forged[slot.key]={}
	end
	return d
end
local d,new=profile(),profile()
assert(not E.detect(nil,d) and not E.detect(d,new))
new.models.LeftArm="Broca"
assert(not E.detect(d,new),"Equipar não é fabricar")
new.forged.LeftArm.Broca=true
local drill=E.detect(d,new)
assert(drill.model=="Broca" and drill.key=="LeftArm")
assert(not E.detect(new,new),"Entrega duplicada")
new=profile()
new.bag.Core[5]=1
local core=E.detect(d,new)
assert(core.tier==5 and core.key=="Core")
new=profile()
new.shovel=2
local upgrade=E.detect(d,new)
assert(upgrade.level==2 and not E.detect(new,d))
local function advance(seconds,hz)
	for _=1,math.ceil(seconds*hz) do if heartbeat then heartbeat(1/hz) end end
end
for _,size in {{800,360,30},{874,402,60},{1180,820,60},{1288,646,60},{1920,1080,144}} do
	local hz=size[3]
	viewport=V(size[1],size[2]-58)
	input.TouchEnabled=size[1]<1200
	local app=r.Instance.new("ScreenGui")
	local ui=W.frame(app,0,0,viewport.X,viewport.Y)
	local b=W.button(ui,"Fabricar",15,25,171,54,W.hot,function() end)
	assert(b.Aro.Image=="rbxassetid://123" and b.Liga.ScaleType==r.Enum.ScaleType.Slice)
	local art=W.icon(b,"Belt",0,0,55)
	assert(art.Icone.Image=="rbxassetid://125" and art.Icone.ImageRectOffset==V(256,128))
	assert(W.icon(b,22,0,0,20).Icone.Image=="rbxassetid://124")
	FX.shutter(ui,false)
	advance(.18,hz)
	local shutter=ui.Obturador
	assert(shutter:FindFirstChild("Solda") and shutter.cog.Rotation>0)
	FX.shutter(ui,true)
	FX.glint(b,W.ice)
	FX.slide(b,-45,0,.02)
	FX.dock(b,W.ice)
	FX.deposit(ui,b,20)
	advance(.2,hz)
	assert(b:FindFirstChild("Prensa") and b:FindFirstChild("Reflexo"))
	advance(1.6,hz)
	assert(not heartbeat and b.Position==P(15,25) and not ui:FindFirstChild("Obturador"))
	local panel=W.frame(ui,0,0,480,260,W.ink)
	W.plate(panel,W.ice)
	FX.live(panel,W.ice)
	FX.factory(panel,false)
	FX.gears(panel,P(70,45),72,W.hot)
	FX.scope(panel,155,W.ice)
	advance(.4,hz)
	assert(panel.Redutor.cog.Rotation~=0 and panel.Calibrador.Disco.Rotation~=0)
	panel:Destroy()
	advance(.15,hz)
	assert(not heartbeat,"Relógio sobreviveu ao painel")
	for _,reward in {drill,core,upgrade} do
		E.show(ui,reward,d)
		local cover=ui.Entrega
		assert(cover:FindFirstChild("ArteCrate",true).Visible)
		advance(.5,hz)
		assert(not cover:FindFirstChild("ArteCrate",true).Visible and cover:FindFirstChild("Solda",true))
		local view=cover:FindFirstChildWhichIsA("ViewportFrame",true)
		if reward.key then
			assert(view.WorldModel:FindFirstChild(reward.key))
			local cf=view:FindFirstChildOfClass("Camera").CFrame
			advance(.15,hz)
			assert(cf~=view:FindFirstChildOfClass("Camera").CFrame)
		else assert(not view) end
		advance(2.5,hz)
		assert(not ui:FindFirstChild("Entrega") and not heartbeat)
	end
	env.game.GuiService.SelectedObject=b
	E.show(ui,core,d)
	assert(env.game.GuiService.SelectedObject==ui.Entrega)
	press(ui.Entrega)
	assert(env.game.GuiService.SelectedObject==b)
	env.game.GuiService.SelectedObject=nil
	advance(.15,hz)
	assert(not heartbeat)
	FX.set(false)
	E.show(ui,core,d)
	FX.shutter(ui,false)
	FX.slide(b,20,20,0)
	assert(not heartbeat and not ui:FindFirstChild("Entrega") and b.Position==P(15,25))
	FX.set(true)
	-- Percorre as telas reais, sem os substitutos visuais da suíte Interface.
	d.credits,d.scrap,d.firsts,d.elo=275,{15,3,2,4,1},{},1000
	local function refresh() garage.draw(ui,d,nop,refresh,nop) end
	garage.open("Tools",nil,d)
	refresh()
	advance(1,60)
	for i=1,3 do
		press(ui:FindFirstChild("InventarioTab"..(i%3+1),true))
		advance(.49,hz)
		assert(ui:FindFirstChild(({"PecasHead","ModelosLeftArm","Material1"})[i],true))
	end
	press(ui:FindFirstChild("Loja",true))
	advance(1,60)
	local buy=assert(ui:FindFirstChild("ComprarPa",true))
	local frame=ui.PainelInventario
	local s=frame.UIScale.Scale
	assert(buy.Size.Y.Offset*s>=44 and buy.Active)
	local y=0
	local o=buy
	while o~=frame do y+=o.Position.Y.Offset o=o.Parent end
	assert(y+buy.Size.Y.Offset<=frame.Size.Y.Offset,"Compra fora da vista inicial")
	garage.clear()
	garage.open("Shop",1,d)
	refresh()
	advance(1,60)
	assert(ui:FindFirstChild("Peca",true))
	garage.clear()
	for _,group in {"Robots","Missions","More"} do
		for i=1,group=="More" and 1 or 3 do
			central.draw(ui,d,group,i,nop,nop,nop,nop)
			advance(.48,hz)
			local shell=ui[group]
			assert(shell:FindFirstChild("FecharCentral",true))
			if group=="Robots" then assert(shell:FindFirstChildWhichIsA("ViewportFrame",true)) end
		end
		central.clear()
		advance(.15,hz)
		assert(not heartbeat)
	end
	duels.show(ui,d,nop,nop,"Home")
	local solo=ui:FindFirstChild("Campaign",true)
	local multi=ui:FindFirstChild("PvP",true)
	assert(solo.Position.X.Offset<20 and multi.Position.X.Offset>388)
	advance(.8,60)
	assert(solo.Position.X.Offset==20 and multi.Position.X.Offset==388)
	assert(ui:FindFirstChild("Campaign",true))
	duels.clear()
	hud.draw(ui,ui,viewport,input.TouchEnabled and {x=viewport.X-95,y=viewport.Y-90},25,32,275,function(key,t,n)
		t.Text=key=="scrap" and "25 / 32" or n.." CR"
	end,nop,nop)
	advance(1,60)
	assert(ui.Jogar.Rotor.Rotation>0)
	ui:Destroy()
	advance(.15,hz)
	app:Destroy()
	assert(not heartbeat,"Painel fechado com efeitos ativos")
	table.clear(clicks)
	print("PASS | Efeitos, montagem, venda/coleta, peça em 3D, melhoria, interrupção e movimento reduzido",size[1],size[2],hz)
end
