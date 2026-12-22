-- Motor da arena. O cliente só escolhe a ação e reproduz a coreografia.
-- Relógio, janela de acerto, equipamento, energia, placar e prêmio são do servidor.
-- Rivais, golpes e regras ajustáveis ficam em Config (C.Foes, C.Moves, C.Combat).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local C = require(game.ReplicatedStorage.Steel.Config)
local Ring = require(game.ReplicatedStorage.Steel.Ring)
local R = C.Ring
local nextMatch=0
local Fight = {}
local remote, api
local rng = Random.new()
local rooms, playing, lastInput = {}, {}, {}
local waiting = {}
local stopping=false
local FOES, MOVES, RULES = C.Foes, C.Moves, C.Combat
local function now()
	return workspace:GetServerTimeNow()
end

local function send(player, packet)
	if player and player.Parent == Players then
		remote:FireClient(player, "Battle", packet)
	end
end

local function corner(player, info)
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return { player = player, root = root, anchored = root and root.Anchored,
		info = info, s = info.stats, wins = 0, played = 0, hits=0 }
end

-- Os pacotes de atualização não repetem os modelos e não levam referências de servidor.
local function snapshot(f)
	return { pos=f.pos, dir=f.dir, aim=f.aim, guarding=f.holding, hp = f.hp, energy = f.energy, wins = f.wins,
		action = f.action, start = f.start, finish = f.finish }
end

local function sync(room, time, effects)
	local packet = { kind = "State", match=room.id, at=time, phase = room.phase, round = room.round,
		untilTime = room.deadline, winner = room.winner, decision = room.decision,
		a = snapshot(room[1]), b = snapshot(room[2]), effects = effects }
	send(room[1].player, packet)
	send(room[2].player, packet)
	room.lastSync = time
end

local function resetRound(room, time)
	room.round += 1
	local intro = room.round == 1
	room.phase = intro and "Intro" or "Count"
	room.winner, room.decision = nil, nil
	local timing = C.Entrance
	room.deadline = time + (intro and timing.lead + 2*(timing.walk + timing.pose) or timing.countdown)
	for i = 1, 2 do
		local f = room[i]
		f.hp, f.energy, f.active = f.s.hp, f.s.energy, false
		f.action, f.start, f.finish, f.contact = "Idle", time, time, nil
		f.lastPunch, f.repeats = nil, 0
		f.pos,f.dir,f.aim=Ring.origin(i),Vector3.zero,nil
		f.nextDrive,f.inputUntil,f.retreatUntil=0,0,0
		f.wind,f.holding,f.guardUntil,f.guardAt={},false,0,0
		f.pending=nil
		f.react, f.nextAI = nil, room.deadline + 0.65
	end
	sync(room, time)
end

local function begin(p1, p2, level, bot)
	local a = corner(p1, api.fighter(p1))
	local b = corner(p2, p2 and api.fighter(p2) or bot)
	local time = now()
	nextMatch+=1
	local room = { a, b, id=nextMatch, level = level, round = 0, tick = time }
	rooms[room] = true
	for i = 1, 2 do
		local f = room[i]
		if f.player then
			playing[f.player] = room
			if f.root then f.root.Anchored = true end
			send(f.player, { kind = "Start", side = i, a = a.info, b = b.info, pvp = p2 ~= nil })
		end
	end
	resetRound(room, time)
end

local function decided(room)
	local need = math.ceil(RULES.bestOf / 2)
	return room.phase == "End" and (room[1].wins >= need or room[2].wins >= need or room.round >= RULES.bestOf)
end

local function finalWinner(room)
	local diff = room[1].wins - room[2].wins
	return diff ~= 0 and (diff > 0 and 1 or 2) or nil
end

local function finish(room, winner, quitter)
	if not rooms[room] then return end
	rooms[room] = nil
	for i = 1, 2 do
		local f = room[i]
		if f.player then
			playing[f.player] = nil
			if f.root and f.root.Parent then f.root.Anchored = f.anchored end
		end
	end
	local pvp = room[2].player ~= nil
	local done = decided(room)
	local walkout=quitter and not done
	-- Fecha os dois registros antes de qualquer operação que possa ceder execução.
	local messages
	if pvp then
		messages=api.ranked(room[1].player,room[2].player,winner,walkout,
			room[1].hits>=C.PvP.minHits and room[2].hits>=C.PvP.minHits)
	else
		local f=room[1]
		messages={api.campaign(f.player,room.level,winner,walkout,f.played>=room.round)}
	end
	for i=1,2 do
		local p=room[i].player
		if not p then continue end
		local message=messages[i] or "Empate. Nenhum prêmio nesta luta."
		if quitter==p then
			send(p,{kind="Exit"})
			if p.Parent==Players then api.notice(p,message) end
		else
			send(p,{kind="Result",won=winner==i,draw=winner==nil,wo=walkout,
				message=message,chapter=not pvp and room.level or nil,
				score=tostring(room[i].wins).."  ×  "..tostring(room[3-i].wins)})
		end
	end
end

local function startMove(room, index, move, time)
	local atk, def = room[index], room[3-index]
	local rule = C.move(atk.info.spec,move)
	if not rule or room.phase ~= "Fight" or time >= room.deadline then return false end
	-- Um golpe que ainda não foi processado não pode ser apagado por outro.
	if time < atk.finish or atk.contact or atk.energy < rule.cost then return false end
	local seconds = C.duration(atk.s,rule)
	atk.action, atk.start, atk.finish = move, time, time + seconds
	atk.energy -= rule.cost
	atk.aim=rule.contact and (def.pos-atk.pos).Unit or nil
	if rule.contact then
		atk.pulse,atk.scored=1,false
		atk.contact = time + seconds * rule.contact
		if not def.player then
			-- A partir de Quina, ataques iguais seguidos ficam mais previsíveis.
			atk.repeats = atk.lastPunch == move and atk.repeats + 1 or 0
			atk.lastPunch = move
			local bonus = math.clamp(atk.repeats-1, 0, 3) * (room.level-1) * 0.03
			if rng:NextNumber() < FOES[room.level].reflex + bonus then
				def.react = math.max(time + 0.14, atk.contact - 0.23)
			end
		end
	end
	return true
end

local function cpu(room, time)
	local bot = room[2]
	if bot.player or bot.finish > time then return false end
	local foe = FOES[room.level]
	local move
	if bot.react and time >= bot.react then
		bot.react = nil
		if room[1].contact then
			move = foe.react
		end
	elseif time >= bot.nextAI then
		if (bot.pos-room[1].pos).Magnitude>R.botRange+.55 then return false end
		local roll = rng:NextNumber()
		if bot.energy >= 60 and roll < foe.special then
			move = "Special"
		elseif roll < 0.40 then
			move = foe.guard
		elseif roll < foe.heavy then
			move = "Right"
		else
			move = "Left"
		end
	end
	if not move then return false end
	if bot.energy < MOVES[move].cost then move = "Left" end
	local ok = startMove(room, 2, move, time)
	bot.nextAI = math.max(time, bot.finish) + foe.pause * rng:NextNumber(0.60, 1.35)
	return ok
end

-- Um vetor de intenção move o robô. A posição, a mira e o tempo são do servidor.
local function footwork(room,time)
	local a,b=room[1],room[2]
	if not b.player then
		local toward=a.pos-b.pos
		local d=toward.Magnitude
		local axis=toward.Unit
		local side=Vector3.new(-axis.Z,0,axis.X)*(math.floor((time-room.bell)/1.7)%2==0 and 1 or -1)
		local retreat=time<b.retreatUntil or (b.energy<16 and d<7.6)
		if d>R.botRange+.4 and not retreat then
			b.dir=(axis+side*.22).Unit
		elseif retreat or d<R.separation+.12 then
			b.dir=(-axis+side*.32).Unit
		else
			b.dir=side*R.circle+axis*math.clamp(d-R.botRange,-.7,.7)
		end
	end
end

local function advanceFloor(room,untilTime)
	local a,b=room[1],room[2]
	local t=room.floorTime
	if untilTime<=t then return end
	-- Limita ilhas de simulação após um travamento. Os contatos partem o passo.
	t=math.max(t,untilTime-.25)
	while t<untilTime do
		local nextT=math.min(t+1/30,untilTime)
		local dt=nextT-t
		local pa,pb=a.pos,b.pos
		for i=1,2 do
			local f=room[i]
			if f.player and t>=f.inputUntil then f.dir=Vector3.zero end
			if f.dir.Magnitude>.001 then
				local v=f.dir*Ring.speed(f.s,f.action)*dt
				f.pos=Ring.walk(f.pos,i==1 and pb or pa,v)
			end
		end
		if (a.pos-b.pos).Magnitude<R.separation-.002 then a.pos,b.pos=pa,pb end
		t=nextT
	end
	room.floorTime=untilTime
end

local function dropGuard(f,time)
	f.holding=false
	if f.action=="Block" and f.player then
		f.action="Idle"
		f.start,f.finish=time,time+R.guardRecovery
	end
end

local function guard(f,time)
	if f.action=="Block" then
		f.finish=f.inputUntil
	elseif f.action=="Idle" and time>=f.finish and f.energy>=MOVES.Block.cost then
		f.action,f.start,f.finish="Block",time,f.inputUntil
		f.energy-=MOVES.Block.cost
	end
end

local function connect(room, index, effects)
	local atk, def = room[index], room[3-index]
	local contact = atk.contact
	atk.contact = nil
	local rule=C.move(atk.info.spec,atk.action)
	if rule.pulses then
		atk.pulse+=1
		local nextAt=rule.pulses[atk.pulse]
		if nextAt then atk.contact=atk.start+(atk.finish-atk.start)*nextAt end
	end
	if not atk.player then atk.retreatUntil=contact+R.retreat end
	if not Ring.inReach(atk.pos,atk.aim,def.pos,rule) then
		table.insert(effects,{target=3-index,result="Miss",damage=0})
		return
	end
	atk.active = true
	local armor=math.clamp(def.s.defense,0,70)*(1-(rule.pierce or 0))
	local amount=atk.s.damage*rule.power*(1-armor/100)
	local result = "Hit"
	-- Use o instante do contato, mesmo se o Heartbeat atrasar.
	if contact >= def.start and contact < def.finish then
		local progress = (contact - def.start) / (def.finish - def.start)
		if def.action == "Dodge" and progress <= RULES.dodgeWindow then
			result, amount = "Dodge", 0
			def.energy = math.min(def.s.energy, def.energy + RULES.dodgeRefund)
		elseif def.action == "Block" and (def.holding or progress <= RULES.blockWindow) then
			result = "Block"
			amount *= rule.chip or (atk.action == "Special" and RULES.blockChipSpecial or RULES.blockChip)
			def.energy = math.min(def.s.energy, def.energy + RULES.blockRefund)
		end
	end
	if result ~= "Hit" then def.active = true end
	local damage = math.min(def.hp, math.round(amount))
	if damage>0 and not atk.scored then atk.hits+=1 atk.scored=true end
	def.hp -= damage
	if rule.push and result=="Hit" then
		def.pos=Ring.clamp(def.pos+(def.pos-atk.pos).Unit*rule.push)
	end
	table.insert(effects, { target = 3-index, result = result, damage = damage, heavy = atk.action == "Special" or rule.heavy, weapon=atk.info.spec.models and atk.info.spec.models[atk.action:gsub("Skill$","").."Arm"] })
end

local function step(room, time)
	local dt = math.clamp(time - room.tick, 0, 0.25)
	room.tick = time
	if room.phase == "Intro" then
		if time >= room.deadline then
			room.phase, room.deadline = "Count", time + C.Entrance.countdown
			room[2].nextAI = room.deadline + .65
			sync(room, time)
		end
		return
	elseif room.phase == "Count" then
		if time >= room.deadline then
			room.phase, room.deadline = "Fight", time + RULES.round
			room.bell,room.floorTime=time,time
			sync(room, time)
		end
		return
	elseif room.phase == "End" then
		if time < room.deadline then return end
		if decided(room) then
			finish(room, finalWinner(room))
		else
			resetRound(room, time)
		end
		return
	end
	local effects, changed = {}, false
	local a, b = room[1], room[2]
	-- Processar contatos em ordem cronológica, antes de expirar a guarda.
	-- No mesmo quadro, só um contato simultâneo permite o nocaute duplo.
	local cutoff = math.min(time,room.deadline)
	footwork(room,time)
	-- Cada pulso reavalia distância, direção, esquiva e guarda. Uma queda de
	-- quadros não pode pular pulsos nem antecipar um golpe posterior ao KO.
	while a.hp>0 and b.hp>0 do
		local ta,tb=a.contact or math.huge,b.contact or math.huge
		local at=math.min(ta,tb)
		if at>cutoff then break end
		advanceFloor(room,at)
		local first=ta<=tb and 1 or 2
		connect(room,first,effects)
		if math.abs(ta-tb)<.001 and math.max(ta,tb)<=cutoff then
			connect(room,3-first,effects)
		end
	end
	advanceFloor(room,cutoff)
	for i = 1, 2 do
		local f = room[i]
		if f.holding then
			if f.action=="Block" then f.energy=math.max(0,f.energy-dt*R.guardDrain) end
			if time>=f.guardUntil or f.energy<=0 then dropGuard(f,time) else guard(f,time) end
		end
		-- Regenera mesmo atacando, porém mais lentamente que em repouso.
		-- Na guarda quase não regenera: defender o tempo todo esgota a energia.
		local busy = time < f.finish
		local rate = not busy and RULES.regenIdle or (f.action == "Block" and RULES.regenGuard or RULES.regenBusy)
		f.energy = math.min(f.s.energy, f.energy + dt * rate)
		if time >= f.finish and f.action ~= "Idle" then
			f.action, f.aim, changed = "Idle", nil, true
		end
	end
	for i=1,2 do
		local f=room[i]
		if f.pending and time>=f.pending.ready then
			local id=f.pending.id
			f.pending=nil
			if startMove(room,i,id,time) then changed=true end
		end
	end
	local ko = a.hp <= 0 or b.hp <= 0
	if ko or time >= room.deadline then
		-- No limite de tempo vale a fração da vida que cada um preservou.
		local diff = a.hp * b.s.hp - b.hp * a.s.hp
		local w = diff ~= 0 and (diff > 0 and 1 or 2) or nil
		if w then room[w].wins += 1 end
		room.phase, room.deadline, room.winner = "End", time + 2.6, w
		room.decision = not w and "EMPATE" or (ko and "N O C A U T E" or "POR PONTOS")
		for i = 1, 2 do
			local f = room[i]
			if f.active then f.played += 1 end
			f.dir,f.aim,f.holding=Vector3.zero,nil,false
			f.action = f.hp == 0 and "KO" or "Idle"
			f.start, f.finish, f.contact = time, time + 1.25, nil
		end
		sync(room, time, effects)
		return
	end
	if cpu(room, time) or changed or #effects > 0 or time - room.lastSync >= R.sync then
		sync(room, time, effects)
	end
end

function Fight.busy(player)
	return waiting[player] ~= nil or playing[player] ~= nil or api.locked(player)
end

-- Parada coletiva não é abandono. Resolver todas as salas antes de fechar perfis.
function Fight.shutdown()
	stopping=true
	for room in pairs(rooms) do
		finish(room,decided(room) and finalWinner(room) or nil)
	end
end

function Fight.remove(player,interrupted)
	lastInput[player] = nil
	if waiting[player] then
		api.dequeue(player,waiting[player])
		waiting[player] = nil
		send(player, { kind = "Exit" })
	end
	local room = playing[player]
	if room then
		-- Luta decidida: vale o placar final, inclusive para quem saiu no replay.
		-- Luta indefinida: finish aplica o W.O. a quem ficou.
		local winner = room[1].player == player and 2 or 1
		if decided(room) then winner = finalWinner(room)
		elseif interrupted then winner=nil end
		finish(room, winner, if interrupted then nil else player)
	end
end

-- Apenas o pareador do servidor consegue iniciar um PvP.
function Fight.pair(a,b,ta,tb)
	if stopping or a==b or not ta or not tb or waiting[a]~=ta or waiting[b]~=tb then return false end
	if not api.available(a) or not api.available(b) then return false end
	waiting[a],waiting[b]=nil,nil
	begin(a,b,1)
	return true
end
function Fight.await(p,t)
	if stopping or playing[p] or waiting[p] then return false end
	waiting[p]=t
	send(p,{kind="Queue",transfer=true})
	return true
end
function Fight.fail(p,t,reason)
	if waiting[p]~=t then return end
	Fight.remove(p)
	api.notice(p,reason)
end

function Fight.handle(player, action, param)
	if stopping then return end
	-- Um cancelamento atrasado da busca nunca abandona uma luta já iniciada.
	if action == "CancelSearch" then
		if waiting[player] and not waiting[player].moving then
			Fight.remove(player)
			if param=="Campaign" then send(player,{kind="Campaign"}) end
		end
		return
	end
	if action == "Cancel" and playing[player] then
		Fight.remove(player)
		return
	end
	local time = now()
	local room=playing[player]
	if room and (action=="Drive" or action=="Wind" or action=="Guard" or action=="Move") then
		if room.phase~="Fight" or time>=room.deadline then return end
		local index=room[1].player==player and 1 or 2
		local f=room[index]
		if action=="Drive" then
			if time<f.nextDrive or type(param)~="table" or param.round~=room.round or param.match~=room.id then return end
			local dir=Ring.intent(param.x,param.z)
			if not dir then return end
			-- Uma virada recebida após o impacto não pode alterar o passado.
			if time>=(room[1].contact or math.huge) or time>=(room[2].contact or math.huge) then
				step(room,time)
				if room.phase~="Fight" then return end
			end
			f.nextDrive=time+.022
			f.dir=dir
			f.inputUntil=time+R.stale
			if f.holding then
				f.guardUntil=f.inputUntil
				if f.action=="Block" then f.finish=f.guardUntil end
			end
			return
		end
		if action=="Wind" then
			if param=="Left" or param=="Right" then
				f.wind[param]=time
			elseif param=="Reset" then f.wind={} end
			return
		end
		if action=="Guard" then
			if type(param)~="boolean" or param==f.holding then return end
			if param and time<(f.guardAt or 0) then return end
			if time>=(room[1].contact or math.huge) or time>=(room[2].contact or math.huge) then step(room,time) end
			if room.phase~="Fight" then return end
			if param then
				f.guardAt=time+.08
				f.holding=true
				f.inputUntil=time+R.stale
				f.guardUntil=f.inputUntil
				guard(f,time)
			else dropGuard(f,time) end
			sync(room,time)
			return
		end
		if type(param)~="string" or param=="Block" or not MOVES[param] then return end
		local hand=param:match("^(%a+)Skill$")
		local since=f.wind[hand or param]
		f.wind[hand or param]=nil
		if hand and (not since or time-since<R.hold-.10 or time-since>2) then return end
		if lastInput[player] and time-lastInput[player]<.065 then return end
		lastInput[player]=time
		if time>=(room[1].contact or math.huge) or time>=(room[2].contact or math.huge) then step(room,time) end
		if hand and time<since+R.hold then
			f.pending={id=param,ready=since+R.hold}
			return
		end
		if startMove(room,index,param,time) then sync(room,time) end
		return
	end
	if action~="Campaign" and action~="PvP" then return end
	if Fight.busy(player) or not api.available(player) then
		api.notice(player,"Termine a ação atual para buscar um duelo.")
		return
	end
	if action=="Campaign" then
		if not api.unlocked(player,param) then
			api.notice(player,"Vença o capítulo anterior para liberar este rival.")
			return
		end
		begin(player,nil,param,C.foe(param))
	else
		local t={}
		waiting[player]=t
		send(player,{kind="Queue"})
		api.enqueue(player,t)
	end
end

function Fight.init(event, hooks)
	remote, api = event, hooks
	RunService.Heartbeat:Connect(function()
		local time = now()
		for room in pairs(rooms) do
			if time - room.tick >= 1/45 then step(room, time) end
		end
	end)
end

return Fight
