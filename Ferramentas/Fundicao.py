"""Matrizes editáveis do Ferro Velho. Executar com o Python do Blender 4.3 na raiz."""
import bpy
import bmesh
import math
import random
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
out = ["-- Gerado por Ferramentas/Fundicao.py. Milésimos de stud, normalizados por eixo.", "return {"]
rng = random.Random(1931)


def cast(name, rings, hollow=False, worn=False):
    # Seções transversais modeladas da borda inferior até o topo.
    n = len(rings[0])
    verts = [p for row in rings for p in row]
    faces = []
    for i in range(len(rings) if hollow else len(rings)-1):
        for j in range(n):
            a = i*n
            b = (a+n) % len(verts)
            k = (j+1) % n
            faces.append((a+j,a+k,b+k,b+j))
    if not hollow:
        faces.extend([tuple(reversed(range(n))), tuple(range(len(verts)-n,len(verts)))])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x,-z,y) for x,y,z in verts], [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    idx = len(bpy.context.collection.objects)-1
    obj.location = ((idx%4)*3,(idx//4)*3,0)
    pts = [(v.co.x,v.co.z,-v.co.y) for v in mesh.vertices]
    bounds = [(min(x),max(x)) for x in zip(*pts)]
    v = [round(1000*((x-a)/(b-a)-.5)) for p in pts for x,(a,b) in zip(p,bounds)]
    f = []
    for tri in mesh.polygons:
        tint = 2 if tri.normal.z < -.45 else 1
        if worn and rng.random() < .16:
            tint = rng.choice([2,3,4])
        f.extend([j+1 for j in tri.vertices]+[tint])
    out.append(f" {name}={{v={{{','.join(map(str,v))}}},f={{{','.join(map(str,f))}}}}},")
    print(name,len(f)//4,"triângulos")


def shell(name, profile, cut=.52, broken=False):
    outline=[(-cut,1),(cut,1),(1,cut),(1,-cut),(cut,-1),(-cut,-1),(-1,-cut),(-1,cut)]
    rings=[]
    for i,(y,w,d,z) in enumerate(profile):
        row=[]
        for j,(u,v) in enumerate(outline):
            nick = (.24 if j==1 else .11 if j==2 else 0) if broken and i<2 else 0
            row.append((u*w,y+nick,v*d+z-nick*.8))
        rings.append(row)
    cast(name,rings,worn=broken)


shell('Elmo',[(-1,.64,.77,.03),(-.75,.95,.93,.05),(.36,1,1,0),(.74,.84,.87,-.06),(.96,.55,.67,-.13),(1,.29,.42,-.13)])
shell('Peitoral',[(-1,.58,.68,-.13),(-.67,.86,.95,0),(.28,1,1,0),(.73,.91,.92,-.06),(1,.66,.68,-.19)],.69,True)
shell('Manopla',[(-1,.73,.77,0),(-.88,.96,.94,0),(-.59,1,1,0),(.66,.85,.8,-.07),(1,.71,.62,-.12)],.6)
shell('Casco',[(-1,.8,.79,0),(-.85,1,1,0),(.81,1,1,0),(1,.8,.8,0)],.72)
shell('Punho',[(-1,.79,.78,.06),(-.65,1,1,0),(.46,.97,.93,0),(1,.76,.73,-.14)],.53,True)
shell('Ombreira',[(-1,.94,.96,0),(-.8,1,1,0),(-.67,.95,.95,0),(-.25,.93,.93,0),(.41,.78,.83,0),(.86,.54,.55,0),(1,.28,.33,0)],.43,True)
shell('Queixo',[(-1,.67,.88,.05),(-.76,.82,.98,0),(.73,1,.96,0),(1,.92,.8,-.12)],.6)
shell('Sucata',[(-1,1,.87,0),(-.52,.91,1,0),(.22,.66,.8,-.05),(.8,.42,.58,-.07),(1,.17,.39,-.1)],.45,True)


def lathe(name, profile, count, teeth=False):
    rows=[]
    for r,y in profile:
        ring=[]
        for i in range(count):
            a=math.tau*i/count
            d=r*(.82 if teeth and r>.8 and i%4 in (0,3) else 1)
            ring.append((math.sin(a)*d,y,math.cos(a)*d))
        rows.append(ring)
    cast(name,rows,True)


lathe('Coroa',[(.46,-.42),(.95,-.42),(1,-.3),(1,.32),(.94,.42),(.46,.42),(.39,.27),(.39,-.27)],40,True)
lathe('Pneu',[(.54,-.24),(.73,-.38),(.92,-.32),(1,-.19),(1,.19),(.92,.32),(.73,.38),(.54,.24)],16)
lathe('Flange',[(.56,-.53),(.95,-.53),(1,-.46),(1,-.31),(.78,-.31),(.78,.31),(1,.31),(1,.53),(.56,.53)],16)
lathe('Bobina',[(.65,-.53),(1,-.53),(1,-.41),(.9,-.41),(.9,.41),(1,.41),(1,.53),(.65,.53)],12)
out.append("}")
Path("src/StarterPlayer/StarterPlayerScripts/Matrizes.luau").write_text("\n".join(out)+"\n",encoding="utf8")
bpy.ops.wm.save_as_mainfile(filepath=str(Path("Arte/FerroVelho/Matrizes.blend").resolve()),compress=True)
