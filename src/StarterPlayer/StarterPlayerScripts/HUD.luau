-- Controles do pátio e da oficina. Desenhos vetoriais locais, sem atlas ou IDs publicados.
local W=require(script.Parent:WaitForChild("Widgets"))
local R=require(script.Parent:WaitForChild("Resources"))
local Badge=require(script.Parent:WaitForChild("Insignia"))
local Assembly=require(script.Parent:WaitForChild("Assembly"))
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local F,L,H=W.frame,W.label,Color3.fromHex
local HUD={}
local black,graph,edge,white=H("080E18"),H("1C2837"),H("536373"),H("FFFCF2")
local red,gold,cyan=H("FF454D"),H("FFD524"),H("42E4F6")
local motion,auto=true,true
local settings
local function gamepad() return Input:GetLastInputType().Name:match("^Gamepad") end
-- Recorte inclinado em uma única camada. Os textos permanecem horizontais.
local function plate(p,x,y,w,h,c,tilt)
	local f=F(p,x,y,w,h,c)
	local cut=math.clamp((tilt or h*.18)/w,.015,.32)
	local kp=NumberSequenceKeypoint.new
	W.make("UIGradient",f,{Rotation=math.deg(math.atan(cut*w/h)),
		Transparency=NumberSequence.new({kp(0,1),kp(cut-.004,1),kp(cut,0),
			kp(1-cut,0),kp(1-cut+.004,1),kp(1,1)})})
	return f
end
local function hit(p,id,x,y,w,h,fn)
	local b=W.button(p,"",x,y,w,h,black,fn)
	b.Name,b.BackgroundTransparency=id,1
	b.AnchorPoint=Vector2.new(.5,.5)
	b.Position=UDim2.fromOffset(x+w*.5,y+h*.5)
	if motion then Badge.motion(b) end
	return b
end
local function pictogram(parent,name,x,y,size)
	local base=F(parent,x,y,size,size)
	base.Name="Icone"..name
	local k=size/64
	local function box(cx,cy,w,h,col,r,rot)
		local o=F(base,k*(cx-w/2),k*(cy-h/2),k*w,k*h,col,r and k*r)
		o.Rotation=rot or 0
		return o
	end
	local function circle(cx,cy,d,c) box(cx,cy,d,d,c,d/2) end
	if name=="Inventário" then
		local blue,deep=H("1FAAC7"),H("075473")
		box(32,14,24,24,black,10)
		box(32,14,17,17,cyan,6)
		box(32,16,10,14,graph,4)
		box(32,42,61,31,black,7)
		box(32,42,55,24,deep,5)
		box(32,35,48,54,black,13)
		box(32,34,42,48,deep,11)
		box(32,30,41,38,blue,11)
		box(32,23,39,22,cyan,9)
		box(32,20,31,11,H("86F8FF"),5)
		box(32,23,34,10,cyan,4)
		for _,s in {-1,1} do
			box(32+s*11,22,6,24,deep,2)
			box(32+s*11,29,8,8,black,2)
			box(32+s*11,28,5,5,gold,1)
		end
		box(32,46,36,24,black,6)
		box(32,46,31,19,blue,4)
		box(32,39,27,3,cyan,1)
		box(32,46,14,14,black,2,45)
		box(32,46,10,10,gold,1,45)
		box(32,46,4,4,H("FFF6A4"),1,45)
	elseif name=="Ajustes" then
		for _,ring in {{62,13,black},{55,9,H("728EA5")},{51,8,H("C5D8E2")}} do
			for a=0,135,45 do box(32,32,ring[2],ring[1],ring[3],2,a) end
			circle(32,32,ring[1]*.757,ring[3])
		end
		circle(32,32,33,H("6A8298"))
		circle(32,30,31,H("ECF4F8"))
		circle(32,32,26,black)
		circle(32,32,18,H("BD701E"))
		circle(32,30,16,gold)
		box(32,31,10,4,black,1,-38)
	elseif name=="Carreira" then
		box(14,34,6,55,black,2)
		box(14,33,3,53,white,1)
		box(35,24,44,34,black,2)
		for i=0,3 do for j=0,2 do
			if (i+j)%2==0 then box(20+i*10,14+j*10,10,10,white) end
		end end
		box(15,54,9,12,gold,2)
	elseif name=="PvP" then
		for _,s in {-1,1} do
			box(32,32,10,65,black,2,45*s)
			box(32+5*s,27,8,47,s==1 and cyan or white,1,45*s)
			box(32+7*s,25,3,40,white,1,45*s)
			box(32-12*s,44,26,8,black,1,45*s)
			box(32-12*s,44,23,5,gold,1,45*s)
			box(32-20*s,52,5,11,red,1,45*s)
		end
	elseif name=="Jogar" then
		-- Duas metades do triângulo de reprodução, com a ponta no centro.
		for i=0,1 do
			local p=box(33,18+i*28,48,28,black)
			local kp=NumberSequenceKeypoint.new
			W.make("UIGradient",p,{Rotation=i==0 and -59.74 or 59.74,
				Transparency=NumberSequence.new({kp(0,0),kp(.496,0),kp(.504,1),kp(1,1)})})
		end
	end
end

local function tab(parent,name,x,y,w,h,label,col,fn)
	local primary=name=="Jogar"
	local b=hit(parent,name,x,y,w,h,fn)
	plate(b,0,3,w,h,black)
	plate(b,2,1,w-4,h-3,primary and H("A9560B") or edge)
	plate(b,3,0,w-6,h-6,primary and H("FFF4A4") or H("8294A5"))
	plate(b,3,3,w-6,h-9,primary and gold or graph)
	local small=w<112
	local side=primary and math.floor(h*.41) or math.floor(h*.56)
	local show=primary or not small
	local pad=math.floor(h*.20)
	local start=pad
	if show then
		pictogram(b,name,pad+2,math.floor((h-side-5)/2),side)
		start=pad+side+(primary and 10 or 5)
	end
	if not primary then
		plate(b,math.floor(w*.2),h-9,math.floor(w*.6),3,col,2)
	else
		for i=0,1 do plate(b,w-pad-5-i*6,h*.24,6,h*.39,H("ED9D12"),2) end
	end
	local size=primary and math.floor(h*.43) or math.floor(h*.36)
	local text=L(b,label,start,0,w-start-pad-(primary and 18 or 0),h-4,size,primary and black or white,W.black,true)
	text.Name="Legenda"..name
	return b
end
local function railButton(parent,name,x,y,w,h,fn)
	local button=hit(parent,name,x,y,w,h,fn)
	plate(button,0,3,w,h-3,black)
	plate(button,1,0,w-2,h-4,edge)
	plate(button,2,2,w-4,h-7,graph)
	plate(button,2,2,w*.25,h-7,red)
	local side=math.min(h*.96,w*.80)
	pictogram(button,name,(w-side)/2+2,(h-side)/2-2,side)
	return button
end
-- Um único alvo de toque para as duas linhas, com a carga logo abaixo da sucata.
local function balance(parent,width,compact,margin,n,cap,credits,counter,open)
	local w=compact and 118 or 136
	local h=compact and 74 or 96
	local top=compact and 5 or 8
	local bar=hit(parent,"Saldo",width-w-margin,top,w,h,open)
	F(bar,0,0,w,h,H("10161E"),7).BackgroundTransparency=.035
	W.line(bar,H("344454"))
	local pad=compact and 6 or 9
	local icon=compact and 25 or 32
	local start=pad+icon+5
	local span=w-start-pad
	local split=compact and 41 or 53
	local fs=compact and 15 or 18
	R.icon(bar,6,pad,compact and 4 or 6,icon)
	local amount=L(bar,"",start,3,span,compact and 25 or 33,fs,white,W.code)
	amount.Name="TotalSucata"
	counter("scrap",amount,n)
	local thick=compact and 4 or 5
	local track=w-2*pad
	local y=split-thick-(compact and 5 or 7)
	F(bar,pad,y,track,thick,H("2D3B47"),3).Name="Trilho"
	if n>0 then
		F(bar,pad,y,math.max(thick,track*math.min(1,n/cap)),thick,n>=cap and red or cyan,3).Name="Carga"
	end
	F(bar,pad,split,track,1,H("293845"))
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
	local gap=compact and 5 or 12
	local lift=compact and 10 or 28
	local maxW=compact and 405 or 546
	local raised=jump and available<252
	if raised then available=sw-2*margin end
	local total=math.min(maxW,available)
	local main=math.floor(total*.435)
	local wing=math.floor((total-main-2*gap)/2)
	local center=math.floor((sw-main)/2)
	local h=compact and 54 or 82
	local smallH=compact and 44 or 62
	local base=sh-margin-4
	if raised then base=math.min(base,jump.y-9) end
	local y=base-h-lift
	local career=tab(parent,"Carreira",center-gap-wing,base-smallH,wing,smallH,"CARREIRA",gold,function() duel("Campaign") end)
	local play=tab(parent,"Jogar",center,y,main,h,"JOGAR",gold,function() duel("Home") end)
	local pvp=tab(parent,"PvP",center+main+gap,base-smallH,wing,smallH,"PvP",cyan,function() duel("PvP") end)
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
	return math.floor((sw-hintW)/2),y-(compact and 49 or 58),hintW,bottom
end

function HUD.clear()
	if settings then settings:Destroy() settings=nil Gui.SelectedObject=nil end
end
function HUD.settings(gui,refresh,close,rank)
	HUD.clear()
	local sz=gui.AbsoluteSize
	local mask=F(gui,0,0,0,0,black)
	mask.Name,mask.Size,mask.Active,mask.ZIndex="Preferencias",UDim2.fromScale(1,1),true,4
	mask.BackgroundTransparency=.28
	settings=mask
	local p=F(mask,0,0,414,289,W.ink,7)
	p.Position,p.AnchorPoint=UDim2.fromScale(.5,.5),Vector2.new(.5,.5)
	W.make("UIScale",p,{Scale=math.min(1.3,(sz.X-14)/414,(sz.Y-14)/289)})
	W.line(p,edge)
	L(p,"CONFIGURAÇÕES",19,12,285,44,24,white,W.black)
	W.button(p,"Sair",313,12,82,44,W.metal,close).Name="FecharAjustes"
	local function toggle(key,txt,y,active,fn)
		local b=W.button(p,"",18,y,378,55,graph,function() fn() refresh() end)
		b.Name=key
		L(b,txt,14,0,250,55,18,white,W.bold)
		L(b,active and "SIM" or "NÃO",276,0,90,55,19,active and cyan or W.dim,W.black,true)
		return b
	end
	local first=toggle("Movimento","Animações da HUD",72,motion,function() motion=not motion end)
	toggle("Auto","Giro automático na Montagem",137,auto,function() auto=not auto Assembly.setAuto(auto) end)
	W.button(p,"Ver classificação",18,209,378,57,gold,rank,black).Name="Ranking"
	if gamepad() then Gui.SelectedObject=first end
end
return HUD
