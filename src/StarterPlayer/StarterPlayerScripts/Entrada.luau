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

	-- A câmera recua com a passada e descreve um arco baixo durante a pose.
	-- O percurso acompanha os boxes e mantém o comprimento da passada.
	local arc = ease(pose)
	local eye = origin + front*(7.9-1.2*arc) + V(0,3.95-1.05*walk,3.5-2.9*walk+3.1*arc)
	local focus = origin + V(0,4.12+.61*arc,0)
	camera.CFrame = CFrame.lookAt(eye,focus)
	camera.Focus = CFrame.new(focus)
	local aspect = camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
	camera.FieldOfView = math.clamp(76-4*arc+math.max(0,1.22-aspect)*43,68,104)

	if idx ~= s.presenting then
		s.presenting = idx
		s.nameplate.Text = who.name
		if s.watching then
			s.corner.Text = idx==1 and "01   /   AZUL" or "02   /   VERMELHO"
		else
			s.corner.Text = idx==s.side and "01   /   VOCÊ" or (s.pvp and "02   /   RIVAL" or "02   /   BOT")
		end
		s.corner.TextColor3 = idx==s.side and s.blue or s.gold
		s.edge.BackgroundColor3 = s.corner.TextColor3
		s.caption.BackgroundColor3 = s.corner.TextColor3
	end
	s.gesture.Text = walk<1 and "ENTRADA" or config.Poses[config.poseId(who.pose)].name
	s.plate.Position = UDim2.new(.045,-70*(1-ease(t/.36)),.88,0)
end

function E.finish(s, center)
	if not s.plate then return end
	s.plate:Destroy()
	s.plate = nil
	for i, model in ipairs(s.models) do
		model.PrimaryPart.CFrame = CFrame.lookAt(center+V(s.lado[i]*3.25,0,0),center)
	end
	s.hud.Visible = true
end
return E
