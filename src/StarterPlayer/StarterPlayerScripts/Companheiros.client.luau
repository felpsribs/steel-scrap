-- Bots que seguem os jogadores e o crachá com nível e patente. Só aparência, só neste cliente.
-- O servidor publica os atributos Bots, Nivel, Patente e Geracao; nada volta para ele.
-- Geometria provisória: poucas partes por bot, sem malhas novas.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local steel=game.ReplicatedStorage:WaitForChild("Steel")
local X=require(steel:WaitForChild("Expansao"))
local V,F=Vector3.new,CFrame.new
local hex=Color3.fromHex
local dark,steelColor,glow=hex("1B2530"),hex("93A3AF"),hex("8FF6FF")
local folder=Instance.new("Folder")
folder.Name="Companheiros"
folder.Parent=workspace
local RANGE=140 -- além disto o bot não é desenhado
local states={}

local function build(id,mk)
	local info=X.Pets[id]
	local color=hex(info.color)
	local model=Instance.new("Model")
	model.Name=info.name
	model:SetAttribute("Provisorio",true)
	local list={}
	local function part(size,cf,col,mat,shape)
		local p=Instance.new("Part")
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.Size,p.Color,p.Material=size,col,mat or Enum.Material.Metal
		if shape then p.Shape=shape end
		p.Parent=model
		table.insert(list,{p,cf})
		return p
	end
	local ball,tube=Enum.PartType.Ball,Enum.PartType.Cylinder
	local side=CFrame.Angles(0,0,math.rad(90))
	local neon=Enum.Material.Neon
	local shape=info.shape
	if shape=="scout" then
		part(V(1.2,1.2,1.2),F(0,0,0),color,nil,ball)
		part(V(.55,.55,.55),F(0,.05,-.45),glow,neon,ball)
		part(V(.08,.7,.08),F(.2,.8,0),steelColor)
		part(V(.22,.22,.22),F(.2,1.2,0),color,neon,ball)
	else
		part(V(1.2,.85,1.3),F(0,0,0),color)
		part(V(1.24,.22,1.34),F(0,-.3,0),dark)
		for _,s in {-1,1} do
			part(V(.24,.24,.1),F(s*.28,.12,-.68),glow,neon)
			part(V(.22,.62,.62),F(s*.68,-.42,.1),dark,nil,tube)
		end
	end
	if shape=="digger" then
		part(V(1.1,.5,.16),F(0,-.28,-1.02)*CFrame.Angles(.5,0,0),steelColor,Enum.Material.DiamondPlate)
		for _,s in {-1,1} do part(V(.12,.12,.6),F(s*.42,-.1,-.8),steelColor) end
	elseif shape=="hauler" then
		part(V(1.05,.6,.95),F(0,.72,.12),hex("8A5B33"),Enum.Material.WoodPlanks)
		part(V(1.1,.1,1),F(0,.72,.12),steelColor)
	elseif shape=="turbo" then
		for _,s in {-1,1} do
			part(V(.8,.34,.34),F(s*.42,.45,.62)*CFrame.Angles(0,math.rad(90),0),steelColor,nil,tube)
			part(V(.1,.26,.26),F(s*.42,.45,1.06)*CFrame.Angles(0,math.rad(90),0),hex("FF9A3C"),neon,tube)
		end
		part(V(.12,.5,.7),F(0,.6,.3),color)
	elseif shape=="trader" then
		part(V(.14,.8,.8),F(0,.85,0)*CFrame.Angles(0,math.rad(90),0),hex("FFC436"),neon,tube)
		part(V(.9,.12,.9),F(0,.46,0),dark)
	elseif shape=="engineer" then
		part(V(.16,.95,.16),F(.52,.75,-.1)*CFrame.Angles(0,0,-.35),steelColor)
		part(V(.5,.18,.18),F(.7,1.2,-.1),steelColor)
		part(V(.8,.3,.8),F(-.1,.55,.1),hex("FFB52E"))
	end
	-- MK-II ganha um anel de luz; MK-III, antenas e brilho.
	if mk>=2 then part(V(.12,1.75,1.75),F(0,-.05,0)*side,color,neon,tube).Transparency=.45 end
	if mk>=3 then
		for _,s in {-1,1} do part(V(.12,.7,.12),F(s*.45,.85,.45)*CFrame.Angles(0,0,-s*.3),hex("FFE9A8"),neon) end
		local light=Instance.new("PointLight")
		light.Color,light.Range,light.Brightness=color,8,.8
		light.Parent=list[1][1]
	end
	model.Parent=folder
	return {model=model,list=list,shape=shape,seed=math.random()*6}
end

local function badge(p,state)
	local head=p.Character and p.Character:FindFirstChild("Head")
	local rank,level=p:GetAttribute("Patente"),p:GetAttribute("Nivel")
	if not head or not rank or not level then return end
	local gui=state.badge
	if not gui or gui.Parent~=head then
		if gui then gui:Destroy() end
		gui=Instance.new("BillboardGui")
		gui.Name,gui.Size,gui.StudsOffset="Cracha",UDim2.fromOffset(170,20),V(0,2.9,0)
		gui.MaxDistance,gui.LightInfluence=55,0
		local text=Instance.new("TextLabel")
		text.Name,text.Size,text.BackgroundTransparency="Texto",UDim2.fromScale(1,1),1
		text.Font,text.TextSize,text.TextStrokeTransparency=Enum.Font.GothamBold,14,.35
		text.Parent=gui
		gui.Parent=head
		state.badge=gui
	end
	local gen=p:GetAttribute("Geracao") or 1
	gui.Texto.Text="NV "..level..(gen>1 and "  •  "..X.Ascension.names[gen] or "").."  •  "..rank
	gui.Texto.TextColor3=hex(X.TitleColors[rank] or "FFFFFF")
end
local function clear(state)
	for _,bot in state.bots do bot.model:Destroy() end
	state.bots={}
end
local function update(p)
	local state=states[p]
	if not state then return end
	badge(p,state)
	local wanted=p:GetAttribute("Bots") or ""
	if state.key==wanted then return end
	state.key=wanted
	clear(state)
	for id,mk in wanted:gmatch("(%w+):(%d)") do
		if X.Pets[id] and #state.bots<X.PetSlots then table.insert(state.bots,build(id,tonumber(mk))) end
	end
end
local function add(p)
	if states[p] then return end
	states[p]={bots={},links={}}
	for _,key in {"Bots","Nivel","Patente","Geracao"} do
		table.insert(states[p].links,p:GetAttributeChangedSignal(key):Connect(function() update(p) end))
	end
	table.insert(states[p].links,p.CharacterAdded:Connect(function(char)
		char:WaitForChild("Head",10)
		update(p)
	end))
	update(p)
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
	local state=states[p]
	if not state then return end
	states[p]=nil
	clear(state)
	for _,link in state.links do link:Disconnect() end
end)
for _,p in Players:GetPlayers() do add(p) end
local spots={V(-3.2,.2,3),V(3.2,.2,3),V(0,1.6,4.6)}
Run.RenderStepped:Connect(function(dt)
	local camera=workspace.CurrentCamera
	if not camera then return end
	local eye,t=camera.CFrame.Position,os.clock()
	for p,state in states do
		local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local show=root~=nil and (root.Position-eye).Magnitude<RANGE
		local tool=show and p.Character:FindFirstChildOfClass("Tool")
		local digging=tool and tool:GetAttribute("DigStart")~=nil
		for i,bot in state.bots do
			if not show then
				if bot.model.Parent then bot.model.Parent=nil bot.at=nil end
				continue
			end
			if not bot.model.Parent then bot.model.Parent=folder end
			local base=root.CFrame*F(spots[i])
			local bob=math.sin(t*2.6+bot.seed)*.16-(bot.shape=="scout" and -.6 or 1.1)
			local goal=base.Position+V(0,bob,0)
			-- Um salto grande é viagem ou renascimento: aparece direto no destino.
			if not bot.at or (bot.at-goal).Magnitude>45 then bot.at=goal end
			local before=bot.at
			bot.at=bot.at:Lerp(goal,1-math.exp(-7*dt))
			local move=(bot.at-before)*V(1,0,1)
			local look=move.Magnitude>.02 and move.Unit or root.CFrame.LookVector*V(1,0,1)
			if look.Magnitude<.01 then look=V(0,0,-1) end
			bot.dir=(bot.dir or look):Lerp(look,1-math.exp(-9*dt))
			if bot.dir.Magnitude<.05 then bot.dir=look end
			local cf=CFrame.lookAt(bot.at,bot.at+bot.dir)
			if digging then cf*=CFrame.Angles(.28*math.sin(t*15+bot.seed),0,.1*math.sin(t*11)) end
			for _,item in bot.list do item[1].CFrame=cf*item[2] end
		end
	end
end)
