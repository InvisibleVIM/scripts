-- Scary Sushi pages.
;(function()
	local B = BeyRivals
	local S = B.sushi
	local KEYS = { "Legit", "LegitESP", "PlayerESP", "Fullbright", "Chapter1", "Chapter2", "Survival", "Fly" }
	-- The script's own settings file is the one that counts; the hub copies start from it.
	for _, key in ipairs(KEYS) do
		Config["SS" .. key] = S and S.settings[key] == true or false
	end
	local page = makePage("Home", "Scary Sushi.", "Play")
	heading(page, "Helper", "left", "Shows what to do and where things are. It does not play for you.")
	toggle(page, "Legit helper", "SSLegit", "A panel with your orders, where each ingredient comes from, what is ready at your station, and warnings when something is hunting you.")
	toggle(page, "Marks in the world", "SSLegitESP", "Outlines the ingredients you still need, where to put what you are holding, and the monsters.")
	toggle(page, "Other players", "SSPlayerESP")
	toggle(page, "Fullbright", "SSFullbright")
	heading(page, "Auto farm", "right", "Plays the whole chapter by itself and goes again. Not legit: it moves you about, skips cutscenes and copies ingredients. One mode at a time; it also switches the helper off.")
	toggle(page, "Chapter 1", "SSChapter1")
	toggle(page, "Chapter 2", "SSChapter2")
	toggle(page, "Survival", "SSSurvival")
	toggle(page, "Fly", "SSFly", "The farm's own flying. Cannot be on with the helper.")
	heading(page, "Now", "right")
	local now = UI.infoLine(page, 70)
	task.spawn(function()
		local seen = {}
		for _, key in ipairs(KEYS) do
			seen[key] = Config["SS" .. key]
		end
		while B.alive do
			pcall(function()
				if not S then
					now.Text = "The Scary Sushi script did not start."
					return
				end
				-- A switch flipped in the menu goes to the script, which may flip others in turn.
				for _, key in ipairs(KEYS) do
					local wanted = Config["SS" .. key] == true
					if wanted ~= seen[key] then
						S.set(key, wanted)
					end
				end
				local changed = false
				for _, key in ipairs(KEYS) do
					local real = S.settings[key] == true
					if Config["SS" .. key] ~= real then
						Config["SS" .. key] = real
						changed = true
					end
					seen[key] = real
				end
				if changed then
					for _, refresh in ipairs(B.toggleRefreshers or {}) do
						pcall(refresh)
					end
				end
				now.Text = ("%s\n%s"):format(S.chapterName(), S.running and ("Farming: %d orders delivered"):format(S.delivered or 0) or (S.settings.Legit and "Helper on" or "Idle"))
			end)
			task.wait(0.2)
		end
	end)
end)()
