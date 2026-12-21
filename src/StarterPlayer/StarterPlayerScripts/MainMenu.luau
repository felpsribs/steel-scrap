-- Steel Scrap • adaptação do UIverse Main Menu.
-- MenuButtons, SettingsPanel, CreditsPanel e CameraMovement compartilham um ciclo
-- de vida. A câmera pertence ao ViewportFrame e nunca toma a câmera da partida.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local player=Players.LocalPlayer
local steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(steel:WaitForChild("Config"))
local Robot=require(steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local Badge=require(script.Parent:WaitForChild("Insignia"))
local hangar=require(script.Parent:WaitForChild("Hangar"))
local F,L,H,V=W.frame,W.label,Color3.fromHex,Vector3.new
local U,S=UDim2.new,UDim2.fromScale
local ink,hot,ice,paper=W.ink,W.hot,W.ice,W.paper
local function pad() return Input:GetLastInputType().Name:match("^Gamepad")~=nil end
local function open(gui,enter)
	local scene=gui("MenuScene",20,true)
	scene.ScreenInsets=Enum.ScreenInsets.None
	scene.ClipToDeviceSafeArea=false
	local ui=gui("MainMenu",21,false)
	ui.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
	local cover=gui("Cortina",22,true)
	cover.ScreenInsets=Enum.ScreenInsets.None
	cover.ClipToDeviceSafeArea=false
	local veil=F(cover,0,0,0,0,ink)
	veil.Size=S(1,1)
	local live,closing,ready=true,false,false
	local controls,modal,previous,model
	local sounds,sway=true,true
	local connections={}
	local function on(event,fn) table.insert(connections,event:Connect(fn)) end
	local function freeze()
		if not live then return end
		if controls then controls:Disable() end
	end
	on(player.CharacterAdded,freeze)
	task.spawn(function()
		local scripts=player:WaitForChild("PlayerScripts",5)
		local module=scripts and scripts:WaitForChild("PlayerModule",5)
		if not module or not live then return end
		local ok,value=pcall(function() return require(module):GetControls() end)
		if ok and value and live then controls=value freeze() end
	end)
	local vp=W.make("ViewportFrame",scene,{Name="Oficina",Size=S(1,1),BorderSizePixel=0,
		BackgroundColor3=ink,Ambient=H("9CA7B2"),LightColor=H("FFE4BD"),LightDirection=V(-.6,-.75,.83)})
	local world=W.make("WorldModel",vp)
	local camera=W.make("Camera",vp,{FieldOfView=35})
	vp.CurrentCamera=camera
	hangar(world)
	local shade=F(scene,0,0,0,0,ink)
	shade.Size=S(1,1)
	W.make("UIGradient",shade,{Transparency=NumberSequence.new({
		NumberSequenceKeypoint.new(0,.015),NumberSequenceKeypoint.new(.30,.09),
		NumberSequenceKeypoint.new(.60,.94),NumberSequenceKeypoint.new(1,.83)})})
	local sparks={}
	for i=1,(Input.TouchEnabled and 7 or 15) do
		local dot=F(scene,0,0,2,3+i%4,i%3==1 and paper or hot,1)
		dot.Rotation=24
		sparks[i]=dot
	end
	local board=F(ui,0,0,332,434)
	board.Name="Frame"
	board.AnchorPoint=Vector2.new(0,.5)
	board.Position=S(.075,.49)
	local scale=W.make("UIScale",board,{Scale=1})
	local function fit()
		local size=ui.AbsoluteSize
		scale.Scale=math.min(1.65,size.X*.406/332,size.Y*.92/434)
	end
	fit()
	on(ui:GetPropertyChangedSignal("AbsoluteSize"),fit)
	local logo=F(board,0,0,332,184)
	logo.Name="Title"
	local badge=F(logo,0,15,74,74,hot,8)
	badge.Rotation=-6
	Badge.fist(badge,6,6,62,ink,hot)
	L(logo,"STEEL",86,0,243,95,82,paper,W.black)
	L(logo,"SCRAP",0,73,332,105,96,hot,W.black)
	F(logo,2,177,206,4,ice)
	W.hazard(F(logo,218,175,111,8),hot,ink,4)
	local pop=W.make("UIScale",logo,{Name="Pop",Scale=.78})
	W.tween(pop,.54,{Scale=1},Enum.EasingStyle.Back)
	local clips={}
	for i,id in {107511012621133,88442833509532} do
		clips[i]=W.make("Sound",scene,{SoundId="rbxassetid://"..id,Volume=i==1 and .16 or .28})
	end
	local function play(i) if live and sounds then clips[i]:Play() end end
	local function button(parent,name,txt,x,y,w,h,primary,callback)
		local b=W.button(parent,"",x,y,w,h,primary and hot or W.steel,function()
			if not closing then callback() end
		end)
		b.Name=name
		b.AnchorPoint=Vector2.new(.5,.5)
		b.Position=UDim2.fromOffset(x+w/2,y+h/2)
		local color=primary and ink or paper
		W.line(b,primary and H("FFE391") or W.edge)
		F(b,8,10,4,h-20,primary and ink or ice)
		local label=L(b,txt,25,0,w-60,h,primary and 35 or 23,color,W.black)
		L(b,"›",w-38,-2,32,h,34,primary and ink or ice,W.bold,true)
		Badge.motion(b,play)
		return b,label
	end
	local function finish()
		if not live then return end
		live=false
		for _,conn in connections do conn:Disconnect() end
		Gui.SelectedObject=nil
		if controls then controls:Enable() end
		scene:Destroy()
		ui:Destroy()
		enter()
		W.animate(veil,.34,{BackgroundTransparency=1})
		task.delay(.36,function() cover:Destroy() end)
	end
	local function start()
		if closing or modal or not ready then return end
		closing=true
		play(2)
		W.animate(board,.28,{Position=S(-.52,.49)})
		W.animate(veil,.29,{BackgroundTransparency=0})
		task.delay(.31,finish)
	end
	local settings,credits,settingsButton,creditsButton,soundBtn,camBtn,creditClose
	local function back()
		if not modal then return end
		modal.Visible=false
		modal=nil
		board.Visible=true
		if pad() then Gui.SelectedObject=previous end
	end
	local function panel(name,title)
		local f=F(ui,0,0,394,291,ink,7)
		f.AnchorPoint=Vector2.new(.5,.5)
		f.Position=S(.5,.5)
		f.Visible=false
		f.Name=name
		W.plate(f,hot)
		local scaler=W.make("UIScale",f,{Name="Pop",Scale=1})
		L(f,title,22,10,350,57,25,paper,W.black)
		local close=button(f,"Close","Voltar",21,215,352,54,false,back)
		local function resize()
			local size=ui.AbsoluteSize
			scaler.Scale=math.min(1.45,size.X*.91/394,size.Y*.94/291)
		end
		on(ui:GetPropertyChangedSignal("AbsoluteSize"),resize)
		local function show(from,first)
			if modal then return end
			modal,previous=f,from
			board.Visible=false
			f.Visible=true
			resize()
			local target=scaler.Scale
			scaler.Scale=target*.82
			W.tween(scaler,.24,{Scale=target},Enum.EasingStyle.Back)
			if pad() then Gui.SelectedObject=first end
		end
		return f,show,close
	end
	local showSettings,showCredits,settingsClose
	settings,showSettings,settingsClose=panel("SettingsPanel","CONFIGURAÇÕES")
	credits,showCredits,creditClose=panel("CreditsPanel","CRÉDITOS")
	L(credits,"STEEL SCRAP",22,74,350,48,32,hot,W.black,true)
	L(credits,"Cúpula da Forja",22,119,350,29,21,paper,W.bold,true)
	L(credits,"Menu original  /  UIverse",22,160,350,31,19,ice,W.bold,true)
	local soundText,camText
	local function state()
		soundText.Text="Sons do menu  •  "..(sounds and "Sim" or "Não")
		camText.Text="Câmera móvel  •  "..(sway and "Sim" or "Não")
	end
	soundBtn,soundText=button(settings,"SoundsToggle","",21,68,352,58,false,function()
		sounds=not sounds state() play(2)
	end)
	camBtn,camText=button(settings,"SwayToggle","",21,137,352,58,false,function()
		sway=not sway state()
	end)
	state()
	local playButton,playText=button(board,"PlayButton","CARREGANDO",0,211,332,78,true,start)
	settingsButton=button(board,"SettingsButton","Configurações",0,302,332,59,false,function()
		showSettings(settingsButton,soundBtn)
	end)
	creditsButton=button(board,"CreditsButton","Créditos",0,374,332,59,false,function()
		showCredits(creditsButton,creditClose)
	end)
	local function navigation(a,b,c)
		a.NextSelectionDown,b.NextSelectionDown,c.NextSelectionDown=b,c,a
		a.NextSelectionUp,b.NextSelectionUp,c.NextSelectionUp=c,a,b
	end
	navigation(playButton,settingsButton,creditsButton)
	navigation(soundBtn,camBtn,settingsClose)
	local function selectFirst()
		Gui.SelectedObject=modal==settings and soundBtn or modal==credits and creditClose or playButton
	end
	if pad() then selectFirst() end
	on(Input.InputBegan,function(io,used)
		if closing then return end
		local k=io.KeyCode
		if k==Enum.KeyCode.ButtonB and modal then back() return end
		if used or Input:GetFocusedTextBox() then return end
		if k==Enum.KeyCode.Return and not modal then start()
		elseif io.UserInputType.Name:match("^Gamepad") and not Gui.SelectedObject then selectFirst() end
	end)
	on(Input.LastInputTypeChanged,function(kind)
		if kind.Name:match("^Gamepad") then selectFirst() else Gui.SelectedObject=nil end
	end)
	local elapsed,acc,yaw=0,0,.34
	on(Run.RenderStepped,function(dt)
		-- Garante imobilidade antes do PlayerModule carregar ou durante uma troca de personagem.
		local char=player.Character
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		if hum and not controls then hum:Move(Vector3.zero) hum.Jump=false end
		elapsed+=dt
		acc+=dt
		if acc<1/(Input.TouchEnabled and 30 or 60) then return end
		local sz=vp.AbsoluteSize
		local aspect=math.clamp(sz.X/math.max(1,sz.Y),1,2.8)
		local drift=0
		if sway and Input.MouseEnabled then
			drift=math.clamp(Input:GetMouseLocation().X/math.max(1,sz.X)-.5,-.5,.5)*.10
		end
		local goal=.34+(sway and .12*math.sin(elapsed*.32)+drift or 0)
		yaw+=(goal-yaw)*(1-math.exp(-4*acc))
		acc=0
		local arm=CFrame.Angles(0,-yaw,0)
		local center=arm:VectorToWorldSpace(V(1,0,0))*aspect*2.12
		local lens=arm:VectorToWorldSpace(V(0,0,-15.8))
		camera.CFrame=CFrame.lookAt(center+lens+V(0,5.7,0),center+V(0,3.92,0))
		if model then Robot.pose(model,"Preview",0,elapsed) end
		logo.Position=UDim2.fromOffset(0,sway and 2.6*math.sin(elapsed*1.6) or 0)
		for i,dot in sparks do
			local t=(elapsed*(.16+i%4*.039)+i*.618)%1
			dot.Position=S(.45+(i*.291)%.49+t*.046,.99-t*.65)
			dot.BackgroundTransparency=1-math.sin(t*math.pi)*.79
		end
	end)
	W.animate(veil,.38,{BackgroundTransparency=1})
	return function(profile,transfer)
		if not live or ready then return end
		if transfer then finish() return end
		model=Robot.build(world,CFrame.new(),C.fighter(profile).spec)
		ready=true
		playText.Text="JOGAR"
	end
end
return open
