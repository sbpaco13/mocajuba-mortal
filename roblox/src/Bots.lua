-- Mocajuba Mortal (Roblox) — bots: completam a sala até 8 carros. Andam pelas ruas, pegam itens, caçam, atiram e fogem da fumaça
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local M = HttpService:JSONDecode(require(ReplicatedStorage:WaitForChild("MapData")))
local Fisica = require(ReplicatedStorage:WaitForChild("Fisica"))
local Carros = require(script.Parent:WaitForChild("Carros"))
local S = Config.S
local naAgua = Fisica.agua(M)

local Bots = {}
local api        -- funções do GameService (dano, batida, armas, itens, zona)
local ativos = {} -- [bot] = cérebro

---------------------------------------------------------------- mapa de ruas para navegar (nós = cruzamentos e curvas, em metros)
local nos = {}    -- { x, z, viz = { [j] = distância } }
do
	local function no(x, z)
		for i, n in ipairs(nos) do
			if (n.x - x) ^ 2 + (n.z - z) ^ 2 < 4 then
				return i
			end
		end
		table.insert(nos, { x = x, z = z, viz = {} })
		return #nos
	end
	local function ligar(a, b)
		if a ~= b then
			local d = math.sqrt((nos[a].x - nos[b].x) ^ 2 + (nos[a].z - nos[b].z) ^ 2)
			nos[a].viz[b], nos[b].viz[a] = d, d
		end
	end
	for _, r in ipairs(M.roads) do
		local nome = r[3]
		if nome ~= "Descida da orla" and string.sub(nome, 1, 5) ~= "Rampa" then
			local pts = r[4]
			local ant = nil
			for k = 1, #pts / 2 do
				local x, z = pts[2 * k - 1], pts[2 * k]
				local i = no(x, z)
				if ant then
					-- trechos longos ganham pontos no meio (o bot faz curvas e acha itens melhor)
					local a = nos[ant]
					local L = math.sqrt((x - a.x) ^ 2 + (z - a.z) ^ 2)
					local n = math.max(1, math.floor(L / 30))
					local prev = ant
					for q = 1, n - 1 do
						local j = no(a.x + (x - a.x) * q / n, a.z + (z - a.z) * q / n)
						ligar(prev, j)
						prev = j
					end
					ligar(prev, i)
				end
				ant = i
			end
		end
	end
	-- tira nós molhados (rio e lago) e os que só levam a eles
	for i, n in ipairs(nos) do
		if naAgua(n.x, n.z, 6) then
			for j in pairs(n.viz) do
				nos[j].viz[i] = nil
			end
			n.viz = {}
			n.molhado = true
		end
	end
	-- fica só com o maior pedaço conectado
	local comp, maior, tamMaior = {}, nil, 0
	for i in ipairs(nos) do
		if not comp[i] and not nos[i].molhado then
			local fila, c = { i }, 0
			comp[i] = i
			while #fila > 0 do
				local a = table.remove(fila)
				c += 1
				for b in pairs(nos[a].viz) do
					if not comp[b] then
						comp[b] = i
						table.insert(fila, b)
					end
				end
			end
			if c > tamMaior then
				maior, tamMaior = i, c
			end
		end
	end
	for i, n in ipairs(nos) do
		n.ok = comp[i] == maior
	end
end
Bots.nos = nos

-- trechos de rua (pares de nós) para saber em qual rua um ponto está
local trechos = {}
for i, n in ipairs(nos) do
	if n.ok then
		for j in pairs(n.viz) do
			if j > i and nos[j].ok then
				table.insert(trechos, { i, j })
			end
		end
	end
end
-- o trecho de rua mais perto de (x, z): devolve os dois nós e a distância de (x, z) até cada um, andando pela rua
local function trechoMaisPerto(x, z)
	local melhor, bd, bt = nil, math.huge, 0
	for _, t in ipairs(trechos) do
		local a, b = nos[t[1]], nos[t[2]]
		local dx, dz = b.x - a.x, b.z - a.z
		local L2 = dx * dx + dz * dz
		local u = L2 > 0 and math.clamp(((x - a.x) * dx + (z - a.z) * dz) / L2, 0, 1) or 0
		local d = (a.x + dx * u - x) ^ 2 + (a.z + dz * u - z) ^ 2
		if d < bd then
			melhor, bd, bt = t, d, u
		end
	end
	if not melhor then
		return nil
	end
	local L = math.sqrt((nos[melhor[1]].x - nos[melhor[2]].x) ^ 2 + (nos[melhor[1]].z - nos[melhor[2]].z) ^ 2)
	return melhor[1], melhor[2], L * bt, L * (1 - bt)
end
Bots.trechoMaisPerto = trechoMaisPerto
-- ponto (em metros) está em cima de alguma rua?
local function naRua(x, z)
	for _, t in ipairs(trechos) do
		local a, b = nos[t[1]], nos[t[2]]
		local dx, dz = b.x - a.x, b.z - a.z
		local L2 = dx * dx + dz * dz
		local u = L2 > 0 and math.clamp(((x - a.x) * dx + (z - a.z) * dz) / L2, 0, 1) or 0
		if (a.x + dx * u - x) ^ 2 + (a.z + dz * u - z) ^ 2 < 36 then
			return true
		end
	end
	return false
end

local function noMaisPerto(x, z, filtro)
	local melhor, bd = nil, math.huge
	for i, n in ipairs(nos) do
		if n.ok and (not filtro or filtro(n)) then
			local d = (n.x - x) ^ 2 + (n.z - z) ^ 2
			if d < bd then
				melhor, bd = i, d
			end
		end
	end
	return melhor
end
Bots.noMaisPerto = noMaisPerto

-- caminho mais curto (A*) pelas ruas. inicio/fim = { [nó] = metros até ele }
local function caminhoMulti(inicio, fim)
	local g, veio, aberto, fechado = {}, {}, {}, {}
	local alvos = {}
	for j in pairs(fim) do
		table.insert(alvos, j)
	end
	if #alvos == 0 then
		return nil
	end
	local function h(i)
		local best = math.huge
		for _, j in ipairs(alvos) do
			best = math.min(best, math.sqrt((nos[i].x - nos[j].x) ^ 2 + (nos[i].z - nos[j].z) ^ 2) + fim[j])
		end
		return best
	end
	local f = {}
	for i, d in pairs(inicio) do
		g[i], f[i] = d, d + h(i)
		table.insert(aberto, i)
	end
	while #aberto > 0 do
		local bi, bf = 1, math.huge
		for k, i in ipairs(aberto) do
			if f[i] < bf then
				bi, bf = k, f[i]
			end
		end
		local atual = table.remove(aberto, bi)
		if fim[atual] and f[atual] - g[atual] <= fim[atual] + 0.01 then
			local rota = { atual }
			while veio[rota[1]] do
				table.insert(rota, 1, veio[rota[1]])
			end
			return rota
		end
		fechado[atual] = true
		for j, d in pairs(nos[atual].viz) do
			if not fechado[j] and nos[j].ok then
				local ng = g[atual] + d
				if not g[j] or ng < g[j] then
					if not g[j] then
						table.insert(aberto, j)
					end
					g[j], veio[j], f[j] = ng, atual, ng + h(j)
				end
			end
		end
	end
	return nil
end
local function caminho(a, b)
	if not a or not b then
		return nil
	end
	return caminhoMulti({ [a] = 0 }, { [b] = 0 })
end
Bots.caminho = caminho

---------------------------------------------------------------- nomes e jeitos dos bots
local NOMES = { "Curupira", "Iara", "Matinta", "Boitatá", "Mapinguari", "Saci", "Cobra Grande", "Anhangá", "Caipora", "Mãe d'Água" }
local CAMISAS = { Color3.fromRGB(230, 80, 60), Color3.fromRGB(60, 150, 90), Color3.fromRGB(250, 200, 60), Color3.fromRGB(70, 120, 220), Color3.fromRGB(240, 240, 236), Color3.fromRGB(150, 80, 180), Color3.fromRGB(240, 130, 40) }
local proximoId = 0

local function chao(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function limitar(v, a, b)
	return math.max(a, math.min(b, v))
end
-- ângulo (radianos) do alvo em relação à frente do carro: + = à direita
local function anguloPara(cf, alvo)
	local l = cf:PointToObjectSpace(alvo)
	return math.atan2(l.X, -l.Z)
end

local visao = RaycastParams.new()
visao.FilterType = Enum.RaycastFilterType.Exclude
visao.RespectCanCollide = true
-- linha livre entre dois pontos (sem casa, muro ou água no meio)
local function linhaLivre(a, b, ignorar)
	visao.FilterDescendantsInstances = ignorar
	local o = Vector3.new(a.X, 2.5, a.Z)
	local d = Vector3.new(b.X, 2.5, b.Z) - o
	if workspace:Raycast(o, d, visao) then
		return false
	end
	-- o caminho reto também precisa ser por cima da rua (nada de cortar quintal)
	for k = 1, 4 do
		local p = o + d * (k / 5)
		if naAgua(p.X / S, p.Z / S, 3) or not naRua(p.X / S, p.Z / S) then
			return false
		end
	end
	return true
end

---------------------------------------------------------------- criação
function Bots.configurar(funcoes)
	api = funcoes
end

function Bots.criar(n, travado, tipos)
	Bots.limpar()
	local usados = {}
	for k = 1, n do
		proximoId += 1
		local nome
		for _ = 1, 20 do
			nome = NOMES[math.random(1, #NOMES)]
			if not usados[nome] then
				break
			end
		end
		usados[nome] = true
		local bot = { Name = "Bot" .. proximoId, DisplayName = nome .. " 🤖", UserId = -proximoId, EhBot = true }
		local tipo = (tipos and tipos[k]) or Config.ORDEM_CARROS[math.random(1, #Config.ORDEM_CARROS)]
		local sp = Carros.escolherNascimento(api.dentroZona)
		local m = Carros.criarBot(bot, sp, travado, tipo, CAMISAS[math.random(1, #CAMISAS)])
		local nivel = Config.BOTS.nivel
		ativos[bot] = {
			bot = bot,
			m = m,
			st = Fisica.preparar(m, { m, workspace:FindFirstChild("Itens") or false, workspace:FindFirstChild("Armas") or false }),
			rota = nil,
			passo = 1,
			pensar = math.random() * 0.3,
			modo = "vagar",
			alvoCarro = nil,
			alvoPonto = nil,
			preso = 0,
			re = 0,
			virado = 0,
			rajada = 0,
			gatilho = 0,
			-- jeito de cada um: uns mais bravos, uns mais rápidos
			bravo = (0.35 + math.random() * 0.5) * nivel,
			ritmo = 0.8 + math.random() * 0.12 * nivel,
			reacao = 0.35 + math.random() * 0.4 / math.max(nivel, 0.3),
			velAnt = nil,
			contato = {},
			avisado = {},
		}
		local cer = ativos[bot]
		local ch = m:FindFirstChild("Chassi")
		if ch then
			ch.Touched:Connect(function(outra)
				local outro = outra:FindFirstAncestorWhichIsA("Model")
				while outro and outro.Parent ~= Carros.pasta do
					outro = outro:FindFirstAncestorWhichIsA("Model")
				end
				if outro and outro ~= m then
					cer.contato[outro] = os.clock()
				end
			end)
		end
	end
end

function Bots.limpar()
	for bot in pairs(ativos) do
		Carros.remover(bot)
	end
	ativos = {}
end

function Bots.lista()
	local t = {}
	for bot in pairs(ativos) do
		table.insert(t, bot)
	end
	return t
end

function Bots.ehBot(m)
	return m and m:GetAttribute("Bot") == true
end

---------------------------------------------------------------- decisões (algumas vezes por segundo)
local function irPara(cer, x, z)
	local pos = cer.st.chassi.Position
	-- sai pela rua onde estou (não pela esquina mais perto em linha reta, que pode ser atrás das casas)
	local a1, a2, da1, da2 = trechoMaisPerto(pos.X / S, pos.Z / S)
	local b1, b2, db1, db2 = trechoMaisPerto(x, z)
	cer.passo = 1
	cer.destino = Vector3.new(x * S, 0, z * S)
	cer.repensar = 1.2
	if not a1 or not b1 then
		cer.rota = nil
		return
	end
	local inicio = { [a1] = da1, [a2] = da2 }
	-- prefere seguir para a frente: o nó atrás do carro custa mais
	local look = cer.st.chassi.CFrame.LookVector
	for i in pairs(inicio) do
		local d = Vector3.new(nos[i].x * S - pos.X, 0, nos[i].z * S - pos.Z)
		if d.Magnitude > 0.1 and d.Unit:Dot(Vector3.new(look.X, 0, look.Z)) < -0.3 then
			inicio[i] += 25
		end
	end
	cer.rota = caminhoMulti(inicio, { [b1] = db1, [b2] = db2 })
end

local function decidir(cer)
	local m = cer.m
	local ch = cer.st.chassi
	local pos = ch.Position
	local px, pz = pos.X / S, pos.Z / S
	local Z = api.zona()
	local arma = m:GetAttribute("Arma") or ""
	local espinhos = (m:GetAttribute("Espinhos") or 0) > 0

	-- 1) fumaça: se estou fora (ou vou ficar fora) do círculo, corro para o centro
	if Z.ativa then
		local d = math.sqrt((px - Z.x) ^ 2 + (pz - Z.z) ^ 2)
		local seguro = (Z.fase == "fechando" or Z.resta < 15) and math.min(Z.r, Z.prox) or Z.r
		if d > seguro - 15 then
			if cer.modo ~= "zona" or not cer.rota then
				cer.modo = "zona"
				local alvo = noMaisPerto(Z.x, Z.z, function(n)
					return math.sqrt((n.x - Z.x) ^ 2 + (n.z - Z.z) ^ 2) < math.max(10, seguro * 0.5)
				end) or noMaisPerto(Z.x, Z.z)
				irPara(cer, nos[alvo].x, nos[alvo].z)
			end
			cer.alvoCarro = nil
			return
		end
	end

	-- 2) caça: inimigo perto e eu armado (ou bravo)
	local melhor, md = nil, math.huge
	for _, outro in ipairs(api.carrosVivos()) do
		if outro ~= m then
			local d = chao(outro.PrimaryPart.Position - pos).Magnitude / S
			-- bots brigam bastante entre si (para não caírem todos em cima da pessoa)
			local peso = d * (Bots.ehBot(outro) and 1 or 1.15)
			if peso < md then
				melhor, md = outro, peso
			end
		end
	end
	local armado = arma ~= "" or espinhos
	local alcance = armado and 75 or 35 * cer.bravo + 10
	if melhor and md < alcance and (armado or math.random() < cer.bravo) then
		cer.modo = "caca"
		cer.alvoCarro = melhor
		local alvoPos = melhor.PrimaryPart.Position
		if md < 50 and linhaLivre(pos, alvoPos, { m, melhor, workspace:FindFirstChild("Itens") or m, workspace:FindFirstChild("Armas") or m, Carros.pasta }) then
			cer.rota = nil   -- vai reto nele
		elseif not cer.rota or (cer.repensar or 0) <= 0 then
			irPara(cer, alvoPos.X / S, alvoPos.Z / S)
		end
		return
	end
	cer.alvoCarro = nil

	-- 3) sem arma: busca o item mais perto
	if arma == "" then
		local bi, bd = nil, math.huge
		for _, it in ipairs(api.itens()) do
			local d = math.sqrt((it.x - px) ^ 2 + (it.z - pz) ^ 2)
			if d < bd and d < 160 then
				bi, bd = it, d
			end
		end
		if bi then
			if cer.modo ~= "item" or cer.itemAlvo ~= bi or not cer.rota then
				cer.modo = "item"
				cer.itemAlvo = bi
				irPara(cer, bi.x, bi.z)
			end
			return
		end
	end

	-- 4) passeio: um ponto qualquer dentro da zona
	if cer.modo ~= "vagar" or not cer.rota or cer.passo > #cer.rota then
		cer.modo = "vagar"
		for _ = 1, 20 do
			local i = math.random(1, #nos)
			local n = nos[i]
			if n.ok and api.dentroZona(n.x, n.z, 25) and math.sqrt((n.x - px) ^ 2 + (n.z - pz) ^ 2) > 80 then
				irPara(cer, n.x, n.z)
				break
			end
		end
	end
end

---------------------------------------------------------------- volante, acelerador e armas (todo quadro)
local function dirigir(cer, dt)
	local m, st = cer.m, cer.st
	local ch = st.chassi
	local cf = ch.CFrame
	local pos = ch.Position
	local v = ch.AssemblyLinearVelocity:Dot(cf.LookVector)
	local vmax = st.VMAX * cer.ritmo

	-- para onde olhar: alvo direto, ou um ponto adiante na rota
	local alvo, velAlvo = nil, vmax
	if cer.modo == "caca" and cer.alvoCarro and cer.alvoCarro.PrimaryPart and not cer.rota then
		local o = cer.alvoCarro.PrimaryPart
		alvo = o.Position + o.AssemblyLinearVelocity * 0.35   -- mira um pouco à frente de quem foge
	elseif cer.rota and cer.passo <= #cer.rota then
		-- avança na rota quando chega perto do próximo ponto (ou quando já passou dele)
		local raioPonto = math.max(7, math.abs(v) / S * 0.45)
		while cer.passo <= #cer.rota do
			local n = nos[cer.rota[cer.passo]]
			local pn = Vector3.new(n.x * S, 0, n.z * S)
			local passou = false
			if cer.passo > 1 then
				local a = nos[cer.rota[cer.passo - 1]]
				local seg = pn - Vector3.new(a.x * S, 0, a.z * S)
				passou = seg.Magnitude > 0.1 and (pn - chao(pos)):Dot(seg.Unit) < 0
			end
			if passou or chao(pn - pos).Magnitude < raioPonto * S then
				cer.passo += 1
			else
				break
			end
		end
		if cer.passo <= #cer.rota then
			local n = nos[cer.rota[cer.passo]]
			-- ponto de mira: um pouco adiante pela rota (curva mais redonda, sem ficar rodando em volta do ponto)
			local Ld = limitar(math.abs(v) / S * 0.5, 6, 18)
			local atual = chao(pos)
			local resta = Ld * S
			local pAnt = atual
			alvo = Vector3.new(n.x * S, 0, n.z * S)
			for q = cer.passo, math.min(#cer.rota, cer.passo + 3) do
				local nq = nos[cer.rota[q]]
				local pq = Vector3.new(nq.x * S, 0, nq.z * S)
				local d = (pq - pAnt).Magnitude
				if d >= resta then
					alvo = pAnt + (pq - pAnt).Unit * resta
					break
				end
				resta -= d
				pAnt = pq
				alvo = pq
			end
			-- freia antes das curvas: olha os próximos pontos e calcula até quanto dá para chegar em cada um
			local acum = chao(Vector3.new(n.x * S, 0, n.z * S) - pos).Magnitude / S
			local ant = Vector3.new(n.x, 0, n.z)
			local dirAnt = (ant - Vector3.new(pos.X / S, 0, pos.Z / S))
			for q = cer.passo + 1, math.min(#cer.rota, cer.passo + 4) do
				local nq = nos[cer.rota[q]]
				local p2 = Vector3.new(nq.x, 0, nq.z)
				local dir2 = p2 - ant
				if dirAnt.Magnitude > 0.1 and dir2.Magnitude > 0.1 then
					local curva = math.acos(limitar(dirAnt.Unit:Dot(dir2.Unit), -1, 1))
					if curva > 0.3 then
						local vc = math.max(9, 24 - 11 * curva) * S   -- velocidade boa para fazer essa curva (m/s → studs/s)
						local pode = math.sqrt(vc * vc + 2 * 16 * S * S * math.max(0, acum - 3))
						velAlvo = math.min(velAlvo, pode)
					end
				end
				acum += dir2.Magnitude
				ant, dirAnt = p2, dir2
				if acum > 90 then
					break
				end
			end
		elseif cer.destino then
			alvo = cer.destino
			velAlvo = vmax * 0.6
		end
	elseif cer.destino and chao(cer.destino - pos).Magnitude > 4 * S then
		alvo = cer.destino
		velAlvo = vmax * 0.6
	end

	local acel, volante = 0, 0
	if alvo then
		local ang = anguloPara(cf, alvo)
		volante = limitar(ang * 2.2, -1, 1)
		-- alvo muito de lado: diminui para conseguir virar (senão fica rodando em volta)
		local aa = math.abs(ang)
		if aa > 0.35 then
			velAlvo = math.min(velAlvo, math.max(7 * S, vmax * (1 - aa / 1.7)))
		end
		if v < velAlvo then
			acel = 1
		elseif v > velAlvo + 3 * S then
			acel = -1
		end
	end

	-- preso (encostado em muro ou carro): dá ré virando ao contrário
	if cer.re > 0 then
		cer.re -= dt
		acel = -1
		volante = -cer.volanteRe
	elseif acel > 0 and math.abs(v) < 1.5 * S and not ch.Anchored then
		cer.preso += dt
		if cer.preso > 1.2 then
			cer.preso = 0
			cer.re = 1.0
			cer.volanteRe = (volante >= 0) and 1 or -1
			cer.rota = nil
			cer.pensar = 0
		end
	else
		cer.preso = 0
	end

	Fisica.passo(st, dt, acel, volante)
	local vol = math.floor(volante * 10 + 0.5) / 10
	if m:GetAttribute("Volante") ~= vol then
		m:SetAttribute("Volante", vol)
	end

	-- armas
	local arma: string = tostring(m:GetAttribute("Arma") or "")
	cer.gatilho -= dt
	local o = cer.alvoCarro
	local mirando = false
	local temArma = #arma > 0
	local soltaMinaAToa = arma == "minas"
	if o and o.Parent and o.PrimaryPart and temArma then
		local op = o.PrimaryPart.Position
		local d = chao(op - pos).Magnitude / S
		local ang = math.abs(anguloPara(cf, op))
		if arma == "metralhadora" then
			mirando = d < 55 and ang < math.rad(10)
		elseif arma == "foguete" then
			if d < 70 and ang < math.rad(14) and cer.gatilho <= 0 then
				cer.gatilho = 1.4 + math.random() * 0.8
				api.atirar(cer.bot, true)
				api.atirar(cer.bot, false)
			end
		elseif arma == "minas" then
			if d < 30 and ang > math.rad(130) and cer.gatilho <= 0 then   -- inimigo atrás de mim
				cer.gatilho = 1.2 + math.random()
				api.atirar(cer.bot, true)
				api.atirar(cer.bot, false)
			end
		end
	elseif soltaMinaAToa and cer.gatilho <= 0 and math.random() < dt * 0.15 then
		cer.gatilho = 3
		api.atirar(cer.bot, true)
		api.atirar(cer.bot, false)
	end
	-- metralhadora em rajadas (com tempo de reação, para não ser perfeito)
	if mirando then
		cer.rajada += dt
	else
		cer.rajada = math.max(0, cer.rajada - dt * 2)
	end
	local atirando = mirando and cer.rajada > cer.reacao and (cer.rajada % 2.2) < 1.0
	if atirando ~= cer.atirando then
		cer.atirando = atirando
		api.atirar(cer.bot, atirando)
	end
end

---------------------------------------------------------------- batidas, água e desvirar (como o jogador faz no aparelho dele)
local paredeParams = RaycastParams.new()
paredeParams.FilterType = Enum.RaycastFilterType.Exclude
paredeParams.RespectCanCollide = true

local function vigiar(cer, dt)
	local m, ch = cer.m, cer.st.chassi
	local vLin = ch.AssemblyLinearVelocity
	if cer.velAnt and not ch.Anchored then
		local plana = Vector3.new(cer.velAnt.X, 0, cer.velAnt.Z)
		local agoraV = Vector3.new(vLin.X, 0, vLin.Z)
		local queda = plana.Magnitude > 1 and (plana.Magnitude - agoraV:Dot(plana.Unit)) or 0
		local bateuCarro = false
		for outro, t in pairs(cer.contato) do
			if os.clock() - t < 0.15 and outro.Parent and outro.PrimaryPart and (not cer.avisado[outro] or os.clock() - cer.avisado[outro] > 0.4) then
				local d = chao(outro.PrimaryPart.Position - ch.Position)
				if d.Magnitude > 0.1 then
					local n = d.Unit
					local vo = outro.PrimaryPart.AssemblyLinearVelocity
					local atk = math.max(0, plana:Dot(n)) / S
					local rel = (plana - chao(vo)):Dot(n) / S
					local aponta = math.max(0, ch.CFrame.LookVector:Dot(n))
					if rel > 3 then
						cer.avisado[outro] = os.clock()
						bateuCarro = true
						api.batida(m, cer.bot.UserId, "carro", atk, rel, aponta, outro)
					end
				end
			end
		end
		if not bateuCarro and queda > 2.2 * S and dt < 0.1 and (not cer.avisado.parede or os.clock() - cer.avisado.parede > 0.4) then
			local mapa = workspace:FindFirstChild("Mapa")
			paredeParams.FilterDescendantsInstances = { m, Carros.pasta, workspace:FindFirstChild("Itens") or m, workspace:FindFirstChild("Armas") or m, mapa and mapa:FindFirstChild("Limites") or m }
			local alcance = (m:GetAttribute("Comprimento") or 14) * 0.5 + plana.Magnitude * dt * 2 + 2
			local achou = workspace:Spherecast(ch.Position + Vector3.new(0, 0.6, 0), 0.9, plana.Unit * alcance, paredeParams)
			if achou and math.abs(achou.Normal.Y) < 0.6 then
				cer.avisado.parede = os.clock()
				api.batida(m, cer.bot.UserId, "parede", queda / S * 0.6, 0, 0, nil)   -- bot sofre menos com muro
			end
		end
	end
	cer.velAnt = vLin
	-- água
	local p = ch.Position
	local agua = naAgua(p.X / S, p.Z / S) or (p.Y < -6 * S and "rio")
	if agua then
		api.dano(m, 9999, nil, agua)
		return
	end
	-- capotou
	cer.virado = (ch.CFrame.UpVector.Y < 0.3) and (cer.virado + dt) or 0
	if cer.virado > 1.5 then
		cer.virado = 0
		Fisica.desvirar(cer.st)
	end
end

---------------------------------------------------------------- laço (chamado pelo GameService a cada quadro)
function Bots.passo(dt, emJogo)
	dt = math.min(dt, 1 / 20)
	for bot, cer in pairs(ativos) do
		local m = cer.m
		if not m.Parent then
			ativos[bot] = nil
		elseif m:GetAttribute("Morto") or not emJogo or cer.st.chassi.Anchored then
			Fisica.desligar(cer.st)
			if cer.atirando then
				cer.atirando = false
				api.atirar(bot, false)
			end
		else
			cer.pensar -= dt
			cer.repensar = (cer.repensar or 0) - dt
			if cer.pensar <= 0 then
				cer.pensar = 0.3 + math.random() * 0.15
				decidir(cer)
			end
			dirigir(cer, dt)
			vigiar(cer, dt)
			local modo = cer.modo .. (cer.rota and "" or "-direto")
			if m:GetAttribute("ModoBot") ~= modo then   -- só para depurar no Studio
				m:SetAttribute("ModoBot", modo)
			end
		end
	end
end

return Bots
