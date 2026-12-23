-- Roda o módulo real com dois pontos de vista, sem conta ou serviços externos.
local r,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local place=r.deserializePlace(fs.readFile("Steel Scrap.rbxl"))
local arena=place.Workspace.SteelWorld.Arena
local env=table.clone(r)
local now=120
env.workspace={GetServerTimeNow=function() return now end,FindFirstChild=function(_,n) return place.Workspace:FindFirstChild(n) end}
env.game={GetService=function(_,n)
	if n=="UserInputService" then return {TouchEnabled=false} end
	if n=="Debris" then return {AddItem=function(_,o) o:Destroy() end} end
	return place:GetService(n)
end}
r.implementMethod("Sound","Play",function() end)
r.implementMethod("ParticleEmitter","Emit",function() end)
local presentation=luau.load(place.StarterPlayer.StarterPlayerScripts.Torcida.Source,{environment=env})()
-- Cada notificação remota entrega ao cliente uma nova tabela.
local function send(state)
	local copy=table.clone(state)
	copy.a,copy.b=table.clone(state.a),table.clone(state.b)
	presentation.receive(copy)
end
local boards={}
for _,o in arena:GetDescendants() do
	if o:IsA("BasePart") then o.Position=o.CFrame.Position end
	if o.Name=="Transmissao" then table.insert(boards,o) end
end
assert(#boards==9)
for _,side in {1,2} do
	local a={name="Quina",stats={hp=120}}
	local b={name="Eclipse",stats={hp=200}}
	presentation.receive({kind="Start",a=a,b=b,side=side,pvp=true})
	local state={kind="State",a={hp=120,wins=0},b={hp=200,wins=0},phase="Count",round=1,untilTime=now+3}
	send(state)
	for _,g in boards do
		assert(g.Azul.Text==(side==1 and a.name or b.name) and g.Vermelho.Text==(side==1 and b.name or a.name))
		assert(g.Tempo.Text=="03" and g.Rodape.Text=="PREPARAR")
	end
	state.phase,state.untilTime="Fight",now+45
	send(state)
	state.a.hp=60
	state.effects={{result="Hit",heavy=true,damage=60}}
	send(state)
	now+=3
	presentation.tick(os.clock()+now,side==2)
	for _,g in boards do
		assert(g.Tempo.Text=="42")
		local bar=side==1 and g.AzulPV or g.VermelhoPV
		assert(math.abs(bar.Size.X.Scale-.14)<.001)
	end
	state.phase,state.movie,state.untilTime="Ultimate",2,now+10.2
	send(state)
	for _,g in boards do assert(g.Titulo.Text=="SUPREMA!" and g.Rodape.Text==b.name) end
	state.phase,state.winner,state.b.wins,state.a.hp="End",2,3,0
	state.movie,state.decision=nil,"K.O.!"
	send(state)
	for _,g in boards do assert(g.Titulo.Text=="K.O.!" and g.Rodape.Text==(side==2 and "AZUL VENCEU" or "VERMELHO VENCEU")) end
	presentation.receive({kind="Result",score=side==1 and "0 × 3" or "3 × 0",won=side==2})
	for _,g in boards do assert(g.Rodape.Text==(side==2 and "VITÓRIA AZUL" or "VITÓRIA VERMELHA")) end
	presentation.receive({kind="Exit"})
	for _,g in boards do assert(g.Azul.Text=="STEEL" and g.Tempo.Text=="X1") end
end
print("PASS | Nove telas, dois clientes simulados, nomes, PV, cronômetro, vencedor e limpeza")


