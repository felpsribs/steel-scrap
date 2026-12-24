-- Pá física de cada jogador. A cabeça acompanha o punho pelo RightGrip do avatar.
local C=require(game.ReplicatedStorage.Steel.Config)
local Tween=game:GetService("TweenService")
local S={}
-- Todas as regiões de mineração do circuito usam a ferramenta física.
local mines={}
for _,l in C.Circuit do mines[l.region]=true end
local base=CFrame.new(0,0.32,0)*CFrame.Angles(-0.45,0,0)
function S.equip(player,data,zone)
	local char=player.Character
	if not char then return end
	local pack=player:FindFirstChildOfClass("Backpack")
	for _,folder in ipairs({char,pack}) do
		for _,old in ipairs(folder:GetChildren()) do
			if old:IsA("Tool") and old:GetAttribute("SteelTool") then old:Destroy() end
		end
	end
	local hum=char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health<=0 or not mines[zone] then return end
	local tier=C.tier(data)
	local spec=C.Tools[tier]
	local item=Instance.new("Tool")
	item.Name=spec.name
	item.CanBeDropped=false
	item.Grip=base
	item:SetAttribute("SteelTool",true)
	item:SetAttribute("Tier",tier)
	local handle
	local function bar(name,x,y,z,w,h,d,col,mat,angle)
		local p=Instance.new("Part")
		p.Name=name
		p.Size=Vector3.new(w,h,d)
		p.CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,0,math.rad(angle or 0))
		p.Color=col
		p.Material=mat or Enum.Material.Metal
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p.Massless=true
		p.Parent=item
		if handle then
			local link=Instance.new("WeldConstraint")
			link.Part0=handle
			link.Part1=p
			link.Parent=p
		end
		return p
	end
	local dark=Color3.fromRGB(40,44,51)
	local metal=Color3.fromRGB(177,184,179)
	local finish=tier==1 and Enum.Material.CorrodedMetal or Enum.Material.DiamondPlate
	handle=bar("Handle",0,0,0,.15,3,.15,tier==1 and Color3.fromRGB(131,82,43) or metal,tier==1 and Enum.Material.Wood or nil)
	bar("Punho",0,.32,0,.2,.82,.2,dark,Enum.Material.Rubber)
	bar("Cabo",0,2,0,.77,.16,.18,dark)
	for _,side in ipairs({1,-1}) do
		bar("Garfo",side*.23,1.75,0,.12,.6,.14,spec.color,nil,-side*24)
		bar("Aba",side*.48,-1.95,.04,.14,.8,.19,spec.color,finish,side*-7)
		if tier>=3 then bar("Pistão",.16*side,-1.03,0,.105,1.1,.12,spec.color) end
	end
	bar("Lâmina",0,-1.91,0,1.02,.89,.13,spec.color,finish)
	bar("Nervura",0,-1.65,-.09,.18,.98,.1,metal)
	local blade=bar("Gume",0,-2.39,0,.9,.13,.14,tier>=5 and spec.color or metal,tier>=5 and Enum.Material.Neon or nil)
	-- Ferramentas da expansão: silhueta provisória, montada só com peças simples.
	local neon=Enum.Material.Neon
	if tier==6 then
		for i=0,2 do bar("Bobina",0,-.45+i*.34,0,.34,.12,.34,i==1 and spec.color or dark,i==1 and neon or nil) end
	elseif tier==7 then
		for _,side in ipairs({1,-1}) do
			bar("Cilindro",side*.27,-.55,0,.2,1.35,.2,dark)
			bar("Haste",side*.27,-1.35,0,.1,.6,.1,metal)
		end
		bar("Garra",0,-2.52,.12,1.16,.2,.3,spec.color)
	elseif tier==8 then
		for _,side in ipairs({1,-1}) do
			bar("Polo",side*.52,-2.3,0,.24,.72,.3,side==1 and Color3.fromRGB(214,60,66) or Color3.fromRGB(66,120,224))
			bar("Contato",side*.52,-2.72,0,.24,.14,.3,metal)
		end
		bar("Ímã",0,-1.3,0,.86,.26,.34,spec.color,neon)
	elseif tier==9 then
		bar("Emissor",0,-1.05,0,.5,.3,.36,dark)
		bar("Feixe",0,-2.2,0,.62,1.25,.06,spec.color,neon)
	elseif tier==10 then
		bar("Anel",0,-1.25,0,1.24,.12,.5,spec.color,neon)
		bar("Anel",0,-2.62,0,1,.1,.42,spec.color,neon)
		bar("Singularidade",0,-1.95,-.16,.44,.44,.3,Color3.fromRGB(24,12,36),neon,45)
	end
	-- A trilha dura somente durante a pancada. Não fica desenhando no mapa ao andar.
	local a,b=Instance.new("Attachment"),Instance.new("Attachment")
	a.Position,b.Position=Vector3.new(-.44,0,0),Vector3.new(.44,0,0)
	a.Parent,b.Parent=blade,blade
	local trail=Instance.new("Trail")
	trail.Enabled=false
	trail.Attachment0,trail.Attachment1=a,b
	trail.Color=ColorSequence.new(spec.color)
	trail.LightEmission=.72
	trail.Lifetime=.12
	trail.Transparency=NumberSequence.new(.42,1)
	trail.Parent=blade
	if pack then item.Parent=pack hum:EquipTool(item) else item.Parent=char end
end
-- Poses da pancada (radianos em X sobre o Grip base). Cada pose dura time/6.
S.Poses={1.05,-.81,.18,1.05,-.81,0}
S.Base=base
-- O servidor continua dono do tempo. Os atributos na Tool permitem que os clientes
-- animem a pá localmente, sem o Grip replicado aos saltos:
--   DigStart  = workspace:GetServerTimeNow() no início da pancada
--   DigTime   = duração total em segundos (impactos em 1/3 e 5/6)
--   ServerAnim = true quando o próprio servidor ainda anima o Grip (fallback);
--                o cliente não deve animar essa Tool nesse caso.
-- clientAnim chega true depois que o dono enviou o comando "ShovelAnim".
function S.swing(item,time,clientAnim)
	local trail=item.Gume.Trail
	item:SetAttribute("DigTime",time)
	item:SetAttribute("ServerAnim",not clientAnim)
	local stamp=workspace:GetServerTimeNow()
	item:SetAttribute("DigStart",stamp)
	for i,angle in ipairs(S.Poses) do
		-- Marcação absoluta para casar com o áudio e as faíscas em 1/3 e 5/6 da ação.
		task.delay((i-1)*time/6,function()
			if not item.Parent or item:GetAttribute("DigStart")~=stamp then return end
			trail.Enabled=i==2 or i==5
			if clientAnim then
				if i==#S.Poses then item.Grip=base end
				return
			end
			local tw=Tween:Create(item,TweenInfo.new(time/6,Enum.EasingStyle.Sine),{Grip=base*CFrame.Angles(angle,0,0)})
			tw:Play()
		end)
	end
end
return S
