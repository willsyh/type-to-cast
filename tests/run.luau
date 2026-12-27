-- Jalankan dengan: lune run tests/run.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = { Color3 = roblox.Color3 } })()
end

local Spells = load("src/shared/Spells.luau")
local Typing = load("src/shared/Typing.luau")
local Layout = load("src/shared/WorldLayout.luau")

local jumlah = 0
local function cek(kondisi: any, pesan: string)
	jumlah += 1
	if not kondisi then
		error("GAGAL: " .. pesan, 0)
	end
end

local GamePasses = load("src/shared/GamePasses.luau")
for _, spell in Spells.list do
	cek(
		(spell.premium == true) == (GamePasses[spell.id] ~= nil),
		spell.id .. " cocok dengan daftar Game Pass"
	)
end

-- Toko dijalankan dengan layanan tiruan dan jam yang dimajukan manual.
local function tokoTiruan(passId: number)
	local dunia = { jam = 0, punya = false, tulis = 0 }
	local antrean = {}
	local function jalankan(co: thread, ...)
		local ok, tunda = coroutine.resume(co, ...)
		assert(ok, tunda)
		if coroutine.status(co) ~= "dead" then
			table.insert(antrean, { co = co, pada = dunia.jam + tunda })
		end
	end
	function dunia.maju(detik: number)
		for _ = 1, detik do
			dunia.jam += 1
			local lama = antrean
			antrean = {}
			for _, a in lama do
				if a.pada <= dunia.jam then
					jalankan(a.co)
				else
					table.insert(antrean, a)
				end
			end
		end
	end
	local function sinyal(nama: string)
		return {
			Connect = function(_, f)
				dunia[nama] = f
			end,
		}
	end
	local simpanan = {
		GetAsync = function()
			return nil
		end,
		UpdateAsync = function()
			dunia.tulis += 1
		end,
	}
	local layanan = {
		DataStoreService = {
			GetDataStore = function()
				return simpanan
			end,
		},
		MarketplaceService = {
			UserOwnsGamePassAsync = function()
				return dunia.punya
			end,
			PromptGamePassPurchaseFinished = sinyal("beli"),
		},
		Players = {
			PlayerAdded = sinyal("masuk"),
			PlayerRemoving = sinyal("keluar"),
			GetPlayers = function()
				return {}
			end,
		},
		ReplicatedStorage = { Shared = {} },
		RunService = {
			IsStudio = function()
				return false
			end,
		},
	}
	local Shop = luau.load(fs.readFile("src/server/Shop.luau"), {
		debugName = "Shop",
		environment = {
			game = {
				GetService = function(_, nama)
					return layanan[nama]
				end,
			},
			require = function()
				return { Fulgur = passId }
			end,
			task = {
				spawn = function(f, ...)
					jalankan(coroutine.create(f), ...)
				end,
				wait = coroutine.yield,
			},
			os = {
				clock = function()
					return dunia.jam
				end,
			},
			warn = function() end,
		},
	})()
	local pemain = { UserId = 1, SetAttribute = function() end }
	Shop.start()
	dunia.masuk(pemain)
	return Shop, dunia, pemain
end

do
	local Shop, dunia, pemain = tokoTiruan(7)
	dunia.beli(pemain, 7, false)
	cek(not Shop.owns(pemain, "Fulgur"), "pembelian batal tidak memberi mantra")
	dunia.beli(pemain, 7, true)
	cek(Shop.owns(pemain, "Fulgur"), "pembeli langsung mendapat mantra")
	dunia.maju(400)
	cek(not Shop.owns(pemain, "Fulgur"), "pembelian palsu dicabut")
	dunia.beli(pemain, 7, true)
	cek(not Shop.owns(pemain, "Fulgur"), "pembelian palsu tidak bisa diulang")
	dunia.punya = true
	dunia.maju(20)
	cek(Shop.owns(pemain, "Fulgur"), "kepemilikan yang terlambat terbukti dikembalikan")
	Shop.useTrial(pemain, "Fulgur")
	cek(dunia.tulis == 1, "jatah coba dicatat saat mantra dijual")

	Shop, dunia, pemain = tokoTiruan(7)
	dunia.beli(pemain, 7, true)
	dunia.maju(60)
	dunia.punya = true
	dunia.maju(400)
	cek(Shop.owns(pemain, "Fulgur"), "pembelian asli tetap dimiliki")

	Shop, dunia, pemain = tokoTiruan(0)
	cek(Shop.hasTrial(pemain, "Fulgur"), "jatah coba tersedia sebelum dijual")
	Shop.useTrial(pemain, "Fulgur")
	cek(not Shop.hasTrial(pemain, "Fulgur") and dunia.tulis == 0, "jatah sebelum dijual tidak dicatat")
end

local Koleksi = load("src/shared/Koleksi.luau")
do
	local premium = 0
	for _ in GamePasses do
		premium += 1
	end
	cek(Koleksi.peringkat(0) == 0, "tanpa premium tidak ada peringkat")
	for i, p in Koleksi.PERINGKAT do
		cek(Koleksi.peringkat(p.butuh) == i, p.gelar .. " tercapai tepat di ambangnya")
		cek(Koleksi.peringkat(p.butuh - 1) == i - 1, p.gelar .. " tidak tercapai lebih awal")
	end
	cek(Koleksi.PERINGKAT[#Koleksi.PERINGKAT].butuh == premium, "peringkat tertinggi butuh semua mantra")
end

-- Tiap balok model VFX: 19 angka lalu nama material.
for nama, model in load("src/shared/VfxModels.luau") do
	cek(#model > 0 and #model <= 90, nama .. " jumlah balok wajar")
	for _, b in model do
		local sah = #b == 20 and type(b[20]) == "string" and b[1] > 0 and b[2] > 0 and b[3] > 0
		for i = 1, 19 do
			sah = sah and type(b[i]) == "number" and b[i] == b[i]
		end
		cek(sah, nama .. " balok sah")
	end
end

local Level = load("src/shared/Level.luau")
cek(Level.fromXp(0) == 1, "mulai level 1")
for l = 1, Level.MAKS do
	cek(Level.fromXp(Level.totalXpFor(l)) == l, "ambang level " .. l)
	cek(l == 1 or Level.fromXp(Level.totalXpFor(l) - 1) == l - 1, "tepat di bawah level " .. l)
	cek(l == 1 or Level.power(l) > Level.power(l - 1), "kekuatan naik di level " .. l)
end
cek(Level.fromXp(1e9) == Level.MAKS, "level tidak melewati maksimum")

for _, a in Spells.list do
	local status, cocok = Typing.evaluate(a.mantra, Spells.list)
	cek(status == "selesai" and cocok[1] == a, a.id .. " bisa dirapal")
	cek(a.mantra == Typing.normalize(a.mantra), a.id .. " sudah ternormalisasi")
	for i = 1, #a.mantra - 1 do
		cek(Typing.evaluate(a.mantra:sub(1, i), Spells.list) == "awalan", a.id .. " awalan huruf ke-" .. i)
	end
end
cek(Typing.evaluate("", Spells.list) == "kosong", "teks kosong")
cek(Typing.evaluate("x", Spells.list) == "salah", "huruf salah")
cek(Typing.evaluate("ignis orbit", Spells.list) == "salah", "huruf terakhir salah")
cek(Typing.evaluate("  IGNIS   Orbis", Spells.list) == "selesai", "huruf besar dan spasi ganda")

for key, s in Layout.sites do
	for a = 0, 330, 30 do
		local r = math.rad(a)
		local x, z = s.x + math.cos(r) * s.radius * 0.95, s.z + math.sin(r) * s.radius * 0.95
		cek(math.abs(Layout.heightAt(x, z) - s.tinggi) < 1, key .. " datar")
	end
	-- Jalan lurus dari titik mulai harus bisa didaki dan tidak terendam.
	local n = 200
	local prev = Layout.heightAt(0, 0)
	for i = 1, n do
		local x, z = s.x * i / n, s.z * i / n
		local h = Layout.heightAt(x, z)
		local langkah = math.max(0.01, math.sqrt(s.x ^ 2 + s.z ^ 2) / n)
		cek(math.abs(h - prev) / langkah < 1, ("%s terlalu curam di %d,%d"):format(key, x, z))
		cek(h > Layout.WATER + 2, key .. " jalan terendam")
		prev = h
	end
end
local danau = Layout.lake
cek(Layout.heightAt(danau.x, danau.z) > Layout.WATER + 6, "pulau di atas air")
for a = 0, 330, 30 do
	local r = math.rad(a)
	local jauh = danau.pulau * 2.6
	local h = Layout.heightAt(danau.x + math.cos(r) * jauh, danau.z + math.sin(r) * jauh)
	cek(h < Layout.WATER - 8, "danau cukup dalam")
end

local tertinggi = 0
for x = -1000, 1000, 40 do
	for z = -1000, 1000, 40 do
		tertinggi = math.max(tertinggi, Layout.heightAt(x, z))
	end
end
cek(tertinggi > 220, "pegunungan tinggi")
print(("OK: %d pemeriksaan lolos, puncak tertinggi %.0f stud"):format(jumlah, tertinggi))
