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
local impacts={}
F.init({FireClient=function(_,p,cmd,msg)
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
for _,side in {"Left","Right"} do
 for _,id in {"Marreta","Broca","Pistao"} do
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
    assert(state.b.hp==math.max(0,before-math.round(120*C.Combat.ultimateDamage)))
    super=true
   else F.handle(a,"Move","Left") end
  end
  frame(.06)
 end
 assert(state.phase=="End" and state.b.hp==0 and state.a.wins==round)
 local meter=state.a.meter
 if round<3 then
  assert(not state.final and state.decision=="DOWN!")
  frame(C.Combat.down+.1)
  assert(state.phase=="Fight" and state.a.meter==meter and state.b.hp==120 and state.a.hp==health)
 else
  assert(state.final)
  frame(C.Combat.finish+.1)
  assert(result.won)
 end
end
assert(super and burned)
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
local ids={"Marreta","Broca","Pistao","Base"}
for i,x in ipairs(ids) do
 for j=i+1,#ids do
  local y=ids[j]
  local wins,draws=0,0
  for k=1,48 do
   style=math.ceil(k/16)
   local swap=k%2==0
   begin(swap and y or x,swap and x or y)
   a.charge,b.charge,a.block,b.block=nil,nil,nil,nil
   local start=clock
   while not result do
    frame(.1)
    assert(clock-start<C.Combat.limit+90)
    if result or state.phase~="Fight" then a.charge,b.charge=nil,nil continue end
    process(a,state.a,state.b)
    process(b,state.b,state.a)
   end
   if result.draw then draws+=1 elseif result.won~=swap then wins+=1 end
   n+=1
  end
  print(string.format("%s × %s | %d a %d, %d empates",x,y,wins,48-wins-draws,draws))
 end
end
print("PASS |",n,"duelos simulados entre pares de braços. Sem jogadores humanos.")
