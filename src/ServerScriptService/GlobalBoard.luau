-- Projeção do perfil confirmado. A revisão evita que uma gravação atrasada
-- substitua um resultado mais novo depois da troca de servidor.
local C=require(game.ReplicatedStorage.Steel.Config)
local DS=game:GetService("DataStoreService")
local Players=game:GetService("Players")
local studio=game:GetService("RunService"):IsStudio()
local B={}
local factor=100000000
local store,cache,loading,expires=nil,nil,false,0
local confirmed={}
local function board()
 store=store or DS:GetOrderedDataStore("SteelScrap_PvP_1")
 return store
end
function B.publish(uid,d)
 local revision=d.pvpWins+d.pvpLosses
 if studio or uid<=0 or revision==0 or (confirmed[uid] or 0)>=revision then return end
 local score=d.elo*factor+revision
 for i=1,3 do
  local ok=pcall(function()
   board():UpdateAsync(tostring(uid),function(old)
    if old and old%factor>=revision then return nil end
    return score
   end)
  end)
  if ok then confirmed[uid]=math.max(confirmed[uid] or 0,revision) return end
  task.wait(i*2)
 end
 warn("[PvP] Ranking pendente. Nova tentativa ao salvar ou entrar.",uid)
end
function B.get()
 if studio then return {message="Ranking global disponível no jogo publicado."} end
 if os.clock()<expires then return cache end
 if loading then return cache or {message="Atualizando o ranking. Tente em instantes."} end
 loading=true
 local ok,list=pcall(function()
  local rows={}
  for _,v in ipairs(board():GetSortedAsync(false,C.PvP.top):GetCurrentPage()) do
   local found,name=pcall(function() return Players:GetNameFromUserIdAsync(tonumber(v.key)) end)
   table.insert(rows,{name=found and name or "Piloto "..v.key,points=math.floor(v.value/factor)})
  end
  return rows
 end)
 loading=false
 cache=ok and list or cache or {message="Ranking indisponível. Tente novamente."}
 expires=os.clock()+(ok and C.PvP.cache or 10)
 return cache
end
return B
