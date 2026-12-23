local old=workspace:FindFirstChild("Sala") if old then old:Destroy() end
local v=workspace:FindFirstChild("Validacao") if v then v.Parent=game:GetService("ServerStorage") end
local root=Instance.new("Folder") root.Name="Sala" root.Parent=workspace
local F=CFrame.new local at=F(600,300,0) local R=function(a) return CFrame.Angles(0,math.rad(a),0) end
local G=game:GetService("ServerStorage"):FindFirstChild("Moldes") if G then G:Destroy() end
G=Instance.new("Folder") G.Name="Moldes" G.Parent=game:GetService("ServerStorage")
local mold={}
for _,n in {"vao","portico","teto","claraboia","empena","piso","anel"} do mold[n]=build(n,F(),G) task.wait() end
local n=0
local function put(name,cf)
	local m=mold[name]:Clone()
	for _,p in m:GetChildren() do p.CFrame=at*cf*p.CFrame n+=1
		if p.Material==Enum.Material.Neon then p.CastShadow=false end end
	m.Parent=root return m
end
for i=0,5 do local z=-23.5+9*i
	put("vao",F(0,0,z)) put("vao",F(0,0,z)*R(180)) put("teto",F(0,0,z))
	put(i>=1 and i<=3 and "claraboia" or "teto",F(0,0,z)*R(180))
	for k=0,5 do put("piso",F(-25+10*k,0,z)) end
	task.wait()
end
for i=0,6 do local z=math.clamp(-28+9*i,-27.3,25.3) put("portico",F(0,0,z)) put("portico",F(0,0,z)*R(180)) end
put("empena",F(0,0,-28)) put("empena",F(0,0,26)*R(180)) put("anel",F(0,.01,-3))
-- vidro da claraboia
local a,b=Vector3.new(-24.2,19.75,0),Vector3.new(0,25.25,0)
local g=Instance.new("Part") g.Name="Vidro" g.Anchored=true g.CanCollide=false g.Material=Enum.Material.Glass g.Color=Color3.fromRGB(120,165,200) g.Transparency=.45 g.CastShadow=false
g.Size=Vector3.new((b-a).Magnitude*.66,.1,26.7) local c=a:Lerp(b,.5) g.CFrame=at*F(c.X,c.Y-.02,-5.5)*CFrame.Angles(0,0,math.atan2(5.5,24.2)) g.Parent=root
local V0=game:GetService("ServerStorage"):FindFirstChild("Validacao") V0.Parent=workspace
for _,p in V0:GetChildren() do if p:IsA("BasePart") then p:Destroy() end end
local H=game:GetService("HttpService")
local function eq(name,cf) local m=V0[name] local o=m:GetAttribute("Base") for _,p in m:GetChildren() do p.CFrame=at*cf*o:ToObjectSpace(p.CFrame) end m:SetAttribute("Base",at*cf) end
eq("plataforma",F(0,.08,-3)) eq("braco",F(-10.4,.08,-3)*R(62)) eq("bancada",F(-25.4,0,1)*R(90)) eq("auxiliar",F(11.5,0,7)*R(-30))
if not V0:FindFirstChild("braco2") then local m=V0.braco:Clone() m.Name="braco2" m.Parent=V0 end
local m,o=V0.braco2,V0.braco:GetAttribute("Base") local d=at*F(10.4,.08,-3)*R(-62) for i,p in V0.braco:GetChildren() do m:GetChildren()[i].CFrame=d*o:ToObjectSpace(p.CFrame) end
return n.." pecas"
