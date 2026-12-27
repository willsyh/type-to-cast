-- Mode merapal: menangkap ketikan, memeriksa tiap huruf, lalu mengirim mantra ke server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Spells = require(ReplicatedStorage.Shared.Spells)
local Typing = require(ReplicatedStorage.Shared.Typing)
local Hud = require(script.Parent.Hud)
local Effects = require(script.Parent.Effects)
local Sfx = require(script.Parent.Sfx)
local TypingFx = require(script.Parent.TypingFx)
local Grimoire = require(script.Parent.Grimoire)
local ShopClient = require(script.Parent.ShopClient)

-- Tangga nada pentatonik: ketikan beruntun terdengar seperti melodi yang naik.
local NADA = { 1, 1.125, 1.25, 1.5, 1.667 }
local function nadaKe(i: number): number
	local langkah = (i - 1) % 12
	return 0.8 * NADA[langkah % 5 + 1] * 2 ^ (langkah // 5)
end

local CastController = {}

local player = Players.LocalPlayer
local input: TextBox = Hud.input

local terbuka = false
local terakhirBenar = ""
local salah = 0
local siap: { [string]: number } = {}

local function rootPart(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function aimPoint(): Vector3
	local camera = workspace.CurrentCamera
	local titik = if UserInputService.MouseEnabled
		then UserInputService:GetMouseLocation()
		else camera.ViewportSize * Vector2.new(0.5, 0.42)
	local ray = camera:ViewportPointToRay(titik.X, titik.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: any }
	params.IgnoreWater = true
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * 400
end

local function setText(teks: string)
	terakhirBenar = teks
	input.Text = teks
	input.CursorPosition = #teks + 1
end

local function render()
	local _, cocok = Typing.evaluate(terakhirBenar, Spells.list)
	Hud.renderTyping(terakhirBenar, cocok, salah)
end

local function close(berhasil: boolean?)
	if not terbuka then
		return
	end
	terbuka = false
	salah = 0
	setText("")
	render()
	Hud.showStrip(false)
	Hud.castButton.Visible = true
	TypingFx.stop(berhasil == true)
	input:ReleaseFocus()
end

local function open()
	local root = rootPart()
	if terbuka or not root then
		return
	end
	if not Grimoire.isOpen() then
		Hud.message("Buka grimoire dulu")
		return
	end
	terbuka = true
	TypingFx.start(root)
	Sfx.play("buka")
	salah = 0
	setText("")
	render()
	Hud.showStrip(true)
	Hud.castButton.Visible = false
	input:CaptureFocus()
end

local function castSpell(spell: Spells.Spell, teks: string)
	local root = rootPart()
	if not root then
		close()
		return
	end
	local sisa = (siap[spell.id] or 0) - os.clock()
	if sisa > 0 then
		Hud.message(("%s siap dalam %d detik"):format(spell.nama, math.ceil(sisa)))
		setText("")
		render()
		return
	end

	if not ShopClient.canCast(spell) then
		Hud.message(spell.nama .. " adalah mantra premium")
		setText("")
		render()
		return
	end

	local aim = aimPoint()
	local sempurna = salah == 0
	siap[spell.id] = os.clock() + spell.jeda

	local arah = (aim - root.Position) * Vector3.new(1, 0, 1)
	if arah.Magnitude > 1 then
		root.CFrame = CFrame.lookAlong(root.Position, arah.Unit)
	end
	ReplicatedStorage.Remotes.CastSpell:FireServer(spell.id, teks, aim, sempurna)
	Hud.message(if sempurna then spell.nama .. ", sempurna!" else spell.nama, spell.warna)
	Sfx.play("rapal")
	ShopClient.afterCast(spell)
	close(true)
end

local function onTextChanged()
	if not terbuka or input.Text == terakhirBenar then
		return
	end
	local teks = Typing.normalize(input.Text)
	local status, cocok = Typing.evaluate(teks, Spells.list)

	if status == "selesai" then
		castSpell(cocok[1], teks)
	elseif status == "salah" then
		salah += 1
		if salah >= Typing.MAKS_SALAH then
			local root = rootPart()
			if root then
				Effects.fizzle(root.Position + root.CFrame.LookVector * 2)
			end
			Hud.message("Mantra gagal")
			Sfx.play("gagal")
			close()
			return
		end
		-- Huruf yang salah dibuang, pemain lanjut dari huruf benar terakhir.
		setText(terakhirBenar)
		Hud.shakeStrip()
		Sfx.play("salah")
		render()
	else
		if #teks > #terakhirBenar then
			Sfx.play("tik", nil, nadaKe(#teks))
			Grimoire.flip(cocok[1].warna)
			TypingFx.letter(#teks / #cocok[1].mantra, cocok[1].warna)
		end
		setText(teks)
		render()
	end
end

CastController.open = open

function CastController.start()
	ShopClient.start()
	input:GetPropertyChangedSignal("Text"):Connect(onTextChanged)
	input.FocusLost:Connect(function(_, penyebab)
		if not terbuka then
			return
		end
		-- Klik kiri di dunia tidak membatalkan mantra.
		if penyebab and penyebab.UserInputType == Enum.UserInputType.MouseButton1 then
			task.defer(function()
				if terbuka then
					input:CaptureFocus()
				end
			end)
		else
			close()
		end
	end)

	UserInputService.InputBegan:Connect(function(io, diproses)
		if diproses then
			return
		end
		if io.KeyCode == Enum.KeyCode.F then
			-- Tunggu satu frame agar huruf F tidak ikut terketik.
			RunService.RenderStepped:Wait()
			open()
		elseif io.KeyCode == Enum.KeyCode.G then
			Grimoire.setOpen(not Grimoire.isOpen())
		end
	end)
	Hud.castButton.Activated:Connect(function()
		if Grimoire.isOpen() then
			open()
		else
			Grimoire.setOpen(true)
		end
	end)
	Hud.closeButton.Activated:Connect(function()
		Grimoire.setOpen(false)
	end)
	Grimoire.start(function(buka)
		Hud.setGrimoire(buka)
		if not buka then
			close()
		end
	end)
	Hud.spellClicked.Event:Connect(function(spell)
		if not ShopClient.click(spell) then
			open()
		end
	end)
	player.CharacterRemoving:Connect(function()
		close()
	end)

	task.spawn(function()
		while true do
			local now = os.clock()
			for _, spell in Spells.list do
				Hud.updateCooldown(spell.id, math.max(0, (siap[spell.id] or 0) - now), spell.jeda)
			end
			task.wait(0.1)
		end
	end)
	render()
end

return CastController
