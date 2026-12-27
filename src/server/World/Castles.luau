-- Menyusun potongan RuinKit menjadi lokasi: kastel, benteng, menara, arena, titik mulai.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local RuinKit = require(script.Parent.RuinKit)

local Castles = {}

local MERAH = Color3.fromRGB(128, 38, 40)
local BIRU = Color3.fromRGB(48, 62, 88)

local function pusat(key: string): Vector3
	local s = WorldLayout.sites[key]
	return Vector3.new(s.x, s.tinggi, s.z)
end

local function kastelUtama(parent: Instance)
	local kit = RuinKit.new("KastelAldervane", 41)
	local c = pusat("KastelUtama")
	local function at(x: number, z: number, y: number?): Vector3
		return c + Vector3.new(x, y or 0, z)
	end

	-- Tembok luar. Gerbang ada di sisi +Z, menghadap titik mulai.
	kit:wall(at(-78, 70), at(-22, 70), 26, 6, 0.25)
	kit:wall(at(22, 70), at(78, 70), 26, 6, 0.7)
	kit:wall(at(78, 70), at(78, -70), 26, 6, 0.55)
	kit:wall(at(78, -70), at(-78, -70), 26, 6, 0.2)
	kit:wall(at(-78, -70), at(-78, 70), 26, 6, 0.85)

	kit:tower(at(-78, 70), 13, 46, { roof = BIRU })
	kit:tower(at(78, 70), 13, 44, { broken = 0.8, breakAngle = 0.6 })
	kit:tower(at(78, -70), 14, 62, { stairs = true, doorAngle = math.pi * 0.75 })
	kit:tower(at(-78, -70), 13, 48, { broken = 0.55, breakAngle = 3.4 })

	-- Gerbang.
	kit:tower(at(-17, 70), 8, 38, { roof = BIRU })
	kit:tower(at(17, 70), 8, 38, { broken = 0.35, breakAngle = 0 })
	kit:arch(CFrame.new(at(0, 70)), 17, 21)
	kit:block(Vector3.new(20, 7, 5), CFrame.new(at(0, 70, 26)))
	for x = -6, 6, 3 do
		kit:block(
			Vector3.new(0.7, 7, 0.7),
			CFrame.new(at(x, 70, 19)),
			{ Material = Enum.Material.CorrodedMetal, Color = Color3.fromRGB(72, 62, 54) }
		)
	end
	kit:banner(CFrame.new(at(-17, 79.8, 30)), MERAH, 14)
	kit:banner(CFrame.new(at(17, 79.8, 22)), MERAH, 11)

	-- Balai utama tanpa atap.
	kit:wall(at(-30, -8), at(-7, -8), 40, 5, 0.3)
	kit:wall(at(7, -8), at(30, -8), 40, 5, 0.5)
	kit:wall(at(30, -8), at(30, -54), 40, 5, 0.6)
	kit:wall(at(30, -54), at(-30, -54), 40, 5, 0.15)
	kit:wall(at(-30, -54), at(-30, -8), 40, 5, 0.4)
	kit:arch(CFrame.new(at(0, -8)), 14, 20)
	kit:block(Vector3.new(58, 1, 44), CFrame.new(at(0, -31, 0.2)), { Material = Enum.Material.Slate })
	for z = -18, -42, -12 do
		kit:pillar(at(-17, z), 24)
		kit:pillar(at(17, z), if z == -30 then 9 else 24)
	end

	-- Singgasana.
	for i = 0, 2 do
		kit:block(
			Vector3.new(20 - i * 4, 1.2, 12 - i * 2.5),
			CFrame.new(at(0, -46, 1.2 + i * 1.2)),
			{ Material = Enum.Material.Marble, Color = Color3.fromRGB(168, 160, 144) }
		)
	end
	kit:block(Vector3.new(5, 2.4, 4), CFrame.new(at(0, -46.5, 5.4)))
	kit:block(Vector3.new(5, 10, 1.4), CFrame.new(at(0, -48.6, 9)))
	kit:banner(CFrame.new(at(-12, -51.2, 27)), MERAH, 17)
	kit:banner(CFrame.new(at(12, -51.2, 27)), MERAH, 17)
	kit:torch(at(-9, -40, 0.5), true)
	kit:torch(at(9, -40, 0.5), true)

	-- Lorong lengkung yang runtuh di halaman.
	for i = 0, 4 do
		kit:arch(
			CFrame.new(at(-54, 45 - i * 20)) * CFrame.Angles(0, math.pi / 2, 0),
			15,
			17,
			if i % 2 == 0 then 1 else 0.45
		)
	end
	kit:torch(at(-13, 84))
	kit:torch(at(13, 84))
	kit:rubble(at(55, 45), 22, 34)
	kit:rubble(at(-88, 0), 20, 26)
	kit:rubble(at(24, 0), 12, 14)
	kit.folder.Parent = parent
end

local function bentengLumut(parent: Instance)
	local kit = RuinKit.new("BentengLumut", 77)
	local c = pusat("BentengLumut")
	local function at(x: number, z: number): Vector3
		return c + Vector3.new(x, 0, z)
	end
	kit:wall(at(-48, -42), at(48, -42), 22, 5, 0.75)
	kit:wall(at(48, -42), at(48, -12), 22, 5, 0.6)
	kit:wall(at(48, 12), at(48, 42), 22, 5, 0.9)
	kit:wall(at(48, 42), at(-48, 42), 22, 5, 0.5)
	kit:wall(at(-48, 42), at(-48, -42), 22, 5, 0.8)
	kit:tower(at(-48, -42), 11, 40, { broken = 0.7, breakAngle = 0.9 })
	kit:tower(at(-48, 42), 12, 48, { stairs = true, doorAngle = -math.pi / 4 })
	kit:tower(at(48, -42), 10, 30, { broken = 0.85, breakAngle = 5 })
	kit:tower(at(48, 42), 10, 34, { broken = 0.5, breakAngle = 2 })
	kit:arch(CFrame.new(at(48, 0)) * CFrame.Angles(0, math.pi / 2, 0), 20, 20, 0.7)
	for x = -24, 24, 16 do
		kit:pillar(at(x, -16), if x == 8 then 6 else 16)
		kit:pillar(at(x, 16), if x == -8 then 8 else 16)
	end
	kit:rubble(at(30, 28), 18, 24)
	kit:rubble(at(-10, 0), 26, 22)
	kit:torch(at(56, -14))
	kit:torch(at(56, 14))
	kit.folder.Parent = parent
end

local function menaraRetak(parent: Instance)
	local kit = RuinKit.new("MenaraRetak", 113)
	local c = pusat("MenaraRetak")
	kit:tower(c, 17, 96, { stairs = true, doorAngle = math.pi })
	for i = 0, 5 do
		local a, b = i / 6 * math.pi * 2 + 0.5, (i + 0.8) / 6 * math.pi * 2 + 0.5
		if i ~= 2 then
			kit:wall(
				c + Vector3.new(math.cos(a), 0, math.sin(a)) * 42,
				c + Vector3.new(math.cos(b), 0, math.sin(b)) * 42,
				13,
				4,
				0.8
			)
		end
	end
	kit:rubble(c + Vector3.new(10, 0, 28), 12, 20)
	kit:torch(c + Vector3.new(-23, 0, -8))
	kit:torch(c + Vector3.new(-23, 0, 8))
	kit.folder.Parent = parent
end

local function arena(parent: Instance)
	local kit = RuinKit.new("ArenaRuntuh", 151)
	local c = pusat("Arena")
	local n, r = 18, 62
	kit:block(
		Vector3.new(1, 100, 100),
		CFrame.new(c + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		{
			Shape = Enum.PartType.Cylinder,
			Material = Enum.Material.Sand,
			Color = Color3.fromRGB(176, 156, 114),
		}
	)
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi * 2
		local keluar = Vector3.new(math.cos(a), 0, math.sin(a))
		-- Sisi yang menghadap titik mulai dibiarkan terbuka sebagai pintu masuk.
		if keluar.Z > -0.92 then
			local utuh = if i % 5 == 2 then 0.4 else 1
			kit:arch(CFrame.lookAlong(c + keluar * r, keluar), 17, 19, utuh)
			if i % 5 ~= 2 and i % 4 ~= 3 then
				kit:block(
					Vector3.new(21, 4, 4),
					CFrame.lookAlong(c + keluar * r + Vector3.new(0, 22.5, 0), keluar)
				)
			end
			for baris = 0, 2 do
				kit:block(
					Vector3.new(20 + baris * 1.8, 3, 4),
					CFrame.lookAlong(
						c + keluar * (r - 9 + baris * 3.6) + Vector3.new(0, baris * 1.8 - 0.4, 0),
						keluar
					)
				)
			end
		end
	end
	kit:rubble(c + Vector3.new(48, 0, 30), 14, 18)
	kit:torch(c + Vector3.new(-16, 0, -56))
	kit:torch(c + Vector3.new(16, 0, -56))
	kit.folder.Parent = parent
end

local function papanPetunjuk(kit: any, cf: CFrame)
	for _, x in { -6.5, 6.5 } do
		kit:block(
			Vector3.new(1, 11, 1),
			cf * CFrame.new(x, 2.5, 0),
			{ Material = Enum.Material.Wood, Color = Color3.fromRGB(84, 60, 40) }
		)
	end
	local papan = kit:block(
		Vector3.new(14, 7, 0.8),
		cf * CFrame.new(0, 5, 0),
		{ Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(112, 82, 54) }
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.6
	gui.Parent = papan
	local teks = Instance.new("TextLabel")
	teks.Size = UDim2.fromScale(0.92, 0.88)
	teks.Position = UDim2.fromScale(0.04, 0.06)
	teks.BackgroundTransparency = 1
	teks.Font = Enum.Font.Merriweather
	teks.TextScaled = true
	teks.TextColor3 = Color3.fromRGB(250, 236, 204)
	teks.Text = "G: buka grimoire\nF: ketik mantranya"
	teks.Parent = gui
end

local function titikMulai(parent: Instance)
	local kit = RuinKit.new("LingkaranPenyihir", 9)
	local c = pusat("Mulai")
	kit:block(
		Vector3.new(1.4, 56, 56),
		CFrame.new(c) * CFrame.Angles(0, 0, math.pi / 2),
		{ Shape = Enum.PartType.Cylinder, Material = Enum.Material.Slate }
	)
	for i = 0, 9 do
		local a = (i + 0.5) / 10 * math.pi * 2
		local keluar = Vector3.new(math.cos(a), 0, math.sin(a))
		local h = kit.rng:NextNumber(12, 18)
		local cf = CFrame.lookAlong(c + keluar * 36, keluar)
			* CFrame.Angles(kit.rng:NextNumber(-0.07, 0.07), 0, 0)
		kit:block(
			Vector3.new(5, h + 4, 3),
			cf * CFrame.new(0, h / 2 - 2, 0),
			{ Material = Enum.Material.Slate }
		)
		-- Rune menyala di sisi dalam.
		for j = 0, 2 do
			kit:block(
				Vector3.new(if j == 1 then 1.8 else 0.5, if j == 1 then 0.4 else 1.4, 0.2),
				cf * CFrame.new((j - 1) * 0.5, 6 + j * 1.2, 1.55),
				{
					Material = Enum.Material.Neon,
					Color = Color3.fromRGB(116, 214, 190),
					CanCollide = false,
				}
			)
		end
	end
	-- Papan menghadap titik muncul pemain (sisi depan part = -Z).
	papanPetunjuk(kit, CFrame.lookAlong(c + Vector3.new(0, 0, -22), Vector3.zAxis))

	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local spawnPad = Instance.new("SpawnLocation")
		spawnPad.Anchored = true
		spawnPad.Size = Vector3.new(6, 0.4, 6)
		spawnPad.CFrame = CFrame.new(c + Vector3.new(math.cos(a) * 11, 0.75, math.sin(a) * 11))
		spawnPad.Material = Enum.Material.Slate
		spawnPad.Color = Color3.fromRGB(104, 118, 108)
		spawnPad.TopSurface = Enum.SurfaceType.Smooth
		spawnPad.Duration = 3
		spawnPad.Neutral = true
		spawnPad.Parent = kit.folder
	end
	kit.folder.Parent = parent
end

-- Reruntuhan kecil yang tersebar di bukit.
local function reruntuhanKecil(parent: Instance)
	local kit = RuinKit.new("ReruntuhanKecil", 203)
	local rng = kit.rng
	local dibuat = 0
	for _ = 1, 300 do
		if dibuat >= 14 then
			break
		end
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(150, 600)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = WorldLayout.heightAt(x, z)
		local curam = math.abs(WorldLayout.heightAt(x + 10, z) - h)
			+ math.abs(WorldLayout.heightAt(x, z + 10) - h)
		if
			h > 12
			and curam < 5
			and not WorldLayout.siteAt(x, z, 60)
			and WorldLayout.pathDistance(x, z) > 14
		then
			dibuat += 1
			local p = Vector3.new(x, h - 0.5, z)
			local putar = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			if dibuat % 3 == 0 then
				kit:arch(putar, 14, 17, 0.6)
			elseif dibuat % 3 == 1 then
				kit:wall(p, (putar * CFrame.new(0, 0, -24)).Position, 14, 4, 0.9)
			else
				for i = -1, 1 do
					kit:pillar((putar * CFrame.new(i * 9, 0, 0)).Position, rng:NextNumber(5, 15))
				end
			end
			kit:rubble(p, 9, 8)
		end
	end
	kit.folder.Parent = parent
end

function Castles.build(parent: Instance)
	for _, bangun in { titikMulai, kastelUtama, bentengLumut, menaraRetak, arena, reruntuhanKecil } do
		bangun(parent)
		task.wait()
	end
end

return Castles
