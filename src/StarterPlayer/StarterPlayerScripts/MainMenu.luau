-- Steel Scrap • adaptação do UIverse Main Menu.
-- MenuButtons, SettingsPanel, CreditsPanel e CameraMovement compartilham um ciclo
-- de vida. O enquadramento usa a oficina real e termina antes de liberar o personagem.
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
	local shot=hangar.open()
	shot.menu(.18)
	local shade=F(scene,0,0,0,0,ink)
	shade.Size=S(1,1)
	W.make("UIGradient",shade,{Transparency=NumberSequence.new({
		NumberSequenceKeypoint.new(0,.015),NumberSequenceKeypoint.new(.31,.08),
		NumberSequenceKeypoint.new(.54,.98),NumberSequenceKeypoint.new(1,.83)})})
	local dots=W.screenPrint(scene,0,0,0,0,W.blue,.26)
	if dots then dots.Size=S(.52,1) end
	local fx=W.fx
	fx.factory(scene,true)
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
	local relayout
	local function fit()
		local size=ui.AbsoluteSize
		scale.Scale=math.min(1.52,size.X*.405/332,size.Y*.92/434)
		if relayout then relayout() end
	end
	fit()
	on(ui:GetPropertyChangedSignal("AbsoluteSize"),fit)
	local logo=F(board,0,0,332,184)
	fx.gears(logo,UDim2.fromOffset(74,90),169,H("C87535"))
	fx.gears(logo,UDim2.fromOffset(146,40),67,W.rivet)
	logo.Name="Title"
	logo.Rotation=-5
	-- O recorte do capacete também identifica a oficina.
	local function word(text,x,y,w,h,size,top,bottom)
		local shadow=L(logo,text,x+2,y+6,w,h,size,W.deep,W.logo,true)
		W.make("UIStroke",shadow,{Thickness=6,Color=W.deep})
		local face=L(logo,text,x,y,w,h,size,paper,W.logo,true)
		W.make("UIStroke",face,{Thickness=3,Color=W.deep})
		W.shade(face,top,bottom,90)
	end
	W.screenPrint(logo,-31,-2,196,196,W.blue,.38,true)
	W.stripes(logo,8,68,42,W.blue)
	W.icon(logo,"Helmet",3,16,149).Rotation=8
	fx.sprite(logo,"beam",UDim2.fromOffset(78,90),UDim2.fromOffset(146,17),ice,.13,3).Rotation=8
	word("STEEL",121,-19,205,132,126,paper,H("99B7D0"))
	word("SCRAP",100,48,230,141,138,H("FFF78D"),H("FF8114"))
	local league=F(logo,78,159,203,29,W.deep,3)
	W.stripes(league,8,7,14,hot)
	L(league,"LIGA DE AÇO",35,0,151,26,18,ice,W.black,true)
	fx.live(league,ice)
	fx.weld(logo,UDim2.fromOffset(104,91),hot,1.25)
	local pop=W.make("UIScale",logo,{Name="Pop",Scale=.78})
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
		local icon=({PlayButton="Piston",SettingsButton="Gear",CreditsButton="Belt",SoundsToggle="Sound",SwayToggle="Camera"})[name]
		if primary then W.screenPrint(b,5,4,w-10,h-10,W.rust,.3) fx.live(b,paper) end
		local margin=18
		if icon then
			local side=primary and h+4 or h*.78
			if primary then fx.hub(b,side*.5,h*.47,side*1.18) end
			local glyph=W.icon(b,icon,primary and 6 or 10,(h-side)/2-2,primary and side*.88 or side)
			if icon=="Gear" then fx.spin(glyph,12) end
			margin=side+15
		end
		if primary then margin=90 end
		local label=L(b,txt,margin,-2,w-margin-(primary and 65 or 45),h,primary and 55 or 26,color,primary and W.title or W.black,primary)
		if primary then W.stripes(b,w-48,22,30,W.rust)
		else L(b,"›",w-42,-3,32,h,38,ice,W.code,true) end
		Badge.motion(b,play)
		return b,label
	end
	local function finish()
		if not live then return end
		live=false
		for _,conn in connections do conn:Disconnect() end
		Gui.SelectedObject=nil
		if controls then controls:Enable() end
		if model then model:Destroy() model=nil end
		shot.close()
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
		fx.shutter(cover,false)
		W.animate(board,.28,{Position=S(-.52,.49)})
		W.animate(veil,.29,{BackgroundTransparency=0})
		task.delay(.31,finish)
	end
	local settings,credits,settingsButton,creditsButton,soundBtn,camBtn,creditClose
	local function back()
		if not modal then return end
		fx.shutter(cover,true)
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
			fx.dock(f,hot)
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
	-- Em paisagem baixa a área de toque dos botões cresce para dentro dos intervalos.
	relayout=function()
		local h=math.clamp(math.ceil(44/scale.Scale),59,85)
		local top=434-2*(h+10)-78
		for i,b in {playButton,settingsButton,creditsButton} do
			local height=i==1 and 78 or h
			b.Size=UDim2.fromOffset(332,height)
			b.Position=UDim2.fromOffset(166,top+height/2)
			top+=height+10
		end
		pop.Scale=math.min(1,(434-2*(h+10)-91)/188)
	end
	relayout()
	for i,b in {playButton,settingsButton,creditsButton} do
		fx.slide(b,-92-25*i,0,i*.065)
	end
	local targetScale=pop.Scale
	pop.Scale=targetScale*.76
	W.tween(pop,.48,{Scale=targetScale},Enum.EasingStyle.Back)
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
	local elapsed,acc,yaw=0,0,.18
	local nextSpark=3.25
	on(Run.RenderStepped,function(dt)
		-- Garante imobilidade antes do PlayerModule carregar ou durante uma troca de personagem.
		local char=player.Character
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		if hum and not controls then hum:Move(Vector3.zero) hum.Jump=false end
		elapsed+=dt
		acc+=dt
		if acc<1/(Input.TouchEnabled and 30 or 60) then return end
		local cam=workspace.CurrentCamera
		if not cam then return end
		local sz=cam.ViewportSize
		local drift=0
		if sway and Input.MouseEnabled then
			drift=math.clamp(Input:GetMouseLocation().X/math.max(1,sz.X)-.5,-.5,.5)*.085
		end
		local goal=.18+(sway and .095*math.sin(elapsed*.32)+drift or 0)
		yaw+=(goal-yaw)*(1-math.exp(-4*acc))
		acc=0
		shot.menu(yaw)
		if model then Robot.pose(model,"Preview",0,elapsed) end
		if elapsed>=nextSpark and not modal and not closing then
			nextSpark=elapsed+4.2
			fx.weld(logo,UDim2.fromOffset(116,160),hot,.68)
			fx.glint(playButton,paper)
		end
		logo.Position=UDim2.fromOffset(166*(1-pop.Scale),sway and 2.6*math.sin(elapsed*1.6) or 0)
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
		model=Robot.build(workspace,hangar.pose(-.12),C.fighter(profile).spec)
		model.Name="RoboMenu"
		ready=true
		playText.Text="JOGAR"
	end
end
return open
