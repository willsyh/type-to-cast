local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local Hud = require(script.Parent.Hud)
local Quality = require(script.Parent.Quality)
local Effects = require(script.Parent.Effects)
local Kolektor = require(script.Parent.Kolektor)
local CastController = require(script.Parent.CastController)

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage.Remotes

local function dorong(velocity: Vector3)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local at = Instance.new("Attachment")
	at.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = at
	lv.MaxForce = math.huge
	lv.VectorVelocity = velocity
	lv.Parent = root
	task.delay(0.18, function()
		lv:Destroy()
		at:Destroy()
	end)
end

local function tampilkanLevel()
	Hud.setLevel(
		player:GetAttribute("Level") or 1,
		player:GetAttribute("Xp") or 0,
		player:GetAttribute("XpButuh") or 0
	)
end
for _, nama in { "Level", "Xp", "XpButuh" } do
	player:GetAttributeChangedSignal(nama):Connect(tampilkanLevel)
end
tampilkanLevel()

Remotes.SpellEffect.OnClientEvent:Connect(function(nama: string, data: any)
	Effects.play(nama, data)
	if nama == "NaikLevel" and data.player == player then
		Hud.levelUp(data.level)
	end
end)
Remotes.Feedback.OnClientEvent:Connect(function(jenis: string, a: any, b: any)
	if jenis == "Kerusakan" then
		Effects.damageNumber(a, b)
	elseif jenis == "Dorong" then
		dorong(a)
	end
end)

Quality.start()
Hud.qualityButton.Activated:Connect(function()
	Hud.qualityButton.Text = "Grafis: " .. Quality.cycle()
end)

CastController.start()
Kolektor.start()

while not workspace:GetAttribute("DuniaSiap") do
	workspace:GetAttributeChangedSignal("DuniaSiap"):Wait()
end
if not player.Character then
	player.CharacterAdded:Wait()
end
task.wait(0.5)
Hud.hideLoading()

local lokasiSekarang: string? = nil
while true do
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		-- Margin keluar lebih lebar supaya nama tidak berkedip di batas lokasi.
		local key, site = WorldLayout.siteAt(root.Position.X, root.Position.Z, 0)
		local lake = WorldLayout.lake
		local jauh = math.sqrt((root.Position.X - lake.x) ^ 2 + (root.Position.Z - lake.z) ^ 2)
		if not key and jauh < lake.radius then
			key, site = "Danau", lake
		end
		if key and key ~= lokasiSekarang then
			lokasiSekarang = key
			Hud.showLocation(site.nama)
		elseif not key and not WorldLayout.siteAt(root.Position.X, root.Position.Z, 40) then
			lokasiSekarang = nil
		end
	end
	task.wait(0.4)
end
