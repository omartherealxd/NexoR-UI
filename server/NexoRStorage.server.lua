-- NexoR persistent profiles. Put this Script in ServerScriptService.
-- In Studio, enable Game Settings > Security > "Enable Studio Access to API Services".
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local store = DataStoreService:GetDataStore("NexoR_Config_v1")
local MAX_BYTES = 200000
local MIN_INTERVAL = 1 -- seconds between writes per player

local remote = Instance.new("RemoteFunction")
remote.Name = "NexoRStorage"
remote.Parent = ReplicatedStorage

local busy, lastWrite = {}, {}

-- The key is built on the server, so a client can only reach its own data.
local function keyFor(player, namespace)
	if typeof(namespace) ~= "string" or #namespace > 32 or not namespace:match("^[%w_%-]+$") then
		namespace = "default"
	end
	return "u" .. player.UserId .. "_" .. namespace
end

remote.OnServerInvoke = function(player, action, namespace, payload)
	local key = keyFor(player, namespace)
	if action == "load" then
		local ok, result = pcall(function()
			return store:GetAsync(key)
		end)
		if ok then
			return true, result
		end
		return false, "load failed"
	elseif action == "save" then
		if typeof(payload) ~= "string" or #payload > MAX_BYTES then
			return false, "invalid data"
		end
		if busy[player] then
			return false, "busy, try again"
		end
		busy[player] = true
		local pause = MIN_INTERVAL - (os.clock() - (lastWrite[player] or 0))
		if pause > 0 then
			task.wait(pause)
		end
		local ok = pcall(function()
			store:SetAsync(key, payload)
		end)
		lastWrite[player] = os.clock()
		busy[player] = nil
		if ok then
			return true
		end
		return false, "save failed"
	end
	return false, "unknown action"
end

Players.PlayerRemoving:Connect(function(player)
	busy[player], lastWrite[player] = nil, nil
end)
