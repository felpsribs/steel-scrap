-- Steel Scrap | Progressão do jogador: XP, missões, regiões, maestria e ascensão.
-- Operações sem espera, como em Economy. Nada aqui confia em valores do cliente.
local C=require(game.ReplicatedStorage.Steel.Config)
local X=require(game.ReplicatedStorage.Steel.Expansao)
local E=require(script.Parent.Economy)
local J={}
local Counters={}
for _,k in {"dig","hit","miss","sell","sold","craft","node","relic","cargo","boss","capsule","win"} do Counters[k]=true end
for id in X.Regions do Counters["hit:"..id],Counters["material:"..id]=true,true end

local function int(v,default,lo,hi)
	if type(v)~="number" or v~=v or math.abs(v)==math.huge then return default end
	return math.clamp(math.floor(v),lo,hi)
end
local function tab(v) return type(v)=="table" and v or {} end

-- Aditivo e idempotente: um perfil da v1 ganha os campos novos sem perder nada.
table.insert(E.extensions,function(d,r)
	d.xp=int(r.xp,0,0,X.TotalXP[X.MaxLevel])
	d.levelPaid=int(r.levelPaid,1,1,X.MaxLevel)
	d.gen=int(r.gen,1,1,X.Ascension.max)
	d.relics=int(r.relics,0,0,1e9)
	d.capsules=int(r.capsules,0,0,1e6)
	d.counts,d.claims,d.regions={},{},{Yard=true}
	for k,v in tab(r.counts) do if Counters[k] then d.counts[k]=int(v,0,0,1e9) end end
	if r.counts==nil and d.dug then d.counts.dig=1 end
	for k,v in tab(r.claims) do if X.Missions[k] then d.claims[k]=int(v,0,0,1e5) end end
	for k,v in tab(r.regions) do if X.Regions[k] and v==true then d.regions[k]=true end end
end)

-- level e bonus são derivados. Recalcular depois de qualquer mudança em XP, bots ou geração.
function J.refresh(d)
	d.level=X.level(d.xp)
	d.bonus=X.bonus(d)
end
function J.count(d,key,n)
	assert(Counters[key],"Contador desconhecido: "..tostring(key))
	d.counts[key]=math.min(1e9,(d.counts[key] or 0)+(n or 1))
end
local function pay(d,r)
	if r.credits then d.credits=math.min(1e9,d.credits+r.credits) end
	if r.rare then d.scrap[3]=math.min(1e7,d.scrap[3]+r.rare) end
	if r.capsule then d.capsules=math.min(1e6,d.capsules+r.capsule) end
end
-- Devolve o XP creditado e, se houve, o texto de subida de nível.
function J.xp(d,amount)
	local n=math.max(0,math.floor(amount*(1+(d.bonus and d.bonus.xp or 0))+.5))
	d.xp=math.min(X.TotalXP[X.MaxLevel],d.xp+n)
	for _,id in d.petOn or {} do
		local pet=d.pets[id]
		if pet then pet.xp=math.min(1e6,pet.xp+math.ceil(n*.5)) end
	end
	local level=X.level(d.xp)
	local text
	if level>d.levelPaid then
		local credits=0
		for i=d.levelPaid+1,level do
			local r=X.levelReward(i)
			credits+=r.credits
			pay(d,r)
		end
		d.levelPaid=level
		text="NÍVEL "..level.."!   +"..credits.." CR"
		for _,id in X.RegionOrder do
			local region=X.Regions[id]
			if region.level==level then text..="   "..region.name.." ao alcance" end
		end
	end
	J.refresh(d)
	return n,text
end
function J.enter(d,zone)
	local ok,why=X.canEnter(d,zone)
	if not ok then return false,why end
	if X.Regions[zone] then d.regions[zone]=true end
	return true
end
function J.claim(d,id)
	local m=type(id)=="string" and X.Missions[id]
	if not m then return false end
	if not X.missionOpen(d,m) then return false,"Missão ainda bloqueada." end
	local _,_,ready=X.progress(d,m)
	if not ready then return false,"Conclua a missão antes de resgatar." end
	local r=m.reward
	if r.pet and not J.grantPet(d,r.pet) then return false,"Sem espaço para o bot. Recicle um deles na estação." end
	d.claims[id]=(d.claims[id] or 0)+1
	pay(d,r)
	local _,level=J.xp(d,r.xp or 0)
	return true,m.title.."   "..X.rewardText(r),level
end
-- Preenchido por Bots. Separado para não haver dependência circular.
function J.grantPet() return false end
-- Só o núcleo usado, só com participação real. info vem do servidor de luta.
function J.master(d,info,won)
	local id=info and info.core
	if not C.Cores[id] or (info.hits or 0)<1 then return end
	local before=C.mastery(d,id)
	local gain=math.min(info.hits,40)*C.Mastery.hit+(won and C.Mastery.win or C.Mastery.loss)
	d.mastery[id]=math.min(1e6,d.mastery[id]+gain)
	local level=C.mastery(d,id)
	if level>before then
		return "Maestria "..C.Cores[id].name.." "..level..(C.Mastery.unlock[level] and ": "..C.Mastery.unlock[level] or "")
	end
end
function J.ascend(d,confirmed)
	if confirmed~=true then return false end
	local ok,why=X.canAscend(d)
	if not ok then return false,why end
	d.gen+=1
	d.credits,d.shovel,d.storage,d.xp,d.levelPaid=45,1,1,0,1
	for i=1,5 do d.scrap[i],d.carga[i]=0,0 end
	for i=1,#C.Materials do d.materials[i]=0 end
	d.regions={Yard=true}
	J.refresh(d)
	return true,X.Ascension.names[d.gen].." alcançada. Robôs, bots e cinturões preservados."
end
return J
