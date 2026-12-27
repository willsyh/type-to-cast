-- Alat bersama untuk semua efek: kubus, cincin, partikel, kamera, dan efek sinematik.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Quality = require(script.Parent.Quality)
local Rakitan = require(script.Parent.Rakitan)

local Alat = {}

local PUTIH = Color3.new(1, 1, 1)
local BATU = Color3.fromRGB(122, 112, 96)
local TEKSTUR_API = "rbxasset://textures/particles/fire_main.dds"
local TEKSTUR_ASAP = "rbxasset://textures/particles/smoke_main.dds"
local TEKSTUR_KILAU = "rbxasset://textures/particles/sparkles_main.dds"

local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name = "Efek"
folder.Parent = workspace

---------------------------------------------------------------- alat bantu

local function part(
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.Neon
	p.Size, p.CFrame, p.Color, p.Transparency = size, cf, color, transparency or 0
	p.Parent = folder
	return p
end

-- Mengganti tampilan part dengan mesh Blender bernama `nama` bila sudah diimpor.
local function denganMesh(p: Part, nama: string, material: Enum.Material?): BasePart
	local aset = ReplicatedStorage:FindFirstChild("AsetBlender")
	local sumber = aset and aset:FindFirstChild(nama, true)
	if not sumber or not sumber:IsA("MeshPart") then
		return p
	end
	local m = sumber:Clone()
	m.Anchored = true
	m.CanCollide, m.CanQuery, m.CanTouch, m.CastShadow = false, false, false, p.CastShadow
	m.Size, m.CFrame, m.Color = p.Size, p.CFrame, p.Color
	m.Material = material or p.Material
	m.Parent = folder
	p:Destroy()
	return m
end

local function tween(
	inst: Instance,
	t: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
)
	TweenService
		:Create(
			inst,
			TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
			props
		)
		:Play()
end

local function flash(pos: Vector3, color: Color3, range: number, brightness: number, t: number)
	local p = part(Vector3.one * 0.1, CFrame.new(pos), color, nil, 1)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, range, brightness
	light.Shadows = Quality.shadows()
	light.Parent = p
	tween(light, t, { Brightness = 0 })
	Debris:AddItem(p, t)
end

-- Kubus kecil terlempar mengikuti parabola.
local function cubes(
	pos: Vector3,
	color: Color3,
	count: number,
	speed: number,
	size: number,
	material: Enum.Material?
)
	local daftar = {}
	for i = 1, Quality.count(count) do
		local a = rng:NextNumber(0, math.pi * 2)
		local s = size * rng:NextNumber(0.5, 1.3)
		daftar[i] = {
			part = part(
				Vector3.one * s,
				CFrame.new(pos),
				color:Lerp(PUTIH, rng:NextNumber(0, 0.35)),
				material
			),
			size = s,
			v = Vector3.new(math.cos(a), rng:NextNumber(0.3, 1.5), math.sin(a))
				* speed
				* rng:NextNumber(0.4, 1),
			putar = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8)),
		}
	end
	local t, UMUR = 0, 0.9
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt)
		t += dt
		if t >= UMUR then
			conn:Disconnect()
			for _, c in daftar do
				c.part:Destroy()
			end
			return
		end
		for _, c in daftar do
			local p = pos + c.v * t + Vector3.new(0, -45 * t * t, 0)
			c.part.CFrame = CFrame.new(p) * CFrame.Angles(c.putar.X * t, c.putar.Y * t, c.putar.Z * t)
			c.part.Size = Vector3.one * c.size * (1 - t / UMUR)
		end
	end)
end

-- Cincin kubus yang melebar di tanah.
local function ring(pos: Vector3, color: Color3, radius: number, t: number, size: number)
	local n = 16
	for i = 1, n do
		local a = i / n * math.pi * 2
		local arah = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = part(Vector3.one * size, CFrame.lookAlong(pos + arah * radius * 0.15, arah), color)
		tween(p, t, {
			CFrame = CFrame.lookAlong(pos + arah * radius, arah),
			Size = Vector3.new(size * 1.6, size * 0.2, size * 0.2),
			Transparency = 1,
		})
		Debris:AddItem(p, t)
	end
end

local function emitter(
	parent: Instance,
	texture: string,
	color: Color3,
	props: { [string]: any }
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(color:Lerp(PUTIH, 0.4), color)
	e.LightEmission = 0.8
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Rate = Quality.count(e.Rate)
	e.Parent = parent
	return e
end

local function smoke(pos: Vector3, count: number, size: number)
	local p = part(Vector3.one, CFrame.new(pos), PUTIH, nil, 1)
	local e = emitter(p, TEKSTUR_ASAP, Color3.fromRGB(110, 104, 98), {
		LightEmission = 0,
		Rate = 0,
		Speed = NumberRange.new(4, 14),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.8, 1.7),
		Size = NumberSequence.new(size * 0.5, size * 1.5),
		Transparency = NumberSequence.new(0.45, 1),
		Drag = 2,
	})
	e:Emit(Quality.count(count))
	Debris:AddItem(p, 2)
end

---------------------------------------------------------------- guncangan kamera

local trauma = 0
local dorongan = 0
local function shake(pos: Vector3, amount: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local camera = workspace.CurrentCamera
	local dekat = math.clamp(1 - (camera.CFrame.Position - pos).Magnitude / 180, 0, 1)
	trauma = math.min(1, trauma + amount * dekat)
end

-- Kamera terhentak mundur sesaat lalu kembali.
function Alat.dorongKamera(pos: Vector3, kuat: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local dekat = math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude / 220, 0, 1)
	dorongan = math.max(dorongan, kuat * dekat)
end

RunService:BindToRenderStep("GuncanganSihir", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if dorongan > 0.01 then
		workspace.CurrentCamera.CFrame *= CFrame.new(0, 0, dorongan * 3.5)
		dorongan *= math.exp(-dt * 6)
	end
	if trauma <= 0 then
		return
	end
	local k, t = trauma * trauma, os.clock() * 22
	local camera = workspace.CurrentCamera
	camera.CFrame *= CFrame.new(math.noise(t, 1) * k * 1.6, math.noise(t, 2) * k * 1.6, 0) * CFrame.Angles(
		0,
		0,
		math.noise(t, 3) * k * 0.06
	)
	trauma = math.max(0, trauma - dt * 1.7)
end)

---------------------------------------------------------------- efek mewah mantra premium

-- Menjalankan fn(t) tiap frame selama `lama` detik, lalu selesai().
local function gerak(lama: number, fn: (number) -> (), selesai: (() -> ())?)
	local t = 0
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		if t < lama then
			fn(t)
			return
		end
		conn:Disconnect()
		if selesai then
			selesai()
		end
	end)
end

local function membal(x: number): number
	return TweenService:GetValue(math.clamp(x, 0, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

-- Satu kilat layar pendek. Dibatasi supaya tidak pernah lebih dari dua kali per detik.
local kilatTerakhir = 0
local function kilatLayar(pos: Vector3, warna: Color3, kuat: number)
	local dekat = math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude / 260, 0, 1)
	if GuiService.ReducedMotionEnabled or dekat <= 0 or os.clock() - kilatTerakhir < 0.5 then
		return
	end
	kilatTerakhir = os.clock()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = kuat * dekat
	cc.TintColor = PUTIH:Lerp(warna, 0.35)
	cc.Parent = Lighting
	tween(cc, 0.45, { Brightness = 0, TintColor = PUTIH })
	Debris:AddItem(cc, 0.45)
end

-- Segel sihir berputar di `cf` (sumbu Y = tegak lurus segel).
local function segel(cf: CFrame, warna: Color3, radius: number, lama: number)
	local besar = Rakitan.baru("SegelSihir", cf, 0.05, folder, warna)
	local kecil = if Quality.level > 1
		then Rakitan.baru("SegelSihir", cf, 0.05, folder, warna:Lerp(PUTIH, 0.6))
		else nil
	gerak(lama, function(t)
		local s = radius / 8 * math.max(0.05, membal(t / 0.35))
		besar:pose(cf * CFrame.Angles(0, t * 1.4, 0), s)
		if kecil then
			kecil:pose(cf * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, -t * 2.2, 0), s * 0.55)
		end
	end, function()
		besar:pudar(0.35)
		if kecil then
			kecil:pudar(0.35)
		end
	end)
end

local function pilar(pos: Vector3, warna: Color3, lebar: number, tinggi: number, lama: number)
	for i, w in { warna, warna:Lerp(PUTIH, 0.75) } do
		local l = lebar / i ^ 1.4
		local cf = CFrame.new(pos + Vector3.new(0, tinggi / 2, 0)) * CFrame.Angles(0, i * 0.6, 0)
		local p = part(Vector3.new(l * 0.3, tinggi, l * 0.3), cf, w, nil, if i == 1 then 0.45 else 0.1)
		tween(p, lama * 0.25, { Size = Vector3.new(l, tinggi, l) }, Enum.EasingStyle.Back)
		task.delay(lama * 0.3, function()
			tween(p, lama * 0.7, {
				Size = Vector3.new(0.1, tinggi * 1.2, 0.1),
				Transparency = 1,
				CFrame = cf * CFrame.Angles(0, 1.5, 0),
			})
		end)
		Debris:AddItem(p, lama)
	end
end

-- Bara atau serbuk cahaya yang masih melayang naik setelah ledakan.
local function bara(
	pos: Vector3,
	warna: Color3,
	lebar: number,
	lama: number,
	tekstur: string?,
	ukuran: number?
)
	local p = part(Vector3.new(lebar, 1, lebar), CFrame.new(pos), warna, nil, 1)
	local e = emitter(p, tekstur or TEKSTUR_KILAU, warna, {
		Rate = 60,
		Speed = NumberRange.new(3, 10),
		SpreadAngle = Vector2.new(25, 25),
		Lifetime = NumberRange.new(0.9, 1.9),
		Size = NumberSequence.new(ukuran or 1.1, 0),
		Drag = 1,
	})
	task.delay(lama, function()
		e.Enabled = false
	end)
	Debris:AddItem(p, lama + 2)
end

local function jejakCahaya(p: BasePart, warna: Color3, lebar: number, lama: number)
	if Quality.level == 1 then
		return
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, lebar / 2, 0), Vector3.new(0, -lebar / 2, 0)
	a0.Parent, a1.Parent = p, p
	local jejak = Instance.new("Trail")
	jejak.Attachment0, jejak.Attachment1 = a0, a1
	jejak.Color = ColorSequence.new(warna:Lerp(PUTIH, 0.5), warna)
	jejak.Transparency = NumberSequence.new(0.25, 1)
	jejak.WidthScale = NumberSequence.new(1, 0)
	jejak.LightEmission = 1
	jejak.FaceCamera = true
	jejak.Lifetime = lama
	jejak.Parent = p
end

-- Titik tak terlihat pembawa cahaya, partikel, dan jejak sebuah rakitan.
local function inti(cf: CFrame, warna: Color3, jangkauan: number, terang: number): Part
	local p = part(Vector3.one, cf, warna, nil, 1)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = warna, jangkauan, terang
	light.Parent = p
	return p
end

---------------------------------------------------------------- alat sinematik

-- Menggelapkan dunia supaya cahaya sihir menonjol. Efek yang tumpang tindih berbagi satu filter.
local filter: ColorCorrectionEffect? = nil
local giliranFilter = 0
function Alat.suasana(pos: Vector3, warna: Color3, gelap: number, lama: number)
	local dekat = math.clamp(1.3 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude / 300, 0, 1)
	if dekat <= 0 then
		return
	end
	giliranFilter += 1
	local giliran = giliranFilter
	local cc = filter
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "SuasanaSihir"
		cc.Parent = Lighting
		filter = cc
	end
	tween(cc :: Instance, 0.3, {
		-- Tint mengalikan warna, jadi langit ikut meredup tanpa membuat rumput hitam.
		TintColor = PUTIH:Lerp(Color3.new():Lerp(warna, 1 - gelap * 1.6), math.min(1, gelap * 4) * dekat),
		Saturation = 0.1 * dekat,
	})
	task.delay(lama, function()
		if giliran == giliranFilter then
			tween(cc :: Instance, 0.7, { Saturation = 0, TintColor = PUTIH })
		end
	end)
end

-- Parameter raycast yang hanya mengenai dunia, bukan efek, pemain, atau boneka.
local paramsTanah = RaycastParams.new()
paramsTanah.FilterType = Enum.RaycastFilterType.Exclude
local paramsUmur = -10
local function segarkanParams()
	if os.clock() - paramsUmur < 1 then
		return
	end
	paramsUmur = os.clock()
	local kecuali: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(kecuali, player.Character)
		end
	end
	for _, boneka in CollectionService:GetTagged("Boneka") do
		table.insert(kecuali, boneka)
	end
	paramsTanah.FilterDescendantsInstances = kecuali
end

-- Permukaan di sekitar p beserta warna dan bahannya. Air ikut dihitung sebagai permukaan.
function Alat.tanah(p: Vector3): (Vector3, Color3, Enum.Material)
	segarkanParams()
	local hit = workspace:Raycast(p + Vector3.new(0, 16, 0), Vector3.new(0, -60, 0), paramsTanah)
	if not hit then
		return p, BATU, Enum.Material.Slate
	elseif hit.Material == Enum.Material.Water then
		return hit.Position, Color3.fromRGB(96, 164, 200), Enum.Material.Glass
	elseif hit.Instance:IsA("Terrain") then
		return hit.Position, hit.Instance:GetMaterialColor(hit.Material), hit.Material
	end
	return hit.Position, hit.Instance.Color, hit.Material
end

-- Balok tanah asli terangkat bergantian seperti riak air.
function Alat.gelombangTanah(pos: Vector3, radius: number, lama: number, tinggi: number, warna: Color3?)
	local SEL = ({ 9, 6.5, 5 })[Quality.level]
	for r = SEL, radius, SEL do
		task.delay(r / radius * lama, function()
			local n = math.floor(2 * math.pi * r / (SEL * 1.15))
			local h = tinggi * (1 - 0.55 * r / radius)
			for i = 1, n do
				local a = (i + r) / n * math.pi * 2
				local arah = Vector3.new(math.cos(a), 0, math.sin(a))
				local p, w, bahan = Alat.tanah(pos + arah * r)
				local t = h * rng:NextNumber(0.6, 1.25)
				local bawah = CFrame.lookAlong(p - Vector3.new(0, t * 0.6, 0), arah)
				local b = part(Vector3.new(SEL * 0.95, t, SEL * 0.8), bawah, warna or w, bahan)
				tween(b, 0.14, {
					CFrame = CFrame.lookAlong(p + Vector3.new(0, t * 0.25, 0), arah)
						* CFrame.Angles(rng:NextNumber(-0.45, -0.15), 0, rng:NextNumber(-0.12, 0.12)),
				}, Enum.EasingStyle.Back)
				task.delay(
					0.24,
					tween,
					b,
					0.4,
					{ CFrame = bawah },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				Debris:AddItem(b, 0.66)
			end
		end)
	end
end

-- Retakan bercahaya menjalar dari pusat mengikuti permukaan tanah.
function Alat.retakan(pos: Vector3, radius: number, warna: Color3, lama: number)
	local lengan = Quality.count(9)
	local LANGKAH = 6
	for i = 1, lengan do
		local a = i / lengan * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local dari = Alat.tanah(pos)
		local jauh = rng:NextNumber(0.7, 1.15)
		for j = 1, LANGKAH do
			a += rng:NextNumber(-0.38, 0.38)
			local ke = Alat.tanah(dari + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * jauh / LANGKAH)
			local panjang = (ke - dari).Magnitude
			if panjang > 0.2 and panjang < radius then
				local tebal = 1.5 * (1 - (j - 1) / LANGKAH) + 0.25
				local cf = CFrame.lookAt((dari + ke) / 2, ke)
				local p = part(
					Vector3.new(tebal, 0.5, 0.1),
					cf,
					warna:Lerp(PUTIH, 0.55 * (1 - j / LANGKAH)),
					nil,
					1
				)
				task.delay(j * 0.035, function()
					p.Transparency = 0
					tween(p, 0.07, { Size = Vector3.new(tebal, 0.5, panjang + tebal * 0.5) })
				end)
				task.delay(lama * rng:NextNumber(0.6, 1), tween, p, 0.7, {
					Size = Vector3.new(0, 0.4, panjang),
					Color = warna:Lerp(Color3.new(), 0.7),
				})
				Debris:AddItem(p, lama + 0.7)
			end
			dari = ke
		end
	end
end

-- Kubah lempengan yang mengembang, atau menguncup bila `terbalik`.
function Alat.kubah(pos: Vector3, warna: Color3, radius: number, lama: number, terbalik: boolean?)
	local n = Quality.count(84)
	for i = 1, n do
		local y = (i - 0.5) / n
		local r, a = math.sqrt(1 - y * y), i * 2.39996
		local arah = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
		local s = radius * 0.2
		local kecil = {
			cf = CFrame.lookAlong(pos + arah * radius * 0.12, arah),
			size = Vector3.new(s * 0.2, s * 0.2, 0.3),
		}
		local besar = { cf = CFrame.lookAlong(pos + arah * radius, arah), size = Vector3.new(s, s, 0.25) }
		local dari, ke = if terbalik then besar else kecil, if terbalik then kecil else besar
		local p = part(
			dari.size,
			dari.cf,
			warna:Lerp(PUTIH, rng:NextNumber(0, 0.3)),
			nil,
			if terbalik then 0.9 else 0.45
		)
		tween(
			p,
			lama * rng:NextNumber(0.8, 1),
			{ CFrame = ke.cf, Size = ke.size, Transparency = if terbalik then 0 else 1 },
			if terbalik then Enum.EasingStyle.Quad else Enum.EasingStyle.Quart,
			if terbalik then Enum.EasingDirection.In else Enum.EasingDirection.Out
		)
		Debris:AddItem(p, lama)
	end
end

-- Tiga untai kubus berpilin naik. `pusat` dipanggil tiap frame supaya bisa mengikuti pemain.
function Alat.heliks(pusat: () -> Vector3, warna: Color3, radius: number, tinggi: number, lama: number)
	local n = Quality.count(42)
	local kubus, tujuan = table.create(n), table.create(n)
	for i = 1, n do
		kubus[i] = part(
			Vector3.one * (0.35 + 0.55 * (1 - i / n)),
			CFrame.new(pusat()),
			warna:Lerp(PUTIH, (i % 4) / 5)
		)
	end
	gerak(lama, function(t)
		local p = pusat()
		local buka = math.min(1, t / 0.25) * math.min(1, (lama - t) / 0.25)
		for i = 1, n do
			local naik = (i / n + t * 0.9) % 1
			local a = i % 3 * math.pi * 2 / 3 + naik * 7 + t * 5
			local r = radius * buka * (1 - naik * 0.35)
			tujuan[i] = CFrame.new(p + Vector3.new(math.cos(a) * r, naik * tinggi, math.sin(a) * r))
				* CFrame.Angles(t * 4, a, 0)
		end
		workspace:BulkMoveTo(kubus, tujuan, Enum.BulkMoveMode.FireCFrameChanged)
	end, function()
		for _, k in kubus do
			tween(k, 0.2, { Size = Vector3.zero })
			Debris:AddItem(k, 0.2)
		end
	end)
end

-- Bongkahan tanah tercabut dan melayang selama tenaga terkumpul, lalu terlempar.
-- Bila `sedot` diisi, bongkahan justru terhisap ke titik itu.
function Alat.batuMelayang(pos: Vector3, radius: number, lama: number, sedot: Vector3?)
	for _ = 1, Quality.count(18) do
		local a, r = rng:NextNumber(0, math.pi * 2), radius * rng:NextNumber(0.35, 1)
		local arah = Vector3.new(math.cos(a), 0, math.sin(a))
		local p, w, bahan = Alat.tanah(pos + arah * r)
		local s = rng:NextNumber(1.2, 3.4)
		local b = part(Vector3.new(s, s * 0.8, s), CFrame.new(p), w, bahan)
		local naik, mulai = rng:NextNumber(5, 15), rng:NextNumber(0, lama * 0.35)
		local putar = rng:NextNumber(-2.5, 2.5)
		gerak(lama, function(t)
			local x = math.max(0, t - mulai) / (lama - mulai)
			local di = p + Vector3.new(0, naik * math.sqrt(x) + math.sin(t * 5 + a) * 0.4, 0)
			if sedot then
				di = di:Lerp(sedot, x ^ 3)
			end
			b.CFrame = CFrame.new(di) * CFrame.Angles(t * putar, t * putar * 0.7, 0)
		end, function()
			if sedot then
				b:Destroy()
				return
			end
			local jatuh = b.Position + arah * rng:NextNumber(14, 34)
			tween(b, 0.5, {
				CFrame = CFrame.new(jatuh.X, p.Y - 3, jatuh.Z) * CFrame.Angles(5, 3, 4),
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(b, 0.5)
		end)
	end
end

-- Busur listrik bergerigi di antara dua titik.
function Alat.listrik(dari: Vector3, ke: Vector3, warna: Color3, tebal: number, lama: number)
	local n = 7
	local titik = dari
	local acak = (ke - dari).Magnitude * 0.11
	for i = 1, n do
		local berikut = dari:Lerp(ke, i / n)
		if i < n then
			berikut += Vector3.new(
				rng:NextNumber(-acak, acak),
				rng:NextNumber(-acak, acak) + math.sin(i / n * math.pi) * acak * 1.6,
				rng:NextNumber(-acak, acak)
			)
		end
		local v = berikut - titik
		if v.Magnitude > 0.05 then
			local cf = CFrame.lookAt(titik + v / 2, berikut)
			local p = part(Vector3.new(tebal, tebal, v.Magnitude + tebal), cf, warna:Lerp(PUTIH, 0.6))
			tween(p, lama, { Transparency = 1, Size = Vector3.new(0.05, 0.05, v.Magnitude) })
			Debris:AddItem(p, lama)
		end
		titik = berikut
	end
end

-- Berkas cahaya miring turun dari langit.
function Alat.sinarLangit(pos: Vector3, warna: Color3, radius: number, lama: number)
	for i = 1, Quality.count(9) do
		local a, r = i * 2.39996, radius * math.sqrt(i / 9)
		local bawah = pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local atas = bawah + Vector3.new(22, 95, 14)
		local cf = CFrame.lookAt((bawah + atas) / 2, atas)
		local l = rng:NextNumber(0.8, 2.4)
		local p = part(Vector3.new(0.1, 0.1, 100), cf, warna:Lerp(PUTIH, 0.2), nil, 0.84)
		task.delay(i * 0.05, tween, p, 0.35, { Size = Vector3.new(l, l, 100) })
		task.delay(lama, tween, p, 0.5, { Size = Vector3.new(0.05, 0.05, 100), Transparency = 1 })
		Debris:AddItem(p, lama + 0.5)
	end
end

-- Cincin tegak lurus arah cf, untuk dilewati proyektil.
function Alat.cincinTegak(cf: CFrame, warna: Color3, radius: number, lama: number, tebal: number?)
	local n = math.max(8, Quality.count(20))
	local w = tebal or 0.7
	for i = 1, n do
		local a = i / n * math.pi * 2
		local function di(r: number): CFrame
			return cf * CFrame.Angles(0, 0, a) * CFrame.new(0, r, 0)
		end
		local p = part(Vector3.new(radius * 0.12, w, w), di(radius * 0.3), warna:Lerp(PUTIH, 0.35), nil, 0.05)
		tween(p, lama, {
			CFrame = di(radius),
			Size = Vector3.new(2 * math.pi * radius / n, 0.12, 0.12),
			Transparency = 1,
		}, Enum.EasingStyle.Quart)
		Debris:AddItem(p, lama)
	end
end

-- Kilau bintang besar sesaat di titik hantaman, dan asap yang menyapu keluar.
function Alat.sapuan(pos: Vector3, warna: Color3, radius: number)
	local titik = part(Vector3.one, CFrame.new(pos + Vector3.new(0, 4, 0)), warna, nil, 1)
	local bintang = emitter(titik, TEKSTUR_KILAU, warna, {
		Rate = 0,
		LightEmission = 1,
		Speed = NumberRange.new(0),
		Lifetime = NumberRange.new(0.25, 0.4),
		RotSpeed = NumberRange.new(-120, 120),
		ZOffset = 6,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, radius * 0.6),
			NumberSequenceKeypoint.new(0.2, radius * 2.2),
			NumberSequenceKeypoint.new(1, 0),
		}),
	})
	bintang:Emit(3)
	-- Asap menyapu rata tanah ke delapan arah.
	local pusatAsap = part(Vector3.one, CFrame.new(pos + Vector3.new(0, 1.5, 0)), warna, nil, 1)
	for i = 1, 8 do
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.Angles(0, i / 8 * math.pi * 2, 0)
		at.Parent = pusatAsap
		local pijar = i % 2 == 0
		local e = emitter(at, TEKSTUR_ASAP, if pijar then warna else Color3.fromRGB(120, 112, 104), {
			Rate = 0,
			LightEmission = if pijar then 0.6 else 0,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(22, 5),
			Speed = NumberRange.new(radius * 1.8, radius * 3.4),
			Drag = 3,
			Lifetime = NumberRange.new(0.8, 1.6),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-50, 50),
			Size = NumberSequence.new(radius * 0.14, radius * 0.42),
			Transparency = NumberSequence.new(if pijar then 0.72 else 0.55, 1),
		})
		e:Emit(Quality.count(7))
	end
	Debris:AddItem(titik, 0.6)
	Debris:AddItem(pusatAsap, 1.8)
end

-- Hantaman penuh: kilau, kubah, riak tanah, retakan, pilar, asap, lalu denyut susulan.
function Alat.hantaman(
	pos: Vector3,
	warna: Color3,
	radius: number,
	tinggiTanah: number?,
	tanpaPilar: boolean?
)
	Alat.dorongKamera(pos, 1)
	kilatLayar(pos, warna, 0.24)
	Alat.sapuan(pos, warna, radius)
	if not tanpaPilar then
		pilar(pos, warna, radius * 0.5, 130, 0.9)
	end
	Alat.kubah(pos, warna, radius * 1.15, 0.65)
	Alat.gelombangTanah(pos, radius * 1.35, 0.38, tinggiTanah or 6)
	Alat.retakan(pos, radius * 1.2, warna, 2.2)
	ring(pos + Vector3.new(0, 1.5, 0), warna:Lerp(PUTIH, 0.5), radius * 1.1, 0.35, 1.4)
	bara(pos, warna, radius * 1.2, 1.8)
	flash(pos + Vector3.new(0, 7, 0), warna, 60, 11, 0.9)
	task.delay(0.22, ring, pos + Vector3.new(0, 1.5, 0), warna, radius * 1.8, 0.7, 2.2)
end

-- Awan badai bergulung dari partikel asap berlapis yang berputar mengelilingi mata badai.
-- Tiap lapis menempel pada satu part, jadi memutar part ikut memutar seluruh gumpalannya.
-- r: jari-jari, y: tinggi dari pusat, tebal: tebal lapis, putar: radian per detik.
local LAPIS_AWAN = {
	{ r = 36, y = 7, tebal = 7, putar = 0.45, ukuran = 17, rate = 44, warna = Color3.fromRGB(104, 112, 138) },
	{ r = 38, y = 0, tebal = 5, putar = 0.7, ukuran = 15, rate = 52, warna = Color3.fromRGB(46, 51, 70) },
	{ r = 27, y = -6, tebal = 4, putar = 1.3, ukuran = 11, rate = 44, warna = Color3.fromRGB(22, 24, 38) },
	-- Gumpalan terang yang jarang di sisi bawah, supaya lekuk awan terbaca di antara yang gelap.
	{ r = 34, y = -8, tebal = 3, putar = 1, ukuran = 8, rate = 34, warna = Color3.fromRGB(84, 92, 122) },
	-- Corong pusaran yang menjulur ke arah sasaran.
	{ r = 13, y = -14, tebal = 5, putar = 2.6, ukuran = 8, rate = 36, warna = Color3.fromRGB(30, 32, 50) },
	{ r = 6, y = -23, tebal = 6, putar = 4.2, ukuran = 5, rate = 34, warna = Color3.fromRGB(52, 57, 82) },
}

function Alat.awanBadai(pusat: CFrame, pijar: Color3, tumbuh: number)
	-- Kualitas rendah memakai gumpalan lebih sedikit tetapi lebih besar supaya awan tetap rapat.
	local besar = ({ 1.45, 1.15, 1 })[Quality.level]
	local lapis = {}
	for i, l in LAPIS_AWAN do
		local p =
			part(Vector3.new(l.r * 0.5, l.tebal, l.r * 0.5), pusat * CFrame.new(0, l.y, 0), l.warna, nil, 1)
		tween(p, tumbuh, { Size = Vector3.new(l.r * 2, l.tebal, l.r * 2) })
		local e = emitter(p, TEKSTUR_ASAP, l.warna, {
			Rate = l.rate,
			Color = ColorSequence.new(l.warna),
			LightEmission = 0,
			LightInfluence = 0.25,
			LockedToPart = true,
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Speed = NumberRange.new(0.5, 2.5),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(1.5, 2.4),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-70, 70),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, l.ukuran * besar * 0.45, l.ukuran * 0.1),
				NumberSequenceKeypoint.new(0.3, l.ukuran * besar, l.ukuran * 0.25),
				NumberSequenceKeypoint.new(1, l.ukuran * besar * 1.25, l.ukuran * 0.25),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.15, 0.12),
				NumberSequenceKeypoint.new(0.65, 0.25),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
		-- Rentetan awal supaya awan sudah rapat sebelum petir menyambar.
		for j = 0, 3 do
			task.delay(tumbuh * j / 5, function()
				e:Emit(Quality.count(l.rate * 0.3))
			end)
		end
		lapis[i] = { part = p, emitter = e }
	end

	-- Kilat di dalam awan: gumpalan menyala sesaat di antara lapisan gelap.
	local nyala = part(Vector3.new(56, 6, 56), pusat * CFrame.new(0, -5, 0), pijar, nil, 1)
	local kilau = emitter(nyala, TEKSTUR_ASAP, pijar, {
		Rate = 0,
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 4,
		Speed = NumberRange.new(0),
		Lifetime = NumberRange.new(0.12, 0.28),
		Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(13, 21),
		Transparency = NumberSequence.new(0.25, 1),
		ZOffset = 6,
	})

	local awan = {}
	function awan.putar(t: number)
		for i, l in LAPIS_AWAN do
			lapis[i].part.CFrame = pusat * CFrame.new(0, l.y, 0) * CFrame.Angles(0, t * l.putar, 0)
		end
	end
	function awan.kilat()
		kilau:Emit(Quality.count(3))
	end
	function awan.pudar()
		for _, l in lapis do
			l.emitter.Enabled = false
			Debris:AddItem(l.part, 2.4)
		end
		Debris:AddItem(nyala, 0.3)
	end
	return awan
end

---------------------------------------------------------------- proyektil

local proyektil: { [number]: { part: BasePart, conn: RBXScriptConnection, model: Folder? } } = {}

local function hentikan(id: number)
	local p = proyektil[id]
	if p then
		proyektil[id] = nil
		p.conn:Disconnect()
		for _, e in p.part:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false
			elseif e:IsA("Light") then
				e:Destroy()
			end
		end
		p.part.Transparency = 1
		p.part.Parent = folder
		Debris:AddItem(p.part, 1)
		if p.model then
			-- Badan naga pecah menjadi kubus dari sebagian baloknya.
			for i, ruas in p.model:GetChildren() do
				if i % 9 == 0 and ruas:IsA("BasePart") then
					cubes(ruas.Position, ruas.Color, 3, 16, 1)
				end
			end
			p.model:Destroy()
		end
	end
end

Alat.folder = folder
Alat.PUTIH = PUTIH
Alat.BATU = BATU
Alat.TEKSTUR_API = TEKSTUR_API
Alat.TEKSTUR_ASAP = TEKSTUR_ASAP
Alat.TEKSTUR_KILAU = TEKSTUR_KILAU
Alat.part = part
Alat.denganMesh = denganMesh
Alat.tween = tween
Alat.flash = flash
Alat.cubes = cubes
Alat.ring = ring
Alat.emitter = emitter
Alat.smoke = smoke
Alat.shake = shake
Alat.gerak = gerak
Alat.membal = membal
Alat.kilatLayar = kilatLayar
Alat.segel = segel
Alat.pilar = pilar
Alat.bara = bara
Alat.jejakCahaya = jejakCahaya
Alat.inti = inti
Alat.proyektil = proyektil
Alat.hentikan = hentikan

return Alat
