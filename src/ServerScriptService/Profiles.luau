-- Reservas por sessão. As chaves e o formato da v1 continuam válidos.
local DSS=game:GetService("DataStoreService")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local Players=game:GetService("Players")
local C=require(game.ReplicatedStorage.Steel.Config)
local E=require(script.Parent.Economy)
local P={}
-- O placar público recebe apenas valores que já passaram pelo UpdateAsync do perfil.
local studio=Run:IsStudio()
local enabled=game.GameId~=0 and (not studio or C.StudioSave==true)
local name=studio and "SteelScrap_Teste_1" or "SteelScrap_Perfil_1"
local store
local sessions={}
local pending,stopping=0,false
local policy=C.Saving
local LEASE=policy.lease
assert(LEASE>policy.interval+policy.retryWindow+policy.safety,"Reserva de perfil muito curta")
local RETRY={2,3,3,4} -- Espera total de 12 s por uma reserva ainda ativa.

local function transact(key,userId,callback)
	for i=1,3 do
		-- A criação do cliente DataStore também pode falhar. Preservar os dados nesse caso.
		local ok,r=pcall(function()
			if not store then store=DSS:GetDataStore(name) end
			return store:UpdateAsync(key,function(old,info)
				local nextValue=callback(old)
				if nextValue==nil then return nil end
				return nextValue,{userId},info and info:GetMetadata() or {}
			end)
		end)
		if ok then return r,false end -- nil significa que a transformação recusou a gravação.
		warn("Steel Scrap | Falha de persistência, tentativa",i,r)
		if i<3 then task.wait(i*1.5) end
	end
	return nil,true -- erro do serviço, distinto de uma transformação recusada
end

local function compatible(old)
	-- Um perfil estranho, incompleto ou de versão futura nunca vira um saldo inicial.
	if type(old)~="table" or type(old.data)~="table" then return false end
	local d=old.data
	return d.version==1 and type(d.credits)=="number" and type(d.scrap)=="table"
		and type(d.bag)=="table" and type(d.parts)=="table"
end

function P.open(p)
	if stopping or sessions[p] then return end
	if not enabled or p.UserId<=0 then
		local d=E.load()
		d.online=false
		return d
	end
	local id=Http:GenerateGUID(false)
	local key="p"..p.UserId
	pending+=1
	local result,held
	-- Ao trocar de servidor, a sessão antiga pode levar alguns segundos para liberar
	-- a reserva. Esperar um pouco antes de expulsar. Reservas vencidas (LEASE) são tomadas.
	for attempt=1,#RETRY+1 do
		held=false
		result=transact(key,p.UserId,function(old)
			held=false
			if old~=nil then
				if not compatible(old) then return nil end
				if old.lock and old.lock~=id and (type(old.expires)~="number" or old.expires>os.time()) then
					held=true
					return nil
				end
			end
			return {data=E.load(old and old.data),lock=id,expires=os.time()+LEASE}
		end)
		if result or not held or attempt>#RETRY or stopping or p.Parent~=Players then break end
		task.wait(RETRY[attempt])
	end
	pending-=1
	if not result and held and p.Parent~=Players then return end
	if not result or result.lock~=id then
		if p.Parent==Players then p:Kick("Perfil indisponível ou ainda aberto. Tente entrar novamente em alguns instantes.") end
		return
	end
	sessions[p]={key=key,id=id,expires=result.expires,nextSave=os.clock()+policy.interval}
	if stopping or p.Parent~=Players then
		-- PlayerRemoving ou o encerramento pode ter ocorrido durante o UpdateAsync.
		P.save(p,result.data,true)
		return
	end
	local d=E.load(result.data)
	d.online=true
	return d
end

local function disconnect(p,s,message)
	if s.blocked then return end
	s.blocked=true
	if p.Parent==Players then p:Kick(message) end
end

local function timedOut(s)
	return os.time()>=s.expires-policy.safety or (s.deadline and os.clock()>=s.deadline)
end
local unavailable="Não foi possível salvar. Reconecte-se em alguns instantes. O progresso recente pode não ter sido salvo."

-- O agendador também fiscaliza uma requisição que ainda não respondeu.
function P.tick(p,d,status)
	local s=sessions[p]
	if not s or s.final or s.blocked or stopping then return end
	if timedOut(s) then
		disconnect(p,s,unavailable)
	elseif not s.writing and os.clock()>=s.nextSave then
		task.spawn(P.save,p,d,false,status)
	end
end

function P.save(p,d,close,status)
	local s=sessions[p]
	if not s or s.final or (s.blocked and not close) then return end
	-- Se o salvamento periódico ainda está esperando, ele fará a última gravação
	-- ao terminar. Capturar aqui impede que ajustes posteriores alterem a saída.
	if close then s.final=E.load(d) end
	if s.writing then
		-- Uma compra ainda precisa de confirmação própria. Não confirmar o recibo
		-- enquanto a versão que o contém não foi gravada.
		if not close then s.dirty=true end
		return
	end
	s.writing=true
	pending+=1
	local result,final,transient
	local started=os.clock()
	repeat
		final=s.final
		s.dirty=false
		local snapshot=final or E.load(d)
		result,transient=transact(s.key,p.UserId,function(old)
			if not compatible(old) then return nil end
			-- Se a resposta se perdeu após confirmar a saída, a repetição é inócua.
			if final and not old.lock and old.closedBy==s.id then return old end
			if old.lock~=s.id then return nil end
			if final then return {data=snapshot,closedBy=s.id} end
			return {data=snapshot,lock=s.id,expires=os.time()+LEASE}
		end)
		-- Unir as alterações feitas durante a espera. Em caso de erro, o
		-- agendador aplica o intervalo de recuperação, salvo no fechamento.
	until final or (not s.final and (not result or not s.dirty or s.blocked))
	if result and P.confirmed then task.defer(P.confirmed,p.UserId,result.data) end
	if final then sessions[p]=nil end
	s.writing=false
	pending-=1
	if not result then warn("Steel Scrap | Gravação não confirmada",s.key) end
	if final or s.blocked or stopping then return result~=nil end
	if result then
		s.expires=result.expires
		s.nextSave=os.clock()+policy.interval
		local recovered=s.deadline~=nil
		s.deadline=nil
		if recovered and status then status(p,false) end
	elseif not transient then
		disconnect(p,s,"A sessão do perfil mudou. Entre novamente para proteger seu progresso.")
	else
		local first=s.deadline==nil
		s.deadline=s.deadline or started+policy.retryWindow
		s.nextSave=os.clock()+policy.retryInterval
		if timedOut(s) then
			disconnect(p,s,unavailable)
		elseif first and status then
			status(p,true)
		end
	end
	return result~=nil
end

function P.flush()
	stopping=true
	local endAt=os.clock()+26
	while pending>0 and os.clock()<endAt do task.wait(.1) end
	if pending>0 then warn("Steel Scrap | Operações pendentes ao encerrar",pending) end
	return pending==0
end
return P
