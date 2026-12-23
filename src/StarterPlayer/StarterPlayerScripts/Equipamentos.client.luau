--!native
-- Steel Scrap | Equipamentos da oficina. Instala as malhas esculpidas sobre o mapa e as mantém
-- em funcionamento. Tudo é local: nada replica, nada altera economia, robôs ou interações.
--
-- Origem das malhas, nesta ordem:
--   1. ReplicatedStorage.OficinaModelos.<Chave> (assets publicados na conta, quando existirem)
--   2. Moldes.<Chave> (pacote local, mesma técnica de Fundicao.client.luau)
-- Sem memória para uma malha, a reserva do mapa (atributo Reserva) continua visível.
local Assets=game:GetService("AssetService")
local Encoding=game:GetService("EncodingService")
local Replicated=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local shop=workspace:WaitForChild("SteelWorld"):WaitForChild("Shop")
local folder=script.Parent:WaitForChild("Moldes")
local library=require(folder)
local Robot=require(Replicated:WaitForChild("Steel"):WaitForChild("Robot"))
local published=Replicated:FindFirstChild("OficinaModelos")
local V,F,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local rad,sin,cos,floor,clamp,abs=math.rad,math.sin,math.cos,math.floor,math.clamp,math.abs
local function A(x,y,z) return CFrame.Angles(rad(x or 0),rad(y or 0),rad(z or 0)) end
local function Y(a) return CFrame.Angles(0,rad(a),0) end
local base=F(600,0,0)

local settings=UserSettings():GetService("UserGameSettings")
local function level()
	local ok,q=pcall(function() return settings.SavedQualityLevel.Value end)
	return ok and q>0 and q or 6
end
-- Celular e qualidade baixa usam malhas simplificadas e mapas com metade da resolução.
local phone=Input.TouchEnabled and not Input.KeyboardEnabled
local light=shop:GetAttribute("ModoLeve")
if light==nil then light=phone or level()<=3 end

local clock=os.clock()
local function breathe()
	if os.clock()-clock>.006 then task.wait() clock=os.clock() end
end
local function read(key)
	local file=assert(folder:WaitForChild(key,15),key)
	local chunks={}
	for i=1,file:WaitForChild("Count").Value do chunks[i]=file:WaitForChild(tostring(i)).Value end
	return Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(table.concat(chunks))),Enum.CompressionAlgorithm.Zstd)
end
-- Tom liso usado enquanto os mapas da malha não chegam.
local tones={Piso=rgb(36,38,42),Anel=rgb(98,101,105),Teto=rgb(46,49,54),Braco=rgb(78,82,87)}
local held={} -- mantém vivos os objetos editáveis usados pelas malhas

-- Canais em planos separados. fn devolve o pixel RGBA empacotado.
local function image(n,fn)
	local out=buffer.create(n*n*4)
	for row=0,n-1 do
		for i=row*n,row*n+n-1 do buffer.writeu32(out,i*4,fn(i,row)) end
		breathe()
	end
	local size=Vector2.new(n,n)
	local img=assert(Assets:CreateEditableImage({Size=size}),"Sem memória de textura")
	img:WritePixelsBuffer(Vector2.zero,size,out)
	table.insert(held,img)
	return Content.fromObject(img)
end
local function surface(key,data,small)
	local get=buffer.readu8
	local color,n=read(key.."Cor"),data.cor
	local pbr,k=read(key.."Pbr"),data.pbr
	local function sampler(buf,size,shrink)
		local area=size*size
		if not shrink then return size,function(i,_,c) return get(buf,c*area+i) end end
		local half=size/2
		return half,function(i,row,c)
			local at=c*area+(i-row*half)*2+row*2*size
			return (get(buf,at)+get(buf,at+1)+get(buf,at+size)+get(buf,at+size+1))//4
		end
	end
	-- O cliente tem um teto de memória para objetos editáveis, dividido com o Ferro Velho.
	-- Metal e rugosidade usam metade da resolução; cor e relevo também, no modo leve.
	local cn,c=sampler(color,n,small)
	local nn,normal=sampler(pbr,k,small)
	local gn,g=sampler(pbr,k,true)
	local function grey(channel) return image(gn,function(i,row) return 0xff000000+g(i,row,channel)*65793 end) end
	local maps={
		ColorMap=image(cn,function(i,row) return 0xff000000+c(i,row,2)*65536+c(i,row,1)*256+c(i,row,0) end),
		RoughnessMap=grey(0),MetalnessMap=grey(1),
		NormalMap=image(nn,function(i,row)
			local x,y=normal(i,row,2),normal(i,row,3)
			local u,v=x/127.5-1,y/127.5-1
			return 0xff000000+floor(math.sqrt(math.max(0,1-u*u-v*v))*127.5+127.5)*65536+y*256+x
		end),
	}
	return Assets:CreateSurfaceAppearanceAsync(maps)
end
local glow={ambar=rgb(226,98,14),branco=rgb(255,246,232),ciano=rgb(120,205,235)}
local function finish(part,shine)
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
	if shine then
		part.Material,part.Color,part.CastShadow=Enum.Material.Neon,glow[shine],false
	end
	return part
end
-- Teto do pacote local, em MB. O cliente tem cerca de 78 MB para malhas criadas em jogo; Ferro
-- Velho e robôs de combate têm prioridade. Os assets publicados não entram nessa conta.
local QUOTA,COST,spent=8,.0005,0
-- Molde: lista de {parte, osso, deslocamento}. As cópias compartilham malha e mapas.
local function mold(key)
	local data=library[key]
	local ready=published and published:FindFirstChild(key)
	if ready then
		local list={}
		for _,p in ready:GetDescendants() do
			if p:IsA("BasePart") then
				local shine=p:GetAttribute("Brilho")
				table.insert(list,{finish(p:Clone(),shine),p:GetAttribute("Osso") or "-",p.CFrame})
			end
		end
		return list
	end
	-- O pacote local usa sempre a malha econômica; a malha cheia fica para os assets publicados.
	local lean=data.leve
	local weight=0
	for _,p in lean or data.partes do weight+=p[4]*COST end
	assert(spent+weight<=QUOTA,"reservado aos robôs")
	spent+=weight
	local buf=read(lean and key.."Leve" or key)
	local u16=buffer.readu16
	local list={}
	for _,p in lean or data.partes do
		local bone,at,nv,nt,shine,nn,nu=p[1],p[2],p[3],p[4],p[7],p[8],p[9]
		local lo,size=V(p[5][1],p[5][2],p[5][3]),V(p[6][1],p[6][2],p[6][3])
		local center=lo+size/2
		local mesh=assert(Assets:CreateEditableMesh(),"Sem memória de malha")
		-- Posições, normais e coordenadas sem repetição; cada triângulo aponta para as três listas.
		local n0=at+nv*6
		local u0=n0+nn*6
		local t0=u0+nu*4
		local vs,ns,us={},{},{}
		for i=0,nv-1 do
			vs[i]=mesh:AddVertex(size*(V(u16(buf,at+i*2),u16(buf,at+(nv+i)*2),u16(buf,at+(nv*2+i)*2))/65535-V(.5,.5,.5)))
			if i%400==0 then breathe() end
		end
		for i=0,nn-1 do ns[i]=mesh:AddNormal(V(u16(buf,n0+i*2)-128,u16(buf,n0+(nn+i)*2)-128,u16(buf,n0+(nn*2+i)*2)-128).Unit) end
		breathe()
		for i=0,nu-1 do
			us[i]=mesh:AddUV(Vector2.new(u16(buf,u0+i*2),u16(buf,u0+(nu+i)*2))/65535)
			if i%400==0 then breathe() end
		end
		local function corner(block,i)
			local o=t0+(block*nt*3+i)*2
			return u16(buf,o),u16(buf,o+nt*2),u16(buf,o+nt*4)
		end
		for i=0,nt-1 do
			local a,b,c=corner(0,i)
			local f=mesh:AddTriangle(vs[a],vs[b],vs[c])
			a,b,c=corner(1,i)
			mesh:SetFaceNormals(f,{ns[a],ns[b],ns[c]})
			a,b,c=corner(2,i)
			mesh:SetFaceUVs(f,{us[a],us[b],us[c]})
			if i%300==0 then breathe() end
		end
		local fixed=Assets:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true})
		if fixed then mesh:Destroy() mesh=fixed end
		table.insert(held,mesh)
		local part=Assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
		part.Name,part.Size,part.Color,part.Material=key,size,tones[key] or rgb(104,107,111),Enum.Material.SmoothPlastic
		finish(part,shine)
		table.insert(list,{part,bone,F(center)})
	end
	return list
end

---------------------------------------------------------------- montagem
local scene=Instance.new("Folder")
scene.Name,scene.Parent="Equipamentos",shop
local bare={} -- chave -> partes que ainda recebem os mapas
local rigs={} -- chave -> lista de {base, partes={{parte,osso,desl}}, T={}}
local function place(list,key,cf)
	local model=Instance.new("Model")
	model.Name=key
	local item={base=base*cf,parts={},T={}}
	for i,m in list do
		local p=m[1]:Clone()
		p.CFrame=item.base*m[3]
		p.Parent=model
		item.parts[i]={p,m[2],m[3]}
		if p.Material~=Enum.Material.Neon and not p:FindFirstChildOfClass("SurfaceAppearance") then
			bare[key]=bare[key] or {}
			table.insert(bare[key],p)
		end
	end
	model.Parent=scene
	rigs[key]=rigs[key] or {}
	table.insert(rigs[key],item)
end
local bench,cell=F(-25.4,0,1)*Y(90),F(26,0,13.6)*Y(-90)
local ringCenter=F(0,16,-3)
local plan={}
local function add(key,cf) plan[key]=plan[key] or {} table.insert(plan[key],cf) end
for i=0,5 do
	local z=-23.5+9*i
	add("Vao",F(0,0,z)) add("Vao",F(0,0,z)*Y(180)) add("Teto",F(0,0,z))
	add(i>=1 and i<=3 and "Claraboia" or "Teto",F(0,0,z)*Y(180))
	for k=0,5 do add("Piso",F(-25+10*k,.015,z)) end
end
for i=0,6 do
	local z=clamp(-28+9*i,-27.3,25.3)
	add("Portico",F(0,0,z)) add("Portico",F(0,0,z)*Y(180))
end
add("Empena",F(0,0,-28)) add("Empena",F(0,0,26)*Y(180))
add("Plataforma",F(0,0,-3)) add("Anel",F(0,.02,-3))
add("Braco",F(-10.4,.02,-3)*Y(62)) add("Braco",F(10.4,.02,-3)*Y(-62))
add("Bancada",bench) add("Auxiliar",F(20.4,0,3.4))
for _,v in {{0,-24.7,0},{-8.1,-24.5,7},{8.1,-24.5,-7},{-16,-23.2,20},{16,-23.2,-20}} do add("Vitrine",F(v[1],0,v[2])*Y(v[3])) end
for _,z in {-9.4,-1.1} do add("Loja",F(27,0,z)*Y(-90)) add("Totem",F(21.9,0,z)*Y(-90)) end
add("Fabrica",cell) add("Cabecote",cell*F(-1.3,9.02,-.2))
add("Anelteto",ringCenter)
for k=0,7 do
	local a=rad(k*45)
	add("Ferr"..(k%3+1),F(5.5*cos(a),15.15,-3+5.5*sin(a))*Y(-k*45))
end
add("Porta",F(-20.4,0,25.2)*Y(180))
add("Armario",F(-27.3,0,-9.9)*Y(90)) add("Armario",F(-27.3,0,12)*Y(90))
add("Carrinho",F(-21.1,0,10.6)*Y(118)) add("Carrinho",F(17.1,0,10)*Y(-50))
add("Cabos",F(0,.02,0))

local function solid(size,cf,color,material,transparency)
	local p=Instance.new("Part")
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Size,p.CFrame,p.Color,p.Material,p.Transparency=size,base*cf,color,material,transparency or 0
	p.Parent=scene
	return p
end
local function glasswork()
	for _,cf in plan.Vitrine do
		for _,s in {-1,1} do solid(V(.08,10.9,2.4),cf*F(s*3.55,6.45,-.15),rgb(190,222,235),Enum.Material.Glass,.72).Reflectance=.06 end
	end
	for _,cf in plan.Loja do solid(V(7.4,6.9,.07),cf*F(0,5.6,1.4),rgb(190,222,235),Enum.Material.Glass,.76).Reflectance=.06 end
	local a,b=V(-24.2,19.75,0),V(0,25.25,0)
	local c=a:Lerp(b,.5)
	solid(V((b-a).Magnitude*.66,.1,26.7),F(c.X,c.Y-.02,-5.5)*CFrame.Angles(0,0,math.atan2(5.5,24.2)),rgb(120,165,200),Enum.Material.Glass,.45)
end

---------------------------------------------------------------- peças do jogo em exposição
local slots={"Head","Torso","Core","LeftArm","RightArm","LeftLeg","RightLeg"}
local slow=false -- sem memória para a carenagem: não espera de novo a cada peça
local function piece(key,tier,style,fit)
	local parts={}
	for _,s in slots do parts[s]=tier end
	-- Cada cor de robô ocupa outra malha inteira no cliente: as peças expostas usam a cor padrão,
	-- compartilhada, e só são medidas depois que a carenagem chega.
	local m=Robot.piece(scene,{style=style,number=9,decal=1,parts=parts},key)
	local limit=os.clock()+8
	while not m:GetAttribute("Malha") and os.clock()<limit and not slow do task.wait(.1) end
	slow=not m:GetAttribute("Malha")
	local e=m:GetExtentsSize()
	m:ScaleTo(math.min(fit.Y/e.Y,fit.X/math.max(e.X,e.Z)))
	local item={model=m,list={}}
	local cf,size=m:GetBoundingBox()
	item.size=size
	for _,p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
			table.insert(item.list,{p,cf:ToObjectSpace(p.CFrame)})
		end
	end
	return item
end
local moved,frames={},{}
local function shift(item,cf)
	for _,q in item.list do table.insert(moved,q[1]) table.insert(frames,cf*q[2]) end
end
local function flush()
	if #moved>0 then workspace:BulkMoveTo(moved,frames,Enum.BulkMoveMode.FireCFrameChanged) end
	table.clear(moved) table.clear(frames)
end
local holo,cargo,printed={},nil,nil
local function exhibit()
	local i=0
	for _,z in {-9.4,-1.1} do for s,y in {2.09,4.4,6.65} do for k=-1,1 do
		i+=1
		if (i+s)%2==0 and not (light and i%4==1) then
			local it=piece(({"LeftArm","Head","RightLeg","Torso","Core","RightArm","LeftLeg"})[(i-1)%7+1],(i-1)%5+1,i%3+1,V(2.1,1.75,0))
			shift(it,base*F(27,0,z)*Y(-90)*F(k*2.45,y+it.size.Y/2,-.1)*Y(-14*k))
			breathe()
		end
	end end end
	for n,key in {"Head","RightArm","Core"} do
		local it=piece(key,3,1,V(1.15,1.05,0))
		for _,q in it.list do q[1].Material,q[1].Color,q[1].Transparency=Enum.Material.Neon,rgb(70,190,230),.84 end
		holo[n]=it
		if light then break end
	end
	cargo=piece("RightArm",2,1,V(1.5,.95,0))
	printed=piece("Core",3,1,V(1.9,1.2,0))
	flush()
end

-- Vitrine "SEU LUTADOR": cópia parada do robô que o jogo já mostra no pedestal.
-- O modelo original e o módulo Robot não são alterados.
local showcase
local function portrait(model)
	-- Com a câmera do menu ou da montagem aberta, o modelo ainda pode ser um rascunho.
	repeat
		task.wait(.5)
		if not model.Parent then return end
	until workspace.CurrentCamera.CameraType~=Enum.CameraType.Scriptable
	local root=model.PrimaryPart
	if not root or (root.Position-V(600,1,-3)).Magnitude>1 then return end
	local wait=os.clock()+8
	while not model:GetAttribute("Malha") and os.clock()<wait do task.wait(.1) end
	if not model.Parent then return end
	local copy=model:Clone()
	copy.Name="Exposição"
	for _,o in copy:GetDescendants() do
		if o:IsA("BasePart") then
			o.Anchored,o.CanCollide,o.CanQuery,o.CanTouch=true,false,false,false
		elseif o:IsA("Light") or o:IsA("ParticleEmitter") or o:IsA("Trail") then
			o.Enabled=false
		end
	end
	for _,o in copy:GetDescendants() do if o:IsA("JointInstance") then o:Destroy() end end
	copy:ScaleTo(.88)
	copy:PivotTo(base*F(-8.1,1,-24.4)*Y(7)*Y(180))
	copy.Parent=scene
	if showcase then showcase:Destroy() end
	showcase=copy
end
workspace.ChildAdded:Connect(function(o)
	if o.Name=="Boxeador" and o:IsA("Model") then task.spawn(portrait,o) end
end)
for _,o in workspace:GetChildren() do
	if o.Name=="Boxeador" and o:IsA("Model") then task.spawn(portrait,o) end
end

---------------------------------------------------------------- efeitos
local function emitter(parent,texture,color,life,size,speed,spread,fall,rate)
	local e=Instance.new("ParticleEmitter")
	e.Texture=texture
	e.Color=ColorSequence.new(color,Color3.fromRGB(255,92,18))
	e.Lifetime,e.Speed,e.SpreadAngle=NumberRange.new(life*.35,life),NumberRange.new(speed*.4,speed),Vector2.new(spread,spread)
	e.Size=NumberSequence.new(size,size*.15)
	e.Acceleration,e.Drag,e.LightEmission,e.LightInfluence=V(0,-fall,0),1.4,1,0
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.7,.1),NumberSequenceKeypoint.new(1,1)})
	e.Rate,e.Enabled=rate or 0,false
	e.Parent=parent
	return e
end
local welders={}
local function welder(scale,range)
	local tip=solid(V(.16,.16,.16),F(0,-20,0),rgb(255,226,170),Enum.Material.Neon,1)
	tip.Shape=Enum.PartType.Ball
	local sparks=emitter(tip,"rbxasset://textures/particles/sparkles_main.dds",rgb(255,214,140),.75,.2*scale,15*scale,70,34)
	sparks.Orientation=Enum.ParticleOrientation.VelocityParallel
	sparks.Squash=NumberSequence.new(1.4)
	local smoke=emitter(tip,"rbxasset://textures/particles/smoke_main.dds",rgb(140,146,152),1.6,.3*scale,1.6,18,-1.2)
	smoke.Color=ColorSequence.new(rgb(150,156,162))
	smoke.LightEmission,smoke.Size=.1,NumberSequence.new(.25*scale,1.1*scale)
	smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.82),NumberSequenceKeypoint.new(1,1)})
	local lamp
	if not light then
		lamp=Instance.new("PointLight")
		lamp.Color,lamp.Range,lamp.Brightness,lamp.Shadows,lamp.Parent=rgb(255,196,120),range,0,false,tip
	end
	local w={tip=tip,sparks=sparks,smoke=smoke,lamp=lamp,next=0,count=0}
	table.insert(welders,w)
	return w
end
-- Rajadas irregulares: o arco abre e fecha como em uma solda real.
local function weld(w,on,position,t)
	local arc=on and sin(t*9.7)+sin(t*23.1)*.7>-.35
	if arc then
		w.tip.CFrame=F(position)
		if t>=w.next then
			w.next=t+(light and .11 or .05)
			w.sparks:Emit(light and 5 or math.random(7,12))
			w.count+=1
			if w.count%6==0 then w.smoke:Emit(1) end
		end
	end
	w.tip.Transparency=arc and 0 or 1
	if w.lamp then w.lamp.Brightness=arc and 2.4+2.6*math.random() or 0 end
end

---------------------------------------------------------------- movimento
local function ease(x) x=clamp(x,0,1) return x*x*(3-2*x) end
-- Interpola linhas {tempo, valores...}. O último instante fecha o ciclo com o primeiro.
local function curve(rows,t,out)
	t=t%rows[#rows][1]
	local i=1
	while rows[i+1][1]<=t do i+=1 end
	local a,b=rows[i],rows[i+1]
	local k=ease((t-a[1])/(b[1]-a[1]))
	for n=2,#a do out[n-1]=a[n]+(b[n]-a[n])*k end
	return out
end
local bones={}
for key,data in library do
	if #data.ossos>0 then
		local list={}
		for i,b in data.ossos do
			local at=F(b[3][1],b[3][2],b[3][3])
			list[i]={name=b[1],parent=b[2]~="" and b[2] or nil,at=at,inv=at:Inverse()}
		end
		bones[key]=list
	end
end
local function pose(key,item,angles,root)
	local T=item.T
	root=root or item.base
	for _,b in bones[key] do
		local a=angles[b.name]
		local own=a and b.at*a*b.inv or CFrame.identity
		T[b.name]=b.parent and T[b.parent]*own or own
	end
	for _,q in item.parts do
		table.insert(moved,q[1])
		table.insert(frames,root*T[q[2]]*q[3])
	end
end
local function drift(item,cf)
	for _,q in item.parts do table.insert(moved,q[1]) table.insert(frames,cf*q[3]) end
end

-- Braços da célula: torre, braço, cotovelo, antebraço, punho, giro da garra, garra, solda.
-- Os ângulos levam a garra ao ombro e à manopla do lutador apoiado no berço.
local ARM={
	{0, 40,-16,-5,1,3,0,6,0},
	{2, 34,-16,-15,4,10,0,20,0},
	{3.6, 21,-3,-9,-1,-4,0,20,0},
	{4.4, 20,1,-8.5,-1.6,-7,0,-3,0},
	{4.8, 20,1.6,-8.5,-1.6,-7,12,-3,1},
	{6.4, 25,1.8,-8,-1.6,-6,-14,-3,1},
	{8.2, 18,1,-8.5,-2,-8,10,-3,1},
	{8.6, 18,-3,-8.5,-1.6,-6,0,14,0},
	{10, 14,-9,2,-2,-6,0,14,0},
	{11, 13,-3,8,-4,-13,30,-3,0},
	{11.4, 13,-2,8.4,-4,-13.6,30,-3,1},
	{13, 18,-2,8.8,-4.4,-13,8,-3,1},
	{14.6, 12,-1.6,8.8,-4,-14,-20,-3,1},
	{15, 12,-6,6,-2,-10,0,16,0},
	{17.4, -14,-16,-10,4,9,0,16,0},
	{18.4, -16,-9,-6,2,4,60,-5,0},
	{20, -14,-10,-6,2,4,-30,-5,0},
	{21, -14,-16,-10,4,9,0,18,0},
	{24, 38,-17,-6,1,4,0,6,0},
	{26, 40,-16,-5,1,3,0,6,0},
}
local REST={46,-18,-4,1,3,0,4,0}
-- Manipulador da bancada: base, ombro, cotovelo, punho, solda.
local HAND={
	{0,34,-6,4,0,0},{1.6,30,-4,2,0,0},{3,2,4,-1,2,0},{3.5,0,7,-1,2,1},{4.7,5,7,-2,4,1},{5.9,-4,7,0,0,1},{6.4,-3,2,0,0,0},
	{7.4,8,3,0,4,0},{7.9,9,7,-1,4,1},{9.2,3,7,-1,2,1},{9.7,3,0,2,0,0},{12,34,-6,4,0,0},{14,34,-6,4,0,0},
}
local out,angles={},{}
local calm=0 -- 0 trabalhando, 1 recolhido enquanto a câmera da montagem está aberta
local torch,iron,nozzle
local TIP_ARM,TIP_HAND=V(0,5,6.1),V(3.086,5.525,.552)

local function cellArms(t)
	for i,item in rigs.Braco or {} do
		local s=i==1 and 1 or -1
		curve(ARM,t+(i-1)*13,out)
		for n=1,8 do out[n]+=(REST[n]-out[n])*calm end
		table.clear(angles)
		angles.Turret=A(0,s*(out[1]+.8*sin(t*.9+i)))
		angles.LowerArm,angles.Elbow,angles.Forearm=A(out[2]),A(out[3]),A(out[4]+.5*sin(t*1.7+i))
		angles.Wrist=A(out[5])
		angles.GripperPalm=A(0,0,out[6])
		angles.GripperFinger_L,angles.GripperFinger_R=A(-out[7]),A(out[7])
		pose("Braco",item,angles)
		weld(torch[i],out[8]>.9 and calm<.1,(item.base*item.T.GripperFinger_L)*TIP_ARM,t+i*3)
	end
end
local function plate(t)
	local item=rigs.Plataforma and rigs.Plataforma[1]
	if not item then return end
	table.clear(angles)
	-- As oito travas abrem em sequência e voltam a fechar.
	for k=1,8 do
		local a=rad(45*(k-1))
		local u=(t-k*.22)%21
		local open=ease(u/1.1)-ease((u-6.5)/1.1)
		if open>.001 then angles["Clamp"..k]=CFrame.Angles(0,a,0)*A(-30*open)*CFrame.Angles(0,-a,0) end
	end
	pose("Plataforma",item,angles)
end
local function workbench(t)
	local item=rigs.Bancada and rigs.Bancada[1]
	if item then
		curve(HAND,t,out)
		table.clear(angles)
		angles.ArmBase,angles.ArmShoulder,angles.ArmElbow,angles.ArmWrist=A(0,out[1]),A(0,0,-out[2]*.6),A(0,0,out[3]),A(out[4]*.5)
		pose("Bancada",item,angles)
		weld(iron,out[5]>.9,(item.base*item.T.ArmWrist)*TIP_HAND,t)
	end
	local n=#holo
	if n>0 then
		local span=9
		local show=floor(t/span)%n+1
		local u=t%span
		local grow=math.min(ease(u/.7),ease((span-u)/.7))
		for i,it in holo do
			shift(it,i==show and base*bench*F(-1.55,3.75+.75*grow+.06*sin(t*1.6),.55)*Y(t*46) or F(600,-30,0))
		end
	end
end
-- Sinterização a laser: a camada sobe até formar a peça, que fica exposta e recomeça.
local block,layer,beam
local function fabricate(t)
	local u=t%26
	local grown=clamp(u/17,0,1)
	local making=u<17
	local x=making and 1.05*(2*abs((t*.55)%2-1)-1) or 0
	local z=making and .55*sin(t*2.9) or 0
	local top=3.74+1.2*grown
	local head=rigs.Cabecote and rigs.Cabecote[1]
	if head then drift(head,head.base*F(x,0,z)) end
	local cf=base*cell*F(-1.3,0,-.2)
	block.Transparency,layer.Transparency=making and .35 or 1,making and .1 or 1
	block.Size,block.CFrame=V(2.1,math.max(.05,top-3.74),1.4),cf*F(0,(top+3.74)/2,0)
	layer.CFrame=cf*F(0,top+.02,0)
	local lit=making and sin(t*7)>-.7
	beam.Transparency=lit and .15 or 1
	beam.Size,beam.CFrame=V(5.06-top,.07,.07),cf*F(x,(5.06+top)/2,z)*A(0,0,90)
	weld(nozzle,lit,(cf*F(x,top,z)).Position,t)
	if printed then
		local shown=u>=17 and u<25
		shift(printed,shown and cf*F(0,3.74+printed.size.Y/2+.35*ease((u-17)/1.5)-.35*ease((u-23.5)/1.5),0)*Y((u-17)*40*ease((u-17)/2)) or F(600,-30,0))
	end
end
-- O anel avança uma posição por vez; com ele parado, duas ferramentas descem.
local tools
local function ceiling(t)
	local item=rigs.Anelteto and rigs.Anelteto[1]
	if not item then return end
	if not tools and rigs.Ferr1 and rigs.Ferr2 and rigs.Ferr3 then
		tools={}
		for k=0,7 do tools[k+1]=rigs["Ferr"..(k%3+1)][floor(k/3)+1] end
	end
	local step=floor(t/7)
	local u=t%7
	local center=base*ringCenter
	local turn=center*Y(45*((step+ease(u/2.2))%8))
	drift(item,turn)
	local spin=turn*center:Inverse()
	for k,tool in tools or {} do
		local active=(k+step)%4==0
		local d=active and (ease((u-2.3)/1.1)-ease((u-5.6)/1.1))*(1-calm) or 0
		drift(tool,spin*(tool.base+V(0,1.35*(1-d),0))*Y(d>0 and 90*sin((u-2.3)*1.4) or 0))
	end
end

-- Rota do auxiliar: loja, contorno da célula, bancada. Tabela por distância percorrida.
local stops={V(20.4,0,3.4),V(15.4,0,5.4),V(12.2,0,11.4),V(5,0,17.2),V(-6,0,18.9),V(-15.4,0,15.6),V(-17.6,0,8.4),V(-20.3,0,3.4)}
local route,length={},0
do
	local last
	local count=#stops
	for i=1,count-1 do
		local p0,p1,p2,p3=stops[math.max(1,i-1)],stops[i],stops[i+1],stops[math.min(count,i+2)]
		for k=0,15 do
			local s=k/16
			local p=.5*((2*p1)+(p2-p0)*s+(2*p0-5*p1+4*p2-p3)*s*s+(3*p1-p0-3*p2+p3)*s*s*s)
			if last then length+=(p-last).Magnitude end
			table.insert(route,{length,p})
			last=p
		end
	end
	length+=(stops[count]-last).Magnitude
	table.insert(route,{length,stops[count]})
end
local function along(d)
	d=clamp(d,0,length)
	local i=1
	while i<#route-1 and route[i+1][1]<d do i+=1 end
	local a,b=route[i],route[i+1]
	return a[2]:Lerp(b[2],(d-a[1])/math.max(1e-4,b[1]-a[1]))
end
local function heading(d,forward)
	local dir=(along(d+.9)-along(d-.9))
	return math.atan2(forward and dir.X or -dir.X,forward and dir.Z or -dir.Z)
end
local function turnTo(a,b,k) return a+((b-a+math.pi)%(2*math.pi)-math.pi)*k end
local DRIVE,WORK=13,6
-- Raio das rodas ajustado para ida e volta somarem voltas inteiras, sem salto no fim do ciclo.
local tyre=length/(math.pi*math.round(length/(math.pi*.35)))
local east,west=math.pi/2,-math.pi/2
local function helper(t)
	local item=rigs.Auxiliar and rigs.Auxiliar[1]
	if not item then return end
	local u=t%(2*(DRIVE+WORK))
	local loaded=u<DRIVE+WORK
	local phase=loaded and u or u-(DRIVE+WORK)
	local moving=phase>=WORK
	local d,yaw,reach
	if moving then
		local k=(phase-WORK)/DRIVE
		-- Arranque e freada suaves com velocidade constante no trecho.
		local e=k<.12 and k*k/.24 or k>.88 and .88-(1-k)*(1-k)/.24+.0 or k-.06
		e=clamp(e/.88,0,1)
		d=(loaded and e or 1-e)*length
		yaw=heading(d,loaded)
		reach=loaded and .55 or 0
	else
		d=loaded and 0 or length
		local face=loaded and east or west
		local arrive=heading(d,not loaded)
		local leave=heading(d,loaded)
		yaw=phase<1.4 and turnTo(arrive,face,ease(phase/1.4)) or turnTo(face,leave,ease((phase-4.6)/1.4))
		reach=loaded and .55*ease((phase-1.6)/2.4) or .55*(1-ease((phase-1.6)/2.4))
		reach+=.75*(ease((phase-1.5)/.8)-ease((phase-3.4)/.8))
	end
	local root=base*F(along(d))*F(0,moving and .015*abs(sin(t*11)) or 0,0)*CFrame.Angles(0,yaw,0)
	local roll=CFrame.Angles((loaded and d or 2*length-d)/tyre,0,0)
	table.clear(angles)
	angles.Wheel1_L,angles.Wheel2_L,angles.Wheel1_R,angles.Wheel2_R=roll,roll,roll,roll
	-- Peso do movimento: cabeça e tronco passam de uma pose à outra sem salto na partida e na parada.
	local go=moving and ease(math.min(phase-WORK,DRIVE+WORK-phase)/.8) or 0
	angles.Torso=A(go*3*sin(t*2.1),0)
	angles.Head=A(9-11*go,(1-go)*20*sin(t*1.5)+go*9*sin(t*.9))
	local lift=A(-74*reach)
	angles.ArmUpper_L,angles.ArmUpper_R=lift,lift
	local bend=A(-24-18*reach)
	angles.ArmLower_L,angles.ArmLower_R=bend,bend
	pose("Auxiliar",item,angles,root)
	if not cargo then return end
	local hands=root*F(0,1.5+cargo.size.Y/2,1.12)
	local spot
	if loaded then
		local shelf=base*F(25.1,2.1+cargo.size.Y/2,3.4)*Y(-90)
		spot=moving and hands or shelf:Lerp(hands,ease((phase-2.3)/1.5))
	else
		local desk=base*bench*F(-2.4,3.62+cargo.size.Y/2,2.05)
		if moving then spot=phase<WORK+7 and desk or F(600,-30,0)
		else spot=hands:Lerp(desk,ease((phase-1.9)/1.6)) end
	end
	shift(cargo,spot)
end

---------------------------------------------------------------- telas
local gauges,projections={},{}
for _,o in shop:GetDescendants() do
	local seed=o:GetAttribute("Barra")
	if seed then table.insert(gauges,{o,seed}) end
	if o:GetAttribute("Projecao") then
		local g=o:FindFirstChildOfClass("SurfaceGui")
		table.insert(projections,{g,g and g:FindFirstChild("Feixe")})
	end
end
local cursor=0
local function displays(t)
	-- Parte das barras por vez: o custo de redesenho fica distribuído.
	for _=1,math.min(#gauges,light and 5 or 12) do
		cursor=cursor%#gauges+1
		local g=gauges[cursor]
		g[1].Size=UDim2.fromScale(clamp(.52+.55*math.noise(t*.6,g[2]*3.1,.5),.12,1),1)
	end
	for _,p in projections do
		if p[2] then p[2].Position=UDim2.fromScale(0,(t*.16)%1) end
		if p[1] then p[1].Brightness=1.7+.25*math.noise(t*4,2.2) end
	end
end

---------------------------------------------------------------- execução
-- A câmera do jogador só respeita sólidos opacos. Nestes, o desenho some por escala zero e a
-- parte continua opaca, senão a câmera atravessaria paredes, piso e móveis altos.
local shell={Piso=true,Empena=true,Vao=true,Teto=true,Porta=true,Loja=true,Fabrica=true,Armario=true,Bancada=true}
local reserves={}
for _,o in shop:GetDescendants() do
	local key=o:GetAttribute("Reserva")
	if key then reserves[key]=reserves[key] or {} table.insert(reserves[key],o) end
end
local started=os.clock()
local failures,kept=0,0
local function install(key)
	local ok,err=pcall(function()
		local list=mold(key)
		for _,cf in plan[key] do place(list,key,cf) end
		for _,m in list do m[1]:Destroy() end
	end)
	if ok then
		for _,p in reserves[key] or {} do
			if shell[key] then
				local hide=Instance.new("SpecialMesh")
				hide.MeshType,hide.Scale,hide.Parent=Enum.MeshType.Brick,Vector3.zero,p
			else
				p.LocalTransparencyModifier=1
			end
		end
	else
		if tostring(err):find("reservado aos robôs",1,true) then kept+=1
		else
			failures+=1
			warn("Equipamento indisponível "..key..": "..tostring(err))
		end
	end
	task.wait()
	clock=os.clock()
end
torch,iron,nozzle={welder(1.5,17),welder(1.5,17)},welder(.8,10),welder(.55,7)
block=solid(V(2.1,.1,1.4),F(0,-20,0),rgb(200,104,32),Enum.Material.SmoothPlastic,1)
layer=solid(V(2.14,.05,1.44),F(0,-20,0),glow.ambar,Enum.Material.Neon,1)
beam=solid(V(1,.07,.07),F(0,-20,0),rgb(255,170,90),Enum.Material.Neon,1)
beam.Shape=Enum.PartType.Cylinder
if light then
	for _,l in shop:GetDescendants() do if l:IsA("Light") and (l:GetAttribute("Extra") or l.Shadows) then
		if l:GetAttribute("Extra") then l.Enabled=false else l.Shadows=false end
	end end
end
local busy,ticks,elapsed=0,0,0
local function frame(t,dt)
	local cam=workspace.CurrentCamera
	local scripted=cam and cam.CameraType==Enum.CameraType.Scriptable and not shop:GetAttribute("Filmagem")
	calm=clamp(calm+(scripted and dt or -dt)/1.4,0,1)
	cellArms(t) plate(t) workbench(t) fabricate(t) ceiling(t) helper(t)
	flush()
end
local last,screenAt=os.clock(),0
Run.Heartbeat:Connect(function()
	local now=os.clock()
	local rate=light and 1/30 or 1/60
	if now-last<rate*.92 then return end
	local cam=workspace.CurrentCamera
	if not cam or abs(cam.CFrame.Position.X-600)>90 then last=now return end
	local dt=math.min(.1,now-last)
	last=now
	frame(now,dt)
	if now>=screenAt then screenAt=now+(light and .25 or .12) displays(now) end
	busy+=os.clock()-now
	ticks+=1
	if now-elapsed>2 then
		-- Medição lida pelos testes no Studio.
		scene:SetAttribute("CustoMs",math.floor(busy/ticks*1e5)/100)
		busy,ticks,elapsed=0,0,now
	end
end)
-- O cliente tem um teto único para objetos editáveis e o Ferro Velho tem preferência: a oficina
-- só começa depois dele. Cada malha em construção reserva 10 MB e devolve quase tudo ao terminar,
-- por isso todas as malhas vêm antes dos mapas.
local yard=workspace.SteelWorld:FindFirstChild("Yard")
local limit=os.clock()+45
while yard and not yard:GetAttribute("FundicaoPronta") and os.clock()<limit do task.wait(.2) end
clock=os.clock()
started=clock
local order={"Plataforma","Braco","Auxiliar","Vitrine","Piso","Totem","Cabecote","Empena","Vao","Portico","Teto","Claraboia","Anel",
	"Bancada","Loja","Fabrica","Anelteto","Ferr1","Ferr2","Ferr3","Porta","Armario","Carrinho","Cabos"}
for _,key in order do install(key) end
glasswork()
-- As peças da loja pedem a carenagem de um robô: só entram quando a oficina não disputa memória.
if published then
	local ok,err=pcall(exhibit)
	if not ok then warn("Exposição da oficina: "..tostring(err)) end
end
for _,key in order do
	if not bare[key] then continue end
	if not published and spent+library[key].cor^2*4e-6>QUOTA then bare[key]=nil continue end
	spent+=library[key].cor^2*4e-6
	local mark=#held
	local done,result=pcall(surface,key,library[key],light)
	if not done and not light then
		for i=#held,mark+1,-1 do held[i]:Destroy() held[i]=nil end
		done,result=pcall(surface,key,library[key],true)
	end
	if not done then for i=#held,mark+1,-1 do held[i]:Destroy() held[i]=nil end end
	if done then
		for _,p in bare[key] do
			result:Clone().Parent=p
		end
		bare[key]=nil
	else
		-- Sem memória para os mapas: a malha fica com o metal liso.
		failures+=1
		warn("Acabamento indisponível "..key..": "..tostring(result))
	end
end
scene:SetAttribute("Modo",light and "leve" or "completo")
scene:SetAttribute("Falhas",failures)
scene:SetAttribute("Reservas",kept)
scene:SetAttribute("Origem",published and "publicados" or "pacote local")
scene:SetAttribute("Segundos",math.floor((os.clock()-started)*10)/10)
shop:SetAttribute("EquipamentosProntos",true)
