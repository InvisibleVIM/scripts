-- Twenty One simulator: the engine (any build) as player 1, moving first as in the real game,
-- against a model of the opponent in the logs. Usage: luau sim.luau -a <engine> <matches> <seed> [bot]
local args = { ... }
local engineName = args[1] or "new"
local MATCHES = tonumber(args[2]) or 50
local SEED = tonumber(args[3]) or 1
local BOT = args[4] or "g"
local Engine = require("./engines/" .. engineName)
local LEARN = args[5] ~= "nolearn"
if args[5] == "tightlearn" then
	-- What it would have learned from the tighter player alone.
	Engine.learned = { draw = { [2] = 1, [3] = 3, [4] = 7, [5] = 12, [6] = 14, [7] = 20, [8] = 20, [9] = 20, [10] = 20, [11] = 20, [12] = 20, [13] = 20, [14] = 20, [15] = 20 }, pass = { [0] = 20, [1] = 20, [2] = 19, [3] = 17, [4] = 14, [5] = 8, [6] = 6 } }
	LEARN = false
end
if args[6] and Engine.THREAT then
	Engine.THREAT.turns = tonumber(args[6])
end
if args[7] and Engine.THREAT then
	Engine.THREAT.share = tonumber(args[7])
end
for index = 8, #args do
	local key, value = tostring(args[index]):match("^(%w+)=(.+)$")
	Engine.TUNE = Engine.TUNE or {}
	if key == "worlds" and Engine.Roll then
		Engine.Roll.WORLDS = tonumber(value)
	elseif key == "rw" and Engine.Roll then
		Engine.Roll.REPLY_WORLDS = tonumber(value)
	elseif key == "price" and Engine.Roll then
		Engine.Roll.PRICE = tonumber(value)
	elseif key then
		Engine.TUNE[key] = tonumber(value)
	end
end
if LEARN then
	-- What the script had learned by the end of the log (opponents.json, "human").
	Engine.learned = { draw = { [21] = 1, [14] = 3, [15] = 4, [3] = 3, [2] = 1, [5] = 8, [4] = 10, [7] = 9, [6] = 10, [9] = 5, [8] = 8, [16] = 1, [17] = 1, [13] = 7, [12] = 11, [11] = 6, [10] = 7 }, pass = { [1] = 26, [0] = 17, [3] = 13, [2] = 21, [5] = 2, [4] = 9, [7] = 2, [6] = 3, [16] = 1, [17] = 1 } }
end

-- Deterministic random numbers (the same deals for every engine with the same seed).
local rngState = SEED * 7919 + 17
local function rnd()
	rngState = (rngState * 1103515245 + 12345) % 2147483648
	return rngState / 2147483648
end
local function pick(list)
	return list[math.floor(rnd() * #list) + 1]
end

local CARDS = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
-- How often each trump card was handed out in the log (261 cards).
local TRUMP_BAG = {}
for name, count in pairs({ Hush = 25, Shield = 25, ["Perfect Draw"] = 25, Remove = 25, Return = 25, ["One-up"] = 25, ["Shield+"] = 20, ["Two-up"] = 20, Refresh = 20, Bloodshed = 20, Reincarnation = 15, Friendship = 15, ["Go for 17"] = 15, ["Go for 24"] = 15, ["Go for 27"] = 15, Destroy = 10, Exchange = 10, Disservice = 10, Bless = 7, ["2-Card"] = 7, ["3-Card"] = 7, ["4-Card"] = 7, ["5-Card"] = 7, ["6-Card"] = 7, ["7-Card"] = 7 }) do
	for _ = 1, count do
		table.insert(TRUMP_BAG, name)
	end
end
table.sort(TRUMP_BAG)
local UP = { ["One-up"] = 1, ["Two-up"] = 2, Bloodshed = 1 }
local DOWN = { Shield = 1, ["Shield+"] = 2 }
local GOFOR = { ["Go for 17"] = 17, ["Go for 24"] = 24, ["Go for 27"] = 27 }
-- The logged opponent: how often he draws with this much room left to the target (289 moves).
local DRAW_RATE = { [0] = 0, [1] = 0, [2] = 0.06, [3] = 0.22, [4] = 0.5, [5] = 0.73, [6] = 0.83, [7] = 0.75 }

local G -- the round
local stats = { rounds = 0, win = 0, lose = 0, tie = 0, taken = 0, given = 0, matches = 0, matchesWon = 0, bust = 0, hisBust = 0, myTrumps = 0, decisions = 0, time = 0, said = {}, passFirst = 0 }

local function total(p)
	local sum = 0
	for _, card in ipairs(G.hands[p]) do
		sum += card.v
	end
	return sum
end
local function shown(p)
	local sum, down = 0, 0
	for _, card in ipairs(G.hands[p]) do
		if card.down then
			down += 1
		else
			sum += card.v
		end
	end
	return sum, down
end
local function target()
	for p = 1, 2 do
		for _, name in ipairs(G.table[p]) do
			if GOFOR[name] then
				return GOFOR[name]
			end
		end
	end
	return 21
end
local function bet(p)
	local value = G.base
	for _, name in ipairs(G.table[3 - p]) do
		value += UP[name] or 0
	end
	for _, name in ipairs(G.table[p]) do
		value -= DOWN[name] or 0
	end
	return math.max(value, 0)
end
local function inDeck(card)
	return G.deck[card] == true
end
local function deckList()
	local list = {}
	for _, card in ipairs(CARDS) do
		if G.deck[card] then
			table.insert(list, card)
		end
	end
	return list
end
local function give(p, card, down)
	G.deck[card] = nil
	table.insert(G.hands[p], { v = card, down = down or false })
end
local function drawRandom(p, down)
	local list = deckList()
	if #list == 0 then
		return nil
	end
	local card = pick(list)
	give(p, card, down)
	return card
end
local function giveTrump(p)
	if #G.trumps[p] < 9 then
		table.insert(G.trumps[p], pick(TRUMP_BAG))
	end
end

-- ── What player `me` knows about the other (the game layer's book-keeping) ──────────────────
local function newKnowledge()
	return { rules = {}, moves = {}, soft = {}, theirPassed = nil, reopened = false }
end
local function unseenFor(me)
	local seen = {}
	for _, card in ipairs(G.hands[me]) do
		seen[card.v] = true
	end
	for _, card in ipairs(G.hands[3 - me]) do
		if not card.down then
			seen[card.v] = true
		end
	end
	local list = {}
	for _, card in ipairs(CARDS) do
		if not seen[card] then
			table.insert(list, card)
		end
	end
	return list
end
local function holds(p, value, visibleOnly)
	for _, card in ipairs(G.hands[p]) do
		if card.v == value and (not visibleOnly or not card.down) then
			return true
		end
	end
	return false
end

local function snapshot(me)
	local K = G.know[me]
	local them = 3 - me
	local mine = {}
	for _, card in ipairs(G.hands[me]) do
		table.insert(mine, card.v)
	end
	local theirs, hidden = {}, 0
	for _, card in ipairs(G.hands[them]) do
		if card.down then
			hidden += 1
		else
			table.insert(theirs, card.v)
		end
	end
	local blessed = table.find(G.table[1], "Bless") or table.find(G.table[2], "Bless")
	local t = {
		cards = CARDS, target = target(), baseTarget = 21, mine = mine, theirs = theirs, hidden = hidden,
		theirPassed = K.theirPassed, myBet = bet(me), theirBet = bet(them),
		myDistance = G.lives[me], theirDistance = G.lives[them],
		trumps = G.trumps[me], tableTheirs = G.table[them], blessed = blessed and true or false,
		reopened = K.reopened, theirTrumps = #G.trumps[them], round = G.base,
	}
	if hidden == 1 and #K.rules > 0 then
		local impossible = {}
		for _, card in ipairs(Engine.candidates(t)) do
			for _, rule in ipairs(K.rules) do
				if not rule(card) then
					impossible[card] = true
				end
			end
		end
		t.impossible = impossible
	end
	if hidden >= 1 then
		t.moves, t.soft = K.moves, K.soft
	end
	return t
end

-- ── Trump cards ─────────────────────────────────────────────────────────────────────────────
local function playTrump(p, name)
	local o = 3 - p
	local at = table.find(G.trumps[p], name)
	if not at then
		return false
	end
	table.remove(G.trumps[p], at)
	G.passes = 0
	local Kme, Kother = G.know[p], G.know[o] -- Kother: what the other player learns from this
	Kme.reopened = true
	local shownBefore = shown(p)
	local totalBefore = total(p)
	local unseenByOther = unseenFor(o)
	local unseenByMe = unseenFor(p)
	local number = tonumber(name:match("^(%d)%-Card$"))
	if number then
		if inDeck(number) then
			give(p, number)
			local now = shown(p)
			for _, card in ipairs(unseenFor(o)) do
				if now + card > target() then
					Kother.soft[card] = (Kother.soft[card] or 1) * 0.1
				end
			end
		else
			-- Not in the deck: on the table. Each side learns what it can.
			if not holds(p, number) and not holds(o, number, true) then
				table.insert(Kme.rules, function(card)
					return card == number
				end)
			end
			if not holds(o, number) and not holds(p, number, true) then
				table.insert(Kother.rules, function(card)
					return card == number
				end)
			end
		end
	elseif name == "Perfect Draw" then
		local best
		for _, card in ipairs(deckList()) do
			if totalBefore + card <= target() and (not best or card > best) then
				best = card
			end
		end
		if not best then
			local list = deckList()
			best = list[1]
		end
		if best then
			give(p, best)
			local tgt = target()
			-- The other player's reading of it.
			local mineNow, onShow = {}, {}
			for _, card in ipairs(G.hands[o]) do
				mineNow[card.v] = true
			end
			for _, card in ipairs(G.hands[p]) do
				if not card.down then
					onShow[card.v] = true
				end
			end
			local drawn = best
			table.insert(Kother.rules, function(hiddenCard)
				local fits = shownBefore + hiddenCard + drawn <= tgt
				local anyFits = fits
				for _, other in ipairs(CARDS) do
					if other ~= hiddenCard and not mineNow[other] and not onShow[other] then
						if shownBefore + hiddenCard + other <= tgt then
							anyFits = true
							if other > drawn then
								return false
							end
						end
					end
				end
				return fits or not anyFits
			end)
			-- My own reading: bigger cards that fit and are unseen are not in the deck.
			if totalBefore + drawn <= tgt then
				table.insert(Kme.rules, function(hiddenCard)
					for _, other in ipairs(unseenByMe) do
						if other ~= hiddenCard and other ~= drawn and other > drawn and totalBefore + other <= tgt then
							return false
						end
					end
					return true
				end)
			end
		end
	elseif name == "Hush" then
		local s, down = shown(p)
		table.insert(Kother.moves, { action = "draw", visible = s, target = target(), hidden = down, trump = true })
		drawRandom(p, true)
	elseif name == "Refresh" then
		for _, card in ipairs(G.hands[p]) do
			G.deck[card.v] = true
		end
		G.hands[p] = {}
		drawRandom(p, true)
		drawRandom(p, false)
		Kother.rules, Kother.moves, Kother.soft = {}, {}, {}
	elseif name == "Return" then
		if #G.hands[p] >= 2 then
			local card = table.remove(G.hands[p])
			G.deck[card.v] = true
			local now, down = shown(p)
			if down == 1 then
				for _, c in ipairs(unseenFor(o)) do
					if now + c > target() then
						Kother.soft[c] = (Kother.soft[c] or 1) * 0.15
					end
				end
			end
		end
	elseif name == "Remove" then
		if #G.hands[o] >= 2 then
			local card = table.remove(G.hands[o])
			G.deck[card.v] = true
		end
	elseif name == "Exchange" then
		if #G.hands[p] >= 2 and #G.hands[o] >= 2 then
			local a, b = table.remove(G.hands[p]), table.remove(G.hands[o])
			table.insert(G.hands[p], { v = b.v, down = false })
			table.insert(G.hands[o], { v = a.v, down = false })
		end
	elseif name == "Disservice" then
		drawRandom(o, false)
	elseif GOFOR[name] then
		for q = 1, 2 do
			for index = #G.table[q], 1, -1 do
				if GOFOR[G.table[q][index]] then
					table.remove(G.table[q], index)
				end
			end
		end
		table.insert(G.table[p], name)
	elseif UP[name] or DOWN[name] or name == "Bless" then
		table.insert(G.table[p], name)
		if name == "Bloodshed" then
			giveTrump(p)
		end
	elseif name == "Destroy" or name == "Reincarnation" then
		if #G.table[o] > 0 then
			table.remove(G.table[o])
		end
		if name == "Reincarnation" then
			giveTrump(p)
		end
	elseif name == "Friendship" then
		giveTrump(p)
		giveTrump(p)
		giveTrump(o)
		giveTrump(o)
	end
	return true
end

-- ── The players ─────────────────────────────────────────────────────────────────────────────
local function engineTurn(p)
	local played = 0
	while true do
		local t = snapshot(p)
		local started = os.clock()
		local rated, base
		local MODE = Engine.TUNE and Engine.TUNE.mode or 0
		if MODE == 1 and Engine.Roll then
			-- Everything by played-out rounds.
			Engine.Roll.salt = stats.decisions
			local moves = Engine.Roll.rate(t, played < 4)
			local best = moves[1]
			base = { move = best.kind == "draw" and "draw" or "pass", best = { win = 0.5, draw = 0, lose = 0.5 } }
			if best.kind == "trump" then
				rated = { { name = best.name, gain = 1 } }
			end
		elseif (MODE == 3 or MODE == 4) and Engine.Roll then
			-- One reply deep. 3: every move by it. 4: trump cards by it, draw or pass by the look-ahead.
			Engine.Roll.salt = stats.decisions
			if MODE == 4 and not (#G.trumps[p] > 0 and played < 4) then
				base = Engine.advise(t)
			else
				local moves = Engine.Roll.reply(t, played < 4)
				local best = moves[1]
				if MODE == 4 then
					base = Engine.advise(t)
					local bestPlain
					for _, move in ipairs(moves) do
						if move.kind ~= "trump" and not bestPlain then
							bestPlain = move
						end
					end
					if best.kind == "trump" and best.value > bestPlain.value then
						rated = { { name = best.name, gain = 1 } }
					end
				else
					base = { move = best.kind == "draw" and "draw" or "pass", best = { win = 0.5, draw = 0, lose = 0.5 } }
					if best.kind == "trump" then
						rated = { { name = best.name, gain = 1 } }
					end
				end
			end
		elseif MODE == 2 and Engine.Roll and #G.trumps[p] > 0 and played < 4 then
			-- Trump cards by played-out rounds, draw or pass by the look-ahead.
			Engine.Roll.salt = stats.decisions
			local moves = Engine.Roll.rate(t, true)
			local bestPlain
			for _, move in ipairs(moves) do
				if move.kind ~= "trump" and not bestPlain then
					bestPlain = move
				end
			end
			base = Engine.advise(t)
			local best = moves[1]
			if best.kind == "trump" and best.value > bestPlain.value + (Engine.TUNE.edge or 0) then
				rated = { { name = best.name, gain = 1 } }
			end
		elseif #G.trumps[p] > 0 and played < 4 then
			rated, base = Engine.rateTrumps(t)
		else
			base = Engine.advise(t)
		end
		stats.time += os.clock() - started
		stats.decisions += 1
		local top = rated and rated[1]
		if top and top.gain > 0 then
			playTrump(p, top.name)
			played += 1
			stats.myTrumps += 1
		else
			G.lastSaid = base.best
			-- (for the user's question: how a hand on the target fares when he still has a turn)
			if not G.onTarget and base.move == "pass" and total(p) == target() and not (t.theirPassed == true and not t.reopened) then
				G.onTarget = { trumps = #G.trumps[3 - p] }
			end
			if base.move == "draw" and total(p) <= target() then
				return "draw"
			end
			return "pass"
		end
	end
end

local function has(p, name)
	return table.find(G.trumps[p], name) ~= nil
end
---The opponent of the logs: draws by how much room he has, and uses his cards the way he did.
local function botTurn(p)
	local o = 3 - p
	local played = BOT == "notrump" and 99 or 0
	if BOT == "tight" then
		DRAW_RATE = { [0] = 0, [1] = 0, [2] = 0.05, [3] = 0.15, [4] = 0.33, [5] = 0.6, [6] = 0.7, [7] = 1 }
	end
	local function chance(x)
		return rnd() < x
	end
	local OFF = {}
	if BOT == "nofix" then
		OFF = { Return = true, ["Go for 24"] = true, ["Go for 27"] = true, Refresh = true }
	elseif BOT == "nohit" then
		OFF = { ["Perfect Draw"] = true, ["2-Card"] = true, ["3-Card"] = true, ["4-Card"] = true, ["5-Card"] = true, ["6-Card"] = true, ["7-Card"] = true, Hush = true }
	elseif BOT == "noattack" then
		OFF = { Remove = true, Exchange = true, Disservice = true, ["Go for 17"] = true, Destroy = true, Reincarnation = true }
	elseif BOT == "nobets" then
		OFF = { ["One-up"] = true, ["Two-up"] = true, Bloodshed = true, Shield = true, ["Shield+"] = true, Bless = true }
	end
	local function try(name, odds)
		if OFF[name] then
			return false
		end
		if BOT == "keen" then
			-- The same player on a good night: he uses what he holds whenever it fits.
			odds = math.min(1, odds * 1.6)
		end
		if played < 3 and has(p, name) and chance(odds) then
			stats.botTrumps = stats.botTrumps or {}
			stats.botTrumps[name] = (stats.botTrumps[name] or 0) + 1
			playTrump(p, name)
			played += 1
			return true
		end
		return false
	end
	for _ = 1, 3 do
		local T, tgt = total(p), target()
		local room = tgt - T
		local myShown = shown(o)
		local hand, theirHand = G.hands[p], G.hands[o]
		local last = hand[#hand]
		local theirLast = theirHand[#theirHand]
		local did = false
		if #G.table[o] > 0 then
			did = try("Destroy", 0.7) or try("Reincarnation", 0.7)
		end
		if not did and T > tgt then
			if #hand >= 2 and T - last.v <= tgt then
				did = try("Return", 0.9)
			end
			if not did then
				for _, name in ipairs({ "Go for 24", "Go for 27" }) do
					if not did and GOFOR[name] >= T and GOFOR[name] ~= tgt then
						did = try(name, 0.8)
					end
				end
			end
			if not did and #hand >= 2 and #theirHand >= 2 and not theirLast.down and T - last.v + theirLast.v <= tgt then
				did = try("Exchange", 0.6)
			end
			if not did then
				did = try("Refresh", 0.6)
			end
			if not did then
				did = try("Shield+", 0.7) or try("Shield", 0.7)
			end
		elseif not did then
			-- A number card that lands him within two of the target.
			for number = 7, 2, -1 do
				if not did and number <= room and number >= room - 2 and not holds(p, number) and not holds(o, number, true) then
					did = try(number .. "-Card", 0.85)
				end
			end
			if not did and room >= 3 then
				did = try("Perfect Draw", 0.7)
			end
			if not did and tgt ~= 17 and T <= 17 and T >= 15 and myShown + 6 > 17 then
				did = try("Go for 17", 0.6)
			end
			if not did and #theirHand >= 2 and not theirLast.down and theirLast.v >= 7 and myShown + 6 >= T then
				did = try("Remove", 0.4)
			end
			if not did and #hand >= 2 and #theirHand >= 2 and not theirLast.down and theirLast.v > last.v and T - last.v + theirLast.v <= tgt then
				did = try("Exchange", 0.5)
			end
			if not did and myShown + 6 >= 15 then
				did = try("Disservice", 0.5)
			end
			if not did and room <= 2 then
				did = try("Two-up", 0.7) or try("One-up", 0.7)
			end
			if not did then
				did = try("Bloodshed", 0.4)
			end
			if not did and room >= 6 then
				did = try("Hush", 0.5)
			end
			if not did and G.lives[p] - bet(p) <= 0 and room > 3 then
				did = try("Bless", 0.8)
			end
			if not did then
				did = try("Friendship", 0.3)
			end
		end
		if not did then
			break
		end
	end
	local T, tgt = total(p), target()
	if T > tgt then
		return "pass"
	end
	local room = tgt - T
	local rate = DRAW_RATE[room] or 1
	if BOT == "sharp" then
		-- A sharper player: once I have passed he also draws whenever what he can see of my
		-- hand probably beats him.
		local myShown = shown(o)
		if G.lastAction[o] == "pass" and myShown + 6 > T and room >= 2 then
			rate = math.max(rate, 0.8)
		end
	end
	if rnd() < rate then
		return "draw"
	end
	return "pass"
end

-- ── A round, a match ────────────────────────────────────────────────────────────────────────
local function playRound(lives, trumps, base)
	G = { deck = {}, hands = { {}, {} }, table = { {}, {} }, trumps = trumps, lives = lives, base = base, passes = 0, know = { newKnowledge(), newKnowledge() }, lastAction = {} }
	for _, card in ipairs(CARDS) do
		G.deck[card] = true
	end
	drawRandom(1, true)
	drawRandom(2, true)
	drawRandom(1, false)
	drawRandom(2, false)
	giveTrump(1)
	giveTrump(1)
	giveTrump(2)
	giveTrump(2)
	local turn, guard = 1, 0
	local firstSaid
	while guard < 80 do
		guard += 1
		local o = 3 - turn
		G.know[turn].reopened = false
		local sBefore, downBefore = shown(turn)
		local tgtBefore = target()
		local action
		if turn == 1 then
			action = engineTurn(1)
			firstSaid = G.lastSaid
		else
			action = botTurn(2)
		end
		-- The other player notes the move against what was on show when it was made. (Trump
		-- plays this turn changed the table first, as in the real game the sound comes last.)
		local sNow, downNow = shown(turn)
		table.insert(G.know[o].moves, { action = action, visible = sNow, target = target(), hidden = downNow })
		G.know[o].theirPassed = action == "pass"
		G.lastAction[turn] = action
		if action == "draw" then
			drawRandom(turn, false)
			G.passes = 0
			if rnd() < 0.2 then
				giveTrump(turn)
			end
		else
			G.passes += 1
			if G.passes >= 2 then
				break
			end
		end
		turn = o
	end
	local tgt = target()
	local mine, theirs = total(1), total(2)
	local who = Engine.showdown(mine, theirs, tgt)
	local blessed = table.find(G.table[1], "Bless") or table.find(G.table[2], "Bless")
	stats.rounds += 1
	if G.onTarget then
		stats.onT = stats.onT or { n = 0, win = 0, tie = 0, lose = 0, byK = {} }
		local o = stats.onT
		o.n += 1
		local k = math.min(G.onTarget.trumps, 5)
		o.byK[k] = o.byK[k] or { n = 0, lose = 0, tie = 0 }
		o.byK[k].n += 1
		if who == 1 then o.win += 1 elseif who == 0 then o.tie += 1; o.byK[k].tie += 1 else o.lose += 1; o.byK[k].lose += 1 end
	end
	if mine > tgt then
		stats.bust += 1
	end
	if theirs > tgt then
		stats.hisBust += 1
	end
	-- calibration of what the engine said on its last move
	if G.lastSaid then
		local said = G.lastSaid.win + G.lastSaid.draw / 2
		local bucket = said < 0.2 and 1 or said < 0.5 and 2 or said < 0.7 and 3 or said < 0.9 and 4 or 5
		stats.said[bucket] = stats.said[bucket] or { n = 0, said = 0, got = 0 }
		local b = stats.said[bucket]
		b.n += 1
		b.said += said
		b.got += who == 1 and 1 or who == 0 and 0.5 or 0
	end
	if who == 1 then
		stats.win += 1
		local amount = math.min(bet(2), lives[2])
		stats.taken += amount
		lives[2] -= bet(2)
		if blessed then
			lives[2] = math.max(lives[2], 1)
		end
	elseif who == -1 then
		stats.lose += 1
		local amount = math.min(bet(1), lives[1])
		stats.given += amount
		lives[1] -= bet(1)
		if blessed then
			lives[1] = math.max(lives[1], 1)
		end
	else
		stats.tie += 1
	end
end

local started = os.clock()
for _ = 1, MATCHES do
	local lives, trumps = { 7, 7 }, { {}, {} }
	local base = 1
	while lives[1] > 0 and lives[2] > 0 and base < 30 do
		playRound(lives, trumps, base)
		base += 1
	end
	stats.matches += 1
	if lives[2] <= 0 and lives[1] > 0 then
		stats.matchesWon += 1
	end
end
local function pct(x)
	return string.format("%.1f%%", 100 * x)
end
print(string.format("%-6s vs %-5s seed %d | matches %d won %s | rounds %d: W %s L %s T %s | lives taken %.2f given %.2f per round | I go over %s, he %s | trumps/round %.2f | %.0f ms/decision, %.0fs",
	engineName, BOT, SEED, stats.matches, pct(stats.matchesWon / stats.matches), stats.rounds, pct(stats.win / stats.rounds), pct(stats.lose / stats.rounds), pct(stats.tie / stats.rounds),
	stats.taken / stats.rounds, stats.given / stats.rounds, pct(stats.bust / stats.rounds), pct(stats.hisBust / stats.rounds), stats.myTrumps / stats.rounds, 1000 * stats.time / math.max(1, stats.decisions), os.clock() - started))
local parts = {}
for bucket, label in ipairs({ "<20", "20-50", "50-70", "70-90", "90+" }) do
	local b = stats.said[bucket]
	if b then
		table.insert(parts, string.format("%s: said %.0f%% got %.0f%% (n=%d)", label, 100 * b.said / b.n, 100 * b.got / b.n, b.n))
	end
end
print("   calibration of the last move  " .. table.concat(parts, " | "))
if stats.onT then
	local o = stats.onT
	local parts = {}
	for k = 0, 5 do
		local b = o.byK[k]
		if b then
			table.insert(parts, string.format("he held %d: lost %.0f%% tied %.0f%% (n=%d)", k, 100 * b.lose / b.n, 100 * b.tie / b.n, b.n))
		end
	end
	print(string.format("   passed on the target with a turn of his to come: n=%d, won %.0f%%, tied %.0f%%, lost %.0f%% | %s", o.n, 100 * o.win / o.n, 100 * o.tie / o.n, 100 * o.lose / o.n, table.concat(parts, "; ")))
end
local used, sum = {}, 0
for name, count in pairs(stats.botTrumps or {}) do
	table.insert(used, { name, count / stats.rounds })
	sum += count
end
table.sort(used, function(x, y) return x[2] > y[2] end)
local text = {}
for index = 1, math.min(#used, 12) do
	table.insert(text, string.format("%s %.2f", used[index][1], used[index][2]))
end
print(string.format("   his trumps/round %.2f: %s", sum / stats.rounds, table.concat(text, ", ")))
