-- Inspeciona o place gravado, inclusive onde as rochas não possuem colisão.
local fs,r=require("@lune/fs"),require("@lune/roblox")
local g=r.deserializePlace(fs.readFile("Steel Scrap.rbxl"))
local w=g.Workspace
local map=w.SteelWorld
local arena=map.Arena
local scale=arena:GetAttribute("Escala")
assert(scale==1.4)
local v=r.Vector3.new
local function bounds(p)
	local cf,d=p.CFrame,p.Size*.5
	local ext=v(0,0,0)
	for _,t in {cf.RightVector*d.X,cf.UpVector*d.Y,cf.LookVector*d.Z} do
		ext+=v(math.abs(t.X),math.abs(t.Y),math.abs(t.Z))
	end
	return cf.Position-ext,cf.Position+ext
end
local function intersect(a,b,c,d)
	return b.X>c.X+.003 and b.Y>c.Y+.003 and b.Z>c.Z+.003 and a.X<d.X-.003 and a.Y<d.Y-.003 and a.Z<d.Z-.003
end
local solids,blocks,refs={},{},{}
local parts,lights,shadows,plateia,bots,faces,front=0,0,0,0,0,0,0
local arms,slots={},{}
local maxX=-math.huge
for _,o in map:GetDescendants() do
 if o:IsA("BasePart") and not o:IsDescendantOf(arena) then
  local _,hi=bounds(o)
  maxX=math.max(maxX,hi.X)
 end
end
for _,p in arena:GetDescendants() do
 assert(not p:IsA("Humanoid") and not p:IsA("LuaSourceContainer"))
 if p:IsA("SurfaceGui") and p.Name=="Transmissao" then faces+=1 end
 if p:IsA("Light") then lights+=1 if p.Shadows then shadows+=1 end end
 if p.Name=="Torcedor" then
  assert(p:IsA("Model") and p.Head.face.Texture=="rbxasset://textures/face.png")
  for _,name in {"Torso","Head","Left Arm","Right Arm","Left Leg","Right Leg"} do assert(p:FindFirstChild(name)) end
  plateia+=1
  local slot=p:GetAttribute("LugarAmigo")
  if slot then
   assert(not slots[slot] and p:GetAttribute("BaseAvatar"))
   slots[slot]=true
  end
 end
 if p.Name=="Difusor" and p:FindFirstChild("Luz") then assert(p.Luz.Brightness>1) end
 if not p:IsA("BasePart") then continue end
 parts+=1
 local a,b=bounds(p)
 assert(a.X>=maxX-.001,p.Name)
 if p.Name=="Encosta" or p.Name=="Talude" then
  assert(not intersect(a,b,v(1145,-4,-55),v(1255,45,55)))
 end
 if p:GetAttribute("FrontRope") then front+=1 end
 if p.Name=="Autômato" then bots+=1 end
 if p:GetAttribute("Ombro") then arms[p:GetAttribute("FaseTorcida")]=true end
 assert(p.Anchored and not p.CanTouch)
 if p.Name:match("^Portal_") or p.Name=="Fila" then
  assert(p.CanQuery and not refs[p.Name])
  refs[p.Name]=p
 else assert(p.CanQuery==p.CanCollide,p.Name) end
 if p.CanCollide then
  table.insert(solids,p)
  if a.Y<6.3 and b.Y>1.03 then table.insert(blocks,p) end
 end
end
local animated=0
for _ in arms do animated+=1 end
assert(plateia+bots==arena:GetAttribute("Público") and animated==arena:GetAttribute("Animados"))
assert(bots==0 and plateia>300 and animated>0)
for _,i in {2,3,5,6,8,9,11,12} do assert(slots[i]) end
assert(parts<=6500 and shadows==1 and lights<30 and faces==4 and front>10)
print("PASS | Estádio",parts,"peças",#solids,"sólidos",lights,"luzes",shadows,"com sombra",faces,"telas")
print("PASS | Público",plateia,"avatares clássicos, 8 lugares para amigos",animated,"com animação local")
print("PASS | Área externa a partir de X",maxX,"sem invasão de outros setores ou rochas no estádio")
-- Eixos separadores das caixas. Para uma cunha, só 6 dos 8 vértices fazem parte do prisma.
local function vertices(p)
 local t={}
 local d=p.Size/2
 for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
  if p:IsA("WedgePart") and y==1 and z==-1 then continue end
  table.insert(t,p.CFrame*v(x*d.X,y*d.Y,z*d.Z))
 end end end
 return t
end
local function prism(a,b)
 local va,vb=vertices(a),vertices(b)
 local function range(t,n)
  local lo,hi=math.huge,-math.huge
  for _,u in t do lo=math.min(lo,u:Dot(n)) hi=math.max(hi,u:Dot(n)) end
  return lo,hi
 end
 for _,p in {a,b} do
  local cf=p.CFrame
  for _,n in {cf.RightVector,cf.UpVector,cf.LookVector,(cf.UpVector+cf.LookVector).Unit} do
   local a0,a1=range(va,n)
   local b0,b1=range(vb,n)
   if a1<=b0+.025 or b1<=a0+.025 then return false end
  end
 end
 return true
end
local function gap(a,b)
 local delta=a.CFrame.Position-b.CFrame.Position
 local function axes(p) return {p.CFrame.RightVector*p.Size.X*.5,p.CFrame.UpVector*p.Size.Y*.5,p.CFrame.LookVector*p.Size.Z*.5} end
 local aa,bb=axes(a),axes(b)
 local ax={unpack(aa)}
 for _,j in bb do table.insert(ax,j) for _,i in aa do table.insert(ax,j:Cross(i)) end end
 local pen=1e3
 for _,i in ax do if i.Magnitude>.00001 then
 local n=i.Unit
 local function dist(t) return math.abs(n:Dot(t[1]))+math.abs(n:Dot(t[2]))+math.abs(n:Dot(t[3])) end
 pen=math.min(pen,dist(aa)+dist(bb)-math.abs(n:Dot(delta)))
 if pen<.025 then return nil end
 end end
 return pen
end

for i,p in solids do
 for j=1,i-1 do
  local q=solids[j]
  if gap(p,q) then
   assert((p:IsA("WedgePart") or q:IsA("WedgePart")) and not prism(p,q),p:GetFullName().." / "..q:GetFullName())
  end
 end
end
print("PASS | Sólidos separados com tolerância de 0,025 stud")
assert(not next(refs) and not map:FindFirstChild("Portal_Arena",true))
local mat=arena:FindFirstChild("Ringue",true)
assert(math.abs(mat.Size.X-24*scale)<.001)
assert(arena:FindFirstChild("LuzPrincipal",true).CFrame.Position.Y>24)
for _,o in arena:GetDescendants() do
 if o.Name=="Transmissao" then assert(o.Parent:GetAttribute("Central")) end
 if o.Name:match("^Bancada ") then assert(not o:FindFirstChildWhichIsA("SurfaceGui",true)) end
end
local lo,hi=bounds(mat)
assert(math.abs(hi.Y-3)<.001 and mat.CanCollide)
for _,id in {"Azul","Vermelho"} do
 local bot=w.PreviaX1[id]
 local origin=bot.Base.CFrame.Position
 local foot=math.huge
 assert((origin-v(1200+(id=="Azul" and -3.25 or 3.25),3,0)).Magnitude<.001)
 for _,p in bot:GetDescendants() do
  if p:IsA("BasePart") and p.Transparency<1 then foot=math.min(foot,bounds(p).Y) end
 end
 assert(math.abs(foot-hi.Y)<.02,id.." sem apoio")
end
print("PASS | Apoio dos dois robôs na cota 3, deslocamento lateral de 3,25")
local function free(x,z,radius)
	local point=v(1200+x,0,z)
	for _,p in blocks do
		local cf=p.CFrame
		local d=p.Size*.5
		local u=cf.RightVector*d.X
		local h=cf.UpVector*d.Y
		local l=cf.LookVector*d.Z
		local offset=point-cf.Position
		local function outside(axis)
			local flat=v(axis.X,0,axis.Z)
			if flat.Magnitude<.001 then return false end
			local dir=flat.Unit
			return math.abs(dir:Dot(offset))>radius+math.abs(dir:Dot(u))+math.abs(dir:Dot(h))+math.abs(dir:Dot(l))
		end
		if not (outside(u) or outside(h) or outside(l)) then return false end
	end
	return true
end

assert(free(0,35,2))
local seen,q={},{{0,35}}
local k=1
while k<=#q do
 local x,z=unpack(q[k]) k+=1
 for _,dd in {{0,1},{0,-1},{1,0},{-1,0}} do
  local u,t=x+dd[1],z+dd[2]
  local key=u*1000+t
  if seen[key]~=nil then continue end
  seen[key]=free(u,t,1.57)
  if seen[key] then
   assert(math.abs(u)<51*scale and math.abs(t)<51*scale and u*u+t*t>=(12*scale)^2,"Abertura no perímetro")
   table.insert(q,{u,t})
  end
 end
end
for _,pair in {{0,21},{-19,15},{19,15},{0,-18},{-19,0},{19,0},{0,43}} do
 assert(seen[math.round(pair[1]*scale)*1000+math.round(pair[2]*scale)],table.concat(pair,"/"))
end
print("PASS | Sem portal da arena ou terminal, circulação nos quatro lados",#q,"pontos de grade")
