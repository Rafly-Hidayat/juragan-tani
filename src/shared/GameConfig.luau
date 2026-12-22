-- Aturan umum game. Server adalah sumber kebenaran; client hanya membaca untuk tampilan.
return table.freeze({
	StartingCoins = 100,
	StartingPlots = 3,
	MaxPlayers = 6, -- diatur di Game Settings > Places, bukan dari script
	GoldenChance = 0.05,
	AntiStuckCoinThreshold = 10,
})
