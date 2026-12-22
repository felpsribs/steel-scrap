-- Cálculo sem chamadas de rede. Cada partida é decidida uma vez por Fight.
local C=require(game.ReplicatedStorage.Steel.Config)
local P=C.PvP
local L={}
function L.ticket(p,d,now)
 local gear=0
 for _,slot in ipairs(C.Slots) do
  gear+=d.parts[slot.key]
  if C.model(d,slot.key)~="Base" then gear+=C.PvP.modelWeight end
 end
 local stats=C.stats(d)
 local arms=(P.armWeight[C.model(d,"LeftArm")]+P.armWeight[C.model(d,"RightArm")])/2
 return {uid=p.UserId,elo=d.elo,gear=gear/#C.Slots,since=now,
  attack=stats.damage*arms/math.max(.01,C.duration(stats,{time=1})),
  durability=stats.hp/(1-stats.defense/100),speed=stats.speed}
end
local function within(a,b,ratio)
 return a and b and math.max(a,b)<=math.min(a,b)*ratio
end
-- Os limites físicos não aumentam com o tempo. Também valem na sala de destino.
function L.compatible(a,b)
 return a.uid~=b.uid and math.abs(a.elo-b.elo)<=P.maxGap and math.abs(a.gear-b.gear)<=P.gearGap
  and within(a.attack,b.attack,P.attackRatio) and within(a.durability,b.durability,P.durabilityRatio)
  and within(a.speed,b.speed,P.speedRatio)
end
function L.distance(a,b,now)
 if not L.compatible(a,b) then return end
 local gap=math.abs(a.elo-b.elo)
 local gear=math.abs(a.gear-b.gear)
 local wait=math.max(0,now-math.max(a.since,b.since))
 if gap>math.min(P.maxGap,P.gap+wait*P.widen) then return end
 local strength=math.abs(math.log(a.attack/b.attack))+math.abs(math.log(a.durability/b.durability))
 return gap+(gear+strength)*P.gap
end
local function recent(d,uid,now)
 return now-(d.recent["u"..uid] or -math.huge)<P.rematch
end
function L.settle(a,b,uidA,uidB,winner,quit,active,now)
 local result={{change=0},{change=0}}
 if not winner then return result end
 local repeated=recent(a,uidB,now) or recent(b,uidA,now)
 local valid=active and not repeated
 local expected=1/(1+10^((b.elo-a.elo)/P.divisor))
 local amount=math.max(1,math.round(P.k*(winner==1 and 1-expected or expected)))
 for i,d in ipairs({a,b}) do
  local won=winner==i
  local rec=result[i]
  rec.paid=valid and (won or not quit)
  if valid or (not won and quit) then
   local before=d.elo
   d.elo=math.clamp(before+(won and amount or -amount),P.floor,P.ceiling)
   rec.change=d.elo-before
   if won then d.pvpWins+=1 else d.pvpLosses+=1 end
   d.recent["u"..(i==1 and uidB or uidA)]=now
  else
   rec.reason=repeated and "Dupla repetida. Sem pontos ou prêmio." or "Pouca participação. Sem pontos ou prêmio."
  end
 end
 return result
end
return L
