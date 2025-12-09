local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StaticCaseData = require(Shared.CaseData) -- Initial Load

-- Remote Events/Functions
local openCaseFunc = ReplicatedStorage:WaitForChild("OpenCase", 10)
local sellItemFunc = ReplicatedStorage:WaitForChild("SellItem", 10)
local syncDataEvent = ReplicatedStorage:WaitForChild("SyncCaseData", 10)
local syncInventoryEvent = ReplicatedStorage:WaitForChild("SyncInventory", 10)

if not openCaseFunc or not syncDataEvent or not syncInventoryEvent then
	warn("Could not find Remotes! Is the server running?")
end

-- Data State
local LiveCaseData = StaticCaseData
local LiveInventory = {}

--------------------------------------------------------------------------------
-- UI Creation
--------------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CaseSimulatorUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0.7, 0, 0.75, 0)
mainFrame.Position = UDim2.new(0.15, 0, 0.12, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = mainFrame

-- Title Bar & Tabs
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0.1, 0)
topBar.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 10)
titleCorner.Parent = topBar

-- Fix bottom corners of topbar
local topBarCover = Instance.new("Frame")
topBarCover.Size = UDim2.new(1, 0, 0.5, 0)
topBarCover.Position = UDim2.new(0, 0, 0.5, 0)
topBarCover.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
topBarCover.BorderSizePixel = 0
topBarCover.ZIndex = 0
topBarCover.Parent = topBar

local title = Instance.new("TextLabel")
title.Text = "CS:GO Case Simulator"
title.Size = UDim2.new(0.3, 0, 1, 0)
title.Position = UDim2.new(0.02, 0, 0, 0)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 22
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

local creditLabel = Instance.new("TextLabel")
creditLabel.Name = "Credits"
creditLabel.Text = "$1000.00"
creditLabel.Size = UDim2.new(0.2, 0, 0.6, 0)
creditLabel.Position = UDim2.new(0.78, 0, 0.2, 0)
creditLabel.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
creditLabel.TextColor3 = Color3.fromRGB(85, 255, 85)
creditLabel.Font = Enum.Font.GothamBold
creditLabel.TextSize = 18
creditLabel.Parent = topBar

local creditCorner = Instance.new("UICorner")
creditCorner.CornerRadius = UDim.new(0, 6)
creditCorner.Parent = creditLabel

-- Navigation Tabs
local navContainer = Instance.new("Frame")
navContainer.Size = UDim2.new(0.3, 0, 0.8, 0)
navContainer.Position = UDim2.new(0.35, 0, 0.1, 0)
navContainer.BackgroundTransparency = 1
navContainer.Parent = topBar

local navLayout = Instance.new("UIListLayout")
navLayout.FillDirection = Enum.FillDirection.Horizontal
navLayout.Padding = UDim.new(0, 10)
navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
navLayout.Parent = navContainer

local function createTabBtn(name, text)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Text = text
	btn.Size = UDim2.new(0.45, 0, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
	btn.TextColor3 = Color3.fromRGB(200, 200, 200)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 16
	btn.Parent = navContainer
	
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn
	return btn
end

local casesTabBtn = createTabBtn("CasesTab", "Cases")
local inventoryTabBtn = createTabBtn("InvTab", "Inventory")

-- Content Containers
local contentFrame = Instance.new("Frame")
contentFrame.Size = UDim2.new(1, 0, 0.9, 0)
contentFrame.Position = UDim2.new(0, 0, 0.1, 0)
contentFrame.BackgroundTransparency = 1
contentFrame.Parent = mainFrame

local casesPage = Instance.new("Frame")
casesPage.Name = "CasesPage"
casesPage.Size = UDim2.new(1, 0, 1, 0)
casesPage.BackgroundTransparency = 1
casesPage.Visible = true
casesPage.Parent = contentFrame

local inventoryPage = Instance.new("Frame")
inventoryPage.Name = "InventoryPage"
inventoryPage.Size = UDim2.new(1, 0, 1, 0)
inventoryPage.BackgroundTransparency = 1
inventoryPage.Visible = false
inventoryPage.Parent = contentFrame


-- CASE PAGE UI
local casesContainer = Instance.new("ScrollingFrame")
casesContainer.Name = "CasesContainer"
casesContainer.Size = UDim2.new(0.9, 0, 0.65, 0)
casesContainer.Position = UDim2.new(0.05, 0, 0.05, 0)
casesContainer.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
casesContainer.BackgroundTransparency = 1
casesContainer.CanvasSize = UDim2.new(0, 0, 2, 0)
casesContainer.ScrollBarThickness = 6
casesContainer.Parent = casesPage

local casesGrid = Instance.new("UIGridLayout")
casesGrid.CellSize = UDim2.new(0.22, 0, 0.35, 0)
casesGrid.CellPadding = UDim2.new(0.02, 0, 0.05, 0)
casesGrid.Parent = casesContainer

local openingFrame = Instance.new("Frame")
openingFrame.Name = "OpeningFrame"
openingFrame.Size = UDim2.new(0.9, 0, 0.2, 0)
openingFrame.Position = UDim2.new(0.05, 0, 0.75, 0)
openingFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
openingFrame.BorderSizePixel = 0
openingFrame.ClipsDescendants = true
openingFrame.Parent = casesPage

local openCorner = Instance.new("UICorner")
openCorner.CornerRadius = UDim.new(0, 8)
openCorner.Parent = openingFrame

local centerLine = Instance.new("Frame")
centerLine.Size = UDim2.new(0, 2, 1, 0)
centerLine.Position = UDim2.new(0.5, -1, 0, 0)
centerLine.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
centerLine.ZIndex = 5
centerLine.Parent = openingFrame

local reel = Instance.new("Frame")
reel.Name = "Reel"
reel.Size = UDim2.new(1, 0, 1, 0)
reel.BackgroundTransparency = 1
reel.Parent = openingFrame

local reelLayout = Instance.new("UIListLayout")
reelLayout.FillDirection = Enum.FillDirection.Horizontal
reelLayout.SortOrder = Enum.SortOrder.LayoutOrder
reelLayout.Padding = UDim.new(0, 5)
reelLayout.Parent = reel

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "StatusLabel"
statusLabel.Text = "Select a case to start"
statusLabel.Size = UDim2.new(1, 0, 0.2, 0)
statusLabel.Position = UDim2.new(0, 0, 1.05, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 16
statusLabel.Parent = openingFrame


-- INVENTORY PAGE UI
local invContainer = Instance.new("ScrollingFrame")
invContainer.Name = "InvContainer"
invContainer.Size = UDim2.new(0.9, 0, 0.9, 0)
invContainer.Position = UDim2.new(0.05, 0, 0.05, 0)
invContainer.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
invContainer.BackgroundTransparency = 1
invContainer.CanvasSize = UDim2.new(0, 0, 2, 0)
invContainer.ScrollBarThickness = 6
invContainer.Parent = inventoryPage

local invGrid = Instance.new("UIGridLayout")
invGrid.CellSize = UDim2.new(0.18, 0, 0.3, 0)
invGrid.CellPadding = UDim2.new(0.02, 0, 0.02, 0)
invGrid.Parent = invContainer

--------------------------------------------------------------------------------
-- Logic
--------------------------------------------------------------------------------

local isOpening = false

local function updateCredits(amount)
	creditLabel.Text = "$" .. string.format("%.2f", amount)
end

local function switchTab(tabName)
	if tabName == "Cases" then
		casesPage.Visible = true
		inventoryPage.Visible = false
		casesTabBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
		inventoryTabBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
	else
		casesPage.Visible = false
		inventoryPage.Visible = true
		casesTabBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
		inventoryTabBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
	end
end

casesTabBtn.MouseButton1Click:Connect(function() switchTab("Cases") end)
inventoryTabBtn.MouseButton1Click:Connect(function() switchTab("Inventory") end)

local function getRarityColor(rarity)
	if rarity == "Covert" then return Color3.fromRGB(235, 75, 75)
	elseif rarity == "Classified" then return Color3.fromRGB(211, 44, 230)
	elseif rarity == "Restricted" then return Color3.fromRGB(136, 71, 255)
	elseif rarity == "Mil-Spec" then return Color3.fromRGB(75, 105, 255)
	else return Color3.fromRGB(180, 180, 180)
	end
end

local function createReelItem(item)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 100, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
	frame.BorderSizePixel = 0
	
	local colorBar = Instance.new("Frame")
	colorBar.Size = UDim2.new(1, 0, 0.05, 0)
	colorBar.Position = UDim2.new(0, 0, 0.95, 0)
	colorBar.BackgroundColor3 = getRarityColor(item.Rarity)
	colorBar.BorderSizePixel = 0
	colorBar.Parent = frame
	
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(0.8, 0, 0.6, 0)
	img.Position = UDim2.new(0.1, 0, 0.1, 0)
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Fit
	
	if item.Image and string.sub(item.Image, 1, 4) == "http" then
		img.Image = "rbxassetid://6031068426"
	else
		img.Image = item.Image or ""
	end
	img.Parent = frame
	
	local name = Instance.new("TextLabel")
	name.Text = item.Name
	name.Size = UDim2.new(0.9, 0, 0.2, 0)
	name.Position = UDim2.new(0.05, 0, 0.7, 0)
	name.BackgroundTransparency = 1
	name.TextColor3 = Color3.fromRGB(200, 200, 200)
	name.TextScaled = true
	name.Font = Enum.Font.Gotham
	name.Parent = frame
	
	return frame
end

local function onCaseClicked(caseName, price)
	if isOpening then return end
	isOpening = true
	
	statusLabel.Text = "Opening..."
	statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	
	-- Clear old reel
	for _, child in ipairs(reel:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	reel.Position = UDim2.new(0, 0, 0, 0)
	
	-- Invoke Server
	local success, result = pcall(function()
		return openCaseFunc:InvokeServer(caseName)
	end)
	
	if success and result and result.Success then
		local winningItem = result.Item
		-- Credits are synced via SyncInventory event separately, but we can update UI instantly if needed
		-- updateCredits(result.RemainingCredits) 
		
		-- Setup Animation Reel
		local itemsList = LiveCaseData.Cases[caseName].Items
		local totalItems = 40
		local winnerIndex = 35
		
		for i = 1, totalItems do
			local itemData = (i == winnerIndex) and winningItem or itemsList[math.random(1, #itemsList)]
			local itemFrame = createReelItem(itemData)
			itemFrame.Parent = reel
			itemFrame.LayoutOrder = i
		end
		
		reelLayout:ApplyLayout()
		task.wait()
		
		local itemWidth = 105
		local containerCenter = openingFrame.AbsoluteSize.X / 2
		local targetOffset = -((winnerIndex - 1) * itemWidth) + containerCenter - (itemWidth / 2)
		targetOffset = targetOffset + math.random(-30, 30)
		
		local info = TweenInfo.new(4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		local tween = TweenService:Create(reel, info, {Position = UDim2.new(0, targetOffset, 0, 0)})
		
		tween:Play()
		tween.Completed:Wait()
		
		statusLabel.Text = "Won: " .. winningItem.Name .. " | " .. winningItem.Rarity
		statusLabel.TextColor3 = getRarityColor(winningItem.Rarity)
		
	else
		statusLabel.Text = "Error: " .. (result and result.Message or "Unknown")
		statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
	end
	
	isOpening = false
end

local function sellItem(id)
	local success, result = pcall(function()
		return sellItemFunc:InvokeServer(id)
	end)
	if success and result.Success then
		print("Sold for " .. result.SoldPrice)
	end
end

local function refreshInventory()
	for _, child in ipairs(invContainer:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	
	if not LiveInventory then return end
	
	-- Sort by price desc
	table.sort(LiveInventory, function(a, b)
		return (a.Price or 0) > (b.Price or 0)
	end)
	
	for _, item in ipairs(LiveInventory) do
		local frame = Instance.new("Frame")
		frame.Name = "InvItem"
		frame.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
		frame.Parent = invContainer
		
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = frame
		
		local rarityBar = Instance.new("Frame")
		rarityBar.Size = UDim2.new(1, 0, 0.05, 0)
		rarityBar.BackgroundColor3 = getRarityColor(item.Rarity)
		rarityBar.BorderSizePixel = 0
		rarityBar.Parent = frame
		
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(0.8, 0, 0.5, 0)
		img.Position = UDim2.new(0.1, 0, 0.1, 0)
		img.BackgroundTransparency = 1
		img.ScaleType = Enum.ScaleType.Fit
		if item.Image and string.sub(item.Image, 1, 4) == "http" then
			img.Image = "rbxassetid://6031068426"
		else
			img.Image = item.Image or ""
		end
		img.Parent = frame
		
		local name = Instance.new("TextLabel")
		name.Text = item.Name
		name.Size = UDim2.new(0.9, 0, 0.2, 0)
		name.Position = UDim2.new(0.05, 0, 0.6, 0)
		name.BackgroundTransparency = 1
		name.TextColor3 = Color3.fromRGB(255, 255, 255)
		name.TextScaled = true
		name.Font = Enum.Font.Gotham
		name.Parent = frame
		
		local price = Instance.new("TextLabel")
		price.Text = "$" .. string.format("%.2f", item.Price or 0)
		price.Size = UDim2.new(1, 0, 0.15, 0)
		price.Position = UDim2.new(0, 0, 0.8, 0)
		price.BackgroundTransparency = 1
		price.TextColor3 = Color3.fromRGB(150, 255, 150)
		price.Font = Enum.Font.GothamBold
		price.TextSize = 12
		price.Parent = frame
		
		local sellBtn = Instance.new("TextButton")
		sellBtn.Text = "Sell"
		sellBtn.Size = UDim2.new(1, 0, 1, 0)
		sellBtn.BackgroundTransparency = 1
		sellBtn.TextTransparency = 1 -- Hidden but clickable, or add a visible button
		sellBtn.Parent = frame
		
		-- Right Click / Double Click to sell? Or just a visible button.
		-- Let's make a visible small button on hover or bottom
		sellBtn.MouseButton1Click:Connect(function()
			sellItem(item.ID)
		end)
	end
	
	-- Adjust Canvas
	local rows = math.ceil(#LiveInventory / 4) -- 4 per row roughly
	invContainer.CanvasSize = UDim2.new(0, 0, 0, rows * 150)
end

local function refreshCaseList()
	for _, child in ipairs(casesContainer:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	
	if not LiveCaseData or not LiveCaseData.Cases then return end
	
	local sortedKeys = {}
	for k in pairs(LiveCaseData.Cases) do table.insert(sortedKeys, k) end
	table.sort(sortedKeys)
	
	for _, caseName in ipairs(sortedKeys) do
		local caseInfo = LiveCaseData.Cases[caseName]
		local btn = Instance.new("TextButton")
		btn.Name = caseName
		btn.Text = ""
		btn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
		btn.Parent = casesContainer
		
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = btn
		
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(0.7, 0, 0.6, 0)
		img.Position = UDim2.new(0.15, 0, 0.1, 0)
		img.BackgroundTransparency = 1
		img.Image = caseInfo.Image or "rbxassetid://13589968435"
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = btn
		
		local lbl = Instance.new("TextLabel")
		lbl.Text = caseName
		lbl.Size = UDim2.new(1, 0, 0.2, 0)
		lbl.Position = UDim2.new(0, 0, 0.75, 0)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 14
		lbl.Parent = btn
		
		local priceLbl = Instance.new("TextLabel")
		priceLbl.Text = "$" .. string.format("%.2f", caseInfo.Price)
		priceLbl.Size = UDim2.new(1, 0, 0.15, 0)
		priceLbl.Position = UDim2.new(0, 0, 0.88, 0)
		priceLbl.BackgroundTransparency = 1
		priceLbl.TextColor3 = Color3.fromRGB(150, 255, 150)
		priceLbl.Font = Enum.Font.Gotham
		priceLbl.TextSize = 12
		priceLbl.Parent = btn
		
		btn.MouseButton1Click:Connect(function()
			onCaseClicked(caseName, caseInfo.Price)
		end)
	end
end

syncDataEvent.OnClientEvent:Connect(function(newData)
	LiveCaseData = newData
	refreshCaseList()
end)

syncInventoryEvent.OnClientEvent:Connect(function(newInv, newCredits)
	LiveInventory = newInv
	updateCredits(newCredits)
	refreshInventory()
end)

-- Init
switchTab("Cases")
refreshCaseList()
