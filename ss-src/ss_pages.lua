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
	hint(page, "The helper's panel can be dragged anywhere; it stays where you leave it.")
	heading(page, "Prompts", "left")
	toggle(page, "No hold time on prompts", "SSNoHold", "Every \"hold E\" prompt fires on a tap. This changes the game's prompts on your side, so it is not strictly legit. A wait the server itself enforces (a machine still cooking, say) stays.")
	UI.keybind(page, "Key for it", "SSNoHoldKey", "Click the box and press a key; Backspace clears it.")
	heading(page, "Auto farm", "right", "Plays the whole chapter by itself and goes again. Not legit: it moves you about, skips cutscenes and copies ingredients. One mode at a time; it also switches the helper off.")
	toggle(page, "Chapter 1", "SSChapter1")
	toggle(page, "Chapter 2", "SSChapter2")
	toggle(page, "Survival", "SSSurvival")
	toggle(page, "Fly", "SSFly", "The farm's own flying. Cannot be on with the helper.")
	-- ss-4. USER: "can you make it so that the timer is instant? so i teleport into chapter 1 or 2
	-- or survival instantly? or some other method to get into a lobby by myself?" The circle's
	-- countdown (TimeToTeleport, 25 s) belongs to the server and cannot be shortened from here.
	-- The auto farm never used the circles though: it asks Roblox to join the chapter's place
	-- directly, which skips the circle and its timer. These buttons do the same without the farm.
	heading(page, "Go now", "left", "Skips the teleport circle and its countdown: joins the place directly.")
	local function go(placeId)
		return function()
			pcall(function()
				game:GetService("TeleportService"):Teleport(placeId, localPlayer)
			end)
		end
	end
	UI.buttonPair(page, "Chapter 1", go(16454414227), "Chapter 2", go(17821427181))
	UI.buttonPair(page, "Survival", go(17820412646), "Lobby", go(17646166259))
	hint(page, "You go alone: nobody in the lobby is taken with you. If Roblox has an open server of that place with other players in it, it may put you there.")
	heading(page, "Now", "right")
	local now = UI.infoLine(page, 70)
	-- USER (ss-2): "add in a toggle that removes cooldowns on proximity prompts. allow me to set a
	-- keybind for the toggle." Every ProximityPrompt's HoldDuration is set to 0 while it is on and put
	-- back to what it was when it is off. The game re-making or resetting a prompt is caught by a
	-- sweep twice a second.
	-- ss-3. USER: "it's broken. even when i turn it off it's still on?" The table of original hold
	-- times was a weak one keyed by the prompts, and Roblox lets such entries be collected while the
	-- prompt itself lives on, so by the time it was switched off there was nothing left to put back.
	-- It is an ordinary table now, emptied only of prompts that have gone.
	local held = {}
	local function instant(prompt)
		if prompt:IsA("ProximityPrompt") and prompt.HoldDuration > 0 then
			if held[prompt] == nil then
				held[prompt] = prompt.HoldDuration
			end
			prompt.HoldDuration = 0
		end
	end
	table.insert(B.connections, workspace.DescendantAdded:Connect(function(thing)
		if Config.SSNoHold and thing:IsA("ProximityPrompt") then
			task.defer(function()
				pcall(instant, thing)
			end)
		end
	end))
	task.spawn(function()
		local was = false
		while B.alive do
			pcall(function()
				if Config.SSNoHold then
					for _, thing in ipairs(workspace:GetDescendants()) do
						if thing:IsA("ProximityPrompt") then
							instant(thing)
						end
					end
					for prompt in pairs(held) do
						if not prompt:IsDescendantOf(game) then
							held[prompt] = nil
						end
					end
				elseif was then
					for prompt, seconds in pairs(held) do
						if prompt.Parent then
							prompt.HoldDuration = seconds
						end
						held[prompt] = nil
					end
				end
				was = Config.SSNoHold == true
			end)
			task.wait(Config.SSNoHold and 0.5 or 0.2)
		end
		for prompt, seconds in pairs(held) do
			pcall(function()
				prompt.HoldDuration = seconds
			end)
		end
	end)
	local Input = game:GetService("UserInputService")
	table.insert(B.connections, Input.InputBegan:Connect(function(pressed)
		if pressed.UserInputType ~= Enum.UserInputType.Keyboard or Input:GetFocusedTextBox() then
			return
		end
		local wanted = tostring(Config.SSNoHoldKey or "None")
		if wanted ~= "None" and wanted ~= "" and pressed.KeyCode.Name == wanted then
			Config.SSNoHold = not Config.SSNoHold
			for _, refresh in ipairs(B.toggleRefreshers or {}) do
				pcall(refresh)
			end
			pcall(UI.toast, "Prompts", Config.SSNoHold and "No hold time: on" or "No hold time: off", 2)
		end
	end))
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
