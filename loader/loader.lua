--[[
	NexoR UI Library | loader
	Small bootstrap: downloads the NexoR distribution file from GitHub, checks it and returns the library.
	It does not contain the library itself.

	Usage (stable channel, pinned to the release this loader belongs to):
		local NexoR = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_GITHUB_USER/YOUR_REPO/main/loader/loader.lua"))()

	Options (a table passed to the chunk):
		local NexoR = loadstring(game:HttpGet(LOADER_URL))({
			Version  = "1.0.0",  -- load that exact release (git tag v1.0.0)
			Channel  = "stable", -- "stable" (default) or "dev" (development branch, may change at any time)
			Minified = false,    -- true loads dist/NexoR.min.lua (comments and indentation removed)
			BaseUrl  = nil,      -- override the raw base URL, e.g. for a fork or mirror
		})

	Needs an environment with `loadstring` and `game:HttpGet`. Errors are raised as "[NexoR Loader] ...".
]]

-- Set these two lines once, when the official repository exists (tools/configure_repo.py does it for you).
local REPO = "YOUR_GITHUB_USER/YOUR_REPO"
local BASE_URL = "https://raw.githubusercontent.com/" .. REPO

-- Written by tools/build.py from the VERSION file. The default load is this exact release.
local STABLE_VERSION = "1.0.0"
local DEV_BRANCH = "dev"

local function fail(message)
	error("[NexoR Loader] " .. message, 0)
end

local options = ...
if options == nil then
	options = {}
elseif type(options) ~= "table" then
	fail("options must be a table, got " .. type(options))
end

local channel = options.Channel or "stable"
if channel ~= "stable" and channel ~= "dev" then
	fail("unknown Channel '" .. tostring(channel) .. "' (use \"stable\" or \"dev\")")
end
if options.Version ~= nil and (type(options.Version) ~= "string" or not options.Version:match("^%d+%.%d+%.%d+[%w%.%-]*$")) then
	fail("Version must look like \"1.0.0\", got " .. tostring(options.Version))
end
if options.Version ~= nil and channel == "dev" then
	fail("Version and Channel = \"dev\" cannot be combined")
end

if type(loadstring) ~= "function" then
	fail("this environment has no loadstring, so NexoR cannot be loaded from GitHub")
end
local okGame, httpGet = pcall(function()
	return game.HttpGet
end)
if not okGame or type(httpGet) ~= "function" then
	fail("this environment has no game:HttpGet, so NexoR cannot be downloaded")
end

local expectedVersion = options.Version
local ref
if channel == "dev" then
	ref = DEV_BRANCH
else
	expectedVersion = expectedVersion or STABLE_VERSION
	ref = "v" .. expectedVersion
end

local base = options.BaseUrl or BASE_URL
if type(base) ~= "string" or base == "" then
	fail("BaseUrl must be a non-empty string")
end
base = base:gsub("/+$", "")
local url = ("%s/%s/dist/%s"):format(base, ref, options.Minified and "NexoR.min.lua" or "NexoR.lua")

local okFetch, body = pcall(function()
	return game:HttpGet(url)
end)
if not okFetch then
	local hint = base:find("YOUR_GITHUB_USER", 1, true)
		and " (this loader still has the placeholder repository: set REPO in loader/loader.lua)"
		or " (check the URL, that the ref '" .. ref .. "' exists, and that HTTP requests are allowed)"
	fail("download failed for " .. url .. ": " .. tostring(body) .. hint)
end
if type(body) ~= "string" or body == "" then
	fail("empty response from " .. url)
end
-- raw.githubusercontent.com answers a missing file with the plain text "404: Not Found".
if #body < 200 and body:match("^%s*4%d%d:") then
	fail("GitHub returned '" .. body:gsub("%s+$", "") .. "' for " .. url .. " (does ref '" .. ref .. "' exist and contain dist/?)")
end

local chunk, compileError = loadstring(body, "=NexoR")
if not chunk then
	fail("downloaded file does not compile: " .. tostring(compileError))
end
local okRun, library = pcall(chunk)
if not okRun then
	fail("NexoR failed to initialize: " .. tostring(library))
end

-- Never hand back something that is only part of the library.
if type(library) ~= "table" then
	fail("NexoR returned " .. type(library) .. " instead of the library table")
end
for _, name in ipairs({ "CreateWindow", "Notify", "RegisterTheme", "AddTranslations", "GetRank", "SetVerificationProvider", "Destroy" }) do
	if type(library[name]) ~= "function" then
		fail("the downloaded library is incomplete: missing method " .. name)
	end
end
if type(library.Version) ~= "string" then
	fail("the downloaded library has no Version")
end
if expectedVersion and library.Version ~= expectedVersion then
	fail("expected NexoR " .. expectedVersion .. " but " .. url .. " contains " .. library.Version)
end

return library
