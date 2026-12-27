-- Koreografi mantra premium. Tiap mantra punya tiga babak: mengumpulkan tenaga,
-- hantaman, lalu sisa yang mereda. Hanya tampilan; kerusakan dihitung server.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Spells = require(ReplicatedStorage.Shared.Spells)
local Alat = require(script.Parent.EfekAlat)
local Quality = require(script.Parent.Quality)
local Rakitan = require(script.Parent.Rakitan)
local Sfx = require(script.Parent.Sfx)

local part, tween, cubes, ring, emitter = Alat.part, Alat.tween, Alat.cubes, Alat.ring, Alat.emitter
local smoke, flash, shake, gerak, membal = Alat.smoke, Alat.flash, Alat.shake, Alat.gerak, Alat.membal
local segel, bara, inti, jejakCahaya, listrik =
	Alat.segel, Alat.bara, Alat.inti, Alat.jejakCahaya, Alat.listrik
local folder, proyektil, hentikan = Alat.folder, Alat.proyektil, Alat.hentikan
local PUTIH, BATU, TEKSTUR_API, TEKSTUR_KILAU = Alat.PUTIH, Alat.BATU, Alat.TEKSTUR_API, Alat.TEKSTUR_KILAU

local rng = Random.new()
local Premium = {}
local handlers: { [string]: (any) -> () } = {}
Premium.handlers = handlers

local function naik(y: number): Vector3
	return Vector3.new(0, y, 0)
end

-- Titik acak di lingkaran.
local function acakLingkar(pos: Vector3, radius: number): Vector3
	local a, r = rng:NextNumber(0, math.pi * 2), radius * math.sqrt(rng:NextNumber())
	return pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

local function api(induk: BasePart, warna: Color3, rate: number, ukuran: number)
	return emitter(induk, TEKSTUR_API, warna, {
		Rate = rate,
		Speed = NumberRange.new(2, 8),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.35, 0.9),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-90, 90),
		Size = NumberSequence.new(ukuran, 0),
	})
end

local function serbuk(induk: BasePart, warna: Color3, rate: number, ukuran: number)
	return emitter(induk, TEKSTUR_KILAU, warna, {
		Rate = rate,
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.6, 1.3),
		Size = NumberSequence.new(ukuran, 0),
	})
end

-- Semburan api yang mencuat dari tanah.
local function semburan(pos: Vector3, warna: Color3, tinggi: number)
	local p = Alat.tanah(pos)
	for i = 1, 3 do
		local l = 3.4 - i * 0.8
		local t = tinggi * (0.5 + i * 0.17)
		local cf = CFrame.new(p) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), i, rng:NextNumber(-0.15, 0.15))
		local b =
			part(Vector3.new(l, 0.2, l), cf, warna:Lerp(Color3.fromRGB(255, 240, 170), i / 3.2), nil, 0.15)
		tween(b, 0.16, { Size = Vector3.new(l, t, l), CFrame = cf * CFrame.new(0, t / 2, 0) })
		task.delay(0.2, tween, b, 0.4, {
			Size = Vector3.new(0.1, t * 1.3, 0.1),
			CFrame = cf * CFrame.new(0, t, 0),
			Transparency = 1,
		})
		Debris:AddItem(b, 0.62)
	end
end

-- Penyihir premium dikelilingi pilinan cahaya saat merapal.
function Premium.aura(character: Model, warna: Color3)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	Alat.heliks(function()
		return root.Position - naik(2.8)
	end, warna, 4.2, 11, 1)
	ring(root.Position - naik(2.3), warna, 11, 0.5, 1.1)
	bara(root.Position - naik(2), warna, 6, 0.7)
	flash(root.Position, warna, 22, 1.6, 0.7)
end

---------------------------------------------------------------- Naga Api

local function naga(d)
	local warna = Spells.byId.Draco.warna
	local RUAS, JARAK, BESAR = 16, 3.3, 1.65
	local model = Instance.new("Folder")
	model.Parent = folder
	local awal = CFrame.lookAlong(d.asal, d.arah)
	local kepala = Rakitan.baru("NagaKepala", awal, BESAR, model)
	local sayap = {
		{ r = Rakitan.baru("NagaSayapKanan", awal, BESAR * 1.25, model), x = 1 },
		{ r = Rakitan.baru("NagaSayapKiri", awal, BESAR * 1.25, model), x = -1 },
	}
	local ruas = {}
	for i = 1, RUAS do
		ruas[i] = Rakitan.baru("NagaRuas", awal, BESAR * (1.08 - 0.88 * i / RUAS), model)
	end
	local pusat = inti(awal, warna, 50, 7)
	jejakCahaya(pusat, warna, 6, 0.9)
	api(pusat, warna, 120, 5)
	-- Dua bola api mengorbit badan dan meninggalkan pita berpilin.
	local pengiring = {}
	for i = 1, 2 do
		pengiring[i] = part(Vector3.one * 1.1, awal, Color3.fromRGB(255, 214, 120))
		pengiring[i].Parent = model
		jejakCahaya(pengiring[i], warna, 1.8, 0.55)
	end

	Alat.suasana(d.asal, warna, 0.1, 1.4)
	for i = 1, 3 do
		local gerbang = awal * CFrame.new(0, 0, -3 - i * 5)
		segel(gerbang * CFrame.Angles(math.pi / 2, 0, 0), warna, 5 + i * 2, 0.5 + i * 0.12)
	end
	Alat.dorongKamera(d.asal, 0.5)
	Sfx.play("segel", d.asal)
	Sfx.play("naga", d.asal)

	local function jejak(s: number): Vector3
		-- Liukan mengecil di dekat penyihir supaya naga keluar dari tangannya.
		local lebar = 4.6 * math.min(1, math.max(0, s) / 22)
		return (awal * CFrame.new(
			math.sin(s * 0.16) * lebar,
			math.cos(s * 0.13) * lebar * 0.7 + lebar * 0.4,
			-math.max(0, s)
		)).Position
	end
	local function posisi(s: number): CFrame
		-- Ruas yang belum keluar dari segel disembunyikan jauh di bawah tanah.
		if s < 0 then
			return CFrame.new(d.asal - naik(400))
		end
		return CFrame.lookAt(jejak(s), jejak(s + 1.5))
	end
	local t, cincin = 0, 14
	local conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local s = math.min(t * d.kecepatan, d.jarak)
		local cf = posisi(s)
		kepala:pose(cf)
		pusat.CFrame = cf
		for i, b in ruas do
			b:pose(posisi(s - 1.6 - i * JARAK) * CFrame.Angles(0, 0, math.sin(t * 6 - i * 0.6) * 0.25))
		end
		local pundak = posisi(s - 1.6 - 2 * JARAK)
		for _, w in sayap do
			w.r:pose(
				pundak
					* CFrame.new(w.x * 2, 1.4, 0)
					* CFrame.Angles(0, 0, w.x * (0.2 + math.sin(t * 8) * 0.75))
			)
		end
		local tengah = posisi(s - 6)
		for i, p in pengiring do
			p.CFrame = tengah * CFrame.Angles(0, 0, t * 11 + i * math.pi) * CFrame.new(0, 5.5, 0)
		end
		if s > cincin then
			cincin += 17
			Alat.cincinTegak(cf, warna, 11, 0.5, 1)
			semburan(cf.Position, warna, 9)
		end
		if t * d.kecepatan > d.jarak + d.kecepatan then
			hentikan(d.id)
		end
	end)
	proyektil[d.id] = { part = pusat, conn = conn, model = model }
end

---------------------------------------------------------------- Busur Iblis

-- Panah turun dari ketinggian busur ke garis tembak yang sebenarnya.
local function panahIblis(d)
	local warna = Spells.byId.Arcus.warna
	local model = Instance.new("Folder")
	model.Parent = folder
	local awal = CFrame.lookAlong(d.asal, d.arah)
	local panah = Rakitan.baru("PanahIblis", awal, 1.5, model)
	local pusat = inti(awal, warna, 55, 8)
	jejakCahaya(pusat, warna, 8, 0.6)
	api(pusat, warna, 130, 4.4)
	local pita = {}
	for i = 1, 3 do
		pita[i] = part(Vector3.one * 0.8, awal, warna:Lerp(PUTIH, 0.5))
		pita[i].Parent = model
		jejakCahaya(pita[i], warna, 1.4, 0.45)
	end
	Sfx.play("busur_lepas", d.asal)
	Alat.dorongKamera(d.asal, 0.9)
	shake(d.asal, 0.6)
	Alat.cincinTegak(awal + naik(6), warna, 20, 0.5, 1.4)
	local t, cincin = 0, 10
	local conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local jauh = math.min(t * d.kecepatan, d.jarak)
		local cf = CFrame.lookAlong(d.asal + d.arah * jauh, d.arah) + naik(6 * math.max(0, 1 - jauh / 45))
		panah:pose(cf * CFrame.Angles(0, 0, t * 14))
		pusat.CFrame = cf
		for i, p in pita do
			p.CFrame = cf * CFrame.Angles(0, 0, t * 24 + i * math.pi * 2 / 3) * CFrame.new(0, 3.6, 0)
		end
		if jauh > cincin then
			cincin += 26
			Alat.cincinTegak(cf, warna, 13, 0.55, 1.1)
		end
		if t * d.kecepatan > d.jarak + d.kecepatan then
			hentikan(d.id)
		end
	end)
	proyektil[d.id] = { part = pusat, conn = conn, model = model }
end

function handlers.Busur(d)
	local root = d.character and d.character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local warna = Spells.byId.Arcus.warna
	local function posisi(): CFrame
		return CFrame.lookAlong(root.Position + naik(9) + d.arah * 4, d.arah)
	end
	local busur = Rakitan.baru("BusurIblis", posisi(), 0.05, folder)
	local panah = Rakitan.baru("PanahIblis", posisi(), 0.05, folder)
	local pusat = inti(posisi(), warna, 36, 2)
	-- Tenaga terkumpul ke ujung panah.
	emitter(pusat, TEKSTUR_KILAU, warna, {
		Rate = 160,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Speed = NumberRange.new(12, 22),
		Lifetime = NumberRange.new(0.3, 0.6),
		Size = NumberSequence.new(1.6, 0),
	})
	pusat.Size = Vector3.one * 20
	Alat.suasana(root.Position, Color3.fromRGB(255, 90, 150), 0.16, d.tunda + 1)
	-- Deretan gerbang segel yang akan ditembus panah.
	for i = 1, 3 do
		task.delay((i - 1) * d.tunda * 0.18, function()
			segel(
				posisi() * CFrame.new(0, 0, -4 - i * 7) * CFrame.Angles(math.pi / 2, 0, 0),
				warna,
				13 - i * 2.6,
				d.tunda * (1.2 - i * 0.12)
			)
		end)
	end
	segel(CFrame.new(root.Position - naik(2.4)), warna, 12, d.tunda + 0.2)
	Alat.batuMelayang(root.Position, 15, d.tunda)
	Alat.retakan(root.Position, 13, warna, d.tunda + 0.5)
	Sfx.play("segel", root.Position)
	Sfx.play("busur", root.Position)
	local sambar = 0
	gerak(d.tunda, function(t)
		local cf = posisi()
		local s = 1.3 * math.max(0.04, membal(t / 0.4))
		busur:pose(cf, s)
		-- Panah mundur mengikuti tarikan tali, bergetar menjelang lepas.
		local getar = math.noise(t * 40) * 0.4 * t / d.tunda
		panah:pose(cf * CFrame.new(getar, getar, 3 * t / d.tunda), s)
		pusat.CFrame = cf
		if t > sambar then
			sambar = t + 0.09
			local a = rng:NextNumber(0, math.pi * 2)
			listrik(
				(cf * CFrame.new(0, (if rng:NextNumber() < 0.5 then -14 else 14), 3)).Position,
				(cf * CFrame.new(math.cos(a) * 2, math.sin(a) * 2, -11)).Position,
				warna,
				0.45,
				0.18
			)
		end
	end, function()
		panah:hancur()
		pusat:Destroy()
		busur:pudar(0.45)
		Alat.kilatLayar(root.Position, warna, 0.14)
		Alat.gelombangTanah(root.Position - naik(3), 20, 0.3, 3.5)
	end)
end

-- Kepala iblis menyembul dari ledakan, menganga ke arah kamera, lalu menghilang.
local function tengkorak(pos: Vector3, besar: number)
	local ke = (workspace.CurrentCamera.CFrame.Position - pos) * Vector3.new(1, 0, 1)
	local arah = if ke.Magnitude > 1 then ke.Unit else Vector3.zAxis
	local r = Rakitan.baru("TengkorakIblis", CFrame.new(pos), 0.05, folder)
	local LAMA = 1.25
	gerak(LAMA, function(t)
		local x = membal(t / 0.32)
		r:pose(
			CFrame.lookAlong(pos + naik(3 + 13 * besar * x), arah)
				* CFrame.Angles(math.sin(t * 34) * 0.03 + 0.12, 0, math.sin(t * 27) * 0.03),
			besar * math.max(0.04, x)
		)
	end, function()
		r:pudar(0.35)
	end)
end

function handlers.Proyektil(d)
	if d.spell == "Draco" then
		naga(d)
	else
		panahIblis(d)
	end
end

function handlers.Benturan(d)
	hentikan(d.id)
	local warna = Spells.byId[d.spell].warna
	if d.spell == "Draco" then
		local ORANYE = Color3.fromRGB(255, 130, 40)
		local radius = 17 * d.skala
		Alat.suasana(d.pos, ORANYE, 0.08, 1.2)
		Alat.hantaman(d.pos, warna, radius)
		cubes(d.pos, warna, 36, 60 * d.skala, 2.4)
		bara(d.pos, ORANYE, radius, 2, TEKSTUR_API, 6)
		-- Pusaran api berdiri di titik ledakan, dikelilingi semburan.
		for i = 1, 2 do
			Alat.heliks(function()
				return d.pos
			end, if i == 1 then warna else Color3.fromRGB(255, 206, 90), 5 + i * 3.5, 34, 1.3)
		end
		for i = 1, 10 do
			task.delay(0.12 + i * 0.05, function()
				local a = i / 10 * math.pi * 2
				semburan(d.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.9, warna, 17)
			end)
		end
		smoke(d.pos, 18, 9)
		Sfx.play("ignis_ledak", d.pos, 0.8)
	else
		Alat.suasana(d.pos, Color3.fromRGB(255, 90, 150), 0.14, 1.4)
		Alat.hantaman(d.pos, warna, 15 * d.skala)
		tengkorak(d.pos, 1.5 * d.skala)
		bara(d.pos, warna, 13 * d.skala, 1.6, TEKSTUR_API, 6)
		cubes(d.pos, warna, 28, 58 * d.skala, 2)
		cubes(d.pos, Color3.fromRGB(30, 10, 34), 16, 44, 2.2, Enum.Material.Basalt)
		Sfx.play("meteor_ledak", d.pos, 1.4)
	end
	shake(d.pos, 0.95)
end

---------------------------------------------------------------- Cincin Pelahap

function handlers.Pelahap(d)
	local warna = Spells.byId.Vorax.warna
	local HITAM = Color3.fromRGB(8, 3, 14)
	local dasar = CFrame.new(d.pos + naik(0.9))
	local langit = d.pos + naik(15)
	local cincin = Rakitan.baru("CincinPelahap", dasar, 0.05, folder)
	local bola = {}
	for i = 1, 3 do
		bola[i] = part(
			Vector3.one,
			CFrame.new(langit),
			if i == 3 then warna else HITAM,
			if i == 3 then Enum.Material.ForceField else Enum.Material.SmoothPlastic
		)
	end
	-- Piringan cahaya miring yang mengitari lubang hampa.
	local piringan, tujuan = {}, {}
	for i = 1, Quality.count(90) do
		piringan[i] = {
			r = 8.5 + (i % 5) * 1.7 + rng:NextNumber(0, 0.8),
			a = i * 2.39996,
			y = rng:NextNumber(-0.3, 0.3),
		}
		local pijar = (i % 5) / 4
		piringan[i].p = part(
			Vector3.new(rng:NextNumber(1.4, 3.4), 0.28, 0.6),
			CFrame.new(langit),
			Color3.fromRGB(255, 226, 255):Lerp(warna, pijar)
		)
	end
	local balok = {}
	for i, k in piringan do
		balok[i] = k.p
	end
	local pusat = inti(CFrame.new(langit), warna, 60, 6)
	Alat.suasana(d.pos, Color3.fromRGB(170, 110, 255), 0.2, d.lama)
	segel(dasar, warna, d.radius, d.lama)
	Alat.batuMelayang(d.pos, d.radius, d.lama * 0.92, langit)
	Alat.retakan(d.pos, d.radius, warna, d.lama)
	Sfx.play("segel", d.pos)
	Sfx.play("pelahap", d.pos)
	shake(d.pos, 0.45)

	local berikut, sambar, menguncup = 0, 0.3, false
	gerak(d.lama, function(t)
		local x = t / d.lama
		cincin:pose(dasar * CFrame.Angles(0, -t * 2.5, 0), 1.7 * math.max(0.03, membal(t / 0.4)))
		-- Mengembang, lalu mengempis tepat sebelum meledak.
		local kuncup = if x > 0.86 then math.max(0.05, (1 - x) / 0.14) else 1
		local buka = membal(t / 0.5) * kuncup
		local s = 10 * buka + math.sin(t * 18) * 0.35
		for i, b in bola do
			b.Size = Vector3.one * math.max(0.2, s * (if i == 3 then 1.5 else 1))
			b.CFrame = CFrame.new(langit) * CFrame.Angles(t * (2 + i), t * 3 + i * 0.8, i)
		end
		local bidang = CFrame.new(langit) * CFrame.Angles(0.42, 0, 0.3)
		for i, k in piringan do
			local a = k.a + t * 46 / k.r
			tujuan[i] = bidang * CFrame.Angles(0, a, 0) * CFrame.new(0, k.y, k.r * math.max(0.05, buka))
		end
		workspace:BulkMoveTo(balok, tujuan, Enum.BulkMoveMode.FireCFrameChanged)
		if x > 0.84 and not menguncup then
			menguncup = true
			Alat.kubah(d.pos, warna, d.radius, d.lama * 0.16, true)
		end
		if t > sambar and x < 0.85 then
			sambar = t + 0.14
			listrik(langit, Alat.tanah(acakLingkar(d.pos, d.radius)), warna, 0.6, 0.25)
		end
		if t < berikut or x > 0.85 then
			return
		end
		berikut = t + 0.05
		for _ = 1, Quality.count(5) do
			local a = rng:NextNumber(0, math.pi * 2)
			local tepi = d.pos
				+ Vector3.new(math.cos(a) * d.radius, rng:NextNumber(0, 6), math.sin(a) * d.radius)
			local p = part(
				Vector3.new(0.5, 0.5, rng:NextNumber(3, 7)),
				CFrame.lookAt(tepi, langit),
				warna:Lerp(PUTIH, rng:NextNumber(0, 0.6))
			)
			tween(
				p,
				0.45,
				{ CFrame = CFrame.lookAt(langit, langit + (langit - tepi)), Size = Vector3.one * 0.2 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Debris:AddItem(p, 0.45)
		end
	end, function()
		cincin:pudar(0.4)
		pusat:Destroy()
		for _, b in bola do
			b:Destroy()
		end
		for _, b in balok do
			-- Piringan terlempar keluar oleh ledakan.
			local keluar = (b.Position - langit).Unit
			if keluar ~= keluar then
				keluar = Vector3.yAxis
			end
			tween(b, 0.6, {
				CFrame = CFrame.lookAlong(langit + keluar * rng:NextNumber(25, 48), keluar),
				Size = Vector3.new(0.15, 0.15, 7),
				Transparency = 1,
			}, Enum.EasingStyle.Quart)
			Debris:AddItem(b, 0.6)
		end
		Alat.hantaman(d.pos, warna, d.radius * 0.85, 8)
		Alat.kubah(langit, PUTIH, 13, 0.4)
		cubes(langit, warna, 34, 62, 1.9)
		cubes(langit, HITAM, 18, 48, 2.4, Enum.Material.SmoothPlastic)
		Sfx.play("meteor_ledak", d.pos, 1.25)
		shake(d.pos, 1)
	end)
end

---------------------------------------------------------------- Zaman Es

function handlers.Beku(d)
	local warna = Spells.byId.Hiems.warna
	local sampai = d.tunda + d.lama
	Alat.suasana(d.pos, Color3.fromRGB(150, 205, 255), 0.1, sampai)
	Sfx.play("segel", d.pos)
	Sfx.play("beku", d.pos)

	-- Lantai es merambat dari tengah.
	local n = Quality.count(60)
	for i = 1, n do
		local a, r = i * 2.39996, d.radius * math.sqrt((i - 0.5) / n)
		local s = rng:NextNumber(5, 8.5)
		local cf = CFrame.new(Alat.tanah(d.pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)))
			* CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		local p = part(
			Vector3.new(0.2, 0.7, 0.2),
			cf,
			warna:Lerp(PUTIH, rng:NextNumber(0, 0.6)),
			Enum.Material.Ice,
			0.1
		)
		task.delay(
			d.tunda * r / d.radius,
			tween,
			p,
			0.22,
			{ Size = Vector3.new(s, 0.7, s) },
			Enum.EasingStyle.Back
		)
		task.delay(sampai, tween, p, 0.4, { Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 })
		Debris:AddItem(p, sampai + 0.42)
	end

	local function kristal(cf: CFrame, besar: number, saat: number)
		task.delay(saat, function()
			local k = Rakitan.baru("KristalEs", cf, 0.05, folder)
			gerak(0.28, function(t)
				k:pose(cf, besar * math.max(0.05, membal(t / 0.28)))
			end, function()
				k:pose(cf, besar)
			end)
			task.delay(sampai - saat - 0.28 + rng:NextNumber(0, 0.2), function()
				k:hancur()
				cubes(cf.Position + naik(4 * besar), warna, 8, 30, 1.3 * besar, Enum.Material.Ice)
			end)
		end)
	end
	local tepi = Quality.count(13)
	for i = 1, tepi do
		local a = i / tepi * math.pi * 2
		local keluar = Vector3.new(math.cos(a), 0, math.sin(a))
		local r = d.radius * (if i % 3 == 0 then 0.6 else 0.98)
		kristal(
			CFrame.lookAlong(Alat.tanah(d.pos + keluar * r), keluar)
				* CFrame.Angles(rng:NextNumber(-0.35, -0.1), rng:NextNumber(0, 6), 0),
			rng:NextNumber(0.8, 1.45),
			d.tunda * 0.85 + rng:NextNumber(0, 0.15)
		)
	end
	-- Menara es menjulang di tengah.
	kristal(CFrame.new(d.pos) * CFrame.Angles(0, 0.5, 0), 3, d.tunda)

	-- Keping salju raksasa berputar di langit, lalu ikut pecah.
	local atas = CFrame.new(d.pos + naik(42))
	local keping = Rakitan.baru("KepingSalju", atas, 0.05, folder)
	gerak(sampai, function(t)
		keping:pose(
			atas * CFrame.Angles(0.12, t * 0.7, 0.1),
			d.radius / 11 * math.max(0.05, membal(t / (d.tunda + 0.1)))
		)
	end, function()
		keping:hancur()
		cubes(atas.Position, warna, 26, 40, 1.8, Enum.Material.Ice)
	end)
	segel(CFrame.new(d.pos + naik(1.2)), warna, d.radius, d.tunda + 0.8)

	-- Tirai aurora di atas area.
	if Quality.level > 1 then
		for i = 1, 4 do
			local pita = {}
			for j = 1, 12 do
				pita[j] = part(
					Vector3.new(d.radius * 0.24, 1, 0.3),
					atas,
					Color3.fromRGB(90, 255, 196):Lerp(Color3.fromRGB(150, 120, 255), j / 12),
					nil,
					0.72
				)
			end
			gerak(sampai + 0.3, function(t)
				local buka = math.min(1, t / 0.7) * math.min(1, (sampai + 0.3 - t) / 0.5)
				for j, p in pita do
					local x = (j - 6.5) * d.radius * 0.235
					local z = (i - 2.5) * d.radius * 0.5 + math.sin(j * 0.6 + t * 1.6 + i) * 4
					p.Size =
						Vector3.new(d.radius * 0.25, (13 + math.sin(j * 1.3 + t * 2.4 + i) * 5) * buka, 0.3)
					p.CFrame = CFrame.new(d.pos + Vector3.new(x, 30 + math.sin(j * 0.5 + t + i) * 2.5, z))
						* CFrame.Angles(0, -math.cos(j * 0.6 + t * 1.6 + i) * 0.4, 0)
				end
			end, function()
				for _, p in pita do
					p:Destroy()
				end
			end)
		end
	end

	-- Salju turun selama area membeku.
	local salju =
		part(Vector3.new(d.radius * 1.8, 1, d.radius * 1.8), CFrame.new(d.pos + naik(26)), warna, nil, 1)
	local e = emitter(salju, TEKSTUR_KILAU, warna, {
		Rate = 150,
		EmissionDirection = Enum.NormalId.Bottom,
		Speed = NumberRange.new(9, 17),
		SpreadAngle = Vector2.new(25, 25),
		Lifetime = NumberRange.new(1.4, 2.2),
		Size = NumberSequence.new(0.9, 0.3),
	})
	task.delay(sampai - 0.8, function()
		e.Enabled = false
	end)
	Debris:AddItem(salju, sampai + 1.5)

	task.delay(d.tunda, function()
		Alat.hantaman(d.pos, warna, d.radius * 0.9, 5)
		cubes(d.pos, warna, 28, 50, 1.4, Enum.Material.Ice)
		shake(d.pos, 0.75)
	end)
	task.delay(sampai, function()
		Alat.kubah(d.pos, warna, d.radius * 1.2, 0.6)
		ring(d.pos + naik(1.5), PUTIH, d.radius * 1.3, 0.5, 1.8)
		cubes(d.pos + naik(8), warna, 34, 52, 2, Enum.Material.Ice)
		Alat.sapuan(d.pos, warna, d.radius * 0.8)
		flash(d.pos + naik(6), warna, 60, 7, 0.6)
		Sfx.play("es_pecah", d.pos)
		shake(d.pos, 0.6)
	end)
end

-- Balok es yang mengurung satu sasaran selama membeku.
function handlers.Terkurung(d)
	local target = d.target
	if not target or not target.Parent then
		return
	end
	local warna = Spells.byId.Hiems.warna
	local cf, size = target:GetBoundingBox()
	local es = part(size + Vector3.one * 0.8, cf * CFrame.Angles(0, 0.12, 0), warna, Enum.Material.Ice, 0.45)
	local uap = serbuk(es, warna, 14, 0.8)
	local mulai = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if os.clock() - mulai > d.lama or not target.Parent then
			conn:Disconnect()
			uap.Enabled = false
			cubes(es.Position, warna, 12, 24, 1.1, Enum.Material.Ice)
			es:Destroy()
			return
		end
		es.CFrame = target:GetBoundingBox() * CFrame.Angles(0, 0.12, 0)
	end)
end

---------------------------------------------------------------- Penjaga Perak

function handlers.Serigala(d)
	if #d.titik < 2 then
		return
	end
	local warna = Spells.byId.Praesidium.warna
	local awal = CFrame.lookAlong(d.titik[1], d.arah)
	local LANGKAH = (d.titik[2] - d.titik[1]).Magnitude
	local lama = (#d.titik - 1) * LANGKAH / d.kecepatan

	-- Kawanan: pemimpin di tengah, dua roh lebih kecil di sisi.
	local kawanan = {}
	for i, k in { { 0, 0, 1.7 }, { -9, 7, 1.15 }, { 9, 9, 1.15 } } do
		if i > 1 and Quality.level == 1 then
			break
		end
		local besar = k[3]
		local s = {
			samping = k[1],
			mundur = k[2],
			besar = besar,
			fase = i * 1.3,
			badan = Rakitan.baru("SerigalaBadan", awal, besar, folder),
			kaki = {},
		}
		-- Kaki depan dan belakang bergantian seperti derap.
		for _, f in { { -1, -2, 0 }, { 1, -2, 0.5 }, { -0.95, 3, 2.6 }, { 0.95, 3, 3.1 } } do
			table.insert(s.kaki, {
				r = Rakitan.baru("SerigalaKaki", awal, besar, folder),
				cf = CFrame.new(Vector3.new(f[1], 4.05, f[2]) * besar),
				fase = f[3],
			})
		end
		s.pusat = inti(awal, warna, 34, if i == 1 then 1.8 else 0.8)
		jejakCahaya(s.pusat, warna, 1.1 * besar, 0.5)
		serbuk(s.pusat, warna, 45, 0.9)
		table.insert(kawanan, s)
	end

	-- Bulan purnama terbit di ujung lintasan, di hadapan penyihir.
	local bulanCf = CFrame.lookAlong(d.titik[#d.titik] + naik(42) + d.arah * 60, d.arah)
	local bulan = Rakitan.baru("Bulan", bulanCf, 0.05, folder)
	gerak(lama + 0.9, function(t)
		local x = membal(t / 0.5)
		bulan:pose(bulanCf + naik(12 * math.min(1, t / 0.6)), 2.2 * math.max(0.05, x))
	end, function()
		bulan:pudar(0.6)
	end)

	Alat.suasana(d.titik[1], Color3.fromRGB(150, 190, 255), 0.18, lama + 0.5)
	Alat.sinarLangit(d.titik[#d.titik], warna, 14, lama)
	segel(awal * CFrame.new(0, 0.6, 0), warna, 13, 0.9)
	Alat.kilatLayar(d.titik[1], warna, 0.12)
	Sfx.play("segel", d.titik[1])
	Sfx.play("serigala", d.titik[1])

	local samping = Vector3.new(-d.arah.Z, 0, d.arah.X)
	local tapak, cincin = 0, 0.25
	gerak(lama, function(t)
		local f = 1 + t * d.kecepatan / LANGKAH
		for i, s in kawanan do
			local g = math.clamp(f - s.mundur / LANGKAH, 1, #d.titik - 0.001)
			local j = math.floor(g)
			local tanah = d.titik[j]:Lerp(d.titik[j + 1], g - j)
			if i > 1 then
				tanah = Alat.tanah(tanah + samping * s.samping)
			end
			local lari = t * 15 + s.fase
			local cf = CFrame.lookAlong(tanah + naik(math.abs(math.sin(lari / 2)) * 1.6 * s.besar), d.arah)
				* CFrame.Angles(math.sin(lari) * 0.13, 0, 0)
			s.badan:pose(cf)
			s.pusat.CFrame = cf * CFrame.new(0, 7 * s.besar, 9 * s.besar)
			for _, k in s.kaki do
				k.r:pose(cf * k.cf * CFrame.Angles(math.sin(lari + k.fase) * 0.9, 0, 0))
			end
			if i == 1 and t > tapak then
				tapak += 0.12
				cubes(tanah + naik(0.6), warna, 5, 16, 0.9)
				Alat.gelombangTanah(tanah, 8, 0.12, 2.4)
			end
			if i == 1 and t > cincin then
				cincin += 0.3
				Alat.cincinTegak(cf * CFrame.new(0, 8, 0), warna, 14, 0.5, 0.9)
			end
		end
	end, function()
		for _, s in kawanan do
			s.badan:pudar(0.3)
			for _, k in s.kaki do
				k.r:pudar(0.3)
			end
			for _, anak in s.pusat:GetChildren() do
				if anak:IsA("ParticleEmitter") or anak:IsA("Light") then
					(anak :: any).Enabled = false
				end
			end
			Debris:AddItem(s.pusat, 1.3)
		end
		local akhir = d.titik[#d.titik]
		Alat.hantaman(akhir, warna, 15)
		cubes(akhir + naik(6), warna, 32, 42, 1.4)
		-- Lolongan terakhir merambat sebagai cincin ke langit.
		for i = 1, 3 do
			task.delay(
				i * 0.1,
				Alat.cincinTegak,
				CFrame.new(akhir + naik(6 + i * 9)) * CFrame.Angles(math.pi / 2, 0, 0),
				warna,
				9 + i * 4,
				0.6,
				1
			)
		end
		shake(akhir, 0.7)
	end)
end

---------------------------------------------------------------- Seribu Pedang

function handlers.Pedang(d)
	local warna = Spells.byId.Mille.warna
	local akhir = d.awal + (#d.titik + 4) * d.sela
	local function jatuh(titik: Vector3, saat: number, besar: number, tinggi: number, tinggal: number)
		local atas = CFrame.new(titik + naik(tinggi)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		local miring = 0.16 / besar
		local tancap = CFrame.new(titik - naik(0.8 * besar))
			* atas.Rotation
			* CFrame.Angles(rng:NextNumber(-miring, miring), 0, rng:NextNumber(-miring, miring))
		local JATUH = 0.16
		local r = Rakitan.baru("PedangEmas", atas, 0.05, folder)
		jejakCahaya(r.parts[1], warna, 1.6 * besar, 0.4)
		gerak(saat, function(t)
			if t < saat - JATUH then
				-- Melayang sambil berputar, lalu terangkat sedikit sebelum menghunjam.
				local angkat = math.clamp((t - saat + JATUH + 0.25) / 0.25, 0, 1)
				r:pose(
					(atas + naik(angkat * 5 * besar)) * CFrame.Angles(0, math.max(0, 1 - t / 0.5) * 6, 0),
					besar * math.max(0.05, membal(t / 0.45))
				)
			else
				r:pose((atas + naik(5 * besar)):Lerp(tancap, ((t - saat + JATUH) / JATUH) ^ 2), besar)
			end
		end, function()
			r:pose(tancap, besar)
			task.delay(tinggal, function()
				r:pudar(0.45)
			end)
		end)
	end

	-- Matahari emas terbuka di langit sebagai sumber pedang.
	local langit = CFrame.new(d.pos + naik(56))
	local halo = Rakitan.baru("HaloEmas", langit, 0.05, folder)
	gerak(akhir + 0.7, function(t)
		halo:pose(langit * CFrame.Angles(0, t * 0.8, 0), 2.3 * math.max(0.03, membal(t / 0.5)))
	end, function()
		halo:pudar(0.6)
	end)
	Alat.suasana(d.pos, Color3.fromRGB(255, 214, 130), 0.12, akhir + 0.5)
	Alat.sinarLangit(d.pos, warna, 18, akhir)
	segel(CFrame.new(d.pos + naik(44)), warna, 21, akhir)
	segel(CFrame.new(d.pos + naik(0.8)), warna, 18, akhir)
	Sfx.play("segel", d.pos)
	for i, titik in d.titik do
		jatuh(titik, d.awal + i * d.sela, 1.35, 34, akhir - d.awal - i * d.sela + 0.6)
		task.delay(d.awal + i * d.sela, function()
			cubes(titik, warna, 6, 26, 0.9)
			Alat.gelombangTanah(titik, 7, 0.1, 2.2)
			ring(titik + naik(0.5), warna, 6, 0.3, 0.6)
			if i % 2 == 0 then
				Sfx.play("pedang", titik)
				shake(titik, 0.18)
			end
		end)
	end
	jatuh(d.pos, akhir, 5, 74, 1.4)
	task.delay(akhir, function()
		Alat.hantaman(d.pos, warna, 19, 9)
		cubes(d.pos, warna, 34, 58, 2.1)
		-- Pedang yang sudah tertancap saling tersambung cahaya.
		for i = 1, #d.titik, 2 do
			listrik(d.pos + naik(14), d.titik[i] + naik(7), warna, 0.6, 0.4)
		end
		Sfx.play("pedang_besar", d.pos)
		shake(d.pos, 1)
	end)
end

---------------------------------------------------------------- Petir Langit

function handlers.Petir(d)
	local warna = Spells.byId.Fulgur.warna
	local BIRU = Color3.fromRGB(150, 190, 255)
	local TINGGI = 60
	local radius = 15 * d.skala
	local atas = CFrame.new(d.pos + naik(TINGGI + 3))
	local lamaAwan = d.tunda + 1.7
	local awan = {
		{ r = Rakitan.baru("AwanBadai", atas, 0.05, folder), putar = 0.5, skala = 1.7, y = 0 },
		{ r = Rakitan.baru("AwanBadai", atas, 0.05, folder), putar = -0.8, skala = 1.05, y = -5 },
	}
	local kilauAwan = inti(atas * CFrame.new(0, -7, 0), BIRU, 60, 0)
	local lampu = kilauAwan:FindFirstChildOfClass("PointLight") :: PointLight
	local kilat = 0.1
	gerak(lamaAwan, function(t)
		for _, a in awan do
			a.r:pose(
				atas * CFrame.new(0, a.y, 0) * CFrame.Angles(0, t * a.putar, 0),
				a.skala * math.max(0.05, membal(t / d.tunda))
			)
		end
		-- Awan berpijar dari dalam dan menjulurkan petir kecil.
		lampu.Brightness = math.max(0, math.noise(t * 5, 3)) * 14
		if t > kilat then
			kilat = t + 0.1
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(8, 30)
			local dari = (atas * CFrame.new(math.cos(a) * r, -7, math.sin(a) * r)).Position
			listrik(
				dari,
				dari + Vector3.new(rng:NextNumber(-14, 14), -rng:NextNumber(2, 14), rng:NextNumber(-14, 14)),
				BIRU,
				0.7,
				0.2
			)
		end
	end, function()
		kilauAwan:Destroy()
		for _, a in awan do
			a.r:pudar(0.7)
		end
	end)
	Alat.suasana(d.pos, Color3.fromRGB(190, 212, 255), 0.24, d.tunda * 0.9)
	segel(CFrame.new(d.pos + naik(0.8)), warna, radius, d.tunda + 0.5)
	Alat.batuMelayang(d.pos, radius, d.tunda)
	Sfx.play("segel", d.pos)

	-- Listrik merayap di tanah menuju titik sasaran.
	for i = 1, Quality.count(12) do
		task.delay(i / 12 * d.tunda, function()
			local a = i * 2.39996
			local tepi = Alat.tanah(d.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * radius)
			listrik(tepi + naik(0.6), d.pos + naik(1), warna, 0.5, 0.22)
		end)
	end

	local function sambar(dasar: Vector3, tebal: number, lama: number)
		local ruas = {}
		for i = 1, math.ceil(TINGGI / (24 * tebal)) do
			ruas[i] = Rakitan.baru("Petir", CFrame.new(dasar), tebal, folder)
		end
		-- Bentuknya berganti beberapa kali supaya tampak hidup.
		local ganti = 0
		gerak(lama, function(t)
			if t < ganti then
				return
			end
			ganti = t + 0.07
			for i, b in ruas do
				b:pose(
					CFrame.new(dasar + naik((i - 1) * 24 * tebal)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
				)
			end
		end, function()
			for _, b in ruas do
				b:pudar(0.25)
			end
		end)
	end
	task.delay(d.tunda, function()
		sambar(d.pos, 2.1 * d.skala, 0.6)
		Alat.hantaman(d.pos, warna, radius, 7, true)
		cubes(d.pos, warna, 30, 54, 1.4)
		Sfx.play("petir", d.pos)
		shake(d.pos, 1)
		-- Sambaran susulan mengelilingi sasaran.
		for i = 1, Quality.count(7) do
			task.delay(0.12 + i * 0.09, function()
				local a = i * 2.39996
				local titik = Alat.tanah(d.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.95)
				sambar(titik, 1, 0.14)
				cubes(titik, warna, 7, 30, 0.9)
				Alat.gelombangTanah(titik, 7, 0.1, 2.5)
				flash(titik + naik(3), BIRU, 30, 5, 0.25)
				listrik(titik + naik(1), d.pos + naik(2), BIRU, 0.6, 0.3)
			end)
		end
		-- Sisa muatan melompat-lompat di tanah.
		for i = 1, Quality.count(14) do
			task.delay(0.5 + i * 0.09, function()
				local a = Alat.tanah(acakLingkar(d.pos, radius * 1.2))
				local b = Alat.tanah(a + Vector3.new(rng:NextNumber(-9, 9), 0, rng:NextNumber(-9, 9)))
				listrik(a + naik(0.4), b + naik(0.4), warna, 0.35, 0.2)
			end)
		end
	end)
end

---------------------------------------------------------------- Hujan Meteor

function handlers.Meteor(d)
	local warna = Spells.byId.Meteora.warna
	local API = Color3.fromRGB(255, 120, 40)
	-- Datang dari kejauhan di hadapan kamera supaya jatuhnya terlihat penuh.
	local ke = (d.pos - workspace.CurrentCamera.CFrame.Position) * Vector3.new(1, 0, 1)
	local jauh = if ke.Magnitude > 1 then ke.Unit else Vector3.zAxis
	local datang = jauh * 190 + Vector3.new(-jauh.Z, 0, jauh.X) * 75 + naik(125)
	local asal = d.pos + datang
	local jalur = CFrame.lookAt(asal, d.pos)
	-- Segel seluas ledakan sekaligus peringatan supaya lawan sempat menghindar.
	segel(CFrame.new(d.pos + naik(0.9)), warna, d.radius, d.tunda)
	Alat.suasana(d.pos, Color3.fromRGB(255, 120, 80), 0.17, d.tunda + 1.6)
	Alat.batuMelayang(d.pos, d.radius, d.tunda)
	Sfx.play("segel", d.pos)
	Sfx.play("meteor_jatuh", d.pos)

	-- Langit terkoyak di titik masuk meteor.
	for i = 1, 3 do
		task.delay(i * 0.1, Alat.cincinTegak, jalur * CFrame.new(0, 0, -i * 12), API, 34 + i * 10, 0.9, 3)
	end
	local batu = Rakitan.baru("Meteor", jalur, 1.75 * d.skala, folder)
	local pusat = inti(jalur, API, 60, 9)
	jejakCahaya(pusat, API, 24 * d.skala, 0.7)
	api(pusat, API, 190, 18)
	local cincin = 0.3
	gerak(d.tunda, function(t)
		local x = t / d.tunda
		local cf = CFrame.new(asal:Lerp(d.pos, x ^ 1.6))
		batu:pose(cf * CFrame.Angles(t * 2.6, t * 3.1, 0))
		pusat.CFrame = cf
		if x > cincin then
			cincin += 0.14
			Alat.cincinTegak(CFrame.lookAlong(cf.Position, jalur.LookVector), API, 24 * d.skala, 0.5, 2)
		end
	end, function()
		batu:hancur()
		pusat:Destroy()
		Alat.hantaman(d.pos, API, d.radius, 10)
		bara(d.pos, API, d.radius * 1.1, 2.8, TEKSTUR_API, 8)
		cubes(d.pos, warna, 40, 78 * d.skala, 3.2 * d.skala)
		cubes(d.pos, BATU, 20, 60, 3, Enum.Material.Slate)
		smoke(d.pos, 30, 13)
		Sfx.play("meteor_ledak", d.pos)
		shake(d.pos, 1)
		-- Dua gelombang semburan lava keluar dari pusat.
		for g = 1, 2 do
			local banyak = Quality.count(8 + g * 5)
			for i = 1, banyak do
				task.delay(g * 0.16 + rng:NextNumber(0, 0.08), function()
					local a = i / banyak * math.pi * 2 + g
					semburan(
						d.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * d.radius * (0.25 + g * 0.42),
						API,
						30 - g * 7
					)
				end)
			end
		end
	end)

	-- Pecahan kecil mengiringi batu utama.
	for i = 1, Quality.count(10) do
		local a = i * 2.39996
		local titik = Alat.tanah(
			d.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * d.radius * rng:NextNumber(0.5, 1.15)
		)
		local dari = titik + datang
		local tiba = d.tunda + rng:NextNumber(-0.4, 0.7)
		local p =
			part(Vector3.one * rng:NextNumber(2.4, 4.4), CFrame.new(dari), warna, Enum.Material.CrackedLava)
		jejakCahaya(p, API, 4, 0.4)
		gerak(tiba, function(t)
			p.CFrame = CFrame.new(dari:Lerp(titik, (t / tiba) ^ 2)) * CFrame.Angles(t * 5, t * 4, 0)
		end, function()
			p:Destroy()
			cubes(titik, API, 9, 34, 1.4)
			Alat.gelombangTanah(titik, 8, 0.12, 3)
			flash(titik + naik(3), API, 28, 5, 0.35)
			shake(titik, 0.25)
		end)
	end
end

---------------------------------------------------------------- Pembelah Gunung

function handlers.Belah(d)
	local warna = Spells.byId.Scindo.warna
	local BESAR = 2.2
	local tunda = d.tunda or 0
	local awal = CFrame.lookAlong(d.pos, d.arah)
	local bilah = Rakitan.baru("BilahBelah", awal, 0.05, folder)
	local pusat = inti(awal * CFrame.new(0, 40, -20), warna, 60, 3)
	Alat.suasana(d.pos, Color3.fromRGB(140, 235, 225), 0.18, tunda + d.panjang / d.kecepatan + 0.6)
	segel(awal * CFrame.new(0, 0.8, 0), warna, 14, tunda + 0.9)
	segel(awal * CFrame.new(0, 16, -16) * CFrame.Angles(math.pi / 2, 0, 0), warna, 15, tunda + 0.5)
	Alat.batuMelayang(d.pos + d.arah * 20, 20, math.max(0.1, tunda))
	Alat.sinarLangit(d.pos + d.arah * 24, warna, 14, tunda)
	Sfx.play("segel", d.pos)

	local function lepas()
		Alat.hantaman(d.pos + d.arah * 10, warna, 14, 6, true)
		jejakCahaya(pusat, warna, 95, 0.45)
		Sfx.play("belah", d.pos)
		shake(d.pos, 1)
		-- Bayangan bilah menyusul di belakang yang asli.
		local bayangan = {}
		for i = 1, Quality.level - 1 do
			bayangan[i] =
				Rakitan.baru("BilahBelah", awal, BESAR * (1 - i * 0.14), folder, warna:Lerp(PUTIH, i * 0.25))
		end
		local samping = Vector3.new(-d.arah.Z, 0, d.arah.X)
		local berikut = 0
		gerak(d.panjang / d.kecepatan, function(t)
			-- Bilah mulai 34 stud di depan, tempat ia terayun, supaya tidak menutupi layar.
			local s = t * d.kecepatan
			local cf = awal + d.arah * math.max(34, s)
			bilah:pose(cf, BESAR)
			for i, b in bayangan do
				b:pose(awal + d.arah * math.max(0, s - i * 13))
			end
			pusat.CFrame = cf * CFrame.new(0, 45, 6)
			if s <= berikut then
				return
			end
			berikut += 18
			local tanah, w, bahan = Alat.tanah(d.pos + d.arah * s)
			-- Celah bercahaya di tanah dan sobekan di langit yang tertinggal.
			for _, k in
				{
					{ tanah, Vector3.new(2.4, 6, 19), 1.4 },
					{ d.pos + d.arah * s + naik(78 + rng:NextNumber(-5, 5)), Vector3.new(1.2, 2.6, 20), 1.8 },
				}
			do
				local p = part(k[2], CFrame.lookAlong(k[1], d.arah), warna:Lerp(PUTIH, 0.4), nil, 0.05)
				task.delay(
					k[3],
					tween,
					p,
					0.7,
					{ Transparency = 1, Size = Vector3.new(0.05, k[2].Y, k[2].Z) }
				)
				Debris:AddItem(p, k[3] + 0.7)
			end
			-- Lempeng tanah terungkit ke kedua sisi.
			for _, x in { -1, 1 } do
				for baris = 1, Quality.level do
					local h = rng:NextNumber(9, 16) / baris
					local cfBawah = CFrame.lookAlong(tanah + samping * x * (4 + baris * 5) - naik(h), d.arah)
					local p = part(Vector3.new(4.5, h, 15), cfBawah, w, bahan)
					tween(p, 0.16, {
						CFrame = (cfBawah + naik(h * 1.1))
							* CFrame.Angles(0, 0, -x * rng:NextNumber(0.35, 0.6)),
					}, Enum.EasingStyle.Back)
					task.delay(
						0.9,
						tween,
						p,
						0.6,
						{ CFrame = cfBawah },
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.In
					)
					Debris:AddItem(p, 1.5)
				end
			end
			cubes(tanah + naik(4), BATU, 5, 62, 3, Enum.Material.Slate)
			cubes(tanah + naik(4), warna, 4, 50, 1.7)
			listrik(tanah + naik(2), tanah + naik(78), warna, 1, 0.3)
			if berikut % 36 == 0 then
				smoke(tanah, 6, 14)
			end
			shake(tanah, 0.35)
		end, function()
			bilah:pudar(0.5)
			for _, b in bayangan do
				b:pudar(0.35)
			end
			Debris:AddItem(pusat, 0.6)
			local ujung = Alat.tanah(d.pos + d.arah * d.panjang)
			Alat.kubah(ujung, warna, 26, 0.7)
			Alat.sapuan(ujung, warna, 20)
		end)
	end
	if tunda <= 0 then
		lepas()
		return
	end
	-- Bilah mewujud tegak di atas penyihir, ditarik ke belakang, lalu diayunkan.
	gerak(tunda, function(t)
		local x = t / tunda
		local tarik = if x < 0.72 then x / 0.72 else 1 - ((x - 0.72) / 0.28) ^ 2
		bilah:pose(
			awal * CFrame.new(0, tarik * 8, -34) * CFrame.Angles(tarik * 0.4, 0, 0),
			BESAR * math.max(0.03, membal(t / (tunda * 0.6)))
		)
	end, lepas)
end

return Premium
