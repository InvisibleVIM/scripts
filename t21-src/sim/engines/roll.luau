-- Twenty One: the thinking part. Pure Luau (no Roblox calls) so it can be run and checked
-- outside the game.
--
-- The game: a deck of the numbers in Settings.Deck (1 to 11, one of each). Each player has one
-- face-down card and the rest face-up. On your turn you draw or pass; when both pass in a row
-- the hands are shown. Nearest to the target (21 unless a "Go for" trump changed it) without
-- going over wins; if both are over, the nearer one wins; equal is a draw. The loser pays his
-- own bet in "distance".
--
-- What is not known is the opponent's face-down card and the order of the deck. Every card not
-- on show is equally likely to be the hidden one, a little less so for the ones that would
-- make the opponent's last move (drawing or passing) a strange one.
local Engine = {}

local function bit(card)
	return 2 ^ (card - 1)
end
local function has(mask, card)
	return math.floor(mask / bit(card)) % 2 == 1
end
Engine.has = has

---Who wins a showdown: 1 me, -1 them, 0 draw.
function Engine.showdown(mine, theirs, target)
	local meOver, themOver = mine > target, theirs > target
	if meOver and themOver then
		if mine == theirs then
			return 0
		end
		return mine < theirs and 1 or -1
	elseif meOver then
		return -1
	elseif themOver then
		return 1
	elseif mine == theirs then
		return 0
	end
	return mine > theirs and 1 or -1
end

---How likely the opponent is to draw, holding `total`, with these cards (mask) still unseen
---by him. He draws when most of what is left is safe for him, and when he cannot bust.
function Engine.opponentDraws(total, target, mask, cards)
	if total > target then
		return 0
	end
	local safe, count = 0, 0
	for _, card in ipairs(cards) do
		if has(mask, card) then
			count += 1
			if total + card <= target then
				safe += 1
			end
		end
	end
	if count == 0 then
		return 0
	end
	local share = safe / count
	local guess = share >= 0.999 and 1 or math.clamp((share - 0.3) / 0.35, 0, 1)
	-- What this kind of opponent has actually done when he stood this far from the target
	-- (Engine.learned, filled from the showdowns): it outweighs the guess as the count grows.
	local learned = Engine.learned
	if learned then
		local margin = math.clamp(target - total, 0, 21)
		local drew, passed = learned.draw[margin] or 0, learned.pass[margin] or 0
		if drew + passed > 0 then
			return (drew + 4 * guess) / (drew + passed + 4)
		end
	end
	return guess
end

---The round played out from here: the chances that I win, draw and lose, with me choosing
---the better move at every turn of mine and the opponent following opponentDraws.
---state: { mine, theirs, mask (deck left), target, cards (all values), utility = {win, lose} }
local function solve(state)
	local cards, target = state.cards, state.target
	local uWin, uLose = state.utility.win, state.utility.lose
	local memo = {}
	local function value(triple)
		return triple[1] * uWin + triple[3] * uLose
	end
	local play
	local function drawFor(mine, theirs, mask, mover)
		local w, d, l, count = 0, 0, 0, 0
		for _, card in ipairs(cards) do
			if has(mask, card) then
				count += 1
				local result
				if mover == 1 then
					result = play(mine + card, theirs, mask - bit(card), 2, false)
				else
					result = play(mine, theirs + card, mask - bit(card), 1, false)
				end
				w += result[1]
				d += result[2]
				l += result[3]
			end
		end
		if count == 0 then
			return nil
		end
		return { w / count, d / count, l / count }
	end
	local function ended(mine, theirs)
		local who = Engine.showdown(mine, theirs, target)
		return { who == 1 and 1 or 0, who == 0 and 1 or 0, who == -1 and 1 or 0 }
	end
	---turn: 1 me, 2 them. passed: did the other player pass just before this turn.
	function play(mine, theirs, mask, turn, passed)
		local key = ((mask * 128 + mine) * 128 + theirs) * 4 + (turn == 1 and 0 or 1) + (passed and 2 or 0)
		local known = memo[key]
		if known then
			return known
		end
		local result
		if turn == 1 then
			local pass = passed and ended(mine, theirs) or play(mine, theirs, mask, 2, true)
			local draw = mine <= target and drawFor(mine, theirs, mask, 1) or nil
			result = (draw and value(draw) > value(pass)) and draw or pass
		else
			local chance = Engine.opponentDraws(theirs, target, mask, cards)
			local pass = passed and ended(mine, theirs) or play(mine, theirs, mask, 1, true)
			local draw = chance > 0 and drawFor(mine, theirs, mask, 2) or nil
			if not draw then
				result = pass
			else
				result = {
					chance * draw[1] + (1 - chance) * pass[1],
					chance * draw[2] + (1 - chance) * pass[2],
					chance * draw[3] + (1 - chance) * pass[3],
				}
			end
		end
		memo[key] = result
		return result
	end
	return play, drawFor, ended, value
end

---Everything the adviser needs to know about the table.
---table = {
---  cards = {1..11}, target = 21,
---  mine = {values, first is my hidden one}, theirs = {visible values}, hidden = number of
---  face-down cards the opponent holds, theirPassed = bool (his last move was a pass),
---  myBet, theirBet, myDistance, theirDistance, tug = bool (SAW: winner also gains) }
function Engine.candidates(t)
	local seen = {}
	for _, card in ipairs(t.mine) do
		seen[card] = true
	end
	for _, card in ipairs(t.theirs) do
		seen[card] = true
	end
	local list = {}
	for _, card in ipairs(t.cards) do
		if not seen[card] then
			table.insert(list, card)
		end
	end
	return list
end

---The cards the opponent's face-down one can still be: not on show, and not ruled out by
---something he did (t.impossible, a set of card values).
function Engine.possible(t)
	local unknown = Engine.candidates(t)
	if not t.impossible then
		return unknown
	end
	local list = {}
	for _, card in ipairs(unknown) do
		if not t.impossible[card] then
			table.insert(list, card)
		end
	end
	return #list > 0 and list or unknown
end

local function sum(list)
	local total = 0
	for _, value in ipairs(list) do
		total += value
	end
	return total
end
Engine.sum = sum

---What a win and a loss are worth: the bets, three times over when one of them ends the game.
function Engine.utility(t)
	local myBet, theirBet = math.max(t.myBet or 1, 0), math.max(t.theirBet or 1, 0)
	local myLeft, theirLeft = t.myDistance or 99, t.theirDistance or 99
	-- What is really taken: no more than is left. Ending the game counts three times over.
	local win, lose = math.max(math.min(theirBet, theirLeft), 0.25), -math.max(math.min(myBet, myLeft), 0.25)
	if not t.blessed then
		if theirLeft - theirBet <= 0 then
			win *= 3
		end
		if myLeft - myBet <= 0 then
			lose *= 3
		end
	end
	return { win = win, lose = lose }
end

---How well a face-down card fits what he has done this round. t.moves lists every draw and
---pass of his with the total he showed then ({ action, visible, target }): a card that would
---have had him drawing on 20, or passing on 9, is not the one. (The log: he drew on a shown
---12, then on 19 he stopped; only a 1 or a 2 fits that, and the script still called my 17 a
---60% winner.) t.soft are further doubts worked out from his trump cards.
local function hiddenWeight(t, card, fullMask)
	local weight = 1
	local shown = math.min(sum(t.theirs), 100)
	local hisView = fullMask - bit(card) + (t.mine[1] and bit(t.mine[1]) or 0)
	if t.moves and #t.moves > 0 then
		for _, move in ipairs(t.moves) do
			if (move.hidden or 1) == 1 then
				local chance = Engine.opponentDraws(move.visible + card, move.target, hisView, t.cards)
				weight *= 0.08 + 0.92 * (move.action == "pass" and (1 - chance) or chance)
			end
		end
	elseif t.theirPassed ~= nil then
		local chance = Engine.opponentDraws(shown + card, t.target, hisView, t.cards)
		weight = 0.08 + 0.92 * (t.theirPassed and (1 - chance) or chance)
	end
	if t.soft and t.soft[card] then
		weight *= t.soft[card]
	end
	return weight
end

---The same for two face-down cards (he played a Hush). Until t21-9 every pair counted alike,
---so a player who passed twice on a shown 10 with two cards down was still given every weak
---pair: my 16 was called a 57% winner against what was 18, and it cost 5. Moves made after the
---Hush are set against both cards; earlier ones against either of them.
local function pairWeight(t, a, b, fullMask)
	if not t.moves or #t.moves == 0 then
		return 1
	end
	local hisView = fullMask - bit(a) - bit(b) + (t.mine[1] and bit(t.mine[1]) or 0)
	local late, earlyA, earlyB = 1, 1, 1
	for _, move in ipairs(t.moves) do
		local function fits(total)
			local chance = Engine.opponentDraws(total, move.target, hisView, t.cards)
			return 0.08 + 0.92 * (move.action == "pass" and (1 - chance) or chance)
		end
		if (move.hidden or 1) >= 2 then
			late *= fits(move.visible + a + b)
		else
			earlyA *= fits(move.visible + a)
			earlyB *= fits(move.visible + b)
		end
	end
	return late * (earlyA + earlyB) / 2
end

---The chances for one of my moves ("pass" or "draw"), averaged over what the hidden card may be.
---Returns { win, draw, lose, value } or nil when the move is not possible.
function Engine.rate(t, move)
	local unknown = Engine.candidates(t)
	-- (Capped: a timed-out player is handed a 999, which would not fit the table key.)
	local mine, shown = math.min(sum(t.mine), 100), math.min(sum(t.theirs), 100)
	local utility = Engine.utility(t)
	local hiddenCount = t.hidden or 1
	local total, w, d, l = 0, 0, 0, 0
	local function consider(hiddenSum, mask, weight)
		local play, drawFor, ended, value = solve({ cards = t.cards, target = t.target, utility = utility })
		local theirs = shown + hiddenSum
		local result
		if move == "pass" then
			-- My pass is the showdown only when he has passed AND I have played no trump card
			-- since: a trump gives him one more turn (t.reopened). Ten times in the log he
			-- moved again after "he passes, I play a card, I pass"; an Exchange rated "win
			-- 100%" on the old reading was answered with Return and Go for 17 and lost 5.
			local final = t.theirPassed and not t.reopened
			result = final and ended(mine, theirs) or play(mine, theirs, mask, 2, true)
		else
			if mine > t.target then
				return
			end
			result = drawFor(mine, theirs, mask, 1)
		end
		if result then
			total += weight
			w += result[1] * weight
			d += result[2] * weight
			l += result[3] * weight
		end
	end
	local fullMask = 0
	for _, card in ipairs(unknown) do
		fullMask += bit(card)
	end
	if hiddenCount <= 0 then
		consider(0, fullMask, 1)
	elseif hiddenCount == 1 then
		for _, card in ipairs(Engine.possible(t)) do
			local mask = fullMask - bit(card)
			-- A pass from someone who could draw safely is unlikely, and the other way round.
			consider(card, mask, hiddenWeight(t, card, fullMask))
		end
	else
		-- Two face-down cards (a Hush): every pair.
		for i = 1, #unknown do
			for j = i + 1, #unknown do
				consider(unknown[i] + unknown[j], fullMask - bit(unknown[i]) - bit(unknown[j]), pairWeight(t, unknown[i], unknown[j], fullMask))
			end
		end
	end
	if total <= 0 then
		return nil
	end
	local result = { win = w / total, draw = d / total, lose = l / total }
	result.value = result.win * utility.win + result.lose * utility.lose
	return result
end

---The same chances with his trump cards allowed for: about one card in four he holds can
---turn a round, and does so four times in ten (fitted to 700 simulated matches against the
---logged opponent). t.theirTrumps is how many he holds (2 when not known).
function Engine.honest(result, t)
	local held = t.theirTrumps
	if held == nil then
		held = 2
	end
	local taken = held <= 0 and 0 or 0.4 * (1 - 0.75 ^ math.min(held, 6))
	return { win = result.win * (1 - taken), draw = result.draw * (1 - taken), lose = result.lose + taken * (result.win + result.draw), value = result.value }
end

---Draw or pass, with the chances for both.
function Engine.advise(t)
	local pass, draw = Engine.rate(t, "pass"), Engine.rate(t, "draw")
	local best = "pass"
	if draw and (not pass or draw.value > pass.value + 1e-9) then
		best = "draw"
	end
	-- (t21-7 forced a draw whenever no card could take me over, and on near ties. Against the
	-- logged opponent in 700 simulated matches that did nothing for the result and lost a
	-- little more per round; the look-ahead's own choice stands again.)
	-- What to show: every further turn of his is a chance to use a trump card, which the
	-- look-ahead does not see. In simulated matches a "60%" came true about 40% of the time
	-- while he still had a turn and cards in hand; the shown figures take that off.
	local final = t.theirPassed == true and not t.reopened
	if pass then
		pass.shown = final and pass or Engine.honest(pass, t)
	end
	if draw then
		draw.shown = Engine.honest(draw, t)
	end
	return { move = best, pass = pass, draw = draw, best = best == "draw" and draw or pass }
end

---How likely the opponent is to pass on his next turn if I pass now (1 when he already has:
---my pass is then the showdown).
function Engine.theyPassNext(t)
	if t.theirPassed == true and not t.reopened then
		return 1
	end
	if (t.hidden or 1) ~= 1 then
		return 0.5
	end
	local unknown = Engine.candidates(t)
	local shown = math.min(sum(t.theirs), 100)
	local fullMask = 0
	for _, card in ipairs(unknown) do
		fullMask += bit(card)
	end
	local total = 0
	for _, entry in ipairs(Engine.hiddenOdds(t)) do
		local hisView = fullMask - bit(entry.card) + (t.mine[1] and bit(t.mine[1]) or 0)
		total += entry.chance * (1 - Engine.opponentDraws(shown + entry.card, t.target, hisView, t.cards))
	end
	return total
end

---The hidden card's candidates with their chances and the total each would give the opponent.
function Engine.hiddenOdds(t)
	local unknown = Engine.candidates(t)
	local shown = sum(t.theirs)
	local fullMask = 0
	for _, card in ipairs(unknown) do
		fullMask += bit(card)
	end
	local list, total = {}, 0
	for _, card in ipairs(Engine.possible(t)) do
		local weight = (t.hidden or 1) == 1 and hiddenWeight(t, card, fullMask) or 1
		total += weight
		table.insert(list, { card = card, weight = weight, total = shown + card })
	end
	for _, entry in ipairs(list) do
		entry.chance = total > 0 and entry.weight / total or 0
	end
	return list
end


---A copy of the table with some fields changed.
local function with(t, changes)
	local copy = {}
	for key, value in pairs(t) do
		copy[key] = value
	end
	for key, value in pairs(changes) do
		copy[key] = value
	end
	return copy
end
local function appended(list, value)
	local copy = table.clone(list)
	table.insert(copy, value)
	return copy
end
local function withoutLast(list)
	local copy = table.clone(list)
	table.remove(copy)
	return copy
end

local BET_UP = { ["One-up"] = 1, ["Two-up"] = 2, Bloodshed = 1 }
local BET_DOWN = { Shield = 1, ["Shield+"] = 2 }
local GO_FOR = { ["Go for 17"] = 17, ["Go for 24"] = 24, ["Go for 27"] = 27 }
Engine.BET_UP, Engine.BET_DOWN, Engine.GO_FOR = BET_UP, BET_DOWN, GO_FOR

---What each trump in my hand is worth right now, as the gain over not playing it.
---t also needs: trumps (my hand, names), tableTheirs (their trumps on the table, in order),
---baseTarget (the room's own target), and optionally yield (called between the slow sums).
---Returns a list sorted best first: { name, gain, why }.
function Engine.rateTrumps(t)
	local base = Engine.advise(t)
	local baseValue = base.best.value
	local scale = math.max(1, ((t.myBet or 1) + (t.theirBet or 1)) / 2)
	local unknown = Engine.candidates(t)
	local odds = Engine.hiddenOdds(t)
	local hiddenChance = {}
	for _, entry in ipairs(odds) do
		hiddenChance[entry.card] = (t.hidden or 1) >= 1 and entry.chance or 0
	end
	local mine = sum(t.mine)
	local function value(changed)
		if t.yield then
			t.yield()
		end
		-- Any trump card of mine gives him another turn.
		changed.reopened = true
		return Engine.advise(changed).best.value
	end
	---The average value over one more card from the deck going to me or to them.
	local function afterCard(side)
		local total, count = 0, 0
		for _, card in ipairs(unknown) do
			local weight = 1 - (hiddenChance[card] or 0)
			if weight > 0 then
				total += weight * value(with(t, { [side] = appended(t[side], card) }))
				count += weight
			end
		end
		return count > 0 and total / count or baseValue
	end
	local seen, rated = {}, {}
	local passing = base.move == "pass"
	-- What a card must gain before it is spent. The margins used to follow the bets alone;
	-- with a win worth three times over (it ends the game) a 5% better chance cleared them,
	-- and a Return was spent on that the turn before his Disservice put me over with nothing
	-- left to answer it. Now also never less than 8% of what the round is worth.
	local worth = Engine.utility(t)
	local stake = math.max(worth.win, -worth.lose)
	local function keep(share)
		return math.max(share * scale, 0.08 * stake)
	end
	-- (t21-6 held bet cards back until he had passed, on the belief that my pass would then
	-- end the round. It does not: the card itself gives him another turn, so the wait bought
	-- nothing and cost the showdown. The worth of each card now carries that extra turn.)
	local betsNow, savesNow = true, true
	for _, name in ipairs(t.trumps or {}) do
		if not seen[name] then
			seen[name] = true
			local gain, why
			local number = tonumber(name:match("^(%d)%-Card$"))
			if number then
				local inDeck = table.find(unknown, number) and (1 - (hiddenChance[number] or 0)) or 0
				if inDeck > 0 and mine + number <= t.target then
					gain = inDeck * (value(with(t, { mine = appended(t.mine, number) })) - baseValue) - keep(0.2)
					why = ("takes the %d for %d"):format(number, mine + number)
				end
			elseif name == "Perfect Draw" then
				-- The best card still in the deck: the biggest that fits.
				local total, weightSum, pick = 0, 0, nil
				for _, entry in ipairs(#odds > 0 and odds or { { card = 0, chance = 1 } }) do
					local best
					for _, card in ipairs(unknown) do
						if card ~= entry.card and mine + card <= t.target and (not best or card > best) then
							best = card
						end
					end
					local chance = (t.hidden or 1) >= 1 and entry.chance or 1 / math.max(1, #odds)
					if best then
						total += chance * value(with(t, { mine = appended(t.mine, best) }))
						pick = math.max(pick or 0, best)
					else
						total += chance * baseValue
					end
					weightSum += chance
				end
				if pick and weightSum > 0 then
					gain = total / weightSum - baseValue - keep(0.25)
					why = ("best card left, most likely the %d for %d"):format(pick, mine + pick)
				end
			elseif name == "Return" then
				if #t.mine >= 2 then
					gain = value(with(t, { mine = withoutLast(t.mine) })) - baseValue - keep(0.3)
					why = ("puts my %d back"):format(t.mine[#t.mine])
				end
			elseif name == "Remove" then
				if #t.theirs >= 1 then
					gain = value(with(t, { theirs = withoutLast(t.theirs) })) - baseValue - keep(0.3)
					why = ("takes their %d away"):format(t.theirs[#t.theirs])
				end
			elseif name == "Exchange" then
				if #t.mine >= 2 and #t.theirs >= 1 then
					local a, b = t.mine[#t.mine], t.theirs[#t.theirs]
					gain = value(with(t, { mine = appended(withoutLast(t.mine), b), theirs = appended(withoutLast(t.theirs), a) })) - baseValue - keep(0.3)
					why = ("swaps my %d for their %d"):format(a, b)
				end
			elseif GO_FOR[name] then
				if GO_FOR[name] ~= t.target then
					-- A rescue card: worth more kept than spent early, when he can still answer
					-- it with one of his own (his Go for 17 turned my early 27 into a loss).
					local late = mine > t.target
					gain = value(with(t, { target = GO_FOR[name] })) - baseValue - keep(late and 0.2 or 0.35)
					why = ("changes the target to %d"):format(GO_FOR[name])
				end
			elseif name == "Destroy" or name == "Reincarnation" then
				local list = t.tableTheirs or {}
				local last = list[#list]
				if last then
					local changed
					if BET_UP[last] then
						changed = with(t, { myBet = math.max(0, (t.myBet or 1) - BET_UP[last]) })
					elseif BET_DOWN[last] then
						changed = with(t, { theirBet = (t.theirBet or 1) + BET_DOWN[last] })
					elseif GO_FOR[last] then
						changed = with(t, { target = t.baseTarget or 21 })
					elseif last == "Bless" then
						changed = with(t, { blessed = false })
					end
					if changed then
						gain = value(changed) - baseValue - (name == "Destroy" and keep(0.2) or 0.05 * scale)
						why = ("removes their %s"):format(last)
					end
				end
			elseif BET_DOWN[name] then
				-- Only once my hand is final: the bet matters at the showdown.
				if passing and savesNow and (t.myBet or 1) > 0 then
					local cut = math.min(BET_DOWN[name], t.myBet or 1)
					gain = value(with(t, { myBet = (t.myBet or 1) - cut })) - baseValue - 0.45 * cut
					why = ("I lose this %d%% of the time; my bet drops by %d"):format((base.best.shown or base.best).lose * 100 + 0.5, cut)
				end
			elseif BET_UP[name] then
				if passing and betsNow then
					gain = value(with(t, { theirBet = (t.theirBet or 1) + BET_UP[name] })) - baseValue - 0.6 * BET_UP[name] + (name == "Bloodshed" and 0.1 or 0)
					why = ("I win this %d%% of the time; their bet goes up by %d"):format((base.best.shown or base.best).win * 100 + 0.5, BET_UP[name])
				end
			elseif name == "Bless" then
				if passing and savesNow and not t.blessed and (t.myDistance or 99) - (t.myBet or 1) <= 0 then
					gain = value(with(t, { blessed = true })) - baseValue - 0.5 * scale
					why = "a loss here would end the game for me"
				end
			elseif name == "Hush" then
				if base.move == "draw" then
					gain = afterCard("mine") - baseValue - 0.02
					why = "a draw they cannot see"
				end
			elseif name == "Disservice" then
				gain = afterCard("theirs") - baseValue - keep(0.25)
				why = "makes them draw a card"
			elseif name == "Refresh" then
				if base.best.win < 0.3 and #t.mine >= 2 then
					-- Two new cards: a sample of the pairs is enough.
					local total, count = 0, 0
					for i = 1, #unknown do
						for j = i + 1, #unknown do
							if (i + j) % 3 == 0 then
								total += value(with(t, { mine = { unknown[i], unknown[j] } }))
								count += 1
							end
						end
					end
					if count > 0 then
						gain = total / count - baseValue - keep(0.3)
						why = "my hand is poor; two new cards"
					end
				end
			elseif name == "Friendship" then
				if #(t.trumps or {}) <= 2 then
					gain = 0.01
					why = "two more trump cards each"
				end
			end
			if gain then
				table.insert(rated, { name = name, gain = gain, why = why })
			end
		end
	end
	table.sort(rated, function(a, b)
		return a.gain > b.gain
	end)
	return rated, base
end


-- ══ Playing the round out ═══════════════════════════════════════════════════════════════════
-- The look-ahead above only knows draws and passes. This part plays whole rounds: for each
-- thing I could do now it deals him a face-down card that fits what he has done and a hand of
-- trump cards of the size he holds (which cards is not known; how often each is dealt is),
-- lets both sides play on, trump cards included, and averages what comes of it.
local Roll = {}
Engine.Roll = Roll
-- How often each trump card was dealt in the logs (261 cards).
local BAG_COUNTS = { ["One-up"] = 26, Bloodshed = 22, Hush = 19, ["Go for 17"] = 15, Return = 14, ["Perfect Draw"] = 13, ["Two-up"] = 13, ["Shield+"] = 13, Shield = 13, Remove = 12, ["Go for 27"] = 11, Refresh = 10, ["Go for 24"] = 10, Exchange = 10, ["7-Card"] = 8, Friendship = 7, Reincarnation = 7, ["5-Card"] = 7, Bless = 6, ["4-Card"] = 5, ["2-Card"] = 5, ["6-Card"] = 5, Disservice = 4, ["3-Card"] = 4, Destroy = 5 }
local BAG = {}
do
	local names = {}
	for name in pairs(BAG_COUNTS) do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in ipairs(names) do
		for _ = 1, BAG_COUNTS[name] do
			table.insert(BAG, name)
		end
	end
end
-- The logged opponent's draws by room left to the target (289 moves).
local HIS_DRAWS = { [0] = 0, [1] = 0, [2] = 0.06, [3] = 0.22, [4] = 0.5, [5] = 0.73, [6] = 0.83, [7] = 0.75 }
Roll.WORLDS = 120

local seed = 1
local function rnd()
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

local function sumOf(list)
	local total = 0
	for index = 1, #list do
		total += list[index]
	end
	return total
end
local function targetOf(W)
	for index = 1, #W.tblMine do
		local value = GO_FOR[W.tblMine[index]]
		if value then
			return value
		end
	end
	for index = 1, #W.tblHis do
		local value = GO_FOR[W.tblHis[index]]
		if value then
			return value
		end
	end
	return 21
end
---The bet of one side: the round's bet, the other side's up cards, its own shields.
local function betOf(W, mine)
	local value = mine and W.mineBase or W.hisBase
	local theirs, own = mine and W.tblHis or W.tblMine, mine and W.tblMine or W.tblHis
	for index = 1, #theirs do
		value += BET_UP[theirs[index]] or 0
	end
	for index = 1, #own do
		value -= BET_DOWN[own[index]] or 0
	end
	return math.max(value, 0)
end
local function deckCards(W)
	local list = {}
	for card = 1, 11 do
		if W.deck[card] then
			table.insert(list, card)
		end
	end
	return list
end
local function drawCard(W, mine, down)
	local list = deckCards(W)
	if #list == 0 then
		return nil
	end
	local card = list[math.floor(rnd() * #list) + 1]
	W.deck[card] = false
	if mine then
		table.insert(W.mine, card)
	else
		table.insert(W.his, card)
		table.insert(W.hisDown, down or false)
	end
	return card
end
local function newTrump(W, mine)
	local hand = mine and W.trMine or W.trHis
	if #hand < 9 then
		table.insert(hand, BAG[math.floor(rnd() * #BAG) + 1])
	end
end
local function clearGoFor(list)
	for index = #list, 1, -1 do
		if GO_FOR[list[index]] then
			table.remove(list, index)
		end
	end
end

---One trump card, by either side (mine = true: by me).
local function trump(W, mine, name)
	local hand = mine and W.trMine or W.trHis
	local at = table.find(hand, name)
	if not at then
		return false
	end
	table.remove(hand, at)
	W.passes = 0
	local own = mine and W.mine or W.his
	local other = mine and W.his or W.mine
	local number = tonumber(name:match("^(%d)%-Card$"))
	if number then
		if W.deck[number] then
			W.deck[number] = false
			table.insert(own, number)
			if not mine then
				table.insert(W.hisDown, false)
			end
		end
	elseif name == "Perfect Draw" then
		local total, tgt, best, lowest = sumOf(own), targetOf(W), nil, nil
		for card = 1, 11 do
			if W.deck[card] then
				lowest = lowest or card
				if total + card <= tgt then
					best = card
				end
			end
		end
		best = best or lowest
		if best then
			W.deck[best] = false
			table.insert(own, best)
			if not mine then
				table.insert(W.hisDown, false)
			end
		end
	elseif name == "Hush" then
		drawCard(W, mine, true)
	elseif name == "Refresh" then
		for index = 1, #own do
			W.deck[own[index]] = true
		end
		if mine then
			W.mine = {}
		else
			W.his, W.hisDown = {}, {}
		end
		drawCard(W, mine, true)
		drawCard(W, mine, false)
	elseif name == "Return" then
		if #own >= 2 then
			W.deck[table.remove(own)] = true
			if not mine then
				table.remove(W.hisDown)
			end
		end
	elseif name == "Remove" then
		if #other >= 2 then
			W.deck[table.remove(other)] = true
			if mine then
				table.remove(W.hisDown)
			end
		end
	elseif name == "Exchange" then
		if #own >= 2 and #other >= 2 then
			local a, b = table.remove(own), table.remove(other)
			table.insert(own, b)
			table.insert(other, a)
			W.hisDown[#W.his] = false
		end
	elseif name == "Disservice" then
		drawCard(W, not mine, false)
	elseif GO_FOR[name] then
		clearGoFor(W.tblMine)
		clearGoFor(W.tblHis)
		table.insert(mine and W.tblMine or W.tblHis, name)
	elseif BET_UP[name] or BET_DOWN[name] or name == "Bless" then
		table.insert(mine and W.tblMine or W.tblHis, name)
		if name == "Bloodshed" then
			newTrump(W, mine)
		end
	elseif name == "Destroy" or name == "Reincarnation" then
		local theirs = mine and W.tblHis or W.tblMine
		if #theirs > 0 then
			table.remove(theirs)
		end
		if name == "Reincarnation" then
			newTrump(W, mine)
		end
	elseif name == "Friendship" then
		newTrump(W, true)
		newTrump(W, true)
		newTrump(W, false)
		newTrump(W, false)
	end
	return true
end
Roll.trump = trump

local function hasCard(list, value)
	for index = 1, #list do
		if list[index] == value then
			return true
		end
	end
	return false
end
---What he can see of my hand: all but my first card.
local function myShown(W)
	return sumOf(W.mine) - (W.mine[1] or 0)
end
local function hisShown(W)
	local total, down = 0, 0
	for index = 1, #W.his do
		if W.hisDown[index] then
			down += 1
		else
			total += W.his[index]
		end
	end
	return total, down
end

---His turn, the way the logged opponent plays: trump cards when they fit, then a draw by how
---much room he has.
local function hisTurn(W)
	local played = 0
	local function try(name, odds)
		if played < 3 and table.find(W.trHis, name) and rnd() < odds then
			trump(W, false, name)
			played += 1
			return true
		end
		return false
	end
	for _ = 1, 3 do
		local T, tgt = sumOf(W.his), targetOf(W)
		local room = tgt - T
		local shown = myShown(W)
		local last, myLast = W.his[#W.his], W.mine[#W.mine]
		local did = false
		if #W.tblMine > 0 then
			did = try("Destroy", 0.7) or try("Reincarnation", 0.7)
		end
		if not did and T > tgt then
			if #W.his >= 2 and T - last <= tgt then
				did = try("Return", 0.9)
			end
			if not did then
				if 24 >= T and tgt ~= 24 then
					did = try("Go for 24", 0.8)
				end
				if not did and 27 >= T and tgt ~= 27 then
					did = try("Go for 27", 0.8)
				end
			end
			if not did and #W.his >= 2 and #W.mine >= 2 and T - last + myLast <= tgt then
				did = try("Exchange", 0.6)
			end
			if not did then
				did = try("Refresh", 0.6) or try("Shield+", 0.7) or try("Shield", 0.7)
			end
		elseif not did then
			for number = 7, 2, -1 do
				if not did and number <= room and number >= room - 2 and not hasCard(W.his, number) then
					did = try(number .. "-Card", 0.85)
				end
			end
			if not did and room >= 3 then
				did = try("Perfect Draw", 0.7)
			end
			if not did and tgt ~= 17 and T <= 17 and T >= 15 and shown + 6 > 17 then
				did = try("Go for 17", 0.6)
			end
			if not did and #W.mine >= 2 and myLast >= 7 and shown + 6 >= T then
				did = try("Remove", 0.4)
			end
			if not did and #W.his >= 2 and #W.mine >= 2 and myLast > last and T - last + myLast <= tgt then
				did = try("Exchange", 0.5)
			end
			if not did and shown + 6 >= 15 then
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
			if not did and W.livesHis - betOf(W, false) <= 0 and room > 3 then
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
	local T, tgt = sumOf(W.his), targetOf(W)
	if T > tgt then
		return "pass"
	end
	local room = tgt - T
	local rate = HIS_DRAWS[room] or 1
	local learned = Engine.learned
	if learned then
		local drew, passed = learned.draw[room] or 0, learned.pass[room] or 0
		rate = (drew + 4 * rate) / (drew + passed + 4)
	end
	return rnd() < rate and "draw" or "pass"
end

---My turn inside a played-out round: a plain, sensible way to play, so that what is being
---compared is the first move and not how clever the rest is.
local function myTurn(W)
	local played = 0
	local function use(name)
		if played < 2 and table.find(W.trMine, name) then
			trump(W, true, name)
			played += 1
			return true
		end
		return false
	end
	for _ = 1, 2 do
		local M, tgt = sumOf(W.mine), targetOf(W)
		local room = tgt - M
		local did = false
		if M > tgt then
			if #W.mine >= 2 and M - W.mine[#W.mine] <= tgt then
				did = use("Return")
			end
			if not did and M <= 24 and tgt ~= 24 then
				did = use("Go for 24")
			end
			if not did and M <= 27 and tgt ~= 27 then
				did = use("Go for 27")
			end
			if not did then
				did = use("Refresh") or use("Shield+") or use("Shield")
			end
		else
			for number = 7, 2, -1 do
				if not did and number <= room and number >= room - 1 and W.deck[number] then
					did = use(number .. "-Card")
				end
			end
			if not did and room >= 4 then
				did = use("Perfect Draw")
			end
			if not did and room <= 1 then
				did = use("Two-up") or use("One-up") or use("Bloodshed")
			end
		end
		if not did then
			break
		end
	end
	local M, tgt = sumOf(W.mine), targetOf(W)
	if M > tgt then
		return "pass"
	end
	local room = tgt - M
	-- The cards I cannot see: the deck and his face-down ones.
	local over, count = 0, 0
	for card = 1, 11 do
		local unseen = W.deck[card]
		if not unseen then
			for index = 1, #W.his do
				if W.his[index] == card and W.hisDown[index] then
					unseen = true
				end
			end
		end
		if unseen then
			count += 1
			if card > room then
				over += 1
			end
		end
	end
	local risk = count > 0 and over / count or 1
	if W.lastHis == "pass" then
		-- He stands on something: 17 or better as a rule.
		if room >= 5 or (room >= 3 and risk <= 0.5) then
			return "draw"
		end
		return "pass"
	end
	return risk <= 0.35 and "draw" or "pass"
end

---What the finished round is worth to me, in the same units as Engine.utility.
local function worth(W)
	local tgt = targetOf(W)
	local who = Engine.showdown(sumOf(W.mine), sumOf(W.his), tgt)
	if who == 0 then
		return 0
	end
	local blessed = table.find(W.tblMine, "Bless") or table.find(W.tblHis, "Bless")
	if who == 1 then
		local bet = betOf(W, false)
		local value = math.max(math.min(bet, W.livesHis), 0.25)
		if not blessed and W.livesHis - bet <= 0 then
			value *= 3
		end
		return value
	end
	local bet = betOf(W, true)
	local value = math.max(math.min(bet, W.livesMine), 0.25)
	if not blessed and W.livesMine - bet <= 0 then
		value *= 3
	end
	return -value
end

---Plays the round out from W. first: "draw", "pass", or a trump card's name (then my turn
---goes on by the plain rules).
local function playout(W, first)
	local action
	if first == "draw" or first == "pass" then
		action = first
	else
		trump(W, true, first)
		W.reopened = true
		action = myTurn(W)
	end
	local mine = true
	for _ = 1, 40 do
		if mine then
			W.lastMine = action
		else
			W.lastHis = action
		end
		if action == "draw" then
			drawCard(W, mine, false)
			W.passes = 0
			if rnd() < 0.2 then
				newTrump(W, mine)
			end
		else
			W.passes += 1
			if W.passes >= 2 then
				break
			end
		end
		mine = not mine
		if mine then
			action = myTurn(W)
		else
			action = hisTurn(W)
		end
	end
	return worth(W)
end

local function copyList(list)
	local out = table.create(#list)
	for index = 1, #list do
		out[index] = list[index]
	end
	return out
end

---Every first move I have, rated by played-out rounds. Returns a list sorted best first:
---{ kind = "draw"|"pass"|"trump", name, value }, and the number of rounds played per move.
function Roll.rate(t, allowTrumps)
	local worlds = Roll.WORLDS
	-- The face-down card(s): weighted by what he has done.
	local unknown = Engine.candidates(t)
	local hiddenCount = t.hidden or 1
	local picks = {}
	if hiddenCount == 1 then
		for _, entry in ipairs(Engine.hiddenOdds(t)) do
			table.insert(picks, { cards = { entry.card }, weight = entry.weight })
		end
	elseif hiddenCount >= 2 then
		local fullMask = 0
		for _, card in ipairs(unknown) do
			fullMask += bit(card)
		end
		for i = 1, #unknown do
			for j = i + 1, #unknown do
				table.insert(picks, { cards = { unknown[i], unknown[j] }, weight = pairWeight(t, unknown[i], unknown[j], fullMask) })
			end
		end
	end
	if #picks == 0 then
		picks = { { cards = {}, weight = 1 } }
	end
	local weightSum = 0
	for _, entry in ipairs(picks) do
		weightSum += entry.weight
	end
	-- My first moves.
	local moves = { { kind = "pass", name = "pass" } }
	if sum(t.mine) <= t.target then
		table.insert(moves, { kind = "draw", name = "draw" })
	end
	if allowTrumps then
		local seen = {}
		for _, name in ipairs(t.trumps or {}) do
			if not seen[name] then
				seen[name] = true
				table.insert(moves, { kind = "trump", name = name })
			end
		end
	end
	for _, move in ipairs(moves) do
		move.total = 0
	end
	local held = t.theirTrumps
	if held == nil then
		held = 2
	end
	-- My pass ends the round at once when he has passed and I have played no card since.
	local passesNow = (t.theirPassed == true and not t.reopened) and 1 or 0
	local goFor
	for _, name in ipairs(t.tableTheirs or {}) do
		if GO_FOR[name] then
			goFor = name
		end
	end
	for world = 1, worlds do
		if t.yield and world % 12 == 0 then
			t.yield()
		end
		-- The same deal for every move, so that they differ only by the move.
		seed = (world * 7919 + (Roll.salt or 0) * 104729 + sum(t.mine) * 31 + #unknown) % 2147483648
		local roll, pick = rnd() * weightSum, picks[#picks]
		for _, entry in ipairs(picks) do
			roll -= entry.weight
			if roll <= 0 then
				pick = entry
				break
			end
		end
		local hisTrumps = {}
		for _ = 1, math.min(held, 8) do
			table.insert(hisTrumps, BAG[math.floor(rnd() * #BAG) + 1])
		end
		local worldSeed = seed
		for _, move in ipairs(moves) do
			seed = worldSeed
			local W = {
				deck = {}, mine = copyList(t.mine), his = {}, hisDown = {},
				tblMine = {}, tblHis = copyList(t.tableTheirs or {}),
				trMine = copyList(t.trumps or {}), trHis = copyList(hisTrumps),
				livesMine = t.myDistance or 7, livesHis = t.theirDistance or 7,
				passes = passesNow, lastHis = t.theirPassed == true and "pass" or (t.theirPassed == false and "draw" or nil),
			}
			for _, card in ipairs(unknown) do
				W.deck[card] = true
			end
			for _, card in ipairs(pick.cards) do
				W.deck[card] = false
				table.insert(W.his, card)
				table.insert(W.hisDown, true)
			end
			for _, card in ipairs(t.theirs) do
				table.insert(W.his, card)
				table.insert(W.hisDown, false)
			end
			-- The bets and the target as they stand: kept as a base, with the cards on his
			-- side of the table still able to be removed. (My own table cards are folded in.)
			local hisUps, hisDowns = 0, 0
			for _, name in ipairs(W.tblHis) do
				hisUps += BET_UP[name] or 0
				hisDowns += BET_DOWN[name] or 0
			end
			-- t.myBet = base + his ups - my shields; t.theirBet = base + my ups - his shields.
			W.hisBase = (t.theirBet or 1) + hisDowns
			W.mineBase = (t.myBet or 1) - hisUps
			if t.target ~= 21 and not goFor then
				-- The changed target is my own card's doing.
				for name, value in pairs(GO_FOR) do
					if value == t.target then
						table.insert(W.tblMine, name)
					end
				end
			end
			if t.blessed and not table.find(W.tblHis, "Bless") then
				table.insert(W.tblMine, "Bless")
			end
			move.total += playout(W, move.name)
		end
	end
	-- A trump card kept is a trump card for a later round, which a single played-out round
	-- cannot see: the same price as the look-ahead asks before one is spent.
	local worthNow = Engine.utility(t)
	local stake = math.max(worthNow.win, -worthNow.lose)
	local scale = math.max(1, ((t.myBet or 1) + (t.theirBet or 1)) / 2)
	local price = (Roll.PRICE or 1) * math.max(0.25 * scale, 0.08 * stake)
	for _, move in ipairs(moves) do
		move.raw = move.total / worlds
		move.value = move.raw - (move.kind == "trump" and price or 0)
	end
	table.sort(moves, function(a, b)
		return a.value > b.value
	end)
	return moves, worlds
end


-- ── One reply deep, with the look-ahead as judge ─────────────────────────────────────────────
-- Playing whole rounds out by plain rules lost to the look-ahead (69% of simulated matches to
-- 75%): the plain rules are the weak part. So: my move, then HIS whole next turn with the trump
-- cards he may hold, then the look-ahead's own value of where that leaves me.
local leafMemo, leafCount = {}, 0
local function leafValue(W, t, hisAction, refreshed)
	local theirs, hidden = {}, 0
	for index = 1, #W.his do
		if W.hisDown[index] then
			hidden += 1
		else
			table.insert(theirs, W.his[index])
		end
	end
	local parts = { table.concat(W.mine, ","), table.concat(theirs, ","), hidden, targetOf(W), betOf(W, true), betOf(W, false), hisAction, refreshed and 1 or 0 }
	local key = table.concat(parts, "|")
	local known = leafMemo[key]
	if known then
		return known
	end
	local moves
	if not refreshed and t.moves then
		moves = table.clone(t.moves)
		local shown = 0
		for _, card in ipairs(theirs) do
			shown += card
		end
		table.insert(moves, { action = hisAction, visible = shown - (hisAction == "draw" and theirs[#theirs] or 0), target = targetOf(W), hidden = hidden })
	end
	local leaf = {
		cards = t.cards, target = targetOf(W), baseTarget = t.baseTarget, mine = W.mine, theirs = theirs, hidden = hidden,
		theirPassed = hisAction == "pass", myBet = betOf(W, true), theirBet = betOf(W, false),
		myDistance = W.livesMine, theirDistance = W.livesHis, blessed = (table.find(W.tblMine, "Bless") or table.find(W.tblHis, "Bless")) and true or false,
		moves = moves, soft = not refreshed and t.soft or nil, impossible = not refreshed and hidden == 1 and t.impossible or nil,
		reopened = false, theirTrumps = #W.trHis,
	}
	local value = Engine.advise(leaf).best.value
	leafMemo[key] = value
	leafCount += 1
	return value
end

local function buildWorld(t, unknown, pick, hisTrumps, passesNow, goFor)
	local W = {
		deck = {}, mine = copyList(t.mine), his = {}, hisDown = {},
		tblMine = {}, tblHis = copyList(t.tableTheirs or {}),
		trMine = copyList(t.trumps or {}), trHis = copyList(hisTrumps),
		livesMine = t.myDistance or 7, livesHis = t.theirDistance or 7,
		passes = passesNow, lastHis = t.theirPassed == true and "pass" or (t.theirPassed == false and "draw" or nil),
	}
	for _, card in ipairs(unknown) do
		W.deck[card] = true
	end
	for _, card in ipairs(pick.cards) do
		W.deck[card] = false
		table.insert(W.his, card)
		table.insert(W.hisDown, true)
	end
	for _, card in ipairs(t.theirs) do
		table.insert(W.his, card)
		table.insert(W.hisDown, false)
	end
	local hisUps, hisDowns = 0, 0
	for _, name in ipairs(W.tblHis) do
		hisUps += BET_UP[name] or 0
		hisDowns += BET_DOWN[name] or 0
	end
	W.hisBase = (t.theirBet or 1) + hisDowns
	W.mineBase = (t.myBet or 1) - hisUps
	if t.target ~= 21 and not goFor then
		for name, value in pairs(GO_FOR) do
			if value == t.target then
				table.insert(W.tblMine, name)
			end
		end
	end
	if t.blessed and not table.find(W.tblHis, "Bless") then
		table.insert(W.tblMine, "Bless")
	end
	return W
end

---My first moves rated one reply deep. A trump card is followed by the look-ahead's own
---draw-or-pass for the table it leaves. Returns the list best first, as Roll.rate.
function Roll.reply(t, allowTrumps)
	local worlds = Roll.REPLY_WORLDS or 40
	leafMemo, leafCount = {}, 0
	local unknown = Engine.candidates(t)
	local hiddenCount = t.hidden or 1
	local picks = {}
	if hiddenCount == 1 then
		for _, entry in ipairs(Engine.hiddenOdds(t)) do
			table.insert(picks, { cards = { entry.card }, weight = entry.weight })
		end
	elseif hiddenCount >= 2 then
		local fullMask = 0
		for _, card in ipairs(unknown) do
			fullMask += bit(card)
		end
		for i = 1, #unknown do
			for j = i + 1, #unknown do
				table.insert(picks, { cards = { unknown[i], unknown[j] }, weight = pairWeight(t, unknown[i], unknown[j], fullMask) })
			end
		end
	end
	if #picks == 0 then
		picks = { { cards = {}, weight = 1 } }
	end
	local weightSum = 0
	for _, entry in ipairs(picks) do
		weightSum += entry.weight
	end
	local moves = { { kind = "pass", name = "pass" } }
	if sum(t.mine) <= t.target then
		table.insert(moves, { kind = "draw", name = "draw" })
	end
	if allowTrumps then
		local seen = {}
		for _, name in ipairs(t.trumps or {}) do
			if not seen[name] then
				seen[name] = true
				table.insert(moves, { kind = "trump", name = name })
			end
		end
	end
	for _, move in ipairs(moves) do
		move.total = 0
	end
	local held = t.theirTrumps
	if held == nil then
		held = 2
	end
	local passesNow = (t.theirPassed == true and not t.reopened) and 1 or 0
	local goFor
	for _, name in ipairs(t.tableTheirs or {}) do
		if GO_FOR[name] then
			goFor = name
		end
	end
	for world = 1, worlds do
		if t.yield and world % 4 == 0 then
			t.yield()
		end
		seed = (world * 7919 + (Roll.salt or 0) * 104729 + sum(t.mine) * 31 + #unknown) % 2147483648
		local roll, pick = rnd() * weightSum, picks[#picks]
		for _, entry in ipairs(picks) do
			roll -= entry.weight
			if roll <= 0 then
				pick = entry
				break
			end
		end
		local hisTrumps = {}
		for _ = 1, math.min(held, 8) do
			table.insert(hisTrumps, BAG[math.floor(rnd() * #BAG) + 1])
		end
		local worldSeed = seed
		for _, move in ipairs(moves) do
			seed = worldSeed
			local W = buildWorld(t, unknown, pick, hisTrumps, passesNow, goFor)
			local action = move.name
			if move.kind == "trump" then
				trump(W, true, move.name)
				-- Then the look-ahead's draw or pass on the table the card leaves (as I see it).
				local theirs, hidden = {}, 0
				for index = 1, #W.his do
					if W.hisDown[index] then
						hidden += 1
					else
						table.insert(theirs, W.his[index])
					end
				end
				local after = {
					cards = t.cards, target = targetOf(W), baseTarget = t.baseTarget, mine = W.mine, theirs = theirs, hidden = hidden,
					theirPassed = t.theirPassed, myBet = betOf(W, true), theirBet = betOf(W, false), myDistance = W.livesMine, theirDistance = W.livesHis,
					blessed = (table.find(W.tblMine, "Bless") or table.find(W.tblHis, "Bless")) and true or false,
					moves = t.moves, soft = t.soft, impossible = hidden == 1 and t.impossible or nil, reopened = true, theirTrumps = #W.trHis,
				}
				local key = "a|" .. table.concat(W.mine, ",") .. "|" .. table.concat(theirs, ",") .. "|" .. hidden .. "|" .. after.target .. "|" .. after.myBet .. "|" .. after.theirBet
				local known = leafMemo[key]
				if not known then
					known = Engine.advise(after).move
					leafMemo[key] = known
				end
				action = known
				if action == "draw" and sumOf(W.mine) > targetOf(W) then
					action = "pass"
				end
			end
			local value
			W.lastMine = action
			if action == "draw" then
				drawCard(W, true, false)
				W.passes = 0
			else
				W.passes += 1
			end
			if W.passes >= 2 then
				value = worth(W)
			else
				local hisCards, hisTable = #W.his, #W.trHis
				local hadRefresh = table.find(W.trHis, "Refresh") ~= nil
				local reply = hisTurn(W)
				local refreshed = hadRefresh and table.find(W.trHis, "Refresh") == nil
				W.lastHis = reply
				if reply == "draw" then
					drawCard(W, false, false)
					W.passes = 0
				else
					W.passes += 1
				end
				if W.passes >= 2 then
					value = worth(W)
				else
					value = leafValue(W, t, reply, refreshed)
				end
			end
			move.total += value
		end
	end
	local worthNow = Engine.utility(t)
	local stake = math.max(worthNow.win, -worthNow.lose)
	local scale = math.max(1, ((t.myBet or 1) + (t.theirBet or 1)) / 2)
	local price = (Roll.PRICE or 1) * math.max(0.25 * scale, 0.08 * stake)
	for _, move in ipairs(moves) do
		move.raw = move.total / worlds
		move.value = move.raw - (move.kind == "trump" and price or 0)
	end
	table.sort(moves, function(a, b)
		return a.value > b.value
	end)
	return moves, worlds, leafCount
end

---Draw, pass or a trump card: the best first move by played-out rounds, with the look-ahead's
---own figures alongside for the panel.
function Roll.advise(t, allowTrumps)
	local base = Engine.advise(t)
	local moves = Roll.rate(t, allowTrumps)
	return { moves = moves, best = moves[1], base = base }
end

return Engine
