# Configuration profiles

A profile stores: theme (and custom themes), animation settings, language, notification preferences,
interface settings (scale, mobile, blur, toggle key...) and the values of elements with a `Flag`.

```lua
Tab:CreateSlider({ Name = "Volume", Flag = "volume", Callback = setVolume })
Window:SaveConfig("Default")
Window:SetDefaultConfig("Default") -- loads on next start while auto-load is on
```

Loaded values also apply to flagged elements you create later. Loading runs your callbacks.

## Persistent storage

Only for game developers who can run server code: run `server/NexoRStorage.server.lua` as a server `Script`
(the place needs DataStore access). It creates a `NexoRStorage` RemoteFunction in `ReplicatedStorage`; the client
finds it automatically and stores one entry per player and `ConfigKey`. A script loaded from GitHub on the
client cannot add server code, so this bridge does not apply there.
The server builds the key from the caller's UserId, limits size and rate, and never trusts a path.

Without the script (the usual case with the loader), profiles are kept in memory for the session only (the
Configuration Manager says so). Use a custom adapter below if your environment offers its own storage.
If loading from storage fails, NexoR refuses to save, so existing data is not overwritten.

## Custom adapter

```lua
local memory
local adapter = {
	Persistent = true,
	Load = function() return true, memory end,           -- ok, jsonStringOrNil, err
	Save = function(json) memory = json return true end, -- ok, err
}
NexoR:CreateWindow({ Storage = adapter })
```

Names are 1-32 characters. Invalid or corrupted data is ignored with a warning.
