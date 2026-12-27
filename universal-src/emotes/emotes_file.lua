	-- The emote panel's picks and layout belong to the avatar, so like the pins they are one
	-- file every script with these pages reads (universal-8).
	local EMOTE_FILE = "Potent/universal_emotes.json"
	local EMOTE_KEYS = { "UEmoteList", "UEmoteFavs", "UEmoteKeys", "UEmoteAuto", "UEmoteCols", "UEmoteTile", "UEmoteSide", "UEmoteNames" }
	local function emotesText()
		local now = {}
		for _, key in ipairs(EMOTE_KEYS) do
			now[key] = Config[key]
		end
		return httpService:JSONEncode(now)
	end
	pcall(function()
		if isfile(EMOTE_FILE) then
			local saved = httpService:JSONDecode(readfile(EMOTE_FILE))
			if type(saved) == "table" then
				for _, key in ipairs(EMOTE_KEYS) do
					if type(saved[key]) == type(PotentUniversal.DEFAULTS[key]) then
						Config[key] = saved[key]
					end
				end
			end
		end
	end)
