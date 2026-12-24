--!nonstrict
-- Steel Scrap | NPCs, estações físicas, evento Carga Perdida e chefe cooperativo.
-- Não credita nada: toda recompensa passa por ctx.grant, que o servidor principal valida.
-- Mundo.start(ctx) precisa rodar ANTES de MineLayout.new no Ferro Velho. Assim as pilhas
-- desviam dos NPCs, porque o sorteio lê os obstáculos presentes no pátio.
local C=require(game.ReplicatedStorage.Steel.Config)
local X=require(game.ReplicatedStorage.Steel.Expansao)
local R=require(script.Parent.Regioes)
local Layout=require(script.Parent.MineLayout)
local Mundo={}
local V,F,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local function A(y) return CFrame.Angles(0,math.rad(y),0) end
local ctx
local stations={} -- [zona][tipo]=parte
local rng=Random.new()
local RANGE=14
local alias={Map="Terminal",Leagues="Promoter"}
local function now() return workspace:GetServerTimeNow() end

local lines={
	["Seu Lata"]={"Sucata boa eu pago na hora.","Mochila cheia é bolso cheio.","Quer cavar mais fundo? Leve uma pá decente."},
	["Tião Carga"]={"Deixa comigo. Chega inteiro na Oficina.","Peso não é problema. Problema é escada.","Guardou no estoque, ninguém perde."},
	["Rita Rounds"]={"Tem rival esperando. E tem público também.","Cinturão não enferruja. O dono, sim.","Quer subir de liga? Vença o campeão."},
	["Mestre Ferraz"]={"Um passo de cada vez. O próximo está aqui.","Guarda alta e bateria cheia.","Robô bom se faz no serviço."},
	Nina={"Um núcleo muda a luta inteira.","Cuidado com o térmico. Ele morde.","Maestria vem com uso, não com pressa."},
	["Dona Zica"]={"A linha parou, mas o aço ainda vale.","Aço industrial? Eu compro o resto."},
	Mudo={"...","... (ele aponta para a balança)"},
	["Cabo Lata"]={"Titânio só com autorização. A minha serve.","Civil, mantenha a fila."},
	["Unidade 9"]={"Bem-vindo. Sua sucata tem 98% de charme.","Qubits instáveis à esquerda. Não espirre."},
	["Vigia Nestor"]={"O Capataz não gosta de visita.","De noite as prensas treinam sozinhas."},
	["Madame Rebite"]={"Aqui se aposta com o nome.","Dona Sombra já sabe que você veio."},
	["Sargento Broca"]={"Formação! O próximo rival está pronto.","General Bastião não recua."},
	["Diretora Íris"]={"O mundo inteiro assiste daqui.","Ômega nunca atualizou a palavra derrota."},
}

local function speaker(name,label)
	local turn,token=0,nil
	return function()
		local set=lines[name]
		if not set or not label then return end
		turn=turn%#set+1
		label.Text=set[turn]
		label.Parent.Enabled=true
		local mine={}
		token=mine
		task.delay(4,function() if token==mine and label.Parent then label.Parent.Enabled=false end end)
	end
end

-- Registra uma estação e o prompt que abre a página correspondente.
local pages={
	Vendor={"Negociar","Vendor"},Depot={"Guardar carga","Depot"},Terminal={"Viajar","Map"},Promoter={"Ver ligas","Leagues"},
	Missions={"Ver missões","Missions"},Bots={"Abrir bots","Bots"},Cores={"Ver núcleos","Cores"},Boss={"Enfrentar","Boss"},
}
local function register(zone,kind,part,caption,speech)
	stations[zone]=stations[zone] or {}
	stations[zone][kind]=part
	part:SetAttribute("Estacao",kind)
	local say=speaker(caption,speech)
	local info=pages[kind]
	return ctx.prompt(part,info[1],caption,10,function(p)
		if ctx.zones[p]~=zone then return end
		say()
		if kind=="Boss" and not Mundo.bossState() then
			ctx.notice(p,"O Colosso está adormecido. Ele desperta de tempos em tempos.")
			return
		end
		ctx.open(p,info[2])
	end)
end

function Mundo.near(p,kind,zone)
	kind=alias[kind] or kind
	zone=zone or ctx.zones[p]
	if ctx.zones[p]~=zone then return false end
	local part=stations[zone] and stations[zone][kind]
	local char=p.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if not part or not root or not hum or hum.Health<=0 then return false end
	return (root.Position-part.CFrame.Position).Magnitude<=RANGE
end

------------------------------------------------------------------ Regiões
local regions={}
function Mundo.ensure(id)
	if regions[id] then return regions[id] end
	local record=R.build(id)
	if not record then return end
	regions[id]=record
	ctx.world.spawns[id]=record.spawn
	local info=X.Regions[id]
	local captions={Vendor=info.npc,Promoter=info.boss,Depot="Depósito",Missions="Serviços",Terminal="Transporte"}
	for kind,part in record.stations do register(id,kind,part,captions[kind],record.speech[kind]) end
	return record
end
function Mundo.spawn(zone)
	if X.Regions[zone] and X.Regions[zone].center then
		local record=Mundo.ensure(zone)
		return record and record.spawn
	end
	return ctx.world.spawns[zone]
end

------------------------------------------------------------------ Pátio e Oficina
local colossus
local function yard()
	local root=workspace.SteelWorld.Yard
	local folder=Instance.new("Folder")
	folder.Name="Estacoes"
	folder:SetAttribute("Provisorio",true)
	local gold,cyan,red,green=rgb(255,196,54),rgb(79,216,255),rgb(255,96,84),rgb(129,231,141)
	-- A fila fica nas laterais do corredor. O caminho central de 12 studs continua livre.
	local cast={
		{"Vendor","Seu Lata","Sucateiro",F(-9.5,0,66.5)*A(-135),gold,rgb(128,72,40),rgb(62,56,52)},
		{"Depot","Tião Carga","Transportador",F(-9.5,0,54)*A(-150),cyan,rgb(38,92,118),rgb(44,50,60)},
		{"Promoter","Rita Rounds","Promotora de lutas",F(9.5,0,66.5)*A(135),red,rgb(120,34,52),rgb(32,30,40)},
		{"Missions","Mestre Ferraz","Treinador",F(8.5,0,54)*A(150),green,rgb(70,92,66),rgb(54,48,44)},
	}
	for _,n in cast do
		local part,speech=R.npc(folder,n[4],{name=n[2],role=n[3],accent=n[5],shirt=n[6],pants=n[7]})
		register("Yard",n[1],part,n[2],speech)
	end
	register("Yard","Terminal",R.terminal(folder,F(-14.5,0,75)*A(-90),cyan),"Transporte")
	-- O Colosso dorme no pátio. Uma malha já carregada, em escala reduzida.
	local k=R.kit(folder,F(-15,0,24)*A(-164))
	k.group("Colosso",function(m)
		m:SetAttribute("Provisorio",true)
		local base=k.box("Pedestal",F(0,.7,0),8,1.4,7,rgb(52,56,62),Enum.Material.DiamondPlate,true)
		local body=k.mesh("Sentinela",F(0,7.9,0),13)
		body.CastShadow=true
		local eye=k.box("Alarme",F(0,1.5,-3.3),7.6,.2,.2,rgb(217,72,43),Enum.Material.Neon)
		eye.Transparency=.8
		local gui=R.etiqueta(base,C.Boss.name,"Adormecido",rgb(255,150,110),16)
		gui.Size,gui.MaxDistance=UDim2.fromScale(9,2.6),130
		local bar=Instance.new("Frame")
		bar.Name,bar.BorderSizePixel,bar.Visible="Barra",0,false
		gui.Nome.Size=UDim2.fromScale(1,.46)
		gui.Funcao.Position,gui.Funcao.Size=UDim2.fromScale(0,.46),UDim2.fromScale(1,.32)
		bar.Position,bar.Size,bar.BackgroundColor3=UDim2.fromScale(.05,.83),UDim2.fromScale(.9,.14),rgb(26,20,22)
		local fill=Instance.new("Frame")
		fill.Name,fill.BorderSizePixel,fill.Size,fill.BackgroundColor3="Vida",0,UDim2.fromScale(1,1),rgb(232,70,48)
		fill.Parent,bar.Parent=bar,gui
		colossus={base=base,eye=eye,label=gui.Funcao,bar=bar,fill=fill}
	end)
	folder.Parent=root
	register("Yard","Boss",colossus.base,C.Boss.name)
end
local function shop()
	local root=workspace.SteelWorld.Shop
	local folder=Instance.new("Folder")
	folder.Name="Estacoes"
	folder:SetAttribute("Provisorio",true)
	register("Shop","Bots",R.bancada(folder,F(609,0,8)*A(-115),rgb(127,224,138)),"Estação de Bots")
	register("Shop","Terminal",R.terminal(folder,F(603,0,19.5)*A(70),rgb(79,216,255)),"Transporte")
	local part,speech=R.npc(folder,F(583,0,10.5)*A(-120),{name="Nina",role="Engenheira de núcleos",accent=rgb(255,142,60),
		shirt=rgb(214,220,226),pants=rgb(48,58,74),skin=rgb(150,104,76)})
	register("Shop","Cores",part,"Nina",speech)
	folder.Parent=root
end

------------------------------------------------------------------ Carga Perdida
local event
local ground={}
local function groundOf(zone)
	if ground[zone] then return ground[zone] end
	local record=regions[zone]
	local folder=record and record.folder or workspace.SteelWorld[zone]
	ground[zone]={folder=folder.Depositos,cells=Layout.free(folder,folder.Depositos,record and record.layout)}
	return ground[zone]
end
local function population(zone)
	local n=0
	for p in ctx.records do if ctx.zones[p]==zone then n+=1 end end
	return n
end
function Mundo.eventState()
	return event and {zone=event.zone,untilAt=event.untilAt,left=event.left} or nil
end
local function closeEvent(current,msg)
	if event~=current then return end
	event=nil
	for item in current.items do item:Destroy() end
	ctx.announce(msg)
end
-- zone é opcional: sem ela, sorteia entre as zonas de mineração com jogadores.
function Mundo.event(zone)
	if event then return false,"O evento já está em andamento." end
	if zone==nil then
		local options={}
		for _,id in X.RegionOrder do for _=1,population(id) do table.insert(options,id) end end
		if #options==0 then return false,"Nenhum jogador nas áreas de coleta." end
		zone=options[rng:NextInteger(1,#options)]
	end
	if not X.isMine(zone) then return false,"Evento só acontece em áreas de coleta." end
	if zone~="Yard" and not Mundo.ensure(zone) then return false,"Região indisponível." end
	if population(zone)==0 then return false,"Nenhum jogador nesta área." end
	local spec=X.Event
	local area=groundOf(zone)
	local current={zone=zone,untilAt=now()+spec.duration,left=0,items={}}
	local taken={}
	for _,pile in area.folder:GetChildren() do
		local p=pile:IsA("Model") and pile.PrimaryPart or pile:IsA("BasePart") and pile
		if p then table.insert(taken,p.CFrame.Position) end
	end
	local function clear(pos,gap)
		for _,o in taken do if (V(o.X,0,o.Z)-V(pos.X,0,pos.Z)).Magnitude<gap then return false end end
		return true
	end
	event=current
	for i=1,spec.crates do
		local spot
		for try=1,90 do
			local cell=area.cells[rng:NextInteger(1,#area.cells)]
			if clear(cell,try<60 and 16 or 8) then spot=cell break end
		end
		if not spot then continue end
		table.insert(taken,spot)
		local k=R.kit(area.folder,F(spot.X,0,spot.Z)*A(rng:NextInteger(0,359)))
		local crate=k.box("Carga",F(0,1.5,0),3.2,2.8,3.2,rgb(255,170,64),Enum.Material.WoodPlanks)
		k.parent=crate
		for _,s in {-1,1} do k.box("Cinta",F(s*.9,1.5,0),.34,2.94,3.34,rgb(40,46,54),Enum.Material.Metal) end
		k.box("Lacre",F(0,2.95,0),1.1,.2,1.1,rgb(255,226,120),Enum.Material.Neon)
		crate.CanQuery=true
		crate:SetAttribute("YardFX","Prize")
		crate:SetAttribute("Provisorio",true)
		current.items[crate]=true
		current.left+=1
		local claimed=false
		ctx.prompt(crate,"Recolher",spec.name,8,function(p)
			if claimed or event~=current or ctx.zones[p]~=zone or now()>=current.untilAt then return end
			claimed=true -- fecha antes de creditar: uma caixa tem um só dono
			if ctx.grant(p,"cargo",{zone=zone})==false then claimed=false return end
			current.items[crate]=nil
			current.left-=1
			crate:Destroy()
			if current.left==0 then closeEvent(current,"Toda a Carga Perdida foi recolhida!") end
		end)
	end
	if current.left==0 then event=nil return false,"Sem espaço para as caixas." end
	ctx.announce(spec.name.." em "..X.ZoneNames[zone].."! "..current.left.." caixas por "..spec.duration.." s.",4)
	task.delay(spec.duration,function() closeEvent(current,"A Carga Perdida acabou.") end)
	return true
end

------------------------------------------------------------------ Colosso de Sucata
local boss
local function drawBoss()
	if not colossus then return end
	colossus.bar.Visible=boss~=nil
	colossus.eye.Transparency=boss and 0 or .8
	colossus.label.Text=boss and string.format("%d / %d",math.ceil(boss.hp),boss.max) or "Adormecido"
	colossus.fill.Size=UDim2.fromScale(boss and boss.hp/boss.max or 1,1)
end
function Mundo.bossState()
	return boss and {hp=boss.hp,max=boss.max,untilAt=boss.untilAt} or nil
end
-- Sem force, só abre com alguém no servidor.
function Mundo.boss(force)
	if boss then return false,"O Colosso já está acordado." end
	local n=0
	for _ in ctx.records do n+=1 end
	if n==0 and not force then return false,"Nenhum jogador no servidor." end
	local max=math.floor(C.Boss.pool*(1+.6*math.max(0,n-1)))
	local current={hp=max,max=max,untilAt=now()+C.Boss.duration,damage={},total=0}
	boss=current
	drawBoss()
	ctx.announce(C.Boss.name.." despertou no Ferro Velho! Lutem juntos para derrubá-lo.",5)
	task.delay(C.Boss.duration,function()
		if boss~=current then return end
		boss=nil
		if ctx.bossExpired then ctx.bossExpired() end
		drawBoss()
		ctx.announce(C.Boss.name.." voltou a dormir. Ninguém recebeu o prêmio.")
	end)
	return true
end
-- Dano já calculado pelo Fight. Devolve a vida restante, ou nil quando não há chefe.
function Mundo.bossHit(p,amount)
	local current=boss
	if not current or type(amount)~="number" or not (amount>0 and amount<math.huge) or not ctx.records[p] or now()>=current.untilAt then
		return current and current.hp
	end
	local lost=math.min(current.hp,amount)
	current.hp-=lost
	current.damage[p]=(current.damage[p] or 0)+lost
	current.total+=lost
	if current.hp>0 then drawBoss() return current.hp end
	-- O registro fecha antes dos prêmios. Um segundo golpe no mesmo quadro não encontra chefe.
	boss=nil
	drawBoss()
	ctx.announce(C.Boss.name.." foi derrubado! Prêmio para quem lutou.",5)
	for who,value in current.damage do
		if ctx.records[who] then ctx.grant(who,"boss",{share=value/current.total}) end
	end
	return 0
end
function Mundo.leave(p)
	if boss and boss.damage[p] then boss.damage[p]=nil end
end

------------------------------------------------------------------ Início
function Mundo.start(context)
	assert(not ctx,"Mundo já iniciado")
	ctx=context
	yard()
	shop()
	task.delay(X.Event.every,function()
		while true do
			Mundo.event()
			task.wait(X.Event.every)
		end
	end)
	task.delay(X.BossEvent.every,function()
		while true do
			Mundo.boss()
			task.wait(X.BossEvent.every)
		end
	end)
end
return Mundo
