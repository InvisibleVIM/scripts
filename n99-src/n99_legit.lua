-- ── 99 Nights: ESP, on-screen status, guide line and reach assists ────────────────
;(function()
	local N = BeyRivals
	if N.inLobby then
		return
	end
	local World, Colors, Act = N.world, N.Colors, N.act
	local marks, spots = {}, {}
	local spotFolder = Instance.new("Folder")
	spotFolder.Name = "PotentN99Spots"
	spotFolder.Parent = workspace.Terrain
	table.insert(N.connections, { Disconnect = function()
		spotFolder:Destroy()
	end })

	local function mark(anchor, text, color, glow)
		local entry = marks[anchor]
		if not entry then
			local board = Instance.new("BillboardGui")
			board.AlwaysOnTop = true
			board.Size = UDim2.fromOffset(190, 30)
			board.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
			board.LightInfluence = 0
			board.Adornee = anchor
			board.Parent = N.holder
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.FontFace = N.LABEL_FONT
			label.TextSize = 13
			label.TextStrokeTransparency = 0.35
			label.Parent = board
			entry = { board = board, label = label }
			marks[anchor] = entry
		end
		entry.label.Text, entry.label.TextColor3, entry.seen = text, color, true
		if glow and not entry.glow then
			local model = anchor:FindFirstAncestorWhichIsA("Model")
			if model then
				local highlight = Instance.new("Highlight")
				highlight.FillTransparency = 0.8
				highlight.OutlineColor, highlight.FillColor = color, color
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				highlight.Adornee = model
				highlight.Parent = N.holder
				entry.glow = highlight
			end
		end
	end
	local function sweep()
		for anchor, entry in pairs(marks) do
			if not entry.seen or not anchor.Parent then
				entry.board:Destroy()
				if entry.glow then
					entry.glow:Destroy()
				end
				marks[anchor] = nil
			end
			entry.seen = false
		end
	end
	local function spot(key, position)
		local found = spots[key]
		if not found then
			found = Instance.new("Attachment")
			found.Name = key
			found.Parent = spotFolder
			spots[key] = found
		end
		found.WorldPosition = position
		return found
	end
	local function anchorOf(model)
		if model:IsA("BasePart") then
			return model
		end
		return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	end

	local CATEGORY = {
		fuel = { "N99EspFuel", Colors.FUEL }, scrap = { "N99EspScrap", Colors.SCRAP }, food = { "N99EspFood", Colors.FOOD },
		chest = { "N99EspChests", Colors.CHEST }, tool = { "N99EspTools", Colors.TOOL }, armour = { "N99EspArmour", Colors.ARMOUR },
		ammo = { "N99EspAmmo", Colors.AMMO }, heal = { "N99EspHeal", Colors.HEAL }, gem = { "N99EspGems", Colors.GEM }, diamond = { "N99EspGems", Colors.GEM },
		coin = { "N99EspCoins", Colors.COIN }, kid = { "N99EspKids", Colors.KID },
	}
	N.counts = {}
	N.kidsHome, N.kidsSeen = {}, {}
	---Everything worth marking, nearest first within each kind.
	local function survey()
		local mine = N.root()
		if not mine then
			return {}
		end
		local groups = {}
		local function add(kind, anchor, text, color, distance, glow)
			local list = groups[kind]
			if not list then
				list = {}
				groups[kind] = list
			end
			list[#list + 1] = { anchor = anchor, text = text, color = color, distance = distance, glow = glow }
		end
		local counts = {}
		for _, item in ipairs(N.items()) do
			local kind = N.kindOf(item)
			local category = CATEGORY[kind]
			if category and not (kind == "chest" and N.chestOpen(item)) and not (kind == "kid" and N.trinketHome(item)) then
				counts[kind] = (counts[kind] or 0) + 1
				local anchor = anchorOf(item)
				if anchor and Config[category[1]] then
					local text = item.Name
					local owner = item.Name:match("^(.- Kid)'s ")
					if owner then
						-- A kid's own belonging: it is handed to that kid once the kid is home.
						text = ("%s (take to %s)"):format(item.Name, owner)
					end
					if kind == "fuel" then
						text = ("%s +%s"):format(item.Name, tostring(item:GetAttribute("BurnFuel")))
					elseif kind == "food" and item:GetAttribute("RestoreHunger") then
						text = ("%s +%s"):format(item.Name, tostring(item:GetAttribute("RestoreHunger")))
					end
					add(kind, anchor, text, category[2], N.gap(anchor.Position, mine.Position), kind == "kid")
				end
			end
		end
		N.counts = counts
		local folder = workspace:FindFirstChild("Characters")
		local seenNow = {}
		N.kidsSeen = seenNow
		for _, model in ipairs(folder and folder:GetChildren() or {}) do
			local anchor = anchorOf(model)
			local hum = model:FindFirstChildOfClass("Humanoid")
			if anchor and (not hum or hum.Health > 0) then
				local distance = N.gap(anchor.Position, mine.Position)
				local name = model.Name
				if model:GetAttribute("KidId") then
					-- A kid is marked while it still needs fetching; one that is home is not.
					local id = model:GetAttribute("KidId")
					local title = tostring(model:GetAttribute("PingName") or name)
					if model:GetAttribute("Rescued") or model:GetAttribute("Lost") == false then
						N.kidsHome[id] = true
					elseif Config.N99EspKids then
						N.kidsSeen[id] = true
						add("kid", anchor, title .. " (lost, here)", Colors.KID, distance, true)
					end
				elseif N.isHostile(model) then
					if Config.N99EspEnemies then
						local health = hum and (" %d hp"):format(hum.Health) or ""
						add("enemy", anchor, name .. health, Colors.ENEMY, distance, Config.N99EspGlow)
					end
				elseif model:GetAttribute("AttackCooldown") ~= nil then
					if Config.N99EspAnimals then
						add("animal", anchor, name, Colors.ANIMAL, distance)
					end
				elseif Config.N99EspNpcs then
					add("npc", anchor, name, Colors.NPC, distance)
				end
			end
		end
		local map = workspace:FindFirstChild("Map")
		if Config.N99EspPlaces and map and map:FindFirstChild("Landmarks") then
			for _, place in ipairs(map.Landmarks:GetChildren()) do
				local position = N.pivot(place)
				if position then
					add("place", spot("place:" .. place.Name .. tostring(position), position), place.Name, Colors.PLACE, N.gap(position, mine.Position))
				end
			end
		end
		if Config.N99EspKids and map and map:FindFirstChild("MissingKids") then
			-- The map keeps every kid's last known place for the whole run, rescued or not, so
			-- that alone says nothing. It is only shown for a kid that is not home, not in the
			-- sack, and not already marked where it stands.
			local carried = {}
			for _, item in ipairs(N.bagged()) do
				local id = item:GetAttribute("KidId")
				if id then
					carried[id] = true
				end
			end
			for name, value in pairs(map.MissingKids:GetAttributes()) do
				if typeof(value) == "Vector3" and not N.kidsHome[name] and not carried[name] and not seenNow[name] then
					add("kid", spot("kid:" .. name, value), (name:gsub("Kid$", " Kid")) .. " (missing, last seen here)", Colors.KID, N.gap(value, mine.Position))
				end
			end
		end
		if Config.N99EspCamp and N.mainFire() then
			add("camp", spot("camp", N.firePosition()), "Campfire", Colors.CAMP, World.campGap or 0)
		end
		if Config.N99EspTrees and map and map:FindFirstChild("Foliage") then
			for _, tree in ipairs(map.Foliage:GetChildren()) do
				local trunk = tree.Name == "Small Tree" and tree:FindFirstChild("Trunk")
				if trunk then
					add("tree", trunk, "Tree", Colors.TREE, N.gap(trunk.Position, mine.Position))
				end
			end
		end
		return groups
	end
	N.loop("esp", 0.4, function()
		if not Config.N99Esp then
			sweep()
			sweep()
			return
		end
		for kind, list in pairs(survey()) do
			table.sort(list, function(a, b)
				return a.distance < b.distance
			end)
			local cap = (kind == "camp" or kind == "kid") and 99 or Config.N99EspPer
			local range = (kind == "camp" or kind == "kid" or kind == "place") and math.huge or Config.N99EspRange
			for index = 1, math.min(cap, #list) do
				local found = list[index]
				if found.distance > range then
					break
				end
				mark(found.anchor, Config.N99EspDistance and ("%s  %dm"):format(found.text, found.distance) or found.text, found.color, found.glow)
			end
		end
		sweep()
	end)

	-- ── status panel ────────────────────────────────────────────────────────────
	local panel = Instance.new("TextLabel")
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -14, 0, 150)
	panel.Size = UDim2.fromOffset(270, 20)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Color3.fromHex("16212A")
	panel.BackgroundTransparency = 0.2
	panel.BorderSizePixel = 0
	panel.FontFace = N.LABEL_FONT
	panel.TextSize = 14
	panel.TextColor3 = Color3.fromHex("E9EEF0")
	panel.TextXAlignment = Enum.TextXAlignment.Left
	panel.TextYAlignment = Enum.TextYAlignment.Top
	panel.TextWrapped = true
	panel.RichText = true
	panel.Parent = N.holder
	do
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10), UDim.new(0, 8), UDim.new(0, 8)
		pad.Parent = panel
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 8)
		round.Parent = panel
	end
	local function clock(seconds)
		seconds = math.max(0, math.floor(seconds or 0))
		return ("%d:%02d"):format(seconds // 60, seconds % 60)
	end
	---The lines both the panel and the menu show.
	function N.summary()
		local lines = {}
		lines[#lines + 1] = ("Day %d (night %d)  ·  %s, %s left"):format(World.day or 0, World.nights or 0, World.state or "?", clock(World.left))
		local fire = ("Fire %d/%d  ·  level %s"):format(World.fuel or 0, World.fuelTarget or 0, tostring(World.level))
		if World.fireSeconds then
			fire ..= ("  ·  lasts %s"):format(clock(World.fireSeconds))
		end
		lines[#lines + 1] = fire
		lines[#lines + 1] = ("Health %d/%d  ·  Hunger %d/200"):format(World.health or 0, World.maxHealth or 100, World.hunger or 0)
		lines[#lines + 1] = ("Wood %d  ·  Scrap %d  ·  Gems %d  ·  Bench %d  ·  Diamonds %s%s"):format(World.wood or 0, World.scrap or 0, World.gems or 0, World.bench or 1, tostring(localPlayer:GetAttribute("Diamonds") or 0), N.diamonds and N.diamonds.waiting > 0 and (" (%d to collect)"):format(N.diamonds.waiting) or "")
		if N.goal ~= "" then
			lines[#lines + 1] = "Next: " .. N.goal
		end
		local m = N.multiplier
		if m and m.nowBeds then
			-- Counted now, not at the last daybreak: a kid rescued at noon shows at noon.
			local home, friends = 0, 0
			for _, model in ipairs(workspace:FindFirstChild("Characters") and workspace.Characters:GetChildren() or {}) do
				if model:GetAttribute("KidId") and model:GetAttribute("Rescued") then
					home += 1
					if model:GetAttribute("Friending") then
						friends += 1
					end
				end
			end
			m.nowKids = home
			lines[#lines + 1] = ("Beds %d/4  ·  Kids home %d/4 (%d befriended)%s"):format(m.nowBeds, home, friends, m.last and ("  ·  last night +%d days"):format(m.last) or "")
		end
		local near = N.enemies(120)[1]
		if near then
			lines[#lines + 1] = ("<font color=\"#E5484D\">%s %d studs away</font>"):format(near.model.Name, near.distance)
		end
		return lines
	end
	local warned = {}
	local function warn_(key, every, title, text)
		if Config.N99Alerts and os.clock() - (warned[key] or -999) > every then
			warned[key] = os.clock()
			UI.toast(title, text, 5)
		end
	end
	N.loop("panel", 0.5, function()
		panel.Visible = Config.N99Panel
		if World.state == nil then
			return
		end
		if Config.N99Panel then
			local lines = N.summary()
			if Config.N99Auto then
				lines[#lines + 1] = ("<font color=\"#F2B33D\">Auto: %s</font> %s"):format(N.task, N.detail)
			end
			panel.Text = table.concat(lines, "\n")
		end
		if not N.alive_() then
			return
		end
		if (World.fireSeconds and World.fireSeconds < 75) or World.fuel < World.fuelTarget * 0.12 then
			warn_("fire", 45, "The fire is nearly out", ("%d fuel left. It going out at night is fatal."):format(World.fuel))
		end
		if World.state == "Day" and World.left < 40 and World.campGap > 60 then
			warn_("night", 60, "Night is close", ("%s left and the camp is %d studs away."):format(clock(World.left), World.campGap))
		end
		if World.hunger < 45 then
			warn_("hunger", 60, "You are hungry", ("Hunger is at %d of 200."):format(World.hunger))
		end
		local near = N.enemies(45)[1]
		if near then
			warn_("enemy:" .. near.model.Name, 25, near.model.Name .. " nearby", ("%d studs away."):format(near.distance))
		end
		local attack = tonumber(workspace:GetAttribute("CultistAttackDay"))
		if attack and attack == World.day then
			warn_("cult" .. attack, 600, "Cultists attack today", "They come for the camp tonight.")
		end
	end)

	-- ── guide line ──────────────────────────────────────────────────────────────
	local fromPoint, toPoint = Instance.new("Attachment"), Instance.new("Attachment")
	fromPoint.Parent, toPoint.Parent = spotFolder, spotFolder
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = fromPoint, toPoint
	beam.FaceCamera = true
	beam.Width0, beam.Width1 = 0.6, 0.6
	beam.LightEmission = 1
	beam.Transparency = NumberSequence.new(0.25)
	beam.Parent = spotFolder
	local guideBoard = Instance.new("BillboardGui")
	guideBoard.AlwaysOnTop = true
	guideBoard.Size = UDim2.fromOffset(220, 30)
	guideBoard.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	guideBoard.Adornee = toPoint
	guideBoard.Parent = N.holder
	local guideLabel = Instance.new("TextLabel")
	guideLabel.BackgroundTransparency = 1
	guideLabel.Size = UDim2.fromScale(1, 1)
	guideLabel.FontFace = N.LABEL_FONT
	guideLabel.TextSize = 15
	guideLabel.TextStrokeTransparency = 0.3
	guideLabel.Parent = guideBoard
	local GUIDE_KIND = { Chest = "chest", Fuel = "fuel", Scrap = "scrap", Food = "food", Kid = "kid" }
	local function guideTarget()
		local mine = N.root()
		local mode = Config.N99Guide
		if mode == "Camp" then
			return N.firePosition(), "Campfire", Colors.CAMP
		end
		local kind = GUIDE_KIND[mode]
		if not (kind and mine) then
			return nil
		end
		local best, bestGap, bestName
		for _, item in ipairs(N.items()) do
			if N.kindOf(item) == kind and not (kind == "chest" and N.chestOpen(item)) then
				local position = N.pivot(item)
				local distance = position and N.gap(position, mine.Position)
				if distance and (not bestGap or distance < bestGap) and (kind == "chest" or kind == "kid" or N.gap(position, N.firePosition()) > 25) then
					best, bestGap, bestName = position, distance, item.Name
				end
			end
		end
		if kind == "kid" then
			local map = workspace:FindFirstChild("Map")
			for name, value in pairs(map and map:FindFirstChild("MissingKids") and map.MissingKids:GetAttributes() or {}) do
				if typeof(value) == "Vector3" and (not bestGap or N.gap(value, mine.Position) < bestGap) then
					best, bestGap, bestName = value, N.gap(value, mine.Position), name
				end
			end
		end
		return best, bestName, CATEGORY[kind][2]
	end
	N.loop("guide", 0.2, function()
		local mine = N.root()
		local travel = Config.N99Auto and N.travel.goal
		local position, name, color
		if travel then
			position, name, color = travel, N.task, Colors.FUEL
		elseif Config.N99Guide ~= "Off" then
			position, name, color = guideTarget()
		end
		local show = mine ~= nil and position ~= nil
		beam.Enabled, guideBoard.Enabled = show, show
		if show then
			fromPoint.WorldPosition = mine.Position - Vector3.new(0, 2, 0)
			toPoint.WorldPosition = position
			beam.Color = ColorSequence.new(color)
			guideLabel.TextColor3 = color
			guideLabel.Text = ("%s  %dm"):format(name, N.gap(position, mine.Position))
		end
	end)

	-- ── reach assists (only what is within arm's reach, and only while Full Auto is off) ──
	local lastSwing = 0
	N.loop("assist", 0.2, function()
		if Config.N99Auto or not N.alive_() then
			return
		end
		local mine, hum = N.root(), N.humanoid()
		if Config.N99AutoSprint and hum.MoveDirection.Magnitude > 0.1 then
			N.sprint(true)
		end
		local reach = N.HAND_REACH
		if Config.N99ReachChests or Config.N99ReachCoins then
			for _, item in ipairs(N.items()) do
				local kind = N.kindOf(item)
				if kind == "chest" and Config.N99ReachChests and not N.chestOpen(item) and N.away(item) <= reach then
					Act.openChest(item)
					N.log("assist: opened " .. item.Name)
				elseif kind == "coin" and Config.N99ReachCoins and N.away(item) <= reach then
					Act.coins(item)
				end
			end
		end
		if Config.N99AssistEat and World.hunger < Config.N99EatAt then
			for _, item in ipairs(N.items()) do
				if item:GetAttribute("RestoreHunger") and not item:GetAttribute("Cookable") and N.away(item) <= reach then
					if Act.eat(item) then
						N.log("assist: ate " .. item.Name)
					end
					break
				end
			end
		end
		if (Config.N99AssistFeed or Config.N99AssistCook) and World.campGap < 22 then
			for _, item in ipairs(N.items()) do
				local position = N.pivot(item)
				if position and N.gap(position, N.firePosition()) < 13 and not item:GetAttribute("Owner") then
					local kind = N.kindOf(item)
					if Config.N99AssistCook and item:GetAttribute("Cookable") then
						Act.cook(item)
						break
					elseif Config.N99AssistFeed and kind == "fuel" and World.fuel < World.fuelTarget then
						local gained = Act.burn(item)
						N.log(("assist: burned %s +%d"):format(item.Name, gained))
						break
					end
				end
			end
		end
		if Config.N99AssistFight or Config.N99AssistChop then
			local ok, tool = N.native("InventoryHandler", "GetCurrentlyEquipped")
			tool = ok and tool or nil
			local cooldown = tool and tonumber(tool:GetAttribute("ToolCooldown")) or 0.5
			if tool and tool:GetAttribute("ToolName") ~= "Firearm" and os.clock() - lastSwing >= cooldown + 0.05 then
				local target
				if Config.N99AssistFight then
					local near = N.enemies(9)[1]
					if near and not near.monster and mine.CFrame.LookVector:Dot((near.part.Position - mine.Position).Unit) > 0.2 then
						target = near.model
					end
				end
				if not target and Config.N99AssistChop and (tonumber(tool:GetAttribute("WeaponResourceDamage")) or 0) > 0 then
					local map = workspace:FindFirstChild("Map")
					for _, tree in ipairs(map and map:FindFirstChild("Foliage") and map.Foliage:GetChildren() or {}) do
						local trunk = tree:FindFirstChild("Trunk")
						if trunk and N.gap(trunk.Position, mine.Position) < 7 and mine.CFrame.LookVector:Dot(Vector3.new(trunk.Position.X - mine.Position.X, 0, trunk.Position.Z - mine.Position.Z).Unit) > 0.3 then
							local need = tonumber(tree:GetAttribute("ToolTier")) or 0
							if need <= (tonumber(tool:GetAttribute("ToolTier")) or 1) then
								target = tree
								break
							end
						end
					end
				end
				if target then
					lastSwing = os.clock()
					Act.hit(target, tool)
				end
			end
		end
	end)
end)()
