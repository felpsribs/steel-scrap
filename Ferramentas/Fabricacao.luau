-- Usa os módulos reais. Só o contêiner Roblox e o carregamento são simulados.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local function load(path,env)
 return luau.load(fs.readFile("src/"..path..".luau"),{environment=env or r,debugName=path})()
end
local C=load("ReplicatedStorage/Steel/Config")
local Robot=load("ReplicatedStorage/Steel/Robot")
local E=load("ServerScriptService/Economy",{game={ReplicatedStorage={Steel={Config="Config"}}},require=function()return C end})
local d=E.load()
assert(d.credits==45 and d.version==1 and C.count(d)==0)
for tier,recipe in ipairs(C.Plans) do
 if tier==1 then continue end
 local trial=E.load({credits=recipe.price,scrap={1,1,1,1,recipe.cost}})
 local use=C.scrapUse(trial,recipe.cost)
 local old=table.clone(trial.scrap)
 assert(E.act(trial,"Craft",1,tier) and trial.credits==0)
 for i=1,5 do
  assert(use[i]==(i<5 and 1 or recipe.cost-4) and trial.scrap[i]==old[i]-use[i])
 end
end
print("PASS | Quantidades previstas por material iguais ao débito nos quatro projetos de qualidade")
local stats=C.stats(d)
assert(stats.hp==120 and stats.damage==12 and stats.defense==5 and stats.speed==10 and stats.energy==100)
for _,s in ipairs(C.Slots) do
 assert(d.parts[s.key]==1 and d.bag[s.key][1]==1 and C.model(d,s.key)=="Base")
end
for _,k in {"Left","Right","LeftSkill","RightSkill"} do assert(C.move(d,k)==C.Moves[k]) end
local original=E.load({version=1,credits=2157,parts={LeftArm=4},bag={LeftArm={1,0,0,1,0}},firsts={true,true},elo=1289,
 models={RightArm="Marreta"},forged={LeftArm={Blindada=true}}})
assert(original.parts.LeftArm==4 and original.models.RightArm=="Base" and not original.forged.LeftArm.Blindada)
assert(not E.act(original,"MountModel",3,"Blindada") and not E.act(original,"ForgeModel",1,"Broca"))
assert(not E.act(original,"MountModel",3,"Broca"))
assert(not E.act(original,"ForgeModel",3,"Base"))
local bought=0
for idx=1,#C.Slots do
 local key=C.Slots[idx].key
 for _,id in ipairs(C.Catalog[C.kind(key)]) do
  if id=="Base" then continue end
  local item=C.Models[id]
  original.scrap={0,0,0,0,0}
  original.credits=item.price
  if item.league then
   -- Projeto de liga: sem o cinturão, nem com todos os recursos.
   local last=C.Circuit[item.league].last
   original.firsts[last]=false
   original.scrap,original.materials={99,99,99,0,0},{99,99,99,99}
   assert(not E.act(original,"ForgeModel",idx,id) and C.count(original)==297)
   original.scrap,original.materials,original.firsts[last]={0,0,0,0,0},{0,0,0,0},true
  end
  for t,n in ipairs(item.extra or {}) do original.materials[t]=n end
  assert(not E.act(original,"ForgeModel",idx,id) and original.credits==item.price)
  for t,n in ipairs(item.materials) do original.scrap[t]=n end
  local total=C.count(original)
  original.credits-=1
  assert(not E.act(original,"ForgeModel",idx,id) and C.count(original)==total)
  original.credits+=1
  assert(E.act(original,"ForgeModel",idx,id))
  for _,n in original.materials do assert(n==0) end
  assert(C.count(original)==0 and original.credits==0 and C.model(original,key)~=id)
  if idx==3 or idx==5 then assert(not E.act(original,"MountModel",idx+1,id)) end
  original.scrap={14,4,2,0,0}
  original.credits=300
  assert(not E.act(original,"ForgeModel",idx,id))
  assert(C.count(original)==20 and original.credits==300)
  assert(E.act(original,"MountModel",idx,id))
  original=E.load(original)
  assert(original.models[key]==id and original.parts.LeftArm==4 and original.elo==1289 and original.firsts[2])
  bought+=1
 end
end
assert(bought==2*(#C.Catalog.Arm+#C.Catalog.Leg-2)+#C.Catalog.Head+#C.Catalog.Torso+#C.Catalog.Core-3)
for i,slot in C.Slots do
 local kind=C.kind(slot.key)
 for _,id in (kind and C.Catalog[kind] or {"Base"}) do
  local spec=C.fighter(original).spec
  if kind then spec.models[slot.key]=id end
  local model,radius=Robot.piece(nil,spec,slot.key)
  assert(model.Name==slot.key and radius>0 and radius<9 and #model:GetChildren()>3,slot.key)
  for _,part in model:GetDescendants() do
   assert(part:IsA("BasePart") and part.Anchored and part.Transparency<1 and part.CFrame.Position.Magnitude<=radius)
  end
  model:Destroy()
 end
end
print("PASS | Vistas isoladas, sem outros encaixes, nos conjuntos do catálogo")
local n=0
local rotary={Broca=true,Marreta=true,Pistao=true} -- só estas têm peça móvel no punho
for _,a in ipairs(C.Catalog.Arm) do
 for _,b in ipairs(C.Catalog.Arm) do
  assert(E.act(original,"MountModel",3,a) and E.act(original,"MountModel",4,b))
  for style=1,4 do
   original.robot=({"Rebite","Centuriao","Bastiao","Shogun"})[style]
   local leg=C.Catalog.Leg[style]
   assert(E.act(original,"MountModel",5,leg))
   assert(E.act(original,"MountModel",6,C.Catalog.Leg[5-style]))
   local spec=C.fighter(original).spec
   local robot=Robot.build(nil,r.CFrame.identity,spec)
   for _,action in {"Preview","Left","Right","LeftSkill","RightSkill","Special","Block","KO"} do
    for j=0,12 do Robot.pose(robot,action,j/12,j/12) end
    for _,part in robot:GetDescendants() do
     if part:IsA("Motor6D") then assert(part.C0.Position.Magnitude<50) end
    end
   end
   for _,side in {"Left","Right"} do
    local arm=robot:FindFirstChild(side.."Arm")
    assert(arm:FindFirstChild("Impacto",true))
    assert((arm:FindFirstChild("Ferramenta",true)~=nil)==(rotary[C.model(spec,side.."Arm")]==true))
   end
   robot:Destroy()
   n+=1
  end
 end
end
print("PASS | Kit original, migração v1, "..bought.." receitas, rejeição de repetição e",n,"montagens 3D em oito poses")
