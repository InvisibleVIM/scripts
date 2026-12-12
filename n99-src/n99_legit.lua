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
	-- USER (n99-268): "it should esp stuff that's better with more regard. so since i have a
	-- old flashlight already it should only esp flashlights better than it. for the top tier
	-- stuff it should always esp it."
	-- The best of each line is always marked, from any distance; anything else is marked
	-- only when it beats what is carried or worn.
	local TOP_WORDS = { Strong = true, Giant = true, Infernal = true, Obsidiron = true, Alien = true, Laser = true, Vampire = true, Tactical = true, Admin = true }
	local TOP_NAMES = {
		Chainsaw = true, Morningstar = true, Raygun = true, Katana = true, Trident = true, Kunai = true, Scythe = true,
		["Ice Sword"] = true, ["Ice Axe"] = true, ["Poison Spear"] = true, ["Poison Claws"] = true, ["Riot Shield"] = true,
		["Thorn Body"] = true, ["Poison Armour"] = true, ["Wildfire Potion"] = true, ["Bouncing Blade"] = true, Blowpipe = true,
		["Flamethrower"] = true, ["Crossbow"] = true, ["Ice Bow"] = true,
	}
	local WORD_RANK = { Old = 1, Good = 2, Strong = 3, Giant = 4, Infernal = 5 }
	local function topTier(item)
		local name = item.Name
		if TOP_NAMES[name] or TOP_WORDS[name:match("^(%a+)") or ""] then
			return true
		end
		return (tonumber(item:GetAttribute("ToolTier")) or 0) >= 4 or (tonumber(item:GetAttribute("WeaponDamage")) or 0) >= 40 or (tonumber(item:GetAttribute("Armour")) or 0) >= 0.4
	end
	---"better", "top" or nil (not worth a mark) for a tool or a piece of armour on the ground.
	local function worth(item, kind)
		-- USER (n99-273): "esp ammo for rifles and revolvers ... (only don't esp rifles and
		-- revolvers if i already have one.)" A gun you already carry is never marked, top
		-- tier or not; one you do not have is marked like any other find.
		if item:GetAttribute("ToolName") == "Firearm" then
			for _, tool in ipairs(N.inventory()) do
				if tool.Name == item.Name then
					return nil
				end
			end
		end
		if Config.N99EspTop ~= false and topTier(item) then
			return "top"
		end
		if Config.N99EspBetter == false then
			return "any"
		end
		if kind == "tool" then
			local made = item:GetAttribute("ToolName")
			-- things that are used up or thrown are not "better" or "worse" than anything
			if made == nil or made == "Consumable" or made == "ThrownWeapon" or made == "ThrownBall" then
				return "any"
			end
			-- ranked lines the game marks only by a tier or by the first word of the name
			-- (rods, flutes, flashlights, sacks): better means a higher rank than the one carried
			local function rank(tool)
				return tonumber(tool:GetAttribute("ToolTier")) or tonumber(tool:GetAttribute("Capacity")) or WORD_RANK[tool.Name:match("^(%a+)") or ""]
			end
			local mine, same = nil, false
			for _, tool in ipairs(N.inventory()) do
				if tool:GetAttribute("ToolName") == made then
					same = same or tool.Name == item.Name
					local value = rank(tool)
					if value and (not mine or value > mine) then
						mine = value
					end
				end
			end
			if same then
				return nil
			end
			local theirs = rank(item)
			if mine and theirs and (tonumber(item:GetAttribute("WeaponDamage")) or 0) == 0 then
				return theirs > mine and "better" or nil
			end
		end
		-- everything else: Full Auto's own "is this an upgrade" (damage, cutting, armour worth)
		if N.upgrade then
			local ok, better = pcall(N.upgrade, item, kind)
			if ok then
				if not better then
					return nil
				end
				-- "better than yours" only when there is one of yours to beat
				local have = false
				if kind == "armour" then
					local slot = item:GetAttribute("ArmourSlot") or item.Name:match("(%a+)$")
					local worn = localPlayer:FindFirstChild("Armour")
					for _, piece in ipairs(worn and worn:GetChildren() or {}) do
						have = have or (piece:GetAttribute("ArmourSlot") or piece.Name:match("(%a+)$")) == slot
					end
				else
					for _, tool in ipairs(N.inventory()) do
						have = have or tool:GetAttribute("ToolName") == item:GetAttribute("ToolName")
					end
				end
				return have and "better" or "any"
			end
		end
		return "any"
	end
	N.espWorth = worth
	local CollectionService = game:GetService("CollectionService")
	---A locked, still shut door within 70 studs (a Jail Cellar's door is 44 from its kid): the name of what drops its key, or true.
	local function lockedDoorNear(position)
		for level = 1, 6 do
			for _, door in ipairs(CollectionService:GetTagged("LockedDoor" .. level)) do
				if door:IsDescendantOf(workspace) and door:GetAttribute("DoorOpen") ~= true then
					local ok, at = pcall(function()
						return door:GetPivot().Position
					end)
					if ok and (at - position).Magnitude < 70 then
						local place = door.Parent
						for _, zone in ipairs(place and place:GetChildren() or {}) do
							if zone:GetAttribute("DropsKey") then
								local what = tostring(zone:GetAttribute("SpawnTable") or ""):gsub("Spawn$", ""):lower()
								return what ~= "" and (what .. "s") or true
							end
						end
						return true
					end
				end
			end
		end
		return nil
	end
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
				local rating = (kind == "tool" or kind == "armour") and Config[category[1]] and worth(item, kind)
				if rating == nil and (kind == "tool" or kind == "armour") then
					anchor = nil
				end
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
					if rating == "top" then
						add("top", anchor, text .. " (top tier)", Colors.TOP, N.gap(anchor.Position, mine.Position), true)
					else
						if rating == "better" then
							text ..= " (better than yours)"
						end
						add(kind, anchor, text, category[2], N.gap(anchor.Position, mine.Position), kind == "kid")
					end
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
						-- Can it be picked up right now? The game marks a kid that can go in the
						-- sack with CanBeBagged; one still held (a cage, its guards alive) has no
						-- such mark. And it needs a sack with room in it.
						local state
						-- USER (n99-270): "it says koala kid is collectable. that's not true. the wall
						-- is blocking him." He was in a Jail Cellar: the kid itself is marked
						-- CanBeBagged, but the cellar's door (tags Door + LockedDoor1, DoorOpen=false)
						-- is shut until a key is used on it, and the key is dropped by the animals
						-- the cellar's own spawn zone (DropsKey=true) puts around it.
						local lockedIn = lockedDoorNear(anchor.Position)
						if lockedIn then
							local key
							for _, tool in ipairs(N.inventory()) do
								key = key or (tool.Name:find("Key", 1, true) and tool.Name)
							end
							state = key and ("locked in, you carry a %s"):format(key) or ("locked in, needs the key%s"):format(lockedIn ~= true and (" the %s there drop"):format(lockedIn) or "")
						elseif model:GetAttribute("CanBeBagged") or model:GetAttribute("Interaction") == "CanBeBagged" then
							local sack = false
							for _, tool in ipairs(N.inventory()) do
								sack = sack or tool:GetAttribute("ToolName") == "Item Bag"
							end
							if not sack then
								state = "collectable, but you have no sack"
							elseif N.bagRoom and N.bagRoom() <= 0 then
								state = "collectable, but your sack is full"
							else
								state = "collectable"
							end
						else
							state = "not collectable yet"
						end
						add("kid", anchor, ("%s (lost, %s)"):format(title, state), Colors.KID, distance, true)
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
		if Config.N99EspPlayers ~= false then
			for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
				local character = player ~= localPlayer and player.Character
				local anchor = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)
				local hum = character and character:FindFirstChildOfClass("Humanoid")
				if anchor and hum then
					local name = player.DisplayName ~= player.Name and ("%s (@%s)"):format(player.DisplayName, player.Name) or player.Name
					local state = hum.Health <= 0 and "down" or ("%d hp"):format(hum.Health)
					add("player", anchor, ("%s %s"):format(name, state), Colors.PLAYER, N.gap(anchor.Position, mine.Position), Config.N99EspGlow)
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
				local trunk = (tree.Name == "Small Tree" or (tree:GetAttribute("Resource") == "Tree" and (tonumber(tree:GetAttribute("Health")) or 9999) <= 120)) and tree:FindFirstChild("Trunk")
				if trunk then
					add("tree", trunk, "Tree", Colors.TREE, N.gap(trunk.Position, mine.Position))
				end
			end
		end
		if N.espExtra then
			pcall(N.espExtra, add, spot, mine)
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
			local cap = (kind == "camp" or kind == "kid" or kind == "player" or kind == "top" or kind == "xmas") and 99 or Config.N99EspPer
			local range = (kind == "camp" or kind == "kid" or kind == "place" or kind == "player" or kind == "top" or kind == "xmas") and math.huge or Config.N99EspRange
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

	-- ── status panel (HUD) ──────────────────────────────────────────────────────
	-- USER (n99-85): a clean, dark, rounded HUD in sections with bars and a resource grid; a
	-- header to drag it by (place kept between sessions, never off screen); collapse, resize,
	-- hide and transparency; values change in place with no reflow; ESP labels never drawn
	-- over it. Every label has a fixed box, so nothing wraps or shifts as numbers change.
	local UserInputService = game:GetService("UserInputService")
	local HUD = { width = 300 }
	N.hud = HUD
	do
		local INK, PANEL, RAISED, LINE = Color3.fromHex("0F171D"), Color3.fromHex("16212A"), Color3.fromHex("1F2E3A"), Color3.fromHex("2F4757")
		local TEXT, MUTED, GOLD = Color3.fromHex("E9EEF0"), Color3.fromHex("8DA2AE"), Color3.fromHex("F2B33D")
		local GOOD, WARN, BAD, NIGHT = Color3.fromHex("46C47E"), Color3.fromHex("F2B33D"), Color3.fromHex("E5484D"), Color3.fromHex("7AA7FF")
		local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
		local BODY = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
		local LIGHT = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Regular)
		HUD.colors = { GOOD = GOOD, WARN = WARN, BAD = BAD, NIGHT = NIGHT, GOLD = GOLD, TEXT = TEXT, MUTED = MUTED }
		local function make(class, props, parent)
			local object = Instance.new(class)
			for key, value in pairs(props) do
				object[key] = value
			end
			object.Parent = parent
			return object
		end
		local function corner(parent, radius)
			make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
		end
		local function text(parent, props)
			local base = { BackgroundTransparency = 1, FontFace = BODY, TextSize = 13, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, Text = "" }
			for key, value in pairs(props) do
				base[key] = value
			end
			-- Nothing is ever cut off: the theme's typeface can be far wider than the default,
			-- so each label shrinks its own text until all of it shows.
			local label = make("TextLabel", base, parent)
			label.TextScaled = true
			make("UITextSizeConstraint", { MaxTextSize = base.TextSize, MinTextSize = 6 }, label)
			return label
		end
		local root = make("Frame", { Name = "PotentN99Hud", Size = UDim2.fromOffset(HUD.width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = INK, BorderSizePixel = 0, Active = true }, N.holder)
		corner(root, 12)
		local edge = make("UIStroke", { Color = LINE, Thickness = 1, Transparency = 0.2 }, root)
		local scale = make("UIScale", { Scale = 1 }, root)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) }, root)
		-- header: the handle to drag by, with the collapse and hide buttons
		local header = make("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = PANEL, BorderSizePixel = 0, LayoutOrder = 1, Active = true }, root)
		corner(header, 12)
		make("Frame", { Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 0, 1, -12), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, header)
		local dot = make("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(12, 10), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 2 }, header)
		corner(dot, 4)
		text(header, { Position = UDim2.fromOffset(27, 0), Size = UDim2.new(1, -90, 1, 0), FontFace = TITLE, TextSize = 14, Text = "99 NIGHTS", TextColor3 = TEXT, ZIndex = 2 })
		local function headButton(label, offset)
			local button = make("TextButton", { Size = UDim2.fromOffset(22, 20), Position = UDim2.new(1, offset, 0, 4), BackgroundColor3 = RAISED, BorderSizePixel = 0, AutoButtonColor = true, FontFace = BODY, TextSize = 14, TextColor3 = MUTED, Text = label, ZIndex = 3 }, header)
			corner(button, 6)
			return button
		end
		local hideButton = headButton("x", -28)
		local foldButton = headButton("-", -54)
		-- hero: the day, the real night and what each night is worth; the clock on the right
		local hero = make("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, LayoutOrder = 2 }, root)
		local dayLabel = text(hero, { Position = UDim2.fromOffset(14, 4), Size = UDim2.fromOffset(150, 28), FontFace = TITLE, TextSize = 26, Text = "DAY -" })
		local nightLabel = text(hero, { Position = UDim2.fromOffset(14, 31), Size = UDim2.new(1, -128, 0, 15), FontFace = LIGHT, TextSize = 12, TextColor3 = MUTED })
		local pill = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(98, 34), BackgroundColor3 = RAISED, BorderSizePixel = 0 }, hero)
		corner(pill, 9)
		local pillTop = text(pill, { Position = UDim2.fromOffset(5, 2), Size = UDim2.new(1, -10, 0, 13), FontFace = BODY, TextSize = 10, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Center })
		local pillTime = text(pill, { Position = UDim2.fromOffset(5, 14), Size = UDim2.new(1, -10, 0, 18), FontFace = TITLE, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center })
		-- everything below folds away
		local body = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3 }, root)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) }, body)
		local order = 0
		local function section(height)
			order += 1
			return make("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = order }, body)
		end
		local function rule()
			local holder = section(9)
			make("Frame", { Position = UDim2.new(0, 14, 0, 4), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0 }, holder)
		end
		local function caption(parent, label, y)
			return text(parent, { Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(80, 14), FontFace = BODY, TextSize = 10, TextColor3 = MUTED, Text = label })
		end
		-- survival: three bars
		rule()
		local bars = {}
		local function bar(name)
			local holder = section(22)
			text(holder, { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(52, 18), FontFace = BODY, TextSize = 11, TextColor3 = MUTED, Text = name })
			local track = make("Frame", { Position = UDim2.fromOffset(70, 5), Size = UDim2.new(1, -70 - 112, 0, 8), BackgroundColor3 = RAISED, BorderSizePixel = 0 }, holder)
			corner(track, 4)
			local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOOD, BorderSizePixel = 0 }, track)
			corner(fill, 4)
			local value = text(holder, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(92, 18), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right })
			bars[name] = { fill = fill, value = value }
		end
		bar("HEALTH")
		bar("HUNGER")
		bar("FIRE")
		-- resources: a grid, three across
		rule()
		local grid = section(74)
		local cells = {}
		local gridInner = make("Frame", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), BackgroundTransparency = 1 }, grid)
		for index, name in ipairs({ "WOOD", "SCRAP", "GEMS", "BENCH", "DIAMONDS", "MULTIPLIER" }) do
			local column, row = (index - 1) % 3, (index - 1) // 3
			local cell = make("Frame", { Position = UDim2.new(column / 3, column * 2, 0, row * 37), Size = UDim2.new(1 / 3, -4, 0, 33), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, gridInner)
			corner(cell, 7)
			text(cell, { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -10, 0, 12), FontFace = BODY, TextSize = 9, TextColor3 = MUTED, Text = name })
			cells[name] = text(cell, { Position = UDim2.fromOffset(8, 13), Size = UDim2.new(1, -10, 0, 18), FontFace = TITLE, TextSize = 16 })
		end
		-- progression: beds and kids
		local camp = section(55)
		local bedsLabel = text(camp, { Position = UDim2.fromOffset(14, 2), Size = UDim2.new(1, -28, 0, 16), TextSize = 12 })
		local kidsLabel = text(camp, { Position = UDim2.fromOffset(14, 19), Size = UDim2.new(1, -28, 0, 16), TextSize = 12 })
		-- pets, honey and coins: the side businesses, one quiet line
		local extraLabel = text(camp, { Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -28, 0, 16), TextSize = 12, TextColor3 = MUTED })
		-- objectives: what comes next, and what Full Auto is doing this moment
		rule()
		local nextRow = section(48)
		caption(nextRow, "NEXT GOAL", 0)
		local nextLabel = text(nextRow, { Position = UDim2.fromOffset(14, 13), Size = UDim2.new(1, -28, 0, 32), TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		local autoRow = section(50)
		local autoCaption = caption(autoRow, "FULL AUTO", 0)
		autoCaption.TextColor3 = GOLD
		local autoLabel = text(autoRow, { Position = UDim2.fromOffset(14, 13), Size = UDim2.new(1, -28, 0, 32), TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		-- threat: a strip that is only filled when something hostile is near; its room is
		-- always kept, so the panel does not jump when it appears
		local threatRow = section(30)
		local threat = make("Frame", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 0, 22), BackgroundColor3 = BAD, BackgroundTransparency = 1, BorderSizePixel = 0 }, threatRow)
		corner(threat, 7)
		local threatLabel = text(threat, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), TextSize = 12, FontFace = BODY })
		HUD.root, HUD.body = root, body

		-- place: kept in the settings as pixels from the top left, and held on screen
		local function clampPlace(x, y)
			local screen = N.holder.AbsoluteSize
			local size = root.AbsoluteSize
			return math.clamp(x, 0, math.max(screen.X - size.X, 0)), math.clamp(y, 0, math.max(screen.Y - 28 * scale.Scale, 0))
		end
		local function place()
			local screen = N.holder.AbsoluteSize
			-- -1 means "never moved": the settings file only keeps keys that have a default,
			-- so the place needs a number there or it is forgotten on every reload.
			local x, y = tonumber(Config.N99HudX) or -1, tonumber(Config.N99HudY) or -1
			if x < 0 or y < 0 then
				x, y = screen.X - HUD.width * scale.Scale - 14, 150
			end
			x, y = clampPlace(x, y)
			root.Position = UDim2.fromOffset(x, y)
		end
		function HUD.reset()
			Config.N99HudX, Config.N99HudY = -1, -1
			place()
		end
		-- Dragging follows the real pointer every frame (GetMouseLocation), measured from where
		-- the header was grabbed. Input events alone lose moves made over other windows and
		-- can miss the release, which left the panel stuck to the pointer or jumping.
		local dragging
		local function pointer(input)
			if input and input.UserInputType == Enum.UserInputType.Touch then
				return Vector2.new(input.Position.X, input.Position.Y)
			end
			return UserInputService:GetMouseLocation()
		end
		local function letGo()
			if dragging then
				dragging = nil
				Config.N99HudX, Config.N99HudY = math.floor(root.Position.X.Offset), math.floor(root.Position.Y.Offset)
			end
		end
		table.insert(N.connections, header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = { from = pointer(input), at = Vector2.new(root.Position.X.Offset, root.Position.Y.Offset), touch = input.UserInputType == Enum.UserInputType.Touch and input or nil }
			end
		end))
		table.insert(N.connections, runService.RenderStepped:Connect(function()
			if not dragging then
				return
			end
			if dragging.touch then
				if dragging.touch.UserInputState == Enum.UserInputState.End or dragging.touch.UserInputState == Enum.UserInputState.Cancel then
					return letGo()
				end
			elseif not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				return letGo()
			end
			local moved = pointer(dragging.touch) - dragging.from
			local x, y = clampPlace(dragging.at.X + moved.X, dragging.at.Y + moved.Y)
			root.Position = UDim2.fromOffset(x, y)
		end))
		foldButton.MouseButton1Click:Connect(function()
			Config.N99HudFolded = not Config.N99HudFolded
		end)
		hideButton.MouseButton1Click:Connect(function()
			Config.N99Panel = false
			pcall(UI.refreshAll)
			pcall(UI.toast, "Status panel hidden", "Switch it back on under Legit > Status panel.", 5)
		end)
		local function set(label, value, colour)
			if label.Text ~= value then
				label.Text = value
			end
			if colour and label.TextColor3 ~= colour then
				label.TextColor3 = colour
			end
		end
		local function fill(name, share, colour, value)
			local entry = bars[name]
			share = math.clamp(share ~= share and 0 or share, 0, 1)
			entry.fill.Size = UDim2.fromScale(share, 1)
			if entry.fill.BackgroundColor3 ~= colour then
				entry.fill.BackgroundColor3 = colour
			end
			set(entry.value, value)
		end
		local function grade(share)
			return share > 0.55 and GOOD or (share > 0.28 and WARN or BAD)
		end
		---Brings every value up to date. Only what changed is touched.
		function HUD.update(clock)
			local shown = Config.N99Panel and true or false
			if root.Visible ~= shown then
				root.Visible = shown
			end
			if not shown or World.state == nil then
				return
			end
			local wanted = math.clamp((tonumber(Config.N99HudScale) or 100) / 100, 0.6, 1.6)
			if math.abs(scale.Scale - wanted) > 0.001 then
				scale.Scale = wanted
			end
			local see = math.clamp((tonumber(Config.N99HudAlpha) or 8) / 100, 0, 0.9)
			if math.abs(root.BackgroundTransparency - see) > 0.001 then
				root.BackgroundTransparency = see
				header.BackgroundTransparency = see
				header:FindFirstChildOfClass("Frame").BackgroundTransparency = see
				edge.Transparency = 0.2 + see * 0.6
			end
			local folded = Config.N99HudFolded and true or false
			if body.Visible == folded then
				body.Visible = not folded
				foldButton.Text = folded and "+" or "-"
			end
			if not dragging then
				place()
			end
			N.summary()
			local now = N.campNow or {}
			set(dayLabel, ("DAY %d"):format(World.day or 0))
			local each = 1 + (now.beds or 0) + (now.kids or 0)
			set(nightLabel, ("Night %d  ·  +%d days each"):format(World.nights or 0, each))
			local night = World.state == "Night"
			set(pillTop, night and "NIGHT ENDS IN" or "NIGHT IN", night and NIGHT or GOLD)
			set(pillTime, clock(World.left), night and NIGHT or TEXT)
			if folded then
				return
			end
			local health, most = World.health or 0, World.maxHealth or 100
			fill("HEALTH", health / most, grade(health / most), ("%d / %d"):format(health, most))
			local hunger = World.hunger or 0
			fill("HUNGER", hunger / 200, grade(hunger / 200), ("%d / 200"):format(hunger))
			local fuel, target = World.fuel or 0, math.max(World.fuelTarget or 1, 1)
			local lasting = World.fireSeconds
			local fireColour = (lasting and lasting < 120) and BAD or ((lasting and lasting < 300) and WARN or Color3.fromHex("F28C3D"))
			fill("FIRE", fuel / target, fireColour, ("L%s  ·  %s"):format(tostring(World.level or "?"), lasting and clock(lasting) or ("%d/%d"):format(fuel, target)))
			set(cells.WOOD, tostring(World.wood or 0))
			set(cells.SCRAP, tostring(World.scrap or 0))
			set(cells.GEMS, tostring(World.gems or 0))
			set(cells.BENCH, "Tier " .. tostring(World.bench or 1))
			local waiting = N.diamonds and N.diamonds.waiting or 0
			set(cells.DIAMONDS, tostring(localPlayer:GetAttribute("Diamonds") or 0) .. (waiting > 0 and (" +" .. waiting) or ""))
			set(cells.MULTIPLIER, ("x%d"):format(each), each >= 9 and GOOD or TEXT)
			set(bedsLabel, ("Beds  %d / 4"):format(now.beds or 0), (now.beds or 0) >= 4 and GOOD or TEXT)
			set(kidsLabel, ("Kids  %d / 4%s"):format(now.kids or 0, (now.friends or 0) > 0 and ("  ·  %d befriended"):format(now.friends) or ""), (now.kids or 0) >= 4 and GOOD or TEXT)
			do
				local me = game:GetService("Players").LocalPlayer
				local bits = {}
				local pets, most = tonumber(me:GetAttribute("CurrentPets")), tonumber(me:GetAttribute("MaxPets"))
				if pets and most then
					bits[#bits + 1] = ("Pets %d / %d"):format(pets, most)
				end
				local honey = tonumber(workspace:GetAttribute("TotalHoney"))
				if honey and (tonumber(workspace:GetAttribute("TotalMaxHoney")) or 0) > 0 then
					bits[#bits + 1] = ("Honey %d (+%d/min)"):format(honey, tonumber(workspace:GetAttribute("TotalHoneyPerMinute")) or 0)
				end
				bits[#bits + 1] = ("Coins %d"):format(tonumber(me:GetAttribute("Coins")) or 0)
				if N.xmas and N.xmas.sack and N.xmas.sack() then
					bits[#bits + 1] = ("Candy canes %d (%.0f/h)"):format(tonumber(me:GetAttribute("CandyCanes")) or 0, (N.xmas.rate()))
				end
				set(extraLabel, table.concat(bits, "  ·  "), MUTED)
			end
			set(nextLabel, N.goal ~= "" and N.goal or "Nothing left to craft", N.goal ~= "" and TEXT or MUTED)
			if Config.N99Auto then
				set(autoLabel, (tostring(N.task or "") .. "  " .. tostring(N.detail or "")), TEXT)
				set(autoCaption, "FULL AUTO", GOLD)
			else
				set(autoLabel, "Off", MUTED)
				set(autoCaption, "FULL AUTO", MUTED)
			end
			local near = N.threatNow
			if near then
				local close = near.distance < 45
				threat.BackgroundColor3 = close and BAD or WARN
				threat.BackgroundTransparency = 0.78
				set(threatLabel, ("%s  ·  %d studs away"):format(near.model.Name, near.distance), close and Color3.fromHex("FF8A8E") or WARN)
			elseif threat.BackgroundTransparency ~= 1 then
				threat.BackgroundTransparency = 1
				set(threatLabel, "")
			end
		end
		---True when that point on the screen lies under the panel (ESP labels are not drawn there).
		function HUD.covers(x, y)
			if not root.Visible then
				return false
			end
			local at, size = Vector2.new(root.Position.X.Offset, root.Position.Y.Offset), root.AbsoluteSize
			return x > at.X - 100 and x < at.X + size.X + 100 and y > at.Y - 22 and y < at.Y + size.Y + 22
		end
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
			-- A rescued kid that is out of the world for the moment (seen with level-5 jobs) still
			-- belongs to the camp.
			local away = 0
			for _, note in pairs(N.kidsAway or {}) do
				if note.rescued then
					away += 1
					home += 1
					if note.friend then
						friends += 1
					end
				end
			end
			m.nowKids = home
			-- counted now, not at the last dusk or dawn (the panel said 2/4 with three built)
			local built = workspace:FindFirstChild("Structures")
			if built then
				local beds = 0
				for _, bed in ipairs({ "Old Bed", "Regular Bed", "Good Bed", "Giant Bed" }) do
					if built:FindFirstChild(bed) then
						beds += 1
					end
				end
				m.nowBeds = beds
			end
			N.campNow = { beds = m.nowBeds, kids = home, friends = friends, away = away, last = m.last }
			lines[#lines + 1] = ("Beds %d/4  ·  Kids home %d/4 (%d befriended%s)%s"):format(m.nowBeds, home, friends, away > 0 and (", %d away"):format(away) or "", m.last and ("  ·  last night +%d days"):format(m.last) or "")
		end
		local near = N.enemies(120)[1]
		N.threatNow = near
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
	N.loop("panel", 0.25, function()
		HUD.update(clock)
		-- ESP labels that would sit on top of the panel are switched off while they are there.
		local camera = workspace.CurrentCamera
		for anchor, entry in pairs(marks) do
			local show = true
			if camera and anchor.Parent then
				local point, onScreen = camera:WorldToViewportPoint(anchor.Position + Vector3.new(0, 2.5, 0))
				if onScreen and HUD.covers(point.X, point.Y) then
					show = false
				end
			end
			if entry.board.Enabled ~= show then
				entry.board.Enabled = show
			end
		end
		if World.state == nil then
			return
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

	-- ── Legit Fishing: you cast, it reels. The game's own minigame (Tools."Fishing Rod"):
	-- once something bites, Interface.FishingCatchFrame shows and TimingBar.Bar swings up
	-- and down (a sine, 0.5 to 0.9 sweeps a second by difficulty) past a green SuccessArea
	-- (33% of the bar's track down to 4%). A click while the two overlap adds one to the
	-- catch, a click outside takes one (four or seven on the hard ones) away, and only one
	-- click counts per sweep. So: one press per sweep, on the frame the bar is as deep in
	-- the green as it is going to get. The press is the game's own "use the held tool"
	-- (InventoryHandler.ActivateTool), the same call a mouse click makes. Nothing is cast,
	-- nothing is reeled in early and the character is never moved. ──
	do
		local RunService = game:GetService("RunService")
		local frame
		local showing, pressedThisPass, lastGap, lastCentre = false, false, nil, nil
		N.legitFish = { games = 0, presses = 0, good = 0, last = "" }
		local book = N.legitFish
		local startedAt, pressesAtStart = 0, 0
		local function find()
			if frame and frame.Parent then
				return frame
			end
			local gui = localPlayer:FindFirstChild("PlayerGui")
			local interface = gui and gui:FindFirstChild("Interface")
			frame = interface and interface:FindFirstChild("FishingCatchFrame") or (gui and gui:FindFirstChild("FishingCatchFrame", true))
			return frame
		end
		table.insert(N.connections, RunService.RenderStepped:Connect(function(delta)
			if not Config.N99LegitFish or Config.N99Auto then
				showing = false
				return
			end
			local catch = find()
			local on = catch ~= nil and catch.Visible
			if on ~= showing then
				showing = on
				pressedThisPass, lastGap, lastCentre = false, nil, nil
				if on then
					book.games += 1
					startedAt, pressesAtStart = os.clock(), book.presses
				else
					book.last = ("%d presses in %.1fs"):format(book.presses - pressesAtStart, os.clock() - startedAt)
					N.log(("legit fishing: minigame %d over, %s"):format(book.games, book.last))
				end
			end
			if not on then
				return
			end
			local timing = catch:FindFirstChild("TimingBar")
			local bar = timing and timing:FindFirstChild("Bar")
			local zone = timing and timing:FindFirstChild("SuccessArea")
			if not (bar and zone) then
				return
			end
			local barTop, barSize = bar.AbsolutePosition.Y, bar.AbsoluteSize.Y
			local zoneTop, zoneSize = zone.AbsolutePosition.Y, zone.AbsoluteSize.Y
			local centre, middle = barTop + barSize / 2, zoneTop + zoneSize / 2
			-- the game's own test: the two spans overlap
			local overlap = barTop < zoneTop + zoneSize and zoneTop < barTop + barSize
			local gap = math.abs(centre - middle)
			if not overlap then
				pressedThisPass = false
			elseif not pressedThisPass then
				-- where the bar will be next frame, at the speed it is moving now
				local speed = lastCentre and (centre - lastCentre) or 0
				local nextGap = math.abs(centre + speed - middle)
				local inside = centre >= zoneTop and centre <= zoneTop + zoneSize
				-- press when the centre is in the green, or when this frame is the closest
				-- the bar will come (a narrow zone can be stepped over between two frames)
				if inside or nextGap >= gap then
					pressedThisPass = true
					book.presses += 1
					local ok = N.native("InventoryHandler", "ActivateTool")
					if ok then
						book.good += 1
					end
				end
			end
			lastGap, lastCentre = gap, centre
		end))
	end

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
		-- USER (n99-270): "in legit have it eat berries near me if i'm not at max hunger ...
		-- well berries and carrots and anything edible." Anything ready to eat within arm's
		-- reach, whenever hunger is not full (200). The one that fills the gap best goes
		-- first, so a big meal is not spent on the last few points while a berry lies there.
		-- USER (n99-271): "don't eat cooked meat unless i'm below 75% hunger. you can eat
		-- berries and carrots as long as i'm below 95%". Things picked off the ground or a
		-- plant are snacks; everything else (cooked meat, fish, meals) is a meal.
		local SNACKS = { Berry = true, Carrot = true, Corn = true, Pumpkin = true, Apple = true, Strawberry = true, Chilli = true, Watermelon = true, Honeycomb = true }
		local snackBelow = 200 * (tonumber(Config.N99GrazeSnackAt) or 95) / 100
		local mealBelow = 200 * (tonumber(Config.N99GrazeMealAt) or 75) / 100
		if Config.N99AssistGraze and World.hunger < math.max(snackBelow, mealBelow) then
			local room = 200 - World.hunger
			local pick, pickScore
			for _, item in ipairs(N.items()) do
				local fills = tonumber(item:GetAttribute("RestoreHunger"))
				local owner = item:GetAttribute("Owner")
				if fills and fills > 0 and not item:GetAttribute("Cookable") and World.hunger < (SNACKS[item.Name] and snackBelow or mealBelow) and (owner == nil or owner == localPlayer.UserId) and N.away(item) <= reach then
					-- fits: the bigger the better; does not fit: the smaller the better
					local score = fills <= room and fills or -fills
					if not pickScore or score > pickScore then
						pick, pickScore = item, score
					end
				end
			end
			if pick then
				local before = World.hunger
				if Act.eat(pick) then
					N.grazed = (N.grazed or 0) + 1
					N.log(("assist: ate %s (hunger was %d)"):format(pick.Name, before))
					N.refresh()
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
