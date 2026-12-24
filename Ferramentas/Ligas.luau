-- Núcleos, ligas, casual, ranqueado, desafio direto e chefe com o motor real e serviços simulados.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local env=table.clone(r)
local people={}
local players={GetPlayerByUserId=function(_,id) return people[id] end}
local modules={}
local clock,tick=0
env.game={ReplicatedStorage={Steel={Config="Config",Ring="Ring"}},GetService=function(_,name)
 if name=="Players" then return players end
 return {Heartbeat={Connect=function(_,fn) tick=fn end}}
end}
env.script={Parent={Config="Config"}}
env.require=function(k) return assert(modules[k],k) end
env.workspace={GetServerTimeNow=function() return clock end}
math.randomseed(77)
local rng={NextInteger=function(_,a,b)return math.random(a,b)end,
 NextNumber=function(_,a,b) return (a or 0)+math.random()*((b or 1)-(a or 0)) end}
env.Random={new=function()return rng end}
local function mod(name,shared)
 local src=fs.readFile("src/"..(shared and "ReplicatedStorage/Steel/" or "ServerScriptService/")..name..".luau")
 modules[name]=luau.load(src,{debugName=name,environment=env})()
 return modules[name]
end
local C=mod("Config",true)
mod("Ring",true)
local X,L=mod("Expansao",true),mod("Ladder")
local E,F=mod("Economy"),mod("Fight")

-- Tabela das ligas -----------------------------------------------------------
assert(#C.Foes==31 and #C.Story==31 and #C.Circuit==5)
local expected={5,5,6,7,8}
local names={}
for n,l in C.Circuit do
 assert(l.last-l.first+1==expected[n] and (n==1 or l.first==C.Circuit[n-1].last+1))
 assert(X.Regions[l.region].league==n)
end
for i,f in C.Foes do
 assert(not names[f.name],f.name) names[f.name]=true
 local foe=C.foe(i)
 assert(C.Robots[foe.spec.robot] and C.Cores[foe.core.id] and C.Story[i].text and C.Story[i].after)
 for _,slot in C.Slots do
  local id=foe.spec.models[slot.key]
  assert(table.find(C.Catalog[C.kind(slot.key)],id),id)
 end
 assert(#C.Rewards.npc[i]==3 and #C.Rewards.first[i]==2)
 if i>1 then assert(C.Rewards.npc[i][1]>=C.Rewards.npc[i-1][1]-60) end
end
local d=E.load()
d.xp,d.regions,d.materials,d.mastery=0,{},{0,0,0,0},{}
assert(X.canFight(d,1) and not X.canFight(d,2) and not X.canFight(d,1.5) and not X.canFight(d,32))
for i=1,5 do E.reward(d,true,i,false) end
assert(C.champion(d,1) and C.unlocked(d)==6)
local ok,why=X.canFight(d,6)
assert(not ok and why:find("26"),"A liga seguinte depende da região")
d.xp=X.TotalXP[26]
assert(X.canFight(d,6))
print("PASS | 31 rivais únicos, cinco ligas contíguas, cinturões e região exigida pela liga seguinte")

-- Motor ----------------------------------------------------------------------
local inbox,log={},{}
local function person(id)
 local p={Parent=players,UserId=id,DisplayName="P"..id,d=C.starter("Rebite")}
 p.d.name=1 people[id]=p inbox[p]={}
 return p
end
local a,b,c=person(1),person(2),person(3)
local state,open=nil,nil
local free,compatible={},true
local pool=900
F.init({FireClient=function(_,p,_,msg)
 inbox[p][msg.kind]=msg
 if p==a and msg.kind=="State" then state=msg for _,e in msg.effects or {} do table.insert(log,e) end end
end},{available=function(p) return free[p]~=false end,locked=function() return false end,
 fighter=function(p,mode) p.mode=mode return C.fighter(p.d) end,
 notice=function(p,msg) p.notice=msg end,
 unlocked=function(_,i) if i==2 then return false,"Motivo próprio." end return true end,
 enqueue=function(p,t,mode) p.ticket,p.queue=t,mode end,dequeue=function(p) p.ticket=nil end,
 campaign=function(p,i,winner,quit,active,info) p.campaign={i,winner,info} return "ok" end,
 ranked=function(x,y,winner,quit,active,mode,infos) a.settled={winner,mode,infos,quit} return {} end,
 bossOpen=function() if open then return C.Boss end return nil,"Sem chefe." end,
 bossHit=function(_,lost) assert(lost>0) pool-=lost return pool end,
 boss=function(p,winner,quit,active,dealt) p.boss={winner,dealt} return "fim" end,
 compatible=function() return compatible,"Perfis de tipos diferentes." end})
local function frame(dt) clock+=dt tick() end
local function clear() log={} for p in inbox do inbox[p]={} p.notice=nil end end
local function fight(core,other,near,level)
 clear()
 for _,p in {a,b} do
  p.d=C.starter("Rebite") p.d.name=1
  p.d.models.Core=p==a and core or other or "Base"
  p.d.mastery={[core]=level or 0}
 end
 local spawn=C.Ring.spawn
 if near then C.Ring.spawn=3.25 end
 local ta,tb={},{}
 assert(F.await(a,ta) and F.await(b,tb) and F.pair(a,b,ta,tb))
 C.Ring.spawn=spawn
 frame(9) frame(2.4)
 assert(state.phase=="Fight")
end
local function hit(move)
 log={}
 F.handle(a,"Move",move)
 for _=1,60 do frame(.025) if #log>0 then break end end
 assert(log[1] and log[1].result=="Hit",move)
 return log[1]
end
fight("Base",nil,true)
hit("Right")
local plain={state.b.energy,(state.b.pos-state.a.pos).Magnitude}
assert(not log[1].core and not state.b.burn and not state.b.slow)
F.remove(a)

fight("Eletrico",nil,true)
local before
frame(.1) before=state.b.energy
assert(hit("Left").core=="Eletrico" and state.b.energy<=before-C.Cores.Eletrico.drain+.9)
F.remove(a)

fight("Termico",nil,true)
assert(hit("Right").core=="Termico" and state.b.burn)
local hp=state.b.hp
for _=1,40 do frame(.1) end
local maximum=C.stats(b.d).hp
assert(state.b.hp<hp and state.b.hp>=hp-math.ceil(maximum*C.Cores.Termico.burn) and not state.b.burn)
F.remove(a)

fight("Criogenico",nil,true)
assert(hit("Right").core=="Criogenico" and state.b.slow==C.Cores.Criogenico.slow)
local Ring=modules.Ring
assert(math.abs(Ring.speed({speed=10},"Idle",.72)/Ring.speed({speed=10},"Idle")-.72)<1e-9)
for _=1,12 do frame(.1) end
assert(not state.b.slow)
F.remove(a)

fight("Gravitacional",nil,true)
assert(hit("Right").core=="Gravitacional" and state.b.energy<plain[1])
assert((state.b.pos-state.a.pos).Magnitude<plain[2]-1 and (state.b.pos-state.a.pos).Magnitude>=C.Ring.separation-.01)
F.remove(a)

fight("Magnetico",nil,true)
F.handle(b,"Guard",true)
F.handle(a,"Move","Right")
F.handle(b,"Drive",{x=0,z=0,match=state.match,round=1})
frame(.33)
F.handle(b,"Drive",{x=0,z=0,match=state.match,round=1})
frame(.1)
assert(log[1].result=="Block" and log[1].core=="Magnetico")
assert(state.b.guard==100-C.Combat.guardHeavy-C.Cores.Magnetico.guard)
F.remove(a)

fight("Quantico",nil,true)
F.handle(a,"Move","Dodge")
local fast=state.a.dashAt-clock
F.remove(a)
fight("Base",nil,true)
F.handle(a,"Move","Dodge")
assert(fast<state.a.dashAt-clock-.1)
F.remove(a)
print("PASS | Passivas: dreno, queimadura limitada, lentidão, puxão, desgaste da guarda e esquiva curta")

-- Supremas: o medidor é enchido lutando, sem acesso interno ao motor.
local seen={}
for _,id in C.Catalog.Core do
 fight(id,nil,true)
 for _=1,900 do
  if state.phase=="Ultimate" then break end
  if state.phase=="End" then for _,p in {a,b} do F.handle(p,"Rise",{match=state.match,round=state.round}) end frame(.1) continue end
  local dir=(state.b.pos-state.a.pos).Unit
  F.handle(a,"Drive",{x=dir.X,z=dir.Z,match=state.match,round=state.round})
  if state.a.finish<=clock then F.handle(a,"Move",state.a.meter>=100 and "Special" or "Left") end
  frame(.06)
 end
 assert(state.phase=="Ultimate" and state.movie==1,id)
 local hp0=state.b.hp
 log={}
 for _=1,40 do if state.phase~="Ultimate" then break end frame(.3) end
 local rule=C.Cores[id]
 local e=log[#log]
 assert(e.finale and e.core==id and e.damage==math.min(hp0,math.round(C.stats(b.d).hp*rule.damage)),id)
 assert(not seen[rule.ultimate],"Suprema repetida") seen[rule.ultimate]=true
 if state.b.hp>0 then
  if rule.ultDrain then assert(state.b.energy<1) end
  if rule.ultBurn then assert(state.b.burn) end
  if rule.ultStun then assert(state.b.action=="Stunned" and state.b.finish-clock<=rule.ultStun+.001) end
  if rule.ultBreak then assert(state.b.action=="Broken") end
  if rule.ultExhaust then assert(state.b.action=="Exhausted") end
 end
 if rule.ultRefund then assert(state.a.meter>=rule.ultRefund) end
 F.remove(a)
end
print("PASS | Sete supremas com nome, dano e efeito próprios")

-- Campanha -------------------------------------------------------------------
clear()
F.handle(a,"Campaign",2)
assert(a.notice=="Motivo próprio." and not F.busy(a))
F.handle(a,"Campaign",6)
local start=inbox[a].Start
assert(start.mode=="Campaign" and start.theme=="Fabrica" and start.level==6 and not start.pvp and a.mode=="Campaign")
F.remove(a)
assert(a.campaign[1]==6 and a.campaign[2]==2 and a.campaign[3].core=="Quantico" and a.campaign[3].hits==0)

-- Filas ----------------------------------------------------------------------
clear()
F.handle(a,"PvP") F.handle(b,"PvP","Casual")
assert(a.queue=="Ranked" and b.queue=="Casual" and inbox[b].Queue.mode=="Casual")
assert(not F.pair(a,b,a.ticket,b.ticket),"Modos diferentes não formam par")
F.remove(b)
F.handle(b,"PvP","qualquer coisa")
assert(b.queue=="Ranked" and F.pair(a,b,a.ticket,b.ticket))
assert(inbox[a].Start.mode=="Ranked" and inbox[a].Start.pvp and a.mode=="Ranked")
F.remove(b)
assert(a.settled[2]=="Ranked" and a.settled[1]==1 and a.settled[4]==true and #a.settled[3]==2)
print("PASS | Motivo do bloqueio, tema da liga, filas separadas por modo e informações ao encerrar")

-- Desafio direto ---------------------------------------------------------------
clear() clock+=10
F.handle(a,"Invite",1) assert(a.notice:find("saiu"))
F.handle(a,"Invite",99) assert(a.notice:find("saiu"))
F.handle(a,"Invite",2)
local invite=inbox[b].Invite
assert(invite.from==1 and invite.name=="P1" and invite.untilAt==clock+C.PvP.invite)
inbox[b].Invite=nil
F.handle(a,"Invite",3) assert(a.notice:find("Aguarde um instante") and not inbox[c].Invite)
clock+=4
F.handle(a,"Invite",2) assert(a.notice:find("já enviado") and not inbox[b].Invite)
F.handle(c,"Accept",1) assert(c.notice:find("expirou"))
F.handle(b,"Decline",1) assert(a.notice:find("recusou"))
F.handle(b,"Accept",1) assert(b.notice:find("expirou") and not F.busy(b))
F.handle(a,"Invite",2)
clock+=C.PvP.invite+1
F.handle(b,"Accept",1) assert(b.notice:find("expirou") and not F.busy(b))
F.handle(a,"Invite",2)
free[a]=false
F.handle(b,"Accept",1) assert(b.notice:find("outra atividade") and not F.busy(b))
free[a]=nil
F.handle(b,"Accept",1)
assert(F.busy(a) and F.busy(b) and inbox[a].Start.mode=="Invite" and inbox[b].Start.side==2)
F.handle(c,"Invite",1) assert(c.notice:find("outra atividade"))
F.remove(a)
assert(a.settled[2]=="Invite")
clock+=10 clear() compatible=false
F.handle(a,"Invite",2) assert(a.notice=="Perfis de tipos diferentes." and not inbox[b].Invite)
compatible=true clock+=4
F.handle(a,"Invite",2) F.handle(b,"Invite",1)
assert(F.busy(a) and inbox[b].Start.mode=="Invite","Convites cruzados valem como aceite")
F.remove(a)
clock+=4 F.handle(a,"Invite",2) F.remove(a) F.handle(b,"Accept",1)
assert(not F.busy(b),"Quem saiu não deixa convite")
print("PASS | Desafio: limite, duplicado, recusa, validade, ocupado, perfis incompatíveis e aceite cruzado")

-- Chefe ------------------------------------------------------------------------
clear()
F.handle(a,"Boss") assert(a.notice=="Sem chefe." and not F.busy(a))
open=true
F.handle(a,"Boss") F.handle(c,"Boss")
assert(inbox[a].Start.mode=="Boss" and inbox[a].Start.b.name==C.Boss.name and inbox[a].Start.b.stats.hp==C.Boss.hp)
pool=60
frame(9) frame(2.4)
for _=1,2500 do
 if not F.busy(a) then break end
 if state.phase=="Fight" then
  local dir=(state.b.pos-state.a.pos).Unit
  F.handle(a,"Drive",{x=dir.X,z=dir.Z,match=state.match,round=state.round})
  if state.a.finish<=clock then F.handle(a,"Move","Left") end
 elseif state.phase=="End" and not state.final then F.handle(a,"Rise",{match=state.match,round=state.round}) end
 frame(.06)
end
assert(pool<=0 and not F.busy(a) and not F.busy(c),"A queda do chefe encerra todas as salas")
assert(a.boss[1]==1 and a.boss[2]>=60 and c.boss[1]==1 and c.boss[2]==0 and inbox[a].Result.won)
clear() pool=900
F.handle(a,"Boss") frame(9) frame(2.4) F.endBoss(false) frame(.1) frame(C.Combat.finish+.1)
assert(a.boss[1]==nil and inbox[a].Result.draw and not F.busy(a))
print("PASS | Chefe: vida comum, fim simultâneo em duas salas, dano por piloto e fuga por tempo")
