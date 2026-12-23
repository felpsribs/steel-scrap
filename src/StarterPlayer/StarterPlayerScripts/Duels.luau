-- Menu de duelos. O servidor confere cada seleção e decide os resultados.
local Steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(Steel:WaitForChild("Config"))
local Robot=require(Steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local Input=game:GetService("UserInputService")
local D={}
local fx=W.fx
local F,L,B=W.frame,W.label,W.button
local ink,steel,metal,hot,ice,paper,dim=W.ink,W.steel,W.metal,W.hot,W.ice,W.paper,W.dim
local scope,screen,profile,send,close,rows,focus
local mode,index,epilogue,drawn
local draw
local function go(page,chapter)
 mode,index,epilogue=page,chapter or C.unlocked(profile),nil
 draw()
end
local function back()
 if mode=="Home" then close() else go("Home") end
end
local function picture(parent,spec,x,y,w,h,col)
 local scene=F(parent,x,y,w,h,col,9)
 W.shade(scene,Color3.fromHex("504970"),Color3.fromHex("E3EFFA"),76)
 W.screenPrint(scene,3,3,w-6,h-6,ink,.32)
 local side=math.min(h,w)
 W.screenPrint(scene,(w-side)/2,(h-side)/2,side,side,paper,.4,true)
 fx.scope(scene,side*.86,paper)
 local view=W.make("ViewportFrame",scene,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
  Ambient=Color3.fromRGB(165,171,183),LightColor=Color3.fromRGB(255,238,211),LightDirection=Vector3.new(-.6,-.8,1)})
 local world=W.make("WorldModel",view)
 local camera=W.make("Camera",view,{FieldOfView=34})
 camera.CFrame=CFrame.lookAt(Vector3.new(4,5.9,w>h and -15.9 or -16.6),Vector3.new(0,3.95,0))
 view.CurrentCamera=camera
 local robot=Robot.build(world,CFrame.new(),spec)
 fx.preview(view,robot,Robot)
 -- O núcleo do modelo continua pulsando. A iluminação do quadro vem da câmera da vitrine.
 for _,item in world:GetDescendants() do
  if item:IsA("Light") then item.Parent=nil end
 end
end
D.picture=picture
local function home(body,h)
 local i=C.unlocked(profile)
 for side=1,2 do
  local solo=side==1
  local x=solo and 20 or 388
  local accent=solo and hot or ice
  local page=solo and "Campaign" or "PvP"
  local card=B(body,"",x,74,352,h,steel,function() go(page) end)
  card.Name=page
  if drawn~="Home" then fx.slide(card,solo and -80 or 80,12,solo and .025 or .085) end
  if solo then focus=card end
  W.line(card,accent,2)
  W.screenPrint(card,4,4,344,78,W.blue,.34)
  W.icon(card,solo and "Belt" or "Duel",8,3,76)
  fx.live(card,accent)
  L(card,solo and "CAMPANHA" or "PVP",92,4,248,48,38,accent,W.title)
  L(card,solo and "Da Sucata à Cúpula" or "Duelo entre jogadores",92,50,247,24,19,paper,W.bold)
  picture(card,solo and C.foe(i).spec or C.fighter(profile).spec,14,81,324,h-161,accent)
  local progress=profile.firsts[#C.Foes] and "Final vencida" or ("Capítulo "..i.."  /  "..#C.Foes)
  L(card,solo and progress or (C.rank(profile.elo).."   •   "..profile.elo.." pts"),15,h-77,322,28,18,dim,W.code,true)
  local bar=F(card,12,h-45,328,35,accent,8)
  fx.key(bar,accent,W.paper,35)
  L(bar,solo and "ABRIR CAMPANHA" or "ABRIR COMPETITIVO",0,0,328,35,17,ink,W.black,true)
 end
end
local function campaign(body,h,header)
 local step=math.floor((h+10)/4)
 local compact=h<292
 local i=index
 local f,story=C.Foes[i],C.Story[i]
 local limit=C.unlocked(profile)
 local done=profile.firsts[i]
 for n,rival in ipairs(C.Foes) do
  local current=n==i
  local locked=n>limit
  local y=75+(n-1)*step
  local b=B(body,"",18,y,174,step-8,current and metal or steel,function() go("Campaign",n) end)
  b.Name="Capitulo"..n
  local col=profile.firsts[n] and ice or (locked and dim or hot)
  if current then W.line(b,hot) fx.live(b,hot) end
  F(b,3,6,4,step-19,col,2)
  L(b,string.format("%02d   %s",n,rival.name),13,4,155,step-37,20,current and hot or paper,W.black)
  L(b,profile.firsts[n] and "Vencido" or (locked and "Bloqueado" or "Disponível"),13,step-33,150,20,16,col,W.bold)
  if current then focus=b end
 end
 L(header,string.format("%d V   /   %d D",profile.campaignWins,profile.campaignLosses),16,13,176,37,18,dim,W.code,true)
 local tint=Color3.fromHex(f.color)
 local photoH=h-(compact and 112 or 60)
 picture(body,C.foe(i).spec,206,76,224,photoH,tint)
 F(body,206,photoH+73,224,3,tint)
 L(body,f.name,204,photoH+78,228,33,27,paper,W.black,true)
 L(body,story.style,204,photoH+111,228,24,17,tint,W.bold,true)
 local x=446
 local actionH=step-8
 local actionY=75+3*step
 local statY=actionY-(compact and 63 or 110)
 local ending=epilogue==i
 L(body,ending and (i==#C.Foes and "CAMPEÃO DA CÚPULA" or "CAPÍTULO VENCIDO") or story.title,x,71,294,32,23,hot,W.black)
 local desc=L(body,ending and story.after or story.text,x,105,294,statY-108,18,paper,W.bold)
 desc.TextWrapped=true
 desc.TextYAlignment=Enum.TextYAlignment.Top
 for j,p in ipairs({{"Vida",f.hp},{"Dano",f.damage},{"Defesa",f.defense},{"Velocidade",f.speed}}) do
  local xx=x+((j-1)%2)*149
  local yy=statY+math.floor((j-1)/2)*30
  local chip=F(body,xx,yy,144,27,steel,3)
  L(chip,p[1],7,0,91,27,16,dim,W.bold)
  L(chip,tostring(p[2]),96,0,45,27,17,paper,W.code,true)
 end
 local bonus=C.Rewards.first[i]
 local bx,by,bw=compact and 201 or x,compact and h+28 or actionY-49,compact and 234 or 294
 L(body,done and "Bônus de estreia recebido" or "Bônus de primeira vitória",bx,by,bw,23,17,done and ice or hot,W.bold,compact)
 L(body,"+"..bonus[1].." CR   •   +"..bonus[2].." sucata épica",bx,by+23,bw,23,17,dim,W.bold,compact)
 if i>limit then
  L(body,"Vença "..C.Foes[i-1].name.." para liberar",x,actionY,294,actionH,18,dim,W.bold,true)
 elseif ending and i<#C.Foes then
  focus=B(body,"PRÓXIMO CAPÍTULO",x,actionY,294,actionH,hot,function() go("Campaign",i+1) end)
 else
  focus=B(body,done and "REVANCHE" or "LUTAR",x,actionY,294,actionH,hot,function() send("Fight","Campaign",i) end)
  focus.Name="Lutar"
 end
end
local function pvp(body,h)
 local space=h-226
 local rank,nextRank=C.rank(profile.elo)
 local left=F(body,18,76,300,h,steel,10)
 W.plate(left,ice)
 W.screenPrint(left,6,6,288,114,W.blue,.43)
 W.icon(left,"Belt",17,12,55)
 L(left,"SEU RANK",14,7,272,22,16,ice,W.code,true)
 L(left,rank,73,29,208,32,31,paper,W.black,true)
 L(left,profile.elo.." pts",10,61+space*.21,280,24,23,ice,W.code,true)
 L(left,nextRank and (nextRank[1]-profile.elo.." pts até "..nextRank[2]) or "Rank máximo",10,86+space*.4,280,19,17,dim,W.bold,true)
 L(left,string.format("%d vitórias    /    %d derrotas",profile.pvpWins,profile.pvpLosses),10,105+space*.65,280,21,18,paper,W.bold,true)
 F(left,20,h-100,260,1,W.edge)
 L(left,"A busca considera pontos e peças. Abandonar a luta vale derrota.",15,h-100,270,42,16,dim,W.bold,true).TextWrapped=true
 focus=B(left,"ENTRAR NA FILA",12,h-58,276,55,ice,function() send("Fight","PvP") end)
 focus.Name="Enfileirar"
 fx.live(focus,paper)
 L(body,"RANKING MUNDIAL",338,76,402,28,21,ice,W.black)
 local info=not rows and "Buscando classificação…" or (rows and rows.message)
 if info or #rows==0 then
  L(body,info or "Ainda não há duelos classificados.",339,177,395,70,19,dim,W.bold,true).TextWrapped=true
 else
  local list=W.make("ScrollingFrame",body,{Position=UDim2.fromOffset(336,109),Size=UDim2.fromOffset(414,h-33),
   CanvasSize=UDim2.fromOffset(0,#rows*28),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,
   ScrollBarImageColor3=ice,BorderSizePixel=0,BackgroundTransparency=1})
  for n,item in ipairs(rows) do
   local bar=F(list,0,(n-1)*28,404,26,n%2==1 and steel or ink,2)
   L(bar,string.format("%02d",n),4,0,36,26,16,n==1 and hot or dim,W.code,true)
   L(bar,item.name,45,0,179,26,16,paper,W.bold)
   L(bar,C.rank(item.points),228,0,92,26,16,dim,W.bold,true)
   L(bar,tostring(item.points),323,0,78,26,16,ice,W.code,true)
  end
 end
 if not rows then
  rows={message="Buscando classificação…"}
  send("Board")
 end
end
function D.clear()
 if scope then scope:Destroy() end
 scope,focus,mode,drawn=nil,nil,nil,nil
end
function draw()
 if scope then scope:Destroy() end
 scope=W.hit(screen,back)
 scope.Name="Duelos"
 scope.Selectable=false
 scope:SetAttribute("KitRole","panel")
 local size=screen.AbsoluteSize
 local factor=math.min(1.25,(size.X-20)/760,math.max(.815,(size.Y-16)/404))
 local viewport=math.min(404,math.floor((size.Y-16)/factor))
 local h=math.clamp(viewport-85,238,310)
 local body=F(scope,0,0,760,viewport,ink,9)
 body.AnchorPoint=Vector2.new(.5,.5)
 body.Position=UDim2.fromScale(.5,.5)
 body.Active=true
 W.make("UIScale",body,{Scale=factor})
 W.plate(body,mode=="PvP" and ice or hot)
 W.screenPrint(body,6,5,745,57,W.blue,.3)
 if mode~="Campaign" then W.stripes(body,27,21,30,mode=="PvP" and ice or hot) end
 local title=mode=="Home" and "ESCOLHA O DUELO" or (mode=="PvP" and "PVP   /   COMPETITIVO" or "DA SUCATA À CÚPULA")
 local chapter=mode=="Campaign"
 L(body,title,chapter and 190 or 78,12,chapter and 417 or (mode=="Home" and 360 or 524),46,30,paper,W.black)
 if mode=="Home" then B(body,"ASSISTIR",456,10,146,54,ice,function() send("Fight","Watch") end) end
 B(body,mode=="Home" and "FECHAR" or "VOLTAR",618,10,122,54,mode=="Home" and W.red or metal,back)
 F(body,18,68,724,1,W.edge)
 local content=body
 if viewport<h+84 then
  local scroll=W.make("ScrollingFrame",body,{Position=UDim2.fromOffset(0,66),Size=UDim2.fromOffset(760,viewport-70),
   CanvasSize=UDim2.fromOffset(0,h+24),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=5,
   ScrollBarImageColor3=ice,BorderSizePixel=0,BackgroundTransparency=1})
  content=F(scroll,0,-66,760,h+84)
 end
 if mode=="Home" then home(content,h) elseif mode=="PvP" then pvp(content,h) else campaign(content,h,body) end
 if drawn~=mode then fx.dock(body,mode=="PvP" and ice or hot) drawn=mode end
 if Input.GamepadEnabled then game:GetService("GuiService").SelectedObject=focus end
end
function D.show(gui,d,fire,finish,page,won,chapter)
 screen,profile,send,close=gui,d,fire,finish
 if page then mode,index,epilogue=page,chapter or won or C.unlocked(d),won end
 draw()
end
function D.board(list)
 rows=list
 if mode=="PvP" then draw() end
 task.delay(C.PvP.cache,function() if rows==list then rows=nil end end)
end
return D
