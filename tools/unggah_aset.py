"""Mengunggah suara dan model ke Roblox, lalu mengisi ID-nya ke src/shared.

python tools/unggah_aset.py --cek                  periksa berkas saja
python tools/unggah_aset.py --user ID_AKUN         unggah atas nama akun
python tools/unggah_aset.py --grup ID_GRUP         unggah atas nama grup

Kunci API (izin "assets", Read dan Write) diminta saat dijalankan dan tidak disimpan.
Yang sudah punya ID dilewati, jadi aman dijalankan ulang.
"""

import argparse
import getpass
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
API = "https://apis.roblox.com/assets/v1"
SUARA = ROOT / "src/shared/SoundIds.luau"
MODEL = ROOT / "src/shared/ModelIds.luau"
# Unggahan yang belum selesai diproses, supaya jatah bulanan tidak terpakai dua kali.
CATATAN = ROOT / "build/unggahan.json"
# Akun tanpa verifikasi ID hanya boleh mengunggah 10 suara per bulan.
UTAMA = "tik rapal salah gagal grimoire ignis_lempar ignis_ledak es_lempar es_pecah buka".split()
JEDA = 2


class Gagal(Exception):
    pass


def baca_id(berkas):
    teks = berkas.read_text(encoding="utf-8")
    return {n: int(i) for n, i in re.findall(r"^\t(\w+) = (\d+),", teks, re.M)}


def tulis_id(berkas, nama, aset):
    teks = berkas.read_text(encoding="utf-8")
    baru, jumlah = re.subn(rf"^(\t{nama} = )\d+,", rf"\g<1>{aset},", teks, flags=re.M)
    if jumlah != 1:
        raise Gagal(f"{nama} tidak ditemukan di {berkas.name}")
    berkas.write_text(baru, encoding="utf-8", newline="\n")


def daftar():
    suara = baca_id(SUARA)
    urut = UTAMA + [n for n in suara if n not in UTAMA]
    hasil = [(n, SUARA, suara[n], ROOT / f"assets/sfx/{n}.ogg", "Audio", "audio/ogg") for n in urut]
    fbx = ROOT / "assets/AsetBlender.fbx"
    model = ("AsetBlender", MODEL, baca_id(MODEL)["AsetBlender"], fbx, "Model", "model/fbx")
    return [model, *hasil]


def panggil(url, kunci, isi=None, jenis=None):
    kepala = {"x-api-key": kunci}
    if jenis:
        kepala["Content-Type"] = jenis
    minta = urllib.request.Request(url, data=isi, headers=kepala)
    try:
        with urllib.request.urlopen(minta, timeout=60) as balasan:
            return json.load(balasan)
    except urllib.error.HTTPError as e:
        raise Gagal(f"HTTP {e.code}: {e.read().decode(errors='replace')[:400]}") from e
    except (urllib.error.URLError, TimeoutError) as e:
        raise Gagal(f"Koneksi gagal: {e}") from e


def unggah(kunci, pembuat, nama, berkas, tipe, mime):
    permintaan = {
        "assetType": tipe,
        "displayName": f"TypeToCast {nama}",
        "description": "Type to Cast",
        "creationContext": {"creator": pembuat},
    }
    batas = uuid.uuid4().hex
    isi = (
        f'--{batas}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(permintaan)}\r\n'
        f'--{batas}\r\nContent-Disposition: form-data; name="fileContent"; filename="{berkas.name}"\r\n'
        f"Content-Type: {mime}\r\n\r\n"
    ).encode() + berkas.read_bytes() + f"\r\n--{batas}--\r\n".encode()
    return panggil(f"{API}/assets", kunci, isi, f"multipart/form-data; boundary={batas}")["path"]


def tunggu(kunci, operasi):
    """Mengembalikan ID aset, atau None jika Roblox menolak berkasnya."""
    for _ in range(60):
        hasil = panggil(f"{API}/{operasi}", kunci)
        if hasil.get("done"):
            aset = hasil.get("response") or {}
            status = (aset.get("moderationResult") or {}).get("moderationState", "")
            if "assetId" not in aset or "reject" in status.lower():
                print("  ditolak:", json.dumps(hasil)[:400])
                return None
            return int(aset["assetId"])
        time.sleep(JEDA)
    raise Gagal("Roblox masih memproses. Jalankan lagi nanti, unggahan ini akan dilanjutkan.")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--cek", action="store_true")
    pilih = p.add_mutually_exclusive_group()
    pilih.add_argument("--user", type=int)
    pilih.add_argument("--grup", type=int)
    a = p.parse_args()

    semua = daftar()
    hilang = [str(x[3]) for x in semua if not x[3].is_file()]
    if hilang:
        sys.exit("Berkas tidak ada: " + ", ".join(hilang))
    sisa = [x for x in semua if x[2] == 0]
    print(f"{len(semua) - len(sisa)} sudah punya ID, {len(sisa)} perlu diunggah")
    if a.cek or not sisa:
        return
    if not a.user and not a.grup:
        p.error("isi --user atau --grup")
    pembuat = {"userId": str(a.user)} if a.user else {"groupId": str(a.grup)}
    kunci = os.environ.get("ROBLOX_API_KEY") or getpass.getpass("Kunci API Roblox (tidak terlihat): ").strip()

    catatan = json.loads(CATATAN.read_text()) if CATATAN.exists() else {}
    CATATAN.parent.mkdir(exist_ok=True)
    ditolak = []
    for nama, tujuan, _, berkas, tipe, mime in sisa:
        print(nama)
        try:
            if nama not in catatan:
                catatan[nama] = unggah(kunci, pembuat, nama, berkas, tipe, mime)
                CATATAN.write_text(json.dumps(catatan, indent=1))
            aset = tunggu(kunci, catatan[nama])
        except Gagal as e:
            sys.exit(f"Berhenti di {nama}. {e}\nID yang sudah didapat tetap tersimpan.")
        if aset:
            tulis_id(tujuan, nama, aset)
            print("  ID", aset)
        else:
            ditolak.append(nama)
        del catatan[nama]
        CATATAN.write_text(json.dumps(catatan, indent=1))
    if ditolak:
        sys.exit("Ditolak Roblox: " + ", ".join(ditolak))
    print("Selesai. Build ulang: rojo build -o build/TypeToCast.rbxl")


if __name__ == "__main__":
    main()
