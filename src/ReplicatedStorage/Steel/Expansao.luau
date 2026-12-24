-- Steel Scrap | Contratos da expansão: níveis, regiões, bots, missões, eventos e demonstração.
-- Só dados e contas puras. O servidor valida e aplica; o cliente usa para exibir.
-- Todos os números deste arquivo são provisórios.
local C=require(script.Parent.Config)
local X={}

------------------------------------------------------------------ Níveis
X.MaxLevel=200
-- XP para sair do nível n. O total até o 200 é de cerca de 127 mil.
function X.need(n) return 40+6*n end
local total={0}
for n=1,X.MaxLevel-1 do total[n+1]=total[n]+X.need(n) end
X.TotalXP=total
function X.level(xp)
	local lo,hi=1,X.MaxLevel
	while lo<hi do
		local mid=math.ceil((lo+hi)/2)
		if xp>=total[mid] then lo=mid else hi=mid-1 end
	end
	local need=total[lo+1] and total[lo+1]-total[lo]
	return lo,xp-total[lo],need -- nível, progresso no nível, custo do próximo (nil no máximo)
end
-- Pago uma única vez por nível (d.levelPaid).
function X.levelReward(n)
	return {credits=10+2*n,rare=n%5==0 and 2 or 0,capsule=n%10==0 and 1 or 0}
end
X.XP={dig=14,miss=3,relic=60,craft=20,win=70,winLeague=45,loss=20,pvpWin=120,pvpLoss=40,boss=300}
function X.fightXP(i,won)
	if not won then return X.XP.loss end
	local league=C.circuit(i)
	return X.XP.win+X.XP.winLeague*(league-1)*(league+1)
end

------------------------------------------------------------------ Regiões
-- level + campeão da liga `after` liberam a viagem. Uma vez aberta, fica em d.regions.
X.RegionOrder={"Yard","Fabrica","Mercado","Militar","Metropole"}
X.Regions={
	Yard={order=1,name="Ferro Velho",level=1,range="1–25",xp=1,qty=0,league=1},
	Fabrica={order=2,name="Fábrica Abandonada",level=26,range="26–50",after=1,xp=2,qty=1,material=1,league=2,
		center=Vector3.new(2400,0,0),npc="Dona Zica",boss="Vigia Nestor"},
	Mercado={order=3,name="Mercado Clandestino",level=51,range="51–100",after=2,xp=3.5,qty=2,material=2,league=3,
		center=Vector3.new(3000,0,0),npc="Mudo",boss="Madame Rebite"},
	Militar={order=4,name="Complexo Militar",level=101,range="101–150",after=3,xp=5.5,qty=3,material=3,league=4,
		center=Vector3.new(3600,0,0),npc="Cabo Lata",boss="Sargento Broca"},
	Metropole={order=5,name="Metrópole Tecnológica",level=151,range="151–200",after=4,xp=8,qty=4,material=4,league=5,
		center=Vector3.new(4200,0,0),npc="Unidade 9",boss="Diretora Íris"},
}
X.ZoneNames={Shop="Oficina",Ring="Arena"}
for id,r in X.Regions do X.ZoneNames[id]=r.name end
function X.isMine(zone) return X.Regions[zone]~=nil end
-- Devolve verdadeiro ou o motivo do bloqueio.
function X.canEnter(d,id)
	if id=="Shop" then return true end
	local r=X.Regions[id]
	if not r then return false,"Destino desconhecido." end
	if r.order==1 or (d.regions and d.regions[id]) then return true end
	local missing={}
	if X.level(d.xp or 0)<r.level then table.insert(missing,"nível "..r.level) end
	if r.after and not C.champion(d,r.after) then table.insert(missing,C.Circuit[r.after].belt) end
	if #missing>0 then return false,r.name.." exige "..table.concat(missing," e ").."." end
	return true
end
-- Rival liberado: sequência da campanha e região da liga aberta.
function X.canFight(d,i)
	if type(i)~="number" or i%1~=0 or not C.Foes[i] or i>C.unlocked(d) then return false,"Vença o rival anterior." end
	return X.canEnter(d,C.Circuit[C.circuit(i)].region)
end

------------------------------------------------------------------ Depósitos
-- tool = ferramenta mínima. chance = sorteio a cada reaparecimento (bônus de detecção multiplica).
X.DepositOrder={"Relic","Special","Vein","Common"}
X.Deposits={
	Common={name="Sucata"},
	Vein={name="Veio rico",chance=C.VeinChance,color=Color3.fromRGB(41,158,177)},
	Special={name="Depósito especial",chance=.05,tool=3,qty=4,minTier=2,material=2,color=Color3.fromRGB(203,133,255)},
	Relic={name="Relíquia",chance=.015,tool=5,qty=2,minTier=4,material=4,credits=120,color=Color3.fromRGB(255,196,54)},
}
function X.rollDeposit(rng,luck)
	local r=rng:NextNumber()
	for _,id in ipairs(X.DepositOrder) do
		local kind=X.Deposits[id]
		if kind.chance then
			local chance=kind.chance*(id=="Vein" and 1 or 1+(luck or 0))
			if r<chance then return id end
			r-=chance
		end
	end
	return "Common"
end
X.MaterialChance=.55 -- por acerto em depósito comum de região

------------------------------------------------------------------ Bots (pets)
X.PetRarities={
	{name="Comum",color=Color3.fromRGB(210,161,128),scale=1,odds=600},
	{name="Raro",color=Color3.fromRGB(79,197,255),scale=1.4,odds=280},
	{name="Épico",color=Color3.fromRGB(203,133,255),scale=1.9,odds=100},
	{name="Lendário",color=Color3.fromRGB(255,196,54),scale=2.6,odds=20},
}
X.MaxPets,X.PetSlots,X.PetMax=30,3,25
X.Capsule={price=450,pity=5,floor=2} -- a cada 5 cápsulas, ao menos um bot Raro
X.PetReset={price=60}
X.PetRecycle={60,140,320,800}
function X.petNeed(n) return 30+12*n end
function X.petLevel(xp)
	local level=1
	while level<X.PetMax and xp>=X.petNeed(level) do xp-=X.petNeed(level) level+=1 end
	return level,xp,level<X.PetMax and X.petNeed(level) or nil
end
function X.mk(level) return level>=20 and 3 or level>=10 and 2 or 1 end
-- limite por atributo somado; tiers = valor dos três nós de um caminho; base = valor do bot no nível 1
X.Stats={
	amount={name="quantidade",base=.10,tiers={.06,.10,.16},cap=1},
	double={name="chance de extração dupla",base=.05,tiers={.04,.07,.10},cap=.35},
	capacity={name="capacidade",base=.12,tiers={.08,.12,.20},cap=1},
	luck={name="sorte",base=.20,tiers={.12,.20,.35},cap=2},
	relic={name="detecção de relíquias",base=.25,tiers={.20,.35,.60},cap=2.5},
	sell={name="valor de venda",base=.06,tiers={.04,.07,.11},cap=.5},
	craft={name="economia na fabricação",base=.05,tiers={.03,.05,.08},cap=.35},
	walk={name="velocidade a pé",base=.05,tiers={.03,.05,.08},cap=.35},
	window={name="precisão da escavação",base=.05,tiers={.04,.06,.10},cap=.35},
	xp={name="XP",base=.06,tiers={.05,.08,.12},cap=.8},
	material={name="materiais da região",base=.08,tiers={.06,.10,.15},cap=.6},
}
local paths={
	amount={"Quantidade",{"Força Mecânica","Garras Largas","Titã da Coleta"}},
	double={"Extração",{"Broca Gêmea","Extração Dupla","Eco de Sucata"}},
	capacity={"Carga",{"Rack Extra","Suspensão Reforçada","Compactador"}},
	luck={"Descoberta",{"Sensor Mineral","Scanner Avançado","Olho Clínico"}},
	relic={"Relíquias",{"Detector de Eco","Mapa Antigo","Caçador de Relíquias"}},
	sell={"Comércio",{"Boa Conversa","Balança Ajustada","Preço de Amigo"}},
	craft={"Oficina",{"Corte Preciso","Solda Limpa","Zero Desperdício"}},
	walk={"Velocidade",{"Motor Turbo","Sobrecarga","Motor Infinito"}},
	window={"Precisão",{"Mira Estável","Contagem Assistida","Golpe Perfeito"}},
	xp={"Estudo",{"Diário de Campo","Memória Extra","Banco de Dados"}},
	material={"Garimpo",{"Ímã Fino","Peneira","Olho de Engenheiro"}},
}
-- shape orienta a geometria simples do cliente: digger, hauler, scout, turbo, trader, engineer
X.PetOrder={"Pazinha","Escavador","Titanico","Carregador","Mula","Farol","Coruja","Zunido","Cometa","Balcao","Chave","Oraculo"}
X.Pets={
	Pazinha={name="Pazinha",class="Minerador",shape="digger",rarity=1,color="F2A23B",stat="amount",paths={"amount","walk","luck"},cap={"Turno Dobrado","double",.06},
		craft={price=160,materials={12,4,0,0,0}}},
	Escavador={name="Escavador",class="Minerador",shape="digger",rarity=2,color="4FC5FF",stat="amount",paths={"amount","window","double"},cap={"Escavação em Série","amount",.15},
		craft={price=420,materials={18,10,3,0,0}}},
	Titanico={name="Titânico",class="Minerador",shape="digger",rarity=4,color="FFC436",stat="amount",paths={"amount","double","relic"},cap={"Coração de Titã","amount",.25},
		craft={price=4200,materials={30,20,12,4,1},extra={0,8,0,0}}},
	Carregador={name="Carregador",class="Transportador",shape="hauler",rarity=1,color="8FA3AD",stat="capacity",paths={"capacity","walk","sell"},cap={"Comboio","capacity",.15},
		craft={price=160,materials={14,3,0,0,0}}},
	Mula={name="Mula de Aço",class="Transportador",shape="hauler",rarity=3,color="B06CFF",stat="capacity",paths={"capacity","material","amount"},cap={"Porão Infinito","capacity",.30},
		craft={price=1500,materials={24,14,8,2,0},extra={8,0,0,0}}},
	Farol={name="Farol",class="Explorador",shape="scout",rarity=1,color="7FE08A",stat="luck",paths={"luck","relic","xp"},cap={"Luz Guia","relic",.30},
		craft={price=180,materials={10,6,0,0,0}}},
	Coruja={name="Coruja",class="Explorador",shape="scout",rarity=3,color="CB85FF",stat="relic",paths={"relic","luck","material"},cap={"Visão Noturna","luck",.50},
		craft={price=1600,materials={18,16,8,2,0},extra={8,0,0,0}}},
	Zunido={name="Zunido",class="Turbo",shape="turbo",rarity=2,color="FF5A4F",stat="walk",paths={"walk","window","amount"},cap={"Pós-combustor","walk",.08},
		craft={price=440,materials={16,12,3,0,0}}},
	Cometa={name="Cometa",class="Turbo",shape="turbo",rarity=4,color="58EBFF",stat="walk",paths={"walk","double","xp"},cap={"Velocidade de Escape","window",.10},
		craft={price=4400,materials={26,24,12,4,1},extra={0,8,0,0}}},
	Balcao={name="Balcão",class="Comerciante",shape="trader",rarity=2,color="3FBF7F",stat="sell",paths={"sell","capacity","xp"},cap={"Cliente Fiel","sell",.10},
		craft={price=460,materials={16,10,4,0,0}}},
	Chave={name="Chave Mestra",class="Engenheiro",shape="engineer",rarity=2,color="FF8E3C",stat="craft",paths={"craft","material","xp"},cap={"Projeto Perfeito","craft",.08},
		craft={price=460,materials={18,8,4,0,0}}},
	Oraculo={name="Oráculo",class="Engenheiro",shape="engineer",rarity=3,color="D9D9E8",stat="craft",paths={"craft","luck","sell"},cap={"Simulação Total","xp",.20},
		craft={price=1700,materials={22,16,8,2,0},extra={8,0,0,0}}},
}
-- Dez nós: 1–3, 4–6 e 7–9 formam os três caminhos; o 10 exige o fim de qualquer um deles.
function X.node(model,i)
	local pet=X.Pets[model]
	if not pet or type(i)~="number" or i%1~=0 or i<1 or i>10 then return end
	if i==10 then return {name=pet.cap[1],stat=pet.cap[2],value=pet.cap[3],cost=3,path=0,tier=4} end
	local path,tier=math.ceil(i/3),(i-1)%3+1
	local stat=pet.paths[path]
	return {name=paths[stat][2][tier],stat=stat,value=X.Stats[stat].tiers[tier],cost=tier,path=path,tier=tier,requires=tier>1 and i-1 or nil}
end
-- Chaves de texto: um conjunto numérico com buracos não sobrevive ao DataStore nem ao RemoteEvent.
function X.has(pet,i) return pet.nodes[tostring(i)]==true end
function X.pathName(model,path) return paths[X.Pets[model].paths[path]][1] end
function X.petPoints(pet) -- livres, total
	local all=X.petLevel(pet.xp)
	local used=0
	for i in pet.nodes do used+=X.node(pet.m,tonumber(i)).cost end
	return all-used,all
end
function X.canLearn(pet,i)
	local node=X.node(pet.m,i)
	if not node then return false,"Habilidade desconhecida." end
	if X.has(pet,i) then return false,"Habilidade já desbloqueada." end
	if node.requires and not X.has(pet,node.requires) then return false,"Desbloqueie "..X.node(pet.m,node.requires).name.." primeiro." end
	if i==10 and not (X.has(pet,3) or X.has(pet,6) or X.has(pet,9)) then return false,"Conclua um dos três caminhos." end
	if X.petPoints(pet)<node.cost then return false,"Faltam pontos. Leve o bot para trabalhar." end
	return true
end
function X.petBonus(pet)
	local info=X.Pets[pet.m]
	local level=X.petLevel(pet.xp)
	local out={}
	out[info.stat]=X.Stats[info.stat].base*X.PetRarities[info.rarity].scale*(1+.04*(level-1))
	for i in pet.nodes do
		local node=X.node(pet.m,tonumber(i))
		out[node.stat]=(out[node.stat] or 0)+node.value
	end
	return out
end
-- Soma dos bots equipados e da geração. Nunca entra em C.stats nem em C.fighter.
function X.bonus(d)
	local out={}
	for k in X.Stats do out[k]=0 end
	for _,id in ipairs(d.petOn or {}) do
		local pet=d.pets and d.pets[tostring(id)]
		if pet then for k,v in X.petBonus(pet) do out[k]+=v end end
	end
	for k,rule in X.Stats do out[k]=math.min(out[k],rule.cap) end
	local gen=(d.gen or 1)-1
	out.xp+=gen*X.Ascension.xp
	out.amount+=gen*X.Ascension.amount
	return out
end
function X.percent(stat,v) return string.format("+%d%% de %s",math.floor(v*100+.5),X.Stats[stat].name) end

------------------------------------------------------------------ Ascensão
X.Ascension={max=5,level=100,league=2,xp=.15,amount=.10,names={"GEN I","GEN II","GEN III","GEN IV","GEN V"}}
function X.canAscend(d)
	local a=X.Ascension
	if d.gen>=a.max then return false,"Geração máxima alcançada." end
	if X.level(d.xp)<a.level or not C.champion(d,a.league) then
		return false,"Exige nível "..a.level.." e o "..C.Circuit[a.league].belt.."."
	end
	return true
end

------------------------------------------------------------------ Missões
-- Cada missão lê o próprio perfil. count usa contadores acumulados de d.counts.
local function count(key) return function(d) return d.counts and d.counts[key] or 0 end end
local function flag(test) return function(d) return test(d) and 1 or 0 end end
local function owned(d) local n=1 for _ in d.garage do n+=1 end return n end
local function forged(d,kinds)
	local n=0
	local function scan(r)
		for key,set in r.forged or {} do
			if not kinds or kinds[C.kind(key)] then for _ in set do n+=1 end end
		end
	end
	scan(d)
	for _,r in d.garage do scan(r) end
	return n
end
X.Main={
	{id="m1",title="Primeira pá de sucata",text="Cave um monte no Ferro Velho.",goal=1,get=count("dig"),reward={credits=20,xp=30},where="Yard"},
	{id="m2",title="Negócio fechado",text="Venda a mochila para o Seu Lata, o sucateiro.",goal=1,get=count("sell"),reward={credits=60,xp=40},where="Yard"},
	{id="m3",title="Mais fundo",text="Melhore a ferramenta ou a mochila com o Seu Lata.",goal=1,get=flag(function(d) return d.shovel>1 or d.storage>1 end),reward={credits=60,xp=50},where="Yard"},
	{id="m4",title="Mãos na massa",text="Vá à Oficina e fabrique uma peça para o seu robô.",goal=1,get=function(d) return math.max(count("craft")(d),forged(d)>0 and 1 or 0) end,reward={credits=60,xp=60},where="Shop"},
	{id="m5",title="Primeira luta",text="Vença Caldeira na Liga de Sucata.",goal=1,get=flag(function(d) return d.firsts[1] end),reward={credits=80,xp=100,pet="Pazinha"},where="Ring"},
	{id="m6",title="Um ajudante",text="Equipe um bot na Estação de Bots.",goal=1,get=flag(function(d) return #d.petOn>0 end),reward={credits=80,xp=80},where="Shop"},
	{id="m7",title="Aprendizado de máquina",text="Desbloqueie uma habilidade na árvore de um bot.",goal=1,get=count("node"),reward={credits=100,xp=100},where="Shop"},
	{id="m8",title="Garagem cheia",text="Tenha dois robôs na garagem.",goal=2,get=owned,reward={credits=150,xp=140},where="Shop"},
	{id="m9",title="Coração novo",text="Fabrique um núcleo elemental.",goal=1,get=function(d) return forged(d,{Core=true}) end,reward={credits=200,xp=180},where="Shop"},
	{id="m10",title="Cinturão de Ferrugem",text="Vença Titã Ferrugem, campeão da Liga de Sucata.",goal=1,get=flag(function(d) return C.champion(d,1) end),reward={credits=400,xp=400,capsule=1},where="Ring"},
	{id="m11",title="Além do portão",text="Viaje até a Fábrica Abandonada.",goal=1,get=flag(function(d) return d.regions.Fabrica end),reward={credits=300,xp=250},where="Yard"},
	{id="m12",title="Chão de fábrica",text="Conquiste o Cinturão Industrial.",goal=1,get=flag(function(d) return C.champion(d,2) end),reward={credits=900,xp=900,capsule=1},where="Ring"},
	{id="m13",title="Endereço sem placa",text="Entre no Mercado Clandestino.",goal=1,get=flag(function(d) return d.regions.Mercado end),reward={credits=700,xp=600},where="Fabrica"},
	{id="m14",title="Lei da sombra",text="Conquiste o Cinturão das Sombras.",goal=1,get=flag(function(d) return C.champion(d,3) end),reward={credits=1500,xp=2000,capsule=2},where="Ring"},
	{id="m15",title="Zona restrita",text="Entre no Complexo Militar.",goal=1,get=flag(function(d) return d.regions.Militar end),reward={credits=1200,xp=1500},where="Mercado"},
	{id="m16",title="Titânio puro",text="Conquiste o Cinturão de Titânio.",goal=1,get=flag(function(d) return C.champion(d,4) end),reward={credits=2500,xp=4000,capsule=2},where="Ring"},
	{id="m17",title="Luzes da cidade",text="Entre na Metrópole Tecnológica.",goal=1,get=flag(function(d) return d.regions.Metropole end),reward={credits=2000,xp=2500},where="Militar"},
	{id="m18",title="Da sucata à glória",text="Vença Ômega e conquiste o Cinturão Mundial.",goal=1,get=flag(function(d) return C.champion(d,5) end),reward={credits=6000,xp=8000,pet="Titanico"},where="Ring"},
}
-- Secundárias. rep = repetível: a meta cresce a cada resgate (goal × (resgates+1)).
X.Side={
	{id="s1",region="Yard",title="Braço forte",text="Acerte 15 escavações.",goal=15,get=count("hit"),reward={credits=80,xp=90},rep=true},
	{id="s2",region="Yard",title="Freguês da casa",text="Venda 200 unidades de sucata.",goal=200,get=count("sold"),reward={credits=120,xp=100},rep=true},
	{id="s3",region="Yard",title="Relíquia enterrada",text="Encontre uma relíquia com uma Pá Plasma ou melhor.",goal=1,get=count("relic"),reward={credits=300,xp=300,capsule=1}},
	{id="s4",region="Yard",title="Carga perdida",text="Recolha 3 caixas do evento Carga Perdida.",goal=3,get=count("cargo"),reward={credits=250,xp=250},rep=true},
	{id="s5",region="Yard",title="Derrube o Colosso",text="Ajude a derrotar o Colosso de Sucata.",goal=1,get=count("boss"),reward={credits=300,xp=400,capsule=1}},
}
for _,row in {
	{"Fabrica","Turno extra","Acerte 20 escavações na Fábrica.",20,"Peças de reposição","Junte 12 unidades de aço industrial.",12,260,320},
	{"Mercado","Sem perguntas","Acerte 25 escavações no Mercado.",25,"Mercadoria quente","Junte 15 chips clandestinos.",15,520,800},
	{"Militar","Campo minado","Acerte 30 escavações no Complexo.",30,"Blindagem de campo","Junte 18 placas de titânio.",18,900,1700},
	{"Metropole","Obra pública","Acerte 35 escavações na Metrópole.",35,"Computação instável","Junte 20 qubits estáveis.",20,1500,3000},
} do
	local id=row[1]
	table.insert(X.Side,{id="d"..id,region=id,title=row[2],text=row[3],goal=row[4],get=count("hit:"..id),reward={credits=row[8],xp=row[9]},rep=true})
	table.insert(X.Side,{id="g"..id,region=id,title=row[5],text=row[6],goal=row[7],get=count("material:"..id),reward={credits=row[8],xp=row[9],capsule=1},rep=true})
end
X.Missions={}
for i,m in X.Main do m.main=i X.Missions[m.id]=m end
for _,m in X.Side do X.Missions[m.id]=m end
function X.progress(d,m) -- atual, meta, resgatável
	local claims=d.claims and d.claims[m.id] or 0
	if claims>0 and not m.rep then return m.goal,m.goal,false,true end
	local have=m.get(d)-(m.rep and claims*m.goal or 0)
	have=math.clamp(have,0,m.goal)
	return have,m.goal,have>=m.goal,false
end
-- As principais são sequenciais: só a primeira ainda não resgatada fica ativa.
function X.current(d)
	for _,m in ipairs(X.Main) do if (d.claims and d.claims[m.id] or 0)==0 then return m end end
end
function X.missionOpen(d,m)
	if m.main then return X.current(d)==m end
	return (X.canEnter(d,m.region))
end
function X.rewardText(r)
	local out={}
	if r.credits then table.insert(out,"+"..r.credits.." CR") end
	if r.xp then table.insert(out,"+"..r.xp.." XP") end
	if r.capsule then table.insert(out,"+"..r.capsule..(r.capsule>1 and " cápsulas" or " cápsula")) end
	if r.pet then table.insert(out,"Bot "..X.Pets[r.pet].name) end
	return table.concat(out,"   ")
end

------------------------------------------------------------------ Evento e chefe
X.Event={name="Carga Perdida",every=420,duration=100,crates=7,qty=8,minTier=2,credits=40,xp=30}
X.BossEvent={every=900,name=C.Boss.name}

------------------------------------------------------------------ Títulos do PvP (só cosméticos)
X.TitleColors={Bronze="C98A5A",Prata="C9D6DE",Ouro="FFC83D",Platina="8FE8E0",Diamante="7FB8FF",Mestre="CB85FF",["Grão-Mestre"]="FF6A5A",["Lenda de Aço"]="FFFFFF"}

------------------------------------------------------------------ Demonstração
-- Liberada no Studio. Fora dele exige enabled, servidor privado e UserId listado.
-- O perfil real nunca é alterado: o servidor troca por um perfil temporário que não é gravado.
X.Demo={enabled=false,users={}}
X.DemoActions={
	{id="Enter",name="Entrar no perfil demo",text="Guarda o perfil real e abre um perfil temporário."},
	{id="Exit",name="Voltar ao perfil real",text="Descarta tudo o que foi feito na demonstração."},
	{id="Reset",name="Zerar perfil demo",text="Recomeça do zero, só na demonstração."},
	{id="Resources",name="Receber recursos",text="+20.000 CR, sucata de todas as raridades, materiais e cápsulas."},
	{id="XP",name="Subir 25 níveis",text="Pode repetir até o nível 200."},
	{id="Regions",name="Abrir todas as regiões",text="Libera viagens e as cinco ligas."},
	{id="Pets",name="Coleção de bots",text="Um bot de cada modelo, com 12 níveis para testar as árvores."},
	{id="Robots",name="Montar dois robôs",text="Um pesado térmico e um veloz elétrico, prontos para lutar."},
	{id="Champion",name="Ir para o campeão",text="Libera o campeão da liga atual."},
	{id="Tools",name="Melhor ferramenta",text="Extrator Gravitacional e Cápsula Quântica."},
	{id="Event",name="Iniciar Carga Perdida",text="Dispara o evento na região atual."},
	{id="Boss",name="Chamar o Colosso",text="Inicia o chefe cooperativo."},
}
return X
