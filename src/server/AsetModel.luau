-- Memuat mesh Blender dari Roblox saat server mulai, sebelum dunia dibangun.
-- Modelnya harus dimiliki akun atau grup yang sama dengan pemilik game.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelIds = require(ReplicatedStorage.Shared.ModelIds)

local AsetModel = {}

function AsetModel.muat()
	local id = ModelIds.AsetBlender
	if id == 0 or ReplicatedStorage:FindFirstChild("AsetBlender") then
		return
	end
	local ok, hasil = pcall(function()
		return InsertService:LoadAsset(id)
	end)
	if not ok then
		warn("[TypeToCast] Model Blender gagal dimuat, memakai balok biasa:", hasil)
		return
	end
	hasil.Name = "AsetBlender"
	hasil.Parent = ReplicatedStorage
end

return AsetModel
