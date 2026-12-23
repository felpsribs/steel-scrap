-- Controles da arena. Arte e movimento compartilhados com o kit UiLook da oficina.
local W=require(script.Parent:WaitForChild("Widgets"))
local C=require(game:GetService("ReplicatedStorage"):WaitForChild("Steel"):WaitForChild("Config"))
local Input=game:GetService("UserInputService")
local fx,F,L=W.fx,W.frame,W.label
local V,U,P=Vector2.new,UDim2.new,UDim2.fromOffset
local mid=V(.5,.5)
local H=Color3.fromHex
local HUD={}

local function hit(parent,name,x,y,w,h,callback)
	local b=W.hit(parent,callback,x,y,w,h)
	b.Name,b.Selectable=name,false
	return b
end

local function plate(parent,name,x,y,w,h,base,accent,callback)
	local b=hit(parent,name,x,y,w,h,callback)
	local shell=fx.key(b,base,accent,h)
	local function light(on)
		local color=on and base:Lerp(accent,.25) or base
		if shell then shell.ImageColor3=color else b.BackgroundColor3=color end
	end
	b.MouseEnter:Connect(function() light(true) fx.glint(b,accent) end)
	b.MouseLeave:Connect(function() light(false) end)
	return b
end

function HUD.exit(s,leave)
	local b=plate(s.hud,"Sair",0,0,104,44,H("481C2A"),W.red,leave)
	b.AnchorPoint=V(.5,0)
	-- Porta e seta, desenhadas em escala nativa para preservar o contorno.
	local icon=F(b,15,12,19,18)
	F(icon,0,0,3,18,W.paper,1)
	for _,y in {0,15} do F(icon,1,y,9,3,W.paper,1) end
	F(icon,6,8,13,3,W.red,1)
	for _,side in {-1,1} do F(icon,12,8+side*2.5,9,3,W.red,1).Rotation=-side*45 end
	L(b,"SAIR",37,5,54,32,17,W.paper,W.black,true)
	s.exit=b
end

-- Quatro recortes do mesmo disco. Cada setor recebe seu próprio alvo de toque.
local function sector(dial,id,pose,icon,selectPose,highlight)
	local left,top=id==1 or id==4,id<=2
	local x,y=left and 0 or 182,top and 0 or 182
	local b=hit(dial,"Emote"..id,x,y,178,178,function() selectPose(id) end)
	b.ClipsDescendants=true
	local arc=F(b,-x,-y,360,360,W.steel,180)
	W.shade(arc,H("F6FCFF"),H("839BC8"))
	local cx,cy=left and 103 or 75,top and 100 or 78
	local halo=fx.sprite(b,"glow",P(cx,cy-11),P(128,118),W.ice,.76)
	local art=W.icon(b,icon,cx-31,cy-43,62)
	local size=W.make("UIScale",art,{Scale=1})
	art.AnchorPoint,art.Position=mid,P(cx,cy-12)
	local title=L(b,pose.name,cx-63,cy+19,126,24,17,W.paper,W.bold,true)
	if Input.KeyboardEnabled then
		local holder=F(b,cx+(left and 38 or -60),cy-40,22,22,W.deep,5)
		L(holder,tostring(id),0,0,22,22,14,W.paper,W.code,true)
	end
	b.MouseEnter:Connect(function() highlight(id) end)
	return function(on)
		arc.BackgroundColor3=on and W.blue or W.steel
		title.TextColor3=on and H("FFF3B0") or W.paper
		halo.ImageTransparency=on and .25 or .84
		size.Scale=on and fx.motion() and 1.1 or 1
	end
end

function HUD.wheel(s,remote)
	local pad=Input.GamepadEnabled and not Input.KeyboardEnabled
	local shortcut=pad and "↑" or Input.KeyboardEnabled and "X" or nil
	local menu=hit(s.hud,"RodaEmotes",0,0,0,0,function() s.emotes.Visible=false end)
	menu.Visible,menu.Size,menu.ZIndex=false,U(1,0,1,0),9
	menu.BackgroundTransparency,menu.BackgroundColor3=.46,W.deep
	s.emotes=menu
	local dial=F(menu,0,0,360,360,W.deep,180)
	dial.Name,dial.AnchorPoint,dial.Position="Disco",mid,U(.5,0,.5,0)
	s.dialScale=W.make("UIScale",dial,{Scale=1})
	local pulse=F(dial,0,0,360,360)
	pulse.AnchorPoint,pulse.Position=mid,U(.5,0,.5,0)
	local pop=W.make("UIScale",pulse,{Scale=1})
	W.line(dial,W.ice,3)
	fx.sprite(dial,"hoop",P(180,180),P(404,404),W.ice,.54,0)
	local choices={}
	local function focus(id)
		if not choices[id] then return end
		s.choice=id
		for i,paint in choices do paint(i==id) end
	end
	function s.chooseEmote(id)
		if not menu.Visible or not choices[id] then return end
		menu.Visible=false
		if s.watching or s.confirm or not s.state or s.state.phase~="Fight" then return end
		remote:FireServer("Fight","Emote",{match=s.state.match,round=s.state.round,id=id})
	end
	function s.highlightEmote(delta)
		focus(((s.choice or 1)-1+delta)%#choices+1)
	end
	function s.toggleEmotes()
		if s.watching or s.confirm or not s.state or s.state.phase~="Fight" then return end
		if menu.Visible then menu.Visible=false return end
		s.resetInput()
		menu.Visible=true
		focus(s.choice or 1)
		if fx.motion() then
			pop.Scale=.88
			W.animate(pop,.14,{Scale=1})
		end
	end
	local icons={"Helmet","Fist","Core","Duel"}
	for i,pose in ipairs(C.Emotes) do
		choices[i]=sector(pulse,i,pose,icons[i],s.chooseEmote,focus)
	end
	local hub=hit(pulse,"FecharRoda",137,137,86,86,s.toggleEmotes)
	hub.ZIndex=3
	hub.BackgroundColor3,hub.BackgroundTransparency=W.deep,0
	W.make("UICorner",hub,{CornerRadius=UDim.new(.5,0)})
	W.line(hub,W.hot,2)
	fx.spin(fx.sprite(hub,"cog",P(43,43),P(80,80),W.hot,.71),-14)
	L(hub,"×",15,12,56,56,40,W.paper,W.black,true)
	local trigger=plate(s.pad,"AbrirEmotes",-11,75,128,44,H("123952"),W.ice,s.toggleEmotes)
	if shortcut then
		local cap=F(trigger,10,8,28,28,W.ice,6)
		L(cap,shortcut,0,0,28,28,18,W.deep,W.black,true)
	else
		fx.sprite(trigger,"hoop",P(24,22),P(32,32),W.ice)
	end
	L(trigger,"EMOTES",40,4,78,36,16,W.paper,W.black,true)
end

function HUD.makeRecovery(s)
	local card=hit(s.hud,"Levantar",0,0,448,134,s.tryRise)
	card.AnchorPoint,card.Position,card.Visible=V(.5,1),U(.5,0,1,-16),false
	card.BackgroundColor3,card.BackgroundTransparency=W.deep,.04
	W.plate(card,W.ice)
	local scale=W.make("UIScale",card,{Scale=1})
	local pad=Input.GamepadEnabled and not Input.KeyboardEnabled
	local key=Input.TouchEnabled and "TOQUE" or pad and "A" or "ESPAÇO"
	local gear=fx.sprite(card,"cog",P(69,68),P(110,110),W.ice,.67)
	local ring=fx.sprite(card,"hoop",P(69,68),P(101,101),W.ice,.24)
	local cap=F(card,0,0,100,50)
	cap.AnchorPoint,cap.Position=mid,P(69,68)
	fx.key(cap,W.ice,W.paper,50)
	local prompt=L(cap,key,5,3,90,42,pad and 26 or 18,W.deep,W.black,true)
	L(card,"LEVANTAR",138,13,172,32,25,W.paper,W.black)
	local timer=L(card,"",304,12,120,33,26,W.hot,W.black)
	timer.TextXAlignment=Enum.TextXAlignment.Right
	local timeTrack=F(card,139,48,284,4,W.metal,2)
	local timeLeft=F(timeTrack,0,0,284,4,W.hot,2)
	timeLeft.Name="TempoRestante"
	local track=F(card,138,64,286,25,W.deep,4)
	W.line(track,W.edge,1)
	local fill=F(track,0,0,0,25,W.ice,3)
	fill.Name="Energia"
	W.shade(fill,H("FFFFFF"),H("669CBE"))
	for i=1,9 do F(track,math.floor(i*28.6)-1,0,3,25,W.deep).Rotation=10 end
	local hint=L(card,"",138,95,286,25,17,W.dim,W.bold,true)
	s.recovery={card=card,scale=scale,gear=gear,ring=ring,cap=cap,prompt=prompt,key=key,
		timer=timer,timeLeft=timeLeft,track=track,fill=fill,hint=hint}
end

function HUD.layout(s,size,bottom)
	s.exit.Position=U(.5,0,0,bottom+6)
	s.dialScale.Scale=math.clamp((math.min(size.X,size.Y)-28)/360,.4,1.1)
	s.title.Position=U(.5,0,0,math.max(size.Y*.4,bottom+56+size.Y*.12))
	s.recovery.scale.Scale=math.clamp(math.min((size.X-22)/448,(size.Y-bottom-72)/134),.5,1.13)
end

function HUD.recovery(s,data,t,sound)
	local ui=s.recovery
	local mine=s.side==1 and data.a or data.b
	local active=data.phase=="End" and not data.final and data.riseAt and t>=data.riseAt
	ui.card.Visible=active and not s.watching and mine.recovery~=nil and not s.done or false
	if not ui.card.Visible then return end
	local seconds=math.max(0,data.untilTime-t)
	local up=mine.rising~=nil
	local urgent=seconds<=3 and not up
	local accent=up and W.green or W.ice
	local remaining=math.clamp(seconds/(data.untilTime-data.riseAt),0,1)
	local progress=math.clamp(mine.recovery,0,1)
	local motion=fx.motion()
	if ui.round~=data.round then
		ui.round,ui.progress=data.round,0
		ui.fill.Size=P(0,25)
		ui.gear.Rotation=0
		ui.nextSpark,ui.nextSound=0,0
		fx.glint(ui.cap,W.ice)
	end
	if ui.progress~=progress then
		-- A barra só avança após confirmação do servidor.
		ui.progress=progress
		local goal={Size=U(progress,0,1,0)}
		if motion then W.animate(ui.fill,.07,goal) else ui.fill.Size=goal.Size end
		if up or t>=ui.nextSound then
			sound(s,"volume_slider.ogg",up and .32 or .12,up and 1.94 or .8+.86*progress)
			ui.nextSound=t+.095
		end
		if up or t>=ui.nextSpark then
			fx.weld(ui.track,U(progress,0,.5,0),accent,up and .95 or .42)
			ui.nextSpark=t+.24
		end
	end
	local age=math.max(0,t-(s.tapAt or -10))
	local press=math.exp(-17*age)
	local beat=urgent and .5+.5*math.cos(seconds*12) or 0
	ui.gear.Rotation=motion and 180*progress or 0
	ui.ring.ImageColor3,ui.fill.BackgroundColor3=accent,accent
	ui.ring.ImageTransparency=.45-.45*press
	ui.cap.Position=P(69,68+(motion and 6*press or 0))
	ui.prompt.TextColor3=press>.4 and W.blue or W.deep
	ui.prompt.Text=up and "OK" or ui.key
	ui.timer.Text=up and "DE PÉ!" or string.format("%.1f s",math.ceil(seconds*10)/10)
	ui.timer.TextColor3=up and W.green or urgent and W.red or W.hot
	ui.timeLeft.BackgroundColor3=ui.timer.TextColor3
	ui.timeLeft.Size=U(remaining,0,1,0)
	ui.hint.Text=up and "SISTEMA ONLINE" or urgent and "ÚLTIMA CHANCE!" or
		(progress+.12<1-remaining and "MAIS RÁPIDO!") or
		(Input.TouchEnabled and "TOQUE RAPIDAMENTE" or "APERTE RAPIDAMENTE")
	ui.hint.TextColor3=up and W.green or urgent and W.red:Lerp(W.paper,motion and .45*beat or 0) or W.paper
end
return HUD
