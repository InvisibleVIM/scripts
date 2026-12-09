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
		return Config.N99Teleport and math.max(0.3, own * 0.65) or own + 0.03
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
		if Travel.why == "blocked" then
			skip[thing] = os.clock() + 240
			log(("cannot reach %s, leaving it for now"):format(thing.Name))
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
			if item.PrimaryPart and not skipped(item) and (owner == nil or owner == localPlayer.UserId) then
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
	local craftFails = {}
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
		if Config.N99CraftFarm and have("Farm Plot") < Config.N99FarmPlots then
			wants[#wants + 1] = "Farm Plot"
		end
		local best, bestCost, bestShort, bestMissing
		for _, name in ipairs(wants) do
			local cost = price(name)
			if cost and cost.tier <= World.bench and (craftFails[name] or 0) < 3 then
				local short = {
					wood = math.max(0, cost.wood - World.wood), scrap = math.max(0, cost.scrap - World.scrap),
					gems = math.max(0, cost.gems - World.gems), green = math.max(0, cost.green - World.greenGems),
				}
				local missing = short.wood + short.scrap + (short.gems + short.green) * 50
				if not bestMissing or missing < bestMissing then
					best, bestCost, bestShort, bestMissing = name, cost, short, missing
				end
			end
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
	local fight
	function fight(list)
		local foe = list[1]
		for _, other in ipairs(list) do
			-- Cornered at the fire it fights anyway; otherwise anything too strong means leaving.
			if not winnable(other) and not (World.campGap < 12 and other.distance < 9 and not other.monster) then
				-- Something that cannot be killed: be somewhere else. The lit camp if it is not
				-- there too, otherwise a long way off on the far side.
				local threat = other.part.Position
				if N.gap(threat, N.firePosition()) > 90 and World.fuel > 20 then
					if World.campGap > 10 then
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
		local tool = N.bestTool("enemy")
		if not tool then
			goCamp("nothing to fight with")
			return true
		end
		say("Fighting", ("%s, %d studs"):format(foe.model.Name, foe.distance))
		Act.equip(tool)
		local cooldown = swingGap(tool)
		local started, last, landed = os.clock(), 0, 0
		local hum, mine = N.humanoid(), N.root()
		local foeHum = foe.model:FindFirstChildOfClass("Humanoid")
		if Config.N99Teleport then
			-- Swings count from 60 studs, so it hangs in the air over the thing, out of its
			-- reach, and hits until it is dead.
			local refused, healthBefore = 0, World.health
			local lastSpot = foe.part.Position
			local folder = workspace:FindFirstChild("Characters")
			-- A kill turns the body into an item, so "still exists" is not "still alive".
			local function dead()
				return foe.model.Parent ~= folder or not foe.part.Parent or (foeHum and foeHum.Health <= 0)
			end
			while N.alive and Config.N99Auto and N.alive_() and not dead() and os.clock() - started < 25 do
				lastSpot = foe.part.Position
				mine.Anchored = true
				mine.AssemblyLinearVelocity = Vector3.zero
				N.character():PivotTo(CFrame.new(lastSpot + Vector3.new(0, 36, 0)))
				if os.clock() - last >= cooldown then
					last = os.clock()
					if Act.hit(foe.model, tool) then
						landed += 1
						refused = 0
					else
						refused += 1
						if refused > (landed == 0 and 4 or 8) then
							break
						end
					end
				end
				N.refresh()
				if World.health < World.maxHealth * 0.3 then
					break
				end
				task.wait(0.05)
			end
			if mine.Parent then
				mine.Anchored = false
			end
			if dead() then
				N.stats.kills += 1
				log(("killed %s from the air in %d hits, health %d -> %d"):format(foe.model.Name, landed, healthBefore, World.health))
				local nextFoe
				for _, other in ipairs(N.enemies(reachOut(), lastSpot)) do
					if winnable(other) then
						nextFoe = other
						break
					end
				end
				if nextFoe then
					return fight({ nextFoe })
				end
				Travel.jump(lastSpot, 4)
			else
				log(("gave up on %s: %d hits landed, health %d -> %d"):format(foe.model.Name, landed, healthBefore, World.health))
				if landed == 0 then
					-- The server will not let it be hit at all (not really there, or protected):
					-- it is no threat and no target, so it is left out of everything for a while.
					N.ignored[foe.model] = os.clock() + 600
					Travel.jump(lastSpot + Vector3.new(30, 0, 0), 4)
				else
					skipFoe[foe.model] = os.clock() + 30
					goCamp("could not finish " .. foe.model.Name, onlyDeath)
				end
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
			if not inRange(position) or (homeOnly and not nearFire(position, 70)) then
				return false
			end
			return ((kind == "scrap" or kind == "gem") and Config.N99Scrap) or (item.Name == "Log" and woodShort > 0)
		end)
		if #pile == 0 then
			return false
		end
		say("Scrapping", ("%d things for the grinder"):format(#pile))
		local close = approach(pile, calm)
		if not close then
			return true
		end
		local logs = 0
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
		local raw = ground(function(item, _, position)
			return item:GetAttribute("Cookable") and inRange(position) and (not homeOnly or nearFire(position, 70))
		end)
		if #raw == 0 then
			return false
		end
		say("Cooking", ("%d raw"):format(#raw))
		local close = approach(raw, calm)
		if not close then
			return true
		end
		for index = 1, math.min(3, #close) do
			say("Cooking", close[index].Name)
			local name = close[index].Name
			if Act.cook(close[index]) then
				log("cooked " .. name)
			else
				skip[close[index]] = os.clock() + 30
				log("cook refused: " .. name)
			end
		end
		return true
	end

	local function chop(stop, homeOnly)
		local map = workspace:FindFirstChild("Map")
		local tool = N.bestTool("tree")
		if not (map and map:FindFirstChild("Foliage") and tool) then
			return false
		end
		local tier = tonumber(tool:GetAttribute("ToolTier")) or 1
		local best, bestScore
		local mine = N.root()
		for _, tree in ipairs(map.Foliage:GetChildren()) do
			local trunk = tree:FindFirstChild("Trunk") or tree.PrimaryPart
			if trunk then
				local need = tonumber(tree:GetAttribute("ToolTier")) or 0
				if need <= tier and tree.Name == "Small Tree" and not skipped(tree) and inRange(trunk.Position) and safe(trunk.Position) and (not homeOnly or nearFire(trunk.Position, 45)) then
					-- Close to the fire first, so the logs can go straight in.
					local score = N.gap(trunk.Position, mine.Position) + N.gap(trunk.Position, N.firePosition()) * 0.3
					if not bestScore or score < bestScore then
						best, bestScore = tree, score
					end
				end
			end
		end
		if not best then
			return false
		end
		local trunk = best:FindFirstChild("Trunk") or best.PrimaryPart
		say("Chopping", ("a tree %d studs from the fire"):format(N.gap(trunk.Position, N.firePosition())))
		if clearAround(trunk.Position) then
			return true
		end
		if not Travel.to(trunk.Position, 5, stop, 60) then
			if Travel.why == "blocked" then
				skip[best] = os.clock() + 240
				log("cannot reach that tree, trying another")
			end
			return true
		end
		Act.equip(tool)
		local cooldown = swingGap(tool)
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
		if not walkTo(chest, N.HAND_REACH, stop, 80) then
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
				if N.away(item) > N.HAND_REACH then
					Travel.to(N.pivot(item), 6, stop, 8)
				end
				Act.coins(item)
			elseif (kind == "tool" or kind == "armour") and Config.N99Loot then
				if N.away(item) > N.HAND_REACH then
					Travel.to(N.pivot(item), 6, stop, 8)
				end
				local name = item.Name
				local took = Act.take(item, kind)
				log(("%s %s"):format(took and "took" or "left", name))
				if not took then
					skip[item] = os.clock() + 300
				end
			end
		end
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
	---Tools and armour lying about, from chests opened earlier or dropped by cultists.
	local function gear()
		local found = ground(function(_, kind, position)
			if _:GetAttribute("ToolName") == "Consumable" and carried(_.Name) >= 3 then
				return false
			end
			return (kind == "tool" or kind == "armour") and inRange(position) and not _.Name:find("Kid", 1, true)
		end)
		local item = nearest(found, N.root().Position)
		if not item then
			return false
		end
		local name, kind = item.Name, N.kindOf(item)
		say("Picking up", name)
		if not walkTo(item, N.HAND_REACH - 4, calmOrFire, 80) then
			return true
		end
		local took = Act.take(item, kind)
		log(("%s %s"):format(took and "took" or "left", name))
		if not took then
			skip[item] = os.clock() + 600
		end
		return true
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
		local before = #N.bagged()
		Act.equip(N.sack())
		local stored = Act.stash(kid)
		if not stored then
			N.native("InteractionHandler", "Interactions", "CanBeBagged", kid)
			task.wait(0.6)
			stored = #N.bagged() > before
		end
		if not stored then
			skip[kid] = os.clock() + 300
			log(("could not pick up %s"):format(name))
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

	local function eat()
		local mine = N.root()
		local ready = ground(function(item, _, position)
			return item:GetAttribute("RestoreHunger") and not item:GetAttribute("Cookable") and inRange(position)
		end)
		local food, distance = nearest(ready, mine.Position)
		if food then
			say("Eating", food.Name)
			if distance > N.HAND_REACH and not walkTo(food, N.HAND_REACH - 4, calmOrFire, 60) then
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
				if more ~= food and more.Parent and N.away(more) <= N.HAND_REACH and Act.eat(more) then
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
	local placeFails = {}
	local function placeBlueprints()
		local blueprint
		for _, tool in ipairs(N.inventory()) do
			if (tool:GetAttribute("ToolName") == "Blueprint" or tool.Name:find("Blueprint", 1, true)) and (placeFails[tool] or 0) < 4 then
				blueprint = tool
				break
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
		local ok, why = Act.place(blueprint, attempt)
		log(("build %s: %s %s"):format(blueprint.Name, ok and "placed" or "refused", tostring(why or "")))
		if not ok then
			placeFails[blueprint] = attempt + 1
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
	-- ── the planner ─────────────────────────────────────────────────────────────
	local lastState, deadSince, resting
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
			log(("%s begins: fire %d/%d level %s, hunger %d, wood %d scrap %d"):format(World.state, World.fuel, World.fuelTarget, tostring(World.level), World.hunger, World.wood, World.scrap))
			lastState = World.state
		end
		local need = fireNeed()
		local name, _, short = nextCraft()
		N.goal = name and describe(name, short) or ""
		local woodShort = short and short.wood or 0
		-- 1. Staying alive.
		if World.health < World.maxHealth * 0.55 then
			for _, tool in ipairs(N.inventory()) do
				if tool:GetAttribute("ToolName") == "Consumable" and tool:GetAttribute("RestoreHealth") then
					local before = World.health
					N.ask("RequestConsumeItem", tool)
					task.wait(0.4)
					N.refresh()
					log(("used %s: health %d -> %d"):format(tool.Name, before, World.health))
					return
				end
			end
		end
		if hpLow() and World.campGap > 12 then
			return goCamp("health is low")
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
		if #near > 0 and (Config.N99Fight or not winnable(near[1])) then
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
		do
			if placeBlueprints() or craft() then
				return
			end
		end
		if not home then
			if coinsNearby() then
				return
			end
			if Config.N99Kids and rescue() then
				return
			end
			if Config.N99Loot and gear() then
				return
			end
			if Config.N99Chests and loot(calmOrFire) then
				return
			end
		end
		if woodShort > 0 then
			-- Logs already on the ground go to the grinder before another tree comes down.
			local logs = ground(function(item, _, position)
				return item.Name == "Log" and inRange(position) and (not home or nearFire(position, 70))
			end)
			if #logs > 0 and scrapNearby(8, woodShort, home) then
				return
			end
			if not home and chop(calmOrFire) then
				return
			end
		end
		if scrapNearby(6, woodShort, home) then
			return
		end
		if Config.N99Food and cookNearby(home) then
			return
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
			say("Holding the camp", World.state == "Night" and "waiting for morning" or "night is close")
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
		local full = World.fuelFull and os.clock() - World.fuelFull < 60
		if Config.N99LevelFire and not full and burnNearby(6, woodShort == 0, calmOrFire) then
			return
		end
		if (woodShort > 0 or Config.N99LevelFire) and chop(calmOrFire) then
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
