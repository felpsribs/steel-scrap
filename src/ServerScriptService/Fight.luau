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
local waiting,watching = {},{}
local invites,inviteAt = {},{}
local FOES, MOVES, RULES = C.Foes, C.Moves, C.Combat
local function now()
	return workspace:GetServerTimeNow()
end

local function send(player, packet)
	if player and player.Parent == Players then
		remote:FireClient(player, "Battle", packet)
	end
end

-- Núcleo do lutador. grow soma por nível de maestria. O PvP chega aqui com nível fixo.
local function core(info)
	local id=info.core and C.Cores[info.core.id] and info.core.id or "Base"
	return id,C.Cores[id],math.clamp(info.core and info.core.level or 1,1,10)-1
end
local function corner(player, info)
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local id,rule,extra=core(info)
	return { player = player, root = root, anchored = root and root.Anchored,
		coreId=id, core=rule, extra=extra, dealt=0,
		info = info, s = info.stats, wins = 0, played = 0, hits=0 }
end

-- Os pacotes de atualização não repetem os modelos e não levam referências de servidor.
local function snapshot(f,time)
	return { pos=f.pos, dir=f.dir, aim=f.aim, guarding=f.holding, hp = f.hp, energy = f.energy, wins = f.wins,
		action=f.action, start=f.start, finish=f.finish, motion=f.motion, hand=f.hand,
		guard=f.guard, meter=f.meter, recover=f.recover, chain=f.chain, burst=f.burst,
		dashAt=f.dashAt, opening=f.opening, recovery=f.required and f.taps/f.required, rising=f.rising,
		slow=time<f.slowUntil and f.slow or nil, slowUntil=time<f.slowUntil and f.slowUntil or nil,
		burn=f.burn>0 and time<f.burnUntil or nil,
		emote=f.emote, emoteAt=f.emote and f.emoteAt }
end

local function sync(room, time, effects)
	room.seq=(room.seq or 0)+1
	local packet = { kind = "State", match=room.id, seq=room.seq, at=time, riseAt=room.riseAt, movie=room.movie, final=room.final, phase = room.phase, round = room.round,
		untilTime = room.deadline, winner = room.winner, decision = room.decision,
		a = snapshot(room[1],time), b = snapshot(room[2],time), effects = effects }
	send(room[1].player, packet)
	send(room[2].player, packet)
	for viewer in room.viewers do send(viewer,packet) end
	room.lastSync = time
end

local function resetRound(room, time)
	room.round += 1
	local intro = room.round == 1
	room.phase = intro and "Intro" or "Fight"
	room.winner,room.decision,room.riseAt,room.final=nil,nil,nil,false
	local timing = C.Entrance
	room.deadline = time + (intro and timing.lead + 2*(timing.walk + timing.pose) or room.remaining)
	room.bell,room.floorTime=time,time
	for i = 1, 2 do
		local f = room[i]
		if intro or f.hp<=0 then f.hp,f.recover=f.s.hp,0 end
		f.energy,f.active,f.guard=f.s.energy,false,RULES.guardLife
		f.meter=if intro then 0 else f.meter
		f.motion,f.hand,f.burst,f.rule=nil,nil,nil,nil
		f.opening,f.dashAt,f.chain,f.comboUntil,f.guardHealAt=0,0,0,0,0
		f.healAt=time+RULES.healDelay
		f.action, f.start, f.finish, f.contact = "Idle", time, time, nil
		f.lastPunch, f.repeats = nil, 0
		f.pos,f.dir,f.aim=if intro then Ring.origin(i) else f.pos,Vector3.zero,nil
		f.nextDrive,f.inputUntil,f.retreatUntil=0,0,0
		f.wind,f.holding,f.guardUntil,f.guardAt={},false,0,0
		f.emote,f.emoteAt=nil,nil
		f.slow,f.slowUntil,f.burn,f.burnUntil,f.burnRate,f.ember=1,0,0,0,0,0
		f.pending,f.taps,f.required,f.rising=nil,nil,nil,nil
		f.react, f.nextAI = nil, (intro and room.deadline or time) + 0.65
	end
	sync(room, time)
end

-- mode: Campaign, Boss, Ranked, Casual ou Invite. Só Ranked move pontos.
local function begin(p1, p2, level, foe, mode)
	local a = corner(p1, api.fighter(p1,mode))
	local b = corner(p2, p2 and api.fighter(p2,mode) or C.foe(foe==C.Boss and foe or level))
	if foe and mode=="Boss" then b.s=table.clone(b.s) b.s.hp=foe.hp b.info.stats=b.s end
	local time = now()
	nextMatch+=1
	local room = { a, b, id=nextMatch, viewers={}, level = level, round = 0, tick = time,
		mode=mode, foe=foe, theme=mode=="Campaign" and C.Circuit[C.circuit(level)].region or nil }
	a.room,b.room=room,room
	rooms[room] = true
	for i = 1, 2 do
		local f = room[i]
		if f.player then
			playing[f.player] = room
			if f.root then f.root.Anchored = true end
			send(f.player, { kind = "Start", match=room.id, side = i, a = a.info, b = b.info, pvp = p2 ~= nil,
				mode=mode, theme=room.theme, level=level })
		end
	end
	resetRound(room, time)
end

local function decided(room)
	return room.phase=="End" and room.final
end

local function finalWinner(room)
	if room.slain~=nil then return room.slain and 1 or nil end
	if room.onPoints or room.countOut then return room.winner end
	local diff = room[1].wins - room[2].wins
	return diff ~= 0 and (diff > 0 and 1 or 2) or nil
end

local function info(f)
	return {hits=f.hits,dealt=f.dealt,core=f.coreId}
end
local function finish(room, winner, quitter)
	if not rooms[room] then return end
	rooms[room] = nil
	for viewer in room.viewers do
		watching[viewer]=nil
		send(viewer,{kind="Exit"})
	end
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
			room[1].hits>=C.PvP.minHits and room[2].hits>=C.PvP.minHits,room.mode,{info(room[1]),info(room[2])}) or {}
	else
		local f=room[1]
		if room.mode=="Boss" then
			messages={api.boss and api.boss(f.player,winner,walkout,f.hits>=C.PvP.minHits,f.dealt)}
		else
			messages={api.campaign(f.player,room.level,winner,walkout,f.played>=room.round,info(f))}
		end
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
				message=message,mode=room.mode,chapter=not pvp and room.level or nil,
				score=tostring(room[i].wins).."  ×  "..tostring(room[3-i].wins)})
		end
	end
end

local function startMove(room, index, move, time)
	local atk, def = room[index], room[3-index]
	if room.phase~="Fight" or time>=room.deadline or time<atk.finish or atk.contact then return false end
	if atk.action=="Broken" or (atk.energy<MOVES.Left.cost and atk.action~="Idle" and atk.action~="Exhausted") then return false end
	if move=="Dodge" and time<atk.dashAt then return false end
	if move=="Special" and atk.meter<100 then return false end
	local jab=move=="Left"
	local chain=jab and (time<=atk.comboUntil and atk.chain or 0)+1 or 0
	local hand=if jab then (chain%2==1 and "Left" or "Right") else move:gsub("Skill$","")
	local rule=C.punch(atk.info.spec,move,hand)
	if not rule or atk.energy<rule.cost then return false end
	local axis=(def.pos-atk.pos).Unit
	local seconds=C.duration(atk.s,rule)
	if time<atk.slowUntil then seconds*=1+(1-atk.slow)*RULES.chill end
	if move=="Dodge" then seconds=rule.time end
	if move=="Special" then atk.meter=0 end
	atk.emote=nil
	atk.rule,atk.hand,atk.pending,atk.burst=rule,hand,nil,nil
	atk.chain,atk.comboUntil=chain,time+seconds+RULES.comboGap
	atk.action,atk.start,atk.motion,atk.finish=move,time,time+seconds,time+seconds
	atk.energy-=rule.cost
	atk.aim=rule.contact and axis or nil
	if move=="Dodge" then
		local dir=atk.dir
		if dir.Magnitude<.15 or (atk.player and time>=atk.inputUntil) then dir=-axis end
		atk.burst=dir.Unit*R.dashLength
		atk.dashAt=time+math.max(.24,R.dashCooldown-(atk.core.dash and atk.core.dash+atk.core.grow*atk.extra or 0))
	elseif rule.contact then
		atk.pulse,atk.scored,atk.marked=1,false,false
		atk.contact=time+seconds*rule.contact
		atk.burst=axis*(jab and .66 or 1.12)
		atk.riposte=time<atk.opening
		atk.opening=0
		if chain>=RULES.chain then
			atk.finish+=RULES.endLag
			atk.comboUntil=0
		end
		if not def.player then
			-- A partir de Quina, ataques iguais seguidos ficam mais previsíveis.
			atk.repeats = atk.lastPunch == move and atk.repeats + 1 or 0
			atk.lastPunch = move
			local bonus = math.clamp(atk.repeats-1, 0, 3) * (math.min(room.level or 4,4)-1) * 0.03
			if rng:NextNumber() < room.foe.reflex + bonus then
				def.react = math.max(time + 0.14, atk.contact - 0.23)
			end
		end
	end
	return true
end

local function cpu(room, time)
	local bot = room[2]
	if bot.player or bot.finish > time then return false end
	local foe = room.foe
	local move
	if bot.react and time >= bot.react then
		bot.react = nil
		if room[1].contact then
			move = foe.react
		end
	elseif time >= bot.nextAI then
		if (bot.pos-room[1].pos).Magnitude>R.botRange+.55 then return false end
		local roll = rng:NextNumber()
		if bot.meter>=100 and roll < foe.special+.25 then
			move = "Special"
		elseif roll < .22 then
			move = foe.guard
		elseif foe.arms and rng:NextNumber()<RULES.botSkill then
			local side=rng:NextNumber()<.5 and "Left" or "Right"
			move=C.model(bot.info.spec,side.."Arm")~="Base" and side.."Skill" or "Right"
		elseif roll < foe.heavy*.76 then
			move = "Right"
		else
			move = "Left"
		end
	end
	if not move then return false end
	if bot.energy < C.move(bot.info.spec,move).cost then move = "Left" end
	local ok = startMove(room, 2, move, time)
	local follow=move=="Left" and bot.chain<RULES.chain and rng:NextNumber()<.68
	bot.nextAI=math.max(time,bot.finish)+(follow and .015 or foe.pause*rng:NextNumber(.42,1.05))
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
			if f.dir.Magnitude>.001 or f.burst then
				local v=f.dir*Ring.speed(f.s,f.action,t<f.slowUntil and f.slow)*dt+Ring.burst(f,t,nextT)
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
		f.emote=nil
		f.action,f.start,f.finish="Block",time,f.inputUntil
		f.motion,f.burst,f.hand=nil,nil,nil
		f.energy-=MOVES.Block.cost
	end
end

local function interrupt(f,action,t,duration)
	f.emote=nil
	f.action,f.start,f.finish=action,t,t+duration
	f.aim,f.motion,f.contact,f.pending,f.burst=nil,nil,nil,nil,nil
	f.comboUntil,f.chain=0,0
end

-- O chefe tem vida comum ao servidor. Ela pode acabar por outro piloto.
local function boss(atk,lost)
	atk.dealt+=lost
	local room=atk.room
	if lost<=0 or room.mode~="Boss" or not atk.player or not api.bossHit then return end
	local left=api.bossHit(atk.player,lost)
	if left and left<=0 then Fight.endBoss(true) end
end
local function damage(atk,def,amount,t,light,ultimate)
	local lost=math.min(def.hp,math.round(amount))
	if lost>0 and not atk.scored then atk.hits+=1 atk.scored=true end
	def.emote=nil
	def.hp-=lost
	def.healAt=t+RULES.healDelay
	def.recover=light and def.recover+lost*RULES.recoverable or 0
	local fraction=lost/def.s.hp
	if not ultimate then atk.meter=math.min(100,atk.meter+fraction*RULES.chargeGiven) end
	def.meter=math.min(100,def.meter+fraction*RULES.chargeTaken)
	boss(atk,lost)
	return lost
end

local function ignite(def,fraction,t,seconds)
	-- Brasas não se somam. A mais forte substitui a que restou.
	def.burn=math.max(def.burn,def.s.hp*fraction)
	def.burnUntil,def.burnRate=t+seconds,def.burn/seconds
end
-- Uma marca por golpe, inclusive nos que têm vários pulsos.
local function mark(atk,def,t,light,e)
	local rule=atk.core
	local n=rule.grow and rule.grow*atk.extra or 0
	if atk.action=="Left" then
		if rule.drain then
			def.energy=math.max(0,def.energy-rule.drain-n)
			e.core=atk.coreId
		end
		return
	end
	if atk.marked then return end
	if rule.burn then ignite(def,rule.burn+n,t,rule.burnTime)
	elseif rule.slow then def.slow,def.slowUntil=rule.slow,t+rule.slowTime+n
	elseif rule.pull then def.energy=math.max(0,def.energy-rule.crush-n*4)
	else return end
	atk.marked=true
	e.core=atk.coreId
end
-- A queimadura nunca decide a queda: deixa ao menos um ponto de vida.
local function embers(room,i,dt,time)
	local f=room[i]
	if f.burn<=0 then return end
	local n=math.min(f.burn,f.burnRate*dt)
	f.burn-=n
	f.ember+=n
	if time>=f.burnUntil then f.burn=0 end
	local whole=math.min(math.floor(f.ember),math.ceil(f.hp)-1)
	if whole>=1 then
		f.hp-=whole
		f.ember-=whole
		f.healAt=time+RULES.healDelay
		boss(room[3-i],whole)
	end
end

local function connect(room,index,effects,trade)
	local atk,def=room[index],room[3-index]
	local t,rule,id=atk.contact,atk.rule,atk.action
	atk.pulse+=1
	local nextPulse=rule.pulses and rule.pulses[atk.pulse]
	atk.contact=nextPulse and atk.start+(atk.motion-atk.start)*nextPulse or nil
	if not atk.player and (id~="Left" or atk.nextAI>atk.finish+.1) then atk.retreatUntil=t+R.retreat end
	local light=id=="Left" or rule.pulses~=nil
	local ultimate=id=="Special"
	local e={at=t,target=3-index,hand=atk.hand,heavy=not light,damage=0,result="Miss"}
	table.insert(effects,e)
	e.weapon=C.model(atk.info.spec,atk.hand.."Arm")
	local age=t-def.start
	local dodging=def.action=="Dodge" and age>=0 and age<RULES.dodgeWindow
	local inside=Ring.inReach(atk.pos,atk.aim,def.pos,rule)
	-- Uma esquiva que saiu da linha no último instante ainda conta como defesa.
	if dodging and (inside or (def.pos-atk.pos).Magnitude<rule.reach+R.dashLength) then
		atk.active,def.active=true,true
		e.result="Dodge"
		if age<=RULES.perfect then
			e.perfect=true
			def.opening=t+RULES.opening
			def.finish=math.min(def.finish,t+.13)
			atk.finish=math.max(atk.finish,t+.45)
		end
		return 0
	end
	if not inside then
		if not atk.contact then atk.finish+=RULES.missed atk.comboUntil=0 end
		return 0
	end
	atk.active=true
	local armor=math.clamp(def.s.defense,0,70)*(1-(rule.pierce or 0))
	local amount=atk.s.damage*rule.power*(1-armor/100)
	local guard=def.action=="Block" and age>=0 and t<def.finish
	if guard then
		def.active=true
		local cost=if ultimate then RULES.guardUltimate elseif rule.pulses then RULES.guardPulse
			elseif light then RULES.guardJab else RULES.guardHeavy
		if atk.core.guard then
			cost+=atk.core.guard+atk.core.grow*atk.extra
			e.core=atk.coreId
		end
		def.guard=math.max(0,def.guard-cost)
		def.guardHealAt=t+RULES.guardDelay
		if def.guard>0 then
			e.result="Block"
			if rule.chip then e.damage=damage(atk,def,amount*rule.chip,t,true,false) end
			return .08
		end
		e.result="Break"
		interrupt(def,"Broken",t,RULES.broken)
		def.holding=false
		e.damage=damage(atk,def,amount*.5,t,false,false)
		return .38
	end
	local counter=not trade and def.contact and t<def.contact and def.pulse==1
	if counter then interrupt(def,"Stunned",t,.26) end
	e.counter=counter or atk.riposte or false
	if ultimate and not trade then
		e.result,e.core="Ultimate",atk.coreId
		room.movie=index
		return 0
	end
	e.result="Hit"
	if e.counter then amount*=RULES.counter end
	e.damage=damage(atk,def,amount,t,light,false)
	mark(atk,def,t,light,e)
	-- O último direto abre distância. Jabs não prendem o rival em atordoamento.
	if rule.pulses then return 0 end
	if light then return atk.chain>=RULES.chain and 2.05 or (e.counter and 1.05 or .57) end
	local push=rule.push or (e.counter and 3.25 or 2.45)
	if atk.core.pull then
		-- Puxa até a distância mínima, sem atravessar o rival.
		local gap=(def.pos-atk.pos).Magnitude
		push=math.max(R.separation+.05-gap,push-atk.core.pull-atk.core.grow*atk.extra)
	end
	return push
end

local function endExchange(room,t,effects)
	local a,b=room[1],room[2]
	local down=a.hp<=0 or b.hp<=0
	room.remaining=math.max(0,room.deadline-t)
	local diff=a.hp*b.s.hp-b.hp*a.s.hp
	if down then
		if b.hp<=0 then a.wins+=1 end
		if a.hp<=0 then b.wins+=1 end
	else
		room.onPoints=true
		if a.wins~=b.wins then diff=a.wins-b.wins end
	end
	local winner=diff~=0 and (diff>0 and 1 or 2) or nil
	room.final=not down or a.wins>=RULES.target or b.wins>=RULES.target
	room.phase,room.winner="End",winner
	room.riseAt=not room.final and t+RULES.fallTime or nil
	room.deadline=room.final and t+RULES.finish or room.riseAt+RULES.riseWindow
	room.decision=down and (room.final and "K.O.!" or "DOWN!") or (winner and "POR PONTOS" or "EMPATE")
	for i=1,2 do
		local f=room[i]
		if f.active then f.played+=1 end
		f.dir,f.holding=Vector3.zero,false
		interrupt(f,f.hp<=0 and "KO" or "Idle",t,RULES.fallTime)
		if f.hp<=0 and not room.final then
			local falls=room[3-i].wins
			f.required=RULES.riseFirst+(falls-1)*RULES.riseExtra
			f.taps,f.nextTap=0,room.riseAt
		end
	end
	sync(room,t,effects)
end

-- O servidor aceita uma borda de entrada por vez e calcula o resultado
-- das duas contagens em conjunto, inclusive se ambos caírem no mesmo quadro.
local function countDown(room,time)
	if time<room.riseAt then return end
	local failed,ready,changed=0,true,false
	for i=1,2 do
		local f=room[i]
		if not f.required then continue end
		if not f.player then
			local interval=room[3-i].wins==1 and 3.0 or 4.8
			local taps=math.min(f.required,math.floor(f.required*(time-room.riseAt)/interval))
			if taps~=f.taps then f.taps=taps changed=true end
		end
		if f.taps>=f.required then
			if not f.rising then f.rising=time changed=true end
			if time<f.rising+RULES.riseTime then ready=false end
		else
			ready=false
			if time>=room.deadline then failed+=i end
		end
	end
	if failed>0 then
		room.countOut,room.final=true,true
		room.winner=failed~=3 and 3-failed or nil
		room.decision=room.winner and "K.O.!" or "EMPATE"
		room.deadline=time+RULES.finish
		sync(room,time)
	elseif ready then
		resetRound(room,time)
	elseif changed then
		sync(room,time)
	end
end

local function cinematic(room,time)
	if time<room.deadline then return end
	local i=room.movie
	local atk,def=room[i],room[3-i]
	local rule=atk.core
	-- Contra o chefe, a suprema é medida por uma vida comum e não pela dele.
	local base=room.mode=="Boss" and i==1 and math.min(def.s.hp,RULES.bossUltimate) or def.s.hp
	local lost=damage(atk,def,base*rule.damage*(atk.extra>=7 and 1.04 or 1),time,false,true)
	local axis=(def.pos-atk.pos).Unit
	if rule.ultBreak or rule.ultExhaust then
		def.pos=Ring.clamp(atk.pos+axis*(R.separation+.4))
	else def.pos=Ring.clamp(def.pos+axis*5) end
	if (def.pos-atk.pos).Magnitude<R.separation then atk.pos=Ring.clamp(def.pos-axis*(R.separation+.1)) end
	local effects={{target=3-i,result="Hit",at=time,damage=lost,heavy=true,hand="Right",finale=true,core=atk.coreId}}
	room.movie=nil
	room.deadline=time+room.remaining
	if def.hp<=0 then endExchange(room,time,effects) return end
	room.phase,room.floorTime="Fight",time
	for k=1,2 do interrupt(room[k],"Idle",time,.24) end
	if rule.ultDrain then def.energy=0 end
	if rule.ultBurn then ignite(def,rule.ultBurn,time,rule.burnTime*1.5) end
	if rule.ultStun then interrupt(def,"Stunned",time,rule.ultStun) end
	if rule.ultBreak then def.guard=0 interrupt(def,"Broken",time,RULES.broken) end
	if rule.ultExhaust then def.energy=math.min(def.energy,10) interrupt(def,"Exhausted",time,RULES.exhausted*1.6) end
	if rule.ultRefund then atk.meter=math.min(100,atk.meter+rule.ultRefund) end
	sync(room,time,effects)
end

local function step(room, time)
	local dt = math.clamp(time - room.tick, 0, 0.25)
	room.tick = time
	if room.slain~=nil and not room.final then
		room.final,room.phase,room.movie=true,"End",nil
		room.winner=room.slain and 1 or nil
		room.decision=room.slain and "CHEFE DERROTADO!" or "O CHEFE FUGIU"
		room.riseAt,room.deadline=nil,time+RULES.finish
		for i=1,2 do
			local f=room[i]
			f.dir,f.holding=Vector3.zero,false
			f.required,f.taps,f.rising=nil,nil,nil
			if i==2 and room.slain then f.hp=0 end
			interrupt(f,f.hp<=0 and "KO" or "Idle",time,RULES.fallTime)
			if f.active then f.played+=1 end
		end
		sync(room,time)
		return
	end
	if room.phase == "Intro" then
		if time >= room.deadline then
			room.phase, room.deadline = "Count", time + C.Entrance.countdown
			room[2].nextAI = room.deadline + .65
			sync(room, time)
		end
		return
	elseif room.phase == "Count" then
		if time >= room.deadline then
			room.phase, room.deadline = "Fight", time + RULES.limit
			room.bell,room.floorTime=time,time
			sync(room, time)
		end
		return
	elseif room.phase=="Ultimate" then
		cinematic(room,time)
		return
	elseif room.phase=="End" then
		if not room.final then countDown(room,time)
		elseif time>=room.deadline then finish(room,finalWinner(room)) end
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
		local trade=math.abs(ta-tb)<.001 and math.max(ta,tb)<=cutoff
		local push=connect(room,first,effects,trade)
		local back=trade and connect(room,3-first,effects,true) or 0
		local atk,def=room[first],room[3-first]
		local axis=(def.pos-atk.pos).Unit
		atk.pos,def.pos=Ring.clamp(atk.pos-axis*back),Ring.clamp(def.pos+axis*push)
		if room.movie then
			room.remaining=math.max(0,room.deadline-at)
			room.phase,room.deadline="Ultimate",time+RULES.movie
			for i=1,2 do
				local f=room[i]
				f.dir,f.holding=Vector3.zero,false
				interrupt(f,"Idle",time,RULES.movie)
			end
			sync(room,time,effects)
			return
		end
	end
	advanceFloor(room,cutoff)
	for i = 1, 2 do
		local f = room[i]
		if a.hp>0 and b.hp>0 then embers(room,i,dt,time) end
		if f.holding and time>=f.guardUntil then dropGuard(f,time) end
		if time>=f.finish and f.action~="Idle" then
			if f.action=="Broken" then f.guard=RULES.guardLife*.5 end
			if f.energy<MOVES.Left.cost and f.action~="Exhausted" then
				interrupt(f,"Exhausted",time,RULES.exhausted)
			else
				f.action,f.aim,f.motion,f.burst,f.hand="Idle",nil,nil,nil,nil
			end
			changed=true
		end
		if f.holding and not (f.pending and f.pending.id=="Dodge" and f.pending.ready<=time) then guard(f,time) end
		local resting=f.action=="Idle" or f.action=="Exhausted"
		local rate=resting and RULES.regenIdle or (f.action=="Block" and RULES.regenGuard or RULES.regenBusy)
		f.energy=math.min(f.s.energy,f.energy+dt*rate)
		if time>=f.guardHealAt and f.action~="Block" and f.action~="Broken" then
			f.guard=math.min(RULES.guardLife,f.guard+dt*RULES.guardHeal)
		end
		if f.hp>0 and time>=f.healAt and f.recover>0 then
			local heal=math.min(f.recover,f.s.hp*RULES.healRate*dt)
			f.recover-=heal
			f.hp=math.min(f.s.hp,f.hp+heal)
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
	if a.hp<=0 or b.hp<=0 or time>=room.deadline then
		endExchange(room,time,effects)
		return
	end
	if cpu(room, time) or changed or #effects > 0 or time - room.lastSync >= R.sync then
		sync(room, time, effects)
	end
end

function Fight.busy(player)
	return waiting[player] ~= nil or playing[player] ~= nil or watching[player] ~= nil or api.locked(player)
end

-- Encerra todas as salas do chefe. won=false quando o tempo dele acaba.
function Fight.endBoss(won)
	for room in pairs(rooms) do
		if room.mode=="Boss" and room.slain==nil then room.slain=won==true end
	end
end

local function dropInvites(player)
	invites[player]=nil
	for _,list in invites do list[player]=nil end
end

function Fight.remove(player)
	lastInput[player] = nil
	dropInvites(player)
	if player.Parent~=Players then inviteAt[player]=nil end
	if watching[player] then
		watching[player].viewers[player]=nil
		watching[player]=nil
		send(player,{kind="Exit"})
		return
	end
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
		if decided(room) then winner = finalWinner(room) end
		finish(room, winner, player)
	end
end

-- Apenas o pareador do servidor consegue iniciar um PvP.
function Fight.pair(a,b,ta,tb)
	if a==b or not ta or not tb or waiting[a]~=ta or waiting[b]~=tb then return false end
	if not api.available(a) or not api.available(b) then return false end
	local mode=ta.mode or "Ranked"
	if mode~=(tb.mode or "Ranked") then return false end
	waiting[a],waiting[b]=nil,nil
	begin(a,b,nil,nil,mode)
	return true
end
function Fight.await(p,t)
	if playing[p] or watching[p] or waiting[p] then return false end
	waiting[p]=t
	send(p,{kind="Queue",transfer=true,mode=t.mode})
	return true
end
function Fight.fail(p,t,reason)
	if waiting[p]~=t then return end
	Fight.remove(p)
	api.notice(p,reason)
end

function Fight.handle(player, action, param)
	-- Um cancelamento atrasado da busca nunca abandona uma luta já iniciada.
	if action == "CancelSearch" then
		if waiting[player] and not waiting[player].moving then
			Fight.remove(player)
			if param=="Campaign" then send(player,{kind="Campaign"}) end
		end
		return
	end
	if action=="Watch" then
		if Fight.busy(player) or not api.available(player) then return end
		local selected
		for room in rooms do
			if decided(room) then continue end
			if not selected or (room[2].player and not selected[2].player)
				or ((not room[2].player)==(not selected[2].player) and room.id<selected.id) then
				selected=room
			end
		end
		if not selected then
			api.notice(player,"Nenhuma luta em andamento neste servidor.")
			return
		end
		selected.viewers[player],watching[player]=true,selected
		send(player,{kind="Start",match=selected.id,side=1,watching=true,
			a=selected[1].info,b=selected[2].info,pvp=selected[2].player~=nil,
			mode=selected.mode,theme=selected.theme,level=selected.level})
		sync(selected,now())
		return
	end
	if action == "Cancel" and (playing[player] or watching[player]) then
		Fight.remove(player)
		return
	end
	local time = now()
	local room=playing[player]
	if room and action=="Emote" then
		if room.phase~="Fight" or time>=room.deadline or type(param)~="table" or param.match~=room.id
			or param.round~=room.round or type(param.id)~="number" or not C.Emotes[param.id] then return end
		local f=room[room[1].player==player and 1 or 2]
		if f.action~="Idle" or f.holding or (f.emoteAt and time-f.emoteAt<C.EmoteDuration) then return end
		f.emote,f.emoteAt=param.id,time
		sync(room,time)
		return
	end
	if room and action=="Rise" then
		if room.phase~="End" or room.final or time>=room.deadline or type(param)~="table"
			or param.match~=room.id or param.round~=room.round then return end
		local f=room[room[1].player==player and 1 or 2]
		if not f.required or time<f.nextTap or f.rising then return end
		f.nextTap=time+RULES.tapInterval
		f.taps+=1
		if f.taps==f.required then f.rising=time end
		sync(room,time)
		return
	end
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
		if hand then f.wind[hand]=nil end
		if hand and (not since or time-since<R.hold-.10 or time-since>2) then return end
		if lastInput[player] and time-lastInput[player]<.065 then return end
		lastInput[player]=time
		if time>=(room[1].contact or math.huge) or time>=(room[2].contact or math.huge) then step(room,time) end
		if room.phase~="Fight" then return end
		if f.action=="Block" and param=="Dodge" and time>=f.dashAt and f.energy>=MOVES.Dodge.cost then
			f.action,f.finish="Idle",time
		end
		local ready=math.max(f.finish,hand and since+R.hold or time)
		if ready>time and ready-time<=RULES.buffer and f.action~="Block" then
			-- Um jab automático não substitui uma esquiva ou um cruzado já preparado.
			if not f.pending or param~="Left" then f.pending={id=param,ready=ready} end
			return
		end
		if startMove(room,index,param,time) then sync(room,time) end
		return
	end
	if action=="Decline" then
		local other=type(param)=="number" and Players:GetPlayerByUserId(param)
		local list=invites[player]
		if other and list and list[other] then
			list[other]=nil
			api.notice(other,player.DisplayName.." recusou o desafio.")
		end
		return
	end
	if action~="Campaign" and action~="PvP" and action~="Boss" and action~="Invite" and action~="Accept" then return end
	if Fight.busy(player) or not api.available(player) then
		api.notice(player,"Termine a ação atual para buscar um duelo.")
		return
	end
	if action=="Campaign" then
		local ok,reason=api.unlocked(player,param)
		if not ok then
			api.notice(player,reason or "Vença o capítulo anterior para liberar este rival.")
			return
		end
		if not FOES[param] then return end
		begin(player,nil,param,FOES[param],"Campaign")
	elseif action=="Boss" then
		local foe,reason
		if api.bossOpen then foe,reason=api.bossOpen(player) end
		if not foe then api.notice(player,reason or "O chefe não está no ferro-velho agora.") return end
		begin(player,nil,nil,foe,"Boss")
	elseif action=="Invite" or action=="Accept" then
		local other=type(param)=="number" and Players:GetPlayerByUserId(param)
		if not other or other==player then api.notice(player,"Esse jogador saiu do servidor.") return end
		local received=invites[player] and invites[player][other]
		if received and time<received then
			-- Convites cruzados valem como aceite dos dois lados.
			if Fight.busy(other) or not api.available(other) or (api.compatible and not api.compatible(player,other)) then
				api.notice(player,other.DisplayName.." está em outra atividade.")
				return
			end
			dropInvites(player) dropInvites(other)
			begin(other,player,nil,nil,"Invite")
			return
		end
		local fits,why=true,nil
		if api.compatible then fits,why=api.compatible(player,other) end
		if not fits then api.notice(player,why or "Este duelo não está disponível.") return end
		if action=="Accept" then api.notice(player,"Este convite já expirou.") return end
		if time<(inviteAt[player] or 0) then api.notice(player,"Aguarde um instante para desafiar de novo.") return end
		if Fight.busy(other) or not api.available(other) then
			api.notice(player,other.DisplayName.." está em outra atividade.")
			return
		end
		local list=invites[other] or {}
		if list[player] and time<list[player] then api.notice(player,"Convite já enviado. Aguarde a resposta.") return end
		invites[other],inviteAt[player]=list,time+3
		list[player]=time+C.PvP.invite
		send(other,{kind="Invite",from=player.UserId,name=player.DisplayName,untilAt=list[player]})
		api.notice(player,"Desafio enviado para "..other.DisplayName..".")
	else
		local t={mode=param=="Casual" and "Casual" or "Ranked"}
		waiting[player]=t
		send(player,{kind="Queue",mode=t.mode})
		api.enqueue(player,t,t.mode)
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
