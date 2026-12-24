-- Menu de duelos. O servidor confere cada seleção e decide os resultados.
local Steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(Steel:WaitForChild("Config"))
local X -- Expansao, carregado na primeira abertura
local Players=game:GetService("Players")
local Robot=require(Steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local Input=game:GetService("UserInputService")
local D={}
local fx=W.fx
local F,L,B=W.frame,W.label,W.button
local ink,steel,metal,hot,ice,paper,dim=W.ink,W.steel,W.metal,W.hot,W.ice,W.paper,W.dim
local scope,screen,profile,send,close,rows,focus
local mode,index,epilogue,drawn
local rivals=false -- lista de jogadores do servidor no lugar do ranking
local draw
local function go(page,chapter)
 mode,index,epilogue,rivals=page,chapter or C.unlocked(profile),nil,false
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
  L(card,solo and "Cinco ligas, "..#C.Foes.." rivais" or "Duelo entre jogadores",92,50,247,24,19,paper,W.bold)
  picture(card,solo and C.foe(i).spec or C.fighter(profile).spec,14,81,324,h-161,accent)
  local progress=profile.firsts[#C.Foes] and "Campeão mundial" or (C.Circuit[C.circuit(i)].name.."   •   "..i.."  /  "..#C.Foes)
  L(card,solo and progress or (C.rank(profile.elo).."   •   "..profile.elo.." pts"),15,h-77,322,28,18,dim,W.code,true)
  local bar=F(card,12,h-45,328,35,accent,8)
  fx.key(bar,accent,W.paper,35)
  L(bar,solo and "ABRIR CAMPANHA" or "ABRIR COMPETITIVO",0,0,328,35,17,ink,W.black,true)
 end
end
-- Abre a liga no rival mais avançado que já pode ser enfrentado.
local function league(n)
 local l=C.Circuit[n]
 go("Campaign",math.clamp(C.unlocked(profile),l.first,l.last))
end
local function campaign(body,h,header)
 local step=math.floor((h+10)/4)
 local compact=h<292
 local i=index
 local n,l=C.circuit(i)
 local f,story=C.Foes[i],C.Story[i]
 local champion=i==l.last
 local open,reason=X.canFight(profile,i)
 local done=profile.firsts[i]
 local count=l.last-l.first+1
 local row=math.max(62,math.floor((h+8)/count))
 local list=W.make("ScrollingFrame",body,{Name="Rivais",Position=UDim2.fromOffset(16,75),Size=UDim2.fromOffset(184,h),
  CanvasSize=UDim2.fromOffset(0,row*count-8),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=3,
  ScrollBarImageColor3=hot,BorderSizePixel=0,BackgroundTransparency=1})
 list.CanvasPosition=Vector2.new(0,math.clamp((i-l.first-1)*row,0,math.max(0,row*count-8-h)))
 for k=l.first,l.last do
  local rival=C.Foes[k]
  local current=k==i
  local free=X.canFight(profile,k)
  local b=B(list,"",2,(k-l.first)*row,174,row-8,current and metal or steel,function() go("Campaign",k) end)
  b.Name="Capitulo"..k
  local col=profile.firsts[k] and ice or (free and hot or dim)
  if current then W.line(b,hot) fx.live(b,hot) end
  F(b,3,6,4,row-19,col,2)
  L(b,string.format("%02d   %s",k-l.first+1,rival.name),13,3,155,row-34,19,current and hot or paper,W.black)
  L(b,(k==l.last and "Campeão   •   " or "")..(profile.firsts[k] and "Vencido" or (free and "Disponível" or "Bloqueado")),
   13,row-31,155,19,15,col,W.bold)
  if current then focus=b end
 end
 -- As setas da liga ficam no cabeçalho, com área de toque de 44 px no celular.
 L(header,string.format("%d V   /   %d D",profile.campaignWins,profile.campaignLosses),16,13,150,37,18,dim,W.code,true)
 if n>1 then B(header,"‹",172,10,58,54,metal,function() league(n-1) end).Name="LigaAnterior" end
 if n<#C.Circuit then B(header,"›",548,10,58,54,metal,function() league(n+1) end).Name="LigaSeguinte" end
 local belt=C.champion(profile,n)
 L(header,l.name:upper(),236,9,306,31,25,Color3.fromHex(l.color),W.black,true)
 L(header,(belt and "✓  " or "")..l.belt.."   •   "..n.." / "..#C.Circuit,236,40,306,22,16,belt and ice or dim,W.bold,true)
 local tint=Color3.fromHex(f.color)
 local photoH=h-(compact and 112 or 60)
 picture(body,C.foe(i).spec,206,76,224,photoH,tint)
 F(body,206,photoH+73,224,3,tint)
 if champion then W.icon(body,"Belt",382,80,42) end
 L(body,f.name,204,photoH+78,228,33,27,paper,W.black,true)
 L(body,story.style,204,photoH+111,228,24,17,tint,W.bold,true)
 local x=446
 local actionH=step-8
 local actionY=75+3*step
 local statY=actionY-(compact and 63 or 110)
 local ending=epilogue==i
 L(body,ending and (champion and l.belt:upper().." É SEU!" or "RIVAL VENCIDO") or story.title,x,71,294,32,23,hot,W.black)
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
 local first,again=C.Rewards.first[i],C.Rewards.npc[i]
 local bx,by,bw=compact and 201 or x,compact and h+28 or actionY-49,compact and 234 or 294
 L(body,done and "Prêmio da revanche" or "Bônus de primeira vitória",bx,by,bw,23,17,done and ice or hot,W.bold,compact)
 L(body,done and "+"..again[1].." CR   •   +"..again[3].." sucata rara" or "+"..first[1].." CR   •   +"..first[2].." sucata épica",
  bx,by+23,bw,23,17,dim,W.bold,compact)
 if not open then
  L(body,i>C.unlocked(profile) and "Vença "..C.Foes[i-1].name.." para liberar" or reason,x,actionY,294,actionH,18,dim,W.bold,true).TextWrapped=true
 elseif ending and i<#C.Foes then
  focus=B(body,champion and "PRÓXIMA LIGA" or "PRÓXIMO RIVAL",x,actionY,294,actionH,hot,function() go("Campaign",i+1) end)
 else
  focus=B(body,done and "REVANCHE" or (champion and "DISPUTAR CINTURÃO" or "LUTAR"),x,actionY,294,actionH,hot,function() send("Fight","Campaign",i) end)
  focus.Name="Lutar"
 end
end
local function ranking(body,h)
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
local function challenge(body,h)
 L(body,"DESAFIAR NESTE SERVIDOR",338,76,402,28,21,hot,W.black)
 local others={}
 for _,p in Players:GetPlayers() do if p~=Players.LocalPlayer then table.insert(others,p) end end
 if #others==0 then
  L(body,"Nenhum outro jogador neste servidor. Convide um amigo para entrar.",339,170,395,70,19,dim,W.bold,true).TextWrapped=true
  return
 end
 local list=W.make("ScrollingFrame",body,{Name="Jogadores",Position=UDim2.fromOffset(336,109),Size=UDim2.fromOffset(414,h-33),
  CanvasSize=UDim2.fromOffset(0,#others*62),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,
  ScrollBarImageColor3=hot,BorderSizePixel=0,BackgroundTransparency=1})
 for n,p in others do
  local bar=F(list,0,(n-1)*62,404,58,steel,4)
  L(bar,p.DisplayName,12,0,220,58,20,paper,W.bold)
  B(bar,"DESAFIAR",240,2,158,54,hot,function() send("Fight","Invite",p.UserId) end).Name="Desafiar"..p.UserId
 end
end
local function pvp(body,h)
 local rank,nextRank=C.rank(profile.elo)
 local left=F(body,18,76,300,h,steel,10)
 local tint=X.TitleColors[rank] and Color3.fromHex(X.TitleColors[rank]) or ice
 local top=h-120
 W.plate(left,tint)
 W.screenPrint(left,6,6,288,top-8,W.blue,.43)
 W.icon(left,"Belt",13,10,52)
 L(left,rank,72,7,218,33,29,tint,W.black)
 L(left,profile.elo.." pontos",72,38,218,23,19,ice,W.code)
 local low=C.PvP.ranks[1][1]
 for _,r in C.PvP.ranks do if profile.elo>=r[1] then low=r[1] end end
 local track=F(left,14,70,272,7,ink,3)
 F(track,0,0,272*(nextRank and math.clamp((profile.elo-low)/(nextRank[1]-low),.02,1) or 1),7,tint,3)
 L(left,nextRank and (nextRank[1]-profile.elo).." pontos até "..nextRank[2] or "Patente máxima",10,80,280,18,16,dim,W.bold,true)
 L(left,string.format("%d vitórias    /    %d derrotas",profile.pvpWins,profile.pvpLosses),10,98,280,19,16,paper,W.bold,true)
 if top>=165 then
  L(left,"No ranqueado, abandonar a luta vale derrota.",12,122,276,40,16,dim,W.bold,true).TextWrapped=true
 end
 local function choice(name,title,note,x,y,w,color,fn)
  local b=B(left,"",x,y,w,54,color,fn)
  b.Name=name
  local bright=color==ice or color==hot
  L(b,title,6,4,w-12,24,18,bright and ink or paper,W.black,true)
  L(b,note,6,26,w-12,17,14,bright and ink or dim,W.bold,true)
  return b
 end
 focus=choice("Enfileirar","RANQUEADO","Vale pontos. Busca por pontos e peças.",12,h-116,276,ice,function() send("Fight","PvP") end)
 fx.live(focus,paper)
 choice("Casual","CASUAL","Não vale pontos",12,h-58,135,metal,function() send("Fight","PvP","Casual") end)
 choice("Desafio",rivals and "RANKING" or "DESAFIAR",rivals and "Ver placar" or "Não vale pontos",153,h-58,135,metal,function()
  rivals=not rivals
  draw()
 end)
 if rivals then challenge(body,h) else ranking(body,h) end
end
function D.clear()
 if scope then scope:Destroy() end
 scope,focus,mode,drawn,rivals=nil,nil,nil,nil,false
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
 local title=mode=="Home" and "ESCOLHA O DUELO" or "PVP   /   COMPETITIVO"
 local chapter=mode=="Campaign"
 local boss=mode=="Home" and profile.boss
 if boss and boss.hp>0 then
  local b=B(body,"",78,10,366,54,W.red,function() send("Fight","Boss") end)
  b.Name="Chefe"
  L(b,"ENFRENTAR   "..C.Boss.name:upper(),8,4,350,25,19,paper,W.black,true)
  L(b,string.format("Luta de todos. Vida comum: %d%%",math.ceil(boss.hp/boss.max*100)),8,28,350,17,15,paper,W.bold,true)
  fx.live(b,hot)
 elseif not chapter then L(body,title,78,12,mode=="Home" and 360 or 524,46,30,paper,W.black) end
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
 X=X or require(Steel:WaitForChild("Expansao"))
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
