-- Mocajuba Mortal (Roblox) — configurações compartilhadas entre servidor e jogadores
local Config = {}

Config.VERSAO = "R10 · etapa 2 (combate)"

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
	vida = 80,            -- a Lanora é a mais rápida e a mais frágil
	massa = 1.0,          -- peso relativo usado no dano das batidas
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

-- itens espalhados pela cidade (mesmos do jogo do navegador)
Config.ITENS = {
	metralhadora = { nome = "Metralhadora", icone = "🔫", cor = Color3.fromRGB(255, 204, 51), tempo = 20 },
	foguete = { nome = "Foguetes", icone = "🚀", cor = Color3.fromRGB(255, 85, 51), tempo = 20, municao = 2 },
	minas = { nome = "Minas", icone = "💣", cor = Color3.fromRGB(255, 42, 122), tempo = 20, municao = 3 },
	espinhos = { nome = "Aríete de espinhos", icone = "⚔️", cor = Color3.fromRGB(216, 221, 226), tempo = 9 },
	nitro = { nome = "Nitro", icone = "🔥", cor = Color3.fromRGB(63, 169, 255), tempo = 5 },
	escudo = { nome = "Escudo", icone = "🛡️", cor = Color3.fromRGB(77, 255, 195), tempo = 12 },
	reparo = { nome = "Kit de reparo", icone = "🔧", cor = Color3.fromRGB(68, 221, 85), cura = 45 },
}
Config.SORTEIO_ITENS = { "metralhadora", "metralhadora", "foguete", "foguete", "minas", "espinhos", "espinhos", "nitro", "escudo", "reparo", "reparo" }
Config.QTD_ITENS = 32

-- dano das armas (em pontos de vida) e alcance (em metros)
Config.DANO = {
	bala = 4.2,           -- metralhadora: 10 tiros por segundo
	foguete = 28, raioFoguete = 6.5,
	mina = 48, raioMina = 6.5, gatilhoMina = 2.8,
}

-- zona de fumaça de queimada: {espera, fechamento, raio final (m)} de cada etapa; vida por segundo fora da zona
Config.ZONA = {
	etapas = { { 40, 35, 330 }, { 30, 30, 190 }, { 25, 25, 105 }, { 20, 20, 50 }, { 15, 20, 0 } },
	dps = { 2, 4, 7, 12, 20 },
}

return Config
