-- Titik masuk server. Urutan penting: FarmService mendaftar callback sebelum data mulai dimuat.
local ServerScriptService = game:GetService("ServerScriptService")

local Services = ServerScriptService.Services
local PlayerDataService = require(Services.PlayerDataService)
local FarmService = require(Services.FarmService)

FarmService.Start()
PlayerDataService.Start()
