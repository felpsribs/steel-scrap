-- Painel único da expansão. Cada página só descreve linhas; o desenho, a rolagem e o foco são comuns.
-- Nenhum valor mostrado aqui decide nada: o servidor confere posição, custo e posse de novo.
local steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(steel:WaitForChild("Config"))
local X=require(steel:WaitForChild("Expansao"))
local W=require(script.Parent:WaitForChild("Widgets"))
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local F,L,B,I=W.frame,W.label,W.button,W.icon
local fx,ink,metal,ice,hot,paper,dim=W.fx,W.ink,W.steel,W.ice,W.hot,W.paper,W.dim
local hex=Color3.fromHex
local Painel={}
local scope,list,shown,pick,confirm
local Pages={}
function Painel.has(mode) return Pages[mode]~=nil end
function Painel.clear()
	if scope then scope:Destroy() Gui.SelectedObject=nil end
	scope,list,shown,confirm=nil,nil,nil,nil
end
local function percent(v) return math.floor(v*100+.5).."%" end

---------------------------------------------------------------- páginas em linhas
local function gearRow(d,kind,ctx)
	local tool=kind=="Upgrade"
	local tier=tool and C.tier(d) or d.storage
	local all=tool and C.Tools or C.Storages
	local now,item=all[tier],all[tier+1]
	if not item then return {icon=tool and "Shovel" or "Crate",title=now.name,text="Nível máximo alcançado.",status="Máximo",color=W.green} end
	local missing=C.gear(d,item)
	local text=tool and string.format("Hoje: %s. Raros e melhores: %.1f%% → %.1f%%",now.name,
		(1-(now.odds[1]+now.odds[2])/C.Mining.weights)*100,(1-(item.odds[1]+item.odds[2])/C.Mining.weights)*100)
		or "Hoje: "..now.name..". Capacidade "..now.cap.." → "..item.cap
	return {icon=tool and "Shovel" or "Crate",title=item.name,text=missing=="" and text or "Falta "..missing,color=hot,
		action={item.price.." CR",function() ctx.send(kind,tier+1) end,missing=="",tool and "MelhorarFerramenta" or "MelhorarMochila"}}
end
Pages.Vendor={title="SUCATEIRO",icon="Case",color=hot,tabs={"Vender","Melhorar"},rows=function(d,tab,ctx)
	if tab==2 then
		return {gearRow(d,"Upgrade",ctx),gearRow(d,"UpgradeStorage",ctx),
			{icon="Shovel",title="Todas as ferramentas",text="Compare chances, arco e requisitos dos dez níveis.",action={"Abrir loja",function() ctx.open("Store") end,true,"AbrirLoja"}}}
	end
	local load,total=C.load(d),0
	for t,n in d.carga do total+=C.sale(d,t,n) end
	local rows={{icon="Crate",title="Mochila   "..load.." / "..C.capacity(d),
		text=load>0 and "Vende tudo o que você está carregando." or "Vazia. Cave um monte e volte aqui.",color=hot,bar={load,C.capacity(d)},
		action={"Vender  +"..total.." CR",function() ctx.send("SellBag") end,load>0,"VenderMochila"}}}
	for t,r in C.Rarities do
		local n=d.scrap[t]
		table.insert(rows,{icon=20+t,title=r.item.."   ×"..n,text="Estoque da Oficina. Também serve para fabricar.",color=r.color,
			action={n>0 and "Vender  +"..C.sale(d,t,n).." CR" or "Sem estoque",function() ctx.send("Sell",t) end,n>0,"VenderEstoque"..t}})
	end
	return rows
end}
Pages.Depot={title="TRANSPORTADOR",icon="Crate",color=ice,tabs={},rows=function(d,_,ctx)
	local load=C.load(d)
	local rows={{icon="Crate",title="Mochila   "..load.." / "..C.capacity(d),color=ice,bar={load,C.capacity(d)},
		text="Envia a carga ao estoque permanente da Oficina.",
		action={"Guardar carga",function() ctx.send("Deposit") end,load>0,"GuardarCarga"}},gearRow(d,"UpgradeStorage",ctx)}
	for i,m in C.Materials do
		table.insert(rows,{icon="Core",title=m.name.."   ×"..d.materials[i],color=m.color,
			text="Exclusivo: "..X.Regions[m.region].name..". Vai direto ao estoque."})
	end
	return rows
end}
Pages.Map={title="TRANSPORTE",icon="Gear",color=ice,tabs={},rows=function(d,_,ctx)
	local rows={}
	local function add(id,name,text,color)
		local ok,why=X.canEnter(d,id)
		local here=ctx.zone==id
		table.insert(rows,{icon=id=="Shop" and "Forge" or "Shovel",title=name,text=ok and text or why,color=here and W.green or ok and color or dim,
			action={here and "Você está aqui" or ok and "Viajar" or "Bloqueada",function() ctx.send("Travel",id) end,ok and not here,"Viajar"..id}})
	end
	for _,id in X.RegionOrder do
		local r=X.Regions[id]
		local material=r.material and "  •  "..C.Materials[r.material].name or ""
		add(id,r.name,"Níveis "..r.range.."  •  XP ×"..tostring(r.xp):gsub("%.",",")..material.."  •  "..C.Circuit[r.league].name,hot)
	end
	add("Shop","Oficina","Fabricação, montagem, bots e núcleos. A carga é guardada ao chegar.",ice)
	return rows
end}
local function missionRow(d,m,ctx)
	local have,goal,ready,done=X.progress(d,m)
	local open=X.missionOpen(d,m)
	local locked=not open and not done
	return {icon=done and "Cup" or "Belt",title=m.title..(m.rep and "  ↻" or ""),text=m.text.."   "..X.rewardText(m.reward),
		color=done and W.green or ready and open and hot or locked and dim or ice,bar=not done and not locked and {have,goal} or nil,
		status=done and "Concluída" or locked and "Bloqueada" or not ready and have.." / "..goal or nil,
		action=ready and open and {"Resgatar",function() ctx.send("Claim",m.id) end,true,"Resgatar_"..m.id} or nil}
end
Pages.Missions={title="MISSÕES",icon="Belt",color=hot,tabs={"Principal","Secundárias","Conquistas"},rows=function(d,tab,ctx)
	local rows={}
	if tab==1 then
		local now=X.current(d)
		if now then table.insert(rows,missionRow(d,now,ctx)) end
		for i=#X.Main,1,-1 do
			local m=X.Main[i]
			if m~=now and now and i==now.main+1 then table.insert(rows,2,missionRow(d,m,ctx)) end
		end
		for i=(now and now.main or #X.Main+1)-1,1,-1 do table.insert(rows,missionRow(d,X.Main[i],ctx)) end
	elseif tab==2 then
		-- Prontas primeiro, depois as abertas, por fim as bloqueadas.
		local sorted={}
		for i,m in X.Side do
			local _,_,ready,done=X.progress(d,m)
			local open=X.missionOpen(d,m)
			table.insert(sorted,{(done and 3000 or not open and 2000 or ready and 0 or 1000)+i,m})
		end
		table.sort(sorted,function(a,b) return a[1]<b[1] end)
		for _,item in sorted do table.insert(rows,missionRow(d,item[2],ctx)) end
	else
		for i,l in C.Circuit do
			local won=0
			for f=l.first,l.last do if d.firsts[f] then won+=1 end end
			table.insert(rows,{icon="Cup",title=l.belt,text=l.name.."  •  "..won.." de "..(l.last-l.first+1).." rivais vencidos",
				color=C.champion(d,i) and hex(l.color) or dim,status=C.champion(d,i) and "Conquistado" or "Em disputa",bar={won,l.last-l.first+1}})
		end
		for _,row in {{"Relíquias encontradas",d.relics,"Shovel"},{"Caixas da Carga Perdida",d.counts.cargo or 0,"Crate"},
			{"Colossos derrubados",d.counts.boss or 0,"Fist"},{"Escavações certeiras",d.counts.hit or 0,"Shovel"}} do
			table.insert(rows,{icon=row[3],title=row[1],text="Contagem da carreira.",status=tostring(row[2]),color=ice})
		end
	end
	return rows
end}
Pages.Cores={title="NÚCLEOS",icon="Core",color=hex("CB85FF"),tabs={},rows=function(d,_,ctx)
	local rows={}
	for _,id in C.Catalog.Core do
		local core,item=C.Cores[id],C.Models[id]
		local level,xp,need=C.mastery(d,id)
		local owns,used=C.owns(d,"Core",id),C.model(d,"Core")==id
		local next
		for i=level+1,10 do if C.Mastery.unlock[i] then next="Nível "..i..": "..C.Mastery.unlock[i] break end end
		local missing=item and C.missing(d,item) or ""
		table.insert(rows,{icon="Core",title=core.name.."   maestria "..level,color=hex(core.color),bar={xp,need or xp},
			text=(item and item.effect or "Equilibrado. Suprema de dano puro.").."  "..(next or "Maestria completa."),
			status=used and "Em uso" or nil,
			action=not used and (owns and {"Montar",function() ctx.guide(2) end,true,"MontarNucleo"..id}
				or {missing=="" and "Fabricar" or "Ver custo",function() ctx.guide(1) end,true,"FabricarNucleo"..id}) or nil})
	end
	return rows
end}
Pages.Gen={title="ASCENSÃO",icon="Gear",color=hex("FF6EDC"),tabs={},rows=function(d,_,ctx)
	local a=X.Ascension
	local ok,why=X.canAscend(d)
	return {
		{icon="Cup",title=a.names[d.gen].."   nível "..d.level,color=hot,text="Cada geração soma "..percent(a.xp).." de XP e "..percent(a.amount).." de coleta, para sempre.",
			bar={d.level,a.level},status=d.gen.." / "..a.max},
		{icon="Helmet",title="Você mantém",color=W.green,text="Robôs, peças, núcleos, maestria, bots, cinturões, troféus e pontos do PvP."},
		{icon="Crate",title="Você recomeça",color=W.red,text="Nível, créditos, sucata, materiais, ferramenta, mochila e viagens abertas."},
		{icon="Gear",title=confirm and "Tem certeza? Não dá para desfazer." or "Ascender",color=ok and hot or dim,
			text=ok and "Toque duas vezes para confirmar." or why or "",
			action={confirm and "Confirmar" or "Ascender",function()
				if confirm then confirm=nil ctx.send("Ascend",true) ctx.close() else confirm=true ctx.redraw() end
			end,ok,"Ascender"}},
	}
end}
Pages.Boss={title="COLOSSO DE SUCATA",icon="Fist",color=W.red,tabs={},rows=function(d,_,ctx)
	local b,r=d.boss,C.Boss.reward
	return {
		{icon="Fist",title=b and "Vida do Colosso   "..math.ceil(b.hp).." / "..b.max or "O Colosso foi embora",color=W.red,bar=b and {b.hp,b.max} or nil,
			text="Todos os pilotos do servidor somam dano. Cada um luta em seu próprio ringue.",
			action=b and {"Enfrentar",function() ctx.send("Fight","Boss") ctx.close() end,true,"EnfrentarChefe"} or nil},
		{icon="Cup",title="Prêmio por participação",color=hot,text="+"..r.credits.." CR   +"..r.xp.." XP   +"..r.scrap.." sucata épica. Entregue quando a vida chegar a zero."},
	}
end}
Pages.Demo={title="DEMONSTRAÇÃO",icon="Camera",color=hex("FF6EDC"),tabs={},rows=function(d,_,ctx)
	local rows={}
	for _,a in X.DemoActions do
		if (a.id=="Enter")==(d.demo==true) then continue end
		if not d.demo and a.id~="Enter" then continue end
		table.insert(rows,{icon="Gear",title=a.name,text=a.text,color=a.id=="Exit" and W.red or ice,
			action={a.id=="Enter" and "Entrar" or a.id=="Exit" and "Sair" or "Aplicar",function() ctx.send("Demo",a.id) end,true,"Demo"..a.id}})
	end
	return rows
end}

---------------------------------------------------------------- bots
local function ordered(d)
	local ids={}
	for id in d.pets do table.insert(ids,id) end
	table.sort(ids,function(a,b)
		local x,y=table.find(d.petOn,a) and 1 or 0,table.find(d.petOn,b) and 1 or 0
		if x~=y then return x>y end
		local r,s=X.Pets[d.pets[a].m].rarity,X.Pets[d.pets[b].m].rarity
		if r~=s then return r>s end
		return tonumber(a)<tonumber(b)
	end)
	return ids
end
local function summary(pet)
	local out={}
	for _,stat in {"amount","double","capacity","luck","relic","sell","craft","walk","window","xp","material"} do
		local v=X.petBonus(pet)[stat]
		if v then table.insert(out,X.percent(stat,v)) end
	end
	return table.concat(out,"  •  ")
end
local mks={"MK-I","MK-II","MK-III"}
local function tree(p,d,w,h,tap,ctx)
	local pet=pick and d.pets[pick]
	if not pet then
		L(p,"Escolha um bot na aba Coleção.",0,h/2-20,w,40,22,dim,W.bold,true)
		return
	end
	local info=X.Pets[pet.m]
	local level=X.petLevel(pet.xp)
	local free,all=X.petPoints(pet)
	local color=hex(info.color)
	L(p,info.name.."   "..mks[X.mk(level)].."   nível "..level,0,0,w*.6,26,21,paper,W.black)
	L(p,"Pontos "..free.." / "..all,w*.62,0,w*.38,26,20,free>0 and hot or dim,W.code,true).Name="PontosBot"
	-- Três caminhos, o mestre e uma coluna de ações. Em telas baixas o resumo cede lugar aos nós.
	local top=h>=300 and 48 or 26
	if h>=300 then L(p,summary(pet),0,25,w,20,16,dim,W.bold) end
	local focus
	local col=math.floor(w/5)
	local rowH=math.floor((h-top-20)/3)
	for i=1,10 do
		local node=X.node(pet.m,i)
		local has=X.has(pet,i)
		local can,why=X.canLearn(pet,i)
		local cx=i==10 and 3*col or (node.path-1)*col
		local cy=top+20+(i==10 and rowH or (node.tier-1)*rowH)
		if i<10 and node.tier==1 then L(p,X.pathName(pet.m,node.path),cx,top,col-8,20,16,color,W.black,true) end
		if i==10 then L(p,"Mestre",cx,top+rowH-2,col-8,20,16,hot,W.black,true) end
		local b=B(p,"",cx,cy,col-8,rowH-6,has and color or can and hot or metal,function()
			if can then ctx.send("PetNode",pick,i) elseif not has then ctx.say(why) end
		end)
		b.Name="No"..i
		local tone=(has or can) and ink or dim
		L(b,node.name,12,3,col-32,math.floor((rowH-8)*.5),16,tone,W.black,true)
		L(b,has and "Ativo  "..percent(node.value) or "+"..percent(node.value).." "..X.Stats[node.stat].name:gsub("chance de ","").."  "..node.cost.."p",14,math.floor((rowH-8)*.5),col-36,math.floor((rowH-8)*.46),16,tone,W.bold,true)
		if can and not focus then focus=b fx.live(b,paper) end
	end
	local on=table.find(d.petOn,pick)~=nil
	local ax=4*col
	local function act(i,name,txt,color,fn)
		local b=B(p,txt,ax,top+20+(i-1)*rowH,col,rowH-6,color,fn)
		b.Name=name
	end
	act(1,"EquiparBot",on and "Guardar" or "Levar",on and metal or ice,function() ctx.send("PetEquip",pick) end)
	act(2,"ResetarArvore","Zerar  "..X.PetReset.price.." CR",metal,function() ctx.send("PetReset",pick) end)
	act(3,"ReciclarBot",confirm and "Confirmar" or "Reciclar +"..X.PetRecycle[info.rarity],confirm and W.red or metal,function()
		if confirm then confirm=nil ctx.send("PetRecycle",pick) ctx.choose(1) else confirm=true ctx.redraw() end
	end)
	return focus
end
Pages.Bots={title="BOTS",icon="Gear",color=W.green,tabs={"Coleção","Árvore","Obter"},rows=function(d,tab,ctx)
	local rows={}
	if tab==1 then
		for _,id in ordered(d) do
			local pet=d.pets[id]
			local info=X.Pets[pet.m]
			local level,xp,need=X.petLevel(pet.xp)
			local free=X.petPoints(pet)
			local on=table.find(d.petOn,id)~=nil
			table.insert(rows,{icon="Gear",title=info.name.."   "..mks[X.mk(level)].."   nv "..level..(free>0 and "   ● "..free.." pt" or ""),
				text=info.class.."  •  "..summary(pet),color=X.PetRarities[info.rarity].color,bar={xp,need or xp},
				tap=function() pick=id ctx.choose(2) end,tapName="Bot"..id,
				action={on and "Guardar" or "Levar",function() ctx.send("PetEquip",id) end,true,"Equipar"..id}})
		end
		if #rows==0 then table.insert(rows,{icon="Gear",title="Nenhum bot ainda",color=hot,text="Vença Caldeira para ganhar Pazinha, ou monte um bot na aba Obter.",
			action={"Obter",function() ctx.choose(3) end,true,"IrObter"}}) end
	else
		local cost=X.Capsule
		local odds,sum={},0
		for _,r in X.PetRarities do sum+=r.odds end
		for _,r in X.PetRarities do table.insert(odds,r.name.." "..percent(r.odds/sum)) end
		table.insert(rows,{icon="Core",title="Cápsula   garantia em "..(cost.pity-d.pity),color=hot,
			text=table.concat(odds,"  •  ")..".  Só créditos do jogo.",
			action={d.capsules>0 and "Abrir grátis  ×"..d.capsules or cost.price.." CR",function() ctx.send("PetCapsule") end,d.capsules>0 or d.credits>=cost.price,"AbrirCapsula"}})
		for _,id in X.PetOrder do
			local info=X.Pets[id]
			local missing=C.missing(d,info.craft)
			local base={m=id,xp=0,nodes={}}
			table.insert(rows,{icon="Forge",title=info.name.."   "..X.PetRarities[info.rarity].name,color=X.PetRarities[info.rarity].color,
				text=info.class.."  •  "..summary(base).."  •  "..(missing=="" and "Montagem garantida" or "Falta "..missing),
				action={C.price(d,info.craft.price).." CR",function() ctx.send("PetCraft",id) end,missing=="","Montar"..id}})
		end
	end
	return rows
end,draw={[2]=tree}}

---------------------------------------------------------------- menu Mais
local function hub(p,d,w,h,ctx)
	local tiles={{"Bots","Gear","Bots"},{"Cores","Core","Núcleos"},{"Ranking","Cup","Ranking"},{"Gen","Fist","Ascensão"},{"Settings","Gear","Ajustes"}}
	if d.demoAllowed then table.insert(tiles,{"Demo","Camera","Demonstração"}) end
	local cw,ch=math.floor(w/3),math.floor(h/2)
	local focus
	for i,t in tiles do
		local b=B(p,"",(i-1)%3*cw,math.floor((i-1)/3)*ch,cw-10,ch-10,metal,function() ctx.open(t[1]) end)
		b.Name=t[3]
		local side=ch-46
		I(b,t[2],math.floor((cw-10-side)/2),2,side)
		L(b,t[3],4,ch-42,cw-18,26,19,paper,W.black,true)
		focus=focus or b
	end
	return focus
end
Pages.More={title="MAIS",icon="Gear",color=ice,tabs={},all=hub}

---------------------------------------------------------------- desenho comum
local function drawRows(p,rows,w,h,tap)
	local step=math.max(66,tap+14)
	list=W.make("ScrollingFrame",p,{Name="ListaPainel",BackgroundTransparency=1,BorderSizePixel=0,
		Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(w,h),CanvasSize=UDim2.fromOffset(0,#rows*step),
		ScrollBarImageColor3=ice,ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y,
		ElasticBehavior=Enum.ElasticBehavior.Never})
	local focus
	for i,row in rows do
		local color=row.color or ice
		local card=F(list,0,(i-1)*step,w-10,step-6,metal,7)
		card.Name="Linha"..i
		F(card,0,6,4,step-18,color,2)
		local side=step-18
		I(card,row.icon,8,5,side)
		local x=side+18
		local endW=(row.action or row.status) and math.floor(w*.25) or 0
		local span=w-10-endW-x-14
		local half=math.floor((step-6)*(row.bar and .40 or .46))
		L(card,row.title,x,2,span,half,20,paper,W.black)
		L(card,row.text,x,half+1,span,row.bar and step-half-19 or step-half-10,16,dim,W.bold).TextWrapped=true
		if row.bar then
			local ratio=math.clamp(row.bar[1]/math.max(1,row.bar[2]),0,1)
			F(card,x,step-14,span,4,ink,2)
			if ratio>0 then F(card,x,step-14,math.max(4,span*ratio),4,color,2) end
		end
		if row.tap then W.hit(card,row.tap,0,0,w-10-endW-8,step-6).Name=row.tapName end
		if row.action then
			local label,fn,enabled,name=table.unpack(row.action)
			local b=B(card,label,w-10-endW-6,math.floor((step-6-tap)/2),endW,tap,enabled and hot or ink,function() if enabled then fn() end end,not enabled and dim or nil)
			b.Name,b.Active,b.Selectable=name,enabled and true or false,enabled and true or false
			if enabled and not focus then focus=b end
		elseif row.status then
			L(card,row.status,w-10-endW-6,2,endW,step-12,17,color,W.code,true)
		end
	end
	return focus
end

function Painel.draw(gui,d,mode,tab,ctx)
	local size=gui.AbsoluteSize
	if size.X<120 or size.Y<120 then return end
	local page=Pages[mode]
	local width=740
	local scale=math.min((size.X-20)/width,math.clamp((size.Y-20)/420,.8,1.18))
	local tap=math.max(48,math.ceil(44/scale))
	local header=tap+20
	local height=math.min(math.floor((size.Y-16)/scale),mode=="More" and 340 or 430)
	local id=mode..tab
	local keep=shown==id and list and list.CanvasPosition.Y or 0
	local entering,switched=not scope,shown~=id
	if switched then confirm=nil end
	if scope then scope:Destroy() end
	shown,list=id,nil
	scope=W.hit(gui,ctx.close)
	scope.Name,scope.ZIndex,scope.Selectable="Painel"..mode,3,false
	scope:SetAttribute("KitRole","panel")
	local panel=F(scope,0,0,width,height,ink,8)
	panel.AnchorPoint,panel.Position,panel.Active=Vector2.new(.5,.5),UDim2.fromScale(.5,.5),true
	W.make("UIScale",panel,{Scale=scale})
	W.plate(panel,page.color)
	W.screenPrint(panel,6,4,width-12,header-7,W.blue,.35)
	I(panel,page.icon,9,7,header-15)
	local tabs=page.tabs
	L(panel,page.title,header,7,#tabs>0 and 128 or 330,tap+4,25,paper,W.title)
	local focus
	-- O saldo acompanha as páginas que gastam créditos.
	local right=width-98
	if #tabs<3 then
		L(panel,d.credits.." CR",right-150,9,138,tap,20,hot,W.code,true).Name="SaldoPainel"
		right-=150
	end
	local first=header+134
	local step=#tabs>0 and math.min(150,math.floor((right-first)/#tabs)) or 0
	for i,name in tabs do
		local b=B(panel,name,first+(i-1)*step,9,step-6,tap,tab==i and page.color or metal,function() ctx.choose(i) end,tab==i and ink or nil)
		b.Name=mode.."Tab"..i
		if tab==i then focus=b fx.live(b,paper) end
	end
	B(panel,"Sair",width-98,9,86,tap,W.red,ctx.close).Name="FecharPainel"
	F(panel,16,header-1,width-32,1,W.edge)
	local w,h=width-36,height-header-20
	local p=F(panel,18,header+8,w,h)
	if page.all then focus=page.all(p,d,w,h,ctx) or focus
	elseif page.draw and page.draw[tab] then focus=page.draw[tab](p,d,w,h,tap,ctx) or focus
	else focus=drawRows(p,page.rows(d,tab,ctx),w,h,tap) or focus end
	if list then list.CanvasPosition=Vector2.new(0,keep) end
	if entering then fx.dock(panel,page.color) end
	if switched then fx.slide(p,entering and 0 or 35,entering and 24 or 0,.03) end
	if Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=focus end
end
return Painel
