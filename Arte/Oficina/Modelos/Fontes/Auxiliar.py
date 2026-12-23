import sys; sys.path.insert(0, ".."); from lib import *
reset()
wht = fm.plain("Paint", "#c9c7c1", .1, .55); ste = fm.plain("Steel", "#6c6d6e", .6, .5); dk = fm.plain("Dark", "#38393b", .4, .65); rub = fm.plain("Tyre", "#28292a", 0, .9)
cy = fm.plain("Eye", "#5fe0ff", glow=3); am = fm.plain("Tip", "#ffb347", glow=3); X = V((1, 0, 0)); Z = V((0, 0, 1)); Y = V((0, 1, 0))
def F(px, py): return ((px-667)/520, (1888-py)/520)
def D(px, py): return ((px-502)/520, (1888-py)/520)
# --- Cabeca
def headbox(g):
    fr = [(-.535-g, 2.62), (-.535-g, 3.04), (-.43-g*.7, 3.17+g*.7), (-.25, 3.225+g), (.25, 3.225+g), (.43+g*.7, 3.17+g*.7), (.535+g, 3.04), (.535+g, 2.62), (.43+g*.7, 2.47-g*.7), (.25, 2.43-g), (-.25, 2.43-g), (-.43-g*.7, 2.47-g*.7)]
    a = inter(prism(rrect(.057, 2.828, .99+2*g, .8+2*g, .27+g, 4), -.7, .7, None, "x", 0), prism(fr, -1, 1, None, "y", 0), 0, None)
    return inter(a, prism(rrect(0, .057, 1.09+2*g, 1.0+2*g, .2+g, 3), 2, 3.6, None, "z", 0), 0, None)
put("Head", fm.finish(headbox(0), .02, wht, 1))
def shell(poly, axis, lo, hi, g, mat, src):    # chapa que acompanha a superficie
    o = src(g); return inter(o, prism(poly, lo, hi, None, axis, 0), .006, mat)
put("Head", shell([(-.25, 3.3), (.25, 3.3), (.25, 3.12), (.21, 3.075), (-.21, 3.075), (-.25, 3.12)], "y", -.6, .7, .013, wht, headbox))
put("Head", shell([(-.23, 2.4), (.23, 2.4), (.23, 2.49), (.19, 2.53), (-.19, 2.53), (-.23, 2.49)], "y", -.6, .7, .013, wht, headbox))
put("Head", prism(rrect(0, 2.795, .85, .36, .15, 4), -.462, -.3, dk, "y", .02))
for s in (-1, 1):
    c = V((s*.24, -.45, 2.79))
    put("Head", rev(c, -Y, [(0, .132), (.035, .132), (.045, .118), (.045, .1), (.02, .098)], ste, 20))
    put("Head", rev(c, -Y, [(0, .1), (.035, .1), (.048, .075), (.054, .035)], cy, 18), "2")
    c = V((s*.5, .04, 2.79))
    put("Head", rev(c, X*s, [(0, .205), (.07, .205), (.105, .175), (.105, .135), (.085, .13)], ste, 24)); put("Head", rev(c, X*s, [(.05, .115), (.115, .115), (.125, .1)], ste, 20))
    for k in range(4):
        a = math.radians(45+90*k); put("Head", bolt(c+V((s*.122, math.cos(a)*.075, math.sin(a)*.075)), X*s, .012, dk, .008))
put("Head", rev(V((-.177, .04, 3.2)), Z, [(0, .055), (.04, .055), (.07, .03), (.07, .017), (.24, .013)], ste, 12)); put("Head", rev(V((-.177, .04, 3.43)), Z, [(0, .019), (.05, .019), (.07, .01)], am, 10), "2")
# --- Tronco
def body(g):
    side = [(-.13-g, 2.265+g), (.36+g, 2.265+g), (.5+g, 2.0), (.5+g, 1.9), (.385+g, 1.11-g), (-.35-g, 1.11-g), (-.42-g, 1.9), (-.42-g, 1.96+g)]
    fr = [(-.4-g, 2.265+g), (.4+g, 2.265+g), (.475+g, 2.17), (.475+g, 1.94), (.385+g, 1.11-g), (-.385-g, 1.11-g), (-.475-g, 1.94), (-.475-g, 2.17)]
    return inter(prism(side, -.6, .6, None, "x", 0), prism(fr, -.8, .8, None, "y", 0), 0, None)
b = fm.finish(body(0), .035, wht, 2); put("Torso", b)
S = lambda poly, axis, lo, hi, m=ste, g=.014: put("Torso", shell(poly, axis, lo, hi, g, m, body))
S([(-.31, 2.35), (.31, 2.35), (.2, 2.055), (-.2, 2.055)], "y", -.7, .02)
S([(-.3, 2.35), (.3, 2.35), (.3, 2.16), (-.3, 2.16)], "y", .02, .7)
S([(-.24, 1.05), (.24, 1.05), (.15, 1.235), (-.15, 1.235)], "y", -.7, 0)
S(rrect(0, 1.86, .56, .38, .05, 2), "y", .1, .7); S(rrect(0, 1.33, .38, .3, .04, 2), "y", .1, .7)
for s in (-1, 1): S(rrect(.08, 1.27, .36, .34, .05, 2), "x", *sorted((s*.1, s*.6)))
for i in range(4):
    put("Torso", box((.13, .522-.0*i, 1.8+i*.032), (.13, .03, .014), dk, 0))
    for s in (-1, 1): put("Torso", box((s*(.42+i*.005), .16, 1.24+i*.034), (.06, .13, .015), dk, 0))
put("Torso", rev(V((0, .02, 1.12)), -Z, [(0, .36), (.03, .36), (.08, .3)], ste, 8))
for x, z in ((-.335, 2.0), (.335, 2.0), (-.25, 1.17), (.25, 1.17)):
    put("Torso", bolt((x, -.42 if z > 1.9 else -.36, z), -Y, .02, ste, .012))
put("Torso", prism([(-.4, 1.9), (-.66, 1.785), (-.66, 1.61), (-.38, 1.61)], -.305, -.28, ste, "x", .006)); put("Torso", prism([(-.4, 1.9), (-.66, 1.785), (-.66, 1.61), (-.38, 1.61)], .28, .305, ste, "x", .006))
put("Torso", box((0, -.65, 1.695), (.6, .025, .18), ste, .006)); put("Torso", box((0, -.53, 1.62), (.6, .27, .025), ste, 0)); put("Torso", box((0, -.425, 1.76), (.6, .025, .3), dk, 0))
put("Torso", rod((-.15, -.56, 1.66), (-.02, -.5, 1.97), .02, ste, 8)); put("Torso", box((.03, -.475, 1.985), (.0+.13, .05, .05), ste, .01, Matrix.Rotation(.4, 3, "Y")))      # ferramentas no bolso
put("Torso", rod((.17, -.54, 1.65), (.15, -.5, 1.92), .035, am if False else dk, 8, .008)); 
for x in (-.25, .25):
    for z in (1.64, 1.755): put("Torso", bolt((x, -.66, z), -Y, .014, dk, .01))
for i in range(4): put("Torso", rev(V((0, .035, 2.225+i*.05)), Z, [(0, .15), (.006, .17), (.034, .17), (.04, .15), (.052, .14)], dk, 18))
for s in (-1, 1): put("Torso", rev(V((s*.43, .045, 1.95)), X*s, [(0, .235), (.06, .235), (.085, .21), (.085, .17), (.12, .165)], ste, 24))
# --- Base
side = [(-.7, .2), (-.76, .3), (-.76, .55), (-.48, .84), (.47, .84), (.75, .55), (.75, .3), (.7, .2)]
def chas(g):
    q = [(y*(1+g/.7), z+(g if z > .5 else -g)) for y, z in side]; return inter(prism(q, -.515-g, .515+g, None, "x", 0), prism([(-.515-g, .2-g), (.515+g, .2-g), (.515+g, .78), (.45, .84+g), (-.45, .84+g), (-.515-g, .78)], -1, 1, None, "y", 0), 0, None)
put("Base", fm.finish(chas(0), .03, wht, 2))
B = lambda poly, axis, lo, hi, m=ste: put("Base", shell(poly, axis, lo, hi, .014, m, chas))
B([(-.28, .9), (.28, .9), (.28, .68), (.25, .65), (-.25, .65), (-.28, .68)], "y", -1, 0); B([(-.28, .9), (.28, .9), (.28, .68), (.25, .65), (-.25, .65), (-.28, .68)], "y", 0, 1)
for lo, hi in ((-1, -.1), (.1, 1)): B([(-.435, .1), (.435, .1), (.435, .5), (-.435, .5)], "y", lo, hi)
for s in (-1, 1):
    B(rrect(.015, .655, .37, .17, .03, 2), "x", *sorted((s*.2, s*.7)), wht)
    for x in (-.24, .24): put("Base", box((x, s*.755, .28), (.09, .06, .2), dk, .01))
    for x in (-.38, .38): put("Base", bolt((x, s*.77, .44), Y*s, .022, dk, .012))
put("Base", rev(V((0, .03, .82)), Z, [(0, .37), (.05, .36), (.09, .3), (.1, .27)], ste, 28))
for i in range(4): put("Base", rev(V((0, .03, .905+i*.045)), Z, [(0, .23), (.005, .255), (.03, .255), (.036, .23), (.047, .22)], dk, 22))
J = {"Base": (None, V((0, 0, .5))), "Torso": ("Base", V((0, .03, 1.06))), "Head": ("Torso", V((0, .035, 2.4)))}
wn = {(1, -1): "Wheel1_L", (1, 1): "Wheel2_L", (-1, -1): "Wheel1_R", (-1, 1): "Wheel2_R"}
for (s, f), n in wn.items():
    c = V((s*.565, f*.462, .347)); d = X*s
    put("Base", rod((s*.45, f*.462, .347), (s*.6, f*.462, .347), .075, dk, 12))
    put(n, rev(c, d, [(0, .22), (.0, .285), (.035, .32), (.29, .32), (.325, .285), (.325, .225), (.27, .215), (.27, .1)], rub, 28))
    for i in range(16):
        for q in (0, 1):
            a = 2*math.pi*(i+q*.5)/16; r = V((0, math.cos(a), math.sin(a))); t = d.cross(r); R = Matrix((d, t, r)).transposed() @ Matrix.Rotation((.38 if q else -.38), 3, "Z")
            put(n, box(c+d*(.085+q*.155)+r*.327, (.165, .062, .034), rub, 0, R))
    put(n, rev(c+d*.24, d, [(0, .215), (.055, .215), (.075, .2), (.06, .185), (.045, .18), (.045, .1), (.075, .095), (.085, .08), (.085, .055), (.1, .05)], ste, 24))
    for i in range(8):
        a = 2*math.pi*(i+.5)/8; put(n, bolt(c+d*.283+V((0, math.cos(a), math.sin(a)))*.142, d, .016, ste, .014))
    J[n] = ("Base", c+d*.1)
# --- Bracos
for s, L_ in ((1, "L"), (-1, "R")):
    U, W, c1, c2 = "ArmUpper_"+L_, "ArmLower_"+L_, "ClawFinger1_"+L_, "ClawFinger2_"+L_
    sh = V((s*.6, .045, 1.985)); el = V((s*.85, .09, 1.46)); wr = V((s*.925, -.165, 1.1)); d = X*s
    put(U, rod((s*.5, .045, 1.95), sh+d*.04, .13, dk, 16)); tilt = V((s, 0, -.12)).normalized()
    put(U, rev(sh, tilt, [(0, .14), (.025, .168), (.2, .168), (.225, .15)], wht, 22)); put(U, rev(sh, tilt, [(.2, .115), (.238, .115), (.25, .1)], ste, 18)); put(U, box(sh+tilt*.25, (.016, .17, .022), dk, 0, Matrix.Rotation(.6*s, 3, "X")))
    a = V((s*.735, .055, 1.86)); ax = (el-a).normalized(); y = Y-ax*Y.dot(ax); y.normalize(); R = Matrix((y.cross(ax), y, ax)).transposed()
    put(U, box(a+ax*.03, (.17, .17, .1), dk, .02, R)); put(U, box(a+ax*.2, (.185, .19, .26), wht, .03, R, 2))
    for q in (-1, 1): put(U, box(el-ax*.07+R @ V((q*.07, 0, 0)), (.05, .15, .14), wht, .015, R))
    put(U, rod(el-d*.055, el+d*.055, .085, dk, 14))
    for q in (-1, 1): put(U, rev(el+d*q*.05, d*q, [(0, .1), (.07, .1), (.09, .08)], ste, 16)); put(U, box(el+d*q*.143, (.012, .1, .015), dk, 0, Matrix.Rotation(.7, 3, "X")))
    ax = (wr-el).normalized(); y = X-ax*X.dot(ax); y.normalize(); R = Matrix((y, ax.cross(y), ax)).transposed(); M = lambda p: el+R @ V(p)
    put(W, box(M((0, 0, .07)), (.085, .11, .16), dk, .015, R)); put(W, box(M((0, 0, .235)), (.175, .175, .23), wht, .025, R, 2)); put(W, box(M((0, 0, .37)), (.165, .165, .045), wht, .012, R))
    put(W, box(M((s*.085, 0, .235)), (.02, .1, .15), wht, .006, R)); put(W, rod(M((0, 0, .38)), M((0, 0, .45)), .062, dk, 14))
    put(W, box(M((0, 0, .515)), (.2, .15, .14), wht, .03, R, 2)); put(W, rod(M((-.0, -.085, .56)), M((0, .085, .56)), .06, ste, 14, .01))
    for n, q in ((c1, 1), (c2, -1)):
        k = M((q*.07, 0, .575)); m = M((q*.125, 0, .69)); e = M((q*.05, 0, .8))
        for A_, B2, w in ((k, m, .055), (m, e, .06)):
            ax2 = (B2-A_).normalized(); yy = R @ V((0, 1, 0)); RR = Matrix((yy.cross(ax2), yy, ax2)).transposed(); put(n, box((A_+B2)/2, (w, .1, (B2-A_).length+.03), ste, .012, RR))
        yy = R @ V((0, 1, 0)); put(n, rod(m-yy*.06, m+yy*.06, .036, dk, 10, .006)); put(n, rod(k-yy*.055, k+yy*.055, .036, dk, 10))
        for i in range(3): put(n, box(M((q*(.085-i*.018-.016), 0, .722+i*.028)), (.02, .085, .012), rub, 0, R))
        J[n] = (W, k)
    J[U] = ("Torso", sh); J[W] = (U, el)
export(J)
