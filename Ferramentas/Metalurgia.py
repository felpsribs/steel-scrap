"""Geometria da Doca 09 em studs (+Y para cima, +Z para o observador).
Python 3.14, numpy, Pillow e trimesh. Executar na raiz do projeto.
"""
from base64 import b64encode
from compression import zstd
from contextlib import contextmanager
from math import sin, cos, pi, radians
from pathlib import Path
import random
import struct
import numpy as np
import trimesh
from PIL import Image, ImageDraw

out = Path("Arte/FerroVelho/Fundicao")
rng = random.Random(4815)
rand = np.random.default_rng(91)
V = np.asarray
norm = np.linalg.norm
def unit(v):
    return v / norm(v)

def rot(x=0, y=0, z=0):
    return trimesh.transformations.euler_matrix(*np.radians([x,y,z]))[:3,:3]

# Tintas, juntas, latão e aço. Cada face pode usar uma região diferente da chapa.
hues = "D89235 A66B2B D59845 4C4850 272734 777985 A6A1A0 161924 915141 636370 4B5364 8A8280 343746 48444A BCB29D 824C32".split()
gold, ochre, sand, iron, rubber, steel, edge, black, oxide, grey, slate, dust, gun, ash, ivory, copper = range(16)
palette = np.array([list(bytes.fromhex(h)) for h in hues])
def noise(n, size):
    return np.array(Image.fromarray(rand.standard_normal((n,n)).astype('f')).resize((size,size),Image.Resampling.BICUBIC))

def enamel():
    n = 512
    paint = np.zeros((n,n,3))
    relief = np.zeros((n,n))
    gloss = np.zeros((n,n))
    metal = np.zeros((n,n))
    for i,hue in enumerate(palette):
        k=n//4
        reg=np.s_[i//4*k:i//4*k+k,i%4*k:i%4*k+k]
        y,x=np.mgrid[0:k,0:k]
        border=np.minimum.reduce([x,y,k-1-x,k-1-y])
        flakes=noise(35,k)*.69+noise(14,k)*.44+noise(105,k)*.4
        grime=noise(6,k)*.66+flakes*.34+noise(79,k)*.28
        scars=Image.new("L",(k,k))
        pen=ImageDraw.Draw(scars)
        for _ in range(23):
            a,b=rng.randrange(k),rng.randrange(k)
            pen.line((a,b,a+rng.randrange(-18,18),b+rng.randrange(-6,6)),rng.randrange(50,226))
        mask=np.array(scars)/255
        chips=(flakes+np.maximum(0,2.7-.31*border)+.65*mask>2.44)
        grime+=np.maximum(0,9-border)*-.071
        shade=hue*(1+grime[:,:,None]*.092)
        if i not in (black,rubber,gun):
            shade[chips]=np.where((grime[chips]>.13)[:,None],[145,126,111],[88,72,66])
            shade+=mask[:,:,None]*40
        paint[reg]=shade
        gloss[reg]=np.where(chips,184,147 if i in (steel,edge) else 187)-grime*18
        metal[reg]=np.where(chips,139,176 if i in (steel,edge,gun) else 54)
        relief[reg]=grime*1.6-2*chips.astype(float)-4*mask
    dy,dx=np.gradient(relief)
    return [Image.fromarray(np.clip(a,0,255).astype('uint8')) for a in (
        paint,np.dstack((-dx*9+128,dy*9+128,252-dx*dx-dy*dy)),np.dstack((metal*0+255,gloss,metal)))]

def pack(data):
    return b64encode(zstd.compress(data,level=10)).decode()

def material(name,images):
    for key,a in zip(("Base","Normal","RM"),images):
        a.save(out/(name+key+".png"))
        small=a.resize((512 if key=="Base" else 256,)*2,Image.Resampling.LANCZOS)
        packed[name+key]=pack(small.convert('RGBA').tobytes())
    return trimesh.visual.material.PBRMaterial(name=name,baseColorTexture=images[0],
        normalTexture=images[1],metallicRoughnessTexture=images[2],metallicFactor=1.,roughnessFactor=1.)

packed={}
mats={"Aco":material("Aco",enamel())}
scene=trimesh.Scene()
spec=[]
def export(name, xyz, uv, mat="Aco"):
    # Mantém as descontinuidades de UV, mas compartilha a topologia das juntas.
    steps=64 if name in ("Ceu","Terreiro") else 512
    xyz=V(xyz).reshape(-1,3,3)
    uv=V(uv).reshape(-1,3,2)
    q=np.rint(xyz*steps).astype('i4')
    good=norm(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]),axis=-1)>0
    q,uv=q[good],uv[good]
    verts,idx=np.unique(q.reshape(-1,3),axis=0,return_inverse=True)
    assert np.abs(verts).max()<32767 and len(verts)<60000 and len(q)<=20000,name
    buf=np.empty((len(q)*3,3),dtype='<u2')
    buf[:,0]=idx.ravel()
    buf[:,1:]=np.rint(np.clip(uv.reshape(-1,2),0,1)*65535)
    raw=struct.pack('<HHH',len(verts),len(q),steps)+verts.astype('<i2').tobytes()+buf.tobytes()
    packed[name]=pack(raw)
    p=verts/steps
    c=(p.min(0)+p.max(0))*.5
    spec.append((name,mat,len(q),*c))
    if name not in {"Ceu","Mesa"}:
        gltfUV=uv.reshape(-1,2).copy()
        gltfUV[:,1]=1-gltfUV[:,1]
        model=trimesh.Trimesh(vertices=q.reshape(-1,3)/steps,faces=np.arange(len(q)*3).reshape(-1,3),
             visual=trimesh.visual.TextureVisuals(uv=gltfUV,material=mats[mat]),process=False)
        scene.add_geometry(model,node_name=name,geom_name=name)
    print(name,len(q),len(verts),len(packed[name]))

origin=np.zeros(3)
axes=np.eye(3)
faces=[]
coords=[]
@contextmanager
def at(p=(0,0,0),r=None,s=1):
    global axes,origin
    old=axes,origin
    origin=origin+axes@V(p)
    axes=axes@(np.eye(3) if r is None else r)*s
    try:
        yield
    finally:
        axes,origin=old

def bake(name):
    export(name,faces,coords)
    faces.clear()
    coords.clear()

def face(points,col):
    p=V(points)@axes.T+origin
    n=len(p)
    # Faces amplas usam a chapa inteira, ressaltos usam uma amostra menor.
    sz=min(1,max(.28,norm(p.max(0)-p.min(0))*.22))
    base=V([col%4,col//4])+.02+(1-sz)*V([rng.random(),rng.random()])*.95
    if n==4:
        tex=V([(0,0),(1,0),(1,1),(0,1)])
    else:
        tex=V([(.5+.5*cos(i*2*pi/n),.5+.5*sin(i*2*pi/n)) for i in range(n)])
    t=(base+tex*.96*sz)/4
    for i in range(2,n):
        faces.append(p[[0,i-1,i]])
        coords.append(t[[0,i-1,i]])

def strip(a,b,col):
    for j in range(len(a)):
        face([a[j-1],a[j],b[j],b[j-1]],col[j%len(col)] if isinstance(col,tuple) else col)

def loop(w,d,y=0,cut=.25,x=0,z=0):
    # Perfil octogonal com ombros independentes.
    a,b=w/2,d/2
    e=min(a,b)*cut
    return [(x+u,y,z+v) for u,v in ((a,b-e),(a,-b+e),(a-e,-b),(-a+e,-b),
        (-a,-b+e),(-a,b-e),(-a+e,b),(a-e,b))]

def loft(rows,col,colors=None):
    rings=[loop(w,d,y,*params) for y,w,d,*params in rows]
    face(rings[0][::-1],col)
    for i,r in enumerate(rings[1:]):
        strip(rings[i],r,colors[i] if colors else col)
    face(rings[-1],col)

def armor(p,whd,col,r=None,b=.14,cut=.34):
    w,h,d=whd
    b=min(b,h*.27,w*.21,d*.21)
    with at(p,r):
        loft([(-h/2,w-2*b,d-2*b,cut),(-h/2+b,w,d,cut),(h/2-b,w,d,cut),(h/2,w-2*b,d-2*b,cut)],
            col,[iron if col in (gold,ochre) else col,col,sand if col==gold else col])

def lathe(p,rows,r=None,n=12,closed=False):
    # (altura, raio, material para a faixa seguinte), perfis côncavos permitidos.
    with at(p,r):
        rings=[[(cos(i*2*pi/n)*rad,y,-sin(i*2*pi/n)*rad) for i in range(n)] for y,rad,_ in rows]
        for i in range(1,len(rows)):
            strip(rings[i-1],rings[i],rows[i-1][2])
        if closed:
            strip(rings[-1],rings[0],rows[-1][2])
        else:
            face(rings[0][::-1],rows[0][2])
            face(rings[-1],rows[-1][2])

def align(v):
    y=unit(V(v))
    x=unit(np.cross(y,[0,0,1] if abs(y[2])<.94 else [1,0,0]))
    return np.column_stack((x,y,np.cross(x,y)))

@contextmanager
def limb(a,b):
    with at(a,align(V(b)-a)):
        yield norm(V(b)-a)

def spline(path,radius,col,n=6,div=3):
    # Tubos em Catmull-Rom com referenciais transportados ao longo da curva.
    v=V([path[0],*path,path[-1]],float)
    points=[]
    for a,b,c,d in zip(v,v[1:],v[2:],v[3:]):
        for u in range(div):
            t=u/div
            points.append(b+.5*t*((c-a)+t*(2*a-5*b+4*c-d+t*(-a+3*b-3*c+d))))
    points=V(points+[v[-1]])
    x=align(points[1]-points[0])[:,0]
    for i,p in enumerate(points):
        y=unit(points[min(i+1,len(points)-1)]-points[max(0,i-1)])
        z=unit(np.cross(x,y))
        x=np.cross(y,z)
        ring=[p+radius*(cos(j*2*pi/n)*x-sin(j*2*pi/n)*z) for j in range(n)]
        if i:
            strip(last,ring,col)
        else:
            face(ring[::-1],col)
        last=ring
    face(last,col)

front=rot(90)
side=rot(z=-90)
def bolt(x,y,z,r=.18):
    lathe((x,y,z),[(0,r*1.22,black),(.19*r,r*1.25,gun),(.34*r,r,edge),(.42*r,r*.76,steel)],front,6)


def pivot(p,r=front,scale=1):
    with at(p,r,scale):
        lathe((0,0,0),[(-1.2,1.71,gun),(-.85,2,black),(.75,2,rubber),(.81,1.8,steel),
            (1.08,1.72,iron),(1.12,1.31,black),(1.04,1.09,gun),(1.25,.88,steel),(1.37,.69,iron)],n=12)
        lathe((0,1.38,0),[(0,.48,gun),(.16,.37,grey)],n=6)

def intake(p):
    lathe(p,[(-5,2.18,iron),(-4,2.52,gun),(-2.1,2.52,black),(-1.9,2.55,steel),
        (-1.6,2.55,iron),(1.3,2.54,gun),(1.8,2.28,steel),(2,1.86,grey),
        (2,1.53,black),(.72,1.42,rubber),(.7,1.03,gun),(1.2,.97,iron),(1.36,.77,black)],rot(34),12)

def helmet():
    loft([(-3.5,3.4,4,.56,0,.4),(-2.1,5.8,6,.5),(.66,6.3,6.1,.5),(2.6,4.6,4.8,.5)],rubber)
    loft([(.37,6.54,7.5,.47,0,.42),(.79,6.9,7.78,.46,0,.36),(1.94,6.84,7.5,.52,0,.16),
        (3.35,5.62,6,.54,0,-.12),(3.9,3.63,4.25,.52,0,-.27)],gold,
        [iron,ochre,(gold,ochre,gold,gold,gold,gold,gold,sand),gold])
    loft([(-3.32,3.19,4.6,.38,0,.78),(-2.7,4.9,5,.4,0,.71),(-1.52,6.1,6.54,.52,0,.55),
        (-1.22,6.3,6.76,.52,0,.51)],ochre,[iron,gold,sand])
    loft([(-1.2,5.81,6.42,.49,0,.48),(-.66,6.57,7.48,.52,0,.36),(.68,6.47,7.28,.5,0,.36)],black)
    armor((0,-.72,4.17),(2.7,.09,.09),slate,b=.02)
    for s in [-1,1]:
        pivot((s*3.06,-.55,-.23),rot(z=-90*s),.62)
        armor((s*2.4,-1.67,2.02),(.64,2.22,2.94),gold,rot(-14,28*s,-8*s))
        bolt(1.72*s,1,4.17)
        spline([(s*1.25,.5,4.24),(s*1.25,1.94,3.91),(s*1.22,3.29,2.92),(s*1.14,3.91,1.74),
                (s*.94,3.91,-1.1)],.047,iron,5,2)
    armor((0,-2.66,3.45),(2.54,.39,.3),iron,rot(15))
    for j in range(-2,3):
        armor((.35*j,-2.57,3.56),(.12,.61,.18),gun,rot(24),.015)

def torso():
    with at((-5.6,19.25,1.7),rot(13,-7,29)):
        loft([(-7.6,9.6,8,.58),(-4.8,15,12,.51),(2,18.4,12,.4),(6,14,10,.47)],gun)
        for s in [-1,1]:
            intake((5.84*s,7,-3.92))
            with at((s*6.04,1.4,0),rot(0,0,-s*8)):
                loft([(-6.2,3.5,9,.35),(-4.8,5,11.24,.52),(.6,5.43,12.7,.41),
                    (4.42,5.14,11,.42),(5.45,4.18,8.95,.42)],gold,[iron,ochre,gold,sand])
                bolt(0,-2.2,6.00,.32)
                for j in range(3):
                    armor((0,.3+j*.53,6.4-j*.119),(2.54,.22,.18),gun,rot(-11,0,s*8),.04)
            for j in range(3):
                spline([(s*5.86,-2.7-j*1.25,5.66),(s*4.6,-3.35-j*1.31,6.96),
                    (s*.56,-3.22-j*1.24,6.64)],.31,steel,7,3)
            pivot((s*9.6,1.56,0),rot(z=-s*90),1.79)
            with at((s*11.92,1.18,.1),rot(0,s*9,-s*18)):
                loft([(-3.7,6.4,8,.56),(-2.78,7.8,9.65,.54),(1.15,8.31,10,.57),
                    (3.32,6.86,8.31,.57),(4.34,4.08,5.63,.52)],gold,[gun,ochre,gold,sand])
                loft([(-1.29,8.38,10.13,.57),(-.93,8.47,10.23,.57),(-.7,8.45,10.2,.57)],iron,[iron,edge])
                pivot((0,-1.53,4.52),front,.59)
                for i in [-1,1]:
                    bolt(i*1.49,.14,5,.21)
                spline([(s*.76,4.36,-2),(s*.86,4.37,1.86),(s*1.21,3.27,4.21),(s*1.26,1.13,5.03),
                        (s*1.2,-.83,5.12)],.072,iron,6,2)
        loft([(-4,4.91,10,.3,0,1.21),(-1.41,10.36,13,.3,0,.88),(2.24,12.46,13,.36,0,.4),
            (3.33,11.72,11.7,.36,0,.18)],gold,[ochre,gold,sand])
        armor((0,-.88,7.46),(3.13,.43,.19),iron,rot(7))
        for s in [-1,1]:
            bolt(2.6*s,.22,7.33,.26)
        with at((0,4.65,1.46),rot(19)):
            lathe((0,0,0),[(-2,6.22,iron),(-.55,6.71,gold),(.53,6.58,sand),(.84,6.34,steel),
                (.92,5.8,gun),(.95,5.01,black),(-.44,4.61,rubber)],n=10)
            with at((-.15,3.11,1.33),rot(-8,9,-11),1.08):
                helmet()
    with limb((1,6,-1),(-3,16,1)) as h:
        lathe((0,0,0),[(i*h/10,3.67+.44*(i%2),[rubber,steel,iron,black][i%4]) for i in range(11)])
        for s in [-1,1]:
            lathe((s*4,0,1),[(0,.88,iron),(4,.94,steel),(4.18,.63,edge),(9,.66,gun)],n=8)
    with at((0,7.2,-1),rot(0,-8,12)):
        loft([(-3,6,6),(-1,11,9),(2.5,12,9.8),(3.2,10,8.3)],ochre,[gun,ochre,sand])
        for s in [-1,1]:
            pivot((s*5.41,0,0),rot(z=-90*s),1.52)

def piston(a,b,r):
    with limb(a,b) as h:
        lathe((0,0,0),[(0,r,iron),(.1*h,r*1.17,gun),(.36*h,r*1.17,steel),
            (.38*h,r*1.28,edge),(.43*h,r*1.3,gun),(.47*h,r*.73,edge),(.84*h,r*.73,steel),
            (.87*h,r*1.08,rubber),(h,r,iron)],n=9)

def sleeve(a,b,r,paint,open_end):
    with limb(a,b) as h:
        lathe((0,0,0),[(0,r*.75,gun),(.43*h,r*.87,iron),(.55*h,r*.88,rubber),(.97*h,r*.74,gun)])
        for s in [-1,1]:
            piston((s*r*.58,0,r*.49),(s*r*.58,h,r*.49),r*.234)
        if open_end:
            loft([(.15*h,r*1.72,r*1.7,.57),(.18*h,2*r,r*2,.51),(.47*h,2.23*r,r*2.21,.46),
                  (.87*h,1.98*r,r*2.06,.41),(.92*h,1.82*r,r*1.87,.37)],paint,[steel,paint,paint,iron])
            armor((0,.48*h,r*1.088),(r*1.23,h*.44,.33),iron)
            for j in range(5):
                armor((r*(j-2)*.221,.47*h,r*1.146),(.13,h*.34,.22),steel,rot(0,0,-9),.04)
            for v in [.63,.8]:
                lathe((0,0,0),[(h*v,r*1.16,iron),(h*v+.14,r*1.18,sand),(h*v+.34,r*1.17,ochre)],n=10)
        else:
            loft([(.19*h,1.8*r,1.8*r,.67),(.26*h,2.16*r,2.2*r,.61),(.67*h,2.34*r,2.19*r,.46),
                 (.72*h,r*2.25,r*2.12,.47)],paint,[iron,paint,sand])
            bolt(0,h*.51,1.097*r,.28)

def hand():
    # Pulso em y=0. Os dedos fecham em dois arcos diferentes.
    lathe((0,0,0),[(-.7,2.4,steel),(.18,2.72,rubber),(.59,2.66,iron),(.81,2.54,steel)])
    loft([(.63,4.8,4.3,.45),(1,5.71,4.8,.46),(3.43,6.62,4.54,.35),(3.73,6.44,4.26,.35)],gun)
    armor((0,2.23,2),(6.25,3.42,1.96),ochre,rot(-6))
    for i in range(4):
        with at(((i-1.5)*1.57,3.49-.11*abs(i-1),.94),rot(0,0,(i-1.5)*-2)):
            armor((0,.13,1.31),(1.43,1.36,.83),gold)
            for j in range(3):
                with at((0,0,0) if j==0 else (0,1.83,-.46) if j==1 else (0,2.43,-2.1),
                        rot([-13,-69,-121][j]),1-j*.085):
                    pivot((0,0,0),side,.47)
                    armor((0,.98,0),(1.42,1.49,1.64),steel if j==0 else iron,b=.2)
                    bolt(0,.92,.81,.156)
    with at((3.02,1.22,-.61),rot(-33,5,-32)):
        pivot((0,0,0),front,.6)
        armor((0,1.02,0),(1.89,2.71,1.71),ochre)
        armor((-.43,2.77,-.55),(1.65,2,1.5),iron,rot(-36,0,39))

def lower():
    # O cotovelo e as falanges repousam sobre o disco.
    a,b,c=(-17.25,14.84,3.72),(-18.94,3.37,7.32),(-7.72,3.25,11.23)
    sleeve(a,b,2.74,ochre,False)
    pivot(b,front,1.65)
    sleeve(b,c,3.18,gold,True)
    with at(c,align(V([1,-.11,.26]))@rot(y=-7),.94):
        hand()
    a,b,c=(4.63,26.02,-.91),(10.77,20.16,.33),(9.17,15.56,7.96)
    sleeve(a,b,2.54,ochre,False)
    pivot(b,side,1.51)
    sleeve(b,c,2.97,gold,True)
    with at(c,rot(170,13,9)@rot(y=180),.89):
        hand()
    for j in range(3):
        spline([(6+j*.41,23.3,1),(10.8+j*.53,21.2,2),(13+j*.33,19.24,3+j),
            (12.18,16.9-j*.69,5.38+j*.62)],.16 if j else .22,[rubber,iron,copper][j])
    for s,knee,ankle in [(-1,(-5.26,3.42,4.12),(-6.17,2.66,-10)),(1,(10.68,12.61,4.58),(16.55,3.35,3.82))]:
        sleeve((s*3.7,7.6,-1),knee,3.55,ochre,False)
        pivot(knee,front,1.62)
        sleeve(knee,ankle,3.35,gold,False)
        with at(knee,rot(-14,9*s,-s*13)):
            armor((0,0,2.11),(5.86,5.68,2.89),gold,b=.58,cut=.58)
        with at((ankle[0],0,ankle[2]),rot(0,33 if s==1 else 173)):
            loft([(0,7.44,11,.43,0,1.3),(.55,7.98,11.24,.5,0,1.3),(1.57,7.83,11.12,.41,0,1.3),
                (3.52,6.36,8.46,.53,0,.75),(4.17,5.29,5.37,.51)],gun,[iron,rubber,iron,grey])
            armor((0,2.32,4.89),(6.51,2.59,4.18),ochre,rot(12),.39)
            for j in range(4):
                armor(((j-1.5)*1.21,3.61,2.15),(.56,2.79,1.59),steel,rot(-8))
            pivot((0,3.76,1.21),side,1.21)

torso()
bake("Cabine09")
lower()
bake("Apoios09")


def gate():
    # A mesma secção chanfrada passa pela boca, a garganta e a pele externa.
    def arch(w,h,c,z):
        return [(-w,-.2,z),(-w,h-c,z),(-w+c,h,z),(w-c,h,z),(w,h-c,z),(w,-.2,z)]
    def shell(rows):
        rings=[arch(*row[:-1]) for row in rows]
        for a,b,(_,_,_,_,col) in zip(rings,rings[1:]+rings[:1],rows):
            for i in range(5):
                face([a[i],a[i+1],b[i+1],b[i]],col)
    shell([(8,9.8,2.27,-15,slate),(8,9.8,2.27,2.72,iron),(8.41,10.21,2.5,3.21,steel),
        (9.83,11.63,3.28,3.21,gun),(10.13,11.93,3.46,2.81,grey),(15.08,16.71,3.42,2.81,dust),
        (16.32,17.62,3.76,1.52,slate),(16.32,17.62,3.76,-14,gun)])
    for z in (-11,-5,1.8,3.24):
        shell([(7.67,9.44,2.16,z-.73,gun),(7.67,9.44,2.16,z,steel),(7.94,9.71,2.28,z+.14,iron),
            (8.33,10.1,2.47,z+.14,edge),(8.53,10.32,2.57,z-.08,gun),(8.53,10.32,2.57,z-.73,black)])
    armor((0,5.8,-15.63),(18.21,12.8,1.41),gun)
    armor((0,4,-14.68),(10,8.5,1.16),slate)
    for i in range(10):
        armor((0,i*.77+.52,-14),(9.62,.71,.35),iron,b=.065)
    for s in [-1,1]:
        with at((s*13.1,0,3.18)):
            loft([(-.1,5.2,3.7,.42),(2,4.84,3.25,.34),(3.62,4.27,2.02,.34),
                  (11.66,4.19,2,.42),(13.64,3.5,1.62,.38)],slate,[gun,grey,slate,steel])
            armor((0,8.61,1),(2.81,4.68,.29),black)
            for j in range(9):
                armor((0,6.54+.5*j,1.27),(2.63,.26,.29),grey,rot(-25),.041)
            for y in (2.2,4.5,11.82):
                for x in (-1.28,1.28):
                    bolt(x,y,1.72 if y<3 else 1,.18)
            for x in (-1,1):
                spline([(x*1.81,.35,1.69),(x*1.81,2.18,1.59),(x*1.81,3.74,.77),
                        (x*1.81,11.45,.76),(x*1.61,13,.51)],.113,gun,7)
        with at((s*17,0,-3.5)):
            loft([(-.28,7,20),(2,7.6,20),(11,6.7,17),(14,3.54,15)],slate,[iron,grey,slate])
        for j in range(4):
            armor((s*6.41,1.52,-3.6*j-2),(2.14,3.28,3.37),grey if j!=1 else copper)
            armor((s*6.41,2.5,-3.6*j-.31),(1.66,.46,.09),black)
            piston((s*7.33,3.6,-3.6*j-1),(s*7.33,8,-3.6*j-1),.33)
        for i in range(3):
            spline([(s*14,14,1.58),(s*12,13.36-i*.29,3.89),(s*8,12.57-i*.31,3.99),
                (s*6,13.78,3.34),(s*5,17.4,1.14)],.138,black,6,4)
        for z in (-4,-10):
            armor((s*4.4,9.03,z),(4.25,.48,1.31),black)
    for j in range(3):
        z=1-j*1.51
        spline([(-6,15.01,z),(-6,18.78+j,z),(-5,19.97+j,z),(3,19.97+j,z),(4,18.78+j,z),(4,16,z)],
            .52,iron if j!=1 else steel,10,4)
        for x in (-4,2):
            lathe((x,20.46+j,z),[(-.26,.68,gun),(.26,.68,steel)],side,10)
    armor((0,14,3.16),(11.42,2.54,1.24),gun)
    armor((0,14,3.85),(7.32,1.9,.29),iron)
    for x in (-4.75,4.75):
        bolt(x,14,3.86,.35)
    for x in (-2,0,2):
        spline([(x,14.6,3.2),(x,14.41,4.2),(x,13.39,4.2),(x,13,3.2)],.13,steel)
    for x in (-7,7):
        spline([(x,.29,3.6),(x,.29,-14)],.17,iron)
    for x in (-4.74,-3.19):
        lathe((x,0,-8),[(0,.8,gun),(.22,.85,oxide),(2.31,.85,iron),(2.52,.89,oxide)],n=10)

gate()
bake("Doca")
# Coroa com flancos trapezoidais, seis raios vazados e cubo estriado.
def gear():
    rows=[]
    for y,r,t in [(-.38,2.57,1),(.26,2.57,1),(.39,2.43,1),(.39,2.06,None),(-.38,2.06,None)]:
        rows.append([((r+(.42 if j%4 in (1,2) and t is not None else 0))*cos(j*pi/36),
            y,-(r+(.42 if j%4 in (1,2) and t is not None else 0))*sin(j*pi/36)) for j in range(72)])
    for i in range(len(rows)):
        strip(rows[i-1],rows[i],[gun,grey,edge,steel,iron][i])
    lathe((0,0,0),[(-.52,1.02,iron),(.5,1.02,edge),(.62,.93,steel),(.62,.59,gun),(-.52,.59,iron)],n=18,closed=True)
    for i in range(6):
        with at(r=rot(y=i*60)):
            armor((1.54,0,0),(1.29,.44,.51),grey,b=.08)
            lathe((.81,.6,0),[(0,.107,iron),(.09,.107,gun)],n=6)

gear()
bake("Redutor")
pivot((0,0,0))
piston((0,0,0),(0,7.95,.61),1.21)
piston((1.54,1,0),(1.54,7.43,.61),.55)
pivot((0,8,.61),front,.7)
spline([(-1,1,0),(-2,2,0),(-2.43,5,1),(-2,6.27,1),(-1,6.36,.47)],.21,rubber)
bake("Cilindro")
for j in range(5):
    spline([(-3,0,j*.29),(-1,1,.32*j),(0,.61,.34*j),(1.48,.02,j*.48),
            (2.85,.6*j,j*.61),(2.54-j*.46,1.35+j*.7,j*.44)],.13,[gun,copper,black,rubber,slate][j])
    spline([(2.54-j*.46,1.35+j*.7,j*.44),(2.47-j*.51,1.71+j*.74,j*.37)],.079,copper)
bake("Chicote")
for j in range(3):
    spline([(-3,0,j*.87),(-1,1.1,.88*j),(1,1.44,j*.91),(2.63,1,.87*j),
        (3.8,-.14,.9*j)],.39,iron if j!=1 else copper,8)
    lathe((-3,0,j*.87),[(-.19,.55,steel),(.13,.55,gun),(.14,.31,black),(-.2,.31,iron)],rot(z=118),8,True)
bake("Coletor")
# Placa ondulada e rasgada, com espessura e bordas expostas.
for j in range(7):
    x=j-3.5
    a=-2.6+rng.random()*.94
    b=2.54+rng.random()*.54
    y=cos(j*.85)*.78
    band=[(x,y,a),(x,y+.3,-1),(x,y+.23,.42),(x,y+.34,b),(x,y+.17,b),(x,y+.05,.42),(x,y+.1,-1),(x,y-.21,a)]
    if j:
        strip(band,last,(slate,slate,grey,oxide,iron,iron,iron,edge))
    else:
        face(band,iron)
    last=band
face(last[::-1],iron)
bake("Couraca")
armor((0,0,0),(3.84,.42,2.71),gun)
for j in range(6):
    armor((j*.52-1.4,.35,.43),(.41,.4,1.34),iron if j%2 else copper)
    for s in (-1,1):
        armor((j*.52-1.4,.34,s*.99),(.24,.19,.47),edge)
for j in range(3):
    lathe((j*.83-.85,.2,-.49),[(0,.31,black),(.77,.31,steel),(.81,.28,iron)],n=8)
bake("Inversor")

# Fundição do terreno. Erosão do concreto, brita fina e faixas de lama prensada.
def soil():
    n=512
    gy,gx=np.mgrid[0:n,0:n]
    grain=noise(512,n)
    sand=noise(221,n)*.62+noise(94,n)*.63+grain*.51
    clay=noise(5,n)*.7+noise(12,n)*.4+noise(35,n)*.32+sand*.32
    # Dissolve junto às bordas do azulejo para evitar linhas longas.
    fade=np.minimum(1,np.minimum.reduce([gx,gy,n-1-gx,n-1-gy])/27)
    clay*=fade
    concrete=np.clip((.18+clay)*1.85,0,1)
    dust=noise(31,n)+noise(133,n)
    stains=Image.new("L",(n,n))
    pen=ImageDraw.Draw(stains)
    for _ in range(38):
        x,y=rng.randrange(n),rng.randrange(n)
        theta=rng.random()*6.28
        for j in range(rng.randrange(5,23)):
            theta+=rng.uniform(-.88,.88)
            a=x+cos(theta)*rng.uniform(3,13)
            b=y+sin(theta)*rng.uniform(3,13)
            pen.line((x,y,a,b),rng.randrange(40,180),1)
            x,y=a,b
    cracks=np.array(stains)/255*fade
    chips=np.maximum(0,np.abs(sand)-1.41)
    height=sand*2.2+chips*9+concrete*8-15*cracks
    dy,dx=np.gradient(height)
    tint=np.stack([91+concrete*14,81+concrete*18,74+concrete*23],axis=-1)
    shade=1+grain*.036+sand*.053+clay*.038+dust*.035-cracks*.52
    return [Image.fromarray(np.clip(a,0,255).astype('uint8')) for a in (
        shade[:,:,None]*tint,np.dstack((-dx*2+128,dy*2+128,252-abs(dx)-abs(dy))),
        np.dstack((gx*0+255,235-dust*5,gx*0+5)))]

mats["Solo"]=material("Solo",soil())
def floor_mesh():
    count=68
    y=noise(18,count+1)*.057+noise(45,count+1)*.024+.044
    x,z=np.meshgrid(np.linspace(-100,100,count+1),np.linspace(-92,92,count+1))
    verts=np.dstack((x,np.clip(y,-.065,.119),z))
    uv=np.dstack(((x+100)/200,(z+92)/184))
    for j in range(count):
        for i in range(count):
            for tri in [((0,0),(1,0),(1,1)),((0,0),(1,1),(0,1))]:
                faces.append([verts[j+b,i+a] for b,a in tri])
                coords.append([uv[j+b,i+a] for b,a in tri])
    export("Terreiro",faces,coords,"Solo")
    faces.clear()
    coords.clear()
floor_mesh()
# Folhas furadas, dentes e presilhas espalhados junto às juntas da mesa.
for j in range(11):
    p=(rng.uniform(-2,2),.08,rng.uniform(-1,1))
    if j%3==0:
        lathe(p,[(0,.26,gun),(.14,.26,steel),(.14,.13,black),(0,.13,gun)],rot(9,0,22),6,True)
    else:
        armor(p,(rng.uniform(.22,1.14),.13,rng.uniform(.13,.61)),rng.choice([iron,grey,oxide,gun]),rot(12,rng.uniform(-79,79),7),.035)
bake("Limalha")

# Disco usinado e oclusão de contato calculada no referencial do Quebra-Mar.
def turntable():
    n=256
    z,x=(np.mgrid[0:n,0:n]-(n-1)*.5)*(44/n)
    r=np.hypot(x,z)
    a=np.arctan2(z,x)
    cut=(np.abs(np.sin(12*a))<.11) | (np.abs(r-19.4)<.09) | (np.abs(r-21.42)<.09)
    t=noise(15,n)*.044+noise(154,n)*.084
    tone=1+t-.29*cut+.04*np.sin(r*5)
    for angle,px,pz,rx,rz in [(19,-14,10.2,10,4.1),(27,-5,12.68,5.1,3.84),
                (0,-5,0,10,10),(0,-6,-10,4,9),(-31,19,5,4.25,6.3)]:
        a=radians(angle)
        u=(x-px)*cos(a)+(z-pz)*sin(a)
        v=(z-pz)*cos(a)-(x-px)*sin(a)
        tone*=1-.73*np.exp(-((u/rx)**2+(v/rz)**2)**1.44)
    paint=tone[:,:,None]*V([119,109,102])
    Image.fromarray(np.clip(paint,0,255).astype('uint8')).save(out/"Mesa.png")
    packed["MesaBase"]=pack(Image.open(out/"Mesa.png").convert("RGBA").tobytes())
    for i in range(96):
        a,b=i*pi/48,(i+1)*pi/48
        p=[(0,0,0),(22*cos(b),0,22*sin(b)),(22*cos(a),0,22*sin(a))]
        faces.append(p)
        coords.append([(x/44+.5,z/44+.5) for x,y,z in p])
    export("Mesa",faces,coords,"Mesa")
    faces.clear()
    coords.clear()
turntable()

# Compressor atrás da oficina. A frente dos mancais fica em +Z e o topo
# das três válvulas coincide com os emissores de vapor em Yard.luau.
def compressor():
    loft([(-.12,9.68,5.7,.22),(.18,10.16,6.06,.22),(.51,10.16,6.06,.22),
          (.74,9.62,5.68,.21),(4.7,9.62,5.68,.21),(5.51,8.83,5.12,.36),
          (5.74,8.74,5,.36)],gun,[iron,gun,steel,slate,iron,gun])
    loft([(5.63,8.84,5.08,.35),(5.78,9.33,5.34,.32),
          (6,9.33,5.34,.32),(6.12,8.92,5.08,.32)],iron,[iron,ochre,sand])
    for s in (-1,1):
        # Eixo passante, assento de rolamento e trava sextavada na ponta.
        x=s*2.35
        lathe((x,3.07,0),[(2.72,1.69,iron),(2.92,1.61,steel),(3.03,1.45,gun),
              (3.03,.76,rubber),(3.05,.45,steel),(4.08,.45,iron),(4.13,.38,gun)],front,18)
        lathe((x,3.07,4.08),[(0,.48,ochre),(.13,.48,sand),(.19,.38,gun),(.19,.19,iron)],front,6)
        for y in (1.18,4.71):
            bolt(s*3.81,y,2.82,.19)
        # As duas laterais e a tampa traseira ficam à vista de quem circula.
        with at((s*4.77,2.87,0),rot(y=90*s)):
            armor((0,0,0),(4.01,3.84,.28),iron,b=.1)
            armor((0,.12,.14),(3.31,2.64,.1),black,b=.04)
            for j in range(-2,3):
                armor((0,j*.47+.12,.28),(3.06,.23,.48),steel,rot(22),.06)
            for u in (-1,1):
                for v in (-1,1):
                    bolt(u*1.64,v*1.56,.13,.12)
        with at((x,2.77,-2.81),rot(y=180)):
            armor((0,0,0),(4.13,3.78,.32),iron)
            lathe((0,0,.12),[(0,1.47,gun),(.19,1.47,steel),(.32,1.29,black),(.32,.93,iron)],front)
            for j in range(6):
                bolt(1.14*cos(j*pi/3),1.14*sin(j*pi/3),.31,.13)
        spline([(x,4,-3.04),(x,5,-3.28),(x,6.73,-3.18),(x*1.23,7.18,-2.3),
                (x*1.23,7.18,-.31)],.17,copper,8)
    for x,h in [(-2.92,9.8),(0,11),(2.92,9.8)]:
        # Blocos aletados, flanges, colar de latão e boca aberta.
        lathe((x,6,0),[(0,1.26,gun),(.32,1.26,steel),(.51,1.09,iron),
              (.58,.95,black),(1.98,.95,iron),(2.16,1.2,steel),(2.37,1.2,ochre),
              (2.47,.79,steel),(h-6.84,.79,gun),(h-6.75,1,iron),(h-6.28,1,steel),
              (h-6.1,.93,edge),(h-6,.76,black),(h-6,.6,rubber),(h-6.54,.6,black)],n=14)
        for j in range(5):
            lathe((x,6.68+j*.27,0),[(0,1.15,gun),(.09,1.15,steel),(.14,1.06,iron)],n=12)
        spline([(x,5.97,1.92),(x,6.82,1.84),(x,7.97,1.42),(x,8.26,1)],.12,rubber,7)
        lathe((x,6,1.92),[(0,.25,iron),(.35,.25,ochre),(.42,.19,gun)],n=6)
    spline([(-4.66,1.86,2.51),(-4.66,1.47,2.75),(-4.66,1.18,3.38),
            (-4.66,.92,3.38)],.125,copper,8)

compressor()
bake("Compressor")

# A abóbada só está presente no pátio. O degradê aplica-se inclusive na qualidade 1.
sky=[]
skyuv=[]
for j in range(10):
    angle=(j-1)*pi/16
    for i in range(36):
        quad=[]
        uv=[]
        for u,v in ((0,0),(1,0),(1,1),(0,1)):
            a,b=(i+u)*pi/18,angle+v*pi/16
            quad.append([200*cos(a)*cos(b),200*sin(b),-200*sin(a)*cos(b)])
            uv.append([(i+u)/36,(j+v)/10])
        for tri in [(0,2,1),(0,3,2)]:
            sky.extend(V(quad)[list(tri)])
            skyuv.extend(V(uv)[list(tri)])
export("Ceu",sky,skyuv,"Ceu")
# Atlas do cargueiro, sem alterar o GLB comprado.
cargo=trimesh.load(out/"Cargo.glb")
src=cargo.geometry["Torso"].visual.material
mats["Carga"]=material("Carga",[img.convert("RGB").resize((512,512),Image.Resampling.LANCZOS)
        for img in (src.baseColorTexture,src.normalTexture,src.metallicRoughnessTexture)])
for key,label in [("Torso","Cabina"),("Claw_L","Garra"),("Shin_L","Canela"),("Forearm_R","Bracal"),
        ("Shoulder_L","Ombro"),("Foot_R","Sapata"),("Hips","Bacia")]:
    obj=cargo.geometry[key]
    t=obj.visual.uv.copy()
    t[:,1]=1-t[:,1]
    export(label,(obj.vertices-obj.bounds.mean(axis=0))[obj.faces],t[obj.faces],"Carga")
for name,data in packed.items():
    (out/(name+".b64")).write_text(data,encoding='ascii')
# As origens relativas são preservadas no place e nos GLBs de intercâmbio.
for keys,label in [(["Cabine09","Apoios09"],"QuebraMar"),(["Doca"],"Oficina"),
        (["Compressor"],"Compressor"),([n for n,m,*_ in spec if m=="Aco" and n!="Compressor"][3:],"Desmonte")]:
    target=trimesh.Scene()
    for i,key in enumerate(keys):
        matrix=trimesh.transformations.translation_matrix([i*10 if label=="Desmonte" else 0,0,0])
        target.add_geometry(scene.geometry[key],node_name=key,geom_name=key,transform=matrix)
    target.export(out/(label+".glb"))
with Path("src/StarterPlayer/StarterPlayerScripts/Fundidos.luau").open("w",encoding="utf8") as f:
    f.write("-- Gerado por Ferramentas/Metalurgia.py. Centro local e atlas de cada malha.\nreturn {\n")
    for name,mat,n,x,y,z in spec:
        f.write(f'\t{name}={{atlas="{mat}",faces={n},center=Vector3.new({x:.5f},{y:.5f},{z:.5f})}},\n')
    f.write("}\n")
