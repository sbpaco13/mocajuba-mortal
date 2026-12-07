-- Mocajuba Mortal (Roblox) — módulo dos carros: monta os 7 conversíveis, senta o avatar, entrega a física ao jogador e mostra os efeitos (escudo, espinhos, nitro)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local M = HttpService:JSONDecode(require(ReplicatedStorage:WaitForChild("MapData")))
local S = Config.S

local pastaCarros = Instance.new("Folder")
pastaCarros.Name = "Carros"
pastaCarros.Parent = workspace

local ALTURA_CHASSI = 2.0      -- altura do centro do chassi acima do chão em repouso (igual para todos)
local carros = {}               -- [player] = model

local function solda(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = a
end

local PRETO = Color3.fromRGB(24, 25, 27)
local VIDRO = Color3.fromRGB(134, 195, 232)
local FAROL = Color3.fromRGB(255, 248, 230)
local LANTERNA = Color3.fromRGB(230, 30, 30)
local NEON, METAL, LISO = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.SmoothPlastic

-- estilo de cada carro: altura da cintura (m), inclinação do capô, saia preta, cor dos detalhes de cima e o desenho da frente/traseira
local ESTILOS = {
	eletrico = { cintura = 0.92, capo = 12, saia = 0.5, aro = Color3.fromRGB(70, 74, 80) },
	mono = { cintura = 1.08, capo = 14, saia = 0.5, aro = Color3.fromRGB(205, 208, 212) },
	suv = { cintura = 1.2, capo = 6, saia = 0.75, aro = Color3.fromRGB(60, 62, 66), cima = PRETO },
	jipe = { cintura = 1.22, capo = 2, saia = 0.7, aro = Color3.fromRGB(200, 204, 208) },
	kwid = { cintura = 1.16, capo = 8, saia = 0.75, aro = Color3.fromRGB(60, 62, 66) },
	compacto = { cintura = 1.0, capo = 10, saia = 0.5, aro = Color3.fromRGB(225, 225, 222) },
	lana = { cintura = 1.05, capo = 6, saia = 0.55, aro = Color3.fromRGB(38, 41, 44) },
}

local function montarCarro(tipo, corOpcional)
	local D = Config.CARROS[tipo] or Config.CARROS[Config.CARRO_PADRAO]
	local E = ESTILOS[tipo] or ESTILOS.lana
	local cor = corOpcional or D.cor
	local L, W, WB, R = D.comprimento * S, D.largura * S, D.entreEixos * S, D.raioRoda * S
	local chao = -ALTURA_CHASSI                     -- y do chão, relativo ao centro do chassi
	local base = chao + D.vao * S + 0.2             -- fundo da carroceria
	local cint = chao + E.cintura * S               -- topo da lateral
	local cimaCor = E.cima or PRETO

	local modelo = Instance.new("Model")
	modelo.Name = "Carro"
	modelo.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	modelo:SetAttribute("Tipo", tipo)

	-- chassi: a única peça com massa. Frente do carro = -Z (LookVector)
	local chassi = Instance.new("Part")
	chassi.Name = "Chassi"
	chassi.Size = Vector3.new(W * 0.96, 1.6, L * 0.96)
	chassi.Color = cor
	chassi.Material = LISO
	chassi.Transparency = 1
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
		p.Material = material or LISO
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
	local function cunha(nome, tamanho, cfLocal, corP, material)
		local p = peca(nome, tamanho, cfLocal, corP, material)
		local w = Instance.new("WedgePart")
		w.Name, w.Size, w.CFrame, w.Color, w.Material = nome, tamanho, p.CFrame, corP, material or LISO
		w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		w.Massless, w.CanCollide = true, false
		w.Parent = modelo
		solda(chassi, w)
		p:Destroy()
		return w
	end
	local fz, tz = -L / 2, L / 2   -- frente e traseira

	---------------------------------------------------------------- carroceria comum (conversível)
	local altCorpo = cint - (base + E.saia * S * 0.4)
	peca("Saia", Vector3.new(W * 0.98, E.saia * S, L * 0.92), CFrame.new(0, base + E.saia * S / 2, 0), PRETO)
	peca("Corpo", Vector3.new(W, altCorpo, L), CFrame.new(0, cint - altCorpo / 2, 0), cor, LISO)   -- só visual; quem bate é o chassi
	local capoL = L * 0.3
	peca("Capo", Vector3.new(W * 0.96, 0.5, capoL), CFrame.new(0, cint + 0.15, fz + capoL / 2 + 0.2) * CFrame.Angles(math.rad(-E.capo), 0, 0), cor)
	peca("Tampa", Vector3.new(W * 0.96, 0.4, L * 0.2), CFrame.new(0, cint + 0.1, tz - L * 0.1 - 0.1), cor)
	peca("Interior", Vector3.new(W * 0.86, 0.2, L * 0.4), CFrame.new(0, cint - 0.4, L * 0.08), Color3.fromRGB(40, 36, 34))
	for _, sx in ipairs({ -1, 1 }) do
		peca("Encosto", Vector3.new(W * 0.3, 1.6, 0.45), CFrame.new(sx * W * 0.2, cint + 0.4, L * 0.18) * CFrame.Angles(math.rad(10), 0, 0), Color3.fromRGB(30, 30, 32))
		peca("Retrovisor", Vector3.new(0.35, 0.45, 0.7), CFrame.new(sx * (W / 2 + 0.15), cint + 0.5, -L * 0.17), cor)
		peca("SantoAntonioPerna", Vector3.new(0.3, 1.5, 0.3), CFrame.new(sx * W * 0.39, cint + 0.9, L * 0.26), cimaCor)
	end
	peca("SantoAntonio", Vector3.new(W * 0.8, 0.3, 0.3), CFrame.new(0, cint + 1.65, L * 0.26), cimaCor)
	local pb = CFrame.new(0, cint + 0.85, -L * 0.12) * CFrame.Angles(math.rad(28), 0, 0)
	peca("ParaBrisa", Vector3.new(W * 0.84, 1.7, 0.18), pb, VIDRO, Enum.Material.Glass, { Transparency = 0.45 })
	peca("Moldura", Vector3.new(W * 0.86, 0.18, 0.24), pb * CFrame.new(0, 0.85, 0), cimaCor)

	---------------------------------------------------------------- frente e traseira de cada carro
	local yF = cint - 0.55   -- altura dos faróis
	if tipo == "eletrico" then
		-- Vôlphin GS: nariz liso e baixo, faixa de luz de ponta a ponta, sem grade
		peca("FaixaLuz", Vector3.new(W * 0.86, 0.16, 0.15), CFrame.new(0, yF + 0.1, fz - 0.05), FAROL, NEON)
		for _, sx in ipairs({ -1, 1 }) do
			peca("Farol", Vector3.new(W * 0.16, 0.3, 0.15), CFrame.new(sx * W * 0.38, yF, fz - 0.05), FAROL, NEON)
		end
		peca("Lanterna", Vector3.new(W * 0.9, 0.16, 0.15), CFrame.new(0, cint - 0.35, tz + 0.05), LANTERNA, NEON)
		peca("Difusor", Vector3.new(W * 0.7, 0.4, 0.2), CFrame.new(0, base + 0.3, tz + 0.05), PRETO)
	elseif tipo == "mono" then
		-- Brown Fit: frente curta e alta, faróis em triângulo, gradinha preta
		for _, sx in ipairs({ -1, 1 }) do
			local w = cunha("Farol", Vector3.new(0.2, 0.7, W * 0.24), CFrame.new(sx * W * 0.32, yF, fz - 0.05) * CFrame.Angles(0, sx * math.pi / 2, 0), FAROL, NEON)
			w.Name = "Farol"
			peca("Lanterna", Vector3.new(0.3, 0.9, 0.18), CFrame.new(sx * W * 0.44, cint - 0.3, tz + 0.05), LANTERNA, NEON)
		end
		peca("Grade", Vector3.new(W * 0.4, 0.35, 0.2), CFrame.new(0, yF - 0.05, fz - 0.05), PRETO)
		peca("Parachoque", Vector3.new(W * 0.98, 0.45, 0.4), CFrame.new(0, base + 0.55, fz), PRETO)
	elseif tipo == "suv" then
		-- EclaKicks: alto, saia preta grossa, arcos pretos nas rodas, luz dividida (filete em cima, farol embaixo)
		for _, sx in ipairs({ -1, 1 }) do
			peca("FileteLuz", Vector3.new(W * 0.26, 0.12, 0.15), CFrame.new(sx * W * 0.3, cint - 0.2, fz - 0.05), FAROL, NEON)
			peca("Farol", Vector3.new(W * 0.18, 0.4, 0.15), CFrame.new(sx * W * 0.34, yF - 0.35, fz - 0.05), FAROL, NEON)
			peca("Lanterna", Vector3.new(W * 0.22, 0.25, 0.15), CFrame.new(sx * W * 0.34, cint - 0.3, tz + 0.05), LANTERNA, NEON)
			for _, sz in ipairs({ -1, 1 }) do
				peca("ArcoRoda", Vector3.new(0.35, 0.5, R * 2.6), CFrame.new(sx * (W / 2 + 0.1), chao + R * 2 + 0.2, sz * WB / 2), PRETO)
			end
		end
		peca("Grade", Vector3.new(W * 0.5, 0.5, 0.2), CFrame.new(0, yF - 0.2, fz - 0.05), PRETO)
		peca("Protetor", Vector3.new(W * 0.6, 0.25, 0.25), CFrame.new(0, base + 0.25, fz - 0.05), Color3.fromRGB(190, 194, 198), METAL)
	elseif tipo == "jipe" then
		-- Renilgade: quadradão, faróis redondos, gradinha no para-choque, para-lamas pretos e estepe atrás
		for _, sx in ipairs({ -1, 1 }) do
			peca("Aro Farol", Vector3.new(0.18, 1.0, 1.0), CFrame.new(sx * W * 0.33, yF, fz - 0.06) * CFrame.Angles(0, math.pi / 2, 0), PRETO, LISO, { Shape = Enum.PartType.Cylinder })
			peca("Farol", Vector3.new(0.2, 0.72, 0.72), CFrame.new(sx * W * 0.33, yF, fz - 0.1) * CFrame.Angles(0, math.pi / 2, 0), FAROL, NEON, { Shape = Enum.PartType.Cylinder })
			peca("Lanterna", Vector3.new(0.4, 0.6, 0.18), CFrame.new(sx * W * 0.42, cint - 0.35, tz + 0.05), LANTERNA, NEON)
			for _, sz in ipairs({ -1, 1 }) do
				peca("ParaLama", Vector3.new(0.4, 0.45, R * 2.5), CFrame.new(sx * (W / 2 + 0.12), chao + R * 2 + 0.25, sz * WB / 2), PRETO)
			end
		end
		peca("Parachoque", Vector3.new(W * 1.02, 0.6, 0.5), CFrame.new(0, base + 0.5, fz), PRETO)
		for k = -2, 2 do
			peca("Fenda", Vector3.new(0.18, 0.35, 0.1), CFrame.new(k * 0.45, base + 0.55, fz - 0.27), Color3.fromRGB(70, 72, 76))
		end
		peca("Estepe", Vector3.new(0.6, 2.4, 2.4), CFrame.new(0, cint - 0.2, tz + 0.35) * CFrame.Angles(0, math.pi / 2, 0), PRETO, LISO, { Shape = Enum.PartType.Cylinder })
	elseif tipo == "kwid" then
		-- Monikwid: pequeno e alto, faróis retos com faixa preta de grade entre eles, cantoneiras pretas, protetor prata
		peca("Grade", Vector3.new(W * 0.5, 0.35, 0.15), CFrame.new(0, yF, fz - 0.05), PRETO)
		for _, sx in ipairs({ -1, 1 }) do
			peca("Farol", Vector3.new(W * 0.22, 0.3, 0.15), CFrame.new(sx * W * 0.36, yF, fz - 0.05), FAROL, NEON)
			peca("Lanterna", Vector3.new(0.35, 0.7, 0.18), CFrame.new(sx * W * 0.43, cint - 0.35, tz + 0.05), LANTERNA, NEON)
			for _, sz in ipairs({ -1, 1 }) do
				peca("ArcoRoda", Vector3.new(0.3, 0.45, R * 2.4), CFrame.new(sx * (W / 2 + 0.08), chao + R * 2 + 0.2, sz * WB / 2), PRETO)
			end
		end
		peca("Protetor", Vector3.new(W * 0.5, 0.25, 0.2), CFrame.new(0, base + 0.2, fz - 0.05), Color3.fromRGB(190, 194, 198), METAL)
	elseif tipo == "compacto" then
		-- Brunyaris: faixa preta na frente com grade em V, entradas nos cantos e faróis finos nas pontas
		peca("FaixaPreta", Vector3.new(W * 0.9, 0.5, 0.15), CFrame.new(0, yF, fz - 0.05), PRETO)
		for _, sx in ipairs({ -1, 1 }) do
			peca("Farol", Vector3.new(W * 0.2, 0.18, 0.18), CFrame.new(sx * W * 0.36, yF + 0.08, fz - 0.08), FAROL, NEON)
			peca("GradeV", Vector3.new(W * 0.26, 0.2, 0.15), CFrame.new(sx * W * 0.11, base + 0.55, fz - 0.06) * CFrame.Angles(0, 0, sx * math.rad(-18)), PRETO)
			peca("Entrada", Vector3.new(0.35, 0.6, 0.15), CFrame.new(sx * W * 0.42, base + 0.55, fz - 0.06), PRETO)
			peca("Lanterna", Vector3.new(W * 0.24, 0.2, 0.15), CFrame.new(sx * W * 0.32, cint - 0.25, tz + 0.05), LANTERNA, NEON)
		end
		peca("Aerofolio", Vector3.new(W * 0.7, 0.14, 0.7), CFrame.new(0, cint + 0.55, tz - 0.4), PRETO)
	else
		-- Lanora: faróis no capô, grade grande, barra de luz atrás e aerofólio com pezinhos
		for _, sx in ipairs({ -1, 1 }) do
			peca("Farol", Vector3.new(W * 0.2, 0.45, 0.2), CFrame.new(sx * W * 0.32, yF + 0.15, fz - 0.05), FAROL, NEON)
			peca("AerofolioPe", Vector3.new(0.2, 0.4, 0.3), CFrame.new(sx * W * 0.3, cint + 0.35, tz - L * 0.06), PRETO)
		end
		peca("Grade", Vector3.new(W * 0.5, 0.8, 0.2), CFrame.new(0, base + 0.9, fz - 0.05), PRETO)
		peca("Lanterna", Vector3.new(W * 0.62, 0.18, 0.15), CFrame.new(0, cint - 0.1, tz + 0.05), LANTERNA, NEON)
		peca("Aerofolio", Vector3.new(W * 0.8, 0.14, 0.8), CFrame.new(0, cint + 0.6, tz - L * 0.06), PRETO)
	end

	---------------------------------------------------------------- rodas: só visuais (Motor6D para o jogador girar e esterçar)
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
		roda.Material = LISO
		roda.Massless = true
		roda.CanCollide = false
		roda.CFrame = chassi.CFrame * cfMont
		roda.Parent = rodas
		local aro = Instance.new("Part")
		aro.Name = "Aro"
		aro.Shape = Enum.PartType.Cylinder
		aro.Size = Vector3.new(1.06, R * 1.15, R * 1.15)
		aro.Color = E.aro
		aro.Material = METAL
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
	banco.CFrame = chassi.CFrame * CFrame.new(-W * 0.2, cint - 1.3, L * 0.12)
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

	-- números do carro para o jogador (física) e para o servidor (dano)
	modelo:SetAttribute("NomeCarro", D.nome)
	modelo:SetAttribute("Comprimento", L)
	modelo:SetAttribute("Largura", W)
	modelo:SetAttribute("RaioRoda", R)
	modelo:SetAttribute("VelMax", D.velocidadeMax)
	modelo:SetAttribute("Acel", D.aceleracao)
	modelo:SetAttribute("Curva", D.curva)
	modelo:SetAttribute("Aderencia", D.aderencia)
	modelo:SetAttribute("Massa", D.massa)
	return modelo, chassi, banco
end

-- modelos de vitrine para a garagem (sem física, só para mostrar)
do
	local vitrine = Instance.new("Folder")
	vitrine.Name = "ModelosCarros"
	for _, tipo in ipairs(Config.ORDEM_CARROS) do
		local m = montarCarro(tipo)
		m.Name = tipo
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
			elseif d:IsA("Constraint") or d:IsA("Attachment") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
				d:Destroy()
			end
		end
		m.Parent = vitrine
	end
	vitrine.Parent = ReplicatedStorage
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

local avatarVisivel   -- definida mais abaixo (Boto)
function Carros.remover(player)
	local m = carros[player]
	if m then
		carros[player] = nil
		if m:GetAttribute("Boto") then
			avatarVisivel(player, true)
		end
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
function Carros.criar(player, sp, travado, tipo)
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

	tipo = Config.CARROS[tipo or ""] and tipo or Config.CARRO_PADRAO
	local modelo, chassi, banco = montarCarro(tipo)
	modelo.Name = "Carro_" .. player.Name
	modelo:SetAttribute("Dono", player.UserId)
	modelo:SetAttribute("NomeJogador", player.DisplayName)
	modelo:SetAttribute("Vida", Config.CARROS[tipo].vida)
	modelo:SetAttribute("VidaMax", Config.CARROS[tipo].vida)
	-- nome do jogador em cima do carro (escondido para o próprio dono)
	local placa = Instance.new("BillboardGui")
	placa.Name = "NomePlaca"
	placa.Size = UDim2.fromOffset(200, 34)
	placa.StudsOffset = Vector3.new(0, 7, 0)
	placa.MaxDistance = 300
	placa.PlayerToHideFrom = player
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Text = player.DisplayName
	t.Parent = placa
	placa.Parent = chassi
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
		-- carro de bot: a física fica no servidor
		chassi:SetNetworkOwner((typeof(player) == "Instance") and player or nil)
	end
end

-- piloto dos bots: bonequinho simples sentado no banco (cabeça, tronco, braços e boné)
local PELES = { Color3.fromRGB(241, 194, 150), Color3.fromRGB(198, 140, 96), Color3.fromRGB(141, 92, 60), Color3.fromRGB(224, 172, 128) }
local function montarPiloto(modelo, banco, corBone, corCamisa)
	local function p(nome, tam, cfLocal, cor, forma, material)
		local x = Instance.new("Part")
		x.Name = nome
		x.Size = tam
		x.CFrame = banco.CFrame * cfLocal
		x.Color = cor
		x.Material = material or LISO
		x.TopSurface, x.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		x.Massless, x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = true, false, false, false, false
		if forma then
			x.Shape = forma
		end
		x.Parent = modelo
		solda(banco, x)
		return x
	end
	local pele = PELES[math.random(1, #PELES)]
	p("PilotoTronco", Vector3.new(2, 2, 1), CFrame.new(0, 1.3, 0.1), corCamisa)
	for _, sx in ipairs({ -1, 1 }) do   -- braços esticados até o volante
		p("PilotoBraco", Vector3.new(0.6, 0.6, 1.9), CFrame.new(sx * 0.85, 1.65, -0.75) * CFrame.Angles(math.rad(-18), 0, 0), corCamisa)
		p("PilotoMao", Vector3.new(0.55, 0.55, 0.55), CFrame.new(sx * 0.7, 1.35, -1.65), pele)
	end
	p("PilotoCabeca", Vector3.new(1.5, 1.5, 1.5), CFrame.new(0, 3.0, 0.05), pele, Enum.PartType.Ball)
	p("PilotoOculos", Vector3.new(1.2, 0.3, 0.2), CFrame.new(0, 3.1, -0.68), Color3.fromRGB(20, 20, 22))
	p("PilotoBone", Vector3.new(1.55, 0.45, 1.55), CFrame.new(0, 3.58, 0.05), corBone)
	p("PilotoAba", Vector3.new(1.3, 0.14, 0.8), CFrame.new(0, 3.4, -0.8), corBone)
end

-- carro de bot: igual ao do jogador, sem avatar (o servidor dirige)
function Carros.criarBot(bot, sp, travado, tipo, corCamisa)
	Carros.remover(bot)
	tipo = Config.CARROS[tipo or ""] and tipo or Config.CARRO_PADRAO
	local modelo, chassi, banco = montarCarro(tipo)
	modelo.Name = "Carro_" .. bot.Name
	modelo:SetAttribute("Dono", bot.UserId)
	modelo:SetAttribute("Bot", true)
	modelo:SetAttribute("NomeJogador", bot.DisplayName)
	modelo:SetAttribute("Vida", Config.CARROS[tipo].vida)
	modelo:SetAttribute("VidaMax", Config.CARROS[tipo].vida)
	modelo:SetAttribute("Volante", 0)
	local camisa = corCamisa or Color3.fromRGB(240, 240, 236)
	montarPiloto(modelo, banco, camisa:Lerp(Color3.new(0, 0, 0), 0.25), camisa)
	local placa = Instance.new("BillboardGui")
	placa.Name = "NomePlaca"
	placa.Size = UDim2.fromOffset(200, 34)
	placa.StudsOffset = Vector3.new(0, 7, 0)
	placa.MaxDistance = 300
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 226, 180)
	t.TextStrokeTransparency = 0.3
	t.Text = bot.DisplayName
	t.Parent = placa
	placa.Parent = chassi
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
	carros[bot] = modelo
	if not travado then
		Carros.soltar(modelo, bot)
	end
	return modelo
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
	local L, W = modelo:GetAttribute("Comprimento") or 14, modelo:GetAttribute("Largura") or 6.4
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

---------------------------------------------------------------- Boto cor-de-rosa: quem junta MO·CA·JU·BA vira um boto de verdade sobre rodas (com chapéu panamá)
local ROSA = Color3.fromRGB(255, 143, 199)
local BARRIGA = Color3.fromRGB(255, 208, 230)
local OLHO = Color3.fromRGB(26, 16, 22)

-- some o avatar do jogador (quem dirige agora é o boto); volta quando o carro é removido
function avatarVisivel(player, visivel)
	local ch = (typeof(player) == "Instance" and player:IsA("Player")) and (player :: Player).Character
	if not ch then
		return
	end
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			if not visivel then
				if d:GetAttribute("TranspOrig") == nil then
					d:SetAttribute("TranspOrig", d.Transparency)
				end
				d.Transparency = 1
			elseif d:GetAttribute("TranspOrig") ~= nil then
				d.Transparency = d:GetAttribute("TranspOrig")
				d:SetAttribute("TranspOrig", nil)
			end
		elseif d:IsA("Decal") then
			if not visivel then
				if d:GetAttribute("TranspOrig") == nil then
					d:SetAttribute("TranspOrig", d.Transparency)
				end
				d.Transparency = 1
			elseif d:GetAttribute("TranspOrig") ~= nil then
				d.Transparency = d:GetAttribute("TranspOrig")
				d:SetAttribute("TranspOrig", nil)
			end
		end
	end
end

function Carros.virarBoto(modelo, player)
	if modelo:GetAttribute("Boto") or not modelo.PrimaryPart then
		return
	end
	modelo:SetAttribute("Boto", true)
	local chassi = modelo.PrimaryPart
	-- some a carroceria (ficam as rodas)
	for _, d in ipairs(modelo:GetDescendants()) do
		if d:IsA("BasePart") and d ~= chassi and not d:IsDescendantOf(modelo:FindFirstChild("Rodas")) and not d:IsA("VehicleSeat") then
			d.Transparency = 1
		elseif d:IsA("SurfaceGui") then
			d.Enabled = false
		elseif d:IsA("SpotLight") or d:IsA("PointLight") then
			d.Enabled = false
		end
	end
	local Lm = (modelo:GetAttribute("Comprimento") or 14) / S
	local Wm = (modelo:GetAttribute("Largura") or 6.4) / S
	local wr = (modelo:GetAttribute("RaioRoda") or 1.2) / S
	local grupo = Instance.new("Model")
	grupo.Name = "Boto"
	grupo.Parent = modelo
	-- medidas em metros (frente do carro = -Z); y medido do chão
	local chaoY = -ALTURA_CHASSI
	local function b(nome, tam, x, y, z, cor, forma, giro)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tam * S
		p.CFrame = chassi.CFrame * CFrame.new(x * S, chaoY + y * S, z * S) * (giro or CFrame.new())
		p.Color = cor
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Massless, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		if forma == "elipse" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		elseif forma == "cilindro" then
			p.Shape = Enum.PartType.Cylinder
		elseif forma == "cunha" then
			local w = Instance.new("WedgePart")
			w.Name, w.Size, w.CFrame, w.Color, w.Material = p.Name, p.Size, p.CFrame, p.Color, p.Material
			w.Massless, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
			p:Destroy()
			p = w
		end
		p.Parent = grupo
		solda(chassi, p)
		return p
	end
	local r = math.min(0.85, Wm * 0.46)          -- raio do corpo
	local len = Lm + 0.3
	local cy = wr + 0.5                           -- altura do meio do corpo
	local zF = -len / 2                           -- ponta da frente
	-- corpo: mais gordo na frente, afinando para a cauda; barriga clara por baixo
	b("Corpo", Vector3.new(2 * r, 1.64 * r, len * 0.74), 0, cy, -len * 0.08, ROSA, "elipse")
	b("Lombo", Vector3.new(1.35 * r, 1.15 * r, len * 0.62), 0, cy + 0.06, len * 0.2, ROSA, "elipse")
	b("Barriga", Vector3.new(1.84 * r, 1.3 * r, len * 0.66), 0, cy - 0.24 * r, -len * 0.06, BARRIGA, "elipse")
	-- testa redonda (melão), bico e olhos
	local zCab = zF + 0.55
	b("Testa", Vector3.new(1.45 * r, 1.3 * r, 1.6 * r), 0, cy + 0.12, zCab, ROSA, "elipse")
	b("Bico", Vector3.new(0.36, 0.3, 1.1), 0, cy - 0.1, zF - 0.05, ROSA, "elipse")
	b("BicoBaixo", Vector3.new(0.3, 0.2, 0.95), 0, cy - 0.22, zF + 0.02, BARRIGA, "elipse")
	for _, sx in ipairs({ -1, 1 }) do
		b("Olho", Vector3.new(0.17, 0.17, 0.17), sx * r * 0.66, cy + 0.06, zCab - 0.12, OLHO, "elipse")
		b("Brilho", Vector3.new(0.06, 0.06, 0.06), sx * r * 0.7, cy + 0.1, zCab - 0.17, Color3.new(1, 1, 1), "elipse")
		-- sorriso: risquinho escuro do bico subindo para a bochecha
		b("Sorriso", Vector3.new(0.04, 0.04, 0.5), sx * 0.17, cy - 0.15, zF + 0.3, OLHO, nil, CFrame.Angles(math.rad(-12), sx * math.rad(-8), 0))
		-- nadadeiras do peito
		b("Nadadeira", Vector3.new(0.9, 0.08, 0.5), sx * (r * 0.95 + 0.25), cy - 0.25, zF + 1.25, ROSA, "elipse", CFrame.Angles(0, sx * math.rad(25), sx * math.rad(-25)))
	end
	-- barbatana das costas (baixa e comprida)
	b("Barbatana", Vector3.new(0.12, 0.5, 1.0), 0, cy + r * 0.78 + 0.2, len * 0.1, ROSA, "cunha")
	-- cauda: talo e as duas pontas abertas na horizontal
	b("Talo", Vector3.new(0.45, 0.4, 0.8), 0, cy + 0.08, len / 2 - 0.1, ROSA, "elipse")
	for _, sx in ipairs({ -1, 1 }) do
		b("Cauda", Vector3.new(0.9, 0.08, 0.45), sx * 0.42, cy + 0.1, len / 2 + 0.25, ROSA, "elipse", CFrame.Angles(0, sx * math.rad(-32), 0))
	end
	-- chapéu panamá branco com fita preta
	local hY = cy + 0.12 + 1.3 * r / 2 - 0.08
	local palha, fita = Color3.fromRGB(246, 243, 234), Color3.fromRGB(27, 27, 27)
	local deitado = CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, 0)
	local inclina = CFrame.Angles(math.rad(-8), 0, math.rad(4))
	b("Aba", Vector3.new(0.05, 1.45, 1.35), 0, hY, zCab + 0.05, palha, "cilindro", inclina * deitado)
	b("Copa", Vector3.new(0.42, 0.84, 0.76), 0, hY + 0.22, zCab + 0.05, palha, "cilindro", inclina * deitado)
	b("Fita", Vector3.new(0.11, 0.87, 0.79), 0, hY + 0.08, zCab + 0.05, fita, "cilindro", inclina * deitado)
	b("Topo", Vector3.new(0.74, 0.2, 0.68), 0, hY + 0.43, zCab + 0.05, palha, "elipse", inclina)
	avatarVisivel(player, false)
end

function Carros.avatarVisivel(player, visivel)
	avatarVisivel(player, visivel)
end

return Carros
