-- Kepemilikan dan jatah coba mantra premium. Server yang menentukan; atribut
-- "Punya_<id>", "Coba_<id>", dan "Koleksi" hanya untuk tampilan.

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GamePasses = require(ReplicatedStorage.Shared.GamePasses)

local Shop = {}

local PERCOBAAN = 3
-- Sinyal pembelian berasal dari klien, jadi mantra hanya dipinjamkan selama ini
-- (detik) sambil menunggu Roblox membenarkan kepemilikannya.
local LAMA_PINJAM = 300
local SELA_KONFIRMASI = 15
local milik: { [Player]: { [string]: boolean } } = {}
local coba: { [Player]: { [string]: boolean } } = {}
-- Pembelian yang sudah pernah diproses. Satu pinjaman per mantra per sesi.
local diproses: { [Player]: { [string]: boolean } } = {}

local adaStore, store = pcall(function()
	return DataStoreService:GetDataStore("CobaMantra_v1")
end)

function Shop.setOwned(player: Player, spellId: string, punya: boolean)
	local data = milik[player]
	if data then
		data[spellId] = punya
		player:SetAttribute("Punya_" .. spellId, punya)
		local jumlah = 0
		for _, ada in data do
			jumlah += if ada then 1 else 0
		end
		player:SetAttribute("Koleksi", jumlah)
	end
end

function Shop.setTrial(player: Player, spellId: string, ada: boolean)
	local data = coba[player]
	if data then
		data[spellId] = ada
		player:SetAttribute("Coba_" .. spellId, ada)
	end
end

function Shop.hasTrial(player: Player, spellId: string): boolean
	local data = coba[player]
	return data ~= nil and data[spellId] == true
end

-- Menghabiskan jatah coba dan mencatatnya supaya tidak kembali saat masuk ulang.
function Shop.useTrial(player: Player, spellId: string)
	Shop.setTrial(player, spellId, false)
	-- Selama mantra belum dijual, jatah tidak dicatat supaya pemain awal masih
	-- bisa mencobanya lagi ketika penjualan dibuka.
	if not adaStore or GamePasses[spellId] == 0 then
		return
	end
	task.spawn(function()
		local ok, err = pcall(function()
			store:UpdateAsync("p" .. player.UserId, function(lama)
				local data = if type(lama) == "table" then lama else {}
				data[spellId] = true
				return data
			end)
		end)
		if not ok then
			warn("[TypeToCast] Jatah coba gagal dicatat:", err)
		end
	end)
end

local function muatCoba(player: Player)
	local terpakai = {}
	if adaStore then
		local ok, hasil = pcall(function()
			return store:GetAsync("p" .. player.UserId)
		end)
		if not ok then
			-- Tanpa catatan yang pasti, jatah tidak dibagikan di sesi ini.
			warn("[TypeToCast] Jatah coba gagal dimuat:", hasil)
			return
		end
		terpakai = if type(hasil) == "table" then hasil else {}
	end
	for spellId in GamePasses do
		if not terpakai[spellId] then
			Shop.setTrial(player, spellId, true)
		end
	end
end

function Shop.owns(player: Player, spellId: string): boolean
	local data = milik[player]
	return data ~= nil and data[spellId] == true
end

local function periksa(player: Player, spellId: string, passId: number)
	for i = 1, PERCOBAAN do
		local ok, punya = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok then
			if punya then
				Shop.setOwned(player, spellId, true)
			end
			return
		end
		task.wait(2 * i)
	end
	warn("[TypeToCast] Gagal memeriksa Game Pass", spellId)
end

-- Hasil UserOwnsGamePassAsync bisa tertinggal sesaat setelah pembelian, jadi
-- pemeriksaan diulang sampai terbukti atau pemain keluar.
local function konfirmasi(player: Player, spellId: string, passId: number)
	local catatan = diproses[player]
	if not catatan or catatan[spellId] or Shop.owns(player, spellId) then
		return
	end
	catatan[spellId] = true
	Shop.setOwned(player, spellId, true)
	local mulai = os.clock()
	while diproses[player] do
		local ok, punya = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok and punya then
			Shop.setOwned(player, spellId, true)
			return
		end
		if os.clock() - mulai >= LAMA_PINJAM and Shop.owns(player, spellId) then
			Shop.setOwned(player, spellId, false)
			warn("[TypeToCast] Pembelian belum terbukti:", player.UserId, spellId)
		end
		task.wait(SELA_KONFIRMASI)
	end
end

local function onPlayer(player: Player)
	milik[player] = {}
	coba[player] = {}
	diproses[player] = {}
	task.spawn(muatCoba, player)
	for spellId, passId in GamePasses do
		if passId ~= 0 then
			task.spawn(periksa, player, spellId, passId)
		elseif RunService:IsStudio() then
			Shop.setOwned(player, spellId, true)
		end
	end
end

function Shop.start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		milik[player] = nil
		coba[player] = nil
		diproses[player] = nil
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, dibeli)
		if not dibeli then
			return
		end
		for spellId, id in GamePasses do
			if id == passId and id ~= 0 then
				task.spawn(konfirmasi, player, spellId, id)
			end
		end
	end)
end

return Shop
