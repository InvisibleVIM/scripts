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
		UI.segmented(page, "After a match", "T21After", { "Ask", "Next", "Menu" }, "What to answer when the game asks for another game against the same player. Play again answers at once. Ranked never asks: it goes back to the menu, and Join matches queues again from there.", { Ask = "Ask me", Next = "Play again", Menu = "Menu" })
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
		heading(page, "Session", "right", "Finished matches since you last reset it. Kept over a relaunch; the match log is never touched.")
		local sinceLine = UI.infoLine(page, 20)
		local matches, won, cash, rate, rounds = UI.kv(page, "Matches"), UI.kv(page, "Won"), UI.kv(page, "Cash"), UI.kv(page, "Cash an hour"), UI.kv(page, "Rounds won, lost, tied")
		UI.button(page, "Reset the session", function()
			T.resetSession()
		end)
		UI.callout(page, "The other player's face-down card cannot be read: the server only sends it at the showdown. What can be known is which cards it is not, and the panel lists every card it could still be.")
		heading(page, "Play-by-play", "right", "The same lines go to TwentyOne/log.txt in the executor's workspace folder.")
		local recent = UI.infoLine(page, 260)
		live(function()
			if learnLine and T.learnedCount then
				learnLine.Text = ("Every showdown shows what the other player held when he drew or passed. On: the odds use what opponents have really done at each distance from the target (the BOT and people counted apart). So far: %d moves by the BOT, %d by people."):format(T.learnedCount("bot"), T.learnedCount("human"))
			end
			statusLine.Text = T.status
			detailLine.Text = T.detail
			local run = T.run
			if run then
				local passed = math.max(os.time() - (tonumber(run.since) or os.time()), 0)
				local day = os.date("%Y-%m-%d", run.since) == os.date("%Y-%m-%d") and "today" or os.date("%d %b", run.since)
				local span = passed >= 3600 and ("%d h %02d min"):format(passed // 3600, passed % 3600 // 60) or ("%d min"):format(passed // 60)
				local function money(amount)
					local digits = tostring(math.abs(math.floor(amount + 0.5))):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
					return (amount < 0 and "-" or "+") .. digits .. "$"
				end
				sinceLine.Text = ("Since %s %s (%s ago)."):format(day, os.date("%H:%M", run.since), span)
				matches.Text = tostring(run.matches or 0)
				won.Text = (run.matches or 0) > 0 and ("%d (%d%%)"):format(run.won or 0, math.floor((run.won or 0) / run.matches * 100 + 0.5)) or "0"
				cash.Text = money(run.cash or 0)
				rate.Text = passed >= 60 and (run.cash or 0) ~= 0 and money((run.cash or 0) / passed * 3600) or "not yet"
				rounds.Text = ("%d, %d, %d"):format(run.roundsWon or 0, run.roundsLost or 0, run.roundsTied or 0)
			end
			local lines = {}
			for index = math.max(1, #T.log - 13), #T.log do
				table.insert(lines, T.log[index])
			end
			recent.Text = #lines > 0 and table.concat(lines, "\n") or "Nothing yet."
		end)
	end
	do
		local page = makePage("Join", "Getting into a game from the menu.", "Play")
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
	do
		local page = makePage("Matches", "Every match with who it was against, how it ended and what it paid. Double-click one to read it play by play.", "Play")
		heading(page, "Match log", "left", "Newest first, every match kept. The newest 50 show; Add 5 at the bottom brings up older ones.")
		local summary = UI.infoLine(page, 20)
		local face = summary.FontFace
		local body = UI.slot(page, 420)
		local holder = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = UI.nextOrder(), Parent = body }, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }),
		})
		hint(page, "Click a match to pick it, double-click to open its play-by-play: every card dealt and drawn, every trump card you got and every one either of you played, each showdown and what the round cost.")
		heading(page, "Session", "right", "The same figures from the moment you last reset them. Kept over a relaunch.")
		local sinceLine = UI.infoLine(page, 20)
		local runPlayed, runWon, runCash, runRate, runBest = UI.kv(page, "Matches"), UI.kv(page, "Won"), UI.kv(page, "Cash"), UI.kv(page, "Cash an hour"), UI.kv(page, "Best paid")
		UI.button(page, "Reset the session", function()
			T.resetSession()
		end)
		heading(page, "Totals", "right", "Over the matches in the log.")
		local playedLine, wonLine, cashLine, bestLine = UI.kv(page, "Matches"), UI.kv(page, "Won"), UI.kv(page, "Cash"), UI.kv(page, "Best paid")
		UI.callout(page, "The cash is what your balance moved by between the start of the match and a few seconds after its end, so it is the game's own figure, not an estimate.")

		local function escape(text)
			return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
		end
		local function hex(colour)
			return ("#%02X%02X%02X"):format(math.floor(colour.R * 255 + 0.5), math.floor(colour.G * 255 + 0.5), math.floor(colour.B * 255 + 0.5))
		end
		local function money(amount)
			if not amount then
				return "?"
			end
			local digits = tostring(math.abs(math.floor(amount + 0.5))):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
			return (amount < 0 and "-" or "+") .. digits .. "$"
		end
		local function clock(seconds)
			seconds = math.max(0, math.floor(tonumber(seconds) or 0))
			return ("%d:%02d"):format(seconds // 60, seconds % 60)
		end
		local function when(stamp)
			stamp = tonumber(stamp) or os.time()
			local day = os.date("%Y-%m-%d", stamp) == os.date("%Y-%m-%d") and "today" or os.date("%d %b", stamp)
			return day .. " " .. os.date("%H:%M", stamp)
		end
		local function resultOf(entry)
			if entry.result == "won" then
				return "WON", WIN
			elseif entry.result == "lost" then
				return "LOST", LOSS
			end
			return "ENDED", UI.roles.Muted
		end
		---The play-by-play of one match as rich text, a block per round.
		local function story(entry)
			local roles = UI.roles
			local accent, muted, text = hex(roles.Accent), hex(roles.Muted), hex(roles.Font)
			local win, loss = hex(WIN), hex(LOSS)
			local first
			local function at(line)
				local h, m, s = line:match("^(%d%d):(%d%d):(%d%d) ")
				if not h then
					return ""
				end
				local now = tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(s)
				first = first or now
				local passed = now - first
				if passed < 0 then
					passed += 86400
				end
				return ('<font color="%s">%s</font>  '):format(muted, clock(passed))
			end
			local blocks, lines = {}, {}
			local function push()
				if #lines > 0 then
					table.insert(blocks, table.concat(lines, "\n"))
					lines = {}
				end
			end
			for _, line in ipairs(T.matchLines(entry)) do
				local stamp = at(line)
				local rest = escape(line:gsub("^%d%d:%d%d:%d%d ", ""))
				if rest:find("^Round %d+%.") then
					push()
					local number, tail = rest:match("^Round (%d+)%.%s*(.*)$")
					table.insert(lines, ('<font color="%s"><b>ROUND %s</b></font>   <font color="%s">%s</font>'):format(accent, number, muted, tail or ""))
				elseif rest:find("^Showdown") then
					table.insert(lines, stamp .. ('<font color="%s"><b>%s</b></font>'):format(text, rest))
				elseif rest:find("^You win the round") then
					table.insert(lines, stamp .. ('<font color="%s"><b>%s</b></font>'):format(win, rest))
				elseif rest:find("^You lose the round") then
					table.insert(lines, stamp .. ('<font color="%s"><b>%s</b></font>'):format(loss, rest))
				elseif rest:find("^── ") then
					push()
					table.insert(lines, ('<font color="%s"><b>%s</b></font>'):format(muted, rest:gsub("^── ", "")))
					push()
				elseif rest:find("^▶") then
					table.insert(lines, stamp .. ('<font color="%s">%s</font>'):format(accent, rest))
				elseif rest:find("trump card") or rest:find("^· You played") then
					table.insert(lines, stamp .. ('<font color="%s">%s</font>'):format(text, rest))
				elseif rest:find("^·") or rest:find("^Your move") or rest:find("^Lives:") or rest:find("^Bets now") then
					table.insert(lines, stamp .. ('<font color="%s">%s</font>'):format(muted, rest))
				else
					table.insert(lines, stamp .. ('<font color="%s">%s</font>'):format(text, rest))
				end
				if #lines >= 30 then
					push()
				end
			end
			push()
			return blocks
		end
		local viewer
		local function open(entry)
			if viewer then
				viewer:Destroy()
			end
			local roles = UI.roles
			local word, colour = resultOf(entry)
			viewer = create("Frame", {
				Name = "MatchViewer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 680, 0.82, 0),
				BackgroundColor3 = roles.Background, BorderSizePixel = 0, ZIndex = 60, Active = true, Parent = UI.screenGui,
			}, {
				create("UICorner", { CornerRadius = UDim.new(0, 10) }),
				create("UIStroke", { Color = roles.Outline, Thickness = 1 }),
				create("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
			})
			create("TextLabel", { Size = UDim2.new(1, -170, 0, 22), BackgroundTransparency = 1, RichText = true, FontFace = face, TextSize = 17, TextColor3 = roles.Font, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 61, Parent = viewer,
				Text = ('<font color="%s"><b>%s</b></font>  against <b>%s</b>   <font color="%s">%s</font>'):format(hex(colour), word, escape(entry.opponent), hex(roles.Accent), money(entry.cash)) })
			create("TextLabel", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, FontFace = face, TextSize = 13, TextColor3 = roles.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 61, Parent = viewer,
				Text = ("%s  ·  %s lives, %s s timer, %s  ·  %d rounds: %d won, %d lost, %d tied  ·  %s"):format(when(entry.id), tostring(entry.lives or "?"), tostring(entry.timer or "?"), tostring(entry.judge or "?"), entry.rounds or 0, entry.won or 0, entry.lost or 0, entry.tied or 0, clock(entry.seconds)) })
			local function topButton(text, offset, action)
				local item = create("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -offset, 0, 0), Size = UDim2.fromOffset(74, 24), BackgroundColor3 = roles.Control, BorderSizePixel = 0, AutoButtonColor = true, FontFace = face, TextSize = 13, TextColor3 = roles.Font, Text = text, ZIndex = 62, Parent = viewer }, { create("UICorner", { CornerRadius = UDim.new(0, 6) }) })
				item.MouseButton1Click:Connect(action)
				return item
			end
			topButton("Close", 0, function()
				if viewer then
					viewer:Destroy()
					viewer = nil
				end
			end)
			local copy
			copy = topButton("Copy", 80, function()
				local done = pcall(function()
					setclipboard(table.concat(T.matchLines(entry), "\n"))
				end)
				copy.Text = done and "Copied" or "No clipboard"
			end)
			local scroll = create("ScrollingFrame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundColor3 = roles.Main, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = roles.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 61, Parent = viewer }, {
				create("UICorner", { CornerRadius = UDim.new(0, 8) }),
				create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14) }),
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }),
			})
			local blocks = story(entry)
			if #blocks == 0 then
				blocks = { ('<font color="%s">Nothing was written down for this match.</font>'):format(hex(roles.Muted)) }
			end
			for index, block in ipairs(blocks) do
				create("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, RichText = true, TextWrapped = true, FontFace = face, TextSize = 13, LineHeight = 1.25, TextColor3 = roles.Font, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = block, LayoutOrder = index, ZIndex = 62, Parent = scroll }):SetAttribute("NoFit", true)
			end
		end
		T.openMatch = open
		local shown, picked, lastClick = nil, nil, { id = nil, at = 0 }
		local limit = 50
		local function rebuild()
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			local roles = UI.roles
			local list = T.matches or {}
			if #list == 0 then
				create("TextLabel", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, FontFace = face, TextSize = 13, TextColor3 = roles.Muted, TextXAlignment = Enum.TextXAlignment.Left, Text = "No match yet. The first one you finish shows up here.", Parent = holder })
				return
			end
			local oldest = math.max(1, #list - limit + 1)
			for index = #list, oldest, -1 do
				local entry = list[index]
				local word, colour = resultOf(entry)
				local row = create("TextButton", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = picked == entry.id and roles.Raised or roles.Control, BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = #list - index, Parent = holder }, {
					create("UICorner", { CornerRadius = UDim.new(0, 6) }),
				})
				create("Frame", { Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(3, 30), BackgroundColor3 = colour, BorderSizePixel = 0, Parent = row }, { create("UICorner", { CornerRadius = UDim.new(0, 2) }) }):SetAttribute("NoTheme", true)
				create("TextLabel", { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -120, 0, 18), BackgroundTransparency = 1, RichText = true, FontFace = face, TextSize = 14, TextColor3 = roles.Font, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row,
					Text = ('<font color="%s"><b>%s</b></font>  against <b>%s</b>'):format(hex(colour), word, escape(entry.opponent)) })
				create("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(100, 18), BackgroundTransparency = 1, FontFace = face, TextSize = 14, TextColor3 = (entry.cash or 0) > 0 and roles.Accent or roles.Muted, TextXAlignment = Enum.TextXAlignment.Right, Text = money(entry.cash), Parent = row })
				create("TextLabel", { Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, -22, 0, 15), BackgroundTransparency = 1, FontFace = face, TextSize = 12, TextColor3 = roles.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row,
					Text = ("%s lives  ·  %d rounds (%d-%d-%d)  ·  %s  ·  %s"):format(tostring(entry.lives or "?"), entry.rounds or 0, entry.won or 0, entry.lost or 0, entry.tied or 0, clock(entry.seconds), when(entry.id)) })
				row.MouseButton1Click:Connect(function()
					local now = os.clock()
					if lastClick.id == entry.id and now - lastClick.at < 0.45 then
						lastClick.at = 0
						open(entry)
						return
					end
					lastClick.id, lastClick.at = entry.id, now
					if picked ~= entry.id then
						picked = entry.id
						shown = nil
					end
				end)
			end
			-- Older matches come up five at a time.
			local older = oldest - 1
			if older > 0 then
				local more = create("TextButton", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = roles.Control, BorderSizePixel = 0, AutoButtonColor = true, FontFace = face, TextSize = 13, TextColor3 = roles.Font, Text = ("Add %d  (%d older)"):format(math.min(5, older), older), LayoutOrder = #list + 1, Parent = holder }, {
					create("UICorner", { CornerRadius = UDim.new(0, 6) }),
				})
				more.MouseButton1Click:Connect(function()
					limit += 5
					shown = nil
				end)
			else
				create("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, FontFace = face, TextSize = 12, TextColor3 = roles.Muted, Text = ("That is all of them: %d."):format(#list), LayoutOrder = #list + 1, Parent = holder })
			end
		end
		live(function()
			local list = T.matches or {}
			local signature = ("%d|%s|%s|%d"):format(#list, tostring(T.matchesVersion), tostring(picked), limit)
			if signature ~= shown then
				shown = signature
				rebuild()
				local won, cash, best = 0, 0, nil
				for _, entry in ipairs(list) do
					won += entry.result == "won" and 1 or 0
					cash += tonumber(entry.cash) or 0
					if entry.cash and (not best or entry.cash > best.cash) then
						best = entry
					end
				end
				playedLine.Text = tostring(#list)
				wonLine.Text = #list > 0 and ("%d (%d%%)"):format(won, math.floor(won / #list * 100 + 0.5)) or "0"
				cashLine.Text = money(cash)
				bestLine.Text = best and ("%s, %s"):format(money(best.cash), best.opponent) or "none"
			end
			local run = T.run
			if run then
				local passed = math.max(os.time() - (tonumber(run.since) or os.time()), 0)
				local span = passed >= 3600 and ("%d h %02d min"):format(passed // 3600, passed % 3600 // 60) or ("%d min"):format(passed // 60)
				sinceLine.Text = ("Since %s (%s ago)."):format(when(run.since), span)
				runPlayed.Text = tostring(run.matches or 0)
				runWon.Text = (run.matches or 0) > 0 and ("%d (%d%%)"):format(run.won or 0, math.floor((run.won or 0) / run.matches * 100 + 0.5)) or "0"
				runCash.Text = money(run.cash or 0)
				runRate.Text = passed >= 60 and (run.cash or 0) ~= 0 and money((run.cash or 0) / passed * 3600) or "not yet"
				runBest.Text = run.best and ("%s, %s"):format(money(run.best), tostring(run.bestOpponent)) or "none"
			end
			local current = T.current
			summary.Text = current and ("On the table now: against %s, %d lines written."):format(tostring(current.opponent), #current.lines) or "No match on the table."
		end)
	end
end)()
