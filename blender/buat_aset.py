"""Membuat aset kotak HD untuk Type to Cast.

blender --background --factory-startup --python blender/buat_aset.py

Setiap mesh berukuran 1x1x1 di sekitar titik pusat, karena game mengatur
ukuran akhirnya lewat MeshPart.Size.
"""

import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parent.parent
random.seed(5)
bpy.ops.wm.read_factory_settings(use_empty=True)


def add_box(bm, size, loc, rot=(0, 0, 0), bevel=0.0):
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1)
    bmesh.ops.scale(tmp, vec=size, verts=tmp.verts)
    if bevel:
        bmesh.ops.bevel(tmp, geom=tmp.edges[:], offset=bevel, segments=1, affect="EDGES", profile=0.5)
    m = Matrix.Translation(loc) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    bmesh.ops.transform(tmp, matrix=m, verts=tmp.verts)
    me = bpy.data.meshes.new("tmp")
    tmp.to_mesh(me)
    tmp.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def finish(bm, name):
    """Skalakan batas mesh tepat menjadi kubus satuan, lalu buat objeknya."""
    lo = Vector([min(v.co[i] for v in bm.verts) for i in range(3)])
    hi = Vector([max(v.co[i] for v in bm.verts) for i in range(3)])
    for v in bm.verts:
        v.co = Vector([(v.co[i] - (lo[i] + hi[i]) / 2) / (hi[i] - lo[i]) for i in range(3)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    tris = len(bm.faces)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    # UV kubus supaya material Roblox tidak melar.
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=1)
    bpy.ops.object.mode_set(mode="OBJECT")
    ob.select_set(False)
    print(f"ASET {name}: {tris} segitiga")
    return ob


# Sumbu Blender: X = tebal dinding, Y = sepanjang dinding, Z = tinggi.
# Ekspor FBX/GLB memetakan Z Blender menjadi Y Roblox.
def blok_bata():
    """Segmen dinding 5 x 7 x 8 stud: empat lapis bata berselang-seling."""
    bm = bmesh.new()
    add_box(bm, (4.5, 7, 8), (0, 0, 0))
    lapis, tinggi = 4, 2.0
    for r in range(lapis):
        z = -4 + tinggi * (r + 0.5)
        potong = [-3.5, -1.2, 1.2, 3.5] if r % 2 == 0 else [-3.5, 0, 3.5]
        for a, b in zip(potong, potong[1:]):
            tonjol = random.uniform(-0.18, 0.18)
            add_box(bm, (5 + tonjol, b - a - 0.16, tinggi - 0.16), (0, (a + b) / 2, z), bevel=0.14)
    return finish(bm, "BlokBata")


def blok_pilar():
    """Pilar persegi dari lima batu bertumpuk dengan sudut dipahat."""
    bm = bmesh.new()
    add_box(bm, (2.6, 2.6, 15), (0, 0, 0))
    for i in range(5):
        s = 3 + random.uniform(-0.12, 0.12)
        add_box(bm, (s, s, 2.86), (0, 0, -6 + i * 3), rot=(0, 0, random.uniform(-0.025, 0.025)), bevel=0.26)
    return finish(bm, "BlokPilar")


def meteor():
    """Gugusan kubus miring mengelilingi inti."""
    bm = bmesh.new()
    add_box(bm, (8, 8, 8), (0, 0, 0), bevel=0.8)
    for _ in range(22):
        d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
        s = random.uniform(2.4, 5)
        add_box(bm, (s, s, s), d * random.uniform(3.6, 5), rot=[random.uniform(0, 3) for _ in range(3)], bevel=0.3)
    return finish(bm, "Meteor")


def tombak_es():
    """Tombak kristal persegi sepanjang sumbu Y (depan-belakang di Roblox)."""
    bm = bmesh.new()

    def kristal(r, depan, belakang, loc, rot):
        verts = [Vector((0, depan, 0)), Vector((0, -belakang, 0))]
        ring = [Vector((math.cos(a) * r, 0, math.sin(a) * r)) for a in (0, math.pi / 2, math.pi, 3 * math.pi / 2)]
        m = Matrix.Translation(loc) @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Rotation(rot[1], 4, "Z")
        vs = [bm.verts.new(m @ v) for v in verts + ring]
        for i in range(4):
            a, b = vs[2 + i], vs[2 + (i + 1) % 4]
            bm.faces.new((vs[0], a, b))
            bm.faces.new((vs[1], b, a))

    kristal(0.8, 4.5, 2.5, (0, 0, 0), (0, 0))
    for i in range(6):
        a = i / 6 * math.tau
        kristal(0.3, 1.7, 1.2, (math.cos(a) * 0.6, -1.0 - (i % 2) * 0.8, math.sin(a) * 0.6), (-math.sin(a) * 0.35, math.cos(a) * -0.35))
    return finish(bm, "TombakEs")


def duri_batu():
    """Duri batu: balok bertumpuk yang mengecil dan memuntir ke atas."""
    bm = bmesh.new()
    z = 0
    for i in range(6):
        w, h = 2.4 * (1 - i / 6.6), 1.9 - i * 0.08
        add_box(bm, (w, w, h + 0.3), (random.uniform(-0.12, 0.12), random.uniform(-0.12, 0.12), z + h / 2), rot=(0, 0, i * 0.3), bevel=0.14 * w / 2.4 + 0.03)
        z += h
    for i in range(5):
        a = i / 5 * math.tau
        add_box(bm, (0.7, 0.7, 2.2), (math.cos(a) * 1.1, math.sin(a) * 1.1, 0.6), rot=(math.sin(a) * -0.4, math.cos(a) * 0.4, a), bevel=0.1)
    return finish(bm, "DuriBatu")


objs = [blok_bata(), blok_pilar(), meteor(), tombak_es(), duri_batu()]
for ob in objs:
    ob.select_set(True)
(ROOT / "assets").mkdir(exist_ok=True)
bpy.ops.export_scene.fbx(
    filepath=str(ROOT / "assets" / "AsetBlender.fbx"),
    use_selection=True,
    object_types={"MESH"},
    mesh_smooth_type="FACE",
    apply_scale_options="FBX_SCALE_ALL",
    bake_space_transform=True,
    axis_forward="-Z",
    axis_up="Y",
    bake_anim=False,
)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "blender" / "aset.blend"))

# Gambar pratinjau: proporsi asli, cahaya sore, bayangan lembut.
ukuran = {"BlokBata": (5, 7, 8), "BlokPilar": (3, 3, 13), "Meteor": (9, 9, 9), "TombakEs": (2, 9, 2), "DuriBatu": (3.4, 3.4, 10)}
warna = {"BlokBata": (0.30, 0.27, 0.22), "BlokPilar": (0.33, 0.30, 0.25), "Meteor": (0.16, 0.07, 0.05), "TombakEs": (0.25, 0.6, 0.9), "DuriBatu": (0.24, 0.2, 0.15)}
y = -16
for ob in objs:
    ob.scale = ukuran[ob.name]
    ob.location = (0, y, ob.scale[2] / 2)
    y += 9.5 if ob.name not in ("BlokPilar", "Meteor") else 9
    mat = bpy.data.materials.new(ob.name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*warna[ob.name], 1)
    bsdf.inputs["Roughness"].default_value = 0.2 if ob.name == "TombakEs" else 0.85
    ob.data.materials.append(mat)
bpy.ops.mesh.primitive_plane_add(size=300)
g = bpy.data.materials.new("Rumput")
g.use_nodes = True
next(n for n in g.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.13, 0.24, 0.06, 1)
bpy.context.object.data.materials.append(g)
sun = bpy.data.objects.new("Matahari", bpy.data.lights.new("Matahari", "SUN"))
sun.data.energy, sun.data.angle, sun.data.color = 4, 0.03, (1, 0.9, 0.75)
sun.rotation_euler = (math.radians(20), math.radians(48), 0)
bpy.context.collection.objects.link(sun)
cam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
cam.location = (46, -14, 19)
cam.rotation_euler = (Vector((0, 3, 4)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 38
bpy.context.collection.objects.link(cam)
sc = bpy.context.scene
sc.camera = cam
sc.world = bpy.data.worlds.new("Langit")
sc.world.use_nodes = True
bg = next((n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND"), None)
if bg:
    bg.inputs[0].default_value = (0.45, 0.6, 0.8, 1)
    bg.inputs[1].default_value = 0.7
sc.render.engine = "CYCLES"
sc.cycles.samples = 48
sc.render.resolution_x, sc.render.resolution_y = 1280, 640
sc.render.filepath = str(ROOT / "assets" / "pratinjau_blender.png")
bpy.ops.render.render(write_still=True)
