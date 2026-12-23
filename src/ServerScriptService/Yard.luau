-- Doca de desmonte 09. Frente local +Z, alturas em studs.
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local function A(x,y,z) return R(math.rad(x),math.rad(y),math.rad(z)) end
local up,front=A(0,0,90),A(0,90,0)
local M=Enum.Material
local rust,metal,plate,neon=M.Metal,M.Metal,M.DiamondPlate,M.Neon
local hex=Color3.fromHex
local tar,iron,steel,edge=hex("171D25"),hex("394352"),hex("76818A"),hex("B7BCC0")
local oxide,clay,brass,gold=hex("89442F"),hex("50403B"),hex("C47E2C"),hex("F1AF45")
local red,blue,white=hex("AC4336"),hex("27657A"),hex("D3C5A8")
local hot,ember,ice=hex("FFE6AC"),hex("FF641C"),hex("53ECFF")
local scrap={iron,steel,oxide,hex("61514B"),hex("5D6B73"),hex("6B392C"),hex("49444A")}
local sides={-1,1}

local function build(yard,data,portal)
	local rng=Random.new(90927)
	local function rnd(a,b) return rng:NextNumber(a,b) end
	local function pick(t) return t[rng:NextInteger(1,#t)] end
	local parent,base,k=yard,F(),1
	local function folder(name,root,kind)
		local p=Instance.new(kind or "Folder")
		p.Name,p.Parent=name,root or yard
		return p
	end
	local function space(cf,scale,fn,...)
		local before,size=base,k
		base=base*(cf.Rotation+cf.Position*k)
		k*=scale
		fn(...)
		base,k=before,size
	end
	local function part(name,cf,w,h,d,c,m,shape,solid)
		local p=Instance.new(shape=="w" and "WedgePart" or "Part")
		p.Name,p.Size=name,V(w,h,d)*k
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,solid==true,false,solid==true
		p.CFrame=base*(cf.Rotation+cf.Position*k)
		p.Material,p.Color=m or metal,c
		p.CastShadow=m~=neon and p.Size.Magnitude>4 and p.CFrame.Position.Magnitude<146 and h*k>.45
		if shape=="c" then p.Shape=Enum.PartType.Cylinder
		elseif shape=="b" then p.Shape=Enum.PartType.Ball end
		p.Parent=parent
		return p
	end
	local function box(name,x,y,z,w,h,d,c,m,a,solid)
		return part(name,F(x,y,z)*(a or F()),w,h,d,c,m,nil,solid)
	end
	local function disk(x,y,z,d,h,c,axis,m,name)
		return part(name or "Disco",F(x,y,z)*(axis or up),h,d,d,c,m,"c")
	end
	local function rod(a,b,d,c,m,name)
		local delta=b-a
		local aim=CFrame.lookAt((a+b)/2,b,math.abs(delta.Unit.Y)>.98 and V(0,0,1) or V(0,1,0))
		return part(name or "Tubo",aim*front,delta.Magnitude,d,d,c,m,"c")
	end
	local function cable(points,d,c)
		local prev=points[1]
		for i=2,#points do
			local p,q=points[i-1],points[i]
			local a,b=points[i-2] or p,points[i+1] or q
			local steps=(q-p).Magnitude>4 and 4 or 2
			for j=1,steps do
				local t=j/steps
				local nextPoint=p+(q-a)*(.5*t)+(a*2-p*5+q*4-b)*(.5*t*t)+(p*3-a-q*3+b)*(.5*t*t*t)
				rod(prev,nextPoint,d,c or tar,metal,"Cabo")
				prev=nextPoint
			end
		end
	end
	local function fx(p,t)
		p:SetAttribute("YardFX",t)
		return p
	end
	local function solid(x,y,z,w,h,d,a)
		local b=box("Colisão",x,y,z,w,h,d,iron,metal,a,true)
		b.Transparency,b.CastShadow=1,false
		return b
	end
	local function sign(cf,w,h,t,c,bg)
		local p=part("Identificação",cf*A(0,180,0),w,h,.12,bg or tar,metal)
		local gui=Instance.new("SurfaceGui")
		gui.CanvasSize,gui.LightInfluence,gui.MaxDistance=Vector2.new(w*54,h*54),.24,180
		gui.Parent=p
		local text=Instance.new("TextLabel")
		text.Size,text.BackgroundTransparency=UDim2.fromScale(1,1),1
		text.Text,text.TextColor3,text.TextScaled,text.Font=t,c,true,Enum.Font.GothamBlack
		text.Parent=gui
		return p
	end
	local function arc(x,y,z)
		local p=fx(disk(x,y,z,.22,.4,ice,F(),neon,"Contato"),"Arc")
		p:SetAttribute("Gap",1.36*k)
		disk(x+1.48,y,z,.38,.5,oxide,F())
	end
	-- O importador do place grava os IDs permanentes gerados pelo Studio.
	-- Para reconstruir no servidor, clonamos os mesmos protótipos salvos.
	local definitions={
		Cranio={"86385286123321","114108581692101",V(6.85883,8,6.65081)},
		Mao={"133340830673394","134205222239895",V(3.51653,5.05392,4)},
		Torax={"115302284263569","82074974889663",V(11.80884,9.53345,8)},
		Motor={"130021530235893","96693696548414",V(7.12092,6.7029,11)},
		Sentinela={"102302555302546","85703491785030",V(43.09921,38.56079,30)},
		Braco={"134195545922686","95663675501909",V(3.34537,11,4.76844)},
		Estrutura={"106035882868828","96931394041455",V(6.96747,7,6.74981)},
		Reserva={"72891416244012","93062817605427",V(40.90005,36,26.00791)},
	}
	local storage=game:GetService("ServerStorage")
	local bank=storage:FindFirstChild("PecasFundidas") or folder("PecasFundidas",storage)
	local function mesh(id,cf,scale,color)
		local template=bank:FindFirstChild(id)
		local def=definitions[id]
		if not template then
			template=Instance.new("MeshPart")
			template.Name,template.MeshId=id,"rbxassetid://"..def[1]
			template.TextureID="rbxassetid://"..def[2]
			template:SetAttribute("PecaDoca",id)
			template.InitialSize,template.Size=def[3],def[3]
			template.Anchored,template.CanCollide,template.CanTouch,template.CanQuery=true,false,false,false
			template.Material=M.SmoothPlastic
			template.Parent=bank
		end
		local p=template:Clone()
		p.CFrame=base*(cf.Rotation+cf.Position*k)*A(0,180,0)
		p.Size=def[3]*scale*k
		p.Color=color or hex("B2ABB0")
		p.Color=p.Color:Lerp(white,(id=="Sentinela" or id=="Reserva" and cf.Y>18) and 0 or .45)
		if id=="Cranio" then p.Color=p.Color:Lerp(iron,.26) end
		p.CastShadow=p.Size.Magnitude>4 and p.CFrame.Position.Magnitude<160
		p.Parent=parent
		return p
	end
	local function cast(id,cf,scale)
		local frame=Instance.new("CFrameValue")
		frame.Name=id
		frame.Value=base*(cf.Rotation+cf.Position*k)
		frame:SetAttribute("Escala",k*(scale or 1))
		frame.Parent=parent
		return frame
	end
	local function champion(name,cf,scale,fn)
		local old=parent
		parent=folder(name,old,"Model")
		parent:SetAttribute("Champion",true)
		space(cf,scale,fn)
		parent=old
	end
	local patina={hex("ACA29D"),hex("807879"),hex("B5B7BB"),hex("877C77"),hex("8E919F"),hex("665E5F")}
	local function pile(x,z,r,h,n)
		-- A base é uma carcaça aberta com tubos atravessados, e não um volume pétreo.
		local far=n<20
		local core=mesh("Estrutura",F(x,h*.24,z)*A(rnd(-17,18),rnd(-180,180),rnd(-12,12)),
			V(r*.203,h*.163,r*.195),pick(patina))
		core.CastShadow=not far
		local ids={"Motor","Torax","Braco","Cranio","Mao","Estrutura"}
		local pieces={"Cilindro","Cabina","Sapata","Bracal","Ombro","Garra","Coletor","Chicote","Couraca","Bacia","Canela","Redutor","Inversor"}
		local offset=rng:NextInteger(0,30)
		local count=far and 3 or 8
		for j=1,count do
			local a=j*2.4+offset
			local f=math.sqrt((j-.35)/count)
			local id=ids[1+(j+offset)%#ids]
			local d=definitions[id][3]
			local size=r*rnd(.43,.83)*(far and 1.1 or 1)
			local cf=F(x+math.sin(a)*r*.8*f,h*(.96-.84*f),z+math.cos(a)*r*.78*f)
			local yaw=math.deg(a)+rnd(-47,49)
			local pose=A(rnd(-62,43),yaw,rnd(-78,77))
			mesh(id,cf*pose,size/math.max(d.X,d.Y,d.Z),pick(patina))
		end
		if far then return end
		for j=1,22 do
			local a=2.4*j+offset+.8
			local f=math.sqrt(j/22)
			local px,pz=math.sin(a)*r*f,math.cos(a)*r*f
			local cf=F(x+px*.93,math.max(.28,h*(.92-.99*f)),z+pz*.93)*A(rnd(-83,81),math.deg(a),rnd(-64,87))
			local id=pieces[1+(j+offset)%#pieces]
			cast(id,cf,rnd(.53,1.33)*r/14)
		end
		solid(x,h*.31,z,r*1.45,h*.81,r*1.39)
	end
	local function gear(speed,scale)
		-- A coroa é usinada no plano XZ. Seu eixo Y deve coincidir com
		-- o eixo Z do mancal, inclusive antes do primeiro passo da animação.
		local frame=cast("Redutor",A(90,0,0),scale)
		frame:SetAttribute("Rotor",base)
		frame:SetAttribute("Giro",speed)
	end
	local function piston(a,b)
		cast("Cilindro",F(a),(b-a).Magnitude/8.4)
	end
	local function track(x,z,length,yaw,width)
		space(F(x,0,z)*A(0,yaw,0),1,function()
			box("Lastro",0,.022,0,width,.043,length,hex("938679"),M.Concrete)
			for _,s in sides do
				box("Trilho",s*width*.32,.093,0,.28,.15,length,hex("554E4A"))
				for j=1,math.floor(length/7) do
					if j%5~=0 then box("Pintura",s*(width*.5-.45),.065,j*7-length/2-3,.24,.038,4.65,brass,rust) end
				end
			end
			for i=1,math.floor(length/5) do
				box("Dormente",0,.067,i*5-length*.5-2.5,width*.77,.06,.63,hex("645A55"),metal)
			end
		end)
	end
	parent=folder("F_Horizonte")
	cast("Ceu",F())
	cast("Terreiro",F())
	box("Pátio",0,-1,0,200,2,184,hex("8C7D70"),M.Ground,nil,true)
	box("Planície",0,-6.16,0,1044,12,1044,clay,M.Rock)
	-- Fecha a vista acima dos telhados em zoom alto sem levantar o perfil próximo.
	for i=1,16 do
		part("Espigão",A(0,i*22.5,0)*F(0,18,-747),330,144,66,hex("939BB3"),M.Slate)
	end
	for i=1,30 do
		local h=rnd(160,182)
		part("Serra",A(0,i*12,0)*F(0,-13,-385)*A(3,rnd(-7,7),rnd(-13,13)),151,h,115,hex("717C96"),M.Slate)
		part("Escória",A(0,i*12+7,0)*F(0,1,-232)*A(8,6,rnd(-38,46)),93,rnd(37,97),97,hex("596171"),M.Rock,"w")
	end
	local function crane(height,length)
		local c=hex("695D55")
		for _,s in sides do
			for _,t in sides do box("Montante",s*3,height/2,t*3,.95,height,.95,c,rust) end
			for i=1,math.floor(height/8) do
				local y=(i-1)*8
				local a=i%2==0 and 3 or -3
				rod(V(a,y,3*s),V(-a,y+8,3*s),.56,iron)
				rod(V(3*s,y,a),V(3*s,y+8,-a),.56,iron)
			end
		end
		for _,y in {height,height+4} do box("Lança",length*.31,y,0,length,.75,3,c,rust) end
		for i=1,math.floor(length/5) do
			local x=5*i-length*.19
			rod(V(x-5,height,1.53),V(x,height+4,1.53),.52,iron)
		end
		box("Cabine",0,height-3,0,10,6.4,8,brass,rust)
		box("Vidro",0,height-2.7,4.11,8.7,3,.21,tar)
		box("Contrapeso",-length*.16,height-2,0,8,7,7,steel,plate)
		rod(V(-length*.18,height+4,0),V(0,height+17,0),.4,tar)
		rod(V(0,height,0),V(0,height+17,0),1,c)
		rod(V(0,height+17,0),V(length*.78,height+4,0),.43,tar)
		local x=length*.69
		for _,s in sides do
			rod(V(x+1.3*s,height,0),V(x+s,height-22,0),.19,tar)
			rod(V(x,height-25,0),V(x+2*s,height-29,0),.71,iron)
			rod(V(x+2*s,height-29,0),V(x+s,height-31,0),.58,steel)
		end
		box("Talha",x,height-23,0,5,4,3,brass,plate)
		for i=-1,1 do box("Perigo",x+i*1.35,height-23,1.52,.66,3.6,.14,tar,metal,A(0,0,-24)) end
		box("Projetor",x,height-.6,0,4,.68,2,iron,metal)
		local p=box("Baliza",0,height+17.6,0,1.2,1.2,1.2,ember,neon)
		p:SetAttribute("Pisca",2.6)
	end
	local function mill(x,z,w,h)
		box("Fundição",x,h*.48,z,w,h,38,iron,rust)
		for _,s in sides do
			box("Telhado",x+s*w*.25,h+1.4,z,w*.54,1.51,43,tar,plate,A(0,0,-s*10))
		end
		for i=-3,3 do
			local px=x+w*i*.135
			box("Esquadria",px,h*.66,z+19.21,w*.11,6,.41,tar)
			box("Janela",px,h*.66,z+19.52,w*.091,4.64,.24,i%4==0 and brass or steel,i%4==0 and neon or metal)
			box("Viga",px-w*.065,h*.5,z+19.51,.78,h,1.5,oxide)
		end
	end
	for j=0,3 do
		space(A(0,j*90,0)*F(0,0,j%2==0 and -92 or -100),1,function()
			solid(0,15,0,205,32,1)
			for i=-5,5 do
				local x=i*18
				box("Muro",x,2.27,-.91,18,4.61,2.2,hex("53545D"),M.Concrete)
				box("Perfil",x+8.73,4,-.35,.54,9,1,oxide,rust)
				if (i+j)%4==0 then
					box("Grade",x,6,-.2,17.8,3.7,.28,iron,plate,A(0,0,i*.91))
				else
					for _,s in sides do rod(V(x-9,6+s*1.9,0),V(x+9,6-s*1.9,0),.17,steel) end
				end
				if i%2==0 then pile(x,-23,24,rnd(12,31),15) end
			end
			for _,y in {4.69,8.12} do rod(V(-99,y,0),V(99,y,0),.28,iron) end
			mill(j%2==0 and 53 or -29,-74,86,28+j*4)
			for i=1,2 do
				local x,z,h=52+i*14-j*20,-67,rnd(42,82)
				disk(x,h/2,z,8,h,iron,nil,rust)
				for t=1,3 do disk(x,h-t*5,z,8.43,1.61,oxide) end
				fx(disk(x,h,z,8.89,1.34,tar),"Stack")
			end
		end)
	end
	space(F(-93,0,-59)*A(0,20,0),1.17,crane,57,54)
	space(F(42,0,-90)*A(0,215,0),1.14,crane,58,61)
	space(F(-129,0,65)*A(0,14,0),1,crane,49,58)
	space(F(109,0,104)*A(0,162,0),1,crane,56,83)

	-- Passarelas, suportes e chaminés mais próximos que as silhuetas.
	for i,p in {{55,-64,53},{78,-72,62},{-63,-73,39},{95,-43,51}} do
		local x,z,h=table.unpack(p)
		disk(x,h*.5,z,5.3,h,iron,nil,metal)
		for _,s in sides do
			for _,t in sides do
				box("Treliça",x+s*3.6,h*.41,z+t*3.6,.59,h*.82,.59,iron)
			end
			for k=0,math.floor(h*.082)-1 do
				local a=k%2==1 and 3.6 or -3.6
				rod(V(x+a,10*k,z+s*3.6),V(x-a,10*k+10,z+s*3.6),.5,steel)
				rod(V(x+s*3.6,10*k,z+a),V(x+s*3.6,10*k+10,z-a),.48,steel)
			end
		end
		for _,y in {h*.8,h*.92,h-.43} do disk(x,y,z,5.91,.65,iron) end
		fx(disk(x,h,z,5.71,.51,tar),"Stack")
	end
	mill(67,-65,57,27)
	cable({V(54,19,-35),V(54,28,-42),V(51,30,-45),V(45,29,-44),V(44,17,-36)},1.54,iron)

	parent=folder("Trilhos")
	track(-18,49,71,4,8)
	track(23,26,61,-17,7)
	track(-2,-61,153,84,8.4)
	for i=1,164 do
		local x,z=rnd(-96,96),rnd(-88,88)
		local a=A(0,rnd(-85,85),0)
		if i%4==0 then
			local d=rnd(2,9)
			disk(x,.034,z,d,.054,tar,up,metal,"Óleo")
			disk(x+d*.36,.04,z+1,d*.64,.06,iron,up,metal,"Mancha")
		else
			local w,d=rnd(1.74,6),rnd(2.42,8)
			box("Remendo",x,rnd(.067,.095),z,w,.094,d,pick({hex("988D82"),hex("8A8380"),hex("787377"),hex("A09B92")}),i%3==0 and plate or M.Concrete,a)
			if i%3==0 then
				for _,s in sides do
					local v=a*V((w*.5-.23)*s,0,d*.5-.23)
					disk(x+v.X,.21,z+v.Z,.33,.1,steel)
				end
			end
		end
	end
	for i=1,76 do
		local x,z=rnd(-89,89),rnd(-78,77)
		if (x+8)^2+(z+9)^2>720 then
			cast("Limalha",F(x,.072,z)*A(0,rnd(0,360),0),rnd(.41,1.33))
		end
	end
	for i,p in {{-6,59},{5,43},{-1,26},{10,49},{-9,44},{-14,63},{-4,35},{2,58},{11,61},{8,25},{-1,51},
		{13,39},{8,65},{-19,52},{-10,58},{9,54},{4,29},{-8,64},{-21,48},{-14,31}} do
		local w,d=rnd(2,5.2),rnd(3.4,8)
		local a=A(rnd(-.7,.7),rnd(-26,23),rnd(-1,1))
		box("Junta",p[1],.096,p[2],w,.13,d,pick({hex("7D7168"),hex("877E7A"),hex("716F72")}),i%3==0 and plate or M.Concrete,a)
		if i%3==2 then cast("Limalha",F(p[1]+1,.12,p[2]-1)*a,.71) end
	end
	for i,p in {{-13,69},{13,66},{-19,64},{17,61},{-19,50},{29,32},{24,8},{-33,12}} do
		space(F(p[1],0,p[2])*A(0,i*107,0),1,function()
			cast("Redutor",F(0,.35,0)*A(-6,0,8),.64)
			cast("Limalha",F(1,.12,1),.92)
			cast("Couraca",F(1,.46,1)*A(-18,14,-4),.61)
			mesh(i%2==0 and "Braco" or "Motor",F(.23,.42,-1.31)*A(-13,47,77),.31,hex("817772"))
		end)
	end
	-- A mesa continua transitável fora dos apoios. O anel externo guia a circulação.
	space(F(-8,0,-9),1,function()
		disk(0,.1,0,54,.36,iron,nil,plate)
		disk(0,.24,0,49,.18,steel)
		disk(0,.31,0,48,.17,iron,nil,plate)
		disk(0,.36,0,44,.16,hex("6C6361"),nil,metal)
		cast("Mesa",F(0,.465,0))
		for i=1,40 do
			local a=i*math.pi/20
			part("Segmento",R(0,a,0)*F(0,.37,25.5),3.55,.18,1.8,i%5==0 and steel or iron,plate)
			if i%2==1 then disk(23*math.sin(a),.44,23*math.cos(a),.51,.13,steel) end
		end
	end)

	parent=folder("Lutadores")
	champion("09 Quebra-Mar",F(-8,.46,-9),1.11,function()
		local preview=mesh("Reserva",F(-1,17.97,0)*A(0,-8,9),1,hex("F1C596"))
		preview:SetAttribute("Previa","Apoios09")
		cast("Cabine09",F())
		cast("Apoios09",F())
		solid(-1,7,-.5,17,14,12)
		solid(-13.4,3.2,9.4,16.3,6.7,6.9,A(0,-17,0))
		solid(-5,2.88,-10,6.52,6.4,13)
		solid(15.7,2.95,4.6,8.7,6.84,10.3,A(0,28,0))
		fx(disk(12.26,15,6,.18,.22,ember,F(),neon),"Crown")
	end)
	champion("16 Escafandro",F(-56,0,11)*A(0,24,0),1,function()
		mesh("Cranio",F(0,6.4,0)*A(-22,10,-46),2.6)
		mesh("Mao",F(10,2.3,6)*A(58,12,20),1.92)
		cast("Chicote",F(4,1,5)*A(11,20,0),1.45)
		solid(0,5,0,16,13,16)
		solid(10,1,6,6,5,6)
		arc(5,1.92,9.4)
	end)
	champion("43 Viúva",F(61,0,-31)*A(0,-42,0),1,function()
		mesh("Torax",F(0,7,0)*A(22,11,-28),2.42)
		mesh("Braco",F(-12,6,0)*A(12,0,-17),1.8)
		mesh("Cranio",F(8,13,3)*A(-8,-24,-29),1.35)
		cast("Chicote",F(7,8,6)*A(170,0,7),1.8)
		fx(rod(V(11,4,5),V(11.21,3.3,5),.18,brass),"Wire")
		solid(0,6,0,26,16,16)
	end)
	champion("71 Sentinela",F(-85,22,-111)*A(0,35,-9),1,function()
		mesh("Sentinela",F(),V(1.52,2.36,1.7),hex("393F51"))
	end)
	mesh("Reserva",F(21,19,-130)*A(1,-24,-8),1.54,hex("3F4251"))
	mesh("Sentinela",F(117,24,-111)*A(-17,-41,-10),V(2,2.46,1.9),hex("414357"))
	champion("35 Fornalha",F(55,0,75)*A(0,202,0),1,function()
		mesh("Torax",F(0,5,0)*A(-12,9,15),1.69,hex("AD8069"))
		mesh("Motor",F(1,6,6),1.08)
		mesh("Cranio",F(-2,13,1)*A(12,8,18),1.35)
		fx(disk(1,6,11.97,.71,.12,ember,front,neon),"Fault")
		cast("Cilindro",F(7,2,3),1.2)
		solid(0,6,2,17,13,17)
	end)

	parent=folder("Triagem")
	for _,p in {{-84,4,15,18},{-65,41,17,14},{-44,62,15,12},{-82,75,15,18},
		{-77,-56,18,16},{-54,-31,13,11},{-20,-74,12,12},{29,-77,15,15},
		{70,-63,12,16},{86,-18,14,18},{66,2,16,17},{84,59,17,16},{31,74,10,9},
		{-45,8,12,15},{-39,26,15,20},{-31,46,11,8},{51,34,16,18},{38,45,12,11}} do
		pile(p[1],p[2],p[3],p[4],28)
	end
	mesh("Motor",F(-35,16,27)*A(-22,21,-18),1.3)
	mesh("Motor",F(-42,14,27)*A(-25,18,26),1.16)
	mesh("Cranio",F(31.1,9.81,43)*A(-10,-32,-18),1.21)
	mesh("Braco",F(-29,2.47,38)*A(69,21,-34),1.39)
	mesh("Mao",F(-25,1.25,43)*A(65,25,-75),1.35)
	cast("Redutor",F(-30,9.42,34)*A(54,6,-17),1.42)
	cast("Cilindro",F(-33,2,41)*A(17,3,-69),1.13)
	for i,t in {{-34,58,28},{-73,-39,62},{-28,-66,12},{68,56,-129},{64,22,-45},{-75,60,89},{33,-67,-19},{79,-47,-36}} do
		space(F(t[1],0,t[2])*A(0,t[3],0),1,function()
			mesh(i%2==0 and "Motor" or "Mao",F(0,1.62,0)*A(-20,25,61),i%2==0 and .52 or .86)
			cast("Redutor",F(3,.35,1)*A(7,0,-6),.67)
			cast("Coletor",F(-3,.62,2)*A(-8,20,21),.65)
			solid(0,1,0,4.9,3.8,4)
		end)
	end
	for i,t in {{-15,60},{15,56},{-29,23},{45,14}} do
		space(F(t[1],0,t[2])*A(0,i*71,0),1,function()
			fx(disk(0,.53,0,1.55,.18,ember,nil,neon),"Fire")
			cast("Coletor",F(-1,.14,1)*A(3,24,5),.42)
			cast("Couraca",F(.82,.24,-1)*A(8,0,9),.64)
			mesh("Braco",F(1.12,.46,.52)*A(83,5,52),.31,hex("575262"))
			solid(0,.56,0,2.15,1.15,2.16)
		end)
	end
	-- Área de corte. Eixos, garras e um braço preso no cavalete.
	space(F(-47,0,-65)*A(0,16,0),1,function()
		for _,s in sides do
			box("Prensa",s*12,12,0,3,24,4,oxide,rust,nil,true)
			piston(V(s*12,5,2.3),V(s*12,23,2.3))
			rod(V(s*12,14,0),V(s*5,23,0),1.5,iron)
			rod(V(0,24,s),V(0,15,s),.46,tar)
		end
		disk(0,15,0,.86,2.54,steel,front,metal,"Eixo")
		box("Ponte",0,24,0,31,3,5,brass,rust)
		fx(sign(F(0,24,2.7),14,2.48,"CORTE   03",white),"Sheet")
		space(F(0,15,0)*A(0,0,15),1,gear,.38,.79)
		mesh("Braco",F(0,9.76,0)*A(2,6,-8),1.05)
		mesh("Mao",F(-.51,4,0)*A(2,11,0),1.38)
		solid(0,4,0,6,9,6)
		arc(-1,5,3.92)
		fx(box("Luminária",4,21.8,2.63,4,.42,.78,hot,neon),"Lamp")
	end)
	local triagem=parent
	parent=folder("Compressor09",triagem,"Model")
	-- Recuado para deixar livre o corredor entre a face do compressor e a doca.
	space(F(16,0,-42)*A(0,-13,0),1,function()
		solid(0,3,.46,10,6,6.92)
		local preview=mesh("Motor",F(0,3.06,0)*A(0,90,0),V(.81,.92,.90))
		preview:SetAttribute("Previa","Compressor")
		cast("Compressor",F())
		-- Duas coroas de 18 dentes. A defasagem leva o centro do dente
		-- esquerdo (7,5°) ao centro do vão direito quando os eixos se alinham.
		space(F(-2.35,3.07,3.51),1,gear,.79,.83)
		space(F(2.35,3.07,3.51)*A(0,0,-5),1,gear,-.79,.83)
		for _,x in {-2.92,0,2.92} do
			fx(disk(x,x==0 and 11 or 9.8,0,.16,.16,steel),"Steam").Transparency=1
		end
		fx(disk(-4.66,.92,3.38,.16,.16,tar),"Drip").Transparency=1
	end)
	parent=triagem
	for _,p in {{-84,25,84},{-74,-78,19},{56,-81,-8},{87,26,-94},{-29,84,180}} do
		space(F(p[1],0,p[2])*A(0,p[3],0),1,function()
			box("Contêiner",0,4,0,21,8,9,pick({blue,red,oxide}),rust,nil,true)
			for i=-6,6 do box("Nervura",i*1.54,4,4.56,.63,7.5,.3,iron,plate) end
			for _,s in sides do box("Travessa",0,4+3.69*s,4.71,21,.63,.54,steel) end
			sign(F(-5,5,4.85),7,2.8,"SS   /   09",white)
		end)
	end
	-- Parede posterior sólida. Escavações não surgem atrás do portal.
	local door=F(35,0,-13)*A(0,-19,0)
	portal(door,"Shop")
	space(door,1,function()
		cast("Doca",F())
		local function backing(name,x,y,z,w,h,d,c,a)
			local p=box(name,x,y,z,w,h,d,c,metal,a,true)
			p:SetAttribute("Previa","Doca")
		end
		backing("Recuo",0,7,-15,32,14,1,iron)
		backing("Fachada",0,13.17,-5.5,32,6.9,16,iron)
		for _,s in sides do
			backing("Ombreira",s*13.21,5,-5,10.54,10,16,iron)
			backing("Chanfro",s*7.56,9,-5,3.36,2.14,16,steel,A(0,0,-s*45))
			for i=1,3 do
				cable({V(15*s,12+i,0),V(19*s,11+i,-2),V(21*s,7+i,-3),V(23*s,4,-4),V(22*s,0,-11)},.22,tar)
			end
			cast("Inversor",F(5.91*s,3.53,-7)*A(0,90,0),.78)
			fx(box("Sinal",s*5.45,3.57,-4.05,.31,.16,.13,ice,neon),"Live")
			disk(5.03*s,.56,-1,1.32,1.23,iron,nil,plate)
		end
		fx(disk(5,17.68,-4,1.43,.38,steel),"Steam")
		cast("Cabina",F(6,4.83,-11)*A(0,148,0),.73)
		cast("Chicote",F(-11,12,3)*A(180,0,35),.74)
		arc(-11.78,9.52,4.29)
	end)
	-- Faixas de minério no chão. São referências geográficas, sem vínculo com o sorteio.
	local pits=folder("C_Cavas")
	for i,p in {{-31,31},{24,16},{-27,-43},{43,-22}} do
		parent=folder("Veio "..i,pits)
		parent:SetAttribute("Centro",V(p[1],0,p[2]))
		for j=1,10 do
			local a=i*2+j*.4
			local x,z=p[1]+math.sin(a)*10,p[2]+math.cos(a)*10
			part("Fragmento",F(x,.18,z)*A(0,math.deg(a),14),rnd(.78,3),.39,rnd(.8,2),pick(scrap),rust,"w")
		end
	end
	-- Todos os filhos físicos ficam diretamente sob Pilha para a rotação de MineLayout.
	local deposits=folder("Depositos")
	for i=1,20 do
		parent=folder("Pilha"..i,deposits,"Model")
		disk(0,.21,0,6.24,.15,tar,up,plate)
		local node=fx(disk(0,.94,0,3.16,1.58,steel,up,plate,"Node"..i),"Ore")
		node.CanQuery=true
		parent.PrimaryPart=node
		data.nodes[i]=node
		for j=1,4 do
			local a=j*math.pi*.5
			local x,z=1.79*math.sin(a),1.79*math.cos(a)
			local piece=mesh(({"Braco","Estrutura","Motor","Mao"})[j],F(x,.61,z)*A(69,j*90,rnd(-32,36)),j%2==0 and .336 or .236,pick(patina))
			piece.Name="Entulho"
			part("Lacre",F(x*1.23,.54,z*1.23)*R(0,a,0),.72,.13,1.24,gold,neon)
		end
		disk(0,1.46,0,3.37,.086,brass,nil,neon)
		mesh(({"Motor","Cranio","Mao","Estrutura"})[i%4+1],F(0,1.61,0)*A(-41,4,-12),.346,hex("BDB2A7"))
	end
	local layout=require(script.Parent.MineLayout).new(data.nodes,rng,game:GetService("ServerStorage"))
	for _,node in data.nodes do assert(layout.place(node,{}),"Sem espaço para "..node.Name) end
end
return {build=build}
