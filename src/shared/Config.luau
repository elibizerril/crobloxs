--!strict
-- Todos os números que mudam o jogo ficam aqui. Mexa aqui, não nos scripts.

return table.freeze({
	-- LOJA: troque os zeros pelos IDs criados no Creator Hub (veja docs/COMO-TESTAR.md).
	-- Enquanto o ID for 0, o botão só funciona no Studio, de graça, para teste.
	Products = table.freeze({
		DoubleStrengthPass = 0, -- passe: força em dobro para sempre
		BigPenPass = 0, -- passe: +6 vagas no cercado para sempre
		ServerBoostProduct = 0, -- produto: força em dobro para o servidor todo por 5 min
	}),

	DataStoreName = "Jogadores_v1",

	-- Puxada
	PullTimeLimit = 20, -- segundos até o monstro escapar
	DrainPerWeight = 0.06, -- quanto o monstro puxa de volta por segundo, por kg
	MaxTapsPerSecond = 9, -- toques acima disso são ignorados pelo servidor
	HoldTapsPerSecond = 4, -- segurar o botão equivale a este ritmo
	MaxPullersPerRope = 4,
	RopeCooldown = 1.5,
	HelperShare = 0.5, -- parte do prêmio de captura paga a cada ajudante
	EscapeShare = 0.2, -- consolo quando o monstro escapa
	CatchRewardSeconds = 10, -- prêmio de captura = renda do monstro x isto
	SellSeconds = 30, -- preço de venda = renda do monstro x isto

	-- Força
	StrengthGrowth = 1.28,
	StrengthCostBase = 20,
	StrengthCostGrowth = 1.55,
	MaxStrengthLevel = 40,
	PassStrengthMultiplier = 2,
	BoostStrengthMultiplier = 2,
	BoostSeconds = 300,

	-- Cercado
	BaseSlots = 6,
	MaxExtraSlots = 6,
	PassSlots = 6,
	SlotCostBase = 250,
	SlotCostGrowth = 5,

	-- Renda enquanto está fora
	OfflineShare = 0.25,
	OfflineMaxSeconds = 2 * 60 * 60,

	-- Colosso
	GiantId = "colosso",
	PullsToAngerHole = 60, -- capturas no servidor até o Colosso ser garantido
	GiantChaseSeconds = 35,
	GiantSpeed = 15, -- o jogador anda a 18
	GiantCatchDistance = 9,
	GiantScale = 2.6,
	GiantSurvivorSeconds = 60, -- prêmio = renda por segundo x isto
	GiantSurvivorBase = 100,

	-- Mapa
	MaxPlayers = 8,
	RopeCount = 6,
	HoleRadius = 14,
	RopeRadius = 21,
	PenRadius = 78,
	PenSize = 30,
	SpawnPosition = Vector3.new(0, 4, 44),
})
