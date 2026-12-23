-- Filtro, confirmação, recibos e migração sem acessar contas ou fazer compras.
local fs,r,luau=require("@lune/fs"),require("@lune/roblox"),require("@lune/luau")
local function load(path,env)
	return luau.load(fs.readFile("src/"..path..".luau"),{environment=env or r,debugName=path})()
end
local C=load("ReplicatedStorage/Steel/Config")
local N=load("ServerScriptService/Names")
local E=load("ServerScriptService/Economy",{game={ReplicatedStorage={Steel={Config="Config"}}},require=function() return C end})
local d=E.load({version=1,credits=871,name=3,firsts={true},elo=1473})
local function ok() return true end
local function identity(t) return t end
local function mask() return "####" end
local function failure() error("Serviço indisponível") end
assert(C.fighter(d).name=="Trovão #07" and not d.savedName and d.renames==0)
assert(not E.act(d,"Customize","name",2))
for _,name in {"","    ","a","A#B","A\nB",string.rep("Z",21),string.char(255),1,{}} do
	assert(not N.change(d,name,identity,ok))
end
assert(not N.change(d,"Livre",mask,ok) and not N.change(d,"Livre",failure,ok))
assert(not N.change(d,"Livre",identity,function()return false end) and not d.savedName)
assert(N.change(d,"  Falcão  ",identity,ok) and C.fighter(d).name=="Falcão #07")
assert(not N.change(d,"Outro",identity,ok))
d=E.load(d)
assert(d.version==1 and d.credits==871 and d.elo==1473 and d.firsts[1])
assert(not N.restore(d,failure) and not N.restore(d,mask) and C.fighter(d).name=="Trovão #07")
assert(d.savedName=="Falcão" and N.restore(d,identity) and C.fighter(d).name=="Falcão #07")
assert(not N.receipt(d,"teste",ok) and d.renames==0)
d.online=true
assert(not N.receipt(d,"teste",function()return nil end))
assert(N.receipt(d,"teste",ok) and d.renames==1)
assert(not N.change(d,"Novo",failure,ok) and not N.change(d,"Novo",mask,ok))
assert(not N.change(d,"Falcão",identity,ok) and d.renames==1)
assert(N.change(d,"Novo",identity,ok) and d.renames==0)
d=E.load(d)
d.online=true
assert(N.receipt(d,"teste",ok) and d.renames==0 and d.savedName=="Novo")
assert(N.receipt(d,"outra",ok) and d.renames==1)
print("PASS | Escolha gratuita, recusa, indisponibilidade, reentrada, persistência v1 e repetição do recibo")
local build={paint=3,pose=2,robot="Rebite",decal=2,number=0,models=table.clone(d.models),parts=table.clone(d.parts),robotName="Injetado",credits=8}
build.models.RightArm="Broca"
assert(not E.act(d,"ApplyBuild",build) and d.paint==1 and d.number==7)
d.forged.RightArm.Broca=true
build.parts.Head=2
assert(not E.act(d,"ApplyBuild",build) and d.models.RightArm=="Base")
d.bag.Head[2]=1
assert(E.act(d,"ApplyBuild",build) and d.paint==3 and d.pose==2 and d.number==0 and d.models.RightArm=="Broca")
assert(d.credits==871 and d.savedName=="Novo" and not d.robotName)
build.number=100
assert(not E.act(d,"ApplyBuild",build))
build.number=99
assert(E.act(d,"ApplyBuild",build) and d.number==99)
print("PASS | Montagem atômica, posse por lado e qualidade, proteção do nome e do saldo")
