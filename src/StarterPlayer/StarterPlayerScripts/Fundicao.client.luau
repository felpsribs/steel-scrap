-- Matrizes do Blender compartilhadas por todas as carcaças. Cada volume
-- salvo no place também é a versão de segurança para clientes sem memória.
local assets=game:GetService("AssetService")
local yard=workspace:WaitForChild("SteelWorld"):WaitForChild("Yard")
local library=require(script.Parent:WaitForChild("Matrizes"))
local cache={}
local function forge(id)
	local data=library[id]
	local mesh=assets:CreateEditableMesh()
	if not mesh then return end
	local points={}
	for i=1,#data.v,3 do
		table.insert(points,mesh:AddVertex(Vector3.new(data.v[i],data.v[i+1],data.v[i+2])*.001))
	end
	local tones={}
	for i=1,5 do
		local c=({1,.73,.47,.85,.25})[i]
		tones[i]=mesh:AddColor(Color3.new(c,c,c),1)
	end
	for i=1,#data.f,4 do
		local a,b,c=points[data.f[i]],points[data.f[i+1]],points[data.f[i+2]]
		local face=mesh:AddTriangle(a,b,c)
		local n=mesh:AddNormal()
		mesh:SetFaceNormals(face,{n,n,n})
		local t=tones[data.f[i+3]]
		mesh:SetFaceColors(face,{t,t,t})
	end
	-- A matriz editável reserva espaço para crescer. Após triangular, use
	-- uma cópia de tamanho fixo e libere a reserva antes da próxima matriz.
	local ok,fixed=pcall(function()
		return assets:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true})
	end)
	if ok and fixed then
		mesh:Destroy()
		mesh=fixed
	end
	local part=assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
	part.Name="Fundido_"..id
	return {master=part,mesh=mesh}
end

-- Partes estáticas apenas. Os volumes de colisão e os depósitos móveis
-- continuam independentes das peças de acabamento.
local function dress(p)
	local id=p:GetAttribute("Molde")
	if not id then return end
	if not p:IsDescendantOf(yard) then return end
	if cache[id]==nil then
		local ok,entry=pcall(forge,id)
		cache[id]=ok and entry or false
		if not ok then warn("Fundição local indisponível: "..tostring(entry)) end
	end
	local source=cache[id]
	if not source or not p:IsDescendantOf(yard) then return end
	local part=source.master:Clone()
	part.Size,part.CFrame=p.Size,p.CFrame
	part.Color,part.Material,part.CastShadow=p.Color,p.Material,p.CastShadow
	part.Parent=p
	p.LocalTransparencyModifier=1
end
local queue={}
local function enqueue(p)
	if p:IsA("BasePart") and p:GetAttribute("Molde") then table.insert(queue,p) end
end
yard.DescendantAdded:Connect(enqueue)
for _,p in yard:GetDescendants() do enqueue(p) end
table.sort(queue,function(a,b)
	return (a.Position-Vector3.new(-6,23,-9)).Magnitude>(b.Position-Vector3.new(-6,23,-9)).Magnitude
end)
while yard.Parent do
	for _=1,12 do
		local part=table.remove(queue)
		if not part then break end
		if part.Parent then dress(part) end
	end
	task.wait(#queue>0 and .04 or 1)
end
