-- NexoR | Core/RankSystem | Origin: original NexoR module.
-- Ranks are cosmetic on the client. Always check permissions on the server.
local RankSystem = {}

RankSystem.Ranks = table.freeze({ "Owner", "Admin", "Tester", "VIP", "Premium", "Member", "No Member" })
local PRIORITY = { ["Owner"] = 7, ["Admin"] = 6, ["Tester"] = 5, ["VIP"] = 4, ["Premium"] = 3, ["Member"] = 2, ["No Member"] = 1 }
local STYLES = {
	["Owner"] = { Color = "FF6A00", Filled = true },
	["Admin"] = { Color = "E5484D", Filled = true },
	["Tester"] = { Color = "30A46C", Filled = false },
	["VIP"] = { Color = "F5C518", Filled = true },
	["Premium"] = { Color = "B18CFF", Filled = false },
	["Member"] = { Color = "4C9AFF", Filled = false },
	["No Member"] = { Color = "8A8A8A", Filled = false },
}

local verifier = nil

-- Hook for the future Discord verification. fn(player) -> true if verified.
-- A verifier can only grant "Member"; it can never grant or overwrite a higher rank.
function RankSystem.SetVerificationProvider(fn)
	assert(fn == nil or typeof(fn) == "function", "provider must be a function")
	verifier = fn
end

function RankSystem.IsValid(rank)
	return PRIORITY[rank] ~= nil
end

-- May yield if the verification provider yields.
function RankSystem.Resolve(player, config)
	local best = "No Member"
	local function consider(rank)
		if rank == nil then
			return
		end
		if not PRIORITY[rank] then
			warn("[NexoR] unknown rank in configuration: " .. tostring(rank))
		elseif PRIORITY[rank] > PRIORITY[best] then
			best = rank
		end
	end
	if not player then
		return best
	end
	if config then
		consider(config.ByUserId and config.ByUserId[player.UserId])
		consider(config.ByUsername and config.ByUsername[string.lower(player.Name)])
	end
	if verifier then
		local ok, verified = pcall(verifier, player)
		if ok and verified == true then
			consider("Member")
		elseif not ok then
			warn("[NexoR] verification provider failed: " .. tostring(verified))
		end
	end
	return best
end

function RankSystem.Style(rank)
	local style = STYLES[rank] or STYLES["No Member"]
	return { Color = Color3.fromHex(style.Color), Filled = style.Filled }
end

return RankSystem
