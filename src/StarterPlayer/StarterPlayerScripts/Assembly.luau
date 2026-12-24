-- Montagem. O rascunho só vira equipamento após validação de todo o conjunto.
local Run=game:GetService("RunService")
local Market=game:GetService("MarketplaceService")
local Players=game:GetService("Players")
local Input=game:GetService("UserInputService")
local steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(steel:WaitForChild("Config"))
local Robot=require(steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local F,B,I=W.frame,W.button,W.icon
local ink,steelBg,metal,edge=W.ink,W.steel,W.metal,W.edge
local hot,ice,paper,dim=W.hot,W.ice,W.paper,W.dim
local black,bold,code=W.black,W.bold,W.code
local U=UDim2.fromOffset
local Assembly={}
local fx=W.fx
local hangar=require(script.Parent:WaitForChild("Hangar"))
local Gui=game:GetService("GuiService")
local accent=W.ice
local slate=W.ink
local tab,slot,draft,focus,zoom,poseStart,editor,box,typed
local browsing,confirmBuy
local scope,scroller,panel,model,shot,view,rotateBtn,built,layout
local cameraInset=Vector2.zero
local auto=true
local controls
function Assembly.setAuto(value) auto=value end
local scrollY=0
local L=W.label
-- yaw é o ângulo exibido; goal é o alvo. O RenderStepped aproxima um do outro.
local spin,drag=true,nil
local yaw,goal=0,0
local SPIN=math.pi/15       -- uma volta em 30 segundos
local DRAG_RANGE=4.4        -- o arraste é independente do motor automático
local DEAD=6                -- zona morta do arraste, em pixels
-- Assinatura estável da aparência. Só reconstrói o robô quando ela muda.
local function specKey(v)
	if type(v)~="table" then return tostring(v) end
	local keys={}
	for k in pairs(v) do table.insert(keys,tostring(k)) end
	table.sort(keys)
	local out={}
	for _,k in ipairs(keys) do
		local item=v[k]
		if item==nil then item=v[tonumber(k)] end
		table.insert(out,k.."="..specKey(item))
	end
	return "{"..table.concat(out,",").."}"
end
local function setSpin(value)
	spin=value
	if rotateBtn and rotateBtn.TextLabel then rotateBtn.TextLabel.Text=spin and "Pausar giro" or "Girar" end
end
local function scrolling(on)
	if scroller then scroller.ScrollingEnabled=on end
end
local function release()
	if scope and Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=nil end
	if shot then shot.close() shot=nil end
	if model then model:Destroy() model=nil end
	if scope then scope:Destroy() end
	scope,scroller,panel,view,rotateBtn,built,layout,drag,box=nil,nil,nil,nil,nil,nil,nil,nil,nil
end
function Assembly.clear()
	release()
	if controls then controls:Enable() controls=nil end
	editor,typed,draft=nil,nil,nil
end
local function restore(d)
	browsing,confirmBuy=d.robot or "Rebite",false
	draft={robot=browsing,parts=table.clone(d.parts),models=table.clone(d.models or {})}
	for _,k in {"paint","number","decal","pose"} do draft[k]=d[k] or 1 end
	yaw,goal,zoom,poseStart=0,0,1,os.clock()
	setSpin(auto)
end
function Assembly.open(d)
	tab,slot,focus,scrollY=1,3,"Aba1",0
	restore(d)
	local playerScripts=Players.LocalPlayer:WaitForChild("PlayerScripts")
	local module=playerScripts:FindFirstChild("PlayerModule")
	if module then
		local ok,value=pcall(function() return require(module):GetControls() end)
		if ok and value then controls=value controls:Disable() end
	end
end
function Assembly.state()
	return {spin=spin,yaw=yaw,goal=goal,zoom=zoom,dragging=drag~=nil and drag.active==true,view=view}
end
local function magnify(delta)
	zoom=math.clamp(zoom+delta,.8,1.85)
end
local function turn(sign)
	setSpin(false)
	goal+=sign*math.pi/4
end
local function buildModel(spec)
	if model then model:Destroy() end
	model=Robot.build(workspace,hangar.pose(.28-yaw),spec)
	model.Name="RoboMontagem"
end
local function preview(frame,spec,x,y,w,h)
	view=F(frame,x,y,w,h)
	view.Name="RecorteOficina"
	shot=hangar.open()
	buildModel(spec)
	-- Botão transparente acima da câmera: recebe toque e clique sem deixar a rolagem
	-- do painel roubar o gesto. As setas giram 45° com transição suave.
	local region=W.hit(frame)
	region.Name="GiroManual"
	region.Selectable=false
	region.Position=U(x,y)
	region.Size=U(w,h)
	region.ZIndex=5
	for _,sign in ipairs({-1,1}) do
		local arrow=B(region,sign<0 and "‹" or "›",sign<0 and 6 or w-56,math.max(126,h/2-26),52,52,metal,function()
			turn(sign)
		end,ice)
		arrow.ZIndex=6
	end
	region.InputChanged:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseWheel then magnify(input.Position.Z*.1) end
	end)
	region.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
			drag={pointer=input,x=input.Position.X,base=goal,active=false}
			scrolling(false)
		end
	end)
end
-- Aplica o deslocamento horizontal. Só vira arraste depois da zona morta.
local function move(x)
	local dx=x-drag.x
	if not drag.active then
		if math.abs(dx)<DEAD then return end
		drag.active=true
		drag.base=goal
		setSpin(false)
	end
	local w=view and view.AbsoluteSize.X or 400
	goal=drag.base+dx*DRAG_RANGE/math.max(1,w)
end
local function finish()
	drag=nil
	scrolling(true)
end
local function same(input)
	return input==drag.pointer or (input.UserInputType==Enum.UserInputType.MouseMovement
		and drag.pointer.UserInputType==Enum.UserInputType.MouseButton1)
end
Input.InputChanged:Connect(function(input)
	if drag and same(input) then move(input.Position.X) end
end)
Input.InputEnded:Connect(function(input)
	if not drag then return end
	if input==drag.pointer or (input.UserInputType==Enum.UserInputType.MouseButton1
		and drag.pointer.UserInputType==Enum.UserInputType.MouseButton1) then
		-- Em um arraste rápido o dispositivo pode agrupar os eventos intermediários.
		move(input.Position.X)
		finish()
	end
end)
-- Ao perder o foco, encerra o gesto mantendo o ângulo e devolve a rolagem.
Input.WindowFocusReleased:Connect(function() if drag then finish() end end)
Input.InputBegan:Connect(function(input)
	if not scope or editor or Input:GetFocusedTextBox() then return end
	local k=input.KeyCode
	if k==Enum.KeyCode.ButtonL1 then turn(-1)
	elseif k==Enum.KeyCode.ButtonR1 then turn(1)
	elseif k==Enum.KeyCode.ButtonL2 then magnify(-.12)
	elseif k==Enum.KeyCode.ButtonR2 then magnify(.12) end
end)
Run.RenderStepped:Connect(function(dt)
	if not model or not model.Parent or not shot then return end
	if spin and not (drag and drag.active) then goal+=dt*SPIN end
	yaw+=(goal-yaw)*(1-math.exp(-dt*14))
	if math.abs(goal-yaw)<1e-4 then yaw=goal end
	local fitting=tab==3
	local rect=view.AbsoluteSize
	shot.assembly(view.AbsolutePosition+rect*.5+cameraInset,rect,zoom,fitting)
	-- A bancada e os braços ficam imóveis. Só o robô gira sobre o eixo do berço.
	model.PrimaryPart.CFrame=hangar.pose(.28-yaw)
	if fitting then
		local time=os.clock()
		Robot.entrance(model,C.Poses,draft.pose,math.min(1,(time-poseStart)/C.Entrance.pose),time)
	else
		Robot.pose(model,"Preview",0,os.clock())
	end
end)

local function stats(frame,d,x,y,w,h)
	local s=C.stats(d)
	local fields={{"VIDA",s.hp},{"LEVE/FORTE",C.damage(d,"Left").."/"..C.damage(d,"Right")},{"DEFESA",s.defense.."%"},{"VELOC.",s.speed},{"ENERGIA",s.energy}}
	local dx=math.floor(w/5)
	for i,item in ipairs(fields) do
		local xx=x+(i-1)*dx
		if i>1 then F(frame,xx,y+4,1,h-9,metal) end
		L(frame,item[1],xx,y,dx,18,16,dim,code,true)
		local bar=F(frame,xx+5,y+h-2,dx-10,2,i==1 and hot or ice)
		bar.BackgroundTransparency=.55
		L(frame,(tostring(item[2]):gsub("%.",",")),xx,y+18,dx,h-18,24,i==1 and hot or (i==5 and ice or paper),black,true)
	end
end
local function pad()
	return Input:GetLastInputType().Name:match("^Gamepad")
end
local function button(p,id,txt,x,y,w,h,bg,fn,col)
	local b=B(p,txt,x,y,w,h,bg,function() focus=id fn() end,col)
	b.Name=id
	if focus==id and pad() then Gui.SelectedObject=b end
	return b
end
local function title(parent,text,y,width)
	W.stripes(parent,3,y+6,12,accent)
	L(parent,text,29,y,width-29,25,16,paper,black)
end
local function options(panel,d,w,refresh,compact)
	local function cycle(field,list,label,y)
		local n=field=="number"
		local val=draft[field]
		local function change(step)
			draft[field]=n and (val+step)%100 or (val-1+step)%#list+1
			if field=="pose" then
				goal,poseStart=0,os.clock()
				setSpin(false)
			end
			refresh()
		end
		title(panel,label,y,w)
		F(panel,54,y+30,w-108,51,steelBg,8)
		button(panel,field.."Prev","‹",0,y+30,51,51,metal,function() change(-1) end)
		L(panel,n and string.format("%02d",val) or (field=="pose" and list[val].name or list[val]),54,y+30,w-108,51,19,paper,black,true)
		button(panel,field.."Next","›",w-51,y+30,51,51,metal,function() change(1) end)
	end
	if tab==1 then
		title(panel,"PINTURA DA CARROCERIA",2,w)
		local sw=(w+8)/4
		local chipH=compact and 50 or 55
		for i in C.Paints do
			local color=C.paintColor(draft.robot,i)
			local active=i==draft.paint
			local chip=button(panel,"Cor"..i,active and "✓" or "",(i-1)%4*sw,(compact and 32 or 36)+math.floor((i-1)/4)*(chipH+10),sw-8,chipH,color,function()
				draft.paint=i
				refresh()
			end,i==6 and ink or paper)
			if active then W.line(chip,paper,3) end
		end
		cycle("decal",C.Decals,"ADESIVO",174)
		cycle("number",nil,"NÚMERO DE ARENA",268)
		return 354
	elseif tab==3 then
		title(panel,"IDENTIDADE",0,w)
		local canBuy=d.hasName and (d.renames or 0)==0
		local enabled=not canBuy or (C.RenameProduct>0 and d.online)
		local txt=not d.hasName and "Escolher nome grátis" or (canBuy and (enabled and "Comprar troca de nome" or "Trocas indisponíveis") or "Trocar nome  •  "..d.renames.." disponível(is)")
		button(panel,"Nome",txt,0,30,w,48,metal,function()
			if not enabled then return end
			if canBuy then
				pcall(function() Market:PromptProductPurchase(Players.LocalPlayer,C.RenameProduct) end)
			else
				editor,typed,focus="write","","Avancar"
				refresh()
			end
		end,enabled and ice or dim)
		cycle("pose",C.Poses,"POSE DE ENTRADA",96)
		button(panel,"Repetir","Repetir entrada",0,184,w,46,metal,function()
			poseStart,goal=os.clock(),0
			setSpin(false)
		end,ice)
		return 242
	elseif tab==4 then
		title(panel,"GARAGEM    •    "..d.credits.." CR",0,w)
		L(panel,"Cada robô tem suas próprias peças.",0,25,w,24,16,dim,bold)
		for i,id in C.RobotOrder do
			local bot=C.Robots[id]
			local current=id==draft.robot
			local owned=d.garage and d.garage[id]
			local selected=id==browsing
			local y=55+57*(i-1)
			local row=button(panel,"Robot"..id,"",0,y,w,49,selected and steelBg or metal,function()
				browsing,confirmBuy=id,false
				refresh()
			end)
			F(row,9,8,8,33,bot.paint,3)
			L(row,bot.name,26,0,w-157,49,19,paper,black)
			L(row,current and "Em uso" or owned and "Na garagem" or bot.price.." CR",w-130,0,124,49,16,(current or owned) and ice or hot,black,true)
			if selected then W.line(row,accent,2) end
		end
		return 455
	end
	title(panel,"ENCAIXES   /   "..string.upper(C.Slots[slot].name),0,w)
	local sw=(w+7)/7
	for i,entry in C.Slots do
		local btn=button(panel,"Slot"..i,"",(i-1)*sw,30,sw-7,51,i==slot and metal or ink,function()
			slot=i
			refresh()
		end)
		I(btn,i,(sw-7-34)/2,6,34,C.Rarities[draft.parts[entry.key]].color)
		if i==slot then W.line(btn,accent) fx.live(btn,accent) end
	end
	local entry=C.Slots[slot]
	local key=entry.key
	local kind=C.kind(key)
	local y=95
	if kind then
		title(panel,"MODELOS NO INVENTÁRIO",y,w)
		y+=31
		local count=0
		for _,id in C.Catalog[kind] do
			if not C.owns(d,key,id) then continue end
			local item=C.Models[id]
			local selected=C.model(draft,key)==id
			local mw=(w-8)/2
			local b=button(panel,"Modelo"..id,item and item.name or entry.model,count%2*(mw+8),y+math.floor(count/2)*59,mw,51,selected and metal or ink,function()
				draft.models[key]=id
				refresh()
			end,selected and accent or paper)
			if selected then W.line(b,accent) fx.live(b,accent) end
			count+=1
		end
		y+=math.ceil(count/2)*59+4
		local item=C.Models[C.model(draft,key)]
		local desc
		if kind=="Arm" then
			local hand=key:sub(1,-4)
			local hit,skill=C.move(draft,hand),C.move(draft,hand.."Skill")
			desc=string.format("%d → %d de dano  •  %d EN  •  %.1f studs  •  %.2f s\n%s  /  %d EN",C.damage(d,hand),C.damage(draft,hand),hit.cost,hit.reach,C.duration(C.stats(draft),hit),skill.name,skill.cost)
		else
			desc=item and (item.effect or string.format("Defesa %+d p.p.    /    Velocidade %+d",item.armor,item.speed)) or (kind=="Leg" and "Suspensão original" or kind=="Core" and "Dínamo original. Suprema de dano puro." or "Peça original, sem bônus nem perda.")
		end
		L(panel,desc,0,y,w,43,16,ice,bold).TextWrapped=true
		y+=53
	end
	title(panel,"QUALIDADE",y,w)
	local n=0
	for i,r in C.Rarities do
		if d.bag[key][i]==0 then continue end
		local active=draft.parts[key]==i
		local bw=(w-16)/3
		local btn=button(panel,"Grau"..i,r.name,n%3*(bw+8),y+30+math.floor(n/3)*59,bw,51,active and metal or ink,function()
			draft.parts[key]=i
			refresh()
		end,r.color)
		if active then W.line(btn,r.color) fx.live(btn,r.color) end
		n+=1
	end
	y+=30+math.ceil(n/3)*59
	L(panel,entry.bonus.." por nível",0,y,w,32,16,dim)
	return y+42
end
local function nameDialog(d,w,h,send,refresh)
	local mask=F(panel,0,0,w,h,ink)
	mask.BackgroundTransparency=.18
	mask.Active=true
	mask.ZIndex=10
	local mw=math.min(w-28,448)
	local card=F(mask,(w-mw)/2,(h-270)/2,mw,270,slate,9)
	W.plate(card,accent)
	local confirm=editor=="confirm"
	L(card,confirm and "CONFIRMAR NOME" or "NOME DO ROBÔ",18,14,mw-36,31,23,accent,black)
	L(card,d.hasName and "Uma troca será usada se o filtro aprovar." or "O primeiro nome é grátis. As próximas trocas são pagas.",18,50,mw-36,42,17,paper,bold).TextWrapped=true
	if confirm then
		L(card,typed,18,103,mw-36,51,25,paper,black,true)
	else
		box=W.make("TextBox",card,{Name="NomeDigitado",Text=typed,PlaceholderText="De 2 a 20 caracteres",ClearTextOnFocus=false,
			BackgroundColor3=ink,TextColor3=paper,PlaceholderColor3=dim,TextSize=19,Font=Enum.Font.GothamBold,
			Position=U(18,103),Size=U(mw-36,51),BorderSizePixel=0,Selectable=true})
	end
	if box then W.line(box,ice) end
	local hint=L(card,"O número de arena é separado do nome.",18,158,mw-36,32,16,dim)
	button(card,"Cancelar",confirm and "Voltar" or "Cancelar",18,205,(mw-44)/2,47,metal,function()
		editor=confirm and "write" or nil
		focus=confirm and "Avancar" or "Nome"
		refresh()
	end)
	button(card,"Avancar",confirm and "Confirmar" or "Continuar",mw/2+4,205,(mw-44)/2,47,hot,function()
		if confirm then
			send("Rename",typed,true)
			editor,typed,focus=nil,nil,"Nome"
		else
			typed=box.Text:match("^%s*(.-)%s*$")
			local n=utf8.len(typed)
			if not n or n<2 or n>20 or typed:find("[%c#]") then
				hint.Text="Use de 2 a 20 caracteres, sem #."
				hint.TextColor3=W.red
				return
			end
			editor="confirm"
		end
		refresh()
	end)
	if pad() and box then Gui.SelectedObject=box end
end
function Assembly.draw(gui,d,send,refresh)
	local size=gui.AbsoluteSize
	-- A câmera usa o visor inteiro e o recorte da bancada começa abaixo da barra nativa.
	cameraInset=Vector2.new(0,math.max(0,Gui:GetGuiInset().Y-12))
	local stacked=size.X<size.Y*1.12
	local scale=stacked and math.min(size.X/410,size.Y/690,1.38) or math.min(size.X/748,size.Y/310,math.max(.91,math.min(1.45,size.Y/744)))
	local w,h=math.floor(size.X/scale),math.floor(size.Y/scale)
	local side=stacked and w or math.clamp(math.floor(w*.325),356,455)
	local vw,vh=stacked and w or w-side,stacked and math.floor(h*.48) or h
	local height=stacked and h-vh or h
	local stamp=size.X.."x"..size.Y
	if draft.robot~=(d.robot or "Rebite") then restore(d) end
	local previewOther=tab==4 and browsing~=draft.robot
	local owned=previewOther and d.garage and d.garage[browsing]
	local candidate=table.clone(previewOther and (owned or C.starter(browsing)) or draft)
	candidate.name=d.name
	local spec=C.fighter(candidate).spec
	local id=specKey(spec)
	if box and editor=="write" then typed=box.Text end
	box=nil
	local fresh=layout~=stamp
	if fresh then
		release()
		layout=stamp
		scope=F(gui,0,0,w+1,h+1)
		scope.Name,scope.Active,scope.ZIndex="Montagem",true,3
		scope:SetAttribute("KitRole","panel")
		W.make("UIScale",scope,{Scale=scale})
		preview(scope,spec,0,0,vw,vh-68)
		built=id
	elseif built~=id then
		buildModel(spec)
		fx.weld(scope,U(vw*.5,vh*.44),ice,1.16)
		built=id
	end
	if panel then panel:Destroy() end
	panel=F(scope,0,0,w,h)
	panel.ZIndex=7
	local toolsX=vw-134
	local headerW=math.clamp(vw*.31,126,300)
	local header=F(panel,12,12,headerW,69,ink,7)
	header.BackgroundTransparency=.05
	W.plate(header,accent)
	L(header,previewOther and C.Robots[browsing].name or C.fighter(d).name,12,4,headerW-21,30,22,accent,black)
	local pilot=Players.LocalPlayer.DisplayName or "Piloto"
	L(header,headerW<174 and pilot or "Piloto  •  "..pilot,12,36,headerW-21,25,17,paper,bold)
	rotateBtn=button(panel,"Giro",spin and "Pausar giro" or "Girar",toolsX,12,122,50,metal,function() setSpin(not spin) end,ice)
	for _,n in {-1,1} do
		button(panel,"Zoom"..n,n==1 and "+" or "−",toolsX+(n+1)*32,69,58,50,metal,function() magnify(n*.12) end)
	end
	local low=F(panel,12,vh-94,vw-24,83,ink,6)
	low.BackgroundTransparency=.05
	W.plate(low,ice)
	L(low,pad() and "LB RB  giro   /   LT RT  zoom" or (Input.TouchEnabled and "Arraste para girar  •  + / −" or "Arraste para girar  •  Role para zoom"),12,3,vw-48,22,15,dim,bold,true)
	stats(low,candidate,4,31,vw-32,48)
	local pane=F(panel,stacked and 0 or vw,stacked and vh or 0,side+1,height+1,slate)
	pane.Active=true
	W.plate(pane,ice)
	if fresh then fx.dock(pane,ice) end
	W.screenPrint(pane,0,0,side,75,W.blue,.27)
	F(pane,0,0,side,3,ice)
	local cw=side-32
	local tw=(cw-18)/4
	for i,txt in {"Cores","Peças","Visuais","Robôs"} do
		local active=tab==i
		button(pane,"Aba"..i,txt,16+(i-1)*(tw+6),11,tw,51,active and ice or metal,function()
			if i~=tab then
				tab,scrollY,confirmBuy=i,0,false
				if i==3 then poseStart,goal=os.clock(),0 setSpin(false) end
				refresh()
			end
		end,active and ink or paper)
	end
	F(pane,16,height-76,cw,1,metal)
	local visible=height-157
	if tab==1 then
		-- A tela baixa termina entre grupos inteiros de controles.
		if visible>=174 and visible<201 then visible=170 end
	end
	scroller=W.make("ScrollingFrame",pane,{Position=U(12,78),Size=U(cw+16,visible),BackgroundTransparency=1,BorderSizePixel=0,
		ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=accent,ScrollingEnabled=not drag})
	W.make("UIPadding",scroller,{PaddingLeft=UDim.new(0,4)})
	local content=options(scroller,d,cw,refresh,visible<162)
	scroller.CanvasSize=U(0,content)
	scroller.CanvasPosition=Vector2.new(0,math.clamp(scrollY,0,math.max(0,content-visible)))
	local current=scroller
	current:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if current==scroller then scrollY=current.CanvasPosition.Y end
	end)
	if tab==4 then
		local item=C.Robots[browsing]
		local canPay=d.credits>=item.price
		local label=if not previewOther then "Em uso" elseif owned then "Equipar "..item.name
			elseif not canPay then "Faltam "..(item.price-d.credits).." CR"
			elseif confirmBuy then "Confirmar "..item.price.." CR" else "Comprar "..item.price.." CR"
		local enabled=previewOther and (owned or canPay)
		button(pane,"AcaoRobo",label,16,height-64,cw*.65-4,51,enabled and hot or metal,function()
			if not enabled then return end
			if owned then send("EquipRobot",browsing)
			elseif confirmBuy then
				confirmBuy=false
				send("BuyRobot",browsing)
				refresh()
			else
				confirmBuy=true
				refresh()
			end
		end,enabled and ink or dim)
		button(pane,"Atual",confirmBuy and "Cancelar" or "Atual",20+cw*.65,height-64,cw*.35-4,51,metal,function()
			if not confirmBuy then browsing=draft.robot end
			confirmBuy=false
			refresh()
		end)
		return
	end
	local dirty=false
	for k,value in draft do
		if specKey(value)~=specKey(d[k] or (k=="pose" and 1 or {})) then dirty=true break end
	end
	local apply=button(pane,"Aplicar",dirty and "Aplicar alterações" or "Equipado",16,height-64,cw*.62-4,51,dirty and hot or metal,function()
		if dirty then send("ApplyBuild",draft) end
	end,dirty and ink or ice)
	if dirty then fx.live(apply,hot) end
	button(pane,"Restaurar","Restaurar",20+cw*.62,height-64,cw*.38-4,51,metal,function()
		restore(d)
		refresh()
	end)
	if editor then
		pane.Visible=false
		nameDialog(d,w,h,send,refresh)
	end
end
return Assembly
