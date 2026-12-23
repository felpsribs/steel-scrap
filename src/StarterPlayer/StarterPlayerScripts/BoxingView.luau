-- O eixo vem da posição dos dois pés no ringue. Cada cliente usa o próprio
-- ombro na luta e a mesma montagem, pelo relógio do servidor, na suprema.
local View={}
local V=Vector3.new
local function ease(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end

-- Pausa apenas o intervalo que de fato caiu entre dois quadros. A pose
-- recupera o atraso suavemente, sem pular o recuo em telas de 30 Hz.
function View.clock(s,t)
	local hit=s.freezeAt
	if not hit then return t end
	local dt=math.max(0,t-hit)
	local pause=s.pause
	local recover=ease((dt-pause)/(.09+pause*1.55))
	if recover>=1 then s.freezeAt=nil return t end
	return t-math.min(dt,pause)*(1-recover)
end

function View.shot(s,center,size,dt,elapsed,victory)
	local data=s.state
	if victory then
		-- Corte após a queda. Deixa o adversário fora do eixo da lente
		-- mesmo quando os dois terminam de pé na decisão por pontos.
		local winner=data.winner
		local base=center+s.pos[winner]
		local front=(s.pos[3-winner]-s.pos[winner]).Unit
		local side=front:Cross(Vector3.yAxis)
		local arc=s.reduced and .5 or ease(victory/.84)
		local angle=(data.a.hp>0 and data.b.hp>0 and 1.05 or .7)-.31*arc
		local radius=math.max(12.6-1.1*arc,9/math.max(.35,size.X/math.max(1,size.Y)))
		local eye=base+(front*math.cos(angle)+side*math.sin(angle))*radius+V(0,3.8-arc,0)
		local focus=base+V(0,4.9+arc*.62,0)
		return CFrame.lookAt(eye,focus),focus,57
	end
	local a=center+s.pos[s.side]
	local b=center+s.pos[3-s.side]
	local gap=(b-a).Magnitude
	local dir=(b-a).Unit
	local aspect=size.X/math.max(1,size.Y)
	local narrow=math.clamp(1.22-aspect,0,.85)
	local axis=s.viewAxis
	if not axis or axis:Dot(dir)<.4 then axis=dir end
	axis=axis:Lerp(dir,1-math.exp(-23*dt)).Unit
	s.viewAxis=axis
	local right=axis:Cross(Vector3.yAxis)
	local far=ease((gap-5.6)/11)
	local eye=a-axis*(9.8+far*1.4+narrow*6)+right*(9.5-far*1.3-narrow*3)+V(0,9.6+far*.5+narrow*3,0)
	local focus=a:Lerp(b,.48+.20*far)+V(0,3.88+.56*far,0)
	local fov=61+13*narrow
	if data.phase=="Count" and s.presenting and not s.reduced then
		-- Plano aberto de ambos os cantos que termina exatamente no ombro.
		local blend=ease((elapsed-.09)/1.83)
		local wide=center-axis*(9+17*narrow)+right*(22-13*narrow)+V(0,14.4,0)
		eye=wide:Lerp(eye,blend)+right*(2.2*math.sin(blend*math.pi))
		focus=(center+V(0,4,0)):Lerp(focus,blend)
		fov+=(1-blend)*(6+8*narrow)
	end
	-- Filtra o deslocamento do corpo no avanço e no recuo. A mira dos
	-- lutadores continua sendo a direção real calculada no ringue.
	if data.phase=="Fight" and s.eye and (s.eye-eye).Magnitude<6 then
		eye=s.eye:Lerp(eye,1-math.exp(-dt*24))
		focus=s.focus:Lerp(focus,1-math.exp(-dt*32))
	end
	s.eye,s.focus=eye,focus
	local view=CFrame.lookAt(eye,focus)
	if data.phase=="Ultimate" then
		if s.reduced then return view,focus,fov end
		local p=center+s.pos[data.movie]
		local q=center+s.pos[3-data.movie]
		local front=(q-p).Unit
		local side=front:Cross(Vector3.yAxis)
		local mid=(p+q)*.5
		local t=elapsed
		local roll
		if t<1.4 then
			eye=mid+side*(12-t*2)+V(0,4.2,0)-front*2
			focus=mid+V(0,5,0)
			fov,roll=54,-.14
		elseif t<3.4 then
			eye=p-front*(6.7-t*.63)+side*4.8+V(0,7.5,0)
			focus=q+V(0,5.45,0)
			fov,roll=58,.11
		elseif t<6.5 then
			eye=mid-side*(10.25-.55*(t-3.4))+front*(t-5)*2+V(0,5.3,0)
			focus=mid+V(0,5.6,0)
			fov,roll=53,.13*math.sin(t*2)
		elseif t<8.8 then
			-- Rosto do atacante visto pelo rival antes do último cruzado.
			eye=p+front*(4.6-ease((t-6.5)/2)*1.12)+side*.65+V(0,6.68,0)
			focus=p+V(0,7.12,0)
			fov,roll=48,-.18+(t-6.5)*.13
		else
			eye=mid+side*(12+ease(t-9)*3)-front*4+V(0,2.3,0)
			focus=mid+V(0,4.8,0)
			fov,roll=54,-.21
		end
		return CFrame.lookAt(eye,focus)*CFrame.Angles(0,0,roll),focus,fov+narrow*28
	elseif data.phase=="End" and (data.a.hp<=0 or data.b.hp<=0) then
		local mine=s.side==1 and data.a or data.b
		local i=mine.hp<=0 and s.side or 3-s.side
		local back=(s.pos[i]-s.pos[3-i]).Unit
		local point=center+s.pos[i]+back*1.38+V(0,1,0)
		local up=CFrame.Angles(0,(s.reduced and 0 or elapsed*.078)-.46,0):VectorToWorldSpace(back)
		local high=point+V(0,12.65-.13*math.min(elapsed,10),0)-up*1.45
		local k=ease((elapsed-.34)/.82)
		local down=i==1 and data.a or data.b
		if down.rising then
			local rise=down.rising-down.start
			k*=1-ease((elapsed-rise)/math.max(.1,down.finish-down.start))
		end
		view=view:Lerp(CFrame.lookAt(high,point,up),k)
		focus=focus:Lerp(point,k)
		-- A câmera permanece abaixo dos projetores, inclusive nos cantos.
		fov+=k*(4+12*narrow)
	end
	return view,focus,fov
end

function View.flurry(t)
	if t<1.4 then return "Special",.6+.4*t/1.4 end
	if t<6.5 then
		local beat=(t-1.4)/.205
		return math.floor(beat)%2==0 and "Left" or "Right",beat%1,math.floor(beat+.5)
	end
	if t<8.8 then return "Block",.5 end
	return "Right",.5*ease((t-8.8)/1.4)
end
return View
