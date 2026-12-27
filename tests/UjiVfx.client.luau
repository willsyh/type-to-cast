-- Hanya ikut di uji-vfx.project.json. Memutar efek premium pada kecepatan asli dari sudut
-- pandang pemain supaya bisa direkam beruntun, sambil mengukur FPS tiap efek.
-- Atribut Workspace "UjiRendah" mengunci kualitas ke Rendah.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local Client = player.PlayerScripts:WaitForChild("Client")
local Effects = require(Client.Effects)
local Quality = require(Client.Quality)
local Spells = require(ReplicatedStorage.Shared.Spells)

local function lapor(...)
	print("[UJI]", ...)
end

workspace:GetAttributeChangedSignal("DuniaSiap"):Wait()
local character = player.Character or player.CharacterAdded:Wait()
local root = character:WaitForChild("HumanoidRootPart")
task.wait(3)
local mau = if workspace:GetAttribute("UjiRendah") then "Rendah" else "Tinggi"
repeat
	local mode = Quality.cycle()
until mode == mau
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
player.PlayerGui.TypeToCast.Enabled = false

local params = RaycastParams.new()
params.FilterDescendantsInstances = { character, workspace.BonekaLatihan }
local function tanah(p: Vector3): Vector3
	local hit = workspace:Raycast(p + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0), params)
	return if hit then hit.Position else p
end

local kaki = tanah(Vector3.new(112, 32, 34))
local sasaran = tanah(Vector3.new(66, 32, 0))
local arah = ((sasaran - kaki) * Vector3.new(1, 0, 1)).Unit
root.CFrame = CFrame.lookAlong(kaki + Vector3.new(0, 3, 0), arah)
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
local samping = Vector3.new(-arah.Z, 0, arah.X)
RunService:BindToRenderStep("UjiKamera", Enum.RenderPriority.Camera.Value, function()
	local dari = kaki - arah * 26 + samping * 9 + Vector3.new(0, 15, 0)
	camera.CFrame = CFrame.lookAt(dari, sasaran + Vector3.new(0, 13, 0))
end)
task.wait(1)

local lari, pedang = {}, {}
for i = 1, 14 do
	lari[i] = tanah(kaki + arah * i * 5)
end
for i = 1, 18 do
	local r = 19 * math.sqrt((i - 0.5) / 18)
	pedang[i] = tanah(sasaran + Vector3.new(math.cos(i * 2.39996) * r, 0, math.sin(i * 2.39996) * r))
end
local asal = kaki + Vector3.new(0, 4.5, 0)
local jauh = (sasaran - asal).Magnitude
local function tembak(id: string, kecepatan: number)
	Effects.play(
		"Proyektil",
		{ id = 1, spell = id, asal = asal, arah = (sasaran - asal).Unit, kecepatan = kecepatan, jarak = 300 }
	)
	task.wait(jauh / kecepatan)
	Effects.play("Benturan", { id = 1, spell = id, pos = sasaran, skala = 1.3 })
end

local daftar: { { any } } = {
	{
		"Fulgur",
		function()
			Effects.play("Petir", { pos = sasaran, tunda = 0.9, skala = 1.3 })
		end,
	},
	{
		"Meteora",
		function()
			Effects.play("Meteor", { pos = sasaran, tunda = 1.6, radius = 30, skala = 1.3 })
		end,
	},
	{
		"Scindo",
		function()
			Effects.play("Belah", { pos = kaki, arah = arah, panjang = 300, kecepatan = 260, tunda = 0.6 })
		end,
	},
	{
		"Hiems",
		function()
			Effects.play("Beku", { pos = sasaran, radius = 29, tunda = 0.6, lama = 3 })
			task.wait(0.6)
			for _, b in CollectionService:GetTagged("Boneka") do
				if (b:GetPivot().Position - sasaran).Magnitude < 29 then
					Effects.play("Terkurung", { target = b, lama = 3 })
				end
			end
		end,
	},
	{
		"Praesidium",
		function()
			Effects.play("Serigala", { titik = lari, arah = arah, kecepatan = 75 })
		end,
	},
	{
		"Draco",
		function()
			tembak("Draco", 85)
		end,
	},
	{
		"Mille",
		function()
			Effects.play("Pedang", { pos = sasaran, titik = pedang, awal = 0.6, sela = 0.07 })
		end,
	},
	{
		"Arcus",
		function()
			Effects.play("Busur", { character = character, arah = (sasaran - asal).Unit, tunda = 0.8 })
			task.wait(0.8)
			tembak("Arcus", 230)
		end,
	},
	{
		"Vorax",
		function()
			Effects.play("Pelahap", { pos = sasaran, radius = 29, lama = 2.4 })
		end,
	},
}
local efek = workspace:WaitForChild("Efek")
for _, d in daftar do
	lapor("VFX " .. d[1], "->")
	task.wait(0.8)
	local n, waktu, terburuk, puncak = 0, 0, 0, 0
	local conn = RunService.RenderStepped:Connect(function(dt)
		n += 1
		waktu += dt
		terburuk = math.max(terburuk, dt)
		puncak = math.max(puncak, #efek:GetDescendants())
	end)
	Effects.play("Lingkaran", { character = character, spell = d[1] })
	task.spawn(d[2])
	task.wait(4.4)
	conn:Disconnect()
	task.wait(0.8)
	lapor(
		("%s: rata-rata %.0f FPS, frame terlama %.0f ms, puncak %d objek"):format(
			Spells.byId[d[1]].nama,
			n / waktu,
			terburuk * 1000,
			puncak
		)
	)
end
task.wait(3)
lapor("sisa objek efek:", #efek:GetDescendants())
lapor("SELESAI")
