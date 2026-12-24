-- Catálogo da impressora. Nenhum botão deste painel equipa itens.
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(steel:WaitForChild("Config"))
local Robot=require(steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local R=require(script.Parent:WaitForChild("Resources"))
local F,B,L,U=W.frame,W.button,W.label,UDim2.fromOffset
local ink,plate,rim=W.ink,W.steel,W.edge
local gold,paper,dim=W.hot,W.paper,W.dim
local fx=W.fx
local Forge={}
local staged
local root,slot,quality,page,focus,detail
local cameras={}
function Forge.clear()
	if root then
		if Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=nil end
		root:Destroy()
	end
	root=nil
	table.clear(cameras)
end
function Forge.open()
	staged=nil
	slot,quality,page,focus,detail=3,false,1,"Encaixe3",nil
end
function Forge.state() return {slot=slot,pieces=#cameras,page=page,detail=detail} end
Run.RenderStepped:Connect(function()
	if not root then return end
	local a=.54+.52*math.sin(os.clock()*.72)
	for _,v in cameras do
		local angle=a*v.side
		v.cam.CFrame=CFrame.lookAt(Vector3.new(math.sin(angle),.27,-math.cos(angle))*v.dist,Vector3.zero)
	end
end)
local function preview(parent,w,h,spec,key,color)
	local tint=color or W.ice
	local well=F(parent,8,8,w-16,h,W.blue,9)
	W.shade(well,Color3.fromHex("374375"),Color3.fromHex("81D9FF"),82)
	local side=math.min(w-21,h)
	W.screenPrint(well,(w-16-side)/2,(h-side)/2,side,side,tint,.29,true)
	fx.scope(well,side*.94,tint)
	for _,x in {0,w-32} do
		for j=0,3 do F(well,x+5,math.floor(h*.5)-17+j*10,6,4,tint,1).BackgroundTransparency=j*.19 end
	end
	W.screenPrint(well,5,3,w-26,h-6,ink,.26)
	for i=1,3 do
		local pad=12+i*7
		F(well,pad,h-4*i-1,w-16-2*pad,2,W.ice).BackgroundTransparency=.35+.13*i
	end
	local vp=W.make("ViewportFrame",well,{Name="Peca",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),
		Ambient=Color3.fromRGB(183,195,219),LightColor=Color3.fromRGB(255,245,229),LightDirection=Vector3.new(-.5,-.8,.75)})
	local _,r=Robot.piece(W.make("WorldModel",vp),spec,key)
	local cam=W.make("Camera",vp,{FieldOfView=35})
	vp.CurrentCamera=cam
	table.insert(cameras,{cam=cam,side=key:find("Left") and -1 or 1,dist=r*3.0*math.max(1,h/(w-44))})
	return well
end
local function recipe(d,entry,id)
	local key=entry.key
	local spec=C.fighter(d).spec
	local title,desc,price,materials,has,ready,tag,extra,lock
	if type(id)=="string" then
		local item=C.Models[id]
		spec.models[key]=id
		title=item.name
		desc=item.effect or string.format("Defesa %+d p.p.   •   Velocidade %+d por perna.",item.armor,item.speed)
		price,materials=item.price,item.materials
		has,ready=C.owns(d,key,id),C.missing(d,item)==""
		tag=item.skill and item.skill.name or item.kind=="Leg" and "Suspensão" or C.Slots[table.find({"Head","Torso","_","_","_","_","Core"},item.kind)].name
		extra=item.extra
		lock=item.league and not C.champion(d,item.league) and C.Circuit[item.league].belt or nil
	else
		local plan=id==0 and C.Recipe or C.Plans[id]
		price,materials=plan.price,{plan.cost}
		ready=C.count(d)>=plan.cost and d.credits>=C.price(d,price)
		tag=entry.model
		local equipped=C.Models[spec.models[key]]
		if equipped then tag=equipped.name end
		if id>0 then
			spec.parts[key]=id
			title=C.Rarities[id].name
			desc=entry.bonus.." por nível. Usa a sucata mais barata primeiro."
			has=d.bag[key][id]>0
		else
			local _,weights,total=C.refine(d,key)
			local odds={}
			for t,n in ipairs(weights) do
				if n>0 then table.insert(odds,C.Rarities[t].name.." "..math.round(100*n/total).."%") end
			end
			title="Refinaria"
			tag="Sorteio sem repetição"
			desc=total==0 and "Sem qualidades novas com estes materiais." or table.concat(odds,"   ")
			ready=ready and total>0
		end
	end
	return spec,title,tag,desc,price,materials,has,ready,extra,lock
end
function Forge.draw(gui,d,send,refresh)
	Forge.clear()
	local size=gui.AbsoluteSize
	local scale=math.min(1.45,size.Y/420,size.X/475,math.max(.8,size.Y/740))
	local compact=not detail and size.X>=560 and size.Y<432
	if compact then scale=math.min(1,size.Y/312,size.X/690) end
	local w,h=math.floor(size.X/scale),math.floor(size.Y/scale)
	root=F(gui,0,0,w+1,h+1,ink)
	root.Name,root.Active,root.ZIndex="Fabricacao",true,3
	W.make("UIScale",root,{Scale=scale})
	fx.factory(root,false)
	W.screenPrint(root,0,0,w,h,W.blue,.14)
	local small=h<515
	local width=math.min(1480,w-40)
	local x=math.floor((w-width)/2)
	local strip=F(root,x,0,width,h)
	local function button(parent,name,txt,bx,by,bw,bh,bg,fn,color)
		local obj=B(parent,txt,bx,by,bw,bh,bg,function() focus=name fn() end,color)
		obj.Name=name
		if name==focus and Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=obj end
		return obj
	end
	local entry=C.Slots[slot]
	local heading=C.Robots[d.robot or "Rebite"].name
	local space=R.stock(strip,d,width,small,detail~=nil,heading)
	if detail~=nil then
		local spec,title,tag,desc,price,mats,has,ready,extra,lock=recipe(d,entry,detail)
		local wide=w>h*1.12 or h<590
		local paneW=wide and math.min(405,math.max(228,width*.4)) or width
		local paneH=wide and math.min(404,h-93) or 336
		local px=wide and width-paneW or 0
		local py=wide and (h-paneH+54)/2 or h-paneH-12
		local art=F(strip,0,73,wide and px-16 or width,wide and h-86 or py-87,plate,10)
		local col=(type(detail)=="number" and detail>0) and C.Rarities[detail].color or W.hot
		W.plate(art,col)
		preview(art,wide and px-16 or width,wide and h-102 or py-103,spec,entry.key,col)
		if staged~=detail then fx.dock(art,col) end
		staged=detail
		button(strip,"Voltar","‹   Catálogo",width-130,small and 3 or 9,130,small and 43 or 48,W.metal,function()
			focus="Ampliar"..detail
			detail=nil
			refresh()
		end)
		local p=F(strip,px,py,paneW,paneH,plate,9)
		W.plate(p,W.ice)
		L(p,space>16 and tag or entry.name.."  •  "..tag,16,10,paneW-32,24,17,W.ice,W.code)
		L(p,title,16,34,paneW-32,36,27,paper,W.black)
		L(p,desc,16,72,paneW-32,49,17,dim,W.bold).TextWrapped=true
		local rows=R.requirements(d,price,mats,quality,extra)
		local use=quality and not has and C.count(d)>=mats[1] and C.scrapUse(d,mats[1]) or nil
		R.detail(p,rows,paneW,paneH,use)
		local enabled=ready and not has
		local txt=R.action(rows,has,ready,detail,lock)
		button(p,"AcaoPeca",txt,15,paneH-61,paneW-30,47,enabled and gold or ink,function()
			if enabled then send(quality and "Craft" or "ForgeModel",slot,detail) end
		end,enabled and ink or dim)
		return
	end
	local sw=math.floor((width+9)/7)
	for i,entry in C.Slots do
		local active=i==slot
		local btn=button(strip,"Encaixe"..i,"",(i-1)*sw,small and 51 or 65,sw-9,compact and 51 or 49,active and W.ice or plate,function()
			slot,quality,page=i,not C.kind(entry.key),1
			refresh()
		end)
		local pad=sw>=112 and 46 or 5
		if sw>=112 then W.icon(btn,i,5,5,38) end
		L(btn,({"Cabeça","Peitoral","Braço E","Braço D","Perna E","Perna D","Núcleo"})[i],pad,5,sw-pad-14,39,18,active and ink or paper,W.code,true)
	end
	local rowY=small and 109 or 121
	local kind=C.kind(entry.key)
	local ids=quality and {2,3,4,5,0} or {unpack(C.Catalog[kind],2)}
	local count=compact and 1 or math.min(#ids,math.max(1,math.floor(width/(small and 280 or 254))))
	local pages=math.ceil(#ids/count)
	for index,id in ids do
		if focus=="Ampliar"..id or focus=="Receita"..id then page=math.ceil(index/count) end
	end
	page=math.min(page,pages)
	local left=width-(pages>1 and 164 or 0)-(kind and 148 or 0)
	local label=space>16 and entry.name or heading.."  •  "..entry.name
	local showHint=left>=454
	L(strip,label,0,rowY,showHint and left-226 or left,45,21,gold,W.black)
	if showHint then L(strip,"Em estoque / necessário",left-223,rowY,213,45,16,dim,W.bold,true) end
	if kind then
		button(strip,"Familia",quality and "Ver modelos" or "Ver qualidades",width-(pages>1 and 311 or 141),rowY,141,compact and 50 or 44,plate,function()
			quality,page=not quality,1
			refresh()
		end,W.ice)
	end
	if pages==1 and focus:find("^Pagina") then
		focus="Encaixe"..slot
		if Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=strip:FindFirstChild(focus) end
	end
	if pages>1 then
		for _,n in {-1,1} do
			button(strip,"Pagina"..n,n<0 and "‹" or "›",n<0 and width-159 or width-52,rowY,52,compact and 50 or 44,W.metal,function()
				page=(page-1+n)%pages+1
				refresh()
			end)
		end
		L(strip,page.." / "..pages,width-107,rowY,55,44,17,paper,W.code,true)
	end
	local cw=compact and width or math.min(436,math.floor((width+14)/count)-14)
	local inset=compact and 59 or 52
	local ch=math.min(665,h-rowY-inset-10)
	local board=slot.."/"..tostring(quality).."/"..page
	local entering=staged~=board
	staged=board
	local first=(page-1)*count+1
	local visible=math.min(count,#ids-first+1)
	for j=0,visible-1 do
		local id=ids[first+j]
		local spec,title,tag,desc,price,mats,has,ready,extra,lock=recipe(d,entry,id)
		local card=F(strip,(width-visible*(cw+14)+14)/2+j*(cw+14),rowY+inset,cw,ch,plate,10)
		card.Name="Cartao"..id
		local rarity=type(id)=="number" and id>0 and C.Rarities[id]
		local tint=rarity and rarity.color or (id==0 and gold or W.ice)
		W.plate(card,tint)
		if entering then fx.slide(card,0,math.min(60,ch*.18),j*.045) end
		local ph=compact and ch-16 or ch-(small and 194 or 218)
		local artWidth=compact and math.floor(cw*.32) or cw
		local well=preview(card,artWidth,ph,spec,entry.key,tint)
		if rarity and id>=4 then fx.live(well,tint) end
		local inspect=W.hit(well,function()
			detail,focus=id,"Voltar"
			refresh()
		end)
		inspect.Name="Ampliar"..id
		if has then W.stripes(well,10,10,12,W.ice) end
		if focus==inspect.Name and Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=inspect end
		local badge=F(inspect,artWidth-58,6,35,32,ink,8)
		W.line(badge,W.ice)
		L(badge,"+",4,4,27,24,24,W.ice,W.code,true)
		local rows=R.requirements(d,price,mats,quality,extra)
		local bx,by,bw,bh=11,ch-55,cw-22,45
		if compact then
			-- Em paisagem, uma ficha por página mantém a prévia grande e os custos visíveis.
			local x=artWidth+6
			local span=cw-x-12
			L(card,title,x,5,span,30,23,paper,W.black)
			L(card,desc,x,36,span,ch-104,17,dim,W.bold).TextWrapped=true
			bw,bh=math.floor(span*.43),52
			bx,by=cw-12-bw,ch-62
			R.card(F(card,x-10,ch-64,span-bw,58),rows,span-bw,110)
		else
			local baseline=ph-(small and 23 or 0)
			if not small then L(card,tag,14,ph+11,cw-28,21,16,W.ice,W.code) end
			L(card,title,14,baseline+32,cw-28,29,25,paper,W.black)
			L(card,desc,14,baseline+62,cw-28,46,17,dim,W.bold).TextWrapped=true
			R.card(card,rows,cw,ch)
		end
		local enabled=ready and not has
		local txt=R.action(rows,has,ready,id,lock)
		local btn=button(card,"Receita"..id,txt,bx,by,bw,bh,enabled and gold or ink,function()
			if enabled then send(quality and "Craft" or "ForgeModel",slot,id) end
		end,enabled and ink or (has and W.ice or dim))
		W.line(btn,enabled and gold or (has and W.ice or rim))
		if enabled then fx.live(btn,paper) end
	end
end
return Forge
