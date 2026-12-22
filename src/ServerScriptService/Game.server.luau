-- Steel Scrap | Autoridade de sessão, viagens, mineração e comunicação com o cliente.
local Players=game:GetService("Players")
local Market=game:GetService("MarketplaceService")
local Run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Steel")
local C=require(shared.Config)
local Names=require(script.Parent.Names)
local E=require(script.Parent.Economy)
local Profiles=require(script.Parent.Profiles)
local Shovel=require(script.Parent.Shovel)
local Fight=require(script.Parent.Fight)
local QP=require(script.Parent.Matchmaking)
local Ladder=require(script.Parent.Ladder)
local Board=require(script.Parent.GlobalBoard)
Profiles.confirmed=Board.publish
local world=require(script.Parent.World).load()
local demo=workspace:FindFirstChild("RebiteEditor")
if demo then demo:Destroy() end
local stopping=false
local remote=Instance.new("RemoteEvent")
remote.Name="Channel"
local rng=Random.new()
local records,zones,busy,locks,joined={},{},{},{},{}
local names={Yard="Ferro Velho",Shop="Oficina"}

local function notice(p,msg,tier)
	if p.Parent==Players then remote:FireClient(p,"Notice",msg,tier) end
end
local function sync(p)
	local d=records[p]
	if not d then return end
	p.leaderstats["Troféus"].Value=d.trophies
	p.leaderstats.Liga.Value=C.league(d.trophies)
	local view=table.clone(d)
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
	return records[p] and not busy[p] and root(p) and (zones[p]=="Yard" or zones[p]=="Shop")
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
		local d=records[p]
		if not Names.receipt(d,info.PurchaseId,function()
			return Profiles.save(p,d,false,Profiles.status)
		end) then return retry end
		if records[p]==d then
			sync(p)
			notice(p,"Troca de nome creditada.")
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end
QP.init(function(p,...) if p.Parent==Players then remote:FireClient(p,...) end end)
Fight.init(remote,{
	available=available,locked=QP.locked,
	fighter=function(p) return C.fighter(records[p]) end,
	notice=notice,
	unlocked=function(p,i) return E.index(i,C.unlocked(records[p])) end,
	enqueue=function(p,t) QP.enqueue(p,t,records[p]) end,
	dequeue=QP.remove,
	campaign=function(p,i,winner,quit,active)
		local d=records[p]
		if not winner then return end
		local won=winner==1
		if won then d.campaignWins+=1 else d.campaignLosses+=1 end
		local msg
		if quit then msg="Você abandonou o capítulo. Nenhum prêmio."
		elseif won or active then msg=E.reward(d,won,i,false)
		else msg="Sem prêmio por inatividade." end
		commit(p,d)
		return msg
	end,
	ranked=function(a,b,winner,quit,active)
		local results=Ladder.settle(records[a],records[b],a.UserId,b.UserId,winner,quit,active,os.time())
		local messages={}
		for i,p in ipairs({a,b}) do
			local result,d=results[i],records[p]
			if winner then
				local text=result.reason or string.format("%+d pts  ·  %s",result.change,C.rank(d.elo))
				if result.paid then text..="\n"..E.reward(d,i==winner,1,true) end
				messages[i]=(quit and (i==winner and "W.O.  " or "Abandono  ") or "")..text
				commit(p,d)
			end
			if not stopping then QP.finished(p) end
		end
		return messages
	end,
})
local function move(p,zone)
	local hrp=root(p)
	if not hrp then return end
	zones[p]=zone
	hrp.AssemblyLinearVelocity=Vector3.zero
	hrp.AssemblyAngularVelocity=Vector3.zero
	p.Character:PivotTo(world.spawns[zone])
	-- Referência do antiteleporte: chegar por portal ou renascer é um salto legítimo.
	if locks[p] then
		locks[p].DigPos=world.spawns[zone].Position
		locks[p].DigAt=os.clock()
		locks[p].DigDebt=0
	end
	Shovel.equip(p,records[p],zone)
	sync(p)
end
local function travel(p,zone)
	if type(zone)~="string" or (zone~="Yard" and zone~="Shop") or not world.spawns[zone] or not ready(p) then return end
	local token={}
	busy[p]=token
	remote:FireClient(p,"Travel",names[zone])
	task.delay(.24,function()
		if busy[p]~=token then return end
		move(p,zone)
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
	prompt(part,"Viajar",names[target],9,function(p)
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
			if zones[p]=="Yard" then plausibleDig(p) end
		end
	end
end)

local Q=require(script.Parent.Challenge)
local settings=C.Mining
local layout=require(script.Parent.MineLayout).new(world.nodes,Random.new(),game:GetService("ServerStorage"))
local function announce(msg,tier)
	for p in pairs(records) do notice(p,msg,tier) end
end
-- O lote nasce acima da escavação, sem dono. O aviso precede a ativação do prompt.
local function drop(node,tier,n)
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
		if not live or age<settings.unlock or age>=settings.lifetime or zones[p]~="Yard"
			or not near(p,item,settings.reach) or not plausibleDig(p) then return end
		if not E.collect(records[p],tier,n) then notice(p,"Libere "..n.." espaços para recolher o lote.") return end
		live=false -- nenhuma espera entre a verificação, o crédito e a retirada
		item:Destroy()
		sync(p)
		announce(p.DisplayName.." levou "..n.." × "..spec.item,tier)
	end,function() return live end)
	pr.Enabled=false
	announce(spec.name.." no ferro-velho! Siga a coluna de luz.",tier)
	task.delay(settings.unlock,function()
		if live then pr.Enabled=true end
	end)
	task.delay(settings.lifetime,function()
		if live then live=false item:Destroy() end
	end)
end

local function addMine(node,index)
	local original=node.Color
	local vein,digPrompt
	local function reset(rich)
		vein=rich
		node.Color=rich and Color3.fromRGB(41,158,177) or original
		node:SetAttribute("Vein",rich)
		node:SetAttribute("Available",true)
		digPrompt.Enabled=true
	end
	local function spawnPile(rich)
		local nearby={}
		for other in pairs(records) do
			local hrp=root(other)
			if hrp and zones[other]=="Yard" then table.insert(nearby,hrp.Position) end
		end
		if layout.place(node,nearby) then
			reset(rich)
		else
			task.delay(1,function() spawnPile(rich) end)
		end
	end
	-- A mesma interação acompanha a pilha quando ela reaparece em outra posição.
	digPrompt=prompt(node,"Cavar","Sucata",settings.digReach,function(p)
		if zones[p]~="Yard" or not node:GetAttribute("Available")
			or node.Parent.Parent~=layout.folder or not near(p,node,settings.digReach) then return end
		local d=records[p]
		if C.count(d)>=C.Tools[C.tier(d)].cap then notice(p,"Inventário cheio. Venda sucata para liberar espaço.") return end
		local tool=p.Character:FindFirstChildOfClass("Tool")
		if not tool or not tool:GetAttribute("SteelTool") or tool:GetAttribute("Tier")~=C.tier(d) then
			Shovel.equip(p,d,"Yard")
			tool=p.Character:FindFirstChildOfClass("Tool")
		end
		if not tool or not tool:GetAttribute("SteelTool") then return end
		if not plausibleDig(p) then notice(p,"Deslocamento rápido demais. Caminhe até o monte.") return end
		node:SetAttribute("Available",false)
		digPrompt.Enabled=false
		local measured,rtt=pcall(function() return p:GetNetworkPing() end)
		local q=Q.new(rng,C.Tools[C.tier(d)],workspace:GetServerTimeNow(),measured and rtt or 0)
		local duration=q.info.duration
		local char=p.Character
		busy[p],locks[p].question=q,q
		tool:SetAttribute("Deposit",node.Name)
		Shovel.swing(tool,q.info.period,locks[p].ShovelAnim==true)
		remote:FireClient(p,"Dig",duration,Q.public(q))
		local function valid()
			return busy[p]==q and records[p]==d and p.Character==char and zones[p]=="Yard"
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
			if records[p]==d and zones[p]=="Yard" and ready(p) and tool:GetAttribute("Tier")~=C.tier(d) then
				Shovel.equip(p,d,"Yard")
			end
			if not ok then
				if records[p] then notice(p,"Escavação interrompida. Fique perto do monte.") end
				reset(vein)
				return
			end
			-- A duração do QTE não vira crédito de caminhada entre duas cavas.
			locks[p].DigPos,locks[p].DigAt=root(p).Position,os.clock()
			local tier,n=E.digRoll(d,vein,rng,q.hit==true)
			if not tier then reset(vein) return end
			if tier>=settings.publicTier then
				drop(node,tier,n)
			elseif E.collect(d,tier,n) then
				notice(p,(q.hit and "Acerto!  +" or "Falhou  +")..n.."  "..C.Rarities[tier].item,tier)
				sync(p)
			end
			layout.hide(node)
			task.delay(C.Respawn,function() spawnPile(rng:NextNumber()<C.VeinChance) end)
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
	spawnPile(index==5 or index==14)
end
for i,node in ipairs(world.nodes) do addMine(node,i) end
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
		if zones[p]=="Yard" and ready(p) then Shovel.equip(p,d,"Yard") end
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
	for k,v in pairs({["Troféus"]="IntValue",Liga="StringValue"}) do
		local obj=Instance.new(v)
		obj.Name=k
		obj.Parent=stats
	end
	stats.Parent=p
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
		if not hum or not hrp or p.Character~=char or records[p]~=d then return end
		hum.Died:Connect(function()
			if p.Character==char and records[p]==d then
				busy[p]=nil
				-- A reserva ainda existe antes de Fight.remove apagar a espera.
				if not QP.cancelArrival(p) then Fight.remove(p) end
			end
		end)
		-- O posicionamento padrão do spawn pode sobrescrever um PivotTo imediato.
		task.wait()
		if p.Character~=char or records[p]~=d or hum.Health<=0 then return end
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
local function leave(p,reason)
	local interrupted=stopping or (reason~=nil and reason==Enum.PlayerExitReason.PlatformKick)
	Fight.remove(p,interrupted)
	QP.left(p)
	local d=records[p]
	records[p],zones[p],locks[p],busy[p],joined[p]=nil,nil,nil,nil,nil
	if d then Profiles.save(p,d,true) end
end
remote.OnServerEvent:Connect(function(p,cmd,a,b,c,quotedPrice)
	if stopping or not records[p] or type(cmd)~="string" then return end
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
	if cmd=="Fight" and (a=="Drive" or a=="Guard" or a=="Move" or a=="Wind") then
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
	if cmd~="Sell" and cmd~="Upgrade" then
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
	-- Uma segunda ativação de um cartão antigo não autoriza o novo preço.
	if cmd=="Craft" and b==0 and E.index(a,#C.Slots) then
		local plan=C.refinePlan(records[p],C.Slots[a].key)
		if quotedPrice~=plan.price then
			sync(p)
			notice(p,"A receita mudou. Confira o custo antes de refinar.")
			return
		end
	end
	-- c só vale em Craft: raridade de sucata preferida na refinaria (1 a 5, opcional).
	local ok,msg,tier=E.act(records[p],cmd,a,b,rng,cmd=="Craft" and c or nil)
	if ok then
		if cmd=="Upgrade" then
			records[p].canBuyPass=false
			Shovel.equip(p,records[p],zones[p])
		end
		sync(p)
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
		for p,d in pairs(records) do Profiles.tick(p,d,saveStatus) end
	end
end)
game:BindToClose(function()
	stopping=true
	Fight.shutdown()
	for p in pairs(records) do task.spawn(leave,p) end
	Profiles.flush()
end)
print("[Steel Scrap] Servidor pronto • depósitos:",#world.nodes)
