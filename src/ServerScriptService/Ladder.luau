-- Cálculo sem chamadas de rede. Cada partida é decidida uma vez por Fight.
local C=require(game.ReplicatedStorage.Steel.Config)
local P=C.PvP
local L={}
function L.ticket(p,d,now,mode)
 local gear=0
 for _,slot in ipairs(C.Slots) do
  gear+=d.parts[slot.key]
  if C.model(d,slot.key)~="Base" then gear+=C.PvP.modelWeight end
 end
 return {uid=p.UserId,elo=d.elo,gear=gear/#C.Slots,since=now,mode=mode or "Ranked",demo=d.demo==true}
end
function L.distance(a,b,now)
 if a.uid==b.uid or (a.mode or "Ranked")~=(b.mode or "Ranked") or (a.demo==true)~=(b.demo==true) then return end
 local gap=math.abs(a.elo-b.elo)
 local gear=math.abs(a.gear-b.gear)
 -- Casual: peças niveladas e sem pontos. O Elo só ordena os candidatos.
 if a.mode=="Casual" then return gap end
 local wait=math.max(0,now-math.max(a.since,b.since))
 if gap>math.min(P.maxGap,P.gap+wait*P.widen) or gear>P.gearGap then return end
 return gap+gear*P.gap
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
