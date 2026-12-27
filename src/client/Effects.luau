-- Efek mantra biasa dan pintu masuk semua efek. Hanya tampilan; kerusakan dihitung server.
-- Mantra premium ada di VfxPremium, alat bersama di EfekAlat.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Spells = require(ReplicatedStorage.Shared.Spells)
local Alat = require(script.Parent.EfekAlat)
local Premium = require(script.Parent.VfxPremium)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)

local Effects = {}

local PUTIH = Alat.PUTIH
local BATU = Alat.BATU
local TEKSTUR_API = Alat.TEKSTUR_API
local TEKSTUR_KILAU = Alat.TEKSTUR_KILAU
local part = Alat.part
local denganMesh = Alat.denganMesh
local tween = Alat.tween
local flash = Alat.flash
local cubes = Alat.cubes
local ring = Alat.ring
local emitter = Alat.emitter
local smoke = Alat.smoke
local shake = Alat.shake
local proyektil = Alat.proyektil
local hentikan = Alat.hentikan
local rng = Random.new()

local handlers: { [string]: (any) -> () } = {}

function handlers.Proyektil(d)
	if Spells.byId[d.spell].premium then
		Premium.handlers.Proyektil(d)
		return
	end
	local warna = Spells.byId[d.spell].warna
	local api = d.spell == "Ignis"
	local p = part(
		if api then Vector3.one * 2.4 else Vector3.new(0.9, 0.9, 6),
		CFrame.lookAlong(d.asal, d.arah),
		warna,
		if api then nil else Enum.Material.Ice
	) :: BasePart
	if not api then
		p.Size = Vector3.new(1.6, 1.6, 7)
		p = denganMesh(p :: Part, "TombakEs", Enum.Material.Glass)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = warna, 22, 3
	light.Parent = p
	emitter(p, if api then TEKSTUR_API else TEKSTUR_KILAU, warna, {
		Rate = if api then 90 else 60,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.25, 0.55),
		Size = NumberSequence.new(if api then 2.4 else 0.9, 0),
	})
	Sfx.play(if api then "ignis_lempar" else "es_lempar", d.asal)

	local t = 0
	local conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local jauh = math.min(t * d.kecepatan, d.jarak)
		local cf = CFrame.lookAlong(d.asal + d.arah * jauh, d.arah)
		p.CFrame = if api then cf * CFrame.Angles(t * 9, t * 7, 0) else cf * CFrame.Angles(0, 0, t * 12)
		if t * d.kecepatan > d.jarak + d.kecepatan then
			hentikan(d.id)
		end
	end)
	proyektil[d.id] = { part = p, conn = conn }
end

function handlers.Benturan(d)
	if Spells.byId[d.spell].premium then
		Premium.handlers.Benturan(d)
		return
	end
	hentikan(d.id)
	local warna = Spells.byId[d.spell].warna
	if d.spell == "Ignis" then
		cubes(d.pos, warna, 22, 34 * d.skala, 1.5 * d.skala)
		ring(d.pos, warna, 12 * d.skala, 0.4, 1.2 * d.skala)
		smoke(d.pos, 10, 5)
		flash(d.pos, warna, 40, 6, 0.4)
		Sfx.play("ignis_ledak", d.pos)
		shake(d.pos, 0.45)
	else
		cubes(d.pos, warna, 14, 24, 0.9, Enum.Material.Ice)
		flash(d.pos, warna, 22, 3, 0.3)
		Sfx.play("es_pecah", d.pos)
		shake(d.pos, 0.2)
	end
end

function handlers.Lingkaran(d)
	local root = d.character and d.character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local pos = root.Position - Vector3.new(0, 2.7, 0)
	local warna = Spells.byId[d.spell].warna
	-- Dua persegi berputar berlawanan arah membentuk segel.
	for i, putar in { 1, -1 } do
		for sisi = 0, 3 do
			local function cf(sudut: number, r: number): CFrame
				return CFrame.new(pos) * CFrame.Angles(0, sudut + sisi * math.pi / 2, 0) * CFrame.new(0, 0, r)
			end
			local awal = (i - 1) * math.pi / 4
			local p = part(Vector3.new(4, 0.12, 0.25), cf(awal, 2), warna)
			tween(p, 0.7, {
				CFrame = cf(awal + putar * 1.1, 4.2),
				Size = Vector3.new(8.4, 0.12, 0.12),
				Transparency = 1,
			})
			Debris:AddItem(p, 0.7)
		end
	end
	flash(root.Position, warna, 16, 2, 0.5)
	if Spells.byId[d.spell].premium then
		Premium.aura(d.character, warna)
	end
end

function handlers.Angin(d)
	local warna = Spells.byId.Ventus.warna
	for i = 1, 22 do
		local sebar = CFrame.lookAlong(d.pos, d.arah)
			* CFrame.Angles(rng:NextNumber(-0.12, 0.25), rng:NextNumber(-0.6, 0.6), 0)
		local p = part(
			Vector3.new(0.3, 0.3, rng:NextNumber(3, 8)),
			sebar * CFrame.new(0, rng:NextNumber(-1, 3), -3),
			warna,
			nil,
			0.35
		)
		local t = rng:NextNumber(0.3, 0.6)
		tween(p, t, { CFrame = p.CFrame * CFrame.new(0, 0, -42), Transparency = 1 })
		Debris:AddItem(p, t)
		if i % 6 == 0 then
			smoke((sebar * CFrame.new(0, -1.5, -i)).Position, 2, 3)
		end
	end
	Sfx.play("angin", d.pos)
	shake(d.pos, 0.25)
end

function handlers.Duri(d)
	for i, titik in d.titik do
		task.delay(0.1 + i * 0.07, function()
			for j = 1, 3 do
				local t = rng:NextNumber(5, 10) * (if j == 1 then 1.2 else 0.7)
				local cf = CFrame.new(titik + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2)))
					* CFrame.Angles(
						rng:NextNumber(-0.35, 0.35),
						rng:NextNumber(0, 6),
						rng:NextNumber(-0.35, 0.35)
					)
				local p =
					part(Vector3.new(2.2, t, 2.2), cf * CFrame.new(0, -t, 0), BATU, Enum.Material.Slate) :: BasePart
				p.CastShadow = true
				p = denganMesh(p :: Part, "DuriBatu")
				tween(p, 0.13, { CFrame = cf * CFrame.new(0, t * 0.35, 0) }, Enum.EasingStyle.Back)
				task.delay(1.1, function()
					tween(
						p,
						0.5,
						{ CFrame = cf * CFrame.new(0, -t, 0) },
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.In
					)
				end)
				Debris:AddItem(p, 1.7)
			end
			cubes(titik, BATU, 5, 20, 0.8, Enum.Material.Slate)
			Sfx.play("duri", titik, 0.85 + i * 0.04)
			shake(titik, 0.14)
		end)
	end
end

function handlers.Perisai(d)
	local root = d.character and d.character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local warna = Spells.byId.Aegis.warna
	local panel = {}
	for i = 1, 6 do
		panel[i] = part(Vector3.new(3.4, 5.6, 0.25), root.CFrame, warna, Enum.Material.ForceField, 0.1)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = warna, 14, 1.4
	light.Parent = panel[1]
	Sfx.play("perisai", root.Position)

	local mulai = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - mulai
		-- Nilai atribut bisa tiba sedikit setelah efek ini, jadi beri jeda.
		local habis = t > 0.6 and (d.character:GetAttribute("Perisai") or 0) <= 0
		if t > d.lama or habis or not root.Parent then
			conn:Disconnect()
			for _, p in panel do
				p:Destroy()
			end
			if root.Parent then
				cubes(root.Position, warna, 12, 16, 0.7)
			end
			return
		end
		local r = 4.2 * math.min(1, t * 6)
		for i, p in panel do
			p.CFrame = CFrame.new(root.Position)
				* CFrame.Angles(0, t * 1.3 + i / 6 * math.pi * 2, 0)
				* CFrame.new(0, 0, r)
		end
	end)
end

function handlers.Sembuh(d)
	local warna = Spells.byId.Sanare.warna
	ring(d.pos - Vector3.new(0, 2.6, 0), warna, 18, 0.8, 1)
	for _ = 1, 26 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(1, 13)
		local cf = CFrame.new(d.pos + Vector3.new(math.cos(a) * r, -2, math.sin(a) * r))
		local t = rng:NextNumber(0.7, 1.4)
		-- Tanda tambah dari dua balok.
		for _, ukuran in { Vector3.new(1.3, 0.4, 0.4), Vector3.new(0.4, 1.3, 0.4) } do
			local p = part(ukuran, cf, warna)
			tween(p, t, { CFrame = cf + Vector3.new(0, rng:NextNumber(7, 9), 0), Transparency = 1 })
			Debris:AddItem(p, t)
		end
	end
	flash(d.pos, warna, 30, 3, 0.8)
	Sfx.play("sembuh", d.pos)
end

function handlers.Kedip(d)
	local warna = Spells.byId.Umbra.warna
	for _, pos in { d.dari, d.ke } do
		cubes(pos, warna, 16, 18, 1)
		smoke(pos, 5, 4)
		flash(pos, warna, 20, 3, 0.4)
	end
	Sfx.play("kedip", d.ke)
end

-- Batu yang runtuh dari bangunan: salinan lokal yang jatuh sungguhan.
function handlers.Runtuh(d)
	local tengah = Vector3.zero
	for _, b in d.puing do
		tengah += b.cf.Position / #d.puing
	end
	for i = 1, Quality.count(#d.puing) do
		local b = d.puing[i]
		local p = part(b.ukuran:Min(Vector3.one * 7), b.cf, b.warna, Enum.Material.Cobblestone)
		p.CanCollide = true
		p.CollisionGroup = "Puing"
		p.Anchored = false
		p.AssemblyLinearVelocity =
			Vector3.new(rng:NextNumber(-22, 22), rng:NextNumber(4, 30), rng:NextNumber(-22, 22))
		p.AssemblyAngularVelocity =
			Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-5, 5), rng:NextNumber(-5, 5))
		task.delay(rng:NextNumber(2.4, 3.6), function()
			tween(p, 0.6, { Size = Vector3.one * 0.1 })
			Debris:AddItem(p, 0.6)
		end)
	end
	smoke(tengah, 16, 11)
	Sfx.play("runtuh", tengah)
	shake(tengah, 0.4)
end

function handlers.NaikLevel(d)
	local root = d.character and d.character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local emas = Color3.fromRGB(255, 206, 104)
	local kaki = root.Position - Vector3.new(0, 2.6, 0)
	for i = 0, 2 do
		task.delay(i * 0.14, ring, kaki + Vector3.new(0, i * 2.4, 0), emas, 10 - i * 2, 0.6, 1)
	end
	cubes(root.Position, emas, 26, 32, 1)
	flash(root.Position, emas, 34, 4, 0.8)
	Sfx.play("naik_level", root.Position)
end

for nama, fn in Premium.handlers do
	-- Proyektil dan Benturan dipakai bersama; pembagiannya ada di atas.
	if not handlers[nama] then
		handlers[nama] = fn
	end
end

function Effects.damageNumber(pos: Vector3, amount: number)
	local p =
		part(Vector3.one * 0.1, CFrame.new(pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 4, 0)), PUTIH, nil, 1)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(5, 2.4)
	gui.AlwaysOnTop = true
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GrenzeGotisch
	label.TextScaled = true
	label.TextColor3 = if amount > 0 then Color3.fromRGB(255, 226, 150) else Color3.fromRGB(190, 200, 210)
	label.TextStrokeTransparency = 0.3
	label.Text = if amount > 0 then tostring(amount) else "Tertahan"
	label.Parent = gui
	tween(p, 0.9, { CFrame = p.CFrame + Vector3.new(0, 4, 0) })
	tween(
		label,
		0.9,
		{ TextTransparency = 1, TextStrokeTransparency = 1 },
		Enum.EasingStyle.Quint,
		Enum.EasingDirection.In
	)
	Debris:AddItem(p, 0.9)
end

function Effects.fizzle(pos: Vector3)
	smoke(pos, 6, 2.5)
	cubes(pos, Color3.fromRGB(120, 112, 104), 8, 10, 0.5)
end

function Effects.play(nama: string, data: any)
	local handler = handlers[nama]
	-- Lewati efek yang terlalu jauh untuk terlihat. "Benturan" tetap jalan karena
	-- menghentikan proyektil, dan "Belah" panjangnya ratusan stud.
	local pos: Vector3? = data.pos or data.asal or data.dari or (data.titik and data.titik[1])
	if pos and nama ~= "Benturan" and nama ~= "Belah" then
		if (workspace.CurrentCamera.CFrame.Position - pos).Magnitude > Quality.effectRange() then
			return
		end
	end
	if handler then
		handler(data)
	end
end

return Effects
