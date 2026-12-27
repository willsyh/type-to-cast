-- XP grimoire per pemain, disimpan di DataStore.
-- Di Studio, penyimpanan hanya aktif jika game sudah dipublikasikan dan akses API dinyalakan.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Level = require(ReplicatedStorage.Shared.Level)

local Progress = {}

local SIMPAN_OTOMATIS = 120

local xp: { [Player]: number } = {}
-- Hanya pemain yang datanya berhasil dimuat yang boleh disimpan, supaya
-- gangguan DataStore tidak menimpa data lama dengan nol.
local bolehSimpan: { [Player]: boolean } = {}

local adaStore, store = pcall(function()
	return DataStoreService:GetDataStore("GrimoireXP_v1")
end)

local function terapkan(player: Player): number
	local level, isi, butuh = Level.fromXp(xp[player])
	player:SetAttribute("Level", level)
	player:SetAttribute("Xp", isi)
	player:SetAttribute("XpButuh", butuh)
	local stats = player:FindFirstChild("leaderstats")
	local nilai = stats and stats:FindFirstChild("Level")
	if nilai and nilai:IsA("IntValue") then
		nilai.Value = level
	end
	return level
end

function Progress.level(player: Player): number
	return player:GetAttribute("Level") :: number? or 1
end

function Progress.add(player: Player, jumlah: number)
	if not xp[player] then
		return
	end
	local lama = Progress.level(player)
	xp[player] += math.max(0, math.round(jumlah))
	local baru = terapkan(player)
	if baru > lama then
		ReplicatedStorage.Remotes.SpellEffect:FireAllClients("NaikLevel", {
			character = player.Character,
			player = player,
			level = baru,
		})
	end
end

local function simpan(player: Player)
	local total = xp[player]
	if not total or not bolehSimpan[player] then
		return
	end
	local ok, err = pcall(function()
		store:UpdateAsync("p" .. player.UserId, function(lama)
			return math.max(tonumber(lama) or 0, total)
		end)
	end)
	if not ok then
		warn("[TypeToCast] XP gagal disimpan:", err)
	end
end

function Progress.load(player: Player)
	xp[player] = 0
	terapkan(player)
	if not adaStore then
		return
	end
	local ok, hasil = pcall(function()
		return store:GetAsync("p" .. player.UserId)
	end)
	if not player.Parent then
		return
	end
	if ok then
		-- XP yang didapat selagi memuat tetap dihitung.
		xp[player] += tonumber(hasil) or 0
		bolehSimpan[player] = true
		terapkan(player)
	else
		warn("[TypeToCast] XP gagal dimuat, sesi ini tidak disimpan:", hasil)
	end
end

function Progress.start()
	if not adaStore then
		warn("[TypeToCast] DataStore tidak tersedia, level tidak disimpan di sesi ini.")
	end
	Players.PlayerRemoving:Connect(function(player)
		simpan(player)
		xp[player] = nil
		bolehSimpan[player] = nil
	end)
	game:BindToClose(function()
		local sisa = 0
		for _, player in Players:GetPlayers() do
			sisa += 1
			task.spawn(function()
				simpan(player)
				sisa -= 1
			end)
		end
		while sisa > 0 do
			task.wait()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(SIMPAN_OTOMATIS)
			for _, player in Players:GetPlayers() do
				simpan(player)
			end
		end
	end)
end

return Progress
