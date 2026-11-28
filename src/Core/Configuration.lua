-- NexoR | Core/Configuration | Origin: original NexoR module (flag idea from WindUI's config system).
-- Storage adapter: { Persistent = bool, Load() -> ok, jsonOrNil, Save(json) -> ok, err }
local HttpService = game:GetService("HttpService")

local Configuration = {}
local MAX_BYTES = 180000

function Configuration.MemoryStorage()
	local data
	return {
		Persistent = false,
		Load = function()
			return true, data
		end,
		Save = function(json)
			data = json
			return true
		end,
	}
end

-- Uses server/NexoRStorage.server.lua, which stores one entry per player in DataStoreService.
function Configuration.RemoteStorage(remote, namespace)
	local function call(action, payload)
		local ok, success, result = pcall(function()
			return remote:InvokeServer(action, namespace, payload)
		end)
		if not ok then
			return false, nil, tostring(success)
		end
		if success ~= true then
			return false, nil, tostring(result)
		end
		return true, result
	end
	return {
		Persistent = true,
		Load = function()
			local ok, data, err = call("load")
			return ok, data, err
		end,
		Save = function(json)
			local ok, _, err = call("save", json)
			return ok, err
		end,
	}
end

local function cleanName(name)
	if typeof(name) ~= "string" then
		return nil
	end
	name = name:match("^%s*(.-)%s*$")
	local length = utf8.len(name)
	if not length or length < 1 or length > 32 or name:find("%c") then
		return nil
	end
	return name
end

local Store = {}
Store.__index = Store

function Configuration.new(storage)
	return setmetatable({ Storage = storage or Configuration.MemoryStorage(), _root = nil }, Store)
end

local function emptyRoot()
	return { version = 1, autoLoad = true, profiles = {}, prefs = {} }
end

-- Returns nil, err when storage cannot be read, so saved data is never overwritten blindly.
function Store:Root()
	if self._root then
		return self._root
	end
	local ok, success, json, err = pcall(self.Storage.Load)
	if not ok or not success then
		return nil, tostring(not ok and success or err or "storage unavailable")
	end
	local root = emptyRoot()
	if typeof(json) == "string" and json ~= "" then
		local decoded, data = pcall(HttpService.JSONDecode, HttpService, json)
		if decoded and typeof(data) == "table" and typeof(data.profiles) == "table" then
			for name, profile in pairs(data.profiles) do
				if cleanName(name) and typeof(profile) == "table" then
					root.profiles[name] = profile
				end
			end
			root.default = typeof(data.default) == "string" and data.default or nil
			root.autoLoad = data.autoLoad ~= false
			root.prefs = typeof(data.prefs) == "table" and data.prefs or {}
		else
			warn("[NexoR] stored configuration is invalid and was ignored")
		end
	end
	self._root = root
	return root
end

function Store:_commit()
	local ok, json = pcall(HttpService.JSONEncode, HttpService, self._root)
	if not ok then
		return false, "could not encode configuration"
	end
	if #json > MAX_BYTES then
		return false, "configuration is too large"
	end
	local called, saved, err = pcall(self.Storage.Save, json)
	if not called or not saved then
		return false, tostring(not called and saved or err or "save failed")
	end
	return true
end

function Store:Save(name, data)
	name = cleanName(name)
	if not name or typeof(data) ~= "table" then
		return false, "invalid profile name or data"
	end
	local root, err = self:Root()
	if not root then
		return false, err
	end
	local previous = root.profiles[name]
	root.profiles[name] = data
	local ok, why = self:_commit()
	if not ok then
		root.profiles[name] = previous
	end
	return ok, why
end

function Store:Load(name)
	local root, err = self:Root()
	if not root then
		return nil, err
	end
	local profile = root.profiles[cleanName(name) or ""]
	if not profile then
		return nil, "profile not found"
	end
	local ok, copy = pcall(function()
		return HttpService:JSONDecode(HttpService:JSONEncode(profile))
	end)
	if not ok then
		return nil, "profile is corrupted"
	end
	return copy
end

function Store:Delete(name)
	name = cleanName(name)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	if not name or not root.profiles[name] then
		return false, "profile not found"
	end
	root.profiles[name] = nil
	if root.default == name then
		root.default = nil
	end
	return self:_commit()
end

function Store:Rename(old, new)
	old, new = cleanName(old), cleanName(new)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	if not old or not root.profiles[old] then
		return false, "profile not found"
	end
	if not new or root.profiles[new] then
		return false, "invalid or duplicate name"
	end
	root.profiles[new], root.profiles[old] = root.profiles[old], nil
	if root.default == old then
		root.default = new
	end
	return self:_commit()
end

function Store:List()
	local root = self:Root()
	local names = {}
	if root then
		for name in pairs(root.profiles) do
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

function Store:SetDefault(name)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	if name ~= nil and not root.profiles[name] then
		return false, "profile not found"
	end
	root.default = name
	return self:_commit()
end

function Store:GetDefault()
	local root = self:Root()
	return root and root.default
end

function Store:SetAutoLoad(value)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	root.autoLoad = value == true
	return self:_commit()
end

function Store:GetAutoLoad()
	local root = self:Root()
	return not root or root.autoLoad
end

function Store:SetPreference(key, value)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	root.prefs[key] = value
	return self:_commit()
end

function Store:GetPreference(key)
	local root = self:Root()
	return root and root.prefs[key]
end

return Configuration
