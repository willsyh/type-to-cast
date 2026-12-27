-- Aturan kerusakan. Semua keputusan ada di server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local Progress = require(script.Parent.Progress)
local Feedback = ReplicatedStorage.Remotes.Feedback

local Combat = {}

local XP_PER_KERUSAKAN = 0.25
local XP_KALAH = 20
local WALK_SPEED = 20
Combat.WALK_SPEED = WALK_SPEED

local function diZonaAman(pos: Vector3): boolean
	local s = WorldLayout.sites.Mulai
	return (pos.X - s.x) ^ 2 + (pos.Z - s.z) ^ 2 < WorldLayout.ZONA_AMAN ^ 2
end

local function tambahSkor(player: Player, nama: string)
	local stats = player:FindFirstChild("leaderstats")
	local nilai = stats and stats:FindFirstChild(nama)
	if nilai and nilai:IsA("IntValue") then
		nilai.Value += 1
	end
end
Combat.tambahSkor = tambahSkor

-- Mencari model sasaran (karakter pemain atau boneka) dari sebuah part.
function Combat.targetFrom(part: Instance): Model?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if CollectionService:HasTag(model, "Boneka") or Players:GetPlayerFromCharacter(model) then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

function Combat.targetsInRadius(pos: Vector3, radius: number): { Model }
	local ditemukan, hasil = {}, {}
	for _, part in workspace:GetPartBoundsInRadius(pos, radius) do
		local model = Combat.targetFrom(part)
		if model and not ditemukan[model] then
			ditemukan[model] = true
			table.insert(hasil, model)
		end
	end
	return hasil
end

-- Mengembalikan true jika sasaran benar-benar terkena.
function Combat.damage(attacker: Player, target: Model, amount: number): boolean
	local pos = target:GetPivot().Position
	local dealt = math.max(1, math.round(amount))

	if CollectionService:HasTag(target, "Boneka") then
		local darah = target:GetAttribute("Darah") :: number
		if darah <= 0 then
			return false
		end
		target:SetAttribute("Darah", darah - dealt)
		Feedback:FireClient(attacker, "Kerusakan", pos, dealt)
		Progress.add(attacker, math.min(dealt, darah) * XP_PER_KERUSAKAN)
		if darah - dealt <= 0 then
			tambahSkor(attacker, "Skor")
			Progress.add(attacker, XP_KALAH)
		end
		return true
	end

	local korban = Players:GetPlayerFromCharacter(target)
	if not korban or korban == attacker then
		return false
	end
	local penyerang = attacker.Character
	if diZonaAman(pos) or (penyerang and diZonaAman(penyerang:GetPivot().Position)) then
		return false
	end
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or target:FindFirstChildOfClass("ForceField") then
		return false
	end

	local perisai = target:GetAttribute("Perisai") :: number? or 0
	if perisai > 0 then
		local serap = math.min(perisai, dealt)
		target:SetAttribute("Perisai", perisai - serap)
		dealt -= serap
	end
	Feedback:FireClient(attacker, "Kerusakan", pos, dealt)
	if dealt > 0 then
		Progress.add(attacker, math.min(dealt, humanoid.Health) * XP_PER_KERUSAKAN)
		humanoid:TakeDamage(dealt)
		if humanoid.Health <= 0 then
			tambahSkor(attacker, "Skor")
			tambahSkor(attacker, "Duel")
			Progress.add(attacker, XP_KALAH * 2)
		end
	end
	return true
end

-- Fisika karakter dimiliki klien, jadi dorongan dikirim ke klien korban.
function Combat.push(target: Model, velocity: Vector3)
	local korban = Players:GetPlayerFromCharacter(target)
	if korban then
		Feedback:FireClient(korban, "Dorong", velocity)
	end
end

local tokenLambat: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any
function Combat.slow(target: Model, seconds: number)
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local token = (tokenLambat[humanoid] or 0) + 1
	tokenLambat[humanoid] = token
	if target:GetAttribute("Beku") then
		return
	end
	humanoid.WalkSpeed = WALK_SPEED * 0.45
	task.delay(seconds, function()
		if tokenLambat[humanoid] == token and not target:GetAttribute("Beku") then
			humanoid.WalkSpeed = WALK_SPEED
		end
	end)
end

-- Membekukan pemain di tempat. Mereka tetap bisa merapal mantra untuk melawan.
local tokenBeku: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any
local LOMPAT = 7.2
function Combat.freeze(target: Model, seconds: number)
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local token = (tokenBeku[humanoid] or 0) + 1
	tokenBeku[humanoid] = token
	target:SetAttribute("Beku", true)
	humanoid.WalkSpeed = 0
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 0
	task.delay(seconds, function()
		if tokenBeku[humanoid] == token then
			target:SetAttribute("Beku", nil)
			humanoid.WalkSpeed = WALK_SPEED
			humanoid.JumpHeight = LOMPAT
		end
	end)
end

return Combat
