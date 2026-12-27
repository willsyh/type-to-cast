-- Potongan bangunan kuno: dinding, menara, lengkungan, pilar, puing.
-- Semua berbentuk kotak. Jika ReplicatedStorage.AsetBlender berisi MeshPart bernama
-- "BlokBata" atau "BlokPilar", potongan batu otomatis memakai mesh itu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RuinKit = {}
RuinKit.__index = RuinKit

local BATU = {
	Color3.fromRGB(134, 129, 118),
	Color3.fromRGB(121, 118, 110),
	Color3.fromRGB(146, 139, 124),
	Color3.fromRGB(112, 112, 106),
}
local LUMUT = Color3.fromRGB(92, 112, 64)
local KAYU = Color3.fromRGB(92, 66, 44)
local GELAP = Color3.fromRGB(28, 27, 30)

function RuinKit.new(name: string, seed: number)
	local folder = Instance.new("Folder")
	folder.Name = name
	return setmetatable({ folder = folder, rng = Random.new(seed), seed = seed }, RuinKit)
end

function RuinKit:block(size: Vector3, cf: CFrame, props: { [string]: any }?): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.Cobblestone
	part.Color = BATU[self.rng:NextInteger(1, #BATU)]
	part.Size = size
	part.CFrame = cf
	if props then
		for key, value in props do
			(part :: any)[key] = value
		end
	end
	if math.max(size.X, size.Y, size.Z) < 4 or part.CanCollide == false then
		part.CastShadow = false
	end
	part.Parent = self.folder
	return part
end

-- Balok batu struktural: memakai mesh Blender jika tersedia.
function RuinKit:stone(size: Vector3, cf: CFrame, meshName: string?): BasePart
	local aset = ReplicatedStorage:FindFirstChild("AsetBlender")
	local sumber = aset and aset:FindFirstChild(meshName or "BlokBata", true)
	if sumber and sumber:IsA("MeshPart") then
		local part = sumber:Clone()
		part.Anchored = true
		part.Size = size
		part.CFrame = cf
		part.Material = Enum.Material.Slate
		part.Color = BATU[self.rng:NextInteger(1, #BATU)]
		part.Parent = self.folder
		return part
	end
	return self:block(size, cf)
end

local function decor(props: { [string]: any }?): { [string]: any }
	local hasil: { [string]: any } = { CanCollide = false, CanQuery = false, CanTouch = false }
	for key, value in props or {} do
		hasil[key] = value
	end
	return hasil
end

-- Dinding dari `from` ke `to`. decay 0 = utuh, 1 = hampir rata dengan tanah.
function RuinKit:wall(from: Vector3, to: Vector3, height: number, thickness: number, decay: number)
	local rng: Random = self.rng
	local arah = to - from
	local n = math.max(1, math.round(arah.Magnitude / 7))
	local panjang = arah.Magnitude / n
	local offset = rng:NextNumber(0, 100)

	for i = 1, n do
		local dasar = CFrame.lookAlong(from + arah * ((i - 0.5) / n), arah.Unit)
		local rusak = math.clamp(math.noise(i * 0.31, offset, self.seed) * 1.5 + 0.55, 0, 1)
		local h = math.max(3, height * (1 - decay * rusak))
		local utuh = h > height * 0.9
		local tebal = thickness + rng:NextNumber(-0.25, 0.25)

		-- Fondasi masuk 4 stud ke tanah.
		self:block(
			Vector3.new(thickness + 1.4, 6.5, panjang),
			dasar * CFrame.new(0, -0.75, 0),
			{ Material = Enum.Material.Slate, Color = LUMUT:Lerp(BATU[1], rng:NextNumber(0.35, 0.8)) }
		)

		local y = 2.5
		while y < h do
			local tinggi = math.min(8, h - y)
			if tinggi < 0.6 then
				break
			end
			self:stone(Vector3.new(tebal, tinggi, panjang), dasar * CFrame.new(0, y + tinggi / 2, 0))
			y += tinggi
		end

		if utuh then
			self:block(Vector3.new(tebal + 1.2, 1.2, panjang), dasar * CFrame.new(0, y + 0.6, 0))
			if i % 2 == 0 then
				for _, sisi in { -1, 1 } do
					self:block(
						Vector3.new(1.4, 3, panjang * 0.8),
						dasar * CFrame.new(sisi * (tebal / 2 - 0.1), y + 2.7, 0)
					)
				end
			end
			if i % 3 == 0 and height > 18 then
				self:block(
					Vector3.new(tebal + 0.1, 5, 0.9),
					dasar * CFrame.new(0, height * 0.55, 0),
					decor({ Color = GELAP, Material = Enum.Material.SmoothPlastic })
				)
			end
		else
			-- Bata miring di puncak yang patah.
			local s = rng:NextNumber(1.6, 3)
			self:block(
				Vector3.new(tebal * 0.8, s, s * 1.3),
				dasar
					* CFrame.new(0, y + s * 0.3, rng:NextNumber(-1.5, 1.5))
					* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.4, 0.4), 0)
			)
			if rng:NextNumber() < 0.6 then
				self:block(
					Vector3.new(tebal + 0.3, 0.5, panjang * 0.7),
					dasar * CFrame.new(0, y + 0.1, 0),
					decor({ Color = LUMUT, Material = Enum.Material.Grass })
				)
			end
		end

		-- Tanaman rambat.
		if rng:NextNumber() < 0.28 then
			local sisi = if rng:NextNumber() < 0.5 then -1 else 1
			local tinggiDaun = h * rng:NextNumber(0.35, 0.85)
			self:block(
				Vector3.new(0.5, tinggiDaun, panjang * rng:NextNumber(0.4, 0.8)),
				dasar * CFrame.new(sisi * (thickness / 2 + 0.3), tinggiDaun / 2 + 1, 0),
				decor({ Color = Color3.fromRGB(70, 104, 48), Material = Enum.Material.LeafyGrass })
			)
		end
	end
end

type TowerOpts = {
	broken: number?, -- 0 utuh, 1 satu sisi runtuh sampai bawah
	breakAngle: number?,
	doorAngle: number?,
	roof: Color3?,
	stairs: boolean?,
}

-- Menara persegi delapan dari balok lurus.
function RuinKit:tower(center: Vector3, radius: number, height: number, opts: TowerOpts)
	local rng: Random = self.rng
	local n = if opts.stairs then 16 else 12
	local lebar = 2 * radius * math.tan(math.pi / n) + 0.35
	local broken = opts.broken or 0
	local TINGGI_LAPIS = 8

	local function sisi(i: number): (CFrame, number)
		local a = (i - 1) / n * math.pi * 2
		local keluar = Vector3.new(math.cos(a), 0, math.sin(a))
		return CFrame.lookAlong(center + keluar * radius, keluar), a
	end

	for i = 1, n do
		local cf, a = sisi(i)
		local batas = height
		if broken > 0 then
			local dekat = 0.5 + 0.5 * math.cos(a - (opts.breakAngle or 0))
			batas = math.max(5, height * (1 - broken * dekat) + rng:NextNumber(-4, 4))
			batas = math.min(batas, height)
		end
		local pintu = false
		if opts.doorAngle then
			pintu = math.cos(a - opts.doorAngle) > math.cos(math.pi / n * 1.2)
		end

		self:block(
			Vector3.new(lebar + 0.5, 6, 4),
			cf * CFrame.new(0, if pintu then -3 else -1, 0),
			{ Material = Enum.Material.Slate, Color = LUMUT:Lerp(BATU[2], 0.55) }
		)

		local y = if pintu then 12 else 2
		while y < batas do
			local t = math.min(TINGGI_LAPIS, batas - y)
			if t < 0.6 then
				break
			end
			-- Diputar 90 derajat: sumbu Z balok selalu sejajar panjang dinding.
			self:stone(
				Vector3.new(3, t, lebar),
				cf * CFrame.new(0, y + t / 2, 0) * CFrame.Angles(0, math.pi / 2, 0)
			)
			y += t
		end

		if batas >= height - 0.5 then
			self:block(Vector3.new(lebar + 0.6, 1.5, 4.4), cf * CFrame.new(0, height + 0.75, 0))
			if not opts.roof and i % 2 == 0 then
				self:block(Vector3.new(lebar * 0.85, 3.2, 1.6), cf * CFrame.new(0, height + 3, -1))
			end
		end
		if i % 3 == 0 and batas > 26 then
			self:block(
				Vector3.new(1, 5, 3.15),
				cf * CFrame.new(0, 20, 0),
				decor({ Color = GELAP, Material = Enum.Material.SmoothPlastic })
			)
		end
	end

	self:block(
		Vector3.new(1, radius * 2, radius * 2),
		CFrame.new(center + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		{ Shape = Enum.PartType.Cylinder, Material = Enum.Material.Slate }
	)

	if opts.stairs then
		local naik = 1.8
		local jumlah = math.floor(height / naik)
		local mulai = opts.doorAngle and math.round(opts.doorAngle / (math.pi * 2) * n) + 3 or 0
		local lengan = radius - 2.5
		for s = 1, jumlah do
			local a = (s + mulai) / n * math.pi * 2
			local keluar = Vector3.new(math.cos(a), 0, math.sin(a))
			self:block(
				Vector3.new(2 * lengan * math.tan(math.pi / n) + 1.2, 1, lengan - 1.5),
				CFrame.lookAlong(
					center + keluar * (lengan / 2 + 1.5) + Vector3.new(0, s * naik - 0.4, 0),
					keluar
				),
				{ Material = Enum.Material.Slate }
			)
		end
		self:block(
			Vector3.new(3, height, 3),
			CFrame.new(center + Vector3.new(0, height / 2, 0)),
			{ Material = Enum.Material.Slate }
		)
		-- Lantai atas; bagian di atas anak tangga terakhir dibiarkan terbuka.
		for k = 0, n - 7 do
			local a = (jumlah + mulai + 1 + k) / n * math.pi * 2
			local keluar = Vector3.new(math.cos(a), 0, math.sin(a))
			self:block(
				Vector3.new(lebar, 1, lengan),
				CFrame.lookAlong(center + keluar * (radius / 2 + 1) + Vector3.new(0, height - 0.4, 0), keluar),
				{ Material = Enum.Material.WoodPlanks, Color = KAYU }
			)
		end
	end

	-- Atap bertingkat dari kotak.
	if opts.roof then
		local lapis = 7
		for l = 0, lapis - 1 do
			local w = (radius * 2 + 5) * (1 - l / lapis)
			self:block(
				Vector3.new(w, 3.4, w),
				CFrame.new(center + Vector3.new(0, height + 3.1 + l * 3.4, 0)),
				{ Material = Enum.Material.RoofShingles, Color = opts.roof }
			)
		end
	end
end

function RuinKit:pillar(pos: Vector3, height: number, width: number?)
	local w = width or 3
	self:block(Vector3.new(w + 1.6, 5, w + 1.6), CFrame.new(pos - Vector3.new(0, 1, 0)))
	self:stone(
		Vector3.new(w, height - 1.5, w),
		CFrame.new(pos + Vector3.new(0, 1.5 + (height - 1.5) / 2, 0)),
		"BlokPilar"
	)
	self:block(Vector3.new(w + 1.2, 1.4, w + 1.2), CFrame.new(pos + Vector3.new(0, height + 0.7, 0)))
end

-- Lengkungan; cf di tengah lantai, menghadap sepanjang -Z. `utuh` 0..1 = bagian yang tersisa.
function RuinKit:arch(cf: CFrame, width: number, height: number, utuh: number?)
	local r = width / 2
	local kaki = height - r
	for _, sisi in { -1, 1 } do
		self:stone(Vector3.new(3, kaki + 4, 3.4), cf * CFrame.new(sisi * r, (kaki - 4) / 2, 0), "BlokPilar")
	end
	local n = 9
	for i = 0, n - 1 do
		if (i + 1) / n <= (utuh or 1) then
			local a = (i + 0.5) / n * math.pi
			self:block(
				Vector3.new(3, r * math.pi / n + 0.7, 3.2),
				cf * CFrame.new(math.cos(a) * r, kaki + math.sin(a) * r, 0) * CFrame.Angles(0, 0, a)
			)
		end
	end
end

function RuinKit:rubble(center: Vector3, radius: number, count: number)
	local rng: Random = self.rng
	for _ = 1, count do
		local a, d = rng:NextNumber(0, math.pi * 2), radius * math.sqrt(rng:NextNumber())
		local s = rng:NextNumber(1, 3.6)
		self:block(
			Vector3.new(s * rng:NextNumber(0.8, 1.6), s, s),
			CFrame.new(center + Vector3.new(math.cos(a) * d, s * 0.2, math.sin(a) * d))
				* CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5))
		)
	end
end

function RuinKit:banner(cf: CFrame, color: Color3, height: number)
	self:block(
		Vector3.new(5.5, 0.4, 0.4),
		cf * CFrame.new(0, 0.2, 0),
		decor({ Material = Enum.Material.Wood, Color = KAYU })
	)
	-- Tiga helai dengan panjang berbeda supaya terlihat robek.
	for i, panjang in { 1, 0.78, 0.92 } do
		self:block(
			Vector3.new(1.55, height * panjang, 0.15),
			cf * CFrame.new((i - 2) * 1.55, -height * panjang / 2, 0),
			decor({ Material = Enum.Material.Fabric, Color = color })
		)
	end
end

function RuinKit:torch(pos: Vector3, shadows: boolean?)
	self:block(Vector3.new(0.7, 7, 0.7), CFrame.new(pos + Vector3.new(0, 2, 0)), {
		Material = Enum.Material.Wood,
		Color = KAYU,
	})
	local api = self:block(
		Vector3.new(1, 1, 1),
		CFrame.new(pos + Vector3.new(0, 6, 0)),
		decor({ Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 150, 60) })
	)
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 3, 6
	fire.Parent = api
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 164, 92)
	light.Range, light.Brightness = 26, 1.6
	light.Shadows = shadows == true
	light.Parent = api
end

return RuinKit
