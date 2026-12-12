-- ── 99 Nights: full auto ─────────────────────────────────────────────────────────
;(function()
	local N = BeyRivals
	local World, Act, Travel = N.world, N.act, N.travel
	local log = N.log
	local LOBBY = N.inLobby
	local function say(name, detail)
		if N.task ~= name then
			log(("task: %s %s"):format(name, detail or ""))
		end
		N.task, N.detail = name, detail or ""
	end

	-- ── lobby: start a solo run ─────────────────────────────────────────────────
	if LOBBY then
		local function press(button)
			if not button then
				return false
			end
			local fired = false
			for _, signal in ipairs({ "MouseButton1Down", "MouseButton1Click", "Activated" }) do
				for _, connection in ipairs(getconnections(button[signal])) do
					pcall(connection.Function)
					fired = true
				end
			end
			return fired
		end
		-- Lobby notes: what the lobby offers (badge rewards, daily quests) is only visible here
		-- and the stay is short, so it is written down on every visit for building from later.
		task.spawn(function()
			task.wait(2)
			pcall(function()
				local out = { "lobby recon " .. os.date("!%Y-%m-%d %H:%M:%S") }
				local words = { "badge", "quest", "daily", "claim", "reward", "achiev", "medal", "code", "gift", "spin", "login" }
				local function wanted(name)
					local lower = name:lower()
					for _, word in ipairs(words) do
						if lower:find(word, 1, true) then
							return true
						end
					end
					return false
				end
				local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
				for _, remote in ipairs(events and events:GetChildren() or {}) do
					if wanted(remote.Name) then
						out[#out + 1] = "remote " .. remote.ClassName .. " " .. remote.Name
					end
				end
				for _, thing in ipairs(localPlayer.PlayerGui:GetDescendants()) do
					if (thing:IsA("GuiObject") or thing:IsA("LayerCollector")) and wanted(thing.Name) and #out < 400 then
						local text = (thing:IsA("TextLabel") or thing:IsA("TextButton")) and (" = " .. thing.Text:sub(1, 80)) or ""
						out[#out + 1] = ("gui %s [%s] visible=%s%s"):format(thing:GetFullName():sub(-90), thing.ClassName, tostring(thing:IsA("GuiObject") and thing.Visible or thing:IsA("LayerCollector") and thing.Enabled), text)
					end
				end
				for _, thing in ipairs(game:GetService("CollectionService"):GetTagged("Interaction")) do
					out[#out + 1] = ("interaction %s -> %s (%s)"):format(thing:GetFullName():sub(-70), tostring(thing:GetAttribute("Interaction")), tostring(thing:GetAttribute("InteractLabel")))
				end
				for key, value in pairs(localPlayer:GetAttributes()) do
					out[#out + 1] = ("player attr %s = %s"):format(key, tostring(value):sub(1, 60))
				end
				for _, module in ipairs(localPlayer.PlayerScripts:GetDescendants()) do
					if module:IsA("ModuleScript") and wanted(module.Name) then
						out[#out + 1] = "module " .. module:GetFullName():sub(-80)
						local ok, source = pcall(decompile, module)
						if ok and type(source) == "string" then
							pcall(writefile, "TwentyOne/n99_lobby_" .. module.Name .. ".lua", source)
						end
					end
				end
				writefile("TwentyOne/n99_lobby_recon.txt", table.concat(out, "\n"))
			end)
		end)
		-- Lobby rewards, claimed on every visit before a run starts. Read from the lobby's own
		-- code: an earned badge is an attribute <badge id>=true on Player.UnclaimedBadges and is
		-- paid by RequestClaimBadgeDiamonds:FireServer(id); a finished daily quest is a folder
		-- under Player.DailyQuests with Completed and not Rewarded, paid by
		-- RequestClaimDailyRequestReward:InvokeServer(QuestNumber). Both are earned by playing.
		N.lobbyClaims = { badges = 0, quests = 0, diamonds = 0 }
		task.spawn(function()
			task.wait(4)
			if Config.N99LobbyClaims == false then
				return
			end
			local ok, problem = pcall(function()
				local before = tonumber(localPlayer:GetAttribute("Diamonds")) or 0
				local notes = {}
				local unclaimed = localPlayer:FindFirstChild("UnclaimedBadges") or localPlayer:WaitForChild("UnclaimedBadges", 6)
				for id, value in pairs(unclaimed and unclaimed:GetAttributes() or {}) do
					if value == true then
						N.send("RequestClaimBadgeDiamonds", tonumber(id) or id)
						N.lobbyClaims.badges += 1
						notes[#notes + 1] = "badge " .. tostring(id)
						task.wait(0.5)
					end
				end
				local quests = localPlayer:FindFirstChild("DailyQuests")
				if quests and quests:GetAttribute("QuestDay") == workspace:GetAttribute("DailyQuestDay") then
					for _, quest in ipairs(quests:GetChildren()) do
						if quest:GetAttribute("Completed") and not quest:GetAttribute("Rewarded") then
							local result = N.ask("RequestClaimDailyRequestReward", quest:GetAttribute("QuestNumber"))
							local paid = type(result) == "table" and result.Success == true
							N.lobbyClaims.quests += paid and 1 or 0
							notes[#notes + 1] = ("daily quest %s (%s): %s"):format(tostring(quest:GetAttribute("QuestNumber")), tostring(quest:GetAttribute("Description")), paid and "paid" or "refused")
							task.wait(0.5)
						end
					end
				end
				-- Today's three daily quests only exist once the lobby board's lever has been
				-- pulled (Player.DailyQuests.QuestDay lags workspace.DailyQuestDay until then).
				-- Pulled by hand on day 408 with the board's own prompt; done here every visit
				-- that finds the day not rolled yet, so the Errands badges count up by themselves.
				if Config.N99DailyRoll ~= false and fireproximityprompt and workspace:GetAttribute("DailyQuestDay") ~= nil and (not quests or quests:GetAttribute("QuestDay") ~= workspace:GetAttribute("DailyQuestDay")) then
					local board = workspace:FindFirstChild("DailyQuests")
					local prompt = board and board:FindFirstChild("ProximityPrompt", true)
					if prompt then
						pcall(fireproximityprompt, prompt)
						task.wait(3)
						quests = localPlayer:FindFirstChild("DailyQuests")
						local rolled = quests and quests:GetAttribute("QuestDay") == workspace:GetAttribute("DailyQuestDay")
						local list = {}
						for _, quest in ipairs(rolled and quests:GetChildren() or {}) do
							list[#list + 1] = tostring(quest:GetAttribute("Description"))
						end
						notes[#notes + 1] = ("daily quests for day %s: %s"):format(tostring(workspace:GetAttribute("DailyQuestDay")), rolled and ("rolled (" .. table.concat(list, " / ") .. ")") or "the lever did not answer")
					end
				end
				-- A class whose level-up quests are done shows CanLevelUp=true on its entry in
				-- Player.ClassProgress; the lobby's own button sends
				-- RequestLevelUpClass:FireServer(class name). (Never RequestLevelSkipClass: that
				-- one is paid for.)
				local progress = localPlayer:FindFirstChild("ClassProgress")
				for _, entry in ipairs(progress and progress:GetChildren() or {}) do
					local stats = {}
					for key, value in pairs(entry:GetAttributes()) do
						stats[#stats + 1] = key .. "=" .. tostring(value)
					end
					table.sort(stats)
					if entry:GetAttribute("CanLevelUp") == true then
						local level = entry:GetAttribute("Level")
						N.send("RequestLevelUpClass", entry.Name)
						task.wait(2)
						notes[#notes + 1] = ("class %s levelled up: %s -> %s (before {%s}; after: pelts %s, wolves %s, can level again %s)"):format(entry.Name, tostring(level), tostring(entry:GetAttribute("Level")), table.concat(stats, ","), tostring(entry:GetAttribute("ConsumePelt")), tostring(entry:GetAttribute("WolfKills")), tostring(entry:GetAttribute("CanLevelUp")))
						if N.history then
							N.history(("LOBBY class %s level %s -> %s"):format(entry.Name, tostring(level), tostring(entry:GetAttribute("Level"))))
						end
					else
						notes[#notes + 1] = ("class %s {%s}"):format(entry.Name, table.concat(stats, ","))
					end
					if entry.Name == "Big Game Hunter" then
						-- the run reads these: the server only repeats a counter when it moves
						pcall(writefile, "NinetyNineNights/bgh_stats.txt", ("%s %s"):format(tostring(entry:GetAttribute("ConsumePelt") or 0), tostring(entry:GetAttribute("WolfKills") or 0)))
						pcall(writefile, "NinetyNineNights/bgh_level.txt", tostring(entry:GetAttribute("Level") or 1))
					end
				end
				task.wait(1.5)
				local now = tonumber(localPlayer:GetAttribute("Diamonds")) or 0
				N.lobbyClaims.diamonds = now - before
				local line = ("%s LOBBY CLAIMS: %d badges, %d daily quests; diamonds %d -> %d; %s\n"):format(os.date("!%H:%M:%S"), N.lobbyClaims.badges, N.lobbyClaims.quests, before, now, #notes > 0 and table.concat(notes, ", ") or "nothing waiting")
				appendfile(N.FOLDER .. "/log.txt", line)
			end)
			if not ok then
				pcall(appendfile, N.FOLDER .. "/log.txt", ("%s LOBBY CLAIMS failed: %s\n"):format(os.date("!%H:%M:%S"), tostring(problem)))
			end
		end)
		N.loop("lobby", 1, function()
			if not Config.N99Auto or not Config.N99AutoStart then
				say("Lobby", "Full Auto is off.")
				return
			end
			if not N.alive_() then
				return
			end
			local gui = localPlayer.PlayerGui:FindFirstChild("Interface")
			local create = gui and gui:FindFirstChild("LobbyCreate")
			if create and create.Visible then
				say("Lobby", "Making a party of one")
				-- "customize": BIOME / HARDCORE / MINI BIOME, each a drop-down whose SelectedText
				-- shows the choice (TeleporterExtras: Hardcore Off/On, Biome Random/Snow/
				-- Volcanic/Jungle, MiniBiome Random/Fairy/Bees).
				local function choose(option, value)
					local panel = create:FindFirstChild("ExtrasPanel", true)
					local row = panel and panel:FindFirstChild(option, true)
					local selected = row and row:FindFirstChild("SelectedText", true)
					if not selected then
						return "no such option"
					end
					if selected.Text == value then
						return "already " .. value
					end
					if not panel.Visible then
						press(create:FindFirstChild("ExtrasButton", true))
						task.wait(0.5)
					end
					press(row:FindFirstChild("OptionButton"))
					task.wait(0.5)
					local holder = row:FindFirstChild("HolderFrame", true)
					press(holder and holder:FindFirstChild(value))
					task.wait(0.5)
					return selected.Text == value and ("set to " .. value) or ("still " .. selected.Text)
				end
				local picked = {}
				if Config.N99Hardcore then
					picked[#picked + 1] = "Hardcore " .. choose("HardcoreOption", "On")
				end
				if Config.N99Biome and Config.N99Biome ~= "Random" then
					picked[#picked + 1] = "Biome " .. choose("BiomeOption", Config.N99Biome)
				end
				if Config.N99MiniBiome and Config.N99MiniBiome ~= "Random" then
					picked[#picked + 1] = "Mini biome " .. choose("MiniBiomeOption", Config.N99MiniBiome)
				end
				if #picked > 0 then
					pcall(appendfile, N.FOLDER .. "/log.txt", ("%s LOBBY party options: %s\n"):format(os.date("!%H:%M:%S"), table.concat(picked, "; ")))
					if Config.N99Hardcore and not picked[1]:find("On", 1, true) then
						-- not what was asked for: do not start a normal run in its place
						task.wait(3)
						return
					end
				end
				local list = create:FindFirstChild("ButtonList", true)
				press(list and list:FindFirstChild("Button1"))
				task.wait(0.6)
				press(create:FindFirstChild("CreateButton", true))
				task.wait(6)
				return
			end
			-- An empty pad: nobody else standing on it.
			local mine = N.root()
			local best, bestGap
			for index = 1, 3 do
				local pad = workspace:FindFirstChild("Teleporter" .. index)
				local zone = pad and pad:FindFirstChild("BeamPart")
				if zone then
					local busy = false
					for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
						local other = player ~= localPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
						if other and N.gap(other.Position, zone.Position) < 13 then
							busy = true
						end
					end
					local distance = N.gap(zone.Position, mine.Position)
					if not busy and (not bestGap or distance < bestGap) then
						best, bestGap = zone, distance
					end
				end
			end
			if best then
				say("Lobby", "Walking to an empty pad")
				if bestGap < 3 then
					-- Standing on it with no menu: step off and back on.
					Travel.to(best.Position + Vector3.new(14, 0, 0), 3, nil, 6)
				end
				Travel.to(best.Position, 2, nil, 25)
				task.wait(1.5)
			else
				say("Lobby", "Every pad is taken, waiting")
			end
		end)
		return
	end

	-- ── choices ─────────────────────────────────────────────────────────────────
	local NIGHT_RADIUS = 30
	local clearAround
	local skipFoe = {}
	---The server counts swings about three a second whatever the tool says.
	local function swingGap(tool)
		local own = tonumber(tool:GetAttribute("ToolCooldown")) or 0.5
		-- Sent twice as often as the tool is counted, so no counted swing is ever late.
		return Config.N99Teleport and math.clamp(N.swingEvery(tool) * 0.4, 0.12, 0.35) or own + 0.03
	end
	---How far out something hostile is dealt with. Teleporting, it is cleared well before it can shoot.
	local function reachOut()
		return Config.N99Teleport and math.max(Config.N99FightRange, 45) or Config.N99FightRange
	end
	local function hpLow()
		return World.health < World.maxHealth * Config.N99RetreatHp / 100
	end
	---How long the fire will last. FuelTarget is what the next level costs, not a tank size,
	---so the fire is judged in seconds of burning.
	local function fireLasts()
		local rate = (World.burnRate and World.burnRate > 0.05) and World.burnRate or 0.35
		return World.fuel / rate
	end
	---"urgent": about to go out. "want": below what the settings ask for. nil: fine.
	local function fireNeed()
		local lasts = fireLasts()
		if lasts < 90 or World.fuel < 20 then
			return "urgent"
		end
		if lasts < Config.N99FuelMinutes * 60 then
			return "want"
		end
		local night = math.max(World.lengths and World.lengths.Night or 0, 150)
		if World.state == "Day" and World.left < 90 and lasts < World.left + night * 1.15 then
			return "want"
		end
		if World.state == "Night" and lasts < World.left + 45 then
			return "want"
		end
		return nil
	end
	local function inRange(position)
		return N.gap(position, N.firePosition()) <= math.max(60, (World.range or 9e9) - 8)
	end
	---Can the tool in hand finish this before it does real harm?
	local function winnable(foe)
		if foe.monster then
			return false
		end
		if Config.N99Teleport then
			return not (skipFoe[foe.model] and os.clock() < skipFoe[foe.model])
		end
		local tool = N.bestTool("enemy")
		if not tool then
			return false
		end
		local damage = tonumber(tool:GetAttribute("WeaponDamage")) or 5
		local seconds = foe.health / (damage / ((tonumber(tool:GetAttribute("ToolCooldown")) or 0.5) + 0.05))
		-- Everything hostile beside it joins in, so the whole pack is counted.
		local taken = 0
		for _, other in ipairs(N.enemies(26, foe.part.Position)) do
			if other.monster then
				return false
			end
			seconds += other == foe and 0 or other.health / (damage / ((tonumber(tool:GetAttribute("ToolCooldown")) or 0.5) + 0.05))
		end
		for _, other in ipairs(N.enemies(26, foe.part.Position)) do
			taken += (math.floor(seconds / other.cooldown) + 1) * other.damage * 0.6
		end
		return taken < World.health - 35
	end
	local dangers, dangersAt = {}, -9
	---False when something I cannot beat is close to that spot.
	local function safe(position)
		-- No errand that cannot be finished and walked home from before dark.
		if Config.N99CampAtNight and not Config.N99Teleport and N.gap(position, N.firePosition()) > 70 then
			local mine = N.root()
			local trip = mine and (N.gap(mine.Position, position) + N.gap(position, N.firePosition())) or 0
			if World.state ~= "Day" or trip / 19 + 15 > (World.left or 0) then
				return false
			end
		end
		if os.clock() - dangersAt > 1.5 then
			dangersAt, dangers = os.clock(), {}
			for _, foe in ipairs(N.enemies(900)) do
				if not winnable(foe) then
					dangers[#dangers + 1] = foe
				end
			end
		end
		for _, foe in ipairs(dangers) do
			if foe.part.Parent and N.gap(foe.part.Position, position) < (foe.monster and 130 or (tonumber(foe.model:GetAttribute("AggroRange")) or 40) + 12) then
				return false
			end
		end
		return true
	end
	N.say, N.safe = say, safe
	---Why a calm errand should be dropped right now, or nil.
	local function trouble()
		N.refresh()
		if not N.alive_() then
			return "dead"
		end
		if hpLow() and World.campGap > 12 then
			return "hurt"
		end
		for _, foe in ipairs(N.enemies(math.max(reachOut(), 75))) do
			if foe.distance <= reachOut() or (foe.monster or (foe.distance <= 30 and not winnable(foe))) then
				return "enemy"
			end
		end
		if World.state == "Night" and Config.N99CampAtNight and World.campGap > NIGHT_RADIUS + 15 then
			return "night"
		end
		if World.state == "Day" and Config.N99CampAtNight and World.left < (Config.N99Teleport and 0 or World.campGap / 22) + 10 and World.campGap > NIGHT_RADIUS then
			return "dusk"
		end
		return nil
	end
	local function calm()
		return trouble() ~= nil
	end
	local function calmOrFire()
		return trouble() ~= nil or fireNeed() == "urgent"
	end
	local function atCamp()
		return World.campGap <= 20
	end
	local function goCamp(why, stop)
		say("Going to camp", why)
		local offset = Vector3.new(7, 0, 0)
		return Travel.to(N.firePosition() + offset, 5, stop, 80)
	end
	local function onlyDeath()
		return not N.alive_()
	end
	local skip = {}
	local fightRef
	---Teleporting: whatever guards a spot is killed from the air before landing there.
	function clearAround(position)
		if not (Config.N99Teleport and Config.N99Fight) or N.gap(position, N.root().Position) < 30 then
			return false
		end
		for _, foe in ipairs(N.enemies(45, position)) do
			if foe.monster then
				return false
			end
			if winnable(foe) then
				fightRef({ foe })
				return true
			end
		end
		return false
	end
	---Walks to a thing; one that cannot be reached is left alone for a few minutes.
	local function walkTo(thing, within, stop, limit)
		local where = N.pivot(thing)
		if not where then
			return false
		end
		if clearAround(where) then
			return false
		end
		if Travel.to(where, within, stop, limit) then
			return true
		end
		if Travel.why == "blocked" or Travel.why == "lava" then
			skip[thing] = os.clock() + (Travel.why == "lava" and 1200 or 240)
			log(("cannot reach %s (%s), leaving it for now"):format(thing.Name, Travel.why))
		end
		return false
	end
	local function skipped(instance)
		local untill = skip[instance]
		return untill ~= nil and os.clock() < untill
	end
	local function nearest(list, from)
		local best, bestGap
		for _, instance in ipairs(list) do
			local position = N.pivot(instance)
			local distance = position and N.gap(position, from)
			if distance and (not bestGap or distance < bestGap) then
				best, bestGap = instance, distance
			end
		end
		return best, bestGap
	end
	local function ground(filter)
		local found = {}
		for _, item in ipairs(N.items()) do
			local owner = item:GetAttribute("Owner")
			if item.PrimaryPart and not skipped(item) and not item:GetAttribute("Locked") and (owner == nil or owner == localPlayer.UserId) then
				local kind = N.kindOf(item)
				local position = item.PrimaryPart.Position
				if filter(item, kind, position) and safe(position) then
					found[#found + 1] = item
				end
			end
		end
		return found
	end
	local function nearFire(position, within)
		return N.gap(position, N.firePosition()) <= (within or 45)
	end

	---Stands where both an item and the place it is going are within the server's reach.
	local RELAY = 52
	local function reachBoth(itemPosition, destination, stop)
		local mine = N.root()
		if N.gap(mine.Position, itemPosition) <= RELAY and N.gap(mine.Position, destination) <= RELAY then
			return true
		end
		local span = N.gap(itemPosition, destination)
		if span > RELAY * 2 - 6 then
			return false
		end
		local along = math.clamp(span - RELAY + 6, 0, RELAY - 6)
		local direction = Vector3.new(itemPosition.X - destination.X, 0, itemPosition.Z - destination.Z)
		local point = destination + (direction.Magnitude > 0.1 and direction.Unit * math.max(along, 7) or Vector3.new(7, 0, 0))
		return Travel.to(point, 4, stop, 60)
	end

	-- ── crafting plan ───────────────────────────────────────────────────────────
	local craftFails, noRoom = {}, {}
	local function price(name)
		local folder = game:GetService("ReplicatedStorage"):FindFirstChild("Crafting Table")
		local entry = folder and folder:FindFirstChild(name)
		if not entry then
			return nil
		end
		return {
			wood = tonumber(entry:GetAttribute("WoodPrice")) or 0, scrap = tonumber(entry:GetAttribute("ScrapPrice")) or 0,
			gems = tonumber(entry:GetAttribute("GemPrice")) or 0, green = tonumber(entry:GetAttribute("GreenGemPrice")) or 0,
			tier = tonumber(entry:GetAttribute("Tier")) or 1,
		}
	end
	---How many of a thing I have: in the hotbar, as a blueprint, or already standing at the camp.
	local function have(name)
		local count = 0
		for _, tool in ipairs(N.inventory()) do
			if tool.Name == name or tool.Name == name .. " Blueprint" then
				count += 1
			end
		end
		local structures = workspace:FindFirstChild("Structures")
		for _, built in ipairs(structures and structures:GetChildren() or {}) do
			if built.Name == name then
				count += 1
			end
		end
		return count
	end
	local function owns(name)
		return have(name) > 0
	end
	---The next thing worth crafting, with what it still needs. Cheapest useful things first,
	---the bench upgrade as soon as it can be paid for.
	if Config.N99FarmPlots == 3 and not Config.N99FarmBumped then
		Config.N99FarmPlots, Config.N99FarmBumped = 10, true
	end
	local function nextCraft()
		local wants = {}
		if Config.N99CraftMap and not owns("Map") then
			wants[#wants + 1] = "Map"
		end
		if Config.N99CraftBench and World.bench < 5 then
			wants[#wants + 1] = "Crafting Bench " .. (World.bench + 1)
		end
		if Config.N99CraftBeds then
			for _, bed in ipairs({ "Old Bed", "Regular Bed", "Good Bed", "Giant Bed" }) do
				if not owns(bed) then
					wants[#wants + 1] = bed
				end
			end
		end
		if Config.N99CraftMachines then
			-- The night-skipper first (it shortens the whole run), then free fuel.
			-- The lightning rod first: storms hit for a quarter of full health a strike, anywhere.
			for _, machine in ipairs({ "Lightning Rod", "Temporal Accelerometer", "Oil Drill", "Crock Pot", "Respawn Capsule", "Weather Machine", "Biofuel Processor", "Recycler" }) do
				if not owns(machine) then
					wants[#wants + 1] = machine
				end
			end
		end
		-- (The setting now starts at ten.) Each is 10 wood, a night is nine days and a plot bears every two, and
		-- carrots (Carrot Cake), pumpkins (taming a bear or a mammoth) and corn all come
		-- from them. Three plots left 3 carrots and no pumpkin at Day 480.
		-- Bee boxes give honeycomb every two days (the Beekeeper's tablet unlocks them).
		if Config.N99CraftMachines and Config.N99Bees ~= false and have("Bee Box") < 5 then
			wants[#wants + 1] = "Bee Box"
		end
		-- (The bench refuses "Enchanted Farm Plot"; it is not asked for.)
		if Config.N99CraftFarm and have("Farm Plot") < Config.N99FarmPlots then
			wants[#wants + 1] = "Farm Plot"
		end
		-- Beds raise how many days each night counts for and the bench unlocks better beds,
		-- so together they are the essentials: nothing optional may spend what they still need.
		local benchName = Config.N99CraftBench and World.bench < 5 and ("Crafting Bench " .. (World.bench + 1)) or nil
		local benchCost = benchName and price(benchName)
		local essential = { [benchName or ""] = true, ["Old Bed"] = true, ["Regular Bed"] = true, ["Good Bed"] = true, ["Giant Bed"] = true }
		local reserve = { wood = 0, scrap = 0 }
		for _, name in ipairs(wants) do
			local cost = essential[name] and price(name)
			if cost and cost.tier <= World.bench then
				reserve.wood += cost.wood
				reserve.scrap += cost.scrap
			end
		end
		local best, bestCost, bestShort, bestMissing
		for _, name in ipairs(wants) do
			local cost = price(name)
			if cost and not essential[name] and ((reserve.wood > 0 and cost.wood > 0 and World.wood - cost.wood < reserve.wood) or (reserve.scrap > 0 and cost.scrap > 0 and World.scrap - cost.scrap < reserve.scrap)) then
				cost = nil
			end
			if cost and cost.tier <= World.bench and (craftFails[name] or 0) < 3 and noRoom[name] ~= World.level then
				local short = {
					wood = math.max(0, cost.wood - World.wood), scrap = math.max(0, cost.scrap - World.scrap),
					gems = math.max(0, cost.gems - World.gems), green = math.max(0, cost.green - World.greenGems),
				}
				local missing = short.wood + short.scrap + (short.gems + short.green) * 50
				-- Among essentials, whatever can be paid for soonest goes first; beds count now, the bench later.
				if essential[name] then
					missing -= 100000
				elseif name == "Temporal Accelerometer" and short.gems + short.green == 0 then
					-- A skipped night is 1:45 of every 4:45 back, for the rest of the run (and during
					-- Christmas, a reindeer wave every 3 minutes instead of every 4:45). With the green
					-- gem in hand it is saved for ahead of every 10-wood farm plot: on 12 Dec a run sat
					-- at Day 164 with 4 green gems, 8 wood and no skipper because "cheapest first"
					-- kept spending the wood.
					missing -= 50000
				end
				if not bestMissing or missing < bestMissing then
					best, bestCost, bestShort, bestMissing = name, cost, short, missing
				end
			end
		end
		if not best and benchCost then
			-- Nothing affordable: gather toward the bench.
			return benchName, benchCost, {
				wood = math.max(0, benchCost.wood - World.wood), scrap = math.max(0, benchCost.scrap - World.scrap),
				gems = math.max(0, (price(benchName).gems) - World.gems), green = math.max(0, (price(benchName).green) - World.greenGems),
			}
		end
		return best, bestCost, bestShort
	end
	local function describe(name, short)
		local parts = {}
		for _, key in ipairs({ "wood", "scrap", "gems", "green" }) do
			if short[key] > 0 then
				parts[#parts + 1] = ("%d %s"):format(short[key], key == "green" and "green gems" or key)
			end
		end
		return #parts == 0 and (name .. " (ready)") or ("%s, needs %s more"):format(name, table.concat(parts, ", "))
	end

	-- ── tasks ───────────────────────────────────────────────────────────────────
	local fightInner
	local fight
	function fight(list)
		N.fighting = true
		local ok, result = pcall(fightInner, list)
		N.fighting = false
		if not ok then
			N.land()
			error(result, 0)
		end
		return result
	end
	N.fight = fight
	-- ── the camp comes first: cultists at the fire are killed the moment they show up,
	-- whatever else was going on and however far away it was ──
	local function campRaiders(fromMe)
		local out = {}
		if Config.N99DefendCamp == false or not Config.N99Fight or LOBBY then
			return out
		end
		local fire = N.firePosition()
		for _, foe in ipairs(N.enemies(fromMe and 160 or 85, (not fromMe) and fire or nil)) do
			if foe.model.Name:find("Cultist", 1, true) and N.gap(foe.part.Position, fire) <= 85 then
				out[#out + 1] = foe
			end
		end
		return out
	end
	N.loop("campwatch", 0.5, function()
		N.campAlarm = N.alive_() and Config.N99Auto and #campRaiders() > 0 or false
	end)
	local function defendCamp()
		if not N.campAlarm or hpLow() then
			return false
		end
		local raiders = campRaiders()
		if #raiders == 0 then
			return false
		end
		local started, from, health = os.clock(), World.campGap, World.health
		say("Defending the camp", ("%d cultists at the fire"):format(#raiders))
		if World.campGap > 60 then
			N.hover(N.firePosition() + Vector3.new(0, 45, 0))
			task.wait(0.25)
		end
		local killed = 0
		while N.alive_() and Config.N99Auto and os.clock() - started < 45 and not hpLow() and os.clock() - (N.danger or 0) > 4 do
			N.refresh()
			local mine = campRaiders(true)
			if #mine == 0 then
				break
			end
			killed += #mine
			fight(mine)
		end
		N.refresh()
		log(("CAMP DEFENCE: came from %d studs, %d cultists at the fire, cleared in %.1fs (%d still there); health %d -> %d"):format(from, #raiders, os.clock() - started, #campRaiders(), health, World.health))
		return true
	end
	N.defendCamp = defendCamp
	function fightInner(list)
		local foe = list[1]
		for _, other in ipairs(list) do
			-- Cornered at the fire it fights anyway; otherwise anything too strong means leaving.
			if not winnable(other) and not (World.campGap < 12 and other.distance < 9 and not other.monster) then
				-- Something that cannot be killed: be somewhere else. The lit camp if it is not
				-- there too, otherwise a long way off on the far side.
				local threat = other.part.Position
				if N.gap(threat, N.firePosition()) > 90 and World.fuel > 20 then
					if World.campGap > 10 then
						say("Evading", other.model.Name)
						if Config.N99Teleport then
							-- Up over the lit camp for a moment, out of anything's reach, then down.
							Travel.exact(N.firePosition() + Vector3.new(0, 60, 0), 3.5)
						end
						goCamp("getting away from " .. other.model.Name, onlyDeath)
						log(("evaded %s to the camp"):format(other.model.Name))
					else
						say("Evading", other.model.Name .. " is about; staying in the light")
						task.wait(0.3)
					end
				else
					local mine = N.root()
					local awayDir = Vector3.new(mine.Position.X - threat.X, 0, mine.Position.Z - threat.Z)
					awayDir = awayDir.Magnitude > 1 and awayDir.Unit or Vector3.new(1, 0, 0)
					local spot = threat + awayDir * 260
					local limit = math.max(80, (World.range or 400) - 30)
					local fromFire = Vector3.new(spot.X - N.firePosition().X, 0, spot.Z - N.firePosition().Z)
					if fromFire.Magnitude > limit then
						spot = N.firePosition() + fromFire.Unit * limit
					end
					say("Evading", other.model.Name)
					Travel.to(Vector3.new(spot.X, mine.Position.Y, spot.Z), 6, onlyDeath, 30)
					log(("evaded %s: now %d studs from it"):format(other.model.Name, N.gap(N.root().Position, threat)))
				end
				return true
			end
		end
		-- The weapon is chosen for this fight: whichever kills these targets soonest.
		local healths = {}
		for _, other in ipairs(list) do
			if not other.monster then
				healths[#healths + 1] = other.health
			end
		end
		local tool, eta = N.bestWeapon(healths)
		tool = tool or N.bestTool("enemy")
		if not tool then
			goCamp("nothing to fight with")
			return true
		end
		N.weapon = ("%s (should take %.1fs)"):format(tool.Name, eta or 0)
		say("Fighting", ("%s, %d studs"):format(foe.model.Name, foe.distance))
		Act.equip(tool)
		local cooldown = swingGap(tool)
		local started, last, landed = os.clock(), 0, 0
		local hum, mine = N.humanoid(), N.root()
		local foeHum = foe.model:FindFirstChildOfClass("Humanoid")
		if Config.N99Teleport then
			-- Swings count from 80 studs and each target has its own cooldown, so it hangs in
			-- the air over the pack, out of reach, and hits every one of them at once.
			local folder = workspace:FindFirstChild("Characters")
			local function dead(target)
				local targetHum = target.model:FindFirstChildOfClass("Humanoid")
				return target.model.Parent ~= folder or not target.part.Parent or (targetHum and targetHum.Health <= 0)
			end
			local healthBefore = World.health
			local centre = foe.part.Position
			local landed, refused, killed, names = 0, 0, 0, {}
			local counted = {}
			local reequipped = false
			N.hover(centre + Vector3.new(0, 56, 0))
			if N.gap(centre, mine.Position) > 70 then
				task.wait(0.5)
			end
			Act.equip(tool, true)
			while N.alive and Config.N99Auto and N.alive_() and os.clock() - started < 30 and os.clock() - (N.danger or 0) > 4 do
				-- A fight that is being lost is left at once: at the stronghold one took the
				-- character from 100 to 23 in eight seconds with nothing checking.
				N.refresh()
				if World.health < World.maxHealth * 0.5 then
					N.hover(N.firePosition() + Vector3.new(0, 70, 0))
					N.bailed = os.clock()
					log(("left the fight at %d health (was %d): over the camp to heal"):format(World.health, healthBefore))
					task.wait(0.8)
					break
				end
				local pack = {}
				for _, other in ipairs(N.enemies(42, centre)) do
					if not other.monster and not (skipFoe[other.model] and os.clock() < skipFoe[other.model]) then
						pack[#pack + 1] = other
					end
				end
				if #pack == 0 then
					break
				end
				-- Follow the nearest of them so the whole pack stays inside the reach.
				-- Never the same spot twice running: bolts aimed at where it was go wide.
				centre = pack[1].part.Position
				N.hover(centre + Vector3.new(math.random(-14, 14), 56 + math.random(-4, 6), math.random(-14, 14)))
				for _, target in ipairs(pack) do
					counted[target.model] = counted[target.model] or { hits = 0, misses = 0, name = target.model.Name, target = target, health = target.health }
					local record = counted[target.model]
					Act.swing(target.model, tool, function(ok)
						if ok then
							landed += 1
							record.hits += 1
							record.misses = 0
						else
							refused += 1
							record.misses += 1
						end
					end)
				end
				task.wait(cooldown)
				for model, record in pairs(counted) do
					if not record.done and dead(record.target) then
						record.done = true
						killed += 1
						names[#names + 1] = record.name
					elseif not record.done and record.misses >= 12 then
						record.done = true
						if record.hits == 0 then
							-- Never once counted: it is not something that can be fought (a pet, a
							-- harmless creature). Left out of everything unless it turns out to bite.
							N.ignored[model] = os.clock() + 1800
							log(("%s cannot be hurt at all; ignoring it"):format(record.name))
						else
							skipFoe[model] = os.clock() + 20
							log(("could not hurt %s: %d counted, %d refused in a row"):format(record.name, record.hits, record.misses))
						end
					end
				end
				if landed == 0 and refused >= 4 and not reequipped then
					reequipped = true
					Act.equip(tool, true)
				end
				N.refresh()
				if World.health < World.maxHealth * 0.3 then
					break
				end
			end
			N.land()
			-- What the kills prove about this weapon: every dead target lost all the health it had.
			local dealt, dealtHits = 0, 0
			for _, record in pairs(counted) do
				if record.done and record.hits > 0 and dead(record.target) then
					dealt += record.health
					dealtHits += record.hits
				end
			end
			local fought = 0
			for _ in pairs(counted) do
				fought += 1
			end
			-- Only a one-on-one fight says cleanly how often this weapon is counted.
			if fought == 1 then
				N.noteSwings(tool, landed + refused, landed, os.clock() - started, 1)
			end
			if dealtHits > 0 and N.toolStats[tool.Name] == nil then
				N.noteSwings(tool, 0, 0, 0, 1)
			end
			if dealtHits > 0 then
				local stats = N.toolStats[tool.Name]
				-- Overkill on the last swing makes this a floor, which is all hitDamage uses it for.
				stats.dealt = (stats.dealt or 0) + dealt
				stats.dealtHits = (stats.dealtHits or 0) + dealtHits
			end
			N.stats.kills += killed
			if killed > 0 then
				log(("killed %d from the air (%s): %d swings counted, %d refused, health %d -> %d"):format(killed, table.concat(names, ", "), landed, refused, healthBefore, World.health))
			end
			if World.health < World.maxHealth * 0.3 then
				goCamp("health is low", onlyDeath)
			else
				Travel.jump(centre, 4)
			end
			return true
		end
		while N.alive and Config.N99Auto and N.alive_() and foe.model.Parent and foe.part.Parent and os.clock() - started < 8 do
			N.refresh()
			if hpLow() and World.campGap > 12 then
				break
			end
			if foeHum and foeHum.Health <= 0 then
				break
			end
			local distance = N.gap(foe.part.Position, mine.Position)
			if distance > Config.N99FightRange + 12 then
				break
			end
			-- Stay just outside its bite and inside my swing: step in to hit, back out after.
			local reach = (tonumber(foe.model:GetAttribute("AttackRange")) or 4) + (tonumber(foe.model:GetAttribute("ModelRadius")) or 2)
			local keep = math.clamp(reach + 2.5, 6, 8.5)
			local away = Vector3.new(mine.Position.X - foe.part.Position.X, 0, mine.Position.Z - foe.part.Position.Z)
			if distance > keep + 1 then
				hum:MoveTo(foe.part.Position)
			elseif distance < keep - 0.5 and away.Magnitude > 0.1 then
				N.sprint(true)
				-- Back off at a slant, so a wall behind does not trap it.
				local side = away.Unit:Cross(Vector3.yAxis)
				hum:MoveTo(mine.Position + (away.Unit + side * 0.6).Unit * 8)
			end
			if distance <= 9.5 and os.clock() - last >= cooldown then
				last = os.clock()
				mine.CFrame = CFrame.lookAt(mine.Position, Vector3.new(foe.part.Position.X, mine.Position.Y, foe.part.Position.Z))
				if Act.hit(foe.model, tool) then
					landed += 1
				end
			end
			task.wait(0.08)
		end
		if not foe.model.Parent or (foeHum and foeHum.Health <= 0) then
			N.stats.kills += 1
			log(("killed %s in %d hits, health %d"):format(foe.model.Name, landed, World.health))
		else
			log(("left the fight with %s: %d hits landed, health %d"):format(foe.model.Name, landed, World.health))
		end
		return true
	end

	---Walks to within reach of the nearest of `pile`, then hands back those in reach, nearest first.
	local REACH = 58
	local function approach(pile, stop)
		local here = N.root().Position
		table.sort(pile, function(a, b)
			return N.gap(N.pivot(a), here) < N.gap(N.pivot(b), here)
		end)
		local first = pile[1]
		if N.away(first) > REACH and not walkTo(first, REACH - 12, stop, 80) then
			return nil
		end
		local close = {}
		for _, item in ipairs(pile) do
			if item.Parent and item.PrimaryPart and N.away(item) <= REACH then
				close[#close + 1] = item
			end
		end
		return close
	end
	---Sends fuel to the fire. The server only asks that I am near the item, not near the fire.
	local function burnNearby(limit, allowLogs, stop, homeOnly)
		local pile = ground(function(item, kind, position)
			-- By the fire already (a refused burn leaves it there): only from close by.
			-- Canisters and barrels are only worth the risk when the fire really needs them:
			-- both deaths with no wound logged came seconds after one was refused by a full fire.
			-- (They are burned from the air now.) At the top level they go on whenever the fire
			-- has room for all of one, so nothing is refused or wasted: 13 barrels stood at
			-- the camp while the fire sat at 27%.
			if (item.Name == "Fuel Canister" or item.Name == "Oil Barrel") and (World.level or 1) >= 6 and World.fuel + (tonumber(item:GetAttribute("BurnFuel")) or 0) > World.fuelTarget then
				return false
			end
			return kind == "fuel" and inRange(position) and (tonumber(item:GetAttribute("Wet")) or 0) < 1 and (allowLogs or item.Name ~= "Log") and (not homeOnly or nearFire(position, 70))
		end)
		if #pile == 0 then
			return false
		end
		say("Feeding the fire", ("%d things to burn"):format(#pile))
		local close = approach(pile, stop or onlyDeath)
		if not close then
			return true
		end
		if Config.N99Teleport then
			-- Each item is its own little errand for the server, so a batch goes in together.
			-- The richest fuel first: a barrel is 675, a canister 270, coal 90.
			table.sort(close, function(x, y)
				return (tonumber(x:GetAttribute("BurnFuel")) or 0) > (tonumber(y:GetAttribute("BurnFuel")) or 0)
			end)
			local batch, running, total = math.min(limit, #close, 8), 0, 0
			if batch == 0 then
				-- Nothing in reach this time; that says nothing about the fire being full.
				return false
			end
			-- Never more than the fire has room for (a refused barrel is the dangerous one).
			local room, fits = World.fuelTarget - World.fuel, 0
			for index = 1, batch do
				local worth = tonumber(close[index]:GetAttribute("BurnFuel")) or 0
				if worth > room and fits > 0 then
					break
				end
				room -= worth
				fits += 1
			end
			batch = math.max(fits, 1)
			say("Feeding the fire", ("%d at once"):format(batch))
			-- From the air: nothing on the ground, and nothing that goes off, can reach it there.
			local standing = N.root().Position
			local lifted = not N.hovering()
			if lifted then
				N.hover(standing + Vector3.new(0, 34, 0))
			end
			for index = 1, batch do
				local item = close[index]
				local name, worth = item.Name, tonumber(item:GetAttribute("BurnFuel")) or 0
				running += 1
				task.spawn(function()
					local ok, gained = pcall(Act.burn, item)
					gained = ok and gained or 0
					if gained <= 0 then
						skip[item] = os.clock() + 20
						log(("burn refused: %s (%s)"):format(name, item.Parent and "still there" or "gone from view"))
					else
						total += worth
					end
					running -= 1
				end)
				task.wait(0.12)
			end
			local waited = os.clock()
			while running > 0 and os.clock() - waited < 6 do
				task.wait(0.05)
			end
			N.refresh()
			log(("burned a batch of %d (worth about %d): fire now %d/%d, level %s"):format(batch, total, World.fuel, World.fuelTarget, tostring(World.level)))
			if total == 0 then
				-- The fire took none of it: it is full. No more feeding for a while.
				World.fuelFull = os.clock()
			end
			if lifted and N.hovering() and not N.fighting then
				Travel.jump(standing, 2)
			end
			return true
		end
		for index = 1, math.min(limit, #close) do
			local item = close[index]
			if trouble() and fireNeed() ~= "urgent" then
				return true
			end
			say("Feeding the fire", item.Name)
			local worth = tonumber(item:GetAttribute("BurnFuel")) or 0
			local name = item.Name
			local gained = Act.burn(item)
			if gained <= 0 then
				skip[item] = os.clock() + 20
				log(("burn refused: %s (%s)"):format(name, item.Parent and "still there" or "gone from view"))
			else
				log(("burned %s (worth %d): fire +%d, now %d/%d"):format(name, worth, gained, N.mainFire():GetAttribute("FuelRemaining") or 0, World.fuelTarget))
				if gained < worth * 0.5 and gained < 2 then
					World.fuelFull = os.clock()
				end
			end
			N.refresh()
			if not fireNeed() and index >= 2 and World.fuelFull and os.clock() - World.fuelFull < 60 then
				break
			end
		end
		return true
	end
	local function scrapNearby(limit, woodShort, homeOnly)
		local site = N.camp()
		local scrapper = site and site:FindFirstChild("Scrapper")
		if not scrapper then
			return false
		end
		local pile = ground(function(item, kind, position)
			if not (inRange(position) or (N.gemsOnly and Config.N99Teleport)) or (homeOnly and not nearFire(position, 70)) then
				return false
			end
			-- Forest-gem fragments are not for the grinder: four of them lying together merge
			-- into the green gem the last bench and its machines need.
			if item.Name:find("Fragment", 1, true) or (N.holdGems and item.Name == "Cultist Gem") then
				return false
			end
			if N.gemsOnly and kind ~= "gem" then
				return false
			end
			-- Scrap is only worth the walk while it is wanted: with a full stock and nothing
			-- waiting on it, grinding more was the single biggest use of the bot's time.
			if kind == "scrap" and not N.scrapWanted and World.scrap >= (Config.N99ScrapStock or 400) then
				return false
			end
			return ((kind == "scrap" or kind == "gem") and Config.N99Scrap) or (item.Name == "Log" and woodShort > 0)
		end)
		if #pile == 0 then
			return false
		end
		say("Scrapping", ("%d things for the grinder"):format(#pile))
		-- Go to where the most lies together, not to the nearest piece: chests opened from
		-- afar leave their scrap one piece here and one there, and batches were "1 of 1"
		-- for minutes while 39 logs lay in heaps where the trees fell. Logs decide the spot
		-- while wood is what is missing.
		if Config.N99Teleport and #pile > 1 then
			local wantLogs = woodShort > 0 and not N.scrapWanted
			local best, bestCount = nil, 0
			for index, item in ipairs(pile) do
				if index > 150 then
					break
				end
				local at, count = N.pivot(item), 0
				for _, other in ipairs(pile) do
					-- (and scrap decides while scrap is what the next build lacks: a Regular
					-- Bed waited on 3 scrap while the heaps of logs kept winning)
					if (not wantLogs or other.Name == "Log") and (not N.scrapWanted or other.Name ~= "Log") and N.gap(N.pivot(other), at) <= REACH - 14 then
						count += 1
					end
				end
				if count > bestCount then
					best, bestCount = item, count
				end
			end
			if best and bestCount > 1 and N.away(best) > 8 then
				walkTo(best, 6, calm, 80)
			end
		end
		local close = approach(pile, calm)
		if not close then
			return true
		end
		local logs = 0
		if Config.N99Teleport then
			local running, sent, worked = 0, 0, 0
			for _, item in ipairs(close) do
				if sent >= math.max(limit, 10) then
					break
				end
				if item.Name == "Log" then
					if logs >= woodShort then
						continue
					end
					logs += 1
				end
				sent += 1
				running += 1
				local name = item.Name
				task.spawn(function()
					local ok, done = pcall(Act.scrap, item)
					if ok and done then
						worked += 1
					else
						skip[item] = os.clock() + (item.Parent and 900 or 30)
						log(("scrap refused: %s (%s; %s)"):format(name, item.Parent and "still there" or "gone from view", tostring(N.scrapWhy)))
					end
					running -= 1
				end)
				task.wait(0.12)
			end
			local waited = os.clock()
			while running > 0 and os.clock() - waited < 10 do
				task.wait(0.05)
			end
			N.refresh()
			log(("scrapped a batch: %d of %d went in; wood %d scrap %d gems %d"):format(worked, sent, World.wood, World.scrap, World.gems))
			return true
		end
		for index = 1, math.min(limit, #close) do
			local item = close[index]
			if item.Name == "Log" then
				if logs >= woodShort then
					continue
				end
				logs += 1
			end
			if trouble() then
				return true
			end
			say("Scrapping", item.Name)
			local name = item.Name
			if Act.scrap(item) then
				log(("scrapped %s: wood %s scrap %s gems %s"):format(name, tostring(N.camp():GetAttribute("TotalWood")), tostring(N.camp():GetAttribute("TotalScrap")), tostring(N.camp():GetAttribute("TotalGems"))))
			else
				skip[item] = os.clock() + (item.Parent and 900 or 30)
				log(("scrap refused: %s (%s)"):format(name, item.Parent and "still there" or "gone from view"))
			end
		end
		return true
	end
	local function cookNearby(homeOnly)
		if World.fuel <= 0 then
			return false
		end
		-- Enough ready food lying about already: raw meat keeps. Only meat counts as a meal
		-- (fruit and the kids' share do not: see mineToEat).
		local ready = 0
		for _, item in ipairs(N.items()) do
			if item:GetAttribute("RestoreHunger") and not item:GetAttribute("Cookable") and (tonumber(item:GetAttribute("RestoreHunger")) or 0) >= 20 and item.Name ~= "Strawberry" and item.Name ~= "Cake" and item.Name ~= "Carrot Cake" and not (N.keptFor and N.keptFor(item.Name)) and item.PrimaryPart and N.gap(item.PrimaryPart.Position, N.firePosition()) < 150 then
				ready += 1
			end
		end
		-- Every befriended kid eats too, about a meal every two minutes each.
		local mouths = 0
		for _, model in ipairs(workspace:FindFirstChild("Characters") and workspace.Characters:GetChildren() or {}) do
			if model:GetAttribute("KidId") and model:GetAttribute("Friending") then
				mouths += 1
			end
		end
		if ready >= 8 + mouths * 8 then
			return false
		end
		local raw = ground(function(item, _, position)
			return item:GetAttribute("Cookable") and inRange(position) and N.gap(position, N.firePosition()) > 8 and (not homeOnly or nearFire(position, 70))
		end)
		if #raw == 0 then
			return false
		end
		say("Cooking", ("%d raw"):format(#raw))
		local close = approach(raw, calm)
		if not close then
			return true
		end
		local sent = 0
		for index = 1, math.min(8, #close) do
			local item = close[index]
			skip[item] = os.clock() + 120
			sent += 1
			task.spawn(function()
				pcall(Act.cook, item)
			end)
			task.wait(0.12)
		end
		task.wait(1.2)
		log(("put %d raw pieces on the fire (%d cooked meals ready)"):format(sent, ready))
		return true
	end

	local function choppable(tree, tier)
		-- Hard Mode's corrupted trees are felled by the rift job only (N.riftChop), wherever
		-- they stand; the wood runs leave them alone.
		local corrupted = tree.Name:find("Corrupted", 1, true) ~= nil
		if N.riftChop then
			if not corrupted then
				return nil
			end
		elseif corrupted or not (tree.Name == "Small Tree" or tree.Name == "Fairy Small Tree" or tree.Name:find("Dead Tree", 1, true)
			-- (by what it is, not by what it is called: the Christmas snow map's 1,297 small trees
			-- are "Snowy Small Tree", and a run stood at Day 173 with 8 wood and "Nothing to do"
			-- because none of them was on the list above. Anything the game marks as a tree with
			-- a small tree's health counts; the 1,750-health giants stay out.)
			or (tree:GetAttribute("Resource") == "Tree" and (tonumber(tree:GetAttribute("Health")) or 9999) <= 120 and not tree.Name:find("Big", 1, true))) then
			return nil
		end
		if tree:GetAttribute("Health") == nil or (tonumber(tree:GetAttribute("ToolTier")) or 0) > tier or skipped(tree) then
			return nil
		end
		return tree:FindFirstChild("Trunk") or tree.PrimaryPart or tree:FindFirstChildWhichIsA("BasePart", true)
	end
	---Fells trees. Teleporting, every tree within the 80-stud reach is cut at the same time.
	local function chop(stop, homeOnly, wanted)
		local map = workspace:FindFirstChild("Map")
		local tool = N.bestTool("tree")
		if not (map and map:FindFirstChild("Foliage") and tool) then
			return false
		end
		local tier = tonumber(tool:GetAttribute("ToolTier")) or 1
		local mine = N.root()
		local all = {}
		for _, tree in ipairs(map.Foliage:GetChildren()) do
			local trunk = choppable(tree, tier)
			if trunk and (N.riftChop or inRange(trunk.Position)) and (not homeOnly or nearFire(trunk.Position, 45)) then
				all[#all + 1] = { tree = tree, trunk = trunk, gap = N.gap(trunk.Position, mine.Position) }
			end
		end
		if #all == 0 then
			return false
		end
		table.sort(all, function(a, b)
			return a.gap < b.gap
		end)
		local cooldown = swingGap(tool)
		if Config.N99Teleport then
			local REACH = 68
			local function grove()
				local here = N.root().Position
				local found = {}
				for _, entry in ipairs(all) do
					if entry.tree.Parent == map.Foliage and (entry.trunk.Position - here).Magnitude <= REACH and #found < (wanted or 12) then
						found[#found + 1] = entry
					end
				end
				return found
			end
			local group = grove()
			if #group < math.min(3, #all) then
				-- Few in reach here: go to the thickest stand among the nearest trees.
				local best, bestCount = all[1], 0
				for index = 1, math.min(#all, 40) do
					local count = 0
					for other = 1, math.min(#all, 120) do
						if N.gap(all[index].trunk.Position, all[other].trunk.Position) < 55 then
							count += 1
						end
					end
					if count > bestCount and safe(all[index].trunk.Position) then
						best, bestCount = all[index], count
					end
				end
				say("Chopping", ("going to a stand of %d trees"):format(bestCount))
				if clearAround(best.trunk.Position) then
					return true
				end
				Travel.jump(best.trunk.Position, 8)
				group = grove()
			end
			if #group == 0 then
				return false
			end
			say("Chopping", ("%d trees at once"):format(#group))
			Act.equip(tool)
			local started, counted, refused, felled = os.clock(), 0, 0, 0
			local reequipped = false
			while N.alive and Config.N99Auto and os.clock() - started < 20 do
				if stop and stop() then
					break
				end
				local standing = 0
				for _, entry in ipairs(group) do
					if entry.tree.Parent == map.Foliage then
						standing += 1
						Act.swing(entry.tree, tool, function(ok)
							if ok then
								counted += 1
							else
								refused += 1
							end
						end)
					elseif not entry.down then
						entry.down = true
						felled += 1
					end
				end
				if standing == 0 then
					break
				end
				task.wait(cooldown)
				if counted == 0 and refused >= 6 and not reequipped then
					reequipped = true
					Act.equip(tool, true)
				end
				if counted == 0 and refused >= 40 then
					break
				end
			end
			for _, entry in ipairs(group) do
				if entry.tree.Parent == map.Foliage then
					skip[entry.tree] = os.clock() + 120
				elseif not entry.down then
					entry.down = true
					felled += 1
				end
			end
			N.noteSwings(tool, counted + refused, counted, os.clock() - started, #group)
			N.stats.trees += felled
			log(("felled %d of %d trees in %.1fs (%d swings counted, %d refused)"):format(felled, #group, os.clock() - started, counted, refused))
			task.wait(0.3)
			return true
		end
		local best = all[1].tree
		local trunk = all[1].trunk
		say("Chopping", ("a tree %d studs from the fire"):format(N.gap(trunk.Position, N.firePosition())))
		if not Travel.to(trunk.Position, 5, stop, 60) then
			if Travel.why == "blocked" then
				skip[best] = os.clock() + 240
				log("cannot reach that tree, trying another")
			end
			return true
		end
		Act.equip(tool)
		local hits, misses = 0, 0
		while N.alive and Config.N99Auto and best.Parent and hits < 80 and misses < 6 do
			if stop and stop() then
				return true
			end
			local mineNow = N.root()
			mineNow.CFrame = CFrame.lookAt(mineNow.Position, Vector3.new(trunk.Position.X, mineNow.Position.Y, trunk.Position.Z))
			if Act.hit(best, tool) then
				hits += 1
				misses = 0
			else
				misses += 1
			end
			task.wait(cooldown)
		end
		if best.Parent then
			skip[best] = os.clock() + 60
			log(("tree would not fall: %d hits, %d refused"):format(hits, misses))
		else
			N.stats.trees += 1
			log(("felled a tree in %d hits"):format(hits))
			task.wait(0.6)
		end
		return true
	end

	local function unloadAtCamp()
		if #N.bagged() == 0 then
			return false
		end
		say("Emptying the sack", "")
		log(("emptied the sack: %d items"):format(Act.unload()))
		task.wait(0.5)
		return true
	end

	local function carried(name)
		local count = 0
		for _, tool in ipairs(N.inventory()) do
			if tool.Name == name then
				count += 1
			end
		end
		return count
	end
	-- ── equipment: only real upgrades are worth a trip ───────────────────────────
	local JUNK = { Basketball = true }
	local function numberLike(item, words)
		local best
		for key, value in pairs(item:GetAttributes()) do
			if type(value) == "number" then
				for _, word in ipairs(words) do
					if key:find(word, 1, true) then
						best = math.max(best or -math.huge, value)
					end
				end
			end
		end
		return best
	end
	local function slotOf(item)
		for key, value in pairs(item:GetAttributes()) do
			if type(value) == "string" and (key:find("Slot", 1, true) or key == "ArmourType" or key == "BodyPart") then
				return value
			end
		end
		-- "Leather Body", "Iron Body": the last word is the slot.
		return item.Name:match("(%a+)$") or item.Name
	end
	local RANK = { Old = 1, Good = 2, Strong = 3, Giant = 4 }
	local function rankOf(item)
		return tonumber(item:GetAttribute("ToolTier")) or RANK[item.Name:match("^(%a+)") or ""] or 1.5
	end
	---Is this thing on the ground better than what I already carry or wear?
	local function upgrade(item, kind)
		local name = item.Name
		if JUNK[name] or name:find("Kid", 1, true) then
			return false, "not useful"
		end
		if kind == "armour" then
			-- what it stops, plus half of what it throws back at the attacker (Thorn Body:
			-- 0.45 and 20% reflected beats a plain 0.45)
			local function armourWorth(piece)
				return (numberLike(piece, { "Armour", "Defen", "Protect" }) or 0) + (tonumber(piece:GetAttribute("ReflectDamage")) or 0) * 0.5
			end
			local value = armourWorth(item)
			local folder = localPlayer:FindFirstChild("Armour")
			for _, worn in ipairs(folder and folder:GetChildren() or {}) do
				if worn.Name == name then
					return false, "already wearing one"
				end
				if slotOf(worn) == slotOf(item) and armourWorth(worn) >= value then
					return false, ("wearing %s, which is as good"):format(worn.Name)
				end
			end
			return true
		end
		local toolName = item:GetAttribute("ToolName")
		if toolName == "Consumable" then
			-- Crock-pot meals are for the kids (a Stew fills one from 100 to full); one is
			-- kept in hand and the rest are left where the kids are fed from.
			if item:GetAttribute("PreparedMeal") then
				if name == "Carrot Cake" then
					return false, "Dino Kid's favourite"
				end
				return carried(name) < 1, "meals stay out for the kids"
			end
			return carried(name) < 3, "carrying enough"
		end
		if carried(name) > 0 then
			return false, "already have one"
		end
		local damage = tonumber(item:GetAttribute("WeaponDamage")) or 0
		local resource = tonumber(item:GetAttribute("WeaponResourceDamage")) or 0
		local bestDamage, bestResource, bestBag, bestLight, hasKind = 0, 0, 0, 0, false
		local bestTier, bestRate = 0, 0
		local bestCutRate, bestCutTier = 0, 0
		for _, tool in ipairs(N.inventory()) do
			local mineKind = tool:GetAttribute("ToolName")
			if mineKind == toolName then
				hasKind = true
			end
			if mineKind ~= "Firearm" then
				local mineDamage = tonumber(tool:GetAttribute("WeaponDamage")) or 0
				bestRate = math.max(bestRate, mineDamage / math.max(tonumber(tool:GetAttribute("ToolCooldown")) or 1, 0.1))
				if mineDamage > bestDamage then
					bestDamage, bestTier = mineDamage, tonumber(tool:GetAttribute("ToolTier")) or 0
				elseif mineDamage == bestDamage then
					bestTier = math.max(bestTier, tonumber(tool:GetAttribute("ToolTier")) or 0)
				end
			end
			bestResource = math.max(bestResource, tonumber(tool:GetAttribute("WeaponResourceDamage")) or 0)
			if (tonumber(tool:GetAttribute("WeaponResourceDamage")) or 0) > 0 then
				bestCutRate = math.max(bestCutRate, (tonumber(tool:GetAttribute("WeaponResourceDamage")) or 0) / math.max(tonumber(tool:GetAttribute("ToolCooldown")) or 1, 0.1))
				bestCutTier = math.max(bestCutTier, tonumber(tool:GetAttribute("ToolTier")) or 0)
			end
			if mineKind == "Item Bag" then
				bestBag = math.max(bestBag, tonumber(tool:GetAttribute("Capacity")) or 0)
			elseif mineKind == "Flashlight" then
				bestLight = math.max(bestLight, rankOf(tool))
			end
		end
		if toolName == "Item Bag" then
			return (tonumber(item:GetAttribute("Capacity")) or 0) > bestBag, "the sack I have holds as much"
		elseif toolName == "Flashlight" then
			return rankOf(item) > bestLight, "have a flashlight as good"
		elseif toolName == "GenericAxe" or toolName == "Chainsaw" or resource > 0 then
			-- What it cuts in a second, and what it is allowed to cut at all: the Chainsaw
			-- is 45 a hit against the trimmed Strong Axe's 54, but four hits a second to
			-- two (180 against 108) and tier 4 to tier 3. Five of them were forged and left
			-- lying because only the single hit was compared.
			local cutRate = resource / math.max(tonumber(item:GetAttribute("ToolCooldown")) or 1, 0.1)
			local cutTier = tonumber(item:GetAttribute("ToolTier")) or 0
			return (cutTier > bestCutTier and cutRate >= bestCutRate * 0.8) or (cutTier >= bestCutTier and cutRate > bestCutRate * 1.05), "my axe cuts as well"
		elseif toolName == "Firearm" then
			return true
		elseif damage > 0 then
			-- Level on damage, the higher tier wins (the Obsidiron Hammer matches the
			-- Morningstar's 42 but is tier 5 and carries a shockwave).
			-- A fast weapon can out-damage a heavy one (Poison Claws: 11 every 0.15 s is
			-- 73 a second against the Morningstar's 42), so damage a second counts too; which
			-- of them is then used is decided by what each is measured to do in a fight.
			local rate = damage / math.max(tonumber(item:GetAttribute("ToolCooldown")) or 1, 0.1)
			return damage > bestDamage or rate > bestRate * 1.1 or (damage == bestDamage and (tonumber(item:GetAttribute("ToolTier")) or 0) > bestTier), "my weapon hits as hard"
		end
		return not hasKind, "have one of that kind"
	end
	N.upgrade = upgrade
	local function loot(stop)
		local chests = ground(function(_, kind, position)
			return kind == "chest" and inRange(position)
		end)
		local open = {}
		for _, chest in ipairs(chests) do
			if not N.chestOpen(chest) then
				open[#open + 1] = chest
			end
		end
		local mine = N.root()
		local chest = nearest(open, mine.Position)
		if not chest then
			return false
		end
		say("Opening a chest", ("%s, %d studs"):format(chest.Name, N.away(chest)))
		local where = N.pivot(chest)
		if not walkTo(chest, N.handReach(), stop, 80) then
			return true
		end
		Act.openChest(chest)
		log("opened " .. chest.Name)
		task.wait(1.6)
		-- What fell out: coins, better tools, armour, then anything for the sack.
		for _, item in ipairs(ground(function(_, _, position)
			return N.gap(position, where) < 16
		end)) do
			local kind = N.kindOf(item)
			if kind == "coin" then
				if N.away(item) > N.handReach() then
					Travel.to(N.pivot(item), 6, stop, 8)
				end
				Act.coins(item)
			elseif (kind == "tool" or kind == "armour") and Config.N99Loot and (upgrade(item, kind)) then
				if N.away(item) > 6 then
					Travel.to(N.pivot(item), 4, stop, 8)
				end
				local name = item.Name
				local took = Act.take(item, kind)
				log(("%s %s"):format(took and "took" or "could not take", name))
				if not took then
					skip[item] = os.clock() + 1e7
				end
			end
		end
		return true
	end
	---Tools and armour lying about, from chests opened earlier or dropped by cultists.
	local function gear()
		local found = ground(function(_, kind, position)
			return (kind == "tool" or kind == "armour") and (N.wantBack[_] or (inRange(position) and (upgrade(_, kind))))
		end)
		local item = nearest(found, N.root().Position)
		for _, lost in ipairs(found) do
			-- Something of mine that was dropped comes before any new find.
			if N.wantBack[lost] then
				item = lost
				break
			end
		end
		if not item then
			return false
		end
		local name, kind = item.Name, N.kindOf(item)
		say("Picking up", name)
		if not walkTo(item, 5, calmOrFire, 80) then
			return true
		end
		local took = Act.take(item, kind)
		log(("%s %s"):format(took and "took" or "could not take", name))
		if took then
			N.wantBack[item] = nil
		else
			skip[item] = os.clock() + (N.wantBack[item] and 60 or 1e7)
		end
		return true
	end
	---Jail keys: a key dropped by the guards opens the lock with the same number.
	local CollectionService = game:GetService("CollectionService")
	local keyTried = {}
	local function useKeys()
		local used = false
		for _, key in ipairs(CollectionService:GetTagged("KeyModel")) do
			if key:IsDescendantOf(workspace) and key.PrimaryPart and (keyTried[key] or 0) < 3 then
				local number = key:GetAttribute("UnlocksDoor")
				local lock
				for _, part in ipairs(workspace.Map:GetDescendants()) do
					if part.Name == "KeyInteraction" and part:IsA("BasePart") and part.Parent:GetAttribute("LockNumber") == number then
						lock = part
						break
					end
				end
				if lock then
					keyTried[key] = (keyTried[key] or 0) + 1
					say("Unlocking", ("a jail with %s"):format(key.Name))
					if N.away(key) > 50 then
						Travel.jump(key.PrimaryPart.Position, 12)
					end
					-- Carry it to the lock the way dragging would; the game uses it on touch.
					N.send("RequestStartDraggingItem", key)
					local waited = os.clock()
					while key.Parent and key:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.2 do
						task.wait(0.05)
					end
					Travel.jump(lock.Position, 8)
					if key.Parent and key.PrimaryPart then
						key:PivotTo(lock.CFrame * CFrame.new(-3, 0, 0))
						task.wait(0.3)
						key:PivotTo(lock.CFrame)
						task.wait(0.4)
					end
					local result = key:IsDescendantOf(workspace) and N.ask("KeyUsed", key, lock.Parent) or "used on touch"
					log(("key %s on lock %s: %s"):format(key.Name, tostring(number), type(result) == "table" and tostring(result.Success) or tostring(result)))
					used = true
				end
			end
		end
		return used
	end
	---A lost kid: into the sack, back to the fire, out again.
	local function rescue()
		local folder = workspace:FindFirstChild("Characters")
		local lost = {}
		for _, model in ipairs(folder and folder:GetChildren() or {}) do
			if model:GetAttribute("KidId") and model:GetAttribute("Lost") and not skipped(model) and N.pivot(model) then
				lost[#lost + 1] = model
			end
		end
		local kid = nearest(lost, N.root().Position)
		if not kid then
			return false
		end
		local name = tostring(kid:GetAttribute("PingName") or kid.Name)
		if N.bagRoom() < 1 then
			Act.unload()
		end
		say("Rescuing", name)
		if not walkTo(kid, 5, onlyDeath, 60) then
			return true
		end
		task.wait(0.3)
		local guards = N.enemies(reachOut())
		if #guards > 0 then
			return true
		end
		if useKeys() then
			return true
		end
		local before = #N.bagged()
		Act.equip(N.sack())
		local stored = Act.stash(kid)
		if not stored then
			N.native("InteractionHandler", "Interactions", "CanBeBagged", kid)
			task.wait(0.6)
			stored = #N.bagged() > before
		end
		if not stored then
			skip[kid] = os.clock() + 90
			local keys = 0
			for _, key in ipairs(CollectionService:GetTagged("KeyModel")) do
				if key:IsDescendantOf(workspace) then
					keys += 1
				end
			end
			log(("could not pick up %s yet (state %s, %d keys lying about, sack room %d)"):format(name, tostring(kid:GetAttribute("State")), keys, N.bagRoom()))
			return true
		end
		log(("picked up %s"):format(name))
		goCamp("carrying " .. name, onlyDeath)
		task.wait(0.4)
		Act.equip(N.sack())
		Act.unload()
		task.wait(1)
		local saved = not (kid.Parent and kid:GetAttribute("Lost"))
		log(("%s %s"):format(name, saved and "is safe at the camp" or "was set down at the camp"))
		if saved then
			N.stats.kids += 1
		end
		return true
	end
	-- Coins answer from any distance and all together (verified: 84 stacks, the farthest
	-- 2,016 studs off and not even loaded, gone in two seconds: 645 -> 1,065 coins).
	N.loop("coinsweep", 4, function()
		if LOBBY or not Config.N99Auto or Config.N99Loot == false or not N.alive_() then
			return
		end
		local folder = workspace:FindFirstChild("Items")
		local before, sent = tonumber(localPlayer:GetAttribute("Coins")) or 0, 0
		for _, item in ipairs(folder and folder:GetChildren() or {}) do
			if item:GetAttribute("Interaction") == "Currency" then
				sent += 1
				task.spawn(function()
					pcall(N.ask, "RequestCollectCoints", item)
				end)
				if sent >= 120 then
					break
				end
			end
		end
		if sent > 0 then
			task.wait(1.5)
			local now = tonumber(localPlayer:GetAttribute("Coins")) or 0
			N.stats.coins += sent
			if now > before then
				log(("COINS: %d stacks taken from afar: %d -> %d coins"):format(sent, before, now))
			end
		end
	end)
	local function coinsNearby()
		local stacks = ground(function(_, kind, position)
			return kind == "coin" and N.gap(position, N.root().Position) < 40
		end)
		local stack = stacks[1]
		if not stack then
			return false
		end
		say("Picking up coins", "")
		if Travel.to(N.pivot(stack), 6, calm, 15) and not Act.coins(stack) then
			skip[stack] = os.clock() + 120
		end
		return true
	end

	-- What the kids' share is: Cakes always; of Strawberries, Cooked Salmon and anything
	-- kept for tasting, six apiece. The rest is mine. (Day 587: hunger 0 and health 45 with
	-- 111 Strawberries and 42 Cooked Salmon lying at the fire, all of them "the kids'", and
	-- the cook counting those same pieces as meals ready, so 640 Steaks stayed raw.)
	local function mineToEat(item, counts)
		if not item:GetAttribute("RestoreHunger") or item:GetAttribute("Cookable") then
			return false
		end
		local name = item.Name
		-- The diet badges: Carnivory ("only eating meat", stew counts only with meat in it, so
		-- stew is left out) and Vegetarian ("without eating any meat"). One wrong bite spoils
		-- a 99-day run, so each list is what is certainly allowed, nothing guessed.
		if Config.N99Diet == "Meat" then
			return name == "Cooked Morsel" or name == "Cooked Steak" or name == "Cooked Ribs"
		elseif Config.N99Diet == "Veg" then
			return name == "Berry" or name == "Carrot" or name == "Corn" or name == "Pumpkin" or name == "Apple" or name == "Strawberry" or name == "Chilli" or name == "Watermelon" or name == "Honeycomb"
		end
		if name == "Cake" or name == "Carrot Cake" then
			return false
		end
		if name == "Strawberry" or name == "Cooked Salmon" or (getgenv().N99TasteKeep and getgenv().N99TasteKeep[name]) then
			return (counts[name] or 0) > 6 or World.hunger < 40
		end
		return true
	end
	local function foodCounts()
		local counts = {}
		for _, item in ipairs(N.items()) do
			if item:GetAttribute("RestoreHunger") and not item:GetAttribute("Cookable") then
				counts[item.Name] = (counts[item.Name] or 0) + 1
			end
		end
		return counts
	end
	local function eat()
		local mine = N.root()
		local counts = foodCounts()
		local ready = ground(function(item, _, position)
			return mineToEat(item, counts) and (inRange(position) or Config.N99Teleport)
		end)
		-- the most filling first, not the nearest berry (10 a bite against a night's 60)
		table.sort(ready, function(x, y)
			return (tonumber(x:GetAttribute("RestoreHunger")) or 0) > (tonumber(y:GetAttribute("RestoreHunger")) or 0)
		end)
		if ready[1] and (tonumber(ready[1]:GetAttribute("RestoreHunger")) or 0) > 15 then
			for index = #ready, 1, -1 do
				if (tonumber(ready[index]:GetAttribute("RestoreHunger")) or 0) < (tonumber(ready[1]:GetAttribute("RestoreHunger")) or 0) then
					table.remove(ready, index)
				end
			end
		end
		local food, distance = nearest(ready, mine.Position)
		if food then
			say("Eating", food.Name)
			if distance > N.handReach() and not walkTo(food, N.handReach() - 4, calmOrFire, 60) then
				return true
			end
			local name = food.Name
			if Act.eat(food) then
				log(("ate %s, hunger %d"):format(name, World.hunger))
			else
				skip[food] = os.clock() + 60
				log("could not eat " .. name)
			end
			-- Anything else edible within arm's reach goes down too.
			for _, more in ipairs(ready) do
				if World.hunger > 185 then
					break
				end
				if more ~= food and more.Parent and N.away(more) <= N.handReach() and Act.eat(more) then
					log(("ate %s, hunger %d"):format(more.Name, World.hunger))
				end
			end
			return true
		end
		for _, item in ipairs(N.bagged()) do
			if item:GetAttribute("RestoreHunger") or item:GetAttribute("Cookable") then
				return unloadAtCamp()
			end
		end
		if cookNearby() then
			return true
		end
		-- Nothing to eat: hunt the nearest rabbit.
		local folder = workspace:FindFirstChild("Characters")
		local tool = N.bestTool("enemy")
		local bunnies = {}
		for _, model in ipairs(folder and folder:GetChildren() or {}) do
			local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			if model.Name == "Bunny" and part and inRange(part.Position) and safe(part.Position) and not skipped(model) then
				bunnies[#bunnies + 1] = model
			end
		end
		local bunny = nearest(bunnies, mine.Position)
		if not (bunny and tool) then
			return false
		end
		say("Hunting", "a rabbit for food")
		Act.equip(tool)
		local part = bunny:FindFirstChild("HumanoidRootPart") or bunny.PrimaryPart
		local started, last = os.clock(), 0
		local cooldown = swingGap(tool)
		while N.alive and Config.N99Auto and bunny.Parent and part.Parent and os.clock() - started < 25 do
			if calmOrFire() then
				return true
			end
			if Config.N99Teleport then
				if N.gap(part.Position, N.root().Position) > 40 then
					Travel.jump(part.Position, 20)
				end
			else
				N.sprint(true)
				N.humanoid():MoveTo(part.Position)
			end
			if N.gap(part.Position, N.root().Position) < (Config.N99Teleport and 55 or 8) and os.clock() - last >= cooldown then
				last = os.clock()
				Act.hit(bunny, tool)
			end
			task.wait(0.1)
		end
		if bunny.Parent then
			skip[bunny] = os.clock() + 60
		else
			log("caught a rabbit")
		end
		return true
	end

	---Puts down anything crafted that still sits in the hotbar as a blueprint.
	local placeFails, placeRetry, madeRoom = {}, {}, {}
	local function placeBlueprints()
		local blueprint, blueprintDefence
		for _, tool in ipairs(N.inventory()) do
			local waiting = placeRetry[tool]
			if waiting and (os.clock() > waiting.at or World.level ~= waiting.level) then
				-- Time has passed or the fire has grown: there may be room now.
				placeRetry[tool], placeFails[tool], waiting = nil, 0, nil
			end
			if (tool:GetAttribute("ToolName") == "Blueprint" or tool.Name:find("Blueprint", 1, true)) and not waiting then
				-- Machines and beds before defences, so a place just cleared for one is not
				-- taken straight back by the barbed wire that stood there.
				local defence = tool.Name:find("Defen", 1, true) or tool.Name:find("Barbed", 1, true) or tool.Name:find("Stakes", 1, true)
				if not blueprint or (blueprintDefence and not defence) then
					blueprint, blueprintDefence = tool, defence
				end
			end
		end
		if not blueprint then
			return false
		end
		if World.campGap > 30 and not goCamp("to build " .. blueprint.Name, calm) then
			return true
		end
		say("Building", blueprint.Name)
		local attempt = (placeFails[blueprint] or 0)
		local ok, why = Act.place(blueprint)
		log(("build %s: %s; %s"):format(blueprint.Name, ok and "standing" or "FAILED", tostring(why or "")))
		if not ok and not blueprintDefence and tostring(why):find("no open ground", 1, true) and not madeRoom[blueprint] then
			-- No room for something that matters (the Respawn Capsule had none in a camp ringed
			-- with barbed wire): a defence or two is taken up to make it.
			madeRoom[blueprint] = true
			local taken = N.build.makeRoom((blueprint.Name:gsub(" Blueprint$", "")))
			log(("build %s: took up %d defences to make room"):format(blueprint.Name, taken))
			if taken > 0 then
				ok, why = Act.place(blueprint)
				log(("build %s: %s; %s"):format(blueprint.Name, ok and "standing" or "FAILED", tostring(why or "")))
			end
		end
		if not ok then
			-- Each failed call already tried six different spots; a few rounds, then it waits
			-- for the camp to grow rather than hammering the same ground.
			placeFails[blueprint] = attempt + 1
			if placeFails[blueprint] >= 3 then
				-- (a defence with no room left can wait an hour; it was tried every five minutes)
				placeRetry[blueprint] = { at = os.clock() + (blueprintDefence and 3600 or 300), level = World.level }
			end
		end
		return true
	end

	local function craft()
		local name, _, short = nextCraft()
		N.goal = name and describe(name, short) or ""
		if not name or short.wood + short.scrap + short.gems + short.green > 0 then
			return false
		end
		local bench = N.camp() and N.camp():FindFirstChild("CraftingBench")
		if bench and N.away(bench) > 14 then
			say("Going to the bench", name)
			if not Travel.to(N.pivot(bench), 9, calm, 60) then
				return true
			end
		end
		if name ~= "Map" and not name:find("Crafting Bench", 1, true) then
			-- Nothing is crafted that the camp has no room for at this fire level.
			local spots, inner, outer = N.build.spots(name, 4)
			if #spots == 0 then
				noRoom[name] = World.level
				log(("not crafting %s: no open ground left between %d and %d studs of the fire; waiting for the fire to grow"):format(name, inner, outer))
				return false
			end
		end
		say("Crafting", name)
		local before = World.bench
		local result = Act.craft(name)
		task.wait(0.8)
		N.refresh()
		local worked = result and (World.bench > before or owns(name))
		log(("craft %s: %s (bench %d, wood %d, scrap %d)"):format(name, worked and "done" or "refused", World.bench, World.wood, World.scrap))
		if not worked then
			craftFails[name] = (craftFails[name] or 0) + 1
		end
		return true
	end

	fightRef = fight
	-- ── the pelt trader: he names a pelt, takes one, and offers a choice of gear for it ──
	local traderAfter, traderOffer = 0, nil
	pcall(function()
		local signal = game:GetService("ReplicatedStorage").RemoteEvents:FindFirstChild("PeltTraderUI")
		if signal and signal:IsA("RemoteEvent") then
			table.insert(N.connections, signal.OnClientEvent:Connect(function(...)
				traderOffer = { ... }
				local parts = {}
				for index, value in ipairs(traderOffer) do
					if type(value) == "table" then
						local inner = {}
						for key, item in pairs(value) do
							inner[#inner + 1] = tostring(key) .. "=" .. tostring(type(item) == "table" and (item.Name or item[1]) or item)
						end
						parts[#parts + 1] = "{" .. table.concat(inner, ", ") .. "}"
					else
						parts[#parts + 1] = tostring(value)
					end
				end
				log("pelt trader offers: " .. table.concat(parts, " | "):sub(1, 300))
			end))
		end
	end)
	-- ── reward choices ("Choose an Upgrade!"): each option is weighed against what is owned ──
	-- The game claims by NAME (ClaimPeltItem(trader, itemName)) from the Select button's own
	-- handler, which also closes the window; pressing that button is the reliable way.
	local function template(name)
		local storage = game:GetService("ReplicatedStorage")
		for _, folderName in ipairs({ "Items", "Tools", "Assets" }) do
			local folder = storage:FindFirstChild(folderName)
			local found = folder and folder:FindFirstChild(name, true)
			if found then
				return found
			end
		end
		for _, item in ipairs(N.items()) do
			if item.Name == name then
				return item
			end
		end
		return nil
	end
	---How much an offered thing is worth right now, and why.
	function N.rewardValue(name)
		local model = template(name)
		local function attr(key)
			return model and model:GetAttribute(key)
		end
		local owned, count = {}, {}
		for _, tool in ipairs(N.inventory()) do
			owned[tool.Name] = tool
			count[tool.Name] = (count[tool.Name] or 0) + 1
		end
		local worn = localPlayer:FindFirstChild("Armour")
		if name:find("Ammo", 1, true) then
			local gun = name:gsub("Explosive ", ""):gsub("Heavy ", ""):gsub(" Ammo", "")
			for toolName in pairs(owned) do
				if toolName:find(gun, 1, true) then
					return 70, "ammunition for the " .. toolName .. " I carry"
				end
			end
			return 6, "ammunition for a gun I do not have"
		end
		local armour = tonumber(attr("Armour"))
		if armour or name:find("Body", 1, true) or name:find("Helmet", 1, true) or name:find("Shield", 1, true) then
			local slot, best = attr("ArmourSlot"), 0
			for _, piece in ipairs(worn and worn:GetChildren() or {}) do
				if slot == nil or piece:GetAttribute("ArmourSlot") == slot then
					best = math.max(best, tonumber(piece:GetAttribute("Armour")) or 0)
				end
			end
			for _, tool in pairs(owned) do
				if tool:GetAttribute("Armour") and (slot == nil or tool:GetAttribute("ArmourSlot") == slot) then
					best = math.max(best, tonumber(tool:GetAttribute("Armour")) or 0)
				end
			end
			if armour and armour > best then
				return 90 + armour * 10, ("armour %.2f, better than the %.2f I have"):format(armour, best)
			elseif not armour and best == 0 then
				return 85, "armour, and I have none for that slot"
			end
			return owned[name] and 2 or 5, "armour no better than mine"
		end
		local damage, chop = tonumber(attr("WeaponDamage")), tonumber(attr("WeaponResourceDamage"))
		if damage or chop then
			local value, why = owned[name] and 2 or 5, owned[name] and "a weapon or tool I already carry" or "a weapon or tool no better than mine"
			if damage then
				local every = math.max((tonumber(attr("ToolCooldown")) or 0.5) * 0.95, 0.25)
				local _, mine = N.bestTool("enemy")
				if damage / every > (mine or 0) * 1.05 then
					value, why = 100, ("a weapon doing %.0f a second against my best %.0f"):format(damage / every, mine or 0)
				end
			end
			if chop then
				local mine = 0
				for _, tool in pairs(owned) do
					mine = math.max(mine, tonumber(tool:GetAttribute("WeaponResourceDamage")) or 0)
				end
				if chop > mine then
					value, why = math.max(value, 95), ("an axe cutting %d against my %d"):format(chop, mine)
				end
			end
			return value, why
		end
		if attr("ToolName") == "Item Bag" or name:find("Sack", 1, true) then
			local capacity, mine = tonumber(attr("Capacity")) or 0, 0
			for _, tool in pairs(owned) do
				mine = math.max(mine, tonumber(tool:GetAttribute("Capacity")) or 0)
			end
			return capacity > mine and 92 or 4, capacity > mine and "a bigger sack" or "a sack no bigger than mine"
		end
		if attr("ToolName") == "Firearm" then
			return owned[name] and 8 or 55, owned[name] and "a gun I already have" or "a gun I do not have yet"
		end
		if attr("RestoreHealth") or name == "Bandage" or name == "MedKit" then
			local have = (count.Bandage or 0) + (count.MedKit or 0)
			return have < 4 and 60 or 30, ("healing (I carry %d)"):format(have)
		end
		if name == "Cake" then
			return 65, "cake, which the kids ask for"
		end
		if name:find("Gem", 1, true) then
			return 97, "a gem"
		end
		if attr("RestoreHunger") then
			return 15, "food"
		end
		if owned[name] then
			return 3, "something I already carry"
		end
		return 20, model and "useful, nothing like it owned" or "unknown thing, not owned"
	end
	do
		local handled
		N.loop("rewards", 0.2, function()
			if not Config.N99Auto or LOBBY then
				return
			end
			local gui = localPlayer.PlayerGui:FindFirstChild("Interface")
			-- every "choose one" window of the game, not only the pelt trader's
			local window
			for _, name in ipairs({ "PeltTrader", "AlienTrader", "FlowerPrize", "PeltTraderOLD" }) do
				local candidate = gui and gui:FindFirstChild(name)
				if candidate and candidate.Visible then
					window = candidate
					break
				end
			end
			if not window then
				handled = nil
				return
			end
			if handled and os.clock() - handled < 3 then
				return
			end
			handled = os.clock()
			local options, notes = {}, {}
			-- an option is any visible frame holding an "ItemName" label and a Select button,
			-- whatever the window calls its slots
			for _, label in ipairs(window:GetDescendants()) do
				if label.Name == "ItemName" and label:IsA("TextLabel") and label.Text ~= "" and label.Parent and label.Parent:IsA("GuiObject") and label.Parent.Visible then
					local slot = label.Parent
					local button = slot:FindFirstChild("SelectButton", true)
					if not button then
						for _, other in ipairs(slot:GetDescendants()) do
							if other:IsA("GuiButton") and (other.Name:find("Select", 1, true) or other.Name:find("Button", 1, true)) then
								button = other
								break
							end
						end
					end
					if button and #options < 6 then
						local value, why = N.rewardValue(label.Text)
						options[#options + 1] = { name = label.Text, button = button, value = value, why = why }
						notes[#notes + 1] = ("%s = %d (%s)"):format(label.Text, value, why)
					end
				end
			end
			if #options == 0 then
				return
			end
			table.sort(options, function(a, b)
				return a.value > b.value
			end)
			local pick = options[1]
			local before = 0
			for _, tool in ipairs(N.inventory()) do
				if tool.Name == pick.name then
					before += 1
				end
			end
			local around = {}
			for _, item in ipairs(N.items()) do
				if item.Name == pick.name then
					around[item] = true
				end
			end
			local pressed = 0
			for _, signal in ipairs({ "MouseButton1Down", "MouseButton1Click", "Activated" }) do
				for _, connection in ipairs(getconnections(pick.button[signal])) do
					pcall(function()
						connection:Fire()
					end)
					pressed += 1
				end
				if pressed > 0 then
					break
				end
			end
			local waited = os.clock()
			local got = false
			while os.clock() - waited < 4 and not (got and not window.Visible) do
				local now = 0
				for _, tool in ipairs(N.inventory()) do
					if tool.Name == pick.name then
						now += 1
					end
				end
				if now > before then
					got = true
				end
				for _, item in ipairs(N.items()) do
					if item.Name == pick.name and not around[item] then
						got = true
					end
				end
				task.wait(0.1)
			end
			N.lastReward = { at = os.clock(), name = pick.name, got = got }
			log(("REWARD choice in %s: %s -> took %s; %s; window %s"):format(window.Name, table.concat(notes, "; "), pick.name, pressed == 0 and "could not press Select" or (got and "received" or "not seen arriving yet"), window.Visible and "STILL OPEN" or "closed"))
		end)
	end
	local function peltTrade()
		if not Config.N99Trader or os.clock() < traderAfter then
			return false
		end
		local wantKey = "ItemRequested_" .. math.floor(localPlayer.UserId)
		for _, trader in ipairs(CollectionService:GetTagged("PeltTrader")) do
			local wanted = trader:IsDescendantOf(workspace) and trader:GetAttribute(wantKey)
			local where = wanted and N.pivot(trader)
			if where then
				local pelt
				for _, item in ipairs(N.items()) do
					if item.Name == wanted and item.PrimaryPart and not item:GetAttribute("Locked") then
						pelt = item
						break
					end
				end
				if pelt then
					traderAfter = os.clock() + 25
					say("Trading", ("%s to the pelt trader"):format(wanted))
					if N.away(pelt) > 50 then
						Travel.jump(pelt.PrimaryPart.Position, 12)
					end
					N.send("RequestStartDraggingItem", pelt)
					local waited = os.clock()
					while pelt.Parent and pelt:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.2 do
						task.wait(0.05)
					end
					Travel.jump(where, 10)
					traderOffer = nil
					if pelt.Parent and pelt.PrimaryPart then
						pelt:PivotTo(CFrame.new(where + Vector3.new(0, 3, 2)))
						task.wait(0.4)
					end
					local result = pelt.Parent and N.ask("RequestGiveItemToNPC", trader, pelt)
					task.wait(1)
					log(("gave %s to the pelt trader: %s; he now wants %s"):format(wanted, type(result) == "table" and tostring(result.Success) or tostring(result), tostring(trader:GetAttribute(wantKey))))
					-- The choice he then offers is read and answered by the reward picker below.
					local waitPick = os.clock()
					while os.clock() - waitPick < 6 and not (N.lastReward and N.lastReward.at > waitPick) do
						task.wait(0.1)
					end
					return true
				end
			end
		end
		-- He wants something that is not lying about: go and get one from the animal that drops it.
		local SOURCE = { ["Bunny Foot"] = "Bunny", ["Wolf Pelt"] = "Wolf", ["Alpha Wolf Pelt"] = "Alpha Wolf", ["Bear Pelt"] = "Bear" }
		for _, trader in ipairs(CollectionService:GetTagged("PeltTrader")) do
			local wanted = trader:IsDescendantOf(workspace) and trader:GetAttribute(wantKey)
			local animal = wanted and SOURCE[wanted]
			local tool = animal and N.bestTool("enemy")
			if tool then
				local folder = workspace:FindFirstChild("Characters")
				local target, targetGap
				for _, model in ipairs(folder and folder:GetChildren() or {}) do
					local part = model.Name == animal and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart)
					if part then
						local distance = N.gap(part.Position, N.root().Position)
						if not targetGap or distance < targetGap then
							target, targetGap = model, distance
						end
					end
				end
				if target then
					say("Hunting", ("a %s for the pelt trader's %s"):format(animal, wanted))
					Act.equip(tool)
					local part = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
					local started, swings = os.clock(), 0
					N.fighting = true
					while N.alive and Config.N99Auto and target.Parent == folder and part.Parent and os.clock() - started < 10 do
						N.hover(part.Position + Vector3.new(0, 40, 0))
						Act.swing(target, tool)
						swings += 1
						task.wait(swingGap(tool))
					end
					local spot = part.Parent and part.Position or N.root().Position - Vector3.new(0, 38, 0)
					N.land()
					N.fighting = false
					Travel.jump(spot, 4)
					log(("hunted a %s for the trader: %s after %d swings"):format(animal, target.Parent == folder and "still alive" or "dead", swings))
					traderAfter = os.clock() + 3
					return true
				end
			end
		end
		traderAfter = os.clock() + 20
		return false
	end
	-- ── fishing: the server decides when something bites; no minigame is needed to land it ──
	local fishAfter = 0
	local fishHops = 0
	local meatCounted, meatLying = 0, 0
	if not getgenv().N99FishStats then
		local ok, data = pcall(function()
			return game:GetService("HttpService"):JSONDecode(readfile("NinetyNineNights/fishstats.json"))
		end)
		getgenv().N99FishStats = ok and type(data) == "table" and data or {}
	end
	N.fishStats = getgenv().N99FishStats
	for _, kind in ipairs({ "hot", "plain", "pond" }) do
		local book = N.fishStats[kind] or {}
		book.casts, book.catches, book.seconds, book.items = book.casts or 0, book.catches or 0, book.seconds or 0, book.items or {}
		N.fishStats[kind] = book
	end
	local function fish()
		if not Config.N99Fish or os.clock() < fishAfter or World.health < World.maxHealth * 0.8 then
			return false
		end
		-- No more fishing while hundreds of raw fish lie uncooked (604 salmon, 338 swordfish).
		local rawFish = 0
		for _, item in ipairs(N.items()) do
			if item:GetAttribute("Cookable") and (item.Name == "Salmon" or item.Name == "Swordfish" or item.Name == "Mackerel" or item.Name == "Shark" or item.Name == "Clownfish") then
				rawFish += 1
			end
		end
		if rawFish > 120 then
			fishAfter = os.clock() + 600
			return false
		end
		local rod
		for _, tool in ipairs(N.inventory()) do
			if tool:GetAttribute("ToolName") == "Fishing Rod" then
				rod = tool
			end
		end
		-- The best water this rod can fish: higher-tier water gives better catches (the guides
		-- name Cultist Gems from the top tier with a Strong Rod); nearest of that tier.
		local rodTier = rod and (tonumber(rod:GetAttribute("ToolTier")) or 1) or 0
		local water, waterGap, waterTier
		for _, part in ipairs(rod and CollectionService:GetTagged("Water") or {}) do
			local tier = tonumber(part:GetAttribute("FishingSpotTier")) or 1
			if part:IsA("BasePart") and part:IsDescendantOf(workspace) and not part:GetAttribute("IsLava") and inRange(part.Position) and tier <= rodTier and safe(part.Position) then
				local distance = N.gap(part.Position, N.firePosition())
				if not waterTier or tier > waterTier or (tier == waterTier and distance < waterGap) then
					water, waterGap, waterTier = part, distance, tier
				end
			end
		end
		if not water then
			fishAfter = os.clock() + 120
			return false
		end
		say("Fishing", ("with the %s"):format(rod.Name))
		local spot = water.Position + Vector3.new(0, water.Size.Y / 2 + 0.2, 0)
		-- While the crashed ship still wants batteries, the alien pond that holds one comes first.
		local marks = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Landmarks")
		if (N.shipSockets or 0) > 0 and marks then
			for _, landmark in ipairs(marks:GetChildren()) do
				local hot = landmark:GetAttribute("HasBattery") and landmark:FindFirstChild("Hotspot", true)
				if hot and hot:IsA("BasePart") and (tonumber(landmark:GetAttribute("FishingSpotTier")) or 1) <= rodTier and safe(hot.Position) then
					local near, nearGap
					for _, part in ipairs(CollectionService:GetTagged("Water")) do
						if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
							local gap = N.gap(part.Position, hot.Position)
							if not nearGap or gap < nearGap then
								near, nearGap = part, gap
							end
						end
					end
					if near and nearGap < 80 then
						water, waterTier, spot = near, "alien pond", Vector3.new(hot.Position.X, near.Position.Y + near.Size.Y / 2 + 0.2, hot.Position.Z)
					end
				end
			end
		end
		-- The splashing patches ("FishHotspot" parts, Active=true while they splash): is a cast
		-- into one better than a cast into plain water? Both are timed, cast by cast, and kept
		-- between runs; until each has a fair sample the two take turns, then the better is used.
		local stats = N.fishStats
		local mode = "plain"
		local hotPatch, patchSpent
		if waterTier ~= "alien pond" then
			local hot, hotGap, hotTier
			for _, patch in ipairs(CollectionService:GetTagged("FishHotspot")) do
				if patch:IsA("BasePart") and patch:IsDescendantOf(workspace) and patch:GetAttribute("Active") == true and inRange(patch.Position) and safe(patch.Position) then
					local zone = patch.Parent and patch.Parent.Parent
					local tier = zone and tonumber(zone:GetAttribute("FishingSpotTier") or (zone.Parent and zone.Parent:GetAttribute("FishingSpotTier"))) or 1
					local gap = N.gap(patch.Position, N.firePosition())
					-- The best tier this rod may fish that is splashing right now; a splashing
					-- patch of a lower tier still beats plain water of the top one twelve to one.
					if type(waterTier) == "number" and tier <= rodTier and (not hotGap or tier > hotTier or (tier == hotTier and gap < hotGap)) then
						hot, hotGap, hotTier = patch, gap, tier
					end
				end
			end
			local function rate(kind)
				local book = stats[kind]
				return book.seconds > 0 and book.catches / book.seconds or 0
			end
			local wantHot = hot and (stats.hot.casts < 6 or stats.plain.casts < 6) and stats.hot.casts <= stats.plain.casts
			-- Measured: 6 casts into a patch bit after 1.1 s each, 6 into plain water after
			-- 12.3 s each, the same kinds of catch. Six of each is sample enough.
			if hot and stats.hot.casts >= 6 and stats.plain.casts >= 6 then
				wantHot = rate("hot") >= rate("plain")
			end
			if hot and wantHot then
				local near, nearGap
				for _, part in ipairs(CollectionService:GetTagged("Water")) do
					if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
						local gap = N.gap(part.Position, hot.Position)
						if not nearGap or gap < nearGap then
							near, nearGap = part, gap
						end
					end
				end
				if near and nearGap < 60 then
					hotPatch = hot
					waterTier = hotTier or waterTier
					mode, water = "hot", near
					spot = Vector3.new(hot.Position.X, near.Position.Y + near.Size.Y / 2 + 0.2, hot.Position.Z)
				end
			end
			if mode == "plain" then
				-- Plain means plain: the point of this water farthest from every patch.
				local far, farGap
				for dx = -10, 10, 5 do
					for dz = -10, 10, 5 do
						local point = spot + Vector3.new(dx, 0, dz)
						local nearest = math.huge
						for _, patch in ipairs(CollectionService:GetTagged("FishHotspot")) do
							if patch:IsA("BasePart") and patch:IsDescendantOf(workspace) then
								nearest = math.min(nearest, N.gap(patch.Position, point))
							end
						end
						if not farGap or nearest > farGap then
							far, farGap = point, nearest
						end
					end
				end
				spot = far or spot
			end
		else
			mode = "pond"
		end
		-- Never beside one of the night's unkillable things: they reach a hovering character.
		for _, foe in ipairs(N.enemies(160, spot)) do
			if foe.monster then
				fishAfter = os.clock() + 40
				log(("FISH: not now, %s is %d studs from the water"):format(foe.model.Name, foe.distance))
				return false
			end
		end
		-- Whatever stands by the water is killed first (it used to end the session at once:
		-- "fished 0 casts", three times in a row at one pond).
		local shore = {}
		for _, foe in ipairs(N.enemies(45, spot)) do
			if winnable(foe) then
				shore[#shore + 1] = foe
			end
		end
		if #shore > 0 and Config.N99Fight then
			fight(shore)
		end
		local caught, casts = {}, 0
		N.fighting = true
		N.hover(spot + Vector3.new(0, 14, 0))
		task.wait(0.6)
		Act.equip(rod, true)
		local started = os.clock()
		-- A splashing patch bites within a second or two, so it is fished much longer.
		while N.alive and Config.N99Auto and N.alive_() and casts < (mode == "hot" and 24 or 6) and os.clock() - started < (mode == "hot" and 70 or 110) and not N.campAlarm do
			N.refresh()
			if hotPatch and hotPatch:GetAttribute("Active") ~= true then
				-- A patch is spent after about six catches; the next splashing one is fished
				-- straight away.
				log(("FISH: the patch stopped splashing after %d casts"):format(casts))
				patchSpent = true
				break
			end
			if #N.enemies(30) > 0 or World.health < World.maxHealth * 0.7 or os.clock() - (N.danger or 0) < 5 then
				local close = N.enemies(30)[1]
				log(("FISH: stopped after %d casts: %s"):format(casts, close and ("%s %d studs away"):format(close.model.Name, close.distance) or (World.health < World.maxHealth * 0.7 and "health" or "the lifeguard fired")))
				break
			end
			casts += 1
			local done, result = false, nil
			task.spawn(function()
				local ok, value = pcall(function()
					return N.send and game:GetService("ReplicatedStorage").RemoteEvents.StartCatchTimer:InvokeServer(rod, water, spot)
				end)
				result, done = ok and value or nil, true
			end)
			-- The game's one chat code: "yay fishing", typed while a line is out, pays 2 diamonds
			-- (from the public code lists; the lobby codes are redeemed by RequestInputCode).
			-- Said once per account; the file remembers.
			if not N.yayFishing and not (isfile and isfile(N.FOLDER .. "/yayfishing.txt")) then
				N.yayFishing = true
				task.spawn(function()
					task.wait(0.4)
					local before = tonumber(localPlayer:GetAttribute("Diamonds")) or tonumber(workspace:GetAttribute("Diamonds")) or -1
					local sent = pcall(function()
						game:GetService("TextChatService").TextChannels.RBXGeneral:SendAsync("yay fishing")
					end)
					task.wait(3)
					local after = tonumber(localPlayer:GetAttribute("Diamonds")) or tonumber(workspace:GetAttribute("Diamonds")) or -1
					log(("CODE: said \"yay fishing\" in chat while fishing (%s); diamonds %s -> %s"):format(sent and "sent" or "chat refused it", tostring(before), tostring(after)))
					pcall(writefile, N.FOLDER .. "/yayfishing.txt", os.date("!%Y-%m-%d %H:%M:%S") .. " " .. tostring(before) .. " -> " .. tostring(after))
				end)
			end
			local waited = os.clock()
			while not done and os.clock() - waited < 25 and not N.campAlarm and os.clock() - (N.danger or 0) > 5 do
				task.wait(0.1)
			end
			local book = stats[mode]
			if book and (done or os.clock() - waited >= 25) then
				book.casts += 1
				book.seconds += os.clock() - waited
			end
			if type(result) == "table" and result.Item then
				N.send("ConfirmCatchItem")
				caught[#caught + 1] = tostring(result.Item)
				if book then
					book.catches += 1
					book.items[tostring(result.Item)] = (book.items[tostring(result.Item)] or 0) + 1
				end
				task.wait(0.7)
			end
			N.send("EndCatching")
			task.wait(0.3)
		end
		N.land()
		N.fighting = false
		Travel.jump(Travel.lastSafe or N.firePosition() + Vector3.new(7, 4, 0), 3)
		N.stats.fish = (N.stats.fish or 0) + #caught
		pcall(function()
			writefile("NinetyNineNights/fishstats.json", game:GetService("HttpService"):JSONEncode(stats))
		end)
		local function line(kind)
			local book = stats[kind]
			return ("%s %d casts, %d catches, %.1fs a cast"):format(kind, book.casts, book.catches, book.casts > 0 and book.seconds / book.casts or 0)
		end
		log(("fished %d casts (%s) in tier-%s water with the %s: caught %s (rod XP %s/%s) | so far: %s; %s"):format(casts, mode == "hot" and "INTO A SPLASHING PATCH" or mode == "plain" and "plain water" or mode, tostring(waterTier), rod.Name, #caught > 0 and table.concat(caught, ", ") or "nothing", tostring(rod:GetAttribute("XP")), tostring(rod:GetAttribute("LevelUpXP")), line("hot"), line("plain")))
		-- Until the rod is the Strong one (and whenever the camp is out of gems) fishing comes
		-- round often; otherwise it stays one activity among several.
		local keen = not rod.Name:find("^Strong") or (World.gems or 0) == 0
		fishAfter = os.clock() + (#caught > 0 and (keen and 45 or 150) or 300)
		if patchSpent and #caught > 0 then
			fishHops = (fishHops or 0) + 1
			if fishHops < 4 then
				fishAfter = os.clock() + 1
			else
				fishHops = 0
			end
		else
			fishHops = 0
		end
		return true
	end
	-- ── tool upgrades: a rod or flute that has earned its level is taken to the toolsmith's bench ──
	local upgradeAfter = 0
	local function upgradeTools()
		if not Config.N99Upgrades or os.clock() < upgradeAfter then
			return false
		end
		local map = workspace:FindFirstChild("Map")
		local smith = map and map:FindFirstChild("Landmarks") and map.Landmarks:FindFirstChild("ToolSmith")
		local bench = smith and smith:FindFirstChild("UpgradeBench")
		if not bench or not N.pivot(bench) or bench:GetAttribute("Upgrading") or bench:GetAttribute("LocalUpgrading") then
			upgradeAfter = os.clock() + 30
			return false
		end
		local REMOTE = { ["Fishing Rod"] = "RequestUpgradeRod", ["Taming Flute"] = "RequestUpgradeFlute" }
		for _, tool in ipairs(N.inventory()) do
			local remoteName = REMOTE[tool:GetAttribute("ToolName") or ""]
			local xp, needed = tonumber(tool:GetAttribute("XP")), tonumber(tool:GetAttribute("LevelUpXP"))
			-- Only when the bench has a better version of it to give.
			local family = smith:FindFirstChild(remoteName == "RequestUpgradeRod" and "RodUpgrades" or "FluteUpgrades")
			if remoteName and xp and needed and xp >= needed and family and family:FindFirstChild(tool.Name) and not tool.Name:find("^Strong") then
				say("Upgrading", tool.Name)
				upgradeAfter = os.clock() + 45
				if clearAround(N.pivot(bench)) then
					return true
				end
				Travel.to(N.pivot(bench), 8, onlyDeath, 30)
				local name = tool.Name
				local home = tool.Parent
				pcall(function()
					tool.Parent = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
				end)
				local result = N.ask(remoteName, tool, bench)
				local ok = type(result) == "table" and result.Success
				if not ok then
					task.wait(0.5)
					pcall(function()
						if tool.Parent ~= home then
							tool.Parent = home
						end
					end)
				end
				task.wait(2)
				-- The better tool is not handed over: it is left lying by the bench (seen live:
				-- "accepted", nothing carried, a Good Rod on the ground 13 studs from the smith).
				-- Take it at once, and mark it as mine so the gear pass fetches it if this misses.
				if ok then
					local at = N.pivot(bench)
					for _, item in ipairs(N.items()) do
						local family_ = item:GetAttribute("ToolName")
						if (family_ == "Fishing Rod" or family_ == "Taming Flute") and item.PrimaryPart and N.gap(item.PrimaryPart.Position, at) < 40 then
							N.wantBack[item] = true
							if N.away(item) > 6 then
								Travel.to(item.PrimaryPart.Position, 4, onlyDeath, 10)
							end
							local took = Act.take(item, "tool")
							log(("upgrade: the new %s lay by the bench: %s"):format(item.Name, took and "taken" or "could not take it yet"))
							if took then
								N.wantBack[item] = nil
							end
						end
					end
				end
				local now = {}
				for _, mine in ipairs(N.inventory()) do
					if mine:GetAttribute("ToolName") == "Fishing Rod" or mine:GetAttribute("ToolName") == "Taming Flute" then
						now[#now + 1] = mine.Name
					end
				end
				log(("upgrade %s at the toolsmith: %s (xp %d of %d); now carrying %s"):format(name, ok and "accepted" or ("refused " .. tostring(type(result) == "table" and (result.Error or result.Reason) or result)), xp, needed, table.concat(now, ", ")))
				if not ok then
					upgradeAfter = os.clock() + 600
				end
				return true
			end
		end
		upgradeAfter = os.clock() + 30
		return false
	end
	-- ── diamonds: taken the moment one exists, from wherever it lies ──
	-- Verified live: RequestTakeDiamonds counts from any distance (70 -> 71 from 1,388 studs).
	-- A diamond stays on the list until the account's total has really gone up for it.
	do
		local tries, lastNote = {}, 0
		N.diamonds = { taken = 0, waiting = 0 }
		N.loop("diamonds", 1.5, function()
			if not Config.N99Auto or LOBBY or Config.N99Diamonds == false then
				return
			end
			local waiting = 0
			for _, item in ipairs(N.items()) do
				local worth = tonumber(item:GetAttribute("Diamonds"))
				if worth and item.Parent and not item:GetAttribute("Locked") then
					local record = tries[item] or { n = 0, after = 0 }
					tries[item] = record
					if os.clock() >= record.after then
						local before = tonumber(localPlayer:GetAttribute("Diamonds")) or 0
						-- After two tries from afar, the next ones are made standing on it.
						if record.n >= 2 and item.PrimaryPart and N.alive_() and not N.enemies(40)[1] and N.away(item) > 12 then
							Travel.jump(item.PrimaryPart.Position, 6)
						end
						N.send("RequestTakeDiamonds", item)
						local waited = os.clock()
						while (tonumber(localPlayer:GetAttribute("Diamonds")) or 0) <= before and os.clock() - waited < 1.5 do
							task.wait(0.05)
						end
						local now = tonumber(localPlayer:GetAttribute("Diamonds")) or 0
						if now > before then
							N.diamonds.taken += now - before
							tries[item] = nil
							log(("DIAMOND +%d (%s): total %d, %d taken this session"):format(now - before, tostring(item:GetAttribute("DiamondSource")), now, N.diamonds.taken))
						else
							record.n += 1
							record.after = os.clock() + math.min(10 * record.n, 120)
							waiting += 1
							if record.n == 1 or record.n % 6 == 0 then
								log(("DIAMOND not credited yet (%s, try %d): stays on the list"):format(tostring(item:GetAttribute("DiamondSource")), record.n))
							end
						end
					else
						waiting += 1
					end
				elseif worth then
					waiting += 1
				end
			end
			N.diamonds.waiting = waiting
		end)
	end
	-- ── the game's confirm prompts: read, logged, and answered ──
	-- The server asks through Interface.Warning and waits for Confirm or Cancel.
	do
		-- The game shows each prompt as a *copy* of Interface.Warning (the original stays hidden as
		-- the template), and a prompt left alone answers itself "Cancel" after its timeout.
		local answered = {}
		function N.prompts()
			local list = {}
			local gui = localPlayer.PlayerGui:FindFirstChild("Interface")
			for _, box in ipairs(gui and gui:GetChildren() or {}) do
				if box.Name == "Warning" and box:IsA("GuiObject") and box.Visible and box:FindFirstChild("Buttons") then
					list[#list + 1] = box
				end
			end
			return list
		end
		N.loop("prompts", 0.1, function()
			if not Config.N99Auto or LOBBY then
				return
			end
			for _, box in ipairs(N.prompts()) do
				if not answered[box] then
					answered[box] = true
					local header = box:FindFirstChild("Header") and box.Header.Text or ""
					local body = box:FindFirstChild("Description") and box.Description.Text or ""
					-- Befriending a kid that is home makes it a helper; that is always wanted. Anything
					-- else is left for a person to read.
					local yes = header:find("^Befriend") ~= nil
					local button = box.Buttons:FindFirstChild(yes and "ConfirmButton_Lower" or "")
					local pressed = 0
					for _, part in ipairs(button and button:GetDescendants() or {}) do
						if part:IsA("GuiButton") then
							for _, connection in ipairs(getconnections(part.Activated)) do
								pcall(function()
									connection:Fire()
								end)
								pressed += 1
							end
						end
					end
					local waited = os.clock()
					while box.Parent and os.clock() - waited < 2 do
						task.wait(0.05)
					end
					local closed = box.Parent == nil
					N.lastPrompt = { header = header, body = body, confirmed = pressed > 0 and closed, at = os.clock() }
					log(("PROMPT \"%s\": %s -> %s"):format(header, body:gsub("\n", " "), pressed > 0 and (closed and "confirmed, prompt closed" or "pressed Confirm but it is still open") or (yes and "could not press Confirm" or "left alone (not one I answer)")))
					if not closed then
						answered[box] = nil
					end
				end
			end
		end)
	end
	-- ── the kids' belongings: each kid at the camp takes the things with its name on them ──
	local trinketTried, trinketAfter, trinketFails = {}, 0, 0
	local function deliverTrinkets()
		if not Config.N99Kids or os.clock() < trinketAfter or (tonumber(workspace:GetAttribute("CultistsAtFire")) or 0) > 0 then
			return false
		end
		local folder = workspace:FindFirstChild("Characters")
		local kids = {}
		for _, model in ipairs(folder and folder:GetChildren() or {}) do
			local title = model:GetAttribute("KidId") and model:GetAttribute("PingName")
			if title and model:GetAttribute("Rescued") and not model:GetAttribute("HoldingItem") then
				kids[title] = model
			end
		end
		for _, item in ipairs(N.items()) do
			local owner = item.Name:match("^(.- Kid)'s ")
			local kid = owner and kids[owner]
			if kid and item.PrimaryPart and not item:GetAttribute("Locked") and (trinketTried[item] or 0) < 2 and (not kid:GetAttribute("Friending") or not N.trinketHome(item)) and safe(item.PrimaryPart.Position) then
				trinketTried[item] = (trinketTried[item] or 0) + 1
				trinketAfter = os.clock() + 6
				local name = item.Name
				say("Fetching", ("%s for %s"):format(name, owner))
				if N.away(item) > 50 then
					if clearAround(item.PrimaryPart.Position) then
						trinketTried[item] -= 1
						return true
					end
					Travel.jump(item.PrimaryPart.Position, 10)
				end
				N.send("RequestStartDraggingItem", item)
				local waited = os.clock()
				while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.2 do
					task.wait(0.05)
				end
				local where = N.pivot(kid)
				Travel.jump(where, 8)
				if item.Parent and item.PrimaryPart then
					item:PivotTo(CFrame.new(where + Vector3.new(2, 2, 0)))
					task.wait(0.4)
				end
				local home = item.Parent
				pcall(function()
					item.Parent = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
				end)
				local result = N.ask("AttemptGiveKidItem", kid, item)
				local ok = type(result) == "table" and result.Success
				if not ok then
					task.wait(0.5)
					pcall(function()
						if home and item.Parent ~= home then
							item.Parent = home
						end
					end)
				end
				-- The hand-over is only done once whatever the game asks next has been answered.
				-- A kid not yet befriended answers with "Befriend <Kid>?"; stay beside it until that
				-- has been confirmed, has closed, and the kid really counts as a friend.
				local asked = os.clock()
				local wasFriend = kid:GetAttribute("Friending")
				while ok and os.clock() - asked < (wasFriend and 1.5 or 6) and not (N.lastPrompt and N.lastPrompt.at > asked - 0.5) do
					if N.away(kid) > 8 then
						Travel.jump(N.pivot(kid), 6)
					end
					task.wait(0.1)
				end
				local settle = os.clock()
				while ok and not wasFriend and not kid:GetAttribute("Friending") and os.clock() - settle < 6 do
					task.wait(0.2)
				end
				while #N.prompts() > 0 and os.clock() - settle < 8 do
					task.wait(0.1)
				end
				if ok and not wasFriend and not kid:GetAttribute("Friending") then
					-- Not done: the kid took it but is no friend yet, so this one may be given again.
					trinketTried[item] = math.max((trinketTried[item] or 1) - 1, 0)
					trinketFails = (trinketFails or 0) + 1
					if trinketFails > 4 then
						trinketTried[item] = 2
					end
				else
					trinketFails = 0
				end
				N.stats.trinkets = (N.stats.trinkets or 0) + (ok and 1 or 0)
				local fields = {}
				for key, value in pairs(type(result) == "table" and result or {}) do
					fields[#fields + 1] = tostring(key) .. "=" .. tostring(value)
				end
				local prompt = N.lastPrompt and N.lastPrompt.at > asked - 0.5 and (("prompt \"%s\" %s"):format(N.lastPrompt.header, N.lastPrompt.confirmed and "confirmed" or "not confirmed")) or "no prompt followed"
				log(("gave %s to %s: %s {%s}; %s; kid holding %s, befriended %s (level %s, hunger %s), prompts left open %d"):format(name, owner, ok and "taken" or "refused", table.concat(fields, ", "), prompt, tostring(kid:GetAttribute("HoldingItem")), tostring(kid:GetAttribute("Friending")), tostring(kid:GetAttribute("FriendLevel")), tostring(kid:GetAttribute("Hunger")), #N.prompts()))
				return true
			end
		end
		trinketAfter = os.clock() + 30
		return false
	end
	-- ── chests open from anywhere; what the far ones drop is flown home ──
	-- Verified live: RequestOpenItemChest counts from 10,000 studs (31 cave chests opened from
	-- the camp), and a hover down to the caves, a drag request and a hover back brought a
	-- Cultist Gem home at full health.
	do
		local asked = {}
		N.loop("chests-afar", 4, function()
			if not Config.N99Auto or LOBBY or not Config.N99Chests then
				return
			end
			local key = tostring(localPlayer.UserId) .. "Opened"
			local sent = 0
			for _, item in ipairs(N.items()) do
				-- (never a reindeer's reward present, LootTable ChristmasChest2: its candy canes are
				-- spawned by the game's own open routine on this client, and the bare remote opens
				-- it without them. Three presents, 18 canes, were lost that way on the update's
				-- first day. The plain loot presents, ChristmasPresent1, hold no canes.)
				if item:GetAttribute("LootTable") and not item:GetAttribute(key) and not item:GetAttribute("Locked") and not (item:HasTag("ChristmasPresent") and tostring(item:GetAttribute("LootTable")):find("^ChristmasChest")) and (asked[item] or 0) < os.clock() then
					asked[item] = os.clock() + 60
					N.send("RequestOpenItemChest", item)
					sent += 1
					task.wait(0.12)
				end
			end
			if sent > 0 then
				task.wait(2)
				local opened = 0
				for item in pairs(asked) do
					if item.Parent and item:GetAttribute(key) then
						opened += 1
						asked[item] = nil
					end
				end
				log(("CHESTS: asked %d to open from afar, %d now open"):format(sent, opened))
			end
		end)
	end
	local haulTried, haulAfter = {}, 0
	local function haulWorth(item)
		if not item.PrimaryPart or item:GetAttribute("Locked") or (haulTried[item] or 0) >= 2 then
			return false
		end
		local kind = N.kindOf(item)
		if kind == "gem" or kind == "heal" or item.Name == "Cake" or item:GetAttribute("AlienTechId") then
			return true
		end
		-- What the forge is short of at the camp (tusks and pelts lie where the animal fell).
		if N.anvilShort and N.anvilShort[item.Name] then
			return true
		end
		-- Weapons, armour and tools I do not carry yet are worth the trip too (the alien
		-- ship's chest leaves its Laser Cannon ten thousand studs from the camp).
		if kind == "tool" or kind == "armour" then
			for _, tool in ipairs(N.inventory()) do
				if tool.Name == item.Name then
					return false
				end
			end
			-- ...and only when it would be taken once it lay at the camp: seven trips to
			-- the caves fetched Impact Grenades and a Spear that then stayed on the ground.
			local ok, better = pcall(upgrade, item, kind)
			return ok and better and true or false
		end
		return false
	end
	---Brings gems, cakes and healing home from places far outside the map (the caves).
	local function haulFar()
		if os.clock() < haulAfter or not Config.N99Loot then
			return false
		end
		local fire = N.firePosition()
		local first
		for _, item in ipairs(N.items()) do
			if haulWorth(item) and N.gap(item.PrimaryPart.Position, fire) > ((N.anvilShort and N.anvilShort[item.Name]) and 150 or 2500) then
				first = item
				break
			end
		end
		-- A gem a chest dropped where nothing is streamed in (the alien ship's stone chests are
		-- opened from the camp and leave their loot 10,000 studs away): it has no parts here,
		-- only a pivot. Going above that spot streams it in; then it is hauled like the rest.
		if not first and World.health >= 85 then
			for _, item in ipairs(N.items()) do
				-- (Cakes too: two lay unloaded at a tea-party scene 10,860 studs off while two
				-- kids had been asking for cake all night; and bandages and MedKits, which
				-- the kids take as well. Not the caves: the cave run goes in by its door.)
				local wantedFar = item.Name:find("Gem", 1, true) or item.Name == "Cake" or item.Name == "MedKit" or item.Name == "Bandage"
				if not item.PrimaryPart and wantedFar and not item:GetAttribute("Locked") and (haulTried[item] or 0) < 2 then
					local spot = item:GetPivot().Position
					local caveDoor = workspace:GetAttribute("CaveTeleport_Entrance1")
					local inCaves = typeof(caveDoor) == "CFrame" and N.gap(spot, caveDoor.Position) < 1600
					if N.gap(spot, fire) > 2500 and spot.Magnitude > 10 and (not inCaves or item.Name:find("Gem", 1, true)) then
						N.noCatch = os.clock() + 8
						haulTried[item] = (haulTried[item] or 0) + 1
						say("Hauling", ("going to where a %s lies unloaded, %d studs away"):format(item.Name, N.gap(spot, fire)))
						N.hover(spot + Vector3.new(0, 45, 0))
						local waited = os.clock()
						while os.clock() - waited < 5 and not item.PrimaryPart and World.health >= 60 do
							task.wait(0.1)
						end
						log(("HAUL: went to an unloaded %s: %s after %.1fs, health %d"):format(item.Name, item.PrimaryPart and "it loaded" or "it never loaded", os.clock() - waited, World.health))
						if item.PrimaryPart then
							haulTried[item] = 0
							first = item
						else
							N.hover(fire + Vector3.new(16, 6, 0))
							task.wait(0.5)
							N.land()
						end
						break
					end
				end
			end
		end
		if not first or World.health < 70 then
			haulAfter = os.clock() + 20
			return false
		end
		local there = first.PrimaryPart.Position
		local batch = {}
		for _, item in ipairs(N.items()) do
			if haulWorth(item) and N.gap(item.PrimaryPart.Position, there) < 60 and #batch < 8 then
				batch[#batch + 1] = item
				haulTried[item] = (haulTried[item] or 0) + 1
			end
		end
		say("Hauling", ("%d things home from %d studs away"):format(#batch, N.gap(there, fire)))
		local health = World.health
		-- Low over it only when nothing hostile is about; otherwise from well above.
		local crowded = #N.enemies(60, there) > 0
		N.hover(there + Vector3.new(0, crowded and 45 or 7, 0))
		task.wait(0.9)
		for _, item in ipairs(batch) do
			N.send("RequestStartDraggingItem", item)
		end
		local waited = os.clock()
		local owned = 0
		while os.clock() - waited < 1.6 do
			owned = 0
			for _, item in ipairs(batch) do
				if item:GetAttribute("Owner") == localPlayer.UserId then
					owned += 1
				end
			end
			if owned == #batch then
				break
			end
			task.wait(0.05)
		end
		local home = fire + Vector3.new(16, 6, 0)
		N.hover(home)
		task.wait(1)
		local names = {}
		for index, item in ipairs(batch) do
			if item.Parent and item.PrimaryPart and item:GetAttribute("Owner") == localPlayer.UserId then
				item:PivotTo(CFrame.new(home + Vector3.new(2 + index * 1.5, -2, 3)))
				names[#names + 1] = item.Name
			end
		end
		task.wait(0.6)
		for _, item in ipairs(batch) do
			N.send("StopDraggingItem", item)
		end
		N.land()
		N.refresh()
		log(("HAUL: brought %d of %d home (%s); health %d -> %d"):format(#names, #batch, table.concat(names, ", "), health, World.health))
		haulAfter = os.clock() + 3
		return true
	end
	-- ── one-off world objectives that answer from anywhere ──
	-- Verified live on the 06:38 run: RequestBuildAnvilPiece(workshop, piece) built all three
	-- anvil pieces from 800 studs away (WorkshopComplete=true), and RequestPlaceOwlFeather(
	-- feather, slot) filled the Owl Nest's five slots from 1,088 studs (Completed=true; a fourth
	-- forest-gem fragment appeared in the world straight after).
	local remoteJobsAfter, scannerTried = 0, {}
	-- ── the Tool Smith sells for coins from any distance (verified: 25 coins gone and a
	-- Bandage in the inventory from 1,166 studs away). A rod if none is owned, then bandages
	-- while few are carried; their price climbs 25 a time, so coins are kept in hand. ──
	local shopAfter = 0
	N.shop = { bought = {} }
	local function shops()
		if Config.N99Shops == false or os.clock() < shopAfter then
			return false
		end
		shopAfter = os.clock() + 30
		local map = workspace:FindFirstChild("Map")
		local smith = map and map:FindFirstChild("Landmarks") and map.Landmarks:FindFirstChild("ToolSmith")
		local bag = localPlayer:FindFirstChild("Inventory")
		local coins = tonumber(localPlayer:GetAttribute("Coins")) or 0
		if not (smith and bag) then
			return false
		end
		local rods, heals = 0, 0
		for _, tool in ipairs(bag:GetChildren()) do
			if tool.Name:find("Rod", 1, true) then
				rods += 1
			elseif tool.Name == "Bandage" or tool.Name == "MedKit" then
				heals += 1
			end
		end
		local function bought(what, count)
			local deadline = os.clock() + 4
			while os.clock() < deadline and count() == 0 do
				task.wait(0.2)
			end
			local ok = count() > 0
			N.shop.bought[#N.shop.bought + 1] = what .. (ok and "" or " (refused)")
			log(("SHOP: bought %s from the Tool Smith: %s; coins %d -> %s"):format(what, ok and "received" or "NOT received", coins, tostring(localPlayer:GetAttribute("Coins"))))
			return ok
		end
		for item in pairs(N.wantBack) do
			if item.Parent and item.Name:find("Rod", 1, true) then
				rods += 1
			end
		end
		if rods == 0 and Config.N99Fish and coins >= 20 and not N.shop.rod then
			N.shop.rod = true
			say("Shopping", "an Old Rod from the Tool Smith")
			N.send("RequestPurchaseTool", "Old Rod")
			return bought("Old Rod", function()
				for _, tool in ipairs(bag:GetChildren()) do
					if tool.Name:find("Rod", 1, true) then
						return 1
					end
				end
				return 0
			end)
		end
		local gui = localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild("Interface")
		local row = gui and gui:FindFirstChild("ToolSmith") and gui.ToolSmith:FindFirstChild("ExtrasFrame") and gui.ToolSmith.ExtrasFrame:FindFirstChild("Bandage")
		local price = row and row:FindFirstChild("CraftButton") and tonumber((row.CraftButton.TextLabel.Text:match("%d+"))) or (25 + 25 * (N.shop.bandages or 0))
		if heals < 3 and coins >= price + 60 then
			say("Shopping", ("a Bandage for %d coins"):format(price))
			N.send("RequestPurchaseExtra", "Bandage")
			N.shop.bandages = (N.shop.bandages or 0) + 1
			local had = heals
			local ok = bought("a Bandage", function()
				local now = 0
				for _, tool in ipairs(bag:GetChildren()) do
					if tool.Name == "Bandage" or tool.Name == "MedKit" then
						now += 1
					end
				end
				return now > had and 1 or 0
			end)
			-- the window's own price label only moves when the window does the buying
			if ok and row and row:FindFirstChild("CraftButton") then
				row.CraftButton.TextLabel.Text = tostring(price + 25) .. " Coins"
			end
			return ok
		end
		return false
	end
	-- ── taming: a flute from the Tool Smith, small animals for the flute's experience, then
	-- the two strongest animals the flute can manage are kept as pets that fight beside me.
	-- The game's own steps: RequestTame_Neutral(animal, flute), the flute minigame (client
	-- only), RequestTame_Hungry(animal, flute), then RequestTame_Feed(animal, food, slot) for
	-- each food it asks for; repeated until it is tame. ──
	local tameAfter, tameFails = 0, {}
	local FLUTE_TIME = { 2.75, 3, 3.5, 5 }
	-- what each kind of animal is worth to the flute is kept across reloads of the script
	getgenv().N99TameXp = getgenv().N99TameXp or {}
	N.tame = { tamed = {}, released = 0, tries = 0, note = "", xp = getgenv().N99TameXp }
	-- ── what the screen says. Every window, banner or pop-up of the game's own interface
	-- that becomes visible is read and written to the log with its text, so nothing the game
	-- tells the player goes unseen (a standing rule for every script: read the prompts, act
	-- on what they say). N.prompts_.recent keeps the last of them for the planner. ──
	N.prompts_ = { recent = {}, seen = {} }
	do
		local shown = {}
		local function textsOf(frame)
			local texts, count = {}, 0
			if (frame:IsA("TextLabel") or frame:IsA("TextButton")) and frame.Text ~= "" then
				texts[#texts + 1] = frame.Text:gsub("<[^>]+>", ""):sub(1, 120)
			end
			for _, child in ipairs(frame:GetDescendants()) do
				count += 1
				if count > 400 or #texts >= 6 then
					break
				end
				if (child:IsA("TextLabel") or child:IsA("TextButton")) and child.Visible and child.Text ~= "" and #child.Text > 2 then
					local line = child.Text:gsub("<[^>]+>", ""):sub(1, 120)
					if not table.find(texts, line) then
						texts[#texts + 1] = line
					end
				end
			end
			return texts
		end
		-- The game's own pop-up messages ("not enough coins", "the Pelt Trader has arrived",
		-- warnings) are made as "MessageToDestroy" labels: each is read as it appears.
		N.prompts_.popups = {}
		do
			local gui = localPlayer:FindFirstChild("PlayerGui")
			if gui then
				table.insert(N.connections, gui.DescendantAdded:Connect(function(made)
					if made.Name ~= "MessageToDestroy" or LOBBY then
						return
					end
					task.wait(0.15)
					local words = {}
					if (made:IsA("TextLabel") or made:IsA("TextButton")) and made.Text ~= "" then
						words[#words + 1] = made.Text
					end
					for _, child in ipairs(made:GetDescendants()) do
						if (child:IsA("TextLabel") or child:IsA("TextButton")) and #child.Text > 2 and #words < 3 then
							words[#words + 1] = child.Text
						end
					end
					local line = table.concat(words, " | "):gsub("<[^>]+>", ""):sub(1, 160)
					if line ~= "" then
						local last = N.prompts_.popups[line]
						N.prompts_.popups[line] = os.clock()
						table.insert(N.prompts_.recent, 1, { name = "PopUp", texts = { line }, at = os.clock() })
						N.prompts_.recent[13] = nil
						if not last or os.clock() - last > 60 then
							log(("POPUP: %s"):format(line))
							if N.onPopup then
								pcall(N.onPopup, line)
							end
						end
					end
				end))
			end
		end
		N.loop("screen", 0.5, function()
			if LOBBY or not Config.N99Auto then
				return
			end
			local gui = localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild("Interface")
			if not gui then
				return
			end
			for _, frame in ipairs(gui:GetChildren()) do
				if frame:IsA("GuiObject") then
					local visible = frame.Visible and frame.AbsoluteSize.X > 4
					if visible and not shown[frame] then
						shown[frame] = true
						local texts = textsOf(frame)
						if #texts > 0 then
							local key = frame.Name .. "|" .. texts[1]
							if os.clock() - (N.prompts_.seen[key] or 0) > 120 then
								N.prompts_.seen[key] = os.clock()
								table.insert(N.prompts_.recent, 1, { name = frame.Name, texts = texts, at = os.clock() })
								N.prompts_.recent[13] = nil
								log(("SCREEN %s: %s"):format(frame.Name, table.concat(texts, " | ")))
							end
						end
					elseif not visible and shown[frame] then
						shown[frame] = nil
					end
				end
			end
		end)
	end
	-- ── lightning: in a thunderstorm the server announces every bolt before it lands
	-- (CreateLightning: where, seconds until it strikes, whether a lightning rod takes it).
	-- Seen live: 30 off a hovering character with nothing near, in a thunderstorm. A bolt
	-- aimed close by is side-stepped and the character goes back to what it was doing. ──
	N.lightning = { seen = 0, dodged = 0, hit = 0 }
	do
		local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
		local signal = events and events:FindFirstChild("CreateLightning")
		if signal and signal:IsA("RemoteEvent") then
			table.insert(N.connections, signal.OnClientEvent:Connect(function(where, delay, toRod)
				if typeof(where) ~= "Vector3" or LOBBY then
					return
				end
				N.lightning.seen += 1
				local mine = N.root()
				if not mine or toRod or not Config.N99Auto or Config.N99Lightning == false then
					return
				end
				local flatGap = (Vector3.new(where.X, 0, where.Z) - Vector3.new(mine.Position.X, 0, mine.Position.Z)).Magnitude
				if flatGap > 30 then
					return
				end
				local wait_ = math.clamp(tonumber(delay) or 2, 0, 8)
				local from, wasHovering = mine.Position, N.hovering()
				local away = Vector3.new(mine.Position.X - where.X, 0, mine.Position.Z - where.Z)
				away = away.Magnitude > 1 and away.Unit or Vector3.new(1, 0, 0)
				local health = World.health
				N.lightning.dodged += 1
				N.hover(from + away * 55 + Vector3.new(0, wasHovering and 0 or 4, 0))
				-- Whatever job is running may carry the character straight back under the bolt
				-- (seen: stepped aside, the scrap run walked back in, hit for 21). The spot is
				-- watched until the bolt has landed and left again each time.
				local landed = os.clock() + wait_ + 1.6
				local again = 0
				-- Several bolts can be called at once (two were, 13 and 19 studs off: stepping
				-- away from one walked into the other, hit for 27). Every bolt still in the air
				-- is kept on one list and the character is kept clear of all of them.
				N.lightning.active = N.lightning.active or {}
				local entry = { at = Vector3.new(where.X, 0, where.Z), till = landed }
				table.insert(N.lightning.active, entry)
				local function nearestBolt(point)
					local best = math.huge
					for index = #N.lightning.active, 1, -1 do
						local bolt = N.lightning.active[index]
						if os.clock() > bolt.till then
							table.remove(N.lightning.active, index)
						else
							best = math.min(best, (bolt.at - Vector3.new(point.X, 0, point.Z)).Magnitude)
						end
					end
					return best
				end
				while os.clock() < landed do
					local now_ = N.root()
					if now_ and nearestBolt(now_.Position) < 34 then
						again += 1
						local spot, spotGap
						for step = 0, 11 do
							local angle = step * math.pi / 6
							for _, reach in ipairs({ 60, 95 }) do
								local try = now_.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * reach
								local gap_ = nearestBolt(try)
								if not spotGap or gap_ > spotGap then
									spot, spotGap = try, gap_
								end
							end
						end
						if spot then
							N.hover(spot)
						end
					end
					task.wait(0.12)
				end
				if again > 0 then
					N.lightning.again = (N.lightning.again or 0) + again
				end
				N.refresh()
				local hurt = World.health < health - 3
				if hurt then
					N.lightning.hit += 1
				end
				log(("LIGHTNING: a bolt was called %d studs from me (%.1fs warning): stepped 55 studs aside; health %d -> %d%s"):format(flatGap, wait_, health, World.health, hurt and " (STILL HIT)" or ""))
				-- back to the job, unless something else has moved the character since
				local now = N.root()
				if now and N.alive_() and os.clock() - (N.danger or 0) > 6 and (now.Position - (from + away * 55)).Magnitude < 12 then
					if wasHovering then
						N.hover(from)
					else
						N.land()
					end
				end
			end))
		end
	end
	-- ── flowers, bees and the fairy ──
	-- Verified live: RequestPickFlower:InvokeServer(flower) pays one flower from about 30
	-- studs (not from 65). Flowers are planted in the four beehives (RequestPlantBeehiveFlower),
	-- which then make honey every minute; honey buys from the Beekeeper
	-- (RequestBuyFromBeekeeper) and flowers buy the Fairy's seed boxes (BuyBox).
	local beesAfter = 0
	N.bees = { picked = 0, planted = 0, bought = {}, note = "", far = {} }
	local function flowersHeld()
		return tonumber(localPlayer:GetAttribute("Flowers")) or 0
	end
	local function pickFlowers(want)
		local fire = N.firePosition()
		local list = {}
		for _, flower in ipairs(CollectionService:GetTagged("Flower")) do
			if flower:IsDescendantOf(workspace) and not flower:GetAttribute("QueuedToTake") then
				list[#list + 1] = flower
			end
		end
		if #list == 0 then
			return 0
		end
		-- The thickest patches first: each stop then takes a handful at once instead of one
		-- (measured before this: 21 flowers from 16 stops).
		local at, crowd = {}, {}
		for index, flower in ipairs(list) do
			at[index] = flower:GetPivot().Position
		end
		for index = 1, #list do
			local count = 0
			for other = 1, #list do
				if (at[index] - at[other]).Magnitude < 24 then
					count += 1
				end
			end
			crowd[list[index]] = count - N.gap(at[index], fire) / 400
		end
		table.sort(list, function(a, b)
			return crowd[a] > crowd[b]
		end)
		local before, started, stops = flowersHeld(), os.clock(), 0
		N.fighting = true
		local index = 1
		while index <= #list and flowersHeld() - before < want and os.clock() - started < 50 and stops < 16 do
			local first = list[index]
			index += 1
			if first.Parent then
				local spot = first:GetPivot().Position
				local unsafe = false
				for _, foe in ipairs(N.enemies(140, spot)) do
					if foe.monster or foe.distance < 45 then
						unsafe = true
						break
					end
				end
				if not unsafe then
					if N.campAlarm or os.clock() - (N.danger or 0) < 5 or not N.alive_() or World.health < World.maxHealth * 0.7 then
						break
					end
					stops += 1
					N.hover(spot + Vector3.new(0, 12, 0))
					task.wait(0.3)
					-- Every flower in reach is asked for in the same moment.
					local running = 0
					for _, flower in ipairs(list) do
						if flower.Parent and N.gap(flower:GetPivot().Position, spot) < 26 then
							running += 1
							task.spawn(function()
								local ok, result = pcall(N.ask, "RequestPickFlower", flower)
								if ok and type(result) == "table" and result.Success then
									pcall(function()
										flower:Destroy()
									end)
								end
								running -= 1
							end)
						end
					end
					local waited = os.clock()
					while running > 0 and os.clock() - waited < 1.5 do
						task.wait(0.03)
					end
				end
			end
		end
		N.fighting = false
		local got = flowersHeld() - before
		N.bees.picked += got
		return got, stops
	end
	local function bees()
		if Config.N99Bees == false or os.clock() < beesAfter or N.campAlarm or World.state == "Night" or World.health < World.maxHealth * 0.8 then
			return false
		end
		beesAfter = os.clock() + 45
		-- extras wait for the beds and the kids, like taming
		if not (N.multiplier and (N.multiplier.nowBeds or 0) >= 4 and ((N.multiplier.nowKids or 0) >= 4 or Config.N99Kids == false)) then
			beesAfter = os.clock() + 90
			return false
		end
		local map = workspace:FindFirstChild("Map")
		local marks = map and map:FindFirstChild("Landmarks")
		local shops = game:GetService("ReplicatedStorage"):FindFirstChild("Shops")
		local honey = tonumber(workspace:GetAttribute("TotalHoney")) or 0
		-- 1. spend honey: a weapon I do not carry, then ammunition for a gun I do carry
		local keeper = shops and shops:FindFirstChild("Beekeeper")
		local house = marks and marks:FindFirstChild("Beekeepers House")
		if keeper and house then
			local owned, guns, jars = {}, {}, 0
			for _, tool in ipairs(N.inventory()) do
				owned[tool.Name] = true
				if tool.Name == "Jar o' Honey" then
					jars += 1
				end
				if N.isGun and N.isGun(tool) then
					guns[tool.Name] = true
				end
			end
			-- what already lies unused: 196 Revolver Ammo and 194 Rifle Ammo were on the ground
			-- at Day 1300 while more was bought every restock
			local lying = {}
			for _, item in ipairs(N.items()) do
				if item.Name:find("Ammo", 1, true) or item.Name == "Honey Beenade" then
					lying[item.Name] = (lying[item.Name] or 0) + 1
				end
			end
			local pick, pickWorth
			for _, entry in ipairs(keeper:GetChildren()) do
				local name, price, stock = tostring(entry:GetAttribute("Name")), tonumber(entry:GetAttribute("Price")) or 1e9, tonumber(entry:GetAttribute("Stock")) or 0
				if (lying[name] or 0) >= 12 then
					stock = 0
				end
				local worth
				-- honey is kept for the next pollination first; only the tablet outranks it
				local poll_ = shops:FindFirstChild("Pollination")
				local hold = (poll_ and not poll_:GetAttribute("PollinationComplete") and name ~= "Bee Box Recipe Tablet") and (tonumber(poll_:GetAttribute("HoneyRequired3")) or 0) or 0
				if stock > 0 and price + hold <= honey and (N.bees.far[entry] or 0) < 2 then
					if name == "Bee Box Recipe Tablet" and not N.bees.tablet then
						-- its badge pays diamonds for good
						worth = 300
					elseif name == "Bee Stinger Spear" and not owned[name] then
						worth = 100
					elseif name:find("Ammo", 1, true) and guns[(name:gsub(" Ammo", ""))] then
						worth = 60
					elseif name == "Honey Beenade" and (owned["Bee Stinger Spear"] or honey >= price + 100) then
						worth = 20
					elseif name == "Jar o' Honey" and honey >= price + 100 and jars < 3 then
						worth = 10
					end
				end
				if worth and (not pickWorth or worth > pickWorth) then
					pick, pickWorth = entry, worth
				end
			end
			if pick then
				local name, stock = tostring(pick:GetAttribute("Name")), tonumber(pick:GetAttribute("Stock")) or 0
				say("Shopping", ("%s from the Beekeeper"):format(name))
				local tried = N.bees.far[pick] or 0
				N.bees.far[pick] = tried + 1
				if tried >= 1 then
					-- from afar did nothing: stand by the shop for it
					N.hover(house:GetPivot().Position + Vector3.new(0, 14, 0))
					task.wait(0.6)
				end
				N.send("RequestBuyFromBeekeeper", pick)
				task.wait(1.5)
				local left = tonumber(pick:GetAttribute("Stock")) or 0
				local now = tonumber(workspace:GetAttribute("TotalHoney")) or 0
				local ok = left < stock or now < honey
				if ok then
					N.bees.far[pick] = 0
					N.bees.bought[#N.bees.bought + 1] = name
					if name == "Bee Box Recipe Tablet" then
						N.bees.tablet = true
					end
				end
				log(("BEES: bought %s from the Beekeeper %s: %s; honey %d -> %d, stock %d -> %d"):format(name, tried >= 1 and "standing at the shop" or "from afar", ok and "done" or "nothing happened", honey, now, stock, left))
				if tried >= 1 then
					N.land()
				end
				return true
			end
		end
		-- 1b. the Giant Beehive: pollinating spends all honey and empties the hives, but
		-- lifts what every hive makes and spawns more hives and flowers; ten of them are a
		-- badge that pays diamonds. Done when the honey is at the strongest step it can
		-- reach (or the hives are full), and not while the tablet is within reach.
		do
			local poll = shops and shops:FindFirstChild("Pollination")
			local first, third = poll and tonumber(poll:GetAttribute("HoneyRequired1")), poll and tonumber(poll:GetAttribute("HoneyRequired3"))
			local cap = tonumber(workspace:GetAttribute("TotalMaxHoney")) or 0
			local savingForTablet = not N.bees.tablet and cap >= 360
			if poll and first and not poll:GetAttribute("PollinationComplete") and not workspace:GetAttribute("Pollinating") and honey >= first and (honey >= (third or 1e9) or honey >= cap * 0.9) and not savingForTablet and os.clock() > (N.bees.pollAfter or 0) then
				N.bees.pollAfter = os.clock() + 120
				local giant = marks and marks:FindFirstChild("Giant Beehive")
				say("Pollinating", ("the Giant Beehive with %d honey"):format(honey))
				N.send("RequestPollinateServer")
				task.wait(2)
				local now = tonumber(workspace:GetAttribute("TotalHoney")) or 0
				if now >= honey - 1 and giant and #N.enemies(50, giant:GetPivot().Position) == 0 then
					-- nothing from afar: once more from beside it
					N.fighting = true
					N.hover(giant:GetPivot().Position + Vector3.new(0, 8, 0))
					task.wait(0.7)
					N.send("RequestPollinateServer")
					task.wait(2)
					N.fighting = false
					N.land()
					now = tonumber(workspace:GetAttribute("TotalHoney")) or 0
				end
				local ok = now < honey - 1
				if ok then
					N.bees.pollinated = (N.bees.pollinated or 0) + 1
				end
				log(("BEES: pollinated the Giant Beehive with %d honey (steps %s/%s/%s): %s; honey now %d, %s a minute, next steps %s/%s/%s"):format(honey, tostring(first), tostring(poll:GetAttribute("HoneyRequired2")), tostring(third), ok and "done" or "nothing happened", now, tostring(workspace:GetAttribute("TotalHoneyPerMinute")), tostring(poll:GetAttribute("HoneyRequired1")), tostring(poll:GetAttribute("HoneyRequired2")), tostring(poll:GetAttribute("HoneyRequired3"))))
				return true
			end
		end
		-- 2. hives that can still take flowers (three levels: 1, 15 and 40 flowers)
		local hives = {}
		for _, mark in ipairs(marks and marks:GetChildren() or {}) do
			local hive = mark:FindFirstChild("Beehive")
			if hive and hive:GetAttribute("Interaction") == "Beehive" and (tonumber(hive:GetAttribute("NumberFlowers")) or 0) < 40 then
				hives[#hives + 1] = hive
			end
		end
		-- Bee boxes at the camp take flowers the same way (Interaction=BeeBox, "Plant Flower")
		-- and give honeycomb every two days.
		for _, box in ipairs(CollectionService:GetTagged("BeeBox")) do
			if box:IsDescendantOf(workspace) and (tonumber(box:GetAttribute("NumberFlowers")) or 0) < 40 then
				hives[#hives + 1] = box
			end
		end
		table.sort(hives, function(a, b)
			local x, y = (tonumber(a:GetAttribute("NumberFlowers")) or 0) + (a:HasTag("BeeBox") and 1000 or 0), (tonumber(b:GetAttribute("NumberFlowers")) or 0) + (b:HasTag("BeeBox") and 1000 or 0)
			return x > y
		end)
		-- 3. the fairy's boxes: anything not bought yet
		local fairy = shops and shops:FindFirstChild("Fairy")
		local box
		for _, entry in ipairs(fairy and fairy:GetChildren() or {}) do
			if not entry:GetAttribute("Purchased") and not N.bees.far[entry] then
				if not box or entry.Name == "Brightwood Trees" or (entry.Name == "Strawberries" and box.Name ~= "Brightwood Trees") then
					box = entry
				end
			end
		end
		local held = flowersHeld()
		-- a hive takes 40 flowers to fill and a pollination empties all of them, so flowers
		-- are gathered a hive-load at a time
		local wantFor = #hives > 0 and 40 or (box and (tonumber(box:GetAttribute("Price")) or 20) or 0)
		if wantFor == 0 then
			N.bees.note = "hives full and nothing to buy"
			beesAfter = os.clock() + 300
			return false
		end
		-- The fairy's boxes are bought once and kept, so they come before the hives (eleven
		-- hives at forty flowers each meant her shelf was never reached: 45 flowers in hand
		-- and two boxes unbought at Day 473).
		local boxFirst = box and held >= (tonumber(box:GetAttribute("Price")) or 20)
		if not boxFirst and held < math.min(wantFor, 15) then
			say("Picking flowers", ("for %s"):format(#hives > 0 and "the beehives" or ("the fairy's " .. box.Name)))
			local got, stops = pickFlowers(wantFor - held + 4)
			N.land()
			log(("BEES: picked %d flowers at %d stops; holding %d"):format(got, stops or 0, flowersHeld()))
			if got == 0 then
				beesAfter = os.clock() + 180
			end
			return true
		end
		if #hives > 0 and not boxFirst then
			local hive = hives[1]
			local before, had = flowersHeld(), tonumber(hive:GetAttribute("NumberFlowers")) or 0
			say("Planting flowers", ("in a beehive (%d in it)"):format(had))
			-- planting only counts from beside the hive (its prompt reaches 10 studs; from
			-- afar the server says nothing), so it always goes there
			local tried = 1
			local pack = {}
			for _, foe in ipairs(N.enemies(40, hive:GetPivot().Position)) do
				if foe.monster then
					beesAfter = os.clock() + 30
					return false
				end
				if winnable(foe) then
					pack[#pack + 1] = foe
				end
			end
			if #pack > 0 then
				-- Seen live: something stood by the empty hive for seven minutes and every
				-- visit was called off. Whatever it is gets killed first.
				log(("BEES: %d hostile by the hive (%s): clearing them first"):format(#pack, pack[1].model.Name))
				fight(pack)
				beesAfter = os.clock() + 2
				return true
			end
			do
				N.fighting = true
				N.hover(hive:GetPivot().Position + Vector3.new(0, 5, 0))
				task.wait(0.6)
			end
			local planted, reason = 0, nil
			-- Forty fills a hive; more is thrown away (one was taken from 37 to 77).
			for _ = 1, math.max(40 - had, 1) do
				local result = N.ask("RequestPlantBeehiveFlower", hive)
				if not (type(result) == "table" and result.Success) then
					reason = type(result) == "table" and tostring(result.Reason) or tostring(result)
					break
				end
				planted += 1
				if N.campAlarm or os.clock() - (N.danger or 0) < 5 then
					break
				end
				task.wait(0.2)
			end
			if tried >= 1 then
				N.fighting = false
				N.land()
			end
			N.bees.far[hive] = planted > 0 and (tried >= 1 and 1 or 0) or tried + 1
			N.bees.planted += planted
			log(("BEES: planted %d flowers %s (stopped: %s); hive %d -> %s flowers, level %s, %s honey a minute; holding %d -> %d"):format(planted, tried >= 1 and "standing at the hive" or "from afar", tostring(reason), had, tostring(hive:GetAttribute("NumberFlowers")), tostring(hive:GetAttribute("Level")), tostring(hive:GetAttribute("HoneyPerMinute")), before, flowersHeld()))
			return true
		end
		if box and held >= (tonumber(box:GetAttribute("Price")) or 20) then
			say("Shopping", ("the fairy's %s"):format(box.Name))
			local result = N.ask("BuyBox", box)
			local ok = type(result) == "table" and result.Success
			if not ok then
				local house_ = marks and marks:FindFirstChild("Fairy House")
				if house_ then
					N.hover(house_:GetPivot().Position + Vector3.new(0, 12, 0))
					task.wait(0.6)
					result = N.ask("BuyBox", box)
					ok = type(result) == "table" and result.Success
					N.land()
				end
			end
			N.bees.far[box] = true
			if ok then
				N.bees.bought[#N.bees.bought + 1] = box.Name
			end
			log(("BEES: the fairy's %s for %s flowers: %s; holding %d -> %d"):format(box.Name, tostring(box:GetAttribute("Price")), ok and "bought" or ("refused " .. tostring(type(result) == "table" and (result.Reason or result.Error) or result)), held, flowersHeld()))
			return true
		end
		return false
	end
	-- ── the jungle's fight pits: a stone button starts five waves (jungle cultists and
	-- boars), and the last one leaves a jungle chest. Fought from the air like the stronghold.
	-- From the game's own code: RequestStartJungleArena:FireServer(the pit landmark). ──
	local pitAfter, pitDone = 0, {}
	N.pit = { cleared = 0, note = "" }
	do
		local events = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
		local ended = events and events:FindFirstChild("JungleArenaEnded")
		if ended and ended:IsA("RemoteEvent") then
			table.insert(N.connections, ended.OnClientEvent:Connect(function()
				N.pit.ended = os.clock()
			end))
		end
	end
	-- ── the Cultist King: four Cultist Gems on the palace's podiums call him out
	-- (RequestAddCultistPalaceGem:InvokeServer(gem, podium), from the game's own code); he
	-- drops the antler the Infernal Helmet is forged from. NOT YET SEEN LIVE (no palace on
	-- the maps played since this was written), so it is cautious: by day, at full health,
	-- with gems to spare, fought from the air, and left the moment health drops a third. ──
	local kingAfter = 0
	N.king = { tries = 0, note = "" }
	local function cultistKing()
		if Config.N99King == false or os.clock() < kingAfter or N.campAlarm then
			return false
		end
		kingAfter = os.clock() + 60
		local map = workspace:FindFirstChild("Map")
		local marks = map and map:FindFirstChild("Landmarks")
		local palace = marks and marks:FindFirstChild("Kings Palace")
		local podiums = palace and palace:FindFirstChild("Functional") and palace.Functional:FindFirstChild("Podiums")
		if not podiums then
			N.kingWants = false
			return false
		end
		local empty = {}
		for _, podium in ipairs(podiums:GetChildren()) do
			if not podium:GetAttribute("GemAdded") then
				empty[#empty + 1] = podium
			end
		end
		local centre = palace:GetPivot().Position
		local king
		local folder = workspace:FindFirstChild("Characters")
		for _, model in ipairs(folder and folder:GetChildren() or {}) do
			local hum = model:FindFirstChildOfClass("Humanoid")
			if model.Name:find("King", 1, true) and hum and hum.Health > 0 and N.pivot(model) and N.gap(N.pivot(model), centre) < 400 then
				king = model
			end
		end
		N.kingWants = #empty > 0 and not king and N.king.tries < 2
		if N.kingWants and (World.gems or 0) >= 6 then
			N.holdGems = true
		end
		local ready = World.state == "Day" and World.left > 120 and World.health >= World.maxHealth * 0.9 and N.multiplier and (N.multiplier.nowBeds or 0) >= 4 and ((N.multiplier.nowKids or 0) >= 4 or Config.N99Kids == false)
		if not ready then
			return false
		end
		for _, foe in ipairs(N.enemies(220, centre)) do
			if foe.monster then
				return false
			end
		end
		local storage = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
		if not king and #empty > 0 then
			-- (6, the same number that starts the holding of loose gems: at 8 the two rules
			-- locked each other, the bank sitting at 6 for ever with the gems held loose)
			if (World.gems or 0) < 6 or N.king.tries >= 2 then
				return false
			end
			-- A run being played for a 99-day badge does not risk the King before that day.
			if (Config.N99KingAfterDay or 0) > (World.day or 0) then
				N.king.note = ("waiting for day %d"):format(Config.N99KingAfterDay)
				return false
			end
			local gems = {}
			for _, item in ipairs(N.items()) do
				if item.Name == "Cultist Gem" and not item:GetAttribute("Locked") and item:GetAttribute("Interaction") == "Item" then
					gems[#gems + 1] = item
				end
			end
			if #gems < #empty then
				N.king.note = ("%d loose Cultist Gems of the %d the podiums need"):format(#gems, #empty)
				return false
			end
			N.king.tries += 1
			say("Cultist King", ("setting %d gems on the palace podiums"):format(#empty))
			N.hover(centre + Vector3.new(0, 60, 0))
			task.wait(1)
			local placed = 0
			for index, podium in ipairs(empty) do
				local gem = gems[index]
				local home = gem.Parent
				pcall(function()
					gem.Parent = storage
				end)
				local result = N.ask("RequestAddCultistPalaceGem", gem, podium)
				if type(result) == "table" and result.Success then
					placed += 1
				else
					pcall(function()
						if gem.Parent ~= home then
							gem.Parent = home
						end
					end)
				end
				task.wait(0.4)
			end
			log(("CULTIST KING: %d of %d gems set on the podiums"):format(placed, #empty))
			task.wait(3)
			for _, model in ipairs(folder and folder:GetChildren() or {}) do
				local hum = model:FindFirstChildOfClass("Humanoid")
				if model.Name:find("King", 1, true) and hum and hum.Health > 0 then
					king = model
				end
			end
			if not king then
				kingAfter = os.clock() + 20
				return true
			end
		end
		if not king then
			return false
		end
		local hum = king:FindFirstChildOfClass("Humanoid")
		local started, health, start = os.clock(), World.health, hum.Health
		local why = "time"
		local tool
		N.fighting = true
		say("Cultist King", ("fighting him, %d health"):format(hum.Health))
		while N.alive_() and Config.N99Auto and os.clock() - started < 240 do
			N.refresh()
			if not king.Parent or hum.Health <= 0 then
				why = "he is dead"
				break
			elseif N.campAlarm then
				why = "the camp was attacked"
				break
			elseif os.clock() - (N.danger or 0) < 5 then
				why = "the lifeguard pulled it out"
				break
			elseif World.health < World.maxHealth * 0.65 then
				why = ("health %d"):format(World.health)
				N.hover(N.firePosition() + Vector3.new(0, 70, 0))
				N.bailed = os.clock()
				break
			end
			local at = N.pivot(king)
			if not at then
				why = "lost sight of him"
				break
			end
			N.hover(at + Vector3.new(math.random(-12, 12), 58 + math.random(-3, 6), math.random(-12, 12)))
			local best = N.bestWeapon({ hum.Health })
			if best and best ~= tool then
				tool = best
				Act.equip(tool, true)
			end
			if not tool then
				why = "no weapon"
				break
			end
			-- his guards die with the same swings
			Act.swing(king, tool)
			for _, foe in ipairs(N.enemies(45, at)) do
				if not foe.monster and foe.model ~= king then
					Act.swing(foe.model, tool)
				end
			end
			say("Cultist King", ("%d of %d health left"):format(hum.Health, start))
			task.wait(math.max(N.swingEvery(tool), 0.2))
		end
		N.fighting = false
		N.refresh()
		local dead = not king.Parent or hum.Health <= 0
		N.king.note = why
		log(("CULTIST KING: %s after %.0fs (%s); his health %d -> %d; mine %d -> %d"):format(dead and "KILLED" or "left", os.clock() - started, why, start, dead and 0 or hum.Health, health, World.health))
		N.hover(N.firePosition() + Vector3.new(16, 30, 0))
		task.wait(0.4)
		N.land()
		kingAfter = os.clock() + (dead and 30 or 240)
		return true
	end
	local function junglePit()
		if Config.N99Jungle == false or os.clock() < pitAfter or N.campAlarm or World.state == "Night" or World.left < 70 or World.health < World.maxHealth * 0.95 then
			return false
		end
		pitAfter = os.clock() + 60
		local map = workspace:FindFirstChild("Map")
		local marks = map and map:FindFirstChild("Landmarks")
		for _, pit in ipairs(marks and marks:GetChildren() or {}) do
			local works = pit.Name == "Jungle Fight Pit" and pit:FindFirstChild("Functional")
			local button = works and works:FindFirstChild("Button")
			-- The pit can be fought again once its cooldown is over (Functional.ArenaCooldown,
			-- OpenTime); pressing the button during it does nothing but end at once.
			local resting = works and (works:GetAttribute("ArenaCooldown") or workspace:GetServerTimeNow() < (tonumber(works:GetAttribute("OpenTime")) or 0))
			if button and not resting and os.clock() > (pitDone[pit] or 0) then
				local centre = pit:GetPivot().Position
				local unsafe = false
				for _, foe in ipairs(N.enemies(220, centre)) do
					unsafe = unsafe or foe.monster
				end
				if not unsafe then
					pitDone[pit] = os.clock() + 240
					local started, health = os.clock(), World.health
					local spot = button:IsA("Model") and button:GetPivot().Position or button.Position
					say("Fight pit", "pressing the stone button")
					N.fighting = true
					N.hover(spot + Vector3.new(0, 6, 0))
					task.wait(0.8)
					-- The fight only counts from INSIDE the pit: the game shows "You have N seconds
					-- to return to the fight pits" and ends the arena otherwise. Its own test is
					-- within 58 studs of Functional.InZonePart sideways and 26 up or down (the pit
					-- is sunk far below the landmark's own position, so hovering over the landmark
					-- was outside it). It stays 20 above the zone's middle and hits from there:
					-- swings count from 80 studs.
					local zone = works:FindFirstChild("InZonePart") or works:WaitForChild("InZonePart", 3)
					local middle = zone and zone.Position or spot
					local post = middle + Vector3.new(0, 24, 0)
					N.pit.ended = nil
					N.send("RequestStartJungleArena", pit)
					task.wait(0.4)
					N.hover(post)
					local quiet, kills, why = os.clock(), 0, "time"
					local warned, healed = 0, 0
					local started_ = os.clock()
					local seenFoes = {}
					local tool
					while N.alive_() and Config.N99Auto and os.clock() - started < 420 do
						N.refresh()
						if N.campAlarm then
							why = "the camp was attacked"
							break
						elseif os.clock() - (N.danger or 0) < 5 then
							why = "the lifeguard pulled it out"
							break
						elseif N.pit.ended or (N.prompts_.popups["fight pits complete!"] or 0) > started_ then
							why = N.pit.ended and "the game said the arena ended" or "the screen said: fight pits complete!"
							N.pit.ended = N.pit.ended or os.clock()
							break
						end
						-- Seen live: boars and jungle cultists reach 20 studs up and took 50 health in
						-- eight seconds. The pit cannot be left without losing it, so wounds are
						-- patched on the spot; only with nothing left to patch with does it leave.
						if World.health < World.maxHealth * 0.62 then
							local patch
							for _, tool in ipairs(N.inventory()) do
								if tool.Name == "Bandage" or tool.Name == "MedKit" or tool:GetAttribute("RestoreHealth") then
									if not patch or tool.Name == "Bandage" then
										patch = tool
									end
								end
							end
							if patch then
								local before_ = World.health
								N.ask("RequestConsumeItem", patch)
								task.wait(0.2)
								N.refresh()
								healed += 1
								log(("JUNGLE PIT: used %s in the pit, health %d -> %d"):format(patch.Name, before_, World.health))
							elseif World.health < World.maxHealth * 0.4 then
								why = ("health %d and nothing to heal with"):format(World.health)
								N.hover(N.firePosition() + Vector3.new(0, 70, 0))
								N.bailed = os.clock()
								break
							end
						end
						-- what the screen says: the return-to-the-pit countdown must never be showing
						local gui = localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild("Interface")
						local warning = gui and gui:FindFirstChild("ArenaPopUpMessage")
						if warning and warning.Visible then
							warned += 1
							N.hover(post)
						end
						local mine = N.root()
						if mine and (mine.Position - post).Magnitude > 10 then
							N.hover(post)
						end
						local pack, healths = {}, {}
						for _, foe in ipairs(N.enemies(78, middle)) do
							if not foe.monster then
								pack[#pack + 1] = foe
								healths[#healths + 1] = foe.health
							end
						end
						for _, foe in ipairs(pack) do
							seenFoes[foe.model] = true
						end
						if #pack > 0 then
							quiet = os.clock()
							say("Fight pit", ("%d in the arena"):format(#pack))
							local best = N.bestWeapon(healths)
							if best and best ~= tool then
								tool = best
								Act.equip(tool, true)
							end
							if tool then
								for _, foe in ipairs(pack) do
									local hum = foe.model:FindFirstChildOfClass("Humanoid")
									local before_ = hum and hum.Health or 0
									Act.swing(foe.model, tool, function(ok)
										if ok and hum and (hum.Health <= 0 or not foe.model.Parent) and before_ > 0 then
											kills += 1
										end
									end)
								end
								task.wait(math.max(N.swingEvery(tool), 0.2))
							else
								task.wait(0.3)
							end
						else
							task.wait(0.4)
							if os.clock() - quiet > 45 then
								why = "nothing came for 45 seconds"
								break
							end
						end
					end
					N.fighting = false
					N.refresh()
					kills = 0
					for model in pairs(seenFoes) do
						local hum_ = model:FindFirstChildOfClass("Humanoid")
						if not model.Parent or (hum_ and hum_.Health <= 0) then
							kills += 1
						end
					end
					local done = N.pit.ended ~= nil and kills > 0
					if done then
						N.pit.cleared += 1
					end
					N.pit.note = why
					log(("JUNGLE PIT: %s after %.0fs (%s); about %d kills seen; the return-to-the-pit warning showed %d times; health %d -> %d"):format(done and "CLEARED" or "left", os.clock() - started, why, kills, warned, health, World.health))
					N.hover(N.firePosition() + Vector3.new(16, 30, 0))
					task.wait(0.4)
					N.land()
					pitAfter = os.clock() + (done and 20 or 300)
					return true
				end
			end
		end
		return false
	end
	---Every food the animal asks for, enough for every step, is lying about.
	local function tameFoodReady(animal)
		local steps = tonumber(animal:GetAttribute("RequiredTamingSteps")) or 3
		for slot = 1, 3 do
			local kind = animal:GetAttribute("Food" .. slot .. "Type")
			if kind then
				local have = 0
				for _, item in ipairs(N.items()) do
					if (item.Name == kind or item.Name == "Cooked " .. kind) and not item:GetAttribute("Locked") then
						have += 1
						if have >= steps then
							break
						end
					end
				end
				if have < steps then
					return false
				end
			end
		end
		return true
	end
	local function taming()
		if Config.N99Tame == false or os.clock() < tameAfter or N.campAlarm or World.state == "Night" or World.health < World.maxHealth * 0.8 then
			return false
		end
		-- An extra, not an essential: only once the four beds and four kids are done (they
		-- are what make every night count for more), so it never takes time or coins from them.
		if not (N.multiplier and (N.multiplier.nowBeds or 0) >= 4 and ((N.multiplier.nowKids or 0) >= 4 or Config.N99Kids == false)) then
			tameAfter = os.clock() + 60
			return false
		end
		tameAfter = os.clock() + 25
		local flute
		for _, tool in ipairs(N.inventory()) do
			if tool:GetAttribute("ToolName") == "Taming Flute" then
				flute = tool
			end
		end
		if not flute then
			-- one of mine lying about (an upgrade leaves the new one by the smith's bench):
			-- that one is fetched, another is not bought
			for _, item in ipairs(N.items()) do
				if item:GetAttribute("ToolName") == "Taming Flute" then
					N.wantBack[item] = true
					return false
				end
			end
			local coins = tonumber(localPlayer:GetAttribute("Coins")) or 0
			if coins >= 20 and not N.tame.asked then
				N.tame.asked = true
				say("Shopping", "an Old Taming Flute from the Tool Smith")
				N.send("RequestPurchaseTool", "Old Taming Flute")
				task.wait(2)
				local got = false
				for _, tool in ipairs(N.inventory()) do
					got = got or tool:GetAttribute("ToolName") == "Taming Flute"
				end
				log(("TAME: bought an Old Taming Flute: %s; coins %d -> %s"):format(got and "received" or "NOT received", coins, tostring(localPlayer:GetAttribute("Coins"))))
				return true
			end
			return false
		end
		local pets, most = tonumber(localPlayer:GetAttribute("CurrentPets")) or 0, tonumber(localPlayer:GetAttribute("MaxPets")) or 2
		local offset = tonumber(flute:GetAttribute("TamingDifficultyOffset")) or 0
		local tier = tonumber(flute:GetAttribute("ToolTier")) or 1
		-- Until the flute is the strong one, small animals are tamed for its experience and let
		-- go again; with the strong flute the two toughest it can manage are kept.
		local training = tier < 3
		if pets >= most then
			if training then
				-- every pet of mine in the world, not only the ones this session remembers
				-- (a reload forgot them and taming then stood still at 2/2 for good)
				local folder_ = workspace:FindFirstChild("Characters")
				for _, pet in ipairs(folder_ and folder_:GetChildren() or {}) do
					if pet:GetAttribute("Tamed") and pet:GetAttribute("OwnerId") == localPlayer.UserId then
						N.send("CommandPet", pet, "Release")
						N.tame.released += 1
						log(("TAME: let %s (%s) go again (only tamed for the flute's experience)"):format(pet.Name, tostring(pet:GetAttribute("PetName"))))
					end
				end
				table.clear(N.tame.tamed)
				task.wait(1)
				N.ask("UpdateOwnedPets")
				return true
			end
			-- With the strong flute the pets are for keeps, so the weakest only makes way
			-- when something clearly tougher can be tamed right now (the bunny and kiwi left
			-- over from training were filling two of three places).
			local weakest, weakestHp = nil, math.huge
			local folder_ = workspace:FindFirstChild("Characters")
			for _, pet in ipairs(folder_ and folder_:GetChildren() or {}) do
				local hum = pet:FindFirstChildOfClass("Humanoid")
				if pet:GetAttribute("Tamed") and pet:GetAttribute("OwnerId") == localPlayer.UserId and hum and hum.MaxHealth < weakestHp then
					weakest, weakestHp = pet, hum.MaxHealth
				end
			end
			local better
			for _, animal in ipairs(folder_ and folder_:GetChildren() or {}) do
				local hum = animal:FindFirstChildOfClass("Humanoid")
				local level = math.clamp((tonumber(animal:GetAttribute("TamingDifficulty")) or 99) - offset, 1, 10)
				if animal:GetAttribute("CanBeTamed") and not animal:GetAttribute("Tamed") and hum and hum.Health > 0 and FLUTE_TIME[level] and (tameFails[animal.Name] or 0) < 4 and hum.MaxHealth >= weakestHp * 1.5 and tameFoodReady(animal) then
					better = animal
					break
				end
			end
			if weakest and better then
				N.send("CommandPet", weakest, "Release")
				N.tame.released += 1
				log(("TAME: let %s (%s, %d health) go to make room for a %s"):format(weakest.Name, tostring(weakest:GetAttribute("PetName")), weakestHp, better.Name))
				task.wait(1)
				N.ask("UpdateOwnedPets")
				return true
			end
			tameAfter = os.clock() + 120
			return false
		end
		local folder = workspace:FindFirstChild("Characters")
		local fire = N.firePosition()
		local pick, worth
		for _, animal in ipairs(folder and folder:GetChildren() or {}) do
			local hum = animal:FindFirstChildOfClass("Humanoid")
			local part = animal:FindFirstChild("HumanoidRootPart") or animal.PrimaryPart
			local level = math.clamp((tonumber(animal:GetAttribute("TamingDifficulty")) or 99) - offset, 1, 10)
			if animal:GetAttribute("CanBeTamed") and not animal:GetAttribute("Tamed") and not animal:GetAttribute("TamingInProgress") and hum and hum.Health > 0 and part and FLUTE_TIME[level] and (tameFails[animal] or 0) < 2 and (tameFails[animal.Name] or 0) < 4 then
				-- every food it will ask for has to be lying about already, for every step
				local fed = tameFoodReady(animal)
				-- Taming hangs 13 studs over the animal for many seconds: not next to anything
				-- else that bites (two Mossy Mammoths took 48 health off it over a kiwi).
				if fed then
					for _, foe in ipairs(N.enemies(70, part.Position)) do
						if foe.model ~= animal then
							fed = false
							break
						end
					end
				end
				if fed then
					local steps = tonumber(animal:GetAttribute("RequiredTamingSteps")) or 3
					-- Training picks by measured experience a second; a kind not tried yet is
					-- tried once (fewest steps first) so there is something to compare.
					local known = N.tame.xp[animal.Name]
					local score
					if not training then
						score = hum.MaxHealth * 10 - N.gap(part.Position, fire) / 10
					elseif known then
						score = known.gain / math.max(known.secs, 1) * 1000 - N.gap(part.Position, fire) / 100
					else
						score = 1e6 - steps * 1000 - N.gap(part.Position, fire) / 100
					end
					if not worth or score > worth then
						pick, worth = animal, score
					end
				end
			end
		end
		if not pick then
			N.tame.note = "nothing the flute can tame has its food lying about"
			tameAfter = os.clock() + 90
			return false
		end
		local uid = localPlayer.UserId
		local level = math.clamp((tonumber(pick:GetAttribute("TamingDifficulty")) or 1) - offset, 1, 10)
		local steps = tonumber(pick:GetAttribute("RequiredTamingSteps")) or 3
		local name = pick.Name
		N.tame.tries += 1
		say("Taming", ("%s (%d steps) with the %s"):format(name, steps, flute.Name))
		N.fighting = true
		local health = World.health
		local notes = {}
		local started = os.clock()
		local xpBefore = tonumber(flute:GetAttribute("XP")) or 0
		local function above()
			-- never back to the animal once the lifeguard has pulled it away
			if os.clock() - (N.danger or 0) < 6 then
				return
			end
			local part = pick:FindFirstChild("HumanoidRootPart") or pick.PrimaryPart
			if part then
				N.hover(part.Position + Vector3.new(0, 13, 0))
			end
		end
		above()
		task.wait(0.5)
		Act.equip(flute, true)
		for step = 1, steps + 2 do
			if not (pick.Parent and N.alive_() and Config.N99Auto) or pick:GetAttribute("Tamed") or N.campAlarm or os.clock() - (N.danger or 0) < 5 or World.health < World.maxHealth * 0.6 or os.clock() - started > 70 then
				break
			end
			above()
			N.send("RequestTame_Neutral", pick, flute)
			local played = os.clock()
			while os.clock() - played < FLUTE_TIME[level] + 0.6 and os.clock() - (N.danger or 0) > 6 do
				task.wait(0.1)
			end
			if os.clock() - (N.danger or 0) < 6 then
				break
			end
			above()
			N.send("RequestTame_Hungry", pick, flute)
			local waited = os.clock()
			while os.clock() - waited < 2.5 and pick:GetAttribute("PlayerFeeding") ~= uid do
				task.wait(0.1)
			end
			if pick:GetAttribute("PlayerFeeding") ~= uid then
				notes[#notes + 1] = ("step %d: not hungry after the flute (state %s, progress %s)"):format(step, tostring(pick:GetAttribute("CurrentTamingState")), tostring(pick:GetAttribute("TamingProgress_" .. uid)))
				continue
			end
			local gave = {}
			for slot = 1, 3 do
				local kind = pick:GetAttribute("Food" .. slot .. "Type")
				if kind and pick:GetAttribute("Food" .. slot .. "Done") == nil then
					local food
					for _, item in ipairs(N.items()) do
						if (item.Name == kind or item.Name == "Cooked " .. kind) and not item:GetAttribute("Locked") and item.Parent == workspace:FindFirstChild("Items") then
							food = item
							break
						end
					end
					if food then
						local home = food.Parent
						pcall(function()
							food.Parent = game:GetService("ReplicatedStorage")
						end)
						local result = N.ask("RequestTame_Feed", pick, food, slot)
						local ok = type(result) == "table" and result.Success
						if not ok then
							pcall(function()
								if food.Parent ~= home then
									food.Parent = home
								end
							end)
						end
						gave[#gave + 1] = food.Name .. (ok and " ok" or (" refused " .. tostring(type(result) == "table" and (result.Error or result.Reason) or result)))
					else
						gave[#gave + 1] = kind .. " missing"
					end
				end
			end
			task.wait(0.8)
			notes[#notes + 1] = ("step %d: fed %s -> state %s, progress %s"):format(step, table.concat(gave, ", "), tostring(pick:GetAttribute("CurrentTamingState")), tostring(pick:GetAttribute("TamingProgress_" .. uid)))
		end
		N.send("TamingAttemptEnded")
		task.wait(0.5)
		local tamed = pick.Parent and (pick:GetAttribute("Tamed") or pick:GetAttribute("CurrentTamingState") == "Tamed") and true or false
		do
			-- what this kind is worth to the flute, per second spent (a failure counts as none)
			local gain = math.max((tonumber(flute:GetAttribute("XP")) or 0) - xpBefore, 0)
			local record = N.tame.xp[name] or { gain = 0, secs = 0, n = 0 }
			record.gain, record.secs, record.n = record.gain + gain, record.secs + (os.clock() - started) + 10, record.n + 1
			N.tame.xp[name] = record
			notes[#notes + 1] = ("flute xp +%d"):format(gain)
		end
		if tamed then
			N.tame.tamed[#N.tame.tamed + 1] = pick
			N.ignored[pick] = os.clock() + 1e7
		else
			tameFails[pick] = (tameFails[pick] or 0) + 1
			tameFails[name] = (tameFails[name] or 0) + 1
		end
		N.land()
		N.fighting = false
		N.refresh()
		N.tame.note = ("%s: %s"):format(name, tamed and "tamed" or "not tamed")
		log(("TAME %s with the %s (tier %d, flute xp %s/%s): %s in %.0fs; %s; pets %s/%s; health %d -> %d"):format(name, flute.Name, tier, tostring(flute:GetAttribute("XP")), tostring(flute:GetAttribute("LevelUpXP")), tamed and "TAMED" or "not tamed", os.clock() - started, table.concat(notes, " | "), tostring(localPlayer:GetAttribute("CurrentPets")), tostring(most), health, World.health))
		tameAfter = os.clock() + (tamed and 8 or 60)
		return true
	end
	---The anvil workshop, whatever this map calls it ("ToolWorkshop", or
	---"ToolWorkshopMeteorShower" once the meteor event has replaced it).
	local function findWorkshop()
		local map = workspace:FindFirstChild("Map")
		local marks = map and map:FindFirstChild("Landmarks")
		for _, mark in ipairs(marks and marks:GetChildren() or {}) do
			if mark.Name:sub(1, 12) == "ToolWorkshop" and mark:FindFirstChild("Recipes") then
				return mark
			end
		end
		return marks and marks:FindFirstChild("ToolWorkshop")
	end
	N.oreTried = setmetatable({}, { __mode = "k" })
	local seedTried = {}
	local function remoteJobs()
		if os.clock() < remoteJobsAfter then
			return false
		end
		remoteJobsAfter = os.clock() + 20
		local map = workspace:FindFirstChild("Map")
		local marks = map and map:FindFirstChild("Landmarks")
		local storage = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
		local did = false
		-- Seed boxes (what the fairy sells, and what lies about): opening one plants its
		-- seeds all over the map. Verified live from 2,265 studs:
		-- RequestPlantSeeds:InvokeServer(box) planted Strawberries, Brightwood Trees and
		-- Fireflies; four boxes had been lying unopened since the fairy sold them.
		for _, box in ipairs(CollectionService:GetTagged("SeedBox")) do
			if box:IsDescendantOf(workspace) and box:GetAttribute("SeedType") and box:GetAttribute("Owner") == nil and not seedTried[box] then
				seedTried[box] = true
				local kind, home = tostring(box:GetAttribute("SeedType")), box.Parent
				pcall(function()
					box.Parent = storage
				end)
				local result = N.ask("RequestPlantSeeds", box)
				local ok = type(result) == "table" and result.Success
				if not ok then
					pcall(function()
						box.Parent = home
					end)
				end
				log(("SEEDS: %s box opened from afar: %s"):format(kind, ok and "planted all around the map" or "refused"))
				did = true
			end
		end
		-- The Jungle Temple opens when a Crystal Skull Key (tag JungleKey; one lies in each mini
		-- temple) stands on each of its four podiums. Verified live from 1,000+ studs:
		-- RequestAddJungleTempleGem:InvokeServer(key, podium) -> Success, podium GemAdded.
		if Config.N99Jungle ~= false then
			local temple = marks and marks:FindFirstChild("Jungle Temple")
			local podiums = temple and temple:FindFirstChild("Functional") and temple.Functional:FindFirstChild("Podiums")
			if podiums then
				local keys = {}
				for _, key in ipairs(CollectionService:GetTagged("JungleKey")) do
					if key.Parent == workspace:FindFirstChild("Items") and not key:GetAttribute("Locked") and (N.oreTried[key] or 0) < 3 then
						keys[#keys + 1] = key
					end
				end
				local placed, empty = 0, 0
				for _, podium in ipairs(podiums:GetChildren()) do
					if not podium:GetAttribute("GemAdded") then
						empty += 1
						local key = table.remove(keys)
						if key then
							N.oreTried[key] = (N.oreTried[key] or 0) + 1
							local home = key.Parent
							pcall(function()
								key.Parent = storage
							end)
							local result = N.ask("RequestAddJungleTempleGem", key, podium)
							if type(result) == "table" and result.Success then
								placed += 1
							else
								pcall(function()
									if key.Parent ~= home then
										key.Parent = home
									end
								end)
							end
							task.wait(0.4)
						end
					end
				end
				if placed > 0 then
					log(("JUNGLE TEMPLE: %d skull keys set on the podiums (%d were empty)%s"):format(placed, empty, placed >= empty and " -> the temple is open" or ""))
					did = true
				end
			end
		end
		-- Meteor ore is refined by three requests that answer from anywhere (verified live:
		-- Encased -> Raw -> Scalding Obsidiron Ingot -> Obsidiron Ingot in four seconds):
		-- RequestProgressObsidiron(ore, its state, the lava part or the water part).
		if Config.N99Meteor ~= false then
			local lava, water
			for _, ore in ipairs(CollectionService:GetTagged("Obsidiron")) do
				local state = ore:GetAttribute("OreState")
				if ore.Parent == workspace:FindFirstChild("Items") and state and state ~= "Obsidiron Ingot" and state ~= "Charged Obsidiron" and (N.oreTried[ore] or 0) < 3 then
					N.oreTried[ore] = (N.oreTried[ore] or 0) + 1
					local trail = { state }
					for _ = 1, 3 do
						state = ore:GetAttribute("OreState")
						local extra
						if state == "Raw" then
							if not lava then
								for _, part in ipairs(marks and marks:GetDescendants() or {}) do
									if part:IsA("BasePart") and part:GetAttribute("IsLava") then
										lava = part
										break
									end
								end
							end
							extra = lava
						elseif state == "Scalding Obsidiron Ingot" then
							if not water then
								for _, part in ipairs(CollectionService:GetTagged("Water")) do
									if part:IsA("BasePart") and part:IsDescendantOf(workspace) and not part:GetAttribute("IsLava") then
										water = part
										break
									end
								end
							end
							extra = water
						elseif state ~= "Encased" then
							break
						end
						if state ~= "Encased" and not extra then
							break
						end
						N.ask("RequestProgressObsidiron", ore, state, extra)
						local waited = os.clock()
						while ore.Parent and ore:GetAttribute("OreState") == state and os.clock() - waited < 2.5 do
							task.wait(0.1)
						end
						if not ore.Parent or ore:GetAttribute("OreState") == state then
							break
						end
						trail[#trail + 1] = tostring(ore:GetAttribute("OreState"))
					end
					log(("METEOR: ore refined %s"):format(table.concat(trail, " -> ")))
					did = true
				end
			end
			-- Trim kits from the meteor anvil: one for the body armour, one for a tool.
			for _, kit in ipairs(N.items()) do
				local kind = kit:GetAttribute("GoldTrimKit")
				if kind and not kit:GetAttribute("Locked") and (N.oreTried[kit] or 0) < 3 then
					N.oreTried[kit] = (N.oreTried[kit] or 0) + 1
					local target
					if kind == "Armour" then
						local worn = localPlayer:FindFirstChild("Armour")
						for _, piece in ipairs(worn and worn:GetChildren() or {}) do
							if piece:GetAttribute("ArmourSlot") == "Torso" and piece:GetAttribute("CanTrim") and not piece:GetAttribute("GoldTrimmed") then
								target = piece
							end
						end
					else
						-- the weapon it fights with if that can take a trim, else the axe
						local best = N.bestWeapon and N.bestWeapon({ 100 })
						if best and best:GetAttribute("CanTrim") and not best:GetAttribute("GoldTrimmed") then
							target = best
						else
							local most = -1
							for _, tool in ipairs(N.inventory()) do
								local damage = tonumber(tool:GetAttribute("WeaponDamage")) or 0
								if tool:GetAttribute("CanTrim") and not tool:GetAttribute("GoldTrimmed") and damage > most then
									target, most = tool, damage
								end
							end
						end
						if target then
							Act.equip(target, true)
						end
					end
					if target then
						local before = {}
						for key, value in pairs(target:GetAttributes()) do
							before[key] = value
						end
						local home = kit.Parent
						pcall(function()
							kit.Parent = storage
						end)
						local result = N.ask("RequestUseGoldTrimKit", kit, target)
						local ok = type(result) == "table" and result.Success
						if not ok then
							pcall(function()
								if kit.Parent ~= home then
									kit.Parent = home
								end
							end)
						end
						task.wait(1)
						local changed = {}
						for key, value in pairs(target:GetAttributes()) do
							if before[key] ~= value then
								changed[#changed + 1] = ("%s %s -> %s"):format(key, tostring(before[key]), tostring(value))
							end
						end
						log(("METEOR: %s used on %s: %s; %s"):format(kit.Name, target.Name, ok and "done" or ("refused " .. tostring(type(result) == "table" and (result.Reason or result.Error) or result)), #changed > 0 and table.concat(changed, ", ") or "nothing changed"))
						did = true
					end
				end
			end
		end
		local workshop = findWorkshop()
		if workshop and not workshop:GetAttribute("WorkshopComplete") then
			local built, refused = 0, 0
			for _, item in ipairs(N.items()) do
				if item:GetAttribute("AnvilPiece") or item.Name:find("^Anvil ") then
					local home = item.Parent
					pcall(function()
						item.Parent = storage
					end)
					local result = N.ask("RequestBuildAnvilPiece", workshop, item)
					if type(result) == "table" and result.Success then
						built += 1
					else
						refused += 1
						pcall(function()
							item.Parent = home
						end)
					end
					task.wait(0.4)
				end
			end
			if built + refused > 0 then
				task.wait(1)
				log(("ANVIL: %d pieces built, %d refused -> workshop %s"):format(built, refused, workshop:GetAttribute("WorkshopComplete") and "COMPLETE" or "not complete yet"))
				did = true
			end
		end
		-- The crashed ship by the fire: every alien battery that turns up goes into an empty
		-- socket (verified: two went in from 419 and 700 studs away), and an alien body is shown
		-- to each outdoor face scanner (verified from 1,027 studs: Done=true), which pays a chest.
		local sockets = {}
		for _, part in ipairs(CollectionService:GetTagged("AlienShipRepairPart")) do
			if part:IsDescendantOf(workspace) and not part:GetAttribute("Repaired") then
				sockets[#sockets + 1] = part
			end
		end
		N.shipSockets = #sockets
		if #sockets > 0 then
			local index, fitted = 1, 0
			for _, item in ipairs(N.items()) do
				local socket = sockets[index]
				if socket and item:GetAttribute("AlienTechId") and item:GetAttribute("AlienTechId") == socket:GetAttribute("AlienTechId") and not item:GetAttribute("Locked") then
					N.send("RequestStartDraggingItem", item)
					task.wait(0.3)
					local home = item.Parent
					pcall(function()
						item.Parent = storage
					end)
					local result = N.ask("RequestRepairAlienShip", item, socket)
					if type(result) == "table" and result.Success then
						fitted += 1
						index += 1
					else
						pcall(function()
							item.Parent = home
						end)
					end
				end
			end
			if fitted > 0 then
				task.wait(1)
				local left = 0
				for _, part in ipairs(CollectionService:GetTagged("AlienShipRepairPart")) do
					if part:IsDescendantOf(workspace) and not part:GetAttribute("Repaired") then
						left += 1
					end
				end
				N.shipSockets = left
				log(("ALIEN SHIP: fitted %d batteries, %d sockets still empty%s"):format(fitted, left, left == 0 and " - REPAIRED" or ""))
				did = true
			end
		end
		for _, scanner in ipairs(CollectionService:GetTagged("FaceScanner")) do
			if scanner:IsDescendantOf(workspace) and not scanner:GetAttribute("Done") and not scanner:GetAttribute("Scanning") and not scanner:FindFirstAncestor("Alien Command Ship") and (scannerTried[scanner] or 0) < os.clock() then
				for _, item in ipairs(N.items()) do
					if (item.Name == scanner:GetAttribute("ScanTarget") or item.Name == scanner:GetAttribute("ScanTarget2")) and (item:GetAttribute("NPCType") or item:GetAttribute("RagdollBody")) then
						scannerTried[scanner] = os.clock() + 120
						N.send("RequestStartDraggingItem", item)
						task.wait(0.3)
						N.send("CheckFaceScan", scanner, item)
						task.wait(6)
						log(("FACE SCANNER at %s: showed it a dead %s -> %s"):format(scanner.Parent and scanner.Parent.Name or "?", item.Name, scanner:GetAttribute("Done") and "accepted" or "not accepted"))
						did = true
						break
					end
				end
			end
		end
		for _, nest in ipairs(CollectionService:GetTagged("OwlNest")) do
			local slots = nest:FindFirstChild("Functional") and nest.Functional:FindFirstChild("PlacedFeathers")
			if slots and not nest:GetAttribute("Completed") then
				local empty, feathers = {}, {}
				for _, slot in ipairs(slots:GetChildren()) do
					if slot:HasTag("PlacedOwlFeather") and not slot:GetAttribute("Placed") then
						empty[#empty + 1] = slot
					end
				end
				for _, item in ipairs(N.items()) do
					if item.Name == "Feather" and not item:GetAttribute("Locked") then
						feathers[#feathers + 1] = item
					end
				end
				local placed = 0
				for index = 1, math.min(#empty, #feathers) do
					local feather = feathers[index]
					N.send("RequestStartDraggingItem", feather)
					local home = feather.Parent
					pcall(function()
						feather.Parent = storage
					end)
					local result = N.ask("RequestPlaceOwlFeather", feather, empty[index])
					if type(result) == "table" and result.Success then
						placed += 1
					else
						pcall(function()
							feather.Parent = home
						end)
					end
					task.wait(0.15)
				end
				if placed > 0 then
					task.wait(1.5)
					log(("OWL NEST: placed %d feathers (%s of %s) -> %s"):format(placed, tostring(nest:GetAttribute("FeathersPlaced")), tostring(nest:GetAttribute("FeathersTotal")), nest:GetAttribute("Completed") and "COMPLETE" or "more wanted"))
					did = true
				end
			end
		end
		return did
	end
	-- ── the anvil: once built, each recipe whose ingredients are lying about is forged ──
	-- From the game's own workshop code: RequestSelectRecipe(workshop, recipeFolderName), then
	-- RequestAddAnvilIngredient(workshop, item) for each item (anything Scrappable counts as
	-- one "Scrap"); Recipes.RecipeN carries RecipeName, IngredientN, QuantityN, AddedN,
	-- Selected, Building, Cooldown. Not yet seen working end to end.
	local anvil = { after = 0, made = {} }
	N.anvil = anvil
	-- What the forge is short of comes off these animals. Timed live on the 500-health Mossy
	-- Mammoth: seven of seven swings counted from 56 studs up and it never reached the hover.
	local ANVIL_SOURCE = { ["Mammoth Tusk"] = "Mossy Mammoth", ["Bunny Foot"] = "Bunny", ["Wolf Pelt"] = "Wolf", ["Alpha Wolf Pelt"] = "Alpha Wolf", ["Bear Pelt"] = "Bear" }
	local huntAfter = {}
	local function anvilHunt(animal, recipe)
		if os.clock() < (huntAfter[animal] or 0) then
			return false
		end
		huntAfter[animal] = os.clock() + 45
		local folder = workspace:FindFirstChild("Characters")
		local target, targetGap
		for _, model in ipairs(folder and folder:GetChildren() or {}) do
			local part = model.Name == animal and model:FindFirstChild("HumanoidRootPart")
			if part and not model:GetAttribute("Tamed") and inRange(part.Position) then
				local distance = N.gap(part.Position, N.root().Position)
				if not targetGap or distance < targetGap then
					target, targetGap = model, distance
				end
			end
		end
		local tool = target and N.bestTool("enemy")
		if not tool then
			return false
		end
		local height = animal == "Mossy Mammoth" and 56 or 40
		local humanoid = target:FindFirstChildOfClass("Humanoid")
		local before = humanoid and humanoid.Health or 0
		say("Fighting", ("hunting a %s for the forge's %s"):format(animal, tostring(recipe)))
		local started, swings, last = os.clock(), 0, N.root().Position
		N.fighting = true
		while N.alive and Config.N99Auto and target.Parent == folder and humanoid and humanoid.Health > 0 and os.clock() - started < 40 do
			local part = target:FindFirstChild("HumanoidRootPart")
			-- Its root streams out now and then; without it nothing can be aimed at.
			if not part or N.campAlarm or World.health < World.maxHealth * 0.55 or (N.danger and N.danger > started) then
				break
			end
			last = part.Position
			N.hover(last + Vector3.new(0, height, 0))
			Act.equip(tool)
			Act.swing(target, tool)
			swings += 1
			task.wait(swingGap(tool))
		end
		local dead = target.Parent ~= folder or not humanoid or humanoid.Health <= 0
		N.fighting = false
		if dead and not N.campAlarm and not (N.danger and N.danger > started) then
			-- A look at where it fell so what it dropped is loaded for the haul and the forge.
			N.hover(last + Vector3.new(0, 30, 0))
			task.wait(1.2)
			huntAfter[animal] = os.clock() + 5
		end
		N.land()
		log(("ANVIL HUNT %s for %s: %s after %d swings in %.0fs (health %d -> %d), my health %d"):format(animal, tostring(recipe), dead and "dead" or "still alive", swings, os.clock() - started, before, humanoid and humanoid.Health or 0, World.health))
		return true
	end
	local function anvilCraft()
		if os.clock() < anvil.after or Config.N99Anvil == false then
			return false
		end
		anvil.after = os.clock() + 40
		local map = workspace:FindFirstChild("Map")
		local workshop = findWorkshop()
		local recipes = workshop and workshop:FindFirstChild("Recipes")
		if not (recipes and (workshop:GetAttribute("WorkshopComplete") or workshop.Name ~= "ToolWorkshop")) then
			return false
		end
		local stock = {}
		for _, item in ipairs(N.items()) do
			if item:GetAttribute("Interaction") == "Item" and not item:GetAttribute("Locked") and item.PrimaryPart then
				local name = item.Name
				stock[name] = stock[name] or {}
				table.insert(stock[name], item)
				if item:GetAttribute("Scrappable") and N.kindOf(item) == "scrap" then
					stock.Scrap = stock.Scrap or {}
					table.insert(stock.Scrap, item)
				end
			end
		end
		local carried = {}
		for _, tool in ipairs(N.inventory()) do
			carried[tool.Name] = true
		end
		local worn = localPlayer:FindFirstChild("Armour")
		for _, piece in ipairs(worn and worn:GetChildren() or {}) do
			carried[piece.Name] = true
		end
		-- Anything already forged and lying anywhere (tools and armour are not "items"), or
		-- forged earlier on this server, is not forged again.
		getgenv().N99AnvilMade = getgenv().N99AnvilMade and getgenv().N99AnvilMade.job == game.JobId and getgenv().N99AnvilMade or { job = game.JobId, made = {} }
		for name in pairs(getgenv().N99AnvilMade.made) do
			anvil.made[name] = true
		end
		local lying = {}
		local itemFolder = workspace:FindFirstChild("Items")
		for _, item in ipairs(itemFolder and itemFolder:GetChildren() or {}) do
			if item:GetAttribute("Interaction") ~= "Item" then
				lying[item.Name] = true
			end
		end
		local pick, pickNeeds, wantsGems, prey, preyFor
		local shortAtCamp, fireAt = {}, N.firePosition()
		for _, folder in ipairs(recipes:GetChildren()) do
			local name = folder:GetAttribute("RecipeName")
			if name and not folder:GetAttribute("Cooldown") and not folder:GetAttribute("Building") and not carried[name] and not stock[name] and not lying[name] and not anvil.made[name] then
				local needs, ready = {}, true
				local index = 1
				while folder:GetAttribute("Ingredient" .. index) do
					local what = folder:GetAttribute("Ingredient" .. index)
					local short = (tonumber(folder:GetAttribute("Quantity" .. index)) or 1) - (tonumber(folder:GetAttribute("Added" .. index)) or 0)
					if short > 0 then
						needs[#needs + 1] = { what = what, count = short }
						if #(stock[what] or {}) < short then
							ready = false
							if ANVIL_SOURCE[what] and not prey then
								prey, preyFor = ANVIL_SOURCE[what], name
							end
						end
						if what ~= "Scrap" and what ~= "Cultist Gem" then
							local near = 0
							for _, item in ipairs(stock[what] or {}) do
								if N.gap(item.PrimaryPart.Position, fireAt) <= 150 then
									near += 1
								end
							end
							if near < short then
								shortAtCamp[what] = true
							end
						end
						if what == "Cultist Gem" then
							wantsGems = true
							-- Gems feed the night skipper first.
							if (World.gems or 0) < 4 then
								ready = false
							end
						end
					end
					index += 1
				end
				if ready and not pick then
					pick, pickNeeds = folder, needs
				end
			end
		end
		-- While a recipe wants gems and the camp has plenty banked, loose gems are kept out of
		-- the grinder so three can gather.
		N.holdGems = (wantsGems or N.kingWants) and (World.gems or 0) >= 6
		N.anvilShort = shortAtCamp
		if not pick and prey and Config.N99AnvilHunt ~= false and World.health >= World.maxHealth * 0.8 then
			return anvilHunt(prey, preyFor)
		end
		if not pick then
			return false
		end
		local name = pick:GetAttribute("RecipeName")
		say("Anvil", "forging " .. tostring(name))
		if workshop:GetAttribute("SelectedRecipe") ~= pick.Name then
			-- The server wants the recipe's NAME ("Axe Trim Kit"), not its folder ("Recipe5");
			-- with the folder name nothing was selected and every ingredient was refused.
			N.send("RequestSelectRecipe", workshop, name)
			local waited = os.clock()
			while workshop:GetAttribute("SelectedRecipe") ~= pick.Name and os.clock() - waited < 3 do
				task.wait(0.1)
			end
		end
		local storage = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
		local added, refused = 0, 0
		for _, need in ipairs(pickNeeds) do
			for index = 1, need.count do
				local item = stock[need.what][index]
				N.send("RequestStartDraggingItem", item)
				local home = item.Parent
				pcall(function()
					item.Parent = storage
				end)
				local result = N.ask("RequestAddAnvilIngredient", workshop, item)
				if type(result) == "table" and result.Success then
					added += 1
				else
					refused += 1
					pcall(function()
						item.Parent = home
					end)
				end
				task.wait(0.15)
			end
		end
		task.wait(2)
		if refused == 0 then
			anvil.made[name] = true
			getgenv().N99AnvilMade.made[name] = true
		end
		log(("ANVIL %s: selected %s; %d ingredients added, %d refused; building=%s cooldown=%s"):format(tostring(name), tostring(workshop:GetAttribute("SelectedRecipe")), added, refused, tostring(pick:GetAttribute("Building")), tostring(pick:GetAttribute("Cooldown"))))
		anvil.after = os.clock() + (refused > 0 and 300 or 20)
		return true
	end
	-- ── ice: blocks are chopped open with the axe, freeing what is frozen inside ──
	-- Seen live: 40 blocks tagged Resource=IceBlock (snow chests 150 health, the Ice Temple's
	-- 800 with two forest-gem fragments inside, frozen cultists, and the "Frozen Cultist"
	-- landmarks that hold a Cake). Each hit costs body temperature (TempDropPerHit).
	local iceAfter, iceTried = 0, {}
	local function thawIce()
		-- Warmth is no limit: running cold only stops sprinting, which teleport travel never uses.
		if os.clock() < iceAfter or Config.N99Ice == false or World.health < World.maxHealth * 0.7 then
			return false
		end
		local tool = N.bestTool("tree")
		if not tool then
			iceAfter = os.clock() + 120
			return false
		end
		local best, bestGap
		local function consider(model)
			if (tonumber(model:GetAttribute("Health")) or 0) > 0 and (iceTried[model] or 0) < 6 then
				local at = N.pivot(model)
				if at and inRange(at) and safe(at) then
					local gap = N.gap(at, N.root().Position)
					-- The Ice Temple's block (gems and fragments inside) before any other.
					if model:GetAttribute("TempleIce") then
						gap = gap - 100000
					end
					if not bestGap or gap < bestGap then
						best, bestGap = model, gap
					end
				end
			end
		end
		for _, model in ipairs(CollectionService:GetTagged("IceBlock")) do
			if model:IsDescendantOf(workspace) then
				consider(model)
			end
		end
		for _, item in ipairs(N.items()) do
			local block = item:FindFirstChild("IceBlock")
			if block and block:GetAttribute("Resource") == "IceBlock" then
				consider(block)
			end
		end
		-- Meteor craters: their nodes are mined with the axe exactly like ice (Resource=
		-- MeteorNode, 50 health; Obsidiron nodes 100) and drop the shards the meteor anvil's
		-- recipes are made of. Only once ice is done, and only while the anvil still wants them.
		if not best and Config.N99Meteor ~= false then
			local map = workspace:FindFirstChild("Map")
			local marks = map and map:FindFirstChild("Landmarks")
			for _, mark in ipairs(marks and marks:GetChildren() or {}) do
				local ore = mark:FindFirstChild("OreNodes")
				for _, node in ipairs(ore and ore:GetChildren() or {}) do
					if node:GetAttribute("Resource") == "MeteorNode" then
						consider(node)
					end
				end
			end
		end
		if not best then
			iceAfter = os.clock() + 90
			return false
		end
		iceTried[best] = (iceTried[best] or 0) + 1
		local at = N.pivot(best)
		local owner = best.Parent and best.Parent.Name or "?"
		if best:GetAttribute("Resource") == "MeteorNode" then
			owner = best.Name
		end
		bestGap = N.gap(at, N.root().Position)
		if best:GetAttribute("Resource") == "MeteorNode" then
			say("Mining", ("a %s, %d studs away"):format(owner, bestGap))
		else
			say("Thawing", ("ice on %s, %d studs away"):format(owner, bestGap))
		end
		if clearAround(at) then
			iceTried[best] -= 1
			return true
		end
		local before, warmth = tonumber(best:GetAttribute("Health")) or 0, World.temperature or 100
		N.fighting = true
		N.hover(at + Vector3.new(0, 46, 0))
		task.wait(0.7)
		Act.equip(tool, true)
		local started, counted = os.clock(), 0
		local every = math.max(N.swingEvery(tool) * 0.5, 0.2)
		while N.alive_() and Config.N99Auto and not N.campAlarm and os.clock() - (N.danger or 0) > 5 and best.Parent and (tonumber(best:GetAttribute("Health")) or 0) > 0 and os.clock() - started < 90 do
			N.refresh()
			if World.health < World.maxHealth * 0.6 then
				break
			end
			Act.swing(best, tool, function(ok)
				if ok then
					counted += 1
				end
			end)
			task.wait(every)
		end
		N.land()
		N.fighting = false
		local left = best.Parent and tonumber(best:GetAttribute("Health")) or 0
		N.refresh()
		log(("ICE on %s: health %d -> %d in %.0fs (%d swings counted), my warmth %d -> %d%s"):format(owner, before, left, os.clock() - started, counted, warmth, World.temperature or -1, (left <= 0 or not best.Parent) and " - THAWED" or ""))
		Travel.jump(Travel.lastSafe or N.firePosition() + Vector3.new(7, 4, 0), 3)
		iceAfter = os.clock() + 2
		return true
	end
	-- ── Big Game Hunter. Read from the game's own class module (Big Game HunterClass) and the
	-- player's PeltList, live on Day 1: things tagged BigGameHunterPelt are consumed with
	-- RequestBGHConsumePelt:FireServer(pelt) from within 8 studs (the game's own prompt
	-- distance). Each kind has a count and a prize, per run:
	--   3 Bunny Foot = sprint 15% faster      3 Wolf Pelt = 5% damage
	--   3 Arctic Fox Pelt = warmth            3 Alpha Wolf Pelt = 10% ammo refund
	--   5 Bear Pelt = 25 hp                   3 Polar Bear Pelt = 10% damage
	--   Mammoth Tusk = 5 hp each, without end (class level 3 only)
	-- Class levels (ClassesDatabase): level 2 = 50 pelts used and 70 wolf kills, level 3 = 100
	-- and 150; the server reports progress through ClassStatUpdated. ──
	do
	local BGH_PREY = { ["Bunny Foot"] = "Bunny", ["Wolf Pelt"] = "Wolf", ["Arctic Fox Pelt"] = "Arctic Fox", ["Alpha Wolf Pelt"] = "Alpha Wolf", ["Bear Pelt"] = "Bear", ["Polar Bear Pelt"] = "Polar Bear", ["Mammoth Tusk"] = "Mammoth", ["Boar Tusk"] = "Boar", ["Blue Frog Leg"] = "FrogBlue" }
	-- every biome brings its own (the volcano map: Scorpion Shell, Cultist King Antler);
	-- an unlisted one is taken to be "<Animal> <part>"
	setmetatable(BGH_PREY, { __index = function(_, pelt)
		return type(pelt) == "string" and (pelt:gsub(" %a+$", "")) or nil
	end })
	-- (jungle maps: 10 Boar Tusks and 3 Blue Frog Legs in place of the snow animals, 27 a run)
	N.bigGame = { used = 0, note = "", stats = {}, wanted = {} }
	-- measured once (pelts past their prize are refused and do not count): not asked again
	if isfile and isfile("NinetyNineNights/overcap.txt") then
		N.bigGame.overCap = false
	end
	if isfile and isfile("NinetyNineNights/bgh_stats.txt") then
		local pelts, wolves = tostring(readfile("NinetyNineNights/bgh_stats.txt")):match("(%d+) (%d+)")
		N.bigGame.stats.ConsumePelt, N.bigGame.stats.WolfKills = pelts, wolves
	end
	do
		-- Loaded by autoexec the remote is not there yet: a whole run went by with the
		-- counters frozen at 46/122 while the server was sending 50/143. So it is waited for.
		task.spawn(function()
		local event
		for _ = 1, 600 do
			event = N.remote and N.remote("ClassStatUpdated")
			if event or not N.alive then
				break
			end
			task.wait(1)
		end
		if event and event:IsA("RemoteEvent") and N.alive then
			table.insert(N.connections, event.OnClientEvent:Connect(function(...)
				local seen = {}
				for index = 1, select("#", ...) do
					seen[#seen + 1] = tostring((select(index, ...)))
				end
				local key = seen[1] == "Big Game Hunter" and seen[2] or seen[1]
				N.bigGame.stats[tostring(key)] = seen[3] or seen[#seen]
				-- kept on disk: a new run only hears a counter once it next moves
				pcall(writefile, "NinetyNineNights/bgh_stats.txt", ("%s %s"):format(tostring(N.bigGame.stats.ConsumePelt or 0), tostring(N.bigGame.stats.WolfKills or 0)))
				N.bigGame.statAt = N.bigGame.statAt or {}
				N.bigGame.statAt[tostring(key)] = os.clock()
				N.bigGame.lastStat = table.concat(seen, ", ")
				if (N.bigGame.statLogs or 0) < 40 or os.clock() - (N.bigGame.statLogged or 0) > 120 then
					N.bigGame.statLogs = (N.bigGame.statLogs or 0) + 1
					N.bigGame.statLogged = os.clock()
					log(("CLASS: the server sent ClassStatUpdated(%s)"):format(N.bigGame.lastStat))
				end
			end))
		end
		end)
	end
	local function bigGameOn()
		return localPlayer:GetAttribute("Class") == "Big Game Hunter" and Config.N99BigGame ~= false
	end
	---Which pelt kinds are still worth having: name -> how many more.
	local function bigGameWants()
		local wants = {}
		local list = localPlayer:FindFirstChild("PeltList")
		if not (bigGameOn() and list) then
			return wants
		end
		local level = tonumber(localPlayer:GetAttribute("ClassLevel")) or 1
		for _, entry in ipairs(list:GetChildren()) do
			-- Does a pelt past its prize still count toward the class level (50, then 100
			-- "pelts used")? Unknown until tried: one is offered, and the server's own
			-- ConsumePelt counter answers. If it counts, every spare pelt is used while the
			-- class is below level 3; if not, none is wasted on it again.
			if entry:GetAttribute("Complete") ~= nil and not entry:GetAttribute("IsCount") and level < 3 and N.bigGame.overCap ~= false then
				wants[entry.Name] = 999
				N.bigGame.past = N.bigGame.past or {}
				N.bigGame.past[entry.Name] = true
			end
			if entry:GetAttribute("Complete") == nil then
				if entry:GetAttribute("IsCount") then
					if level >= 3 then
						wants[entry.Name] = 999
					end
				else
					local goal = tonumber(tostring(entry:GetAttribute("Description")):match("/(%d+)")) or 3
					wants[entry.Name] = math.max(1, goal - (tonumber(entry:GetAttribute("Count")) or 0))
				end
			end
		end
		N.bigGame.wanted = wants
		return wants
	end
	local bigAfter, bigTried = 0, {}
	local function bigGame()
		if os.clock() < bigAfter or not bigGameOn() or World.health < World.maxHealth * 0.6 then
			return false
		end
		bigAfter = os.clock() + 3
		local wants = bigGameWants()
		-- Measured (Day 6 of the first run with the class): a pelt past its prize is left
		-- lying and the level counter does not move (7 -> 7), so one run can add at most
		-- 3+3+3+3+5+3 = 20 to "pelts used" (14 where there is no snow biome). Level 2 wants
		-- 50 and level 3 wants 100, so the class is levelled by SHORT runs: once every prize
		-- this map can give is taken, the run is left for the lobby, the level is claimed
		-- there if it is ready, and a new run starts. Only while the class is below level 3.
		local level = tonumber(localPlayer:GetAttribute("ClassLevel")) or 1
		if level < 3 and Config.N99ClassRush ~= false and Config.N99AutoStart and N.leaveRun then
			local open, reachable, present = 0, 0, 0
			local folder = workspace:FindFirstChild("Characters")
			local alive = {}
			for _, model in ipairs(folder and folder:GetChildren() or {}) do
				alive[model.Name] = true
			end
			local lying = {}
			for _, item in ipairs(N.items()) do
				lying[item.Name] = true
			end
			local map = workspace:FindFirstChild("Map")
			local marks = map and map:FindFirstChild("Landmarks")
			for peltName, more in pairs(wants) do
				if more < 900 then
					open += 1
					local animal = BGH_PREY[peltName] or "?"
					if alive[animal] or lying[peltName] then
						present += 1
					end
					if alive[animal] or lying[peltName] or (marks and (marks:FindFirstChild(animal .. " Spawn") or marks:FindFirstChild(animal .. " Spawn No Respawn") or (animal == "FrogBlue" and marks:FindFirstChild("Jungle Frog Spawn")) or (animal == "Bunny" and marks:FindFirstChild("Bunny Burrow")))) then
						reachable += 1
					end
				end
			end
			N.bigGame.open, N.bigGame.reachable = open, reachable
			-- (also when a prize is open and its animal should exist, but nothing has been
			-- used for twelve minutes: the map is not giving it up)
			local stale = N.bigGame.lastUse and os.clock() - N.bigGame.lastUse > 720
			-- (four minutes when no wanted animal is alive anywhere in view and none of its
			-- pelts lies about: fourteen looks at Jungle Frog Spawns found no blue frog)
			if N.bigGame.lastUse and os.clock() - N.bigGame.lastUse > 240 and present == 0 then
				stale = true
			end
			-- Measured over four runs: a fresh map gives ~16 pelts in its first seven minutes
			-- (wolves, alphas, the biome's ten), then the last prizes (Bear Pelts, a drop in
			-- five kills) trickle at one every few minutes. A new run costs 40 s. So once
			-- twelve are in and nothing has been used for two and a half minutes, it moves on.
			if N.bigGame.lastUse and os.clock() - N.bigGame.lastUse > 150 then
				local usedSoFar = 0
				for _, entry in ipairs(localPlayer.PeltList:GetChildren()) do
					usedSoFar += tonumber(entry:GetAttribute("Count")) or 0
				end
				if usedSoFar >= 12 then
					stale = true
				end
			end
			-- (a trickle kept that clock from ever running out: 0.5 a minute for ten minutes.
			-- So also by rate: two or fewer in the last four minutes.)
			N.bigGame.since = N.bigGame.since or os.clock()
			if os.clock() - N.bigGame.since > 240 then
				local recent, usedSoFar = 0, 0
				for _, at in ipairs(N.bigGame.useTimes or {}) do
					if os.clock() - at < 240 then
						recent += 1
					end
				end
				for _, entry in ipairs(localPlayer.PeltList:GetChildren()) do
					usedSoFar += tonumber(entry:GetAttribute("Count")) or 0
				end
				if recent <= 2 and usedSoFar >= 12 then
					stale = true
				end
			end
			-- (how many this run has used is read from the list itself: the script's own count
			-- starts again whenever it is reloaded)
			local usedHere = 0
			for _, entry in ipairs(localPlayer.PeltList:GetChildren()) do
				usedHere += tonumber(entry:GetAttribute("Count")) or 0
			end
			N.bigGame.usedHere = usedHere
			N.bigGame.lastUse = N.bigGame.lastUse or os.clock()
			-- From ClassesDatabase: level 2 = 50 pelts used + 70 wolves, level 3 = 100 + 150.
			-- The totals carry over between runs, so the moment both are met the run is left
			-- (the lobby is where the level is claimed); and with the pelts done but the
			-- wolves short, the run stays for wolves instead of leaving.
			local needPelts, needWolves = level == 1 and 50 or 100, level == 1 and 70 or 150
			local pelts, wolves = tonumber(N.bigGame.stats.ConsumePelt) or 0, tonumber(N.bigGame.stats.WolfKills) or 0
			local ready = pelts >= needPelts and wolves >= needWolves
			-- A level that was "ready" but came back from the lobby unclaimed is not chased
			-- again (it would leave every run the moment it began).
			if ready and N.bigGame.readyTried == nil then
				N.bigGame.readyTried = isfile and isfile("NinetyNineNights/bgh_ready.txt") and readfile("NinetyNineNights/bgh_ready.txt") == tostring(level) or false
				if N.bigGame.readyTried then
					log(("CLASS RUSH: level %d looked ready (%s) but the lobby did not grant it last time; not leaving for it again"):format(level + 1, N.bigGame.need or "?"))
				end
			end
			if N.bigGame.readyTried then
				ready = false
			end
			N.bigGame.need = ("pelts %d/%d, wolves %d/%d"):format(pelts, needPelts, wolves, needWolves)
			local wolvesOnly = pelts >= needPelts and wolves < needWolves
			if ready and not N.bigGame.readySaid then
				N.bigGame.readySaid = true
				log(("CLASS RUSH: level %d is ready to be claimed (%s)"):format(level + 1, N.bigGame.need))
			end
			if (ready or ((reachable == 0 or stale) and usedHere > 0 and World.day >= 3)) and not wolvesOnly then
				N.bigGame.quietSince = N.bigGame.quietSince or os.clock()
				if os.clock() - N.bigGame.quietSince > (ready and 3 or 45) then
					log(("CLASS RUSH: %d pelts used this run, %d prizes still open (%s); class level %d, counters: pelts %s, wolves %s. Leaving for the lobby to level up and start the next run."):format(usedHere, open, ready and "the next level is ready to claim" or stale and "nothing more to be had here" or "none of their animals lives on this map", level, tostring(N.bigGame.stats.ConsumePelt), tostring(N.bigGame.stats.WolfKills)))
					if N.history then
						N.history(("CLASS RUSH leaving run: used %d, pelts %s, wolves %s, level %d"):format(N.bigGame.used, tostring(N.bigGame.stats.ConsumePelt), tostring(N.bigGame.stats.WolfKills), level))
					end
					if ready then
						pcall(writefile, "NinetyNineNights/bgh_ready.txt", tostring(level))
					end
					task.wait(4.5)
					N.leaveRun()
					bigAfter = os.clock() + 60
					return true
				end
			else
				N.bigGame.quietSince = nil
			end
		end
		if next(wants) == nil then
			N.bigGame.note = "every pelt prize of this run is taken"
			bigAfter = os.clock() + 60
			return false
		end
		local pelt, gap
		for _, item in ipairs(N.items()) do
			if wants[item.Name] and item.PrimaryPart and not item:GetAttribute("Locked") and item:GetAttribute("Owner") == nil and (bigTried[item] or 0) < 2 and safe(item.PrimaryPart.Position) and (Config.N99Teleport or inRange(item.PrimaryPart.Position)) then
				local away = N.away(item)
				if not gap or away < gap then
					pelt, gap = item, away
				end
			end
		end
		if not pelt then
			return false
		end
		bigTried[pelt] = (bigTried[pelt] or 0) + 1
		local list = localPlayer.PeltList
		local entry = list:FindFirstChild(pelt.Name)
		local before = entry and tostring(entry:GetAttribute("Description")) or "?"
		local countBefore = entry and tonumber(entry:GetAttribute("Count")) or 0
		say("Big game", ("using a %s (%s)"):format(pelt.Name, before))
		local name = pelt.Name
		N.hover(pelt.PrimaryPart.Position + Vector3.new(0, 5, 0))
		task.wait(0.7)
		N.bigGame.statAtAsk = N.bigGame.stats.ConsumePelt
		N.bigGame.askedAt = os.clock()
		N.send("RequestBGHConsumePelt", pelt)
		local waited = os.clock()
		while os.clock() - waited < 2.5 and pelt:IsDescendantOf(workspace) and (entry and tonumber(entry:GetAttribute("Count")) or 0) == countBefore do
			task.wait(0.1)
		end
		local taken = not pelt:IsDescendantOf(workspace) or (entry and tonumber(entry:GetAttribute("Count")) or 0) > countBefore
		if N.bigGame.past and N.bigGame.past[name] and entry and entry:GetAttribute("Complete") ~= nil then
			-- a pelt past its prize: only the level counter can say whether it was worth it
			local statBefore = tonumber(N.bigGame.statAtAsk) or -1
			task.wait(1.5)
			local statNow = tonumber(N.bigGame.stats.ConsumePelt) or -1
			-- (the server sends ClassStatUpdated(class, "ConsumePelt", total, level) each time one counts)
			local counted = ((N.bigGame.statAt and N.bigGame.statAt.ConsumePelt) or 0) > (N.bigGame.askedAt or math.huge)
			if N.bigGame.overCap == nil then
				N.bigGame.overCap = counted and pelt:IsDescendantOf(workspace) == false
				if N.bigGame.overCap == false then
					pcall(writefile, "NinetyNineNights/overcap.txt", "pelts past their prize do not count")
				end
				log(("BIG GAME: a %s past its prize was %s; the level counter went %s -> %s: such pelts %s"):format(name, pelt:IsDescendantOf(workspace) and "left lying" or "taken", tostring(statBefore), tostring(statNow), N.bigGame.overCap and "COUNT and will all be used" or "do not count and are left alone"))
			end
			taken = counted
		end
		N.land()
		N.refresh()
		if taken then
			N.bigGame.used += 1
			N.bigGame.lastUse = os.clock()
			N.bigGame.useTimes = N.bigGame.useTimes or {}
			table.insert(N.bigGame.useTimes, os.clock())
		end
		N.bigGame.note = ("%s: %s -> %s"):format(name, before, entry and tostring(entry:GetAttribute("Description")) or "?")
		log(("BIG GAME: %s %s; %s -> %s%s; %d used this run; max health %d; last stat: %s"):format(name, taken and "consumed" or "NOT taken", before, entry and tostring(entry:GetAttribute("Description")) or "?", entry and entry:GetAttribute("Complete") ~= nil and " (COMPLETE)" or "", N.bigGame.used, World.maxHealth, tostring(N.bigGame.lastStat)))
		bigAfter = os.clock() + (taken and 0.5 or 20)
		return true
	end
	-- ── forest-gem fragments: every loose one is brought to one spot by the fire to merge ──
	-- While the class is being levelled its animals are not left to spare time (a whole day
	-- went on roots, hauling and scrap with three prizes still open): by day, between other
	-- jobs, the nearest wanted animal in sight is killed, and when none is in sight the
	-- places the map says they live are looked over one at a time.
	local huntAfter = 0
	local function bigHunt()
		if os.clock() < huntAfter or not bigGameOn() or Config.N99ClassRush == false or not Config.N99Hunt then
			return false
		end
		local level = tonumber(localPlayer:GetAttribute("ClassLevel")) or 1
		if World.health < World.maxHealth * 0.8 or N.campAlarm then
			return false
		end
		-- At the top level the hunt goes on for the run's own sake (each prize is a permanent
		-- bonus for the run, and Mammoth Tusks add 5 health each without limit), but as a
		-- daytime errand between other work, not ahead of it.
		if level >= 3 and (World.state ~= "Day" or (World.left or 0) < 40 or (World.bench or 1) < 3) then
			return false
		end
		huntAfter = os.clock() + (level >= 3 and 20 or 2)
		local wantedPrey = {}
		for peltName, more in pairs(bigGameWants()) do
			if more < 900 or level >= 3 then
				wantedPrey[BGH_PREY[peltName] or ""] = true
			end
		end
		-- wolves for the kill count, but only ones already in sight
		local wolves = level < 3 and (tonumber(N.bigGame.stats.WolfKills) or 0) < (level == 1 and 70 or 150)
		-- only the wolves are still short: go to them wherever they are
		local wolfReach = (tonumber(N.bigGame.stats.ConsumePelt) or 0) >= (level == 1 and 50 or 100) and 3000 or 400
		local prey
		for _, foe in ipairs(N.enemies(3000)) do
			local name = foe.model.Name
			if (wantedPrey[name] or (wolves and (name == "Wolf" or name == "Alpha Wolf") and foe.distance < wolfReach)) and not foe.monster and winnable(foe) and (Config.N99Teleport or inRange(foe.part.Position)) then
				if not prey or (wantedPrey[name] and not wantedPrey[prey.model.Name]) or (foe.distance < prey.distance and (wantedPrey[name] or not wantedPrey[prey.model.Name])) then
					prey = foe
				end
			end
		end
		if prey then
			say("Hunting", ("%s for the Big Game Hunter"):format(prey.model.Name))
			N.stats.hunts = (N.stats.hunts or 0) + 1
			fight({ prey })
			huntAfter = os.clock() + (level >= 3 and 20 or 1)
			return true
		end
		if next(wantedPrey) == nil then
			huntAfter = os.clock() + 20
			return false
		end
		local map = workspace:FindFirstChild("Map")
		local marks = map and map:FindFirstChild("Landmarks")
		N.bigGame.looked = N.bigGame.looked or {}
		local place, gap, whose
		for _, mark in ipairs(marks and marks:GetChildren() or {}) do
			local animal = mark.Name:match("^(.-) Spawn") or (mark.Name:find("Bunny", 1, true) and "Bunny") or nil
			if animal == "Any Wolf" then
				animal = "Wolf"
			elseif animal == "Jungle Frog" then
				animal = "FrogBlue"
			end
			if animal and wantedPrey[animal] and (N.bigGame.looked[mark] or 0) < os.clock() then
				local at = mark:GetPivot().Position
				-- (past the fog too: fifteen Bears stood 1,250-1,400 studs out, beyond what a
				-- level-4 fire shows, with two Bear Pelts lying among them)
				if (Config.N99Teleport or inRange(at)) and safe(at) then
					local away = N.gap(at, N.root().Position)
					if not gap or away < gap then
						place, gap, whose = mark, away, animal
					end
				end
			end
		end
		if not place then
			huntAfter = os.clock() + 30
			return false
		end
		N.bigGame.looked[place] = os.clock() + 200
		say("Big game", ("looking for a %s at %s, %d studs away"):format(whose, place.Name, gap))
		N.hover(place:GetPivot().Position + Vector3.new(0, 45, 0))
		task.wait(1.6)
		local seen
		for _, foe in ipairs(N.enemies(220)) do
			if wantedPrey[foe.model.Name] and winnable(foe) then
				seen = foe
				break
			end
		end
		N.bigGame.looks = (N.bigGame.looks or 0) + 1
		if (N.bigGame.looks or 0) <= 30 then
			log(("BIG GAME: looked for a %s at %s (%d studs): %s"):format(whose, place.Name, gap, seen and ("found a " .. seen.model.Name) or "none there"))
		end
		if seen then
			say("Hunting", ("%s for the Big Game Hunter"):format(seen.model.Name))
			fight({ seen })
		else
			N.hover(N.firePosition() + Vector3.new(10, 30, 0))
			task.wait(0.3)
			N.land()
		end
		-- other work gets a turn between looks
		huntAfter = os.clock() + (seen and 1 or 6)
		return true
	end
	N.BGH_PREY, N.bigGameOn, N.bigGameWants, N.bigGameJob, N.bigHuntJob = BGH_PREY, bigGameOn, bigGameWants, bigGame, bigHunt
	end
	-- From the game's GreenGemQuarter module: two fragments merge when the client asks
	-- RequestMergeGems:InvokeServer(bigger, smaller) (it does so when they touch); four pieces
	-- make a whole Gem of the Forest, which the grinder turns into a green gem. Green gems pay
	-- for Crafting Bench 5, the Respawn Capsule, the Temporal Accelerometer, the Weather
	-- Machine and the Recycler (Crafting Table, GreenGemPrice = 1 each).
	-- They used to be fetched only while the very next thing to build was short of a green
	-- gem; at any other time they lay where they fell (five by the fire at Day 1427). Now
	-- every loose fragment is brought to one spot and merged there, and the merge is asked
	-- for outright instead of waiting for the pieces to roll into each other.
	do
	local fragAfter, fragTried = 0, {}
	N.fragments = { merged = 0, note = "" }
	local function gemFragments()
		if os.clock() < fragAfter or World.health < 70 then
			return false
		end
		fragAfter = os.clock() + 6
		local fire = N.firePosition()
		local spot = fire + Vector3.new(-18, 3, 6)
		local loose = {}
		for _, item in ipairs(N.items()) do
			-- Only loose ones: a fragment still inside ice has no Interaction yet.
			if item.Name:find("Forest Fragment", 1, true) and item:GetAttribute("Interaction") == "Item" and item.PrimaryPart and not item:GetAttribute("Locked") and (fragTried[item] or 0) < 3 and (tonumber(item:GetAttribute("NumberPieces")) or 1) < 4 then
				loose[#loose + 1] = item
			end
		end
		if #loose == 0 then
			fragAfter = os.clock() + 30
			return false
		end
		-- one far from the spot: bring it home first
		for _, item in ipairs(loose) do
			local from = item.PrimaryPart.Position
			if N.gap(from, spot) > 6 and (N.greenWanted or #loose >= 2 or N.gap(from, fire) < 200) and safe(from) then
				fragTried[item] = (fragTried[item] or 0) + 1
				say("Gem fragments", ("bringing one to the pile from %d studs"):format(N.gap(from, fire)))
				N.hover(from + Vector3.new(0, 45, 0))
				task.wait(0.9)
				N.send("RequestStartDraggingItem", item)
				local waited = os.clock()
				while item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.6 do
					task.wait(0.05)
				end
				local mine = item:GetAttribute("Owner") == localPlayer.UserId
				N.hover(spot + Vector3.new(0, 8, 0))
				task.wait(0.9)
				if mine and item.Parent and item.PrimaryPart then
					item:PivotTo(CFrame.new(spot + Vector3.new(0, 0.5, 0)))
					task.wait(0.5)
				end
				N.send("StopDraggingItem", item)
				N.land()
				if mine then
					fragTried[item] = 0
				end
				log(("FRAGMENT: %s from %d studs to the pile by the fire"):format(mine and "brought" or "could not take hold of it", N.gap(from, fire)))
				fragAfter = os.clock() + (mine and 1 or 60)
				return true
			end
		end
		-- two or more at the spot: merge the two that make the most without passing four
		local pile = {}
		for _, item in ipairs(loose) do
			if N.gap(item.PrimaryPart.Position, spot) <= 12 then
				pile[#pile + 1] = item
			end
		end
		if #pile < 2 then
			fragAfter = os.clock() + 30
			return false
		end
		table.sort(pile, function(a, b)
			return (tonumber(a:GetAttribute("NumberPieces")) or 1) > (tonumber(b:GetAttribute("NumberPieces")) or 1)
		end)
		local big, small = pile[1], pile[#pile]
		local piecesBig, piecesSmall = tonumber(big:GetAttribute("NumberPieces")) or 1, tonumber(small:GetAttribute("NumberPieces")) or 1
		fragTried[small] = (fragTried[small] or 0) + 1
		say("Gem fragments", ("merging %d + %d pieces"):format(piecesBig, piecesSmall))
		N.hover(big.PrimaryPart.Position + Vector3.new(0, 7, 0))
		task.wait(0.6)
		N.send("RequestStartDraggingItem", small)
		local waited = os.clock()
		while small:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.5 do
			task.wait(0.05)
		end
		if small.Parent and small.PrimaryPart and big.PrimaryPart then
			small:PivotTo(CFrame.new(big.PrimaryPart.Position + Vector3.new(0, 1.2, 0)))
		end
		task.wait(0.3)
		local ok, result = pcall(N.ask, "RequestMergeGems", big, small)
		task.wait(0.8)
		if small:IsDescendantOf(workspace) then
			N.send("StopDraggingItem", small)
		end
		N.land()
		local won = ok and type(result) == "table" and result.Success == true
		local now = big.Parent and tonumber(big:GetAttribute("NumberPieces")) or -1
		local whole = 0
		for _, item in ipairs(N.items()) do
			if item.Name == "Gem of the Forest" then
				whole += 1
			end
		end
		if won then
			N.fragments.merged += 1
			fragTried[small] = 0
		end
		N.fragments.note = ("%d + %d -> %s (%s)"):format(piecesBig, piecesSmall, tostring(now), won and "merged" or "refused")
		log(("FRAGMENT MERGE: %d + %d pieces: server said %s; the big one now has %s pieces (it is called %s); %d whole forest gems lying, %d green gems banked"):format(piecesBig, piecesSmall, won and "Success" or tostring(type(result) == "table" and (result.Message or result.Reason or "no success") or result), tostring(now), big.Parent and big.Name or "gone", whole, tonumber(N.camp() and N.camp():GetAttribute("TotalGreenGems")) or -1))
		fragAfter = os.clock() + (won and 1 or 45)
		return true
	end
	N.fragmentsJob = gemFragments
	end
	-- ── the alien command ship: the raid that the repaired ship by the fire leads to ──
	-- The beam that boards it only moves the character to workspace attribute
	-- AlienCommandShipCF, so the planner goes straight there. Known from the game's own code and
	-- from guides: doors open when the right dead alien is shown to their face scanner
	-- (CheckFaceScan), a pad wants five dead Alien Engineers (RequestCropCircleSnap), an airlock
	-- lever throws three engineers out (RequestPullAlienAirlockLever), prison levers free the
	-- alien trader (RequestPullAlienPrisonLever), and the last room's chest ends it. Every
	-- visit does one bounded piece of work and comes home, so camp life carries on between.
	local raid = { after = 0, visits = 0, quiet = 0, point = 0, pulled = {}, shown = {}, snapped = {} }
	N.raid = raid
	local function alienRaid()
		if Config.N99AlienRaid == false or raid.done or os.clock() < raid.after or World.health < World.maxHealth * 0.9 or (N.shipSockets or 1) > 0 then
			return false
		end
		local map = workspace:FindFirstChild("Map")
		local ship = map and map:FindFirstChild("Landmarks") and map.Landmarks:FindFirstChild("Alien Command Ship")
		if not ship then
			raid.after = os.clock() + 300
			return false
		end
		local centre = ship:GetPivot().Position
		local function inShip(position)
			return position and N.gap(position, centre) < 600
		end
		-- One stay aboard: bodies vanish once nobody is on the ship (seen live: six kills, no
		-- bodies left a minute later), so each body is shown to its scanner straight after the
		-- fight, before leaving. The airlock lever is NOT pulled: it throws three engineers out
		-- of the ship and the pad needs five engineer bodies.
		local notes = {}
		local scannersLeft, fought = 0, 0
		raid.visits += 1
		local before = World.health
		local function useBodies()
			local bodies = {}
			for _, item in ipairs(N.items()) do
				if item.PrimaryPart and inShip(item.PrimaryPart.Position) and (item:GetAttribute("Dead") or item:GetAttribute("RagdollBody")) then
					bodies[item.Name] = bodies[item.Name] or {}
					table.insert(bodies[item.Name], item)
				end
			end
			scannersLeft = 0
			for _, scanner in ipairs(CollectionService:GetTagged("FaceScanner")) do
				if scanner:IsDescendantOf(ship) and not scanner:GetAttribute("Done") then
					scannersLeft += 1
					local body = (bodies[scanner:GetAttribute("ScanTarget") or ""] or {})[1] or (bodies[scanner:GetAttribute("ScanTarget2") or ""] or {})[1]
					if body and not scanner:GetAttribute("Scanning") and (raid.shown[scanner] or 0) < os.clock() then
						raid.shown[scanner] = os.clock() + 20
						N.send("RequestStartDraggingItem", body)
						task.wait(0.2)
						N.send("CheckFaceScan", scanner, body)
						local waited = os.clock()
						while not scanner:GetAttribute("Done") and os.clock() - waited < 6 do
							task.wait(0.2)
						end
						notes[#notes + 1] = ("scanner for %s shown a %s -> %s"):format(tostring(scanner:GetAttribute("ScanTarget")), body.Name, scanner:GetAttribute("Done") and "accepted" or "not yet")
						if scanner:GetAttribute("Done") then
							scannersLeft -= 1
						end
					end
				end
			end
			for _, circle in ipairs(CollectionService:GetTagged("AlienCropCircle")) do
				if circle:IsDescendantOf(ship) and not circle:GetAttribute("CropCircleComplete") then
					local wanted = circle:GetAttribute("AlienType") or "Alien"
					local placed = 0
					for _, body in ipairs(bodies[wanted] or {}) do
						if not raid.snapped[body] then
							raid.snapped[body] = true
							N.send("RequestStartDraggingItem", body)
							local result = N.ask("RequestCropCircleSnap", circle, body)
							if (type(result) == "table" and result.Success) or result == true then
								placed += 1
							end
						end
					end
					if placed > 0 then
						notes[#notes + 1] = ("pad: %d dead %s placed, complete=%s"):format(placed, wanted, tostring(circle:GetAttribute("CropCircleComplete")))
					end
				end
			end
			for _, thing in ipairs(ship:GetDescendants()) do
				local kind = thing:GetAttribute("Interaction")
				if (kind == "PrisonLever" or kind == "SawmillLever") and (raid.pulled[thing] or 0) < 1 then
					raid.pulled[thing] = 1
					N.send("RequestPullAlienPrisonLever", thing)
					notes[#notes + 1] = "pulled a prison lever"
				end
			end
		end
		-- Rooms wake when someone walks into them and their trigger zones are not visible from
		-- here, so every piece of floor in the ship is stood on in turn: a grid over the hull,
		-- keeping the points that really have ship floor just underneath.
		if not raid.stops then
			raid.stops = {}
			-- Every wide, flat part of the ship is a floor somewhere: stand on the middle of each.
			local seen = {}
			for _, part in ipairs(ship:GetDescendants()) do
				if part:IsA("BasePart") and part.Size.Y < 8 and part.Size.X > 14 and part.Size.Z > 14 and math.abs(part.CFrame.UpVector.Y) > 0.9 then
					local top = part.Position + Vector3.new(0, part.Size.Y / 2, 0)
					local key = ("%d,%d,%d"):format(top.X / 28, top.Y / 14, top.Z / 28)
					if not seen[key] then
						seen[key] = true
						raid.stops[#raid.stops + 1] = top
					end
				end
			end
			for _, thing in ipairs(ship:GetDescendants()) do
				if thing:IsA("Model") and (thing:GetAttribute("AlienDoor") or thing:HasTag("AlienCropCircle") or thing:GetAttribute("Interaction")) then
					raid.stops[#raid.stops + 1] = thing:GetPivot().Position
				end
			end
			-- Nearest the way in first, so rooms are woken in the order they are met.
			table.sort(raid.stops, function(a, b)
				return N.gap(a, centre) < N.gap(b, centre)
			end)
			log(("ALIEN RAID: %d places to stand on aboard"):format(#raid.stops))
		end
		local stops = raid.stops
		say("Alien ship", "going aboard")
		N.hover(centre + Vector3.new(0, 56, 0))
		task.wait(1.2)
		local started, idle = os.clock(), 0
		while N.alive_() and Config.N99Auto and os.clock() - started < 200 do
			N.refresh()
			if N.campAlarm then
				notes[#notes + 1] = "left to defend the camp"
				break
			end
			if World.health < World.maxHealth * 0.6 or (N.bailed and os.clock() - N.bailed < 3) then
				notes[#notes + 1] = ("left at %d health"):format(World.health)
				break
			end
			local pack = {}
			for _, foe in ipairs(N.enemies(600, centre)) do
				if not foe.monster and winnable(foe) then
					pack[#pack + 1] = foe
				end
			end
			if #pack > 0 then
				idle = 0
				raid.quiet = 0
				say("Alien ship", ("%d aliens aboard"):format(#pack))
				local mine = N.root().Position
				table.sort(pack, function(a, b)
					return N.gap(a.part.Position, mine) < N.gap(b.part.Position, mine)
				end)
				local near = {}
				for _, foe in ipairs(pack) do
					if N.gap(foe.part.Position, pack[1].part.Position) < 42 then
						near[#near + 1] = foe
					end
				end
				fought += #near
				fight(near)
				useBodies()
			else
				useBodies()
				idle += 1
				if idle > #stops + 2 then
					-- The whole ship walked and nothing woke.
					raid.quiet += 3
					break
				end
				-- Nobody about: stand where the next room begins, which is what wakes it.
				if #stops > 0 then
					raid.point = raid.point % #stops + 1
					local stop = stops[raid.point]
					say("Alien ship", ("looking into room %d of %d"):format(raid.point, #stops))
					N.hover(stop + Vector3.new(0, 4, 0))
					task.wait(0.7)
					if #N.enemies(600, centre) > 0 then
						notes[#notes + 1] = ("place %d woke %d aliens"):format(raid.point, #N.enemies(600, centre))
						N.hover(stop + Vector3.new(0, 50, 0))
						task.wait(0.3)
					end
				end
			end
		end
		local pack = { n = fought }
		N.refresh()
		local chestsShut = 0
		for _, item in ipairs(N.items()) do
			if item:GetAttribute("LootTable") and item.PrimaryPart and inShip(item.PrimaryPart.Position) and (item:GetAttribute("Locked") or not item:GetAttribute(tostring(localPlayer.UserId) .. "Opened")) then
				chestsShut += 1
			end
		end
		log(("ALIEN RAID visit %d: %s; aliens fought %d; scanners left %d; chests still shut %d; health %d -> %d"):format(raid.visits, #notes > 0 and table.concat(notes, ", ") or "nothing new", fought, scannersLeft, chestsShut, before, World.health))
		-- Home between visits, so the camp, the kids and the fire are never left for long.
		N.hover(N.firePosition() + Vector3.new(0, 60, 0))
		task.wait(0.6)
		Travel.jump(Travel.lastSafe and N.gap(Travel.lastSafe, N.firePosition()) < 200 and Travel.lastSafe or N.firePosition() + Vector3.new(7, 4, 0), 3)
		-- "Nothing woke" once is not the end (n99-83 stopped after the first room that way): the
		-- raid only counts as over when the whole ship has been walked several times in a row
		-- with nothing new, and it is looked in on less and less often meanwhile.
		if raid.quiet >= 15 or raid.visits >= 60 then
			raid.done = true
			log(("ALIEN RAID: stopping after %d visits with %d scanners and %d chests left; nothing more wakes up"):format(raid.visits, scannersLeft, chestsShut))
		end
		-- Camp life gets a turn between stays aboard.
		raid.after = os.clock() + (fought > 0 and 75 or math.min(150 + raid.quiet * 60, 900))
		return true
	end
	-- ── the Mother Tree: acorns carried to its root tips until three roots reach a pool ──
	-- Verified live (Day 745 run): each of the tree's three roots ends in a "TreeRootNode"; an
	-- Acorn that is really lying 4-60 studs from that node (the server checks where the acorn
	-- is, not the position sent) grows the root to it with RequestPlantAcorn. Fairy Springs
	-- still open carry a "TreeRootEnd". When the third root arrives the Mossy Chest loses its
	-- Locked attribute. Acorns are dropped by the fairy biome's Mossy Wolves.
	local mother = { after = 0, planted = 0, fails = 0 }
	N.mother = mother
	local function motherTree()
		if os.clock() < mother.after or Config.N99MotherTree == false or World.health < 70 then
			return false
		end
		local map = workspace:FindFirstChild("Map")
		local tree = map and map:FindFirstChild("Landmarks") and map.Landmarks:FindFirstChild("Fairy Tree")
		local chest
		for _, item in ipairs(N.items()) do
			if item.Name == "Mossy Chest" then
				chest = item
			end
		end
		if not tree or (chest and not chest:GetAttribute("Locked")) or mother.done then
			mother.after = os.clock() + 120
			return false
		end
		local CollectionService = game:GetService("CollectionService")
		local pools = {}
		for _, landmark in ipairs(map.Landmarks:GetChildren()) do
			local finish = landmark.Name == "Fairy Spring" and landmark:FindFirstChild("Functional") and landmark.Functional:FindFirstChild("TreeRootEnd")
			if finish then
				pools[#pools + 1] = N.pivot(finish)
			end
		end
		local node
		for _, candidate in ipairs(CollectionService:GetTagged("TreeRootNode")) do
			if candidate:IsDescendantOf(workspace) and not candidate:GetAttribute("NodeCooldown") then
				node = candidate
			end
		end
		local acorn
		for _, candidate in ipairs(CollectionService:GetTagged("Acorn")) do
			if candidate.Parent == workspace:FindFirstChild("Items") and candidate.PrimaryPart then
				acorn = candidate
				break
			end
		end
		local treeAt = N.pivot(tree)
		if not node or not acorn or #pools == 0 then
			-- Nothing to work with from here: look in on the tree now and then, from high up.
			if N.gap(N.root().Position, treeAt) > 300 and (mother.looked or 0) < os.clock() then
				mother.looked = os.clock() + 300
				say("Mother Tree", "looking in on the roots")
				N.hover(treeAt + Vector3.new(0, 70, 0))
				task.wait(2.5)
				return true
			end
			if not node and #pools <= 1 and chest and not chest:GetAttribute("Locked") then
				mother.done = true
			end
			mother.after = os.clock() + 45
			return false
		end
		local from = N.pivot(node)
		local goal, far
		for _, pool in ipairs(pools) do
			local gap = N.gap(pool, from)
			if not far or gap < far then
				goal, far = pool, gap
			end
		end
		local flat = Vector3.new(goal.X, from.Y, goal.Z) - from
		local reach = math.min(52, math.max(far - 1, 5))
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { map:FindFirstChild("Ground") }
		params.FilterType = Enum.RaycastFilterType.Include
		local aim = from + flat.Unit * reach
		local hit = workspace:Raycast(aim + Vector3.new(0, 80, 0), Vector3.new(0, -200, 0), params)
		local spot = hit and hit.Position or aim
		say("Mother Tree", ("acorn to a root %d studs short of its pool"):format(far))
		-- Always from 45 studs up: the wolves here killed a character that hovered at eight.
		N.hover(N.pivot(acorn) + Vector3.new(0, 45, 0))
		task.wait(0.8)
		N.send("RequestStartDraggingItem", acorn)
		local waited = os.clock()
		while acorn:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.5 do
			task.wait(0.05)
		end
		N.hover(spot + Vector3.new(0, 45, 0))
		task.wait(0.9)
		if acorn.Parent and acorn.PrimaryPart then
			acorn:PivotTo(CFrame.new(spot + Vector3.new(0, 1.5, 0)))
		end
		task.wait(0.7)
		local at = N.pivot(acorn)
		local home = acorn.Parent
		pcall(function()
			acorn.Parent = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
		end)
		local result = N.ask("RequestPlantAcorn", acorn, at)
		local ok = type(result) == "table" and result.Success
		if ok then
			mother.planted += 1
			mother.fails = 0
		else
			mother.fails += 1
			pcall(function()
				acorn.Parent = home
			end)
		end
		task.wait(2)
		local locked = chest and chest:GetAttribute("Locked")
		log(("MOTHER TREE: acorn %d studs from the root tip, %d from its pool -> %s; %d planted, %d pools still open, chest %s"):format(N.gap(at, from), far, ok and "root grew" or "refused", mother.planted, #pools, chest and (locked and "locked" or "UNLOCKED") or "not in view"))
		mother.after = os.clock() + (ok and 1 or math.min(30 * mother.fails, 300))
		return true
	end
	-- ── the tree farm: saplings planted in one patch by the camp, felled all at once ──
	-- Verified live: RequestPlantItem(sapling, groundPosition) works from any distance and at any
	-- spacing (1.5 studs was accepted), the sapling shows in workspace.Particles as Sapling1..3 and
	-- is a 50-health "Small Tree" in Map.Foliage at the next daybreak (about four minutes). One
	-- patch 30 studs across keeps every tree inside one swing position's reach.
	local farm = { after = 0, spots = nil, level = nil, planted = 0, harvested = 0 }
	N.farm = farm
	local function farmGround(position)
		local map = workspace:FindFirstChild("Map")
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { map and map:FindFirstChild("Ground"), map and map:FindFirstChild("Snow") }
		params.FilterType = Enum.RaycastFilterType.Include
		params.IgnoreWater = true
		local hit = workspace:Raycast(position + Vector3.new(0, 40, 0), Vector3.new(0, -95, 0), params)
		if hit and hit.Material == Enum.Material.Grass then
			return hit.Position
		end
		return nil
	end
	local function farmLayout()
		if farm.spots and farm.level == World.level then
			return farm.spots
		end
		local fire = N.firePosition()
		local zone = (tonumber(N.camp():GetAttribute("OuterZoneSize")) or 130)
		-- Outside the building ring, with room for the ring to grow once more.
		local out = math.max((zone + 14) / 2 + 40, 95)
		local big = {}
		local map = workspace:FindFirstChild("Map")
		for _, tree in ipairs(map and map:FindFirstChild("Foliage") and map.Foliage:GetChildren() or {}) do
			if tree.Name:find("TreeBig", 1, true) or tree.Name:find("Stone", 1, true) then
				big[#big + 1] = N.pivot(tree)
			end
		end
		local want = math.clamp(tonumber(Config.N99FarmTrees) or 80, 10, 150)
		local best, bestSpots = nil, {}
		for step = 0, 11 do
			local angle = step * math.pi / 6
			local centre = fire + Vector3.new(math.cos(angle) * out, 0, math.sin(angle) * out)
			local spots = {}
			for x = -28, 28, 4 do
				for z = -28, 28, 4 do
					if x * x + z * z <= 28 * 28 then
						local ground = farmGround(centre + Vector3.new(x, 0, z))
						local clear = ground ~= nil and safe(ground)
						if clear then
							for _, other in ipairs(big) do
								if (Vector3.new(other.X, ground.Y, other.Z) - ground).Magnitude < 5 then
									clear = false
									break
								end
							end
						end
						if clear then
							spots[#spots + 1] = ground
						end
					end
				end
			end
			if #spots > #bestSpots then
				best, bestSpots = centre, spots
			end
		end
		table.sort(bestSpots, function(a, b)
			return N.gap(a, best) < N.gap(b, best)
		end)
		while #bestSpots > want do
			table.remove(bestSpots)
		end
		farm.spots, farm.centre, farm.level = bestSpots, best, World.level
		log(("FARM laid out: %d planting spots, 4 studs apart, centred %d studs from the fire"):format(#bestSpots, best and N.gap(best, fire) or 0))
		return bestSpots
	end
	---What stands on each spot: "tree", "sapling" or nothing.
	local function farmState()
		local spots = farmLayout()
		local taken = {}
		local map = workspace:FindFirstChild("Map")
		local function mark(model, what)
			local at = N.pivot(model)
			for index, spot in ipairs(spots) do
				if math.abs(at.X - spot.X) < 1.6 and math.abs(at.Z - spot.Z) < 1.6 then
					taken[index] = what
					return
				end
			end
		end
		for _, model in ipairs(workspace:FindFirstChild("Particles") and workspace.Particles:GetChildren() or {}) do
			if model.Name:find("^Sapling") then
				mark(model, "sapling")
			end
		end
		local trees = 0
		for _, model in ipairs(map and map:FindFirstChild("Foliage") and map.Foliage:GetChildren() or {}) do
			if model.Name == "Small Tree" and farm.centre and N.gap(N.pivot(model), farm.centre) < 34 then
				trees += 1
				mark(model, "tree")
			end
		end
		return spots, taken, trees
	end
	local function treeFarm()
		if Config.N99TreeFarm == false or os.clock() < farm.after or not N.firePosition() then
			return false
		end
		local spots, taken, trees = farmState()
		if #spots == 0 then
			farm.after = os.clock() + 300
			return false
		end
		-- Harvest: everything grown, in one go from the middle of the patch.
		if trees >= math.min(6, #spots) and N.bestTool("tree") then
			say("Tree farm", ("felling %d grown trees"):format(trees))
			if clearAround(farm.centre) then
				return true
			end
			Travel.jump(farm.centre, 6)
			local before = N.stats.trees
			local rounds = 0
			while rounds < 4 and chop(nil, false, 60) do
				rounds += 1
				local _, _, left = farmState()
				if left == 0 then
					break
				end
			end
			farm.harvested += N.stats.trees - before
			log(("FARM harvest: %d trees felled (%d so far this session), wood %s"):format(N.stats.trees - before, farm.harvested, tostring(World.wood)))
			farm.pendingPlant = os.clock() + 1.5
			farm.tried = {}
			return true
		end
		-- Plant: every empty spot gets a sapling, nearest loose saplings first.
		local empty = {}
		for index, spot in ipairs(spots) do
			if not taken[index] and (farm.tried == nil or (farm.tried[index] or 0) < os.clock()) then
				empty[#empty + 1] = index
			end
		end
		-- Enough wood lying about already: no point growing more until it is used.
		local loose = 0
		for _, item in ipairs(N.items()) do
			if item.Name == "Log" then
				loose += 1
			end
		end
		if loose > 400 then
			farm.after = os.clock() + 60
			return false
		end
		if #empty == 0 or (farm.pendingPlant and os.clock() < farm.pendingPlant) then
			farm.after = os.clock() + 8
			return false
		end
		local saplings = {}
		for _, item in ipairs(N.items()) do
			if (item.Name == "Sapling" or item.Name == "Fairy Sapling") and item.PrimaryPart and not item:GetAttribute("Locked") then
				saplings[#saplings + 1] = item
			end
		end
		if #saplings == 0 then
			farm.after = os.clock() + 60
			return false
		end
		table.sort(saplings, function(a, b)
			return N.gap(a.PrimaryPart.Position, farm.centre) < N.gap(b.PrimaryPart.Position, farm.centre)
		end)
		say("Tree farm", ("planting %d saplings"):format(math.min(#empty, #saplings)))
		farm.tried = farm.tried or {}
		local done, refused = 0, 0
		local storage = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
		for order = 1, math.min(#empty, #saplings, 40) do
			local index, sapling = empty[order], saplings[order]
			local home = sapling.Parent
			pcall(function()
				sapling.Parent = storage
			end)
			local result = N.ask("RequestPlantItem", sapling, spots[index])
			if type(result) == "table" and result.Success then
				done += 1
				-- A fresh sapling takes up to a minute to show up; the spot is spoken for until harvest.
				farm.tried[index] = os.clock() + 420
			else
				refused += 1
				farm.tried[index] = os.clock() + 600
				pcall(function()
					sapling.Parent = home
				end)
			end
		end
		farm.planted += done
		farm.after = os.clock() + 3
		log(("FARM planted %d saplings (%d refused), %d of %d spots still empty, %d loose saplings left"):format(done, refused, #empty - done, #spots, #saplings - done))
		return done > 0
	end
	-- ── looking after befriended kids: their needs, their beds and their jobs ──
	-- Verified live: a Bandage clears NeedsBandage (+100 friendship), holding "Make Bed" on the
	-- sleeping bag in the kid's tent clears NeedsSleep, SelectKidTask changes the job. A kid with
	-- any need (or under a quarter hunger) is "sad". Weapons handed over are looked at and dropped
	-- again with nothing gained, so none are given.
	local KID_NEEDS = { "NeedsBandage", "NeedsSleep", "NeedsCake", "NeedsFire" }
	local BEST_TASK = {
		DinoKid = { { "Campfire", 3 } },
		KrakenKid = { { "BetterFish", 3 } },
		KoalaKid = { { "Scrapper", 5 } },
		-- Squid Kid cooks to his tent, not into the pot: left on the pot he drops whatever he
		-- has cooked into it and every recipe comes out Stew (a Cake meant for Dino Kid's
		-- Carrot Cake went that way). The pot is filled by the planner, by recipe.
		SquidKid = { { "Tent", 1 } },
	}
	local needAfter, needTried = 0, {}
	---Hands `item` to `kid` from right beside it. True when the server took it.
	local function handOver(kid, item)
		local waitFree = os.clock()
		while kid:GetAttribute("HoldingItem") and os.clock() - waitFree < 6 do
			task.wait(0.2)
		end
		if item.Parent == workspace:FindFirstChild("Items") then
			if N.away(item) > 50 then
				Travel.jump(item.PrimaryPart.Position, 10)
			end
			N.send("RequestStartDraggingItem", item)
			local waited = os.clock()
			while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.2 do
				task.wait(0.05)
			end
		end
		local where = N.pivot(kid)
		Travel.jump(where, 8)
		if item.Parent == workspace:FindFirstChild("Items") and item.PrimaryPart then
			item:PivotTo(CFrame.new(where + Vector3.new(2, 2, 0)))
			task.wait(0.4)
		end
		local home = item.Parent
		pcall(function()
			item.Parent = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
		end)
		local result = N.ask("AttemptGiveKidItem", kid, item)
		local ok = type(result) == "table" and result.Success
		if not ok then
			task.wait(0.5)
			pcall(function()
				if home and item.Parent ~= home then
					item.Parent = home
				end
			end)
		end
		return ok
	end
	local function kidCare()
		if not Config.N99Kids or os.clock() < needAfter or (tonumber(workspace:GetAttribute("CultistsAtFire")) or 0) > 0 then
			return false
		end
		local folder = workspace:FindFirstChild("Characters")
		for _, kid in ipairs(folder and folder:GetChildren() or {}) do
			local id = kid:GetAttribute("KidId")
			if id and kid:GetAttribute("Friending") then
				local title = tostring(kid:GetAttribute("PingName"))
				-- The most useful job this kid's level allows.
				local level = tonumber(kid:GetAttribute("FriendLevel")) or 1
				for _, option in ipairs(BEST_TASK[id] or {}) do
					local built = option[3] == nil or (workspace:FindFirstChild("Structures") and workspace.Structures:FindFirstChild(option[3]) ~= nil)
					if built and level >= option[2] and kid:GetAttribute("SelectedTask") ~= option[1] and (needTried[id .. option[1]] or 0) < os.clock() then
						needTried[id .. option[1]] = os.clock() + 120
						N.send("SelectKidTask", kid, option[1])
						task.wait(1)
						log(("KID %s (level %d): job set to %s -> now %s"):format(title, level, option[1], tostring(kid:GetAttribute("SelectedTask"))))
					end
				end
				for _, need in ipairs(KID_NEEDS) do
					local key = id .. need
					if kid:GetAttribute(need) and (needTried[key] or 0) < os.clock() then
						needTried[key] = os.clock() + 45
						if need == "NeedsSleep" then
							local bag
							for _, structure in ipairs(workspace:FindFirstChild("Structures") and workspace.Structures:GetChildren() or {}) do
								if structure.Name:find("^Tent" .. id) and structure:FindFirstChild("Sleeping Bag") then
									bag = structure["Sleeping Bag"]
								end
							end
							local prompt = bag and bag:FindFirstChildWhichIsA("ProximityPrompt", true)
							if not prompt then
								log(("KID %s is sleepy but its tent has no bed to make"):format(title))
							else
								say("Making bed", "for " .. title)
								local spot = N.pivot(bag) + Vector3.new(0, 3, 3)
								Travel.jump(spot, 4)
								pcall(fireproximityprompt, prompt)
								pcall(function()
									prompt:InputHoldBegin()
								end)
								local started = os.clock()
								while kid:GetAttribute(need) and os.clock() - started < 10 do
									if N.away(bag) > 9 then
										Travel.jump(spot, 4)
									end
									task.wait(0.2)
								end
								pcall(function()
									prompt:InputHoldEnd()
								end)
								log(("KID %s: made the bed in %.1fs -> %s"):format(title, os.clock() - started, kid:GetAttribute(need) and "still sleepy (will try again)" or "no longer sleepy"))
							end
							return true
						elseif need == "NeedsFire" then
							log(("KID %s is freezing: fire %d/%d level %d"):format(title, World.fuel or 0, World.fuelTarget or 0, World.level or 0))
						else
							local wanted = need == "NeedsBandage" and "Bandage" or "Cake"
							local item
							for _, candidate in ipairs(N.items()) do
								if candidate.Name == wanted and candidate.PrimaryPart and not candidate:GetAttribute("Locked") then
									item = candidate
									break
								end
							end
							-- Measured (Day 1346): a MedKit handed to Koala Kid answered Success and
							-- cleared NeedsBandage, and 19 MedKits lay about the map unused while the
							-- Tool Smith turned every further bandage down (RejectExtra("Bandage")).
							if not item and wanted == "Bandage" then
								for _, candidate in ipairs(N.items()) do
									if candidate.Name == "MedKit" and candidate.PrimaryPart and not candidate:GetAttribute("Locked") and candidate:GetAttribute("Owner") == nil then
										item = candidate
										break
									end
								end
								if item then
									wanted = "MedKit"
								end
							end
							if not item and wanted == "Bandage" then
								-- My own spare, but never the last two.
								local mine, kits = {}, 0
								for _, tool in ipairs(N.inventory()) do
									if tool.Name == "Bandage" then
										mine[#mine + 1] = tool
									elseif tool.Name == "MedKit" then
										kits += 1
									end
								end
								item = #mine + kits > 2 and mine[1] or nil
								if not item and kits > 2 then
									for _, tool in ipairs(N.inventory()) do
										if tool.Name == "MedKit" then
											item, wanted = tool, "MedKit"
											break
										end
									end
								end
								-- The Tool Smith sells them from any distance and coins pile up unused
								-- (3,150 in hand while two kids asked for a bandage all day).
								local coins = tonumber(localPlayer:GetAttribute("Coins")) or 0
								if not item and Config.N99Shops ~= false and coins >= 400 and os.clock() > (N.bandageRefused or 0) then
									say("Kid care", ("buying a Bandage for %s"):format(title))
									local had = #mine
									N.send("RequestPurchaseExtra", "Bandage")
									local deadline = os.clock() + 4
									while os.clock() < deadline and not item do
										task.wait(0.2)
										local now = {}
										for _, tool in ipairs(N.inventory()) do
											if tool.Name == "Bandage" then
												now[#now + 1] = tool
											end
										end
										if #now > had then
											item = now[#now]
										end
									end
									log(("KID %s: bought a Bandage for it: %s; coins %d -> %s"):format(title, item and "received" or "NOT received", coins, tostring(localPlayer:GetAttribute("Coins"))))
									if not item then
										-- the smith has stopped selling them: not asked again for half an hour
										N.bandageRefused = os.clock() + 1800
									end
								end
							end
							if not item then
								log(("KID %s needs a %s and there is none to give"):format(title, wanted))
							else
								say("Kid care", ("%s for %s"):format(wanted, title))
								local xp = tonumber(kid:GetAttribute("FriendXP")) or 0
								local ok = handOver(kid, item)
								local waited = os.clock()
								while ok and kid:GetAttribute(need) and os.clock() - waited < 6 do
									task.wait(0.2)
								end
								log(("KID %s: gave %s (%s) -> %s, friendship %d -> %s (level %s)"):format(title, wanted, ok and "taken" or "refused", kid:GetAttribute(need) and "need still there" or "need met", xp, tostring(kid:GetAttribute("FriendXP")), tostring(kid:GetAttribute("FriendLevel"))))
								return true
							end
						end
					end
				end
			end
		end
		needAfter = os.clock() + 5
		return false
	end
	-- ── where each kid is: a kid that leaves the world is written down with where it went ──
	-- (In the 06:38 run Koala Kid was gone from workspace.Characters after its level-5 job
	-- began and the status dropped to 3/4; this records what really happens to a kid.)
	do
		local watched = {}
		N.kidsAway = {}
		N.loop("kidwatch", 2, function()
			if LOBBY then
				return
			end
			local folder = workspace:FindFirstChild("Characters")
			for _, model in ipairs(folder and folder:GetChildren() or {}) do
				local id = model:GetAttribute("KidId")
				-- The same model comes back when a carried kid is set down, so "back" is
				-- checked on every pass, not only the first time a model is seen.
				if id and N.kidsAway[id] then
					log(("KID WATCH: %s is back in the world after %.0fs (task %s, working %s)"):format(tostring(model:GetAttribute("PingName") or id), os.clock() - N.kidsAway[id].at, tostring(model:GetAttribute("SelectedTask")), tostring(model:GetAttribute("Working"))))
					N.kidsAway[id] = nil
				end
				if id and not watched[model] then
					watched[model] = true
					local title = tostring(model:GetAttribute("PingName") or id)
					model.AncestryChanged:Connect(function(_, parent)
						if model.Parent ~= folder and not N.kidsAway[id] then
							local attrs = {}
							for key, value in pairs(model:GetAttributes()) do
								if key == "SelectedTask" or key == "Working" or key == "Friending" or key == "Rescued" or key == "Hunger" or key:find("Need") or key == "Health" then
									attrs[#attrs + 1] = key .. "=" .. tostring(value)
								end
							end
							N.kidsAway[id] = { at = os.clock(), title = title, rescued = model:GetAttribute("Rescued"), friend = model:GetAttribute("Friending") }
							local hum = model:FindFirstChildOfClass("Humanoid")
							local where = N.pivot(model)
							log(("KID WATCH: %s LEFT the world -> parent %s; %s; humanoid health %s; last seen %d studs from the fire"):format(title, tostring(parent and parent:GetFullName() or "nil (destroyed or streamed out)"), table.concat(attrs, ", "), tostring(hum and hum.Health), where and N.gap(where, N.firePosition()) or -1))
						end
					end)
				end
			end
		end)
	end
	-- ── befriended kids have to be fed: hand each hungry one the most filling food at camp ──
	-- Each kid says something when it is handed food ("so good!!", "carrots are ok...",
	-- "Gross... raw food" - and raw food takes hunger AWAY). What every kid said about every
	-- food, and what it really did to its hunger, is written down and kept between runs, and
	-- each kid is handed what it has liked best.
	local feedAfter = 0
	local TASTE_FILE = "NinetyNineNights/kidtaste.json"
	local HttpService = game:GetService("HttpService")
	if not getgenv().N99KidTaste then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(readfile(TASTE_FILE))
		end)
		getgenv().N99KidTaste = ok and type(data) == "table" and data or {}
	end
	N.kidTaste = getgenv().N99KidTaste
	N.kidSaid = {}
	do
		local remote = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvents")
		remote = remote and remote:FindFirstChild("KidChatMessage")
		if remote then
			table.insert(N.connections, remote.OnClientEvent:Connect(function(kid, text)
				if typeof(kid) == "Instance" and type(text) == "string" then
					N.kidSaid[kid] = { text = text, at = os.clock() }
				end
			end))
		end
	end
	local KID_HINT = { DinoKid = "Carrot Cake", KrakenKid = "Salmon", KoalaKid = "Strawberr" }
	---How a kid's words rate the food: 2 loved, 1 liked, -1 only "ok", -2 hated.
	local function mood(text)
		text = string.lower(text or "")
		if text:find("gross") or text:find("yuck") or text:find("eww") or text:find("hate") or text:find("disgust") or text:find("raw") then
			return -2
		end
		if text:find(" ok") or text:find("okay") or text:find("meh") or text:find("fine") or text:find("i guess") or text:find("not my") then
			return -1
		end
		if text:find("so good") or text:find("love") or text:find("favo") or text:find("best") or text:find("delicious") then
			return 2
		end
		if text ~= "" then
			return 1
		end
		return 0
	end
	local function tasteOf(kid, food)
		local id = tostring(kid:GetAttribute("KidId"))
		N.kidTaste[id] = N.kidTaste[id] or {}
		return N.kidTaste[id][food], N.kidTaste[id]
	end
	local foodCount = {}
	---The kid a food is kept for: the one who called it a favourite, or is reported to.
	local function keptFor(name)
		for id, book in pairs(N.kidTaste) do
			local known = book[name]
			if type(known) == "table" and (known.fav or (known.said and string.lower(known.said):find("favo"))) then
				return id
			end
		end
		for id, hint in pairs(KID_HINT) do
			local known = N.kidTaste[id] and N.kidTaste[id][name]
			-- kept for the hinted kid until that kid has tried it and not called it a favourite
			if name:find(hint, 1, true) and not (known and (known.n or 0) > 0) then
				return id
			end
		end
		return nil
	end
	---How much this kid should want this food; nil when it should never get it.
	N.keptFor = keptFor
	local function appetite(kid, item)
		local restores = tonumber(item:GetAttribute("RestoreHunger")) or 0
		local owner = keptFor(item.Name)
		-- One kid's favourite is still food for the others when there is plenty of it, or when
		-- they are starving: three kids sat at 0 for hours beside 41 Cooked Salmon "kept for"
		-- Kraken Kid.
		if owner and owner ~= tostring(kid:GetAttribute("KidId")) and ((foodCount[item.Name] or 0) > 10 or (tonumber(kid:GetAttribute("Hunger")) or 100) < 40) then
			owner = nil
		end
		if owner and owner ~= tostring(kid:GetAttribute("KidId")) then
			-- ...unless there is a heap of it and this kid, whose own favourite is still
			-- unknown, has never had a taste (127 strawberries lay about untried by Squid Kid).
			local mine = N.kidTaste[tostring(kid:GetAttribute("KidId"))] or {}
			local hasFav = false
			for _, entry in pairs(mine) do
				if type(entry) == "table" and entry.fav then
					hasFav = true
					break
				end
			end
			if hasFav or (mine[item.Name] and (mine[item.Name].n or 0) > 0) or (foodCount[item.Name] or 0) < 20 then
				return nil
			end
			return restores * 2 + 260
		end
		local known = tasteOf(kid, item.Name)
		if known and known.refused and os.clock() - known.refused < 180 and os.clock() >= known.refused then
			return nil
		end
		if getgenv().N99TasteKeep and getgenv().N99TasteKeep[item.Name] and (KID_HINT[tostring(kid:GetAttribute("KidId"))] or (known and (known.n or 0) > 0)) then
			-- cooked for a kid whose favourite is unknown: not for the others, and once is enough
			return nil
		end
		if known and known.n > 0 then
			-- Pumpkins are for taming once a kid has had its one taste.
			if item.Name == "Pumpkin" and not known.fav then
				return nil
			end
			if known.mood <= -2 or (known.gain <= 0 and known.n >= 2) or (known.gain <= 0 and os.clock() - (known.at or 0) < 120) then
				return nil
			end
			-- A favourite fills far more than its label (Koala Kid's 10-point Strawberry gave
			-- +68, Kraken Kid's 34-point Cooked Salmon +68) and is what the kid is given
			-- whenever there is one.
			if (known.said and string.lower(known.said):find("favo")) or (restores > 0 and known.gain >= restores * 1.8) then
				known.fav = true
			end
			return known.gain + known.mood * 15 + (known.fav and 150 or 0)
		end
		-- Never tried on this kid: raw food is "gross" to every kid heard so far.
		if item:GetAttribute("Cookable") then
			return nil
		end
		-- A kid whose favourite is still unknown tries everything new before the usual.
		local _, book = tasteOf(kid, item.Name)
		local hasFavourite = false
		for _, entry in pairs(book) do
			if type(entry) == "table" and entry.fav then
				hasFavourite = true
				break
			end
		end
		if not hasFavourite and not KID_HINT[tostring(kid:GetAttribute("KidId"))] then
			return restores * 2 + 260
		end
		-- What players report as favourites goes to the front of the queue to be confirmed.
		local hint = KID_HINT[tostring(kid:GetAttribute("KidId"))]
		if hint and item.Name:find(hint, 1, true) then
			return restores * 2 + 300
		end
		-- Untried food gets one go ahead of the usual, so every kid's word on every food is heard.
		return restores * 2 + 25
	end
	local function feedKids()
		if not Config.N99Kids or os.clock() < feedAfter or (tonumber(workspace:GetAttribute("CultistsAtFire")) or 0) > 0 then
			return false
		end
		local cakeWanted = false
		for _, model in ipairs(workspace:FindFirstChild("Characters") and workspace.Characters:GetChildren() or {}) do
			if model:GetAttribute("KidId") and model:GetAttribute("NeedsCake") then
				cakeWanted = true
			end
		end
		table.clear(foodCount)
		for _, item in ipairs(N.items()) do
			if item:GetAttribute("RestoreHunger") then
				foodCount[item.Name] = (foodCount[item.Name] or 0) + 1
			end
		end
		local folder = workspace:FindFirstChild("Characters")
		for _, kid in ipairs(folder and folder:GetChildren() or {}) do
			local hunger = kid:GetAttribute("KidId") and kid:GetAttribute("Friending") and tonumber(kid:GetAttribute("Hunger"))
			-- A kid whose favourite is still unknown is offered new things long before it is
			-- hungry (it only gets hungry every five minutes; the words come with any bite).
			local exploring = false
			if hunger and hunger >= 135 and hunger < 185 and not KID_HINT[tostring(kid:GetAttribute("KidId"))] then
				exploring = true
				for _, entry in pairs(N.kidTaste[tostring(kid:GetAttribute("KidId"))] or {}) do
					if type(entry) == "table" and entry.fav then
						exploring = false
						break
					end
				end
			end
			if hunger and (hunger < 135 or exploring) and not kid:GetAttribute("HoldingItem") then
				local where = N.pivot(kid)
				local food, worth
				for _, item in ipairs(N.items()) do
					local restores = tonumber(item:GetAttribute("RestoreHunger"))
					-- A food this kid has never been handed is fetched from anywhere and tried once,
					-- whatever its label says: a favourite fills double ("MY FAVOURITE!!!!!!!",
					-- Kraken Kid, Cooked Salmon: +68 where the others get +34).
					local tasted = restores and tasteOf(kid, item.Name)
					local untried = restores and not item:GetAttribute("Cookable") and (tasted or { n = 0 }).n == 0
					-- a favourite is fetched from wherever it lies, whatever its label
					local favoured = tasted and (tasted.n or 0) > 0 and (tasted.fav or (restores > 0 and (tasted.gain or 0) >= restores * 1.8))
					untried = untried or favoured
					if exploring and not (restores and not item:GetAttribute("Cookable") and (tasted or { n = 0 }).n == 0) then
						-- not hungry: only something never tasted is worth the trip
						restores = nil
					end
					-- A plain Cake is what kids ask for by name, so it is normally left alone; but a
					-- kid whose favourite is still unknown gets one taste of it (players report
					-- Squid Kid's favourite is something found in the world), unless a kid is
					-- asking for cake right now.
					local cakeTaste = item.Name == "Cake" and untried and not favoured and not cakeWanted and not KID_HINT[tostring(kid:GetAttribute("KidId"))]
					if cakeTaste then
						for _, entry in pairs(N.kidTaste[tostring(kid:GetAttribute("KidId"))] or {}) do
							if type(entry) == "table" and entry.fav then
								cakeTaste = false
								break
							end
						end
					end
					if restores and (item.Name ~= "Cake" or cakeTaste or (tasted and tasted.fav)) and (restores >= 20 or hunger < 70 or untried) and item.PrimaryPart and not item:GetAttribute("Locked") and (N.gap(item.PrimaryPart.Position, where) < 150 or ((untried or favoured) and inRange(item.PrimaryPart.Position) and safe(item.PrimaryPart.Position))) then
						-- What this kid has liked best and been filled most by; untried food by its label.
						local score = appetite(kid, item)
						if score and (not worth or score > worth) then
							food, worth = item, score
						end
					end
				end
				if not food then
					if hunger < 70 and os.clock() > (N.noFoodSaid or 0) then
						-- (said once a minute; the other kids are still looked at: this used to
						-- end the round, so one kid nothing suited starved all four)
						N.noFoodSaid = os.clock() + 60
						log(("FEED: %s is at %d hunger and there is no food near the camp to give"):format(tostring(kid:GetAttribute("PingName")), hunger))
					end
					-- Only snacks about: wait for the cooking to catch up unless the kid is really hungry.
					continue
				end
				say("Feeding", ("%s (%d hunger) with %s"):format(tostring(kid:GetAttribute("PingName")), hunger, food.Name))
				local name = food.Name
				local labelWorth = food:GetAttribute("RestoreHunger")
				if N.away(food) > 50 then
					Travel.jump(food.PrimaryPart.Position, 10)
				end
				N.send("RequestStartDraggingItem", food)
				local waited = os.clock()
				while food.Parent and food:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.2 do
					task.wait(0.05)
				end
				where = N.pivot(kid)
				Travel.jump(where, 8)
				if food.Parent and food.PrimaryPart then
					food:PivotTo(CFrame.new(where + Vector3.new(2, 2, 0)))
					task.wait(0.4)
				end
				local home = food.Parent
				pcall(function()
					food.Parent = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
				end)
				local result = N.ask("AttemptGiveKidItem", kid, food)
				local ok = type(result) == "table" and result.Success
				if not ok then
					task.wait(0.5)
					pcall(function()
						if home and food.Parent ~= home then
							food.Parent = home
						end
					end)
				end
				-- Fed only when the kid's hunger really went up.
				local fed = os.clock()
				while ok and (tonumber(kid:GetAttribute("Hunger")) or 0) <= hunger and os.clock() - fed < 8 do
					task.wait(0.2)
				end
				local now = tonumber(kid:GetAttribute("Hunger")) or 0
				-- Its words arrive with the bite; a moment for them.
				local heard = os.clock()
				while ok and not (N.kidSaid[kid] and N.kidSaid[kid].at >= fed - 1) and os.clock() - heard < 1.5 do
					task.wait(0.1)
				end
				local said = ok and N.kidSaid[kid] and N.kidSaid[kid].at >= fed - 1 and N.kidSaid[kid].text or nil
				local known, book = tasteOf(kid, name)
				known = known or { n = 0, gain = 0, mood = 0 }
				book[name] = known
				local gain = now - hunger
				if now >= 199 and gain > 0 then
					-- Filled to the brim: the real worth is at least the label (a Stew is 100).
					gain = math.max(gain, tonumber(labelWorth) or 0)
				end
				-- Only a bite that was taken says anything about taste; a hand-over the server
				-- turned down is just tried again later.
				if ok then
					known.gain = (known.gain * known.n + gain) / (known.n + 1)
					known.n += 1
					known.at = os.clock()
				else
					known.refused = os.clock()
				end
				if said then
					-- The glad phrases vary bite to bite, so liking is their average; a complaint
					-- ("gross", "ok...") is taken at its word at once.
					local felt = mood(said)
					known.heard = (known.heard or 0) + 1
					known.mood = felt < 0 and felt or ((known.mood or 0) < 0 and felt or ((known.mood or 0) * (known.heard - 1) + felt) / known.heard)
					known.said = said
				end
				pcall(function()
					writefile(TASTE_FILE, HttpService:JSONEncode(N.kidTaste))
				end)
				feedAfter = os.clock() + 2
				log(("FEED %s with %s: %s, hunger %d -> %d, said %s (liking %.1f, usual gain %.0f over %d)"):format(tostring(kid:GetAttribute("PingName")), name, ok and "taken" or "refused", hunger, now, said and ('"' .. said .. '"') or "nothing", known.mood, known.gain, known.n))
				return true
			end
		end
		feedAfter = os.clock() + 10
		return false
	end
	-- ── a taste of everything: while a kid's favourite is unknown, one piece of each raw
	-- thing nobody has cooked yet (ribs, frog legs, the odd fish) is put on the fire so the
	-- kid can be handed it. ──
	getgenv().N99TasteKeep = getgenv().N99TasteKeep or {}
	getgenv().N99TasteCooked = getgenv().N99TasteCooked or {}
	local tasteCookAfter, tasteCooked = 0, getgenv().N99TasteCooked
	local function tasteCook()
		if os.clock() < tasteCookAfter or World.fuel <= 0 or N.campAlarm then
			return false
		end
		tasteCookAfter = os.clock() + 45
		local folder = workspace:FindFirstChild("Characters")
		local wanting = {}
		for _, kid in ipairs(folder and folder:GetChildren() or {}) do
			local id = kid:GetAttribute("KidId")
			if id and kid:GetAttribute("Friending") then
				local book, hasFav = N.kidTaste[tostring(id)] or {}, false
				for _, entry in pairs(book) do
					if type(entry) == "table" and entry.fav then
						hasFav = true
						break
					end
				end
				if not hasFav and not KID_HINT[tostring(id)] then
					wanting[#wanting + 1] = book
				end
			end
		end
		if #wanting == 0 then
			tasteCookAfter = os.clock() + 300
			return false
		end
		local lying, raws = {}, {}
		for _, item in ipairs(N.items()) do
			lying[item.Name] = true
			if item:GetAttribute("Cookable") and item:GetAttribute("RestoreHunger") and item.PrimaryPart and not item:GetAttribute("Locked") and item:GetAttribute("Owner") == nil and inRange(item.PrimaryPart.Position) then
				raws[item.Name] = raws[item.Name] or item
			end
		end
		for name, item in pairs(raws) do
			local cooked = "Cooked " .. name
			local untried = false
			for _, book in ipairs(wanting) do
				if not (book[cooked] and (book[cooked].n or 0) > 0) then
					untried = true
				end
			end
			if untried and not lying[cooked] and not (tasteCooked[name] and os.clock() - tasteCooked[name] < 600) and safe(item.PrimaryPart.Position) then
				tasteCooked[name] = os.clock()
				getgenv().N99TasteKeep[cooked] = true
				say("Cooking", ("one %s for a kid to try"):format(name))
				if N.away(item) > 45 then
					N.hover(item.PrimaryPart.Position + Vector3.new(0, 9, 0))
					task.wait(0.35)
				end
				N.send("RequestStartDraggingItem", item)
				local held = os.clock()
				while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - held < 1.2 do
					task.wait(0.05)
				end
				local fire = N.firePosition()
				N.hover(fire + Vector3.new(9, 8, 0))
				task.wait(0.4)
				if item.Parent and item.PrimaryPart then
					item:PivotTo(CFrame.new(fire + Vector3.new(11, 5, 0)))
					task.wait(0.3)
				end
				local ok = item.Parent and Act.cook(item)
				N.land()
				log(("TASTE: put one %s on the fire for a kid to try: %s"):format(name, ok and "cooking" or "not taken"))
				return true
			end
		end
		return false
	end
	-- ── the crock pot: three ingredients in, one prepared meal out eleven seconds later.
	-- Verified live: RequestCrockpotItem:InvokeServer(pot, item) with the item un-parented
	-- works from 814 studs; three Carrots (10 hunger each) came out as a Stew worth 100, and
	-- Squid Kid took it ("so good!!"). The server turns down every other request made in a
	-- hurry, so each ingredient is offered again after a pause. Which three things make which
	-- meal is written down (crock.json) and the most filling known recipe is cooked; a mix
	-- never tried is tried once. ──
	local potAfter = 0
	if not getgenv().N99Crock then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(readfile("NinetyNineNights/crock.json"))
		end)
		getgenv().N99Crock = ok and type(data) == "table" and data or {}
	end
	N.crock = getgenv().N99Crock
	-- A Carrot Cake is only ever Cake + Carrot + Carrot; anything else written down as one
	-- was a mislabelled pot.
	for key, entry in pairs(N.crock) do
		if type(entry) == "table" and entry.meal == "Carrot Cake" and key ~= "Cake + Carrot + Carrot" then
			N.crock[key] = nil
		end
	end
	local potPending
	getgenv().N99PotRefused = getgenv().N99PotRefused or {}
	local potRefused = getgenv().N99PotRefused
	local POT_NO = { Cake = true, ["Cooked Salmon"] = true }
	for _, name in ipairs({ "Stew", "Berry", "Chilli", "Hearty Stew", "Shark", "Seafood Chowder", "Steak Dinner", "Pumpkin Soup", "BBQ Ribs", "Carrot Cake", "Jar o' Jelly", "Candy Apple", "Cotton Candy", "Pumpkin Pie", "Candy Corn", "Turkey Legs", "Casserole", "Berry Juice", "Roast Turkey", "Corn on the Cob", "Stuffed Peppers", "Stuffing Bowl", "Sweet Potato Pie", "Spicy Swordfish", "Candied Yams", "Cranberry Swordfish", "Hearty Thanksgiving Meal", "Strawberry", "Candied Meat", "Meat? Sandwich", "Giant Lollypop", "Rock Cake" }) do
		POT_NO[name] = true
	end
	-- Mixes worth one try for what they might turn out to be (Jar o' Jelly is on the game's
	-- own list of pot meals; Squid Kid's favourite is still unknown).
	local POT_TRY = {
		["Jellyfish + Jellyfish + Jellyfish"] = true, ["Honeycomb + Honeycomb + Honeycomb"] = true,
		["Pumpkin + Pumpkin + Pumpkin"] = true, ["Chilli + Chilli + Chilli"] = true,
		["Cooked Ribs + Cooked Ribs + Pumpkin"] = true, ["Corn + Corn + Corn"] = true,
		["Apple + Apple + Apple"] = true, ["Honeycomb + Jellyfish + Jellyfish"] = true,
	}
	local function crockPot()
		local structures = workspace:FindFirstChild("Structures")
		return structures and (structures:FindFirstChild("Crock Pot") or structures:FindFirstChild("Spooky Crock Pot") or structures:FindFirstChild("Thanksgiving Crock Pot"))
	end
	do
		local folder = workspace:FindFirstChild("Items")
		if folder then
			table.insert(N.connections, folder.ChildAdded:Connect(function(item)
				task.wait(0.3)
				local pot = crockPot()
				if potPending and pot and item.Parent and item:GetAttribute("PreparedMeal") and os.clock() - potPending.at < 60 and N.gap(item:GetPivot().Position, pot:GetPivot().Position) < 40 then
					local worth = tonumber(item:GetAttribute("RestoreHunger")) or 0
					N.crock[potPending.key] = { meal = item.Name, hunger = worth, n = ((N.crock[potPending.key] or {}).n or 0) + 1 }
					log(("CROCK POT: %s -> %s (%d hunger, the three were worth %d)"):format(potPending.key, item.Name, worth, potPending.worth))
					potPending = nil
					pcall(function()
						writefile("NinetyNineNights/crock.json", HttpService:JSONEncode(N.crock))
					end)
				end
			end))
		end
	end
	local potHeld, potWatched
	local function stew()
		if Config.N99Stew == false or os.clock() < potAfter or N.campAlarm then
			return false
		end
		potAfter = os.clock() + 15
		local pot = crockPot()
		if pot and potWatched ~= pot then
			-- The pot names what is in it (Squid Kid drops things in too); the recipe book
			-- goes by that, not by what was meant to go in.
			potWatched = pot
			local inside = {}
			table.insert(N.connections, pot.AttributeChanged:Connect(function(key)
				local slot = tonumber(key:match("^Ingredient(%d)$"))
				local value = pot:GetAttribute(key)
				if slot and value then
					inside[slot] = value
					if inside[1] and inside[2] and inside[3] then
						local sorted = { inside[1], inside[2], inside[3] }
						table.sort(sorted)
						potHeld = table.concat(sorted, " + ")
						-- Only when the planner did not fill it itself: it knows what it put in.
						if not potPending or os.clock() - potPending.at > 40 then
							potPending = { key = potHeld, at = os.clock(), worth = 0 }
						end
					end
				elseif slot then
					inside[slot] = nil
				end
			end))
		end
		if not pot or pot:GetAttribute("Cooking") or pot:GetAttribute("CanTake") then
			return false
		end
		local fire = N.firePosition()
		local stock, worthOf, meals = {}, {}, 0
		for _, item in ipairs(N.items()) do
			if item:GetAttribute("PreparedMeal") then
				if N.gap(item:GetPivot().Position, fire) < 150 then
					meals += 1
				end
			elseif (item:GetAttribute("RestoreHunger") or item:GetAttribute("CrockpotIngredient")) and not POT_NO[item.Name] and not item:GetAttribute("CrockPotBanned") and item:GetAttribute("ToolName") ~= "Consumable" and not item:GetAttribute("Locked") and item:GetAttribute("Owner") == nil then
				-- Pumpkins are kept for taming (a bear or a mammoth asks for several).
				if not (potRefused[item.Name] and os.clock() < potRefused[item.Name]) and item.PrimaryPart and not item:GetAttribute("Cookable") and item.Name ~= "Pumpkin" then
					stock[item.Name] = stock[item.Name] or {}
					table.insert(stock[item.Name], item)
					worthOf[item.Name] = tonumber(item:GetAttribute("RestoreHunger")) or 0
				end
			end
		end
		-- A dozen meals standing by is plenty for four kids and me.
		if meals >= 12 then
			potAfter = os.clock() + 60
			return false
		end
		local inPot = {}
		for index = 1, tonumber(pot:GetAttribute("Ingredients")) or 0 do
			local name = pot:GetAttribute("Ingredient" .. index)
			if name then
				inPot[#inPot + 1] = name
			end
		end
		-- The eight most plentiful things; cooked food the kids already like is used last.
		local names = {}
		for name, list in pairs(stock) do
			names[#names + 1] = name
		end
		table.sort(names, function(a, b)
			local x, y = #stock[a] - (a:find("Cooked") and 1000 or 0), #stock[b] - (b:find("Cooked") and 1000 or 0)
			return x > y
		end)
		while #names > 8 do
			table.remove(names)
		end
		for key in pairs(POT_TRY) do
			if not N.crock[key] then
				for name in key:gmatch("[^+]+") do
					name = name:match("^%s*(.-)%s*$")
					if stock[name] and not table.find(names, name) then
						names[#names + 1] = name
					end
				end
			end
		end
		-- What the pot already holds (Squid Kid drops things in too) has to be on the list.
		for _, name in ipairs(inPot) do
			if not table.find(names, name) then
				names[#names + 1] = name
				stock[name] = stock[name] or {}
				worthOf[name] = worthOf[name] or 0
			end
		end
		-- Carrots are for Carrot Cake first: plain Stew only gets them when there are plenty.
		local carrotsForStew = #(stock.Carrot or {}) >= 10
		local best, bestScore, bestKey
		local function consider(trio)
			if not carrotsForStew and table.find(trio, "Carrot") and not table.find(inPot, "Carrot") then
				return
			end
			local need = {}
			for index = #inPot + 1, 3 do
				need[trio[index]] = (need[trio[index]] or 0) + 1
			end
			local keyNow = table.clone(trio)
			table.sort(keyNow)
			-- a listed recipe is tried as soon as there is exactly enough; Stew keeps a spare two
			local spare = (POT_TRY[table.concat(keyNow, " + ")] and not N.crock[table.concat(keyNow, " + ")]) and 0 or 2
			for name, count in pairs(need) do
				if #(stock[name] or {}) < count + spare then
					return
				end
			end
			local sorted = table.clone(trio)
			table.sort(sorted)
			local key = table.concat(sorted, " + ")
			local known = N.crock[key]
			local raw = 0
			for _, name in ipairs(trio) do
				raw += worthOf[name] or 0
			end
			-- Any three things make a Stew (100) unless they are a real recipe, so an untried
			-- mix is assumed to be Stew too; only the listed recipes are tried for their own sake.
			local score = (known and known.hunger or 100) - raw * 0.3
			if not known and POT_TRY[key] then
				score = 500
			end
			for _, name in ipairs(trio) do
				score += math.min(#(stock[name] or {}), 60) / 20
			end
			if not bestScore or score > bestScore then
				best, bestScore, bestKey = trio, score, key
			end
		end
		for a = 1, #names do
			for b = a, #names do
				for c = b, #names do
					local trio = { names[a], names[b], names[c] }
					-- What already sits in the pot has to be part of it.
					local left, fits = table.clone(trio), true
					for _, name in ipairs(inPot) do
						local at = table.find(left, name)
						if at then
							table.remove(left, at)
						else
							fits = false
						end
					end
					if fits then
						local ordered = table.clone(inPot)
						for _, name in ipairs(left) do
							ordered[#ordered + 1] = name
						end
						consider(ordered)
					end
				end
			end
		end
		-- Carrot Cake (two Carrots and a Cake) is Dino Kid's favourite. Cakes are also what a
		-- kid asks for by name, so two are always left alone; with an empty pot and cakes to
		-- spare, a couple of Carrot Cakes are kept ready.
		if #inPot == 0 then
			local cakes, carrotCakes = {}, 0
			for _, item in ipairs(N.items()) do
				if item.Name == "Cake" and item.PrimaryPart and not item:GetAttribute("Locked") and item:GetAttribute("Owner") == nil then
					cakes[#cakes + 1] = item
				elseif item.Name == "Carrot Cake" and N.gap(item:GetPivot().Position, fire) < 150 then
					carrotCakes += 1
				end
			end
			if #cakes >= 3 and #(stock.Carrot or {}) >= 2 and carrotCakes < 2 and not (potRefused.Cake and os.clock() < potRefused.Cake) then
				stock.Cake, worthOf.Cake = cakes, 50
				best, bestKey = { "Carrot", "Carrot", "Cake" }, "Cake + Carrot + Carrot"
			end
		end
		if not best then
			potAfter = os.clock() + 60
			return false
		end
		say("Cooking", ("in the crock pot: %s%s"):format(bestKey, N.crock[bestKey] and (" (makes %s)"):format(N.crock[bestKey].meal) or " (first try)"))
		local worth = 0
		for _, name in ipairs(best) do
			worth += worthOf[name] or 0
		end
		-- It only takes things while I am beside it (from afar the server says nothing: the
		-- first test's carrots went in on the moments the errands passed the camp).
		local potAt = pot:GetPivot().Position
		if #N.enemies(40, potAt) > 0 then
			potAfter = os.clock() + 20
			return false
		end
		N.hover(potAt + Vector3.new(0, 7, 0))
		task.wait(0.5)
		-- Food left lying against the pot falls in by itself and spoils the recipe (a stray
		-- Cooked Mackerel turned two Carrot Cakes into Stew): it is moved well clear first.
		do
			local zone = pot:FindFirstChild("TouchZone")
			local top = zone and zone.Position or potAt
			local moved = 0
			for _, item in ipairs(N.items()) do
				if item.PrimaryPart and item:GetAttribute("RestoreHunger") and not item:GetAttribute("PreparedMeal") and N.gap(item.PrimaryPart.Position, top) < 9 and item:GetAttribute("Owner") == nil then
					N.send("RequestStartDraggingItem", item)
					local held = os.clock()
					while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - held < 0.8 do
						task.wait(0.05)
					end
					if item.Parent and item.PrimaryPart then
						moved += 1
						item:PivotTo(CFrame.new(potAt + Vector3.new(18 + moved * 1.5, 3, 0)))
						task.wait(0.15)
					end
					N.send("StopDraggingItem", item)
				end
			end
			if moved > 0 then
				task.wait(0.4)
			end
		end
		-- Everything the recipe needs is first laid out a few steps from the pot, so that the
		-- three then go in within a couple of seconds of each other. (While a Cake was being
		-- fetched from across the map, somebody else's cooked fish found its way into the
		-- half-filled pot three times and the Carrot Cake came out as Stew.)
		do
			local taking = {}
			for index = #inPot + 1, 3 do
				local name = best[index]
				for _, candidate in ipairs(stock[name]) do
					if candidate.Parent and candidate.PrimaryPart and not taking[candidate] then
						taking[candidate] = true
						if N.gap(candidate.PrimaryPart.Position, potAt) > 30 then
							N.hover(candidate.PrimaryPart.Position + Vector3.new(0, 9, 0))
							task.wait(0.35)
							N.send("RequestStartDraggingItem", candidate)
							local held = os.clock()
							while candidate.Parent and candidate:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - held < 1.2 do
								task.wait(0.05)
							end
							N.hover(potAt + Vector3.new(0, 7, 0))
							task.wait(0.4)
							if candidate.Parent and candidate.PrimaryPart then
								candidate:PivotTo(CFrame.new(potAt + Vector3.new(13 + index * 2, 3, 5)))
								task.wait(0.3)
							end
							N.send("StopDraggingItem", candidate)
							task.wait(0.2)
						end
						-- these exact ones are used, in this order
						local list = stock[name]
						table.remove(list, table.find(list, candidate))
						table.insert(list, 1, candidate)
						break
					end
				end
			end
			N.hover(potAt + Vector3.new(0, 7, 0))
			task.wait(0.3)
		end
		local used = {}
		for index = #inPot + 1, 3 do
			local name = best[index]
			local added = false
			-- The answer is often nothing at all even when the thing went in a moment later
			-- (a Steak logged as "not taken" was sitting in the pot), so the pot's own count
			-- is what is believed, and each thing gets several patient tries.
			for _ = 1, 7 do
				if (tonumber(pot:GetAttribute("Ingredients")) or 0) >= index or pot:GetAttribute("Cooking") then
					added = true
					break
				end
				local item
				for _, candidate in ipairs(stock[name]) do
					if candidate.Parent and not used[candidate] then
						item = candidate
						break
					end
				end
				if not item then
					break
				end
				-- The pot only takes what lies right beside it (a Carrot 17 studs off went in
				-- while I was 682 studs away; fish 48 and 58 studs off did not), so the thing
				-- is carried to the pot first.
				do
					if N.away(item) > 50 then
						N.hover(item.PrimaryPart.Position + Vector3.new(0, 9, 0))
						task.wait(0.35)
					end
					N.send("RequestStartDraggingItem", item)
					local held = os.clock()
					while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - held < 1.2 do
						task.wait(0.05)
					end
					N.hover(potAt + Vector3.new(0, 7, 0))
					task.wait(0.3)
					-- Right on top of the pot, where its touch zone is: the game's own pot
					-- code then takes it, exactly as when a player drops food in.
					local zone = pot:FindFirstChild("TouchZone")
					local top = zone and zone.Position or potAt + Vector3.new(0, 3, 0)
					if item.Parent and item.PrimaryPart then
						item:PivotTo(CFrame.new(top + Vector3.new(0, 1, 0)))
						task.wait(0.3)
					end
					N.send("StopDraggingItem", item)
					local dropped = os.clock()
					while os.clock() - dropped < 1.2 and item.Parent and (tonumber(pot:GetAttribute("Ingredients")) or 0) < index and not pot:GetAttribute("Cooking") do
						task.wait(0.05)
					end
					if (tonumber(pot:GetAttribute("Ingredients")) or 0) >= index or pot:GetAttribute("Cooking") or not item.Parent then
						used[item] = true
						added = true
						break
					end
				end
				local home = item.Parent
				local before = tonumber(pot:GetAttribute("Ingredients")) or 0
				pcall(function()
					item.Parent = nil
				end)
				local result = N.ask("RequestCrockpotItem", pot, item)
				if type(result) == "table" and result.Success then
					used[item] = true
					added = true
					break
				end
				pcall(function()
					item.Parent = home
				end)
				task.wait(1.6)
				if pot:GetAttribute("Cooking") or (tonumber(pot:GetAttribute("Ingredients")) or 0) > before then
					added = true
					break
				end
			end
			if not added then
				log(("CROCK POT: %s was not taken (pot holds %s)"):format(name, tostring(pot:GetAttribute("Ingredients"))))
				potRefused[name] = os.clock() + 600
				potAfter = os.clock() + 20
				N.land()
				return true
			end
			task.wait(0.6)
		end
		N.land()
		potPending = { key = (#inPot == 0) and bestKey or potHeld or bestKey, at = os.clock(), worth = worth }
		potAfter = os.clock() + 14
		return true
	end
	-- ── the night-skipper: a gem charges it, and the next night is skipped whole ──
	local skipperTry = 0
	local function chargeSkipper()
		if not Config.N99CraftMachines or os.clock() < skipperTry then
			return false
		end
		local structures = workspace:FindFirstChild("Structures")
		local machine = structures and structures:FindFirstChild("Temporal Accelerometer")
		if not machine or machine:GetAttribute("Charged") or machine:GetAttribute("Active") then
			return false
		end
		local cost = tonumber(machine:GetAttribute("UseCost")) or 1
		-- Beds come first for gems: the Giant Bed needs one.
		if World.gems < cost + ((have("Giant Bed") > 0 or World.bench < 4) and 0 or 1) then
			return false
		end
		skipperTry = os.clock() + 20
		say("Charging", "the Temporal Accelerometer")
		if N.away(machine) > 40 then
			Travel.to(N.pivot(machine), 12, onlyDeath, 30)
		end
		local before = World.gems
		N.send("RequestActivateNightSkipMachine", machine)
		task.wait(1.2)
		N.refresh()
		log(("night-skipper: charged %s, active %s, gems %d -> %d (cost %d)"):format(tostring(machine:GetAttribute("Charged")), tostring(machine:GetAttribute("Active")), before, World.gems, cost))
		if not (machine:GetAttribute("Charged") or machine:GetAttribute("Active")) then
			skipperTry = os.clock() + 120
		end
		return true
	end
	-- ── the Frog Cave (frog invasion maps): a cave 12,800 studs off the map, reached by the
	-- Frog Whirlpool. Its gate has eight locks; Frog Keys lie all over the map. Verified live:
	-- RequestAddFrogKey:InvokeServer(key, lock) opened all eight from above the cave with keys
	-- that were not even loaded. Behind the gate: three waves of frogs and then the Frog King
	-- (WaveF), and a Frog Chest that says "You must defeat the frog ..." until he is dead.
	-- Everything is fought from the air, by day, and it leaves at once when health runs low. ──
	local frogAfter = 0
	N.frog = { note = "", tries = 0 }
	local function frogCave()
		if getgenv().N99FrogDone == game.JobId then
			N.frog.done = true
		end
		if Config.N99FrogCave == false or os.clock() < frogAfter or N.frog.done or N.campAlarm or World.state ~= "Day" or (World.left or 0) < 70 or World.health < World.maxHealth * 0.8 then
			N.frog.why = ("off=%s wait=%.0f done=%s alarm=%s state=%s left=%s health=%s"):format(tostring(Config.N99FrogCave == false), frogAfter - os.clock(), tostring(N.frog.done), tostring(N.campAlarm), tostring(World.state), tostring(World.left), tostring(World.health))
			return false
		end
		frogAfter = os.clock() + 60
		if not (N.multiplier and (N.multiplier.nowBeds or 0) >= 4 and ((N.multiplier.nowKids or 0) >= 4 or Config.N99Kids == false)) then
			frogAfter = os.clock() + 120
			return false
		end
		local map = workspace:FindFirstChild("Map")
		local cave = map and map:FindFirstChild("Landmarks") and map.Landmarks:FindFirstChild("FrogCave")
		local works = cave and cave:FindFirstChild("Functional")
		local tool = N.bestTool("enemy")
		if not works or not tool or N.frog.tries >= 4 then
			frogAfter = os.clock() + 600
			return false
		end
		-- Straight from the Items folder: most keys lie unloaded (no parts), which the gate
		-- does not mind.
		local keys = {}
		local itemsFolder = workspace:FindFirstChild("Items")
		for _, item in ipairs(itemsFolder and itemsFolder:GetChildren() or {}) do
			if item.Name == "Frog Key" and item:GetAttribute("Owner") == nil then
				keys[#keys + 1] = item
			end
		end
		if getgenv().N99FrogGate == game.JobId then
			N.frog.gateOpen = true
		end
		if not N.frog.gateOpen and #keys < 8 then
			N.frog.note = ("%d of 8 frog keys on the map"):format(#keys)
			frogAfter = os.clock() + 240
			return false
		end
		local at = cave:GetPivot().Position
		local started, health = os.clock(), World.health
		N.frog.tries += 1
		say("Frog cave", "going down")
		N.fighting, N.hoverFree = true, true
		local function leave(why)
			N.hover(N.firePosition() + Vector3.new(10, 30, 0))
			task.wait(0.4)
			N.hoverFree, N.fighting = false, false
			N.land()
			N.refresh()
			N.frog.note = why
			log(("FROG CAVE: %s after %ds; health %d -> %d"):format(why, os.clock() - started, health, World.health))
			return true
		end
		N.hover(at + Vector3.new(0, 70, 0))
		local gate
		local waited = os.clock()
		while os.clock() - waited < 7 and not (gate and gate:FindFirstChild("Functional")) do
			task.wait(0.3)
			gate = works:FindFirstChild("FrogGate")
		end
		if not (gate and gate:FindFirstChild("Functional")) then
			frogAfter = os.clock() + 300
			return leave("the gate never loaded")
		end
		if not gate:GetAttribute("Unlocked") then
			local used = 0
			for _, lock in ipairs(gate.Functional:GetChildren()) do
				if lock.Name == "FrogLock" and not lock:GetAttribute("Unlocked") then
					used += 1
					local key = keys[used]
					if not key then
						break
					end
					local home = key.Parent
					pcall(function()
						key.Parent = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
					end)
					local result = N.ask("RequestAddFrogKey", key, lock)
					if not (type(result) == "table" and result.Success) then
						pcall(function()
							key.Parent = home
						end)
					end
					task.wait(0.3)
				end
			end
			task.wait(1)
			log(("FROG CAVE: %d keys put in the gate: unlocked=%s"):format(used, tostring(gate:GetAttribute("Unlocked"))))
		end
		N.frog.gateOpen = gate:GetAttribute("Unlocked") == true
		if N.frog.gateOpen then
			getgenv().N99FrogGate = game.JobId
		end
		if not N.frog.gateOpen then
			frogAfter = os.clock() + 300
			return leave("the gate is still locked")
		end
		local chest = works:FindFirstChild("Loot") and works.Loot:FindFirstChild("Frog Chest")
		local level = tonumber(works:GetAttribute("Level")) or 1
		local waves = works:FindFirstChild(level <= 2 and "EnemyWaves12" or "EnemyWaves345") or works:FindFirstChild("EnemyWaves12")
		local zone = waves and waves:FindFirstChild("Wave1") and waves.Wave1:FindFirstChild("TriggerZone")
		local folder = workspace:FindFirstChild("Characters")
		local quiet, touched, kills, kingSeen, kingDead = os.clock(), 0, 0, nil, false
		while N.alive and Config.N99Auto and N.alive_() and os.clock() - started < 300 do
			N.refresh()
			if N.campAlarm then
				return leave("the camp is under attack")
			end
			if World.health < World.maxHealth * 0.55 or (N.danger and N.danger > started) then
				frogAfter = os.clock() + 90
				return leave(("health fell to %d%s"):format(World.health, kingSeen and " against the Frog King" or ""))
			end
			if World.state ~= "Day" or (World.left or 0) < 25 then
				frogAfter = os.clock() + 60
				return leave("night is coming")
			end
			-- nearest hostile thing in the cave
			local target, targetGap
			for _, model in ipairs(folder and folder:GetChildren() or {}) do
				local part = model:FindFirstChild("HumanoidRootPart")
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				if part and humanoid and humanoid.Health > 0 and model.Name:find("Frog", 1, true) and N.gap(part.Position, at) < 260 then
					local gap = N.gap(part.Position, N.root().Position)
					if not targetGap or gap < targetGap then
						target, targetGap = model, gap
					end
				end
			end
			if target then
				quiet = os.clock()
				local king = target.Name:find("King", 1, true) ~= nil
				local humanoid = target:FindFirstChildOfClass("Humanoid")
				if king and not kingSeen then
					kingSeen = true
					local attrs = {}
					for key, value in pairs(target:GetAttributes()) do
						attrs[#attrs + 1] = key .. "=" .. tostring(value)
					end
					table.sort(attrs)
					log(("FROG KING: health %s; %s"):format(tostring(humanoid.MaxHealth), table.concat(attrs, ", "):sub(1, 700)))
				end
				say("Frog cave", ("%s (%d health)"):format(target.Name, humanoid.Health))
				local began, mine = os.clock(), World.health
				while target.Parent == folder and humanoid.Health > 0 and os.clock() - began < 12 and N.alive_() and not N.campAlarm do
					local part = target:FindFirstChild("HumanoidRootPart")
					if not part then
						break
					end
					N.hover(part.Position + Vector3.new(0, king and 58 or 42, 0))
					tool = N.bestTool("enemy") or tool
					Act.equip(tool)
					Act.swing(target, tool)
					task.wait(swingGap(tool))
					N.refresh()
					if World.health < World.maxHealth * 0.55 then
						break
					end
				end
				if target.Parent ~= folder or humanoid.Health <= 0 then
					kills += 1
					if king then
						kingDead = true
						log(("FROG KING: dead; my health %d -> %d"):format(mine, World.health))
					end
				elseif king then
					log(("FROG KING: 12s on him: his health %d of %d, mine %d -> %d"):format(humanoid.Health, humanoid.MaxHealth, mine, World.health))
				end
			else
				if kingDead or (chest and chest:GetAttribute("Interaction") == "ItemChest" and not chest:GetAttribute("NotClickable") and kills > 0) then
					break
				end
				-- nothing about: start the first wave (the others follow on their own)
				if zone and zone.Parent and os.clock() - touched > 5 then
					touched = os.clock()
					N.hover(zone.Position + Vector3.new(0, 50, 0))
					task.wait(0.3)
					pcall(function()
						firetouchinterest(N.root(), zone, 0)
						task.wait(0.1)
						firetouchinterest(N.root(), zone, 1)
					end)
					task.wait(2)
					if not target and os.clock() - quiet > 12 and kills == 0 then
						-- the touch from the air started nothing: a moment on the ground in the zone
						Travel.exact(zone.Position + Vector3.new(0, 2, 0), 0.5)
						pcall(function()
							firetouchinterest(N.root(), zone, 0)
							task.wait(0.1)
							firetouchinterest(N.root(), zone, 1)
						end)
						N.hover(zone.Position + Vector3.new(0, 50, 0))
						task.wait(1.5)
					end
				end
				if os.clock() - quiet > 45 then
					frogAfter = os.clock() + 300
					return leave(("nothing came for 45s (%d killed)"):format(kills))
				end
				task.wait(0.3)
			end
		end
		if chest and chest.Parent then
			N.hover(chest:GetPivot().Position + Vector3.new(0, 30, 0))
			task.wait(0.5)
			N.send("RequestOpenItemChest", chest)
			task.wait(2.5)
			local loot = {}
			for _, item in ipairs(N.items()) do
				if N.gap(item:GetPivot().Position, chest:GetPivot().Position) < 40 then
					loot[#loot + 1] = item.Name
				end
			end
			log(("FROG CAVE: chest asked to open (NotClickable=%s); lying by it: %s"):format(tostring(chest:GetAttribute("NotClickable")), table.concat(loot, ", ")))
		end
		N.frog.done = kingDead
		if kingDead then
			getgenv().N99FrogDone = game.JobId
		end
		frogAfter = os.clock() + (kingDead and 1e9 or 300)
		return leave(kingDead and ("cleared: Frog King dead, %d kills"):format(kills) or ("stopped with %d kills"):format(kills))
	end
	-- ── badges. The lobby's BadgeDatabase lists them; in a run the only honest check is
	-- BadgeService:UserHasBadgeAsync (true for Survive 10 Days, false for one not owned;
	-- it turned true the moment the basketball went through the hoop). Checked once a
	-- minute; a badge newly held is logged and put in the history file. ──
	do
	local BADGES = { ["Hard Mode"] = 1225049092080584, ["Free Throwing"] = 2845838727179258, ["Pathfinding"] = 1933467836100073, ["Usurpation"] = 387000908551525, ["Hoarding"] = 3192661534592164, ["Homemaking"] = 503686365012057, ["Carnivory"] = 2378691038276486, ["Self-Preservation"] = 334197250508484, ["Vegetarian"] = 416205278974903, ["Humiliation"] = 1578027557968563, ["Errands I"] = 1573608851271592 }
	N.badges = N.badges or {}
	N.loop("badges", 60, function()
		if LOBBY or not N.alive_() then
			return
		end
		local service = game:GetService("BadgeService")
		for name, id in pairs(BADGES) do
			if not N.badges[name] then
				local ok, has = pcall(function()
					return service:UserHasBadgeAsync(localPlayer.UserId, id)
				end)
				if ok then
					if has and N.badges[name] == false then
						log(("BADGE EARNED: %s (day %d)"):format(name, World.day or 0))
						if N.history then
							N.history(("BADGE EARNED: %s"):format(name))
						end
					end
					N.badges[name] = has and true or false
					-- the diet runs end with their badge: back to eating everything
					if has and ((name == "Vegetarian" and Config.N99Diet == "Veg") or (name == "Carnivory" and Config.N99Diet == "Meat")) then
						Config.N99Diet = "Any"
						log(("BADGE: %s is held, diet back to anything"):format(name))
					end
				end
				task.wait(0.4)
			end
		end
	end)
	-- Homemaking: "place over 50 pieces of furniture at your base in one game". The map's
	-- own furniture (Toilets, Thin Tables, Chair Sets..., in workspace.Structures, tagged
	-- CanBePickedUp and MapStructure) comes up as a blueprint with RequestPickUpStructure,
	-- no hammer needed, and the builder then sets it down in the camp.
	local homeAfter, homeTried = 0, {}
	N.homemaking = { moved = 0, note = "" }
	local function homemaking()
		if not Config.N99Homemaking or N.badges["Homemaking"] ~= false or os.clock() < homeAfter or N.campAlarm or World.state ~= "Day" or (World.bench or 1) < 3 then
			return false
		end
		homeAfter = os.clock() + 4
		for _, tool in ipairs(N.inventory()) do
			if tool:GetAttribute("ToolName") == "Blueprint" or tool.Name:find("Blueprint", 1, true) then
				return false -- one in hand already: the builder's turn
			end
		end
		local fire = N.firePosition()
		local atBase, best, bestGap = 0, nil, math.huge
		for _, piece in ipairs(CollectionService:GetTagged("CanBePickedUp")) do
			if piece.Parent == workspace:FindFirstChild("Structures") then
				local gap = N.gap(piece:GetPivot().Position, fire)
				if gap < 75 then
					atBase += 1
				elseif piece:HasTag("MapStructure") and piece.Name ~= "Hoop" and (homeTried[piece] or 0) < 2 and safe(piece:GetPivot().Position) then
					local away = N.gap(piece:GetPivot().Position, N.root().Position)
					if away < bestGap then
						best, bestGap = piece, away
					end
				end
			end
		end
		N.homemaking.atBase = atBase
		if not best then
			homeAfter = os.clock() + 60
			return false
		end
		homeTried[best] = (homeTried[best] or 0) + 1
		local name = best.Name
		say("Homemaking", ("fetching a %s, %d studs away (%d pieces at the base)"):format(name, bestGap, atBase))
		local result = N.ask("RequestPickUpStructure", best)
		local how = "from afar"
		if not (type(result) == "table" and result.Success) and best.Parent then
			how = "from beside it"
			N.noCatch = os.clock() + 6
			N.hover(best:GetPivot().Position + Vector3.new(0, 9, 0))
			task.wait(0.8)
			result = N.ask("RequestPickUpStructure", best)
			N.hoverFree = false
		end
		local ok = type(result) == "table" and result.Success
		if ok then
			N.homemaking.moved += 1
		end
		N.homemaking.note = ("%s %s: %s"):format(name, how, ok and "taken" or tostring(type(result) == "table" and (result.Message or result.Reason or result.Success) or result))
		if N.homemaking.moved <= 3 or not ok then
			log(("HOMEMAKING: %s (%d moved, %d pieces at the base)"):format(N.homemaking.note, N.homemaking.moved, atBase))
		end
		return true
	end
	N.homemakingJob = homemaking
	end
	-- ── Hard Mode (the badge with the scrambled name: 99 days in it). It is switched on in
	-- the run, at a Research Outpost: the map's icon list (ReplicatedStorage.Map, one folder
	-- per notable place, there from the first second) says whether this map has one. The
	-- vote terminal carries my UserId and Interaction "HardModeVote"; the game's own click
	-- sends RequestActivateHardModeLever(terminal). It must be pulled before Day 3. A map
	-- without an outpost is left for the next one, ten at most. NOT YET SEEN LIVE: every
	-- step is logged. ──
	do
	N.hard = { note = "", loaded = os.clock() }
	local hardAfter = 0
	local function hardMode()
		if not Config.N99HardMode or N.hard.done or os.clock() < hardAfter then
			return false
		end
		hardAfter = os.clock() + 5
		if workspace:GetAttribute("CorruptionLevel") ~= nil then
			N.hard.done, N.hard.on = true, true
			log(("HARD MODE: on (corruption %s, rifts %s)"):format(tostring(workspace:GetAttribute("CorruptionLevel")), tostring(workspace:GetAttribute("NumberRifts"))))
			return false
		end
		local icons = game:GetService("ReplicatedStorage"):FindFirstChild("Map")
		local outpost
		for _, icon in ipairs(icons and icons:GetChildren() or {}) do
			if icon.Name:find("Research", 1, true) or icon.Name:find("Outpost", 1, true) then
				outpost = icon
			end
		end
		-- (Since June 2026 the mode is chosen in the lobby: party menu, "customize", HARDCORE
		-- On; ten ordinary maps in a row had no outpost at all. The lobby loop sets it when
		-- N99Hardcore is on. Here: find the outpost by its icon or its tag and pull the lever
		-- in case the vote is still wanted.)
		if not outpost then
			for _, place in ipairs(CollectionService:GetTagged("ResearchOutpost")) do
				outpost = place
			end
		end
		if not outpost then
			if (World.day or 0) > 2 then
				N.hard.done = true
				log("HARD MODE: no Research Outpost seen by day 3 and no corruption: this is a normal run")
			end
			return false
		end
		if not N.hard.seen then
			N.hard.seen = true
			log(("HARD MODE: Research Outpost found (%s)"):format(outpost:GetFullName()))
		end
		if N.hard.sent or getgenv().N99HardPulled == game.JobId then
			-- asked once; a second pull might take the vote back. The cutscene comes on Day 3.
			if (World.day or 0) > 4 then
				N.hard.done = true
				log("HARD MODE: the lever was pulled but no corruption came by day 5")
			end
			hardAfter = os.clock() + 30
			return false
		end
		if (World.day or 0) > 2 or (N.hard.pulls or 0) >= 6 then
			N.hard.done = true
			log(("HARD MODE: not started (day %d, %d pulls): %s"):format(World.day or 0, N.hard.pulls or 0, N.hard.note))
			return false
		end
		local at = outpost:GetAttribute("Position")
		if typeof(at) ~= "Vector3" then
			at = outpost:IsA("Model") and outpost:GetPivot().Position or nil
		end
		if not at then
			N.hard.done = true
			log("HARD MODE: the outpost has no position")
			return false
		end
		say("Hard Mode", ("to the Research Outpost, %d studs away"):format(N.gap(at, N.root().Position)))
		N.noCatch = os.clock() + 8
		N.hover(at + Vector3.new(0, 30, 0))
		task.wait(2)
		local terminal
		for _, place in ipairs(CollectionService:GetTagged("ResearchOutpost")) do
			for _, piece in ipairs(place:GetDescendants()) do
				if piece:GetAttribute("UserId") == localPlayer.UserId or piece:GetAttribute("Interaction") == "HardModeVote" then
					terminal = piece
				end
			end
		end
		N.hard.pulls = (N.hard.pulls or 0) + 1
		if not terminal then
			N.hard.note = ("no vote terminal found at the outpost (%d outposts tagged)"):format(#CollectionService:GetTagged("ResearchOutpost"))
			log("HARD MODE: " .. N.hard.note)
			N.hoverFree = false
			hardAfter = os.clock() + 20
			return true
		end
		N.hover(terminal:GetPivot().Position + Vector3.new(0, 6, 0))
		task.wait(1)
		local sent = N.send("RequestActivateHardModeLever", terminal)
		if sent then
			N.hard.sent = true
			getgenv().N99HardPulled = game.JobId
		end
		task.wait(2)
		local fields = {}
		for key, value in pairs(terminal:GetAttributes()) do
			fields[#fields + 1] = ("%s=%s"):format(key, tostring(value))
		end
		N.hard.note = ("lever asked (remote there: %s); terminal %s {%s}"):format(tostring(sent), terminal.Name, table.concat(fields, ", "):sub(1, 160))
		log("HARD MODE: " .. N.hard.note)
		N.hoverFree = false
		hardAfter = os.clock() + 30
		return true
	end
	N.hardModeJob = hardMode
	-- Rifts (seen live, Hardcore run of 2026-12-11): landmarks tagged HardModeRift, named
	-- "Corrupted Tree Rift" / "Corrupted Wolf Rift", each with its own CorruptionLevel;
	-- workspace.CorruptionLevel is the run's (6.8% by day 12 with two rifts open). A tree
	-- rift grows "Corrupted Small Tree"s in Map.Foliage; a wolf rift sends Corrupted
	-- Wolves. Felling and killing them is what quiets a rift (wiki), so both are done as
	-- soon as they exist, before the fire and the errands.
	local riftAfter = 0
	N.rift = { fells = 0, kills = 0, note = "" }
	local function rifts()
		local level = workspace:GetAttribute("CorruptionLevel")
		if level == nil or Config.N99Rifts == false or os.clock() < riftAfter or N.campAlarm or World.health < World.maxHealth * 0.6 then
			return false
		end
		riftAfter = os.clock() + 8
		local prey, preyGap
		for _, foe in ipairs(N.enemies(3000)) do
			if foe.model.Name:find("Corrupted", 1, true) and not foe.monster and winnable(foe) and safe(foe.part.Position) and (not preyGap or foe.distance < preyGap) then
				prey, preyGap = foe, foe.distance
			end
		end
		if prey then
			say("Rift", ("killing a %s, %d studs away (corruption %.1f%%)"):format(prey.model.Name, preyGap, level))
			fight({ prey })
			N.rift.kills += 1
			riftAfter = os.clock() + 1
			return true
		end
		local map = workspace:FindFirstChild("Map")
		local trees = 0
		for _, tree in ipairs(map and map:FindFirstChild("Foliage") and map.Foliage:GetChildren() or {}) do
			if tree.Name:find("Corrupted", 1, true) then
				trees += 1
			end
		end
		if trees > 0 then
			N.riftChop = true
			local ok, did = pcall(chop, calmOrFire, false, 12)
			N.riftChop = nil
			local left = 0
			for _, tree in ipairs(map.Foliage:GetChildren()) do
				if tree.Name:find("Corrupted", 1, true) then
					left += 1
				end
			end
			N.rift.fells += math.max(0, trees - left)
			N.rift.note = ("corrupted trees %d -> %d (%s); corruption %.1f%%, %s rifts"):format(trees, left, ok and tostring(did) or tostring(did), workspace:GetAttribute("CorruptionLevel") or -1, tostring(workspace:GetAttribute("NumberRifts")))
			log("RIFT: " .. N.rift.note)
			-- (a call that only travelled to the stand is not a failure: straight back)
			riftAfter = os.clock() + (left < trees and 1 or ((ok and did) and 2 or 45))
			return ok and did and true or false
		end
		return false
	end
	N.riftJob = rifts
	end
	-- ── the Hedge Maze (Halloween Carnival Flame burned at the campfire). Read and played
	-- live on 2026-12-11: the entrance (Landmarks["Halloween Maze Entrance"]) appears on the
	-- third real morning; the maze itself sits ~10,000 studs away under the map. Inside:
	-- three carnival games (each answers to its own remotes and prints one Carnival Ticket),
	-- a Prize Booth that takes the tickets and gives one prize by how many it was fed
	-- (1: Lifesteal Grenade / 5 Potions, 2: Bouncing Blade / Vampire Boots, 3: Vampire
	-- Scythe / Vampire Cloak), a graveyard whose trigger raises five Resurrected Cultists
	-- and leaves a chest, and chests along the hedges. Getting out alive is the
	-- Pathfinding badge. The server only moves a character that is not being held in the
	-- air, so the door is taken standing. ──
	do
		local mazeAfter, mazeTries = 0, 0
		N.maze = { note = "", done = false }
		local MAZE_AT = Vector3.new(-10000, -300, -4000)
		local function parts()
			local map = workspace:FindFirstChild("Map")
			local marks = map and map:FindFirstChild("Landmarks")
			local maze = marks and marks:FindFirstChild("HalloweenMaze")
			local door = marks and marks:FindFirstChild("Halloween Maze Entrance")
			door = door and door:FindFirstChild("Games")
			door = door and door:FindFirstChild("Maze Entrance")
			return maze, door
		end
		local function inside()
			local mine, maze = N.root(), parts()
			return mine ~= nil and maze ~= nil and (mine.Position - maze:GetPivot().Position).Magnitude < 1200
		end
		N.mazeInside = inside
		local function mine(name)
			return tonumber(localPlayer:GetAttribute(name)) or 0
		end
		local function tagged(tag)
			return CollectionService:GetTagged(tag)[1]
		end
		local function over(position, height, seconds)
			N.hover(position + Vector3.new(0, height or 8, 0))
			task.wait(seconds or 1.2)
		end
		---Through the door. True once the character stands in the maze.
		function N.mazeEnter()
			local maze, door = parts()
			if inside() then
				return true
			end
			local stand = door and door:FindFirstChild("PlayerPart", true)
			if not (maze and stand) then
				return false, "no entrance yet"
			end
			N.noCatch = os.clock() + 25
			N.land()
			task.wait(0.3)
			local character = localPlayer.Character
			if not character then
				return false, "no character"
			end
			character:PivotTo(stand.CFrame)
			task.wait(1)
			local answer = N.ask("RequestTeleport", "Halloween Maze", workspace:GetServerTimeNow() + 3)
			local started = os.clock()
			while not inside() and os.clock() - started < 9 do
				task.wait(0.2)
			end
			task.wait(0.5)
			return inside(), ("the door answered %s"):format(tostring(answer))
		end
		---Out by the nearest exit. True once the character is back on the map.
		function N.mazeLeave()
			local maze = parts()
			if not inside() then
				return true
			end
			local root = N.root()
			local exit, exitGap
			for _, thing in ipairs(maze and maze:FindFirstChild("Functional") and maze.Functional:GetChildren() or {}) do
				if thing.Name == "ExitMaze" then
					local gap = (thing:GetPivot().Position - root.Position).Magnitude
					if not exitGap or gap < exitGap then
						exit, exitGap = thing, gap
					end
				end
			end
			if not exit then
				return false, "no exit found"
			end
			N.noCatch = os.clock() + 25
			N.land()
			task.wait(0.2)
			localPlayer.Character:PivotTo(exit:GetPivot() + Vector3.new(0, 4, 0))
			task.wait(1.2)
			local answer = N.ask("RequestTeleport", "MazeExit", workspace:GetServerTimeNow() + 1)
			local started = os.clock()
			while inside() and os.clock() - started < 8 do
				task.wait(0.2)
			end
			task.wait(0.5)
			return not inside(), ("the exit answered %s"):format(tostring(answer))
		end
		local function games()
			local won = {}
			local function play(name, tag, run)
				local booth = tagged(tag)
				if not booth or mine("CarnivalTickets") >= 3 or booth:GetAttribute("PotentPlayed") then
					return
				end
				local before = mine("CarnivalTickets")
				over(booth:GetPivot().Position, 6, 1.6)
				local stamp = workspace:GetServerTimeNow()
				booth:SetAttribute("TimerStart", stamp)
				run(booth, stamp)
				local started = os.clock()
				while mine("CarnivalTickets") <= before and os.clock() - started < 6 do
					task.wait(0.2)
				end
				booth:SetAttribute("PotentPlayed", true)
				won[#won + 1] = ("%s %s"):format(name, mine("CarnivalTickets") > before and "won" or "gave nothing")
			end
			play("basketball", "MazeBasketballGallery", function(booth, stamp)
				for shot = 1, tonumber(booth:GetAttribute("HoopGoal")) or 3 do
					N.send("CarnivalBasketballHoop", booth, shot == 1 and stamp or nil)
					task.wait(0.4)
				end
				N.send("CarnivalCompleteBasketballGallery", booth)
			end)
			play("shooting", "MazeShootingGallery", function(booth, stamp)
				local plates = booth:FindFirstChild("Functional") and booth.Functional:FindFirstChild("Plates")
				for index, holder in ipairs(plates and plates:GetChildren() or {}) do
					local plate = holder:FindFirstChild("Plate")
					if plate then
						N.send("CarnivalShootPlate", plate, index == 1 and stamp or nil)
						task.wait(0.15)
					end
				end
				task.wait(0.3)
				N.send("CarnivalCompleteShootingGallery", booth)
			end)
			play("ring toss", "MazeRingToss", function(booth, stamp)
				N.send("CarnivalRingTossStart", booth, stamp)
				task.wait(1)
				N.send("CarnivalCompleteRingToss", booth)
			end)
			return table.concat(won, ", ")
		end
		local function booth()
			if localPlayer:GetAttribute("PrizeBoothClaimed") then
				return "prize already taken"
			end
			local zone, bell = tagged("PrizeBoothTouchZone"), tagged("PrizeBoothBell")
			if not (zone and bell) then
				return "no prize booth"
			end
			local folder = workspace:FindFirstChild("Items")
			for _, ticket in ipairs(folder and folder:GetChildren() or {}) do
				if ticket.Name == "Carnival Ticket" and mine("PrizeBoothTicketsAdded") < 3 then
					over(ticket:GetPivot().Position, 6, 1)
					N.send("RequestStartDraggingItem", ticket)
					local started = os.clock()
					while ticket.Parent and ticket:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - started < 1.5 do
						task.wait(0.05)
					end
					N.hover(zone.Position + Vector3.new(0, 6, 0))
					-- the booth's own touch handler hands the ticket in the moment it lands
					pcall(function()
						ticket:PivotTo(CFrame.new(zone.Position + Vector3.new(0, 2, 0)))
					end)
					task.wait(1.1)
					if ticket.Parent == folder then
						N.ask("RequestAddPrizeBoothTicket", ticket, zone)
						if ticket.Parent then
							N.send("StopDraggingItem", ticket)
						end
					end
					task.wait(0.3)
				end
			end
			-- (a ticket the game's handler parked while it asked)
			local storage = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
			for _, ticket in ipairs(storage and storage:GetChildren() or {}) do
				if ticket.Name == "Carnival Ticket" then
					N.ask("RequestAddPrizeBoothTicket", ticket, zone)
					task.wait(0.5)
				end
			end
			over(bell:GetPivot().Position, 6, 1.5)
			local offer = N.ask("RequestPrizeBoothRewards", bell)
			if type(offer) ~= "table" or type(offer.Rewards) ~= "table" or not offer.Rewards[1] then
				return ("the booth offered nothing (%d tickets in)"):format(mine("PrizeBoothTickets"))
			end
			local pick = offer.Rewards[1]
			if Config.N99MazePrize == "Second" and offer.Rewards[2] then
				pick = offer.Rewards[2]
			elseif Config.N99MazePrize ~= "First" and offer.Rewards[2] then
				-- Auto: the first is the weapon; the other one when that weapon is already carried
				for _, tool in ipairs(N.inventory()) do
					if tool.Name == pick.Name then
						pick = offer.Rewards[2]
						break
					end
				end
			end
			local answer = N.ask("ClaimPrizeBoothReward", bell, pick.Name)
			local took = type(answer) == "table" and answer.Success
			return ("%s-ticket prize: %s%s %s (the other was %s)"):format(tostring(offer.Level), pick.Name, pick.Amount and (" x" .. pick.Amount) or "", took and "claimed" or "REFUSED", offer.Rewards[2] and (pick == offer.Rewards[1] and offer.Rewards[2].Name or offer.Rewards[1].Name) or "none")
		end
		local function graveyard()
			local yard = tagged("MazeGraveyard")
			if not yard then
				return "no graveyard"
			end
			if yard:GetAttribute("GraveyardComplete") then
				return "graveyard already cleared"
			end
			local at = yard:GetPivot().Position
			over(at, 12, 1.5)
			if not yard:GetAttribute("GraveyardTriggered") then
				N.ask("RequestTriggerMazeGraveyard", yard)
				task.wait(2.5)
			end
			local started, kills = os.clock(), 0
			local startHealth = World.health
			while N.alive and N.alive_() and os.clock() - started < 75 and not yard:GetAttribute("GraveyardComplete") do
				N.refresh()
				if World.health < World.maxHealth * 0.5 then
					return ("left the graveyard at %d health"):format(World.health)
				end
				local foe
				for _, other in ipairs(N.enemies(140, at)) do
					if not other.monster then
						foe = other
						break
					end
				end
				if foe then
					local tool = N.bestTool("enemy")
					if not tool then
						return "no weapon for the graveyard"
					end
					Act.equip(tool, true)
					N.hover(foe.part.Position + Vector3.new(0, 14, 0))
					task.wait(0.12)
					local health = foe.model:FindFirstChildOfClass("Humanoid")
					Act.hit(foe.model, tool)
					task.wait(N.swingEvery(tool))
					if not foe.model.Parent or (health and health.Health <= 0) then
						kills += 1
					end
				else
					N.hover(at + Vector3.new(0, 14, 0))
					task.wait(0.5)
				end
			end
			return ("graveyard %s: %d kills in %.0fs, health %d -> %d"):format(yard:GetAttribute("GraveyardComplete") and "cleared" or "NOT cleared", kills, os.clock() - started, startHealth, World.health)
		end
		local function loot()
			local folder = workspace:FindFirstChild("Items")
			local opened, taken, bagged = 0, {}, 0
			local maze = parts()
			local centre = maze and maze:GetPivot().Position or MAZE_AT
			local function near(item)
				local ok, position = pcall(function()
					return item:GetPivot().Position
				end)
				return ok and (position - centre).Magnitude < 1200 and position or nil
			end
			for _, chest in ipairs(folder:GetChildren()) do
				local position = N.kindOf(chest) == "chest" and not N.chestOpen(chest) and near(chest)
				if position then
					over(position, 6, 0.9)
					N.reach_ = 55
					if Act.openChest(chest) then
						opened += 1
					end
					N.reach_ = nil
					task.wait(0.8)
				end
			end
			task.wait(0.6)
			local skip = { ["Carnival Ring"] = true, ["Carnival Basketball"] = true, ["Air Rifle"] = true, ["Carnival Ticket"] = true }
			for _, item in ipairs(folder:GetChildren()) do
				local position = not skip[item.Name] and near(item)
				local kind = position and N.kindOf(item)
				if kind == "tool" or kind == "heal" or kind == "gem" or kind == "ammo" then
					-- The server swaps a carried tool out for a picked-up one of the same family
					-- (UniqueToolType / LockedHotbarSlot), better or worse: on 2026-12-11 this
					-- step traded an Ice Bow for a Ghost Crossbow and the prize scythe was gone
					-- after it. So nothing that shares a family with a carried tool is touched,
					-- and a melee weapon is only taken when it beats the best one carried.
					local family, slot = item:GetAttribute("UniqueToolType"), item:GetAttribute("LockedHotbarSlot")
					local clash, owned = false, false
					for _, tool in ipairs(N.inventory()) do
						owned = owned or tool.Name == item.Name
						clash = clash or (family ~= nil and tool:GetAttribute("UniqueToolType") == family) or (slot ~= nil and tool:GetAttribute("LockedHotbarSlot") == slot)
					end
					local wanted = kind ~= "tool"
					if kind == "tool" and not clash then
						local made = item:GetAttribute("ToolName")
						local melee = (tonumber(item:GetAttribute("WeaponDamage")) or 0) > 0
						if melee then
							local _, bestScore = N.bestTool("enemy")
							wanted = not owned and N.hitDamage(item, "enemy") * N.swingRate(item) > (bestScore or 0) * 1.05
						elseif made == "Firearm" or made == "ThrownWeapon" then
							wanted = not owned
						else
							wanted = true
						end
					end
					if wanted and #taken < 8 then
						over(position, 5, 0.6)
						if Act.take(item, "tool") then
							taken[#taken + 1] = item.Name
						end
					end
				elseif kind == "food" and N.bagRoom and N.bagRoom() > 2 and bagged < 6 then
					over(position, 5, 0.6)
					N.reach_ = 55
					if Act.stash(item) then
						bagged += 1
					end
					N.reach_ = nil
				end
			end
			return ("%d chests opened, took %s, %d food in the sack"):format(opened, #taken > 0 and table.concat(taken, ", ") or "nothing", bagged)
		end
		---The whole visit: in, games, prize, graveyard, loot, out. Runs with Full Auto on or
		---off (the Blatant page's button calls it too). Returns a line saying what happened.
		function N.mazeRun(why)
			local notes = {}
			N.fighting, N.hoverFree = true, true
			local startHealth = World.health
			local ok, problem = pcall(function()
				local entered, how = N.mazeEnter()
				if not entered then
					notes[#notes + 1] = "could not get in: " .. tostring(how)
					return
				end
				notes[#notes + 1] = "in (" .. tostring(how) .. ")"
				local played = games()
				notes[#notes + 1] = played ~= "" and played or ("tickets %d"):format(mine("CarnivalTickets"))
				notes[#notes + 1] = booth()
				notes[#notes + 1] = graveyard()
				notes[#notes + 1] = loot()
			end)
			if not ok then
				notes[#notes + 1] = "ERROR " .. tostring(problem)
			end
			local out, how = false, "not inside"
			for _ = 1, 3 do
				local left, said = pcall(N.mazeLeave)
				out, how = left and said, left and "left" or tostring(said)
				if out then
					break
				end
				task.wait(1)
			end
			notes[#notes + 1] = out and "out alive" or ("STILL INSIDE (" .. how .. ")")
			N.fighting, N.hoverFree = false, nil
			N.land()
			N.refresh()
			N.maze.note = ("%s | health %d -> %d"):format(table.concat(notes, "; "), startHealth, World.health)
			log(("MAZE (%s): %s"):format(why or "full auto", N.maze.note))
			return N.maze.note
		end
		local function mazeJob()
			if os.clock() < mazeAfter or N.campAlarm then
				return false
			end
			mazeAfter = os.clock() + 20
			-- left standing in the maze by anything at all (a visit cut short, a hop that
			-- never came back): out by the exit before any other work
			if inside() and not N.hovering() then
				say("Hedge Maze", "still inside; leaving by the exit")
				local out, how = N.mazeLeave()
				log(("MAZE: found the character inside between jobs; exit %s (%s)"):format(out and "taken" or "FAILED", tostring(how)))
				return true
			end
			local maze, door = parts()
			if Config.N99Maze == false or N.maze.done or not (maze and door) then
				return false
			end
			local yard = tagged("MazeGraveyard")
			if localPlayer:GetAttribute("PrizeBoothClaimed") and (not yard or yard:GetAttribute("GraveyardComplete")) then
				N.maze.done = true
				return false
			end
			-- by day, fed, healthy, and with the fire good for the visit (about two minutes)
			if World.state ~= "Day" or World.left < 100 or World.health < World.maxHealth * 0.8 or (World.fireSeconds or 0) < 240 or World.hunger < 60 then
				return false
			end
			mazeTries += 1
			say("Hedge Maze", ("visit %d: carnival games, prize booth, graveyard, chests"):format(mazeTries))
			N.mazeRun("full auto, visit " .. mazeTries)
			if mazeTries >= 3 then
				N.maze.done = true
			end
			mazeAfter = os.clock() + 90
			return true
		end
		N.mazeJob = mazeJob
	end
	-- ── small landmark errands that nothing else covers. The Snow Biome's Bell Tower: its
	-- rope (Interaction "BellRope") answers RequestRingSnowBell and sets workspace
	-- SnowBellRung, after which players freeze more slowly (and it is the Bellringing
	-- badge). The Dino Kid's toy cage (Interaction "DinoToyCage"): AttemptOpenTrinketCage,
	-- then SelectTrinketReward(cage, 3) for three cultist gems and a green one, at the
	-- price of a mega cultist wave the next night, so it is a switch that starts off. ──
	do
		local scanAfter, found = 0, {}
		local tried = {}
		local function errands()
			if os.clock() < scanAfter or N.campAlarm or World.state ~= "Day" or World.left < 40 or World.health < World.maxHealth * 0.7 then
				return false
			end
			scanAfter = os.clock() + 75
			found = {}
			local map = workspace:FindFirstChild("Map")
			-- (only inside the few landmarks that can hold one: the whole map is far too many parts)
			for _, place in ipairs(map and map:FindFirstChild("Landmarks") and map.Landmarks:GetChildren() or {}) do
				local name = place.Name:lower()
				if name:find("bell", 1, true) or name:find("dino", 1, true) or name:find("toy", 1, true) or name:find("cage", 1, true) or name:find("jail cellar", 1, true) then
					for _, thing in ipairs(place:GetDescendants()) do
						local what = thing:GetAttribute("Interaction")
						if what == "BellRope" or what == "DinoToyCage" then
							found[what] = thing
						end
					end
				end
			end
			local rope = found.BellRope
			if rope and Config.N99Bell ~= false and not workspace:GetAttribute("SnowBellRung") and (tried.bell or 0) < 3 then
				tried.bell = (tried.bell or 0) + 1
				local ok, at = pcall(function()
					return rope:IsA("BasePart") and rope.Position or rope:GetPivot().Position
				end)
				if ok and safe(at) then
					say("Bell Tower", "ringing the snow bell")
					N.fighting = true
					N.hover(at + Vector3.new(0, 3, 0))
					task.wait(1.5)
					N.send("RequestRingSnowBell", rope)
					task.wait(2)
					N.fighting = false
					N.land()
					log(("BELL: rang the Bell Tower's rope (try %d); SnowBellRung = %s"):format(tried.bell, tostring(workspace:GetAttribute("SnowBellRung"))))
					return true
				end
			end
			local cage = found.DinoToyCage
			if cage and Config.N99ToyCage and (tried.cage or 0) < 3 and not cage:GetAttribute("Opened") then
				tried.cage = (tried.cage or 0) + 1
				local at = cage:IsA("BasePart") and cage.Position or cage:GetPivot().Position
				if safe(at) then
					say("Toy cage", "opening the Dino Kid's toy cage")
					N.fighting = true
					N.hover(at + Vector3.new(0, 5, 0))
					task.wait(1.5)
					local opened = N.ask("AttemptOpenTrinketCage", cage)
					local picked = opened and N.ask("SelectTrinketReward", cage, 3)
					N.fighting = false
					N.land()
					log(("TOY CAGE: open answered %s, reward 3 answered %s (try %d)"):format(tostring(opened), tostring(picked), tried.cage))
					return true
				end
			end
			return false
		end
		N.errandJob = errands
	end
	-- ── cultist corpses. Read live: a dead cultist is an item tagged CultistCorpse
	-- {Dead, RagdollBody, BurnFuel = 25, SoulsRequired (the Necromancer's use)}. So to the
	-- fire it is 25 fuel like any other, and once the fire is full nothing took them: 173
	-- Cultists and 83 Crossbow Cultists lay about the last long run.
	-- Where the map has a volcano they are worth far more (public guides, and the game's
	-- LavaClient): every eighth body thrown in pays Cultist Gems, a forest-gem fragment or an
	-- Infernal weapon. The lava is a part tagged OnFirePart with the attribute Volcano, and
	-- the client asks RequestLavaBurnItem:InvokeServer(body, lavaPart) when a body it has
	-- handled touches it. NOT YET SEEN LIVE (no volcano on the maps played since): every
	-- step is logged so the first volcano map shows what works.
	-- Without a volcano they go on the campfire, eight at a time, full or not. ──
	do
	local corpseAfter, corpseTried = 0, {}
	N.corpses = { burned = 0, sacrificed = 0, note = "" }
	N.volcanoLava = function()
		for _, part in ipairs(CollectionService:GetTagged("OnFirePart")) do
			if part:GetAttribute("Volcano") and part:IsDescendantOf(workspace) and not part:GetAttribute("NoItemBurning") then
				return part
			end
		end
	end
	local function volcanoLava()
		for _, part in ipairs(CollectionService:GetTagged("OnFirePart")) do
			if part:GetAttribute("Volcano") and part:IsDescendantOf(workspace) and not part:GetAttribute("NoItemBurning") then
				return part
			end
		end
	end
	local function corpses()
		if Config.N99Corpses == false or os.clock() < corpseAfter or N.campAlarm then
			return false
		end
		-- (the volcano takes them from anywhere, so that needs neither daylight nor health)
		if not (N.corpses.afar and volcanoLava()) and (World.state ~= "Day" or World.health < World.maxHealth * 0.8) then
			return false
		end
		corpseAfter = os.clock() + 5
		local fire = N.firePosition()
		local bodies = {}
		for _, item in ipairs(N.items()) do
			if item:HasTag("CultistCorpse") and item.PrimaryPart and not item:GetAttribute("Locked") and item:GetAttribute("Owner") == nil and (corpseTried[item] or 0) < 2 and (Config.N99Teleport or inRange(item.PrimaryPart.Position)) and safe(item.PrimaryPart.Position) then
				bodies[#bodies + 1] = item
			end
		end
		if #bodies == 0 then
			corpseAfter = os.clock() + 30
			return false
		end
		local lava = volcanoLava()
		-- a clump of up to eight around the one nearest the camp
		table.sort(bodies, function(a, b)
			return N.gap(a.PrimaryPart.Position, fire) < N.gap(b.PrimaryPart.Position, fire)
		end)
		local first = bodies[1]
		local batch = {}
		for _, item in ipairs(bodies) do
			if #batch < 8 and N.gap(item.PrimaryPart.Position, first.PrimaryPart.Position) < 50 then
				batch[#batch + 1] = item
				corpseTried[item] = (corpseTried[item] or 0) + 1
			end
		end
		local function grab()
			N.hover(first.PrimaryPart.Position + Vector3.new(0, #N.enemies(40, first.PrimaryPart.Position) > 0 and 40 or 8, 0))
			task.wait(0.9)
			for _, item in ipairs(batch) do
				N.send("RequestStartDraggingItem", item)
			end
			local waited = os.clock()
			while os.clock() - waited < 1.8 do
				local all = true
				for _, item in ipairs(batch) do
					if item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId then
						all = false
					end
				end
				if all then
					break
				end
				task.wait(0.05)
			end
		end
		if lava then
			-- first from where they lie: if the server takes a body without it being carried
			-- there, the trip is saved
			say("Corpses", ("%d to the volcano"):format(#batch))
			local before = World.health
			local taken, answers = 0, {}
			local probe = N.ask("RequestLavaBurnItem", first, lava)
			answers[#answers + 1] = "from afar: " .. tostring(type(probe) == "table" and probe.Success or probe)
			if type(probe) == "table" and probe.Success then
				-- VERIFIED on the first volcano map: "from afar: true", 4 of 4 taken from 1,142
				-- studs without touching them. So every body on the map goes, not one clump.
				taken += 1
				N.corpses.afar = true
				batch = bodies
				for index = 2, #bodies do
					local result = N.ask("RequestLavaBurnItem", bodies[index], lava)
					if type(result) == "table" and result.Success then
						taken += 1
					end
				end
			elseif probe == nil and (N.corpses.afar or (N.corpses.nils or 0) < 3) then
				N.corpses.nils = (N.corpses.nils or 0) + 1
				-- no answer at all, on a map where it has worked from afar: a body too fresh
				-- or a slow server. Asked again shortly; not carried there, not locked out.
				for _, item in ipairs(batch) do
					corpseTried[item] = 0
				end
				corpseAfter = os.clock() + 20
				return false
			else
				grab()
				N.noCatch = os.clock() + 6
				N.hoverFree = true
				N.hover(lava.Position + Vector3.new(0, 45, 0))
				task.wait(1.2)
				for _, item in ipairs(batch) do
					if item:IsDescendantOf(workspace) and item.PrimaryPart and item:GetAttribute("Owner") == localPlayer.UserId then
						item:PivotTo(CFrame.new(lava.Position + Vector3.new(0, 3, 0)))
						task.wait(0.35)
						local result = N.ask("RequestLavaBurnItem", item, lava)
						if type(result) == "table" and result.Success then
							taken += 1
						else
							answers[#answers + 1] = "carried: " .. tostring(type(result) == "table" and (result.Message or result.Reason or result.Success) or result)
							N.send("StopDraggingItem", item)
						end
					end
				end
				N.hover(fire + Vector3.new(10, 30, 0))
				task.wait(0.5)
				N.hoverFree = false
				N.land()
			end
			N.refresh()
			N.corpses.sacrificed += taken
			N.corpses.note = ("volcano took %d of %d (%d in all)"):format(taken, #batch, N.corpses.sacrificed)
			log(("CORPSES: volcano took %d of %d (%d sacrificed in all; rewards come every eighth); answers: %s; health %d -> %d"):format(taken, #batch, N.corpses.sacrificed, table.concat(answers, "; "):sub(1, 200), before, World.health))
			corpseAfter = os.clock() + (taken > 0 and 1 or 600)
			return true
		end
		-- no volcano: the campfire
		say("Corpses", ("burning %d on the campfire"):format(#batch))
		local fuelBefore = World.fuel
		if N.gap(first.PrimaryPart.Position, fire) > 50 then
			grab()
		end
		N.hover(fire + Vector3.new(0, 16, 6))
		task.wait(0.7)
		local mainFire = N.camp() and (N.camp():FindFirstChild("MainFire") or N.camp():FindFirstChild("Campfire"))
		local gone = 0
		for _, item in ipairs(batch) do
			if item:IsDescendantOf(workspace) and item.PrimaryPart then
				if item:GetAttribute("Owner") ~= localPlayer.UserId then
					N.send("RequestStartDraggingItem", item)
					local waited = os.clock()
					while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - waited < 1.2 do
						task.wait(0.05)
					end
				end
				if item:IsDescendantOf(workspace) and item.PrimaryPart and item:GetAttribute("Owner") == localPlayer.UserId then
					item:PivotTo(CFrame.new(fire + Vector3.new(0, 4, 0)))
					task.wait(0.3)
					if item:IsDescendantOf(workspace) and mainFire then
						N.send("RequestBurnItem", mainFire, item)
					end
					local waited = os.clock()
					while item:IsDescendantOf(workspace) and os.clock() - waited < 1.5 do
						task.wait(0.05)
					end
					if item:IsDescendantOf(workspace) then
						N.send("StopDraggingItem", item)
					else
						gone += 1
					end
				end
			end
		end
		N.land()
		N.refresh()
		N.corpses.burned += gone
		local left = #bodies - gone
		N.corpses.note = ("burned %d of %d (%d in all), %d left"):format(gone, #batch, N.corpses.burned, left)
		if N.corpses.burned <= 40 or gone < #batch or N.corpses.burned % 80 < 8 then
			log(("CORPSES: burned %d of %d on the campfire (%d in all, %d still lying); fire %d -> %d/%d"):format(gone, #batch, N.corpses.burned, left, fuelBefore, World.fuel, World.fuelTarget))
		end
		corpseAfter = os.clock() + (gone > 0 and 1 or 300)
		return true
	end
	N.corpsesJob = corpses
	end
	-- ── tidying up: thousands of loose things nobody will ever use pile up over a long run
	-- (2,399 raw steaks by Day 950). In spare time the surplus goes into the Biofuel
	-- Processor eight at a time - verified live: a steak, a wolf pelt and a boar tusk set on
	-- its TouchZone were all taken. What it gives back is logged. ──
	do
	local TIDY_KEEP = { Steak = 150, Morsel = 80, ["Wolf Pelt"] = 20, ["Boar Tusk"] = 12, Salmon = 150, Swordfish = 120, ["Morsel?"] = 0, Ribs = 20 }
	local tidyAfter = 0
	N.tidy = { fed = 0, note = "" }
	local function tidy()
		if Config.N99Tidy == false or os.clock() < tidyAfter or N.campAlarm or World.state ~= "Day" then
			return false
		end
		tidyAfter = os.clock() + 8
		local structures = workspace:FindFirstChild("Structures")
		local processor = structures and structures:FindFirstChild("Biofuel Processor")
		local zone = processor and processor:FindFirstChild("TouchZone")
		local allow = processor and processor:FindFirstChild("AllowProcess")
		if not (zone and allow) then
			tidyAfter = os.clock() + 300
			return false
		end
		-- Each thing comes back as three Biofuel (25 fuel apiece), so feeding it faster than the
		-- fire burns only swaps one heap for a bigger one: 16 steaks became 48 Biofuel. It
		-- runs only while fewer than 30 Biofuel lie about - the waste then is the fire's fuel.
		local count, lists, biofuel, cans = {}, {}, 0, {}
		for _, item in ipairs(N.items()) do
			if item.Name == "Biofuel" then
				biofuel += 1
				if item.PrimaryPart and #cans < 8 and N.gap(item.PrimaryPart.Position, processor:GetPivot().Position) < 40 then
					cans[#cans + 1] = item
				end
			end
			local keep = TIDY_KEEP[item.Name]
			if keep and item.PrimaryPart and not item:GetAttribute("Locked") and item:GetAttribute("Owner") == nil and allow:GetAttribute((item.Name:gsub("%W", "_"))) then
				count[item.Name] = (count[item.Name] or 0) + 1
				lists[item.Name] = lists[item.Name] or {}
				table.insert(lists[item.Name], item)
			end
		end
		-- The Biofuel is burned as soon as the fire has room for it (25 apiece cannot be
		-- refused the way a barrel can), not only when the bar falls to 80%: 102 of them lay
		-- waiting with the fire at 89%.
		local room = math.floor(((World.fuelTarget or 0) - (World.fuel or 0)) / 27)
		if #cans > 0 and room >= 2 and Config.N99LevelFire then
			local batch = math.min(#cans, room, 8)
			say("Tidying", ("%d Biofuel onto the fire"):format(batch))
			local before = World.fuel
			N.hover(processor:GetPivot().Position + Vector3.new(0, 20, 0))
			task.wait(0.5)
			local running, took = 0, 0
			for index = 1, batch do
				running += 1
				task.spawn(function()
					local ok, gained = pcall(Act.burn, cans[index])
					if ok and (gained or 0) > 0 then
						took += 1
					end
					running -= 1
				end)
				task.wait(0.12)
			end
			local waited = os.clock()
			while running > 0 and os.clock() - waited < 6 do
				task.wait(0.05)
			end
			N.land()
			N.refresh()
			N.tidy.burned = (N.tidy.burned or 0) + took
			if (N.tidy.burned or 0) <= 40 or took < batch then
				log(("TIDY: burned %d of %d Biofuel: fire %d -> %d/%d (%d burned in all, %d left)"):format(took, batch, before, World.fuel, World.fuelTarget, N.tidy.burned, biofuel - took))
			end
			if took == 0 then
				tidyAfter = os.clock() + 120
			end
			return true
		end
		if biofuel >= 30 then
			N.tidy.note = biofuel .. " Biofuel waiting to be burned; nothing more is fed until the fire uses it"
			tidyAfter = os.clock() + 120
			return false
		end
		local worst, over
		for name, total in pairs(count) do
			local extra = total - TIDY_KEEP[name]
			if extra > 0 and (not over or extra > over) then
				worst, over = name, extra
			end
		end
		if not worst then
			N.tidy.note = "nothing in surplus the processor takes"
			tidyAfter = os.clock() + 300
			return false
		end
		-- the ones farthest from the camp first, a clump of up to eight
		local fire = N.firePosition()
		table.sort(lists[worst], function(a, b)
			return N.gap(a.PrimaryPart.Position, fire) > N.gap(b.PrimaryPart.Position, fire)
		end)
		-- of forty tried, the one with the most of its kind around it: a full load per trip
		local first, crowd = nil, -1
		local pool = lists[worst]
		for try = 1, math.min(40, #pool) do
			local item = pool[try <= 10 and try or math.random(#pool)]
			local at = item.PrimaryPart.Position
			if safe(at) and inRange(at) then
				local around = 0
				for _, other in ipairs(pool) do
					if N.gap(other.PrimaryPart.Position, at) < 45 then
						around += 1
						if around >= 8 then
							break
						end
					end
				end
				if around > crowd then
					first, crowd = item, around
				end
				if crowd >= 8 then
					break
				end
			end
		end
		if not first then
			tidyAfter = os.clock() + 120
			return false
		end
		local batch = {}
		for _, item in ipairs(lists[worst]) do
			if #batch < math.min(8, over) and N.gap(item.PrimaryPart.Position, first.PrimaryPart.Position) < 45 then
				batch[#batch + 1] = item
			end
		end
		say("Tidying", ("%d spare %s into the biofuel processor (%d too many)"):format(#batch, worst, over))
		local fuelBefore = World.fuel
		local at = processor:GetPivot().Position
		local seen = {}
		local watch = workspace.Items.ChildAdded:Connect(function(item)
			task.wait(0.4)
			if item.Parent and item.Name ~= worst and N.gap(item:GetPivot().Position, at) < 45 then
				seen[item.Name] = (seen[item.Name] or 0) + 1
			end
		end)
		N.hover(first.PrimaryPart.Position + Vector3.new(0, 8, 0))
		task.wait(0.9)
		for _, item in ipairs(batch) do
			N.send("RequestStartDraggingItem", item)
		end
		local held = os.clock()
		while os.clock() - held < 2 do
			local all = true
			for _, item in ipairs(batch) do
				if item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId then
					all = false
				end
			end
			if all then
				break
			end
			task.wait(0.05)
		end
		local grabbed = 0
		for _, item in ipairs(batch) do
			if item.Parent and item:GetAttribute("Owner") == localPlayer.UserId then
				grabbed += 1
			end
		end
		local fromGap = N.gap(first.PrimaryPart and first.PrimaryPart.Position or at, at)
		N.hover(at + Vector3.new(0, 9, 0))
		-- Measured with the machine's touch zone switched off on this client: six steaks set
		-- on it and asked for directly all came back Success=true (0.3 s and 1.2 s apart
		-- alike) and 18 Biofuel (25 fuel each) lay beside it seconds later. Through the game's
		-- own touch handler most were lost: it deletes the thing on this client first and its
		-- request often failed, so the count lied. So: zone off, ask, count the answers.
		-- A thing carried in from far away is refused (nil, three ways tried) until it has
		-- been let go beside the machine and picked up again there; then it is taken every time
		-- (4 of 4 from 1,245 studs).
		task.wait(1.2)
		local gone = 0
		zone.CanTouch = false
		for index, item in ipairs(batch) do
			if item:IsDescendantOf(workspace) and item.PrimaryPart and item:GetAttribute("Owner") == localPlayer.UserId then
				item:PivotTo(CFrame.new(zone.Position + Vector3.new(0, 1 + index * 0.4, 0)))
			end
		end
		task.wait(0.3)
		for _, item in ipairs(batch) do
			N.send("StopDraggingItem", item)
		end
		task.wait(0.6)
		for _, item in ipairs(batch) do
			if item:IsDescendantOf(workspace) then
				N.send("RequestStartDraggingItem", item)
			end
		end
		task.wait(0.8)
		for _, item in ipairs(batch) do
			if item:IsDescendantOf(workspace) and item.PrimaryPart and item:GetAttribute("Owner") == localPlayer.UserId then
				item:PivotTo(CFrame.new(zone.Position + Vector3.new(0, 1, 0)))
				local taken = false
				for attempt = 1, 3 do
					task.wait(0.3)
					local ok, result = pcall(N.ask, "RequestProcessToBiofuel", processor, item)
					if ok and type(result) == "table" and result.Success then
						taken = true
						break
					end
				end
				if taken then
					gone += 1
				else
					N.send("StopDraggingItem", item)
				end
			elseif item:IsDescendantOf(workspace) then
				N.send("StopDraggingItem", item)
			end
		end
		zone.CanTouch = true
		task.wait(1.5)
		watch:Disconnect()
		N.land()
		N.refresh()
		N.tidy.fed += gone
		local came = {}
		for name, total in pairs(seen) do
			came[#came + 1] = total .. " " .. name
		end
		N.tidy.note = ("%d %s taken; gave back: %s"):format(gone, worst, #came > 0 and table.concat(came, ", ") or "nothing seen")
		if N.tidy.fed <= 40 or N.tidy.fed % 80 < 8 or gone < #batch then
			log(("TIDY: %d of %d spare %s (held %d, from %d studs) into the biofuel processor (%d fed in all); fire %d -> %d; appeared by it: %s"):format(gone, #batch, worst, grabbed, fromGap, N.tidy.fed, fuelBefore, World.fuel, #came > 0 and table.concat(came, ", ") or "nothing"))
		end
		if gone == 0 then
			tidyAfter = os.clock() + 40
		end
		return true
	end
	N.tidyJob = tidy
	end
	-- ── recipe tablets (items with AddsRecipe / UpgradesRecipe, tagged CanBeGrinded: the
	-- Beekeeper's "Bee Box Recipe Tablet", "Ammo Crate Recipe Tablet", "Log Wall Recipe
	-- Tablet"): the recipe is only learned when the tablet goes through the grinder. The Bee
	-- Box was refused by the bench 27 times while its tablet lay on the ground. ──
	local tabletAfter, tabletTried = 0, {}
	local function recipeTablets()
		if os.clock() < tabletAfter or N.campAlarm then
			return false
		end
		tabletAfter = os.clock() + 30
		local site = N.camp()
		local scrapper = site and site:FindFirstChild("Scrapper")
		local part = scrapper and (scrapper:FindFirstChild("Main") or scrapper.PrimaryPart or scrapper:FindFirstChildWhichIsA("BasePart", true))
		if not part then
			return false
		end
		for _, item in ipairs(N.items()) do
			local recipe = item:GetAttribute("AddsRecipe") or item:GetAttribute("UpgradesRecipe")
			if recipe and item.PrimaryPart and not item:GetAttribute("Locked") and item:GetAttribute("Owner") == nil and (tabletTried[item] or 0) < 2 and inRange(item.PrimaryPart.Position) and safe(item.PrimaryPart.Position) then
				tabletTried[item] = (tabletTried[item] or 0) + 1
				local name = item.Name
				say("Grinding", name)
				if N.away(item) > 45 then
					N.hover(item.PrimaryPart.Position + Vector3.new(0, 9, 0))
					task.wait(0.35)
				end
				-- The grinder is the bench (RequestScrapItem on CraftingBench, as for scrap): set
				-- down in the old Scrapper's mouth a Boost Pad tablet stayed there, answer nil.
				local okScrap, done = pcall(Act.scrap, item)
				local result = { Success = okScrap and done or tostring(N.scrapWhy) }
				task.wait(1.5)
				local learned = false
				for line, at in pairs(N.prompts_ and N.prompts_.popups or {}) do
					if os.clock() - at < 12 and line:find("recipe has been", 1, true) then
						learned = true
					end
				end
				local gone = learned or item.Parent == nil or not item:IsDescendantOf(workspace)
				N.land()
				log(("TABLET %s (recipe %s) into the grinder: %s"):format(name, tostring(recipe), gone and "learned" or ("still there, answer " .. tostring(type(result) == "table" and result.Success or result))))
				if gone then
					for key in pairs(craftFails) do
						craftFails[key] = nil
					end
				end
				return true
			end
		end
		return false
	end
	-- ── machines a gem sets going (from the game's GemActivateClient): the Respawn Capsule
	-- ("next player to die after charging will respawn here instantly" - the run's life
	-- insurance; RequestRechargeRespawnBeacon:FireServer(capsule)) and the Weather Machine
	-- ("no rain or thunderstorms for 3 days"; RequestClearWeather:InvokeServer(machine)).
	-- The night skipper keeps first call on gems. ──
	local gemAfter = 0
	N.gemMachines = { capsule = "", weather = "" }
	local function attrLine(thing)
		local out = {}
		for key, value in pairs(thing:GetAttributes()) do
			out[#out + 1] = key .. "=" .. tostring(value)
		end
		table.sort(out)
		return table.concat(out, ", ")
	end
	local function gemMachines()
		if Config.N99CraftMachines == false or os.clock() < gemAfter then
			return false
		end
		gemAfter = os.clock() + 20
		local structures = workspace:FindFirstChild("Structures")
		local capsule = structures and structures:FindFirstChild("Respawn Capsule")
		if capsule then
			local cost = tonumber(capsule:GetAttribute("RechargeCost") or capsule:GetAttribute("GemPrice") or capsule:GetAttribute("UseCost")) or 1
			local ready = capsule:GetAttribute("Charged") or capsule:GetAttribute("Active") or capsule:GetAttribute("Ready") or capsule:GetAttribute("Recharged")
			if not ready and World.gems >= cost + 2 and os.clock() > (N.gemMachines.capsuleTry or 0) then
				N.gemMachines.capsuleTry = os.clock() + 300
				say("Charging", "the Respawn Capsule")
				local before, gems = attrLine(capsule), World.gems
				if N.away(capsule) > 40 then
					Travel.to(N.pivot(capsule), 12, onlyDeath, 30)
				end
				N.send("RequestRechargeRespawnBeacon", capsule)
				task.wait(1.5)
				N.refresh()
				N.gemMachines.capsule = attrLine(capsule)
				log(("RESPAWN CAPSULE: asked to charge (cost %d): gems %d -> %d; before {%s}; after {%s}"):format(cost, gems, World.gems, before, N.gemMachines.capsule))
				return true
			end
		end
		local machine = structures and structures:FindFirstChild("Weather Machine")
		if machine then
			local cost = tonumber(machine:GetAttribute("UseCost") or machine:GetAttribute("GemPrice") or machine:GetAttribute("RechargeCost")) or 1
			local readyAt = tonumber(workspace:GetAttribute("WeatherMachineReadyAt")) or 0
			if workspace:GetServerTimeNow() >= readyAt and World.gems >= cost + 7 and os.clock() > (N.gemMachines.weatherTry or 0) then
				N.gemMachines.weatherTry = os.clock() + 120
				say("Charging", "the Weather Machine")
				local before, gems, weather = attrLine(machine), World.gems, tostring(workspace:GetAttribute("Weather"))
				if N.away(machine) > 40 then
					Travel.to(N.pivot(machine), 12, onlyDeath, 30)
				end
				local result = N.ask("RequestClearWeather", machine)
				task.wait(1.5)
				N.refresh()
				N.gemMachines.weather = attrLine(machine)
				log(("WEATHER MACHINE: asked to clear the weather (cost %d): %s; gems %d -> %d; weather %s -> %s; ready again in %.0fs; before {%s}; after {%s}"):format(cost, type(result) == "table" and tostring(result.Success) or tostring(result), gems, World.gems, weather, tostring(workspace:GetAttribute("Weather")), (tonumber(workspace:GetAttribute("WeatherMachineReadyAt")) or 0) - workspace:GetServerTimeNow(), before, N.gemMachines.weather))
				return true
			end
		end
		return false
	end
	-- ── the caves' fortresses (Map.Caves.CaveLevelN.Functional, CaveFortress=true): ten waves
	-- of Shadow and Darkstring Cultists (70 health, reach 4) started from Wave1's trigger zone,
	-- like the stronghold. Cleared, the room is Unlocked and its two statues offer a blessing
	-- for the run (seen: Bat "decreases hunger rate", Ram "decreases amount of lightning",
	-- Owl "decreases chance of rain", Deer "increases day length and decreases night length"
	-- - never the Deer: longer days mean fewer nights, and nights are what move the counter).
	-- From the game's code: BlessingCompressButton:FireServer(statues) then
	-- RequestSelectBlessing:FireServer(statue). Only with the Respawn Capsule charged. ──
	local caveAfter = 0
	N.cave = { note = "", blessed = 0 }
	local BLESSING_ORDER = { "Bat", "Ram", "Owl" }
	-- The blessings, seen from inside (Day 1238): each room from the second on holds a
	-- BlessingStatues model {BlessingOption1, BlessingOption2, CrystalName, BlessingSelected}
	-- with Statue1 and Statue2, each holding the animal's model {BlessingStatue=true,
	-- Description}. Room 2: Deer/Bat (Bat taken, "Decreases hunger rate"), room 3: Deer/Bat,
	-- room 4: Bat/Ram ("Decreases amount of lightning"), room 5: Ram/Owl ("Decreases chance
	-- of rain"). The model's own pivot is nowhere near it, so the place to stand is the
	-- room's Button. BlessingCompressButton:FireServer(statues), then
	-- RequestSelectBlessing:FireServer(animal).
	local function caveBlessings(caves, book)
		book.blessTries = book.blessTries or {}
		local pending
		for number = 2, 5 do
			local level = caves:FindFirstChild("CaveLevel" .. number)
			local works = level and level:FindFirstChild("Functional")
			if works and works:GetAttribute("Unlocked") and (book.blessTries[number] or 0) < 3 and not (book.blessDone and book.blessDone[number]) then
				pending = pending or number
			end
			-- a room with no waves still has a detonator for its own mouth
			if works and works:GetAttribute("Unlocked") and typeof(workspace:GetAttribute("CaveTeleport_Entrance" .. number)) ~= "CFrame" and not (works:FindFirstChild("EnemyWaves12") or works:FindFirstChild("EnemyWaves345")) and (book.blessTries["d" .. number] or 0) < 2 then
				pending = pending or number
			end
		end
		if not pending then
			return false
		end
		local health = World.health
		say("Cave fortress", "the blessings")
		N.noCatch = os.clock() + 5
		local entered = N.ask("RequestCaveTeleport", "Entrance1", workspace:GetServerTimeNow() + 0.5)
		task.wait(1.6)
		if N.root().Position.X < 5000 and N.root().Position.Y > -300 then
			log(("CAVE blessings: the door did not take me in (%s)"):format(tostring(entered)))
			return true
		end
		N.fighting, N.hoverFree = true, true
		book.blessDone = book.blessDone or {}
		local report = {}
		for number = pending, 5 do
			local level = caves:FindFirstChild("CaveLevel" .. number)
			local works = level and level:FindFirstChild("Functional")
			N.refresh()
			if works and works:GetAttribute("Unlocked") and typeof(workspace:GetAttribute("CaveTeleport_Entrance" .. number)) ~= "CFrame" and not (works:FindFirstChild("EnemyWaves12") or works:FindFirstChild("EnemyWaves345")) and (book.blessTries["d" .. number] or 0) < 2 then
				book.blessTries["d" .. number] = (book.blessTries["d" .. number] or 0) + 1
				local stand = works:FindFirstChild("Button") or works:FindFirstChild("CaveExit")
				N.hover(stand:GetPivot().Position + Vector3.new(0, 40, 0))
				task.wait(2.5)
				local detonator = works:FindFirstChild("Detonator")
				if detonator then
					N.hover(detonator:GetPivot().Position + Vector3.new(0, 12, 0))
					task.wait(0.6)
					N.send("RequestDetonateCaveEntrance", detonator)
					task.wait(2.5)
					report[#report + 1] = ("room %d: detonator asked for, Detonated=%s, way in now %s"):format(number, tostring(detonator:GetAttribute("Detonated")), tostring(typeof(workspace:GetAttribute("CaveTeleport_Entrance" .. number)) == "CFrame"))
				end
			end
			if works and works:GetAttribute("Unlocked") and (book.blessTries[number] or 0) < 3 and not book.blessDone[number] and World.health >= World.maxHealth * 0.7 then
				book.blessTries[number] = (book.blessTries[number] or 0) + 1
				local stand = works:FindFirstChild("Button") or works:FindFirstChild("CaveExit")
				N.hover(stand:GetPivot().Position + Vector3.new(0, 40, 0))
				local statues
				local looked = os.clock()
				while os.clock() - looked < 5 do
					statues = works:FindFirstChild("BlessingStatues")
					if statues and statues:FindFirstChild("Statue1") and statues:FindFirstChild("Statue2") then
						break
					end
					task.wait(0.3)
				end
				if not (statues and statues:FindFirstChild("Statue1")) then
					report[#report + 1] = ("room %d: statues never loaded"):format(number)
				elseif statues:GetAttribute("BlessingSelected") ~= nil then
					book.blessDone[number] = true
					report[#report + 1] = ("room %d: already chosen"):format(number)
				else
					local options, names = {}, {}
					for _, thing in ipairs(statues:GetDescendants()) do
						if thing:GetAttribute("BlessingStatue") and not options[thing.Name] then
							options[thing.Name] = thing
							names[#names + 1] = thing.Name
						end
					end
					local pick
					for _, name in ipairs(BLESSING_ORDER) do
						pick = pick or options[name]
					end
					if not pick then
						book.blessDone[number] = true
						report[#report + 1] = ("room %d: offered %s, nothing wanted"):format(number, table.concat(names, "/"))
					else
						local button = works:FindFirstChild("Button")
						local near = button and button:GetPivot().Position or stand:GetPivot().Position
						N.hover(near + Vector3.new(0, 10, 0))
						task.wait(0.7)
						N.send("BlessingCompressButton", statues)
						task.wait(1.6)
						N.send("RequestSelectBlessing", pick)
						local asked = os.clock()
						while os.clock() - asked < 4 and statues:GetAttribute("BlessingSelected") == nil do
							task.wait(0.2)
						end
						local got = statues:GetAttribute("BlessingSelected")
						if got ~= nil then
							book.blessDone[number] = true
							N.cave.blessed += 1
						end
						report[#report + 1] = ("room %d: offered %s, asked for %s (%s): selected=%s"):format(number, table.concat(names, "/"), pick.Name, tostring(pick:GetAttribute("Description")), tostring(got))
					end
				end
			end
		end
		pcall(N.ask, "RequestCaveTeleport", "Exit1", workspace:GetServerTimeNow() + 0.5)
		task.wait(0.6)
		N.hover(N.firePosition() + Vector3.new(10, 30, 0))
		task.wait(0.4)
		N.hoverFree, N.fighting = false, false
		N.land()
		N.refresh()
		N.cave.note = "blessings: " .. table.concat(report, "; ")
		log(("CAVE blessings: %s; health %d -> %d"):format(table.concat(report, "; "), health, World.health))
		return true
	end
	local function caveFortress()
		if Config.N99Caves ~= true or os.clock() < caveAfter or N.campAlarm or World.state ~= "Day" or (World.left or 0) < 110 or World.health < World.maxHealth * 0.9 then
			return false
		end
		caveAfter = os.clock() + 120
		if not (N.multiplier and (N.multiplier.nowBeds or 0) >= 4 and ((N.multiplier.nowKids or 0) >= 4 or Config.N99Kids == false)) then
			return false
		end
		local structures = workspace:FindFirstChild("Structures")
		local capsule = structures and structures:FindFirstChild("Respawn Capsule")
		if not (capsule and capsule:GetAttribute("Charged")) then
			N.cave.note = "waiting for a charged Respawn Capsule"
			return false
		end
		local map = workspace:FindFirstChild("Map")
		local caves = map and map:FindFirstChild("Caves")
		local tool = N.bestTool("enemy")
		if not caves or not tool then
			caveAfter = os.clock() + 600
			return false
		end
		getgenv().N99CaveDone = getgenv().N99CaveDone and getgenv().N99CaveDone.job == game.JobId and getgenv().N99CaveDone or { job = game.JobId, rooms = {}, tries = {} }
		local book = getgenv().N99CaveDone
		if caveBlessings(caves, book) then
			caveAfter = os.clock() + 20
			return true
		end
		-- In order, 1 to 5.
		local fort, entry
		for number = 1, 5 do
			local level = caves:FindFirstChild("CaveLevel" .. number)
			local works = level and level:FindFirstChild("Functional")
			local door = works and (works:FindFirstChild("Button") or works:FindFirstChild("Gate") or works:FindFirstChild("CaveExit") or works:FindFirstChild("CaveTeleport"))
			-- "Unlocked" only says the room can be walked into (room 1 is, from the start, with
			-- its waves still waiting); a room is done when this run cleared it.
			-- only the server's own CaveCleared says a room is done (an early version wrote
			-- room 2 down as done after a quiet spell with its last wave still standing)
			if works and (works:GetAttribute("CaveCleared") or not (works:FindFirstChild("EnemyWaves12") or works:FindFirstChild("EnemyWaves345"))) then
				-- (room 5 has no waves at all: a BatDoor, a detonator and statues)
				book.rooms[level.Name] = true
			elseif door and (book.tries[level.Name] or 0) < 6 and (number == 1 or works:GetAttribute("CaveSetUp") or works:GetAttribute("Unlocked")) then
				fort, entry = works, door
				break
			end
		end
		if not fort then
			N.cave.note = "every cave fortress that is open is cleared, or was tried six times"
			caveAfter = os.clock() + 300
			return false
		end
		local room = fort.Parent.Name
		book.tries[room] = (book.tries[room] or 0) + 1
		local started, health = os.clock(), World.health
		say("Cave fortress", room)
		N.fighting, N.hoverFree = true, true
		local links = {}
		local function leave(why)
			for _, link in ipairs(links) do
				link:Disconnect()
			end
			table.clear(links)
			if N.root().Position.X > 5000 or N.root().Position.Y < -300 then
				pcall(N.ask, "RequestCaveTeleport", "Exit1", workspace:GetServerTimeNow() + 0.5)
				task.wait(0.6)
			end
			N.hover(N.firePosition() + Vector3.new(10, 30, 0))
			task.wait(0.4)
			N.hoverFree, N.fighting = false, false
			N.land()
			N.loudBats()
			N.refresh()
			N.cave.note = room .. ": " .. why
			log(("CAVE %s: %s after %ds; health %d -> %d"):format(room, why, os.clock() - started, health, World.health))
			return true
		end
		local spot = entry:GetPivot().Position
		-- In through the cave's own door first (RequestCaveTeleport:InvokeServer("EntranceN",
		-- server time + 0.5), from the game's code): flown to directly, the fortress waves
		-- never started.
		-- Only Entrance1 exists as a way in (workspace.CaveTeleport_Entrance1; "Entrance2"
		-- answered nil): the other mouths are blocked until their room's detonator is used.
		local door = "Entrance1"
		-- A room whose detonator has been used has its own mouth (Entrance2 appeared so).
		for number = tonumber(room:match("(%d+)$")) or 1, 2, -1 do
			if typeof(workspace:GetAttribute("CaveTeleport_Entrance" .. number)) == "CFrame" then
				door = "Entrance" .. number
				break
			end
		end
		local lastExit, lastReset = tonumber(localPlayer:GetAttribute("LastCaveExit")) or 0, tonumber(workspace:GetAttribute("LastCaveReset")) or 0
		N.noCatch = os.clock() + 5
		local entered = N.ask("RequestCaveTeleport", door, workspace:GetServerTimeNow() + 0.5)
		task.wait(1.6)
		log(("CAVE %s: asked to enter by %s: %s (last exit %.0f, last reset %.0f, locked %s); now %d studs from its fortress"):format(room, door, type(entered) == "table" and tostring(entered.Success) or tostring(entered), lastExit, lastReset, tostring(workspace:GetAttribute("CavesLocked")), N.gap(N.root().Position, spot)))
		if N.root().Position.X < 5000 and N.root().Position.Y > -300 then
			return leave("the door did not take me in")
		end
		if not N.quietBats() then
			return leave("the Bat's scream could not be switched off")
		end
		-- Measured live in room 1: Wave1's TriggerZone is a box (28 x 18 x 35) on the cave
		-- floor; walked through on the ground, two Shadow Cultists stood there two seconds
		-- later (a touch sent from 44 studs up did nothing). The later waves have no zone:
		-- each needs the one before it cleared (RequiresZoneCleared1), the last is WaveF.
		-- Level-1 cultists: 150 health, weapon damage 5.
		N.hover(N.root().Position + Vector3.new(0, 40, 0))
		local waited = os.clock()
		local waves, zone
		while os.clock() - waited < 8 do
			task.wait(0.4)
			local level = tonumber(fort:GetAttribute("Level")) or 1
			waves = fort:FindFirstChild(level <= 2 and "EnemyWaves12" or "EnemyWaves345") or fort:FindFirstChild("EnemyWaves12")
			zone = waves and waves:FindFirstChild("Wave1") and waves.Wave1:FindFirstChild("TriggerZone")
			if zone then
				break
			end
			-- the room loads only from nearby
			N.hover(spot + Vector3.new(0, 45, 0))
		end
		if not zone then
			return leave("its trigger zone never loaded")
		end
		local centre = zone.Position
		local function attrLineOf(thing)
			local list = {}
			for key, value in pairs(thing:GetAttributes()) do
				list[#list + 1] = key .. "=" .. tostring(value)
			end
			table.sort(list)
			return table.concat(list, ",")
		end
		local function crossZone()
			local hit = workspace:Raycast(zone.Position + Vector3.new(0, 4, 0), Vector3.new(0, -90, 0))
			local floor = (hit and hit.Position or zone.Position - Vector3.new(0, zone.Size.Y / 2, 0)) + Vector3.new(0, 3.2, 0)
			local along = zone.Size.X < zone.Size.Z and zone.CFrame.RightVector or zone.CFrame.LookVector
			N.land()
			for step = -6, 6 do
				N.character():PivotTo(CFrame.new(floor + along * (step * 0.5)))
				task.wait(0.06)
			end
			pcall(function()
				firetouchinterest(N.root(), zone, 0)
				task.wait(0.1)
				firetouchinterest(N.root(), zone, 1)
			end)
			for step = 6, -6, -1 do
				N.character():PivotTo(CFrame.new(floor + along * (step * 0.5)))
				task.wait(0.06)
			end
			N.hover(zone.Position + Vector3.new(0, 44, 0))
		end
		local before = attrLineOf(fort)
		local quiet, touched, kills, cleared = os.clock(), 0, 0, false
		-- where each wave appears, in order, and everything that arrives while the fight runs
		local spawnSpots, arrivals = {}, {}
		do
			local list = waves:GetChildren()
			table.sort(list, function(x, y)
				return x.Name < y.Name
			end)
			for _, wave in ipairs(list) do
				for _, child in ipairs(wave:GetChildren()) do
					local part = child.Name == "SpawnZone" and child:FindFirstChildWhichIsA("BasePart")
					if part then
						spawnSpots[#spawnSpots + 1] = part.Position
					end
				end
			end
		end
		local folder = workspace:FindFirstChild("Characters")
		local gateOpened
		local watchGate = N.remote and N.remote("UnlockGateAnimation")
		local gateLink = watchGate and watchGate:IsA("RemoteEvent") and watchGate.OnClientEvent:Connect(function(...)
			gateOpened = os.clock()
			local seen = {}
			for index = 1, select("#", ...) do
				seen[#seen + 1] = tostring((select(index, ...)))
			end
			log(("CAVE %s: the server sent UnlockGateAnimation(%s)"):format(room, table.concat(seen, ", ")))
		end)
		local arriveLink = folder and folder.ChildAdded:Connect(function(model)
			task.wait(0.3)
			local part = model:FindFirstChild("HumanoidRootPart")
			if part and part.Position.X > 5000 and #arrivals < 40 then
				arrivals[#arrivals + 1] = ("%s@%d,%d +%ds"):format(model.Name, part.Position.X, part.Position.Z, os.clock() - started)
			end
		end)
		links[#links + 1] = gateLink or nil
		links[#links + 1] = arriveLink or nil
		local visit = 0
		while N.alive and Config.N99Auto and N.alive_() and os.clock() - started < 300 do
			N.refresh()
			if N.campAlarm then
				return leave("the camp is under attack")
			end
			if World.health < World.maxHealth * 0.6 then
				caveAfter = os.clock() + 120
				return leave(("health fell to %d (%d killed)"):format(World.health, kills))
			end
			if World.state ~= "Day" or (World.left or 0) < 20 then
				return leave(("night is coming (%d killed)"):format(kills))
			end
			local target
			for _, foe in ipairs(N.enemies(900, centre)) do
				-- The Bat only screams, and its scream only hurts if this client reports it.
				-- Room 2's last wave stood 338 studs from the first one's zone and was missed
				-- by a 300-stud search: anything near any of the room's wave places counts.
				local mine = foe.distance < 300
				if not mine then
					for _, place in ipairs(spawnSpots) do
						if N.gap(foe.part.Position, place) < 130 then
							mine = true
							break
						end
					end
				end
				if mine and foe.model.Name ~= "Bat" and (not target or foe.distance < target.distance) then
					target = foe
				end
			end
			if target then
				quiet = os.clock()
				local model = target.model
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				say("Cave fortress", ("%s: %s (%d killed)"):format(room, model.Name, kills))
				local began = os.clock()
				while model.Parent and humanoid and humanoid.Health > 0 and os.clock() - began < 8 and N.alive_() and not N.campAlarm do
					local part = model:FindFirstChild("HumanoidRootPart")
					if not part then
						break
					end
					N.hover(part.Position + Vector3.new(0, 44, 0))
					tool = N.bestTool("enemy") or tool
					Act.equip(tool)
					Act.swing(model, tool)
					task.wait(swingGap(tool))
					N.refresh()
					if World.health < World.maxHealth * 0.6 then
						break
					end
				end
				if not model.Parent or not humanoid or humanoid.Health <= 0 then
					kills += 1
				end
			else
				if kills == 0 and os.clock() - touched > 6 then
					touched = os.clock()
					crossZone()
					task.wait(2.2)
				end
				-- The waves follow each other within seconds; quiet for 20 s after kills is the end.
				if N.root().Position.X < 5000 and N.root().Position.Y > -300 then
					return leave(("something took me out of the cave (%d killed)"):format(kills))
				end
				-- Measured: the room gets CaveCleared=true when its last wave (WaveF) is dead,
				-- and the next room CaveSetUp/Unlocked (room 1: 11 cultists in five waves).
				if fort:GetAttribute("CaveCleared") or (gateOpened and os.clock() - gateOpened > 3) then
					cleared = true
					break
				end
				if kills > 0 and os.clock() - quiet > 45 then
					break
				end
				-- over each wave's place in turn while nothing is in sight
				if kills > 0 and #spawnSpots > 0 then
					visit += 1
					N.hover(spawnSpots[(visit - 1) % #spawnSpots + 1] + Vector3.new(0, 44, 0))
					task.wait(2.2)
				end
				if kills == 0 and os.clock() - quiet > 40 then
					return leave("nothing came for 40s after walking through the trigger zone")
				end
				task.wait(0.3)
			end
		end
		log(("CAVE %s: arrived during the fight: %s"):format(room, #arrivals > 0 and table.concat(arrivals, "; ") or "nothing"))
		local nextRoom = caves:FindFirstChild("CaveLevel" .. ((tonumber(room:match("(%d+)$")) or 1) + 1))
		local nextWorks = nextRoom and nextRoom:FindFirstChild("Functional")
		log(("CAVE %s: fight over after %ds, %d killed, quiet end %s; room {%s} -> {%s}; next room {%s}"):format(room, os.clock() - started, kills, tostring(cleared), before, attrLineOf(fort), nextWorks and attrLineOf(nextWorks) or "none"))
		if not cleared then
			return leave(("stopped with %d kills"):format(kills))
		end
		-- its detonator opens this room's own mouth on the surface (a way in for next time)
		local detonator = fort:FindFirstChild("Detonator")
		if detonator and not detonator:GetAttribute("Detonated") then
			N.hover(detonator:GetPivot().Position + Vector3.new(0, 12, 0))
			task.wait(0.5)
			N.send("RequestDetonateCaveEntrance", detonator)
			task.wait(2)
			log(("CAVE %s: detonator asked for: {%s}; way in now %s"):format(room, attrLineOf(detonator), tostring(workspace:GetAttribute("CaveTeleport_Entrance" .. (room:match("(%d+)$") or "?")) ~= nil)))
		end
		local taken = "left for the blessing visit"
		book.rooms[room] = true
		caveAfter = os.clock() + 30
		return leave(("cleared with %d kills; blessing: %s"):format(kills, taken))
	end
	-- ── the caves' loot. Measured live (Day 1103): RequestCaveTeleport:InvokeServer(
	-- "Entrance1", server time + 0.5) answers true and sets me at workspace's
	-- CaveTeleport_Entrance1 (10237, -617, -187); "Exit1" brings me back out. Only Entrance1
	-- has that attribute (the others are "blocked" until blown open), so every room is
	-- reached through it. Inside lay eight stone chests and nine item chests, an Ammo Crate
	-- Recipe Tablet, grenades, explosive ammunition and a rifle; Shadow and Darkstring
	-- Cultists stand 116+ studs from the door and the Bat's scream only hurts if this client
	-- reports being hit. Chests open from 55 studs, so everything is done from the air:
	-- open, wait for the drops, pick up to eight, out by the door, set them down at the camp. ──
	do
	local caveLootAfter = 0
	N.caveLoot = { trips = 0, brought = 0, opened = 0, note = "" }
	local caveTried = {}
	local function caveWorth(item, unloaded)
		if (not unloaded and not item.PrimaryPart) or item:GetAttribute("Locked") or (caveTried[item] or 0) >= 2 then
			return false
		end
		local owner = item:GetAttribute("Owner")
		if owner ~= nil and owner ~= localPlayer.UserId then
			return false
		end
		if item:GetAttribute("AddsRecipe") or item:GetAttribute("UpgradesRecipe") then
			return true
		end
		local kind = N.kindOf(item)
		-- Ten visits showed what is not worth the trip: a fourth Leather Body, grenades and
		-- ammunition nothing at the camp then used. Tablets, gems, diamonds, healing, cake,
		-- alien parts, and a weapon or armour only when it beats what is worn.
		if kind == "diamond" or kind == "gem" or kind == "heal" or item.Name == "Cake" or item:GetAttribute("AlienTechId") then
			return true
		end
		if kind == "tool" or kind == "armour" then
			if unloaded then
				return false
			end
			local ok, better = pcall(upgrade, item, kind)
			return ok and better and true or false
		end
		return false
	end
	local caveSeen = {}
	local function caveLoot()
		if Config.N99CaveLoot == false or os.clock() < caveLootAfter or N.campAlarm or World.state ~= "Day" or (World.left or 0) < 100 or World.health < World.maxHealth * 0.9 then
			return false
		end
		caveLootAfter = os.clock() + 60
		local door = workspace:GetAttribute("CaveTeleport_Entrance1")
		if typeof(door) ~= "CFrame" or workspace:GetAttribute("CavesLocked") or workspace:GetAttribute("CaveResetting") then
			caveLootAfter = os.clock() + 600
			return false
		end
		if not (N.multiplier and (N.multiplier.nowBeds or 0) >= 4 and ((N.multiplier.nowKids or 0) >= 4 or Config.N99Kids == false)) then
			return false
		end
		getgenv().N99CaveLoot = getgenv().N99CaveLoot and getgenv().N99CaveLoot.job == game.JobId and getgenv().N99CaveLoot or { job = game.JobId, empty = 0, visits = 0 }
		local book = getgenv().N99CaveLoot
		-- Found empty twice in a row: nothing more comes until the cave is made anew.
		if book.empty >= 2 and (tonumber(workspace:GetAttribute("LastCaveReset")) or 0) <= (book.resetSeen or 0) then
			N.caveLoot.note = "the cave was empty on the last two visits"
			caveLootAfter = os.clock() + 900
			return false
		end
		local started, health = os.clock(), World.health
		local fire = N.firePosition()
		say("Cave", "going in for what lies there")
		N.noCatch = os.clock() + 5
		local answer = N.ask("RequestCaveTeleport", "Entrance1", workspace:GetServerTimeNow() + 0.5)
		local waited = os.clock()
		while os.clock() - waited < 3 and N.gap(N.root().Position, door.Position) > 80 do
			task.wait(0.1)
		end
		if N.gap(N.root().Position, door.Position) > 80 then
			N.caveLoot.note = ("the door did not take me in (%s)"):format(tostring(answer))
			log("CAVE LOOT: " .. N.caveLoot.note)
			-- the server may think otherwise (it answered true once while a fall-catcher
			-- had put the character back at the camp): say goodbye properly either way
			pcall(N.ask, "RequestCaveTeleport", "Exit1", workspace:GetServerTimeNow() + 0.5)
			task.wait(0.8)
			N.hover(fire + Vector3.new(10, 30, 0))
			task.wait(0.5)
			N.land()
			caveLootAfter = os.clock() + 120
			return true
		end
		book.visits += 1
		book.resetSeen = tonumber(workspace:GetAttribute("LastCaveReset")) or 0
		local origin = door.Position
		N.fighting, N.hoverFree = true, true
		N.hover(origin + Vector3.new(0, 40, 0))
		task.wait(1.2)
		local opened, held, why = 0, {}, "done"
		local function hurt()
			N.refresh()
			return World.health < math.max(World.maxHealth * 0.7, health - 25) or (N.danger and N.danger > started)
		end
		-- Only what lies near the door is loaded (the recipe tablet lay 230 studs in with no
		-- parts, just a place). With nothing loaded to fetch, go above the nearest thing that
		-- is wanted but not loaded, and wait for that part of the cave to arrive.
		local loaded = false
		for _, item in ipairs(N.items()) do
			if item.PrimaryPart and N.gap(item.PrimaryPart.Position, origin) < 1500 and (caveWorth(item) or (N.kindOf(item) == "chest" and not N.chestOpen(item) and not item:GetAttribute("Locked") and not caveTried[item])) then
				loaded = true
				break
			end
		end
		if not loaded then
			local far, gap
			for _, item in ipairs(N.items()) do
				if not item.PrimaryPart and not caveSeen[item] then
					local spot = item:GetPivot().Position
					local away = N.gap(spot, origin)
					if away < 1500 and spot.Magnitude > 10 and (caveWorth(item, true) or (N.kindOf(item) == "chest" and not N.chestOpen(item))) and (not gap or away < gap) then
						far, gap = item, away
					end
				end
			end
			if far then
				caveSeen[far] = true
				say("Cave", ("going %d studs in, to where a %s lies"):format(gap, far.Name))
				N.hover(far:GetPivot().Position + Vector3.new(0, 40, 0))
				local loading = os.clock()
				while os.clock() - loading < 4 and not far.PrimaryPart and not hurt() do
					task.wait(0.1)
				end
				log(("CAVE LOOT: went %d studs in to an unloaded %s: %s after %.1fs"):format(gap, far.Name, far.PrimaryPart and "it loaded" or "it never loaded", os.clock() - loading))
			end
		end
		-- every closed chest, from 35 studs above it
		for round = 1, 30 do
			if hurt() or os.clock() - started > 70 then
				break
			end
			local chest, gap
			for _, item in ipairs(N.items()) do
				if N.kindOf(item) == "chest" and item.PrimaryPart and not N.chestOpen(item) and not item:GetAttribute("Locked") and not caveTried[item] then
					local away = N.gap(item.PrimaryPart.Position, origin)
					if away < 1500 and (not gap or away < gap) then
						chest, gap = item, away
					end
				end
			end
			if not chest then
				break
			end
			caveTried[chest] = 1
			say("Cave", ("opening %s, %d studs in"):format(chest.Name, gap))
			N.hover(chest.PrimaryPart.Position + Vector3.new(0, 35, 0))
			task.wait(0.6)
			if Act.openChest(chest) then
				opened += 1
			end
			task.wait(0.5)
		end
		if opened > 0 then
			task.wait(1.4)
		end
		-- the best eight things that lie together
		local first
		if not hurt() then
			for _, item in ipairs(N.items()) do
				if caveWorth(item) and N.gap(item.PrimaryPart.Position, origin) < 1500 then
					if not first or (item:GetAttribute("AddsRecipe") and not first:GetAttribute("AddsRecipe")) then
						first = item
					end
				end
			end
		else
			why = ("hurt (%d -> %d)"):format(health, World.health)
		end
		if first then
			local there = first.PrimaryPart.Position
			local batch = { first }
			for _, item in ipairs(N.items()) do
				if item ~= first and #batch < 8 and caveWorth(item) and N.gap(item.PrimaryPart.Position, there) < 55 then
					batch[#batch + 1] = item
				end
			end
			for _, item in ipairs(batch) do
				caveTried[item] = (caveTried[item] or 0) + 1
			end
			say("Cave", ("picking up %d things"):format(#batch))
			local crowded = #N.enemies(45, there) > 0
			N.hover(there + Vector3.new(0, crowded and 40 or 8, 0))
			task.wait(0.9)
			for _, item in ipairs(batch) do
				N.send("RequestStartDraggingItem", item)
			end
			local grab = os.clock()
			while os.clock() - grab < 1.8 do
				local all = true
				for _, item in ipairs(batch) do
					if item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId then
						all = false
					end
				end
				if all then
					break
				end
				task.wait(0.05)
			end
			for _, item in ipairs(batch) do
				if item.Parent and item:GetAttribute("Owner") == localPlayer.UserId then
					held[#held + 1] = item
				end
			end
		end
		-- out by the door, then to the camp
		local out = N.ask("RequestCaveTeleport", "Exit1", workspace:GetServerTimeNow() + 0.5)
		local leaving = os.clock()
		while os.clock() - leaving < 3 and N.gap(N.root().Position, origin) < 500 do
			task.wait(0.1)
		end
		local home = fire + Vector3.new(16, 6, 0)
		N.hover(home)
		task.wait(1)
		local names = {}
		for index, item in ipairs(held) do
			if item.Parent and item.PrimaryPart and item:GetAttribute("Owner") == localPlayer.UserId then
				item:PivotTo(CFrame.new(home + Vector3.new(2 + index * 1.5, -2, 3)))
				names[#names + 1] = item.Name
			end
		end
		task.wait(0.6)
		for _, item in ipairs(held) do
			N.send("StopDraggingItem", item)
		end
		N.hoverFree, N.fighting = false, false
		N.land()
		N.refresh()
		N.caveLoot.trips += 1
		N.caveLoot.brought += #names
		N.caveLoot.opened += opened
		if opened == 0 and #names == 0 and why == "done" then
			book.empty += 1
		else
			book.empty = 0
		end
		N.caveLoot.note = ("visit %d: %d chests opened, brought %s"):format(book.visits, opened, #names > 0 and table.concat(names, ", ") or "nothing")
		log(("CAVE LOOT: in by Entrance1 (%s), out by Exit1 (%s) in %ds: %d chests opened, brought home %d of %d (%s); %s; health %d -> %d"):format(tostring(answer), tostring(out), os.clock() - started, opened, #names, #held, table.concat(names, ", "), why, health, World.health))
		-- more to fetch: straight back; nothing: a long rest
		caveLootAfter = os.clock() + ((#names > 0 or opened > 0) and 8 or (why == "done" and 900 or 240))
		return true
	end
	N.caveLootJob = caveLoot
	end
	-- ── the cultist stronghold: its chest and the gems beside it stay locked until it is cleared ──
	local strongholdAfter = 0
	local function stronghold()
		local map = workspace:FindFirstChild("Map")
		local place = map and map:FindFirstChild("Landmarks") and map.Landmarks:FindFirstChild("Stronghold")
		local works = place and place:FindFirstChild("Functional")
		if not works or os.clock() < strongholdAfter then
			return false
		end
		local function lockedLoot()
			local count = 0
			for _, item in ipairs(N.items()) do
				if item:GetAttribute("Locked") and N.pivot(item) and N.gap(N.pivot(item), place:GetPivot().Position) < 200 then
					count += 1
				end
			end
			return count
		end
		local opens = tonumber(works:GetAttribute("OpenTime")) or 0
		if lockedLoot() == 0 or workspace:GetServerTimeNow() < opens then
			return false
		end
		local centre = place:GetPivot().Position
		log(("STRONGHOLD: going in (level %s, %d locked things inside)"):format(tostring(works:GetAttribute("Level")), lockedLoot()))
		local started, quiet, stops = os.clock(), os.clock(), 0
		local function doors()
			local opened = 0
			for _, thing in ipairs(works:GetDescendants()) do
				if thing:IsA("Model") and thing:GetAttribute("Interaction") == "Door" and not thing:GetAttribute("DoorOpen") and N.away(thing) < 60 then
					N.native("DoorModule", "ToggleDoor", nil, thing)
					opened += 1
					task.wait(0.3)
				end
			end
			return opened
		end
		-- Each wave starts when someone steps into its trigger zone; the next needs the last one dead.
		local level = tonumber(works:GetAttribute("Level")) or 1
		local waves = works:FindFirstChild(level <= 2 and "EnemyWaves12" or "EnemyWaves345") or works:FindFirstChild("EnemyWaves12")
		local route = {}
		local function buildRoute()
			table.clear(route)
			local list = waves and waves:GetChildren() or {}
			table.sort(list, function(x, y)
				return x.Name < y.Name
			end)
			for _, wave in ipairs(list) do
				local zone = wave:FindFirstChild("TriggerZone")
				if zone and zone:IsA("BasePart") then
					route[#route + 1] = zone
				end
			end
		end
		buildRoute()
		if #route == 0 then
			-- Seen at level 4: started from the camp, the trigger zone was not loaded yet
			-- (parts stream in by distance), so there was nowhere to stand and it gave up after
			-- 110 quiet seconds. Go over the stronghold and wait for it to load.
			N.hover(centre + Vector3.new(0, 55, 0))
			local waited = os.clock()
			while #route == 0 and os.clock() - waited < 6 do
				task.wait(0.3)
				buildRoute()
			end
			log(("STRONGHOLD: trigger zones %s after %.1fs over it"):format(#route > 0 and "loaded" or "still missing", os.clock() - waited))
		end
		local index = 1
		local airTouch, airMiss
		while N.alive and Config.N99Auto and N.alive_() and os.clock() - started < 420 and os.clock() - (N.danger or 0) > 4 do
			N.refresh()
			if N.campAlarm then
				defendCamp()
			end
			say("Clearing the stronghold", ("stop %d of %d, %d still locked"):format(math.min(index, #route), #route, lockedLoot()))
			if lockedLoot() == 0 then
				log(("STRONGHOLD: cleared in %ds"):format(os.clock() - started))
				return true
			end
			if World.health < World.maxHealth * 0.65 or (N.bailed and os.clock() - N.bailed < 3) then
				goCamp("to heal before going back in", onlyDeath)
				local waited = os.clock()
				while N.alive_() and World.health < World.maxHealth * 0.9 and os.clock() - waited < 40 do
					task.wait(0.5)
					N.refresh()
				end
			end
			local pack = {}
			for _, foe in ipairs(N.enemies(110, centre)) do
				if not foe.monster and winnable(foe) then
					pack[#pack + 1] = foe
				end
			end
			if #pack > 0 then
				quiet = os.clock()
				fight(pack)
			else
				-- Nothing to kill: stand at the next stop, which is what starts the next wave.
				if #route == 0 then
					buildRoute()
				end
				local stop = route[index]
				if #N.enemies(110, centre) > 0 then
					-- Enemies are about but none was taken on just now: no point starting more.
					task.wait(0.8)
					stop = nil
				end
				if stop and stop.Parent then
					-- The next wave appears right on the stop and its crossbows fire at once (two
					-- bolts, 24 health, landed after every stand at level 2). So the touch is first
					-- sent from the air; the ground only when that started nothing.
					local function touch()
						pcall(function()
							firetouchinterest(N.root(), stop, 0)
							task.wait(0.1)
							firetouchinterest(N.root(), stop, 1)
						end)
					end
					local how = "touched from the air"
					local opened = 0
					if airTouch ~= false then
						N.hover(stop.Position + Vector3.new(0, 50, 0))
						task.wait(0.3)
						touch()
						opened = doors()
						local waited = os.clock()
						while os.clock() - waited < 2.6 and #N.enemies(110, centre) == 0 do
							task.wait(0.2)
						end
						if #N.enemies(110, centre) > 0 then
							airTouch = true
						elseif airTouch == nil then
							airMiss = (airMiss or 0) + 1
							if airMiss >= 2 then
								airTouch = false
							end
						end
					end
					if #N.enemies(110, centre) == 0 then
						how = "stood"
						Travel.exact(stop.Position + Vector3.new(0, 2, 0), 0.6)
						touch()
						opened += doors()
						-- The wave is started by the touch; wait for it from the air, not among them.
						N.hover(stop.Position + Vector3.new(0, 50, 0))
						task.wait(2.6)
					end
					stops += 1
					log(("STRONGHOLD: %s in %s, opened %d doors, %d enemies about"):format(how, stop.Parent.Name, opened, #N.enemies(110, centre)))
				end
				index = index % math.max(#route, 1) + 1
				if os.clock() - quiet > 110 then
					break
				end
			end
		end
		log(("STRONGHOLD: gave up after %ds, %d things still locked (stops made %d); why: alive %s/%s, auto %s, danger %.0fs ago, quiet %.0fs, health %d"):format(os.clock() - started, lockedLoot(), stops, tostring(N.alive), tostring(N.alive_()), tostring(Config.N99Auto), os.clock() - (N.danger or 0), os.clock() - quiet, World.health))
		-- Chased out by one of the night's unkillable things (the Owl, 52 s into a level 1
		-- that was going fine): that is not the stronghold's fault, so back in half a minute,
		-- not ten. The long wait is only for a stronghold where nothing would start.
		strongholdAfter = os.clock() + ((os.clock() - quiet < 110 and os.clock() - started < 420) and 30 or 600)
		return true
	end
	-- ── reflex: anything hostile that gets close while it is busy on the ground lifts it
	-- out of reach at once; the planner then deals with it from the air ──
	do
		local lifted, liftedFrom, clearSince
		N.loop("reflex", 0.08, function()
			if not (Config.N99Auto and Config.N99Teleport) or not N.alive_() then
				lifted = nil
				return
			end
			if N.fighting then
				lifted, clearSince = nil, nil
				return
			end
			if lifted and not N.hovering() then
				-- The planner has moved on from there.
				lifted, clearSince = nil, nil
			end
			local mine = N.root()
			local near = N.enemies(lifted and 40 or 15, lifted and liftedFrom or mine.Position)[1]
			if near and not lifted and not N.hovering() then
				lifted, liftedFrom, clearSince = true, mine.Position, nil
				N.hover(mine.Position + Vector3.new(0, 48, 0))
				N.stats.lifts = (N.stats.lifts or 0) + 1
				log(("lifted out of reach of %s (%d studs) during %s"):format(near.model.Name, near.distance, N.task))
			elseif lifted and not near then
				clearSince = clearSince or os.clock()
				if os.clock() - clearSince > 1.2 then
					lifted, clearSince = nil, nil
					if N.hovering() and not N.fighting then
						Travel.jump(liftedFrom, 2)
					end
				end
			elseif lifted then
				clearSince = nil
			end
		end)
	end
	-- ── test guard: keeps the character alive while Full Auto is paused for a live test ──
	-- A run was lost at Day 745 because a manual test left the character hovering eight studs
	-- over Mossy Wolves with Full Auto off and nothing watching its health. A test now calls
	-- N.testGuard(seconds): for that long, any hostile close by or any real loss of health sends
	-- the character high into the air, and Full Auto is switched back on when the time is up or
	-- health gets low.
	do
		local guardUntil, guardHealth = 0, nil
		function N.testGuard(seconds)
			guardUntil = os.clock() + (seconds or 120)
			local hum = N.humanoid()
			guardHealth = hum and hum.Health or 100
		end
		N.loop("testguard", 0.1, function()
			if guardUntil == 0 or LOBBY then
				return
			end
			local hum, mine = N.humanoid(), N.root()
			if not (hum and mine and N.alive_()) then
				return
			end
			if os.clock() > guardUntil then
				guardUntil = 0
				if not Config.N99Auto then
					Config.N99Auto = true
					log("test guard: time up, Full Auto back on")
				end
				return
			end
			if Config.N99Auto then
				return
			end
			local near = N.enemies(22)[1]
			if near and mine.Position.Y - N.pivot(near.model).Y > 40 then
				near = nil
			end
			local hurt = hum.Health < (guardHealth or hum.Health) - 5
			if hum.Health < hum.MaxHealth * 0.6 then
				N.hover(N.firePosition() + Vector3.new(0, 70, 0))
				Config.N99Auto = true
				guardUntil = 0
				log(("test guard: health %d, pulled back over the camp and Full Auto back on"):format(hum.Health))
			elseif near or hurt then
				guardHealth = hum.Health
				N.hover(mine.Position + Vector3.new(0, 55, 0))
				log(("test guard: %s, lifted 55 studs"):format(near and (near.model.Name .. " at " .. math.floor(near.distance) .. " studs") or "health dropped"))
				task.wait(0.6)
			end
		end)
	end
	-- ── what hurt me: every real drop in health is written down with what was near ──
	do
		local lastHealth, lastNote = nil, 0
		local seen, hooked = nil, {}
		local function detail(why)
			if not seen then
				return
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { N.character() }
			local under = workspace:Raycast(seen.position, Vector3.new(0, -80, 0), params)
			local near = {}
			local folder = workspace:FindFirstChild("Characters")
			for _, model in ipairs(folder and folder:GetChildren() or {}) do
				local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
				if part and (part.Position - seen.position).Magnitude < 70 and not model:GetAttribute("KidId") then
					near[#near + 1] = ("%s %d"):format(model.Name, (part.Position - seen.position).Magnitude)
					if #near >= 6 then
						break
					end
				end
			end
			local things = {}
			for _, item in ipairs(N.items()) do
				local where = N.pivot(item)
				if where and (where - seen.position).Magnitude < 25 and (item.Name:find("Canister", 1, true) or item.Name:find("Barrel", 1, true) or item.Name:find("TNT", 1, true) or item.Name:find("Mine", 1, true) or item.Name:find("Bomb", 1, true)) then
					things[#things + 1] = ("%s %d"):format(item.Name, (where - seen.position).Magnitude)
				end
			end
			log(("DEATH DETAIL (%s): last health %d, %.1fs before; during %s %s; %s; over %s (%s) %.0f studs down; %d from fire; fire %d/%d; hunger %d; temp %s; biome %s; near: %s; explosives near: %s"):format(
				why, seen.health, os.clock() - seen.at, seen.task, seen.detail, seen.air and "in the air" or "on the ground",
				under and under.Instance.Name or "nothing", under and under.Material.Name or "-", under and under.Distance or -1,
				N.gap(seen.position, N.firePosition()), World.fuel or -1, World.fuelTarget or -1, World.hunger or -1,
				tostring(localPlayer:GetAttribute("Temperature")), tostring(workspace:GetAttribute("Biome")),
				#near > 0 and table.concat(near, ", ") or "nothing", #things > 0 and table.concat(things, ", ") or "none"))
		end
		table.insert(N.connections, localPlayer.CharacterRemoving:Connect(function()
			detail("character removed")
		end))
		N.loop("damage", 0.1, function()
			local hum = N.humanoid()
			local mine = N.root()
			if hum and not hooked[hum] then
				hooked[hum] = true
				table.insert(N.connections, hum.Died:Connect(function()
					detail("died")
				end))
			end
			if hum and mine and hum.Health > 0 then
				seen = { position = mine.Position, health = hum.Health, at = os.clock(), task = N.task, detail = N.detail, air = N.hovering() }
			end
			if not (hum and mine) then
				lastHealth = nil
				return
			end
			local health = hum.Health
			-- LIFEGUARD. Cost a Day-88 run: the Deer walked up during a 25-second fishing cast
			-- and took 33 a hit three times while nothing was looking (the long jobs switch the
			-- ground reflex off). This runs whatever the job is: one of the night's unkillable
			-- things close by, or a real hit taken outside a fight, and it is over the lit camp
			-- at once; every long job watches N.danger and stops.
			if Config.N99Auto and not LOBBY and health > 0 and os.clock() - (N.danger or 0) > 2 then
				local why
				for _, foe in ipairs(N.enemies(130)) do
					if foe.monster then
						-- anywhere near: camp jobs only for a while; close: out at once
						N.homeUntil = os.clock() + 20
						if foe.distance <= 45 then
							why = ("%s %d studs away"):format(foe.model.Name, foe.distance)
						end
						break
					end
				end
				if not why and lastHealth and lastHealth - health >= 4 and (N.task ~= "Fighting" and N.task ~= "Defending the camp" and N.task ~= "Clearing the stronghold" and N.task ~= "Fight pit" and N.task ~= "Frog cave" and N.task ~= "Cave fortress" or health < hum.MaxHealth * (N.task == "Fight pit" and 0.3 or 0.5)) then
					why = ("hit for %d during %s"):format(lastHealth - health, tostring(N.task))
				end
				-- A jellyfish on the line stings (12 to 18, nothing near, only while fishing the
				-- top-tier water): not a reason to drop the rod and fly home.
				if why and N.task == "Fishing" and lastHealth and lastHealth - health < 25 and health > hum.MaxHealth * 0.6 and not N.enemies(60)[1] and #(N.lightning.active or {}) == 0 then
					why = nil
				end
				if why and (World.campGap or 0) > 25 then
					N.danger = os.clock()
					N.bailed = os.clock()
					N.hoverFree = true
					N.hover(N.firePosition() + Vector3.new(0, 70, 0))
					N.hoverFree = false
					log(("LIFEGUARD: %s -> over the camp at once (health %d, was doing %s %s)"):format(why, health, tostring(N.task), tostring(N.detail)))
				end
			end
			if lastHealth and lastHealth - health >= 4 then
				local nearest, nearestGap
				local folder = workspace:FindFirstChild("Characters")
				for _, model in ipairs(folder and folder:GetChildren() or {}) do
					local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
					if part and not model:GetAttribute("KidId") then
						local distance = (part.Position - mine.Position).Magnitude
						if not nearestGap or distance < nearestGap then
							nearest, nearestGap = model, distance
						end
					end
				end
				log(("HURT %d -> %d during %s [weather %s]: nearest %s at %d studs%s, hunger %d, temp %s, %d from fire, %s"):format(
					lastHealth, health, N.task, tostring(workspace:GetAttribute("Weather")), nearest and nearest.Name or "nothing", nearestGap or -1,
					nearest and N.ignored[nearest] and " (ignored!)" or "", World.hunger or -1, tostring(localPlayer:GetAttribute("Temperature")),
					World.campGap or -1, N.hovering() and "in the air" or "on the ground"))
				-- Something I chose to ignore is biting: it is real after all.
				if nearest and N.ignored[nearest] and nearestGap < 20 then
					N.ignored[nearest] = nil
				end
			end
			if lastHealth and lastHealth > 0 and health <= 0 then
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { N.character() }
				local under = workspace:Raycast(mine.Position, Vector3.new(0, -60, 0), params)
				local near = {}
				for _, foe in ipairs(N.enemies(60)) do
					near[#near + 1] = ("%s %d"):format(foe.model.Name, foe.distance)
					if #near >= 5 then
						break
					end
				end
				log(("DEATH DETAIL: health %d -> 0 during %s %s; standing on %s (%s) %.0f studs below; biome %s; weather %s; hunger %d; temp %s; %d from fire; %s; near: %s; velocity %.0f"):format(
					lastHealth, N.task, N.detail, under and under.Instance:GetFullName():sub(-60) or "nothing", under and under.Material.Name or "-", under and under.Distance or -1,
					tostring(workspace:GetAttribute("Biome")), tostring(workspace:GetAttribute("Weather")), World.hunger or -1, tostring(localPlayer:GetAttribute("Temperature")),
					World.campGap or -1, N.hovering() and "in the air" or "on the ground", table.concat(near, ", "), mine.AssemblyLinearVelocity.Magnitude))
			end
			lastHealth = health
		end)
	end
	-- ── the planner ─────────────────────────────────────────────────────────────
	local lastState, deadSince, resting, lastWasFight
	local function step()
		N.refresh()
		if not N.alive_() then
			if not deadSince then
				deadSince = os.clock()
				N.stats.deaths += 1
				log(("DIED: fuel %d, hunger %d, %d studs from the fire, last enemy damage %s"):format(World.fuel, World.hunger, World.campGap, tostring(localPlayer:GetAttribute("LastEnemyDamage"))))
			end
			say("Down", "Waiting to get back up or for the next run.")
			task.wait(1)
			return
		end
		deadSince = nil
		if World.state ~= lastState then
			-- How many days the last night was worth, against what the camp should give.
			local beds, kids = 0, 0
			for _, bed in ipairs({ "Old Bed", "Regular Bed", "Good Bed", "Giant Bed" }) do
				if have(bed) > 0 then
					beds += 1
				end
			end
			local folder = workspace:FindFirstChild("Characters")
			for _, model in ipairs(folder and folder:GetChildren() or {}) do
				if model:GetAttribute("KidId") and model:GetAttribute("Rescued") then
					kids += 1
				end
			end
			N.multiplier = N.multiplier or {}
			local m = N.multiplier
			if World.state == "Day" and m.day then
				m.last = World.day - m.day
				log(("MULTIPLIER: the night moved the counter %d -> %d (+%d) with %d beds and %d kids home"):format(m.day, World.day, m.last, m.beds or 0, m.kids or 0))
			end
			if World.state == "Night" or not m.day then
				m.day, m.beds, m.kids = World.day, beds, kids
			end
			m.nowBeds, m.nowKids = beds, kids
			log(("%s begins: fire %d/%d level %s, hunger %d, wood %d scrap %d"):format(World.state, World.fuel, World.fuelTarget, tostring(World.level), World.hunger, World.wood, World.scrap))
			lastState = World.state
		end
		local need = fireNeed()
		local name, _, short = nextCraft()
		N.goal = name and describe(name, short) or ""
		local woodShort = short and short.wood or 0
		N.scrapWanted = short ~= nil and (short.scrap or 0) > 0
		-- forest-gem fragments are only worth fetching while something still needs a green gem
		N.greenWanted = short ~= nil and (short.green or 0) > 0
		-- A standing stock of wood, so the next thing that needs it does not wait on trees.
		woodShort = math.max(woodShort, Config.N99WoodStock - World.wood)
		-- 1. Staying alive.
		if World.health < World.maxHealth * 0.55 then
			-- The heal that fits the wound: the biggest that is not mostly wasted, else the smallest.
			local missing = World.maxHealth - World.health
			local pick, pickValue
			for _, tool in ipairs(N.inventory()) do
				local value = tonumber(tool:GetAttribute("RestoreHealth")) or (tool.Name == "MedKit" and 100) or (tool.Name == "Bandage" and 50) or nil
				if value then
					local fits = value <= missing + 10
					local pickFits = pickValue and pickValue <= missing + 10
					if not pick or (fits and (not pickFits or value > pickValue)) or (not fits and not pickFits and value < pickValue) then
						pick, pickValue = tool, value
					end
				end
			end
			if pick then
				local before = World.health
				N.ask("RequestConsumeItem", pick)
				task.wait(0.4)
				N.refresh()
				log(("used %s (heals %d, was missing %d): health %d -> %d"):format(pick.Name, pickValue, missing, before, World.health))
				return
			end
		end
		if hpLow() and World.campGap > 12 then
			return goCamp("health is low")
		end
		-- Starving beats a fight that can wait: eat first unless something is on top of it.
		if Config.N99Food and World.hunger < 45 and not N.enemies(18)[1] and eat() then
			return
		end
		if defendCamp() then
			return
		end
		local near = N.enemies(math.max(reachOut(), 75))
		for index = #near, 1, -1 do
			-- Only the unkillable ones matter from that far.
			if near[index].distance > math.max(reachOut(), 30) and not near[index].monster then
				table.remove(near, index)
			end
		end
		while #near > 0 and near[#near].distance > reachOut() and winnable(near[#near]) do
			near[#near] = nil
		end
		-- One step of chores between fights, unless something is close enough to matter.
		local breather = lastWasFight and #near > 0 and near[1].distance > 22 and not near[1].monster
		lastWasFight = false
		if #near > 0 and not breather and (Config.N99Fight or not winnable(near[1])) then
			lastWasFight = true
			if hpLow() and atCamp() then
				say("Resting", "healing by the fire")
			else
				return fight(near)
			end
		end
		if World.health < World.maxHealth * (Config.N99Teleport and 0.75 or 0.6) and need ~= "urgent" and World.hunger > 30 then
			if World.campGap > 7 then
				return goCamp("to heal by the fire", onlyDeath)
			end
			say("Resting", ("healing by the fire, %d/%d"):format(World.health, World.maxHealth))
			resting = true
		elseif resting and World.health < World.maxHealth * 0.95 and need ~= "urgent" and World.hunger > 30 then
			say("Resting", ("healing by the fire, %d/%d"):format(World.health, World.maxHealth))
		else
			resting = false
		end
		if resting then
			if World.campGap > 7 then
				Travel.to(N.firePosition() + Vector3.new(5, 0, 0), 3, onlyDeath, 20)
			end
			task.wait(0.4)
			return
		end
		-- The night-skipper is charged the moment it can be, and the stronghold (its gems) is
		-- cleared the moment it opens, once the beds and kids are done.
		-- (with the kids switched off, for the Self-Preservation badge, the beds alone are "done")
		local multiplierDone = N.multiplier and (N.multiplier.nowBeds or 0) >= 4 and ((N.multiplier.nowKids or 0) >= 4 or Config.N99Kids == false)
		if need ~= "urgent" and not resting then
			if chargeSkipper() then
				return
			end
			-- Gems lying anywhere on the map go to the grinder before anything else while a
			-- build waits on them (the stronghold's own gems lay at its door for three minutes
			-- with the bench one gem short).
			if short and (short.gems or 0) > 0 and os.clock() > (N.gemRunAfter or 0) then
				N.gemsOnly = true
				local ok, did = pcall(scrapNearby, 8, 0, false)
				N.gemsOnly = nil
				N.gemRunAfter = os.clock() + (ok and did and 2 or 15)
				if ok and did then
					log(("GEM RUN: gems taken to the grinder first; now %d gems"):format(World.gems or -1))
					return
				end
			end
			-- The stronghold too, whenever the next build is waiting on gems (a run sat at
			-- Bench 3 with one gem for 14 minutes while the open stronghold came after hauling
			-- and the Mother Tree).
			if (multiplierDone or (short and (short.gems or 0) > 0)) and Config.N99Stronghold and World.health > World.maxHealth * 0.7 and World.hunger > 40 and stronghold() then
				return
			end
		end
		-- 2. The fire must never go out.
		if need == "urgent" then
			if burnNearby(8, true) then
				return
			end
			if unloadAtCamp() then
				return
			end
			if chop(function()
				return not N.alive_()
			end) then
				return
			end
		end
		-- 3. Night and dusk: be home.
		local home = Config.N99CampAtNight and (World.state == "Night" or (World.left < (Config.N99Teleport and 0 or World.campGap / 22) + 10))
		-- Just pulled away from one of the night's unkillable things: camp jobs only for a
		-- while, instead of walking straight back out to it (the Cat set the lifeguard off
		-- four times in twenty seconds).
		if os.clock() < (N.homeUntil or 0) then
			home = true
		end
		if home and World.campGap > NIGHT_RADIUS then
			return goCamp(World.state == "Night" and "it is night" or "night is coming")
		end
		-- 4. Hunger.
		if Config.N99Food and World.hunger < Config.N99EatAt and not (home and World.hunger > 40) then
			if eat() then
				return
			end
		end
		-- 5. Camp chores, whatever the hour.
		if #N.bagged() > 0 and (N.bagRoom() == 0 or home or atCamp()) then
			return unloadAtCamp()
		end
		if need and burnNearby(6, woodShort == 0 or need == "urgent", calm, home) then
			return
		end
		if chargeSkipper() then
			return
		end
		if peltTrade() then
			return
		end
		if upgradeTools() then
			return
		end
		if kidCare() or feedKids() or tasteCook() or stew() or gemMachines() or recipeTablets() then
			return true
		end
		-- The campfire's level is what opens the map, and the map is where the last kids are:
		-- measured on a fresh run, the fire reached level 4 at eight minutes and then sat at
		-- 140 of 2,240 for ten more, because feeding it past "will last the night" was left
		-- to spare time, behind roots, hauling, scrap and hunting. Until the fire is at its
		-- top level (or all four kids are home) it is fed, and trees are felled for it,
		-- before those; other jobs still get every second turn.
		-- Until the bench is at 3 the fire and the class hunt only get every second turn: two
		-- short runs sat at Bench 1 with no wood or scrap for eight minutes while those two
		-- handed the turn back and forth.
		if N.hardModeJob() or N.riftJob() or N.mazeJob() or N.errandJob() or (N.xmasJob and N.xmasJob()) then
			return true
		end
		N.turn = (N.turn or 0) + 1
		-- how far down the list each turn got (N.cpHist): shows what starves what
		N.cpHist = N.cpHist or {}
		N.cpHist[N.cp or 0] = (N.cpHist[N.cp or 0] or 0) + 1
		N.cp = 1
		-- (and for as long as the class is being rushed: past Bench 3 the two went straight
		-- back to it, every turn ending at the first checkpoint)
		local early = N.turn % 2 == 1 and ((World.bench or 1) < 3 or (Config.N99ClassRush ~= false and N.bigGameOn() and (tonumber(localPlayer:GetAttribute("ClassLevel")) or 1) < 3))
		if not early and Config.N99LevelFire and (World.level or 1) < 6 and not multiplierDone and not home and World.state == "Day" and os.clock() > (N.fireTurn or 0) then
			local before = World.fuel
			if burnNearby(8, true, calmOrFire) or chop(calmOrFire, false, 10) then
				N.fireTurn = os.clock() + 6
				N.fireFirst = (N.fireFirst or 0) + 1
				if N.fireFirst <= 12 or N.fireFirst % 25 == 0 then
					N.refresh()
					log(("FIRE FIRST: level %s, %d -> %d of %d (turn %d)"):format(tostring(World.level), before, World.fuel, World.fuelTarget, N.fireFirst))
				end
				return true
			end
			N.fireTurn = os.clock() + 20
		end
		-- While the class is being levelled by short runs, its pelts come before the caves
		-- (a cave sitting is minutes; the run ends once the last prize is taken).
		if N.bigGameJob() or (not early and N.bigHuntJob()) then
			return true
		end
		-- (a volcano takes corpses from anywhere and pays gems for every eighth: no trip, so
		-- it does not wait for spare time)
		if N.corpses.afar ~= false and N.volcanoLava() and N.corpsesJob() then
			return true
		end
		if not early and (frogCave() or N.caveLootJob() or caveFortress()) then
			return true
		end
		-- (the optional errands too: single far hauls took four of five turns at Bench 1)
		if not early and (remoteJobs() or shops() or bees() or taming() or anvilCraft() or N.fragmentsJob() or haulFar() or treeFarm() or motherTree()) then
			return true
		end
		if N.multiplier and (N.multiplier.nowBeds or 0) >= 4 and (thawIce() or junglePit() or cultistKing() or alienRaid()) then
			return true
		end
		N.cp = 2
		-- The first benches cost a handful of wood and scrap that already lies about (57 logs
		-- and 131 pieces of scrap at minute three of a run still on Bench 1, the turns going
		-- to the kids' errands): one heap to the grinder every quarter minute until Bench 3.
		if ((World.bench or 1) < 3 or N.scrapWanted) and (woodShort > 0 or N.scrapWanted) and os.clock() > (N.woodTurn or 0) then
			N.woodTurn = os.clock() + 15
			if scrapNearby(8, woodShort, home) then
				return
			end
		end
		if deliverTrinkets() then
			return
		end
		do
			if placeBlueprints() or craft() then
				return
			end
		end
		if N.homemakingJob() then
			return
		end
		-- Kids and beds are what make each night count for more days, so they come before
		-- everything that is not staying alive.
		if not home and Config.N99Kids and rescue() then
			return
		end
		N.cp = 3
		if woodShort > 0 then
			-- Logs already on the ground go to the grinder before another tree comes down.
			local logs = ground(function(item, _, position)
				return item.Name == "Log" and inRange(position) and (not home or nearFire(position, 70))
			end)
			N.cpLogs = #logs
			if #logs > 0 and scrapNearby(8, woodShort, home) then
				return
			end
			if not home and chop(calmOrFire, false, math.clamp(math.ceil(woodShort / 2), 3, 14)) then
				-- ...and what was just felled goes to the grinder in the same turn: left for
				-- the next one, FIRE FIRST burned it (wood sat at 3 for six minutes while
				-- trees fell every other turn).
				N.refresh()
				scrapNearby(8, woodShort, home)
				return
			end
		end
		if not home then
			if coinsNearby() then
				return
			end
			if Config.N99Stronghold and World.health > World.maxHealth * 0.8 and stronghold() then
				return
			end
			if Config.N99Loot and gear() then
				return
			end
			if Config.N99Chests and loot(calmOrFire) then
				return
			end
		end
		N.cp = 4
		if scrapNearby(6, woodShort, home) then
			return
		end
		N.cp = 5
		if Config.N99Food and cookNearby(home) then
			return
		end
		-- Kept home only because one of the night's unkillable things was near: once it is
		-- more than 130 studs off again the hold ends at once instead of running out its
		-- twenty seconds doing nothing ("Holding the camp, waiting for morning" with the
		-- camp-at-night setting off).
		if home and not (Config.N99CampAtNight and World.state == "Night") then
			local close
			for _, foe in ipairs(N.enemies(130)) do
				if foe.monster then
					close = foe
					break
				end
			end
			if not close then
				N.homeUntil = 0
				home = false
			else
				N.keptHome = close.model.Name
			end
		end
		if home then
			-- Close trees are still fair game at night while the fire wants fuel.
			if need and chop(function()
				return trouble() == "hurt" or not N.alive_()
			end, need ~= "urgent") then
				return
			end
			if need and burnNearby(6, true, nil, true) then
				return
			end
			say("Holding the camp", (not Config.N99CampAtNight and N.keptHome) and ("keeping clear of the %s nearby"):format(N.keptHome) or (World.state == "Night" and "waiting for morning" or "night is close"))
			if World.campGap > 9 then
				Travel.to(N.firePosition() + Vector3.new(7, 0, 0), 4, nil, 20)
			end
			task.wait(0.5)
			return
		end
		-- 6. Daytime errands.
		if need and (burnNearby(6, true, calm) or chop(calm)) then
			return
		end

		if #N.bagged() > 0 then
			return unloadAtCamp()
		end
		-- Only the top level has a bar that cannot be passed; below it, a nearly full bar is
		-- exactly when to keep feeding (level 6 opens the last zone and its guarded kid).
		local topLevel = (World.level or 1) >= 6
		-- At the top level the bar buys nothing but time, and half a bar is over two hours of
		-- it: topping it up to 93% all day was a minute and a half of every six for nothing.
		local full = topLevel and ((World.fuelFull and os.clock() - World.fuelFull < 240) or World.fuel > World.fuelTarget * 0.8)
		if Config.N99LevelFire and not full and burnNearby(6, woodShort == 0, calmOrFire) then
			return
		end
		if fish() then
			return
		end
		-- Trees are felled for wood that is wanted, not for its own sake: with the fire full
		-- and the stock met this used to chop for ever and bury the camp in logs.
		if (woodShort > 0 or (Config.N99LevelFire and not full)) and chop(calmOrFire) then
			return
		end
		-- Spare time goes on hunting: cultists drop the gems the night-skipper burns, and
		-- everything else drops meat and pelts.
		if Config.N99Hunt and World.health > World.maxHealth * 0.8 then
			-- Enough is enough: by Day 950 the map held 2,399 raw steaks, 604 salmon and 387
			-- boar tusks (6,126 loose items). With a heap of meat already lying about, spare
			-- time only goes on cultists (gems); animals are left alone.
			if os.clock() > (meatCounted or 0) then
				meatCounted = os.clock() + 60
				meatLying = 0
				for _, item in ipairs(N.items()) do
					if item.Name == "Steak" or item.Name == "Morsel" then
						meatLying += 1
					end
				end
			end
			local meatEnough = (meatLying or 0) > 150
			-- A Big Game Hunter wants particular animals: the ones whose pelt prize is not
			-- complete yet, and wolves until the class is at its top level (70 wolf kills for
			-- level 2, 150 for level 3).
			local wantedPrey = {}
			if N.bigGameOn() then
				for peltName in pairs(N.bigGameWants()) do
					wantedPrey[N.BGH_PREY[peltName] or ""] = true
				end
				if (tonumber(localPlayer:GetAttribute("ClassLevel")) or 1) < 3 then
					wantedPrey.Wolf = true
					wantedPrey["Alpha Wolf"] = true
				end
			end
			local prey, preyScore
			for _, foe in ipairs(N.enemies(3000)) do
				local sought = wantedPrey[foe.model.Name]
				if not foe.monster and winnable(foe) and inRange(foe.part.Position) and (not meatEnough or sought or foe.model.Name:find("Cultist", 1, true)) then
					local score = foe.distance - (foe.model.Name:find("Cultist", 1, true) and 600 or 0) - (sought and 900 or 0)
					if not preyScore or score < preyScore then
						prey, preyScore = foe, score
					end
				end
			end
			if prey then
				say("Hunting", prey.model.Name)
				N.stats.hunts = (N.stats.hunts or 0) + 1
				fight({ prey })
				return
			end
			-- A wanted animal that is nowhere in sight: only what is near is loaded, so go
			-- and look over the places the map says it lives ("Bear Spawn", "Arctic Fox
			-- Spawn", "Bunny Burrow", ...), one at a time.
			if next(wantedPrey) and World.state == "Day" and (World.left or 0) > 40 then
				local map = workspace:FindFirstChild("Map")
				local marks = map and map:FindFirstChild("Landmarks")
				N.bigGame.looked = N.bigGame.looked or {}
				local place, gap, whose
				for _, mark in ipairs(marks and marks:GetChildren() or {}) do
					local animal = mark.Name:match("^(.-) Spawn") or (mark.Name:find("Bunny", 1, true) and "Bunny") or nil
					if animal == "Any Wolf" then
						animal = "Wolf"
					end
					if animal and wantedPrey[animal] and (N.bigGame.looked[mark] or 0) < os.clock() then
						local at = mark:GetPivot().Position
						if inRange(at) and safe(at) then
							local away = N.gap(at, N.root().Position)
							if not gap or away < gap then
								place, gap, whose = mark, away, animal
							end
						end
					end
				end
				if place then
					N.bigGame.looked[place] = os.clock() + 240
					say("Big game", ("looking for a %s at %s, %d studs away"):format(whose, place.Name, gap))
					N.hover(place:GetPivot().Position + Vector3.new(0, 45, 0))
					task.wait(1.6)
					local seen = false
					for _, foe in ipairs(N.enemies(160)) do
						if wantedPrey[foe.model.Name] then
							seen = true
						end
					end
					if not seen then
						N.hover(N.firePosition() + Vector3.new(10, 30, 0))
						task.wait(0.3)
						N.land()
					end
					return
				end
			end
		end
		if N.corpsesJob() or N.tidyJob() then
			return
		end
		say("Nothing to do", "Everything in reach is done.")
		task.wait(1)
	end
	N.loop("auto", 0.15, function()
		if not Config.N99Auto then
			if N.task ~= "Off" then
				say("Off", "")
				local hum = N.humanoid()
				local mine = N.root()
				if hum and mine then
					hum:MoveTo(mine.Position)
				end
			end
			task.wait(0.3)
			return
		end
		step()
	end)
	-- A stuck task shows up here: the same task for five minutes without the world changing.
	task.spawn(function()
		while N.alive do
			task.wait(60)
			if Config.N99Auto then
				local stats = N.stats
				log(("minute: task %s | fire %d/%d | hunger %d | hp %d | wood %d scrap %d | trees %d burned %d chests %d kills %d"):format(N.task, World.fuel or 0, World.fuelTarget or 0, World.hunger or 0, World.health or 0, World.wood or 0, World.scrap or 0, stats.trees, stats.burned, stats.chests, stats.kills))
			end
		end
	end)
end)()
