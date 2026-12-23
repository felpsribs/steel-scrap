-- Sincroniza os scripts e a sinalização da oficina. Mantém as demais edições e texturas.
local fs,r,luau=require("@lune/fs"),require("@lune/roblox"),require("@lune/luau")
local path="Steel Scrap.rbxl"
local g=r.deserializePlace(fs.readFile(path))
-- A impressora já existe no cenário da etapa 3. Reaproveitar sua tela.
local shop=g.Workspace.SteelWorld.Shop
local forge=shop:FindFirstChild("BancadaFabricacao",true)
if not forge then
	for _,v in shop:GetDescendants() do
		if v:IsA("TextLabel") and v.Text=="IMPRESSÃO  /  3D" then
			forge=v.Parent.Parent
			assert(forge.Name=="LCD")
			forge.Name,forge.CanQuery="BancadaFabricacao",true
			v.Text="FABRICAÇÃO"
			break
		end
	end
end
assert(forge and forge:IsA("BasePart") and shop:FindFirstChild("Bancada",true))
local verify=require("@lune/process").args[1]=="--check"
local oldRobot=g.Workspace:FindFirstChild("RebiteEditor")
if oldRobot and not verify then oldRobot:Destroy() end
-- Iniciar no modo de jogo mesmo se o Studio salvou a câmera do editor em Fixed.
local camera=g.Workspace.CurrentCamera
if not verify then camera.CameraType=r.Enum.CameraType.Custom end
assert(camera.CameraType==r.Enum.CameraType.Custom,"Câmera inicial fora de Custom")
-- Migra também o mapa embutido. World.load reutiliza o cenário do place.
for _,label in shop:GetDescendants() do
	if not label:IsA("TextLabel") then continue end
	local plate=label.Parent.Parent
	if not plate:IsA("BasePart") or plate.Name~=label.Text then continue end
	local t=label.Text
	local sector=t:match("^%d%d%s*/%s*(.+)$")
	if sector or t=="O F I C I N A" or t=="ESTOQUE" or t=="01" or t=="03" then
		assert(not verify,"Placa antiga na oficina: "..t)
		if sector=="FABRICAÇÃO" then
			plate.Name,label.Text=sector,sector
		elseif t=="01" or t=="03" then
			plate.Name="Painel"
			label.Parent:Destroy()
		else
			plate:Destroy()
		end
	end
end
-- Usa a mesma geometria tanto na compilação do mapa como na construção em tempo de execução.
local env=table.clone(r)
env.game,env.workspace,env.script=g,g.Workspace,g.ServerScriptService.World
env.Random={new=function(seed)
	math.randomseed(seed)
	return {
		NextNumber=function(_,a,b) return a+math.random()*(b-a) end,
		NextInteger=function(_,a,b) return math.random(a,b) end,
	}
end}
env.require=function(module)
	local path="src/ServerScriptService/"..module.Name..".luau"
	return luau.load(fs.readFile(path),{environment=env,debugName=path})()
end
local world=luau.load(fs.readFile("src/ServerScriptService/World.luau"),{environment=env})()
if require("@lune/process").args[1]=="--yard" then
	local old=g.ServerStorage:FindFirstChild("PecasFundidas")
	if old then old:Destroy() end
	local refs=world.build(true)
	assert(#refs.nodes==20 and next(refs.portals))
	-- No Lune, a propriedade legada Font não converte o enum para FontFace.
	local face=shop:FindFirstChildWhichIsA("TextLabel",true).FontFace
	for _,label in g.Workspace.SteelWorld.Yard:GetDescendants() do
		if label:IsA("TextLabel") then label.FontFace=face end
	end
end
-- --oficina reconstrói exclusivamente a oficina a partir de Oficina.luau.
if require("@lune/process").args[1]=="--oficina" then
	local face=assert(g.Workspace.SteelWorld.Yard:FindFirstChildWhichIsA("TextLabel",true) or shop:FindFirstChildWhichIsA("TextLabel",true)).FontFace
	local folder=r.Instance.new("Folder")
	folder.Name="Shop"
	shop.Parent=nil
	folder.Parent=g.Workspace.SteelWorld
	local refs={portals={}}
	env.require(g.ServerScriptService.Oficina).build(folder,refs)
	shop=folder
	assert(refs.bench and refs.forge and next(refs.portals))
	for _,label in folder:GetDescendants() do if label:IsA("TextLabel") then label.FontFace=face end end
end
for _,name in {"Portal_Shop","Portal_Yard"} do
	local door=assert(g.Workspace.SteelWorld:FindFirstChild(name,true))
	if not verify then world.gate(door) end
	local gate=assert(door:FindFirstChild("Portico"))
	assert(door.Transparency==1 and door.CanQuery)
	if name=="Portal_Shop" then assert(door.Parent:FindFirstChild("Doca",true) and #gate:GetChildren()>=6)
	else assert(#gate:GetChildren()>=6) end
	for _,part in gate:GetChildren() do assert(part.Anchored and not part.CanCollide) end
end
-- --arena reconstrói exclusivamente o estádio. Nos outros modos as edições
-- manuais do mapa são preservadas, tal como as da oficina e do pátio.
local cfg=luau.load(fs.readFile("src/ReplicatedStorage/Steel/Config.luau"),{environment=table.clone(r)})()
local arena=g.Workspace.SteelWorld.Arena
if require("@lune/process").args[1]=="--arena" then
	local buildEnv=table.clone(r)
	buildEnv.Random={new=function(seed)
		math.randomseed(seed)
		return {NextInteger=function(_,a,b) return math.random(a,b) end}
	end}
	local stadium=luau.load(fs.readFile("src/ServerScriptService/Estadio.luau"),{environment=buildEnv,debugName="Estadio"})()
	local font=arena:FindFirstChildWhichIsA("TextLabel",true).FontFace
	arena:ClearAllChildren()
	stadium.build(arena,{},cfg.Ring.scale)
	-- Lune grava a propriedade legada Font como enum. Preserve a fonte do mapa.
	for _,label in arena:GetDescendants() do
		if label:IsA("TextLabel") then label.FontFace=font end
	end
	-- Prévia do editor enquadra as cordas e o placar central.
	local origin=r.Vector3.new(1200,0,0)
	local eye=origin+r.Vector3.new(2.8,15.45,30.5)*cfg.Ring.scale
	local focus=origin+r.Vector3.new(0,12.5,0)*cfg.Ring.scale
	camera.CFrame,camera.Focus=r.CFrame.lookAt(eye,focus),r.CFrame.new(focus)
end
assert(arena:GetAttribute("Escala")==cfg.Ring.scale,"Atualize o estádio com lune run Ferramentas/Gerar --arena")
local sources={}
local function walk(folder,obj)
 for _,name in fs.readDir(folder) do
  local f=folder.."/"..name
  if fs.isDir(f) then
   walk(f,assert(obj:FindFirstChild(name),name))
  elseif name:match("%.luau$") then
   local id=name:match("^([^.]+)")
   local class=name:match("%.server%.") and "Script" or name:match("%.client%.") and "LocalScript" or "ModuleScript"
   local v=obj:FindFirstChild(id) or r.Instance.new(class)
   assert(v.ClassName==class,f)
   local body=fs.readFile(f):gsub("\r\n","\n")
   luau.load(body,{debugName=f})
   if verify then assert(v.Parent==obj and v.Source==body,"Script divergente no place: "..f) end
   v.Name,v.Parent,v.Source=id,obj,body
   sources[v:GetFullName()]=body
  end
 end
end
walk("src",g)
-- Folhas RGBA locais. Verifica todos os blocos inclusive após serializar o place.
local sheets={"Arena","Forja","Casco"}
local widgets=g.StarterPlayer.StarterPlayerScripts.Widgets
local function pack(key,container,dir)
	local art=fs.readFile(dir..key..".b64"):gsub("%s","")
	local atlas=container:FindFirstChild(key) or r.Instance.new("Folder")
	atlas.Name,atlas.Parent=key,container
	local chunk=120000
	local count=atlas:FindFirstChild("Count") or r.Instance.new("IntValue")
	if verify then assert(count.Parent==atlas and count.Value==math.ceil(#art/chunk),key) end
	count.Name,count.Parent,count.Value="Count",atlas,math.ceil(#art/chunk)
	for i=1,count.Value do
		local name=tostring(i)
		local data=art:sub((i-1)*chunk+1,i*chunk)
		local part=atlas:FindFirstChild(name) or r.Instance.new("StringValue")
		if verify then assert(part.Parent==atlas and part.Value==data,"Atlas divergente: "..key.." / "..name) end
		part.Name,part.Value,part.Parent=name,data,atlas
	end
	for _,part in atlas:GetChildren() do
		local index=tonumber(part.Name)
		if index and index>count.Value and part:IsA("StringValue") then assert(not verify) part:Destroy() end
	end
	return art
end
local expected={}
local artFolder="Arte/FerroVelho/Fundicao/"
local foundry=g.StarterPlayer.StarterPlayerScripts.Fundidos
for _,key in sheets do expected[key]=pack(key,widgets,"Arte/") end
local shells=g.ReplicatedStorage.Steel.Cascos
for _,robot in cfg.RobotOrder do
	expected[robot]=pack(robot,shells,"Arte/Robos/")
end
for _,file in fs.readDir(artFolder) do
	local key=file:match("^(%w+)%.b64$")
	if key then expected[key]=pack(key,foundry,artFolder) end
end
-- Modelos publicados da oficina, montados a partir do registro versionado de IDs.
local registry=luau.load(fs.readFile("src/ReplicatedStorage/Steel/OficinaAssets.luau"))()
local function uri(id) return string.format("rbxassetid://%.0f",id) end
local V3=r.Vector3.new
local fields={"ColorMap","NormalMap","RoughnessMap","MetalnessMap","TexturePack"}
local function workshop(place)
	local folder=r.Instance.new("Folder")
	folder.Name="OficinaModelos"
	for key,data in registry.Modelos do
		local model=r.Instance.new("Folder")
		model.Name,model.Parent=key,folder
		model:SetAttribute("Asset",string.format("%.0f",data.asset))
		for i,p in data.partes do
			local part=r.Instance.new("MeshPart")
			part.Name,part.Parent=key..i,model
			part.MeshId,part.Size,part.InitialSize=uri(p[1]),V3(table.unpack(p[4])),V3(table.unpack(p[4]))
			part.CFrame=r.CFrame.new(table.unpack(p[5]))*r.CFrame.Angles(0,math.pi,0)
			part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch=true,false,false,false
			part.CollisionFidelity,part.RenderFidelity=r.Enum.CollisionFidelity.Box,r.Enum.RenderFidelity.Automatic
			part.Material=r.Enum.Material.SmoothPlastic
			part:SetAttribute("Osso",p[2])
			if p[3] then part:SetAttribute("Brilho",p[3]) end
			if not p[3] then
				local maps=r.Instance.new("SurfaceAppearance")
				maps.Parent=part
				for n,field in fields do maps[field]=uri(data.mapas[n]) end
			end
		end
	end
	folder.Parent=place.ReplicatedStorage
end
-- Confere IDs, tamanhos e mapas gravados no place contra o registro.
local function workshopCheck(place)
	local folder=assert(place.ReplicatedStorage:FindFirstChild("OficinaModelos"),"Rode lune run Ferramentas/Gerar")
	local count=0
	for key,data in registry.Modelos do
		local model=assert(folder:FindFirstChild(key),key)
		assert(#model:GetChildren()==#data.partes and model:GetAttribute("Asset")==string.format("%.0f",data.asset),key)
		for i,p in data.partes do
			local part=assert(model:FindFirstChild(key..i),key..i)
			assert(part.MeshId==uri(p[1]) and (part.Size-V3(table.unpack(p[4]))).Magnitude<.001,"Malha divergente: "..part.Name)
			local maps=part:FindFirstChildOfClass("SurfaceAppearance")
			assert((maps==nil)==(p[3]~=false),"Mapas divergentes: "..part.Name)
			for n,field in maps and fields or {} do assert(maps[field]==uri(data.mapas[n]),"Mapa divergente: "..part.Name.."."..field) end
		end
		count+=1
	end
	assert(count==#folder:GetChildren() and count==24)
end
if not verify then
	-- Moldes era o pacote local simplificado, substituído pelos assets publicados.
	for _,old in {g.ReplicatedStorage:FindFirstChild("OficinaModelos") or false,g.StarterPlayer.StarterPlayerScripts:FindFirstChild("Moldes") or false} do
		if old then old:Destroy() end
	end
	workshop(g)
end
workshopCheck(g)
local b=r.serializePlace(g)
local check=r.deserializePlace(b)
for key in expected do
	local scripts=check.StarterPlayer.StarterPlayerScripts
	local embedded=check.ReplicatedStorage.Steel.Cascos:FindFirstChild(key)
		or (table.find(sheets,key) and scripts.Widgets or scripts.Fundidos)[key]
	local packed={}
	for i=1,embedded.Count.Value do packed[i]=embedded[tostring(i)].Value end
	assert(table.concat(packed)==expected[key],"Arte divergente após serialização: "..key)
end
workshopCheck(check)
local n=0
for _,v in check:GetDescendants() do
 if v:IsA("LuaSourceContainer") then
  local k=v:GetFullName()
  assert(sources[k]==v.Source,k)
  sources[k]=nil
  n+=1
 end
end
assert(next(sources)==nil)
assert(#check:GetDescendants()==#g:GetDescendants())
if not verify then fs.writeFile(path,b) end
print(n,"scripts verificados após serialização.",#check:GetDescendants(),"objetos.")
