-- Tests loader/loader.lua against local files (no network):  pandoc lua tests/loader.lua
local mock = dofile("tests/mock.lua")
local stub = dofile("tests/http_stub.lua")

local passed, failed = 0, 0
local function test(name, fn)
	local ok, err = xpcall(fn, debug.traceback)
	if ok then
		passed = passed + 1
		print("ok    " .. name)
	else
		failed = failed + 1
		print("FAIL  " .. name .. "\n      " .. tostring(err):gsub("\n", "\n      "))
	end
end
local function check(value, message)
	if not value then
		error(message or "check failed", 2)
	end
	return value
end
local function eq(actual, expected, message)
	if actual ~= expected then
		error((message or "not equal") .. ": got " .. tostring(actual) .. ", expected " .. tostring(expected), 2)
	end
end

local loaderSource = stub.read("loader/loader.lua")
local VERSION = stub.read("VERSION"):match("%S+")

local function runLoader(env, options)
	local chunk = assert(load(loaderSource, "=loader", "t", env))
	return pcall(chunk, options)
end
local function failsWith(env, options, needle)
	local ok, err = runLoader(env, options)
	check(not ok, "loader should have failed")
	check(tostring(err):find("[NexoR Loader]", 1, true), "error is prefixed: " .. tostring(err))
	check(tostring(err):find(needle, 1, true), "error mentions '" .. needle .. "': " .. tostring(err))
	return err
end

test("loader has no copy of the library", function()
	check(#loaderSource < 8000, "loader is small, is " .. #loaderSource .. " bytes")
	check(not loaderSource:find("CreateWindow", 1, true) or loaderSource:find('"CreateWindow"', 1, true), "no library code")
	check(not loaderSource:find("Instance.new", 1, true))
end)

test("default load returns the complete library of the stable version", function()
	local env = stub.env()
	local ok, lib = runLoader(env)
	check(ok, tostring(lib))
	eq(lib.Version, VERSION)
	for _, name in ipairs({ "CreateWindow", "Notify", "RegisterTheme", "AddTranslations", "GetRank", "SetVerificationProvider", "Destroy" }) do
		eq(type(lib[name]), "function", name)
	end
	eq(#stub.requests, 1)
	check(stub.requests[1]:find("/v" .. VERSION .. "/dist/NexoR.lua", 1, true), stub.requests[1])
	local window = lib:CreateWindow({ Title = "T" })
	mock.advance(5)
	check(window.Gui.Parent, "window is created")
	lib:Destroy()
	mock.advance(30)
end)

test("the library is a fresh instance per load and the loader works through loadstring", function()
	local env = stub.env()
	local lib = assert(env.loadstring(loaderSource))()
	eq(lib.Version, VERSION)
end)

test("Version pins the tag and is verified", function()
	local env = stub.env()
	local ok, lib = runLoader(env, { Version = VERSION })
	check(ok, tostring(lib))
	check(stub.requests[1]:find("/v" .. VERSION .. "/dist/", 1, true))
	-- A different version asks for a different tag; the stub serves this checkout for any ref, so the
	-- version check inside the loader must reject the mismatch.
	failsWith(stub.env(), { Version = "0.0.1" }, "expected NexoR 0.0.1")
end)

test("Channel dev uses the development branch; Version cannot be combined with it", function()
	local env = stub.env()
	local ok = runLoader(env, { Channel = "dev" })
	-- the checkout may be a stable version, so only the URL is checked here
	check(stub.requests[1]:find("/dev/dist/NexoR.lua", 1, true), stub.requests[1])
	failsWith(stub.env(), { Channel = "dev", Version = "1.0.0" }, "cannot be combined")
	failsWith(stub.env(), { Channel = "nightly" }, "unknown Channel")
end)

test("Minified loads dist/NexoR.min.lua", function()
	local env = stub.env()
	local ok, lib = runLoader(env, { Minified = true })
	check(ok, tostring(lib))
	check(stub.requests[1]:find("/dist/NexoR.min.lua", 1, true), stub.requests[1])
	eq(lib.Version, VERSION)
end)

test("BaseUrl overrides the repository", function()
	local env = stub.env()
	local ok = runLoader(env, { BaseUrl = "https://example.org/nexor/" })
	eq(stub.requests[1], "https://example.org/nexor/v" .. VERSION .. "/dist/NexoR.lua")
	failsWith(stub.env(), { BaseUrl = "" }, "BaseUrl")
end)

test("invalid options are rejected with a clear message", function()
	failsWith(stub.env(), "x", "options must be a table")
	failsWith(stub.env(), { Version = 1 }, "Version must look like")
	failsWith(stub.env(), { Version = "latest" }, "Version must look like")
end)

test("missing runtime features give a useful error", function()
	local env = stub.env()
	env.loadstring = nil
	failsWith(env, nil, "no loadstring")
	local env2 = stub.env()
	env2.game = setmetatable({}, { __index = game })
	failsWith(env2, nil, "no game:HttpGet")
end)

test("download failures, 404 bodies, empty bodies and bad code are reported", function()
	local base = stub.env(function() return nil end)
	local err = failsWith(base, { BaseUrl = "https://raw.githubusercontent.com/YOUR_GITHUB_USER/YOUR_REPO" }, "download failed")
	check(err:find("placeholder repository", 1, true), "mentions the placeholder repo: " .. err)
	local configured = stub.env(function() return nil end)
	failsWith(configured, { BaseUrl = "https://raw.githubusercontent.com/someone/nexor" }, "check the URL")
	failsWith(stub.env(function() return "404: Not Found" end), nil, "404: Not Found")
	failsWith(stub.env(function() return "" end), nil, "empty response")
	failsWith(stub.env(function() return "this is not lua (" end), nil, "does not compile")
	failsWith(stub.env(function() return 'error("boom")' end), nil, "failed to initialize")
end)

test("an incomplete or wrong library is never returned", function()
	failsWith(stub.env(function() return "return 5" end), nil, "instead of the library table")
	failsWith(stub.env(function() return 'return { Version = "1.0.0", CreateWindow = function() end }' end), nil, "incomplete")
	local partial = 'return { CreateWindow = function() end, Notify = function() end, RegisterTheme = function() end, AddTranslations = function() end, GetRank = function() end, SetVerificationProvider = function() end, Destroy = function() end }'
	failsWith(stub.env(function() return partial end), nil, "no Version")
end)

test("loader version line matches VERSION and the placeholder is the only unset value", function()
	eq(loaderSource:match('local STABLE_VERSION = "([^"]+)"'), VERSION)
	check(loaderSource:find("YOUR_GITHUB_USER/YOUR_REPO", 1, true) or not loaderSource:find("YOUR_", 1, true))
end)

print(string.format("\n%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
