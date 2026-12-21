-- O modo de câmera do arquivo de edição não representa o modo de jogo.
-- Somente o menu, a prévia da Montagem e as lutas podem assumir a câmera.
local player=game:GetService("Players").LocalPlayer
local Camera={}
local shot
local watching

function Camera.follow()
	if shot then return false end
	local cam=workspace.CurrentCamera
	if not cam then return false end
	local char=player.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if hum and cam.CameraSubject~=hum then cam.CameraSubject=hum end
	if cam.CameraType~=Enum.CameraType.Custom then cam.CameraType=Enum.CameraType.Custom end
	return hum~=nil
end

function Camera.begin()
	local cam=workspace.CurrentCamera
	local state={cf=cam.CFrame,focus=cam.Focus,zoom=cam.FieldOfView}
	shot=state
	cam.CameraType=Enum.CameraType.Scriptable
	return state
end

function Camera.finish(state)
	if not state or shot~=state then return end
	shot=nil
	local cam=workspace.CurrentCamera
	if cam then
		cam.FieldOfView=state.zoom
		cam.CFrame=state.cf
		cam.Focus=state.focus
	end
	Camera.follow()
end

local function character(char)
	if watching then watching:Disconnect() watching=nil end
	if not char then return end
	-- O Humanoid pode replicar depois de CharacterAdded. Revalida também
	-- na troca do corpo, sem retomar a câmera no meio de uma cena.
	watching=char.ChildAdded:Connect(function(child)
		if child:IsA("Humanoid") and player.Character==char then Camera.follow() end
	end)
	Camera.follow()
end

function Camera.watch()
	player.CharacterAdded:Connect(character)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		local cam=workspace.CurrentCamera
		if shot and cam then
			cam.CameraType=Enum.CameraType.Scriptable
		else
			Camera.follow()
		end
	end)
	character(player.Character)
end
return Camera
