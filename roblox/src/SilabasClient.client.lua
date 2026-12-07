-- Mocajuba Mortal (Roblox) — sílabas MO·CA·JU·BA: só eu vejo as minhas. Placas rosa girando perto do chão, com brilho
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local S = Config.S
local player = Players.LocalPlayer
local rSilabas = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("Silabas")

local ROSA = Color3.fromRGB(255, 154, 213)
local ROSA_ESCURO = Color3.fromRGB(122, 31, 90)
local NEON_ROSA = Color3.fromRGB(255, 122, 192)

-- pasta só deste aparelho (o servidor não vê): o radar lê daqui
local pasta = Instance.new("Folder")
pasta.Name = "SilabasLocais"
pasta.Parent = workspace

---------------------------------------------------------------- placar das sílabas (embaixo do aviso da fumaça)
local gui = Instance.new("ScreenGui")
gui.Name = "HUDSilabas"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2
gui.Parent = player:WaitForChild("PlayerGui")
local placar = Instance.new("TextLabel")
placar.AnchorPoint = Vector2.new(0.5, 0)
placar.Position = UDim2.new(0.5, 0, 0, 96)
placar.Size = UDim2.fromOffset(300, 26)
placar.BackgroundTransparency = 1
placar.Font = Enum.Font.GothamBlack
placar.RichText = true
placar.TextScaled = true
placar.TextColor3 = Color3.new(1, 1, 1)
placar.TextStrokeTransparency = 0.4
placar.Text = ""
placar.Parent = gui

local function desenharPlacar(lista)
	local n = 0
	local partes = {}
	for _, sl in ipairs(lista) do
		if sl.ok then
			n += 1
			table.insert(partes, '<font color="#ff9ad5">' .. sl.ch .. "</font>")
		else
			table.insert(partes, '<font transparency="0.6">__</font>')
		end
	end
	-- só aparece depois da primeira (é um segredo da cidade)
	placar.Text = n > 0 and ("🔤 " .. table.concat(partes, " · ")) or ""
end

---------------------------------------------------------------- placa 3D de uma sílaba
local function parte(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

local function letreiro(placa, face, ch)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Brightness = 1.6
	sg.Parent = placa
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = ch
	t.TextColor3 = ROSA
	t.TextStrokeColor3 = ROSA_ESCURO
	t.TextStrokeTransparency = 0
	t.Parent = sg
end

local function criarSilaba(sl)
	local m = Instance.new("Model")
	m.Name = "Silaba_" .. sl.ch
	local base = Vector3.new(sl.x * S, 0, sl.z * S)
	-- placa transparente com a sílaba dos dois lados (fica em pé, girando)
	local placa = parte({ Name = "Placa", Size = Vector3.new(3.6 * S, 1.8 * S, 0.05), Transparency = 1, CFrame = CFrame.new(base + Vector3.new(0, 1.5 * S, 0)) })
	letreiro(placa, Enum.NormalId.Front, sl.ch)
	letreiro(placa, Enum.NormalId.Back, sl.ch)
	placa.Parent = m
	local luz = Instance.new("PointLight")
	luz.Color = NEON_ROSA
	luz.Range = 14
	luz.Brightness = 2.2
	luz.Parent = placa
	local brilho = Instance.new("Sparkles")
	brilho.SparkleColor = NEON_ROSA
	brilho.Parent = placa
	-- anel rosa no chão
	local anel = parte({ Name = "Anel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 3.0 * S, 3.0 * S), Color = NEON_ROSA, Material = Enum.Material.Neon, Transparency = 0.45, CFrame = CFrame.new(base + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	anel.Parent = m
	local miolo = parte({ Name = "Miolo", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 2.3 * S, 2.3 * S), Color = Color3.fromRGB(70, 72, 76), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(base + Vector3.new(0, 0.31, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	miolo.Parent = m
	m.PrimaryPart = placa
	m:SetAttribute("X", sl.x)
	m:SetAttribute("Z", sl.z)
	m:SetAttribute("Base", base)
	m.Parent = pasta
	return m
end

rSilabas.OnClientEvent:Connect(function(lista)
	pasta:ClearAllChildren()
	for i, sl in ipairs(lista) do
		if not sl.ok then
			local m = criarSilaba(sl)
			m:SetAttribute("Fase", i)
		end
	end
	desenharPlacar(lista)
end)

-- girar e flutuar devagar, sempre perto do chão
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, m in ipairs(pasta:GetChildren()) do
		local base = m:GetAttribute("Base")
		local placa = m.PrimaryPart
		if base and placa then
			local fase = m:GetAttribute("Fase") or 0
			placa.CFrame = CFrame.new(base + Vector3.new(0, (1.5 + math.sin(t * 2 + fase) * 0.15) * S, 0)) * CFrame.Angles(0, t * 1.6 + fase, 0)
		end
	end
end)
