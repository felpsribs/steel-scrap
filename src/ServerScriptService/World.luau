--!nonstrict
-- Steel Scrap | Cenários. Coordenadas em studs, relativas ao centro de cada área.
-- Malhas e estruturas físicas independentes. Só o piso, os limites e os volumes grandes têm colisão.
local World = {}
local lighting = game:GetService("Lighting")
local CF, V, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local M = Enum.Material
local ferro, chapa, tinta = M.Metal, M.DiamondPlate, M.SmoothPlastic
local luz = M.Neon
local preto, grafite, chumbo, aco = rgb(15,20,26), rgb(32,43,52), rgb(64,77,83), rgb(144,156,152)
local cobre = rgb(185,89,43)
local ciano, laranja = rgb(41,240,249), rgb(255,112,35)
local papel, amarelo = rgb(255,239,203), rgb(255,176,42)
local function rot(x,y,z)
	return CFrame.Angles(math.rad(x),math.rad(y),math.rad(z))
end
local frente, discoY = rot(0,180,0),rot(0,0,90)
-- Iluminação base gravada no place: é o preset do Ferro Velho, onde todos surgem.
-- Cada cliente troca o preset por zona com Ambiente.apply (StarterPlayerScripts).
-- Mantenha estes valores iguais a Ambiente.Presets.Yard.
local function iluminacao()
	-- TimeOfDay (texto) é o campo gravado no arquivo; 15:24 equivale a ClockTime 15,4.
	lighting.TimeOfDay = "15:24:00"
	lighting.GeographicLatitude = 21
	lighting.Brightness = 1.96
	lighting.GlobalShadows = true
	lighting.ExposureCompensation = -0.06
	-- Luz rasante e sombras frias para separar os planos da fundição.
	lighting.Ambient = rgb(106,102,124)
	lighting.OutdoorAmbient = rgb(158,159,181)
	lighting.ColorShift_Top = rgb(242,212,182)
	lighting.ColorShift_Bottom = rgb(75,80,104)
	lighting.EnvironmentDiffuseScale = 0.42
	lighting.EnvironmentSpecularScale = 0.55
	local function efeito(class)
		local obj = lighting:FindFirstChildOfClass(class) or Instance.new(class)
		obj.Parent = lighting
		return obj
	end
	local ar = efeito("Atmosphere")
	ar.Color,ar.Decay = rgb(171,184,213),rgb(91,95,138)
	ar.Haze, ar.Glare, ar.Density, ar.Offset = 3.45,0.22,0.43,0.08
	local raios = efeito("SunRaysEffect")
	raios.Intensity,raios.Spread = .055,.72
	local brilho = efeito("BloomEffect")
	brilho.Intensity,brilho.Size,brilho.Threshold = 0.3,24,1.12
	local filtro = efeito("ColorCorrectionEffect")
	filtro.Contrast,filtro.Saturation,filtro.Brightness = 0.037,-0.18,0
	filtro.TintColor = rgb(251,245,255)
end

local function referencias()
	return {
		spawns = { Yard=CF(0,3.5,76), Shop=CF(591,3.5,15) },
		nodes={}, portals={},
	}
end

-- Retrofit nos dois vãos existentes. Conserva placa, colisões e referência do prompt.
function World.gate(door)
	local existing=door:FindFirstChild("Portico")
	if existing then return existing end
	local frame=Instance.new("Model")
	frame.Name,frame.Parent="Portico",door
	local yard=door.Name=="Portal_Shop"
	local color=yard and ciano or amarelo
	local origin=door.CFrame*CF(0,-(yard and 3.96 or 4.114),0)
	local half=door.Size.X*.5
	local function part(name,x,y,z,w,h,d,col,material,angle)
		local a=Instance.new("Part")
		a.Name,a.Size=name,V(w,h,d)
		a.Anchored,a.CanCollide,a.CanQuery,a.CanTouch=true,false,false,false
		a.CastShadow=false
		a.CFrame=origin*CF(x,y,z)*(angle or CF())
		a.Material,a.Color,a.Parent=material or ferro,col,frame
		return a
	end
	door.Transparency=1
	for _,a in door:GetChildren() do
		if a:IsA("ParticleEmitter") then a.Rate=2 a.Lifetime=NumberRange.new(.75) end
	end
	if yard then
		-- Luz embutida na garganta do túnel. O volume do prompt permanece livre.
		for _,s in {-1,1} do
			part("Guia",s*7.75,3.65,3.47,.19,7.36,.17,color,luz)
			part("Chanfro",s*6.65,8.37,3.47,.19,3.14,.17,color,luz,rot(0,0,45*s))
			part("Lâmpada",s*3.56,9.48,3.47,3.8,.18,.17,color,luz)
			for _,z in {-3.4,-9.6} do
				local a=part("Calha",s*4.4,8.75,z,3.88,.19,.84,color,luz)
				local lamp=Instance.new("PointLight")
				lamp.Color,lamp.Range,lamp.Brightness,lamp.Parent=color,13,1.18,a
			end
		end
		return frame
	end
	local top=12.54
	part("Viga",0,top,0,half*2+4.8,.46,2.1,grafite,chapa)
	part("Cabo",0,top+.44,0,half*2+3.8,.35,.35,cobre).Shape=Enum.PartType.Cylinder
	part("Linterna",0,7.49,.5,half*1.7,.17,1.25,papel,luz)
	for _,s in {-1,1} do
		local x=s*(half+.85)
		part("Longarina",x,4.18,1.28,1.63,8,1.23,grafite,chapa)
		part("Canal",x,4.48,1.96,1.16,5.6,.18,preto)
		part("Pistão",x,4.45,2.09,4.44,.48,.48,aco,ferro,discoY).Shape=Enum.PartType.Cylinder
		for _,y in {2.5,6.47} do
			part("Luva",x,y,2.09,.55,.74,.74,laranja,ferro,discoY).Shape=Enum.PartType.Cylinder
		end
		part("Baliza",s*(half+.14),4.6,1.98,.15,5.94,.18,color,luz)
		part("Base",x,1,1.48,2,1.76,1.99,chumbo,chapa)
		for i=-1,1 do
			part("Alerta",x+i*.54,1,2.51,.31,1.36,.05,amarelo,tinta,rot(0,0,-18))
		end
		part("Reforço",x+s*1.1,6.35,.29,.72,4.1,1.21,cobre,ferro,rot(0,0,s*32))
		part("Farol",x,top+.72,.11,.65,.91,.65,color,luz)
		for i=1,3 do
			part("Seta",s*(half-.67),2.68+i*1.06,1.33,.89,.19,.19,color,luz,rot(0,0,s*35))
			part("Seta",s*(half-.67),2.17+i*1.06,1.33,.89,.19,.19,color,luz,rot(0,0,-s*35))
		end
		for i=0,3 do
			part("Guia",s*(half-.35),yard and .26 or .165,2+i*1.56,.19,.05,1.04,color,luz)
		end
		local a=Instance.new("Attachment")
		a.Name,a.Position,a.Parent="Solda",V(s*(half+.55),2.89,2),door
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/fire_sparks_main.dds"
		e.Color,e.LightEmission=ColorSequence.new(papel,amarelo),1
		e.Rate,e.Lifetime,e.Speed=2,NumberRange.new(.3,.59),NumberRange.new(2,5)
		e.Acceleration,e.SpreadAngle=V(0,-24,0),Vector2.new(35,38)
		e.Size=NumberSequence.new(.23,0)
		e.Parent=a
	end
	return frame
end


-- No editor, só o ramo Yard é substituído. As bancadas, o estádio e suas
-- referências continuam exatamente como foram salvos no place.
function World.build(rebuildYard)
	iluminacao()
	local anterior = workspace:FindFirstChild("SteelWorld")
	if rebuildYard then
		assert(anterior and anterior:FindFirstChild("Yard"))
		anterior.Yard:Destroy()
		lighting:SetAttribute("PreviaArena",nil)
		lighting:SetAttribute("PreviaOficina",nil)
		local cam=workspace.CurrentCamera
		cam.CFrame=CFrame.lookAt(V(0,9,94),V(0,11,-6))
		cam.Focus=CF(0,11,-6)
		cam.FieldOfView=37
		lighting.FogStart,lighting.FogEnd,lighting.FogColor=64,308,rgb(119,132,167)
		-- Ambiente instala a atmosfera das zonas internas ao iniciar o cliente.
		lighting:FindFirstChildOfClass("Atmosphere"):Destroy()
	end
	if anterior and not rebuildYard then anterior:Destroy() end
	local mapa = rebuildYard and anterior or Instance.new("Folder")
	mapa.Name = "SteelWorld"
	mapa.Parent = workspace
	local data = referencias()
	local pasta, base
	local function zona(nome,x)
		pasta = Instance.new("Folder")
		pasta.Name,pasta.Parent = nome,mapa
		base = CF(x,0,0)
	end
	-- Usa pilha de referenciais para reposicionar conjuntos inteiros.
	local function grupo(cf,fn)
		local origem = base
		base = base * cf
		fn()
		base = origem
	end
	local function p(tam,cf,cor,mat,solido,nome,cilindro)
		local obj = Instance.new("Part")
		obj.Name = nome or "Estrutura"
		if cilindro then obj.Shape = Enum.PartType.Cylinder end
		obj.Size = tam
		obj.CFrame = base * cf
		obj.Anchored, obj.CanCollide, obj.CanTouch = true, solido == true, false
		obj.CanQuery = solido == true
		obj.CastShadow = mat ~= luz and tam.Magnitude > 2
		obj.Color,obj.Material = cor,mat or ferro
		obj.TopSurface,obj.BottomSurface = Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		obj.Parent = pasta
		return obj
	end
	local function foco(obj,cor,alcance,intensidade)
		local led = Instance.new("PointLight")
		led.Color,led.Range,led.Brightness = cor,alcance,intensidade
		led.Parent = obj
		return led
	end
	local function placa(cf,w,h,txt,cor,fundo)
		local face = p(V(w,h,0.25),cf*frente,fundo or preto,ferro,false,"Placa")
		local gui = Instance.new("SurfaceGui")
		gui.Face,gui.CanvasSize,gui.LightInfluence = Enum.NormalId.Front,Vector2.new(w*48,h*48),0
		gui.Parent = face
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size,label.Position = UDim2.fromScale(0.94,0.9),UDim2.fromScale(0.03,0.05)
		label.Font,label.TextScaled,label.TextColor3,label.Text = Enum.Font.GothamBlack,true,cor,txt
		label.Parent = gui
		return face
	end
	local function particula(obj,tex,cor,taxa,vida,v,ini,fim,opacidade)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/"..tex
		e.Color = ColorSequence.new(cor)
		e.Lifetime = NumberRange.new(vida*0.65,vida)
		e.Speed,e.Rate,e.SpreadAngle = NumberRange.new(v*0.45,v),taxa,Vector2.new(15,15)
		e.Size = NumberSequence.new(ini,fim)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),
			NumberSequenceKeypoint.new(0.12,1-opacidade),
			NumberSequenceKeypoint.new(0.65,1-opacidade*0.7),
			NumberSequenceKeypoint.new(1,1),
		})
		e.Rotation,e.RotSpeed = NumberRange.new(0,360), NumberRange.new(-50,50)
		e.Parent = obj
		return e
	end
	local function portal(cf,destino)
		local cor = ({Yard=amarelo,Shop=ciano})[destino]
		local nome = ({Yard="FERRO VELHO",Shop="OFICINA"})[destino]
		grupo(cf,function()
			if destino~="Shop" then
			p(V(10,0.25,4),CF(0,0.1,0),grafite,chapa,true)
			for _,s in {-1,1} do
				p(V(1.3,9,2.4),CF(s*4.5,4.5,0),chumbo,ferro,true)
				p(V(0.35,7.6,2.5),CF(s*3.98,4.1,0),cor,luz)
				p(V(1.9,2,2.9),CF(s*4.5,1,0),grafite,chapa)
				for i=1,3 do
					p(V(1.1,0.26,0.12),CF(s*4.45,i*0.47,1.48)*rot(0,0,18),cor,tinta)
				end
				p(V(1.8,0.06,0.36),CF(s*0.78,0.26,1.18)*rot(0,-s*26,0),cor,luz)
			end
			p(V(11,2.55,2.6),CF(0,8.85,0),preto,chapa,true)
			p(V(10.4,0.16,2.7),CF(0,10.08,0),cor,luz)
			placa(CF(0,8.88,1.34),10,2,nome,cor)
			end
			local porta = p(V(7.65,7.5,0.3),CF(0,3.96,0),cor,luz,false,"Portal_"..destino)
			porta.Transparency,porta.CanQuery = 0.78,true
			local point=foco(porta,cor,10,1.2)
			local ar = particula(porta,"SquareParticle.png",cor,9,1.4,2,0.1,0.03,0.85)
			ar.LightEmission = 1
			if pasta.Name=="Yard" then point.Enabled=false ar.Enabled=false end
			data.portals[porta] = destino
		end)
	end

	-- O ferro velho é independente dos galpões. Nós e portais continuam no mesmo registro.
	zona("Yard",0)
	require(script.Parent.Yard).build(pasta,data,portal)
	if rebuildYard then
		for door in pairs(data.portals) do World.gate(door) end
		return data
	end
	zona("Shop",600)
	require(script.Parent.Oficina).build(pasta,data)
	for door in pairs(data.portals) do World.gate(door) end
	zona("Arena",1200)
	require(script.Parent.Estadio).build(pasta,data,require(game.ReplicatedStorage.Steel.Config).Ring.scale)
	return data
end

-- Reutiliza o cenário gravado no place, mantendo as edições feitas no Studio.
function World.load()
	local previa=workspace:FindFirstChild("PreviaX1")
	if previa then previa:Destroy() end
	if lighting:GetAttribute("PreviaOficina") or lighting:GetAttribute("PreviaArena") then
		lighting:SetAttribute("PreviaArena",nil)
		iluminacao()
		lighting:SetAttribute("PreviaOficina",nil)
	end
	local mapa = workspace:FindFirstChild("SteelWorld")
	if not mapa then return World.build() end
	local data = referencias()
	for _,obj in mapa:GetDescendants() do
		local nome = obj.Name
		local id = nome:match("^Node(%d+)$")
		local alvo = nome:match("^Portal_(%a+)$")
		if id then
			table.insert(data.nodes,obj)
		elseif alvo and data.spawns[alvo] then
			data.portals[obj] = alvo
		elseif nome=="BancadaFabricacao" then
			data.forge=obj
		elseif nome=="Bancada" then
			data.bench = obj
		end
	end
	table.sort(data.nodes,function(a,b)
		return tonumber(a.Name:sub(5)) < tonumber(b.Name:sub(5))
	end)
	if not data.bench or #data.nodes==0 then return World.build() end
	
	return data
end
return World
