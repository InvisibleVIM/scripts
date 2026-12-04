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
		heading(page, "Now", "left")
		local now = UI.infoLine(page, 40)
		heading(page, "Skill checks", "left", "The spinning prompt while repairing or healing.")
		toggle(page, "Hit skill checks for me", "VDAutoSkill", "Presses your own skill check key when the line is inside the zone. Works on generators and on healing.")
		UI.segmented(page, "Aim for", "VDSkillMode", { "Great", "Good", "Mixed" }, "Great always lands the small zone. Good always lands the normal zone. Mixed lands the small zone some of the time, which looks more like a person.")
		UI.slider(page, "Mixed: great hits", "VDGreatCount", 0, 20, 1, function(value)
			return ("%d of every %d"):format(math.min(value, Config.VDGreatOutOf), Config.VDGreatOutOf)
		end, "How many checks land the small zone in Mixed.")
		UI.slider(page, "Mixed: out of", "VDGreatOutOf", 1, 20, 1, function(value)
			return ("%d checks"):format(value)
		end, "The size of each run. 7 of every 10 means exactly 7 great and 3 good in each 10 checks, in a random order.")
		heading(page, "This session", "right")
		local hits = UI.kv(page, "Checks hit")
		local great = UI.kv(page, "Great")
		local good = UI.kv(page, "Good")
		UI.callout(page, "It only presses the key, the same as you would. Nothing is sent to the server by the script, and it never moves you or touches the generator.")
		live(function()
			local count = 0
			for _ in pairs(V.tracked) do
				count += 1
			end
			now.Text = (V.status or "") .. ("\n%d things marked."):format(count)
			hits.Text = tostring(V.skill.pressed)
			great.Text = tostring(V.skill.great)
			good.Text = tostring(V.skill.good)
		end)
	end
	do
		local page = makePage("Game ESP", "Who and what is marked through walls in Violence District.", "Play")
		heading(page, "ESP: players", "left", "Pick the teams to mark. You are never marked yourself.")
		toggle(page, "Survivors", "VDSurvivors", "Blue. Turns gold when one is down or on a hook, and shows how many times they have been hooked.")
		toggle(page, "Killer", "VDKiller", "Red, with which killer it is. Says so when the killer is chasing you.")
		toggle(page, "Spectators", "VDSpectators", "Grey. People waiting in the lobby.")
		toggle(page, "Show names", "VDNames")
		toggle(page, "Show distance", "VDDistance")
		heading(page, "ESP: map", "right")
		toggle(page, "Generators", "VDGenerators", "Red to gold as the repair goes up, with the percentage and how many survivors are on it.")
		toggle(page, "Hide finished generators", "VDHideDone")
		toggle(page, "Exit levers", "VDExits", "The two gate levers, green.")
		toggle(page, "Hooks", "VDHooks")
		toggle(page, "Pallets", "VDPallets", "Only pallets still standing.")
		toggle(page, "Windows", "VDWindows", "The windows you can vault.")
	end
end)()
