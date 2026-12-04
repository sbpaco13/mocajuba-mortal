-- Mocajuba Mortal (Roblox) — cria o carro de cada jogador, senta o avatar no volante e entrega a física para ele
local Players = game:GetService("Players")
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

local function longeDosOutros(sp)
	for _, m in pairs(carros) do
		if m.PrimaryPart and (m.PrimaryPart.Position - Vector3.new(sp[1] * S, 0, sp[2] * S)).Magnitude < 60 * S then
			return false
		end
	end
	return true
end

local function escolherNascimento()
	local lista = M.spawns
	for _ = 1, 40 do
		local sp = lista[math.random(1, #lista)]
		if longeDosOutros(sp) then
			return sp
		end
	end
	return lista[math.random(1, #lista)]
end

local function removerCarro(player)
	local m = carros[player]
	if m then
		m:Destroy()
		carros[player] = nil
	end
end

local function darCarro(player, character)
	removerCarro(player)
	if not workspace:GetAttribute("MapaPronto") then
		workspace:GetAttributeChangedSignal("MapaPronto"):Wait()
	end
	local humanoid = character:WaitForChild("Humanoid")
	local hrp = character:WaitForChild("HumanoidRootPart")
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
	modelo:SetAttribute("NomeCarro", C.nome)
	local sp = escolherNascimento()
	local pos = Vector3.new(sp[1] * S, ALTURA_CHASSI + 1, sp[2] * S)
	modelo:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(sp[3], 0, sp[4])))
	chassi.Anchored = true   -- espera o chão em volta chegar no aparelho do jogador antes de soltar o carro
	modelo.Parent = pastaCarros
	carros[player] = modelo
	pcall(function()
		player:RequestStreamAroundAsync(pos, 15)
	end)

	hrp.CFrame = banco.CFrame + Vector3.new(0, 3, 0)
	task.wait(0.1)
	banco:Sit(humanoid)
	task.wait(1)
	if not modelo.Parent then
		return
	end
	chassi.Anchored = false
	chassi:SetNetworkOwner(player)

	-- se o avatar sair do banco, volta a sentar
	banco:GetPropertyChangedSignal("Occupant"):Connect(function()
		if banco.Occupant == nil and modelo.Parent and humanoid.Health > 0 then
			task.wait(0.3)
			if modelo.Parent and banco.Occupant == nil then
				banco:Sit(humanoid)
				chassi:SetNetworkOwner(player)
			end
		end
	end)
	humanoid.Died:Connect(function()
		removerCarro(player)
	end)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		darCarro(player, character)
	end)
	if player.Character then
		task.spawn(darCarro, player, player.Character)
	end
end)
for _, player in ipairs(Players:GetPlayers()) do
	player.CharacterAdded:Connect(function(character)
		darCarro(player, character)
	end)
	if player.Character then
		task.spawn(darCarro, player, player.Character)
	end
end
Players.PlayerRemoving:Connect(removerCarro)
