-- Buku grimoire 3D. Status buka/tutup ada di atribut "Grimoire" pada karakter (diatur server),
-- jadi semua pemain melihat siapa yang sedang membuka bukunya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Sfx)

local Grimoire = {}

-- Warna sampul berubah tiap beberapa level.
local function warnaSampul(level: number): Color3
	if level >= 10 then
		return Color3.fromRGB(34, 28, 58)
	elseif level >= 8 then
		return Color3.fromRGB(28, 78, 80)
	elseif level >= 5 then
		return Color3.fromRGB(46, 58, 104)
	end
	return Color3.fromRGB(74, 34, 40)
end
local EMAS = Color3.fromRGB(214, 168, 84)
local KERTAS = Color3.fromRGB(236, 224, 194)
local TINTA = Color3.fromRGB(64, 54, 48)

-- Pemilik mantra premium: sampul gading, sudut dan tulisan emas menyala.
local SAMPUL_KOLEKTOR = Color3.fromRGB(226, 212, 180)
local EMAS_NYALA = Color3.fromRGB(255, 196, 84)

local LEBAR, TINGGI = 1.7, 2.3
local LAMA_BUKA = 0.45
local LAMA_BALIK = 0.3

type Buku = {
	folder: Folder,
	root: BasePart,
	buka: number, -- 0 tertutup, 1 terbuka
	target: number,
	bagian: { { part: Part, sisi: number, offset: CFrame } },
	lembar: Part,
	balik: number, -- waktu mulai lembar terakhir dibalik
	cahaya: PointLight,
}

local daftar: { [Model]: Buku } = {}
local balikLokal = 0
local warnaLokal = EMAS

local function part(size: Vector3, color: Color3, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.Color, p.Material = size, color, material
	p.Parent = parent
	return p
end

local function buatBuku(root: BasePart, level: number, kolektor: boolean): Buku
	local folder = Instance.new("Folder")
	folder.Name = "Grimoire"
	local SAMPUL = if kolektor then SAMPUL_KOLEKTOR else warnaSampul(level)
	local warnaSudut = if kolektor then EMAS_NYALA else EMAS
	local bahanSudut = if kolektor then Enum.Material.Neon else Enum.Material.Metal
	local bagian = {}
	local function tambah(sisi: number, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
		table.insert(bagian, { part = part(size, color, material, folder), sisi = sisi, offset = offset })
	end
	-- Tiap sisi berengsel di punggung buku; offset dihitung dari engsel, muka halaman ke arah +Y.
	for _, sisi in { -1, 1 } do
		local x = sisi * LEBAR / 2
		tambah(sisi, Vector3.new(LEBAR, 0.12, TINGGI), CFrame.new(x, 0, 0), SAMPUL, Enum.Material.Leather)
		tambah(
			sisi,
			Vector3.new(LEBAR - 0.16, 0.2, TINGGI - 0.2),
			CFrame.new(x, 0.15, 0),
			KERTAS,
			Enum.Material.SmoothPlastic
		)
		for _, z in { -1, 1 } do
			tambah(
				sisi,
				Vector3.new(0.34, 0.16, 0.34),
				CFrame.new(sisi * (LEBAR - 0.14), 0, z * (TINGGI / 2 - 0.14)),
				warnaSudut,
				bahanSudut
			)
		end
		for i = 0, 4 do
			local panjang = if i == 4 then 0.7 else 1.2
			tambah(
				sisi,
				Vector3.new(panjang, 0.02, 0.09),
				CFrame.new(x - (1.2 - panjang) / 2, 0.26, -0.75 + i * 0.36),
				if kolektor then EMAS_NYALA else TINTA,
				if kolektor then Enum.Material.Neon else Enum.Material.SmoothPlastic
			)
		end
	end
	local lembar =
		part(Vector3.new(LEBAR - 0.2, 0.03, TINGGI - 0.24), KERTAS, Enum.Material.SmoothPlastic, folder)
	local cahaya = Instance.new("PointLight")
	cahaya.Color, cahaya.Range, cahaya.Brightness = EMAS, 9, 0
	cahaya.Parent = lembar
	folder.Parent = workspace
	return {
		folder = folder,
		root = root,
		buka = 0,
		target = 1,
		bagian = bagian,
		lembar = lembar,
		balik = 0,
		cahaya = cahaya,
	}
end

local function perbarui(dt: number)
	for character, b in daftar do
		b.buka = math.clamp(b.buka + (if b.target > b.buka then 1 else -1) * dt / LAMA_BUKA, 0, 1)
		if not b.root.Parent or (b.target == 0 and b.buka <= 0) then
			b.folder:Destroy()
			daftar[character] = nil
			continue
		end
		local lokal = character == Players.LocalPlayer.Character
		local halus = b.buka * b.buka * (3 - 2 * b.buka)
		local t = os.clock()
		-- Melayang di samping depan supaya tidak menutupi bidikan.
		local dasar = b.root.CFrame
			* CFrame.new(1.9, 0.5 * halus + math.sin(t * 2) * 0.12 - (1 - halus), -2.3)
			* CFrame.Angles(math.rad(38), math.rad(-14), 0)
		-- Tertutup: kedua sampul tegak berhadapan. Terbuka: hampir rata.
		local sudut = math.rad(88 - 74 * halus)
		for _, g in b.bagian do
			g.part.CFrame = dasar * CFrame.Angles(0, 0, g.sisi * sudut) * g.offset
			g.part.Transparency = math.max(0, 1 - b.buka * 4)
		end

		local mulaiBalik = if lokal then balikLokal else b.balik
		local p = math.clamp((t - mulaiBalik) / LAMA_BALIK, 0, 1)
		b.lembar.Transparency = if p < 1 and b.buka >= 1 then 0 else 1
		b.lembar.CFrame = dasar
			* CFrame.Angles(0, 0, sudut + p * (math.pi - 2 * sudut))
			* CFrame.new(LEBAR / 2, 0.3 * (1 - 2 * p), 0)
		b.cahaya.Color = if lokal then warnaLokal else EMAS
		b.cahaya.Brightness = halus * (1.2 + 0.3 * math.sin(t * 5))
	end
end

local function amati(character: Model)
	local function berubah()
		local buka = character:GetAttribute("Grimoire") == true
		local ada = daftar[character]
		if ada then
			ada.target = if buka then 1 else 0
		elseif buka then
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local pemilik = Players:GetPlayerFromCharacter(character)
				daftar[character] = buatBuku(
					root,
					pemilik and pemilik:GetAttribute("Level") or 1,
					pemilik ~= nil and (pemilik:GetAttribute("Koleksi") or 0) > 0
				)
				Sfx.play("grimoire", root.Position)
			end
		end
	end
	character:GetAttributeChangedSignal("Grimoire"):Connect(berubah)
	berubah()
end

function Grimoire.isOpen(): boolean
	local character = Players.LocalPlayer.Character
	return character ~= nil and character:GetAttribute("Grimoire") == true
end

function Grimoire.setOpen(buka: boolean)
	ReplicatedStorage.Remotes.Grimoire:FireServer(buka)
end

-- Membalik satu halaman; dipanggil saat pemain mengetik huruf benar.
function Grimoire.flip(warna: Color3)
	warnaLokal = warna
	if os.clock() - balikLokal > LAMA_BALIK then
		balikLokal = os.clock()
	end
end

function Grimoire.start(onChanged: (boolean) -> ())
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(amati)
		if player.Character then
			amati(player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	RunService.RenderStepped:Connect(perbarui)

	local terakhir = false
	RunService.Heartbeat:Connect(function()
		local kini = Grimoire.isOpen()
		if kini ~= terakhir then
			terakhir = kini
			warnaLokal = EMAS
			onChanged(kini)
		end
	end)
end

return Grimoire
