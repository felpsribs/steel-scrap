-- Pátio 09 | Peças nativas. Eixos dos bonecos: frente +Z, cabeça +Y.
-- Cada função da biblioteca recebe uma transformação local. Escala não depende de Model:ScaleTo.
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local M=Enum.Material
local rust,metal,plate,neon=M.CorrodedMetal,M.Metal,M.DiamondPlate,M.Neon
local hex=Color3.fromHex
local tar,iron,steel,bone=hex("191D22"),hex("37414A"),hex("899393"),hex("F5DDAA")
local oxide,clay,brass,red,blue=hex("843F27"),hex("603E31"),hex("C58A37"),hex("A33527"),hex("315F74")
local paint={red,blue,brass,hex("687866"),hex("965032"),hex("737D85")}
local hot,ember,ice,alert=hex("FFCE72"),hex("FF711C"),hex("47E9FF"),hex("FF3021")
local sides={-1,1}
local function A(x,y,z) return R(math.rad(x),math.rad(y),math.rad(z)) end
local up,front=A(0,0,90),A(0,90,0)
-- Reserva a fundação 74 x 68, sem suprimir as montanhas do horizonte leste.
-- O suporte da caixa orientada em X inclui o efeito dos três ângulos da rocha.
local function terrace(yard)
	local horizon=yard.F_Horizonte
	for _,p in horizon:GetChildren() do
		if p.Name=="Serra" then
			local cf,d=p.CFrame,p.Size*.5
			local support=math.abs(cf.RightVector.X)*d.X+math.abs(cf.UpVector.X)*d.Y+math.abs(cf.LookVector.X)*d.Z
			local limit=549+math.max(0,math.abs(cf.Position.Z)-195)*.65
			local retreat=cf.Position.X+support-limit
			if retreat>0 then p.CFrame=cf-V(retreat,0,0) end
		elseif p.Name=="Planície" then
			local function slab(name,x0,x1,z0,z1)
				local piece=p:Clone()
				piece.Name="Planície_"..name
				piece.Size=V(x1-x0,18,z1-z0)
				piece.CFrame=F((x0+x1)/2,-9.08,(z0+z1)/2)
				piece.Parent=horizon
			end
			slab("Oeste",-1024,563,-1024,1024)
			slab("Leste",637,1024,-1024,1024)
			slab("Norte",563,637,-1024,-34)
			slab("Sul",563,637,34,1024)
			p:Destroy()
		end
	end
end
local function build(yard,data,portal,skyline)
	local rng=Random.new(9217)
	local function rnd(a,b) return rng:NextNumber(a,b) end
	local function pick(t) return t[rng:NextInteger(1,#t)] end
	local parent,base,k=yard,F(),1
	local function folder(name,root)
		local o=Instance.new("Folder")
		o.Name,o.Parent=name,root or yard
		return o
	end
	local function group(cf,scale,fn,...)
		local old,s=base,k
		base=base*(cf-cf.Position+cf.Position*k)
		k*=scale
		fn(...)
		base,k=old,s
	end
	local block=Instance.new("Part")
	block.Anchored,block.CanCollide,block.CanTouch,block.CanQuery=true,false,false,false
	block.TopSurface,block.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	local round=block:Clone()
	round.Shape=Enum.PartType.Cylinder
	local function part(name,size,cf,c,m,cyl,solid)
		local p=(cyl and round or block):Clone()
		p.Name,p.Size=name,size*k
		p.CFrame=base*(cf-cf.Position+cf.Position*k)
		p.Color,p.Material=c,m or metal
		p.CastShadow=size.Magnitude*k>2.4 and m~=neon and parent.Name~="F_Horizonte"
		if solid then p.CanCollide,p.CanQuery=true,true end
		p.Parent=parent
		return p
	end
	local function box(name,x,y,z,w,h,d,c,m,a,solid)
		return part(name,V(w,h,d),F(x,y,z)*(a or F()),c,m,false,solid)
	end
	local function disk(x,y,z,d,h,c,m,axis,name)
		return part(name or "Rotor",V(h,d,d),F(x,y,z)*(axis or up),c,m,true)
	end
	local function rod(a,b,d,c,m,name)
		return part(name or "Tubo",V((a-b).Magnitude,d,d),CFrame.lookAt((a+b)/2,b)*front,c,m,true)
	end
	local function fx(p,kind)
		p:SetAttribute("YardFX",kind)
		return p
	end
	local function sign(cf,w,h,text,c,bg)
		local p=part("Letreiro",V(w,h,.19),cf*A(0,180,0),bg or tar,metal)
		local g=Instance.new("SurfaceGui")
		g.Face,g.CanvasSize,g.LightInfluence=Enum.NormalId.Front,Vector2.new(w*24,h*24),.24
		g.Parent=p
		local l=Instance.new("TextLabel")
		l.BackgroundTransparency,l.TextScaled,l.Font=1,true,Enum.Font.GothamBlack
		l.Size,l.Position=UDim2.fromScale(.94,.86),UDim2.fromScale(.03,.07)
		l.TextColor3,l.Text,l.Parent=c,text,g
		return p
	end
	local function oil(x,z,s)
		for i,a in {{0,0,4.1},{1.7,.5,2.7},{-2.4,-.7,.75}} do
			local o=disk(x+s*a[1],.082+i*.009,z+s*a[2],s*a[3],.04,tar,M.Glass,up,"Óleo")
			o.Reflectance,o.CastShadow=.27,false
		end
	end
	local function cable(a,b,sag,lamp)
		local mid=(a+b)/2-V(0,sag,0)
		local last=a
		for i=1,4 do
			local t=i/4
			local pt=a:Lerp(b,t)-V(0,4*t*(1-t)*sag,0)
			fx(rod(last,pt,.12,tar,M.Rubber,"Cabo"),"Wire")
			last=pt
		end
		if lamp then
			rod(mid,mid-V(0,1,0),.12,iron)
			disk(mid.X,mid.Y-1,mid.Z,1.8,.36,oxide,rust)
			fx(disk(mid.X,mid.Y-1.48,mid.Z,1,.75,hot,neon,up,"Pendente"),"Lamp")
		end
	end
	local function arc(x,y,z)
		for _,s in sides do
			rod(V(x+s*1.1,y+.7,z-.36),V(x+s*.62,y,z),.14,s==1 and oxide or tar,M.Rubber)
			if s==-1 then
				local a=fx(box("Contato",x-.62,y,z,.16,.16,.16,hot,neon),"Arc")
				a:SetAttribute("Gap",1.24*k)
			end
		end
	end
	-- Biblioteca de desmanche. Juntas e luvas são usadas também nas figuras completas.
	local function gear(c)
		disk(0,0,0,3.5,.52,c,rust,front)
		disk(0,0,.08,2.24,.58,iron,plate,front)
		disk(0,0,.12,1.05,.68,tar,metal,front)
		for i=0,5 do box("Dentes",0,0,0,.5,4.12,.35,c,rust,A(0,0,i*30)) end
	end
	local function piston(c)
		disk(0,0,0,.94,3.5,c,metal)
		disk(0,1.82,0,1.1,.35,iron,plate)
		disk(0,2.96,0,.52,2.35,steel,metal)
		disk(0,4.26,0,1.18,.72,iron,metal,front)
		fx(disk(0,-1.72,0,1.04,.32,tar,metal),"Drip")
	end
	local function engine(c)
		box("Bloco",0,0,0,3.8,2.4,2.1,iron,rust)
		for i=-1,1 do
			disk(i*1.12,.86,0,1,1.86,c,metal,A(18,0,90))
			disk(i*1.12,-.13,1.1,.84,.48,steel,plate,front)
		end
		fx(disk(1.56,1.41,-.62,.52,1.4,tar,metal),"Steam")
	end
	local function head(c,mode,style)
		box("Crânio",0,0,0,3.45,2.68,2.8,c,rust)
		box("Viseira",0,.1,1.41,3.25,1.03,.38,tar)
		box("Maxilar",0,-1.06,1.21,2.36,.92,1.17,iron,plate,A(-9,0,0))
		box("Elmo",-.12,1.33,-.04,3.18,.59,2.73,c,metal,A(3,0,style==2 and -12 or 5))
		for _,s in sides do
			disk(1.69*s,0,0,1.92,.55,iron,plate,F())
			disk(1.98*s,0,0,1.12,.13,oxide,rust,F())
			box("Testa",s*.84,.69,1.49,1.94,.45,.56,c,metal,A(0,0,s*13))
			local on=mode and (s==1 or mode=="Live")
			local eye=box("Óptica",s*.78,.12,1.64,1.02,.31,.13,on and (mode=="Live" and ice or alert) or iron,on and neon or metal,A(0,0,s*9))
			if on then fx(eye,mode) end
		end
		for j=-1,1 do box("Respiro",j*.49,-1.03,1.82,.21,.56,.12,tar) end
		if style==1 then
			box("Crista",0,1.59,-.2,.58,1,2.7,brass,plate,A(10,0,0))
		elseif style==3 then
			for _,s in sides do rod(V(s*1.65,.63,0),V(s*2.32,2.42,-.45),.42,brass,rust) end
		end
	end
	local function fist(c,open)
		disk(0,-.32,0,1.96,.86,iron,plate)
		box("Palma",0,.94,0,2.36,1.94,1.48,c,rust)
		for i=-1,2 do
			local x=(i-.5)*.56
			box("Falange",x*(open and 1.34 or 1),2.08,0,.5,open and 2.03 or 1.05,1.04,steel,metal,A(-8,0,open and -x*22 or 0))
			box("Garra",x*(open and 1.6 or 1),open and 3.15 or 2.01,.58,.5,.78,1.08,iron,plate,A(open and -49 or 0,0,0))
		end
		box("Polegar",-1.38,1,.45,.74,1.69,1,c,metal,A(15,0,37))
	end
	local function torso(c,id)
		box("Longarina",0,0,-.68,6,4.8,2.63,iron,plate)
		for _,s in sides do
			box("Costela",s*2.12,.68,.88,2.24,3.1,1.46,c,rust,A(0,-s*14,s*18))
			box("Faixa",s*2.26,.96,1.67,1.85,.38,.1,bone,metal,A(0,-s*14,s*18))
			disk(s*3.57,1.28,0,3.05,1.46,c,metal,F(),"Ombreira")
			disk(s*4.34,1.28,0,1.95,.26,tar,plate,F())
			rod(V(1.34*s,-1.51,.95),V(.97*s,-.46,1.41),.19,s>0 and red or blue,M.Rubber)
			rod(V(1.34*s,-1.51,.95),V(s*.52,-2.25,1.14),.19,s>0 and red or blue,M.Rubber)
		end
		disk(0,.55,1.09,2.5,1.16,tar,plate,front)
		disk(0,.55,1.63,1.9,.32,steel,metal,front)
		local core=disk(0,.55,1.83,1.29,.16,id and ember or oxide,id and neon or rust,front,"Núcleo")
		if id then
			fx(core,"Fault")
			sign(F(0,-1.75,1.42),2.45,1.35,id,bone)
		end
		arc(0,-.67,1.94)
	end
	local function leg(c)
		disk(0,-1,0,1.86,2.62,iron,plate)
		disk(0,-2.36,0,2.18,2.27,c,rust,F(),"Joelho")
		for _,s in sides do disk(.63*s,-4,0,.56,2.94,steel,metal) end
		box("Caneleira",0,-4.15,.47,1.66,2.44,1.19,c,metal)
		box("Bota",0,-5.94,.6,2.43,1.6,3.38,iron,plate)
		box("Biqueira",0,-5.83,2.01,2.38,.97,.85,c,rust,A(14,0,0))
	end
	local function arm(c,angle,open)
		disk(0,-1.4,0,1.58,3.07,steel,metal)
		disk(0,-2.81,0,2,2.23,iron,metal,F())
		group(F(0,-2.8,0)*A(angle or -25,0,0),1,function()
			disk(0,-1.63,0,2.42,2.56,c,rust)
			disk(0,-2.44,0,2.51,.41,bone,metal)
			group(F(0,-3,0)*A(0,0,180),1,fist,c,open)
		end)
	end
	local function hero(name,cf,scale,c,id,pose)
		local old=parent
		parent=folder(name,old)
		parent:SetAttribute("Champion",id)
		group(cf,scale,function()
			torso(c,id)
			disk(0,2.7,0,1.7,1.5,tar,plate)
			group(F(.21,4.37,.58)*A(24,pose*8-17,-17),1,head,c,pose==1 and "Crown" or pose==4 and "Live" or nil,pose%3+1)
			box("Bacia",0,-3,0,4.88,1.5,2.69,c,rust,A(0,7,3))
			for _,s in sides do
				local hip=pose==1 and -69 or (pose==3 and s==1 and -118 or -12+s*16)
				group(F(s*1.27,-3.61,0)*A(hip,14*s,13*s),1,leg,c)
				local raised=pose==5 and s==1
				group(F(s*3.8,1,0)*A(-14,0,s*(raised and 152 or pose==1 and 12 or 48)),1,arm,c,raised and -8 or -63+s*19,s==-1)
			end
		end)
		parent=old
	end
	local function tire()
		disk(0,0,0,3.36,1.01,tar,M.Rubber)
		disk(0,.03,0,1.96,1.08,iron,plate)
		disk(0,.06,0,1.1,1.12,tar)
	end
	local function barrel(fire)
		disk(0,1.86,0,2.66,3.72,oxide,rust)
		for _,y in {.36,2.92,3.7} do disk(0,y,0,2.8,.18,iron,metal) end
		fx(disk(0,3.8,0,2.38,.12,fire and ember or tar,fire and neon or metal),fire and "Fire" or "Drip")
		if not fire then oil(.76,1.48,.87) end
	end
	local function car(c)
		box("Chassi",0,1.83,0,7,2.7,13,c,rust)
		box("Vidros",0,3.83,-.65,6,2.19,6.8,tar,metal,A(6,0,0))
		box("Teto",0,4.97,-.98,6.44,.42,7,c,rust,A(5,0,-4))
		box("Grade",0,1.81,6.62,5.5,1,1,iron,plate)
		for _,s in sides do
			rod(V(s*3,3,3.52),V(s*3,5,2.38),.31,steel)
			for _,t in sides do disk(3.46*s,1,4*t,2.88,.9,tar,M.Rubber,F()) end
		end
	end
	local function turbine()
		disk(0,0,0,6.3,3.1,oxide,rust,front,"Turbina")
		disk(0,0,1.51,5.77,.25,tar,metal,front)
		for i=0,8 do
			part("Pá de turbina",V(1.09,2.11,.17),F(0,0,1.71)*A(0,0,40*i)*F(0,1.51,0)*A(0,35,24),steel,metal)
		end
		disk(0,0,1.97,1.51,.98,brass,plate,front)
	end
	local function helix(chain)
		local prev
		for i=0,16 do
			local a=i*math.pi/2
			local v=V(math.cos(a)*.77,i*.22,math.sin(a)*.77)
			if chain then
				if i%2==0 then disk(0,i*.47,0,1.38,.28,iron,plate,i%4==0 and F() or front,"Elo") end
			elseif prev then rod(prev,v,.21,steel,metal,"Mola") end
			prev=v
		end
	end
	local junk={gear,head,engine,fist,piston,tire,torso,leg,arm}
	local function heap(x,z,r,h,n)
		-- Degraus sobrepostos e placas inclinadas na borda quebram a silhueta.
		local rows=math.ceil(h/6)
		for j=1,rows do
			local d=r*2*(1-.73*(j-1)/rows)
			disk(x,(j-.56)*h/rows,z,d,h/rows*1.3,j%2==0 and clay or iron,M.Slate,up,"Lastro")
			local count=math.ceil(n*(rows-j+1)/(rows*(rows+1)/2))
			for i=1,count do
				local a=(i+rnd(-.28,.28))*math.pi*2/count+j*2
				local cf=F(x+math.cos(a)*d*.42,(j-rnd(.13,.75))*h/rows,z+math.sin(a)*d*.42)
				local c=pick(paint)
				part("Couraça",V(rnd(3,7),rnd(2.8,5.5),rnd(4,8)),cf*A(rnd(-37,46),rnd(0,180),rnd(-45,48)),c,i%3==0 and plate or rust)
				if i%(r>20 and 4 or 8)==0 then
					group(cf*F(0,2,0)*A(rnd(-56,53),rnd(-180,180),rnd(-90,90)),rnd(.71,1.6),junk[1+(i+j*5)%#junk],c)
				else
					part("Lâmina",V(rnd(2,5),.45,rnd(6,10)),cf*F(0,1,0)*A(rnd(-50,55),i*53,rnd(-39,49)),pick({iron,oxide,steel}),plate)
				end
			end
		end
		-- Volume simples contra a travessia do miolo. A decoração não participa de consultas.
		local b=box("Miolo",x,h*.36,z,r*1.26,h*.83,r*1.26,tar,metal,nil,true)
		b.Transparency,b.CastShadow=1,false
	end
		-- O pátio é um setor de uma planta maior. As faixas de chão atravessam as
	-- aberturas da cerca e os relevos se sobrepõem até nos cantos e em vista alta.
	parent=folder("F_Horizonte")
	local nearDust,slag,distant=hex("825D47"),hex("59483F"),hex("8F7770")
	box("Pátio",0,-1,0,200,2,184,hex("8A6649"),M.Ground,nil,true)
	box("Planície",0,-9.08,0,2048,18,2048,nearDust,M.Ground)
	-- Dois anéis assimétricos. Cada faixa se prolonga abaixo do solo.
	local function ridge(count,radius,width,depth,low,high,color,name)
		for i=1,count do
			local h=rnd(low,high)
			local angle=(i+rnd(-.08,.08))*360/count
			local tilt=rnd(19,57)*(i%2==0 and 1 or -1)
			local peak=(width*math.sin(math.rad(math.abs(tilt)))+width*.89*math.cos(math.rad(tilt)))*.5
			local cf=A(0,angle,0)*F(0,h-peak,-radius+rnd(-15,15))*A(rnd(-6,6),rnd(-9,9),tilt)
			local c=color:Lerp(clay,rnd(.03,.30))
			part(name,V(width,width*.89,depth),cf,c,M.Slate)
		end
	end
	ridge(32,484,268,169,105,159,distant,"Serra")
	ridge(24,300,135,94,29,74,hex("725951"),"Escória")
	-- Terceiro plano baixo tapa os vales quando a câmera se afasta acima das pilhas.
	for i=0,11 do
		local cf=A(0,30*i,0)*F(0,12,-769)*A(0,0,3*math.sin(i*4))
		part("Espigão",V(455,204,80),cf,hex("A38470"),M.Slate)
	end
	-- Pontos de fuga distintos nos quatro lados. As aberturas têm defensas baixas.
	-- Norte: usina e correia. Leste: triagem. Sul: ferrovia. Oeste: tanques.
	local walls={
		{2,1,0,1,0,0,2,3,1},
		{1,0,0,2,1,0,2,1,2},
		{2,1,2,0,0,0,1,1,2},
		{1,2,0,0,1,2,0,0,1},
	}
	local function conveyor(x,z,length,angle)
		group(F(x,0,z),1,function()
			local rise=math.sin(math.rad(angle))*length
			local span=math.cos(math.rad(angle))*length
			for _,t in {0,.48,1} do
				local h=9+rise*t
				box("Cavalete",span*(t-.5),h*.5,0,2.5,h+1,6.5,iron,plate)
			end
			box("Esteira",0,9+rise*.5,0,length+7,3.6,9,tar,plate,A(0,0,angle))
			box("Saia",0,9+rise*.5,4.7,length+7,1.24,.6,brass,rust,A(0,0,angle))
			box("Britador",span*.5,10+rise,0,14,12,16,oxide,rust)
			box("Boca",span*.5,17+rise,0,19,3.5,19,iron,plate)
			for i=0,3 do
				local start=i*.24
				rod(V(span*(start-.5),i%2==0 and 0 or 9+rise*start,2.8),
					V(span*(start-.26),i%2==0 and 9+rise*(start+.24) or 0,2.8),1.1,iron)
			end
		end)
	end
	local function shed(x,z,w,h,c)
		box("Galpão",x,h/2-.5,z,w,h+1,39,c,rust)
		for _,s in sides do
			box("Água do telhado",x+s*w*.25,h+3,z,w*.53,1.55,44,iron,plate,A(0,0,-s*11))
		end
		box("Veneziana",x,h*.77,z+19.6,w*.87,3,.46,tar)
		box("Doca",x-w*.17,h*.3,z+19.7,w*.26,h*.61,.39,iron,plate)
		for i=-2,2 do box("Coluna",x+w*.213*i,h*.5,z+20,.88,h,1.33,tar,plate) end
		box("Luz da doca",x-w*.17,h*.65,z+19.94,w*.22,.49,.62,hot,neon)
	end
	for j=0,3 do
		local dist=j%2==0 and 92 or 100
		group(A(0,90*j,0)*F(0,0,-dist),1,function()
			local fence=box("Limite",0,14,0,202,30,1,tar,metal,nil,true)
			fence.Transparency=1
			for i,h in walls[j+1] do
				local x=22*(i-5)
				if h==0 then
					box("Defensa",x,1.48,-.73,22.1,3.2,2.9,slag,M.Concrete)
					box("Faixa",x,2.18,.76,20.4,.61,.16,brass,metal)
					box("Balizador",x+10.6,3.37,-.6,.62,6.8,.7,oxide,rust)
				else
					for row=1,h do
						local y=4.5+(row-1)*9
						local c=pick(paint)
						group(F(x+rnd(-.36,.36),y,-6)*A(0,rnd(-5,5),rnd(-1,1)),1,function()
							box("Contêiner",0,0,0,21.85,9,10,c,rust)
							box("Travessa",0,4.06,5.09,22,.47,.42,iron)
							if (i+row+j)%4==0 then sign(F(0,0,5.15),7.3,3.24,"SS / "..(i*7+j),bone,c) end
						end)
					end
				end
			end
			rod(V(-98,5,-1),V(98,5,-1),.14,tar)
			-- Via anelar: estradas e trilhos prosseguem até o próximo setor.
			box("Via de serviço",0,-.053,-21,315,.09,22,clay,M.Mud)
			for _,s in sides do box("Trilho",0,.16,-21+s*3.6,306,.49,.47,steel,metal) end
			for i=-3,3 do
				local x=i*52+rnd(-7,7)
				local h=rnd(15,42)
				local z=-rnd(93,126)
				box("Fardo",x,h-48,z,76,59,54,pick({slag,clay,iron}),M.Slate,A(5,rnd(-18,18),rnd(29,61)))
				box("Prensado",x+8,h*.55,z+9,38,17,26,pick({iron,oxide,slag}),rust,A(-17,i*38,rnd(-34,34)))
				box("Viga solta",x-7,h*.62,z+16,41,5.5,13,i%2==0 and oxide or iron,plate,A(i*17,i*39,32-9*i))
			end
			if j==0 then
				shed(36,-75,68,33,hex("6C4234"))
				conveyor(-13,-44,83,19)
				-- Pórtico sobre o alimentador. O vão preserva a leitura da chaminé.
				for _,s in sides do
					box("Torre",s*24-37,22,-66,4,45,6,oxide,rust)
					rod(V(s*24-37,29,-66),V(s*12-37,44,-66),1.9,iron)
				end
				box("Ponte rolante",-37,45,-66,69,5.1,7.6,brass,rust)
				box("Cabine",-46,40,-66,11,7,9,iron)
				rod(V(-46,38,-66),V(-46,24,-66),.5,tar)
				disk(-46,23,-66,10,3,tar,plate)
			elseif j==1 then
				shed(44,-76,72,22,hex("596269"))
				conveyor(-26,-53,92,23)
				-- A pilha de eixos aguarda o britador.
				for i=0,5 do
					local h=i%3
					local x=-21+18*(i//3)+h*2.5
					disk(x,4+h*7,-40,8,17,h==1 and oxide or iron,rust,front)
					disk(x,4+h*7,-31.3,5.5,.62,tar,plate,front)
				end
			elseif j==2 then
				shed(-57,-67,89,28,hex("514947"))
				for i=-2,2 do
					local x=32*i+8
					box("Vagão",x,7.1,-21,30.3,9.5,11,i%2==0 and oxide or iron,rust)
					box("Chassi",x,2.56,-21,32,1.83,11.4,tar,plate)
					for _,s in sides do disk(x+9*s,1.9,-16.22,3.6,2.4,tar,metal,front) end
					box("Carga",x,11.6,-21,23,4,9,slag,M.Slate,A(7,3,i*6))
				end
				for i=-1,1 do
					box("Poste",56*i,17,-34,.92,34,1.05,tar)
					box("Cruzeta",56*i,32,-34,1.1,1,9,iron)
				end
				for _,s in sides do
					rod(V(-56,32,-34+s*3),V(56,32,-34+s*3),.21,tar)
				end
			else
				for i=1,4 do
					local h=22+i*5
					local x=i*24-68
					disk(x,h*.5,-53,21,h+1,i%2==1 and iron or slag,metal)
					disk(x,h-4,-53,21.4,3,oxide,rust)
					disk(x,h+1,-53,22,1.38,tar,plate)
				end
				rod(V(-85,18,-39),V(88,18,-39),3.4,iron)
				for _,x in {-85,-39,26,88} do rod(V(x,18,-39),V(x,0,-39),2.7,iron) end
				shed(74,-68,51,31,oxide)
			end
		end)
	end
	for i,a in {{-71,-180,57},{54,-165,70},{66,-171,62},{-165,52,74},{177,66,53},{42,166,48}} do
		local x,z,h=a[1],a[2],a[3]
		disk(x,h/2,z,9,h+.7,iron,rust)
		for j=1,2 do disk(x,h-j*5,z,9.32,2,oxide,metal) end
		fx(disk(x,h,z,9.4,1,tar,metal),"Stack")
	end
	skyline(F(98,0,-162)*A(0,200,0),60,60)
	skyline(F(-141,0,-92)*A(0,40,0),54,55)
	skyline(F(145,0,12)*A(0,-26,0),48,43)

-- Entrada: a moldura deixa livre a linha de visão até o cinturão do campeão.
	parent=folder("A_Portão")
	portal(F(-21,0,68)*A(0,32,0),"Shop")
	for _,s in sides do
		group(F(s*15,0,52),1,function()
			box("Pilar",0,13.5,0,3.2,27,4,oxide,rust,nil,true)
			for _,t in sides do box("Perfil",t*1.52,13.5,2,.36,27,.54,iron,plate) end
			for i=1,4 do box("Perigo",0,1.3*i,2.08,2.93,.55,.15,brass,metal,A(0,0,19)) end
			rod(V(0,17,0),V(-s*7,24,0),1.22,steel)
			for i=1,5 do
				local x=i*6*s
				box("Mourão",x,4,0,.44,8,.44,iron)
				for _,t in sides do
					rod(V(x-6*s,4+3*t,0),V(x,4-3*t,0),.08,steel)
					rod(V(x,8,0),V(x+t*.46,8.55,.2),.1,iron)
				end
			end
			for i=1,5 do rod(V(0,i*1.6,0),V(30*s,i*1.6,0),.1,steel) end
		end)
	end
	box("Viga",0,24.7,52,37,3.2,4,iron,plate)
	group(F(0,24.6,54.3)*A(0,0,-4),1,function()
		for i=-3,3 do
			box("Remendo",4.6*i,0,0,4.8,6+rnd(0,1),.5,i%2==0 and oxide or brass,rust,A(0,0,rnd(-4,4)))
			for _,s in sides do disk(i*4.6,2.76*s,.3,.32,.18,steel,metal,front) end
		end
		sign(F(0,0,.67),30.7,5.05,"F E R R O   V E L H O",bone,hex("4B3027"))
		for _,x in {-10,10} do
			rod(V(x,3,0),V(x,4.1,2.5),.33,iron)
			fx(box("Farol",x,3.69,2.48,3,.44,.78,hot,neon,A(-21,0,0)),"Lamp")
		end
	end)
	group(F(-26,0,55)*A(0,14,0),1,function()
		box("Guarita",0,4.62,0,10,9.25,7,blue,rust,nil,true)
		box("Telha",0,9.43,0,12,.56,9,iron,plate,A(0,0,-5))
		box("Janela",0,6,3.51,8,3,.14,brass,neon)
		for i=-2,2 do box("Grade",i*1.4,6,3.62,.18,3.1,.21,iron) end
		fx(sign(F(0,2.76,3.65)*A(0,0,6),7.6,2,"PESO  /  09",bone),"Sheet")
	end)
	group(F(16,10,52),.74,arm,red,-48,false)
	sign(F(17,7,54)*A(0,0,8),10,2.7,"CAVAS   01–04",tar,brass)
	-- Colina central e cinco histórias.
	parent=folder("B_ÚltimoRound")
	heap(0,-10,24,21,68)
	hero("Monarca",F(0,28,-11)*A(-14,-9,-8),2.52,brass,"01",1)
	hero("Sirene",F(-53,2,38)*A(85,34,7),1.49,red,"27",2)
	hero("Carbono",F(57,2,38)*A(-81,-28,14),1.63,blue,"63",3)
	hero("Ferrovia",F(-62,2.7,-47)*A(14,36,81),1.73,paint[4],"44",4)
	hero("Sete Vidas",F(57,.28,-52)*A(-24,-28,-23),1.94,red,"07",5)
	-- Placas de ringue reaproveitadas como identificação dos lotes.
	sign(F(0,5,17.3)*A(0,0,-7),15.4,3.25,"01   MONARCA   /   INVICTO",bone)
	for i,a in {
		{-49,47,32,"27   SIRENE","VENCEU COM UM SÓ BRAÇO"},
		{53,48,-35,"63   CARBONO","ÚLTIMA LUTA   /   12 ROUNDS"},
		{-54,-39,48,"44   FERROVIA","RECUSOU O CONSERTO"},
		{54,-43,-43,"07   SETE VIDAS","REBOBINADO SEIS VEZES"},
	} do
		group(F(a[1],0,a[2])*A(0,a[3],i%2==0 and 4 or -6),1,function()
			box("Estaca",0,2,0,.48,5,.42,oxide,rust)
			sign(F(0,4.1,.29),8.9,1.94,a[4],bone,iron)
			sign(F(.3,2.42,.35)*A(0,0,4),9.4,1.26,a[5],tar,brass)
		end)
	end
	for _,s in sides do rod(V(5*s,0,17),V(5*s,6,17),.45,iron) end
	parent=folder("D_Corredores")
	for _,s in sides do
		for i,a in {{55,-11,14,16},{75,54,16,19},{80,-69,15,23},{43,78,11,12},{25,-74,12,14}} do
			heap(a[1]*s,a[2]+s*3,a[3],a[4]+s*2,12)
		end
		for _,z in {-20,-7,4} do
			cable(V(15*s,15,z),V(52*s,16,z-3),rnd(2,4.2),z==-7)
			local t=disk(s*rnd(29,36),.14,z,2.72,.34,iron,plate)
			fx(t,"Steam")
			fx(box("Fenda",s*42,4,z,.35,.42,6,ice,neon,A(6,0,4)),"Live")
		end
		group(F(s*46,2.3,-6)*A(0,-s*76,0),.82,torso,blue)
		group(F(s*66,.36,19)*A(-10,s*57,-11),1.23,car,pick(paint))
		group(F(65*s,1,-29)*A(6,22,7),1,barrel,false)
		group(F(42*s,1.4,12)*A(0,0,89),1,helix,false)
	end
	heap(0,-64,12,12,18)
	heap(82,4,12,17,21)
	group(F(12,2,50)*A(-8,-36,21),.97,turbine)
	group(F(-11,1.33,56)*A(-14,26,14),.85,gear,brass)
	group(F(-10,.47,58),.77,tire)
	group(F(10,.31,57)*A(0,-17,-11),.78,barrel,false)
	-- Guardião reaproveitado como poste e marco de pista.
	group(F(45,7,54)*A(0,-35,-6),1.2,torso,red,"19")
	group(F(45,5,54)*A(0,0,7),1,leg,red)
	rod(V(45,0,54),V(45,15,54),.77,iron)
	cable(V(45,15,54),V(30,8,52),2,true)
	rod(V(-48,0,55),V(-48,8,55),.6,oxide,rust)
	group(F(-48,8,55)*A(13,49,-19),1.2,head,brass,"Fault",3)
	-- Área de serviço com contêiner aberto, pórtico de corrente e bancada.
	parent=folder("E_Mecânico")
	group(F(-84,0,-2)*A(0,83,0),1,function()
		box("Fundo",0,6,-5,27,12,1,blue,rust,nil,true)
		box("Teto",0,12,0,28,.8,12,blue,plate)
		for _,s in sides do
			box("Parede",13*s,6,0,.8,12,11,blue,rust,nil,true)
			box("Porta",15*s,6,7,.6,12,6,oxide,rust,A(0,s*46,0))
			box("Tampo",s*5.7,3.2,0,10,.5,4,steel,plate,nil,true)
			for _,t in sides do box("Pé",s*5.7+4*t,1.6,0,.52,3,3,iron) end
			fx(box("Tubo de luz",s*5.7,10.8,1,7,.31,.43,hot,neon),"Lamp")
			for i=1,6 do
				local x=s*(1.1+1.5*i)
				rod(V(x,5,-4.4),V(x,7.5,-4.4),.28,steel)
				disk(x,7.6,-4.4,.83,.3,brass,metal,front)
			end
		end
		sign(F(0,12,5.99),19,3.3,"MACACO   •   SOLDA",bone,red)
		group(F(6,4.5,0),.78,engine,red)
		group(F(-6,4.74,0)*A(0,-14,11),.91,head,blue,"Live",1)
		arc(-2,4.62,1.22)
		for i=1,3 do box("Caixote",9,i*1.84-1,8,4,1.81,3,clay,M.WoodPlanks,A(0,i*6,0)) end
		box("Mastro",13,10,12,2,20,2,brass,rust,nil,true)
		box("Lança",6,19,12,19,1.6,2,brass,plate,A(0,0,-6))
		rod(V(13,11,12),V(2,19,12),1,iron)
		group(F(0,12,12),1,helix,true)
		group(F(0,10,12)*A(0,0,-8),.9,arm,brass,-5,true)
	end)
	-- As quatro clareiras são referências visuais. A mineração usa o pátio inteiro.
	local pits=folder("C_Cavas")
	local locs={{-25,31,"Luva"},{25,31,"Bigorna"},{-35,-44,"Dínamo"},{35,-44,"Coroa"}}
	for j,loc in locs do
		local x,z=loc[1],loc[2]
		local s=x>0 and 1 or -1
		parent=folder("0"..j.."_"..loc[3],pits)
		parent:SetAttribute("Centro",V(x,0,z))
		local sand=disk(x,.005,z,39,.05,hex("A78058"),M.Sand)
		sand.CastShadow=false
		for i=1,6 do
			local a=i*math.pi/3+j
			local px,pz=x+math.cos(a)*18,z+math.sin(a)*18
			disk(px,.023+i*.003,pz,rnd(5,10),.05,i%2==0 and clay or hex("805E41"),M.Mud)
			if i%2==0 then
				box("Base",px,.23,pz,1.56,.32,1.56,tar,M.Rubber)
				for h=1,3 do disk(px,.17+.59*h,pz,1.5-.32*h,.62,h==2 and bone or ember,metal) end
			end
		end
		for i=1,3 do group(F(x+16*s,.55+(i-1)*1.04,z)*A(i*2,6,-i*3),1,tire) end
		for _,t in sides do
			rod(V(x+t*10,0,z-16),V(x+t*10,12,z-16),.39,iron)
		end
		cable(V(x-10,12,z-16),V(x+10,12,z-16),2.1,true)
		sign(F(x+10*s,6,z-15.6)*A(0,0,-7*s),8,2.62,"0"..j.."   "..loc[3]:upper(),tar,brass)
		group(F(x+14*s,0,z+9),1,barrel,true)
		local buried=({fist,leg,head,gear})[j]
		local pose=({A(0,26,12),A(0,31,151),A(0,30,62),A(-16,18,0)})[j]
		group(F(x-14*s,.41,z+8)*pose,j==2 and .87 or 1.44,buried,pick(paint),j==1 or nil)
	end
	-- Rastros de rodagem, poças, vergalhões e peças menores nos intervalos.
	parent=folder("Piso")
	for _,s in sides do
		for i=0,29 do
			local z=82-i*4.84
			local x=s*(3.8+math.clamp((55-z)*.64,0,28))
			box("Sulco",x,.076,z,1.17,.04,5.42,clay,M.Mud,A(0,z<55 and z>11 and -s*32 or 0,0))
			if i%3==0 then box("Banda",x,.105,z,.38,.04,2.41,hex("47352C"),M.Slate,A(0,s*57,0)) end
		end
		for i=1,6 do
			local x,z=s*rnd(5,77),rnd(-70,73)
			oil(x,z,rnd(.6,1.6))
			box("Arrasto",x,.089,z,.26,.035,rnd(5,14),tar,M.Slate,A(0,i*65,0))
		end
	end
	for i=1,122 do
		local x,z=rnd(-91,91),rnd(-86,86)
		if math.abs(x)<9 and z>20 or x*x+(z+10)^2<520 then continue end
		local near=false
		for _,loc in locs do
			if (x-loc[1])^2+(z-loc[2])^2<18^2 then near=true break end
		end
		if near then continue end
		local cf=F(x,.27,z)*A(rnd(-21,19),i*137,rnd(-21,19))
		if i%13==0 then
			group(cf*A(0,0,78),rnd(.48,.98),junk[(i/13)%#junk+1],pick(paint))
		else
			local pipe=i%3==0
			part(pipe and "Vergalhão" or "Chapa",pipe and V(rnd(3,7),.32,.32) or V(rnd(.55,2.7),.32,rnd(.6,3.5)),cf,pick(paint),pipe and metal or rust,pipe)
		end
	end
	for _,v in {V(-6,2,48),V(31,2,-15),V(-38,2,-21)} do
		group(F(v)*A(0,42,66),1,piston,brass)
		oil(v.X,v.Z,.72)
	end
	-- Monta as pilhas em coordenadas locais e espalha também a prévia do editor.
	local deposits=folder("Depositos")
	for i=1,20 do
		parent=Instance.new("Model")
		parent.Name="Pilha"..i
		parent.Parent=deposits
		local px,pz=0,0
		disk(px,.068,pz,7,.094,clay,M.Mud)
		disk(px,.126,pz,5.8,.05,tar,M.Slate)
		local node=box("Node"..i,px,.94,pz,2.96,1.8,2.42,oxide,rust,A(-8,31*i,16))
		node.CanQuery=true
		parent.PrimaryPart=node
		
		fx(node,"Ore")
		data.nodes[i]=node
		for h=1,4 do
			local angle=h*math.pi*.5
			box("Entulho",px+math.cos(angle)*2,.42,pz+math.sin(angle)*2,1.72,1.17,1.34,pick(paint),h%2==0 and rust or plate,A(h*19,14*i,37*h))
		end
		local shape=({gear,fist,engine,tire,head})[(i*3)%5+1]
		group(F(px,1.51,pz)*A(-21,26*i,-19*i),.69,shape,pick(paint))
	end
	terrace(yard)
	local layout=require(script.Parent.MineLayout).new(data.nodes,rng,game:GetService("ServerStorage"))
	for _,node in ipairs(data.nodes) do assert(layout.place(node,{}),"Sem espaço para "..node.Name) end
end
return {build=build,terrace=terrace}
