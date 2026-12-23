-- Arena particular para cada dupla. O servidor recebe ações e direções,
-- e os dois clientes desenham as poses a partir do mesmo relógio de partida.
-- v4: sensação de impacto (hit-stop, tremor com rotação, FOV, câmera lenta no KO),
-- efeitos no ponto real de contato e o jogador local sempre à esquerda.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Prompts = game:GetService("ProximityPromptService")
local Debris = game:GetService("Debris")
local Tween = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Controls=require(script.Parent:WaitForChild("Controls"))
local Ring=require(game:GetService("ReplicatedStorage"):WaitForChild("Steel"):WaitForChild("Ring"))
local Robot = require(game:GetService("ReplicatedStorage"):WaitForChild("Steel"):WaitForChild("Robot"))
local W = require(script.Parent:WaitForChild("Widgets"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Steel"):WaitForChild("Config"))
local Entrada = require(script.Parent:WaitForChild("Entrada"))
local Battle = {}
local visual=W.fx
local PlayerCamera = require(script.Parent:WaitForChild("PlayerCamera"))
-- A apresentação é opcional e nunca bloqueia o motor de combate.
local torcida
local function apresentar(packet)
	if torcida == false then return end
	if not torcida then
		local module=script.Parent:FindFirstChild("Torcida")
		if not module then return end
		local ok,res=pcall(require,module)
		if not ok then torcida=false warn(res) return end
		torcida=res
	end
	local ok,err=pcall(torcida.receive,packet)
	if not ok then warn(err) torcida=false end
end
local player = Players.LocalPlayer
local gui, remote, setActive, controls, session
local C = Color3.fromHex
local U, V = UDim2.new, Vector3.new
local ink, steel, line = W.ink, W.steel, W.edge
local paper, dim, amber, aqua, red = W.paper, W.dim, W.hot, W.ice, W.red
local black, bold, code = Enum.Font.GothamBlack, Enum.Font.GothamBold, Enum.Font.Code
local center = V(1200, 3, 0)
local moves = {
	{ "Left", "ESQUERDO", "M1", Config.Moves.Left.cost, 3, "LT" },
	{ "Right", "DIREITO", "M2", Config.Moves.Right.cost, 4, "RT" },
	{ "Dodge", "ESQUIVA", "ESPAÇO", Config.Moves.Dodge.cost, 5, "A" },
	{ "Block", "DEFENDER", "F", Config.Moves.Block.cost, 16, "LB" },
	{ "Special", "ESPECIAL", "X", Config.Moves.Special.cost, 15, "Y" },
}
-- Peso de cada golpe: congelamento (s), trauma da câmera e amortecimento por segundo.
local FEEL = {
	Left = { stop = 0.05, trauma = 0.30, damp = 2.6, sparks = 14 },
	Right = { stop = 0.065, trauma = 0.45, damp = 2.0, sparks = 22, oil = 4 },
	Special = { stop = 0.08, trauma = 0.75, damp = 1.3, sparks = 34, oil = 10, smoke = 3 },
	Block = { stop = 0.035, trauma = 0.16, damp = 3.0, sparks = 12 },
}
local TEX = "rbxasset://textures/particles/"

local function now()
	return workspace:GetServerTimeNow()
end

local function make(cls, parent, props)
	local obj = Instance.new(cls)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = parent
	return obj
end

local function animate(obj, duration, props, style)
	local t = Tween:Create(obj, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
end

local function panel(parent, pos, size, color, radius)
	local obj = make("Frame", parent, { Position = pos, Size = size, BorderSizePixel = 0,
		BackgroundColor3 = color or ink, BackgroundTransparency = color and 0 or 1 })
	if radius then make("UICorner", obj, { CornerRadius = UDim.new(0, radius) }) end
	return obj
end

local function outline(obj, color, opacity)
	return make("UIStroke", obj, { Color = color, Transparency = opacity or 0,
		Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function label(parent, value, pos, size, font, limit, color, align)
	local obj = make("TextLabel", parent, { Text = value, Position = pos, Size = size,
		TextColor3 = color or paper, BackgroundTransparency = 1,
		TextScaled = true, TextXAlignment = align or Enum.TextXAlignment.Center })
	W.setFont(obj, font == black and W.black or (font == code and W.code or W.bold))
	make("UITextSizeConstraint", obj, { MaxTextSize = limit, MinTextSize = 10 })
	return obj
end

local function button(parent, value, pos, size, color, callback)
	local obj = make("TextButton", parent, { Text = "", Position = pos, Size = size,
		BackgroundColor3 = color, BorderSizePixel = 0, AutoButtonColor = true })
	make("UICorner", obj, { CornerRadius = UDim.new(0, 9) })
	if value then
		make("UISizeConstraint", obj, {MinSize=Vector2.new(0,44)})
		visual.key(obj,color,color==amber and C("FFE891") or line,48)
		W.line(obj,color==amber and C("FFE891") or line)
		label(obj, value, U(0, 5, 0, 5), U(1, -10, 1, -10), bold, 17, color == amber and ink or paper)
	end
	obj.Activated:Connect(callback)
	return obj
end

local function sound(s, asset, volume, pitch)
	local audio = make("Sound", s.layer, { SoundId = "rbxasset://sounds/" .. asset,
		Volume = volume, PlaybackSpeed = pitch })
	audio:Play()
	Debris:AddItem(audio, 3)
end

-- Clima de luta do módulo Ambiente (foco no ringue). Opcional: sem o módulo, nada muda.
local function ambiance(active)
	local mod = script.Parent:FindFirstChild("Ambiente")
	if not mod then return end
	local ok, A = pcall(require, mod)
	if ok and type(A) == "table" and A.luta then pcall(A.luta, active) end
end

-- Avatares somem localmente durante a luta para não cobrir o ringue.
local function hideAvatars(s)
	s.avatars = s.avatars or {}
	for _, other in ipairs(Players:GetPlayers()) do
		local char = other.Character
		if char then
			for _, obj in ipairs(char:GetDescendants()) do
				if (obj:IsA("BasePart") or obj:IsA("Decal")) and s.avatars[obj] == nil then
					s.avatars[obj] = obj.LocalTransparencyModifier
				end
			end
		end
	end
	for obj in pairs(s.avatars) do
		if obj.Parent then obj.LocalTransparencyModifier = 1 end
	end
end

-- Desfaz o que pertence à sessão visual. Não mexe no HUD, no chat nem nos controles.
local function teardown(s)
	if s.unbind then s.unbind() end
	if s.render then s.render:Disconnect() end
	if s.bots then s.bots:Destroy() end
	if s.display and s.display.Parent then
		s.display.Text, s.display.TextColor3 = s.originalText, s.originalColor
	end
	if s.avatars then
		for obj, old in pairs(s.avatars) do
			if obj.Parent then obj.LocalTransparencyModifier = old end
		end
	end
	if s.camera then
		apresentar({kind="Exit"})
		for part, old in pairs(s.ropes) do
			if part.Parent then part.LocalTransparencyModifier = old end
		end
		PlayerCamera.finish(s.camera)
	end
	s.layer:Destroy()
end

local function close()
	local s = session
	if not s then return end
	session = nil
	teardown(s)
	if s.bots then ambiance(false) end
	if controls then controls:Enable() end
	Prompts.Enabled = s.prompts
	setActive(false,s.chapter)
end

local function leave()
	if session and not session.transfer then
		remote:FireServer("Fight",session.hud and "Cancel" or "CancelSearch")
	end
end

local function press(s, id)
	local key = s and s.keyById and s.keyById[id]
	if key then key.flash = os.clock() end
end

local function move(id)
	local s = session
	if s and not s.done and s.state and s.state.phase == "Fight" and not s.confirm then
		press(s, (id:gsub("Skill$","")))
		local mine = s.side == 1 and s.state.a or s.state.b
		-- Um toque pouco antes da recuperação prepara o próximo golpe.
		-- O servidor ainda decide se o golpe é válido e cobra seu custo.
		local remaining = mine.finish - now()
		if remaining <= 0 then
			s.prepared = nil
			s.shortage = nil
			if mine.energy<Config.move(s.info[s.side].spec,id).cost then s.shortage=now()+.65 end
			-- A energia na tela pode estar até um pacote atrasada.
			remote:FireServer("Fight", "Move", id)
		elseif remaining <= 0.18 then
			s.prepared = id
		end
	end
end

local function modal(s, tag, title, color)
	local bg = panel(s.layer, U(), U(1, 0, 1, 0), ink)
	bg.Active = true
	bg.BackgroundTransparency = 0.39
	bg.ZIndex = 10
	local card = panel(bg, U(0.5, 0, 0.52, 25), U(0.9, 0, 1, -76), ink, 9)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	make("UISizeConstraint", card, { MaxSize = Vector2.new(425, 270), MinSize = Vector2.new(0, 218) })
	animate(card, 0.20, { Position = U(0.5, 0, 0.5, 24) })
	W.plate(card,color)
	local printLayer=W.screenPrint(card,0,3,0,0,W.blue,.26)
	printLayer.Size=U(1,0,.45,0)
	W.icon(card,tag:find("RESULTADO") and "Belt" or "Duel",11,8,52)
	visual.dock(card,color)
	label(card, tag, U(0.16, 0, 0.08, 0), U(0.68, 0, 0.09, 0), code, 16, color)
	label(card, title, U(0.05, 0, 0.205, 0), U(0.90, 0, 0.18, 0), black, 36)
	return bg, card
end

local function askExit(s)
	if s.confirm or s.done then return end
	s.resetInput()
	local bg, card = modal(s, "DUELO", "ABANDONAR?", red)
	s.confirm = bg
	label(card, s.pvp and "Abandonar conta como derrota e tira pontos do seu rank." or "A luta continua. Se sair agora, você perde o prêmio.", U(0.08, 0, 0.40, 0),
		U(0.84, 0, 0.19, 0), bold, 15, dim).TextWrapped = true
	button(card, Input.GamepadEnabled and "SAIR [A]" or "SAIR", U(0.07, 0, 0.71, 0), U(0.37, 0, 0.17, 0), steel, leave)
	button(card, Input.GamepadEnabled and "VOLTAR [B]" or "VOLTAR À LUTA", U(0.47, 0, 0.71, 0), U(0.46, 0, 0.17, 0), amber, function()
		bg:Destroy()
		s.confirm = nil
	end)
end

local function exitKey()
	local s = session
	if not s then return end
	if s.done then close()
	elseif s.confirm then s.confirm:Destroy() s.confirm = nil
	elseif s.hud then askExit(s)
	else leave() end
end

local function open()
	local prev = session
	local s = { prompts = Prompts.Enabled }
	if prev then
		s.prompts=prev.prompts
		-- Fila → luta reaproveita a sessão: o HUD e o chat não piscam entre as duas.
		session = nil
		teardown(prev)
	end
	s.layer = panel(gui, U(), U(1, 0, 1, 0))
	s.layer.Name = "Ringue"
	session = s
	if not prev then
		setActive(true)
		Prompts.Enabled = false
		if controls then controls:Disable() end
	end
	Controls.attach(s,remote,move,exitKey,leave)
	return s
end

-- Barras espelhadas. O rastro claro conserva por um instante o dano recebido.
local function meter(parent,y,h,right,color,life)
	local anchor=right and 1 or 0
	local back=panel(parent,U(0,10,0,y),U(1,-20,0,h),W.deep,2)
	outline(back,life and color or line,.25)
	local function strip(tint)
		local obj=panel(back,U(anchor,0,0,0),U(1,0,1,0),tint,2)
		obj.AnchorPoint=Vector2.new(anchor,0)
		return obj
	end
	local delayed=life and strip(C("FFF0CD")) or nil
	local fill=strip(color)
	W.shade(fill,C("FFFFFF"),life and C("FFCCA2") or C("83CAFF"),90)
	panel(fill,U(0,0,0,1),U(1,0,0,2),paper).BackgroundTransparency=.51
	if life then
		for i=1,9 do
			local tick=panel(back,U(i/10,0,0,0),U(0,i%2==0 and 2 or 1,1,0),ink)
			tick.Rotation=right and 20 or -20
			tick.BackgroundTransparency=.57
		end
	end
	return fill,delayed
end

local function scoreboard(s,side)
	local right,mine=s.lado[side]==1,side==s.side
	local align=right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	local tint=mine and aqua or C("FF6377")
	local hud=panel(s.top,U(right and .5 or 0,right and 42 or 0,0,0),U(.5,-42,0,69),ink,10)
	W.plate(hud,tint)
	visual.sprite(hud,"beam",U(right and .8 or .2,0,0,2),U(.4,0,0,24),tint,.21)
	panel(hud,U(right and 1 or 0,right and -4 or 0,0,4),U(0,4,1,-8),tint,2)
	local prefix=mine and "VOCÊ   ·   " or (s.pvp and "RIVAL   ·   " or "BOT   ·   ")
	local name=label(hud,prefix..s.info[side].name,U(0,right and 42 or 10,0,4),U(1,-52,0,19),black,19,paper,align)
	W.setFont(name,W.black)
	local dots={}
	for i=1,2 do
		local offset=10+(i-1)*14
		local dot=panel(hud,U(right and 0 or 1,right and offset or -offset-8,0,8),U(0,8,0,8),line,1)
		dot.Rotation=45
		dots[i]=dot
	end
	local life,delayed=meter(hud,24,15,right,tint,true)
	local energy=meter(hud,43,6,right,amber,false)
	local threshold=moves[5][4]/s.info[side].stats.energy
	panel(energy.Parent,U(right and 1-threshold or threshold,-1,0,-1),U(0,2,1,2),paper)
	local stats=label(hud,"",U(0,9,0,50),U(1,-18,0,15),code,15,paper,align)
	return {right=right,life=life,delayed=delayed,energy=energy,stats=stats,dots=dots,tint=tint}
end

-- Faixas de cinema e vinheta vermelha ficam abaixo do HUD. Estendem-se além
-- da área segura para cobrir também o recorte da tela.
local function drawCinema(s)
	s.bars = {}
	for i, y in ipairs({0, 1}) do
		local bar = panel(s.layer, U(0, -120, y, 0), U(1, 240, 0, 0), C("000000"))
		bar.AnchorPoint = Vector2.new(0, y)
		bar.Visible = false
		s.bars[i] = bar
	end
	s.vignette = {}
	for _, edge in ipairs({
		{ U(0,-80,0,-80), U(1,160,0.3,80), 90 }, { U(0,-80,0.7,0), U(1,160,0.3,80), -90 },
		{ U(0,-80,0,-80), U(0.24,80,1,160), 0 }, { U(0.76,0,0,-80), U(0.24,80,1,160), 180 },
	}) do
		local frame = panel(s.layer, edge[1], edge[2], red)
		frame.BackgroundTransparency = 1
		make("UIGradient", frame, { Rotation = edge[3],
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }) })
		table.insert(s.vignette, frame)
	end
	s.box, s.red = 0, 0
end

local function drawIntro(s)
	s.hud.Visible = false
	s.blue,s.gold = aqua,amber
	for _,bar in ipairs(s.bars) do
		bar.Visible = true
		bar.Size = U(1,240,.073,0)
	end
	s.box = .073
	local plate = panel(s.layer,U(.045,0,.88,0),U(.30,0,.23,0),ink,5)
	W.plate(plate,aqua)
	W.screenPrint(plate,5,6,119,54,W.blue,.27)
	s.plate = plate
	plate.AnchorPoint = Vector2.new(0,1)
	make("UISizeConstraint",plate,{MaxSize=Vector2.new(320,112),MinSize=Vector2.new(126,64)})
	s.edge = panel(plate,U(),U(0,4,1,0),aqua)
	s.corner = label(plate,"",U(.06,0,.04,0),U(.88,0,.22,0),code,16,aqua,Enum.TextXAlignment.Left)
	s.nameplate = label(plate,"",U(.06,0,.26,0),U(.90,0,.4,0),black,32,paper,Enum.TextXAlignment.Left)
	s.caption = panel(plate,U(.06,0,.71,0),U(.88,0,.23,0),aqua,3)
	s.gesture = label(s.caption,"",U(.02,0,0,0),U(.96,0,1,0),bold,16,ink)
end

local function drawHUD(s)
	s.hud = panel(s.layer, U(), U(1, 0, 1, 0))
	s.top = panel(s.hud, U(0.5, 0, 0, 54), U(1, -26, 0, 74))
	s.top.AnchorPoint = Vector2.new(0.5, 0)
	s.boards = { scoreboard(s, 1), scoreboard(s, 2) }
	local clock = panel(s.top, U(0.5, -35, 0, 0), U(0, 70, 0, 101), ink, 6)
	W.plate(clock,amber)
	visual.spin(visual.sprite(clock,"cog",U(.5,0,0,30),U(0,61,0,61),amber,.79,0),-18)
	s.round = label(clock, "1 / 3", U(0, 5, 0, 5), U(1, -10, 0, 15), code, 15, amber)
	s.time = label(clock, "45", U(0, 4, 0, 19), U(1, -8, 0, 33), black, 32)
	button(clock, "SAIR", U(0, 3, 0, 53), U(1, -6, 0, 44), steel, function() askExit(s) end)
	s.banner = panel(s.hud, U(0.5, 0, 0.49, 0), U(0.82, 0, 0, 87), ink, 6)
	s.banner.AnchorPoint = Vector2.new(0.5, 0.5)
	s.banner.BackgroundTransparency = 0.05
	W.plate(s.banner,amber)
	W.screenPrint(s.banner,6,4,260,79,W.blue,.28)
	make("UISizeConstraint", s.banner, { MaxSize = Vector2.new(352, 87) })
	s.title = label(s.banner, "", U(0, 8, 0, 8), U(1, -16, 0, 44), black, 40)
	W.setFont(s.title,W.title)
	s.subtitle = label(s.banner, "", U(0, 8, 0, 56), U(1, -16, 0, 20), bold, 16, amber)
	local pad = panel(s.hud, U(0.5, 0, 1, -19), U(1, -24, 0, 63))
	pad.AnchorPoint = Vector2.new(0.5, 1)
	local feedback = label(pad, "", U(.5,0,0,-27), U(0,195,0,20), bold, 14, red)
	feedback.AnchorPoint = Vector2.new(.5,0)
	feedback.TextStrokeTransparency = .2
	s.feedback = feedback
	s.pad, s.keys, s.keyById = pad, {}, {}
	for i, item in ipairs(moves) do
		local special = item[1] == "Special"
		local btn = button(pad, nil, U((i-1)*0.2, 3, 0, 0), U(0.2, -6, 1, 0), ink, function() end)
		btn.Selectable=false
		btn:SetAttribute("KitRole","action")
		-- A cor é desenhada a cada quadro; o retorno do toque vem da escala e do brilho.
		btn.AutoButtonColor = false
		local scale = make("UIScale", btn, { Scale = 1 })
		local edge = outline(btn, line)
		edge.Thickness=2
		local shell=visual.key(btn,ink,special and amber or aqua,63)
		if shell then edge.Transparency=1 end
		if special then visual.live(btn,amber) end
		local title = label(btn, item[2], U(0, 3, 0, 9), U(1, -6, 0, 21), black, 17, special and amber or paper)
		local icon = W.icon(btn,item[5],3,2,43,special and amber or aqua)
		local binding = Input.GamepadEnabled and not Input.KeyboardEnabled and item[6] or item[3]
		local hintKey=Input.TouchEnabled and "" or "["..binding.."] "
		local rule=Config.move(s.info[s.side].spec,item[1])
		local cost=hintKey..rule.cost.." EN"
		if i<=2 then
			if not Input.TouchEnabled then title.Text=binding.."  "..(i==1 and "ESQ." or "DIR.") end
			local id=Config.model(s.info[s.side].spec,item[1].."Arm")
			local arm=Config.Models[id]
			if arm then title.Text=hintKey..(id=="Pistao" and "Pistão" or arm.name) end
			cost=rule.cost.." EN  •  Segure\n"..Config.move(s.info[s.side].spec,item[1].."Skill").name
		end
		if i==4 then cost=hintKey.."Segure" end
		local hint = label(btn, cost, U(0, 3, 0, 32), U(1, -6, 0, 19), bold, 14, dim)
		local track = panel(btn, U(0, 6, 1, -7), U(1, -12, 0, 4), W.deep,2)
		local fill = panel(track, U(), U(1, 0, 1, 0), special and amber or aqua)
		local key = { shell=shell,btn = btn, edge = edge, title = title, hint = hint, fill = fill, icon = icon,
			scale = scale, held = false, flash = 0 }
		key.baseHint=cost
		key.cost=rule.cost
		s.keys[i] = key
		s.keyById[item[1]] = key
	end
	if Input.TouchEnabled then
		local stick=panel(s.hud,U(0,18,1,-18),U(0,100,0,100),ink,100)
		stick.Name,stick.AnchorPoint,stick.Active="Direcional",Vector2.new(0,1),true
		stick.BackgroundTransparency=.33
		outline(stick,aqua,.25)
		local knob=panel(stick,U(.5,0,.5,0),U(.42,0,.42,0),aqua,100)
		knob.AnchorPoint=Vector2.new(.5,.5)
		knob.BackgroundTransparency=.18
		s.stick,s.knob=stick,knob
	end
	s.bindPad()
end

-- Área livre da barra do Roblox em coordenadas do HUD (nil se não houver barra).
local function topbar(s)
	local ok, rect = pcall(function() return GuiService.TopbarInset end)
	if not ok or typeof(rect) ~= "Rect" or rect.Height <= 0 then return nil end
	local origin = s.hud.AbsolutePosition
	return rect.Min.X - origin.X, rect.Max.X - origin.X, rect.Max.Y - origin.Y
end

-- A área útil exclui os recortes físicos (ScreenInsets) e a barra do Roblox
-- (GuiService.TopbarInset). No retrato, os cinco comandos ficam em duas fileiras.
local function layout(s, size)
	local left, right, below = topbar(s)
	local signature = string.format("%d:%d:%s:%s:%s", size.X, size.Y, tostring(left), tostring(right), tostring(below))
	if signature == s.size then return end
	s.size = signature
	local wide = size.X >= 790 and size.Y < 510 or size.X >= 1430
	local short = size.X >= 550 and size.X < 790 and size.Y < 510
	local top = (wide or short) and 10 or 56
	local width = math.max(230, math.min(1040, size.X - (wide and 370 or short and 204 or 20)))
	local shift = short and 84 or 0
	if below then
		left = math.max(left, 184)
		right = math.min(right, size.X-6)
		if width + 8 <= right - left then
			-- Cabe entre os botões do Roblox: centraliza no vão livre da barra.
			top, shift = 6, (left + right) / 2 - size.X / 2
		else
			top, shift = math.max(top, below + 6), 0
		end
	end
	s.top.Position, s.top.Size = U(.5,shift,0,top), U(0,width,0,74)
	local rows = size.X < 575 and size.Y >= 500
	local bottom = size.Y < 510 and 9 or 18
	local padWidth = math.max(230, math.min(size.X - 14, 960))
	local padHeight = rows and 133 or 63
	local padShift=0
	if s.stick then
		local diameter=math.clamp(size.Y*.26,78,130)
		s.stick.Size=U(0,diameter,0,diameter)
		local reserve=diameter+34
		padWidth=math.min(padWidth,size.X-reserve-12)
		padShift=reserve*.5
	end
	s.pad.Position, s.pad.Size = U(.5,padShift,1,-bottom), U(0,padWidth,0,padHeight)
	s.topEdge, s.bottomEdge = top+74, bottom+padHeight
	for i, key in ipairs(s.keys) do
		-- Socos e especial em cima, esquiva e guarda embaixo.
		local second = rows and (i == 3 or i == 4)
		local count = rows and (second and 2 or 3) or 5
		local col = rows and (i > 2 and (i-3) or (i-1)) or i-1
		key.btn.Position = U(col/count,3,0,second and 70 or 0)
		key.btn.Size = U(1/count,-6,0,63)
		key.icon.Visible = padWidth/count >= 123
		local margin = key.icon.Visible and 50 or 5
		local arm=i<=2
		key.icon.Position=UDim2.fromOffset(5,arm and 5 or 7)
		key.title.Position, key.title.Size = U(0,margin,0,arm and 4 or 7), U(1,-margin-4,0,21)
		key.hint.Position, key.hint.Size = U(0,margin,0,arm and 24 or 29), U(1,-margin-4,0,arm and 31 or 23)
	end
end

-- Rastro das luvas preso aos pivôs do Motor6D. O especial abre um rastro maior.
local function gauntlets(model, tint)
	local gloves = {}
	for _, side in ipairs({"Left","Right"}) do
		local wrist = model:FindFirstChild(side.."Wrist",true)
		if wrist and wrist:IsA("BasePart") then
			local top = make("Attachment",wrist,{Position=V(0,.42,-.43)})
			local bottom = make("Attachment",wrist,{Position=V(0,-.24,-.43)})
			local streak = make("Trail",wrist,{
				Attachment0=top,Attachment1=bottom,Enabled=false,FaceCamera=true,
				LightEmission=.85,Lifetime=.105,Color=ColorSequence.new(paper,tint),
				Transparency=NumberSequence.new(.24,1),WidthScale=NumberSequence.new(.85,0),
			})
			local lamp = make("PointLight",top,{Color=tint,Range=5,Brightness=0,Enabled=false})
			gloves[side] = { trail=streak, lamp=lamp, top=top, bottom=bottom, tint=tint, power=false }
		end
	end
	return gloves
end

local function animateHands(hands, action, phase)
	local power = action=="Special"
	local launch = power and .32 or .18
	for side, glove in pairs(hands) do
		if glove.power ~= power then
			glove.power = power
			glove.top.Position = V(0, power and .75 or .42, -.43)
			glove.bottom.Position = V(0, power and -.55 or -.24, -.43)
			glove.trail.Lifetime = power and .22 or .105
			glove.trail.Color = power and ColorSequence.new(paper, amber) or ColorSequence.new(paper, glove.tint)
		end
		glove.trail.Enabled = (power or action==side) and phase>launch and phase<.67
		glove.lamp.Enabled = power and phase<.78
		if glove.lamp.Enabled then
			glove.lamp.Brightness = 3 * math.sin(phase/.78*math.pi)^2
		end
	end
end

-- Emissores pré-alocados por robô atingido. Cada impacto só move o ponto e chama :Emit().
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate, e.Enabled, e.LockedToPart = 0, true, false
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end

local function effects(s)
	local holder = make("Part", s.bots, { Name = "Efeitos", Anchored = true, CanCollide = false,
		CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
		Size = V(.2,.2,.2), CFrame = CFrame.new(center) })
	s.fx = {}
	for i = 1, 2 do
		local point = make("Attachment", holder, { Name = "Contato" .. i })
		local spark = { Texture = TEX .. "fire_sparks_main.dds", LightEmission = 1,
			Size = NumberSequence.new(.38, 0), Lifetime = NumberRange.new(.16, .42),
			Speed = NumberRange.new(14, 30), SpreadAngle = Vector2.new(65, 65),
			Acceleration = V(0, -42, 0), Drag = 4, EmissionDirection = Enum.NormalId.Front }
		local fx = { point = point }
		fx.sparks = emitter(point, table.clone(spark))
		fx.sparks.Color = ColorSequence.new(C("FFF4D6"), amber)
		fx.blue = emitter(point, table.clone(spark))
		fx.blue.Color = ColorSequence.new(C("E8FFFF"), aqua)
		fx.flash = emitter(point, { Texture = TEX .. "sparkles_main.dds", LightEmission = 1,
			Size = NumberSequence.new(2.6, 0), Lifetime = NumberRange.new(.07, .1), Speed = NumberRange.new(0),
			Color = ColorSequence.new(paper), Rotation = NumberRange.new(0, 360) })
		fx.oil = emitter(point, { Texture = TEX .. "SquareParticle.png", LightInfluence = 1,
			Color = ColorSequence.new(C("17120E")), Size = NumberSequence.new(.15, .06),
			Lifetime = NumberRange.new(.5, .8), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(50, 50),
			Acceleration = V(0, -55, 0), EmissionDirection = Enum.NormalId.Front })
		fx.smoke = emitter(point, { Texture = TEX .. "smoke_main.dds", LightInfluence = .8,
			Color = ColorSequence.new(C("2C2A28")), Size = NumberSequence.new(1, 3.6),
			Transparency = NumberSequence.new(.5, 1), Lifetime = NumberRange.new(.6, 1.1),
			Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(70, 70), Drag = 2,
			EmissionDirection = Enum.NormalId.Front })
		fx.light = make("PointLight", point, { Brightness = 0, Range = 9, Color = amber, Shadows = false })
		s.fx[i] = fx
	end
end

-- Ponta da luva: Attachment "Impacto" do Robot; sem ele, à frente do pulso.
local function gloveTip(model, side)
	local arm = model and model:FindFirstChild(side .. "Arm")
	local at = arm and arm:FindFirstChild("Impacto", true)
	if at and at:IsA("Attachment") then return at.WorldPosition end
	local wrist = model and model:FindFirstChild(side .. "Wrist", true)
	if wrist and wrist:IsA("BasePart") then return (wrist.CFrame * CFrame.new(0, 0, -.75)).Position end
	return nil
end

local function core(model)
	local at = model and model:FindFirstChild("Nucleo", true)
	if at and at:IsA("Attachment") then return at.WorldPosition end
	return nil
end

-- Ponto real do contato: luva do atacante perto do alvo, senão o núcleo do alvo voltado
-- para o atacante, senão o deslocamento fixo da v3.
local function contact(s, target)
	local attacker = 3 - target
	local f = attacker == 1 and s.state.a or s.state.b
	local model = s.models[attacker]
	local action = f and f.action:gsub("Skill$","")
	local tip
	if action == "Left" or action == "Right" then
		tip = gloveTip(model, action)
	elseif action == "Special" then
		local a, b = gloveTip(model, "Left"), gloveTip(model, "Right")
		tip = a and b and (a + b) / 2 or a or b
	end
	local fallback = center+s.pos[target]+V(0,5.7,0)
	local chest = core(s.models[target])
	if chest then chest += (s.pos[attacker]-s.pos[target]).Unit*.8 end
	local ref = chest or fallback
	if tip and (tip - ref).Magnitude <= 4.5 then return tip, action end
	return ref, action
end

local function impact(s, effect)
	local index, result = effect.target, effect.result
	if result=="Miss" then
		if index~=s.side then s.missed=now()+.53 end
		return
	end
	local side = s.lado[index]
	local point, action = contact(s, index)
	local kind = result == "Block" and "Block" or (effect.heavy and "Special" or (action == "Right" and "Right" or "Left"))
	local feel = FEEL[kind]
	local tint=effect.weapon=="Broca" and Color3.fromRGB(100,255,183)
		or effect.weapon=="Pistao" and aqua or effect.weapon=="Marreta" and amber
	local color = result == "Hit" and (tint or (effect.heavy and amber or paper)) or aqua
	local cam = workspace.CurrentCamera
	if not cam then return end
	local view = cam:WorldToViewportPoint(point + V(side * 1.2, 1.2, 0))
	local x = math.clamp(view.X,74,math.max(74,s.hud.AbsoluteSize.X-74))
	local y = math.max(view.Y,(s.topEdge or 0)+24)
	local value = result == "Dodge" and "ESQUIVA" or (result == "Block" and "GUARDA  " or "") .. "−" .. effect.damage
	local text = label(s.hud, value, U(0, x, 0, y), U(0, 148, 0, 32), black, effect.heavy and 30 or 23, color)
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.TextStrokeTransparency = 0.1
	-- O número nasce grande (1,4) e assenta em 1, depois sobe e some.
	local pop = make("UIScale", text, { Scale = 1.4 })
	animate(pop, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
	animate(text, 0.69, { Position = U(0, x + side * 13, 0, y - 47),
		TextTransparency = 1, TextStrokeTransparency = 1 })
	Debris:AddItem(text, 0.75)
	if result == "Dodge" then
		sound(s, "action_jump.mp3", .24, 1.38)
		return
	end
	local clock = os.clock()
	-- Congela o relógio local das poses por alguns quadros (hit-stop).
	s.freezeUntil = math.max(s.freezeUntil, clock + feel.stop)
	local amount = feel.trauma + (result == "Hit" and index == s.side and .1 or 0)
	if amount >= s.trauma * .5 then s.damp = feel.damp end
	s.trauma = math.min(1, s.trauma + amount)
	s.flash[index] = clock + .08
	s.flashColor[index] = result == "Hit" and paper or aqua
	if result == "Hit" then
		s.hit[index] = s.vt or now()
		s.kick = -3
		if index == s.side then s.red = math.max(s.red, effect.heavy and .8 or .55) end
		sound(s, "action_jump_land.mp3", 0.70, effect.heavy and 0.64 or 0.91)
		if effect.heavy then sound(s, "impact_explosion_03.mp3", 0.34, 1.25) end
	else
		sound(s, "action_jump_land.mp3", 0.43, 1.34)
	end
	local fx = s.fx and s.fx[index]
	if not fx then return end
	local from = s.models[3-index] and s.models[3-index].PrimaryPart
	local dir = from and (point - from.Position) or V(side, 0, 0)
	dir = V(dir.X, 0, dir.Z)
	dir = (dir.Magnitude > .01 and dir.Unit or V(side, 0, 0)) + V(0, .35, .45)
	fx.point.WorldCFrame = CFrame.lookAt(point, point + dir)
	if result == "Hit" then
		fx.sparks:Emit(feel.sparks)
		if feel.oil then fx.oil:Emit(feel.oil) end
		if feel.smoke then fx.smoke:Emit(feel.smoke) end
	else
		fx.blue:Emit(feel.sparks)
	end
	fx.flash:Emit(kind == "Special" and 2 or 1)
	fx.light.Color = color
	fx.light.Brightness = kind == "Special" and 6 or (result == "Hit" and 3.5 or 2)
	animate(fx.light, .16, { Brightness = 0 })
end

local function update(s, data)
	local prev = s.state
	s.state = data
	if not prev or prev.phase ~= data.phase then
		s.resetInput()
		if data.phase=="Count" then s.viewAxis,s.lens=nil,nil end
		s.prepared = nil
		s.change = now()
		if data.phase == "End" then
			sound(s, "impact_explosion_03.mp3", 0.29, 0.75)
			if data.a.hp == 0 or data.b.hp == 0 then
				-- Nocaute: câmera lenta (×0,3 por 0,8 s) e dois cortes de câmera.
				local clock = os.clock()
				s.koAt, s.slowUntil = clock, clock + .8
				s.trauma, s.damp = math.min(1, s.trauma + .6), 1.1
			end
		else
			s.koAt = nil
			if data.phase == "Fight" then
				sound(s, "volume_slider.ogg", 0.63, 1.7)
			end
		end
	end
	s.round.Text = data.round .. " / " .. Config.Combat.bestOf
	for i, f in ipairs({data.a, data.b}) do
		local board, max = s.boards[i], s.info[i].stats
		local hp, energy = math.clamp(f.hp / max.hp, 0, 1), math.clamp(f.energy / max.energy, 0, 1)
		board.life.BackgroundColor3 = hp < 0.25 and red or board.tint
		if board.hp ~= hp then
			if board.hp and hp<board.hp then
				local position=U(board.right and 1-hp or hp,0,.5,0)
				visual.weld(board.life.Parent,position,hp<.25 and red or board.tint,
					math.clamp((board.hp-hp)*4,.45,1.05))
			end
			board.hp = hp
			animate(board.life, 0.10, { Size = U(hp, 0, 1, 0) })
			animate(board.delayed, 0.46, { Size = U(hp, 0, 1, 0) })
		end
		animate(board.energy, 0.14, { Size = U(energy, 0, 1, 0) })
		board.stats.Text = string.format("Vida %d   ·   Energia %d", f.hp, math.floor(f.energy))
		for j, dot in ipairs(board.dots) do dot.BackgroundColor3 = j <= f.wins and amber or line end
	end
	for _, effect in ipairs(data.effects or {}) do impact(s, effect) end
end

-- Câmera de perseguição em três quartos. A mira usa o eixo entre robôs.
local function framing(s,dt,cam,ko,elapsed)
	local localPos=s.pos[s.side]
	local enemyPos=s.pos[3-s.side]
	local axis=(enemyPos-localPos).Unit
	local d=(enemyPos-localPos).Magnitude
	local mix=1-math.exp(-12*dt)
	local dir=(s.viewAxis or axis):Lerp(axis,mix)
	if dir.Magnitude<.1 or dir:Dot(axis)<.70 then dir=axis end
	s.viewAxis=dir.Unit
	local side=V(-s.viewAxis.Z,0,s.viewAxis.X)
	local back=(-s.viewAxis*.59+side*.81).Unit
	local mid=center+(localPos+enemyPos)*.5
	local height,width=math.max(cam.ViewportSize.Y,1),math.max(cam.ViewportSize.X,1)
	local fraction=math.clamp(1-(s.topEdge+s.bottomEdge)/height,.37,.91)
	local radius=16.5+math.max(0,d-6.5)*.56
	local eye=mid+back*radius+V(0,11.8+.25*d,0)
	local focus=mid+V(0,4.05,0)
	local lens=CFrame.lookAt(eye,focus)
	-- Ajustar a lente às cabeças e aos pés de ambos sem passar sob o piso.
	local k=.31
	for _,p in s.pos do
		local q=lens:PointToObjectSpace(center+p+V(0,4.1,0))
		local depth=math.max(1,-q.Z-1)
		k=math.max(k,(math.abs(q.Y)+4.5)/(depth*fraction),(math.abs(q.X)+3.4)*height/(depth*width*.9))
	end
	local fov=math.clamp(2*math.deg(math.atan(k)),36,95)
	local offset=math.clamp((s.topEdge-s.bottomEdge)/height,-.2,.2)*k*radius
	focus+=V(0,offset,0)
	if ko then
		local loser=center+s.pos[3-s.state.winner]
		local zoom=math.min(1,elapsed/.85)
		focus=focus:Lerp(loser+V(0,2.5,0),zoom*.65)
		eye=eye:Lerp(loser+back*14+V(0,8,0),zoom*.58)
	end
	s.lens=s.lens and s.lens+(fov-s.lens)*mix or fov
	for part,old in pairs(s.ropes) do
		if part.Parent then
			local v=part.Position-center
			part.LocalTransparencyModifier=v:Dot(back)>4 and 1 or old
		end
	end
	return eye,focus,s.lens
end

local function position(s,data,dt,t,clock)
	local mine=s.side
	local other=3-mine
	local axis=(s.pos[other]-s.pos[mine]).Unit
	local dir=s.readInput(axis,clock)
	local age=math.clamp(t-data.at,0,.18)
	local fight=data.phase=="Fight"
	local previous=table.clone(s.pos)
	for _,i in {other,mine} do
		local f=i==1 and data.a or data.b
		local speed=Ring.speed(s.info[i].stats,f.action)
		local target=f.pos
		local p=previous[i]
		if fight then
			local input=i==mine and dir or f.dir
			local lead=i==mine and math.min(.22,age*1.6) or age
			target=Ring.walk(target,(i==1 and data.b or data.a).pos,input*speed*lead)
			if i==mine then p=Ring.walk(p,s.pos[other],input*speed*math.min(.06,dt)) end
		end
		local alpha=1-math.exp(-(i==mine and 9 or 18)*dt)
		if data.phase=="Count" or (target-p).Magnitude>4 then alpha=1 end
		s.pos[i]=Ring.clamp(p:Lerp(target,alpha))
	end
	if (s.pos[1]-s.pos[2]).Magnitude<Config.Ring.separation-.18 then
		s.pos[1],s.pos[2]=data.a.pos,data.b.pos
	end
	for i=1,2 do
		local f=i==1 and data.a or data.b
		local p=s.pos[i]
		local facing=f.aim or (s.pos[3-i]-p).Unit
		local root=CFrame.lookAt(center+p,center+p+facing)
		s.models[i].PrimaryPart.CFrame=root
		local delta=p-previous[i]
		local gait=s.gait[i]
		local length=delta.Magnitude
		local strength=fight and math.min(1,length/math.max(.001,dt*5)) or 0
		gait.weight+=(strength-gait.weight)*math.min(1,dt*16)
		if length>.001 then
			gait.phase+=math.min(.6,length)*math.pi/1.85
			gait.dir=root:VectorToObjectSpace(delta.Unit)
		end
	end
end

local function render(s, dt)
	local data, cam = s.state, workspace.CurrentCamera
	if not data or not cam then return end
	local t = now()
	if data.phase == "Intro" then
		Entrada.apply(s,cam,data.untilTime-t,t,Robot,Config)
		return
	end
	Entrada.finish(s,center)
	local clockNow = os.clock()
	local viewport = cam.ViewportSize
	position(s,data,dt,t,clockNow)
	layout(s,s.hud.AbsoluteSize)
	-- Relógio visual: para no hit-stop, anda a 0,3 no KO e depois alcança o servidor.
	if clockNow < s.freezeUntil then
		s.lag += dt
	elseif clockNow < s.slowUntil then
		s.lag += dt * .7
	elseif s.lag > 0 then
		s.lag = math.max(0, s.lag - dt * .5)
	end
	s.lag = math.min(s.lag, 1.5)
	local vt = t - s.lag
	s.vt = vt
	local free = math.max(viewport.Y - s.topEdge - s.bottomEdge, 100)
	local elapsed = t - s.change
	local remaining = math.max(0, math.ceil(data.untilTime - t))
	local fighting = data.phase == "Fight"
	local ending = data.phase == "End"
	local mine = s.side == 1 and data.a or data.b
	local rival = s.side == 1 and data.b or data.a
	-- A partida ocorre apenas para os dois clientes. O telão acompanha
	-- o relógio do servidor sem replicar o placar de uma dupla às demais.
	if s.display and s.display.Parent and (s.phase ~= data.phase or s.timer ~= remaining) then
		s.phase, s.timer = data.phase, remaining
		s.display.Text = fighting and string.format("%d   /   %02d   /   %d",mine.wins,remaining,rival.wins)
			or (ending and (mine.wins.."   ×   "..rival.wins) or "ROUND   "..data.round)
		s.display.TextColor3 = fighting and (remaining<=10 and red or paper) or amber
	end
	s.time.Text = fighting and string.format("%02d", remaining) or (ending and "—" or "45")
	s.time.TextColor3 = fighting and remaining <= 10 and red or paper
	if s.tick~=remaining and fighting and remaining<=10 then
		s.tick=remaining
		visual.glint(s.time,red)
	end
	-- Deixar o centro do ringue livre durante a queda.
	s.banner.Visible = (ending and elapsed > .82) or data.phase == "Count" or (fighting and elapsed < .26)
	if ending then
		s.title.Text = data.decision
		-- No X1 os dois robôs podem ter o mesmo nome: deixar claro quem venceu.
		local quem = data.winner and (data.winner == s.side and "VOCÊ" or (s.pvp and "RIVAL" or nil))
		s.subtitle.Text = data.winner and (s.info[data.winner].name .. (quem and ("  ·  " .. quem) or "") .. "  /  VENCEU O ROUND") or "PONTUAÇÃO IGUAL"
	elseif fighting then
		s.title.Text, s.subtitle.Text = "LUTEM!", "ROUND  " .. data.round
	else
		s.title.Text = "ROUND  " .. data.round
		s.subtitle.Text = "MELHOR DE 3    /    " .. math.clamp(remaining, 1, 3)
	end
	s.banner.Position = U(.5, 0, 0, s.topEdge + math.max(47,free*(ending and .21 or .47)))
	local warning = rival.action=="Special" and t<rival.start+.60*(rival.finish-rival.start)
	s.feedback.Visible = fighting and (warning or (s.shortage or 0)>t or (s.missed or 0)>t)
	s.feedback.Text = warning and "ESPECIAL INIMIGO!" or ((s.shortage or 0)>t and "ENERGIA INSUFICIENTE" or "FORA DO ALVO")
	s.feedback.TextColor3 = warning and amber or red
	if s.prepared and t >= mine.finish then
		local id = s.prepared
		s.prepared = nil
		move(id)
	end
	for i, item in ipairs(moves) do
		local key = s.keys[i]
		local active = fighting and t < mine.finish and mine.action:gsub("Skill$","") == item[1]
		local ready = fighting and t >= mine.finish and mine.energy >= key.cost
		local color = i == 5 and amber or aqua
		-- Retorno do toque: o botão encolhe e clareia por 0,16 s (ou enquanto pressionado).
		local pressed = key.held and 1 or math.max(0, 1 - (clockNow - key.flash) / .16)
		key.btn.BackgroundColor3 = (active and color or (ready and (i==5 and C("593224") or steel) or ink)):Lerp(paper, .3 * pressed)
		if key.shell then
			key.shell.ImageColor3=key.btn.BackgroundColor3
			key.btn.Aro.ImageColor3=s.prepared==item[1] and paper or (ready and color or line)
		end
		if i==5 and ready and not key.ready then visual.weld(key.btn,U(.5,0,.5,0),amber,.87) end
		key.ready=ready
		key.scale.Scale = 1 - .07 * pressed
		key.title.TextColor3 = active and ink or (ready and (i == 5 and amber or paper) or dim)
		key.hint.TextColor3 = active and ink or (mine.energy < key.cost and red or dim)
		key.edge.Color = s.prepared == item[1] and paper or (ready and color or line)
		local progress = math.clamp((t - mine.start) / math.max(0.01, mine.finish - mine.start), 0, 1)
		local charge=key.charge or 0
		if charge>=1 and not key.charged then visual.weld(key.btn,U(.5,0,1,-5),color,.74) end
		key.charged=charge>=1
		if i<=2 then
			local skill=Config.move(s.info[s.side].spec,item[1].."Skill")
			key.hint.Text=charge>0 and (skill.name.."\n"..skill.cost.." EN") or key.baseHint
		end
		key.fill.Size=U(charge>0 and charge or math.min(progress,mine.energy/key.cost),0,1,0)
	end
	for i = 1, 2 do
		local f = i == 1 and data.a or data.b
		local action = f.action
		local progress = math.clamp((vt - f.start) / math.max(0.01, f.finish - f.start), 0, 1)
		if action=="Block" and f.guarding then progress=.5 end
		Robot.pose(s.models[i], action, progress, vt, vt - s.hit[i],s.gait[i])
		animateHands(s.hands[i],action:gsub("Skill$",""),progress)
		local glow = s.glows[i]
		if glow then
			glow.Enabled = true
			glow.FillTransparency = clockNow < s.flash[i] and .72 or 1
			glow.FillColor = s.flashColor[i]
		end
	end
	-- Avatares que surgirem no meio da luta também ficam ocultos.
	if clockNow - (s.avatarCheck or 0) > 1 then
		s.avatarCheck = clockNow
		hideAvatars(s)
	elseif s.avatars then
		for obj in pairs(s.avatars) do obj.LocalTransparencyModifier = 1 end
	end
	-- Faixas de cinema na contagem e no nocaute. Vinheta vermelha quando você apanha.
	local ko = ending and data.winner and (data.a.hp == 0 or data.b.hp == 0)
	local cinematic = data.phase == "Count" or (ko and s.koAt and clockNow - s.koAt < 3.2)
	s.box += ((cinematic and .085 or 0) - s.box) * math.min(1, dt * 7)
	for _, bar in ipairs(s.bars) do
		bar.Visible = s.box > .002
		bar.Size = U(1, 240, s.box, 0)
	end
	s.red = math.max(0, s.red - dt * 1.7)
	for _, edge in ipairs(s.vignette) do edge.BackgroundTransparency = 1 - s.red end
	local eye,focus,fov=framing(s,dt,cam,ko,elapsed)
	-- Tremor por trauma²: deslocamento e rotação no espaço da câmera, amortecidos por golpe.
	s.trauma = math.max(0, s.trauma - s.damp * dt)
	local shake = s.trauma * s.trauma
	local noise = clockNow * 31
	local jolt = CFrame.new(math.noise(noise, 1.3) * .9 * shake, math.noise(noise, 2.7) * .7 * shake, 0)
		* CFrame.Angles(0, 0, math.noise(noise, 4.1) * math.rad(5) * shake)
	s.kick *= math.exp(-10 * dt)
	cam.FieldOfView = fov + s.kick
	cam.CFrame = CFrame.lookAt(eye, focus) * jolt
	cam.Focus = CFrame.new(focus)
end

local function start(packet)
	local s = open()
	s.info, s.side, s.pvp = { packet.a, packet.b }, packet.side, packet.pvp
	s.lado = { packet.side == 1 and -1 or 1, packet.side == 1 and 1 or -1 }
	s.pos={Ring.origin(1),Ring.origin(2)}
	s.gait={{phase=0,weight=0,dir=Vector3.zero},{phase=0,weight=0,dir=Vector3.zero}}
	s.models, s.ropes, s.hit, s.hands, s.glows = {}, {}, {0, 0}, {}, {}
	s.trauma, s.damp, s.kick, s.lag = 0, 2, 0, 0
	s.freezeUntil, s.slowUntil, s.flash, s.flashColor = 0, 0, {0, 0}, {paper, paper}
	s.camera = PlayerCamera.begin()
	local world = workspace:FindFirstChild("SteelWorld")
	if world then
		local arena = world:FindFirstChild("Arena") or world
		for _, obj in ipairs(arena:GetDescendants()) do
			if obj:IsA("BasePart") and (obj:GetAttribute("FrontRope") or
				((obj.Name=="Guarda" or obj.Name=="Escudo laminado" or obj.Name=="Trava de impacto" or obj.Name=="Alerta")
				and (obj.Position-center).Magnitude<15)) then
				s.ropes[obj] = obj.LocalTransparencyModifier
				obj.LocalTransparencyModifier = 1
			elseif obj:IsA("BasePart") and obj:GetAttribute("ArenaDisplay") then
				local display = obj:FindFirstChildWhichIsA("TextLabel",true)
				if display then
					s.display, s.originalText, s.originalColor = display, display.Text, display.TextColor3
				end
			end
		end
	end
	s.bots = make("Folder", workspace, { Name = "LutadoresLocais" })
	for i = 1, 2 do
		local pos = center + V(s.lado[i] * 3.25, 0, 0)
		s.models[i] = Robot.build(s.bots, CFrame.lookAt(pos, center), s.info[i].spec)
		s.hands[i] = gauntlets(s.models[i], i==s.side and aqua or amber)
		-- Lampejo branco de 80 ms no robô atingido.
		s.glows[i] = make("Highlight", s.models[i], { Enabled = false, FillColor = paper,
			FillTransparency = 1, OutlineTransparency = .26, OutlineColor = i==s.side and aqua or amber, DepthMode = Enum.HighlightDepthMode.Occluded })
	end
	effects(s)
	hideAvatars(s)
	ambiance(true)
	drawCinema(s)
	drawHUD(s)
	drawIntro(s)
	layout(s,s.hud.AbsoluteSize)
	s.render = Run.RenderStepped:Connect(function(dt) render(s, dt) end)
end

function Battle.receive(packet)
	local s = session
	if packet.kind == "Exit" then
		close()
	elseif packet.kind == "Queue" then
		s = open()
		s.transfer=packet.transfer
		local _, card = modal(s, "PVP    /    1 × 1", packet.transfer and "ENTRANDO NA ARENA" or "BUSCANDO DUELO", aqua)
		local track=panel(card,U(.12,0,.44,0),U(.76,0,0,6),steel,3)
		local scan=panel(track,U(),U(.26,0,1,0),aqua,3)
		Tween:Create(scan,TweenInfo.new(.72,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
			{Position=U(.74,0,0,0)}):Play()
		local status=label(card,s.transfer and "Aguardando os dois jogadores…" or "Procurando outro jogador…",U(.04,0,.50,0),U(.92,0,.12,0),bold,17,paper)
		if not s.transfer then
			local cancel=button(card,Input.KeyboardEnabled and "CANCELAR  [X]" or "CANCELAR",
				U(.17,0,.70,0),U(.66,0,.19,0),steel,function()
					if session==s then leave() end
				end)
			task.delay(Config.PvP.offer,function()
				if session~=s then return end
				status.Text="Ainda procurando. Quer jogar a campanha?"
				cancel.Position=U(.04,0,.70,0)
				cancel.Size=U(.43,0,.19,0)
				s.campaign=function()
					if session==s then remote:FireServer("Fight","CancelSearch","Campaign") end
				end
				button(card,Input.GamepadEnabled and "CARREIRA [Y]" or "CARREIRA",U(.5,0,.70,0),U(.46,0,.19,0),amber,s.campaign)
			end)
		end
	elseif packet.kind == "Start" then
		start(packet)
		apresentar(packet)
	elseif packet.kind == "State" and s and s.hud then
		update(s, packet)
		apresentar(packet)
	elseif packet.kind == "Result" and s and s.hud then
		apresentar(packet)
		s.done = true
		s.chapter=packet.won and packet.chapter or nil
		s.hud.Visible = false
		if s.confirm then s.confirm:Destroy() end
		local title = packet.draw and "EMPATE" or (packet.won and "VITÓRIA" or "DERROTA")
		local _, card = modal(s, "RESULTADO    /    " .. packet.score, title, packet.won and aqua or amber)
		if packet.won then
			visual.weld(card,U(.1,0,.16,0),amber,1.6)
			visual.weld(card,U(.9,0,.16,0),aqua,1.6)
			visual.live(card,amber)
		end
		label(card, packet.message, U(0.06, 0, 0.39, 0), U(0.88, 0, 0.24, 0), bold, 17, paper).TextWrapped = true
		button(card, s.chapter and "CONTINUAR" or "VOLTAR", U(0.17, 0, 0.71, 0), U(0.66, 0, 0.17, 0), amber, close)
		task.delay(12, function() if session == s then close() end end)
	end
end

function Battle.init(screen, event, callback)
	gui, remote, setActive = screen, event, callback
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- Recortes físicos (notch) ficam fora da área do HUD; a barra do Roblox é tratada no layout.
	pcall(function() gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
	task.spawn(function()
		-- Se o PlayerModule não aparecer em 8 s, a ação de alta prioridade continua
		-- recebendo os golpes e engolindo o movimento do avatar.
		local scripts = player:WaitForChild("PlayerScripts", 8)
		local module = scripts and scripts:WaitForChild("PlayerModule", 8)
		if module then
			local ok, value = pcall(function() return require(module):GetControls() end)
			if ok and value then
				controls = value
				if session then controls:Disable() end
			end
		end
	end)
end

return Battle
