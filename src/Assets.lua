-- NexoR | Assets. URIs are tried in order; if all fail a text fallback is shown.
-- The second URI renders Decal ids that rbxassetid:// cannot display directly.
local function sources(id)
	return { "rbxassetid://" .. id, "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420" }
end

return {
	Logo = sources("82906697196242"),
	Texture = sources("103907037562759"),
}
