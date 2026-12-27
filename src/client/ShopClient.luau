-- Menampilkan harga mantra premium dan membuka jendela pembelian Roblox.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GamePasses = require(ReplicatedStorage.Shared.GamePasses)
local Koleksi = require(ReplicatedStorage.Shared.Koleksi)
local Spells = require(ReplicatedStorage.Shared.Spells)
local Hud = require(script.Parent.Hud)

local ShopClient = {}

local player = Players.LocalPlayer
local harga: { [string]: number } = {}

local function punya(spellId: string): boolean
	return player:GetAttribute("Punya_" .. spellId) == true
end

local function bisaCoba(spellId: string): boolean
	return player:GetAttribute("Coba_" .. spellId) == true
end

local function tampilkanKoleksi()
	Hud.setCollection(player:GetAttribute("Koleksi") or 0)
end

local function tampilkan(spellId: string)
	if punya(spellId) then
		Hud.setPremium(spellId, nil)
	elseif bisaCoba(spellId) then
		Hud.setPremium(spellId, "Coba gratis 1x, ketik mantranya")
	elseif GamePasses[spellId] == 0 then
		Hud.setPremium(spellId, "Segera hadir")
	elseif harga[spellId] then
		Hud.setPremium(spellId, ("Beli seharga %d Robux"):format(harga[spellId]))
	else
		Hud.setPremium(spellId, "Beli dengan Robux")
	end
end

function ShopClient.canCast(spell: Spells.Spell): boolean
	return not spell.premium or punya(spell.id) or bisaCoba(spell.id)
end

-- Dipanggil setelah merapal; mengajak membeli jika tadi memakai jatah coba.
function ShopClient.afterCast(spell: Spells.Spell)
	if not spell.premium or punya(spell.id) then
		return
	end
	task.delay(4, function()
		if punya(spell.id) then
			return
		end
		Hud.message(
			if GamePasses[spell.id] == 0
				then "Jatah coba habis. " .. spell.nama .. " segera dijual"
				else "Suka " .. spell.nama .. "? Miliki di halaman premium",
			spell.warna
		)
	end)
end

-- Mengembalikan true jika klik ditangani toko (mantra belum dimiliki).
function ShopClient.click(spell: Spells.Spell): boolean
	if not spell.premium or ShopClient.canCast(spell) then
		return false
	end
	local passId = GamePasses[spell.id]
	if passId == 0 then
		Hud.message(spell.nama .. " segera hadir")
	else
		MarketplaceService:PromptGamePassPurchase(player, passId)
	end
	return true
end

function ShopClient.start()
	tampilkanKoleksi()
	player:GetAttributeChangedSignal("Koleksi"):Connect(tampilkanKoleksi)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(pembeli, passId, dibeli)
		if pembeli ~= player or not dibeli then
			return
		end
		for spellId, id in GamePasses do
			if id ~= 0 and id == passId then
				local lama = player:GetAttribute("Koleksi") or 0
				-- Kepemilikan dari server bisa sampai lebih dulu daripada sinyal ini.
				local kini = if punya(spellId) then lama else lama + 1
				local p = Koleksi.peringkat(kini)
				local pesan = Spells.byId[spellId].nama .. " kini milikmu"
				if p > Koleksi.peringkat(kini - 1) then
					pesan ..= ". Hadiah: " .. Koleksi.PERINGKAT[p].hadiah
				end
				Hud.message(pesan, Spells.byId[spellId].warna)
			end
		end
	end)
	for spellId, passId in GamePasses do
		tampilkan(spellId)
		player:GetAttributeChangedSignal("Punya_" .. spellId):Connect(function()
			tampilkan(spellId)
		end)
		player:GetAttributeChangedSignal("Coba_" .. spellId):Connect(function()
			tampilkan(spellId)
		end)
		if passId ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(passId, Enum.InfoType.GamePass)
				end)
				if ok and info.PriceInRobux then
					harga[spellId] = info.PriceInRobux
					tampilkan(spellId)
				end
			end)
		end
	end
end

return ShopClient
