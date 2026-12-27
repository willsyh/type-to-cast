-- Hanya ikut di uji.project.json. Merapal semua mantra sendiri lalu mencetak hasilnya,
-- kemudian memindahkan kamera ke tiap lokasi untuk diperiksa.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = Players.LocalPlayer.PlayerScripts:WaitForChild("Client")
local Cast = require(Client.CastController)
local Hud = require(Client.Hud)
local Quality = require(Client.Quality)
local Spells = require(ReplicatedStorage.Shared.Spells)
local Layout = require(ReplicatedStorage.Shared.WorldLayout)

local function lapor(...)
	print("[UJI]", ...)
end

workspace:GetAttributeChangedSignal("DuniaSiap"):Wait()
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local root = character:WaitForChild("HumanoidRootPart")
task.wait(3)
-- Jendela uji sering di latar belakang; kunci ke Tinggi supaya gambarnya mewakili.
repeat
	local mode = Quality.cycle()
until mode == "Tinggi"

-- CEPAT: lewati uji semua mantra, hanya periksa tampilan dan pembelahan.
local CEPAT = workspace:GetAttribute("UjiCepat") == true

-- Selisih permukaan medan yang tampil terhadap WorldLayout.heightAt.
do
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local n, total, lo, hi = 0, 0, math.huge, -math.huge
	for x = -180, 180, 9 do
		for z = -180, 180, 9 do
			local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -500, 0), params)
			if hit then
				local d = hit.Position.Y - Layout.heightAt(x, z)
				n, total, lo, hi = n + 1, total + d, math.min(lo, d), math.max(hi, d)
			end
		end
	end
	local datar = workspace:Raycast(Vector3.new(0, 400, 45), Vector3.new(0, -500, 0), params)
	lapor(
		("medan: selisih rata-rata %.2f, min %.2f, maks %.2f, n=%d, titik datar %.2f"):format(
			total / n,
			lo,
			hi,
			n,
			datar.Position.Y - Layout.sites.Mulai.tinggi
		)
	)
end

local kena: { [string]: number } = {}
local aktif = ""
ReplicatedStorage.Remotes.Feedback.OnClientEvent:Connect(function(jenis, _, n)
	if jenis == "Kerusakan" then
		kena[aktif] = (kena[aktif] or 0) + n
	end
end)

-- Berdiri di depan boneka latihan dan bidik lewat tengah layar.
local camera = workspace.CurrentCamera
local boneka = Vector3.new(66, 32, 0)
local function posisi()
	root.CFrame = CFrame.lookAt(Vector3.new(40, 32, 0), boneka)
end
posisi()
local mouse = UserInputService:GetMouseLocation()
RunService:BindToRenderStep("UjiKamera", Enum.RenderPriority.Camera.Value, function()
	if aktif ~= "" then
		camera.CameraType = Enum.CameraType.Scriptable
		local cf = CFrame.lookAt(Vector3.new(46, 46, 9), boneka)
		-- Putar kamera supaya posisi mouse tepat menunjuk boneka.
		mouse = UserInputService:GetMouseLocation()
		camera.CFrame = cf
		local arah = camera:ViewportPointToRay(mouse.X, mouse.Y).Direction
		local lokal = cf:VectorToObjectSpace(arah)
		camera.CFrame = cf * CFrame.lookAt(Vector3.zero, lokal):Inverse()
	end
end)

local function ketik(teks: string)
	for i = 1, #teks do
		Hud.input.Text = Hud.input.Text .. teks:sub(i, i)
		task.wait(0.07)
	end
end

-- Grimoire tertutup: klien menolak membuka strip, server menolak mantra.
Cast.open()
ReplicatedStorage.Remotes.CastSpell:FireServer("Ignis", "ignis orbis", boneka, true)
task.wait(1)
lapor("grimoire tertutup menolak:", Hud.castButton.Visible and player.leaderstats.Mantra.Value == 0)
ReplicatedStorage.Remotes.Grimoire:FireServer(true)
task.wait(1)
lapor(
	"grimoire terbuka:",
	character:GetAttribute("Grimoire") == true and workspace:FindFirstChild("Grimoire") ~= nil
)

-- Setiap mantra premium yang belum dimiliki harus ditolak server.
for _, spell in Spells.list do
	if spell.premium then
		ReplicatedStorage.UjiLevel:FireServer(spell.id)
		task.wait(0.4)
		ReplicatedStorage.Remotes.CastSpell:FireServer(spell.id, spell.mantra, boneka, true)
		task.wait(0.6)
		lapor("belum beli", spell.id, "ditolak:", player.leaderstats.Mantra.Value == 0)
		ReplicatedStorage.UjiLevel:FireServer("+" .. spell.id)
	end
end
-- Jatah coba: rapalan pertama diterima, rapalan kedua setelah jeda habis ditolak.
do
	local spell = Spells.byId.Fulgur
	ReplicatedStorage.UjiLevel:FireServer("Fulgur")
	ReplicatedStorage.UjiLevel:FireServer("coba:Fulgur")
	task.wait(0.6)
	lapor(
		"koleksi tanpa Fulgur:",
		player:GetAttribute("Koleksi") == 8,
		"jatah:",
		player:GetAttribute("Coba_Fulgur")
	)
	ReplicatedStorage.Remotes.CastSpell:FireServer("Fulgur", spell.mantra, boneka, true)
	task.wait(1)
	lapor("coba gratis diterima:", player.leaderstats.Mantra.Value == 1)
	task.wait(spell.jeda + 0.5)
	ReplicatedStorage.Remotes.CastSpell:FireServer("Fulgur", spell.mantra, boneka, true)
	task.wait(1)
	lapor("coba kedua ditolak:", player.leaderstats.Mantra.Value == 1)
	ReplicatedStorage.UjiLevel:FireServer("+Fulgur")
	task.wait(1)
	-- Potret hiasan kolektor lengkap dari depan.
	root.CFrame = CFrame.lookAt(Vector3.new(40, 32, 0), boneka)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame =
		CFrame.lookAt(root.Position + Vector3.new(11, 4, 7), root.Position + Vector3.new(0, 1.5, 0))
	Hud.togglePage()
	task.wait(1)
	local hiasan = workspace:FindFirstChild("HiasanKolektor")
	lapor("hiasan kolektor:", hiasan and #hiasan:GetChildren(), "bagian")
	lapor("KOLEKTOR", "->")
	task.wait(5)
	Hud.togglePage()
end
do
	local h = character:WaitForChild("Humanoid")
	ReplicatedStorage.UjiLevel:FireServer("beku")
	task.wait(1)
	local beku = h.WalkSpeed == 0 and h.JumpHeight == 0
	task.wait(2)
	lapor("beku lalu pulih:", beku and h.WalkSpeed == 20 and h.JumpHeight > 7)
end
ReplicatedStorage.UjiLevel:FireServer(8)
task.wait(1)
lapor("level kini:", player:GetAttribute("Level"))

local frame, mulaiUkur = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frame += 1
end)

local lulus = 0
for _, spell in if CEPAT then {} else Spells.list do
	-- Boneka yang hancur butuh waktu untuk muncul lagi.
	while #workspace.BonekaLatihan:GetChildren() < 13 do
		task.wait(0.2)
	end
	aktif = spell.id
	posisi()
	local mantraAwal = player.leaderstats.Mantra.Value
	Cast.open()
	task.wait(0.2)
	ketik(spell.mantra)
	task.wait(if spell.id == "Mille" then 0.8 else 0.25)
	lapor("RAPAL " .. spell.id, "->")
	task.wait(3.6)
	local terhitung = player.leaderstats.Mantra.Value == mantraAwal + 1
	lapor(spell.id, "diterima server:", terhitung, "kerusakan:", kena[spell.id] or 0)
	if terhitung then
		lulus += 1
	end
end
lapor(("MANTRA %d/%d"):format(lulus, #Spells.list))
lapor(("rata-rata %.0f FPS saat merapal"):format(frame / (os.clock() - mulaiUkur)))

-- Tiap jenis kecurangan diuji sendiri terhadap jumlah mantra yang dihitung server.
do
	local function bertambah(id: string, teks: string, bidik: Vector3): number
		local sebelum = player.leaderstats.Mantra.Value
		ReplicatedStorage.Remotes.CastSpell:FireServer(id, teks, bidik, true)
		task.wait(1)
		return player.leaderstats.Mantra.Value - sebelum
	end
	task.wait(5)
	lapor("curang teks salah ditolak:", bertambah("Ventus", "ngawur", boneka) == 0)
	lapor("curang bidikan NaN ditolak:", bertambah("Ventus", "ventus impetus", Vector3.new(0 / 0, 0, 0)) == 0)
	lapor("rapalan sah diterima:", bertambah("Ventus", "ventus impetus", boneka) == 1)
	lapor("curang saat jeda ditolak:", bertambah("Ventus", "ventus impetus", boneka) == 0)
end

if CEPAT then
	-- Potret animasi mengetik di tengah mantra panjang.
	camera.CameraType = Enum.CameraType.Scriptable
	root.CFrame = CFrame.lookAt(Vector3.new(40, 32, 0), boneka)
	camera.CFrame = CFrame.lookAt(Vector3.new(27, 38, 8), Vector3.new(46, 31, -2))
	aktif = ""
	Cast.open()
	task.wait(0.3)
	ketik("stella cadens ig")
	lapor("KETIK", "->")
	task.wait(5)
	Hud.input:ReleaseFocus()
	task.wait(1)
	RunService:UnbindFromRenderStep("UjiKamera")
	-- Efek diputar lambat langsung di klien supaya sempat dipotret.
	local Effects = require(Client.Effects)
	Hud.togglePage()
	local serigala = {}
	for i = 1, 9 do
		serigala[i] = Vector3.new(80, 28, 40 - i * 5)
	end
	local pedang = {}
	for i = 1, 18 do
		local r = 15 * math.sqrt(i / 18)
		pedang[i] = Vector3.new(84 + math.cos(i * 2.4) * r, 28, 10 + math.sin(i * 2.4) * r)
	end
	root.CFrame = CFrame.new(100, 32, 60)
	for _, uji in
		{
			{ "Serigala", { titik = serigala, arah = -Vector3.zAxis, kecepatan = 6 }, 2 },
			{
				"Proyektil",
				{
					id = -1,
					spell = "Draco",
					asal = Vector3.new(120, 38, 10),
					arah = -Vector3.xAxis,
					kecepatan = 11,
					jarak = 80,
				},
				3.6,
			},
			{ "Petir", { pos = Vector3.new(76, 28, 0), tunda = 0.7, skala = 1.3 }, 0.6, true, 0.45 },
			{ "Meteor", { pos = Vector3.new(76, 28, 0), tunda = 9, radius = 24, skala = 1.2 }, 6, true },
			{ "Busur", { character = character, arah = -Vector3.xAxis, tunda = 5 }, 1.4 },
			{
				"Proyektil",
				{
					id = -2,
					spell = "Arcus",
					asal = Vector3.new(112, 33, 10),
					arah = -Vector3.xAxis,
					kecepatan = 9,
					jarak = 80,
				},
				1.6,
				false,
				nil,
				"Panah",
			},
			{ "Pelahap", { pos = Vector3.new(80, 28, 6), radius = 22, lama = 5 }, 1.4 },
			{
				"Belah",
				{ pos = Vector3.new(110, 28, -10), arah = -Vector3.xAxis, panjang = 60, kecepatan = 14 },
				2,
				true,
			},
			{ "Pedang", { pos = Vector3.new(84, 28, 10), titik = pedang, awal = 1, sela = 0.12 }, 3 },
		}
	do
		camera.CFrame = if uji[4]
			then CFrame.lookAt(Vector3.new(140, 60, 105), Vector3.new(80, 52, 0))
			else CFrame.lookAt(Vector3.new(112, 44, 48), Vector3.new(82, 37, 10))
		task.wait(1)
		if uji[1] == "Busur" then
			root.CFrame = CFrame.new(88, 31, 12)
			task.wait(0.3)
		end
		for i = 0, if uji[5] then 4 else 0 do
			task.delay(i * (uji[5] or 0), Effects.play, uji[1], uji[2])
		end
		task.wait(uji[3])
		lapor("VFX " .. (uji[6] or uji[1]), "->")
		task.wait(3.2)
	end
	local danau = Layout.lake
	local keTengah = -Vector3.new(danau.x, 0, danau.z).Unit
	local tepi = Vector3.new(danau.x, 0, danau.z) + keTengah * 105
	local hx, hz = danau.x + 60, danau.z + 150
	root.CFrame = CFrame.new(hx, Layout.heightAt(hx, hz) + 4, hz)
	camera.CFrame = CFrame.lookAt(tepi + Vector3.new(-26, 9, 22), Vector3.new(danau.x, 13, danau.z))
	task.wait(3)
	lapor("CERMIN", "->")
	local h = character:FindFirstChildOfClass("Humanoid")
	lapor("darah:", h and h.Health, "posisi Y:", root.Position.Y, "tanah:", Layout.heightAt(hx, hz))
	task.wait(6)
	lapor("darah akhir:", h and h.Health, "posisi Y:", root.Position.Y)
	lapor("SELESAI")
	return
end

-- Tiga salah ketik harus menggagalkan mantra.
local awal = player.leaderstats.Mantra.Value
Cast.open()
task.wait(0.2)
ketik("igxxx")
task.wait(0.5)
lapor("salah 3x membatalkan:", Hud.castButton.Visible and player.leaderstats.Mantra.Value == awal)

aktif = "tur"
camera.CameraType = Enum.CameraType.Scriptable
RunService:UnbindFromRenderStep("UjiKamera")
ReplicatedStorage.Remotes.Grimoire:FireServer(false)
local function lihat(dari: Vector3, ke: Vector3, nama: string)
	camera.CFrame = CFrame.lookAt(dari, ke)
	lapor("TUR", nama, "->", os.time())
	task.wait(5)
end
for _, key in { "Mulai", "KastelUtama", "BentengLumut", "MenaraRetak", "Arena" } do
	local s = Layout.sites[key]
	local c = Vector3.new(s.x, s.tinggi, s.z)
	root.CFrame = CFrame.new(c + Vector3.new(0, 6, s.radius * 0.6))
	lihat(c + Vector3.new(s.radius * 0.55, 48, s.radius * 1.35), c + Vector3.new(0, 14, 0), key)
end
local danau = Layout.lake
root.CFrame = CFrame.new(danau.x, danau.tinggiPulau + 6, danau.z)
lihat(Vector3.new(danau.x + 95, 13, danau.z + 80), Vector3.new(danau.x, 12, danau.z), "DanauRendah")
lihat(Vector3.new(danau.x + 130, 75, danau.z + 150), Vector3.new(danau.x, 4, danau.z), "DanauAtas")
lihat(Vector3.new(-60, 330, 640), Vector3.new(0, 20, -120), "Panorama")

-- Belah kastel, lalu gunung tertinggi yang ada dalam jangkauan.
local function tinggiTanah(p: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(p.X, 600, p.Z), Vector3.new(0, -700, 0), params)
	return if hit then math.round(hit.Position.Y) else -999
end
local function belah(dari: Vector3, arah: Vector3, kamera: Vector3, fokus: Vector3, nama: string)
	root.CFrame = CFrame.new(dari)
	camera.CFrame = CFrame.lookAt(kamera, fokus)
	task.wait(1.5)
	ReplicatedStorage.Remotes.Grimoire:FireServer(true)
	task.wait(1.5)
	ReplicatedStorage.Remotes.CastSpell:FireServer(
		"Scindo",
		"caelum et terra scindo",
		root.Position + arah * 100,
		true
	)
	task.wait(0.55)
	lapor("SABETAN " .. nama, "->")
	task.wait(4)
	lapor("TERBELAH " .. nama, "->")
	task.wait(2)
end
local kastel = Layout.sites.KastelUtama
local depan = Vector3.new(46, kastel.tinggi + 4, kastel.z + 105)
belah(depan, -Vector3.zAxis, depan + Vector3.new(50, 75, 95), depan + Vector3.new(0, 5, -110), "Kastel")
task.wait(24)

local terbaik, asal, arahGunung, puncak = -1, Vector3.zero, Vector3.xAxis, Vector3.zero
for i = 0, 71 do
	local a = i / 72 * math.pi * 2
	local u = Vector3.new(math.cos(a), 0, math.sin(a))
	local kaki, atas = u * 600, u * 790
	local beda = Layout.heightAt(atas.X, atas.Z) - Layout.heightAt(kaki.X, kaki.Z)
	if beda > terbaik then
		terbaik, arahGunung = beda, u
		asal = Vector3.new(kaki.X, Layout.heightAt(kaki.X, kaki.Z) + 4, kaki.Z)
		puncak = atas
	end
end
belah(
	asal,
	arahGunung,
	asal - arahGunung * 130 + Vector3.new(0, 70, 0),
	asal + arahGunung * 150 + Vector3.new(0, 60, 0),
	"Gunung"
)
lapor(
	"puncak asli:",
	math.round(Layout.heightAt(puncak.X, puncak.Z)),
	"setelah dibelah:",
	tinggiTanah(puncak)
)
task.wait(44)
lapor("setelah pulih:", tinggiTanah(puncak))
lapor("SELESAI")
