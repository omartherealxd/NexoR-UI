-- Test helper: an environment where `game:HttpGet` and `loadstring` work against local files,
-- so the README/loader flow can be tested without the network.
--   local stub = dofile("tests/http_stub.lua")
--   local env = stub.env()                  -- serves loader/ and dist/ of this checkout
--   stub.requests                           -- list of URLs requested through env.game:HttpGet
local stub = { requests = {} }

local function read(path)
	local handle = assert(io.open(path, "rb"))
	local text = handle:read("a")
	handle:close()
	return text
end

-- Maps https://raw.githubusercontent.com/<user>/<repo>/<ref>/<path> to <path> in this checkout.
function stub.checkoutRoutes(url)
	local path = url:match("^https://raw%.githubusercontent%.com/[^/]+/[^/]+/[^/]+/(.+)$")
	if path == "loader/loader.lua" or path == "dist/NexoR.lua" or path == "dist/NexoR.min.lua" then
		return read(path)
	end
	return nil
end

-- routes(url) -> body string, or nil for "404".
function stub.env(routes, extra)
	routes = routes or stub.checkoutRoutes
	stub.requests = {}
	local env = setmetatable({}, { __index = _G })
	env.game = setmetatable({
		HttpGet = function(_, url)
			table.insert(stub.requests, url)
			local body = routes(url)
			if body == nil then
				error("HTTP 404 (stub): " .. url, 0)
			end
			return body
		end,
	}, { __index = game })
	env.loadstring = function(source, name)
		return load(source, name or "=loadstring", "t", env)
	end
	for key, value in pairs(extra or {}) do
		env[key] = value
	end
	return env
end

stub.read = read
return stub
