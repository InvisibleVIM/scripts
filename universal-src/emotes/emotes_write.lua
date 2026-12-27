		local picks = emotesText()
		if picks ~= U.emotesText then
			local first = U.emotesText == nil
			U.emotesText = picks
			pcall(function()
				if not first or not isfile(EMOTE_FILE) then
					if not isfolder("Potent") then
						makefolder("Potent")
					end
					writefile(EMOTE_FILE, picks)
				end
			end)
		end
