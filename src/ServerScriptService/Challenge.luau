-- Relógio autoritativo. O cliente informa somente id, volta e ação.
local m=require(game.ReplicatedStorage.Steel.Config).Mining
local Q={}
local serial=0
function Q.compensation(rtt)
	if type(rtt)~="number" or rtt~=rtt or rtt==math.huge then return 0 end
	return math.clamp(rtt*.5,0,m.maxCompensation)
end
function Q.new(rng,tool,now,rtt)
	serial+=1
	local targets={}
	local d={id=serial,start=now+m.lead,period=tool.time,offset=rng:NextNumber(0,360),
		window=tool.window,targets=targets,duration=m.lead+tool.time*tool.rounds+m.settle}
	for i=1,tool.rounds do
		local t=rng:NextNumber(.36,.76)
		if i>1 and math.abs(t-targets[i-1])<.145 then
			local last=targets[i-1]
			t=last<.56 and rng:NextNumber(last+.145,.76) or rng:NextNumber(.36,last-.145)
		end
		targets[i]=t
	end
	return {info=d,step=1,delay=Q.compensation(rtt)}
end

-- Não replicar a sequência completa. Cada acerto libera a faixa seguinte.
function Q.public(q)
	local d=q.info
	return {id=d.id,start=d.start,period=d.period,offset=d.offset,window=d.window,
		rounds=#d.targets,target=d.targets[1]}
end
local function center(q)
	local d=q.info
	return d.start+(q.delay or 0)+(q.step-1+d.targets[q.step])*d.period
end
function Q.expire(q,now)
	if q.hit==nil and now>center(q)+q.info.window*.5 then q.hit=false end
end
function Q.input(q,id,step,action,now)
	local d=q.info
	if q.hit~=nil or id~=d.id or step~=q.step or action~="Strike" then return false end
	local errorTime=now-center(q)
	if errorTime< -d.window*.5 or errorTime>d.window*.5 then
		q.hit=false
		return false
	end
	if step==#d.targets then q.hit=true else q.step+=1 end
	return true
end
return Q
