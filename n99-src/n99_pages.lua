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
		toggle(page, "Claim lobby rewards", "N99LobbyClaims", "On every visit to the lobby, takes the diamonds waiting on earned badges and finished daily quests before the next run starts.")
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
		UI.slider(page, "Stop grinding scrap at", "N99ScrapStock", 100, 2000, 50, function(value)
			return ("%d scrap"):format(value)
		end, "Once the camp holds this much and nothing is waiting on scrap, loose scrap is left where it lies and the time goes to other work.")
		toggle(page, "Build beds", "N99CraftBeds", "Each kind of bed adds a day to the counter. One of each, set down by the fire.")
		toggle(page, "Upgrade the rod and the flute", "N99Upgrades", "Takes a rod or taming flute that has earned its level to the toolsmith's bench for the next version.")
		toggle(page, "Build the late machines", "N99CraftMachines", "The Temporal Accelerometer and the Oil Drill, once the bench and the gems allow.")
		toggle(page, "Build farm plots", "N99CraftFarm", "They grow carrots every two days, right at the camp.")
		toggle(page, "Revive the Mother Tree", "N99MotherTree", "Carries acorns from the fairy wolves to the tree's root tips until three roots reach a pool, which unlocks the Mossy Chest.")
		toggle(page, "Break ice open", "N99Ice", "Chops open snow chests, the Ice Temple's ice and frozen cultists from the air for what is frozen inside (cake, gems, gem fragments).")
		toggle(page, "Raid the alien command ship", "N99AlienRaid", "Repairs the crashed ship with batteries, then clears the command ship a room at a time, coming home between visits.")
		toggle(page, "Defend the camp first", "N99DefendCamp", "The moment cultists reach the fire it drops what it is doing, wherever it is, and kills them before anything else.")
		toggle(page, "Tame animals", "N99Tame", "Buys a taming flute, tames small animals for the flute's experience and lets them go, upgrades the flute, then keeps the two strongest animals it can tame as pets.")
		toggle(page, "Flowers, bees and the fairy", "N99Bees", "Picks flowers, plants them in the beehives for honey, spends honey at the Beekeeper on a weapon you lack and ammunition for guns you carry, and buys the fairy's seed boxes with spare flowers.")
		toggle(page, "Buy from the Tool Smith", "N99Shops", "Spends coins on a fishing rod if you have none, then on bandages while fewer than three are carried. Keeps 60 coins in hand.")
		toggle(page, "Call out the Cultist King", "N99King", "With gems to spare, sets four Cultist Gems on the palace podiums and fights the King from the air for his antler. Leaves the fight the moment health drops a third.")
		toggle(page, "Clear the jungle fight pits", "N99Jungle", "By day, presses the pit's stone button and fights its five waves from the air for the jungle chest.")
		toggle(page, "Mine meteor craters", "N99Meteor", "After a meteor shower, mines the crater nodes with the axe for the shards the meteor anvil's recipes need.")
		toggle(page, "Forge at the anvil", "N99Anvil", "Builds the workshop's anvil and forges each recipe once its ingredients are lying about. Recipes that need gems wait until the night skipper has enough.")
		toggle(page, "Hunt for the forge", "N99AnvilHunt", "Kills the animal a recipe is short of (mammoth tusks, pelts) from the air and brings what it drops home.")
		toggle(page, "Cook in the crock pot", "N99Stew", "Builds a crock pot and keeps it cooking: three ingredients make one meal worth far more than its parts. Every mix it tries is written down and the best is repeated.")
		toggle(page, "Tidy up spare meat and pelts", "N99Tidy", "In spare time, feeds the surplus (raw steaks, morsels, wolf pelts, boar tusks, raw fish beyond a working stock) into the Biofuel Processor so a long run does not bury the map in thousands of loose items.")
		toggle(page, "Clear cultist corpses", "N99Corpses", "In spare time by day: throws dead cultists into the volcano where the map has one (every eighth pays gems, a forest-gem fragment or an Infernal weapon), otherwise burns them on the campfire eight at a time.")
		toggle(page, "Big Game Hunter pelts", "N99BigGame", "With the Big Game Hunter class: uses every pelt, foot and tusk that still pays a prize this run, hunts the animals whose prize is not complete, and keeps killing wolves until the class is at level 3.")
		toggle(page, "Level the class by short runs", "N99ClassRush", "While Big Game Hunter is below level 3: once every pelt prize this map can give is used (a run counts 20 at most toward the 50 and 100 the levels ask for), the run is left for the lobby, the level is claimed there and a new run starts. Turn off to keep a run going.")
		toggle(page, "Frog cave and Frog King", "N99FrogCave", "On frog-invasion maps: puts eight Frog Keys in the cave gate, fights the waves and the Frog King from the air by day, and opens the Frog Chest. Leaves at once when health runs low.")
		toggle(page, "Fetch the caves' loot", "N99CaveLoot", "By day, with all four kids and beds: in through the cave door, every chest opened from the air, up to eight finds at a time (recipe tablets, gems, ammunition, healing, weapons and armour not owned yet) carried out and set down at the camp.")
		toggle(page, "Cave fortresses and blessings", "N99Caves", "By day, with all four kids and beds and a charged Respawn Capsule: in through the cave door, each room's waves started by walking through their trigger zone and cleared from the air, its detonator used to open that room's own mouth, and a blessing taken from every set of statues (Bat first: slower hunger; never the Deer, whose longer days mean fewer nights).")
		toggle(page, "Tree farm", "N99TreeFarm", "Plants loose saplings in one patch beside the camp and fells the whole patch each morning when they have grown.")
		UI.slider(page, "Tree farm size", "N99FarmTrees", 10, 150, 10, function(value)
			return ("%d trees"):format(value)
		end)
		UI.slider(page, "Farm plots", "N99FarmPlots", 1, 17, 1, function(value)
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
		toggle(page, "Status panel", "N99Panel", "The day and night, health, hunger and fire bars, camp materials, the next goal, what Full Auto is doing, and the nearest threat. Drag it by its header; the - folds it and the x hides it.")
		UI.slider(page, "Panel size", "N99HudScale", 60, 160, 5, function(value)
			return ("%d%%"):format(value)
		end)
		UI.slider(page, "Panel see-through", "N99HudAlpha", 0, 80, 5, function(value)
			return ("%d%%"):format(value)
		end)
		toggle(page, "Panel folded", "N99HudFolded", "Only the day, the night and the clock.")
		UI.button(page, "Put the panel back in its corner", function()
			if N.hud and N.hud.reset then
				N.hud.reset()
			end
		end)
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
	do
		local page = makePage("Misc", "This run at a glance, and a few things that are handy to have on a button.", "Play")
		heading(page, "This run", "left", "Counted since the script loaded in this run.")
		local run = UI.infoLine(page, 104)
		live(function()
			if N.inLobby then
				run.Text = "In the lobby."
				return
			end
			local stats = N.stats
			local seconds = os.time() - (stats.started or os.time())
			run.Text = ("Running for %dh %02dm\nDeaths %d  ·  Kills %d  ·  Kids rescued %d\nTrees felled %d  ·  Chests opened %d  ·  Things crafted %d\nBurned %d  ·  Scrapped %d  ·  Cooked %d  ·  Eaten %d\nDiamonds collected %d  ·  Trees farmed %d"):format(seconds // 3600, seconds // 60 % 60, stats.deaths or 0, stats.kills or 0, stats.kids or 0, stats.trees or 0, stats.chests or 0, stats.crafted or 0, stats.burned or 0, stats.scrapped or 0, stats.cooked or 0, stats.eaten or 0, N.diamonds and N.diamonds.taken or 0, N.farm and N.farm.harvested or 0)
		end)
		button(page, "Copy the status to the clipboard", function()
			local set = setclipboard or toclipboard
			if not set or N.inLobby then
				return "Nothing to copy"
			end
			local lines = N.summary()
			for index, line in ipairs(lines) do
				lines[index] = line:gsub("<[^>]+>", "")
			end
			lines[#lines + 1] = "Full Auto: " .. tostring(N.task) .. " " .. tostring(N.detail)
			set(table.concat(lines, "\n"))
			return "Copied"
		end)
		heading(page, "Staying in the game", "right")
		toggle(page, "Never go idle", "N99AntiIdle", "Nudges the pointer one pixel and back every 50 seconds, so Roblox never disconnects you for being idle 20 minutes while Full Auto plays.")
		toggle(page, "Come back after a disconnect", "N99Recover", "If the game drops the connection, shows an error, or the character stays down for two minutes, Full Auto goes back to the lobby and starts a new solo run by itself.")
		local armed = 0
		button(page, "Leave this run for the lobby", function()
			if N.inLobby then
				return "Already in the lobby"
			end
			if os.clock() - armed > 5 then
				armed = os.clock()
				return "Press again to leave"
			end
			N.leaveRun()
			return "Leaving"
		end)
		hint(page, "Leaving ends this run for good. With Full Auto and \"Start runs from the lobby\" on, a new one starts by itself.")
		heading(page, "Status panel", "right")
		button(page, "Put the panel back in its corner", function()
			if N.hud and N.hud.reset then
				N.hud.reset()
			end
			return "Done"
		end)
		button(page, "Show the panel again", function()
			Config.N99Panel = true
			pcall(UI.refreshAll)
			return "Shown"
		end)
	end
end)()
