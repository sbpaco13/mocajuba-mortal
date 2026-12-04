-- Mocajuba Mortal (Roblox) — física arcade do carro (roda no aparelho do jogador), batidas, rodas, velocímetro e botão de desvirar
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Fisica = require(ReplicatedStorage:WaitForChild("Fisica"))
local M = HttpService:JSONDecode(require(ReplicatedStorage:WaitForChild("MapData")))
local S = Config.S
local player = Players.LocalPlayer
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local rBatida = Remotos:WaitForChild("Batida")
local rEmpurrao = Remotos:WaitForChild("Empurrao")

local ALTURA_CHASSI = Fisica.ALTURA_CHASSI
local COMPRESSAO_REPOUSO = Fisica.COMPRESSAO_REPOUSO

---------------------------------------------------------------- água: rio (oeste da margem) e lago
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
local function naAgua(pos)
	local x, z = pos.X / S, pos.Z / S
	if x < margemX(z) - 1 then
		return true
	end
	for _, p in ipairs(lagos) do
		if dentro(p, x, z) then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- HUD
local gui = Instance.new("ScreenGui")
gui.Name = "HUDCarro"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local vel = Instance.new("TextLabel")
vel.AnchorPoint = Vector2.new(1, 1)
vel.Position = UDim2.new(1, -24, 1, -24)
vel.Size = UDim2.fromOffset(220, 70)
vel.BackgroundTransparency = 1
vel.Font = Enum.Font.GothamBlack
vel.TextScaled = true
vel.TextColor3 = Color3.new(1, 1, 1)
vel.TextStrokeTransparency = 0.5
vel.TextXAlignment = Enum.TextXAlignment.Right
vel.Text = "0 km/h"
vel.Parent = gui

local titulo = Instance.new("TextLabel")
titulo.AnchorPoint = Vector2.new(0.5, 0)
titulo.Position = UDim2.new(0.5, 0, 0, 8)
titulo.Size = UDim2.fromOffset(340, 36)
titulo.BackgroundTransparency = 1
titulo.Font = Enum.Font.GothamBlack
titulo.RichText = true
titulo.TextScaled = true
titulo.TextXAlignment = Enum.TextXAlignment.Center
titulo.TextColor3 = Color3.new(1, 1, 1)
titulo.TextStrokeTransparency = 0.4
titulo.Text = 'MOCAJUBA <font color="#ff7a2f">MORTAL</font>'
titulo.Parent = gui
local versao = Instance.new("TextLabel")
versao.AnchorPoint = Vector2.new(0.5, 0)
versao.Position = UDim2.new(0.5, 0, 0, 44)
versao.Size = UDim2.fromOffset(340, 18)
versao.BackgroundTransparency = 1
versao.Font = Enum.Font.Gotham
versao.TextSize = 14
versao.TextXAlignment = Enum.TextXAlignment.Center
versao.TextColor3 = Color3.new(1, 1, 1)
versao.TextStrokeTransparency = 0.6
versao.Text = Config.VERSAO
versao.Parent = gui

local aviso = Instance.new("TextLabel")
aviso.AnchorPoint = Vector2.new(0.5, 0)
aviso.Position = UDim2.new(0.5, 0, 0, 80)
aviso.Size = UDim2.fromOffset(600, 50)
aviso.BackgroundTransparency = 1
aviso.Font = Enum.Font.GothamBlack
aviso.TextScaled = true
aviso.TextColor3 = Color3.fromRGB(255, 122, 47)
aviso.TextStrokeTransparency = 0.3
aviso.Text = ""
aviso.Parent = gui

local botao = Instance.new("TextButton")
botao.AnchorPoint = Vector2.new(1, 1)
botao.Position = UDim2.new(1, -24, 1, -100)
botao.Size = UDim2.fromOffset(150, 46)
botao.BackgroundColor3 = Color3.fromRGB(30, 26, 24)
botao.BackgroundTransparency = 0.25
botao.Font = Enum.Font.GothamBold
botao.TextScaled = true
botao.TextColor3 = Color3.new(1, 1, 1)
botao.Text = "🔄 Desvirar (R)"
local canto = Instance.new("UICorner")
canto.CornerRadius = UDim.new(0, 10)
canto.Parent = botao
botao.Parent = gui

---------------------------------------------------------------- carro do jogador
local carro, chassi, banco
local st   -- estado da física do meu carro (módulo Fisica)
local paredeParams = RaycastParams.new()
paredeParams.FilterType = Enum.RaycastFilterType.Exclude
paredeParams.RespectCanCollide = true
local virado = 0
local pedidoReset = false
local velAnt = nil          -- velocidade do meu carro no quadro anterior
local velOutros = {}        -- velocidade dos outros carros no quadro anterior
local contato = {}          -- [carro] = último toque
local avisado = {}          -- [carro] = última batida avisada
local caiuNaAgua = false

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

local function prepararCarro(m)
	carro = m
	chassi = m:WaitForChild("Chassi")
	banco = m:WaitForChild("Banco")
	st = Fisica.preparar(m, { m, player.Character or false, workspace:FindFirstChild("Itens") or false, workspace:FindFirstChild("Armas") or false })
	local ignorar = { m }
	local mapa = workspace:FindFirstChild("Mapa")
	-- a borda invisível do mapa só segura o carro, não machuca
	local extras = { player.Character or false, workspace:FindFirstChild("Itens") or false, workspace:FindFirstChild("Armas") or false, workspace:FindFirstChild("Carros") or false, mapa and mapa:FindFirstChild("Limites") or false }
	for _, x in ipairs(extras) do
		if x then
			table.insert(ignorar, x)
		end
	end
	paredeParams.FilterDescendantsInstances = ignorar
	velAnt = nil
	caiuNaAgua = false
	-- encostou em outro carro: guarda para medir a batida
	for _, nome in ipairs({ "Chassi", "Corpo" }) do
		local parte = m:FindFirstChild(nome)
		if parte then
			parte.Touched:Connect(function(outra)
				local outro = outra:FindFirstAncestorWhichIsA("Model")
				while outro and outro.Parent ~= workspace:FindFirstChild("Carros") do
					outro = outro:FindFirstAncestorWhichIsA("Model")
				end
				if outro and outro ~= carro then
					contato[outro] = os.clock()
				end
			end)
		end
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
end

local function nascimentoMaisPerto(pos)
	local melhor, bd = nil, math.huge
	for _, sp in ipairs(M.spawns) do
		local d = (Vector3.new(sp[1] * S, 0, sp[2] * S) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
		if d < bd then
			melhor, bd = sp, d
		end
	end
	return melhor
end

local function reposicionar(cf)
	chassi.AssemblyLinearVelocity = Vector3.zero
	chassi.AssemblyAngularVelocity = Vector3.zero
	carro:PivotTo(cf)
end

local function desvirar()
	local p = chassi.Position
	local f = chassi.CFrame.LookVector
	f = Vector3.new(f.X, 0, f.Z)
	if f.Magnitude < 0.1 then
		f = Vector3.new(0, 0, -1)
	end
	local pos = Vector3.new(p.X, ALTURA_CHASSI + 1.5, p.Z)
	reposicionar(CFrame.lookAt(pos, pos + f.Unit))
end

rEmpurrao.OnClientEvent:Connect(function(dv)
	if chassi and chassi.Parent and typeof(dv) == "Vector3" then
		chassi:ApplyImpulse(dv * chassi.AssemblyMass)
	end
end)

local function voltarParaRua(msg)
	local sp = nascimentoMaisPerto(chassi.Position)
	local pos = Vector3.new(sp[1] * S, ALTURA_CHASSI + 1.5, sp[2] * S)
	reposicionar(CFrame.lookAt(pos, pos + Vector3.new(sp[3], 0, sp[4])))
	aviso.Text = msg
	task.delay(2.5, function()
		if aviso.Text == msg then
			aviso.Text = ""
		end
	end)
end

botao.Activated:Connect(function()
	pedidoReset = true
end)
UserInputService.InputBegan:Connect(function(input, processado)
	if not processado and input.KeyCode == Enum.KeyCode.R then
		pedidoReset = true
	end
end)

---------------------------------------------------------------- física arcade (a cada quadro, no aparelho do dono)
RunService.Heartbeat:Connect(function(dt)
	if not carro or not carro.Parent then
		local m = meuCarro()
		if m and m:FindFirstChild("Chassi") then
			prepararCarro(m)
		else
			return
		end
	end
	if banco.Occupant == nil or carro:GetAttribute("Morto") then
		Fisica.desligar(st)
		return
	end
	dt = math.min(dt, 1 / 20)
	local frente = chassi.CFrame.LookVector
	local up = chassi.CFrame.UpVector
	local v = Fisica.passo(st, dt, banco.ThrottleFloat, banco.SteerFloat)
	local vLin = chassi.AssemblyLinearVelocity

	-- batidas: comparo a velocidade com a do quadro anterior
	if velAnt and not chassi.Anchored then
		local plana = Vector3.new(velAnt.X, 0, velAnt.Z)
		local agoraV = Vector3.new(vLin.X, 0, vLin.Z)
		local queda = plana.Magnitude > 1 and (plana.Magnitude - agoraV:Dot(plana.Unit)) or 0
		local bateuCarro = false
		for outro, t in pairs(contato) do
			if os.clock() - t < 0.15 and outro.Parent and outro.PrimaryPart and (not avisado[outro] or os.clock() - avisado[outro] > 0.4) then
				local d = outro.PrimaryPart.Position - chassi.Position
				d = Vector3.new(d.X, 0, d.Z)
				if d.Magnitude > 0.1 then
					local n = d.Unit
					local vo = velOutros[outro] or outro.PrimaryPart.AssemblyLinearVelocity
					local atk = math.max(0, plana:Dot(n)) / S
					local rel = (plana - Vector3.new(vo.X, 0, vo.Z)):Dot(n) / S
					local aponta = math.max(0, frente:Dot(n))
					if rel > 3 then
						avisado[outro] = os.clock()
						bateuCarro = true
						rBatida:FireServer("carro", atk, rel, aponta, outro)
					end
				end
			end
		end
		-- batida em parede: só vale se houver mesmo algo sólido e "de pé" na frente do carro
		-- (evita dano falso por engasgo da física, emenda do asfalto ou queda de quadros)
		if not bateuCarro and queda > 2.2 * S and dt < 0.1 and (not avisado.parede or os.clock() - avisado.parede > 0.4) then
			local dir = plana.Unit
			local alcance = (carro:GetAttribute("Comprimento") or 4) * S * 0.5 + plana.Magnitude * dt * 2 + 2
			local origem = chassi.Position + Vector3.new(0, 0.6, 0)
			local achou = workspace:Spherecast(origem, 0.9, dir * alcance, paredeParams)
			if achou and math.abs(achou.Normal.Y) < 0.6 then
				avisado.parede = os.clock()
				rBatida:FireServer("parede", queda / S, 0, 0, nil)
			end
		end
	end
	velAnt = vLin
	local pasta = workspace:FindFirstChild("Carros")
	if pasta then
		for _, m in ipairs(pasta:GetChildren()) do
			if m ~= carro and m.PrimaryPart then
				velOutros[m] = m.PrimaryPart.AssemblyLinearVelocity
			end
		end
	end

	-- caiu no rio ou no lago, ficou de ponta-cabeça ou pediu para desvirar
	local agua = naAgua(chassi.Position)
	if agua or chassi.Position.Y < -6 * S then
		if workspace:GetAttribute("Estado") == "jogo" then
			if not caiuNaAgua then
				caiuNaAgua = true
				local x, z = chassi.Position.X / S, chassi.Position.Z / S
				rBatida:FireServer("agua", x < margemX(z) - 1 and "rio" or "lago", 0, 0, nil)
			end
		else
			voltarParaRua("Caiu na água! 🌊")
		end
	elseif pedidoReset then
		pedidoReset = false
		desvirar()
	else
		virado = (up.Y < 0.3) and (virado + dt) or 0
		if virado > 2 then
			virado = 0
			desvirar()
		end
	end

	vel.Text = string.format("%d km/h", math.floor(math.abs(v) / S * 3.6 + 0.5))
end)

---------------------------------------------------------------- rodas girando e esterçando (todos os carros, só na tela deste jogador)
local giro = {}
RunService.RenderStepped:Connect(function(dt)
	local pasta = workspace:FindFirstChild("Carros")
	if not pasta then
		return
	end
	for _, m in ipairs(pasta:GetChildren()) do
		local ch = m:FindFirstChild("Chassi")
		local rodas = m:FindFirstChild("Rodas")
		local bc = m:FindFirstChild("Banco")
		if ch and rodas then
			local v = ch.AssemblyLinearVelocity:Dot(ch.CFrame.LookVector)
			giro[m] = ((giro[m] or 0) + v / (m:GetAttribute("RaioRoda") or 1.4) * dt) % (math.pi * 2)
			local esterco = -(m:GetAttribute("Volante") or (bc and bc.SteerFloat) or 0) * 0.45   -- bots avisam o volante por atributo
			for _, roda in ipairs(rodas:GetChildren()) do
				local eixo = roda:FindFirstChild("Eixo")
				if eixo then
					local dy = 0
					if m == carro then
						local i = tonumber(string.sub(roda.Name, 5))
						if i and st and st.compressao[i] then
							dy = st.compressao[i] - COMPRESSAO_REPOUSO
						end
					end
					local e = roda:GetAttribute("Frente") and esterco or 0
					eixo.Transform = CFrame.new(0, dy, 0) * CFrame.Angles(0, e, 0) * CFrame.Angles(-giro[m], 0, 0)
				end
			end
		end
	end
	for m in pairs(giro) do
		if not m.Parent then
			giro[m] = nil
		end
	end
end)
