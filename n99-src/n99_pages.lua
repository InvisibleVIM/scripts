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
		toggle(page, "Roll the daily quests", "N99DailyRoll", "On the first lobby visit of each day, pulls the quest board's lever so the day's three quests are running during your runs.")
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
		toggle(page, "Hedge Maze", "N99Maze", "When a Halloween Carnival Offering has been burned: from the third morning, by day, goes in through the door, wins the three carnival games, feeds the tickets to the Prize Booth and takes the prize, clears the graveyard, opens the chests, takes what is worth carrying and leaves by the exit.")
		UI.segmented(page, "Maze prize", "N99MazePrize", { "Auto", "First", "Second" }, "The booth offers two prizes for three tickets (Vampire Scythe or Vampire Cloak). Auto takes the weapon unless you already carry it.")
		toggle(page, "Ring the snow bell", "N99Bell", "On maps with the Snow Biome's Bell Tower: rings it once, after which you freeze more slowly.")
		toggle(page, "Open the Dino Kid's toy cage", "N99ToyCage", "Takes the cage's best reward (three cultist gems and a green one). It brings a very large cultist wave to the camp the next night, so it starts off.")
		toggle(page, "Quiet the rifts", "N99Rifts", "Hard Mode: fells the corrupted trees and kills the corrupted wolves a rift sends, before anything else.")
		toggle(page, "Research outposts", "N99HardMode", "Hard Mode: works the research outposts for the Hard Mode badge.")
		UI.segmented(page, "Eat only", "N99Diet", { "Any", "Meat", "Veg" }, "For the Carnivory and Vegetarian badges. Goes back to Any by itself once the badge is held.")
		toggle(page, "Rearrange the camp", "N99Homemaking", "Picks up and sets down camp furniture for the Homemaking badge.")
		UI.slider(page, "Cultist King from day", "N99KingAfterDay", 0, 200, 5, function(value)
			return value == 0 and "any day" or ("day %d"):format(value)
		end)
		heading(page, "The next run", "right", "Chosen in the lobby when it makes the party.")
		toggle(page, "Hard Mode", "N99Hardcore", "Starts the next runs with the party's Hardcore option on.")
		UI.segmented(page, "Biome", "N99Biome", { "Random", "Snow", "Volcanic", "Jungle" }, "The party's biome option. A name the lobby does not offer is left on Random.")
		heading(page, "More gathering", "right")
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
		toggle(page, "Eat what is in reach", "N99AssistGraze", "Eats ready food within arm's reach by the two limits below. Raw meat is left alone.")
		UI.slider(page, "Berries and carrots below", "N99GrazeSnackAt", 5, 100, 5, function(value)
			return ("%d%% hunger"):format(value)
		end, "Berries, carrots, corn, pumpkins, apples, strawberries, chillies, watermelon and honeycomb.")
		UI.slider(page, "Cooked meat and meals below", "N99GrazeMealAt", 5, 100, 5, function(value)
			return ("%d%% hunger"):format(value)
		end, "Cooked meat and fish, stews and every other meal.")
		toggle(page, "Eat when hungry", "N99AssistEat", "Eats ready food lying next to you once hunger drops below the Full Auto page's 'Eat below'.")
		toggle(page, "Always sprint", "N99AutoSprint")
		heading(page, "Fishing", "left", "You cast and choose the water; this only plays the bar.")
		toggle(page, "Reel in for me", "N99LegitFish", "When something bites and the catch bar appears, presses for you each time the marker crosses the green, once per sweep, on every difficulty. It starts when the bar shows and lets go when it closes. It never casts, never moves you, and has nothing to do with Full Auto's fishing or the Blatant page's.")
		local fishLine = UI.infoLine(page, 20)
		live(function()
			local book = N.legitFish
			fishLine.Text = (book and book.games > 0) and ("Bars played %d  ·  last: %s"):format(book.games, book.last ~= "" and book.last or "in progress") or ""
		end)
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
		local page = makePage("Blatant", "Full Auto's own tricks, one switch each, for when you play by hand. None of this looks like a person playing. Everything here stands aside while Full Auto is on.", "Play")
		heading(page, "Fighting", "left", "Swings land from where you stand, through walls and without facing the target.")
		toggle(page, "Kill aura", "N99BKillAura", "Hits every hostile thing inside the range at your weapon's own speed. Traders, kids and pets are never touched, and the night's unkillable monsters are left alone.")
		toggle(page, "Only when I swing", "N99BAuraOnSwing", "The aura hits only while you are swinging yourself: on your own click, and for as long as you hold the button down. Off: it hits whenever something is in range.")
		UI.slider(page, "Kill aura range", "N99BAuraRange", 8, 60, 1, function(value)
			return ("%d studs"):format(value)
		end)
		UI.slider(page, "Targets a swing", "N99BAuraTargets", 1, 8, 1, function(value)
			return ("%d"):format(value)
		end, "How many things one swing is sent at.")
		UI.segmented(page, "Swing with", "N99BAuraWeapon", { "Held", "Best" }, "Held: whatever is in your hand, when it can hurt. Best: takes out the strongest melee weapon you carry. Guns are never fired by the aura.")
		toggle(page, "Also hit rabbits", "N99BAuraAnimals")
		toggle(page, "Tree aura", "N99BTreeAura", "Chops the nearest tree your axe is good enough for, from inside the range.")
		UI.slider(page, "Tree aura range", "N99BTreeRange", 8, 60, 1, function(value)
			return ("%d studs"):format(value)
		end)
		toggle(page, "Get away from night monsters", "N99BEscape", "The moment the Deer, the Owl or the Ram comes inside the range you are put at the campfire. If it is at the fire too, you are lifted out of its reach for a few seconds.")
		UI.slider(page, "Get away at", "N99BEscapeRange", 30, 150, 5, function(value)
			return ("%d studs"):format(value)
		end)
		heading(page, "Long reach", "left", "The same things the Legit page does at arm's length, from much further.")
		UI.slider(page, "Reach", "N99BReach", 12, 66, 2, function(value)
			return ("%d studs"):format(value)
		end, "The server itself stops answering at 80.")
		toggle(page, "Open chests in reach", "N99BChests")
		toggle(page, "Collect coins in reach", "N99BCoins")
		toggle(page, "Eat from reach when hungry", "N99BEat", "Ready food anywhere in reach, below the Full Auto page's 'Eat below'.")
		toggle(page, "Burn fuel in reach", "N99BBurn", "While the campfire is in reach: every log, coal and other fuel lying in reach goes in until the fire is full.")
		toggle(page, "Keep burning when full", "N99BBurnAlways", "Goes on past full, which is what levels the fire up.")
		toggle(page, "Cook raw food in reach", "N99BCook")
		toggle(page, "Grind scrap in reach", "N99BGrind", "While the camp is in reach, loose scrap goes through the grinder.")
		heading(page, "Fishing", "left")
		toggle(page, "Fish without the minigame", "N99BFish", "With a rod carried and water within 60 studs: casts, takes what bites and casts again, with no bar to play. Aims at a splashing patch when one is close.")
		local fishing = UI.infoLine(page, 20)
		heading(page, "Bring things", "right", "Goes to each one, takes hold of it and sets it down in a tidy pile. Nearest first.")
		UI.dropdown(page, "What", function()
			return N.blatant and N.blatant.KINDS or { "Fuel", "Scrap", "Food", "Gems", "Healing", "Ammo", "Tools", "Armour" }
		end, function()
			return Config.N99BBringWhat or "Fuel"
		end, function(option)
			Config.N99BBringWhat = option
		end)
		UI.slider(page, "At most", "N99BBringMax", 5, 100, 5, function(value)
			return ("%d things"):format(value)
		end)
		UI.buttonPair(page, "Bring to me", function()
			return N.blatant.bring(Config.N99BBringWhat or "Fuel", false)
		end, "Bring to the campfire", function()
			return N.blatant.bring(Config.N99BBringWhat or "Fuel", true)
		end)
		heading(page, "Sweep the map", "right")
		UI.buttonPair(page, "Open every chest", function()
			return N.blatant.sweepChests()
		end, "Collect every coin", function()
			return N.blatant.sweepCoins()
		end)
		button(page, "Stop what is running", function()
			N.blatant.stop = true
			return "Stopping"
		end)
		local status = UI.infoLine(page, 56)
		heading(page, "Go to", "right", "Sets you down on solid ground there.")
		UI.buttonPair(page, "The campfire", function()
			return N.blatant.go("the campfire", N.firePosition() + Vector3.new(7, 0, 0))
		end, "Nearest shut chest", function()
			local at, name = N.blatant.nearest("chest")
			return N.blatant.go(name or "a chest", at)
		end)
		UI.buttonPair(page, "Nearest lost kid", function()
			local at, name = N.blatant.nearest("kid")
			return N.blatant.go(name or "a kid", at)
		end, "Nearest gem", function()
			local at, name = N.blatant.nearest("gem")
			return N.blatant.go(name or "a gem", at)
		end)
		local chosen
		UI.dropdown(page, "Place", function()
			return N.blatant.landmarks()
		end, function()
			return chosen or "Pick a place"
		end, function(option)
			chosen = option
		end, "Every named place on this map.")
		button(page, "Go to that place", function()
			if not chosen then
				return "Pick a place first"
			end
			return N.blatant.go(chosen, N.blatant.landmarkAt(chosen))
		end)
		heading(page, "Hedge Maze", "right", "Only when a Halloween Carnival Offering was burned this run, from the third morning on.")
		button(page, "Do the whole maze", function()
			return N.blatant.maze("run")
		end)
		UI.buttonPair(page, "Go in", function()
			return N.blatant.maze("enter")
		end, "Get out", function()
			return N.blatant.maze("leave")
		end)
		hint(page, "Flying, walking through walls, speed and jumping are on the Movement page, and every switch can be given a key on the Keybinds page.")
		live(function()
			local b = N.blatant
			if N.inLobby or not b then
				status.Text = "Start a run to use these."
				return
			end
			local c = b.counts
			status.Text = ("%s\nHits %d  ·  Chops %d  ·  Chests %d  ·  Coins %d  ·  Brought %d\nBurned %d  ·  Cooked %d  ·  Ground %d  ·  Eaten %d  ·  Fish %d"):format(Config.N99Auto and "Full Auto is on: these are paused." or (b.status ~= "" and b.status or "Idle."), c.hits, c.chops, c.chests, c.coins, c.brought, c.burned, c.cooked, c.ground, c.eaten, c.fish)
			fishing.Text = Config.N99BFish and (b.fishNote or "") or ""
		end)
	end
	do
		local page = makePage("Christmas", "Santa's missing reindeer: the event's missions, shop tools, presents and candy canes. Everything here looks at what is in the world right now, so it stays quiet when the event is not running.", "Play")
		local X = N.xmas
		local status = UI.infoLine(page, 92)
		local earned = UI.infoLine(page, 74)
		local roster = UI.infoLine(page, 150)
		heading(page, "In Full Auto", "left", "What Full Auto does about the event by itself, between its normal jobs. It never leaves the camp for a reindeer while the camp is under attack or your health is low.")
		toggle(page, "Do the Christmas event", "N99Xmas", "The master switch for everything in this column.")
		toggle(page, "Christmas lights", "N99XLights", "Tangled Lights and the Reindeer Hedge Maze: takes the lights from the lit pine and hangs them tree by tree. Costs one Light Bundle each.")
		toggle(page, "Mail Rescue", "N99XMail", "Sticker to the reindeer's tongue, to the stamp table, into the mailbox, three times. Needs nothing bought.")
		toggle(page, "Stuck In Snow", "N99XSnow", "Vacuums the snow off the reindeer with a Snowblower, and empties the tank somewhere out of the way.")
		toggle(page, "Balance Scales", "N99XScales", "Takes snow off the heavy pan with the Snowblower until it weighs the same as the reindeer.")
		toggle(page, "Lava Moat", "N99XLava", "Vacuums up the snow piles near by and blows it onto the lava until the reindeer can cross.")
		toggle(page, "Injured Reindeer", "N99XInjured", "Builds a Sled, loads the reindeer and brings it to your campfire.")
		toggle(page, "Chubby Reindeer", "N99XChubby", "Loads a crate from the Reindeer Food Shelter onto the Sled and brings it to the hungry reindeer.")
		toggle(page, "Ice Race", "N99XRace", "Three laps round the rink on Ice Skates.")
		UI.segmented(page, "Order", "N99XOrder", { "Free first", "Nearest" }, "Free first: reindeer that need nothing bought are rescued before the ones that need a tool, cheapest tool first. Nearest: simply the closest one.")
		toggle(page, "Buy what a mission needs", "N99XBuy", "From Santa's Sack, with coins, only when a mission that is switched on needs it: Light Bundle, Sled, Snowblower, Ice Skates.")
		UI.slider(page, "Coins kept back", "N99XCoinKeep", 0, 300, 5, function(value)
			return ("%d coins"):format(value)
		end, "Full Auto never buys from the sack if that would leave fewer coins than this.")
		toggle(page, "Open presents, take candy canes", "N99XPresents", "Reward presents are opened the game's own way, which is the only way their candy canes appear.")
		toggle(page, "Clear the place first", "N99XClear", "Kills the wolves and cultists standing around a reindeer before starting on it. Needs fighting switched on.")
		toggle(page, "Level the Reindeer Wrangler", "N99XClassRush", "With that class equipped and below level 3: when enough presents have been opened for its next level (25, then 50), Full Auto leaves the run, claims the level in the lobby and starts again. Level 3 is one more candy cane from every present.")
		toggle(page, "Rescue at night too", "N99XNight", "Off: reindeer wait for daylight, like every other errand.")
		toggle(page, "Empty the snowblower after", "N99XEmptyTank")
		heading(page, "By hand", "right", "The same routines on a button, for a run you are playing yourself. These move your character about the map. Pressing a button while one is running stops it.")
		UI.dropdown(page, "Mission", function()
			local options = { "Nearest" }
			for _, kind in ipairs(X.TYPES) do
				options[#options + 1] = X.LABEL[kind]
			end
			return options
		end, function()
			return Config.N99XPick or "Nearest"
		end, function(option)
			Config.N99XPick = option
		end)
		UI.buttonPair(page, "Do that mission", function()
			if N.inLobby then
				return "Start a run first"
			end
			X.doNearest(Config.N99XPick)
			return "Started"
		end, "Do every mission", function()
			if N.inLobby then
				return "Start a run first"
			end
			X.doAll()
			return "Started"
		end)
		UI.buttonPair(page, "Open every present", function()
			if N.inLobby then
				return "Start a run first"
			end
			X.openAll()
			return "Started"
		end, "Stop", function()
			X.stop = true
			return "Stopping"
		end)
		UI.buttonPair(page, "Go to Santa's Sack", function()
			X.goTo("sack")
			return "Going"
		end, "Go to a reindeer", function()
			X.goTo("mission")
			return "Going"
		end)
		heading(page, "Santa's Sack", "right", "Bought with coins from wherever you stand.")
		UI.buttonPair(page, "Light Bundle", function()
			X.buyButton("Light Bundle")
			return ("%d coins"):format(X.price("Light Bundle"))
		end, "Sled", function()
			X.buyButton("Sled")
			return ("%d coins"):format(X.price("Sled"))
		end)
		UI.buttonPair(page, "Snowblower", function()
			X.buyButton("Snowblower")
			return ("%d coins"):format(X.price("Snowblower"))
		end, "Ice Skates", function()
			X.buyButton("Ice Skates")
			return ("%d coins"):format(X.price("Ice Skates"))
		end)
		heading(page, "Legit help", "right", "For playing it yourself. None of these moves your character, and none needs Full Auto.")
		toggle(page, "Pick up candy canes near me", "N99XLegitCanes", "Canes that burst out of a present are taken once you are close.")
		UI.slider(page, "Candy cane reach", "N99XLegitCaneRange", 6, 30, 1, function(value)
			return ("%d studs"):format(value)
		end)
		toggle(page, "Open presents I walk up to", "N99XLegitPresents")
		toggle(page, "Hang lights as I walk past", "N99XLegitLights", "With a Light Bundle in your hand: takes the plug, and hangs on the next tree, when you are at the game's own prompt distance.")
		toggle(page, "Mark reindeer, presents and the sack", "N99EspXmas", "On the ESP, at any distance. Each reindeer says what it needs.")
		toggle(page, "Mark Christmas blueprints", "N99EspXmasPrints", "The furniture blueprints lying about the Christmas landmarks.")
		heading(page, "Lobby", "left", "Runs only in the lobby.")
		toggle(page, "Open the free lobby present", "N99XLobbyPresent", "Candy canes and diamonds, and now and then a free class.")
		UI.dropdown(page, "Wish list", function()
			local options = {}
			local wishes = X.wishes()
			for _, item in ipairs(X.shop()) do
				if item.kind ~= "Class" then
					options[#options + 1] = ("%s%s  (%d)"):format(wishes[item.name] and "ON  " or "", item.name, item.price)
				end
			end
			if #options == 0 then
				options[1] = "Open this in the lobby"
			end
			return options
		end, function()
			local count = 0
			for _ in pairs(X.wishes()) do
				count += 1
			end
			return count > 0 and ("%d things wanted"):format(count) or "Nothing"
		end, function(option)
			local name = option:gsub("^ON  ", ""):gsub("  %(%d+%)$", "")
			if name ~= "Open this in the lobby" then
				X.wish(name, not X.wishes()[name])
			end
		end, "Pick a thing to put it on the list, pick it again to take it off. In the lobby, anything on the list is bought with candy canes as soon as you can pay for it, cheapest first. Nothing is on it to start with, and classes are never bought for you.")
		local wishLine = UI.infoLine(page, 40)
		live(function()
			local found = N.inLobby or X.active()
			local wanted = {}
			for name in pairs(X.wishes()) do
				wanted[#wanted + 1] = name
			end
			table.sort(wanted)
			wishLine.Text = #wanted > 0 and ("Wish list: " .. table.concat(wanted, ", ")) or "Wish list: empty"
			if N.inLobby then
				earned.Text = ("All runs: %d candy canes, %d reindeer, %.1f h in runs  ·  %d from lobby presents"):format(X.book.life.canes, X.book.life.rescued, X.book.life.seconds / 3600, X.book.life.lobbyCanes)
				roster.Text = ""
				status.Text = X.active() and ("Christmas lobby  ·  Candy canes %d\nStart a run to see the reindeer."):format(tonumber(localPlayer:GetAttribute("CandyCanes")) or 0) or "No Christmas event in this lobby."
				return
			end
			if not found then
				status.Text = "No Christmas event in this run."
				earned.Text, roster.Text = "", ""
				return
			end
			local open, done, byKind = 0, 0, {}
			for _, mission in ipairs(X.missions(false)) do
				if mission.done then
					done += 1
				else
					open += 1
					local label = X.LABEL[mission.kind] or mission.place.Name
					byKind[label] = (byKind[label] or 0) + 1
				end
			end
			local waiting = {}
			for label, count in pairs(byKind) do
				waiting[#waiting + 1] = count > 1 and ("%s x%d"):format(label, count) or label
			end
			table.sort(waiting)
			do
				local s, b = X.session, X.book
				local whole, recent = X.rate()
				local best = {}
				for _, kind in ipairs(X.TYPES) do
					local row = b.kinds[kind]
					if row and row.ok + row.fail > 0 then
						best[#best + 1] = ("%s %d/%d%s"):format(X.LABEL[kind], row.ok, row.ok + row.fail, row.ok > 0 and (" %.0fs"):format(row.seconds / row.ok) or "")
					end
				end
				earned.Text = ("This run: %d candy canes in %d min  ·  %.0f an hour (last half hour %.0f)\nWaves %d calling %d reindeer  ·  rescued %d  ·  failed %d  ·  %d coins spent\nAll runs: %d candy canes, %d rescued, %.1f h\n%s"):format(
					s.canes, s.seconds / 60, whole, recent, s.waves, s.called, s.rescued, s.failed, s.spent, b.life.canes, b.life.rescued, b.life.seconds / 3600, table.concat(best, "  ·  "))
				local rows, mine = {}, N.root()
				for _, mission in ipairs(X.missions(false)) do
					if not mission.done then
						local tool = X.TOOL[mission.kind]
						local needs = tool and (X.has(tool) and (tool .. " (have)") or ("%s (%d coins)"):format(tool, X.price(tool))) or "nothing"
						local tries = X.tried[mission.place] or 0
						local wait = (X.retry[mission.place] or 0) - os.clock()
						local state = Config[X.SWITCH[mission.kind] or ""] == false and "switched off" or tries >= 3 and "given up" or wait > 0 and ("retry in %ds"):format(wait) or tries > 0 and ("try %d"):format(tries + 1) or "waiting"
						rows[#rows + 1] = ("%s  ·  %dm  ·  needs %s  ·  %s"):format(X.LABEL[mission.kind] or mission.place.Name, mine and mission.at and (mission.at - mine.Position).Magnitude or 0, needs, state)
					end
				end
				roster.Text = #rows > 0 and table.concat(rows, "\n", 1, math.min(#rows, 8)) or "No reindeer waiting."
			end
			local c = X.counts
			status.Text = ("Reindeer free %d  ·  waiting %d%s\nCandy canes %d  ·  Coins %d  ·  Presents opened %d\nBought %d (%d coins)  ·  Failed tries %d\n%s"):format(
				done, open, #waiting > 0 and ("  (" .. table.concat(waiting, ", ") .. ")") or "", tonumber(localPlayer:GetAttribute("CandyCanes")) or 0, tonumber(localPlayer:GetAttribute("Coins")) or 0,
				c.presents, c.bought, c.spent, c.failed, X.status ~= "" and X.status or "")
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
		toggle(page, "Missing kids", "N99EspKids", "Each one says whether it can be picked up right now: collectable, locked in (and what drops the key), not collectable yet, or collectable but you have no sack or no room in it.")
		toggle(page, "Other players", "N99EspPlayers", "Everyone else in the run, with their health, at any distance.")
		heading(page, "Things", "right")
		toggle(page, "Chests not opened yet", "N99EspChests")
		toggle(page, "Tools and weapons", "N99EspTools")
		toggle(page, "Armour", "N99EspArmour")
		toggle(page, "Only better than mine", "N99EspBetter", "Tools, weapons and armour are marked only when they beat what you carry or wear: with an Old Flashlight, only a better flashlight is marked. Things you use up or throw are always marked.")
		toggle(page, "Always mark top tier", "N99EspTop", "The best of each line (Strong, Giant, Infernal, Chainsaw, Morningstar, Raygun and the like) is marked in its own colour at any distance, whether or not you have one.")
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
