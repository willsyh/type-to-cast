-- Menerima mantra dari klien, memvalidasinya, lalu menjalankan sihirnya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Spells = require(ReplicatedStorage.Shared.Spells)
local Typing = require(ReplicatedStorage.Shared.Typing)
local Level = require(ReplicatedStorage.Shared.Level)
local Combat = require(script.Parent.Combat)
local Destruction = require(script.Parent.Destruction)
local Progress = require(script.Parent.Progress)
local Shop = require(script.Parent.Shop)

local Remotes = ReplicatedStorage.Remotes
local SpellEffect = Remotes.SpellEffect

local SpellServer = {}

type Ctx = {
	player: Player,
	character: Model,
	root: BasePart,
	spell: Spells.Spell,
	aim: Vector3,
	power: number,
	level: number,
	area: number, -- pengali luas ledakan
}

local nextId = 0
local function newId(): number
	nextId += 1
	return nextId
end

local function rayParams(character: Model): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true
	return params
end

local function unitOr(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 0.01 then v.Unit else fallback
end

local function flatDirection(ctx: Ctx): Vector3
	local d = (ctx.aim - ctx.root.Position) * Vector3.new(1, 0, 1)
	return unitOr(d, unitOr(ctx.root.CFrame.LookVector * Vector3.new(1, 0, 1), Vector3.zAxis))
end

-- Titik di tanah yang dibidik, dibatasi jangkauan dan terhalang dinding.
local function groundPoint(ctx: Ctx, range: number): Vector3
	local origin = ctx.root.Position + Vector3.new(0, 2, 0)
	local arah = ctx.aim - origin
	local jauh = math.min(arah.Magnitude + 2, range)
	local vektor = unitOr(arah, ctx.root.CFrame.LookVector) * jauh
	local params = rayParams(ctx.character)
	local hit = workspace:Raycast(origin, vektor, params)
	if hit then
		return hit.Position + hit.Normal * 0.2
	end
	local ujung = origin + vektor
	local tanah = workspace:Raycast(ujung, Vector3.new(0, -300, 0), params)
	return if tanah then tanah.Position else ujung
end

local function explode(ctx: Ctx, pos: Vector3, radiusDasar: number, dorong: number)
	local radius = radiusDasar * ctx.area
	if ctx.level >= Level.RUNTUH then
		-- Makin tinggi level, makin besar bagian bangunan yang ikut runtuh.
		Destruction.blast(pos, radius * (0.45 + 0.09 * (ctx.level - Level.RUNTUH)))
	end
	for _, target in Combat.targetsInRadius(pos, radius) do
		local tpos = target:GetPivot().Position
		local jauh = math.clamp((tpos - pos).Magnitude / radius, 0, 1)
		local kena = Combat.damage(ctx.player, target, ctx.spell.kerusakan * ctx.power * (1 - 0.5 * jauh))
		if kena and dorong > 0 then
			local arah = unitOr((tpos - pos) * Vector3.new(1, 0, 1), Vector3.zAxis)
			Combat.push(target, arah * dorong + Vector3.new(0, dorong * 0.7, 0))
		end
	end
end

local function projectile(ctx: Ctx, speed: number, size: number, onHit: (Vector3, Instance?) -> ())
	local id = newId()
	local asal = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local arah = unitOr(ctx.aim - asal, ctx.root.CFrame.LookVector)
	local params = rayParams(ctx.character)
	SpellEffect:FireAllClients("Proyektil", {
		id = id,
		spell = ctx.spell.id,
		asal = asal,
		arah = arah,
		kecepatan = speed,
		jarak = ctx.spell.jarak,
	})

	local pos, tempuh = asal, 0
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt)
		local langkah = math.min(speed * dt, ctx.spell.jarak - tempuh)
		local hit = workspace:Spherecast(pos, size, arah * langkah, params)
			or workspace:Raycast(pos, arah * (langkah + size), params)
		pos += arah * langkah
		tempuh += langkah
		if hit or tempuh >= ctx.spell.jarak - 0.01 then
			conn:Disconnect()
			local titik = if hit then hit.Position else pos
			SpellEffect:FireAllClients(
				"Benturan",
				{ id = id, spell = ctx.spell.id, pos = titik, skala = ctx.area }
			)
			onHit(titik, if hit then hit.Instance else nil)
		end
	end)
end

local cast: { [string]: (Ctx) -> () } = {}

function cast.Ignis(ctx)
	projectile(ctx, 110, 0.9, function(pos)
		explode(ctx, pos, 11, 38)
	end)
end

function cast.Glacies(ctx)
	projectile(ctx, 210, 0.6, function(_, inst)
		local target = inst and Combat.targetFrom(inst)
		if target and Combat.damage(ctx.player, target, ctx.spell.kerusakan * ctx.power) then
			Combat.slow(target, 3)
		end
	end)
end

function cast.Ventus(ctx)
	local arah = flatDirection(ctx)
	local asal = ctx.root.Position
	SpellEffect:FireAllClients("Angin", { pos = asal, arah = arah })
	for _, target in Combat.targetsInRadius(asal, ctx.spell.jarak) do
		local ke = (target:GetPivot().Position - asal) * Vector3.new(1, 0, 1)
		if target ~= ctx.character and unitOr(ke, arah):Dot(arah) > 0.6 then
			if Combat.damage(ctx.player, target, ctx.spell.kerusakan * ctx.power) then
				Combat.push(target, arah * 95 + Vector3.new(0, 45, 0))
			end
		end
	end
end

function cast.Terra(ctx)
	local arah = flatDirection(ctx)
	local params = rayParams(ctx.character)
	local titik = {}
	local y = ctx.root.Position.Y
	for i = 1, 9 do
		local p = ctx.root.Position + arah * (i * 7)
		local hit = workspace:Raycast(Vector3.new(p.X, y + 12, p.Z), Vector3.new(0, -40, 0), params)
		if not hit then
			break
		end
		y = hit.Position.Y + 3
		table.insert(titik, hit.Position)
	end
	SpellEffect:FireAllClients("Duri", { titik = titik, arah = arah })
	local sudahKena = {}
	for i, p in titik do
		task.delay(0.1 + i * 0.07, function()
			for _, target in Combat.targetsInRadius(p, 6) do
				if not sudahKena[target] and target ~= ctx.character then
					sudahKena[target] = true
					if Combat.damage(ctx.player, target, ctx.spell.kerusakan * ctx.power) then
						Combat.push(target, Vector3.new(0, 62, 0))
					end
				end
			end
		end)
	end
end

local tokenPerisai: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
function cast.Aegis(ctx)
	local character = ctx.character
	local token = newId()
	tokenPerisai[character] = token
	character:SetAttribute("Perisai", 60 * ctx.power)
	SpellEffect:FireAllClients("Perisai", { character = character, lama = 8 })
	task.delay(8, function()
		if tokenPerisai[character] == token then
			character:SetAttribute("Perisai", 0)
		end
	end)
end

function cast.Sanare(ctx)
	local pos = ctx.root.Position
	SpellEffect:FireAllClients("Sembuh", { pos = pos })
	for _, target in Combat.targetsInRadius(pos, ctx.spell.jarak) do
		local humanoid = target:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 40 * ctx.power)
		end
	end
end

function cast.Umbra(ctx)
	local params = rayParams(ctx.character)
	local asal = ctx.root.Position
	local ke = ctx.aim - asal
	local vektor = unitOr(ke, ctx.root.CFrame.LookVector) * math.min(ke.Magnitude, ctx.spell.jarak)
	local hit = workspace:Raycast(asal, vektor, params)
	local tujuan = if hit then hit.Position + hit.Normal * 3 else asal + vektor
	local tanah = workspace:Raycast(tujuan + Vector3.new(0, 1, 0), Vector3.new(0, -200, 0), params)
	if not tanah then
		return
	end
	tujuan = Vector3.new(tujuan.X, math.max(tujuan.Y, tanah.Position.Y + 3.2), tujuan.Z)
	SpellEffect:FireAllClients("Kedip", { dari = asal, ke = tujuan })
	ctx.character:PivotTo(CFrame.lookAlong(tujuan, flatDirection(ctx)))
end

function cast.Fulgur(ctx)
	local pos = groundPoint(ctx, ctx.spell.jarak)
	SpellEffect:FireAllClients("Petir", { pos = pos, tunda = 0.9, skala = ctx.area })
	task.delay(0.9, explode, ctx, pos, 14, 40)
end

function cast.Meteora(ctx)
	local pos = groundPoint(ctx, ctx.spell.jarak)
	SpellEffect:FireAllClients("Meteor", { pos = pos, tunda = 1.6, radius = 24 * ctx.area, skala = ctx.area })
	task.delay(1.6, function()
		explode(ctx, pos, 24, 85)
		if ctx.level >= Level.KAWAH then
			Destruction.crater(pos, 11 + 3 * (ctx.level - Level.KAWAH))
		end
	end)
end

function cast.Scindo(ctx)
	local arah = flatDirection(ctx)
	local kaki = ctx.root.Position - Vector3.new(0, 3, 0)
	-- Belahan tumbuh bersama level grimoire.
	local panjang = ctx.spell.jarak + 20 * (ctx.level - 1)
	local separuh = 5 + 0.8 * (ctx.level - 1)
	local KECEPATAN, TUNDA = 260, 0.6
	SpellEffect:FireAllClients("Belah", {
		pos = kaki,
		arah = arah,
		panjang = panjang,
		separuh = separuh,
		kecepatan = KECEPATAN,
		tunda = TUNDA,
	})
	task.delay(TUNDA, Destruction.cleave, kaki, arah, panjang, separuh, KECEPATAN)

	local samping = Vector3.new(-arah.Z, 0, arah.X)
	local sasaran: { Model } = CollectionService:GetTagged("Boneka") :: any
	for _, p in Players:GetPlayers() do
		if p ~= ctx.player and p.Character then
			table.insert(sasaran, p.Character)
		end
	end
	for _, target in sasaran do
		local d = target:GetPivot().Position - kaki
		local s = d:Dot(arah)
		if
			s > 0
			and s < panjang
			and math.abs(d:Dot(samping)) < separuh + 2
			and target:IsDescendantOf(workspace)
		then
			task.delay(
				TUNDA + s / KECEPATAN,
				Combat.damage,
				ctx.player,
				target,
				ctx.spell.kerusakan * ctx.power
			)
		end
	end
end

function cast.Praesidium(ctx)
	local LANGKAH, KECEPATAN = 5, 75
	local arah = flatDirection(ctx)
	local params = rayParams(ctx.character)
	local titik = {}
	local y = ctx.root.Position.Y
	for i = 1, ctx.spell.jarak // LANGKAH do
		local p = ctx.root.Position + arah * (i * LANGKAH)
		local hit = workspace:Raycast(Vector3.new(p.X, y + 9, p.Z), Vector3.new(0, -40, 0), params)
		if not hit then
			break
		end
		y = hit.Position.Y + 3
		table.insert(titik, hit.Position)
	end
	SpellEffect:FireAllClients("Serigala", { titik = titik, arah = arah, kecepatan = KECEPATAN })
	local sudahKena = {}
	for i, p in titik do
		task.delay(i * LANGKAH / KECEPATAN, function()
			for _, target in Combat.targetsInRadius(p, 7 * ctx.area) do
				if not sudahKena[target] and target ~= ctx.character then
					sudahKena[target] = true
					if Combat.damage(ctx.player, target, ctx.spell.kerusakan * ctx.power) then
						Combat.push(target, arah * 60 + Vector3.new(0, 40, 0))
					end
				end
			end
		end)
	end
end

function cast.Draco(ctx)
	projectile(ctx, 85, 1.8, function(pos)
		explode(ctx, pos, 17, 55)
	end)
end

function cast.Mille(ctx)
	local JUMLAH = 18
	local pusat = groundPoint(ctx, ctx.spell.jarak)
	local radius = 15 * ctx.area
	local params = rayParams(ctx.character)
	local titik = {}
	for i = 1, JUMLAH do
		-- Sudut emas menyebar pedang merata di seluruh lingkaran.
		local a, r = i * 2.39996, radius * math.sqrt((i - 0.5) / JUMLAH)
		local p = pusat + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local hit = workspace:Raycast(p + Vector3.new(0, 14, 0), Vector3.new(0, -60, 0), params)
		titik[i] = if hit then hit.Position else p
	end
	local AWAL, SELA = 0.6, 0.07
	SpellEffect:FireAllClients("Pedang", { pos = pusat, titik = titik, awal = AWAL, sela = SELA })
	-- Pedang raksasa penutup di tengah lingkaran.
	task.delay(AWAL + (JUMLAH + 4) * SELA, explode, ctx, pusat, 10, 40)
	for i, p in titik do
		task.delay(AWAL + i * SELA, function()
			for _, target in Combat.targetsInRadius(p, 6) do
				Combat.damage(ctx.player, target, ctx.spell.kerusakan * ctx.power)
			end
		end)
	end
end

function cast.Hiems(ctx)
	local TUNDA, LAMA = 0.6, 3
	local pos = groundPoint(ctx, ctx.spell.jarak)
	local radius = 24 * ctx.area
	SpellEffect:FireAllClients("Beku", { pos = pos, radius = radius, tunda = TUNDA, lama = LAMA })
	task.delay(TUNDA, function()
		for _, target in Combat.targetsInRadius(pos, radius) do
			if Combat.damage(ctx.player, target, ctx.spell.kerusakan * ctx.power) then
				Combat.freeze(target, LAMA)
				SpellEffect:FireAllClients("Terkurung", { target = target, lama = LAMA })
			end
		end
	end)
end

function cast.Arcus(ctx)
	local TUNDA = 0.8
	local arah = unitOr(ctx.aim - ctx.root.Position, ctx.root.CFrame.LookVector)
	SpellEffect:FireAllClients("Busur", { character = ctx.character, arah = arah, tunda = TUNDA })
	task.delay(TUNDA, function()
		local humanoid = ctx.character:FindFirstChildOfClass("Humanoid")
		if not ctx.root:IsDescendantOf(workspace) or not humanoid or humanoid.Health <= 0 then
			return
		end
		projectile(ctx, 230, 1.6, function(pos)
			explode(ctx, pos, 14, 60)
		end)
	end)
end

function cast.Vorax(ctx)
	local DENYUT, SELA = 8, 0.3
	local pos = groundPoint(ctx, ctx.spell.jarak)
	local radius = 22 * ctx.area
	SpellEffect:FireAllClients("Pelahap", { pos = pos, radius = radius, lama = DENYUT * SELA })
	for i = 1, DENYUT - 1 do
		task.delay(i * SELA, function()
			for _, target in Combat.targetsInRadius(pos, radius) do
				-- damage() menolak zona aman dan perapal sendiri, jadi tarikan ikut aturan itu.
				if Combat.damage(ctx.player, target, ctx.spell.kerusakan * ctx.power * 0.1) then
					target:SetAttribute("Perisai", 0)
					local ke = (pos - target:GetPivot().Position) * Vector3.new(1, 0, 1)
					Combat.push(
						target,
						unitOr(ke, Vector3.zero) * math.min(34, ke.Magnitude * 3) + Vector3.new(0, 8, 0)
					)
				end
			end
		end)
	end
	task.delay(DENYUT * SELA, explode, ctx, pos, 16, 65)
end

local function angkaSah(v: Vector3): boolean
	return v == v and v.Magnitude < 1e5
end

local siap: { [Player]: { [string]: number } } = {}
local terakhir: { [Player]: number } = {}

-- Mantra hanya sah jika grimoire sudah terbuka sekurangnya selama ini (detik).
local LAMA_BUKA = 0.35
local dibuka: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function onGrimoire(player: Player, buka: unknown)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if type(buka) ~= "boolean" or not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	if buka and character:GetAttribute("Grimoire") ~= true then
		dibuka[character] = os.clock()
	end
	character:SetAttribute("Grimoire", buka)
end

local function onCast(player: Player, spellId: unknown, teks: unknown, aim: unknown, sempurna: unknown)
	if type(spellId) ~= "string" or type(teks) ~= "string" or #teks > 80 then
		return
	end
	if typeof(aim) ~= "Vector3" or not angkaSah(aim) then
		return
	end
	local spell = Spells.byId[spellId]
	if not spell or Typing.normalize(teks) ~= spell.mantra then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end

	local now = os.clock()
	if character:GetAttribute("Grimoire") ~= true or now - (dibuka[character] or now) < LAMA_BUKA then
		return
	end
	local level = Progress.level(player)
	local mencoba = spell.premium and not Shop.owns(player, spellId)
	if mencoba and not Shop.hasTrial(player, spellId) then
		return
	end
	local jeda = siap[player] or {}
	siap[player] = jeda
	-- Toleransi 0,25 detik untuk selisih jaringan.
	if now < (jeda[spellId] or 0) - 0.25 then
		return
	end
	if now - (terakhir[player] or 0) < #spell.mantra * Typing.DETIK_PER_HURUF_MIN then
		return
	end
	jeda[spellId] = now + spell.jeda
	terakhir[player] = now
	if mencoba then
		Shop.useTrial(player, spellId)
	end

	Combat.tambahSkor(player, "Mantra")
	-- Mantra panjang lebih sulit, jadi memberi XP lebih banyak.
	Progress.add(player, #spell.mantra * (if sempurna == true then 0.9 else 0.6))
	SpellEffect:FireAllClients("Lingkaran", { character = character, spell = spellId })
	-- `sempurna` dilaporkan klien; efek curangnya dibatasi pada bonus 25%.
	cast[spellId]({
		player = player,
		character = character,
		root = root,
		spell = spell,
		aim = aim,
		power = Level.power(level) * (if sempurna == true then Typing.BONUS_SEMPURNA else 1),
		level = level,
		area = Level.area(level),
	})
end

function SpellServer.start()
	Remotes.CastSpell.OnServerEvent:Connect(onCast)
	Remotes.Grimoire.OnServerEvent:Connect(onGrimoire)
	Players.PlayerRemoving:Connect(function(player)
		siap[player] = nil
		terakhir[player] = nil
	end)
end

return SpellServer
