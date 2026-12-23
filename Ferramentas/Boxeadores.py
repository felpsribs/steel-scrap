"""Blender 5.2 em modo background, na raiz. Um objeto por pivô do Robot.
Coordenadas locais em studs (Y vertical, frente -Z). A malha usa a mesma
triangulação e os mesmos índices de tinta no arquivo editável e no jogo.
"""
import bpy
import bmesh
from mathutils import Vector, Matrix
from math import pi, sin, cos, tau
from pathlib import Path
from base64 import b64encode
from struct import pack
from random import Random

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'NONE'
out = Path("Arte/Robos")
out.mkdir(exist_ok=True)
# Nome, largura nos ombros e quadris, pescoço, cores da carenagem, luva, friso e óptica.
designs = [
    ("Rebite", 1.77, .72, 1.50, -.30, "B3BCC2 905D41 C68658 BEF5FF"),
    ("Ressaca", 1.90, .78, 1.70, -.21, "569FAE 99563F E8B046 83FBFF"),
    ("Onix", 1.77, .72, 1.50, -.30, "282736 383543 CFD5E2 C6FF38"),
    ("Centuriao", 1.58, .62, 1.74, -.21, "EDAB22 A01937 FFE480 FFF09B"),
    ("Shogun", 1.90, .78, 1.70, -.21, "4942A2 373489 FFBD43 FFE297"),
    ("Fornalha", 1.90, .78, 1.70, -.21, "B72D39 37333B EF672A FF972C"),
    ("Bastiao", 2.01, .82, 1.56, -.24, "2662A1 828993 87C3FC FF524D"),
]
P, G, T, E, D, F, S, L, K = range(9)
sides = (-1, 1)
basis = Matrix(((-1,0,0),(0,0,1),(0,1,0)))
wear = Random(714)

def xyz(v):
    return tuple(round(a*2048) for a in v)

def begin(name, pos, angle=0, tilt=0):
    global points, faces, colors, pivot, location, orient
    points, faces, colors = [], [], []
    pivot, location = name, Vector(pos)
    orient = Matrix.Rotation(angle,3,'Z') @ Matrix.Rotation(tilt,3,'X')

def finish():
    global total
    mesh = bpy.data.meshes.new(pivot)
    mesh.from_pydata([basis @ Vector(p)/2048 for p in points], [], faces)
    for m in materials:
        mesh.materials.append(m)
    for f, c in zip(mesh.polygons,colors):
        f.material_index = c
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges), pivot
    assert all(f.calc_area()>1e-7 for f in bm.faces), pivot
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(robot+"."+pivot, mesh)
    group.objects.link(obj)
    obj.location = offset + basis @ location
    obj.rotation_euler = (basis @ orient @ basis.transposed()).to_euler()
    tris = len(mesh.polygons)
    assert tris < 20000 and len(mesh.vertices)<65536
    total += tris
    data.extend(pack('<B',len(pivot.encode()))+pivot.encode())
    data.extend(pack('<HH',len(mesh.vertices),tris))
    for v in mesh.vertices:
        data.extend(pack('<hhh',*xyz(basis.transposed() @ v.co)))
    for f in mesh.polygons:
        data.extend(pack('<HHHB',*f.vertices, f.material_index))

def loft(rows, color, edge=None):
    n = len(rows[0])
    start = len(points)
    for i,row in enumerate(rows):
        a = start+i*n
        points.extend(xyz(p) for p in row)
        if i:
            for j in range(n):
                k = (j+1)%n
                faces.append((a+j-n,a+k-n,a+k,a+j))
                colors.append(edge if edge is not None and i==len(rows)-1 else color)
        if i==0 or i==len(rows)-1:
            faces.append(tuple(range(a,a+n)))
            colors.append(color)

# Seções de chapa dobrada e fundida. Cada anel define altura, raios, recuo e desvio.
def shell(c, rows, cut=.57, edge=None):
    ring = [(-cut,-1),(cut,-1),(1,-cut),(1,cut),(cut,1),(-cut,1),(-1,cut),(-1,-cut)]
    loft([[(x+u*w,y,z+v*d) for u,v in ring] for y,w,d,z,x in rows],c,edge)

def slab(c,x,y,z,w,h,d, bevel=.045):
    a,b,t=w/2,h/2,d/2
    r=min(bevel,a*.45,b*.45,t*.45)
    shell(c,[(y-b,a-r,t-r,z,x),(y-b+r,a,t,z,x),
             (y+b-r,a,t,z,x),(y+b,a-r,t-r,z,x)],.74)

def plate(c, outline, z, depth=.15, lip=.09, edge=None):
    # Contorno livre, ressalto ao redor do painel frontal, espelhado por lado.
    cx,cy=[sum(v)/len(v) for v in zip(*outline)]
    rows=[[(cx+(x-cx)*s,cy+(y-cy)*s,h) for x,y in outline]
          for h,s in [(z+depth,1),(z+depth*.28,1),(z,1-lip)]]
    loft(rows,c,edge)
    # Riscos curtos em baixo relevo junto às arestas de ataque.
    if c not in (P,G,S) or depth<.20 or z>0:
        return
    front=rows[-1]
    for a,b in zip(front,front[1:]+front[:1]):
        a,b=Vector(a),Vector(b)
        u=b-a
        if u.length<.24 or wear.random()>(.81 if k in (0,1,3,5,6) else .2):
            continue
        p=a+u*wear.uniform(.15,.77)
        v=Vector((cx,cy,z))-p
        for j in range(wear.choice([1,2,3])):
            q=p+u*(j*.063)+v*wear.uniform(.015,.085)
            t=u.normalized()*wear.uniform(.023,.089)
            d=v.normalized()*wear.uniform(.01,.039)
            chip=[q,q+t+d*.31,q+t*.51+d,q+d*.62-t*.09]
            loft([[(x,y,z+h) for x,y,_ in chip] for h in [.003,-.006]],wear.choice([F,S,L]))

def pin(c,a,b,r,n=10,r2=None):
    a,b=Vector(a),Vector(b)
    axis=(b-a).normalized()
    u=axis.orthogonal().normalized()
    v=axis.cross(u)
    ring=[u*cos(tau*j/n)+v*sin(tau*j/n) for j in range(n)]
    loft([[p+t*d for d in ring] for p,t in [(a,r),(b,r2 or r)]],c)

def disc(c,x,y,z,r,d=.06,n=12):
    pin(c,(x,y,z+d/2),(x,y,z-d/2),r,n)

def tube(c,y0,y1,r,r2=None,z=0,n=12):
    pin(c,(0,y0,z),(0,y1,z),r,n,r2)

def joint(y,r,w,s):
    for c,d,x0,x1 in [(D,r,-w,w),(S,r*.78,w,w+.055),(F,r*.57,w+.055,w+.09),(L,r*.27,w+.09,w+.115)]:
        pin(c,(s*x0,y,0),(s*x1,y,0),d,12)

def head():
    begin("Pescoço",(0,5.74+neck,nz))
    tube(D,-.65,.24,.30)
    tube(S,-.51,-.43,.34)
    shell(F,[(-.38,.26,.31,-.045,0),(-.15,.385,.39,0,0),(.39,.46,.44,.015,0),(.65,.34,.35,.02,0)],.65)
    plate(K,[(-.27,-.26),(.27,-.26),(.41,.43),(-.41,.43)],-.472,.22)
    for s in sides:
        pin(S,(s*.365,.18,.04),(s*.48,.18,.04),.20,12)
        pin(D,(s*.48,.18,.04),(s*.51,.18,.04),.135)
    if k==0:
        shell(G,[(.38,.47,.52,0,0),(.44,.485,.545,0,0),(.67,.424,.455,0,0),(.79,.27,.33,0,0)],.68,L)
        for j in range(-4,5):
            pin(F,(j*.063,-.25,-.48),(j*.088,.39,-.48),.013,4)
        for j in range(8):
            a=.26+.016*j
            pin(S,(-a,j*.08-.21,-.488),(a,j*.08-.21,-.488),.011,4)
        slab(S,0,-.285,-.446,.57,.067,.12)
        slab(F,0,.41,-.54,.71,.046,.05)
    else:
        shell(D if k==5 else P,[(.31,.51,.53,0,0),(.41,.50,.55,0,0),(.65,.41,.42,0,0),(.75,.27,.31,.02,0)],.48,S)
        for s in sides:
            plate(P,[(s*x,y) for x,y in [(.14,-.32),(.36,-.18),(.44,.19),(.23,.045)]],-.54,.3)
            plate(T if k in (1,3,4) else S,[(0,.23),(s*.48,.35),(s*.39,.43),(0,.31)],-.57)
        plate(G if k==5 else F,[(-.17,-.31),(.17,-.31),(.235,-.04),(0,.15),(-.235,-.04)],-.58,.19)
        for i in range(3):
            slab(S if k!=4 else P,0,-.20+i*.078,-.586,.28+i*.025,.035,.05)
    if k in (1,2):
        for i in (-1,0,1):
            x=i*.205
            shell(S if k==2 else G,[(.38,.074,.48,0,x),(.67,.096,.45,.01,x),(.83-abs(i)*.07,.055,.29,.04,x)],.65)
    if k==3:
        for i in range(-5,6):
            pin(G if i%3 else D,(0,.675,.084*i),(0,1.31-.011*i*i,.153*i),.075,6,.104)
        plate(T,[(-.10,.51),(0,.72),(.10,.51),(.057,-.11),(0,-.20),(-.057,-.11)],-.614)
    if k==4:
        for i in range(4):
            r=.526-.10*i
            shell(P,[(.37+i*.15,r,r,0,0),(.62+i*.15,r-.125,r-.12,.09,0)],.42)
        pin(P,(0,.96,.06),(0,1.28,.12),.14,8,.012)
        for j in range(3):
            slab(P,0,-.25+j*.105,-.61,.38+j*.08,.066,.075)
    if k==5:
        shell(F,[(.27,.58,.61,.02,0),(.36,.55,.62,.02,0),(.64,.45,.51,.02,0),(.785,.3,.36,.02,0)],.65)
        slab(T,0,.255,-.605,.76,.04,.05)
    if k==6:
        disc(S,0,.465,-.545,.156)
        disc(D,0,.465,-.582,.119)
        disc(E,0,.465,-.614,.064)
    # O jogo substitui estas lentes por luzes ligadas ao nocaute.
    for s in sides:
        if k==0:
            disc(E,s*.161,.169,-.527,.087,.054,16)
        else:
            plate(E,[(s*.055,.135),(s*.33,.245),(s*.30,.15),(s*.09,.084)],-.554,.045)
    finish()

def trunk():
    begin("Tronco",(0,5.74,0))
    tube(F,-1.92,.05,.43,.58)
    for i in range(5):
        tube(T if k==5 else S if i==1 else F,-1.63+i*.177,-1.54+i*.177,.58+.038*i)
    shell(D,[(-1.13,.57,.5,0,0),(-.48,.95,.585,0,0),(.52,1.34,.71,0,0),
             (.89,1.3,.63,.02,0),(1.14,.63,.44,.02,0)],.53)
    pin(F,(-width,.59,0),(width,.59,0),.34,12)
    tube(F,.95,1.34,.45,.34)
    for s in sides:
        def panel(c,points,z,depth=.22,lip=.10,edge=None):
            plate(c,[(s*x,y) for x,y in points],z,depth,lip,edge)
        pin(S,(s*.50,-1.6,.08),(s*.94,-.45,.04),.084,8)
        pin(F,(s*.72,-1.15,.08),(s*.97,-.44,.04),.157,8)
        pin(S,(s*.29,1.13,.19),(s*1.61,.64,.13),.093,8)
        for i in range(3):
            pin(F,(s*.29,-.74+i*.22,-.38),(s*(.84+i*.15),-.55+i*.26,-.30),.16,8)
        if k==0:
            panel(P,[(.045,.23),(1.15,.33),(1.30,.96),(.23,1.01),(.055,.84)],-.865,.43,.08)
            panel(S,[(.09,1.03),(1.27,.99),(1.16,1.17),(.26,1.11)],-.75,.48)
            for i in range(2):
                a=.10-i*.46
                panel(P if not i else S,[(.04,a),(.85-i*.17,a+.06),(.61-i*.19,a-.36),(.04,a-.423)],-.752+.077*i,.31)
            disc(F,s*1.025,.77,-.868,.054,.045,8)
            disc(F,s*.22,.37,-.868,.046,.045,8)
        elif k==1:
            panel(P,[(.02,.28),(.13,.97),(.8,1.23),(1.29,1.01),(1.52,.33),(.93,-.09),(.31,-.05)],-.94,.68,.26)
            panel(T,[(.20,.55),(.34,.66),(.83,.68),(.99,.81),(.85,.56),(.36,.54),(.21,.41)],-.959,.044)
            for i in range(3):
                y=-.13-.28*i
                panel(P,[(0,y),(.91-.12*i,y+.09),(.7-.12*i,y-.19),(0,y-.24)],-.72+i*.04)
        elif k==2:
            panel(P,[(0,.94),(.59,1.13),(1.38,1.04),(1.32,.61),(.64,.48),(.11,-.54),(0,-.56)],-.84,.44)
            panel(T,[(.15,-.56),(.46,.25),(.88,.63),(1.37,.7),(1.32,.26),(.98,.20),(.45,-.64)],-.877,.42,.09,L)
            for i in range(3):
                panel(S,[(.42,-.79+.18*i),(.85,-.44+.18*i),(.87,-.33+.18*i),(.42,-.68+.18*i)],-.68)
        elif k==3:
            panel(P,[(.015,.91),(1.17,1.16),(1.27,.36),(.64,.12),(.12,.24)],-.842,.43,.15,T)
            for i in range(3):
                x=.8+.115*i
                panel(F,[(x,.38),(x+.051,.41),(x-.073,.7),(x-.115,.69)],-.856,.08)
            for i in range(4):
                y=.22-.32*i
                panel(P,[(0,y),(.77-.144*i,y+.06),(.575-.144*i,y-.25),(0,y-.31)],-.827+i*.05)
        elif k==4:
            panel(P,[(0,.95),(1.49,1.29),(1.32,.45),(0,.62)],-.862,.49)
            for i in range(5):
                a=.49-.267*i
                w=1.34-.124*i
                panel(P,[(0,a),(w,a-.206),(w-.11,a-.44),(0,a-.205)],-.91+i*.055,.45)
                panel(T,[(0,a),(w,a-.206),(w-.025,a-.253),(0,a-.049)],-.925+i*.055,.064)
            # Filetes de latão em losango sobre a laca.
            panel(T,[(.48,.78),(.76,1.032),(1.02,.78),(.76,.535)],-.915,.094)
            panel(P,[(.62,.78),(.76,.922),(.90,.78),(.76,.645)],-.94,.037)
        elif k==5:
            panel(P,[(0,.99),(.68,1.23),(1.37,.97),(.79,.54),(.52,-.46),(0,-.74)],-.87,.43)
            panel(G,[(.21,-.81),(.86,-.36),(1.01,.49),(.64,.32)],-.76,.38)
            for i in range(3):
                pin(T,(s*(.79+.09*i),-.48,-.32),(s*(1.23+.09*i),.58,-.15),.036,6)
            disc(T,s*.244,.11,-.92,.231,.14,16)
            disc(D,s*.244,.11,-1,.167)
            disc(E,s*.244,.11,-1.035,.082)
        else:
            panel(P,[(0,.98),(1.35,1.09),(1.41,.29),(1.10,-.36),(.43,-.67),(0,-.64)],-.98,.66,.13)
            panel(P,[(.085,1.01),(1.36,1.19),(1.26,.82),(.02,.63)],-1.04,.34)
            panel(S,[(0,-.78),(1.05,-.43),(.97,-.59),(0,-.89)],-.9)
            pin(S,(s*.19,-1.61,-.47),(s*1.05,-.52,-.41),.058)
            pin(F,(s*.73,-1.64,-.47),(s*.10,-.98,-.56),.075)
            pin(P,(s*.45,1.35,.55),(s*1.81,.94,.17),.44,8)
            for x,y in [(.26,.84),(.92,.93)]:
                disc(L,s*x,y,-1.06,.056,.038,8)
        # Costas com linha de combustível, longarina e tampa de inspeção.
        pin(D,(s*.44,-1.46,.45),(s*1.16,.24,.46),.122)
        pin(S,(s*.28,-1.29,.564),(s*.73,.1,.67),.064)
        panel(P,[(.25,.74),(.99,1.09),(1.33,.34),(1.03,-.55),(.37,-.98)],.42,.36,.14)
    if k==5:
        disc(T,0,-.292,-.925,.24,.13,16)
        disc(D,0,-.292,-.995,.17)
        disc(E,0,-.292,-1.046,.088)
    if k==3:
        plate(T,[(-.31,.73),(.31,.73),(.24,.25),(0,.16),(-.24,.25)],-.891)
    if k in (0,1,5):
        for i,(c,r) in enumerate([(D,.745),(S,.673),(F,.60),(L,.52),(K,.47)]):
            disc(c,0,.26,.756+i*.067,r,.115,24)
        for j in range(10):
            a=tau*j/10
            pin(G if k==0 else T,(.15*cos(a),.26+.15*sin(a),1.072),
                (.456*cos(a+.34),.26+.456*sin(a+.34),1.065),.045,5)
        disc(S,0,.26,1.095,.244,.139,12)
        disc(F,0,.26,1.171,.158)
        disc(T,0,.26,1.206,.087)
        for i in range(8):
            a=tau*i/8
            disc(L,.618*cos(a),.26+.618*sin(a),.904,.039,.07,6)
    else:
        slab(P,0,.34,.73,1.42,1.28,.39)
        for i in range(5):
            slab(F,0,i*.181-.083,.95,1.03,.105,.108)
    finish()
    begin("Quadril",(0,3.71,0))
    shell(F,[(-.31,.51,.40,0,0),(.10,.92,.53,0,0),(.34,.78,.45,0,0)])
    shell(P,[(.12,.93,.56,0,0),(.32,1.02,.58,0,0),(.415,.86,.49,0,0)])
    plate(P,[(-.39,.23),(.39,.23),(.19,-.395),(-.19,-.395)],-.618,.235)
    slab(T,0,.16,-.626,.41,.087,.08)
    finish()

def limbs(s):
    side = 'Left' if s<0 else 'Right'
    size=[.93,1.06,1,.84,1.07,1,1.16][k]
    shoulder=Vector((s*width,6.33,0))
    begin(side+"Shoulder",shoulder,s*.206)
    elbow=shoulder+orient@Vector((0,-1.68,0))
    joint(0,.493,.494,s)
    tube(F,-1.54,-.216,.264,.37)
    pin(S,(s*.30,-1.386,.16),(s*.39,-.36,.23),.086,8)
    if k not in (4,5):
        shell(P,[(-1.27,.234,.262,-.056,s*.083),(-.59,.439,.401,-.03,s*.05),
                 (-.34,.383,.34,0,0)],.54,S)
        for i in range(2):
            disc(F,s*.18,-.69-.18*i,-.41+i*.03,.047,.054,6)
    else:
        for i in range(5):
            tube(F if k==4 else S,-1.25+.171*i,-1.19+.171*i,.338)
    if k==2:
        shell(P,[(-.19,.702,.644,0,s*.11),(-.07,.831,.75,0,s*.14),
                 (.36,.741,.66,0,s*.06),(.63,.446,.48,0,0)],.52)
        shell(T,[(-.31,.67,.617,0,s*.12),(-.2,.77,.676,0,s*.125)],.5)
    elif k==6:
        shell(P,[(-.62,.713,.64,0,s*.13),(-.121,.873,.821,0,s*.108),
                 (.465,.807,.776,0,0),(.79,.51,.61,0,0),(.896,.38,.46,0,0)],.61,S)
        pin(F,(s*.79,0,0),(s*.984,0,0),.51,12)
        pin(S,(s*.984,0,0),(s*1.03,0,0),.30,12)
        pin(P,(s*1.03,0,0),(s*1.09,0,0),.221,12)
    else:
        a=.655*size
        shell(P,[(-.265,a,.621,0,s*.09),(.057,a*1.07,.686,0,s*.065),
                 (.39,a*.973,.62,0,s*.026),(.596,a*.772,.498,0,0),
                 (.714,a*.354,.301,0,0)],.45,S if k==0 else P)
        if k==4:
            tube(T,-.316,-.246,.716)
            for j in range(3):
                tube(P,-.46-j*.16,-.362-j*.16,.639-j*.046)
        if k==5:
            for i in range(2):
                pin(P,(s*(.46+.192*i),.075,0),(s*(.61+.215*i),.54,0),.599-.064*i,10,.49-.068*i)
        if k in (1,3):
            pin(G,(s*a,.03,0),(s*(a+.148),.03,0),.338,12)
            pin(T,(s*(a+.148),.03,0),(s*(a+.193),.03,0),.192,12)
    finish()
    begin(side+"Elbow",elbow,-s*.126,.19)
    wrist=elbow+orient@Vector((0,-2.13,0))
    joint(0,.327,.37,s)
    tube(F,-1.995,-.127,.25,.31)
    for j in sides:
        pin(S,(j*.26,-1.67,.205),(j*.26,-.42,.205),.072,8)
    if k==1:
        for i in sides:
            pin(S,(i*.226,-1.832,-.213),(i*.226,-.38,-.213),.083,8)
            pin(P,(i*.226,-1.21,-.213),(i*.226,-.50,-.213),.132,8)
    elif k in (4,5):
        tube(G if k==5 else P,-1.78,-.43,.59,.369)
        for i in range(9 if k==5 else 3):
            tube(T if k==5 and i%3==0 else F if k==5 else P,-1.77+.135*i,-1.688+.135*i,.63-i*.022)
    else:
        shell(P if k!=2 else T,[(-1.57,.35*size,.343,0,0),(-1.47,.403*size,.421,0,0),
              (-.638,.50*size,.493,0,0),(-.41,.401*size,.401,0,0)],.55,F)
        for i in range(3):
            disc(F,0,-.79-i*.176,-.49+.018*i,.054,.046,8)
    tube(G,-1.84,-1.52,.45*size,.42*size)
    tube(S,-.49,-.382,.504*size)
    finish()
    begin(side+"Wrist",wrist,s*.16,-.61)
    w=size*(1.05 if k==5 else .91)
    slab(D,0,0,.016,1.03*w,.887*w,1.02*w)
    shell(G,[(-.366*w,.506*w,.471*w,.013,0),(.24*w,.603*w,.617*w,-.04,0),
             (.49*w,.503*w,.506*w,.016,0)],.76)
    for i in range(4):
        x=(i-1.5)*.276*w
        slab(S if k==6 else G,x,.012,-.58*w,.261*w,.619*w,.33*w)
        if k==6:
            for j in (-1,0,1):
                disc(L,x,j*.196,-.756*w,.083,.081,4)
        else:
            disc(F,x,-.133*w,-.759*w,.063,.046,8)
    if k==5:
        for i in range(5):
            slab(F,0,-.33+.162*i,-.034,1.284, .072,1.446)
    slab(G,-s*.545*w,-.118,-.145,.321*w,.537*w,.632*w)
    pin(F,(s*.53*w,0,0),(s*.645*w,0,0),.261)
    pin(T,(s*.645*w,0,0),(s*.661*w,0,0),.135)
    finish()
    hip=Vector((s*hips,3.69,0))
    begin(side+"Hip",hip,s*.09,.053)
    knee=hip+orient@Vector((0,-1.63,0))
    joint(0,.432,.395,s)
    tube(F,-1.52,-.11,.312,.377)
    shell(P if k!=5 else G,[(-1.369,.335,.319,-.051,s*.09),(-1.101,.432*size,.428,-.058,s*.046),
          (-.493,.495*size,.505,-.026,0),(-.351,.436*size,.42,0,0)],.59,S)
    if k==4:
        for i in range(6):
            tube(P,-1.39+i*.161,-1.286+i*.161,.583-i*.009)
    else:
        pin(S,(s*.327,-1.36,.166),(s*.43,-.405,.16),.077,8)
        for t in (-1,1):
            disc(F,t*.173,-.632,-.529,.048,.071,8)
        if k in (2,3,6):
            for i in range(3):
                slab(D,0,-.66-i*.159,-.528+.018*i,.43,.065,.092)
    finish()
    begin(side+"Knee",knee,s*.09,-.053)
    ankle=knee+orient@Vector((0,-1.61,0))
    joint(0,.348,.423,s)
    tube(F,-1.54,-.115,.249,.298)
    for j in sides:
        pin(S,(j*.216,-1.419,.167),(j*.265,-.261,.214),.078,8)
        pin(F,(j*.216,-1.419,.167),(j*.23,-.93,.175),.111,8)
    plate(G if k==3 else P,[(-.356,.235),(.35,.235),(.42,-.046),(.234,-.362),
                            (-.246,-.362),(-.421,-.04)],-.51,.31,.21,S)
    if k==6:
        for j in (-1,0,1):
            disc(L,.175*j,-.086,-.529,.072,.061,4)
    if k in (4,6):
        for i in range(3):
            tube(P,-1.33+i*.144,-1.244+i*.144,.37)
    else:
        c=G if k in (0,3) else P
        plate(c,[(-.323,-.354),(.323,-.354),(.375,-.702),(.14,-1.37),(-.14,-1.37),(-.375,-.702)],-.45,.353,.23)
        plate(F if k!=0 else S,[(-.122,-.58),(.121,-.58),(.055,-1.23),(-.055,-1.23)],-.468,.073)
    if k in (0,1,5):
        for j in range(6):
            pin(S,(s*.326,-.62-.094*j,.136),(s*.326,-.57-.094*j,.136),.144,8)
    finish()
    begin(side+"Ankle",(ankle.x,.47,ankle.z))
    joint(0,.31,.354,s)
    shell(K,[(-.47,.466,.945,-.25,0),(-.335,.509,.945,-.25,0),(-.26,.481,.889,-.25,0)],.73)
    shell(G if k in (0,3) else P,[(-.295,.475,.926,-.25,0),(-.093,.459,.919,-.25,0),
          (.064,.411,.748,-.19,0),(.196,.346,.506,.02,0)],.74,S)
    for i in range(3):
        slab(F if k!=6 else S,0,-.032+i*.085,-.966+i*.185,.618,.122,.171)
    finish()

# Ferramentas em coordenadas do respectivo motor, não no espaço do cenário.
# O ângulo da lâmina acompanha a rotação Z da broca. O pistão corre em -Z.
def equipment():
    global group, offset
    group=bpy.data.collections.new(robot+" • peças")
    scene.collection.children.link(group)
    offset=Vector(((k-3)*3.45,0,29))
    w=[.93,1.06,1,.84,1.07,1,1.16][k]
    facets=[12,10,8,6,16,12,8][k]
    ribs=[2,3,1,2,4,5,3][k]
    accent=G if k in (0,3) else T
    def flange(z,r,depth,c):
        disc(c,0,0,z,r*w,depth,facets)
    def seam(z,r):
        for i in range(ribs):
            flange(z+.065*i,r-.012*i,.041,accent if i==0 or k!=5 else F)
    def bolts(z,r,n):
        for i in range(n):
            a=tau*i/n
            disc(S,r*w*cos(a),r*w*sin(a),z,.04,.043,6)
    begin("Engate",(0,0,.72),0,-.25)
    flange(.093,.33,.43,F)
    flange(-.091,.467,.321,P)
    flange(-.243,.493,.079,S)
    flange(-.314,.431,.093,D)
    for i in sides:
        pin(S,(i*.338,0,0),(i*.493*w,0,0),.194,10)
        pin(accent,(i*.492*w,0,0),(i*.536*w,0,0),.12,8)
    finish()
    begin("Broca",(0,0,.72),0,-.25)
    flange(-.411,.478,.25,F)
    flange(-.516,.589,.352,P)
    seam(-.664,.601)
    flange(-.734,.524,.096,D)
    flange(-.778,.477,.055,S)
    bolts(-.809,.409,facets//2)
    # Dois gumes contínuos de aço, com perfil triangular e folga na ponta.
    pin(F,(0,0,-.798),(0,0,-2.34),.352*w,16,.012)
    for start in (0,pi):
        rows=[]
        for j in range(27):
            u=j/26
            a=u*tau*(1.32+.085*ribs)+start
            z=-.87-1.39*u
            r=(.464*(1-u)+.031)*w
            rows.append([(r*f*cos(a),r*f*sin(a),z+b*r) for f,b in
                         [(.59,.165),(1,.012),(.92,-.081),(.59,-.265)]])
        loft(rows,L if k in (0,1,6) else S)
    finish()
    begin("Marreta",(0,-2.32,.49),0,-.16)
    flange(-.36,.432,.38,F)
    slab(G,0,0,-.882,1.412*w,1.31*w,1.068,.129)
    slab(P,0,0,-.839,1.535*w,.877*w,1.091,.11)
    slab(D,0,0,-1.41,1.61*w,1.46*w,.223)
    slab(S,0,0,-1.571,1.582*w,1.426*w,.16)
    for i in sides:
        pin(D,(i*.7*w,0,-.866),(i*.838*w,0,-.866),.372*w,facets)
        pin(T,(i*.838*w,0,-.866),(i*.873*w,0,-.866),.224*w,facets)
        for j in sides:
            disc(F,i*.612*w,j*.518*w,-1.656,.084,.061,6)
    for i in range(ribs+1):
        x=(i-ribs/2)*1.0*w/ribs
        slab(P,x,0,-1.664,.689*w/(ribs+1),.877*w,.067)
    finish()
    begin("Pistao",(0,-4.53,.48),0,-.12)
    flange(-.331,.29,1.076,S)
    flange(-.72,.46,.166,F)
    seam(-.812,.497)
    slab(P,0,0,-1.021,1.19*w,.995*w,.406,.074)
    for i in sides:
        slab(G,i*.468*w,0,-1.131,.302*w,1.015*w,.362,.064)
        for j in sides:
            disc(L,i*.468*w,j*.31*w,-1.323,.072,.051,8)
    flange(-1.231,.396,.125,F)
    flange(-1.314,.32,.06,accent)
    flange(-1.347,.211,.028,S)
    finish()
    # As três suspensões abraçam a canela original de cada robô.
    for idx,name in enumerate(("Leve","Industrial","Blindada")):
        begin(name,(0,-6.05-idx*2.09,0))
        d=.494 if k not in (4,6) else .436
        if idx==0:
            for s in sides:
                plate(P,[(s*.186,-.427),(s*.517*w,-.31),(s*.403*w,-.965),(s*.249*w,-1.22)],-d,.311,.17,accent)
                pin(S,(s*.373*w,-.45,-.285),(s*.295*w,-1.35,-.254),.056,6)
                pin(P,(s*.387*w,-.54,-.242),(s*.609*w,-1.05,.066),.101,6,.044)
                disc(T,s*.337*w,-.522,-d-.012,.054,.034,6)
        elif idx==1:
            for s in sides:
                x=s*.381*w
                pin(S,(x,-.242,-.334),(x,-1.435,-.28),.082*w,10)
                pin(P,(x,-.713,-.31),(x,-1.31,-.285),.144*w,facets)
                for j in range(ribs+1):
                    y=-.71-j*.093
                    pin(accent if j==0 else F,(x,y,-.309),(x,y-.056,-.309),.162*w,facets)
                for y in [-.389,-1.31]:
                    pin(F,(x,y,-.33),(0,y,-.295),.091,8)
            slab(P,0,-.29,-.517,.846*w,.205,.168)
        else:
            for j in range(3):
                y=-.29-j*.312
                a=(.608-j*.07)*w
                plate(P if j!=1 else G,[(-a,y),(a,y),(a*.81,y-.304),(0,y-.402),(-a*.81,y-.304)],
                      -.605+j*.039,.44,.151,S)
                for s in sides:
                    disc(L,s*a*.68,y-.135,-.614+j*.039,.044,.042,6)
                    pin(F,(s*a*.79,y-.108,-.233),(s*a*.79,y-.143,.161),.108,8)
        finish()
    begin("Nucleo",(0,-12.8,0))
    flange(.048,.277,.16,D)
    flange(-.025,.232,.074,P)
    flange(-.071,.177,.058,T)
    flange(-.106,.14,.033,K)
    bolts(-.071,.207,facets//2)
    finish()
    assert len(group.objects)==8

def setup(i):
    global robot,width,hips,neck,nz,group,materials,offset,data,total
    robot,width,hips,neck,nz,palette=designs[i]
    group=bpy.data.collections.new(robot)
    scene.collection.children.link(group)
    x,y=(i%4, i//4)
    offset=Vector(((x-1.5)*6.78,0,-9.55*y))
    colors=(palette+' 252834 505663 929BA7 D6D9DB 101322').split()
    data=bytearray([len(colors)])
    materials=[]
    total=0
    for j,h in enumerate(colors):
        rgb=bytes.fromhex(h)
        data.extend(rgb)
        m=bpy.data.materials.new(robot+' '+h)
        m.diffuse_color=(*[(v/255)**2.2 for v in rgb],1)
        m.metallic=.75
        m.roughness=.32
        materials.append(m)
    data.append(23)

for k in range(7):
    setup(k)
    trunk()
    head()
    for side in sides:
        limbs(side)
    assert len(group.objects)==15
    equipment()
    print(robot,total,'triângulos')
    (out/(robot+'.b64')).write_bytes(b64encode(data))

# O oitavo espaço é a vista traseira do primeiro boxeador.
for ob in list(bpy.data.collections["Rebite"].objects):
    rev=ob.copy()
    rev.location=Vector((10.17,0,-9.55))+Matrix.Rotation(pi,3,'Z')@(ob.location-Vector((-10.17,0,0)))
    rev.rotation_euler=(Matrix.Rotation(pi,3,'Z')@ob.rotation_euler.to_matrix()).to_euler()
    scene.collection.objects.link(rev)
for ob in list(scene.objects):
    if ob.location.z>12:
        ob.rotation_euler=(Matrix.Rotation(.86 if ob.location.z>23 else .43,3,'Z')@ob.rotation_euler.to_matrix()).to_euler()
        continue
    center=Vector((round(ob.location.x/6.78-.5)*6.78+3.39,0,0))
    turn=Matrix.Rotation(.29 if center.x<9 or ob.location.z>0 else -.42,3,'Z')
    ob.location=center+turn@(ob.location-center)
    ob.rotation_euler=(turn@ob.rotation_euler.to_matrix()).to_euler()
bpy.ops.object.camera_add(location=(0,-45,2.88),rotation=(pi/2-.075,0,0))
camera=scene.camera=bpy.context.object
camera.data.type='ORTHO'
camera.data.ortho_scale=28.7
scene.render.engine='BLENDER_WORKBENCH'
scene.render.resolution_x,scene.render.resolution_y=1820,1274
scene.render.resolution_percentage=100
scene.display.render_aa='16'
shade=scene.display.shading
shade.light='STUDIO'
shade.studio_light='paint.sl'
shade.color_type='MATERIAL'
shade.show_cavity=True
shade.cavity_type='BOTH'
shade.curvature_ridge_factor=1.55
shade.curvature_valley_factor=1.4
shade.show_specular_highlight=True
scene.world=bpy.data.worlds.new("Grafite")
scene.world.color=(.062,.077,.10)
scene.view_settings.view_transform='Standard'
scene.render.filepath=str((out/'Colecao.png').resolve())
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str((out/'Boxeadores.blend').resolve()),compress=True)
bpy.ops.render.render(write_still=True)
camera.location.z=26.52
camera.data.ortho_scale=24.5
scene.render.resolution_x,scene.render.resolution_y=1540,1020
scene.render.filepath=str((out/'Pecas.png').resolve())
bpy.ops.render.render(write_still=True)
