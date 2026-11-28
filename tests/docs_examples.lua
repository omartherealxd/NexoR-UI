-- Runs every ```lua block in README.md and docs/ with a fresh window, as a loadstring user would.
-- The library comes from dist/ through loader/loader.lua with a local HTTP stub (no network).
--   pandoc lua tests/docs_examples.lua
local mock = dofile("tests/mock.lua")
local stub = dofile("tests/http_stub.lua")

local loaderSource = stub.read("loader/loader.lua")
local function loadLibrary()
	local env = stub.env()
	local library = assert(load(loaderSource, "=loader", "t", env))()
	return library, env
end

local files = { "README.md" }
for path in io.popen("ls docs/*.md"):lines() do
	files[#files + 1] = path
end

local total, failed, installs = 0, 0, 0
for _, file in ipairs(files) do
	local text = stub.read(file)
	local index = 0
	for block in text:gmatch("```lua\n(.-)```") do
		index = index + 1
		total = total + 1
		local library = loadLibrary()
		mock.advance(30)
		mock.warnings = {}
		local errorsBefore = #mock.errors
		local Window = library:CreateWindow()
		mock.advance(1)
		local env = stub.env(nil, {
			NexoR = library, Window = Window, Tab = Window:CreateTab("Examples"), setVolume = function() end,
		})
		if block:find("loadstring", 1, true) then
			installs = installs + 1
		end
		local chunk, why = load(block, file .. " block " .. index, "t", env)
		local ok, err = chunk ~= nil, why
		if chunk then
			ok, err = xpcall(chunk, debug.traceback)
		end
		mock.advance(10)
		if ok and #mock.errors > errorsBefore then
			ok, err = false, mock.errors[#mock.errors]
		end
		for _, warning in ipairs(mock.warnings) do
			if ok and warning:find("error", 1, true) then
				ok, err = false, warning
			end
		end
		if not ok then
			failed = failed + 1
			print("FAIL " .. file .. " block " .. index .. "\n" .. tostring(err))
		end
		library:Destroy()
		for _, gui in ipairs(mock.playerGui:GetChildren()) do
			gui:Destroy()
		end
		mock.advance(30)
	end
end
if installs == 0 then
	failed = failed + 1
	print("FAIL no documentation block uses loadstring")
end
print(string.format("%d documentation examples (%d with loadstring), %d failed", total, installs, failed))
os.exit(failed == 0 and 0 or 1)
