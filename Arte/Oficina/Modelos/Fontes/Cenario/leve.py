import bpy, sys, math
src, dst, alvo = sys.argv[-3:]; alvo = int(alvo)
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src, merge_vertices=True)
O = [x for x in bpy.context.scene.objects if x.type == "MESH"]; n0 = sum(len(o.data.polygons) for o in O)
def ap(o, **k):
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new("d", "DECIMATE"); [setattr(m, a, b) for a, b in k.items()]; bpy.ops.object.modifier_apply(modifier="d")
def tri(o): bpy.context.view_layer.objects.active = o; m = o.modifiers.new("t", "TRIANGULATE"); bpy.ops.object.modifier_apply(modifier="t")
for o in O: ap(o, decimate_type="DISSOLVE", angle_limit=math.radians(1.5), delimit={"UV", "SHARP", "MATERIAL"}); tri(o)
n1 = sum(len(o.data.polygons) for o in O)
if n1 > alvo:
    for o in O:
        if len(o.data.polygons) > 40: ap(o, ratio=max(.05, alvo/n1), use_collapse_triangulate=True)
n2 = sum(len(o.data.polygons) for o in O)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_yup=True, export_image_format="NONE", export_materials="EXPORT"); print("LEVE", dst, n0, n1, n2)
