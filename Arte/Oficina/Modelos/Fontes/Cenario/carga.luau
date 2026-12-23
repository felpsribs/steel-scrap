-- Validacao: monta malhas editaveis a partir dos blocos em ServerStorage.Pacote
local A,E,H=game:GetService("AssetService"),game:GetService("EncodingService"),game:GetService("HttpService")
local src=game:GetService("ServerStorage").Pacote
local V=Vector3.new
local function read(k)
	local f=src:FindFirstChild(k) assert(f,k)
	local t={} for i=1,#f:GetChildren() do t[i]=f[tostring(i)].Value end
	return E:DecompressBuffer(E:Base64Decode(buffer.fromstring(table.concat(t))),Enum.CompressionAlgorithm.Zstd)
end
local function image(k,n)
	local b=read(k) local ch=buffer.len(b)/(n*n) local o=buffer.create(n*n*4)
	for i=0,n*n-1 do
		local r=buffer.readu8(b,i*ch)
		local g,l=r,r
		if ch==3 then g,l=buffer.readu8(b,i*3+1),buffer.readu8(b,i*3+2) end
		buffer.writeu32(o,i*4,0xff000000+l*65536+g*256+r)
	end
	local im=A:CreateEditableImage({Size=Vector2.new(n,n)})
	im:WritePixelsBuffer(Vector2.zero,Vector2.new(n,n),o)
	return Content.fromObject(im)
end
local function mesh(p)
	local b=read(p.key) local nv,nt=buffer.readu16(b,0),buffer.readu16(b,2)
	local m=A:CreateEditableMesh() local lo,s=V(unpack(p.lo)),V(unpack(p.size)) local c=lo+s/2
	local vs,ns,us={},{},{}
	local o1,o2,o3=4,4+nv*6,4+nv*9 local o4=o3+nv*4
	for i=0,nv-1 do
		vs[i]=m:AddVertex(lo+s*V(buffer.readu16(b,o1+i*6),buffer.readu16(b,o1+i*6+2),buffer.readu16(b,o1+i*6+4))/65535-c)
		ns[i]=m:AddNormal(V(buffer.readi8(b,o2+i*3),buffer.readi8(b,o2+i*3+1),buffer.readi8(b,o2+i*3+2)).Unit)
		us[i]=m:AddUV(Vector2.new(buffer.readu16(b,o3+i*4)/65535,buffer.readu16(b,o3+i*4+2)/65535))
	end
	for i=0,nt-1 do
		local x,y,z=buffer.readu16(b,o4+i*6),buffer.readu16(b,o4+i*6+2),buffer.readu16(b,o4+i*6+4)
		local f=m:AddTriangle(vs[x],vs[y],vs[z])
		m:SetFaceNormals(f,{ns[x],ns[y],ns[z]}) m:SetFaceUVs(f,{us[x],us[y],us[z]})
	end
	local part=A:CreateMeshPartAsync(Content.fromObject(m),{CollisionFidelity=Enum.CollisionFidelity.Box})
	part.Size=s part.Anchored,part.CanCollide,part.CanTouch=true,false,false
	return part,c
end
local function build(name,cf,parent)
	local d=H:JSONDecode(src[name..".json"]["1"].Value)
	local model=Instance.new("Model") model.Name=name
	local sa=A:CreateSurfaceAppearanceAsync({ColorMap=image(name..".cor",d.maps.cor),MetalnessMap=image(name..".metal",d.maps.metal),RoughnessMap=image(name..".rug",d.maps.rug),NormalMap=image(name..".rel",d.maps.rel)})
	for _,p in d.parts do
		local part,c=mesh(p) part.Name=p.key
		part:SetAttribute("Osso",p.bone) part:SetAttribute("Centro",c)
		part.CFrame=cf*CFrame.new(c)
		if p.glow then part.Material=Enum.Material.Neon part.Color=Color3.fromRGB(unpack(p.glow)) part.CastShadow=false
		else part.Color=Color3.new(1,1,1) sa:Clone().Parent=part end
		part.Parent=model
	end
	model:SetAttribute("Base",cf) model.Parent=parent
	return model
end
