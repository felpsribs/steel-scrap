-- Os ícones e os valores de cada material são os mesmos em todas as telas.
local W=require(script.Parent:WaitForChild("Widgets"))
local C=require(game.ReplicatedStorage:WaitForChild("Steel"):WaitForChild("Config"))
local F,L,hex=W.frame,W.label,Color3.fromHex
local R={}
local credit,any=0,6
local short={[0]="Créditos","Chapas","Engrenagens","Cobalto","Ítrio","Cristais","Sucata"}
local base,border=W.deep,W.metal
local enough,deficit=W.green,hex("FF96A4")
local function resource(d,t)
	if t==credit then return d.credits,"Créditos",W.hot end
	if t==any then return C.count(d),"Sucata total",W.ice end
	-- 11 em diante são os materiais exclusivos das regiões.
	if t>10 then
		local m=C.Materials[t-10]
		return d.materials and d.materials[t-10] or 0,m.name,m.color
	end
	local r=C.Rarities[t]
	return d.scrap[t],r.item,r.color
end

local function icon(parent,t,x,y,s)
	local art=W.icon(parent,t>10 and "Core" or 20+t,x,y,s)
	art.Name="IconeRecurso"..t
	return art
end

-- A barra inteira fica fora da área das abas e permanece na ficha ampliada.
function R.stock(parent,d,width,small,detail,heading)
	local gap=detail and 140 or 0
	local space=width-gap
	local reserve=space>=810 and math.min(260,space-650) or 0
	local bw=math.min(space-reserve,802)
	local bx=space-bw
	local by=small and 3 or 8
	local bh=small and 43 or 49
	if heading and bx>16 then
		F(parent,0,by+8,4,bh-16,W.ice)
		L(parent,heading,14,by,bx-26,bh,25,W.paper,W.black)
	end
	local bar=F(parent,bx,by,bw,bh,base,7)
	bar.Name="Estoque"
	W.line(bar,border)
	W.shade(bar,W.paper,hex("BCCEFF"))
	local cw=math.floor((bw-12)/6.32)
	local named=cw>=98
	local narrow=cw<62
	local extra=named and 26 or 0
	local size=named and 33 or math.clamp(math.floor(cw*.35),17,25)
	for i,t in {1,2,3,4,5,credit} do
		local own,_,color=resource(d,t)
		local x=6+(i-1)*cw+(i>2 and extra or 0)
		local cell=t==credit and bw-x-4 or cw+(i==2 and extra or 0)
		if i>1 then F(bar,x,8,1,bh-16,border) end
		if narrow then
			icon(bar,t,x+(cell-20)/2,2,20)
			L(bar,tostring(own),x+2,22,cell-4,bh-23,16,color,W.code,true).Name="Saldo"..t
			continue
		end
		local pad=named and 5 or 3
		icon(bar,t,x+pad,(bh-size)/2,size)
		local tx=x+pad+size+pad
		local tw=x+cell-tx-pad
		if named then L(bar,t==2 and tw<97 and "Engren." or short[t],tx,4,tw,18,18,W.dim) end
		L(bar,tostring(own),tx,named and 22 or 5,tw,named and bh-26 or bh-10,19,color,W.code).Name="Saldo"..t
	end
	return bx
end

-- Os mesmos valores alimentam cartão, ficha e aviso de falta.
function R.requirements(d,price,mats,quality,extra)
	local rows={}
	local function add(t,need)
		if need<=0 then return end
		local own,label=resource(d,t)
		table.insert(rows,{id=t,label=label,own=own,need=need,missing=math.max(0,need-own)})
	end
	for t,n in ipairs(mats) do add(quality and any or t,n) end
	for t,n in ipairs(extra or {}) do add(10+t,n) end
	add(credit,C.price(d,price))
	return rows
end

function R.action(rows,has,ready,id,lock)
	if has then return "No inventário" end
	if lock then return "Exige "..lock end
	if ready then return id==0 and "Refinar" or "Fabricar" end
	local lack={}
	for _,v in ipairs(rows) do
		if v.missing>0 then table.insert(lack,v) end
	end
	if #lack==0 then return "Sem novas qualidades" end
	if #lack>1 then return "Faltam "..#lack.." recursos" end
	local item=lack[1]
	if item.id==credit then return (item.missing==1 and "Falta " or "Faltam ")..item.missing.." CR" end
	if item.id==any then return "Falta sucata  •  "..item.missing.." SC" end
	if item.id>10 then return "Falta "..item.missing.." × "..item.label end
	local label=item.missing==1 and item.label:gsub("^%u",string.lower) or ({"chapas","engrenagens","ligas de cobalto","fibras de ítrio","cristais solares"})[item.id]
	return (item.missing==1 and "Falta " or "Faltam ")..item.missing.." "..label
end

local function pair(parent,item,x,y,w,h,fs)
	local text=item.own.." / "..item.need
	local obj=L(parent,text,x,y,w,h,fs,item.missing>0 and deficit or enough,W.code)
	obj.Name="Quantidade"..item.id
end

function R.card(parent,rows,width,height)
	local step=(width-22)/2
	local top=height-110
	F(parent,12,top,width-24,1,border)
	local line=#rows>4 and 16 or 23
	for i,item in ipairs(rows) do
		local x=12+(i-1)%2*step
		local y=top+3+math.floor((i-1)/2)*line+(#rows<=2 and 11 or 0)
		icon(parent,item.id,x,y,line-1)
		pair(parent,item,x+25,y,step-29,line-1,17)
	end
end

function R.detail(parent,rows,width,height,use)
	local step=(width-26)/2
	local top=height-202
	L(parent,"Em estoque / necessário",14,top,width-28,20,16,W.dim,W.bold)
	for i,item in ipairs(rows) do
		local x=14+(i-1)%2*step
		local y=top+24+math.floor((i-1)/2)*(#rows>4 and 38 or 49)
		local size=step>=140 and 26 or 20
		icon(parent,item.id,x,y+(42-size)/2,size)
		L(parent,item.label,x+size+5,y,step-size-10,19,16,W.paper)
		pair(parent,item,x+size+5,y+18,step-size-10,24,18)
	end
	if use then
		local list={}
		for t,n in ipairs(use) do if n>0 then table.insert(list,{t,n}) end end
		if #list>0 then
			local span=math.min(60,(width-24)/#list)
			L(parent,"Consumo previsto",14,top+69,width-28,18,16,W.dim)
			for i,p in ipairs(list) do
				local x=14+(i-1)*span
				icon(parent,p[1],x,top+92,19)
				L(parent,tostring(p[2]),x+21,top+90,span-22,23,16,W.paper,W.code).Name="Consumo"..p[1]
			end
		end
	end
end
R.icon=icon
return R
