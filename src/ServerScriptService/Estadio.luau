--!nonstrict
-- Steel Scrap • Cúpula da Forja | arena modular, com o centro local em (1200,0,0).
-- Nas bancadas +Z olha para dentro. O eixo X passa pelas duas oficinas de box.
local V,F,H=Vector3.new,CFrame.new,Color3.fromHex
local function R(x,y,z) return CFrame.Angles(math.rad(x),math.rad(y),math.rad(z)) end
local Y,Z=R(0,0,90),R(0,90,0)
local M=Enum.Material
local steel,tread,rubber,matte,lit,glass=M.Metal,M.DiamondPlate,M.Rubber,M.SmoothPlastic,M.Neon,M.Glass
local black,coal,graph,blue,alloy,chrome,white=H("101822"),H("1C2935"),H("364857"),H("53697B"),H("879DAE"),H("BBCBD0"),H("E1E6E3")
local gold,orange,warm,ice=H("F4B244"),H("F77A29"),H("FFE3BC"),H("C8F1FF")
local team={[-1]=H("28AFFF"),[1]=H("FF493E")}
local paint={[-1]=H("1363B2"),[1]=H("AC2630")}
local pale={[-1]=H("7AD6FF"),[1]=H("FF8471")}
local sides={-1,1}
local oct,dodec=math.tan(math.pi/8),math.tan(math.pi/12)
local function build(root,data)
	local base,parent=F(1200,0,0),root
	local rng=Random.new(29171)
	local function int(a,b) return rng:NextInteger(a,b) end
	local function pick(t) return t[int(1,#t)] end
	local function new(class,n,par)
		local o=Instance.new(class)
		o.Name,o.Parent=n,par
		return o
	end
	local function group(n,cf,fn)
		local ref,prev=base,parent
		base,parent=ref*cf,new("Folder",n,prev)
		fn()
		base,parent=ref,prev
	end
	local function place(cf,fn)
		local ref=base
		base=base*cf
		fn()
		base=ref
	end
	local function part(n,cf,w,h,d,c,m,col,shape)
		local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
		if shape=="round" then p.Shape=Enum.PartType.Cylinder end
		p.Name,p.Size,p.CFrame=n,V(w,h,d),base*cf
		p.Material,p.Color=m or steel,c
		p.Anchored,p.CanCollide,p.CanTouch=true,col==true,false
		p.CanQuery=col==true
		p.CastShadow=m~=lit and m~=glass and w*h*d>22
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=parent
		return p
	end
	local function b(n,x,y,z,w,h,d,c,m,col)
		return part(n,F(x,y,z),w,h,d,c,m,col)
	end
	local function cyl(n,cf,d,h,c,m,col)
		return part(n,cf*Y,h,d,d,c,m,col,"round")
	end
	local function span(n,a,e,w,h,c,m)
		local d=(e-a)
		local cf=CFrame.lookAt((a+e)/2,e,math.abs(d.Unit.Y)>.99 and V(0,0,1) or V(0,1,0))
		if not h then return part(n,cf*Z,d.Magnitude,w,w,c,m,false,"round") end
		return part(n,cf,w,h,d.Magnitude,c,m)
	end
	local function lamp(p,color,r,power,face,angle,shadow)
		local o=new(face and "SpotLight" or "PointLight","Luz",p)
		if face then o.Face,o.Angle=face,angle or 100 end
		o.Color,o.Range,o.Brightness,o.Shadows=color,r,power,shadow==true
		return o
	end
	local down,front,back=Enum.NormalId.Bottom,Enum.NormalId.Front,Enum.NormalId.Back
	local function pane(p,dist,face)
		local g=new("SurfaceGui","Painel",p)
		g.Face=face or back
		g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
		local k=math.min(54,860/p.Size.X)
		g.CanvasSize=Vector2.new(math.ceil(p.Size.X*k),math.ceil(p.Size.Y*k))
		g.LightInfluence,g.MaxDistance=0,dist or 112
		return g
	end
	local function mark(g,n,x,y,w,h,c,txt,a)
		local o=new(txt and "TextLabel" or "Frame",n,g)
		o.Size,o.Position=UDim2.fromScale(w,h),UDim2.fromScale(x,y)
		o.BorderSizePixel=0
		if txt then
			o.Font=Enum.Font.GothamBlack
			o.TextColor3,o.BackgroundTransparency,o.TextScaled,o.Text=c,1,true,txt
		else o.BackgroundColor3=c end
		o.Rotation=a or 0
		return o
	end
	local function sign(cf,w,h,txt,c,bg,dist)
		local p=part("Identificação",cf,w,h,.09,bg or black,matte)
		mark(pane(p,dist),"Texto",.04,.10,.92,.8,c,txt)
		return p
	end
	local function board(cf,w,h,main)
		-- O estado neutro serve como cartaz da liga. Pontuações só aparecem com dados da luta.
		part("Caixa blindada",cf*F(0,0,-.34),w+.48,h+.48,.63,graph,tread)
		local p=part("Placar",cf,w,h,.12,black,matte)
		local g=pane(p,140)
		g.Name="Transmissao"
		mark(g,"Fundo",0,0,1,1,H("07111B"))
		for _,s in sides do
			local x=s<0 and 0 or .66
			mark(g,"Campo",x,.14,.34,.72,s<0 and H("0D2745") or H("3B1623"))
			for j=1,3 do
				mark(g,"Lâmina",(s<0 and .02 or .83)+j*.031,.19,.018,.62,paint[s],nil,18)
			end
			mark(g,"Filete",s<0 and 0 or .5,0,.5,.034,team[s])
			mark(g,"Filete",s<0 and 0 or .5,.968,.5,.032,team[s])
			local n=s<0 and "Azul" or "Vermelho"
			mark(g,n,x+.016,.32,.308,.32,white,s<0 and "STEEL" or "SCRAP")
			mark(g,n.."PV",x+.03,.657,.28,.075,team[s])
			mark(g,n.."Pontos",x+.024,.155,.292,.135,pale[s],s<0 and "01   AZUL" or "02   VERMELHO")
		end
		mark(g,"Titulo",.343,.112,.314,.15,gold,"LIGA DE AÇO")
		mark(g,"Tempo",.343,.267,.314,.405,white,"X1")
		mark(g,"Rodape",.335,.724,.33,.14,ice,"CÚPULA DA FORJA")
		if main then p:SetAttribute("Central",true) end
		return p
	end
	-- Lajes sem cantos por baixo das diagonais. A hipotenusa de cada cunha é a borda.
	local function slab(n,r,y,h,c,m,solid)
		local a=r*oct
		local d=r-a
		b(n,0,y,0,2*r,h,2*a,c,m,solid)
		for _,s in sides do
			b(n.." • faixa",0,y,s*(r+a)/2,a*2,h,d,c,m,solid)
		end
		for i=0,3 do
			local cf=R(0,90*i,0)*F((r+a)/2,y,-(r+a)/2)*R(0,0,-90)
			-- WedgePart: o ângulo reto fica em -Y,+Z. X local aponta na vertical.
			part(n.." • chanfro",cf,h,d,d,c,m,solid,"wedge")
		end
	end
	local function ring(n,r,y,h,d,c,m,segments)
		for i=0,segments-1 do
			part(n,R(0,i*360/segments,0)*F(0,y,-r),2*r*math.tan(math.pi/segments)+.02,h,d,c,m)
		end
	end
	local function hide(p) p:SetAttribute("FrontRope",true) return p end
	local function safety(cf,k,step)
		for i=1,k do part("Faixa de risco",cf*F((i-(k+1)/2)*step,0,0)*R(0,0,-32),step*.44,step*.94,.04,gold,matte) end
	end
	group("01 • Fundação e circulação",F(),function()
		cyl("Fundação",F(0,-1.6,0),111,3.2,graph,M.Concrete,true)
		ring("Canaleta",15.8,.018,.03,.55,black,tread,12)
		ring("Via de serviço",26.3,.018,.03,.16,alloy,matte,12)
		for i=0,11 do
			place(R(0,30*i+15,0),function()
				b("Junta",0,.016,-21,.09,.025,9.8,black,rubber)
				b("Dreno",0,.022,-24,.68,.035,2.75,coal,tread)
				for j=-1,1 do b("Baliza",j*.26,.044,-24,.085,.02,1.9,alloy,steel) end
			end)
		end
	end)
	group("02 • Octógono",F(),function()
		slab("Berço",11.65,1.18,2.36,coal,tread,true)
		slab("Ringue",12,2.68,.64,alloy,matte,true)
		ring("Defensa",12,2.53,.37,.25,black,rubber,8)
		ring("Contorno",11.48,3.012,.018,.18,white,matte,8)
		ring("Solda",10.45,3.012,.018,.052,graph,matte,8)
		ring("Junta interna",5.5,3.012,.018,.057,graph,matte,8)
		for i=0,7 do
			place(R(0,45*i,0),function()
				local s=(i>=1 and i<=3) and -1 or 1
				local c=i%4==0 and ice or team[s]
				b("Fole",0,1.36,-11.8,9.56,1.48,.34,black,rubber)
				b("Carcaça",0,1.33,-12.08,6.72,1.35,.36,graph,tread)
				b("Fita de impacto",0,2.78,-12.076,9.59,.102,.11,c,lit)
				b("Soleira",0,.31,-11.87,9.78,.45,.64,blue,steel)
				for _,t in sides do
					b("Amortecedor",t*3.89,1.375,-12,.63,1.68,.6,chrome,steel)
					for _,y in {.76,2} do b("Camisa",t*3.89,y,-12,.75,.47,.73,graph,steel) end
					b("Sinal",t*2.47,1.32,-12.289,1.32,.14,.06,c,lit)
					b("Rebaixo",t*2.03,3.013,-8,.045,.02,4.81,blue,matte)
					for j=1,3 do
						part("Aderência",F(t*(2.68+j*.51),3.015,-10.92)*R(0,18,0),.25,.019,.47,graph,matte)
					end
				end
				part("Cubo",F(0,1.3,-12.29),3.1,.7,.1,black,rubber)
				if i%2==0 then sign(F(0,1.3,-12.394)*R(0,180,0),3,.63,"S  /  S",white) end
				local near=i==3 or i==4 or i==5
				local win=b("Escudo laminado",0,4.48,-12.16,9.63,2.92,.105,H("90C6DB"),glass,true)
				win.Transparency=.855
				local limit=b("Limite do octógono",0,8.77,-12.16,9.97,5.66,.105,black,matte,true)
				limit.Transparency=1
				if near then hide(limit) end
				if near then hide(win) end
				for _,y in {3.26,5.91} do
					local rail=b(near and "CordaFrontal" or "Guarda",0,y,-12.16,10.07,.091,.14,chrome,steel)
					if near then hide(rail) end
				end
				place(F(5.04,0,-12.16)*R(0,-22.5,0),function()
					local post=b("Trava de impacto",0,4.37,0,.43,3.45,.56,coal,rubber)
					local cap=b("Alerta",0,6.14,0,.44,.112,.58,c,lit)
					if i>=3 and i<=6 then hide(post) hide(cap) end
					b("Garra",0,1.49,0,.97,2.96,1.03,graph,steel)
					b("Pino",0,1.58,-.55,.21,1.37,.08,c,lit)
				end)
			end)
			place(R(0,45*i+22.5,0),function()
				b("Junção",0,3.01,-8.62,.071,.019,5.36,graph,matte)
				for _,z in {-10.9,-6.41} do
					cyl("Fixador",F(.16,3.012,z),.12,.022,coal,steel)
				end
			end)
		end
		-- Escudo pintado S/S, delimitado por dois colchetes nas posições exatas de Battle.
		cyl("Medalhão",F(0,3.015,0),4.9,.025,graph,matte)
		cyl("Orla",F(0,3.032,0),4.53,.016,white,matte)
		cyl("Miolo",F(0,3.047,0),4.32,.015,coal,matte)
		for _,s in sides do
			place(R(0,s<0 and 0 or 180,0),function()
				part("Marca • asa",F(-.26,3.065,-1)*R(0,0,0),2.13,.017,.43,white,matte)
				part("Marca • dobra",F(-1.01,3.066,-.5)*R(0,29,0),.52,.018,1.1,white,matte)
				part("Marca • corte",F(1.3,3.065,-1)*R(0,29,0),.32,.017,.46,orange,matte)
			end)
			for _,t in sides do
				b("Posição",s*3.25,3.039,t*1.87,1.58,.025,.19,paint[s],matte)
				b("Posição",s*3.965,3.039,t*1.47,.15,.025,.62,paint[s],matte)
			end
			b("Canto",s*10.99,3.029,0,.54,.018,4.1,paint[s],matte)
			for j=-1,1 do
				part("Seta",F(s*(8+j*.72),3.045,0)*R(0,-24,0),.4,.02,1.55,paint[s],matte)
			end
		end
		b("Marca • elo",0,3.079,0,2.37,.012,.41,white,matte)
		for i=1,22 do
			part("Risco",R(0,int(0,360),0)*F(0,3.027,-int(64,99)/10)*R(0,int(0,90),0),int(12,47)/100,.012,.026,chrome,matte)
		end
	end)
	-- Silhuetas de bancada. Assento e pernas ficam sob o tronco, mesmo nas fileiras altas.
	local skin={"E9AB74","B9754B","844C36","FFD7A2","D49970","733B2A","F3C493"}
	local hair={"2F2324","161A22","5C3827","944125","CC9054","2C232B","C9C6BF"}
	local jackets={"193947","2F4E62","912D39","B59568","CC6D32","5D6973","394564","798F83","BAC1AD","3F3B56","206870","5F353B"}
	local count,bots,moving,seats=0,0,0,0
	local function fan(x,y,z,s,near,index)
		seats+=1
		local empty=int(1,100)<=8
		local standing=not empty and int(1,6)==1
		if empty or standing or near then
			b("Poltrona",x,y+1.23,z-.85,1.97,1.98,.26,paint[s],rubber)
			if empty then
				b("Banco",x,y+.84,z,1.94,.35,1.5,blue,rubber)
				b("Pé",x,y+.34,z,.85,.68,.74,graph,steel)
				return
			end
		end
		count+=1
		local robot=(count*7)%10<3
		if robot then bots+=1 end
		local suit=int(1,4)==1 and paint[s] or H(pick(jackets))
		local face=robot and pick({blue,alloy,chrome,graph,gold}) or H(pick(skin))
		local h=int(90,104)/100
		local raised=standing or int(1,5)==1
		local live=near and index%3==1
		local y0=standing and 1.55 or 1.12
		local yaw=int(-11,11)-x*1.15
		place(F(x,y,z)*R(0,yaw,0),function()
			if standing then
				for _,k in sides do b("Perna",k*.38,y0/2,0,.66,y0,.76,coal,matte) end
			else
				b("Pernas",0,y0*.5,.56,1.46,y0,1.03,coal,matte)
			end
			local body=b(robot and "Autômato" or "Torcedor",0,y0+.78*h,0,robot and 1.71 or 1.51,1.56*h,.93,suit,robot and steel or matte)
			local neck=y0+1.56*h
			local head
			if robot then
				local typeId=int(1,3)
				head=b("Capacete",0,neck+.52,0,typeId==3 and 1.37 or 1.17,1.04,1.02,face,steel)
				b("Óptica",0,neck+.54,.532,typeId==1 and .42 or 1.04,typeId==1 and .39 or .16,.073,pick({ice,team[s],gold}),lit)
				if near then
					b("Mandíbula",0,neck+.18,.535,.73,.25,.14,coal,tread)
					b("Reator",0,y0+.82,.49,.57,.195,.06,pale[s],lit)
					if typeId==2 then b("Antena",.4,neck+1.22,0,.105,.43,.12,chrome,steel) end
				end
			else
				head=b("Rosto",0,neck+.56,0,1.11,1.12,1.06,face,matte)
				local cap=int(1,5)
				local color=cap==1 and paint[s] or H(pick(hair))
				if cap~=5 then
					part("Cabelo",F(0,neck+1.09,-.04)*R(0,0,cap==3 and 7 or 0),1.19,cap==2 and .54 or .33,1.16,color,matte)
					if cap==1 then b("Aba",0,neck+.963,.71,1.22,.11,.51,color,matte)
					elseif near then b("Nuca",0,neck+.62,-.45,1.18,cap==2 and 1.35 or .71,.4,color,matte) end
				end
				if not near then
					local faceDecal=new("Decal","Expressão",head)
					faceDecal.Face,faceDecal.Texture=back,"rbxasset://textures/face.png"
				else
					local f=int(1,4)
					if f<3 then
						local decal=new("Decal","Sorriso",head)
						decal.Face,decal.Texture=back,"rbxasset://textures/face.png"
					else
						for _,k in sides do b("Olho",.232*k,neck+.59,.54,.094,.154,.04,black,matte) end
						b("Boca",0,neck+.284,.541,f==3 and .23 or .44,f==3 and .237 or .105,.04,f==3 and black or white,matte)
					end
					if int(1,3)==1 then b("Faixa",0,y0+1.3*h,.48,1.53,.16,.06,pale[s],matte) end
				end
			end
			local side=pick(sides)
			local flag=raised and int(1,5)==1
			for _,k in sides do
				local up=raised and (k==side or count%3==0)
				local shoulder=F(k*(robot and 1.05 or .955),neck-.26,0)
				local cf=shoulder*R(up and -141 or (standing and -9 or -33),0,k*(up and -17 or 5))
				local arm=part("Braço",cf*F(0,-.5,0),.49,1.44,.57,robot and face or suit,robot and steel or matte)
				local function animate(p)
					if live and k==side then
						p:SetAttribute("Ombro",base*shoulder)
						p:SetAttribute("FaseTorcida",count)
					end
				end
				animate(arm)
				if live and k==side then moving+=1 end
				local hand=cf*F(0,-1.34,0)
				if near or up then animate(part("Punho",hand,.42,.46,.48,robot and graph or face,matte)) end
				if flag and k==side then
					local v=hand.Position
					animate(part("Mastro",F(v+V(0,.79,0)),.07,2.05,.07,alloy,steel))
					animate(part("Bandeira",F(v+V(-k*.72,1.35,0)),1.46,.86,.087,team[s],matte))
					animate(part("Flâmula",F(v+V(-k*.71,1.37,.052))*R(0,0,-20),.26,.6,.051,white,matte))
				end
			end
		end)
	end
	local function rail(w,y,z)
		for _,k in {-1,0,1} do b("Montante",k*(w/2-.11),y+1.17,z,.14,2.34,.17,alloy,steel) end
		for _,h in {1.1,2.32} do b("Corrimão",0,y+h,z,w,.105,.14,chrome,steel) end
	end
	local sponsors={"FORJA  /  09","AXIAL    MOTORS","REVITE","STEEL   SCRAP","EIXO    NORTE","CARGA   88"}
	local function stand(i,s,near)
		local radius=near and 30.8 or 41.5
		local floor=near and 3.5 or 13.86
		local height=near and 2.12 or 2.28
		local n=near and 5 or 7
		local start=radius-1.6
		local width=start*dodec*2
		local section=string.format("%s%02d",near and "A" or "B",i+1)
		for j=0,2 do
			local r,y=radius+j*3.2,floor+height*j
			local w=(r-1.6)*2*dodec
			local num=n+(j==2 and 1 or 0)
			local pitch=(w-2.65)/num
			local depth=near and y or y-11.25
			-- A lateral reservada é uma escada, independente da fileira.
			b("Degrau",1.21,y-depth/2,-r,w-2.46,depth,3.2,graph,M.Concrete)
			b("Base da escada",-w/2+1.23,y-(depth+1.55)/2,-r,2.4,depth-1.55,3.2,coal,steel)
			b("Banco corrido",1.12,y+.91,-r-.60,w-3.05,.27,.62,blue,rubber)
			for k=1,num do fan(1.13+(k-(num+1)/2)*pitch,y,-r,s,near,k+j) end
			for k=0,2 do
				local h=y-(2-k)*height/3
				local z=-r+(1-k)*3.2/3
				local x=-w/2+1.23
				local rise=h-y+1.55
				b("Escada",x,h-rise/2,z,2.39,rise,1.066,blue,tread)
				b("Nariz luminoso",x,h-.09,z+.548,1.54,.069,.048,ice,lit)
			end
		end
		if near then
			b("Muro de contenção",0,1.75,-start+.18,width-.3,3.5,.36,coal,steel,true)
			local guard=b("Limite do setor",0,8.02,-start+.18,width-.3,9.04,.36,graph,steel,true)
			guard.Transparency=1
			-- Contrapassos do acesso da pista à primeira fileira.
			for k=1,2 do b("Acesso",-width/2+1.26,k*.347,-start+2.86-k,2.16,.694*k,1,blue,tread) end
			sign(F(.65,1.86,-start+.418),width-5,1.71,sponsors[1+i%6],chrome,black,79)
			b("Proteção",0,3.5,-start+.25,width-.08,.19,.43,alloy,steel)
		else
			b("Balcão",0,12.4,-start+.85,width-.53,2.9,1.77,coal,tread)
			b("Fita de transmissão",0,11.24,-start+1.78,width-.58,.15,.14,team[s],lit)
			b("Passarela",0,13.7,-start+1.81,width-1.13,.32,2.1,blue,tread)
			if i%3==0 then
				sign(F(.4,12.56,-start+1.8),width-6,1.53,"LIGA  DE  AÇO    /    X1",ice)
			else
				sign(F(.4,12.56,-start+1.8),width-6,1.53,sponsors[(i+2)%6+1],pale[s])
			end
		end
		local edge=near and start-.38 or start-2.75
		local widthRail=2*edge*dodec-.3
		rail(widthRail,floor,-edge)
		sign(F(-widthRail/2+1.58,floor+.68,-edge+.123),2.95,1.26,section,white,paint[s])
		span("Guarda da escada",V(-width/2+2.5,floor+1.52,-start),V(-width/2+.12,floor+height*2+2.3,-start-9.21),.13,nil,chrome,steel)
		b("Apoio",-width/2+.12,floor+height*2+1.13,-start-9.21,.145,2.29,.145,chrome,steel)
	end
	for i=0,11 do
		local s=(i<6 and -1 or 1)
		group(string.format("Bancada %02d",i+1),R(0,i*30,0),function()
			if i%3~=0 then stand(i,s,true) end
			stand(i,s,false)
		end)
	end
	root:SetAttribute("Público",count)
	root:SetAttribute("Robôs",bots)
	root:SetAttribute("Assentos",seats)
	root:SetAttribute("Animados",moving)
	-- As duas oficinas de box abrem para a pista por eclusas espelhadas.
	local function gate(s)
		local c=team[s]
		b("Tapete",0,.033,-21.1,9.6,.06,17.44,coal,tread)
		for _,k in sides do
			b("Rota",k*4.34,.077,-21.36,.18,.028,17,c,lit)
			for j=1,4 do
				part("Avanço",F(k*.91,.084,-16-2.63*j)*R(0,k*26,0),2.02,.033,.39,paint[s],matte)
			end
			b("Lateral",k*6.33,5.3,-35.60,.79,10.6,12.92,graph,steel,true)
			b("Moldura",k*5.83,5.4,-28,2.32,10.8,2.27,coal,tread,true)
			b("Batente",k*5.24,5.38,-26.8,.63,10.64,.29,alloy,steel)
			b("Trilho",k*4.75,5.42,-26.62,.22,10.64,.22,c,lit)
			cyl("Pistão",F(k*6.28,5.75,-26.75),.62,7.9,chrome,steel)
			for _,y in {1.7,8.9} do
				cyl("Camisa",F(k*6.28,y,-26.75),.94,2.7,blue,tread)
			end
			safety(F(k*6.27,1.24,-26.22),3,.43)
			b("Porta",k*2.94,4.87,-36,5.88,9.74,.6,blue,tread,true)
			b("Corte",k*.19,4.91,-35.68,.18,9.53,.06,c,lit)
			for j=1,3 do b("Blindagem",k*3.02,1.65+j*1.87,-35.59,5.3,1.52,.2,graph,steel) end
			sign(F(k*2.81,5.57,-35.43),3.34,1.25,k<0 and "BOX" or (s<0 and "01" or "02"),pale[s])
			b("Ferramental",k*4.85,1.34,-32.73,1.92,2.68,3.54,paint[s],steel,true)
			for j=1,3 do b("Gaveta",k*4.86,.7*j,-30.92,1.71,.46,.11,graph,tread) end
			sign(F(k*4.88,3.31,-31.74),1.87,1.26,"DIAG",ice)
			b("Suporte",k*4.89,3.11,-31.87,.18,1.17,.15,alloy,steel)
			local nozzle=cyl("Vapor",F(k*4.16,.27,-27.32),.74,.49,blue,tread)
			local vapor=new("ParticleEmitter","Partida",nozzle)
			vapor.Texture="rbxasset://textures/particles/smoke_main.dds"
			vapor.Rate,vapor.Speed,vapor.Lifetime=0,NumberRange.new(4,7),NumberRange.new(.59,1.45)
			vapor.EmissionDirection=Enum.NormalId.Right
			vapor.Transparency=NumberSequence.new(.77,1)
			vapor.Color,vapor.Size=ColorSequence.new(pale[s]),NumberSequence.new(.7,3)
		end
		b("Lintel",0,10.71,-28.07,14.51,2.52,2.51,paint[s],steel)
		sign(F(0,10.73,-26.739),13.85,2.24,s<0 and "01   /   AZUL" or "02   /   VERMELHO",white)
		b("Teto",0,10.57,-33,12.3,1.26,7.45,coal,tread)
		for j=0,2 do b("Aro",0,9.38,-28.5-j*2.58,9.16,.21,.36,c,lit) end
		local led=lamp(b("Partida",0,9.41,-29.1,6,.13,.49,white,lit),c,19,1.84,down,123)
		led:SetAttribute("Canto",s)
		lamp(b("Passagem de luz",0,9.33,-33.67,7,.18,.49,warm,lit),warm,14,1.04,down,95)
	end
	for _,s in sides do
		group(s<0 and "03 • Box azul" or "04 • Box vermelho",R(0,-90*s,0),function() gate(s) end)
	end
	group("05 • Transmissão e arbitragem",F(),function()
		b("Estúdio",0,5.4,-33.7,15.32,10.8,9.3,coal,tread,true)
		b("Peitoril",0,2.53,-28.04,14.43,1.63,2.12,blue,steel)
		b("Janela",0,4.52,-27.31,14,2.63,.08,H("5D8997"),glass).Transparency=.56
		for j=-2,2 do
			b("Divisor",j*3.48,4.52,-27.23,.118,2.56,.17,chrome,steel)
			if j~=0 then
				b("Base de monitor",j*2.68,3.63,-28.02,.17,.66,.2,black,steel)
				sign(F(j*2.68,4.16,-27.97),2.01,1.08,math.abs(j)==1 and "X1" or "SS",pale[j<0 and -1 or 1])
			end
		end
		lamp(b("Ilha de luz",0,5.76,-28.05,12,.15,.25,warm,lit),warm,9,.77,down,120)
		board(F(0,8.64,-27.61),14.4,5.35)
		for _,s in sides do
			b("Coluna",s*7.45,6.42,-28.24,.85,9.37,.96,graph,steel)
			b("Linha",s*7.45,6.42,-27.69,.14,9.37,.16,team[s],lit)
			b("Alojamento",s*5.3,1.15,-27.34,1,1.93,.87,black,rubber)
			for j=0,1 do
				part("Monitor de áudio",F(s*5.3,.74+.85*j,-26.88)*Z,.12,.73,.73,blue,steel,false,"round")
			end
			place(R(0,35*s,0)*F(0,0,-25.45),function()
				cyl("Tripé",F(0,.14,0),1.65,.28,black,rubber)
				cyl("Pedestal",F(0,2.26,0),.22,4.2,alloy,steel)
				b("Câmera",0,4.53,0,1.31,1.21,2.24,graph,tread)
				part("Objetiva",F(0,4.55,1.23)*Z,.79,.93,.93,black,rubber,false,"round")
				part("Lente",F(0,4.55,1.63)*Z,.07,.72,.72,H("3672A1"),glass,false,"round")
				b("REC",.4,5.19,.69,.21,.16,.27,team[1],lit)
			end)
		end
	end)
	-- A arena fica 176 studs a leste do fim da planície do pátio.
	-- Este recorte encosta no limite X=1024 sem tocar o mapa antigo nem criar colisões sobre a pista.
	group("10 • Esplanada da liga",F(),function()
		b("Terraplenagem",-12,-11,0,328,14.2,312,H("695249"),M.Ground,true)
		cyl("Esplanada",F(0,-3.55,0),174,.7,blue,M.Concrete,true)
		ring("Meio-fio",77,-3,.24,1.34,alloy,M.Concrete,16)
		for i=0,23 do
			local radius=126+(i*17)%13
			local h=16+(i*31)%34
			place(R(0,i*15,0),function()
				part("Encosta",F(0,h*.33-4,-radius)*R(-9,0,7-i%4*5),49,h,31,
					i%3==1 and H("704D42") or H("695456"),M.Rock).CastShadow=false
				part("Talude",F(0,1,-radius+16)*R(-16,0,4),40,15,22,H("55474A"),M.Slate).CastShadow=false
			end)
		end
		for i=0,11 do
			if i==6 then continue end
			place(R(0,i*30,0),function()
				b("Doca",0,3.08,-52.53,12,7.13,.61,graph,tread)
				for j=1,5 do b("Persiana",0,j*1.16,-52.91,11.39,.26,.27,alloy,steel) end
				for _,k in sides do
					b("Batente",k*6.26,3.24,-53,.56,7.58,.61,coal,steel)
					b("Aviso",k*6.26,4.67,-53.32,.18,1.84,.15,orange,lit)
					span("Conduíte",V(k*9,0,-53),V(k*9,14,-53),.47,nil,blue,steel)
					span("Luva",V(k*9,14,-53),V(k*7,16,-52.14),.47,nil,chrome,steel)
					b("Pé do pórtico",k*11.4,-1.56,-53,3.46,3.12,4.05,graph,M.Concrete)
				end
				b("Sanca",0,7.43,-53.2,13.66,.6,1.92,coal,tread)
				b("Cortina de luz",0,7.05,-53.91,10.22,.08,.18,warm,lit)
			end)
		end
		for _,k in sides do
			b("Guia",16.04*k,-2.99,69,.25,.22,12,ice,lit)
			for j=1,5 do
				b("Corrimão",k*13.23,-j*.62+1.35,65.64+j*1.41,.15,3.5,.17,chrome,steel)
			end
			span("Guarda",V(k*13.23,2.48,67.05),V(k*13.23,0,72.69),.18,nil,chrome,steel)
			b("Painel",k*9.5,7,53.43,1.49,9.67,1.4,blue,steel)
			for j=1,5 do
				b("Placa de porta",k*4.04,j*1.96-.32,52.87,6.39,1.55,.24,graph,tread)
			end
			sign(F(k*4.12,6.05,53.08),5.42,1.95,k<0 and "A  /  01" or "B  /  02",pale[k])
			lamp(b("Luz externa",k*6.44,11.26,57.8,5.54,.18,1.67,warm,lit),warm,21,2.12,down,102)
			b("Mastro",k*19.22,11.42,62,.38,29.08,.39,alloy,steel)
			b("Pé do mastro",k*19.22,-1.57,62,2.91,3.1,2.92,graph,tread)
			b("Suporte",k*21.16,25.18,62,4.11,.25,.21,chrome,steel)
			b("Estandarte",k*21.32,18,62,3.77,14.25,.14,paint[k],M.Fabric)
			sign(F(k*21.32,21.49,62.13),3.72,3.8,"X1",white,paint[k],148)
			b("Faixa",k*21.32,12.19,62.11,3.77,.27,.08,white,matte)
			local tower=F(k*15.06,16,53.4)*R(0,k*25,0)
			part("Torre",tower,2.76,33.8,2.42,graph,tread)
			part("Sinalização",tower*F(0,2.4,1.26),.42,25,.21,team[k],lit)
			for j=0,2 do part("Cinta",tower*F(0,j*11-11,0),3.03,.87,2.83,chrome,steel) end
		end
		b("Suporte do letreiro",0,19.42,52.76,18.91,11.32,1.62,graph,steel)
		b("Base do letreiro",0,13.32,53.08,18.98,1.36,1.39,coal,tread)
		b("Linha da liga",0,25.18,53.09,19.24,.21,1.39,warm,lit)
	end)
	-- Casco em doze vãos, com anéis técnicos, tesouras radiais e pilares entre setores.
	group("07 • Estrutura e galerias",F(),function()
		cyl("Cobertura",F(0,39.65,0),109,1.3,coal,steel,true)
		cyl("Claraboia",F(0,40.76,0),50,.98,blue,steel)
		ring("Viga anular",16,36.77,1.61,1.3,graph,tread,12)
		ring("Luz de serviço",16,35.93,.15,1.07,warm,lit,12)
		ring("Galeria",35.7,29.9,.46,4.5,blue,tread,12)
		ring("Rodapé",33.46,30.1,.64,.23,graph,steel,12)
		ring("Tubo de gás",49.45,25.6,.68,.72,alloy,steel,12)
		ring("Tubo de retorno",49.45,26.61,.54,.72,blue,steel,12)
		ring("Calha exterior",51.87,35.3,2,1.31,graph,tread,12)
		ring("Luz de fachada",52.55,34.86,.22,.26,ice,lit,12)
		ring("Laje superior",44.48,10.73,1.04,10.96,coal,tread,12)
		for i=0,11 do
			local s=i<6 and -1 or 1
			place(R(0,30*i,0),function()
				local w=51*2*dodec
				b("Casco",0,19.5,-51,w-.38,39,1.37,graph,M.Concrete,true)
				b("Revestimento",0,21,-51.82,24.45,24,.45,coal,steel)
				b("Platina",0,5.15,-51.98,24.96,9.41,.61,blue,tread)
				b("Fenda",0,29.5,-52.13,18.81,.33,.17,pale[s],lit)
				if i~=6 then
					sign(F(0,19.74,-52.28)*R(0,180,0),19.6,6.97,i%3==0 and "STEEL  /  SCRAP" or string.format("X1    /    %02d",i+1),white,graph,210)
				end
				for _,k in sides do
					part("Contraforte",F(k*11.56,19.3,-52.5)*R(0,0,-k*5),1.82,37.89,1.69,alloy,steel)
					b("Travessa externa",k*11.75,7.6,-53.42,.38,8.43,.21,orange,matte)
				end
				-- Recuos escuros e grelhas fazem a transição da última fileira até a cobertura.
				if i%3==0 then
					b("Duto",0,29.64,-49.57,19,4.36,1.43,black,rubber)
					for j=-2,2 do b("Veneziana",0,29.64+.77*j,-48.78,18.65,.28,.35,blue,steel) end
					sign(F(0,23.94,-49.7),13.8,2.99,"LIGA   DE   AÇO",warm)
				elseif i%3==1 then
					board(F(0,26.25,-47.48)*R(9,0,0),16.45,6.29)
					for _,k in sides do b("Suporte",k*5.29,29.46,-48.44,.46,11.87,.48,alloy,steel) end
				else
					b("Camarote",0,26,-48.58,18.82,5.57,2.34,black,steel)
					b("Vidraça",0,26,-47.3,18.25,4.77,.11,H("44647A"),glass).Transparency=.38
					for j=-2,2 do
						b("Caixilho",4.5*j,26,-47.17,.21,5,.25,alloy,steel)
					end
					b("Sanca",0,28.12,-47.35,17.76,.14,.2,warm,lit)
					sign(F(0,23.15,-47.15),12.42,1.53,"TRIBUNA    /    VIP",gold)
				end
				rail(17.93,30.14,-33.46)
				b("Luz de bancada",0,29.63,-35,9.38,.13,1.05,ice,lit)
				do
					lamp(b("Difusor",0,29.55,-34.6,5.9,.085,.48,warm,lit),i%2==1 and H("FFF1DC") or H("CEE6FF"),35,1.67,down,121)
				end
				-- Pórtico em cada junção, inclinado até o anel interno.
				place(R(0,15,0),function()
					b("Pilar",0,17.31,-51.14,1.86,34.62,2.26,blue,tread)
					span("Mão francesa",V(0,23,-50.1),V(0,33,-34),1.21,1.69,graph,steel)
					span("Longarina",V(0,29.37,-37.6),V(0,37.65,-15.6),1.18,1.3,alloy,steel)
					span("Perfil",V(0,32.37,-37.6),V(0,38.73,-15.6),.74,.72,blue,steel)
					span("Banzo",V(0,28.7,-37.6),V(0,36.98,-15.6),.49,.087,pale[s],lit)
					for j=0,5 do
						local function joint(k)
							return V(0,k%2==0 and 29.37+k*1.38 or 32.37+k*1.06,-37.6+k*22/6)
						end
						span("Treliça",joint(j),joint(j+1),.33,.34,chrome,steel)
					end
					span("Tirante",V(0,30,-35),V(0,39,-35),.22,nil,alloy,steel)
					b("Baliza do setor",0,24.84,-49.87,.26,4.17,.27,team[s],lit)
					if i%3==0 then
						b("Estandarte",0,23.67,-39.8,3.31,10.48,.22,paint[s],M.Fabric)
						sign(F(0,24.96,-39.62),3.28,3.34,"X1",white,paint[s])
						b("Barra",0,18.78,-39.62,3.33,.29,.14,gold,matte)
						span("Haste",V(0,28.88,-40),V(0,30.03,-37.38),.22,nil,chrome,steel)
					end
				end)
			end)
		end
	end)
	group("08 • Corredor sul e fachada",F(),function()
		for _,s in sides do
			b("Lateral",9.11*s,5.12,39.65,1.11,10.24,20.58,graph,tread,true)
			b("Luz de piso",8.49*s,.64,39.48,.19,.15,20.1,team[s],lit)
			for j=0,2 do
				b("Nervura",8.26*s,5.02,31+7.35*j,.68,10.04,.84,alloy,steel)
				b("Baliza",7.87*s,5.55,31+7.35*j,.12,6.61,.19,team[s],lit)
			end
			place(F(8.53*s,0,37.3)*R(0,-s*90,0),function()
				b("Serviço",0,3.53,0,4.4,7.06,.23,coal,steel)
				b("Puxador",1.55,3.49,.18,.19,1.53,.19,chrome,steel)
				sign(F(0,6.18,.19),3.84,1.13,"SAÍDA",ice)
				cyl("Extintor",F(2.82,2.48,.53),.68,2.12,paint[1],steel)
				b("Lacre",2.82,3.64,.53,.51,.25,.3,black,rubber)
				b("Presilha",2.82,2.47,.31,.71,.31,.42,alloy,steel)
			end)
			b("Porta principal",s*3.85,4.83,50,7.53,9.66,.5,blue,tread)
			b("Fresta",s*.27,4.73,49.68,.22,8.73,.15,team[s],lit)
			b("Porta externa",s*4.03,5.66,52.41,7.98,11.32,.62,blue,tread)
			b("Sinal externo",s*.23,5.38,52.8,.15,9.51,.22,team[s],lit)
			part("Pilar externo",F(s*10,9.5,54.9)*R(0,0,s*9),1.7,19.53,4.55,graph,steel)
			part("Viés",F(s*10,9.5,57.28)*R(0,0,s*9),.29,18.2,.29,team[s],lit)
		end
		b("Teto da galeria",0,10.47,34,18.97,.58,10.04,coal,tread)
		sign(F(0,9.43,28.85)*R(0,180,0),15.39,2.33,"STEEL    /    SCRAP",white)
		sign(F(0,6.53,49.51)*R(0,180,0),9.32,2.12,"ACESSO   SUL",white)
		lamp(b("Luminária",0,10.1,35,11,.12,.76,ice,lit),ice,18,1.14,down)
		b("Marquise",0,12,55.83,23.27,1.27,7.67,graph,tread)
		b("Testeira",0,12.36,59.77,23.28,.18,.12,white,lit)
		sign(F(0,18.13,53.63),18.71,7.53,"ARENA  X1",white,black,250)
		sign(F(0,23.37,53.68),20.42,2.73,"STEEL     /     SCRAP",gold,coal,250)
		b("Fundação da entrada",0,-1.6,60.31,29.12,3.2,13.1,graph,M.Concrete)
		for j=1,5 do b("Escadaria",0,-1.6-.31*j,66.16+j*1.4,29.12,3.2-.62*j,1.4,blue,M.Concrete) end
	end)
	group("09 • Coroa de transmissão",F(),function()
		-- Quatro faces largas intercaladas com lâminas de canto.
		for i=0,3 do
			place(R(0,90*i,0),function()
				board(F(0,23.07,8.67),14.38,6.48,true)
				for _,y in {19.28,26.88} do
					b("Cinta",0,y,8.34,15.1,.66,1.39,blue,tread)
					b("Friso",0,y,9.09,14.88,.095,.16,ice,lit)
				end
				for _,s in sides do
					b("Alto-falante",s*7.21,23.08,8.96,.34,6.78,.44,coal,tread)
					span("Escora",V(0,26.8,8.5),V(s*5.95,29.25,6.3),.46,.55,blue,steel)
					span("Suspensão",V(s*5.95,29.25,6.3),V(s*7.8,37.27,14.85),.48,nil,alloy,steel)
					span("Chicote",V(s*5.8,26.96,7.9),V(s*5.87,34.24,8.28),.15,nil,black,rubber)
					span("Chicote",V(s*5.87,34.24,8.28),V(s*8.71,39,11.9),.15,nil,black,rubber)
				end
				place(R(0,45,0),function()
					b("Quina",0,23.08,11.07,2.1,7.94,.78,coal,steel)
					for j=-2,2 do
						part("Grelha",F(0,23.08+j*.91,11.49)*R(0,0,-19),1.44,.28,.13,j==0 and orange or alloy,j==0 and lit or steel)
					end
				end)
			end)
		end
		cyl("Miolo",F(0,23.06,0),16.24,7.39,black,tread)
		cyl("Engrenagem",F(0,19.04,0),16.54,.73,graph,tread)
		cyl("Aro",F(0,18.58,0),13.2,.24,ice,lit)
		cyl("Difusor",F(0,18.33,0),12.71,.28,black,rubber)
		cyl("Dínamo",F(0,27.42,0),18,.68,graph,tread)
		cyl("Anel de içamento",F(0,28.66,0),17.81,.94,alloy,steel)
		cyl("Anel interno",F(0,28,0),15.49,1.54,black,steel)
		for i=0,7 do
			local cf=R(0,i*45,0)*F(0,18.15,4.45)
			part("Refletor",cf,2.35,.15,.92,warm,lit)
		end
		local key=b("LuzPrincipal",0,18.12,0,3.54,.29,3.54,white,lit)
		lamp(key,H("FFF4DF"),29,2.76,down,99,true)
		for _,s in sides do
			for j=1,2 do
				local upper=V(s*(j==1 and 9 or 21),j==1 and 31 or 26,j==1 and -16 or -9)
				local endp=V(s*(j==1 and 4 or 11),3,j==1 and -4 or -6)
				local cf=CFrame.lookAt(upper,endp)
				span("Cabo",upper,upper+V(0,39-upper.Y,0),.17,nil,alloy,steel)
				part("Projetor",cf,3.6,2.11,1.84,graph,tread)
				local light=part("Lente",cf*F(0,0,-.97),3.21,1.71,.22,j==1 and white or pale[s],lit)
				lamp(light,j==1 and ice or team[s],38,j==1 and 1.9 or 2.42,front,59)
				local a=new("Attachment","Origem",light)
				local t=new("Attachment","Alvo",light)
				t.Position=V(0,0,-(endp-upper).Magnitude+.97)
				local beam=new("Beam","Facho",light)
				beam.Attachment0,beam.Attachment1=a,t
				beam.Color=ColorSequence.new(j==1 and ice or pale[s])
				beam.Transparency=NumberSequence.new(.844,1)
				beam.Width0,beam.Width1,beam.FaceCamera=2.6,8.5,true
				beam.LightEmission,beam.LightInfluence=.42,0
			end
			local cf=CFrame.lookAt(V(s*14,25,19),V(0,6,0))
			span("Suspensão",V(s*14,25,19),V(s*14,39,19),.23,nil,blue,steel)
			part("Refletor",cf,4,2.16,1.42,graph,tread)
			lamp(part("Lente",cf*F(0,0,-.83),3.69,1.75,.25,ice,lit),H("ECF6FF"),38,2.05,front,60)
		end
	end)
end
return {build=build}
