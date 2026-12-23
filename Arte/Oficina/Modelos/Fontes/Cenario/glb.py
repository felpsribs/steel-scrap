import json, struct, sys, os, io
import numpy as np
from PIL import Image
def load(p):
    b = open(p, "rb").read(); n = struct.unpack_from("<I", b, 12)[0]; j = json.loads(b[20:20+n]); bin_ = b[28+n:]
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        t = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]; o = v.get("byteOffset", 0)+a.get("byteOffset", 0)
        return np.frombuffer(bin_, t, a["count"]*k, o).reshape(-1, k) if k > 1 else np.frombuffer(bin_, t, a["count"], o)
    return j, bin_, acc
if __name__ == "__main__":
    for d in ("braco", "plataforma", "bancada", "auxiliar"):
        j, B, acc = load(d+"/model_painted.glb"); print(d, "imgs", [(i.get("name"), j["bufferViews"][i["bufferView"]]["byteLength"]) for i in j.get("images", [])])
        for i in j["images"]:
            v = j["bufferViews"][i["bufferView"]]; print("  ", Image.open(io.BytesIO(B[v.get("byteOffset", 0):v.get("byteOffset", 0)+v["byteLength"]])).size)
        for m in j["materials"]: print("  mat", json.dumps(m)[:260])
        for n in j["nodes"]:
            if "mesh" in n: print("  ", n["name"], {k: v for k, v in n.items() if k in ("translation", "rotation", "scale")}, [(sorted(p["attributes"]), p.get("material"), j["accessors"][p["indices"]]["count"]//3, j["accessors"][p["attributes"]["POSITION"]]["count"]) for p in j["meshes"][n["mesh"]]["primitives"]])
