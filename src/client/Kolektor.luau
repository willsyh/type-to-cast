-- Menampilkan hadiah koleksi (gelar, jejak, kristal, mahkota) pada semua pemain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Koleksi = require(ReplicatedStorage.Shared.Koleksi)
local Quality = require(script.Parent.Quality)

local Kolektor = {}

local EMAS = Color3.fromRGB(226, 178, 88)
local PERMATA = Color3.fromRGB(214, 52, 84)
local BALOK_MAHKOTA = 8

type Hiasan = {
	root: BasePart,
	kepala: BasePart,
	peringkat: number,
	milik: { Instance },
	kristal: { BasePart },
	mahkota: { BasePart },
}

local daftar: { [Player]: Hiasan } = {}

local function balok(ukuran: Vector3, warna: Color3, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Size, p.Color, p.Material = ukuran, warna, material
	p.Parent = parent
	return p
end

local function lepas(player: Player)
	local h = daftar[player]
	if h then
		for _, inst in h.milik do
			inst:Destroy()
		end
		daftar[player] = nil
	end
end

local function buatGelar(kepala: BasePart, p: Koleksi.Peringkat): BillboardGui
	local papan = Instance.new("BillboardGui")
	papan.Name = "Gelar"
	papan.Size = UDim2.fromOffset(200, 26)
	papan.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	papan.MaxDistance = 90
	papan.Adornee = kepala
	local teks = Instance.new("TextLabel")
	teks.BackgroundTransparency = 1
	teks.Size = UDim2.fromScale(1, 1)
	teks.Font = Enum.Font.GrenzeGotisch
	teks.TextSize = 22
	teks.Text = p.gelar
	teks.TextColor3 = p.warna
	teks.TextStrokeTransparency = 0.4
	teks.Parent = papan
	papan.Parent = kepala
	return papan
end

local function pasang(player: Player, root: BasePart, kepala: BasePart, peringkat: number)
	local p = Koleksi.PERINGKAT[peringkat]
	local folder = Instance.new("Folder")
	folder.Name = "HiasanKolektor"
	folder.Parent = workspace
	local h: Hiasan = {
		root = root,
		kepala = kepala,
		peringkat = peringkat,
		milik = { folder, buatGelar(kepala, p) },
		kristal = {},
		mahkota = {},
	}
	if peringkat >= 2 then
		local ujung = {}
		for i, x in { -0.7, 0.7 } do
			local at = Instance.new("Attachment")
			at.Position = Vector3.new(x, -2.6, 0.4)
			at.Parent = root
			ujung[i] = at
			table.insert(h.milik, at)
		end
		local jejak = Instance.new("Trail")
		jejak.Attachment0, jejak.Attachment1 = ujung[1], ujung[2]
		jejak.Color = ColorSequence.new(p.warna)
		jejak.LightEmission = 0.8
		jejak.Lifetime = 0.7
		jejak.Transparency = NumberSequence.new(0.35, 1)
		jejak.WidthScale = NumberSequence.new(1, 0.1)
		jejak.Parent = folder
	end
	if peringkat >= 3 then
		for i = 1, 3 do
			h.kristal[i] = balok(Vector3.new(0.35, 0.8, 0.35), p.warna, Enum.Material.Neon, folder)
		end
	end
	if peringkat >= 4 then
		-- Mahkota: gigi tinggi dan rendah berselang-seling, permata di gigi rendah.
		for i = 1, BALOK_MAHKOTA do
			local tinggi = i % 2 == 0
			h.mahkota[i] = balok(
				if tinggi then Vector3.new(0.5, 0.75, 0.16) else Vector3.new(0.5, 0.4, 0.2),
				if tinggi then EMAS else PERMATA,
				if tinggi then Enum.Material.Metal else Enum.Material.Neon,
				folder
			)
		end
	end
	daftar[player] = h
end

-- Karakter bisa keluar-masuk lewat streaming, jadi keadaan dicocokkan berkala.
local function cocokkan()
	for player in daftar do
		if player.Parent ~= Players then
			lepas(player)
		end
	end
	local kamera = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local peringkat = Koleksi.peringkat(player:GetAttribute("Koleksi") or 0)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local kepala = character and character:FindFirstChild("Head")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local layak = peringkat > 0
			and root
			and kepala
			and humanoid
			and humanoid.Health > 0
			and (root.Position - kamera).Magnitude < Quality.effectRange()
		local h = daftar[player]
		if h and (not layak or h.root ~= root or h.kepala ~= kepala or h.peringkat ~= peringkat) then
			lepas(player)
			h = nil
		end
		if layak and not h then
			pasang(player, root, kepala, peringkat)
		end
	end
end

local function gerakkan()
	local t = os.clock()
	local parts, tujuan = {}, {}
	for _, h in daftar do
		for i, k in h.kristal do
			local a = t * 1.4 + i / #h.kristal * math.pi * 2
			table.insert(parts, k)
			table.insert(
				tujuan,
				CFrame.new(
					h.root.Position
						+ Vector3.new(math.cos(a) * 3, 0.8 + math.sin(t * 2 + i) * 0.5, math.sin(a) * 3)
				) * CFrame.Angles(0.35, t * 2, 0.35)
			)
		end
		local dasar = h.kepala.CFrame * CFrame.new(0, h.kepala.Size.Y / 2 + 0.45, 0)
		for i, m in h.mahkota do
			table.insert(parts, m)
			table.insert(
				tujuan,
				dasar
					* CFrame.Angles(0, i / #h.mahkota * math.pi * 2, 0)
					* CFrame.new(0, if i % 2 == 0 then 0.17 else 0, -0.68)
			)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, tujuan, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Kolektor.start()
	Players.PlayerRemoving:Connect(lepas)
	RunService.RenderStepped:Connect(gerakkan)
	task.spawn(function()
		while true do
			cocokkan()
			task.wait(0.4)
		end
	end)
end

return Kolektor
