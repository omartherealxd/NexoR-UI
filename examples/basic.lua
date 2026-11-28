-- NexoR basic example. Needs an environment with loadstring and game:HttpGet (see docs/Runtime.md).
-- Replace the URL with the raw URL of loader/loader.lua in the official repository.
local NexoR = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_GITHUB_USER/YOUR_REPO/main/loader/loader.lua"))()

-- Developer strings: add them per language, then use NameKey. Missing languages fall back to English.
NexoR:AddTranslations("en", { ["game.hints"] = "Show hints", ["game.volume"] = "Music volume" })
NexoR:AddTranslations("es", { ["game.hints"] = "Mostrar pistas", ["game.volume"] = "Volumen de música" })

local Window = NexoR:CreateWindow({
	Title = "NexoR",
	Author = "Omartf14",
	Theme = "NexoR Orange",
})

-- "Dashboard" already exists, so this returns the built-in tab.
local Dashboard = Window:CreateTab({ Name = "Dashboard", Icon = "home" })
Dashboard:CreateButton({
	Name = "Example Button",
	Callback = function()
		print("NexoR is working!")
	end,
})
Dashboard:CreateToggle({
	Name = "Example Toggle",
	Default = false,
	Callback = function(value)
		print(value)
	end,
})

-- A custom tab. Elements with a Flag are saved in configuration profiles.
local Game = Window:CreateTab({ Name = "Game", Icon = "star" })
local Audio = Game:CreateSection({ Name = "Audio" })
Audio:CreateSlider({
	NameKey = "game.volume",
	Min = 0,
	Max = 100,
	Default = 60,
	Suffix = "%",
	Flag = "musicVolume",
	Callback = function(value)
		print("Volume", value)
	end,
})
Game:CreateToggle({ NameKey = "game.hints", Default = true, Flag = "hints", Tooltip = "Shows tips on screen" })

Window:CreateRadialMenu({
	Key = Enum.KeyCode.G,
	Items = {
		{ Name = "Settings", Icon = "gear", Callback = function() Window:SelectTab("Settings") Window:Open() end },
		{ Name = "Hide", Icon = "x", Callback = function() Window:Close() end },
	},
})

Window:Notify({ Title = "NexoR", Description = "Loaded. RightShift shows or hides the window.", Type = "Success" })
