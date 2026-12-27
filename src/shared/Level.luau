-- Aturan level grimoire. Ubah angka di sini untuk menyetel kecepatan naik level.

local Level = {}

Level.MAKS = 10
Level.RUNTUH = 5 -- ledakan mulai meruntuhkan bangunan
Level.KAWAH = 7 -- meteor mulai melubangi tanah

local XP_PER_LEVEL = 60

-- XP yang dibutuhkan untuk naik dari `level` ke level berikutnya.
function Level.xpNeeded(level: number): number
	return XP_PER_LEVEL * level
end

-- Total XP -> level, XP di level ini, XP yang dibutuhkan (0 jika sudah maksimum).
function Level.fromXp(total: number): (number, number, number)
	local level, sisa = 1, math.max(0, total)
	while level < Level.MAKS and sisa >= Level.xpNeeded(level) do
		sisa -= Level.xpNeeded(level)
		level += 1
	end
	if level == Level.MAKS then
		return level, 0, 0
	end
	return level, sisa, Level.xpNeeded(level)
end

function Level.totalXpFor(level: number): number
	local total = 0
	for l = 1, level - 1 do
		total += Level.xpNeeded(l)
	end
	return total
end

function Level.power(level: number): number
	return 1 + 0.15 * (level - 1)
end

function Level.area(level: number): number
	return 1 + 0.06 * (level - 1)
end

return Level
