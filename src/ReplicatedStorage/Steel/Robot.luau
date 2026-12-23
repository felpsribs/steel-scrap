-- Steel Scrap | Carrocerias modulares e animação local (v4).
-- Cada conjunto contém as chapas da própria categoria. As carcaças são
-- decorativas, sem colisão. Distância, dano e defesa pertencem ao servidor.
--
-- Linguagem visual: chapas sobrepostas com rebites, chanfros em cunha,
-- tambores de articulação expostos e pistões que acompanham as juntas.
-- O material de cada módulo indica a raridade da peça equipada:
--   1 Comum    sucata oxidada, chapas remendadas de cores trocadas
--   2 Incomum  aço recuperado pintado, piso xadrez só nas solas
--   3 Raro     aço escovado com detalhes em cobalto
--   4 Épico    liga escura com costuras de ítrio (LED violeta)
--   5 Lendário painéis polidos, frisos dourados e núcleo de cristal solar
--
-- Robot.build roda também no gerador (Lune), onde game é nil. Por isso a
-- montagem usa apenas propriedades; o que pisca ou pulsa acontece em pose.
local Robot = {}
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, max, min, exp = math.sin, math.max, math.min, math.exp
local M = Enum.Material
local steel, iron, dark = RGB(149,162,171), RGB(52,61,70), RGB(20,24,30)
local tyre, brass, rust = RGB(12,15,19), RGB(214,150,62), RGB(144,70,42)
local white = RGB(229,244,235)
local chassis = {
	-- Ombro, quadril, largura do tórax, visor e pintura de fábrica
	{1.77,.72,1.00,RGB(51,241,255),RGB(235,85,27)},   -- 1 Caldeira: caldeira soldada, bruto
	{1.58,.62,.87,RGB(190,255,91),RGB(22,183,198)},   -- 2 Quina: golpeador anguloso e esguio
	{2.01,.82,1.18,RGB(255,98,35),RGB(249,174,38)},   -- 3 Lastro: tanque blindado
	{1.90,.78,1.07,RGB(255,53,87),RGB(190,23,45)},    -- 4 Eclipse: chefe final
}
local pulse = {3.3,4.25,2.6,3.05}
-- Posições de base e ritmo próprios para cada carroceria. A aparência
-- não altera o alcance dos golpes, que continua igual para todos.
local guardWidth = {1.49,1.28,1.64,1.53}
local gloveScale = {1.06,.86,1.13,1.06}
local legScale = {1.02,.86,1.13,1.06}
local headScale = {.93,.86,1.0,1.0}
-- Altura e recuo do pescoço: a Caldeira afunda a cabeça entre os ombros.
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
local function segment(a,b)
	local up = (a-b).Unit
	-- Evita uma base degenerada no instante em que o braço fica horizontal.
	local axis = math.abs(up.X)>.9999 and Vector3.zAxis or Vector3.xAxis
	local back = axis:Cross(up).Unit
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
	local weight = smooth(0,.36,t)
	local salute = action=="Salute" and weight or 0
	local beckon = action=="Beckon" and weight or 0
	local curl = .5+.5*sin(clock*12)
	local steelGuard = action=="SteelGuard" and weight or 0
	local overload = action=="Overdrive" and smooth(.2,.56,t) or 0
	local prime = action=="Overdrive" and window(t,0,.17,.23,.48) or 0
	if walking then
		local gait = 1-smooth(.81,1,t)
		x -= .24*swing*gait
		y -= (.18-.12*swing*swing)*gait
		twist += .16*sin(math.pi*(advance-.5))*gait
		pitch -= .085*gait
	end
	twist += .32*salute-.32*steelGuard+beckon*(.31-.09*curl)
	pitch += .14*overload-.14*prime-.08*steelGuard
	y -= .33*prime+.14*steelGuard
	local footWeight=gait and gait.weight*(1-fall)*(1-.65*dodge) or 0
	if footWeight>0 then
		y-=footWeight*(.13+.06*math.cos(gait.phase*2))
		x+=.10*footWeight*sin(gait.phase)
		pitch+=.08*gait.dir.Z*footWeight
		roll-=.07*gait.dir.X*footWeight
	end
	local pelvis = target(blend,"hips",C(x,y,z)*A(pitch*.46,twist*.60+.105*lead,roll))
	twist+=.065*lead-.07*recoil

	local chest = C(x,y,z)*A(pitch-.025*breath+.05*wobble,twist,(.05-.29*slip)*dodge-.17*hit+.03*sway-.16*turn+tremor+.033*lead)
		*C(0,2.03+.02*breath,0)
	chest=target(blend,"chest",chest)
	drive(r.pelvis,CFrame.identity,pelvis)
	drive(r.chest,pelvis,chest)
	local nk = neck[style]
	local neckPose = C(0,nk[1],nk[2])*A(-pitch*.63+.32*hit-.28*guard+.30*jolt+.12*wobble
		+.77*fall-.38*slump+.06*charge+.02*breath,
		-twist*.82+.05*sway+.33*turn,-.1*hit-.19*turn+.10*slump)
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
		local raised = s==1 and V(2.44,8.87,-.92) or V(-1.67,4.12,-1.64)
		local invite = s==1 and V(1.84,5.5+1.48*curl,-4.6+2.36*curl) or V(-2.56,4.11,-.86)
		local brace = s==1 and V(1.04,6.51,-2.05) or V(-1.12,5.67,-2.85)
		pos = pos:Lerp(raised,salute):Lerp(brace,steelGuard):Lerp(invite,beckon)
			:Lerp(V(s*.92,5.24,-2.36),prime)
			:Lerp(V(s*4.18,6.84+.13*breath,-1.03),overload)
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
		local pole = target(blend,side.arm,V(s*(.53+.72*pull+.85*charge+.69*fall),-1+.78*fall,.32))
		local elbow,palm,bend = chain(shoulder,pos,pole,1.68,2.13)
		local arm,fore = segment(shoulder,elbow),segment(elbow,palm)
		local extend = max(strikeW,power)
		local angle = (.49-.27*guard-.32*charge)*(1-extend)-.69*fall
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
-- Cunha com a rampa voltada para "out" e a aresta alta oposta a ela.
-- up e out são ortogonais, no espaço local de quem chama.
local function slope(pos,up,out)
	return CFrame.fromMatrix(pos,up:Cross(-out),up,-out)
end

-- Amostras de acabamento por raridade. Cada chave devolve cor, material e
-- refletância. O estilo 4 (Eclipse) usa estrutura mais escura em qualquer nível.
local function look(spec,slot,style)
	local tier = math.clamp(math.floor(tonumber(spec.parts and spec.parts[slot]) or 1),1,5)
	local palette = chassis[style]
	local base = spec.color or palette[5]
	local boss = style == 4
	local L = { tier = tier, eye = palette[4] }
	local struct = boss and RGB(30,27,38) or iron
	if tier == 1 then
		L.paint = {base:Lerp(rust,.38):Lerp(dark,.12), M.CorrodedMetal, 0}
		L.patch = {RGB(104,112,96), M.CorrodedMetal, 0}
		L.trim = {RGB(128,68,40), M.CorrodedMetal, 0}
		L.frame = {struct:Lerp(rust,.32), M.CorrodedMetal, 0}
		L.bolt = {RGB(120,104,88), M.CorrodedMetal, 0}
		L.glow = palette[4]:Lerp(dark,.30)
	elseif tier == 2 then
		L.paint = {base, M.Metal, .02}
		L.trim = {RGB(124,134,140), M.Metal, .04}
		L.frame = {struct, M.Metal, .02}
		L.bolt = {steel, M.Metal, .08}
		L.glow = rarity[2]
	elseif tier == 3 then
		L.paint = {base:Lerp(steel,.16), M.Metal, .07}
		L.trim = {RGB(42,100,206), M.Metal, .12}
		L.frame = {boss and struct or RGB(92,102,112), M.Metal, .08}
		L.bolt = {RGB(190,200,210), M.Metal, .15}
		L.glow = rarity[3]
	elseif tier == 4 then
		L.paint = {base:Lerp(RGB(26,22,36),.45), M.Metal, .10}
		L.trim = {RGB(70,38,112), M.Metal, .14}
		L.frame = {RGB(34,32,44), M.Metal, .12}
		L.bolt = {RGB(150,140,170), M.Metal, .15}
		L.glow = rarity[4]
	else
		L.paint = {base:Lerp(white,.06), M.SmoothPlastic, .18}
		L.trim = {RGB(255,190,62), M.Foil, .22}
		L.frame = {boss and RGB(44,40,52) or RGB(176,184,196), M.Metal, .22}
		L.bolt = {RGB(255,210,110), M.Metal, .25}
		L.glow = rarity[5]
	end
	if boss then L.paint[1] = L.paint[1]:Lerp(dark,.18) end
	L.dark = {dark, M.Metal, tier==5 and .10 or 0}
	L.steel = {tier==1 and RGB(122,116,104) or steel, tier==1 and M.CorrodedMetal or M.Metal, tier==1 and 0 or .14}
	L.rubber = {tyre, M.Rubber, 0}
	L.brass = {tier==1 and RGB(158,112,58) or brass, tier==1 and M.CorrodedMetal or M.Metal, tier==1 and 0 or .12}
	L.tread = {L.frame[1]:Lerp(dark,.25), M.DiamondPlate, 0}
	L.lamp = {L.glow, M.Neon, 0}
	L.eyes = {L.eye, M.Neon, 0}
	L.white = {white, M.Neon, 0}
	L.glass = {RGB(24,30,38), M.Glass, .25}
	L.rust = {RGB(110,52,30), M.CorrodedMetal, 0}
	return L
end

local function mount(group,bone,L)
	-- Todas as medidas são locais. O pacote inteiro gira com o robô
	-- e funciona tanto na arena quanto no WorldModel da oficina.
	local b = {}
	local painted, last = 0, L.paint
	local function make(class,name,size,cf,key,shape)
		local sw = L[key] or L.frame
		if key == "paint" and L.patch then
			-- Comum: uma em cada três chapas pintadas (pequenas ou médias) é um
			-- remendo de outra sucata. O chanfro segue a cor da chapa anterior.
			if class == "WedgePart" then
				sw = last
			elseif not shape and size.X*size.Y*size.Z < 1.2 then
				painted += 1
				if painted%3 == 2 then sw = L.patch end
				last = sw
			end
		end
		local p = part(name,size,bone.CFrame*cf,sw[1],sw[2],class)
		if shape then p.Shape = shape end
		if sw[3] > 0 then p.Reflectance = sw[3] end
		p.Parent = group
		local weld = Instance.new("Weld")
		weld.Part0,weld.Part1,weld.C0,weld.Parent = bone,p,cf,p
		return p
	end
	function b.box(size,cf,key,name)
		return make("Part",name or "Chapa",size,cf,key)
	end
	function b.wedge(size,cf,key,name)
		return make("WedgePart",name or "Chanfro",size,cf,key)
	end
	function b.drum(d,len,cf,key,name)
		return make("Part",name or "Tambor",V(len,d,d),cf,key,Enum.PartType.Cylinder)
	end
	function b.rod(a,c,d,key,name)
		local up = math.abs((a-c).Unit.Y)>.98 and Vector3.xAxis or Vector3.yAxis
		return b.drum(d,(c-a).Magnitude,CFrame.lookAt((a+c)*.5,c,up)*Y90,key,name or "Tubo")
	end
	-- Rebite com a cabeça para -Z (frente) do cframe informado.
	function b.rivet(cf)
		return b.drum(.11,.06,cf*Y90,"bolt","Rebite")
	end
	-- Cilindro hidráulico de duas partes com a solda recalculada em pose.
	function b.sleeve(d,len,key,name)
		return make("Part",name or "Camisa do cilindro",V(len,d,d),C(),key,Enum.PartType.Cylinder):FindFirstChildOfClass("Weld")
	end
	return b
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

-- Emissor de partículas apenas com propriedades (seguro no gerador).
-- textura: fumaça por padrão; "brilho" usa as centelhas nativas. SquareParticle virava quadrados cinza.
local function emitter(parent,color,rate,life,size,speed,light,trans,textura)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Efeito"
	e.Texture = textura == "brilho" and "rbxasset://textures/particles/sparkles_main.dds" or "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.Rate = rate
	e.Lifetime = NumberRange.new(life*.7,life)
	e.Speed = NumberRange.new(speed*.6,speed)
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,size*.45),NumberSequenceKeypoint.new(1,size)})
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,trans),NumberSequenceKeypoint.new(1,1)})
	e.LightEmission = light
	e.Rotation = NumberRange.new(0,90)
	e.RotSpeed = NumberRange.new(-60,60)
	e.SpreadAngle = Vector2.new(14,14)
	e.EmissionDirection = Enum.NormalId.Top
	e.Drag = 1.5
	e.Parent = parent
	return e
end

local function torso(r,spec,group,bone,hips)
	local style = r.style
	local w = chassis[style][3]
	local L = look(spec,"Torso",style)
	-- Bacia: bloco estrutural, cinto frontal com LED e escarcelas laterais.
	local b = mount(group,hips,L)
	b.box(V(1.65*w,.56,1.05),C(),"frame","Bacia")
	local belt = C(0,-.02,-.56)*A(-.15,0,0)
	b.box(V(1.1*w,.42,.16),belt,"paint","Cinto")
	b.box(V(.58*w,.07,.05),belt*C(0,.06,-.085),"lamp","Carga")
	b.box(V(1.0*w,.40,.14),C(0,-.02,.57),"frame","Placa traseira")
	for _,s in ipairs({-1,1}) do
		b.box(V(.20,.58,.84),C(s*.93*w,-.12,-.02)*A(0,0,s*.14),"paint","Escarcela")
	end

	b = mount(group,bone,L)
	-- Coluna sanfonada entre o tórax e a bacia.
	b.drum(.92,1.25,C(0,-1.30,.05)*Z90,"rubber","Coluna")
	for i=1,3 do b.drum(1.04,.09,C(0,-.88-i*.24,.05)*Z90,i==2 and "trim" or "frame","Anel da coluna") end
	b.box(V(1.0*w,.30,.22),C(0,-.80,-.47)*A(.08,0,0),"paint","Abdômen")
	b.box(V(.86*w,.26,.20),C(0,-1.12,-.44)*A(.04,0,0),"trim","Abdômen")
	if style == 1 then
		-- Caldeira soldada: barril horizontal com cintas de latão e costura rebitada.
		b.box(V(2.0*w,.82,1.12),C(0,-.06,.06),"frame","Fornalha")
		b.drum(1.42,2.2*w,C(0,.62,.04),"paint","Caldeira")
		for _,s in ipairs({-1,1}) do
			b.drum(1.48,.12,C(s*.58*w,.62,.04),"brass","Cinta")
			b.rivet(C(s*.30*w,.62,-.705))
		end
		b.box(V(1.9*w,.07,.07),C(0,.62,-.685),"rust","Solda")
	else
		b.box(V(2.2*w,1.4,1.2),C(0,.35,.05),"frame","Monobloco")
	end
	b.box(V(1.3*w,.28,.95),C(0,1.12,.12),"frame","Gola")
	for _,s in ipairs({-1,1}) do
		-- Trapézio em cunha: liga o pescoço aos ombros e alarga a silhueta.
		b.wedge(V(.95,.42,.80*w),slope(V(s*1.05*w,1.26,.10),Vector3.yAxis,V(s,0,0)),"frame","Trapézio")
		if style ~= 1 then
			-- Peitorais em camadas, com chanfro superior, LED e rebite.
			local tilt = ({0,.22,.10,.16})[style]
			local plate = C(s*.56*w,.86,-.70)*A(-.14-.06*tilt,s*tilt,s*(.04+.45*tilt))
			b.box(V(1.02*w,.56,.30),plate,"paint","Peitoral")
			b.wedge(V(1.02*w,.18,.30),plate*C(0,.37,0),"paint","Chanfro")
			b.box(V(.50*w,.07,.04),plate*C(s*.12,-.17,-.16),"lamp","Baliza")
			b.rivet(plate*C(s*.40*w,.14,-.16))
			if L.tier >= 4 then
				b.box(V(.06,.46,.04),plate*C(-s*.30*w,-.02,-.16),"lamp","Costura")
			end
		end
		-- Costelas que emolduram o reator sem invadir o disco.
		b.box(V(.48*w,.78,.44),C(s*.90*w,-.04,-.48)*A(0,s*.38,0),"trim","Costela")
		-- Pistões da cintura e feixe de cabos das costas.
		b.rod(V(.62*w*s,-1.75,-.15),V(.92*w*s,-.40,-.22),.15,"steel","Haste")
		b.rod(V(.70*w*s,-1.30,-.17),V(.90*w*s,-.46,-.21),.27,"frame","Pistão")
		local a,c,d = V(s*.70*w,.10,.98),V(s*1.02*w,-.55,.72),V(s*.50,-1.50,.36)
		b.rod(a,c,.17,"rubber","Cabo")
		b.rod(c,d,.17,"rubber","Cabo")
	end
	if style == 3 then
		-- Lastro: gola blindada extra sobre os peitorais.
		b.box(V(2.1*w,.34,.32),C(0,1.08,-.60)*A(-.2,0,0),"trim","Couraça")
	end
	-- Mochila de força com grelha e LEDs de estado.
	b.box(V(1.40*w,1.0,.45),C(0,.42,.80),"frame","Mochila")
	for k=0,1 do b.box(V(1.10*w,.07,.06),C(0,.12+k*.2,1.03),"dark","Grelha") end
	r.leds, r.ledColor = {}, L.glow
	for k=-1,1 do
		table.insert(r.leds,b.box(V(.17,.12,.05),C(k*.30*w,.74,1.035),"lamp","LED de estado"))
	end
	if style == 1 then
		for _,s in ipairs({-1,1}) do
			b.drum(.32,1.15,C(s*.42*w,1.28,.86)*Z90,"brass","Chaminé")
			local cap = b.drum(.42,.12,C(s*.42*w,1.90,.86)*Z90,"dark","Respiro")
			if s == 1 then emitter(cap,RGB(205,200,190),5,1.6,1.1,2.6,0,.55) end
		end
	elseif style == 2 then
		for _,s in ipairs({-1,1}) do
			local fin = C(s*.55*w,1.40,.98)*A(.45,0,-s*.52)
			b.box(V(.16,1.45,.50),fin,"paint","Aleta")
			b.box(V(.17,.40,.51),fin*C(0,.56,0),"lamp","Ponta")
		end
	elseif style == 3 then
		for _,s in ipairs({-1,1}) do
			b.drum(.44,1.25,C(s*.56*w,1.18,.92)*Z90,"frame","Escape")
			b.drum(.56,.36,C(s*.56*w,1.90,.92)*Z90,"tread","Abafador")
			b.drum(.44,.08,C(s*.56*w,2.10,.92)*Z90,"dark","Bocal")
		end
	else
		for _,s in ipairs({-1,1}) do
			local wing = C(s*.52*w,1.48,1.02)*A(.35,0,-s*.30)
			b.box(V(.14,1.80,.58),wing,"frame","Asa")
			b.box(V(.08,1.66,.07),wing*C(s*.02,0,-.30),"lamp","Gume")
		end
		local vent = b.drum(.36,.14,C(0,1.02,1.08)*Y90,"dark","Respiro de vapor")
		emitter(vent,RGB(120,70,140),4,1.4,1.2,1.4,.15,.6)
	end
end

local function core(r,spec,group,bone)
	local L = look(spec,"Core",r.style)
	local b = mount(group,bone,L)
	local tier = L.tier
	-- Reator no plexo solar, recuado entre as costelas e abaixo dos peitorais.
	local function ring(d,z,len,key,name)
		return b.drum(d,len,C(0,-.02,z)*Y90,key,name or "Reator")
	end
	ring(1.10,-.62,.36,"dark","Reator")
	ring(1.24,-.70,.10,"trim","Aro")
	ring(.90,-.81,.06,"lamp","Anel")
	ring(.72,-.85,.06,"frame","Miolo")
	r.lens = ring(.50,-.89,.06,"lamp","Lente")
	r.glow = L.glow
	for n=1,4 do
		local ray = C(0,-.02,-.905)*A(0,0,n*math.pi/2+math.pi/4)
		b.box(V(.08,.20,.06),ray*C(0,.31,0),tier>=4 and "bolt" or "steel","Trava")
	end
	if r.style == 1 then
		for j=-1,1,2 do b.box(V(.66,.05,.05),C(0,-.02+j*.13,-.935),"frame","Grade térmica") end
	elseif r.style == 3 then
		for _,s in ipairs({-1,1}) do b.box(V(.20,.62,.22),C(s*.63,-.02,-.80),"steel","Trava de aço") end
	elseif r.style == 4 then
		b.box(V(.22,.22,.04),C(0,-.02,-.94)*A(0,0,.7854),"white","Diamante")
	end
	if tier >= 5 then
		-- Cristal solar com brilho suave e centelhas raras.
		local crystal = b.box(V(.26,.26,.26),C(0,-.02,-.95)*A(.62,.785,0),"white","Cristal solar")
		crystal.Color = RGB(255,240,190)
		local spark = emitter(crystal,RGB(255,214,120),3,.9,.22,1.2,1,.1,"brilho")
		spark.SpreadAngle = Vector2.new(180,180)
		spark.Drag = 3
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Shadows = L.glow, 5+tier*.5, false
	r.lightBase = .25+.12*tier
	light.Brightness = r.lightBase
	light.Parent = r.lens
	r.light = light
end

local function helmet(r,spec,group,bone,spine)
	local L = look(spec,"Head",r.style)
	local b = mount(group,bone,L)
	local style, tier = r.style, L.tier
	local hw = headScale[style]
	local function P(x,y,z) return C(x*hw,y*hw,z*hw) end
	local function S(x,y,z) return V(x*hw,y*hw,z*hw) end
	b.drum(.50,.50,C(0,-.46,.08)*Z90,"rubber","Pescoço flexível")
	b.box(S(1.04,.86,1.0),P(0,.08,.06),"frame","Crânio")
	b.box(S(1.16,.24,1.02),P(0,.58,.12),"paint","Casco")
	b.wedge(S(1.16,.24,.26),P(0,.58,-.52),"paint","Testa")
	for _,s in ipairs({-1,1}) do
		b.wedge(S(1.02,.24,.20),P(s*.68,.58,.12)*slope(Vector3.zero,Vector3.yAxis,V(s,0,0)),"paint","Chanfro")
	end
	b.box(S(.98,.30,.10),P(0,.27,-.47),"glass","Óptica")
	b.box(S(1.08,.13,.20),P(0,.45,-.50),"trim","Sobrancelha")
	b.box(S(.84,.36,.46),P(0,-.32,-.30),"paint","Mandíbula")
	b.box(S(.70,.14,.40),P(0,-.52,-.32),"trim","Queixeira")
	for k=-1,1 do b.box(S(.06,.20,.05),P(k*.14,-.30,-.535),"frame","Respirador") end
	for _,s in ipairs({-1,1}) do
		b.box(S(.20,.46,.40),P(s*.48,-.18,-.30)*A(0,0,-s*.15),"paint","Maxilar")
		b.drum(.56*hw,.18*hw,P(s*.56,.10,.08),"dark","Ouvido")
		b.drum(.26*hw,.06*hw,P(s*.665,.10,.08),"lamp","Sensor")
	end
	r.eyes, r.eyeColor = {}, L.eye
	if style == 1 then
		-- Óculos redondos de fornalha com aro de latão e costura soldada.
		for _,s in ipairs({-1,1}) do
			b.drum(.40*hw,.06*hw,P(s*.25,.27,-.525)*Y90,"brass","Aro")
			table.insert(r.eyes,b.drum(.28*hw,.07*hw,P(s*.25,.27,-.545)*Y90,"eyes","Olho"))
		end
		b.box(S(.06,.06,1.0),P(0,.71,.12),"rust","Solda")
		b.rivet(P(.36,.43,-.61))
		b.rivet(P(-.36,.43,-.61))
	elseif style == 2 then
		-- Fenda única de mira, queixo em quilha e antenas varridas.
		table.insert(r.eyes,b.box(S(.88,.07,.05),P(0,.27,-.53),"eyes","Visor"))
		b.box(S(.46,.26,.26),P(0,-.58,-.44)*A(math.pi/4,0,0),"paint","Queixo")
		b.box(S(.12,.30,1.2),P(0,.78,.16)*A(-.15,0,0),"frame","Quilha")
		for _,s in ipairs({-1,1}) do
			local horn = P(s*.62,.60,.30)*A(1.0,0,-s*.25)
			b.box(S(.10,.80,.18),horn,"paint","Antena")
			b.box(S(.11,.22,.19),horn*C(0,.38*hw,0),"lamp","Sinal")
		end
	elseif style == 3 then
		-- Capacete com pala larga e olho de ciclope.
		b.box(S(1.46,.12,1.30),P(0,.75,-.10),"paint","Pala")
		b.drum(.44,.10,P(0,.25,-.53)*Y90,"dark","Órbita")
		table.insert(r.eyes,b.drum(.30,.06,P(0,.25,-.59)*Y90,"eyes","Olho"))
		b.drum(.13,.05,P(0,.25,-.62)*Y90,"white","Pupila")
		for _,s in ipairs({-1,1}) do
			b.box(S(.22,.56,.24),P(s*.56,-.20,-.52)*A(-.22,0,-s*.20),"tread","Grade de proteção")
		end
	else
		-- Coroa de chefe: crista central e pontas laterais com neon.
		for _,s in ipairs({-1,1}) do
			table.insert(r.eyes,b.box(S(.34,.085,.05),P(s*.22,.26,-.535)*A(0,0,s*.30),"eyes","Olho"))
			local spike = P(s*.36,.82,.10)*A(-.20,0,-s*.42)
			b.box(S(.13,.62,.30),spike,"frame","Coroa")
			b.box(S(.14,.18,.31),spike*C(0,.29*hw,0),"lamp","Ponta")
		end
		b.box(S(.16,.78,.92),P(0,.98,.12)*A(-.25,0,0),"trim","Crista")
		b.box(S(.06,.70,.06),P(0,.98,-.36)*A(-.25,0,0),"lamp","Gume")
		b.box(S(.18,.18,.05),P(0,.48,-.62)*A(0,0,.785),"lamp","Diadema")
	end
	if tier >= 3 then b.box(S(.10,.05,.88),P(0,.715,.14),"lamp","Fibra") end
	-- Cilindros do pescoço: camisa presa ao tronco, haste presa à cabeça.
	local nb = mount(group,spine,L)
	r.neck = {}
	for i=1,2 do
		r.neck[i] = {nb.sleeve(.18,.42,"frame","Camisa do pescoço"),b.sleeve(.11,.42,"steel","Haste do pescoço"),.42,.42}
	end
end

-- Ombreira, braço, antebraço e manopla formam um único item do inventário.
-- A cabeça de cada ferramenta tem seu próprio motor. A manopla original
-- continua exatamente igual nos encaixes que usam o modelo de fábrica.
local function toolHead(group,hand,side,L,id,s)
	local b=mount(group,hand,L)
	b.drum(1.04,.76,C(0,0,.08)*Y90,"frame","Engate")
	b.drum(1.12,.17,C(0,0,-.19)*Y90,"brass","Trava")
	local rotor
	side.motor,rotor=joint(group,hand,"Ferramenta")
	side.tool=id
	local g=mount(group,rotor,L)
	local length
	if id=="Marreta" then
		length=1.7
		g.box(V(1.34,1.54,1.29),C(0,0,-.82),"paint","Marreta")
		g.box(V(1.5,1.66,.20),C(0,0,-1.55),"tread","Bigorna")
		for _,sign in {-1,1} do
			g.box(V(1.47,.18,1.32),C(0,sign*.49,-.84),"frame","Cinta")
			g.box(V(1.20,.08,.05),C(0,sign*.48,-1.66),"lamp","Friso")
			g.drum(.78,.11,C(sign*.70,0,-.84),"dark","Cubo")
			g.drum(.51,.16,C(sign*.75,0,-.84),"brass","Contrapeso")
		end
		for j=-1,1 do
				g.box(V(.24,.70,.06),C(j*.35,0,-1.67)*A(0,0,-.29),"brass","Dente")
		end
		side.beacon=g.drum(.25,.09,C(s*.85,0,-.84),"lamp","Pulso")
	elseif id=="Broca" then
		length=2.34
		g.drum(1.27,.34,C(0,0,-.39)*Y90,"paint","Broca")
		side.beacon=g.drum(1.16,.09,C(0,0,-.6)*Y90,"lamp","Indutor")
		-- Dois filetes helicoidais cônicos com dentes de metal alternados.
		for j=0,7 do
			local radius=.52-j*.061
			local z=-.73-j*.201
			g.drum(radius*2,.23,C(0,0,z)*Y90,j%2==0 and "steel" or "dark","Espiral")
			for _,a in {0,math.pi} do
				g.box(V(.22,.13,.32),C(0,0,z)*A(0,0,a+j*.64)*C(0,radius,0)*A(0,.55,.1),"brass","Corte")
			end
		end
	else
		length=1.35
		b.drum(1.21,.47,C(0,0,-.44)*Y90,"paint","Pistão")
		g.drum(.62,1.45,C(0,0,-.31)*Y90,"steel","Êmbolo")
		side.beacon=g.drum(.84,.14,C(0,0,-.81)*Y90,"lamp","Indutor")
		g.box(V(1.24,.96,.28),C(0,0,-1.02),"frame","Punho de pistão")
		for j=-1,1 do
			g.box(V(.36,.91,.34),C(j*.4,0,-1.19),"brass","Batedor")
			g.box(V(.24,.09,.05),C(j*.4,.18,-1.37),"lamp","Indicador")
		end
		for _,x in {-.43,.43} do
			g.rod(V(x,0,.18),V(x,0,-1.05),.14,"steel","Guia")
		end
	end
	side.color=side.beacon.Color
	local tip=Instance.new("Attachment")
	tip.Name,tip.Position,tip.Parent="Impacto",V(0,0,-length),rotor
end


local function armature(r,spec,group,s,upper,lower,hand,chest)
	local style = r.style
	local L = look(spec,group.Name,style)
	local tier = L.tier
	local sc = gloveScale[style]
	local side = r[s==-1 and 1 or 2]
	local b = mount(group,chest,L)
	local c = C(s*(chassis[style][1]+.06),.62,0)
	b.drum(1.0*sc,.95,c,"frame","Rotor")
	b.drum(1.10*sc,.12,c*C(s*.50,0,0),"trim","Tampa")
	b.drum(.56*sc,.05,c*C(s*.58,0,0),"lamp","Anel")
	-- Ombreira chanfrada em três lados, com lâmina inferior sobreposta.
	local pad = c*C(s*.06,.55*sc+.05,0)*A(0,0,-s*.22)
	b.box(V(1.30*sc,.34,1.40*sc),pad,"paint","Ombreira")
	b.wedge(V(1.40*sc,.34,.24),pad*slope(V(s*(.65*sc+.12),0,0),Vector3.yAxis,V(s,0,0)),"paint","Chanfro")
	b.wedge(V(1.30*sc,.34,.22),pad*C(0,0,-(.70*sc+.11)),"paint","Chanfro")
	b.wedge(V(1.30*sc,.34,.22),pad*C(0,0,(.70*sc+.11))*A(0,math.pi,0),"paint","Chanfro")
	b.box(V(1.0*sc,.18,1.30*sc),pad*C(s*.40*sc,-.22,0)*A(0,0,-s*.25),"trim","Lâmina")
	b.drum(.11,.06,pad*C(-s*.30*sc,.18,-.40*sc)*Z90,"bolt","Rebite")
	b.drum(.11,.06,pad*C(-s*.30*sc,.18,.40*sc)*Z90,"bolt","Rebite")
	local plate = c*C(s*.02,-.04,-(.50*sc+.05))
	b.box(V(.86*sc,.66,.12),plate,"paint","Para-choque")
	if s==1 then badge(b,plate*C(0,0,-.07),spec.number or 7)
	else graphic(b,plate*C(0,0,-.07),spec.decal) end
	if style==1 then
		for k=-1,1,2 do
			b.box(V(.12,.05,1.20*sc),pad*C(k*.28,.18,0)*A(0,-.30,0),"brass","Sinalização")
		end
	elseif style==2 then
		local fin = pad*C(s*.10,.60,.20)*A(.50,0,-s*.55)
		b.box(V(.18,1.15,.60),fin,"frame","Aleta")
		b.box(V(.19,.20,.61),fin*C(0,.50,0),"lamp","Ponta")
	elseif style==3 then
		b.box(V(1.56*sc,.24,1.56*sc),pad*C(0,.27,0),"trim","Blindagem")
		b.box(V(.28,.50,1.50*sc),pad*C(s*.84*sc,-.22,0)*A(0,0,s*.20),"tread","Saia")
	elseif style==4 then
		for k=1,2 do
			local spur = pad*C(s*(.05+.30*k),.28+.16*k,.15)*A(.40,0,-s*(.36+.20*k))
			b.box(V(.22,1.0,.36),spur,"frame","Espora")
			b.box(V(.23,.34,.37),spur*C(0,.33,0),"lamp","Lâmina")
		end
	end
	if tier>=4 then b.box(V(1.06*sc,.05,.05),pad*C(0,-.19,-(.70*sc+.12)),"lamp","Fibra") end

	-- Braço: cilindro do bíceps, braçal e mangueira em dois gomos.
	b = mount(group,upper,L)
	b.drum(.60,1.10,C(0,-.80,0)*Z90,"frame","Bíceps")
	b.box(V(.72,.80,.70),C(s*.04,-.84,-.02),"paint","Braçal")
	b.box(V(.14,.66,.56),C(s*.42,-.84,-.02),"trim","Placa")
	b.drum(.11,.06,C(s*.505,-.62,-.02),"bolt","Rebite")
	local hose = V(-s*.30,-.80,.44)
	b.rod(V(-s*.24,-.12,.30),hose,.14,"rubber","Mangueira")
	b.rod(hose,V(-s*.20,-1.52,.30),.14,"rubber","Mangueira")
	local sleeve = b.sleeve(.22,.72,"frame","Camisa do tríceps")

	-- Antebraço: tambor do cotovelo exposto, manga blindada e punho com LED.
	b = mount(group,lower,L)
	b.drum(.68,.84,C(),"dark","Cotovelo")
	b.drum(.46,.10,C(s*.44,0,0),"trim","Tampa")
	b.drum(.20,.10,C(s*.51,0,0),"steel","Eixo")
	b.drum(.30,.10,C(-s*.44,0,0),"steel","Eixo interno")
	b.drum(.66,1.30,C(0,-.90,0)*Z90,"rubber","Antebraço interno")
	b.box(V(.98*sc,1.0,.96*sc),C(0,-1.12,0),"paint","Manga")
	if style==3 then
		b.box(V(.26,1.25,1.30),C(s*(.49*sc+.18),-1.05,0),"paint","Escudo")
		b.box(V(.10,.22,1.32),C(s*(.49*sc+.32),-.92,0),"trim","Cinta")
	else
		b.box(V(.16,.86,.70*sc),C(s*(.49*sc+.06),-1.10,0),"trim","Guarda")
		b.drum(.11,.06,C(s*(.49*sc+.155),-.80,0),"bolt","Rebite")
		b.drum(.11,.06,C(s*(.49*sc+.155),-1.40,0),"bolt","Rebite")
	end
	b.box(V(1.06*sc,.15,1.04*sc),C(0,-1.68,0),"trim","Bracelete")
	b.box(V(.56*sc,.07,.05),C(0,-1.68,-(.52*sc+.01)),"lamp","Carga")
	for k=-1,1,2 do
		b.rod(V(k*.22,-.50,.54*sc),V(k*.22,-1.60,.54*sc),.11,"steel","Haste")
	end
	side.elbow = {sleeve,b.sleeve(.13,.70,"steel","Haste do tríceps"),.72,.70}

	local id=spec.models and spec.models[group.Name]
	if id=="Marreta" or id=="Broca" or id=="Pistao" then
		toolHead(group,hand,side,L,id,s)
		return
	end
	-- Manopla: punho fechado, quatro nós blindados, polegar e eixo dos dedos.
	b = mount(group,hand,L)
	b.box(V(1.12,.98,.98)*sc,C(),"dark","Punho")
	b.box(V(1.20,.40,.86)*sc,C(V(0,.33,.08)*sc),"paint","Manopla")
	for k=1,4 do
		local knuckle = C(V((k-2.5)*.285,.06,-.60+.03*math.abs(k-2.5))*sc)*A(-.08,0,0)
		b.box(V(.27,.56,.36)*sc,knuckle,"trim","Nó")
	end
	b.box(V(1.0,.06,.10)*sc,C(V(0,.36,-.60)*sc),"lamp","Ignição")
	b.box(V(.30,.56,.66)*sc,C(V(-s*.62,-.18,-.16)*sc)*A(-.10,0,s*.25),"trim","Polegar")
	b.drum(.20*sc,1.16*sc,C(V(0,-.34,-.50)*sc),"frame","Eixo dos dedos")
	b.drum(.78*sc,.30,C(V(0,-.02,.52)*sc)*Y90,"frame","Punho do pulso")
	b.drum(.60,.14,C(V(s*.60,.06,.04)*sc),"dark","Circuito")
	b.drum(.36,.06,C(V(s*.60,.06,.04)*sc+V(s*.09,0,0)),"lamp","Circuito")
	-- Ponto de contato real da manopla para efeitos de impacto.
	local tip = Instance.new("Attachment")
	tip.Name, tip.Position, tip.Parent = "Impacto", V(0,.06,-.82)*sc, hand
end

local function suspension(r,spec,group,s,upper,lower,foot)
	local L = look(spec,group.Name,r.style)
	local scale = legScale[r.style]
	local side = r[s==-1 and 1 or 2]
	local b = mount(group,upper,L)
	b.drum(.80,.88,C(),"dark","Articulação")
	b.drum(.50,.14,C(.47*s,0,0),"trim","Mancal")
	b.drum(.24,.18,C(.50*s,0,0),"steel","Eixo")
	b.drum(.70,1.30,C(0,-.82,0)*Z90,"frame","Fêmur")
	local thigh = C(0,-.80,-.16)*A(-.10,0,s*.06)
	b.box(V(.92*scale,.92,.56),thigh,"paint","Coxa")
	b.box(V(.94*scale,.12,.10),thigh*C(0,-.30,-.29),"trim","Cinta")
	b.box(V(.14,.78,.72),C(s*(.46*scale+.06),-.82,0),"trim","Placa lateral")
	b.drum(.11,.06,C(s*(.46*scale+.145),-.56,0),"bolt","Rebite")
	b.drum(.30,.20,C(s*.56*scale,-.94,.16),"steel","Pino superior")
	local sleeve = b.sleeve(.24,.79,"frame","Camisa do amortecedor")
	b = mount(group,lower,L)
	side.knee = {sleeve,b.sleeve(.16,.77,"steel","Êmbolo do amortecedor"),.79,.77}
	b.drum(.28,.24,C(s*.50*scale,-.72,.31),"trim","Pino inferior")
	b.drum(.88,1.0*scale,C(),"dark","Joelho")
	b.drum(.60,.16,C(s*.53*scale,0,0),"trim","Tampa")
	b.drum(.32,.18,C(s*.56*scale,0,0),"lamp","Rolamento")
	local cap = C(0,-.04,-.50)*A(.25,0,0)
	b.box(V(.84*scale,.52,.32),cap,"paint","Joelheira")
	b.wedge(V(.84*scale,.16,.32),cap*C(0,.34,0),"paint","Chanfro")
	b.drum(.62,1.40,C(0,-.86,0)*Z90,"frame","Tíbia")
	local greave = C(0,-.88,-.33)*A(-.10,0,0)
	b.box(V(.98*scale,.98,.50),greave,"paint","Canela")
	b.box(V(.86*scale,.18,.10),greave*C(0,.26,-.27),"trim","Estribo")
	b.rivet(greave*C(.32*scale,-.30,-.25))
	b.rivet(greave*C(-.32*scale,-.30,-.25))
	b.box(V(.78*scale,.80,.40),C(0,-.80,.30),"frame","Panturrilha")
	for k=-1,1,2 do
		b.rod(V(k*.30,-.25,.55),V(k*.30,-1.45,.55),.15,"steel","Haste")
		b.rod(V(k*.30,-.30,.55),V(k*.30,-.82,.55),.26,"frame","Camisa")
	end
	if r.style==3 then
		b.box(V(1.24*scale,.32,.70),greave*C(0,-.30,.03),"tread","Reforço")
	elseif r.style==2 then
		b.box(V(.11,.96,.26),greave*C(.42*s,.07,-.16)*A(-.16,0,-s*.16),"lamp","Estabilizador")
	elseif r.style==4 then
		b.box(V(.46,.46,.07),cap*C(0,.02,-.18)*A(0,0,.785),"brass","Brasão")
	end
	local id=spec.models and spec.models[group.Name]
	if id=="Blindada" then
		for i=-1,1 do
			local cf=greave*C(0,i*.34,-.36)*A(.14,0,0)
			b.box(V(1.18*scale,.33,.28),cf,"tread","Blindagem")
			b.box(V(.99*scale,.06,.035),cf*C(0,.1,-.15),"brass","Friso")
		end
	elseif id=="Industrial" then
		for i=-1,1,2 do
			b.drum(.19,1.17,greave*C(i*.39*scale,0,-.35)*Z90,"steel","Amortecedor")
			b.drum(.23,.56,greave*C(i*.39*scale,-.22,-.35)*Z90,"brass","Mancal")
		end
	elseif id=="Leve" then
		for i=-1,1 do
			b.wedge(V(.12,.52,.82),greave*C(s*.55*scale,i*.26,.07)*A(.5,0,0),"lamp","Aleta")
		end
	end
	if L.tier>=3 then b.box(V(.60,.06,.08),greave*C(0,-.05,-.26),"lamp","Fibra") end
	b = mount(group,foot,L)
	b.drum(.66,.92*scale,C(),"dark","Tornozelo")
	b.drum(.44,.12,C(s*.50*scale,0,0),"steel","Eixo")
	b.box(V(1.22*scale,.18,1.92),C(0,-.38,-.25),"rubber","Sola")
	b.box(V(1.14*scale,.42,1.72),C(0,-.09,-.25),"tread","Bota")
	b.box(V(1.12*scale,.44,.82),C(0,-.04,-.74)*A(-.16,0,0),"paint","Biqueira")
	b.box(V(.78*scale,.10,.12),C(0,-.12,-1.17),"trim","Batente")
	b.box(V(.90*scale,.32,.30),C(0,-.14,.66),"trim","Calcanhar")
end

local function assemble(parent,cf,spec,only)
	spec = spec or {}
	local root = frame(nil,"Boxeador")
	local origin = part("Base",V(.2,.2,.2),cf,dark)
	origin.Transparency,origin.Anchored,origin.Parent = 1,true,root
	root.PrimaryPart = origin
	local style = math.clamp(math.floor(tonumber(spec.style) or 1),1,4)
	local r = { style = style, eyes = {}, leds = {}, neck = {} }
	spec = table.clone(spec)
	spec.style = style
	rigs[root] = r
	-- Ao substituir o modelo da oficina, liberar os motores do conjunto anterior.
	if game then
		root.Destroying:Once(function() rigs[root] = nil end)
	end
	local body = frame(root,"Torso")
	local hips,spine,head
	r.pelvis,hips = joint(body,origin,"Quadril")
	r.chest,spine = joint(body,hips,"Tronco")
	local cap = frame(root,"Head")
	r.head,head = joint(cap,spine,"Pescoço")
	if not only or only=="Torso" then torso(r,spec,body,spine,hips) end
	if not only or only=="Core" then core(r,spec,frame(root,"Core"),spine) end
	if not only or only=="Head" then helmet(r,spec,cap,head,spine) end
	-- Centro do reator, para efeitos de carga e de nocaute.
	local heart = Instance.new("Attachment")
	heart.Name, heart.Position, heart.Parent = "Nucleo", V(0,-.02,-.95), spine
	for i=1,2 do
		local prefix,s = i==1 and "Left" or "Right", i==1 and -1 or 1
		local arm,leg = frame(root,prefix.."Arm"),frame(root,prefix.."Leg")
		local side = {}
		r[i] = side
		local a,b,c
		side.thigh,a = joint(leg,hips,prefix.."Hip")
		side.shin,b = joint(leg,a,prefix.."Knee")
		side.foot,c = joint(leg,b,prefix.."Ankle")
		if not only or only==prefix.."Leg" then suspension(r,spec,leg,s,a,b,c) end
		side.arm,a = joint(arm,spine,prefix.."Shoulder")
		side.fore,b = joint(arm,a,prefix.."Elbow")
		side.fist,c = joint(arm,b,prefix.."Wrist")
		if not only or only==prefix.."Arm" then armature(r,spec,arm,s,a,b,c,spine) end
	end
	Robot.pose(root,"Idle",0,0)
	-- A primeira imagem deve sair montada mesmo antes do primeiro
	-- passo de física e em visualizações estáticas do Studio.
	local function place(bone)
		for _,child in ipairs(bone:GetChildren()) do
			if child:IsA("Motor6D") then
				child.Part1.CFrame = bone.CFrame*child.C0
				place(child.Part1)
			end
		end
	end
	place(origin)
	for _,node in ipairs(root:GetDescendants()) do
		if node:IsA("Weld") then node.Part1.CFrame = node.Part0.CFrame*node.C0 end
	end
	root.Parent = parent
	return root
end

function Robot.build(parent,cf,spec)
	return assemble(parent,cf,spec)
end

-- Gera a geometria de um único encaixe. O esqueleto temporário resolve a posição
-- dos pistões e soldas fora da cena. Só as peças visíveis vão para o visor.
function Robot.piece(parent,spec,key)
	local rig=assemble(nil,CFrame.identity,spec,key)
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
	rigs[rig]=nil
	rig:Destroy()
	local center=(hi+lo)*.5
	for _,p in ipairs(piece:GetChildren()) do p.CFrame=p.CFrame-center end
	piece.Parent=parent
	return piece,(hi-lo).Magnitude*.5
end

return Robot
