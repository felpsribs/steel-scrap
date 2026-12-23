-- Inspeciona o place gravado, inclusive onde as rochas não possuem colisão.
local fs,r=require("@lune/fs"),require("@lune/roblox")
local g=r.deserializePlace(fs.readFile("Steel Scrap.rbxl"))
local w=g.Workspace
local map=w.SteelWorld
local shop=map.Shop
local v=r.Vector3.new
local function bounds(p)
	local cf,d=p.CFrame,p.Size*.5
	local ext=v(0,0,0)
	for _,t in {cf.RightVector*d.X,cf.UpVector*d.Y,cf.LookVector*d.Z} do
		ext+=v(math.abs(t.X),math.abs(t.Y),math.abs(t.Z))
	end
	return cf.Position-ext,cf.Position+ext
end
local function intersect(a,b,c,d)
	return b.X>c.X+.003 and b.Y>c.Y+.003 and b.Z>c.Z+.003 and a.X<d.X-.003 and a.Y<d.Y-.003 and a.Z<d.Z-.003
end
local a,b=v(563,-2,-34),v(637,27,34)
local clearance=math.huge
for _,p in map:GetDescendants() do
	if p:IsA("BasePart") and not p:IsDescendantOf(shop) then
		local c,d=bounds(p)
		assert(not intersect(a,b,c,d),p:GetFullName())
		if p.Name=="Serra" and c.Z<34 and d.Z> -34 then clearance=math.min(clearance,563-d.X) end
	end
end
print("PASS | Casco sem interseção com o resto do mapa. Folga até a serra",clearance)
local pieces,lights,shadows,objects,blocks,solids=0,0,0,{},{},{}
local floor
assert(not w:FindFirstChild("RebiteEditor"),"Modelo antigo na oficina")
for _,p in shop:GetDescendants() do
	if p:IsA("Light") then lights+=1 if p.Shadows then shadows+=1 end end
	if not p:IsA("BasePart") then continue end
	pieces+=1
	local lo,hi=bounds(p)
	assert(p.Anchored and not p.CanTouch)
	assert(not intersect(lo,hi,v(0,-100,-100),v(1000,-.005,100)) or p.Name=="Fundação",p.Name)
	if p.Name=="Fundação" then floor=p end
	if p.Name=="Bancada" or p.Name=="BancadaFabricacao" or p.Name:match("^Portal_") or p.Name=="Berço" then
		assert(not objects[p.Name] and p.CanQuery)
		objects[p.Name]=p
	end
	if p.CanCollide then
		table.insert(solids,p)
		if lo.Y<6.5 and hi.Y>1.05 then table.insert(blocks,p) end
	end
end
print("Área",pieces,"peças",#solids,"sólidos",lights,"luzes",shadows,"com sombra")
assert(floor and floor.CanCollide and #blocks>0)
local function gap(a,b)
 -- O degrau é circular. Distância horizontal até um cilindro ou caixa orientada.
 if a.Name=="Degrau" or b.Name=="Degrau" then
  if b.Name=="Degrau" then a,b=b,a end
  local lo,hi=bounds(b)
  if lo.Y>.479 or hi.Y<.001 then return nil end
  local u=a.CFrame.Position-b.CFrame.Position
  local horizontal=v(u.X,0,u.Z)
  local d
  if b.Shape==r.Enum.PartType.Cylinder then
   d=horizontal.Magnitude-b.Size.Y*.5
  else
   local t=b.CFrame:VectorToObjectSpace(horizontal)
   d=math.sqrt(math.max(0,math.abs(t.X)-b.Size.X*.5)^2+math.max(0,math.abs(t.Z)-b.Size.Z*.5)^2)
  end
  assert(d>=a.Size.Y*.5-.01,b.Name)
  return nil
 end
 local delta=a.CFrame.Position-b.CFrame.Position
 local function axes(p) return {p.CFrame.RightVector*p.Size.X*.5,p.CFrame.UpVector*p.Size.Y*.5,p.CFrame.LookVector*p.Size.Z*.5} end
 local aa,bb=axes(a),axes(b)
 local ax={unpack(aa)}
 for _,j in bb do table.insert(ax,j) for _,i in aa do table.insert(ax,j:Cross(i)) end end
 local pen=1e3
 for _,i in ax do if i.Magnitude>.00001 then
 local n=i.Unit
 local function dist(t) return math.abs(n:Dot(t[1]))+math.abs(n:Dot(t[2]))+math.abs(n:Dot(t[3])) end
 pen=math.min(pen,dist(aa)+dist(bb)-math.abs(n:Dot(delta)))
 if pen<.025 then return nil end
 end end
 return pen
end
-- Separação nos eixos das caixas e nos nove produtos vetoriais.
for i,p in solids do
 for j=1,i-1 do
  local q=solids[j]
  assert(not gap(p,q),p:GetFullName().." / "..q:GetFullName())
 end
end
print("PASS | Sem penetrações de sólidos acima de 0,025 stud")
local _,top=bounds(objects["Berço"])
local env=table.clone(r)
env.game={GetService=function() return {} end}
env.script={Parent={WaitForChild=function() return "PlayerCamera" end}}
env.require=function() return {} end
local hangar=require("@lune/luau").load(g.StarterPlayer.StarterPlayerScripts.Hangar.Source,{environment=env})()
assert(math.abs(hangar.pose(0).Position.Y-top.Y)<.002)
print("PASS | Apoio do robô",top.Y)
-- Alcance conservador. Infla a projeção ortogonal de cada sólido pelo raio do
-- jogador. O disco de dois degraus é transitável. Piso contínuo conferido acima.
local function free(x,z,radius)
	local point=v(600+x,0,z)
	for _,p in blocks do
		local cf=p.CFrame
		local d=p.Size*.5
		local u=cf.RightVector*d.X
		local h=cf.UpVector*d.Y
		local l=cf.LookVector*d.Z
		local offset=point-cf.Position
		local function outside(axis)
			local flat=v(axis.X,0,axis.Z)
			if flat.Magnitude<.001 then return false end
			local dir=flat.Unit
			return math.abs(dir:Dot(offset))>radius+math.abs(dir:Dot(u))+math.abs(dir:Dot(h))+math.abs(dir:Dot(l))
		end
		if not (outside(u) or outside(h) or outside(l)) then return false end
	end
	return true
end
local spawn=v(591,3.5,15)
assert(free(-9,15,2.1))
for _,name in {"Bancada","BancadaFabricacao","Portal_Yard"} do
	assert((objects[name].CFrame.Position-spawn).Magnitude>14,name)
end
local signs={}
for _,label in shop:GetDescendants() do
	if label:IsA("TextLabel") and label.Parent.Parent.Name==label.Text then
		local t=label.Text
		assert(not (t:match("^%d%d%s*/") or t=="ESTOQUE" or t=="O F I C I N A" or t:match("^%d%d$")),t)
		signs[t]=true
	end
end
assert(signs["MONTAGEM"] and signs["FABRICAÇÃO"] and signs["FERRO VELHO"])
print("PASS | Chegada livre das estações e placas de navegação preservadas")
local reachable={["-9/15"]=true}
local visited={}
local queue={{-9,15}}
local ptr=1
while ptr<=#queue do
	local x,z=unpack(queue[ptr])
	ptr+=1
	for _,dir in {{1,0},{-1,0},{0,-1},{0,1}} do
		local nx,nz=x+dir[1],z+dir[2]
		local key=nx.."/"..nz
		if visited[key] then continue end
		visited[key]=true
		if math.abs(nx)<36 and math.abs(nz)<33 and free(nx,nz,1.68) then
			reachable[key]=true
			table.insert(queue,{nx,nz})
		end
	end
end
local function check(name,x,z,target,limit)
	assert(reachable[x.."/"..z],name)
	if target then assert((v(600+x,3.5,z)-objects[target].CFrame.Position).Magnitude<limit,name) end
end
check("Bancada",-18,2,"Bancada",13)
check("Ferro Velho",-19,18,"Portal_Yard",9)
assert(not objects.Portal_Arena)
check("Fabricação",20,16,"BancadaFabricacao",13)
check("Componentes",19,-10)
check("Estruturas",19,-1)
check("Vitrine do lutador",-8,-19)
check("Vitrine leste",14,-18)
check("Armário norte",-22,-10)
check("Entrada",0,23)
check("Canto leste",18,22)
for _,id in {"Bancada","BancadaFabricacao"} do
 -- As estações olham para o centro da sala: o acesso é medido à frente da tela.
 local front=objects[id].CFrame
 local at=front.Position-front.LookVector*7
 assert(free(at.X-600,at.Z,1.68),"Ponto de acesso bloqueado "..id)
end
for i=0,71 do
	local t=math.rad(i*5)
	assert(free(15*math.cos(t),-3+15*math.sin(t),1.68),"Órbita "..i)
end
print("PASS | Chegada, alcance, 10 pontos, retorno ao pátio e volta completa ao redor da célula",#queue)
assert(lights<30 and shadows<=1 and pieces<=3000,"Orçamento do mapa")
-- Cada volume do mapa tem a malha que o substitui, e nenhuma malha perde a reserva.
local reserves,extras=0,0
for _,p in shop:GetDescendants() do
	if p:GetAttribute("Reserva") then
		assert(p.CanCollide and g.ReplicatedStorage.OficinaModelos:FindFirstChild(p:GetAttribute("Reserva")),p.Name)
		reserves+=1
	elseif p:IsA("Light") and p:GetAttribute("Extra") then extras+=1 end
end
assert(reserves>=25 and lights-extras<=16,"Orçamento de luz no celular")
print("PASS | Reservas",reserves,"luzes no celular",lights-extras)
-- Registro de assets: IDs únicos, arquivo de origem igual ao publicado e ossos existentes.
local registry=require("@lune/luau").load(fs.readFile("src/ReplicatedStorage/Steel/OficinaAssets.luau"))()
local ids,total,meshes={},0,0
for key,data in registry.Modelos do
	assert(data.asset>0 and not ids[data.asset],"Asset repetido: "..key)
	ids[data.asset]=true
	total+=1
	assert(require("@lune/serde").hash("sha256",fs.readFile(data.arquivo))==data.sha256,"O modelo mudou e precisa ser publicado de novo: "..data.arquivo)
	assert(#data.mapas==5,key)
	local names={["-"]=true}
	for _,b in data.ossos or {} do names[b[1]]=true end
	for _,p in data.partes do
		assert(p[1]>0 and names[p[2]] and p[3]~=nil,key)
		meshes+=1
	end
end
assert(total==24 and registry.Dono.id>0 and registry.Experiencia.universo>0)
print("PASS | Assets publicados",total,"modelos",meshes,"malhas")
