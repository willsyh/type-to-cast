-- Animasi saat mengetik: segel di kaki, kubus rune yang mengorbit, dan zoom kamera.
-- Setiap huruf benar menambah satu kubus dan membuat segel makin besar dan terang.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local TypingFx = {}

local FOV_NORMAL = 70
local FOV_FOKUS = 60

type Kubus = { part: Part, lahir: number, sudut: number, tinggi: number }

local folder: Folder? = nil
local segel: { Part } = {}
local kubus: { Kubus } = {}
local light: PointLight? = nil
local conn: RBXScriptConnection? = nil
local progress, tampil = 0, 0
local warna = Color3.fromRGB(238, 226, 198)

local function part(size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Neon
	p.Color = warna
	p.Size = size
	p.Parent = parent
	return p
end

local function setFov(v: number, t: number, style: Enum.EasingStyle?)
	if not GuiService.ReducedMotionEnabled then
		TweenService:Create(
			workspace.CurrentCamera,
			TweenInfo.new(t, style or Enum.EasingStyle.Quad),
			{ FieldOfView = v }
		):Play()
	end
end

local function bersihkan()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(segel)
	table.clear(kubus)
	light = nil
end

function TypingFx.start(root: BasePart)
	bersihkan()
	progress, tampil = 0, 0
	warna = Color3.fromRGB(238, 226, 198)
	local f = Instance.new("Folder")
	f.Name = "SegelKetik"
	f.Parent = workspace
	folder = f

	-- 8 sisi dua persegi, lalu 12 kubus kecil di lingkar luar.
	for _ = 1, 20 do
		table.insert(segel, part(Vector3.one * 0.2, f))
	end
	local l = Instance.new("PointLight")
	l.Range, l.Brightness = 10, 0
	l.Parent = segel[1]
	light = l

	local mulai = os.clock()
	conn = RunService.RenderStepped:Connect(function(dt)
		if not root.Parent then
			bersihkan()
			return
		end
		local t = os.clock() - mulai
		tampil += (progress - tampil) * math.min(1, dt * 12)
		local muncul = math.min(1, t * 5)
		local r = (2 + tampil * 3) * muncul
		local kaki = CFrame.new(root.Position - Vector3.new(0, 2.75, 0))
		local cepat = 0.6 + tampil * 1.4

		for i = 1, 8 do
			local arah = if i <= 4 then 1 else -1
			local a = arah * t * cepat + (i - 1) * math.pi / 2 + (if i > 4 then math.pi / 4 else 0)
			segel[i].Size = Vector3.new(r * 2, 0.1, 0.12 + tampil * 0.16)
			segel[i].CFrame = kaki * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, r)
			segel[i].Transparency = 0.55 - tampil * 0.5
			segel[i].Color = warna
		end
		for i = 9, 20 do
			local menyala = (i - 8) / 12 <= tampil + 0.02
			local a = -t * cepat * 0.7 + i / 12 * math.pi * 2
			segel[i].Size = Vector3.one * (if menyala then 0.45 else 0.2)
			segel[i].CFrame = kaki
				* CFrame.Angles(0, a, 0)
				* CFrame.new(0, 0.1, r * 1.62)
				* CFrame.Angles(t, t, 0)
			segel[i].Transparency = if menyala then 0 else 0.6
			segel[i].Color = warna
		end
		if light then
			light.Color = warna
			light.Range = 10 + tampil * 16
			light.Brightness = 0.5 + tampil * 3
		end

		for _, k in kubus do
			local umur = os.clock() - k.lahir
			local masuk = math.min(1, umur * 4)
			local a = k.sudut + t * (1.6 + tampil * 2.4)
			local jari = 1 + 2.3 * masuk
			k.part.CFrame = CFrame.new(root.Position)
				* CFrame.Angles(0, a, 0)
				* CFrame.new(0, k.tinggi + math.sin(t * 2 + k.sudut) * 0.25, jari)
				* CFrame.Angles(t * 2, t * 3, 0)
			-- Kubus baru muncul besar lalu mengecil ke ukuran tetap.
			k.part.Size = Vector3.one * (0.34 + 0.6 * (1 - masuk))
			k.part.Color = warna:Lerp(Color3.new(1, 1, 1), 1 - masuk)
		end
	end)
	setFov(FOV_NORMAL - 3, 0.3)
end

function TypingFx.letter(p: number, color: Color3)
	if not folder then
		return
	end
	progress = p
	warna = color
	local n = #kubus
	table.insert(kubus, {
		part = part(Vector3.one, folder),
		lahir = os.clock(),
		-- Sudut emas menyebar kubus merata berapa pun jumlahnya.
		sudut = n * 2.39996,
		tinggi = -1.8 + (n % 9) * 0.5,
	})
	setFov(FOV_NORMAL - 3 - (FOV_NORMAL - FOV_FOKUS - 3) * p, 0.15)
end

-- berhasil: kubus tersedot ke badan lalu kamera menghentak. Gagal: kubus berjatuhan.
function TypingFx.stop(berhasil: boolean)
	local f = folder
	if not f then
		return
	end
	if conn then
		conn:Disconnect()
		conn = nil
	end
	local pusat = segel[1].Position
	for _, k in kubus do
		local tujuan = if berhasil
			then CFrame.new(pusat.X, pusat.Y + 3.4, pusat.Z)
			else CFrame.new(k.part.Position - Vector3.new(0, 4, 0))
		TweenService:Create(
			k.part,
			TweenInfo.new(if berhasil then 0.12 else 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ CFrame = tujuan, Size = Vector3.one * 0.05, Transparency = if berhasil then 0 else 1 }
		):Play()
	end
	for _, p in segel do
		TweenService:Create(p, TweenInfo.new(0.25), {
			Transparency = 1,
			Size = if berhasil then p.Size * 1.6 else p.Size * 0.3,
		}):Play()
	end
	folder = nil
	table.clear(segel)
	table.clear(kubus)
	light = nil
	task.delay(0.5, f.Destroy, f)

	if berhasil and not GuiService.ReducedMotionEnabled then
		workspace.CurrentCamera.FieldOfView = 80
		setFov(FOV_NORMAL, 0.5, Enum.EasingStyle.Back)
	else
		setFov(FOV_NORMAL, 0.3)
	end
end

return TypingFx
