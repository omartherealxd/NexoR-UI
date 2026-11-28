# Ranks

Exactly seven, highest first: **Owner, Admin, Tester, VIP, Premium, Member, No Member**.
"Premium" is a NexoR rank, unrelated to Roblox Premium.

Ranks are part of the build: the repository owner edits `src/Config/Ranks.lua` and runs
`python3 tools/build.py`; players who load NexoR through the loader cannot change them.

```lua
return {
	ByUserId = { [123456789] = "Owner", [987654321] = "Tester" }, -- preferred
	ByUsername = { ["omartf14"] = "Owner" },                      -- lowercase
}
```

Anyone not listed is No Member. If several sources apply, the highest rank wins. The interface has no
way to change a rank.

## Future Discord verification

The bot, account linking and backend are **not** part of 1.0.0. The hook is ready:

```lua
NexoR:SetVerificationProvider(function(player)
	return player:GetAttribute("DiscordVerified") == true -- set by your server later
end)
```

It can only grant Member (never a higher rank, never overwrites one). It may yield.

## Security

This runs on the player's device, so an exploiter can change what their own client shows.
Never grant items, commands or access based on the badge. Check permissions on the server.
