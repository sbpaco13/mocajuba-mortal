-- Mocajuba Mortal (Roblox) — garagem: escolha do carro, com os 7 conversíveis girando na vitrine
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local player = Players.LocalPlayer
local rEscolher = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("EscolherCarro")
local rPronto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("Pronto")   -- avisa o servidor que já escolhi (a partida pode começar)
local vitrine = ReplicatedStorage:WaitForChild("ModelosCarros")

-- bip ao trocar de carro (o mesmo som "bip" do jogo)
local SoundService = game:GetService("SoundService")
local bipSom
do
	local info = Config.SONS and Config.SONS.bip
	if info and info.id and info.id ~= "" then
		bipSom = Instance.new("Sound")
		bipSom.Name = "BipGaragem"
		bipSom.SoundId = "rbxassetid://" .. tostring(info.id)
		bipSom.Volume = 0.7
		bipSom.Parent = SoundService
	end
end
-- confirmação do PRONTO: o mesmo "item pegado" do jogo (três notinhas subindo)
local okSom
do
	local info = Config.SONS and Config.SONS.item
	if info and info.id and info.id ~= "" then
		okSom = Instance.new("Sound")
		okSom.Name = "ProntoGaragem"
		okSom.SoundId = "rbxassetid://" .. tostring(info.id)
		okSom.Volume = 0.8
		okSom.Parent = SoundService
	end
end
local function confirmar()
	if okSom then
		okSom.TimePosition = 0
		okSom:Play()
	end
end
local function bip(agudo)
	if bipSom then
		bipSom.PlaybackSpeed = agudo and 1.25 or 1
		bipSom.TimePosition = 0
		bipSom:Play()
	end
end

local LARANJA = Color3.fromRGB(255, 122, 47)
local gui = Instance.new("ScreenGui")
gui.Name = "Garagem"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local function arredondar(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function texto(pai, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	for k, v in pairs(props) do
		t[k] = v
	end
	t.Parent = pai
	return t
end

-- botão para abrir a garagem (embaixo do "Restam" / "Modo treino")
local abrir = Instance.new("TextButton")
abrir.Position = UDim2.fromOffset(18, 102)
abrir.Size = UDim2.fromOffset(150, 38)
abrir.BackgroundColor3 = Color3.fromRGB(30, 26, 24)
abrir.BackgroundTransparency = 0.2
abrir.Font = Enum.Font.GothamBold
abrir.TextScaled = true
abrir.TextColor3 = Color3.new(1, 1, 1)
abrir.Text = "🚗 Garagem"
arredondar(abrir, 10)
abrir.Parent = gui

-- painel com os cartões
local painel = Instance.new("Frame")
painel.Name = "Painel"   -- o script de sons olha se está aberto (música da garagem)
painel.AnchorPoint = Vector2.new(0.5, 0.5)
painel.Position = UDim2.fromScale(0.5, 0.5)
painel.Size = UDim2.fromOffset(880, 560)
painel.BackgroundColor3 = Color3.fromRGB(16, 13, 11)
painel.BackgroundTransparency = 0.08
painel.Visible = false
arredondar(painel, 16)
painel.Parent = gui
local escala = Instance.new("UIScale")
escala.Parent = painel
local function ajustarEscala()
	local tela = workspace.CurrentCamera.ViewportSize
	escala.Scale = math.min(1, (tela.X - 20) / 880, (tela.Y - 20) / 560)
end
ajustarEscala()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarEscala)

local titulo = texto(painel, { Position = UDim2.fromOffset(24, 14), Size = UDim2.fromOffset(600, 36), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, RichText = true })
titulo.Text = 'ESCOLHA SEU <font color="#ff7a2f">CARRO</font>'
local aviso = texto(painel, { Position = UDim2.fromOffset(26, 50), Size = UDim2.fromOffset(700, 20), Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(210, 204, 198), TextXAlignment = Enum.TextXAlignment.Left })
aviso.Text = "No treino a troca é na hora; na batalha vale na próxima partida."

local fechar = Instance.new("TextButton")
fechar.AnchorPoint = Vector2.new(1, 0)
fechar.Position = UDim2.new(1, -18, 0, 16)
fechar.Size = UDim2.fromOffset(120, 40)
fechar.BackgroundColor3 = LARANJA
fechar.Font = Enum.Font.GothamBlack
fechar.TextScaled = true
fechar.TextColor3 = Color3.new(1, 1, 1)
fechar.Text = "PRONTO"
arredondar(fechar, 10)
fechar.Parent = painel

local grade = Instance.new("Frame")
grade.Position = UDim2.fromOffset(20, 82)
grade.Size = UDim2.new(1, -40, 1, -100)
grade.BackgroundTransparency = 1
grade.Parent = painel
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.fromOffset(200, 225)
layout.CellPadding = UDim2.fromOffset(12, 12)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grade

local MAXIMO = { vida = 140, velocidadeMax = 42, aceleracao = 26, massa = 1.5 }
local cartoes, cameras = {}, {}
local function marcar(tipo)
	for t, c in pairs(cartoes) do
		local st = c:FindFirstChildOfClass("UIStroke")
		st.Color = t == tipo and LARANJA or Color3.fromRGB(70, 64, 60)
		st.Thickness = t == tipo and 3 or 1.5
		c.BackgroundColor3 = t == tipo and Color3.fromRGB(58, 30, 14) or Color3.fromRGB(30, 27, 25)
	end
end

for i, tipo in ipairs(Config.ORDEM_CARROS) do
	local D = Config.CARROS[tipo]
	local cartao = Instance.new("TextButton")
	cartao.Name = tipo
	cartao.LayoutOrder = i
	cartao.Text = ""
	cartao.AutoButtonColor = true
	cartao.BackgroundColor3 = Color3.fromRGB(30, 27, 25)
	arredondar(cartao, 12)
	local borda = Instance.new("UIStroke")
	borda.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borda.Parent = cartao
	cartao.Parent = grade
	cartoes[tipo] = cartao

	-- vitrine 3D do carro girando
	local vp = Instance.new("ViewportFrame")
	vp.Position = UDim2.fromOffset(8, 8)
	vp.Size = UDim2.new(1, -16, 0, 100)
	vp.BackgroundColor3 = Color3.fromRGB(44, 40, 36)
	vp.Ambient = Color3.fromRGB(170, 165, 160)
	vp.LightColor = Color3.fromRGB(255, 245, 230)
	vp.LightDirection = Vector3.new(-1, -1.5, -0.6)
	arredondar(vp, 8)
	vp.Parent = cartao
	local modelo = vitrine:FindFirstChild(tipo)
	if modelo then
		modelo:Clone().Parent = vp
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.Parent = vp
	vp.CurrentCamera = cam
	cameras[cam] = i

	texto(cartao, { Position = UDim2.fromOffset(10, 112), Size = UDim2.new(1, -20, 0, 24), Font = Enum.Font.GothamBlack, Text = D.nome, TextXAlignment = Enum.TextXAlignment.Left })
	texto(cartao, { Position = UDim2.fromOffset(10, 136), Size = UDim2.new(1, -20, 0, 26), Font = Enum.Font.Gotham, TextWrapped = true, Text = D.desc, TextColor3 = Color3.fromRGB(200, 194, 188), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
	for k, par in ipairs({ { "Vida", "vida" }, { "Velocidade", "velocidadeMax" }, { "Aceleração", "aceleracao" }, { "Peso", "massa" } }) do
		local y = 164 + (k - 1) * 14
		texto(cartao, { Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(70, 11), Font = Enum.Font.Gotham, Text = par[1], TextColor3 = Color3.fromRGB(190, 184, 178), TextXAlignment = Enum.TextXAlignment.Left })
		local fundo = Instance.new("Frame")
		fundo.Position = UDim2.fromOffset(84, y + 2)
		fundo.Size = UDim2.new(1, -96, 0, 6)
		fundo.BackgroundColor3 = Color3.fromRGB(60, 56, 52)
		fundo.BorderSizePixel = 0
		arredondar(fundo, 3)
		fundo.Parent = cartao
		local barra = Instance.new("Frame")
		barra.Size = UDim2.fromScale(math.clamp(D[par[2]] / MAXIMO[par[2]], 0, 1), 1)
		barra.BackgroundColor3 = LARANJA
		barra.BorderSizePixel = 0
		arredondar(barra, 3)
		barra.Parent = fundo
	end
	cartao.Activated:Connect(function()
		bip(true)
		marcar(tipo)
		rEscolher:FireServer(tipo)
	end)
end

marcar(player:GetAttribute("Carro") or Config.CARRO_PADRAO)
player:GetAttributeChangedSignal("Carro"):Connect(function()
	marcar(player:GetAttribute("Carro"))
end)

abrir.Activated:Connect(function()
	painel.Visible = not painel.Visible
end)
fechar.Activated:Connect(function()
	confirmar()
	painel.Visible = false
	rPronto:FireServer()
end)

-- carros girando devagar na vitrine
RunService.RenderStepped:Connect(function()
	if not painel.Visible then
		return
	end
	local t = os.clock()
	for cam, i in pairs(cameras) do
		local a = t * 0.6 + i
		local alvo = Vector3.new(0, 0, 0)
		cam.CFrame = CFrame.lookAt(alvo + Vector3.new(math.sin(a) * 26, 9, math.cos(a) * 26), alvo)
	end
end)

-- abre sozinha assim que o jogador entra: primeiro escolhe o carro, depois vem a contagem
task.delay(0.3, function()
	painel.Visible = true
end)
