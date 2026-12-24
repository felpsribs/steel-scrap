-- Regiões, NPCs, Carga Perdida e chefe cooperativo sobre o mapa real, sem serviços do Roblox.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local game=r.deserializePlace(fs.readFile("Steel Scrap.rbxl"))
local world=game.Workspace.SteelWorld
local V=r.Vector3.new
local clock,queue=0,{}
local function advance(n)
	local goal=clock+n
	while true do
		table.sort(queue,function(a,b) return a[1]<b[1] end)
		if not queue[1] or queue[1][1]>goal then break end
		local item=table.remove(queue,1)
		clock=item[1]
		item[2]()
	end
	clock=goal
end
local function resume(th,...)
	local ok,err=coroutine.resume(th,...)
	if not ok then error(debug.traceback(th,err)) end
end
r.implementMethod("Workspace","GetServerTimeNow",function() return clock end)
local env=table.clone(r)
env.game,env.workspace=game,game.Workspace
env.task={
	delay=function(n,fn) table.insert(queue,{clock+n,function() resume(coroutine.create(fn)) end}) end,
	wait=function(n) local th=coroutine.running() table.insert(queue,{clock+n,function() resume(th) end}) coroutine.yield() end,
	spawn=function(fn,...) resume(coroutine.create(fn),...) end,
}
math.randomseed(7741)
local rng={NextNumber=function(_,a,b) return (a or 0)+math.random()*((b or 1)-(a or 0)) end,NextInteger=function(_,a,b) return math.random(a,b) end}
env.Random={new=function() return rng end}
local modules={}
env.require=function(o) return assert(modules[o.Name],o.Name) end
local function load(path,name,parent)
	if not parent:FindFirstChild(name) then
		local m=r.Instance.new("ModuleScript")
		m.Name,m.Parent=name,parent
	end
	env.script=parent[name]
	modules[name]=luau.load(fs.readFile(path..name..".luau"),{environment=table.clone(env),debugName=name})()
	return modules[name]
end
local steel,server=game.ReplicatedStorage.Steel,game.ServerScriptService
local C=load("src/ReplicatedStorage/Steel/","Config",steel)
local X=load("src/ReplicatedStorage/Steel/","Expansao",steel)
local Layout=load("src/ServerScriptService/","MineLayout",server)
local R=load("src/ServerScriptService/","Regioes",server)
local M=load("src/ServerScriptService/","Mundo",server)

-- Jogadores simulados e contexto mínimo do servidor.
local prompts,opened,said,granted,announced={},{},{},{},{}
local expired=0
local records,zones={},{}
local ctx={records=records,zones=zones,world={spawns={Yard=r.CFrame.new(0,3.5,76),Shop=r.CFrame.new(591,3.5,15)}},
	prompt=function(part,title,caption,range,fn) prompts[part]={title=title,caption=caption,range=range,fn=fn} return part end,
	open=function(p,page) table.insert(opened,{p,page}) end,
	notice=function(p,msg) table.insert(said,{p,msg}) end,
	announce=function(msg) table.insert(announced,msg) end,
	bossExpired=function() expired+=1 end,
	grant=function(p,kind,payload) if p.full then return false end table.insert(granted,{p=p,kind=kind,data=payload}) end}
local function player(name,zone,pos)
	local char=r.Instance.new("Model")
	local hum=r.Instance.new("Humanoid")
	hum.Health,hum.Parent=100,char
	local root=r.Instance.new("Part")
	root.Name,root.Position,root.Parent="HumanoidRootPart",pos or V(0,3,76),char
	local p={Name=name,Character=char}
	records[p],zones[p]={},zone
	return p,root
end
M.start(ctx)

-- Ferro Velho: NPCs fora do corredor, do spawn e do portal, e pilhas desviando deles.
local yard,shop=world.Yard,world.Shop
local function boxes(folder)
	local list={}
	for _,p in folder:GetDescendants() do
		if p:IsA("BasePart") then
			assert(p.Anchored and not p.CanTouch,p:GetFullName())
			local s=p.Size.Magnitude/2
			local _,_,_,xx,xy,xz,_,_,_,zx,zy,zz=p.CFrame:GetComponents()
			local h=p.Size*.5
			table.insert(list,{p=p,x=p.CFrame.X,z=p.CFrame.Z,y=p.CFrame.Y,r=s,
				w=math.abs(xx)*h.X+math.abs(xy)*h.Y+math.abs(xz)*h.Z,d=math.abs(zx)*h.X+math.abs(zy)*h.Y+math.abs(zz)*h.Z})
		end
	end
	return list
end
local function touches(b,x,z,pad) return math.abs(b.x-x)<b.w+pad and math.abs(b.z-z)<b.d+pad end
local count={}
for name,root in {Yard=yard,Shop=shop} do
	local spawn=ctx.world.spawns[name].Position
	local list=boxes(root.Estacoes)
	count[name]=#list
	for _,b in list do
		assert(not touches(b,spawn.X,spawn.Z,4),name.." chegada ocupada: "..b.p.Name)
		if name=="Yard" then assert(not (math.abs(b.x)-b.w<5 and b.z+b.d>46),"Corredor estreito: "..b.p.Name) end
	end
	for _,p in root:GetDescendants() do
		if p.Name:match("^Portal_") or p.Name=="Bancada" and p:IsA("BasePart") or p.Name=="BancadaFabricacao" then
			for _,b in list do assert(not touches(b,p.CFrame.X,p.CFrame.Z,5),name.." porta ocupada: "..b.p.Name) end
		end
		-- Colisão nova não atravessa colisão existente do cenário.
		if p:IsA("BasePart") and p.CanCollide and p.Name~="Pátio" and not p:IsDescendantOf(root.Estacoes) and p.Size.Y>1.5 and not p:IsDescendantOf(world.Yard.Depositos) then
			for _,b in list do
				if b.p.CanCollide then
					local v=p.CFrame:PointToObjectSpace(b.p.CFrame.Position)
					local s=p.Size*.5
					assert(not (math.abs(v.X)<s.X and math.abs(v.Y)<s.Y and math.abs(v.Z)<s.Z),name.." estação dentro de "..p.Name)
				end
			end
		end
	end
end
for zone,kinds in {Yard={"Vendor","Depot","Promoter","Missions","Terminal","Boss"},Shop={"Bots","Terminal","Cores"}} do
	for _,kind in kinds do
		local found
		for part in prompts do if part:IsDescendantOf(world[zone]) and part:GetAttribute("Estacao")==kind then found=part end end
		assert(found,zone.." "..kind)
	end
end
local nodes={}
for _,p in yard.Depositos:GetDescendants() do if p.Name:match("^Node%d+$") then table.insert(nodes,p) end end
local layout=Layout.new(nodes,rng,game.ServerStorage)
local yardStations=boxes(yard.Estacoes)
for _=1,60 do
	for _,node in nodes do
		layout.hide(node)
		assert(layout.place(node,{}),"Ferro Velho sem espaço")
		for _,b in yardStations do assert(not touches(b,node.CFrame.X,node.CFrame.Z,2),"Pilha sobre "..b.p.Name) end
	end
end
print("PASS | Ferro Velho e Oficina: 5 NPCs, estações",count.Yard,count.Shop,"peças; 1.200 pilhas sem sobreposição")

-- Estações: prompt abre a página certa e a proximidade é conferida por zona.
local ana,anaRoot=player("Ana","Yard")
local function station(zone,kind)
	for part,pr in prompts do
		-- Caixas recolhidas já foram destruídas e não respondem a consultas.
		if not pcall(function() return part.Name end) then prompts[part]=nil continue end
		if part:IsDescendantOf(world[zone]) and part:GetAttribute("Estacao")==kind then return part,pr end
	end
end
for kind,page in {Vendor="Vendor",Depot="Depot",Terminal="Map",Promoter="Leagues",Missions="Missions"} do
	local part,pr=station("Yard",kind)
	anaRoot.Position=part.CFrame.Position+V(3,0,3)
	assert(M.near(ana,kind) and M.near(ana,kind,"Yard") and not M.near(ana,kind,"Shop"))
	pr.fn(ana)
	assert(opened[#opened][1]==ana and opened[#opened][2]==page)
	anaRoot.Position=part.CFrame.Position+V(20,0,0)
	assert(not M.near(ana,kind))
end
local _,shopPrompt=station("Shop","Bots")
local before=#opened
shopPrompt.fn(ana) assert(#opened==before,"Estação de outra zona respondeu")
assert(M.near(ana,"Map")==M.near(ana,"Terminal") and M.near(ana,"Nada")==false)
print("PASS | Prompts, páginas e proximidade no servidor")

-- As quatro regiões, com o piso real de cada uma.
for _,id in X.RegionOrder do
	if id=="Yard" then continue end
	local record=M.ensure(id)
	assert(record==M.ensure(id) and world:FindFirstChild(id)==record.folder and #record.nodes==R.Nodes)
	local center,parts,meshes=X.Regions[id].center,0,0
	assert(M.spawn(id).Position==center+V(0,3.5,72) and ctx.world.spawns[id])
	local owned={}
	for _,p in world.Yard:GetDescendants() do if p:IsA("MeshPart") then owned[p.MeshId]=true end end
	local lights=0
	for _,p in record.folder:GetDescendants() do
		assert(not p:IsA("CFrameValue"))
		if p:IsA("PointLight") then lights+=1 end
		if p:IsA("BasePart") then
			parts+=1
			assert(p.Anchored and not p.CanTouch,p.Name)
			if p:IsA("MeshPart") then meshes+=1 assert(owned[p.MeshId],"Malha nova em "..id) end
		end
	end
	assert(parts<=350 and lights<=12,id.." "..parts.." "..lights)
	for kind in {Vendor=1,Depot=1,Terminal=1,Promoter=1,Missions=1} do assert(record.stations[kind] and prompts[record.stations[kind]],id..kind) end
	local grid=Layout.new(record.nodes,rng,game.ServerStorage,record.layout)
	-- Mesma largura de avatar usada no teste do Ferro Velho.
	local blocked,all={},boxes(record.folder)
	local function key(x,z) return x*1000+z end
	for _,b in all do
		if not b.p.CanCollide or b.p.Name=="Pátio" or b.p:IsDescendantOf(record.folder.Depositos) then continue end
		local s=b.p.Size*.5
		for x=math.floor(b.x-b.w-2),math.ceil(b.x+b.w+2) do for z=math.floor(b.z-b.d-2),math.ceil(b.z+b.d+2) do
			local v=b.p.CFrame:PointToObjectSpace(V(x,2.5,z))
			if math.abs(v.X)<s.X+1.7 and math.abs(v.Z)<s.Z+1.7 and math.abs(v.Y)<s.Y+2.38 then blocked[key(x-center.X,z)]=true end
		end end
	end
	local seen,list={},{{0,72}}
	assert(not blocked[key(0,72)],"Chegada bloqueada em "..id)
	local i=1
	while list[i] do
		local c=list[i] i+=1
		for _,v in {{1,0},{-1,0},{0,1},{0,-1}} do
			local x,z=c[1]+v[1],c[2]+v[2]
			local k=key(x,z)
			if math.abs(x)<92 and math.abs(z)<87 and not blocked[k] and not seen[k] then seen[k]=true table.insert(list,{x,z}) end
		end
	end
	assert(not seen[key(0,86)] and not seen[key(91,0)],"Limite aberto em "..id)
	for _,s in record.stations do
		local p=s.CFrame.Position
		assert((p-record.spawn.Position).Magnitude<34)
		local ok=false
		for dx=-6,6 do for dz=-6,6 do if seen[key(math.round(p.X-center.X)+dx,math.round(p.Z)+dz)] then ok=true end end end
		assert(ok,"Estação sem acesso")
	end
	local static={}
	for _,b in all do
		if not b.p:IsDescendantOf(record.folder.Depositos) and b.y+b.p.Size.Y/2>.72 and b.y<5.4 and b.p.Name~="Limite" and b.p.Name~="Fundo" and b.p.Name~="Pátio" then table.insert(static,b) end
	end
	local zonesHit={}
	for cycle=1,40 do
		for _,node in record.nodes do
			grid.hide(node)
			assert(grid.place(node,{record.spawn.Position}),id.." sem espaço")
			local p=node.CFrame.Position
			assert(seen[key(math.round(p.X-center.X),math.round(p.Z))],id.." pilha inacessível")
			assert((p-record.spawn.Position).Magnitude>16)
			for _,s in record.stations do assert((p-s.CFrame.Position).Magnitude>6,"Pilha sobre estação") end
			for _,o in record.nodes do
				if o~=node and (cycle>1) then assert((o.CFrame.Position-p).Magnitude>=17.99) end
			end
			assert(node.Parent.Parent==record.folder.Depositos and node.Parent.PrimaryPart==node)
			zonesHit[(p.X>center.X and 1 or 0)+(p.Z>0 and 2 or 0)]=true
		end
	end
	assert(zonesHit[0] and zonesHit[1] and zonesHit[2] and zonesHit[3],"Distribuição limitada")
	print("PASS | "..X.Regions[id].name,parts,"peças",meshes,"malhas do Ferro Velho",lights,"luzes; 480 pilhas acessíveis")
end
assert(M.ensure("Shop")==nil and M.ensure("Inexistente")==nil)

-- Carga Perdida: uma caixa, um dono.
local bia=player("Bia","Fabrica")
granted={}
assert(not M.event("Shop") and not M.event("Mercado"))
assert(M.event("Fabrica") and not M.event("Yard"))
local state=M.eventState()
assert(state.zone=="Fabrica" and state.left==X.Event.crates and state.untilAt==clock+X.Event.duration)
local crates={}
for _,p in world.Fabrica.Depositos:GetChildren() do if p.Name=="Carga" then table.insert(crates,p) end end
assert(#crates==X.Event.crates)
for i,a in crates do
	for j,b in crates do assert(i==j or (a.CFrame.Position-b.CFrame.Position).Magnitude>=7.9) end
	for _,pile in world.Fabrica.Depositos:GetChildren() do
		if pile:IsA("Model") then assert((pile.PrimaryPart.CFrame.Position-a.CFrame.Position).Magnitude>=7.9) end
	end
end
local first=prompts[crates[1]]
first.fn(ana) assert(#granted==0,"Jogador de outra zona recolheu")
bia.full=true first.fn(bia) assert(#granted==0 and M.eventState().left==X.Event.crates and crates[1].Parent)
bia.full=nil
first.fn(bia) first.fn(bia)
assert(#granted==1 and granted[1].p==bia and granted[1].kind=="cargo" and granted[1].data.zone=="Fabrica" and M.eventState().left==X.Event.crates-1)
advance(X.Event.duration+1)
assert(M.eventState()==nil and not world.Fabrica.Depositos:FindFirstChild("Carga"))
prompts[crates[2]].fn(bia) assert(#granted==1,"Caixa vencida pagou")
assert(M.event("Fabrica"))
for _,p in world.Fabrica.Depositos:GetChildren() do if p.Name=="Carga" then prompts[p].fn(bia) end end
assert(M.eventState()==nil and #granted==1+X.Event.crates)
advance(X.Event.every-clock+1) -- o agendador abre sozinho, só onde há gente
assert(M.eventState() and (M.eventState().zone=="Yard" or M.eventState().zone=="Fabrica"))
print("PASS | Carga Perdida: coleta única, bolsa cheia, prazo, fim antecipado e agenda")

-- Colosso: vida somada, prêmio único por participante.
advance(1)
local cai=player("Caio","Yard")
if M.bossState() then advance(C.Boss.duration+1) end
granted={}
local bossPart,bossPrompt=station("Yard","Boss")
opened,said={},{}
bossPrompt.fn(ana) assert(#opened==0 and #said==1)
assert(M.bossHit(ana,50)==nil and M.boss() and not M.boss(true))
local hp=M.bossState()
assert(hp.max==math.floor(C.Boss.pool*2.2) and hp.hp==hp.max)
bossPrompt.fn(ana) assert(opened[1][2]=="Boss")
assert(M.bossHit(ana,0/0)==hp.max and M.bossHit(ana,-5)==hp.max and M.bossHit(ana,"9")==hp.max and M.bossHit({},9)==hp.max)
assert(M.bossHit(ana,300)==hp.max-300 and M.bossHit(bia,100)==hp.max-400 and M.bossHit(cai,100)==hp.max-500)
assert(bossPart.Etiqueta.Barra.Visible and bossPart.Etiqueta.Funcao.Text==string.format("%d / %d",hp.max-500,hp.max))
M.leave(cai) records[cai]=nil
assert(M.bossHit(ana,1e6)==0 and M.bossState()==nil and M.bossHit(ana,10)==nil)
assert(#granted==2)
local share=0
for _,g in granted do assert(g.kind=="boss" and g.p~=cai) share+=g.data.share end
assert(share>.9 and share<=1)
assert(not bossPart.Etiqueta.Barra.Visible)
granted={}
assert(M.boss()) M.bossHit(ana,10)
advance(C.Boss.duration+1)
assert(expired==1,"As lutas do chefe seguem abertas depois do prazo")
assert(#granted==0 and M.bossHit(ana,10)~=0,"Chefe vencido pagou")
print("PASS | Colosso: vida por jogadores, entradas inválidas, saída, prêmio único e expiração")

-- A ferramenta física vale em todas as regiões e tem os dez níveis.
r.implementMethod("Humanoid","EquipTool",function(h,t) t.Parent=h.Parent end)
local S=load("src/ServerScriptService/","Shovel",server)
local dan=player("Dan","Fabrica")
for tier=1,#C.Tools do
	for _,zone in {"Yard","Fabrica","Mercado","Militar","Metropole","Shop"} do
		local pack=r.Instance.new("Backpack")
		dan.FindFirstChildOfClass=function() return pack end
		S.equip(dan,{shovel=tier},zone)
		local tool=dan.Character:FindFirstChildOfClass("Tool")
		assert((tool~=nil)==(zone~="Shop"),zone)
		if tool then assert(tool.Name==C.Tools[tier].name and tool:GetAttribute("Tier")==tier and tool.Gume.Trail) end
	end
end
print("PASS | Dez ferramentas em cinco áreas de coleta")

-- Iluminação das regiões e tinta da arena, no módulo real do cliente.
local lighting=game:GetService("Lighting")
local applied={}
r.implementMethod("TweenService","Create",function(_,item,_,props)
	return {Play=function() for k,v in props do item[k]=v applied[k]=v end end}
end)
r.implementMethod("Instance","WaitForChild",function(o,name) return o:FindFirstChild(name) end)
env.TweenInfo={new=function() return {} end}
env.script=game.StarterPlayer.StarterPlayerScripts.Ambiente
env.UserSettings=function() error("sem ajustes") end
local A=luau.load(fs.readFile("src/StarterPlayer/StarterPlayerScripts/Ambiente.luau"),{environment=table.clone(env)})()
for _,id in X.RegionOrder do
	A.apply(id)
	assert(applied.TintColor==A.Presets[id].cor.TintColor and applied.ClockTime==A.Presets[id].luz.ClockTime,id)
	local fog=A.Presets[id].nevoa
	assert((fog~=nil)==(id~="Yard") and (not fog or (lighting.FogColor==fog[1] and lighting.FogEnd==fog[3] and not lighting:FindFirstChildOfClass("Atmosphere"))),id)
end
A.apply("Arena")
local plain=applied.TintColor
assert(plain==A.Presets.Arena.cor.TintColor and lighting:FindFirstChildOfClass("Atmosphere"))
A.theme("Mercado") assert(applied.TintColor==A.Temas.Mercado[1])
A.luta(true) assert(applied.TintColor==A.Temas.Mercado[1])
A.theme("Yard") assert(applied.TintColor==plain and A.Presets.Arena.cor.TintColor==plain)
A.luta(false) A.apply("Desconhecida")
print("PASS | Iluminação de cinco áreas e arena tingida por liga")
