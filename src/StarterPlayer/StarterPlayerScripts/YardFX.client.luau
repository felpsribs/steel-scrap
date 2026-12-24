-- Efeitos de proximidade. O servidor só replica a posição e o estado de jogo.
local Players=game:GetService("Players")
local input=game:GetService("UserInputService")
local tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local world=workspace:WaitForChild("SteelWorld")
local X=require(game:GetService("ReplicatedStorage"):WaitForChild("Steel"):WaitForChild("Expansao"))
local rng=Random.new()
local V,F=Vector3.new,CFrame.new
local hex=Color3.fromHex
local amber,blue,gold=hex("FF972F"),hex("8BEFFF"),hex("FFE289")
local catalog={}
local radius={Stack=226,Crown=174,Live=62,Fault=52,Arc=50,Steam=61,Fire=104,Lamp=78,
	Wire=46,Sheet=54,Drip=38,Ore=46,Prize=220,Portal=72,Shop=48}
local function watch(p)
	if not p:IsA("BasePart") or catalog[p] then return end
	local kind=p:GetAttribute("YardFX")
	if p.Name=="Curto" then kind="Shop" end
	if p.Name=="Portal_Shop" then
		if p:IsDescendantOf(world.Yard) then kind="Portal" end
	end
	if not radius[kind] then return end
	catalog[p]={p=p,kind=kind,cf=p.CFrame,alpha=p.Transparency,next=0,parts={},phase=rng:NextNumber(0,5)}
end
local function make(o,cls,parent)
	local a=Instance.new(cls)
	a.Parent=parent or o.p
	table.insert(o.parts,a)
	return a
end
local function sound(o,file,vol,pitch)
	local s=Instance.new("Sound")
	s.Parent=o.anchor
	s.SoundId="rbxasset://sounds/"..file
	s.Volume,s.PlaybackSpeed,s.RollOffMaxDistance=vol,pitch,54
	s:Play()
	game:GetService("Debris"):AddItem(s,3)
	return s
end
local function emitter(o,tex,rate,life,speed,a,b,col)
	local e=make(o,"ParticleEmitter",o.anchor)
	e.Texture="rbxasset://textures/particles/"..tex
	e.Rate,e.Lifetime,e.Speed=rate,NumberRange.new(life*.72,life),NumberRange.new(speed*.7,speed)
	e.Size,e.Color=NumberSequence.new(a,b),ColorSequence.new(col)
	e.Transparency=NumberSequence.new(.21,1)
	e.SpreadAngle=Vector2.new(13,13)
	e.Rotation,e.RotSpeed=NumberRange.new(0,360),NumberRange.new(-40,40)
	return e
end
local function light(o,c,range,intensity)
	local l=make(o,"PointLight",o.anchor)
	l.Color,l.Range,l.Brightness=c,range,intensity
	o.light=l
end
local function link(o,a,b,w,c)
	local beam=make(o,"Beam")
	beam.Attachment0,beam.Attachment1=a,b
	beam.Width0,beam.Width1=w,w*.72
	beam.Color,beam.LightEmission,beam.FaceCamera=ColorSequence.new(c),1,true
	beam.Transparency=NumberSequence.new(.12,.54)
	beam.Segments=1
	return beam
end
local function setup(o,small)
	local p,t=o.p,o.kind
	o.active=true
	o.anchor=make(o,"Attachment")
	o.anchor.WorldCFrame=F(p.Position)
	local rate=small and .5 or 1
	if t=="Lamp" or t=="Wire" or t=="Sheet" then
		local speed=rng:NextNumber(1.65,3.15)
		local angle=t=="Sheet" and .048 or .027
		local pivot=t=="Lamp" and 1.25 or 0
		local delta=F(0,pivot,0)*CFrame.Angles(angle,0,angle)*F(0,-pivot,0)
		if t=="Wire" then delta=F(0,.05,.09) end
		o.tw=tween:Create(p,TweenInfo.new(speed,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=o.cf*delta})
		o.tw:Play()
		if t=="Lamp" then light(o,gold,16,1.32) end
	elseif t=="Stack" or t=="Steam" then
		local big=t=="Stack"
		local e=emitter(o,"smoke_main.dds",rate*(big and 1.7 or 2.2),big and 8 or 2.2,big and 5 or 3,big and 7 or .74,big and 18 or 3.2,hex(big and "68605A" or "ECDDCF"))
		e.Transparency=NumberSequence.new(.67,1)
		e.Acceleration=V(1.1,.31,.14)
	elseif t=="Fire" then
		light(o,amber,17,1.9)
		local e=emitter(o,"fire_main.dds",16*rate,1.42,3.46,3.35,.25,amber)
		e.LightEmission=.91
		e.Rotation=NumberRange.new(-14,14)
		e.Color=ColorSequence.new(hex("FFB036"),hex("EC4F09"))
		e.Transparency=NumberSequence.new(.14,1)
		e.Acceleration=V(.58,.28,-.23)
		emitter(o,"smoke_main.dds",rate*1.7,3,3,1,3.3,hex("716A62"))
		emitter(o,"fire_sparks_main.dds",4*rate,1.39,5.2,.47,0,gold).LightEmission=1
	elseif t=="Drip" then
		local e=emitter(o,"SquareParticle.png",.72,1.18,.17,.13,.08,hex("18141B"))
		e.Acceleration=V(0,-14,0)
		e.Transparency=NumberSequence.new(.06,.2)
	elseif t=="Arc" then
		o.anchor.CFrame=F()
		light(o,blue,8,0)
		o.spark=emitter(o,"fire_sparks_main.dds",0,.69,14,1.12,.08,amber)
		o.spark.LightEmission,o.spark.Acceleration,o.spark.SpreadAngle=1,V(0,-47,0),Vector2.new(69,69)
		o.nodes,o.beams={},{}
		local last=o.anchor
		for j=1,5 do
			local a=make(o,"Attachment")
			o.nodes[j]=a
			o.beams[j]=link(o,last,a,.09,blue)
			o.beams[j].Enabled=false
			last=a
		end
		o.snap=make(o,"Sound")
		o.snap.SoundId="rbxasset://sounds/action_get_up.mp3"
		o.snap.RollOffMaxDistance,o.snap.Volume=39,.15
	elseif t=="Prize" then
		light(o,p.Color,19,2)
		local top=make(o,"Attachment")
		top.WorldPosition=p.Position+V(0,52,0)
		local beam=link(o,o.anchor,top,3.3,p.Color)
		beam.Transparency=NumberSequence.new(.18,1)
		emitter(o,"sparkles_main.dds",6*rate,1.3,6,1.75,.56,p.Color).LightEmission=1
		sound(o,"impact_explosion_03.mp3",.23,1.6)
	elseif t=="Ore" then
		o.anchor.WorldPosition=p.Position+V(0,1.64,0)
		o.ore=emitter(o,"sparkles_main.dds",rate*1.7,1.4,1.35,.76,.24,gold)
		o.ore.LightEmission=1
		o.deposit=nil -- o emissor novo precisa receber a cor do depósito atual
	elseif t=="Portal" then
		for _,a in p:GetChildren() do
			if a:IsA("Light") or a:IsA("ParticleEmitter") then a.Enabled=true end
		end
	elseif t~="Shop" then
		light(o,p.Color,t=="Crown" and 13 or 6,.5)
	end
end
local function stop(o)
	if o.tw then o.tw:Cancel() o.tw=nil o.p.CFrame=o.cf end
	o.creak=nil
	if o.light then o.light=nil end
	if o.kind=="Portal" then
		for _,a in o.p:GetChildren() do
			if a:IsA("Light") or a:IsA("ParticleEmitter") then a.Enabled=false end
		end
	elseif o.kind=="Shop" then
		local l=o.p:FindFirstChildOfClass("PointLight")
		if l then l.Brightness=0 end
	end
	o.mark,o.top=nil,nil
	for _,a in o.parts do a:Destroy() end
	table.clear(o.parts)
	o.active,o.next,o.untilTime=false,0,nil
	if o.p.Parent then o.p.Transparency=o.alpha end
end
local function tickFX(o,now,small)
	local p,t=o.p,o.kind
	if t=="Fire" then o.light.Brightness=rng:NextNumber(1.28,2.19)
	elseif t=="Ore" then
		local open=p:GetAttribute("Available")==true
		local id=p:GetAttribute("Kind") or (p:GetAttribute("Vein") and "Vein" or "Common")
		o.ore.Enabled=open
		if id~=o.deposit then
			o.deposit=id
			local info=X.Deposits[id]
			local color=id=="Vein" and blue or info and info.color or gold
			local rare=id=="Special" or id=="Relic"
			o.ore.Color=ColorSequence.new(color)
			o.ore.Rate=(rare and 7 or id=="Vein" and 4.5 or 1.9)*(small and .5 or 1)
			-- Raros ganham uma coluna curta de luz, sem PointLight, para achar de longe no celular.
			if o.mark then o.mark:Destroy() o.mark=nil end
			if rare then
				if not o.top then o.top=make(o,"Attachment") end
				o.top.WorldPosition=p.Position+V(0,id=="Relic" and 24 or 14,0)
				o.mark=link(o,o.anchor,o.top,id=="Relic" and 1.9 or 1.2,color)
				o.mark.Transparency=NumberSequence.new(.35,1)
			end
		end
		if o.mark then o.mark.Enabled=open end
	elseif t=="Shop" or t=="Arc" then
		local shop=t=="Shop"
		if now>=o.next then
			o.next=now+rng:NextNumber(1.7,shop and 6 or 4)
			o.untilTime=now+rng:NextNumber(.12,.26)
			local amount=rng:NextInteger(4,small and 9 or 19)
			if shop then
				p.ParticleEmitter:Emit(amount)
				p.Sound:Play()
			else
				o.spark:Emit(amount)
				o.snap.PlaybackSpeed=rng:NextNumber(1.77,2.28)
				o.snap:Play()
			end
		end
		local on=now<(o.untilTime or 0)
		local lamp=shop and p.PointLight or o.light
		lamp.Brightness=on and rng:NextNumber(.88,3.6) or 0
		if not shop then
			local gap=p:GetAttribute("Gap")
			for j,b in o.beams do
				b.Enabled=on
				if on then
					local d=j==5 and 0 or gap*.22
					o.nodes[j].Position=V(gap*j/5,rng:NextNumber(-1,1)*d,rng:NextNumber(-1,1)*d*.5)
				end
			end
		end
	elseif now>=o.next then
		if t=="Sheet" then
			if not o.creak then
				o.creak=make(o,"Sound")
				o.creak.SoundId="rbxasset://sounds/action_get_up.mp3"
				o.creak.Volume,o.creak.PlaybackSpeed,o.creak.RollOffMaxDistance=.11,.41,30
			end
			o.creak:Play()
			o.next=now+rng:NextNumber(6,13)
		elseif t=="Lamp" or t=="Crown" or t=="Live" or t=="Fault" then
			local on=t=="Live" or rng:NextNumber()<(t=="Lamp" and .82 or t=="Crown" and .76 or .43)
			p.Transparency=on and .05 or .84
			o.light.Brightness=on and (t=="Lamp" and 1.5 or .62) or .03
			if t=="Crown" then o.next=now+(on and .4 or rng:NextNumber(.6,1.4))
			elseif t=="Lamp" and on then o.next=now+rng:NextNumber(.6,2.8)
			else o.next=now+rng:NextNumber(.09,.34) end
		end
	end
end
-- Ao parar de costas para o batente, a câmera pode estar dentro da parede.
-- Reenquadra uma vez por aproximação, sem tomar o controle do personagem.
local gate,framed
local function returnGate(p)
	if p.Name=="Portal_Yard" and p:IsA("BasePart") then gate=p end
end
local function frameGate(root)
	if not gate or not gate.Parent or not root or (root.Position-gate.Position).Magnitude>11 then
		framed=false
		return
	end
	if framed or (root.Position-gate.Position).Magnitude>8.9 or root.AssemblyLinearVelocity.Magnitude>1 then return end
	local cam=workspace.CurrentCamera
	if not cam or cam.CameraType~=Enum.CameraType.Custom then return end
	local focus=cam.Focus.Position
	local localCam=gate.CFrame:PointToObjectSpace(cam.CFrame.Position)
	if localCam.Z<.9 and (cam.CFrame.Position-focus).Magnitude>4 then
		local offset=gate.CFrame:VectorToWorldSpace(V(-3,3.5,9))
		cam.CFrame=CFrame.lookAt(focus+offset,focus)
		framed=true
	end
end
world:WaitForChild("Yard")
world.DescendantAdded:Connect(returnGate)
gate=world:FindFirstChild("Portal_Yard",true)
world.DescendantAdded:Connect(watch)
world.DescendantRemoving:Connect(function(p)
	local o=catalog[p]
	if o then if o.active then stop(o) end catalog[p]=nil end
end)
for _,p in world:GetDescendants() do watch(p) end
-- Poeira numa faixa local, sem replicar o volume no servidor.
local air=Instance.new("Part")
air.Name,air.Anchored,air.Transparency="Poeira",true,1
air.CanCollide,air.CanTouch,air.CanQuery,air.CastShadow=false,false,false,false
air.Size,air.Parent=V(48,16,48),workspace
local wind={p=air,parts={}}
local dust=emitter(wind,"SquareParticle.png",7,5,1.32,.09,.03,gold)
dust.LightEmission,dust.Acceleration=.34,V(.81,-.36,.12)
local haze=emitter(wind,"smoke_main.dds",.73,6,1,4,9,hex("D49B69"))
haze.Transparency,haze.Acceleration=NumberSequence.new(.88,1),V(.94,0,0)
local function smallDevice()
	local q=UserSettings():GetService("UserGameSettings").SavedQualityLevel
	return input.TouchEnabled or (q.Value>0 and q.Value<=3)
end
local selected,small,refresh={},false,0
local lit={Arc=true,Live=true,Fault=true,Lamp=true,Crown=true,Fire=true,Portal=true,Shop=true,Prize=true}
while world.Parent do
	local now=os.clock()
	if now>=refresh then
		refresh=now+.34
		small=smallDevice()
		local char=player.Character
		local root=char and char:FindFirstChild("HumanoidRootPart")
		local pos=root and root.Position or V(0,-1000,0)
		frameGate(root)
		local here=pos.Magnitude<161
		for _,r in X.Regions do
			if r.center and (pos-r.center).Magnitude<130 then here=true end
		end
		air.Position=pos+V(0,4,0)
		dust.Enabled,haze.Enabled,dust.Rate=here,here and not small,small and 3 or 7
		local list={}
		for p,o in catalog do
			local dist=(p.Position-pos).Magnitude
			local far=o.kind=="Prize" or o.kind=="Crown" or o.kind=="Stack"
			if dist<=radius[o.kind]*(small and not far and .72 or 1) then
				o.cost=dist-(o.kind=="Prize" and 300 or o.kind=="Crown" and 175 or o.kind=="Fire" and 18 or 0)
				table.insert(list,o)
			end
		end
		table.sort(list,function(a,b) return a.cost<b.cost end)
		local lights,count=0,0
		table.clear(selected)
		for _,o in list do
			if lit[o.kind] and lights>=(small and 6 or 12) then continue end
			if count>=(small and 22 or 44) then break end
			if lit[o.kind] then lights+=1 end
			count+=1
			selected[o]=true
			if not o.active then setup(o,small) end
		end
		for _,o in catalog do if o.active and not selected[o] then stop(o) end end
	end
	for o in selected do if o.active then tickFX(o,now,small) end end
	task.wait(small and .1 or .065)
end
