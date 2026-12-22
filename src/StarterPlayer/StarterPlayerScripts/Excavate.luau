-- Mostrador feito com elementos nativos. Um único cursor por quadro.
-- A duração e o ângulo são derivados do relógio do servidor, inclusive após queda de FPS.
local Input=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local Actions=game:GetService("ContextActionService")
local W=require(script.Parent:WaitForChild("Widgets"))
local Q={}
local current
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local dark,face,white,muted=rgb(10,15,23),rgb(25,35,47),rgb(246,247,235),rgb(140,160,168)
local coral,rose,cyan,good=rgb(255,64,96),rgb(255,166,161),rgb(65,229,255),rgb(98,255,189)
local function ring(root,x,y,diameter,thick,tint,alpha)
	local f=W.frame(root,x-diameter*.5,y-diameter*.5,diameter,diameter,face,999)
	f.BackgroundTransparency=1
	W.make("UIStroke",f,{Thickness=thick,Color=tint,Transparency=alpha or 0})
	return f
end
local function place(obj,a,r)
	local t=math.rad(a)
	obj.Position=UDim2.fromOffset(130+math.sin(t)*r,131-math.cos(t)*r)
	obj.Rotation=a
end
local function mark(root,w,h,c,r)
	local f=W.frame(root,0,0,w,h,c,r)
	f.AnchorPoint=Vector2.new(.5,.5)
	return f
end
function Q.close(id)
	local q=current
	if not q or id and q.id~=id then return false end
	current=nil
	q.input:Disconnect()
	q.device:Disconnect()
	q.frame:Disconnect()
	q.resized:Disconnect()
	Actions:UnbindAction("SteelStrike")
	q.panel:Destroy()
	return true
end

function Q.feedback(id,step,ok,nextTarget)
	local q=current
	if not q or q.id~=id or q.failed then return end
	if ok then
		if not q.pips[step] then return end
		if nextTarget and q.pips[step+1] then q.targets[step+1]=nextTarget end
		q.pips[step].BackgroundColor3=good
		q.flash=workspace:GetServerTimeNow()+.17
		q.title.Text="ACERTO"
		q.title.TextColor3=good
	else
		q.failed=true
		q.title.Text="ERROU"
		q.title.TextColor3=coral
		q.key.Text="FALHOU"
		q.button.BackgroundColor3=rose
		q.cursor.BackgroundColor3=coral
		q.pips[q.step].BackgroundColor3=coral
	end
end

function Q.show(ui,d,send)
	Q.close()
	local panel=W.frame(ui,0,0,260,264)
	panel.Name,panel.ZIndex="Relógio",8
	panel.Position,panel.AnchorPoint=UDim2.fromScale(.5,.5),Vector2.new(.5,.5)
	local q={panel=panel,id=d.id,pips={},targets={d.target},step=1,sent=0,flash=0}
	current=q
	local function size()
		return math.clamp(math.min((ui.AbsoluteSize.Y-6)/264,(ui.AbsoluteSize.X-16)/260),.68,1.12)
	end
	local scale=W.make("UIScale",panel,{Scale=size()})
	q.resized=ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() scale.Scale=size() end)
	local plate=W.frame(panel,17,18,226,226,dark,999)
	plate.BackgroundTransparency=.22
	ring(panel,130,131,217,10,dark,.18)
	ring(panel,130,131,204,5,white,.03)
	ring(panel,130,131,157,1,muted,.56)
	for i=0,47 do
		local major=i%4==0
		local tick=mark(panel,major and 3 or 1.5,major and 9 or 4,major and white or muted)
		place(tick,i*7.5,90)
	end
	-- Duas bordas luminosas e juntas sobrepostas para manter o arco contínuo.
	local span=d.window/d.period*360
	local arc={}
	for i=1,32 do
		local width=span*math.pi/180*102/32+1.15
		local seg=mark(panel,width,17,coral)
		local edge=mark(panel,width+.33,2.4,rose)
		arc[i]={seg,edge}
	end
	local caps={mark(panel,3.2,26,white,2),mark(panel,3.2,26,white,2)}
	local function target(i)
		local a=d.offset+q.targets[i]*360
		for j,pair in ipairs(arc) do
			local angle=a+((j-.5)/#arc-.5)*span
			place(pair[1],angle,102)
			place(pair[2],angle,109)
		end
		place(caps[1],a-span*.5,102)
		place(caps[2],a+span*.5,102)
	end
	target(1)
	local title=W.label(panel,"ACERTE O ARCO",50,68,160,21,14,white,W.code,true)
	q.title=title
	local counter=W.label(panel,"",70,89,120,18,13,cyan,W.code,true)
	W.frame(panel,68,112,124,49,rgb(100,125,139),9)
	q.button=W.frame(panel,68,108,124,48,white,9)
	q.key=W.label(q.button,"",5,2,114,44,21,dark,W.bold,true)
	q.key.Name="ComandoEscavacao"
	local hint=W.label(panel,"",52,165,156,17,12,white,W.code,true)
	local count=d.rounds
	local function device(kind)
		if q.failed or current~=q then return end
		local pad=kind.Name:match("^Gamepad")
		local touch=kind==Enum.UserInputType.Touch
		q.key.Text=pad and "A" or touch and "TOQUE" or "ESPAÇO"
		if q.sent<count then
			hint.Text=pad and "NO CONTROLE" or touch and "NO RELÓGIO" or "OU CLIQUE"
		end
	end
	q.device=Input.LastInputTypeChanged:Connect(device)
	device(Input:GetLastInputType())
	for i=1,count do
		q.pips[i]=W.frame(panel,130+(i-(count+1)/2)*16-6,189,12,5,muted,3)
	end
	local trail={}
	for i=1,5 do
		trail[i]=mark(panel,5,13,cyan,2)
		trail[i].BackgroundTransparency=.38+i*.11
	end
	local rim=mark(panel,13,39,dark,4)
	q.cursor=mark(panel,8,35,cyan,3)
	local tip=mark(panel,9,9,white,2)
	local function sweep(a)
		for i,seg in ipairs(trail) do place(seg,a-i*3,102) end
		place(rim,a,102)
		place(q.cursor,a,102)
		place(tip,a,122)
		tip.Rotation=a+45
	end
	local function frame()
		if current~=q or q.failed then return end
		local now=workspace:GetServerTimeNow()
		local cycles=math.max(0,(now-d.start)/d.period)
		local i=math.min(count,math.floor(cycles)+1)
		if not q.targets[i] then
			title.Text="AGUARDE"
			return
		end
		if i~=q.step then
			q.step=i
			target(i)
		end
		local phase=math.clamp(cycles-i+1,0,1)
		local inside=math.abs(phase-q.targets[i])*d.period<=d.window*.5
		local flash=now<q.flash
		local tint=flash and good or inside and cyan or white
		q.button.BackgroundColor3=tint
		if not flash then
			title.Text="ACERTE O ARCO"
			title.TextColor3=white
		end
		counter.Text=string.format("VOLTA  %d / %d",i,count)
		if q.sent<i then q.pips[i].BackgroundColor3=cyan end
		if q.sent==count then hint.Text="EXTRAINDO…" end
		if q.sent<count then sweep(d.offset+360*cycles) end
	end
	local function strike()
		if current~=q or q.failed or Input:GetFocusedTextBox() then return end
		local elapsed=workspace:GetServerTimeNow()-d.start
		local step=math.floor(elapsed/d.period)+1
		if elapsed<0 or step>count or not q.targets[step] or q.sent>=step then return end
		q.sent=step
		q.step=step
		sweep(d.offset+360*elapsed/d.period)
		send("QTE",d.id,step,"Strike")
	end
	-- O botão invisível recebe o toque no instante do contato, sem esperar soltar.
	local hit=W.hit(panel)
	hit.Name="Acertar"
	hit.ZIndex=11
	hit.InputBegan:Connect(function(io)
		if io.UserInputType==Enum.UserInputType.Touch or io.UserInputType==Enum.UserInputType.MouseButton1 then strike() end
	end)
	q.input=Input.InputBegan:Connect(function(io,used)
		if not used and io.UserInputType==Enum.UserInputType.MouseButton1 then strike() end
	end)
	Actions:BindActionAtPriority("SteelStrike",function(_,state)
		if Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
		if state==Enum.UserInputState.Begin then strike() end
		return Enum.ContextActionResult.Sink
	end,false,3100,Enum.KeyCode.Space,Enum.KeyCode.ButtonA)
	q.frame=Run.RenderStepped:Connect(frame)
	frame()
end
return Q
