-- Pohon kotak, batu, dan bunga.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)

local Nature = {}

local DAUN = {
	Color3.fromRGB(78, 122, 52),
	Color3.fromRGB(94, 138, 58),
	Color3.fromRGB(66, 108, 54),
	Color3.fromRGB(116, 146, 60),
}
local PINUS = Color3.fromRGB(50, 88, 58)
local BUNGA = {
	Color3.fromRGB(240, 226, 150),
	Color3.fromRGB(222, 132, 122),
	Color3.fromRGB(236, 236, 226),
	Color3.fromRGB(150, 140, 214),
}

local function part(
	parent: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean
)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
	-- Daun tidak menahan pemain, sihir, maupun bidikan.
	p.CanCollide, p.CanQuery, p.CanTouch = solid, solid, false
	-- Bagian kecil tanpa bayangan: hampir tak terlihat, tetapi mahal di HP.
	p.CastShadow = math.max(size.X, size.Y, size.Z) > 5
	p.Parent = parent
end

local function pohonRindang(parent: Instance, cf: CFrame, s: number, rng: Random)
	local warna = DAUN[rng:NextInteger(1, #DAUN)]
	local t = 11 * s
	part(
		parent,
		Vector3.new(2 * s, t + 3, 2 * s),
		cf * CFrame.new(0, t / 2 - 1.5, 0),
		Color3.fromRGB(98, 74, 52),
		Enum.Material.Wood,
		true
	)
	local function daun(w: number, h: number, x: number, y: number, z: number)
		part(
			parent,
			Vector3.new(w, h, w) * s,
			cf * CFrame.new(x * s, t + y * s, z * s),
			warna:Lerp(Color3.new(1, 1, 0.7), rng:NextNumber(0, 0.1)),
			Enum.Material.LeafyGrass,
			false
		)
	end
	daun(11, 6, 0, 0, 0)
	daun(7.5, 5, 1, 4.6, -0.6)
	daun(6, 4.4, -4.6, 1.2, 3)
	daun(5.4, 4, 4.4, -1.4, 3.6)
end

local function pohonPinus(parent: Instance, cf: CFrame, s: number, rng: Random)
	part(
		parent,
		Vector3.new(1.7 * s, 10 * s, 1.7 * s),
		cf * CFrame.new(0, 3 * s, 0),
		Color3.fromRGB(82, 62, 46),
		Enum.Material.Wood,
		true
	)
	local warna = PINUS:Lerp(DAUN[1], rng:NextNumber(0, 0.4))
	for i = 0, 4 do
		local w = (10.5 - i * 2.1) * s
		part(
			parent,
			Vector3.new(w, 3.6 * s, w),
			cf * CFrame.new(0, (7 + i * 3.4) * s, 0) * CFrame.Angles(0, i * 0.35, 0),
			warna:Lerp(Color3.new(1, 1, 0.8), i * 0.03),
			Enum.Material.LeafyGrass,
			false
		)
	end
end

function Nature.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Alam"
	local rng = Random.new(2024)

	local function titik(maks: number, marginLokasi: number, jarakJalan: number): (Vector3?, number)
		local x, z = rng:NextNumber(-maks, maks), rng:NextNumber(-maks, maks)
		local h = WorldLayout.heightAt(x, z)
		if h < WorldLayout.WATER + 4 or WorldLayout.siteAt(x, z, marginLokasi) then
			return nil, 0
		end
		-- Pulau danau dibiarkan terbuka supaya kuilnya terlihat.
		if
			(x - WorldLayout.lake.x) ^ 2 + (z - WorldLayout.lake.z) ^ 2
			< (WorldLayout.lake.pulau * 2.5) ^ 2
		then
			return nil, 0
		end
		if WorldLayout.pathDistance(x, z) < jarakJalan then
			return nil, 0
		end
		local sx = (WorldLayout.heightAt(x + 4, z) - h) / 4
		local sz = (WorldLayout.heightAt(x, z + 4) - h) / 4
		return Vector3.new(x, h, z), math.sqrt(sx * sx + sz * sz)
	end

	-- Tiap pohon dan rumpun bunga jadi satu Model agar bisa dicabut utuh oleh sihir.
	local function rumpun(): Model
		local m = Instance.new("Model")
		m.Parent = folder
		return m
	end

	local pohon = 0
	for i = 1, 6000 do
		if pohon >= 460 then
			break
		end
		local p, curam = titik(880, 12, 13)
		-- Noise membuat pohon berkelompok menjadi hutan kecil, sisanya padang terbuka.
		if p and curam < 0.95 and math.noise(p.X / 130, p.Z / 130, 9.1) > rng:NextNumber(-0.15, 0.4) then
			pohon += 1
			local cf = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			local s = rng:NextNumber(0.85, 1.6)
			if p.Y > 75 or rng:NextNumber() < 0.3 then
				pohonPinus(rumpun(), cf, s, rng)
			else
				pohonRindang(rumpun(), cf, s, rng)
			end
		end
		if i % 150 == 0 then
			task.wait()
		end
	end

	for _ = 1, 170 do
		local p = titik(880, 5, 9)
		if p then
			local s = rng:NextNumber(2, 8)
			part(
				folder,
				Vector3.new(s * 1.3, s, s),
				CFrame.new(p)
					* CFrame.Angles(
						rng:NextNumber(-0.4, 0.4),
						rng:NextNumber(0, 6),
						rng:NextNumber(-0.4, 0.4)
					),
				Color3.fromRGB(118, 120, 108),
				Enum.Material.Slate,
				true
			)
		end
	end

	for _ = 1, 80 do
		local p, curam = titik(520, -20, 8)
		if p and curam < 0.4 then
			local m = rumpun()
			local warna = BUNGA[rng:NextInteger(1, #BUNGA)]
			for _ = 1, 4 do
				local x, z = p.X + rng:NextNumber(-6, 6), p.Z + rng:NextNumber(-6, 6)
				local cf = CFrame.new(x, WorldLayout.heightAt(x, z), z)
				part(
					m,
					Vector3.new(0.2, 2.4, 0.2),
					cf * CFrame.new(0, 0.8, 0),
					DAUN[1],
					Enum.Material.SmoothPlastic,
					false
				)
				part(
					m,
					Vector3.new(0.8, 0.5, 0.8),
					cf * CFrame.new(0, 2.1, 0),
					warna,
					Enum.Material.SmoothPlastic,
					false
				)
			end
		end
	end
	folder.Parent = parent
end

return Nature
