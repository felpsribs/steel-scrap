-- Pictogramas vetoriais da impressora. Uma unidade de desenho equivale a 1/24 do lado.
local W=require(script.Parent:WaitForChild("Widgets"))
local C=require(game.ReplicatedStorage:WaitForChild("Steel"):WaitForChild("Config"))
local F,L,hex=W.frame,W.label,Color3.fromHex
local R={}
local credit,any=0,6
local short={[0]="Créditos","Chapas","Engrenagens","Cobalto","Ítrio","Cristais","Sucata"}
local base,border=hex("19191C"),hex("484444")
local enough,deficit=hex("90EDB4"),hex("FF867C")
local function resource(d,t)
	if t==credit then return d.credits,"Créditos",W.hot end
	if t==any then return C.count(d),"Sucata total",W.ice end
	local r=C.Rarities[t]
	return d.scrap[t],r.item,r.color
end

local function icon(parent,t,x,y,s)
	local k=s/24
	local f=F(parent,x,y,s,s)
	f.Name="IconeRecurso"..t
	local function shape(cx,cy,w,h,color,angle,radius)
		local obj=F(f,(cx-w/2)*k,(cy-h/2)*k,w*k,h*k,hex(color),radius and math.max(1,math.round(radius*k)))
		obj.Rotation=angle or 0
		return obj
	end
	local function disc(cx,cy,size,color)
		shape(cx,cy,size,size,color,0,size)
	end
	if t==1 then
		-- Chapa de ferro oxidada com rebites e uma segunda lâmina sob a borda.
		shape(12,14,19,12,"804531",-13,2)
		shape(12,11,19,13,"D48954",-13,2)
		shape(11,6,17,2,"FFD1A4",-13)
		shape(14,13,9,3,"AB5932",-13)
		disc(6,10,3,"593333")
		disc(18,12,3,"593333")
	elseif t==2 then
		for a=0,135,45 do shape(12,12,4,22,"76D78A",a,1) end
		disc(12,12,17,"A5F0A3")
		disc(12,12,12,"42935D")
		disc(12,12,8,"171D20")
	elseif t==3 then
		-- Lingotes empilhados.
		for i=0,1 do
			local dx,dy=i*2,-7*i
			shape(11+dx,16+dy,18,7,"2776B4",10,2)
			shape(11+dx,14+dy,17,4,"63CCFF",10,1)
			shape(11+dx,13+dy,15,1.6,"C4EEFF",10)
			shape(5+dx,16+dy,3,5,"4097D7",10)
		end
	elseif t==4 then
		shape(12,12,12,16,"8547B7",0,2)
		for i=-1,1 do shape(12,12+4*i,12,2,"D9A0FF",-14) end
		shape(9,12,2,15,"EEC9FF")
		for _,cy in {4,20} do
			shape(12,cy,17,4,"673890",0,1)
			shape(12,cy-1,16,2,"C285F3",0,1)
		end
	elseif t==5 then
		shape(6,15,6,11,"DC8127",-30,1)
		shape(18,15,6,11,"FFC039",30,1)
		shape(12,12,14,14,"FFB229",45,1)
		shape(12,8,8,8,"FFE577",45)
		shape(12,14,3,12,"FFF1AD")
	elseif t==credit then
		disc(12,13,21,"A96116")
		disc(12,11,20,"FFD667")
		disc(12,11,15,"D8871D")
		shape(10,11,2.6,10,"FFF0AB",18)
		shape(15,11,2.6,10,"FFF0AB",18)
	else
		shape(9,9,13,9,"C98A61",-18,1)
		disc(16,10,11,"81D99A")
		disc(16,10,5,"18272B")
		shape(12,17,18,7,"52BCE9",7,1)
		shape(12,15,18,2,"C5EEFF",7)
	end
	return f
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
	local cw=math.floor((bw-12)/6.32)
	local named=cw>=98
	local narrow=cw<62
	local extra=named and 26 or 0
	local size=named and 28 or math.clamp(math.floor(cw*.35),17,25)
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
		local pad=named and 6 or 3
		icon(bar,t,x+pad,(bh-size)/2,size)
		local tx=x+pad+size+pad
		local tw=x+cell-tx-pad
		if named then L(bar,t==2 and tw<93 and "Engren." or short[t],tx,2,tw,18,16,W.dim) end
		L(bar,tostring(own),tx,named and 19 or 0,tw,named and bh-21 or bh,19,color,W.code).Name="Saldo"..t
	end
	return bx
end

-- Os mesmos valores alimentam cartão, ficha e aviso de falta.
function R.requirements(d,price,mats,quality)
	local rows={}
	local function add(t,need)
		if need<=0 then return end
		local own,label=resource(d,t)
		table.insert(rows,{id=t,label=label,own=own,need=need,missing=math.max(0,need-own)})
	end
	for t,n in ipairs(mats) do add(quality and any or t,n) end
	add(credit,price)
	return rows
end

function R.action(rows,has,ready,id)
	if has then return "No inventário" end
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
	for i,item in ipairs(rows) do
		local x=12+(i-1)%2*step
		local y=top+3+math.floor((i-1)/2)*23+(#rows<=2 and 11 or 0)
		icon(parent,item.id,x,y+1,20)
		pair(parent,item,x+25,y,step-29,22,17)
	end
end

function R.detail(parent,rows,width,height,use)
	local step=(width-26)/2
	local top=height-202
	L(parent,"Em estoque / necessário",14,top,width-28,20,16,W.dim,W.bold)
	for i,item in ipairs(rows) do
		local x=14+(i-1)%2*step
		local y=top+24+math.floor((i-1)/2)*49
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
