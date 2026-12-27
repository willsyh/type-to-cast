-- Bentuk dunia: ketinggian tanah, lokasi penting, dan jalan setapak.
-- Murni matematika, supaya bisa diuji tanpa membuka Studio.

local WorldLayout = {}

WorldLayout.HALF = 1024 -- setengah lebar peta
WorldLayout.BATAS = 930 -- dinding tak terlihat
WorldLayout.WATER = 4 -- permukaan danau
WorldLayout.ZONA_AMAN = 62 -- radius tanpa PvP di sekitar titik mulai

-- x, z: pusat. radius: area datar. blend: lebar lereng ke tanah sekitar.
-- tinggi harus kelipatan 4 (ukuran voxel) supaya lantai bangunan rata dengan tanah.
WorldLayout.sites = {
	Mulai = { nama = "Lingkaran Penyihir", x = 0, z = 0, radius = 72, blend = 90, tinggi = 28 },
	KastelUtama = { nama = "Kastel Aldervane", x = 0, z = -450, radius = 120, blend = 170, tinggi = 92 },
	BentengLumut = { nama = "Benteng Lumut", x = -450, z = 130, radius = 85, blend = 140, tinggi = 60 },
	MenaraRetak = { nama = "Menara Retak", x = 450, z = 120, radius = 50, blend = 150, tinggi = 80 },
	Arena = { nama = "Arena Runtuh", x = 90, z = 400, radius = 82, blend = 110, tinggi = 32 },
}

-- pulau: radius pulau di tengah danau.
WorldLayout.lake = { nama = "Danau Cermin", x = -285, z = -215, radius = 140, pulau = 24, tinggiPulau = 12 }

local BUKIT = {
	{ x = 250, z = -230, r = 170, h = 62 },
	{ x = 290, z = 330, r = 130, h = 44 },
	{ x = -230, z = 370, r = 180, h = 70 },
	{ x = -520, z = -260, r = 190, h = 75 },
	{ x = 560, z = -160, r = 190, h = 70 },
	{ x = 200, z = 60, r = 80, h = 20 },
}

local function smoothstep(a: number, b: number, v: number): number
	local t = math.clamp((v - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function noise(x: number, z: number, scale: number, seed: number): number
	return math.noise(x / scale + seed, z / scale - seed, seed * 0.37)
end

function WorldLayout.heightAt(x: number, z: number): number
	local h = 30 + noise(x, z, 250, 11.3) * 30 + noise(x, z, 85, 4.7) * 7

	for _, b in BUKIT do
		local d2 = ((x - b.x) ^ 2 + (z - b.z) ^ 2) / (b.r * b.r)
		if d2 < 1 then
			h += b.h * (1 - d2) ^ 2
		end
	end
	h = math.max(h, 13)

	-- Cincin pegunungan di tepi lembah.
	local r = math.sqrt(x * x + z * z) + noise(x, z, 210, 21.9) * 130
	local m = smoothstep(610, 960, r)
	if m > 0 then
		local ridge = 1 - math.min(1, math.abs(noise(x, z, 270, 7.1)) * 2.2)
		h += m * (90 + ridge * ridge * 230 + noise(x, z, 95, 31.7) * 45)
	end

	for _, s in WorldLayout.sites do
		local d = math.sqrt((x - s.x) ^ 2 + (z - s.z) ^ 2)
		if d < s.radius + s.blend then
			h = lerp(h, s.tinggi, 1 - smoothstep(s.radius, s.radius + s.blend, d))
		end
	end

	local lake = WorldLayout.lake
	local d = math.sqrt((x - lake.x) ^ 2 + (z - lake.z) ^ 2) + noise(x, z, 60, 3.3) * 22
	if d < lake.radius * 1.35 then
		h = lerp(h, -16, 1 - smoothstep(lake.radius * 0.45, lake.radius * 1.35, d))
		local dp = math.sqrt((x - lake.x) ^ 2 + (z - lake.z) ^ 2)
		h = lerp(h, lake.tinggiPulau, 1 - smoothstep(lake.pulau * 0.75, lake.pulau * 2.1, dp))
	end

	return h
end

-- Jarak ke jalan setapak terdekat (dari titik mulai ke setiap lokasi).
function WorldLayout.pathDistance(x: number, z: number): number
	local best = math.huge
	local wx = x + noise(x, z, 70, 14.2) * 26
	local wz = z + noise(x, z, 70, 18.6) * 26
	for key, s in WorldLayout.sites do
		if key ~= "Mulai" then
			local t = math.clamp((wx * s.x + wz * s.z) / (s.x * s.x + s.z * s.z), 0, 1)
			best = math.min(best, math.sqrt((wx - s.x * t) ^ 2 + (wz - s.z * t) ^ 2))
		end
	end
	return best
end

-- Lokasi yang mencakup titik ini, atau nil.
function WorldLayout.siteAt(x: number, z: number, margin: number): (string?, any)
	for key, s in WorldLayout.sites do
		if (x - s.x) ^ 2 + (z - s.z) ^ 2 < (s.radius + margin) ^ 2 then
			return key, s
		end
	end
	return nil, nil
end

return WorldLayout
