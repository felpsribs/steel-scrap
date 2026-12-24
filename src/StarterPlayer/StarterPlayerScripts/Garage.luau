-- Inventário e seleção da interface da estação. Cada bancada tem sua própria árvore de UI.
local Market=game:GetService("MarketplaceService")
local Players=game:GetService("Players")
local Assembly=require(script.Parent:WaitForChild("Assembly"))
local Forge=require(script.Parent:WaitForChild("Forge"))
local steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(steel:WaitForChild("Config"))
local W=require(script.Parent:WaitForChild("Widgets"))
local F,B,I=W.frame,W.button,W.icon
local fx=W.fx
local ink,steelBg,metal,edge=W.ink,W.steel,W.metal,W.edge
local hot,ice,paper,dim=W.hot,W.ice,W.paper,W.dim
local black,bold,code=W.black,W.bold,W.code
local U=UDim2.fromOffset
local Garage={}
local station
local fresh=false
local scroller,scope
local offer,showroom,inventoryScroll
local tab=1
function Garage.clear()
	if station then station.clear() station=nil end
	if scope then
		game:GetService("GuiService").SelectedObject=nil
		scope:Destroy()
	end
	scope,scroller=nil,nil
	offer,showroom,inventoryScroll=nil,nil,nil
end
function Garage.open(mode,page,d)
	Garage.clear()
	tab=1
	if page=="Store" and mode=="Tools" then offer=math.min(C.tier(d)+1,#C.Tools) end
	if mode=="Shop" then
		station=page==1 and Forge or Assembly
		station.open(d)
	end
	fresh=true
end
function Garage.state() return station and station.state() end

local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local R=require(script.Parent:WaitForChild("Resources"))
local L=W.label
local focus="Sair"
local function pad() return Input:GetLastInputType().Name:match("^Gamepad") end
local function action(parent,id,txt,x,y,w,h,color,fn,enabled)
	local b=B(parent,txt,x,y,w,h,color,function()
		if enabled~=false then focus=id fn() end
	end,enabled==false and dim or nil)
	b.Name,b.Selectable,b.Active=id,enabled~=false,enabled~=false
	if pad() and focus==id and b.Selectable then Gui.SelectedObject=b end
	return b
end
local function materials(list,d,w,send,x,y)
	local parent=F(list,x,y,w,36)
	L(parent,"ESTOQUE",0,0,w-160,32,23,paper,black)
	local used,cap=C.load(d),C.capacity(d)
	local barW=math.min(135,w-254)
	R.icon(parent,6,w-barW-113,3,26)
	L(parent,used.." / "..cap,w-barW-82,0,78,32,16,paper,code).Name="Capacidade"
	F(parent,w-barW,13,barW,6,metal,3)
	F(parent,w-barW,13,barW*math.min(used/cap,1),6,used>=cap and hot or ice,3)
	for i,r in ipairs(C.Rarities) do
		local n=d.scrap[i]
		local row=F(list,x,y+40+(i-1)*74,w,65,steelBg,10)
		row.Name="Material"..i
		W.shade(row,r.color:Lerp(paper,.54),paper,0)
		F(row,0,13,4,38,r.color,2)
		W.screenPrint(row,57,2,w*.42,61,r.color,.18)
		W.line(row,r.color:Lerp(steelBg,.54))
		local well=F(row,6,5,55,55,ink,9)
		W.screenPrint(well,2,2,51,51,r.color,.45,true)
		if n>0 and i>=3 then fx.live(well,r.color) end
		R.icon(row,i,7,6,53)
		local value=C.sale(d,i,n)
		local width=math.clamp(w*.36,108,165)
		local qty=w-width-70
		L(row,r.item,68,6,qty-72,27,19,r.color,bold)
		L(row,r.value.." CR/un.",68,33,qty-72,24,16,dim,code)
		L(row,"×"..n,qty,9,57,47,19,paper,code,true).Name="Quantidade"..i
		action(row,"Vender"..i,n>0 and "Vender +"..value.." CR" or "Sem estoque",
			w-width-9,5,width,55,n>0 and ice or ink,function() send("Sell",i) end,n>0)
	end
end
local function toolCard(parent,tool,tier,y,w,title)
	local card=F(parent,0,y,w,99,steelBg,10)
	local color=y==0 and ice or hot
	W.plate(card,color)
	W.shade(card,paper,Color3.fromHex("8DA7D3"),15)
	W.screenPrint(card,5,4,w-10,91,W.blue,.38)
	fx.scope(F(card,3,3,93,93),89,color)
	W.tool(card,tier,5,3,88,tool.color)
	L(card,title,102,7,w-115,20,16,color,code)
	L(card,tool.name,102,29,w-115,30,23,paper,black)
	local arc=math.round(360*tool.window/tool.time)
	local stats="+"..(4+(tool.qty or 0)).."–"..(7+(tool.qty or 0)).." SC  •  "..tool.rounds..(tool.rounds==1 and " volta" or " voltas").."  •  "..arc.."°"
	L(card,stats,102,62,w-115,25,16,dim,bold)
end
local function equipment(parent,d,w,send)
	local tier=C.tier(d)
	local tool,nextTool=C.Tools[tier],C.Tools[tier+1]
	toolCard(parent,tool,tier,0,w,"PÁ EQUIPADA")
	L(parent,"CHANCE POR COLETA",0,106,w,24,16,paper,black)
	for i,r in ipairs(C.Rarities) do
		local y=130+(i-1)*22
		local probability=tool.odds[i]/C.Mining.weights
		L(parent,r.name,0,y,94,22,16,r.color,bold)
		F(parent,96,y+9,w-183,5,metal,2)
		local fill=F(parent,96,y+9,math.max(2,(w-183)*probability),5,r.color,2)
		W.shade(fill,r.color:Lerp(paper,.48),paper,0)
		L(parent,string.format("%.2f",100*probability):gsub("%.",",").."%",w-84,y,84,22,16,paper,code,true)
	end
	if not nextTool then
		L(parent,"Nível máximo",0,265,w,52,24,ice,black,true)
		return
	end
	toolCard(parent,nextTool,tier+1,253,w,"PRÓXIMA MELHORIA")
	local price=nextTool.price
	local missing=C.gear(d,nextTool)
	local enough=missing==""
	action(parent,"Melhorar","Comprar por "..price.." CR",0,360,w,55,enough and hot or metal,
		function() send("Upgrade",tier+1) end,true)
	if d.canBuyPass and C.Pass>0 and tier==1 then
		action(parent,"Passe","Passe opcional  •  Pá de Aço",0,422,w,55,metal,function()
			pcall(function() Market:PromptGamePassPurchase(Players.LocalPlayer,C.Pass) end)
		end)
	elseif not enough then
		L(parent,"Falta "..missing,0,417,w,24,16,dim,code,true)
	end
end
-- A vitrine serve para comparar também as pás ainda bloqueadas. Só o nível
-- imediatamente seguinte oferece a mesma compra do inventário.
local function store(list,d,width,send,refresh,scale,short)
	local tier=C.tier(d)
	local now,tool=C.Tools[tier],C.Tools[offer]
	local compact=width<550
	local w=width-4
	-- Cinco ferramentas por página. A seta alterna entre pás e extratores.
	local base=math.floor((offer-1)/5)*5
	local step=(w+8-60)/5
	local height=scale<1 and math.max(55,math.ceil(44/scale)) or 68
	action(list,"PaginaLoja",base==0 and "›" or "‹",7+5*step,4,52,height,metal,function()
		offer=base==0 and math.min(6,#C.Tools) or 5
		refresh()
	end,true)
	for i=base+1,math.min(base+5,#C.Tools) do
		local item=C.Tools[i]
		local selected=offer==i
		local col=selected and ice or (i<=tier and metal or steelBg)
		local tile=action(list,"Pa"..i,"",7+(i-base-1)*step,4,step-8,height,col,function()
			offer=i
			refresh()
		end,true)
		local tag=i==tier and "Em uso" or i<tier and "Já obtida" or item.price.." CR"
		local ix=step>=133 and 53 or 4
		if ix>3 then W.tool(tile,i,6,(height-44)/2-2,44,item.color) end
		L(tile,"NÍVEL "..i,ix,4,step-ix-12,23,17,selected and ink or paper,black,true)
		L(tile,tag,ix,26,step-ix-12,height-31,16,selected and ink or (i>tier and hot or dim),code,true)
		if selected then fx.live(tile,paper) end
	end
	local y=height+16
	local heroW=compact and w or math.floor(w*(short and .23 or .42))
	local heroH=short and 162 or compact and 160 or 329
	local hero=F(list,7,y,heroW,heroH,ink,8)
	W.plate(hero,tool.color)
	local diameter=math.min(heroW-24,heroH-15)
	W.screenPrint(hero,8,8,heroW-16,heroH-16,W.blue,.39)
	fx.scope(hero,diameter,tool.color:Lerp(ice,.45))
	local size=diameter*.76
	local icon=W.tool(hero,offer,(heroW-size)/2,(heroH-size)/2,size,tool.color)
	if showroom~=offer then
		fx.slide(icon,-32,22,0)
		fx.weld(hero,UDim2.fromScale(.64,.61),tool.color,.87)
		showroom=offer
	end
	local span=short and math.floor(w*.32) or (compact and w or w-heroW-22)
	local details=F(list,compact and 7 or heroW+29,compact and y+heroH+9 or y,span,short and 167 or 334)
	L(details,tool.name,0,0,span,38,28,paper,black)
	local nextTier=offer==tier+1
	local missing=C.gear(d,tool)
	local remaining=missing=="" and 0 or 1
	local tag=offer==tier and "Em uso" or (offer<tier and "Nível concluído" or
		(nextTier and (remaining==0 and "Melhoria disponível" or "Falta "..missing) or "Requer "..C.Tools[offer-1].name))
	L(details,tag,0,40,span,24,18,nextTier and hot or ice,code)
	local function arc(t) return math.round(t.window/t.time*360).."°" end
	for i,row in {{"Por acerto","+"..(now.qty or 0),"+"..(tool.qty or 0)},{"Voltas",now.rounds,tool.rounds},{"Arco",arc(now),arc(tool)}} do
		local top=71+(i-1)*32
		local line=F(details,0,top,span,29,steelBg,3)
		L(line,row[1],9,0,span*.44,29,17,dim,bold)
		L(line,tostring(row[2]),span*.47,0,span*.2,29,18,paper,code,true)
		L(line,"›",span*.67,0,span*.1,29,22,hot,black,true)
		L(line,tostring(row[3]),span*.78,0,span*.2,29,18,ice,black,true)
	end
	if short then
		local left=heroW+span+47
		span=w+7-left
		details=F(list,left,y,span,170)
	end
	local label=nextTier and ("Comprar por "..tool.price.." CR") or tag
	local buy=action(details,"ComprarPa",label,0,short and 4 or 174,span,math.max(56,math.ceil(44/scale)),nextTier and remaining==0 and hot or metal,
		function() send("Upgrade",offer) end,nextTier and remaining==0)
	if nextTier and remaining==0 then fx.live(buy,paper) end
	local yOdds=short and 76 or 239
	L(details,"CHANCE POR COLETA",0,yOdds,span,21,16,dim,code)
	for i,r in C.Rarities do
		local col=(i-1)*span/5
		R.icon(details,i,col+span/10-15,yOdds+24,30)
		local odds=string.format("%.2f",100*tool.odds[i]/C.Mining.weights):gsub("%.",",").."%"
		L(details,odds,col,yOdds+55,span/5,24,16,r.color,code,true)
	end
end
-- Uma linha por encaixe. A mochila guarda qualidades e a coleção guarda modelos por lado.
local function collection(list,d,width,models)
	local y=5
	local start=math.min(230,math.floor(width*.34))
	for i,s in C.Slots do
		local key=s.key
		local kind=C.kind(key)
		if models and not kind then continue end
		local row=F(list,5,y,width,models and 91 or 57,steelBg,6)
		row.Name=(models and "Modelos" or "Pecas")..key
		I(row,i,5,4,46)
		L(row,s.name,54,4,start-57,24,18,paper,bold)
		local item=C.Models[C.model(d,key)]
		L(row,models and (item and item.name or "Base") or C.Rarities[d.parts[key]].name,54,28,start-57,24,16,ice,code)
		if models then
			local cols=#C.Catalog[kind]>4 and 4 or 2
			local step=(width-start-8)/cols
			for j,id in C.Catalog[kind] do
				local have,equipped=C.owns(d,key,id),C.model(d,key)==id
				local cell=F(row,start+(j-1)%cols*step,5+math.floor((j-1)/cols)*42,step-4,38,ink,5)
				local col=equipped and ice or have and W.green or dim
				L(cell,id=="Base" and "Base" or C.Models[id].name,2,0,step-8,20,17,col,bold,true)
				L(cell,equipped and "Em uso" or have and "Na coleção" or "Não fabricado",2,19,step-8,18,15,col,code,true)
			end
		else
			local space=(width-start-7)/#C.Rarities
			for t,r in C.Rarities do
				local have=d.bag[key][t]>0
				local cell=F(row,start+(t-1)*space,5,space-4,47,ink,5)
				local col=have and r.color or dim
				F(cell,6,4,space-16,3,r.color,1)
				L(cell,r.name,1,9,space-6,18,16,col,bold,true)
				L(cell,d.parts[key]==t and "Em uso" or have and "Obtida" or "—",1,26,space-6,19,15,col,code,true)
			end
		end
		y+=models and 99 or 64
	end
end

function Garage.draw(gui,d,send,refresh,close)
	local size=gui.AbsoluteSize
	if size.X<12 or size.Y<16 then return end
	if station then return station.draw(gui,d,send,refresh) end
	local stacked=size.X<1.22*size.Y or size.X<580
	local scale=math.min(1.12,size.X/(stacked and 420 or 816),math.max(.8,size.Y/730))
	local w,h=math.floor(size.X/scale),math.floor(size.Y/scale)
	local width=math.min(w-56,stacked and 504 or 958)
	local exitH=math.max(44,math.ceil(44/scale))
	local headerH=exitH+14
	local short=offer and width>=550 and size.Y<450
	local stackedTabs=not offer and width<656
	local tabW=math.min(366,math.floor(width*.468))
	local top=headerH+(short and 4 or 64)+(stackedTabs and exitH+8 or 0)
	local total=(stacked and 428 or 0)+(d.canBuyPass and C.Pass>0 and C.tier(d)==1 and 481 or 453)
	if offer then total=short and 244 or width<550 and 602 or 432
	elseif tab==2 then total=64*#C.Slots+5
	elseif tab==3 then total=99*#C.Slots+5 end
	local height=math.min(h-24,top+total+8)
	local keep=scroller and scroller.CanvasPosition.Y or 0
	if scope then scope:Destroy() end
	scope=F(gui,0,0,width+36,height,ink,9)
	scope.Name,scope.Active,scope.ZIndex="PainelInventario",true,3
	scope.AnchorPoint=Vector2.new(.5,.5)
	-- Centralize na tela inteira quando houver folga para a barra do Roblox.
	local shift=math.min(Gui:GetGuiInset().Y*.5,math.max(0,(size.Y-height*scale)*.5-12))
	scope.Position=UDim2.new(.5,0,.5,-shift)
	W.plate(scope,ice)
	local scaler=W.make("UIScale",scope,{Scale=scale})
	if fresh then focus="Sair" fresh=false W.reveal(nil,0,scaler,scale) end
	local header=F(scope,0,0,width+36,headerH,W.steel,9)
	header.Name="CabecalhoInventario"
	W.shade(header,paper,Color3.fromHex("7794A9"),18)
	W.screenPrint(header,6,2,width+24,headerH-5,W.blue,.4)
	local shop=action(header,"Loja",offer and "Voltar" or "Loja",12,7,82,exitH,offer and metal or hot,function()
		if offer then
			offer,showroom=nil,nil
		else
			inventoryScroll=scroller.CanvasPosition.Y
			offer=math.min(C.tier(d)+1,#C.Tools)
		end
		refresh()
		scroller.CanvasPosition=Vector2.new(0,offer and 0 or (inventoryScroll or 0))
	end,true)
	if short then
		R.icon(header,0,width-220,headerH*.5-13,26)
		L(header,d.credits.." CR",width-187,0,114,headerH,18,hot,code,true).Name="Saldo0"
	elseif width>600 then
		W.icon(header,offer and "Shovel" or "Crate",width/2-163,4,headerH-9)
		W.stripes(header,width/2+150,headerH/2-11,22,ice)
	end
	L(header,offer and "LOJA DE FERRAMENTAS" or "INVENTÁRIO",104,0,width-(short and 338 or 172),headerH,32,paper,black,true).Name="TituloInventario"
	local exit=action(header,"Sair","Sair",width-58,7,82,exitH,W.red,close,true)
	F(header,0,headerH-2,width+36,2,W.ice)
	if not short then
		local row=not offer and not stackedTabs
		local barW=row and width-tabW-10 or math.min(width,802)
		local head=F(scope,row and 18+tabW+10 or 18+math.floor((width-barW)/2),headerH,barW,62)
		R.stock(head,d,barW,false,false)
	end
	if not offer then
		local step=(stackedTabs and width or tabW)/3
		for i,caption in {"Materiais","Peças","Coleção"} do
			local b=action(scope,"InventarioTab"..i,caption,18+(i-1)*step,top-exitH-7,step-8,exitH,
				i==tab and ice or metal,function()
					if i==tab then return end
					tab=i
					scroller.CanvasPosition=Vector2.zero
					refresh()
					fx.slide(scroller,0,18,0)
				end,true)
			if tab==i then fx.live(b,paper) end
		end
	end
	F(scope,18,top-3,width,1,edge)
	local view=height-top-8
	scroller=W.make("ScrollingFrame",scope,{Name="ConteudoInventario",Position=U(13,top),Size=U(width+15,view),
		CanvasSize=U(0,math.max(total,view)),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,
		ScrollBarImageColor3=ice,BorderSizePixel=0,BackgroundTransparency=1,ElasticBehavior=Enum.ElasticBehavior.Never})
	if offer then
		store(scroller,d,width,send,refresh,scale,short)
		if pad() and (not Gui.SelectedObject or not Gui.SelectedObject:IsDescendantOf(scope)) then Gui.SelectedObject=shop end
		scroller.CanvasPosition=Vector2.new(0,math.clamp(keep,0,math.max(0,total-view)))
		return
	end
	if tab~=1 then
		collection(scroller,d,width,tab==3)
		if pad() and not Gui.SelectedObject then Gui.SelectedObject=exit end
		scroller.CanvasPosition=Vector2.new(0,math.clamp(keep,0,math.max(0,total-view)))
		return
	end
	local leftW=stacked and width or math.floor(width*.55)-14
	local rightW=stacked and width or width-leftW-28
	local y=5
	materials(scroller,d,leftW,send,5,y)
	if not stacked then F(scroller,5+leftW+14,y,1,406,edge) end
	equipment(F(scroller,stacked and 5 or leftW+33,stacked and y+428 or y,rightW,math.min(view-y,total-(stacked and 428 or 0)-5)),d,rightW,send)
	if pad() and (not Gui.SelectedObject or not Gui.SelectedObject:IsDescendantOf(scope)) then Gui.SelectedObject=exit end
	scroller.CanvasPosition=Vector2.new(0,math.clamp(keep,0,math.max(0,total-view)))
end
return Garage
