-- Controles do pátio e da oficina. Desenhos vetoriais locais, sem atlas ou IDs publicados.
local W=require(script.Parent:WaitForChild("Widgets"))
local R=require(script.Parent:WaitForChild("Resources"))
local Badge=require(script.Parent:WaitForChild("Insignia"))
local Assembly=require(script.Parent:WaitForChild("Assembly"))
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local F,L,H=W.frame,W.label,Color3.fromHex
local HUD={}
local black,graph,edge,white=H("10161E"),H("202D39"),H("52606B"),H("F8F5EC")
local red,gold,cyan=H("FF8978"),H("FFB638"),H("53EAF0")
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
	end
end

local function modeButton(parent,name,x,y,w,h,detail,fn)
	local career=name=="Carreira"
	local b=hit(parent,name,x,y,w,h,fn)
	local fill=career and gold or graph
	local border=career and H("FFD689") or edge
	local color=career and black or white
	-- A mesma inclinação liga as duas chapas. Os alvos de toque não se cruzam.
	plate(b,0,2,w,h-2,black,8)
	plate(b,0,0,w,h-2,border,8)
	plate(b,1,1,w-2,h-4,fill,8)
	local icon=h>=56 and 32 or 24
	local showIcon=w>=127 or (not career and w>=102)
	local left=showIcon and icon+19 or 10
	if showIcon then pictogram(b,name,12,math.floor((h-icon)/2)-1,icon) end
	local span=w-left-11
	local twoLines=h>=50 and span>=(career and 80 or 60)
	local title=L(b,career and "CARREIRA" or "PvP",left,twoLines and 4 or 0,span,
		twoLines and h-25 or h-2,h>=56 and 21 or 17,color,W.black,not twoLines)
	title.Name="Legenda"..name
	if twoLines then
		L(b,detail,left,h-23,span,17,13,career and H("53330C") or cyan,W.bold).Name="Detalhe"..name
	end
	return b
end

-- Saldo e inventário abrem o mesmo painel. A câmera fica livre entre o
-- contador e os destinos, inclusive quando os botões do celular sobem.
local function resources(rail,sw,compact,margin,n,cap,counter,credits,open)
	local w=compact and 136 or 164
	local h=compact and 68 or 82
	local top=compact and 6 or 8
	local x=sw-w-margin
	local full=n>=cap
	local function inventory() open("Tools") end
	local bar=hit(rail,"Saldo",x,top,w,h,inventory)
	local bg=F(bar,0,0,w,h,black,7)
	bg.BackgroundTransparency=.06
	W.line(bg,full and red or edge)
	local pad=compact and 8 or 10
	local icon=compact and 22 or 26
	local start=pad+icon+7
	local span=w-start-pad
	local y=compact and 30 or 36
	local fs=compact and 16 or 19
	R.icon(bar,6,pad,4,icon)
	local amount=L(bar,"",start,2,span,y-3,fs,full and red or white,W.code)
	amount.Name="TotalSucata"
	counter("scrap",amount,n)
	local track=w-2*pad
	F(bar,pad,y,track,5,H("364552"),2).Name="Trilho"
	local function length(count)
		return count>0 and math.max(3,track*math.min(1,count/cap)) or 0
	end
	local load=F(bar,pad,y,length(n),5,full and red or cyan,2)
	load.Name="Carga"
	for i=1,3 do F(bar,pad+math.floor(track*i/4),y,2,5,black) end
	local split=y+8
	R.icon(bar,0,pad,split+math.floor((h-split-icon)/2),icon)
	local value=L(bar,"",start,split,span,h-split,fs,gold,W.code)
	value.Name="TotalCreditos"
	counter("credits",value,credits)
	local by=top+h+6
	local side=compact and 44 or 48
	local bw=w-side-6
	local bag=hit(rail,"Inventário",x,by,bw,side,inventory)
	local face=F(bag,0,0,bw,side,full and H("532A25") or graph,6)
	W.line(face,full and red or edge)
	local size=compact and 23 or 29
	pictogram(bag,"Inventário",5,(side-size)/2,size)
	local text=full and "Vender" or "Mochila"
	L(bag,text,7+size,0,bw-size-12,side,compact and 13 or 15,white,W.bold,true).Name="AcaoMochila"
	local gear=hit(rail,"Ajustes",sw-margin-side,by,side,side,function() open("Settings") end)
	W.line(F(gear,0,0,side,side,graph,6),edge)
	pictogram(gear,"Ajustes",9,9,side-18)
	bar.NextSelectionDown=bag
	bag.NextSelectionUp,gear.NextSelectionUp=bar,bar
	bag.NextSelectionRight,gear.NextSelectionLeft=gear,bag
	return by+side,bag,gear,function(count,money)
		load.Size=UDim2.fromOffset(length(count),5)
		counter("scrap",amount,count)
		counter("credits",value,money)
	end
end

function HUD.draw(parent,rail,size,jump,n,cap,credits,counter,open,duel,chapter,elo)
	local sw,sh=size.X,size.Y
	local compact=sh<480 or sw<840
	local margin=compact and 8 or 12
	local bottom,bag,gear,update=resources(rail,sw,compact,margin,n,cap,counter,credits,open)
	local gap=compact and 6 or 10
	local total=math.min(sw-2*margin,compact and 306 or 384)
	local base=sh-margin
	if jump then
		local room=math.floor(math.min(sw*.6,2*(jump.x-sw/2-12)))
		if room<220 then base=math.min(base,jump.y-10)
		else total=math.min(total,room) end
	end
	local h=compact and (total>=286 and sh>=300 and 52 or 46) or 62
	local y=base-h
	local x=math.floor((sw-total)/2)
	local primary=math.floor((total-gap)*.56)
	local career=modeButton(parent,"Carreira",x,y,primary,h,chapter,function() duel("Campaign") end)
	local versus=modeButton(parent,"PvP",x+primary+gap,y,total-gap-primary,h,elo.." pts",function() duel("PvP") end)
	career.NextSelectionRight,versus.NextSelectionLeft=versus,career
	career.NextSelectionUp,versus.NextSelectionUp=bag,gear
	bag.NextSelectionDown,gear.NextSelectionDown=career,versus
	local hintW=math.min(238,total)
	return math.floor((sw-hintW)/2),y-40,hintW,bottom,update
end
function HUD.motionEnabled() return motion end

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
