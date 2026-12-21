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
env.game={GetService=function() return g.Lighting end}
env.Random={new=function() return {} end}
local world=luau.load(fs.readFile("src/ServerScriptService/World.luau"),{environment=env})()
for _,name in {"Portal_Shop","Portal_Yard"} do
	local door=assert(g.Workspace.SteelWorld:FindFirstChild(name,true))
	if not verify then world.gate(door) end
	local gate=assert(door:FindFirstChild("Portico"))
	assert(#gate:GetChildren()>=40 and door.Transparency==1 and door.CanQuery)
	for _,part in gate:GetChildren() do assert(part.Anchored and not part.CanCollide) end
end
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
local b=r.serializePlace(g)
local check=r.deserializePlace(b)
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
