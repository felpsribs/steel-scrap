--!nonstrict
-- Steel Scrap | Pa. Parte visual local da escavação: os braços do avatar
-- acompanham a pá, a pá gira na mão e o monte solta faíscas e poeira a cada golpe.
-- O servidor (Shovel.luau) continua dono da ferramenta, do tempo e da recompensa.
--
-- API
--   Pa.init()            Avisa o servidor uma vez ("ShovelAnim") e passa a animar no cliente
--                        a pá de TODOS os jogadores pelos atributos da Tool:
--                          DigStart (GetServerTimeNow no início), DigTime (duração),
--                          ServerAnim (true = o servidor ainda gira o Grip; aí só os braços animam).
--   Pa.start(duracao)    Anima o personagem local agora. Chame ao receber o comando "Dig".
--                        Se a Tool já tiver DigStart/DigTime, alinha-se a eles; sem os
--                        atributos, começa no ato com a duração recebida.
--   Pa.stop()            Interrompe o personagem local e devolve ombros e Grip à pose original.
-- Golpes em 1/3 e 5/6 da duração, efeitos locais sincronizados pela ferramenta.
-- Funciona com avatares R15 e R6. Sem Motor6D reconhecido, só a pá e os efeitos aparecem.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Pa = {}
local player = Players.LocalPlayer
local V = Vector3.new
local GOLPES = { 1/3, 5/6 }
-- Mesmas poses do Grip em Shovel.luau (S.Poses): uma a cada 1/6 da duração.
local POSES_GRIP = { 1.05, -.81, .18, 1.05, -.81, 0 }

local ativos = {} -- [personagem] = estado da escavação
local conexao, efeitos

-- Ângulo do braço (rad, positivo = à frente e para cima) num golpe: u = 0 repouso, u = 1 impacto.
local ERGUIDO, IMPACTO = 2.3, 0.35
local function ciclo(u)
	if u < 0.62 then
		return ERGUIDO * math.sin(u / 0.62 * math.pi * 0.5) -- sobe acima da cabeça
	end
	local k = (u - 0.62) / 0.38
	return ERGUIDO - (ERGUIDO - IMPACTO) * k * k -- desce acelerando até o monte
end

-- Pose pela fração da ação: golpes terminam exatamente em 1/3 e 5/6, com recuperação depois.
local function pose(f)
	if f < 1/3 then return ciclo(f * 3) end
	if f < 0.5 then return IMPACTO * (1 - (f - 1/3) * 6) end
	if f < 5/6 then return ciclo((f - 0.5) * 3) end
	return IMPACTO * (1 - (f - 5/6) * 6)
end

-- Grip como o Tween do servidor: Sine/Out de uma pose para a seguinte a cada 1/6.
local function gripAngle(f)
	local seg = math.clamp(math.floor(f * 6) + 1, 1, 6)
	local k = math.clamp(f * 6 - (seg - 1), 0, 1)
	local de = seg == 1 and 0 or POSES_GRIP[seg - 1]
	return de + (POSES_GRIP[seg] - de) * math.sin(k * math.pi * 0.5)
end

local function juntas(char)
	local lista = {}
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return lista end
	local function add(nome, eixo, sinal, peso)
		local m = char:FindFirstChild(nome, true)
		if m and m:IsA("Motor6D") then
			table.insert(lista, { motor = m, c0 = m.C0, eixo = eixo, sinal = sinal, peso = peso })
		end
	end
	if hum.RigType == Enum.HumanoidRigType.R15 then
		-- R15: o C0 do ombro não tem rotação; +X ergue o braço para a frente.
		add("RightShoulder", "x", 1, 1)
		add("LeftShoulder", "x", 1, 0.75)
		add("Waist", "x", 1, 0.08) -- o tronco recua levemente ao erguer a pá
	else
		-- R6: o eixo local Z do C0 aponta para +X do tronco no ombro direito e −X no esquerdo.
		add("Right Shoulder", "z", 1, 1)
		add("Left Shoulder", "z", -1, 0.75)
	end
	return lista
end

local function aplicar(lista, angulo)
	for _, j in ipairs(lista) do
		if j.motor.Parent then
			local a = angulo * j.sinal * j.peso
			j.motor.C0 = j.c0 * (j.eixo == "x" and CFrame.Angles(a, 0, 0) or CFrame.Angles(0, 0, a))
		end
	end
end

-- Emissores locais reaproveitados. Ficam num Attachment do Terrain, movido até o monte.
local function preparar()
	if efeitos and efeitos.ponto.Parent then return efeitos end
	local ponto = Instance.new("Attachment")
	ponto.Name = "EfeitosPa"
	ponto.Parent = workspace.Terrain
	local function emissor(props)
		local e = Instance.new("ParticleEmitter")
		e.Rate = 0
		for k, v in pairs(props) do e[k] = v end
		e.Parent = ponto
		return e
	end
	efeitos = {
		ponto = ponto,
		faisca = emissor({ Texture = "rbxasset://textures/particles/fire_sparks_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255,236,190), Color3.fromRGB(255,128,40)),
			LightEmission = 1, Size = NumberSequence.new(0.32, 0), Lifetime = NumberRange.new(0.25, 0.5),
			Speed = NumberRange.new(9, 18), SpreadAngle = Vector2.new(60, 60), Acceleration = V(0, -45, 0),
			Drag = 2, EmissionDirection = Enum.NormalId.Top }),
		poeira = emissor({ Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(150,108,78)), LightInfluence = 1,
			Size = NumberSequence.new(0.8, 3.2), Lifetime = NumberRange.new(0.7, 1.2),
			Speed = NumberRange.new(1.5, 4), SpreadAngle = Vector2.new(80, 80), Acceleration = V(0, -1.2, 0),
			Drag = 3, Transparency = NumberSequence.new(0.45, 1), RotSpeed = NumberRange.new(-60, 60),
			Rotation = NumberRange.new(0, 360), EmissionDirection = Enum.NormalId.Top }),
		metal = emissor({ Texture="rbxasset://textures/particles/SquareParticle.png",
			Color=ColorSequence.new(Color3.fromRGB(188,204,213),Color3.fromRGB(102,89,78)),
			Size=NumberSequence.new(.24,.06),Speed=NumberRange.new(9,16),Lifetime=NumberRange.new(.35,.63),
			SpreadAngle=Vector2.new(58,58),Acceleration=V(0,-53,0),RotSpeed=NumberRange.new(-440,440) }),
		cacos = emissor({ Texture = "rbxasset://textures/particles/SquareParticle.png",
			Color = ColorSequence.new(Color3.fromRGB(92,70,58)), LightInfluence = 1,
			Size = NumberSequence.new(0.16, 0.08), Lifetime = NumberRange.new(0.45, 0.7),
			Speed = NumberRange.new(7, 12), SpreadAngle = Vector2.new(45, 45), Acceleration = V(0, -50, 0),
			RotSpeed = NumberRange.new(-300, 300), EmissionDirection = Enum.NormalId.Top }),
	}
	return efeitos
end

-- Monte mais próximo do personagem. Cada área de coleta repete os nomes Node1, Node2...
local function monte(char)
	local raiz = char:FindFirstChild("HumanoidRootPart")
	local mundo = workspace:FindFirstChild("SteelWorld")
	if not raiz or not mundo then return nil end
	local tool=char:FindFirstChildOfClass("Tool")
	local name=tool and tool:GetAttribute("Deposit")
	local melhor, dist, exato = nil, 16, nil
	for _, area in ipairs(mundo:GetChildren()) do
		local pasta = area:FindFirstChild("Depositos")
		for _, pilha in ipairs(pasta and pasta:GetChildren() or {}) do
			local obj = pilha:IsA("Model") and pilha.PrimaryPart
			if obj then
				local d = (obj.Position - raiz.Position).Magnitude
				if d < dist then melhor, dist = obj, d end
				if obj.Name == name and d < 52 then exato = obj end
			end
		end
	end
	return exato or melhor
end

local function batida(pos,forte)
	local anchor=Instance.new("Attachment")
	anchor.Parent=workspace.Terrain
	anchor.WorldPosition=pos
	for i,file in {"action_jump_land.mp3","action_get_up.mp3"} do
		local som=Instance.new("Sound")
		som.SoundId="rbxasset://sounds/"..file
		som.PlaybackSpeed=i==1 and (forte and .81 or 1.12) or .66
		som.Volume,som.RollOffMaxDistance=i==1 and .65 or .23,39
		som.Parent=anchor
		som:Play()
	end
	game:GetService("Debris"):AddItem(anchor,2)
end
local function golpe(char, forte)
	local alvo = monte(char)
	if not alvo then return end
	local raiz=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not raiz or (raiz.Position-alvo.Position).Magnitude>52 then return end
	batida(alvo.Position,forte)
	if char==player.Character then
		local t=os.clock()
		Run:BindToRenderStep("SteelImpact",Enum.RenderPriority.Camera.Value+1,function()
			local u=(os.clock()-t)/.16
			if u>=1 then Run:UnbindFromRenderStep("SteelImpact") return end
			local cam=workspace.CurrentCamera
			cam.CFrame*=CFrame.new(0,math.sin(u*13)*(1-u)*(forte and .14 or .075),0)
		end)
	end
	local fx = preparar()
	fx.ponto.WorldPosition = alvo.Position + V(0, 1.1, 0)
	fx.metal:Emit(forte and 6 or 3)
	fx.faisca:Emit(forte and 16 or 9)
	fx.poeira:Emit(forte and 6 or 3)
	fx.cacos:Emit(forte and 8 or 4)
end

local function parar(char)
	local a = ativos[char]
	if not a then return end
	ativos[char] = nil
	for _, j in ipairs(a.juntas) do
		if j.motor.Parent then j.motor.C0 = j.c0 end
	end
	if a.grip and a.ferramenta.Parent then a.ferramenta.Grip = a.grip end
end

local function passo()
	local agora = os.clock()
	for char, a in pairs(ativos) do
		local f = (agora - a.inicio) / a.duracao
		if f >= 1 or not char.Parent then
			parar(char)
			continue
		end
		f = math.max(f, 0)
		aplicar(a.juntas, pose(f))
		if a.grip and a.ferramenta.Parent == char then
			a.ferramenta.Grip = a.grip * CFrame.Angles(gripAngle(f), 0, 0)
		end
		for i, marca in ipairs(GOLPES) do
			if f >= marca and not a.golpes[i] then
				a.golpes[i] = true
				golpe(char, i == 2)
			end
		end
	end
	if not next(ativos) and conexao then
		conexao:Disconnect()
		conexao = nil
	end
end

-- Inicia ou realinha a escavação de um personagem. inicio em os.clock().
local function tocar(char, ferramenta, duracao, inicio)
	local atual = ativos[char]
	-- O comando "Dig" e o atributo podem chegar juntos: não reinicia a mesma escavação.
	if atual and math.abs(atual.inicio - inicio) < 0.25 then return end
	parar(char)
	local a = { inicio = inicio, duracao = math.max(duracao, 0.2), juntas = juntas(char), golpes = {},
		ferramenta = ferramenta }
	-- O Grip só é animado aqui quando o servidor deixou de animá-lo (ServerAnim = false).
	if ferramenta and ferramenta:GetAttribute("ServerAnim") == false then a.grip = ferramenta.Grip end
	ativos[char] = a
	if not conexao then conexao = Run.RenderStepped:Connect(passo) end
end

-- Lê DigStart/DigTime da ferramenta equipada e converte para os.clock().
local function sincronizar(ferramenta, duracao)
	local inicio = os.clock()
	if ferramenta then
		local comeco, tempo = ferramenta:GetAttribute("DigStart"), ferramenta:GetAttribute("DigTime")
		
		if type(comeco) == "number" then
			local atraso = workspace:GetServerTimeNow() - comeco
			if type(tempo)=="number" and tempo>0 and atraso>=0 and atraso<tempo then
				duracao=tempo
				inicio-=atraso
			end
		end
	end
	return inicio, duracao
end

function Pa.start(duracao)
	local char = player.Character
	if not char then return end
	local ferramenta = char:FindFirstChildOfClass("Tool")
	local inicio, tempo = sincronizar(ferramenta, tonumber(duracao) or 1.5)
	tocar(char, ferramenta, tempo, inicio)
end

function Pa.stop()
	if player.Character then parar(player.Character) end
end

local iniciado
function Pa.init()
	if iniciado then return end
	iniciado = true
	-- Avisa o servidor que este cliente anima a pá localmente.
	local steel = game:GetService("ReplicatedStorage"):FindFirstChild("Steel")
	local canal = steel and steel:FindFirstChild("Channel")
	-- O servidor ignora comandos antes de carregar o perfil: repete algumas vezes (é idempotente).
	if canal then
		task.spawn(function()
			for _ = 1, 4 do
				canal:FireServer("ShovelAnim")
				task.wait(2.5)
			end
		end)
	end
	-- Cada ferramenta é observada uma vez, mesmo que seja equipada várias vezes.
	local vistas = setmetatable({}, { __mode = "k" })
	local function ferramenta(char, obj)
		if not obj:IsA("Tool") or vistas[obj] then return end
		vistas[obj] = true
		obj:GetAttributeChangedSignal("DigStart"):Connect(function()
			if not obj:GetAttribute("DigStart") then
				if ativos[char] and ativos[char].ferramenta==obj then parar(char) end
			elseif obj.Parent==char then
				local inicio, tempo = sincronizar(obj, 1.5)
				tocar(char, obj, tempo, inicio)
			end
		end)
	end
	local function observar(char)
		char.ChildAdded:Connect(function(obj) ferramenta(char, obj) end)
		for _, obj in ipairs(char:GetChildren()) do ferramenta(char, obj) end
	end
	local function jogador(outro)
		if outro.Character then observar(outro.Character) end
		outro.CharacterAdded:Connect(observar)
	end
	for _, outro in ipairs(Players:GetPlayers()) do jogador(outro) end
	Players.PlayerAdded:Connect(jogador)
end

return Pa
