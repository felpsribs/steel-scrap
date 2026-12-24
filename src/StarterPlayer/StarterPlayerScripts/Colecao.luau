-- Vitrines da Oficina: os outros robôs da garagem ocupam as vagas livres.
-- Só existem enquanto o jogador está na Oficina. No celular, uma vaga.
-- A memória de malhas do cliente comporta três robôs completos: o ativo, o das peças expostas e o
-- primeiro da vitrine. Os demais aparecem na versão simplificada.
local C=require(game.ReplicatedStorage:WaitForChild("Steel"):WaitForChild("Config"))
local Robot=require(game.ReplicatedStorage.Steel:WaitForChild("Robot"))
local Input=game:GetService("UserInputService")
local M={}
local folder,key
local bays={{0,-24.4,0},{8.1,-24.2,-7},{-16,-22.9,20},{16,-22.9,-20}} -- iguais às VAGAS de Oficina.luau
function M.clear()
	if folder then folder:Destroy() end
	folder,key=nil,nil
end
function M.update(d,zone)
	if zone~="Shop" then M.clear() return end
	local ids={}
	for _,id in C.RobotOrder do if d.garage and d.garage[id] and #ids<#bays then table.insert(ids,id) end end
	while Input.TouchEnabled and #ids>1 do table.remove(ids) end
	local now={}
	for _,id in ids do
		local r=d.garage[id]
		local parts={id,r.paint,r.number,r.robotName or ""}
		for _,slot in C.Slots do table.insert(parts,r.parts[slot.key]..C.model(r,slot.key)) end
		table.insert(now,table.concat(parts,"."))
	end
	local nextKey=table.concat(now,"|")
	if nextKey==key then return end
	M.clear()
	key=nextKey
	folder=Instance.new("Folder")
	folder.Name="ColecaoDaGaragem"
	folder.Parent=workspace
	for i,id in ids do
		local r,bay=d.garage[id],bays[i]
		local info=C.fighter(r)
		local spec=table.clone(info.spec)
		spec.leve=i>1
		local model=Robot.build(folder,CFrame.new(600+bay[1],1,bay[2])*CFrame.Angles(0,math.rad(180+bay[3]),0),spec)
		local gui=Instance.new("BillboardGui")
		gui.Size,gui.StudsOffset,gui.MaxDistance,gui.LightInfluence=UDim2.fromOffset(190,26),Vector3.new(0,1.6,0),60,0
		local text=Instance.new("TextLabel")
		text.Size,text.BackgroundTransparency,text.Text=UDim2.fromScale(1,1),1,info.name
		text.Font,text.TextSize,text.TextColor3,text.TextStrokeTransparency=Enum.Font.GothamBold,17,Color3.fromHex("FFB52E"),.3
		text.Parent=gui
		gui.Parent=model.PrimaryPart
	end
end
return M
