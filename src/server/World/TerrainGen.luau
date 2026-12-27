-- Mengubah WorldLayout menjadi Terrain Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)

local TerrainGen = {}

local VOXEL = 4
local CHUNK = 32 -- voxel per sisi
-- Roblox menampilkan permukaan setengah voxel di atas nilai occupancy (diukur di Studio).
local NAIK = VOXEL / 2
local DASAR = -32
-- Belum ada karakter saat dunia dibangun, jadi satu frame boleh lama.
local JATAH_FRAME = 0.12

local function pickMaterial(x: number, z: number, h: number, slope: number): Enum.Material
	if h < WorldLayout.WATER + 2.5 then
		return Enum.Material.Sand
	end
	if slope > 1.15 then
		return Enum.Material.Rock
	end
	if slope < 0.8 and WorldLayout.pathDistance(x, z) < 6 then
		return Enum.Material.Ground
	end
	if math.noise(x / 60, z / 60, 5.5) > 0.12 then
		return Enum.Material.LeafyGrass
	end
	return Enum.Material.Grass
end

function TerrainGen.build()
	local terrain = workspace.Terrain
	terrain:Clear()
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(104, 134, 72))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(88, 116, 62))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(128, 104, 74))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(112, 116, 104))
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(158, 146, 108))

	local half = WorldLayout.HALF
	local perSisi = half * 2 / VOXEL
	local mulai = os.clock()
	local function istirahat()
		if os.clock() - mulai > JATAH_FRAME then
			task.wait()
			mulai = os.clock()
		end
	end

	-- Satu kolom ekstra di tiap sisi supaya kemiringan di tepi chunk tetap benar.
	local heights = {}
	for ix = 0, perSisi + 1 do
		local kolom = table.create(perSisi + 2, 0)
		local x = -half + (ix - 0.5) * VOXEL
		for iz = 0, perSisi + 1 do
			kolom[iz + 1] = WorldLayout.heightAt(x, -half + (iz - 0.5) * VOXEL) - NAIK
		end
		heights[ix + 1] = kolom
		istirahat()
	end

	local AIR, WATER = Enum.Material.Air, Enum.Material.Water
	for cx = 0, perSisi - 1, CHUNK do
		for cz = 0, perSisi - 1, CHUNK do
			local lo, hi = math.huge, -math.huge
			for ix = cx, cx + CHUNK + 1 do
				for iz = cz, cz + CHUNK + 1 do
					local h = heights[ix + 1][iz + 1]
					lo, hi = math.min(lo, h), math.max(hi, h)
				end
			end
			local minY = math.floor((lo - 20) / VOXEL) * VOXEL
			local maxY = math.ceil((math.max(hi, WorldLayout.WATER) + 12) / VOXEL) * VOXEL
			local ny = (maxY - minY) / VOXEL

			local mats, occs = table.create(CHUNK), table.create(CHUNK)
			for i = 1, CHUNK do
				mats[i], occs[i] = table.create(ny), table.create(ny)
				for j = 1, ny do
					mats[i][j], occs[i][j] = table.create(CHUNK, AIR), table.create(CHUNK, 0)
				end
			end

			for i = 1, CHUNK do
				local ix = cx + i + 1
				for k = 1, CHUNK do
					local iz = cz + k + 1
					local h = heights[ix][iz]
					local dx = heights[math.min(ix + 1, perSisi + 2)][iz] - heights[ix - 1][iz]
					local dz = heights[ix][math.min(iz + 1, perSisi + 2)] - heights[ix][iz - 1]
					local slope = math.sqrt(dx * dx + dz * dz) / (2 * VOXEL)
					local x = -half + (cx + i - 0.5) * VOXEL
					local z = -half + (cz + k - 0.5) * VOXEL
					local surface = pickMaterial(x, z, h, slope)
					local tebal = VOXEL * math.max(1, slope)

					for j = 1, ny do
						local tengah = minY + (j - 0.5) * VOXEL
						local occ = math.clamp(0.5 + (h - tengah) / tebal, 0, 1)
						if occ > 0 then
							mats[i][j][k], occs[i][j][k] = surface, occ
						elseif tengah < WorldLayout.WATER then
							mats[i][j][k], occs[i][j][k] = WATER, 1
						end
					end
				end
				istirahat()
			end

			local x0, z0 = -half + cx * VOXEL, -half + cz * VOXEL
			local region = Region3.new(
				Vector3.new(x0, minY, z0),
				Vector3.new(x0 + CHUNK * VOXEL, maxY, z0 + CHUNK * VOXEL)
			)
			terrain:WriteVoxels(region, VOXEL, mats, occs)
			-- Isi bagian dalam gunung sampai dasar, supaya tidak berongga saat dibelah.
			if minY > DASAR then
				terrain:FillBlock(
					CFrame.new(x0 + CHUNK * VOXEL / 2, (minY + DASAR) / 2, z0 + CHUNK * VOXEL / 2),
					Vector3.new(CHUNK * VOXEL, minY - DASAR, CHUNK * VOXEL),
					Enum.Material.Rock
				)
			end
			istirahat()
		end
	end
end

return TerrainGen
