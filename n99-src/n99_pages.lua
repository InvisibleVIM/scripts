-- 99 Nights pages.
;(function()
	local N = BeyRivals
	local function live(fn)
		task.spawn(function()
			while N.alive do
				pcall(fn)
				task.wait(0.5)
			end
		end)
	end
	local function clock(seconds)
		seconds = math.max(0, math.floor(seconds or 0))
		return ("%d:%02d:%02d"):format(seconds // 3600, seconds // 60 % 60, seconds % 60)
	end
	do
		local page = makePage("Home", "What is happening right now in 99 Nights in the Forest.", "Play")
		heading(page, "Now", "left")
		local now = UI.infoLine(page, 150)
		heading(page, "This session", "left")
		local totals = UI.infoLine(page, 110)
		heading(page, "What it just did", "right", "Newest first. The whole history is in workspace/NinetyNineNights/log.txt.")
		local recent = UI.infoLine(page, 320)
		live(function()
			local stats = N.stats
			if N.inLobby then
				now.Text = ("In the lobby.\n%s %s"):format(N.task, N.detail)
			else
				local lines = N.summary and N.summary() or {}
				lines[#lines + 1] = Config.N99Auto and ("Full Auto: %s %s"):format(N.task, N.detail) or "Full Auto is off."
				now.Text = table.concat(lines, "\n"):gsub("<[^>]+>", "")
			end
			totals.Text = ("Running for %s\nTrees felled %d  ·  Items burned %d (+%d fuel)\nScrapped %d  ·  Crafted %d  ·  Chests %d\nKills %d  ·  Meals %d  ·  Cooked %d  ·  Deaths %d"):format(
				clock(os.time() - stats.started), stats.trees, stats.burned, stats.fuelAdded, stats.scrapped, stats.crafted, stats.chests, stats.kills, stats.eaten, stats.cooked, stats.deaths)
			local shown = {}
			for index = 1, math.min(14, #N.lines) do
				shown[index] = N.lines[index]
			end
			recent.Text = table.concat(shown, "\n")
		end)
	end
	do
		local page = makePage("Full Auto", "Plays the run by itself, as fast as it can. Nothing here tries to look like a person playing.", "Play")
		heading(page, "Full Auto", "left", "One switch. Everything below only shapes what it does.")
		toggle(page, "Play for me", "N99Auto", "Takes over the character. Switch it off at any time and you have control back at once.")
		toggle(page, "Start runs from the lobby", "N99AutoStart", "In the lobby it walks onto an empty pad, makes a party of one and starts. After a death the game sends you back there and it goes again.")
		toggle(page, "Teleport instead of walking", "N99Teleport", "Goes straight to whatever it needs. Far faster and far safer for the run, and plainly not something a player can do. Off, it walks and sprints.")
		toggle(page, "Sprint when walking", "N99Sprint")
		heading(page, "Staying alive", "left")
		toggle(page, "Wait out the night at camp", "N99CampAtNight", "Off, it works day and night alike and only moves away from the things that cannot be killed. On, it goes home before dark and stays by the fire until morning.")
		toggle(page, "Fight what attacks", "N99Fight", "Wolves, cultists and the like. The night monsters cannot be hurt, so it goes to the fire instead.")
		toggle(page, "Hunt when there is nothing else to do", "N99Hunt", "Goes after cultists first (they drop gems), then anything else it can kill, for meat and pelts.")
		UI.slider(page, "Fight within", "N99FightRange", 8, 40, 1, function(value)
			return ("%d studs"):format(value)
		end, "How close something hostile must be before it drops what it is doing.")
		UI.slider(page, "Go heal below", "N99RetreatHp", 10, 80, 5, function(value)
			return ("%d%% health"):format(value)
		end, "Walks back to the fire, which heals.")
		toggle(page, "Keep fed", "N99Food", "Eats, cooks raw meat on the fire first, and hunts rabbits when there is nothing left.")
		UI.slider(page, "Eat below", "N99EatAt", 30, 180, 5, function(value)
			return ("%d of 200"):format(value)
		end)
		heading(page, "Weapons, as measured", "left", "Counted swings and what they did, from this account's own fights. The weapon for each fight is whichever should kill those targets soonest.")
		local arms = UI.infoLine(page, 110)
		live(function()
			local lines = {}
			if not N.inLobby and N.inventory then
				for _, tool in ipairs(N.inventory()) do
					local per = N.hitDamage and N.hitDamage(tool, "enemy") or 0
					if per > 0 then
						local stats = N.toolStats[tool.Name]
						local note = N.isGun(tool) and (" (gun, one target a shot, %s shots left)"):format(tostring(N.gunAmmo(tool))) or (stats and stats.counted >= 12 and "" or " (not measured yet)")
						lines[#lines + 1] = ("%s: %.0f a hit, every %.2fs = %.0f a second%s"):format(tool.Name, per, N.swingEvery(tool), per / N.swingEvery(tool), note)
					end
				end
			end
			lines[#lines + 1] = N.weapon and ("Last fight: " .. N.weapon) or ""
			arms.Text = table.concat(lines, "\n")
		end)
		heading(page, "The fire", "right")
		UI.slider(page, "Keep the fire good for", "N99FuelMinutes", 2, 15, 1, function(value)
			return ("%d minutes"):format(value)
		end, "With less burning time than this it stops errands and brings fuel. Before nightfall it also tops up to what the whole night will burn.")
		toggle(page, "Keep feeding it to level up", "N99LevelFire", "Spare fuel goes in the fire, which raises its level and opens more of the map.")
		heading(page, "Gathering", "right")
		toggle(page, "Rescue the missing kids", "N99Kids", "Goes to each lost kid it can see, clears what guards them, and carries them to the fire in the sack.")
		toggle(page, "Use firearms", "N99Guns", "Guns are weighed against melee for each fight by time to kill and by the shots left, and fired when they win.")
		toggle(page, "Clear the cultist stronghold", "N99Stronghold", "Goes through it wave by wave for the diamond chest and the gems the higher benches need.")
		toggle(page, "Collect every diamond", "N99Diamonds", "Takes each diamond the moment it appears, from anywhere on the map, and keeps trying until it has been credited.")
		toggle(page, "Open chests", "N99Chests")
		toggle(page, "Fish when there is a rod", "N99Fish", "A few casts at the nearest water every few minutes, for fish, keys and whatever else comes up.")
		toggle(page, "Trade pelts with the pelt trader", "N99Trader", "When he is at the camp it brings him the pelt he asks for and takes what he offers.")
		toggle(page, "Take tools, armour, bandages and ammo", "N99Loot", "Uses the game's own pick-up, which only swaps a tool for a better one.")
		toggle(page, "Bring scrap to the grinder", "N99Scrap", "Fills the sack with junk, walks it home and grinds it.")
		heading(page, "Crafting", "right")
		toggle(page, "Craft the map", "N99CraftMap")
		toggle(page, "Upgrade the crafting bench", "N99CraftBench", "Logs go to the grinder instead of the fire while the next bench still needs wood.")
		UI.slider(page, "Keep wood in stock", "N99WoodStock", 0, 200, 10, function(value)
			return ("%d wood"):format(value)
		end, "Cuts and grinds trees whenever the camp holds less than this, so builds never wait on wood.")
		toggle(page, "Build beds", "N99CraftBeds", "Each kind of bed adds a day to the counter. One of each, set down by the fire.")
		toggle(page, "Upgrade the rod and the flute", "N99Upgrades", "Takes a rod or taming flute that has earned its level to the toolsmith's bench for the next version.")
		toggle(page, "Build the late machines", "N99CraftMachines", "The Temporal Accelerometer and the Oil Drill, once the bench and the gems allow.")
		toggle(page, "Build farm plots", "N99CraftFarm", "They grow carrots every two days, right at the camp.")
		toggle(page, "Revive the Mother Tree", "N99MotherTree", "Carries acorns from the fairy wolves to the tree's root tips until three roots reach a pool, which unlocks the Mossy Chest.")
		toggle(page, "Break ice open", "N99Ice", "Chops open snow chests, the Ice Temple's ice and frozen cultists from the air for what is frozen inside (cake, gems, gem fragments).")
		toggle(page, "Raid the alien command ship", "N99AlienRaid", "Repairs the crashed ship with batteries, then clears the command ship a room at a time, coming home between visits.")
		toggle(page, "Tree farm", "N99TreeFarm", "Plants loose saplings in one patch beside the camp and fells the whole patch each morning when they have grown.")
		UI.slider(page, "Tree farm size", "N99FarmTrees", 10, 150, 10, function(value)
			return ("%d trees"):format(value)
		end)
		UI.slider(page, "Farm plots", "N99FarmPlots", 1, 10, 1, function(value)
			return ("%d"):format(value)
		end)
		local goal = UI.infoLine(page, 40)
		live(function()
			goal.Text = N.inLobby and "" or (N.goal ~= "" and ("Next: " .. N.goal) or "Nothing left to craft from this list.")
		end)
	end
	do
		local page = makePage("Legit", "Help that still looks like you playing. None of this moves your character.", "Play")
		heading(page, "On screen", "left")
		toggle(page, "Status panel", "N99Panel", "Time left, the fire and how long it will last, hunger, camp materials and the nearest threat.")
		toggle(page, "Warnings", "N99Alerts", "A note when the fire is nearly out, night is close and you are far, you are hungry, or something hostile is near.")
		UI.segmented(page, "Guide line to", "N99Guide", { "Off", "Camp", "Chest", "Kid", "Fuel", "Scrap", "Food" }, "A line on the ground to the nearest one, with the distance.")
		heading(page, "Within arm's reach", "left", "Each one only acts on things you are already standing next to. They pause while Full Auto is on.")
		toggle(page, "Open chests I walk up to", "N99ReachChests")
		toggle(page, "Pick up coins I walk past", "N99ReachCoins")
		toggle(page, "Eat when hungry", "N99AssistEat", "Eats ready food lying next to you once hunger drops below the Full Auto page's 'Eat below'.")
		toggle(page, "Always sprint", "N99AutoSprint")
		heading(page, "At the fire", "right", "While you stand by the campfire.")
		toggle(page, "Burn fuel dropped by the fire", "N99AssistFeed", "Anything burnable lying within a few steps of the fire goes in, until it is full.")
		toggle(page, "Cook raw food dropped by the fire", "N99AssistCook")
		heading(page, "With a tool in hand", "right", "Swings land on what you face, at the tool's own speed.")
		toggle(page, "Hit enemies in front of me", "N99AssistFight")
		toggle(page, "Chop the tree in front of me", "N99AssistChop")
		heading(page, "In the world right now", "right")
		local counts = UI.infoLine(page, 90)
		live(function()
			local c = N.counts or {}
			counts.Text = N.inLobby and "Start a run to see this." or ("Unopened chests %d\nFuel %d  ·  Scrap %d  ·  Food %d\nTools %d  ·  Armour %d  ·  Bandages %d\nGems %d  ·  Coin stacks %d"):format(
				c.chest or 0, c.fuel or 0, c.scrap or 0, c.food or 0, c.tool or 0, c.armour or 0, c.heal or 0, c.gem or 0, c.coin or 0)
		end)
	end
	do
		local page = makePage("Game ESP", "What is marked through walls and fog in 99 Nights.", "Play")
		heading(page, "ESP", "left")
		toggle(page, "Show marks", "N99Esp")
		toggle(page, "Show distance", "N99EspDistance")
		UI.slider(page, "Range", "N99EspRange", 50, 2000, 50, function(value)
			return ("%d studs"):format(value)
		end, "Kids, the campfire and places ignore this.")
		UI.slider(page, "Most of each kind", "N99EspPer", 1, 40, 1, function(value)
			return ("nearest %d"):format(value)
		end)
		heading(page, "Creatures", "left")
		toggle(page, "Enemies", "N99EspEnemies", "Anything that can hurt you, with its health.")
		toggle(page, "Outline enemies", "N99EspGlow")
		toggle(page, "Animals", "N99EspAnimals", "Rabbits and other harmless ones.")
		toggle(page, "Traders and other characters", "N99EspNpcs")
		toggle(page, "Missing kids", "N99EspKids")
		heading(page, "Things", "right")
		toggle(page, "Chests not opened yet", "N99EspChests")
		toggle(page, "Tools and weapons", "N99EspTools")
		toggle(page, "Armour", "N99EspArmour")
		toggle(page, "Bandages and medkits", "N99EspHeal")
		toggle(page, "Food", "N99EspFood", "With how much hunger it restores.")
		toggle(page, "Fuel", "N99EspFuel", "With how much it adds to the fire.")
		toggle(page, "Scrap", "N99EspScrap")
		toggle(page, "Gems", "N99EspGems")
		toggle(page, "Ammo", "N99EspAmmo")
		toggle(page, "Coins", "N99EspCoins")
		heading(page, "Places", "right")
		toggle(page, "Campfire", "N99EspCamp")
		toggle(page, "Landmarks", "N99EspPlaces", "Caves, ponds and every other named place on the map.")
		toggle(page, "Small trees", "N99EspTrees")
	end
end)()
