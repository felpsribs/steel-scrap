-- Componentes comuns. Unidades do painel são escaladas pelo UIScale do contêiner.
-- v4: tipografia industrial, chapas com rebites e faixas de perigo feitas só com
-- UIGradient e UIStroke. IDs publicados com prévia local no Studio.
local Tween=game:GetService("TweenService")
local C=require(game.ReplicatedStorage:WaitForChild("Steel"):WaitForChild("Config"))
local W={}
local hex=Color3.fromHex
W.ink,W.steel,W.metal,W.edge=hex("10161E"),hex("1D2834"),hex("2C3946"),hex("45525E")
W.paper,W.dim,W.hot,W.ice,W.red=hex("F8F5EC"),hex("B1C1CF"),hex("FFB638"),hex("53EAF0"),hex("FF685C")
W.rust,W.rivet=hex("8A4A26"),hex("6B7884")
-- Famílias nativas do Roblox. Se Font.fromName falhar, volta para a fonte Enum equivalente.
local function face(name,weight,fallback)
	local ok,font=pcall(function() return Font.fromName(name,weight) end)
	return ok and font or fallback
end
W.title=face("Michroma",Enum.FontWeight.Regular,Enum.Font.Michroma)        -- títulos de painel
W.black=face("Sarpanch",Enum.FontWeight.Heavy,Enum.Font.GothamBlack)      -- destaques
W.code=face("RobotoMono",Enum.FontWeight.Bold,Enum.Font.RobotoMono)       -- números e rótulos técnicos
W.bold=face("BuilderSans",Enum.FontWeight.Bold,Enum.Font.GothamBold)      -- texto corrido
local U=UDim2.fromOffset
function W.make(class,parent,props)
	local o=Instance.new(class)
	for k,v in pairs(props or {}) do o[k]=v end
	o.Parent=parent
	return o
end
function W.animate(obj,d,p)
	Tween:Create(obj,TweenInfo.new(d,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),p):Play()
end
-- Variante com estilo e direção, usada pelas portas de transição.
function W.tween(obj,d,p,style,direction)
	local t=Tween:Create(obj,TweenInfo.new(d,style or Enum.EasingStyle.Quad,direction or Enum.EasingDirection.Out),p)
	t:Play()
	return t
end
function W.frame(parent,x,y,w,h,bg,r)
	local f=W.make("Frame",parent,{Position=U(x,y),Size=U(w,h),BackgroundColor3=bg or W.ink,
		BackgroundTransparency=bg and 0 or 1,BorderSizePixel=0})
	if r then W.make("UICorner",f,{CornerRadius=UDim.new(0,r)}) end
	return f
end
function W.line(f,col)
	return W.make("UIStroke",f,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=col or W.edge,Thickness=1})
end
local function setFont(obj,font)
	if typeof(font)=="Font" then obj.FontFace=font else obj.Font=font end
end
W.setFont=setFont
function W.label(parent,txt,x,y,w,h,size,col,font,center)
	local obj=W.make("TextLabel",parent,{Text=txt,BackgroundTransparency=1,Position=U(x,y),Size=U(w,h),
		TextColor3=col or W.paper,TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,TextScaled=true})
	setFont(obj,font or W.bold)
	-- Piso de 10 unidades: o texto encolhe para caber, mas não vira poeira em celulares.
	W.make("UITextSizeConstraint",obj,{MinTextSize=math.min(size,10),MaxTextSize=size})
	return obj
end
function W.button(parent,txt,x,y,w,h,bg,fn,col)
	local obj=W.make("TextButton",parent,{Text="",BackgroundColor3=bg or W.steel,Position=U(x,y),Size=U(w,h),
		BorderSizePixel=0,AutoButtonColor=false})
	W.make("UICorner",obj,{CornerRadius=UDim.new(0,5)})
	-- Brilho metálico discreto de cima para baixo.
	W.make("UIGradient",obj,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(196,204,212))})
	if txt~="" then W.label(obj,txt,7,2,w-14,h-4,16,col or ((bg==W.hot or bg==W.ice) and W.ink or W.paper),W.bold,true) end
	local color=obj.BackgroundColor3
	obj.MouseEnter:Connect(function() W.animate(obj,.12,{BackgroundColor3=color:Lerp(W.paper,.13)}) end)
	obj.MouseLeave:Connect(function() W.animate(obj,.12,{BackgroundColor3=color}) end)
	obj.Activated:Connect(fn)
	return obj
end
-- Área de toque invisível, sem realce ao passar o mouse.
function W.hit(parent,fn)
	local obj=W.make("TextButton",parent,{Text="",BackgroundTransparency=1,BorderSizePixel=0,
		AutoButtonColor=false,Size=UDim2.fromScale(1,1)})
	if fn then obj.Activated:Connect(fn) end
	return obj
end
-- Uma textura compartilhada pelas 16 células. A imagem publicada, se cadastrada, tem prioridade.
-- Se o orçamento de EditableImage estiver esgotado, ainda há etiquetas de texto.
local studio=game:GetService("RunService"):IsStudio()
local atlas
if studio and C.Atlas<=0 then
	local ok,reason=pcall(function()
		local folder=script:WaitForChild("AtlasLocal",4)
		if not folder then return end
		local pieces={}
		for i=1,4 do pieces[i]=folder:WaitForChild(tostring(i),3).Value end
		local bytes=game:GetService("EncodingService"):Base64Decode(buffer.fromstring(table.concat(pieces)))
		local side=320
		assert(buffer.len(bytes)==side*side*4,"Tamanho de atlas inválido")
		local image=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(side,side)})
		if image then
			image:WritePixelsBuffer(Vector2.zero,image.Size,bytes)
			atlas=Content.fromObject(image)
		end
	end)
	if not ok and game:GetService("RunService"):IsStudio() then warn("[Steel Scrap] Atlas indisponível",reason) end
end
local function fallback(f,id,s,tint)
	local tag=({"CB","PT","BE","BD","PE","PD","N","SC","01","02","03","04","05","CR","X1","BL"})[id]
	local label=W.label(f,tag,1,0,s-2,s,math.floor(s*.52),tint or W.hot,W.black,true)
	local bar=W.frame(f,2,s-3,s-4,2,tint or W.hot)
	return label,bar
end
function W.icon(parent,id,x,y,s,tint)
	local f=W.frame(parent,x,y,s,s,W.ink,4)
	local col,row=(id-1)%4,math.floor((id-1)/4)
	if C.Atlas>0 then
		f.ClipsDescendants=true
		local img=W.make("ImageLabel",f,{Image="rbxassetid://"..C.Atlas,BackgroundTransparency=1,
			Position=UDim2.fromScale(-col,-row),Size=UDim2.fromScale(4,4)})
		local label,bar=fallback(f,id,s,tint)
		local function refresh()
			label.Visible=not img.IsLoaded
			bar.Visible=label.Visible
		end
		img:GetPropertyChangedSignal("IsLoaded"):Connect(refresh)
		refresh()
	elseif atlas then
		W.make("ImageLabel",f,{ImageContent=atlas,ImageRectSize=Vector2.new(80,80),
			ImageRectOffset=Vector2.new(col*80,row*80),BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
	else
		fallback(f,id,s,tint)
	end
	return f
end
-- Filetes de luz nos painéis e nos estados ativos.
function W.shade(frame,top,bottom,angle)
	return W.make("UIGradient",frame,{Rotation=angle or 90,Color=ColorSequence.new(top,bottom)})
end
-- Faixa de perigo diagonal. Cada segmento tem dois períodos com bordas duras
-- (oito pontos, abaixo do limite de 20 do ColorSequence).
function W.hazard(frame,a,b,segments)
	a,b=a or W.hot,b or W.ink
	frame.ClipsDescendants=true
	frame.BackgroundTransparency=1
	local n=segments or 14
	local seq=ColorSequence.new({
		ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(.249,a),
		ColorSequenceKeypoint.new(.25,b),ColorSequenceKeypoint.new(.499,b),
		ColorSequenceKeypoint.new(.5,a),ColorSequenceKeypoint.new(.749,a),
		ColorSequenceKeypoint.new(.75,b),ColorSequenceKeypoint.new(1,b)})
	for i=0,n-1 do
		local seg=W.make("Frame",frame,{BorderSizePixel=0,BackgroundColor3=Color3.new(1,1,1),
			Position=UDim2.fromScale(i/n,0),Size=UDim2.new(1/n,1,1,0)})
		W.make("UIGradient",seg,{Rotation=-28,Color=seq})
	end
	return frame
end
-- Rebites nos quatro cantos de uma chapa.
function W.rivets(frame,inset,size)
	inset,size=inset or 7,size or 5
	for _,p in ipairs({{0,0},{1,0},{0,1},{1,1}}) do
		local r=W.make("Frame",frame,{BorderSizePixel=0,BackgroundColor3=W.rivet,AnchorPoint=Vector2.new(.5,.5),
			Size=U(size,size),Position=UDim2.new(p[1],p[1]==0 and inset or -inset,p[2],p[2]==0 and inset or -inset)})
		W.make("UICorner",r,{CornerRadius=UDim.new(.5,0)})
		W.make("UIStroke",r,{Color=W.ink,Thickness=1,Transparency=.3})
		W.make("UIGradient",r,{Rotation=45,Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(110,116,124))})
	end
end
-- Chapa de aço escovado: gradiente, borda dupla, faixa de perigo no topo e rebites.
function W.plate(frame,accent)
	W.shade(frame,Color3.fromHex("FFFFFF"),Color3.fromHex("A9C4E0"),70)
	W.make("UIStroke",frame,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=accent or W.edge,Thickness=2,Transparency=.15})
	local band=W.make("Frame",frame,{BorderSizePixel=0,Position=UDim2.new(0,10,0,0),Size=UDim2.new(1,-20,0,4),Name="Faixa"})
	W.hazard(band,accent or W.hot,W.ink,18)
	W.rivets(frame)
	return frame
end
-- Abertura de painel: fundo escurece e a chapa cresce 6%.
function W.reveal(backdrop,targetTransparency,scaler,targetScale)
	if backdrop then
		backdrop.BackgroundTransparency=1
		W.animate(backdrop,.15,{BackgroundTransparency=targetTransparency})
	end
	if scaler then
		scaler.Scale=targetScale*.94
		W.animate(scaler,.15,{Scale=targetScale})
	end
end
return W
