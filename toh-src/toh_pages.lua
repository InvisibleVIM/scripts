-- Tower of Hell pages.
;(function()
	local B = BeyRivals
	local T = B.toh
	local page = makePage("Home", "Tower farm: touches the door, stands on the top steps until the game counts the last section, ends the round with /skip, takes the payout and goes again.", "Play")
	local now = UI.infoLine(page, 110)
	heading(page, "Farm", "left", "The reward is paid when the round ends, by how high you got. Nothing is paid at the door.")
	toggle(page, "Farm towers", "TohAuto", "Up to the finish steps, wait until the top section counts, end the round, repeat.")
	toggle(page, "End the round with /skip", "TohSkip", "Only works where you are the server's owner. Off, or not admin: it waits at the top and takes the payout when the timer runs out.")
	toggle(page, "Touch the door first", "TohDoor", "Going through the white door makes the round clock run double, so the top counts in half the time. Done from the inner side, feet on the carpet.")
	UI.slider(page, "Tower length", "TohLength", 0, 18, 1, function(value)
		return value <= 0 and "leave as it is" or ("%d sections"):format(value)
	end, "Sent as /setlength when the server's length is something else. 18 is the longest and pays the most (325).")
	toggle(page, "Pause when others are here", "TohAloneOnly", "Does nothing while anyone else is in the server.")
	UI.slider(page, "Step every", "TohHop", 0.5, 3, 0.1, function(value)
		return ("%.1f s"):format(value)
	end, "How often it moves to the next finish step while waiting to be counted.")
	UI.slider(page, "Wait before the skip", "TohHold", 0, 10, 0.5, function(value)
		return ("%.1f s"):format(value)
	end, "Extra time at the top after the section has counted.")
	UI.slider(page, "Let a new tower settle", "TohSettle", 3, 30, 1, function(value)
		return ("%d s"):format(value)
	end, "How old the round must be before going up. Going up in a round's first seconds gets you sent back to the lobby for that whole round.")
	heading(page, "By hand", "right", "With the farm off.")
	UI.buttonPair(page, "Go to the top", function()
		return T.goTop() and "Up" or "No tower"
	end, "Skip the tower", function()
		return T.skipNow() and "Sent" or "Not admin"
	end)
	toggle(page, "P goes to the top", "TohKeys")
	toggle(page, "Anchor me", "TohAnchor", "Holds the character still where it is. Released while the farm runs.")
	toggle(page, "Stop the idle kick", "TohAntiAfk")
	heading(page, "Totals", "right")
	local totals = UI.infoLine(page, 76)
	local anchored
	task.spawn(function()
		while B.alive do
			pcall(function()
				local wanted = Config.TohAnchor and not Config.TohAuto
				if wanted ~= anchored then
					anchored = wanted
					T.anchor(wanted)
				end
				local folder = game:GetService("ReplicatedStorage"):FindFirstChild("data")
				local mine = folder and folder:FindFirstChild(tostring(localPlayer.UserId))
				local coins = mine and mine:FindFirstChild("coins") and mine.coins.Value or 0
				local level = localPlayer:FindFirstChild("leaderstats") and localPlayer.leaderstats:FindFirstChild("Level") and localPlayer.leaderstats.Level.Value or 0
				local hourly, cycle = T.rate()
				now.Text = ("%s\n%s\nCoins %d  ·  Level %s  ·  this round pays %d\nRounds %d  ·  last %+d in %.1f s  ·  %.0f coins an hour%s"):format(
					T.state, T.detail, coins, tostring(level), T.pending(), T.rounds, T.lastPay, T.lastCycle, hourly, B.errors.farm and ("\nProblem: " .. B.errors.farm) or "")
				totals.Text = ("This session: %d coins, %d xp, %d rounds (%.1f s each)\nAll time: %d coins, %d xp, %d rounds, %.1f h"):format(T.coins, T.xp, T.rounds, cycle, T.book.coins, T.book.xp, T.book.rounds, T.book.seconds / 3600)
			end)
			task.wait(0.3)
		end
	end)
end)()
