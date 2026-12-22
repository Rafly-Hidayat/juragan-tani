-- Farm per pemain: slot, petak, tanam/panen lewat ProximityPrompt, dan pertumbuhan.
-- Pertumbuhan dihitung dari plantedAt (os.time), jadi tetap jalan saat pemain offline.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CropConfig = require(ReplicatedStorage.Shared.CropConfig)
local FarmConfig = require(ReplicatedStorage.Shared.FarmConfig)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local PlayerDataService = require(script.Parent.PlayerDataService)

local SOIL_COLOR = Color3.fromRGB(110, 72, 40)
local LOCKED_COLOR = Color3.fromRGB(70, 70, 70)
local MIN_CROP_SCALE = 0.3
local TICK_SECONDS = 1
local SELECT_COOLDOWN = 0.2

local farmTemplate = ServerStorage.FarmTemplate
local cropModels = ServerStorage.CropModels
local farmsFolder = workspace.PlayerFarms
local remotes = ReplicatedStorage.Remotes
local rng = Random.new()

local slotOwners = {} -- [slotIndex] = player
local farms = {} -- [player] = { model, slot, spawnPart, plots = { [i] = { part, prompt, label, cropId, crop, scale } } }
local lastSelect = {}

local FarmService = {}

local function formatCoins(amount)
	-- 8000 -> "8.000"
	local text = tostring(amount):reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (text:gsub("^%.", ""))
end

local function isCropUnlocked(data, cropId)
	local crop = CropConfig.Crops[cropId]
	return crop ~= nil and data.plotsUnlocked >= crop.RequiredPlots
end

local function getGrowth(plotData)
	local crop = CropConfig.Crops[plotData.crop]
	local elapsed = os.time() - plotData.plantedAt
	return math.clamp(elapsed / crop.GrowTime, 0, 1), math.max(crop.GrowTime - elapsed, 0)
end

local function setCrop(plot, cropId, progress)
	if plot.cropId ~= cropId then
		if plot.crop then
			plot.crop:Destroy()
			plot.crop = nil
		end
		plot.cropId = cropId
		plot.scale = nil
		if cropId then
			local model = cropModels[cropId]:Clone()
			model:PivotTo(plot.part.CFrame * CFrame.new(0, plot.part.Size.Y / 2, 0))
			model.Parent = plot.part
			plot.crop = model
		end
	end
	if plot.crop then
		-- Dibulatkan agar ScaleTo tidak dipanggil tiap tick untuk perubahan kecil.
		local scale = math.floor((MIN_CROP_SCALE + (1 - MIN_CROP_SCALE) * progress) * 20 + 0.5) / 20
		if plot.scale ~= scale then
			plot.crop:ScaleTo(scale)
			plot.scale = scale
		end
	end
end

local function refreshPlot(player, index)
	local farm = farms[player]
	local data = PlayerDataService.GetData(player)
	if not farm or not data then
		return
	end
	local plot = farm.plots[index]
	local plotData = data.plots[tostring(index)]

	if index > data.plotsUnlocked then
		plot.part.Color = LOCKED_COLOR
		plot.prompt.Enabled = false
		plot.label.Text = "Terkunci\n" .. formatCoins(FarmConfig.PlotPrices[index]) .. " Koin"
		setCrop(plot, nil)
		return
	end

	plot.part.Color = SOIL_COLOR
	if not plotData then
		setCrop(plot, nil)
		plot.prompt.ActionText = "Tanam"
		plot.prompt.Enabled = true
		plot.label.Text = "Kosong"
		return
	end

	local progress, remaining = getGrowth(plotData)
	local cropName = CropConfig.Crops[plotData.crop].DisplayName
	setCrop(plot, plotData.crop, progress)
	if progress >= 1 then
		plot.prompt.ActionText = "Panen"
		plot.prompt.Enabled = true
		plot.label.Text = cropName .. "\nSiap panen!"
	else
		plot.prompt.Enabled = false
		plot.label.Text = cropName .. "\n" .. remaining .. " detik"
	end
end

local function refreshFarm(player)
	for index = 1, FarmConfig.PlotCount do
		refreshPlot(player, index)
	end
end

local function pickSeed(player, data)
	local selected = player:GetAttribute("SelectedSeed")
	if selected and (data.seeds[selected] or 0) > 0 and isCropUnlocked(data, selected) then
		return selected
	end
	for _, cropId in CropConfig.Order do
		if data.seeds[cropId] > 0 and isCropUnlocked(data, cropId) then
			return cropId
		end
	end
	return nil
end

local function plant(player, data, key)
	local cropId = pickSeed(player, data)
	if not cropId then
		PlayerDataService.PushUpdate(player, "Kamu tidak punya benih. Beli benih di toko.")
		return
	end
	data.seeds[cropId] -= 1
	data.plots[key] = { crop = cropId, plantedAt = os.time() }
	PlayerDataService.PushUpdate(player, CropConfig.Crops[cropId].DisplayName .. " ditanam!")
end

local function harvest(player, data, key, plotData)
	local isGolden = rng:NextNumber() < GameConfig.GoldenChance
	local harvestKey = isGolden and (plotData.crop .. CropConfig.GoldenSuffix) or plotData.crop
	local cropName = CropConfig.Crops[plotData.crop].DisplayName
	data.harvest[harvestKey] += 1
	data.plots[key] = nil
	local notice = isGolden and ("Panen Emas! +1 " .. cropName .. " Emas") or ("Panen +1 " .. cropName)
	PlayerDataService.PushUpdate(player, notice)
end

local function onPlotTriggered(player, index)
	local data = PlayerDataService.GetData(player)
	if not data or index > data.plotsUnlocked then
		return
	end
	local key = tostring(index)
	local plotData = data.plots[key]
	if not plotData then
		plant(player, data, key)
	elseif getGrowth(plotData) >= 1 then
		harvest(player, data, key, plotData)
	end
	refreshPlot(player, index)
end

local function setupPlot(player, part, index)
	part:SetAttribute("PlotIndex", index)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Petak " .. index
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(who)
		-- Prompt terlihat semua pemain; hanya pemilik farm yang boleh memakai.
		if who == player then
			onPlotTriggered(player, index)
		end
	end)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 44)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.MaxDistance = 60
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = gui

	return { part = part, prompt = prompt, label = label }
end

local function setupSign(model, player)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 50)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.MaxDistance = 120
	gui.Parent = model.Papan
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 230, 120)
	label.TextStrokeTransparency = 0.2
	label.Text = "Kebun " .. player.DisplayName
	label.Parent = gui
end

local function moveCharacterToFarm(player, character)
	local farm = farms[player]
	if not farm then
		return
	end
	character:WaitForChild("HumanoidRootPart", 10)
	if farms[player] == farm and character.Parent then
		character:PivotTo(farm.spawnPart.CFrame + Vector3.new(0, 3, 0))
	end
end

local function assignFarm(player)
	local slot
	for index = 1, FarmConfig.SlotCount do
		if not slotOwners[index] then
			slot = index
			break
		end
	end
	if not slot then
		player:Kick("Server penuh. Silakan coba server lain.")
		return
	end
	slotOwners[slot] = player

	local model = farmTemplate:Clone()
	model.Name = "Kebun_" .. player.UserId
	model:SetAttribute("OwnerUserId", player.UserId)
	model:PivotTo(FarmConfig.SlotCFrames[slot])

	local plots = {}
	for index = 1, FarmConfig.PlotCount do
		plots[index] = setupPlot(player, model.Plots["Plot" .. index], index)
	end
	setupSign(model, player)
	model.Parent = farmsFolder

	local farm = { model = model, slot = slot, spawnPart = model.SpawnPoint, plots = plots }
	farms[player] = farm
	farm.characterConnection = player.CharacterAdded:Connect(function(character)
		moveCharacterToFarm(player, character)
	end)
	refreshFarm(player)
	if player.Character then
		task.spawn(moveCharacterToFarm, player, player.Character)
	end
end

local function releaseFarm(player)
	lastSelect[player] = nil
	local farm = farms[player]
	if not farm then
		return
	end
	farms[player] = nil
	slotOwners[farm.slot] = nil
	farm.characterConnection:Disconnect()
	farm.model:Destroy()
end

local function onSelectSeed(player, cropId)
	if typeof(cropId) ~= "string" or not CropConfig.Crops[cropId] then
		return
	end
	local now = os.clock()
	if lastSelect[player] and now - lastSelect[player] < SELECT_COOLDOWN then
		return
	end
	lastSelect[player] = now
	local data = PlayerDataService.GetData(player)
	if data and isCropUnlocked(data, cropId) then
		-- Atribut di-set server, jadi client bisa membaca tapi tidak bisa memalsukan.
		player:SetAttribute("SelectedSeed", cropId)
		PlayerDataService.PushUpdate(player)
	end
end

-- Dipakai EconomyService nanti setelah membuka petak.
FarmService.RefreshFarm = refreshFarm

function FarmService.Start()
	PlayerDataService.OnLoaded(assignFarm)
	Players.PlayerRemoving:Connect(releaseFarm)
	remotes.SelectSeed.OnServerEvent:Connect(onSelectSeed)

	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			for player in farms do
				refreshFarm(player)
			end
		end
	end)
end

return FarmService
