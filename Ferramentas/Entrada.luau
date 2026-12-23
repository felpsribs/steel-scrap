-- Executa a câmera, os motores dos modelos e o relógio sem renderização ou rede.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local g=r.deserializePlace(fs.readFile("Steel Scrap.rbxl"))
local function load(obj)
	return luau.load(obj.Source,{environment=table.clone(r),debugName=obj.Name})()
end
local shared=g.ReplicatedStorage.Steel
local C,Robot,Entrada=load(shared.Config),load(shared.Robot),load(g.StarterPlayer.StarterPlayerScripts.Entrada)
local View=load(g.StarterPlayer.StarterPlayerScripts.BoxingView)
local V=r.Vector3.new
local timing=C.Entrance
local duration=2*(timing.walk+timing.pose)
local center=V(1200,3,0)
assert(not g.Workspace.StreamingEnabled)
for _,box in {"03 • Box azul","04 • Box vermelho"} do
	local tapete=g.Workspace.SteelWorld.Arena[box].Tapete
	assert(math.abs(tapete.CFrame.Position.X-1200)>20)
end
local function motors(model)
	local list={}
	for _,o in model:GetDescendants() do
		if o:IsA("Motor6D") then list[o.Part1.Name]=o end
	end
	return list
end
local function point(m,side,arm)
	local base=m.Quadril.C0
	local seq=arm and {"Shoulder","Elbow","Wrist"} or {"Hip","Knee","Ankle"}
	if arm then base*=m.Tronco.C0 end
	for _,id in seq do base*=m[side..id].C0 end
	return base.Position
end
local transitions=0
for style=1,4 do
	local spec={style=style,parts={},color=C.Paints[1],number=7,decal=1}
	for _,slot in C.Slots do spec.parts[slot.key]=style end
	local bot=Robot.build(nil,r.CFrame.identity,spec)
	local m=motors(bot)
	local gait={weight=0,phase=0,dir=V(),hitSide=1,impact=.93}
	local function headAfter(hitAge,force)
		gait.impact=force
		Robot.pose(bot,"Idle",0,1,hitAge,gait)
		return (m.Quadril.C0*m.Tronco.C0*m["Pescoço"].C0).Position
	end
	local idle=headAfter(1,1)
	local jab=(headAfter(.066,.93)-idle).Magnitude
	local heavy=(headAfter(.066,1.38)-idle).Magnitude
	local block=(headAfter(.066,.31)-idle).Magnitude
	assert(jab>.7 and heavy>jab and jab>block and (headAfter(.7,1.38)-idle).Magnitude<.001)
	local function handAt(action,t,side)
		Robot.pose(bot,action,t,1,1,gait)
		return point(m,side or "Right",true)
	end
	for _,pair in {{.2,.35},{.51,.67}} do
		local out=handAt("Beckon",pair[1])
		local back=handAt("Beckon",pair[2])
		assert(back.Y>out.Y+.8 and back.Z>out.Z+1.4,"Chamada incompleta")
	end
	for _,emote in C.Emotes do
		for _,side in {"Left","Right"} do
			local guard=handAt("Idle",0,side)
			for _,t in {0,1} do
				assert((handAt(emote.action,t,side)-guard).Magnitude<.001,"Salto na guarda")
			end
		end
	end
	assert(handAt("Victory",.48).Y>8.5 and handAt("Victory",.48,"Left").Y<6)
	assert(handAt("Victory",1).Y>8 and handAt("Victory",1,"Left").Y>8)
	local base=r.CFrame.lookAt(center,center+V(0,0,-1))
	local scene={side=2,pos={V(),V(0,0,-6)},state={phase="End",winner=1,a={hp=10},b={hp=0}}}
	for j=0,90 do
		local t=j/90
		Robot.pose(bot,"Victory",t,t*(C.Combat.finish-C.Combat.fallTime),1,gait)
		for _,side in {"Left","Right"} do
			assert(math.abs(point(m,side,false).Y-.47)<.001,"Pé sem apoio")
			for _,screen in {r.Vector2.new(390,844),r.Vector2.new(1280,720)} do
				local view,_,fov=View.shot(scene,center,screen,1/60,0,t)
				local p=view:PointToObjectSpace(base*point(m,side,true))
				local h=-p.Z*math.tan(math.rad(fov/2))
				assert(math.abs(p.X)+.85<h*screen.X/screen.Y and math.abs(p.Y)+.85<h,"Vitória fora do quadro")
			end
		end
	end
	local function grounded(progress)
		gait.restart=progress
		Robot.pose(bot,"KO",1,1,1,gait)
		return (m.Quadril.C0*m.Tronco.C0*m["Pescoço"].C0).Position
	end
	local down,braced=grounded(0),grounded(.9)
	assert(braced.Y>down.Y+.2 and braced.Y<idle.Y)
	-- Interrupções no meio da pose, inclusive com a mão ainda estendida.
	-- Compara a distância no primeiro quadro e a posição final no contato.
	for _,fps in {30,60,120} do
		for _,from in {"Cross","Overdrive","Dodge","Block","Stunned"} do
			local function arm(active,action,t,clock)
				Robot.pose(bot,action,t,clock,1,active)
				return point(m,"Right",true)
			end
			local previous={weight=0,phase=0,dir=V(),continuous=true,slip=-1,brace=from=="Block" and 1 or 0}
			local frozen=arm(previous,from,.57,1)
			previous.brace=0
			local dt=1/fps
			local jab=C.Moves.Left
			local direct={weight=0,phase=0,dir=V()}
			local unblended=arm(direct,"Right",dt/jab.time,1+dt)
			local after=arm(previous,"Right",dt/jab.time,1+dt)
			assert((after-frozen).Magnitude<(unblended-frozen).Magnitude*.65,from)
			local contact=1+jab.contact*jab.time
			local target=arm(direct,"Right",jab.contact,contact)
			local reached=arm(previous,"Right",jab.contact,contact)
			assert((reached-target).Magnitude<.001,"Contato atrasado")
			transitions+=1
		end
	end
	local previous={}
	for j=0,120 do
		local t=j/120
		Robot.pose(bot,"Walk",t,t*timing.walk)
		local distance=Robot.walkDistance(t)
		local supported=false
		for _,side in {"Left","Right"} do
			local p=point(m,side,false)-V(0,0,distance)
			assert(p.Y>=.469 and p.Y<1.1,"Pé fora da passada")
			if p.Y<.471 and previous[side] and (previous[side]-p).Magnitude<.001 then supported=true end
			previous[side]=p
		end
		assert(j==0 or supported,"Falta apoio no chão")
	end
	local hands={}
	for id=1,#C.Poses do
		Robot.entrance(bot,C.Poses,id,1,3)
		local pos=point(m,"Right",true)
		for _,other in hands do assert((pos-other).Magnitude>1,"Gestos indistintos") end
		table.insert(hands,pos)
	end
	for _,id in {0,99,"erro"} do
		Robot.entrance(bot,C.Poses,id,1,3)
		assert((point(m,"Right",true)-hands[1]).Magnitude<.001)
	end
	bot:Destroy()
end
print("PASS |",transitions,"interrupções a 30, 60 e 120 Hz, com a luva no alvo no contato")
print("PASS | Provocação Pode vir e apoio das manoplas durante a recuperação nos quatro chassis")
print("PASS | Retorno dos quatro emotes, apoio dos pés e enquadramento da vitória em retrato e paisagem")
print("PASS | Quatro chassis, apoio a cada amostra, três poses distintas e reserva")
for _,side in {1,2} do
	local camera={ViewportSize=r.Vector2.new(1280,720)}
	local s={side=side,lado=side==1 and {-1,1} or {1,-1},info={{name="A",pose=3},{name="B"}},
		plate={Destroy=function()end},nameplate={},corner={},caption={},edge={},gesture={},hud={},
		models={{PrimaryPart={}},{PrimaryPart={}}}}
	local called={}
	local trace={
		walkDistance=Robot.walkDistance,
		pose=function(model,action,t) called={model,action,t} end,
		entrance=function(model,poses,id,t) called={model,poses[C.poseId(id)].action,t} end,
	}
	for frame=0,810 do
		local t=duration*frame/810
		local remaining=duration-t
		local idx=frame<405 and side or 3-side
		local walking=frame%405<240 and frame~=810
		Entrada.apply(s,camera,remaining,t,trace,C)
		assert(called[1]==s.models[idx] and s.nameplate.Text==s.info[idx].name)
		assert(called[2]==(walking and "Walk" or idx==1 and "Overdrive" or "SteelGuard"),frame)
		assert(called[3]>=0 and called[3]<=1)
		local eye=camera.CFrame.Position
		assert(math.abs(eye.X-1200)>12.35*C.Ring.scale)
		local base=s.models[idx].PrimaryPart.CFrame
		assert(base.LookVector.X*s.lado[idx]<-.99)
		local dist=(base.Position.X-1200)*s.lado[idx]
		assert(dist>=29*C.Ring.scale-8.001 and dist<=29*C.Ring.scale+.001)
		assert((center-base.Position):Dot(base.LookVector)>0)
	end
	camera.ViewportSize=r.Vector2.new(390,844)
	for _,reduced in {false,true} do
		s.reduced=reduced
		for _,remaining in {.25,duration*.5+.25} do
			Entrada.apply(s,camera,remaining,duration-remaining,trace,C)
			local root=called[1].PrimaryPart.CFrame
			for _,x in {-4.6,4.6} do
				local p=camera.CFrame:PointToObjectSpace(root*V(x,6.84,-1.03))
				local half=-p.Z*math.tan(math.rad(camera.FieldOfView*.5))*390/844
				assert(math.abs(p.X)<half,"Luva fora do quadro na vertical")
			end
		end
	end
	Entrada.finish(s,center)
	assert(not s.plate and s.hud.Visible)
	for i=1,2 do
		assert((s.models[i].PrimaryPart.CFrame.Position-center-V(3.25*s.lado[i],0,0)).Magnitude<.001)
	end
end
print("PASS | 1.622 amostras de câmera, jogador antes do rival nos dois lados, corte para o ringue")

