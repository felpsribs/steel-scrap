-- Doca de desmonte 09. Frente local +Z, alturas em studs.
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local function A(x,y,z) return R(math.rad(x),math.rad(y),math.rad(z)) end
local up,front=A(0,0,90),A(0,90,0)
local M=Enum.Material
local rust,metal,plate,neon=M.CorrodedMetal,M.Metal,M.DiamondPlate,M.Neon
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
	local function hull(id,x,y,z,w,h,d,c,a,m,round)
		local paint=(c==gold or c==brass or c==blue) and metal or rust
		local p=part(id,F(x,y,z)*(a or F()),w,h,d,c,m or paint,round and "b" or nil)
		p:SetAttribute("Molde",id)
		return p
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
	local function flange(x,y,z,d,c,axis)
		disk(x,y,z,d,d*.33,tar,axis or front,plate)
		disk(x,y,z,d*.82,d*.38,c,axis or front)
		disk(x,y,z,d*.58,d*.42,iron,axis or front)
		disk(x,y,z,d*.33,d*.48,steel,axis or front)
	end
	local function gear(c,moving)
		local function tooth(p)
			if moving then
				p:SetAttribute("Rotor",base)
				p:SetAttribute("Giro",moving)
			end
		end
		disk(0,0,0,4.1,.86,c,front,rust)
		disk(0,0,.04,3,.93,tar,front)
		disk(0,0,.09,1.24,1.18,steel,front)
		for i=1,12 do
			local a=i*math.pi/6
			tooth(box("Dente",math.sin(a)*2,math.cos(a)*2,0,.61,.79,.81,c,metal,R(0,0,-a)))
			if i%3==0 then tooth(box("Raio",math.sin(a),math.cos(a),.46,.32,1.48,.23,c,metal,R(0,0,-a))) end
		end
	end
	local function turbine(c)
		disk(0,0,0,4.6,4,iron,front,plate)
		for i=-1,1 do disk(0,0,i*1.78,4.89,.42,c,front,rust) end
		for i=1,12 do
			local r=i*math.pi/6
			box("Aleta",2.28*math.sin(r),2.28*math.cos(r),0,.19,.48,3.4,steel,metal,R(0,0,-r))
		end
		disk(0,0,2,3.92,.2,tar,front)
		flange(0,0,2.15,2.8,c)
	end
	local function fist(c)
		hull("Punho",0,0,0,6.3,4.7,5.6,c)
		disk(0,2.66,0,4.6,1.23,iron)
		for i=1,4 do
			local x=(i-2.5)*1.49
			disk(x,-.91,2,2.4,1.4,tar,F())
			hull("Casco",x,-1.35,2.37,1.39,2.54,1.92,c,A(-12,0,0))
			box("Falange",x,-2.66,1.31,1.2,1.3,2.49,steel,plate,A(-22,0,0))
			disk(x,-1.25,3.39,.38,.21,steel,front)
		end
		hull("Casco",3.32,-.04,1,1.94,3,2.5,c,A(31,0,21))
	end
	local function piston(a,b,d)
		rod(a,b,d*.54,edge)
		rod(a,a:Lerp(b,.61),d,iron,plate)
		rod(a:Lerp(b,.53),a:Lerp(b,.64),d*1.13,brass)
	end
	-- Três máscaras. A viseira quebrada e os respiradores seguem a cabeça.
	local function mask(c,style)
		if style==2 then
			part("Cúpula",F(0,.8,0),10,9,9,iron,rust,"b")
			disk(0,1.8,0,9.7,2.4,c,nil,rust)
			disk(0,3.12,0,8.6,.42,steel)
			for _,s in sides do
				flange(1.93*s,.51,3.96,3.4,c)
				if s==1 then fx(disk(1.93,.51,4.82,1.22,.22,ember,front,neon),"Fault") end
			end
			hull("Queixo",0,-2.14,2.3,6.9,3.42,4.2,steel,A(-6,0,0))
			for i=-3,3 do box("Dente",i*.77,-2.08,4.45,.43,1.69,.32,tar) end
		else
			hull("Elmo",0,.3,0,8,9,7.8,c,nil,rust,true)
			hull("Queixo",0,-1.69,1.34,6.71,5.47,5.42,iron)
			for _,s in sides do
				local roll=s*(style==1 and 16 or -8)
				flange(s*3.48,.23,.21,4.8,steel,F())
				box("Rasgo do parafuso",s*4.66,.23,.21,.16,1.44,.24,tar,metal,A(43,0,0))
				box("Friso",s*1.63,3.44,1.65,.19,1.43,3.92,oxide,metal,A(29,0,0))
				hull("Casco",s*1.62,.78,3.76,3.8,2.12,1.38,tar,A(0,s*15,roll))
				box("Sobrancelha",s*1.75,1.61,4.13,3.96,.74,1,steel,metal,A(0,s*18,roll))
				local eye=box("Viseira",s*1.51,.58,4.51,3.3,.53,.39,style==1 and ice or ember,neon,A(0,s*15,roll))
				fx(eye,style==1 and s==1 and "Crown" or s==1 and "Fault" or "Live")
				hull("Casco",s*2.52,-1.56,3.19,1.68,3.54,1.94,c,A(-13,s*22,-s*21))
				disk(s*2.77,1.89,4.39,.31,.29,tar,front)
				if style==3 then
					hull("Manopla",s*3.25,3,0,1.4,5,4.5,steel,A(-23,0,-s*17))
				end
			end
			hull("Queixo",0,-2.44,4,3.55,3.4,1.64,steel,A(9,0,0))
			for i=-2,2 do box("Filtro",i*.55,-2.37,4.81,.31,2.15,.34,tar,metal,A(9,0,i*5)) end
			box("Costura",0,3.69,1.4,.41,1.69,4.3,iron,plate,A(26,0,0))
		end
	end

	local function breast(c,torn)
		hull("Peitoral",0,.22,0,18,12.4,10.4,iron)
		hull("Peitoral",0,1.78,-1.3,19,10.2,9.6,c)
		for _,s in sides do
			local broken=torn and s==1
			disk(s*9,2.5,0,7.6,6.6,tar,F(),plate)
			flange(s*11,2.4,1.86,7.43,iron)
			if not broken then
				hull("Peitoral",s*5,2.48,3.2,8.83,8.46,5.58,c,A(5,s*11,-s*16))
				for i=-1,1 do
					box("Respiro",s*6,2.6+i*.83,5.94,2.63,.4,.28,tar,metal,A(0,s*11,s*26))
				end
				for _,j in sides do disk(s*(5+j*2.32),.6,5.97,.47,.27,steel,front) end
			else
				space(F(5,2.2,3.54),1.38,turbine,oxide)
				hull("Casco",5,5.89,2.34,7.33,1.54,5.2,c,A(12,6,-21))
			end
			for j=1,3 do
				local y=-1.25*j+.15
				cable({V(s*1.11,y,5.72),V(s*4,y-.56,5.26),V(s*6.68,y+.45,3.28),V(s*7.22,y+2,1.76)},.64,j==2 and oxide or steel)
			end
			piston(V(s*6,-4,1.66),V(s*3.5,-10.5,1.2),1.3)
			hull("Casco",s*2.93,4.72,4.63,1,8.2,2.2,steel,A(-24,s*12,-s*39))
		end
		hull("Queixo",0,-1.32,5.59,3.9,6.19,1.63,iron,A(-9,0,0))
		sign(F(0,-.71,6.47)*A(-9,0,0),3.1,2.42,torn and "43" or "09",white)
		for i=0,3 do disk(0,-6.3-i*1.12,0,7-i*.52,.9,i%2==1 and iron or steel,nil,plate) end
	end
	local function champion(name,cf,scale,fn)
		local old=parent
		parent=folder(name,old,"Model")
		parent:SetAttribute("Champion",true)
		space(cf,scale,fn)
		parent=old
	end
	local function shoulder(c,split)
		for i=0,split and 0 or 2 do
			local w=9.9-i*1.23
			hull("Ombreira",0,1.73-i*2.2,0,w,6.1-i*.45,w*1.09,c,A(3,0,-7),rust,true)
			disk(-.05,-.14-i*2.28,0,w*.99,.56,steel,A(3,0,83))
			for _,s in sides do disk(s*2,-.52-i*2.18,w*.47,.47,.34,iron,front) end
		end
		for j=-1,1 do box("Fenda",j*1.11,3.76,2.36,.55,.41,2.83,tar,metal,A(31,0,0)) end
	end
	local function brokenWires(x,y,z)
		for i=-2,2 do
			local a=V(x+i*.68,y,z)
			local b=a+V(i*.82,-3.1,1)
			local c=b+V(-.43,-1.7+i*.5,1.15)
			cable({a,b,c},.34,i==-1 and oxide or tar)
			fx(rod(c,c+V(.22,-.67,.19),.21,brass),"Wire")
		end
		arc(x-.21,y-5.47,z+2.34)
	end
	local function knee(s,c)
		-- Joelho assentado à frente. A canela volta sob a coxa.
		hull("Manopla",s*7.2,3.04,-3.13,6.52,14.5,5.2,iron,A(87,s*9,0))
		hull("Casco",s*8.5,2.53,-10.52,7.53,5.26,6.81,c,A(-16,0,0))
		disk(s*7,4.22,5.94,7.87,7.9,tar,F(),plate)
		flange(s*10.83,4.22,5.94,6.65,steel,F())
		for j=-1,1 do
			piston(V(s*7+j*1.68,11.8,3.9),V(s*7+j*1.68,5.82,7.52),1.24)
			disk(s*7+j*2.23,4.22,5.94,8.12,.87,steel,F())
		end
		hull("Manopla",s*6.14,10.61,1.71,7.57,10.4,6.98,c,A(-34,0,s*12))
		for _,t in sides do
			disk(s*7+t*3.15,4.22,5.94,8.17,.38,oxide,F(),rust)
			disk(s*7+t*1.21,4.22,5.94,8.16,.25,brass,F())
		end
		space(F(s*6.14,10.61,1.71)*A(-34,0,s*12),1,function()
			box("Emenda",0,-2.62,3.38,5.46,.48,.24,iron,plate)
			for _,t in sides do disk(2.28*t,-1.83,3.36,.51,.43,steel,front) end
		end)
		hull("Casco",s*7,1.51,9.46,7.8,2.1,3.66,c,A(-24,0,0))
	end
	local function heavyweight()
		for _,s in sides do knee(s,gold) end
		hull("Peitoral",0,13.54,-1.76,12,6.42,7.87,brass)
		space(F(-1,24.72,.5)*A(11,-5,9),1.13,function()
			breast(gold,false)
			for _,s in sides do
				disk(s*5.3,6.52,-3,2.71,4.3,steel,A(-23,0,0)*up,plate)
				disk(s*5.3,8.56,-3.87,2.02,.21,tar,A(-23,0,0)*up)
			end
			space(F(-.54,7.19,4.66)*A(11,12,-17),1.21,mask,brass,1)
			space(F(-12.8,3.7,0)*A(0,0,-22),1.08,shoulder,gold,false)
			space(F(12.72,3.3,0)*A(-6,0,16),1,shoulder,brass,true)
			brokenWires(16,2,-.31)
			for j=1,3 do
				cable({V(-9,2,-j),V(-17-j,1,-j),V(-20-j,-5,-j),V(-19,-13,1),V(-16,-12,2)},.33)
			end
		end)
		-- O peso recai sobre os nós dos dedos esquerdos. O outro punho foi cortado.
		piston(V(-15,23,-1),V(-19,15,3),4.8)
		hull("Manopla",-17,20,1,5.92,8.1,6.79,brass,A(-18,0,-24))
		flange(-19,15,3,7.62,steel,F())
		hull("Manopla",-19.32,10.6,6.41,7.31,10.9,7.63,gold,A(-31,0,-4))
		space(F(-19.32,10.6,6.41)*A(-31,0,-4),1,function()
			for _,s in sides do
				box("Tala",s*3.34,.1,0,.64,7.5,3.55,brass,rust,A(0,0,s*4))
				for j=-1,1 do disk(s*3.67,j*2.71,0,.64,.58,steel,F()) end
			end
			disk(0,-3.1,0,8.12,.73,iron)
			disk(0,-3.58,0,8.16,.23,edge)
		end)
		for i=1,3 do box("Ranhura",-19.5,10+i,10.8-i*.55,4.1,.38,.32,iron,metal,A(-31,0,-4)) end
		space(F(-19.56,4.06,10)*A(0,24,0),1.26,fist,brass)
		piston(V(13,29,1),V(17.1,17.8,4),4.88)
		hull("Manopla",15.58,23.2,2,6.1,8.41,6,brass,A(-16,0,21))
		flange(17,17,4,6.47,steel)
		brokenWires(17,15,4)
		space(F(17,3.92,8)*A(8,-48,89),1.08,fist,brass)
		space(F(16,3.48,-.9)*A(-9,14,7),1.55,turbine,brass)
		solid(0,9,0,22.4,19,17.5)
		solid(-19,6,7.7,8.1,12,11.22)
		solid(16,3,4,8,6,15)
	end

	local function drum(fire,c)
		disk(0,1.68,0,2.43,3.3,c,nil,rust)
		for _,y in {.18,1.02,2.43,3.32} do disk(0,y,0,2.54,.13,iron) end
		local cap=disk(0,3.4,0,2.25,.12,fire and ember or tar,nil,fire and neon or metal)
		if fire then fx(cap,"Fire") end
	end
	local function pile(x,z,r,h,n)
		-- Núcleo facetado em camadas, encimado por painéis e peças reconhecíveis.
		hull("Sucata",x,h*.32,z,r*1.79,h*1.25,r*1.76,pick(scrap),A(0,rnd(-24,24),9),M.Slate)
		for j=1,n do
			local angle=j*2.4
			local f=math.sqrt(j/n)
			local yaw=j*137.51
			local cf=F(x+r*.84*f*math.sin(angle),h*(1-.84*f),z+r*.84*f*math.cos(angle))
			local size=r*rnd(.21,.42)
			local a=A(rnd(-34,37),yaw,rnd(-36,46))
			if j%7==1 then
				disk(cf.X,cf.Y,cf.Z,size*1.4,size*1.28,pick(scrap),a,rust)
				disk(cf.X,cf.Y,cf.Z,size*1.57,size*.64,iron,a,plate)
			elseif j%4==0 then
				part("Chapa torcida",cf*a,size*1.55,size*.24,size*1.61,pick(scrap),plate,"w")
			else
				part("Fardo",cf*a,size*1.4,size*.79,size*1.21,pick(scrap),rust,j%3==0 and "w" or nil)
			end
		end
		if math.abs(x)<100 and math.abs(z)<92 then solid(x,h*.31,z,r*1.46,h*.81,r*1.39) end
	end
	local function track(x,z,length,yaw,width)
		space(F(x,0,z)*A(0,yaw,0),1,function()
			box("Lastro",0,.022,0,width,.043,length,hex("665F5A"),M.Asphalt)
			for _,s in sides do
				box("Trilho",s*width*.32,.094,0,.35,.16,length,steel)
				for j=1,math.floor(length/7) do
					if j%5~=0 then box("Pintura",s*(width*.5-.45),.065,j*7-length/2-3,.24,.038,4.65,brass,rust) end
				end
			end
			for i=1,math.floor(length/5) do
				box("Dormente",0,.067,i*5-length*.5-2.5,width*.77,.06,1.02,iron,plate)
			end
		end)
	end
	parent=folder("F_Horizonte")
	box("Pátio",0,-1,0,200,2,184,hex("766A60"),M.Ground,nil,true)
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
		local c=hex("AB6829")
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
		box("Projetor",x,height-.6,0,4,.68,2,hot,neon)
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
	space(F(-89,0,-81)*A(0,-23,0),1,crane,61,87)
	space(F(78,0,-80)*A(0,192,0),1,crane,72,72)
	space(F(-129,0,65)*A(0,14,0),1,crane,49,58)
	space(F(109,0,104)*A(0,162,0),1,crane,56,83)

	parent=folder("Trilhos")
	track(1,47,82,8,13)
	track(24,52,54,-55,9)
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
			box("Remendo",x,rnd(.094,.129),z,w,.14,d,pick(scrap),i%3==0 and rust or plate,a)
			if i%3==0 then
				for _,s in sides do
					local v=a*V((w*.5-.23)*s,0,d*.5-.23)
					disk(x+v.X,.21,z+v.Z,.33,.1,steel)
				end
			end
		end
	end
	-- A mesa continua transitável fora dos apoios. O anel externo guia a circulação.
	space(F(-6,0,-9),1,function()
		disk(0,.1,0,54,.36,iron,nil,plate)
		disk(0,.24,0,49,.18,steel)
		disk(0,.31,0,48,.17,tar,nil,plate)
		disk(0,.36,0,44,.16,hex("554D4B"),nil,rust)
		for i=1,40 do
			local a=i*math.pi/20
			part("Segmento",R(0,a,0)*F(0,.37,25.5),3.55,.18,1.8,i%5==0 and brass or iron,plate)
			if i%2==1 then disk(23*math.sin(a),.44,23*math.cos(a),.51,.13,steel) end
		end
	end)

	parent=folder("Lutadores")
	champion("09 Quebra-Mar",F(-6,.47,-9)*A(0,18,0),1,heavyweight)
	champion("16 Escafandro",F(-66,3,18)*A(0,41,0),1,function()
		-- Crânio com duas vigias de mergulho, tombado no acostamento.
		space(F(0,4,0)*A(-23,0,-47),2.26,mask,red,2)
		space(F(-11,2,-8)*A(71,-16,45),1.21,turbine,oxide)
		space(F(11,-1,10)*A(12,19,54),1.25,fist,red)
		solid(0,.81,0,17,13,17)
		solid(11,0,10,6.4,7,7)
		arc(4.8,2.2,10)
	end)
	champion("43 Viúva",F(66,8,-27)*A(0,-46,-26),1.04,function()
		space(F(),1.48,breast,blue,true)
		space(F(-1,11,6)*A(-24,-16,25),1.47,mask,blue,3)
		space(F(-18,6,0)*A(0,0,-46),1.62,shoulder,blue,false)
		brokenWires(16,4,3)
		solid(0,-1,0,29,18,15)
	end)
	champion("71 Sentinela",F(-83,2,-114)*A(0,33,-9),1.96,function()
		-- Silhueta sustentada por uma coluna de pistões atrás da cerca.
		disk(0,7,0,8,21,iron,nil,plate)
		space(F(0,18,0),1,breast,hex("6E7476"),false)
		space(F(0,25,4)*A(16,5,19),.94,mask,steel,3)
		for _,s in sides do
			space(F(s*12,21,0)*A(0,0,s*22),1,shoulder,steel,s==1)
			piston(V(s*12,21,0),V(s*17,4,1),4.6)
		end
	end)
	champion("35 Fornalha",F(53,0,75)*A(0,206,0),1,function()
		-- Meio corpo de um pugilista com caldeira no peito e exaustores dorsais.
		space(F(0,6,0)*A(-8,0,17),1.15,function()
			disk(0,0,0,15,11,oxide,up,rust)
			space(F(0,0,6),2.41,turbine,red)
			fx(disk(0,0,12.95,2.6,.24,ember,front,neon),"Fault")
			space(F(0,7.24,2)*A(23,-15,-11),1.04,mask,iron,2)
			for _,s in sides do
				disk(s*6,6,-2,3.5,16,iron)
				fx(disk(s*6,14,-2,4,.8,steel),"Steam")
				flange(s*9,1,0,9.4,oxide,F())
			end
		end)
		solid(0,6,2,17,13,17)
	end)

	parent=folder("Triagem")
	for _,p in {{-83,4,15,13},{-68,39,12,10},{-44,65,14,9},{-82,75,15,18},
		{-77,-56,18,16},{-53,-34,11,10},{-20,-74,12,12},{29,-77,15,15},
		{70,-63,12,16},{85,-18,14,18},{64,4,12,9},{84,59,17,16},{29,77,10,8}} do
		pile(p[1],p[2],p[3],p[4],28)
	end
	for i,t in {{-34,58,28},{-73,-39,62},{-28,-66,12},{68,56,-129},{64,12,-45},{-75,60,89},{33,-67,-19},{79,-47,-36}} do
		space(F(t[1],0,t[2])*A(0,t[3],0),1,function()
			space(F(0,2.42,0)*A(-27,13,31),1.24,turbine,i%2==0 and blue or oxide)
			hull("Pneu",3,1.51,1,5.52,1.72,5.52,tar,A(-27,0,12))
			hull("Coroa",4.96,2.2,2.72,4.2,.73,4.2,steel,A(69,0,0))
			hull("Flange",-3,1.38,2.12,3.15,4.76,3.15,oxide,A(85,28,0))
			space(F(-2,.02,4.5),.8,drum,false,blue)
			piston(V(1,.38,4.74),V(5,.63,6.8),.78)
			solid(0,1,0,5,4,4)
		end)
	end
	for i,t in {{-18,57},{22,55},{-50,-24},{49,-44}} do
		space(F(t[1],0,t[2]),1,function()
			space(F(),1,drum,true,oxide)
			space(F(-2.5,1.12,-2)*A(90,12,0),.92,drum,false,iron)
			solid(0,1.52,0,2.1,3,2.1)
			hull("Bobina",2.31,.78,1,2.21,1,2.21,steel,A(-14,0,12))
		end)
	end
	-- Área de corte. Eixos, garras e um braço preso no cavalete.
	space(F(-47,0,-65)*A(0,16,0),1,function()
		for _,s in sides do
			box("Prensa",s*12,12,0,3,24,4,oxide,rust,nil,true)
			piston(V(s*12,5,2.3),V(s*12,23,2.3),1.76)
			rod(V(s*12,14,0),V(s*5,23,0),1.5,iron)
			rod(V(0,24,s),V(0,16,s),.46,tar)
		end
		box("Ponte",0,24,0,31,3,5,brass,rust)
		fx(sign(F(0,24,2.7),14,2.48,"CORTE   03",white),"Sheet")
		space(F(0,15,0)*A(0,0,15),1,gear,steel,.38)
		hull("Manopla",0,10,0,5.2,8.4,6.3,red,A(4,0,-7))
		space(F(-.5,5.41,.42)*A(-14,0,-7),1,fist,red)
		solid(0,4,0,6,9,6)
		arc(-1,5,3.92)
		fx(box("Luminária",4,21.8,2.63,4,.42,.78,hot,neon),"Lamp")
	end)
	space(F(20,0,-38)*A(0,-13,0),1,function()
		box("Redutor",0,3,0,10,6,6,blue,rust,nil,true)
		space(F(-1.9,3.64,3.5),1.31,gear,brass,.79)
		space(F(2.68,2.57,3.51)*A(0,0,15),.91,gear,steel,-.79)
		for i=0,2 do
			local x=3.45*i-3.5
			piston(V(x,5,0),V(x,10+i,0),1.81)
			fx(disk(x,10+i,0,1.6,.71,steel),"Steam")
		end
		fx(disk(-2,4.62,4.35,.38,.37,tar),"Drip")
	end)
	for _,p in {{-84,25,84},{-74,-78,19},{56,-81,-8},{87,26,-94},{-29,84,180}} do
		space(F(p[1],0,p[2])*A(0,p[3],0),1,function()
			box("Contêiner",0,4,0,21,8,9,pick({blue,red,oxide}),rust,nil,true)
			for i=-6,6 do box("Nervura",i*1.54,4,4.56,.63,7.5,.3,iron,plate) end
			for _,s in sides do box("Travessa",0,4+3.69*s,4.71,21,.63,.54,steel) end
			sign(F(-5,5,4.85),7,2.8,"SS   /   09",white)
		end)
	end
	-- Portal de serviço recuado num galpão de manutenção.
	local door=F(39,0,35)*A(0,-46,0)
	portal(door,"Shop")
	space(door,1,function()
		box("Recuo",0,6,-3.82,25,12,4,tar,plate,nil,true)
		box("Marquise",0,13,-.53,28,2.5,10,blue,plate,nil,true)
		for _,s in sides do
			for i=1,6 do box("Zebrado",s*(6+i*1.08),13,4.51,.71,2.24,.09,brass,metal,A(0,0,-31*s)) end
			rod(V(11*s,12,4.62),V(11*s,15.62,4.62),.23,iron)
			fx(box("Luz da doca",11*s,15.65,4.62,2,.58,.67,hot,neon),"Lamp")
		end
		sign(F(0,13,4.56),11.14,1.88,"DOCA    09",white)
		box("Luz de teto",0,11.68,3.62,12,.31,.63,ice,neon)
		for _,s in sides do
			box("Ombreira da doca",s*9,6,0,5.81,12,7.5,iron,plate,nil,true)
			for i=1,5 do box("Grelha",s*9,4+i,3.89,4.5,.42,.24,tar) end
			box("Coluna",s*6.33,5,4,.84,10,1,blue)
			box("Baliza",s*6.33,5,4.62,.29,8.8,.13,ice,neon)
			piston(V(s*11,0,4.26),V(s*11,11,4.26),1.04)
			box("Acesso",s*4,.21,8,.24,.08,9,ice,neon)
		end
		space(F(-9,14,0),.61,turbine,iron)
		fx(disk(9,14.4,0,3,.42,steel),"Steam")
	end)
	for i=1,3 do
		local z=3.2*i
		cable({V(38,14,34),V(51,13,27+z),V(69,15,18+z),V(88,21,23)},.17)
	end
	rod(V(88,0,23),V(88,22,23),.84,iron)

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
		local node=fx(disk(0,.94,0,3.16,1.58,brass,up,rust,"Node"..i),"Ore")
		node.CanQuery=true
		parent.PrimaryPart=node
		data.nodes[i]=node
		for j=1,7 do
			local a=j*math.pi*2/7
			local x,z=2*math.sin(a),2*math.cos(a)
			part("Entulho",F(x,.77,z)*A(-18,math.deg(a),rnd(-26,26)),1.34,1.12,1.79,pick(scrap),rust,j%2==0 and "w" or nil)
			if j%2==0 then part("Lacre",F(x,.47,z)*R(0,a,0),1.14,.18,2.02,gold,neon) end
		end
		disk(0,1.55,0,3.36,.19,gold,nil,neon)
		disk(0,1.78,0,3.47,.32,iron,nil,plate)
		if i%3==0 then
			for j=-1,1 do disk(j,2.19,0,.87,2.54,brass,front,rust) end
		elseif i%3==1 then
			disk(0,2.03,0,2.24,.83,steel)
			disk(0,2.37,0,1.54,.24,tar)
			for j=1,8 do part("Dente",R(0,j*math.pi/4,0)*F(0,2.16,1.21),.51,.64,.61,brass) end
		else
			for j=-1,1 do disk(j*.8,2.19,0,1.76,.6,oxide,F(),plate) end
			disk(0,2.19,0,.72,3.42,steel,F())
		end
	end
	local layout=require(script.Parent.MineLayout).new(data.nodes,rng,game:GetService("ServerStorage"))
	for _,node in data.nodes do assert(layout.place(node,{}),"Sem espaço para "..node.Name) end
end
return {build=build}
