-- Danau Cermin: jembatan kayu tua, pulau reruntuhan, teratai, alang-alang, dan kunang-kunang.
-- Permukaan airnya sendiri dibuat TerrainGen dari WorldLayout.lake.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local RuinKit = require(script.Parent.RuinKit)

local Lake = {}

local AIR = WorldLayout.WATER
local KAYU = Color3.fromRGB(104, 80, 58)
local KAYU_TUA = Color3.fromRGB(82, 68, 54)
local TERATAI = { Color3.fromRGB(74, 124, 62), Color3.fromRGB(92, 142, 70), Color3.fromRGB(62, 108, 66) }
local BUNGA = { Color3.fromRGB(244, 190, 208), Color3.fromRGB(248, 240, 232) }

function Lake.build(parent: Instance)
	local lake = WorldLayout.lake
	local pusat = Vector3.new(lake.x, 0, lake.z)
	local kit = RuinKit.new("DanauCermin", 331)
	local rng = kit.rng
	local function tinggi(p: Vector3): number
		return WorldLayout.heightAt(p.X, p.Z)
	end
	local function hias(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material)
		return kit:block(size, cf, {
			Color = color,
			Material = material,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		})
	end

	-- Jembatan dari tepi yang menghadap titik mulai menuju pulau.
	local keluar = -pusat.Unit
	local tepi, pulau = lake.radius * 1.4, lake.pulau * 0.8
	while tepi > 0 and tinggi(pusat + keluar * tepi) > AIR + 2.5 do
		tepi -= 1
	end
	while pulau < tepi and tinggi(pusat + keluar * pulau) > AIR + 1.5 do
		pulau += 1
	end
	local panjang = tepi + 5 - (pulau - 5)
	local jumlah = math.floor(panjang / 2.2)
	for i = 0, jumlah do
		local t = i / jumlah
		local p = pusat + keluar * (tepi + 5 - panjang * t) + Vector3.new(0, AIR + 2.6, 0)
		local cf = CFrame.lookAlong(p, -keluar)
		local putus = t > 0.52 and t < 0.68
		if not putus then
			if rng:NextNumber() > 0.05 then
				kit:block(
					Vector3.new(9 + rng:NextNumber(-0.6, 0.6), 0.5, 2),
					cf * CFrame.Angles(0, rng:NextNumber(-0.04, 0.04), rng:NextNumber(-0.02, 0.02)),
					{ Color = KAYU:Lerp(KAYU_TUA, rng:NextNumber()), Material = Enum.Material.WoodPlanks }
				)
			end
			if i % 5 == 0 then
				for _, x in { -4.4, 4.4 } do
					local dasar = tinggi((cf * CFrame.new(x, 0, 0)).Position)
					local h = math.max(4, AIR + 6 - dasar)
					kit:block(
						Vector3.new(0.9, h, 0.9),
						cf * CFrame.new(x, 3.4 - h / 2, 0),
						{ Color = KAYU_TUA, Material = Enum.Material.Wood }
					)
				end
			end
		elseif i % 3 == 0 then
			-- Bagian yang putus dilewati lewat batu pijakan.
			local dasar = tinggi(p)
			kit:block(
				Vector3.new(5, AIR + 2 - dasar, 5),
				CFrame.new(p.X, (AIR + 2 + dasar) / 2, p.Z) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0),
				{ Material = Enum.Material.Slate }
			)
		end
	end

	-- Kuil kecil di pulau; pantulannya terlihat dari jembatan.
	local lantai = pusat + Vector3.new(0, lake.tinggiPulau, 0)
	kit:block(
		Vector3.new(24, 1.6, 24),
		CFrame.new(lantai) * CFrame.Angles(0, 0.4, 0),
		{ Material = Enum.Material.Slate }
	)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local p = lantai + Vector3.new(math.cos(a) * 9.5, 0.6, math.sin(a) * 9.5)
		kit:pillar(p, if i == 2 then 6 elseif i == 5 then 9 else 17, 2.4)
	end
	for _, i in { 0, 3, 6 } do
		local a = (i + 0.5) / 8 * math.pi * 2
		local arah = Vector3.new(math.cos(a), 0, math.sin(a))
		kit:block(Vector3.new(9, 2, 3), CFrame.lookAlong(lantai + arah * 8.9 + Vector3.new(0, 20, 0), arah))
	end
	local kristal = kit:block(
		Vector3.new(1.8, 4, 1.8),
		CFrame.new(lantai + Vector3.new(0, 7, 0)) * CFrame.Angles(0.3, 0.6, 0.2),
		{ Material = Enum.Material.Neon, Color = Color3.fromRGB(46, 128, 124), CanCollide = false }
	)
	local cahaya = Instance.new("PointLight")
	cahaya.Color, cahaya.Range, cahaya.Brightness = Color3.fromRGB(128, 226, 214), 26, 0.9
	cahaya.Parent = kristal
	kit:block(Vector3.new(5, 3, 5), CFrame.new(lantai + Vector3.new(0, 2, 0)))

	-- Pilar tenggelam di perairan sekitar pulau.
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + 0.7
		local p = pusat + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(54, 74)
		local dasar = tinggi(p)
		if dasar < AIR - 2 then
			local h = AIR - dasar + rng:NextNumber(2, 11)
			kit:block(
				Vector3.new(4, h, 4),
				CFrame.new(p.X, dasar + h / 2 - 1, p.Z)
					* CFrame.Angles(
						rng:NextNumber(-0.16, 0.16),
						rng:NextNumber(0, 6),
						rng:NextNumber(-0.16, 0.16)
					)
			)
		end
	end

	-- Perahu kayu di samping jembatan.
	local samping = Vector3.new(-keluar.Z, 0, keluar.X)
	local perahu =
		CFrame.lookAlong(pusat + keluar * (tepi - 14) + samping * 13 + Vector3.new(0, AIR, 0), keluar)
	kit:block(Vector3.new(4, 0.5, 10), perahu, { Material = Enum.Material.WoodPlanks, Color = KAYU })
	for _, x in { -2.1, 2.1 } do
		kit:block(
			Vector3.new(0.4, 1.9, 10),
			perahu * CFrame.new(x, 0.8, 0),
			{ Material = Enum.Material.Wood, Color = KAYU_TUA }
		)
	end
	for _, z in { -5, 5 } do
		kit:block(
			Vector3.new(4.6, 2.3, 0.4),
			perahu * CFrame.new(0, 1, z),
			{ Material = Enum.Material.Wood, Color = KAYU_TUA }
		)
	end
	kit:block(
		Vector3.new(4, 0.3, 1.4),
		perahu * CFrame.new(0, 1.2, 1),
		{ Material = Enum.Material.Wood, Color = KAYU }
	)

	-- Teratai mengelompok di air dangkal; alang-alang dan batu di garis pantai.
	local teratai, alang = 0, 0
	for _ = 1, 1400 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(lake.pulau, lake.radius * 1.35)
		local p = pusat + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local dekatJembatan = math.abs((p - pusat):Dot(samping)) < 8 and (p - pusat):Dot(keluar) > 0
		if dekatJembatan then
			continue
		end
		local h = tinggi(p)
		if teratai < 90 and h < AIR - 1.5 and h > AIR - 13 and math.noise(p.X / 26, p.Z / 26, 2.2) > 0.12 then
			teratai += 1
			local s = rng:NextNumber(1.6, 3.6)
			local cf = CFrame.new(p.X, AIR + 0.15, p.Z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			hias(Vector3.new(s, 0.15, s), cf, TERATAI[rng:NextInteger(1, 3)], Enum.Material.SmoothPlastic)
			if rng:NextNumber() < 0.3 then
				local warna = BUNGA[rng:NextInteger(1, 2)]
				hias(
					Vector3.new(0.9, 0.5, 0.9),
					cf * CFrame.new(0, 0.3, 0),
					warna,
					Enum.Material.SmoothPlastic
				)
				hias(
					Vector3.new(0.5, 0.5, 0.5),
					cf * CFrame.new(0, 0.65, 0) * CFrame.Angles(0, 0.8, 0),
					warna,
					Enum.Material.SmoothPlastic
				)
			end
		elseif alang < 70 and h > AIR - 2 and h < AIR + 1.5 then
			alang += 1
			for _ = 1, 3 do
				local t = rng:NextNumber(4, 7.5)
				local cf = CFrame.new(
					p.X + rng:NextNumber(-1.2, 1.2),
					h + t / 2 - 0.6,
					p.Z + rng:NextNumber(-1.2, 1.2)
				) * CFrame.Angles(rng:NextNumber(-0.14, 0.14), 0, rng:NextNumber(-0.14, 0.14))
				hias(
					Vector3.new(0.25, t, 0.25),
					cf,
					Color3.fromRGB(112, 134, 66),
					Enum.Material.SmoothPlastic
				)
				hias(
					Vector3.new(0.5, 1.3, 0.5),
					cf * CFrame.new(0, t / 2, 0),
					Color3.fromRGB(112, 76, 48),
					Enum.Material.SmoothPlastic
				)
			end
			if alang % 3 == 0 then
				local s = rng:NextNumber(2, 6)
				kit:block(
					Vector3.new(s * 1.4, s, s),
					CFrame.new(p + Vector3.new(rng:NextNumber(3, 6), h, 0))
						* CFrame.Angles(0.2, rng:NextNumber(0, 6), 0.15),
					{ Material = Enum.Material.Slate }
				)
			end
		end
	end

	-- Kunang-kunang melayang di atas air.
	local udara = hias(
		Vector3.new(150, 1, 150),
		CFrame.new(pusat + Vector3.new(0, AIR + 4, 0)),
		KAYU,
		Enum.Material.SmoothPlastic
	)
	udara.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 236, 160))
	e.LightEmission = 1
	e.Rate = 14
	e.Lifetime = NumberRange.new(4, 7)
	e.Speed = NumberRange.new(0.3, 1.2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Parent = udara
	kit.folder.Parent = parent
end

return Lake
