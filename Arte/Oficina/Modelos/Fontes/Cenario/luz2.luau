local rgb=Color3.fromRGB local L=game.Lighting
for k,v in {ClockTime=20.5,Brightness=0,Ambient=rgb(92,97,105),OutdoorAmbient=rgb(92,97,105),ColorShift_Top=rgb(0,0,0),ColorShift_Bottom=rgb(0,0,0),EnvironmentDiffuseScale=.25,EnvironmentSpecularScale=.7,ExposureCompensation=.35} do L[k]=v end
for _,o in L:GetChildren() do if o:IsA("PostEffect") then o.Enabled=false end if o:IsA("Atmosphere") then o.Density=0 o.Haze=0 end end
local function e(c,t) local o=Instance.new(c) o.Name="Previa" for k,v in t do o[k]=v end o.Parent=L end
for _,o in L:GetChildren() do if o.Name=="Previa" then o:Destroy() end end
e("BloomEffect",{Intensity=.35,Size=20,Threshold=1.6}) e("ColorCorrectionEffect",{Contrast=.1,Saturation=-.02,Brightness=0,TintColor=rgb(255,252,248)})
local root=workspace.Sala local f=root:FindFirstChild("Luzes") if f then f:Destroy() end
f=Instance.new("Folder") f.Name="Luzes" f.Parent=root
local at=CFrame.new(600,300,0) local n=0
local function lamp(x,y,z,tx,ty,tz,c,b,r,a,s)
	local p=Instance.new("Part") p.Size=Vector3.one*.2 p.Transparency=1 p.Anchored=true p.CanCollide=false p.CanQuery=false
	p.CFrame=CFrame.lookAt((at*CFrame.new(x,y,z)).Position,(at*CFrame.new(tx,ty,tz)).Position) p.Parent=f
	local l=a and Instance.new("SpotLight") or Instance.new("PointLight") if a then l.Face=Enum.NormalId.Front l.Angle=a end
	l.Color=c l.Brightness=b l.Range=r l.Shadows=s==true l.Parent=p n+=1
end
local W,C,Q=rgb(255,246,234),rgb(214,232,255),rgb(255,196,130)
for _,s in {-1,1} do for _,z in {-19,-1,17} do lamp(s*15,21.3,z,s*13,0,z,W,2.2,40,120) end
	for _,z in {-14.5,3.5,17} do lamp(s*26.5,10.5,z,s*28.5,15,z,W,1.6,16) end
	lamp(s*9,20,14,s*2,5,-3,s<0 and C or W,2.1,42,50,s>0)
end
lamp(0,21,-3,0,0,-3,W,2.4,34,70) lamp(0,11,-24,0,5,-27,W,1.6,26) lamp(0,11,23,0,5,25,Q,1.2,24)
return n
