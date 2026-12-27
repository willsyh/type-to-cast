-- Antarmuka: strip ketikan, buku mantra, nama lokasi, layar muat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Koleksi = require(ReplicatedStorage.Shared.Koleksi)
local Level = require(ReplicatedStorage.Shared.Level)
local Spells = require(ReplicatedStorage.Shared.Spells)
local Typing = require(ReplicatedStorage.Shared.Typing)

local Hud = {}

local TINTA = Color3.fromRGB(33, 36, 31)
local PERKAMEN = Color3.fromRGB(238, 226, 198)
local PUDAR = Color3.fromRGB(196, 190, 170)
local MERAH = Color3.fromRGB(176, 48, 40)

local sentuh = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function buat(kelas: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(kelas)
	for key, value in props do
		(inst :: any)[key] = value
	end
	inst.Parent = parent
	return inst
end

local function label(props: { [string]: any }, parent: Instance): TextLabel
	local t = buat("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Merriweather,
		TextColor3 = PERKAMEN,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for key, value in props do
		(t :: any)[key] = value
	end
	t.Parent = parent
	return t
end

local gui = buat("ScreenGui", {
	Name = "TypeToCast",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, Players.LocalPlayer:WaitForChild("PlayerGui"))

---------------------------------------------------------------- buku mantra

local BARIS = 42
local KEPALA = 52
local KAKI = 40
local jumlahBiasa = 0
for _, spell in Spells.list do
	if not spell.premium then
		jumlahBiasa += 1
	end
end
-- Buku setinggi halaman yang paling panjang.
local BARIS_HALAMAN = math.max(jumlahBiasa, #Spells.list - jumlahBiasa)
local buku = buat("Frame", {
	Name = "BukuMantra",
	Position = UDim2.new(0, 14, 0.5, 0),
	AnchorPoint = Vector2.new(0, 0.5),
	Size = UDim2.fromOffset(262, BARIS_HALAMAN * BARIS + KEPALA + KAKI),
	BackgroundColor3 = TINTA,
	BackgroundTransparency = 0.18,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
local skalaBuku = buat("UIScale", {}, buku)
local judulBuku = label({
	Text = "Grimoire",
	Font = Enum.Font.GrenzeGotisch,
	TextSize = 26,
	Position = UDim2.fromOffset(14, 4),
	Size = UDim2.new(1, -28, 0, 34),
}, buku)
if not sentuh then
	label({
		Text = "G tutup",
		TextSize = 12,
		TextColor3 = PUDAR,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(1, -28, 0, 32),
	}, buku)
end

local jalurXp = buat("Frame", {
	Position = UDim2.fromOffset(14, 40),
	Size = UDim2.new(1, -28, 0, 5),
	BackgroundColor3 = PUDAR,
	BackgroundTransparency = 0.75,
	BorderSizePixel = 0,
}, buku)
local isiXp = buat("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = Color3.fromRGB(226, 178, 88),
	BorderSizePixel = 0,
}, jalurXp)

local baris: { [string]: any } = {}
Hud.spellClicked = Instance.new("BindableEvent")
-- Mantra premium ada di halaman kedua, dengan urutan baris sendiri.
local urutan = { [false] = 0, [true] = 0 }
for _, spell in Spells.list do
	local premium = spell.premium == true
	urutan[premium] += 1
	local i = urutan[premium]
	local b = buat("TextButton", {
		Name = spell.id,
		Text = "",
		AutoButtonColor = false,
		-- Di layar sentuh, daftar tidak boleh menghalangi tuas gerak.
		-- Baris premium tetap bisa diketuk karena itu tombol beli.
		Interactable = not sentuh or premium,
		Visible = not premium,
		BackgroundColor3 = PERKAMEN,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, KEPALA + (i - 1) * BARIS),
		Size = UDim2.new(1, 0, 0, BARIS),
	}, buku)
	local segel = buat("Frame", {
		BackgroundColor3 = spell.warna,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.fromOffset(26, 26),
		ClipsDescendants = true,
	}, b)
	local tirai = buat("Frame", {
		BackgroundColor3 = TINTA,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 0),
	}, segel)
	local hitung = label({
		Text = "",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.4,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
	}, segel)
	local mantra = label({
		Text = spell.mantra,
		TextSize = 16,
		Position = UDim2.fromOffset(50, 4),
		Size = UDim2.new(1, -56, 0, 20),
	}, b)
	local info = label({
		Text = spell.nama .. ". " .. spell.info,
		TextSize = 11,
		TextColor3 = PUDAR,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(50, 23),
		Size = UDim2.new(1, -56, 0, 15),
	}, b)
	b.MouseEnter:Connect(function()
		b.BackgroundTransparency = 0.88
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundTransparency = 1
	end)
	b.Activated:Connect(function()
		Hud.spellClicked:Fire(spell)
	end)
	baris[spell.id] =
		{ tombol = b, teksInfo = info.Text, mantra = mantra, info = info, tirai = tirai, hitung = hitung }
end

local tombolHalaman = buat("TextButton", {
	Name = "Halaman",
	Text = "Mantra premium",
	Font = Enum.Font.GrenzeGotisch,
	TextSize = 19,
	TextColor3 = TINTA,
	BackgroundColor3 = Color3.fromRGB(226, 178, 88),
	BorderSizePixel = 0,
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -6),
	Size = UDim2.new(1, -28, 0, 30),
}, buku)
local halamanPremium = false
local judulLevel, isiLevel = "Grimoire", 0
local jumlahKoleksi = 0

-- Kepala buku menampilkan level di halaman biasa dan koleksi di halaman premium.
local function segarkanKepala()
	local total = #Spells.list - jumlahBiasa
	judulBuku.Text = if halamanPremium
		then ("Koleksi %d dari %d"):format(jumlahKoleksi, total)
		else judulLevel
	TweenService:Create(isiXp, TweenInfo.new(0.35), {
		Size = UDim2.fromScale(if halamanPremium then jumlahKoleksi / total else isiLevel, 1),
	}):Play()
end

function Hud.setCollection(jumlah: number)
	jumlahKoleksi = jumlah
	segarkanKepala()
end

function Hud.togglePage()
	halamanPremium = not halamanPremium
	segarkanKepala()
	local berikut = Koleksi.PERINGKAT[Koleksi.peringkat(jumlahKoleksi) + 1]
	if halamanPremium and berikut then
		Hud.message(
			("%d mantra lagi: %s"):format(berikut.butuh - jumlahKoleksi, berikut.hadiah),
			berikut.warna
		)
	end
	tombolHalaman.Text = if halamanPremium then "Kembali ke mantra biasa" else "Mantra premium"
	for _, spell in Spells.list do
		baris[spell.id].tombol.Visible = (spell.premium == true) == halamanPremium
	end
end
tombolHalaman.Activated:Connect(Hud.togglePage)

-- teks nil berarti sudah dimiliki.
function Hud.setPremium(id: string, teks: string?)
	local r = baris[id]
	r.info.Text = teks or r.teksInfo
	r.info.TextColor3 = if teks then Color3.fromRGB(240, 200, 116) else PUDAR
end

function Hud.setLevel(level: number, xp: number, butuh: number)
	judulLevel = "Grimoire level " .. level
	isiLevel = if butuh > 0 then math.clamp(xp / butuh, 0, 1) else 1
	segarkanKepala()
end

function Hud.levelUp(level: number)
	local pesan = ("Grimoire naik ke level %d"):format(level)
	if level == Level.RUNTUH then
		pesan ..= ". Sihirmu kini meruntuhkan kastel!"
	elseif level == Level.KAWAH and Players.LocalPlayer:GetAttribute("Punya_Meteora") then
		pesan ..= ". Meteormu melubangi tanah!"
	end
	Hud.message(pesan, Color3.fromRGB(255, 214, 122))
end

function Hud.updateCooldown(id: string, sisa: number, total: number)
	local r = baris[id]
	r.tirai.Size = UDim2.fromScale(1, math.clamp(sisa / total, 0, 1))
	r.hitung.Text = if sisa > 0 then tostring(math.ceil(sisa)) else ""
end

local function tandaiBuku(cocok: { any }, terketik: number)
	local ada = {}
	for _, s in cocok do
		ada[s.id] = true
	end
	for _, s in Spells.list do
		local r = baris[s.id]
		local pudar = terketik > 0 and not ada[s.id]
		r.mantra.TextTransparency = if pudar then 0.65 else 0
		r.info.TextTransparency = if pudar then 0.75 else 0
	end
end

---------------------------------------------------------------- strip ketikan

local strip = buat("Frame", {
	Name = "StripMantra",
	AnchorPoint = Vector2.new(0.5, 0.5),
	-- Di layar sentuh, strip dinaikkan agar tidak tertutup keyboard.
	Position = if sentuh then UDim2.fromScale(0.5, 0.26) else UDim2.new(0.5, 0, 1, -118),
	Size = UDim2.new(0.9, 0, 0, 74),
	BackgroundColor3 = PERKAMEN,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
buat("UISizeConstraint", { MaxSize = Vector2.new(620, 74) }, strip)
local ujungWarna = {}
for i = 0, 1 do
	ujungWarna[i + 1] = buat("Frame", {
		AnchorPoint = Vector2.new(i, 0),
		Position = UDim2.fromScale(i, 0),
		Size = UDim2.new(0, 8, 1, 0),
		BackgroundColor3 = TINTA,
		BorderSizePixel = 0,
	}, strip)
end
local petunjukKetik = label({
	Text = "ketik mantra",
	TextSize = 28,
	TextColor3 = TINTA,
	TextTransparency = 0.5,
	TextXAlignment = Enum.TextXAlignment.Center,
	Position = UDim2.new(0, 22, 0, 6),
	Size = UDim2.new(1, -44, 0, 40),
}, strip)
local barisHuruf = buat("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 22, 0, 6),
	Size = UDim2.new(1, -44, 0, 40),
}, strip)
buat("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, barisHuruf)
local bilah = buat("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(0, 0, 0, 5),
	BackgroundColor3 = TINTA,
	BorderSizePixel = 0,
	ZIndex = 3,
}, strip)
local catatan = label({
	TextSize = 13,
	TextColor3 = Color3.fromRGB(98, 90, 72),
	TextXAlignment = Enum.TextXAlignment.Center,
	Position = UDim2.new(0, 22, 0, 48),
	Size = UDim2.new(1, -44, 0, 18),
}, strip)

-- Kotak teks asli tidak terlihat; `huruf` yang menggambar hasilnya.
Hud.input = buat("TextBox", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	TextTransparency = 1,
	Text = "",
	PlaceholderText = "",
	ClearTextOnFocus = false,
	MultiLine = false,
	ZIndex = 5,
}, strip)

function Hud.showStrip(tampil: boolean)
	strip.Visible = tampil
end

local daftarHuruf: { { label: TextLabel, skala: UIScale } } = {}
local mantraTampil = ""
local jumlahBenar = 0

local function susunHuruf(mantra: string)
	for _, h in daftarHuruf do
		h.label:Destroy()
	end
	table.clear(daftarHuruf)
	mantraTampil = mantra
	jumlahBenar = 0
	local ukuran = math.floor(math.min(32, barisHuruf.AbsoluteSize.X / math.max(1, #mantra) * 1.55))
	for i = 1, #mantra do
		local c = mantra:sub(i, i)
		local l = label({
			Text = if c == " " then "" else c,
			TextSize = ukuran,
			TextColor3 = TINTA,
			TextTransparency = 0.62,
			TextXAlignment = Enum.TextXAlignment.Center,
			LayoutOrder = i,
			AutomaticSize = if c == " " then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
			Size = UDim2.new(0, if c == " " then ukuran * 0.4 else 0, 1, 0),
		}, barisHuruf)
		daftarHuruf[i] = { label = l, skala = buat("UIScale", {}, l) }
	end
end

-- Percikan kotak kecil dari huruf yang baru benar.
local function percikan(l: TextLabel, warna: Color3)
	local pusat = l.AbsolutePosition + l.AbsoluteSize / 2 - strip.AbsolutePosition
	for _ = 1, 6 do
		local s = math.random(4, 9)
		local k = buat("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(pusat.X, pusat.Y),
			Size = UDim2.fromOffset(s, s),
			BackgroundColor3 = warna,
			BorderSizePixel = 0,
			Rotation = math.random(0, 90),
			ZIndex = 4,
		}, strip)
		local t = TweenService:Create(k, TweenInfo.new(0.3 + math.random() * 0.25, Enum.EasingStyle.Quad), {
			Position = UDim2.fromOffset(pusat.X + math.random(-46, 46), pusat.Y - math.random(18, 78)),
			Rotation = math.random(90, 270),
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(2, 2),
		})
		t.Completed:Once(function()
			k:Destroy()
		end)
		t:Play()
	end
end

function Hud.renderTyping(teks: string, cocok: { any }, salah: number)
	local n = #teks
	tandaiBuku(cocok, n)
	petunjukKetik.Visible = n == 0
	barisHuruf.Visible = n > 0
	if n == 0 then
		susunHuruf("")
		bilah.Size = UDim2.new(0, 0, 0, 5)
		for _, u in ujungWarna do
			u.BackgroundColor3 = TINTA
		end
	else
		local target = cocok[1]
		if mantraTampil ~= target.mantra then
			susunHuruf(target.mantra)
		end
		for i, h in daftarHuruf do
			if i <= n and i > jumlahBenar then
				h.label.TextTransparency = 0
				h.label.TextColor3 = target.warna
				h.skala.Scale = 1.7
				TweenService:Create(h.skala, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				TweenService:Create(h.label, TweenInfo.new(0.6), { TextColor3 = TINTA }):Play()
				percikan(h.label, target.warna)
			elseif i > n then
				h.label.TextTransparency = 0.62
			end
		end
		jumlahBenar = n
		bilah.BackgroundColor3 = target.warna
		TweenService:Create(bilah, TweenInfo.new(0.15), { Size = UDim2.new(n / #target.mantra, 0, 0, 5) })
			:Play()
		for _, u in ujungWarna do
			u.BackgroundColor3 = target.warna
		end
	end
	if salah > 0 then
		catatan.Text = ("Salah %d dari %d"):format(salah, Typing.MAKS_SALAH)
		catatan.TextColor3 = MERAH
	else
		catatan.Text = if n == 0
			then "Arahkan kursor ke sasaran. Enter untuk batal."
			else "Tanpa salah: kekuatan +25%"
		catatan.TextColor3 = Color3.fromRGB(98, 90, 72)
	end
end

local getarToken = 0
function Hud.shakeStrip()
	getarToken += 1
	local token = getarToken
	strip.BackgroundColor3 = Color3.fromRGB(232, 178, 160)
	TweenService:Create(strip, TweenInfo.new(0.35), { BackgroundColor3 = PERKAMEN }):Play()
	local asal = if sentuh then UDim2.fromScale(0.5, 0.26) else UDim2.new(0.5, 0, 1, -118)
	task.spawn(function()
		for i = 1, 6 do
			if getarToken ~= token then
				return
			end
			strip.Position = asal + UDim2.fromOffset((if i % 2 == 0 then 1 else -1) * (7 - i) * 1.6, 0)
			task.wait(0.025)
		end
		strip.Position = asal
	end)
end

---------------------------------------------------------------- pesan dan tombol

local pesan = label({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = if sentuh then UDim2.fromScale(0.5, 0.18) else UDim2.new(0.5, 0, 1, -166),
	Size = UDim2.new(0.9, 0, 0, 34),
	Font = Enum.Font.GrenzeGotisch,
	TextSize = 28,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 0.5,
	TextTransparency = 1,
	Text = "",
}, gui)
local pesanTween: Tween?
function Hud.message(teks: string, warna: Color3?)
	if pesanTween then
		pesanTween:Cancel()
	end
	pesan.Text = teks
	pesan.TextColor3 = warna or PERKAMEN
	pesan.TextTransparency, pesan.TextStrokeTransparency = 0, 0.5
	local t = TweenService:Create(
		pesan,
		TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	)
	pesanTween = t
	t:Play()
end

local tombol = buat("TextButton", {
	Name = "Rapal",
	Text = "",
	Font = Enum.Font.GrenzeGotisch,
	TextSize = 24,
	TextColor3 = TINTA,
	BackgroundColor3 = PERKAMEN,
	BorderSizePixel = 0,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = if sentuh then UDim2.new(0.5, 0, 1, -24) else UDim2.new(0.5, 0, 1, -88),
	Size = UDim2.fromOffset(if sentuh then 150 else 200, 46),
}, gui)
Hud.castButton = tombol
local tombolTutup = buat("TextButton", {
	Name = "TutupGrimoire",
	Text = "Tutup",
	Font = Enum.Font.GrenzeGotisch,
	TextSize = 22,
	TextColor3 = PERKAMEN,
	BackgroundColor3 = TINTA,
	BorderSizePixel = 0,
	Visible = false,
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0.5, 83, 1, -24),
	Size = UDim2.fromOffset(76, 46),
}, gui)
Hud.closeButton = tombolTutup

-- Grimoire tertutup: tombol utama membuka buku. Terbuka: tombol utama merapal.
function Hud.setGrimoire(buka: boolean)
	tombolTutup.Visible = buka and sentuh
	if sentuh then
		tombol.Text = if buka then "Rapal" else "Buka grimoire"
	else
		tombol.Text = if buka then "F  Rapal mantra" else "G  Buka grimoire"
	end
	buku.Visible = buka
	if buka then
		buku.Position = UDim2.new(0, -buku.Size.X.Offset, 0.5, 0)
		TweenService:Create(buku, TweenInfo.new(0.4, Enum.EasingStyle.Quart), {
			Position = UDim2.new(0, 14, 0.5, 0),
		}):Play()
	end
end
Hud.setGrimoire(false)

Hud.qualityButton = buat("TextButton", {
	Name = "Grafis",
	Text = "Grafis: Otomatis",
	Font = Enum.Font.Merriweather,
	TextSize = 13,
	TextColor3 = PERKAMEN,
	BackgroundColor3 = TINTA,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.fromOffset(136, if sentuh then 40 else 28),
}, gui)

---------------------------------------------------------------- nama lokasi

local lokasi = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.1),
	Size = UDim2.new(0.9, 0, 0, 60),
	Font = Enum.Font.GrenzeGotisch,
	TextSize = 52,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 1,
	TextTransparency = 1,
	Text = "",
}, gui)
function Hud.showLocation(nama: string)
	lokasi.Text = nama
	TweenService:Create(lokasi, TweenInfo.new(0.7), { TextTransparency = 0, TextStrokeTransparency = 0.6 })
		:Play()
	task.delay(2.8, function()
		if lokasi.Text == nama then
			TweenService
				:Create(lokasi, TweenInfo.new(0.9), { TextTransparency = 1, TextStrokeTransparency = 1 })
				:Play()
		end
	end)
end

---------------------------------------------------------------- layar muat

local muat = buat("ScreenGui", {
	Name = "LayarMuat",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 10,
}, Players.LocalPlayer.PlayerGui)
local latar = buat("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = TINTA,
	BorderSizePixel = 0,
}, muat)
local judul = label({
	Text = "Type to Cast",
	Font = Enum.Font.GrenzeGotisch,
	TextSize = 72,
	TextXAlignment = Enum.TextXAlignment.Center,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.new(1, 0, 0, 90),
}, latar)
local status = label({
	Text = "Membangun lembah dan kastel...",
	TextSize = 18,
	TextColor3 = PUDAR,
	TextXAlignment = Enum.TextXAlignment.Center,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.54),
	Size = UDim2.new(1, 0, 0, 28),
}, latar)
function Hud.hideLoading()
	local info = TweenInfo.new(0.8)
	TweenService:Create(latar, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(judul, info, { TextTransparency = 1 }):Play()
	TweenService:Create(status, info, { TextTransparency = 1 }):Play()
	task.delay(0.85, function()
		muat:Destroy()
	end)
end

---------------------------------------------------------------- skala layar kecil

local function sesuaikan()
	local tinggi = gui.AbsoluteSize.Y
	skalaBuku.Scale = math.clamp((tinggi - 130) / buku.Size.Y.Offset, 0.55, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sesuaikan)
sesuaikan()

return Hud
