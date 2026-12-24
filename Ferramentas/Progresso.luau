-- Verifica custos, recompensas e uma rota gratuita de venda para comprar todas as pás.
local fs,luau,r=require("@lune/fs"),require("@lune/luau"),require("@lune/roblox")
local C=luau.load(fs.readFile("src/ReplicatedStorage/Steel/Config.luau"),{environment=r})()
local env={game={ReplicatedStorage={Steel={Config="Config"}}},require=function(k) assert(k=="Config") return C end}
local E=luau.load(fs.readFile("src/ServerScriptService/Economy.luau"),{environment=env})()
math.randomseed(290)
local rng={NextInteger=function(_,lo,hi) return math.random(lo,hi) end}
local function odds(tableOfOdds,total)
	local count=0
	for _,v in tableOfOdds do
		assert(v>=0 and v%1==0)
		count+=v
	end
	assert(count==(total or 1000))
end
odds(C.Recipe.odds)
for i,tool in C.Tools do
	odds(tool.odds,C.Mining.weights)
	if i>1 then
		local prev=C.Tools[i-1]
		assert(tool.time==prev.time and tool.price>prev.price)
		if i>5 then
			-- Extratores da expansão: uma volta, arco pouco maior, mais unidades e exigência de nível.
			assert(tool.rounds==1 and tool.window>prev.window and tool.window<=.42 and tool.qty>(prev.qty or 0) and tool.level>(prev.level or 1))
			assert(tool.odds[1]<prev.odds[1] and tool.odds[5]>prev.odds[5])
		elseif i<=3 then
			assert(tool.rounds==prev.rounds and tool.window>prev.window)
		else
			assert(tool.rounds==prev.rounds-1 and tool.window==prev.window)
		end
	end
end
for i,item in C.Storages do
	assert(i==1 or item.cap>C.Storages[i-1].cap and item.price>C.Storages[i-1].price)
end
for i,v in C.Tools[1].odds do assert(C.Tools[2].odds[i]==v) end
local function mine(d,vein,rng)
	local tier,n=E.digRoll(d,vein,rng,true)
	if not tier then return end
	assert(E.collect(d,tier,n))
	return tier,n
end
local d=E.load({credits=0/0,shovel=math.huge,parts={Head=5},scrap={-1,"A",0/0}})
assert(d.shovel==1 and d.credits==45 and d.parts.Head==1 and C.count(d)==0)
for _,value in {0/0,math.huge,-5,1.1,false,{},"credits"} do
	assert(not E.act(d,"Sell",value,nil,rng))
	assert(not E.act(d,"Craft",1,value,rng))
	assert(not E.act(d,"Customize","paint",value,rng))
	assert(not E.act(d,"Equip",value,1,rng))
	assert(not E.act(d,"Upgrade",value,nil,rng))
end
assert(d.shovel==1 and d.credits==45 and d.paint==1 and C.count(d)==0)
-- Perfis sem armazenamento conservam a capacidade que a pá dava.
for tier,cap in {32,48,72,105,160,160} do
	assert(C.capacity(E.load({shovel=tier}))==cap and C.capacity(E.load(E.load({shovel=tier})))==cap)
end
for tier=1,#C.Tools do
	d=E.load({shovel=tier,storage=math.min(tier,#C.Storages),scrap={9,0,0,0,0}})
	for _=1,200 do
		local grade,qty=mine(d,true,rng)
		if not grade then break end
		assert(grade>=1 and qty>0 and C.load(d)<=C.capacity(d))
	end
	assert(C.load(d)==C.capacity(d) and not mine(d,false,rng))
	assert(C.count(d)==9) -- a escavação nunca mexe no estoque
end
-- Forjar todas as peças, conferir o custo exato e bloquear duplicatas de projeto.
d=E.load()
for slot,info in C.Slots do
	for tier=2,5 do
		local plan=C.Plans[tier]
		d.scrap[1],d.credits=plan.cost*2,plan.price*2
		assert(E.act(d,"Craft",slot,tier,rng))
		assert(not E.act(d,"Craft",slot,tier,rng))
		assert(C.count(d)==plan.cost and d.credits==plan.price)
		assert(E.act(d,"Equip",slot,tier,rng) and d.parts[info.key]==tier)
	end
end
local stats=C.stats(d)
assert(stats.hp==208 and stats.damage==24 and stats.defense==29 and stats.speed==18 and stats.energy==164)
-- Ligas nobres garantem raridade mínima e a refinaria nunca cobra uma repetição.
d.scrap={0,0,0,0,5}
d.scrap[5]=C.Recipe.cost
d.credits=C.Recipe.price
local ok,_,grade=E.act(d,"Craft",2,0,rng)
assert(not ok and grade==nil and d.credits==C.Recipe.price and C.count(d)==C.Recipe.cost and d.bag.Torso[5]==1)
-- Refinaria: sem escolha consome a mais barata; com a raridade escolhida, ela vai primeiro.
d=E.load()
local need,fee=C.Recipe.cost,C.Recipe.price
d.scrap,d.credits={2*need,0,need,0,0},2*fee
assert(E.act(d,"Craft",2,0,rng))
assert(d.scrap[1]==need and d.scrap[3]==need)
local refined=d.bag.Torso
assert(E.act(d,"Craft",2,0,rng,3))
assert(d.scrap[1]==need and d.scrap[3]==0)
local best=0
for t=1,5 do if refined[t]>0 then best=t end end
assert(best>=3) -- só ligas de cobalto garantem ao menos Raro
d.scrap,d.credits={need-1,0,1,0,0},fee
assert(E.act(d,"Craft",3,0,rng,3) and C.count(d)==0) -- completa com a mais barata
d.scrap,d.credits={need,0,0,0,0},fee
for _,bad in {0,6,1.5,"3",0/0,true} do assert(not E.act(d,"Craft",3,0,rng,bad)) end
assert(C.count(d)==need and d.credits==fee)
-- Primeira vitória: bônus único por rival, gravado no perfil. Perfil antigo migra.
d=E.load({version=1,credits=0,scrap={0,0,0,0,0}})
assert(#d.firsts==#C.Foes and not d.firsts[4])
E.reward(d,true,4,false)
local once=d.credits
assert(d.firsts[4] and once==C.Rewards.npc[4][1]+C.Rewards.first[4][1])
E.reward(d,true,4,false)
assert(d.credits==once+C.Rewards.npc[4][1])
E.reward(d,true,2,true) -- X1 não conta como rival da arena
assert(not d.firsts[2] and E.load(d).firsts[4])
E.reward(d,false,3,false)
assert(not d.firsts[3])
-- Valor esperado de uma coleta de cada pá × valor de uma vitória no rival da etapa.
local function digValue(tool)
	local total,cum=0,0
	local m=C.Mining
	for t,w in tool.odds do
		local p=w/m.weights
		local best=(cum+p)^m.veinRolls-cum^m.veinRolls
		total+=((1-C.VeinChance)*p*(4.5+m.hitBonus)+C.VeinChance*best*(6.5+m.hitBonus))*C.Rarities[t].value
		cum+=p
	end
	return total
end
local stage={2,3,4,5} -- Caldeira ~ Pá de Aço, Quina ~ Reforçada, Lastro ~ Hidráulica, Eclipse ~ Plasma
for level=1,4 do
	local reward=C.Rewards.npc[level]
	local fight=reward[1]+reward[3]*C.Rarities[3].value
	local dig=digValue(C.Tools[stage[level]])
	assert(fight>=2.5*dig,"luta deveria valer bem mais que uma coleta")
	print(string.format("%s: vitória %d CR em valor (+%d na 1ª) × coleta com %s %.1f CR",
		C.Foes[level].name,fight,C.Rewards.first[level][1]+C.Rewards.first[level][2]*C.Rarities[4].value,
		C.Tools[stage[level]].name,dig))
end
print(string.format("X1: vitória %d CR em valor",C.Rewards.pvp[1]+C.Rewards.pvp[3]*C.Rarities[3].value))
local total={0,0,0,0,0}
local trials=1000
for _=1,trials do
	d=E.load()
	for i=2,5 do
		local price=C.Tools[i].price
		while d.credits<price do
			assert(not E.act(d,"Upgrade",i,nil,rng))
			local tier=mine(d,math.random()<C.VeinChance,rng)
			assert(E.act(d,"SellBag",nil,nil,rng))
			total[i]+=1
		end
		local balance=d.credits
		assert(E.act(d,"Upgrade",i,nil,rng) and d.credits==balance-price and d.shovel==i)
	end
	d.credits=1e6
	assert(not d.pass and not E.act(d,"Upgrade",6,nil,rng)) -- falta nível e material
end
print("PASS | Economia, 1.000 trajetórias livres com venda total")
for i=2,5 do
	print(string.format("Coletas médias desde a compra anterior até %s = %.1f",C.Tools[i].name,total[i]/trials))
end
