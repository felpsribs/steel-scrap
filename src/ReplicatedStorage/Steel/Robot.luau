-- Steel Scrap | Boxeadores de Blender. Os quatro conjuntos de proporções
-- definem o movimento das juntas, independentemente do robô comprado.
local Robot = {}
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, max, min, exp = math.sin, math.max, math.min, math.exp
local M = Enum.Material
local steel, iron, dark = RGB(149,162,171), RGB(52,61,70), RGB(20,24,30)
local white = RGB(229,244,235)
local chassis = {
	-- Distância do ombro e do quadril ao eixo do corpo.
	{1.77,.72},{1.58,.62},{2.01,.82},{1.90,.78},
}
local pulse = {3.3,4.25,2.6,3.05}
-- Posições de base e ritmo próprios para cada carroceria. A aparência
-- não altera o alcance dos golpes, que continua igual para todos.
local guardWidth = {1.49,1.28,1.64,1.53}
local gloveScale = {1.06,.86,1.13,1.06}
local legScale = {1.02,.86,1.13,1.06}
local neck = {{1.50,-.30},{1.74,-.21},{1.56,-.24},{1.70,-.21}}
local crouch = {0,.12,.21,.03}
local stride = {.57,.74,.51,.65}
-- Cores de raridade iguais às da interface (Config.Rarities).
local rarity = {RGB(210,161,128),RGB(129,231,141),RGB(79,197,255),RGB(203,133,255),RGB(255,226,150)}
local REACH = 1.68+2.13
local rigs = setmetatable({}, { __mode = "k" })

-- Curvas de animação ---------------------------------------------------------
local function smooth(a,b,t)
	local u = math.clamp((t-a)/(b-a),0,1)
	return u*u*(3-2*u)
end
local function window(t,a,b,c,d)
	return smooth(a,b,t)*(1-smooth(c,d,t))
end
-- Sobe de 0 a 1 entre a e b com aceleração (chega rápido ao contato),
-- sustenta até c e recolhe com suavidade até 1.
local function strike(t,a,b,c)
	if t<=a then return 0 end
	if t<b then local u=(t-a)/(b-a) return u*u*(2.4-1.4*u) end
	if t<c then return 1 end
	return 1-smooth(c,1,t)
end
-- Pulso curto em forma de sino. Usado no excesso de rotação após o contato.
local function bump(t,a,b)
	local u = math.clamp((t-a)/(b-a),0,1)
	return sin(u*math.pi)^2
end
-- Entrada com leve excesso (back-out) para movimentos de peso.
local function backOut(u)
	u = math.clamp(u,0,1)-1
	return 1+2.2*u*u*u+1.2*u*u
end
-- Impulso de impacto: sobe em ~35 ms e decai amortecido.
local function impulse(h)
	return (1-exp(-h/.018))*exp(-h/.11)/.623
end

-- Solução analítica de dois segmentos. O vetor pole indica para onde
-- dobrar o cotovelo / joelho. Mantém os pés apoiados durante o balanço.
local function chain(a,b,pole,l1,l2)
	local dir = (b-a).Unit
	local span = math.clamp((b-a).Magnitude,math.abs(l1-l2)+.01,l1+l2-.01)
	local base = (l1*l1-l2*l2+span*span)/(2*span)
	local bend = pole - dir * dir:Dot(pole)
	if bend.Magnitude < .001 then bend = Vector3.xAxis end
	bend = bend.Unit
	return a+dir*base+bend*math.sqrt(max(0,l1*l1-base*base)), a+dir*span, bend
end
local function segment(a,b,reference)
	local up = (a-b).Unit
	-- Evita uma base degenerada no instante em que o braço fica horizontal.
	local axis = reference or Vector3.xAxis
	local back = axis:Cross(up)
	if back.Magnitude<.014 then back=Vector3.zAxis:Cross(up) end
	back=back.Unit
	return CFrame.fromMatrix(a,up:Cross(back),up,back)
end
local function drive(joint,parent,world)
	joint.C0 = parent:ToObjectSpace(world)
end
local Y90,Z90 = A(0,math.pi*.5,0),A(0,0,math.pi*.5)

-- Camisa e haste de um cilindro hidráulico presas a segmentos diferentes.
-- a e b são os mancais em coordenadas do modelo; o eixo acompanha a junta
-- e a sobreposição varia, então o pistão estende e comprime de verdade.
local function piston(set,frameA,frameB,a,b)
	if not set then return end
	local span = (b-a).Magnitude
	if span < .01 then return end
	local axis = (b-a)/span
	local up = math.abs(axis.Y)>.98 and Vector3.xAxis or Vector3.yAxis
	local cf = CFrame.lookAt(a,b,up)*Y90
	drive(set[1],frameA,cf*C(set[3]*.5,0,0))
	drive(set[2],frameB,cf*C(span-set[4]*.5,0,0))
end

-- t é a fase normalizada da ação. clock é contínuo para preservar o ritmo
-- da guarda entre ações. As poses só alteram os motores, sem recriar Parts.
-- A função é pura em relação a (action, t, clock, hitAge): congelar ou
-- desacelerar o relógio (hitstop, câmera lenta) congela a pose junto.
-- Quatro passadas em oito studs. Distância e apoio usam a mesma curva.
function Robot.walkDistance(t)
	t = math.clamp(t,0,1)
	return 8*(t-sin(2*math.pi*t)/(2*math.pi))
end

local function footfall(s, stance, t)
	local distance = Robot.walkDistance(t)
	local phase = distance/2
	local first = s==1 and 0 or 1
	local u,v = phase-first, phase-first-2
	-- Curto apoio duplo na troca de peso.
	u,v = (u-.045)/.91,(v-.045)/.91
	local lift = bump(u,0,1)+bump(v,0,1)
	local z = s*stance
	z += (-3-2*first-z)*smooth(0,1,u)
	z += (-8+s*stance+3+2*first)*smooth(0,1,v)
	return distance+z, lift
end

-- Mesmo gesto na oficina e no box. O trecho final sustenta a silhueta.
function Robot.entrance(model, poses, id, progress, clock)
	local pose = poses[id] or poses[1]
	Robot.pose(model,pose.action,progress,clock)
end

-- Na interrupção, conserva as metas da última pose visível e resolve de novo
-- os cotovelos e joelhos. Interpolar cada motor isolado soltaria os pés do chão.
local function beginBlend(gait,action,t,clock)
	if not gait or not gait.continuous then return end
	local pose=gait.pose
	if not pose then
		pose={current={},source={}}
		gait.pose=pose
	elseif pose.action~=action or (t<.15 and pose.progress>.8 and action~="KO") then
		for k,v in pose.current do pose.source[k]=v end
		pose.at=pose.clock
		pose.duration=if action=="Hit" or action=="Broken" then .046
			elseif action=="Idle" or action=="KO" then .105
			elseif action=="Dodge" then .056 else .078
	end
	pose.action,pose.progress,pose.clock=action,t,clock
	pose.mix=pose.at and smooth(0,pose.duration,clock-pose.at) or 1
	if action=="Left" or action=="Right" or action=="Cross" or action=="LeftSkill" or action=="RightSkill" then
		-- Até num pacote atrasado, a luva chega inteira no primeiro contato.
		pose.mix=max(pose.mix,smooth(.07,.265,t))
	end
	return pose
end

local function target(pose,key,goal)
	if not pose then return goal end
	if pose.mix<1 and pose.source[key] then goal=pose.source[key]:Lerp(goal,pose.mix) end
	pose.current[key]=goal
	return goal
end

-- Alvos em studs no espaço do robô. O quadril transfere o peso sem
-- deslocar as solas. As manoplas seguem arcos independentes do tronco.
local function key(t,hips,body,look,left,right,wrists)
	return {t=t,hips=hips,body=body,look=look,[1]=left,[2]=right,wrists=wrists}
end
-- body = inclinação, giro e balanço. look = ajuste do pescoço.
-- wrists = elevação esquerda/direita e abertura dos cotovelos.
local gestures={
	SteelGuard={
		-- Encosta as luvas, esquiva por baixo e fecha a guarda de lado.
		key(.16,V(0,-.19,.08),V(-.13,.07,0),V(-.16,0,0),V(-.87,5.71,-2.5),V(.87,5.71,-2.5),V(.24,.24,.26)),
		key(.29,V(0,-.12,0),V(-.08,0,0),V(-.08,0,0),V(-1.32,6.04,-2.3),V(1.32,6.04,-2.3),V(.53,.53,.13)),
		key(.46,V(-.4,-.38,-.1),V(-.21,-.29,.15),V(.04,.08,-.1),V(-1.83,5.87,-2.86),V(.6,6.06,-2.35),V(.43,.52,0)),
		key(.65,V(.18,-.12,-.05),V(-.09,-.46,-.06),V(-.08,.04,.04),V(-1.27,6.32,-3.35),V(1.21,6.67,-1.8),V(.32,.74,-.18)),
		key(.84,V(.06,-.17,0),V(-.1,-.39,-.04),V(-.12,.02,0),V(-1.24,6.11,-3.04),V(1.17,6.54,-1.85),V(.42,.68,-.15)),
	},
	Salute={
		-- Toque no peitoral, cotovelo para fora e punho acima da cabeça.
		key(.18,V(.14,-.21,.1),V(-.15,-.22,-.08),V(-.23,-.13,0),V(-2.23,4.45,-1.63),V(.58,5.44,-2.03),V(.2,.05,.3)),
		key(.32,V(.09,-.14,0),V(-.04,.06,0),V(.05,-.18,0),V(-2.21,4.14,-1.4),V(2.47,6.36,-2.41),V(.1,.69,.48)),
		key(.49,V(-.14,0,0),V(.15,.33,.09),V(.22,-.26,.06),V(-1.62,4.53,-1.78),V(2.39,9.29,-1.02),V(.1,1.38,.11)),
		key(.63,V(-.09,-.09,0),V(.11,.28,.06),V(.1,-.12,0),V(-1.56,4.46,-1.7),V(2.61,8.51,-1.42),V(.1,1.14,.24)),
		key(.8,V(-.11,-.03,0),V(.12,.31,.07),V(.02,.08,-.04),V(-1.6,4.37,-1.64),V(2.46,8.98,-1.12),V(.1,1.32,.12)),
	},
	Overdrive={
		-- Comprime o chassi antes de abrir os braços em dois tempos.
		key(.15,V(0,-.22,.12),V(-.14,.16,0),V(-.17,0,0),V(-1.74,4.33,-1.7),V(1.74,4.33,-1.7),V(.18,.18,.22)),
		key(.33,V(0,-.49,.14),V(-.29,-.06,.03),V(-.32,0,0),V(-.92,5.09,-2.85),V(.92,5.09,-2.85),V(.13,.13,.75)),
		key(.49,V(0,-.08,0),V(.12,-.16,.06),V(.09,.1,0),V(-3.84,6.81,-1.42),V(3.31,5.74,-1.72),V(.63,.38,.52)),
		key(.63,V(0,0,0),V(.23,.08,0),V(.23,0,0),V(-4.14,7.42,-.86),V(4.14,7.42,-.86),V(.98,.98,.4)),
		key(.81,V(0,-.09,0),V(.16,.04,0),V(.06,0,0),V(-3.92,6.94,-1.05),V(3.92,6.94,-1.05),V(.83,.83,.34)),
	},
	Beckon={
		-- Duas chamadas. O punho vira para dentro ao recolher.
		key(.2,V(-.2,-.08,.08),V(.08,.38,.06),V(.14,0,-.1),V(-2.15,4.06,-1.1),V(1.66,5.68,-4.18),V(.07,.03,.05)),
		key(.35,V(-.06,-.16,0),V(-.08,.22,0),V(-.13,0,0),V(-2.13,4.19,-1.19),V(1.36,6.85,-2.31),V(.07,1.24,.05)),
		key(.51,V(-.19,-.08,.05),V(.06,.42,.04),V(.12,0,-.08),V(-2.18,4.07,-1.1),V(1.74,5.83,-4.25),V(.07,.02,0)),
		key(.67,V(-.05,-.2,-.09),V(-.13,.21,0),V(-.15,0,0),V(-2.14,4.24,-1.22),V(1.33,6.91,-2.29),V(.07,1.32,.08)),
		key(.81,V(-.11,-.1,0),V(-.06,.29,0),V(-.05,0,-.06),V(-2.16,4.18,-1.23),V(1.59,6.33,-2.68),V(.07,.81,.1)),
	},
	Victory={
		-- Depois do corte, solta a guarda, bate no peito, ergue o
		-- direito e acompanha com o esquerdo. Termina olhando a torcida.
		key(.14,V(.18,-.24,.13),V(-.18,-.18,-.07),V(-.23,0,0),V(-2.28,4.08,-1.42),V(2.55,4.32,-1.46),V(.12,.11,.11)),
		key(.26,V(.05,-.19,0),V(-.07,.32,.06),V(-.14,-.15,0),V(-2.16,4.32,-1.43),V(.46,5.51,-2.17),V(.13,.28,.45)),
		key(.36,V(-.13,-.12,0),V(.02,.13,.06),V(.09,-.18,0),V(-1.66,4.88,-1.82),V(2.44,6.13,-2.43),V(.26,.62,.59)),
		key(.48,V(-.2,-.02,0),V(.18,.32,.1),V(.23,-.28,.06),V(-1.16,5.41,-2),V(2.69,9.15,-.88),V(.34,1.32,.14)),
		key(.6,V(-.05,-.2,0),V(.08,.13,0),V(.01,.09,0),V(-2.98,6.53,-1.91),V(3.02,7.47,-1.6),V(.71,.93,.54)),
		key(.73,V(.08,0,0),V(.23,-.11,-.05),V(.22,.22,0),V(-3.27,8.94,-.92),V(3.27,8.94,-.92),V(1.21,1.21,.28)),
		key(.86,V(.05,-.1,0),V(.17,-.08,-.03),V(.09,.36,0),V(-3.22,8.34,-1.15),V(3.22,8.34,-1.15),V(1.07,1.07,.39)),
		key(1,V(-.04,-.04,0),V(.19,.05,.02),V(.09,-.29,0),V(-3.16,8.54,-1.08),V(3.12,8.74,-1.08),V(1.14,1.16,.33)),
	},
}

local function sampleGesture(track,t,emote)
	local a,b=track[1],track[1]
	for i=2,#track do
		if t<=b.t then break end
		a,b=b,track[i]
	end
	local u=a==b and 0 or smooth(a.t,b.t,t)
	local weight=smooth(0,track[1].t,t)
	if emote then weight*=1-smooth(.8,1,t) end
	return a,b,u,weight
end

function Robot.pose(model,action,t,clock,hitAge,gait)
	local r = rigs[model]
	if not r then return end
	t, clock = math.clamp(t or 0,0,1), clock or 0
	if t ~= t then t = 0 end
	if clock ~= clock or math.abs(clock) == math.huge then clock = 0 end
	local blend=beginBlend(gait,action,t,clock)
	local style = r.style
	local dims = chassis[style]
	local tempo = clock * pulse[style]
	local cross=action=="Cross"
	if cross then action="Right" end
	local hook,hammer=action=="LeftSkill",action=="RightSkill"
	if hook then action="Left" elseif hammer then action="Right" end
	local hand = action == "Left" and -1 or (action == "Right" and 1 or 0)

	-- Soco: antecipação 0–0,15; extensão 0,16–0,50 com contato em 0,50
	-- (sincronizado com o servidor); breve sustentação e retorno.
	local wind, punch, over = 0,0,0
	if hand ~= 0 then
		wind = window(t,0,.12,.16,.27)
		punch = strike(t,.16,.50,.56)
		over = bump(t,.47,.68)
	end
	-- Especial: carga ampla até 0,30 e golpe duplo com contato em 0,60.
	local charge, power, surge = 0,0,0
	if action == "Special" then
		charge = window(t,0,.27,.32,.44)
		power = strike(t,.32,.60,.68)
		surge = bump(t,.56,.82)
	end
	local skill=hook or hammer
	local tool=hand~=0 and r[hand==-1 and 1 or 2].tool
	if skill and tool=="Pistao" then
		punch=0
		for _,peak in {.27,.50,.73} do
			punch=max(punch,window(t,peak-.16,peak,peak+.022,peak+.17))
		end
	elseif skill and tool=="Broca" then
		punch=window(t,.08,.32,.75,.99)
	elseif tool=="Marreta" then
		wind=window(t,0,.16,.24,.43)
		punch=strike(t,.26,.50,.61)
	end
	local guard = gait and gait.brace or (action=="Block" and window(t,0,.15,.83,1) or 0)
	local dodge = gait and gait.evade or 0
	local slip=gait and gait.slip or 0
	if action == "Dodge" then
		dodge = t < .31 and backOut(smooth(0,.31,t)) or 1-smooth(.39,1,t)
	end
	local hit = action == "Hit" and window(t,0,.12,.19,1) or 0
	-- A pancada pode chegar enquanto o outro braço ainda soca. O recuo
	-- independente não reinicia nem encurta a ação em andamento.
	local jolt,wobble,turn,stumble=0,0,0,0
	if action~="KO" and hitAge and hitAge>=0 and hitAge<.65 then
		local weight=gait and gait.impact or 1
		local side=gait and gait.hitSide or 1
		local dt=hitAge/(weight>1.1 and 1.22 or 1)
		-- O pescoço reage antes da transferência de peso para o pé de trás.
		jolt=impulse(dt)*weight
		wobble=exp(-dt/.14)*sin(dt*38)*weight
		stumble=window(dt,0,.096,.115,.36)*math.min(1.35,weight)
		turn=side*(.62*jolt+.38*stumble)
	end
	-- Nocaute: os joelhos cedem primeiro, depois a queda acelera como
	-- gravidade e termina com um assentamento curto, sem quicar.
	local buckle, fall, settle = 0,0,0
	if action == "KO" then
		buckle = smooth(0,.30,t)
		local u = math.clamp((t-.22)/.54,0,1)
		fall = u*u
		settle = window(t,.76,.81,.83,.96)
	end
	-- O núcleo reacende e as manoplas buscam apoio antes de levantar.
	local restart=fall*(gait and gait.restart or 0)
	local slump = buckle*(1-fall)
	local busy = max(punch,power,guard,dodge,hit,charge,buckle,wind*.7)
	local idle = 1-math.clamp(busy,0,1)
	local bob = sin(tempo)*idle
	local sway = sin(tempo*.5)*idle
	local breath = sin(clock*1.7)*idle
	local tremor = guard*(sin(clock*31)*.6+sin(clock*47)*.4)*.02
		+ charge*(sin(clock*57)*.5+sin(clock*43)*.5)*.03

	local straight = cross and 1.07 or .76
	-- O quadril inicia a rotação, o ombro ultrapassa a linha do golpe e o
	-- punho descreve um arco menor na volta. O pico da extensão fica no contato.
	local lead=hand*window(t,.08,.34,.48,.82)
	local recoil=hand*bump(t,.56,.98)
	local twist = .10*idle + hand*straight*(.50*punch+.11*over-.24*wind)
		- .30*charge + .14*power - .28*hit - .10*jolt
	local x = (.11+(style==2 and .095 or 0))*sway - .73*dodge + .13*hand*punch + .6*tremor
	local y = 3.38 - crouch[style]*(1-fall) + .075*bob + .02*breath - .25*guard - .30*hit
		- .67*dodge - .44*charge - .16*power - .07*wind - .10*jolt
		- .74*slump - 2.29*fall + .07*settle
	local z = -.64*punch - .10*over - .98*power - .14*surge + .30*charge + .22*hit
		+ .43*dodge + .16*wind + .20*jolt + 1.04*fall - .16*slump
	local fallAngle = (style==2 or style==4) and 1.49 or 1.57
	local pitch = -.06 - .19*punch - .06*over - .28*power - .09*surge + .16*charge
		- .17*guard + .29*hit - .24*dodge + .22*jolt + fallAngle*fall - .20*slump - .06*settle
	pitch-=.27*restart
	y+=.16*restart
	local roll = -.27*slip*dodge + .025*sway-.095*turn
	x+=.34*turn
	z+=.39*stumble
	y-=.22*stumble
	twist+=.29*turn
	pitch+=.16*stumble
	if gait then
		x+=(.73+slip*1.02)*dodge
		z+=.19*dodge*(1-math.abs(slip))
		pitch-=.09*idle
		if hand~=0 then z-=.14*punch end
		y-=.17*idle
		if action=="Broken" or action=="Stunned" then
			pitch+=.41*(1-t)
			twist-=.47*(1-t)
		elseif action=="Exhausted" then pitch-=.36*math.sin(t*math.pi) end
	end
	local walking = action=="Walk"
	local advance = walking and Robot.walkDistance(t)/2 or 0
	local swing = sin(math.pi*advance)
	local track=gestures[action]
	local a,b,u,weight,wrists
	local lean,overload=0,0
	if track then
		a,b,u,weight=sampleGesture(track,t,gait and action~="Victory")
		local shift=a.hips:Lerp(b.hips,u)*weight
		local body=a.body:Lerp(b.body,u)*weight
		x,y,z=x+shift.X,y+shift.Y,z+shift.Z
		pitch,twist,lean=pitch+body.X,twist+body.Y,body.Z
		roll+=lean*.5
		wrists=a.wrists:Lerp(b.wrists,u)
		if action=="Overdrive" then overload=weight*smooth(.23,.49,t) end
	end
	if walking then
		local gait = 1-smooth(.81,1,t)
		x -= .24*swing*gait
		y -= (.18-.12*swing*swing)*gait
		twist += .16*sin(math.pi*(advance-.5))*gait
		pitch -= .085*gait
	end
	local footWeight=gait and gait.weight*(1-fall)*(1-.65*dodge) or 0
	if footWeight>0 then
		y-=footWeight*(.13+.06*math.cos(gait.phase*2))
		x+=.10*footWeight*sin(gait.phase)
		pitch+=.08*gait.dir.Z*footWeight
		roll-=.07*gait.dir.X*footWeight
	end
	local pelvis = target(blend,"hips",C(x,y,z)*A(pitch*.46,twist*.60+.105*lead,roll))
	twist+=.065*lead-.07*recoil

	local chest = C(x,y,z)*A(pitch-.025*breath+.05*wobble,twist,(.05-.29*slip)*dodge-.17*hit+.03*sway-.16*turn+tremor+.033*lead+lean)
		*C(0,2.03+.02*breath,0)
	chest=target(blend,"chest",chest)
	drive(r.pelvis,CFrame.identity,pelvis)
	drive(r.chest,pelvis,chest)
	local nk = neck[style]
	local neckPose = C(0,nk[1],nk[2])*A(-pitch*.63+.32*hit-.28*guard+.30*jolt+.12*wobble
		+.77*fall-.38*slump+.06*charge+.02*breath,
		-twist*.82+.05*sway+.33*turn,-.1*hit-.19*turn+.10*slump)
	if track then
		local look=a.look:Lerp(b.look,u)*weight
		neckPose*=A(look.X,look.Y,look.Z)
	end
	r.head.C0=target(blend,"head",neckPose)
	local head = chest*r.head.C0
	for i=1,2 do
		local s = i==1 and -1 or 1
		piston(r.neck[i],chest,head,chest*V(s*.34,1.12,.30),head*V(s*.34,-.38,.30))
	end

	for i=1,2 do
		local s = i==1 and -1 or 1
		local side = r[i]
		local hip = pelvis*V(s*dims[2],-.02,0)
		-- Impulso com o pé de trás sobre a ponta, queda apoiada no
		-- calcanhar. Girar nesses contatos evita que a sola flutue.
		-- Na esquiva o peso passa para a perna de dentro e o outro calcanhar sobe.
		local step = (s==1 and (.27*punch+.39*power) or .05*charge)+.13*(1-s*slip)*dodge
		local pivot = V(0,-.47,fall>0 and .695 or -1.195)
		local base = C(s*(dims[2]+.30+.45*fall+.19*dodge),.47,s*stride[style]-1.1*fall)*A(0,-s*(.16+.35*fall)+.14*lead,0)
		if walking then
			local dz, lift = footfall(s,stride[style],t)
			base = C(s*(dims[2]+.30),.47+.58*lift,dz)*A(-.16*lift,-s*.16,0)
		end
		if stumble>0 then
			local back=s==1 and 1 or .34
			base=C(.08*turn,.22*back*bump(hitAge,0,.2),.64*back*stumble)*base
		end
		if footWeight>0 then
			local phase=gait.phase+(i==1 and math.pi or 0)
			local lift=max(0,math.cos(phase))*footWeight
			local travel=gait.dir*(.66*sin(phase)*footWeight)
			base=C(travel+V(0,.36*lift,0))*base*A(-.15*lift,0,0)
		end
		local sole = target(blend,side.foot,base*C(pivot)*A(.75*fall-step,0,0)*C(-pivot))
		local ankle = sole.Position
		-- Ao ceder, os joelhos também se fecham para dentro.
		local knee,heel = chain(hip,ankle,V(s*(.24-.34*slump),0,-1),1.63,1.61)
		local thigh,shin = segment(hip,knee),segment(knee,heel)
		drive(side.thigh,pelvis,thigh)
		drive(side.shin,thigh,shin)
		drive(side.foot,shin,sole)
		local scale = legScale[style]
		piston(side.knee,thigh,shin,thigh*V(s*.56*scale,-.94,.16),shin*V(s*.56*scale,-.72,.31))

		local shoulder = chest*V(s*dims[1],.59,0)
		local strikeW = hand == s and punch or 0
		local pull = hand == s and wind or 0
		local tuck = hand == -s and punch or 0
		local circle = .045*idle
		local pos = V(x+s*(guardWidth[style]+s*.09+.07*sway)+circle*sin(tempo*.5+s),
			5.75-.24*s+.11*bob-.28*crouch[style]+.03*breath+circle*sin(tempo+s), z-2.15+s*.36)
		if gait then
			pos+=V(-s*.27,.54+.064*sin(clock*11+s),.1)*idle
			if action=="Broken" or action=="Exhausted" then pos+=V(s*.83,-2.2,.5)*math.sin(math.pi*t) end
		end
		if action=="Preview" then
			-- Na oficina, deixar livres os emblemas e o número dos ombros.
			pos = V(x+s*(dims[1]+.21+.06*sway),4.10-.25*s+.09*bob,z-1.87+s*.24)
		end
		if walking then
			pos = V(x+s*(dims[1]+.29),4.12+.14*bob,z-1.12+s*1.07*math.cos(advance*math.pi))
				:Lerp(pos,smooth(.8,1,t))
		end
		if track then
			local offset=V(.06*sway,.085*bob+.04*breath-crouch[style],0)
			pos=pos:Lerp(a[i]:Lerp(b[i],u)+offset,weight)
		end
		-- O alvo do soco fica exatamente no alcance do braço: a extensão
		-- completa coincide com o instante do contato.
		local aim = shoulder+(V(s*.30+x*.4,5.92,-6.6)-shoulder).Unit*(REACH*.985)
		local smash = shoulder+(V(s*.62*gloveScale[style],6.02,-6.6)-shoulder).Unit*(REACH*.985)
		if tool=="Marreta" and hand==s then
			local height=skill and 8.7 or 7.6
			pos=pos:Lerp(V(s*2.33,height,-1.91),window(t,.02,.23,.32,.50))
			pull*=.24
		elseif not tool and hook and s==-1 then
			local wide=V(-3.45,5.73,-3.84)
			aim=aim:Lerp(wide,window(t,.14,.29,.32,.50))
		elseif cross and s==1 then
			local arc=window(t,.07,.27,.33,.50)
			pos=pos:Lerp(V(3.72,6.13,-2.48),arc)
			aim=aim:Lerp(V(3.2,6.37,-3.75),arc)
		elseif not tool and hammer and s==1 then
			aim=aim:Lerp(V(2.25,8.55,-1.85),window(t,.07,.23,.32,.50))
		end
		local cock = V(x+s*1.62,y+2.60,z-1.20)
		local load = V(x+s*2.30,y+1.42,z-.20)
		pos = pos:Lerp(V(x+s*.78,y+2.92,z-1.62),tuck*.55)
			:Lerp(V(x+s*.95*gloveScale[style],y+3.04,z-2.09+s*.14),guard)
			:Lerp(V(x+s*1.17,y+2.41,z-1.73),dodge)
			:Lerp(cock,pull)
			:Lerp(load,charge)
			:Lerp(aim,strikeW)
			:Lerp(smash,power)
			:Lerp(V(s*2.25,4.59,-.78),hit)
			:Lerp(pos+V(s*.49,-.24,.85),math.min(.8,stumble*.56)*(1-guard*.8))
			:Lerp(V(x+s*1.72,y+.92,z-.42),slump)
			:Lerp(V(s*(3.24-.61*restart),1.08,1.40+.49*restart),fall)
		if hand==s then
			local arc=bump(t,.57,.98)
			pos+=V(s*(cross and .56 or .23)*arc,-.26*arc,-.05*arc)
		end
		pos=target(blend,side.fist,pos+V(tremor*s,tremor*.7,0))
		local flare=track and wrists.Z*weight or 0
		local pole = target(blend,side.arm,V(s*(.53+.72*pull+.85*charge+.69*fall+flare),-1+.78*fall,.32))
		local elbow,palm,bend = chain(shoulder,pos,pole,1.68,2.13)
		-- Quando o cotovelo sobe de lado, o braço passa quase paralelo
		-- a X. Inclinar a referência evita que a blindagem gire sobre o eixo.
		local axis=target(blend,side,V(1,0,s*(weight or 0)*.92))
		local arm,fore = segment(shoulder,elbow,axis),segment(elbow,palm)
		local extend = max(strikeW,power)
		local angle = (.49-.27*guard-.32*charge)*(1-extend)-.69*fall
		if track then angle+=((i==1 and wrists.X or wrists.Y)-angle)*weight end
		local fist = C(palm)*A(angle,s*.16,s*(.21+.06*guard))
		if extend > 0 then
			-- No golpe, a manopla alinha com o antebraço e gira para dentro.
			local reach = (palm-elbow).Unit
			if math.abs(reach.Y) < .97 then
				fist = fist:Lerp(CFrame.lookAt(palm,palm+reach)*A(0,0,-s*.32),extend)
			end
		end
		fist=C(palm)*target(blend,side.fore,fist.Rotation)
		drive(side.arm,chest,arm)
		drive(side.fore,arm,fore)
		drive(side.fist,fore,fist)
		if side.motor then
			local driveW=hand==s and max(strikeW,wind*.65) or power
			if side.tool=="Broca" then
				local angle=hand==s and t*math.pi*(skill and 12 or 6) or 0
				side.motor.C0=A(0,0,angle)
			elseif side.tool=="Pistao" then
				side.motor.C0=C(0,0,-.72*max(strikeW,power))
			else
				side.motor.C0=A(-.36*pull,0,.15*s*strikeW)
			end
			side.beacon.Color=side.color:Lerp(white,driveW)
		end
		-- Cilindro do tríceps pelo lado de fora do cotovelo: comprime no
		-- soco estendido e abre quando o braço dobra.
		piston(side.elbow,arm,fore,elbow+(shoulder-elbow)*.36+bend*.31,elbow+(palm-elbow)*.24+bend*.28)
	end

	-- Luzes: núcleo carrega no especial, apaga no nocaute; LEDs de estado
	-- nas costas piscam em sequência e acendem em alerta ao receber golpe.
	local dimmed=fall-.9*restart
	local surgeGlow = math.clamp(.7*overload+.12+.08*bob+.85*power+.63*charge+.4*jolt,0,1)
	if r.lens then r.lens.Color = r.glow:Lerp(white,surgeGlow):Lerp(dark,dimmed) end
	if r.light then
		r.light.Brightness = r.lightBase*(1+2*overload+1.4*charge+2*power+.25*sin(clock*2.4))*(1-dimmed)
	end
	for k,led in ipairs(r.leds) do
		local on = ((clock*1.9+k*.33)%1) < .5
		local alarm = jolt > .25 and RGB(255,70,40) or nil
		led.Color = (alarm or (on and r.ledColor or r.ledColor:Lerp(dark,.72))):Lerp(dark,dimmed)
	end
	for _,eye in ipairs(r.eyes) do
		eye.Color = r.eyeColor:Lerp(dark,max(dimmed*.85,slump*.35))
	end
end

-- Construção -----------------------------------------------------------------
-- Um pivô invisível por articulação. Os ornamentos são soldados ao pivô.
local function part(name,size,cf,color,mat,class)
	local p = Instance.new(class or "Part")
	p.Name,p.Size,p.CFrame = name,size,cf
	p.CanCollide = false
	p.CanTouch,p.CanQuery,p.Massless = false,false,true
	p.Material,p.Color = mat or M.Metal,color
	p.CastShadow = size.X*size.Y*size.Z > .28
	p.TopSurface,p.BottomSurface = Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	return p
end
local function frame(parent,name)
	local m = Instance.new("Model")
	m.Name,m.Parent = name,parent
	return m
end
local function joint(group,base,name)
	local bone = part(name,V(.18,.18,.18),base.CFrame,dark)
	bone.Transparency,bone.Parent = 1,group
	local m = Instance.new("Motor6D")
	m.Name,m.Part0,m.Part1,m.Parent = name.."Motor",base,bone,base
	return m,bone
end
-- Cada encaixe tem apenas um conjunto de malhas. A mesma lista abastece
-- a montagem, a luta e o visor estático de fabricação.
local sockets={
	Rebite=C(0,.28,-.856),Ressaca=C(0,.18,-.915),Onix=C(0,.71,-.825),
	Centuriao=C(0,.47,-.875),Shogun=C(0,.57,-.864),Fornalha=C(0,-.292,-1.005),
	Bastiao=C(0,.69,-1.012),
}
local optics={
	Rebite=RGB(190,245,255),Ressaca=RGB(131,251,255),Onix=RGB(198,255,56),
	Centuriao=RGB(255,240,155),Shogun=RGB(255,226,151),Fornalha=RGB(255,151,44),Bastiao=RGB(255,82,77),
}
local wristWidth={Rebite=.93,Ressaca=1.06,Onix=1,Centuriao=.84,Shogun=1.07,Fornalha=1,Bastiao=1.16}
local reach={Marreta=1.70,Broca=2.34,Pistao=1.35}

local function weld(group,bone,p,cf)
	local w=Instance.new("Weld")
	w.Part0,w.Part1,w.C0=bone,p,cf
	p.CFrame=bone.CFrame*cf
	w.Parent,p.Parent=p,group
	return w
end

local function mount(group,bone,tint)
	local b={}
	function b.box(size,cf,key,name)
		local neon=key=="lamp" or key=="white"
		local color=if key=="lamp" then tint elseif key=="white" then white elseif key=="dark" then dark else iron
		local p=part(name,size,bone.CFrame*cf,color,neon and M.Neon or M.Metal)
		weld(group,bone,p,cf)
		return p
	end
	function b.drum(d,len,cf,key,name)
		local p=b.box(V(len,d,d),cf,key,name)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	return b
end

-- Peças da expansão: blocos simples sobre as malhas do chassi. Provisório até haver modelos próprios.
local coreTint={Eletrico=RGB(255,228,92),Termico=RGB(255,106,43),Criogenico=RGB(159,232,255),
	Magnetico=RGB(200,107,255),Gravitacional=RGB(106,61,255),Quantico=RGB(102,255,217)}
local function extra(group,bone)
	return function(size,cf,color,neon,round)
		local p=part("Acessório",size,bone.CFrame*cf,color,neon and M.Neon or M.Metal)
		if round then p.Shape=Enum.PartType.Cylinder end
		weld(group,bone,p,cf)
	end
end
local add={}
function add.Escudo(b,s,tint,lamp)
	b(V(.18,2.05,1.72),C(s*.78,-.86,-.12),tint)
	b(V(.10,1.62,1.28),C(s*.90,-.86,-.12),iron)
	b(V(.06,1.30,.10),C(s*.97,-.86,-.12),lamp,true)
	b(V(.42,.26,.40),C(s*.55,-.86,0),dark)
end
function add.Propulsora(b,s,tint,lamp)
	b(V(.66,.92,.42),C(0,-.62,.47),tint)
	b(V(.34,.42,.42),C(0,-1.22,.50)*Z90,iron,false,true)
	b(V(.07,.32,.32),C(0,-1.41,.50)*Z90,lamp,true,true)
	b(V(.10,.62,.50),C(s*.40,-.52,.62),dark)
end
function add.Sentinela(b,_,tint,lamp)
	b(V(1.04,.24,.98),C(0,.72,-.02),tint)
	for _,s in {-1,1} do b(V(.16,.78,.74),C(s*.52,.16,-.10),tint) end
	b(V(.52,.06,.05),C(0,.72,-.53),lamp,true)
end
function add.Predador(b,_,tint,lamp)
	for _,s in {-1,1} do
		b(V(.15,.72,.20),C(s*.44,.86,-.10)*A(-.42,0,-s*.36),tint)
		b(V(.09,.30,.11),C(s*.60,1.24,-.24)*A(-.62,0,-s*.36),lamp,true)
	end
	b(V(.20,.20,.66),C(0,.74,-.18),dark)
end
function add.Radar(b,_,tint,lamp)
	b(V(.09,.86,.09),C(.30,1.05,.12),steel)
	b(V(.13,.13,.13),C(.30,1.50,.12),lamp,true)
	b(V(.10,.62,.62),C(-.22,.98,.08)*A(0,.5,.3),tint,false,true)
	b(V(.13,.20,.20),C(-.22,.98,.08)*A(0,.5,.3),lamp,true,true)
end
function add.Fortaleza(b,_,tint,lamp)
	for _,s in {-1,1} do
		b(V(.44,1.16,.24),C(s*.98,.52,-.80)*A(0,s*.16,0),tint)
		b(V(.30,.08,.06),C(s*.98,.94,-.94)*A(0,s*.16,0),lamp,true)
	end
	b(V(1.90,.92,.26),C(0,.58,.86),iron)
end
function add.Carbono(b,_,_,lamp)
	for _,s in {-1,1} do
		b(V(.14,1.05,.10),C(s*1.02,.50,-.74)*A(0,0,s*.22),dark)
		b(V(.05,.88,.05),C(s*.90,.48,-.79)*A(0,0,s*.22),lamp,true)
	end
end
function add.Reator(b,_,tint,lamp)
	for _,s in {-1,1} do
		b(V(1.20,.50,.50),C(s*.46,.46,1.04)*Z90,tint,false,true)
		b(V(.10,.53,.53),C(s*.46,.70,1.04)*Z90,lamp,true,true)
		b(V(.10,.53,.53),C(s*.46,.24,1.04)*Z90,lamp,true,true)
	end
end

local function hydraulic(group,a,b,d,x,y)
	local function rod(bone,width,length,color)
		local p=part("Haste",V(length,width,width),bone.CFrame,color)
		p.Shape=Enum.PartType.Cylinder
		return weld(group,bone,p,C())
	end
	return {rod(a,d,x,iron),rod(b,d*.61,y,steel),x,y}
end

local function badge(b,cf,number)
	-- Dígitos em relevo: SurfaceGui não é necessário no preview.
	local tokens = {"abcdef","bc","abged","abgcd","fgbc","afgcd","afgcde","abc","abcdefg","abcdfg"}
	local offsets = {{0,1},{1,.5},{1,-.5},{0,-1},{-1,-.5},{-1,.5},{0,0}}
	number = math.floor(tonumber(number) or 7)%100
	for digit=1,2 do
		local val = math.floor(number/(digit==1 and 10 or 1))%10
		for j,offset in ipairs(offsets) do
			if string.find(tokens[val+1],string.char(96+j)) then
				-- O observador fica em -Z. Sua direita é o -X do robô.
				local coord = cf*C((1.5-digit)*.32-offset[1]*.11,offset[2]*.2,0)
				b.box(offset[1]==0 and V(.21,.055,.03) or V(.055,.2,.03),coord,"white","Número")
			end
		end
	end
end
local function graphic(b,cf,id)
	if id==2 then
		for _,s in ipairs({-1,1}) do
			b.box(V(.08,.64,.03),cf*A(0,0,s*.82),"lamp","Cruz")
		end
	elseif id==3 then
		b.box(V(.38,.38,.03),cf*A(0,0,.7854),"lamp","Losango")
		b.box(V(.18,.18,.03),cf*C(0,0,-.012)*A(0,0,.7854),"dark","Vazado")
	else
		for i=-1,1 do
			b.box(V(.11,.46,.03),cf*C(i*.2,0,0)*A(0,0,-.38),"lamp","Faixa")
		end
	end
end

local function geometry(r,spec,only,bones,groups)
	local robot=spec.robot
	local w=wristWidth[robot]
	local tint=spec.color
	local function light(key)
		local tier=spec.parts and spec.parts[key] or 1
		return tier>1 and rarity[tier] or optics[robot]
	end
	-- Envelopes estruturais leves em caso de limite de memória. São também
	-- a referência de enquadramento enquanto o cliente carrega o Blender.
	local function shell(group,bone,id,offset)
		local item={group=group,bone=bone,id=id,offset=offset or C(),proxies={}}
		table.insert(r.meshes,item)
		return function(size,cf,color,shape)
			local p=part(id,size,bone.CFrame,color or tint)
			if shape then p.Shape=shape end
			weld(group,bone,p,item.offset*cf)
			table.insert(item.proxies,p)
		end
	end
	local chest,hips,head=bones.Tronco,bones.Quadril,bones["Pescoço"]
	local body=groups.Torso
	if not only or only=="Torso" then
		local torso=shell(body,chest,"Tronco")
		torso(V(2.48,1.09,1.39),C(0,.55,0))
		torso(V(1.52,.93,1.15),C(0,-.44,0))
		torso(V(1.17,.91,.91),C(0,-1.32,0)*Z90,iron,Enum.PartType.Cylinder)
		shell(body,hips,"Quadril")(V(1.77,.68,1.03),C(),iron)
		r.ledColor=light("Torso")
		local rear=mount(body,chest,r.ledColor)
		local turbine=robot=="Rebite" or robot=="Ressaca" or robot=="Fornalha"
		for j=-1,1 do
			table.insert(r.leds,rear.box(V(.115,.054,.045),C(j*.193,turbine and -.34 or .69,turbine and .89 or .94),"lamp","LED de estado"))
		end
	end
	local function attach(key,group,bone,s)
		local fn=add[spec.models and spec.models[key]]
		if fn then fn(extra(group,bone),s,tint,light(key)) end
	end
	if not only or only=="Torso" then attach("Torso",body,chest) end
	local socket=sockets[robot]
	local heart=Instance.new("Attachment")
	heart.Name,heart.Position,heart.Parent="Nucleo",socket.Position,chest
	if not only or only=="Core" then
		local group=groups.Core
		local core=shell(group,chest,"Nucleo",socket)
		core(V(.16,.55*w,.55*w),Y90,iron,Enum.PartType.Cylinder)
		core(V(.07,.45*w,.45*w),C(0,0,-.061)*Y90,tint,Enum.PartType.Cylinder)
		core(V(.05,.32*w,.32*w),C(0,0,-.094)*Y90,dark,Enum.PartType.Cylinder)
		r.glow=coreTint[spec.models and spec.models.Core] or light("Core")
		r.lens=mount(group,chest,r.glow).drum(.205*w,.04,socket*C(0,0,-.134)*Y90,"lamp","Lente")
		r.lightBase=.25+.12*(spec.parts and spec.parts.Core or 1)
		r.light=Instance.new("PointLight")
		r.light.Color,r.light.Range,r.light.Shadows=r.glow,5,false
		r.light.Parent=r.lens
	end
	if not only or only=="Head" then
		local group=groups.Head
		local mask=shell(group,head,"Pescoço")
		mask(V(.81,1.06,.82),C(0,.15,0))
		mask(V(.67,.581,.16),C(0,.088,-.416),dark)
		mask(V(.55,.51,.51),C(0,-.43,0)*Z90,iron,Enum.PartType.Cylinder)
		r.eyeColor=light("Head")
		local b=mount(group,head,r.eyeColor)
		for i,s in {-1,1} do
			local eye
			if robot=="Rebite" then
				eye=b.drum(.174,.035,C(s*.161,.169,-.553)*Y90,"lamp","Olho")
			else
				eye=b.box(V(.255,.068,.029),C(s*.193,.157,-.559)*A(0,0,s*.34),"lamp","Olho")
			end
			table.insert(r.eyes,eye)
			r.neck[i]=hydraulic(group,chest,head,.135,.42,.42)
		end
		attach("Head",group,head)
	end
	for i,s in {-1,1} do
		local prefix=i==1 and "Left" or "Right"
		local side=r[i]
		local arm,leg=groups[prefix.."Arm"],groups[prefix.."Leg"]
		if not only or only==arm.Name then
			local a,b,c=side.arm.Part1,side.fore.Part1,side.fist.Part1
			local upper=shell(arm,a,a.Name)
			upper(V(1.19*w,1.01,1.21),C(0,.18,0))
			upper(V(1.34,.61,.61),C(0,-.89,0)*Z90,iron,Enum.PartType.Cylinder)
			local fore=shell(arm,b,b.Name)
			fore(V(1.83,.77*w,.77*w),C(0,-.93,0)*Z90,tint,Enum.PartType.Cylinder)
			fore(V(.92,.64,.64),C(),iron,Enum.PartType.Cylinder)
			side.elbow=hydraulic(arm,a,b,.19,.72,.70)
			local mark=mount(arm,a,light(arm.Name))
			local z=if robot=="Bastiao" then -.821 elseif robot=="Onix" then -.75 else -.686
			local plate=C(s*.065,.025,z-.022)
			mark.box(V(.765,.56,.08),plate,"frame","Plaqueta")
			if s==1 then badge(mark,plate*C(0,0,-.054),spec.number or 7)
			else graphic(mark,plate*C(0,0,-.054),spec.decal) end
			local id=spec.models and spec.models[arm.Name]
			local tip=Instance.new("Attachment")
			tip.Name="Impacto"
			if reach[id] then
				-- O engate pertence ao pulso. Só a cabeça recebe a rotação
				-- da broca, o curso do pistão ou a inclinação da marreta.
				local rotor
				side.motor,rotor=joint(arm,c,"Ferramenta")
				side.tool,side.color=id,light(arm.Name)
				shell(arm,c,"Engate")(V(.61,.91*w,.91*w),C(0,0,-.056)*Y90,tint,Enum.PartType.Cylinder)
				local tool=shell(arm,rotor,id)
				if id=="Broca" then
					for j=1,6 do
						local d=w*(1.21-.169*j)
						tool(V(.337,d,d),C(0,0,-.24-.32*j)*Y90,j==1 and tint or steel,Enum.PartType.Cylinder)
					end
				else
					tool(V(1.39*w,1.24*w,reach[id]-.31),C(0,0,-(reach[id]+.31)/2))
				end
				side.beacon=mount(arm,c,side.color).drum(.156,.043,C(s*.542*w,0,0),"lamp","Pulso")
				tip.Position,tip.Parent=V(0,0,-reach[id]),rotor
			else
				attach(arm.Name,arm,b,s)
				shell(arm,c,c.Name)(V(1.09,.91,1.24)*w,C(0,0,-.10))
				tip.Position,tip.Parent=V(0,.06,-.76)*w,c
			end
		end
		if not only or only==leg.Name then
			local a,b,c=side.thigh.Part1,side.shin.Part1,side.foot.Part1
			shell(leg,a,a.Name)(V(.81*w,1.49,.83),C(0,-.69,0))
			shell(leg,b,b.Name)(V(1.53,.64,.64),C(0,-.68,0)*Z90,iron,Enum.PartType.Cylinder)
			shell(leg,c,c.Name)(V(1,.60,1.89),C(0,-.17,-.25))
			side.knee=hydraulic(leg,a,b,.19,.79,.77)
			local id=spec.models and spec.models[leg.Name]
			if id=="Leve" or id=="Blindada" or id=="Industrial" then
				shell(leg,b,id)(V(.87*w,.94,.29),C(0,-.84,-.353))
			end
			attach(leg.Name,leg,b,s)
			mount(leg,b,light(leg.Name)).box(V(.31,.041,.041),C(0,.125,-.53),"lamp","Qualidade")
		end
	end
end

local function loadMeshes(model,spec,items,static)
	if not game or spec.leve then return end
	local Cascos=require(script.Parent:WaitForChild("Cascos"))
	Cascos.load(model,spec,function(entry)
		for _,item in items do
			local block=entry.parts[item.id]
			local p=block.master:Clone()
			local localFrame=item.offset*C(block.center)
			if static then
				p.Anchored=true
				p.CFrame=item.base*localFrame
				p.Parent=model
			else
				weld(item.group,item.bone,p,localFrame)
			end
			for _,proxy in item.proxies do proxy:Destroy() end
		end
		model:SetAttribute("Malha",spec.robot)
	end)
end

local function assemble(parent,cf,spec,only)
	spec=table.clone(spec or {})
	spec.robot=spec.robot or "Rebite"
	spec.color=spec.color or steel
	local root=frame(nil,"Boxeador")
	local origin=part("Base",V(.2,.2,.2),cf,dark)
	origin.Transparency,origin.Anchored,origin.Parent=1,true,root
	root.PrimaryPart=origin
	root:SetAttribute("Robo",spec.robot)
	local r={style=math.clamp(math.floor(tonumber(spec.style) or 1),1,4),eyes={},leds={},neck={},meshes={}}
	rigs[root]=r
	if game then root.Destroying:Once(function() rigs[root]=nil end) end
	local groups={Torso=frame(root,"Torso"),Core=frame(root,"Core"),Head=frame(root,"Head")}
	local hips,chest,head
	r.pelvis,hips=joint(groups.Torso,origin,"Quadril")
	r.chest,chest=joint(groups.Torso,hips,"Tronco")
	r.head,head=joint(groups.Head,chest,"Pescoço")
	for i,prefix in {"Left","Right"} do
		local arm,leg=frame(root,prefix.."Arm"),frame(root,prefix.."Leg")
		groups[arm.Name],groups[leg.Name]=arm,leg
		local side={}
		r[i]=side
		local a,b
		side.thigh,a=joint(leg,hips,prefix.."Hip")
		side.shin,b=joint(leg,a,prefix.."Knee")
		side.foot=joint(leg,b,prefix.."Ankle")
		side.arm,a=joint(arm,chest,prefix.."Shoulder")
		side.fore,b=joint(arm,a,prefix.."Elbow")
		side.fist=joint(arm,b,prefix.."Wrist")
	end
	geometry(r,spec,only,{Quadril=hips,Tronco=chest,["Pescoço"]=head},groups)
	Robot.pose(root,only and "Preview" or "Idle",0,0)
	local function place(bone)
		for _,child in bone:GetChildren() do
			if child:IsA("Motor6D") then
				child.Part1.CFrame=bone.CFrame*child.C0
				place(child.Part1)
			end
		end
	end
	place(origin)
	for _,node in root:GetDescendants() do
		if node:IsA("Weld") then node.Part1.CFrame=node.Part0.CFrame*node.C0 end
	end
	root.Parent=parent
	return root,r.meshes,spec
end

function Robot.build(parent,cf,spec)
	local model,items,normalized=assemble(parent,cf,spec)
	loadMeshes(model,normalized,items,false)
	return model
end

-- Gera a geometria de um único encaixe. O esqueleto temporário resolve a posição
-- dos pistões e soldas fora da cena. Só as peças visíveis vão para o visor.
function Robot.piece(parent,spec,key)
	local rig,items,normalized=assemble(nil,CFrame.identity,spec,key)
	local piece=frame(nil,key)
	local lo,hi=V(1e4,1e4,1e4),V(-1e4,-1e4,-1e4)
	for _,p in ipairs(rig:FindFirstChild(key):GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency<1 then
			p:ClearAllChildren()
			p.Anchored=true
			p.Parent=piece
			local cf,h=p.CFrame,p.Size*.5
			local function extent(axis)
				return V(math.abs(axis.X),math.abs(axis.Y),math.abs(axis.Z))
			end
			local e=extent(cf.RightVector)*h.X+extent(cf.UpVector)*h.Y+extent(cf.LookVector)*h.Z
			local a,b=cf.Position-e,cf.Position+e
			lo=V(math.min(lo.X,a.X),math.min(lo.Y,a.Y),math.min(lo.Z,a.Z))
			hi=V(math.max(hi.X,b.X),math.max(hi.Y,b.Y),math.max(hi.Z,b.Z))
		end
	end
	local center=(hi+lo)*.5
	for _,item in items do
		item.base=item.bone.CFrame-center
		item.bone,item.group=nil,nil
	end
	rigs[rig]=nil
	rig:Destroy()
	for _,p in ipairs(piece:GetChildren()) do p.CFrame=p.CFrame-center end
	piece.Parent=parent
	loadMeshes(piece,normalized,items,true)
	return piece,(hi-lo).Magnitude*.57
end

return Robot
