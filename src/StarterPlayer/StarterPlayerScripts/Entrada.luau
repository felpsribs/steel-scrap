-- Os tapetes dos boxes terminam antes da grade do ringue.
-- Cada cliente vê o próprio box azul primeiro, qualquer que seja o lado no servidor.
local E = {}
local V = Vector3.new
local function ease(t)
	t = math.clamp(t,0,1)
	return t*t*(3-2*t)
end

function E.sample(timing, side, remaining)
	local length = timing.walk+timing.pose
	local time = math.clamp(2*length-remaining,0,2*length)
	local first = time < length
	local localTime = first and time or time-length
	local walk = math.min(localTime/timing.walk,1)
	local pose = math.max(0,(localTime-timing.walk)/timing.pose)
	return first and side or 3-side, walk, pose, localTime
end

-- O relógio da partida dirige a luz, as faixas e a câmera, mesmo se o
-- espectador chegar no meio do segundo desfile.
local function stage(s,camera,origin,front,side,color,walk,pose,t,lead,length)
	local show=s.show
	if not show then return end
	local motion=not s.reduced
	local enter=ease((t+lead)/.31)
	local out=ease((t-length+.18)/.15)
	local reveal=math.clamp((t+.02)/.25,0,1)
	local light=ease((walk-.16)/.35)
	local accent=math.sin(math.pi*ease(pose/.54))
	local shade=math.max(1-enter,out)
	show.cover.BackgroundTransparency=1-shade
	show.streak.ImageColor3=color
	show.streak.ImageTransparency=motion and (1-.7*shade) or 1
	show.streak.Position=UDim2.fromScale(out>0 and out*.5 or .5+.5*enter,.5)
	local face=origin+Vector3.new(0,5,0)
	local sweep=motion and (1-2*light) or 0
	show.key.CFrame=CFrame.lookAt(face+front*5+side*(2.6+sweep*2)+V(0,5,0),face)
	show.rim.CFrame=CFrame.lookAt(face-front*3.1-side*3.5+V(0,3.1,0),face)
	show.key.Light.Brightness=(1.2+1.75*light+.85*accent)*enter
	show.rim.Light.Brightness=2.8+1.7*(1-light)+1.55*accent
	show.rim.Light.Color=color
	s.depth.FocusDistance=(camera.CFrame.Position-camera.Focus.Position).Magnitude
	s.depth.InFocusRadius=5.6-1.2*ease(pose)
	s.depth.FarIntensity=.48+.1*ease(pose)
	-- Entrada de ficha de 250 ms e saída de 180 ms (RoDesigner Motion).
	local u=reveal-1
	show.scale.Scale=motion and 1+.1*(2.7*u^3+1.7*u^2)-.06*out or 1
	local slide=motion and 1-ease(reveal)+ease((t-length+.23)/.18) or 0
	s.plate.Position=UDim2.new(.045-.46*slide,-20*slide,.88,0)
	if walk>=.38 and not show.vented then
		show.vented=true
		if motion then
			for _,vent in show.vents do
				if (vent.Parent.Position.X-1200)*front.X<0 then vent:Emit(5) end
			end
		end
	end
	if pose>=.12 and not show.lit then
		show.lit=true
		show.glint(s.caption,color)
	end
end

function E.apply(s, camera, remaining, clock, Robot, config)
	local idx,walk,pose,t = E.sample(config.Entrance,s.side,remaining)
	local sign = s.lado[idx]
	local who = s.info[idx]
	local origin = V(1200+sign*(29*config.Ring.scale-Robot.walkDistance(walk)),.093*config.Ring.scale,0)
	local front = V(-sign,0,0)
	local model = s.models[idx]
	model.PrimaryPart.CFrame = CFrame.lookAt(origin,origin+front)
	if walk < 1 then
		Robot.pose(model,"Walk",walk,clock)
	else
		Robot.entrance(model,config.Poses,who.pose,pose,clock)
	end

	-- Começa no nível da passarela, abre para a passada e acompanha o
	-- ombro externo até a pose. A câmera fica do lado interno do portão.
	local timing=config.Entrance
	local length=timing.walk+timing.pose
	local lead=math.max(0,remaining-2*length)
	local localTime=t-lead
	local side=front:Cross(Vector3.yAxis)
	local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
	local narrow=math.clamp(1.22-aspect,0,.85)
	local follow=ease(walk)
	local arc=ease(pose)
	local angle=math.rad(27-31*follow+35*arc)
	local radius=9.8-1.4*follow-1.1*arc+3*narrow
	local high=2.12+1.25*follow-.55*arc
	local focus=origin+V(0,4.03+.34*follow+1.09*arc,0)
	local fov=66-5*arc+18*narrow
	if s.reduced then
		angle,radius,high,fov=.24,9.5+3*narrow,4,66+18*narrow
		focus=origin+V(0,4.3,0)
	end
	local action=config.Poses[config.poseId(who.pose)].action
	if action=="Salute" then
		local lift=ease((pose-.15)/.32)
		radius+=1.25*lift
		focus+=V(0,.85*lift,0)
	elseif action=="Overdrive" then
		radius+=.65*ease((pose-.25)/.34)
	end
	-- Na vertical, conserva espaço para os dois punhos na pose Sobrecarga.
	local portrait=ease((.85-aspect)/.43)
	radius+=1.65*portrait
	fov+=portrait*17
	angle*=1-.56*portrait
	local eye=origin+(front*math.cos(angle)+side*math.sin(angle))*radius+V(0,high,0)
	camera.CFrame=CFrame.lookAt(eye,focus)
	camera.Focus=CFrame.new(focus)
	camera.FieldOfView=fov
	local color=idx==s.side and s.blue or s.rivalColor
	if idx ~= s.presenting then
		s.presenting = idx
		if s.show then s.show.vented,s.show.lit=false,false end
		s.nameplate.Text = who.name
		if s.watching then
			s.corner.Text = idx==1 and "01   /   AZUL" or "02   /   VERMELHO"
		else
			s.corner.Text = idx==s.side and "01   /   VOCÊ" or (s.pvp and "02   /   RIVAL" or "02   /   BOT")
		end
		s.corner.TextColor3 = color
		s.edge.BackgroundColor3 = s.corner.TextColor3
		s.caption.BackgroundColor3 = s.corner.TextColor3
	end
	s.gesture.Text = walk<1 and "ENTRADA" or config.Poses[config.poseId(who.pose)].name
	stage(s,camera,origin,front,side,color,walk,pose,localTime,idx==s.side and timing.lead or 0,length)
end

-- Abre as faixas sobre a primeira visão do ringue. Um salto de fase
-- (entrada tardia na luta) deve remover o efeito no mesmo quadro.
function E.reveal(s,elapsed)
	local show=s.show
	if not show then return end
	local k=ease(elapsed/.29)
	show.cover.BackgroundTransparency=k
	show.streak.ImageTransparency=1
	for _,bar in s.bars do
		bar.Size=UDim2.new(1,240,.073*(1-ease(elapsed/.58)),0)
		bar.Visible=elapsed<.58
	end
	if elapsed>=.58 then
		show.cover:Destroy()
		s.show=nil
	end
end

function E.finish(s, center)
	if not s.plate then return end
	if s.show then
		s.show.key:Destroy()
		s.show.rim:Destroy()
		s.depth.FarIntensity,s.depth.InFocusRadius=.45,10
	end
	s.plate:Destroy()
	s.plate = nil
	for i, model in ipairs(s.models) do
		model.PrimaryPart.CFrame = CFrame.lookAt(center+V(s.lado[i]*3.25,0,0),center)
	end
	s.hud.Visible = true
end
return E
