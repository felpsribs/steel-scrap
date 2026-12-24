-- Malhas rígidas do Blender. Nenhuma chamada ao AssetService no servidor.
-- Uma cópia de cada malha por acabamento em uso, mesmo com dois robôs iguais.
local Cascos={}
local cache={}
local pending={}
local queue={}
local running=false
local ATTEMPTS,RETRY=5,.8
local V=Vector3.new

local function read(name)
	local folder=assert(script:WaitForChild(name,10),name)
	local chunks={}
	for i=1,folder:WaitForChild("Count").Value do
		chunks[i]=folder:WaitForChild(tostring(i)).Value
	end
	return game:GetService("EncodingService"):Base64Decode(buffer.fromstring(table.concat(chunks)))
end

-- Pode ser exercitado pelo Lune sem serviços gráficos.
function Cascos.decode(data,paint,visit)
	local pos=0
	local function byte()
		pos+=1
		return buffer.readu8(data,pos-1)
	end
	local palette={}
	for i=1,byte() do palette[i]=Color3.fromRGB(byte(),byte(),byte()) end
	palette[1]=paint or palette[1]
	for _=1,byte() do
		local length=byte()
		local bone=buffer.readstring(data,pos,length)
		pos+=length
		local n,t=buffer.readu16(data,pos),buffer.readu16(data,pos+2)
		pos+=4
		local low,high=V(99,99,99),V(-99,-99,-99)
		local points=table.create(n)
		for i=1,n do
			local v=V(buffer.readi16(data,pos),buffer.readi16(data,pos+2),buffer.readi16(data,pos+4))/2048
			points[i]=v
			low=V(math.min(low.X,v.X),math.min(low.Y,v.Y),math.min(low.Z,v.Z))
			high=V(math.max(high.X,v.X),math.max(high.Y,v.Y),math.max(high.Z,v.Z))
			pos+=6
		end
		local function face()
			local i=pos
			pos+=7
			return buffer.readu16(data,i)+1,buffer.readu16(data,i+2)+1,buffer.readu16(data,i+4)+1,buffer.readu8(data,i+6)+1
		end
		visit(bone,points,(high+low)*.5,palette,t,face)
	end
	assert(pos==buffer.len(data),"Tamanho de malha inválido")
	return palette
end

local function forge(name,paint,entry)
	local assets=game:GetService("AssetService")
	entry.palette=Cascos.decode(read(name),paint,function(bone,points,center,palette,count,face)
		local mesh=assert(assets:CreateEditableMesh(),"Memória insuficiente")
		local block={mesh=mesh,center=center}
		entry.parts[bone]=block
		local colors,indices={},{}
		for i,c in palette do colors[i]=mesh:AddColor(c,1) end
		for i,p in points do indices[i]=mesh:AddVertex(p-center) end
		for _=1,count do
			local a,b,c,tint=face()
			local id=mesh:AddTriangle(indices[a],indices[b],indices[c])
			local color=colors[tint]
			mesh:SetFaceColors(id,{color,color,color})
			local normal=mesh:AddNormal()
			mesh:SetFaceNormals(id,{normal,normal,normal})
		end
		-- Manter só um EditableMesh de tamanho variável durante a conversão.
		local fixed=assert(assets:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true}),"Memória insuficiente")
		mesh:Destroy()
		mesh,block.mesh=fixed,fixed
		local options={CollisionFidelity=Enum.CollisionFidelity.Box}
		local master=assets:CreateMeshPartAsync(Content.fromObject(mesh),options)
		block.master=master
		master.Name=name.."_"..bone
		master.Color=Color3.new(1,1,1)
		master.Material=Enum.Material.Metal
		master.CanCollide,master.CanTouch,master.CanQuery,master.Massless=false,false,false,true
	end)
end

-- A montagem permanece utilizável enquanto as malhas chegam ou se a API
-- estiver desativada. Nunca trocar só metade do corpo.
local function release(entry)
	cache[entry.key]=nil
	for _,block in entry.parts do
		if block.master then block.master:Destroy() end
		block.mesh:Destroy()
	end
end

local function attach(entry,request)
	if request.closed then return end
	entry.users+=1
	request.entry=entry
	local ok,err=pcall(request.ready,entry)
	if not ok then warn(err) end
end

local function process()
	while #queue>0 do
		local key=table.remove(queue,1)
		local requests=pending[key]
		local spec
		for _,request in requests do
			if not request.closed then spec=request.spec break end
		end
		if spec then
			-- Malhas que ninguém usa saem antes de criar outras.
			for _,idle in table.clone(cache) do if idle.users==0 then release(idle) end end
			local entry={key=key,parts={},users=0}
			local ok,err=pcall(forge,spec.robot,spec.color,entry)
			if ok then
				cache[key]=entry
				for _,request in requests do attach(entry,request) end
			end
			if entry.users==0 then release(entry) end
			if not ok then
				requests.tries=(requests.tries or 0)+1
				if requests.tries<ATTEMPTS then
					-- A memória do robô que saiu de cena demora um pouco para voltar.
					table.insert(queue,key)
					task.wait(RETRY)
					continue
				end
				warn("Carenagem simplificada para "..spec.robot..". "..tostring(err))
			end
		end
		pending[key]=nil
	end
	running=false
end

function Cascos.load(root,spec,ready)
	local key=spec.robot.."/"..spec.color:ToHex()
	local request={spec=spec,ready=ready}
	root.Destroying:Once(function()
		request.closed=true
		local entry=request.entry
		if entry then
			entry.users-=1
			task.delay(.35,function()
				if entry.users==0 and cache[key]==entry then release(entry) end
			end)
		end
	end)
	if cache[key] then attach(cache[key],request) return end
	if pending[key] then table.insert(pending[key],request) return end
	pending[key]={request}
	table.insert(queue,key)
	if not running then
		running=true
		task.defer(process)
	end
end

return Cascos
