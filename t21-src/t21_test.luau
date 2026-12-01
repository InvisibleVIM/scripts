local Engine = require("./t21_engine")
local cards = {1,2,3,4,5,6,7,8,9,10,11}
local function show(name, t)
	local a = Engine.advise(t)
	local function f(r) if not r then return "n/a" end return string.format("win %.0f%% draw %.0f%% lose %.0f%% (value %.2f)", r.win*100, r.draw*100, r.lose*100, r.value) end
	print(name, "->", a.move:upper(), "| pass:", f(a.pass), "| draw:", f(a.draw))
end
local t0 = os.clock()
-- the round from the log: me 3(h)+5, opp ? + 2, opp to move first... my turn with 8
show("me 8 vs ?+2", { cards = cards, target = 21, mine = {3,5}, theirs = {2}, hidden = 1, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
show("me 19 vs ?+11 (opp drew)", { cards = cards, target = 21, mine = {3,5,11}, theirs = {2,1,8}, hidden = 1, theirPassed = false, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
show("me 19 vs ?+11 (opp passed)", { cards = cards, target = 21, mine = {3,5,11}, theirs = {2,1,8}, hidden = 1, theirPassed = true, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
show("me 14 vs ?+10", { cards = cards, target = 21, mine = {4,10}, theirs = {9}, hidden = 1, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
show("me 16 vs ?+6 passed", { cards = cards, target = 21, mine = {10,6}, theirs = {7}, hidden = 1, theirPassed = true, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
show("me 25 target 27 vs ?+18", { cards = cards, target = 27, mine = {5,7,1,8,4}, theirs = {6,10,2}, hidden = 1, theirPassed = true, myBet = 2, theirBet = 2, myDistance = 3, theirDistance = 5 })
show("lethal: me 15 vs ?+9, my distance 1", { cards = cards, target = 21, mine = {7,8}, theirs = {9}, hidden = 1, myBet = 1, theirBet = 1, myDistance = 1, theirDistance = 7 })
for _, e in ipairs(Engine.hiddenOdds({ cards = cards, target = 27, mine = {5,7,1,8,4}, theirs = {6,10,2}, hidden = 1, theirPassed = true })) do print("hidden", e.card, string.format("%.0f%%", e.chance*100), "total", e.total) end
print(string.format("%.3fs", os.clock() - t0))
local function trumps(name, t)
	local t1 = os.clock()
	local rated, base = Engine.rateTrumps(t)
	print(name, "base", base.move, string.format("%.2f", base.best.value))
	for _, r in ipairs(rated) do print("   ", r.name, string.format("%+.2f", r.gain), r.why) end
	print(string.format("    %.3fs", os.clock() - t1))
end
local all = {"One-up","Two-up","Shield","Shield+","Remove","Return","Exchange","Destroy","2-Card","3-Card","4-Card","5-Card","6-Card","7-Card","Perfect Draw","Go for 17","Go for 24","Go for 27","Hush","Bless","Reincarnation","Friendship","Bloodshed","Disservice","Refresh"}
trumps("bust 24 vs ?+17 passed", { cards = cards, target = 21, baseTarget = 21, mine = {7,3,4,10}, theirs = {9,8}, hidden = 1, theirPassed = true, myBet = 3, theirBet = 3, myDistance = 4, theirDistance = 7, trumps = all, tableTheirs = {"One-up"} })
trumps("me 14 vs ?+9", { cards = cards, target = 21, baseTarget = 21, mine = {4,10}, theirs = {9}, hidden = 1, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7, trumps = all, tableTheirs = {} })
trumps("me 20 vs ?+12 passed", { cards = cards, target = 21, baseTarget = 21, mine = {9,11}, theirs = {3,4,5}, hidden = 1, theirPassed = true, myBet = 3, theirBet = 3, myDistance = 7, theirDistance = 1, trumps = all, tableTheirs = {} })
print("---- t21-6")
local base = { cards = cards, target = 21, baseTarget = 21, mine = {9,11}, theirs = {3}, hidden = 1, myBet = 3, theirBet = 3, myDistance = 7, theirDistance = 7, trumps = {"Two-up","One-up","Shield","Bless","Bloodshed"}, tableTheirs = {} }
print("theyPassNext, he shows 3, not passed:", string.format("%.2f", Engine.theyPassNext(base)))
trumps("me 20 vs ?+3, he has not passed (hold bets)", base)
local late = table.clone(base); late.theirs = {3,4,5}; late.theirPassed = true
print("theyPassNext, passed:", Engine.theyPassNext(late))
trumps("me 20 vs ?+12, he passed (bets go down)", late)
local mid = table.clone(base); mid.theirs = {3,10,5}; mid.theirPassed = false
print("theyPassNext, he shows 18:", string.format("%.2f", Engine.theyPassNext(mid)))
trumps("me 20 vs ?+18, he drew (likely to pass)", mid)
local dying = { cards = cards, target = 21, baseTarget = 21, mine = {9,8}, theirs = {3}, hidden = 1, myBet = 3, theirBet = 3, myDistance = 2, theirDistance = 7, trumps = {"Shield","Bless","Two-up"}, tableTheirs = {} }
print("theyPassNext dying:", string.format("%.2f", Engine.theyPassNext(dying)), Engine.advise(dying).move)
trumps("me 17 vs ?+3, a loss kills me", dying)
-- learned opponent: always draws 4 short of the target, never passes there
local before = Engine.opponentDraws(17, 21, 2^11 - 1, cards)
Engine.learned = { draw = { [4] = 20 }, pass = {} }
print("opponentDraws at 17:", string.format("%.2f -> %.2f", before, Engine.opponentDraws(17, 21, 2^11 - 1, cards)))
show("me 19 vs ?+11 after he drew, learned drawer", { cards = cards, target = 21, mine = {3,5,11}, theirs = {2,1,8}, hidden = 1, theirPassed = false, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
Engine.learned = nil
show("999 card", { cards = cards, target = 17, mine = {10,4,2}, theirs = {7,8,999}, hidden = 1, theirPassed = false, myBet = 5, theirBet = 4, myDistance = 7, theirDistance = 7 })
show("known hidden 2: me 17 vs [2]+16", { cards = cards, target = 21, mine = {9,6,2}, theirs = {3,8,5}, hidden = 1, theirPassed = false, impossible = {[1]=true,[4]=true,[7]=true,[10]=true,[11]=true}, myBet = 2, theirBet = 3, myDistance = 7, theirDistance = 6 })
print("---- t21-7")
local lost = { cards = cards, target = 21, mine = {11,6}, theirs = {5,4,3,7}, hidden = 1, theirPassed = false, myBet = 6, theirBet = 6, myDistance = 3, theirDistance = 7 }
show("lost round, last move only", lost)
local withMoves = table.clone(lost); withMoves.moves = { {action="draw", visible=5, target=21}, {action="draw", visible=9, target=21}, {action="draw", visible=12, target=21} }
show("lost round, all his moves", withMoves)
for _, e in ipairs(Engine.hiddenOdds(withMoves)) do print("   hidden", e.card, string.format("%.0f%%", e.chance*100), "total", e.total) end
local ret = { cards = cards, target = 24, mine = {7,1,6,4}, theirs = {5,10,2}, hidden = 1, theirPassed = true, myBet = 2, theirBet = 2, myDistance = 7, theirDistance = 6,
	moves = { {action="draw", visible=5, target=21}, {action="draw", visible=15, target=24}, {action="draw", visible=17, target=24}, {action="pass", visible=17, target=24} }, soft = { [8] = 0.15, [9] = 0.15, [11] = 0.15 } }
show("his Return then pass (he held 20)", ret)
for _, e in ipairs(Engine.hiddenOdds(ret)) do print("   hidden", e.card, string.format("%.0f%%", e.chance*100), "total", e.total) end
show("15 under 27, he shows 8", { cards = cards, target = 27, mine = {10,5}, theirs = {8}, hidden = 1, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
show("6 vs 1", { cards = cards, target = 21, mine = {2,4}, theirs = {1}, hidden = 1, myBet = 4, theirBet = 4, myDistance = 6, theirDistance = 7 })
show("11 vs 1", { cards = cards, target = 21, mine = {4,7}, theirs = {1}, hidden = 1, myBet = 2, theirBet = 2, myDistance = 7, theirDistance = 5 })
show("12 vs 2", { cards = cards, target = 21, mine = {7,5}, theirs = {2}, hidden = 1, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
show("10 vs ?+1, he passed (stay put? no: cannot bust)", { cards = cards, target = 21, mine = {8,2}, theirs = {1}, hidden = 1, theirPassed = true, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7 })
trumps("early Go for: 15 vs ?+8", { cards = cards, target = 21, baseTarget = 21, mine = {10,5}, theirs = {8}, hidden = 1, myBet = 1, theirBet = 1, myDistance = 7, theirDistance = 7, trumps = {"Go for 27","Go for 17","Go for 24"}, tableTheirs = {} })
trumps("bust 22 vs ?+16: rescue", { cards = cards, target = 21, baseTarget = 21, mine = {3,8,11}, theirs = {10,6}, hidden = 1, theirPassed = false, myBet = 3, theirBet = 3, myDistance = 5, theirDistance = 7, trumps = {"Go for 27","Go for 24"}, tableTheirs = {} })
print("---- t21-8")
local ex = { cards = cards, target = 21, baseTarget = 21, mine = {1,7,2}, theirs = {10}, hidden = 1, theirPassed = true, myBet = 5, theirBet = 5, myDistance = 5, theirDistance = 3, trumps = {"Exchange","Return","Two-up"}, tableTheirs = {},
	moves = { {action="pass", visible=10, target=21} } }
trumps("the lost Exchange: 10 vs ?+10, he passed", ex)
local ahead = { cards = cards, target = 21, baseTarget = 21, mine = {9,11}, theirs = {3,4,5}, hidden = 1, theirPassed = true, myBet = 3, theirBet = 3, myDistance = 7, theirDistance = 7, trumps = {"Two-up","One-up","Bloodshed"}, tableTheirs = {},
	moves = { {action="draw", visible=3, target=21}, {action="draw", visible=7, target=21}, {action="pass", visible=12, target=21} } }
trumps("me 20, he passed on ?+12: is a bet card worth his extra turn?", ahead)
local open = table.clone(ahead); open.theirPassed = false; open.moves = { {action="draw", visible=3, target=21}, {action="draw", visible=7, target=21} }
trumps("me 20, he has not passed", open)
local after = table.clone(ahead); after.reopened = true; after.trumps = {}
show("after my trump, he had passed: pass is not the showdown", after)
print("---- t21-9")
local hush = { cards = cards, target = 21, baseTarget = 21, mine = {9,7}, theirs = {2,8}, hidden = 2, theirPassed = true, myBet = 3, theirBet = 3, myDistance = 6, theirDistance = 7, trumps = {"One-up","Exchange","Shield+"}, tableTheirs = {} }
show("16 vs ?+10+? after his Hush and pass, no moves", hush)
local hush2 = table.clone(hush); hush2.moves = { {action="draw", visible=2, target=21, hidden=1}, {action="pass", visible=10, target=21, hidden=2} }
show("the same with his moves", hush2)
trumps("the same, trumps", hush2)
local ret = { cards = cards, target = 21, baseTarget = 21, mine = {11,6}, theirs = {2}, hidden = 1, myBet = 3, theirBet = 4, myDistance = 5, theirDistance = 4, trumps = {"Return","Remove"}, tableTheirs = {}, reopened = true }
trumps("17 vs ?+2, a win ends the game: is Return spent?", ret)
local hush3 = table.clone(hush); hush3.moves = { {action="draw", visible=2, target=21, hidden=1}, {action="draw", visible=10, target=21, hidden=1, trump=true}, {action="pass", visible=10, target=21, hidden=2}, {action="pass", visible=10, target=21, hidden=2} }
show("with the Hush counted as a draw, two passes", hush3)
trumps("  trumps", hush3)
