local rgb=Color3.fromRGB local V,F=Vector3.new,CFrame.new local R=function(a) return CFrame.Angles(0,math.rad(a),0) end
local at=F(600,300,0)
local old=workspace:FindFirstChild("Detalhes") if old then old:Destroy() end
local root=Instance.new("Folder") root.Name="Detalhes" root.Parent=workspace
for _,r in {workspace.Moveis,workspace.Validacao,workspace.Sala} do for _,p in r:GetDescendants() do
	if p:IsA("MeshPart") and p.Material==Enum.Material.Neon then local c=p.Color
		if c.R>.6 and c.B<.6 then p.Color=rgb(196,72,8) elseif c.B>c.R+.05 then p.Color=rgb(120,205,235) end end end end
local ICE,AMB,W=rgb(120,226,255),rgb(255,158,54),rgb(235,240,245)
local function pane(s,cf,bg,bright)
	local p=Instance.new("Part") p.Anchored=true p.CanCollide=false p.CanTouch=false p.CastShadow=false p.Size=s p.CFrame=at*cf p.Color=bg or rgb(6,14,18) p.Material=Enum.Material.SmoothPlastic p.Parent=root
	local g=Instance.new("SurfaceGui") g.Face=Enum.NormalId.Back g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize g.CanvasSize=Vector2.new(s.X*90,s.Y*90) g.LightInfluence=0 g.Brightness=bright or 1.4 g.MaxDistance=90 g.Parent=p
	return g
end
local function fr(g,x,y,w,h,c,t) local o=Instance.new("Frame") o.BorderSizePixel=0 o.Position,o.Size=UDim2.fromScale(x,y),UDim2.fromScale(w,h) o.BackgroundColor3=c o.BackgroundTransparency=t or 0 o.Parent=g return o end
local function tx(g,x,y,w,h,c,s,left) local o=Instance.new("TextLabel") o.BackgroundTransparency=1 o.Position,o.Size=UDim2.fromScale(x,y),UDim2.fromScale(w,h) o.Font=Enum.Font.GothamBlack o.TextScaled=true o.TextColor3=c o.Text=s if left then o.TextXAlignment=Enum.TextXAlignment.Left end o.Parent=g return o end
local function box(g,x,y,w,h,c) local o=fr(g,x,y,w,h,c,.86) local s=Instance.new("UIStroke") s.Color=c s.Thickness=2 s.Parent=o return o end
local function robo(g,x,y,k,a,c) -- silhueta em linhas
	for _,b in {{.4,0,.2,.13},{.27,.15,.46,.3},{.1,.16,.14,.2},{.76,.16,.14,.2},{.08,.38,.15,.24},{.77,.38,.15,.24},{.36,.47,.28,.09},{.3,.58,.16,.2},{.54,.58,.16,.2},{.27,.8,.2,.2},{.53,.8,.2,.2}} do box(g,x+b[1]*k/a,y+b[2]*k,b[3]*k/a,b[4]*k,c) end
end
local function bars(g,x,y,w,h,n,c,seed) for i=0,n-1 do local v=.35+.6*math.abs(math.noise(i*.73,seed or 1,.4))*1.4 v=math.min(v,1) fr(g,x,y+i*h/n,w,h/n*.45,c,.82) fr(g,x,y+i*h/n,w*v,h/n*.45,c,.1) end end
local function grid(g,c) for i=1,7 do fr(g,i/8,0,.002,1,c,.86) fr(g,0,i/8,1,.004,c,.86) end end
-- telas da bancada
local B=F(-25.4,0,1)*R(90)
local function mon(x,y,z,yaw,w,h,tilt) return pane(V(w-.24,h-.24,.02),B*F(x,z,-y)*R(yaw)*CFrame.Angles(math.rad(tilt),0,0)*F(0,0,.112)) end
local g=mon(-4.85,.75,4.62,28,2,1.4,-8) grid(g,ICE) bars(g,.08,.14,.5,.72,6,ICE,2) fr(g,.66,.14,.26,.32,AMB,.3) bars(g,.66,.56,.26,.3,3,AMB,5)
g=mon(-1.15,1.15,4.62,-10,2,1.4,-8) grid(g,ICE) robo(g,.1,.1,.8,1.5,ICE) bars(g,.68,.16,.26,.6,5,ICE,7)
g=mon(2.1,1.75,6,-6,3.3,1.95,-6) grid(g,ICE) robo(g,.05,.14,.76,1.72,ICE) tx(g,.52,.08,.42,.14,W,"MONTAGEM",true) bars(g,.52,.3,.42,.42,5,ICE,3) fr(g,.52,.8,.42,.09,AMB,.15)
-- projecao tecnica acima do armario esquerdo
g=pane(V(6.2,4.4,.04),F(-28.15,6.1,-9.9)*R(90),nil,1.8) g.Parent.Transparency=1 g.Parent.CFrame=at*F(-25.6,11.2,-9.9)*R(90)*CFrame.Angles(math.rad(14),0,0) box(g,.01,.01,.98,.98,AMB) grid(g,AMB) robo(g,.3,.1,.8,1.41,AMB) bars(g,.05,.16,.2,.5,5,AMB,9) bars(g,.78,.3,.17,.5,5,AMB,4)
-- letreiros
local function sign(cf,w,h,s,c) local q=pane(V(w,h,.04),cf,rgb(9,11,13),1.6) tx(q,.04,.1,.92,.8,c or W,s) end
for _,z in {-9.4,-1.1} do sign(F(27,0,z)*R(-90)*F(0,9.78,1.85),6.2,.6,z<-5 and "COMPONENTES" or "ESTRUTURAS",W) end
local fb=F(26,0,13.6)*R(-90)
sign(fb*F(-1.3,10.62,2.43)*CFrame.Angles(math.rad(-29),0,0),5.4,.66,"FABRICAÇÃO",AMB)
g=pane(V(1.95,1.45,.02),fb*F(4.7,6.5,-.11)) grid(g,ICE) bars(g,.1,.14,.8,.5,4,ICE,6) fr(g,.1,.74,.8,.14,AMB,.1)
sign(F(-19.6,0,25.2)*R(180)*F(0,10.95,1.3),7.4,.84,"FERRO VELHO",AMB)
for i,v in {{0,-24.7,0},{8.1,-24.5,-7},{-8.1,-24.5,7},{16,-23.2,-20},{-16,-23.2,20}} do sign(F(v[1],0,v[2])*R(v[3])*F(0,12.9,2.68),3.4,.52,i==1 and "SEU LUTADOR" or "VAGA",i==1 and AMB or rgb(150,160,168)) end
for _,z in {-9.4,-1.1} do local cf=F(21.9,0,z)*R(-90)*F(0,3.5,.15)*CFrame.Angles(math.rad(38-90),0,0)*F(0,0,.13) g=pane(V(2.15,1.22,.02),cf) grid(g,ICE) box(g,.05,.1,.4,.8,ICE) bars(g,.52,.16,.42,.66,5,ICE,z) end
-- pecas reais do jogo nas prateleiras
local mods=game.ReplicatedStorage:FindFirstChild("Steel",true) local ok,Rb=pcall(function() return require(mods.Robot) end) local n=0
local cores={rgb(150,34,30),rgb(38,110,190),rgb(196,150,40),rgb(120,126,132)}
if ok then local i=0
	for _,z in {-9.4,-1.1} do for s,y in {2.09,4.4,6.65} do for k=-1,1 do i+=1
		local key=({"LeftArm","Head","RightLeg","Torso","Core","RightArm","LeftLeg"})[(i-1)%7+1] local tier=(i-1)%5+1
		if (i+s)%2==0 then
			local ps={} for _,q in {"Head","Torso","Core","LeftArm","RightArm","LeftLeg","RightLeg"} do ps[q]=tier end
			local m=Rb.piece(root,{style=(i%3)+1,color=cores[i%4+1],number=9,decal=1,parts=ps},key) local e=m:GetExtentsSize() local f=math.min(1.75/e.Y,2.1/math.max(e.X,e.Z)) m:ScaleTo(f)
			local cf,e2=m:GetBoundingBox() m:PivotTo(at*F(27,0,z)*R(-90)*F(k*2.45,y+e2.Y/2,-.1)*R(k*-14)*cf:ToObjectSpace(m:GetPivot())) n+=1
		end end end end end
-- luz
local L=game.Lighting L.Ambient=rgb(58,62,70) L.OutdoorAmbient=rgb(58,62,70) L.ExposureCompensation=.25
local lz=workspace.Sala.Luzes for _,p in lz:GetChildren() do local l=p:FindFirstChildWhichIsA("Light") if l:IsA("SpotLight") then l.Brightness*=(l.Range==34 and .55 or .8) else l.Brightness*=1.25 end end
local function spot(cf,face,c,b,r,a) local p=Instance.new("Part") p.Size=Vector3.one*.2 p.Transparency=1 p.Anchored=true p.CanCollide=false p.CanQuery=false p.CFrame=at*cf p.Parent=root local l=Instance.new(a and "SpotLight" or "PointLight") if a then l.Face=face l.Angle=a end l.Color=c l.Brightness=b l.Range=r l.Parent=p end
for _,v in {{0,-24.7,0},{8.1,-24.5,-7},{-8.1,-24.5,7},{16,-23.2,-20},{-16,-23.2,20}} do spot(F(v[1],0,v[2])*R(v[3])*F(0,11.6,.6),Enum.NormalId.Bottom,rgb(232,243,255),4.5,15,85) end
for _,z in {-9.4,-1.1} do spot(F(24.6,6.4,z),nil,rgb(225,240,255),1.5,9) end
spot(fb*F(-1.3,8,1.2),nil,rgb(255,190,120),1.6,10) spot(B*F(-1,7,1.4),nil,rgb(255,196,130),1.7,12)
local pc,lt=0,0 for _,r in {workspace.Sala,workspace.Validacao,workspace.Moveis,root} do for _,p in r:GetDescendants() do if p:IsA("BasePart") then pc+=1 elseif p:IsA("Light") then lt+=1 end end end
return "robo "..tostring(ok).." pecas loja "..n.." | partes "..pc.." luzes "..lt
