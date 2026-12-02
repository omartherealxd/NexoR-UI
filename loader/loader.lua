
--[[
    NexoR UI | Universal Loader
    Repository: omartherealxd/NexoR-UI
]]

local REPO = "omartherealxd/NexoR-UI"
local BASE_URL = "https://raw.githubusercontent.com/" .. REPO

local STABLE_VERSION = "1.0.0"
local DEV_BRANCH = "dev"
local MAIN_BRANCH = "main"

local function fail(message)
    error("[NexoR Loader] " .. tostring(message), 0)
end

local options = ...

if options == nil then
    options = {}
elseif type(options) ~= "table" then
    fail("Options must be a table")
end

local channel = options.Channel or "stable"

if channel ~= "stable" and channel ~= "dev" then
    fail("Unknown channel: " .. tostring(channel))
end

if options.Version ~= nil then
    if type(options.Version) ~= "string"
        or not options.Version:match("^%d+%.%d+%.%d+[%w%.%-]*$") then
        fail("Invalid version format")
    end

    if channel == "dev" then
        fail("Version cannot be combined with dev channel")
    end
end

if type(loadstring) ~= "function" then
    fail("loadstring is not supported in this environment")
end

local expectedVersion = options.Version or STABLE_VERSION
local fileName = options.Minified and "NexoR.min.lua" or "NexoR.lua"

local refs

if channel == "dev" then
    refs = { DEV_BRANCH }
else
    refs = {
        "v" .. expectedVersion,
        MAIN_BRANCH
    }
end

local base = options.BaseUrl or BASE_URL

if type(base) ~= "string" or base == "" then
    fail("Invalid BaseUrl")
end

base = base:gsub("/+$", "")

local function download(ref)
    local url = string.format(
        "%s/%s/dist/%s",
        base,
        ref,
        fileName
    )

    local ok, result = pcall(function()
        return game:HttpGet(url)
    end)

    if not ok then
        return nil, tostring(result)
    end

    if type(result) ~= "string" or result == "" then
        return nil, "Empty response"
    end

    if #result < 200 and result:match("^%s*4%d%d:") then
        return nil, "HTTP 404: " .. url
    end

    return result, url
end

local source
local sourceURL
local errors = {}

for _, ref in ipairs(refs) do
    local body, result = download(ref)

    if body then
        source = body
        sourceURL = result
        break
    else
        table.insert(errors, tostring(result))
    end
end

if not source then
    fail(
        "Unable to download NexoR.\n"
        .. table.concat(errors, "\n")
        .. "\nCheck that dist/" .. fileName
        .. " exists in your GitHub repository."
    )
end

local chunk, compileError = loadstring(source, "=NexoR")

if not chunk then
    fail("Downloaded file has invalid Lua syntax: " .. tostring(compileError))
end

local ok, library = pcall(chunk)

if not ok then
    fail("NexoR initialization failed: " .. tostring(library))
end

if type(library) ~= "table" then
    fail("NexoR did not return a library table")
end

if type(library.CreateWindow) ~= "function" then
    fail("Downloaded library is incomplete: CreateWindow is missing")
end

if type(library.Version) ~= "string" then
    fail("Downloaded library has no version information")
end

if channel == "stable" and library.Version ~= expectedVersion then
    fail(
        "Version mismatch. Expected "
        .. expectedVersion
        .. ", received "
        .. library.Version
        .. ". Source: "
        .. sourceURL
    )
end

return library
