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
---How likely the BOT is to play a card with this much room left to the target, against the
---likeliest case as 1 (from 171 logged matches). "over" is a hand past the target, "far" 8
---or more short, "rest" anything not listed.
local RAISE_TELL = { [0] = 1, 0.7, 0.5, 0.5, 0.2, 0.07, over = 0.05, far = 0.03, rest = 0.03 }
local SHIELD_TELL = { over = 1, far = 0.15, rest = 0.05 }
Engine.BOT_TELL = {
	["One-up"] = RAISE_TELL, ["Two-up"] = RAISE_TELL, ["Bloodshed"] = RAISE_TELL,
	["Shield"] = SHIELD_TELL, ["Shield+"] = SHIELD_TELL,
	number = { [0] = 1, 0.4, 0.2, over = 0.02, far = 0.06, rest = 0.06 },
}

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
-- The game's draw weights for trump cards (ReplicatedStorage Trumps module, the same numbers
-- as the percentages on its card list: weight / 38.45).
Engine.TRUMP_WEIGHT = {
	Hush = 2.5, Shield = 2.5, ["Perfect Draw"] = 2.5, Remove = 2.5, Return = 2.5, ["One-up"] = 2.5,
	["Shield+"] = 2, ["Two-up"] = 2, Refresh = 2, Bloodshed = 2,
	Reincarnation = 1.5, Friendship = 1.5, ["Go for 17"] = 1.5, ["Go for 24"] = 1.5, ["Go for 27"] = 1.5,
	Destroy = 1, Exchange = 1, Disservice = 1, Bless = 0.75,
	["2-Card"] = 0.7, ["3-Card"] = 0.7, ["4-Card"] = 0.7, ["5-Card"] = 0.7, ["6-Card"] = 0.7, ["7-Card"] = 0.7,
}

function Engine.utility(t)
	local myBet, theirBet = math.max(t.myBet or 1, 0), math.max(t.theirBet or 1, 0)
	local myLeft, theirLeft = t.myDistance or 99, t.theirDistance or 99
	-- What is really taken: no more than is left. Ending the game counts three times over.
	-- With Bless on the table nobody dies: a round that would have killed the loser takes
	-- nothing from him. (I first modelled it as "left on one life" from a log line I had not
	-- checked Bless was even played in. The user: "bless just negates the whole game if the
	-- loser is going to die. not bring me down to 1 life.")
	local win, lose = math.max(math.min(theirBet, theirLeft), 0.25), -math.max(math.min(myBet, myLeft), 0.25)
	if t.blessed then
		if theirLeft - theirBet <= 0 then
			win = 0.25
		end
		if myLeft - myBet <= 0 then
			lose = -0.05
		end
	end
	if t.plainWin then
		if not t.blessed and myLeft - myBet <= 0 then
			lose *= 3
		end
	elseif not t.blessed then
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
				-- Nobody can draw once over the target, so a draw he chose rules out every
				-- card that had him over it. (USER: "she drew which means she had to have
				-- had a 1. since she couldn't have drawn with a 7 or 8". 1,116 draws of mine
				-- in the log, none made from over the target.)
				if move.action == "draw" and move.chosen and move.visible + card > move.target then
					return 0.0005
				end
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
	-- Hard facts about the two cards together (his Perfect Draw). Almost nothing, not nothing,
	-- so that a wrong rule cannot leave him with no possible hand.
	for _, rule in ipairs(t.pairRules or {}) do
		if not rule(a, b) then
			return 0.0005
		end
	end
	if not t.moves or #t.moves == 0 then
		return 1
	end
	local hisView = fullMask - bit(a) - bit(b) + (t.mine[1] and bit(t.mine[1]) or 0)
	local late, earlyA, earlyB = 1, 1, 1
	for _, move in ipairs(t.moves) do
		local function fits(total)
			if move.action == "draw" and move.chosen and total > move.target then
				return 0.0005
			end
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
	-- When no card left can take me over and the two moves come out level, draw. The
	-- look-ahead rates an early pass the same as a draw because it expects to draw later; if
	-- he passes too, the round ends on that hand. (Advice on 10 against his 1 + ? was PASS,
	-- 0.976 against 0.966. The user: "they could have had 10 or 11 and they would have won".)
	if best == "pass" and draw and pass then
		local total, safe = sum(t.mine), true
		for _, card in ipairs(Engine.candidates(t)) do
			if total + card > t.target then
				safe = false
				break
			end
		end
		local stake = math.max((t.myBet or 1) + (t.theirBet or 1), 2) / 2
		if safe and draw.value > pass.value - 0.08 * stake then
			best = "draw"
		end
	end
	-- (t21-7 forced a draw whenever no card could take me over, and on near ties. Against the
	-- logged opponent in 700 simulated matches that did nothing for the result and lost a
	-- little more per round; the look-ahead's own choice stands again.)
	-- The figures are for the cards alone: what he could still do with a trump card is not in
	-- them. `final` says whether my pass is the showdown (then nothing more can happen).
	-- (t21-10 took a flat share off every figure for his trump cards. On a hand that could not
	-- lose by the cards it then read "lose 31%", and the user rightly asked how. The cards'
	-- own figure is shown again, with a line saying what it leaves out.)
	local final = t.theirPassed == true and not t.reopened
	return { move = best, pass = pass, draw = draw, best = best == "draw" and draw or pass, final = final }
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

---Cards that draw trump cards for me, and how many.
Engine.DRAWS_TRUMP = { Bloodshed = 1, Reincarnation = 1, Friendship = 2 }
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
	if not base.best then
		base.best = { win = 0, draw = 0, lose = 1, value = Engine.utility(t).lose }
		base.pass = base.pass or base.best
		return {}, base
	end
	local baseValue = base.best.value
	local scale = math.max(1, ((t.myBet or 1) + (t.theirBet or 1)) / 2)
	local unknown = Engine.candidates(t)
	local odds = Engine.hiddenOdds(t)
	local hiddenChance = {}
	for _, entry in ipairs(odds) do
		hiddenChance[entry.card] = (t.hidden or 1) >= 1 and entry.chance or 0
	end
	local mine = sum(t.mine)
	local lastResult
	local function value(changed)
		if t.yield then
			t.yield()
		end
		-- Any trump card of mine gives him another turn.
		changed.reopened = true
		-- (No result when the changed table leaves his face-down card nothing to be.)
		lastResult = Engine.advise(changed).best or base.best
		return lastResult.value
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
	-- A loss that ends the game takes the cards with it: holding them back is worth little
	-- then. (2 lives, bet 6, 16 against his 20: Remove stayed in hand and the match was lost.)
	-- (First a flat x0.3, which made the cards nearly free: three Removes went in one round
	-- at 20-30% to lose, on a hand of his that was still drawing. Now by the chance of
	-- losing itself.)
	local fatal = not t.blessed and (t.myDistance or 99) - (t.myBet or 1) <= 0
	local function keep(share)
		local cost = math.max(share * scale, 0.08 * stake)
		return fatal and cost * (1 - 0.8 * base.best.lose) or cost
	end
	-- (t21-6 held bet cards back until he had passed, on the belief that my pass would then
	-- end the round. It does not: the card itself gives him another turn, so the wait bought
	-- nothing and cost the showdown. The worth of each card now carries that extra turn.)
	local betsNow, savesNow = true, true
	-- No shield while he cannot beat my hand without drawing again: if he passes I have won,
	-- and if he draws or plays a card I get another turn to decide with more to go on. (On 19
	-- against his 1 + ? a Shield was advised on the first turn for an 18% chance of losing.
	-- The user: "there was no need to shield?")
	if not t.theirPassed and mine <= t.target and (t.hidden or 1) == 1 then
		local reach = 0
		for _, card in ipairs(Engine.possible(t)) do
			reach = math.max(reach, card)
		end
		local theirBest = sum(t.theirs) + reach
		if theirBest < mine then
			savesNow = false
		end
	end
	for _, name in ipairs(t.trumps or {}) do
		if not seen[name] then
			seen[name] = true
			local gain, why
			lastResult = nil
			local number = tonumber(name:match("^(%d)%-Card$"))
			if number then
				local inDeck = table.find(unknown, number) and (1 - (hiddenChance[number] or 0)) or 0
				if inDeck > 0 and mine + number <= t.target then
					gain = inDeck * (value(with(t, { mine = appended(t.mine, number) })) - baseValue) - keep(0.2)
					why = ("takes the %d: your total becomes %d of %d"):format(number, mine + number, t.target)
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
					why = ("best card left, most likely the %d: your total becomes %d of %d"):format(pick, mine + pick, t.target)
				end
			elseif name == "Return" then
				-- Only for a card that has spoilt the hand: one that put me over, or one
				-- that left no card in the deck able to fit. While a draw can still help,
				-- the draw is the play. (After a Refresh to 6 + 2 with the target at 27 it
				-- returned the 2 and drew again: a card spent on a difference that was only
				-- noise in the look-ahead. The user: "why did it play return right after a
				-- refresh?")
				local stuck = mine > t.target
				if not stuck then
					stuck = true
					for _, card in ipairs(unknown) do
						if mine + card <= t.target and (hiddenChance[card] or 0) < 0.995 then
							stuck = false
							break
						end
					end
				end
				if #t.mine >= 2 and stuck then
					gain = value(with(t, { mine = withoutLast(t.mine) })) - baseValue - keep(0.3)
					why = ("puts my %d back"):format(t.mine[#t.mine])
				end
			elseif name == "Remove" then
				-- Kept for a hand of his that is standing, or one that is beating me. While
				-- he is still drawing, taking a card off him only makes him draw another.
				-- (All three Removes went on his 12 and 13; he then reached 21 with none
				-- left to answer it.)
				if #t.theirs >= 1 and (t.theirPassed or base.best.lose >= 0.5) then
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
				-- (Not a Shield+ for a single life while lives are plentiful: it takes two off a
				-- bigger bet later. It was suggested on a bet of 1 with 7 lives.)
				local cut = math.min(BET_DOWN[name], t.myBet or 1)
				local wasted = cut < BET_DOWN[name] and (t.myDistance or 99) - (t.myBet or 1) >= 3
				if passing and savesNow and (t.myBet or 1) > 0 and not wasted then
					-- (One bet for both in some rooms: a shield then lowers what a win takes too.)
					gain = value(with(t, { myBet = (t.myBet or 1) - cut, theirBet = t.sharedBet and math.max(0, (t.theirBet or 1) - cut) or t.theirBet })) - baseValue - 0.45 * cut
					why = ("I lose this %d%% of the time; my bet drops by %d"):format(base.best.lose * 100 + 0.5, cut)
				end
				-- Several shields together: one alone may leave the bet still big enough to
				-- end the game, so it rates as worthless, while all of them would not. (Bet
				-- 6 with 3 lives, 58% to lose, four shields in hand: the advice was to pass.
				-- The user: "if i used all my shields there i would have been good?")
				-- (Cards are worth nothing once the game is lost, so their cost is counted
				-- only for the share of the time I would have lived anyway. With 1 life, a
				-- bet of 6 and a certain loss, four shields were held back as too dear.)
				local lives, bet = t.myDistance or 99, t.myBet or 1
				-- Only before a pass: after a draw of mine the round cannot end before I move
				-- again, so the shields can wait until the hand is known. (On 4 with a draw
				-- coming it said Shield first; the user: "it's better to just draw first?
				-- and then if i'm going to lose i can shield?")
				if passing and savesNow and bet > 0 and lives - bet <= 0 and not t.blessed and base.best.lose > 0.15 then
					local sizes = {}
					for _, held in ipairs(t.trumps or {}) do
						if BET_DOWN[held] then
							table.insert(sizes, BET_DOWN[held])
						end
					end
					table.sort(sizes, function(x, y)
						return x > y
					end)
					local off, used = 0, 0
					for _, size in ipairs(sizes) do
						if bet - off < lives then
							break
						end
						off += size
						used += 1
					end
					off = math.min(off, bet)
					if bet - off < lives and used >= 1 and BET_DOWN[name] >= sizes[used] then
						local together = (value(with(t, { myBet = bet - off, theirBet = t.sharedBet and math.max(0, (t.theirBet or 1) - off) or t.theirBet })) - baseValue - 0.45 * off * (1 - base.best.lose)) / used
						if together > (gain or 0) then
							gain = together
							why = ("I lose this %d%% of the time, and that would end the game; %s the bet under my lives"):format(base.best.lose * 100 + 0.5, used > 1 and (used .. " shields together bring") or "this brings")
						end
					end
				end
			elseif BET_UP[name] then
				if passing and betsNow then
					local up = BET_UP[name]
					-- (plainWin: a raise is not rated up for making the win end the game.
					-- On 20 at "84%" it played Two-up against five trump cards because a
					-- win at the higher bet would have been the last; he turned the round
					-- and it cost 5 lives where it would have cost 3.)
					local raised = { theirBet = (t.theirBet or 1) + up, plainWin = true }
					if t.sharedBet then
						raised.myBet = (t.myBet or 1) + up
					end
					-- t21-52. USER, after the review of 382 matches: "against the bot it should go
					-- for money. against anyone else it should go for the win". The logs: 924 raise
					-- cards dealt, 91 played; and at every pass made at a stated 90%+ the round
					-- was then lost only 6% of the time (80-89%: 12%), three to six times less
					-- often than the doubt below assumes. But a won match against the bot pays by
					-- how long it lasts (about 4.66$ a second less 287$), so ending it sooner
					-- earns less: against the bot nothing changes. Against a person (t.forWin)
					-- the raise costs less to spend and the doubt is cut to what the logs show.
					-- Those rates were measured against the bot; a person may turn rounds round
					-- more often, so this is the first setting, to be checked against real games.
					local spend = t.forWin and 0.25 or 0.6
					gain = value(with(t, raised)) - baseValue - spend * up + (name == "Bloodshed" and 0.1 or 0)
					-- The cards' own chance leaves out his trump cards, and a raise is the bet
					-- that they stay unused. He always gets a turn after a card of mine, so take
					-- off the wins he can turn round. A player who is over the target uses whatever he holds.
					-- (17 against his 23 + ? read "win 100%"; two One-ups went on, he played
					-- Go for 24 and the round cost 4 lives where it would have cost 2.)
					do
						local held = t.theirTrumps
						if held == nil then
							held = 2
						end
						-- How likely one of his cards is the kind he needs, from the game's own
						-- draw weights (Engine.TRUMP_WEIGHT). Over the target he needs a way
						-- back: a higher Go for, Return, Refresh or Exchange. Otherwise he
						-- needs an attack, and those work about four times in ten.
						local over = sum(t.theirs) > t.target
						local share, all = 0, 0
						for card, weight in pairs(Engine.TRUMP_WEIGHT) do
							all += weight
							local goal = GO_FOR[card]
							if over then
								if (goal and goal > t.target) or card == "Return" or card == "Refresh" or card == "Exchange" then
									share += weight
								end
							elseif (goal and goal ~= t.target) or card == "Remove" or card == "Exchange" or card == "Disservice" or card == "Perfect Draw" or card:find("%-Card$") then
								share += weight
							end
						end
						share /= all
						local has = 1 - (1 - share) ^ math.min(held, 10)
						local turned = held <= 0 and 0 or (over and has or 0.4 * has)
						gain -= (t.sharedBet and 2 or 1) * up * turned * base.best.win * (Engine.BET_DOUBT or 1) * (t.forWin and 0.3 or 1)
					end
					why = ("I win this %d%% of the time; their bet goes up by %d"):format(base.best.win * 100 + 0.5, BET_UP[name])
				end
			elseif name == "Bless" then
				if passing and savesNow and not t.blessed and (t.myDistance or 99) - (t.myBet or 1) <= 0 then
					gain = value(with(t, { blessed = true })) - baseValue - 0.5 * scale * (1 - base.best.lose)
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
					-- Two new cards from the deck with my own cards shuffled back in. Every
					-- pair is weighed (a thinned sample once there are many). (The old sample
					-- of a third of the pairs, drawn without my own cards, was rough enough to
					-- rate "Refresh now" level with "draw, and Refresh only if that goes
					-- over"; the user asked why it did not draw first.)
					local pool = table.clone(unknown)
					for _, card in ipairs(t.mine) do
						table.insert(pool, card)
					end
					local step = #pool > 8 and 2 or 1
					local total, count, index = 0, 0, 0
					for i = 1, #pool do
						for j = i + 1, #pool do
							index += 1
							local weight = (1 - (hiddenChance[pool[i]] or 0)) * (1 - (hiddenChance[pool[j]] or 0))
							if index % step == 0 and weight > 0 then
								total += weight * value(with(t, { mine = { pool[i], pool[j] } }))
								count += weight
							end
						end
					end
					if count > 0 then
						gain = total / count - baseValue - keep(0.3)
						why = "my hand is poor; two new cards"
					end
				end
			elseif name == "Friendship" then
				-- Two more trump cards for BOTH players: only when I am losing as it stands.
				-- Ahead, it hands him two more ways to turn the round. (t21-18 played it
				-- whenever he still had a turn; the user: "why would i do that when i'm
				-- winning", and the simulator had it slightly worse too.)
				if base.best.lose > base.best.win + 0.1 then
					gain = 0.3
					why = "I am behind; two more trump cards each"
				end
			end
			if gain then
				table.insert(rated, { name = name, gain = gain, why = why, result = lastResult })
			end
		end
	end
	-- Cards that change the hands go before cards that change the bet: the bet is only worth
	-- touching once it is known what the changed table looks like. (Advice was Shield+ and
	-- then Remove. The user: "why not remove and pass. then see what they do. if it's still
	-- losing then shield+?")
	do
		local changer = false
		for _, entry in ipairs(rated) do
			if entry.gain > 0 and not (BET_DOWN[entry.name] or BET_UP[entry.name] or entry.name == "Bless" or entry.name == "Friendship") then
				changer = true
			end
		end
		if changer and Engine.CHANGE_FIRST ~= false then
			for _, entry in ipairs(rated) do
				if BET_DOWN[entry.name] or BET_UP[entry.name] then
					entry.gain = math.min(entry.gain, -0.01)
				end
			end
		end
	end
	-- Draw first, play the card after. A card that fixes or finishes a hand is worth most once
	-- my next card is known: he gets the same turns either way, and I choose with the card in
	-- hand. (Holding Go for 24 and Go for 27 on 14, the advice was to play Go for 27 at once;
	-- the user drew, got a 10, played Go for 24 and won. On 9 it said Perfect Draw for 20; a
	-- plain draw first and then Perfect Draw makes 21.)
	if Engine.DRAW_FIRST ~= false and not t.noDrawFirst and base.draw and mine <= t.target and #rated > 0 then
		table.sort(rated, function(a, b)
			return a.gain > b.gain
		end)
		local topGain = math.max(rated[1].gain, 0)
		local win, tie, lose, total, count = 0, 0, 0, 0, 0
		local kept = {}
		for _, card in ipairs(unknown) do
			local weight = 1 - (hiddenChance[card] or 0)
			if weight > 0 then
				local after = with(t, { mine = appended(t.mine, card), reopened = true, noDrawFirst = true })
				local laterRated, laterBase = Engine.rateTrumps(after)
				local best, worth = laterBase.best, laterBase.best.value
				-- Only a card that changes the hands or the target counts as a reason to draw
				-- first. A bet card does not: "draw, and raise if it lands" is a gamble,
				-- not a rescue. (On 23 of 27 it drew at 48% to win where passing was 58%,
				-- because a lucky card would have let it play Two-up; the 8 came, and the
				-- round cost 5 lives.)
				local top
				for _, entry in ipairs(laterRated) do
					if not (BET_UP[entry.name] or BET_DOWN[entry.name] or entry.name == "Bless" or entry.name == "Friendship") then
						top = entry
						break
					end
				end
				if top and top.gain > 0 then
					worth += top.gain
					best = top.result or best
					kept[top.name] = (kept[top.name] or 0) + weight
				end
				win += weight * best.win
				tie += weight * best.draw
				lose += weight * best.lose
				total += weight * worth
				count += weight
			end
		end
		-- Only when some card can still fit, and by a real margin. (On 18 with only 5, 6, 8
		-- and 9 left it said "DRAW; keep Refresh for after": every card went over, so the
		-- draw could do nothing; the two estimates differed by rounding. The user: "no card
		-- in the deck keeps me under 21. there's no point?")
		local canFit = false
		for _, card in ipairs(unknown) do
			if mine + card <= t.target and (hiddenChance[card] or 0) < 0.995 then
				canFit = true
				break
			end
		end
		if canFit and count > 0 and next(kept) and total / count > baseValue + topGain + 0.03 * scale then
			local first = { win = win / count, draw = tie / count, lose = lose / count, value = total / count }
			local names = {}
			for name in pairs(kept) do
				table.insert(names, name)
			end
			table.sort(names, function(a, b)
				return kept[a] > kept[b]
			end)
			-- Every card was rated against not drawing.
			for _, entry in ipairs(rated) do
				entry.gain -= first.value - baseValue
			end
			base = { move = "draw", pass = base.pass, draw = first, best = first, final = base.final, drawFirst = names }
		end
	end
	-- Nothing to lose: the round ends the match as it stands and no card in hand changes
	-- that, so a card that draws a new trump card is a free roll at one that does (Return,
	-- Destroy, a Go for card, Refresh). The bet no longer matters. (USER, out on his last
	-- life at 19 against a target of 17 holding Bloodshed, told to pass: "i could have used
	-- bloodshed and gotten another trump card to maybe change the outcome?")
	-- A raise is a bet on winning: never while I am not the favourite. (Any card of mine
	-- gives him another turn, and a hand that might still draw and go over made a raise on
	-- a round rated 0% to win look like a gain.)
	if base.best.win < 0.5 then
		for _, entry in ipairs(rated) do
			if BET_UP[entry.name] then
				entry.gain = math.min(entry.gain, -0.01)
			end
		end
	end
	if fatal and base.best.lose >= 0.85 then
		local top, seen = 0, {}
		-- Shields only count if all of them together bring the bet under what I have left.
		local cut = 0
		for _, name in ipairs(t.trumps or {}) do
			cut += BET_DOWN[name] or 0
		end
		local saves = (t.myBet or 1) - cut < (t.myDistance or 99)
		for _, entry in ipairs(rated) do
			if BET_DOWN[entry.name] and not saves then
				entry.gain = math.min(entry.gain, -0.01)
			end
			top = math.max(top, entry.gain)
			seen[entry.name] = entry
		end
		if top <= 0 then
			for _, name in ipairs(t.trumps or {}) do
				local draws = Engine.DRAWS_TRUMP[name]
				if draws then
					local entry = seen[name]
					if not entry then
						entry = { name = name }
						seen[name] = entry
						table.insert(rated, entry)
					end
					entry.gain = 0.05 * draws
					entry.why = "this round ends the match as it stands; a new trump card is the only way out"
				end
			end
		end
	end
	table.sort(rated, function(a, b)
		return a.gain > b.gain
	end)
	return rated, base
end

return Engine
