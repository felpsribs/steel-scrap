-- Páginas de consulta do perfil. A fabricação e a montagem continuam nas bancadas.
local C=require(game.ReplicatedStorage:WaitForChild("Steel"):WaitForChild("Config"))
local W=require(script.Parent:WaitForChild("Widgets"))
local Duels=require(script.Parent:WaitForChild("Duels"))
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local F,L,B,I=W.frame,W.label,W.button,W.icon
local fx,ink,metal,ice,hot,paper,dim=W.fx,W.ink,W.steel,W.ice,W.hot,W.paper,W.dim
local Central={}
local scope,list,shown
local groups={
	Robots={"ROBÔS","Helmet",ice,{"Resumo","Equipamento","Melhorias"}},
	Missions={"MISSÕES","Belt",hot,{"Desafios","Conquistas","Recompensas"}},
	More={"MAIS","Gear",ice,{}},
}

function Central.clear()
	if scope then scope:Destroy() Gui.SelectedObject=nil end
	scope,list,shown=nil,nil,nil
end

local function scrolling(p,x,y,w,h,total)
	list=W.make("ScrollingFrame",p,{Name="Detalhes",BackgroundTransparency=1,BorderSizePixel=0,
		Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),CanvasSize=UDim2.fromOffset(0,total),
		ScrollBarImageColor3=ice,ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y,
		ElasticBehavior=Enum.ElasticBehavior.Never})
end
local function robot(p,d,w,h,tab,tap,guide)
	local fighter=C.fighter(d)
	local left=math.floor(w*.35)
	local x=left+16
	local span=w-x
	local artH=h-37
	Duels.picture(p,fighter.spec,0,0,left,artH,fighter.spec.color)
	L(p,fighter.name,0,artH+3,left,31,23,paper,W.black,true).Name="Piloto"
	local bottom=h-tap-8
	if tab==1 then
		local step=math.floor(bottom/5)
		for i,row in {{"Vida","hp"},{"Defesa","defense"},{"Dano","damage"},{"Velocidade","speed"},{"Energia","energy"}} do
			local value=fighter.stats[row[2]]
			local y=(i-1)*step
			local strip=F(p,x,y,span,step-3,metal,4)
			F(strip,0,3,4,step-9,i==3 and hot or ice)
			L(strip,row[1],14,0,span*.6,step-3,19,dim,W.bold)
			L(strip,tostring(value),span*.66,0,span*.33,step-3,22,paper,W.code,true).Name="Atributo"..i
		end
	else
		local step=math.clamp(math.floor(bottom/#C.Slots),48,58)
		scrolling(p,x,0,span,bottom,#C.Slots*step)
		for i,slot in C.Slots do
			local key=slot.key
			local tier=d.parts[key]
			local item=C.Models[C.model(d,key)]
			local row=F(list,0,(i-1)*step,span-8,step-5,metal,5)
			I(row,i,5,1,step-8)
			local col=C.Rarities[tier].color
			local text=item and item.name or slot.model
			local note=C.Rarities[tier].name
			if tab==3 then
				text=slot.bonus
				local target=tier+1
				if not C.Plans[target] then
					note,text,col="Máximo","",hot
				elseif d.bag[key][target]>0 then
					note,col="Na mochila",W.green
				else
					local cost=C.Plans[target]
					note=cost.price.." CR  +  "..cost.cost.." sucata"
					col=d.credits>=cost.price and C.count(d)>=cost.cost and W.green or hot
				end
			end
			local half=math.floor((step-5)*.5)
			local split=math.floor(span*.60)
			L(row,slot.name,step,0,split-step-4,half,18,paper,W.bold)
			L(row,text,step,half,split-step-4,half,16,dim,W.code)
			L(row,note,split,1,span-split-10,step-7,17,col,W.bold,true).Name="Encaixe"..i
		end
	end
	local forge=tab==3
	local b=B(p,forge and "Localizar fabricação" or "Localizar montagem",x,h-tap,span,tap,hot,function() guide(forge and 1 or 2) end)
	b.Name="Localizar"
	return b
end

local function missions(p,d,w,h,tab,open)
	local step=math.clamp(math.floor(h/#C.Foes),58,88)
	scrolling(p,0,0,w,h,#C.Foes*step)
	local focus
	for i,foe in C.Foes do
		local done,locked=d.firsts[i],i>C.unlocked(d)
		local y=(i-1)*step
		local row=F(list,1,y+1,w-10,step-7,metal,7)
		local accent=done and W.green or locked and dim or hot
		F(row,0,6,4,step-19,accent,2)
		local side=step-12
		I(row,tab==3 and 20 or tab==2 and "Cup" or "Duel",8,2,side)
		local x=step+10
		local endW=math.floor(w*.27)
		local desc=w-endW-x-22
		local half=math.floor((step-7)/2)
		local bonus,reward=C.Rewards.first[i],C.Rewards.npc[i]
		local status=locked and "Bloqueado" or done and "Vencido" or "Disponível"
		local title=string.format("%02d   %s",i,foe.name)
		local text=foe.hp.." de vida   /   "..foe.damage.." de dano"
		if tab==2 then
			text="Primeira vitória   •   +"..bonus[1].." CR  e  "..bonus[2].." de sucata épica"
			status=done and "Recebido" or locked and "Bloqueado" or "Pendente"
		elseif tab==3 then
			text="Por vitória   •   "..reward[1].." CR  e  "..reward[3].." de sucata rara"
			status="+"..reward[2].." troféus"
		end
		L(row,title,x,1,desc,half,22,paper,W.black)
		L(row,text,x,half,desc,half,17,dim,W.bold)
		if tab==1 and not locked then
			local action=B(row,done and "Revanche" or "Ver desafio",w-endW-16,2,endW,step-11,done and W.metal or hot,
				function() open("Duels","Campaign",nil,i) end)
			action.Name="Desafio"..i
			if i==C.unlocked(d) then focus=action end
		else
			L(row,status,w-endW-16,2,endW,step-11,18,accent,W.code,true).Name="Estado"..i
		end
	end
	return focus
end

function Central.draw(gui,d,mode,tab,choose,open,guide,close)
	local size=gui.AbsoluteSize
	if size.X<120 or size.Y<120 then return end
	local title,icon,color,tabs=table.unpack(groups[mode])
	local more=mode=="More"
	local width=more and 420 or 740
	local scale=math.min((size.X-20)/width,math.clamp((size.Y-20)/420,.8,1.18))
	local tap=math.max(48,math.ceil(44/scale))
	local header=tap+20
	local height=math.min(math.floor((size.Y-16)/scale),more and 196 or 420)
	local keep=shown==tab and list and list.CanvasPosition.Y or 0
	local entering=not scope
	local switched=shown~=tab
	if scope then scope:Destroy() end
	shown,list=tab,nil
	scope=W.hit(gui,close)
	scope.Name,scope.ZIndex,scope.Selectable=mode,3,false
	scope:SetAttribute("KitRole","panel")
	local panel=F(scope,0,0,width,height,ink,8)
	panel.AnchorPoint,panel.Position,panel.Active=Vector2.new(.5,.5),UDim2.fromScale(.5,.5),true
	W.make("UIScale",panel,{Scale=scale})
	W.plate(panel,color)
	W.screenPrint(panel,6,4,width-12,header-7,W.blue,.35)
	local art=I(panel,icon,9,7,header-15)
	if more then fx.spin(art,12) end
	L(panel,title,header,7,more and 190 or 108,tap+4,25,paper,W.title)
	local focus
	local step=146
	for i,name in tabs do
		local b=B(panel,name,198+(i-1)*step,9,step-6,tap,tab==i and color or metal,function() choose(i) end)
		b.Name=mode.."Tab"..i
		if tab==i then focus=b fx.live(b,paper) end
	end
	B(panel,"Sair",width-98,9,86,tap,W.red,close).Name="FecharCentral"
	F(panel,16,header-1,width-32,1,W.edge)
	local w,h=width-36,height-header-24
	local p=F(panel,18,header+8,w,h)
	if more then
		for i,entry in {{"Ranking","Cup","Ranking"},{"Settings","Gear","Ajustes"}} do
			local b=B(p,"",(i-1)*198,0,186,h,metal,function() open(entry[1]) end)
			b.Name=entry[3]
			I(b,entry[2],93-(h-34)/2,0,h-34)
			L(b,entry[3],4,h-37,178,29,20,paper,W.black,true)
			if i==1 then focus=b end
		end
	elseif mode=="Robots" then
		focus=robot(p,d,w,h,tab,tap,guide)
	else
		focus=missions(p,d,w,h,tab,open) or focus
	end
	if list then list.CanvasPosition=Vector2.new(0,keep) end
	if entering then fx.dock(panel,color) end
	if switched then fx.slide(p,entering and 0 or 35,entering and 24 or 0,.03) end
	if Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=focus end
end
return Central
