-- Data tanaman sesuai PRD. GrowTime dalam detik.
-- RequiredPlots: jumlah petak terbuka minimal agar tanaman ini bisa dibeli/ditanam.
local Crops = {
	wortel = { DisplayName = "Wortel", SeedPrice = 10, GrowTime = 30, SellPrice = 25, GoldenSellPrice = 125, RequiredPlots = 3 },
	jagung = { DisplayName = "Jagung", SeedPrice = 30, GrowTime = 60, SellPrice = 75, GoldenSellPrice = 375, RequiredPlots = 4 },
	tomat = { DisplayName = "Tomat", SeedPrice = 75, GrowTime = 120, SellPrice = 180, GoldenSellPrice = 900, RequiredPlots = 5 },
}

for _, crop in Crops do
	table.freeze(crop)
end

return table.freeze({
	Order = table.freeze({ "wortel", "jagung", "tomat" }),
	Crops = table.freeze(Crops),
	GoldenSuffix = "Emas", -- kunci hasil panen emas: "wortelEmas", dst.
})
