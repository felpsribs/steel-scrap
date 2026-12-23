-- Cada entrada usa a mesma malha e os mesmos mapas em todas as instâncias.
-- Os modelos do Studio ficam no place inclusive quando não há memória para a fundição.
local assets=game:GetService("AssetService")
local encoding=game:GetService("EncodingService")
local yard=workspace:WaitForChild("SteelWorld"):WaitForChild("Yard")
local folder=script.Parent:WaitForChild("Fundidos")
local library=require(folder)
local cache,materials={},{}
local V=Vector3.new
local function read(key)
	local file=folder:WaitForChild(key,15)
	assert(file,key)
	local chunks={}
	for i=1,file:WaitForChild("Count").Value do
		chunks[i]=file:WaitForChild(tostring(i)).Value
	end
	local bytes=encoding:Base64Decode(buffer.fromstring(table.concat(chunks)))
	return encoding:DecompressBuffer(bytes,Enum.CompressionAlgorithm.Zstd)
end

local function paint(group)
	local maps={}
	local function map(key,n,channel)
		local buf=read((key=="" and "Sucata" or "")..group..key)
		if channel then
			for i=0,buffer.len(buf)-1,4 do
				local v=buffer.readu8(buf,i+channel)
				buffer.writeu32(buf,i,0xff000000+v*65793)
			end
		end
		local size=Vector2.new(n,n)
		local img=assert(assets:CreateEditableImage({Size=size}),"Sem memória para "..key)
		img:WritePixelsBuffer(Vector2.zero,size,buf)
		table.insert(maps,img)
		return Content.fromObject(img)
	end
	local dims={Cranio=512,Mao=384,Braco=384,Torax=384,Motor=384,Estrutura=384,Reserva=256,Sentinela=256}
	local n=dims[group]
	local base=map(n and "" or "Base",n or (group=="Mesa" and 256 or 512))
	if group=="Mesa" then return {base=base,maps=maps} end
	local ok,result=pcall(function()
		if group=="Cranio" then
			return assets:CreateSurfaceAppearanceAsync({
				ColorMap=base,MetalnessMap=map("Metal",256),RoughnessMap=map("Rough",256),
			})
		elseif n then
			return assets:CreateSurfaceAppearanceAsync({ColorMap=base})
		end
		local normal=map("Normal",256)
		local rough=map("RM",256,1)
		local metal=map("RM",256,2)
		return assets:CreateSurfaceAppearanceAsync({
			ColorMap=base,NormalMap=normal,MetalnessMap=metal,RoughnessMap=rough,
		})
	end)
	if not ok then warn("PBR indisponível para "..group..": "..tostring(result)) end
	return {base=base,maps=maps,surface=ok and result or nil}
end

local function forge(id)
	local data=library[id]
	local sky=id=="Ceu"
	local tile=id=="Terreiro" and 5 or 1
	local bufferData=read(id)
	local function u16(i) return buffer.readu16(bufferData,i) end
	local function s16(i) return buffer.readi16(bufferData,i) end
	local count,n,steps=u16(0),u16(2),u16(4)
	assert(n==data.faces and buffer.len(bufferData)==6+6*count+18*n,id)
	local mesh=assert(assets:CreateEditableMesh(),"Memória de malha insuficiente")
	local points,uvs,colors={},{},{}
	local at=6
	for i=1,count do
		points[i]=mesh:AddVertex(V(s16(at),s16(at+2),s16(at+4))/steps-data.center)
		at+=6
	end
	local f,uv={},{}
	local function skyColor(v)
		if not colors[v] then
			local t=math.clamp((v/65535-.075)*4.2,0,1)
			local c=Color3.fromRGB(154,159,208):Lerp(Color3.fromRGB(40,58,89),t)
			colors[v]=mesh:AddColor(c,1)
		end
		return colors[v]
	end
	for i=1,n do
		for j=1,3 do
			f[j]=points[u16(at)+1]
			local u,v=u16(at+2),u16(at+4)
			local key=u*65536+v
			if sky then
				uv[j]=skyColor(v)
			else
				local index=uvs[key]
				if not index then
					index=mesh:AddUV(Vector2.new(u/65535,v/65535)*tile)
					uvs[key]=index
				end
				uv[j]=index
			end
			at+=6
		end
		local face=mesh:AddTriangle(f[1],f[2],f[3])
		local normal=mesh:AddNormal()
		mesh:SetFaceNormals(face,{normal,normal,normal})
		if sky then mesh:SetFaceColors(face,uv) else mesh:SetFaceUVs(face,uv) end
		if i%2200==0 then task.wait() end
	end
	local fixed=assets:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true})
	if fixed then
		mesh:Destroy()
		mesh=fixed
	end
	local part=assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
	part.Name="Fundido_"..id
	part.Color=Color3.new(1,1,1)
	if sky then
		part.Material,part.CastShadow=Enum.Material.SmoothPlastic,false
	else
		local group=data.atlas
		if not materials[group] then materials[group]=paint(group) end
		local m=materials[group]
		if m.surface then m.surface:Clone().Parent=part else part.TextureContent=m.base end
	end
	return {master=part,mesh=mesh}
end

-- Exibe os detalhes pequenos apenas quando a câmera se aproxima. As malhas
-- principais e a indicação de minério permanecem, inclusive em qualidade baixa.
local details={}
local function register(part,limit)
	details[part]={distance=limit,shadow=part.CastShadow}
end
local pending={}
local function dress(obj)
	if not obj:IsA("MeshPart") then return end
	local id=obj:GetAttribute("PecaDoca")
	if not id then return end
	local mat=materials[id]
	if mat and not obj:FindFirstChildOfClass("SurfaceAppearance") then
		if mat.surface then
			local copy=mat.surface:Clone()
			copy.Color=obj.Color
			copy.Parent=obj
		else
			obj.TextureContent=mat.base
		end
	end
	if obj:GetAttribute("Previa") then return end
	if obj:IsDescendantOf(yard.Depositos) then
		register(obj,obj.Name=="Entulho" and 58 or 88)
	elseif obj.Size.Magnitude<17 and not obj:IsDescendantOf(yard.Lutadores) then
		register(obj,math.clamp(obj.Size.Magnitude*10,72,146))
	end
end
yard.Depositos.DescendantAdded:Connect(dress)
yard.Depositos.DescendantRemoving:Connect(function(obj) details[obj]=nil end)
for _,obj in yard:GetDescendants() do
	if obj:IsA("CFrameValue") and library[obj.Name] then
		pending[obj.Name]=pending[obj.Name] or {}
		table.insert(pending[obj.Name],obj)
	end
end
local function install(id)
	local ok,entry=pcall(forge,id)
	if not ok then
		warn("Fundição local indisponível para "..id..": "..tostring(entry))
		return
	end
	cache[id]=entry
	for _,obj in pending[id] do
		-- Se faltar memória para a carcaça, só o motor de prévia fica visível.
		if id=="Redutor" and obj.Parent.Name=="Compressor09" and not cache.Compressor then continue end
		local part=entry.master:Clone()
		local k=obj:GetAttribute("Escala") or 1
		part.Size=part.Size*k
		part.CFrame=obj.Value*CFrame.new(library[id].center*k)
		if id=="Terreiro" then part.CastShadow=false end
		part.Parent=obj
		if id~="Compressor" and not obj:GetAttribute("Rotor") and part.Size.Magnitude<19 then
			register(part,id=="Limalha" and 55 or math.clamp(part.Size.Magnitude*12,62,108))
		end
	end
end
for _,id in {"Ceu","Doca","Cabine09","Apoios09","Terreiro","Mesa","Limalha","Cabina","Garra","Compressor","Redutor","Cilindro","Chicote",
	"Couraca","Bracal","Coletor","Sapata","Canela","Ombro","Bacia","Inversor"} do
	if pending[id] then
		install(id)
		if id=="Apoios09" or id=="Doca" or id=="Compressor" then
			local hero=id=="Apoios09"
			if cache[id] and (not hero or cache.Cabine09) then
				for _,p in yard:GetDescendants() do
					if p:GetAttribute("Previa")==id then p.LocalTransparencyModifier=1 end
				end
			elseif hero then
				for _,key in {"Cabine09","Apoios09"} do
					for _,obj in pending[key] do obj:ClearAllChildren() end
				end
			end
		end
		task.wait()
	end
end
-- Os arquivos de cor do Studio são incorporados uma única vez por peça.
-- Se o orçamento do dispositivo acabar, continua valendo a TextureID original.
for _,id in {"Cranio","Motor","Torax","Estrutura","Mao","Braco","Sentinela","Reserva"} do
	local ok,result=pcall(paint,id)
	if ok then materials[id]=result else warn("Textura local "..id..": "..tostring(result)) end
	task.wait()
end
for _,obj in yard:GetDescendants() do dress(obj) end
yard:SetAttribute("FundicaoPronta",true)
local settings=UserSettings():GetService("UserGameSettings")
while yard.Parent do
	local camera=workspace.CurrentCamera
	if camera then
		local from=camera.CFrame.Position
		local q=settings.SavedQualityLevel.Value
		local scale=(q>0 and q<=3) and .81 or 1
		for part,item in details do
			if part.Parent then
				local d=(from-part.Position).Magnitude
				local hidden=d>item.distance*scale+(item.hidden and 0 or 5)
				if item.hidden~=hidden then
					item.hidden=hidden
					part.LocalTransparencyModifier=hidden and 1 or 0
				end
				local shadow=item.shadow and d<46*scale
				if part.CastShadow~=shadow then part.CastShadow=shadow end
			end
		end
	end
	task.wait(.38)
end
