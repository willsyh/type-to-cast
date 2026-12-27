"""Mengekspor balok di vfx.blend menjadi src/shared/VfxModels.luau.

Bisa dijalankan sendiri setelah mengedit model dengan tangan di Blender:
  blender --background blender/vfx.blend --python blender/ekspor_vfx.py

Aturan: satu Collection = satu model, dan setiap objek harus berupa kubus.
Nama material: <Material Roblox>|<transparansi>|<keterangan>.
"""

from pathlib import Path

import bpy
from mathutils import Matrix

ROOT = Path(bpy.data.filepath).resolve().parent.parent if bpy.data.filepath else Path(__file__).resolve().parent.parent
# Roblox (x, y, z) -> Blender (x, -z, y)
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def angka(v):
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def ekspor():
    bpy.context.view_layer.update()
    baris = [
        "-- Dibuat otomatis oleh blender/ekspor_vfx.py. Edit modelnya di blender/vfx.blend.",
        "-- Tiap balok: { ukuran xyz, posisi xyz, matriks rotasi 9 angka, warna rgb, transparansi, material }",
        "",
        "return {",
    ]
    for kol in sorted(bpy.data.collections, key=lambda k: k.name):
        obs = [o for o in kol.objects if o.type == "MESH" and "|" in (o.active_material.name if o.active_material else "")]
        if not obs:
            continue
        # Balok terpenting dulu: di kualitas rendah, game hanya merakit bagian awal.
        # Balok menyala yang padat (mata, urat cahaya) dihitung lebih penting dari ukurannya.
        def penting(o):
            u = o.matrix_world.to_scale()
            jenis, trans = o.active_material.name.split("|")[:2]
            return u.x * u.y * u.z * (8 if jenis == "Neon" and float(trans) == 0 else 1)

        obs.sort(key=lambda o: -penting(o))
        baris.append(f"\t{kol.name} = {{")
        for o in obs:
            loc, rot, sc = o.matrix_world.decompose()
            r = C.transposed() @ rot.to_matrix() @ C
            p = C.transposed() @ loc
            bahan, trans = o.active_material.name.split("|")[:2]
            w = o.active_material.diffuse_color
            nilai = [abs(sc.x), abs(sc.z), abs(sc.y), *p, *r[0], *r[1], *r[2], w[0], w[1], w[2], float(trans)]
            baris.append("\t\t{ " + ", ".join(angka(v) for v in nilai) + f', "{bahan}" }},')
        baris.append("\t},")
        print(f"MODEL {kol.name}: {len(obs)} balok")
    baris.append("}")
    (ROOT / "src/shared/VfxModels.luau").write_text("\n".join(baris) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    ekspor()
