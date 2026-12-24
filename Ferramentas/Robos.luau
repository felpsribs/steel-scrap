-- Verifica os pacotes incorporados ao jogo sem exigir uma GPU nem acesso à nuvem.
local fs,r,luau=require("@lune/fs"),require("@lune/roblox"),require("@lune/luau")
local g=r.deserializePlace(fs.readFile("Steel Scrap.rbxl"))
local shared=g.ReplicatedStorage.Steel
local function load(module,env)
	return luau.load(module.Source,{debugName=module.Name,environment=env or table.clone(r)})()
end
local C,Robot,Cascos=load(shared.Config),load(shared.Robot),load(shared.Cascos)
local E=load(g.ServerScriptService.Economy,{game=g,require=function(m) assert(m==shared.Config) return C end})
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local values={}
for i=1,#alphabet do values[alphabet:byte(i)]=i-1 end
local function bytes(folder)
	local chunks={}
	for i=1,folder.Count.Value do chunks[i]=folder[tostring(i)].Value end
	local str=table.concat(chunks):gsub("=+$","")
	local buf=buffer.create(math.floor(#str*6/8))
	local n,bits,index=0,0,0
	for i=1,#str do
		n,bits=n*64+values[str:byte(i)],bits+6
		if bits>=8 then
			bits-=8
			buffer.writeu8(buf,index,bit32.rshift(n,bits))
			index+=1
			n=bit32.band(n,2^bits-1)
		end
	end
	return buf
end
local d=E.load({style=8,credits=4000,number=42,paint=2,forged={LeftArm={Broca=true}},models={LeftArm="Broca"}})
assert(d.robot=="Rebite" and d.models.LeftArm=="Broca" and not next(d.garage))
assert(not E.act(d,"Customize","style",2))
assert(not E.act(d,"EquipRobot","Onix"))
assert(not E.act(d,"BuyRobot","Clássico"))
assert(not E.act(d,"BuyRobot","Rebite"))
assert(not E.act(E.load(),"BuyRobot","Onix"))
assert(not E.act(d,"ApplyBuild",C.starter("Onix")))
assert(E.act(d,"BuyRobot","Onix") and d.credits==3650)
assert(d.robot=="Onix" and d.paint==1 and d.number==7 and d.models.LeftArm=="Base")
assert(not E.act(d,"MountModel",3,"Broca") and not E.act(d,"BuyRobot","Onix"))
d.scrap={18,9,5,0,0}
assert(E.act(d,"ForgeModel",4,"Pistao"))
assert(E.act(d,"MountModel",4,"Pistao"))
assert(E.act(d,"Craft",1,2) and E.act(d,"Equip",1,2))
local balance=d.credits
d=E.load(d)
assert(E.act(d,"EquipRobot","Rebite"))
assert(not E.act(d,"BuyRobot","Onix") and d.credits==balance)
assert(d.models.LeftArm=="Broca" and d.parts.Head==1 and d.paint==2 and d.number==42)
assert(not C.owns(d,"RightArm","Pistao") and d.bag.Head[2]==0)
assert(E.act(d,"EquipRobot","Onix") and d.models.RightArm=="Pistao" and d.parts.Head==2)
assert(d.credits==balance and d.bag.Head[2]==1)
print("PASS | Compra única, saldo, inventário por robô, troca, migração e recarga do perfil")
d=E.load({credits=6000})
local stats=C.stats(d)
local countRobots=0
for _,id in C.RobotOrder do
	-- A garagem aceita cinco robôs. Cada chassi é comprado em um perfil próprio.
	d=E.load({credits=6000})
	if id~="Rebite" then assert(E.act(d,"BuyRobot",id)) end
	local fighter=C.fighter(E.load(d))
	for key,value in stats do assert(fighter.stats[key]==value) end
	local spec=fighter.spec
	local info=C.Robots[id]
	assert(id==spec.robot and info.paint==spec.color and spec.style==info.rig)
	local bot=Robot.build(nil,r.CFrame.identity,spec)
	local joints={}
	for _,obj in bot:GetDescendants() do
		if obj:IsA("Motor6D") then joints[obj.Part1.Name]=true end
	end
	local count,total=0,0
	for _,key in {"Leve","Industrial","Blindada","Engate","Nucleo","Broca","Pistao","Marreta"} do joints[key]=true end
	local colors=Cascos.decode(bytes(shared.Cascos[spec.robot]),nil,function(bone,vertices,center,palette,n,face)
		assert(joints[bone] and n>0 and n<=20000 and center.Magnitude<3,bone)
		joints[bone]=nil
		count+=1
		total+=n
		for _=1,n do
			local i,j,k,c=face()
			local a,b,v=vertices[i],vertices[j],vertices[k]
			assert(palette[c] and (a-b):Cross(v-b).Magnitude>0,bone)
		end
	end)
	assert(colors[1]==spec.color and count==23 and not next(joints))
	for _,action in {"Preview","Walk","Left","Right","KO","Special"} do
		Robot.pose(bot,action,.5,1)
	end
	bot:Destroy()
	countRobots+=1
	print(info.name,count,"malhas",total,"triângulos")
end
assert(countRobots==7)
for i=1,#C.Foes do assert(C.Robots[C.foe(i).spec.robot]) end
print("PASS | 161 malhas de corpo, engates, núcleos, braços e pernas validadas")
