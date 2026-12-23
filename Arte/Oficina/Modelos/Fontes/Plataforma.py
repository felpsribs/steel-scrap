import sys; sys.path.insert(0, ".."); from lib import *
reset()
gun = fm.plain("Gunmetal", "#4c4e50", .5, .6); ring = fm.plain("RingSteel", "#6a6e71", .55, .55); dark = fm.plain("Dark", "#2c2e30", .4, .7)
cl = fm.plain("ClampSteel", "#8f8f8d", .6, .5); tab = fm.plain("Turntable", "#b9b9b8", .85, .3); cab = fm.plain("Cable", "#232425", 0, .85); glo = fm.plain("Glow", "#dff4ff", glow=3)
up = V((0, 0, 1)); O = V((0, 0, 0))
put("Base", rev(O, up, [(0, 7.08), (.05, 7.2), (.3, 7.2), (.4, 7.06), (.42, 7.0)], gun, 64))
put("Base", rev(O, up, [(.36, 5.98), (.6, 5.98), (.67, 5.9)], gun, 64))
put("Base", rev(O, up, [(.6, 5.62), (.675, 5.62), (.68, 5.6)], dark, 64))
put("Base", rev(O, up, [(.6, 5.14), (.86, 5.14), (.88, 5.1)], gun, 64))
for k in range(8):
    a = 45*k
    put("Base", sector(3.66, 5.1, a+.35, a+44.65, .84, .97, ring, 7, .03))
    put("Base", sector(4.14, 4.5, a+4.5, a+40.5, .95, .975, dark, 6))
    put("Base", sector(4.2, 4.44, a+5.2, a+39.8, .96, .99, glo, 7), "2")
    put("Base", sector(5.8, 6.82, a+12.5, a+32.5, .4, .445, gun, 5, .015)); put("Base", sector(5.98, 6.66, a+13.8, a+31.2, .42, .45, dark, 5))
    for i in range(11):
        put("Base", move(box((6.32, 0, .455), (.66, .07, .05), ring, 0), Rz(a+14.9+i*1.52)))
    for g in (7.5, 37.5): put("Base", bolt(V((5.78*math.cos(math.radians(a+g)), 5.78*math.sin(math.radians(a+g)), .665)), up, .075, cl, .035))
    for g in (12, 33): put("Base", bolt(V((3.88*math.cos(math.radians(a+g)), 3.88*math.sin(math.radians(a+g)), .965)), up, .055, cl, .025))
    for g in (9.5, 35.5): put("Base", bolt(V((6.98*math.cos(math.radians(a+g)), 6.98*math.sin(math.radians(a+g)), .405)), up, .06, cl, .03))
    put("Base", sector(7.1, 7.25, a+12, a+33, .1, .3, ring, 5, .02))
    for r, z in ((5.28, .74), (5.46, .73)):
        put("Base", tube([V((r*math.cos(math.radians(a+g)), r*math.sin(math.radians(a+g)), z)) for g in (-4, 7, 17, 28, 38, 49)], .06, cab, 9, 6))
    for g in (13, 32):
        put("Base", move(box((5.37, 0, .74), (.42, .14, .17), ring, .02), Rz(a+g)))
put("Base", rev(O, up, [(.5, 3.7), (.86, 3.7)], dark, 48))
put("Turntable", rev(O, up, [(.8, 3.5), (.95, 3.6), (.985, 3.6), (1.0, 3.57)], tab, 72))
J = {"Base": (None, V((0, 0, .2))), "Turntable": ("Base", V((0, 0, .9)))}
for k in range(8):
    j = f"Clamp{k+1}"; R = Rz(45*k); t = track()
    # perfil em (r,z): y = r
    put(j, prism([(7.5, .02), (7.5, .62), (6.98, 1.12), (6.2, 1.3), (5.72, 1.3), (5.72, 1.06), (6.15, 1.02), (6.72, .84), (7.22, .46), (7.22, .02)], -.46, .46, cl, "x", .05, 2))
    put(j, prism([(7.46, .06), (7.56, .06), (7.56, .5), (7.46, .54)], -.36, .36, cl, "x", .02))
    put(j, prism([(6.94, 1.1), (6.98, 1.17), (6.24, 1.345), (6.2, 1.28)], -.34, .34, cl, "x", .015))
    for s in (-1, 1): put(j, rod((s*.17, 5.6, 1.15), (s*.42, 5.6, 1.15), .15, cl, 14, .02))
    put(j, rod((-.47, 5.6, 1.15), (.47, 5.6, 1.15), .075, dark, 10))
    put(j, box((0, 5.44, 1.1), (.26, .4, .16), cl, .03)); put(j, box((0, 5.06, 1.035), (.8, .56, .11), cl, .03))
    put(j, box((0, 6.35, .92), (.5, .3, .34), dark, .03)); put(j, rod((-.56, 6.35, .86), (.56, 6.35, .86), .11, dark, 12, .02))
    for x in (-.28, .28):
        for y in (4.93, 5.2): put(j, bolt((x, y, 1.085), up, .06, dark, .025))
        for z in (.16, .4): put(j, bolt((x, 7.555, z), V((0, 1, 0)), .06, dark, .025))
    t(R)
    t = track()
    for s in (-1, 1):
        put("Base", prism([(6.08, .4), (6.62, .4), (6.56, .92), (6.46, 1.02), (6.24, 1.02), (6.14, .92)], *sorted((s*.5, s*.64)), gun, "x", .03))
        put("Base", bolt((s*.635, 6.35, .86), V((s, 0, 0)), .1, cl, .04))
    t(R); J[j] = ("Base", R @ V((0, 6.35, .86)))
export(J)
