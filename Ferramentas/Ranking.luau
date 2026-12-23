-- Teste local do painel real com jogadores simulados e relógio controlado.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local env=table.clone(r)
local function load(path)
	return luau.load(fs.readFile("src/"..path..".luau"),{environment=env,debugName=path})()
end
local C=load("ReplicatedStorage/Steel/Config")
local players={}
local function player(id,name,n)
	local p=r.Instance.new("Player")
	p.UserId,p.DisplayName=id,name
	local stats=r.Instance.new("Folder")
	stats.Name,stats.Parent="leaderstats",p
	local score=r.Instance.new("IntValue")
	score.Name,score.Value,score.Parent="Troféus",n,stats
	return p
end
local me=player(30,"Ana",75)
local service={LocalPlayer=me,GetPlayers=function() return players end}
env.game={GetService=function(_,k) if k=="UserInputService" then return {GetLastInputType=function() return r.Enum.UserInputType.Keyboard end} end
	assert(k=="Players") return service end,ReplicatedStorage={Steel={Config=C}}}

-- Os objetos da tela são instâncias do Lune. Não é necessário carregar a textura.
local W={fx={live=function() end,dock=function() end},icon=function() end,line=function() end,plate=function() end,animate=function() end}
for _,k in {"ink","steel","metal","edge","paper","dim","hot","ice"} do W[k]=r.Color3.fromRGB(#k*20,90,120) end
local gui=r.Instance.new("ScreenGui")
local list,close,outside,timer
function W.make(cls,parent,props)
	local o=r.Instance.new(cls)
	for k,v in props do o[k]=v end
	o.Parent=parent
	if cls=="ScrollingFrame" then list=o end
	return o
end
function W.frame(parent,x,y,w,h)
	return W.make("Frame",parent,{Position=r.UDim2.fromOffset(x,y),Size=r.UDim2.fromOffset(w,h)})
end
function W.label(parent,txt,x,y,w,h,size)
	return W.make("TextLabel",parent,{Text=txt,TextSize=size,Size=r.UDim2.fromOffset(w,h)})
end
local statsButton
function W.button(parent,text,x,y,w,h,_,fn)
	if text=="×" then close=fn else statsButton=fn end
	return W.make("TextButton",parent,{Text=text,Position=r.UDim2.fromOffset(x,y),Size=r.UDim2.fromOffset(w,h)})
end
function W.hit(parent,fn) outside=fn return W.make("TextButton",parent,{}) end
function W.reveal(_,_,s,v) s.Scale=v end
env.script={Parent={WaitForChild=function(_,k) assert(k=="Widgets") return W end}}
env.require=function(m) assert(m==W or m==C) return m end
local function tick()
	local ok,err=coroutine.resume(timer)
	assert(ok,err)
end
env.task={spawn=function(fn) timer=coroutine.create(fn) tick() end,wait=coroutine.yield}
local Ranking=load("StarterPlayer/StarterPlayerScripts/Ranking")
local function draw(w,h)
	gui.AbsoluteSize=r.Vector2.new(w,h)
	Ranking.draw(gui,Ranking.clear)
	local body=list.Parent
	local scale=body.UIScale.Scale
	assert(#gui:GetChildren()==1 and list.Size.Y.Offset>44)
	assert(body.Size.X.Offset*scale<=w and body.Size.Y.Offset*scale<=h,"Painel fora da tela")
	return body,scale
end
local function row(i,name,league,score)
	local labels={}
	for _,o in list:GetChildren()[i]:GetChildren() do
		if o:IsA("TextLabel") then table.insert(labels,o.Text) end
	end
	local actual=table.concat(labels,"/")
	assert(actual==string.format("%02d/%s/%s/%d",i,name,league,score),actual)
end
draw(320,568)
assert(list.TextLabel.Text=="Aguardando os perfis...")
players={me,player(20,"Bia",75),player(40,"Caio",210),player(50,"Dani",475)}
tick()
assert(not list:FindFirstChild("TextLabel"),"Aviso de espera ficou na lista")
row(1,"Dani","Campeão",475)
row(2,"Caio","Ouro",210)
row(3,"Bia","Prata",75)
row(4,"Ana","Prata",75)
me.leaderstats["Troféus"].Value=476
tick()
row(1,"Ana","Campeão",476)
table.remove(players,4)
me.leaderstats["Troféus"].Value=74
tick()
row(3,"Ana","Bronze",74)
table.remove(players,2)
tick()
assert(#list:GetChildren()==2)
row(2,"Ana","Bronze",74)
local previous=timer
draw(568,220)
assert(coroutine.resume(previous) and coroutine.status(previous)=="dead")
-- Com o cabeçalho compacto, as duas linhas cabem sem rolar mesmo em 568×220.
assert(Ranking.state().layout.compact and list.CanvasSize.Y.Offset<=list.Size.Y.Offset,"Duas linhas deveriam caber sem rolar")
row(1,"Caio","Ouro",210)
close()
tick()
assert(#gui:GetChildren()==0 and coroutine.status(timer)=="dead")
print("PASS | Ranking local, desempate, ligas, atualização, saída, duas telas e fechamento")

-- Rolagem preservada: o painel não é recriado a cada atualização de perfil.
for i=1,12 do table.insert(players,player(100+i,"Robô "..i,i*20)) end
draw(640,320)
local state=Ranking.state()
assert(state.layout.compact,"Tela baixa deveria usar cabeçalho compacto")
assert(state.layout.rows>=2.5,string.format("Só %.1f linhas visíveis em 640×320",state.layout.rows))
local first=list
local frameOf=list:GetChildren()[3]
list.CanvasPosition=r.Vector2.new(0,90)
Ranking.draw(gui,Ranking.clear) -- atualização de perfil com o mesmo tamanho
assert(list==first and list.CanvasPosition.Y==90,"A rolagem foi perdida na atualização")
players[5].leaderstats["Troféus"].Value=999
tick()
assert(list.CanvasPosition.Y==90,"A rolagem foi perdida ao mudar a classificação")
assert(list:GetChildren()[3]==frameOf,"As linhas deveriam ser atualizadas no lugar")
row(1,players[5].DisplayName,"Campeão",999)
draw(700,340) -- girar ou redimensionar reconstrói mantendo a posição
assert(list~=first and list.CanvasPosition.Y==90)
-- Toque fora da chapa fecha.
outside()
assert(#gui:GetChildren()==0)
-- Telas grandes mantêm o cabeçalho completo.
draw(1920,1080)
assert(not Ranking.state().layout.compact)
Ranking.clear()
-- Texto efetivo ≥12 px em 375×812.
local body,scale=draw(375,812)
local worst=99
for _,o in body:GetDescendants() do
	if o:IsA("TextLabel") then
		worst=math.min(worst,math.min(o.TextSize,o.Size.Y.Offset)*scale)
	end
end
assert(worst>=12,string.format("Texto de %.1f px no ranking em 375×812",worst))
Ranking.clear()
tick()
print(string.format("PASS | Rolagem mantida, linhas no lugar, cabeçalho compacto, toque fora e texto ≥%.1f px",worst))
local profile={trophies=211,campaignWins=3,campaignLosses=1,elo=1140,pvpWins=0,pvpLosses=0}
for _,size in {{677,280},{1452,714}} do
	gui.AbsoluteSize=r.Vector2.new(table.unpack(size))
	local function open(stats)
		Ranking.clear()
		Ranking.draw(gui,Ranking.clear,profile,stats,function() open(not stats) end)
	end
	open(false)
	statsButton()
	local function stat(index) return gui:FindFirstChild("Estatistica"..index,true).Text end
	assert(stat(1)=="Ouro   •   211 troféus" and stat(2)=="3 V  /  1 D    •    75%")
	assert(stat(3)=="Prata   •   1140 pts" and stat(4)=="0 V  /  0 D    •    —")
	statsButton()
	assert(Ranking.state().rows==#players)
	close()
end
print("PASS | Estatísticas da campanha e PvP, zero partidas e ida e volta ao placar em celular e desktop")
