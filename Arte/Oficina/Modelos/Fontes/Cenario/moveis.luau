local SS=game:GetService("ServerStorage") local G=SS.Moldes
local old=workspace:FindFirstChild("Moveis") if old then old:Destroy() end
local root=Instance.new("Folder") root.Name="Moveis" root.Parent=workspace
local F=CFrame.new local at=F(600,300,0) local R=function(a) return CFrame.Angles(0,math.rad(a),0) end
local mold={}
for _,n in {"vitrine","loja","totem","fabrica","cabecote","anelteto","ferr1","ferr2","ferr3","porta","armario","carrinho","cabos"} do
	local o=G:FindFirstChild(n) if o then o:Destroy() end
	if SS.Pacote:FindFirstChild(n..".json") then mold[n]=build(n,F(),G) task.wait() end
end
local falta={}
local function put(n,cf)
	if not mold[n] then table.insert(falta,n) return end
	local m=mold[n]:Clone() for _,p in m:GetChildren() do p.CFrame=at*cf*p.CFrame
		if p.Material==Enum.Material.Neon then p.CastShadow=false if p.Color.R>.9 and p.Color.B<.6 then p.Color=Color3.fromRGB(255,122,30) end end end
	m.Parent=root return m
end
local function glass(s,cf) local g=Instance.new("Part") g.Name="Vidro" g.Anchored=true g.CanCollide=false g.CastShadow=false g.Material=Enum.Material.Glass g.Transparency=.72 g.Reflectance=.06 g.Color=Color3.fromRGB(190,222,235) g.Size=s g.CFrame=at*cf g.Parent=root end
for i,v in {{0,-24.7,0},{8.1,-24.5,-7},{-8.1,-24.5,7},{16,-23.2,-20},{-16,-23.2,20}} do
	local cf=F(v[1],0,v[2])*R(v[3]) put("vitrine",cf)
	for _,s in {-1,1} do glass(V(.08,10.9,2.4),cf*F(s*3.55,6.45,-.15)) end
end
for _,z in {-9.4,-1.1} do local cf=F(27,0,z)*R(-90) put("loja",cf) glass(V(7.4,6.9,.07),cf*F(0,5.6,1.4)) end
put("totem",F(21.9,0,-9.4)*R(-90)) put("totem",F(21.9,0,-1.1)*R(-90))
put("fabrica",F(26,0,13.6)*R(-90)) put("cabecote",F(26,0,13.6)*R(-90)*F(-1.3,9.02,-.2))
put("anelteto",F(0,16,-3)) for k=0,7 do local a=math.rad(k*45) put("ferr"..(k%3+1),F(5.5*math.cos(a),15.15+.8*math.sin(k*2.1),-3+5.5*math.sin(a))*R(-k*45)) end
put("porta",F(-19.6,0,25.2)*R(180))
put("armario",F(-27.3,0,-9.9)*R(90)) put("armario",F(-27.3,0,12)*R(90)) put("carrinho",F(-21.8,0,9.2)*R(118)) put("carrinho",F(14.5,0,8.5)*R(-50)) put("cabos",F())
return "falta: "..table.concat(falta," ")
