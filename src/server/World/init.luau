-- Membangun seluruh dunia ke workspace.Dunia.
--
-- Ingin mengedit peta dengan tangan? Jalankan ini di Command Bar Studio (mode edit):
--   require(game.ServerScriptService.Server.World).build()
-- lalu simpan. Saat main, dunia yang sudah tersimpan dipakai dan tidak dibuat ulang.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local TerrainGen = require(script.TerrainGen)
local Castles = require(script.Castles)
local Lake = require(script.Lake)
local Nature = require(script.Nature)

local World = {}

local function dindingBatas(parent: Instance)
	local b = WorldLayout.BATAS
	for _, arah in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		local wall = Instance.new("Part")
		wall.Name = "Batas"
		wall.Anchored = true
		wall.Transparency = 1
		wall.CanQuery = false
		wall.CastShadow = false
		wall.Size = Vector3.new(b * 2, 1200, 4)
		wall.CFrame = CFrame.lookAlong(arah * b + Vector3.new(0, 400, 0), arah)
		wall.Parent = parent
	end
end

function World.build()
	local lama = workspace:FindFirstChild("Dunia")
	if lama then
		lama:Destroy()
	end
	TerrainGen.build()
	local dunia = Instance.new("Folder")
	dunia.Name = "Dunia"
	Castles.build(dunia)
	Lake.build(dunia)
	Nature.build(dunia)
	dindingBatas(dunia)
	dunia.Parent = workspace
end

function World.ensure()
	if not workspace:FindFirstChild("Dunia") then
		World.build()
	end
end

return World
