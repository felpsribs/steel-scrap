-- Exercita os módulos reais da expansão: migração, níveis, missões, regiões, bots, coleção e demonstração.
local fs,luau,r=require("@lune/fs"),require("@lune/luau"),require("@lune/roblox")
local mods,env={},nil
env=table.clone(r)
env.require=function(k) return assert(mods[k],k) end
env.script={Parent={Config="Config",Economy="Economy",Jornada="Jornada",Bots="Bots"}}
local studio=false
env.game={ReplicatedStorage={Steel={Config="Config",Expansao="Expansao"}},PrivateServerId="",PrivateServerOwnerId=0,
	GetService=function(_,n) assert(n=="RunService") return {IsStudio=function() return studio end} end}
local function load(name,folder)
	mods[name]=luau.load(fs.readFile("src/"..folder.."/"..name..".luau"),{environment=env,debugName=name})()
	return mods[name]
end
local shared,server="ReplicatedStorage/Steel","ServerScriptService"
local C,X=load("Config",shared),load("Expansao",shared)
local E,J,B,D=load("Economy",server),load("Jornada",server),load("Bots",server),load("Demo",server)
local serde=require("@lune/serde")
math.randomseed(77)
local rng={NextInteger=function(_,a,b) return math.random(a,b) end,NextNumber=function(_,a,b) return (a or 0)+math.random()*((b or 1)-(a or 0)) end}
-- O DataStore grava JSON: tabelas numéricas com buracos se perdem. Todo perfil passa por aqui.
local function store(d) return E.load(serde.decode("json",serde.encode("json",E.load(d)))) end
local function same(a,b,path)
	assert(type(a)==type(b),path)
	if type(a)~="table" then assert(a==b,path..": "..tostring(a).." / "..tostring(b)) return end
	for k,v in a do same(v,b[k],path.."."..tostring(k)) end
	for k in b do assert(a[k]~=nil,path.." extra "..tostring(k)) end
end
local function new(raw) local d=E.load(raw) J.refresh(d) return d end

-- Catálogos
assert(#C.Foes==31 and #C.Circuit==5 and C.Circuit[5].last==#C.Foes and #C.Tools==10 and #C.Storages==8)
for i,l in C.Circuit do
	assert(l.last-l.first+1==({5,5,6,7,8})[i] and X.Regions[l.region].league==i)
	for f=l.first,l.last do assert(C.Rewards.npc[f] and C.Rewards.first[f] and C.Story[f] and C.circuit(f)==i) end
end
local models,classes,rarities=0,{},{}
for _,id in X.PetOrder do
	local pet=X.Pets[id]
	models+=1
	classes[pet.class],rarities[pet.rarity]=true,true
	local cost,names=0,{}
	for i=1,10 do
		local node=assert(X.node(id,i))
		assert(X.Stats[node.stat] and node.value>0 and not names[node.name],id..i)
		names[node.name]=true
		cost+=node.cost
	end
	assert(cost<=X.PetMax,id) -- no nível máximo a árvore inteira cabe
end
local function size(t) local n=0 for _ in t do n+=1 end return n end
assert(models==12 and size(X.Pets)==12 and size(classes)==6 and size(rarities)==4)
assert(not X.node("Pazinha",0) and not X.node("Pazinha",11) and not X.node("Pazinha",1.5) and not X.node("X",1))
print("PASS | Catálogo: 5 ligas, 31 rivais, 10 ferramentas, 8 armazenamentos, 12 bots com 10 habilidades")

-- Migração
local legacy={version=1,credits=5432,shovel=4,trophies=310,elo=1289,dug=true,savedName="Trovoada",robot="Shogun",
	scrap={40,20,9,2,1},firsts={true,true,false,false},campaignWins=7,parts={LeftArm=4},bag={LeftArm={1,0,0,1,0}},
	forged={LeftArm={Broca=true}},models={LeftArm="Broca"},garage={Onix={number=33,parts={},bag={}}}}
local d=store(legacy)
assert(d.credits==5432 and d.shovel==4 and d.trophies==310 and d.elo==1289 and d.savedName=="Trovoada")
assert(C.count(d)==72 and C.load(d)==0 and C.capacity(d)==105 and d.storage==4)
assert(d.models.LeftArm=="Broca" and d.parts.LeftArm==4 and d.garage.Onix.number==33 and d.garage.Rebite)
assert(d.firsts[2] and not d.firsts[3] and C.unlocked(d)==3 and d.xp==0 and d.gen==1 and next(d.pets)==nil)
assert(d.counts.dig==1 and d.regions.Yard and not d.regions.Fabrica)
same(d,store(d),"perfil")
print("PASS | Perfil v1 migra sem perder inventário, robôs, nome, troféus ou Elo, e recarregar não altera nada")
-- Dados corrompidos nunca viram vantagem.
local junk=store({xp=1/0,gen=99,storage=-4,carga={-5,"x"},materials={1e99},mastery={Termico=0/0,Falso=9},regions={Militar=1,Lua=true},
	counts={dig=-3,falso=9},claims={m1=2,zzz=1},petOn={"1","1","9",5},petSeq=-1,
	pets={["1"]={m="Pazinha",xp=0,nodes={["3"]=true,["10"]=true,["1"]=true}},["2"]={m="Falso"},["-1"]={m="Farol"},["1.5"]={m="Farol"},[3]={m="Farol"}}})
assert(junk.xp==0 and junk.gen==5 and junk.storage==1 and C.load(junk)==0 and not junk.regions.Militar and not junk.regions.Lua)
assert(junk.mastery.Termico==0 and not junk.mastery.Falso and junk.counts.dig==0 and not junk.counts.falso and not junk.claims.zzz)
assert(size(junk.pets)==1 and #junk.petOn==1 and junk.petSeq==1 and size(junk.pets["1"].nodes)==1 and X.has(junk.pets["1"],1))
print("PASS | Campos inválidos descartados; habilidades sem ponto ou requisito não carregam")

-- Mochila, venda e depósito
d=new()
local tier,n=E.digRoll(d,false,rng,true)
assert(n>=C.Mining.first and E.collect(d,tier,n) and C.load(d)==n and C.count(d)==0)
assert(not E.collect(d,1,C.capacity(d)) and not E.collect(d,1,0) and not E.collect(d,6,1))
local value=C.sale(d,tier,n)
local ok,_,_,sold=E.act(d,"SellBag")
assert(ok and sold==n and d.credits==45+value and C.load(d)==0 and not E.act(d,"SellBag"))
d.carga={3,2,1,0,0}
assert(E.act(d,"Deposit") and C.count(d)==6 and C.load(d)==0 and not E.act(d,"Deposit"))
d.credits=1e9
assert(not E.act(d,"Sell",1) and d.scrap[1]==3)
-- Armazenamento e ferramenta são compras separadas, em ordem, com nível e material.
d=new({credits=1e6})
assert(not E.act(d,"UpgradeStorage",3) and E.act(d,"UpgradeStorage",2) and d.shovel==1 and C.capacity(d)==48)
for i=3,5 do assert(E.act(d,"UpgradeStorage",i)) end
assert(not E.act(d,"UpgradeStorage",6) and d.storage==5)
d.xp,d.materials[1]=X.TotalXP[30],10 J.refresh(d)
assert(E.act(d,"UpgradeStorage",6) and d.materials[1]==0 and d.storage==6)
for i=2,5 do assert(E.act(d,"Upgrade",i)) end
assert(not E.act(d,"Upgrade",6))
d.materials[1]=6
assert(E.act(d,"Upgrade",6) and d.materials[1]==0 and store(d).shovel==6)
print("PASS | Mochila, venda, depósito e melhorias independentes com requisitos")

-- XP e níveis
assert(X.level(0)==1 and X.level(X.TotalXP[200])==200 and X.level(1e9)==200)
for l=1,199 do assert(X.level(X.TotalXP[l+1]-1)==l and X.level(X.TotalXP[l+1])==l+1) end
d=new()
local credits=d.credits
local _,text=J.xp(d,X.TotalXP[11])
assert(d.level==11 and text:find("NÍVEL 11") and d.capsules==1 and d.scrap[3]==4)
local paid=0
for i=2,11 do paid+=X.levelReward(i).credits end
assert(d.credits==credits+paid)
d=store(d) J.refresh(d)
local _,again=J.xp(d,0)
assert(not again and d.credits==credits+paid)
print("PASS | Níveis 1–200, prêmio de nível pago uma vez mesmo após recarregar")

-- Regiões: nível e campeão, no servidor
d=new()
for _,id in {"Fabrica","Mercado","Militar","Metropole","Lua",5} do assert(not J.enter(d,id)) end
d.xp=X.TotalXP[26] J.refresh(d)
assert(not J.enter(d,"Fabrica"))
d.firsts[5]=true
assert(X.canFight(d,6)==false or X.canEnter(d,"Fabrica"))
assert(J.enter(d,"Fabrica") and d.regions.Fabrica and not J.enter(d,"Mercado"))
assert(X.canFight(d,6) and not X.canFight(d,7) and not X.canFight(d,0) and not X.canFight(d,1.5) and not X.canFight(d,"1"))
assert(store(d).regions.Fabrica)
local low=new() low.firsts[5]=true
assert(C.unlocked(low)==6 and not X.canFight(low,6)) -- rival da liga seguinte exige a região
print("PASS | Regiões e ligas abrem por nível e campeão")

-- Missões
d=new()
assert(X.current(d).id=="m1" and not J.claim(d,"m1") and not J.claim(d,"m2") and not J.claim(d,"nada") and not J.claim(d,{}))
J.count(d,"dig")
credits=d.credits
assert(J.claim(d,"m1") and d.credits>=credits+20 and not J.claim(d,"m1") and X.current(d).id=="m2")
J.count(d,"sell") assert(J.claim(d,"m2"))
d.storage=2 assert(J.claim(d,"m3"))
J.count(d,"craft") assert(J.claim(d,"m4"))
d.firsts[1]=true assert(J.claim(d,"m5"))
assert(size(d.pets)==1 and d.pets["1"].m=="Pazinha")
assert(not J.claim(d,"dFabrica"))
J.count(d,"hit",31)
assert(J.claim(d,"s1") and J.claim(d,"s1") and not J.claim(d,"s1")) -- repetível: 30 acertos valem dois resgates
d=store(d) J.refresh(d)
assert(not J.claim(d,"s1") and not J.claim(d,"m5") and X.current(d).id=="m6")
print("PASS | Tutorial em sequência, resgate único, repetíveis sem prêmio dobrado e bot entregue")

-- Bots
assert(B.act(d,"PetEquip","1") and #d.petOn==1 and math.abs(d.bonus.amount-X.petBonus(d.pets["1"]).amount)<1e-9)
assert(not B.act(d,"PetNode","1",2) and not B.act(d,"PetNode","1",10) and not B.act(d,"PetNode","1",0/0) and not B.act(d,"PetNode","7",1))
local before=d.bonus.amount
assert(B.act(d,"PetNode","1",1) and d.bonus.amount>before and not B.act(d,"PetNode","1",1) and not B.act(d,"PetNode","1",2))
d.pets["1"].xp=1e6
for _,i in {2,3} do assert(B.act(d,"PetNode","1",i)) end
assert(B.act(d,"PetNode","1",10) and d.bonus.double>0)
same(d.pets,store(d).pets,"bots")
d.credits=X.PetReset.price
assert(B.act(d,"PetReset","1") and d.credits==0 and size(d.pets["1"].nodes)==0 and not B.act(d,"PetReset","1"))
assert(not B.act(d,"PetRecycle","1") and B.act(d,"PetEquip","1") and B.act(d,"PetRecycle","1") and size(d.pets)==0)
assert(not B.act(d,"PetCapsule",nil,nil,rng) or true)
-- Garantia da cápsula e preço exato
d=new({credits=X.Capsule.price*40})
local dry=0
for i=1,X.MaxPets do
	local c=d.credits
	local free=d.capsules
	local good,_,rarity=B.act(d,"PetCapsule",nil,nil,rng)
	assert(good and (free>0 or c-d.credits==X.Capsule.price))
	dry=rarity>=X.Capsule.floor and 0 or dry+1
	assert(dry<X.Capsule.pity)
end
credits=d.credits
assert(not B.act(d,"PetCapsule",nil,nil,rng) and d.credits==credits) -- coleção cheia não cobra
for i=1,4 do B.act(d,"PetEquip",tostring(i)) end
assert(#d.petOn==3)
-- Fabricação garantida, custo exato
d=new({credits=160,scrap={12,4,0,0,0}})
assert(not B.act(d,"PetCraft","Farol") and not B.act(d,"PetCraft","Falso") and B.act(d,"PetCraft","Pazinha"))
assert(d.credits==0 and C.count(d)==0 and size(d.pets)==1 and not B.act(d,"PetCraft","Pazinha"))
-- Efeitos reais na coleta e limites
local function average(profile)
	local sum=0
	for _=1,4000 do profile.carga={0,0,0,0,0} local _,q=E.digRoll(profile,false,rng,true) sum+=q end
	return sum/4000
end
local plain,boosted=new({dug=true,storage=5}),new({dug=true,storage=5})
for _,m in {"Titanico","Escavador","Mula"} do
	local id=B.grant(boosted,m)
	boosted.pets[id].xp=1e6
	for i=1,10 do if X.canLearn(boosted.pets[id],i) then boosted.pets[id].nodes[tostring(i)]=true end end
	assert(B.act(boosted,"PetEquip",id))
end
for k,v in boosted.bonus do assert(v<=X.Stats[k].cap+1e-9,k) end
assert(average(boosted)>1.6*average(plain) and C.capacity(boosted)>1.4*C.capacity(plain))
-- Nenhum bônus de bot chega ao combate.
same(C.fighter(plain),C.fighter(boosted),"lutador")
print("PASS | Bots: posse, árvore, requisitos, reset, reciclagem, garantia, limites e nenhum efeito no combate")

-- Coleção de robôs: limite, peças separadas e nome por robô
d=new({credits=1e6,savedName="Primeiro"})
d.robotName="Primeiro"
local bought=0
for _,id in C.RobotOrder do if id~="Rebite" and E.act(d,"BuyRobot",id) then bought+=1 end end
assert(bought==C.MaxRobots-1 and size(d.garage)==C.MaxRobots-1)
assert(d.savedName==nil and d.garage.Rebite.savedName=="Primeiro")
d.scrap,d.materials={99,99,99,0,0},{99,99,99,99}
assert(E.act(d,"ForgeModel",1,"Predador") and E.act(d,"MountModel",1,"Predador") and E.act(d,"ForgeModel",7,"Termico") and E.act(d,"MountModel",7,"Termico"))
local active=d.robot
assert(E.act(d,"EquipRobot","Rebite") and d.robotName=="Primeiro" and C.model(d,"Head")=="Base" and not C.owns(d,"Core","Termico"))
assert(not E.act(d,"MountModel",7,"Termico") and d.garage[active].models.Core=="Termico")
d=store(d)
assert(d.savedName=="Primeiro" and d.garage[active].models.Head=="Predador" and size(d.garage)==4)
local many={credits=0,garage={}} for _,id in C.RobotOrder do many.garage[id]={} end
assert(size(store(many).garage)==6) -- quem já tinha todos os robôs conserva todos
print("PASS | Garagem com cinco robôs, builds separadas, nomes próprios e coleções antigas preservadas")

-- Maestria
d=new()
assert(not J.master(d,{core="Termico",hits=0},true) and d.mastery.Termico==0 and not J.master(d,{core="Falso",hits=9},true))
for _=1,4 do J.master(d,{core="Termico",hits=500},true) end
assert(d.mastery.Termico==4*(40*C.Mastery.hit+C.Mastery.win) and C.mastery(d,"Termico")>1 and store(d).mastery.Termico==d.mastery.Termico)

-- Ascensão
d=new({credits=9000,shovel=5,storage=5,scrap={9,9,9,9,9},elo=1400,trophies=88})
assert(not J.ascend(d,true))
d.xp=X.TotalXP[100] J.refresh(d) d.firsts[C.Circuit[2].last]=true
B.grant(d,"Coruja") E.act(d,"BuyRobot","Onix")
assert(not J.ascend(d) and not J.ascend(d,1) and J.ascend(d,true))
assert(d.gen==2 and d.level==1 and d.shovel==1 and d.storage==1 and C.count(d)==0 and d.credits==45)
assert(size(d.pets)==1 and d.garage.Rebite and d.elo==1400 and d.trophies==88 and C.champion(d,2) and d.bonus.xp>=X.Ascension.xp)
assert(not X.canEnter(d,"Fabrica"))
print("PASS | Maestria só por uso e ascensão que preserva a coleção")

-- Demonstração
local p={UserId=77}
assert(not D.allowed(p))
X.Demo.enabled,X.Demo.users=true,{77}
assert(not D.allowed(p)) -- servidor público nunca libera
env.game.PrivateServerId,env.game.PrivateServerOwnerId="sala",9
assert(D.allowed(p) and not D.allowed({UserId=78}))
X.Demo.enabled=false assert(not D.allowed(p))
studio=true assert(D.allowed(p))
local real=new({credits=77})
assert(not D.act(real,"Resources") and real.credits==77)
local demo=D.fresh()
assert(demo.demo and not demo.online and not D.act(demo,"Falso") and not D.act(demo,nil))
for _,id in {"Resources","XP","XP","Pets","Robots","Tools","Champion"} do assert(D.act(demo,id),id) end
assert(demo.level==51 and size(demo.pets)==12 and demo.garage.Bastiao.models.Core=="Termico" and demo.shovel==#C.Tools)
assert(C.unlocked(demo)==5 and X.canFight(demo,5))
demo.firsts[5]=true
assert(D.act(demo,"Champion") and X.canFight(demo,10) and D.act(demo,"Regions") and X.canFight(demo,31) and X.canEnter(demo,"Metropole"))
assert(E.act(demo,"EquipRobot","Bastiao") and C.fighter(demo).core.id=="Termico")
print("PASS | Demonstração isolada, recusada em servidor público e incapaz de alterar o perfil real")
