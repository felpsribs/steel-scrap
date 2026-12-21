--!nonstrict
-- Steel Scrap • Oficina 09. Eixos locais em studs, frente das máquinas em +Z.
-- O mesmo módulo monta o cenário no Studio, no Lune e no fallback de World.build.
local V,F,H=Vector3.new,CFrame.new,Color3.fromHex
local function R(x,y,z) return CFrame.Angles(math.rad(x),math.rad(y),math.rad(z)) end
local X,Y,Z=F(),R(0,0,90),R(0,90,0)
local M=Enum.Material
local metal,plate,rubber,matte,lit,glass=M.Metal,M.DiamondPlate,M.Rubber,M.SmoothPlastic,M.Neon,M.Glass
local black,coal,graph,blue,steel,chrome,white=H("111A24"),H("1C2935"),H("364857"),H("53697B"),H("81939F"),H("BBCBD0"),H("DFE5DE")
local ink,sea,sky,ice,cyan=H("09202E"),H("116078"),H("4DABBF"),H("CAF4FF"),H("46DDF5")
local orange,amber,gold,warm,red=H("D75B23"),H("FF9B35"),H("F6B83C"),H("FFE0B0"),H("B83B2E")
local sides={-1,1}
local function build(root,data)
	local base,parent=F(600,0,0),root
	local function group(name,cf,fn)
		local old,ref=parent,base
		local folder=Instance.new("Folder")
		folder.Name,folder.Parent=name,old
		base,parent=ref*cf,folder
		fn()
		base,parent=ref,old
	end
	local function B(n,size,cf,c,m,solid,cylinder)
		local p=Instance.new("Part")
		p.Name=n
		if cylinder then p.Shape=Enum.PartType.Cylinder end
		p.Size,p.CFrame=size,base*cf
		p.Anchored,p.CanCollide,p.CanTouch=true,solid==true,false
		p.CanQuery=solid==true
		p.Material,p.Color=m or metal,c
		p.CastShadow=m~=lit and size.Magnitude>1.45 and m~=glass
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=parent
		return p
	end
	local function box(x,y,z,w,h,d,c,m,name,solid)
		return B(name or "Chapa",V(w,h,d),F(x,y,z),c,m,solid)
	end
	local function cyl(x,y,z,d,h,c,m,axis,name,solid)
		return B(name or "Eixo",V(h,d,d),F(x,y,z)*(axis or Y),c,m,solid,true)
	end
	local function span(a,b)
		local up=math.abs((b-a).Unit.Y)>.998 and V(0,0,1) or V(0,1,0)
		return CFrame.lookAt((a+b)/2,b,up),(b-a).Magnitude
	end
	local function rod(a,b,d,c,m,n)
		local cf,len=span(a,b)
		return B(n or "Tubulação",V(len,d,d),cf*Z,c,m,false,true)
	end
	local function bar(a,b,w,h,c,m,n,solid)
		local cf,len=span(a,b)
		return B(n or "Travessa",V(w,h,len),cf,c,m,solid)
	end
	local function cable(points,d,c,m)
		for i=2,#points do rod(points[i-1],points[i],d,c or black,m or rubber,"Chicote") end
	end
	local function lamp(p,c,range,power,face,angle,shadow)
		local l=Instance.new(face and "SpotLight" or "PointLight")
		if face then l.Face,l.Angle=face,angle or 115 end
		l.Brightness,l.Range,l.Color,l.Shadows=power,range,c,shadow==true
		l.Parent=p
		return l
	end
	local down=Enum.NormalId.Bottom
	local function led(p,period,phase)
		p:SetAttribute("Pisca",period)
		p:SetAttribute("Fase",phase or 0)
		return p
	end
	local function pane(p,emissive,face)
		local g=Instance.new("SurfaceGui")
		g.Face=face or Enum.NormalId.Back
		g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize=Vector2.new(math.ceil(p.Size.X*52),math.ceil((face==Enum.NormalId.Top and p.Size.Z or p.Size.Y)*52))
		g.LightInfluence=emissive and 0 or .44
		g.MaxDistance=95
		g.Parent=p
		return g
	end
	local function mark(g,x,y,w,h,c,txt,angle)
		local o=Instance.new(txt and "TextLabel" or "Frame")
		o.Size,o.Position=UDim2.fromScale(w,h),UDim2.fromScale(x,y)
		o.BorderSizePixel=0
		if txt then
			o.Font=Enum.Font.GothamBlack
			o.TextColor3,o.BackgroundTransparency,o.TextScaled,o.Text=c,1,true,txt
		else o.BackgroundColor3=c end
		o.Rotation=angle or 0
		o.Parent=g
		return o
	end
	local function tag(cf,w,h,txt,color,bg,shine)
		local p=B(txt,V(w,h,.105),cf,bg or black,matte)
		mark(pane(p,shine),.04,.075,.92,.85,color,txt)
		return p
	end
	local function hazard(cf,n,pitch)
		for j=1,n do
			B("Atenção",V(.48*pitch,.95*pitch,.055),cf*F((j-(n+1)*.5)*pitch,0,0)*R(0,0,-30),gold,matte)
		end
	end
	-- Gráficos vetoriais nas superfícies reais das telas. Nada atravessa as paredes.
	local function screen(cf,w,h,txt,mode)
		B("Moldura",V(w+.26,h+.26,.28),cf,black,rubber)
		local p=B("LCD",V(w,h,.06),cf*F(0,0,.16),ink,matte)
		local g=pane(p,true)
		mark(g,.04,.06,.06,.1,cyan)
		mark(g,.13,.045,.57,.14,ice,txt)
		mark(g,.77,.06,.18,.105,amber,mode==1 and "M - 09" or "V / 02")
		mark(g,.04,.227,.92,.012,sky)
		if mode==1 then
			-- Desenho frontal de um boxeador e linhas de chamada.
			for _,v in {{.245,.31,.116,.125},{.19,.46,.23,.2},{.125,.43,.054,.22},{.432,.43,.054,.22},{.097,.61,.109,.104},{.405,.61,.109,.104},{.202,.69,.079,.13},{.33,.69,.079,.13}} do
				mark(g,v[1],v[2],v[3],v[4],sky)
			end
			mark(g,.26,.35,.086,.03,ink)
			mark(g,.272,.51,.064,.095,cyan)
			mark(g,.35,.37,.245,.009,white)
			mark(g,.46,.68,.135,.009,white)
			for j,k in {"SERVO","NÚCLEO","TORQUE"} do
				mark(g,.63,.295+(j-1)*.195,.29,.085,ice,k)
				mark(g,.62,.391+(j-1)*.195,.3,.026,sea)
				mark(g,.62,.391+(j-1)*.195,.32-j*.05,.026,j==3 and amber or cyan)
			end
		else
			for j=0,3 do mark(g,.045,.34+j*.145,.91,.009,sea) end
			for i=0,15 do
				local a=.13+.31*math.abs(math.sin(i*.54+mode)*math.cos(i*.19))
				mark(g,.06+i*.056,.795-a,.032,a,i==6 and amber or cyan)
			end
		end
		mark(g,.04,.9,.19,.024,amber)
		mark(g,.26,.9,.7,.024,sky)
		return p
	end
	local function fan(x,y,z,d)
		local pivot=base*F(x,y,z+.32)
		cyl(x,y,z,d,.36,steel,metal,Z,"Exaustão")
		cyl(x,y,z+.2,d*.9,.1,black,matte,Z)
		for i=0,6 do
			local vane=B("Pá",V(.13*d,.33*d,.09),F(x,y,z+.32)*R(0,0,i*360/7)*F(0,d*.24,0)*R(0,0,-23),blue,metal)
			vane:SetAttribute("Rotor",pivot)
		end
		cyl(x,y,z+.39,.29*d,.28,coal,metal,Z)
		cyl(x,y,z+.55,.16*d,.08,chrome,metal,Z)
		for j=-1,1 do box(x,y+j*d*.2,z+.63,d*.83,.065,.08,graph) end
	end


	group("01 • Casco e circulação",F(),function()
		box(0,-1,0,74,2,68,coal,M.Concrete,"Fundação",true)
		box(0,26.5,0,74,1,68,coal,metal,"Cobertura",true)
		for _,s in sides do
			box(0,13,33.5*s,74,26,1,coal,M.Concrete,"Empena",true)
			box(36.5*s,13,0,1,26,66,coal,M.Concrete,"Longarina",true)
		end
		-- As juntas não interrompem a laje física.
		for i=-4,4 do for j=-4,4 do
			local border=math.abs(i)==4 or math.abs(j)==4
			local c=border and graph or (math.abs(i)==2 and blue or ((i+j)%2==0 and H("485966") or H("435462")))
			box(i*8,.024,j*22/3,7.92,.048,7.25,c,border and plate or metal,"Ladrilho")
		end end
		for _,s in sides do
			for _,z in {-24,-16,-8,0,8,16,24} do
				local g=pane(box(17.8*s,.07,z,1.72,.05,7.91,black,metal,"Canaleta"),false,Enum.NormalId.Top)
				for k=0,15 do mark(g,.04,.013+k/16,.92,.027,steel) end
			end
			for _,x in {16.81,18.79} do box(x*s,.076,0,.11,.055,56,chrome,metal,"Friso") end
			box(s*12,.066,-4,.17,.036,27,gold,matte,"Demarcação")
			box(s*12,.066,17,.17,.036,7,gold,matte,"Demarcação")
			for _,z in {-17.5,9.5,13.5,20.5} do
				box(s*14,.066,z,4,.036,.16,gold,matte,"Demarcação")
			end
			for _,z in {10.2,13.2,16.2,19.2,22.2} do
				box(s*5.3,.073,z,.24,.05,1.88,white,matte,"Rota")
			end
			for _,i in {1,2,3} do
				B("Seta",V(1.58,.04,.37),F(.7*s,.073,9.5+i*2.1)*R(0,-s*26,0),ice,matte)
			end
			for _,d in sides do
				local cf=F(s*29.88,0,d*26.88)*R(0,-s*(d==1 and 135 or 45),0)
				group("Chanfro",cf,function()
					box(0,13,0,16.13,26,1.2,graph,metal,"Parede diagonal",true)
					for _,x in {-7.5,7.5} do box(x,13,.67,.7,26,.49,blue) end
					box(0,10.65,.88,15.5,.48,.64,black)
					box(0,11,.86,14.8,.13,.39,d==1 and warm or ice,lit)
					for i=-1,1 do box(i*4.9,17.1,.68,4.68,10.65,.16,blue) end
					for i=-1,1 do box(0,14+i*.5,.89,11,.27,.28,coal) end
					box(0,23,1,15,.62,.94,coal)
					if d==-1 then
						fan(0,18.8,.82,6)
						box(0,4.95,.76,13.6,9.55,.31,coal,plate)
						for i=-2,2 do
							cyl(i*2.5,5,1.5,.92,9.95,i==0 and orange or steel,metal,Y,"Retorno")
							for _,y in {1.6,8.3} do cyl(i*2.5,y,1.5,1.2,.45,graph) end
						end
					end
				end)
			end
		end
	end)
	-- Tesouras de vão livre. Calhas quentes nas abas e luz de inspeção no eixo.
	group("02 • Estrutura e utilidades",F(),function()
		for _,s in sides do
			for i=-3,3 do
				box(s*35.69,8,i*6, .55,15.9,5.81,i%2==0 and blue or graph,metal,"Cassete")
				box(s*35.26,3,i*6,.36,5.95,5.75,coal,plate)
				box(s*35.35,12.3,i*6,.32,5.6,5.25,steel,metal)
			end
			box(s*34.81,10.28,0,1.31,.68,42,coal)
			box(s*34.21,10.26,0,.2,.18,41,ice,lit)
			for i=0,2 do
				cyl(s*32.6,14.64+i*1.23,0,1.03,46,i==1 and orange or steel,metal,Z,"Ar comprimido")
				for j=-2,2 do cyl(s*32.6,14.64+i*1.23,j*10,1.38,.52,coal,metal,Z,"Abraçadeira") end
			end
			box(s*18.5,23.9,0,3.8,3.35,65,blue,metal,"Duto de insuflação")
			box(s*18.5,22.17,0,3.42,.19,64,coal,plate)
			for j=-4,4 do box(s*18.5,23.88,j*7.4,4,3.75,.3,steel) end
			for j=-3,3 do
				box(s*9,25.78,j*9,13,.38,8.7,graph,metal)
				box(s*1.72,25.6,j*9,1,.61,8.7,blue,metal)
			end
		end
		for j=-2,2 do
			local z=j*9.38
			box(0,21.74,z,51,1.66,1.28,graph,metal,"Viga I")
			box(0,20.91,z,51.6,.27,2,steel)
			for _,s in sides do
				local x=s*34
				box(x,8.5,z,2.4,17,2.25,graph,metal,"Pilar",true)
				box(x-s*1.23,8,z,.33,15.8,1.35,blue,metal)
				box(x-s*1.44,9,z,.16,4.8,.36,warm,lit)
				box(x,1.6,z,3.03,3.2,2.88,coal,plate)
				box(x,3.32,z,3.16,.31,3.05,orange)
				bar(V(s*34,15,z),V(s*24,21.7,z),2.22,2.05,blue)
				bar(V(s*34,13.2,z),V(s*23.1,20.54,z),1.23,.56,graph)
				for _,k in sides do
					cyl(s*33.1,14.9,z+k*1.17,.65,.24,chrome,metal,Z,"Pino")
				end
			end
		end
		for _,s in sides do for i=-2,1 do
			local z=i*10+5
			local cf=F(s*27.5,17.98,z)*R(0,0,-s*33)
			B("Forro inclinado",V(9,.86,8.32),cf,graph,metal)
			B("Aleta",V(7.74,.25,7.79),cf*F(0,-.49,0),i%2==0 and H("794329") or coal,plate)
			for _,t in sides do B("Difusor",V(6.76,.18,.67),cf*F(0,-.67,t*2.28),i%2==0 and H("FF9F45") or H("FFD7A2"),lit) end
			for j=-2,2 do B("Respiro",V(5.3,.16,.27),cf*F(0,-.68,j*.58),blue) end
			if i==-2 or i==1 then
				local mount=B("Refletor",V(.51,.24,.53),cf*F(1.73*s,-.86,0),steel)
				lamp(mount,H("FFA452"),29,2.43,down,126)
			end
		end end
		for _,s in sides do for _,z in {-22.4,18.5} do
			local x=s*12.9
			for _,j in sides do cyl(x+j*4,21.7,z,.13,7.8,steel) end
			box(x,17.8,z,10,.74,2.27,coal)
			local bulb=box(x,17.35,z,9.56,.24,1.52,ice,lit,"Luminária")
			lamp(bulb,ice,30,1.62,down,127)
		end end
	end)


	group("03 • Célula de montagem",F(0,0,-3),function()
		-- Um único apoio em Y=1 sob os pés do lutador, sem vidro acima deles.
		cyl(0,.24,0,14.8,.48,coal,plate,Y,"Degrau",true)
		cyl(0,.56,0,13.85,.16,cyan,lit)
		cyl(0,.749,0,13.62,.218,blue,metal,Y,"Mesa",true)
		cyl(0,.882,0,11.95,.048,black,rubber)
		cyl(0,.923,0,11.24,.034,sky,lit)
		cyl(0,.958,0,10.87,.036,graph,plate)
		cyl(0,.988,0,8.82,.024,steel,metal,Y,"Berço",true)
		for i=0,31 do
			local cf=R(0,11.25*i,0)
			B("Dente",V(1.11,.15,.62),cf*F(0,.936,6.36),i%4==0 and orange or steel,metal)
			B("Índice",V(.18,.055,.52),cf*F(0,1.012,4.94),i%4==0 and ice or chrome,i%4==0 and lit or metal)
			if i%2==0 then
				B("Fixação",V(.108,.226,.226),cf*F(0,1.021,6.38)*Y,coal,metal,false,true)
			end
		end
		for i=0,47 do
			local cf=R(0,7.5*i,0)
			if i%12~=0 and i%12~=1 and i%12~=11 then
				B("Zona de giro",V(.77,.04,.28),cf*F(0,.078,9.86),gold,matte)
			end
		end
		for _,s in sides do
			for _,t in sides do
				local cf=R(0,45*s+90*(t-1),0)
				B("Projetor",V(1.55,.44,.62),cf*F(0,1.15,6.24),coal,metal)
				B("Óptica",V(1.24,.085,.31),cf*F(0,1.41,6.24),cyan,lit)
			end
		end
		-- As laterais recebem luz de rebote, sem mais sombras móveis.
		for _,s in sides do
			lamp(box(s*9.24,14.94,0,.62,.31,.39,steel,metal,"Balastro"),s<0 and H("FFB875") or ice,16,1.37)
		end
		local scan=cyl(0,2.2,0,8.22,.048,cyan,lit,Y,"Varredura")
		scan.Transparency=.79
		scan:SetAttribute("Varredura",true)
		lamp(scan,cyan,10,.7)
		-- Coroa de leitura em segmentos com vãos entre os difusores.
		for i=0,23 do
			local cf=R(0,15*i,0)
			B("Coroa",V(2.32,1.09,1.72),cf*F(0,15.03,8.02),graph,metal)
			B("Saia",V(2.29,.53,.24),cf*F(0,15.08,8.88),i%6==0 and orange or blue,metal)
			B("Leitor",V(1.92,.2,.59),cf*F(0,14.47,8.06),i%6==0 and cyan or ice,lit)
			if i%3==0 then
				B("Sapata",V(.69,.52,1.74),cf*F(0,15.71,8),steel)
				B("Braço radial",V(.57,.51,6.25),cf*F(0,15.7,4.11),blue)
			end
		end
		cyl(0,18.47,0,2.69,5.72,steel,metal,Y,"Suspensão")
		for i=0,4 do cyl(0,16.8+i*.68,0,3.34,.36,coal) end
		cyl(0,15.46,0,5.6,.97,coal,plate)
		cyl(0,14.94,0,4.46,.15,ice,lit)
		cyl(0,14.78,0,3.96,.25,graph)
		cyl(0,14.58,0,2.38,.19,cyan,lit)
		lamp(cyl(0,14.4,0,1.72,.2,ice,lit),ice,24,1.75,Enum.NormalId.Left,108)
		for _,s in sides do
			cyl(7.95*s,18.47,0,.44,5.1,steel)
			box(7.95*s,21.47,-.15,2,1,5.4,coal)
			local a=V(6*s,13.78,4.4)
			local cf=CFrame.lookAt(a,V(0,4,0))
			B("Canhão",V(1.48,1.64,1.64),cf*Z,coal,metal,false,true)
			rod(a,V(s*6.5,14.97,4.4),.39,steel)
			local p=B("Lente",V(.18,1.32,1.32),cf*F(0,0,-.8)*Z,ice,lit,false,true)
			lamp(p,s<0 and ice or warm,24,2.4,Enum.NormalId.Right,81,s>0)
		end
	end)
	local function arm(s)
		-- Dois mecanismos diferentes. As mangueiras passam atrás das carenagens.
		local enamel=s<0 and orange or white
		for i,q in {{4.4,.52,graph},{3.72,.42,steel},{3.16,.27,black},{3.22,.23,amber},{2.75,1.66,graph},{2.97,.26,black}} do
			local y=({.31,.78,1.125,1.375,2.32,3.28})[i]
			cyl(0,y,0,q[1],q[2],q[3],metal,Y,"Torre",true)
		end
		local a=V(0,3.64,0)
		local b=s<0 and V(-2.38,9.27,0) or V(2.87,8.36,0)
		local c=s<0 and V(2.43,10.94,0) or V(-2.68,9.35,0)
		local e=s<0 and V(3.44,8.47,.09) or V(-3.28,6.55,.09)
		local function link(u,v,w)
			local len=(v-u).Magnitude
			local mid=(u+v)*.5
			local n=V((v-u).Unit.Y,-(v-u).Unit.X,0)*s
			local tilt=math.atan2(v.Y-u.Y,v.X-u.X)
			local pivot=F(mid)*CFrame.Angles(0,0,tilt)
			B("Longarina",V(len,w*1.32,w),pivot,coal,metal)
			B("Carenagem",V(len*.67,w*1.53,w*1.18),pivot,enamel,metal)
			B("Rebaixo",V(len*.52,w*.61,.11),pivot*F(0,0,w*.59),graph,metal)
			B("Filete",V(len*.37,.095,.08),pivot*F(0,.04,w*.59+.07),ice,lit)
			for _,k in sides do B("Cinta",V(.23,w*1.56,w*1.21),pivot*F(len*.265*k,0,0),blue,metal) end
			local from,to=u+n*w*.8,v+n*w*.8
			rod(from,to,.31,chrome,metal,"Pistão")
			rod(from,from:Lerp(to,.51),.53,graph)
			rod(from,u,.39,steel) rod(v,to,.39,steel)
		end
		link(a,b,1.37) link(b,c,1.09) link(c,e,.69)
		for i,p in {a,b,c,e} do
			local d=({3.04,2.72,2.04,1.29})[i]
			for j,v in {{1,.78,coal},{.82,.83,steel},{.69,.87,graph},{.51,.91,i==4 and amber or cyan},{.39,.94,coal},{.19,.96,chrome}} do
				cyl(p.X,p.Y,p.Z,d*v[1],d*v[2],v[3],j==4 and lit or metal,Z,"Junta")
			end
			if i<4 then for k=0,5 do
				B("Parafuso",V(.1,.14,.14),F(p)*R(0,0,k*60)*F(0,d*.3,d*.45)*Z,chrome,metal,false,true)
			end end
		end
		cable({a+V(0,0,-.85),a+V(2.34*s,1,-1),b+V(1.81*s,-1.6,-1),b+V(1.61*s,.6,-1),b+V(.45*s,1.64,-1),c+V(0,1.35,-.74),c+V(-1.3*s,.43,-.74),e+V(0,0,-.45)},.27)
		cable({a+V(0,-2,1),a+V(1.78*s,-1.02,1),b+V(1.87*s,-1.81,.85),b+V(.57*s,-.22,.8)},.14,black)
		cable({b+V(0,0,-.96),b+V(-s*.5,-1.82,-.96),c+V(s*1.35,-2.07,-.87),e+V(0,0,-.41)},.17,orange)
		if s<0 then
			for _,t in sides do
				local elbow=e+V(t*.99,-.95,.03)
				bar(e,elbow,.6,.48,graph)
				bar(elbow,elbow+V(-t*.45,-1.18,.02),.42,.3,chrome)
				cyl(elbow.X,elbow.Y,elbow.Z,.56,.69,black,metal,Z)
			end
		else
			local t=e+V(-1.24,-.84,.47)
			rod(e,t,.74,coal)
			rod(t,t+V(-.48,-.32,.18),.46,chrome)
			rod(t+V(-.48,-.32,.18),t+V(-.72,-.48,.27),.17,cyan,lit,"Solda")
		end
	end
	for _,s in sides do
		group(s<0 and "04 • Pinça" or "05 • Soldagem",F(s*9.45,0,-5.2)*R(0,s*12,0),function() arm(s) end)
	end


	group("06 • Console de criação",F(5.36,0,6.02)*R(0,-23,0),function()
		box(0,.22,0,4.9,.36,2.63,graph,plate,"Base",true)
		box(0,1.35,0,4.21,1.9,1.98,coal,metal,"Gabinete",true)
		box(0,.68,1.06,3.89,.16,.14,cyan,lit)
		tag(F(0,1.45,1.02),3.91,.84,"MONTAGEM",ice,black,true)
		for _,s in sides do
			B("Defensa",V(.37,2.62,1.95),F(s*2.15,1.62,-.19)*R(-13,0,0),steel,metal)
			for i=0,2 do box(s*2.36,1.55+i*.25,0,.08,.108,1.25,black) end
		end
		local cf=F(0,2.99,-.16)*R(-69,0,0)
		B("Painel",V(4.94,2.55,.42),cf,blue,metal,true)
		data.bench=screen(cf*F(-.57,0,.28),3.08,1.88,"MONTAGEM",1)
		data.bench.Name,data.bench.CanQuery="Bancada",true
		for j=0,2 do for k=0,1 do
			B("Tecla",V(.36,.25,.15),cf*F(1.46+k*.45,.71-j*.37,.27),j==0 and cyan or steel,j==0 and lit or matte)
		end end
		B("Parada",V(.3,.6,.6),cf*F(1.68,-.64,.29)*Z,red,matte,false,true)
		lamp(data.bench,ice,7,.52)
		for _,s in sides do
			cable({V(s*1.3,1,-.69),V(s*1.3,.43,-1.37),V(s*.92,.17,-1.73),V(s*.92,.14,-2.89)},.22)
		end
	end)
	local function hatch(w,h,portal,title,color)
		local half=w*.5
		box(0,h*.5,-.57,w+.06,h,.69,black,metal,"Batente",true)
		for _,s in sides do
			local x=s*half
			box(s*half*.5,h*.5,-.08,half-.12,h-.14,.28,blue,metal,"Folha")
			for i=0,2 do
				local y=h*(.17+i*.33)
				box(s*half*.51,y,.13,half-.48,h*.288,.14,i==1 and graph or steel)
				box(s*half*.51,y,.23,half-.87,h*.236,.1,graph,metal)
				box(s*half*.45,y,.3,half*.62,.085,.08,blue)
			end
			box(x+s*.77,h*.5,.3,1.47,h,1.73,coal,plate,"Umbreira",true)
			box(x+s*.85,h*.55,1.23,.89,h*.74,.28,blue)
			box(x+s*.14,h*.49,1.21,.19,h*.81,.24,color,lit)
			for _,y in {1,h-1} do
				box(x+s*.89,y,1.32,1.81,1.66,.59,graph)
				for _,t in sides do cyl(x+s*.89+t*.49,y,1.64,.26,.12,chrome,metal,Z) end
			end
			B("Canto",V(2.94,.74,1.75),F(x-s*.49,h-.72,.59)*R(0,0,45*s),steel)
			for _,t in sides do
				B("Sentido",V(.23,1.15,.105),F(s*1.2,h*.46+t*.41,.44)*R(0,0,-s*t*34),color,matte)
			end
		end
		box(0,h+1.41,.43,w+3.46,2.82,2.12,coal,metal,"Verga",true)
		if title then tag(F(0,h+1.37,1.52),w+1.9,1.89,title,color,black,true) end
		box(0,h+2.9,.4,w+3.1,.21,1.98,blue)
		box(0,h-.13,.91,w-.45,.15,.62,ice,lit)
		if portal then
			local p=box(0,h*.44,1.09,w-.48,h*.78,.17,color,lit,"Portal_"..portal)
			p.CanQuery,p.Transparency=true,.9
			data.portals[p]=portal
			box(0,.122,1,w,.148,2.32,graph,plate,"Soleira",true)
			box(0,.218,2,w-.28,.08,.2,color,lit)
			lamp(p,color,11,.73)
		else
			hazard(F(0,1.28,.39),12,.73)
		end
	end
	for _,s in sides do
		group(s<0 and "07 • Ferro Velho" or "08 • Almoxarifado",F(s*28.34,0,25.34)*R(0,-s*135,0),function()
			local c=s<0 and gold or H("FF7654")
			hatch(9.31,9.35,s<0 and "Yard" or nil,s<0 and "FERRO VELHO" or nil,c)
			box(0,17.98,-1.29,8.4,5.78,.105,blue,matte,"Painel")
			for _,k in sides do
				box(k*5.3,17.9,-1.18,.51,6.28,.45,c)
				box(k*5.3,17.9,-.91,.1,4.24,.16,warm,lit)
			end
			if s>0 then return end
			for i=0,3 do for _,k in sides do
				B("Rota",V(1.85,.048,.28),F(.757*k,.089,3.46+i*1.68)*R(0,-k*31,0),c,matte)
			end end
		end)
	end
	group("09 • Doca de carga",F(0,0,-30.47),function()
		hatch(13,10.74,nil,nil,ice)
		for _,s in sides do
			box(s*9.1,11.5,-.55,1.42,23,2.11,steel,metal,"Montante",true)
			box(s*9.1,7,.65,.63,12, .4,orange)
			box(s*9.1,9,.89,.31,6,.12,warm,lit)
			box(s*9.1,2,.73,1.58,4,1.09,graph,plate)
		end
	end)
	-- Cabine envidraçada, recuada dentro do vão acima das estações.
	local function gallery(north)
		box(0,14.1,2.17,47,.81,4.24,graph,metal,"Entrepiso")
		box(0,14.12,4.32,46.8,.53,.18,steel)
		box(0,21.73,2.23,47,1,4.39,graph,metal,"Testeira")
		box(0,21.1,3.9,46.7,.2,.67,ice,lit)
		for i=-3,3 do
			local x=i*6.49
			box(x,17.84,.32,6.37,6.74,.36,blue)
			box(x,18.29,.72,5.82,4.81,.37,coal)
			if i%2==0 then
				for k=-2,2 do
					box(x+k,18,.98,.66,4.94,.36,graph,plate)
					for j=1,3 do box(x+k,16+j*.77,1.21,.45,.11,.12,(k+j)%4==0 and warm or sky,lit) end
				end
			else
				screen(F(x,18.41,1.03),4.79,3.06,"CARGA / 0"..(5+i),2)
				box(x,15.59,1.69,5.9,2.23,1.78,blue)
			end
			box(x,17.87,3.66,6.36,6.69,.15,sky,glass,"Visor").Transparency=.68
			box(x,15.28,3.98,6.38,1.47,.58,blue)
			box(x,16.2,4.27,6.38,.105,.12,chrome)
			box(x,17.9,4.21,6.38,.16,.18,graph)
		end
		for i=-4,3 do box((i+.5)*6.49,17.91,3.9,.28,6.94,1,graph) end
		for _,s in sides do
			box(22.7*s,17.9,2,1,6.98,4,graph)
			box(s*11.5,22.73,1.44,22.2,1,1,blue)
			for j=0,2 do cyl(s*11.5,23.44+j*.75,1.78,.59,22.6,j==1 and orange or steel,metal,X) end
			local rail=box(s*12.7,20.87,2,7,.28,.53,ice,lit)
			if north then lamp(rail,ice,15,1.82,down) end
		end
	end
	group("10 • Galeria norte",F(0,0,-33),function() gallery(true) end)
	group("11 • Galeria sul",F(0,0,33)*R(0,180,0),gallery)


	local function counter(w,c)
		box(0,.32,0,w-.6,.55,3.6,black,rubber,"Rodapé",true)
		box(0,1.86,0,w-.3,2.57,3.89,graph,metal,"Gabinete",true)
		box(0,3.31,0,w,.34,4.31,steel,metal,"Tampo",true)
		for i=-1,1 do
			local x=i*w/3.12
			for j=0,2 do
				local y=1.05+.81*j
				box(x,y,2,w*.31,.73,.21,(i==0 or j==2) and c or blue)
				box(x,y+.097,2.148,w*.22,.128,.15,black)
				box(x,y+.13,2.22,w*.16,.067,.097,chrome)
			end
		end
	end
	local function awning(w,y,title,clr)
		for _,s in sides do box(s*(w*.5-.21),y*.5,-2.3,.52,y,.82,steel) end
		box(0,y,-.68,w+.55,.41,4.1,graph,metal,"Marquise")
		box(0,y+.88,.87,w,1.54,.91,coal,plate)
		if title then tag(F(0,y+.85,1.363),w-.9,1.245,title,clr,black,true) end
		lamp(box(0,y-.27,.61,w-.95,.17,.75,clr==warm and H("FFB261") or ice,lit,"Faixa de serviço"),clr==warm and H("FFB165") or ice,15,1.78,down,118)
	end
	local function cog(x,y,z,r,axis)
		local cf=F(x,y,z)*(axis or X)
		B("Volante",V(.41,r*1.72,r*1.72),cf*Z,steel,metal,false,true)
		for j=0,9 do B("Dente",V(r*.36,r*.3,.34),cf*R(0,0,j*36)*F(0,r*.89,0),steel) end
		B("Cubo",V(.55,r*1.16,r*1.16),cf*Z,coal,metal,false,true)
		B("Rolamento",V(.62,r*.65,r*.65),cf*Z,chrome,metal,false,true)
		B("Pino",V(.67,r*.37,r*.37),cf*Z,black,metal,false,true)
	end
	local function extinguisher(x,z)
		box(x,.087,z,1.18,.07,1.18,graph,plate)
		cyl(x,.22,z,1.16,.34,coal)
		cyl(x,1.47,z,.91,2.26,red,matte,Y,"Extintor",true)
		cyl(x,1.52,z,.945,.73,white,matte)
		cyl(x,2.64,z,.69,.23,red)
		cyl(x,2.89,z,.24,.4,steel)
		box(x,3.14,z,.9,.12,.24,black)
		cable({V(x,2.89,z),V(x+.64,2.73,z),V(x+.69,2.21,z),V(x+.48,1.81,z)},.13)
	end
	group("12 • Manutenção",F(-16.94,0,-29.41),function()
		counter(12.95,orange)
		awning(13.2,10.5,nil,warm)
		box(0,6.99,-1.85,12.26,6.99,.44,blue,plate,"Painel perfurado",true)
		for j=0,2 do box(0,5+j*1.79,-1.52,12.19,.21,.22,coal) end
		for j=0,5 do
			local x=-5+j*1.3

			box(x,8.84,-1.21,.23,.26,.62,black)
			if j<2 then
				box(x,7.3,-1.03,.21,2.85,.22,orange,matte)
				box(x,8.84,-1,1.17,.53,.45,chrome)
				box(x,6.03,-1,.29,1.06,.31,black,rubber)
			else
				local len=3.51-j*.34
				box(x,8.84-len*.5,-1.13,.24,len,.2,chrome)
				cyl(x,8.84,-1.13,.77,.22,chrome,metal,Z)
				cyl(x,8.84,-1.13,.42,.26,black,metal,Z)
				for _,s in sides do
					B("Boca",V(.21,.59,.22),F(x+s*.22,8.75-len,-1.1)*R(0,0,s*32),chrome,metal)
				end
			end
		end
		cog(4.2,7.99,-1.11,1.34)
		cog(2.64,6.08,-1.11,.99)
		box(-4.3,3.97,.66,3.42,.98,1.46,red,metal,"Maleta")
		box(-4.3,4.54,.66,3.47,.19,1.51,coal)
		box(-4.3,4.73,.66,1.24,.26,.29,black)
		for _,s in sides do box(-4.3+s,4.38,1.44,.26,.44,.1,chrome) end
		-- Torno de bancada, eixo e manípulo.
		box(3.44,3.65,.49,2.64,.34,2.44,graph)
		for _,s in sides do
			box(3.44+s*.73,4.23,.49,.51,1.12,1.66,sea)
			box(3.44+s*.73,4.83,.49,.58,.17,1.83,chrome)
		end
		cyl(3.77,4.02,.49,.28,3.7,chrome,metal,X)
		cyl(5.51,4.02,.49,.119,1.43,steel,metal,Y)
		cog(0,3.82,.29,1.21,R(-90,0,0))
		extinguisher(7.61,1.53)
	end)
	group("13 • Fabricação",F(16.98,0,-28.89),function()
		awning(13.24,10.83,"FABRICAÇÃO",ice)
		box(2.23,1.49,0,8.41,2.89,5.39,blue,metal,"Impressora",true)
		box(2.23,3,0,8.61,.35,5.58,coal,plate)
		box(2.23,6.84,-2.41,8.41,7.46,.48,graph,metal,"Fundo da impressora",true)
		fan(2.26,7.68,-2.08,4.28)
		for _,s in sides do
			local x=2.23+s*3.78
			box(x,6.69,1.98,.94,7.4,1.16,white,metal,"Guia",true)
			box(x,6.69,2.62,.35,6.29,.17,graph)
			cyl(x-s*.61,6.79,.25,.26,7.21,chrome)
			box(x,6.83,-.19,.15,7.12,3.4,sky,glass).Transparency=.66
		end
		box(2.23,10.34,0,8.82,.63,5.58,coal)
		box(2.23,8.82,.25,7.24,.76,.84,steel)
		local function carriage(p)
			p:SetAttribute("Carro",true)
		end
		carriage(box(2.23,8.64,.25,2.29,1.67,1.93,orange,metal,"Extrusora"))
		carriage(cyl(2.23,7.44,.25,.83,.76,graph))
		carriage(cyl(2.23,6.93,.25,.4,.32,chrome))
		carriage(cyl(2.23,6.29,.25,.092,.96,cyan,lit,Y,"Laser"))
		cable({V(2.23,9.44,.25),V(2.64,9.87,.25),V(4.58,9.82,.25),V(5.2,8.69,.25)},.17)
		cyl(2.23,3.35,.25,4.18,.34,black)
		cyl(2.23,3.59,.25,3.67,.13,sky,lit)
		for i=0,5 do
			B("Lâmina",V(2.27-i*.089,.35,1.96),F(2.23,3.83+i*.36,.25)*R(0,i*9,0),i==5 and amber or steel,metal)
		end
		lamp(box(2.23,9.93,1.92,6,.12,.52,ice,lit),cyan,11,1.45,down)
		data.forge=screen(F(2.23,1.61,2.86),4.62,1.92,"FABRICAÇÃO",2)
		data.forge.Name,data.forge.CanQuery="BancadaFabricacao",true
		for j=0,3 do
			local btn=cyl(5.33,.83+j*.47,2.77,.28,.18,j==2 and cyan or orange,lit,Z)
			if j==2 then led(btn,1.23) end
		end
		box(-4.26,1.38,.86,4,2.68,5.96,graph,metal,"Alimentador",true)
		for _,k in sides do box(-4.23+k*1.88,2.87,.8,.25,.49,6.13,orange) end
		for i=0,10 do cyl(-4.23,2.84,-1.84+i*.525,.481,3.42,steel,metal,X,"Rolete") end
		box(-4.23,3.51,1.92,2.38,.87,1.93,blue,metal,"Lingote")
		hazard(F(-4.23,1.91,3.87),5,.67)
		for i=0,2 do box(-4.23,.54+i*.27,3.89,3,.12,.12,black) end
	end)


	group("14 • Engenharia",F(-29.46,0,-9.16)*R(0,90,0),function()
		counter(13.96,sea)
		awning(14.3,10.73,nil,ice)
		box(0,7.02,-2.23,13.52,7,.42,coal,metal,"Prancheta",true)
		for i=-1,1 do
			cyl(i*4.51,5.19,-.97,.28,3.47,steel)
			screen(F(i*4.47,6.91,-.71+math.abs(i)*.57)*R(0,-i*14,0),4.11,i==0 and 3.72 or 3.1,({"ENSAIO","REBITE","POTÊNCIA"})[i+2],i==0 and 1 or 2)
		end
		local blueprint=box(-4.44,3.505,.96,3.61,.045,1.89,sea,matte,"Projeto")
		local g=pane(blueprint,true,Enum.NormalId.Top)
		for i=0,8 do mark(g,.05+i*.105,.04,.004,.9,sky) end
		for i=0,4 do mark(g,.04,.1+i*.19,.92,.005,sky) end
		mark(g,.06,.09,.43,.2,ice,"EIXO   //   24")
		for i=0,3 do mark(g,.19+i*.17,.5-.05*i,.16,.12+.1*i,white) end
		cyl(-4.57,3.61,-.18,.25,3.73,white,matte,X,"Planta")
		box(0,3.56,.92,4.9,.158,1.42,black,rubber)
		for i=-1,1 do box(0,3.67,.92+i*.34,4.38,.086,.22,blue) end
		cog(4.66,3.82,.64,1.21,R(-90,0,0))
		for _,s in sides do
			box(s*7.96,3.66,0,1.37,7.22,3.36,coal,plate,"Torre",true)
			for i=1,6 do box(s*7.96,2.6+i*.62,1.74,.96,.22,.13,i%3==0 and sky or steel,i%3==0 and lit or metal) end
		end
	end)
	group("15 • Estoque",F(-29.88,0,10.49)*R(0,90,0),function()
		awning(15,10.24,nil,warm)
		box(0,5.04,-2.31,14.47,10,.47,graph,plate,"Fundo",true)
		for i=-1,1 do
			local x=i*6.97
			box(x,5.15,2.36,.42,10.24,.43,steel,metal,"Prumo",true)
			box(x,5.15,-2.4,.42,10.24,.43,steel)
		end
		for j=0,2 do
			local y=.42+3.14*j
			box(0,y,0,14.61,.34,4.14,blue,metal,"Prateleira",true)
			box(0,y,2.12,14.56,.22,.14,orange)
			for i=0,3 do
				local x=(i-1.5)*3.42
				local k=j*4+i
				if k==6 or k==9 then
					for b=-1,1 do
						cyl(x+b*.87,y+1.25,.15,.79,2.16,steel,metal,Y,"Cartucho")
						cyl(x+b*.87,y+1.89,.15,.81,.44,orange)
						cyl(x+b*.87,y+2.38,.15,.46,.16,coal)
					end
				elseif k==1 or k==10 then
					cog(x,y+1.44,.6,1.24)
					box(x,y+.34,.65,2.51,.36,1.43,coal)
				else
					local h=1.55+(k%3)*.26
					box(x,y+.17+h*.5,.06,2.88,h,2.84,k%3==1 and sea or graph,metal,"Caixa")
					box(x,y+.28+h,.06,3,.22,2.92,steel)
					tag(F(x,y+.22+h*.5,1.513),1.83,.74,({"P - 14","M - 08","C - 36","S - 11"})[i+1],ice)
					for _,s in sides do box(x+s*1.13,y+.2+h*.5,1.54,.17,h,.19,gold) end
				end
			end
		end
	end)
	group("16 • Força e pressão",F(29.84,0,-9.78)*R(0,-90,0),function()
		awning(15.7,11.38,nil,warm)
		box(0,.32,0,15.5,.53,5,graph,plate,"Base",true)
		for _,s in sides do
			local x=5.64*s
			cyl(x,4.95,0,3.41,8.74,s<0 and sea or orange,metal,Y,"Reservatório",true)
			for _,y in {1.2,2.2,7.67,8.72} do cyl(x,y,0,3.64,.31,steel) end
			cyl(x,9.52,0,2.67,.46,graph)
			cyl(x,10.04,0,.65,.67,chrome)
			cyl(x,6.06,1.84,1.58,.5,coal,metal,Z,"Pressão")
			cyl(x,6.06,2.1,1.29,.09,white,matte,Z)
			B("Ponteiro",V(.11,.56,.09),F(x,6.06,2.19)*R(0,0,38*s)*F(0,.21,0),red,matte)
			tag(F(x,4.05,1.77),2,.99,s<0 and "AR" or "N₂",white)
			cable({V(x,10.35,0),V(x-s*.78,10.86,0),V(s*2.9,10.86,0),V(s*2.17,10.26,0),V(s*2.17,4,0)},.62,steel,metal)
		end
		box(0,3.645,0,6.47,6.1,3.99,coal,metal,"Gerador",true)
		fan(0,3.61,2.09,5.35)
		for j=0,2 do cyl(0,7.02+j*.68,0,.51,6.47,steel,metal,X) end
		hazard(F(0,.98,2.16),8,.59)
		extinguisher(8.59,1.98)
	end)
	group("17 • Prototipagem",F(29.22,0,10.29)*R(0,-90,0),function()
		awning(15.26,11.42,nil,ice)
		for _,s in sides do
			local x=s*3.81
			for _,k in {1.16,10.12} do
				cyl(x,k,0,6.46,1.89,graph,metal,Y,"Cápsula",true)
				cyl(x,k,0,6.62,.25,steel)
				cyl(x,k+(k<5 and .93 or -.93),0,6.04,.2,cyan,lit)
			end
			cyl(x,.136,0,6.62,.174,coal)
			cyl(x,5.64,0,5.88,6.93,sky,glass,Y,"Vidro",true).Transparency=.74
			for _,k in sides do cyl(x+k*2.84,5.66,0,.41,7.45,chrome) end
			cyl(x,3.27,0,1.37,2.22,steel)
			cyl(x,4.19,0,2.97,.35,graph)
			local c=s<0 and orange or white
			-- Tronco desmontado com encaixes de ombro e núcleo toroidal.
			box(x,5.57,0,2.85,2.33,1.87,c,metal,"Chassi")
			for _,t in sides do
				cyl(x+t*1.68,6.16,0,1.73,.66,graph,plate,X)
				B("Proteção",V(1.34,.62,1.82),F(x+t*1.29,6.83,0)*R(0,0,-t*21),c)
				cable({V(x+1.87*t,6,.18),V(x+1.94*t,4.93,.45),V(x+1.22*t,4.36,.48)},.18)
			end
			cyl(x,5.74,.94,1.89,.49,black,metal,Z)
			cyl(x,5.74,1.24,1.37,.19,chrome,metal,Z)
			cyl(x,5.74,1.38,.97,.17,s<0 and amber or ice,lit,Z)
			cyl(x,7,0,.83,.65,graph)
			if s>0 then
				box(x,7.73,0,1.76,1.29,1.51,blue)
				box(x,7.82,.78,1.36,.27,.15,cyan,lit)
			end
			tag(F(x,1.52,3.19),3.72,.82,s<0 and "P - 01    /    TÓRAX" or "P - 02    /    TESTE",ice,black,true)
			lamp(cyl(x,9.04,0,1.63,.13,ice,lit),ice,10,1.52,Enum.NormalId.Left,82)
		end
	end)
	group("18 • Controle",F(0,0,29.83)*R(0,180,0),function()
		counter(17.81,sea)
		awning(18.12,11.62,nil,ice)
		box(0,7.47,-1.92,17.6,7.93,.6,graph,metal,"Painel",true)
		for i=-1,1 do
			local x=5.64*i
			screen(F(x,8.49,-1.46),5.25,3.78,({"ATUADORES","DIAGNÓSTICO","CICLOS"})[i+2],i==0 and 1 or 2)
			screen(F(x,4.85,.3)*R(-24,0,0),4.88,2.36,"SISTEMA   0"..(2+i),2)
			cyl(x,4.13,.11,.4,1.29,steel)
			box(x,3.56,1.55,4.81,.15,.83,black)
			for k=0,6 do box(x-1.99+k*.66,3.69,1.54,.46,.13,.44,k==5 and amber or blue,k==5 and lit or matte) end
		end
		for _,s in sides do
			for j=0,2 do
				local x=(11.4+4.32*j)*s
				box(x,6.53,.32,4.26,12.96,3.4,coal,plate,"Rack",true)
				box(x,6.43,2.1,3.97,12.11,.27,steel)
				box(x,6.43,2.33,3.62,11.79,.27,black)
				for i=0,8 do
					local y=1.49+i*1.22
					box(x,y,2.53,3.34,.92,.23,graph,plate)
					box(x-.39,y,2.68,1.93,.23,.09,black)
					local l=box(x+1.16,y,2.68,.39,.15,.11,(i+j)%4==0 and amber or sky,lit)
					if i==j*2 then led(l,1.31,j*.2) end
				end
			end
			box(s*15,13.21,2.1,10,.21,.72,H("FFB767"),lit)
		end
	end)
end
return {build=build}
