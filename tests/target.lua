-- Loads NexoR for the tests according to NEXOR_TARGET (src | dist | min). Returns NexoR, target, module(path).
-- The bundles are loaded as shipped, except that the final `return bundleRequire(root)` is patched to also return
-- the bundle's module tree, so tests that inspect internal modules can run against dist too.
return function(mock)
	local TARGET = os.getenv("NEXOR_TARGET") or "src"
	local root, NexoR, requireModule
	if TARGET == "src" then
		root = mock.loadTree("src")
		NexoR = mock.require(root)
		requireModule = mock.require
	else
		local file = assert(({ dist = "dist/NexoR.lua", min = "dist/NexoR.min.lua" })[TARGET], "NEXOR_TARGET must be src, dist or min")
		local handle = assert(io.open(file, "rb"))
		local source = handle:read("a")
		handle:close()
		local patched, count = source:gsub("return bundleRequire%(root%)%s*$", "return bundleRequire(root), root, bundleRequire\n")
		assert(count == 1, "bundle must end with 'return bundleRequire(root)'")
		local env = setmetatable({}, { __index = _G, __newindex = function(_, key)
			error("accidental global: " .. tostring(key), 2)
		end })
		NexoR, root, requireModule = assert(load(patched, "@" .. file, "t", env))()
	end
	local function module(path)
		local node = root
		for part in path:gmatch("[^.]+") do
			node = node[part]
		end
		return requireModule(node)
	end
	return NexoR, TARGET, module
end
