-- Steel Scrap | Autoridade de sessão, viagens, mineração e comunicação com o cliente.
local Players=game:GetService("Players")
local Market=game:GetService("MarketplaceService")
local Run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Steel")
local C=require(shared.Config)
local X=require(shared.Expansao)
local Names=require(script.Parent.Names)
local E=require(script.Parent.Economy)
-- Jornada e Bots registram os campos da expansão em Economy antes de qualquer perfil abrir.
local J=require(script.Parent.Jornada)
local B=require(script.Parent.Bots)
local Demo=require(script.Parent.Demo)
local Profiles=require(script.Parent.Profiles)
local Shovel=require(script.Parent.Shovel)
local Fight=require(script.Parent.Fight)
local QP=require(script.Parent.Matchmaking)
local Ladder=require(script.Parent.Ladder)
local Board=require(script.Parent.GlobalBoard)
Profiles.confirmed=Board.publish
local world=require(script.Parent.World).load()
local Mundo=require(script.Parent.Mundo)
local remote=Instance.new("RemoteEvent")
remote.Name="Channel"
local rng=Random.new()
local records,zones,busy,locks,joined={},{},{},{},{}
-- Perfil real de quem está no modo demonstração. Só ele é gravado.
local real={}
local function owned(p) return real[p] or records[p] end

local function notice(p,msg,tier)
	if p.Parent==Players then remote:FireClient(p,"Notice",msg,tier) end
end
local function sync(p)
	local d=records[p]
	if not d then return end
	p.leaderstats["Troféus"].Value=d.trophies
	p.leaderstats.Liga.Value=C.league(d.trophies)
	p.leaderstats["Nível"].Value=d.level
	-- Só aparência: patente e bots ficam visíveis para todos, sem efeito em combate.
	local rank=C.rank(d.elo)
	p:SetAttribute("Patente",rank)
	p:SetAttribute("Nivel",d.level)
	p:SetAttribute("Geracao",d.gen)
	local field={}
	for _,id in d.petOn do
		local pet=d.pets[id]
		table.insert(field,pet.m..":"..X.mk((X.petLevel(pet.xp))))
	end
	p:SetAttribute("Bots",table.concat(field,","))
	local hum=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed=16*(1+d.bonus.walk) end
	local view=table.clone(d)
	view.garage={}
	for id,robot in d.garage do
		local copy=table.clone(robot)
		copy.savedName=nil
		view.garage[id]=copy
	end
	view.capacity,view.load=C.capacity(d),C.load(d)
	view.boss,view.event=Mundo.bossState(),Mundo.eventState()
	view.demoAllowed=Demo.allowed(p)
	view.recent=nil
	view.hasName=d.savedName~=nil
	view.savedName,view.receipts=nil,nil
	remote:FireClient(p,"Profile",view,zones[p],locks[p] and locks[p].transfer==true)
end
local function root(p)
	local c=p.Character
	local hum=c and c:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health>0 and c:FindFirstChild("HumanoidRootPart")
end
local function near(p,part,range)
	local hrp=root(p)
	return hrp and (hrp.Position-part.Position).Magnitude<=range
end
local function ready(p)
	return records[p] and not busy[p] and not Fight.busy(p) and root(p)
end
local function available(p)
	return records[p] and not busy[p] and root(p) and (zones[p]=="Shop" or X.isMine(zones[p]))
end
local function gain(p,d,xp)
	local n,text=J.xp(d,xp)
	if text then
		notice(p,text,5)
		remote:FireClient(p,"Level",d.level)
	end
	return n
end
local function commit(p,d)
	sync(p)
	if d.online then task.defer(Profiles.save,p,d,false,Profiles.status) end
end
local function filterFor(p)
	return function(text)
		local result=game:GetService("TextService"):FilterStringAsync(text,p.UserId,Enum.TextFilterContext.PublicChat)
		return result:GetNonChatStringForBroadcastAsync()
	end
end
if C.RenameProduct>0 then
	Market.ProcessReceipt=function(info)
		local retry=Enum.ProductPurchaseDecision.NotProcessedYet
		if info.ProductId~=C.RenameProduct then return retry end
		local p=Players:GetPlayerByUserId(info.PlayerId)
		local d=owned(p)
		if not Names.receipt(d,info.PurchaseId,function()
			return Profiles.save(p,d,false,Profiles.status)
		end) then return retry end
		if owned(p)==d then
			sync(p)
			notice(p,"Troca de nome creditada.")
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end
QP.init(function(p,...) if p.Parent==Players then remote:FireClient(p,...) end end)
-- No PvP a maestria é nivelada. Casual e desafio também nivelam a qualidade das peças.
local function fighter(p,mode)
	local d=records[p]
	if mode=="Casual" or mode=="Invite" then
		d=table.clone(d)
		d.parts={}
		for _,slot in C.Slots do d.parts[slot.key]=C.PvP.casualTier end
	end
	local info=C.fighter(d)
	if mode then info.core.level=C.PvP.mastery end
	return info
end
local function compatible(a,b)
	if (records[a] and records[a].demo==true)~=(records[b] and records[b].demo==true) then
		return false,"Perfis de demonstração só enfrentam outros perfis de demonstração."
	end
	return true
end
Fight.init(remote,{
	available=available,locked=QP.locked,
	fighter=fighter,
	compatible=compatible,
	notice=notice,
	unlocked=function(p,i) return X.canFight(records[p],i) end,
	enqueue=function(p,t,mode) QP.enqueue(p,t,records[p],mode) end,
	dequeue=QP.remove,
	campaign=function(p,i,winner,quit,active,info)
		local d=records[p]
		if not winner then return end
		local won=winner==1
		if won then d.campaignWins+=1 else d.campaignLosses+=1 end
		local msg
		if quit then msg="Você abandonou o capítulo. Nenhum prêmio."
		elseif won or active then
			msg=E.reward(d,won,i,false)
			if won then J.count(d,"win") end
			msg..="   +"..gain(p,d,X.fightXP(i,won)).." XP"
			local mastered=J.master(d,info,won)
			if mastered then msg..="\n"..mastered end
		else msg="Sem prêmio por inatividade." end
		commit(p,d)
		return msg
	end,
	ranked=function(a,b,winner,quit,active,mode,infos)
		mode=mode or "Ranked"
		local casual=mode~="Ranked"
		local results=not casual and Ladder.settle(records[a],records[b],a.UserId,b.UserId,winner,quit,active,os.time())
		local messages={}
		for i,p in ipairs({a,b}) do
			local d=records[p]
			if winner then
				local won=i==winner
				local text,paid
				if casual then
					-- O desafio direto não paga: dois amigos poderiam combinar resultados.
					paid=active and mode=="Casual" and (won or not quit)
					text=(mode=="Casual" and "Casual" or "Desafio").."  ·  sem alterar a patente"
					if paid then text..="\n"..E.reward(d,won,1,"Casual") end
				else
					local result=results[i]
					paid=result.paid
					text=result.reason or string.format("%+d pts  ·  %s",result.change,C.rank(d.elo))
					if paid then text..="\n"..E.reward(d,won,1,true) end
				end
				if paid then
					text..="   +"..gain(p,d,won and X.XP.pvpWin or X.XP.pvpLoss).." XP"
					local mastered=J.master(d,infos and infos[i],won)
					if mastered then text..="\n"..mastered end
				end
				messages[i]=(quit and (won and "W.O.  " or "Abandono  ") or "")..text
				commit(p,d)
			end
			QP.finished(p)
		end
		return messages
	end,
	bossOpen=function(p)
		if not Mundo.bossState() then return nil,"O Colosso ainda não apareceu." end
		return C.Boss
	end,
	bossHit=function(p,lost) return Mundo.bossHit(p,lost) end,
	boss=function(p,winner,quit,active,dealt)
		sync(p)
		if quit then return "Você deixou a luta. O dano causado continua valendo." end
		return "Dano causado ao Colosso: "..math.floor(dealt or 0)
	end,
})
local function move(p,zone)
	local hrp=root(p)
	if not hrp then return end
	zones[p]=zone
	hrp.AssemblyLinearVelocity=Vector3.zero
	hrp.AssemblyAngularVelocity=Vector3.zero
	local spawn=Mundo.spawn(zone)
	p.Character:PivotTo(spawn)
	-- Referência do antiteleporte: chegar por portal ou renascer é um salto legítimo.
	if locks[p] then
		locks[p].DigPos=spawn.Position
		locks[p].DigAt=os.clock()
		locks[p].DigDebt=0
	end
	Shovel.equip(p,records[p],zone)
	-- Chegar à Oficina guarda a carga no estoque: nada se perde e nada precisa ser carregado de volta.
	if zone=="Shop" then
		local ok,msg=E.act(records[p],"Deposit",nil,nil,rng)
		if ok then notice(p,msg) end
	end
	sync(p)
end
local mines={}
local openMine
local function travel(p,zone)
	if type(zone)~="string" or (zone~="Shop" and not X.isMine(zone)) or zones[p]==zone or not ready(p) then return end
	local d=records[p]
	local ok,why=J.enter(d,zone)
	if not ok then notice(p,why) return end
	local token={}
	busy[p]=token
	remote:FireClient(p,"Travel",X.ZoneNames[zone])
	openMine(zone)
	task.delay(.24,function()
		if busy[p]~=token then return end
		if records[p]==d then
			move(p,zone)
			if d.online then task.defer(Profiles.save,p,d,false,Profiles.status) end
		end
		busy[p]=nil
	end)
end
local function prompt(part,title,caption,range,fn,active)
	local pr=Instance.new("ProximityPrompt")
	pr.ActionText=title
	pr.ObjectText=caption
	pr.RequiresLineOfSight=false
	pr.MaxActivationDistance=range
	pr.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton
	pr.Parent=part
	pr.Triggered:Connect(function(p)
		if active and not active() then return end
		if not pr.Enabled or not ready(p) or not near(p,part,range+1) then return end
		local now=os.clock()
		if now<(locks[p].Prompt or 0) then return end
		locks[p].Prompt=now+.18
		fn(p)
	end)
	return pr
end
for part,target in pairs(world.portals) do
	prompt(part,"Viajar",X.ZoneNames[target],9,function(p)
		if zones[p]~=target and near(p,part,9) then travel(p,target) end
	end)
end
local function station(p,page)
	local target=page==1 and world.forge or world.bench
	if zones[p]~="Shop" or not near(p,target,C.BenchRange) then return end
	remote:FireClient(p,"Open","Shop",page)
end
prompt(world.bench,"Abrir montagem","Montagem",C.BenchRange,function(p) station(p,2) end)
prompt(world.forge,"Abrir fabricação","Fabricação",C.BenchRange,function(p) station(p,1) end)
-- O saldo de distância nunca acumula crédito por ficar parado. Um salto
-- improvável exige tempo para percorrer o trajeto, mesmo após ficar ocioso.
local function plausibleDig(p)
	local hrp=root(p)
	local lock=locks[p]
	if not hrp or not lock or not lock.DigPos then return false end
	local pos,now=hrp.Position,os.clock()
	local hum=p.Character:FindFirstChildOfClass("Humanoid")
	local walk=math.max(hum and hum.WalkSpeed or 16,16)
	local delta=pos-lock.DigPos
	local distance=Vector3.new(delta.X,0,delta.Z).Magnitude
	if not (distance<math.huge) then return false end
	local budget=walk*C.DigTravel.speed*math.max(0,now-lock.DigAt)
	lock.DigDebt=math.max(0,lock.DigDebt+distance-budget)
	lock.DigPos,lock.DigAt=pos,now
	return lock.DigDebt<=C.DigTravel.slack
end
task.spawn(function()
	while task.wait(C.DigTravel.sample) do
		for p in pairs(records) do
			if X.isMine(zones[p]) then plausibleDig(p) end
		end
	end
end)

local Q=require(script.Parent.Challenge)
local settings=C.Mining
local MineLayout=require(script.Parent.MineLayout)
local function announce(msg,tier,zone)
	for p in pairs(records) do
		if not zone or zones[p]==zone then notice(p,msg,tier) end
	end
end
-- O lote nasce acima da escavação, sem dono. O aviso precede a ativação do prompt.
local function drop(node,tier,n,zone,layout)
	local spec=C.Rarities[tier]
	local item=Instance.new("Part")
	item.Name="Achado"
	item.Anchored,item.CanCollide,item.CanTouch,item.CanQuery=true,false,false,true
	item.Size=Vector3.new(1.6,1.6,1.6)
	item.CFrame=CFrame.new(node.Position+Vector3.new(0,3,0))*CFrame.Angles(.6,.5,.8)
	item.Color,item.Material=spec.color,Enum.Material.Neon
	item:SetAttribute("YardFX","Prize")
	item.Parent=layout.folder
	local live=true
	local born=os.clock()
	local pr=prompt(item,"Recolher",spec.item.." ×"..n,settings.reach,function(p)
		local age=os.clock()-born
		if not live or age<settings.unlock or age>=settings.lifetime or zones[p]~=zone
			or not near(p,item,settings.reach) or not plausibleDig(p) then return end
		if not E.collect(records[p],tier,n) then notice(p,"Libere "..n.." espaços para recolher o lote.") return end
		live=false -- nenhuma espera entre a verificação, o crédito e a retirada
		item:Destroy()
		sync(p)
		announce(p.DisplayName.." levou "..n.." × "..spec.item,tier,zone)
	end,function() return live end)
	pr.Enabled=false
	announce(spec.name.." na área! Siga a coluna de luz.",tier,zone)
	task.delay(settings.unlock,function()
		if live then pr.Enabled=true end
	end)
	task.delay(settings.lifetime,function()
		if live then live=false item:Destroy() end
	end)
end

local function addMine(node,index,zone,layout)
	local region=X.Regions[zone]
	local original=node.Color
	local kind,digPrompt="Common",nil
	local function reset(nextKind)
		kind=nextKind
		local info=X.Deposits[kind]
		node.Color=info.color or original
		node:SetAttribute("Vein",kind=="Vein")
		node:SetAttribute("Kind",kind)
		node:SetAttribute("Available",true)
		digPrompt.ObjectText=info.name
		digPrompt.Enabled=true
	end
	local function spawnPile(nextKind)
		local nearby={}
		for other in pairs(records) do
			local hrp=root(other)
			if hrp and zones[other]==zone then table.insert(nearby,hrp.Position) end
		end
		if layout.place(node,nearby) then
			reset(nextKind)
		else
			task.delay(1,function() spawnPile(nextKind) end)
		end
	end
	-- O melhor detector presente na região vale para todos que estão nela.
	local function nextKind()
		local detection=0
		for other,d in pairs(records) do
			if zones[other]==zone then detection=math.max(detection,d.bonus.relic) end
		end
		return X.rollDeposit(rng,detection)
	end
	-- A mesma interação acompanha a pilha quando ela reaparece em outra posição.
	digPrompt=prompt(node,"Cavar","Sucata",settings.digReach,function(p)
		if zones[p]~=zone or not node:GetAttribute("Available")
			or node.Parent.Parent~=layout.folder or not near(p,node,settings.digReach) then return end
		local d=records[p]
		if C.load(d)>=C.capacity(d) then notice(p,"Mochila cheia. Venda para o sucateiro ou deposite com o transportador.") return end
		local info=X.Deposits[kind]
		if info.tool and C.tier(d)<info.tool then notice(p,info.name.." exige "..C.Tools[info.tool].name.." ou melhor.") return end
		local tool=p.Character:FindFirstChildOfClass("Tool")
		if not tool or not tool:GetAttribute("SteelTool") or tool:GetAttribute("Tier")~=C.tier(d) then
			Shovel.equip(p,d,zone)
			tool=p.Character:FindFirstChildOfClass("Tool")
		end
		if not tool or not tool:GetAttribute("SteelTool") then return end
		if not plausibleDig(p) then notice(p,"Deslocamento rápido demais. Caminhe até o monte.") return end
		node:SetAttribute("Available",false)
		digPrompt.Enabled=false
		local measured,rtt=pcall(function() return p:GetNetworkPing() end)
		local rule=C.Tools[C.tier(d)]
		if d.bonus.window>0 then
			rule=table.clone(rule)
			rule.window=math.min(rule.time*.5,rule.window*(1+d.bonus.window))
		end
		local q=Q.new(rng,rule,workspace:GetServerTimeNow(),measured and rtt or 0)
		local duration=q.info.duration
		local char=p.Character
		busy[p],locks[p].question=q,q
		tool:SetAttribute("Deposit",node.Name)
		Shovel.swing(tool,q.info.period,locks[p].ShovelAnim==true)
		remote:FireClient(p,"Dig",duration,Q.public(q))
		local function valid()
			return busy[p]==q and records[p]==d and p.Character==char and zones[p]==zone
				and near(p,node,13) and plausibleDig(p) and tool.Parent==char and tool:GetAttribute("SteelTool")==true
		end
		local function finish()
			local ok=valid()
			if tool.Parent==char and tool:GetAttribute("Deposit")==node.Name then
				tool:SetAttribute("DigStart",nil)
				tool.Gume.Trail.Enabled=false
				tool.Grip=Shovel.Base
			end
			if busy[p]==q then busy[p]=nil end
			if locks[p] and locks[p].question==q then
				locks[p].question=nil
				remote:FireClient(p,"DigEnd",q.info.id)
			end
			if records[p]==d and zones[p]==zone and ready(p) and tool:GetAttribute("Tier")~=C.tier(d) then
				Shovel.equip(p,d,zone)
			end
			if not ok then
				if records[p] then notice(p,"Escavação interrompida. Fique perto do monte.") end
				reset(kind)
				return
			end
			-- A duração do QTE não vira crédito de caminhada entre duas cavas.
			locks[p].DigPos,locks[p].DigAt=root(p).Position,os.clock()
			local hit=q.hit==true
			local tier,n=E.digRoll(d,kind=="Vein",rng,hit,{qty=region.qty+(info.qty or 0),minTier=info.minTier})
			if not tier then reset(kind) return end
			local found={}
			J.count(d,"dig")
			J.count(d,hit and "hit" or "miss")
			if hit then
				J.count(d,"hit:"..zone)
				-- Material da região vai direto ao estoque e não ocupa a mochila.
				if region.material then
					local amount=info.material or (rng:NextNumber()<math.min(1,X.MaterialChance*(1+d.bonus.material)) and rng:NextInteger(1,2) or 0)
					if amount>0 then
						d.materials[region.material]=math.min(1e6,d.materials[region.material]+amount)
						J.count(d,"material:"..zone,amount)
						table.insert(found,"+"..amount.." "..C.Materials[region.material].name)
					end
				end
				if kind=="Relic" then
					local credits=info.credits*region.order
					d.relics+=1
					d.credits=math.min(1e9,d.credits+credits)
					J.count(d,"relic")
					table.insert(found,"RELÍQUIA  +"..credits.." CR")
				end
			end
			local xp=(hit and (kind=="Relic" and X.XP.relic or X.XP.dig) or X.XP.miss)*region.xp
			table.insert(found,"+"..gain(p,d,xp).." XP")
			-- Nas regiões avançadas os raros são rotina: só o lendário vira lote público.
			local public=(kind=="Common" or kind=="Vein") and tier>=(zone=="Yard" and settings.publicTier or 5)
			if public then
				drop(node,tier,n,zone,layout)
				sync(p)
			elseif E.collect(d,tier,n) then
				notice(p,(hit and "Acerto!  +" or "Falhou  +")..n.."  "..C.Rarities[tier].item.."   "..table.concat(found,"   "),tier)
				sync(p)
			end
			layout.hide(node)
			task.delay(C.Respawn,function() spawnPile(nextKind()) end)
		end
		-- Cada passagem recebe uma única tentativa. A pá acompanha o ritmo do relógio.
		local function check()
			if not valid() then finish() return end
			local now=workspace:GetServerTimeNow()
			Q.expire(q,now)
			if q.hit~=nil then
				if not q.hit then remote:FireClient(p,"DigMiss",q.info.id) end
				task.delay(q.hit and settings.settle or settings.missDelay,finish)
				return
			end
			task.delay(.07,check)
		end
		for i=2,#q.info.targets do
			task.delay((i-1)*q.info.period,function()
				if valid() and q.hit==nil then Shovel.swing(tool,q.info.period,locks[p].ShovelAnim==true) end
			end)
		end
		task.delay(.07,check)
	end)
	digPrompt.Enabled=false
	digPrompt.Style=Enum.ProximityPromptStyle.Default
	digPrompt.KeyboardKeyCode=Enum.KeyCode.E
	digPrompt.GamepadKeyCode=Enum.KeyCode.ButtonX
	digPrompt.ClickablePrompt=true
	digPrompt.HoldDuration=0
	node:SetAttribute("Available",false)
	layout.hide(node)
	spawnPile((index==5 or index==14) and "Vein" or "Common")
end
-- O Ferro Velho abre com o servidor. As outras regiões são construídas na primeira visita.
openMine=function(zone)
	if mines[zone] or not X.isMine(zone) then return end
	mines[zone]=true
	local storage=game:GetService("ServerStorage")
	local nodes,layout=world.nodes,nil
	if zone=="Yard" then
		layout=MineLayout.new(nodes,Random.new(),storage)
	else
		local region=Mundo.ensure(zone)
		nodes=region.nodes
		layout=MineLayout.new(nodes,Random.new(),storage,region.layout)
	end
	for i,node in ipairs(nodes) do addMine(node,i,zone,layout) end
end
-- Os prêmios de evento e chefe são decididos por Mundo e creditados aqui, uma vez por entrega.
Mundo.start({
	world=world,records=records,zones=zones,notice=notice,announce=announce,sync=sync,
	prompt=prompt,
	bossExpired=function() Fight.endBoss(false) end,
	open=function(p,page,arg) remote:FireClient(p,"Open",page,arg) end,
	grant=function(p,kind,payload)
		local d=records[p]
		if not d then return false end
		if kind=="cargo" then
			if not plausibleDig(p) then return false end
			local event=X.Event
			local region=X.Regions[payload.zone]
			local tier=math.max(event.minTier,E.roll(C.Tools[C.tier(d)].odds,rng,C.Mining.weights))
			local credits=event.credits*region.order
			d.scrap[tier]=math.min(1e7,d.scrap[tier]+event.qty)
			d.credits=math.min(1e9,d.credits+credits)
			if region.material then
				d.materials[region.material]=math.min(1e6,d.materials[region.material]+2)
				J.count(d,"material:"..payload.zone,2)
			end
			J.count(d,"cargo")
			local xp=gain(p,d,event.xp*region.xp)
			notice(p,"Carga recuperada   +"..event.qty.." "..C.Rarities[tier].item.."   +"..credits.." CR   +"..xp.." XP",tier)
		elseif kind=="boss" then
			local reward=C.Boss.reward
			d.credits=math.min(1e9,d.credits+reward.credits)
			d.scrap[4]=math.min(1e7,d.scrap[4]+reward.scrap)
			for i,id in X.RegionOrder do
				local m=X.Regions[id].material
				if m and d.regions[id] then d.materials[m]=math.min(1e6,d.materials[m]+reward.material) end
			end
			J.count(d,"boss")
			local xp=gain(p,d,reward.xp)
			notice(p,"Colosso derrubado!   +"..reward.credits.." CR   +"..reward.scrap.." sucata épica   +"..xp.." XP",5)
		else return false end
		commit(p,d)
		return true
	end,
})
openMine("Yard")
-- O direito é consultado a cada sessão. Nunca vem do cliente nem é gravado como compra.
local passEnabled=not Run:IsStudio() and game.GameId>0 and E.index(C.Pass,2^53-1)
local function verifyPass(p,purchased)
	local d=records[p]
	if not passEnabled or not d or p.UserId<=0 or C.tier(d)>=2 then return end
	local token={}
	locks[p].Pass=token
	d.canBuyPass=false
	local ok,owns
	for i=1,3 do
		if records[p]~=d or locks[p].Pass~=token then return end
		ok,owns=pcall(Market.UserOwnsGamePassAsync,Market,p.UserId,C.Pass)
		if ok and (owns or not purchased) then break end
		if i<3 then task.wait(i) end
	end
	if records[p]~=d or locks[p].Pass~=token then return end
	locks[p].Pass=nil
	if not ok or (purchased and not owns) then
		warn("Steel Scrap | Não foi possível confirmar a posse do passe.")
		if purchased then notice(p,"Passe pendente. A posse será conferida ao entrar novamente.") end
	elseif owns then
		d.pass=true
		if X.isMine(zones[p]) and ready(p) then Shovel.equip(p,d,zones[p]) end
		if purchased then notice(p,"Passe confirmado. Pá de Aço liberada!") end
	elseif owns==false and C.tier(d)==1 then
		local found,info=pcall(Market.GetProductInfoAsync,Market,C.Pass,Enum.InfoType.GamePass)
		if records[p]~=d or d.pass or locks[p].Pass then return end
		d.canBuyPass=found and type(info)=="table" and info.IsForSale==true and C.tier(d)==1
	end
	sync(p)
end
Market.PromptGamePassPurchaseFinished:Connect(function(p,id,purchased)
	if purchased and id==C.Pass then verifyPass(p,true) end
end)
local function join(p)
	if joined[p] then return end
	joined[p]=true
	local d=Profiles.open(p)
	if not d then return end
	if not joined[p] or p.Parent~=Players then Profiles.save(p,d,true) return end
	local stats=Instance.new("Folder")
	stats.Name="leaderstats"
	for k,v in pairs({["Troféus"]="IntValue",Liga="StringValue",["Nível"]="IntValue"}) do
		local obj=Instance.new(v)
		obj.Name=k
		obj.Parent=stats
	end
	stats.Parent=p
	J.refresh(d)
	records[p]=d
	if d.online then task.defer(Board.publish,p.UserId,d) end
	zones[p]="Yard"
	locks[p]={}
	-- Não atrasar uma partida reservada nem interromper o retorno do PvP.
	local ok,joinData=pcall(function() return p:GetJoinData() end)
	locks[p].transfer=(game.PrivateServerId and game.PrivateServerId~="" and game.PrivateServerOwnerId==0)
		or (ok and joinData and game.PlaceId~=0 and joinData.SourcePlaceId==game.PlaceId)
	local function spawnAtYard(char)
		local hum=char:WaitForChild("Humanoid",10)
		local hrp=char:WaitForChild("HumanoidRootPart",10)
		if not hum or not hrp or p.Character~=char or owned(p)~=d then return end
		hum.Died:Connect(function()
			if p.Character==char and owned(p)==d then busy[p]=nil Fight.remove(p) end
		end)
		-- O posicionamento padrão do spawn pode sobrescrever um PivotTo imediato.
		task.wait()
		if p.Character~=char or owned(p)~=d or hum.Health<=0 then return end
		move(p,"Yard")
	end
	p.CharacterAdded:Connect(spawnAtYard)
	if p.Character then task.spawn(spawnAtYard,p.Character) end
	sync(p)
	task.spawn(verifyPass,p)
	if d.savedName then
		task.spawn(function()
			if Names.restore(d,filterFor(p)) and records[p]==d then sync(p) end
		end)
	end
end
local function leave(p)
	Fight.remove(p)
	QP.left(p)
	Mundo.leave(p)
	local d=owned(p)
	real[p]=nil
	records[p],zones[p],locks[p],busy[p],joined[p]=nil,nil,nil,nil,nil
	if d then Profiles.save(p,d,true) end
end
-- Onde cada operação pode acontecer. O restante das montagens exige as bancadas da Oficina.
-- O estoque já foi entregue fisicamente, por isso pode ser vendido pelo inventário.
local anywhere={Sell=true,Upgrade=true,UpgradeStorage=true,PetEquip=true,Claim=true,Ascend=true}
local stations={
	SellBag={"Vendor","Procure o sucateiro para vender."},
	Deposit={"Depot","Procure o transportador para guardar a carga."},
	Travel={"Terminal","Use o terminal de transporte."},
	PetCapsule={"Bots"},PetCraft={"Bots"},PetNode={"Bots"},PetReset={"Bots"},PetRecycle={"Bots"},
}
-- Entrar e sair da demonstração troca o perfil em uso; o real fica guardado e continua sendo salvo.
local function demo(p,id)
	if not Demo.allowed(p) or type(id)~="string" then return end
	local d=records[p]
	local ok,msg=true,nil
	if id=="Enter" or id=="Reset" then
		if id=="Enter" and d.demo or id=="Reset" and not d.demo then return end
		if id=="Enter" then real[p]=d end
		records[p]=Demo.fresh()
		msg=id=="Enter" and "Perfil de demonstração aberto. O perfil real está guardado." or "Perfil de demonstração zerado."
	elseif id=="Exit" then
		if not real[p] then return end
		records[p],real[p]=real[p],nil
		msg="De volta ao perfil real."
	elseif not d.demo then
		ok,msg=false,"Entre no perfil de demonstração primeiro."
	elseif id=="Event" then
		ok=Mundo.event(X.isMine(zones[p]) and zones[p] or "Yard")
		msg=ok and "Carga Perdida iniciada." or "O evento já está em andamento."
	elseif id=="Boss" then
		ok=Mundo.boss(true)
		msg=ok and "O Colosso apareceu no Ferro Velho." or "O Colosso já está em campo."
	else ok,msg=Demo.act(d,id) end
	if id=="Enter" or id=="Exit" or id=="Reset" then
		-- Uma região aberta só no outro perfil não pode continuar ocupada.
		if not X.canEnter(records[p],zones[p]) then move(p,"Yard")
		else Shovel.equip(p,records[p],zones[p]) end
	elseif id=="Tools" then Shovel.equip(p,records[p],zones[p]) end
	sync(p)
	if msg then remote:FireClient(p,"Notice",msg,nil,not ok) end
end
remote.OnServerEvent:Connect(function(p,cmd,a,b,c)
	if not records[p] or type(cmd)~="string" then return end
	-- O cliente avisa uma vez que anima a pá localmente pelos atributos DigStart/DigTime.
	if cmd=="ShovelAnim" then locks[p].ShovelAnim=true return end
	if cmd=="QTE" then
		local lock=locks[p]
		local q=lock.question
		if q and busy[p]==q and os.clock()>=(lock.inputAt or 0) then
			lock.inputAt=os.clock()+.035
			if Q.input(q,a,b,c,workspace:GetServerTimeNow()) then
				remote:FireClient(p,"DigHit",q.info.id,b,q.info.targets[b+1])
			end
		end
		return
	end
	-- Direção, guarda e ataques têm limites independentes em Fight.
	if cmd=="Fight" and (a=="Drive" or a=="Guard" or a=="Move" or a=="Wind" or a=="Rise") then
		Fight.handle(p,a,b)
		return
	end
	local kind=cmd=="Ready" and "Ready" or cmd=="Board" and "Board" or cmd=="Fight" and "Fight" or cmd=="Sync" and "Sync" or "Act"
	local now=os.clock()
	if now<(locks[p][kind] or 0) and not (cmd=="Fight" and (a=="Cancel" or a=="CancelSearch")) then return end
	locks[p][kind]=now+(kind=="Fight" and .045 or kind=="Sync" and .8 or .10)
	if cmd=="Sync" then sync(p) return end
	if cmd=="Ready" then
		if not locks[p].arrival then
			locks[p].arrival=true
			task.spawn(function()
				for _=1,80 do
					if not records[p] then return end
					if root(p) then QP.arrive(p,records[p]) return end
					task.wait(.25)
				end
				if records[p] then QP.arrive(p,records[p]) end
			end)
		end
		return
	end
	if cmd=="Board" then
		if now<(locks[p].board or 0) then return end
		locks[p].board=now+1
		local rows=Board.get()
		if records[p] then remote:FireClient(p,"Board",rows) end
		return
	end
	if cmd=="Fight" then Fight.handle(p,a,b) return end
	if not ready(p) then return end
	if cmd=="Demo" then demo(p,a) return end
	local place=stations[cmd]
	if place then
		if not Mundo.near(p,place[1],zones[p]) then
			notice(p,place[2] or "Use a Estação de Bots na Oficina.")
			return
		end
		if cmd=="Travel" then travel(p,a) return end
	elseif not anywhere[cmd] then
		local forge=cmd=="ForgeModel" or cmd=="Craft"
		local bench=forge and world.forge or world.bench
		if zones[p]~="Shop" or not near(p,bench,C.BenchRange+1) then
			notice(p,forge and "Abra a bancada de Fabricação." or "Abra a bancada de Montagem.")
			return
		end
	end
	if cmd=="Rename" then
		local lock,d=locks[p],records[p]
		if b~=true or lock.naming then return end
		if now<(lock.nameAt or 0) then notice(p,"Aguarde um instante para tentar de novo.") return end
		lock.nameAt,lock.naming=now+2,true
		local ok,msg=Names.change(d,a,filterFor(p),function()
			return records[p]==d and ready(p) and zones[p]=="Shop" and near(p,world.bench,C.BenchRange+1)
		end)
		lock.naming=nil
		if records[p]==d then
			if ok then commit(p,d) end
			notice(p,msg)
		end
		return
	end
	if cmd=="Upgrade" and locks[p].Pass then
		notice(p,"Conferindo sua Pá de Aço. Aguarde um instante.")
		return
	end
	-- c só vale em Craft: raridade de sucata preferida na refinaria (1 a 5, opcional).
	local d=records[p]
	if cmd=="Claim" or cmd=="Ascend" or cmd:sub(1,3)=="Pet" then
		local ok,msg,extra
		if cmd=="Claim" then ok,msg,extra=J.claim(d,a)
		elseif cmd=="Ascend" then ok,msg=J.ascend(d,a)
		else ok,msg,extra=B.act(d,cmd,a,b,rng) end
		if ok then
			if cmd=="Ascend" then
				if not X.canEnter(d,zones[p]) then move(p,"Yard") else Shovel.equip(p,d,zones[p]) end
			end
			-- Prêmios e gastos raros são gravados na hora.
			if cmd=="PetEquip" then sync(p) else commit(p,d) end
		end
		if msg then remote:FireClient(p,"Notice",msg,cmd~="Claim" and extra or nil,not ok) end
		if ok and cmd=="Claim" and extra then notice(p,extra,5) end
		return
	end
	local ok,msg,tier,sold=E.act(d,cmd,a,b,rng,cmd=="Craft" and c or nil)
	if ok then
		if cmd=="Sell" or cmd=="SellBag" then J.count(d,"sell") J.count(d,"sold",sold)
		elseif cmd=="Craft" or cmd=="ForgeModel" then
			J.count(d,"craft")
			gain(p,d,X.XP.craft)
		elseif cmd=="EquipRobot" and d.savedName and not d.robotName then
			task.spawn(function()
				if Names.restore(d,filterFor(p)) and records[p]==d then sync(p) end
			end)
		end
		if cmd=="Upgrade" then
			records[p].canBuyPass=false
			Shovel.equip(p,records[p],zones[p])
		end
		if cmd=="BuyRobot" or cmd=="EquipRobot" then commit(p,records[p]) else sync(p) end
	end
	if msg then remote:FireClient(p,"Notice",msg,tier,not ok) end
end)
remote.Parent=shared
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(join,p) end
local function saveStatus(p,waiting)
	if records[p] and p.Parent==Players then remote:FireClient(p,"Saving",waiting) end
end
Profiles.status=saveStatus
task.spawn(function()
	while task.wait(1) do
		for p in pairs(records) do Profiles.tick(p,owned(p),saveStatus) end
	end
end)
game:BindToClose(function()
	for p in pairs(records) do task.spawn(leave,p) end
	Profiles.flush()
end)
print("[Steel Scrap] Servidor pronto • depósitos:",#world.nodes)
