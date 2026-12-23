-- Substituição local. Se a conta, a lista ou a skin não estiver disponível,
-- o torcedor clássico continua no lugar. Nenhum ID sai deste cliente.
local function dress(avatar,seat)
	local root=avatar:FindFirstChild("HumanoidRootPart")
	local human=avatar:FindFirstChildOfClass("Humanoid")
	local head=avatar:FindFirstChild("Head")
	if not root or not human or not head or not seat.Parent then return false end
	human.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
	human.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
	human.EvaluateStateMachine=false
	root.Anchored=true
	avatar.PrimaryPart=root
	avatar.Name="TorcedorAmigo"
	for _,part in avatar:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=false,false,false,false
		elseif part:IsA("LuaSourceContainer") or part:IsA("Sound") then
			part:Destroy()
		end
	end
	local function floorOffset()
		local leg=avatar:FindFirstChild("Left Leg")
		return root.Size.Y*.5+human.HipHeight+(leg and leg.Size.Y or 0)
	end
	local height=floorOffset()+(head.Position.Y-root.Position.Y)+head.Size.Y*.5
	avatar:ScaleTo(avatar:GetScale()*4.45/math.max(height,3))
	avatar:PivotTo(seat:GetAttribute("BaseAvatar")*CFrame.new(0,floorOffset(),0))
	avatar.Parent=seat.Parent
	seat:Destroy()
	return true
end

return function(players,seats,limit)
	local player=players.LocalPlayer
	if not player or player.UserId<=0 or #seats==0 then return end
	local ok,friends=pcall(function() return players:GetFriendsAsync(player.UserId):GetCurrentPage() end)
	if not ok then return end
	table.sort(seats,function(a,b) return a:GetAttribute("LugarAmigo")<b:GetAttribute("LugarAmigo") end)
	local index,attempts,seen=1,0,{}
	for _,friend in friends do
		if index>limit or not seats[index] or not seats[index].Parent or attempts>=limit+3 then break end
		local id=friend.Id
		if type(id)~="number" or id<=0 or id==player.UserId or seen[id] then continue end
		seen[id]=true
		attempts+=1
		local loaded,model=pcall(function() return players:CreateHumanoidModelFromUserIdAsync(id) end)
		if loaded and model then
			local success,placed=pcall(dress,model,seats[index])
			if success and placed then index+=1 else model:Destroy() end
		end
	end
end
