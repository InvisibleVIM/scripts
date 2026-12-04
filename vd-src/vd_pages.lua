-- Violence District pages.
;(function()
	local V = BeyRivals
	local function live(fn)
		task.spawn(function()
			while V.alive do
				pcall(fn)
				task.wait(0.5)
			end
		end)
	end
	do
		local page = makePage("Home", "What it is doing, and skill checks.", "Play")
		heading(page, "Skill checks", "left", "The spinning prompt while repairing or healing.")
		toggle(page, "Hit skill checks for me", "VDAutoSkill", "Presses your own skill check key when the line is inside the zone. Works on generators and on healing.")
		UI.segmented(page, "Aim for", "VDSkillMode", { "Great", "Good", "Mixed" }, "Great always lands the small zone. Good always lands the normal zone. Mixed lands the small zone some of the time and just barely misses it the rest, which looks more like a person.")
		UI.slider(page, "Mixed: great hits", "VDGreatCount", 0, 20, 1, function(value)
			return ("%d of every %d"):format(math.min(value, Config.VDGreatOutOf), Config.VDGreatOutOf)
		end, "How many checks land the small zone in Mixed.")
		UI.slider(page, "Mixed: out of", "VDGreatOutOf", 1, 20, 1, function(value)
			return ("%d checks"):format(value)
		end, "The size of each run. 7 of every 10 means exactly 7 great and 3 good in each 10 checks, in a random order.")
		UI.slider(page, "King's Scourge: great hits", "VDScourgeCount", 0, 20, 1, function(value)
			return ("%d of every %d"):format(math.min(value, Config.VDScourgeOutOf), Config.VDScourgeOutOf)
		end, "Mixed only. The killer perk King's Scourge throws a run of 9 to 15 checks at you when a generator reaches 90%. This is how many of those land the small zone; the rest just miss it, which still passes.")
		UI.slider(page, "King's Scourge: out of", "VDScourgeOutOf", 1, 20, 1, function(value)
			return ("%d checks"):format(value)
		end)
		heading(page, "Parrying Dagger", "left", "Only does anything while you hold the Parrying Dagger and are not injured.")
		toggle(page, "Parry for me", "VDAutoParry", "Presses your item key when the killer starts a lunge or a swing at you. It learns each killer's attack animations as rounds are played, so it gets better after the first hits it sees.")
		UI.slider(page, "Parry within", "VDParryRange", 6, 24, 1, function(value)
			return ("%d studs"):format(value)
		end, "How close the killer must be when he starts his lunge. A plain swing uses three quarters of this.")
		heading(page, "Now", "right")
		local now = UI.infoLine(page, 100)
		live(function()
			local count = 0
			for _ in pairs(V.tracked) do
				count += 1
			end
			now.Text = (V.status or "") .. ("\n%d things marked.\nSkill checks hit: %d (%d great, %d good).\nParries: %d pressed, %d landed.\n%s"):format(count, V.skill.pressed, V.skill.great, V.skill.good, V.parry.pressed, V.parry.landed, V.parry.last)
		end)
	end
	do
		local page = makePage("Game ESP", "Who and what is marked through walls in Violence District.", "Play")
		heading(page, "ESP: players", "left", "Pick the teams to mark. You are never marked yourself.")
		toggle(page, "Survivors", "VDSurvivors", "Blue. Turns gold when one is down or on a hook, and shows how many times they have been hooked.")
		toggle(page, "Killer", "VDKiller", "Red, with which killer it is. Says so when the killer is chasing you.")
		toggle(page, "Spectators", "VDSpectators", "Grey. People waiting in the lobby.")
		toggle(page, "Show names", "VDNames")
		toggle(page, "Show health", "VDHealth", "Health next to the name, for survivors and the killer.")
		toggle(page, "Show distance", "VDDistance")
		heading(page, "ESP: map", "right")
		toggle(page, "Generators", "VDGenerators", "Red to gold as the repair goes up, with the percentage and how many survivors are on it.")
		toggle(page, "Hide finished generators", "VDHideDone")
		toggle(page, "Exit levers", "VDExits", "The two gate levers, green.")
		toggle(page, "Hooks", "VDHooks")
		toggle(page, "Pallets", "VDPallets", "Standing and dropped pallets. Broken ones are left out.")
		toggle(page, "Windows", "VDWindows", "The windows you can vault.")
	end
end)()
