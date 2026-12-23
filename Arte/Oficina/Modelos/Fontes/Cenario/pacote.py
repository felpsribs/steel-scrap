"""GLB -> pacote compacto (malhas quantizadas + mapas) para o carregador Luau. uso: pacote.py saida dir..."""
import sys, json, io, os, struct, base64
import numpy as np
from PIL import Image
from compression import zstd
from glb import load
def srgb(c): return [round(255*(12.92*x if x <= .0031308 else 1.055*x**(1/2.4)-.055)) for x in c]
def pack(d, out, cs=1024, ms=512):
    j, B, acc = load(os.path.join(d, "model_painted.glb") if os.path.isdir(d) else d); name = os.path.basename(d).replace(".glb", "")
    rig = json.load(open(d+"/rig.json"))["bones"] if os.path.isdir(d) else {}
    blobs, meta = {}, {"name": name, "parts": [], "bones": {k: {"parent": v["parent"], "p": [v["joint"][0], v["joint"][2], -v["joint"][1]]} for k, v in rig.items()}, "maps": {}}
    for n in j["nodes"]:
        if "mesh" not in n: continue
        off = np.array(n.get("translation", [0, 0, 0]))
        for k, p in enumerate(j["meshes"][n["mesh"]]["primitives"]):
            v = acc(p["attributes"]["POSITION"]).astype("f8")+off; no = acc(p["attributes"]["NORMAL"]); ix = acc(p["indices"]).astype("<u2")
            uv = acc(p["attributes"]["TEXCOORD_0"]) if "TEXCOORD_0" in p["attributes"] else np.zeros((len(v), 2)); assert len(v) < 65536
            lo, hi = v.min(0), v.max(0); s = np.maximum(hi-lo, 1e-6); m = j["materials"][p["material"]]; key = f"{name}.{n['name']}.{k}"
            blobs[key] = struct.pack("<HH", len(v), len(ix)//3)+np.round((v-lo)/s*65535).astype("<u2").tobytes()+np.round(np.clip(no, -1, 1)*127).astype("i1").tobytes()+np.round(np.clip(uv, 0, 1)*65535).astype("<u2").tobytes()+ix.tobytes()
            glow = srgb(np.array(m["emissiveFactor"])/max(m["emissiveFactor"])) if max(m.get("emissiveFactor", [0])) > 0 else None
            meta["parts"].append({"key": key, "bone": n["name"].split("__")[0].replace("P_", ""), "lo": lo.tolist(), "size": s.tolist(), "glow": glow, "tris": len(ix)//3})
    def img(i): v = j["bufferViews"][j["images"][j["textures"][i]["source"]]["bufferView"]]; o = v.get("byteOffset", 0); return Image.open(io.BytesIO(B[o:o+v["byteLength"]])).convert("RGB")
    m = next(q for q in j["materials"] if "baseColorTexture" in q.get("pbrMetallicRoughness", {})); P = m["pbrMetallicRoughness"]
    c = np.asarray(img(P["baseColorTexture"]["index"]).resize((cs, cs), Image.LANCZOS)); mr = np.asarray(img(P["metallicRoughnessTexture"]["index"]).resize((ms, ms), Image.LANCZOS)); nr = np.asarray(img(m["normalTexture"]["index"]).resize((ms, ms), Image.LANCZOS))
    for k, a, n in (("cor", c, cs), ("metal", mr[..., 2], ms), ("rug", mr[..., 1], ms), ("rel", nr, ms)): blobs[f"{name}.{k}"] = np.ascontiguousarray(a).tobytes(); meta["maps"][k] = n
    os.makedirs(out, exist_ok=True); tot = 0
    for k, b in blobs.items(): z = base64.b64encode(zstd.compress(b, 12)); tot += len(z); open(f"{out}/{k}.b64", "wb").write(z)
    json.dump(meta, open(f"{out}/{name}.json", "w")); print(name, len(blobs), "blocos", tot//1024, "KB", sum(p["tris"] for p in meta["parts"]), "tri")
if __name__ == "__main__":
    for d in sys.argv[2:]: pack(d, sys.argv[1])
