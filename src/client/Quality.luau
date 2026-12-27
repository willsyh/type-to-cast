-- Kualitas grafis: 1 rendah, 2 sedang, 3 tinggi.
-- Mode otomatis mengukur FPS dan menurunkan kualitas sampai game terasa lancar.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Quality = {}

local JENDELA = 3 -- detik per pengukuran
local FPS_TURUN = 32
local FPS_NAIK = 55
local SABAR_NAIK = 6 -- jumlah pengukuran lancar berturut-turut sebelum naik

local PUING = { 0.3, 0.6, 1 }
local JARAK_EFEK = { 260, 450, 800 }

Quality.level = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 2 else 3
Quality.mode = "Otomatis"

-- Jumlah kubus/partikel setelah disesuaikan, minimal 1.
function Quality.count(n: number): number
	return math.max(1, math.round(n * PUING[Quality.level]))
end

function Quality.shadows(): boolean
	return Quality.level == 3
end

function Quality.effectRange(): number
	return JARAK_EFEK[Quality.level]
end

local function terapkan()
	local l = Quality.level
	Lighting.GlobalShadows = l >= 2
	for nama, min in { Bloom = 2, SunRays = 3, ColorCorrection = 2 } do
		local efek = Lighting:FindFirstChild(nama)
		if efek and efek:IsA("PostEffect") then
			efek.Enabled = l >= min
		end
	end
	local terrain = workspace.Terrain
	terrain.WaterWaveSize = if l >= 2 then 0.01 else 0
	terrain.WaterReflectance = ({ 0.25, 0.7, 1 })[l]
	local clouds = terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		clouds.Enabled = l >= 2
	end
end

-- Otomatis -> Rendah -> Sedang -> Tinggi -> Otomatis
local URUTAN = { "Otomatis", "Rendah", "Sedang", "Tinggi" }
function Quality.cycle(): string
	local i = (table.find(URUTAN, Quality.mode) :: number) % #URUTAN + 1
	Quality.mode = URUTAN[i]
	if i > 1 then
		Quality.level = i - 1
	end
	terapkan()
	return Quality.mode
end

function Quality.start()
	terapkan()
	local waktu, frame, lancar = 0, 0, 0
	local batasNaik = 3
	RunService.RenderStepped:Connect(function(dt)
		-- Jeda panjang berarti aplikasi baru kembali dari latar belakang.
		if dt > 0.5 or Quality.mode ~= "Otomatis" then
			waktu, frame = 0, 0
			return
		end
		waktu += dt
		frame += 1
		if waktu < JENDELA then
			return
		end
		local fps = frame / waktu
		waktu, frame = 0, 0
		if fps < FPS_TURUN and Quality.level > 1 then
			-- Jangan naik lagi ke level yang sudah terbukti berat.
			batasNaik = Quality.level - 1
			Quality.level -= 1
			lancar = 0
			terapkan()
		elseif fps > FPS_NAIK and Quality.level < batasNaik then
			lancar += 1
			if lancar >= SABAR_NAIK then
				lancar = 0
				Quality.level += 1
				terapkan()
			end
		else
			lancar = 0
		end
	end)
end

return Quality
