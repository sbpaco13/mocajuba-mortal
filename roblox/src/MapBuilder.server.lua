-- Mocajuba Mortal (Roblox) — monta a cidade de Mocajuba a partir dos dados do jogo original
-- Coordenadas do mapa em metros (x = leste, z = sul, origem na Igreja Matriz). Cada metro vira Config.S studs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local M = HttpService:JSONDecode(require(ReplicatedStorage:WaitForChild("MapData")))
local S = Config.S

workspace.Gravity = Config.GRAVIDADE

local raiz = Instance.new("Folder")
raiz.Name = "Mapa"
local pastas = {}
local function pasta(nome)
	if not pastas[nome] then
		local f = Instance.new("Folder")
		f.Name = nome
		f.Parent = raiz
		pastas[nome] = f
	end
	return pastas[nome]
end

local function hex(h)
	return Color3.fromHex(h)
end

-- cria uma peça ancorada; cf em studs
local function peca(classe, grupo, tamanho, cf, cor, material, extra)
	local p = Instance.new(classe)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	if extra then
		for k, v in pairs(extra) do
			p[k] = v
		end
	end
	p.Parent = pasta(grupo)
	return p
end

-- CFrame a partir de metros (x, y, z) e giro em Y (rad)
local function em(x, y, z, ry)
	return CFrame.new(x * S, y * S, z * S) * CFrame.Angles(0, ry or 0, 0)
end

-- laje horizontal grande, quebrada em pedaços de no máximo 2000 studs (limite do Roblox)
local function laje(grupo, x0, x1, z0, z1, yTopo, espessura, cor, material, extra)
	local X0, X1, Z0, Z1 = x0 * S, x1 * S, z0 * S, z1 * S
	local MAXS = 2000
	local nx = math.max(1, math.ceil((X1 - X0) / MAXS))
	local nz = math.max(1, math.ceil((Z1 - Z0) / MAXS))
	local dx, dz = (X1 - X0) / nx, (Z1 - Z0) / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local cx, cz = X0 + dx * (i + 0.5), Z0 + dz * (j + 0.5)
			peca("Part", grupo, Vector3.new(dx, espessura, dz), CFrame.new(cx, yTopo - espessura / 2, cz), cor, material, extra)
		end
	end
end

-- margem do rio: x da margem para cada z (mesma função do jogo original)
local SH = M.sh
local function margemX(z)
	if z <= SH[1][2] then
		return SH[1][1]
	end
	for i = 2, #SH do
		if z <= SH[i][2] then
			local a, b = SH[i - 1], SH[i]
			local dz = b[2] - a[2]
			if dz == 0 then
				dz = 1
			end
			return a[1] + (b[1] - a[1]) * (z - a[2]) / dz
		end
	end
	return SH[#SH][1]
end

---------------------------------------------------------------- iluminação: fim de tarde na beira do Tocantins
Lighting.ClockTime = 16.8
Lighting.GeographicLatitude = -2
Lighting.Brightness = 2.4
Lighting.OutdoorAmbient = Color3.fromRGB(140, 128, 118)
Lighting.Ambient = Color3.fromRGB(70, 62, 58)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.4
local atm = Instance.new("Atmosphere")
atm.Density = 0.28
atm.Offset = 0.1
atm.Color = Color3.fromRGB(230, 200, 170)
atm.Decay = Color3.fromRGB(120, 100, 90)
atm.Glare = 0.4
atm.Haze = 1.2
atm.Parent = Lighting

---------------------------------------------------------------- chão, rio e margem
local GRAMA = Color3.fromRGB(104, 138, 72)
for z = -1700, 1690, 10 do
	local x0 = (margemX(z) + margemX(z + 10)) / 2
	laje("Chao", x0, 1700, z, z + 10, 0, 14, GRAMA, Enum.Material.Grass)
end
-- rio Tocantins: lâmina d'água + fundo de lama + margem oposta e a ilha
laje("Rio", -1400, 300, -1700, 1700, -0.6 * S, 1, Color3.fromRGB(76, 88, 66), Enum.Material.Glass, { Transparency = 0.15, CanCollide = false, Reflectance = 0.08, CastShadow = false })
laje("Rio", -1400, 300, -1700, 1700, -4 * S, 4, Color3.fromRGB(70, 60, 44), Enum.Material.Mud)
laje("Rio", -1460, -1380, -1700, 1700, 8 * S, 40, Color3.fromRGB(44, 58, 34), Enum.Material.Grass)
peca("Part", "Rio", Vector3.new(260 * S, 14 * S, 420 * S), em(-760, 1, -260), Color3.fromRGB(51, 69, 42), Enum.Material.Grass)

---------------------------------------------------------------- polígonos (lago, praças, cemitério, mercado) rasterizados em faixas de 2 m
local function faixas(pts, passo, fn)
	local zs = {}
	local n = #pts / 2
	local zmin, zmax = math.huge, -math.huge
	for i = 1, n do
		local z = pts[2 * i]
		zmin = math.min(zmin, z)
		zmax = math.max(zmax, z)
	end
	for z = zmin + passo / 2, zmax, passo do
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
			fn(xs[k], xs[k + 1], z - passo / 2, z + passo / 2)
		end
	end
	return zs
end

for _, pol in ipairs(M.polys) do
	local tipo, pts = pol[1], pol[3]
	if tipo == "water" then
		faixas(pts, 2, function(a, b, z0, z1)
			laje("Lago", a, b, z0, z1, 0.06, 0.2, Color3.fromRGB(70, 96, 80), Enum.Material.Glass, { Transparency = 0.1, CanCollide = false, Reflectance = 0.1 })
		end)
	elseif tipo == "park" then
		faixas(pts, 2, function(a, b, z0, z1)
			laje("Pracas", a, b, z0, z1, 0.03, 0.2, Color3.fromRGB(96, 150, 70), Enum.Material.Grass)
		end)
	elseif tipo == "cemetery" then
		faixas(pts, 2, function(a, b, z0, z1)
			laje("Cemiterio", a, b, z0, z1, 0.03, 0.2, Color3.fromRGB(180, 176, 166), Enum.Material.Concrete)
		end)
		local n = #pts / 2
		for i = 1, n do
			local j = (i % n) + 1
			local ax, az, bx, bz = pts[2 * i - 1], pts[2 * i], pts[2 * j - 1], pts[2 * j]
			local L = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
			local c = Vector3.new((ax + bx) / 2 * S, 1.1 * S, (az + bz) / 2 * S)
			if L > 0.05 then peca("Part", "Cemiterio", Vector3.new(0.3 * S, 2.2 * S, L * S), CFrame.lookAt(c, c + Vector3.new(bx - ax, 0, bz - az)), Color3.fromRGB(236, 232, 222), Enum.Material.Concrete) end
		end
	elseif tipo == "marketplace" then
		faixas(pts, 2, function(a, b, z0, z1)
			laje("Mercado", a, b, z0, z1, 5, 5 * S, Color3.fromRGB(232, 214, 176), Enum.Material.Concrete)
		end)
	end
end

---------------------------------------------------------------- ruas e calçadas
-- piso: 1 asfalto, 2 bloquete, 3 piçarra
local PISO = {
	[1] = { Color3.fromRGB(64, 66, 70), Enum.Material.Asphalt, 0.24 },
	[2] = { Color3.fromRGB(150, 140, 128), Enum.Material.Pavement, 0.18 },
	[3] = { Color3.fromRGB(184, 120, 74), Enum.Material.Ground, 0.12 },
}
local CALCADA = Color3.fromRGB(196, 190, 178)
local function faixaRua(grupo, pts, meiaLargura, yTopo, cor, mat)
	local n = #pts / 2
	for i = 1, n - 1 do
		local ax, az, bx, bz = pts[2 * i - 1], pts[2 * i], pts[2 * i + 1], pts[2 * i + 2]
		local L = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		if L > 0.05 then
			local c = Vector3.new((ax + bx) / 2 * S, yTopo - 0.25, (az + bz) / 2 * S)
			local cf = CFrame.lookAt(c, c + Vector3.new(bx - ax, 0, bz - az))
			peca("Part", grupo, Vector3.new(meiaLargura * 2 * S, 0.5, L * S), cf, cor, mat)
		end
	end
	for i = 1, n do   -- discos nas emendas para as curvas ficarem redondas
		local c = Vector3.new(pts[2 * i - 1] * S, yTopo - 0.25, pts[2 * i] * S)
		peca("Part", grupo, Vector3.new(0.5, meiaLargura * 2 * S, meiaLargura * 2 * S), CFrame.new(c) * CFrame.Angles(0, 0, math.pi / 2), cor, mat, { Shape = Enum.PartType.Cylinder })
	end
end
for _, r in ipairs(M.roads) do
	faixaRua("Calcadas", r[4], r[2] + 1.85, 0.06, CALCADA, Enum.Material.Concrete)
end
for sc = 3, 1, -1 do
	for _, r in ipairs(M.roads) do
		if r[1] == sc then
			local piso = PISO[sc]
			faixaRua("Ruas", r[4], r[2], piso[3], piso[1], piso[2])
		end
	end
end

---------------------------------------------------------------- casas
local PORTAS = { "2f6b3a", "2d5d8a", "5b3a24", "7a2a24", "e9e6dc", "3d4a4f" }
local VIDRO = Color3.fromRGB(38, 50, 58)
local rnd = Random.new(4242)
local function detalheFrente(casa, larg, alt, prof, x, y)
	-- peça fina colada na fachada (frente = +Z local da casa)
	return peca("Part", "Detalhes", Vector3.new(larg * S, alt * S, 0.12 * S), casa.CFrame * CFrame.new(x * S, y * S, prof / 2 * S + 0.06 * S), Color3.new(), Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
end
for _, h in ipairs(M.houses) do
	local x, z, w, d, alt, ry, cor, cat, andares = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8], h[9]
	local casa = peca("Part", "Casas", Vector3.new(w * S, alt * S, d * S), em(x, alt / 2, z, ry), hex(cor), Enum.Material.Concrete)
	local base = -alt / 2   -- y do chão em coordenadas locais (m)
	-- barra escura embaixo
	local barra = detalheFrente(casa, w, 0.7, d, 0, base + 0.35)
	barra.Color = hex(cor):Lerp(Color3.new(0, 0, 0), 0.28)
	if cat == 3 then
		local loja = detalheFrente(casa, w * 0.8, 2.4, d + 0.02, 0, base + 1.3)
		loja.Color = Color3.fromRGB(30, 28, 25)
	else
		local dx = (rnd:NextNumber() < 0.5 and -1 or 1) * w * 0.25
		if cat == 1 then dx = 0 end
		local porta = detalheFrente(casa, 1.0, 2.1, d + 0.02, dx, base + 1.05)
		porta.Color = hex(PORTAS[rnd:NextInteger(1, #PORTAS)])
		if cat == 1 then
			for _, sx in ipairs({ -0.3, 0.3 }) do
				detalheFrente(casa, 1.1, 1.2, d + 0.02, sx * w, base + 1.6).Color = VIDRO
			end
		else
			detalheFrente(casa, 1.6, 1.2, d + 0.02, -dx, base + 1.6).Color = VIDRO
		end
	end
	if andares == 2 then
		for _, sx in ipairs({ -0.25, 0.25 }) do
			local j = detalheFrente(casa, 1.4, 1.2, d + 0.02, sx * w, base + 4.9)
			j.Color = VIDRO
		end
	end
end

-- telhados: duas cunhas com cumeeira paralela à rua (barro ou telha de metal)
for _, r in ipairs(M.roofs) do
	local x, z, w, d, alt, rh, ry, metal = r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8]
	local cor = metal == 1 and Color3.fromRGB(150, 154, 156) or Color3.fromRGB(180, 83, 47)
	local mat = metal == 1 and Enum.Material.CorrodedMetal or Enum.Material.Slate
	local cf = em(x, alt + rh / 2, z, ry)
	-- a parte inclinada da cunha fica para a frente (-Z); a da frente da casa é girada 180°
	peca("WedgePart", "Telhados", Vector3.new(w * S, rh * S, d / 2 * S), cf * CFrame.new(0, 0, d / 4 * S) * CFrame.Angles(0, math.pi, 0), cor, mat)
	peca("WedgePart", "Telhados", Vector3.new(w * S, rh * S, d / 2 * S), cf * CFrame.new(0, 0, -d / 4 * S), cor, mat)
end

for _, m in ipairs(M.walls) do
	peca("Part", "Muros", Vector3.new(m[4] * S, 1.9 * S, 0.22 * S), em(m[1], 0.95, m[2], m[3]), hex(m[5]), Enum.Material.Concrete)
end
for _, g in ipairs(M.gates) do
	peca("Part", "Muros", Vector3.new(2.6 * S, 1.95 * S, 0.28 * S), em(g[1], 0.975, g[2], g[3]), hex(g[4]), Enum.Material.DiamondPlate)
end
for _, a in ipairs(M.awn) do
	peca("Part", "Toldos", Vector3.new(a[5] * S, 0.07 * S, 1.6 * S), em(a[1], a[3], a[2], a[4]) * CFrame.Angles(0.27, 0, 0), hex(a[6]), Enum.Material.Fabric, { CanCollide = false })
end
local CORES_PLACA = { "c2443a", "2f6aa0", "2f8f6b", "1d1f22", "7a3a8a" }
for _, s in ipairs(M.signs) do
	local p = peca("Part", "Placas", Vector3.new(s[5] * S, 0.8 * S, 0.1 * S), em(s[1], s[3], s[2], s[4]), hex(CORES_PLACA[rnd:NextInteger(1, #CORES_PLACA)]), Enum.Material.SmoothPlastic, { CanCollide = false })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.PixelsPerStud = 20
	gui.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = s[6]
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = gui
	gui.Parent = p
end
for _, t in ipairs(M.tanks) do
	peca("Part", "Caixas", Vector3.new(1.15 * S, 1.4 * S, 1.4 * S), CFrame.new(t[1] * S, t[2] * S, t[3] * S) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(42, 109, 181), Enum.Material.Plastic, { Shape = Enum.PartType.Cylinder })
end
for _, p in ipairs(M.poles) do
	peca("Part", "Postes", Vector3.new(9 * S, 0.32 * S, 0.32 * S), em(p[1], 4.5, p[2], p[3]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(170, 168, 160), Enum.Material.Concrete, { Shape = Enum.PartType.Cylinder })
	peca("Part", "Postes", Vector3.new(1.7 * S, 0.12 * S, 0.12 * S), em(p[1], 8.3, p[2], p[3]), Color3.fromRGB(150, 148, 140), Enum.Material.Concrete, { CanCollide = false })
end
for _, t in ipairs(M.trees) do
	peca("Part", "Arvores", Vector3.new(4 * S, 0.5 * S, 0.5 * S), em(t[1], 2, t[2]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(110, 80, 52), Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	peca("Part", "Arvores", Vector3.new(6 * S, 5 * S, 6 * S), em(t[1], 5.5, t[2]), Color3.fromRGB(62, 120, 54), Enum.Material.Grass, { Shape = Enum.PartType.Ball, CanCollide = false })
end

---------------------------------------------------------------- marcos: igreja matriz, coreto, mirante e prédios especiais
local function letreiro(p, face, texto, corTexto, fonte)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.PixelsPerStud = 12
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = fonte or Enum.Font.GothamBlack
	t.TextColor3 = corTexto
	t.Parent = gui
	gui.Parent = p
end
do   -- igreja (de frente para o rio, a oeste)
	local ch, tw = M.ch, M.tw
	local branco = Color3.fromRGB(244, 240, 230)
	local cx, cz = (ch.x0 + ch.x1) / 2, (ch.z0 + ch.z1) / 2
	local W, D = ch.x1 - ch.x0, ch.z1 - ch.z0
	peca("Part", "Igreja", Vector3.new(W * S, 10 * S, D * S), em(cx, 5, cz), branco, Enum.Material.Concrete)
	peca("WedgePart", "Igreja", Vector3.new(W * S, 4 * S, D / 2 * S), em(cx, 12, cz + D / 4) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(180, 83, 47), Enum.Material.Slate)
	peca("WedgePart", "Igreja", Vector3.new(W * S, 4 * S, D / 2 * S), em(cx, 12, cz - D / 4), Color3.fromRGB(180, 83, 47), Enum.Material.Slate)
	local tx, tz = (tw.x0 + tw.x1) / 2, (tw.z0 + tw.z1) / 2
	peca("Part", "Igreja", Vector3.new((tw.x1 - tw.x0) * S, 22 * S, (tw.z1 - tw.z0) * S), em(tx, 11, tz), branco, Enum.Material.Concrete)
	peca("Part", "Igreja", Vector3.new(0.4 * S, 3 * S, 0.4 * S), em(tx, 23.5, tz), Color3.fromRGB(220, 190, 90), Enum.Material.Metal)
	peca("Part", "Igreja", Vector3.new(0.4 * S, 0.4 * S, 1.8 * S), em(tx, 24.2, tz), Color3.fromRGB(220, 190, 90), Enum.Material.Metal)
	peca("Part", "Igreja", Vector3.new(0.3 * S, 4 * S, 3 * S), em(ch.x0 - 0.1, 2, cz), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
	peca("Part", "Igreja", Vector3.new(1.6 * S, 2.4 * S, 1.6 * S), em(M.statue[1], 1.2, M.statue[2]), branco, Enum.Material.Marble)
end
do   -- coreto da Praça do Arraial
	local c = M.coreto
	peca("Part", "Praca", Vector3.new(0.8 * S, 9 * S, 9 * S), em(c[1], 0.4, c[2]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(230, 226, 214), Enum.Material.Concrete, { Shape = Enum.PartType.Cylinder })
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		peca("Part", "Praca", Vector3.new(0.3 * S, 3 * S, 0.3 * S), em(c[1] + math.cos(a) * 3.8, 2.3, c[2] + math.sin(a) * 3.8), Color3.fromRGB(240, 240, 236), Enum.Material.Concrete)
	end
	peca("Part", "Praca", Vector3.new(0.6 * S, 10 * S, 10 * S), em(c[1], 4, c[2]) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(180, 83, 47), Enum.Material.Slate, { Shape = Enum.PartType.Cylinder })
end
do   -- mirante do boto (trapiche de madeira saindo da margem)
	local pr = M.pier
	peca("Part", "Mirante", Vector3.new((pr.len + 4) * S, 0.4 * S, pr.hw * 2 * S), em(pr.xs - pr.len / 2 + 1, 0.0, pr.z), Color3.fromRGB(140, 100, 62), Enum.Material.WoodPlanks)
end
do   -- letreiro MOCAJUBA na orla
	local sg = M.sign
	local p = peca("Part", "Orla", Vector3.new(14 * S, 2.6 * S, 0.5 * S), em(sg.x, 1.3, sg.z, math.atan2(1, sg.slope or 0) - math.pi / 2), Color3.fromRGB(240, 240, 236), Enum.Material.SmoothPlastic)
	letreiro(p, Enum.NormalId.Front, "MOCAJUBA", Color3.fromRGB(230, 90, 40))
	letreiro(p, Enum.NormalId.Back, "MOCAJUBA", Color3.fromRGB(230, 90, 40))
end
---------------------------------------------------------------- prédios especiais detalhados (Loja do Motociclista, Casa do Vô Bejo, Comercial Lisboa)
-- cada prédio é montado no seu próprio "chão": x para o lado, y para cima, z para a frente (rua). Medidas em metros.
local function montador(info)
	local base = em(info.x, 0, info.z, info.ry)
	local function bloco(tam, x, y, z, cor, material, extra, giro)
		return peca("Part", "Especiais", tam * S, base * CFrame.new(x * S, y * S, z * S) * (giro or CFrame.new()), cor, material, extra)
	end
	-- painel fino colado na fachada (decoração: não colide)
	local function painel(w, h, x, y, z, cor, material, extra)
		local e = { CanCollide = false, CastShadow = false }
		for k, v in pairs(extra or {}) do
			e[k] = v
		end
		return bloco(Vector3.new(w, h, 0.06), x, y, z, cor, material, e)
	end
	-- triângulo qualquer com duas cunhas (para telhado de quatro águas)
	local function triangulo(a, b, c, cor, material)
		a, b, c = base * (a * S), base * (b * S), base * (c * S)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then
			c, a = a, c
		elseif acd > bcd and acd > abd then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local direita = ac:Cross(ab).Unit
		local cima = bc:Cross(direita).Unit
		local tras = bc.Unit
		local altura = math.abs(ab:Dot(cima))
		local esp = 0.2
		peca("WedgePart", "Especiais", Vector3.new(esp, altura, math.abs(ab:Dot(tras))), CFrame.fromMatrix((a + b) / 2, direita, cima, tras), cor, material)
		peca("WedgePart", "Especiais", Vector3.new(esp, altura, math.abs(ac:Dot(tras))), CFrame.fromMatrix((a + c) / 2, -direita, cima, -tras), cor, material)
	end
	return bloco, painel, triangulo
end

-- texto numa face (frente da peça = +Z = Back no Roblox)
local function escrita(p, props)
	local gui = Instance.new("SurfaceGui")
	gui.Face = props.face or Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = props.pps or 24
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = props.tamanho or UDim2.fromScale(1, 1)
	t.Position = props.posicao or UDim2.fromScale(0, 0)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Text = props.texto
	t.TextColor3 = props.cor or Color3.new(1, 1, 1)
	if props.fonte then
		t.FontFace = props.fonte
	else
		t.Font = Enum.Font.GothamBlack
	end
	if props.contorno then
		t.TextStrokeColor3 = props.contorno
		t.TextStrokeTransparency = 0
	end
	t.Parent = gui
	return gui, t
end
local IMPACTO = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local SERIFA = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic)

-- Loja do Motociclista: parede clara, letreiro preto com letras vermelhas, emblema redondo, térreo de azulejo
local function lojaMotociclista(info)
	if not info then
		return
	end
	local bloco, painel = montador(info)
	local W, D, H = info.W, info.D, 7.4
	local fz = D / 2
	local parede = Color3.fromRGB(233, 228, 216)
	local preto = Color3.fromRGB(20, 20, 20)
	bloco(Vector3.new(W, H, D), 0, H / 2, 0, parede, Enum.Material.Concrete)
	-- letreiro
	local placa = bloco(Vector3.new(W + 0.4, 2, 0.3), 0, 4.15, fz + 0.2, preto, Enum.Material.SmoothPlastic)
	escrita(placa, { texto = "LOJA DO MOTOCICLISTA", cor = Color3.fromRGB(225, 38, 44), fonte = IMPACTO, tamanho = UDim2.fromScale(0.96, 0.62), posicao = UDim2.fromScale(0.02, 0.32) })
	-- emblema redondo com bicicleta
	local emblema = bloco(Vector3.new(0.14, 1.7, 1.7), 0, 5.95, fz + 0.42, Color3.fromRGB(43, 45, 51), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder, CanCollide = false }, CFrame.Angles(0, math.rad(90), 0))
	escrita(emblema, { face = Enum.NormalId.Right, texto = "🚲", tamanho = UDim2.fromScale(0.7, 0.7), posicao = UDim2.fromScale(0.15, 0.15) })
	escrita(emblema, { face = Enum.NormalId.Left, texto = "🚲", tamanho = UDim2.fromScale(0.7, 0.7), posicao = UDim2.fromScale(0.15, 0.15) })
	bloco(Vector3.new(0.1, 1.9, 1.9), 0, 5.95, fz + 0.38, Color3.fromRGB(216, 38, 44), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder, CanCollide = false }, CFrame.Angles(0, math.rad(90), 0))
	-- térreo: azulejo branco com barra preta embaixo
	painel(W, 2.4, 0, 1.95, fz + 0.01, Color3.fromRGB(242, 242, 238), Enum.Material.Marble)
	painel(W, 0.75, 0, 0.375, fz + 0.01, Color3.fromRGB(28, 28, 28), Enum.Material.SmoothPlastic)
	-- porta de enrolar pintada (laranja), porta de aço, grade e entrada
	local arte = painel(3.6, 2.9, -3.7, 1.5, fz + 0.04, Color3.fromRGB(226, 118, 31), Enum.Material.SmoothPlastic)
	local gArte = Instance.new("SurfaceGui")
	gArte.Face = Enum.NormalId.Back
	gArte.Parent = arte
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BorderSizePixel = 0
	fundo.BackgroundColor3 = Color3.new(1, 1, 1)
	fundo.Parent = gArte
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(242, 164, 58)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(226, 118, 31)), ColorSequenceKeypoint.new(1, Color3.fromRGB(184, 70, 26)) })
	grad.Rotation = 35
	grad.Parent = fundo
	local ciclistas = Instance.new("TextLabel")
	ciclistas.Size = UDim2.fromScale(1, 0.6)
	ciclistas.Position = UDim2.fromScale(0, 0.38)
	ciclistas.BackgroundTransparency = 1
	ciclistas.TextScaled = true
	ciclistas.Text = "🚴🚵"
	ciclistas.Parent = fundo
	painel(1.9, 2.9, 0.3, 1.5, fz + 0.04, Color3.fromRGB(167, 169, 168), Enum.Material.DiamondPlate)
	painel(1.4, 2.5, 2.4, 1.25, fz + 0.04, Color3.fromRGB(244, 244, 240), Enum.Material.SmoothPlastic)
	painel(1.0, 1.0, 2.4, 1.75, fz + 0.07, Color3.fromRGB(47, 111, 176), Enum.Material.SmoothPlastic)
	painel(1.0, 0.3, 2.4, 1.1, fz + 0.07, Color3.fromRGB(58, 138, 58), Enum.Material.SmoothPlastic)
	painel(2.0, 2.9, 4.6, 1.45, fz + 0.04, Color3.fromRGB(42, 38, 34), Enum.Material.SmoothPlastic)
	-- andar de cima: janelas em arco com grade
	for _, x in ipairs({ -3.6, 0, 3.6 }) do
		painel(1.5, 1.3, x, 5.95, fz + 0.03, Color3.fromRGB(44, 48, 52), Enum.Material.SmoothPlastic)
		bloco(Vector3.new(0.06, 1.5, 1.5), x, 6.6, fz + 0.03, Color3.fromRGB(44, 48, 52), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder, CanCollide = false }, CFrame.Angles(0, math.rad(90), 0))
		for k = -2, 2 do
			painel(0.05, 1.9, x + k * 0.26, 6.05, fz + 0.08, Color3.fromRGB(217, 217, 217), Enum.Material.Metal)
		end
	end
	-- marquise, vagas pintadas e tijolos
	bloco(Vector3.new(W, 0.16, 1), 0, 3.1, fz + 0.5, parede, Enum.Material.Concrete, { CanCollide = false })
	bloco(Vector3.new(W, 0.05, 2.3), 0, 0.27, fz + 1.15, Color3.fromRGB(107, 109, 110), Enum.Material.Asphalt, { CanCollide = false })
	bloco(Vector3.new(W, 0.06, 0.12), 0, 0.29, fz + 0.15, Color3.fromRGB(232, 194, 28), Enum.Material.SmoothPlastic, { CanCollide = false })
	for _, x in ipairs({ -W / 2 + 0.1, -W / 6, W / 6, W / 2 - 0.1 }) do
		bloco(Vector3.new(0.12, 0.06, 2.1), x, 0.29, fz + 1.2, Color3.fromRGB(232, 194, 28), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	for k = 0, 5 do
		bloco(Vector3.new(0.42, 0.2, 0.2), 3.8 + (k % 3) * 0.44, 0.1 + math.floor(k / 3) * 0.21, fz + 0.5, Color3.fromRGB(180, 83, 46), Enum.Material.Brick, { CanCollide = false })
	end
end

-- Casa do Vô Bejo (Trav. Teófilo Otoni, 225): sobrado creme, platibanda marrom com o nome, varanda com guarda-corpo branco, portões de chapa
local function casaVoBejo(info)
	if not info then
		return
	end
	local bloco, painel = montador(info)
	local W, D = info.W, info.D
	local fz = D / 2
	local creme = Color3.fromRGB(236, 227, 210)
	local marrom = Color3.fromRGB(75, 59, 52)
	local vidro = Color3.fromRGB(36, 40, 44)
	bloco(Vector3.new(W, 3.6, D), 0, 1.8, 0, creme, Enum.Material.Concrete)
	bloco(Vector3.new(W, 3.2, D - 1.6), 0, 5.2, -0.8, creme, Enum.Material.Concrete)
	bloco(Vector3.new(W, 0.25, 1.7), 0, 3.72, fz - 0.8, creme, Enum.Material.Concrete)
	bloco(Vector3.new(7.6, 1.6, D + 0.4), -3.7, 7.6, 0.2, marrom, Enum.Material.Concrete)
	bloco(Vector3.new(7.4, 1.1, D - 0.6), 3.8, 7.25, -0.3, marrom, Enum.Material.Concrete)
	local nome = painel(5.6, 1.4, -3.7, 7.6, fz + 0.43, marrom, Enum.Material.SmoothPlastic)
	escrita(nome, { texto = "Vô Bejo", cor = Color3.fromRGB(243, 233, 214), fonte = SERIFA, tamanho = UDim2.fromScale(0.9, 0.8), posicao = UDim2.fromScale(0.05, 0.1) })
	bloco(Vector3.new(0.7, 7.0, 0.7), -0.2, 3.5, fz - 0.1, creme, Enum.Material.Concrete)
	bloco(Vector3.new(0.6, 4, 0.6), -7.2, 5.6, fz - 0.2, creme, Enum.Material.Concrete)
	-- portões de chapa (prata) com grade escura em cima
	local function portao(w, h, x, corGrade)
		painel(w, h, x, h / 2, fz + 0.02, Color3.fromRGB(214, 216, 218), Enum.Material.CorrodedMetal)
		local topo = h * 0.42
		painel(w, topo, x, h - topo / 2, fz + 0.05, corGrade, Enum.Material.Metal)
		for k = 0, math.floor(w / 0.32) do
			painel(0.08, topo, x - w / 2 + 0.1 + k * 0.32, h - topo / 2, fz + 0.08, Color3.fromRGB(244, 244, 242), Enum.Material.Metal)
		end
		painel(w, 0.1, x, h - topo, fz + 0.09, Color3.fromRGB(244, 244, 242), Enum.Material.Metal)
		painel(0.04, h - topo, x, (h - topo) / 2, fz + 0.06, Color3.fromRGB(120, 122, 124), Enum.Material.Metal)
	end
	portao(4.6, 3.4, -4.6, Color3.fromRGB(59, 63, 67))
	portao(1.3, 2.6, 1.3, Color3.fromRGB(58, 43, 37))
	portao(4.4, 2.6, 4.6, Color3.fromRGB(58, 43, 37))
	-- número 225 em pé no pilar
	local num = painel(0.45, 1.6, -0.2, 2.3, fz + 0.28, creme, Enum.Material.SmoothPlastic)
	escrita(num, { texto = "2\n2\n5", cor = Color3.fromRGB(29, 29, 29), pps = 40 })
	-- faixa de pedra
	painel(W - 6, 0.7, 3, 3.25, fz + 0.02, Color3.fromRGB(110, 100, 92), Enum.Material.Slate)
	-- andar de cima: janelas e porta de vidro escuro
	for _, j in ipairs({ { -4.6, 2.4, 1.3, 5.4 }, { 1.2, 2.2, 2.3, 4.95 }, { 4.9, 2.4, 1.3, 5.4 } }) do
		painel(j[2], j[3], j[1], j[4], fz - 1.57, vidro, Enum.Material.Glass, { Reflectance = 0.15 })
	end
	-- guarda-corpo branco com barras escuras embaixo
	local branco = Color3.fromRGB(245, 245, 242)
	for _, y in ipairs({ 4.93, 4.62, 3.88 }) do
		painel(W - 0.4, 0.07, 0, y, fz - 0.05, branco, Enum.Material.SmoothPlastic)
	end
	for k = 0, 9 do
		local x = -W / 2 + 0.8 + k * (W - 1.6) / 9.5
		painel(0.9, 0.05, x, 4.85, fz - 0.03, branco, Enum.Material.SmoothPlastic)
		painel(0.9, 0.05, x, 4.7, fz - 0.03, branco, Enum.Material.SmoothPlastic)
	end
	for x = -W / 2 + 0.4, W / 2 - 0.4, 0.3 do
		painel(0.04, 0.72, x, 4.25, fz - 0.05, Color3.fromRGB(43, 43, 43), Enum.Material.Metal)
	end
	-- plantas atrás do portão
	for _, x in ipairs({ 2.3, 3.6, 5.2, 6.4 }) do
		bloco(Vector3.new(1, 1, 1) * (0.9 + math.random() * 0.4), x, 2.75, fz - 0.4, Color3.fromRGB(63, 122, 53), Enum.Material.Grass, { Shape = Enum.PartType.Ball, CanCollide = false })
	end
end

-- Comercial Lisboa: sobrado amarelo, térreo com barra vermelha e portas abertas cheias de mercadoria, toldo arredondado listrado,
-- varanda com grade preta e toalha rosa, janelas vinho e telhado de barro em quatro águas
local function comercialLisboa(info)
	if not info then
		return
	end
	local bloco, painel, triangulo = montador(info)
	local W, D = info.W, info.D
	local fz, H1, H2 = D / 2, 3.5, 3.3
	local HT = H1 + H2
	local amarelo = Color3.fromRGB(240, 201, 58)
	local vermelho = Color3.fromRGB(208, 50, 43)
	local preto = Color3.fromRGB(27, 27, 27)
	bloco(Vector3.new(W, HT, D), 0, HT / 2, 0, amarelo, Enum.Material.Concrete)
	bloco(Vector3.new(W + 0.06, 1.5, D + 0.06), 0, 0.75, 0, vermelho, Enum.Material.Concrete)
	-- fachada do térreo: pilares amarelos com base vermelha, vãos abertos com prateleiras, painel do letreiro
	painel(W, H1 - 1.6, 0, 1.6 + (H1 - 1.6) / 2, fz + 0.02, amarelo, Enum.Material.Concrete)
	painel(W, 1.6, 0, 0.8, fz + 0.02, vermelho, Enum.Material.Concrete)
	local CORES = { Color3.fromRGB(233, 75, 60), Color3.fromRGB(63, 163, 77), Color3.fromRGB(242, 194, 48), Color3.fromRGB(59, 125, 216), Color3.fromRGB(244, 244, 244), Color3.fromRGB(255, 138, 42) }
	for _, vao in ipairs({ { 0.07, 0.27 }, { 0.33, 0.5 }, { 0.7, 0.84 } }) do
		local x0, x1 = (vao[1] - 0.5) * W, (vao[2] - 0.5) * W
		local w, cx = x1 - x0, (x0 + x1) / 2
		painel(w, H1 - 0.2, cx, (H1 - 0.2) / 2, fz + 0.05, Color3.fromRGB(42, 33, 28), Enum.Material.SmoothPlastic)
		for k = 0, 3 do
			local y = 0.45 + k * 0.62
			painel(w - 0.2, 0.06, cx, y, fz + 0.09, Color3.fromRGB(90, 70, 54), Enum.Material.Wood)
			local n = math.max(3, math.floor((w - 0.3) / 0.28))
			for j = 0, n - 1 do
				local x = x0 + 0.2 + j * (w - 0.4) / math.max(1, n - 1)
				bloco(Vector3.new(0.18, 0.26, 0.16), x, y + 0.16, fz + 0.12, CORES[(j * 7 + k * 3) % #CORES + 1], Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
			end
		end
	end
	-- letreiro COMERCIAL LISBOA
	local x0, x1 = (0.5 - 0.5) * W, (0.7 - 0.5) * W
	local placa = painel(x1 - x0, 2.3, (x0 + x1) / 2, 1.45, fz + 0.06, amarelo, Enum.Material.SmoothPlastic)   -- abaixo do toldo
	local vinho = Color3.fromRGB(150, 20, 18)
	escrita(placa, { texto = "COMERCIAL", cor = vermelho, contorno = vinho, fonte = IMPACTO, tamanho = UDim2.fromScale(0.94, 0.26), posicao = UDim2.fromScale(0.03, 0.1) })
	escrita(placa, { texto = "CL", cor = vermelho, contorno = vinho, fonte = IMPACTO, tamanho = UDim2.fromScale(0.4, 0.18), posicao = UDim2.fromScale(0.3, 0.37) })
	escrita(placa, { texto = "LISBOA", cor = vermelho, contorno = vinho, fonte = IMPACTO, tamanho = UDim2.fromScale(0.98, 0.4), posicao = UDim2.fromScale(0.01, 0.56) })
	-- toldo arredondado de telha ondulada: listras vermelho-claro e creme
	local R = 1.35
	local cy = H1 - R + 0.55
	local nListras = math.max(4, math.floor(W / 1.6 + 0.5))
	local nSeg = 6
	for i = 0, nSeg - 1 do
		local a = (i + 0.5) / nSeg * math.pi / 2
		local comp = R * (math.pi / 2) / nSeg + 0.05
		for k = 0, nListras - 1 do
			local lx = -(W + 0.3) / 2 + (k + 0.5) * (W + 0.3) / nListras
			bloco(Vector3.new((W + 0.3) / nListras + 0.01, 0.06, comp), lx, cy + R * math.cos(a), fz + R * math.sin(a), k % 2 == 0 and Color3.fromRGB(217, 112, 95) or Color3.fromRGB(239, 210, 140), Enum.Material.CorrodedMetal, { CanCollide = false }, CFrame.Angles(a, 0, 0))
		end
	end
	-- varanda: laje, grade preta com arabescos e toalha rosa
	bloco(Vector3.new(W + 0.3, 0.22, 1.5), 0, H1 + 0.62, fz + 0.75, amarelo, Enum.Material.Concrete)
	local gH = 1.15
	local gy = H1 + 0.73 + gH / 2
	for _, y in ipairs({ gy + gH / 2 - 0.03, gy - gH / 2 + 0.04, gy + 0.2 }) do
		bloco(Vector3.new(W + 0.3, 0.06, 0.06), 0, y, fz + 1.48, preto, Enum.Material.Metal, { CanCollide = false })
		for _, sx in ipairs({ -1, 1 }) do
			bloco(Vector3.new(0.06, 0.06, 1.5), sx * (W / 2 + 0.14), y, fz + 0.75, preto, Enum.Material.Metal, { CanCollide = false })
		end
	end
	for x = -W / 2, W / 2 + 0.01, 0.5 do
		bloco(Vector3.new(0.04, gH, 0.04), x, gy, fz + 1.48, preto, Enum.Material.Metal, { CanCollide = false })
		-- arabesco: "S" de ferro entre as barras (dois risquinhos inclinados)
		if x < W / 2 then
			bloco(Vector3.new(0.03, 0.3, 0.03), x + 0.18, gy - 0.12, fz + 1.48, preto, Enum.Material.Metal, { CanCollide = false }, CFrame.Angles(0, 0, math.rad(35)))
			bloco(Vector3.new(0.03, 0.3, 0.03), x + 0.32, gy - 0.12, fz + 1.48, preto, Enum.Material.Metal, { CanCollide = false }, CFrame.Angles(0, 0, math.rad(-35)))
		end
	end
	bloco(Vector3.new(1.3, 0.75, 0.04), -W * 0.14, gy, fz + 1.52, Color3.fromRGB(236, 95, 168), Enum.Material.Fabric, { CanCollide = false })
	-- janelas do andar de cima com grade vinho (a segunda é porta)
	local function janela(x, y, w, h)
		painel(w, h, x, y, fz + 0.03, Color3.fromRGB(122, 31, 31), Enum.Material.Wood)
		painel(w - 0.2, h - 0.2, x, y, fz + 0.06, Color3.fromRGB(58, 20, 20), Enum.Material.SmoothPlastic)
		for k = 1, 4 do
			painel(0.04, h - 0.2, x - w / 2 + 0.1 + k * (w - 0.2) / 5, y, fz + 0.09, Color3.fromRGB(143, 42, 42), Enum.Material.Metal)
		end
		for k = 1, math.floor(h / 0.35) do
			painel(w - 0.2, 0.04, x, y - h / 2 + k * 0.35, fz + 0.09, Color3.fromRGB(143, 42, 42), Enum.Material.Metal)
		end
	end
	for _, f in ipairs({ -0.36, 0.14, 0.36 }) do
		janela(f * W, H1 + 1.9, 1.4, 1.4)
	end
	janela(-0.1 * W, H1 + 1.45, 1.4, 2.4)
	-- telhado de barro em quatro águas, beiral marrom e calha branca
	local ov = 0.9
	local rw, rd, rh = W + 2 * ov, D + 2 * ov, 2.1
	local r = math.max(rw - rd, 0) / 2
	local y0 = HT + 0.25
	local vA, vB = Vector3.new(-rw / 2, y0, -rd / 2), Vector3.new(rw / 2, y0, -rd / 2)
	local vC, vD = Vector3.new(rw / 2, y0, rd / 2), Vector3.new(-rw / 2, y0, rd / 2)
	local R1, R2 = Vector3.new(-r - 0.001, y0 + rh, 0), Vector3.new(r + 0.001, y0 + rh, 0)
	local barro = Color3.fromRGB(180, 83, 47)
	triangulo(vD, vC, R2, barro, Enum.Material.Slate)
	triangulo(vD, R2, R1, barro, Enum.Material.Slate)
	triangulo(vB, vA, R1, barro, Enum.Material.Slate)
	triangulo(vB, R1, R2, barro, Enum.Material.Slate)
	triangulo(vA, vD, R1, barro, Enum.Material.Slate)
	triangulo(vC, vB, R2, barro, Enum.Material.Slate)
	bloco(Vector3.new(rw, 0.3, rd), 0, HT + 0.12, 0, Color3.fromRGB(138, 58, 34), Enum.Material.Wood)
	bloco(Vector3.new(rw + 0.1, 0.14, 0.14), 0, HT + 0.2, rd / 2 + 0.05, Color3.fromRGB(242, 242, 240), Enum.Material.SmoothPlastic, { CanCollide = false })
	-- pneus empilhados e fardos de refrigerante na calçada
	for k = 0, 4 do
		bloco(Vector3.new(0.3, 1.1, 1.1), -0.2 * W, 0.17 + k * 0.33, fz + 0.7, Color3.fromRGB(26, 26, 26), Enum.Material.Rubber, { Shape = Enum.PartType.Cylinder }, CFrame.Angles(0, 0, math.rad(90)))
	end
	bloco(Vector3.new(0.06, 0.45, 0.45), -0.2 * W, 0.17 + 4 * 0.33 + 0.17, fz + 0.7, Color3.fromRGB(60, 60, 60), Enum.Material.Rubber, { Shape = Enum.PartType.Cylinder, CanCollide = false }, CFrame.Angles(0, 0, math.rad(90)))
	local fardos = { Color3.fromRGB(47, 138, 62), Color3.fromRGB(216, 49, 42), Color3.fromRGB(240, 138, 28) }
	for k = 0, 2 do
		for j = 0, (k > 1 and 1 or 2) do
			bloco(Vector3.new(0.75, 0.4, 0.5), -0.36 * W + j * 0.78, 0.2 + k * 0.41, fz + 0.65, fardos[(k + j) % 3 + 1], Enum.Material.Plastic)
		end
	end
end

lojaMotociclista(M.shop)
casaVoBejo(M.casa225)
comercialLisboa(M.lisboa)

---------------------------------------------------------------- limites da área jogável (paredes invisíveis; o lado do rio fica aberto)
local b = M.b
local function parede(x0, z0, x1, z1)
	local L = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
	local MAXS = 2000 / S
	local n = math.ceil(L / MAXS)
	for i = 0, n - 1 do
		local t = (i + 0.5) / n
		local p = Vector3.new((x0 + (x1 - x0) * t) * S, 30 * S, (z0 + (z1 - z0) * t) * S)
		peca("Part", "Limites", Vector3.new(4, 60 * S, L / n * S), CFrame.lookAt(p, p + Vector3.new(x1 - x0, 0, z1 - z0)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, { Transparency = 1, CastShadow = false })
	end
end
-- as paredes ficam além da última rua/casa (antes cortavam ruas que passam da borda: "parede invisível" no meio da rua)
local lx1, lz0, lz1 = b.x1, b.z0, b.z1
for _, r in ipairs(M.roads) do
	local pts = r[4]
	for k = 1, #pts / 2 do
		lx1 = math.max(lx1, pts[2 * k - 1])
		lz0 = math.min(lz0, pts[2 * k])
		lz1 = math.max(lz1, pts[2 * k])
	end
end
for _, h in ipairs(M.houses) do
	lx1 = math.max(lx1, h[1])
	lz0 = math.min(lz0, h[2])
	lz1 = math.max(lz1, h[2])
end
lx1, lz0, lz1 = lx1 + 40, lz0 - 40, lz1 + 40
parede(margemX(lz0) - 60, lz0, lx1, lz0)
parede(lx1, lz0, lx1, lz1)
parede(margemX(lz1) - 60, lz1, lx1, lz1)

raiz.Parent = workspace
workspace:SetAttribute("MapaPronto", true)
print(("[Mocajuba] mapa montado: %d casas, %d ruas"):format(#M.houses, #M.roads))
