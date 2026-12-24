-- Steel Scrap | Coleção de bots: posse, cápsulas, fabricação e árvore de habilidades.
local C=require(game.ReplicatedStorage.Steel.Config)
local X=require(game.ReplicatedStorage.Steel.Expansao)
local E=require(script.Parent.Economy)
local J=require(script.Parent.Jornada)
local B={}
local function int(v,default,lo,hi)
	if type(v)~="number" or v~=v or math.abs(v)==math.huge then return default end
	return math.clamp(math.floor(v),lo,hi)
end
local function tab(v) return type(v)=="table" and v or {} end
local function total(d) local n=0 for _ in d.pets do n+=1 end return n end

table.insert(E.extensions,function(d,r)
	d.pets,d.petOn,d.pity={},{},int(r.pity,0,0,X.Capsule.pity)
	d.petSeq=int(r.petSeq,0,0,1e9)
	for id,raw in tab(r.pets) do
		local n=type(id)=="string" and tonumber(id)
		if not n or n%1~=0 or n<1 or tostring(n)~=id or type(raw)~="table" or not X.Pets[raw.m] then continue end
		local pet={m=raw.m,xp=int(raw.xp,0,0,1e6),nodes={}}
		-- Reconstrói na ordem dos requisitos: pontos e caminhos inválidos são descartados.
		for i=1,10 do
			if tab(raw.nodes)[tostring(i)]==true and X.canLearn(pet,i) then pet.nodes[tostring(i)]=true end
		end
		d.pets[id]=pet
		d.petSeq=math.max(d.petSeq,n)
	end
	for _,id in ipairs(tab(r.petOn)) do
		if type(id)=="string" and d.pets[id] and #d.petOn<X.PetSlots and not table.find(d.petOn,id) then table.insert(d.petOn,id) end
	end
end)

function B.grant(d,model)
	if not X.Pets[model] or total(d)>=X.MaxPets then return end
	d.petSeq+=1
	local id=tostring(d.petSeq)
	d.pets[id]={m=model,xp=0,nodes={}}
	return id
end
J.grantPet=B.grant

function B.draw(d,rng)
	local floor=d.pity+1>=X.Capsule.pity and X.Capsule.floor or 1
	local odds,sum={},0
	for i,r in ipairs(X.PetRarities) do odds[i]=i>=floor and r.odds or 0 sum+=odds[i] end
	local rarity=E.roll(odds,rng,sum)
	local list={}
	for _,id in X.PetOrder do if X.Pets[id].rarity==rarity then table.insert(list,id) end end
	d.pity=rarity>=X.Capsule.floor and 0 or d.pity+1
	return list[rng:NextInteger(1,#list)],rarity
end

-- Devolve ok, mensagem, raridade.
function B.act(d,cmd,a,b,rng)
	if cmd=="PetCapsule" then
		if total(d)>=X.MaxPets then return false,"Coleção cheia. Recicle um bot." end
		if d.capsules>0 then d.capsules-=1
		elseif d.credits>=X.Capsule.price then d.credits-=X.Capsule.price
		else return false,"Faltam "..(X.Capsule.price-d.credits).." CR." end
		local model,rarity=B.draw(d,rng)
		B.grant(d,model)
		J.count(d,"capsule")
		return true,"Cápsula aberta: "..X.Pets[model].name.."  •  "..X.PetRarities[rarity].name,rarity
	elseif cmd=="PetCraft" then
		local info=type(a)=="string" and X.Pets[a]
		if not info then return false end
		if total(d)>=X.MaxPets then return false,"Coleção cheia. Recicle um bot." end
		local missing=C.missing(d,info.craft)
		if missing~="" then return false,"Falta   "..missing end
		d.credits-=C.price(d,info.craft.price)
		for t,n in ipairs(info.craft.materials) do d.scrap[t]-=n end
		for t,n in ipairs(info.craft.extra or {}) do d.materials[t]-=n end
		B.grant(d,a)
		J.count(d,"craft")
		return true,info.name.." montado. Equipe-o para trabalhar.",info.rarity
	end
	local pet=type(a)=="string" and d.pets[a]
	if not pet then return false end
	local info=X.Pets[pet.m]
	if cmd=="PetEquip" then
		local at=table.find(d.petOn,a)
		if at then
			table.remove(d.petOn,at)
			J.refresh(d)
			return true,info.name.." guardado."
		end
		if #d.petOn>=X.PetSlots then return false,"Você já tem "..X.PetSlots.." bots em campo. Guarde um deles." end
		table.insert(d.petOn,a)
		J.refresh(d)
		return true,info.name.." em campo."
	elseif cmd=="PetNode" then
		if type(b)~="number" then return false end
		local ok,why=X.canLearn(pet,b)
		if not ok then return false,why end
		pet.nodes[tostring(b)]=true
		J.count(d,"node")
		J.refresh(d)
		local node=X.node(pet.m,b)
		return true,node.name.."   "..X.percent(node.stat,node.value)
	elseif cmd=="PetReset" then
		if next(pet.nodes)==nil then return false,"Nenhuma habilidade para devolver." end
		if d.credits<X.PetReset.price then return false,"Faltam "..(X.PetReset.price-d.credits).." CR." end
		d.credits-=X.PetReset.price
		pet.nodes={}
		J.refresh(d)
		return true,"Pontos de "..info.name.." devolvidos."
	elseif cmd=="PetRecycle" then
		if table.find(d.petOn,a) then return false,"Guarde o bot antes de reciclar." end
		local value=X.PetRecycle[info.rarity]
		d.pets[a]=nil
		d.credits=math.min(1e9,d.credits+value)
		return true,info.name.." reciclado   +"..value.." CR"
	end
	return false
end
return B
