-- Dois lobbies e uma sala reservada com relógio e serviços simulados.
local fs,luau,r=require("@lune/fs"),require("@lune/luau"),require("@lune/roblox")
local clock,serial=0,0
local function guid() serial+=1 return "id"..serial end
local events={}
local function run(fn,...)
 local th=type(fn)=="thread" and fn or coroutine.create(fn)
 local ok,err=coroutine.resume(th,...)
 if not ok then error(debug.traceback(th,err)) end
end
local function delay(sec,fn,p) table.insert(events,{clock+sec,fn,p}) end
local function advance(sec)
 local target=clock+sec
 while #events>0 do
  table.sort(events,function(a,b) return a[1]<b[1] end)
  if events[1][1]>target then break end
  local e=table.remove(events,1)
  clock=e[1]
  run(e[2],e[3])
 end
 clock=target
end
local function map()
 local m={}
 function m:GetAsync(k) return self[k] and table.clone(self[k]) end
 function m:SetAsync(k,v) self[k]=table.clone(v) end
 function m:RemoveAsync(k) self[k]=nil end
 function m:UpdateAsync(k,f)
  local v=f(self:GetAsync(k))
  if v then self:SetAsync(k,v) end
  return v
 end
 function m:GetRangeAsync(direction,limit,after)
  assert(direction==r.Enum.SortDirection.Ascending and limit<=100)
  local rows={}
  for k,v in pairs(self) do if type(v)=="table" then table.insert(rows,{value=table.clone(v),key=k,sortKey=v.since}) end end
  table.sort(rows,function(l,h)
   if l.sortKey==h.sortKey then return l.key<h.key end
   return l.sortKey<h.sortKey
  end)
  if after then
   while rows[1] and (rows[1].sortKey<after.sortKey or
    (rows[1].sortKey==after.sortKey and rows[1].key<=after.key)) do table.remove(rows,1) end
  end
  while #rows>limit do table.remove(rows) end
  return rows
 end
 return m
end
local tickets,rooms=map(),map()
local memory={GetSortedMap=function() return tickets end,GetHashMap=function() return rooms end}
local players={GetNameFromUserIdAsync=function(_,id) return "U"..id end}
local ordered={}
local mock={}
function mock:UpdateAsync(k,f) ordered[k]=f(ordered[k]) or ordered[k] end
function mock:GetSortedAsync(asc,n)
 assert(not asc and n>0)
 local out={}
 for k,v in ordered do table.insert(out,{key=k,value=v}) end
 table.sort(out,function(a,b) return a.value>b.value end)
 return {GetCurrentPage=function() return out end}
end
local tele={TeleportInitFailed={Connect=function() end}}
function tele:TeleportAsync(id,users,opt)
 assert(id==10)
 users[1].to=opt and opt.ReservedServerId or "public"
end
local services={Players=players,MemoryStoreService=memory,RunService={IsStudio=function() return false end},
 HttpService={GenerateGUID=guid},TeleportService=tele,DataStoreService={GetOrderedDataStore=function() return mock end}}
local modules={}
local function load(name,id,env)
 env=env or table.clone(r)
 env.os={time=function() return clock end,clock=function() return clock end}
 env.Instance={new=function()return {}end}
 env.game={PrivateServerId=id or "",PrivateServerOwnerId=0,PlaceId=10,GetService=function(_,k)return assert(services[k]) end,
  ReplicatedStorage={Steel={Config="Config"}}}
 env.task={spawn=run,delay=delay,wait=function(sec) delay(sec,coroutine.running()) coroutine.yield() end}
 env.require=function(k) return assert(modules[k],k) end
 env.script={Parent={Fight="Fight",Ladder="Ladder"}}
 local file="src/"..(name=="Config" and "ReplicatedStorage/Steel" or "ServerScriptService").."/"..name..".luau"
 modules[name]=luau.load(fs.readFile(file),{environment=env,debugName=name})()
 return modules[name]
end
local C=load("Config")
local E=load("Economy")
local L=load("Ladder")
local a,b={Parent=players,UserId=11},{Parent=players,UserId=12}
local veteran=E.load({version=1,credits=870,trophies=311,firsts={false,false,true,false}})
assert(C.unlocked(veteran)==4 and veteran.campaignWins==1 and veteran.elo==C.PvP.initial)
assert(not E.reward(veteran,true,3,false):find("1ª") and veteran.elo==C.PvP.initial)
assert(E.reward(veteran,true,2,false):find("1ª"))
local x,y=E.load(),E.load()
for i=1,4 do
 assert(C.unlocked(x)==i)
 assert(E.reward(x,true,i,false):find("1ª"))
 x=E.load(x)
 assert(not E.reward(x,true,i,false):find("1ª"))
end
local old=x.trophies
E.reward(x,true,1,true)
assert(x.trophies==old and x.elo==y.elo)
local tx,ty=L.ticket(a,x,0),L.ticket(b,y,0)
assert(not L.distance(tx,tx,0) and L.distance(tx,ty,0)==0)
ty.gear=4 assert(not L.distance(tx,ty,1000))
ty.gear=1 ty.elo+=200
assert(not L.distance(tx,ty,0) and L.distance(tx,ty,30))
local leaderboard=load("GlobalBoard")
local first=L.settle(x,y,11,12,1,false,true,clock)
assert(x.elo==1016 and y.elo==984 and first[1].paid and x.pvpWins==1 and y.pvpLosses==1)
local stale=E.load(x)
x,y=E.load(x),E.load(y)
local repeatResult=L.settle(x,y,11,12,2,false,true,clock)
assert(x.elo==1016 and not repeatResult[2].paid and y.elo==984)
L.settle(x,y,11,12,2,true,false,clock)
assert(x.elo<1016 and y.elo==984 and x.pvpLosses==1)
leaderboard.publish(11,x)
load("GlobalBoard").publish(11,stale)
leaderboard.publish(12,y)
local top=leaderboard.get()
assert(top[1].name=="U11" and top[1].points==x.elo and top[2].points==y.elo)
local before=x.elo
L.settle(x,y,11,12,nil,false,true,clock)
assert(x.elo==before)
print("PASS | Migração v1, ordem livre antiga, bônus, limites do par, Elo, desistência, repetição e ranking")
local count=0
modules.Fight={
 await=function(p,t) p.ticket=t return true end,
 pair=function(p,q,t,u)
  assert(p.ticket==t and q.ticket==u and p~=q)
  count+=1 return true
 end,
 fail=function(p,t,msg) p.failed=msg end,
}
local function lobby(id)
 local q=load("Matchmaking",id)
 q.init(function()end)
 return q
end
local one,two=lobby(),lobby()
local ta,tb={},{}
one.enqueue(a,ta,x)
advance(50)
assert(not a.to)
two.enqueue(b,tb,y)
advance(14)
assert(a.to and a.to==b.to and rooms[a.to].a==11 and rooms[a.to].b==12)
one.remove(a,ta) two.remove(b,tb)
local room=lobby(a.to)
room.arrive(a,x)
assert(count==0)
room.arrive(b,y)
assert(count==1)
local replay=lobby(a.to)
replay.arrive(a,x)
assert(count==1 and a.failed)
local fake={Parent=players,UserId=778}
rooms:SetAsync("test",{a=11,b=12})
local lonely=lobby("test")
lonely.arrive(fake,x)
assert(fake.failed and fake.to=="public")
lonely.arrive(b,y)
advance(C.PvP.arrival+1)
assert(b.failed and count==1 and b.to=="public")
print("PASS | Dois lobbies, fila sem bot, mesma sala, reserva de uso único, intruso e expiração")

-- A interrupção antes da segunda chegada sai da reserva uma única vez.
local lost={Parent=players,UserId=11}
rooms:SetAsync("respawn",{a=11,b=12})
local waiting=lobby("respawn")
modules.Fight.fail=function(p,t,msg) p.failed=msg waiting.remove(p,t) end
waiting.arrive(lost,x)
assert(waiting.locked(lost) and waiting.cancelArrival(lost))
assert(not waiting.cancelArrival(lost) and not waiting.locked(lost))
advance(C.PvP.arrival+10)
assert(lost.to=="public" and lost.failed)
print("PASS | Espera interrompida, retorno ao pátio sem bloqueio")

-- A proteção não desaparece com o tempo. Quem tem peças iguais ainda pode lutar.
for _,test in {{"Pistao",1,1},{"Base",5,4},{"Pistao",4,4},{"Broca",1,1}} do
 local d=E.load()
 for i,key in {"LeftArm","RightArm"} do
  d.parts[key]=test[i+1]
  d.bag[key][test[i+1]]=1
  d.models[key]=test[1]
  d.forged[key][test[1]]=true
 end
 local t=L.ticket(a,d,0)
 assert(not L.distance(t,L.ticket(b,E.load(),0),10000))
 assert(L.distance(t,L.ticket(b,d,0),0)==0)
end
print("PASS | Proteção do kit inicial por força, inclusive após espera longa")

local function stress(n,separate)
 tickets=map()
 local reads,units=0,0
 local read=tickets.GetRangeAsync
 function tickets:GetRangeAsync(...)
  local rows=read(self,...)
  reads+=1
  units+=math.max(1,#rows)
  return rows
 end
 modules.Fight.fail=function(_,_,msg) error(msg) end
 local shared=lobby()
 local joined={}
 local function enter(i,elo,tier)
  local p,t={UserId=i,Parent=players},{}
  local d=E.load()
  d.elo=elo
  for _,slot in C.Slots do d.parts[slot.key]=tier d.bag[slot.key][tier]=1 end
  local q=separate and lobby() or shared
  q.enqueue(p,t,d)
  table.insert(joined,{q,p,t})
  return p
 end
 for i=0,n-1 do enter(i+1,50+310*(i%20),1+2*math.floor(i/20)) end
 reads,units=0,0
 advance(60)
 assert(reads<=12*(separate and n or 1) and units+12*n<=1000+120*n)
 for _,v in joined do assert(not v[2].to) end
 print("PASS | Fila",n,separate and "servidores separados" or "um servidor",reads,"consultas",units,"unidades de leitura em 60 s")
 local u,v=enter(n+1,6800,3),enter(n+2,6800,3)
 for _=1,20 do
  advance(5)
  if u.to and v.to then break end
 end
 assert(u.to and u.to==v.to,"O cursor não alcançou o par final")
 for _,row in joined do row[1].remove(row[2],row[3]) end
 advance(6)
end
for _,n in {30,60} do stress(n,false) stress(n,true) end
print("PASS | Última dupla alcançada em todas as filas, sem remover os primeiros")
