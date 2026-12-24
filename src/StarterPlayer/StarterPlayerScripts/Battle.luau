-- Arena particular para cada dupla. O servidor recebe ações e direções,
-- e os dois clientes desenham as poses a partir do mesmo relógio de partida.
local View=require(script.Parent:WaitForChild("BoxingView"))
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
local CombatHUD=require(script.Parent:WaitForChild("CombatHUD"))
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
-- Peso de cada golpe: congelamento (s), trauma da câmera e amortecimento por segundo.
local FEEL = {
	Left = { stop = 0.031, trauma = 0.32, damp = 2.6, sparks = 14 },
	Right = { stop = 0.057, trauma = 0.52, damp = 2.0, sparks = 22, oil = 4 },
	Special = { stop = 0.08, trauma = 0.75, damp = 1.3, sparks = 34, oil = 10, smoke = 3 },
	Block = { stop = 0.019, trauma = 0.16, damp = 3.0, sparks = 12 },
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

local function scenery(theme)
	local mod = script.Parent:FindFirstChild("Ambiente")
	if not mod then return end
	local ok, A = pcall(require, mod)
	if ok and type(A) == "table" and A.theme then pcall(A.theme, theme) end
end

-- Núcleo de cada lutador. Pacotes antigos, sem núcleo, usam o Dínamo.
local function coreOf(s,i)
	local c = s.info[i].core
	return Config.Cores[c and c.id] or Config.Cores.Base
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
	if s.depth then s.depth:Destroy() end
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
	if s.bots then ambiance(false) scenery(nil) end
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
		local mine=s.side==1 and s.state.a or s.state.b
		if mine.action=="Block" then
			if id~="Dodge" and s.guardHeld then return end
		elseif mine.finish-now()>Config.Combat.buffer then return end
		press(s,id)
		remote:FireServer("Fight","Move",id)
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
	if s.watching then leave() return end
	if s.confirm or s.done then return end
	s.resetInput()
	local bg, card = modal(s, "DUELO", "ABANDONAR?", red)
	s.confirm = bg
	label(card, s.pvp and s.mode~="Ranked" and "Este duelo não vale pontos. Se sair agora, a vitória fica com o rival."
		or s.pvp and "Abandonar conta como derrota e tira pontos do seu rank." or "A luta continua. Se sair agora, você perde o prêmio.", U(0.08, 0, 0.40, 0),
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
	s.red = 0
end

local function drawIntro(s)
	s.hud.Visible = false
	s.blue,s.rivalColor = aqua,red
	s.reduced=not visual.motion()
	-- Dois projetores locais. A luz ambiente da arena continua intacta.
	local function spotlight(name,tint)
		local mount=make("Part",s.bots,{Name=name,Anchored=true,Transparency=1,Size=V(.1,.1,.1),
			CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})
		make("SpotLight",mount,{Name="Light",Face=Enum.NormalId.Front,Angle=86,
			Color=tint,Range=17,Brightness=0,Shadows=false})
		return mount
	end
	local cover=panel(s.layer,U(0,-80,0,-80),U(1,160,1,160),W.deep)
	cover.Name,cover.ZIndex="CorteEntrada",12
	local streak=visual.sprite(cover,"beam",U(.5,0,.5,0),U(.94,0,0,28),aqua,1)
	s.show={key=spotlight("PrincipalEntrada",C("FFEDD5")),rim=spotlight("RecorteEntrada",aqua),
		cover=cover,streak=streak,vents=s.vents,glint=visual.glint}
	for _,bar in ipairs(s.bars) do
		bar.Visible = true
		bar.Size = U(1,240,.073,0)
	end
	local plate = panel(s.layer,U(.045,0,.88,0),U(.30,0,.23,0),ink,5)
	W.plate(plate,aqua)
	W.screenPrint(plate,5,6,119,54,W.blue,.27)
	s.plate = plate
	s.show.scale=make("UIScale",plate,{Scale=1})
	plate.AnchorPoint = Vector2.new(0,1)
	make("UISizeConstraint",plate,{MaxSize=Vector2.new(320,112),MinSize=Vector2.new(126,64)})
	s.edge = panel(plate,U(),U(0,4,1,0),aqua)
	s.corner = label(plate,"",U(.06,0,.04,0),U(.88,0,.22,0),code,16,aqua,Enum.TextXAlignment.Left)
	s.nameplate = label(plate,"",U(.06,0,.26,0),U(.90,0,.4,0),black,32,paper,Enum.TextXAlignment.Left)
	s.caption = panel(plate,U(.06,0,.71,0),U(.88,0,.23,0),aqua,3)
	s.gesture = label(s.caption,"",U(.02,0,0,0),U(.96,0,1,0),bold,16,ink)
end

local white,cyan,gold,violet=C("FFFFFF"),C("52DEFF"),C("FFCA39"),C("BA72FF")
local function lettering(parent,value,pos,size,max,tint,weight)
	local obj=label(parent,value,pos,size,black,max,tint or white)
	make("UIStroke",obj,{Color=C("15101E"),Thickness=weight or 2})
	return obj
end

-- Máscara contínua com topo arqueado, laterais arredondadas e ponta curva.
-- A textura branca é compartilhada pelos dois robôs e por todas as lutas.
local shieldMask
local function makeMask()
	local size=Vector2.new(160,180)
	local asset=game:GetService("AssetService"):CreateEditableImage({Size=size})
	if not asset then return nil end
	local pixels=buffer.create(size.X*size.Y*4)
	for y=0,size.Y-1 do
		for x=0,size.X-1 do
			local u=math.abs(x-79.5)/77
			local v=(y-3)/174
			local top=.111*(1-(1-math.min(u,1))^3)
			local side=1-.022*v-.039*math.max(0,(.16-v)/.055)^2
			-- Quartos de elipse se encontram na ponta do escudo.
			local arc=math.max(0,(v-.39)/.61)
			local edge=math.min(v-top,side-u,1-(.74*u+.26*u*u+arc^2.25))
			local alpha=math.clamp(math.round(255*(.5+edge*65)),0,255)
			buffer.writeu32(pixels,4*(y*size.X+x),0xFFFFFF+alpha*0x1000000)
		end
	end
	asset:WritePixelsBuffer(Vector2.zero,size,pixels)
	return Content.fromObject(asset)
end

local function shield(s,i)
	if shieldMask==nil then
		local ok,content=pcall(makeMask)
		shieldMask=ok and content or false
	end
	local ui=make("BillboardGui",s.models[i],{Name="Guarda",Adornee=s.models[i].Torso.Tronco,
		Size=U(0,56,0,63),AlwaysOnTop=true,Enabled=false,LightInfluence=0})
	local root=panel(ui,U(.5,0,.5,0),U(.89,0,.89,0))
	root.AnchorPoint=Vector2.new(.5,.5)
	local scale=make("UIScale",root,{Scale=1})
	local function layer(width,color)
		local p=(1-width)*.5
		if shieldMask then
			return make("ImageLabel",root,{Position=U(p,0,p,0),Size=U(width,0,width,0),
				BackgroundTransparency=1,ImageContent=shieldMask,ImageColor3=color})
		end
		-- Versão geométrica para aparelhos sem memória de imagem editável.
		local f=panel(root,U(p,0,p,0),U(width,0,width,0))
		panel(f,U(.17,0,.29,0),U(.66,0,.59,0),color,8).Rotation=45
		panel(f,U(.025,0,.06,0),U(.95,0,.64,0),color,10)
		return f
	end
	layer(1,ink)
	layer(.89,white)
	layer(.785,ink)
	layer(.71,C("222A3E"))
	local fill=layer(.73,white)
	local gradient
	if shieldMask then
		gradient=make("UIGradient",fill,{Rotation=90,Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.494,1),
			NumberSequenceKeypoint.new(.506,0),NumberSequenceKeypoint.new(1,0)})})
	else
		fill:Destroy()
		fill=panel(root,U(.5,0,.77,0),U(.59,0,.55,0),white,9)
		fill.AnchorPoint=Vector2.new(.5,1)
	end
	return {ui=ui,scale=scale,gradient=gradient,fill=fill}
end

local function drawShield(guard,f)
	local active=f.action=="Block"
	local level=math.clamp((f.guard or Config.Combat.guardLife)/Config.Combat.guardLife,0,1)
	if active and (not guard.ui.Enabled or level~=guard.level) then
		local fresh=not guard.ui.Enabled
		guard.scale.Scale=fresh and .72 or 1.17
		animate(guard.scale,.18,{Scale=1},Enum.EasingStyle.Back)
		local duration=fresh and 0 or .115
		if guard.gradient then
			animate(guard.gradient,duration,{Offset=Vector2.new(0,.5-level)})
		else
			animate(guard.fill,duration,{Size=U(.59,0,.55*level,0)})
		end
		guard.level=level
	end
	guard.ui.Enabled=active
end

local function board(s,i)
	local left=i==s.side
	local anchor=left and 1 or 0
	local base=panel(s.top,U(.5,left and -55 or 55,0,0),U(.5,-55,1,0))
	base.AnchorPoint=Vector2.new(anchor,0)
	local accent=left and aqua or red
	W.plate(base,accent)
	visual.sprite(base,"beam",U(left and .2 or .8,0,0,2),U(.4,0,0,24),accent,.21)
	local name=lettering(base,s.info[i].name,U(0,8,0,1),U(1,-16,.34,0),19)
	name.TextXAlignment=left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
	local function bar(y,h,tint,energy)
		local outer=panel(base,U(anchor,0,y,0),U(energy and .52 or 1,0,h,0),white,3)
		outer.AnchorPoint=Vector2.new(anchor,0)
		outline(outer,ink).Thickness=2
		W.shade(outer,white,C("7E8598"))
		local bg=panel(outer,U(0,2,0,2),U(1,-4,1,-4),C("211F2C"),2)
		local function fill(color)
			local part=panel(bg,U(anchor,0,0,0),U(1,0,1,0),color,2)
			part.AnchorPoint=Vector2.new(anchor,0)
			return part
		end
		local trace=not energy and fill(white)
		local val=fill(tint)
		W.shade(val,white,energy and C("72B3EA") or C("B62742"))
		panel(val,U(0,0,0,1),U(1,0,.18,0),white).BackgroundTransparency=.73
		if energy then
			for j=1,2 do
				panel(bg,U(j/3,-1,0,0),U(0,2,1,0),ink).Rotation=left and 27 or -27
			end
		else
			for j=1,9 do
				local tick=panel(bg,U(j/10,0,0,0),U(0,j%2==0 and 2 or 1,1,0),ink)
				tick.Rotation=left and 20 or -20
				tick.BackgroundTransparency=.57
			end
		end
		local cap=panel(outer,U(1-anchor,-2,-.045,0),U(0,6,1.09,0),white,2)
		cap.Rotation=left and -37 or 37
		return val,trace
	end
	local life,trace=bar(.39,.29,C("FF3849"))
	return {life=life,delayed=trace,energy=bar(.78,.19,cyan,true),shield=shield(s,i)}
end

local function drawHUD(s)
	s.hud=panel(s.layer,U(),U(1,0,1,0))
	s.top=panel(s.hud,U(.5,0,0,8),U(1,-42,0,66))
	s.top.AnchorPoint=Vector2.new(.5,0)
	s.boards={board(s,1),board(s,2)}
	s.score=lettering(s.top,"0 - 0",U(.5,-52,0,.0),U(0,104,.66,0),37,white,3)
	lettering(s.top,"PRIMEIRO A "..Config.Combat.target,U(.5,-52,.62,0),U(0,104,.29,0),12)
	CombatHUD.exit(s,function() askExit(s) end)
	s.title=lettering(s.hud,"",U(.5,0,.4,0),U(.65,0,.17,0),110,white,4)
	s.title.AnchorPoint=Vector2.new(.5,.5)
	s.title.Name="Contagem"
	s.title.Rotation=-6
	if s.watching then lettering(s.hud,"ASSISTINDO",U(.5,-85,1,-47),U(0,170,0,31),19,white,2) end
	W.shade(s.title,C("FFF9AE"),C("FF8700"))
	s.pop=make("UIScale",s.title,{Scale=1})
	s.pad=panel(s.hud,U(.5,0,1,-12),U(0,106,0,119))
	s.pad.AnchorPoint=Vector2.new(.5,1)
	s.padScale=make("UIScale",s.pad,{Scale=1})
	s.keys,s.keyById={},{}
	local padMode=Input.GamepadEnabled and not Input.KeyboardEnabled
	local function key(parent,id,x,y,d,tint,hint)
		local btn=button(parent,nil,U(0,x,0,y),U(0,d,0,d),ink,function() end)
		btn.Selectable,btn.AutoButtonColor,btn.BackgroundTransparency=false,false,.26
		local edge=outline(btn,tint)
		edge.Thickness=2
		local title=lettering(btn,hint,U(.03,0,0,0),U(.94,0,1,0),id=="Special" and 24 or 12)
		local k={btn=btn,title=title,edge=edge,tint=tint,flash=-10,id=id}
		if id~="Special" then
			k.shell=visual.key(btn,ink,tint,d)
			if k.shell then edge.Transparency=1 end
		end
		table.insert(s.keys,k)
		s.keyById[id]=k
		return k
	end
	local q=key(s.pad,"Special",19,0,68,white,"0%")
	q.btn.UICorner.CornerRadius=UDim.new(.5,0)
	visual.spin(visual.sprite(q.btn,"cog",U(.5,0,.5,0),U(0,61,0,61),amber,.79,0),-18)
	local rim=panel(q.btn,U(.5,-22,.5,-22),U(0,44,0,44),nil,100)
	outline(rim,white,.36)
	q.hint=padMode and "Y" or "Q"
	s.arc={}
	for j=1,60 do
		local a=math.pi*(j-.5)/30
		local seg=panel(q.btn,U(.5,30*math.sin(a)-1.9,.5,-30*math.cos(a)-2),U(0,3.8,0,4),gold)
		seg.Rotation=6*j-3
		s.arc[j]=seg
	end
	CombatHUD.wheel(s,remote)
	if Input.TouchEnabled then
		s.stick=panel(s.hud,U(0,12,1,-12),U(0,100,0,100),ink,100)
		s.stick.AnchorPoint,s.stick.Active=Vector2.new(0,1),true
		s.stick.BackgroundTransparency=.43
		outline(s.stick,cyan,.25)
		s.knob=panel(s.stick,U(.5,0,.5,0),U(.42,0,.42,0),cyan,100)
		s.knob.AnchorPoint=Vector2.new(.5,.5)
		s.touch=panel(s.hud,U(1,-10,1,-12),U(0,130,0,130))
		s.touch.AnchorPoint=Vector2.new(1,1)
		key(s.touch,"Left",0,70,60,gold,"LEVE")
		key(s.touch,"Right",70,70,60,red,"FORTE")
		key(s.touch,"Block",0,0,60,cyan,"GUARDA")
		key(s.touch,"Dodge",70,0,60,white,"ESQUIVA")
		s.touchScale=make("UIScale",s.touch,{Scale=1})
		s.stickScale=make("UIScale",s.stick,{Scale=1})
	end
	CombatHUD.makeRecovery(s)
	s.bindPad()
	s.whiteout=panel(s.layer,U(0,-100,0,-100),U(1,200,1,200),white)
	s.whiteout.BackgroundTransparency=1
end

local function topbar(s)
	local ok, rect = pcall(function() return GuiService.TopbarInset end)
	if not ok or typeof(rect) ~= "Rect" or rect.Height <= 0 then return nil end
	local origin = s.hud.AbsolutePosition
	return rect.Min.X - origin.X, rect.Max.X - origin.X, rect.Max.Y - origin.Y
end

local function layout(s,size)
	local _,_,below=topbar(s)
	local w=math.min(1100,size.X*.64)
	local h=math.clamp(size.Y*.10,50,74)
	local y=size.X-w>=390 and 7 or math.max(6,below or 54)
	s.top.Position=U(.5,0,0,y)
	s.top.Size=U(0,math.min(size.X-18,math.max(w,440)),0,h)
	CombatHUD.layout(s,size,y+h)
	s.padScale.Scale=math.clamp(size.Y/780,.69,1.15)
	if s.stick then
		local scale=math.clamp(size.X/397,.72,1.1)
		s.touchScale.Scale,s.stickScale.Scale=scale,scale
		s.padScale.Scale=math.min(scale,s.padScale.Scale+.14)
		s.pad.Position=U(.5,size.X<440 and -14*scale or 0,1,-12)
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
			glove.trail.Color = power and ColorSequence.new(white,cyan) or ColorSequence.new(white,violet)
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
		fx.ring=emitter(point,{Texture=TEX.."explosion01_shockwave_main.dds",LightEmission=1,
			Lifetime=NumberRange.new(.17),Speed=NumberRange.new(0),Transparency=NumberSequence.new(.08,1)})
		fx.star=make("BillboardGui",point,{Size=U(0,1,0,1),LightInfluence=0,AlwaysOnTop=true})
		fx.rays={}
		for ray=1,6 do
			local beam=panel(fx.star,U(.5,0,.5,0),U(.04,0,ray%2==0 and 1 or .58,0),white,8)
			beam.AnchorPoint=Vector2.new(.5,.5)
			beam.Rotation=ray*30+13
			beam.BackgroundTransparency=1
			fx.rays[ray]=beam
		end
		fx.sparks = emitter(point, table.clone(spark))
		fx.sparks.Color = ColorSequence.new(C("FFF4D6"), amber)
		fx.flash = emitter(point, { Texture = TEX .. "sparkles_main.dds", LightEmission = 1,
			Size = NumberSequence.new(2.6, 0), Lifetime = NumberRange.new(.07, .1), Speed = NumberRange.new(0),
			Color = ColorSequence.new(paper), Rotation = NumberRange.new(0, 360) })
		fx.oil = emitter(point, { Texture = TEX .. "SquareParticle.png", LightInfluence = 1,
			Color = ColorSequence.new(C("17120E")), Size = NumberSequence.new(.15, .06),
			Lifetime = NumberRange.new(.5, .8), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(50, 50),
			Acceleration = V(0, -55, 0), EmissionDirection = Enum.NormalId.Front })
		fx.smoke = emitter(point, { Texture = TEX .. "smoke_main.dds", LightInfluence = .8,
			Color = ColorSequence.new(C("D6D2FF")), Size = NumberSequence.new(1, 3.6),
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
local function contact(s, target, hand)
	local attacker = 3 - target
	local f = attacker == 1 and s.state.a or s.state.b
	local model = s.models[attacker]
	local action = hand or f.action:gsub("Skill$","")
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

local function notice(s,i,value,color)
	local left=i==s.side
	local x=left and .15 or .85
	local obj=lettering(s.hud,value,U(x,0,.56,0),U(.27,0,.061,0),30,color,2)
	obj.AnchorPoint=Vector2.new(.5,.5)
	obj.Rotation=left and -6 or 6
	local pop=make("UIScale",obj,{Scale=1.26})
	animate(pop,.17,{Scale=1},Enum.EasingStyle.Back)
	animate(obj,.94,{Position=U(x,0,.45,0),TextTransparency=1})
	animate(obj.UIStroke,.94,{Transparency=1})
	Debris:AddItem(obj,1)
end

local function impact(s,effect)
	local index,result=effect.target,effect.result
	if result=="Miss" then return end
	if result=="Dodge" then
		if effect.perfect then notice(s,index,"ESQUIVA PERFEITA!",cyan) end
		sound(s,"action_jump.mp3",.24,1.38)
		return
	end
	local guard=result=="Block" or result=="Break"
	local power=result=="Ultimate" or effect.finale
	local kind=power and "Special" or guard and "Block" or effect.heavy and "Right" or "Left"
	local feel=FEEL[kind]
	local core=coreOf(s,3-index)
	local color=(power or effect.core) and C(core.color) or (guard or effect.flurry) and violet or gold
	if result=="Break" then notice(s,index,"GUARDA QUEBRADA!",violet)
	elseif result=="Ultimate" then notice(s,3-index,core.ultimate,color)
	elseif effect.counter then notice(s,3-index,"CONTRA-ATAQUE!",C("FF483B")) end
	local point=contact(s,index,effect.hand)
	local clock=os.clock()
	if not effect.flurry then s.freezeAt,s.pause=now(),feel.stop end
	s.trauma=math.min(1,s.trauma+(effect.flurry and .18 or feel.trauma))
	s.damp=feel.damp
	s.flash[index],s.flashColor[index]=clock+.086,color
	s.hit[index]=clock
	local reaction=s.gait[index]
	reaction.impact=power and 1.55 or result=="Block" and .31 or result=="Break" and 1.32
		or effect.heavy and 1.38 or effect.flurry and .67 or effect.counter and 1.18 or .93
	reaction.hitSide=effect.hand=="Left" and 1 or -1
	if not guard then
		s.kick=effect.heavy and -5 or -2
		if index==s.side then s.red=math.max(s.red,effect.heavy and .66 or .28) end
		sound(s,"action_jump_land.mp3",.67,effect.heavy and .65 or (effect.hand=="Left" and .95 or 1.09))
		if effect.heavy then sound(s,"impact_explosion_03.mp3",.34,1.25) end
	else
		sound(s,"action_jump_land.mp3",.47,1.52)
	end
	local fx=s.fx[index]
	local dir=(s.pos[index]-s.pos[3-index]).Unit
	fx.point.WorldCFrame=CFrame.lookAt(point,point-dir+V(0,.22,0))
	local radius=power and 235 or effect.heavy and 143 or 89
	fx.star.Size=U(0,radius*.42,0,radius*.42)
	animate(fx.star,.15,{Size=U(0,radius,0,radius)})
	for j,beam in fx.rays do
		beam.BackgroundColor3=j%2==0 and color or white
		beam.BackgroundTransparency=.05
		animate(beam,.18,{BackgroundTransparency=1})
	end
	fx.sparks.Color=ColorSequence.new(white,color)
	fx.sparks:Emit(feel.sparks)
	fx.ring.Color=ColorSequence.new(white,color)
	fx.ring.Size=NumberSequence.new(.8,power and 14 or effect.heavy and 8 or 4.3)
	fx.ring:Emit(1)
	fx.flash:Emit(power and 3 or 1)
	if feel.oil then fx.oil:Emit(feel.oil) end
	if feel.smoke then fx.smoke:Emit(feel.smoke) end
	fx.light.Color=color
	fx.light.Brightness=power and 7 or 3.5
	animate(fx.light,.16,{Brightness=0})
end

local function update(s,data)
	local prev=s.state
	if s.match and data.match~=s.match then return end
	if prev and prev.seq and data.seq and data.seq<=prev.seq then return end
	s.state=data
	if not prev or prev.phase~=data.phase then
		s.resetInput()
		s.change=data.riseAt and data.riseAt-Config.Combat.fallTime or data.at
		s.emotes.Visible=false
		if s.watching and not prev then s.pos={data.a.pos,data.b.pos} end
		s.beat=0
		s.freezeAt=nil
		s.bell=data.phase=="Fight" and not (s.watching and not prev) and (not prev or prev.phase~="Ultimate")
		if data.phase=="End" then
			s.tapAt=nil
			sound(s,"impact_explosion_03.mp3",.29,.75)
			s.trauma,s.damp=.65,1.6
		elseif s.bell then
			sound(s,"volume_slider.ogg",.63,1.7)
		elseif prev and prev.phase=="Ultimate" then
			s.blast=data.at
		end
	end
	if data.final and prev and prev.phase=="End" and not prev.final then
		sound(s,"impact_explosion_03.mp3",.32,.68)
	end
	local a,b=data.a,data.b
	if s.side==2 then a,b=b,a end
	s.score.Text=a.wins.." - "..b.wins
	local q=s.keyById.Special
	local meter=math.floor(a.meter or 0)
	if meter>=100 and (s.meter or 0)<100 then
		sound(s,"volume_slider.ogg",.5,1.98)
		visual.weld(q.btn,U(.5,0,.5,0),amber,.87)
		visual.glint(q.btn,amber)
	end
	s.meter=meter
	q.title.Text=meter>=100 and q.hint or meter.."%"
	q.title.TextColor3=meter>=100 and gold or white
	for j,seg in s.arc do seg.Visible=j<=.6*meter end
	for i,f in {data.a,data.b} do
		local old=prev and (i==1 and prev.a or prev.b)
		local board,stats=s.boards[i],s.info[i].stats
		local life=math.clamp(f.hp/stats.hp,0,1)
		if board.hp~=life then
			if board.hp and life<board.hp then
				-- A vida do jogador parte do centro e se estende para a esquerda.
				local mine=i==s.side
				local position=U(mine and 1-life or life,0,.5,0)
				visual.weld(board.life.Parent,position,mine and life>=.25 and aqua or red,
					math.clamp((board.hp-life)*4,.45,1.05))
			end
			board.hp=life
			animate(board.life,.09,{Size=U(life,0,1,0)})
			animate(board.delayed,.42,{Size=U(math.min(1,life+(f.recover or 0)/stats.hp),0,1,0)})
		end
		animate(board.energy,.08,{Size=U(f.energy/stats.energy,0,1,0)})
		drawShield(board.shield,f)
		-- Só anuncia quando o efeito começa. O contorno do robô mostra o restante.
		if old and f.burn and not old.burn then notice(s,i,"QUEIMANDO!",C("FF6A2B")) end
		if old and f.slow and not old.slow then notice(s,i,"CONGELANDO!",C("9FE8FF")) end
		if not old or old.start~=f.start or old.action~=f.action then
			if f.action=="Exhausted" then notice(s,i,"VIGOR QUEIMADO!",cyan)
			elseif f.action=="Dodge" then
				local fx=s.fx[i]
				fx.point.WorldCFrame=CFrame.new(center+f.pos+V(0,1.5,0))
				fx.smoke:Emit(6)
				sound(s,"action_jump.mp3",.20,1.64)
			elseif f.aim then
				sound(s,"action_jump.mp3",.17,f.action=="Left" and 1.75 or 1.08)
			end
		end
	end
	for _,effect in data.effects or {} do impact(s,effect) end
end

local function ropes(s)
	s.rails={}
	for j=0,7 do
		local base=CFrame.new(center)*CFrame.Angles(0,j*math.pi/4,0)
		local normal=base.LookVector
		for k=1,3 do
			local rail=make("Part",s.bots,{Name="Corda",Transparency=.14,Anchored=true,CanCollide=false,CanTouch=false,
				CanQuery=false,CastShadow=false,Material=Enum.Material.Neon,Size=V(10.12*Config.Ring.scale,.105,.105),
				Color=k==3 and C("FF2347") or k==2 and C("B6C6E4") or C("2A63FF"),
				CFrame=base*CFrame.new(0,k*1.24,-12.14*Config.Ring.scale)})
			s.rails[rail]=normal
		end
	end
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
		local speed=Ring.speed(s.info[i].stats,f.action,f.slow and t<f.slowUntil and f.slow)
		local target=f.pos
		if data.phase=="End" and f.hp<=0 then
			-- Recolhe o corpo do limite das cordas durante a queda.
			local back=(f.pos-(i==1 and data.b or data.a).pos).Unit*2.6
			local down=math.clamp((t-f.start)*1.7,0,1)
			if f.rising then down*=1-math.clamp((t-f.rising)/Config.Combat.riseTime,0,1) end
			target=f.pos:Lerp(Ring.clamp(f.pos+back)-back,down)
		end
		local p=previous[i]
		if fight then
			local input=i==mine and not s.watching and dir or f.dir
			local lead=i==mine and not s.watching and math.min(.22,age*1.6) or age
			target=Ring.walk(target,(i==1 and data.b or data.a).pos,input*speed*lead+Ring.burst(f,data.at,data.at+age))
			if i==mine and not s.watching then p=Ring.walk(p,s.pos[other],input*speed*math.min(.06,dt)) end
		end
		local response=f.action=="Dodge" and 30 or (i==mine and not s.watching and 13 or 22)
		local alpha=1-math.exp(-response*dt)
		if data.phase=="Count" or (target-p).Magnitude>7 then alpha=1 end
		s.pos[i]=Ring.clamp(p:Lerp(target,alpha))
	end
	if fight then
		local diff=s.pos[2]-s.pos[1]
		if diff.Magnitude<.01 then s.pos[1],s.pos[2]=data.a.pos,data.b.pos
		elseif diff.Magnitude<Config.Ring.separation then
			local offset=diff.Unit*((Config.Ring.separation-diff.Magnitude)*.5)
			s.pos[1],s.pos[2]=Ring.clamp(s.pos[1]-offset),Ring.clamp(s.pos[2]+offset)
		end
	end
	for i=1,2 do
		local f=i==1 and data.a or data.b
		local p=s.pos[i]
		local facing=f.aim or (s.pos[3-i]-p).Unit
		local gait=s.gait[i]
		if gait.look and gait.look:Dot(facing)>.15 then
			facing=gait.look:Lerp(facing,1-math.exp(-dt*31)).Unit
		end
		gait.look=facing
		local root=CFrame.lookAt(center+p,center+p+facing)
		s.models[i].PrimaryPart.CFrame=root
		local delta=p-previous[i]
		if f.action=="Dodge" and f.burst then
			gait.slip=root:VectorToObjectSpace(f.burst.Unit).X
		end
		local length=delta.Magnitude
		local strength=fight and math.min(1,length/math.max(.001,dt*5)) or 0
		gait.weight+=(strength-gait.weight)*(1-math.exp(-dt*17))
		if length>.001 then
			gait.phase+=math.min(18*dt,length)*math.pi/1.85
			local travel=root:VectorToObjectSpace(delta.Unit)
			gait.dir=gait.dir:Lerp(travel,1-math.exp(-dt*23))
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
	local elapsed=math.max(0,t-s.change)
	local ending=data.phase=="End"
	local movie=data.phase=="Ultimate"
	local remaining=math.max(0,data.untilTime-t)
	-- A contagem pode terminar muito depois da queda. O prazo final é
	-- comum aos lutadores e a quem começou a assistir no meio da luta.
	local victory
	if ending and data.final and data.winner then
		local duration=Config.Combat.finish-Config.Combat.fallTime
		if remaining<=duration then victory=1-remaining/duration end
	end
	if movie then elapsed=Config.Combat.movie-remaining
	elseif data.phase=="Count" then elapsed=math.max(0,Config.Entrance.countdown-remaining) end
	local vt=View.clock(s,t)
	s.top.Visible=not movie
	s.pad.Visible=not s.watching and data.phase=="Fight"
	if s.stick then
		s.stick.Visible,s.touch.Visible=s.pad.Visible,s.pad.Visible
	end
	CombatHUD.recovery(s,data,t,sound)
	if s.display and s.display.Parent then s.display.Text=movie and coreOf(s,data.movie).ultimate or s.score.Text end
	local word=""
	local beat=elapsed
	if data.phase=="Count" then
		word=tostring(math.ceil(remaining))
		beat=math.ceil(remaining)-remaining
	elseif ending then
		word,beat=Config.knockdownCount(data,s.side,s.watching,t)
		if word==data.decision then beat=elapsed end
	elseif s.bell and elapsed<.73 then word="FIGHT!" end
	s.title.Text=word
	s.title.Visible=word~="" and not victory
	s.pop.Scale=s.reduced and 1 or 1+.29*math.exp(-13*beat)
	if word~="" and s.lastWord~=word and tonumber(word) then sound(s,"volume_slider.ogg",.38,1.25) end
	s.lastWord=word
	for _,key in s.keys do
		local held=key.held or clockNow-key.flash<.13
		key.btn.BackgroundColor3=held and key.tint or ink
		if key.shell then key.shell.ImageColor3=key.btn.BackgroundColor3 end
	end
	local whiteFlash=math.max(0,1-(t-(s.blast or -10))/.37)
	local strike,part,count
	if movie then
		strike,part,count=View.flurry(elapsed)
		if count and count>s.beat then
			s.beat=count
			impact(s,{target=3-data.movie,result="Hit",hand=count%2==1 and "Left" or "Right",flurry=true})
		end
		whiteFlash=math.max(0,1-elapsed/.32,1-math.abs(elapsed-1.4)/.16,1-math.abs(elapsed-6.5)/.18,1-remaining/.18)
	end
	s.whiteout.BackgroundTransparency=1-math.clamp(whiteFlash,0,s.reduced and .08 or .56)
	for i,f in {data.a,data.b} do
		local action=f.action
		local progress=math.clamp((vt-f.start)/math.max(.01,(f.motion or f.finish)-f.start),0,1)
		if movie then
			if i==data.movie then action,progress=strike,part
			else action,progress="Hit",.2+.08*math.sin(elapsed*31) end
		elseif victory and data.winner==i then
			action,progress="Victory",victory
		elseif data.phase=="Fight" and action=="Idle" and f.emote then
			local age=vt-f.emoteAt
			if age>=0 and age<Config.EmoteDuration then
				action,progress=Config.Emotes[f.emote].action,age/Config.EmoteDuration
			end
		elseif action=="Left" then action=f.hand or action
		elseif action=="Right" then action="Cross"
		elseif action=="Block" then progress=.5
		elseif action=="KO" and f.rising then
			local u=math.clamp((t-f.rising)/Config.Combat.riseTime,0,1)
			progress=1-u*u*(3-2*u)
		end
		local gait=s.gait[i]
		-- A mesma reação é visível no chão, do outro canto e na transmissão.
		local restart=action=="KO" and not data.final and f.recovery or 0
		gait.restart=restart+((gait.restart or 0)-restart)*math.exp(-dt*10)
		local brace=action=="Block" and 1 or 0
		gait.brace=brace+((gait.brace or 0)-brace)*math.exp(-dt*(brace==1 and 31 or 22))
		-- O contra-ataque pode começar antes do fim visual da esquiva perfeita.
		-- Dissipa a inclinação restante enquanto o braço já prepara o próximo soco.
		gait.evade=(gait.evade or 0)*math.exp(-dt*22)
		if action=="Dodge" then
			local u=math.clamp((progress-.39)/.61,0,1)
			local v=math.min(1,progress/.31)
			gait.evade=v*v*(3-2*v)*(1-u*u*(3-2*u))
		end
		Robot.pose(s.models[i],action,progress,vt,clockNow-s.hit[i],gait)
		animateHands(s.hands[i],action=="Cross" and "Right" or action:gsub("Skill$",""),progress)
		local glow=s.glows[i]
		local wind=i~=s.side and f.aim and progress<(action=="Special" and .60 or .5)
		local aura=movie and i==data.movie
		local flash=clockNow<s.flash[i]
		glow.Enabled=true
		glow.FillTransparency=flash and .54 or action=="Dodge" and .68 or (wind or aura) and .79 or 1
		glow.FillColor=flash and s.flashColor[i] or wind and C("FF102A") or aura and violet or cyan
		local tint=aura and C(coreOf(s,i).color) or f.burn and C("FF6A2B") or f.slow and C("9FE8FF")
		glow.OutlineTransparency=(flash or aura or wind or tint) and .18 or .68
		glow.OutlineColor=tint or flash and glow.FillColor or i==s.side and cyan or C("FF5861")
	end
	-- Avatares que surgirem no meio da luta também ficam ocultos.
	if clockNow - (s.avatarCheck or 0) > 1 then
		s.avatarCheck = clockNow
		hideAvatars(s)
	elseif s.avatars then
		for obj in pairs(s.avatars) do obj.LocalTransparencyModifier = 1 end
	end
	if s.show then Entrada.reveal(s,data.phase=="Count" and s.presenting and elapsed or 1) end
	s.red=math.max(0,s.red-dt*1.7)
	for _,edge in s.vignette do edge.BackgroundTransparency=1-math.max(ending and .48 or 0,s.red) end
	local view,focus,fov=View.shot(s,center,viewport,dt,elapsed,victory)
	for rail,normal in s.rails do
		local distance=(view.Position-center):Dot(normal)/Config.Ring.scale
		local fade=math.clamp((distance-10.8)/2.4,0,1)
		local target=.14+.38*fade*fade*(3-2*fade)
		rail.Transparency=target+(rail.Transparency-target)*math.exp(-22*dt)
	end
	-- Tremor por trauma²: deslocamento e rotação no espaço da câmera, amortecidos por golpe.
	s.trauma = math.max(0, s.trauma - s.damp * dt)
	local shake = s.reduced and 0 or s.trauma * s.trauma
	local noise = clockNow * 31
	local jolt = CFrame.new(math.noise(noise, 1.3) * .9 * shake, math.noise(noise, 2.7) * .7 * shake, 0)
		* CFrame.Angles(0, 0, math.noise(noise, 4.1) * math.rad(5) * shake)
	s.kick *= math.exp(-10 * dt)
	cam.FieldOfView = fov + (s.reduced and 0 or s.kick)
	cam.CFrame = view * jolt
	cam.Focus = CFrame.new(focus)
	s.depth.FocusDistance=(view.Position-focus).Magnitude
end

local function start(packet)
	local s = open()
	s.match,s.watching=packet.match,packet.watching
	s.info, s.side, s.pvp = { packet.a, packet.b }, packet.side, packet.pvp
	s.mode = packet.mode or (packet.pvp and "Ranked" or "Campaign")
	s.lado = { packet.side == 1 and -1 or 1, packet.side == 1 and 1 or -1 }
	s.pos={Ring.origin(1),Ring.origin(2)}
	s.gait={{phase=0,weight=0,dir=Vector3.zero,continuous=true},{phase=0,weight=0,dir=Vector3.zero,continuous=true}}
	s.models, s.ropes, s.hit, s.hands, s.glows = {}, {}, {-10, -10}, {}, {}
	s.vents={}
	s.trauma, s.damp, s.kick = 0, 2, 0
	s.flash, s.flashColor = {0, 0}, {paper, paper}
	s.camera = PlayerCamera.begin()
	s.depth=make("DepthOfFieldEffect",workspace.CurrentCamera,{Name="FocoNoRingue",FarIntensity=.45,
		NearIntensity=0,FocusDistance=15,InFocusRadius=10})
	local world = workspace:FindFirstChild("SteelWorld")
	if world then
		local arena = world:FindFirstChild("Arena") or world
		for _, obj in ipairs(arena:GetDescendants()) do
			if obj:IsA("ParticleEmitter") and obj.Name=="Partida" and obj.Parent.Name=="Vapor" then
				table.insert(s.vents,obj)
			elseif obj:IsA("BasePart") and (obj:GetAttribute("FrontRope") or
				((obj.Name=="Guarda" or obj.Name=="Escudo laminado" or obj.Name=="Trava de impacto" or obj.Name=="Alerta")
				and (obj.Position-center).Magnitude<15*Config.Ring.scale)) then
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
		s.hands[i] = gauntlets(s.models[i], violet)
		-- Lampejo branco de 80 ms no robô atingido.
		s.glows[i] = make("Highlight", s.models[i], { Enabled = false, FillColor = paper,
			FillTransparency = 1, OutlineTransparency = .26, OutlineColor = i==s.side and aqua or amber, DepthMode = Enum.HighlightDepthMode.Occluded })
	end
	ropes(s)
	effects(s)
	hideAvatars(s)
	ambiance(true)
	scenery(packet.theme)
	drawCinema(s)
	drawHUD(s)
	drawIntro(s)
	layout(s,s.hud.AbsoluteSize)
	s.render = Run.RenderStepped:Connect(function(dt) render(s, dt) end)
end

-- Convite de duelo direto. Fica no alto da tela, fora do caminho dos controles.
local invite
local function dismiss()
	if invite then invite:Destroy() end
	invite=nil
end
local function offer(packet)
	dismiss()
	local width=gui.AbsoluteSize.X
	local box=W.frame(gui,0,0,440,132,W.ink,9)
	invite=box
	box.Name="Convite"
	box.AnchorPoint=Vector2.new(.5,0)
	box.Position=U(.5,0,0,66)
	box.ZIndex=20
	W.make("UIScale",box,{Scale=math.clamp((width-20)/440,.7,1)})
	W.plate(box,W.hot)
	W.label(box,packet.name.." desafiou você!",14,8,412,30,22,W.paper,W.black,true)
	local left=W.label(box,"Duelo amistoso, sem pontos.",14,38,412,22,16,W.dim,W.bold,true)
	local function answer(action)
		if invite~=box then return end
		dismiss()
		remote:FireServer("Fight",action,packet.from)
	end
	W.button(box,"RECUSAR",14,68,200,56,W.steel,function() answer("Decline") end).Name="Recusar"
	W.button(box,"ACEITAR",226,68,200,56,W.hot,function() answer("Accept") end).Name="Aceitar"
	task.spawn(function()
		while invite==box and box.Parent do
			local remaining=math.ceil(packet.untilAt-now())
			if remaining<=0 then dismiss() return end
			left.Text="Duelo amistoso, sem pontos.   "..remaining.." s"
			task.wait(.5)
		end
	end)
end

function Battle.receive(packet)
	local s = session
	if packet.kind == "Invite" then
		if not s then offer(packet) end
		return
	end
	if packet.kind == "Start" or packet.kind == "Queue" then dismiss() end
	if packet.kind == "Exit" then
		close()
	elseif packet.kind == "Queue" then
		s = open()
		s.transfer=packet.transfer
		local _, card = modal(s, packet.mode=="Casual" and "CASUAL    /    SEM PONTOS" or "PVP    /    1 × 1", packet.transfer and "ENTRANDO NA ARENA" or "BUSCANDO DUELO", aqua)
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
