-- Hanya ikut di uji.project.json: memberi level instan untuk pengujian.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Level = require(ReplicatedStorage.Shared.Level)
local Progress = require(ServerScriptService.Server.Progress)

local Combat = require(ServerScriptService.Server.Combat)
local Shop = require(ServerScriptService.Server.Shop)

local remote = Instance.new("RemoteEvent")
remote.Name = "UjiLevel"
remote.Parent = ReplicatedStorage
remote.OnServerEvent:Connect(function(player, level)
	-- Angka = beri level; teks = cabut kepemilikan mantra premium itu.
	if type(level) == "string" then
		-- Awalan "+" mengembalikannya, dan "beku" menguji efek beku pada pemain.
		if level == "beku" then
			Combat.freeze(player.Character, 2)
		elseif level:sub(1, 5) == "coba:" then
			Shop.setTrial(player, level:sub(6), true)
		else
			-- Tanpa jatah coba, supaya penolakan benar-benar menguji kepemilikan.
			Shop.setTrial(player, (level:gsub("^%+", "")), false)
			Shop.setOwned(player, (level:gsub("^%+", "")), level:sub(1, 1) == "+")
		end
	else
		Progress.add(player, Level.totalXpFor(level))
	end
end)
