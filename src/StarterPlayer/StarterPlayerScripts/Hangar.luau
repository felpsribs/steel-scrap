-- A câmera e o robô são locais. A cena é a própria SteelWorld.Shop, sem cópia do mapa.
local Players=game:GetService("Players")
local V,F=Vector3.new,CFrame.new
local H={}
local origin=V(600,1,-3) -- centro da superfície do Berço em Oficina.luau
local active
function H.pose(angle)
	return F(origin)*CFrame.Angles(0,math.pi+angle,0)
end

function H.open()
	if active then active.close() end
	local cam=workspace.CurrentCamera
	local old={cf=cam.CFrame,focus=cam.Focus,fov=cam.FieldOfView,kind=cam.CameraType}
	local session={}
	active=session
	local hidden,links={},{}
	local function listen(event,fn)
		table.insert(links,event:Connect(fn))
	end
	local function hide(o)
		if hidden[o] then return end
		if o:IsA("BasePart") or o:IsA("Decal") then
			hidden[o]={"LocalTransparencyModifier",o.LocalTransparencyModifier}
			o.LocalTransparencyModifier=1
		elseif o:IsA("Humanoid") then
			hidden[o]={"DisplayDistanceType",o.DisplayDistanceType}
			o.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
		elseif o:IsA("BillboardGui") or o:IsA("ParticleEmitter") or o:IsA("Trail") then
			hidden[o]={"Enabled",o.Enabled}
			o.Enabled=false
		end
	end
	local function character(char)
		for _,o in char:GetDescendants() do hide(o) end
		listen(char.DescendantAdded,hide)
	end
	local function watch(p)
		if p.Character then character(p.Character) end
		listen(p.CharacterAdded,character)
	end
	for _,p in Players:GetPlayers() do watch(p) end
	listen(Players.PlayerAdded,watch)
	-- O eixo de luz da mesa passa pelo meio das peças durante a varredura.
	local map=workspace:FindFirstChild("SteelWorld")
	local shop=map and map:FindFirstChild("Shop")
	local scanner=shop and shop:FindFirstChild("Varredura",true)
	if scanner then hide(scanner) end
	cam.CameraType=Enum.CameraType.Scriptable
	-- O eixo óptico se desloca para compensar o espaço ocupado pela interface.
	-- O ponto (u,v) está em coordenadas normalizadas da tela inteira.
	function session.frame(u,v,halfHeight,angle,centerHeight)
		if active~=session then return end
		local size=cam.ViewportSize
		local aspect=size.X/math.max(1,size.Y)
		local center=origin+V(0,centerHeight,0)
		local eye=origin+V(18.9*math.sin(angle),7.65,18.9*math.cos(angle))
		local axis=CFrame.lookAt(eye,center)
		local offset=axis.RightVector*((.5-u)*aspect*2*halfHeight)+axis.UpVector*((v-.5)*2*halfHeight)
		cam.CameraType=Enum.CameraType.Scriptable
		cam.FieldOfView=math.clamp(math.deg(2*math.atan(halfHeight/(eye-center).Magnitude)),13,90)
		cam.CFrame=axis+offset
		cam.Focus=F(center)
	end
	function session.menu(angle)
		session.frame(.682,.493,6.5,angle,4.22)
	end
	function session.assembly(mid,rect,zoom,fitting)
		local sz=cam.ViewportSize
		if rect.X<2 or rect.Y<2 or sz.Y<2 or sz.X<2 then return end
		local half=math.max((fitting and 5.82 or 5.16)*sz.Y/rect.Y,5.65*sz.Y/rect.X)
		session.frame(mid.X/sz.X,mid.Y/sz.Y,half/zoom,.08,fitting and 4.54 or 3.94)
	end
	function session.close()
		if active~=session then return end
		active=nil
		for _,link in links do link:Disconnect() end
		for o,prop in pairs(hidden) do
			if o.Parent then o[prop[1]]=prop[2] end
		end
		table.clear(hidden)
		if cam==workspace.CurrentCamera then
			cam.CFrame,cam.Focus,cam.FieldOfView=old.cf,old.focus,old.fov
			cam.CameraType=old.kind
		end
	end
	return session
end
return H
