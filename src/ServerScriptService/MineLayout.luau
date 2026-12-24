-- Os limites vêm do piso do pátio. As cavas são apenas cenário.
-- Uma grade de 2 studs acelera o teste de obstáculos. A posição final é contínua.
local Layout={}
local V,F=Vector3.new,CFrame.new
local function dist2(a,b)
	return (a.X-b.X)^2+(a.Z-b.Z)^2
end
-- opts (regiões): ground = piso, center = Vector3, spawn = CFrame ou Vector3 e
-- avoid = {{x,z,meiaLargura,meiaProfundidade}} em coordenadas do mundo. Sem opts, vale o Ferro Velho.
local function freeGround(yard,folder,opts)
	opts=opts or {}
	local ground=opts.ground or yard.F_Horizonte["Pátio"]
	local center=opts.center or V(0,0,0)
	local cx,cz=center.X,center.Z
	local spawn=opts.spawn or V(0,0,76)
	if typeof(spawn)=="CFrame" then spawn=spawn.Position end
	local xMax=math.floor((ground.Size.X*.5-6)/2)
	local zMax=math.floor((ground.Size.Z*.5-6)/2)
	local taken,cells={},{}
	local function block(x,z,w,d)
		x-=cx z-=cz
		for i=math.max(-xMax,math.ceil((x-w)/2)),math.min(xMax,math.floor((x+w)/2)) do
			for j=math.max(-zMax,math.ceil((z-d)/2)),math.min(zMax,math.floor((z+d)/2)) do
				taken[i*1000+j]=true
			end
		end
	end
	-- Evita o spawn, os portais, o interior do contêiner e volumes com ou sem colisão.
	block(spawn.X,spawn.Z,7,7)
	for _,a in opts.avoid or {} do block(a[1],a[2],a[3],a[4]) end
	for _,p in yard:GetDescendants() do
		if not p:IsA("BasePart") or p:IsDescendantOf(folder) or p==ground then continue end
		local x,y,z,xx,xy,xz,yx,yy,yz,zx,zy,zz=p.CFrame:GetComponents()
		local s=p.Size*.5
		local h=math.abs(yx)*s.X+math.abs(yy)*s.Y+math.abs(yz)*s.Z
		if y+h<.72 or y-h>5.4 then continue end
		local w=math.abs(xx)*s.X+math.abs(xy)*s.Y+math.abs(xz)*s.Z
		local d=math.abs(zx)*s.X+math.abs(zy)*s.Y+math.abs(zz)*s.Z
		local pad=p.Name:match("^Portal_") and 10 or 4.5
		block(x,z,w+pad,d+pad)
	end
	for i=-xMax,xMax do
		for j=-zMax,zMax do
			if not taken[i*1000+j] then table.insert(cells,V(cx+i*2,.94,cz+j*2)) end
		end
	end
	assert(#cells>0,"Pátio sem terreno para mineração")
	return cells
end

Layout.free=freeGround
function Layout.new(nodes,rng,storage,opts)
	local state={}
	local folder=nodes[1].Parent.Parent
	local cells=freeGround(folder.Parent,folder,opts)
	local self={folder=folder}
	for _,node in ipairs(nodes) do
		local model=node.Parent
		local origin=node.CFrame.Position
		local transforms={}
		for _,p in model:GetChildren() do
			if p:IsA("BasePart") then transforms[p]=F(-origin)*p.CFrame end
		end
		state[node]={model=model,parts=transforms,old=model:GetAttribute("Placed") and origin or nil}
	end
	function self.hide(node)
		local o=state[node]
		o.pos=nil
		o.model.Parent=storage
	end

	function self.place(node,people)
		local o=state[node]
		local occupied={}
		for _,item in folder:GetChildren() do
			if item.Name=="Achado" or item.Name=="Carga" then table.insert(occupied,item.CFrame.Position) end
		end
		local function score(p)
			if o.old and dist2(p,o.old)<36^2 then return 0 end
			for _,v in people do if dist2(p,v)<8^2 then return 0 end end
			for _,v in occupied do if dist2(p,v)<10^2 then return 0 end end
			local gap=36^2
			for _,other in state do
				if other.pos then gap=math.min(gap,dist2(p,other.pos)) end
			end
			return gap
		end
		local best,target=0,nil
		-- Prefere espaços amplos sem vincular uma pilha a um bairro ou ponto fixo.
		for _=1,26 do
			local cell=cells[rng:NextInteger(1,#cells)]
			local p=cell+V(rng:NextNumber(-.99,.99),0,rng:NextNumber(-.99,.99))
			local gap=score(p)
			if gap>best then target,best=p,gap end
			if best>=32^2 then break end
		end
		if best<18^2 then
			local start=rng:NextInteger(1,#cells)
			for j=0,#cells-1 do
				local p=cells[(start+j-1)%#cells+1]
				if score(p)>=18^2 then target,best=p,18^2 break end
			end
		end
		if best<18^2 then return false end
		local pivot=F(target)*CFrame.Angles(0,rng:NextNumber(-math.pi,math.pi),0)
		for part,cf in o.parts do part.CFrame=pivot*cf end
		o.old,o.pos=target,target
		o.model:SetAttribute("Placed",true)
		o.model.Parent=folder
		return true
	end
	return self
end
return Layout
