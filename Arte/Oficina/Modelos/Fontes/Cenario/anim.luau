-- Oficina viva: funcao pura do tempo. So move malhas locais; nada replica.
local H=game:GetService("HttpService") local src=game:GetService("ServerStorage").Pacote
local V0,Mv=workspace.Validacao,workspace.Moveis
local F,V=CFrame.new,Vector3.new local at=F(600,300,0) local rad,sin,cos=math.rad,math.sin,math.cos
local A=function(x,y,z) return CFrame.Angles(rad(x or 0),rad(y or 0),rad(z or 0)) end
local parts,cfs={},{}
local function rig(name,file)
	local m=V0[name] local d=H:JSONDecode(src[file..".json"]["1"].Value) local order={} local seen={}
	local function add(b) if seen[b] then return end local p=d.bones[b].parent if p then add(p) end seen[b]=true table.insert(order,b) end
	for b in d.bones do add(b) end
	local r={base=m:GetAttribute("Base"),order=order,b=d.bones,list={},T={}}
	for _,b in order do local p=F(unpack(d.bones[b].p)) r.b[b].a,r.b[b].i=p,p:Inverse() end
	for _,p in m:GetChildren() do table.insert(r.list,{p,p:GetAttribute("Osso"),F(p:GetAttribute("Centro"))}) end
	return r
end
local function apply(r,ang,base)
	base=base or r.base
	for _,b in r.order do local o=r.b[b] local a=ang[b] local t=a and o.a*a*o.i or CFrame.identity r.T[b]=o.parent and r.T[o.parent]*t or t end
	for _,q in r.list do table.insert(parts,q[1]) table.insert(cfs,base*r.T[q[2]]*q[3]) end
end
local ease=function(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
local pulse=function(t,p,a,b,c,d) t=t%p return ease((t-a)/(b-a))-ease((t-c)/(d-c)) end -- sobe a..b, desce c..d
local L,Rr,Bn,Ax=rig("braco","braco"),rig("braco2","braco"),rig("bancada","bancada"),rig("auxiliar","auxiliar")
local function set(name) local o={} for _,m in Mv:GetChildren() do if m.Name==name then local g={} for _,p in m:GetChildren() do table.insert(g,{p,p.CFrame}) end table.insert(o,g) end end return o end
local ring,head=set("anelteto"),set("cabecote") local tools={} for i=1,3 do for _,g in set("ferr"..i) do table.insert(tools,g) end end
local rc=at*F(0,16,-3) local function off(g,C) for _,q in g do table.insert(parts,q[1]) table.insert(cfs,C*q[2]) end end
local path={V(12.5,0,10),V(9,0,19.5),V(-11,0,19.5),V(-19,0,14.5)}
local function along(u) local seg=math.min(math.floor(u*3),2) local f=u*3-seg local a,b=path[seg+1],path[seg+2] return a:Lerp(b,f),(b-a).Unit end
local function step(t)
	table.clear(parts) table.clear(cfs)
	for i,r in {L,Rr} do local tt=t+(i-1)*8 local w=pulse(tt,16,1,4,9,12) local g=pulse(tt,16,4,4.8,8,8.8) local s=i==1 and 1 or -1
		apply(r,{Turret=A(0,s*(34*(1-w)+2*sin(tt*.7))),LowerArm=A(-12+18*w),Elbow=A(10-16*w),Forearm=A(6-8*w),Wrist=A(-6+8*w),GripperPalm=A(0,0,0),GripperFinger_L=A(-14*g+4),GripperFinger_R=A(14*g-4)}) end
	local s=pulse(t,11,1,2.4,8,9.5) apply(Bn,{ArmBase=A(0,26*(1-s)+s*3*sin(t*2.2)),ArmShoulder=A(6*s),ArmElbow=A(-4*s),ArmWrist=A(-3*s+1.5*s*sin(t*5))})
	local solda=s>.95 and (t*1.7)%1<.6
	local c=(t%36)/36 local go=c<.5 local u=ease(math.clamp((go and c or c-.5)/.34,0,1)) local p,d=along(go and u or 1-u) if not go then d=-d end
	local parado=u>=1 local yaw=math.atan2(d.X,d.Z) local roll=p.Magnitude*0
	local w=parado and .5+.5*sin(t*3) or 0
	apply(Ax,{Torso=A(0,parado and 14*sin(t*.9) or 0),Head=A(parado and 8 or 0,10*sin(t*.8)),ArmUpper_L=A(-30-34*w),ArmLower_L=A(-28),ArmUpper_R=A(-34),ArmLower_R=A(-40+18*w)},at*F(p)*CFrame.Angles(0,yaw,0))
	local spin=rc*CFrame.Angles(0,rad(22*sin(t*.16)),0)*rc:Inverse() for _,g in ring do off(g,spin) end
	for i,g in tools do off(g,F(0,1.3*sin(t*.55+i*.79)*sin(t*.21+i),0)*spin) end
	local z=2.7*sin(t*.9) for _,g in head do off(g,F(0,.22*sin(t*7.2),z)) end
	workspace:BulkMoveTo(parts,cfs,Enum.BulkMoveMode.FireCFrameChanged)
	return solda
end
