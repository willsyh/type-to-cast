-- Boneka latihan: sasaran yang bisa dihancurkan dan muncul kembali.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)

local Dummies = {}

local DARAH = 100
local MUNCUL_LAGI = 6

local JERAMI = Color3.fromRGB(204, 172, 98)
local KAYU = Color3.fromRGB(96, 70, 46)

local function buat(parent: Instance, x: number, z: number)
	local s = WorldLayout.heightAt(x, z)
	local hadap = CFrame.lookAt(Vector3.new(x, s, z), Vector3.new(0, s, 0))

	local model = Instance.new("Model")
	model.Name = "Boneka"
	local function part(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, hadap * offset, color, material
		p.Parent = model
		return p
	end
	local badan = part("Badan", Vector3.new(2.6, 3.2, 1.6), CFrame.new(0, 4, 0), JERAMI, Enum.Material.Fabric)
	part("Kepala", Vector3.new(1.8, 1.8, 1.8), CFrame.new(0, 6.6, 0), JERAMI, Enum.Material.Fabric)
	part("Tiang", Vector3.new(0.7, 4.5, 0.7), CFrame.new(0, 0.6, 0), KAYU, Enum.Material.Wood)
	part("Lengan", Vector3.new(6.4, 0.7, 0.7), CFrame.new(0, 4.9, 0), KAYU, Enum.Material.Wood)
	part("Topi", Vector3.new(2.8, 0.4, 2.8), CFrame.new(0, 7.6, 0), KAYU, Enum.Material.Fabric)
	part("TopiAtas", Vector3.new(1.5, 1.2, 1.5), CFrame.new(0, 8.3, 0), KAYU, Enum.Material.Fabric)
	model.PrimaryPart = badan
	model:SetAttribute("Darah", DARAH)
	model:SetAttribute("DarahMaks", DARAH)

	local papan = Instance.new("BillboardGui")
	papan.Size = UDim2.fromScale(5, 0.6)
	papan.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	papan.MaxDistance = 140
	papan.Parent = badan
	local latar = Instance.new("Frame")
	latar.Size = UDim2.fromScale(1, 1)
	latar.BackgroundColor3 = Color3.fromRGB(30, 28, 26)
	latar.BorderSizePixel = 0
	latar.Parent = papan
	local isi = Instance.new("Frame")
	isi.Size = UDim2.fromScale(1, 1)
	isi.BackgroundColor3 = Color3.fromRGB(196, 72, 58)
	isi.BorderSizePixel = 0
	isi.Parent = latar

	model:GetAttributeChangedSignal("Darah"):Connect(function()
		local darah = model:GetAttribute("Darah") :: number
		isi.Size = UDim2.fromScale(math.clamp(darah / DARAH, 0, 1), 1)
		if darah <= 0 and model.Parent then
			model.Parent = nil
			task.delay(MUNCUL_LAGI, function()
				model:SetAttribute("Darah", DARAH)
				model.Parent = parent
			end)
		end
	end)
	CollectionService:AddTag(model, "Boneka")
	model.Parent = parent
end

function Dummies.spawnAll()
	local folder = Instance.new("Folder")
	folder.Name = "BonekaLatihan"
	folder.Parent = workspace

	-- Deretan latihan di dekat titik mulai.
	for i = -2, 2 do
		buat(folder, 66, i * 13)
	end
	local s = WorldLayout.sites
	buat(folder, s.Arena.x - 14, s.Arena.z)
	buat(folder, s.Arena.x + 14, s.Arena.z)
	buat(folder, s.Arena.x, s.Arena.z + 18)
	buat(folder, s.KastelUtama.x - 34, s.KastelUtama.z + 40)
	buat(folder, s.KastelUtama.x + 40, s.KastelUtama.z + 20)
	buat(folder, s.BentengLumut.x, s.BentengLumut.z)
	buat(folder, s.BentengLumut.x + 20, s.BentengLumut.z - 4)
	buat(folder, s.MenaraRetak.x - 30, s.MenaraRetak.z + 16)
end

return Dummies
