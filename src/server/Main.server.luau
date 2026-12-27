local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local AsetModel = require(script.Parent.AsetModel)
local World = require(script.Parent.World)
local Combat = require(script.Parent.Combat)
local Dummies = require(script.Parent.Dummies)
local Progress = require(script.Parent.Progress)
local Shop = require(script.Parent.Shop)
local SpellServer = require(script.Parent.SpellServer)

-- Puing sihir (dibuat di klien) menabrak dunia, tetapi tidak mendorong pemain.
PhysicsService:RegisterCollisionGroup("Puing")
PhysicsService:RegisterCollisionGroup("Pemain")
PhysicsService:CollisionGroupSetCollidable("Puing", "Pemain", false)
PhysicsService:CollisionGroupSetCollidable("Puing", "Puing", false)

local duniaSiap = false

local function muatKarakter(player: Player)
	if player.Parent == Players then
		player:LoadCharacter()
	end
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.WalkSpeed = Combat.WALK_SPEED
	local function kelompokkan(inst: Instance)
		if inst:IsA("BasePart") then
			inst.CollisionGroup = "Pemain"
		end
	end
	character.DescendantAdded:Connect(kelompokkan)
	for _, inst in character:GetDescendants() do
		kelompokkan(inst)
	end
	humanoid.Died:Once(function()
		character:SetAttribute("Grimoire", false)
		task.wait(Players.RespawnTime)
		muatKarakter(player)
	end)
end

local function onPlayer(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, nama in { "Level", "Skor", "Duel", "Mantra" } do
		local nilai = Instance.new("IntValue")
		nilai.Name = nama
		nilai.Parent = stats
	end
	stats.Parent = player
	task.spawn(Progress.load, player)

	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if duniaSiap then
		muatKarakter(player)
	end
end

Progress.start()
Shop.start()
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

local mulai = os.clock()
AsetModel.muat()
World.ensure()
Dummies.spawnAll()
SpellServer.start()
local jumlahPart = 0
for _, inst in workspace.Dunia:GetDescendants() do
	if inst:IsA("BasePart") then
		jumlahPart += 1
	end
end
print(("[TypeToCast] Dunia siap dalam %.1f detik, %d part"):format(os.clock() - mulai, jumlahPart))

duniaSiap = true
workspace:SetAttribute("DuniaSiap", true)
for _, player in Players:GetPlayers() do
	task.spawn(muatKarakter, player)
end
