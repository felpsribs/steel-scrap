-- Combate real com dois jogadores simulados por partida. Aproximação, recuo e guarda.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local env=table.clone(r)
local players,modules={},{}
local clock,tick,state,result=0
env.game={ReplicatedStorage={Steel={Config="Config",Ring="Ring"}},GetService=function(_,name)
 if name=="Players" then return players end
 return {Heartbeat={Connect=function(_,fn) tick=fn end}}
end}
env.require=function(k) return assert(modules[k]) end
env.workspace={GetServerTimeNow=function() return clock end}
math.randomseed(301)
local rng={NextInteger=function(_,a,b)return math.random(a,b)end,
 NextNumber=function(_,a,b) return (a or 0)+math.random()*((b or 1)-(a or 0)) end}
env.Random={new=function()return rng end}
local function mod(name)
 local shared=name=="Ring" or name=="Config"
 local src=fs.readFile("src/"..(shared and "ReplicatedStorage/Steel/" or "ServerScriptService/")..name..".luau")
 modules[name]=luau.load(src,{debugName=name,environment=env})()
 return modules[name]
end
local C=mod("Config")
mod("Ring")
local E,F=mod("Economy"),mod("Fight")
local a,b={Parent=players},{Parent=players}
local viewer,watchPacket,watched={Parent=players}
local impacts={}
F.init({FireClient=function(_,p,cmd,msg)
 if p==viewer then
  if msg.kind=="Start" then assert(msg.watching) watched=msg.match end
  watchPacket=msg
 end
 if p~=a then return end
 if msg.kind=="State" then
  state=msg
  for _,fx in ipairs(msg.effects or {}) do table.insert(impacts,fx) end
 elseif msg.kind=="Result" then result=msg end
end},{available=function()return true end,locked=function()return false end,
 fighter=function(p) return C.fighter(p.d) end,ranked=function()return {}end,notice=function()end})
local function frame(dt)
 clock+=dt
 tick()
end
local function begin(x,y)
 impacts={} result=nil
 for _,p in {a,b} do
  p.d=E.load()
  local id=p==a and x or y
  for _,k in {"LeftArm","RightArm"} do p.d.models[k]=id end
 end
 local ta,tb={},{}
 assert(F.await(a,ta) and F.await(b,tb) and F.pair(a,b,ta,tb))
 frame(9) frame(2.4)
 assert(state.phase=="Fight")
end
local spawn=C.Ring.spawn
C.Ring.spawn=3.25
begin("Base","Base")
F.handle(viewer,"Watch")
assert(watched==state.match and F.busy(viewer) and watchPacket==state)
local pose={match=state.match,round=state.round,id=5}
F.handle(a,"Emote",pose)
assert(not state.a.emote)
pose.id=4
F.handle(viewer,"Emote",pose)
F.handle(viewer,"Move","Left")
assert(not state.a.emote and state.a.action=="Idle")
F.handle(a,"Emote",pose)
assert(watchPacket.a.emote==4 and state.a.emoteAt==clock)
pose.id=1
F.handle(a,"Emote",pose)
assert(state.a.emote==4)
F.handle(a,"Guard",true)
assert(not watchPacket.a.emote and state.a.action=="Block")
F.handle(viewer,"Cancel")
assert(watchPacket.kind=="Exit" and not F.busy(viewer) and F.busy(a))
F.remove(a)
print("PASS | Emote, interrupção pela guarda, espectador sem comandos ou W.O.")

for _,side in {"Left","Right"} do
 for _,id in {"Marreta","Broca","Pistao","Escudo"} do
  begin(id,"Base")
  local rule=C.Models[id].skill
  F.handle(a,"Move",side.."Skill")
  assert(state.a.action=="Idle")
  F.handle(a,"Wind",side) frame(.46)
  F.handle(a,"Move",side.."Skill")
  assert(state.a.action==side.."Skill" and state.a.energy==100-rule.cost)
  frame(1.5)
  assert(#impacts==(rule.pulses and #rule.pulses or 1))
  if id=="Marreta" then assert((state.b.pos-state.a.pos).Magnitude>9) end
  for _,fx in ipairs(impacts) do assert(fx.damage>0 and fx.weapon==id) end
  F.remove(a)
 end
end
begin("Broca","Base")
F.handle(a,"Wind","Left") frame(.46)
F.handle(a,"Move","LeftSkill")
frame(.40)
assert(#impacts==1)
F.handle(b,"Move","Dodge")
frame(.57)
assert(#impacts==4 and impacts[2].result=="Dodge")
F.remove(a)
print("PASS | Habilidades dos dois lados, energia, pulsos sob atraso, recuo e esquiva no meio da perfuração")
-- Mesma posição de sparring para isolar as janelas dos golpes.
begin("Base","Base")
F.handle(a,"Move","Special")
assert(state.a.action=="Idle" and state.a.meter==0)
frame(.1)
F.handle(b,"Move","Right")
F.handle(a,"Move","Left")
frame(.19)
assert(#impacts==1 and impacts[1].counter and state.b.action=="Stunned")
frame(.10)
F.handle(a,"Move","Left")
frame(.08)
assert(state.a.chain==2 and state.a.hand=="Right")
frame(.5)
assert(#impacts==2 and state.a.hp==120 and state.b.recover>0)
F.remove(a)

begin("Base","Base")
F.handle(a,"Move","Right")
frame(.32)
F.handle(b,"Guard",true)
assert(state.b.action=="Block")
F.handle(b,"Move","Dodge")
frame(.08)
assert(impacts[1].perfect and state.b.opening>clock and state.b.hp==120)
assert((state.b.pos-state.a.pos).Magnitude>7)
F.remove(a)

begin("Base","Base")
F.handle(b,"Guard",true)
for j=1,3 do
 F.handle(a,"Move","Right")
 for k=1,8 do
  F.handle(b,"Drive",{x=0,z=0,match=state.match,round=1})
  frame(.10)
 end
 if j<3 then assert(state.b.hp==120 and state.b.guard==100-37*j) end
end
assert(impacts[3].result=="Break" and state.b.action=="Broken" and state.b.guard==0)
frame(1)
assert(state.b.guard>=50)
F.remove(a)

begin("Base","Base")
local function drive()
 local dir=(state.b.pos-state.a.pos).Unit
 F.handle(a,"Drive",{x=dir.X,z=dir.Z,match=state.match,round=state.round})
end
-- O perdedor reinicia com vida cheia, o outro conserva os danos.
F.handle(b,"Move","Right")
frame(.85)
local health=state.a.hp
assert(health<120)
local burned,super=false,false
for round=1,3 do
 for j=1,500 do
  if state.phase=="End" then break end
  drive()
  if state.a.action=="Exhausted" then burned=true end
  if state.a.finish<=clock and (state.b.pos-state.a.pos).Magnitude<6.9 then
   if state.a.meter>=100 and not super then
    F.handle(a,"Move","Special")
    frame(.7)
    assert(state.phase=="Ultimate" and state.movie==1 and state.a.meter==0)
    local before=state.b.hp
    F.handle(b,"Move","Left")
    frame(C.Combat.movie-.1)
    assert(state.phase=="Ultimate" and state.b.hp==before)
    frame(.11)
    assert(state.b.hp==math.max(0,before-math.round(120*C.Cores.Base.damage)))
    super=true
   else F.handle(a,"Move","Left") end
  end
  frame(.06)
 end
 assert(state.phase=="End" and state.b.hp==0 and state.a.wins==round)
 local meter=state.a.meter
 if round<3 then
  assert(not state.final and state.decision=="DOWN!")
  local token={match=state.match,round=round}
  local required=round==1 and 12 or 20
  assert(state.b.required==nil and state.b.taps==nil and state.untilTime-state.riseAt==10)
  F.handle(b,"Rise",token)
  assert(state.b.recovery==0)
  frame(C.Combat.fallTime+.01)
  F.handle(b,"Rise",{match=state.match,round=round-1})
  F.handle(a,"Rise",token)
  assert(state.b.recovery==0 and not state.a.recovery)
  for i=1,required do
   F.handle(b,"Rise",token)
   F.handle(b,"Rise",token)
   assert(state.b.recovery==i/required)
   frame(.18)
  end
  assert(state.phase=="End" and state.b.rising)
  frame(C.Combat.riseTime)
  assert(state.phase=="Fight" and state.a.meter==meter and state.b.hp==120 and state.a.hp==health)
 else
  assert(state.final)
  frame(C.Combat.finish+.1)
  assert(result.won)
 end
end
assert(super and burned)
-- Perder a primeira contagem encerra a partida antes da terceira queda.
begin("Base","Base")
for i=1,500 do
 if state.phase=="End" then break end
 drive()
 if state.a.finish<=clock then F.handle(a,"Move","Left") end
 frame(.06)
end
assert(state.b.recovery==0)
F.handle(viewer,"Watch")
assert(watchPacket.riseAt==state.riseAt and watchPacket.b.recovery==0)
for i=1,10 do
 local t=state.riseAt+i-.99
 assert(C.knockdownCount(watchPacket,2,true,t)==tostring(i))
 assert(C.knockdownCount(state,1,false,t)==tostring(i))
 assert(C.knockdownCount(state,2,false,t)=="")
end
frame(C.Combat.fallTime+C.Combat.riseWindow+.1)
assert(state.final and state.winner==1 and state.decision=="K.O.!")
frame(C.Combat.finish+.1)
assert(result.won and watchPacket.kind=="Exit" and not F.busy(viewer))
print("PASS | Levantar com 12 e 20 toques, limites por tempo, partida e queda, derrota por contagem")
print("PASS | Jab alternado, contra-ataque, esquiva perfeita, quebra, exaustão, suprema e três quedas")
-- Os dois pilotos usam a mesma estratégia. Inverter os lados reduz o viés da ordem.
C.Ring.spawn=spawn
local style=1
local function process(p,mine,other)
 local v=(other.pos-mine.pos).Unit
 local distance=(other.pos-mine.pos).Magnitude
 local reach=C.move(p.d,"Left").reach
 local dir=style==1 and v*(distance>reach-.20 and 1 or (distance<reach-.67 and -.55 or 0)) or v
 if style==3 and other.action~="Idle" and mine.action=="Idle" and mine.energy>20 and math.random()<.24 then
  F.handle(p,"Guard",true)
  p.block=clock+.45
 end
 if p.block and clock>=p.block then F.handle(p,"Guard",false) p.block=nil end
 F.handle(p,"Drive",{x=dir.X,z=dir.Z,round=state.round,match=state.match})
 if p.charge then
  if p.charge.at<=clock then F.handle(p,"Move",p.charge.hand.."Skill") p.charge=nil end
  return
 end
 if mine.finish>clock or distance>reach+.15 or math.random()<.19 then return end
 local hand=math.random()<.5 and "Left" or "Right"
 if mine.energy>=38 and math.random()<.25 then
  F.handle(p,"Wind",hand) p.charge={at=clock+.46,hand=hand}
 elseif other.action~="Idle" and math.random()<.17 then F.handle(p,"Move","Dodge")
 else F.handle(p,"Move",hand) end
end
local n=0
local ids={"Marreta","Broca","Pistao","Escudo","Base"}
local score={}
for i,x in ipairs(ids) do
 for j=i+1,#ids do
  local y=ids[j]
  local wins,draws=0,0
  for k=1,36 do
   style=math.ceil(k/12)
   local swap=k%2==0
   begin(swap and y or x,swap and x or y)
   a.charge,b.charge,a.block,b.block=nil,nil,nil,nil
   local start=clock
   while not result do
    frame(.1)
    assert(clock-start<C.Combat.limit+90)
    if state.phase=="End" and not state.final then
     for _,p in {a,b} do F.handle(p,"Rise",{match=state.match,round=state.round}) end
    end
    if result or state.phase~="Fight" then a.charge,b.charge=nil,nil continue end
    process(a,state.a,state.b)
    process(b,state.b,state.a)
   end
   if result.draw then draws+=1 elseif result.won~=swap then wins+=1 end
   n+=1
  end
  score[x]=(score[x] or 0)+wins+draws/2
  score[y]=(score[y] or 0)+36-wins-draws/2
  print(string.format("%s × %s | %d a %d, %d empates",x,y,wins,36-wins-draws,draws))
 end
end
for _,id in ids do
 local rate=score[id]/(36*(#ids-1))
 print(string.format("%s | %.0f%% das vitórias",id,rate*100))
 assert(rate>.30 and rate<.68,"Braço dominante ou inútil: "..id)
end
print("PASS |",n,"duelos simulados entre pares de braços. Sem jogadores humanos.")
