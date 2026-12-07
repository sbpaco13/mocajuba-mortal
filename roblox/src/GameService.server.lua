-- Mocajuba Mortal (Roblox) — regras da partida: vida, batidas, armas, itens, zona de fumaça e rodadas
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local M = HttpService:JSONDecode(require(ReplicatedStorage:WaitForChild("MapData")))
local Carros = require(script.Parent:WaitForChild("Carros"))
local Bots = require(script.Parent:WaitForChild("Bots"))
local S = Config.S

---------------------------------------------------------------- canais de comunicação com os jogadores
local pastaRemotos = Instance.new("Folder")
pastaRemotos.Name = "Remotos"
local function remoto(nome)
	local r = Instance.new("RemoteEvent")
	r.Name = nome
	r.Parent = pastaRemotos
	return r
end
local rAtirar = remoto("Atirar")       -- jogador → servidor: apertou/soltou o botão de usar a arma
local rBatida = remoto("Batida")       -- jogador → servidor: o próprio carro bateu (ou caiu na água)
local rFeed = remoto("Feed")           -- servidor → todos: quem destruiu quem
local rAviso = remoto("Aviso")         -- servidor → jogador(es): aviso grande no meio da tela
local rToast = remoto("Toast")         -- servidor → jogador: aviso pequeno (item pegado)
local rEmpurrao = remoto("Empurrao")   -- servidor → dono do carro: empurrão de explosão
local rEscolher = remoto("EscolherCarro")   -- jogador → servidor: carro escolhido na garagem
local rSom = remoto("Som")             -- servidor → aparelhos: toque este som (nome, posição, volume)
local rPronto = remoto("Pronto")       -- jogador → servidor: escolhi o carro na garagem (apertou PRONTO)
local rPular = remoto("Pular")         -- jogador (já destruído) → servidor: pular para a próxima partida
local pedidoPular = false
local rSilabas = remoto("Silabas")     -- servidor → jogador: onde estão as sílabas MO·CA·JU·BA dele
pastaRemotos.Parent = ReplicatedStorage

local zona = Instance.new("Folder")
zona.Name = "Zona"
zona:SetAttribute("Ativa", false)
zona.Parent = workspace
local pastaArmas = Instance.new("Folder")
pastaArmas.Name = "Armas"
pastaArmas.Parent = workspace
local pastaItens = Instance.new("Folder")
pastaItens.Name = "Itens"
pastaItens.Parent = workspace

workspace:SetAttribute("Estado", "espera")
workspace:SetAttribute("Modo", "treino")
workspace:SetAttribute("Vivos", 0)

local function definirEstado(e)
	workspace:SetAttribute("Estado", e)
end
local function estado()
	return workspace:GetAttribute("Estado")
end

---------------------------------------------------------------- utilidades
local function donoDe(m)
	return Players:GetPlayerByUserId(m:GetAttribute("Dono") or 0)
end
local function nomeDe(m)
	return m:GetAttribute("NomeJogador") or "?"
end
local function vivo(m)
	return m and m.Parent and m.PrimaryPart and not m:GetAttribute("Morto")
end
local function carrosVivos()
	local t = {}
	for _, m in pairs(Carros.lista) do
		if vivo(m) then
			table.insert(t, m)
		end
	end
	return t
end
local function carroDaPeca(p)
	while p and p.Parent do
		if p.Parent == Carros.pasta then
			return p
		end
		p = p.Parent
	end
	return nil
end
local function chao(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- placar do Roblox (aparece na lista de jogadores)
local function placar(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local v = Instance.new("IntValue")
	v.Name = "Vitórias"
	v.Parent = ls
	local d = Instance.new("IntValue")
	d.Name = "Destruições"
	d.Parent = ls
	ls.Parent = player
end
local function somarPlacar(player, campo)
	local ls = player and player:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild(campo)
	if v then
		v.Value += 1
	end
end

---------------------------------------------------------------- zona de fumaça
local Z = { ativa = false, t = 0, x = 0, z = 0, R0 = 1000, k = 1, r = 1e9, prox = 1e9, etapa = 1, fase = "espera", resta = 0 }
local function centroZona()
	local xs0, xs1, zs0, zs1 = math.huge, -math.huge, math.huge, -math.huge
	for _, sp in ipairs(M.spawns) do
		xs0, xs1 = math.min(xs0, sp[1]), math.max(xs1, sp[1])
		zs0, zs1 = math.min(zs0, sp[2]), math.max(zs1, sp[2])
	end
	local mx, mz = (xs0 + xs1) / 2, (zs0 + zs1) / 2
	local perto = {}
	for _, sp in ipairs(M.spawns) do
		if math.sqrt((sp[1] - mx) ^ 2 + (sp[2] - mz) ^ 2) < 200 then
			table.insert(perto, sp)
		end
	end
	local sp = (#perto > 0 and perto or M.spawns)[math.random(1, #perto > 0 and #perto or #M.spawns)]
	return sp[1], sp[2]
end
local function iniciarZona(n)
	local cx, cz = centroZona()
	local b = M.b
	local R0 = 0
	for _, q in ipairs({ { b.x0, b.z0 }, { b.x1, b.z0 }, { b.x0, b.z1 }, { b.x1, b.z1 } }) do
		R0 = math.max(R0, math.sqrt((q[1] - cx) ^ 2 + (q[2] - cz) ^ 2))
	end
	Z.ativa, Z.t, Z.x, Z.z, Z.R0 = true, 0, cx, cz, R0 + 20
	Z.k = (n <= 3 and n > 1) and 0.7 or (n <= 5 and n > 1) and 0.85 or 1   -- com poucos carros a fumaça fecha mais rápido
	Z.r, Z.prox, Z.etapa, Z.fase, Z.resta = Z.R0, Config.ZONA.etapas[1][3], 1, "espera", Config.ZONA.etapas[1][1] * Z.k
	Z.faseAnt, Z.etapaAnt, Z.danoT = "", 0, 0
end
local function dentroZona(x, z, margem)
	if not Z.ativa then
		return true
	end
	return math.sqrt((x - Z.x) ^ 2 + (z - Z.z) ^ 2) < math.max(15, math.min(Z.r, Z.prox) - (margem or 8))
end
local function calcularZona()
	local t, pr = Z.t, Z.R0
	for i, e in ipairs(Config.ZONA.etapas) do
		local w, sd, R = e[1] * Z.k, e[2] * Z.k, e[3]
		if t < w then
			Z.r, Z.etapa, Z.fase, Z.resta, Z.prox = pr, i, "espera", w - t, R
			return
		end
		t -= w
		if t < sd then
			local u = t / sd
			Z.r, Z.etapa, Z.fase, Z.resta, Z.prox = pr + (R - pr) * (u * u * (3 - 2 * u)), i, "fechando", sd - t, R
			return
		end
		t -= sd
		pr = R
	end
	Z.r, Z.etapa, Z.fase, Z.resta, Z.prox = 0, #Config.ZONA.etapas, "total", 0, 0
end
local function publicarZona()
	zona:SetAttribute("Ativa", Z.ativa)
	zona:SetAttribute("X", Z.x)
	zona:SetAttribute("Z", Z.z)
	zona:SetAttribute("Raio", Z.r)
	zona:SetAttribute("Proximo", Z.prox)
	zona:SetAttribute("Fase", Z.fase)
	zona:SetAttribute("Restante", Z.resta)
end

---------------------------------------------------------------- vida, dano e destruição
local ultimoGolpe = {}   -- [carro] = { autor, causa, t }
local ICONE = { zona = "🔥", batida = "💥", metralhadora = "🔫", foguete = "🚀", mina = "💣", rio = "🌊", lago = "🌊" }
local morrer

local function dano(m, valor, autor, causa)
	if not vivo(m) or estado() ~= "jogo" or valor <= 0 then
		return
	end
	if causa ~= "zona" and (m:GetAttribute("Escudo") or 0) > 0 then
		return
	end
	-- bot machucando gente: dano reduzido (as crianças têm que ter chance)
	if autor and autor ~= m and autor:GetAttribute("Bot") and not m:GetAttribute("Bot") then
		valor *= Config.BOTS.danoEmGente or 1
	end
	if autor and autor ~= m then
		ultimoGolpe[m] = { autor = autor, causa = causa, t = os.clock() }
	end
	local v = (m:GetAttribute("Vida") or 0) - valor
	m:SetAttribute("Vida", math.max(0, v))
	m:SetAttribute("Golpe", os.clock())
	if v <= 0 then
		morrer(m, causa)
	end
end

local function som(nome, pos, vol)
	rSom:FireAllClients(nome, pos, vol)
end

local function explosao(pos, raioM, valor, autor, causa)
	som("explosao", pos, math.clamp(raioM / 6.5, 0.6, 1.2))
	local e = Instance.new("Explosion")
	e.Position = pos
	e.BlastRadius = raioM * S * 0.8
	e.BlastPressure = 0
	e.DestroyJointRadiusPercent = 0
	e.ExplosionType = Enum.ExplosionType.NoCraters
	e.Parent = workspace
	for _, m in ipairs(carrosVivos()) do
		local d = chao(m.PrimaryPart.Position - pos)
		local dist = d.Magnitude / S
		if dist < raioM then
			local k = 1 - dist / raioM
			dano(m, valor * k ^ 0.6, autor, causa)
			local dono = donoDe(m)
			if vivo(m) then
				local dir = dist > 0.1 and d.Unit or Vector3.new(0, 0, 1)
				local dv = (dir * 18 * k + Vector3.new(0, 6 * k, 0)) * S / (m:GetAttribute("Massa") or 1)
				if dono then
					rEmpurrao:FireClient(dono, dv)
				elseif m:GetAttribute("Bot") then   -- carro de bot: a física é aqui no servidor
					m.PrimaryPart:ApplyImpulse(dv * m.PrimaryPart.AssemblyMass)
				end
			end
		end
	end
end

local respawnar
-- garagem: carro escolhido por cada jogador
local escolhas = {}
local function tipoDe(player)
	return escolhas[player] or Config.CARRO_PADRAO
end
morrer = function(m, causa)
	if m:GetAttribute("Morto") then
		return
	end
	m:SetAttribute("Morto", true)
	m:SetAttribute("Vida", 0)
	local g = ultimoGolpe[m]
	local matador = (g and os.clock() - g.t < 6) and g.autor or nil   -- quem acertou nos últimos 6 s leva a destruição
	local causaFinal = (matador and g) and g.causa or causa
	local nome = nomeDe(m)
	if matador and matador ~= m then
		m:SetAttribute("Matador", matador.Name)   -- o espectador começa assistindo quem destruiu
		rFeed:FireAllClients(("%s %s %s"):format(nomeDe(matador), ICONE[causaFinal] or "💥", nome))
		somarPlacar(donoDe(matador), "Destruições")
	else
		local txt = causa == "zona" and "sumiu na fumaça 🔥" or causa == "rio" and "caiu no Tocantins 🌊" or causa == "lago" and "caiu no lago 🌊"
			or causa == "mina" and "pisou na própria bomba 💣" or causa == "foguete" and "foi pego pelo próprio míssil 🚀" or "bateu demais 💥"
		rFeed:FireAllClients(nome .. " " .. txt)
	end
	local dono = donoDe(m)
	if dono then
		local porQuem = (matador and matador ~= m) and ("destruído por " .. nomeDe(matador)) or (causa == "zona" and "ficou na fumaça" or (causa == "rio" or causa == "lago") and "caiu na água"
			or (causa == "mina" or causa == "foguete") and "a própria arma te pegou" or "bateu demais")
		if workspace:GetAttribute("Modo") == "batalha" then
			porQuem ..= ("  ·  %dº lugar"):format(#carrosVivos() + 1)
		end
		rAviso:FireClient(dono, "💥 ELIMINADO", porQuem)
	end
	-- carcaça queimada: escurece, pega fogo e some depois de alguns segundos
	local ch = m.PrimaryPart
	explosao(ch.Position, 3, 0, nil, "batida")
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			d.Color = d.Color:Lerp(Color3.fromRGB(25, 22, 20), 0.75)
			if d.Material == Enum.Material.Neon then
				d.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	for tipo in pairs({ escudo = 1, espinhos = 1, nitro = 1 }) do
		Carros.efeito(m, tipo, false)
	end
	local fogo = Instance.new("Fire")
	fogo.Size = 9
	fogo.Parent = ch
	local fumaca = Instance.new("Smoke")
	fumaca.Color = Color3.fromRGB(40, 36, 34)
	fumaca.Size = 6
	fumaca.RiseVelocity = 8
	fumaca.Parent = ch
	task.delay(3.5, function()
		if dono and Carros.de(dono) == m then
			if workspace:GetAttribute("Modo") ~= "treino" then
				Carros.remover(dono)
				Carros.mandarParaCamarote(dono)
			end   -- no treino a carcaça fica até a próxima partida começar
		elseif m.Parent then
			m:Destroy()
		end
	end)
end

respawnar = function(player)
	if not player.Parent then
		return
	end
	local sp = Carros.escolherNascimento(function(x, z)
		return dentroZona(x, z, 20)
	end)
	task.spawn(Carros.criar, player, sp, false, tipoDe(player))
end

---------------------------------------------------------------- garagem: carro escolhido por cada jogador
rEscolher.OnServerEvent:Connect(function(player, tipo)
	if type(tipo) ~= "string" or not Config.CARROS[tipo] then
		return
	end
	escolhas[player] = tipo
	player:SetAttribute("Carro", tipo)
	-- no treino troca na hora; na batalha vale a partir da próxima partida
	if workspace:GetAttribute("Modo") == "treino" and estado() == "jogo" then
		local m = Carros.de(player)
		if not m or m:GetAttribute("Tipo") ~= tipo then
			respawnar(player)
		end
	else
		rToast:FireClient(player, "🚗 " .. Config.CARROS[tipo].nome .. " na próxima partida")
	end
end)

---------------------------------------------------------------- batidas e quedas na água (cada jogador avisa sobre o próprio carro)
local ultimaBatida = {}
local function suave(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function processarBatida(m, id, tipo, a, b, c, outro)
	if not vivo(m) or estado() ~= "jogo" then
		return
	end
	if tipo == "agua" then
		som("agua", m.PrimaryPart.Position, 1)
		dano(m, 9999, nil, a == "lago" and "lago" or "rio")
		return
	end
	if type(a) ~= "number" or type(b) ~= "number" or a ~= a or b ~= b then
		return
	end
	local chave = tostring(id) .. "|" .. tostring(outro)
	if ultimaBatida[chave] and os.clock() - ultimaBatida[chave] < 0.3 then
		return
	end
	ultimaBatida[chave] = os.clock()
	local massa = m:GetAttribute("Massa") or 1
	local esp = (m:GetAttribute("Espinhos") or 0) > 0
	if tipo == "carro" and typeof(outro) == "Instance" and outro.Parent == Carros.pasta and outro ~= m then
		-- a = velocidade com que eu ia na direção do outro (m/s), b = velocidade relativa, c = quanto a minha frente apontava para ele
		local atk = math.clamp(a, 0, 60)
		local kv = suave((math.clamp(b, 0, 80) - 4) / 12)
		local frente = math.clamp(type(c) == "number" and c or 0, 0, 1)
		local noOutro = atk * kv * massa * (0.55 + 0.6 * frente) * (esp and 2.3 or 1)
		local emMim = esp and 0 or atk * kv * massa * 0.18
		local forca = math.clamp(b / 30, 0.15, 1)
		som("impacto", m.PrimaryPart.Position, forca)
		if forca > 0.5 then
			som("lataria", m.PrimaryPart.Position, 1)
		end
		if noOutro > 2.5 then
			dano(outro, noOutro, m, "batida")
		end
		if emMim > 2.5 then
			dano(m, emMim, nil, "batida")
		end
	elseif tipo == "parede" then
		local dv = math.clamp(a, 0, 60)
		local valor = dv * suave((dv - 4) / 12)
		som(valor > 2.5 and "impacto" or "raspao", m.PrimaryPart.Position, math.clamp(dv / 30, 0.15, 1))
		if valor > 2.5 then
			dano(m, valor, nil, "batida")
		end
	end
end
rBatida.OnServerEvent:Connect(function(player, tipo, a, b, c, outro)
	processarBatida(Carros.de(player), player.UserId, tipo, a, b, c, outro)
end)

-- míssil de metal com bico vermelho, duas faixas amarelas e quatro aletas (em pé, bico para cima)
local function desenharMissil(add, k)
	local empe = CFrame.Angles(0, 0, math.pi / 2)
	local CIL, BOLA = Enum.PartType.Cylinder, Enum.PartType.Ball
	local aco = Color3.fromRGB(112, 118, 126)
	local amarelo = Color3.fromRGB(240, 200, 40)
	local vermelho = Color3.fromRGB(225, 40, 32)
	local aleta = Color3.fromRGB(104, 122, 146)
	local function cil(comp, diam, y, cor, mat)
		add(Vector3.new(comp, diam, diam) * k, CFrame.new(0, y * k, 0) * empe, cor, mat or Enum.Material.Metal, CIL)
	end
	cil(4.0, 1.8, 0, aco)                    -- corpo
	cil(0.6, 1.6, 2.3, aco)                  -- frente afinando
	cil(0.5, 1.3, 2.85, aco)
	cil(0.4, 1.0, 3.3, aco)
	cil(0.35, 0.7, 3.65, vermelho, Enum.Material.SmoothPlastic)   -- bico vermelho
	add(Vector3.new(0.5, 0.5, 0.5) * k, CFrame.new(0, 3.85 * k, 0), vermelho, Enum.Material.SmoothPlastic, BOLA)
	cil(0.45, 1.86, 1.0, amarelo, Enum.Material.SmoothPlastic)    -- faixas amarelas
	cil(0.45, 1.86, 0.1, amarelo, Enum.Material.SmoothPlastic)
	cil(0.5, 1.5, -2.25, aco)                -- cauda afinando
	cil(0.5, 1.1, -2.75, aco)
	cil(0.4, 0.8, -3.2, aco)
	for i = 0, 3 do   -- aletas
		add(Vector3.new(0.14, 1.7, 1.2) * k, CFrame.Angles(0, math.pi / 4 + i * math.pi / 2, 0) * CFrame.new(0, -2.8 * k, 1.05 * k), aleta, Enum.Material.Metal)
	end
end

---------------------------------------------------------------- armas
local segurando = {}     -- [player] = botão apertado
local recarga = {}       -- [carro] = tempo até poder atirar de novo
local foguetes = {}
local minas = {}
local lado = {}

local function paramsTiro(atirador)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local lista = { atirador, pastaArmas, pastaItens }
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then
			table.insert(lista, pl.Character)
		end
	end
	p.FilterDescendantsInstances = lista
	return p
end

local function rastro(a, b, cor, largura, vida)
	local d = (b - a).Magnitude
	if d < 0.1 then
		return
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = cor
	p.Size = Vector3.new(largura, largura, d)
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	p.Parent = pastaArmas
	Debris:AddItem(p, vida)
end

local function tiroMetralhadora(m)
	local ch = m.PrimaryPart
	lado[m] = -(lado[m] or 1)
	local cf = ch.CFrame
	local origem = (cf * CFrame.new(lado[m] * 1.6, 1.4, -(m:GetAttribute("Comprimento") or 14) / 2 - 1)).Position
	local dir = (cf * CFrame.Angles(0, (math.random() - 0.5) * 0.05, 0)).LookVector
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	local alcance = 90 * S
	local res = workspace:Raycast(origem, dir * alcance, paramsTiro(m))
	local fim = res and res.Position or (origem + dir * alcance)
	rastro(origem, fim, Color3.fromRGB(255, 233, 160), 0.25, 0.06)
	som("tiro", origem)
	if res then
		local alvo = carroDaPeca(res.Instance)
		if alvo and alvo ~= m then
			dano(alvo, Config.DANO.bala, m, "metralhadora")
			som("ting", res.Position)
		end
		local faisca = Instance.new("Part")
		faisca.Anchored, faisca.CanCollide, faisca.CanQuery = true, false, false
		faisca.Shape = Enum.PartType.Ball
		faisca.Material = Enum.Material.Neon
		faisca.Color = Color3.fromRGB(255, 210, 122)
		faisca.Size = Vector3.new(1, 1, 1)
		faisca.Position = res.Position
		faisca.Parent = pastaArmas
		Debris:AddItem(faisca, 0.07)
	end
end

local function lancarFoguete(m)
	local ch = m.PrimaryPart
	som("foguete", ch.Position)
	local cf = ch.CFrame
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit
	local pos = (cf * CFrame.new(0, 1.8, -(m:GetAttribute("Comprimento") or 14) / 2 - 2)).Position
	-- míssil montado em pé (bico para cima) e depois deitado na direção do voo
	local mod = Instance.new("Model")
	mod.Name = "Missil"
	local function peca(tam, cfl, cor, mat, forma)
		local x = Instance.new("Part")
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = true, false, false, false, false
		x.Size, x.CFrame, x.Color, x.Material = tam, cfl, cor, mat
		if forma then
			x.Shape = forma
		end
		x.Parent = mod
		return x
	end
	local corpo
	desenharMissil(function(tam, cfl, c, mat, forma)
		local x = peca(tam, cfl, c, mat, forma)
		corpo = corpo or x
	end, 0.8)
	local raiz = Instance.new("Part")
	raiz.Anchored, raiz.CanCollide, raiz.CanQuery, raiz.CanTouch = true, false, false, false
	raiz.Transparency = 1
	raiz.Size = Vector3.new(0.2, 0.2, 0.2)
	raiz.CFrame = CFrame.Angles(math.pi / 2, 0, 0)   -- frente da raiz (-Z) = bico do míssil (+Y)
	raiz.Parent = mod
	mod.PrimaryPart = raiz
	local fogo = Instance.new("Fire")
	fogo.Size = 3
	fogo.Heat = 0
	fogo.Parent = corpo
	local fumaca = Instance.new("Smoke")
	fumaca.Size = 2
	fumaca.Opacity = 0.25
	fumaca.RiseVelocity = 1
	fumaca.Color = Color3.fromRGB(184, 178, 170)
	fumaca.Parent = corpo
	mod:PivotTo(CFrame.lookAt(pos, pos + look))
	mod.Parent = pastaArmas
	local vel = math.max(0, ch.AssemblyLinearVelocity:Dot(look))
	table.insert(foguetes, { parte = mod, pos = pos, ang = math.atan2(-look.X, -look.Z), vel = 70 * S + vel, vida = 2.6, dono = m })
end

local function soltarMina(m)
	local ch = m.PrimaryPart
	som("mina", ch.Position)
	local cf = ch.CFrame
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit
	local pos = Vector3.new(ch.Position.X, 0.55, ch.Position.Z) - look * ((m:GetAttribute("Comprimento") or 14) / 2 + 6)
	-- bomba redonda no chão, com o pavio aceso piscando
	local function peca(tam, cf, cor, mat, forma)
		local x = Instance.new("Part")
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch = true, false, false, false
		x.Size, x.CFrame, x.Color, x.Material = tam, cf, cor, mat
		if forma then
			x.Shape = forma
		end
		return x
	end
	local centro = Vector3.new(pos.X, 1.5, pos.Z)
	local corpo = peca(Vector3.new(3, 3, 3), CFrame.new(centro), Color3.fromRGB(28, 28, 32), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	local tampa = CFrame.new(centro) * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(-25))
	peca(Vector3.new(0.8, 1.1, 1.1), tampa * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(60, 60, 66), Enum.Material.Metal, Enum.PartType.Cylinder).Parent = corpo
	peca(Vector3.new(0.25, 1.1, 0.25), tampa * CFrame.new(0, 1.0, 0), Color3.fromRGB(205, 180, 130), Enum.Material.Fabric).Parent = corpo
	-- ponta do pavio: peça invisível que só carrega a luz piscando e as faíscas
	local luz = peca(Vector3.new(0.4, 0.4, 0.4), tampa * CFrame.new(0, 1.6, 0), Color3.fromRGB(255, 210, 70), Enum.Material.Neon, Enum.PartType.Ball)
	luz.Transparency = 1
	luz.Name = "Luz"
	luz.Parent = corpo
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 160, 50)
	pl.Range = 10
	pl.Brightness = 2.5
	pl.Parent = luz
	local faisca = Instance.new("Sparkles")
	faisca.SparkleColor = Color3.fromRGB(255, 200, 80)
	faisca.Parent = luz
	corpo.Name = "Mina"
	corpo.Parent = pastaArmas
	table.insert(minas, { parte = corpo, pos = pos, dono = m, nasceu = os.clock() })
end

local function usarArma(player)
	local m = Carros.de(player)
	if not vivo(m) or estado() ~= "jogo" then
		return
	end
	local arma = m:GetAttribute("Arma")
	if arma == "" or (recarga[m] or 0) > 0 then
		return
	end
	if arma == "foguete" then
		recarga[m] = 0.9
		lancarFoguete(m)
	elseif arma == "minas" then
		recarga[m] = 0.45
		soltarMina(m)
	else
		return
	end
	local mun = (m:GetAttribute("Municao") or 0) - 1
	m:SetAttribute("Municao", mun)
	if mun <= 0 then
		m:SetAttribute("Arma", "")
		m:SetAttribute("ArmaTempo", 0)
	end
end

rAtirar.OnServerEvent:Connect(function(player, apertado)
	segurando[player] = apertado == true
	if apertado == true then
		usarArma(player)
	end
end)

local function atualizarArmas(dt)
	for player, m in pairs(Carros.lista) do
		if vivo(m) and estado() == "jogo" then
			recarga[m] = math.max(0, (recarga[m] or 0) - dt)
			if m:GetAttribute("Arma") == "metralhadora" and segurando[player] and recarga[m] <= 0 then
				recarga[m] = 0.1
				tiroMetralhadora(m)
			end
		end
	end
	-- foguetes: voam reto com um leve teleguiado em quem estiver à frente
	for i = #foguetes, 1, -1 do
		local f = foguetes[i]
		f.vida -= dt
		local morreu = f.vida <= 0 or not f.parte.Parent
		if not morreu then
			local melhor, md = nil, math.huge
			local fx, fz = -math.sin(f.ang), -math.cos(f.ang)
			for _, m in ipairs(carrosVivos()) do
				if m ~= f.dono then
					local d = chao(m.PrimaryPart.Position - f.pos)
					local ang = math.acos(math.clamp((d.X * fx + d.Z * fz) / math.max(d.Magnitude, 0.01), -1, 1))
					if ang < 0.5 and d.Magnitude < md then
						melhor, md = m, d.Magnitude
					end
				end
			end
			if melhor then
				local d = chao(melhor.PrimaryPart.Position - f.pos)
				local alvo = math.atan2(-d.X, -d.Z)
				local da = (alvo - f.ang + math.pi) % (2 * math.pi) - math.pi
				f.ang += math.clamp(da, -0.7 * dt, 0.7 * dt)
			end
			local dir = Vector3.new(-math.sin(f.ang), 0, -math.cos(f.ang))
			local passo = dir * f.vel * dt
			local res = workspace:Raycast(f.pos, passo, paramsTiro(f.dono))
			if res then
				explosao(res.Position, Config.DANO.raioFoguete, Config.DANO.foguete, f.dono, "foguete")
				morreu = true
			else
				f.pos += passo
				f.parte:PivotTo(CFrame.lookAt(f.pos, f.pos + dir))
			end
		end
		if morreu then
			if f.parte.Parent then
				f.parte:Destroy()
			end
			table.remove(foguetes, i)
		end
	end
	-- minas: ficam no chão até alguém passar por cima
	for i = #minas, 1, -1 do
		local mn = minas[i]
		local idade = os.clock() - mn.nasceu
		local boom = false
		if idade > 0.6 and estado() == "jogo" then
			for _, m in ipairs(carrosVivos()) do
				if not (m == mn.dono and idade < 2.5) and chao(m.PrimaryPart.Position - mn.pos).Magnitude < Config.DANO.gatilhoMina * S then
					boom = true
					break
				end
			end
		end
		local luz = mn.parte:FindFirstChild("Luz")
		local pl = luz and luz:FindFirstChildOfClass("PointLight")
		if pl then
			pl.Enabled = math.floor(os.clock() * 4) % 2 == 0
		end
		if boom then
			mn.parte:Destroy()
			table.remove(minas, i)
			explosao(mn.pos, Config.DANO.raioMina, Config.DANO.mina, mn.dono, "mina")
		end
	end
end

local function limparArmas()
	for _, f in ipairs(foguetes) do
		f.parte:Destroy()
	end
	for _, mn in ipairs(minas) do
		mn.parte:Destroy()
	end
	foguetes, minas = {}, {}
	pastaArmas:ClearAllChildren()
end

---------------------------------------------------------------- itens espalhados pela cidade
local itens = {}

local function visualItem(tipo)
	local info = Config.ITENS[tipo]
	local mod = Instance.new("Model")
	mod.Name = "Item_" .. tipo
	-- peça-raiz invisível e sem giro: o jogador gira e balança o modelo inteiro em volta dela
	local raiz = Instance.new("Part")
	raiz.Name = "Raiz"
	raiz.Anchored, raiz.CanCollide, raiz.CanQuery, raiz.CanTouch = true, false, false, false
	raiz.Size = Vector3.new(1, 1, 1)
	raiz.Transparency = 1
	raiz.CFrame = CFrame.new()
	raiz.Parent = mod
	mod.PrimaryPart = raiz
	local function p(tam, cf, cor, mat, forma)
		local x = Instance.new("Part")
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch = true, false, false, false
		x.CastShadow = false
		x.Size = tam
		x.CFrame = cf
		x.Color = cor
		x.Material = mat or Enum.Material.SmoothPlastic
		if forma then
			x.Shape = forma
		end
		x.Parent = mod
		return x
	end
	local cor = info.cor
	local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
	local CIL, BOLA = Enum.PartType.Cylinder, Enum.PartType.Ball
	local escuro = Color3.fromRGB(46, 46, 52)
	local branco = Color3.fromRGB(236, 236, 232)
	local deitado = CFrame.Angles(0, math.pi / 2, 0)    -- cilindro ao longo de Z
	local empe = CFrame.Angles(0, 0, math.pi / 2)        -- cilindro em pé (ao longo de Y)
	if tipo == "reparo" then
		-- chave de boca quase em pé, com as duas cabeças abertas
		local aco = Color3.fromRGB(196, 202, 208)
		local inclina = CFrame.Angles(math.rad(70), 0, 0)
		local k = 0.55   -- escala: do tamanho dos outros objetos
		p(Vector3.new(1.6, 0.9, 8) * k, inclina, aco, METAL)
		for _, sz in ipairs({ -1, 1 }) do
			p(Vector3.new(3.8, 0.9, 1.1) * k, inclina * CFrame.new(0, 0, sz * 4.5 * k), aco, METAL)
			p(Vector3.new(0.9, 0.9, 2.2) * k, inclina * CFrame.new(-1.45 * k, 0, sz * 5.6 * k), aco, METAL)
			p(Vector3.new(0.9, 0.9, 2.2) * k, inclina * CFrame.new(1.45 * k, 0, sz * 5.6 * k), aco, METAL)
		end
		p(Vector3.new(1.65, 0.95, 3.5) * k, inclina, cor, NEON)
	elseif tipo == "metralhadora" then
		p(Vector3.new(1.4, 1.6, 4.5), CFrame.new(), escuro, METAL)                                   -- corpo
		p(Vector3.new(1.46, 0.35, 4.5), CFrame.new(0, 0.7, 0), cor, NEON)                             -- faixa
		p(Vector3.new(4, 0.7, 0.7), CFrame.new(0, 0.3, -4.2) * deitado, escuro, METAL, CIL)         -- cano
		p(Vector3.new(0.5, 1, 1), CFrame.new(0, 0.3, -6.3) * deitado, cor, NEON, CIL)               -- boca do cano
		p(Vector3.new(1, 2.2, 1), CFrame.new(0, -1.6, 0.9) * CFrame.Angles(math.rad(-15), 0, 0), escuro, METAL)   -- cabo
		p(Vector3.new(0.9, 1.9, 1.1), CFrame.new(0, -1.5, -1.1), cor, NEON)                          -- pente
		p(Vector3.new(1.2, 1.3, 2.4), CFrame.new(0, -0.2, 3.3), escuro, METAL)                        -- coronha
	elseif tipo == "foguete" then
		-- um míssil inclinado, como nas ilustrações
		local inclina = CFrame.Angles(0, 0, math.rad(40))
		desenharMissil(function(tam, cfl, c, mat, forma)
			p(tam, inclina * cfl, c, mat, forma)
		end, 1)
	elseif tipo == "minas" then
		-- bomba redonda com pavio aceso
		local preto = Color3.fromRGB(28, 28, 32)
		p(Vector3.new(4, 4, 4), CFrame.new(), preto, Enum.Material.SmoothPlastic, BOLA)                                   -- bola
		local tampa = CFrame.new(0, 1.75, 0) * CFrame.Angles(0, 0, math.rad(-25))
		p(Vector3.new(1, 1.5, 1.5), tampa * CFrame.new(0, 0.3, 0) * empe, Color3.fromRGB(60, 60, 66), METAL, CIL)       -- bocal
		local pavio = Color3.fromRGB(205, 180, 130)
		p(Vector3.new(0.3, 1.3, 0.3), tampa * CFrame.new(0, 1.3, 0), pavio, Enum.Material.Fabric)                       -- pavio
		p(Vector3.new(0.3, 1.1, 0.3), tampa * CFrame.new(0.35, 2.15, 0) * CFrame.Angles(0, 0, math.rad(-35)), pavio, Enum.Material.Fabric)
		p(Vector3.new(0.4, 4.2, 4.2), CFrame.new(0, -0.6, 0) * empe, cor, NEON, CIL).Transparency = 0.4                 -- aro rosa de destaque
	elseif tipo == "espinhos" then
		p(Vector3.new(2.8, 2.8, 2.8), CFrame.new(), Color3.fromRGB(70, 72, 78), METAL, BOLA)          -- bola
		for _, ang in ipairs({ CFrame.new(), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(math.pi / 2, 0, 0), CFrame.Angles(0, math.pi / 4, math.pi / 4), CFrame.Angles(0, -math.pi / 4, math.pi / 4) }) do
			p(Vector3.new(0.7, 0.7, 6.4), ang * CFrame.Angles(0, 0, math.pi / 4), cor, METAL)         -- espinhos atravessando a bola
		end
		p(Vector3.new(0.3, 3.1, 3.1), empe, Color3.fromRGB(255, 255, 255), NEON, CIL)                -- aro brilhante
	elseif tipo == "nitro" then
		p(Vector3.new(4.6, 2.2, 2.2), empe, cor, METAL, CIL)                                           -- cilindro
		p(Vector3.new(0.8, 2.26, 2.26), CFrame.new(0, 0.5, 0) * empe, branco, NEON, CIL)              -- faixa
		p(Vector3.new(0.6, 1, 1), CFrame.new(0, 2.6, 0) * empe, Color3.fromRGB(170, 172, 176), METAL, CIL)   -- válvula
		p(Vector3.new(1.6, 0.4, 0.4), CFrame.new(0, 3.0, 0), Color3.fromRGB(170, 172, 176), METAL)
		p(Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, -2.8, 0), Color3.fromRGB(120, 200, 255), NEON, BOLA)   -- chama azul
	elseif tipo == "escudo" then
		p(Vector3.new(4.2, 4, 0.6), CFrame.new(0, 0.6, 0), cor, Enum.Material.SmoothPlastic)           -- placa
		p(Vector3.new(3, 3, 0.6), CFrame.new(0, -1.6, 0) * CFrame.Angles(0, 0, math.pi / 4), cor, Enum.Material.SmoothPlastic)   -- ponta de baixo
		for _, b in ipairs({ { 4.6, 0.4, 0, 2.75 }, { 0.4, 4.2, -2.2, 0.7 }, { 0.4, 4.2, 2.2, 0.7 } }) do
			p(Vector3.new(b[1], b[2], 0.7), CFrame.new(b[3], b[4], 0), branco, NEON)                  -- borda
		end
		p(Vector3.new(0.7, 2.6, 0.7), CFrame.new(0, 0.4, 0), branco, NEON)                            -- símbolo de soma (+)
		p(Vector3.new(2.6, 0.7, 0.7), CFrame.new(0, 0.4, 0), branco, NEON)
	end
	-- encosta o objeto no chão: sobe tudo para que a parte de baixo fique no nível da raiz
	local cfCaixa, tam = mod:GetBoundingBox()
	local fundo = cfCaixa.Position.Y - tam.Y / 2
	for _, x in ipairs(mod:GetChildren()) do
		if x:IsA("BasePart") and x ~= raiz then
			x.CFrame = x.CFrame + Vector3.new(0, -fundo, 0)
		end
	end
	-- destaque: luz forte na cor do item e brilhos em volta
	local luz = Instance.new("PointLight")
	luz.Color = cor
	luz.Range = 18
	luz.Brightness = 3
	luz.Parent = raiz
	local brilho = Instance.new("Sparkles")
	brilho.SparkleColor = cor
	brilho.Parent = raiz
	return mod
end

-- trechos de rua (linha do meio) para sortear onde os itens nascem: sempre no meio de uma rua de verdade
local trechos, totalRua = {}, 0
do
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
	local b = M.b
	for _, r in ipairs(M.roads) do
		local nome = r[3]
		if nome ~= "Descida da orla" and string.sub(nome, 1, 5) ~= "Rampa" then
			local pts = r[4]
			for i = 1, #pts / 2 - 1 do
				local ax, az, bx, bz = pts[2 * i - 1], pts[2 * i], pts[2 * i + 1], pts[2 * i + 2]
				local L = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
				local mx, mz = (ax + bx) / 2, (az + bz) / 2
				if L > 6 and mx > b.x0 + 20 and mx < b.x1 - 20 and mz > b.z0 + 20 and mz < b.z1 - 20 and math.min(ax, bx) > margemX(mz) + 15 then
					totalRua += L
					table.insert(trechos, { ax, az, bx, bz, L, totalRua })
				end
			end
		end
	end
end
local function pontoNaRua()
	local alvo = math.random() * totalRua
	for _, t in ipairs(trechos) do
		if t[6] >= alvo then
			local u = 0.1 + math.random() * 0.8   -- evita as pontas, onde as ruas se cruzam
			return t[1] + (t[3] - t[1]) * u, t[2] + (t[4] - t[2]) * u
		end
	end
	local t = trechos[#trechos]
	return t[1], t[2]
end

local function posicaoItem(fixo)
	if fixo then
		return fixo[1], fixo[2]
	end
	for k = 1, 80 do
		local x, z = pontoNaRua()
		local longe = true
		for _, m in ipairs(carrosVivos()) do
			if chao(m.PrimaryPart.Position - Vector3.new(x * S, 0, z * S)).Magnitude < 30 * S then
				longe = false
			end
		end
		for _, it in ipairs(itens) do
			if it.ativo and math.sqrt((it.x - x) ^ 2 + (it.z - z) ^ 2) < 25 then
				longe = false
			end
		end
		if (longe or k > 60) and dentroZona(x, z, 10) then
			return x, z
		end
	end
	return pontoNaRua()
end

local function colocarItem(it)
	if it.visual then
		it.visual:Destroy()
	end
	if not it.fixo then
		it.tipo = Config.SORTEIO_ITENS[math.random(1, #Config.SORTEIO_ITENS)]
	end
	it.x, it.z = posicaoItem(it.fixo)
	it.visual = visualItem(it.tipo)
	local base = CFrame.new(it.x * S, 0.8, it.z * S)   -- rente ao chão (a parte de baixo do objeto fica nesta altura)
	it.visual:PivotTo(base)
	it.visual:SetAttribute("Base", base)
	it.visual.Parent = pastaItens
	it.ativo = true
end

local function prepararItens()
	for _, it in ipairs(itens) do
		if it.visual then
			it.visual:Destroy()
		end
	end
	itens = {}
	if M.shop and M.shop.front then   -- chave de boca fixa na frente da Loja do Motociclista
		table.insert(itens, { tipo = "reparo", fixo = { M.shop.front[1], M.shop.front[2] } })
	end
	for _ = 1, Config.QTD_ITENS do
		table.insert(itens, {})
	end
	for _, it in ipairs(itens) do
		colocarItem(it)
	end
end

local function aplicarItem(m, tipo)
	local info = Config.ITENS[tipo]
	if tipo == "reparo" then
		m:SetAttribute("Vida", math.min(m:GetAttribute("VidaMax"), m:GetAttribute("Vida") + info.cura))
		m:SetAttribute("Conserto", os.clock())
	elseif tipo == "espinhos" or tipo == "nitro" or tipo == "escudo" then
		m:SetAttribute(tipo == "espinhos" and "Espinhos" or tipo == "nitro" and "Nitro" or "Escudo", info.tempo)
		Carros.efeito(m, tipo, true)
	else
		m:SetAttribute("Arma", tipo)
		m:SetAttribute("ArmaTempo", info.tempo)
		m:SetAttribute("Municao", info.municao or 0)
	end
	local dono = donoDe(m)
	if dono then
		rToast:FireClient(dono, info.icone .. " " .. info.nome)
		rSom:FireClient(dono, "item")
	end
end

local function atualizarItens(dt)
	for _, it in ipairs(itens) do
		if not it.ativo then
			it.espera -= dt
			if it.espera <= 0 then
				colocarItem(it)
			end
		elseif estado() == "jogo" then
			local p = Vector3.new(it.x * S, 0, it.z * S)
			for _, m in ipairs(carrosVivos()) do
				if chao(m.PrimaryPart.Position - p).Magnitude < 3.2 * S then
					aplicarItem(m, it.tipo)
					it.ativo = false
					it.espera = 12 + math.random() * 6
					if it.visual then
						it.visual:Destroy()
						it.visual = nil
					end
					break
				end
			end
		end
	end
end

---------------------------------------------------------------- tempos dos poderes e da arma
local acumulado = 0
local function atualizarTempos(dt)
	acumulado += dt
	if acumulado < 0.1 then
		return
	end
	local passo = acumulado
	acumulado = 0
	for _, m in ipairs(carrosVivos()) do
		for _, campo in ipairs({ "Espinhos", "Nitro", "Escudo" }) do
			local v = m:GetAttribute(campo) or 0
			if v > 0 then
				v = math.max(0, v - passo)
				m:SetAttribute(campo, v)
				if v <= 0 then
					Carros.efeito(m, string.lower(campo), false)
				end
			end
		end
		local arma = m:GetAttribute("Arma")
		if arma ~= "" then
			local t = math.max(0, (m:GetAttribute("ArmaTempo") or 0) - passo)
			m:SetAttribute("ArmaTempo", t)
			if t <= 0 then
				m:SetAttribute("Arma", "")
				m:SetAttribute("Municao", 0)
			end
		end
	end
end

---------------------------------------------------------------- sílabas MO·CA·JU·BA: cada pessoa tem as suas, espalhadas pelas ruas. Juntou as 4, vira o Boto cor-de-rosa
local silabas = {}   -- [player] = { premiado = bool, { x, z, ch, ok }... }
-- manda para o aparelho só a lista (tabela mista não passa pelo RemoteEvent)
local function enviarSilabas(player, lista)
	local copia = {}
	for i, sl in ipairs(lista) do
		copia[i] = { x = sl.x, z = sl.z, ch = sl.ch, ok = sl.ok }
	end
	rSilabas:FireClient(player, copia)
end
local function sortearSilabas(player)
	local m = Carros.de(player)
	if not m or not m.PrimaryPart then
		return
	end
	local p = m.PrimaryPart.Position
	local px, pz = p.X / S, p.Z / S
	local cand = {}
	for _, n in ipairs(Bots.nos) do
		-- em rua, dentro da área que ainda vai estar segura, longe do carro
		local dz = Z.prox > 0 and math.sqrt((n.x - Z.x) ^ 2 + (n.z - Z.z) ^ 2) < Z.prox * 0.9 or dentroZona(n.x, n.z, 30)
		if n.ok and dz and math.sqrt((n.x - px) ^ 2 + (n.z - pz) ^ 2) > 40 then
			table.insert(cand, n)
		end
	end
	for i = #cand, 2, -1 do
		local j = math.random(1, i)
		cand[i], cand[j] = cand[j], cand[i]
	end
	local lista = { premiado = false }
	for _, n in ipairs(cand) do
		local longe = true
		for _, o in ipairs(lista) do
			if math.sqrt((o.x - n.x) ^ 2 + (o.z - n.z) ^ 2) < 90 then
				longe = false
				break
			end
		end
		if longe then
			table.insert(lista, { x = n.x, z = n.z, ch = Config.SILABAS[#lista + 1], ok = false })
			if #lista == #Config.SILABAS then
				break
			end
		end
	end
	silabas[player] = lista
	enviarSilabas(player, lista)
end

local function virarBoto(player, m)
	Carros.virarBoto(m, player)
	m:SetAttribute("Vida", m:GetAttribute("VidaMax"))
	m:SetAttribute("Conserto", os.clock())
	for _, campo in ipairs({ "Nitro", "Espinhos" }) do
		m:SetAttribute(campo, 12)
		Carros.efeito(m, string.lower(campo), true)
	end
	rAviso:FireClient(player, "MOCAJUBA!", "🐬 Você virou o Boto cor-de-rosa")
	rSom:FireClient(player, "fanfarra")
	rFeed:FireAllClients("🐬 " .. player.DisplayName .. " virou o Boto cor-de-rosa!")
end

local function atualizarSilabas()
	if estado() ~= "jogo" then
		return
	end
	for player, lista in pairs(silabas) do
		local m = Carros.de(player)
		if not player.Parent then
			silabas[player] = nil
		elseif vivo(m) and not lista.premiado then
			local p = m.PrimaryPart.Position
			local pegou = false
			for _, sl in ipairs(lista) do
				if not sl.ok and chao(p - Vector3.new(sl.x * S, 0, sl.z * S)).Magnitude < 3.6 * S then
					sl.ok = true
					pegou = true
					local n = 0
					for _, o in ipairs(lista) do
						if o.ok then
							n += 1
						end
					end
					rToast:FireClient(player, ("🔤 Sílaba \"%s\" · %d/%d"):format(sl.ch, n, #lista))
					rSom:FireClient(player, "silaba")
					if n == #lista then
						lista.premiado = true
						virarBoto(player, m)
					end
				end
			end
			if pegou then
				enviarSilabas(player, lista)
			end
		end
	end
end

---------------------------------------------------------------- bots: o que eles podem pedir ao jogo
Bots.configurar({
	dano = dano,
	batida = processarBatida,
	carrosVivos = carrosVivos,
	dentroZona = dentroZona,
	atirar = function(bot, apertado)
		segurando[bot] = apertado
		if apertado then
			usarArma(bot)
		end
	end,
	itens = function()
		local t = {}
		for _, it in ipairs(itens) do
			if it.ativo then
				table.insert(t, it)
			end
		end
		return t
	end,
	zona = function()
		return { ativa = Z.ativa, x = Z.x, z = Z.z, r = Z.r, prox = Z.prox, fase = Z.fase, resta = Z.resta }
	end,
})

---------------------------------------------------------------- laço principal do servidor
local publicarT = 0
RunService.Heartbeat:Connect(function(dt)
	Bots.passo(dt, estado() == "jogo")
	atualizarArmas(dt)
	atualizarItens(dt)
	atualizarTempos(dt)
	atualizarSilabas()
	if Z.ativa then
		if estado() == "jogo" then
			Z.t += dt
		end
		calcularZona()
		if Z.fase ~= Z.faseAnt or Z.etapa ~= Z.etapaAnt then
			if estado() == "jogo" and Z.fase == "fechando" then
				rAviso:FireAllClients("🔥 A FUMAÇA ESTÁ FECHANDO", Z.prox > 0 and "corra para dentro do círculo" or "última fumaça: não sobra lugar seguro!")
			end
			Z.faseAnt, Z.etapaAnt = Z.fase, Z.etapa
		end
		Z.danoT -= dt
		if Z.danoT <= 0 and estado() == "jogo" then
			Z.danoT = 0.5
			for _, m in ipairs(carrosVivos()) do
				local p = m.PrimaryPart.Position
				if math.sqrt((p.X / S - Z.x) ^ 2 + (p.Z / S - Z.z) ^ 2) > Z.r then
					dano(m, Config.ZONA.dps[Z.etapa] * 0.5, nil, "zona")
				end
			end
		end
		publicarT -= dt
		if publicarT <= 0 then
			publicarT = 0.1
			publicarZona()
		end
	end
	workspace:SetAttribute("Vivos", #carrosVivos())
end)

---------------------------------------------------------------- rodadas
local function jogadoresProntos()
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			table.insert(t, p)
		end
	end
	return t
end

local function novaRodada()
	definirEstado("contagem")
	for _, p in ipairs(Players:GetPlayers()) do
		Carros.remover(p)
	end
	Bots.limpar()
	silabas = {}
	rSilabas:FireAllClients({})
	limparArmas()
	ultimoGolpe = {}
	segurando = {}
	local lista = jogadoresProntos()
	local nBots = Config.BOTS.ativo and math.max(0, Config.BOTS.total - #lista) or 0
	local modo = (#lista + nBots >= 2) and "batalha" or "treino"
	workspace:SetAttribute("Modo", modo)
	iniciarZona(#lista + nBots)
	publicarZona()
	prepararItens()
	if nBots > 0 then
		Bots.criar(nBots, true)
	end
	local prontos = 0
	local subtitulo = nBots > 0 and ("você e mais " .. (#lista + nBots - 1) .. " carros: o último inteiro vence!") or "último carro inteiro vence!"
	for _, p in ipairs(lista) do
		task.spawn(function()
			Carros.criar(p, Carros.escolherNascimento(), true, tipoDe(p))
			prontos += 1
		end)
	end
	local t0 = os.clock()
	while prontos < #lista and os.clock() - t0 < 8 do
		task.wait(0.2)
	end
	for _, n in ipairs({ "3", "2", "1" }) do
		rAviso:FireAllClients(n, modo == "batalha" and subtitulo or "modo treino: chame mais gente para a batalha")
		rSom:FireAllClients("contagem")
		task.wait(1)
	end
	silabas = {}
	for _, p in ipairs(lista) do
		sortearSilabas(p)
	end
	rAviso:FireAllClients("VAI!", "")
	rSom:FireAllClients("vai")
	definirEstado("jogo")
	for p, m in pairs(Carros.lista) do
		if vivo(m) then
			Carros.soltar(m, p)
		end
	end
	return modo
end

rPular.OnServerEvent:Connect(function(player)
	local m = Carros.de(player)
	if estado() == "jogo" and not (m and vivo(m)) then
		pedidoPular = true
	end
end)

-- quem já apertou PRONTO na garagem (a 1ª partida só começa depois disso, ou depois de um tempo)
local escolheu = {}
rPronto.OnServerEvent:Connect(function(player)
	escolheu[player] = true
end)
Players.PlayerRemoving:Connect(function(player)
	escolheu[player] = nil
end)

local function esperarGaragem()
	local t0 = os.clock()
	local avisados = {}
	while true do
		local lista = jogadoresProntos()
		if #lista == 0 then
			return
		end
		local faltam = {}
		for _, p in ipairs(lista) do
			if not escolheu[p] then
				table.insert(faltam, p)
			end
		end
		if #faltam == 0 or os.clock() - t0 > (Config.ESPERA_GARAGEM or 40) then
			return
		end
		definirEstado("espera")
		-- quem já escolheu fica sabendo por quem está esperando
		for _, p in ipairs(lista) do
			if escolheu[p] and not avisados[p] then
				avisados[p] = true
				rAviso:FireClient(p, "QUASE LÁ!", "esperando os outros escolherem o carro")
			end
		end
		task.wait(0.25)
	end
end

local function loopRodadas()
	while not workspace:GetAttribute("MapaPronto") do
		task.wait(0.5)
	end
	while true do
		while #jogadoresProntos() == 0 do
			definirEstado("espera")
			task.wait(1)
		end
		esperarGaragem()
		if #jogadoresProntos() == 0 then
			continue
		end
		local modo = novaRodada()
		local fimTotal = nil
		pedidoPular = false
		while true do
			task.wait(0.25)
			local agora = #jogadoresProntos()
			if agora == 0 then
				break
			end
			if modo == "treino" then
				if agora >= 2 then
					rAviso:FireAllClients("NOVA PARTIDA", "chegou mais gente: começa a batalha!")
					task.wait(2)
					break
				end
				if #carrosVivos() == 0 then   -- no treino, quando o carro é destruído começa uma partida nova
					fimTotal = fimTotal or os.clock()
					if os.clock() - fimTotal > 3.5 then
						definirEstado("fim")
						rAviso:FireAllClients("FIM DE JOGO", "nova partida em instantes")
						task.wait(3)
						break
					end
				else
					fimTotal = nil
				end
			else
				local vivos = carrosVivos()
				local humanosVivos = 0
				for _, m in ipairs(vivos) do
					if donoDe(m) then
						humanosVivos += 1
					end
				end
				local comBots = #Bots.lista() > 0
				-- com bots: quem já foi destruído assiste aos que restam; se não sobrou nenhuma pessoa, alguém pode pedir para pular
				if humanosVivos > 0 then
					pedidoPular = false   -- ainda tem gente jogando: ninguém pula
				end
				local pulou = humanosVivos == 0 and comBots and pedidoPular
				if #vivos <= 1 or (not comBots and agora < 2) or pulou then
					definirEstado("fim")
					local venc = #vivos == 1 and vivos[1] or nil
					if venc then
						rAviso:FireAllClients("🏆 " .. nomeDe(venc) .. " VENCEU!", "nova partida em instantes")
						rSom:FireAllClients("fanfarra")
						somarPlacar(donoDe(venc), "Vitórias")
					else
						rAviso:FireAllClients("FIM DA PARTIDA", ("sobraram %d carros · nova partida em instantes"):format(#vivos))
					end
					task.wait(6)
					break
				end
			end
		end
	end
end
task.spawn(loopRodadas)

---------------------------------------------------------------- entrada e saída de jogadores
local function aoEntrar(player)
	placar(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		if estado() == "jogo" and not Carros.de(player) then
			if workspace:GetAttribute("Modo") == "treino" then
				respawnar(player)
			else
				Carros.mandarParaCamarote(player)   -- entrou no meio da batalha: assiste até a próxima
			end
		end
	end)
end
Players.PlayerAdded:Connect(aoEntrar)
for _, p in ipairs(Players:GetPlayers()) do
	aoEntrar(p)
end
Players.PlayerRemoving:Connect(function(p)
	segurando[p] = nil
	escolhas[p] = nil
	Carros.remover(p)
end)

-- quando chega gente durante uma batalha só com bots, a próxima partida começa logo
Players.PlayerAdded:Connect(function()
	if Config.BOTS.ativo and estado() == "jogo" and workspace:GetAttribute("Modo") == "batalha" then
		rAviso:FireAllClients("CHEGOU GENTE!", "a próxima partida começa quando esta acabar")
	end
end)
