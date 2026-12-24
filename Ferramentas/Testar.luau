-- Exercita o servidor e os serviços comuns sem carregar dados reais ou chamar o Roblox.
local r=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local function obj(c,n,p)
 local o=r.Instance.new(c)
 o.Name=n or c
 if p then o.Parent=p end
 return o
end
local d=obj("DataModel")
local w=d:GetService("Workspace")
local players=d:GetService("Players")
local rs=obj("Folder","Steel",d:GetService("ReplicatedStorage"))
local sss=d:GetService("ServerScriptService")
local main=obj("Script","Game",sss)
local queue={}
local now=0
local function advance(n)
 local untilTime=now+n
 while #queue>0 do
  table.sort(queue,function(a,b)return a[1]<b[1]end)
  if queue[1][1]>untilTime then break end
  local t=table.remove(queue,1)
  now=t[1]
  t[2]()
 end
 now=untilTime
end
local env=table.clone(r)
env.workspace=w
env.game=d
env.script=main
env.os=table.clone(os)
env.os.clock=function()return now end
env.task={
 -- Cada callback roda na própria rotina: um laço com wait não pode suspender o teste.
 delay=function(delay,fn)table.insert(queue,{now+delay,function()env.task.spawn(fn)end})end,
 spawn=function(fn,...)
  local th=coroutine.create(fn)
  local ok,err=coroutine.resume(th,...)
  if not ok then error(debug.traceback(th,err))end
 end,
 -- Suspende a rotina atual e a retoma pelo relógio simulado (advance).
 wait=function(n)
  local th=coroutine.running()
  local start=now
  table.insert(queue,{now+(n or 0),function()
   local ok,err=coroutine.resume(th)
   if not ok then error(debug.traceback(th,err))end
  end})
  coroutine.yield()
  return now-start
 end,
}
env.task.defer=function(fn,...) local args={...} env.task.delay(0,function() env.task.spawn(fn,table.unpack(args)) end) end
env.Random={new=function(seed)
 math.randomseed(seed or 42)
 return {NextNumber=function(_,a,b)return (a or 0)+math.random()*((b or 1)-(a or 0))end,NextInteger=function(_,a,b)return math.random(a,b) end}
end}
local tweened=0
env.TweenInfo={new=function(...)return {...}end}
r.implementMethod("TweenService","Create",function(_,item,_,props)
 return {Play=function()for k,v in props do item[k]=v end tweened+=1 end}
end)
local outputs,profile,zone={},{},{}
local signals={}
local function sig(c,name)
 r.implementProperty(c,name,function(o)
  local id=o:GetDebugId()..name
  return {Connect=function(_,fn)signals[id]=fn end}
 end)
end
local function emit(o,name,...)
 local fn=signals[o:GetDebugId()..name]
 assert(fn,name)
 fn(...)
end
sig("RunService","Heartbeat")
sig("Player","CharacterAdded")
sig("Players","PlayerRemoving")
sig("Players","PlayerAdded")
sig("Humanoid","Died")
sig("MarketplaceService","PromptGamePassPurchaseFinished")
sig("ProximityPrompt","Triggered")
sig("RemoteEvent","OnServerEvent")
local bank={}
local mockStore={UpdateAsync=function(_,key,fn)
 local v=fn(bank[key])
 if v~=nil then bank[key]=v end
 return v
end}
d.GameId=123
d.PlaceId=789
d.PrivateServerId=""
d.PrivateServerOwnerId=0
r.implementMethod("Player","GetJoinData",function(p) return {SourcePlaceId=p.Name=="NewID" and 789 or 0} end)
r.implementMethod("DataStoreService","GetDataStore",function()return mockStore end)
local uid=0
r.implementMethod("HttpService","GenerateGUID",function()uid+=1 return "GUID_"..uid end)
r.implementMethod("DataModel","BindToClose",function(_,fn)signals.close=fn end)
local studio=false
r.implementMethod("RunService","IsStudio",function()return studio end)
r.implementMethod("Sound","Play",function()end)
r.implementMethod("ParticleEmitter","Emit",function()end)
r.implementMethod("Players","GetPlayers",function()return players:GetChildren() end)
r.implementMethod("RemoteEvent","FireClient",function(_,p,action,a,b,extra)
 outputs[p.Name]=outputs[p.Name] or {}
 outputs[p.Name][action]=a
 if action=="Battle" and a.kind=="Start" then outputs[p.Name].start=a end
 if action=="Dig" then outputs[p.Name].question=b end
 if action=="DigHit" then outputs[p.Name].question.target=extra end
 if action=="Profile" then
  profile[p.Name]=profile[p.Name] or {}
  for k,v in pairs(a) do profile[p.Name][k]=v end
  zone[p.Name]=b
  outputs[p.Name].transfer=extra
 end
end)
r.implementMethod("Workspace","GetServerTimeNow",function()return now end)
r.implementMethod("Instance","WaitForChild",function(p,name)return p:FindFirstChild(name)end)
r.implementMethod("Humanoid","EquipTool",function(h,t)t.Parent=h.Parent end)
r.implementMethod("Model","PivotTo",function(m,cf)m.HumanoidRootPart.Position=cf.Position end)
r.implementMethod("Player","Kick",function(p,msg)print("Kick",p,msg) p:SetAttribute("Kicked",true) end)
local modules={}
env.require=function(o)return assert(modules[o.Name],o.Name)end
local common={Config=true,Ring=true,Expansao=true}
local function run(name)
 local body=fs.readFile("src/"..(common[name] and "ReplicatedStorage/Steel/" or "ServerScriptService/")..name..".luau")
 local module=name~="Game.server" and obj("ModuleScript",name,common[name] and rs or sss)
 env.script=module or main
 modules[name]=luau.load(body,{environment=env,debugName=name})()
 return modules[name]
end
local C=run("Config")
local X=run("Expansao")
-- O fluxo comum não depende do sorteio de depósitos especiais, exercitados à parte.
X.Deposits.Special.chance,X.Deposits.Relic.chance=0,0
-- ID fictício, só na memória do Lune. O mock não solicita compra nem acessa o Roblox.
local market=d:GetService("MarketplaceService")
local passOwners,selling={},true
C.Pass=1234
r.implementMethod("MarketplaceService","UserOwnsGamePassAsync",function(_,userId,passId)
 assert(passId==C.Pass)
 return passOwners[userId]==true
end)
r.implementMethod("MarketplaceService","GetProductInfoAsync",function(_,id,kind)
 assert(id==C.Pass and kind==r.Enum.InfoType.GamePass)
 return {IsForSale=selling}
end)
local filters=0
r.implementMethod("TextService","FilterStringAsync",function(_,text,userId,context)
 assert(userId==123 and context==r.Enum.TextFilterContext.PublicChat)
 filters+=1
 return {GetNonChatStringForBroadcastAsync=function()
  return text=="Sentinela" and text or "########"
 end}
end)
local E=run("Economy")
run("Jornada") run("Bots") run("Demo") run("Names") run("Profiles") run("Shovel") run("Ring") run("Fight") run("Ladder")
studio=true
run("GlobalBoard") run("Matchmaking")
studio=false
run("MineLayout") run("Regioes") run("Mundo") run("Challenge") run("Yard") run("Oficina") run("Estadio")
local world=run("World")
local refs=world.build()
for _,p in w.SteelWorld:GetDescendants() do if p:IsA("BasePart")then p.Position=p.CFrame.Position end end
run("Game.server")
local function player(id,n)
 local p=obj("Player",n or "QA"..id,players)
 p.UserId=id
 p.DisplayName=p.Name
 obj("Backpack","Backpack",p)
 local char=obj("Model",p.Name,w)
 obj("Humanoid","Humanoid",char).Health=100
 obj("Part","HumanoidRootPart",char)
 p.Character=char
 -- No Roblox cada PlayerAdded roda numa rotina própria e pode esperar.
 env.task.spawn(function()emit(players,"PlayerAdded",p)end)
 advance(0) -- posicionamento adiado por um quadro após o spawn
 return p
end
local function send(p,...)advance(0.2) emit(rs.Channel,"OnServerEvent",p,...)end
local function walk(p,to)
 local root=p.Character.HumanoidRootPart
 local origin=root.Position
 local count=math.ceil((to-origin).Magnitude/3)
 for k=1,count do
  root.Position=origin:Lerp(to,k/count)
  advance(.2)
 end
end
local function ore(p,i,jump)
 local node=refs.nodes[i]
 node.Position=node.CFrame.Position -- Lune não vincula CFrame a Position
 if jump then p.Character.HumanoidRootPart.Position=node.Position else walk(p,node.Position) end
 emit(node.ProximityPrompt,"Triggered",p)
 return node
end
local function solve(p)
 local q=outputs[p.Name].question
 for i=1,q.rounds do
  local phase=q.target
  advance(q.start+(i-1+phase)*q.period-now)
  emit(rs.Channel,"OnServerEvent",p,"QTE",q.id,i,"Strike")
 end
 advance(.33)
end
local p=player(123)
assert(outputs[p.Name].transfer==false)
advance(10)
local services=d
local d=profile[p.Name]
assert(d and d.online and d.credits==45)
assert(p.Character:FindFirstChildOfClass('Tool'):GetAttribute('SteelTool'))
-- O teste de fluxo normal usa um sorteio sem lotes públicos.
local rawRoll=E.digRoll
E.digRoll=function(...)
 local tier,n=rawRoll(...)
 return math.min(tier,2),n
end
for _,node in refs.nodes do
 assert(node.Parent:IsA("Model") and node.Parent.PrimaryPart==node)
 local pr=node.ProximityPrompt
 assert(node:GetAttribute("Available") and pr.Enabled and pr.ActionText=="Cavar" and pr.ObjectText==X.Deposits[node:GetAttribute("Kind")].name)
 assert(pr.Style==r.Enum.ProximityPromptStyle.Default and pr.KeyboardKeyCode==r.Enum.KeyCode.E)
 assert(pr.GamepadKeyCode==r.Enum.KeyCode.ButtonX and pr.ClickablePrompt and pr.HoldDuration==0)
 assert(pr.MaxActivationDistance==C.Mining.digReach and not pr.RequiresLineOfSight)
 assert(not node:FindFirstChildOfClass("BillboardGui"))
end
local last=refs.nodes[1].CFrame.Position
refs.nodes[1].Position=last
walk(p,last+r.Vector3.new(9.01,0,0))
emit(refs.nodes[1].ProximityPrompt,"Triggered",p)
send(p,"Cavar",refs.nodes[1])
send(p,"Cavar",refs.nodes[1].Parent)
assert(refs.nodes[1]:GetAttribute("Available") and not outputs[p.Name].question)
advance(.2)
walk(p,last)
send(p,"Cavar",refs.nodes[1])
assert(not outputs[p.Name].question and refs.nodes[1].ProximityPrompt.Enabled)
local n=ore(p,1)
assert(not n.ProximityPrompt.Enabled)
assert(not n:GetAttribute("Available") and not refs.nodes[1]:FindFirstChildOfClass("BillboardGui"))
local shovel=p.Character:FindFirstChildOfClass('Tool')
-- Atributos para a animação local da pá. Sem o aviso do cliente, o servidor anima.
assert(shovel:GetAttribute("DigTime")==outputs[p.Name].question.period and shovel:GetAttribute("DigStart")==now)
assert(shovel:GetAttribute("ServerAnim")==true)
solve(p)
assert(tweened>0 and C.load(d)>=C.Mining.first and C.load(d)<=7)
assert(refs.nodes[1].Parent.Parent==services:GetService("ServerStorage") and not n:GetAttribute("Available"))
print("escavação",C.load(d))
local total=C.load(d)
advance(10)
local idle=refs.nodes[2].CFrame.Position
local nt=ore(p,2)
p.Character.HumanoidRootPart.Position=idle+r.Vector3.new(17,0,0)
advance(.8)
p.Character.HumanoidRootPart.Position=refs.nodes[2].Position
advance(.9)
assert(nt.ProximityPrompt.Enabled and nt:GetAttribute("Available") and C.load(d)==total and refs.nodes[2].CFrame.Position==idle)
advance(10)
assert(n.ProximityPrompt.Enabled)
assert((last-refs.nodes[1].CFrame.Position).Magnitude>=35.999 and n:GetAttribute("Available"))
ore(p,5) solve(p)
assert(C.load(d)>=total+5)
-- Antiteleporte: o depósito 20 fica do outro lado do pátio.
-- Logo após a coleta é impossível; caminhando por alguns segundos é aceito.
total=C.load(d)
advance(.22)
local farId=20
for idx,node in refs.nodes do
 if (node.CFrame.Position-refs.nodes[5].CFrame.Position).Magnitude>55 and node:GetAttribute("Available") then farId=idx break end
end
local far=ore(p,farId,true)
assert(far:GetAttribute("Available") and C.load(d)==total and outputs[p.Name].Notice:find("rápido"))
advance(10)
ore(p,farId)
assert(not far:GetAttribute("Available"))
solve(p)
assert(C.load(d)>total)
-- Com o aviso do cliente, o servidor só marca o tempo e não gira o Grip.
local before=tweened
send(p,"ShovelAnim")
advance(12)
assert(far:GetAttribute("Available"))
print("PASS | Aviso nativo de sucata com E, X e toque, alcance, reserva, recarga e interrupção")
ore(p,farId)
assert(shovel:GetAttribute("ServerAnim")==false)
solve(p)
assert(tweened==before)
print("antiteleporte e animação local OK")
local function viaPortal(dest)
 local door=w.SteelWorld:FindFirstChild("Portal_"..dest,true)
 local root=p.Character.HumanoidRootPart
 root.Position=door.CFrame.Position+r.Vector3.new(0,0,14)
 advance(.25)
 emit(door.ProximityPrompt,"Triggered",p)
 advance(.45)
 assert(zone[p.Name]~=dest,"Portal acionado de longe")
 root.Position=door.CFrame.Position
 advance(.25)
 emit(door.ProximityPrompt,"Triggered",p)
 advance(.45)
 assert(zone[p.Name]==dest)
end
send(p,"Travel","Shop") advance(.4)
assert(zone[p.Name]=="Yard")
viaPortal("Shop")
assert(zone[p.Name]=="Shop" and not p.Character:FindFirstChildOfClass("Tool"))
assert(not outputs[p.Name].Open and not outputs[p.Name].Station)
local entry=p.Character.HumanoidRootPart
for _,target in {refs.bench,refs.forge} do
 assert((entry.Position-target.Position).Magnitude>C.BenchRange+1)
 emit(target.ProximityPrompt,"Triggered",p)
 assert(not outputs[p.Name].Open)
end
entry.Position=refs.bench.Position+r.Vector3.new(0,0,5)
emit(refs.bench.ProximityPrompt,"Triggered",p)
assert(outputs[p.Name].Open=="Shop")
print("PASS | Entrada livre na oficina e abertura manual da montagem por proximidade")
local wallet=d.credits -- subir de nível durante a coleta já paga créditos
assert(wallet>=45 and C.count(d)>=C.Plans[2].cost and C.load(d)==0) -- a chegada guardou a mochila
send(p,"Craft",1,2)
assert(d.credits==wallet and d.bag.Head[2]==0)
local beforeStation=entry.Position
outputs[p.Name].Open=nil
send(p,"Station",1)
assert(not outputs[p.Name].Station and not outputs[p.Name].Open and entry.Position==beforeStation)
entry.Position=refs.forge.Position+r.Vector3.new(0,0,4)
emit(refs.forge.ProximityPrompt,"Triggered",p)
assert(outputs[p.Name].Open=="Shop")
send(p,"Craft",1,2)
assert(d.credits==wallet-C.Plans[2].price and d.bag.Head[2]==1)
send(p,"Equip",1,2)
assert(d.parts.Head==1)
send(p,"Rename","Sentinela",true)
assert(filters==0)
send(p,"Station",2)
assert(entry.Position==refs.forge.Position+r.Vector3.new(0,0,4))
entry.Position=refs.bench.Position+r.Vector3.new(0,0,4)
emit(refs.bench.ProximityPrompt,"Triggered",p)
send(p,"Rename","Sentinela",false)
assert(filters==0)
send(p,"Rename","Recusado",true)
assert(filters==1 and not d.hasName and not d.robotName)
advance(2.1)
send(p,"Rename","Sentinela",true)
advance(.2)
assert(d.hasName and d.robotName=="Sentinela" and not d.savedName and not d.receipts and filters==2)
send(p,"Equip",1,2)
assert(d.parts.Head==2)
send(p,"Customize","number",43)
assert(d.number==42)
assert(d.pose==1 and E.load({pose=99}).pose==1 and E.load({pose=1.5}).pose==1)
send(p,"Customize","pose",3)
send(p,"Customize","pose",7)
assert(d.pose==3 and C.fighter(d).pose==3)
viaPortal("Yard")
viaPortal("Shop")
assert(not w.SteelWorld:FindFirstChild("Portal_Arena",true) and not w.SteelWorld:FindFirstChild("Fila",true))
send(p,"Travel","Arena") advance(.4)
assert(zone[p.Name]=="Shop")
send(p,"Fight","NPC",1)
send(p,"Fight","Search")
send(p,"Fight","Campaign",4)
send(p,"Fight","Campaign",1.5)
assert(not outputs[p.Name].Battle)
send(p,"Fight","PvP")
assert(outputs[p.Name].Battle.kind=="Queue")
advance(46)
assert(not outputs[p.Name].start)
send(p,"Fight","CancelSearch")
assert(outputs[p.Name].Battle.kind=="Exit")
send(p,"Fight","Campaign",1)
send(p,"Travel","Yard")
assert(zone[p.Name]=="Shop")
local intro=outputs[p.Name].Battle
local start=outputs[p.Name].start
assert(intro.phase=="Intro" and start.a.pose==3 and start.b.pose==2 and not start.pvp)
assert(p.Character.HumanoidRootPart.Anchored)
send(p,"Fight","CancelSearch")
send(p,"Fight","Move","Special")
assert(outputs[p.Name].Battle==intro and intro.a.energy==100)
send(p,"Fight","Cancel")
assert(not p.Character.HumanoidRootPart.Anchored)
print("PASS | Fila sem bot por 46 s, recusa de atalhos antigos, repetição, cancelamento, nova busca e poses")
advance(15)
assert(n:GetAttribute("Available"))
viaPortal("Yard")
assert(p.Character:FindFirstChildOfClass("Tool"))
local other=player(123,"SameID")
-- A reserva ainda ativa é tentada de novo por 12 s antes da expulsão.
assert(not other:GetAttribute("Kicked"))
advance(13)
assert(other:GetAttribute("Kicked"))
emit(players,"PlayerRemoving",p) p.Parent=nil
assert(bank.p123.lock==nil and bank.p123.data.number==42)
local p2=player(123,"NewID")
assert(outputs[p2.Name].transfer==true)
print("PASS | Entrada comum e retorno da partida sem repetir o menu")
assert(profile[p2.Name].number==42 and profile[p2.Name].pose==3)
assert(bank.p123.lock~=nil)
advance(.1)
assert(profile[p2.Name].robotName=="Sentinela" and filters==3)
print("PASS | Nome na bancada, confirmação, filtro de difusão simulado, recibos privados e nova filtragem na entrada")
services.PrivateServerId="sala-simulada"
local p3=player(234,"Second")
assert(outputs[p3.Name].transfer==true)
services.PrivateServerId=""
for _,u in {p2,p3} do send(u,"Fight","PvP") end
assert(outputs[p2.Name].start.pvp and outputs[p3.Name].start.pvp)
send(p3,"Fight","Cancel")
assert(profile[p3.Name].elo==984 and profile[p2.Name].elo==1000)
for _,u in {p2,p3} do send(u,"Fight","Campaign",1) end
advance(2.51)
local function heartbeat()emit(services:GetService("RunService"),"Heartbeat")end
for _,u in {p2,p3} do
 assert(outputs[u.Name].start.b.name=="Caldeira" and not outputs[u.Name].start.pvp)
 assert(outputs[u.Name].Battle.phase=="Intro")
end
send(p3,"Fight","Cancel")
assert(not p3.Character.HumanoidRootPart.Anchored and p2.Character.HumanoidRootPart.Anchored)
advance(8.3) heartbeat()
assert(outputs[p2.Name].Battle.phase=="Count")
advance(2.4) heartbeat()
assert(outputs[p2.Name].Battle.phase=="Fight")
for i=1,800 do
 if not p2.Character.HumanoidRootPart.Anchored then break end
 local state=outputs[p2.Name].Battle
 -- Depois de uma queda, o piloto precisa se levantar antes de voltar a golpear.
 if state.phase=="End" and not state.final then
  send(p2,"Fight","Rise",{match=state.match,round=state.round})
 else
  send(p2,"Fight","Move","Right")
 end
 heartbeat()
end
assert(not p2.Character.HumanoidRootPart.Anchored)
assert(profile[p2.Name].trophies==7 and profile[p3.Name].trophies==0)
assert(outputs[p2.Name].Battle.won and zone[p2.Name]=="Yard")
print("PASS | Duas buscas independentes, pose persistida, contagem, luta e recompensa contra bot")
local gone=player(1201)
send(gone,"Fight","PvP")
emit(players,"PlayerRemoving",gone) gone.Parent=nil
local dead=player(1202)
send(dead,"Fight","PvP")
emit(dead.Character.Humanoid,"Died")
advance(3)
assert(not outputs[gone.Name].start and not outputs[dead.Name].start and outputs[dead.Name].Battle.kind=="Exit")
print("PASS | Morte e saída invalidam a busca")

-- Disputa de um monte e confirmação do passe enquanto o dono cava.
local a,b=player(301),player(302)
local da,db=profile[a.Name],profile[b.Name]
assert(da.canBuyPass and db.canBuyPass)
emit(market,"PromptGamePassPurchaseFinished",a,1235,true)
emit(market,"PromptGamePassPurchaseFinished",a,C.Pass,false)
assert(not da.pass and C.tier(da)==1)
advance(10) -- tempo de caminhar do spawn até o monte 4
walk(a,refs.nodes[4].CFrame.Position)
walk(b,refs.nodes[4].CFrame.Position)
ore(a,4)
ore(b,4)
advance(.4)
passOwners[a.UserId]=true
emit(market,"PromptGamePassPurchaseFinished",a,C.Pass,true)
assert(da.pass and not da.canBuyPass and C.tier(da)==2)
assert(a.Character:FindFirstChildOfClass("Tool"):GetAttribute("Tier")==1)
solve(a)
assert(C.load(da)>=5 and C.load(db)==0 and da.credits==45)
assert(a.Character:FindFirstChildOfClass("Tool"):GetAttribute("Tier")==2)
emit(players,"PlayerRemoving",a) a.Parent=nil
assert(not bank.p301.data.pass and bank.p301.data.shovel==1)
local back=player(301,"Volta")
assert(profile[back.Name].pass and back.Character:FindFirstChildOfClass("Tool"):GetAttribute("Tier")==2)
selling=false
local off=player(303)
assert(not profile[off.Name].canBuyPass)
print("PASS | Passe simulado, concorrência no monte e reentrada")
-- Dois jogadores chegam ao mesmo lote. Não há crédito antecipado a quem cavou.
local mine,runner=player(810),player(811)
local dm,dr=profile[mine.Name],profile[runner.Name]
advance(10)
E.digRoll=function(_,_,_,hit) assert(hit) return 5,6 end
ore(mine,10)
solve(mine)
local lot=w.SteelWorld.Yard:FindFirstChild("Achado",true)
assert(lot and not lot.ProximityPrompt.Enabled and C.load(dm)==0 and C.load(dr)==0)
assert(outputs[runner.Name].Notice:find("Lendário"))
local trigger=lot.ProximityPrompt
local callback=signals[trigger:GetDebugId().."Triggered"]
lot.Position=lot.CFrame.Position
callback(mine)
assert(C.load(dm)==0)
advance(C.Mining.unlock+.05)
assert(trigger.Enabled)
callback(runner)
assert(C.load(dr)==0) -- longe
walk(runner,lot.Position)
dr.carga[1]=31
callback(runner)
assert(dr.carga[5]==0 and lot.Parent)
dr.carga[1]=0
advance(.21)
callback(runner)
callback(mine)
assert(dr.carga[5]==6 and dm.carga[5]==0 and not w.SteelWorld.Yard:FindFirstChild("Achado",true))
advance(10)
ore(mine,8) solve(mine)
assert(w.SteelWorld.Yard:FindFirstChild("Achado",true))
local prize=w.SteelWorld.Yard:FindFirstChild("Achado",true)
local where=prize.CFrame.Position
advance(C.Respawn+.55)
assert(prize.Parent and prize.CFrame.Position==where and refs.nodes[8]:GetAttribute("Available"))
assert((refs.nodes[8].CFrame.Position-where).Magnitude>35.99)
advance(C.Mining.lifetime+.4)
assert(not w.SteelWorld.Yard:FindFirstChild("Achado",true) and dm.carga[5]==0)
E.digRoll=rawRoll
ore(mine,7)
advance(5.8)
assert(C.load(dm)==1 and dm.carga[1]==1)
print("PASS | Lote público, bloqueio inicial, distância, capacidade, coleta única, expiração e falha")

for level=2,5 do
 local u=player(940+level)
 local rec=profile[u.Name]
 emit(players,"PlayerRemoving",u) u.Parent=nil
 bank["p"..(940+level)].data.shovel=level
 u=player(940+level,"Pal"..level)
 rec=profile[u.Name]
 advance(12)
 ore(u,level)
 assert(outputs[u.Name].question.rounds==({3,3,3,2,1})[level])
 solve(u)
 assert(C.load(rec)>=5 or w.SteelWorld.Yard:FindFirstChild("Achado",true))
end
print("PASS | Escavações no servidor com as cinco pás")
-- Expansão no servidor real: estações, viagem, depósitos da região, evento, chefe e demonstração.
local function cmd(u,...) advance(1) send(u,...) advance(.1) end
local function place(u,part) advance(.3) u.Character.HumanoidRootPart.Position=part.CFrame.Position+r.Vector3.new(0,0,3) end
local function station(area,kind)
 for _,part in w:GetDescendants() do
  if part:IsA("BasePart") and part:GetAttribute("Estacao")==kind then
   local root=part
   while root.Parent and root.Name~=area and root.Name~="Regiao_"..area do root=root.Parent end
   if root.Name==area or root.Name=="Regiao_"..area then return part end
  end
 end
 error("Sem estação "..kind.." em "..area)
end
local t=player(1500)
local td=profile[t.Name]
advance(10)
td.carga[1]=9
t.Character.HumanoidRootPart.Position=r.Vector3.new(0,3,20)
cmd(t,"SellBag")
assert(td.carga[1]==9 and outputs[t.Name].Notice:find("sucateiro"),"Venda da mochila longe do sucateiro")
place(t,station("Yard","Vendor"))
local cash=td.credits
cmd(t,"SellBag")
assert(C.load(td)==0 and td.credits==cash+C.sale(td,1,9))
td.carga[2]=4
place(t,station("Yard","Depot"))
cmd(t,"Deposit")
assert(C.load(td)==0 and td.scrap[2]==4)
t.Character.HumanoidRootPart.Position=r.Vector3.new(0,3,20)
cmd(t,"Travel","Fabrica")
assert(zone[t.Name]=="Yard","Viagem sem o terminal")
place(t,station("Yard","Terminal"))
cmd(t,"Travel","Fabrica")
advance(.4)
assert(zone[t.Name]=="Yard" and outputs[t.Name].Notice:find("26"),"Região sem requisito")
-- Nível e cinturão chegam pelo perfil gravado, como numa sessão anterior.
emit(players,"PlayerRemoving",t) t.Parent=nil
local kept=bank.p1500.data
assert(kept.scrap[2]==4 and kept.credits==td.credits)
kept.xp,kept.levelPaid,kept.firsts[C.Circuit[1].last]=X.TotalXP[26],26,true
t=player(1500,"Viajante")
td=profile[t.Name]
advance(10)
place(t,station("Yard","Terminal"))
cmd(t,"Travel","Fabrica")
advance(.4)
assert(zone[t.Name]=="Fabrica" and td.regions.Fabrica)
local plant
for _,folder in w:GetDescendants() do if folder.Name=="Depositos" and folder.Parent.Name~="Yard" then plant=folder break end end
assert(plant,"Sem depósitos na Fábrica")
advance(12)
local dug
for _,model in plant:GetChildren() do
 local node=model.PrimaryPart
 if node and node:GetAttribute("Available") then dug=node break end
end
local prompts=0
for _,part in dug:GetChildren() do if part:IsA("ProximityPrompt") then prompts+=1 end end
assert(prompts==1,"Avisos duplicados na pilha da região")
dug.Position=dug.CFrame.Position
walk(t,dug.Position)
local hold=td.xp
emit(dug.ProximityPrompt,"Triggered",t)
assert(outputs[t.Name].question,"Escavação na Fábrica")
solve(t)
assert(C.load(td)>=C.Mining.first+X.Regions.Fabrica.qty and td.xp>hold and td.counts.dig==1)
print("PASS | Venda e depósito só no posto, viagem por nível e campeão, coleta na Fábrica Abandonada")
-- Comandos desconhecidos e abusivos não mudam o perfil.
cash=td.credits
local load=C.load(td)
for _,args in {{"SellBag",-1},{"Travel",{}},{"Travel","Militar"},{"Claim","m9"},{"PetCapsule"},{"PetCraft","Titanico"},{"PetNode","1",1},{"Demo","Enter"},{"Demo","Resources"},{"Ascend",true},{"Upgrade",10},{"UpgradeStorage",8},{"Nada"}} do cmd(t,table.unpack(args)) end
assert(td.credits==cash and C.load(td)==load and td.gen==1 and td.shovel==1 and td.storage==1 and next(td.pets)==nil and not td.demo and zone[t.Name]=="Fabrica")
-- Demonstração: perfil temporário no Studio, real intocado e devolvido ao sair.
studio=true
cmd(t,"Demo","Enter")
assert(td.demo and td.credits==45 and zone[t.Name]=="Yard","Perfil de demonstração separado")
cmd(t,"Demo","Resources")
assert(td.credits==45+20000)
emit(players,"PlayerRemoving",t) t.Parent=nil
studio=false
assert(bank.p1500.data.credits==cash and C.load(bank.p1500.data)==load and not bank.p1500.data.demo and bank.p1500.lock==nil)
print("PASS | Comandos abusivos recusados e demonstração que nunca grava no perfil real")
signals.close()
assert(bank.p123.lock==nil and bank.p234.lock==nil)
print('PASS')



