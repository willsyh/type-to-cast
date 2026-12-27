-- Hadiah tampilan untuk pemilik mantra premium. Tidak ada yang menambah kekuatan.

local Koleksi = {}

export type Peringkat = { butuh: number, gelar: string, hadiah: string, warna: Color3 }

Koleksi.PERINGKAT = {
	{
		butuh = 1,
		gelar = "Kolektor Sihir",
		hadiah = "gelar dan grimoire emas",
		warna = Color3.fromRGB(226, 178, 88),
	},
	{ butuh = 3, gelar = "Penyihir Agung", hadiah = "jejak cahaya", warna = Color3.fromRGB(96, 214, 200) },
	{
		butuh = 6,
		gelar = "Adipati Sihir",
		hadiah = "kristal pengiring",
		warna = Color3.fromRGB(240, 96, 132),
	},
	{ butuh = 9, gelar = "Penguasa Sihir", hadiah = "mahkota emas", warna = Color3.fromRGB(255, 214, 110) },
} :: { Peringkat }

-- 0 berarti belum punya mantra premium.
function Koleksi.peringkat(jumlah: number): number
	local hasil = 0
	for i, p in Koleksi.PERINGKAT do
		if jumlah >= p.butuh then
			hasil = i
		end
	end
	return hasil
end

return Koleksi
