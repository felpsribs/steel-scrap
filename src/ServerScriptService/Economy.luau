-- Operações sem espera. Somente este módulo altera inventário e saldo durante as trocas.
local C=require(game.ReplicatedStorage.Steel.Config)
local E={}
-- Módulos da expansão acrescentam campos ao carregar: cada função recebe (perfil novo, dados brutos).
-- Precisam estar registrados antes da primeira abertura de perfil (ver Jornada).
E.extensions={}
function E.index(i,n)
	return type(i)=="number" and i>=1 and i<=n and i%1==0
end
local function num(v,default,lo,hi)
	if type(v)~="number" or v~=v or math.abs(v)==math.huge then return default end
	return math.clamp(math.floor(v),lo,hi)
end
local function record(t)
	return type(t)=="table" and t or {}
end
-- Os campos do robô ativo ficam no nível principal para combate e fabricação.
-- Somente os demais robôs ficam na garagem. Nenhuma tabela é compartilhada.
local function loadRobot(r,id)
	local d=C.starter(id)
	d.paint=num(r.paint,1,1,#C.Paints)
	d.number=num(r.number,7,0,99)
	d.pose=C.poseId(r.pose)
	d.decal=num(r.decal,1,1,#C.Decals)
	-- O texto salvo precisa passar pelo filtro novamente a cada sessão.
	if type(r.savedName)=="string" and #r.savedName<=80 and utf8.len(r.savedName) then
		d.savedName=r.savedName
	end
	for _,slot in ipairs(C.Slots) do
		local key=slot.key
		local old=record(record(r.bag)[key])
		local counts={1,0,0,0,0}
		for t=1,5 do counts[t]=num(old[t],counts[t],t==1 and 1 or 0,1e6) end
		d.bag[key]=counts
		local tier=num(record(r.parts)[key],1,1,5)
		d.parts[key]=counts[tier]>0 and tier or 1
		local catalog=C.Catalog[C.kind(key)]
		if catalog then
			local inventory={}
			local saved=record(record(r.forged)[key])
			for _,id in ipairs(catalog) do
				if id~="Base" and saved[id]==true then inventory[id]=true end
			end
			d.forged[key]=inventory
			local selected=record(r.models)[key]
			d.models[key]=inventory[selected] and selected or "Base"
		end
	end
	return d
end

local function activate(d,nextRobot)
	local previous={savedName=d.savedName,robotName=d.robotName} -- o nome pertence ao robô e pode não existir
	local savedName,robotName=nextRobot.savedName,nextRobot.robotName
	for key,value in nextRobot do
		if key=="savedName" or key=="robotName" then continue end
		previous[key]=d[key]
		d[key]=value
	end
	d.savedName,d.robotName=savedName,robotName
	d.garage[previous.robot]=previous
	d.garage[d.robot]=nil
end

function E.load(raw)
	local r=record(raw)
	-- Os antigos estilos eram gratuitos. A montagem existente pertence ao Rebite.
	local d=loadRobot(r,C.Robots[r.robot] and r.robot or "Rebite")
	d.garage={}
	d.credits=num(r.credits,45,0,1e9)
	d.shovel=num(r.shovel,1,1,#C.Tools)
	d.trophies=num(r.trophies,0,0,1e9)
	d.name=num(r.name,1,1,#C.Names)
	d.scrap,d.firsts,d.version,d.dug={},{},1,r.dug==true
	d.renames=num(r.renames,0,0,1e9)
	d.receipts={}
	for id,ok in record(r.receipts) do
		if ok==true and type(id)=="string" and #id<=128 then d.receipts[id]=true end
	end
	for i=1,5 do d.scrap[i]=num(record(r.scrap)[i],0,0,1e7) end
	-- Mochila separada do estoque. Um perfil anterior conserva a capacidade que a pá dava.
	d.carga,d.materials,d.mastery={},{},{}
	for i=1,5 do d.carga[i]=num(record(r.carga)[i],0,0,1e5) end
	for i=1,#C.Materials do d.materials[i]=num(record(r.materials)[i],0,0,1e6) end
	d.storage=num(r.storage,math.min(d.shovel,5),1,#C.Storages)
	for id in C.Cores do d.mastery[id]=num(record(r.mastery)[id],0,0,1e6) end
	-- v4: primeira vitória contra cada rival. Perfis antigos começam sem nenhuma.
	for i=1,#C.Foes do d.firsts[i]=record(r.firsts)[i]==true end
	for id,stored in record(r.garage) do
		if id~=d.robot and C.Robots[id] and type(stored)=="table" then
			d.garage[id]=loadRobot(stored,id)
		end
	end
	if d.robot~="Rebite" and not d.garage.Rebite then d.garage.Rebite=C.starter("Rebite") end
	-- Campos opcionais da v1. Não inferir derrotas nem bônus de capítulos pulados.
 local cleared=0
 for _,won in ipairs(d.firsts) do if won then cleared+=1 end end
 d.campaignWins=num(r.campaignWins,cleared,cleared,1e9)
 d.campaignLosses=num(r.campaignLosses,0,0,1e9)
 d.elo=num(r.elo,C.PvP.initial,C.PvP.floor,C.PvP.ceiling)
 d.pvpWins=num(r.pvpWins,0,0,1e9)
 d.pvpLosses=num(r.pvpLosses,0,0,1e9)
 d.recent={}
 local now=os.time()
 for key,stamp in pairs(record(r.recent)) do
  if type(key)=="string" and key:match("^u%-?%d+$") and type(stamp)=="number"
   and stamp>now-C.PvP.rematch and stamp<=now+5 then d.recent[key]=stamp end
 end
 for _,extend in E.extensions do extend(d,r) end
 return d
end
function E.roll(odds,rng,total)
	local n=rng:NextInteger(1,total or 1000)
	for i,w in ipairs(odds) do
		n-=w
		if n<=0 then return i end
	end
	return 1
end
-- A tiragem não credita o jogador. Um lote público tem um único destinatário.
-- extra (opcional): qty e minTier do depósito especial e da região.
function E.digRoll(d,vein,rng,hit,extra)
	local m=C.Mining
	local tool=C.Tools[C.tier(d)]
	local bonus=d.bonus or {}
	local space=C.capacity(d)-C.load(d)
	if space<1 then return end
	if not hit then return 1,math.min(space,m.missAmount) end
	local tier=extra and extra.minTier or 1
	local odds,total=tool.odds,m.weights
	if (bonus.luck or 0)>0 then
		odds,total={},0
		for i,w in ipairs(tool.odds) do
			odds[i]=i==1 and w or math.floor(w*(1+bonus.luck))
			total+=odds[i]
		end
	end
	for _=1,vein and m.veinRolls or 1 do
		tier=math.max(tier,E.roll(odds,rng,total))
	end
	local qty=rng:NextInteger(3,6)+m.hitBonus+(vein and 2 or 0)+(tool.qty or 0)+(extra and extra.qty or 0)
	qty=math.floor(qty*(1+(bonus.amount or 0))+.5)
	if (bonus.double or 0)>0 and rng:NextNumber()<bonus.double then qty*=2 end
	return tier,math.min(space,d.dug and qty or math.max(qty,m.first))
end
function E.collect(d,tier,n)
	if not E.index(tier,#C.Rarities) or not E.index(n,C.capacity(d)-C.load(d)) then return false end
	d.carga[tier]+=n
	d.dug=true
	return true
end
-- c (opcional, só em Craft) escolhe a raridade de sucata consumida primeiro.
function E.act(d,cmd,a,b,rng,c)
	if cmd=="Sell" and E.index(a,5) then
		local n=d.scrap[a]
		if n==0 then return false,"Sem sucata dessa raridade." end
		local price=C.sale(d,a,n)
		if d.credits+price>1e9 then return false,"Gaste alguns créditos antes de vender." end
		d.credits+=price
		d.scrap[a]=0
		return true,"Venda concluída   +"..price.." CR",nil,n
	elseif cmd=="SellBag" then
		local n,price=C.load(d),0
		if n==0 then return false,"Mochila vazia. Cave um monte primeiro." end
		for t,q in ipairs(d.carga) do price+=C.sale(d,t,q) end
		if d.credits+price>1e9 then return false,"Gaste alguns créditos antes de vender." end
		d.credits+=price
		d.carga={0,0,0,0,0}
		return true,n..(n==1 and " unidade vendida   +" or " unidades vendidas   +")..price.." CR",nil,n
	elseif cmd=="Deposit" then
		local n=C.load(d)
		if n==0 then return false,"Mochila vazia." end
		for t,q in ipairs(d.carga) do
			local moved=math.min(q,1e7-d.scrap[t])
			d.scrap[t]+=moved
			d.carga[t]-=moved
		end
		return true,n..(n==1 and " unidade guardada" or " unidades guardadas").." no estoque da Oficina.",nil,n
	elseif cmd=="UpgradeStorage" then
		local item=C.Storages[d.storage+1]
		if not item or a~=d.storage+1 then return false,"Confira o nível do armazenamento." end
		local missing=C.gear(d,item)
		if missing~="" then return false,"Falta   "..missing end
		d.credits-=item.price
		for t,n in ipairs(item.materials or {}) do d.materials[t]-=n end
		d.storage+=1
		return true,item.name.." equipado. Capacidade "..C.capacity(d).."."
	elseif cmd=="Upgrade" then
		local nextTier=C.tier(d)+1
		local tool=C.Tools[nextTier]
		if not tool or a~=nextTier then return false,"Confira o nível da pá." end
		if d.credits<tool.price then return false,"Faltam "..(tool.price-d.credits).." CR. Venda sucata ou lute." end
		local missing=C.gear(d,tool)
		if missing~="" then return false,"Falta   "..missing end
		d.credits-=tool.price
		for t,n in ipairs(tool.materials or {}) do d.materials[t]-=n end
		d.shovel=nextTier
		return true,tool.name.." equipada."
	elseif cmd=="BuyRobot" or cmd=="EquipRobot" then
		local item=type(a)=="string" and C.Robots[a]
		if not item or a==d.robot then return false end
		local owned=d.garage[a]
		if cmd=="EquipRobot" then
			if not owned then return false,"Compre este robô primeiro." end
			activate(d,owned)
			return true,item.name.." equipado."
		end
		if owned or item.price==0 then return false,"Você já tem este robô." end
		local garage=1
		for _ in d.garage do garage+=1 end
		if garage>=C.MaxRobots then return false,"Garagem cheia. O limite é de "..C.MaxRobots.." robôs." end
		if d.credits<item.price then return false,"Faltam "..(item.price-d.credits).." CR." end
		local starter=C.starter(a)
		d.credits-=item.price
		activate(d,starter)
		return true,item.name.." comprado e equipado."
	elseif cmd=="ApplyBuild" then
		-- Copiar só os campos validados e trocar tudo de uma vez.
		if type(a)~="table" or a.robot~=d.robot or a.style~=nil or type(a.models)~="table" or type(a.parts)~="table" then return false end
		local nextBuild={parts={},models={}}
		for k,n in {paint=#C.Paints,decal=#C.Decals,pose=#C.Poses,number=100} do
			local val=a[k]
			if k=="number" then
				if type(val)~="number" or not E.index(val+1,n) then return false end
			elseif not E.index(val,n) then return false end
			nextBuild[k]=val
		end
		for _,entry in C.Slots do
			local key=entry.key
			local tier=a.parts[key]
			if not E.index(tier,5) or d.bag[key][tier]<1 then return false,"Qualidade indisponível." end
			nextBuild.parts[key]=tier
			local kind=C.kind(key)
			if kind then
				local id=a.models[key]
				if type(id)~="string" or not table.find(C.Catalog[kind],id) or not C.owns(d,key,id) then
					return false,"Modelo indisponível para este lado."
				end
				nextBuild.models[key]=id
			end
		end
		for key,value in nextBuild do d[key]=value end
		return true,"Montagem aplicada."
	elseif cmd=="Customize" then
		local limits={pose=#C.Poses,paint=#C.Paints,number=100,decal=#C.Decals}
		if type(a)~="string" or not limits[a] or not E.index(b,limits[a]) then return false end
		d[a]=a=="number" and b-1 or b
		return true
	elseif (cmd=="ForgeModel" or cmd=="MountModel") and E.index(a,#C.Slots) then
		local key=C.Slots[a].key
		local kind=C.kind(key)
		if not kind or type(b)~="string" or not table.find(C.Catalog[kind],b) then return false end
		local item=C.Models[b]
		local name=item and item.name or C.Slots[a].model
		if cmd=="MountModel" then
			if not C.owns(d,key,b) then return false,"Fabrique o modelo para este lado primeiro." end
			d.models[key]=b
			return true,C.Slots[a].name.."   •   "..name.." em uso."
		end
		if C.owns(d,key,b) then return false,"Já fabricado para este lado. Nenhum material gasto." end
		local missing=C.missing(d,item)
		if missing~="" then return false,"Falta   "..missing end
		for t,n in ipairs(item.materials) do d.scrap[t]-=n end
		for t,n in ipairs(item.extra or {}) do d.materials[t]-=n end
		d.credits-=C.price(d,item.price)
		d.forged[key][b]=true
		return true,name.." disponível em Montagem."
	elseif (cmd=="Craft" or cmd=="Equip") and E.index(a,#C.Slots) then
		local slot=C.Slots[a]
		local key=slot.key
		local counts=d.bag[key]
		if cmd=="Equip" then
			if not E.index(b,5) or counts[b]==0 then return false,"Fabrique a peça primeiro." end
			d.parts[key]=b
			return true,slot.name.." • "..C.Rarities[b].name.." equipada."
		end
		if b~=0 and not E.index(b,5) then return false end
		if c~=nil and not E.index(c,5) then return false end
		if b>0 and counts[b]>0 then
			return false,"Você já tem essa peça. Abra Montagem para equipá-la."
		end
		local recipe=b==0 and C.Recipe or C.Plans[b]
		if C.count(d)<recipe.cost then return false,"Faltam "..(recipe.cost-C.count(d)).." unidades de sucata." end
		local price=C.price(d,recipe.price)
		if d.credits<price then return false,"Faltam "..(price-d.credits).." créditos." end
		local use,weights,total
		local tier=b
		if b==0 then
			use,weights,total=C.refine(d,key,c)
			if total<=0 then return false,"Nenhuma qualidade nova disponível. Materiais preservados." end
			tier=E.roll(weights,rng,total)
		else
			use=C.scrapUse(d,recipe.cost)
		end
		if counts[tier]>0 then return false,"Qualidade já fabricada. Materiais preservados." end
		for t,n in ipairs(use) do d.scrap[t]-=n end
		d.credits-=price
		counts[tier]=1
		return true,slot.name.."   •   "..C.Rarities[tier].name.." disponível em Montagem",tier
	end
	return false
end
function E.reward(d,won,level,pvp)
	local reward=pvp=="Casual" and C.Rewards.casual or pvp and C.Rewards.pvp or C.Rewards.npc[level]
	local credits=math.min(won and reward[1] or C.Rewards.participation,1e9-d.credits)
	local points=math.min(won and not pvp and reward[2] or 0,1e9-d.trophies)
	local scrap=math.min(won and reward[3] or 0,1e7-d.scrap[3])
	d.credits+=credits
	d.trophies+=points
	d.scrap[3]+=scrap -- Prêmio cabe mesmo com a mochila cheia. Vender ou usar antes de voltar a cavar.
	local text="+"..credits.." CR"..(won and ("   +"..scrap.." sucata rara"..(pvp and "" or "   +"..points.." troféus")) or "")
	-- Bônus único por rival da arena. Gravado no perfil para nunca repetir.
	local bonus=won and not pvp and E.index(level,#C.Foes) and C.Rewards.first[level]
	if bonus and not d.firsts[level] then
		d.firsts[level]=true
		local extra=math.min(bonus[1],1e9-d.credits)
		local epic=math.min(bonus[2],1e7-d.scrap[4])
		d.credits+=extra
		d.scrap[4]+=epic
		text..="   1ª vitória: +"..extra.." CR   +"..epic.." sucata épica"
	end
	return text
end
return E
