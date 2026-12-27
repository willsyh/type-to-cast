-- Merakit model VFX buatan Blender (Shared.VfxModels) dari Part, lalu menggerakkannya
-- sebagai satu kesatuan. Tidak perlu impor apa pun.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Quality = require(script.Parent.Quality)
local VfxModels = require(ReplicatedStorage.Shared.VfxModels) :: { [string]: { { any } } }

local Rakitan = {}
Rakitan.__index = Rakitan

-- Bagian model yang dirakit per level kualitas. Balok terbesar selalu ikut.
local BAGIAN = { 0.4, 0.7, 1 }
local SELALU = 5

export type Rakitan = typeof(setmetatable(
	{} :: {
		parts: { BasePart },
		lokal: { CFrame },
		ukuran: { Vector3 },
		skala: number,
	},
	Rakitan
))

-- `warna` mengganti semua warna model, dipakai segel sihir.
function Rakitan.baru(nama: string, cf: CFrame, skala: number, parent: Instance, warna: Color3?): Rakitan
	local data = VfxModels[nama]
	local n = math.min(#data, math.max(SELALU, math.ceil(#data * BAGIAN[Quality.level])))
	local self = setmetatable({
		parts = table.create(n),
		lokal = table.create(n),
		ukuran = table.create(n),
		skala = 0,
	}, Rakitan)
	for i = 1, n do
		local b = data[i]
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Material = (Enum.Material :: any)[b[20]]
		p.Color = warna or Color3.new(b[16], b[17], b[18])
		p.Transparency = b[19]
		self.parts[i] = p
		self.ukuran[i] = Vector3.new(b[1], b[2], b[3])
		self.lokal[i] =
			CFrame.new(b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15])
	end
	self:pose(cf, skala)
	for _, p in self.parts do
		p.Parent = parent
	end
	return self
end

function Rakitan.pose(self: Rakitan, cf: CFrame, skala: number?)
	local s = skala or self.skala
	if s ~= self.skala then
		self.skala = s
		for i, p in self.parts do
			p.Size = self.ukuran[i] * s
		end
	end
	local tujuan = table.create(#self.parts)
	for i, l in self.lokal do
		tujuan[i] = cf * (l - l.Position + l.Position * s)
	end
	workspace:BulkMoveTo(self.parts, tujuan, Enum.BulkMoveMode.FireCFrameChanged)
end

function Rakitan.hancur(self: Rakitan)
	for _, p in self.parts do
		p:Destroy()
	end
end

function Rakitan.pudar(self: Rakitan, lama: number)
	for _, p in self.parts do
		TweenService:Create(p, TweenInfo.new(lama), { Transparency = 1 }):Play()
	end
	task.delay(lama, function()
		self:hancur()
	end)
end

return Rakitan
