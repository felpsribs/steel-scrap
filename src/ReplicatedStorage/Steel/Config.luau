-- Steel Scrap | Catálogo compartilhado. Valores de economia e atributos são calculados novamente no servidor.
local C = {}
local rgb = Color3.fromRGB

-- Com zero, a interface carrega os 18 ícones embutidos em Widgets.Arena.
C.ArenaAtlas = 0 -- ID opcional de Arte/Arena.png (6 × 3)
C.ForjaAtlas = 0 -- Arte/Forja.png (3 × 3)
C.Casco = 0 -- Arte/Casco.png (chapa em nove fatias)
C.Atlas = 0 -- ID legado para peças e ferramentas (4 × 4)
C.Destinations = {Shop=0, Yard=0}
-- Valores provisórios em segundos. A reserva cobre o ciclo normal e as novas tentativas.
C.Saving = {interval=65, lease=330, retryWindow=180, retryInterval=15, safety=30}
C.RenameProduct = 0 -- ID do Developer Product de uma troca de nome. Zero desativa novas compras.
C.Pass = 0 -- Game Pass opcional. Garante no mínimo a pá de aço, também obtida com créditos.
C.StudioSave = false -- Ative somente em uma experiência de teste publicada. Usa um banco separado.
C.Rarities = {
	{name="Comum",     item="Chapa oxidada",    color=rgb(210,161,128), value=3},
	{name="Incomum",   item="Engrenagem",       color=rgb(129,231,141), value=6},
	{name="Raro",      item="Liga de cobalto",  color=rgb(79,197,255),  value=14},
	{name="Épico",     item="Fibra de ítrio",   color=rgb(203,133,255), value=30},
	{name="Lendário",  item="Cristal solar",    color=rgb(255,196,54),  value=70},
}
-- Mineração: pesos por 10.000 acertos em depósito normal. Aço não vende sorte.
-- Um veio faz duas tiragens e conserva a melhor. A refinaria continua por mil.
C.Mining = {
	weights=10000, hitBonus=1, missAmount=1, missDelay=.65, veinRolls=2,
	digReach=9, publicTier=3, unlock=3, lifetime=32, reach=7,
	-- Mesmo ritmo para todas as pás. O arco visível corresponde a window / time.
	lead=.30, settle=.18,
	-- Provisório: desloca a janela inteira pela ida estimada, sem alargá-la.
	maxCompensation=.150,
}
local baseOdds = {8070,1850,70,9,1}
C.Tools = {
	{name="Pá Enferrujada", time=1.42, rounds=3, window=.22, cap=32,  price=0,    odds=baseOdds,            color=rgb(175,92,55)},
	{name="Pá de Aço",      time=1.42, rounds=3, window=.28, cap=48,  price=95,   odds=baseOdds,            color=rgb(158,187,205)},
	{name="Pá Reforçada",   time=1.42, rounds=3, window=.34, cap=72,  price=380,  odds={7740,2150,95,13,2}, color=rgb(247,117,42)},
	{name="Pá Hidráulica",  time=1.42, rounds=2, window=.34, cap=105, price=980,  odds={7450,2410,120,17,3},color=rgb(252,184,58)},
	{name="Pá Plasma",      time=1.42, rounds=1, window=.34, cap=160, price=2350, odds={7180,2650,145,21,4},color=rgb(58,235,255)},
}
C.Slots = {
	{key="Head",name="Cabeça",model="Mira",bonus="+6 vida  /  +1 defesa"},
	{key="Torso",name="Peitoral",model="Couraça",bonus="+16 vida  /  +3 defesa"},
	{key="LeftArm",name="Braço esquerdo",model="Gancho",bonus="+1,5 dano"},
	{key="RightArm",name="Braço direito",model="Martelo",bonus="+1,5 dano"},
	{key="LeftLeg",name="Perna esquerda",model="Impulso",bonus="+1 velocidade  /  +1 defesa"},
	{key="RightLeg",name="Perna direita",model="Arranque",bonus="+1 velocidade  /  +1 defesa"},
	{key="Core",name="Núcleo",model="Dínamo",bonus="+16 energia"},
}
-- O telão e a câmera usam o mesmo instante de queda, inclusive para quem entra depois.
function C.knockdownCount(state,side,watching,now)
	if state.final or not state.riseAt or now<state.riseAt then return state.decision,0 end
	local mine=side==1 and state.a or state.b
	if not watching and mine.recovery~=nil then return "",0 end
	if (state.a.recovery==nil or state.a.rising) and (state.b.recovery==nil or state.b.rising) then return "",0 end
	local elapsed=now-state.riseAt
	return tostring(math.min(10,1+math.floor(elapsed))),elapsed%1
end

-- A ordem dos IDs é persistente. Novas poses entram no fim.
C.Poses = {
	{name="Guarda de aço", action="SteelGuard"},
	{name="Punho ao alto", action="Salute"},
	{name="Sobrecarga", action="Overdrive"},
}
-- Quatro setores no sentido horário. A provocação é exclusiva da luta.
C.Emotes = {C.Poses[1],C.Poses[2],C.Poses[3],{name="Pode vir",action="Beckon"}}
C.EmoteDuration = 1.8
C.Entrance = {walk=2.4, pose=1.65, lead=.45, countdown=2.3}
function C.poseId(value)
	return type(value)=="number" and C.Poses[value] and value or 1
end
C.Names = {"Rebite","Estopim","Trovão","Centelha","Grampo","Pavio","Forja","Catraca","Marreta","Curto","Dínamo","Ruptura"}
-- Identificadores estáveis no perfil. A ordem da vitrine não altera a posse.
C.RobotOrder={"Rebite","Ressaca","Onix","Centuriao","Shogun","Fornalha","Bastiao"}
C.Robots={
	Rebite={name="Rebite",rig=1,paint=rgb(179,188,194),price=0},
	Ressaca={name="Ressaca",rig=4,paint=rgb(86,159,174),price=250},
	Onix={name="Ônix",rig=1,paint=rgb(40,39,54),price=350},
	Centuriao={name="Centurião",rig=2,paint=rgb(237,171,34),price=450},
	Shogun={name="Shogun",rig=4,paint=rgb(73,66,162),price=550},
	Fornalha={name="Fornalha",rig=4,paint=rgb(183,45,57),price=650},
	Bastiao={name="Bastião",rig=3,paint=rgb(38,98,161),price=750},
}
C.Decals = {"Faixas","Cruz","Losango"}
C.Paints = {rgb(236,95,32),rgb(21,179,189),rgb(248,189,43),rgb(205,48,55),rgb(135,93,216),rgb(215,225,221),rgb(55,153,85),rgb(48,61,79)}
function C.paintColor(robot,paint)
	return if paint==1 then (C.Robots[robot] or C.Robots.Rebite).paint else C.Paints[paint]
end
-- O servidor e a prévia da oficina começam com o mesmo kit.
function C.starter(id)
	local d={robot=id,paint=1,number=7,pose=1,decal=1,parts={},models={},bag={},forged={}}
	for _,slot in C.Slots do
		local key=slot.key
		d.parts[key]=1
		d.bag[key]={1,0,0,0,0}
		if C.kind(key) then
			d.forged[key]={}
			d.models[key]="Base"
		end
	end
	return d
end
-- O jogador já recebe todas as peças comuns. A refinaria sempre gera ao menos uma incomum.
C.Recipe = {cost=5,price=12, odds={0,490,360,125,25}}
C.Plans = {{cost=2,price=4},{cost=7,price=20},{cost=14,price=53},{cost=23,price=105},{cost=32,price=240}}
C.Leagues = {{0,"Bronze"},{75,"Prata"},{210,"Ouro"},{475,"Campeão"}}
C.Respawn = 11
C.VeinChance = .065
-- Antiteleporte da escavação: entre duas coletas o personagem só pode ter andado
-- (velocidade de caminhada × speed) por segundo, mais uma folga fixa em studs.
C.DigTravel = {speed=1.25, slack=10, sample=.25} -- provisório
C.Rewards = {
	-- Créditos, troféus e sucata rara. A derrota exige participação ativa na luta.
	-- Uma luta vencida vale bem mais que uma coleta da pá correspondente (ver Progresso).
	npc={{60,7,2},{95,10,3},{140,13,4},{200,16,5}},
	pvp={150,20,4}, participation=10,
	-- Bônus único na primeira vitória contra cada rival: créditos e sucata épica.
	first={{120,1},{200,2},{320,3},{500,4}},
}
-- Rivais da arena. style 1..4 e tier (nível das peças) definem o visual do robô.
-- pause = pausa média entre decisões (s). reflex = chance base de reagir ao golpe.
-- react = defesa usada ao reagir, guard = defesa espontânea, heavy = limite do sorteio
-- para o direto, special = chance de suprema por decisão com carga completa.
C.Foes = {
	{name="Caldeira", color="F57B33", hp=102, damage=10, defense=4,  speed=9,  energy=95,
		pause=1.05, reflex=0.07, style=1, tier=1, react="Block", guard="Block", heavy=0.64, special=0.07},
	{name="Quina",    color="26E7DB", hp=136, damage=16, defense=12, speed=15, energy=112,
		pause=0.33, reflex=0.28, style=2, tier=2, react="Dodge", guard="Dodge", heavy=0.64, special=0.14},
	{name="Lastro",   color="F2BE37", hp=178, damage=19, defense=22, speed=10, energy=130,
		pause=0.31, reflex=0.34, style=3, tier=3, react="Block", guard="Block", heavy=0.84, special=0.21},
	-- v4: Eclipse ficou mais frágil (vida 202→186, defesa 27→25, reflexo 0,48→0,40)
	-- e bate um pouco mais forte (22→23). Peças épicas vencem ~metade das vezes.
	{name="Eclipse",  color="E03950", hp=186, damage=23, defense=25, speed=16, energy=150,
		pause=0.23, reflex=0.40, style=4, tier=5, react="Dodge", guard="Block", heavy=0.64, special=0.28},
}
-- Golpes: duração base (s), custo de energia, instante do contato (fração) e dano relativo.
-- Esquerda e direita são os comandos de golpe leve e pesado.
C.Moves = {
	Left    = {reach=7.1, cone=40, time=.355, cost=8, contact=.50, power=.47},
	Right   = {reach=7.5, cone=36, time=.78, cost=18, contact=.50, power=1.18},
	Dodge   = {time=.44, cost=19},
	Block   = {time=1.08, cost=0},
	LeftSkill  = {name="Gancho", reach=7.1, cone=53, time=.86, cost=26, contact=.50, power=1.55},
	RightSkill = {name="Martelo", reach=7.6, cone=35, time=1.08, cost=32, contact=.50, power=1.85, push=2.7},
	Special = {reach=7.7, cone=39, time=1.10, cost=0, contact=.60, power=1},
}
-- Tempos em segundos e distâncias em studs. A luta conserva o placar,
-- a carga dos dois e a vida de quem ficou em pé entre as quedas.
C.Ring = {
	scale=1.4, limit=14.2, separation=5.55, spawn=9.5, speed=.84, guardSpeed=.44, punchSpeed=.23,
	hold=.45, inputPeriod=.08, stale=.38, sync=.055,
	guardRecovery=.045, botRange=6.20, retreat=.29, circle=.44,
	dashTime=.275, dashLength=4.15, dashCooldown=.51,
}
C.Combat = {
	target=3, limit=210, finish=3.6,
	fallTime=1.12, riseWindow=10, riseTime=1.08, riseFirst=12, riseExtra=8, tapInterval=.07,
	regenIdle=32, regenBusy=0, regenGuard=9, exhausted=.74,
	guardLife=100, guardJab=14, guardHeavy=37, guardUltimate=58, guardPulse=8,
	guardHeal=24, guardDelay=1.1, broken=.97,
	dodgeWindow=.235, perfect=.115, opening=.54, counter=1.22,
	comboGap=.32, chain=5, endLag=.24, missed=.125, buffer=.175,
	recoverable=.44, healDelay=2.3, healRate=.035,
	chargeGiven=43, chargeTaken=34, ultimateDamage=.46, movie=10.2,
}
-- Um jab alterna as mãos. A ferramenta muda o ritmo sem transformar
-- dois cliques leves em dois ataques pesados. As habilidades usam a peça inteira.
function C.punch(spec,move,hand)
	if move~="Left" and move~="Right" then return C.move(spec,move) end
	local tool=C.Models[C.model(spec,hand.."Arm")]
	if not tool then return C.Moves[move] end
	local rule=table.clone(C.Moves[move])
	local weight=tool.hit.weight
	rule.reach=tool.hit.reach
	rule.time*=1+.078*weight
	rule.power*=1+.285*weight
	rule.cost+=math.round(weight)
	return rule
end
function C.league(t)
	for i=#C.Leagues,1,-1 do
		if t>=C.Leagues[i][1] then return C.Leagues[i][2] end
	end
end
function C.count(d)
	local n=0
	for _,v in ipairs(d.scrap) do n+=v end
	return n
end
function C.tier(d)
	return math.max(d.shovel, d.pass and 2 or 1)
end
-- Etapa 4 | Modelos e preços provisórios. A qualidade continua por encaixe.
-- O conjunto original corresponde a "Base" e conserva as regras anteriores.
C.Models={
 Marreta={name="Marreta",kind="Arm",price=150,materials={14,4,2},
  hit={reach=7.5,weight=1},
  skill={name="Impacto sísmico",reach=8.2,cone=46,time=1.38,cost=36,contact=.50,power=34/12,push=3.6,heavy=true},
  effect="Empurra o adversário em um acerto direto."},
 Broca={name="Broca",kind="Arm",price=110,materials={10,4,1},
  hit={reach=6.9,weight=.15},
  skill={name="Perfuração",reach=6.8,cone=42,time=1.22,cost=30,contact=.32,pulses={.32,.46,.60,.74},power=6/12,pierce=.55,chip=.2},
  effect="Quatro impactos ignoram 55% da defesa e atravessam parte da guarda."},
 Pistao={name="Punho de pistão",kind="Arm",price=80,materials={9,3,0},
  hit={reach=7,weight=0},
  skill={name="Sobrecarga",reach=7.1,cone=39,time=1.16,cost=31,contact=.27,pulses={.27,.50,.73},power=7/12},
  effect="Três socos em sequência. O rival pode esquivar entre os golpes."},
 Leve={name="Leve",kind="Leg",price=70,materials={8,2,0},armor=-2,speed=2},
 Industrial={name="Industrial",kind="Leg",price=100,materials={10,4,0},armor=2,speed=1},
 Blindada={name="Blindada",kind="Leg",price=150,materials={14,4,2},armor=6,speed=-1},
}
C.Catalog={Arm={"Base","Marreta","Broca","Pistao"},Leg={"Base","Leve","Industrial","Blindada"}}
C.BenchRange=13
function C.kind(key)
 if key=="LeftArm" or key=="RightArm" then return "Arm" end
 if key=="LeftLeg" or key=="RightLeg" then return "Leg" end
end
function C.model(d,key)
 return d.models and d.models[key] or "Base"
end
function C.owns(d,key,id)
 return id=="Base" or (d.forged and d.forged[key] and d.forged[key][id]==true) or false
end
function C.move(spec,id)
 local hand=id:match("^(Left)") or id:match("^(Right)")
 if hand then
  local part=C.Models[C.model(spec,hand.."Arm")]
  if part then return id==hand and C.punch(spec,id,hand) or part.skill end
 end
 return C.Moves[id]
end
function C.damage(d,hand)
 return math.round(C.stats(d).damage*C.move(d,hand).power)
end
function C.duration(stats,rule)
 return rule.time/math.clamp(1+(stats.speed-10)*.035,.80,1.35)
end
function C.missing(d,recipe)
 local missing={}
 if recipe.price>d.credits then table.insert(missing,(recipe.price-d.credits).." CR") end
 for t,n in ipairs(recipe.materials) do
  if d.scrap[t]<n then table.insert(missing,(n-d.scrap[t]).." × "..C.Rarities[t].item) end
 end
 return table.concat(missing,"  •  ")
end
-- Refinaria antiga. As chances são calculadas apenas para qualidades inéditas.
-- Mesma ordem na prévia da receita e no débito efetivo do servidor.
function C.scrapUse(d,amount,preferred)
 local remain,quality=amount,0
 local use={0,0,0,0,0}
 local order={1,2,3,4,5}
 if preferred then table.remove(order,preferred) table.insert(order,1,preferred) end
 for _,i in ipairs(order) do
  use[i]=math.min(d.scrap[i],remain)
  remain-=use[i]
  quality+=(i-1)*use[i]
 end
 return use,quality
end
function C.refine(d,key,preferred)
 local use,quality=C.scrapUse(d,C.Recipe.cost,preferred)
 local weights,total={0,0,0,0,0},0
 local minimum=1+math.floor(quality/C.Recipe.cost)
 for tier,w in ipairs(C.Recipe.odds) do
  local t=math.max(minimum,tier)
  if d.bag[key][t]==0 then weights[t]+=w total+=w end
 end
 return use,weights,total
end
function C.stats(d)
	local p=d.parts
	local armor,speed=0,0
	for _,key in ipairs({"LeftLeg","RightLeg"}) do
		local leg=C.Models[C.model(d,key)]
		if leg then armor+=leg.armor speed+=leg.speed end
	end
	return {
		hp=120+(p.Head-1)*6+(p.Torso-1)*16,
		damage=12+(p.LeftArm+p.RightArm-2)*1.5,
		defense=5+(p.Torso-1)*3+(p.Head-1)+(p.LeftLeg+p.RightLeg-2)+armor,
		speed=10+p.LeftLeg+p.RightLeg-2+speed,
		energy=100+(p.Core-1)*16,
	}
end
function C.fighter(d)
	local robot=C.Robots[d.robot] and d.robot or "Rebite"
	local description=C.Robots[robot]
	local name=d.robotName or (robot=="Rebite" and C.Names[d.name]) or description.name
	return {pose=C.poseId(d.pose),name=name.." #"..string.format("%02d",d.number),
		spec={style=description.rig,robot=robot,color=C.paintColor(robot,d.paint),number=d.number,decal=d.decal,parts=table.clone(d.parts),models=table.clone(d.models or {})},
		stats=C.stats(d)}
end
-- Etapa 3. Parâmetros provisórios de classificação e busca, independentes dos troféus.
C.PvP={
 initial=1000, k=32, divisor=400, floor=0, ceiling=9999,
 ranks={{0,"Bronze"},{1100,"Prata"},{1300,"Ouro"},{1550,"Campeão"}},
 modelWeight=.5, gap=100, maxGap=300, widen=5, gearGap=1, offer=45,
 rematch=900, minHits=2, poll=5, ticketLife=28, transfer=85, arrival=50,
 top=10, cache=45,
}
C.Story={
 {title="Primeira Faísca",style="Guarda pesada",
  text="Você montou seu robô com o que sobrou do Ferro Velho. Caldeira guarda a última vaga no torneio. Espere a guarda baixar.",
  after="Caldeira entrega a ficha de inscrição. No verso, um aviso de Quina. «Tente me alcançar.»"},
 {title="Alta Voltagem",style="Contra-ataque",
  text="Quina já derrubou três estreantes nesta noite. Ela esquiva e volta batendo. Finja a aproximação e guarde energia para o contra-ataque.",
  after="Quina aponta para a porta de aço. Do outro lado, Lastro treina contra um bloco de motor."},
 {title="Muralha de Aço",style="Blindagem reforçada",
  text="A cada golpe de Lastro, as chapas da arquibancada tremem. Saia do alcance do direto e ataque enquanto ele recupera o equilíbrio.",
  after="Lastro abre a porta da Cúpula. As luzes se apagam. No centro da lona, dois olhos vermelhos se acendem."},
 {title="Cúpula da Forja",style="Chefe final",
  text="Eclipse nunca perdeu o cinturão. Ele reconhece os golpes repetidos. Alterne os braços e reserve a esquiva para o especial.",
  after="O cinturão volta ao Ferro Velho. Na manhã seguinte, há uma fila de aprendizes na sua oficina, cada um com uma peça na mão."},
}
function C.unlocked(d)
 for i=#C.Foes,1,-1 do if d.firsts[i] then return math.min(#C.Foes,i+1) end end
 return 1
end
function C.rank(points)
 for i=#C.PvP.ranks,1,-1 do
  if points>=C.PvP.ranks[i][1] then return C.PvP.ranks[i][2],C.PvP.ranks[i+1] end
 end
 return "Bronze"
end
function C.foe(i)
 local f=C.Foes[i]
 local robot=({"Fornalha","Centuriao","Bastiao","Onix"})[i]
 local parts={}
 for _,slot in ipairs(C.Slots) do parts[slot.key]=f.tier end
 return {name=f.name,pose=C.poseId(1+i%#C.Poses),
  stats={hp=f.hp,damage=f.damage,defense=f.defense,speed=f.speed,energy=f.energy},
  spec={robot=robot,style=C.Robots[robot].rig,color=Color3.fromHex(f.color),number=i*11,decal=1+i%3,parts=parts}}
end
return C
