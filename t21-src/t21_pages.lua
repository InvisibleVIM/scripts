-- Twenty One pages.
;(function()
	local T = BeyRivals
	local function live(fn)
		task.spawn(function()
			while T.alive do
				pcall(fn)
				task.wait(0.5)
			end
		end)
	end
	do
		local page = makePage("Home", "What it is doing right now.", "Play")
		heading(page, "Now", "left")
		local statusLine = UI.infoLine(page, 20)
		local detailLine = UI.infoLine(page, 40)
		heading(page, "Play", "left")
		toggle(page, "Play for me", "T21Auto")
		hint(page, "On: it plays every turn of yours, trump cards included. Off: you play, and the panel tells you the best move with the chances for drawing and passing.")
		toggle(page, "Learn from opponents", "T21Learn")
		local learnLine = hint(page, "Every showdown shows what the other player held when he drew or passed. On: the odds use what opponents have really done.")
		toggle(page, "Use trump cards", "T21Trumps")
		hint(page, "On: trump cards are played (auto) or suggested (advice) when one is worth more than keeping it. Off: draw and pass only.")
		UI.slider(page, "Time per move", "T21Delay", 0, 10, 0.5, function(v)
			return v == 0 and "At once" or (tostring(v) .. " s")
		end, "How long the auto player waits before it draws or passes, so it does not answer in the same instant every time.")
		heading(page, "Panel", "left")
		toggle(page, "Show the panel", "T21Panel")
		hint(page, "The box on the right of the screen: the suggested move, both hands, what the face-down card could be, and the last lines of the play-by-play. Drag it anywhere.")
		toggle(page, "Only during a game", "T21PanelOnlyInGame")
		heading(page, "This session", "right", "Counted since the script loaded.")
		local rounds, won, lost, tied, matches, cash = UI.kv(page, "Rounds"), UI.kv(page, "Won"), UI.kv(page, "Lost"), UI.kv(page, "Tied"), UI.kv(page, "Matches won"), UI.kv(page, "Cash gained")
		UI.callout(page, "The other player's face-down card cannot be read: the server only sends it at the showdown. What can be known is which cards it is not, and the panel lists every card it could still be.")
		heading(page, "Play-by-play", "right", "The same lines go to TwentyOne/log.txt in the executor's workspace folder.")
		local recent = UI.infoLine(page, 260)
		live(function()
			if learnLine and T.learnedCount then
				learnLine.Text = ("Every showdown shows what the other player held when he drew or passed. On: the odds use what opponents have really done at each distance from the target (the BOT and people counted apart). So far: %d moves by the BOT, %d by people."):format(T.learnedCount("bot"), T.learnedCount("human"))
			end
			statusLine.Text = T.status
			detailLine.Text = T.detail
			rounds.Text = tostring(T.session.rounds)
			won.Text = tostring(T.session.won)
			lost.Text = tostring(T.session.lost)
			tied.Text = tostring(T.session.drawn)
			matches.Text = ("%d of %d"):format(T.session.matchesWon, T.session.matches)
			cash.Text = T.cash and tostring(T.cash - (T.cashStart or T.cash)) or "?"
			local lines = {}
			for index = math.max(1, #T.log - 13), #T.log do
				table.insert(lines, T.log[index])
			end
			recent.Text = #lines > 0 and table.concat(lines, "\n") or "Nothing yet."
		end)
	end
	do
		local page = makePage("Join", "Getting into a game from the menu, and what happens after one.", "Play")
		heading(page, "Queue", "left")
		local joinLine = UI.infoLine(page, 20)
		toggle(page, "Join matches", "T21AutoJoin")
		hint(page, "On: joins the kind of game picked below whenever you are in the menu, and again after every match that ends there.")
		UI.segmented(page, "Mode", "T21JoinMode", { "Players", "Bot", "Ranked" }, "Players sits down in the first open room anyone makes, the moment it appears. Bot makes a room of your own and starts it against the BOT. Ranked joins the ranked queue.", { Players = "Players", Bot = "Bot", Ranked = "Ranked" })
		toggle(page, "Leave a room that does not start", "T21JoinLeave")
		hint(page, "Players only. The host has to press start. On: if he has not after the time below, it leaves and skips his rooms for two minutes. Off: it stays in the room for as long as it takes.")
		UI.slider(page, "Leave after", "T21JoinWait", 10, 120, 5, function(v)
			return tostring(v) .. " s"
		end, "Used when the switch above is on.")
		heading(page, "Room against the BOT", "left")
		UI.slider(page, "Lives", "T21BotLives", 1, 13, 2, function(v)
			return tostring(v)
		end, "How many lives each side starts with in the room it makes for the BOT.")
		UI.slider(page, "Turn timer", "T21BotTimer", 15, 90, 15, function(v)
			return tostring(v) .. " s"
		end, "The room's turn timer. Every match's pay is written to TwentyOne/earnings.csv with these settings, so they can be compared.")
		UI.segmented(page, "Judge", "T21BotJudge", { "SAW", "ELECTRICITY" }, "Which judge the room is made with.", { SAW = "Mr. SAW", ELECTRICITY = "Dr. ELECTROCUTER" })
		heading(page, "Pay test", "left")
		local testLine = UI.infoLine(page, 20)
		UI.buttonPair(page, "Run the pay test", function()
			local plan = {}
			for _, judge in ipairs({ "SAW", "ELECTRICITY" }) do
				for _, lives in ipairs({ 1, 7, 13 }) do
					table.insert(plan, { judge = judge, lives = lives, timer = 15 })
				end
			end
			T.join.test.start(plan)
		end, "Stop it", function()
			T.join.test.stop(false)
		end)
		hint(page, "Plays six rooms against the BOT, one after another: both judges at 1, 7 and 13 lives with the 15 s timer. Each is played until it is won, three tries at most. It switches Join matches, Bot and Play for me on while it runs and puts your settings back after. Results go to the log and TwentyOne/earnings.csv.")
		heading(page, "After a match", "left")
		UI.segmented(page, "Against the same player", "T21After", { "Ask", "Next", "Menu" }, "What to answer when the game asks for another game against the same player. Play again answers at once. Ranked never asks: it goes back to the menu, and Join matches queues again from there.", { Ask = "Ask me", Next = "Play again", Menu = "Menu" })
		heading(page, "So far", "right", "Counted since the script loaded.")
		local triedLine, joinedLine = UI.kv(page, "Rooms tried"), UI.kv(page, "Rooms joined")
		UI.callout(page, "Joining someone's room does not start the game: the host does. Play for me on the Home page is separate, so you can join by hand and let it play, or have it join and play yourself.")
		live(function()
			local join = T.join
			joinLine.Text = join and join.status or "Not ready"
			testLine.Text = join and join.test and join.test.describe() or "Not ready"
			triedLine.Text = tostring(join and join.tried or 0)
			joinedLine.Text = tostring(join and join.joined or 0)
		end)
	end
end)()
