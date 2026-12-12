-- ── 99 Nights: the Blatant page's features. Each one works by itself while you play by
-- hand; none of them needs Full Auto, and all of them stand aside while Full Auto is on
-- (it does every one of these itself). ───────────────────────────────────────────
;(function()
	local N = BeyRivals
	if N.inLobby then
		return
	end
	local World, Act, Travel = N.world, N.act, N.travel
	local log = N.log
	local CollectionService = game:GetService("CollectionService")
	local B = { status = "", busy = false, stop = false, counts = { hits = 0, chops = 0, chests = 0, coins = 0, burned = 0, cooked = 0, ground = 0, brought = 0, fish = 0, eaten = 0, escapes = 0 } }
	N.blatant = B
	local function manual()
		return not Config.N99Auto and N.alive_() and not N.fighting
	end
	local function reach()
		return math.clamp(tonumber(Config.N99BReach) or 50, 12, 66)
	end
	---Runs `body` with the page's reach lent to every Act call inside it.
	local function withReach(body)
		N.reach_ = reach() - 3
		local ok, result = pcall(body)
		N.reach_ = nil
		if not ok then
			log("blatant: " .. tostring(result))
		end
		return ok and result
	end
	local function held()
		local ok, tool = N.native("InventoryHandler", "GetCurrentlyEquipped")
		tool = ok and tool or nil
		if type(tool) == "table" then
			tool = tool.Model
		end
		return typeof(tool) == "Instance" and tool or nil
	end

	-- ── kill aura and tree aura ──
	local lastHit, lastChop = 0, 0
	-- USER (n99-274): "kill aura should only work when i actually swing myself. not if i'm
	-- just holding the weapon out". A swing is your own left click (or the button held
	-- down) that the game itself received, not a click on a menu.
	local UserInputService = game:GetService("UserInputService")
	local lastSwing, swingHeld = 0, false
	table.insert(N.connections, UserInputService.InputBegan:Connect(function(input, onMenu)
		if not onMenu and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonR2) then
			lastSwing = os.clock()
			swingHeld = true
		end
	end))
	table.insert(N.connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonR2 then
			swingHeld = false
		end
	end))
	local function swinging()
		if Config.N99BAuraOnSwing == false then
			return true
		end
		if os.clock() - lastSwing < 0.45 then
			return true
		end
		-- held down: keeps swinging for as long as that same press lasts
		return swingHeld
	end
	local function weaponFor(what)
		local tool = held()
		local damage = tool and N.hitDamage(tool, what) or 0
		if tool and damage > 0 and not N.isGun(tool) and Config.N99BAuraWeapon ~= "Best" then
			return tool, false
		end
		local best
		local bestScore = 0
		for _, other in ipairs(N.inventory()) do
			if not N.isGun(other) then
				local score = N.hitDamage(other, what) * N.swingRate(other)
				if score > bestScore then
					best, bestScore = other, score
				end
			end
		end
		return best, best ~= nil and best ~= tool
	end
	local function harmless()
		local found = {}
		local folder = workspace:FindFirstChild("Characters")
		local mine = N.root()
		for _, model in ipairs(folder and mine and folder:GetChildren() or {}) do
			local hum = model:FindFirstChildOfClass("Humanoid")
			local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			-- only the small game the hunt itself goes for; never a trader, a kid or a pet
			if part and hum and hum.Health > 0 and (model.Name == "Bunny" or model.Name == "Rabbit" or model.Name:find("Bunny", 1, true)) and not model:GetAttribute("Owner") then
				found[#found + 1] = { model = model, part = part, distance = N.gap(part.Position, mine.Position) }
			end
		end
		return found
	end
	N.loop("blatantAura", 0.08, function()
		if not manual() then
			return
		end
		if Config.N99BKillAura and swinging() then
			local range = tonumber(Config.N99BAuraRange) or 30
			local targets = {}
			for _, foe in ipairs(N.enemies(range)) do
				if not foe.monster then
					targets[#targets + 1] = foe
				end
			end
			if Config.N99BAuraAnimals then
				for _, animal in ipairs(harmless()) do
					if animal.distance <= range then
						targets[#targets + 1] = animal
					end
				end
			end
			if #targets > 0 then
				local tool, swap = weaponFor("enemy")
				if tool then
					if swap then
						Act.equip(tool)
					end
					local every = N.swingEvery(tool)
					if os.clock() - lastHit >= every then
						lastHit = os.clock()
						-- one swing reaches every target in range, like the game's own area hits
						for index, target in ipairs(targets) do
							if index > (tonumber(Config.N99BAuraTargets) or 3) then
								break
							end
							task.spawn(function()
								if Act.hit(target.model, tool) then
									B.counts.hits += 1
								end
							end)
						end
					end
				end
			end
		end
		if Config.N99BTreeAura then
			local mine = N.root()
			local range = tonumber(Config.N99BTreeRange) or 25
			local map = workspace:FindFirstChild("Map")
			local tool, swap = weaponFor("tree")
			if tool and mine and os.clock() - lastChop >= N.swingEvery(tool) then
				local tier = tonumber(tool:GetAttribute("ToolTier")) or 1
				local best, bestGap
				for _, tree in ipairs(map and map:FindFirstChild("Foliage") and map.Foliage:GetChildren() or {}) do
					local trunk = tree:FindFirstChild("Trunk")
					if trunk and (tonumber(tree:GetAttribute("ToolTier")) or 0) <= tier then
						local gap = N.gap(trunk.Position, mine.Position)
						if gap <= range and (not bestGap or gap < bestGap) then
							best, bestGap = tree, gap
						end
					end
				end
				if best then
					if swap and not (Config.N99BKillAura and #N.enemies(tonumber(Config.N99BAuraRange) or 30) > 0) then
						Act.equip(tool)
					end
					lastChop = os.clock()
					task.spawn(function()
						if Act.hit(best, tool) then
							B.counts.chops += 1
						end
					end)
				end
			end
		end
	end)

	-- ── away from the things that cannot be killed ──
	N.loop("blatantEscape", 0.25, function()
		if not (Config.N99BEscape and manual()) then
			return
		end
		local range = tonumber(Config.N99BEscapeRange) or 60
		for _, foe in ipairs(N.enemies(range)) do
			if foe.monster then
				local fire = N.firePosition()
				local mine = N.root()
				-- to the fire; when the thing is at the fire as well, straight up instead
				local atFire = N.gap(foe.part.Position, fire) < range
				B.counts.escapes += 1
				B.status = ("got away from the %s (%d studs)"):format(foe.model.Name, foe.distance)
				log("blatant: " .. B.status)
				if atFire then
					N.hover(mine.Position + Vector3.new(0, 90, 0))
					task.wait(4)
					N.land()
				else
					Travel.jump(fire + Vector3.new(7, 0, 0), 4)
				end
				return
			end
		end
	end)

	-- ── things in reach: chests, coins, food, the fire, the grinder ──
	N.loop("blatantReach", 0.3, function()
		if not manual() or B.busy then
			return
		end
		if not (Config.N99BChests or Config.N99BCoins or Config.N99BEat or Config.N99BBurn or Config.N99BCook or Config.N99BGrind) then
			return
		end
		withReach(function()
			local within = reach() - 4
			local fire = N.firePosition()
			local mine = N.root()
			local campNear = N.gap(mine.Position, fire) <= within
			local did = 0
			for _, item in ipairs(N.items()) do
				if did >= 3 or not manual() then
					break
				end
				local gap = N.away(item)
				if gap <= within and item.Parent then
					local kind = N.kindOf(item)
					if kind == "chest" then
						if Config.N99BChests and not N.chestOpen(item) and Act.openChest(item) then
							B.counts.chests += 1
							did += 1
						end
					elseif kind == "coin" then
						if Config.N99BCoins and Act.coins(item) then
							B.counts.coins += 1
							did += 1
						end
					elseif item:GetAttribute("Owner") and item:GetAttribute("Owner") ~= localPlayer.UserId then
						-- something another player is holding
					elseif Config.N99BEat and World.hunger < (tonumber(Config.N99EatAt) or 110) and item:GetAttribute("RestoreHunger") and not item:GetAttribute("Cookable") then
						if Act.eat(item) then
							B.counts.eaten += 1
							did += 1
							N.refresh()
						end
					elseif campNear and Config.N99BCook and item:GetAttribute("Cookable") then
						if Act.cook(item) then
							B.counts.cooked += 1
							did += 1
						end
					elseif campNear and Config.N99BBurn and kind == "fuel" and (Config.N99BBurnAlways or World.fuel < World.fuelTarget) then
						-- (never a log the grinder switch is about to take, and never the last food)
						if Act.burn(item) > 0 then
							B.counts.burned += 1
							did += 1
							N.refresh()
						end
					elseif campNear and Config.N99BGrind and kind == "scrap" then
						if Act.scrap(item) then
							B.counts.ground += 1
							did += 1
						end
					end
				end
			end
		end)
	end)

	-- ── fishing without the minigame ──
	N.loop("blatantFish", 0.5, function()
		if not (Config.N99BFish and manual()) or B.busy then
			return
		end
		local rod
		for _, tool in ipairs(N.inventory()) do
			if tool:GetAttribute("ToolName") == "Fishing Rod" then
				rod = tool
			end
		end
		local mine = N.root()
		if not (rod and mine) then
			B.fishNote = "no rod carried"
			return
		end
		local water, waterGap, spot
		for _, part in ipairs(CollectionService:GetTagged("Water")) do
			if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
				local half = part.Size / 2
				local localPoint = part.CFrame:PointToObjectSpace(mine.Position)
				local clamped = Vector3.new(math.clamp(localPoint.X, -half.X + 2, half.X - 2), half.Y, math.clamp(localPoint.Z, -half.Z + 2, half.Z - 2))
				local point = part.CFrame:PointToWorldSpace(clamped)
				local gap = (point - mine.Position).Magnitude
				if not waterGap or gap < waterGap then
					water, waterGap, spot = part, gap, point + Vector3.new(0, 0.2, 0)
				end
			end
		end
		if not water or waterGap > 60 then
			B.fishNote = "no water within 60 studs"
			return
		end
		-- a splashing patch on that water bites in a second or two
		for _, patch in ipairs(CollectionService:GetTagged("FishHotspot")) do
			if patch:IsA("BasePart") and patch:GetAttribute("Active") == true and (patch.Position - mine.Position).Magnitude < 60 then
				spot = Vector3.new(patch.Position.X, spot.Y, patch.Position.Z)
				break
			end
		end
		if held() ~= rod then
			Act.equip(rod, true)
		end
		B.fishNote = "line out"
		local done, result = false, nil
		task.spawn(function()
			local ok, value = pcall(function()
				return game:GetService("ReplicatedStorage").RemoteEvents.StartCatchTimer:InvokeServer(rod, water, spot)
			end)
			result, done = ok and value or nil, true
		end)
		local waited = os.clock()
		while not done and os.clock() - waited < 25 and Config.N99BFish and manual() do
			task.wait(0.1)
		end
		if type(result) == "table" and result.Item then
			N.send("ConfirmCatchItem")
			B.counts.fish += 1
			B.fishNote = "caught " .. tostring(result.Item)
			task.wait(0.7)
		end
		N.send("EndCatching")
	end)

	-- ── one-shot actions (buttons). One at a time; "Stop" ends the one that is running. ──
	local function start(name, body)
		if B.busy then
			return "Busy: " .. B.status
		end
		if Config.N99Auto then
			return "Full Auto is on"
		end
		if not N.alive_() then
			return "Not in a run"
		end
		B.busy, B.stop, B.status = true, false, name
		task.spawn(function()
			local mine = N.root()
			local home = mine and mine.CFrame
			local ok, result = pcall(body, home)
			N.reach_ = nil
			N.land()
			B.busy = false
			B.status = ok and tostring(result or (name .. ": done")) or (name .. " failed: " .. tostring(result))
			log("blatant: " .. B.status)
		end)
		return "Started"
	end
	B.start = start
	local function going()
		return N.alive and N.alive_() and not B.stop and not Config.N99Auto
	end
	---Above a far thing and still, long enough for the server to see the character there.
	local function over(position, seconds)
		N.hover(position + Vector3.new(0, 6, 0))
		task.wait(seconds or 0.45)
	end
	local function back(home)
		if home then
			N.hover(home.Position + Vector3.new(0, 1, 0))
			task.wait(0.3)
		end
		N.land()
	end
	local KINDS = { Fuel = "fuel", Scrap = "scrap", Food = "food", Gems = "gem", Healing = "heal", Ammo = "ammo", Tools = "tool", Armour = "armour" }
	B.KINDS = { "Fuel", "Scrap", "Food", "Gems", "Healing", "Ammo", "Tools", "Armour" }
	---Every loose thing of one kind, nearest first, set down at `drop`.
	local function bring(what, toCamp)
		local kind = KINDS[what] or "fuel"
		return start(("Bringing %s"):format(what:lower()), function(home)
			local most = tonumber(Config.N99BBringMax) or 25
			local fire = N.firePosition()
			local centre = toCamp and (fire + Vector3.new(10, 3, 0)) or (home.Position + home.LookVector * 5 + Vector3.new(0, 2, 0))
			local list = {}
			for _, item in ipairs(N.items()) do
				local position = N.pivot(item)
				if position and N.kindOf(item) == kind and not item:GetAttribute("Owner") and N.gap(position, centre) > 14 and not (N.mazeInside and (position - home.Position).Magnitude > 5000) then
					list[#list + 1] = { item = item, gap = N.gap(position, home.Position) }
				end
			end
			table.sort(list, function(a, b)
				return a.gap < b.gap
			end)
			local moved = 0
			for index, entry in ipairs(list) do
				if moved >= most or not going() then
					break
				end
				local item = entry.item
				local position = item.Parent and N.pivot(item)
				if position then
					B.status = ("Bringing %s: %d of %d"):format(what:lower(), moved + 1, math.min(most, #list))
					if N.away(item) > 55 then
						over(position)
					end
					N.send("RequestStartDraggingItem", item)
					local started = os.clock()
					while item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId and os.clock() - started < 1.2 do
						task.wait(0.05)
					end
					if item.Parent and item.PrimaryPart and item:GetAttribute("Owner") == localPlayer.UserId then
						local drop = centre + Vector3.new((moved % 5 - 2) * 2.2, 0.5 + (moved // 25) * 1.5, (moved // 5 % 5 - 2) * 2.2)
						-- the character goes with it: the server lets go of a thing dragged out of reach
						N.hover(drop + Vector3.new(0, 7, 0))
						pcall(function()
							item:PivotTo(CFrame.new(drop))
							for _, part in ipairs(item:GetDescendants()) do
								if part:IsA("BasePart") then
									part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
								end
							end
						end)
						task.wait(0.35)
						N.send("StopDraggingItem", item)
						moved += 1
						B.counts.brought += 1
					end
				end
			end
			back(home)
			return ("Brought %d %s %s"):format(moved, what:lower(), toCamp and "to the campfire" or "to you")
		end)
	end
	B.bring = bring
	---Every chest on the map that is still shut, and every coin stack beside the way.
	function B.sweepChests()
		return start("Opening every chest", function(home)
			local list = {}
			for _, item in ipairs(N.items()) do
				local position = N.pivot(item)
				if position and N.kindOf(item) == "chest" and not N.chestOpen(item) and (position - home.Position).Magnitude < 5000 then
					list[#list + 1] = { item = item, at = position, gap = N.gap(position, home.Position) }
				end
			end
			table.sort(list, function(a, b)
				return a.gap < b.gap
			end)
			local opened = 0
			for index, entry in ipairs(list) do
				if not going() then
					break
				end
				local close
				for _, foe in ipairs(N.enemies(70, entry.at)) do
					close = close or (foe.monster and foe)
				end
				if entry.item.Parent and not close then
					B.status = ("Opening chests: %d of %d"):format(index, #list)
					over(entry.at, 0.5)
					N.reach_ = 55
					if Act.openChest(entry.item) then
						opened += 1
						B.counts.chests += 1
					end
					task.wait(0.35)
				end
			end
			back(home)
			return ("Opened %d of %d chests"):format(opened, #list)
		end)
	end
	function B.sweepCoins()
		return start("Collecting coins", function(home)
			local taken, seen = 0, 0
			for _, item in ipairs(N.items()) do
				if not going() then
					break
				end
				local position = N.pivot(item)
				if position and item.Parent and N.kindOf(item) == "coin" and (position - home.Position).Magnitude < 5000 then
					seen += 1
					over(position, 0.4)
					N.reach_ = 55
					if Act.coins(item) then
						taken += 1
						B.counts.coins += 1
					end
				end
			end
			back(home)
			return ("Collected %d of %d coin stacks"):format(taken, seen)
		end)
	end
	---Straight to a place, set down on solid ground.
	function B.go(name, position)
		if Config.N99Auto then
			return "Full Auto is on"
		end
		if not position then
			return "Nothing to go to"
		end
		if B.busy then
			return "Busy: " .. B.status
		end
		task.spawn(function()
			local ok = Travel.jump(position, 5)
			B.status = ok and ("Went to " .. name) or ("Could not land at " .. name)
		end)
		return "Going"
	end
	function B.nearest(kind)
		local mine = N.root()
		local best, bestGap, bestName
		if not mine then
			return nil
		end
		if kind == "kid" then
			local map = workspace:FindFirstChild("Map")
			for name, value in pairs(map and map:FindFirstChild("MissingKids") and map.MissingKids:GetAttributes() or {}) do
				if typeof(value) == "Vector3" and (not bestGap or N.gap(value, mine.Position) < bestGap) then
					best, bestGap, bestName = value, N.gap(value, mine.Position), name
				end
			end
			return best, bestName
		end
		for _, item in ipairs(N.items()) do
			local position = N.pivot(item)
			if position and N.kindOf(item) == kind and not (kind == "chest" and N.chestOpen(item)) then
				local gap = N.gap(position, mine.Position)
				if gap > 8 and gap < 5000 and (not bestGap or gap < bestGap) then
					best, bestGap, bestName = position, gap, item.Name
				end
			end
		end
		return best, bestName
	end
	function B.landmarks()
		local names, seen = {}, {}
		local map = workspace:FindFirstChild("Map")
		for _, place in ipairs(map and map:FindFirstChild("Landmarks") and map.Landmarks:GetChildren() or {}) do
			if not seen[place.Name] and place.Name ~= "HalloweenMaze" then
				seen[place.Name] = true
				names[#names + 1] = place.Name
			end
		end
		table.sort(names)
		return names
	end
	function B.landmarkAt(name)
		local map = workspace:FindFirstChild("Map")
		local mine = N.root()
		local best, bestGap
		for _, place in ipairs(map and map:FindFirstChild("Landmarks") and map.Landmarks:GetChildren() or {}) do
			if place.Name == name then
				local ok, at = pcall(function()
					return place:GetPivot().Position
				end)
				if ok and mine then
					local gap = N.gap(at, mine.Position)
					if not bestGap or gap < bestGap then
						best, bestGap = at, gap
					end
				end
			end
		end
		return best
	end
	function B.maze(what)
		if what == "run" then
			return start("Hedge Maze", function()
				return "Maze: " .. N.mazeRun("the Blatant page")
			end)
		end
		return start(what == "enter" and "Entering the maze" or "Leaving the maze", function()
			local ok, how = (what == "enter" and N.mazeEnter or N.mazeLeave)()
			return ("%s: %s"):format(what == "enter" and (ok and "In the maze" or "Not in") or (ok and "Out of the maze" or "Still inside"), tostring(how or ""))
		end)
	end
end)()
