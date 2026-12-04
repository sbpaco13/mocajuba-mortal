-- Mocajuba Mortal (Roblox) — módulo dos carros: monta o carro, senta o avatar, entrega a física ao jogador e mostra os efeitos (escudo, espinhos, nitro)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local M = HttpService:JSONDecode(require(ReplicatedStorage:WaitForChild("MapData")))
local S = Config.S
local C = Config.CARRO

local pastaCarros = Instance.new("Folder")
pastaCarros.Name = "Carros"
pastaCarros.Parent = workspace

-- medidas do carro em studs
local L, W, WB, R = C.comprimento * S, C.largura * S, C.entreEixos * S, C.raioRoda * S
local ALTURA_CHASSI = 2.0      -- altura do centro do chassi acima do chão em repouso
local carros = {}               -- [player] = model

local function solda(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = a
end

local function montarCarro(cor)
	local modelo = Instance.new("Model")
	modelo.Name = "Carro"
	modelo.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	-- chassi: a única peça com massa. Frente do carro = -Z (LookVector)
	local chassi = Instance.new("Part")
	chassi.Name = "Chassi"
	chassi.Size = Vector3.new(W * 0.96, 1.6, L * 0.96)
	chassi.Color = cor
	chassi.Material = Enum.Material.SmoothPlastic
	chassi.TopSurface, chassi.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	chassi.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.25, 0.1, 1, 1)
	chassi.Parent = modelo
	modelo.PrimaryPart = chassi

	local function peca(nome, tamanho, cfLocal, corP, material, extra)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tamanho
		p.CFrame = chassi.CFrame * cfLocal
		p.Color = corP
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Massless = true
		p.CanCollide = false
		if extra then
			for k, v in pairs(extra) do
				p[k] = v
			end
		end
		p.Parent = modelo
		solda(chassi, p)
		return p
	end

	local preto = Color3.fromRGB(24, 25, 27)
	local vidro = Color3.fromRGB(134, 195, 232)
	-- carroceria (inspirada na Lanora): saia preta, corpo, capô inclinado, cabine de vidro, teto preto com rack
	peca("Saia", Vector3.new(W * 0.98, 0.7, L * 0.9), CFrame.new(0, -0.75, 0), preto)
	peca("Corpo", Vector3.new(W, 1.5, L), CFrame.new(0, 0.6, 0), cor, Enum.Material.SmoothPlastic, { CanCollide = true })
	peca("Capo", Vector3.new(W * 0.96, 0.6, L * 0.28), CFrame.new(0, 1.55, -L * 0.33) * CFrame.Angles(math.rad(-6), 0, 0), cor)
	-- conversível: para-brisa inclinado, bancos à mostra e santo-antônio atrás dos bancos
	peca("ParaBrisa", Vector3.new(W * 0.84, 1.7, 0.18), CFrame.new(0, 2.1, -L * 0.12) * CFrame.Angles(math.rad(28), 0, 0), vidro, Enum.Material.Glass, { Transparency = 0.45 })
	peca("Moldura", Vector3.new(W * 0.86, 0.18, 0.24), CFrame.new(0, 2.86, -L * 0.12 + 0.4) * CFrame.Angles(math.rad(28), 0, 0), preto)
	peca("Interior", Vector3.new(W * 0.86, 0.2, L * 0.42), CFrame.new(0, 1.3, L * 0.1), Color3.fromRGB(40, 36, 34))
	for _, sx in ipairs({ -1, 1 }) do
		peca("Encosto", Vector3.new(W * 0.3, 1.6, 0.45), CFrame.new(sx * W * 0.2, 2.0, L * 0.2) * CFrame.Angles(math.rad(10), 0, 0), Color3.fromRGB(30, 30, 32))
	end
	peca("SantoAntonio", Vector3.new(W * 0.8, 0.3, 0.3), CFrame.new(0, 3.0, L * 0.27), preto)
	for _, sx in ipairs({ -1, 1 }) do
		peca("SantoAntonioPerna", Vector3.new(0.3, 1.5, 0.3), CFrame.new(sx * W * 0.39, 2.25, L * 0.27), preto)
	end
	for _, sx in ipairs({ -1, 1 }) do
		peca("Farol", Vector3.new(W * 0.2, 0.45, 0.2), CFrame.new(sx * W * 0.32, 1.1, -L / 2 - 0.05), Color3.fromRGB(255, 248, 230), Enum.Material.Neon)
		peca("Retrovisor", Vector3.new(0.35, 0.45, 0.7), CFrame.new(sx * (W / 2 + 0.15), 1.9, -L * 0.17), cor)
	end
	peca("Grade", Vector3.new(W * 0.5, 0.8, 0.2), CFrame.new(0, 0.2, -L / 2 - 0.05), preto)
	peca("Lanterna", Vector3.new(W * 0.62, 0.18, 0.15), CFrame.new(0, 1.25, L / 2 + 0.05), Color3.fromRGB(230, 30, 30), Enum.Material.Neon)
	peca("Aerofolio", Vector3.new(W * 0.8, 0.14, 0.8), CFrame.new(0, 1.75, L * 0.44), preto)
	for _, sx in ipairs({ -1, 1 }) do
		peca("AerofolioPe", Vector3.new(0.2, 0.4, 0.3), CFrame.new(sx * W * 0.3, 1.5, L * 0.44), preto)
	end

	-- rodas: só visuais (Motor6D para o jogador girar e esterçar localmente)
	local rodas = Instance.new("Folder")
	rodas.Name = "Rodas"
	rodas.Parent = modelo
	for i, pos in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local cfMont = CFrame.new(pos[1] * W * 0.43, -(ALTURA_CHASSI - R), pos[2] * WB / 2)
		local roda = Instance.new("Part")
		roda.Name = "Roda" .. i
		roda.Shape = Enum.PartType.Cylinder
		roda.Size = Vector3.new(1.0, R * 2, R * 2)
		roda.Color = Color3.fromRGB(22, 22, 22)
		roda.Material = Enum.Material.SmoothPlastic
		roda.Massless = true
		roda.CanCollide = false
		roda.CFrame = chassi.CFrame * cfMont
		roda.Parent = rodas
		local aro = Instance.new("Part")
		aro.Name = "Aro"
		aro.Shape = Enum.PartType.Cylinder
		aro.Size = Vector3.new(1.06, R * 1.15, R * 1.15)
		aro.Color = Color3.fromRGB(225, 225, 222)
		aro.Material = Enum.Material.Metal
		aro.Massless = true
		aro.CanCollide = false
		aro.CFrame = roda.CFrame
		aro.Parent = roda
		solda(roda, aro)
		local m6 = Instance.new("Motor6D")
		m6.Name = "Eixo"
		m6.Part0 = chassi
		m6.Part1 = roda
		m6.C0 = cfMont
		m6.C1 = CFrame.new()
		m6.Parent = roda
		roda:SetAttribute("Frente", pos[2] < 0)
		roda:SetAttribute("Lado", pos[1])
	end

	-- banco do motorista (lado esquerdo, como no Brasil)
	local banco = Instance.new("VehicleSeat")
	banco.Name = "Banco"
	banco.Size = Vector3.new(2, 0.6, 2)
	banco.Transparency = 1
	banco.CanCollide = false
	banco.Massless = true
	banco.MaxSpeed = 0
	banco.Torque = 0
	banco.HeadsUpDisplay = false
	banco.CFrame = chassi.CFrame * CFrame.new(-W * 0.2, -0.6, L * 0.12)
	banco.Parent = modelo
	solda(chassi, banco)

	-- forças controladas pelo jogador (suspensão em cada roda + tração no centro)
	local function anexo(nome, cfLocal)
		local a = Instance.new("Attachment")
		a.Name = nome
		a.CFrame = cfLocal
		a.Parent = chassi
		return a
	end
	for i, pos in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local a = anexo("Mola" .. i, CFrame.new(pos[1] * W * 0.43, 0, pos[2] * WB / 2))
		local f = Instance.new("VectorForce")
		f.Name = "ForcaMola" .. i
		f.Attachment0 = a
		f.RelativeTo = Enum.ActuatorRelativeTo.World
		f.ApplyAtCenterOfMass = false
		f.Force = Vector3.zero
		f.Parent = chassi
	end
	local ac = anexo("Centro", CFrame.new())
	local tracao = Instance.new("VectorForce")
	tracao.Name = "Tracao"
	tracao.Attachment0 = ac
	tracao.RelativeTo = Enum.ActuatorRelativeTo.World
	tracao.ApplyAtCenterOfMass = true
	tracao.Force = Vector3.zero
	tracao.Parent = chassi
	-- mantém o carro de pé (o giro para os lados fica livre)
	local ap = anexo("Prumo", CFrame.new())
	ap.Axis = Vector3.new(0, 1, 0)
	ap.SecondaryAxis = Vector3.new(0, 0, -1)
	local prumo = Instance.new("AlignOrientation")
	prumo.Name = "Prumo"
	prumo.Mode = Enum.OrientationAlignmentMode.OneAttachment
	prumo.AlignType = Enum.AlignType.PrimaryAxisParallel
	prumo.PrimaryAxis = Vector3.new(0, 1, 0)
	prumo.Attachment0 = ap
	prumo.Responsiveness = 25
	prumo.MaxTorque = 1e9
	prumo.Parent = chassi

	return modelo, chassi, banco
end


local Carros = {}
Carros.pasta = pastaCarros
Carros.lista = carros

-- camarote dos eliminados: plataforma invisível bem alta, longe da cidade
local camarote = Instance.new("Part")
camarote.Name = "Camarote"
camarote.Anchored = true
camarote.Size = Vector3.new(80, 2, 80)
camarote.CFrame = CFrame.new(0, 900, -4000)
camarote.Transparency = 1
camarote.Parent = workspace

function Carros.de(player)
	local m = carros[player]
	if m and m.Parent then
		return m
	end
	return nil
end

function Carros.remover(player)
	local m = carros[player]
	if m then
		carros[player] = nil
		m:Destroy()
	end
end

-- pontos de nascimento: longe dos outros carros e, se houver zona, dentro dela
function Carros.escolherNascimento(dentroZona)
	local lista = M.spawns
	local melhor, melhorD = nil, -1
	for _ = 1, 60 do
		local sp = lista[math.random(1, #lista)]
		if not dentroZona or dentroZona(sp[1], sp[2]) then
			local d = math.huge
			for _, m in pairs(carros) do
				if m.PrimaryPart then
					d = math.min(d, (m.PrimaryPart.Position - Vector3.new(sp[1] * S, 0, sp[2] * S)).Magnitude)
				end
			end
			if d > 60 * S then
				return sp
			end
			if d > melhorD then
				melhor, melhorD = sp, d
			end
		end
	end
	return melhor or lista[math.random(1, #lista)]
end

function Carros.mandarParaCamarote(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and hrp then
		hum.Sit = false
		task.defer(function()
			if hrp.Parent then
				hrp.CFrame = camarote.CFrame + Vector3.new(math.random(-30, 30), 6, math.random(-30, 30))
			end
		end)
	end
end

-- cria o carro do jogador num ponto de nascimento; travado = fica parado até a largada
function Carros.criar(player, sp, travado)
	local character = player.Character
	if not character then
		return nil
	end
	Carros.remover(player)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not hrp or humanoid.Health <= 0 then
		return nil
	end
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Massless = true
		end
	end
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0

	local cor = Config.CORES[(player.UserId % #Config.CORES) + 1]
	local modelo, chassi, banco = montarCarro(cor)
	modelo.Name = "Carro_" .. player.Name
	modelo:SetAttribute("Dono", player.UserId)
	modelo:SetAttribute("NomeJogador", player.DisplayName)
	modelo:SetAttribute("NomeCarro", C.nome)
	modelo:SetAttribute("Vida", C.vida)
	modelo:SetAttribute("VidaMax", C.vida)
	modelo:SetAttribute("Massa", C.massa)
	modelo:SetAttribute("Arma", "")
	modelo:SetAttribute("ArmaTempo", 0)
	modelo:SetAttribute("Municao", 0)
	modelo:SetAttribute("Espinhos", 0)
	modelo:SetAttribute("Nitro", 0)
	modelo:SetAttribute("Escudo", 0)
	local pos = Vector3.new(sp[1] * S, ALTURA_CHASSI + 1, sp[2] * S)
	modelo:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(sp[3], 0, sp[4])))
	chassi.Anchored = true
	modelo.Parent = pastaCarros
	carros[player] = modelo
	pcall(function()
		player:RequestStreamAroundAsync(pos, 15)
	end)

	hrp.CFrame = banco.CFrame + Vector3.new(0, 3, 0)
	task.wait(0.1)
	banco:Sit(humanoid)
	banco:GetPropertyChangedSignal("Occupant"):Connect(function()
		if banco.Occupant == nil and modelo.Parent and humanoid.Health > 0 and not modelo:GetAttribute("Morto") then
			task.wait(0.3)
			if modelo.Parent and banco.Occupant == nil and not modelo:GetAttribute("Morto") then
				banco:Sit(humanoid)
				if not chassi.Anchored then
					chassi:SetNetworkOwner(player)
				end
			end
		end
	end)
	task.wait(1)
	if modelo.Parent and not travado then
		Carros.soltar(modelo, player)
	end
	return modelo
end

function Carros.soltar(modelo, player)
	local chassi = modelo:FindFirstChild("Chassi")
	if chassi and chassi.Anchored then
		chassi.Anchored = false
		chassi:SetNetworkOwner(player)
	end
end

---------------------------------------------------------------- efeitos visuais dos poderes
local function pecaEfeito(modelo, nome, tamanho, cfLocal, cor, material, extra)
	local chassi = modelo.PrimaryPart
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.CFrame = chassi.CFrame * cfLocal
	p.Color = cor
	p.Material = material
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	if extra then
		for k, v in pairs(extra) do
			p[k] = v
		end
	end
	p.Parent = modelo
	solda(chassi, p)
	return p
end

function Carros.efeito(modelo, tipo, ligado)
	local nome = "Efeito_" .. tipo
	local existente = modelo:FindFirstChild(nome)
	if not ligado then
		if existente then
			existente:Destroy()
		end
		return
	end
	if existente or not modelo.PrimaryPart then
		return
	end
	local grupo = Instance.new("Model")
	grupo.Name = nome
	grupo.Parent = modelo
	if tipo == "escudo" then
		-- bolha que cobre o carro inteiro (a bola do Roblox usa uma medida só)
		local d = L * 1.25
		local bolha = pecaEfeito(modelo, "Bolha", Vector3.new(d, d, d), CFrame.new(0, 1.2, 0), Color3.fromRGB(77, 255, 195), Enum.Material.ForceField, { Shape = Enum.PartType.Ball, Transparency = 0.15 })
		bolha.Parent = grupo
	elseif tipo == "espinhos" then
		-- aríete alto e largo, para aparecer com a câmera atrás do carro
		local aco = Color3.fromRGB(216, 221, 226)
		local escuro = Color3.fromRGB(60, 62, 66)
		local z0 = -L / 2 - 0.6
		local barra = pecaEfeito(modelo, "Barra", Vector3.new(W * 1.25, 0.9, 0.9), CFrame.new(0, 1.0, z0), escuro, Enum.Material.DiamondPlate)
		barra.Parent = grupo
		local barra2 = pecaEfeito(modelo, "Barra2", Vector3.new(W * 1.1, 0.7, 0.7), CFrame.new(0, 2.6, z0 + 0.6), escuro, Enum.Material.DiamondPlate)
		barra2.Parent = grupo
		for _, sx in ipairs({ -1, 1 }) do
			local poste = pecaEfeito(modelo, "Poste", Vector3.new(0.6, 2.2, 0.6), CFrame.new(sx * W * 0.45, 1.8, z0 + 0.3), escuro, Enum.Material.DiamondPlate)
			poste.Parent = grupo
			-- pontas saindo pelos lados (aparecem vistas de trás)
			local lateral = pecaEfeito(modelo, "EspinhoLado", Vector3.new(3.2, 0.8, 0.8), CFrame.new(sx * (W * 0.62 + 1.4), 1.0, z0) * CFrame.Angles(math.rad(45), 0, 0), aco, Enum.Material.Metal)
			lateral.Parent = grupo
		end
		for k = -2, 2 do
			local ponta = pecaEfeito(modelo, "Espinho", Vector3.new(0.85, 0.85, 3.2), CFrame.new(k * W * 0.24, 1.0, z0 - 1.8) * CFrame.Angles(0, 0, math.rad(45)), aco, Enum.Material.Metal)
			ponta.Parent = grupo
		end
		for k = -1, 1 do
			local ponta = pecaEfeito(modelo, "EspinhoAlto", Vector3.new(0.7, 0.7, 2.6), CFrame.new(k * W * 0.3, 2.6, z0 - 1.0) * CFrame.Angles(0, 0, math.rad(45)), aco, Enum.Material.Metal)
			ponta.Parent = grupo
		end
	elseif tipo == "nitro" then
		for _, sx in ipairs({ -1, 1 }) do
			local cano = pecaEfeito(modelo, "Escape", Vector3.new(0.5, 0.5, 0.6), CFrame.new(sx * W * 0.25, -0.2, L / 2 + 0.3), Color3.fromRGB(40, 40, 44), Enum.Material.Metal)
			cano.Parent = grupo
			local fogo = Instance.new("Fire")
			fogo.Size = 4
			fogo.Heat = 0
			fogo.Color = Color3.fromRGB(63, 169, 255)
			fogo.SecondaryColor = Color3.fromRGB(255, 255, 255)
			fogo.Parent = cano
		end
	end
end

return Carros
