"""Membuat model VFX premium dari balok, lalu mengekspornya ke game.

blender --background --factory-startup --python blender/buat_vfx.py

Koordinat di berkas ini memakai arah Roblox: Y ke atas, depan = -Z.
"""

import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ekspor_vfx import C, ROOT, ekspor  # noqa: E402

random.seed(11)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.mesh.primitive_cube_add(size=1)
KUBUS = bpy.context.object.data
bpy.data.objects.remove(bpy.context.object)

PUTIH = (1, 0.98, 0.92)
kol = None
_mat = {}


def model(nama):
    global kol
    kol = bpy.data.collections.new(nama)
    bpy.context.scene.collection.children.link(kol)


def bahan(warna, jenis, trans):
    kunci = f"{jenis}|{trans}|" + "-".join(f"{int(c * 255):02x}" for c in warna)
    if kunci in _mat:
        return _mat[kunci]
    m = bpy.data.materials.new(kunci)
    m.diffuse_color = (*warna, 1)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*[c**2.2 for c in warna], 1)
    b.inputs["Alpha"].default_value = 1 - trans
    if jenis == "Neon":
        b.inputs["Emission Color"].default_value = (*[c**2.2 for c in warna], 1)
        b.inputs["Emission Strength"].default_value = 3
    elif jenis == "Metal":
        b.inputs["Metallic"].default_value = 1
        b.inputs["Roughness"].default_value = 0.25
    elif jenis in ("Ice", "Glass"):
        b.inputs["Roughness"].default_value = 0.08
    _mat[kunci] = m
    return m


def kotak(size, pos, rot=(0, 0, 0), warna=PUTIH, jenis="Neon", trans=0.0):
    """rot dalam derajat, atau Matrix 3x3."""
    r = rot if isinstance(rot, Matrix) else Euler([math.radians(a) for a in rot]).to_matrix()
    o = bpy.data.objects.new("Balok", KUBUS.copy())
    o.data.materials.clear()
    o.data.materials.append(bahan(warna, jenis, trans))
    m = (C @ r @ C.transposed()).to_4x4()
    m.translation = C @ Vector(pos)
    o.matrix_world = m @ Matrix.Diagonal((size[0], size[2], size[1], 1))
    kol.objects.link(o)


def balok(a, b, tebal, **k):
    """Balok dari titik a ke b (panjang di sumbu Z lokal)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    z = -d.normalized()
    up = Vector((0, 1, 0)) if abs(z.y) < 0.95 else Vector((1, 0, 0))
    x = up.cross(z).normalized()
    y = z.cross(x)
    r = Matrix((x, y, z)).transposed()
    tx, ty = tebal if isinstance(tebal, tuple) else (tebal, tebal)
    kotak((tx, ty, d.length + min(tx, ty) * 0.6), (a + b) / 2, r, **k)


def petir():
    """Satu ruas petir setinggi 24; ujung atas dan bawah di tengah agar bisa disambung."""
    model("Petir")
    kuning = (1, 0.9, 0.42)
    t = [Vector((0, 0, 0))]
    for i in range(1, 6):
        t.append(Vector((random.uniform(-3.4, 3.4), i * 4, random.uniform(-3.4, 3.4))))
    t.append(Vector((0, 24, 0)))
    for a, b in zip(t, t[1:]):
        balok(a, b, 0.9, warna=(1, 1, 0.94))
        balok(a, b, 2.0, warna=kuning, trans=0.6)
    for i in (1, 2, 4, 5):
        arah = Vector((random.choice((-1, 1)) * random.uniform(2.5, 4.5), -random.uniform(1.5, 4), random.uniform(-3, 3)))
        tengah = t[i] + arah
        balok(t[i], tengah, 0.55, warna=kuning)
        balok(tengah, tengah + Vector((arah.x * 0.7, -3, -arah.z * 0.6)), 0.32, warna=kuning)


def awan():
    model("AwanBadai")
    for i in range(30):
        a, r = i * 2.39996, 25 * math.sqrt(i / 30)
        s = random.uniform(9, 15) * (1.15 - r / 50)
        g = random.uniform(0.16, 0.3)
        kotak((s, s * 0.45, s * 0.85), (math.cos(a) * r, random.uniform(-2, 3), math.sin(a) * r), (0, random.uniform(0, 90), 0), (g, g, g * 1.25), "SmoothPlastic", 0.12)
    for i in range(7):
        a = i / 7 * math.tau
        kotak((5, 0.8, 1), (math.cos(a) * 12, -3.4, math.sin(a) * 12), (0, random.uniform(0, 180), 0), (1, 0.92, 0.5), "Neon", 0.15)


def meteor():
    """Diameter sekitar 14: inti lava, kerak basal, dan bara di celahnya."""
    model("Meteor")
    kotak((8.4, 8.4, 8.4), (0, 0, 0), (0, 0, 0), (1, 0.36, 0.08), "Neon")
    kotak((8, 8, 8), (0, 0, 0), (45, 0, 45), (1, 0.55, 0.14), "Neon")
    n = 24
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n
        r, a = math.sqrt(1 - y * y), i * 2.39996
        d = Vector((math.cos(a) * r, y, math.sin(a) * r))
        s = random.uniform(2.6, 4.3)
        g = random.uniform(0.13, 0.22)
        kotak((s, s, s), d * random.uniform(4.9, 5.7), [random.uniform(0, 90) for _ in range(3)], (g * 1.25, g, g * 0.95), "Basalt")
    for _ in range(12):
        d = Vector([random.gauss(0, 1) for _ in range(3)]).normalized()
        s = random.uniform(0.8, 1.4)
        kotak((s, s, s), d * random.uniform(6.6, 7.8), [random.uniform(0, 90) for _ in range(3)], (1, 0.66, 0.2), "Neon")


def bilah():
    """Sabit raksasa setinggi kira-kira 76, cembung ke depan."""
    model("BilahBelah")
    toska = (0.42, 0.95, 0.88)
    n, R = 15, 42
    for i in range(n):
        a = math.radians(-66 + 132 * i / (n - 1))
        t = math.cos(a) ** 1.4
        c, s = math.cos(a), math.sin(a)
        pj = 2 * R * math.tan(math.radians(132 / (n - 1) / 2)) + 0.9
        rot = (math.degrees(a), 0, 0)

        def di(r):
            return (0, s * r + 30, -c * r + 30)

        kotak((0.7, pj, 1.2 + 3 * t), di(R), rot, (0.93, 1, 0.99))
        kotak((1.3, pj, 2 + 8 * t), di(R - 4.6 * t - 0.6), rot, toska, trans=0.3)
        kotak((0.5, pj * 0.94, 2 + 9 * t), di(R - 12 * t - 1), rot, (0.2, 0.62, 0.72), trans=0.62)
        if i % 3 == 1:
            kotak((2.2, 1.4, 1.4), di(R - 5 * t), (rot[0] + 45, 0, 0), (1, 1, 1))


def kristal():
    """Gugusan kristal setinggi kira-kira 12, tumbuh dari tanah."""
    model("KristalEs")
    for i in range(7):
        a = i / 6 * math.tau
        utama = i == 6
        h = 11 if utama else random.uniform(4.6, 7.4)
        w = 2.7 if utama else random.uniform(1.2, 1.8)
        miring = Vector((0, 1, 0)) if utama else Vector((math.cos(a) * 0.55, 1, math.sin(a) * 0.55)).normalized()
        dasar = Vector((0, -1, 0)) if utama else Vector((math.cos(a) * 1.1, -0.8, math.sin(a) * 1.1))
        g = random.uniform(0.78, 0.95)
        balok(dasar, dasar + miring * h, w, warna=(g * 0.72, g * 0.94, 1), jenis="Ice", trans=0.12)
        balok(dasar + miring * h, dasar + miring * (h + w * 0.7), w * 0.58, warna=(0.88, 0.98, 1), jenis="Ice", trans=0.05)
        if i % 2 == 0:
            balok(dasar, dasar + miring * h * 0.92, w * 1.0 + 0.06, warna=(0.5, 0.88, 1), trans=0.72)


def serigala():
    perak, terang, tua = (0.66, 0.78, 0.95), (0.9, 0.96, 1), (0.42, 0.72, 1)
    model("SerigalaBadan")
    k = dict(jenis="SmoothPlastic", trans=0.06)
    kotak((2.7, 3, 3.2), (0, 5, -1.9), warna=perak, **k)
    kotak((2.2, 2.4, 3.4), (0, 4.9, 0.9), warna=perak, **k)
    kotak((2.5, 2.7, 2.2), (0, 4.9, 3), warna=perak, **k)
    kotak((2, 2.4, 2.4), (0, 6.1, -3.8), (50, 0, 0), warna=perak, **k)
    kotak((2.3, 2, 2.2), (0, 7.1, -5.5), warna=terang, **k)
    kotak((1.2, 0.95, 1.9), (0, 6.75, -7.3), warna=terang, **k)
    kotak((1, 0.4, 1.6), (0, 6.05, -7), (14, 0, 0), warna=perak, **k)
    kotak((0.6, 0.4, 0.4), (0, 7.25, -8.3), warna=(0.14, 0.2, 0.34), jenis="SmoothPlastic")
    for x in (-1, 1):
        kotak((0.7, 1.5, 0.5), (x * 0.75, 8.6, -5.1), (0, 0, x * -10), warna=perak, **k)
        kotak((0.12, 0.42, 0.6), (x * 1.17, 7.4, -6.1), warna=(0.1, 0.62, 1))
        kotak((0.5, 0.28, 0.28), (x * 0.35, 6.2, -8), warna=(1, 1, 1))
        for i in range(3):
            kotak((0.6, 1.9 - i * 0.2, 1.5), (x * (1.35 + i * 0.05), 5.9 - i * 0.7, -3.3 + i * 0.7), (24, 0, x * 14), warna=tua, **k)
    for i in range(6):
        kotak((0.8, 1.7 - i * 0.12, 0.8), (0, 7.7 - i * 0.3, -3.9 + i * 1.15), (40, 0, 0), warna=terang, **k)
    for i, (y, z, s, r) in enumerate([(5.7, 4.6, 1.1, 28), (6.6, 6, 1.45, 34), (7.6, 7.4, 1.1, 38), (8.4, 8.5, 0.6, 42)]):
        kotak((s, s, 1.9), (0, y, z), (-r, 0, 0), warna=tua if i % 2 else perak, jenis="Neon" if i == 3 else "SmoothPlastic", trans=0.06)

    model("SerigalaKaki")  # titik nol di pangkal paha
    kotak((0.95, 2.3, 1.3), (0, -1, 0), (8, 0, 0), warna=perak, **k)
    kotak((0.65, 2, 0.75), (0, -2.7, 0.2), (-10, 0, 0), warna=terang, **k)
    kotak((0.9, 0.5, 1.3), (0, -3.8, -0.15), warna=tua, **k)


def naga():
    merah, gelap, emas, bara = (0.78, 0.14, 0.06), (0.36, 0.06, 0.05), (1, 0.78, 0.3), (1, 0.5, 0.12)
    model("NagaKepala")
    kotak((3.6, 2.6, 3.6), (0, 0.3, 0), warna=merah, jenis="CrackedLava")
    kotak((2.7, 1.5, 3.6), (0, 0.1, -3.1), warna=merah, jenis="CrackedLava")
    kotak((2.4, 0.7, 3.8), (0, -1.5, -2.5), (16, 0, 0), warna=gelap, jenis="Slate")
    kotak((1.7, 0.6, 3), (0, -0.85, -2.6), (8, 0, 0), warna=bara)
    kotak((2.9, 0.6, 1), (0, 1.1, -3.9), warna=gelap, jenis="Slate")
    for x in (-1, 1):
        kotak((0.3, 0.7, 1), (x * 1.82, 0.75, -0.9), (0, 0, x * -14), warna=emas)
        kotak((0.9, 0.5, 1.9), (x * 1.5, 1.6, -0.7), (-14, 0, x * 14), warna=gelap, jenis="Slate")
        kotak((0.8, 0.8, 2.4), (x * 1.3, 2.1, 2), (-28, x * 12, 0), warna=emas, jenis="Metal")
        kotak((0.55, 0.55, 2.2), (x * 1.7, 3.1, 3.9), (-22, x * 10, 0), warna=emas, jenis="Metal")
        kotak((0.32, 0.32, 1.7), (x * 2, 3.6, 5.6), (-8, x * 6, 0), warna=(1, 0.95, 0.7))
        kotak((0.35, 0.35, 0.35), (x * 0.7, 1.45, -4.6), warna=bara)
        for i in range(3):
            kotak((0.3, 0.75, 0.3), (x * 1.15, -0.85, -4.4 + i * 1.05), warna=(1, 0.95, 0.85), jenis="SmoothPlastic")
        kotak((0.5, 1.5, 2.2), (x * 2.1, -0.2, 1.6), (0, x * 26, 0), warna=bara, trans=0.15)

    model("NagaRuas")  # diperkecil ke arah ekor
    kotak((3, 2.7, 2.5), (0, 0, 0), warna=merah, jenis="CrackedLava")
    kotak((2.3, 0.6, 2.3), (0, -1.4, 0), warna=emas)
    kotak((0.55, 1.9, 1.3), (0, 1.9, 0.2), (-24, 0, 0), warna=emas)
    for x in (-1, 1):
        kotak((0.5, 1.7, 1.9), (x * 1.6, 0.2, 0.2), (0, x * 12, x * 8), warna=gelap, jenis="Slate")

    for nama, x in (("NagaSayapKanan", 1), ("NagaSayapKiri", -1)):
        model(nama)  # titik nol di pangkal sayap
        balok((0, 0, 0), (x * 5, 2.6, -0.6), 0.8, warna=gelap, jenis="Slate")
        balok((x * 5, 2.6, -0.6), (x * 11, 1.4, 1.4), 0.55, warna=gelap, jenis="Slate")
        for i, (ux, uz) in enumerate([(3, 6), (6.6, 7.4), (10, 7)]):
            balok((x * (2.4 + i * 3.6), 1.6, 0), (x * ux * 1.02, 0.6, uz), 0.3, warna=emas)
            kotak((3.4, 0.16, 6.4 - i * 0.5), (x * (1.9 + i * 3.5), 1.1, 3.2), (6, x * -6, x * 4), warna=bara, trans=0.28)


def pedang():
    """Ujung bilah di titik nol, mengarah ke bawah; tinggi kira-kira 11."""
    model("PedangEmas")
    emas = (1, 0.8, 0.34)
    kotak((1.25, 5.4, 0.36), (0, 4.4, 0), warna=(1, 0.95, 0.74))
    kotak((0.9, 1.2, 0.34), (0, 1.35, 0), warna=(1, 0.95, 0.74))
    kotak((0.62, 0.62, 0.32), (0, 0.55, 0), (0, 0, 45), warna=(1, 0.95, 0.74))
    kotak((1.9, 5.9, 0.2), (0, 4.1, 0), warna=emas, trans=0.62)
    kotak((3.6, 0.6, 0.8), (0, 7.3, 0), warna=emas, jenis="Metal")
    for x in (-1, 1):
        kotak((0.7, 1.1, 0.7), (x * 1.95, 7.55, 0), (0, 0, x * -28), warna=emas, jenis="Metal")
    kotak((0.8, 0.8, 1), (0, 7.3, 0), (0, 0, 45), warna=(0.95, 0.26, 0.2))
    kotak((0.46, 2, 0.46), (0, 8.6, 0), warna=(0.34, 0.16, 0.12), jenis="Fabric")
    kotak((0.85, 0.85, 0.85), (0, 9.9, 0), (0, 45, 0), warna=emas, jenis="Metal")


def segel():
    """Segel sihir jari-jari 8, mendatar. Warnanya diganti game sesuai mantra."""
    model("SegelSihir")
    n = 24
    for r, tebal in ((8, 0.32), (6.3, 0.18)):
        for i in range(n):
            a = i / n * math.tau
            kotak((2 * r * math.tan(math.pi / n) + 0.05, 0.12, tebal), (math.sin(a) * r, 0, math.cos(a) * r), (0, math.degrees(a), 0))
    for putar in (0, 45):
        for s in range(4):
            a = math.radians(putar + s * 90)
            r = 6.3 / math.sqrt(2)
            kotak((r * 2, 0.12, 0.2), (math.sin(a) * r, 0, math.cos(a) * r), (0, math.degrees(a), 0))
    for i in range(12):
        a = i / 12 * math.tau
        g = math.degrees(a)
        p = Vector((math.sin(a) * 7.15, 0, math.cos(a) * 7.15))
        kotak((0.9, 0.14, 0.2), p, (0, g + (45 if i % 2 else 0), 0))
        kotak((0.2, 0.14, 0.9), p, (0, g + (45 if i % 3 == 0 else 0), 0))


def busur_iblis():
    """Busur tegak setinggi kira-kira 25, menembak ke -Z, gagang di titik nol."""
    arang, daging, magenta, tulang = (0.13, 0.07, 0.17), (0.34, 0.06, 0.2), (1, 0.2, 0.5), (0.86, 0.8, 0.7)
    model("BusurIblis")
    z = [-0.6, -1.3, -1.2, -0.3, 1.2, 2.9, 3.3]
    for s in (-1, 1):
        t = [Vector((0, s * (0.6 + 2 * i), z[i])) for i in range(7)]
        for i, (a, b) in enumerate(zip(t, t[1:])):
            w = 1.9 - i * 0.22
            balok(a, b, (w * 0.75, w), warna=arang, jenis="Basalt")
            depan = Vector((0, 0, -w * 0.52))
            balok(a + depan, b + depan, (w * 0.3, 0.3), warna=magenta)
            if i in (1, 2, 3, 4):  # duri di punggung busur
                m = (a + b) / 2
                balok(m, m + Vector((0, s * 1.5, -2.3 + i * 0.2)), 0.5, warna=tulang, jenis="SmoothPlastic")
        balok(t[-1], t[-1] + Vector((0, s * 1.5, -1.6)), 0.5, warna=tulang, jenis="SmoothPlastic")
        balok(t[-1], (0, 0, 6), 0.14, warna=(1, 0.7, 0.86))
        # sayap kelelawar di gagang
        balok((s * 0.6, 0.6, 0), (s * 4.4, 3.4, 1), 0.5, warna=arang, jenis="Basalt")
        balok((s * 4.4, 3.4, 1), (s * 8, 2, 2.2), 0.36, warna=arang, jenis="Basalt")
        for i in range(3):
            kotak((2.3, 3.6 - i * 0.7, 0.16), (s * (1.9 + i * 2.1), 0.5 + i * 0.35, 0.7 + i * 0.5), (0, s * -14, s * (18 - i * 14)), warna=daging, jenis="SmoothPlastic", trans=0.1)
    kotak((2.4, 2.4, 1.6), (0, 0, -0.6), (0, 0, 45), warna=arang, jenis="Basalt")
    kotak((1.5, 1.5, 0.5), (0, 0, -1.5), (0, 0, 45), warna=(1, 0.82, 0.3))
    kotak((0.35, 1.7, 0.5), (0, 0, -1.62), warna=(0.06, 0, 0.05), jenis="SmoothPlastic")

    model("PanahIblis")
    balok((0, 0, 6), (0, 0, -9), 0.5, warna=(1, 0.75, 0.88))
    balok((0, 0, 4), (0, 0, -9), 1.1, warna=magenta, trans=0.6)
    kotak((1.9, 1.9, 1.9), (0, 0, -9.6), (45, 0, 45), warna=arang, jenis="Basalt")
    for i in range(4):
        a = i / 4 * math.tau
        k = Vector((math.cos(a), math.sin(a), 0))
        balok(k * 1.5 + Vector((0, 0, -8.6)), (0, 0, -13), 0.55, warna=magenta)
        balok(k * 0.4 + Vector((0, 0, -8)), k * 2.4 + Vector((0, 0, -5.6)), 0.45, warna=tulang, jenis="SmoothPlastic")
        balok(k * 0.3 + Vector((0, 0, 3)), k * 1.7 + Vector((0, 0, 6.6)), (0.2, 0.9), warna=daging, jenis="SmoothPlastic")


def cincin_pelahap():
    """Mulut cincin mendatar berjari-jari 8 dengan taring mengarah ke dalam."""
    arang, ungu, tulang = (0.11, 0.07, 0.17), (0.62, 0.3, 1), (0.9, 0.85, 0.76)
    model("CincinPelahap")
    n = 18
    for i in range(n):
        a = i / n * math.tau
        g = math.degrees(a)
        k = Vector((math.sin(a), 0, math.cos(a)))
        kotak((3.05, 1.7, 2), k * 8 + Vector((0, 0.3, 0)), (0, g, random.uniform(-7, 7)), warna=arang, jenis="Basalt")
        kotak((2.6, 0.4, 0.4), k * 6.95 + Vector((0, 0.9, 0)), (0, g, 0), warna=ungu)
        p = 3.4 if i % 3 == 0 else 2.1
        balok(k * 7.4 + Vector((0, 0.9, 0)), k * (7.2 - p * 0.75) + Vector((0, 0.9 + p, 0)), 0.75 if i % 3 == 0 else 0.5, warna=tulang, jenis="SmoothPlastic")
        if i % 6 == 0:  # tanduk luar
            balok(k * 8.6, k * 11 + Vector((0, 2.2, 0)), 1.1, warna=arang, jenis="Basalt")
            balok(k * 11 + Vector((0, 2.2, 0)), k * 11.4 + Vector((0, 5, 0)), 0.65, warna=ungu)
    for i in range(3):
        kotak((12.6, 0.3, 5.6), (0, -0.1 + i * 0.02, 0), (0, i * 60, 0), warna=(0.03, 0.01, 0.06), jenis="SmoothPlastic")
    for lengan in range(3):  # pusaran
        for j in range(5):
            a = lengan / 3 * math.tau + j * 0.5
            r = 1.2 + j * 1.15
            kotak((0.35, 0.2, 1.5), (math.sin(a) * r, 0.25, math.cos(a) * r), (0, math.degrees(a) + 52, 0), warna=ungu, trans=0.1)


def bulan():
    """Bulan voxel berjari-jari 9, untuk Penjaga Perak."""
    model("Bulan")
    n, sel = 5, 3.6
    for x in range(-n, n + 1):
        for y in range(-n, n + 1):
            r2 = (x * x + y * y) * sel * sel / 4
            if r2 > 81:
                continue
            z = math.sqrt(81 - r2) * 0.35
            kawah = random.random() < 0.2
            w = (0.3, 0.38, 0.56) if kawah else (0.52, 0.6, 0.76)
            kotak((sel / 2, sel / 2, z * 2 + (0.2 if kawah else 1)), (x * sel / 2, y * sel / 2, 0), warna=w)


def tengkorak_iblis():
    """Kepala iblis bertanduk selebar kira-kira 10, menghadap -Z."""
    model("TengkorakIblis")
    tulang, arang, bara, tua = (0.36, 0.1, 0.24), (0.1, 0.04, 0.13), (1, 0.22, 0.52), (0.22, 0.06, 0.18)
    k = dict(jenis="Basalt")
    kotak((8, 5, 7), (0, 2.6, 0.6), warna=tulang, **k)
    kotak((6.6, 2, 6), (0, 5.6, 0.8), warna=tua, **k)
    kotak((8.8, 1.5, 2), (0, 2.9, -3), warna=arang, **k)
    kotak((3, 3.4, 2), (0, -0.4, -3), warna=tulang, **k)
    kotak((6, 1.5, 5), (0, -4.6, -0.8), (12, 0, 0), warna=tua, **k)
    kotak((5, 2.6, 0.6), (0, -2.8, -0.8), warna=bara, trans=0.15)
    kotak((1.1, 1.3, 0.4), (0, -0.3, -4.1), warna=arang, **k)
    kotak((1, 1.8, 0.6), (0, 5.2, -2.6), (0, 0, 45), warna=(1, 0.8, 0.35))
    for x in (-1, 1):
        kotak((2.4, 1.3, 0.8), (x * 2.2, 1.4, -3.1), (0, 0, x * 20), warna=bara)
        kotak((0.8, 0.8, 0.5), (x * 2, 1.35, -3.5), (0, 0, x * 20), warna=(1, 0.92, 0.8))
        kotak((3.2, 0.9, 1.4), (x * 2.4, 2.8, -3.7), (0, 0, x * 24), warna=arang, **k)
        kotak((1.6, 2.4, 3.4), (x * 3.5, -0.8, -1), (0, 0, x * -14), warna=tulang, **k)
        t = [(x * 3.6, 5.4, 0.6), (x * 7, 7.2, 1.2), (x * 9.2, 10.4, 0.6), (x * 8.8, 14, -1.2), (x * 6.8, 16.4, -2.6)]
        for i, (a, b) in enumerate(zip(t, t[1:])):
            balok(a, b, 2.3 - i * 0.5, warna=arang, jenis="Basalt")
            balok((a[0], a[1], a[2] - 1.15 + i * 0.25), (b[0], b[1], b[2] - 0.9 + i * 0.25), 0.4, warna=bara)
        for i in range(3):
            p = 2.4 if i == 1 else 1.5
            kotak((0.7, p, 0.7), (x * (0.8 + i * 1.05), -1.6 - p / 2, -3.2), warna=(0.95, 0.88, 0.8), jenis="SmoothPlastic")
            kotak((0.6, p * 0.8, 0.6), (x * (0.7 + i), -3.9 + p * 0.4, -3), warna=(0.95, 0.88, 0.8), jenis="SmoothPlastic")


def keping_salju():
    """Keping salju mendatar berjari-jari 10."""
    model("KepingSalju")
    es, putih = (0.5, 0.86, 1), (0.92, 0.98, 1)
    for i in range(6):
        a = i / 6 * math.tau
        k = Vector((math.sin(a), 0, math.cos(a)))
        s = Vector((k.z, 0, -k.x))
        balok(k * 0.5, k * 10, 0.6, warna=putih)
        balok(k * 0.5, k * 9.4, (1.3, 0.3), warna=es, trans=0.5)
        for r, p in ((3.4, 1.8), (5.8, 2.6), (8, 1.5)):
            for x in (-1, 1):
                balok(k * r, k * (r + p * 0.75) + s * x * p, 0.42, warna=putih if r > 5 else es)
        kotak((1.2, 0.8, 1.2), k * 10.2, (0, math.degrees(a) + 45, 0), warna=es)
        b = a + math.pi / 6
        balok((math.sin(a) * 2.6, 0, math.cos(a) * 2.6), (math.sin(a + math.pi / 3) * 2.6, 0, math.cos(a + math.pi / 3) * 2.6), 0.4, warna=es)
        kotak((0.7, 0.7, 0.7), (math.sin(b) * 5, 0, math.cos(b) * 5), (0, 45, 0), warna=putih)


def halo_emas():
    """Matahari suci mendatar berjari-jari 14 untuk Seribu Pedang."""
    model("HaloEmas")
    emas, terang = (1, 0.72, 0.22), (1, 0.93, 0.66)
    n = 24
    for i in range(n):
        a = i / n * math.tau
        g = math.degrees(a)
        k = Vector((math.sin(a), 0, math.cos(a)))
        kotak((2.45, 0.7, 1), k * 9, (0, g, 0), warna=emas, jenis="Metal")
        kotak((1.5, 0.3, 0.3), k * 5.4, (0, g, 0), warna=terang)
        if i % 2 == 0:
            p = 5 if i % 6 == 0 else 3
            balok(k * 9.6, k * (9.6 + p), (0.9 if i % 6 == 0 else 0.55, 0.4), warna=terang)
            balok(k * 5.6, k * 8.5, (0.3, 0.3), warna=emas)
        if i % 6 == 0:
            kotak((1.7, 1.1, 1.7), k * 9, (0, g + 45, 0), warna=(1, 0.35, 0.22))
    for i in range(3):
        kotak((6.4, 0.35, 1.8), (0, 0, 0), (0, i * 60, 0), warna=terang)


for f in (bulan, tengkorak_iblis, keping_salju, halo_emas, busur_iblis, cincin_pelahap, petir, awan, meteor, bilah, kristal, serigala, naga, pedang, segel):
    f()
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "blender" / "vfx.blend"))
ekspor()

# Pratinjau: semua model berjajar.
letak = {
    "Bulan": ((-14, 34, -14), 1), "TengkorakIblis": ((14, 26, -10), 1), "KepingSalju": ((24, 0.5, -26), 0.8), "HaloEmas": ((-12, 0.5, -26), 0.7),
    "BusurIblis": ((-58, 13, 0), 1), "PanahIblis": ((-58, 13, 0), 1), "CincinPelahap": ((-36, 1, -14), 1),
    "Petir": ((-34, 0, 0), 1), "AwanBadai": ((-34, 27, 0), 0.42), "Meteor": ((-17, 9, 0), 1), "BilahBelah": ((2, 0, -4), 0.32),
    "KristalEs": ((11, 0, 0), 1), "SerigalaBadan": ((24, 0, 0), 1), "PedangEmas": ((45, 0.5, 2), 1.2), "SegelSihir": ((-17, 0.2, 0), 0.9),
    "NagaKepala": ((36, 13, -6), 1), "NagaSayapKanan": ((36, 13, 0), 1), "NagaSayapKiri": ((36, 13, 0), 1), "NagaRuas": ((36, 12.6, 1), 1), "SerigalaKaki": ((25.4, 4.2, -2), 1),
}
for k in bpy.data.collections:
    p, s = letak[k.name]
    putar = Euler((0, 0, math.radians(35 if k.name[:4] in ("Seri", "Naga", "Bila", "Busu", "Pana") else 0))).to_matrix().to_4x4()
    m = Matrix.Translation(C @ Vector(p)) @ putar @ Matrix.Scale(s, 4)
    for o in k.objects:
        o.matrix_world = m @ o.matrix_world
bpy.ops.mesh.primitive_plane_add(size=600)
lantai = bpy.data.materials.new("Lantai")
lantai.use_nodes = True
next(n for n in lantai.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.05, 0.07, 0.06, 1)
bpy.context.object.data.materials.append(lantai)
sun = bpy.data.objects.new("Matahari", bpy.data.lights.new("Matahari", "SUN"))
sun.data.energy, sun.data.color = 2.6, (1, 0.93, 0.82)
sun.rotation_euler = (math.radians(48), 0, math.radians(-30))
cam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
cam.location = (-7, -92, 34)
cam.rotation_euler = (Vector((-7, 0, 15)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 26
sc = bpy.context.scene
for o in (sun, cam):
    sc.collection.objects.link(o)
sc.camera = cam
sc.world = bpy.data.worlds.new("Langit")
sc.world.use_nodes = True
bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.12, 0.16, 0.24, 1)
sc.render.engine = "CYCLES"
sc.render.resolution_x, sc.render.resolution_y = 1500, 760
sc.cycles.samples = 16
sc.render.filepath = str(ROOT / "assets" / "pratinjau_vfx.png")
bpy.ops.render.render(write_still=True)
