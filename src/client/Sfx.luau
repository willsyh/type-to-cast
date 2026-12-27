-- Pemutar suara. Memakai SoundIds bila sudah diisi, jika belum memakai
-- beberapa suara bawaan yang ditumpuk dengan nada berbeda.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SoundIds = require(ReplicatedStorage.Shared.SoundIds)

local Sfx = {}

local LEDAK = "rbxasset://sounds/impact_explosion_03.mp3"
local BENTUR = "rbxasset://sounds/action_jump_land.mp3"
local DESIR = "rbxasset://sounds/action_swim.mp3"
local AIR = "rbxasset://sounds/impact_water.mp3"

-- { suara, volume, kecepatan, tunda }
local CADANGAN: { [string]: { { any } } } = {
	tik = { { BENTUR, 0.3, 2.2, 0 } },
	salah = { { BENTUR, 0.6, 0.6, 0 } },
	gagal = { { AIR, 0.5, 0.5, 0 }, { BENTUR, 0.6, 0.45, 0.08 } },
	rapal = { { AIR, 0.35, 2.2, 0 }, { DESIR, 0.5, 1.6, 0.03 } },
	buka = { { DESIR, 0.35, 1.9, 0 } },
	grimoire = { { DESIR, 0.6, 1.3, 0 }, { BENTUR, 0.5, 0.9, 0.1 }, { AIR, 0.25, 2.6, 0.25 } },
	ignis_lempar = { { DESIR, 0.7, 0.8, 0 }, { LEDAK, 0.15, 2.4, 0 } },
	ignis_ledak = { { LEDAK, 0.8, 1.2, 0 }, { BENTUR, 0.7, 0.5, 0 } },
	es_lempar = { { DESIR, 0.6, 1.8, 0 }, { AIR, 0.3, 2.6, 0 } },
	es_pecah = { { AIR, 0.5, 2.4, 0 }, { BENTUR, 0.7, 2, 0 }, { BENTUR, 0.4, 2.6, 0.06 } },
	angin = { { DESIR, 1, 0.6, 0 }, { DESIR, 0.6, 0.9, 0.12 } },
	duri = { { BENTUR, 0.8, 0.6, 0 }, { LEDAK, 0.15, 1.6, 0 } },
	perisai = { { AIR, 0.5, 1.8, 0 }, { AIR, 0.35, 2.4, 0.1 } },
	sembuh = { { AIR, 0.4, 1.5, 0 }, { AIR, 0.35, 1.9, 0.14 }, { AIR, 0.3, 2.25, 0.28 } },
	kedip = { { DESIR, 0.8, 1.4, 0 }, { DESIR, 0.5, 2.1, 0.08 } },
	petir = {
		{ LEDAK, 1.3, 1.9, 0 },
		{ BENTUR, 1, 2.4, 0 },
		{ LEDAK, 1.2, 0.8, 0.1 },
		{ LEDAK, 0.9, 0.4, 0.35 },
	},
	busur = { { DESIR, 1, 0.5, 0 }, { BENTUR, 0.6, 0.5, 0 }, { AIR, 0.4, 0.8, 0.3 } },
	busur_lepas = { { LEDAK, 1, 1.5, 0 }, { DESIR, 1, 1.7, 0 }, { BENTUR, 0.8, 1.2, 0 } },
	pelahap = {
		{ DESIR, 1, 0.35, 0 },
		{ LEDAK, 0.6, 0.35, 0.1 },
		{ DESIR, 0.9, 0.5, 0.9 },
		{ DESIR, 0.9, 0.7, 1.7 },
	},
	segel = { { AIR, 0.4, 1.2, 0 }, { AIR, 0.35, 1.8, 0.1 }, { AIR, 0.3, 2.4, 0.2 }, { DESIR, 0.6, 0.7, 0 } },
	pedang_besar = {
		{ BENTUR, 1.2, 0.8, 0 },
		{ LEDAK, 1.2, 0.8, 0 },
		{ AIR, 0.5, 2.6, 0.03 },
		{ LEDAK, 0.7, 0.4, 0.2 },
	},
	meteor_jatuh = { { DESIR, 1, 0.45, 0 }, { DESIR, 0.8, 0.6, 0.6 } },
	beku = {
		{ AIR, 0.6, 2.2, 0 },
		{ BENTUR, 0.8, 1.5, 0 },
		{ AIR, 0.5, 0.7, 0.05 },
		{ BENTUR, 0.5, 2.3, 0.15 },
	},
	serigala = { { AIR, 0.5, 1.2, 0 }, { DESIR, 0.8, 1.1, 0.05 }, { AIR, 0.4, 1.8, 0.2 } },
	naga = { { LEDAK, 0.5, 0.5, 0 }, { DESIR, 1, 0.5, 0 }, { DESIR, 0.7, 0.75, 0.3 } },
	pedang = { { BENTUR, 0.6, 1.7, 0 }, { AIR, 0.3, 2.8, 0 } },
	belah = {
		{ LEDAK, 1.4, 1.5, 0 },
		{ DESIR, 1, 0.4, 0 },
		{ LEDAK, 1.6, 0.5, 0.15 },
		{ LEDAK, 1, 0.35, 0.6 },
	},
	runtuh = { { BENTUR, 1, 0.45, 0 }, { LEDAK, 0.4, 0.8, 0.05 }, { BENTUR, 0.7, 0.6, 0.2 } },
	naik_level = {
		{ AIR, 0.5, 1.5, 0 },
		{ AIR, 0.5, 1.9, 0.12 },
		{ AIR, 0.5, 2.25, 0.24 },
		{ AIR, 0.6, 3, 0.4 },
	},
	meteor_ledak = { { LEDAK, 1.8, 0.7, 0 }, { LEDAK, 1, 0.45, 0.1 }, { BENTUR, 1, 0.4, 0 } },
}

local function putar(parent: Instance, id: string, volume: number, speed: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMinDistance = 20
	s.RollOffMaxDistance = 450
	s.Parent = parent
	s:Play()
end

-- pos nil = suara antarmuka (tanpa posisi). `nada` mengalikan kecepatan putar.
function Sfx.play(nama: string, pos: Vector3?, nada: number?)
	local parent: Instance = SoundService
	if pos then
		local at = Instance.new("Attachment")
		at.WorldPosition = pos
		at.Parent = workspace.Terrain
		parent = at
	else
		local wadah = Instance.new("Folder")
		wadah.Parent = SoundService
		parent = wadah
	end
	Debris:AddItem(parent, 7)

	-- Nada yang ditentukan (tangga nada ketikan) tidak diacak.
	local kali = nada or (0.93 + math.random() * 0.14)
	local id = (SoundIds :: any)[nama]
	if id and id ~= 0 then
		putar(parent, "rbxassetid://" .. id, 0.9, kali)
		return
	end
	for _, l in CADANGAN[nama] do
		if l[4] > 0 then
			task.delay(l[4], putar, parent, l[1], l[2], l[3] * kali)
		else
			putar(parent, l[1], l[2], l[3] * kali)
		end
	end
end

return Sfx
