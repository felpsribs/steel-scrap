-- A vitrine compara dois perfis recebidos do servidor. Uma repetição de Sync,
-- uma compra negada ou uma simples troca de equipamento não libera uma cena.
local Steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(Steel:WaitForChild("Config"))
local Robot=require(Steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local fx,F,L=W.fx,W.frame,W.label
local S,P=UDim2.fromScale,UDim2.fromOffset
local Gui=game:GetService("GuiService")
local mid=Vector2.new(.5,.5)
local E={}
local active,previous
function E.detect(before,after)
	if not before or not after or before.demo~=after.demo or before.gen~=after.gen or before.robot~=after.robot then return end
	if C.tier(after)>C.tier(before) then
		local level=C.tier(after)
		return {level=level,name=C.Tools[level].name,tag="PÁ EQUIPADA",color=W.hot}
	end
	for _,slot in C.Slots do
		local k=slot.key
		local owned=before.forged and before.forged[k]
		if owned then
			for id,yes in (after.forged and after.forged[k] or {}) do
				if yes and not owned[id] and C.Models[id] then
					return {key=k,model=id,name=C.Models[id].name,tag=slot.name,color=W.ice}
				end
			end
		end
		local prev=before.bag and before.bag[k]
		local nextBag=after.bag and after.bag[k]
		if prev and nextBag then
			for i,r in C.Rarities do
				if (prev[i] or 0)==0 and (nextBag[i] or 0)>0 then
					return {key=k,tier=i,name=slot.name,tag=r.name,color=r.color}
				end
			end
		end
	end
end
local function release()
	if active and Gui.SelectedObject==active then
		Gui.SelectedObject=previous and previous.Parent and previous or nil
	end
	active,previous=nil,nil
end
function E.clear()
	if active then
		local root=active
		release()
		root:Destroy()
	end
end
local function model(parent,reward,d)
	if not reward.key then
		local icon=W.tool(parent,reward.level,146,60,188)
		return function(t) icon.Rotation=22*(1-t)^2 end
	end
	local spec=C.fighter(d).spec
	if reward.model then spec.models[reward.key]=reward.model end
	if reward.tier then spec.parts[reward.key]=reward.tier end
	local viewport=W.make("ViewportFrame",parent,{Name="Peça entregue",BackgroundTransparency=1,
		Position=P(115,45),Size=P(250,210),Ambient=Color3.fromRGB(173,183,202),
		LightColor=Color3.fromRGB(255,240,212),LightDirection=Vector3.new(-.53,-.8,.82)})
	local _,radius=Robot.piece(W.make("WorldModel",viewport),spec,reward.key)
	local cam=W.make("Camera",viewport,{FieldOfView=35})
	viewport.CurrentCamera=cam
	return function(t)
		local a=(.63+3.75*(1-t)^3)*(reward.key:find("Left") and -1 or 1)
		local dist=radius*(3.45+4.2*(1-t)^6)
		cam.CFrame=CFrame.lookAt(Vector3.new(math.sin(a),.19,-math.cos(a))*dist,Vector3.zero)
	end
end
function E.show(ui,reward,d)
	E.clear()
	if not fx.motion() then return end
	local cover=W.hit(ui,E.clear)
	active=cover
	previous=Gui.SelectedObject
	cover.Name,cover.Selectable,cover.ZIndex="Entrega",previous~=nil,17
	if previous then Gui.SelectedObject=cover end
	cover.BackgroundColor3,cover.BackgroundTransparency=W.deep,.26
	local body=F(cover,0,0,480,356)
	body.Position,body.AnchorPoint=S(.5,.5),mid
	local scale=W.make("UIScale",body)
	local col=reward.color
	local rare=(reward.tier or reward.level or 0)>=4
	local rays=fx.sprite(body,"rays",P(240,153),P(440,440),col,.48,0)
	fx.scope(F(body,119,32,242,242),235,col)
	local art = F(body,0,0,480,356)
	local rotate=model(art,reward,d)
	local counter=F(body,35,348,410,3,col)
	local title=F(body,35,261,410,84,W.ink,6)
	W.plate(title,col)
	L(title,reward.name,14,3,382,44,33,W.paper,W.black,true)
	L(title,reward.level and ("NÍVEL "..reward.level.."   /   "..reward.tag) or (reward.tag.."   •   Disponível na Montagem"),
		14,46,382,30,19,col,W.code,true)
	local top=L(body,reward.level and "MELHORIA" or "PEÇA FABRICADA",0,1,480,46,39,col,W.title,true)
	top.TextStrokeTransparency=.16
	local case=W.icon(body,"Crate",147,61,186)
	local lock=fx.sprite(body,"cog",P(240,151),P(233,233),col,.18,0)
	local split,second=false,false
	local duration=rare and 2.45 or 1.95
	fx.run(cover,duration,function(t,time,done)
		if done then if active==cover then release() end return end
		local reveal=math.clamp((time-.32)/.62,0,1)
		local fade=math.clamp((t-.9)*10,0,1)
		local size=ui.AbsoluteSize
		scale.Scale=math.min(1.42,(size.X-12)/480,(size.Y-8)/356)*(1-.2*fade)
		cover.BackgroundTransparency=.26+.74*fade
		counter.Size=P((1-t)*410,3)
		case.Visible,lock.Visible=reveal==0,reveal==0
		case.Rotation=math.sin(time*63)*time*14
		lock.Rotation=time*320
		art.Visible,title.Visible=reveal>0,reveal>.13
		rays.Rotation=28*time+80*reveal
		rays.ImageTransparency=.49+.11*math.sin(time*6)
		if reveal==0 then return end
		rotate(reveal)
		title.Position=P(35,261+math.max(0,1-reveal*2)^3*61)
		if not split then
			split=true
			fx.weld(body,P(240,153),col,rare and 2.15 or 1.5)
		end
		if rare and reveal>.88 and not second then
			second=true
			fx.weld(body,P(57,284),col,1)
			fx.weld(body,P(423,284),col,1)
			fx.glint(title,col)
		end
	end)
	art.Visible,title.Visible=false,false
	scale.Scale=math.min(1.42,(ui.AbsoluteSize.X-12)/480,(ui.AbsoluteSize.Y-8)/356)
end
return E
