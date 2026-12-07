-- Mocajuba Mortal (Roblox) — sons: motor de cada carro, pneu cantando, nitro, rio, cigarras, efeitos e a música da garagem
-- Os sons são os mesmos do jogo do navegador. Cada um precisa de um ID em Config.SONS; som sem ID fica mudo.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local M = HttpService:JSONDecode(require(ReplicatedStorage:WaitForChild("MapData")))
local S = Config.S
local SONS = Config.SONS or {}
local player = Players.LocalPlayer
local rSom = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("Som")

local ALCANCE = 160 * S   -- até onde se ouve um som (como no navegador)

local function idDe(nome)
	local s = SONS[nome]
	if not s or not s.id or s.id == "" or s.id == "0" then
		return nil
	end
	local id = tostring(s.id)
	if not string.find(id, "rbxassetid://", 1, true) then
		id = "rbxassetid://" .. id
	end
	return id, s.vol or 0.5
end

local function novoSom(nome, pai, props)
	local id, vol = idDe(nome)
	if not id then
		return nil
	end
	local snd = Instance.new("Sound")
	snd.Name = "Som_" .. nome
	snd.SoundId = id
	snd.Volume = vol
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 12 * S
	snd.RollOffMaxDistance = ALCANCE
	for k, v in pairs(props or {}) do
		snd[k] = v
	end
	snd.Parent = pai
	return snd
end

---------------------------------------------------------------- efeitos soltos (tiro, explosão, batida...): tocam num ponto do mapa, ou "na cabeça" quando não têm posição
local ancora = Instance.new("Part")
ancora.Name = "SonsLocais"
ancora.Anchored, ancora.CanCollide, ancora.CanQuery, ancora.CanTouch = true, false, false, false
ancora.Transparency = 1
ancora.Size = Vector3.new(1, 1, 1)
ancora.Position = Vector3.zero
ancora.Parent = workspace

local function tocar(nome, pos, vol)
	local id, base = idDe(nome)
	if not id then
		return
	end
	local pai
	if typeof(pos) == "Vector3" then
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - pos).Magnitude > ALCANCE then
			return   -- longe demais: nem cria
		end
		local a = Instance.new("Attachment")
		a.WorldPosition = pos
		a.Parent = ancora
		pai = a
	else
		pai = SoundService
	end
	local snd = Instance.new("Sound")
	snd.SoundId = id
	snd.Volume = base * (vol or 1)
	snd.PlaybackSpeed = 0.94 + math.random() * 0.12   -- um pouquinho diferente a cada vez
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 12 * S
	snd.RollOffMaxDistance = ALCANCE
	snd.Parent = pai
	snd:Play()
	snd.Ended:Once(function()
		if pai ~= SoundService then
			pai:Destroy()
		else
			snd:Destroy()
		end
	end)
	task.delay(6, function()   -- segurança: se o som não carregar, some mesmo assim
		if pai.Parent and pai ~= SoundService then
			pai:Destroy()
		elseif snd.Parent then
			snd:Destroy()
		end
	end)
end
rSom.OnClientEvent:Connect(tocar)

---------------------------------------------------------------- motores (um por carro perto da câmera), pneu e nitro
local PITCH = { compacto = 1.08, mono = 1, suv = 0.86, jipe = 0.8, kwid = 1.14 }
local motores = {}   -- [modelo] = { som, nitro, velAnt }

local function motorDe(m)
	local e = motores[m]
	if e then
		return e
	end
	local ch = m.PrimaryPart
	if not ch then
		return nil
	end
	local eletrico = m:GetAttribute("Tipo") == "eletrico"
	e = {
		eletrico = eletrico,
		som = novoSom(eletrico and "motor_eletrico" or "motor", ch, { Looped = true, Volume = 0 }),
		nitro = novoSom("nitro", ch, { Looped = true, Volume = 0 }),
		pm = PITCH[m:GetAttribute("Tipo") or ""] or 1,
		velAnt = 0,
		acel = 0,
	}
	if e.som then
		e.som.TimePosition = math.random() * 4
		e.som:Play()
	end
	if e.nitro then
		e.nitro:Play()
	end
	motores[m] = e
	return e
end

local function pararMotor(m)
	local e = motores[m]
	if e then
		if e.som then
			e.som:Destroy()
		end
		if e.nitro then
			e.nitro:Destroy()
		end
		motores[m] = nil
	end
end

-- giro do motor com marchas (o mesmo cálculo do navegador): devolve a velocidade de reprodução e o volume
local function giro(sp, acel, eletrico, pm)
	if eletrico then
		return (70 + sp * 5) / 70, 0.35 + math.min(1, sp / 40) * 0.45
	end
	local MARCHA = 9
	local marcha = math.min(4, math.floor(sp / MARCHA))
	local frac = (sp - marcha * MARCHA) / MARCHA
	local rpm = marcha == 0 and 850 + frac * 4700 or 2400 + frac * 3400
	rpm += acel * (sp < 2 and 1500 or 250)
	rpm = math.min(6600, rpm)
	local vel = (0.62 + (rpm - 850) / 5750 * 1.4) * pm
	local vol = 0.45 + acel * 0.3 + math.min(1, sp / 40) * 0.2
	return vel, vol
end

local pneu = novoSom("pneu", SoundService, { Looped = true, Volume = 0 })
if pneu then
	pneu:Play()
end

---------------------------------------------------------------- ambiente: rio (perto da margem) e cigarras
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
local rio = novoSom("rio", SoundService, { Looped = true, Volume = 0 })
local cigarras = novoSom("cigarras", SoundService, { Looped = true, Volume = 0 })
local musica = novoSom("musica_garagem", SoundService, { Looped = true, Volume = 0 })
for _, s in ipairs({ rio, cigarras }) do
	if s then
		s:Play()
	end
end
local VOL_RIO = (SONS.rio and SONS.rio.vol) or 1
local VOL_CIG = (SONS.cigarras and SONS.cigarras.vol) or 1
local VOL_MUS = (SONS.musica_garagem and SONS.musica_garagem.vol) or 0.45

local function aproximar(atual, alvo, dt, vel)
	return atual + (alvo - atual) * math.min(1, dt * vel)
end

local function garagemAberta()
	local g = player:FindFirstChild("PlayerGui")
	local gar = g and g:FindFirstChild("Garagem")
	local p = gar and gar:FindFirstChild("Painel", true)
	return p ~= nil and p.Visible
end

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local estado = workspace:GetAttribute("Estado")
	local emJogo = estado == "contagem" or estado == "jogo" or estado == "fim"
	local foco = cam.CameraSubject
	local focoModelo = foco and foco:FindFirstAncestorWhichIsA("Model")
	-- com a música tocando (garagem aberta ou entre partidas), motor e ambiente ficam bem baixinhos
	local tocarMus = garagemAberta() or estado == "espera" or estado == "fim"
	local abafar = tocarMus and 0.08 or 1

	-- motores: só dos carros vivos perto da câmera
	local pasta = workspace:FindFirstChild("Carros")
	local vistos = {}
	for _, m in ipairs(pasta and pasta:GetChildren() or {}) do
		local ch = m.PrimaryPart
		if ch and emJogo and not m:GetAttribute("Morto") and (ch.Position - camPos).Magnitude < ALCANCE then
			local e = motorDe(m)
			if e then
				vistos[m] = true
				local v = ch.AssemblyLinearVelocity
				local sp = Vector3.new(v.X, 0, v.Z).Magnitude / S   -- m/s
				-- acelerador: do meu carro eu sei; dos outros, deduzo pelo ganho de velocidade
				local acel
				local banco = m:FindFirstChild("Banco")
				if banco and banco:IsA("VehicleSeat") and banco.Occupant and banco.Occupant.Parent == player.Character then
					acel = math.abs(banco.ThrottleFloat)
				else
					acel = (sp > e.velAnt + 0.02) and 1 or 0
				end
				e.acel = aproximar(e.acel, acel, dt, 6)
				e.velAnt = sp
				local vel, vol = giro(sp, e.acel, e.eletrico, e.pm)
				if e.som then
					e.som.PlaybackSpeed = aproximar(e.som.PlaybackSpeed, vel, dt, 10)
					local base = SONS[e.eletrico and "motor_eletrico" or "motor"].vol or 1
					-- o carro que estou seguindo fica mais alto que os outros
					e.som.Volume = aproximar(e.som.Volume, base * vol * (m == focoModelo and 1 or 0.7) * abafar, dt, 6)
				end
				if e.nitro then
					local alvoN = (m:GetAttribute("Nitro") or 0) > 0 and (SONS.nitro.vol or 1) * 0.6 or 0
					e.nitro.Volume = aproximar(e.nitro.Volume, alvoN * abafar, dt, 8)
				end
			end
		end
	end
	for m in pairs(motores) do
		if not vistos[m] then
			pararMotor(m)
		end
	end

	-- pneu cantando: derrapagem lateral do carro que estou seguindo
	if pneu then
		local alvoP = 0
		if emJogo and focoModelo and focoModelo.PrimaryPart and not focoModelo:GetAttribute("Morto") then
			local ch = focoModelo.PrimaryPart
			local lateral = math.abs(ch.AssemblyLinearVelocity:Dot(ch.CFrame.RightVector)) / S
			alvoP = math.clamp((lateral - 3) / 8, 0, 1) * (SONS.pneu.vol or 1) * 0.5 * abafar
		end
		pneu.Volume = aproximar(pneu.Volume, alvoP, dt, 10)
	end

	-- rio: mais alto perto da margem
	if rio then
		local x, z = camPos.X / S, camPos.Z / S
		local d = math.max(0, x - margemX(z))
		rio.Volume = aproximar(rio.Volume, VOL_RIO * 0.35 * math.clamp(1 - d / 120, 0, 1) * abafar, dt, 2)
	end
	if cigarras then
		cigarras.Volume = aproximar(cigarras.Volume, VOL_CIG * 0.08 * abafar, dt, 1)
	end

	-- música: com a garagem aberta ou entre partidas
	if musica then
		local alvoM = tocarMus and VOL_MUS or 0
		musica.Volume = aproximar(musica.Volume, alvoM, dt, tocarMus and 1.5 or 3)
		if alvoM > 0 and not musica.IsPlaying then
			musica:Play()
		elseif alvoM == 0 and musica.IsPlaying and musica.Volume < 0.01 then
			musica:Pause()
		end
	end
end)
