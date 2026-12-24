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
local X=require(steel:WaitForChild("Expansao"))
local Robot=require(steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local Entrega=require(script.Parent:WaitForChild("Entrega"))
local fx=W.fx
local Camera=require(script.Parent:WaitForChild("PlayerCamera"))
local MainMenu=require(script.Parent:WaitForChild("MainMenu"))
local HUD=require(script.Parent:WaitForChild("HUD"))
local Garage=require(script.Parent:WaitForChild("Garage"))
local Ranking=require(script.Parent:WaitForChild("Ranking"))
local Duels=require(script.Parent:WaitForChild("Duels"))
local Central=require(script.Parent:WaitForChild("Central"))
local Painel=require(script.Parent:WaitForChild("Painel"))
local Colecao=require(script.Parent:WaitForChild("Colecao"))
local section,waypoint,marker
local Battle=require(script.Parent:WaitForChild("Battle"))
local remote=steel:WaitForChild("Channel")
local F,L,B=W.frame,W.label,W.button
local ink,metal,hot,ice,paper,dim=W.ink,W.metal,W.hot,W.ice,W.paper,W.dim
local U=UDim2.new
local data,zone,menu,display,toast
local fighting,digging=false,false
local starting=true
local loadMenu
local toastY=85
-- O chat do Roblox se sobrepõe a ScreenGuis. Oculte durante os painéis
-- e a luta, restaurando a configuração que estava ativa antes de entrar.
local chatBefore,touchBefore
local guiService=game:GetService("GuiService")
local function updateCoreUI()
	-- Os painéis ocupam a área do controle virtual. A luta já tem seu próprio direcional.
	if menu or fighting or starting then
		if touchBefore==nil then touchBefore=guiService.TouchControlsEnabled end
		guiService.TouchControlsEnabled=false
	elseif touchBefore~=nil then
		guiService.TouchControlsEnabled=touchBefore
		touchBefore=nil
	end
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
-- O chat legado não permite reduzir a janela em telas estreitas.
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
updateCoreUI()
-- Estenda somente o fundo dos menus até as bordas. Os controles continuam
-- na área segura da interface, livres do menu do Roblox e dos recortes do celular.
local backdrop=gui("FundoOficina",4,true)
backdrop.Enabled=false
backdrop.ScreenInsets=Enum.ScreenInsets.None
backdrop.ClipToDeviceSafeArea=false
local compatibility=ui.SafeAreaCompatibility
local background=F(backdrop,0,0,0,0,ink)
background.Size=UDim2.fromScale(1,1)
local atmosphere
local band=F(background,0,0,0,0)
band.Name="BarraEstacao"
local finish=F(band,0,0,0,0,W.steel,9)
finish.AnchorPoint=Vector2.new(.5,.5)
W.shade(finish,paper,Color3.fromHex("6483B8"),85)
local pattern=W.screenPrint(finish,0,0,0,0,W.blue,.25)
if pattern then pattern.Size=UDim2.fromScale(1,1) end
local underline=F(finish,0,0,0,2,ice)
underline.Position=U(0,0,1,-2)
underline.Size=U(1,0,0,2)
fx.case(finish,ice)
local stamp=W.icon(finish,"Forge",-19,-4,51)
local heading=L(band,"",0,0,0,0,29,paper,W.black,true)
heading.Name="TituloEstacao"
heading.AnchorPoint=Vector2.new(.5,.5)
heading.Position=UDim2.fromScale(.5,.5)
local refresh,open,close
local exit=B(band,"Sair",0,0,82,44,W.red,function() close() end)
exit.Name="Sair"
exit.AnchorPoint=Vector2.new(1,.5)
local insetBody=F(ui,0,0,0,0)
local stationBody=ui
local function coverStation(page)
	local active=menu~=nil
	if active then
		ui.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
		band.Visible=menu=="Shop"
		if page then
			if atmosphere then atmosphere:Destroy() atmosphere=nil end
			if menu~="Shop" or page==2 then atmosphere=fx.factory(background,menu=="Shop") end
			if menu=="Shop" then
				stamp.Visible=page==1
				heading.Text=page==1 and "FABRICAÇÃO" or "MONTAGEM"
				background.BackgroundTransparency=page==2 and 1 or 0
			else
				local dim=({Tools=.32,Settings=.28,Duels=.21,Ranking=.23})[menu] or .25
				background.BackgroundTransparency=dim
				if menu=="Ranking" then W.reveal(background,dim) end
			end
		end
		local origin,margin=game:GetService("GuiService"):GetGuiInset()
		local screenOffset=ui.AbsolutePosition-backdrop.AbsolutePosition
		local insetX=math.max(0,screenOffset.X,margin.X)
		local top=math.max(54,origin.Y,screenOffset.Y)
		local extra=menu=="Shop" and top-math.max(origin.Y,screenOffset.Y) or 0
		stationBody=extra>0 and insetBody or ui
		insetBody.Position=U(0,0,0,extra)
		insetBody.Size=U(1,0,1,-extra)
		band.Size=U(1,0,0,top)
		exit.Position=U(1,-16-insetX,.5,math.max(0,top-58)/2)
		heading.Position=U(.5,0,.5,math.max(0,top-58)/2)
		local titleWidth=math.clamp(ui.AbsoluteSize.X-392,100,270)
		heading.Size=U(0,titleWidth,0,38)
		finish.Position=heading.Position
		finish.Size=U(0,titleWidth+24,0,44)
	elseif backdrop.Enabled then
		if atmosphere then atmosphere:Destroy() atmosphere=nil end
		ui.SafeAreaCompatibility=compatibility
	end
	backdrop.Enabled=active
end
local screen=gui("Transicao",7,true)
screen.ScreenInsets=Enum.ScreenInsets.None
screen.ClipToDeviceSafeArea=false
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
-- O saldo ocupa o centro livre da barra nativa, dentro dos recortes do aparelho.
local rail=gui("RecursosHUD",5,true)
rail.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
rail.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
rail.Enabled=false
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
	W.plate(obj,color)
	if tier then W.icon(obj,20+tier,5,1,44)
	elseif err then W.stripes(obj,13,15,17,color)
	else W.icon(obj,"Core",7,4,39) end
	local timer=F(obj,12,43,432,2,color)
	W.animate(timer,2.25,{Size=UDim2.fromOffset(0,2)})
	if err then
		fx.weld(obj,UDim2.fromScale(.04,.5),color,.52)
	elseif tier then
		fx.weld(obj,UDim2.fromScale(.065,.5),color,tier>=4 and 1.35 or .64)
		if tier>=4 then fx.live(obj,color) end
	end
	L(obj,msg,51,2,392,44,18,color,W.code,true)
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
local function search(page)
	if not data or fighting or menu or busy() then return end
	open("Duels",page)
end

local function pedestal()
	if display then display:Destroy() display=nil end
	if zone=="Shop" and menu~="Shop" then display=Robot.build(workspace,CFrame.new(600,1,-3)*CFrame.Angles(0,math.pi,0),C.fighter(data).spec) end
end
-- As vitrines devolvem a memória de malhas a menus e lutas, que montam outros robôs.
local function shelf()
	if data then Colecao.update(data,not fighting and not menu and zone or nil) end
end
-- Contadores que rolam até o valor novo. O rótulo pode ser recriado pelo HUD.
local counters={credits={},scrap={}}
local function counterText(key,v)
	v=math.floor(v+.5)
	if key=="credits" then return v.." CR" end
	return v.." / "..C.capacity(data)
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
-- Os depósitos usam o aviso nativo do Roblox. A dica só orienta a primeira coleta.
local yardHint,promptActive
local function updateHint()
	if yardHint then yardHint.Visible=not promptActive end
end
Prompts.PromptShown:Connect(function(pr)
	promptActive=pr
	updateHint()
end)
Prompts.PromptHidden:Connect(function(pr)
	if promptActive==pr then promptActive=nil updateHint() end
end)
-- O guia só sinaliza a bancada e seu portal. O prompt nativo ainda abre a estação.
local function clearMarker()
	if marker then marker.light:Destroy() marker=nil end
end
local function guide(page)
	waypoint=page
	close()
end
local function route(parent,y,sw)
	local world=workspace:FindFirstChild("SteelWorld")
	local yard=zone~="Shop"
	local dest=yard and "Portal_Shop" or waypoint==1 and "BancadaFabricacao" or "Bancada"
	local target=world and (zone=="Yard" or zone=="Shop") and world:FindFirstChild(dest,true)
	if not target then return end
	local name=yard and "Oficina" or waypoint==1 and "Fabricação" or "Montagem"
	local w=math.min(sw-28,222)
	local b=W.button(parent,"",math.floor((sw-w)/2),y,w,45,metal,function()
		waypoint=nil
		refresh()
	end)
	b.Name="DestinoOficina"
	W.icon(b,yard and "Gear" or waypoint==1 and "Forge" or "Helmet",6,3,35)
	local txt=L(b,name,43,2,w-75,38,17,paper,W.bold,true)
	L(b,"×",w-33,1,29,40,23,hot,W.black,true)
	local light=W.make("Highlight",target,{Name="DestinoOficina",Adornee=target,OutlineColor=hot,FillColor=hot,FillTransparency=.77})
	marker={part=target,label=txt,name=name,light=light}
end
local lastJump,jumpTimer="",0
local drawHUD
Run.RenderStepped:Connect(function(dt)
	if marker and marker.part.Parent then
		local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local camera=workspace.CurrentCamera
		if root and camera then
			local dist=math.round((root.Position-marker.part.Position).Magnitude)
			if dist~=marker.distance or camera.CFrame~=marker.camera then
				local point=camera.CFrame:PointToObjectSpace(marker.part.Position)
				local arrow=math.abs(point.X)>math.abs(point.Z)*.26 and (point.X<0 and "←" or "→") or (point.Z>0 and "↓" or "↑")
				marker.label.Text=arrow.."  "..marker.name.."   "..dist.." studs"
				marker.distance,marker.camera=dist,camera.CFrame
			end
		end
	end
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
	yardHint=nil
	clearMarker()
	hud:ClearAllChildren()
	rail:ClearAllChildren()
	counters.credits.label,counters.scrap.label=nil,nil
	hud.Visible=not starting and not menu and not fighting and not digging
	rail.Enabled=hud.Visible
	if not hud.Visible then return end
	local size=ui.AbsoluteSize
	chatLayout(size)
	local sw,sh=size.X,size.Y
	if sw<40 or sh<60 then return end
	local cap=C.capacity(data)
	local count=C.load(data)
	local level,done,need=X.level(data.xp or 0)
	local mission=X.current(data)
	local info={level=level,ratio=need and done/need or 1,text="Todas as missões principais concluídas"}
	if mission then
		local have,goal,ready=X.progress(data,mission)
		info.ready=ready
		info.text=ready and "Resgatar: "..mission.title or mission.title..(goal>1 and "   "..have.."/"..goal or "")
	end
	if data.demo then info.text="DEMO  •  "..info.text end
	local full=count>=cap
	local hx,hy,hw,bottom=HUD.draw(hud,rail,size,Input.TouchEnabled and jumpRect(size),count,cap,data.credits,counter,request,search,info)
	if waypoint then route(hud,bottom+6,sw) end
	toastY=bottom+(marker and 80 or 30)
	if not marker and X.isMine(zone) and (full or not data.dug) then
		local msg=full and "Mochila cheia · Vá ao sucateiro" or "Chegue perto da sucata"
		local hint=F(hud,hx,hy+5,hw,34,ink,5)
		hint.Name="Dica"
		W.plate(hint,full and hot or W.ice)
		W.icon(hint,full and "Case" or "Shovel",6,3,28)
		L(hint,msg,38,0,hw-45,34,16,full and hot or paper,W.code,true)
		yardHint=hint
		updateHint()
	end
end
refresh=function()
	if not data or fighting then return end
	if menu=="Shop" or menu=="Tools" then coverStation() end
	drawHUD()
	if menu=="Duels" then Duels.show(ui,data,send,close)
	elseif menu=="Ranking" then
		Ranking.draw(ui,close,data,section==2,function()
			section=section==2 and 1 or 2
			Ranking.clear()
			refresh()
		end)
	elseif menu and Painel.has(menu) then
		Painel.draw(ui,data,menu,section,{send=send,open=open,close=close,guide=guide,zone=zone,redraw=refresh,
			say=function(msg) notice(msg,nil,true) end,
			choose=function(i) if section~=i then section=i refresh() end end})
	elseif menu=="Robots" then
		Central.draw(ui,data,menu,section,function(i)
			if section~=i then section=i refresh() end
		end,open,guide,close)
	elseif menu=="Settings" then HUD.settings(ui,refresh,close,function() request("Ranking") end)
	elseif menu then Garage.draw(stationBody,data,send,refresh,close) end
end
-- keepChat evita reexibir o chat por um instante quando a luta vai começar.
close=function(keepChat)
	Entrega.clear()
	if menu and not keepChat and not fighting then fx.shutter(screen,true) end
	local restorePedestal=menu=="Shop" and zone=="Shop"
	menu=nil
	coverStation()
	if keepChat~=true then updateCoreUI() end
	HUD.clear()
	Central.clear()
	Painel.clear()
	Ranking.clear()
	Duels.clear()
	Garage.clear()
	if restorePedestal then pedestal() end
	shelf()
	Prompts.Enabled=not starting and not fighting
	if data then drawHUD() end
end
local pages={Settings=true,Duels=true,Tools=true,Ranking=true,Robots=true}
open=function(mode,page,won,chapter)
	if starting or fighting or not data or digging then return end
	if mode=="Store" then mode,page="Tools","Store" end
	if mode=="Leagues" then mode,page="Duels","Campaign" end
	if not pages[mode] and not Painel.has(mode) and not (mode=="Shop" and zone=="Shop") then return end
	if menu then Entrega.clear() HUD.clear() Central.clear() Painel.clear() Ranking.clear() Garage.clear() Duels.clear() end
	menu,section=mode,Painel.has(mode) and type(page)=="number" and page or 1
	if mode=="Shop" and waypoint==page then waypoint=nil end
	if mode=="Shop" and display then display:Destroy() display=nil end
	shelf()
	coverStation(page or 2)
	if mode=="Shop" then fx.shutter(screen,false) end
	updateCoreUI()
	Prompts.Enabled=false
	if mode=="Duels" then
		drawHUD()
		Duels.show(ui,data,send,close,page or "Home",won,chapter)
		return
	end
	if mode=="Shop" or mode=="Tools" then Garage.open(mode,page,data) end
	refresh()
end
Battle.init(fightUI,remote,function(active,chapter)
	fighting=active
	close()
	-- As vitrines devolvem a memória de malhas antes de os lutadores serem montados.
	shelf()
	ui.Enabled=not active
	if not active and zone then Camera.follow() ambient(zone) end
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
		local f=F(holder,0,0,0,0,W.steel)
		f.Size=U(1,0,.5,1)
		f.Position=upper and U(0,0,-.5,-1) or U(0,0,1,0)
		local light,dark=Color3.fromHex("AECFF4"),Color3.fromHex("334973")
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
		fx.gears(f,UDim2.fromScale(upper and .15 or .85,.5),136,hot)
		return f
	end
	local upper,lower=leaf(true),leaf(false)
	local plate=F(holder,0,0,360,60,ink,6)
	centered(plate,.5,0)
	plate.Visible=false
	W.plate(plate,hot)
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
	task.delay(.35,function() if not state.done then plate.Visible=true fx.weld(holder,UDim2.fromScale(.5,.5),hot,1.65) end end)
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
	updateCoreUI()
	drawHUD()
end
-- Abre a vista por cima do avatar, devolvendo a altura normal ao sair do ponto de chegada.
local arrival
local function finishArrival()
	if not arrival then return end
	arrival.link:Disconnect()
	if arrival.cam.CameraType==Enum.CameraType.Custom and not fighting then arrival.cam.FieldOfView=arrival.field end
	if arrival.h.Parent then arrival.h.CameraOffset=arrival.old end
	arrival=nil
end
local function frameArrival(char,hrp)
	local h=char:FindFirstChildOfClass("Humanoid")
	if not h then return end
	local old=p.CameraMinZoomDistance
	local cam=workspace.CurrentCamera
	local field=cam.FieldOfView
	p.CameraMinZoomDistance=math.max(old,15)
	local point=hrp.Position
	local start=h.CameraOffset
	local clock=os.clock()
	local aligned=false
	local function step()
		if p.Character~=char or not hrp.Parent or not h.Parent or zone~="Yard" or fighting or cam~=workspace.CurrentCamera then finishArrival() return end
		local ratio=math.clamp(1-(hrp.Position-point).Magnitude/13,0,1)
		local camera=workspace.CurrentCamera
		local zoom=(camera.CFrame.Position-camera.Focus.Position).Magnitude
		if not aligned and os.clock()-clock>.12 and (hrp.Position-point).Magnitude<1 then
			-- O controlador nativo escolhe a inclinação padrão no primeiro quadro.
			if camera.CameraType==Enum.CameraType.Custom then
				local focus=hrp.Position+Vector3.new(0,4.14,0)
				camera.CFrame=CFrame.lookAt(focus+Vector3.new(0,-.43,15),focus)
			end
			aligned=true
		end
		if os.clock()-clock>.4 then ratio*=math.clamp((zoom-6)/8,0,1) end
		if camera.CameraType==Enum.CameraType.Custom then
			camera.FieldOfView=field+(43-field)*ratio
		end
		h.CameraOffset=start+Vector3.new(0,2.62*ratio,0)
		if ratio<=0 and os.clock()-clock>.25 then finishArrival() end
	end
	arrival={link=Run.RenderStepped:Connect(step),h=h,old=start,cam=cam,field=field}
	step()
	task.delay(.22,function()
		if p.CameraMinZoomDistance==math.max(old,15) then p.CameraMinZoomDistance=old end
	end)
end
local function look()
	local char=p.Character
	local hrp=char and char:FindFirstChild("HumanoidRootPart")
	if starting or fighting or not Camera.follow() or not hrp then return end
	local cf=hrp.CFrame
	local cam=workspace.CurrentCamera
	finishArrival()
	if zone=="Shop" then
		cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(-2.5,6.5,9),cf.Position+Vector3.new(1,1,-6))
	else
		cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(0,4,15),cf.Position+Vector3.new(0,zone=="Yard" and 4.38 or .8,-4))
		if zone=="Yard" and (cf.Position-Vector3.new(0,3.5,76)).Magnitude<7 then frameArrival(char,hrp) end
	end
	cam.Focus=CFrame.new(cf.Position)
end
local function enter()
	if not starting then return end
	starting=false
	loadMenu=nil
	ambient(zone)
	ui.Enabled=true
	Prompts.Enabled=true
	updateCoreUI()
	look()
	refresh()
	send("Ready")
end
Camera.watch()
ambient("Shop")
loadMenu=MainMenu(gui,enter)
remote.OnClientEvent:Connect(function(cmd,a,b,c)
	if cmd=="Battle" then
		-- Fecha os painéis sem devolver o chat: o Battle o oculta logo em seguida.
		if a.kind=="Start" or a.kind=="Queue" then
			close(true)
			task.delay(1,updateCoreUI)
		end
		if a.kind=="Campaign" then open("Duels","Campaign") else Battle.receive(a) end
	elseif cmd=="Board" then Duels.board(a)
	elseif cmd=="Profile" then
		local changed=zone~=b
		local last=data
		data,zone=a,b
		if starting then loadMenu(data,c) end
		if changed then
			close()
			if not starting then Camera.follow() ambient(zone) end
			task.delay(.12,look)
		end
		pedestal()
		shelf()
		refresh()
		if last and not changed and not starting and not fighting then
			local reward=Entrega.detect(last,data)
			if reward and (menu=="Shop" or menu=="Tools") then
				Entrega.show(ui,reward,data)
			elseif data.credits>last.credits and menu=="Tools" then
				local stock=ui:FindFirstChild("Saldo0",true)
				if stock then fx.weld(stock,UDim2.fromScale(.5,.5),hot,.95) fx.glint(stock,hot) end
			elseif not menu and not digging then
				local gain=C.load(data)-C.load(last)
				local label=gain>0 and counters.scrap.label or (data.credits>last.credits and counters.credits.label)
				if label then fx.deposit(ui,label,gain>0 and 26 or 20) end
			end
		end
	elseif cmd=="Saving" then
		saveBanner.Visible=a==true
		if a==false then notice("Conexão restabelecida. Progresso salvo.") end
	elseif cmd=="Notice" then notice(a,b,c)
	elseif cmd=="Level" then
		if hud.Visible then fx.weld(ui,UDim2.fromScale(.5,.16),hot,1.35) end
	elseif cmd=="Open" then open(a,b)
	elseif cmd=="DigHit" then challenge.feedback(a,b,true,c)
	elseif cmd=="DigMiss" then challenge.feedback(a,nil,false)
	elseif cmd=="DigEnd" then finishDig(a)
	elseif cmd=="Dig" then
		if menu then close() end
		digging=true
		Prompts.Enabled=false
		clearMarker()
		hud.Visible=false
		rail.Enabled=false
		updateCoreUI()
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
	if k==Enum.KeyCode.B or (not menu and k==Enum.KeyCode.DPadDown) then if menu=="Tools" then close() else request("Tools") end
	elseif k==Enum.KeyCode.R or k==Enum.KeyCode.DPadUp then if menu=="Ranking" then close() else request("Ranking") end
	elseif (k==Enum.KeyCode.X or k==Enum.KeyCode.ButtonB) and menu then close()
	elseif k==Enum.KeyCode.Three or k==Enum.KeyCode.ButtonY then search() end
end)
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
-- A barra nativa pode mudar de largura quando o Roblox termina de carregar.
if guiService.GetPropertyChangedSignal then
	guiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
		if data and hud.Visible then drawHUD() end
	end)
end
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
