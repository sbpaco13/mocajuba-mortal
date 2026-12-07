-- Mocajuba Mortal (Roblox) — configurações compartilhadas entre servidor e jogadores
local Config = {}

Config.VERSAO = "R23 · etapa 4 (garagem)"

-- 1 metro do jogo original = S studs no Roblox
Config.S = 3.5

-- gravidade um pouco mais forte que a real para o carro ficar "colado" no chão
Config.GRAVIDADE = 9.81 * Config.S * 1.6

-- os 7 carros (mesmos números do jogo do navegador). Medidas em metros, convertidas com S.
-- velocidadeMax em m/s, aceleracao em m/s², curva em rad/s, aderencia = quanto segura a derrapagem, massa = peso relativo nas batidas
Config.CARROS = {
	eletrico = { nome = "Vôlphin GS", desc = "Arranque instantâneo de motor elétrico", cor = Color3.fromRGB(125, 131, 138),
		vida = 110, velocidadeMax = 36, aceleracao = 25, curva = 2.35, aderencia = 9, massa = 1.35,
		comprimento = 4.0, largura = 1.84, entreEixos = 2.6, raioRoda = 0.38, vao = 0.16 },
	mono = { nome = "Brown Fit", desc = "O mais ágil nas curvas e vielas", cor = Color3.fromRGB(63, 68, 72),
		vida = 95, velocidadeMax = 35, aceleracao = 21, curva = 2.75, aderencia = 10.1, massa = 1.1,
		comprimento = 3.9, largura = 1.8, entreEixos = 2.5, raioRoda = 0.37, vao = 0.17 },
	suv = { nome = "EclaKicks", desc = "Mais vida e mais peso na pancada", cor = Color3.fromRGB(243, 243, 240),
		vida = 135, velocidadeMax = 33, aceleracao = 18, curva = 2.1, aderencia = 8.6, massa = 1.45,
		comprimento = 4.1, largura = 1.92, entreEixos = 2.55, raioRoda = 0.43, vao = 0.3 },
	jipe = { nome = "Renilgade", desc = "Quadradão valente: aguenta pancada e segura bem nas curvas", cor = Color3.fromRGB(155, 162, 169),
		vida = 125, velocidadeMax = 34.5, aceleracao = 19.5, curva = 2.3, aderencia = 9.5, massa = 1.38,
		comprimento = 4.2, largura = 1.86, entreEixos = 2.57, raioRoda = 0.42, vao = 0.27 },
	kwid = { nome = "Monikwid", desc = "Pequeno e alto: leve, esperto e encara qualquer rua", cor = Color3.fromRGB(90, 93, 96),
		vida = 90, velocidadeMax = 34, aceleracao = 20.5, curva = 2.65, aderencia = 9.4, massa = 0.95,
		comprimento = 3.5, largura = 1.66, entreEixos = 2.42, raioRoda = 0.38, vao = 0.26 },
	compacto = { nome = "Brunyaris", desc = "O mais rápido em linha reta", cor = Color3.fromRGB(244, 244, 241),
		vida = 100, velocidadeMax = 38.5, aceleracao = 22, curva = 2.5, aderencia = 9, massa = 1.05,
		comprimento = 3.8, largura = 1.8, entreEixos = 2.45, raioRoda = 0.38, vao = 0.16 },
	lana = { nome = "Lanora", desc = "O mais rápido do jogo, mas aguenta pouca pancada", cor = Color3.fromRGB(42, 111, 216),
		vida = 80, velocidadeMax = 41, aceleracao = 25.5, curva = 2.45, aderencia = 9, massa = 1.0,
		comprimento = 4.0, largura = 1.84, entreEixos = 2.62, raioRoda = 0.40, vao = 0.2 },
}
Config.ORDEM_CARROS = { "eletrico", "mono", "suv", "jipe", "kwid", "compacto", "lana" }
Config.CARRO_PADRAO = "lana"
Config.RE = 0.45      -- fração da velocidade máxima em marcha à ré
Config.FREIO = 38     -- m/s²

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

-- sílabas espalhadas pela cidade: quem junta todas vira o Boto cor-de-rosa
Config.SILABAS = { "MO", "CA", "JU", "BA" }

-- a 1ª partida espera a pessoa escolher o carro na garagem (PRONTO); depois de tantos segundos começa mesmo assim
Config.ESPERA_GARAGEM = 40

-- sons: cada um precisa ser importado no Roblox (Asset Manager) e o número (ID) colado aqui.
-- Som sem ID simplesmente não toca (o jogo funciona normal).
Config.SONS = {
	motor = { id = "102520750484766", vol = 1.0 },
	motor_eletrico = { id = "96783061780091", vol = 1.0 },
	pneu = { id = "73175205152843", vol = 1.0 },
	nitro = { id = "128087930439685", vol = 1.0 },
	rio = { id = "94697690104755", vol = 1.0 },
	cigarras = { id = "89584011698530", vol = 1.0 },
	musica_garagem = { id = "88974261745634", vol = 0.55 },
	tiro = { id = "106582143838533", vol = 0.28 },
	ting = { id = "78527379526532", vol = 0.25 },
	foguete = { id = "125263723622764", vol = 0.5 },
	explosao = { id = "90495422492681", vol = 1.6 },
	mina = { id = "136619655159507", vol = 0.25 },
	bip = { id = "88698009206928", vol = 0.25 },
	impacto = { id = "130184543426639", vol = 0.93 },
	lataria = { id = "116225916031481", vol = 0.25 },
	vidro = { id = "107956855411758", vol = 0.43 },
	raspao = { id = "89611095749510", vol = 0.25 },
	agua = { id = "80614162805887", vol = 0.82 },
	item = { id = "119753168957886", vol = 0.44 },
	silaba = { id = "121042826236525", vol = 0.53 },
	fanfarra = { id = "74097899338037", vol = 0.54 },
	buzina = { id = "135950731956007", vol = 0.3 },
	contagem = { id = "138378991970192", vol = 0.45 },
	vai = { id = "87414136147785", vol = 0.55 },
}

-- bots: completam a sala até TOTAL carros (nível 1 = normal; menor = mais bonzinhos)
-- danoEmGente: quanto do dano de um bot chega no carro de uma pessoa (0.45 = menos da metade)
Config.BOTS = { ativo = true, total = 8, nivel = 0.7, danoEmGente = 0.45 }

return Config
