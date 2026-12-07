-- Mocajuba Mortal (Roblox) — painel do jogador: vida, arma, poderes, botão de usar, zona de fumaça, placar de destruições e modo espectador
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local M = HttpService:JSONDecode(require(ReplicatedStorage:WaitForChild("MapData")))
local S = Config.S
local player = Players.LocalPlayer
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local rAtirar = Remotos:WaitForChild("Atirar")

local LARANJA = Color3.fromRGB(255, 122, 47)
local gui = Instance.new("ScreenGui")
gui.Name = "HUDCombate"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2
gui.Parent = player:WaitForChild("PlayerGui")

local function texto(props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.45
	t.TextScaled = true
	for k, v in pairs(props) do
		t[k] = v
	end
	t.Parent = props.Parent or gui
	return t
end
local function caixa(props)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in pairs(props) do
		f[k] = v
	end
	f.Parent = props.Parent or gui
	return f
end
local function arredondar(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

---------------------------------------------------------------- fumaça na tela, pisca vermelho do dano
local fumacaTela = caixa({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(110, 92, 80), BackgroundTransparency = 1, ZIndex = 0 })
local piscaDano = caixa({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(200, 20, 20), BackgroundTransparency = 1, ZIndex = 0 })

---------------------------------------------------------------- vida e arma (canto inferior esquerdo)
local painel = caixa({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -18), Size = UDim2.fromOffset(300, 132), BackgroundTransparency = 1 })
texto({ Parent = painel, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(120, 20), Text = "VIDA", TextXAlignment = Enum.TextXAlignment.Left })
local barraFundo = caixa({ Parent = painel, Position = UDim2.fromOffset(0, 24), Size = UDim2.fromOffset(300, 22), BackgroundColor3 = Color3.fromRGB(20, 18, 17), BackgroundTransparency = 0.25 })
arredondar(barraFundo, 8)
local barra = caixa({ Parent = barraFundo, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(80, 210, 90) })
arredondar(barra, 8)
local vidaTxt = texto({ Parent = barraFundo, Size = UDim2.fromScale(1, 1), Text = "80 / 80", Font = Enum.Font.GothamBold, ZIndex = 3 })

local slot = caixa({ Parent = painel, Position = UDim2.fromOffset(0, 56), Size = UDim2.fromOffset(300, 46), BackgroundColor3 = Color3.fromRGB(20, 18, 17), BackgroundTransparency = 0.25 })
arredondar(slot, 10)
local armaTxt = texto({ Parent = slot, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 26), Text = "sem arma: pegue as caixas", Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left })
local tempoFundo = caixa({ Parent = slot, Position = UDim2.new(0, 10, 1, -12), Size = UDim2.new(1, -20, 0, 6), BackgroundColor3 = Color3.fromRGB(60, 56, 52) })
local tempoBarra = caixa({ Parent = tempoFundo, Size = UDim2.fromScale(0, 1), BackgroundColor3 = LARANJA })
local poderes = texto({ Parent = painel, Position = UDim2.fromOffset(0, 106), Size = UDim2.fromOffset(300, 24), Text = "", Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left })

---------------------------------------------------------------- botão de usar a arma (celular) e teclas (computador)
local botaoUsar = Instance.new("TextButton")
botaoUsar.AnchorPoint = Vector2.new(1, 1)
botaoUsar.Position = UDim2.new(1, -24, 1, -160)
botaoUsar.Size = UDim2.fromOffset(110, 110)
botaoUsar.BackgroundColor3 = LARANJA
botaoUsar.BackgroundTransparency = 0.15
botaoUsar.Font = Enum.Font.GothamBlack
botaoUsar.TextScaled = true
botaoUsar.TextColor3 = Color3.new(1, 1, 1)
botaoUsar.Text = "🔥\nUSAR"
botaoUsar.Visible = UserInputService.TouchEnabled
arredondar(botaoUsar, 55)
botaoUsar.Parent = gui
local dicaTecla = texto({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -150), Size = UDim2.fromOffset(260, 22), Text = "usar arma: F ou clique", Font = Enum.Font.GothamBold, Visible = not UserInputService.TouchEnabled })

local apertado = false
local function atirar(v)
	if v ~= apertado then
		apertado = v
		rAtirar:FireServer(v)
	end
end
botaoUsar.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		atirar(true)
	end
end)
botaoUsar.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		atirar(false)
	end
end)
UserInputService.InputBegan:Connect(function(i, processado)
	if processado then
		return
	end
	if i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonR2 or i.UserInputType == Enum.UserInputType.MouseButton1 then
		atirar(true)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonR2 or i.UserInputType == Enum.UserInputType.MouseButton1 then
		atirar(false)
	end
end)

---------------------------------------------------------------- topo: zona, vivos; centro: avisos; direita: placar de destruições
local zonaTxt = texto({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(420, 26), Text = "", Font = Enum.Font.GothamBold })
local vivosTxt = texto({ Position = UDim2.fromOffset(18, 70), Size = UDim2.fromOffset(220, 26), Text = "", Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left })
local seta = texto({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 140), Size = UDim2.fromOffset(70, 70), Text = "⬆", TextColor3 = LARANJA, Visible = false })

local avisoGrande = texto({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(700, 80), Text = "", TextColor3 = Color3.new(1, 1, 1) })
local avisoSub = texto({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.36, 44), Size = UDim2.fromOffset(600, 30), Text = "", Font = Enum.Font.GothamBold })
local toastTxt = texto({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(500, 40), Text = "", Font = Enum.Font.GothamBlack })

local idAviso = 0
Remotos:WaitForChild("Aviso").OnClientEvent:Connect(function(titulo, sub)
	idAviso += 1
	local meu = idAviso
	avisoGrande.Text = titulo or ""
	avisoSub.Text = sub or ""
	avisoGrande.TextColor3 = (titulo == "VAI!" or string.find(titulo or "", "🏆")) and LARANJA or Color3.new(1, 1, 1)
	task.delay(2.4, function()
		if idAviso == meu then
			avisoGrande.Text, avisoSub.Text = "", ""
		end
	end)
end)
local idToast = 0
Remotos:WaitForChild("Toast").OnClientEvent:Connect(function(t)
	idToast += 1
	local meu = idToast
	toastTxt.Text = t
	task.delay(1.8, function()
		if idToast == meu then
			toastTxt.Text = ""
		end
	end)
end)

---------------------------------------------------------------- radar (canto superior direito): ruas, rio, fumaça, carros e itens
local TAM = UserInputService.TouchEnabled and 170 or 230   -- tamanho do radar em pixels
local ESC = TAM / 420                                       -- pixels por metro (mostra ~420 m)
-- caixa que recorta o que sai dela (vale para peças sem giro; as ruas giradas são escondidas perto da borda)
local radar = caixa({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 70), Size = UDim2.fromOffset(TAM, TAM), BackgroundColor3 = Color3.fromRGB(84, 112, 62), ClipsDescendants = true })
local moldura = caixa({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 70), Size = UDim2.fromOffset(TAM, TAM), BackgroundTransparency = 1, ZIndex = 9 })
local bordaRadar = Instance.new("UIStroke")
bordaRadar.Color = Color3.fromRGB(20, 18, 17)
bordaRadar.Thickness = 3
bordaRadar.Parent = moldura
local mundo = caixa({ Parent = radar, Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 })
local function retangulo(x0, z0, x1, z1, cor)
	caixa({ Parent = mundo, Position = UDim2.fromOffset(x0 * ESC, z0 * ESC), Size = UDim2.fromOffset((x1 - x0) * ESC + 1, (z1 - z0) * ESC + 1), BackgroundColor3 = cor })
end
local pedacos = {}   -- pedaços curtos de rua: { frame, x, z, meia-diagonal em pixels }
local function segmento(ax, az, bx, bz, larg, cor)
	local L = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	if L < 0.05 then
		return
	end
	local n = math.max(1, math.ceil(L / 14))
	local rot = math.deg(math.atan2(bz - az, bx - ax))
	for k = 0, n - 1 do
		local t0, t1 = k / n, (k + 1) / n
		local x, z = ax + (bx - ax) * (t0 + t1) / 2, az + (bz - az) * (t0 + t1) / 2
		local comp = L / n + larg
		local f = caixa({ Parent = mundo, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x * ESC, z * ESC), Size = UDim2.fromOffset(comp * ESC, math.max(2, larg * ESC)), BackgroundColor3 = cor })
		f.Rotation = rot
		table.insert(pedacos, { f, x, z, math.sqrt(comp ^ 2 + larg ^ 2) / 2 * ESC + 1 })
	end
end
do
	-- rio: faixas a oeste da margem
	local SH = M.sh
	local function margemX(z)
		if z <= SH[1][2] then
			return SH[1][1]
		end
		for i = 2, #SH do
			if z <= SH[i][2] then
				local a, b = SH[i - 1], SH[i]
				local dz = b[2] - a[2]
				return a[1] + (b[1] - a[1]) * (z - a[2]) / (dz ~= 0 and dz or 1)
			end
		end
		return SH[#SH][1]
	end
	local rio = Color3.fromRGB(76, 110, 120)
	for z = -1000, 900, 8 do
		retangulo(-1600, z, margemX(z + 4), z + 8, rio)
	end
	for _, pol in ipairs(M.polys) do
		local pts = pol[3]
		local n = #pts / 2
		local zmin, zmax = math.huge, -math.huge
		for i = 1, n do
			zmin, zmax = math.min(zmin, pts[2 * i]), math.max(zmax, pts[2 * i])
		end
		local cor = pol[1] == "water" and rio or pol[1] == "park" and Color3.fromRGB(110, 150, 76) or Color3.fromRGB(170, 160, 146)
		for z = zmin + 2, zmax, 4 do
			local xs = {}
			for i = 1, n do
				local j = (i % n) + 1
				local xi, zi, xj, zj = pts[2 * i - 1], pts[2 * i], pts[2 * j - 1], pts[2 * j]
				if (zi > z) ~= (zj > z) then
					table.insert(xs, xi + (xj - xi) * (z - zi) / (zj - zi))
				end
			end
			table.sort(xs)
			for k = 1, #xs - 1, 2 do
				retangulo(xs[k], z - 2, xs[k + 1], z + 2, cor)
			end
		end
	end
	local PISO = { Color3.fromRGB(70, 72, 76), Color3.fromRGB(150, 140, 128), Color3.fromRGB(184, 128, 84) }
	for _, r in ipairs(M.roads) do
		local pts = r[4]
		for i = 1, #pts / 2 - 1 do
			segmento(pts[2 * i - 1], pts[2 * i], pts[2 * i + 1], pts[2 * i + 2], r[2] * 2, PISO[r[1]] or PISO[1])
		end
	end
end
local function circulo(cor, espessura)
	local f = caixa({ Parent = mundo, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 5 })
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local st = Instance.new("UIStroke")
	st.Color = cor
	st.Thickness = espessura
	st.Parent = f
	return f
end
-- área com fumaça: faixas horizontais escuras cobrindo o que está fora do círculo
-- (antes era um anel com contorno gigante, que o Roblox deixa de desenhar quando o círculo fica grande)
local NFAIXAS = 46
local ALT_FAIXA = TAM / NFAIXAS
local COR_NEVOA = Color3.fromRGB(62, 48, 40)
local faixasNevoa = {}
for i = 1, NFAIXAS do
	local par = {}
	for k = 1, 2 do
		par[k] = caixa({ Parent = mundo, BackgroundColor3 = COR_NEVOA, BackgroundTransparency = 0.25, ZIndex = 4, Visible = false })
	end
	faixasNevoa[i] = par
end
-- cx, cz, R em pixels do radar; ox, oz = canto do radar em coordenadas do "mundo"
local function desenharNevoa(cx, cz, R, ox, oz)
	for i = 1, NFAIXAS do
		local y0 = (i - 1) * ALT_FAIXA
		local yc = y0 + ALT_FAIXA / 2
		local dy = yc - cz
		local a, b   -- trecho de dentro (sem fumaça) nesta faixa
		if math.abs(dy) < R then
			local meia = math.sqrt(R * R - dy * dy)
			a, b = cx - meia, cx + meia
		else
			a, b = TAM, TAM
		end
		local esq, dir = faixasNevoa[i][1], faixasNevoa[i][2]
		local larE = math.clamp(a, 0, TAM)
		esq.Visible = larE > 0.5
		if esq.Visible then
			esq.Position = UDim2.fromOffset(ox, oz + y0)
			esq.Size = UDim2.fromOffset(math.ceil(larE), math.ceil(ALT_FAIXA) + 1)
		end
		local iniD = math.clamp(b, 0, TAM)
		dir.Visible = iniD < TAM - 0.5 and b > a
		if dir.Visible then
			dir.Position = UDim2.fromOffset(ox + iniD, oz + y0)
			dir.Size = UDim2.fromOffset(math.ceil(TAM - iniD), math.ceil(ALT_FAIXA) + 1)
		end
	end
end
local function esconderNevoa()
	for i = 1, NFAIXAS do
		faixasNevoa[i][1].Visible = false
		faixasNevoa[i][2].Visible = false
	end
end
local circAtual = circulo(LARANJA, 4)
local circProx = circulo(Color3.new(1, 1, 1), 2)
-- aviso no pé do radar quando a fumaça ainda está longe (fora do que o radar mostra)
local fumacaLonge = texto({ Parent = radar, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -12, 0, math.floor(TAM * 0.085)), Text = "", TextColor3 = Color3.fromRGB(255, 196, 140), ZIndex = 9, Visible = false })
local eu = texto({ Parent = radar, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), Text = "▲", TextColor3 = LARANJA, ZIndex = 8 })
local marcas = {}
local function marca(i, cor, tam)
	local f = marcas[i]
	if not f then
		f = caixa({ Parent = mundo, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 7 })
		marcas[i] = f
	end
	f.BackgroundColor3 = cor
	f.Size = UDim2.fromOffset(tam, tam)
	f.Visible = true
	return f
end

local feed = caixa({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 80 + TAM), Size = UDim2.fromOffset(330, 200), BackgroundTransparency = 1 })
local lista = Instance.new("UIListLayout")
lista.HorizontalAlignment = Enum.HorizontalAlignment.Right
lista.Padding = UDim.new(0, 4)
lista.Parent = feed
Remotos:WaitForChild("Feed").OnClientEvent:Connect(function(t)
	local l = texto({ Parent = feed, Size = UDim2.fromOffset(330, 24), Text = t, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right })
	if #feed:GetChildren() > 7 then
		for _, c in ipairs(feed:GetChildren()) do
			if c:IsA("TextLabel") then
				c:Destroy()
				break
			end
		end
	end
	task.delay(7, function()
		if l.Parent then
			l:Destroy()
		end
	end)
end)

---------------------------------------------------------------- espectador: ◀ nome ▶ (e "próxima partida" quando não sobrou nenhuma pessoa)
local rPular = Remotos:WaitForChild("Pular")
local espPainel = caixa({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -64), Size = UDim2.fromOffset(420, 64), BackgroundColor3 = Color3.fromRGB(20, 18, 17), BackgroundTransparency = 0.25, Visible = false })
arredondar(espPainel, 14)
local function botaoEsp(props)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = Color3.fromRGB(255, 122, 47)
	b.Font = Enum.Font.GothamBlack
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	for k, v in pairs(props) do
		b[k] = v
	end
	arredondar(b, 10)
	b.Parent = props.Parent or gui
	return b
end
local espAnt = botaoEsp({ Parent = espPainel, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(52, 48), Text = "◀" })
local espProx = botaoEsp({ Parent = espPainel, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(52, 48), Text = "▶" })
texto({ Parent = espPainel, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(1, -140, 0, 16), Text = "👀 ESPECTADOR", TextColor3 = Color3.fromRGB(255, 196, 140), Font = Enum.Font.GothamBold })
local espNome = texto({ Parent = espPainel, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.new(1, -140, 0, 32), Text = "" })
local espPular = botaoEsp({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -136), Size = UDim2.fromOffset(250, 40), Text = "⏭ Próxima partida", BackgroundColor3 = Color3.fromRGB(60, 140, 80), Visible = false })
local alvoEsp = nil      -- carro que estou assistindo
local morteEm = nil      -- quando meu carro foi destruído
local matadorNome = nil  -- quem me destruiu (começo assistindo ele)
local function vivosParaAssistir()
	local vivos = {}
	local pasta = workspace:FindFirstChild("Carros")
	for _, c in ipairs(pasta and pasta:GetChildren() or {}) do
		if not c:GetAttribute("Morto") and c.PrimaryPart then
			table.insert(vivos, c)
		end
	end
	table.sort(vivos, function(a, b)
		return a.Name < b.Name
	end)
	return vivos
end
local function trocarEsp(dir)
	local vivos = vivosParaAssistir()
	if #vivos == 0 then
		return
	end
	local i = table.find(vivos, alvoEsp) or 0
	alvoEsp = vivos[(i - 1 + dir) % #vivos + 1]
end
espAnt.Activated:Connect(function()
	trocarEsp(-1)
end)
espProx.Activated:Connect(function()
	trocarEsp(1)
end)
espPular.Activated:Connect(function()
	rPular:FireServer()
	espPular.Text = "⏳ começando..."
end)
UserInputService.InputBegan:Connect(function(input, processado)
	if processado or not espPainel.Visible then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.Left or k == Enum.KeyCode.A or k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonL1 then
		trocarEsp(-1)
	elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.D or k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonR1 then
		trocarEsp(1)
	end
end)

---------------------------------------------------------------- parede de fumaça (desenhada só neste aparelho)
local N = 72
local paredeVisual = Instance.new("Folder")
paredeVisual.Name = "ZonaVisual"
paredeVisual.Parent = workspace
local paredes, brasas = {}, {}
local camadas = {}   -- [i] = { baixa, media, alta }
-- texturas de partícula que já vêm com o Roblox (não precisa enviar imagem)
local TEX_FUMACA = "rbxasset://textures/particles/smoke_main.dds"
local TEX_FOGO = "rbxasset://textures/particles/fire_main.dds"
local CELULAR = UserInputService.TouchEnabled
-- três faixas de fumaça: densa embaixo, rala em cima (altura em metros, transparência)
local FAIXAS = { { 0, 12, 1 }, { 12, 26, 1 }, { 26, 44, 1 } }   -- invisíveis: só servem de lugar de onde a fumaça sai
local function seq(pares)
	local t = {}
	for _, q in ipairs(pares) do
		table.insert(t, NumberSequenceKeypoint.new(q[1], q[2]))
	end
	return NumberSequence.new(t)
end
local function pecaZona(cor, transp, material)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = cor
	p.Transparency = transp
	p.Parent = paredeVisual
	return p
end
for i = 1, N do
	camadas[i] = {}
	for k, f in ipairs(FAIXAS) do
		camadas[i][k] = pecaZona(k == 1 and Color3.fromRGB(104, 92, 84) or Color3.fromRGB(118, 110, 104), f[3])
	end
	paredes[i] = camadas[i][1]
	-- nuvens grossas saindo da faixa de baixo e subindo
	local fumaca = Instance.new("ParticleEmitter")
	fumaca.Name = "Fumaca"
	fumaca.Texture = TEX_FUMACA
	fumaca.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(140, 100, 72)),
		ColorSequenceKeypoint.new(0.3, Color3.fromRGB(104, 96, 90)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 134, 128)),
	})
	fumaca.Size = seq({ { 0, 35 }, { 1, 85 } })
	fumaca.Transparency = seq({ { 0, 1 }, { 0.12, 0.05 }, { 0.7, 0.3 }, { 1, 1 } })
	fumaca.Lifetime = NumberRange.new(4, 7)
	fumaca.Speed = NumberRange.new(6, 12)
	fumaca.SpreadAngle = Vector2.new(20, 20)
	fumaca.Rotation = NumberRange.new(0, 360)
	fumaca.RotSpeed = NumberRange.new(-12, 12)
	fumaca.EmissionDirection = Enum.NormalId.Top
	fumaca.Shape = Enum.ParticleEmitterShape.Box
	fumaca.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	fumaca.LightInfluence = 0.3
	fumaca.Rate = 0
	fumaca.Parent = camadas[i][1]
	-- base da queimada: faixa alaranjada + brasas subindo
	local b = pecaZona(Color3.fromRGB(255, 110, 30), 0.55, Enum.Material.Neon)
	brasas[i] = b
	local fogo = Instance.new("ParticleEmitter")
	fogo.Name = "Brasa"
	fogo.Texture = TEX_FOGO
	fogo.Color = ColorSequence.new(Color3.fromRGB(255, 150, 50), Color3.fromRGB(255, 70, 20))
	fogo.LightEmission = 1
	fogo.Size = seq({ { 0, 4 }, { 1, 0.8 } })
	fogo.Transparency = seq({ { 0, 0.1 }, { 1, 1 } })
	fogo.Lifetime = NumberRange.new(0.8, 1.8)
	fogo.Speed = NumberRange.new(8, 18)
	fogo.SpreadAngle = Vector2.new(30, 30)
	fogo.EmissionDirection = Enum.NormalId.Top
	fogo.Shape = Enum.ParticleEmitterShape.Box
	fogo.Rate = 0
	fogo.Parent = b
end
local raioDesenhado = -1
local larguraSeg = 1
local function desenharZona(cx, cz, r)
	if math.abs(r - raioDesenhado) < 0.2 then
		return
	end
	raioDesenhado = r
	local R = math.max(r, 0.5) * S
	local larg = 2 * math.pi * R / N * 1.04
	larguraSeg = math.min(larg, 2000)
	for i = 1, N do
		local a = (i - 0.5) / N * 2 * math.pi
		local pos = Vector3.new(cx * S + math.cos(a) * R, 0, cz * S + math.sin(a) * R)
		local cf = CFrame.lookAt(pos, pos + Vector3.new(math.cos(a), 0, math.sin(a)))
		for k, f in ipairs(FAIXAS) do
			local alt = (f[2] - f[1]) * S
			camadas[i][k].Size = Vector3.new(larguraSeg, alt, 8 - k * 2)
			camadas[i][k].CFrame = cf + Vector3.new(0, f[1] * S + alt / 2, 0)
		end
		brasas[i].Size = Vector3.new(larguraSeg, 0.5 * S, 3)   -- linha fina e baixa marcando o limite
		brasas[i].CFrame = cf + Vector3.new(0, 0.25 * S, 0)
	end
end
-- solta fumaça só nos trechos perto da câmera (no celular, metade)
local function ajustarFumaca(camPos)
	local fator = CELULAR and 0.5 or 1
	for i = 1, N do
		local d = (paredes[i].Position - Vector3.new(camPos.X, paredes[i].Position.Y, camPos.Z)).Magnitude
		local perto = d < 900
		local f, g = paredes[i]:FindFirstChild("Fumaca"), brasas[i]:FindFirstChild("Brasa")
		if f and g then
			f.Rate = perto and math.clamp(larguraSeg / 8, 3, 45) * fator or 0
			g.Rate = perto and math.clamp(larguraSeg / 6, 2, 45) * fator or 0
		end
	end
end
local function mostrarParede(v)
	if paredeVisual.Parent ~= (v and workspace or nil) then
		paredeVisual.Parent = v and workspace or nil
	end
end

---------------------------------------------------------------- laço do painel
local zona = workspace:WaitForChild("Zona")
local vidaAnt = nil
local function meuCarro()
	local pasta = workspace:FindFirstChild("Carros")
	if not pasta then
		return nil
	end
	for _, m in ipairs(pasta:GetChildren()) do
		if m:GetAttribute("Dono") == player.UserId then
			return m
		end
	end
	return nil
end
local function fmt(seg)
	seg = math.max(0, math.ceil(seg))
	return string.format("%d:%02d", seg // 60, seg % 60)
end

RunService.RenderStepped:Connect(function()
	local m = meuCarro()
	local vivoEu = m and not m:GetAttribute("Morto")
	local estado = workspace:GetAttribute("Estado")
	local modo = workspace:GetAttribute("Modo")

	-- vida, arma e poderes
	painel.Visible = vivoEu and true or false
	if m then
		local v, vm = m:GetAttribute("Vida") or 0, m:GetAttribute("VidaMax") or 1
		local f = math.clamp(v / vm, 0, 1)
		barra.Size = UDim2.fromScale(f, 1)
		barra.BackgroundColor3 = f > 0.5 and Color3.fromRGB(80, 210, 90) or f > 0.25 and Color3.fromRGB(240, 190, 50) or Color3.fromRGB(230, 60, 50)
		vidaTxt.Text = string.format("%d / %d", math.ceil(v), vm)
		if vidaAnt and v < vidaAnt - 0.5 then
			piscaDano.BackgroundTransparency = 0.6
			TweenService:Create(piscaDano, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		end
		vidaAnt = v
		local arma = m:GetAttribute("Arma") or ""
		if arma ~= "" then
			local info = Config.ITENS[arma]
			local mun = m:GetAttribute("Municao") or 0
			armaTxt.Text = info.icone .. " " .. info.nome .. ((info.municao and mun > 0) and ("  ×" .. mun) or "")
			armaTxt.TextColor3 = info.cor
			tempoBarra.Size = UDim2.fromScale(math.clamp((m:GetAttribute("ArmaTempo") or 0) / info.tempo, 0, 1), 1)
			tempoBarra.BackgroundColor3 = info.cor
			botaoUsar.BackgroundColor3 = info.cor
			botaoUsar.Text = info.icone .. "\nUSAR"
		else
			armaTxt.Text = "sem arma: pegue as caixas"
			armaTxt.TextColor3 = Color3.fromRGB(200, 196, 190)
			tempoBarra.Size = UDim2.fromScale(0, 1)
			botaoUsar.BackgroundColor3 = Color3.fromRGB(90, 84, 80)
			botaoUsar.Text = "🔥\nUSAR"
		end
		local partes = {}
		for _, par in ipairs({ { "Espinhos", "espinhos" }, { "Nitro", "nitro" }, { "Escudo", "escudo" } }) do
			local t = m:GetAttribute(par[1]) or 0
			if t > 0 then
				table.insert(partes, Config.ITENS[par[2]].icone .. " " .. math.ceil(t) .. "s")
			end
		end
		poderes.Text = table.concat(partes, "   ")
	else
		vidaAnt = nil
	end
	botaoUsar.Visible = UserInputService.TouchEnabled and vivoEu and true or false
	dicaTecla.Visible = (not UserInputService.TouchEnabled) and vivoEu and true or false

	-- quantos ainda estão inteiros
	vivosTxt.Text = modo == "batalha" and ("🚗 Restam " .. (workspace:GetAttribute("Vivos") or 0)) or "🚗 Modo treino"

	-- espectador: assiste aos carros que ainda estão inteiros (como no jogo do navegador)
	local cam = workspace.CurrentCamera
	local assistindo = (estado == "jogo" or estado == "fim") and not vivoEu and modo == "batalha"
	espPainel.Visible = assistindo
	if not assistindo then
		alvoEsp, morteEm, matadorNome = nil, nil, nil
		espPular.Visible = false
		espPular.Text = "⏭ Próxima partida"
	end
	if assistindo then
		if not morteEm then
			morteEm = os.clock()
			matadorNome = m and m:GetAttribute("Matador")
			alvoEsp = m   -- primeiro mostra o meu carro destruído
		end
		matadorNome = matadorNome or (m and m:GetAttribute("Matador"))
		local vivos = vivosParaAssistir()
		if os.clock() - morteEm > 2.6 and (not alvoEsp or not alvoEsp.Parent or alvoEsp:GetAttribute("Morto")) then
			local pasta = workspace:FindFirstChild("Carros")
			local matador = matadorNome and pasta and pasta:FindFirstChild(matadorNome)
			if matador and not matador:GetAttribute("Morto") and alvoEsp == m then
				alvoEsp = matador
			else
				alvoEsp = vivos[1]
			end
		end
		-- sem nenhuma pessoa viva: dá para pular a briga dos bots
		local gente = 0
		for _, c in ipairs(vivos) do
			if not c:GetAttribute("Bot") then
				gente += 1
			end
		end
		espPular.Visible = estado == "jogo" and gente == 0 and #vivos > 1
		if alvoEsp and alvoEsp.Parent then
			local foco = alvoEsp:FindFirstChild("Banco") or alvoEsp.PrimaryPart
			if foco and cam.CameraSubject ~= foco then
				cam.CameraType = Enum.CameraType.Custom
				cam.CameraSubject = foco
			end
			espNome.Text = (alvoEsp == m) and "você 💥" or (alvoEsp:GetAttribute("NomeJogador") or "?")
		end
	elseif vivoEu then
		-- câmera de veículo do Roblox: segue o banco do carro e fica sempre atrás dele
		local banco = m:FindFirstChild("Banco")
		if banco and cam.CameraSubject ~= banco then
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = banco
		end
	end

	-- zona de fumaça
	if zona:GetAttribute("Ativa") then
		local zx, zz, r = zona:GetAttribute("X") or 0, zona:GetAttribute("Z") or 0, zona:GetAttribute("Raio") or 1e9
		mostrarParede(true)
		desenharZona(zx, zz, r)
		ajustarFumaca(cam.CFrame.Position)
		local fase, resta = zona:GetAttribute("Fase"), zona:GetAttribute("Restante") or 0
		local alvo = cam.CameraSubject
		local pos = alvo and alvo:IsA("BasePart") and alvo.Position or (alvo and alvo:IsA("Humanoid") and alvo.RootPart and alvo.RootPart.Position) or cam.Focus.Position
		local d = math.sqrt((pos.X / S - zx) ^ 2 + (pos.Z / S - zz) ^ 2)
		local fora = d > r
		fumacaTela.BackgroundTransparency = fora and 0.35 or (d > r - 12 and 0.8 or 1)
		local base = fase == "espera" and ("🔥 Fumaça fecha em " .. fmt(resta)) or fase == "fechando" and ("🔥 Fumaça avançando " .. fmt(resta)) or "🔥 Fumaça total"
		zonaTxt.Text = base
		zonaTxt.TextColor3 = fora and LARANJA or Color3.new(1, 1, 1)
		seta.Visible = fora and vivoEu and true or false
		if fora then
			zonaTxt.Text = base .. "  ·  FORA DA ZONA!"
			local paraCentro = Vector3.new(zx * S - pos.X, 0, zz * S - pos.Z)
			local olhar = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			if paraCentro.Magnitude > 0.1 and olhar.Magnitude > 0.1 then
				local a1 = math.atan2(olhar.X, -olhar.Z)
				local a2 = math.atan2(paraCentro.X, -paraCentro.Z)
				seta.Rotation = math.deg(a2 - a1)
			end
		end
	else
		mostrarParede(false)
		zonaTxt.Text = ""
		seta.Visible = false
		fumacaTela.BackgroundTransparency = 1
	end

	-- radar: centraliza no carro que está sendo seguido
	do
		local alvo = cam.CameraSubject
		local pos = alvo and alvo:IsA("BasePart") and alvo.Position or cam.Focus.Position
		local px, pz = pos.X / S, pos.Z / S
		mundo.Position = UDim2.fromOffset(TAM / 2 - px * ESC, TAM / 2 - pz * ESC)
		local meio = TAM / 2
		for _, pd in ipairs(pedacos) do   -- só mostra o pedaço de rua que cabe inteiro dentro do radar
			local dx, dz = math.abs(pd[2] - px) * ESC, math.abs(pd[3] - pz) * ESC
			local v = dx + pd[4] < meio and dz + pd[4] < meio
			if pd[1].Visible ~= v then
				pd[1].Visible = v
			end
		end
		local look = alvo and alvo:IsA("BasePart") and alvo.CFrame.LookVector or cam.CFrame.LookVector
		eu.Rotation = math.deg(math.atan2(look.X, -look.Z))
		if zona:GetAttribute("Ativa") then
			local zx, zz = zona:GetAttribute("X") or 0, zona:GetAttribute("Z") or 0
			local r, prox = zona:GetAttribute("Raio") or 0, zona:GetAttribute("Proximo") or 0
			circAtual.Visible = true
			-- canto de cima/esquerda do radar no sistema do "mundo" (onde ficam ruas, círculos e carros)
			local ox, oz = px * ESC - TAM / 2, pz * ESC - TAM / 2
			desenharNevoa(TAM / 2 + (zx - px) * ESC, TAM / 2 + (zz - pz) * ESC, r * ESC, ox, oz)
			circAtual.Position = UDim2.fromOffset(zx * ESC, zz * ESC)
			circAtual.Size = UDim2.fromOffset(2 * r * ESC, 2 * r * ESC)
			circProx.Visible = prox > 0 and prox < r - 1
			circProx.Position = circAtual.Position
			circProx.Size = UDim2.fromOffset(2 * prox * ESC, 2 * prox * ESC)
			-- distância até a fumaça; se ela está além da borda do radar, avisa embaixo
			local ate = r - math.sqrt((px - zx) ^ 2 + (pz - zz) ^ 2)
			local longe = ate > (TAM / 2) / ESC
			fumacaLonge.Visible = longe
			if longe then
				fumacaLonge.Text = ("🔥 fumaça a %d m"):format(math.floor(ate / 10 + 0.5) * 10)
			end
		else
			circAtual.Visible, circProx.Visible = false, false
			esconderNevoa()
			fumacaLonge.Visible = false
		end
		local n = 0
		local pasta = workspace:FindFirstChild("Carros")
		for _, c in ipairs(pasta and pasta:GetChildren() or {}) do
			if c.PrimaryPart and not c:GetAttribute("Morto") and c ~= m then
				n += 1
				local f = marca(n, Color3.fromRGB(235, 50, 45), 9)
				f.Position = UDim2.fromOffset(c.PrimaryPart.Position.X / S * ESC, c.PrimaryPart.Position.Z / S * ESC)
			end
		end
		local itensR = workspace:FindFirstChild("Itens")
		for _, it in ipairs(itensR and itensR:GetChildren() or {}) do
			local base = it:GetAttribute("Base")
			local tipo = string.sub(it.Name, 6)
			if base and Config.ITENS[tipo] then
				n += 1
				local f = marca(n, Config.ITENS[tipo].cor, 6)
				f.Position = UDim2.fromOffset(base.X / S * ESC, base.Z / S * ESC)
			end
		end
		-- sílabas MO·CA·JU·BA (só as minhas, criadas neste aparelho)
		local silR = workspace:FindFirstChild("SilabasLocais")
		for _, sl in ipairs(silR and silR:GetChildren() or {}) do
			local x, z = sl:GetAttribute("X"), sl:GetAttribute("Z")
			if x and z then
				n += 1
				local f = marca(n, Color3.fromRGB(255, 122, 192), 8)
				f.Position = UDim2.fromOffset(x * ESC, z * ESC)
			end
		end
		for i = n + 1, #marcas do
			marcas[i].Visible = false
		end
	end

	-- caixas de item girando e flutuando
	local itens = workspace:FindFirstChild("Itens")
	if itens then
		local t = os.clock()
		for _, it in ipairs(itens:GetChildren()) do
			local base = it:GetAttribute("Base")
			if base and it:IsA("Model") then
				it:PivotTo(base * CFrame.new(0, (math.sin(t * 2.5 + base.X) + 1) * 0.3, 0) * CFrame.Angles(0, t * 1.6, 0))   -- balança só um pouquinho, sem afundar no chão
			end
		end
	end
end)
