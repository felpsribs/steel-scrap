"""GLB -> Arte/Oficina/Pacote/*.b64 + Moldes.luau. Python 3.14 com numpy e pillow; roda de qualquer pasta."""
import sys, json, io, os, struct, base64
import numpy as np
from PIL import Image
from compression import zstd
from glb import load
HERE = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/")+"/"; R = os.path.abspath(HERE+"../../../../..").replace("\\", "/")+"/"; M = R+"Arte/Oficina/Modelos/"; OUT = R+"Arte/Oficina/Pacote/"; os.makedirs(OUT, exist_ok=True)
NAMES = "piso vao portico teto claraboia empena plataforma anel braco vitrine bancada auxiliar loja totem fabrica cabecote anelteto ferr1 ferr2 ferr3 porta armario carrinho cabos".split()
HERO = {"braco", "plataforma", "bancada", "vao", "anel", "auxiliar", "vitrine", "fabrica"}
srgb = lambda c: [round(255*(12.92*x if x <= .0031308 else 1.055*x**(1/2.4)-.055)) for x in c]
tot = 0
def save(k, b):
    global tot; z = base64.b64encode(zstd.compress(b, 19)); tot += len(z); open(OUT+k+".b64", "wb").write(z)
def geo(path, rig):
    j, B, acc = load(path); parts, blob = [], b""
    for n in j["nodes"]:
        if "mesh" not in n: continue
        assert not any(k in n for k in ("rotation", "scale")), n
        for p in j["meshes"][n["mesh"]]["primitives"]:
            v = acc(p["attributes"]["POSITION"]).astype("f8")+np.array(n.get("translation", [0, 0, 0])); no = acc(p["attributes"]["NORMAL"]); ix = acc(p["indices"]).astype("<u2")
            uv = acc(p["attributes"]["TEXCOORD_0"]) if "TEXCOORD_0" in p["attributes"] else np.zeros((len(v), 2)); assert len(v) < 65536
            t = ix.reshape(-1, 3); t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
            lo, hi = v.min(0), v.max(0); s = np.maximum(hi-lo, 1e-3); m = j["materials"][p["material"]]; e = m.get("emissiveFactor", [0])
            e = np.array(e) if max(e) > 0 else None; g = None
            if e is not None: c = srgb(e/e.max()); g = "ambar" if c[2] < 140 else ("branco" if c[0] > 225 else "ciano")
            bone = n["name"].split("__")[0].replace("P_", ""); bone = bone if rig else "-"
            P, pi = np.unique(np.round((v-lo)/s*65535).astype("i8"), axis=0, return_inverse=True); N, ni = np.unique(np.round(np.clip(no, -1, 1)*127).astype("i8"), axis=0, return_inverse=True); U, ui = np.unique(np.round(np.clip(uv, 0, 1)*65535).astype("i8"), axis=0, return_inverse=True)
            pi, ni, ui = pi.ravel(), ni.ravel(), ui.ravel(); q = pi[t]; t = t[(q[:, 0] != q[:, 1]) & (q[:, 1] != q[:, 2]) & (q[:, 0] != q[:, 2])]
            parts.append((bone, len(blob), len(P), len(t), [round(float(x), 4) for x in lo], [round(float(x), 4) for x in s], g, len(N), len(U)))
            blob += P.astype("<u2").T.tobytes()+(N+128).astype("<u2").T.tobytes()+U.astype("<u2").T.tobytes()+b"".join(a[t].astype("<u2").T.tobytes() for a in (pi, ni, ui))
    return parts, blob
def lua(o):
    if isinstance(o, str): return '"%s"' % o
    if isinstance(o, (list, tuple)): return "{"+",".join(lua(x) for x in o)+"}"
    return "nil" if o is None else ("true" if o is True else repr(o))
L = ["-- Gerado por Arte/Oficina/Modelos/Fontes/Cenario/pacote2.py. Não edite à mão.", "-- parte = {osso, início, vértices, triângulos, canto, tamanho, brilho, normais, uvs}; osso = {nome, pai, pivô}", "return {"]; T = {}
for nm in NAMES:
    key = nm[0].upper()+nm[1:]; d = os.path.exists(M+key+".rig.json"); path = M+key+".glb" if d else M+f"Cenario/{nm}.glb"
    rig = json.load(open(M+key+".rig.json"))["bones"] if d else {}; order = []
    def add(b):
        if b not in order: rig[b]["parent"] and add(rig[b]["parent"]); order.append(b)
    for b in rig: add(b)
    bones = [[b, rig[b]["parent"] or "", [rig[b]["joint"][0], rig[b]["joint"][2], -rig[b]["joint"][1]]] for b in order]
    parts, blob = geo(path, rig); save(key, blob); lod = None
    if os.path.exists(HERE+f"leves/{nm}.glb"): lod, b2 = geo(HERE+f"leves/{nm}.glb", rig); save(key+"Leve", b2)
    j, B, _ = load(path); m = next(q for q in j["materials"] if "baseColorTexture" in q.get("pbrMetallicRoughness", {})); P = m["pbrMetallicRoughness"]
    def img(t, n): v = j["bufferViews"][j["images"][j["textures"][t["index"]]["source"]]["bufferView"]]; o = v.get("byteOffset", 0); return np.asarray(Image.open(io.BytesIO(B[o:o+v["byteLength"]])).convert("RGB").resize((n, n), Image.LANCZOS))
    c = 384 if nm in HERO else 256; q = 128
    col = img(P["baseColorTexture"], c).astype("i4"); col = np.clip((col+2)//4*4, 0, 255).astype("u1"); mr = img(P["metallicRoughnessTexture"], q).astype("i4"); nr = img(m["normalTexture"], q).astype("i4")
    f = lambda a, s: np.clip((a+s//2)//s*s, 0, 255).astype("u1")
    save(key+"Cor", col.transpose(2, 0, 1).tobytes()); save(key+"Pbr", np.stack([f(mr[..., 1], 8), f(mr[..., 2], 8), f(nr[..., 0], 4), f(nr[..., 1], 4)]).tobytes())
    T[nm] = (sum(p[3] for p in parts), sum(p[3] for p in lod) if lod else None)
    L.append(f"\t{key}={{cor={c},pbr={q},ossos={lua(bones)},\n\t\tpartes={lua(parts)}"+(f",\n\t\tleve={lua(lod)}" if lod else "")+"},")
L.append("}"); open(R+"src/StarterPlayer/StarterPlayerScripts/Moldes.luau", "w", encoding="utf8", newline="\n").write("\n".join(L)+"\n")
print(tot/1e6, "MB", T)
