local HttpService = game:GetService("HttpService")

local CustomDataStore = {}
CustomDataStore.__index = CustomDataStore

-- Configuration
local SERVER_URL = "https://datathijngsy.onrender.com" -- In a real game, this would be your https://myapp.render.com url

function CustomDataStore.new(storeName)
	local self = setmetatable({}, CustomDataStore)
	self.Name = storeName
	return self
end

function CustomDataStore:GetAsync(key)
	local requestUrl = string.format("%s/get?key=%s", SERVER_URL, HttpService:UrlEncode(key))
	
	local success, response = pcall(function()
		return HttpService:RequestAsync({
			Url = requestUrl,
			Method = "GET"
		})
	end)
	
	if success and response.StatusCode == 200 then
		local data = HttpService:JSONDecode(response.Body)
		return data.data
	else
		warn("CustomDS Read Error: " .. tostring(response))
		return nil
	end
end

function CustomDataStore:SetAsync(key, value)
	local payload = HttpService:JSONEncode({
		key = key,
		value = value
	})
	
	local success, response = pcall(function()
		return HttpService:RequestAsync({
			Url = SERVER_URL .. "/set",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = payload
		})
	end)
	
	if not success or response.StatusCode ~= 200 then
		warn("CustomDS Write Error: " .. tostring(response))
	end
end

return CustomDataStore