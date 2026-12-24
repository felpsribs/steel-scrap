--!nonstrict
-- Steel Scrap | Regiões da expansão. Cada uma é construída uma única vez, quando alguém viaja até ela.
-- As peças grandes reaproveitam as malhas publicadas do Ferro Velho (mesmo MeshId, sem EditableMesh nova).
-- O resto é geometria simples e fica marcado com o atributo Provisorio.
--
-- API
--   Regioes.build(id) -> {folder,spawn,ground,center,nodes,stations,layout}   layout é o opts de MineLayout.new
--   Regioes.npc(pai,cf,info)       boneco com nome e fala; devolve o tronco (parte da estação) e a etiqueta de fala
--   Regioes.terminal(pai,cf,cor)   totem do transporte
--   Regioes.quadro(pai,cf,titulo,cor), Regioes.deposito(pai,cf,cor), Regioes.bancada(pai,cf,cor)
--   Regioes.malha(peca,altura)     cópia de uma malha do Ferro Velho, ou nil
local X=require(game.ReplicatedStorage.Steel.Expansao)
local R={}
local V,F,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local M=Enum.Material
local metal,plate,neon,concrete,brick,glass,fabric,smooth,wood=M.Metal,M.DiamondPlate,M.Neon,M.Concrete,M.Brick,M.Glass,M.Fabric,M.SmoothPlastic,M.Wood
local dark,iron,steel,white=rgb(24,28,34),rgb(58,64,70),rgb(142,150,152),rgb(236,240,238)
local function A(x,y,z) return CFrame.Angles(math.rad(x),math.rad(y),math.rad(z)) end

-- Construtor preso a uma pasta e a uma origem. Só recebe colisão o que for pedido.
local function kit(parent,base)
	local k={parent=parent,base=base}
	function k.box(name,cf,w,h,d,color,material,solid,class)
		local p=Instance.new(class or "Part")
		p.Name,p.Size=name,V(w,h,d)
		p.CFrame=k.base*cf
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,solid==true,false,solid==true
		p.Color,p.Material=color,material or metal
		p.CastShadow=material~=neon and p.Size.Magnitude>5
		if not class then p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth end
		p.Parent=k.parent
		return p
	end
	-- Cilindro em pé: h é a altura, d o diâmetro.
	function k.rod(name,cf,h,d,color,material,solid)
		local p=k.box(name,cf*A(0,0,90),h,d,d,color,material,solid)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	function k.ball(name,cf,d,color,material)
		local p=k.box(name,cf,d,d,d,color,material)
		p.Shape=Enum.PartType.Ball
		return p
	end
	function k.mesh(id,cf,height,solid)
		local p=R.malha(id,height)
		if not p then return k.box(id,cf,height*.8,height,height*.8,iron,plate,solid) end
		p.CFrame=k.base*cf
		p.CanCollide,p.CanQuery=solid==true,solid==true
		p.Parent=k.parent
		return p
	end
	function k.light(p,color,range,power)
		local l=Instance.new("PointLight")
		l.Color,l.Range,l.Brightness,l.Parent=color,range,power or 1.2,p
		return p
	end
	function k.fx(p,kind) p:SetAttribute("YardFX",kind) return p end
	function k.blink(p,period,phase) p:SetAttribute("Pisca",period) p:SetAttribute("Fase",phase or 0) return p end
	-- Texto na face da frente (−Z local). Duas faces quando back for verdadeiro.
	function k.sign(cf,w,h,text,color,back,ground)
		local p=k.box("Placa",cf,w,h,.3,ground or dark,metal)
		for _,face in back and {Enum.NormalId.Front,Enum.NormalId.Back} or {Enum.NormalId.Front} do
			local gui=Instance.new("SurfaceGui")
			gui.Face,gui.CanvasSize,gui.LightInfluence=face,Vector2.new(w*40,h*40),0
			local t=Instance.new("TextLabel")
			t.BackgroundTransparency,t.Size,t.Position=1,UDim2.fromScale(.92,.84),UDim2.fromScale(.04,.08)
			t.Font,t.TextScaled,t.TextColor3,t.Text=Enum.Font.GothamBlack,true,color,text
			t.Parent,gui.Parent=gui,p
		end
		return p
	end
	function k.at(cf,fn)
		local old=k.base
		k.base=old*cf
		fn()
		k.base=old
	end
	function k.group(name,fn)
		local old=k.parent
		local m=Instance.new("Model")
		m.Name=name
		m:SetAttribute("Provisorio",true)
		m.Parent=old
		k.parent=m
		fn(m)
		k.parent=old
		return m
	end
	return k
end
R.kit=kit

local originals={}
function R.malha(id,height)
	local src=originals[id]
	if not src or not src.Parent then
		src=nil
		local world=workspace:FindFirstChild("SteelWorld")
		local yard=world and world:FindFirstChild("Yard")
		if yard then
			for _,p in yard:GetDescendants() do
				if p:IsA("MeshPart") and p:GetAttribute("PecaDoca")==id then src=p break end
			end
		end
		originals[id]=src
	end
	if not src then return end
	local p=src:Clone()
	p:ClearAllChildren()
	for key in p:GetAttributes() do p:SetAttribute(key,nil) end
	p.Name=id
	p.Size=src.Size*(height/src.Size.Y)
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
	p.CastShadow=height>5
	return p
end

------------------------------------------------------------------ Estações
local function billboard(part,width,height,offset,distance)
	local gui=Instance.new("BillboardGui")
	gui.Size,gui.StudsOffsetWorldSpace=UDim2.fromScale(width,height),V(0,offset,0)
	gui.MaxDistance,gui.LightInfluence,gui.AlwaysOnTop=distance,0,false
	gui.Parent=part
	return gui
end
local function text(gui,name,y,h,value,color,font)
	local t=Instance.new("TextLabel")
	t.Name,t.BackgroundTransparency=name,1
	t.Position,t.Size=UDim2.fromScale(0,y),UDim2.fromScale(1,h)
	t.Font,t.TextScaled,t.TextColor3,t.Text=font or Enum.Font.GothamBold,true,color,value
	t.TextStrokeColor3,t.TextStrokeTransparency=rgb(10,13,17),.25
	t.Parent=gui
	return t
end
local function label(part,title,role,color,offset)
	local gui=billboard(part,5.2,1.35,offset-.35,70)
	gui.Name="Etiqueta"
	text(gui,"Nome",0,.58,title,white,Enum.Font.GothamBlack)
	text(gui,"Funcao",.58,.42,role,color)
	return gui
end
R.etiqueta=label

-- cf é o ponto do chão. O boneco olha para −Z local.
function R.npc(parent,cf,info)
	local k=kit(parent,cf)
	local torso,speech
	k.group("NPC "..info.name,function(m)
		m:SetAttribute("NPC",info.name)
		local skin,shirt,pants=info.skin or rgb(204,150,112),info.shirt or iron,info.pants or dark
		k.rod("Base",F(0,.06,0),.12,3.6,info.accent,neon)
		for _,s in {-1,1} do
			k.box("Perna",F(s*.5,1.12,0),.94,2,.96,pants,fabric)
			k.box("Braço",F(s*1.5,3.12,s==1 and -.28 or 0)*A(s==1 and 24 or 0,0,s*3),.94,2,.94,shirt,fabric)
			k.ball("Mão",F(s*1.54,2.02,s==1 and -.72 or 0),.8,skin,smooth)
		end
		torso=k.box("Tronco",F(0,3.12,0),2,2,1,shirt,fabric,true)
		k.box("Avental",F(0,2.8,-.53),1.5,1.5,.1,info.accent,fabric)
		local head=k.box("Cabeça",F(0,4.72,0),1.2,1.2,1.2,skin,smooth)
		local face=Instance.new("Decal")
		face.Face,face.Texture,face.Parent=Enum.NormalId.Front,"rbxasset://textures/face.png",head
		k.box("Chapéu",F(0,5.46,0),1.4,.36,1.4,info.hat or info.accent,fabric)
		k.box("Aba",F(0,5.32,-.82),1.3,.12,.7,info.hat or info.accent,fabric)
		label(torso,info.name,info.role,info.accent,4.3)
		local talk=billboard(torso,9.5,1.7,6.1,45)
		talk.Name,talk.Enabled="Fala",false
		speech=text(talk,"Texto",0,1,"",rgb(255,238,196))
		speech.TextWrapped=true
	end)
	return torso,speech
end

function R.terminal(parent,cf,color)
	local k=kit(parent,cf)
	local core
	k.group("Terminal",function()
		k.rod("Base",F(0,.2,0),.4,4.2,dark,plate)
		k.rod("Anel",F(0,.44,0),.1,3.5,color,neon)
		core=k.box("Totem",F(0,3,0),2.2,5.4,1.2,iron,plate,true)
		k.sign(F(0,3.9,-.68)*A(-6,0,0),1.9,1.7,"MAPA",color)
		k.box("Teclado",F(0,2.5,-.85)*A(28,0,0),1.7,.14,.8,steel)
		k.box("Antena",F(.8,6.6,0),.12,1.8,.12,steel)
		k.blink(k.ball("Luz",F(.8,7.5,0),.36,color,neon),1.2)
		label(core,"Transporte","Viajar entre regiões",color,4.6)
	end)
	return core
end
function R.quadro(parent,cf,title,color)
	local k=kit(parent,cf)
	local board
	k.group("Quadro",function()
		for _,s in {-1,1} do k.box("Poste",F(s*1.9,2.4,0),.3,4.8,.3,iron) end
		board=k.box("Painel",F(0,3.4,0),4.2,2.6,.3,rgb(92,68,46),wood,true)
		for i=0,3 do k.box("Folha",F(-1.2+(i%2)*1.5+(i>1 and .5 or 0),i>1 and 2.8 or 3.9,-.2)*A(0,0,i*5-7),.9,.9,.05,rgb(232,222,190),smooth) end
		k.box("Luz",F(0,4.86,-.1),4.2,.14,.3,color,neon)
		label(board,title,"Missões da região",color,2.8)
	end)
	return board
end
function R.deposito(parent,cf,color)
	local k=kit(parent,cf)
	local core
	k.group("Deposito",function()
		core=k.box("Caçamba",F(0,1.5,0),4.4,2.6,2.8,iron,plate,true)
		k.box("Tampa",F(0,2.95,.7)*A(-32,0,0),4.5,.2,2.6,color,metal)
		for _,s in {-1,1} do k.box("Faixa",F(s*1.5,1.5,-1.44),.3,2.5,.08,color,neon) end
		k.mesh("Motor",F(0,2.9,-.4)*A(0,40,20),1.5)
		label(core,"Depósito","Guardar carga no estoque",color,3.6)
	end)
	return core
end
-- Estação de Bots da Oficina: mesa baixa, dois braços e um bot em miniatura.
function R.bancada(parent,cf,color)
	local k=kit(parent,cf)
	local core
	k.group("EstacaoBots",function()
		core=k.box("Mesa",F(0,1.4,0),6,.5,3,iron,plate,true)
		for _,s in {-1,1} do
			k.box("Pé",F(s*2.5,.6,0),.5,1.2,2.4,dark)
			k.box("Braço",F(s*2.3,2.8,.8)*A(0,0,s*22),.3,2.8,.3,steel)
			k.box("Pinça",F(s*1.5,4.1,.6)*A(0,0,s*70),.24,1.4,.24,color,neon)
		end
		k.rod("Berço",F(0,1.72,0),.16,2.2,color,neon)
		k.ball("Bot",F(0,2.7,0),1.5,white,smooth)
		k.box("Visor",F(0,2.8,-.62),1,.4,.4,dark,glass)
		k.ball("Olho",F(0,2.8,-.78),.26,color,neon)
		k.sign(F(0,5.4,.9),4.6,1,"BOTS",color,true)
		label(core,"Estação de Bots","Criar, equipar e evoluir",color,5.4)
	end)
	return core
end

------------------------------------------------------------------ Cenários
local W,D=180,170 -- piso útil de cada região
local BACK=9 -- recuo do muro atrás da chegada: a câmera nasce 15 studs atrás do jogador
local themes={}

themes.Fabrica={accent=rgb(255,142,60),floor=rgb(92,84,76),material=concrete,npc={shirt=rgb(170,86,40),pants=rgb(54,60,72)},boss={shirt=rgb(44,58,82)},
 build=function(k)
	local rust,amber,yellow=rgb(128,72,46),rgb(255,166,72),rgb(236,184,52)
	for i,w in {{0,-D/2,W,0},{0,D/2+BACK,W,180},{-W/2,0,D,90},{W/2,0,D,-90}} do
		k.at(F(w[1],0,w[2])*A(0,w[4],0),function()
			k.box("Parede",F(0,11,-1.5),w[3]+6,22,3,rgb(110,62,48),brick,true)
			k.box("Rodapé",F(0,1.2,.2),w[3],2.4,.5,iron,concrete)
			if i~=2 then
				for j=-2,2 do
					local pane=k.box("Janela",F(j*w[3]/5.6,13,.15),w[3]/9,7,.3,(j+i)%3==0 and rgb(70,82,92) or amber,(j+i)%3==0 and glass or neon)
					pane.Transparency=.25
				end
			end
		end)
	end
	for i=-2,2 do k.box("Telhado",F(i*36,25,-D/2-10)*A(0,90,0),18,9,34,rgb(74,66,62),metal,false,"WedgePart") end
	for i,x in {-52,8,58} do
		local h=54+i*7
		k.rod("Chaminé",F(x,h/2,-D/2-26),h,9,rgb(120,70,54),brick)
		k.rod("Cinta",F(x,h*.72,-D/2-26),1.2,9.7,iron)
		k.fx(k.rod("Boca",F(x,h,-D/2-26),1.6,9.8,dark),"Stack")
	end
	-- Esteiras paradas nas laterais, ainda com carga.
	for _,s in {-1,1} do
		k.at(F(s*66,0,-22),function()
			k.box("Esteira",F(0,1.5,0),7,2.2,58,iron,plate,true)
			k.box("Correia",F(0,2.72,0),5.6,.24,58,dark,fabric)
			for _,e in {-1,1} do
				k.box("Guia",F(e*3.2,3,0),.4,.7,58,yellow)
				k.rod("Rolo",F(0,1.7,e*29)*A(0,0,90),5.6,2.4,steel)
			end
			for j,id in {"Motor","Torax","Estrutura","Braco"} do
				k.mesh(id,F(0,4.3,j*13-33)*A(j*14,j*70,0),3.8)
			end
		end)
	end
	for i=-1,1 do
		k.at(F(i*38,0,-70),function()
			k.group("Prensa",function()
				k.box("Base",F(0,1.4,0),16,2.8,11,iron,plate,true)
				for _,s in {-1,1} do
					k.box("Coluna",F(s*6.6,9,0),2.2,14,5,rust,metal,true)
					k.box("Alerta",F(s*6.6,4.6,-2.6),2.3,1.4,.2,yellow,neon)
				end
				k.box("Cabeçote",F(0,16.4,0),17,3.4,8,rust,plate)
				k.rod("Pistão",F(0,11.6,0),7,2.8,steel)
				k.box("Martelo",F(0,7.6,0),9,2,6.6,dark,plate)
				k.fx(k.box("Sinal",F(0,16.4,-4.1),2,.7,.2,amber,neon),"Live")
				k.mesh("Cranio",F(0,4.4,-.4)*A(0,i*40+180,0),3.4)
			end)
		end)
	end
	-- Ponte rolante com um motor suspenso.
	for _,s in {-1,1} do
		for _,z in {-46,-26} do k.box("Pilar",F(s*50,11,z),1.8,22,1.8,yellow,metal,true) end
		k.box("Trilho",F(s*50,22.6,-36),2.4,1.4,24,iron)
	end
	k.box("Ponte",F(0,24,-36),104,2.2,3,yellow)
	k.box("Carro",F(-12,22.4,-36),5,1.6,5,dark)
	k.box("Cabo",F(-12,18,-36),.3,8,.3,dark)
	k.mesh("Motor",F(-12,11.5,-36)*A(8,30,0),7)
	for i=0,2 do
		k.rod("Tanque",F(-80,8,34+i*13),16,10,i==1 and rust or steel,metal,true)
		k.rod("Aro",F(-80,12,34+i*13),.8,10.5,iron)
	end
	for i,p in {{-78,-66},{78,-68},{46,-60},{80,34},{-58,18},{74,52}} do
		k.fx(k.rod("Válvula",F(p[1],1.2,p[2]),2.4,1.3,yellow),i%2==0 and "Steam" or "Drip")
	end
	for i,p in {{-44,66,"Motor",6},{52,62,"Estrutura",7},{80,14,"Torax",8},{-82,-44,"Cranio",7},{30,-52,"Mao",5},{-28,-56,"Braco",8}} do
		k.mesh(p[3],F(p[1],p[4]*.32,p[2])*A(18,i*57,24),p[4],true)
	end
	for _,x in {-26,26} do
		k.box("Faixa",F(x,.05,-4),.7,.1,120,yellow,smooth)
		for j=0,2 do k.box("Marca",F(x,.06,40-j*34)*A(0,45,0),3,.1,3,yellow,smooth) end
	end
	for i,p in {{-40,30},{40,30},{-34,-22},{34,-22}} do
		k.rod("Haste",F(p[1],7,p[2]),14,.6,iron)
		local lamp=k.fx(k.box("Lâmpada",F(p[1],14.2,p[2]),2.6,.6,2.6,amber,neon),i>2 and "Lamp" or "Live")
		k.light(lamp,amber,34,1.5)
	end
	k.sign(F(0,18,-D/2+.6)*A(0,180,0),58,7,"FÁBRICA ABANDONADA",amber)
 end}

themes.Mercado={accent=rgb(200,120,255),floor=rgb(92,84,112),material=M.Asphalt,npc={shirt=rgb(66,44,96),hat=rgb(30,26,40)},boss={shirt=rgb(146,40,92)},
 build=function(k)
	local neons={rgb(255,79,216),rgb(79,216,255),rgb(255,200,72),rgb(150,255,120),rgb(190,110,255)}
	local paint={rgb(126,48,56),rgb(38,84,104),rgb(94,64,116),rgb(62,84,66),rgb(140,92,44)}
	local n=0
	for _,w in {{0,-D/2,W,0},{0,D/2+BACK,W,180},{-W/2,0,D,90},{W/2,0,D,-90}} do
		k.at(F(w[1],0,w[2])*A(0,w[4],0),function()
			local count=6
			for j=1,count do
				n+=1
				local step=w[3]/count
				k.box("Contêiner",F((j-(count+1)/2)*step,5+(n%3)*.02,-3),step-.6,10,7,paint[n%5+1],M.CorrodedMetal,true)
				if n%2==0 then k.box("Contêiner",F((j-(count+1)/2)*step+4,15,-4),step-3,10,7,paint[(n+2)%5+1],M.CorrodedMetal) end
			end
		end)
	end
	-- Prédios ao fundo com letreiros.
	for i,b in {{-60,-112,40,54},{-8,-118,44,72},{52,-114,42,48},{-118,-20,34,60},{118,-30,36,66},{116,40,34,44}} do
		k.box("Prédio",F(b[1],b[4]/2,b[2]),b[3],b[4],26,rgb(34,32,46),concrete)
		local side=math.abs(b[1])>100
		local toward=side and F(b[1]-math.sign(b[1])*(b[3]/2+.2),0,b[2])*A(0,90,0) or F(b[1],0,b[2]+13.2)
		for j=1,3 do
			local strip=k.box("Janelas",toward*F(0,b[4]*(.34+.18*j),0),16+j*4,1.6,.3,neons[(i+j)%5+1],neon)
			strip.Transparency=.3
			if j==i%3+1 then k.blink(strip,3.2,i*.17) end
		end
	end
	local wares={"Motor","Mao","Cranio","Braco","Estrutura"}
	local spots={{-52,22,90},{-52,-4,90},{-52,-30,90},{52,22,-90},{52,-4,-90},{52,-30,-90},{-26,-62,0},{0,-66,0},{26,-62,0}}
	for i,s in spots do
		k.at(F(s[1],0,s[2])*A(0,s[3]+180,0),function()
			local c=neons[i%5+1]
			k.group("Barraca",function()
				k.box("Balcão",F(0,1.6,-2.4),11,3.2,2.2,rgb(84,58,44),wood,true)
				for _,x in {-1,1} do
					k.box("Poste",F(x*5.6,5,-3.4),.4,10,.4,iron)
					k.box("Poste",F(x*5.6,4.2,4),.4,8.4,.4,iron)
				end
				k.box("Lona",F(0,9.6,.2)*A(-12,0,0),13,.3,10,paint[(i+1)%5+1],fabric)
				k.box("Franja",F(0,10.1,-4.8),13,1.1,.2,c,fabric)
				k.mesh(wares[i%5+1],F(-3,4.2,-2.4)*A(0,i*50,0),2)
				k.mesh(wares[(i+2)%5+1],F(2.6,4.3,-2.4)*A(20,i*80,0),2.2)
				local lamp=k.fx(k.ball("Lanterna",F(0,7.7,-3.6),1.1,c,neon),"Lamp")
				if i%3==0 then k.light(lamp,c,26,1.6) end
			end)
		end)
	end
	for i,s in {{-34,17,-81,180,"SEM NOTA"},{34,18,-81,180,"TROCO SUCATA"},{-85,17,8,-90,"PEÇAS QUENTES"},{85,17,2,90,"ABERTO 25H"},{0,24,-82,180,"MERCADO CLANDESTINO"}} do
		local c=neons[i%5+1]
		local w=i==5 and 52 or 22
		k.sign(F(s[1],s[2],s[3])*A(0,s[4],0),w,i==5 and 5 or 4,s[5],c)
		local tube=k.box("Tubo",F(s[1],s[2]-(i==5 and 3 or 2.5),s[3])*A(0,s[4],0),w,.35,.4,c,neon)
		k.blink(tube,i%2==0 and 1.1 or 2.7,i*.2)
	end
	for i,z in {34,4,-26} do
		k.box("Varal",F(0,13.6,z),96,.12,.12,dark)
		for j=-3,3 do k.ball("Lâmpada",F(j*14,13,z),.8,neons[(i+j)%5+1],neon) end
	end
	for i,p in {{-14,20},{20,-14},{-30,-40},{34,42},{-68,50},{8,-44}} do
		local puddle=k.rod("Poça",F(p[1],.04,p[2]),.08,8+i,rgb(78,60,120),glass)
		puddle.Transparency,puddle.Reflectance=.35,.18
	end
	for i,p in {{-72,56},{72,56},{-74,-66},{74,-66}} do
		k.rod("Tambor",F(p[1],1.7,p[2]),3.4,2.8,paint[i],M.CorrodedMetal,true)
		k.fx(k.rod("Brasa",F(p[1],3.3,p[2]),.3,2.3,neons[3],neon),"Fire")
	end
 end}

themes.Militar={accent=rgb(156,206,96),floor=rgb(112,104,82),material=M.Ground,npc={shirt=rgb(84,98,58),hat=rgb(62,74,44)},boss={shirt=rgb(66,74,52),hat=rgb(128,30,34)},
 build=function(k)
	local olive,camo,sand,red,cream=rgb(84,96,62),rgb(60,70,48),rgb(150,136,100),rgb(255,74,58),rgb(222,214,184)
	for _,w in {{0,-D/2,W,0},{0,D/2+BACK,W,180},{-W/2,0,D,90},{W/2,0,D,-90}} do
		k.at(F(w[1],0,w[2])*A(0,w[4],0),function()
			k.box("Muro",F(0,6,-1.5),w[3]+6,12,3,rgb(128,126,112),concrete,true)
			k.box("Faixa",F(0,9.6,.08),w[3],1,.2,camo,smooth)
			k.rod("Concertina",F(0,12.8,-1.5)*A(0,0,90),w[3],1.5,steel,M.ForceField).Transparency=.35
			for j=-1,1 do k.box("Contraforte",F(j*w[3]/3,6.4,.4),3.4,12.8,2.4,rgb(112,110,98),concrete) end
		end)
	end
	-- Morros baixos além do muro fecham o horizonte.
	for i=0,9 do
		local a=i/10*math.pi*2
		k.ball("Morro",F(math.sin(a)*150,-14,math.cos(a)*145),64+i%3*12,i%2==0 and rgb(92,94,70) or rgb(104,98,76),M.Grass)
	end
	for _,s in {-1,1} do
		k.at(F(s*62,0,-46)*A(0,s*24,0),function()
			k.group("Bunker",function()
				k.box("Corpo",F(0,3.6,0),24,7.2,16,rgb(136,132,116),concrete,true)
				k.box("Teto",F(0,8,0),27,1.6,19,rgb(118,114,100),concrete)
				k.box("Fresta",F(0,5,8.05),15,1,.3,red,neon)
				k.box("Porta",F(-8,2.6,8.1),4,5.2,.4,camo,plate)
				k.box("Rampa",F(0,3,-10.4),24,6,5,sand,M.Sand,false,"WedgePart")
				k.box("Tubo",F(7,10.4,-3),1,4,1,iron)
			end)
		end)
	end
	-- Hangar aberto: arcos em segmentos retos.
	k.at(F(0,0,-68),function()
		k.group("Hangar",function()
			for i=0,8 do
				local a=math.rad(i*22.5)
				k.box("Arco",F(math.cos(a)*19,math.sin(a)*15,0)*CFrame.Angles(0,0,a+math.pi/2),7.8,.7,26,i%2==0 and olive or camo,plate,i<2 or i>6)
			end
			k.box("Fundo",F(0,7,-12.6),36,14,.6,camo,plate)
			for i=-1,1 do k.light(k.box("Calha",F(i*9,13,0),1,.3,18,cream,neon),cream,24,1) end
			k.mesh("Torax",F(0,6.2,-3)*A(0,180,0),9)
			k.mesh("Cranio",F(0,12,-3)*A(0,180,0),4.4)
			k.sign(F(0,17.6,12)*A(0,180,0),26,3.6,"HANGAR 04",cream,false,camo)
		end)
	end)
	-- Radar com prato giratório: Ambiente gira em torno do eixo Z do pivô.
	k.at(F(70,0,20),function()
		k.group("Radar",function()
			k.box("Casa",F(0,3,0),12,6,12,olive,plate,true)
			k.rod("Mastro",F(0,9,0),7,1.6,steel)
			local pivot=k.base*F(0,14,0)*A(-90,0,0)
			local function spin(p) p:SetAttribute("Rotor",pivot) p:SetAttribute("Giro",.7) return p end
			spin(k.box("Prato",F(0,14,-1.6)*A(-14,0,0),14,7,.7,cream,plate))
			spin(k.box("Moldura",F(0,14,-1.2)*A(-14,0,0),15,.7,1,steel))
			spin(k.box("Braço",F(0,14,-3.6),.5,.5,4,steel))
			spin(k.ball("Emissor",F(0,14,-5.8),1.1,red,neon))
		end)
	end)
	for i,p in {{-78,74},{78,74},{-78,-76},{78,-76}} do
		k.at(F(p[1],0,p[2]),function()
			k.group("Torre",function()
				for _,x in {-1,1} do for _,z in {-1,1} do k.box("Pé",F(x*2.6,8,z*2.6),.6,16,.6,camo) end end
				k.box("Piso",F(0,16,0),8,.6,8,iron,plate)
				k.box("Guarita",F(0,18.4,0),6.6,4.2,6.6,olive,plate)
				k.box("Vidro",F(0,19,0),6.8,1.5,6.8,rgb(120,190,200),glass).Transparency=.3
				k.box("Teto",F(0,21,0),8.4,.6,8.4,camo,plate)
				k.blink(k.ball("Baliza",F(0,22,0),1,red,neon),2,i*.25)
			end)
		end)
	end
	for i,p in {{-30,24},{30,26},{-36,-6},{36,-8},{-14,-34},{18,-36}} do
		k.at(F(p[1],1.9,p[2])*A(0,i*37,0),function()
			for _,r in {{0,0,45},{0,90,45},{45,0,90}} do k.box("Ouriço",A(r[1],r[2],r[3]),.8,6.4,.8,iron,M.CorrodedMetal) end
		end)
	end
	for i,p in {{-54,26,70},{54,48,-70},{-22,2,8},{24,4,-12}} do
		k.at(F(p[1],0,p[2])*A(0,p[3],0),function()
			for j=-1,1 do k.rod("Saco",F(j*4,.95,0)*A(0,0,90),3.9,1.9,sand,M.Sand,true) end
			k.rod("Saco",F(-2,2.5,0)*A(0,0,90),3.9,1.8,sand,M.Sand)
			k.rod("Saco",F(2,2.5,0)*A(0,0,90),3.9,1.8,sand,M.Sand)
		end)
	end
	k.rod("Heliponto",F(-64,.06,8),.12,24,rgb(70,72,66),concrete)
	k.rod("Círculo",F(-64,.1,8),.12,20,cream,smooth)
	k.rod("Miolo",F(-64,.14,8),.12,18.4,rgb(70,72,66),concrete)
	for _,s in {-1,1} do k.box("H",F(-64+s*3,.24,8),1.4,.1,9,cream,smooth) end
	k.box("H",F(-64,.24,8),5,.1,1.4,cream,smooth)
	for i=0,7 do k.box("Caixote",F(44+(i%4)*4.6,i>3 and 5.4 or 1.8,70),4,3.6,4,i%3==0 and olive or camo,wood,i<4) end
	k.rod("Mastro",F(-38,11,66),22,.5,steel)
	k.box("Bandeira",F(-34.4,19.4,66),7,4.2,.15,rgb(146,42,38),fabric)
	k.fx(k.box("Gerador",F(80,1.8,-30),6,3.6,8,olive,plate,true),"Steam")
	k.sign(F(0,8.4,D/2+BACK-3),34,4,"COMPLEXO MILITAR",cream,false,camo)
 end}

themes.Metropole={accent=rgb(92,226,255),floor=rgb(70,80,98),material=smooth,npc={skin=rgb(196,210,220),shirt=rgb(226,234,242),pants=rgb(70,86,110)},boss={shirt=rgb(38,46,74)},
 build=function(k)
	local cyan,violet,mint,pale=rgb(92,226,255),rgb(168,120,255),rgb(120,255,206),rgb(214,226,238)
	local tones={cyan,violet,mint}
	for i,w in {{0,-D/2,W,0},{0,D/2+BACK,W,180},{-W/2,0,D,90},{W/2,0,D,-90}} do
		k.at(F(w[1],0,w[2])*A(0,w[4],0),function()
			k.box("Mureta",F(0,1.2,-1),w[3]+4,2.4,2,pale,smooth)
			k.box("Vidro",F(0,6.4,-1),w[3]+4,8,.5,rgb(150,214,240),glass).Transparency=.62
			k.box("Fita",F(0,10.6,-1),w[3]+4,.4,.7,tones[i%3+1],neon)
		end)
	end
	-- Linhas de luz no piso.
	for i=-2,2 do
		k.box("Linha",F(i*34,.04,0),.4,.08,D-6,cyan,neon).Transparency=.25
		k.box("Linha",F(0,.05,i*32),W-6,.08,.4,violet,neon).Transparency=.35
	end
	for i,t in {{-78,-116,70},{-44,-124,96},{-8,-118,120},{30,-126,88},{70,-116,74},{-122,-52,82},{-128,-6,104},{-120,44,66},{122,-50,92},{130,-4,72},{120,46,110}} do
		local side=math.abs(t[1])>100
		local w=side and 24 or 28
		k.box("Torre",F(t[1],t[3]/2,t[2]),w,t[3],w,i%2==0 and rgb(52,64,88) or rgb(74,90,116),smooth)
		k.box("Coroa",F(t[1],t[3]+1.6,t[2]),w*.6,3.2,w*.6,pale,metal)
		local face=side and F(t[1]-math.sign(t[1])*(w/2+.1),0,t[2])*A(0,90,0) or F(t[1],0,t[2]+w/2+.1)
		for j=-1,1 do k.box("LED",face*F(j*8,t[3]*.52,0),1.2,t[3]*.8,.3,tones[(i+j)%3+1],neon) end
		k.blink(k.ball("Baliza",F(t[1],t[3]+5,t[2]),2,rgb(255,90,120),neon),2.4,i*.13)
	end
	for i,h in {{-34,14,"Cranio"},{34,14,"Mao"},{-36,-42,"Motor"},{36,-42,"Torax"}} do
		k.at(F(h[1],0,h[2]),function()
			k.group("Holograma",function()
				local c=tones[i%3+1]
				k.rod("Projetor",F(0,.5,0),1,6,iron,metal,true)
				k.rod("Lente",F(0,1.06,0),.14,4.6,c,neon)
				local cone=k.rod("Feixe",F(0,5,0),8,4.4,c,M.ForceField)
				cone.Transparency=.6
				local ring=k.rod("Varredura",F(0,2,0),.12,5,c,neon)
				ring.Transparency=.4
				ring:SetAttribute("Varredura",true)
				k.mesh(h[3],F(0,5.4,0)*A(0,i*80,0),4).Transparency=.35
			end)
		end)
	end
	for i,s in {{-44,-84,180,"FUTURO EM LIGA LEVE"},{44,-84,180,"ROBÔS  •  SUCATA  •  GLÓRIA"},{0,-84,180,"METRÓPOLE"}} do
		local w=i==3 and 34 or 40
		k.at(F(s[1],i==3 and 24 or 15,s[2])*A(0,s[3],0),function()
			k.sign(F(),w,i==3 and 7 or 6,s[4],tones[i],false,rgb(18,24,40))
			k.box("Borda",F(0,-(i==3 and 3.8 or 3.3),0),w,.3,.5,tones[i],neon)
		end)
	end
	-- Monotrilho suspenso na lateral.
	k.box("Trilho",F(76,15,0),2.4,1.4,D+50,pale,metal)
	for i=-2,2 do k.box("Pilar",F(76,7.2,i*34),1.8,14.4,1.8,pale,metal,true) end
	for i=0,2 do
		local car=k.box("Vagão",F(76,17.8,-30+i*17),6,4.6,15.6,rgb(232,240,248),smooth)
		k.box("Vidraça",F(72.9,18.4,-30+i*17),.2,1.7,13.6,cyan,neon)
		car.CastShadow=false
	end
	for i,s in {{-70,20},{-70,-14},{-70,-48}} do
		k.at(F(s[1],0,s[2])*A(0,90,0),function()
			k.group("Quiosque",function()
				k.box("Balcão",F(0,1.7,0),10,3.4,4,pale,smooth,true)
				k.box("Tampo",F(0,3.5,0),10.6,.3,4.6,tones[i],neon)
				k.box("Fundo",F(0,5,3),10,10,.5,rgb(52,64,88),smooth)
				k.box("Marquise",F(0,10,.4),11.6,.6,7,pale,smooth)
				k.mesh(({"Mao","Motor","Cranio"})[i],F(0,4.9,0)*A(0,i*60,0),2.4)
			end)
		end)
	end
	for i,z in {34,2,-30} do
		k.group("Portal de luz",function()
			for _,s in {-1,1} do k.box("Coluna",F(s*17,8,z),1.2,16,1.6,iron,metal,true) k.box("LED",F(s*16.3,8,z),.2,15,.7,tones[i],neon) end
			k.light(k.box("Verga",F(0,16.2,z),35.2,.7,1.4,tones[i],neon),tones[i],32,1.1)
		end)
	end
	for i,p in {{-54,58},{54,58},{-54,30},{54,30},{-20,-66},{20,-66}} do
		k.rod("Vaso",F(p[1],1,p[2]),2,4,pale,smooth,true)
		k.rod("Tronco",F(p[1],4,p[2]),4.4,.5,iron)
		k.ball("Copa",F(p[1],7.4,p[2]),4.6,i%2==0 and mint or cyan,M.ForceField)
		k.ball("Seiva",F(p[1],7.4,p[2]),1.4,mint,neon)
	end
 end}

------------------------------------------------------------------ Montagem
R.Nodes=12
local built={}
-- Um monte do Ferro Velho serve de molde. Entre duas escavações ele pode estar em ServerStorage.
local function template()
	local yard=workspace.SteelWorld:FindFirstChild("Yard")
	local places={yard and yard:FindFirstChild("Depositos"),game:GetService("ServerStorage")}
	for i=1,2 do
		for _,m in places[i] and places[i]:GetChildren() or {} do
			if m:IsA("Model") and m.Name:match("^Pilha%d+$") then return m end
		end
	end
end
local function piles(folder,center,theme,k)
	local deposits=Instance.new("Folder")
	deposits.Name="Depositos"
	deposits.Parent=folder
	local model=template()
	local nodes={}
	for i=1,R.Nodes do
		local pile,node
		if model then
			pile=model:Clone()
			-- O modelo do Ferro Velho já tem o aviso dele. Cada região recebe o seu em addMine.
			for _,p in pile:GetDescendants() do if p:IsA("ProximityPrompt") then p:Destroy() end end
			for _,p in pile:GetChildren() do
				if p.Name:match("^Node%d+$") then node=p
				elseif p.Name=="Lacre" then p:Destroy()
				elseif p:IsA("BasePart") and p.Material==neon then p.Color=theme.accent end
			end
		else
			pile=Instance.new("Model")
			pile:SetAttribute("Provisorio",true)
			k.parent=pile
			node=k.rod("Node"..i,F(0,.94,0),1.58,3.16,iron,plate)
			k.rod("Disco",F(0,.21,0),.15,6.24,dark,plate)
			k.parent=folder
		end
		pile.Name="Pilha"..i
		pile:SetAttribute("Placed",nil)
		node.Name="Node"..i
		node.Color,node.CanQuery=rgb(112,122,126),true
		for key in node:GetAttributes() do node:SetAttribute(key,nil) end
		node:SetAttribute("YardFX","Ore")
		node:SetAttribute("Available",false)
		-- Posição inicial em grade. MineLayout sorteia o lugar definitivo.
		local target=center+V(((i-1)%4-1.5)*28,.94,28-math.floor((i-1)/4)*30)
		local delta=target-node.CFrame.Position
		for _,p in pile:GetChildren() do if p:IsA("BasePart") then p.CFrame=p.CFrame+delta end end
		pile.PrimaryPart=node
		pile.Parent=deposits
		nodes[i]=node
	end
	return nodes
end

function R.build(id)
	if built[id] and built[id].folder.Parent then return built[id] end
	local info,theme=X.Regions[id],themes[id]
	if not info or not theme then return end
	local center=info.center
	local folder=Instance.new("Folder")
	folder.Name=id
	folder:SetAttribute("Provisorio",true)
	local k=kit(folder,F(center))
	local floor=Instance.new("Folder")
	floor.Name,floor.Parent="F_Horizonte",folder
	k.parent=floor
	k.box("Fundo",F(0,-3.2,0),560,2,560,theme.floor:Lerp(dark,.45),theme.material)
	local ground=k.box("Pátio",F(0,-1,0),W,2,D,theme.floor,theme.material,true)
	ground.CastShadow=false
	k.box("Entrada",F(0,-1.02,D/2+BACK/2),W,2,BACK,theme.floor,theme.material)
	-- Limites físicos independentes do desenho das paredes.
	for _,w in {{0,-D/2-1.5,W+8,3},{0,D/2+1.5,W+8,3},{-W/2-1.5,0,3,D+8},{W/2+1.5,0,3,D+8}} do
		local p=k.box("Limite",F(w[1],30,w[2]),w[3],64,w[4],dark,smooth,true)
		p.Transparency,p.CanQuery,p.CastShadow=1,false,false
	end
	k.parent=folder
	theme.build(k)
	local posts=Instance.new("Folder")
	posts.Name,posts.Parent="Estacoes",folder
	local function place(x,z,turn) return F(center+V(x,0,z))*A(0,turn,0) end
	local npc,boss=table.clone(theme.npc),table.clone(theme.boss)
	npc.name,npc.role,npc.accent=info.npc,"Compra e melhorias",theme.accent
	boss.name,boss.role,boss.accent=info.boss,"Ligas e desafios",Color3.fromHex(require(game.ReplicatedStorage.Steel.Config).Circuit[info.league].color)
	local stations,speech={},{}
	-- Todos olham para a chegada, em (0,72).
	stations.Vendor,speech.Vendor=R.npc(posts,place(-11,59,-140),npc)
	stations.Promoter,speech.Promoter=R.npc(posts,place(11,59,140),boss)
	stations.Depot=R.deposito(posts,place(-13,48,-125),theme.accent)
	stations.Missions=R.quadro(posts,place(13,48,125),"Serviços",theme.accent)
	stations.Terminal=R.terminal(posts,place(-19,58,-125),theme.accent)
	local nodes=piles(folder,center,theme,k)
	folder.Parent=workspace.SteelWorld
	local spawn=F(center+V(0,3.5,72))
	local record={id=id,folder=folder,ground=ground,center=center,spawn=spawn,nodes=nodes,stations=stations,speech=speech}
	-- A praça de chegada fica sem depósitos.
	record.layout={ground=ground,center=center,spawn=spawn,avoid={{center.X,center.Z+60,20,22}}}
	built[id]=record
	return record
end
return R
