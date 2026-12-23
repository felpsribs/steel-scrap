-- Controles exclusivos da sessão de luta. O cliente transmite intenção, nunca posição.
local Input=game:GetService("UserInputService")
local Actions=game:GetService("ContextActionService")
local Steel=game:GetService("ReplicatedStorage"):WaitForChild("Steel")
local R=require(Steel:WaitForChild("Config")).Ring
local K,T,S=Enum.KeyCode,Enum.UserInputType,Enum.UserInputState
local id="SteelScrapCombate"
local bindings={
	[K.F]="Block",[K.Space]="Dodge",[K.X]="Special",[K.Q]="Special",
	[K.One]="LeftSkill",[K.Two]="RightSkill",[K.ButtonX]="LeftSkill",[K.ButtonR1]="RightSkill",
	[K.ButtonL2]="Left",[K.ButtonR2]="Right",[K.ButtonL1]="Block",
	[K.ButtonA]="Dodge",[K.ButtonY]="Special",
}
local keys={K.W,K.A,K.S,K.D,K.Thumbstick1,K.ButtonB,K.Up,K.Down,K.Left,K.Right}
for k in pairs(bindings) do table.insert(keys,k) end
local Controls={}
local function ready(s)
	return s.hud and s.state and s.state.phase=="Fight" and not s.confirm and not s.done
end

function Controls.attach(s,remote,move,exit,leave)
	local conns,pressed,down,touches={},{},{},{}
	local stick,thumb,owner=Vector2.zero,Vector2.zero,nil
	local lastSent,lastDir=-math.huge,Vector3.zero
	local function listen(signal,fn)
		table.insert(conns,signal:Connect(fn))
	end
	local function send(kind,data) remote:FireServer("Fight",kind,data) end
	local function drive(dir,t)
		lastDir,lastSent=dir,t
		send("Drive",{x=dir.X,z=dir.Z,round=s.state.round,match=s.state.match})
	end
	local function button(which,begin,token)
		if not which then return end
		local key=s.keyById and s.keyById[which]
		if begin then
			if not ready(s) or pressed[which] then return end
			if key then key.held=true end
			pressed[which]={at=os.clock(),token=token}
			if which=="Block" then
				send("Guard",true)
			elseif which=="LeftSkill" or which=="RightSkill" then
				send("Wind",(which:gsub("Skill$","")))
			else move(which) end
		else
			local state=pressed[which]
			if not state or state.token~=token then return end
			pressed[which]=nil
			if key then key.held=false end
			if which=="Block" then send("Guard",false)
			end
		end
	end
	local function clear()
		if s.state and s.state.phase=="Fight" and not s.done then
			if pressed.Block then send("Guard",false) end
			if pressed.LeftSkill or pressed.RightSkill then send("Wind","Reset") end
			if lastDir.Magnitude>0 then drive(Vector3.zero,os.clock()) end
		end
		table.clear(pressed)
		table.clear(down)
		table.clear(touches)
		for _,key in ipairs(s.keys or {}) do key.held=false end
		stick,thumb,owner=Vector2.zero,Vector2.zero,nil
		if s.knob then s.knob.Position=UDim2.fromScale(.5,.5) end
	end
	s.resetInput=clear
	local function action(_,state,input)
		if Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
		local k=input.KeyCode
		local begin=state==S.Begin
		local ended=state==S.End or state==S.Cancel
		if begin and (k==K.ButtonB or (not s.hud and k==K.X)) then
			clear()
			exit()
		elseif begin and k==K.ButtonY and s.campaign then s.campaign()
		elseif s.done and begin and k==K.ButtonA then exit()
		elseif s.confirm and begin and k==K.ButtonA then leave()
		elseif k==K.Thumbstick1 then
			local p=input.Position
			stick=ended and Vector2.zero or Vector2.new(p.X,p.Y)
			if stick.Magnitude<.16 then stick=Vector2.zero end
		elseif begin or ended then
			down[k]=begin or nil
			if state==S.Cancel then clear() else button(bindings[k],begin,k) end
		end
		return Enum.ContextActionResult.Sink
	end
	Actions:BindActionAtPriority(id,action,false,Enum.ContextActionPriority.High.Value+50,table.unpack(keys))
	local mouse={[T.MouseButton1]="Left",[T.MouseButton2]="Right"}
	listen(Input.InputBegan,function(io,used)
		if not used and not Input:GetFocusedTextBox() then button(mouse[io.UserInputType],true,io.UserInputType) end
	end)
	listen(Input.InputEnded,function(io)
		if io==owner then
			owner,thumb=nil,Vector2.zero
			s.knob.Position=UDim2.fromScale(.5,.5)
		end
		local which=touches[io] or mouse[io.UserInputType]
		if which then button(which,false,io.UserInputType==T.Touch and io or io.UserInputType) end
		touches[io]=nil
	end)
	listen(Input.WindowFocusReleased,clear)
	listen(Input.TextBoxFocused,clear)
	local function steer(io)
		local base=s.stick
		local center=base.AbsolutePosition+base.AbsoluteSize*.5
		local delta=(Vector2.new(io.Position.X,io.Position.Y)-center)/math.max(1,base.AbsoluteSize.X*.36)
		if delta.Magnitude>1 then delta=delta.Unit end
		thumb=Vector2.new(delta.X,-delta.Y)
		s.knob.Position=UDim2.fromScale(.5+delta.X*.33,.5+delta.Y*.33)
	end
	function s.bindPad()
		for which,key in pairs(s.keyById) do
			listen(key.btn.InputBegan,function(io)
				local t=io.UserInputType
				if t==T.Touch or t==T.MouseButton1 then
					touches[io]=which
					button(which,true,t==T.Touch and io or t)
				end
			end)
		end
		if not s.stick then return end
		listen(s.stick.InputBegan,function(io)
			if io.UserInputType==T.Touch and not owner and ready(s) then owner=io steer(io) end
		end)
		listen(Input.InputChanged,function(io) if owner and io==owner then steer(io) end end)
	end
	function s.readInput(axis,t)
		if not ready(s) then return Vector3.zero end
		for _,side in {"Left","Right"} do
			local hold=pressed[side.."Skill"]
			if hold and not hold.fired and t-hold.at>=R.hold then
				hold.fired=true
				move(side.."Skill")
			end
			s.keyById[side.."Skill"].charge=hold and math.min(1,(t-hold.at)/R.hold) or 0
		end
		local tap=pressed.Left
		if tap and not pressed.Block and t-tap.at>=.095 then
			tap.at=t
			move("Left")
		end
		local dx=(down[K.D] and 1 or 0)-(down[K.A] and 1 or 0)
		local dy=(down[K.W] and 1 or 0)-(down[K.S] and 1 or 0)
		local vec=Vector2.new(dx,dy)+stick+thumb
		if vec.Magnitude>1 then vec=vec.Unit end
		local dir=axis*vec.Y+Vector3.new(-axis.Z,0,axis.X)*vec.X
		if t-lastSent>=R.inputPeriod or (t-lastSent>=.03 and (dir-lastDir).Magnitude>.35) then drive(dir,t) end
		return dir
	end
	function s.unbind()
		for _,conn in ipairs(conns) do conn:Disconnect() end
		Actions:UnbindAction(id)
	end
end
return Controls
