--!nonstrict
-- Steel Scrap | Ambiente. Iluminação por zona e animações locais do cenário.
-- Tudo roda só no cliente: nada replica para o servidor nem para os outros jogadores.
--
-- API
--   Ambiente.apply(zona)    "Yard" (Ferro Velho), "Shop" (Oficina), "Arena" (Arena X1) ou uma
--                           região ("Fabrica", "Mercado", "Militar", "Metropole").
--                           Faz a transição em ~0,8 s e liga as animações daquela zona.
--                           A primeira chamada inicia o animador. Zonas desconhecidas são ignoradas.
--   Ambiente.luta(ativa)    Foco de câmera e contraste do ringue durante a luta (Battle chama).
--   Ambiente.theme(regiao)  Tinge a arena com as cores da liga daquela região. nil ou "Yard" volta ao padrão.
--   Ambiente.qualidade()    Nível gráfico estimado de 1 a 10 (Automático conta como 6).
--   Ambiente.Presets        Tabelas de valores por zona, para ajuste fino.
--
-- Atributos lidos no cenário (gravados por World.build):
--   Pisca (período em s) e Fase (0..1)  peças neon que pulsam. Período > 1,5 s = baliza (pulso curto).
--   Eq (número)                         coluna do equalizador do telão; cresce a partir da base.
--   Varredura                           anel do holograma que sobe e desce.
--   Ambiente (em ParticleEmitter)       taxa reduzida à metade em qualidade baixa.
local Ambiente = {}
local Lighting = game:GetService("Lighting")
local Tween = game:GetService("TweenService")
local rgb = Color3.fromRGB

local TRANSICAO = TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

Ambiente.Presets = {
	-- Ferro Velho: névoa fria sobre o aço oxidado. Iguais a World.luau (iluminacao).
	Yard = {
		luz = { ClockTime = 15.4, Brightness = 1.96, Ambient = rgb(106,102,124), OutdoorAmbient = rgb(158,159,181),
			ColorShift_Top = rgb(242,212,182), ColorShift_Bottom = rgb(75,80,104),
			EnvironmentDiffuseScale = 0.42, EnvironmentSpecularScale = 0.55, ExposureCompensation = -0.06 },
		ar = { Density = 0.43, Offset = 0.08, Color = rgb(171,184,213), Decay = rgb(91,95,138), Glare = 0.22, Haze = 3.45 },
		bloom = { Intensity = 0.48, Size = 28, Threshold = 1.05 },
		cor = { Contrast = 0.037, Saturation = -0.18, Brightness = 0, TintColor = rgb(251,245,255) },
		raios = { Intensity = 0.055, Spread = 0.72 },
		foco = { FarIntensity = 0.16, NearIntensity = 0, FocusDistance = 48, InFocusRadius = 78 },
	},
	-- Oficina: laboratório noturno. A luz vem das calhas e dos refletores, não do céu.
	Shop = {
		luz = { ClockTime = 20.5, Brightness = 0, Ambient = rgb(58,62,70), OutdoorAmbient = rgb(58,62,70),
			ColorShift_Top = rgb(0,0,0), ColorShift_Bottom = rgb(0,0,0),
			EnvironmentDiffuseScale = 0.25, EnvironmentSpecularScale = 0.7, ExposureCompensation = 0.25 },
		ar = { Density = 0, Offset = 0, Color = rgb(178,208,230), Decay = rgb(65,85,102), Glare = 0, Haze = 0 },
		bloom = { Intensity = 0.35, Size = 20, Threshold = 1.6 },
		cor = { Contrast = 0.1, Saturation = -0.02, Brightness = 0, TintColor = rgb(255,252,248) },
		raios = { Intensity = 0, Spread = 0.6 },
		foco = { FarIntensity = 0.06, NearIntensity = 0, FocusDistance = 26, InFocusRadius = 42 },
	},
	-- Arena X1: arquibancadas frias, centro neutro, cantos azul e vermelho. A pintura dos
	-- robôs vem da luz principal e dos contraluzes, não do ambiente.
	Arena = {
		luz = { ClockTime = 19, Brightness = 1.1, Ambient = rgb(121,134,150), OutdoorAmbient = rgb(140,150,170),
			ColorShift_Top = rgb(208,224,255), ColorShift_Bottom = rgb(48,62,82),
			EnvironmentDiffuseScale = 0.32, EnvironmentSpecularScale = 0.52, ExposureCompensation = 0.32 },
		ar = { Density = 0.2, Offset = 0, Color = rgb(66,72,90), Decay = rgb(26,28,38), Glare = 0, Haze = 0.3 },
		bloom = { Intensity = 0.18, Size = 18, Threshold = 1.3 },
		cor = { Contrast = 0.042, Saturation = -0.065, Brightness = 0, TintColor = rgb(240,246,255) },
		raios = { Intensity = 0, Spread = 0.5 },
		foco = { FarIntensity = 0.16, NearIntensity = 0, FocusDistance = 30, InFocusRadius = 30 },
	},
	-- Regiões. nevoa é linear (barata no celular) e fecha o horizonte antes da borda do piso.
	Fabrica = {
		luz = { ClockTime = 17.3, Brightness = 1.7, Ambient = rgb(120,100,92), OutdoorAmbient = rgb(158,134,116),
			ColorShift_Top = rgb(255,190,130), ColorShift_Bottom = rgb(84,66,58),
			EnvironmentDiffuseScale = 0.4, EnvironmentSpecularScale = 0.45, ExposureCompensation = 0 },
		ar = { Density = 0, Offset = 0, Color = rgb(206,160,124), Decay = rgb(110,76,60), Glare = 0, Haze = 0 },
		bloom = { Intensity = 0.4, Size = 24, Threshold = 1.15 },
		cor = { Contrast = 0.05, Saturation = -0.08, Brightness = 0, TintColor = rgb(255,241,226) },
		raios = { Intensity = 0.04, Spread = 0.7 },
		foco = { FarIntensity = 0.08, NearIntensity = 0, FocusDistance = 48, InFocusRadius = 80 },
		nevoa = { rgb(176,130,98), 80, 330 },
	},
	Mercado = {
		luz = { ClockTime = 21, Brightness = 0.7, Ambient = rgb(156,138,190), OutdoorAmbient = rgb(164,146,204),
			ColorShift_Top = rgb(150,120,220), ColorShift_Bottom = rgb(60,40,90),
			EnvironmentDiffuseScale = 0.3, EnvironmentSpecularScale = 0.7, ExposureCompensation = 0.5 },
		ar = { Density = 0, Offset = 0, Color = rgb(90,70,130), Decay = rgb(40,30,60), Glare = 0, Haze = 0 },
		bloom = { Intensity = 0.55, Size = 26, Threshold = 1.2 },
		cor = { Contrast = 0.08, Saturation = 0.08, Brightness = 0, TintColor = rgb(246,236,255) },
		raios = { Intensity = 0, Spread = 0.5 },
		foco = { FarIntensity = 0.08, NearIntensity = 0, FocusDistance = 44, InFocusRadius = 70 },
		nevoa = { rgb(52,38,80), 70, 300 },
	},
	Militar = {
		luz = { ClockTime = 11.2, Brightness = 2.1, Ambient = rgb(122,122,104), OutdoorAmbient = rgb(166,166,142),
			ColorShift_Top = rgb(250,240,204), ColorShift_Bottom = rgb(88,86,66),
			EnvironmentDiffuseScale = 0.45, EnvironmentSpecularScale = 0.35, ExposureCompensation = -0.05 },
		ar = { Density = 0, Offset = 0, Color = rgb(198,194,160), Decay = rgb(110,108,82), Glare = 0, Haze = 0 },
		bloom = { Intensity = 0.25, Size = 20, Threshold = 1.3 },
		cor = { Contrast = 0.06, Saturation = -0.16, Brightness = 0, TintColor = rgb(252,252,236) },
		raios = { Intensity = 0.05, Spread = 0.7 },
		foco = { FarIntensity = 0.1, NearIntensity = 0, FocusDistance = 52, InFocusRadius = 84 },
		nevoa = { rgb(190,186,154), 90, 340 },
	},
	Metropole = {
		luz = { ClockTime = 19.2, Brightness = 1.2, Ambient = rgb(156,170,200), OutdoorAmbient = rgb(172,190,222),
			ColorShift_Top = rgb(180,214,255), ColorShift_Bottom = rgb(54,66,104),
			EnvironmentDiffuseScale = 0.4, EnvironmentSpecularScale = 0.9, ExposureCompensation = 0.2 },
		ar = { Density = 0, Offset = 0, Color = rgb(110,150,205), Decay = rgb(50,64,110), Glare = 0, Haze = 0 },
		bloom = { Intensity = 0.5, Size = 26, Threshold = 1.2 },
		cor = { Contrast = 0.06, Saturation = 0.05, Brightness = 0, TintColor = rgb(238,247,255) },
		raios = { Intensity = 0, Spread = 0.5 },
		foco = { FarIntensity = 0.08, NearIntensity = 0, FocusDistance = 50, InFocusRadius = 84 },
		nevoa = { rgb(74,100,150), 90, 340 },
	},
}
-- Cores da arena por liga: {tinta final, ambiente, luz de cima}. A leitura dos robôs não muda.
Ambiente.Temas = {
	Fabrica = { rgb(255,238,218), rgb(150,130,112), rgb(255,206,160) },
	Mercado = { rgb(246,232,255), rgb(136,118,164), rgb(222,190,255) },
	Militar = { rgb(246,252,230), rgb(132,140,114), rgb(230,244,196) },
	Metropole = { rgb(228,248,255), rgb(112,142,168), rgb(180,236,255) },
}
-- Sobreposição durante a luta: foco nos lutadores (câmera a ~19 studs) e plateia desfocada.
local LUTA = {
	foco = { FarIntensity = 0.14, NearIntensity = 0, FocusDistance = 19, InFocusRadius = 15 },
	cor = { Contrast = 0.067 },
}

local atual, lutando, iniciado, tema
local efeitos = {}

function Ambiente.qualidade()
	local ok, nivel = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or not nivel or nivel == Enum.SavedQualitySetting.Automatic then return 6 end
	return nivel.Value
end

local function baixa()
	return Ambiente.qualidade() <= 3
end

local function efeito(classe, nome)
	local obj = Lighting:FindFirstChildOfClass(classe)
	if not obj then
		obj = Instance.new(classe)
		obj.Name = nome
		obj.Parent = Lighting
	end
	return obj
end

local function tween(obj, props)
	if obj and next(props) then
		Tween:Create(obj, TRANSICAO, props):Play()
	end
end

local function neblina()
	if not efeitos.ar then return end
	-- A névoa linear mantém o recorte da usina nas qualidades sem dispersão.
	local yard=atual=="Yard"
	efeitos.ar.Parent=if yard then script else Lighting
	local nevoa=atual and Ambiente.Presets[atual].nevoa
	if nevoa then efeitos.ar.Parent=script end
	if yard then
		Lighting.FogColor=rgb(119,132,167)
		Lighting.FogStart=64
		Lighting.FogEnd=308
	elseif nevoa then
		Lighting.FogColor,Lighting.FogStart,Lighting.FogEnd=nevoa[1],nevoa[2],nevoa[3]
	end
end
local function ajustarQualidade()
	local fraco = baixa()
	if efeitos.foco then efeitos.foco.Enabled = not fraco end
	if efeitos.raios then efeitos.raios.Enabled = not fraco end
	local mundo = workspace:FindFirstChild("SteelWorld")
	if not mundo then return end
	for _, obj in ipairs(mundo:GetDescendants()) do
		if obj:IsA("Beam") then
			obj.Enabled = not fraco
		elseif obj:IsA("ParticleEmitter") and obj:GetAttribute("Ambiente") then
			local taxa = obj:GetAttribute("TaxaOriginal")
			if not taxa then
				taxa = obj.Rate
				obj:SetAttribute("TaxaOriginal", taxa)
			end
			obj.Rate = fraco and taxa * 0.5 or taxa
		end
	end
end

-- Animações locais. 15 Hz bastam para LEDs e não pesam no celular.
local alvos = { Yard = {}, Shop = {}, Arena = {}, Fabrica = {}, Mercado = {}, Militar = {}, Metropole = {} }
local function catalogar(mundo, unica)
	for nome, lista in pairs(alvos) do
		if unica and nome ~= unica then continue end
		table.clear(lista)
		local pasta = mundo:FindFirstChild(nome)
		if pasta then
			for _, obj in ipairs(pasta:GetDescendants()) do
				if obj:IsA("CFrameValue") and obj:GetAttribute("Rotor") then
					local pivot=obj:GetAttribute("Rotor")
					table.insert(lista,{tipo="engrenagem",obj=obj,pivot=pivot,speed=obj:GetAttribute("Giro")})
				elseif obj:IsA("BasePart") then
					local periodo, eq = obj:GetAttribute("Pisca"), obj:GetAttribute("Eq")
					if periodo then
						table.insert(lista, { tipo = "pisca", obj = obj, periodo = math.max(periodo, 0.1),
							fase = obj:GetAttribute("Fase") or 0, base = obj.Transparency })
					elseif eq then
						table.insert(lista, { tipo = "eq", obj = obj, indice = eq, altura = obj.Size.Y,
							pe = obj.CFrame * CFrame.new(0, -obj.Size.Y / 2, 0) })
					elseif obj:GetAttribute("Rotor") then
						local pivot=obj:GetAttribute("Rotor")
						table.insert(lista, {tipo="rotor", obj=obj, pivot=pivot, offset=pivot:ToObjectSpace(obj.CFrame),
							speed=obj:GetAttribute("Giro") or 1.53})
					elseif obj:GetAttribute("Carro") then
						table.insert(lista, {tipo="carro", obj=obj, cf=obj.CFrame})
					elseif obj:GetAttribute("Varredura") then
						table.insert(lista, { tipo = "varredura", obj = obj, cf = obj.CFrame, base = obj.Transparency })
					end
				end
			end
		end
	end
end

local function animar(t,fraco)
	local lista = atual and alvos[atual]
	if not lista then return end
	for _, item in ipairs(lista) do
		local obj = item.obj
		if not obj.Parent then continue end
		if item.tipo == "pisca" then
			local ciclo = (t / item.periodo + item.fase) % 1
			if item.periodo > 1.5 then
				-- Baliza: pulso curto e apagado no resto do ciclo.
				obj.Transparency = ciclo < 0.16 and item.base or 0.85
			else
				local onda = 0.5 + 0.5 * math.cos(ciclo * math.pi * 2)
				obj.Transparency = item.base + (1 - item.base) * 0.7 * (1 - onda) ^ 2
			end
		elseif item.tipo == "eq" then
			local nivel = 0.22 + 0.78 * math.abs(math.noise(t * 2.3, item.indice * 1.7, 0.5))
			local h = math.max(0.3, item.altura * math.min(1, nivel * 1.35))
			obj.Size = Vector3.new(obj.Size.X, h, obj.Size.Z)
			obj.CFrame = item.pe * CFrame.new(0, h / 2, 0)
		elseif item.tipo=="engrenagem" then
			local mesh=obj:FindFirstChildOfClass("MeshPart")
			if mesh then
				if not item.offset then item.offset=item.pivot:ToObjectSpace(mesh.CFrame) end
				mesh.CFrame=item.pivot*CFrame.Angles(0,0,t*item.speed)*item.offset
			end
		elseif item.tipo=="rotor" then
			if not fraco or (atual=="Yard" and (workspace.CurrentCamera.CFrame.Position-item.pivot.Position).Magnitude<54) then
				obj.CFrame=item.pivot*CFrame.Angles(0,0,t*item.speed)*item.offset
			end
		elseif item.tipo=="carro" then
			obj.CFrame=item.cf+Vector3.new(.53*math.sin(t*1.82),0,0)
		elseif item.tipo == "varredura" then
			local onda = 0.5 + 0.5 * math.sin(t * 1.25)
			obj.CFrame = item.cf + Vector3.new(0, -0.9 + onda * 7.4, 0)
			obj.Transparency = math.min(1,item.base + 0.2 * (1 - math.sin(onda * math.pi)))
		end
	end
end

local publico
local function iniciar()
	if iniciado then return end
	iniciado = true
	efeitos.ar = efeito("Atmosphere", "Atmosfera")
	efeitos.bloom = efeito("BloomEffect", "Brilho")
	efeitos.cor = efeito("ColorCorrectionEffect", "Cor")
	efeitos.raios = efeito("SunRaysEffect", "Raios")
	efeitos.foco = efeito("DepthOfFieldEffect", "FocoAmbiente")
	pcall(function()
		local ajustes = UserSettings():GetService("UserGameSettings")
		ajustes:GetPropertyChangedSignal("SavedQualityLevel"):Connect(ajustarQualidade)
	end)
	task.spawn(function()
		local mundo = workspace:WaitForChild("SteelWorld", 20)
		if not mundo then return end
		local modulo=script.Parent:FindFirstChild("Torcida")
		if modulo then
			local ok,res=pcall(require,modulo)
			if ok then publico=res else warn(res) end
		end
		catalogar(mundo)
		ajustarQualidade()
		while mundo.Parent do
			local fraco = baixa()
			if publico and atual=="Arena" then
				local ok,err=pcall(publico.tick,os.clock(),fraco)
				if not ok then publico=nil warn(err) end
			end
			animar(os.clock(),fraco)
			task.wait(fraco and 1/8 or 1/15)
		end
	end)
end

-- As regiões chegam do servidor depois da partida. Lê a pasta na primeira visita, já replicada.
local vistas = {}
local function visitar(zona)
	if vistas[zona] or not Ambiente.Presets[zona].nevoa then return end
	vistas[zona] = true
	task.spawn(function()
		local mundo = workspace:WaitForChild("SteelWorld", 20)
		local pasta = mundo and mundo:WaitForChild(zona, 20)
		if not pasta then vistas[zona] = nil return end
		pasta:WaitForChild("Depositos", 20)
		task.wait(1)
		catalogar(mundo, zona)
		ajustarQualidade()
	end)
end

-- Preset da arena com a tinta da liga, se houver.
local function arena()
	local base, cores = Ambiente.Presets.Arena, Ambiente.Temas[tema]
	if not cores then return base end
	local preset = table.clone(base)
	preset.luz, preset.cor = table.clone(base.luz), table.clone(base.cor)
	preset.cor.TintColor, preset.luz.Ambient, preset.luz.ColorShift_Top = cores[1], cores[2], cores[3]
	return preset
end

local function aplicar(preset, foco)
	neblina()
	tween(Lighting, preset.luz)
	tween(efeitos.ar, preset.ar)
	tween(efeitos.bloom, preset.bloom)
	tween(efeitos.cor, preset.cor)
	tween(efeitos.raios, preset.raios)
	tween(efeitos.foco, foco or preset.foco)
end

function Ambiente.apply(zona)
	local preset = Ambiente.Presets[zona]
	if not preset then return end
	iniciar()
	atual = zona
	visitar(zona)
	if zona == "Arena" then preset = arena() end
	aplicar(preset, lutando and zona == "Arena" and LUTA.foco or nil)
	if lutando and zona == "Arena" then tween(efeitos.cor, LUTA.cor) end
end

function Ambiente.theme(regiao)
	tema = Ambiente.Temas[regiao] and regiao or nil
	if iniciado and atual == "Arena" then
		aplicar(arena(), lutando and LUTA.foco or nil)
		if lutando then tween(efeitos.cor, LUTA.cor) end
	end
end

function Ambiente.luta(ativa)
	lutando = ativa and true or false
	iniciar()
	local preset = (atual or "Arena") == "Arena" and arena() or Ambiente.Presets[atual]
	if lutando then
		-- A luta sempre acontece no ringue da Arena, mesmo que a zona ainda não tenha sido aplicada.
		atual = "Arena"
		aplicar(arena(), LUTA.foco)
		tween(efeitos.cor, LUTA.cor)
	else
		aplicar(preset)
	end
end

return Ambiente
