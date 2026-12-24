--!nonstrict
-- Camada local para o estádio. Battle é o único receptor dos pacotes da partida.
-- Compartilha o relógio de baixa frequência de Ambiente. Sem conexões por espectador.
local T={}
local Config=require(game:GetService("ReplicatedStorage"):WaitForChild("Steel"):WaitForChild("Config"))
local populate=require(script.Parent:WaitForChild("Arquibancada"))
local screens,motion,lamps,jets={},{},{},{}
local root,match,state,result
local mobile=game:GetService("UserInputService").TouchEnabled
local elapsed,peak,untilT=0,0,0
local lastTime,lastPhase,previousBudget
local optionalLights,detail={},{}
local function index()
	if root and root.Parent then return true end
	local world=workspace:FindFirstChild("SteelWorld")
	root=world and world:FindFirstChild("Arena")
	if not root then return false end
	table.clear(screens) table.clear(motion) table.clear(lamps) table.clear(jets)
	table.clear(optionalLights) table.clear(detail)
	previousBudget=nil
	local groups,seats={},{}
	for _,p in root:GetDescendants() do
		if p:IsA("Model") and p:GetAttribute("LugarAmigo") then
			table.insert(seats,p)
		elseif p:IsA("SurfaceGui") and p.Name=="Transmissao" then
			table.insert(screens,p)
		elseif p:IsA("SpotLight") and p:GetAttribute("Canto") then
			table.insert(lamps,{p,p.Brightness,p:GetAttribute("Canto")})
		elseif p:IsA("Light") then
			local holder=p.Parent
			if holder.Name=="Luz externa" or holder.Name=="Passagem de luz" or holder.Name=="Ilha de luz"
				or (holder.Name=="Difusor" and holder.Position.Z>0) then
				table.insert(optionalLights,p)
			end
		elseif p:IsA("SurfaceGui") and p.MaxDistance<85 then
			table.insert(detail,{p,p.MaxDistance})
		elseif p:IsA("ParticleEmitter") and p.Name=="Partida" then
			table.insert(jets,p)
		elseif p:IsA("BasePart") then
			local pivot=p:GetAttribute("Ombro")
			if pivot then
				local id=p:GetAttribute("FaseTorcida")
				local group=groups[id]
				if not group then
					group={pivot=pivot,id=id,parts={},up=(p.Position.Y>pivot.Position.Y)}
					groups[id]=group
					table.insert(motion,group)
				end
				table.insert(group.parts,{p,pivot:ToObjectSpace(p.CFrame)})
			end
		end
	end
	task.spawn(populate,game:GetService("Players"),seats,mobile and 4 or 8)
	return true
end
local function reset()
	for _,g in screens do
		g.Azul.Text,g.Vermelho.Text="STEEL","SCRAP"
		g.AzulPontos.Text,g.VermelhoPontos.Text="01   AZUL","02   VERMELHO"
		g.AzulPV.Size,g.VermelhoPV.Size=UDim2.fromScale(.28,.075),UDim2.fromScale(.28,.075)
		g.Tempo.Text,g.Titulo.Text,g.Rodape.Text="X1","LIGA DE AÇO","CÚPULA DA FORJA"
	end
	for _,v in lamps do v[1].Brightness=v[2] end
	match,state,result,lastTime,lastPhase=nil,nil,nil,nil,nil
	peak,untilT=0,0
end
local function excite(level,seconds,side)
	peak,untilT=level,os.clock()+seconds
	for _,v in lamps do
		v[1].Brightness=v[2]*(not side and 1.45 or (v[3]==side and 2.05 or .66))
	end
end
local function display(force)
	if not state or not match or result then return end
	local now=workspace:GetServerTimeNow()
	local remaining=math.max(0,math.ceil(state.untilTime-now))
	local me=match.side
	local mine=me==1 and state.a or state.b
	local other=me==1 and state.b or state.a
	local left=me==1 and match.a or match.b
	local right=me==1 and match.b or match.a
	local phase=state.phase
	local title="PRIMEIRO A 3"
	local status=phase=="Count" and "PREPARAR" or "EM COMBATE"
	local time=string.format("%02d",remaining)
	if phase=="Intro" then
		title,status,time="DUELO","ENTRADA","VS"
	elseif phase=="Ultimate" then
		local owner=state.movie==me and left or right
		title,status,time=(Config.Cores[owner.core and owner.core.id] or Config.Cores.Base).ultimate,owner.name,"!"
	elseif phase=="End" and state.riseAt and not state.final then
		title,status="CONTAGEM","KNOCKDOWN"
		time=Config.knockdownCount(state,me,match.watching,now)
		if time=="" then
			time=not match.watching and mine.recovery and not mine.rising and (remaining.." s") or "DE PÉ!"
		end
	elseif phase=="End" then
		title=state.decision
		time=mine.wins.." × "..other.wins
		status=state.winner and (state.winner==me and "AZUL VENCEU" or "VERMELHO VENCEU") or "EMPATE"
	end
	if not force and time==lastTime then return end
	for _,g in screens do
		if force then
			g.Azul.Text,g.Vermelho.Text=left.name,right.name
			g.AzulPontos.Text="AZUL   /   "..mine.wins
			g.VermelhoPontos.Text="VERMELHO   /   "..other.wins
			g.AzulPV.Size=UDim2.fromScale(.28*math.clamp(mine.hp/left.stats.hp,0,1),.075)
			g.VermelhoPV.Size=UDim2.fromScale(.28*math.clamp(other.hp/right.stats.hp,0,1),.075)
			g.Titulo.Text,g.Rodape.Text=title,status
		end
		g.Tempo.Text=time
	end
	lastTime=time
end
local function sound(file,volume,speed)
	local s=Instance.new("Sound")
	s.SoundId="rbxasset://sounds/"..file
	s.Volume,s.PlaybackSpeed=volume,speed
	s.Parent=game:GetService("SoundService")
	s:Play()
	game:GetService("Debris"):AddItem(s,3)
end
function T.receive(p)
	if not index() then return end
	if p.kind=="Exit" then reset()
	elseif p.kind=="Start" then
		reset()
		match=p
	elseif p.kind=="State" and match then
		local changed=p.phase~=lastPhase
		local refresh=changed or not state or state.final~=p.final or state.a.hp~=p.a.hp or state.b.hp~=p.b.hp
		state=p
		if changed then
			if p.phase=="Count" then
				excite(.74,2.4)
				if p.round==1 then
					for _,jet in jets do jet:Emit(mobile and 2 or 6) end
					sound("action_get_up.mp3",.12,.62)
				end
			elseif p.phase=="Fight" then
				-- O gongo é reproduzido pelo próprio Battle.
				excite(1,1.65)
			elseif p.phase=="End" then
				excite(1,2.65,p.winner and (p.winner==match.side and -1 or 1))
			end
		elseif p.phase=="Fight" then
			for _,e in p.effects or {} do
				if e.result=="Hit" and (e.heavy or e.damage>=15) then excite(.85,1.16) break end
			end
		end
		lastPhase=p.phase
		display(refresh)
	elseif p.kind=="Result" and match then
		result=p
		-- W.O. pode dar prêmio de participação sem creditar uma vitória.
		local status=p.wo and "W.O." or (p.draw and "EMPATE" or (p.won and "VITÓRIA AZUL" or "VITÓRIA VERMELHA"))
		for _,g in screens do g.Titulo.Text,g.Tempo.Text,g.Rodape.Text="FINAL",p.score,status end
		excite(.9,3,(not p.wo and not p.draw and (p.won and -1 or 1) or nil))
		sound("volume_slider.ogg",.16,1.14)
	end
end
function T.tick(t,low)
	if not index() or t<elapsed then return end
	local cheap=low or mobile
	if previousBudget~=cheap then
		previousBudget=cheap
		for _,l in optionalLights do l.Enabled=not cheap end
		for _,pair in detail do pair[1].MaxDistance=cheap and math.min(pair[2],40) or pair[2] end
	end
	elapsed=t+(cheap and .124 or .065)
	display(false)
	if untilT>0 and t>=untilT then
		untilT,peak=0,0
		for _,v in lamps do v[1].Brightness=v[2] end
	end
	for i,g in motion do
		if cheap and i%3~=1 then continue end
		local phase=g.id*2.34
		local wave=math.sin(t*(2.8+g.id%6*.47)+phase)
		local burst=math.min(1,math.max(0,(untilT-t)*1.8-(g.id%5)*.19))*peak
		local angle=g.up and .17*wave+burst*.24*math.sin(t*8+phase)
			or -.075*wave-burst*(1.37+.45*math.sin(t*6+phase))
		local cf=g.pivot*CFrame.Angles(angle,0,(.06+burst*.11)*wave)
		for _,piece in g.parts do piece[1].CFrame=cf*piece[2] end
	end
end
return T
