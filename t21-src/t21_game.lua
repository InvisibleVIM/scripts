
-- Twenty One: the game layer. In a function of its own: the main chunk has no registers to spare.
;(function()
	local T = BeyRivals
	local RS = game:GetService("ReplicatedStorage")
	local Events = RS:WaitForChild("Events", 30)
	local FOLDER = SETTINGS_FOLDER
	T.errors = {}
	T.status = "Waiting for a game"
	T.detail = ""
	T.log = {}
	T.session = { rounds = 0, won = 0, lost = 0, drawn = 0, matches = 0, matchesWon = 0 }
	T.advice = nil
	if not Events then
		T.status = "This is not Twenty One"
		return
	end

	local Engine = (function()
@ENGINE@
	end)()
	T.Engine = Engine

	local function supervise(name, loop)
		task.spawn(function()
			while T.alive do
				local ok, err = pcall(loop)
				pcall(setthreadidentity, 8)
				if not ok then
					T.errors[name] = tostring(err)
				end
				task.wait(1)
			end
		end)
	end

	---One line of the play-by-play: TwentyOne/log.txt, and the last 80 in memory for the panel.
	local function log(text)
		local line = os.date("%H:%M:%S ") .. text
		table.insert(T.log, line)
		-- The match on the table keeps its own copy, for the match log.
		local current = T.current
		if current and #current.lines < 900 then
			table.insert(current.lines, line)
		end
		if #T.log > 80 then
			table.remove(T.log, 1)
		end
		pcall(function()
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			local path = FOLDER .. "/log.txt"
			if isfile(path) and #readfile(path) < 400000 then
				appendfile(path, line .. "\n")
			else
				writefile(path, line .. "\n")
			end
		end)
	end
	T.say = log

	-- ── The match log: every match with its play-by-play, kept across sessions ───────────────
	-- Every match is kept, with no limit. matches.json holds one short record per match; the
	-- play-by-play of each sits in its own file under matches/ and is only read when that
	-- match is opened, so the list stays quick however long it grows.
	local MATCH_FILE = FOLDER .. "/matches.json"
	local MATCH_FOLDER = FOLDER .. "/matches"
	T.matches = {}
	local function storyPath(entry)
		return ("%s/%s.txt"):format(MATCH_FOLDER, tostring(entry.id))
	end
	local function saveStory(entry, lines)
		pcall(function()
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			if not isfolder(MATCH_FOLDER) then
				makefolder(MATCH_FOLDER)
			end
			writefile(storyPath(entry), table.concat(lines, "\n"))
		end)
	end
	local function saveIndex()
		pcall(function()
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			writefile(MATCH_FILE, game:GetService("HttpService"):JSONEncode(T.matches))
		end)
	end
	---The play-by-play of a filed match, read from its file.
	function T.matchLines(entry)
		if type(entry.lines) == "table" then
			return entry.lines
		end
		local lines = {}
		pcall(function()
			local path = storyPath(entry)
			if isfile(path) then
				lines = readfile(path):split("\n")
			end
		end)
		return lines
	end
	pcall(function()
		if isfile(MATCH_FILE) then
			local saved = game:GetService("HttpService"):JSONDecode(readfile(MATCH_FILE))
			if type(saved) == "table" then
				T.matches = saved
				-- (Records written before t21-45 carried their lines inside: move them out.)
				local moved = false
				for _, entry in ipairs(saved) do
					if type(entry.lines) == "table" then
						saveStory(entry, entry.lines)
						entry.count, entry.lines = #entry.lines, nil
						moved = true
					end
				end
				if moved then
					saveIndex()
				end
			end
		end
	end)
	-- The running session: the same totals as the whole log, from a moment the user picks.
	-- Counted as matches are filed (apart from the log, so a reset never touches it) and kept in a
	-- file, so it carries over a relaunch until it is reset.
	local SESSION_FILE = FOLDER .. "/session.json"
	local function freshSession()
		return { since = os.time(), matches = 0, won = 0, lost = 0, cash = 0, best = nil, bestOpponent = nil, seconds = 0 }
	end
	T.run = freshSession()
	pcall(function()
		if isfile(SESSION_FILE) then
			local saved = game:GetService("HttpService"):JSONDecode(readfile(SESSION_FILE))
			if type(saved) == "table" and tonumber(saved.since) then
				for key, value in pairs(saved) do
					T.run[key] = value
				end
			end
		end
	end)
	local function saveSession()
		pcall(function()
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			writefile(SESSION_FILE, game:GetService("HttpService"):JSONEncode(T.run))
		end)
	end
	function T.resetSession()
		T.run = freshSession()
		saveSession()
	end
	---One round ended: counted in the session at once, not when the match is filed.
	---(They only moved at the end of a match; the user won two rounds and saw nothing change.)
	local function countRound(key)
		T.run[key] = (T.run[key] or 0) + 1
		saveSession()
	end
	---Closes the record of a match and files it. result: "won", "lost" or nil when it is not known.
	local function fileMatch(match, result, cash)
		if not match or match.filed then
			return
		end
		match.filed = true
		if T.current == match then
			T.current = nil
		end
		local session = T.session
		local entry = {
			id = match.startedAt, ended = os.time(), opponent = tostring(match.opponent or "?"), result = result or "unknown", cash = cash,
			lives = match.lives, timer = match.timer, mode = match.mode, judge = match.judge, bet = match.bet,
			rounds = session.rounds - match.rounds, won = session.won - match.won, lost = session.lost - match.lost, tied = session.drawn - match.drawn,
			seconds = math.floor(os.clock() - match.at + 0.5), lines = match.lines,
		}
		local run = T.run
		run.matches += 1
		run.won += entry.result == "won" and 1 or 0
		run.lost += entry.result == "lost" and 1 or 0
		run.cash += tonumber(entry.cash) or 0
		run.seconds += entry.seconds or 0
		if entry.cash and (not run.best or entry.cash > run.best) then
			run.best, run.bestOpponent = entry.cash, entry.opponent
		end
		saveSession()
		saveStory(entry, entry.lines)
		entry.count, entry.lines = #entry.lines, nil
		table.insert(T.matches, entry)
		T.matchesVersion = (T.matchesVersion or 0) + 1
		saveIndex()
	end

	-- ── The table as the server has told it ────────────────────────────────────────────────
	local S = {
		inGame = false, me = nil, them = nil, round = 0,
		cards = { {}, {} }, bets = { 1, 1 }, distances = { 7, 7 }, onTable = { {}, {} },
		trumps = {}, target = 21, baseTarget = 21, deck = {}, turn = nil, theirPassed = nil,
		theirCountAtTurn = 0, version = 0, opponent = "?", timer = 30,
		rules = {},
		-- t21-6: his last move by its sound, his moves this round (for the showdown to
		-- learn from), trump plays waiting to be read, and how many trumps he holds.
		theirLast = nil, theirMoves = {}, pending = {}, theirTrumps = nil,
		-- t21-7: doubts about single cards from his trump plays (card -> multiplier), and my
		-- own last move by its sound.
		soft = {}, myLast = nil,
	}
	T.state = S
	for value = 1, 11 do
		S.deck[value] = value
	end

	---The game's own match object (it holds the same things, a little later than the events).
	local function holder()
		for _, connection in ipairs(getconnections(Events.AddCards.OnClientEvent)) do
			local fn = connection.Function
			if fn and islclosure(fn) then
				local ok, upvalues = pcall(debug.getupvalues, fn)
				if ok then
					for _, value in pairs(upvalues) do
						if type(value) == "table" and rawget(value, "Players") and rawget(value, "Settings") then
							return value
						end
					end
				end
			end
		end
	end
	T.holder = holder

	local function nameOf(player)
		if typeof(player) == "Instance" then
			return player.Name
		end
		return tostring(player)
	end

	local function applySettings(settings)
		S.settings = settings
		S.me, S.them = nil, nil
		for index = 1, 2 do
			if settings["Player" .. index] == localPlayer then
				S.me, S.them = index, 3 - index
			end
		end
		if not S.me then
			return false
		end
		S.opponent = nameOf(settings["Player" .. S.them])
		S.baseTarget = tonumber(settings.WinScore) or 21
		S.target = S.baseTarget
		S.timer = tonumber(settings.Timer) or 30
		if type(settings.Deck) == "table" and #settings.Deck > 0 then
			S.deck = table.clone(settings.Deck)
			table.sort(S.deck)
		end
		local start = tonumber(settings.Saw_Distance) or 7
		S.distances = { start, start }
		return true
	end

	local function plainCards(list)
		local out = {}
		for _, card in ipairs(list or {}) do
			table.insert(out, { card[1], card[2] and true or false })
		end
		return out
	end

	---Picks the table up from the game when the script is loaded in the middle of a match.
	local function syncFromGame()
		local game_ = holder()
		if not game_ or type(game_.Players) ~= "table" or not game_.Settings then
			return false
		end
		if not applySettings(game_.Settings) then
			return false
		end
		for index, entry in pairs(game_.Players) do
			S.cards[index] = plainCards(entry.Cards)
			S.bets[index] = tonumber(entry.Bet) or 1
			S.distances[index] = tonumber(entry.Distance) or S.distances[index]
			local names = {}
			for _, played in ipairs(entry.TrumpsOnTable or {}) do
				table.insert(names, type(played) == "table" and played[1] or played)
			end
			S.onTable[index] = names
			if index == S.me then
				S.trumps = table.clone(entry.Trumps or {})
			end
		end
		S.target = tonumber(game_.WinningScore) or S.baseTarget
		S.inGame = true
		S.version += 1
		return true
	end

	local function values(index, known)
		local list, hidden = {}, 0
		for _, card in ipairs(S.cards[index] or {}) do
			if type(card[1]) == "number" then
				table.insert(list, card[1])
			else
				hidden += 1
			end
		end
		return list, hidden
	end

	-- ── What opponents have done (t21-6) ───────────────────────────────────────────────────
	-- Every draw and pass of his, set against the total he turned out to hold: how far from
	-- the target this kind of opponent still draws. Kept apart for the BOT and for people, in
	-- TwentyOne/opponents.json; the engine leans on it more as the counts grow.
	local LEARN_FILE = FOLDER .. "/opponents.json"
	local Learned = { bot = { draw = {}, pass = {} }, human = { draw = {}, pass = {} } }
	pcall(function()
		if isfile(LEARN_FILE) then
			local saved = game:GetService("HttpService"):JSONDecode(readfile(LEARN_FILE))
			for kind, tables in pairs(Learned) do
				for action, counts in pairs(tables) do
					for margin, count in pairs(type(saved[kind]) == "table" and type(saved[kind][action]) == "table" and saved[kind][action] or {}) do
						if tonumber(margin) and tonumber(count) then
							counts[tonumber(margin)] = tonumber(count)
						end
					end
				end
			end
		end
	end)
	T.learned = Learned
	local function opponentKind()
		return S.opponent == "BOT" and "bot" or "human"
	end
	local function saveLearned()
		pcall(function()
			local out = {}
			for kind, tables in pairs(Learned) do
				out[kind] = {}
				for action, counts in pairs(tables) do
					out[kind][action] = {}
					for margin, count in pairs(counts) do
						out[kind][action][tostring(margin)] = count
					end
				end
			end
			writefile(LEARN_FILE, game:GetService("HttpService"):JSONEncode(out))
		end)
	end
	local function learnedCount(kind)
		local total = 0
		for _, counts in pairs(Learned[kind]) do
			for _, count in pairs(counts) do
				total += count
			end
		end
		return total
	end
	T.learnedCount = learnedCount

	---The cards neither on show nor in my hand right now.
	local function unseenNow()
		local seen = {}
		for index = 1, 2 do
			for _, card in ipairs(S.cards[index] or {}) do
				if type(card[1]) == "number" then
					seen[card[1]] = true
				end
			end
		end
		local list = {}
		for _, card in ipairs(S.deck) do
			if not seen[card] then
				table.insert(list, card)
			end
		end
		return list
	end
	local function holds(index, value)
		for _, card in ipairs(S.cards[index] or {}) do
			if card[1] == value then
				return true
			end
		end
		return false
	end
	---A number card that brought nothing: that number is on the table already, and the only
	---card on the table I cannot see is his face-down one. (2-Card played into his hidden 2:
	---the showdown still called it "one of 5".)
	local function numberCardMissed(number, mine)
		if holds(S.me, number) or holds(S.them, number) or not table.find(S.deck, number) then
			return
		end
		table.insert(S.rules, function(hiddenCard)
			return hiddenCard == number
		end)
		S.version += 1
		log(("· %s %d-Card found nothing: the %d is their face-down card."):format(mine and "Your" or "Their", number, number))
	end
	---A trump of mine or his has just been played: what to look for once the table has answered.
	local function notePlay(index, name)
		if index == S.me then
			-- A trump of mine: he gets another turn even if he had passed.
			S.reopened = true
			S.lastTrumpAt = os.clock()
		end
		local number = tonumber(tostring(name):match("^(%d+)%-Card$"))
		for _, entry in ipairs(S.pending) do
			if entry.index == index and entry.name == name and os.clock() - entry.at < 3 then
				return
			end
		end
		if number then
			table.insert(S.pending, { index = index, name = name, number = number, at = os.clock(), round = S.round })
		elseif name == "Perfect Draw" and index == S.me then
			local _, total = nil, 0
			for _, card in ipairs(S.cards[S.me] or {}) do
				total += type(card[1]) == "number" and card[1] or 0
			end
			table.insert(S.pending, { index = index, name = name, perfect = true, total = total, unseen = unseenNow(), target = S.target, count = #S.cards[S.me], at = os.clock(), round = S.round })
		end
	end
	T.notePlay = notePlay
	---Reads the plays that have had their answer.
	local function settlePlays(force)
		for position = #S.pending, 1, -1 do
			local entry = S.pending[position]
			local age = os.clock() - entry.at
			local done = false
			if entry.round ~= S.round or age > 8 then
				done = true
			elseif entry.number then
				if holds(entry.index, entry.number) then
					done = true
					if entry.index == S.them then
						-- He asked for this card, so it did not take him over.
						local visible, hidden = 0, 0
						for _, card in ipairs(S.cards[S.them] or {}) do
							if type(card[1]) == "number" then
								visible += card[1]
							else
								hidden += 1
							end
						end
						if hidden == 1 then
							for _, card in ipairs(unseenNow()) do
								if visible + card > S.target then
									S.soft[card] = (S.soft[card] or 1) * 0.1
								end
							end
							S.version += 1
						end
					end
				elseif age >= 2.5 or (force and age >= 1) then
					done = true
					numberCardMissed(entry.number, entry.index == S.me)
				end
			elseif entry.perfect then
				local hand = S.cards[S.me] or {}
				if #hand > entry.count then
					done = true
					local drawn = hand[#hand][1]
					if type(drawn) == "number" and entry.total + drawn <= entry.target then
						-- I was given the biggest card in the deck that fits. A bigger one that
						-- fits and is nowhere to be seen is therefore not in the deck: he holds it.
						local total, target, unseen = entry.total, entry.target, entry.unseen
						local rule = function(hiddenCard)
							for _, other in ipairs(unseen) do
								if other ~= hiddenCard and other ~= drawn and other > drawn and total + other <= target then
									return false
								end
							end
							return true
						end
						local narrowed = false
						for _, other in ipairs(unseen) do
							if other ~= drawn and not rule(other) then
								narrowed = true
							end
						end
						if narrowed then
							table.insert(S.rules, rule)
							S.version += 1
							local t = T.snapshot and T.snapshot()
							if t and t.impossible then
								log(("· My Perfect Draw brought the %d, so the bigger cards that fit are not in the deck: their face-down card can only be %s."):format(drawn, table.concat(Engine.possible(t), " or ")))
							end
						end
					end
				elseif age > 2.5 then
					-- Nothing came: Perfect Draw does nothing when no card in the deck fits. So
					-- every unseen card that would have fitted is not in the deck, which means
					-- he holds it. (On 19 the only card that fitted was the 2 and nothing
					-- came. The user: "their face down card is a guaranteed 2".)
					done = true
					local total, target, unseen = entry.total, entry.target, entry.unseen
					local fitting = {}
					for _, other in ipairs(unseen) do
						if total + other <= target then
							table.insert(fitting, other)
						end
					end
					if #fitting > 0 and total <= target then
						table.insert(S.rules, function(hiddenCard)
							for _, other in ipairs(fitting) do
								if other ~= hiddenCard then
									return false
								end
							end
							return true
						end)
						S.pairRules = S.pairRules or {}
						table.insert(S.pairRules, function(a, b)
							for _, other in ipairs(fitting) do
								if other ~= a and other ~= b then
									return false
								end
							end
							return true
						end)
						S.version += 1
						log(("· My Perfect Draw found nothing, so the %s %s not in the deck: their face-down card."):format(table.concat(fitting, " and "), #fitting == 1 and "is" or "are"))
					end
				end
			else
				done = true
			end
			if done then
				table.remove(S.pending, position)
			end
		end
	end

	---The table in the shape the engine wants.
	local function snapshot()
		if not (S.inGame and S.me) then
			return nil
		end
		local mine = values(S.me)
		local theirs, hidden = values(S.them)
		-- Every card seen on the table since his face-down card was dealt: it cannot be that
		-- card, even after it has gone back to the deck. (He took my 11 away with Remove and
		-- the panel then gave his face-down card a 50% chance of being that 11.)
		S.seenSince = S.seenSince or {}
		for _, hand in ipairs(S.cards) do
			for _, card in ipairs(hand) do
				if type(card[1]) == "number" and card[1] <= 11 then
					S.seenSince[card[1]] = true
				end
			end
		end
		if #mine == 0 then
			return nil
		end
		Engine.learned = Config.T21Learn and Learned[opponentKind()] or nil
		local t = {
			cards = S.deck, target = S.target, baseTarget = S.baseTarget,
			mine = mine, theirs = theirs, hidden = hidden, theirPassed = S.theirPassed,
			myBet = S.bets[S.me], theirBet = S.bets[S.them],
			myDistance = S.distances[S.me], theirDistance = S.distances[S.them],
			trumps = S.trumps, tableTheirs = S.onTable[S.them],
			pairRules = S.pairRules,
			sharedBet = S.sharedBet or (S.sharedBet == nil and S.bets[1] == S.bets[2] and S.distances[1] ~= S.distances[2] and S.distances[1] + S.distances[2] == 14) or false,
			-- Against the bot the aim is cash; against a person it is the win (see the raise rule).
			forWin = S.opponent ~= "BOT" and S.opponent ~= "?",
			blessed = (table.find(S.onTable[1], "Bless") or table.find(S.onTable[2], "Bless")) and true or false,
		}
		-- Cards his face-down one cannot be, from what he has done this round.
		if hidden == 1 and (#S.rules > 0 or next(S.seenSince)) then
			local impossible = {}
			for _, card in ipairs(Engine.candidates(t)) do
				if S.seenSince[card] then
					impossible[card] = true
				end
				for _, rule in ipairs(S.rules) do
					if not rule(card) then
						impossible[card] = true
					end
				end
			end
			t.impossible = impossible
		end
		if hidden >= 1 then
			t.moves, t.soft = S.theirMoves, S.soft
		end
		t.reopened = S.reopened == true
		t.theirTrumps = S.theirTrumps
		return t
	end
	T.snapshot = snapshot

	local function handText(index)
		local parts, total, hidden = {}, 0, 0
		for _, card in ipairs(S.cards[index] or {}) do
			if type(card[1]) == "number" then
				total += card[1]
				table.insert(parts, card[2] and ("[" .. card[1] .. "]") or tostring(card[1]))
			else
				hidden += 1
				table.insert(parts, "[?]")
			end
		end
		return table.concat(parts, " "), total, hidden
	end

	local function percent(x)
		return ("%d%%"):format(math.floor(x * 100 + 0.5))
	end
	---What the chances leave out: his trump cards, while he still gets a turn.
	local function caveat(base)
		if not base or base.final then
			return ""
		end
		if S.theirTrumps == nil then
			return " By the cards alone: any trump card they hold could change it."
		elseif S.theirTrumps <= 0 then
			return ""
		end
		return (" By the cards alone: they hold %d trump card%s that could change it."):format(S.theirTrumps, S.theirTrumps == 1 and "" or "s")
	end
	local function chances(rated)
		if not rated then
			return "not possible"
		end
		return ("win %s, tie %s, lose %s"):format(percent(rated.win), percent(rated.draw), percent(rated.lose))
	end

	-- ── What the server sends ──────────────────────────────────────────────────────────────
	local function on(name, fn)
		local remote = Events:FindFirstChild(name)
		if remote and remote:IsA("RemoteEvent") then
			table.insert(T.connections, remote.OnClientEvent:Connect(function(...)
				local ok, err = pcall(fn, ...)
				if not ok then
					T.errors[name] = tostring(err)
				end
			end))
		end
	end

	on("LoadRoom", function(settings)
		if type(settings) ~= "table" then
			return
		end
		S.cards, S.bets, S.onTable, S.trumps = { {}, {} }, { 1, 1 }, { {}, {} }, {}
		S.round, S.theirPassed, S.turn = 0, nil, nil
		S.rules, S.perfect = {}, nil
		S.seenSince = {}
		S.pairRules = {}
		S.theirLast, S.theirMoves, S.pending, S.theirTrumps = nil, {}, {}, 0
		S.soft, S.myLast, S.theirReturn = {}, nil, nil
		if applySettings(settings) then
			S.inGame = true
			T.gone = -300
			T.session.matches += 1
			-- What the match pays is worked out on the server: keep the cash before and after
			-- with the room's settings, so the pay can be compared across settings.
			local match = { at = os.clock(), rounds = T.session.rounds, lives = S.distances[1], timer = tonumber(settings.Timer), mode = tostring(settings.Gamemode or "?"), bet = tostring(settings.BetType or settings.Bet or "?"), judge = tostring(settings.Judge or "?"), opponent = S.opponent, startedAt = os.time(), lines = {}, won = T.session.won, lost = T.session.lost, drawn = T.session.drawn }
			-- (A match still open here never got its ending: file it as it stands.)
			fileMatch(T.current, nil, nil)
			S.match = match
			T.current = match
			task.spawn(function()
				local ok, info = pcall(function()
					return Events.GetCash:InvokeServer()
				end)
				if ok and type(info) == "table" then
					match.cash = tonumber(info.Cash)
				end
			end)
			log(("── Match against %s. First to run the other out of %d. Target %d, deck %d to %d."):format(S.opponent, S.distances[1], S.target, S.deck[1], S.deck[#S.deck]))
		end
		S.version += 1
	end)
	on("ClearTable", function()
		S.cards = { {}, {} }
		S.theirPassed, S.turn = nil, nil
		S.target = S.baseTarget
		S.onTable = { {}, {} }
		S.rules, S.perfect = {}, nil
		S.seenSince = {}
		S.pairRules = {}
		S.theirLast, S.theirMoves, S.pending = nil, {}, {}
		S.soft, S.myLast, S.theirReturn = {}, nil, nil
		S.shown = false
		S.version += 1
	end)
	on("AddCards", function(mine, all)
		if not S.me then
			if not syncFromGame() then
				return
			end
		end
		S.inGame = true
		local before = { #S.cards[1], #S.cards[2] }
		local beforeTotal = { select(2, handText(1)), select(2, handText(2)) }
		local was = { S.cards[1], S.cards[2] }
		if type(all) == "table" then
			S.cards[S.them] = plainCards(all[S.them])
		end
		S.cards[S.me] = plainCards(mine)
		for _, index in ipairs({ S.me, S.them }) do
			local who = index == S.me and "You" or S.opponent
			local now = S.cards[index]
			local text, total, hidden = handText(index)
			local totalText = hidden > 0 and (total .. " + ?") or tostring(total)
			if #now > before[index] then
				local card = now[#now]
				if index == S.them and S.perfect and type(card[1]) == "number" then
					-- A Perfect Draw gives him the biggest card in the deck that still fits. So his
					-- face-down card is one for which this card fits and no bigger one left would.
					local drawn, shown, target, mineNow = card[1], beforeTotal[index], S.target, {}
					for _, own in ipairs(S.cards[S.me]) do
						mineNow[own[1]] = true
					end
					local onShow = {}
					for _, other in ipairs(now) do
						if type(other[1]) == "number" then
							onShow[other[1]] = true
						end
					end
					local deck = table.clone(S.deck)
					-- The same with two face-down cards (his own and a Hush card), on their sum.
					-- (7 shown, two face-down, target 27, Perfect Draw gave a 2: only 8 + 10
					-- fits, so he was on 27. The script had no rule for two cards and still
					-- said pass on my 26. The user: "most likely they had 27/27 already".)
					S.pairRules = S.pairRules or {}
					table.insert(S.pairRules, function(a, b)
						local both = a + b
						if shown + both + drawn > target then
							return false
						end
						for _, other in ipairs(deck) do
							if other ~= a and other ~= b and other ~= drawn and not mineNow[other] and not onShow[other] then
								if other > drawn and shown + both + other <= target then
									return false
								end
							end
						end
						return true
					end)
					table.insert(S.rules, function(hiddenCard)
						local fits = shown + hiddenCard + drawn <= target
						local anyFits = fits
						for _, other in ipairs(deck) do
							if other ~= hiddenCard and not mineNow[other] and not onShow[other] then
								if shown + hiddenCard + other <= target then
									anyFits = true
									if other > drawn then
										return false
									end
								end
							end
						end
						-- (When no card fits, Perfect Draw does nothing; he drew, so it fitted.)
						return fits
					end)
					-- And it is never played on a hand already on the target or over it: those
					-- face-down cards are out. (18 shown, target 24, Perfect Draw gave a 1: the
					-- rule above left 5, 6 or 9; with a 6 he was on 24 already, with a 9 over
					-- it. First made "very unlikely"; the user: "It's not very unlikely. It's
					-- impossible." If every card ends up ruled out the engine falls back to
					-- all of them.)
					table.insert(S.rules, function(hiddenCard)
						return shown + hiddenCard < target
					end)
					S.perfect = nil
					local t = snapshot()
					if t and t.impossible then
						local left = Engine.possible(t)
						local odds = Engine.hiddenOdds(t)
						table.sort(odds, function(x, y)
							return x.chance > y.chance
						end)
						if odds[1] and odds[1].chance >= 0.85 and #left > 1 then
							log(("· That Perfect Draw gives it away: the face-down card is almost surely the %d."):format(odds[1].card))
						else
							log(("· That Perfect Draw gives it away: the face-down card can only be %s."):format(table.concat(left, " or ")))
						end
					end
				end
				local dealt = #now <= 2 and S.turn == nil
				if #now == 1 and S.turn == nil then
					if index == S.me then
						S.round += 1
						S.rules, S.perfect, S.shown = {}, nil, false
						S.seenSince = {}
						S.pairRules = {}
						S.theirLast, S.theirMoves, S.pending = nil, {}, {}
						S.soft, S.myLast, S.theirReturn = {}, nil, nil
						S.reopened = false
						log(("Round %d. Your face-down card is %s. Bets: you %d, %s %d. Lives: you %d, %s %d."):format(math.max(S.round, 1), tostring(card[1]), S.bets[S.me], S.opponent, S.bets[S.them], S.distances[S.me], S.opponent, S.distances[S.them]))
					end
				else
					log(("%s %s %s  →  %s  (%s)"):format(who, dealt and (index == S.me and "are dealt" or "is dealt") or (index == S.me and "draw" or "draws"), type(card[1]) == "number" and tostring(card[1]) or "a face-down card", text, totalText))
				end
			elseif #now < before[index] then
				log(("%s lost a card  →  %s  (%s)"):format(who == "You" and "You" or who, text, totalText))
				if index == S.them and S.theirReturn and os.clock() - S.theirReturn < 4 and hidden == 1 then
					-- He put his last card back: it had taken him over, and without it he is not.
					-- (He drew a 9 on a shown 17, returned it and passed; the script gave my 18
					-- an 84% chance against what could only be 20.)
					-- 171 logged matches: the BOT returned a card 51 times, 49 of them from over
					-- the target, so the hand he gave up was over it too.
					local before = S.theirReturnFrom
					for _, card in ipairs(unseenNow()) do
						if total + card > S.target then
							S.soft[card] = (S.soft[card] or 1) * 0.15
						elseif before and before > total and before + card <= S.target then
							S.soft[card] = (S.soft[card] or 1) * 0.1
						end
					end
				end
				S.theirReturn = nil
			elseif #now == before[index] and #now > 0 then
				local last, old = now[#now], was[index][#now]
				if old and last[1] ~= old[1] then
					log(("%s last card is now %s  →  %s  (%s)"):format(who == "You" and "Your" or (who .. "'s"), tostring(last[1]), text, totalText))
				end
			end
		end
		S.version += 1
	end)
	on("EnvChange", function(who)
		if typeof(who) ~= "Instance" then
			if who == "Timer" then
				log("The turn timer ran out.")
			end
			return
		end
		local previous = S.turn
		S.turn = who
		local theirCount = #S.cards[S.them or 2]
		local myCount = #S.cards[S.me or 1]
		if who == localPlayer then
			if previous and previous ~= localPlayer then
				-- His move by its sound when it was heard (a number card and then a pass used
				-- to count as a draw, because his hand had grown); the card count otherwise.
				if S.theirLast then
					S.theirPassed = S.theirLast == "pass"
				else
					S.theirPassed = theirCount <= S.theirCountAtTurn
				end
				if S.theirPassed then
					log(S.opponent .. " passes.")
				end
			end
			S.myCountAtTurn = myCount
			S.myLast = nil
			S.reopened = false
		else
			-- (By its sound when heard: after a Refresh or a Remove the card count said "pass"
			-- about a draw.)
			if previous == localPlayer and (S.myLast == "pass" or (S.myLast == nil and myCount <= (S.myCountAtTurn or 0))) then
				log("You pass.")
			end
			S.theirCountAtTurn = theirCount
			S.theirLast = nil
		end
		S.version += 1
	end)
	-- Draws and passes are announced by a sound: PlaySound(player, "Draw6" / "Pass4").
	on("PlaySound", function(who, sound)
		-- (The sound comes as the Sound object itself, named Pass4, Draw6 and so on.)
		sound = nameOf(sound)
		local action = sound:match("^Pass") and "pass" or sound:match("^Draw") and "draw" or nil
		if not action then
			return
		end
		if who == localPlayer then
			S.myLast = action
			return
		end
		if not S.me or nameOf(who) ~= S.opponent or S.shown then
			return
		end
		S.theirLast = action
		local _, visible, hidden = handText(S.them)
		if hidden >= 1 then
			-- (chosen: his own draw, not a card a trump card just handed him.)
			table.insert(S.theirMoves, { action = action, visible = visible, target = S.target, hidden = hidden, chosen = os.clock() - (S.lastTrumpAt or 0) > 1.5 })
		end
	end)
	on("AddingTrumpVisual", function(who)
		if S.me and S.theirTrumps and nameOf(who) == S.opponent then
			S.theirTrumps += 1
			S.version += 1
		end
	end)
	on("ShowHiddenCards", function(all)
		if type(all) ~= "table" or not S.me then
			return
		end
		-- What the face-down card turned out to be, against what could be worked out.
		local guess = snapshot()
		local odds = guess and guess.hidden == 1 and Engine.hiddenOdds(guess) or nil
		for index = 1, 2 do
			S.cards[index] = plainCards(all[index])
		end
		S.shown = true
		local mineText, mineTotal = handText(S.me)
		local theirText, theirTotal = handText(S.them)
		local hiddenCard = S.cards[S.them][1] and S.cards[S.them][1][1]
		local note = ""
		if odds and type(hiddenCard) == "number" then
			for _, entry in ipairs(odds) do
				if entry.card == hiddenCard then
					note = (" Their face-down card was %d (one of %d it could have been, rated %s)."):format(hiddenCard, #odds, percent(entry.chance))
				end
			end
		end
		log(("Showdown, target %d. You: %s = %d. %s: %s = %d.%s"):format(S.target, mineText, mineTotal, S.opponent, theirText, theirTotal, note))
		if type(hiddenCard) == "number" and #S.theirMoves > 0 then
			local counts = Learned[opponentKind()]
			-- (Moves made with two cards face down are set against both of them.)
			local bothDown = 0
			for _, card in ipairs(S.cards[S.them]) do
				if card[2] and type(card[1]) == "number" then
					bothDown += card[1]
				end
			end
			for _, move in ipairs(S.theirMoves) do
				local held = (move.hidden or 1) >= 2 and bothDown or hiddenCard
				local margin = math.clamp(move.target - (move.visible + held), 0, 21)
				if move.visible + held <= move.target and not move.trump then
					counts[move.action][margin] = (counts[move.action][margin] or 0) + 1
				end
			end
			S.theirMoves = {}
			saveLearned()
		end
		S.version += 1
	end)
	on("WinOrLoseEffect", function(winner)
		T.session.rounds += 1
		if winner == S.me then
			T.session.won += 1
			countRound("roundsWon")
			log(("You win the round. %s loses %d."):format(S.opponent, S.bets[S.them] or 1))
		elseif winner == S.them then
			T.session.lost += 1
			countRound("roundsLost")
			log(("You lose the round and %d."):format(S.bets[S.me] or 1))
		else
			T.session.drawn += 1
			countRound("roundsTied")
			log("The round is a tie.")
		end
	end)
	on("DistanceChangedVisual", function(distances)
		if type(distances) == "table" then
			S.distances = { tonumber(distances[1]) or S.distances[1], tonumber(distances[2]) or S.distances[2] }
			if S.me then
				log(("Lives: you %d, %s %d."):format(S.distances[S.me], S.opponent, S.distances[S.them]))
			end
			S.version += 1
		end
	end)
	on("ChangeVisualBet", function(bets)
		if type(bets) == "table" then
			local old = S.bets
			S.bets = { tonumber(bets[1]) or 1, tonumber(bets[2]) or 1 }
			-- One bet for both (rooms where the loser's lives go to the winner): a bet card
			-- then moves both numbers, so raising it risks as much as it can win.
			if old[1] ~= S.bets[1] and old[2] ~= S.bets[2] and old[1] == old[2] and S.bets[1] == S.bets[2] and #S.cards[1] > 0 then
				S.sharedBet = true
			elseif S.bets[1] ~= S.bets[2] then
				S.sharedBet = false
			end
			if S.me and #S.cards[S.me] > 0 and (old[1] ~= S.bets[1] or old[2] ~= S.bets[2]) then
				log(("Bets now: you %d, %s %d."):format(S.bets[S.me], S.opponent, S.bets[S.them]))
			end
			S.version += 1
		end
	end)
	on("UpdateWinningScore", function(score)
		if tonumber(score) and tonumber(score) ~= S.target then
			S.target = tonumber(score)
			log(("The target is now %d."):format(S.target))
			S.version += 1
		end
	end)
	on("UpdatePlayerTrumps", function(list)
		if type(list) == "table" then
			-- A card that has left my hand was played (also when you play it yourself).
			if #list == #S.trumps - 1 then
				local left = table.clone(list)
				for _, name in ipairs(S.trumps) do
					local at = table.find(left, name)
					if at then
						table.remove(left, at)
					else
						notePlay(S.me, name)
						log(("· You played \"%s\"."):format(tostring(name)))
					end
				end
			end
			S.trumps = table.clone(list)
			S.version += 1
		end
	end)
	on("PlayedTrumpVisual", function(played)
		if type(played) ~= "table" then
			return
		end
		for index = 1, 2 do
			local names = {}
			for _, entry in ipairs(played[index] or {}) do
				table.insert(names, type(entry) == "table" and entry[1] or entry)
			end
			S.onTable[index] = names
		end
		S.version += 1
	end)
	on("Message", function(text, _, args)
		if type(text) ~= "string" then
			return
		end
		local ok, formatted = pcall(string.format, text, table.unpack(type(args) == "table" and args or {}))
		formatted = ok and formatted or text
		if formatted:find("trump") then
			log("· " .. formatted:sub(1, 1):upper() .. formatted:sub(2) .. ".")
		end
		-- USER: "i just used the three card trump card. it didn't work and said the card isn't
		-- in the deck. that means the other person has the card ... make sure the script knows
		-- that". The game's own notice reads the play at once; without it the missing card
		-- is noticed a moment later.
		if formatted:lower():find("deck") and not text:find("opponent") then
			log("· " .. formatted:sub(1, 1):upper() .. formatted:sub(2) .. ".")
			for position = #S.pending, 1, -1 do
				local entry = S.pending[position]
				if entry.index == S.me and entry.number and entry.round == S.round and not holds(S.me, entry.number) then
					table.remove(S.pending, position)
					numberCardMissed(entry.number, true)
				end
			end
		end
		if text:find("opponent used") and type(args) == "table" then
			S.lastTrumpAt = os.clock()
			if S.theirTrumps then
				S.theirTrumps = math.max(0, S.theirTrumps - 1)
			end
			if args[1] == "Perfect Draw" then
				S.perfect = true
			elseif args[1] == "Refresh" then
				-- A new face-down card: nothing worked out about the old one holds.
				S.rules, S.perfect, S.theirMoves, S.soft = {}, nil, {}, {}
				S.seenSince = {}
				S.pairRules = {}
			elseif args[1] == "Hush" then
				-- A Hush is a draw he chose to make on what he held then.
				local _, visible, hidden = handText(S.them)
				if hidden >= 1 then
					table.insert(S.theirMoves, { action = "draw", visible = visible, target = S.target, hidden = hidden, trump = true })
				end
			elseif args[1] == "Return" then
				S.theirReturn = os.clock()
				S.theirReturnFrom = select(2, handText(S.them))
			else
				-- He picked this target, so his hand fits under it. (He played Go for 17
				-- on a shown 13; the script still gave 42% that he was over 17 and advised
				-- One-up and a pass on my 12.)
				local goal = Engine.GO_FOR[args[1]]
				if goal then
					local _, visible, hidden = handText(S.them)
					if hidden == 1 then
						for _, card in ipairs(unseenNow()) do
							if visible + card > goal then
								S.soft[card] = (S.soft[card] or 1) * 0.05
							end
						end
						S.version += 1
					end
				end
				-- What the BOT's cards give away (171 logged matches, his hand read back at the
				-- showdown). He raises the bet when he is on the target or just under it: 70
				-- of 137 raises on it exactly, 127 within 3, and after a raise my "61% to win"
				-- won 27%. He shields when he is over or has barely started, and plays a
				-- number card to land on the target (24 of 43) or just under it.
				local tell = opponentKind() == "bot" and Engine.BOT_TELL[args[1]]
				local number = tonumber(tostring(args[1]):match("^(%d+)%-Card$"))
				if opponentKind() == "bot" and (tell or number) and goal == nil then
					local _, visible, hidden = handText(S.them)
					local unseen = unseenNow()
					if number then
						if holds(S.them, number) then
							tell = Engine.BOT_TELL.number
						elseif table.find(unseen, number) then
							visible += number
							tell = Engine.BOT_TELL.number
						end
					end
					if hidden == 1 and tell then
						for _, card in ipairs(unseen) do
							if card ~= number then
								local room = S.target - (visible + card)
								local weight = room < 0 and tell.over or tell[room] or (room >= 8 and tell.far) or tell.rest
								S.soft[card] = (S.soft[card] or 1) * weight
							end
						end
						S.version += 1
					end
				end
				notePlay(S.them, args[1])
			end
		end
	end)
	on("WonScreenAndLeave", function(winner)
		local won = winner == localPlayer or winner == S.me
		if won then
			T.session.matchesWon += 1
		end
		log("── The match is over" .. (winner ~= nil and (": " .. (won and "you won." or "you lost.")) or "."))
		S.inGame = false
		local match = S.match
		S.match = nil
		if match then
			task.spawn(function()
				task.wait(2.5)
				local earned
				local ok, info = pcall(function()
					return Events.GetCash:InvokeServer()
				end)
				if match.cash and ok and type(info) == "table" and tonumber(info.Cash) then
					T.cash = tonumber(info.Cash)
					earned = T.cash - match.cash
					local rounds, seconds = T.session.rounds - match.rounds, math.floor(os.clock() - match.at + 0.5)
					log(("· Cash for this match: %+d$ (%s, %s lives, %s s timer, %s, against %s, %d rounds, %d s)."):format(earned, won and "won" or "lost", tostring(match.lives), tostring(match.timer), match.mode, tostring(match.opponent), rounds, seconds))
					pcall(function()
						local path = "TwentyOne/earnings.csv"
						if not isfile(path) then
							writefile(path, "time,result,cash,lives,timer,mode,bet,judge,opponent,rounds,seconds\n")
						end
						if T.join and T.join.earned then
							task.spawn(T.join.earned, { won = won, cash = earned, lives = match.lives, timer = match.timer, judge = match.judge, opponent = tostring(match.opponent), rounds = rounds, seconds = seconds })
						end
						appendfile(path, ("%s,%s,%d,%s,%s,%s,%s,%s,%s,%d,%d\n"):format(os.date("%Y-%m-%d %H:%M:%S"), won and "won" or "lost", earned, tostring(match.lives), tostring(match.timer), match.mode, match.bet, match.judge, tostring(match.opponent), rounds, seconds))
					end)
				end
				fileMatch(match, winner ~= nil and (won and "won" or "lost") or nil, earned)
			end)
		end
	end)
	on("AfterRoundInfo", function(choice)
		log(choice == "NEXT" and "── Both of you chose another game." or "── Back to the menu.")
		-- (A rematch starts in the same room by itself: joining must not cut across it.)
		if choice == "NEXT" and T.join then
			T.join.hold = os.clock() + 25
		end
		if choice ~= "NEXT" then
			S.inGame = false
		end
	end)

	-- ── Advice ─────────────────────────────────────────────────────────────────────────────
	---The best thing to do now: { kind = "trump"|"draw"|"pass", name, text, base, rated }.
	local function think(allowTrumps, yield)
		local t = snapshot()
		if not t then
			return nil
		end
		t.yield = yield
		local rated, base
		if allowTrumps and #S.trumps > 0 then
			rated, base = Engine.rateTrumps(t)
		else
			base = Engine.advise(t)
		end
		local result = { base = base, rated = rated or {}, table = t }
		local top = rated and rated[1]
		if top and top.gain > 0 then
			result.kind, result.name = "trump", top.name
			result.text = ("Play %s: %s."):format(top.name, top.why)
		else
			result.kind = base.move
			result.text = (base.move == "draw" and "DRAW" or "PASS") .. (" (%s)"):format(chances(base.best)) .. caveat(base)
			if base.drawFirst then
				result.text ..= (" Draw first; keep %s for after."):format(table.concat(base.drawFirst, " / "))
			end
		end
		return result
	end
	T.think = think

	---The lines of the on-screen panel.
	local function describe()
		if not (S.inGame and S.me) then
			return "No game on the table."
		end
		local lines = {}
		local mineText, mineTotal = handText(S.me)
		local theirText, theirTotal, theirHidden = handText(S.them)
		table.insert(lines, ("Round %d   target %d"):format(math.max(S.round, 1), S.target))
		table.insert(lines, ("You   %s  = %d    bet %d, lives %d"):format(mineText, mineTotal, S.bets[S.me], S.distances[S.me]))
		table.insert(lines, ("Them  %s  = %d%s    bet %d, lives %d"):format(theirText, theirTotal, theirHidden > 0 and " + ?" or "", S.bets[S.them], S.distances[S.them]))
		local t = snapshot()
		if t and not S.shown then
			if t.hidden == 1 then
				local parts = {}
				for _, entry in ipairs(Engine.hiddenOdds(t)) do
					table.insert(parts, ("%d→%d%s"):format(entry.card, entry.total, entry.total > t.target and "✗" or ""))
				end
				table.insert(lines, "Face-down could be (card→their total): " .. table.concat(parts, "  "))
			end
			local left = Engine.candidates(t)
			local safe = 0
			for _, card in ipairs(left) do
				if mineTotal + card <= t.target then
					safe += 1
				end
			end
			table.insert(lines, ("Not seen yet: %s   (%d of %d keep you at %d or under)"):format(table.concat(left, " "), safe, #left, t.target))
		end
		if #S.trumps > 0 then
			table.insert(lines, "Your trumps: " .. table.concat(S.trumps, ", "))
		end
		if S.theirTrumps then
			table.insert(lines, ("Their trumps in hand: %d"):format(S.theirTrumps))
		end
		for _, index in ipairs({ S.me, S.them }) do
			if #S.onTable[index] > 0 then
				table.insert(lines, (index == S.me and "On the table, yours: " or "On the table, theirs: ") .. table.concat(S.onTable[index], ", "))
			end
		end
		return table.concat(lines, "\n")
	end
	T.describe = describe

	-- ── My turn ────────────────────────────────────────────────────────────────────────────
	local wrapper, afterWrapper

	local function useTrump(name)
		notePlay(S.me, name)
		local index = table.find(S.trumps, name)
		if index then
			table.remove(S.trumps, index)
		end
		local game_ = holder()
		local ok = false
		if game_ and type(game_.UseTrump) == "function" then
			pcall(setthreadidentity, 2)
			ok = pcall(game_.UseTrump, game_, name)
			pcall(setthreadidentity, 8)
		end
		if not ok then
			Events.UseTrump:FireServer(name)
		end
	end

	---Plays the turn: trump cards first while one is worth it, then draw or pass.
	---The turn can be asked for before his last card has arrived (after his timer ran out the
	---two came in the same instant, and a One-up, an Exchange and several draws were decided
	---on the table as it was a card earlier). Waits until the turn is marked mine, his drawn
	---card is in, and nothing has changed for half a second.
	local function settle()
		local waited, quiet, version = 0, 0, S.version
		while waited < 3 do
			local step = task.wait(0.1)
			waited += step
			if S.version ~= version then
				version, quiet = S.version, 0
			else
				quiet += step
			end
			local cardDue = S.theirLast == "draw" and #S.cards[S.them or 2] <= (S.theirCountAtTurn or 0)
			if S.turn == localPlayer and not cardDue and quiet >= 0.5 then
				break
			end
		end
	end
	local function autoTurn()
		settle()
		local started = os.clock()
		local budget = math.max(8, S.timer - 8)
		local function yield()
			task.wait()
		end
		local pause = math.clamp(Config.T21Delay, 0, 10)
		local played = 0
		while T.alive and Config.T21Auto do
			local hurried = os.clock() - started > budget * 0.6
			local version = S.version
			local plan = think(Config.T21Trumps and played < 4 and not hurried, yield)
			if not plan then
				return "P"
			end
			-- The table moved while it was being thought about: think again.
			local again = 0
			while S.version ~= version and again < 3 and not hurried do
				again += 1
				version = S.version
				plan = think(Config.T21Trumps and played < 4, yield) or plan
			end
			T.advice = plan
			if plan.kind == "trump" then
				local base = plan.base
				log(("▶ You play %s: %s. (Otherwise: %s, %s.)"):format(plan.name, plan.rated[1].why, base.move, chances(base.best)))
				task.wait(math.min(pause, 2))
				local version = S.version
				useTrump(plan.name)
				played += 1
				-- The table changes when the server has carried it out.
				local waited = 0
				while waited < 3 and S.version == version do
					waited += task.wait(0.1)
				end
				task.wait(1.2)
				-- (A number card that found nothing is read now, before the next thought.)
				settlePlays(true)
			else
				local base = plan.base
				local other = base.move == "draw" and base.pass or base.draw
				log(("▶ You %s. %s. %s: %s.%s"):format(base.move == "draw" and "draw" or "pass", chances(base.best):sub(1, 1):upper() .. chances(base.best):sub(2), base.move == "draw" and "Passing" or "Drawing", chances(other), caveat(base)))
				local left = pause - (os.clock() - started)
				if left > 0 and not hurried then
					task.wait(left)
				end
				return base.move == "draw" and "D" or "P"
			end
		end
		return nil
	end

	local function callOriginal(fn, ...)
		pcall(setthreadidentity, 2)
		return fn(...)
	end

	wrapper = function(...)
		T.myTurn = true
		T.turnStarted = os.clock()
		local answer
		if Config.T21Auto then
			local ok, result = pcall(autoTurn)
			if ok then
				answer = result
			else
				T.errors.turn = tostring(result)
				log("The auto player hit an error: " .. tostring(result))
			end
		end
		if not answer then
			-- Yours to play: the game's own prompt, with the advice on the panel.
			local plan = nil
			pcall(function()
				plan = think(Config.T21Trumps, nil)
			end)
			T.advice = plan
			if plan then
				log("Your move. Suggested: " .. plan.text)
			end
			if T.original then
				local ok, result = pcall(callOriginal, T.original, ...)
				pcall(setthreadidentity, 8)
				answer = ok and result or "P"
			else
				answer = "P"
			end
			-- (Against the advice as it stands now: after a trump card of yours the first
			-- suggestion is out of date. A Remove that left you 20 against 11 was followed by
			-- "the suggestion was to draw", which was the advice from before the Remove.)
			local latest = T.advice or plan
			if latest and latest.kind ~= "trump" and (answer == "D" or answer == "P") then
				local suggested = latest.base.move == "draw" and "D" or "P"
				if answer ~= suggested then
					log(("You chose to %s; the suggestion was to %s."):format(answer == "D" and "draw" or "pass", latest.base.move))
				end
			end
		end
		T.myTurn = false
		T.advice = nil
		return answer
	end

	-- The answer has to come out of the game's own "another game?" screen: a double left click
	-- is yes, a double right click is no. Returning the answer straight to the server (until
	-- t21-36) left that screen up for good, black. Calling the screen's handler functions
	-- found in memory (t21-37, t21-38) also called the handlers of matches long over: the
	-- game froze and put the prompt up dozens of times. So the clicks are now sent as real
	-- mouse input, which only the screen that is up can hear.
	local function clickTwice(button)
		local sent = pcall(function()
			local input = game:GetService("VirtualInputManager")
			local camera = workspace.CurrentCamera
			local size = camera and camera.ViewportSize or Vector2.new(1280, 720)
			local x, y = math.floor(size.X / 2), math.floor(size.Y * 0.62)
			for _ = 1, 2 do
				input:SendMouseButtonEvent(x, y, button, true, game, 0)
				task.wait(0.03)
				input:SendMouseButtonEvent(x, y, button, false, game, 0)
				task.wait(0.07)
			end
		end)
		return sent
	end
	afterWrapper = function(...)
		local choice = Config.T21After
		if not T.originalAfter then
			return (choice == "Next") and "NEXT" or "MENU"
		end
		if choice == "Next" or choice == "Menu" then
			task.spawn(function()
				local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
				local started, tries = os.clock(), 0
				while T.alive and os.clock() - started < 24 and tries < 3 do
					task.wait(0.5)
					local screen = gui and gui:FindFirstChild("Revenge")
					local title = screen and screen:FindFirstChild("Title")
					local tip = screen and screen:FindFirstChild("Tip")
					-- (The question is up, and still open, while its tip line shows.)
					if title and tip and tip.Visible and os.clock() - started > 1.5 then
						tries += 1
						clickTwice(choice == "Next" and 0 or 1)
						task.wait(1)
						if not tip.Parent or not tip.Visible then
							log(choice == "Next" and "▶ Asked for another game." or "▶ Chose the menu.")
							return
						end
					elseif screen and tip and not tip.Visible then
						return
					end
				end
				log("· The game's own screen did not take the answer: it will choose the menu by itself after 30 s.")
			end)
		end
		return callOriginal(T.originalAfter, ...)
	end

	---The game sets its turn callbacks anew for every match: keep ours in front of them.
	local function hook()
		local ok, current = pcall(getcallbackvalue, Events.AskPlayer, "OnClientInvoke")
		-- The game clears its callback when the room is torn down.
		if ok and current == nil then
			T.gone = (T.gone or 0) + 1
			if S.inGame and T.gone > 30 then
				S.inGame = false
				S.version += 1
				log("── Left the table.")
			end
		else
			T.gone = 0
		end
		if ok and current and current ~= wrapper then
			T.original = current
			Events.AskPlayer.OnClientInvoke = wrapper
			if not S.inGame then
				syncFromGame()
			end
		end
		local okAfter, currentAfter = pcall(getcallbackvalue, Events.AskPlayerAfterRound, "OnClientInvoke")
		if okAfter and currentAfter and currentAfter ~= afterWrapper then
			T.originalAfter = currentAfter
			Events.AskPlayerAfterRound.OnClientInvoke = afterWrapper
		end
	end
	local function unhook()
		pcall(function()
			if getcallbackvalue(Events.AskPlayer, "OnClientInvoke") == wrapper then
				Events.AskPlayer.OnClientInvoke = T.original
			end
		end)
		pcall(function()
			if getcallbackvalue(Events.AskPlayerAfterRound, "OnClientInvoke") == afterWrapper then
				Events.AskPlayerAfterRound.OnClientInvoke = T.originalAfter
			end
		end)
	end
	table.insert(T.connections, { Disconnect = unhook })
	T.canHook = type(getcallbackvalue) == "function"
	pcall(syncFromGame)
	supervise("hook", function()
		while T.alive do
			if T.canHook then
				hook()
			end
			task.wait(0.1)
		end
	end)

	-- Advice while it is your turn and you are playing it yourself: kept fresh as the table changes.
	supervise("advice", function()
		local seen = -1
		while T.alive do
			if T.myTurn and not Config.T21Auto and S.version ~= seen then
				seen = S.version
				task.wait(0.4)
				T.advice = think(Config.T21Trumps, function()
					task.wait()
				end)
			end
			-- Without a way to read the game's callback the turn is told from the game's own flag.
			if not T.canHook then
				local game_ = holder()
				local turn = game_ and game_.PlayerTurn == true
				if turn and not T.myTurn then
					seen = -1
				end
				T.myTurn = turn
			end
			task.wait(0.2)
		end
	end)

	supervise("plays", function()
		while T.alive do
			if #S.pending > 0 then
				settlePlays(false)
			end
			task.wait(0.3)
		end
	end)

	supervise("status", function()
		while T.alive do
			if not S.inGame then
				T.status = "Waiting for a game"
				T.detail = "Start or join a room; it picks the game up by itself."
			elseif T.myTurn then
				T.status = Config.T21Auto and "Playing your turn" or "Your turn"
				T.detail = T.advice and T.advice.text or "Thinking"
			else
				T.status = ("Round %d against %s"):format(math.max(S.round, 1), S.opponent)
				T.detail = S.turn == localPlayer and "Your turn" or (S.opponent .. " to move")
			end
			task.wait(0.25)
		end
	end)

	-- ── The lobby: joining games ──────────────────────────────────────────────────────────
	-- Three ways in, the same ones the menu offers: someone's open room, a room of my own
	-- started against the BOT, and the ranked queue. Everything goes through the game's own
	-- remotes and its own menu object, so the screens follow as if the buttons were pressed.
	do
		local Join = { status = "Off", skip = {}, tried = 0, joined = 0 }
		T.join = Join
		---The game's menu object (made anew each time the menu comes back), or nil in a game.
		local function menu()
			local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
			gui = gui and gui:FindFirstChild("NewMenuGui")
			if not gui then
				Join.holder = nil
				return nil
			end
			local holder = Join.holder
			if holder and rawget(holder, "MenuGui") == gui then
				return holder
			end
			Join.holder = nil
			if os.clock() - (Join.scanned or 0) < 1.5 then
				return nil
			end
			Join.scanned = os.clock()
			for _, value in ipairs(getgc(true)) do
				if type(value) == "table" and rawget(value, "MenuGui") == gui and rawget(value, "EnterPageLobby") and rawget(value, "EventsFolder") then
					Join.holder = value
					Join.room, Join.starting, Join.mine = nil, nil, nil
					return value
				end
			end
			return nil
		end
		---Runs one of the game's own functions the way its scripts would.
		local function asGame(fn, ...)
			local identity = getthreadidentity and getthreadidentity() or 8
			pcall(setthreadidentity, 2)
			local results = table.pack(pcall(fn, ...))
			pcall(setthreadidentity, identity)
			return table.unpack(results, 1, results.n)
		end
		local function ready(holder)
			local loading = holder.MenuGui:FindFirstChild("Loading")
			return not (loading and loading.Visible)
		end
		for name, handler in pairs({
			UpdateRoom = function(room)
				if type(room) == "table" then
					Join.room = room
				end
			end,
			LeaveFromParty = function()
				Join.room, Join.mine, Join.starting = nil, nil, nil
			end,
			GameStarting = function()
				Join.starting = os.clock()
			end,
		}) do
			local remote = Events:FindFirstChild(name)
			if remote and remote:IsA("RemoteEvent") then
				table.insert(T.connections, remote.OnClientEvent:Connect(handler))
			end
		end
		local function leaveRoom()
			pcall(function()
				Events.LeaveFromParty:FireServer()
			end)
			Join.room, Join.mine, Join.starting = nil, nil, nil
		end
		local function stopRanked(holder)
			local ranked = holder and rawget(holder, "RANKED_MENUHolder")
			if ranked and ranked.Searching then
				ranked.Searching = false
				pcall(function()
					Events.RemovePlayerFromRanked:FireServer()
				end)
				asGame(holder.FindOpponentVisual, false)
				asGame(ranked.CancelTimeout, ranked)
			end
		end
		---Someone's open room: the first one with a free seat. True when I am sitting in it.
		local function joinPlayers(holder)
			if Join.room then
				local waited = os.clock() - (Join.joinedAt or os.clock())
				local limit = math.max(Config.T21JoinWait or 45, 10)
				if Config.T21JoinLeave and not Join.starting and waited > limit then
					local host = Join.host or "?"
					Join.skip[host] = os.clock() + 120
					log(("▶ %s did not start in %d s: left the room."):format(host, limit))
					leaveRoom()
					return
				end
				Join.status = Join.starting and "The game is starting" or ("In %s's room, waiting for the start (%d s)"):format(Join.host or "?", waited)
				return
			end
			local ok, rooms = pcall(function()
				return Events.GetRoomsList:InvokeServer()
			end)
			if not ok or type(rooms) ~= "table" then
				Join.status = "The room list did not come"
				return
			end
			local open = 0
			for id, room in pairs(rooms) do
				local settings = type(room) == "table" and room.Settings
				local host = type(room) == "table" and room.P1
				if type(settings) == "table" and host and host ~= localPlayer and room.P2 == nil then
					local invited = settings.Status ~= "OPEN" and settings.Invited == localPlayer.Name
					if settings.Status == "OPEN" or invited then
						open += 1
						local name = tostring(host.Name)
						if (Join.skip[name] or 0) < os.clock() then
							Join.tried += 1
							local fine, answer = pcall(function()
								return Events.AttemptToJoinParty:InvokeServer(id)
							end)
							if fine and answer == true then
								Join.joined += 1
								Join.room, Join.host, Join.joinedAt, Join.mine, Join.starting = room, name, os.clock(), false, nil
								asGame(function()
									holder.EnterPageLobby:Fire()
								end)
								log(("▶ Joined %s's room."):format(name))
								return
							end
							Join.skip[name] = os.clock() + 5
						end
					end
				end
			end
			Join.status = open > 0 and ("%d open room%s, none let me in yet"):format(open, open == 1 and "" or "s") or "Watching for a room"
		end
		---A room of my own, started with nobody in it: the game seats the BOT.
		local function joinBot(holder)
			if Join.starting then
				Join.status = "The game is starting"
				return
			end
			if not Join.room or not Join.mine then
				if Join.room then
					leaveRoom()
					task.wait(0.5)
				end
				local source = rawget(holder, "GameSettingsMenuHolder")
				source = source and source.LobbySettings
				if type(source) ~= "table" then
					Join.status = "The room settings are not there yet"
					return
				end
				local settings = {}
				for key, value in pairs(source) do
					settings[key] = type(value) == "table" and table.clone(value) or value
				end
				-- The room for the BOT: lives and timer from the Join page. Neither changes
				-- the gamemode (only the trump settings turn a room into CUSTOM, which pays
				-- a fifth).
				settings.Distance = tonumber(Config.T21BotLives) or settings.Distance
				settings.Timer = tonumber(Config.T21BotTimer) or settings.Timer
				if Config.T21BotJudge == "SAW" or Config.T21BotJudge == "ELECTRICITY" then
					settings.Judge = Config.T21BotJudge
				end
				-- (The menu only fills the trump list once its settings page has been opened.)
				if type(settings.Trumps) ~= "table" or #settings.Trumps == 0 then
					settings.Trumps = {}
					pcall(function()
						local identity = getthreadidentity and getthreadidentity() or 8
						pcall(setthreadidentity, 2)
						local data = require(RS.Modules.Trumps)
						pcall(setthreadidentity, identity)
						for name, info in pairs(data.Trumps) do
							if type(info) == "table" and type(info.GAMEMODES) == "table" and table.find(info.GAMEMODES, settings.Preset or "STANDARD") then
								table.insert(settings.Trumps, name)
							end
						end
					end)
				end
				local ok, room = pcall(function()
					return Events.CreateRoom:InvokeServer(settings)
				end)
				if not ok or not room then
					Join.status = "The room could not be made"
					task.wait(2)
					return
				end
				Join.room, Join.mine, Join.joinedAt, Join.host = room, true, os.clock(), localPlayer.Name
				asGame(function()
					holder.EnterPageLobby:Fire(room)
				end)
				task.wait(0.4)
			end
			-- (Someone may have walked into the open room before the start: play him then.)
			Join.status = "Starting against the BOT"
			pcall(function()
				Events.StartGame:InvokeServer()
			end)
			log("▶ Started a game against the BOT.")
			task.wait(3)
		end
		---The ranked queue, through the same steps as the game's FIND OPPONENT button.
		local function joinRanked(holder)
			local ranked = rawget(holder, "RANKED_MENUHolder")
			local page = holder.MenuGui.Pages:FindFirstChild("RANKED_MENU")
			if not ranked or not page then
				Join.status = "The ranked page is not there yet"
				return
			end
			if Join.room then
				leaveRoom()
				return
			end
			if ranked.Found then
				Join.status = "Opponent found"
				return
			end
			if ranked.Searching then
				Join.status = ("In the ranked queue (%d s)"):format(os.time() - (ranked.SearchTimeStart or os.time()))
				return
			end
			if os.clock() - (Join.queuedAt or 0) < 3 then
				return
			end
			if not page.Visible then
				asGame(holder.ClassicTransition, holder, page)
				asGame(function()
					holder.ChangeCameraEvent:Fire("Ranked")
				end)
				task.wait(1.2)
			end
			Join.queuedAt = os.clock()
			ranked.Searching = true
			ranked.SearchTimeStart = os.time()
			Events.AddPlayerToRanked:FireServer()
			asGame(holder.FindOpponentVisual, true)
			asGame(ranked.TimeOutBegin, ranked)
			log("▶ Joined the ranked queue.")
		end
		-- The pay test: one room after another against the BOT, each played until it is won
		-- (three tries at most), with what it paid. Kept in a file so it carries on after
		-- a reload.
		do
			local http = game:GetService("HttpService")
			local FILE = "TwentyOne/paytest.json"
			local KEYS = { "T21AutoJoin", "T21JoinMode", "T21BotLives", "T21BotTimer", "T21BotJudge", "T21After", "T21Auto" }
			local Test = { active = false, index = 0, tries = 0, plan = {}, results = {}, saved = {} }
			Join.test = Test
			local function refresh()
				for _, list in ipairs({ BeyRivals.toggleRefreshers, BeyRivals.segmentRefreshers }) do
					for _, fn in pairs(list or {}) do
						pcall(fn)
					end
				end
			end
			local function keep()
				pcall(function()
					writefile(FILE, http:JSONEncode({ active = Test.active, index = Test.index, tries = Test.tries, plan = Test.plan, results = Test.results, saved = Test.saved }))
				end)
			end
			local function apply()
				local room = Test.plan[Test.index]
				if not room then
					return
				end
				Config.T21AutoJoin, Config.T21JoinMode, Config.T21After, Config.T21Auto = true, "Bot", "Menu", true
				Config.T21BotLives, Config.T21BotTimer, Config.T21BotJudge = room.lives, room.timer, room.judge
				refresh()
			end
			function Test.describe()
				if not Test.active then
					return #Test.results > 0 and ("Finished: %d matches recorded."):format(#Test.results) or "Not running."
				end
				local room = Test.plan[Test.index]
				return ("Room %d of %d: %s, %d lives (try %d)."):format(Test.index, #Test.plan, room and room.judge or "?", room and room.lives or 0, Test.tries + 1)
			end
			function Test.stop(finished)
				if not Test.active then
					return
				end
				Test.active = false
				for _, key in ipairs(KEYS) do
					if Test.saved[key] ~= nil then
						Config[key] = Test.saved[key]
					end
				end
				refresh()
				keep()
				log(finished and "── Pay test finished." or "── Pay test stopped.")
				for _, result in ipairs(Test.results) do
					log(("· %s, %d lives, %d s timer: %s %+d$ in %d s (%d rounds), %.0f$ a minute."):format(tostring(result.judge), result.lives or 0, result.timer or 0, result.won and "won" or "lost", result.cash or 0, result.seconds or 0, result.rounds or 0, (result.cash or 0) / math.max(result.seconds or 1, 1) * 60))
				end
			end
			function Test.start(plan)
				if Test.active then
					return
				end
				Test.saved = {}
				for _, key in ipairs(KEYS) do
					Test.saved[key] = Config[key]
				end
				Test.plan, Test.results, Test.index, Test.tries, Test.active = plan, {}, 1, 0, true
				apply()
				keep()
				log(("── Pay test started: %d rooms against the BOT."):format(#plan))
			end
			function Join.earned(record)
				if not Test.active or record.opponent ~= "BOT" then
					return
				end
				table.insert(Test.results, record)
				if record.won or Test.tries >= 2 then
					Test.index += 1
					Test.tries = 0
				else
					Test.tries += 1
				end
				if Test.index > #Test.plan then
					Test.stop(true)
				else
					apply()
					keep()
				end
			end
			pcall(function()
				if isfile(FILE) then
					local saved = http:JSONDecode(readfile(FILE))
					if type(saved) == "table" and type(saved.plan) == "table" then
						Test.plan, Test.results, Test.saved = saved.plan, saved.results or {}, saved.saved or {}
						Test.index, Test.tries, Test.active = tonumber(saved.index) or 1, tonumber(saved.tries) or 0, saved.active == true
						if Test.active then
							apply()
						end
					end
				end
			end)
		end
		supervise("join", function()
			local wasOn, wasMode = false, nil
			while T.alive do
				local on, mode = Config.T21AutoJoin == true, Config.T21JoinMode
				local holder = (not S.inGame) and (Join.hold or 0) < os.clock() and menu() or nil
				if holder and ready(holder) then
					-- Switched off, or to another way in: undo what was under way.
					if wasOn and (not on or mode ~= wasMode) then
						if wasMode == "Ranked" then
							stopRanked(holder)
						elseif Join.room and not Join.starting then
							leaveRoom()
						end
					end
					if on then
						if mode == "Ranked" then
							joinRanked(holder)
						elseif mode == "Bot" then
							joinBot(holder)
						else
							joinPlayers(holder)
						end
					else
						Join.status = "Off"
					end
					wasOn, wasMode = on, mode
				elseif S.inGame then
					Join.status = on and "In a game" or "Off"
					Join.room, Join.starting, Join.mine = nil, nil, nil
				else
					Join.status = on and "Waiting for the menu" or "Off"
				end
				task.wait(on and 0.35 or 1)
			end
		end)
	end

	-- ── The panel on screen ────────────────────────────────────────────────────────────────
	do
		local parent = (gethui and gethui()) or game:GetService("CoreGui")
		local old = parent:FindFirstChild("TwentyOnePanel")
		if old then
			old:Destroy()
		end
		local http = game:GetService("HttpService")
		local PANEL_FILE = "TwentyOne/panel.json"
		local PANEL_LAYOUT = 2
		local GOLD, TEXT, MUTED, WIN, LOSS, LINE = "#F2B33D", "#E9EEF0", "#8DA2AE", "#46C47E", "#E5484D", Color3.fromRGB(47, 71, 87)
		local function hex(colour)
			return Color3.fromHex(colour)
		end
		local function tint(colour, text)
			return ('<font color="%s">%s</font>'):format(colour, text)
		end
		local screen = Instance.new("ScreenGui")
		screen.Name = "TwentyOnePanel"
		screen.ResetOnSpawn = false
		screen.IgnoreGuiInset = true
		screen.DisplayOrder = 40
		screen.Parent = parent
		table.insert(T.connections, { Disconnect = function()
			screen:Destroy()
		end })
		-- Anchored at its bottom right corner, so it grows upward and stays on screen. The
		-- place it was dragged to is kept in a file; a new layout starts in the corner again.
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(1, 1)
		frame.Position = UDim2.new(1, -16, 1, -16)
		do
			local ok, saved = pcall(function()
				return isfile(PANEL_FILE) and http:JSONDecode(readfile(PANEL_FILE)) or nil
			end)
			if ok and type(saved) == "table" and saved.layout == PANEL_LAYOUT and tonumber(saved.x) and tonumber(saved.y) then
				local camera = workspace.CurrentCamera
				local view = camera and camera.ViewportSize or Vector2.new(1920, 1080)
				frame.Position = UDim2.new(1, math.clamp(saved.x, 80 - view.X, 0), 1, math.clamp(saved.y, 80 - view.Y, 0))
			end
		end
		local function savePosition()
			pcall(function()
				if not isfolder("TwentyOne") then
					makefolder("TwentyOne")
				end
				writefile(PANEL_FILE, http:JSONEncode({ layout = PANEL_LAYOUT, x = frame.Position.X.Offset, y = frame.Position.Y.Offset }))
			end)
		end
		frame.Size = UDim2.fromOffset(372, 0)
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.BackgroundColor3 = Color3.fromRGB(16, 21, 28)
		frame.BackgroundTransparency = 0.04
		frame.BorderSizePixel = 0
		frame.Active = true
		frame.Parent = screen
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = LINE
		stroke.Parent = frame
		local padding = Instance.new("UIPadding")
		padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
		padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
		padding.Parent = frame
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = frame
		local order = 0
		local function nextOrder()
			order += 1
			return order
		end
		local function label(size, colour, bold, into)
			local item = Instance.new("TextLabel")
			item.LayoutOrder = nextOrder()
			item.BackgroundTransparency = 1
			item.Size = UDim2.new(1, 0, 0, 0)
			item.AutomaticSize = Enum.AutomaticSize.Y
			item.TextWrapped = true
			item.RichText = true
			item.LineHeight = 1.15
			item.TextXAlignment = Enum.TextXAlignment.Left
			item.TextYAlignment = Enum.TextYAlignment.Top
			item.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
			item.TextSize = size
			item.TextColor3 = hex(colour)
			item.Text = ""
			item.Parent = into or frame
			return item
		end
		local function divider()
			local line = Instance.new("Frame")
			line.LayoutOrder = nextOrder()
			line.Size = UDim2.new(1, 0, 0, 1)
			line.BackgroundColor3 = LINE
			line.BorderSizePixel = 0
			line.Parent = frame
			return line
		end
		---One hand: who, the cards, the total on the right, bet and lives underneath.
		local function handRow()
			local row = Instance.new("Frame")
			row.LayoutOrder = nextOrder()
			row.Size = UDim2.new(1, 0, 0, 40)
			row.BackgroundColor3 = Color3.fromRGB(26, 39, 49)
			row.BorderSizePixel = 0
			row.Parent = frame
			local rowCorner = Instance.new("UICorner")
			rowCorner.CornerRadius = UDim.new(0, 6)
			rowCorner.Parent = row
			local function part(position, size, textSize, colour, bold, align)
				local item = Instance.new("TextLabel")
				item.BackgroundTransparency = 1
				item.Position, item.Size = position, size
				item.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
				item.TextSize = textSize
				item.TextColor3 = hex(colour)
				item.TextXAlignment = align or Enum.TextXAlignment.Left
				item.TextTruncate = Enum.TextTruncate.AtEnd
				item.RichText = true
				item.Text = ""
				item.Parent = row
				return item
			end
			return {
				row = row,
				who = part(UDim2.fromOffset(10, 5), UDim2.new(0, 150, 0, 12), 10, MUTED, true),
				cards = part(UDim2.fromOffset(10, 18), UDim2.new(1, -90, 0, 18), 16, TEXT, true),
				total = part(UDim2.new(1, -80, 0, 2), UDim2.fromOffset(70, 24), 22, TEXT, true, Enum.TextXAlignment.Right),
				stake = part(UDim2.new(1, -150, 0, 25), UDim2.fromOffset(140, 12), 10, MUTED, false, Enum.TextXAlignment.Right),
			}
		end
		local title = label(11, MUTED, true)
		local move = label(24, TEXT, true)
		local odds = label(15, TEXT, true)
		local why = label(12, MUTED)
		local topLine = divider()
		local mine, theirs = handRow(), handRow()
		local facts = label(12, TEXT)
		local bottomLine = divider()
		local history = label(11, MUTED)
		history.LineHeight = 1.25
		local function oddsText(rated)
			if not rated then
				return ""
			end
			return tint(WIN, "WIN " .. percent(rated.win)) .. tint(MUTED, "     TIE " .. percent(rated.draw)) .. tint(LOSS, "     LOSE " .. percent(rated.lose))
		end
		local function plainOdds(rated)
			if not rated then
				return "not possible"
			end
			return ("win %s · tie %s · lose %s"):format(percent(rated.win), percent(rated.draw), percent(rated.lose))
		end
		local function caption(text)
			return tint(MUTED, "<b>" .. text .. "</b>   ")
		end
		---The facts under the hands: what the face-down card could be, the deck, the trumps.
		local function factLines()
			local lines = {}
			local t = snapshot()
			local _, mineTotal = handText(S.me)
			if t and not S.shown then
				-- A face-down card that is known is not in the deck. (The panel listed the 5
				-- under "deck left" while saying their face-down card was the 5 for certain.)
				local known
				if t.hidden == 1 then
					local list = Engine.hiddenOdds(t)
					table.sort(list, function(a, b)
						return a.chance > b.chance
					end)
					if list[1] and list[1].chance >= 0.995 then
						known = list[1].card
					end
					local parts = {}
					for index = 1, math.min(#list, 5) do
						local entry = list[index]
						local text = ("%d %s"):format(entry.card, tint(MUTED, ("(%s)"):format(percent(entry.chance))))
						table.insert(parts, entry.total > t.target and tint(LOSS, tostring(entry.card)) .. " " .. tint(MUTED, ("(%s)"):format(percent(entry.chance))) or text)
					end
					table.insert(lines, caption("FACE-DOWN") .. table.concat(parts, "   ") .. (#list > 5 and tint(MUTED, "   …") or ""))
				end
				local left = {}
				for _, card in ipairs(Engine.candidates(t)) do
					if card ~= known then
						table.insert(left, card)
					end
				end
				local parts, safe = {}, 0
				for _, card in ipairs(left) do
					local fits = mineTotal + card <= t.target
					safe += fits and 1 or 0
					table.insert(parts, fits and tostring(card) or tint(LOSS, tostring(card)))
				end
				table.insert(lines, caption("DECK LEFT") .. table.concat(parts, "  ") .. tint(MUTED, ("     %d of %d safe"):format(safe, #left)))
			end
			if #S.trumps > 0 then
				table.insert(lines, caption("YOUR TRUMPS") .. table.concat(S.trumps, tint(MUTED, " · ")))
			end
			local theirLine = {}
			if S.theirTrumps then
				table.insert(theirLine, ("%d in hand"):format(S.theirTrumps))
			end
			if #S.onTable[S.them] > 0 then
				table.insert(theirLine, "played " .. table.concat(S.onTable[S.them], ", "))
			end
			if #theirLine > 0 then
				table.insert(lines, caption("THEIR TRUMPS") .. table.concat(theirLine, tint(MUTED, " · ")))
			end
			if #S.onTable[S.me] > 0 then
				table.insert(lines, caption("YOU PLAYED") .. table.concat(S.onTable[S.me], ", "))
			end
			return table.concat(lines, "\n")
		end
		-- Dragging.
		do
			local userInput = game:GetService("UserInputService")
			local dragging, origin, startPosition
			table.insert(T.connections, frame.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					dragging, origin, startPosition = true, input.Position, frame.Position
				end
			end))
			table.insert(T.connections, userInput.InputChanged:Connect(function(input)
				if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
					local delta = input.Position - origin
					frame.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
				end
			end))
			table.insert(T.connections, userInput.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
					dragging = false
					savePosition()
				end
			end))
		end
		supervise("panel", function()
			while T.alive do
				screen.Enabled = Config.T21Panel and (S.inGame or not Config.T21PanelOnlyInGame)
				if screen.Enabled then
					local playing = S.inGame and S.me ~= nil
					title.Text = tint(GOLD, "TWENTY ONE") .. (playing and ("     ROUND %d     TARGET %d"):format(math.max(S.round, 1), S.target) or "") .. "     " .. (Config.T21Auto and "AUTO" or "ADVICE")
					local plan = T.advice
					odds.Text, why.Text = "", ""
					move.TextColor3 = hex(TEXT)
					if not S.inGame then
						move.Text = "No game yet"
					elseif T.myTurn and plan then
						local base = plan.base
						local note = caveat(base):gsub("^%s+", "")
						if plan.kind == "trump" then
							move.Text = (Config.T21Auto and "Playing " or "Play ") .. plan.name
							odds.Text = tint(TEXT, plan.rated[1].why:sub(1, 1):upper() .. plan.rated[1].why:sub(2))
							why.Text = ("Without it: %s (%s)"):format(base.move, plainOdds(base.best)) .. (note ~= "" and "\n" .. note or "")
						else
							move.Text = base.move == "draw" and "DRAW" or "PASS"
							odds.Text = oddsText(base.best)
							local other = base.move == "draw" and base.pass or base.draw
							local lines = { ("%s instead: %s"):format(base.move == "draw" and "Pass" or "Draw", plainOdds(other)) }
							-- (A pass while he still has to move is "wait and see", and was read as
							-- giving up the hand: "it told me to play bless and pass?")
							if base.move == "pass" and not base.final then
								table.insert(lines, 1, tint(GOLD, "Wait and see: the round only ends if they pass too. If they draw or play a card, you move again."))
							end
							if base.drawFirst then
								table.insert(lines, 1, tint(GOLD, ("Draw first; keep %s for after."):format(table.concat(base.drawFirst, " / "))))
							end
							if note ~= "" then
								table.insert(lines, note)
							end
							why.Text = table.concat(lines, "\n")
						end
						move.TextColor3 = hex(WIN)
					elseif T.myTurn then
						move.Text = "Thinking…"
					else
						move.Text = S.shown and "Showdown" or (S.opponent .. " to move")
					end
					odds.Visible, why.Visible = odds.Text ~= "", why.Text ~= ""
					mine.row.Visible, theirs.row.Visible, topLine.Visible, facts.Visible = playing, playing, playing, playing
					if playing then
						local mineText, mineTotal = handText(S.me)
						local theirText, theirTotal, theirHidden = handText(S.them)
						mine.who.Text, theirs.who.Text = "YOU", tostring(S.opponent or "THEM"):upper()
						mine.cards.Text, theirs.cards.Text = mineText, theirText
						mine.total.Text = mineTotal > S.target and tint(LOSS, tostring(mineTotal)) or tostring(mineTotal)
						theirs.total.Text = tostring(theirTotal) .. (theirHidden > 0 and tint(MUTED, " + ?") or "")
						mine.stake.Text = ("bet %d · lives %d"):format(S.bets[S.me], S.distances[S.me])
						theirs.stake.Text = ("bet %d · lives %d"):format(S.bets[S.them], S.distances[S.them])
						facts.Text = factLines()
						facts.Visible = facts.Text ~= ""
					end
					local lines = {}
					for index = math.max(1, #T.log - 3), #T.log do
						local line = T.log[index]:sub(10):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
						table.insert(lines, #line > 110 and line:sub(1, 107) .. "…" or line)
					end
					history.Text = table.concat(lines, "\n")
					bottomLine.Visible = #lines > 0
				end
				task.wait(0.2)
			end
		end)
	end

	-- Cash, for the Home page.
	T.cash = nil
	supervise("cash", function()
		while T.alive do
			local ok, info = pcall(function()
				return Events.GetCash:InvokeServer()
			end)
			if ok and type(info) == "table" and tonumber(info.Cash) then
				T.cash = tonumber(info.Cash)
				T.cashStart = T.cashStart or T.cash
			end
			task.wait(30)
		end
	end)
	log("Twenty One " .. BeyRivals.VERSION .. " loaded." .. (S.inGame and " A game is already on the table." or ""))
end)()
