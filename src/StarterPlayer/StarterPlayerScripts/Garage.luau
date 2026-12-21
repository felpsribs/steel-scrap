-- Mochila e seleção da interface da estação. Cada bancada tem sua própria árvore de UI.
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
local focus="Fechar"
local function pad() return Input:GetLastInputType().Name:match("^Gamepad") end
local function action(parent,id,txt,x,y,w,h,color,fn,enabled)
	local b=B(parent,txt,x,y,w,h,color,function()
		if enabled~=false then focus=id fn() end
	end,enabled==false and dim or nil)
	b.Name,b.Selectable,b.Active=id,enabled~=false,enabled~=false
	if pad() and focus==id and b.Selectable then Gui.SelectedObject=b end
	return b
end
local function materials(parent,d,w,send)
	L(parent,"MATERIAIS",0,0,w-160,32,21,paper,black)
	L(parent,"Venda por pilha",w-151,0,151,32,16,dim,bold,true)
	for i,r in ipairs(C.Rarities) do
		local n=d.scrap[i]
		local row=F(parent,0,40+(i-1)*74,w,65,steelBg,5)
		row.Name="Material"..i
		W.line(row,edge)
		F(row,0,5,4,55,r.color,2)
		R.icon(row,i,12,12,40)
		local value=n*r.value
		local width=math.clamp(w*.33,116,165)
		local qty=w-width-70
		L(row,r.item,60,6,qty-63,27,18,r.color,bold)
		L(row,r.value.." CR/un.",60,33,qty-63,24,16,dim,code)
		L(row,"×"..n,qty,9,57,47,19,paper,code,true).Name="Quantidade"..i
		action(row,"Vender"..i,n>0 and "Vender +"..value.." CR" or "Sem estoque",
			w-width-9,9,width,47,n>0 and metal or ink,function() send("Sell",i) end,n>0)
	end
end
local function toolCard(parent,tool,tier,y,w,title)
	local card=F(parent,0,y,w,99,steelBg,6)
	W.line(card,edge)
	I(card,8+tier,11,13,73,tool.color)
	L(card,title,96,6,w-103,22,16,ice,code)
	L(card,tool.name,96,29,w-103,30,22,paper,black)
	local arc=math.round(360*tool.window/tool.time)
	local stats=tool.cap.." SC  •  "..tool.rounds..(tool.rounds==1 and " volta" or " voltas").."  •  "..arc.."°"
	L(card,stats,96,62,w-103,25,16,dim,bold)
end
local function equipment(parent,d,w,send)
	local tier=C.tier(d)
	local tool,nextTool=C.Tools[tier],C.Tools[tier+1]
	toolCard(parent,tool,tier,0,w,"PÁ EQUIPADA")
	L(parent,"Chance por coleta",0,106,w,24,16,dim,bold)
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
	action(parent,"Melhorar","Comprar por "..price.." CR",0,363,w,48,enough and hot or metal,
		function() send("Upgrade",tier+1) end,true)
	if d.canBuyPass and C.Pass>0 and tier==1 then
		action(parent,"Passe","Passe opcional  •  Pá de Aço",0,422,w,44,metal,function()
			pcall(function() Market:PromptGamePassPurchase(Players.LocalPlayer,C.Pass) end)
		end)
	elseif not enough then
		L(parent,"Faltam "..(price-d.credits).." CR",0,417,w,24,16,dim,code,true)
	end
end
function Garage.draw(gui,mode,d,send,refresh,close)
	local size=gui.AbsoluteSize
	if size.X<12 or size.Y<16 then return end
	if station then return station.draw(gui,d,send,refresh,close) end
	local stacked=size.X<1.22*size.Y or size.X<575
	local scale=math.min(1.42,size.X/(stacked and 404 or 804),math.max(.8,size.Y/616))
	local w,h=math.floor(size.X/scale),math.floor(size.Y/scale)
	local width=math.min(w-32,stacked and 550 or 1120)
	local x=math.floor((w-width)/2)
	local top=stacked and 113 or 79
	local keep=scroller and scroller.CanvasPosition.Y or 0
	if scope then scope:Destroy() end
	scope=F(gui,0,0,w+1,h+1,ink)
	scope.Name,scope.Active,scope.ZIndex="MochilaAberta",true,3
	local scaler=W.make("UIScale",scope,{Scale=scale})
	if fresh then focus="Fechar" fresh=false W.reveal(nil,0,scaler,scale) end
	local head=F(scope,x,0,width,top)
	F(head,0,12,5,40,hot)
	L(head,"MOCHILA",16,7,192,47,25,paper,black)
	local exit=action(head,"Fechar","Sair",width-82,10,82,44,metal,close,true)
	local used,cap=C.count(d),C.Tools[C.tier(d)].cap
	local cx,cy=stacked and 0 or width-477,stacked and 58 or 9
	local barW=stacked and 172 or 196
	R.icon(head,6,cx,cy+3,32)
	L(head,used.." / "..cap,cx+39,cy,barW-39,28,19,paper,code).Name="Capacidade"
	F(head,cx+39,cy+31,barW-39,6,metal,3)
	F(head,cx+39,cy+31,(barW-39)*math.min(used/cap,1),6,used>=cap and hot or ice,3)
	R.icon(head,0,cx+barW+19,cy+3,32)
	L(head,d.credits.." CR",cx+barW+59,cy,135,40,20,hot,code).Name="Creditos"
	F(head,0,top-9,width,1,edge)
	local view=h-top
	local total=(stacked and 428 or 0)+(d.canBuyPass and C.Pass>0 and C.tier(d)==1 and 481 or 453)
	scroller=W.make("ScrollingFrame",scope,{Name="ConteudoMochila",Position=U(x-5,top),Size=U(width+15,view),
		CanvasSize=U(0,math.max(total,view)),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,
		ScrollBarImageColor3=ice,BorderSizePixel=0,BackgroundTransparency=1,ElasticBehavior=Enum.ElasticBehavior.Never})
	local leftW=stacked and width or math.floor(width*.55)-14
	local rightW=stacked and width or width-leftW-28
	local y=math.max(5,math.floor((view-total)*.35))
	materials(F(scroller,5,y,leftW,402),d,leftW,send)
	if not stacked then F(scroller,5+leftW+14,y,1,408,edge) end
	equipment(F(scroller,stacked and 5 or leftW+33,stacked and y+428 or y,rightW,466),d,rightW,send)
	if pad() and (not Gui.SelectedObject or not Gui.SelectedObject:IsDescendantOf(scope)) then Gui.SelectedObject=exit end
	scroller.CanvasPosition=Vector2.new(0,math.clamp(keep,0,math.max(0,total-view)))
end
return Garage
