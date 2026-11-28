-- Rank assignment. Valid ranks: Owner, Admin, Tester, VIP, Premium, Member, No Member.
-- Players not listed here are "No Member". UserId is the reliable key; usernames can change.
-- This file only controls the badge. Check real permissions on the server.
return {
	ByUserId = {
		-- [123456789] = "Owner",
	},
	ByUsername = { -- lowercase usernames
		["omartf14"] = "Owner",
	},
}
