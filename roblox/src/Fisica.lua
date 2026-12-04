-- Mocajuba Mortal (Roblox) — física arcade do carro, igual para o jogador (no aparelho dele) e para os bots (no servidor)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local S = Config.S

local Fisica = {}
Fisica.ALTURA_CHASSI = 2.0
Fisica.COMPRESSAO_REPOUSO = 0.6
Fisica.CURSO = Fisica.ALTURA_CHASSI + Fisica.COMPRESSAO_REPOUSO   -- alcance do raio da suspensão

local function limitar(v, a, b)
	return math.max(a, math.min(b, v))
end
Fisica.limitar = limitar

-- junta as peças de um carro e os números dele; ignorar = o que os raios da suspensão não enxergam
function Fisica.preparar(m, ignorar)
	local chassi = m:WaitForChild("Chassi")
	local st = { carro = m, chassi = chassi, molas = {}, compressao = { 0, 0, 0, 0 } }
	for i = 1, 4 do
		st.molas[i] = {
			forca = chassi:WaitForChild("ForcaMola" .. i),
			anexo = chassi:WaitForChild("Mola" .. i),
		}
	end
	st.tracao = chassi:WaitForChild("Tracao")
	st.VMAX = (m:GetAttribute("VelMax") or 36) * S
	st.ACEL = (m:GetAttribute("Acel") or 22) * S
	st.CURVA = m:GetAttribute("Curva") or 2.4
	st.ADER = m:GetAttribute("Aderencia") or 9
	st.raio = RaycastParams.new()
	st.raio.FilterType = Enum.RaycastFilterType.Exclude
	local lista = {}
	for _, x in ipairs(ignorar) do
		if x then
			table.insert(lista, x)
		end
	end
	st.raio.FilterDescendantsInstances = lista
	return st
end

-- carro sem motorista (morto, parado): solta tudo
function Fisica.desligar(st)
	st.tracao.Force = Vector3.zero
	for i = 1, 4 do
		st.molas[i].forca.Force = Vector3.zero
	end
end

-- um quadro de física: acel e volante de -1 a 1. Devolve a velocidade para a frente e quantas rodas tocam o chão
function Fisica.passo(st, dt, acel, volante)
	local chassi, carro = st.chassi, st.carro
	local cf = chassi.CFrame
	local up, frente, direita = cf.UpVector, cf.LookVector, cf.RightVector
	local massa = chassi.AssemblyMass
	local g = workspace.Gravity
	local vLin = chassi.AssemblyLinearVelocity
	local vAng = chassi.AssemblyAngularVelocity
	local centro = chassi.AssemblyCenterOfMass

	-- suspensão: um raio por roda
	local CR = Fisica.COMPRESSAO_REPOUSO
	local k = massa * g / (4 * CR)
	local amort = 2 * 0.55 * math.sqrt(k * massa / 4)
	local noChao = 0
	for i = 1, 4 do
		local mola = st.molas[i]
		local ponto = mola.anexo.WorldPosition
		local res = workspace:Raycast(ponto, -up * Fisica.CURSO, st.raio)
		if res then
			local dist = (res.Position - ponto).Magnitude
			local x = Fisica.CURSO - dist
			local vp = vLin + vAng:Cross(ponto - centro)
			local f = math.max(0, k * x - amort * vp:Dot(up))
			mola.forca.Force = up * f
			st.compressao[i] = x
			noChao += 1
		else
			mola.forca.Force = Vector3.zero
			st.compressao[i] = 0
		end
	end

	-- direção e tração
	local VMAX, ACEL = st.VMAX, st.ACEL
	local nitro = (carro:GetAttribute("Nitro") or 0) > 0
	local vmax = nitro and VMAX * 1.35 or VMAX
	local v = vLin:Dot(frente)
	local lateral = vLin:Dot(direita)
	local F = Vector3.zero
	if noChao > 0 then
		local a = 0
		if acel > 0 then
			a = (v < vmax) and ACEL * acel * (nitro and 1.8 or 1) * (1 - 0.6 * limitar(v / vmax, 0, 1) ^ 2) or 0
		elseif acel < 0 then
			if v > 2 then
				a = -Config.FREIO * S
			elseif v > -VMAX * Config.RE then
				a = ACEL * 0.6 * acel
			end
		else
			a = -limitar(v * 0.9, -6 * S, 6 * S)   -- motor solto: o carro vai perdendo velocidade
		end
		F += frente * massa * a
		-- aderência: segura a derrapagem lateral (menos segura em alta velocidade, para dar um "drift")
		local aderencia = st.ADER * (1 - 0.35 * limitar(math.abs(v) / VMAX, 0, 1))
		F += -direita * lateral * massa * aderencia
		-- volante: gira o carro em torno do próprio eixo vertical
		local fator = limitar(math.abs(v) / (5 * S), 0, 1) * (1 - 0.3 * limitar(math.abs(v) / VMAX, 0, 1))
		local sentido = v >= 0 and 1 or -1
		local alvo = -volante * st.CURVA * fator * sentido
		local atual = vAng:Dot(up)
		local novo = atual + (alvo - atual) * math.min(1, dt * 10)
		chassi.AssemblyAngularVelocity = vAng - up * atual + up * novo
	end
	st.tracao.Force = F
	return v, noChao
end

-- põe o carro de pé no mesmo lugar, virado para onde já estava indo
function Fisica.desvirar(st)
	local chassi = st.chassi
	local p = chassi.Position
	local f = chassi.CFrame.LookVector
	f = Vector3.new(f.X, 0, f.Z)
	if f.Magnitude < 0.1 then
		f = Vector3.new(0, 0, -1)
	end
	local pos = Vector3.new(p.X, Fisica.ALTURA_CHASSI + 1.5, p.Z)
	chassi.AssemblyLinearVelocity = Vector3.zero
	chassi.AssemblyAngularVelocity = Vector3.zero
	st.carro:PivotTo(CFrame.lookAt(pos, pos + f.Unit))
end

---------------------------------------------------------------- água: rio (oeste da margem) e lago
function Fisica.agua(M)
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
	local lagos = {}
	for _, pol in ipairs(M.polys) do
		if pol[1] == "water" then
			table.insert(lagos, pol[3])
		end
	end
	local function dentro(pts, x, z)
		local n, c = #pts / 2, false
		local j = n
		for i = 1, n do
			local xi, zi, xj, zj = pts[2 * i - 1], pts[2 * i], pts[2 * j - 1], pts[2 * j]
			if ((zi > z) ~= (zj > z)) and (x < (xj - xi) * (z - zi) / (zj - zi) + xi) then
				c = not c
			end
			j = i
		end
		return c
	end
	-- x, z em metros; devolve nil (seco), "rio" ou "lago"; folga = metros a mais de margem
	local function naAgua(x, z, folga)
		folga = folga or 0
		if x < margemX(z) - 1 + folga then
			return "rio"
		end
		for _, p in ipairs(lagos) do
			if dentro(p, x, z) then
				return "lago"
			end
		end
		return nil
	end
	return naAgua, margemX
end

return Fisica
