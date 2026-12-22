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
		assert(tool.time==prev.time and tool.price>prev.price and tool.cap>prev.cap)
		if i<=3 then
			assert(tool.rounds==prev.rounds and tool.window>prev.window)
		else
			assert(tool.rounds==prev.rounds-1 and tool.window==prev.window)
		end
	end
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
for tier=1,5 do
	d=E.load({shovel=tier})
	for _=1,100 do
		local grade,qty=mine(d,true,rng)
		if not grade then break end
		assert(grade>=1 and qty>0 and C.count(d)<=C.Tools[tier].cap)
	end
	assert(C.count(d)==C.Tools[tier].cap and not mine(d,false,rng))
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
d.credits=12
local ok,_,grade=E.act(d,"Craft",2,0,rng)
assert(not ok and grade==nil and d.credits==12 and C.count(d)==5 and d.bag.Torso[5]==1)
-- Refinaria: sem escolha consome a mais barata; com a raridade escolhida, ela vai primeiro.
d=E.load()
d.scrap,d.credits={10,0,9,0,0},48
assert(E.act(d,"Craft",2,0,rng))
assert(d.scrap[1]==5 and d.scrap[3]==9)
local refined=d.bag.Torso
assert(E.act(d,"Craft",2,0,rng,3))
assert(d.scrap[1]==5 and d.scrap[3]==0)
local best=0
for t=1,5 do if refined[t]>0 then best=t end end
assert(best>=3) -- cinco ligas de cobalto garantem ao menos Raro
d.scrap,d.credits={4,0,1,0,0},12
assert(E.act(d,"Craft",3,0,rng,3) and C.count(d)==0) -- completa com a mais barata
d.scrap,d.credits={5,0,0,0,0},12
for _,bad in {0,6,1.5,"3",0/0,true} do assert(not E.act(d,"Craft",3,0,rng,bad)) end
assert(C.count(d)==5 and d.credits==12)
-- Percorrer todas as ordens de sorteio com sucata comum. O caminho
-- garantido mais caro precisa custar ao menos o projeto lendário.
do
	local paths,maxCredits,maxScrap=0,0,0
	local function visit(state,draws,credits,units)
		if draws==4 then
			paths+=1
			assert(state.bag.Head[5]==1)
			return
		end
		local plan=C.refinePlan(state,"Head")
		local cost=credits+plan.price
		local used=units+plan.cost
		state.credits,state.scrap[1]=plan.price,plan.cost
		local _,weights=C.refine(state,"Head")
		local at=1
		for tier,weight in weights do
			if weight>0 then
				local copy=E.load(state)
				local ok,_,obtained=E.act(copy,"Craft",1,0,{NextInteger=function()return at end})
				assert(ok and obtained==tier and C.count(copy)==0 and copy.credits==0)
				if tier==5 then
					maxCredits,maxScrap=math.max(maxCredits,cost),math.max(maxScrap,used)
					if draws==3 then assert(plan==C.Plans[5]) end
				end
				visit(copy,draws+1,cost,used)
				at+=weight
			end
		end
	end
	visit(E.load(),0,0,0)
	assert(paths==24 and maxCredits>C.Plans[5].price and maxScrap>C.Plans[5].cost)
	print("PASS | Refinaria",paths,"ordens, teto até lendária",maxCredits,"CR e",maxScrap,"sucatas")
end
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
for level,reward in C.Rewards.npc do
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
	for i=2,#C.Tools do
		local price=C.Tools[i].price
		while d.credits<price do
			assert(not E.act(d,"Upgrade",i,nil,rng))
			local tier=mine(d,math.random()<C.VeinChance,rng)
			assert(E.act(d,"Sell",tier,nil,rng))
			total[i]+=1
		end
		local balance=d.credits
		assert(E.act(d,"Upgrade",i,nil,rng) and d.credits==balance-price and d.shovel==i)
	end
	assert(not d.pass and not E.act(d,"Upgrade",6,nil,rng))
end
print("PASS | Economia, 1.000 trajetórias livres com venda total")
for i=2,#C.Tools do
	print(string.format("Coletas médias desde a compra anterior até %s = %.1f",C.Tools[i].name,total[i]/trials))
end
