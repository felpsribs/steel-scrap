-- Componentes do Steel Scrap. A arte é compartilhada entre o pátio, a oficina e o ringue.
local Tween=game:GetService("TweenService")
local C=require(game.ReplicatedStorage:WaitForChild("Steel"):WaitForChild("Config"))
local W={}
local hex=Color3.fromHex
W.ink,W.steel,W.metal,W.edge=hex("0B152B"),hex("203559"),hex("35517A"),hex("597BA3")
W.paper,W.dim,W.hot,W.ice,W.red=hex("F6FBFF"),hex("BED3F0"),hex("FFBF31"),hex("48EDFF"),hex("FF5976")
W.rust,W.rivet=hex("BE571A"),hex("9FBBD8")
W.deep,W.blue,W.green=hex("040B1B"),hex("157AC4"),hex("69F5B1")
local function face(name,weight,fallback,style)
	local ok,font=pcall(function() return Font.fromName(name,weight,style or Enum.FontStyle.Normal) end)
	return ok and font or fallback
end
W.title=face("Bangers",Enum.FontWeight.Regular,Enum.Font.GothamBlack)
W.black=face("Montserrat",Enum.FontWeight.Heavy,Enum.Font.GothamBlack,Enum.FontStyle.Italic)
W.code=face("BuilderSans",Enum.FontWeight.ExtraBold,Enum.Font.GothamBold)
W.bold=face("BuilderSans",Enum.FontWeight.Bold,Enum.Font.GothamBold)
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
function W.line(f,col,width)
	local border=f:FindFirstChild("Contorno")
	if not border then border=W.make("UIStroke",f,{Name="Contorno",ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
	border.Color,border.Thickness=col or W.edge,width or 1.5
	return border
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
-- Retícula e raios do kit UiLook / RoDesigner. A textura não intercepta toques.
function W.screenPrint(parent,x,y,w,h,col,opacity,rays)
	local img=W.make("ImageLabel",parent,{Name="Estampa",BackgroundTransparency=1,Position=U(x,y),Size=U(w,h),
		ImageColor3=col,ImageTransparency=1-opacity,Image=rays and "rbxassetid://84406353688505" or "rbxassetid://125287905906809"})
	if rays then
		img.ImageRectSize=Vector2.new(448,448)
	else
		img.ScaleType=Enum.ScaleType.Tile
		img.TileSize=U(96,96)
		W.make("UIGradient",img,{Rotation=18,Transparency=NumberSequence.new(0,1)})
	end
	return img
end
function W.stripes(p,x,y,h,color)
	local width=math.max(3,h*.35)
	for i=0,2 do
		local band=W.frame(p,x+i*(width+3),y,width,h,color,1)
		band.Rotation=19
		band.BackgroundTransparency=i*.23
	end
end
function W.enamel(o)
	local key=ColorSequenceKeypoint.new
	W.make("UIGradient",o,{Rotation=90,Color=ColorSequence.new({
		key(0,hex("FFFFFF")),key(.48,hex("FFF7EE")),key(.50,hex("FFE9D8")),
		key(.9,hex("FFE0C3")),key(.92,hex("EEAD89")),key(1,hex("D89169"))})})
end
function W.button(parent,txt,x,y,w,h,bg,fn,col)
	local base=bg==W.red and hex("BF2954") or bg or W.steel
	local warm=base==W.hot
	local bright=warm or base==W.ice
	local obj=W.make("TextButton",parent,{Text="",BackgroundColor3=base,Position=U(x,y),Size=U(w,h),
		BorderSizePixel=0,AutoButtonColor=false})
	W.make("UICorner",obj,{CornerRadius=UDim.new(0,math.min(9,h*.2))})
	if warm then
		W.enamel(obj)
	else
		W.shade(obj,hex("FFFFFF"),hex("B0C8E0"))
	end
	W.line(obj,warm and hex("FFED91") or (base==W.ice and W.paper or W.edge),bright and 2 or 1.4)
	if txt~="" then
		local big=txt=="‹" or txt=="›" or txt=="+" or txt=="−" or txt=="×" or txt=="✓"
		W.label(obj,txt,6,5,w-12,h-11,big and 27 or (bright and 18 or 17),
			col or (bright and W.ink or W.paper),bright and W.black or W.code,true)
	end
	-- Realce sem alterar a área de clique nem o alinhamento do controle.
	local function hover()
		if obj.Active then W.animate(obj,.11,{BackgroundColor3=base:Lerp(W.paper,.16)}) end
	end
	local function reset() W.animate(obj,.12,{BackgroundColor3=base}) end
	obj.MouseEnter:Connect(hover)
	obj.MouseLeave:Connect(reset)
	obj.SelectionGained:Connect(hover)
	obj.SelectionLost:Connect(reset)
	obj.MouseButton1Down:Connect(function()
		if obj.Active then W.animate(obj,.055,{BackgroundColor3=base:Lerp(W.deep,.22)}) end
	end)
	obj.MouseButton1Up:Connect(reset)
	obj.Activated:Connect(fn)
	return obj
end
-- Área de toque invisível, sem realce ao passar o mouse.
function W.hit(parent,fn,x,y,w,h)
	local obj=W.make("TextButton",parent,{Text="",BackgroundTransparency=1,BorderSizePixel=0,
		AutoButtonColor=false,Position=U(x or 0,y or 0),Size=w and U(w,h) or UDim2.fromScale(1,1)})
	if fn then obj.Activated:Connect(fn) end
	return obj
end
-- Arte original em 6 × 3. Em experiências publicadas sem EditableImage, use o
-- ID de Arte/Arena.png ou os ícones públicos do UiLook que já vêm mapeados.
local arenaId=C.ArenaAtlas or 0
local atlas
local ok,reason=pcall(function()
	if arenaId>0 then return end
	local folder=script:WaitForChild("Arena",4)
	if not folder then return end
	local parts={}
	local count=folder:WaitForChild("Count",4).Value
	for i=1,count do parts[i]=folder:WaitForChild(tostring(i),4).Value end
	local codec=game:GetService("EncodingService")
	local packed=codec:Base64Decode(buffer.fromstring(table.concat(parts)))
	local bytes=codec:DecompressBuffer(packed,Enum.CompressionAlgorithm.Zstd)
	assert(buffer.len(bytes)==768*384*4,"Tamanho inválido da arte da arena")
	local sheet=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(768,384)})
	if not sheet then return end
	sheet:WritePixelsBuffer(Vector2.zero,sheet.Size,bytes)
	atlas=Content.fromObject(sheet)
end)
if not ok and game:GetService("RunService"):IsStudio() then warn("[Steel Scrap] Arte da arena",reason) end

-- Primeiro índice = célula local. Os três seguintes identificam folha, coluna
-- e linha no kit de contingência. Os encaixes mantêm a ordem de Config.Slots.
local art={
	{10,2,4,4},{17,2,4,0},{14,1,3,4},{15,2,4,2},{18,1,3,5},{18,1,3,5},{16,1,0,2},
	{7,2,5,3},{8,2,1,4},{8,2,1,4},{8,2,1,4},{8,2,1,4},{8,2,1,4},{6,1,3,0},
	{16,1,0,2},{17,2,2,4},
	[20]={6,1,3,0},[21]={1,2,5,3},[22]={2,1,3,2},[23]={3,2,5,3},[24]={4,1,2,4},
	[25]={5,1,4,2},[26]={7,1,3,1},
	Case={9,1,1,0},Gear={11,1,3,2},Cup={12,2,1,0},Duel={13,1,3,4},Fist={14,1,3,4},
	Forge={15,2,4,2},Helmet={10,2,4,4},Shovel={8,2,1,4},Camera={0,2,2,1},Sound={0,2,4,3},
}
local sheets={"rbxassetid://74990754226312","rbxassetid://111635952712520"}
function W.icon(parent,id,x,y,s,tint)
	local f=W.frame(parent,x,y,s,s)
	f.Name="Arte"..tostring(id)
	local slot=assert(art[id],"Ícone inválido")
	local cell=slot[1]-1
	local props={BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Name="Icone"}
	if type(id)=="number" and id<=16 and C.Atlas>0 then
		props.Image="rbxassetid://"..C.Atlas
		props.ImageRectOffset=Vector2.new(((id-1)%4)*80,math.floor((id-1)/4)*80)
		props.ImageRectSize=Vector2.new(80,80)
	elseif cell>=0 and (atlas or arenaId>0) then
		if atlas then props.ImageContent=atlas else props.Image="rbxassetid://"..arenaId end
		props.ImageRectOffset=Vector2.new((cell%6)*128,math.floor(cell/6)*128)
		props.ImageRectSize=Vector2.new(128,128)
	else
		props.Image=sheets[slot[2]]
		props.ImageRectOffset=Vector2.new(slot[3]*170,slot[4]*170)
		props.ImageRectSize=Vector2.new(170,170)
	end
	W.make("ImageLabel",f,props)
	if id==6 then f.Rotation=12 end
	if type(id)=="number" and id>=9 and id<=13 then
		local level=W.frame(f,s*.57,s*.68,s*.44,s*.32,W.deep,5)
		W.line(level,tint or W.hot,2)
		W.label(level,"N"..(id-8),0,0,s*.44,s*.32,16,W.paper,W.black,true)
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
-- Moldura de aço azulado com reflexão e dois filetes de luz.
function W.plate(frame,accent)
	local color=accent or W.ice
	W.shade(frame,hex("FFFFFF"),hex("9CB3D8"),68)
	W.line(frame,W.edge,2)
	local rim=W.frame(frame,12,0,0,3,color,2)
	rim.Size=UDim2.new(1,-24,0,3)
	W.make("UIGradient",rim,{Transparency=NumberSequence.new(0,.97)})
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
