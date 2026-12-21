-- Verificação geométrica das câmeras contra o mapa que acompanha a versão.
local fs,r,luau=require("@lune/fs"),require("@lune/roblox"),require("@lune/luau")
local g=r.deserializePlace(fs.readFile("Steel Scrap.rbxl"))
local shop=g.Workspace.SteelWorld.Shop
assert(not g.Workspace.StreamingEnabled)
local V,F,P=r.Vector3.new,r.CFrame.new,r.Vector2.new
local env=table.clone(r)
local cam={CameraType=r.Enum.CameraType.Fixed,CFrame=F(0,4,0),Focus=F(),FieldOfView=70}
local signal={Connect=function() return {Disconnect=function() end} end}
local body={Parent=true,LocalTransparencyModifier=.25,IsA=function(_,s) return s=="BasePart" end}
local humanoid={}
local char={FindFirstChildOfClass=function(_,class) if class=="Humanoid" then return humanoid end end,GetDescendants=function() return {body} end,DescendantAdded=signal}
local players={LocalPlayer={Character=char},PlayerAdded=signal,GetPlayers=function() return {{Character=char,CharacterAdded=signal}} end}
env.game={GetService=function() return players end}
env.workspace={CurrentCamera=cam,FindFirstChild=function(_,name) return g.Workspace:FindFirstChild(name) end}
local source=g.StarterPlayer.StarterPlayerScripts
local playerCamera=luau.load(source.PlayerCamera.Source,{environment=env})()
env.script={Parent={WaitForChild=function(_,name) return name end}}
env.require=function(name) assert(name=="PlayerCamera") return playerCamera end
local H=luau.load(g.StarterPlayer.StarterPlayerScripts.Hangar.Source,{environment=env})()
local origin=H.pose(0).Position
local cradle=assert(shop:FindFirstChild("Berço",true))
assert((cradle.CFrame.Position+V(0,cradle.Size.X/2,0)-origin).Magnitude<.01)
local obstacles={}
for _,obj in shop:GetDescendants() do
	if not obj:IsA("BasePart") or obj.Transparency>=.65 or obj.Name=="Varredura" then continue end
	local pos=obj.CFrame.Position-origin
	if pos.Z+obj.Size.Magnitude*.5>0 and pos.Y+obj.Size.Magnitude*.5>.5 and math.abs(pos.X)<19 then
		table.insert(obstacles,{cf=obj.CFrame,half=obj.Size*.5,name=obj.Name})
	end
end
-- Segmento até cada ponto do robô, expresso nos eixos locais da peça.
local function intersects(eye,target,part)
	local a=part.cf:PointToObjectSpace(eye)
	local b=part.cf:PointToObjectSpace(target)-a
	local lower,upper=0,1
	for _,axis in {"X","Y","Z"} do
		local start,step,radius=a[axis],b[axis],part.half[axis]
		if math.abs(step)<1e-6 then
			if math.abs(start)>radius then return false end
		else
			local first,last=(-radius-start)/step,(radius-start)/step
			lower=math.max(lower,math.min(first,last))
			upper=math.min(upper,math.max(first,last))
			if lower>upper then return false end
		end
	end
	return true
end
local shots=0
local function check(tag,mid,rect)
	local sz=cam.ViewportSize
	local f=.5*sz.Y/math.tan(math.rad(cam.FieldOfView*.5))
	for _,offset in {V(0,7.25,0),V(0,4,0),V(-2.6,4,0),V(2.6,4,0),V(0,.5,0)} do
		local target=origin+offset
		local point=cam.CFrame:PointToObjectSpace(target)
		local screen=sz*.5+P(point.X,-point.Y)*(-f/point.Z)
		local delta=screen-mid
		assert(point.Z<0 and math.abs(delta.X)<rect.X*.5 and math.abs(delta.Y)<rect.Y*.5,tag.." fora do visor")
		for _,part in obstacles do
			assert(not intersects(cam.CFrame.Position,target,part),tag.." obstruído por "..part.name)
		end
	end
	shots+=1
end
local scanner=shop:FindFirstChild("Varredura",true)
scanner.LocalTransparencyModifier=0
local session=H.open()
assert(scanner.LocalTransparencyModifier==1)
assert(body.LocalTransparencyModifier==1)
for _,size in {{568,320},{640,360},{812,375},{1434,763},{1920,1080},{2560,1080}} do
	local sz=P(size[1],size[2])
	cam.ViewportSize=sz
	for _,a in {.04,.18,.32} do
		session.menu(a)
		check("Menu",P(sz.X*.682,sz.Y*.493),P(sz.X*.57,sz.Y*.97))
	end
	local sh=sz.Y-58
	local scale=math.min(sz.X/784,sh/400,math.max(.82,math.min(1.45,sh/744)))
	local rect=P(sz.X-scale*math.clamp(math.floor(sz.X/scale*.325),342,455),sh-scale*68)
	local mid=P(0,58)+rect*.5
	for _,fit in {false,true} do
		session.assembly(mid,rect,1,fit)
		check("Montagem",mid,rect)
	end
end
session.close()
assert(cam.CameraSubject==humanoid and cam.CameraType==r.Enum.CameraType.Custom and cam.FieldOfView==70 and cam.CFrame==F(0,4,0))
assert(body.LocalTransparencyModifier==.25 and scanner.LocalTransparencyModifier==0)
print("PASS | Oficina real,",shots,"enquadramentos, cinco pontos visíveis por vista, câmera e personagem restaurados")
