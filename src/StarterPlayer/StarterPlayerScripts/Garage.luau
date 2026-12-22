-- Inventário e seleção da interface da estação. Cada bancada tem sua própria árvore de UI.
local Market=game:GetService("MarketplaceService")
local Players=game:GetService("Players")
local Assembly=require(script.Parent:WaitForChild("Assembly"))
local Forge=require(script.Parent:WaitForChild("Forge"))
local steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(steel:WaitForChild("Config"))
local W=require(script.Parent:WaitForChild("Widgets"))
local F,B,I=W.frame,W.button,W.icon
local ink,steelBg,metal,edge=W.ink,W.steel,W.metal,W.edge
local hot,ice,paper,dim=W.hot,W.ice,W.paper,W.dim
local black,bold,code=W.black,W.bold,W.code
local U=UDim2.fromOffset
local Garage={}
local station
local fresh=false
local scroller,scope
function Garage.clear()
	if station then station.clear() station=nil end
	if scope then
		game:GetService("GuiService").SelectedObject=nil
		scope:Destroy()
	end
	scope,scroller=nil,nil
end
function Garage.open(mode,page,d)
	Garage.clear()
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
	L(parent,"MATERIAIS",0,0,w-160,32,23,paper,black)
	local used,cap=C.count(d),C.Tools[C.tier(d)].cap
	local barW=math.min(135,w-254)
	R.icon(parent,6,w-barW-113,3,26)
	L(parent,used.." / "..cap,w-barW-82,0,78,32,16,paper,code).Name="Capacidade"
	F(parent,w-barW,13,barW,6,metal,3)
	F(parent,w-barW,13,barW*math.min(used/cap,1),6,used>=cap and hot or ice,3)
	for i,r in ipairs(C.Rarities) do
		local n=d.scrap[i]
		local row=F(list,x,y+40+(i-1)*74,w,65,steelBg,10)
		row.Name="Material"..i
		W.shade(row,r.color:Lerp(paper,.46),paper,0)
		W.line(row,r.color:Lerp(steelBg,.54))
		local well=F(row,6,5,55,55,ink,9)
		W.screenPrint(well,2,2,51,51,r.color,.45,true)
		R.icon(row,i,7,6,53)
		local value=n*r.value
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
	W.line(card,color)
	W.shade(card,paper,Color3.fromHex("8DA7D3"),15)
	W.screenPrint(card,5,4,w-10,91,W.blue,.38)
	W.screenPrint(card,4,3,93,93,color,.37,true)
	I(card,8+tier,5,3,88,tool.color)
	L(card,title,102,7,w-115,20,16,color,code)
	L(card,tool.name,102,29,w-115,30,23,paper,black)
	local arc=math.round(360*tool.window/tool.time)
	local stats=tool.cap.." SC  •  "..tool.rounds..(tool.rounds==1 and " volta" or " voltas").."  •  "..arc.."°"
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
		F(parent,96,y+9,math.max(2,(w-183)*probability),5,r.color,2)
		L(parent,string.format("%.2f",100*probability):gsub("%.",",").."%",w-84,y,84,22,16,paper,code,true)
	end
	if not nextTool then
		L(parent,"Nível máximo",0,265,w,52,24,ice,black,true)
		return
	end
	toolCard(parent,nextTool,tier+1,253,w,"PRÓXIMA MELHORIA")
	local price=nextTool.price
	local enough=d.credits>=price
	action(parent,"Melhorar","Comprar por "..price.." CR",0,360,w,55,enough and hot or metal,
		function() send("Upgrade",tier+1) end,true)
	if d.canBuyPass and C.Pass>0 and tier==1 then
		action(parent,"Passe","Passe opcional  •  Pá de Aço",0,422,w,55,metal,function()
			pcall(function() Market:PromptGamePassPurchase(Players.LocalPlayer,C.Pass) end)
		end)
	elseif not enough then
		L(parent,"Faltam "..(price-d.credits).." CR",0,417,w,24,16,dim,code,true)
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
	local top=headerH+64
	local total=(stacked and 428 or 0)+(d.canBuyPass and C.Pass>0 and C.tier(d)==1 and 481 or 453)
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
	W.shade(header,paper,Color3.fromHex("588AC2"),18)
	W.screenPrint(header,6,2,width+24,headerH-5,W.blue,.4)
	W.icon(header,"Case",14,4,headerH-8)
	if width>500 then W.stripes(header,headerH+30,headerH/2-11,22,ice) end
	L(header,"INVENTÁRIO",104,0,width-172,headerH,32,paper,black,true).Name="TituloInventario"
	local exit=action(header,"Sair","Sair",width-58,7,82,exitH,W.red,close,true)
	F(header,0,headerH-2,width+36,2,W.ice)
	local barW=math.min(width,802)
	local head=F(scope,18+math.floor((width-barW)/2),headerH,barW,62)
	R.stock(head,d,barW,false,false)
	F(scope,18,top-3,width,1,edge)
	local view=height-top-8
	scroller=W.make("ScrollingFrame",scope,{Name="ConteudoInventario",Position=U(13,top),Size=U(width+15,view),
		CanvasSize=U(0,math.max(total,view)),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,
		ScrollBarImageColor3=ice,BorderSizePixel=0,BackgroundTransparency=1,ElasticBehavior=Enum.ElasticBehavior.Never})
	local leftW=stacked and width or math.floor(width*.55)-14
	local rightW=stacked and width or width-leftW-28
	local y=5
	materials(scroller,d,leftW,send,5,y)
	if not stacked then F(scroller,5+leftW+14,y,1,408,edge) end
	equipment(F(scroller,stacked and 5 or leftW+33,stacked and y+428 or y,rightW,math.min(view-y,total-(stacked and 428 or 0)-5)),d,rightW,send)
	if pad() and (not Gui.SelectedObject or not Gui.SelectedObject:IsDescendantOf(scope)) then Gui.SelectedObject=exit end
	scroller.CanvasPosition=Vector2.new(0,math.clamp(keep,0,math.max(0,total-view)))
end
return Garage
