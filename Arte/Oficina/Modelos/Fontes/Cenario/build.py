# Arquitetura modular da oficina. Sala 60 x 54, eixos: x direita, y = -Z do jogo, z altura.
import sys; sys.path.insert(0, ".."); from lib import *
import os
which = sys.argv[-1]; reset()
#            nome: cor, metal, rugosidade, relevo, desgaste
SPEC = {"Concreto": ("#8b8a86", 0, .82, 1.0, .10), "Aco": ("#74777a", .75, .42, .15, .55), "Grafite": ("#34373a", .6, .5, .2, .45), "Escuro": ("#1f2123", .4, .6, .2, .3),
        "Piso": ("#1e2023", .1, .15, .06, .12), "Junta": ("#8d9092", .85, .35, .1, .4), "Telha": ("#26292c", .5, .58, .2, .3), "Borracha": ("#161718", 0, .85, .3, .1)}
m = {k: fm.plain(k, v[0], v[1], v[2]) for k, v in SPEC.items()}
con, aco, gra, esc, pis, jun, tel, bor = m.values()
glo = fm.plain("Luz", "#fff1dc", glow=3); cy = fm.plain("LuzFria", "#bfeaff", glow=3); am = fm.plain("Ambar", "#ff8a2a", glow=3)
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1)); J = "M"
def px(pts, lo, hi, mat, bv=.04, g="1"): return put(J, prism(pts, lo, hi, mat, "y", bv), g)       # perfil (x,z) ao longo de y
def slab(a, b, t, lo, hi, mat, bv=.04, g="1"):                                                  # chapa entre dois pontos do perfil, espessura t para dentro
    a, b = V((a[0], 0, a[1])), V((b[0], 0, b[1])); d = (b-a).normalized(); n = V((-d.z, 0, d.x))
    q = [a, b, b+n*t, a+n*t]; return px([(p.x, p.z) for p in q], lo, hi, mat, bv, g)
K0, K1, R = (29.3, 9.3), (23.6, 19.2), (0, 24.6)       # joelho, beiral e cumeeira (face interna do fechamento)
def on(a, b, t): return (a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t)

if which == "vao":            # painel lateral entre porticos, y de -4 a 4
    H = 3.98
    px([(30.4, 0), (29.7, 0), (29.7, 9.2), (30.4, 9.2)], -H, H, esc, 0)
    px([(29.75, 0), (28.7, 0), (28.7, .55), (28.95, .8), (29.75, .8)], -H, H, gra, .05)
    for s in (-1, 1):
        px([(29.75, .95), (29.2, .95), (29.2, 3.0), (29.75, 3.0)], s*2-1.86, s*2+1.86, gra, .07)
        for i in range(6): put(J, box((29.16, s*2, 1.3+i*.24), (.16, 2.5, .1), esc, .02))
        px([(29.75, 3.2), (29.38, 3.2), (29.38, 7.7), (29.75, 7.7)], s*2-1.9, s*2+1.9, aco, .08)
        px([(29.45, 3.55), (29.28, 3.55), (29.28, 7.35), (29.45, 7.35)], s*2-1.55, s*2+1.55, aco, .05)
        for y in (-1.72, 1.72):
            for z in (3.38, 7.52): put(J, bolt((29.38, s*2+y, z), -X, .07, jun, .04))
    px([(29.75, 7.95), (28.75, 7.95), (28.5, 8.2), (28.5, 8.95), (29.75, 8.95)], -H, H, gra, .06); put(J, box((28.98, 0, 7.93), (.26, 7.4, .1), glo, 0), "2")
    slab(on(K0, K1, .0), on(K0, K1, 1), -.5, -H, H, esc, 0)
    for lo, hi in ((.02, .5), (.515, .985)):
        for s in (-1, 1):
            a, b = on(K0, K1, lo), on(K0, K1, hi); slab(a, b, .34, s*1.99-1.94, s*1.99+1.94, con, .06)
            d = (V((b[0]-a[0], 0, b[1]-a[1]))).normalized(); n = V((-d.z, 0, d.x)); L = math.hypot(b[0]-a[0], b[1]-a[1])
            for y in (-1.45, 1.45):
                for t in (.55, L-.55): p = V((a[0], 0, a[1]))+d*t+n*.33+Y*(s*1.99+y); put(J, rev(p, n, [(0, .13), (.03, .13), (.03, .09), (.008, .085)], esc, 10))
    px([(24.6, 18.7), (23.1, 18.7), (22.7, 19.2), (22.7, 20.1), (24.6, 20.1)], -H, H, gra, .05)
elif which == "portico":      # meia estrutura: coluna, joelho e viga ate a cumeeira
    w = .62
    def ibeam(a, b, d0, d1, t=.16):      # alma + abas; d = altura do perfil para dentro
        a, b = V((a[0], 0, a[1])), V((b[0], 0, b[1])); d = (b-a).normalized(); n = V((-d.z, 0, d.x)); f = lambda q: [(p.x, p.z) for p in q]
        px(f([a, b, b+n*d1, a+n*d0]), -.2, .2, gra, .02); px(f([a, b, b+n*t, a+n*t]), -w, w, gra, .03)
        px(f([a+n*(d0-t), b+n*(d1-t), b+n*d1, a+n*d0]), -w, w, aco, .04); return a, b, d, n
    a, b, d, n = ibeam((30, 0), (30, 9.6), 1.75, 1.9)
    for z in (2.6, 5.2, 7.8): put(J, box((29.1, 0, z), (1.55, 1.1, .12), gra, .015))
    for s in (-1, 1): put(J, box((28.14, s*.4, 5.6), (.1, .16, 5.6), esc, .02))
    put(J, box((28.13, 0, 5.6), (.1, .34, 5.3), glo, .02), "2")
    put(J, box((29.0, 0, .3), (2.7, 1.9, .6), esc, .08)); put(J, box((29.0, 0, .72), (2.4, 1.6, .28), aco, .06))
    for x in (28.05, 29.8):
        for s in (-1, 1): put(J, bolt((x, s*.62, .85), Z, .12, jun, .1))
    k0, k1 = (30, 9.4), (24.2, 19.5); a, b, d, n = ibeam(k0, k1, 1.95, 1.6)
    L = (b-a).length; c = a+d*L*.5+n*1.86; R_ = Matrix((d, Y, d.cross(Y))).transposed()
    for s in (-1, 1): put(J, box(c+Y*s*.4+n*.0, (8.6, .16, .1), esc, .02, R_))
    put(J, box(c, (8.3, .34, .1), glo, .02, R_), "2")
    for t in (.25, .5, .75): put(J, box(a+d*L*t+n*.85, (.12, 1.1, 1.45), gra, .015, R_))
    px([(30.05, 8.2), (27.75, 8.2), (27.5, 9.4), (27.35, 10.4), (29.3, 11.2), (30.05, 9.6)], -.72, .72, aco, .06)      # chapa do joelho
    for s in (-1, 1):
        for p in ((28.2, 8.6), (29.6, 8.6), (27.95, 9.9), (28.9, 10.5)): put(J, bolt((p[0], s*.72, p[1]), Y*s, .13, jun, .07))
    a, b, d, n = ibeam((24.4, 19.6), (0, 25.1), 1.55, 1.15)
    px([(24.9, 18.4), (22.6, 18.0), (20.8, 18.95), (20.7, 20.3), (24.2, 19.9)], -.7, .7, aco, .06)
    for s in (-1, 1):
        for p in ((23.6, 18.7), (22.3, 18.7), (21.3, 19.6)): put(J, bolt((p[0], s*.7, p[1]), Y*s, .12, jun, .07))
    put(J, box((.55, 0, 24.3), (1.1, 1.5, 1.7), aco, .06)); L = (b-a).length
    for t in (.3, .55, .8): put(J, box(a+d*L*t+n*.7, (.12, 1.1, 1.15), gra, .015, Matrix((d, Y, d.cross(Y))).transposed()))
elif which in ("teto", "claraboia"):
    H = 4.45; A, B = (24.2, 19.75), (0, 25.25); d = V((B[0]-A[0], 0, B[1]-A[1])); L = d.length; d.normalize(); n = V((-d.z, 0, d.x)); R_ = Matrix((d, Y, d.cross(Y))).transposed(); at = lambda t, h, y=0: V((A[0], y, A[1]))+d*L*t+n*h
    sky = which == "claraboia"; lim = [(0, 1)] if not sky else [(0, .17), (.83, 1)]
    for a, b in lim:
        put(J, box(at((a+b)/2, -.1), (L*(b-a), 2*H, .2), tel, 0, R_)); k = max(1, round(7*(b-a)))
        for i in range(k):
            for s in (-1, 1): put(J, box(at(a+(b-a)*(i+.5)/k, .06, s*2.1), (L*(b-a)/k-.16, 4.0, .16), tel, .05, R_))
    for t in ((.17, .5, .83) if not sky else (.17, .83)):
        put(J, box(at(t, .42), (.5, 2*H, .75), gra, .04, R_)); put(J, box(at(t, .85), (.8, 2*H, .14), aco, .03, R_))
    if sky:
        for i in range(1, 4): put(J, box(at(.17+.66*i/4, .12), (.22, 2*H, .3), gra, .03, R_))
        for y in (-2.95, -1.0, 1.0, 2.95): put(J, box(at(.5, .16, y), (L*.66, .2, .34), gra, .03, R_))
    else:
        put(J, box(at(.36, 1.15), (.95, 7.8, .34), esc, .05, R_)); put(J, box(at(.36, 1.33), (.5, 7.3, .06), glo, 0, R_), "2")
        for y in (-3, 3): put(J, box(at(.36, .6, y), (.14, .14, 1.0), aco, .01, R_))
        put(J, rod((3.3, -4.5, 22.9), (3.3, 4.5, 22.9), .62, gra, 18)); [put(J, rod((3.3, y-.14, 22.9), (3.3, y+.14, 22.9), .7, aco, 18)) for y in (-2.6, 2.6)]
        for i, x in enumerate((8.2, 8.75, 9.3)): put(J, rod((x, -4.5, 22.05), (x, 4.5, 22.05), .15, (aco, gra, aco)[i], 8))
        for y in (-2.2, 2.2): put(J, box((8.75, y, 22.25), (1.7, .22, .12), esc, .02))
elif which == "empena":       # parede de fundo inteira, face interna em y=0 olhando para -y
    prof = [(30.4, 0), (30.4, 9.4), (24.6, 19.6), (0, 25.3), (-24.6, 19.6), (-30.4, 9.4), (-30.4, 0)]
    put(J, prism(prof, .5, 1.1, esc, "y", 0))
    top = lambda x: 25.0-(abs(x)*.225 if abs(x) < 24.4 else 5.49+(abs(x)-24.4)*1.75)
    xs = [-28.8, -24, -18, -12, -6, 0, 6, 12, 18, 24, 28.8]
    for a, b in zip(xs, xs[1:]):
        for z0, z1, mt in ((.95, 4.3, gra), (4.5, 9.4, aco), (10.2, 99, con)):
            za, zb = min(z1, top(a)-.5), min(z1, top(b)-.5)
            if za > z0+.6 and zb > z0+.6: put(J, prism([(a+.08, z0), (b-.08, z0), (b-.08, zb), (a+.08, za)], .12, .55, mt, "y", .06))
        c = (a+b)/2
        for i in range(4): put(J, box((c, .1, 1.6+i*.3), (min(3.6, b-a-1), .12, .12), esc, .02))
    put(J, box((0, .2, .45), (57.5, .9, .9), esc, .06)); put(J, box((0, .0, 9.8), (57.4, 1.1, .6), gra, .06)); put(J, box((0, -.1, 9.46), (54, .3, .1), glo, 0), "2")
    for x in xs[1:-1]:
        put(J, box((x, .02, top(x)/2), (.62, .7, top(x)-.3), gra, .05)); put(J, box((x, -.32, 5.6), (.3, .12, 6.6), aco, .03))
elif which == "piso":         # placa 10 x 9, topo em z=0
    for sx in (-1, 1):
        for sy in (-1, 1): put(J, box((sx*2.5, sy*2.25, -.1), (4.93, 4.43, .2), pis, .025))
    put(J, box((0, 0, -.16), (10, 9, .2), jun, 0))
elif which == "anel":         # piso tecnico em volta da plataforma, raio 7.3 a 13.6
    n = 72
    put(J, sector(7.2, 13.6, 0, 180, -.05, .05, esc, 36)); put(J, sector(7.2, 13.6, 180, 360, -.05, .05, esc, 36))
    for k in range(12):
        a = 30*k; put(J, sector(8.75, 12.35, a+.5, a+29.5, .0, .09, gra if k % 2 else aco, 8, .025))
        put(J, sector(12.6, 13.5, a+.3, a+29.7, .0, .08, aco, 8, .025)); put(J, sector(7.7, 8.5, a+.6, a+29.4, .0, .08, gra, 8, .02))
        for r in (9.0, 12.1):
            for g in (2.2, 27.8): q = math.radians(a+g); put(J, bolt((r*math.cos(q), r*math.sin(q), .085), Z, .1, jun, .02))
        for i in range(5): put(J, move(box((10.55, 0, .1), (2.0, .1, .04), esc, 0), Rz(a+9+i*3)))
    put(J, sector(8.53, 8.72, 0, 180, .03, .1, cy, 40), "2"); put(J, sector(8.53, 8.72, 180, 360, .03, .1, cy, 40), "2")

if not bag: exec(open("moveis.py", encoding="utf8").read())
# ---- junta, UV e texturas proprias (borda gasta, sujeira nas juntas, grao)
objs = {g: fm.join(f"P_{which}__{g}", o) for (j, g), o in bag.items()}
o = objs["1"]; me = o.data; S = bpy.context.scene
S.render.engine = "CYCLES"; S.cycles.device = "CPU"; S.cycles.samples = 10; S.cycles.use_denoising = False
size = 2048 if which == "empena" else 1024
for q in bpy.context.view_layer.objects: q.select_set(q == o)
bpy.context.view_layer.objects.active = o
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.0025, area_weight=0, scale_to_bounds=False); bpy.ops.object.mode_set(mode="OBJECT")
used = [s.material for s in o.material_slots]; imgs = {k: bpy.data.images.new(k, size, size, float_buffer=False) for k in ("Color", "MetalRough", "Relief")}
for k in ("MetalRough", "Relief"): imgs[k].colorspace_settings.name = "Non-Color"
def nodes(mt):
    sp = SPEC[mt.name.split(".")[0]]; nt = mt.node_tree; nt.nodes.clear(); N = nt.nodes.new; Lk = nt.links.new
    def math_(op, a, b=None, clamp=False):
        q = N("ShaderNodeMath"); q.operation = op; q.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, (int, float)): q.inputs[i].default_value = v
            else: Lk(v, q.inputs[i])
        return q.outputs[0]
    tc = N("ShaderNodeTexCoord").outputs["Object"]
    def noise(sc, det=6, stretch=None):
        t = N("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = sc; t.inputs["Detail"].default_value = det
        if stretch: mp = N("ShaderNodeMapping"); mp.inputs["Scale"].default_value = stretch; Lk(tc, mp.inputs[0]); Lk(mp.outputs[0], t.inputs["Vector"])
        else: Lk(tc, t.inputs["Vector"])
        return t.outputs["Fac"]
    big, mid, fine, run = noise(.28, 4), noise(1.4, 8), noise(14, 4), noise(1.0, 6, (2.2, 2.2, .16))
    geo = N("ShaderNodeNewGeometry").outputs["Normal"]; bv = N("ShaderNodeBevel"); bv.samples = 6; bv.inputs["Radius"].default_value = .075
    dot = N("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"; Lk(bv.outputs[0], dot.inputs[0]); Lk(geo, dot.inputs[1])
    edge = math_("MULTIPLY", math_("MULTIPLY", math_("SUBTRACT", .995, dot.outputs["Value"]), 9, True), math_("MULTIPLY", math_("SUBTRACT", mid, .34), 3.6, True), True); edge = math_("MULTIPLY", edge, sp[4])
    ao = N("ShaderNodeAmbientOcclusion"); ao.samples = 10; ao.inputs["Distance"].default_value = 1.1; a = math_("ADD", .42, math_("MULTIPLY", ao.outputs["AO"], .58))
    tone = math_("ADD", math_("ADD", .60, math_("MULTIPLY", big, .34)), math_("ADD", math_("MULTIPLY", mid, .26), math_("MULTIPLY", run, .22)))
    if sp[3] > .5: tone = math_("SUBTRACT", tone, math_("MULTIPLY", math_("SUBTRACT", fine, .56), 1.2, True))
    rgb = N("ShaderNodeRGB"); h = sp[0].lstrip("#"); rgb.outputs[0].default_value = [((int(h[i:i+2], 16)/255+.055)/1.055)**2.4 for i in (0, 2, 4)]+[1]
    mul = N("ShaderNodeVectorMath"); mul.operation = "SCALE"; Lk(rgb.outputs[0], mul.inputs[0]); Lk(math_("MULTIPLY", tone, a), mul.inputs["Scale"])
    mix = N("ShaderNodeMix"); mix.data_type = "RGBA"; Lk(edge, mix.inputs["Factor"]); Lk(mul.outputs[0], mix.inputs[6]); mix.inputs[7].default_value = (.42, .43, .44, 1) if sp[1] > .2 else (.40, .39, .37, 1)
    ro = math_("SUBTRACT", math_("ADD", sp[2], math_("MULTIPLY", math_("SUBTRACT", mid, .5), .34 if sp[2] < .6 else .16)), math_("MULTIPLY", edge, .15), True)
    cmb = N("ShaderNodeCombineColor"); Lk(ro, cmb.inputs[1]); cmb.inputs[2].default_value = sp[1]
    em = N("ShaderNodeEmission"); out = N("ShaderNodeOutputMaterial"); pr = N("ShaderNodeBsdfPrincipled"); bp = N("ShaderNodeBump"); bp.inputs["Distance"].default_value = .05; bp.inputs["Strength"].default_value = .22+.5*sp[3]
    hgt = math_("ADD", math_("MULTIPLY", fine, sp[3]*.8), math_("MULTIPLY", mid, .5)); Lk(hgt, bp.inputs["Height"]); Lk(bv.outputs[0], bp.inputs["Normal"]); Lk(bp.outputs[0], pr.inputs["Normal"])
    tg = N("ShaderNodeTexImage"); nt.nodes.active = tg
    def mode(k):
        tg.image = imgs[k]
        if k == "Relief": Lk(pr.outputs[0], out.inputs[0])
        else: Lk((mix.outputs[2] if k == "Color" else cmb.outputs[0]), em.inputs[0]); Lk(em.outputs[0], out.inputs[0])
    return mode
modes = [nodes(q) for q in used]
for k in imgs:
    [f(k) for f in modes]; bpy.ops.object.bake(type="NORMAL" if k == "Relief" else "EMIT", margin=6, use_clear=True)
    imgs[k].filepath_raw = os.path.abspath(f"{which}_{k}.png"); imgs[k].file_format = "PNG"; imgs[k].save()
fin = bpy.data.materials.new("Painted"); fin.use_nodes = True; nt = fin.node_tree; p = nt.nodes["Principled BSDF"]
def tx(k): t = nt.nodes.new("ShaderNodeTexImage"); t.image = imgs[k]; return t
nt.links.new(tx("Color").outputs[0], p.inputs["Base Color"]); sc = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(tx("MetalRough").outputs[0], sc.inputs[0]); nt.links.new(sc.outputs[1], p.inputs["Roughness"]); nt.links.new(sc.outputs[2], p.inputs["Metallic"])
nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(tx("Relief").outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], p.inputs["Normal"])
me.materials.clear(); me.materials.append(fin)
for f in me.polygons: f.material_index = 0
bpy.ops.object.select_all(action="DESELECT")
bpy.ops.export_scene.gltf(filepath=os.path.abspath(which+".glb"), export_format="GLB", export_yup=True, export_apply=True)
for q in objs.values(): q.data.calc_loop_triangles()
print("TRIS", which, {k: len(q.data.loop_triangles) for k, q in objs.items()})
