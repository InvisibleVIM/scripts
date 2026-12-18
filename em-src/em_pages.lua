-- Epic Minigames pages.
;(function()
	local EM = BeyRivals
	local function live(fn)
		task.spawn(function()
			while EM.alive do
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
		heading(page, "This session", "left", "Counted since the script loaded. A win is the game adding one to your wins this month.")
		local rounds, survived, out, won, coins = UI.kv(page, "Rounds played"), UI.kv(page, "Lasted to the end"), UI.kv(page, "Knocked out"), UI.kv(page, "Wins"), UI.kv(page, "Coins gained")
		UI.callout(page, "Leave walk speed, jump power, fly and float on the Universal tab off in this game. It puts them back by itself and reports some of them to the server.")
		heading(page, "Recent", "right", "The same lines go to EpicMinigames/log.txt in the executor's workspace folder.")
		local recent = UI.infoLine(page, 200)
		local startCoins = EM.misc("points", 0)
		live(function()
			statusLine.Text = EM.status
			detailLine.Text = EM.detail
			rounds.Text = tostring(EM.session.rounds)
			survived.Text = tostring(EM.session.survived)
			out.Text = tostring(EM.session.out)
			won.Text = tostring(EM.session.wins)
			coins.Text = tostring(EM.misc("points", 0) - startCoins)
			local lines = {}
			for index = math.max(1, #EM.log - 9), #EM.log do
				table.insert(lines, EM.log[index])
			end
			recent.Text = #lines > 0 and table.concat(lines, "\n") or "Nothing yet."
		end)
	end
	do
		local page = makePage("Play", "Which minigames it plays for you.", "Play")
		heading(page, "Play for me", "left", "It only walks and jumps, the way you would. Touch W, A, S, D or Space and it lets go for a moment.")
		toggle(page, "Play minigames for me", "EmAuto")
		hint(page, "The main switch. Off: you play everything and it only records and collects rewards.")
		toggle(page, "Minigames with their own handler", "EmSpecial")
		hint(page, "Uses a handler written for that minigame when there is one. So far: Paint to Perfection (clicks your easel until it matches the board) Balloon Platoon (shoots the balloon of the called colour) Accurate Archery (shoots the targets, golden ones first) Eagle Observation (counts every eagle) Cannon Cooldown (steps on your team's pads, the ones no teammate is heading for first, and moves on at once) Timestamp Trace (shows the time, and stops your timer on the big clock's time unless you press it yourself) Bullet Evasion (stands where no bullet will pass) Crystal Clear (marks every crystal that is up, through walls; you fetch it) Battleship Skirmish (marks where to click for each enemy ship, led for its movement) Desert Dehydration (marks every Bloxy Cola through walls with a tall pillar; you fetch it) Rampant Rhythms (presses each lane on its beat) Blast Mining (swings at rocks, never at bombs) Rowing Rush (reads each fish and types the sequence back) The Crusher (walks to the open square on each floor and drops through; has its own toggle) Drawing the Line (moves your mouse so your pen copies the line; keep the Roblox window in front) Cube Factory (clicks your panel's squares until inner matches outer) Stallion Stampede (whips under the limit, jumps hurdles, steers to power-ups) Minefield March (shows the hidden mines; you walk) Pivot Paintings (turns every tile upright in the time you set) Crag Clamber (presses the key on the next stone) Hurdle Hurry (jumps each hurdle in your lane) Cake Delivery (walks your cake to the door with its number), Block Hunt (marks the other team's blocks through walls and walks to them; hiding is yours) Fishing Frenzy (moves your mouse onto the next fish and away from sharks) The Sweeper (walks you out to where the bar passes quickly, and jumps it each time it comes round) Just Jump (jumps the rope each turn) Toxic Reactions (waits on the middle edge, then walks and jumps onto the platform that is called) Compactor Crash (runs to a free tube the moment they open) Haunted Hallways (marks the one right door of each set in green, through walls; you walk) and Manic Mining (marks the hidden emeralds through walls; you walk and mine). More are added from the recordings below.")
		UI.slider(page, "Drawing the Line: lowest score", "EmDrawMin", 80, 100, 0.1, function(v)
			return ("%.1f%%"):format(v)
		end, "Drawing the Line: each round the handler picks a score between these two and copies the line that well. Set both the same for a fixed score.")
		UI.slider(page, "Drawing the Line: highest score", "EmDrawMax", 80, 100, 0.1, function(v)
			return ("%.1f%%"):format(v)
		end)
		UI.slider(page, "Cube Factory: time to make a box", "EmCubeDelay", 0, 3, 0.05, function(v)
			return ("%.2fs"):format(v)
		end, "Cube Factory: how long the handler takes over each box (its clicks are spread over that time), and the most boxes it makes in a round. At the limit it stops and the rest is yours.")
		UI.slider(page, "Cube Factory: most boxes", "EmCubeMax", 1, 300, 1, function(v)
			return ("%d"):format(v)
		end)
		UI.slider(page, "Timestamp Trace: earliest press", "EmTimestampMin", -1, 0, 0.01, function(v)
			return ("%+.2fs"):format(v)
		end, "Timestamp Trace: when it presses for you, it picks a moment between these two around the exact time, a new one each go. Both at 0 presses on the exact time.")
		UI.slider(page, "Timestamp Trace: latest press", "EmTimestampMax", 0, 1, 0.01, function(v)
			return ("%+.2fs"):format(v)
		end)
		toggle(page, "Timestamp Trace: I press it", "EmTimestampSelf")
		hint(page, "Timestamp Trace always shows the running time next to the time to match. On: nothing is pressed for you, you hit Space yourself. Off: it is stopped for you on the match.")
		UI.slider(page, "Pivot Paintings time", "EmPaintSeconds", 0, 60, 1, function(v)
			return v == 0 and "As fast as it goes" or (tostring(v) .. " s")
		end, "Pivot Paintings: how long the handler takes to turn every tile upright. The clicks are spread evenly over it.")
		UI.slider(page, "Paint to Perfection time", "EmPerfectSeconds", 0, 60, 1, function(v)
			return v == 0 and "As fast as it goes" or (tostring(v) .. " s")
		end, "Paint to Perfection: about how long the handler takes to copy the painting. The clicks are spread over it.")
		toggle(page, "Gun aim", "EmAimbot", "In every minigame with a gun that has no handler of its own (Flintlock Fight, Laser Tag, Freeze Affray, Brickbattle, Rocket Rumble, Monster Melee and the rest): the pointer is put where the shot has to go to meet the nearest enemy on your screen, allowing for their movement, yours, the shot's speed and its fall. ONLY while you hold the right mouse button: it locks onto the enemy nearest your pointer and stays on it until you let go. Juggernaut uses it too.")
		toggle(page, "Shots land where aimed", "EmAimExact", "While the right button is held, the game is told the mouse points exactly at the meeting point, so the shot goes there even if the view is a little behind. Off: only the view is turned and the shot goes where the pointer really is.")
		UI.slider(page, "Aim circle", "EmAimFov", 100, 2000, 50, function(v)
			return v >= 2000 and "Whole screen" or (("%d px"):format(v))
		end, "How far from your pointer an enemy may be to be locked onto when you press the right button.")
		toggle(page, "Fire by itself", "EmAimFire", "While the right button is held, clicks whenever the shot is on the line. Off: it only aims and you pull the trigger.")
		UI.slider(page, "Aim pointer speed", "EmAimSpeed", 500, 12000, 250, function(v)
			return ("%d px a second"):format(v)
		end, "How fast the pointer travels to a new target.")
		UI.slider(page, "Aim delay allowance", "EmAimPing", 0, 300, 10, function(v)
			return ("%d ms"):format(v)
		end, "The time between your click and the server acting on it (your ping, roughly). Shots landing behind moving targets: raise it.")
		UI.slider(page, "Robot Rampage pointer", "EmRobotAimStuds", 6, 40, 1, function(v)
			return ("%d studs from you"):format(v)
		end, "How far from your character the pointer is kept while it aims at a robot. The shot goes along the line from you through the pointer, so it does not need to be on the robot.")
		UI.slider(page, "Balloon Platoon hits", "EmBalloonHits", 1, 10, 1, function(v)
			return ("%d a round"):format(v)
		end, "How many of the called balloons get shot. The rest are let go, one or two at a time, in a different order every round. Set it as high as the round has calls to shoot them all.")
		UI.slider(page, "Archery score limit", "EmArcheryLimit", 0, 100, 1, function(v)
			return v == 0 and "Don't shoot" or tostring(v)
		end, "Accurate Archery: the handler stops shooting once your score reaches this. You can still shoot past it yourself.")
		UI.slider(page, "Fist and sword reach", "EmFistReach", 0, 20, 1, function(v)
			return v == 0 and "Off" or (tostring(v) .. " studs")
		end, "Backstreet Brawl (fist), Castle Clash and Solo Swordsman (sword): your hit counts on any opponent this close, not only those you touch. You still swing yourself. Team-mates are left alone. 0 leaves the weapon as the game made it.")
		UI.slider(page, "Whack-a-Block reach", "EmWhackReach", 0, 12, 1, function(v)
			return v == 0 and "Off" or ("+" .. tostring(v) .. " studs")
		end, "Whack-a-Block: your hammer whacks blocks this much further away in every direction. You still walk and swing yourself. 0 leaves the hammer as the game made it.")
		UI.slider(page, "Toy collection reach", "EmCollectReach", 0, 10, 0.5, function(v)
			return v == 0 and "Off" or (("+%.1f studs"):format(v))
		end, "Collection Contention: you pick toys up from this much further away in every direction. You still walk yourself. Bombs are left as they are. 0 leaves the toys as the game made them.")
		UI.slider(page, "Mower width", "EmMowerReach", 0, 6, 0.5, function(v)
			return v == 0 and "Off" or (("+%.1f each side"):format(v))
		end, "Mower Mania: your mower cuts this much wider on each side. 1.5 takes both rows of a lane for certain; 3.5 takes three rows a pass and 5.5 four. 0 leaves the mower as the game made it.")
		heading(page, "Left to you", "left")
		UI.note(page, "Every minigame without a handler of its own. Nothing follows other players any more.")
		heading(page, "Rounds", "right")
		toggle(page, "Stay in the rounds", "EmJoin")
		hint(page, "The game marks you AFK after a minute without input and stops putting you in minigames. This puts you back in.")
		toggle(page, "The Crusher: go through the gaps", "EmCrusher")
		hint(page, "Finds a safe way to the gap on each floor, keeping clear of spears, water, lava and anything else that kills on touch, and drops through. Every round is worked out afresh from what is there. It does not understand moving platforms. Off: you play The Crusher yourself.")
		toggle(page, "Pets and aura off while hiding", "EmHideCosmetics", "Hide Hunt and Outbreak: your pets and aura effects are taken off when the round starts and put back the moment it ends.")
		toggle(page, "Mark quest items", "EmItemEsp")
		toggle(page, "Mark baubles", "EmBaubleEsp", "The Christmas baubles that come up around the lobby and inside minigames get a highlight you can see through walls, with their colour and distance.")
		toggle(page, "Collect baubles from anywhere", "EmBaubleCollect", "Every bauble that is out, the small ones and the big ones the lobby spots give, is picked up for you from wherever you stand. Your character does not move. Getting one out of a sparkling spot still needs you there with the Bauble Staff.")
		toggle(page, "Use the Bauble Staff at sparkling spots", "EmBaubleStaff", "When you come near a sparkling spot the staff is taken out, used until the bauble is out, and what you were holding is put back (or nothing, if your hands were empty).")
		UI.slider(page, "Sparkling spot: how near", "EmBaubleReach", 4, 40, 1, function(v)
			return v .. " studs"
		end)
		toggle(page, "Hide my blocks where nobody can go", "EmHideBlocks", "Block Hunt: your character stays where it is and your own camera flies over your map (nobody else sees that). Each block is placed with a real click on the highest, least reachable place the game shows green for, then closed-in corners. Keep the Roblox window in front and leave the mouse alone while it hides.")
		toggle(page, "Spread my blocks around the map", "EmHideSpread", "Block Hunt: the game only lets a block down within 10 studs of you, so you are walked to three well hidden places far apart, near the edges and corners of your map, and one block is hidden at each. Off: all of them go down around where you stand.")
		toggle(page, "Show hiders when I seek", "EmHideHuntEsp", "Hide Hunt: while you are a seeker every hider gets a highlight you can see through walls, red as themselves and gold when they have turned into an item, with their name and distance.")
		hint(page, "A quest item hidden in a minigame, such as the Pest Hammer for the Odd Old Man, is shown through walls in gold with its name and distance.")
		toggle(page, "Juggernaut: spread shots over its body", "EmJuggAim", "Juggernaut: while you hold the right mouse button the gun aim wanders between the juggernaut's body parts. Off: it stays on the middle of it.")
		toggle(page, "Claim the community chest", "EmGroupChest", "The hourly chest in the lobby: claimed the moment its timer runs out. You are never moved to it.")
		toggle(page, "Grab the obby coin", "EmObbyCoin")
		hint(page, "Takes the coin at the end of the lobby obby the moment it appears, from wherever you are: 3 coins about every 20 seconds. The wait is the game's. The game's glow and its trip back to the lobby spawn after each coin are undone.")
		-- em-86. USER: "add a toggle to spam my third emote. add a keybind for it." The third
		-- emote is slot 3 of the emote wheel (the avatar's equipped emotes); it is started
		-- over and over with the humanoid's own PlayEmote, the same call the wheel makes.
		toggle(page, "Spam my third emote", "EmEmoteSpam", "Plays the emote in slot 3 of your emote wheel again and again until switched off.")
		UI.keybind(page, "Key for it", "EmEmoteKey", "Click the box and press a key; Backspace clears it.")
		UI.slider(page, "Emote spam: time between", "EmEmoteGap", 0.05, 3, 0.05, function(v)
			return ("%.2fs"):format(v)
		end)
		UI.slider(page, "Destroy the Statue: reach", "EmStatueReach", 0, 11.5, 0.5, function(v)
			return v == 0 and "off" or (v .. " studs")
		end)
		UI.slider(page, "Destroy the Statue: hits a second", "EmStatueRate", 1, 10, 1, function(v)
			return tostring(v)
		end)
		do
			local Input = game:GetService("UserInputService")
			table.insert(BeyRivals.connections, Input.InputBegan:Connect(function(pressed)
				if pressed.UserInputType ~= Enum.UserInputType.Keyboard or Input:GetFocusedTextBox() then
					return
				end
				local wanted = tostring(Config.EmEmoteKey or "None")
				if wanted ~= "None" and wanted ~= "" and pressed.KeyCode.Name == wanted then
					Config.EmEmoteSpam = not Config.EmEmoteSpam
					for _, refresh in ipairs(BeyRivals.toggleRefreshers or {}) do
						pcall(refresh)
					end
					pcall(UI.toast, "Emote", Config.EmEmoteSpam and "Emote spam: on" or "Emote spam: off", 2)
				end
			end))
			task.spawn(function()
				local told
				while BeyRivals.alive do
					if Config.EmEmoteSpam then
						local body = localPlayer.Character
						local human = body and body:FindFirstChildOfClass("Humanoid")
						local description = human and human:FindFirstChildOfClass("HumanoidDescription")
						local name
						local ok, equipped = pcall(function()
							return description:GetEquippedEmotes()
						end)
						for _, emote in ipairs(ok and equipped or {}) do
							if emote.Slot == 3 then
								name = emote.Name
							end
						end
						if name and human.Health > 0 then
							told = nil
							-- (PlayEmote can wait for the animation to load: not on this loop.)
							task.spawn(pcall, human.PlayEmote, human, name)
						elseif not name and not told then
							told = true
							pcall(UI.toast, "Emote", "No emote in slot 3 of your wheel", 3)
						end
					else
						told = nil
					end
					task.wait(math.max(tonumber(Config.EmEmoteGap) or 0.3, 0.05))
				end
			end)
		end
		heading(page, "Learning", "right", "A minigame's map and scripts only exist while it is being played.")
		toggle(page, "Record new minigames", "EmRecord")
		hint(page, "Writes each minigame's layout and scripts to EpicMinigames/rec the first time it comes up, so a handler can be written for it. Costs a short hitch at the start of a new minigame.")
		local seenLine = UI.infoLine(page, 20)
		live(function()
			local count = 0
			for _ in pairs(EM.games) do
				count += 1
			end
			seenLine.Text = count .. " different minigames played so far"
		end)
	end
	do
		local page = makePage("Rewards", "Free rewards for playing.", "Play")
		heading(page, "Collect", "left", "Nothing here spends coins, stars or Robux.")
		toggle(page, "Daily reward", "EmDaily")
		hint(page, "Claims today's daily reward once the game has it ready.")
		toggle(page, "Playtime rewards", "EmPlaytime")
		hint(page, "Claims each playtime reward as you reach it: every 5 minutes for the first half hour, then every 10 up to an hour.")
		heading(page, "Today", "right")
		local played, streak = UI.kv(page, "Played today"), UI.kv(page, "Day streak")
		live(function()
			local seconds = EM.misc("playtimetoday2", 0)
			played.Text = ("%d min"):format(seconds / 60)
			streak.Text = tostring(EM.misc("daystreak", 0))
		end)
	end
	do
		local page = makePage("Minigames", "How each minigame has gone.", "Play")
		heading(page, "Record", "left", "Played / lasted to the end / won, and what played it.")
		local text = UI.infoLine(page, 400)
		live(function()
			local names = {}
			for name in pairs(EM.games) do
				table.insert(names, name)
			end
			table.sort(names)
			local lines = {}
			for _, name in ipairs(names) do
				local entry = EM.games[name]
				table.insert(lines, ("%s: %d / %d / %d  (%s)"):format(name, entry.played or 0, entry.survived or 0, entry.wins or 0, tostring(entry.brain or "you")))
			end
			text.Text = #lines > 0 and table.concat(lines, "\n") or "No rounds yet."
		end)
	end
end)()
