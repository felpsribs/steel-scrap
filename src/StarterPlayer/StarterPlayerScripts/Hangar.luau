-- Oficina em miniatura. A câmera orbita a até 18,1 studs do centro.
-- A geometria fixa fica fora desse raio, exceto o piso e a mesa giratória.
local W=require(script.Parent:WaitForChild("Widgets"))
local F,V,A=CFrame.new,Vector3.new,CFrame.Angles
local H=Color3.fromHex
local iron,slate,steel=H("161F28"),H("293744"),H("465764")
local rust,brass,cyan=H("A55226"),H("FFAA38"),H("83E6EE")
local function build(scene)
	local shop=W.make("Model",scene,{Name="OficinaCompacta"})
	local pivot=F()
	local function part(name,x,y,z,w,h,d,color,rotation,glow,cylinder)
		local p=W.make("Part",shop,{Name=name,Size=V(w,h,d),Anchored=true,CanCollide=false,
			CanTouch=false,CanQuery=false,CastShadow=false,Color=color,
			Material=glow and Enum.Material.Neon or Enum.Material.Metal,
			CFrame=pivot*F(x,y,z)*(rotation or F())})
		if cylinder then p.Shape=Enum.PartType.Cylinder end
		return p
	end
	part("Piso",0,-.69,0,53,.3,53,slate)
	part("Teto",0,17,0,53,1,53,iron)
	for i,diameter in {11,10.7,10.32,9.7,9.55} do
		part("Mesa",0,-.60+i*.106,0,.12,diameter,diameter,
			({iron,rust,iron,brass,steel})[i],A(0,0,math.pi/2),i==4,true)
	end
	for i=0,3 do
		pivot=A(0,i*math.pi/2,0)
		local light=i%2==0 and brass or cyan
		part("Parede",0,8,24,49,18,1,iron)
		part("Persiana",0,5.5,23.3,14,12,.44,slate)
		for j=1,4 do part("Friso",0,2.15*j,23.05,14,.12,.16,iron) end
		part("Ponte rolante",0,12,22.7,48,1.6,1.2,rust)
		part("Trilho",0,11.1,22.5,48,.23,1.65,steel)
		part("Luminária",0,10.8,22.2,9,.23,.54,H("FFDDAB"),nil,true)
		for _,s in {-1,1} do
			part("Pilar",s*8,5.4,22.3,1.4,12,2.1,steel)
			part("Recorte",s*8,5.5,21.2,.88,9.9,.23,iron)
			part("Baliza",s*8,7.1,21.02,.22,5.6,.21,light,nil,true)
			part("Mão francesa",s*10,9.1,21.2,.75,5.45,1,slate,A(0,0,-s*.74))
			part("Tubulação",s*15,7,22,15,.72,.72,steel,nil,false,true)
			part("Retorno",s*14,3.7,22,.61,7,.61,rust)
			part("Armário",s*12,1.6,20.6,5.6,4,2.4,slate)
			part("Painel",s*12,2,19.3,4.8,2.4,.22,iron)
			part("Visor",s*12,2.45,19.16,2.8,.24,.1,cyan,nil,true)
			part("Guia",s*6,-.53,13,.13,.03,17,rust)
			part("Marca",s*1.35,.01,4.18,.56,.035,.18,iron,A(0,s*.31,0))
		end
	end
	return shop
end
return build
