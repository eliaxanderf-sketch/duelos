-- ShotESP: Un solo script. Boton verde "Shot" que activa ESP verde + Hitbox expandido.
-- Detecta armas Tool, Model o MeshPart, incluso dentro de carpetas.
-- Incluye: cuchillo "Golden Countdown" y pistola "Tree Topper".

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local ESP_COLOR = Color3.fromRGB(0, 255, 0) -- verde
local HITBOX_SIZE = Vector3.new(6, 8, 6) -- tamano del hitbox expandido
local NORMAL_SIZE = Vector3.new(2, 2, 1) -- tamano original del RootPart

local activado = false -- estado del sistema (boton Shot)

-- ============================================================
-- DETECCION DE ARMAS (Tool, Model, MeshPart, dentro de carpetas)
-- ============================================================
local NOMBRES_ARMAS = {
	"golden countdown", -- cuchillo Golden Countdown
	"tree topper", -- pistola Tree Topper
	"gun", "weapon", "rifle", "pistol", "sword", "blade", "knife",
	"cuchillo", "pistola", "arma", "blaster", "launcher", "bow", "cannon",
	"axe", "hammer", "countdown", "topper",
}

local function esNombreArma(nombre: string): boolean
	local lower = string.lower(nombre)
	for _, keyword in ipairs(NOMBRES_ARMAS) do
		if string.find(lower, keyword, 1, true) then
			return true
		end
	end
	return false
end

-- Busca el arma que el jugador tiene equipada (Tool, Model o MeshPart, en cualquier carpeta)
local function encontrarArmaEquipada(): Instance?
	local character = LocalPlayer.Character
	if not character then
		return nil
	end
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("Tool") then
			return descendant -- cualquier Tool equipada cuenta como arma
		elseif (descendant:IsA("Model") or descendant:IsA("MeshPart")) and esNombreArma(descendant.Name) then
			return descendant
		end
	end
	return nil
end

-- ============================================================
-- ESP VERDE + HITBOX
-- ============================================================
local espJugadores: { [Player]: { Highlight?, BillboardGui? } } = {}

local function quitarEsp(jugador: Player)
	local objetos = espJugadores[jugador]
	if objetos then
		for _, objeto in ipairs(objetos) do
			if objeto then
				objeto:Destroy()
			end
		end
		espJugadores[jugador] = nil
	end
	-- restaurar hitbox original
	local character = jugador.Character
	if character then
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			hrp.Size = NORMAL_SIZE
		end
	end
end

local function aplicarEsp(jugador: Player, character: Model)
	quitarEsp(jugador)

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	-- ESP: Highlight verde a traves de paredes
	local highlight = Instance.new("Highlight")
	highlight.Name = "ESP_Highlight"
	highlight.FillColor = ESP_COLOR
	highlight.OutlineColor = ESP_COLOR
	highlight.FillTransparency = 0.75
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = character
	highlight.Parent = character

	-- ESP: etiqueta con nombre y distancia
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ESP_NameTag"
	billboard.Size = UDim2.fromOffset(160, 40)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 800
	billboard.Adornee = hrp

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = ESP_COLOR
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = jugador.Name
	label.Parent = billboard

	billboard.Parent = hrp

	-- HITBOX: expandir el RootPart del objetivo
	hrp.Size = HITBOX_SIZE

	espJugadores[jugador] = { highlight, billboard }

	-- actualizar distancia en la etiqueta
	task.spawn(function()
		while billboard.Parent do
			local miChar = LocalPlayer.Character
			local miHrp = miChar and miChar:FindFirstChild("HumanoidRootPart")
			if miHrp and miHrp:IsA("BasePart") then
				local dist = math.floor((hrp.Position - miHrp.Position).Magnitude)
				label.Text = jugador.Name .. " [" .. dist .. "m]"
			end
			task.wait(0.25)
		end
	end)
end

local function activarJugador(jugador: Player)
	if jugador == LocalPlayer then
		return
	end
	local function alAparecer(character: Model)
		if activado then
			aplicarEsp(jugador, character)
		end
	end
	if jugador.Character then
		alAparecer(jugador.Character)
	end
	jugador.CharacterAdded:Connect(alAparecer)
end

Players.PlayerAdded:Connect(activarJugador)
Players.PlayerRemoving:Connect(function(jugador)
	quitarEsp(jugador)
end)
for _, jugador in ipairs(Players:GetPlayers()) do
	activarJugador(jugador)
end

-- ============================================================
-- BOTON SHOT (verde)
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ShotGui"
gui.ResetOnSpawn = false
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local boton = Instance.new("TextButton")
boton.Name = "ShotButton"
boton.AnchorPoint = Vector2.new(0.5, 1)
boton.Position = UDim2.new(0.5, 0, 1, -20)
boton.Size = UDim2.fromOffset(140, 50)
boton.BackgroundColor3 = Color3.fromRGB(40, 160, 40)
boton.TextColor3 = Color3.new(1, 1, 1)
boton.Font = Enum.Font.GothamBold
	
boton.TextSize = 22
boton.Text = "Shot"
boton.Parent = gui

local esquina = Instance.new("UICorner")
esquina.CornerRadius = UDim.new(0, 10)
esquina.Parent = boton

-- borde que cambia de color segun el estado
local borde = Instance.new("UIStroke")
borde.Color = Color3.new(1, 1, 1)
borde.Thickness = 2
borde.Parent = boton

local function activarSistema()
	activado = true
	borde.Color = ESP_COLOR
	boton.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
	for _, jugador in ipairs(Players:GetPlayers()) do
		if jugador ~= LocalPlayer and jugador.Character then
			aplicarEsp(jugador, jugador.Character)
			end
	end
end

local function desactivarSistema()
	activado = false
	borde.Color = Color3.new(1, 1, 1)
	boton.BackgroundColor3 = Color3.fromRGB(40, 160, 40)
	for _, jugador in ipairs(Players:GetPlayers()) do
		quitarEsp(jugador)
	end
end

boton.MouseButton1Click:Connect(function()
	-- solo funciona si tienes un arma equipada (Tool, Model o MeshPart)
	if not encontrarArmaEquipada() then
		boton.Text = "Sin arma!"
		task.wait(1)
		boton.Text = "Shot"
		return
	end
	if activado then
		desactivarSistema()
	else
		activarSistema()
	end
end)

-- estado inicial del texto
boton.Text = "Shot"

return "ShotESP listo"
