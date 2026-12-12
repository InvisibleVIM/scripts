-- ── 99 Nights: core, legit assists and full auto ────────────────────────────────
;(function()
	local N = BeyRivals
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local PathfindingService = game:GetService("PathfindingService")
	local HttpService = game:GetService("HttpService")
	local LOBBY_PLACE = 79546208627805
	local FOLDER = "NinetyNineNights"
	local SERVER_REACH = 66 -- the server allows 80 (GlobalSettings.ServerMaxInteractionDist)
	local HAND_REACH = 12 -- the game's own prompt range is 15
	local Colors = {
		FUEL = Color3.fromHex("F2B33D"), SCRAP = Color3.fromHex("9FB4C2"), FOOD = Color3.fromHex("7BD88F"),
		CHEST = Color3.fromHex("FFD75E"), TOOL = Color3.fromHex("4FA3FF"), ARMOUR = Color3.fromHex("6FC3DF"),
		AMMO = Color3.fromHex("C9A26B"), HEAL = Color3.fromHex("FF8FA3"), GEM = Color3.fromHex("B48CFF"),
		KID = Color3.fromHex("FF9F43"), ENEMY = Color3.fromHex("E5484D"), ANIMAL = Color3.fromHex("C8E6C9"),
		NPC = Color3.fromHex("46C47E"), PLACE = Color3.fromHex("E9EEF0"), CAMP = Color3.fromHex("FF7A1A"),
		TREE = Color3.fromHex("5FA052"), COIN = Color3.fromHex("FFE066"),
		PLAYER = Color3.fromHex("FF6AD5"), TOP = Color3.fromHex("FFF3A6"),
	}
	local LABEL_FONT = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
	local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
	for _, old in ipairs(guiParent:GetChildren()) do
		if old.Name == "PotentN99" then
			old:Destroy()
		end
	end
	local holder = Instance.new("ScreenGui")
	holder.Name = "PotentN99"
	holder.ResetOnSpawn = false
	holder.IgnoreGuiInset = true
	holder.DisplayOrder = 40
	holder.Parent = guiParent

	N.inLobby = game.PlaceId == LOBBY_PLACE
	N.errors, N.lines, N.task, N.detail = {}, {}, "Starting", ""
	N.stats = { burned = 0, fuelAdded = 0, scrapped = 0, chests = 0, trees = 0, kills = 0, eaten = 0, crafted = 0, deaths = 0, runs = 0, coins = 0, kids = 0, cooked = 0, started = os.time() }
	N.world = {}
	N.goal = ""

	-- ── helpers ──────────────────────────────────────────────────────────────────
	local function character()
		return localPlayer.Character
	end
	local function root()
		local model = character()
		return model and model:FindFirstChild("HumanoidRootPart")
	end
	local function humanoid()
		local model = character()
		return model and model:FindFirstChildOfClass("Humanoid")
	end
	local function alive()
		local hum = humanoid()
		return hum ~= nil and hum.Health > 0 and root() ~= nil
	end
	local function flat(vector)
		return Vector3.new(vector.X, 0, vector.Z)
	end
	local function gap(a, b)
		return flat(a - b).Magnitude
	end
	local function pivot(instance)
		if instance:IsA("BasePart") then
			return instance.Position
		end
		if not instance:IsA("PVInstance") then
			return nil
		end
		local ok, cf = pcall(instance.GetPivot, instance)
		return ok and cf.Position or nil
	end
	local function away(instance)
		local mine, there = root(), instance and instance.Parent and pivot(instance)
		return mine and there and gap(mine.Position, there) or math.huge
	end

	local pending = {}
	local logBytes
	-- The log rolls over every few hours, and a run that ended overnight left no trace of how
	-- (the client had restarted and a new run was at Day 1364 by morning). history.txt keeps
	-- what must outlive that: every load, every death and respawn, and a line every two
	-- minutes with the day, health, task and the client's memory. It is never rolled away
	-- until it passes 600 KB.
	local function history(text)
		pcall(function()
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			local file = FOLDER .. "/history.txt"
			local line = ("%s job %s d%s %s\n"):format(os.date("!%Y-%m-%d %H:%M:%S"), game.JobId:sub(1, 8), tostring(workspace:GetAttribute("StoryDayCounter") or workspace:GetAttribute("RealDayCounter") or "-"), text)
			if isfile(file) then
				appendfile(file, line)
			else
				writefile(file, line)
			end
		end)
	end
	N.history = history
	local function log(text)
		local line = ("%s d%s %s %s"):format(os.date("!%H:%M:%S"), tostring(workspace:GetAttribute("StoryDayCounter") or workspace:GetAttribute("RealDayCounter") or "-"), tostring(workspace:GetAttribute("State") or "-"), text)
		table.insert(N.lines, 1, line)
		N.lines[41] = nil
		pending[#pending + 1] = line
		if text:find("DIED", 1, true) or text:find("Respawn", 1, true) or text:find("respawn", 1, true) or text:find("LOBBY", 1, true) or text:find("new run", 1, true) or text:find("kicked", 1, true) then
			history(text:sub(1, 400))
		end
	end
	N.log = log
	task.spawn(function()
		history(("LOADED %s place %s; memory %d MB"):format(tostring(N.VERSION), tostring(game.PlaceId), game:GetService("Stats"):GetTotalMemoryUsageMb()))
		pcall(function()
			local file = FOLDER .. "/history.txt"
			if isfile(file) and #readfile(file) > 600000 then
				writefile(FOLDER .. "/history_old.txt", readfile(file))
				writefile(file, "")
			end
		end)
		local beats = 0
		while N.alive do
			task.wait(120)
			beats += 1
			local character = game:GetService("Players").LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			history(("beat %d: health %s, task %s, memory %d MB, items %d"):format(beats, humanoid and tostring(math.floor(humanoid.Health)) or "-", tostring(N.task), game:GetService("Stats"):GetTotalMemoryUsageMb(), workspace:FindFirstChild("Items") and #workspace.Items:GetChildren() or 0))
		end
	end)
	task.spawn(function()
		while N.alive do
			task.wait(4)
			if #pending > 0 then
				local chunk = table.concat(pending, "\n") .. "\n"
				pending = {}
				pcall(function()
					if not isfolder(FOLDER) then
						makefolder(FOLDER)
					end
					local file = FOLDER .. "/log.txt"
					logBytes = (logBytes or (isfile(file) and #readfile(file) or 0)) + #chunk
					if isfile(file) and logBytes > 400000 then
						logBytes = 0
						writefile(FOLDER .. "/log_old.txt", readfile(file))
						writefile(file, "")
					end
					if isfile(file) then
						appendfile(file, chunk)
					else
						writefile(file, chunk)
					end
				end)
			end
		end
	end)
	local function fail(where, message)
		N.errors[where] = tostring(message)
		log("ERROR " .. where .. ": " .. tostring(message))
	end
	local function loop(name, gapSeconds, body)
		task.spawn(function()
			while N.alive do
				local ok, message = pcall(body)
				pcall(setthreadidentity, 8)
				if not ok then
					if N.errors[name] ~= tostring(message) then
						fail(name, message)
					end
					task.wait(1)
				end
				task.wait(gapSeconds)
			end
		end)
	end

	local events = ReplicatedStorage:FindFirstChild("RemoteEvents")
	local function remote(name)
		return events and events:FindFirstChild(name)
	end
	N.remote = remote
	local function send(name, ...)
		local found = remote(name)
		if found and found:IsA("RemoteEvent") then
			found:FireServer(...)
			return true
		end
		return false
	end
	---InvokeServer with a time limit, so a silent server never hangs a task.
	local function ask(name, ...)
		local found = remote(name)
		if not (found and found:IsA("RemoteFunction")) then
			return nil
		end
		local done, result = false, nil
		local args = table.pack(...)
		task.spawn(function()
			local ok, value = pcall(function()
				return found:InvokeServer(table.unpack(args, 1, args.n))
			end)
			result, done = ok and value or nil, true
		end)
		local started = os.clock()
		while not done and os.clock() - started < 4 do
			task.wait()
		end
		return result
	end
	local client
	local function gameClient()
		if client == nil then
			local ok, value = pcall(function()
				setthreadidentity(2)
				local module = localPlayer.PlayerScripts:FindFirstChild("Client")
				return module and require(module)
			end)
			pcall(setthreadidentity, 8)
			client = ok and value or false
		end
		return client or nil
	end
	---Runs one of the game's own client functions the way the game would.
	---Full Auto in the caves only: the Bat's scream is decided on this client (BatClient's
	---HitWithScream sends HitByBatScream itself), so that one function is made to do nothing
	---and the Bat stops counting as a monster to run from. Read from the game's own code.
	function N.quietBats()
		if N.batQuiet then
			return true
		end
		local base = gameClient()
		local ok = pcall(function()
			setthreadidentity(2)
			local bats = base and base.BatClient
			if type(bats) ~= "table" or type(bats.HitWithScream) ~= "function" then
				error("missing")
			end
			N.batScream = N.batScream or bats.HitWithScream
			bats.HitWithScream = function() end
		end)
		pcall(setthreadidentity, 8)
		N.batQuiet = ok
		return ok
	end
	---Puts the game's own scream back (on leaving the cave, so nothing stays changed outside it).
	function N.loudBats()
		if not (N.batQuiet and N.batScream) then
			return
		end
		local base = gameClient()
		pcall(function()
			setthreadidentity(2)
			base.BatClient.HitWithScream = N.batScream
		end)
		pcall(setthreadidentity, 8)
		N.batQuiet = false
	end
	local function native(pathA, pathB, pathC, ...)
		local base = gameClient()
		local args = table.pack(...)
		local ok, value = pcall(function()
			setthreadidentity(2)
			local fn = base and base[pathA]
			fn = fn and pathB and fn[pathB] or fn
			fn = fn and pathC and fn[pathC] or fn
			if type(fn) ~= "function" then
				error("missing")
			end
			return fn(table.unpack(args, 1, args.n))
		end)
		pcall(setthreadidentity, 8)
		return ok, value
	end

	-- ── world state ──────────────────────────────────────────────────────────────
	local World = N.world
	local function camp()
		local map = workspace:FindFirstChild("Map")
		return map and map:FindFirstChild("Campground")
	end
	local function mainFire()
		local site = camp()
		return site and site:FindFirstChild("MainFire")
	end
	local function firePosition()
		local fire = mainFire()
		local center = fire and (fire:FindFirstChild("Center") or fire.PrimaryPart or fire:FindFirstChildWhichIsA("BasePart", true))
		return center and center.Position or Vector3.zero
	end
	local function me(name, default)
		local value = localPlayer:GetAttribute(name)
		return value == nil and default or value
	end
	local burnSamples = {}
	local function refresh()
		local fire, site = mainFire(), camp()
		World.state = workspace:GetAttribute("State") or "Day"
		World.left = tonumber(workspace:GetAttribute("SecondsLeft")) or 0
		-- StoryDayCounter is the day on screen (beds and kids make a night count for several);
		-- RealDayCounter is how many nights have really passed.
		World.day = tonumber(workspace:GetAttribute("StoryDayCounter")) or tonumber(workspace:GetAttribute("RealDayCounter")) or 0
		World.nights = tonumber(workspace:GetAttribute("RealDayCounter")) or 0
		World.level = tonumber(workspace:GetAttribute("Progress")) or 1
		World.range = tonumber(workspace:GetAttribute("MapRange")) or 9e9
		World.fuel = fire and tonumber(fire:GetAttribute("FuelRemaining")) or 0
		World.fuelTarget = fire and tonumber(fire:GetAttribute("FuelTarget")) or 100
		World.wood = site and tonumber(site:GetAttribute("TotalWood")) or 0
		World.scrap = site and tonumber(site:GetAttribute("TotalScrap")) or 0
		World.gems = site and tonumber(site:GetAttribute("TotalGems")) or 0
		World.greenGems = site and tonumber(site:GetAttribute("TotalGreenGems")) or 0
		local table_ = ReplicatedStorage:FindFirstChild("Crafting Table")
		World.bench = table_ and tonumber(table_:GetAttribute("CraftingTableTier")) or 1
		World.hunger = tonumber(me("Hunger", 200)) or 200
		World.temperature = tonumber(me("Temperature", 100)) or 100
		local hum = humanoid()
		World.health, World.maxHealth = hum and hum.Health or 0, hum and hum.MaxHealth or 100
		local mine = root()
		World.campGap = mine and gap(mine.Position, firePosition()) or 0
		-- How fast the fire eats fuel, measured: fuel only ever drops between feeds.
		local now = os.clock()
		local last = burnSamples[#burnSamples]
		if not last or now - last.at >= 5 then
			-- A level-up empties the bar; that is not burning.
			if last and World.fuel < last.fuel and now - last.at < 12 and last.fuel - World.fuel < 12 and World.level == last.level then
				local rate = (last.fuel - World.fuel) / (now - last.at)
				World.burnRate = World.burnRate and (World.burnRate * 0.8 + rate * 0.2) or rate
			end
			burnSamples[#burnSamples + 1] = { at = now, fuel = World.fuel, level = World.level }
			if #burnSamples > 4 then
				table.remove(burnSamples, 1)
			end
		end
		World.fireSeconds = World.burnRate and World.burnRate > 0 and World.fuel / World.burnRate or nil
		-- Day and night lengths, learned from the largest countdown seen.
		World.lengths = World.lengths or { Day = 0, Night = 0 }
		if World.left > (World.lengths[World.state] or 0) then
			World.lengths[World.state] = World.left
		end
	end

	-- ── things in the world ─────────────────────────────────────────────────────
	local HEAL_NAMES = { Bandage = true, MedKit = true, Medkit = true }
	local GEM_WORDS = { "Gem", "Diamond" }
	local NPC_WORDS = { "Trader", "Salesman", "Fairy", "Beekeeper", "Keeper", "Santa", "Elf", "Caravan" }
	local PASSIVE = { Bunny = true, Kiwi = true }
	-- The night creatures that carry no attack data and cannot be fought. The Cat hit for
	-- 21-24 a time from 5-10 studs on several nights before it was on this list.
	local MONSTERS = { Deer = true, Owl = true, Ram = true, Cat = true, Bat = true }
	local function has(name, words)
		for _, word in ipairs(words) do
			if name:find(word, 1, true) then
				return true
			end
		end
		return false
	end
	local uid = tostring(math.abs(localPlayer.UserId))
	local opened = {}
	local function chestOpen(chest)
		return opened[chest] or chest:GetAttribute(uid .. "Opened") or chest:GetAttribute("LocalOpened") or chest:GetAttribute("Opened")
	end
	---What an item on the ground is, by the attributes the game itself reads.
	local function kindOf(item)
		local interaction = item:GetAttribute("Interaction")
		local name = item.Name
		if interaction == "ItemChest" then
			return "chest"
		end
		if item:GetAttribute("Diamonds") then
			return "diamond"
		end
		if item:GetAttribute("KidId") or item:FindFirstChild("KidCrying", true) then
			return "kid"
		end
		if name:find(" Kid's ", 1, true) then
			return "kid"
		end
		if interaction == "Tool" then
			return "tool"
		end
		if interaction == "Armour" then
			return "armour"
		end
		if name == "Coin Stack" or item:GetAttribute("CoinAmount") then
			return "coin"
		end
		if has(name, GEM_WORDS) then
			return "gem"
		end
		if HEAL_NAMES[name] then
			return "heal"
		end
		if name:find("Ammo", 1, true) then
			return "ammo"
		end
		if item:GetAttribute("RestoreHunger") or item:GetAttribute("Cookable") then
			return "food"
		end
		if item:GetAttribute("Scrappable") then
			return "scrap"
		end
		if item:GetAttribute("BurnFuel") then
			return "fuel"
		end
		return "other"
	end
	-- Late in a long run the Items folder holds six thousand things and the planner asked for
	-- the list nine times a second (a fresh 6,000-entry table each time); one list is kept
	-- for a fifth of a second. Nobody changes the list itself.
	local itemList, itemListAt = {}, 0
	local function items()
		local now = os.clock()
		if now - itemListAt > 0.2 then
			local folder = workspace:FindFirstChild("Items")
			itemList, itemListAt = folder and folder:GetChildren() or {}, now
		end
		return itemList
	end
	-- Traders, their animals and carts, kids, pets and every other friendly thing: never a target.
	local FRIENDLY = { "Horse", "Caravan", "Cart", "Trader", "Salesman", "Merchant", "Fairy", "Keeper", "Santa", "Elf", "Child", "Kid", "Pet", "Villager", "Smith", "Wagon" }
	local function isHostile(model)
		if MONSTERS[model.Name] then
			return true
		end
		if model:GetAttribute("NotDamageable") or model:GetAttribute("Friendly") or model:GetAttribute("Interaction") == "CanBeBagged" or has(model.Name, FRIENDLY) then
			return false
		end
		if PASSIVE[model.Name] or model:GetAttribute("NotAttackable") or model:GetAttribute("KidId") then
			return false
		end
		local taming = model:GetAttribute("CurrentTamingState")
		if taming ~= nil and taming ~= "Angry" then
			return false
		end
		return model:GetAttribute("AttackCooldown") ~= nil or model:GetAttribute("AttackDamage") ~= nil
	end
	local function enemies(within, from)
		local found = {}
		local folder = workspace:FindFirstChild("Characters")
		local origin = from or (root() and root().Position)
		if not (folder and origin) then
			return found
		end
		for _, model in ipairs(folder:GetChildren()) do
			local hum = model:FindFirstChildOfClass("Humanoid")
			local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			if part and isHostile(model) and (not hum or hum.Health > 0) and not (N.ignored[model] and os.clock() < N.ignored[model]) then
				local distance = gap(part.Position, origin)
				if distance <= within then
					local maxHealth = hum and hum.MaxHealth or tonumber(model:GetAttribute("Health")) or 60
					found[#found + 1] = {
						model = model, part = part, distance = distance, monster = MONSTERS[model.Name] == true and not (N.batQuiet and model.Name == "Bat"),
						health = hum and hum.Health or maxHealth, maxHealth = maxHealth,
						-- Not every creature says how hard it hits; the rest are guessed from their size.
						damage = tonumber(model:GetAttribute("AttackDamage")) or math.clamp(maxHealth * 0.35, 10, 60),
						cooldown = tonumber(model:GetAttribute("AttackCooldown")) or 2,
					}
				end
			end
		end
		table.sort(found, function(a, b)
			return a.distance < b.distance
		end)
		return found
	end
	N.isHostile = isHostile
	N.ignored = {}
	N.enemies, N.kindOf, N.items, N.chestOpen = enemies, kindOf, items, chestOpen
	---A kid's belonging that already lies at that kid's tent: delivered, nothing more to do.
	function N.trinketHome(item)
		local owner = item.Name:match("^(.- Kid)'s ")
		local structures = workspace:FindFirstChild("Structures")
		local where = pivot(item)
		if not (owner and structures and where) then
			return false
		end
		local id = owner:gsub(" ", "")
		for _, built in ipairs(structures:GetChildren()) do
			if built.Name:find("Tent" .. id, 1, true) then
				local tent = pivot(built)
				if tent and gap(tent, where) < 18 then
					return true
				end
			end
		end
		return false
	end

	-- ── walking ─────────────────────────────────────────────────────────────────
	local Travel = { goal = nil }
	local function sprint(on)
		local hum = humanoid()
		if not hum then
			return
		end
		if on and hum.WalkSpeed < 20 then
			native("WalkspeedController", "StartSprint")
		elseif not on and hum.WalkSpeed > 20 then
			native("WalkspeedController", "StopSprint")
		end
	end
	---Walks to a point. Returns true once within `within` studs. `stop()` ends it early.
	---Holds the character at a point in the air. Not by anchoring: an anchored root stops
	---telling the server where it is, and every swing after a long jump was then refused.
	local hoverSpot, hoverBound
	local function hover(position)
		-- For five seconds after the lifeguard has pulled the character out, nothing may
		-- carry it away from the camp again: jobs that were mid-step kept flying it straight
		-- back to what had just hurt it (taming did, twice in two seconds, for 48 health).
		if N.danger and os.clock() - N.danger < 5 and not N.hoverFree then
			local site = camp()
			local fire = site and site:FindFirstChild("MainFire")
			local at = fire and fire:GetPivot().Position
			if at and (Vector3.new(position.X, 0, position.Z) - Vector3.new(at.X, 0, at.Z)).Magnitude > 60 then
				return
			end
		end
		hoverSpot = position
		local mine = root()
		if mine then
			mine.Anchored = false
			mine.AssemblyLinearVelocity = Vector3.zero
			mine.CFrame = CFrame.new(position)
		end
		if not hoverBound then
			hoverBound = true
			table.insert(N.connections, RunService.Heartbeat:Connect(function()
				local part = hoverSpot and root()
				if part then
					part.AssemblyLinearVelocity = Vector3.zero
					part.AssemblyAngularVelocity = Vector3.zero
					part.CFrame = CFrame.new(hoverSpot)
				end
			end))
		end
	end
	local function land()
		hoverSpot = nil
	end
	N.hover, N.land = hover, land
	-- Fall guard: remembers the last solid ground, and catches the character the moment it
	-- is dropping with nothing under it.
	do
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local lastCheck = 0
		table.insert(N.connections, RunService.Heartbeat:Connect(function()
			if N.inLobby or os.clock() - lastCheck < 0.1 then
				return
			end
			lastCheck = os.clock()
			local part = root()
			-- (the cave door sets the character down before the cave floor has loaded: for
			-- those few seconds a fall is expected and must not be "caught" back to the camp)
			if not part or hoverSpot or (N.noCatch and os.clock() < N.noCatch) then
				return
			end
			params.FilterDescendantsInstances = { character(), workspace:FindFirstChild("Items"), workspace:FindFirstChild("Characters") }
			local under = workspace:Raycast(part.Position, Vector3.new(0, -400, 0), params)
			if under and under.Distance < 9 then
				local name = under.Instance.Name:lower()
				if not name:find("lava", 1, true) and under.Material ~= Enum.Material.Water then
					Travel.lastSafe = Vector3.new(part.Position.X, under.Position.Y + 3.2, part.Position.Z)
				end
			elseif not under and part.AssemblyLinearVelocity.Y < -25 and Config.N99Auto and Config.N99Teleport then
				local back = Travel.lastSafe or (firePosition() + Vector3.new(7, 4, 0))
				hover(back + Vector3.new(0, 3, 0))
				N.stats.catches = (N.stats.catches or 0) + 1
				log(("CAUGHT A FALL: nothing under the character at y %.0f, falling at %.0f; put back on safe ground"):format(part.Position.Y, part.AssemblyLinearVelocity.Y))
				task.delay(1.5, function()
					if hoverSpot and (hoverSpot - (back + Vector3.new(0, 3, 0))).Magnitude < 1 then
						land()
					end
				end)
			end
		end))
	end
	function N.hovering()
		return hoverSpot ~= nil
	end
	local function handReach()
		-- (N.reach_: a Blatant-page action or a far job lending its own reach for one call)
		return N.reach_ or ((Config.N99Auto and Config.N99Teleport and not N.inLobby) and 55 or HAND_REACH)
	end
	N.handReach = handReach
	---Puts the character straight at a point: beside it, on the ground, held still until
	---that part of the map has loaded under its feet.
	function Travel.jump(position, within)
		local mine, model = root(), character()
		if not (mine and model) then
			return false
		end
		local distance = gap(mine.Position, position)
		if distance <= within then
			return true
		end
		local back = flat(mine.Position - position)
		local offset = back.Magnitude > 0.1 and back.Unit * (within * 0.65) or Vector3.zero
		local target = position + offset + Vector3.new(0, 4, 0)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { model, workspace:FindFirstChild("Items"), workspace:FindFirstChild("Characters") }
		Travel.goal = position
		hover(target)
		local started = os.clock()
		local hit
		repeat
			task.wait(0.05)
			hit = workspace:Raycast(target + Vector3.new(0, 30, 0), Vector3.new(0, -120, 0), params)
		until hit or os.clock() - started > 6 or not mine.Parent
		if not hit and mine.Parent then
			-- No ground has loaded under that spot. Letting go here means falling out of the
			-- world, which removes the character outright (three runs ended that way with
			-- full health and no wound). Go back to the last ground it stood on instead.
			local back = Travel.lastSafe or (firePosition() + Vector3.new(7, 4, 0))
			log(("no ground loaded under the target after 6s; going back to safe ground %d studs away"):format(gap(back, target)))
			hover(back + Vector3.new(0, 2, 0))
			local waited = os.clock()
			repeat
				task.wait(0.05)
				hit = workspace:Raycast(back + Vector3.new(0, 30, 0), Vector3.new(0, -120, 0), params)
			until hit or os.clock() - waited > 6 or not mine.Parent
			if hit then
				land()
			end
			Travel.goal, Travel.why = nil, "blocked"
			return false
		end
		-- Never set down on lava or water: look around for solid ground first.
		local function deadly(result)
			if not result then
				return false
			end
			local name = result.Instance.Name:lower()
			return name:find("lava", 1, true) ~= nil or name:find("magma", 1, true) ~= nil or result.Material == Enum.Material.CrackedLava or result.Material == Enum.Material.Water
		end
		if deadly(hit) then
			local safeHit
			for ring = 1, 4 do
				for turn = 0, 7 do
					local at = target + Vector3.new(math.cos(turn * math.pi / 4), 0, math.sin(turn * math.pi / 4)) * ring * 9
					local probe = workspace:Raycast(at + Vector3.new(0, 30, 0), Vector3.new(0, -120, 0), params)
					if probe and not deadly(probe) then
						safeHit, target = probe, Vector3.new(at.X, probe.Position.Y + 3.2, at.Z)
						break
					end
				end
				if safeHit then
					break
				end
			end
			if safeHit then
				hit = safeHit
				hover(target)
				task.wait(0.1)
			else
				-- Nothing solid in reach: stay up rather than land in it.
				Travel.why = "lava"
				log("no safe ground to land on here; staying in the air")
				Travel.goal = nil
				return false
			end
		end
		land()
		if mine.Parent then
			mine.Anchored = false
			if hit and math.abs(hit.Position.Y + 3 - target.Y) > 2.5 then
				model:PivotTo(CFrame.new(Vector3.new(target.X, hit.Position.Y + 3.2, target.Z)) * mine.CFrame.Rotation)
			end
			mine.AssemblyLinearVelocity = Vector3.zero
		end
		Travel.goal, Travel.why = nil, nil
		Travel.jumps = (Travel.jumps or 0) + 1
		task.wait(distance > 150 and 0.35 or 0.12)
		return true
	end
	---Straight to an exact point, indoors included: no looking for the ground from above.
	function Travel.exact(position, seconds)
		local mine = root()
		if not mine then
			return false
		end
		hover(position)
		task.wait(seconds or 0.5)
		land()
		return true
	end
	function Travel.to(position, within, stop, limit)
		within = within or 6
		if Config.N99Teleport and Config.N99Auto and not N.inLobby then
			return Travel.jump(position, within)
		end
		local started, lastPlan, waypoints, index = os.clock(), -9, nil, 1
		local stuckAt, stuckPosition = os.clock(), nil
		local bestGap, bestAt = math.huge, os.clock()
		Travel.goal, Travel.why = position, nil
		while N.alive and alive() do
			local mine, hum = root(), humanoid()
			local distance = gap(mine.Position, position)
			if distance <= within then
				Travel.goal = nil
				return true
			end
			if not Config.N99Auto or (stop and stop()) then
				Travel.why = "stopped"
				break
			end
			if distance < bestGap - 3 then
				bestGap, bestAt = distance, os.clock()
			end
			-- Ten seconds without getting any closer: the way is blocked.
			if os.clock() - started > (limit or 90) or os.clock() - bestAt > 10 then
				Travel.why = "blocked"
				break
			end
			if Config.N99Sprint then
				sprint(distance > 14)
			end
			if distance > 28 and os.clock() - lastPlan > 4 then
				lastPlan = os.clock()
				local path = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 8 })
				local ok = pcall(path.ComputeAsync, path, mine.Position, position)
				if ok and path.Status == Enum.PathStatus.Success then
					waypoints, index = path:GetWaypoints(), 2
				else
					waypoints = nil
				end
			end
			local target = position
			if waypoints and waypoints[index] then
				while waypoints[index + 1] and gap(mine.Position, waypoints[index].Position) < 4 do
					index += 1
				end
				target = waypoints[index].Position
				if waypoints[index].Action == Enum.PathWaypointAction.Jump then
					hum.Jump = true
				end
			end
			hum:MoveTo(target)
			if not stuckPosition or gap(mine.Position, stuckPosition) > 3 then
				stuckPosition, stuckAt = mine.Position, os.clock()
			elseif os.clock() - stuckAt > 1.2 then
				hum.Jump = true
				if os.clock() - stuckAt > 3 then
					-- Step sideways around whatever is in the way, then plan again.
					local side = (position - mine.Position):Cross(Vector3.yAxis)
					if side.Magnitude > 0.1 then
						hum:MoveTo(mine.Position + side.Unit * (math.random() < 0.5 and 9 or -9))
						task.wait(0.7)
					end
					stuckAt, lastPlan = os.clock(), -9
				end
			end
			task.wait(0.15)
		end
		Travel.goal = nil
		return false
	end
	N.travel = Travel

	-- ── actions ─────────────────────────────────────────────────────────────────
	local Act = {}
	local swings = 0
	local function inventory()
		local folder = localPlayer:FindFirstChild("Inventory")
		return folder and folder:GetChildren() or {}
	end
	---The sack that holds the most.
	local function sack()
		local best, bestRoom
		for _, tool in ipairs(inventory()) do
			if tool:GetAttribute("ToolName") == "Item Bag" or tool:HasTag("ItemBag") then
				local room = tonumber(tool:GetAttribute("Capacity")) or 0
				if not bestRoom or room > bestRoom then
					best, bestRoom = tool, room
				end
			end
		end
		return best
	end
	local function bagged()
		local folder = localPlayer:FindFirstChild("ItemBag")
		return folder and folder:GetChildren() or {}
	end
	local function bagRoom()
		local bag = sack()
		return bag and math.max(0, (tonumber(bag:GetAttribute("Capacity")) or 5) - #bagged()) or 0
	end
	-- What each tool really does: swings sent and swings the server counted, per tool.
	-- Rankings use this once there is enough of it, the tool's own numbers until then.
	local env = getgenv and getgenv() or {}
	if env.N99ToolStatsVersion ~= 3 then
		-- Earlier builds counted time wrongly for packs; start the measurements clean.
		env.N99ToolStats, env.N99ToolStatsVersion = {}, 3
	end
	env.N99ToolStats = env.N99ToolStats or {}
	N.toolStats = env.N99ToolStats
	function N.noteSwings(tool, sent, counted, seconds, targets, dealt)
		local stats = N.toolStats[tool.Name]
		if not stats then
			stats = { sent = 0, counted = 0, seconds = 0, dealt = 0, dealtHits = 0 }
			N.toolStats[tool.Name] = stats
		end
		stats.sent += sent
		stats.counted += counted
		-- Seconds of swinging per target, so a pack of five does not look five times faster.
		stats.seconds += seconds * math.max(targets, 1)
		if dealt and dealt > 0 and counted > 0 then
			stats.dealt = (stats.dealt or 0) + dealt
			stats.dealtHits = (stats.dealtHits or 0) + counted
		end
	end
	-- Measured live on bears and wolves: the server counts one swing per target roughly every
	-- ToolCooldown (Poison Spear 0.45 -> 2.1/s, Strong Axe 0.5 -> 1.8/s, Morningstar 1.0 -> 1.2/s),
	-- each for the tool's listed damage (the Poison Spear adds 4 on some hits).
	-- ── firearms ──
	-- Verified live: a shot is RegisterProjectile(gun, id, explosive) followed by
	-- ProjectileDamageEnemy(target, id, hitId, part); a Raygun took 33 off an Alpha Wolf in
	-- six shots from 46 studs up. A gun hits one target a shot, a melee swing every target.
	local function isGun(tool)
		return tool:GetAttribute("ToolName") == "Firearm"
	end
	local function gunAmmo(tool)
		local kind = tool:GetAttribute("AmmoType") or "RifleAmmo"
		if kind == "Infinite" or kind == "AutoReload" then
			return math.huge, kind
		end
		if kind == "Energy" then
			local cost = tonumber(tool:GetAttribute("EnergyCost")) or 10
			return math.floor((tonumber(localPlayer:GetAttribute("EnergyAmmo")) or 0) / cost), kind
		end
		return (tonumber(tool:GetAttribute("Ammo")) or 0) + (tonumber(localPlayer:GetAttribute(kind)) or 0) + (tonumber(localPlayer:GetAttribute("Explosive" .. kind)) or 0), kind
	end
	---Seconds a shot costs on average, reloads included.
	local function gunEvery(tool)
		local gap = tonumber(tool:GetAttribute("FireRate")) or 0.35
		local magazine = tonumber(tool:GetAttribute("MagazineSize"))
		local reload = tonumber(tool:GetAttribute("ReloadTime")) or 0
		if tool:GetAttribute("AmmoType") == "Energy" then
			-- Energy runs dry after a handful of shots and trickles back.
			return gap * 2.5
		end
		if magazine and magazine > 0 then
			return (magazine * gap + reload) / magazine
		end
		return gap
	end
	N.isGun, N.gunAmmo, N.gunEvery = isGun, gunAmmo, gunEvery
	---Seconds between swings the server counts for this tool on one target.
	local function swingEvery(tool)
		if isGun(tool) then
			-- What the server really counted, once there are enough shots to judge by.
			local shot = N.toolStats[tool.Name]
			if shot and shot.counted >= 6 and shot.seconds > 4 then
				return math.clamp(shot.seconds / shot.counted, 0.2, 6)
			end
			return gunEvery(tool)
		end
		local stats = N.toolStats[tool.Name]
		if stats and stats.counted >= 12 and stats.seconds > 5 then
			return math.clamp(stats.seconds / stats.counted, 0.2, 3)
		end
		return math.max((tonumber(tool:GetAttribute("ToolCooldown")) or 0.5) * 0.95, 0.25)
	end
	local function swingRate(tool)
		return 1 / swingEvery(tool)
	end
	---What one counted swing really takes off (poison and the like included once measured).
	local function hitDamage(tool, what)
		if what == "tree" then
			return tonumber(tool:GetAttribute("WeaponResourceDamage")) or 0
		end
		if isGun(tool) then
			return (tonumber(tool:GetAttribute("ProjectileDamage")) or 0) * (tonumber(tool:GetAttribute("ShotCount")) or 1)
		end
		local listed = tonumber(tool:GetAttribute("WeaponDamage")) or 0
		local stats = N.toolStats[tool.Name]
		-- The kill-based average undercounts fast light weapons (the last hit on a small
		-- animal is mostly wasted: Poison Claws came out at 7.9 a hit, yet timed directly on
		-- a 200-health bear they did 42 a second with poison against the Morningstar's 30 to
		-- 40). So the label stands as the floor and the measurement can only raise it.
		if stats and (stats.dealtHits or 0) >= 10 then
			return math.max(listed, stats.dealt / stats.dealtHits)
		end
		return listed
	end
	N.swingRate, N.swingEvery, N.hitDamage = swingRate, swingEvery, hitDamage
	local function usable(tool, what)
		local kind = tool:GetAttribute("ToolName")
		if kind == "Firearm" then
			-- A gun counts while it has enough shots left to matter, and only against enemies.
			return what ~= "tree" and Config.N99Guns ~= false and gunAmmo(tool) >= 4
		end
		return kind ~= "Item Bag" and kind ~= "Consumable" and kind ~= "Blueprint"
	end
	---The tool that does the most per second to `what` ("tree" or "enemy").
	---Guns are left out until shooting is proven to count; they would also spend ammo.
	local function bestTool(what)
		local best, bestScore
		for _, tool in ipairs(inventory()) do
			local per = usable(tool, what) and hitDamage(tool, what) or 0
			if per > 0 then
				local score = per * swingRate(tool)
				if not bestScore or score > bestScore then
					best, bestScore = tool, score
				end
			end
		end
		return best, bestScore
	end
	---The weapon that kills these particular targets soonest. Every target has its own
	---cooldown, so the pack dies when its slowest member does: the first swing lands at
	---once and each further one a cooldown later.
	function N.bestWeapon(healths)
		local best, bestTime, bestDps
		for _, tool in ipairs(inventory()) do
			local per = usable(tool, "enemy") and hitDamage(tool, "enemy") or 0
			if per > 0 then
				local every = swingEvery(tool)
				local slowest = 0
				if isGun(tool) then
					-- One target a shot: the pack takes the sum of its members, and the gun must
					-- have the shots for all of it.
					local shots = 0
					for _, health in ipairs(healths) do
						shots += math.ceil(math.max(health, 1) / per)
					end
					slowest = shots > gunAmmo(tool) and math.huge or shots * every
				else
					for _, health in ipairs(healths) do
						slowest = math.max(slowest, (math.ceil(math.max(health, 1) / per) - 1) * every)
					end
				end
				local dps = per / every
				-- The weapon used last keeps the job unless another is clearly quicker: a
				-- swap costs more than the fraction of a second it was meant to save.
				if tool == N.lastWeapon and slowest ~= math.huge then
					slowest = slowest * 0.8 - 0.3
				end
				if not bestTime or slowest < bestTime - 0.05 or (math.abs(slowest - bestTime) <= 0.05 and dps > bestDps) then
					best, bestTime, bestDps = tool, slowest, dps
				end
			end
		end
		if best then
			N.lastWeapon = best
		end
		return best, bestTime, bestDps
	end
	local equipped
	function Act.equip(tool, force)
		if not tool or tool.Parent ~= localPlayer:FindFirstChild("Inventory") then
			return false
		end
		if force then
			-- The game's own idea of what is in hand can drift from the server's (after a
			-- bandage, the sack, a pick-up). Put it away and take it out again, both ways.
			native("InventoryHandler", "UnequipCurrentItem")
			task.wait(0.15)
			native("InventoryHandler", "RequestEquipItem", nil, tool)
			task.wait(0.1)
			send("EquipItemHandle", "FireAllClients", tool)
			equipped = tool
			task.wait(0.3)
			return true
		end
		local ok, current = native("InventoryHandler", "GetCurrentlyEquipped")
		if ok and (current == tool or (type(current) == "table" and current.Model == tool)) then
			equipped = tool
			return true
		end
		local worked = native("InventoryHandler", "RequestEquipItem", nil, tool)
		if not worked then
			send("EquipItemHandle", "FireAllClients", tool)
		end
		equipped = tool
		task.wait(0.25)
		return true
	end
	---One swing of `tool` at a tree or a creature. True when the server counted it.
	function Act.hit(target, tool, final)
		local mine = root()
		if not (mine and tool and target and target.Parent) then
			return false
		end
		swings += 1
		local result = ask("ToolDamageObject", target, tool, swings .. "_" .. uid, mine.CFrame, final or nil)
		return type(result) == "table" and result.Success == true
	end
	---A swing that does not wait for the answer; `done(counted)` hears it later.
	function Act.swing(target, tool, done)
		local mine = root()
		if not (mine and tool and target and target.Parent) then
			return
		end
		if isGun(tool) then
			-- One shot per firing interval, whichever target asks first.
			local gap = tonumber(tool:GetAttribute("FireRate")) or 0.35
			if N.reloading and os.clock() < N.reloading then
				return
			end
			if os.clock() - (N.lastShot or 0) < gap then
				return
			end
			N.lastShot = os.clock()
			local shots, kind = gunAmmo(tool)
			local loaded = tonumber(tool:GetAttribute("Ammo"))
			if kind ~= "Energy" and kind ~= "Infinite" and loaded ~= nil and loaded <= 0 then
				if shots > 0 then
					N.reloading = os.clock() + (tonumber(tool:GetAttribute("ReloadTime")) or 2) + 0.2
					task.spawn(function()
						pcall(function()
							remote("RequestReloadFirearm"):InvokeServer(tool)
						end)
					end)
				end
				if done then
					done(false)
				end
				return
			end
			local _, shotId = native("ProjectileClass", "GetProjectileId")
			local _, hitId = native("EnemyHandler", "GetHitRegId")
			swings += 1
			shotId = shotId or (900000 + swings)
			hitId = hitId or (swings .. "_" .. uid)
			-- The head first: a shot that lands there does more than one to the body.
			local part = target:FindFirstChild("Head") or target:FindFirstChild("Torso") or target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
			local explosive = kind ~= "Energy" and (tonumber(localPlayer:GetAttribute("Explosive" .. tostring(kind))) or 0) > 0
			task.spawn(function()
				local ok, result = pcall(function()
					local registered = remote("RegisterProjectile"):InvokeServer(tool, shotId, explosive)
					if not (type(registered) == "table" and registered.Success) then
						return registered
					end
					return remote("ProjectileDamageEnemy"):InvokeServer(target, shotId, hitId, part)
				end)
				N.stats.shots = (N.stats.shots or 0) + 1
				if done then
					done(ok and type(result) == "table" and result.Success == true)
				end
			end)
			return
		end
		swings += 1
		local id = swings .. "_" .. uid
		local found = remote("ToolDamageObject")
		task.spawn(function()
			local ok, result = pcall(function()
				return found:InvokeServer(target, tool, id, mine.CFrame)
			end)
			if done then
				done(ok and type(result) == "table" and result.Success == true)
			end
		end)
	end
	---Moves a nearby item to a spot (the way dragging does) and lets go of it.
	function Act.bring(item, cf)
		if not (item and item.Parent and item.PrimaryPart) or away(item) > SERVER_REACH then
			return false
		end
		send("RequestStartDraggingItem", item)
		task.wait(0.2)
		if not item.Parent then
			return false
		end
		item:PivotTo(cf)
		pcall(function()
			item.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
		end)
		task.wait(0.25)
		send("StopDraggingItem", item)
		return true
	end
	---Takes hold of an item the way dragging does and sets it down at `cf`.
	---The server marks the item with my id once it has handed me control of it; moving it
	---before that only moves it on my screen, and the game then burns a log the server
	---still sees lying in the woods. So it waits for the mark, parks the item beside the
	---target for a moment so the server has its new place, and only then drops it in.
	local function hold(item, cf, park)
		send("RequestStartDraggingItem", item)
		local started = os.clock()
		while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - started < 1.5 do
			task.wait(0.05)
		end
		if not (item.Parent and item.PrimaryPart) or item:GetAttribute("Owner") ~= localPlayer.UserId then
			return false
		end
		task.wait(0.1)
		local function put(where)
			item:PivotTo(where)
			pcall(function()
				for _, part in ipairs(item:GetDescendants()) do
					if part:IsA("BasePart") then
						part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
					end
				end
			end)
		end
		if park then
			put(park)
			task.wait(0.45)
			if not item.Parent then
				return true
			end
		end
		put(cf)
		task.wait(0.3)
		return true
	end
	local function beside(position)
		return CFrame.new(position + Vector3.new(11, 5, 0))
	end
	---Feeds one item to the fire. Returns the fuel it added (0 when the server said no).
	function Act.burn(item)
		local fire = mainFire()
		if not (fire and item and item.Parent) or away(item) > SERVER_REACH then
			return 0
		end
		local before = tonumber(fire:GetAttribute("FuelRemaining")) or 0
		local levelBefore = workspace:GetAttribute("Progress")
		local worth = tonumber(item:GetAttribute("BurnFuel")) or 0
		if not hold(item, CFrame.new(firePosition() + Vector3.new(0, 4, 0)), beside(firePosition())) then
			return 0
		end
		-- The game's own fire sends the request when the item lands in it; this is the spare.
		if item.Parent then
			send("RequestBurnItem", fire, item)
		end
		local waited = os.clock()
		while (tonumber(fire:GetAttribute("FuelRemaining")) or 0) <= before and workspace:GetAttribute("Progress") == levelBefore and os.clock() - waited < 2.5 do
			task.wait(0.05)
		end
		local gained = (tonumber(fire:GetAttribute("FuelRemaining")) or 0) - before
		if workspace:GetAttribute("Progress") ~= levelBefore then
			log(("campfire is now level %s"):format(tostring(workspace:GetAttribute("Progress"))))
			gained = math.max(gained, worth)
		end
		if gained <= 0 then
			if item.Parent then
				send("StopDraggingItem", item)
			end
			return 0
		end
		N.stats.burned += 1
		N.stats.fuelAdded += gained
		return gained
	end
	---Grinds one item at the scrapper (logs become wood, junk becomes scrap).
	-- Measured live (Day 1076) with the grinder's own touch zone switched off on this client:
	-- RequestScrapItem(Campground.CraftingBench, item) answers nil while the thing is still
	-- held from a pick-up made far away, and {Success=true} (gems 96 -> 97 at once) after
	-- it is let go over the grinder and picked up again there. The game's own Touched handler
	-- hides the thing on this client before the server answers and puts it back two seconds
	-- later when refused, so neither "it left the world" nor the camp totals (which other
	-- things move at the same moment) is the answer - the reply is.
	local scrapping = 0
	function Act.scrap(item)
		local site = camp()
		local scrapper = site and site:FindFirstChild("Scrapper")
		if not (scrapper and item and item.Parent) or away(item) > SERVER_REACH then
			N.scrapWhy = ("out of reach (%d studs)"):format(item and item.Parent and away(item) or -1)
			return false
		end
		local bench = site:FindFirstChild("CraftingBench")
		local zone = bench and bench:FindFirstChild("TouchZone")
		local target = zone and bench or scrapper
		local part = scrapper:FindFirstChild("Main") or scrapper.PrimaryPart or scrapper:FindFirstChildWhichIsA("BasePart", true)
		local drop = zone and CFrame.new(zone.Position + Vector3.new(0, 2, 0)) or (part.CFrame + Vector3.new(0, 5, 0))
		scrapping += 1
		if zone then
			zone.CanTouch = false
		end
		local function finish(result)
			scrapping -= 1
			if zone and scrapping <= 0 then
				scrapping = 0
				zone.CanTouch = true
			end
			if result then
				N.stats.scrapped += 1
			elseif item:IsDescendantOf(workspace) then
				send("StopDraggingItem", item)
			end
			return result
		end
		if not hold(item, drop, beside(part.Position)) then
			N.scrapWhy = ("could not pick it up from %d studs (owner %s)"):format(item.Parent and away(item) or -1, tostring(item:GetAttribute("Owner")))
			return finish(false)
		end
		local function taken()
			local result = ask("RequestScrapItem", target, item)
			return type(result) == "table" and result.Success == true
		end
		if taken() then
			return finish(true)
		end
		send("StopDraggingItem", item)
		task.wait(0.6)
		if not item:IsDescendantOf(workspace) then
			return finish(true)
		end
		send("RequestStartDraggingItem", item)
		local again = os.clock()
		while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - again < 1.2 do
			task.wait(0.05)
		end
		if item:IsDescendantOf(workspace) and item.PrimaryPart then
			item:PivotTo(drop)
			task.wait(0.35)
			if taken() then
				return finish(true)
			end
		end
		N.scrapWhy = "the grinder said no twice (held, and picked up again beside it)"
		return finish(false)
	end
	function Act.cook(item)
		local fire = mainFire()
		if not (fire and item and item.Parent) or away(item) > SERVER_REACH then
			return false
		end
		if not hold(item, CFrame.new(firePosition() + Vector3.new(0, 4, 0)), beside(firePosition())) then
			return false
		end
		-- Cooking takes the fire a while; the raw piece sits in it and comes out cooked.
		if item.Parent then
			send("RequestCookItem", fire, item)
			task.wait(0.2)
			send("StopDraggingItem", item)
		end
		N.stats.cooked += 1
		return true
	end
	function Act.eat(item)
		if not (item and item.Parent) or away(item) > handReach() + 3 then
			return false
		end
		local before = World.hunger
		local result = ask("RequestConsumeItem", item)
		task.wait(0.3)
		refresh()
		local worked = World.hunger > before + 0.5 or item.Parent == nil or (type(result) == "table" and result.Success == true) or result == true
		if worked then
			N.stats.eaten += 1
		end
		return worked
	end
	function Act.openChest(chest)
		if not (chest and chest.Parent) or away(chest) > handReach() + 3 then
			return false
		end
		local ok = native("InteractionHandler", "Interactions", "ItemChest", chest)
		if not ok and chest:HasTag("ChristmasPresent") and tostring(chest:GetAttribute("LootTable")):find("^ChristmasChest") then
			-- A present's candy canes come from the game's own open routine: never the bare remote.
			if not native("ChristmasPresentClient", "OpenChest", nil, chest) then
				return false
			end
		elseif not ok then
			send("RequestOpenItemChest", chest)
		end
		opened[chest] = true
		N.stats.chests += 1
		return true
	end
	function Act.coins(stack)
		if not (stack and stack.Parent) or away(stack) > handReach() + 3 then
			return false
		end
		ask("RequestCollectCoints", stack)
		task.wait(0.2)
		if not stack.Parent then
			N.stats.coins += 1
			return true
		end
		return false
	end
	---Puts a ground item in the sack. Only within arm's reach, like the game.
	function Act.stash(item)
		local bag = sack()
		if not (bag and item and item.Parent) or away(item) > handReach() + 6 or bagRoom() < 1 then
			return false
		end
		local count = #bagged()
		ask("RequestBagStoreItem", bag, item)
		task.wait(0.2)
		return #bagged() > count
	end
	---Empties the sack at my feet.
	function Act.unload()
		local bag, mine = sack(), root()
		if not (bag and mine) then
			return 0
		end
		local dropped = 0
		local folder = workspace:FindFirstChild("Items")
		for _, item in ipairs(bagged()) do
			local left = #bagged()
			local spot = mine.CFrame * CFrame.new(math.random(-3, 3), 1, -4)
			pcall(function()
				if item:HasTag("NPC") or item:GetAttribute("KidId") then
					item.Parent = ReplicatedStorage:FindFirstChild("TempStorage")
				else
					item:SetAttribute("LastOwner", localPlayer.UserId)
					item:PivotTo(spot)
					item.Parent = folder
				end
			end)
			send("RequestBagDropItem", bag, item, left <= 1)
			dropped += 1
			task.wait(0.25)
		end
		return dropped
	end
	---Takes a tool or a piece of armour off the ground through the game's own pick-up.
	function Act.take(item, kind)
		-- Picking up is the one thing the server wants done from right beside the item:
		-- from 55 studs it refused the Morningstar and left it parked out of sight.
		if not (item and item.Parent) then
			return false
		end
		-- Verified live: RequestHotbarItem took Poison Claws from 233 studs, so distance is
		-- no bar to asking the server directly; only the game's own pick-up wants to be close.
		local direct = away(item) > 9
		local count = #inventory()
		local folder = localPlayer:FindFirstChild("Armour")
		local worn = folder and #folder:GetChildren() or 0
		if direct then
			-- straight to the server, below
		elseif kind == "armour" then
			native("InteractionHandler", "AttemptEquipArmour", nil, item)
		else
			-- The game's own pick-up: it turns down a worse tool and one already owned.
			native("InteractionHandler", "AttemptHotbarItem", nil, item)
		end
		local started = os.clock()
		while not direct and os.clock() - started < 1.5 do
			if #inventory() > count or (folder and #folder:GetChildren() > worn) or item.Parent == localPlayer:FindFirstChild("Inventory") then
				return true
			end
			task.wait(0.1)
		end
		-- The game parks the item in TempStorage while it asks; refused, it must go back
		-- where it can be seen.
		if item.Parent and item.Parent.Name == "TempStorage" then
			item.Parent = workspace:FindFirstChild("Items")
		end
		if item.Parent ~= nil and item.Parent ~= workspace:FindFirstChild("Items") then
			return true
		end
		-- The game's own pick-up turns down anything its tier table calls a downgrade
		-- (Poison Claws against a Morningstar, a Thorn Body against a trimmed Iron Body) and
		-- never asks the server. What to carry is decided here, so the server is asked directly.
		if item.Parent == workspace:FindFirstChild("Items") then
			local storage = game:GetService("ReplicatedStorage"):FindFirstChild("TempStorage")
			if kind ~= "armour" and storage then
				pcall(function()
					item.Parent = storage
				end)
			end
			local result = ask(kind == "armour" and "RequestEquipArmour" or "RequestHotbarItem", item)
			if type(result) == "table" and result.Success then
				task.wait(0.3)
				return true
			end
			if item.Parent and item.Parent.Name == "TempStorage" then
				item.Parent = workspace:FindFirstChild("Items")
			end
		end
		return false
	end
	function Act.craft(name)
		local result = ask("CraftItem", name)
		task.wait(0.4)
		if result then
			N.stats.crafted += 1
		end
		return result
	end
	-- ── building: a planned camp inside the ring the game allows ────────────────
	-- The game takes a structure only between MinBuildingRadius (8) and
	-- (OuterZoneSize + 14) / 2 studs from the fire; that outer edge grows with the fire.
	local Build = { bad = {}, log = {} }
	N.build = Build
	function Build.limits()
		local site = camp()
		local outer = (site and tonumber(site:GetAttribute("OuterZoneSize"))) or 50
		pcall(function()
			local settings = gameClient() and gameClient().GlobalSettings
			if settings and tonumber(settings.FireOuterZoneSize) then
				outer = math.max(outer, settings.FireOuterZoneSize)
			end
		end)
		return 10, (outer + 14) / 2 - 1.5
	end
	local function footprint(instance)
		local ok, size = pcall(function()
			return instance:GetExtentsSize()
		end)
		if ok and size then
			return math.clamp(math.max(size.X, size.Z) / 2, 1.5, 12)
		end
		return 3
	end
	local function structureName(tool)
		local named = tool:GetAttribute("StructureName") or tool:GetAttribute("Structure")
		return type(named) == "string" and named or (tool.Name:gsub(" Blueprint$", ""))
	end
	---Everything already standing in the camp, as circles.
	function Build.occupied()
		local taken = {}
		local function add(instance, pad)
			local where = pivot(instance)
			if where and gap(where, firePosition()) < 120 then
				taken[#taken + 1] = { position = where, radius = footprint(instance) + (pad or 0) }
			end
		end
		local structures = workspace:FindFirstChild("Structures")
		for _, built in ipairs(structures and structures:GetChildren() or {}) do
			add(built, 0.5)
		end
		local site = camp()
		for _, fixed in ipairs(site and site:GetChildren() or {}) do
			if fixed:IsA("Model") and fixed.Name ~= "MainFire" then
				add(fixed, 1.5)
			end
		end
		return taken
	end
	-- Each kind of thing has its own side of the fire, so the camp stays in order and
	-- later builds have room: beds north, farm east, machines south, the rest west,
	-- defences on the outermost ring all round.
	local SECTOR = { bed = 0, farm = math.pi / 2, machine = math.pi, other = math.pi * 1.5 }
	local function sectorOf(name)
		if name:find("Bed", 1, true) then
			return "bed"
		elseif name:find("Farm", 1, true) or name:find("Bee", 1, true) or name:find("Pot", 1, true) then
			return "farm"
		elseif name:find("Defen", 1, true) or name:find("Wall", 1, true) or name:find("Gate", 1, true) or name:find("Trap", 1, true) or name:find("Turret", 1, true) or name:find("Torch", 1, true) then
			return "defence"
		elseif name:find("Drill", 1, true) or name:find("Crate", 1, true) or name:find("Processor", 1, true) or name:find("Machine", 1, true) or name:find("Capsule", 1, true) or name:find("Accelerometer", 1, true) or name:find("Recycler", 1, true) or name:find("Radar", 1, true) or name:find("Teleporter", 1, true) then
			return "machine"
		end
		return "other"
	end
	---Open spots for a structure of this size, best first.
	function Build.spots(name, radius)
		local inner, outer = Build.limits()
		-- Things the game lets stand anywhere (farm plots carry PlaceAnywhere) are not held
		-- to the camp ring: a crowded camp had no room left for a sixth plot within 70 studs.
		pcall(function()
			local template = ReplicatedStorage.Assets.StructureTemplates:FindFirstChild(name)
			if name:find("Farm Plot", 1, true) or (template and template:GetAttribute("PlaceAnywhere")) then
				outer = math.max(outer, 170)
			end
		end)
		local centre = firePosition()
		local taken = Build.occupied()
		local sector = sectorOf(name)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character(), workspace:FindFirstChild("Items"), workspace:FindFirstChild("Characters"), workspace:FindFirstChild("Structures") }
		local found = {}
		local from, to = math.max(inner, 9 + radius), outer - radius * 0.5
		for pass = 1, 2 do
		local fine = pass == 2
		local ring = from
		while ring <= to do
			local step = fine and 0.07 or math.max(0.12, (radius * 1.6) / ring)
			local angle = 0
			while angle < math.pi * 2 do
				local at = centre + Vector3.new(math.sin(angle), 0, -math.cos(angle)) * ring
				local free = true
				for _, other in ipairs(taken) do
					if gap(other.position, at) < other.radius + radius + 0.75 then
						free = false
						break
					end
				end
				for _, failed in ipairs(Build.bad) do
					if free and gap(failed, at) < 2.5 then
						free = false
					end
				end
				if free then
					local hit = workspace:Raycast(at + Vector3.new(0, 40, 0), Vector3.new(0, -90, 0), params)
					if hit and (hit.Instance.Name == "Grass" or hit.Instance:GetAttribute("BuildingAllowed")) then
						local score
						if sector == "defence" then
							-- Outermost first, spread evenly.
							score = (to - ring) * 10 + (angle % (math.pi / 4))
						else
							local turn = math.abs((angle - SECTOR[sector] + math.pi) % (math.pi * 2) - math.pi)
							-- Its own side first, then close in; the outer ring is left for defences.
							score = turn * 14 + (ring - from) + (ring > to - 4 and 30 or 0)
						end
						found[#found + 1] = { position = hit.Position, angle = angle, score = score, ring = ring }
					end
				end
				angle += step
			end
			ring += fine and 1.5 or math.max(2.5, radius * 0.9)
		end
		-- A crowded camp: the coarse sweep stepped over the last two gaps a Respawn Capsule
		-- would fit in. One slow, fine sweep before saying there is no room.
		if #found > 0 then
			break
		end
		end
		table.sort(found, function(x, y)
			return x.score < y.score
		end)
		return found, inner, outer
	end
	---Clears a place for something that matters by taking up the fewest defences (barbed
	---wire and stakes, tagged DefenceStructure) that stand in the way. Verified live:
	---RequestPickUpStructure:InvokeServer(structure) needs no hammer and hands the piece
	---back as a blueprint. Returns how many were taken up.
	function Build.makeRoom(name)
		local radius = 3
		pcall(function()
			local template = ReplicatedStorage.Assets.StructureTemplates:FindFirstChild(name)
			if template then
				radius = footprint(template)
			end
		end)
		local inner, outer = Build.limits()
		local centre = firePosition()
		local structures = workspace:FindFirstChild("Structures")
		local circles = {}
		for _, built in ipairs(structures and structures:GetChildren() or {}) do
			local where = pivot(built)
			if where and gap(where, centre) < 120 then
				circles[#circles + 1] = { position = where, radius = footprint(built) + 0.5, thing = built, loose = built:HasTag("DefenceStructure") or built:HasTag("CanBePickedUp") and built:GetAttribute("DefenceType") ~= nil }
			end
		end
		local site = camp()
		for _, fixed in ipairs(site and site:GetChildren() or {}) do
			local where = fixed:IsA("Model") and fixed.Name ~= "MainFire" and pivot(fixed)
			if where then
				circles[#circles + 1] = { position = where, radius = footprint(fixed) + 1.5 }
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character(), workspace:FindFirstChild("Items"), workspace:FindFirstChild("Characters"), structures }
		local best
		local ring = math.max(inner, 9 + radius)
		while ring <= outer - radius * 0.5 do
			local angle = 0
			while angle < math.pi * 2 do
				local at = centre + Vector3.new(math.sin(angle), 0, -math.cos(angle)) * ring
				local hit = workspace:Raycast(at + Vector3.new(0, 40, 0), Vector3.new(0, -90, 0), params)
				if hit and (hit.Instance.Name == "Grass" or hit.Instance:GetAttribute("BuildingAllowed")) then
					local blockers, ok = {}, true
					for _, other in ipairs(circles) do
						if gap(other.position, at) < other.radius + radius + 0.75 then
							if not other.loose then
								ok = false
								break
							end
							blockers[#blockers + 1] = other.thing
						end
					end
					if ok and #blockers > 0 and (not best or #blockers < #best) then
						best = blockers
					end
				end
				angle += 0.1
			end
			ring += 2
		end
		if not best or #best > 4 then
			return 0
		end
		local taken = 0
		for _, piece in ipairs(best) do
			local where = pivot(piece)
			if where then
				N.hover(where + Vector3.new(0, 6, 0))
				task.wait(0.4)
				local home = piece.Parent
				pcall(function()
					piece.Parent = ReplicatedStorage:FindFirstChild("TempStorage")
				end)
				local result = ask("RequestPickUpStructure", piece)
				if type(result) == "table" and result.Success then
					taken += 1
				else
					pcall(function()
						piece.Parent = home
					end)
				end
				task.wait(0.3)
			end
		end
		N.land()
		return taken
	end
	---Places a crafted blueprint. Tries the best open spots in turn and only reports
	---success once the thing is really standing there.
	function Act.place(tool)
		if not Act.equip(tool) then
			return false, "not in the hotbar"
		end
		local name = structureName(tool)
		local radius = 3
		pcall(function()
			local template = ReplicatedStorage.Assets.StructureTemplates:FindFirstChild(name)
			if template then
				radius = footprint(template)
			end
		end)
		local spots, inner, outer = Build.spots(name, radius)
		if #spots == 0 then
			return false, ("no open ground for a %.0f-stud footprint between %d and %d studs of the fire"):format(radius * 2, inner, outer)
		end
		local structures = workspace:FindFirstChild("Structures")
		local function standing()
			local count = 0
			for _, built in ipairs(structures and structures:GetChildren() or {}) do
				if built.Name == name then
					count += 1
				end
			end
			return count
		end
		local reasons = {}
		for try = 1, math.min(6, #spots) do
			local spot = spots[try]
			local before = standing()
			-- Facing the fire.
			local cf = CFrame.lookAt(spot.position, Vector3.new(firePosition().X, spot.position.Y, firePosition().Z))
			local result = ask("RequestPlaceStructure", tool, { Valid = true, Position = spot.position, CFrame = cf }, CFrame.new(), tool:GetAttribute("PlaceAnywhere"))
			local started = os.clock()
			while os.clock() - started < 1.5 and standing() <= before and tool.Parent == localPlayer:FindFirstChild("Inventory") do
				task.wait(0.1)
			end
			if standing() > before or (type(result) == "table" and result.Success and tool.Parent ~= localPlayer:FindFirstChild("Inventory")) then
				return true, ("%s at %.0f studs from the fire (allowed %d to %d)%s"):format(name, spot.ring, inner, outer, try > 1 and (", after %d refused spots: %s"):format(try - 1, table.concat(reasons, "; ")) or "")
			end
			local why = type(result) == "table" and tostring(result.Error or result.Reason or "refused") or tostring(result)
			reasons[#reasons + 1] = why
			Build.bad[#Build.bad + 1] = spot.position
			if #Build.bad > 200 then
				table.remove(Build.bad, 1)
			end
			if tool.Parent ~= localPlayer:FindFirstChild("Inventory") then
				break
			end
		end
		return false, ("%d spots refused: %s"):format(#reasons, table.concat(reasons, "; "))
	end
	N.act = Act
	N.bestTool, N.bagRoom, N.bagged, N.sack = bestTool, bagRoom, bagged, sack
	N.refresh, N.root, N.away, N.gap, N.firePosition, N.alive_ = refresh, root, away, gap, firePosition, alive
	N.Colors, N.holder, N.LABEL_FONT = Colors, holder, LABEL_FONT
	N.native, N.send, N.ask, N.loop, N.sprint = native, send, ask, loop, sprint
	N.HAND_REACH, N.SERVER_REACH, N.FOLDER = HAND_REACH, SERVER_REACH, FOLDER
	N.pivot, N.humanoid, N.character, N.inventory, N.camp, N.mainFire = pivot, humanoid, character, inventory, camp, mainFire
	-- ── carry itself across teleports (lobby <-> run), whether or not the hub loader is in autoexec ──
	pcall(function()
		local queue = queue_on_teleport or (syn and syn.queue_on_teleport) or queueonteleport
		if queue then
			queue([[
				task.wait(6)
				if game.GameId == 7326934954 and not shared.NinetyNineNights and isfile("Potent/scripts/NinetyNineNights.lua") then
					local fn = loadstring(readfile("Potent/scripts/NinetyNineNights.lua"), "=NinetyNineNights")
					if fn then
						fn()
					end
				end
			]])
		end
	end)
	-- ── staying connected. A Day-313 run ended with "You were disconnected for being idle
	-- 20 minutes": the hub's Anti-AFK (a VirtualUser click when Roblox reports idleness) was
	-- on and did not count here. Real input does: every 50 seconds the pointer is nudged a
	-- pixel and back through the same input path a hand uses, and the VirtualUser click is
	-- sent as well. ──
	loop("antiidle", 50, function()
		if Config.N99AntiIdle == false then
			return
		end
		pcall(function()
			local vim = game:GetService("VirtualInputManager")
			local at = game:GetService("UserInputService"):GetMouseLocation()
			vim:SendMouseMoveEvent(at.X + 1, at.Y, game)
			task.wait(0.05)
			vim:SendMouseMoveEvent(at.X, at.Y, game)
		end)
		pcall(function()
			local virtual = game:GetService("VirtualUser")
			virtual:CaptureController()
			virtual:ClickButton2(Vector2.new())
		end)
		N.antiIdleAt = os.clock()
	end)
	-- ── recovery: a lost connection or a hung screen goes back to the lobby, which starts a new solo run ──
	do
		local TeleportService = game:GetService("TeleportService")
		local leaving = false
		local function rejoin(why)
			if leaving or Config.N99Recover == false or not (Config.N99Auto and Config.N99AutoStart) then
				return
			end
			leaving = true
			log("RECOVERY: " .. why .. "; going back to the lobby")
			pcall(function()
				if not isfolder(FOLDER) then
					makefolder(FOLDER)
				end
				appendfile(FOLDER .. "/log.txt", ("%s RECOVERY: %s\n"):format(os.date("!%H:%M:%S"), why))
			end)
			for attempt = 1, 20 do
				pcall(function()
					TeleportService:Teleport(LOBBY_PLACE, localPlayer)
				end)
				task.wait(8)
			end
		end
		N.rejoin = rejoin
		---Leaves this run for the lobby on purpose (the Misc page's button).
		function N.leaveRun()
			leaving = true
			log("leaving the run for the lobby at the player's request")
			pcall(function()
				TeleportService:Teleport(LOBBY_PLACE, localPlayer)
			end)
		end
		table.insert(N.connections, game:GetService("GuiService").ErrorMessageChanged:Connect(function()
			local message = game:GetService("GuiService"):GetErrorMessage()
			if message and message ~= "" then
				task.wait(2)
				rejoin("the game showed: " .. message:sub(1, 80))
			end
		end))
		table.insert(N.connections, localPlayer.OnTeleport:Connect(function(state)
			if state == Enum.TeleportState.Failed then
				leaving = false
			end
		end))
		-- Stuck: down for two minutes with no return to the lobby, or five minutes in the lobby without a run starting.
		local downSince, lobbySince = nil, os.clock()
		loop("recovery", 2, function()
			if N.inLobby then
				if Config.N99Auto and Config.N99AutoStart and os.clock() - lobbySince > 300 then
					lobbySince = os.clock()
					rejoin("five minutes in the lobby without a run starting")
				end
				return
			end
			if alive() then
				downSince = nil
			else
				downSince = downSince or os.clock()
				if os.clock() - downSince > 120 then
					downSince = os.clock()
					rejoin("down for two minutes")
				end
			end
		end)
	end
	-- Nothing of mine stays lost in TempStorage, and anything valuable that leaves the
	-- hotbar (the drop key, a swap) is remembered so it is fetched back.
	N.wantBack = {}
	do
		local parked = {}
		loop("lostAndFound", 1, function()
			local temp = ReplicatedStorage:FindFirstChild("TempStorage")
			local folder = workspace:FindFirstChild("Items")
			for _, thing in ipairs(temp and folder and temp:GetChildren() or {}) do
				if thing:IsA("Model") and (thing:GetAttribute("Interaction") or thing.Name:find(" Kid's ", 1, true)) then
					parked[thing] = parked[thing] or os.clock()
					if os.clock() - parked[thing] > 6 then
						parked[thing] = nil
						thing.Parent = folder
						log(("put %s back in the world: it had been left parked out of sight"):format(thing.Name))
					end
				end
			end
		end)
		local function watch(bag)
			table.insert(N.connections, bag.ChildRemoved:Connect(function(tool)
				local kind = tool:GetAttribute("ToolName")
				local worth = (tonumber(tool:GetAttribute("WeaponDamage")) or 0) > 0 or (tonumber(tool:GetAttribute("WeaponResourceDamage")) or 0) > 0 or kind == "Item Bag" or kind == "Flashlight" or kind == "Firearm" or kind == "Fishing Rod" or kind == "Taming Flute"
				if not worth or kind == "Consumable" or kind == "Blueprint" then
					return
				end
				local name = tool.Name
				task.wait(1.2)
				-- Still gone from the hotbar (an upgrade or a swap puts something back)?
				for _, mine in ipairs(inventory()) do
					if mine.Name == name then
						return
					end
				end
				local folder = workspace:FindFirstChild("Items")
				local best, bestGap
				for _, item in ipairs(folder and folder:GetChildren() or {}) do
					if item.Name == name and item.PrimaryPart then
						local distance = away(item)
						if not bestGap or distance < bestGap then
							best, bestGap = item, distance
						end
					end
				end
				-- Not when it was pushed out by something better (the Chainsaw takes the axe's
				-- slot; fetching the axe back threw the Chainsaw out again).
				local stillWanted = true
				if best and N.upgrade then
					local ok, better = pcall(N.upgrade, best, N.kindOf(best))
					stillWanted = not ok or better == true
				end
				if best and bestGap < 120 and stillWanted then
					N.wantBack[best] = true
					log(("%s left the hotbar and lies %d studs away: going to fetch it back"):format(name, bestGap))
				end
			end))
		end
		local bag = localPlayer:FindFirstChild("Inventory")
		if bag then
			watch(bag)
		end
	end
	loop("world", 0.5, function()
		if not N.inLobby then
			refresh()
		end
	end)
end)()
