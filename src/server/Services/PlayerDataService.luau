-- Memuat, menyimpan, dan mengirim data pemain lewat ProfileStore (session locking + autosave).
-- Di Studio tanpa akses API, ProfileStore otomatis memakai mock: data tidak tersimpan.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.Packages.ProfileStore)
local CropConfig = require(ReplicatedStorage.Shared.CropConfig)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local STORE_NAME = "PlayerData"
local KEY_PREFIX = "User_" -- pola User_{UserId} agar penghapusan data RTBF otomatis bisa dipakai

local function buildTemplate()
	local seeds, harvest = {}, {}
	for _, cropId in CropConfig.Order do
		seeds[cropId] = 0
		harvest[cropId] = 0
		harvest[cropId .. CropConfig.GoldenSuffix] = 0
	end
	return {
		schemaVersion = 1,
		coins = GameConfig.StartingCoins,
		plotsUnlocked = GameConfig.StartingPlots,
		seeds = seeds,
		harvest = harvest,
		plots = {}, -- ["1"] = { crop = "wortel", plantedAt = os.time() }
		tutorialStep = 1,
	}
end

local store = ProfileStore.New(STORE_NAME, buildTemplate())
local updateRemote = ReplicatedStorage.Remotes.UpdateUI

local profiles = {}
local loadedCallbacks = {}

local PlayerDataService = {}

-- Mengembalikan tabel data yang hidup (boleh diubah oleh service server), atau nil jika belum dimuat.
function PlayerDataService.GetData(player)
	local profile = profiles[player]
	return profile and profile.Data
end

function PlayerDataService.OnLoaded(callback)
	table.insert(loadedCallbacks, callback)
end

function PlayerDataService.PushUpdate(player, notice)
	local data = PlayerDataService.GetData(player)
	if not data then
		return
	end
	updateRemote:FireClient(player, {
		data = data,
		notice = notice,
		serverTime = os.time(),
	})
end

local function onPlayerAdded(player)
	local profile = store:StartSessionAsync(KEY_PREFIX .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		if player.Parent == Players then
			player:Kick("Data gagal dimuat. Silakan masuk lagi.")
		end
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Sesi data berakhir. Silakan masuk lagi.")
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile.Data)
	end
	PlayerDataService.PushUpdate(player)
end

local function onPlayerRemoving(player)
	local profile = profiles[player]
	if profile then
		profile:EndSession()
	end
end

function PlayerDataService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return PlayerDataService
