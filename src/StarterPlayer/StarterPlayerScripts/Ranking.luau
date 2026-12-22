-- Placar da sessão. As ligas são calculadas pelos troféus replicados pelo servidor.
-- v4: o painel é criado uma vez e as linhas são atualizadas no lugar, preservando a
-- rolagem. Toque fora do painel fecha. Telas baixas usam um cabeçalho compacto.
local Players=game:GetService("Players")
local W=require(script.Parent:WaitForChild("Widgets"))
local C=require(game.ReplicatedStorage.Steel.Config)
local F,B=W.frame,W.button
local Ranking={}
local screen,list,waiting
local rows={}
local built,signature
local layout
function Ranking.clear()
	if screen then screen:Destroy() end
	screen,list,waiting,built,signature,layout=nil,nil,nil,nil,nil,nil
	rows={}
end
-- Estado para os testes.
function Ranking.state()
	return {screen=screen,list=list,rows=#rows,layout=layout}
end
function Ranking.draw(gui,close)
	local size=gui.AbsoluteSize
	local key=math.floor(size.X).."x"..math.floor(size.Y)
	-- Mesmo tamanho: o laço de atualização já mantém a lista. Nada é recriado.
	if screen and screen.Parent and built==key then return end
	local reopening=screen~=nil
	local keepY=list and list.CanvasPosition.Y or 0
	Ranking.clear()
	built=key
	local bw=size.X<520 and 380 or 492
	local scale=math.clamp(math.min((size.X-14)/bw,(size.Y-16)/225),.4,1.05)
	local h=math.clamp((size.Y-16)/scale,225,528)
	local compact=h<360
	local minT=math.clamp(math.ceil(12/scale),11,16)
	local function L(parent,txt,x,y,w,hh,s,col,font,center)
		return W.label(parent,txt,x,y,w,hh,math.max(s,minT),col,font,center)
	end
	-- O fundo escurecido é compartilhado. A área fora da chapa continua clicável.
	local dim=W.hit(gui,close)
	dim.Name="RankingServidor"
	dim.ZIndex=3
	dim:SetAttribute("KitRole","panel")
	screen=dim
	local body=F(dim,0,0,bw,h,W.ink,9)
	body.Name="Chapa"
	body.Active=true
	local scaler=W.make("UIScale",body,{Scale=scale})
	body.AnchorPoint=Vector2.new(.5,.5)
	body.Position=UDim2.fromScale(.5,.5)
	W.plate(body,W.hot)
	W.icon(body,"Cup",9,4,49)
	L(body,"LIGAS",62,6,bw-278,46,32,W.paper,W.title or W.black)
	L(body,"NESTE SERVIDOR",bw-208,6,148,46,16,W.ice,W.code,true)
	B(body,"×",bw-55,8,46,46,W.red,close)
	local rw=bw-30
	local nameW=math.floor(rw*.42)
	local lx=46+nameW+4
	local lgW=math.floor(rw*.25)
	local nx=lx+lgW+4
	local nW=rw-nx-4
	local listY,rh
	if compact then
		-- Ligas em uma linha só para sobrar espaço para a lista.
		local cw=math.floor((bw-24)/#C.Leagues)
		for i,league in ipairs(C.Leagues) do
			L(body,league[2].." "..league[1].."+",12+(i-1)*cw,54,cw-4,22,15,i==#C.Leagues and W.hot or W.paper,W.code,true)
		end
		F(body,12,79,bw-24,1,W.edge)
		L(body,"POS.",14,81,40,22,15,W.dim,W.code,true)
		L(body,"BOXEADOR",56,81,nameW,22,14,W.dim,W.code)
		L(body,"LIGA",lx+12,81,lgW,22,14,W.dim,W.code,true)
		L(body,"TROFÉUS",nx+12,81,nW,22,14,W.dim,W.code,true)
		listY,rh=106,44
	else
		local cw=math.floor((bw-24)/#C.Leagues)
		for i,league in ipairs(C.Leagues) do
			local x=12+(i-1)*cw
			L(body,league[2],x,58,cw-2,22,15,W.paper,W.bold,true)
			L(body,league[1].."+",x,79,cw-2,22,16,W.hot,W.code,true)
		end
		F(body,12,106,bw-24,1,W.edge)
		L(body,"POS.",14,110,40,29,15,W.dim,W.code,true)
		L(body,"BOXEADOR",56,110,nameW,29,14,W.dim,W.code)
		L(body,"LIGA",lx+12,110,lgW,29,14,W.dim,W.code,true)
		L(body,"TROFÉUS",nx+12,110,nW,29,14,W.dim,W.code,true)
		listY,rh=142,49
	end
	list=W.make("ScrollingFrame",body,{BackgroundTransparency=1,Position=UDim2.fromOffset(10,listY),
		Size=UDim2.fromOffset(bw-20,h-listY-12),ScrollBarThickness=4,ScrollBarImageColor3=W.ice,BorderSizePixel=0,
		CanvasSize=UDim2.fromOffset(0,0)})
	local listH=h-listY-12
	layout={compact=compact,scale=scale,width=bw,height=h,rows=listH/rh,minText=minT}
	local function row(i)
		local r=rows[i]
		if r then return r end
		local frame=F(list,2,(i-1)*rh+1,rw,rh-5,W.steel,9)
		local mark=F(frame,0,5,4,rh-15,W.ice)
		r={frame=frame,mark=mark,
			pos=L(frame,"",5,0,38,rh-5,18,W.dim,W.code,true),
			name=L(frame,"",46,0,nameW,rh-5,17,W.paper),
			league=L(frame,"",lx,0,lgW,rh-5,16,W.dim,W.bold,true),
			score=L(frame,"",nx,0,nW,rh-5,19,W.paper,W.code,true)} -- RobotoMono: o zero da Sarpanch parecia um bloco
		rows[i]=r
		return r
	end
	local mine=list
	local function update()
		local entries={}
		for _,player in ipairs(Players:GetPlayers()) do
			local stats=player:FindFirstChild("leaderstats")
			local value=stats and stats:FindFirstChild("Troféus")
			if value then table.insert(entries,{player=player,n=value.Value}) end
		end
		table.sort(entries,function(a,b)
			if a.n==b.n then return a.player.UserId<b.player.UserId end
			return a.n>b.n
		end)
		local parts={}
		for _,u in ipairs(entries) do table.insert(parts,u.player.UserId..":"..u.n..":"..u.player.DisplayName) end
		local sig=table.concat(parts,",")
		if sig==signature then return end
		signature=sig
		-- Atualiza as linhas existentes. A posição da rolagem é mantida.
		local y=list.CanvasPosition.Y
		if #entries==0 then
			if not waiting then waiting=L(list,"Aguardando os perfis...",0,0,rw,44,16,W.dim,W.bold,true) end
		elseif waiting then
			waiting:Destroy()
			waiting=nil
		end
		for i,u in ipairs(entries) do
			local r=row(i)
			local own=u.player==Players.LocalPlayer
			r.frame.BackgroundColor3=own and W.metal or (i%2==0 and W.ink or W.steel)
			r.mark.Visible=own
			r.pos.Text=string.format("%02d",i)
			r.pos.TextColor3=i==1 and W.hot or W.dim
			r.name.Text=u.player.DisplayName
			r.name.TextColor3=own and W.ice or W.paper
			r.league.Text=C.league(u.n)
			r.score.TextColor3=i==1 and W.hot or W.paper
			r.score.Text=tostring(u.n)
		end
		for i=#rows,#entries+1,-1 do
			rows[i].frame:Destroy()
			rows[i]=nil
		end
		local canvas=#entries*rh
		list.CanvasSize=UDim2.fromOffset(0,canvas)
		list.CanvasPosition=Vector2.new(0,math.clamp(y,0,math.max(0,canvas-listH)))
	end
	update()
	list.CanvasPosition=Vector2.new(0,math.clamp(keepY,0,math.max(0,list.CanvasSize.Y.Offset-listH)))
	if not reopening then W.reveal(nil,0,scaler,scale) end
	task.spawn(function()
		while dim.Parent and list==mine do update() task.wait(2) end
	end)
end
return Ranking
