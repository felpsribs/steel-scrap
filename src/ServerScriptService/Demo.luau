-- Steel Scrap | Perfil temporário para apresentação. Nunca é gravado e nunca toca no perfil real.
local C=require(game.ReplicatedStorage.Steel.Config)
local X=require(game.ReplicatedStorage.Steel.Expansao)
local E=require(script.Parent.Economy)
local J=require(script.Parent.Jornada)
local B=require(script.Parent.Bots)
local Run=game:GetService("RunService")
local D={}
-- Studio sempre pode. Fora dele: chave ligada, servidor privado de um dono e conta listada.
function D.allowed(p)
	if Run:IsStudio() then return true end
	return X.Demo.enabled==true and game.PrivateServerId~="" and game.PrivateServerOwnerId>0
		and table.find(X.Demo.users,p.UserId)~=nil
end
function D.fresh()
	local d=E.load()
	d.online,d.demo=false,true
	J.refresh(d)
	return d
end
local function robot(d,id,models,tier,paint)
	local r=d.robot==id and d or d.garage[id]
	if not r then r=C.starter(id) d.garage[id]=r end
	r.paint=paint
	for _,slot in C.Slots do
		r.bag[slot.key][tier]=1
		r.parts[slot.key]=tier
	end
	for key,model in models do r.forged[key][model]=true r.models[key]=model end
end
local actions={}
function actions.Resources(d)
	d.credits=math.min(1e9,d.credits+20000)
	for i,n in {200,150,80,40,15} do d.scrap[i]+=n end
	for i in C.Materials do d.materials[i]+=30 end
	d.capsules+=5
	return "Recursos de demonstração entregues."
end
function actions.XP(d)
	local level=math.min(X.MaxLevel,X.level(d.xp)+25)
	d.xp=math.max(d.xp,X.TotalXP[level])
	local _,text=J.xp(d,0)
	return text or "Nível máximo."
end
function actions.Regions(d)
	for _,id in X.RegionOrder do d.regions[id]=true end
	for _,l in C.Circuit do for i=l.first,l.last do if i<C.Circuit[5].last then d.firsts[i]=true end end end
	return "Todas as regiões e ligas abertas."
end
function actions.Pets(d)
	local have={}
	for _,pet in d.pets do have[pet.m]=true end
	local xp=0
	for n=1,11 do xp+=X.petNeed(n) end
	for _,id in X.PetOrder do
		if not have[id] then local new=B.grant(d,id) if new then d.pets[new].xp=xp end end
	end
	return "Coleção completa de bots. Abra a Estação de Bots."
end
function actions.Robots(d)
	robot(d,"Bastiao",{Head="Sentinela",Torso="Fortaleza",LeftArm="Escudo",RightArm="Marreta",LeftLeg="Blindada",RightLeg="Blindada",Core="Termico"},4,1)
	robot(d,"Ressaca",{Head="Radar",Torso="Carbono",LeftArm="Pistao",RightArm="Broca",LeftLeg="Propulsora",RightLeg="Propulsora",Core="Eletrico"},4,1)
	return "Bastião pesado e Ressaca veloz na garagem."
end
function actions.Champion(d)
	for _,l in C.Circuit do
		if not d.firsts[l.last] then
			for i=l.first,l.last-1 do d.firsts[i]=true end
			d.regions[l.region]=true
			return C.Foes[l.last].name.." aguarda na "..l.name.."."
		end
	end
	return "Todos os cinturões já são seus."
end
function actions.Tools(d)
	d.shovel,d.storage=#C.Tools,#C.Storages
	return C.Tools[#C.Tools].name.." e "..C.Storages[#C.Storages].name.." equipados."
end
-- Só altera um perfil marcado como demo.
function D.act(d,id)
	local fn=type(id)=="string" and actions[id]
	if not fn or not d.demo then return false end
	local text=fn(d)
	J.refresh(d)
	return true,text
end
return D
