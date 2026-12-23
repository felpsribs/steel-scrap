--!nonstrict
-- Steel Scrap | Oficina de criação. Eixos locais em studs, frente das máquinas em +Z.
-- O mesmo módulo monta o cenário no Studio, no Lune e no fallback de World.build.
--
-- O mapa guarda colisão, telas, luzes e uma versão simples de cada volume (atributo Reserva).
-- No cliente, Equipamentos.client.luau instala as malhas esculpidas e esconde a reserva.
-- Se o aparelho não tiver memória para uma malha, a reserva correspondente continua visível.
local V,F,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local function R(x,y,z) return CFrame.Angles(math.rad(x),math.rad(y),math.rad(z)) end
local M=Enum.Material
local metal,concrete,matte,lit,glass=M.Metal,M.Concrete,M.SmoothPlastic,M.Neon,M.Glass
local black,graph,steel,stone,floor=rgb(9,11,13),rgb(44,48,53),rgb(96,100,105),rgb(120,117,111),rgb(30,32,36)
local ice,amber,white,dim=rgb(120,226,255),rgb(255,158,54),rgb(235,240,245),rgb(150,160,168)
local warm,cool,tungsten=rgb(255,246,234),rgb(214,232,255),rgb(255,194,128)
local sides={-1,1}
-- Vitrines em arco no fundo da sala: x, z, giro.
local bays={{0,-24.7,0},{-8.1,-24.5,7},{8.1,-24.5,-7},{-16,-23.2,20},{16,-23.2,-20}}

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
		p.CastShadow=false
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=parent
		return p
	end
	-- Volume sólido que a malha indicada substitui na tela.
	local function solid(key,name,x,y,z,w,h,d,c,m)
		local p=B(name,V(w,h,d),F(x,y,z),c,m,true)
		p:SetAttribute("Reserva",key)
		return p
	end
	local function lamp(x,y,z,color,power,range,face,angle,extra)
		local p=B("Luminária",V(.2,.2,.2),F(x,y,z),black,matte)
		p.Transparency=1
		local l=Instance.new(face and "SpotLight" or "PointLight")
		if face then l.Face,l.Angle=face,angle end
		l.Color,l.Brightness,l.Range,l.Shadows=color,power,range,false
		if extra then l:SetAttribute("Extra",true) end
		l.Parent=p
		return l
	end
	local function aim(x,y,z,target,color,power,range,angle,extra)
		local l=lamp(x,y,z,color,power,range,Enum.NormalId.Front,angle,extra)
		l.Parent.CFrame=CFrame.lookAt((base*F(x,y,z)).Position,(base*F(target)).Position)
		return l
	end
	-- Telas desenhadas em interface. Barras com o atributo Barra variam no cliente.
	local function pane(name,w,h,cf,power,clear)
		local p=B(name,V(w,h,.03),cf,black,matte)
		if clear then p.Transparency=1 end
		local g=Instance.new("SurfaceGui")
		g.Face=Enum.NormalId.Back
		g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize=Vector2.new(math.ceil(w*90),math.ceil(h*90))
		g.LightInfluence,g.Brightness,g.MaxDistance=0,power or 1.4,75
		g.Parent=p
		return g,p
	end
	local function area(g,x,y,w,h,c,t)
		local o=Instance.new("Frame")
		o.BorderSizePixel=0
		o.Position,o.Size=UDim2.fromScale(x,y),UDim2.fromScale(w,h)
		o.BackgroundColor3,o.BackgroundTransparency=c,t or 0
		o.Parent=g
		return o
	end
	local function outline(g,x,y,w,h,c)
		local o=area(g,x,y,w,h,c,.86)
		local s=Instance.new("UIStroke")
		s.Color,s.Thickness,s.Parent=c,2,o
		return o
	end
	local function text(g,x,y,w,h,c,s)
		local o=Instance.new("TextLabel")
		o.BackgroundTransparency=1
		o.Position,o.Size=UDim2.fromScale(x,y),UDim2.fromScale(w,h)
		o.Font=Enum.Font.GothamBlack
		o.TextScaled,o.TextColor3,o.Text=true,c,s
		o.Parent=g
		return o
	end
	local function grid(g,c)
		for i=1,7 do area(g,i/8,0,.002,1,c,.86) area(g,0,i/8,1,.004,c,.86) end
	end
	local function bars(g,x,y,w,h,n,c,seed)
		for i=0,n-1 do
			local track=area(g,x,y+i*h/n,w,h/n*.45,c,.82)
			local v=area(track,0,0,.45+.4*math.abs(math.sin(i*1.7+seed)),1,c,.1)
			v:SetAttribute("Barra",seed+i*.37)
		end
	end
	local function fighter(g,x,y,k,aspect,c)
		for _,b in {{.4,0,.2,.13},{.27,.15,.46,.3},{.1,.16,.14,.2},{.76,.16,.14,.2},{.08,.38,.15,.24},{.77,.38,.15,.24},
			{.36,.47,.28,.09},{.3,.58,.16,.2},{.54,.58,.16,.2},{.27,.8,.2,.2},{.53,.8,.2,.2}} do
			outline(g,x+b[1]*k/aspect,y+b[2]*k,b[3]*k/aspect,b[4]*k,c)
		end
	end
	local function sign(name,w,h,cf,c)
		local g=pane(name,w,h,cf,1.6)
		text(g,.04,.1,.92,.8,c,name)
	end
	local down=Enum.NormalId.Bottom

	group("01 • Casco",F(),function()
		solid("Piso","Fundação",0,-1,-1,62,2,58,floor,concrete)
		solid("Teto","Cobertura",0,26.5,-1,62,1,58,graph,metal)
		for _,s in sides do
			solid("Vao","Lateral",s*29.2,13,-1,1,26,54,stone,concrete)
			-- Planos inclinados da casca: seguram a câmera antes de ela atravessar os painéis altos.
			local slope=solid("Vao","Lateral alta",s*25.61,15.73,-1.35,.6,10.1,51.88,stone,concrete)
			slope.CFrame*=CFrame.Angles(0,0,s*math.rad(29.75))
			slope=solid("Teto","Água do teto",s*11.9,23.1,-1.35,24.2,.6,51.88,graph,metal)
			slope.CFrame*=CFrame.Angles(0,0,-s*math.rad(12.13))
			solid("Empena","Empena",0,13,s<0 and -27.7 or 25,57.4,26,.6,stone,concrete)
		end
	end)
	-- Janelas do teto e a luz geral. Uma única lâmpada projeta sombra.
	group("02 • Iluminação",F(),function()
		for _,s in sides do
			for _,z in {-19,-1,17} do aim(s*15,21.3,z,V(s*13,0,z),warm,1.76,40,120) end
			for _,z in {-14.5,3.5,17} do aim(s*26.5,10.5,z,V(s*28.5,15,z),warm,1.6,16,120,true) end
			aim(s*9,20,14,V(s*2,5,-3),s<0 and cool or warm,1.68,42,50).Shadows=s>0
		end
		aim(0,21,-3,V(0,0,-3),warm,1.32,34,70)
		lamp(0,11,-24,warm,2,26,nil,nil,true)
		lamp(0,11,23,tungsten,1.5,24,nil,nil,true)
	end)
	group("03 • Célula de montagem",F(0,0,-3),function()
		local function disc(name,y,d,h,c,m,key)
			local p=B(name,V(h,d,d),F(0,y,0)*R(0,0,90),c,m,true,true)
			if key then p:SetAttribute("Reserva",key) end
			return p
		end
		disc("Degrau",.24,14.8,.48,graph,metal,"Plataforma")
		disc("Tablado",.73,10.6,.49,steel,metal,"Plataforma")
		-- Superfície de apoio do lutador: a câmera da montagem depende do topo em Y=1.
		disc("Berço",.988,8.82,.024,steel,metal,"Plataforma")
		local scan=B("Varredura",V(.048,8.22,8.22),F(0,2.2,0)*R(0,0,90),ice,lit,false,true)
		scan.Transparency=.82
		scan:SetAttribute("Varredura",true)
		for _,s in sides do
			group("Braço",F(s*10.4,0,0),function()
				solid("Braco","Base do braço",0,2.3,0,3.8,4.6,3.8,graph,metal)
			end)
		end
	end)
	group("04 • Bancada de criação",F(-25.4,0,1)*R(0,90,0),function()
		solid("Bancada","Tampo",0,1.8,0,13,3.6,5.2,graph,metal)
		local function monitor(name,x,y,z,yaw,w,h,tilt)
			return pane(name,w-.24,h-.24,F(x,z,-y)*R(0,yaw,0)*R(tilt,0,0)*F(0,0,.112))
		end
		local g=monitor("Diagnóstico",-4.85,.75,4.62,28,2,1.4,-8)
		grid(g,ice) bars(g,.08,.14,.5,.72,6,ice,2) area(g,.66,.14,.26,.32,amber,.3) bars(g,.66,.56,.26,.3,3,amber,5)
		g=monitor("Projeto",-1.15,1.15,4.62,-10,2,1.4,-8)
		grid(g,ice) fighter(g,.1,.1,.8,1.5,ice) bars(g,.68,.16,.26,.6,5,ice,7)
		local main
		g,main=monitor("Bancada",2.1,1.75,6,-6,3.3,1.95,-6)
		grid(g,ice) fighter(g,.05,.14,.76,1.72,ice) bars(g,.52,.34,.42,.4,5,ice,3) area(g,.52,.8,.42,.09,amber,.15)
		main.CanQuery=true
		data.bench=main
		sign("MONTAGEM",3.1,.5,F(2.1,7.42,-1.75)*R(0,-6,0),white)
		lamp(-1,7,1.4,tungsten,1.7,12)
	end)
	group("05 • Projeção técnica",F(-25.6,11.2,-9.9)*R(0,90,0)*R(14,0,0),function()
		local g,p=pane("Holograma",6.2,4.4,F(),1.8,true)
		p:SetAttribute("Projecao",true)
		outline(g,.01,.01,.98,.98,amber) grid(g,amber) fighter(g,.3,.1,.8,1.41,amber)
		bars(g,.05,.16,.2,.5,5,amber,9) bars(g,.78,.3,.17,.5,5,amber,4)
		local sweep=area(g,0,0,1,.012,amber,.2)
		sweep.Name="Feixe"
	end)
	group("06 • Vitrines",F(),function()
		for i,v in bays do
			group("Vitrine",F(v[1],0,v[2])*R(0,v[3],0),function()
				solid("Vitrine","Nicho",0,6.95,0,7.4,13.9,4.8,steel,glass).Transparency=.72
				sign(i==2 and "SEU LUTADOR" or "VAGA",3.4,.52,F(0,12.9,2.68),i==2 and amber or dim)
				lamp(0,11.6,.6,rgb(232,243,255),4.5,15,down,85,i>3)
			end)
		end
	end)
	group("07 • Loja de componentes",F(27,0,0)*R(0,-90,0),function()
		for i,x in {-9.4,-1.1} do
			solid("Loja","Expositor",x,5.25,0,8.1,10.5,3.2,graph,metal)
			sign(i==1 and "COMPONENTES" or "ESTRUTURAS",6.2,.6,F(x,9.78,1.86),white)
			lamp(x,6.4,2.4,rgb(225,240,255),1.5,9,nil,nil,i==2)
			solid("Totem","Totem",x,1.8,5.1,.8,3.6,.8,steel,metal)
			local g=pane("Consulta",2.15,1.22,F(x,3.5,5.25)*R(38-90,0,0)*F(0,0,.13))
			grid(g,ice) outline(g,.05,.1,.4,.8,ice) bars(g,.52,.16,.42,.66,5,ice,i)
		end
	end)
	group("08 • Fabricação",F(26,0,13.6)*R(0,-90,0),function()
		solid("Fabrica","Célula",0,5.55,0,12,11.1,4.9,graph,metal)
		sign("FABRICAÇÃO",5.4,.66,F(-1.3,10.62,2.43)*R(-29,0,0),amber)
		local g,p=pane("BancadaFabricacao",1.95,1.45,F(4.7,6.5,-.11))
		grid(g,ice) bars(g,.1,.14,.8,.5,4,ice,6) area(g,.1,.74,.8,.14,amber,.1)
		p.CanQuery=true
		data.forge=p
		lamp(-1.3,8,1.2,tungsten,1.6,10)
	end)
	group("09 • Ferro Velho",F(-20.4,0,25.2)*R(0,180,0),function()
		solid("Porta","Batente",0,6,.625,11.4,12,.25,graph,metal)
		sign("FERRO VELHO",7.4,.84,F(0,10.95,1.3),amber)
		local p=B("Portal_Yard",V(8,8,.17),F(0,4.114,1.5),amber,lit)
		p.CanQuery,p.Transparency=true,1
		data.portals[p]="Yard"
		-- Balizas próprias desta porta. World.gate reconhece o pórtico pronto.
		local gate=Instance.new("Model")
		gate.Name="Portico"
		local old=parent
		parent=gate
		for _,s in sides do
			for i=0,2 do
				local a=B("Baliza",V(.5,.06,.9),F(s*2.6,.06,2.6+i*1.5),amber,lit)
				a:SetAttribute("Pisca",1.4)
				a:SetAttribute("Fase",i*.25)
			end
		end
		parent=old
		gate.Parent=p
	end)
	group("10 • Apoio",F(),function()
		for _,z in {-9.9,12} do
			group("Armário",F(-27.3,0,z)*R(0,90,0),function() solid("Armario","Armário",0,4,0,7.1,8,2.3,graph,metal) end)
		end
		for _,v in {{-21.1,10.6,118},{17.1,10,-50}} do
			group("Carrinho",F(v[1],0,v[2])*R(0,v[3],0),function() solid("Carrinho","Carrinho",0,1.6,0,3.1,3.1,1.9,steel,metal) end)
		end
	end)
end
return {build=build}
