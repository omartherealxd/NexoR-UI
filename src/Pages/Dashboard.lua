local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local Root = script.Parent.Parent
local Creator = require(Root.Core.Creator)
local UI = require(Root.Core.UI)
local RankSystem = require(Root.Core.RankSystem)
local Localization = require(Root.Core.Localization)
local Base = require(Root.Components.Base)
local Ranks = require(Root.Config.Ranks)
local AboutMe = require(Root.Config.AboutMe)

return function(window, tab)
	local ctx = window.ctx
	local theme = ctx.theme
	local player = Players.LocalPlayer

	-- Profile card: avatar, username + rank badge on one row, display name below.
	local card = Base.create(ctx, tab, {}, { kind = "Profile" })
	local row = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 1, Parent = card.Instance })
	local avatar = Creator.new("ImageLabel", { Name = "Avatar", Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 0, Parent = row })
	theme:Bind(avatar, { BackgroundColor3 = "Panel" })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = avatar })
	local ring = Creator.new("UIStroke", { Thickness = 2, Parent = avatar })
	theme:Bind(ring, { Color = "Primary" })
	if player then
		avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150"
	end

	local names = Creator.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(78, 9), Size = UDim2.new(1, -78, 0, 46), Parent = row })
	local nameRow = Creator.new("Frame", { Name = "NameRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Parent = names })
	Creator.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = nameRow })
	local username = UI.label(ctx, { Name = "Username", Text = player and player.Name or "—", Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, TextSize = 18, LayoutOrder = 1, Parent = nameRow }, "Text", "FontBold")
	local badge = Base.pill(ctx, nameRow, "…", RankSystem.Style("No Member").Color, false)
	badge.Instance.LayoutOrder = 2
	UI.label(ctx, { Name = "DisplayName", Text = player and player.DisplayName or "—", Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 18), TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Parent = names }, "SubText", "Font")
	card.SearchExtra = function()
		return username.Text
	end
	window.RankBadge = badge

	local function loading(loc)
		return loc:Translate("common.loading")
	end
	local function unavailable(loc)
		return loc:Translate("common.unavailable")
	end
	local function read(getter)
		local ok, value = pcall(getter)
		if ok then
			return value
		end
		return nil
	end

	local profile = tab:CreateInfoPanel({ TitleKey = "dash.profile", Items = {
		{ LabelKey = "dash.userid", Value = player and tostring(player.UserId) or unavailable },
		{ LabelKey = "dash.country", Value = loading },
		{ LabelKey = "dash.language", Value = function()
			local locale = Localization.DetectLocale()
			local code = Localization.CodeFromLocale(locale)
			return code and (Localization.Names[code] .. " (" .. locale .. ")") or locale
		end },
		{ LabelKey = "dash.rank", Value = "…" },
	} })
	window.ProfilePanel = profile

	-- Country comes from Roblox's IP geolocation; it can fail, so it is optional.
	task.spawn(function()
		local code = read(function()
			return LocalizationService:GetCountryRegionForPlayerAsync(player)
		end)
		if not profile._dead then
			profile:SetItem("dash.country", (typeof(code) == "string" and code ~= "") and code or unavailable)
		end
	end)
	task.spawn(function()
		local rank = RankSystem.Resolve(player, Ranks)
		local style = RankSystem.Style(rank)
		badge:SetText(string.upper(rank))
		badge:Paint(style.Color, style.Filled)
		if not profile._dead then
			profile:SetItem("dash.rank", rank)
		end
		window.Rank = rank
	end)

	local age = read(function()
		return player.AccountAge
	end)
	local membership = read(function()
		return player.MembershipType
	end)
	local verified = read(function()
		return player.HasVerifiedBadge
	end)
	local function yesNo(value)
		return function(loc)
			return loc:Translate(value and "common.yes" or "common.no")
		end
	end
	tab:CreateInfoPanel({ TitleKey = "dash.account", Items = {
		{ LabelKey = "dash.age", Value = age and function(loc)
			return loc:Translate("dash.days", tostring(age))
		end or unavailable },
		{ LabelKey = "dash.premium", Value = membership and yesNo(membership == Enum.MembershipType.Premium) or unavailable },
		{ LabelKey = "dash.verified", Value = verified ~= nil and yesNo(verified) or unavailable },
		{ LabelKey = "dash.input", Value = function(loc)
			local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
			return loc:Translate(touch and "dash.touch" or "dash.keyboard")
		end },
	} })

	-- High LayoutOrder keeps this at the bottom, below anything developers add.
	tab:CreateParagraph({ Title = AboutMe.Title, Content = AboutMe.Content, LayoutOrder = 9000 })
end
