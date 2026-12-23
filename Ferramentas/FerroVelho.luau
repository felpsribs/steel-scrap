-- Exercita o place final, sem serviços de rede. Rodar depois de Gerar --yard.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local game=r.deserializePlace(fs.readFile("Steel Scrap.rbxl"))
local yard=game.Workspace.SteelWorld.Yard
local env=table.clone(r)
env.game=game
local C=luau.load(game.ReplicatedStorage.Steel.Config.Source,{environment=env})()
env.require=function() return C end
local Q=luau.load(game.ServerScriptService.Challenge.Source,{environment=env})()
local E=luau.load(game.ServerScriptService.Economy.Source,{environment=env})()
math.randomseed(56013)
local rng={
	NextNumber=function(_,a,b) return (a or 0)+math.random()*((b or 1)-(a or 0)) end,
	NextInteger=function(_,a,b) return math.random(a,b) end,
}
local nodes,heroes,fires,solids,fx={},0,0,{},{}
local dies=luau.load(game.StarterPlayer.StarterPlayerScripts.Matrizes.Source)()
local used,casts,triangles={},0,0
for _,p in yard:GetDescendants() do
	if p:GetAttribute("Champion") then heroes+=1 end
	if p:IsA("BasePart") then
		assert(p.Anchored and not p.CanTouch)
		local id=p:GetAttribute("Molde")
		if id then
			assert(dies[id] and not p.CanCollide and not p.CanQuery and not p:IsDescendantOf(yard.Depositos),id)
			used[id]=true
			casts+=1
			triangles+=#dies[id].f/4
		end
		local t=p:GetAttribute("YardFX")
		if t then fx[t]=(fx[t] or 0)+1 end
		if p.Name:match("^Node%d+$") then
			assert(t=="Ore" and p.CanQuery and not p.CanCollide)
			table.insert(nodes,p)
		elseif p.CanCollide then
			if p.Name~="Pátio" then table.insert(solids,p) end
		elseif not p.Name:match("^Portal_") then
			assert(not p.CanQuery,p.Name)
		end
	end
end
local countDies=0
for name,m in dies do
	countDies+=1
	assert(used[name] and #m.v%3==0 and #m.f%4==0,name)
	local function vertex(i)
		local index=m.f[i]*3
		return r.Vector3.new(m.v[index-2],m.v[index-1],m.v[index])
	end
	for i=1,#m.f,4 do
		local a,b,c=vertex(i),vertex(i+1),vertex(i+2)
		assert((b-a):Cross(c-a).Magnitude>0 and m.f[i+3]>=1 and m.f[i+3]<=5,name)
	end
end
assert(casts>=150 and triangles<30000)
print("PASS | Matrizes",countDies,"instâncias",casts,"triângulos",triangles)
assert(heroes==5 and #nodes==20 and fx.Fire==4 and fx.Crown==1)
for _,k in {"Arc","Drip","Steam","Wire","Sheet","Stack","Fault","Live","Lamp"} do assert(fx[k],k) end
-- Grade de navegação conservadora. Dilata obstáculos para simular a largura do avatar.
local blocked={}
local function key(x,z) return x*1000+z end
for _,p in solids do
	local c=p.CFrame.Position
	local radius=math.ceil(p.Size.Magnitude/2+3)
	for x=math.floor(c.X)-radius,math.floor(c.X)+radius do
		for z=math.floor(c.Z)-radius,math.floor(c.Z)+radius do
			local v=p.CFrame:PointToObjectSpace(r.Vector3.new(x,2.5,z))
			local s=p.Size*.5
			if math.abs(v.X)<s.X+1.7 and math.abs(v.Z)<s.Z+1.7 and math.abs(v.Y)<s.Y+2.38 then
				blocked[key(x,z)]=true
			end
		end
	end
end
local queue,seen={{0,76}},{}
local i=1
while i<=#queue do
	local pt=queue[i]
	i+=1
	for _,v in {{0,1},{0,-1},{1,0},{-1,0}} do
		local x,z=pt[1]+v[1],pt[2]+v[2]
		local id=key(x,z)
		if math.abs(x)<99 and math.abs(z)<91 and not blocked[id] and not seen[id] then
			seen[id]=true
			table.insert(queue,{x,z})
		end
	end
end
for _,node in nodes do
	local p=node.CFrame.Position
	assert(seen[key(math.round(p.X),math.round(p.Z))],node.Name)
end
local approach=yard.Portal_Shop.CFrame*r.Vector3.new(0,0,5)
assert(seen[key(math.round(approach.X),math.round(approach.Z))],"Entrada da oficina bloqueada")
print("PASS | 5 campeões, 4 fogueiras, 20 depósitos acessíveis na grade, colisões e efeitos")
-- Cobertura real dos dois anéis. Interseção de raio com as caixas orientadas
-- do arquivo gravado, sem contar o céu nem a névoa como parte do relevo.
local rocks={}
for _,obj in yard.F_Horizonte:GetChildren() do
	if obj.Name=="Espigão" or obj.Name=="Escória" or obj.Name=="Serra" then
		table.insert(rocks,{cf=obj.CFrame:Inverse(),half=obj.Size*.5})
	end
end
local function hits(o,ray,limit)
	for _,ramp in rocks do
		local a=ramp.cf*o
		local b=ramp.cf:VectorToWorldSpace(ray)
		local l,u=0,limit
		for _,axis in {"X","Y","Z"} do
			local half=ramp.half[axis]
			if math.abs(b[axis])<1e-6 then
				if math.abs(a[axis])>half then l=limit+1 break end
			else
				local v,w=(-half-a[axis])/b[axis],(half-a[axis])/b[axis]
				l=math.max(l,math.min(v,w))
				u=math.min(u,math.max(v,w))
				if l>u then break end
			end
		end
		if u>=l then return true end
	end
	return false
end
local rays=0
for _,point in {{0,76},{-25,31},{25,31},{-35,-44},{35,-44},{-95,-88},{95,-88},{95,88},{-95,88}} do
	for degree=0,359 do
		local a=math.rad(degree)
		for _,y in {6,36,128} do
			local origin=r.Vector3.new(point[1],y,point[2])
			local dx,dz=math.sin(a),math.cos(a)
			local edge=math.min((1024-math.sign(dx)*origin.X)/math.max(math.abs(dx),1e-8),
				(1024-math.sign(dz)*origin.Z)/math.max(math.abs(dz),1e-8))
			assert(hits(origin,r.Vector3.new(dx,-(y+.08)/edge,dz),edge),"Borda exposta "..tostring(origin).." "..degree)
			rays+=1
		end
	end
end
print("PASS | Linhas de visão até a borda interceptadas pelo relevo",rays)
-- A mesma classe usada pelo servidor. Verifica rotação rígida, separação, retorno
-- depois de minerar, ausência de etiquetas e rotas de acesso.
local layout=luau.load(game.ServerScriptService.MineLayout.Source,{environment=env})().new(nodes,rng,game.ServerStorage)
local count,outside=0,0
local ranges={}
for _,node in nodes do ranges[node]={minX=100,maxX=-100,minZ=100,maxZ=-100} end
for _,obj in yard.Depositos:GetDescendants() do assert(not obj:IsA("BillboardGui")) end
for cycle=1,250 do
	for _,node in nodes do
		local last=node.CFrame.Position
		local model=node.Parent
		local child=model:FindFirstChild("Entulho")
		local localCF=node.CFrame:ToObjectSpace(child.CFrame)
		local mockPlayer=r.Vector3.new(15,0,-39)
		layout.hide(node)
		assert(model.Parent==game.ServerStorage and layout.place(node,{mockPlayer}))
		local p=node.CFrame.Position
		assert(model.Parent==yard.Depositos and (p-last).Magnitude>=35.999 and (p-mockPlayer).Magnitude>=8)
		assert((node.CFrame:ToObjectSpace(child.CFrame).Position-localCF.Position).Magnitude<.001)
		assert(seen[key(math.round(p.X),math.round(p.Z))],node.Name.." "..tostring(p))
		for _,other in nodes do
			if other~=node and (cycle>1 or table.find(nodes,other)<table.find(nodes,node)) then
				assert((p-other.CFrame.Position).Magnitude>=17.999,"Perto de outra pilha")
			end
		end
		local a=ranges[node]
		a.minX=math.min(a.minX,p.X) a.maxX=math.max(a.maxX,p.X)
		a.minZ=math.min(a.minZ,p.Z) a.maxZ=math.max(a.maxZ,p.Z)
		local clear=true
		for _,pit in yard.C_Cavas:GetChildren() do
			if (p-pit:GetAttribute("Centro")).Magnitude<19.5 then clear=false end
		end
		if clear then outside+=1 end
		count+=1
	end
end
for _,a in ranges do
 assert(a.minX< -60 and a.maxX>60 and a.minZ< -60 and a.maxZ>60,"Distribuição limitada")
end
assert(outside>count*.55)
print("PASS | Posições válidas",count,"fora dos quatro veios",outside,"todas as pilhas cruzaram o mapa")

-- Janelas independentes por volta. Não se aceita o relógio do cliente.
local total=0
for i=1,3000 do
	local level=(i-1)%5+1
	local q=Q.new(rng,C.Tools[level],10)
	local d=q.info
	assert(#d.targets==({3,3,3,2,1})[level] and q.hit==nil)
	assert(d.period==1.42 and d.window==({.22,.28,.34,.34,.34})[level])
	Q.input(q,d.id-1,1,"Strike",11)
	Q.input(q,d.id,2,"Strike",11)
	Q.input(q,d.id,1,"F",11)
	assert(q.step==1 and q.hit==nil)
	for j,phase in d.targets do
		local t=d.start+(j-1+phase)*d.period
		if j>1 then assert(math.abs(phase-d.targets[j-1])>.14) end
		Q.expire(q,t)
		assert(Q.input(q,d.id,j,"Strike",t))
		assert(not Q.input(q,d.id,j,"Strike",t+.04))
		if j<#d.targets then assert(q.hit==nil) end
		local edge={info=d,step=j}
		assert(Q.input(edge,d.id,j,"Strike",t-d.window*.5+.001))
		local early={info=d,step=j}
		Q.input(early,d.id,j,"Strike",t-d.window*.5-.001)
		assert(early.hit==false)
		local stale={info=d,step=j}
		Q.expire(stale,t+d.window)
		assert(stale.hit==false)
		total+=1
	end
	assert(q.hit==true)
end
print("PASS | 3.000 relógios",total,"voltas, erros, prazo, ordem e repetição")
-- Enumera todos os pesos de cada pá e prova que o veio preserva o melhor dos dois.
for i,tool in C.Tools do
	local d=E.load({shovel=i})
	local counts={0,0,0,0,0}
	for j=1,C.Mining.weights do
		local mock={NextInteger=function(_,a,b) return b==C.Mining.weights and j or a end}
		local tier=E.digRoll(d,false,mock,true)
		counts[tier]+=1
	end
	for j,n in counts do assert(n==tool.odds[j]) end
	local rolls={1,C.Mining.weights,3}
	local mock={NextInteger=function() return table.remove(rolls,1) end}
	assert(E.digRoll(d,true,mock,true)==5)
	assert(E.digRoll(d,true,mock,false)==1)
	assert(C.count(d)==0)
	print(tool.name,table.unpack(counts))
end
print("PASS | 50.000 resultados, veios e inventário sem crédito antecipado")

