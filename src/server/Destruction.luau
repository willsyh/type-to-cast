-- Menghancurkan bangunan dan tanah untuk sementara, lalu memulihkannya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local SpellEffect = ReplicatedStorage.Remotes.SpellEffect

local Destruction = {}

local PULIH = 45 -- detik
local VOXEL = 4
local CHUNK = 64 -- stud
local DASAR = -8 -- ngarai tidak pernah lebih dalam dari ini
local MAKS_PUING = 26

-- Titik mulai tidak bisa dirusak.
local function dilindungi(x: number, z: number): boolean
	local s = WorldLayout.sites.Mulai
	return (x - s.x) ^ 2 + (z - s.z) ^ 2 < (WorldLayout.ZONA_AMAN + 34) ^ 2
end

---------------------------------------------------------------- bangunan dan pohon

local function sembunyikan(daftar: { Instance })
	local asal = {}
	for _, inst in daftar do
		if inst.Parent then
			asal[inst] = inst.Parent
			inst.Parent = nil
		end
	end
	task.delay(PULIH, function()
		for inst, parent in asal do
			inst.Parent = parent
		end
	end)
end

local function bisaRuntuh(part: BasePart): boolean
	local dunia = workspace:FindFirstChild("Dunia")
	if not dunia or not part:IsDescendantOf(dunia) or part.Name == "Batas" then
		return false
	end
	if dunia:FindFirstChild("Alam") and part:IsDescendantOf(dunia.Alam) then
		return false
	end
	-- Lantai lebar dibiarkan supaya tidak ada lubang aneh di bawah kastel.
	local s = part.Size
	local lebar = (if s.X > 25 then 1 else 0) + (if s.Y > 25 then 1 else 0) + (if s.Z > 25 then 1 else 0)
	return lebar < 2 and not dilindungi(part.Position.X, part.Position.Z)
end

local function runtuhkan(parts: { BasePart })
	local daftar, puing, sudah = {}, {}, {}
	for _, p in parts do
		if not sudah[p] and p:IsA("BasePart") and bisaRuntuh(p) then
			sudah[p] = true
			table.insert(daftar, p)
		end
	end
	if #daftar == 0 then
		return
	end
	local langkah = math.max(1, #daftar // MAKS_PUING)
	for i = 1, #daftar, langkah do
		local p = daftar[i]
		table.insert(puing, { cf = p.CFrame, ukuran = p.Size, warna = p.Color })
	end
	sembunyikan(daftar)
	SpellEffect:FireAllClients("Runtuh", { puing = puing })
end

-- Pohon, batu, dan bunga dihapus utuh bila titiknya memenuhi `uji`.
local function cabutAlam(uji: (Vector3) -> boolean)
	local dunia = workspace:FindFirstChild("Dunia")
	local alam = dunia and dunia:FindFirstChild("Alam")
	if not alam then
		return
	end
	local daftar = {}
	for _, inst in alam:GetChildren() do
		if inst:IsA("PVInstance") and uji(inst:GetPivot().Position) then
			table.insert(daftar, inst)
		end
	end
	sembunyikan(daftar)
end

---------------------------------------------------------------- tanah

type Potongan = { region: Region3, mats: any, occs: any, pulihPada: number }
local rusak: { [string]: Potongan } = {}

-- Pemain yang berada di dalam ngarai diangkat ke permukaan sebelum tanah kembali.
local function selamatkanPemain(region: Region3)
	local tengah, separuh = region.CFrame.Position, region.Size / 2
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			local p = character:GetPivot().Position
			local d = p - tengah
			if math.abs(d.X) <= separuh.X + 4 and math.abs(d.Z) <= separuh.Z + 4 then
				local h = WorldLayout.heightAt(p.X, p.Z)
				if p.Y < h + 2 then
					character:PivotTo(CFrame.new(p.X, h + 5, p.Z))
				end
			end
		end
	end
end

local function pulihkanNanti(kunci: string)
	task.spawn(function()
		local potongan = rusak[kunci]
		while os.clock() < potongan.pulihPada do
			task.wait(potongan.pulihPada - os.clock() + 0.05)
		end
		rusak[kunci] = nil
		selamatkanPemain(potongan.region)
		workspace.Terrain:WriteVoxels(potongan.region, VOXEL, potongan.mats, potongan.occs)
	end)
end

-- Memahat satu chunk. `jarak(x, y, z)` positif = tanah dipertahankan, negatif = dibuang.
local function pahat(cx: number, cy: number, cz: number, jarak: (number, number, number) -> number)
	local lo = Vector3.new(cx, cy, cz) * CHUNK
	local region = Region3.new(lo, lo + Vector3.one * CHUNK)
	local terrain = workspace.Terrain
	local mats, occs = terrain:ReadVoxels(region, VOXEL)
	local kunci = ("%d,%d,%d"):format(cx, cy, cz)
	local n = CHUNK / VOXEL
	local berubah = false

	local baruMats, baruOccs = {}, {}
	for i = 1, n do
		baruMats[i], baruOccs[i] = {}, {}
		local x = lo.X + (i - 0.5) * VOXEL
		for j = 1, n do
			local mi, oi = table.clone(mats[i][j]), table.clone(occs[i][j])
			baruMats[i][j], baruOccs[i][j] = mi, oi
			local y = lo.Y + (j - 0.5) * VOXEL
			for k = 1, n do
				local mat = mi[k]
				if mat ~= Enum.Material.Air and mat ~= Enum.Material.Water then
					local z = lo.Z + (k - 0.5) * VOXEL
					local d = jarak(x, y, z)
					if d < VOXEL * 1.5 and not dilindungi(x, z) then
						local sisa = math.min(oi[k], math.clamp(0.5 + d / VOXEL, 0, 1))
						berubah = true
						if sisa <= 0 then
							mi[k], oi[k] = Enum.Material.Air, 0
						else
							mi[k], oi[k] = Enum.Material.Rock, sisa
						end
					end
				end
			end
		end
	end
	if not berubah then
		return
	end

	local ada = rusak[kunci]
	if ada then
		ada.pulihPada = os.clock() + PULIH
	else
		rusak[kunci] = { region = region, mats = mats, occs = occs, pulihPada = os.clock() + PULIH }
		pulihkanNanti(kunci)
	end
	terrain:WriteVoxels(region, VOXEL, baruMats, baruOccs)
end

---------------------------------------------------------------- API

-- Meruntuhkan bangunan di sekitar ledakan, termasuk yang kehilangan tumpuan di atasnya.
function Destruction.blast(pos: Vector3, radius: number)
	local parts = workspace:GetPartBoundsInRadius(pos, radius)
	local atas = workspace:GetPartBoundsInBox(
		CFrame.new(pos + Vector3.new(0, 60, 0)),
		Vector3.new(radius * 1.5, 120, radius * 1.5)
	)
	table.move(atas, 1, #atas, #parts + 1, parts)
	runtuhkan(parts)
	cabutAlam(function(p)
		return ((p - pos) * Vector3.new(1, 0, 1)).Magnitude < radius and math.abs(p.Y - pos.Y) < radius + 14
	end)
end

function Destruction.crater(pos: Vector3, radius: number)
	local lo, hi = (pos - Vector3.one * (radius + 8)) / CHUNK, (pos + Vector3.one * (radius + 8)) / CHUNK
	for cx = math.floor(lo.X), math.floor(hi.X) do
		for cy = math.floor(lo.Y), math.floor(hi.Y) do
			for cz = math.floor(lo.Z), math.floor(hi.Z) do
				pahat(cx, cy, cz, function(x, y, z)
					return math.max((Vector3.new(x, y, z) - pos).Magnitude - radius, DASAR - y)
				end)
			end
		end
	end
end

-- Membelah lurus dari `asal` ke `arah` (mendatar). Gunung terpotong setinggi kaki perapal,
-- jadi hasilnya ngarai yang bisa dilewati. `kecepatan` dalam stud per detik.
function Destruction.cleave(asal: Vector3, arah: Vector3, panjang: number, separuh: number, kecepatan: number)
	local samping = Vector3.new(-arah.Z, 0, arah.X)
	local function lantai(s: number): number
		local p = asal + arah * s
		local tanah = math.min(asal.Y, WorldLayout.heightAt(p.X, p.Z))
		return math.max(DASAR, tanah - math.min(9, s * 0.25))
	end
	local function lebarDi(y: number, dasar: number): number
		return separuh + math.max(0, y - dasar) * 0.1
	end
	local function jarak(x: number, y: number, z: number): number
		local d = Vector3.new(x, 0, z) - Vector3.new(asal.X, 0, asal.Z)
		local s = d:Dot(arah)
		if s < 0 or s > panjang then
			return math.huge
		end
		local dasar = lantai(s)
		return math.max(math.abs(d:Dot(samping)) - lebarDi(y, dasar), dasar - y, 6 - s, s - panjang)
	end

	-- Kumpulkan chunk yang dilewati, urut dari yang terdekat supaya belahan merambat.
	local ditemukan: { [string]: boolean } = {}
	local antrean = {}
	for s = 0, panjang, 12 do
		local p = asal + arah * s
		local dasar, puncak = lantai(s) - 8, WorldLayout.heightAt(p.X, p.Z) + 30
		local w = lebarDi(puncak, dasar) + 8
		for t = -w, w, 12 do
			local q = p + samping * t
			for cy = math.floor(dasar / CHUNK), math.floor(puncak / CHUNK) do
				local cx, cz = math.floor(q.X / CHUNK), math.floor(q.Z / CHUNK)
				local kunci = ("%d,%d,%d"):format(cx, cy, cz)
				if not ditemukan[kunci] then
					ditemukan[kunci] = true
					table.insert(antrean, { s = s, cx = cx, cy = cy, cz = cz })
				end
			end
		end
	end

	task.spawn(function()
		local SEGMEN = 40
		local mulai = os.clock()
		local i = 1
		for s = 0, panjang - 1, SEGMEN do
			local tunggu = s / kecepatan - (os.clock() - mulai)
			if tunggu > 0 then
				task.wait(tunggu)
			end
			local tengah = asal + arah * (s + SEGMEN / 2)
			runtuhkan(
				workspace:GetPartBoundsInBox(
					CFrame.lookAlong(tengah + Vector3.new(0, 110, 0), arah),
					Vector3.new(separuh * 2, 240, SEGMEN)
				)
			)
			while antrean[i] and antrean[i].s < s + SEGMEN do
				local c = antrean[i]
				pahat(c.cx, c.cy, c.cz, jarak)
				i += 1
			end
			cabutAlam(function(p)
				local d = p - asal
				local sepanjang = d:Dot(arah)
				return sepanjang >= s
					and sepanjang < s + SEGMEN
					and math.abs(d:Dot(samping)) < lebarDi(p.Y, lantai(sepanjang)) + 3
					and not dilindungi(p.X, p.Z)
			end)
		end
	end)
end

return Destruction
