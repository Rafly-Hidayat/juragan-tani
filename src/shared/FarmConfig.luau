-- Tata letak farm dan harga ekspansi petak.
local ROW_Z = 30
local COLUMN_X = { -34, 0, 34 }
local FACE_CENTER = CFrame.Angles(0, math.pi, 0)

local slotCFrames = {}
for _, x in COLUMN_X do
	table.insert(slotCFrames, CFrame.new(x, 0, -ROW_Z))
end
for _, x in COLUMN_X do
	-- Baris selatan diputar agar sisi spawn farm menghadap tengah map.
	table.insert(slotCFrames, CFrame.new(x, 0, ROW_Z) * FACE_CENTER)
end

return table.freeze({
	PlotCount = 8,
	SlotCount = #slotCFrames,
	SlotCFrames = table.freeze(slotCFrames),
	-- Harga membuka petak ke-N. Petak 1-3 terbuka sejak awal.
	PlotPrices = table.freeze({ [4] = 100, [5] = 200, [6] = 1000, [7] = 3000, [8] = 8000 }),
})
