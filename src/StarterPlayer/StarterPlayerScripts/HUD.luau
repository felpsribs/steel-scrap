-- HUD da liga, dentro das áreas livres dos controles do Roblox.
local W=require(script.Parent:WaitForChild("Widgets"))
local R=require(script.Parent:WaitForChild("Resources"))
local Badge=require(script.Parent:WaitForChild("Insignia"))
local Assembly=require(script.Parent:WaitForChild("Assembly"))
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local F,L,H=W.frame,W.label,Color3.fromHex
local HUD={}
local black,graph,edge,white=W.deep,W.steel,W.edge,W.paper
local red,gold,cyan=W.red,W.hot,W.ice
local motion,auto=true,true
local settings
local function gamepad() return Input:GetLastInputType().Name:match("^Gamepad") end
local function hit(p,id,x,y,w,h,fn)
	local b=W.hit(p,fn,x,y,w,h)
	b.Name=id
	b.AnchorPoint=Vector2.new(.5,.5)
	b.Position=UDim2.fromOffset(x+w*.5,y+h*.5)
	if motion and W.fx.motion() then Badge.motion(b) end
	return b
end
-- O ressalto e a lente seguem o botão, mas preservam o retângulo de toque.
local function tile(b,w,h,base,trim)
	W.fx.key(b,base,trim,h)
	local v=W.frame(b,0,0,0,0)
	v.Size=UDim2.fromScale(1,1)
	v.ZIndex=0
	W.screenPrint(v,8,6,w-16,h-17,black,.26)
	if base==gold then W.fx.live(b,H("FFF6B5")) end
	b.MouseButton1Down:Connect(function() W.fx.weld(b,UDim2.fromScale(.5,.6),trim,.64) end)
	b.SelectionGained:Connect(function() W.fx.glint(b,trim) end)
end
local function playButton(parent,x,y,w,h,fn)
	local b=hit(parent,"Jogar",x,y,w,h,fn)
	tile(b,w,h,gold,H("FFF2A5"))
	local side=math.floor(math.min(h*1.1,w*.38))
	W.fx.hub(b,side*.5,h*.46,side*1.21)
	local icon=W.icon(b,"Piston",side*.06,(h-side)/2-4,side*.89)
	icon.Name,icon.Rotation="IconeJogar",-10
	L(b,"JOGAR",side+8,2,w-side-28,h-9,math.floor(h*.61),black,W.title,true).Name="LegendaJogar"
	W.stripes(b,w-22,h*.32,10,W.rust)
	if not Input.TouchEnabled and w>=200 then
		local cap=F(b,w-40,-6,31,24,black,4)
		W.line(cap,gold)
		L(cap,gamepad() and "Y" or "3",1,0,29,24,18,gold,W.code,true)
	end
	return b
end

local buttons={
	["Robôs"]={"Helmet","Robots",H("155586"),cyan},
	["Inventário"]={"Crate","Tools",H("11729A"),cyan},
	Loja={"Shovel","Store",H("734126"),gold},
	["Missões"]={"Belt","Missions",H("8D3042"),H("FF8991")},
	Ranking={"Cup","Ranking",H("3C4168"),gold},
	Mais={"Gear","More",graph,edge},
	Ajustes={"Gear","Settings",graph,edge},
}
local function shortcut(parent,id,x,y,w,h,mobile,open)
	local theme=buttons[id]
	local b=hit(parent,id,x,y,w,h,function() open(theme[2]) end)
	tile(b,w,h,theme[3],theme[4])
	local gear=theme[1]=="Gear"
	local bottom=id=="Ajustes" and 0 or (mobile and 20 or 26)
	local side=math.floor(math.min(w*.88,h-bottom-7))
	local art=W.icon(b,theme[1],math.floor((w-side)/2),math.floor((h-bottom-side)/2)-3,side)
	art.Name="Icone"..id
	if gear then W.fx.spin(art,9) end
	if bottom>0 then
		local label=mobile and id=="Inventário" and "Itens" or id
		local tag=L(b,label,3,h-bottom-4,w-6,bottom,mobile and 14 or 17,white,W.black,true)
		tag.Name,tag.TextStrokeTransparency="Legenda"..id,.36
	end
	if not mobile and (id=="Inventário" or id=="Ranking") then
		local cap=F(b,id=="Ranking" and -4 or w-18,0,22,20,black,4)
		W.line(cap,theme[4])
		local bag=id=="Inventário"
		L(cap,gamepad() and (bag and "↓" or "↑") or (bag and "B" or "R"),0,0,22,20,15,white,W.code,true)
	end
	return b
end

-- Área livre da barra do Roblox. Se não couber, desça para a área segura do jogo.
local function balance(parent,rail,width,small,n,cap,credits,counter,open)
	local w=math.min(width-16,small and math.clamp(width-280,188,232) or 310)
	local h=small and 46 or 62
	local top=small and 9 or 14
	local left,right=math.min(164,width*.22),width-6
	local free=Gui.TopbarInset
	if free and free.Width>0 then
		left=math.max(0,free.Min.X-rail.AbsolutePosition.X)+6
		right=math.min(width,free.Max.X-rail.AbsolutePosition.X)-6
	end
	local below=right-left<w or width<452
	if below then left,right=0,width end
	local x=math.clamp(math.floor((width-w)/2),left,math.max(left,right-w))
	local bar=hit(below and parent or rail,"Saldo",x,top,w,h,function() open("Tools") end)
	local body=F(bar,0,0,w,h,W.ink,9)
	W.plate(body,cyan)
	W.screenPrint(body,3,4,w-6,h-8,W.blue,.26)
	local pad=small and 8 or 13
	local icon=small and 25 or 35
	local split=math.floor(w*.5)
	local fs=small and 17 or 22
	local thick=small and 5 or 7
	local y=h-thick-(small and 5 or 7)
	local offset=pad+icon+3
	R.icon(bar,0,pad,math.floor((y-icon)/2),icon)
	local value=L(bar,"",offset,2,split-offset-4,y-4,fs,gold,W.code,true)
	value.Name="TotalCreditos"
	counter("credits",value,credits)
	F(bar,split,7,2,y-13,graph).Rotation=12
	R.icon(bar,6,split+pad,math.floor((y-icon)/2),icon)
	local amount=L(bar,"",split+offset,2,w-split-offset-pad,y-4,fs,white,W.code,true)
	amount.Name="TotalSucata"
	counter("scrap",amount,n)
	local track=w-2*pad
	F(bar,pad,y,track,thick,W.metal,3).Name="Trilho"
	if n>0 then
		F(bar,pad,y,math.max(thick,track*math.min(1,n/cap)),thick,n>=cap and red or cyan,3).Name="Carga"
	end
	for i=1,11 do F(bar,pad+math.floor(track*i/12),y,2,thick,W.ink).Rotation=17 end
	return bar,below and h+top or math.max(0,h+top-(parent.AbsolutePosition.Y-rail.AbsolutePosition.Y)),x
end

-- Nível, XP e objetivo atual. Só aparece quando cabe entre as duas colunas de atalhos.
local function journey(parent,x,y,w,h,info,open)
	local b=hit(parent,"Jornada",x,y,w,h,function() open("Missions") end)
	local body=F(b,0,0,w,h,W.ink,7)
	W.line(body,info.ready and gold or cyan)
	local badge=math.floor(h*1.5)
	L(b,"NV "..info.level,4,1,badge,h-7,h>32 and 19 or 16,gold,W.black,true).Name="NivelHUD"
	local text=L(b,info.text,badge+10,1,w-badge-18,h-7,h>32 and 17 or 15,info.ready and gold or white,W.bold)
	text.Name="ObjetivoHUD"
	F(b,6,h-6,w-12,3,W.metal,2)
	if info.ratio>0 then F(b,6,h-6,math.max(3,(w-12)*info.ratio),3,cyan,2) end
	if info.ready then W.fx.live(b,gold) end
end
function HUD.draw(parent,rail,size,jump,n,cap,credits,counter,open,duel,info)
	local sw,sh=size.X,size.Y
	local mobile=jump and true or sw<720 or sh<420
	local margin=mobile and 8 or 17
	local bar,bottom,barX=balance(parent,rail,sw,mobile,n,cap,credits,counter,open)
	local h=mobile and math.clamp(math.floor(sh*.20),52,72) or math.clamp(math.floor(sh*.122),76,99)
	if jump then h=math.max(44,math.min(h,math.floor((math.min(sh-108,jump.y)-16)/2))) end
	local w=mobile and h+6 or math.max(96,h+11)
	local gap=mobile and 6 or 11
	local step=h+gap
	local right=sw-margin-w
	local top=math.floor((sh-3*step+gap)*.5)
	if mobile then
		top=math.clamp(math.floor(sh*.055),7,34)
		if jump then top=math.max(3,math.min(top,jump.y-2*step,sh-2*step-(sh<500 and 108 or 198))) end
		if barX<2*w+2*gap+margin then top=math.max(top,bottom+gap) end
	end
	if info then
		local free=sw-2*(margin+(mobile and 2*w+gap or w)+gap)
		if free>=170 and sh>=250 then
			local cw,ch=math.min(free,mobile and 300 or 360),mobile and 30 or 38
			journey(parent,math.floor((sw-cw)/2),bottom+5,cw,ch,info,open)
			bottom+=ch+7
		end
	end
	local function add(id,x,y) return shortcut(parent,id,x,y,w,h,mobile,open) end
	local robot=add("Robôs",margin,top)
	local bag=add("Inventário",mobile and margin+w+gap or margin,mobile and top or top+step)
	local store=add("Loja",margin,top+(mobile and step or 2*step))
	local quests=add("Missões",right,top)
	local across=jump and top+step+h+4>jump.y
	local side=add(mobile and "Mais" or "Ranking",across and right-w-gap or right,across and top or top+step)
	local settings
	local more
	if not mobile then more=add("Mais",right,top+2*step) end
	if not mobile then settings=shortcut(parent,"Ajustes",sw-margin-62,sh-margin-57,62,57,false,open) end

	local main=mobile and math.clamp(math.floor(sw*.255),152,217) or math.clamp(math.floor(sw*.19),232,286)
	local tall=mobile and math.clamp(math.floor(sh*.175),48,63) or math.clamp(math.floor(sh*.116),68,87)
	local base=sh-margin-3
	if jump then
		local room=2*math.min(sw*.5-113,jump.x-sw*.5-10)
		if room<144 then base=math.min(base,jump.y-9,sh-113) else main=math.min(main,room) end
	end
	local y=base-tall
	local play=playButton(parent,math.floor((sw-main)/2),y,main,tall,function() duel("Home") end)
	play.NextSelectionLeft,play.NextSelectionRight,play.NextSelectionUp=store,settings or side,bar
	bar.NextSelectionLeft,bar.NextSelectionRight,bar.NextSelectionDown=robot,quests,play
	robot.NextSelectionUp,quests.NextSelectionUp=bar,bar
	quests.NextSelectionDown,side.NextSelectionUp,side.NextSelectionDown=side,quests,settings or play
	store.NextSelectionDown,store.NextSelectionRight=play,play
	robot.NextSelectionDown,store.NextSelectionUp=mobile and store or bag,mobile and robot or bag
	bag.NextSelectionDown,bag.NextSelectionRight=store,quests
	if across then
		quests.NextSelectionLeft,side.NextSelectionRight=side,quests
		side.NextSelectionUp,quests.NextSelectionDown=bar,play
	end
	if mobile then
		robot.NextSelectionRight,bag.NextSelectionLeft,bag.NextSelectionUp=bag,robot,bar
	else
		bag.NextSelectionUp=robot
		settings.NextSelectionUp,settings.NextSelectionLeft=more,play
		side.NextSelectionDown,more.NextSelectionUp,more.NextSelectionDown,more.NextSelectionLeft=more,side,settings,play
	end
	local hintW=math.min(256,sw-2*(margin+10))
	return math.floor((sw-hintW)/2),y-(mobile and 46 or 55),hintW,bottom
end

function HUD.clear()
	if settings then settings:Destroy() settings=nil Gui.SelectedObject=nil end
end
function HUD.settings(gui,refresh,close,rank)
	HUD.clear()
	local sz=gui.AbsoluteSize
	local mask=F(gui,0,0,0,0)
	mask.Name,mask.Size,mask.Active,mask.ZIndex="Preferencias",UDim2.fromScale(1,1),true,4
	mask:SetAttribute("KitRole","panel")
	settings=mask
	local p=F(mask,0,0,414,289,W.ink,7)
	p.Position,p.AnchorPoint=UDim2.fromScale(.5,.5),Vector2.new(.5,.5)
	W.make("UIScale",p,{Scale=math.min(1.3,(sz.X-14)/414,(sz.Y-14)/289)})
	W.plate(p,cyan)
	W.fx.spin(W.icon(p,"Gear",14,10,45),14)
	L(p,"CONFIGURAÇÕES",70,12,229,44,26,white,W.black)
	W.button(p,"Sair",313,10,82,52,W.red,close).Name="FecharAjustes"
	local function toggle(key,txt,y,active,fn)
		local b=W.button(p,"",18,y,378,55,graph,function() fn() refresh() end)
		b.Name=key
		L(b,txt,14,0,224,55,18,white,W.bold)
		local track=F(b,295,14,64,27,active and cyan or black,14)
		F(track,active and 40 or 3,3,21,21,active and black or W.dim,11)
		L(b,active and "SIM" or "NÃO",241,0,51,55,15,active and cyan or W.dim,W.code,true)
		return b
	end
	local first=toggle("Movimento","Animações da HUD",72,motion,function() motion=not motion W.fx.set(motion) end)
	toggle("Auto","Giro automático na Montagem",137,auto,function() auto=not auto Assembly.setAuto(auto) end)
	W.button(p,"Ver classificação",18,209,378,57,gold,rank,black).Name="Ranking"
	if gamepad() then Gui.SelectedObject=first end
end
return HUD
