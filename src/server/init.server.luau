local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")

-- Modules
local Shared = ReplicatedStorage:WaitForChild("Shared")
local StaticCaseData = require(Shared.CaseData) 
local APIService = require(script.APIService) 

-- Data Stores
-- local PlayerDataStore = DataStoreService:GetDataStore("CSGO_Sim_Data_v1")
local CustomDataStore = require(script.CustomDataStore)
local PlayerDataStore = CustomDataStore.new("CSGO_Sim_Data_v1")

-- Dynamic Data Store
local LiveCaseData = { Cases = {} }

-- Remote Communication
local openCaseFunc = Instance.new("RemoteFunction")
openCaseFunc.Name = "OpenCase"
openCaseFunc.Parent = ReplicatedStorage

local sellItemFunc = Instance.new("RemoteFunction")
sellItemFunc.Name = "SellItem"
sellItemFunc.Parent = ReplicatedStorage

local syncDataEvent = Instance.new("RemoteEvent")
syncDataEvent.Name = "SyncCaseData"
syncDataEvent.Parent = ReplicatedStorage

local syncInventoryEvent = Instance.new("RemoteEvent")
syncInventoryEvent.Name = "SyncInventory"
syncInventoryEvent.Parent = ReplicatedStorage

--------------------------------------------------------------------------------
-- DATA LOADING (API)
--------------------------------------------------------------------------------

local function loadAPIData()
	print("Initialize: Loading Game Data...")
	
	-- 1. Fetch Prices
	local realPrices = APIService.FetchPrices()
	
	-- 2. Build Live Data
	LiveCaseData.Cases = {}
	
	for caseName, caseInfo in pairs(StaticCaseData.Cases) do
		local newCase = {
			Price = caseInfo.Price,
			Image = caseInfo.Image,
			Items = {}
		}
		
		for _, item in ipairs(caseInfo.Items) do
			local newItem = {
				Name = item.Name,
				Rarity = item.Rarity,
				Image = item.Image,
				Chance = item.Chance,
				Price = item.Price
			}
			
			if realPrices then
				local conditions = {
					"", " (Factory New)", " (Minimal Wear)", " (Field-Tested)", " (Well-Worn)", " (Battle-Scarred)"
				}
				local foundPrice = nil
				for _, cond in ipairs(conditions) do
					local lookupName = item.Name .. cond
					if realPrices[lookupName] then
						foundPrice = realPrices[lookupName]
						break
					end
				end
				if foundPrice then newItem.Price = foundPrice end
			end
			
			table.insert(newCase.Items, newItem)
		end
		
		if realPrices and realPrices[caseName] then
			newCase.Price = realPrices[caseName]
		end
		
		LiveCaseData.Cases[caseName] = newCase
	end
	
	print("Data Loaded! Syncing to clients...")
	syncDataEvent:FireAllClients(LiveCaseData)
end

task.spawn(loadAPIData)

--------------------------------------------------------------------------------
-- PLAYER DATA MANAGEMENT
--------------------------------------------------------------------------------

local sessionData = {} -- { [UserId] = { Credits = 1000, Inventory = {} } }

local function getPlayerData(player)
	if not sessionData[player.UserId] then
		sessionData[player.UserId] = { Credits = 1000, Inventory = {} }
	end
	return sessionData[player.UserId]
end

local function savePlayerData(player)
	if not player then return end
	local data = sessionData[player.UserId]
	if not data then return end
	
	local success, err = pcall(function()
		PlayerDataStore:SetAsync(tostring(player.UserId), data)
	end)
	
	if success then
		print("Saved data for " .. player.Name)
	else
		warn("Failed to save data for " .. player.Name .. ": " .. tostring(err))
	end
end

game.Players.PlayerAdded:Connect(function(player)
	-- Load Data
	local success, data = pcall(function()
		return PlayerDataStore:GetAsync(tostring(player.UserId))
	end)
	
	if success and data then
		sessionData[player.UserId] = data
		print("Loaded data for " .. player.Name)
	else
		sessionData[player.UserId] = { Credits = 1000, Inventory = {} }
		print("New profile for " .. player.Name)
	end
	
	-- Sync Client
	task.wait(2)
	syncDataEvent:FireClient(player, LiveCaseData)
	syncInventoryEvent:FireClient(player, sessionData[player.UserId].Inventory, sessionData[player.UserId].Credits)
end)

game.Players.PlayerRemoving:Connect(function(player)
	savePlayerData(player)
	sessionData[player.UserId] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(game.Players:GetPlayers()) do
		savePlayerData(player)
	end
end)

--------------------------------------------------------------------------------
-- GAMEPLAY LOGIC
--------------------------------------------------------------------------------

local function openCase(player, caseName)
	local data = getPlayerData(player)
	local case = LiveCaseData.Cases[caseName]
	
	if not case then return {Success = false, Message = "Case not found"} end
	if data.Credits < case.Price then return {Success = false, Message = "Insufficient funds!"} end
	
	-- Deduct
	data.Credits = data.Credits - case.Price
	
	-- Roll
	local totalWeight = 0
	for _, item in ipairs(case.Items) do totalWeight += item.Chance end
	local randomValue = math.random() * totalWeight
	local currentWeight = 0
	local selectedItem = case.Items[1]
	
	for _, item in ipairs(case.Items) do
		currentWeight += item.Chance
		if randomValue <= currentWeight then
			selectedItem = item
			break
		end
	end
	
	-- Add to Inventory
	local newItem = {
		ID = HttpService:GenerateGUID(false),
		Name = selectedItem.Name,
		Rarity = selectedItem.Rarity,
		Price = selectedItem.Price,
		Image = selectedItem.Image
	}
	table.insert(data.Inventory, newItem)
	
	print(player.Name .. " unboxed " .. selectedItem.Name)
	syncInventoryEvent:FireClient(player, data.Inventory, data.Credits)
	
	return { Success = true, Item = selectedItem, RemainingCredits = data.Credits }
end

local function sellItem(player, itemID)
	local data = getPlayerData(player)
	for i, item in ipairs(data.Inventory) do
		if item.ID == itemID then
			local price = item.Price or 0
			data.Credits = data.Credits + price
			table.remove(data.Inventory, i)
			
			syncInventoryEvent:FireClient(player, data.Inventory, data.Credits)
			return {Success = true, SoldPrice = price}
		end
	end
	return {Success = false, Message = "Item not found"}
end

openCaseFunc.OnServerInvoke = openCase
sellItemFunc.OnServerInvoke = sellItem

print("CSGO Case Simulator Server Loaded (With DataStore)")
