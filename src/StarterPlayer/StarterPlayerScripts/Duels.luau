-- Menu de duelos. O servidor confere cada seleção e decide os resultados.
local Steel=game.ReplicatedStorage:WaitForChild("Steel")
local C=require(Steel:WaitForChild("Config"))
local Robot=require(Steel:WaitForChild("Robot"))
local W=require(script.Parent:WaitForChild("Widgets"))
local Input=game:GetService("UserInputService")
local D={}
local F,L,B=W.frame,W.label,W.button
local ink,steel,metal,hot,ice,paper,dim=W.ink,W.steel,W.metal,W.hot,W.ice,W.paper,W.dim
local scope,screen,profile,send,close,rows,focus
local mode,index,epilogue
local draw
local function go(page,chapter)
 mode,index,epilogue=page,chapter or C.unlocked(profile),nil
 draw()
end
local function back()
 if mode=="Home" then close() else go("Home") end
end
local function picture(parent,spec,x,y,w,h,col)
 local scene=F(parent,x,y,w,h,metal,6)
 W.shade(scene,paper,W.edge)
 for i=1,5 do F(scene,8,math.floor(i*h/6),w-16,1,col).BackgroundTransparency=.85 end
 for i=1,3 do F(scene,12,10*i,4,4,col) end
 local view=W.make("ViewportFrame",scene,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
  Ambient=Color3.fromRGB(165,171,183),LightColor=Color3.fromRGB(255,238,211),LightDirection=Vector3.new(-.6,-.8,1)})
 local world=W.make("WorldModel",view)
 local camera=W.make("Camera",view,{FieldOfView=34})
 camera.CFrame=CFrame.lookAt(Vector3.new(4,5.9,-16.6),Vector3.new(0,3.95,0))
 view.CurrentCamera=camera
 Robot.build(world,CFrame.new(),spec)
end
local function home(body)
 local i=C.unlocked(profile)
 for side=1,2 do
  local solo=side==1
  local x=solo and 20 or 388
  local accent=solo and hot or ice
  local page=solo and "Campaign" or "PvP"
  local card=B(body,"",x,74,352,310,steel,function() go(page) end)
  card.Name=page
  if solo then focus=card end
  W.line(card,W.edge)
  F(card,14,0,324,3,accent)
  L(card,solo and "CAMPANHA" or "PVP",16,12,320,39,34,accent,W.black)
  L(card,solo and "Da Sucata à Cúpula" or "Duelo entre jogadores",16,51,324,25,20,paper,W.bold)
  picture(card,solo and C.foe(i).spec or C.fighter(profile).spec,14,85,324,145,accent)
  local progress=profile.firsts[#C.Foes] and "Final vencida" or ("Capítulo "..i.."  /  "..#C.Foes)
  L(card,solo and progress or (C.rank(profile.elo).."   •   "..profile.elo.." pts"),15,234,322,28,18,dim,W.code,true)
  local bar=F(card,12,265,328,35,accent,4)
  L(bar,solo and "ABRIR CAMPANHA" or "ABRIR COMPETITIVO",0,0,328,35,17,ink,W.black,true)
 end
end
local function campaign(body)
 local i=index
 local f,story=C.Foes[i],C.Story[i]
 local limit=C.unlocked(profile)
 local done=profile.firsts[i]
 for n,rival in ipairs(C.Foes) do
  local current=n==i
  local locked=n>limit
  local y=76+(n-1)*66
  local b=B(body,"",18,y,174,59,current and metal or steel,function() go("Campaign",n) end)
  b.Name="Capitulo"..n
  local col=profile.firsts[n] and ice or (locked and dim or hot)
  if current then W.line(b,hot) end
  F(b,0,7,4,45,col)
  L(b,string.format("%02d   %s",n,rival.name),13,4,155,29,20,current and hot or paper,W.black)
  L(b,profile.firsts[n] and "Vencido" or (locked and "Bloqueado" or "Disponível"),13,32,150,21,16,col,W.bold)
  if current then focus=b end
 end
 L(body,string.format("%d V   /   %d D",profile.campaignWins,profile.campaignLosses),16,344,176,37,18,dim,W.code,true)
 local tint=Color3.fromHex(f.color)
 picture(body,C.foe(i).spec,206,76,224,254,tint)
 F(body,206,327,224,3,tint)
 L(body,f.name,204,335,228,33,27,paper,W.black,true)
 L(body,story.style,204,368,228,24,17,tint,W.bold,true)
 local x=446
 local ending=epilogue==i
 L(body,ending and (i==#C.Foes and "CAMPEÃO DA CÚPULA" or "CAPÍTULO VENCIDO") or story.title,x,73,294,34,23,hot,W.black)
 local desc=L(body,ending and story.after or story.text,x,111,294,96,18,paper,W.bold)
 desc.TextWrapped=true
 desc.TextYAlignment=Enum.TextYAlignment.Top
 for j,p in ipairs({{"Vida",f.hp},{"Dano",f.damage},{"Defesa",f.defense},{"Velocidade",f.speed}}) do
  local xx=x+((j-1)%2)*149
  local yy=211+math.floor((j-1)/2)*30
  local chip=F(body,xx,yy,144,27,steel,3)
  L(chip,p[1],7,0,91,27,16,dim,W.bold)
  L(chip,tostring(p[2]),96,0,45,27,17,paper,W.code,true)
 end
 local bonus=C.Rewards.first[i]
 L(body,done and "Bônus de estreia recebido" or "Bônus de primeira vitória",x,277,294,24,17,done and ice or hot,W.bold)
 L(body,"+"..bonus[1].." CR   •   +"..bonus[2].." sucata épica",x,301,294,26,17,dim,W.bold)
 if i>limit then
  L(body,"Vença "..C.Foes[i-1].name.." para liberar",x,337,294,47,18,dim,W.bold,true)
 elseif ending and i<#C.Foes then
  focus=B(body,"PRÓXIMO CAPÍTULO",x,337,294,47,hot,function() go("Campaign",i+1) end)
 else
  focus=B(body,done and "REVANCHE" or "LUTAR",x,337,294,47,hot,function() send("Fight","Campaign",i) end)
  focus.Name="Lutar"
 end
end
local function pvp(body)
 local rank,nextRank=C.rank(profile.elo)
 local left=F(body,18,76,300,310,steel,6)
 L(left,"SEU RANK",14,12,272,22,16,ice,W.code,true)
 L(left,rank,10,34,280,50,39,paper,W.black,true)
 L(left,profile.elo.." pts",10,86,280,31,23,ice,W.code,true)
 L(left,nextRank and (nextRank[1]-profile.elo.." pts até "..nextRank[2]) or "Rank máximo",10,120,280,26,17,dim,W.bold,true)
 L(left,string.format("%d vitórias    /    %d derrotas",profile.pvpWins,profile.pvpLosses),10,152,280,24,18,paper,W.bold,true)
 F(left,20,185,260,1,W.edge)
 L(left,"A busca considera pontos e peças. Abandonar a luta vale derrota.",15,189,270,54,16,dim,W.bold,true).TextWrapped=true
 focus=B(left,"ENTRAR NA FILA",12,251,276,47,ice,function() send("Fight","PvP") end)
 focus.Name="Enfileirar"
 L(body,"RANKING MUNDIAL",338,76,402,28,21,ice,W.black)
 local info=not rows and "Buscando classificação…" or (rows and rows.message)
 if info or #rows==0 then
  L(body,info or "Ainda não há duelos classificados.",339,177,395,70,19,dim,W.bold,true).TextWrapped=true
 else
  for n,item in ipairs(rows) do
   local bar=F(body,336,109+(n-1)*28,404,26,n%2==1 and steel or ink,2)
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
 scope,focus,mode=nil,nil,nil
end
function draw()
 if scope then scope:Destroy() end
 scope=W.hit(screen,back)
 scope.Name="Duelos"
 scope.Selectable=false
 scope.BackgroundColor3=ink
 scope.BackgroundTransparency=.21
 local body=F(scope,0,0,760,404,ink,9)
 body.AnchorPoint=Vector2.new(.5,.5)
 body.Position=UDim2.fromScale(.5,.5)
 body.Active=true
 local size=screen.AbsoluteSize
 W.make("UIScale",body,{Scale=math.min(1.25,(size.X-12)/760,(size.Y-10)/404)})
 W.line(body,W.edge)
 W.hazard(F(body,16,0,728,5),mode=="PvP" and ice or hot,steel,22)
 local title=mode=="Home" and "ESCOLHA O DUELO" or (mode=="PvP" and "PVP   /   COMPETITIVO" or "DA SUCATA À CÚPULA")
 L(body,title,20,14,570,46,31,paper,W.black)
 B(body,mode=="Home" and "FECHAR" or "VOLTAR",618,14,122,43,metal,back)
 F(body,18,63,724,1,W.edge)
 if mode=="Home" then home(body) elseif mode=="PvP" then pvp(body) else campaign(body) end
 if Input.GamepadEnabled then game:GetService("GuiService").SelectedObject=focus end
end
function D.show(gui,d,fire,finish,page,won)
 screen,profile,send,close=gui,d,fire,finish
 if page then mode,index,epilogue=page,won or C.unlocked(d),won end
 draw()
end
function D.board(list)
 rows=list
 if mode=="PvP" then draw() end
 task.delay(C.PvP.cache,function() if rows==list then rows=nil end end)
end
return D
