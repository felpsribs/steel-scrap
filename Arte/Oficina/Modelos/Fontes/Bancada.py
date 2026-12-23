import sys; sys.path.insert(0, ".."); from lib import *
reset()
gun = fm.plain("Gunmetal", "#4d5153", .5, .6); top = fm.plain("TopSteel", "#7b7f82", .6, .45); dark = fm.plain("Dark", "#2e3133", .4, .7); lit = fm.plain("Steel", "#a2a5a7", .75, .38); mat_ = fm.plain("Mat", "#393634", 0, .9)
rub = fm.plain("Rubber", "#1f2021", 0, .85); scr = fm.plain("Screen", "#17303a", .2, .15); wood = fm.plain("Grip", "#7a5a38", 0, .7); cop = fm.plain("Copper", "#b9824e", .8, .35); glo = fm.plain("Glow", "#ffa63d", glow=3); cy = fm.plain("GlowCyan", "#a9f0ff", glow=3)
peg = fm.plain('Pegboard', '#626a6e', .4, .6); X = V((1, 0, 0)); Y = V((0, 1, 0)); Z = V((0, 0, 1)); b = "Bench"
def I(q): return Matrix.Identity(3) if q is None else q
def octa(w, d, c): return [(-w+c, -d), (w-c, -d), (w, -d+c), (w, d-c*.5), (w-c*.5, d), (-w+c*.5, d), (-w, d-c*.5), (-w, -d+c)]
# --- Tampo
put(b, prism(octa(6.5, 2.6, .8), 3.13, 3.6, top, "z", .09, 2))
put(b, prism(octa(6.36, 2.48, .76), 2.96, 3.15, dark, "z", 0)); put(b, prism(octa(6.48, 2.58, .8), 2.78, 2.97, gun, "z", .03))
for s in (-1, 1):
    q = [(s*2.7, -2.53), (s*5.72, -2.53), (s*6.43, -1.8), (s*6.43, 2.05), (s*6.3, 2.05), (s*6.3, -1.7), (s*5.6, -2.42), (s*2.8, -2.42)]
    put(b, prism(q, 3.0, 3.1, glo), "2")
    put(b, prism([(s*5.25, -2.5), (s*5.68, -2.5), (s*6.4, -1.78), (s*6.4, -1.25), (s*5.6, -1.25), (s*5.25, -1.6)], 3.58, 3.635, lit, "z", .015)); put(b, bolt((s*5.75, -1.75, 3.63), Z, .11, dark, .03))
    put(b, prism([(s*5.45, 2.5), (s*6.08, 2.5), (s*6.4, 2.17), (s*6.4, 1.5), (s*5.45, 1.5)], 3.58, 3.63, lit, "z", .015))
put(b, box((0, -2.56, 3.36), (4.15, .14, .4), gun, .03)); [put(b, bolt((x, -2.63, 3.42), -Y, .055, lit, .03)) for x in (-1.9, 1.9)]
put(b, prism(rrect(.18, .1, 7.6, 3.3, .14, 2), 3.58, 3.645, mat_, "z", .015)); [put(b, bolt((.18+x*3.6, .1+y*1.45, 3.64), Z, .06, lit, .02)) for x in (-1, 1) for y in (-1, 1)]
# --- Gaveteiros
for s in (-1, 1):
    c = s*4.34
    put(b, prism([(c-1.86, -2.05), (c-1.6, -2.3), (c+1.6, -2.3), (c+1.86, -2.05), (c+1.86, 2.3), (c-1.86, 2.3)], .2, 2.8, gun, "z", .03))
    for x in (-1, 1):
        for y in (-1, 1): put(b, box((c+x*1.62, y*2.12, 1.4), (.54, .5, 2.8), top if y < 0 else gun, .06, None, 1))
        for z in (.35, 2.5): put(b, bolt((c+x*1.7, -2.37, z), -Y, .055, lit, .03))
    put(b, box((c, -2.3, 2.62), (2.72, .1, .2), dark, 0)); 
    for z, h in ((2.13, .74), (1.37, .74), (.55, .84)):
        put(b, box((c, -2.34, z), (2.42, .12, h), top, .03)); y = -2.4
        put(b, prism([(c-.62, y+.02), (c-.62, y-.09), (c-.52, y-.17), (c+.52, y-.17), (c+.62, y-.09), (c+.62, y+.02), (c+.52, y+.02), (c+.46, y-.08), (c-.46, y-.08), (c-.52, y+.02)], z+.05, z+.17, lit, "z", .015))
        for x in (-1.07, 1.07):
            for w in (-1, 1): put(b, bolt((c+x, y, z+w*(h/2-.12)), -Y, .035, dark, .02))
    ox = c+s*1.86; put(b, box((ox, .02, 1.45), (.09, 3.55, 2.3), top, .03)); put(b, box((ox+s*.04, .85, .8), (.05, 1.15, .55), dark, .015))
    for i in range(5): put(b, box((ox+s*.065, .85, .62+i*.09), (.04, 1.0, .035), lit, 0))
    ix = c-s*1.86; put(b, box((ix, .02, 1.45), (.07, 3.4, 2.2), gun, .03))
put(b, box((0, 1.3, .62), (5.1, .4, .32), gun, .05)); put(b, box((0, 2.2, 2.0), (5.1, .12, 1.6), dark, .02))
for i, z in enumerate((2.62, 2.5)): put(b, tube([V((-2.6, 1.9, z)), V((-1, 1.8, z-.35)), V((.8, 1.85, z-.3)), V((2.6, 1.9, z))], .06, rub, 10, 6))
# --- Painel de ferramentas
for x in (-5.62, .06): put(b, prism([(2.55, 3.55), (2.55, 8.16), (1.5, 8.16), (1.34, 8.0), (1.34, 7.52), (1.86, 7.0), (1.86, 3.55)], x-.25, x+.25, top, "x", .05)); [put(b, bolt((x, yy, z), -Y, .065, lit, .03)) for yy, z in ((1.34, 7.86), (1.86, 6.75), (1.86, 4.0))]
put(b, box((-2.78, 2.3, 5.75), (5.4, .3, 4.4), gun, .02)); put(b, box((-2.78, 2.13, 5.55), (5.06, .06, 3.7), peg, .01))
put(b, box((-2.78, 1.98, 7.92), (5.3, 1.0, .34), top, .05)); put(b, box((-2.78, 1.95, 7.62), (4.35, .3, .26), dark, .03)); put(b, box((-2.78, 1.85, 7.55), (3.7, .18, .16), cy, .03), "3")
py = 2.1
def T(px, pz): return V(((px-878)/128.3, py-.09, 3.6+(663-pz)/128.3))
for px, a, z2, k in ((266, 262, 400, 1.0), (333, 258, 378, .88), (398, 255, 362, .74)):
    c = T(px, a); e = T(px, z2)
    put(b, tube([c+V((math.cos(t)*.13*k, 0, math.sin(t)*.13*k)) for t in [i*math.pi/4 for i in range(9)]], .05*k, lit, 12, 6)); put(b, box((c+e)/2, (.13*k, .06, (c-e).length-.2*k), lit, .015))
    r = .24*k; put(b, prism([(e.x-r*.35, e.z+r), (e.x+r*.35, e.z+r), (e.x+r, e.z+r*.2), (e.x+r*.75, e.z-r*.9), (e.x+r*.4, e.z-r*.75), (e.x+r*.35, e.z-r*.05), (e.x-r*.3, e.z-r*.05), (e.x-r*.4, e.z-r*.75), (e.x-r*.75, e.z-r*.9), (e.x-r, e.z+r*.2)], py-.13, py-.04, lit, "y", .01))
c = T(487, 265); put(b, rod(c-X*.26, c+X*.26, .13, lit, 12, .02)); put(b, rod(c, T(487, 400), .065, wood, 8))
c = T(777, 255); put(b, rod(c-X*.4, c+X*.05, .1, lit, 10, .02)); put(b, tube([c, c+V((.25, 0, .02)), c+V((.42, 0, -.12))], .065, lit, 5, 6)); put(b, rod(c-X*.05, T(773, 340), .06, wood, 8)); put(b, rod(T(773, 335), T(773, 448), .09, rub, 8, .02))
for s in (-1, 1): put(b, tube([T(578+s*6, 300), T(578+s*22, 335), T(578+s*34, 385), T(578+s*30, 430)], .065, rub, 6, 6)); put(b, prism([(T(578, 0).x, T(0, 300).z), (T(578+s*20, 0).x, T(0, 300).z), (T(578+s*8, 0).x, T(0, 238).z), (T(578, 0).x, T(0, 238).z)], py-.13, py-.04, lit, "y", .01))
put(b, rod(T(675, 230), T(675, 325), .1, dark, 8, .03)); put(b, rod(T(675, 325), T(675, 430), .035, lit, 6))
put(b, box(T(440, 523)-Y*.1, (1.08, .26, .12), top, .02))
for px, z0, m in ((397, 440, dark), (440, 440, dark), (484, 468, wood)): put(b, rod(T(px, z0)-Y*.1, T(px, 512)-Y*.1, .085, m, 8, .02)); put(b, rod(T(px, 520)-Y*.1, T(px, 605)-Y*.1, .03, lit, 6))
# --- Monitores
def monitor(c, yaw, w, h, tilt=-8, stand=True):
    t = track()
    put(b, prism(rrect(0, 0, w, h, .1, 2), -.09, .07, top, "y", .03)); put(b, prism(rrect(0, 0, w-.22, h-.22, .05, 2), -.105, -.05, scr, "y", 0), "4"); put(b, box((0, .1, 0), (w*.6, .12, h*.55), dark, .03))
    t(Matrix.Translation((0, 0, 0)) @ Matrix.Rotation(math.radians(tilt), 4, "X")); 
    if stand: put(b, box((0, .18, -h*.32-.2), (.3, .12, h*.5+.42), gun, .03)); put(b, prism([(-.5, -.25), (.5, -.25), (.6, .05), (.5, .5), (-.5, .5), (-.6, .05)], -c[2]+3.59, -c[2]+3.68, gun, "z", .02))
    t(Matrix.Translation(c) @ Rz(yaw))
monitor((-4.85, .75, 4.62), 28, 2.0, 1.4); monitor((-1.15, 1.15, 4.62), -10, 2.0, 1.4)
monitor((2.1, 1.75, 6.0), -6, 3.3, 1.95, -6, False)
put(b, box((2.1, 2.28, 4.75), (.34, .3, 2.4), gun, .05)); put(b, box((2.1, 2.05, 6.0), (.5, .5, .4), dark, .04)); put(b, box((2.1, 2.25, 3.66), (1.1, .6, .14), gun, .03)); [put(b, bolt((2.1+x*.42, 2.05, 3.72), Z, .05, lit, .03)) for x in (-1, 1)]
# --- Morsa com a mao em fabricacao
v = V((2.74, -.95, 0)); t = track()
put(b, rev(V((0, 0, 3.63)), Z, [(0, .68), (.12, .68), (.17, .62), (.17, .5), (.3, .46)], gun, 24))
for k in range(4): put(b, move(box((.72, 0, 3.7), (.42, .34, .14), gun, .03), Rz(45+90*k))); put(b, bolt(Rz(45+90*k) @ V((.8, 0, 3.77)), Z, .08, lit, .05))
put(b, box((0, .05, 4.1), (.72, .9, .62), top, .07)); put(b, box((0, .5, 4.55), (.88, .42, .42), top, .06)); put(b, box((0, -.62, 4.42), (.8, .4, .62), top, .06)); put(b, box((0, -.4, 4.62), (.92, .1, .26), lit, .015)); put(b, box((0, .27, 4.62), (.92, .1, .26), lit, .015))
put(b, box((0, -.2, 4.18), (.36, 1.5, .28), gun, .03)); put(b, rod((0, -.8, 4.22), (0, -1.16, 4.22), .13, lit, 12, .02)); put(b, rod((-.5, -1.08, 4.6), (.62, -1.08, 3.78), .05, lit, 8)); [put(b, rev(p, X, [(-.08, .04), (-.04, .085), (.04, .085), (.08, .04)], lit, 10)) for p in (V((-.5, -1.08, 4.6)), V((.62, -1.08, 3.78)))]
put(b, box((0, -.06, 4.78), (.95, .56, .56), top, .08, None, 2)); put(b, rod((.4, -.06, 4.8), (1.3, -.06, 4.8), .11, lit, 12))
for y, z in ((.12, 4.93), (.12, 4.67), (-.24, 4.93), (-.24, 4.67)): put(b, rod((.4, y, z), (1.2, y, z), .035, cop, 6))
put(b, rev(V((.72, -.06, 4.8)), X, [(0, .26), (.1, .26)], gun, 14)); put(b, rev(V((1.15, -.06, 4.8)), X, [(0, .24), (.04, .29), (.26, .29), (.3, .24)], gun, 8)); put(b, rod((-.44, -.06, 4.8), (-.68, -.06, 4.8), .18, dark, 14))
R = Matrix.Rotation(math.radians(12), 3, "Y"); put(b, box((-.98, -.06, 4.86), (.6, .62, .34), lit, .07, R, 2)); put(b, box((-.98, -.06, 5.03), (.36, .4, .06), gun, .02, R))
for i in range(4):
    y = -.28+i*.147; p = V((-1.25, y, 4.93)); d = V((-1, 0, .25)).normalized()
    for L_ in (.2, .17, .14):
        e = p+d*L_; put(b, rod(p, e, .062, lit, 8, .015)); put(b, rod(e-Y*.055, e+Y*.055, .045, dark, 8)); p = e; d = (Matrix.Rotation(math.radians(24), 3, "Y") @ d)
p = V((-.85, .22, 4.98)); d = V((-.35, .35, .8)).normalized()
for L_ in (.26, .2): e = p+d*L_; put(b, rod(p, e, .075, lit, 8, .015)); put(b, rev(e, d, [(-.03, .06), (.03, .06)], dark, 8)); p = e; d = V((-.6, .2, .75)).normalized()
t(Matrix.Translation(v))
# --- Pecas em fabricacao e projetor
P0 = V((-1.55, -.55, 3.63))
put(b, rev(P0, Z, [(0, .6), (.08, .6), (.14, .52), (.14, .42), (.1, .4)], gun, 28)); put(b, rev(P0, Z, [(.1, .4), (.155, .4), (.155, .33), (.12, .32)], cy, 28), "3"); put(b, rev(P0, Z, [(.1, .3), (.17, .3), (.2, .24)], dark, 20))
def gear(c, r, n, h, m):
    q = []
    for i in range(n):
        for f, rr in ((-.3, .84), (-.17, 1), (.17, 1), (.3, .84)): a = 2*math.pi*(i+f)/n; q.append((c[0]+math.cos(a)*r*rr, c[1]+math.sin(a)*r*rr))
    put(b, prism(q, c[2], c[2]+h, m, "z", 0)); put(b, rev(V(c), Z, [(0, r*.4), (h+.06, r*.4), (h+.06, r*.2), (h*.5, r*.2)], dark, 12))
gear((.35, -1.05, 3.64), .36, 12, .12, lit); gear((.95, -.62, 3.64), .24, 9, .16, cop); gear((.42, .55, 3.64), .28, 10, .1, top)
put(b, box((-4.4, -1.5, 3.68), (1.5, .95, .1), gun, .02)); [put(b, box(p, q, gun, .015)) for p, q in (((-4.4, -1.95, 3.78), (1.5, .07, .26)), ((-4.4, -1.05, 3.78), (1.5, .07, .26)), ((-5.13, -1.5, 3.78), (.07, .95, .26)), ((-3.67, -1.5, 3.78), (.07, .95, .26)), ((-4.4, -1.5, 3.76), (.05, .9, .2)))]
import random; random.seed(4)
for i in range(9): x = -4.95+(i % 3)*.19; y = -1.78+(i//3)*.27; put(b, bolt((x, y, 3.73), Z, .07, lit if i % 2 else cop, .1))
for i in range(3): put(b, rod((-4.2, -1.78+i*.28, 3.82), (-3.8, -1.74+i*.28, 3.82), .075, (cop, lit, top)[i], 10, .015))
put(b, rod((1.35, .95, 3.76), (-.35, 1.2, 3.76), .1, lit, 12, .02)); put(b, rod((.95, 1.01, 3.76), (.35, 1.1, 3.76), .15, gun, 12, .02))
# --- Braco de solda (perfil lateral; frente = -Y local, depois gira)
gra = fm.plain("Graphite", "#3b3e41", .55, .5); k = 84.0
def q(px, pz): return ((px-486)/k, (359-pz)/k)
def Q(px, pz, x=0): y, z = q(px, pz); return V((x, y, z))
A, E_, C, W = (486, 282), (552, 162), (460, 83), (364, 122); t = track()
put("ArmBase", prism([(-.55, -.72), (.55, -.72), (.74, -.5), (.74, .5), (.55, .72), (-.55, .72), (-.74, .5), (-.74, -.5)], .0, .17, gra, "z", .03)); [put("ArmBase", bolt((x*.55, y*.52, .165), Z, .07, lit, .05)) for x in (-1, 1) for y in (-1, 1)]
put("ArmBase", rev(V((0, 0, .15)), Z, [(0, .55), (.26, .55), (.31, .5)], gra, 24)); put("ArmBase", rev(V((0, 0, .3)), Z, [(0, .565), (.05, .565)], glo, 24), "2")
cA = q(*A)
for s in (-1, 1):
    put("ArmBase", prism([(-.33, .44), (.33, .44)]+arc(cA[0], cA[1], .33, 0, 180, 8), *sorted((s*.2, s*.36)), gra, "x", .025)); put("ArmBase", rev(Q(*A, s*.34), X*s, [(0, .26), (.07, .26), (.07, .17), (.1, .17)], lit, 18))
def link(j, a, c, w, x, r0, r1, m):
    a, c = V((0, *q(*a))), V((0, *q(*c))); d = (c-a).normalized(); n = X.cross(d); L_ = (c-a).length
    f = [(a+d*r0*.4+n*w), (a+d*r0*.4-n*w), (c-d*r1*.4-n*w*.85), (c-d*r1*.4+n*w*.85)]; put(j, prism([(p.y, p.z) for p in f], -x, x, m, "x", .035))
    f = [(a+d*L_*.33+n*w*.5), (a+d*L_*.33-n*w*.5), (a+d*L_*.7-n*w*.42), (a+d*L_*.7+n*w*.42)]; put(j, prism([(p.y, p.z) for p in f], -x-.015, x+.015, dark, "x", 0))
put("ArmShoulder", rod(Q(*A, -.2), Q(*A, .2), .28, dark, 18)); link("ArmShoulder", A, E_, .2, .17, .33, .3, top)
for s in (-1, 1): put("ArmShoulder", rev(Q(*E_, s*.1), X*s, [(0, .29), (.17, .29), (.2, .26), (.2, .16), (.24, .16)], gra, 18)); put("ArmShoulder", rev(Q(*E_, s*.2), X*s, [(0, .13), (.055, .13)], lit, 14))
put("ArmElbow", rod(Q(*E_, -.1), Q(*E_, .1), .27, dark, 18)); link("ArmElbow", E_, C, .19, .1, .3, .28, top)
put("ArmElbow", rev(Q(*C, -.24), X, [(0, .22), (.03, .26), (.45, .26), (.48, .22)], gra, 18)); [put("ArmElbow", rev(Q(*C, s*.23), X*s, [(0, .14), (.05, .14)], lit, 14)) for s in (-1, 1)]
link("ArmElbow", C, W, .16, .15, .28, .2, top); [put("ArmElbow", rev(Q(*W, s*.08), X*s, [(0, .19), (.12, .19), (.14, .16)], gra, 16)) for s in (-1, 1)]
for s in (-.07, .07): put("ArmElbow", tube([Q(556, 150, s), Q(578, 128, s), Q(556, 108, s), Q(520, 112, s)], .045, rub, 8, 6))
put("ArmShoulder", tube([Q(506, 285), Q(540, 270), Q(556, 235), Q(548, 200)], .05, rub, 8, 6))
D_ = (Q(298, 200)-Q(*W)).normalized(); w = Q(*W)
put("ArmWrist", rod(w-X*.09, w+X*.09, .17, dark, 14)); put("ArmWrist", rev(w, D_, [(.06, .13), (.2, .16), (.28, .19), (.36, .19), (.38, .15), (.72, .13), (.76, .1)], gra, 16)); put("ArmWrist", rev(w, D_, [(.38, .155), (.43, .155)], glo, 16), "2")
put("ArmWrist", rev(w, D_, [(.74, .07), (.9, .06), (.93, .045), (1.2, .012)], cop, 10)); put("ArmWrist", tube([Q(376, 128), Q(384, 150), Q(366, 162), Q(344, 150)], .035, rub, 8, 6))
M = Matrix.Translation((5.1, .4, 3.62)) @ Rz(-65); t(M)
J = {b: (None, V((0, 0, 2))), "ArmBase": (b, M @ V((0, 0, .16))), "ArmShoulder": ("ArmBase", M @ Q(*A)), "ArmElbow": ("ArmShoulder", M @ Q(*E_)), "ArmWrist": ("ArmElbow", M @ w)}
export(J)
