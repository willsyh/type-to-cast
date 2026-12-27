# Type to Cast

Game Roblox: buka grimoire, ketik mantra dengan benar, sihir keluar. Latar pegunungan hijau dengan kastel tua, bukit, dan danau.

## Main

Buka `build/TypeToCast.rbxl` di Roblox Studio, lalu tekan F5.

| Tombol | Fungsi |
|---|---|
| G | Buka atau tutup grimoire |
| F | Mulai mengetik mantra (grimoire harus terbuka) |
| Kursor | Arah bidikan |
| Enter | Batal |

Di HP, semuanya lewat tombol di layar dan bidikan mengikuti arah kamera.

Tiga kali salah ketik membuat mantra gagal. Tanpa salah, kekuatannya bertambah 25%.

## Mantra

| Mantra | Sihir |
|---|---|
| `ignis orbis` | Bola api yang meledak |
| `glacies hasta` | Tombak es, memperlambat |
| `ventus impetus` | Dorongan angin |
| `terra surge` | Barisan duri batu |
| `aegis lucis` | Perisai |
| `lumen sanare` | Penyembuh area |
| `umbra salta` | Teleportasi pendek |

## Mantra premium (Robux)

| Mantra | Sihir |
|---|---|
| `caelum et terra scindo` | Membelah bukit, kastel, dan gunung; makin besar tiap level |
| `fulgur caeli descende` | Badai petir raksasa dari awan gelap |
| `stella cadens ignis magna` | Meteor besar dengan ledakan luas |
| `hiems aeterna` | Membekukan semua lawan di area selama 3 detik |
| `praesidium argenti` | Serigala cahaya menerjang lawan |
| `draco flammae surgit` | Naga api yang meliuk lalu meledak |
| `mille gladii` | Hujan pedang emas, ditutup satu pedang raksasa |
| `arcus daemonis` | Busur iblis raksasa dengan panah kutukan |
| `anulus vorax` | Cincin bertaring yang menyedot lawan dan melahap perisainya |

Cara menjualnya:

1. Publikasikan game, lalu buka create.roblox.com > game kamu > Monetization > Passes.
2. Buat satu Game Pass per mantra dan atur harganya.
3. Isi ID-nya di `src/shared/GamePasses.luau`, lalu build ulang dan publikasikan.

Nilai plus untuk pembeli (hanya tampilan, tidak menambah kekuatan), diatur di `src/shared/Koleksi.luau`:

| Mantra dimiliki | Gelar | Hadiah |
|---|---|---|
| 1 | Kolektor Sihir | Gelar di atas kepala dan grimoire emas |
| 3 | Penyihir Agung | Jejak cahaya saat berlari |
| 6 | Adipati Sihir | Tiga kristal pengiring |
| 9 | Penguasa Sihir | Mahkota emas |

Tiap pemain juga boleh mencoba tiap mantra premium satu kali gratis. Jatahnya dicatat di DataStore setelah mantra itu dijual (ID bukan 0).

Harga di grimoire diambil otomatis dari Roblox. Selama ID masih 0, mantra tampil "Segera hadir" untuk pemain dan gratis dicoba di Studio.

## Level grimoire

XP didapat dari merapal, memberi kerusakan, dan mengalahkan sasaran. Level maksimum 10.
Tiap level menambah kekuatan 15% dan luas ledakan 6%.

- Level 5: ledakan meruntuhkan bangunan
- Level 7: meteor melubangi tanah

Kerusakan pulih setelah 45 detik. Area titik mulai tidak bisa dirusak dan bebas PvP.

## Menyetel

- Mantra, cooldown, kerusakan: `src/shared/Spells.luau`
- Game Pass: `src/shared/GamePasses.luau`
- Kecepatan naik level: `src/shared/Level.luau`
- Gerak dan urutan efek premium: `src/client/VfxPremium.luau`
- Bentuk peta dan lokasi: `src/shared/WorldLayout.luau`
- Kualitas grafis otomatis: `src/client/Quality.luau`

Build ulang: `rojo build -o build/TypeToCast.rbxl`

Peta dibuat saat server mulai. Untuk mengeditnya dengan tangan, jalankan ini di Command Bar Studio lalu simpan:

```lua
require(game.ServerScriptService.Server.World).build()
```

## Mengunggah suara dan model otomatis

1. Di create.roblox.com > Open Cloud > API Keys, buat kunci dengan izin `assets` (Read dan Write).
2. Jalankan `python tools/unggah_aset.py --user ID_AKUN` (atau `--grup ID_GRUP` jika game milik grup), lalu tempel kuncinya saat diminta.
3. Build ulang.

ID suara dan model terisi sendiri. Pemilik aset harus sama dengan pemilik game. Akun tanpa verifikasi ID hanya boleh mengunggah 10 suara per bulan; suara terpenting diunggah lebih dulu dan sisanya bisa dilanjutkan dengan perintah yang sama.

Dua bagian berikut adalah cara manualnya.

## Memasang model Blender

1. Di Studio: Home > Import, pilih `assets/AsetBlender.fbx`.
2. Buat Folder bernama `AsetBlender` di ReplicatedStorage, lalu pindahkan hasil impor ke sana. Nama mesh jangan diubah.
3. Klik kanan folder itu > Save to File, simpan sebagai `assets/AsetBlender.rbxm` supaya ikut di build berikutnya.

Dinding, pilar, tombak es, dan duri batu otomatis memakai mesh tersebut.
Sumbernya `blender/buat_aset.py`.

## Mengubah model VFX premium

Model VFX premium (petir, meteor, naga, busur iblis, dan lainnya) tidak perlu diimpor: sudah masuk ke game lewat `src/shared/VfxModels.luau`.

1. Buka `blender/vfx.blend`. Satu Collection adalah satu model, dan setiap objek harus tetap berupa kubus.
2. Simpan, lalu jalankan `blender --background blender/vfx.blend --python blender/ekspor_vfx.py`.
3. Build ulang.

`blender/buat_vfx.py` membuat semuanya dari awal dan menimpa editan tangan di `vfx.blend`.

## Memasang suara buatan sendiri

1. Unggah berkas di `assets/sfx/` lewat Asset Manager di Studio.
2. Salin ID tiap suara ke `src/shared/SoundIds.luau`, lalu build ulang.

Selama ID masih 0, game memakai suara bawaan Roblox. Sumbernya `tools/buat_sfx.py`.

## Sebelum dipublikasikan

Level tersimpan lewat DataStore. Ini hanya aktif setelah game dipublikasikan. Untuk mencobanya di Studio, nyalakan Game Settings > Security > Enable Studio Access to API Services.

## Tes

- `lune run tests/run.luau`: logika ketikan, level, dan bentuk peta
- `rojo build uji.project.json -o build/Uji.rbxl`: place yang merapal semua mantra sendiri dan mencetak hasil `[UJI]` di Output
- `uji-cepat.project.json`: hanya tampilan mengetik dan danau
- `uji-vfx.project.json`: memutar sembilan efek premium di grafis Tinggi dan mencetak FPS-nya
- `uji-rendah.project.json`: sama, di grafis Rendah
