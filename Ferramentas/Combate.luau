-- Ritmo simulado. O piloto persegue o rival e alterna socos. Sem bônus únicos.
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
local d,pl=E.load(),{Parent=players}
F.init({FireClient=function(_,p,cmd,msg)
 if msg.kind=="State" then state=msg end
 if msg.kind=="Result" then result=msg end
end},{available=function()return true end,locked=function()return false end,
 fighter=function()return C.fighter(d)end,unlocked=function()return true end,
 campaign=function(_,i,winner,_,active)
  if winner and (winner==1 or active) then return E.reward(d,winner==1,i,false) end
 end})
local total=0
for i,foe in ipairs(C.Foes) do
 d=E.load()
 -- Equipamento esperado ao chegar em cada rival: qualidade do rival na primeira liga, lendária depois.
 local league=C.circuit(i)
 for _,s in ipairs(C.Slots) do d.parts[s.key]=league==1 and math.min(4,foe.tier) or 5 end
 if league>1 then
  for _,arm in {"LeftArm","RightArm"} do d.models[arm]="Marreta" end
  for _,leg in {"LeftLeg","RightLeg"} do d.models[leg]="Industrial" end
  d.models.Torso,d.models.Head,d.models.Core="Fortaleza","Sentinela","Termico"
 end
 d.firsts[i]=true
 local start,won,cash,rare=clock,0,d.credits,d.scrap[3]
 local n=i<=4 and 16 or 10
 total+=n
 for trial=1,n do
  result=nil
  F.handle(pl,"Campaign",i)
  local t=clock
  while not result do
   clock+=.10
   assert(clock-t<C.Combat.limit+120)
   tick()
   if state.phase=="End" and not state.final then
    F.handle(pl,"Rise",{match=state.match,round=state.round})
   end
   if result or state.phase~="Fight" then continue end
   local v=(state.b.pos-state.a.pos).Unit
   F.handle(pl,"Drive",{x=v.X,z=v.Z,round=state.round,match=state.match})
   if state.a.finish<=clock then
    F.handle(pl,"Move",math.random()<.5 and "Left" or "Right")
   end
  end
  if result.won then won+=1 end
  clock+=6
 end
 local minutes=(clock-start)/60
 local earnings=d.credits-cash+(d.scrap[3]-rare)*C.Rarities[3].value
 -- As cinco ligas usam as dez ferramentas, duas por liga.
 local shovel=league==1 and i or math.min(#C.Tools,league*2-(i<(C.Circuit[league].first+C.Circuit[league].last)/2 and 1 or 0))
 local tool=C.Tools[shovel]
 local value=0
 d.shovel=shovel d.scrap={0,0,0,0,0} d.carga={0,0,0,0,0} d.dug=true
 for _=1,600 do
  local tier,count=E.digRoll(d,math.random()<C.VeinChance,rng,true)
  value+=C.Rarities[tier].value*count
 end
 local rate=value/600*60/(tool.time*tool.rounds+C.Mining.lead+C.Mining.settle+6)
 print(string.format("%s | %d/%d vitórias | %.1f CR/min em dinheiro, %.1f com venda | mineração %.1f CR/min",foe.name,won,n,
  (d.credits-cash)/minutes,earnings/minutes,rate))
end
print("PASS | "..total.." lutas contra os 31 rivais. Simulação com 6 s entre atividades, vendas integrais e escavações perfeitas.")
