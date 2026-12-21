-- Inicialização local. Interface persistente entre renascimentos.
-- v4: HUD que respeita o pulo e o analógico do celular, contadores animados, portas
-- metálicas na troca de zona, ambiente por zona e chat estável ao entrar na luta.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Prompts=game:GetService("ProximityPromptService")
local StarterGui=game:GetService("StarterGui")
local p=Players.LocalPlayer
-- Celular: o jogo é só na horizontal (sem modo retrato). O aparelho gira para paisagem ao entrar.
pcall(function() p:WaitForChild("PlayerGui").ScreenOrientation=Enum.ScreenOrientation.LandscapeSensor end)
local steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(steel:WaitForChild("Config"))
local Robot=require(steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local MainMenu=require(script.Parent:WaitForChild("MainMenu"))
local Badge=require(script.Parent:WaitForChild("Insignia"))
local Garage=require(script.Parent:WaitForChild("Garage"))
local Ranking=require(script.Parent:WaitForChild("Ranking"))
local Duels=require(script.Parent:WaitForChild("Duels"))
local Battle=require(script.Parent:WaitForChild("Battle"))
local remote=steel:WaitForChild("Channel")
local F,L,B,I=W.frame,W.label,W.button,W.icon
local ink,metal,hot,ice,paper,dim=W.ink,W.metal,W.hot,W.ice,W.paper,W.dim
local U=UDim2.new
local data,zone,menu,display,toast
local fighting,digging=false,false
local starting=true
local loadMenu
local toastY=85
-- O chat do Roblox se sobrepõe a ScreenGuis. Oculte durante os painéis
-- e a luta, restaurando a configuração que estava ativa antes de entrar.
local chatBefore
local function updateChat()
	pcall(function()
		if starting or menu or fighting or digging then
			if chatBefore==nil then chatBefore=StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) end
			if chatBefore then StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end
		elseif chatBefore~=nil then
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,chatBefore)
			chatBefore=nil
		end
	end)
end
local function textChat()
	local ok,service=pcall(function()
		local tcs=game:GetService("TextChatService")
		if tcs.ChatVersion==Enum.ChatVersion.TextChatService then return tcs end
		return nil
	end)
	return ok and service or nil
end
-- Em telas estreitas a janela do chat fica menor no canto superior esquerdo,
-- enquanto o saldo vai para a direita. O chat legado não tem essa configuração.
local chatSize
local function chatLayout(size)
	local key=math.floor(size.X/40)..":"..math.floor(size.Y/40)
	if key==chatSize then return end
	chatSize=key
	local tcs=textChat()
	if not tcs then return end
	pcall(function()
		local cfg=tcs:FindFirstChildOfClass("ChatWindowConfiguration")
		if not cfg then return end
		local narrow=size.X<920
		cfg.HorizontalAlignment=Enum.HorizontalAlignment.Left
		cfg.VerticalAlignment=Enum.VerticalAlignment.Top
		cfg.WidthScale=narrow and (size.X<600 and .78 or .85) or 1
		cfg.HeightScale=narrow and (size.Y<480 and .62 or .7) or 1
	end)
end
local function gui(name,order,full)
	local obj=W.make("ScreenGui",p:WaitForChild("PlayerGui"),{Name=name,ResetOnSpawn=false,
		DisplayOrder=order,IgnoreGuiInset=full,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	-- O HUD fica dentro da área segura do dispositivo e da barra do Roblox.
	if not full then pcall(function() obj.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets end) end
	return obj
end
local ui=gui("SteelScrap",5,false)
ui.Enabled=false
Prompts.Enabled=false
updateChat()
-- Estenda somente a pintura da estação até as bordas. Os controles continuam
-- na área segura da interface, livres do menu do Roblox e dos recortes do celular.
local backdrop=gui("FundoOficina",4,true)
backdrop.Enabled=false
backdrop.ScreenInsets=Enum.ScreenInsets.None
backdrop.ClipToDeviceSafeArea=false
local compatibility=ui.SafeAreaCompatibility
local background=F(backdrop,0,0,0,0,ink)
background.Size=UDim2.fromScale(1,1)
local band=F(background,0,0,0,0,Color3.fromHex("1A1D22"))
W.shade(band,paper,Color3.fromHex("94989F"),90)
local underline=F(band,0,0,0,2,Color3.fromHex("A56A2C"))
underline.Position=U(0,0,1,-2)
underline.Size=U(1,0,0,2)
local heading=L(band,"",0,0,0,0,26,hot,W.black,true)
heading.Name="TituloEstacao"
heading.AnchorPoint=Vector2.new(.5,.5)
heading.Position=UDim2.fromScale(.5,.5)
local function coverStation(page)
	local active=menu=="Shop" or menu=="Tools"
	if active then
		ui.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
		if page then heading.Text=menu=="Tools" and "" or page==1 and "FABRICAÇÃO" or "MONTAGEM" end
		local top=game:GetService("GuiService"):GetGuiInset().Y
		band.Size=U(1,0,0,top)
		heading.Size=U(0,math.clamp(ui.AbsoluteSize.X-320,112,270),0,math.max(0,math.min(38,top-10)))
		band.Visible=top>=20
	elseif backdrop.Enabled then
		ui.SafeAreaCompatibility=compatibility
	end
	backdrop.Enabled=active
end
local screen=gui("Transicao",7,true)
local fightUI=gui("Combate",9,true)
-- Aviso independente dos prêmios e das animações, inclusive durante duelos.
local saveUI=gui("EstadoDoPerfil",11,false)
local saveBanner=F(saveUI,0,0,360,28,ink,5)
saveBanner.Name="SalvamentoPendente"
saveBanner.AnchorPoint=Vector2.new(.5,1)
saveBanner.Position=U(.5,0,1,-4)
saveBanner.Size=U(.78,0,0,28)
W.make("UISizeConstraint",saveBanner,{MaxSize=Vector2.new(420,28)})
W.line(saveBanner,hot)
local saveLabel=L(saveBanner,"Falha ao salvar. Tentando de novo. Evite sair.",0,0,360,28,15,hot,W.bold,true)
saveLabel.Size=U(1,-12,1,0)
saveLabel.Position=U(0,6,0,0)
saveBanner.Visible=false
local hud=F(ui,0,0,0,0)
hud.Size=UDim2.fromScale(1,1)
local function send(...) remote:FireServer(...) end
local function centered(obj,sy,oy)
	obj.AnchorPoint=Vector2.new(.5,.5)
	obj.Position=U(.5,0,sy,oy)
end
local function scale(obj,value)
	W.make("UIScale",obj,{Scale=value})
end
local function notice(msg,tier,err)
	if toast then toast:Destroy() end
	local color=err and W.red or (tier and C.Rarities[tier].color or ice)
	local obj=F(ui,0,0,456,48,ink,6)
	obj.Name="Aviso"
	toast=obj
	scale(obj,math.min(1,(ui.AbsoluteSize.X-16)/456))
	local y=menu and 30 or toastY
	centered(obj,0,y-10)
	obj.ZIndex=12
	W.line(obj,color)
	F(obj,0,6,4,36,color)
	L(obj,msg,12,2,432,44,17,color,W.bold,true)
	W.animate(obj,.18,{Position=U(.5,0,0,y)})
	task.delay(2.25,function()
		if toast==obj then
			W.animate(obj,.19,{Position=U(.5,0,0,-34)})
			task.wait(.2)
			if toast==obj then toast=nil end
			obj:Destroy()
		end
	end)
end
-- Liga a iluminação da zona, se o módulo Ambiente existir.
local function ambient(name)
	local ok,module=pcall(function() return script.Parent:FindFirstChild("Ambiente") end)
	if not ok or not module then return end
	local loaded,lib=pcall(require,module)
	if loaded and type(lib)=="table" and type(lib.apply)=="function" then
		local done,reason=pcall(lib.apply,name)
		if not done then warn("[Steel Scrap] Ambiente",reason) end
	end
end
-- Animação local da pá (módulo Pa). Opcional: sem ele, o servidor anima o Grip.
local shovel=nil
do
	local module=script.Parent:FindFirstChild("Pa")
	local loaded,lib=false,nil
	if module then loaded,lib=pcall(require,module) end
	if loaded and type(lib)=="table" then
		shovel=lib
		if type(lib.init)=="function" then
			local done,reason=pcall(lib.init)
			if not done then warn("[Steel Scrap] Pa",reason) shovel=nil end
		end
	end
end
local refresh,open,close
local function busy()
	if digging then
		notice("Aguarde: escavação em andamento")
		return true
	end
	return false
end
local function request(mode)
	if busy() then return end
	open(mode)
end
local function search()
	if not data or fighting or menu or busy() then return end
	open("Duels")
end

local function pedestal()
	if display then display:Destroy() display=nil end
	if zone=="Shop" then display=Robot.build(workspace,CFrame.new(600,1,-3)*CFrame.Angles(0,math.pi,0),C.fighter(data).spec) end
end
-- Contadores que rolam até o valor novo. O rótulo pode ser recriado pelo HUD.
local counters={credits={},scrap={}}
local function counterText(key,v)
	v=math.floor(v+.5)
	if key=="credits" then return tostring(v) end
	return v.."/"..C.Tools[C.tier(data)].cap
end
local function counter(key,label,target)
	local c=counters[key]
	if c.shown==nil then c.shown=target end
	c.label,c.target=label,target
	label.Text=counterText(key,c.shown)
end
-- Botão de pulo do toque. Usa a posição real se existir; senão, as medidas padrão.
local function jumpRect(size)
	local ok,rect=pcall(function()
		local pg=p:FindFirstChildOfClass("PlayerGui")
		local tg=pg and pg:FindFirstChild("TouchGui")
		if not tg or tg.Enabled==false then return nil end
		local frame=tg:FindFirstChild("TouchControlFrame")
		local jb=frame and frame:FindFirstChild("JumpButton")
		if not jb or not jb.Visible or jb.AbsoluteSize.X<4 then return nil end
		local o=ui.AbsolutePosition
		return {x=jb.AbsolutePosition.X-o.X,y=jb.AbsolutePosition.Y-o.Y,w=jb.AbsoluteSize.X,h=jb.AbsoluteSize.Y,real=true}
	end)
	if ok and rect then return rect end
	local small=math.min(size.X,size.Y)<500
	if small then return {x=size.X-95,y=size.Y-90,w=70,h=70} end
	return {x=size.X-170,y=size.Y-210,w=120,h=120}
end
local function jumpKey()
	local ok,rect=pcall(function()
		local r=jumpRect(ui.AbsoluteSize)
		return r.real and (math.floor(r.x)..","..math.floor(r.y)..","..math.floor(r.w)) or "padrão"
	end)
	return ok and rect or "padrão"
end
-- O comando fica na área segura do HUD, mesmo quando a pilha sai do campo da câmera.
local digButton,yardHint
local promptActive
Prompts.PromptShown:Connect(function(pr) promptActive=pr end)
Prompts.PromptHidden:Connect(function(pr) if promptActive==pr then promptActive=nil end end)
local function closestPile()
	if zone~="Yard" or not data or menu or fighting or digging or promptActive or not Prompts.Enabled then return end
	local char=p.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health<=0 then return end
	local world=workspace:FindFirstChild("SteelWorld")
	local yard=world and world:FindFirstChild("Yard")
	local deposits=yard and yard:FindFirstChild("Depositos")
	if not deposits then return end
	local closest,distance=nil,C.Mining.digReach
	for _,model in deposits:GetChildren() do
		local node=model:IsA("Model") and model.PrimaryPart
		if node and node:GetAttribute("Available") then
			local delta=(root.Position-node.Position).Magnitude
			if delta<=distance then closest,distance=node,delta end
		end
	end
	return closest
end
local function dig()
	if Input:GetFocusedTextBox() then return end
	local node=closestPile()
	if node then send("Cavar",node) end
end
local function updateDigButton()
	if not digButton then return end
	local show=closestPile()~=nil
	digButton.Visible=show
	yardHint.Visible=not show and (not data.dug or C.count(data)>=C.Tools[C.tier(data)].cap)
	if show then
		local last=Input:GetLastInputType()
		local text="Aperte E para cavar"
		if last.Name:match("^Gamepad") then text="Aperte X para cavar"
		elseif last==Enum.UserInputType.Touch or (Input.TouchEnabled and not Input.KeyboardEnabled) then text="Toque para cavar" end
		digButton.TextLabel.Text=text
	end
end
local digTimer=0
local lastJump,jumpTimer="",0
local drawHUD
Run.RenderStepped:Connect(function(dt)
	if display and display.Parent and menu~="Shop" then
		local t=os.clock()
		display.PrimaryPart.CFrame=CFrame.new(600,1,-3)*CFrame.Angles(0,math.pi+.46*math.sin(t*.68),0)
		Robot.pose(display,"Preview",0,t)
	end
	for key,c in pairs(counters) do
		if c.label and c.target and c.shown~=c.target then
			c.shown+=(c.target-c.shown)*math.min(1,dt*7)
			if math.abs(c.target-c.shown)<.5 then c.shown=c.target end
			c.label.Text=counterText(key,c.shown)
		end
	end
	digTimer+=dt
	if digTimer>=.08 then
		digTimer=0
		updateDigButton()
	end
	-- O botão de pulo aparece depois do personagem. Reposiciona o HUD se ele mudar.
	jumpTimer+=dt
	if jumpTimer>1.5 and Input.TouchEnabled then
		jumpTimer=0
		local key=jumpKey()
		if key~=lastJump then
			lastJump=key
			if data and not menu and not fighting then drawHUD() end
		end
	end
end)
drawHUD=function()
	digButton,yardHint=nil,nil
	hud:ClearAllChildren()
	counters.credits.label,counters.scrap.label=nil,nil
	hud.Visible=not starting and not menu and not fighting and not digging
	if not hud.Visible then return end
	local size=ui.AbsoluteSize
	chatLayout(size)
	local sw,sh=size.X,size.Y
	if sw<40 or sh<60 then return end
	local compact=sh<480 or sw<840
	local margin=compact and 7 or 14
	local keyboard=Input.KeyboardEnabled
	local jr=Input.TouchEnabled and jumpRect(size)
	local cap=C.Tools[C.tier(data)].cap
	local full=C.count(data)>=cap

	-- A busca tem seu próprio eixo central, independentemente do saldo à direita.
	local thin=sw<720
	local bw=thin and 186 or compact and 226 or 274
	local bh=compact and 48 or 58
	local dh=compact and 50 or 68
	local dw=math.min(compact and 248 or 338,sw-2*margin)
	local room=sw-2*(bw+margin+10)
	local stacked=room<196
	if stacked then dw=math.min(dw,sw<540 and 184 or 204) else dw=math.min(dw,room) end
	local top=compact and 5 or 7
	local dy=stacked and top+bh+7 or top
	local dx=math.floor((sw-dw)/2)
	Badge.battle(hud,dx,dy,dw,dh,keyboard and "3" or Input.GamepadEnabled and "Y" or "",search)
	toastY=dy+dh+33

	-- Mochila e créditos permanecem juntos no canto superior direito.
	local bar=F(hud,sw-bw-margin,top,bw,bh,ink,7)
	bar.Name="Saldo"
	W.line(bar,W.edge)
	local col=math.floor(bw/2)
	local left=B(bar,"",4,4,col-4,bh-8,W.steel,function() request("Tools") end)
	left.Name="Mochila"
	local inset=thin and 3 or compact and 32 or 41
	local icon=compact and 24 or 32
	if not thin then
		I(left,8,4,math.floor((bh-8-icon)/2),icon,ice)
		I(bar,14,col+4,math.floor((bh-icon)/2),icon,hot)
	end
	local tw=col-inset-8
	L(left,keyboard and "MOCHILA [B]" or "MOCHILA",inset,0,tw,18,14,ice,W.bold,true)
	counter("scrap",L(left,"",inset,16,tw,bh-27,21,paper,W.code,true),C.count(data))
	F(left,3,bh-11,col-10,3,W.edge)
	F(left,3,bh-11,math.floor((col-10)*math.min(1,C.count(data)/cap)),3,full and W.red or ice)
	L(bar,"CRÉDITOS",col+inset,4,tw+4,18,14,hot,W.bold,true)
	counter("credits",L(bar,"",col+inset,20,tw+4,bh-27,21,paper,W.code,true),data.credits)

	-- Ligas fica na lateral e sobe se o pulo ocupar a posição de referência.
	local rw,rh=compact and 89 or 116,compact and 80 or 116
	local ry=math.floor(sh*.535-rh/2)
	if jr then ry=math.min(ry,jr.y-rh-9) end
	local rx=sw-margin-rw
	local below=rx<dx+dw+8 and dy+dh or top+bh
	ry=math.max(below+9,ry)
	if jr and ry+rh+6>jr.y and jr.x<rx+rw then rx=jr.x-rw-9 end
	local rank=B(hud,"",rx,ry,rw,rh,W.steel,function() request("Ranking") end)
	rank.Name="Ranking"
	W.line(rank,W.edge)
	F(rank,12,1,rw-24,3,ice,1)
	L(rank,keyboard and "TROFÉUS [R]" or "TROFÉUS",4,5,rw-8,18,compact and 14 or 16,ice,W.bold,true)
	L(rank,C.league(data.trophies),4,compact and 21 or 28,rw-8,compact and 18 or 23,compact and 16 or 19,paper,W.bold,true)
	L(rank,tostring(data.trophies),5,compact and 37 or 50,rw-10,compact and 24 or 37,compact and 23 or 32,hot,W.code,true)
	L(rank,data.trophies==1 and "troféu" or "troféus",4,rh-21,rw-8,18,14,dim,W.bold,true)

	if zone=="Yard" then
		local msg=full and "Mochila cheia · Venda sucata" or "Chegue perto da sucata"
		local from=jr and math.floor(sw*.4)+5 or margin
		local to=jr and math.min(sw-8,jr.x-8) or sw-10
		local above=to-from<175
		local hw=math.min(260,above and math.max(140,sw-2*margin) or to-from)
		local hx=above and math.floor((sw-hw)/2) or math.clamp(math.floor((sw-hw)/2),from,to-hw)
		local hy=above and math.min(sh-54,jr and jr.y-54 or sh-54) or sh-44-margin
		local hint=F(hud,hx,hy+5,hw,34,ink,5)
		hint.Name="Dica"
		L(hint,msg,5,0,hw-10,34,16,full and hot or paper,W.bold,true)
		yardHint=hint
		digButton=B(hud,"Aperte E para cavar",hx,hy,hw,44,ice,dig)
		digButton.Name="Cavar"
		updateDigButton()
	end
end
refresh=function()
	if not data or fighting then return end
	if menu=="Shop" or menu=="Tools" then coverStation() end
	drawHUD()
	if menu=="Duels" then Duels.show(ui,data,send,close)
	elseif menu=="Ranking" then Ranking.draw(ui,close)
	elseif menu then Garage.draw(ui,menu,data,send,refresh,close) end
end
-- keepChat evita reexibir o chat por um instante quando a luta vai começar.
close=function(keepChat)
	menu=nil
	coverStation()
	if keepChat~=true then updateChat() end
	Ranking.clear()
	Duels.clear()
	Garage.clear()
	Prompts.Enabled=not starting and not fighting
	if data then drawHUD() end
end
open=function(mode,page,won)
	if starting or fighting or not data or digging then return end
	if mode~="Duels" and mode~="Tools" and mode~="Ranking" and mode~=zone then return end
	if menu then Ranking.clear() Garage.clear() Duels.clear() end
	menu=mode
	coverStation(page or 2)
	updateChat()
	Prompts.Enabled=false
	if mode=="Duels" then
		drawHUD()
		Duels.show(ui,data,send,close,page or "Home",won)
		return
	end
	if mode~="Ranking" then Garage.open(mode,page,data) end
	refresh()
end
Battle.init(fightUI,remote,function(active,chapter)
	fighting=active
	close()
	ui.Enabled=not active
	if not active and zone then ambient(zone) end
	if chapter then open("Duels","Campaign",chapter) end
end)
-- Duas chapas metálicas fecham e abrem. Qualquer toque ou tecla abre na hora;
-- as chapas não são Active, então não bloqueiam a entrada.
local doors
local function transition(name)
	close()
	if doors then doors.finish(true) end
	local holder=F(screen,0,0,0,0)
	holder.Name="Portas"
	holder.Size=UDim2.fromScale(1,1)
	local function leaf(upper)
		local f=F(holder,0,0,0,0,Color3.fromHex("2A333D"))
		f.Size=U(1,0,.5,1)
		f.Position=upper and U(0,0,-.5,-1) or U(0,0,1,0)
		local light,dark=Color3.fromHex("9AA7B4"),Color3.fromHex("46515C")
		W.shade(f,upper and light or dark,upper and dark or light,90)
		for i=1,3 do
			local seam=F(f,0,0,0,0,ink)
			seam.Size=U(1,0,0,2)
			seam.Position=U(0,0,i/4,0)
			seam.BackgroundTransparency=.55
		end
		local band=F(f,0,0,0,0)
		band.Size=U(1,0,0,18)
		band.Position=upper and U(0,0,1,-18) or U(0,0,0,0)
		W.hazard(band,hot,ink,24)
		W.rivets(f,16,8)
		return f
	end
	local upper,lower=leaf(true),leaf(false)
	local plate=F(holder,0,0,360,60,ink,6)
	centered(plate,.5,0)
	plate.Visible=false
	W.line(plate,hot)
	L(plate,string.upper(tostring(name)),14,5,332,50,30,hot,W.title or W.black,true)
	local state={done=false}
	local conn
	function state.finish(now)
		if state.done then return end
		state.done=true
		if conn then conn:Disconnect() conn=nil end
		plate.Visible=false
		if now then holder:Destroy() return end
		W.tween(upper,.35,{Position=U(0,0,-.5,-1)},Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
		W.tween(lower,.35,{Position=U(0,0,1,0)},Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
		task.delay(.37,function()
			holder:Destroy()
			if doors==state then doors=nil end
		end)
	end
	doors=state
	W.tween(upper,.35,{Position=U(0,0,0,0)},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
	W.tween(lower,.35,{Position=U(0,0,.5,-1)},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
	task.delay(.35,function() if not state.done then plate.Visible=true end end)
	task.delay(.67,function() state.finish() end)
	conn=Input.InputBegan:Connect(function(io)
		local t=io.UserInputType
		if t==Enum.UserInputType.Keyboard or t==Enum.UserInputType.Touch or t==Enum.UserInputType.MouseButton1
			or t==Enum.UserInputType.Gamepad1 then state.finish() end
	end)
end
local challenge=require(script.Parent:WaitForChild("Excavate"))
local function finishDig(id)
	if not challenge.close(id) then return end
	if shovel and shovel.stop then shovel.stop() end
	digging=false
	Prompts.Enabled=not menu and not fighting
	updateChat()
	drawHUD()
end
local function look()
	local char=p.Character
	local hrp=char and char:FindFirstChild("HumanoidRootPart")
	if starting or not hrp or fighting then return end
	local cf=hrp.CFrame
	local cam=workspace.CurrentCamera
	if zone=="Shop" then
		cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(-2.5,6.5,9),cf.Position+Vector3.new(1,1,-6))
	else
		cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(0,5.4,13.5),cf.Position+Vector3.new(0,zone=="Yard" and 7.1 or .8,-4))
	end
	cam.Focus=CFrame.new(cf.Position)
end
local function enter()
	if not starting then return end
	starting=false
	ui.Enabled=true
	Prompts.Enabled=true
	updateChat()
	look()
	refresh()
	send("Ready")
end
loadMenu=MainMenu(gui,enter)
remote.OnClientEvent:Connect(function(cmd,a,b,c)
	if cmd=="Battle" then
		-- Fecha os painéis sem devolver o chat: o Battle o oculta logo em seguida.
		if a.kind=="Start" or a.kind=="Queue" then
			close(true)
			task.delay(1,updateChat)
		end
		if a.kind=="Campaign" then open("Duels","Campaign") else Battle.receive(a) end
	elseif cmd=="Board" then Duels.board(a)
	elseif cmd=="Profile" then
		local changed=zone~=b
		data,zone=a,b
		if starting then loadMenu(data,c) end
		if changed then
			close()
			ambient(zone)
			task.delay(.12,look)
		end
		pedestal()
		refresh()
	elseif cmd=="Saving" then
		saveBanner.Visible=a==true
		if a==false then notice("Conexão restabelecida. Progresso salvo.") end
	elseif cmd=="Notice" then notice(a,b,c)
	elseif cmd=="Open" then open(a,b)
	elseif cmd=="DigHit" then challenge.feedback(a,b,true,c)
	elseif cmd=="DigMiss" then challenge.feedback(a,nil,false)
	elseif cmd=="DigEnd" then finishDig(a)
	elseif cmd=="Dig" then
		if menu then close() end
		digging=true
		Prompts.Enabled=false
		hud.Visible=false
		updateChat()
		challenge.show(ui,b,send)
		task.delay(a+C.Mining.missDelay+1.5,function() finishDig(b.id) end)
		if shovel and type(shovel.start)=="function" then pcall(shovel.start,b.period) end
	elseif cmd=="Travel" then transition(a) end
end)
Input.InputBegan:Connect(function(key,used)
	if starting or used or fighting or Input:GetFocusedTextBox() or not data then return end
	local k=key.KeyCode
	if menu=="Shop" then
		if k==Enum.KeyCode.X or k==Enum.KeyCode.ButtonB then close() end
		return
	end
	if k==Enum.KeyCode.E or k==Enum.KeyCode.ButtonX then dig()
	elseif k==Enum.KeyCode.B then if menu=="Tools" then close() else request("Tools") end
	elseif k==Enum.KeyCode.R or k==Enum.KeyCode.DPadUp then if menu=="Ranking" then close() else request("Ranking") end
	elseif (k==Enum.KeyCode.X or k==Enum.KeyCode.ButtonB) and menu then close()
	elseif k==Enum.KeyCode.Three or k==Enum.KeyCode.ButtonY then search() end
end)
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
p.CharacterAdded:Connect(function() close() task.delay(.5,look) task.delay(1.2,refresh) end)
task.spawn(function()
	for i=1,12 do
		local ok=pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
		end)
		if ok then break end
		task.wait(.3)
	end
end)
-- Recolhe o chat legado só na entrada. Com TextChatService, a janela é reposicionada
-- por chatLayout e o jogador continua podendo abri-la pelo botão do Roblox.
task.spawn(function()
	if textChat() then return end
	for _=1,12 do
		if pcall(function() StarterGui:SetCore("ChatActive",false) end) then break end
		task.wait(.35)
	end
end)
repeat send("Sync") task.wait(1.2) until data
print("[Steel Scrap] Cliente pronto •",data.online and "DataStore" or "sessão local")
