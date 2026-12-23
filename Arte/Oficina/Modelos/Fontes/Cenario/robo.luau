-- robo real do jogo, pelo proprio modulo Robot, so para compor a imagem
local V=workspace.Validacao local o=V:FindFirstChild("Robo") if o then o:Destroy() end
local mods=game.ReplicatedStorage:FindFirstChild("Steel",true)
local ok,r=pcall(function() local R=require(mods.Robot:Clone()) return R end)
if not ok then local c=mods:Clone() c.Parent=game.ServerStorage ok,r=pcall(function() return require(c.Robot) end) end
if not ok then return "falhou "..tostring(r) end
local p={} for _,k in {"Head","Torso","Core","LeftArm","RightArm","LeftLeg","RightLeg"} do p[k]=3 end
local m=r.build(V,CFrame.new(600,301,-3)*CFrame.Angles(0,math.pi,0),{style=1,color=Color3.fromRGB(38,110,190),number=9,decal=1,parts=p}) m.Name="Robo"
for _,d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored=true end end
local s=m:GetExtentsSize() return string.format("robo %.1f x %.1f x %.1f",s.X,s.Y,s.Z)
