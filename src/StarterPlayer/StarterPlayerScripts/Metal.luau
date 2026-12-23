-- Material da liga. Recortes de UiLook (Atlas e ArtIds, kit-v0.1.138-rc).
-- As medidas do efeito são locais ao painel, inclusive com UIScale e insets.
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local V,U,S,P=Vector2.new,UDim2.new,UDim2.fromScale,UDim2.fromOffset
local mid=V(.5,.5)
local H=Color3.fromHex
local sprites={
	cog={2,261,251,137,138},spark={2,329,826,24,65},steel={3,592,716,288,40},
	beam={1,0,937,512,48},flare={1,774,419,224,224},ring={1,451,419,320,320},
	glow={1,323,742,192,192},rays={1,0,0,448,448},hoop={1,774,646,224,224},
	puff={1,451,0,104,104},shine={1,518,873,80,80},streak={1,748,934,256,44},
}
local sheets={"rbxassetid://84406353688505","rbxassetid://136230730517509","rbxassetid://136441607507922"}
local works="rbxassetid://102643292561317"
local function ease(t) return 1-(1-t)^3 end
local function clamp(t) return math.clamp(t,0,1) end
local function smooth(t) t=clamp(t) return t*t*(3-2*t) end

return function(W,casing)
	local M={}
	local F,make=W.frame,W.make
	local light,fire=W.ice,W.hot
	local jobs={}
	local running,elapsed=nil,0
	local reduced=false
	pcall(function() reduced=Gui.ReducedMotionEnabled end)
	local enabled=true
	function M.motion() return enabled and not reduced end
	function M.set(value) enabled=value end
	-- Um relógio para todas as camadas. Sem conexões por botão nem partículas
	-- acumuladas em painéis reconstruídos enquanto chega um perfil.
	local function tick(dt)
		elapsed+=dt
		if elapsed<1/(Input.TouchEnabled and 30 or 60)-.001 then return end
		dt,elapsed=elapsed,0
		for i=#jobs,1,-1 do
			local job=jobs[i]
			local dead=not job.root.Parent
			job.time+=dt
			local done=dead or not M.motion() or job.time>=job.length
			if not dead and (done or job.time>=0) then
				local ok,reason=pcall(job.step,done and 1 or job.time/job.length,job.time,done)
				if not ok then
					done=true
					warn("[Steel Scrap] Efeito interrompido",job.root.Name,reason)
				end
			end
			if done then
				if job.dispose and not dead then job.root:Destroy() end
				table.remove(jobs,i)
			end
		end
		if #jobs==0 then running:Disconnect() running=nil end
	end
	local function play(root,length,step,dispose,delay)
		if not M.motion() then
			if dispose then root:Destroy() else step(1,0,true) end
			return
		end
		table.insert(jobs,{root=root,length=length,step=step,time=-(delay or 0),dispose=dispose})
		if not running then running=Run.Heartbeat:Connect(tick) end
	end
	local function layer(p,name,z)
		return make("Frame",p,{Name=name,BackgroundTransparency=1,Size=S(1,1),ZIndex=z or 0})
	end
	local function sprite(p,id,pos,sz,tint,alpha,z)
		local a=sprites[id]
		return make("ImageLabel",p,{Name=id,Image=sheets[a[1]],BackgroundTransparency=1,
			ImageRectOffset=V(a[2],a[3]),ImageRectSize=V(a[4],a[5]),Position=pos,AnchorPoint=mid,
			Size=sz,ImageColor3=tint or W.paper,ImageTransparency=alpha or 0,ZIndex=z or 1})
	end
	M.sprite=sprite
	local function loop(root,fn)
		if M.motion() then play(root,math.huge,function(_,time,done) if not done then fn(time) end end) end
	end
	local function spin(img,speed)
		loop(img,function(t) img.Rotation=(speed*t)%360 end)
		return img
	end
	M.spin=spin
	-- Mancal do botão principal. O eixo e o rotor giram em sentidos opostos.
	function M.hub(p,x,y,d)
		local pos,sz=P(x,y),P(d,d)
		local rotor=spin(sprite(p,"cog",pos,sz,W.deep,.04),-13)
		local race=sprite(p,"hoop",pos,P(d*.86,d*.86),W.hot,.04)
		local lamp=sprite(p,"glow",pos,sz,light,.4)
		local disc=layer(p,"Rotor",1)
		disc.AnchorPoint,disc.Position,disc.Size=mid,pos,sz
		for i=0,2 do
			local a=math.pi*2*i/3
			sprite(disc,"shine",S(.5+.38*math.cos(a),.5+.38*math.sin(a)),P(d*.16,d*.16),W.paper,.05)
		end
		loop(rotor,function(t)
			lamp.ImageTransparency=.44+.23*math.sin(t*3)
			race.ImageTransparency=.14+.1*math.sin(t*3)
			disc.Rotation=(t*16+52*(math.floor(t/4)+smooth((t%4-.15)/.65)))%360
		end)
	end
	local function mark(p,pos,sz,col,alpha,angle)
		local f=F(p,0,0,0,0,col)
		f.Position,f.Size=pos,sz
		f.BackgroundTransparency,f.Rotation=alpha or 0,angle or 0
		return f
	end
	-- Acabamento de duas peças. A área de toque não se move quando a
	-- chapa interna desce. O aro também sinaliza seleção e equipamento.
	function M.key(obj,base,rim,h)
		local k=math.clamp(h/128,.24,.85)
		if not casing then
			obj.BackgroundTransparency=0
			obj.BackgroundColor3=base
			make("UICorner",obj,{CornerRadius=UDim.new(0,4)})
			W.line(obj,rim,2)
			local stripe=mark(obj,U(.18,0,1,-5),U(.64,0,0,2),rim,.42)
			stripe.ZIndex=0
			W.shade(obj,H("FFFFFF"),H("A6B7C9"))
			return
		end
		obj.BackgroundTransparency=1
		local function shell(name,delta,col)
			local props=table.clone(casing)
			props.Name,props.BackgroundTransparency,props.ImageColor3=name,1,col
			props.Size,props.Position,props.ZIndex=U(1,-2*delta,1,-2*delta),P(delta,delta),0
			props.ScaleType,props.SliceCenter,props.SliceScale=Enum.ScaleType.Slice,Rect.new(52,48,332,76),k
			return make("ImageLabel",obj,props)
		end
		shell("Aro",0,rim)
		return shell("Liga",math.max(2,math.floor(k*5)),base)
	end
	-- Aço escovado do Works. Nove recortes mantêm parafusos circulares em
	-- qualquer razão de aspecto, com o centro escurecido para as legendas.
	function M.case(p,col)
		local w,h=p.Size.X.Offset,p.Size.Y.Offset
		local corner=w>260 and h>180 and 26 or 12
		local group=layer(p,"Blindagem")
		group.Size,group.Position=U(1,4,1,4),P(-2,-2)
		local offsets={0,90,422}
		local rows={0,90,231}
		local pos={UDim.new(),UDim.new(0,corner),UDim.new(1,-corner)}
		local side=UDim.new(0,corner)
		local lengths={side,UDim.new(1,-2*corner),side}
		for i=1,3 do
			for j=1,3 do
				local inner=i==2 and j==2
				make("ImageLabel",group,{Name="Aço",Image=works,BackgroundTransparency=1,
					ImageRectOffset=V(offsets[i],rows[j]),ImageRectSize=V(i==2 and 332 or 90,j==2 and 141 or 90),
					Position=UDim2.new(pos[i],pos[j]),Size=UDim2.new(lengths[i],lengths[j]),
					ImageColor3=inner and H("475A74") or H("ACC0CE"),ImageTransparency=inner and .65 or .07})
			end
		end
		-- Um trilho de emissão e conectores chanfrados no lado do piloto.
		mark(group,U(.12,0,0,2),U(.76,0,0,2),col,.2)
		sprite(group,"beam",S(.42,0),U(.67,0,0,13),col,.15)
		if corner>12 then
			for _,x in {0,1} do
				local mount=mark(group,U(x,x==0 and -3 or -6,.31,0),U(0,9,.38,0),W.deep)
				mark(mount,P(2,3),U(1,-4,1,-6),W.metal)
				for j=1,3 do mark(mount,U(0,3,.1+.29*(j-1),0),U(0,3,.21,0),col,.13) end
			end
		end
	end
	function M.glint(obj,col)
		if not M.motion() or obj:FindFirstChild("Reflexo") then return end
		local f=layer(obj,"Reflexo",3)
		f.ClipsDescendants=true
		f.Size,f.Position=U(1,-12,1,-12),P(6,6)
		local line=sprite(f,"beam",S(-.3,.5),U(0,160,0,37),col,.64)
		line.Rotation=-63
		play(f,.38,function(t)
			line.Position=S(t*1.8-.4,.5)
			line.ImageTransparency=1-math.sin(t*math.pi)*.55
		end,true)
	end
	function M.live(obj,col)
		local f=layer(obj,"LuzPiloto",2)
		local beam=sprite(f,"beam",S(.5,.06),U(.65,0,0,16),col,.25)
		local dot=sprite(f,"shine",S(.2,.06),P(22,22),W.paper,1)
		loop(f,function(t)
			local k=clamp((t%3.6)/1.35)
			beam.ImageTransparency=.38+.26*math.sin(t*3)
			dot.ImageTransparency=1-.92*math.sin(k*math.pi)
			dot.Position=S(.21+.58*k,.06)
			dot.Rotation=k*162
		end)
	end
	-- Dois pinhões em contato, com velocidades inversamente proporcionais ao raio.
	function M.gears(parent,pos,r,color)
		local g=layer(parent,"Redutor",0)
		g.Position,g.Size=pos,P(0,0)
		spin(sprite(g,"cog",P(0,0),P(r,r),color,.27),13)
		spin(sprite(g,"cog",P(.52*r,.35*r),P(.49*r,.49*r),W.rivet,.24),-26.5)
		sprite(g,"glow",P(0,0),P(r,r),color,.5)
		sprite(g,"hoop",P(0,0),P(r*.36,r*.36),W.paper,.42)
		return g
	end
	-- Solda por arco. Os cavacos descrevem parábolas, a fumaça usa os
	-- dezesseis quadros do kit. O anel branco antecede o brilho colorido.
	function M.weld(p,at,col,power)
		if not M.motion() or not p.Parent or #jobs>108 then return end
		power=power or 1
		local f=layer(p,"Solda",8)
		f.Size,f.Position=P(0,0),at
		local flash=sprite(f,"flare",P(0,0),P(0,0),col,.1,3)
		local beam=sprite(f,"beam",P(0,0),P(0,0),W.paper,.12,4)
		local ring=sprite(f,"ring",P(0,0),P(0,0),col)
		local smoke=power>=1 and sprite(f,"puff",P(0,0),P(0,0),W.rivet,.68)
		local pieces={}
		for i=1,math.ceil((Input.TouchEnabled and 7 or 11)*power) do
			local a=math.rad(i*137+16)
			local v=(48+i*29%65)*power
			local x,y=v*math.cos(a),v*math.sin(a)-26*power
			local chip=sprite(f,i%5==0 and "shine" or "spark",P(0,0),P(0,0),i%3==0 and W.paper or i%2==0 and fire or col)
			pieces[i]={chip,x,y,.37+(i%4)*.105}
		end
		play(f,.68,function(t)
			local k=clamp(t*3.6)
			local r=ease(k)*power*135
			flash.Size,flash.ImageTransparency=P(r,r),k
			beam.Size,beam.ImageTransparency=P(2*r,23*power),k
			r=ease(clamp(t*2))*power*122
			ring.Size,ring.ImageTransparency=P(r,r),clamp(t*2.2)
			if smoke then
				local index=math.min(15,math.floor(t*16))
				smoke.ImageRectOffset=V(451+index%4*104,math.floor(index/4)*104)
				smoke.Size,smoke.Position=P(110*power,110*power),P(16*t,-26*t)
				smoke.ImageTransparency=.68+.32*t
			end
			for _,v in pieces do
				local chip,x,y=v[1],v[2],v[3]
				local q=clamp(t/v[4])
				chip.Position=P(x*q,y*q+power*61*q*q)
				chip.Rotation=math.deg(math.atan2(y+power*122*q,x))+90
				local h=(1-q)*power*22
				chip.Size=P(chip.Name=="shine" and h or h*.29,h)
				chip.ImageTransparency=q*q
			end
		end,true)
	end
	-- Retícula giratória em dois eixos de leitura. O feixe atravessa a peça.
	function M.scope(parent,diameter,col)
		local f=layer(parent,"Calibrador",0)
		f.Size,f.Position,f.AnchorPoint=P(diameter,diameter),S(.5,.5),mid
		sprite(f,"glow",S(.5,.5),S(1.45,1.45),col,.24)
		sprite(f,"hoop",S(.5,.5),S(1,1),col,.24)
		local rotor=layer(f,"Disco")
		for j=0,15 do
			local a=j*math.pi/8
			local tick=mark(rotor,S(.5+.452*math.cos(a),.5+.452*math.sin(a)),
				P(j%4==0 and 10 or 5,j%4==0 and 4 or 2),j%4==0 and W.paper or col,.14,j*22.5)
			tick.AnchorPoint=mid
		end
		spin(rotor,-9)
		local scan=sprite(f,"beam",S(.5,.5),U(1.2,0,0,21),col,.1,2)
		loop(scan,function(t)
			local k=t%3/3
			scan.Position=S(.5,.1+.8*k)
			scan.ImageTransparency=1-.9*math.sin(k*math.pi)
		end)
	end
	-- Garras de montagem. A travessa de luz avança até os batentes laterais.
	function M.dock(p,col)
		if not M.motion() then return end
		local rig=layer(p,"Prensa",7)
		local clamps={}
		for i,side in {-1,1} do
			local jaw=F(rig,0,0,14,0,W.deep,3)
			jaw.AnchorPoint=mid
			jaw.Size=U(0,14,.72,0)
			mark(jaw,P(2,2),U(1,-4,1,-4),W.rivet)
			mark(jaw,P(4,5),U(1,-8,1,-10),col)
			for _,y in {.1,.9} do
				local bolt=mark(jaw,U(.5,0,y,0),P(24,13),W.steel)
				bolt.AnchorPoint=mid
				W.line(bolt,W.paper)
			end
			clamps[i]=jaw
			jaw.Position=S(.5+.04*side,.5)
		end
		local bar=sprite(rig,"beam",S(.5,.5),P(0,0),col)
		local hit=false
		play(rig,.44,function(t)
			local q=smooth(t*1.55)
			for i,side in {-1,1} do
				local jaw=clamps[i]
				jaw.Position=S(.5+side*(.04+.46*q),.5)
				jaw.Size=U(0,14,.72*(1-smooth((t-.65)/.35)),0)
			end
			bar.Size,bar.ImageTransparency=U(q,0,0,45),.25+.75*t
			if q==1 and not hit then
				hit=true
				for _,x in {0,1} do M.weld(p,S(x,.5),col,.72) end
			end
		end,true)
	end
	-- A luz ascendente atrás da vitrine substitui a aurora do Winter.
	-- Na bancada aberta só as bordas ficam iluminadas para preservar a pintura.
	function M.factory(parent,edgesOnly)
		local sky=layer(parent,"Fundição",0)
		sky.ClipsDescendants=true
		for i,x in {.06,.94} do
			local col=i==1 and fire or light
			local glow=sprite(sky,"glow",S(x,.84),S(.68,1.5),col,edgesOnly and .93 or .74)
			local shaft=sprite(sky,"beam",S(x,.5),U(1.5,0,0,144),col,.91)
			shaft.Rotation=i==1 and 66 or -66
			loop(glow,function(t)
				glow.ImageTransparency=(edgesOnly and .94 or .77)+.035*math.sin(t*1.65+i)
				shaft.Position=S(x+.045*math.sin(t*.58+i),.45)
			end)
			if not edgesOnly then
				local cog=spin(sprite(sky,"cog",S(x,i==1 and .82 or .18),S(.42,.68),W.rivet,.87),i==1 and 5 or -6)
				cog.ScaleType=Enum.ScaleType.Fit
			end
		end
		local sparks={}
		for i=1,(Input.TouchEnabled and 9 or 22) do
			local s=sprite(sky,"spark",S(.5,1),P(3,7+i%5),i%3==0 and W.paper or fire,1)
			sparks[i]=s
		end
		loop(sky,function(t)
			for i,s in sparks do
				local q=(i*.618+t*(.12+i%4*.03))%1
				local x=i*.371%1
				if edgesOnly then x=(i%2==0 and .87 or 0)+x*.13 end
				s.Position=S(x+.036*q+.012*math.sin(i+t*1.4),1-q*.94)
				s.ImageTransparency=1-math.sin(q*math.pi)*.76
				s.Rotation=16+19*math.sin(i+t*1.4)
			end
		end)
		return sky
	end
	-- Obturador do Works dividido em seis seções, com linguetas alternadas.
	-- A transição é independente da lógica das telas e nunca captura entrada.
	function M.shutter(parent,exit)
		if not M.motion() then return end
		local old=parent:FindFirstChild("Obturador")
		if old then old:Destroy() end
		local f=layer(parent,"Obturador",18)
		f.ClipsDescendants=true
		local jaws={}
		for n=1,12 do
			local i=math.ceil(n/2)
			local side=n%2==0 and 1 or -1
			local y=side>0 and 0 or 1
			local jaw=F(f,0,0,0,0,W.steel)
			jaw.AnchorPoint=V(0,y)
			jaw.Size=U(1/6,1,.58,2)
			jaw.Position=S((i-1)/6,1-y)
			W.shade(jaw,W.paper,H("435268"),side==1 and 88 or -88)
			sprite(jaw,"steel",S(.5,y),U(1,0,0,28),W.rivet)
			local band=mark(jaw,U(0,0,y,side*12),U(1,0,0,10),fire)
			band.AnchorPoint=V(0,y)
			make("ImageLabel",band,{BackgroundTransparency=1,Image="rbxassetid://119261918094796",
				Size=S(1,1),ScaleType=Enum.ScaleType.Tile,TileSize=P(42,42),ImageColor3=W.deep})
			mark(jaw,U(.044,0,.11,0),U(0,4,.78,0),W.deep)
			jaws[n]={jaw,side,y}
		end
		local hub=sprite(f,"cog",S(.5,.5),P(94,94),fire,0,4)
		local lens=sprite(f,"flare",S(.5,.5),P(55,55),light,0,5)
		local hit=false
		hub.Size,lens.Size=P(0,0),P(0,0)
		play(f,exit and .34 or .58,function(t)
			local close=smooth(t/(exit and .33 or .27))
			local release=smooth((t-.4)/.6)
			local size=math.min(f.AbsoluteSize.Y*.33,195)*close*(1-release)
			hub.Size,hub.Rotation=P(size,size),close*65+release*240
			lens.Size=P(size*.72,size*.72)
			for n,v in jaws do
				local i=math.ceil(n/2)
				local stagger=math.abs(i-3.5)*.04
				local k=smooth((t-.35-stagger)/(.64-stagger))
				local q=close*(1-k)
				v[1].Position=S((i-1)/6,(1-v[3])+v[2]*(.12-q*.63)+q*(i%2==1 and .036 or -.036))
			end
			if close>=1 and not hit then
				hit=true
				M.weld(f,S(.5,.5),fire,1.24)
			end
		end,true)
	end
	-- Intervalos em cascata para as fichas da impressora e as luvas do menu.
	function M.slide(p,dx,dy,delay)
		if not M.motion() then return end
		local pos=p.Position
		local delta=P(dx,dy)
		p.Position=pos+delta
		play(p,.28,function(t)
			local k=(1-t)^2*(1-2.4*t)
			p.Position=pos+P(dx*k,dy*k)
		end,false,delay)
	end
	-- A chegada leva em conta a diferença entre DeviceSafeInsets e CoreUISafeInsets.
	function M.deposit(ui,target,icon)
		if not M.motion() then return end
		local trail=layer(ui,"Coleta",11)
		local chips={}
		for n=1,4 do
			local c=W.icon(trail,icon,0,0,28)
			c.AnchorPoint=mid
			chips[n]=c
		end
		local hit=false
		play(trail,.72,function(t)
			if not target.Parent then trail.Visible=false return end
			local size=ui.AbsoluteSize
			local dest=target.AbsolutePosition+target.AbsoluteSize*.5-ui.AbsolutePosition
			for n,c in chips do
				local q=clamp(t*1.45-n*.098)
				local a=V(size.X*.5+(n-2.5)*19,size.Y*.56)
				local pos=a:Lerp(dest,q*q)-V(0,math.sin(q*math.pi)*(47+n*8))
				c.Position,c.Rotation,c.Visible=P(pos.X,pos.Y),q*110,q>0 and q<1
			end
			if not hit and t>=.76 then
				hit=true
				M.weld(target,S(.05,.5),icon==20 and fire or light,.8)
			end
		end,true)
	end
	function M.preview(view,model,robot)
		local elapsed=0
		loop(view,function(t)
			if t-elapsed<1/24 then return end
			elapsed=t
			robot.pose(model,"Preview",0,t)
		end)
	end
	function M.run(p,seconds,step) play(p,seconds,step,true) end
	return M
end
