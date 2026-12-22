-- Uma chave por tentativa. A reserva só vale após a posse dos dois pedidos.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Memory=game:GetService("MemoryStoreService")
local Teleport=game:GetService("TeleportService")
local Http=game:GetService("HttpService")
local C=require(game.ReplicatedStorage.Steel.Config)
local L=require(script.Parent.Ladder)
local Fight=require(script.Parent.Fight)
local P=C.PvP
local studio=Run:IsStudio()
local private=not studio and game.PrivateServerId~="" and game.PrivateServerOwnerId==0
local Q={}
local pending,arrivals,returning={},{},{}
local tickets,rooms
local function stores()
 tickets=tickets or Memory:GetSortedMap("Steel_Duelos_2")
 rooms=rooms or Memory:GetHashMap("Steel_Salas_1")
end
local function guid() return Http:GenerateGUID(false) end
local function current(p,t) return pending[p]==t and p.Parent==Players end
local function exit(p,t,msg)
 if current(p,t) then Fight.fail(p,t,msg) end
end
function Q.remove(p,t)
 pending[p]=nil
 arrivals[p]=nil
 if not studio and t.key and tickets then
  task.spawn(function() pcall(function() tickets:RemoveAsync(t.key) end) end)
 end
end
-- O Studio simula apenas o transporte. Dois clientes de verdade, mesma regra de peças e Elo.
local function localPair(p,t)
 for q,u in pairs(pending) do
  if current(q,u) and L.distance(t.entry,u.entry,os.time()) and Fight.pair(p,q,t,u) then
   pending[p],pending[q]=nil,nil
   return
  end
 end
end
local function claim(key,id)
 local now=os.time()
 local item=tickets:UpdateAsync(key,function(v)
  if not v or v.match or (v.owner and v.untilAt>now) then return nil end
  v.owner,v.untilAt=id,now+P.ticketLife
  return v,v.since
 end,P.ticketLife*2)
 return item and item.owner==id
end
local function change(key,id,match)
 local item=tickets:UpdateAsync(key,function(v)
  if not v or v.owner~=id then return nil end
  v.owner,v.untilAt=nil,nil
  v.match=match
  return v,v.since
 end,P.ticketLife*2)
 return item~=nil
end
local function reserve(p,t,other)
 local id=guid()
 if not claim(t.key,id) then return end
 if not claim(other.key,id) then change(t.key,id,nil) return end
 if not current(p,t) then change(other.key,id,nil) return end
 local match={id=id}
 -- Compatibilidade com versões do Studio anteriores a ReservedServerId.
 local modern=pcall(function() Instance.new("TeleportOptions").ReservedServerId=id end)
 if not modern then
  local code,privateId=Teleport:ReserveServerAsync(game.PlaceId)
  match.code,match.id=code,privateId
 end
 local a,b=t.entry.uid,other.value.uid
 rooms:SetAsync(match.id,{a=a,b=b},P.transfer)
 if not change(other.key,id,match) then change(t.key,id,nil) return end
 change(t.key,id,match)
end
local function transfer(p,t,match)
 if not current(p,t) or t.moving then return end
 t.moving=true
 Q.send(p,"Battle",{kind="Queue",transfer=true})
 local options=Instance.new("TeleportOptions")
 if match.code then options.ReservedServerAccessCode=match.code else options.ReservedServerId=match.id end
 -- Nenhuma referência à reserva ou ao perfil é enviada por RemoteEvent.
 Teleport:TeleportAsync(game.PlaceId,{p},options)
 task.delay(P.transfer,function() exit(p,t,"O transporte demorou demais. Tente novamente.") end)
end
-- Compartilhar uma página por servidor a cada intervalo. Avançar inclusive
-- quando a página inteira for incompatível. O cursor usa tempo e chave.
local cursor,nextScan,scanning=nil,0,false
local function scan()
 if scanning or os.time()<nextScan then return end
 scanning=true
 nextScan=os.time()+P.poll
 local active={}
 for p,t in pairs(pending) do
  if t.searching and current(p,t) and not t.moving then table.insert(active,{p=p,t=t}) end
 end
 table.sort(active,function(a,b) return a.t.entry.since<b.t.entry.since end)
 local limit=math.min(P.pageLimit,math.max(1,#active)*P.rowsPerPlayer)
 local ok,list=pcall(function()
  return tickets:GetRangeAsync(Enum.SortDirection.Ascending,limit,cursor)
 end)
 scanning=false
 if not ok then
  nextScan=os.time()+2*P.poll
  warn("[PvP] Leitura adiada",list)
  return
 end
 local last=list[limit]
 cursor=last and {key=last.key,sortKey=last.sortKey} or nil
 local now,used=os.time(),{}
 for _,row in ipairs(active) do
  local p,t=row.p,row.t
  if not current(p,t) or t.moving or used[t.key] then continue end
  local best,score
  for _,item in ipairs(list) do
   local v=item.value
   if not used[item.key] and not v.match and not v.owner and t.entry.uid<v.uid then
    local cost=L.distance(t.entry,v,now)
    if cost and (not score or cost<score) then best,score=item,cost end
   end
  end
  if best then
   used[t.key],used[best.key]=true,true
   task.spawn(function()
    local success,err=pcall(reserve,p,t,best)
    if not success then warn("[PvP] Reserva adiada",err) end
   end)
  end
 end
end
local function poll(p,t)
 local now=os.time()
 local own=tickets:UpdateAsync(t.key,function(v)
  if not v then return nil end
  if v.owner and v.untilAt<=now then v.owner,v.untilAt=nil,nil end
  return v,v.since
 end,P.ticketLife)
 if not current(p,t) then return end
 if not own then exit(p,t,"A busca expirou. Entre na fila novamente.") return end
 if own.match then transfer(p,t,own.match) return end
 t.searching=not own.owner
 if t.searching then scan() end
end
function Q.enqueue(p,t,d)
 t.entry=L.ticket(p,d,os.time())
 pending[p]=t
 if studio then
  task.spawn(function()
   while current(p,t) do localPair(p,t) if current(p,t) then task.wait(P.poll) end end
  end)
  return
 end
 task.spawn(function()
  local ok,reason=pcall(function()
   stores()
   t.key=guid()
   tickets:SetAsync(t.key,t.entry,P.ticketLife,t.entry.since)
   if not current(p,t) then tickets:RemoveAsync(t.key) return end
   local failures=0
   while current(p,t) and not t.moving do
    local polled,err=pcall(poll,p,t)
    if polled then failures=0 else
     failures+=1
     if t.moving or failures>=3 then error(err) end
    end
    if not t.moving then task.wait(P.poll*math.max(1,failures)) end
   end
  end)
  if not ok then
   warn("[PvP] Busca indisponível",reason)
   exit(p,t,"Falha na fila PvP. Tente novamente ou escolha a Carreira.")
  end
 end)
end
function Q.locked(p) return private and not returning[p] end
local function back(p)
 if not private or returning[p] or p.Parent~=Players then return end
 returning[p]=true
 local ok=pcall(function() Teleport:TeleportAsync(game.PlaceId,{p}) end)
 if not ok then Q.send(p,"Notice","Falha ao voltar. Você pode continuar no pátio.") end
end
function Q.cancelArrival(p)
 local t=pending[p]
 if not private or not t or not t.moving then return false end
 exit(p,t,"Chegada interrompida. Voltando ao pátio sem perda de pontos.")
 task.spawn(back,p)
 return true
end
function Q.finished(p)
 if private then task.delay(14,back,p) end
end
function Q.left(p)
 returning[p],arrivals[p],pending[p]=nil,nil,nil
end
-- A chave do servidor de destino e os dois UserIds são conferidos no servidor.
-- Nunca use dados de teleporte enviados pelo cliente para autorizar a luta.
function Q.arrive(p,d)
 if not private or pending[p] or returning[p] then return end
 local t={moving=true,entry=L.ticket(p,d,os.time())}
 if not Fight.await(p,t) then return end
 pending[p]=t
 local function abort()
  if not current(p,t) then return end
  exit(p,t,"Partida cancelada sem perda de pontos. Voltando ao pátio.")
  back(p)
 end
 task.delay(P.arrival,abort)
 local ok,room=pcall(function() stores() return rooms:GetAsync(game.PrivateServerId) end)
 if not current(p,t) then return end
 if not ok or not room or room.used or (room.a~=p.UserId and room.b~=p.UserId) then abort() return end
 arrivals[p]=true
 for q in pairs(arrivals) do
  local u=pending[q]
  if q==p or not u or q.UserId==p.UserId or (q.UserId~=room.a and q.UserId~=room.b) then continue end
  if not L.compatible(t.entry,u.entry) then abort() Q.cancelArrival(q) return end
  local nonce=guid()
  local consumed,res=pcall(function()
   return rooms:UpdateAsync(game.PrivateServerId,function(v)
    if not v or v.used then return nil end
    v.used=nonce
    return v
   end,P.transfer)
  end)
  if consumed and res and res.used==nonce and current(p,t) and current(q,u) and Fight.pair(p,q,t,u) then
   pending[p],pending[q],arrivals[p],arrivals[q]=nil,nil,nil,nil
  else abort() end
  return
 end
end
function Q.init(send)
 Q.send=send
 if studio then return end
 Teleport.TeleportInitFailed:Connect(function(p)
  local t=pending[p]
  if t and t.moving then exit(p,t,"Falha no transporte. Entre na fila novamente.")
  elseif returning[p] then send(p,"Notice","Falha ao voltar. Você pode continuar no pátio.") end
 end)
end
return Q
