# Ajudantes comuns dos equipamentos da oficina (roda dentro do Blender, com kit/forms.py)
import sys, math, json, bpy, bmesh
from mathutils import Vector, Matrix
sys.path.insert(0, "kit")
import forms as fm
V = Vector
bag = {}                       # junta -> [(objeto, grupo)]

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def put(joint, o, group="1"):
    bag.setdefault((joint, group), []).append(o)
    return o

def mesh(name, v, f, mat, bevel=0.0, seg=2):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in v], [], f)
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    return fm.finish(o, bevel, mat, seg)

def frame(d, up=V((1, 0, 0))):
    d = d.normalized()
    if abs(d.dot(up)) > .98: up = V((0, 0, 1))
    a = d.cross(up).normalized(); return a, d.cross(a).normalized()

def rev(a, d, prof, mat, sides=16, bevel=0.0):
    """Solido de revolucao: perfil [(distancia ao longo de d, raio)] a partir de a."""
    a, d = V(a), V(d).normalized(); p, q = frame(d); v, f = [], []
    for t, r in prof:
        v += [a + d*t + (p*math.cos(2*math.pi*(k+.5)/sides) + q*math.sin(2*math.pi*(k+.5)/sides))*r for k in range(sides)]
    n = len(prof)
    for i in range(n-1):
        f += [(i*sides+k, i*sides+(k+1) % sides, (i+1)*sides+(k+1) % sides, (i+1)*sides+k) for k in range(sides)]
    f += [tuple(range(sides))[::-1], tuple(range((n-1)*sides, n*sides))]
    return mesh("rev", v, f, mat, bevel)

def rod(a, b, r, mat, sides=12, ch=0.0):
    a, b = V(a), V(b); L = (b-a).length
    pr = [(0, r-ch), (ch, r), (L-ch, r), (L, r-ch)] if ch else [(0, r), (L, r)]
    return rev(a, b-a, pr, mat, sides)

def tube(pts, r, mat, n=16, sides=8):
    line = fm.through(pts, n); v, f = [], []
    d0 = (line[1]-line[0]).normalized(); p, q = frame(d0)
    for i, c in enumerate(line):
        d = (line[min(i+1, n)]-line[max(i-1, 0)]).normalized()
        p = (p - d*p.dot(d)).normalized(); q = d.cross(p)
        v += [c + (p*math.cos(2*math.pi*k/sides)+q*math.sin(2*math.pi*k/sides))*r for k in range(sides)]
    for i in range(n):
        f += [(i*sides+k, i*sides+(k+1) % sides, (i+1)*sides+(k+1) % sides, (i+1)*sides+k) for k in range(sides)]
    f += [tuple(range(sides))[::-1], tuple(range(n*sides, (n+1)*sides))]
    return mesh("tube", v, f, mat)

def box(c, s, mat, bevel=.03, rot=None, seg=1):
    c = V(c); h = V(s)/2; R = rot or Matrix.Identity(3)
    v = [c + R @ V((x*h.x, y*h.y, z*h.z)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return mesh("box", v, f, mat, bevel, seg)

def cutbox(o, c, s, rot=None):
    t = box(c, s, None, 0, rot); return fm._with(o, t, "DIFFERENCE", 0, None, 1)

def bolt(p, d, r, mat, h=.05):
    return rev(V(p)-V(d).normalized()*.02, d, [(0, r), (.02+h*.6, r), (.02+h, r*.72)], mat, 6)

def arc(cx, cy, r, a0, a1, n):
    return [(cx+r*math.cos(math.radians(a0+(a1-a0)*i/n)), cy+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]

def export(joints, out="model"):
    """joints: {nome: (pai, pivo)}. Um objeto por junta e grupo."""
    tris = {}
    for (j, g), objs in bag.items():
        name = f"P_{j}__{g}" if joints else f"{j}" + ("" if g == "1" else f"_{g}")
        o = fm.join(name, objs)
        o.data.calc_loop_triangles(); tris[name] = len(o.data.loop_triangles)
    if joints:
        json.dump({"bones": {k: {"parent": p, "joint": [round(c, 4) for c in q]} for k, (p, q) in joints.items()}}, open("rig.json", "w"), indent=1)
    fm.save(out+".glb"); bpy.ops.wm.save_as_mainfile(filepath=bpy.path.abspath("//") + out + ".blend" if bpy.data.filepath else __import__("os").path.abspath(out+".blend"))
    print("TRIS", sum(tris.values()), tris)

def prism(pts, lo, hi, mat, axis="z", bevel=.03, seg=1):
    """Extrusao de um contorno. axis z: (x,y); y: (x,z); x: (y,z)."""
    area = sum(pts[i][0]*pts[(i+1) % len(pts)][1]-pts[(i+1) % len(pts)][0]*pts[i][1] for i in range(len(pts)))
    if area < 0: pts = pts[::-1]
    m = {"z": lambda a, b, h: (a, b, h), "y": lambda a, b, h: (a, h, b), "x": lambda a, b, h: (h, a, b)}[axis]
    n = len(pts); v = [m(a, b, lo) for a, b in pts]+[m(a, b, hi) for a, b in pts]
    f = [tuple(range(n))[::-1], tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]
    if axis == "y": f = [t[::-1] for t in f]
    return mesh("prism", v, f, mat, bevel, seg)

def rrect(cx, cy, w, h, r, n=3):
    o = []
    for sx, sy, a in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        o += arc(cx+sx*(w/2-r), cy+sy*(h/2-r), r, a, a+90, n)
    return o

def sector(r0, r1, a0, a1, z0, z1, mat, n=6, bevel=0.0):
    return prism(arc(0, 0, r1, a0, a1, n)+arc(0, 0, r0, a1, a0, n), z0, z1, mat, "z", bevel)

def move(o, M):
    o.data.transform(M.to_4x4()); o.data.update(); return o

def Rz(d): return Matrix.Rotation(math.radians(d), 4, "Z")
def inter(a, b, bevel, mat, seg=1): return fm._with(a, b, "INTERSECT", bevel, mat, seg)
def track():
    """Marca os objetos criados a partir daqui, para mover em grupo."""
    have = set(bpy.data.objects); return lambda M: [move(o, M) for o in bpy.data.objects if o not in have and o.type == "MESH"]
