-- Política de nomes. O texto do jogador nunca sai do servidor sem o filtro de difusão.
local Names={}
local function approved(text,filter)
	if type(text)~="string" or #text>80 or text:find("[%c#]") then return end
	text=text:match("^%s*(.-)%s*$")
	local n=utf8.len(text)
	if not n or n<2 or n>20 or not text:find("[^%s]") then return end
	local ok,value=pcall(filter,text)
	if ok and value==text then return value end
end
function Names.restore(d,filter)
	local saved=d.savedName
	if not saved then return false end
	local safe=approved(saved,filter)
	if safe and saved==d.savedName then d.robotName=safe return true end
	return false
end
function Names.change(d,text,filter,valid)
	local old=d.savedName
	if old and d.renames<1 then return false,"Você precisa de uma troca de nome." end
	local safe=approved(text,filter)
	if not safe then return false,"Nome não aprovado ou filtro indisponível. Tente de novo." end
	if safe==old then return false,"Esse já é o nome do robô." end
	if not valid() or d.savedName~=old then return false,"Reabra a montagem para confirmar." end
	if old then d.renames-=1 end
	d.savedName,d.robotName=safe,safe
	return true,"Nome confirmado."
end
-- O recibo e o crédito pertencem ao mesmo snapshot. Uma repetição após falha de
-- gravação tenta salvar o mesmo crédito, mesmo que ele já tenha sido utilizado.
function Names.receipt(d,id,save)
	if not d or not d.online or type(id)~="string" or #id<1 or #id>128 then return false end
	if not d.receipts[id] then
		d.receipts[id]=true
		d.renames+=1
	end
	return save()==true
end
return Names
