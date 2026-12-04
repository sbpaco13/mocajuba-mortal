-- Mocajuba Mortal (Roblox) — painel do jogador: vida, arma, poderes, botão de usar, zona de fumaça, placar de destruições e modo espectador
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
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

local feed = caixa({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 70), Size = UDim2.fromOffset(330, 200), BackgroundTransparency = 1 })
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

---------------------------------------------------------------- espectador
local espTxt = texto({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -90), Size = UDim2.fromOffset(460, 30), Text = "", Font = Enum.Font.GothamBold, Visible = false })
local botaoProx = Instance.new("TextButton")
botaoProx.AnchorPoint = Vector2.new(0.5, 1)
botaoProx.Position = UDim2.new(0.5, 0, 1, -40)
botaoProx.Size = UDim2.fromOffset(200, 42)
botaoProx.BackgroundColor3 = Color3.fromRGB(30, 26, 24)
botaoProx.BackgroundTransparency = 0.2
botaoProx.Font = Enum.Font.GothamBold
botaoProx.TextScaled = true
botaoProx.TextColor3 = Color3.new(1, 1, 1)
botaoProx.Text = "▶ Próximo carro"
botaoProx.Visible = false
arredondar(botaoProx, 10)
botaoProx.Parent = gui
local indiceEsp = 1
botaoProx.Activated:Connect(function()
	indiceEsp += 1
end)

---------------------------------------------------------------- parede de fumaça (desenhada só neste aparelho)
local N = 72
local paredeVisual = Instance.new("Folder")
paredeVisual.Name = "ZonaVisual"
paredeVisual.Parent = workspace
local paredes, brasas = {}, {}
for i = 1, N do
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(112, 100, 92)
	p.Transparency = 0.45
	p.Parent = paredeVisual
	paredes[i] = p
	local b = Instance.new("Part")
	b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
	b.Material = Enum.Material.Neon
	b.Color = Color3.fromRGB(255, 110, 30)
	b.Transparency = 0.35
	b.Parent = paredeVisual
	brasas[i] = b
end
local raioDesenhado = -1
local function desenharZona(cx, cz, r)
	if math.abs(r - raioDesenhado) < 0.2 then
		return
	end
	raioDesenhado = r
	local R = math.max(r, 0.5) * S
	local larg = 2 * math.pi * R / N * 1.04
	local alt = 38 * S
	for i = 1, N do
		local a = (i - 0.5) / N * 2 * math.pi
		local pos = Vector3.new(cx * S + math.cos(a) * R, 0, cz * S + math.sin(a) * R)
		local cf = CFrame.lookAt(pos, pos + Vector3.new(math.cos(a), 0, math.sin(a)))
		paredes[i].Size = Vector3.new(math.min(larg, 2000), alt, 2)
		paredes[i].CFrame = cf + Vector3.new(0, alt / 2 + 3 * S, 0)
		brasas[i].Size = Vector3.new(math.min(larg, 2000), 3 * S, 2.2)
		brasas[i].CFrame = cf + Vector3.new(0, 1.5 * S, 0)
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

	-- espectador: assiste aos carros que ainda estão inteiros
	local cam = workspace.CurrentCamera
	local assistindo = (estado == "jogo" or estado == "fim") and not vivoEu and modo == "batalha"
	espTxt.Visible, botaoProx.Visible = assistindo, assistindo
	if assistindo then
		local vivos = {}
		local pasta = workspace:FindFirstChild("Carros")
		for _, c in ipairs(pasta and pasta:GetChildren() or {}) do
			if not c:GetAttribute("Morto") and c.PrimaryPart then
				table.insert(vivos, c)
			end
		end
		if #vivos > 0 then
			local alvo = vivos[(indiceEsp - 1) % #vivos + 1]
			if cam.CameraSubject ~= alvo.PrimaryPart then
				cam.CameraType = Enum.CameraType.Custom
				cam.CameraSubject = alvo.PrimaryPart
			end
			espTxt.Text = "👀 Assistindo: " .. (alvo:GetAttribute("NomeJogador") or "?")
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

	-- caixas de item girando e flutuando
	local itens = workspace:FindFirstChild("Itens")
	if itens then
		local t = os.clock()
		for _, it in ipairs(itens:GetChildren()) do
			local base = it:GetAttribute("Base")
			if base and it:IsA("Model") then
				it:PivotTo(base * CFrame.new(0, math.sin(t * 2.5 + base.X) * 0.9, 0) * CFrame.Angles(0, t * 1.6, 0))
			end
		end
	end
end)
