--!strict
-- Todos os números que mudam o jogo ficam aqui. Mexa aqui, não nos scripts.

return table.freeze({
	-- LOJA: IDs criados na Central do Criador (veja docs/COMO-TESTAR.md).
	-- Com ID 0, o botão vira "Testar grátis" no Studio e "Em breve" no jogo publicado.
	Products = table.freeze({
		DoubleStrengthPass = 2135883699, -- passe: força em dobro para sempre
		BigPenPass = 2136087308, -- passe: +6 vagas no cercado para sempre
		ServerBoostProduct = 3757508181, -- produto: força em dobro para o servidor todo por 5 min
	}),

	DataStoreName = "Jogadores_v1",

	-- Puxada
	PullTimeLimit = 24, -- segundos até o monstro escapar
	DrainPerWeight = 0.06, -- quanto o monstro puxa de volta por segundo, por kg
	MaxTapsPerSecond = 9, -- toques acima disso são ignorados pelo servidor
	HoldTapsPerSecond = 5, -- segurar o botão equivale a este ritmo
	MaxTapShare = 0.08, -- um toque nunca sobe mais que isto do peso: até o fraco dá luta
	TapShareTierLoss = 0.35, -- raridade maior sobe menos por toque
	MaxPullersPerRope = 4,
	RopeCooldown = 1.5,
	HelperShare = 0.5, -- parte do prêmio de captura paga a cada ajudante
	EscapeShare = 0.2, -- consolo quando o monstro escapa
	CatchRewardSeconds = 10, -- prêmio de captura = renda do monstro x isto
	SellSeconds = 30, -- preço de venda = renda do monstro x isto

	-- Luta: o monstro avisa, se debate e cansa. Puxar enquanto ele se debate perde terreno;
	-- o primeiro toque quando ele cansa vale por muitos.
	FirstFightShare = 0.75, -- antes da primeira luta, a puxada para aqui: nem o mais forte pula a luta
	CalmMin = 1.6,
	CalmMax = 2.6,
	WarnSeconds = 0.7,
	FightSeconds = 1,
	FightSecondsPerTier = 0.12, -- raridade maior se debate por mais tempo
	FightGrace = 0.35, -- folga da rede e do reflexo: toque aqui não conta nem pune
	StrikeSeconds = 0.9,
	StrikePower = 7, -- o golpe certo vale por tantos toques
	ComboBonus = 0.1, -- cada golpe certo seguido aumenta os puxões
	MaxCombo = 5,
	SlipShare = 0.08, -- parte do peso perdida quando o dono escorrega
	SlipCooldown = 0.4,

	-- Mascote: tamanho do poder por raridade (comum a colosso); dourado multiplica
	PetPower = table.freeze({ 0.1, 0.15, 0.22, 0.3, 0.4 }),
	PetGoldMultiplier = 1.5,
	PetScale = 0.62,
	WalkSpeed = 18,

	-- Fusão e álbum
	FuseCount = 3,
	GoldIncome = 5, -- renda do dourado = renda do comum x isto
	AlbumBonus = 0.02, -- cada tipo descoberto aumenta toda a renda
	AlbumGoldBonus = 0.03,

	-- Hoje: missões e presente
	MissionBase = 120,
	MissionIncomeSeconds = 90,
	GiftBase = 80, -- vezes o dia da sequência
	GiftIncomeSeconds = 45, -- vezes o dia da sequência
	GiftDays = 7,
	GiftGoldenDays = table.freeze({ [3] = true, [7] = true }),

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
	RopeRadius = 22.2, -- onde fica quem puxa: longe da trave, para a corda vir esticada até as mãos
	PenRadius = 78,
	PenSize = 30,
	SpawnPosition = Vector3.new(0, 4, 44),
})
