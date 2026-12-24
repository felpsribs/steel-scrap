-- Geometria comum ao servidor e à previsão. Coordenadas locais no plano XZ.
local C=require(game.ReplicatedStorage.Steel.Config)
local R=C.Ring
local Ring={}
local V=Vector3.new
local diagonal=math.sqrt(2)*R.limit

function Ring.origin(side)
	return V(side==1 and -R.spawn or R.spawn,0,0)
end

function Ring.clamp(p)
	local x,z=math.clamp(p.X,-R.limit,R.limit),math.clamp(p.Z,-R.limit,R.limit)
	local excess=(math.abs(x)+math.abs(z)-diagonal)*.5
	if excess>0 then
		x-=math.sign(x)*excess
		z-=math.sign(z)*excess
	end
	return V(x,0,z)
end

function Ring.intent(x,z)
	if type(x)~="number" or type(z)~="number" or not (math.abs(x)<=1 and math.abs(z)<=1) then return end
	local v=V(x,0,z)
	return v.Magnitude>1 and v.Unit or v
end

-- slow é o fator do núcleo criogênico (nil ou false sem efeito).
function Ring.speed(stats,action,slow)
	local scale=action=="Block" and R.guardSpeed or (C.Moves[action] and C.Moves[action].contact and R.punchSpeed or 1)
	if action=="Broken" or action=="Exhausted" or action=="Stunned" then scale=.1 end
	if action=="Dodge" then scale=.22 end
	return stats.speed*R.speed*scale*(slow or 1)
end

-- Distância integrada da esquiva e do pequeno avanço do soco. Usada
-- tanto no relógio do servidor quanto na interpolação local.
function Ring.burst(f,t0,t1)
	if not f.burst then return Vector3.zero end
	local length=f.action=="Dodge" and R.dashTime or math.max(.01,(f.motion-f.start)*.5)
	local x=math.clamp((t0-f.start)/length,0,1)
	local y=math.clamp((t1-f.start)/length,0,1)
	-- Arranque curto e desaceleração contínua nas duas pontas da passada.
	local function curve(u)
		-- O primeiro quinto do percurso já acontece nos primeiros ~45 ms.
		local v=1-u
		return 1-v*v*v*(1+1.65*u)
	end
	return f.burst*(curve(y)-curve(x))
end

-- Cada lutador conserva seu lado do plano de contato. Não se empurra um rival
-- só por andar contra ele. O deslizamento tangencial continua livre.
function Ring.walk(p,rival,delta)
	local diff=rival-p
	local gap=diff.Magnitude
	if gap<.001 then return p end
	local normal=diff/gap
	local v=Ring.clamp(p+delta)-p
	local excess=v:Dot(normal)-math.max(0,(gap-R.separation)*.5)
	if excess>0 then
		v-=normal*excess
		local nextPos=Ring.clamp(p+v)
		if (nextPos-rival).Magnitude<math.min(R.separation,gap)-.001 then return p end
		return nextPos
	end
	return p+v
end

function Ring.inReach(origin,aim,target,rule)
	local v=target-origin
	local d=v.Magnitude
	return d>0 and d<=rule.reach and aim:Dot(v)>=d*math.cos(math.rad(rule.cone))
end
return Ring
