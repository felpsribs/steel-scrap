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
	if motion then Badge.motion(b) end
	return b
end
-- Fundo em três camadas. O relevo não interfere na área de toque.
local function tile(b,w,h,base,trim)
	F(b,0,0,w,h,black,12)
	local shell=F(b,0,0,w,h-5,trim,11)
	W.shade(shell,white,H("7195C6"))
	local top=F(b,3,3,w-6,h-11,base,9)
	if base==gold then W.enamel(top) else W.shade(top,white,H("8298C9"),70) end
	W.screenPrint(top,4,4,w-14,h-19,black,.27)
end
local function tab(parent,name,x,y,w,h,label,col,fn)
	local primary=name=="Jogar"
	local b=hit(parent,name,x,y,w,h,fn)
	local base=primary and gold or (name=="PvP" and H("77354F") or H("16548D"))
	tile(b,w,h,base,primary and H("FFF2A5") or col)
	local side=math.floor(math.min(h*1.06,w*(primary and .35 or .36)))
	local show=primary or w>=96
	local start=5
	if show then
		local art=primary and "Fist" or (name=="PvP" and "Duel" or "Cup")
		local icon=W.icon(b,art,2,(h-side)/2-5,side)
		icon.Name="Icone"..name
		icon.Rotation=primary and -10 or 5
		start=side+3
	end
	local size=primary and h*.57 or h*.45
	local text=L(b,label,start,2,w-start-(primary and 20 or 5),h-9,size,primary and black or white,W.title,true)
	text.Name="Legenda"..name
	if primary then W.stripes(b,w-22,h*.32,10,W.rust) end
	return b
end
local function railButton(parent,name,x,y,w,h,fn)
	local b=hit(parent,name,x,y,w,h,fn)
	local inventory=name=="Inventário"
	tile(b,w,h,inventory and H("11729A") or graph,inventory and cyan or edge)
	local side=math.min(h*.90,w*.84)
	local art=W.icon(b,inventory and "Case" or "Gear",(w-side)/2,(h-side)/2-2,side)
	art.Name="Icone"..name
	return b
end
-- Um único alvo de toque para as duas linhas, com a carga logo abaixo da sucata.
local function balance(parent,width,compact,margin,n,cap,credits,counter,open)
	local w=compact and 118 or 136
	local h=compact and 74 or 96
	local top=compact and 5 or 8
	local bar=hit(parent,"Saldo",width-w-margin,top,w,h,open)
	local body=F(bar,0,0,w,h,W.ink,11)
	W.plate(body,cyan)
	W.screenPrint(body,3,4,w-6,h-8,W.blue,.2)
	local pad=compact and 6 or 9
	local icon=compact and 25 or 35
	local start=pad+icon+5
	local span=w-start-pad
	local split=compact and 41 or 53
	local fs=compact and 17 or 20
	R.icon(bar,6,pad,4,icon)
	local amount=L(bar,"",start,3,span,compact and 25 or 33,fs,white,W.code)
	amount.Name="TotalSucata"
	counter("scrap",amount,n)
	local thick=compact and 5 or 6
	local track=w-2*pad
	local y=split-thick-(compact and 5 or 7)
	F(bar,pad,y,track,thick,W.metal,3).Name="Trilho"
	if n>0 then
		F(bar,pad,y,math.max(thick,track*math.min(1,n/cap)),thick,n>=cap and red or cyan,3).Name="Carga"
	end
	F(bar,pad,split,track,1,W.steel)
	R.icon(bar,0,pad,split+math.floor((h-split-icon)/2),icon)
	local value=L(bar,"",start,split,span,h-split,fs,W.hot,W.code)
	value.Name="TotalCreditos"
	counter("credits",value,credits)
	return h+top
end
function HUD.draw(parent,rail,size,jump,n,cap,credits,counter,open,duel)
	local sw,sh=size.X,size.Y
	local compact=sh<480 or sw<840
	local margin=compact and 7 or 12
	local bottom=balance(rail,sw,compact,margin,n,cap,credits,counter,function() open("Tools") end)
	local rh=compact and 44 or 66
	local rw=compact and 54 or 79
	local rx,ry=sw-margin-rw,bottom+8
	-- Em telas muito baixas, preserve a área de toque do pulo à direita.
	local across=jump and ry+rh*2+10>jump.y
	local right=sw-margin
	if across and ry+rh+4>jump.y then right=math.min(right,jump.x-8) end
	local bag=railButton(rail,"Inventário",across and right-2*rw-6 or rx,ry,rw,rh,function() open("Tools") end)
	local gear=railButton(rail,"Ajustes",across and right-rw or rx,across and ry or ry+rh+6,rw,rh,function() open("Settings") end)
	local available=sw-2*margin
	if jump then
		-- Reserva espaço simétrico para o analógico e para o pulo em paisagem.
		available=math.min(available,sw*.64,2*(jump.x-sw/2-10))
	end
	local gap=compact and 8 or 12
	local lift=compact and 1 or 2
	local maxW=compact and 378 or 590
	local raised=jump and available<252
	if raised then available=sw-2*margin end
	local total=math.min(maxW,available)
	local main=math.floor(total*.396)
	local wing=math.floor((total-main-2*gap)/2)
	local center=math.floor((sw-main)/2)
	local h=compact and 49 or 78
	local smallH=compact and 44 or 64
	local base=sh-margin-4
	if raised then base=math.min(base,jump.y-9) end
	local y=base-h-lift
	local career=tab(parent,"Carreira",center-gap-wing,base-smallH,wing,smallH,"CARREIRA",cyan,function() duel("Campaign") end)
	local play=tab(parent,"Jogar",center,y,main,h,"JOGAR",gold,function() duel("Home") end)
	local pvp=tab(parent,"PvP",center+main+gap,base-smallH,wing,smallH,"PvP",red,function() duel("PvP") end)
	play.NextSelectionLeft,play.NextSelectionRight=career,pvp
	career.NextSelectionRight,pvp.NextSelectionLeft=play,play
	gear.NextSelectionDown,pvp.NextSelectionUp=pvp,gear
	if across then
		bag.NextSelectionRight,gear.NextSelectionLeft=gear,bag
		bag.NextSelectionDown=play
	else
		bag.NextSelectionDown,gear.NextSelectionUp=gear,bag
	end
	local hintW=math.min(256,sw-2*(margin+rw+10))
	return math.floor((sw-hintW)/2),y-(compact and 45 or 58),hintW,bottom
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
	W.icon(p,"Gear",14,10,45)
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
	local first=toggle("Movimento","Animações da HUD",72,motion,function() motion=not motion end)
	toggle("Auto","Giro automático na Montagem",137,auto,function() auto=not auto Assembly.setAuto(auto) end)
	W.button(p,"Ver classificação",18,209,378,57,gold,rank,black).Name="Ranking"
	if gamepad() then Gui.SelectedObject=first end
end
return HUD
