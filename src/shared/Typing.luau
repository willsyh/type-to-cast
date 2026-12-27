-- Logika pencocokan ketikan. Dipakai klien (umpan balik langsung) dan server (validasi).

local Typing = {}

-- Bonus kerusakan jika mantra diketik tanpa salah.
Typing.BONUS_SEMPURNA = 1.25
-- Batas salah ketik sebelum mantra gagal.
Typing.MAKS_SALAH = 3
-- Batas kecepatan yang masih mungkin untuk manusia (detik per huruf).
Typing.DETIK_PER_HURUF_MIN = 0.03

function Typing.normalize(text: string): string
	local hasil = string.lower(text):gsub("%s+", " "):gsub("^ ", "")
	return hasil
end

-- Mengembalikan status dan mantra yang cocok:
--   "kosong"   belum mengetik
--   "awalan"   benar sejauh ini, `cocok` berisi semua kandidat
--   "selesai"  satu mantra terketik penuh
--   "salah"    tidak ada mantra yang berawalan teks ini
function Typing.evaluate(text: string, spells: { any }): (string, { any })
	local bersih = Typing.normalize(text)
	if bersih == "" then
		return "kosong", spells
	end

	local cocok = {}
	for _, spell in spells do
		if spell.mantra == bersih then
			return "selesai", { spell }
		end
		if string.sub(spell.mantra, 1, #bersih) == bersih then
			table.insert(cocok, spell)
		end
	end

	if #cocok == 0 then
		return "salah", cocok
	end
	return "awalan", cocok
end

return Typing
