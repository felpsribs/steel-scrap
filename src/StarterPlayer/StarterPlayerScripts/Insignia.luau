-- Emblema vetorial do Steel Scrap. Rebites, punho e punho hidráulico em escala local.
local W=require(script.Parent:WaitForChild("Widgets"))
local F=W.frame
local Badge={}
function Badge.fist(parent,x,y,side,base,trim)
	local f=F(parent,x,y,side,side)
	f.Name="Punho"
	local k=side/48
	local function plate(a,b,w,h,c,r)
		local p=F(f,a*k,b*k,w*k,h*k,c,math.max(1,k*1.5))
		p.Rotation=r or 0
	end
	plate(9,14,30,17,base)
	plate(13,28,22,9,base)
	for i=0,3 do
		local top=3+math.abs(i-1)*1.5
		plate(6+i*9,top,7.6,15-top,base)
		plate(7.5+i*9,top+1.5,4.5,1.5,trim)
	end
	plate(4,18,15,10,trim,-23)
	plate(5,19,13,7,base,-23)
	plate(21,19,14,2,trim)
	plate(10,36,28,9,base)
	plate(13,38,4,4,trim)
	plate(31,38,4,4,trim)
	return f
end

-- Adaptação das respostas de escala e pressão do preset UIverse.
function Badge.motion(button,onSound)
	local pop=W.make("UIScale",button,{Name="Pop",Scale=1})
	local function grow()
		W.tween(pop,.16,{Scale=1.035})
		if onSound then onSound(1) end
	end
	local function reset() W.tween(pop,.14,{Scale=1}) end
	button.MouseEnter:Connect(grow)
	button.SelectionGained:Connect(grow)
	button.MouseLeave:Connect(reset)
	button.SelectionLost:Connect(reset)
	button.MouseButton1Down:Connect(function()
		W.tween(pop,.08,{Scale=.955})
		if onSound then onSound(2) end
	end)
	button.MouseButton1Up:Connect(function()
		W.tween(pop,.26,{Scale=1},Enum.EasingStyle.Back)
	end)
end
return Badge
