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
 tickets=tickets or Memory:GetSortedMap("Steel_Duelos_1")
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
 rooms:SetAsync(match.id,{a=a,b=b,mode=t.entry.mode},P.transfer)
 if not change(other.key,id,match) then change(t.key,id,nil) return end
 change(t.key,id,match)
end
local function transfer(p,t,match)
 if not current(p,t) or t.moving then return end
 t.moving=true
 Q.send(p,"Battle",{kind="Queue",transfer=true,mode=t.mode})
 local options=Instance.new("TeleportOptions")
 if match.code then options.ReservedServerAccessCode=match.code else options.ReservedServerId=match.id end
 -- Nenhuma referência à reserva ou ao perfil é enviada por RemoteEvent.
 Teleport:TeleportAsync(game.PlaceId,{p},options)
 task.delay(P.transfer,function() exit(p,t,"O transporte demorou demais. Tente novamente.") end)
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
 if own.owner then return end
 local best,score
 -- Ordem estável para que os dois servidores não disputem o mesmo par em sentidos opostos.
 local list=tickets:GetRangeAsync(Enum.SortDirection.Ascending,30)
 for _,item in ipairs(list) do
  local v=item.value
  if not v.match and not v.owner and t.entry.uid<v.uid then
   local cost=L.distance(t.entry,v,now)
   if cost and (not score or cost<score) then best,score=item,cost end
  end
 end
 if best and current(p,t) then reserve(p,t,best) end
end
function Q.enqueue(p,t,d,mode)
 t.mode=mode or t.mode or "Ranked"
 t.entry=L.ticket(p,d,os.time(),t.mode)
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
   while current(p,t) and not t.moving do
    poll(p,t)
    if not t.moving then task.wait(P.poll) end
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
 if not private or p.Parent~=Players then return end
 returning[p]=true
 local ok=pcall(function() Teleport:TeleportAsync(game.PlaceId,{p}) end)
 if not ok then Q.send(p,"Notice","Falha ao voltar. Você pode continuar no pátio.") end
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
 -- O modo vem da sala reservada no servidor, nunca do cliente.
 t.mode=room.mode or "Ranked"
 t.entry.mode=t.mode
 arrivals[p]=true
 for q in pairs(arrivals) do
  local u=pending[q]
  if q==p or not u or q.UserId==p.UserId or (q.UserId~=room.a and q.UserId~=room.b) then continue end
  if t.mode=="Ranked" and (math.abs(t.entry.gear-u.entry.gear)>P.gearGap or math.abs(t.entry.elo-u.entry.elo)>P.maxGap) then abort() return end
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
