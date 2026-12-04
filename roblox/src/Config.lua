-- Mocajuba Mortal (Roblox) — configurações compartilhadas entre servidor e jogadores
local Config = {}

Config.VERSAO = "R2 · etapa 1 (protótipo)"

-- 1 metro do jogo original = S studs no Roblox
Config.S = 3.5

-- gravidade um pouco mais forte que a real para o carro ficar "colado" no chão
Config.GRAVIDADE = 9.81 * Config.S * 1.6

-- carro do protótipo (inspirado na Lanora). Medidas em metros, convertidas com S.
Config.CARRO = {
	nome = "Lanora",
	comprimento = 4.0,
	largura = 1.84,
	entreEixos = 2.62,
	raioRoda = 0.40,
	altura = 1.5,
	velocidadeMax = 41,   -- m/s (igual ao jogo original)
	aceleracao = 25.5,    -- m/s²
	re = 0.45,            -- fração da velocidade máxima em marcha à ré
	freio = 38,           -- m/s²
	curva = 2.45,         -- rad/s na velocidade ideal
	aderencia = 9,        -- quanto o carro "segura" a derrapagem (maior = menos derrapa)
}

-- cores possíveis dos carros dos jogadores (sorteadas na entrada)
Config.CORES = {
	Color3.fromRGB(42, 111, 216),   -- azul Lanora
	Color3.fromRGB(214, 52, 48),
	Color3.fromRGB(243, 196, 57),
	Color3.fromRGB(64, 160, 92),
	Color3.fromRGB(236, 120, 40),
	Color3.fromRGB(150, 80, 190),
	Color3.fromRGB(240, 240, 236),
	Color3.fromRGB(40, 40, 44),
}

return Config
