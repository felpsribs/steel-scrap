-- Exercita a implementação real de Profiles contra um DataStore em memória.
-- Não usa os serviços online, IDs reais ou credenciais do Roblox.
local fs,luau,r=require("@lune/fs"),require("@lune/luau"),require("@lune/roblox")
local function loadModule(path,env)
	return luau.load(fs.readFile("src/"..path..".luau"),{environment=env,debugName=path})()
end
local C=loadModule("ReplicatedStorage/Steel/Config",r)
local players={}
local env={
	game={ReplicatedStorage={Steel={Config="Config"}}},
	script={Parent={Economy="Economy"}},
}
local E
env.require=function(name)
	if name=="Config" then return C end
	assert(name=="Economy")
	return E
end
E=loadModule("ServerScriptService/Economy",env)
local function user(id)
	return {Parent=players,UserId=id,Kick=function(self) self.kicked=true end}
end
local uid=0
local function session(gameId,studio,enable)
	local ctx={time=10000,bank={},reads=0,warnings=0,fail=0}
	function ctx:UpdateAsync(key,callback)
		self.reads+=1
		if self.pause then self.pause=nil coroutine.yield() end
		if self.fail>0 then self.fail-=1 error("Teste de indisponibilidade") end
		local nextValue=callback(self.bank[key])
		if nextValue~=nil then self.bank[key]=nextValue end
		if self.lost then self.lost=nil error("Resposta perdida após gravar") end
		return nextValue
	end
	local services={
		Players=players,
		HttpService={GenerateGUID=function() uid+=1 return "id-"..uid end},
		RunService={IsStudio=function() return studio end},
		DataStoreService={GetDataStore=function(_,name)
			if ctx.apiDenied then error("API desabilitada") end
			ctx.name=name
			return ctx
		end},
	}
	local overrides=table.clone(env)
	overrides.game=table.clone(env.game)
	overrides.game.GameId=gameId
	overrides.game.GetService=function(_,name) return assert(services[name]) end
	overrides.warn=function() ctx.warnings+=1 end
	local function clock() return ctx.time end
	overrides.os={time=clock,clock=clock}
	overrides.task={wait=function(seconds)
		ctx.time+=seconds
		ctx.waits=(ctx.waits or 0)+1
		if ctx.onWait then ctx.onWait() end
		if ctx.wake then
			local thread=ctx.wake
			ctx.wake=nil
			assert(coroutine.resume(thread))
		end
	end}
	C.StudioSave=enable
	ctx.P=loadModule("ServerScriptService/Profiles",overrides)
	return ctx
end

-- Isolamento entre a edição offline, a cópia publicada de teste e a produção.
for _,s in {session(0,true,true),session(123,true,false),session(0,false,false)} do
	local p=user(11)
	local data=s.P.open(p)
	assert(not data.online and data.credits==45)
	s.P.save(p,data,true)
	assert(s.reads==0)
end
local test=session(123,true,true)
assert(not test.P.open(user(-1)).online and test.reads==0)
assert(test.P.open(user(12)).online and test.name=="SteelScrap_Teste_1")

local db=session(123,false,false)
local P=db.P
local p=user(13)
db.fail=2
local d=P.open(p)
assert(d.online and db.reads==3 and db.warnings==2 and db.name=="SteelScrap_Perfil_1")
local blocked=user(13)
local before=db.time
assert(not P.open(blocked) and blocked.kicked)
-- A reserva ativa foi tentada de novo por cerca de 12 s antes da expulsão.
assert(db.time-before>=10 and db.time-before<=15)

-- Troca de servidor: a sessão antiga libera a reserva durante a espera.
db.bank.p30={data=E.load({credits=300}),lock="servidor-antigo",expires=db.time+180}
local waits=0
db.onWait=function()
	waits+=1
	if waits==2 then db.bank.p30={data=db.bank.p30.data,closedBy="servidor-antigo"} end
end
local mover=user(30)
local moved=P.open(mover)
db.onWait=nil
assert(moved and moved.online and moved.credits==300 and not mover.kicked and waits==2)
assert(db.bank.p30.lock and db.bank.p30.lock~="servidor-antigo")
assert(P.save(mover,moved,true))
-- Quem desiste durante a espera não é expulso nem toma a reserva.
db.bank.p31={data=E.load(),lock="outro",expires=db.time+180}
local gone=user(31)
db.onWait=function() gone.Parent=nil end
assert(not P.open(gone) and not gone.kicked and db.bank.p31.lock=="outro")
db.onWait=nil
-- Reserva vencida (180 s) é tomada sem espera.
db.bank.p31.expires=db.time-1
local back=user(31)
local w0=db.waits or 0
assert(P.open(back) and (db.waits or 0)==w0)
assert(P.save(back,E.load(),true))

-- Perfil gravado pela v3, sem os campos novos, carrega e ganha o bônus uma única vez.
db.bank.p32={data={version=1,credits=500,trophies=40,shovel=2,dug=true,scrap={4,0,2,0,0},
	bag={LeftArm={1,1,0,0,0}},parts={LeftArm=2}},closedBy="v3"}
local veteran=user(32)
local old=P.open(veteran)
assert(old and old.credits==500 and old.parts.LeftArm==2 and #old.firsts==#C.Foes)
for i=1,#C.Foes do assert(old.firsts[i]==false) end
local msg=E.reward(old,true,1,false)
assert(old.firsts[1] and msg:find("1ª vitória") and old.credits==500+C.Rewards.npc[1][1]+C.Rewards.first[1][1])
assert(old.scrap[4]==C.Rewards.first[1][2])
assert(P.save(veteran,old,true) and db.bank.p32.data.firsts[1]==true)
veteran=user(32)
old=P.open(veteran)
assert(old.firsts[1] and not old.firsts[2])
local credits=old.credits
assert(not E.reward(old,true,1,false):find("1ª vitória") and old.credits==credits+C.Rewards.npc[1][1])
old.scrap={14,4,2,0,0}
assert(E.act(old,"ForgeModel",3,"Marreta"))
assert(E.act(old,"MountModel",3,"Marreta"))
local saldo=old.credits
assert(P.save(veteran,old,true))
veteran=user(32)
local again=P.open(veteran)
assert(again.version==1 and again.credits==saldo and again.parts.LeftArm==2)
assert(again.models.LeftArm=="Marreta" and again.models.RightArm=="Base")
assert(again.forged.LeftArm.Marreta and again.firsts[1] and C.unlocked(again)==2)
assert(P.save(veteran,again,true))
print("PASS | Perfil v1 reaberto com modelo, qualidade, recursos e campanha")
d.credits,d.scrap[1],d.dug,d.shovel,d.trophies=1000,32,true,3,215
assert(E.act(d,"Craft",3,5) and E.act(d,"Equip",3,5))
assert(E.act(d,"Customize","paint",4) and E.act(d,"Customize","number",46))
d.pass,d.canBuyPass=true,true
db.time+=65
assert(P.save(p,d,false) and db.bank.p13.expires==db.time+C.Saving.lease)
assert(not db.bank.p13.data.pass and not db.bank.p13.data.online and not db.bank.p13.data.canBuyPass)

-- Uma gravação lenta agrega todas as solicitações feitas enquanto estava pendente.
do
	local pilot=user(88)
	local state=P.open(pilot)
	db.pause=true
	local writes=db.reads
	local thread=coroutine.create(function() assert(P.save(pilot,state,false)) end)
	assert(coroutine.resume(thread) and coroutine.status(thread)=="suspended")
	for i=1,2 do
		E.reward(state,true,i,false)
		assert(not P.save(pilot,state,false))
	end
	assert(coroutine.resume(thread) and coroutine.status(thread)=="dead")
	assert(db.reads==writes+2 and db.bank.p88.data.credits==520 and db.bank.p88.data.firsts[2])
	assert(P.save(pilot,state,true))
	print("PASS | Duas vitórias durante autosave, uma atualização adicional antes de sair")
end
-- A saída chega durante um autosave. O fechamento deve vencer com a última foto do perfil.
db.pause=true
local write=coroutine.create(function() assert(P.save(p,d,false)) end)
assert(coroutine.resume(write) and coroutine.status(write)=="suspended")
d.credits=712
P.save(p,d,true)
d.credits=0
assert(coroutine.resume(write) and not db.bank.p13.lock)
p=user(13)
d=P.open(p)
assert(d.credits==712 and d.paint==4 and d.number==45 and d.trophies==215 and d.dug)
assert(d.parts.LeftArm==5 and d.shovel==3 and d.bag.LeftArm[5]==1 and C.count(d)==0)
-- O servidor antigo perde a reserva e não consegue desfazer os ganhos do novo.
db.time+=C.Saving.lease+1
local newer=user(13)
local n=P.open(newer)
n.credits=777
assert(P.save(newer,n,false))
assert(not P.save(p,d,false) and p.kicked)
assert(not P.save(p,d,true) and db.bank.p13.data.credits==777)
db.lost=true
assert(P.save(newer,n,true) and not db.bank.p13.lock and db.bank.p13.data.credits==777)

for _,raw in {{data={version=2}},{data="quebrado"},false} do
	db.bank.p14=raw
	local invalid=user(14)
	assert(not P.open(invalid) and invalid.kicked and db.bank.p14==raw)
end
local denied=user(15)
local broken=session(123,true,true)
broken.apiDenied=true
assert(not broken.P.open(denied) and denied.kicked and broken.warnings==3)
db.fail=3
local unready=user(16)
assert(not P.open(unready) and unready.kicked and not db.bank.p16)
local active=user(17)
local saved=P.open(active)
db.fail=3
saved.credits=81
assert(not P.save(active,saved,false) and not active.kicked)
assert(P.save(active,saved,false) and db.bank.p17.data.credits==81)
assert(P.save(active,saved,true) and db.bank.p17.data.credits==81)

-- Saída e encerramento enquanto a própria leitura aguarda resposta.
for _,closing in {false,true} do
	local waiting=user(18)
	db.pause=true
	local read=coroutine.create(function() assert(not P.open(waiting)) end)
	assert(coroutine.resume(read) and coroutine.status(read)=="suspended")
	if closing then
		db.wake=read
		assert(P.flush() and not P.open(user(20)))
	else
		waiting.Parent=nil
		assert(coroutine.resume(read))
	end
	assert(coroutine.status(read)=="dead" and not db.bank.p18.lock)
end
print("PASS | Perfis simulados, isolamento, concorrência, falhas e encerramento")
