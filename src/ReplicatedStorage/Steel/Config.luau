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
	first=5, digReach=9, publicTier=3, unlock=3, lifetime=32, reach=7,
	-- Mesmo ritmo para todas as pás. O arco visível corresponde a window / time.
	lead=.30, settle=.18,
	-- Provisório: desloca a janela inteira pela ida estimada, sem alargá-la.
	maxCompensation=.150,
}
local baseOdds = {8070,1850,70,9,1}
C.Tools = {
	{name="Pá Enferrujada", time=1.42, rounds=3, window=.22, price=0,    odds=baseOdds,            color=rgb(175,92,55)},
	{name="Pá de Aço",      time=1.42, rounds=3, window=.28, price=95,   odds=baseOdds,            color=rgb(158,187,205)},
	{name="Pá Reforçada",   time=1.42, rounds=3, window=.34, price=380,  odds={7740,2150,95,13,2}, color=rgb(247,117,42)},
	{name="Pá Hidráulica",  time=1.42, rounds=2, window=.34, price=980,  odds={7450,2410,120,17,3},color=rgb(252,184,58)},
	{name="Pá Plasma",      time=1.42, rounds=1, window=.34, price=2350, odds={7180,2650,145,21,4},color=rgb(58,235,255)},
	-- Expansão. qty soma unidades por acerto; level e materials são exigidos na compra (ver Expansao.Materials).
	{name="Pá Elétrica",            time=1.42, rounds=1, window=.35, price=3600,  odds={6900,2850,210,33,7},   color=rgb(255,226,64),  qty=1, level=20, materials={6,0,0,0}},
	{name="Extrator Hidráulico",    time=1.42, rounds=1, window=.36, price=5600,  odds={6500,3100,330,58,12},  color=rgb(255,142,60),  qty=2, level=30, materials={14,0,0,0}},
	{name="Escavadeira Magnética",  time=1.42, rounds=1, window=.37, price=8800,  odds={6000,3360,520,100,20}, color=rgb(190,120,255), qty=3, level=55, materials={0,16,0,0}},
	{name="Lâmina Iônica",          time=1.42, rounds=1, window=.38, price=13500, odds={5400,3600,810,155,35}, color=rgb(108,255,190), qty=4, level=105,materials={0,0,18,0}},
	{name="Extrator Gravitacional", time=1.42, rounds=1, window=.40, price=21000, odds={4700,3800,1200,240,60},color=rgb(255,110,214), qty=6, level=155,materials={0,0,0,20}},
}
-- A capacidade é independente da ferramenta. A ordem dos cinco primeiros repete a
-- capacidade que cada pá dava antes, para a migração não reduzir ninguém.
C.Storages = {
	{name="Mochila Improvisada", cap=32,  price=0},
	{name="Mochila Reforçada",   cap=48,  price=70},
	{name="Carrinho de Sucata",  cap=72,  price=260},
	{name="Carrinho Motorizado", cap=105, price=720},
	{name="Contêiner Magnético", cap=160, price=1700},
	{name="Reboque Blindado",    cap=230, price=3600, level=30, materials={10,0,0,0}},
	{name="Drone Cargueiro",     cap=320, price=7200, level=60, materials={0,12,0,0}},
	{name="Cápsula Quântica",    cap=450, price=14000,level=120,materials={0,0,12,6}},
}
C.MaxRobots = 5 -- limite para comprar. Perfis que já tinham mais robôs conservam todos.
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
-- Provisório: eram 5 sucatas e 12 CR, o que tornava os projetos diretos inúteis.
C.Recipe = {cost=11,price=65, odds={0,560,320,100,20}}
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
	-- As tabelas npc e first são preenchidas junto com C.Foes.
	npc={}, first={},
	pvp={150,20,4}, casual={60,0,1}, participation=10,
}
-- Circuito de cinco ligas. first/last são índices de C.Foes, que são persistentes em firsts.
C.Circuit = {
	{name="Liga de Sucata",     region="Yard",      first=1,  last=5,  belt="Cinturão de Ferrugem",  color="F2A23B"},
	{name="Liga Industrial",    region="Fabrica",   first=6,  last=10, belt="Cinturão Industrial",   color="FF7A3D"},
	{name="Liga Clandestina",   region="Mercado",   first=11, last=16, belt="Cinturão das Sombras",  color="B06CFF"},
	{name="Liga de Elite",      region="Militar",   first=17, last=23, belt="Cinturão de Titânio",   color="7FC36B"},
	{name="Campeonato Mundial", region="Metropole", first=24, last=31, belt="Cinturão Mundial",      color="4FD8FF"},
}
function C.circuit(i)
	for n,l in C.Circuit do if i>=l.first and i<=l.last then return n,l end end
end
function C.champion(d,league)
	local l=C.Circuit[league]
	return l~=nil and d.firsts[l.last]==true
end
-- Rivais da arena. style 1..4 e tier (nível das peças) definem o visual do robô.
-- pause = pausa média entre decisões (s). reflex = chance base de reagir ao golpe.
-- react = defesa usada ao reagir, guard = defesa espontânea, heavy = limite do sorteio
-- para o direto, special = chance de suprema por decisão com carga completa.
-- Os índices 1 a 4 são anteriores à expansão e não podem mudar de lugar.
C.Foes = {
	{name="Caldeira", color="F57B33", hp=102, damage=10, defense=4,  speed=9,  energy=95,
		pause=1.05, reflex=0.07, style=1, tier=1, react="Block", guard="Block", heavy=0.64, special=0.07},
	-- Provisório: Quina era um salto (136/16/12/15, pausa .33, reflexo .28).
	{name="Quina",    color="26E7DB", hp=118, damage=12, defense=8, speed=12, energy=108,
		pause=0.60, reflex=0.14, style=2, tier=2, react="Dodge", guard="Dodge", heavy=0.64, special=0.12},
	{name="Lastro",   color="F2BE37", hp=166, damage=17, defense=18, speed=10, energy=125,
		pause=0.38, reflex=0.28, style=3, tier=3, react="Block", guard="Block", heavy=0.84, special=0.18},
	{name="Eclipse",  color="E03950", hp=176, damage=19, defense=20, speed=13, energy=140,
		pause=0.34, reflex=0.27, style=4, tier=4, react="Dodge", guard="Block", heavy=0.64, special=0.22},
}
local foeRobots={"Fornalha","Centuriao","Bastiao","Onix"}
-- nome, cor, chassi, núcleo, braço esquerdo, braço direito, estilo (P pesado, V veloz, T técnico)
local roster={
	{"Titã Ferrugem","C8662E","Bastiao","Termico","Marreta","Marreta","P"},
	{"Rebarba","E08A2C","Rebite","Base","Pistao","Base","V"},
	{"Prensa","9FA8B2","Bastiao","Base","Marreta","Base","P"},
	{"Faísca","FFE45C","Ressaca","Eletrico","Pistao","Pistao","V"},
	{"Bigorna","6E7F8E","Centuriao","Termico","Escudo","Marreta","P"},
	{"Capataz","FF7A3D","Fornalha","Termico","Broca","Marreta","T"},
	{"Navalha","B06CFF","Shogun","Base","Broca","Pistao","V"},
	{"Contrabando","5E4B8B","Onix","Magnetico","Escudo","Broca","T"},
	{"Neon","FF4FD8","Ressaca","Eletrico","Pistao","Broca","V"},
	{"Agiota","3FBF7F","Centuriao","Criogenico","Escudo","Marreta","P"},
	{"Máscara","D9D9E8","Shogun","Magnetico","Broca","Broca","T"},
	{"Dona Sombra","7A2BFF","Onix","Gravitacional","Broca","Marreta","T"},
	{"Recruta-7","7FC36B","Rebite","Base","Pistao","Marreta","V"},
	{"Trincheira","5B6B3A","Bastiao","Termico","Escudo","Marreta","P"},
	{"Ogiva","D14B3A","Fornalha","Termico","Marreta","Marreta","P"},
	{"Radar-X","4FB3C8","Ressaca","Eletrico","Broca","Pistao","T"},
	{"Geleira","A8E6FF","Centuriao","Criogenico","Escudo","Broca","T"},
	{"Major Cromo","B8C4CC","Shogun","Magnetico","Pistao","Marreta","V"},
	{"General Bastião","4E7F4E","Bastiao","Criogenico","Escudo","Marreta","P"},
	{"Pixel","4FD8FF","Ressaca","Eletrico","Pistao","Pistao","V"},
	{"Vetor","FF9F1C","Shogun","Quantico","Pistao","Broca","V"},
	{"Monólito","59606B","Bastiao","Gravitacional","Marreta","Marreta","P"},
	{"Zero Kelvin","C9F2FF","Centuriao","Criogenico","Escudo","Broca","T"},
	{"Solaris","FFC83D","Fornalha","Termico","Broca","Marreta","P"},
	{"Paradoxo","B388FF","Onix","Quantico","Broca","Pistao","T"},
	{"Singularidade","6A3DFF","Onix","Gravitacional","Escudo","Marreta","T"},
	{"Ômega","F4F7FF","Shogun","Quantico","Marreta","Broca","T"},
}
-- Curvas provisórias por liga: {vida, dano, defesa, velocidade, reflexo} no primeiro e no último rival.
local curve={
	[1]={{190,22,23,13,.36},{190,22,23,13,.36}},
	[2]={{182,21,22,13,.27},{212,25,27,15,.36}},
	[3]={{200,23,25,14,.30},{232,26,29,16,.37}},
	[4]={{216,24,27,14,.32},{246,27,31,15,.39}},
	[5]={{230,26,29,15,.34},{268,29,32,17,.41}},
}
local build={P={hp=1.09,speed=-2,pause=1.12,react="Block",guard="Block",heavy=.84,style=3},
	V={hp=.93,speed=2,pause=.86,react="Dodge",guard="Dodge",heavy=.50,style=2},
	T={hp=1,speed=0,pause=1.08,react="Dodge",guard="Block",heavy=.64,style=4}}
for n,row in roster do
	local i=n+4
	local league,l=C.circuit(i)
	local t=l.last>l.first and league>1 and (i-l.first)/(l.last-l.first) or 1
	local a,b=curve[league][1],curve[league][2]
	local function mix(k) return a[k]+(b[k]-a[k])*t end
	local kind=build[row[7]]
	C.Foes[i]={name=row[1],color=row[2],robot=row[3],core=row[4],arms={row[5],row[6]},
		hp=math.round(mix(1)*kind.hp),damage=math.round(mix(2)),defense=math.round(mix(3)),
		speed=math.round(mix(4)+kind.speed),energy=140+league*8,pause=(.34-.02*league)*kind.pause,reflex=mix(5),
		style=kind.style,tier=league==1 and 4 or math.min(5,1+league+(i==l.last and 1 or 0)),react=kind.react,guard=kind.guard,
		heavy=kind.heavy,special=.20+.02*league}
end
for i in C.Foes do
	local league,l=C.circuit(i)
	local k=i-l.first
	-- Provisório: repetir um rival rende mais que minerar na mesma faixa.
	C.Rewards.npc[i]=league==1 and ({{125,7,2},{165,10,3},{215,13,4},{270,16,5},{310,18,5}})[i]
		or {150+110*league+22*k,16+3*league+k,3+league}
	C.Rewards.first[i]=league==1 and ({{120,1},{200,2},{320,3},{500,4},{650,5}})[i]
		or {300+200*league+60*k,2+league+(i==l.last and 4 or 0)}
end
-- Chefe cooperativo. A vida é do servidor; cada piloto luta em sua própria sala e o dano somado a derruba.
C.Boss={name="Colosso de Sucata",color="D9482B",robot="Bastiao",core="Termico",arms={"Marreta","Marreta"},pool=900,duration=420,
	hp=420,damage=24,defense=22,speed=9,energy=170,pause=.42,reflex=.25,style=3,tier=5,react="Block",guard="Block",heavy=.84,special=.3,
	reward={credits=600,xp=500,scrap=6,material=4}}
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
	chargeGiven=43, chargeTaken=34, movie=10.2, chill=.15, botSkill=.12, bossUltimate=200,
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
-- carga é o que está na mochila; scrap é o estoque permanente da oficina.
function C.load(d)
	local n=0
	for _,v in ipairs(d.carga or {}) do n+=v end
	return n
end
-- bonus é calculado pelos bots equipados (Expansao.bonus) e nunca é gravado.
function C.capacity(d)
	return math.floor(C.Storages[d.storage or 1].cap*(1+(d.bonus and d.bonus.capacity or 0)))
end
-- Venda e fabricação com os bônus dos bots. A tela usa as mesmas contas do servidor.
function C.sale(d,tier,n)
	return math.floor(n*C.Rarities[tier].value*(1+(d.bonus and d.bonus.sell or 0))+1e-6)
end
function C.price(d,price)
	return math.ceil(price*(1-(d.bonus and d.bonus.craft or 0))-1e-6)
end
-- O que falta para comprar uma ferramenta ou armazenamento. level é calculado no servidor.
function C.gear(d,item)
	local missing={}
	if (d.level or 1)<(item.level or 1) then table.insert(missing,"nível "..item.level) end
	if d.credits<item.price then table.insert(missing,(item.price-d.credits).." CR") end
	for t,n in ipairs(item.materials or {}) do
		local own=d.materials and d.materials[t] or 0
		if own<n then table.insert(missing,(n-own).." × "..C.Materials[t].name) end
	end
	return table.concat(missing,"  •  ")
end
C.Materials = {
	{name="Aço industrial",  region="Fabrica",   color=rgb(214,132,72),  value=22},
	{name="Chip clandestino",region="Mercado",   color=rgb(190,110,255), value=38},
	{name="Placa de titânio",region="Militar",   color=rgb(150,196,120), value=60},
	{name="Qubit estável",   region="Metropole", color=rgb(92,226,255),  value=95},
}
function C.tier(d)
	return math.max(d.shovel, d.pass and 2 or 1)
end
-- Etapa 4 | Modelos e preços provisórios. A qualidade continua por encaixe.
-- O conjunto original corresponde a "Base" e conserva as regras anteriores.
C.Models={
 Marreta={name="Marreta",kind="Arm",price=150,materials={14,4,2},
  hit={reach=7.5,weight=1},
  skill={name="Impacto sísmico",reach=8.2,cone=46,time=1.20,cost=32,contact=.50,power=38/12,push=3.6,heavy=true},
  effect="Empurra o adversário em um acerto direto."},
 Broca={name="Broca",kind="Arm",price=110,materials={10,4,1},
  hit={reach=6.9,weight=.15},
  skill={name="Perfuração",reach=6.8,cone=42,time=1.22,cost=30,contact=.32,pulses={.32,.46,.60,.74},power=5.4/12,pierce=.55,chip=.2},
  effect="Quatro impactos ignoram 55% da defesa e atravessam parte da guarda."},
 Pistao={name="Punho de pistão",kind="Arm",price=80,materials={9,3,0},
  hit={reach=7,weight=0},
  skill={name="Sobrecarga",reach=7.1,cone=39,time=1.16,cost=34,contact=.27,pulses={.27,.50,.73},power=5.1/12},
  effect="Três socos em sequência. O rival pode esquivar entre os golpes."},
 Leve={name="Leve",kind="Leg",price=70,materials={8,2,0},armor=-2,speed=2},
 Industrial={name="Industrial",kind="Leg",price=100,materials={10,4,0},armor=2,speed=1},
 Blindada={name="Blindada",kind="Leg",price=150,materials={14,4,2},armor=8,speed=-1},
 -- Expansão. bonus soma nos atributos; league exige o cinturão daquela liga; extra são materiais regionais.
 Escudo={name="Escudo",kind="Arm",price=190,materials={16,6,2},
  hit={reach=7.1,weight=.2},bonus={defense=5},
  skill={name="Investida",reach=7.6,cone=48,time=1.06,cost=28,contact=.46,power=20/12,push=3.2,heavy=true},
  effect="+5 de defesa por braço. A investida empurra o rival."},
 Propulsora={name="Propulsora",kind="Leg",price=230,materials={12,8,3},armor=-4,speed=3,
  effect="Muito rápida e frágil."},
 Sentinela={name="Sentinela",kind="Head",price=160,materials={12,5,1},bonus={defense=4,energy=-8},
  effect="+4 de defesa, −8 de energia."},
 Predador={name="Predador",kind="Head",price=190,materials={12,6,2},bonus={damage=2,hp=-6},
  effect="+2 de dano, −6 de vida."},
 Radar={name="Radar",kind="Head",price=200,materials={10,8,2},bonus={energy=18,defense=-1},
  effect="+18 de energia, −1 de defesa."},
 Fortaleza={name="Fortaleza",kind="Torso",price=240,materials={20,8,3},bonus={hp=44,speed=-2},
  effect="+44 de vida, −2 de velocidade."},
 Carbono={name="Carbono",kind="Torso",price=220,materials={10,10,3},bonus={speed=2,hp=-24},
  effect="+2 de velocidade, −24 de vida."},
 Reator={name="Reator",kind="Torso",price=230,materials={12,10,3},bonus={energy=28},
  effect="+28 de energia."},
 Eletrico={name="Elétrico",kind="Core",price=260,materials={10,10,4},bonus={energy=8},
  effect="Jabs drenam energia. Suprema: Tempestade, zera o vigor do rival."},
 Termico={name="Térmico",kind="Core",price=260,materials={14,6,4},bonus={damage=.5},
  effect="Golpes fortes queimam. Suprema: Fornalha, deixa brasas."},
 Criogenico={name="Criogênico",kind="Core",price=380,materials={10,12,6},extra={6,0,0,0},league=1,bonus={defense=2},
  effect="Golpes fortes deixam lento. Suprema: Zero Absoluto, congela."},
 Magnetico={name="Magnético",kind="Core",price=420,materials={12,12,6},extra={8,0,0,0},league=1,bonus={hp=8},
  effect="Desgasta a guarda. Suprema: Polo Inverso, puxa e quebra a guarda."},
 Gravitacional={name="Gravitacional",kind="Core",price=900,materials={16,14,8},extra={0,10,0,0},league=2,bonus={hp=10},
  effect="Golpes fortes puxam e pesam no vigor. Suprema: Colapso, exaure o rival."},
 Quantico={name="Quântico",kind="Core",price=1500,materials={16,16,10},extra={0,0,10,0},league=3,bonus={energy=14},
  effect="Esquiva recarrega antes. Suprema: Salto Quântico, devolve carga."},
}
C.Catalog={Arm={"Base","Marreta","Broca","Pistao","Escudo"},Leg={"Base","Leve","Industrial","Blindada","Propulsora"},
 Head={"Base","Sentinela","Predador","Radar"},Torso={"Base","Fortaleza","Carbono","Reator"},
 Core={"Base","Eletrico","Termico","Criogenico","Magnetico","Gravitacional","Quantico"}}
-- Núcleos. Números de nível 1; cada nível de maestria soma `grow` à passiva, até o nível 10.
-- No PvP a maestria é nivelada (C.PvP.mastery) para não virar vantagem de tempo de jogo.
C.Cores={
 Base={name="Dínamo",color="FFB52E",ultimate="SUPREMA!",damage=.48},
 Eletrico={name="Elétrico",color="FFE45C",ultimate="TEMPESTADE!",damage=.42,drain=5,grow=.4,ultDrain=true},
 Termico={name="Térmico",color="FF6A2B",ultimate="FORNALHA!",damage=.38,burn=.018,burnTime=3,grow=.0012,ultBurn=.10},
 Criogenico={name="Criogênico",color="9FE8FF",ultimate="ZERO ABSOLUTO!",damage=.36,slow=.72,slowTime=1.0,grow=.02,ultStun=.6},
 Magnetico={name="Magnético",color="C86BFF",ultimate="POLO INVERSO!",damage=.40,guard=6,grow=.5,ultBreak=true},
 Gravitacional={name="Gravitacional",color="6A3DFF",ultimate="COLAPSO!",damage=.44,pull=1.2,crush=5,grow=.08,ultExhaust=true},
 Quantico={name="Quântico",color="66FFD9",ultimate="SALTO QUÂNTICO!",damage=.46,dash=.12,grow=.008,ultRefund=40},
}
-- XP acumulado para cada nível de maestria. unlock é só a descrição exibida.
C.Mastery={levels={0,60,150,280,450,670,940,1260,1640,2100},hit=2,win=40,loss=15,
 unlock={[3]="Passiva reforçada",[5]="Brilho do núcleo",[8]="Suprema +4%",[10]="Título de Mestre do Núcleo"}}
function C.mastery(d,id)
 local xp=d.mastery and d.mastery[id] or 0
 local level=1
 for i,need in C.Mastery.levels do if xp>=need then level=i end end
 return level,xp,C.Mastery.levels[level+1]
end
C.BenchRange=13
function C.kind(key)
 if key=="Head" or key=="Torso" or key=="Core" then return key end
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
 if recipe.league and not C.champion(d,recipe.league) then table.insert(missing,C.Circuit[recipe.league].belt) end
 local price=C.price(d,recipe.price)
 if price>d.credits then table.insert(missing,(price-d.credits).." CR") end
 for t,n in ipairs(recipe.materials) do
  if d.scrap[t]<n then table.insert(missing,(n-d.scrap[t]).." × "..C.Rarities[t].item) end
 end
 for t,n in ipairs(recipe.extra or {}) do
  local own=d.materials and d.materials[t] or 0
  if own<n then table.insert(missing,(n-own).." × "..C.Materials[t].name) end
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
	local s={
		hp=120+(p.Head-1)*6+(p.Torso-1)*16,
		damage=12+(p.LeftArm+p.RightArm-2)*1.5,
		defense=5+(p.Torso-1)*3+(p.Head-1)+(p.LeftLeg+p.RightLeg-2)+armor,
		speed=10+p.LeftLeg+p.RightLeg-2+speed,
		energy=100+(p.Core-1)*16,
	}
	for _,slot in ipairs(C.Slots) do
		local item=C.Models[C.model(d,slot.key)]
		for k,v in (item and item.bonus or {}) do s[k]+=v end
	end
	s.speed=math.max(4,s.speed)
	return s
end
function C.fighter(d)
	local robot=C.Robots[d.robot] and d.robot or "Rebite"
	local description=C.Robots[robot]
	local name=d.robotName or (robot=="Rebite" and C.Names[d.name]) or description.name
	return {pose=C.poseId(d.pose),name=name.." #"..string.format("%02d",d.number),
		core={id=C.model(d,"Core"),level=(C.mastery(d,C.model(d,"Core")))},
		spec={style=description.rig,robot=robot,color=C.paintColor(robot,d.paint),number=d.number,decal=d.decal,parts=table.clone(d.parts),models=table.clone(d.models or {})},
		stats=C.stats(d)}
end
-- Etapa 3. Parâmetros provisórios de classificação e busca, independentes dos troféus.
C.PvP={
 initial=1000, k=32, divisor=400, floor=0, ceiling=9999,
 ranks={{0,"Bronze"},{1100,"Prata"},{1300,"Ouro"},{1500,"Platina"},{1700,"Diamante"},{1900,"Mestre"},{2200,"Grão-Mestre"},{2500,"Lenda de Aço"}},
 mastery=1, -- nível fixo de maestria em qualquer PvP
 casualTier=3, -- no casual todos usam peças desta qualidade; os modelos escolhidos continuam valendo
 invite=20, -- validade em segundos do desafio direto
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
for i,t in {
 [5]={"O Campeão da Doca","Pesado, núcleo térmico","Titã Ferrugem guarda o Cinturão de Ferrugem. Os golpes fortes dele queimam: esquive do direto e responda com jabs.","O portão da Fábrica Abandonada se abre. Um apito toca do outro lado."},
 [6]={"Turno da Noite","Veloz","Rebarba treina sozinha na linha de montagem desligada. Ela encadeia jabs sem parar.","Rebarba joga a luva no chão e aponta para as prensas."},
 [7]={"Três Toneladas","Pesado","Prensa só tem um golpe. É o suficiente. Não fique parado.","A máquina para. O próximo já estava assistindo."},
 [8]={"Curto-circuito","Veloz, núcleo elétrico","Faísca drena seu vigor a cada jab. Bloqueie e guarde fôlego.","As luzes da fábrica voltam a acender."},
 [9]={"Peso Morto","Pesado, com escudo","Bigorna quase não ataca. Quebre a guarda com golpes fortes.","O escudo racha ao meio."},
 [10]={"O Dono da Linha","Campeão industrial","O Capataz perfura a defesa e queima. Mantenha distância e puna os erros.","O Cinturão Industrial é seu. Um bilhete indica um endereço no Mercado Clandestino."},
} do C.Story[i]={title=t[1],style=t[2],text=t[3],after=t[4]} end
local arch={P="Pesado",V="Veloz",T="Técnico"}
local tips={P="Bate forte e devagar. Circule e ataque na recuperação.",V="Encadeia golpes rápidos. Use a guarda e responda com um direto.",T="Alterna guarda e esquiva. Varie os golpes para não ser lido."}
for i=11,#C.Foes do
 local f=C.Foes[i]
 local n,l=C.circuit(i)
 local kind=roster[i-4][7]
 local core=C.Cores[f.core]
 local last=i==l.last
 C.Story[i]={title=last and (l.name:match("^Camp") and "Final do " or "Final da ")..l.name or string.format("%s  %d/%d",l.name,i-l.first+1,l.last-l.first+1),
  style=arch[kind]..", núcleo "..core.name:lower(),
  text=(last and f.name.." defende o "..l.belt..". " or f.name.." é o próximo da chave. ")..tips[kind],
  after=last and (n<#C.Circuit and "O "..l.belt.." é seu. A próxima região está à espera." or "Campeão do mundo. Da sucata à glória.") or f.name.." cumprimenta você e abre caminho para o próximo."}
end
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
 local f=type(i)=="table" and i or C.Foes[i]
 if type(i)=="table" then i=9 end
 local robot=f.robot or foeRobots[i]
 local parts,models={},{}
 for _,slot in ipairs(C.Slots) do parts[slot.key]=f.tier models[slot.key]="Base" end
 models.Core=f.core or "Base"
 if f.arms then models.LeftArm,models.RightArm=f.arms[1],f.arms[2] end
 return {name=f.name,pose=C.poseId(1+i%#C.Poses),core={id=models.Core,level=f.tier},
  stats={hp=f.hp,damage=f.damage,defense=f.defense,speed=f.speed,energy=f.energy},
  spec={robot=robot,style=C.Robots[robot].rig,color=Color3.fromHex(f.color),number=i*11%100,decal=1+i%3,parts=parts,models=models}}
end
return C
