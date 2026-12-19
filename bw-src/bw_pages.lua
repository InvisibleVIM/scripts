
-- BedWars pages.
;(function()
	local B = BeyRivals
	local BW = B.bw
	-- Module registry: every card made on a match page is remembered with the rows put on it, so the
	-- "V4 layout" menu can list the same modules and build its own compact controls for the same settings.
	local registry, registryCategory, registryLast, registryQuiet = {}, nil, nil, false
	local shellMakePage, shellHeading, shellToggle, shellButton = makePage, heading, toggle, UI.button
	local shellSlider, shellSegmented, shellCycler = UI.slider, UI.segmented, UI.cycler
	local function record(page, row)
		if registryLast and registryLast.page == page and not registryQuiet then
			table.insert(registryLast.rows, row)
		end
	end
	local function makePage(name, about, group)
		registryCategory = group == "Match" and name or nil
		registryLast = nil
		return shellMakePage(name, about, group)
	end
	local function heading(page, text, side, note)
		shellHeading(page, text, side, note)
		local card = UI.current[page] and UI.current[page].box
		if registryCategory and card and not registryQuiet then
			registryLast = { category = registryCategory, name = text, page = page, rows = {} }
			table.insert(registry, registryLast)
		end
	end
	local function toggle(page, text, key, note)
		-- a card is a module only when the first switch on it is a feature's own switch; cards opened by
		-- helper rows (lists and the like) are options of the module above
		if registryLast and registryLast.page == page and registryLast.key == nil and not registryQuiet then
			registryLast.key = BW.features.list[key] ~= nil and key or false
			if not registryLast.key then
				record(page, { kind = "toggle", label = text, key = key })
			end
		else
			record(page, { kind = "toggle", label = text, key = key })
		end
		return shellToggle(page, text, key, note)
	end
	function UI.slider(page, text, key, minValue, maxValue, step, format, note)
		record(page, { kind = "slider", label = text, key = key, min = minValue, max = maxValue, step = step, format = format })
		return shellSlider(page, text, key, minValue, maxValue, step, format, note)
	end
	function UI.segmented(page, text, key, options, note, names)
		record(page, { kind = "dropdown", label = text, key = key, list = options })
		return shellSegmented(page, text, key, options, note, names)
	end
	function UI.cycler(page, text, getOptions, getLabel, onPick, note)
		record(page, { kind = "dropdown", label = text, getOptions = getOptions, getLabel = getLabel, onPick = onPick })
		return shellCycler(page, text, getOptions, getLabel, onPick, note)
	end
	function UI.button(page, text, action, primary)
		record(page, { kind = "button", label = text, action = action })
		return shellButton(page, text, action, primary)
	end
	local function live(fn)
		task.spawn(function()
			while B.alive do
				pcall(fn)
				task.wait(0.5)
			end
		end)
	end
	local function studs(v)
		return v .. (v == 1 and " stud" or " studs")
	end
	local function percent(v)
		return v .. "%"
	end
	--- A one-line text setting (lists are written with commas: iron, emerald).
	--- A dropdown of players, refilled every time it is opened. kind: "team", "enemy".
	local function playerPicker(page, label, key, kind, note)
		local playerList = game:GetService("Players")
		UI.cycler(page, label, function()
			local options = { { id = "", name = "None" } }
			local mine = playerList.LocalPlayer:GetAttribute("Team")
			for _, player in ipairs(playerList:GetPlayers()) do
				local theirs = player:GetAttribute("Team")
				local spectating = player.Team and player.Team.Name == "Spectators"
				if player ~= playerList.LocalPlayer and mine ~= nil and ((kind == "team" and theirs == mine) or (kind == "enemy" and theirs ~= nil and theirs ~= mine and not spectating)) then
					table.insert(options, { id = player.Name, name = player.DisplayName ~= player.Name and (player.DisplayName .. " (@" .. player.Name .. ")") or player.Name })
				end
			end
			return options
		end, function()
			local chosen = tostring(Config[key] or "")
			return chosen ~= "" and chosen or "None"
		end, function(option)
			Config[key] = option.id
		end, note)
	end
	--- CatVape's "Sync to legit range": sets the range slider to the distance the game's own prompt uses.
	local function legitButton(page, label, key, controllerName, method, fallback)
		UI.button(page, label, function()
			local range = BW.legitRange(controllerName, method, fallback)
			Config[key] = range
			pcall(UI.refreshAll)
			return "Range set to " .. tostring(range) .. " studs"
		end)
	end
	--- CatVape's "Targets" block for one module: who it may pick and in what order.
	local function targetRows(page, prefix, name, noPriority)
		local lead = ""
		toggle(page, lead .. "Players", prefix .. "Players")
		toggle(page, lead .. "NPCs", prefix .. "Npcs")
		toggle(page, lead .. "Ignore invisible", prefix .. "Invisible")
		toggle(page, lead .. "Ignore behind walls", prefix .. "Walls")
		if noPriority then
			return
		end
		UI.cycler(page, lead .. "Priority", function()
			local options = {}
			for _, choice in ipairs({ "Players", "NPCs", "None", "Closest", "Farthest", "Lowest health", "Highest health", "Crosshair" }) do
				table.insert(options, { id = choice, name = choice })
			end
			return options
		end, function()
			return tostring(Config[prefix .. "TargetPriority"] or "None")
		end, function(option)
			Config[prefix .. "TargetPriority"] = option.id
		end, "Which targets come first; the target mode decides among equals.")
		if registryLast and registryLast.page == page and #registryLast.rows > 0 then
			local last = registryLast.rows[#registryLast.rows]
			last.key, last.list, last.getOptions, last.getLabel, last.onPick = prefix .. "TargetPriority", { "Players", "NPCs", "None", "Closest", "Farthest", "Lowest health", "Highest health", "Crosshair" }, nil, nil, nil
		end
	end
	--- A dropdown for a fixed list of choices (CatVape's longer dropdowns do not fit a segmented row).
	local function choice(page, label, key, list, note)
		UI.cycler(page, label, function()
			local options = {}
			for _, name in ipairs(list) do
				table.insert(options, { id = name, name = name })
			end
			return options
		end, function()
			return tostring(Config[key] or list[1])
		end, function(option)
			Config[key] = option.id
		end, note)
	end
	local function textField(page, label, key, note)
		record(page, { kind = "text", label = label, key = key })
		registryQuiet = true
		heading(page, label, "left", note)
		registryQuiet = false
		local row = UI.rowBase(page, 30, false)
		local box = Instance.new("TextBox")
		box.Size = UDim2.new(1, 0, 1, 0)
		box.BackgroundColor3 = UI.roles.Control
		box.BorderSizePixel = 0
		box.ClearTextOnFocus = false
		box.Font = Enum.Font.Gotham
		box.TextSize = 14
		box.TextColor3 = UI.roles.Font
		box.PlaceholderText = "empty"
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.Text = tostring(Config[key] or "")
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.Parent = box
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 7)
		corner.Parent = box
		box.Parent = row
		box.FocusLost:Connect(function()
			Config[key] = box.Text
		end)
		return box
	end
	local function failures(page, keys)
		local line = UI.infoLine(page, 36)
		live(function()
			local text = ""
			for _, key in ipairs(keys) do
				local entry = BW.features.list[key]
				if entry and entry.failed then
					text = text .. entry.name .. " could not start: " .. entry.failed .. "\n"
				end
			end
			line.Text = text
		end)
	end
	local function cps(v)
		return v .. " a second"
	end
	local function pair(page, text, low, high, minValue, maxValue, format, note)
		UI.slider(page, text .. " from", low, minValue, maxValue, 1, format, note)
		UI.slider(page, text .. " to", high, minValue, maxValue, 1, format)
	end
	do
		local page = makePage("Combat", "Fighting other players.", "Match")
		heading(page, "AimAssist", "left")
		toggle(page, "AimAssist", "BwAim")
		targetRows(page, "BwAim", nil)
		toggle(page, "Milo check", "BwAimMilo", "Skips Milo players while they are disguised as a block.")
		toggle(page, "Check block break", "BwAimBlockBreak", "Leaves the camera alone while you are breaking a block.")
		toggle(page, "Projectiles", "BwAimProjectiles", "With a bow or another launcher in hand, aims where the shot will meet a moving target.")
		UI.slider(page, "Projectile Range", "BwAimProjectileRange", 1, 300, 5, studs)
		toggle(page, "Show aim direction", "BwAimShowAim", "Draws an arrow beside your cursor pointing where it is aiming.")
		UI.slider(page, "Aim direction color", "BwAimShowHue", 0, 1, 0.01, percent)
		toggle(page, "Click aim", "BwAimClick", "Only for half a second after each sword swing.")
		toggle(page, "Require mouse down", "BwAimMouse")
		toggle(page, "Strafe increase", "BwAimStrafe")
		pair(page, "Aim speed", "BwAimSpeedMin", "BwAimSpeedMax", 1, 20, tostring)
		UI.slider(page, "Smoothness", "BwAimSmooth", 1, 20, 1, tostring)
		UI.slider(page, "Distance", "BwAimDistance", 1, 30, 1, studs)
		UI.slider(page, "Shake", "BwAimShake", 0, 100, 1, tostring)
		UI.slider(page, "Max angle", "BwAimAngle", 1, 360, 1, function(v)
			return v .. " degrees"
		end)
		UI.segmented(page, "Target mode", "BwAimTarget", { "Angle", "Distance", "Health" })
		UI.segmented(page, "Target area", "BwAimArea", { "Center", "Closest", "Head" })
		UI.segmented(page, "Mode", "BwAimMode", { "Simple", "Adaptive" })
		heading(page, "AutoClicker", "right")
		toggle(page, "AutoClicker", "BwClicker")
		toggle(page, "Swing sword", "BwClickerSword")
		pair(page, "Swing CPS", "BwClickerSwingMin", "BwClickerSwingMax", 1, 20, cps, "The game itself takes at most 9 swings a second.")
		toggle(page, "Place blocks", "BwClickerPlace")
		toggle(page, "Wool only", "BwClickerWool")
		pair(page, "Place CPS", "BwClickerPlaceMin", "BwClickerPlaceMax", 1, 20, cps)
		toggle(page, "Shop clicker", "BwClickerShop", "Keeps buying the shop item you hold click on.")
		UI.slider(page, "Delay", "BwClickerShopDelay", 0, 2, 0.01, function(v)
			return v .. " s"
		end)
		pair(page, "Buy CPS", "BwClickerBuyMin", "BwClickerBuyMax", 1, 40, cps)
		textField(page, "Blacklist", "BwClickerBlacklist", "Items the AutoClicker never clicks with, with commas.")
		heading(page, "HitregAdjuster", "left")
		toggle(page, "HitregAdjuster", "BwHitreg", "Swaps the game's attack cooldown for a hit count of your own.")
		UI.slider(page, "Hitreg", "BwHitregRate", 1, 36, 1, function(v)
			return v .. (v == 1 and " hit / 10s" or " hits / 10s")
		end)
		UI.hint(page, "35 and 36 time every hit to the server's hit window, like Killaura. Lower values space your hits out. A fury potion still speeds it up.")
		heading(page, "Reach", "right")
		toggle(page, "Reach", "BwReach")
		toggle(page, "Sword reach", "BwReachSword")
		UI.slider(page, "Attack range", "BwReachAttack", 1, 18, 0.1, studs)
		UI.slider(page, "Air reach hit chance from", "BwReachAirMin", 0, 100, 1, percent, "Chance for a hit from past normal reach to go out while the target is off the ground, picked between the two on every swing.")
		UI.slider(page, "Air reach hit chance to", "BwReachAirMax", 0, 100, 1, percent)
		toggle(page, "Break reach", "BwReachBreak")
		UI.slider(page, "Break range", "BwReachBreakRange", 1, 30, 0.1, studs)
		toggle(page, "Placement reach", "BwReachPlace")
		UI.slider(page, "Place range", "BwReachPlaceRange", 1, 60, 1, studs)
		UI.button(page, "Sync to legit range", function()
			BW.reachLegit()
		end)
		heading(page, "SilentAim", "left")
		toggle(page, "SilentAim", "BwSilentAim", "Your arrows and other projectiles fly at the enemy without you aiming exactly.")
		targetRows(page, "BwSilentAim", nil)
		UI.segmented(page, "Target Mode", "BwSilentAimMode", { "Distance", "Mouse" })
		choice(page, "Target Part", "BwSilentAimPart", { "Root", "Head", "Torso", "Left arm", "Right arm", "Left leg", "Right leg", "Closest", "Random", "Dynamic" }, "Closest: the body part nearest your mouse. Random: a part per target, changed every second. Dynamic: head with headshot bows, body otherwise.")
		UI.slider(page, "FOV", "BwSilentAimFov", 1, 1000, 1, function(v)
			return v .. " px"
		end, "How far from your mouse a target can be on screen.")
		textField(page, "Blacklist", "BwSilentAimBlacklist", "Projectiles that are never aimed, with commas.")
		toggle(page, "Use Kit Items", "BwSilentAimKit", "Also aims shots from kit items like frost staffs, the spellbook, chakrams, the lasso and the harpoon.")
		toggle(page, "Other Projectiles", "BwSilentAimOther", "Aims everything that is not an arrow or a splash potion.")
		toggle(page, "Shoot pots", "BwSilentAimPots", "Aims heal, poison and sleep splash potions.")
		toggle(page, "Milo check", "BwSilentAimMilo", "Skips Milo players while they are disguised as a block.")
		UI.slider(page, "Range", "BwSilentAimRange", 1, 1000, 1, studs)
		UI.slider(page, "Hit Chance from", "BwSilentAimHitLow", 0, 100, 1, percent)
		UI.slider(page, "Hit Chance to", "BwSilentAimHitHigh", 0, 100, 1, percent)
		UI.slider(page, "Headshot Chance from", "BwSilentAimHeadLow", 0, 100, 1, percent)
		UI.slider(page, "Headshot Chance to", "BwSilentAimHeadHigh", 0, 100, 1, percent)
		UI.slider(page, "Horizontal prediction", "BwSilentAimLeadH", 0, 2, 0.1, tostring)
		UI.slider(page, "Vertical prediction", "BwSilentAimLeadV", 0, 2, 0.1, tostring)
		heading(page, "SilentAura", "right")
		toggle(page, "SilentAura", "BwAura")
		targetRows(page, "BwAura", nil)
		UI.slider(page, "Swing time", "BwAuraSwing", 0, 0.5, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Extra swing distance", "BwAuraExtra", 0, 6, 0.5, studs, "Where the swinging starts, before hits can land.")
		UI.slider(page, "Max angle", "BwAuraAngle", 1, 360, 1, function(v)
			return v .. " degrees"
		end)
		pair(page, "Air hit chance", "BwAuraAirMin", "BwAuraAirMax", 0, 100, percent)
		UI.segmented(page, "Target mode", "BwAuraTarget", { "Health", "Distance", "Angle" })
		toggle(page, "Require mouse down", "BwAuraMouse")
		toggle(page, "Swing only", "BwAuraSwingOnly")
		toggle(page, "Show target", "BwAuraShow")
		toggle(page, "Limit to items", "BwAuraItems", "Only with the sword in hand.")
		toggle(page, "Dynamic hits", "BwAuraDynamic", "36 hits every 10 seconds instead of a safe 34.")
		toggle(page, "Silent Aim", "BwAuraSilent", "Hits without turning you. Off really turns you to the target.")
		UI.slider(page, "Aim speed", "BwAuraAimSpeed", 1, 10, 1, tostring, "How fast it turns you when Silent Aim is off.")
		UI.segmented(page, "Aim perspective", "BwAuraPerspective", { "Dynamic", "First person", "Third person" })
		toggle(page, "Show aim direction", "BwAuraShowAim", "Draws an arrow at your feet pointing at the target being hit.")
		UI.slider(page, "Target color", "BwAuraTargetHue", 0, 1, 0.01, percent)
		UI.slider(page, "Attack color", "BwAuraAttackHue", 0, 1, 0.01, percent)
		UI.slider(page, "Attack color strength", "BwAuraAttackSat", 0, 1, 0.01, percent)
		local hits = UI.kv(page, "Aura hits sent / landed / farthest")
		live(function()
			hits.Text = ("%d / %d / %.1f studs"):format(BW.state.auraHits or 0, BW.state.auraLanded or 0, BW.state.auraFarthest or 0)
		end)
		heading(page, "Sprint", "left")
		toggle(page, "Sprint", "BwSprint", "Keeps you sprinting all the time, also after you respawn.")
		heading(page, "TriggerBot", "right")
		toggle(page, "TriggerBot", "BwTrigger")
		targetRows(page, "BwTrigger", nil)
		UI.slider(page, "Range", "BwTriggerRange", 1, 18, 1, studs, "Clamped by the reach of what you hold.")
		UI.slider(page, "Angle", "BwTriggerAngle", 0, 360, 5, function(v)
			return v .. " degrees"
		end, "Swings at anything within this cone instead of only the one under the cursor.")
		pair(page, "CPS", "BwTriggerCpsMin", "BwTriggerCpsMax", 1, 9, cps)
		toggle(page, "Limit to items", "BwTriggerItems", "Only with a sword in hand.")
		toggle(page, "Continue after kill", "BwTriggerContinue")
		UI.slider(page, "Continue time", "BwTriggerContinueTime", 0.05, 2, 0.05, function(v)
			return v .. " s"
		end)
		toggle(page, "Require mouse down", "BwTriggerMouse")
		toggle(page, "Select first hit", "BwTriggerFirstHit", "Waits for the opponent to hit you first.")
		toggle(page, "AFK check", "BwTriggerAfk", "Stops after 30 seconds without input.")
		toggle(page, "Show target", "BwTriggerShow")
		toggle(page, "Region check", "BwTriggerRegion", "Also swings when an enemy is inside your sword's hit area, close and in front.")
		UI.segmented(page, "Box Animation", "BwTriggerBoxStyle", { "Bounce", "Linear", "Sine", "Back", "Quad", "Quart", "Quint", "Elastic", "Exponential", "Circular", "Cubic" })
		UI.slider(page, "Animation Speed", "BwTriggerBoxSpeed", 0, 10, 0.1, tostring)
		UI.slider(page, "Target Color", "BwTriggerColorHue", 0, 1, 0.01, percent)
		heading(page, "Velocity", "left")
		toggle(page, "Velocity", "BwVelocity")
		targetRows(page, "BwVelocity", nil)
		UI.slider(page, "Horizontal", "BwVelocityHorizontal", 0, 100, 1, percent)
		UI.slider(page, "Vertical", "BwVelocityVertical", 0, 100, 1, percent)
		UI.slider(page, "Chance from", "BwVelocityChanceMin", 0, 100, 1, percent, "Chance of the reduction taking effect: a value between the two is picked for every knockback.")
		UI.slider(page, "Chance to", "BwVelocityChanceMax", 0, 100, 1, percent)
		toggle(page, "Only when targeting", "BwVelocityTargeting", "Only while an enemy player is within 50 studs.")
		toggle(page, "AFK check", "BwVelocityAfk", "Takes full knockback while you stand still and have not pressed anything for the AFK time.")
		UI.slider(page, "AFK time", "BwVelocityAfkTime", 1, 60, 1, function(v)
			return v .. " s"
		end)
		local taken = UI.kv(page, "Knockbacks reduced")
		live(function()
			taken.Text = tostring(BW.state.knockbacks or 0)
		end)
	end
	do
		local page = makePage("Blatant", "Movement and the things a spectator would notice.", "Match")
		heading(page, "AntiFall", "left")
		toggle(page, "AntiFall", "BwAntiFall", "Prevents you from falling from lethal heights.")
		UI.segmented(page, "Mode", "BwAntiFallMode", { "Teleport", "Desync", "Normal", "Collide", "Velocity" })
		hint(page, "Teleport: back to the last safe spot. Desync: the fall is never sent to the server. Normal: touching the plane under the map carries you back. Collide: the plane is solid. Velocity: the plane launches you up.")
		UI.segmented(page, "Material", "BwAntiFallMaterial", { "Hidden", "ForceField", "Neon", "Glass", "SmoothPlastic" })
		UI.slider(page, "Color", "BwAntiFallHue", 0, 1, 0.01, percent)
		UI.slider(page, "Color strength", "BwAntiFallSat", 0, 1, 0.01, percent)
		toggle(page, "Show your desync position", "BwAntiFallShow", "Desync mode: a ghost marks where you are put back.")
		UI.slider(page, "Visual Color", "BwAntiFallShowHue", 0, 1, 0.01, percent)
		UI.slider(page, "Visual Color strength", "BwAntiFallShowSat", 0, 1, 0.01, percent)
		heading(page, "AntiVoidFlag", "right")
		toggle(page, "AntiVoidFlag", "BwAntiVoidFlag", "Takes your character back when the server pulls you back over the void, and puts you on the nearest edge.")
		heading(page, "CannonSpeed", "left")
		toggle(page, "CannonSpeed", "BwCannon", "Makes you go faster with a cannon.")
		UI.slider(page, "Speed", "BwCannonSpeed", 1, 400, 5, studs)
		UI.button(page, "Sync to legit speed", function()
			Config.BwCannonSpeed = 200
		end)
		heading(page, "FastBreak", "right")
		toggle(page, "FastBreak", "BwFastBreak", "Decreases the block hit cooldown.")
		UI.slider(page, "Break speed", "BwFastBreakSpeed", 0, 0.3, 0.01, function(v)
			return v .. " s"
		end)
		toggle(page, "Bed check", "BwFastBreakBed", "No faster while breaking a bed.")
		toggle(page, "Blacklist beehive", "BwFastBreakHive")
		toggle(page, "Use blacklist", "BwFastBreakUseList", "No faster on the blocks named below.")
		textField(page, "Blocks", "BwFastBreakList", "Block names, with commas.")
		UI.button(page, "Sync to legit speed", function()
			Config.BwFastBreakSpeed = 0.3
		end)
		UI.hint(page, "The server takes one hit about every 0.25 s. 0.25 is the fastest that helps; lower values get hits cancelled and break slower.")
		heading(page, "Fly", "left")
		toggle(page, "Fly", "BwFly")
		UI.slider(page, "Speed", "BwFlySpeed", 1, 23, 1, studs)
		UI.slider(page, "Vertical speed", "BwFlyVertical", 1, 150, 1, studs)
		toggle(page, "Wall check", "BwFlyWall")
		toggle(page, "TP down", "BwFlyTpDown", "Touches the ground under you every 1.7 s so the server does not count you as in the air too long.")
		toggle(page, "Show Progressbar", "BwFlyBar", "A bar counting down to the next TP Down.")
		heading(page, "HighJump", "right")
		toggle(page, "HighJump", "BwHighJump", "Lets you jump higher.")
		UI.segmented(page, "Mode", "BwHighJumpMode", { "Impulse", "Velocity", "CFrame", "Instant" })
		UI.slider(page, "Velocity", "BwHighJumpVelocity", 1, 150, 1, studs)
		toggle(page, "Auto disable", "BwHighJumpOnce", "Jumps once and turns itself off; otherwise every jump is boosted while you hold Space.")
		heading(page, "HitBoxes", "left")
		toggle(page, "HitBoxes", "BwHitBoxes")
		UI.segmented(page, "Mode", "BwHitBoxesMode", { "Sword", "Player" })
		UI.slider(page, "Expand", "BwHitBoxesExpand", 0, 14.4, 0.1, studs)
		toggle(page, "Show box", "BwHitBoxesShow", "Player mode: draws the bigger box on every enemy.")
		heading(page, "InfiniteFly", "right")
		toggle(page, "InfiniteFly", "BwInfFly", "Flies by keeping your real character falling high in the sky while you steer a stand-in. Space up, Left Shift down, walk to move. Switch off to land.")
		UI.slider(page, "Vertical speed", "BwInfFlySpeed", 1, 150, 1, studs)
		toggle(page, "Show distance", "BwInfFlyDistance", "Shows how many blocks you are from where you took off.")
		heading(page, "InfiniteJump", "left")
		toggle(page, "InfiniteJump", "BwInfJump", "Lets you jump again while in the air.")
		heading(page, "KeepSprint", "right")
		toggle(page, "KeepSprint", "BwKeepSprint", "Lets you sprint with a speed potion.")
		heading(page, "Killaura", "left")
		toggle(page, "Killaura", "BwKillaura")
		targetRows(page, "BwKillaura", nil)
		UI.slider(page, "Swing range", "BwKillauraSwing", 1, 40, 1, studs)
		UI.slider(page, "Attack range", "BwKillauraAttack", 1, 19, 0.5, studs, "Maximum distance to attack a target.")
		UI.slider(page, "Max angle", "BwKillauraAngle", 1, 360, 1, function(v)
			return v .. " degrees"
		end)
		pair(page, "Air hit chance", "BwKillauraAirMin", "BwKillauraAirMax", 0, 100, percent)
		UI.slider(page, "Swing time from", "BwKillauraSwingMin", 0.11, 2, 0.01, function(v)
			return v .. " s"
		end, "Seconds between swing animations.")
		UI.slider(page, "Swing time to", "BwKillauraSwingMax", 0.11, 2, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Attack speed", "BwKillauraSpeed", 0, 1, 0.01, function(v)
			return v .. " s"
		end, "Extra wait between hits; the fastest is one hit every 0.29 s.")
		UI.segmented(page, "Target mode", "BwKillauraTarget", { "Distance", "Health", "Angle" })
		toggle(page, "Require mouse down", "BwKillauraMouse")
		toggle(page, "AFK check", "BwKillauraAfk", "Stops after 30 seconds without input.")
		toggle(page, "No swing", "BwKillauraNoSwing")
		toggle(page, "Face target", "BwKillauraFace", "Turns your character toward the target it attacks.")
		toggle(page, "Limit to items", "BwKillauraItems", "Only attacks when the sword is held.")
		toggle(page, "Swing only", "BwKillauraSwingOnly", "Only attacks while you are swinging yourself.")
		toggle(page, "Show target", "BwKillauraShow")
		UI.segmented(page, "Box Animation", "BwKillauraBoxStyle", { "Bounce", "Linear", "Sine", "Back", "Quad", "Quart", "Quint", "Elastic", "Exponential", "Circular", "Cubic" })
		UI.slider(page, "Start Animation Speed", "BwKillauraBoxStart", 0, 10, 0.1, function(v)
			return tostring(v)
		end)
		UI.slider(page, "End Animation Speed", "BwKillauraBoxEnd", 0, 10, 0.1, function(v)
			return tostring(v)
		end)
		UI.slider(page, "Target Color", "BwKillauraTargetColorHue", 0, 1, 0.01, percent, "The target in swing range.")
		UI.slider(page, "Attack Color", "BwKillauraAttackColorHue", 0, 1, 0.01, percent, "The target being hit.")
		UI.slider(page, "Attack Color strength", "BwKillauraAttackColorSat", 0, 1, 0.01, percent)
		toggle(page, "Target particles", "BwKillauraParticles")
		textField(page, "Texture", "BwKillauraTexture", "Particle image id.")
		UI.slider(page, "Color Begin", "BwKillauraBeginHue", 0, 1, 0.01, percent)
		UI.slider(page, "Color End", "BwKillauraEndHue", 0, 1, 0.01, percent)
		toggle(page, "Show aim direction", "BwKillauraShowAim", "Draws an arrow at your feet pointing where Face target is aiming you.")
		UI.slider(page, "Aim direction color", "BwKillauraAimColorHue", 0, 1, 0.01, percent)
		toggle(page, "Fast Hits", "BwKillauraFast", "Deals more damage quicker using projectiles between sword hits.")
		textField(page, "Projectiles", "BwKillauraProjectiles", "Projectiles to use for fast hits, with commas.")
		toggle(page, "Use sophia", "BwKillauraSophia", "Also shoots Sophia's frost staff.")
		toggle(page, "Use whim", "BwKillauraWhim", "Also casts Whim's magic book.")
		toggle(page, "Use nazar", "BwKillauraNazar", "Also shoots Nazar's life bow, crossbow and headhunter.")
		toggle(page, "Use umeko", "BwKillauraUmeko", "Also throws Umeko's chakram, waiting for it to come back.")
		toggle(page, "Use Lasso", "BwKillauraLasso", "Also throws Lassy's lasso.")
		toggle(page, "Legit Switch", "BwKillauraLegitSwitch", "Shows the switch to the launcher and back on your own screen.")
		UI.slider(page, "Fire rate", "BwKillauraFireRate", 0, 2, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		UI.slider(page, "Continue swing from", "BwKillauraContinueLow", 0, 1000, 10, function(v)
			return string.format("%d ms", v)
		end, "Keeps playing the swing for a random time after you stop targeting.")
		UI.slider(page, "Continue swing to", "BwKillauraContinueHigh", 0, 1000, 10, function(v)
			return string.format("%d ms", v)
		end)
		toggle(page, "Attackable check", "BwKillauraAttackable", "Stops while you are stunned, frozen or carried.")
		toggle(page, "GUI check", "BwKillauraGui", "Stops while a game window like the shop is open.")
		toggle(page, "Custom Animation", "BwKillauraAnim", "First person: the sword hand runs a pose set while hitting.")
		UI.segmented(page, "Animation Mode", "BwKillauraAnimMode", { "Normal", "Slide", "Stab", "Spin", "Block", "Chop" })
		UI.slider(page, "Animation Speed", "BwKillauraAnimSpeed", 0, 2, 0.1, function(v)
			return tostring(v)
		end)
		toggle(page, "No Tween", "BwKillauraNoTween", "Snaps between poses instead of gliding.")
		local hits = UI.kv(page, "Hits sent / landed / farthest / kills")
		live(function()
			hits.Text = ("%d / %d / %.1f / %d"):format(BW.state.killHits or 0, BW.state.killLanded or 0, BW.state.killFarthest or 0, BW.state.kills or 0)
		end)
		heading(page, "LongJump", "right")
		toggle(page, "LongJump", "BwLongJump", "Needs a fireball or TNT: sets it off at your feet and rides the blast forward. Switches itself off after.")
		UI.slider(page, "Speed", "BwLongJumpSpeed", 1, 37, 1, function(v) return v .. " studs" end)
		toggle(page, "Camera direction", "BwLongJumpCamera", "Jumps where the camera looks instead of where you face.")
		UI.segmented(page, "InfiniteJump mode", "BwInfJumpMode", { "Jump", "Velocity" })
		toggle(page, "InfiniteJump TP down", "BwInfJumpTpDown")
		heading(page, "NoFall", "left")
		toggle(page, "NoFall", "BwNoFall", "Prevents taking fall damage.")
		UI.segmented(page, "Mode", "BwNoFallMode", { "Blatant", "Legit" })
		hint(page, "Blatant takes no fall damage at all. Legit uses a fireball or pearl just before you land.")
		UI.slider(page, "Fall Damage", "BwNoFallDamage", 0, 100, 0.5, function(v)
			return string.format("%.1f hp", v)
		end, "How much health a long fall still takes. 0 takes none.")
		UI.slider(page, "Health Trigger", "BwNoFallTrigger", 0.1, 100, 0.1, function(v)
			return string.format("%.1f hp", v)
		end, "Only uses an item when the fall would take at least this much.")
		toggle(page, "Fireball", "BwNoFallFireball", "Shoots a fireball at the ground so its knockback reaches you right before you land.")
		toggle(page, "Telepearl", "BwNoFallPearl", "Throws a pearl at the ground when a fireball can't make it in time.")
		toggle(page, "Legit switch", "BwNoFallLegitSwitch", "Shows the switch to the item on your own screen too.")
		toggle(page, "Switch back", "BwNoFallBack", "Goes back to what you were holding after the throw.")
		UI.slider(page, "Switch back delay from", "BwNoFallBackLow", 0, 2, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		UI.slider(page, "Switch back delay to", "BwNoFallBackHigh", 0, 2, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		heading(page, "NoSlow", "right")
		toggle(page, "NoSlow", "BwNoSlow", "Prevents you from being slowed down.")
		heading(page, "ProjectileAimbot", "left")
		toggle(page, "ProjectileAimbot", "BwProjAim", "Aims your own projectiles at the target for you.")
		targetRows(page, "BwProjAim", nil)
		UI.slider(page, "FOV", "BwProjAimFov", 1, 1000, 1, function(v)
			return v .. " px"
		end, "How far from your crosshair a target can be on screen.")
		UI.slider(page, "Range", "BwProjAimRange", 1, 1000, 1, studs)
		choice(page, "Target Part", "BwProjAimPart", { "Root", "Head", "Torso", "Left arm", "Right arm", "Left leg", "Right leg", "Closest", "Random", "Dynamic" }, "Closest: the body part nearest your mouse. Random: a part per target, changed every second. Dynamic: head with headshot bows, body otherwise.")
		toggle(page, "Show FOV", "BwProjAimShowFov", "Draws a circle around your mouse showing the FOV range (when the FOV is under 1000).")
		UI.slider(page, "FOV color: hue", "BwProjAimFovHue", 0, 1, 0.01, tostring)
		UI.slider(page, "FOV color: strength", "BwProjAimFovSat", 0, 1, 0.01, tostring)
		UI.slider(page, "FOV thickness", "BwProjAimFovThickness", 1, 10, 1, tostring)
		toggle(page, "FOV filled", "BwProjAimFovFilled")
		UI.slider(page, "Horizontal prediction", "BwProjAimLeadH", 0, 2, 0.05, tostring, "Scales how far ahead of the target you aim sideways.")
		UI.slider(page, "Vertical prediction", "BwProjAimLeadV", 0, 2, 0.05, tostring, "Scales how far ahead of the target you aim while it rises or falls.")
		toggle(page, "Auto Charge", "BwProjAimCharge", "Fires every shot at full charge, so it flies at full speed and deals full damage.")
		toggle(page, "Use Kit Items", "BwProjAimKit", "Also aims shots from kit items like frost staffs, the spellbook, chakrams, the lasso and the harpoon.")
		toggle(page, "Other Projectiles", "BwProjAimOther", "Aims everything that is not an arrow or a splash potion.")
		toggle(page, "Shoot pots", "BwProjAimPots", "Aims heal, poison and sleep splash potions.")
		textField(page, "Blacklist", "BwProjAimBlacklist", "Projectiles that are never aimed (glue counts as gloop), with commas.")
		toggle(page, "Milo check", "BwProjAimMilo", "Skips Milo players while they are disguised as a block.")
		heading(page, "ProjectileAura", "right")
		toggle(page, "ProjectileAura", "BwProjAura")
		UI.slider(page, "Range", "BwProjAuraRange", 1, 50, 1, studs)
		choice(page, "Target Part", "BwProjAuraPart", { "Root", "Head", "Torso", "Random", "Dynamic" }, "Random picks a new part for every shot. Dynamic aims at the head with headshot bows.")
		targetRows(page, "BwProjAura", nil)
		toggle(page, "AFK check", "BwProjAuraAfk")
		textField(page, "Projectiles", "BwProjAuraProjectiles", "What it may shoot, with commas.")
		toggle(page, "Use Kit Items", "BwProjAuraKit", "Also shoots kit items like frost staffs, the spellbook, chakrams and life bows.")
		UI.slider(page, "Fire rate from", "BwProjAuraDelayMin", 0, 1, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Fire rate to", "BwProjAuraDelayMax", 0, 1, 0.01, function(v)
			return v .. " s"
		end)
		local shots = UI.kv(page, "Shots sent / accepted / landed")
		live(function()
			shots.Text = ("%d / %d / %d"):format(BW.state.shots or 0, BW.state.shotsAccepted or 0, BW.state.shotsLanded or 0)
		end)
		heading(page, "Speed", "left")
		toggle(page, "Speed", "BwSpeed")
		UI.segmented(page, "Mode", "BwSpeedMode", { "Blatant", "Legit" })
		UI.slider(page, "Speed", "BwSpeedValue", 1, 23, 1, studs)
		toggle(page, "Wall check", "BwSpeedWall")
		toggle(page, "AutoJump", "BwSpeedJump", "Jumps while an enemy is near.")
		toggle(page, "Always jump", "BwSpeedAlwaysJump")
		toggle(page, "Damage Boost", "BwSpeedBoost", "Goes faster for a moment after you take knockback, while the server still allows it.")
		toggle(page, "Auto calculate", "BwSpeedAuto", "Works the extra speed out from the knockback you took and your ping.")
		UI.slider(page, "Extra speed", "BwSpeedExtra", 1, 40, 1, studs, "Used when Auto calculate is off.")
		heading(page, "Spider", "right")
		toggle(page, "Spider", "BwSpider", "Lets you climb straight up walls by walking into them.")
		UI.segmented(page, "Mode", "BwSpiderMode", { "Velocity", "Impulse", "CFrame", "Part" })
		UI.slider(page, "Speed", "BwSpiderSpeed", 0, 100, 1, studs)
		toggle(page, "Climb state", "BwSpiderClimb", "Puts your character in the climbing state while going up.")
	end
	do
		local page = makePage("Render", "Seeing players, beds, items and chests.", "Match")
		heading(page, "BedESP", "left")
		toggle(page, "BedESP", "BwBedEsp", "A box, team, health and distance on every bed.")
		toggle(page, "Bounding box", "BwBedEspBox")
		toggle(page, "Team color", "BwBedEspTeamColor")
		toggle(page, "Name", "BwBedEspName")
		toggle(page, "Health text", "BwBedEspHealth")
		toggle(page, "Distance", "BwBedEspDistance")
		toggle(page, "Hide own bed", "BwBedEspHideOwn")
		UI.slider(page, "Box thickness", "BwBedEspThickness", 1, 4, 1, tostring)
		toggle(page, "Distance check", "BwBedEspDistanceCheck")
		UI.slider(page, "Max distance", "BwBedEspMaxDistance", 10, 1000, 10, studs)
		UI.slider(page, "Scale", "BwBedEspScale", 0.1, 1.5, 0.1, tostring)
		UI.slider(page, "Name scale", "BwBedEspNameScale", 0.1, 2, 0.1, tostring)
		toggle(page, "Health bar", "BwBedEspBar")
		UI.slider(page, "Health bar width", "BwBedEspBarWidth", 1, 6, 1, tostring)
		UI.slider(page, "Health scale", "BwBedEspHealthScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Distance scale", "BwBedEspDistanceScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Distance color", "BwBedEspDistanceHue", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color strength", "BwBedEspDistanceSat", 0, 1, 0.01, percent)
		toggle(page, "Text background", "BwBedEspBackground")
		heading(page, "BedPlates", "right")
		toggle(page, "BedPlates", "BwBedPlates", "Shows what each bed is covered with.")
		toggle(page, "Layer Counter", "BwBedPlatesLayers")
		toggle(page, "Exclude own bed", "BwBedPlatesHideOwn")
		UI.slider(page, "Counter Text Color", "BwBedPlatesCountHue", 0, 1, 0.01, percent)
		UI.slider(page, "Counter Text Color strength", "BwBedPlatesCountSat", 0, 1, 0.01, percent)
		toggle(page, "Background", "BwBedPlatesBackground")
		UI.slider(page, "Scale", "BwBedPlatesScale", 0.5, 2, 0.1, tostring)
		heading(page, "Chams", "left")
		toggle(page, "Chams", "BwChams", "Highlights players through walls.")
		toggle(page, "Fill", "BwChamsFill")
		UI.slider(page, "Fill transparency", "BwChamsFillAlpha", 0, 100, 1, percent)
		toggle(page, "Outline", "BwChamsOutline")
		toggle(page, "Through walls", "BwChamsWalls")
		toggle(page, "Chams: target players", "BwChamsPlayers")
		toggle(page, "Chams: ignore invisible", "BwChamsInvisible")
		toggle(page, "Chams: ignore behind walls", "BwChamsHideWalled")
		toggle(page, "Teammates", "BwChamsTeam")
		UI.slider(page, "Outline transparency", "BwChamsOutlineAlpha", 0, 100, 1, tostring)
		UI.segmented(page, "Style", "BwChamsStyle", { "Highlight", "Model", "X-Ray", "ForceField", "Neon", "Grid", "Scanlines" })
		UI.slider(page, "Model distance", "BwChamsModelDistance", 25, 1000, 25, studs, "Model and X-Ray skip players farther than this.")
		UI.slider(page, "Model players", "BwChamsModelPlayers", 1, 20, 1, tostring, "Most players drawn at once in Model and X-Ray, nearest first.")
		UI.slider(page, "Model transparency", "BwChamsModelAlpha", 0, 100, 5, percent)
		toggle(page, "Visible color", "BwChamsVisible", "Players in plain sight get their own colour. Not in Model and X-Ray.")
		UI.slider(page, "Visible color hue", "BwChamsVisibleHue", 0, 1, 0.01, percent)
		heading(page, "CropESP", "right")
		toggle(page, "CropESP", "BwCropEsp", "Marks crops that are ready to harvest.")
		UI.slider(page, "Transparency", "BwCropEspAlpha", 0, 1, 0.05, tostring)
		UI.slider(page, "Scale", "BwCropEspScale", 0.1, 1.5, 0.1, tostring)
		heading(page, "ESP", "left")
		toggle(page, "ESP", "BwEsp", "Name, health and distance over every other player, through walls.")
		toggle(page, "Show self", "BwEspSelf")
		toggle(page, "Target players", "BwEspPlayers")
		toggle(page, "Target NPCs", "BwEspNpcs")
		toggle(page, "Ignore invisible", "BwEspInvisible")
		toggle(page, "Ignore behind walls", "BwEspWalls")
		toggle(page, "Teammates", "BwEspTeam")
		toggle(page, "Name", "BwEspName")
		toggle(page, "Use displayname", "BwEspDisplayName")
		toggle(page, "Health text", "BwEspHealth")
		toggle(page, "Distance", "BwEspDistance")
		toggle(page, "Held item", "BwEspHeld")
		toggle(page, "Distance check", "BwEspDistanceCheck")
		UI.slider(page, "Max distance", "BwEspMaxDistance", 10, 1000, 10, studs)
		UI.slider(page, "Scale", "BwEspScale", 0.1, 1.5, 0.1, tostring)
		UI.segmented(page, "Style", "BwEspStyle", { "Modern", "Legacy" })
		toggle(page, "Bounding box", "BwEspBox")
		UI.segmented(page, "Mode", "BwEspMode", { "2D", "3D", "Skeleton" })
		UI.segmented(page, "Box style", "BwEspBoxStyle", { "Corners", "Full", "Rounded", "Dot" })
		UI.slider(page, "Box color", "BwEspBoxHue", 0, 1, 0.01, percent, "Strength 0 uses the team colour.")
		UI.slider(page, "Box color strength", "BwEspBoxSat", 0, 1, 0.01, percent)
		UI.slider(page, "Box thickness", "BwEspBoxThickness", 1, 4, 1, tostring)
		toggle(page, "Filled", "BwEspFilled")
		UI.slider(page, "Transparency", "BwEspTransparency", 0, 1, 0.05, tostring)
		toggle(page, "Inline tag", "BwEspInline", "Health and distance inside the name tag; off shows them under the box.")
		toggle(page, "Device", "BwEspDevice", "Shows PC, Console or Mobile before the name.")
		toggle(page, "Health bar", "BwEspHealthBar")
		UI.slider(page, "Health bar width", "BwEspHealthBarWidth", 1, 6, 1, tostring)
		UI.slider(page, "Health scale", "BwEspHealthScale", 0.1, 2, 0.1, tostring)
		toggle(page, "Text background", "BwEspBackground")
		UI.slider(page, "Background transparency", "BwEspBackAlpha", 0, 1, 0.05, tostring)
		UI.segmented(page, "Font", "BwEspFont", { "GothamBold", "Gotham", "SourceSans", "Arial", "Code", "Oswald", "TitilliumWeb" })
		toggle(page, "Equipment", "BwEspEquipment", "Icons of what they hold and wear, and their kit.")
		toggle(page, "Enchant", "BwEspEnchant", "Icon of the enchant they have active.")
		toggle(page, "Rank", "BwEspRank", "Their ranked division icon, asked once per player.")
		UI.slider(page, "Icon scale", "BwEspIconScale", 0.2, 2, 0.1, tostring)
		toggle(page, "Inventory", "BwEspInventory", "How many of each listed item they carry.")
		textField(page, "Inventory items", "BwEspInventoryItems", "Item types to count, with commas. Empty shows everything.")
		textField(page, "Highlighted players", "BwEspHighlighted", "Usernames or display names, with commas.")
		UI.slider(page, "Highlight color", "BwEspHighlightHue", 0, 1, 0.01, percent)
		heading(page, "FPSBooster", "right")
		toggle(page, "FPSBooster", "BwFpsBooster", "Switches off the expensive parts of the picture. Switch off and on after changing its options.")
		toggle(page, "Accessories", "BwFpsAccessories", "Hides everyone else's hats and hair.")
		toggle(page, "Clouds", "BwFpsClouds")
		toggle(page, "Render quality", "BwFpsQuality")
		toggle(page, "Shadows", "BwFpsShadows")
		toggle(page, "Lights", "BwFpsLights")
		toggle(page, "Post effects", "BwFpsPost")
		toggle(page, "Water", "BwFpsWater")
		toggle(page, "Terrain grass", "BwFpsGrass")
		toggle(page, "Reflections", "BwFpsReflections")
		toggle(page, "Particles", "BwFpsParticles")
		toggle(page, "Explosions", "BwFpsExplosions")
		toggle(page, "Cosmetics", "BwFpsCosmetics", "Hides everyone else's skins. Bodies and held items stay visible.")
		toggle(page, "Freeze animations", "BwFpsFreeze", "Stops everyone else animating, they slide around instead.")
		toggle(page, "Compatibility lighting", "BwFpsCompat", "Drops the map to the cheapest renderer Roblox has.")
		toggle(page, "Kill effects", "BwFpsKillEffects", "Stops other people's kill effects from playing.")
		toggle(page, "Visualizer", "BwFpsVisualizer", "Turns off the game's own visual effect helpers.")
		toggle(page, "Nametags", "BwFpsNametags", "Hides the game nametags.")
		heading(page, "HeadBlockESP", "left")
		toggle(page, "HeadBlockESP", "BwHeadBlock", "Marks where a low block overhead would stop you when bridging up.")
		UI.slider(page, "Range", "BwHeadBlockRange", 1, 10, 1, tostring)
		UI.slider(page, "Height", "BwHeadBlockHeight", 2, 8, 1, tostring)
		toggle(page, "Ceiling blocks", "BwHeadBlockCeiling")
		toggle(page, "Hitbox margin", "BwHeadBlockMargin")
		toggle(page, "Through walls", "BwHeadBlockWalls", "Draws the blocked cells and ceiling blocks through obstacles.")
		UI.slider(page, "Fill color", "BwHeadBlockHue", 0, 1, 0.01, percent)
		heading(page, "ItemESP", "right")
		toggle(page, "ItemESP", "BwItemEsp", "A tag on every dropped item.")
		toggle(page, "Name", "BwItemEspName")
		toggle(page, "Amount", "BwItemEspAmount")
		toggle(page, "Distance", "BwItemEspDistance")
		UI.slider(page, "Scale", "BwItemEspScale", 0.1, 1.5, 0.1, tostring)
		textField(page, "Allowed items", "BwItemEspAllowed", "Only these items are shown (empty = all), with commas.")
		toggle(page, "Icons", "BwItemEspIcons", "Shows the item icon.")
		UI.slider(page, "Text color", "BwItemEspTextHue", 0, 1, 0.01, percent)
		UI.slider(page, "Text color strength", "BwItemEspTextSat", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color", "BwItemEspDistanceHue", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color strength", "BwItemEspDistanceSat", 0, 1, 0.01, percent)
		toggle(page, "Text background", "BwItemEspBackground")
		UI.slider(page, "Transparency", "BwItemEspBackAlpha", 0, 1, 0.05, tostring)
		toggle(page, "Text shadow", "BwItemEspShadow", "A dark edge behind the text so it reads on bright floors.")
		toggle(page, "Traps", "BwItemEspTraps", "Also shows traps and landmines, which have no visual at all.")
		toggle(page, "Your traps", "BwItemEspOwnTraps", "Also shows the ones your own team placed.")
		textField(page, "Trap list", "BwItemEspTrapList", "Which traps, with commas.")
		toggle(page, "Pots", "BwItemEspPots", "Also shows desert pots.")
		toggle(page, "Beehives", "BwItemEspHives", "Also shows beehives with their owner.")
		toggle(page, "Boxes", "BwItemEspBoxes", "Draws a box around each entry.")
		UI.segmented(page, "Box style", "BwItemEspBoxStyle", { "Corners", "Full", "Rounded" })
		UI.slider(page, "Box color", "BwItemEspBoxHue", 0, 1, 0.01, percent)
		UI.slider(page, "Box color strength", "BwItemEspBoxSat", 0, 1, 0.01, percent)
		UI.slider(page, "Box thickness", "BwItemEspBoxThickness", 1, 4, 1, tostring)
		heading(page, "KitDisplay", "left")
		toggle(page, "KitDisplay", "BwKitDisplay", "Lets you see everyone's kit in the match draft (ranked).")
		toggle(page, "Show previous kits", "BwKitDisplayPrevious", "Shows the kits each player used in their last 8 games, newest first.")
		toggle(page, "Parties", "BwKitDisplayParties", "Tags players who are partied together (P1, P2...) using match party data, recent shared-team history, and Roblox friends.")
		heading(page, "KitESP", "right")
		toggle(page, "KitESP", "BwKitEsp")
		toggle(page, "Distance", "BwKitEspDistance", "Shows how far away each object is.")
		UI.slider(page, "Distance scale", "BwKitEspDistanceScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Distance colour: hue", "BwKitEspDistanceHue", 0, 1, 0.01, tostring)
		UI.slider(page, "Distance colour: strength", "BwKitEspDistanceSat", 0, 1, 0.01, tostring)
		toggle(page, "Text shadow", "BwKitEspShadow", "Draws a dark edge on the text so it reads on bright floors.")
		UI.slider(page, "Scale", "BwKitEspScale", 0.1, 1.5, 0.1, tostring)
		UI.slider(page, "Icon scale", "BwKitEspIconScale", 0.2, 2, 0.1, tostring)
		toggle(page, "Boxes", "BwKitEspBoxes", "Draws a box around each object.")
		UI.segmented(page, "Box style", "BwKitEspBoxStyle", { "Corners", "Full", "Rounded" })
		UI.slider(page, "Box colour: hue", "BwKitEspBoxHue", 0, 1, 0.01, tostring)
		UI.slider(page, "Box colour: strength", "BwKitEspBoxSat", 0, 1, 0.01, tostring)
		UI.slider(page, "Box thickness", "BwKitEspBoxThickness", 1, 4, 1, function(v)
			return v .. " px"
		end)
		toggle(page, "Gargoyle statues", "BwKitEspGargoyle", "Shows Gargoyle statues even when you are not playing Gargoyle.")
		toggle(page, "Taliyah eggs", "BwKitEspTaliyah", "Shows Taliyah eggs even when you are not playing Taliyah.")
		toggle(page, "Grove orbs", "BwKitEspGrove", "Shows Grove spirit orbs even when your kit has not synced yet.")
		heading(page, "Shaders", "left")
		toggle(page, "Shaders", "BwShaders", "A time-of-day and weather look for the whole map. Only you see it.")
		UI.segmented(page, "Time", "BwShadersTime", { "Day", "Midday", "Afternoon", "Evening", "Night" })
		choice(page, "Weather", "BwShadersWeather", { "Clear", "Cloudy", "Overcast", "Fog", "Rain", "Thunderstorm", "Superstorm", "Snow" })
		UI.segmented(page, "Quality", "BwShadersQuality", { "Low", "Balanced", "High", "Ultra" })
		heading(page, "StorageESP", "right")
		toggle(page, "StorageESP", "BwStorageEsp", "Shows what is inside chests.")
		toggle(page, "Background", "BwStorageEspBackground")
		UI.slider(page, "Background Color", "BwStorageEspHue", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color strength", "BwStorageEspSat", 0, 1, 0.01, percent)
		textField(page, "Item", "BwStorageEspItems", "Only chests holding these items are shown (empty = all), with commas.")
	end
	do
		local page = makePage("Utility", "Match helpers.", "Match")
		heading(page, "AntiSuffocate", "left")
		toggle(page, "AntiSuffocate", "BwAntiSuffocate", "Lifts you out when you are stuck inside blocks.")
		heading(page, "AutoGamble", "right")
		toggle(page, "AutoGamble", "BwAutoGamble", "In the lobby: opens the reward crates you already own, one by one. Never buys any.")
		heading(page, "AutoMatchDodge", "left")
		toggle(page, "AutoMatchDodge", "BwMatchDodge", "Holds you on the loading screen of your next match so you can leave before it counts.")
		UI.segmented(page, "Mode", "BwMatchDodgeMode", { "Auto", "Manual" })
		UI.button(page, "Load", function()
			if BW.matchDodgeLoad then
				BW.matchDodgeLoad()
			end
		end)
		UI.slider(page, "Load timeout", "BwMatchDodgeTimeout", 1, 90, 1, function(v)
			return v .. (v <= 1 and " sec" or " secs")
		end)
		toggle(page, "Skill check", "BwMatchDodgeSkill", "Dodges when more than one opponent looks better than you from their stats (not exact).")
		toggle(page, "Rank check", "BwMatchDodgeRank", "Only dodges in ranked queues, any other match just loads.")
		toggle(page, "Player check", "BwMatchDodgePlayers", "Dodges when your team has fewer players than an enemy team.")
		textField(page, "Players", "BwMatchDodgeList", "Names that count as your team for the player check, with commas.")
		heading(page, "AutoPearl", "right")
		toggle(page, "AutoPearl", "BwAutoPearl", "Throws a pearl back onto ground when you fall into the void.")
		toggle(page, "Pearl check", "BwAutoPearlCheck", "Not while one of your pearls is still flying.")
		toggle(page, "Limit to item", "BwAutoPearlHeld", "Only while you hold a pearl.")
		toggle(page, "Legit switch", "BwAutoPearlLegit", "Shows the switch to the pearl on your own screen too.")
		toggle(page, "Wait for landing", "BwAutoPearlWait", "Holds the pearl until it lands, then switches back.")
		UI.slider(page, "Throw delay from", "BwAutoPearlDelayLow", 0, 1, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Throw delay to", "BwAutoPearlDelayHigh", 0, 1, 0.01, function(v)
			return v .. " s"
		end)
		toggle(page, "Switch back", "BwAutoPearlBack")
		UI.slider(page, "Switch back delay from", "BwAutoPearlBackLow", 0, 2, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Switch back delay to", "BwAutoPearlBackHigh", 0, 2, 0.01, function(v)
			return v .. " s"
		end)
		heading(page, "AutoPearlAggro", "left")
		toggle(page, "AutoPearlAggro", "BwPearlAggro", "Throws your pearl where an enemy's pearl will land, the moment they throw it.")
		toggle(page, "Fast pearl", "BwPearlAggroFast", "Throws at double speed.")
		toggle(page, "Switch back", "BwPearlAggroBack")
		UI.slider(page, "Distance limit", "BwPearlAggroLimit", 10, 200, 5, studs)
		UI.slider(page, "Min health", "BwPearlAggroHealth", 0, 100, 1, tostring)
		UI.slider(page, "Cooldown", "BwPearlAggroCooldown", 0, 5, 0.1, function(v)
			return v .. " s"
		end)
		toggle(page, "Limit to item", "BwPearlAggroHeld")
		toggle(page, "Legit switch", "BwPearlAggroLegit", "Shows the switch to the pearl on your own screen too.")
		toggle(page, "Wait for landing", "BwPearlAggroWait", "Holds the pearl until it lands, then switches back.")
		toggle(page, "Pearl check", "BwPearlAggroCheck", "Won't throw another pearl while one of yours is still flying.")
		UI.slider(page, "Switch back delay from", "BwPearlAggroBackLow", 0, 2, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Switch back delay to", "BwPearlAggroBackHigh", 0, 2, 0.01, function(v)
			return v .. " s"
		end)
		heading(page, "AutoQueue", "right")
		toggle(page, "AutoQueue", "BwAutoQueue", "In the lobby: joins the queue for the chosen mode.")
		UI.slider(page, "Delay", "BwAutoQueueDelay", 0, 10, 0.5, function(v)
			return v .. " s"
		end)
		toggle(page, "Random", "BwAutoQueueRandom", "Chooses a random mode out of Solo, Doubles and Squads. Never ranked.")
		textField(page, "Mode", "BwAutoQueueMode", "The queue id (bedwars_to1 = solos, bedwars_to2 = doubles, bedwars_to4 = squads).")
		heading(page, "AutoShoot", "left")
		toggle(page, "AutoShoot", "BwAutoShoot", "Fires your bow or snowballs at the enemy in front of you while you swing your sword.")
		targetRows(page, "BwAutoShoot", nil)
		UI.slider(page, "FOV", "BwAutoShootFov", 1, 360, 1, function(v)
			return v .. " deg"
		end)
		textField(page, "Projectiles", "BwAutoShootProjectiles", "What it may shoot, with commas.")
		toggle(page, "Use Kit Items", "BwAutoShootKit", "Also shoots items that belong to a kit, like frost staffs, spellbooks and chakrams.")
		toggle(page, "Auto Frosty", "BwAutoShootFrosty", "Also shoots Sophia's frost staff, swapping it out of mist mode on its own.")
		UI.slider(page, "Fire rate from", "BwAutoShootRateLow", 0, 1, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Fire rate to", "BwAutoShootRateHigh", 0, 1, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Charge Delay from", "BwAutoShootChargeLow", 0, 2, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Charge Delay to", "BwAutoShootChargeHigh", 0, 2, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Switch delay from", "BwAutoShootSwitchLow", 0, 1, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Switch delay to", "BwAutoShootSwitchHigh", 0, 1, 0.01, function(v)
			return v .. " s"
		end)
		heading(page, "AutoVoidDrop", "right")
		toggle(page, "AutoVoidDrop", "BwVoidDrop", "Drops your iron, diamonds, emeralds and gold when you fall into the void.")
		toggle(page, "Owl check", "BwVoidDropOwl", "Keeps your items while an owl is carrying you.")
		toggle(page, "Reset", "BwVoidDropReset", "Resets your character right after the drop.")
		toggle(page, "Pearl check", "BwVoidDropPearl", "Keeps your items while you carry a telepearl.")
		heading(page, "CheatDetector", "left")
		toggle(page, "CheatDetector", "BwCheatDetector", "Tells you when another player looks like they are cheating.")
		UI.segmented(page, "Strictness", "BwCheatStrictness", { "Lenient", "Balanced", "Strict" })
		toggle(page, "Speed", "BwCheatSpeed")
		toggle(page, "Fly", "BwCheatFly")
		toggle(page, "AntiFall", "BwCheatAntiFall")
		toggle(page, "Device", "BwCheatDevice", "Flags players whose device is set to console.")
		heading(page, "Clutch", "right")
		toggle(page, "Clutch", "BwClutch", "Places a block under you when you fall into the void or from a deadly height.")
		toggle(page, "On lethal fall", "BwClutchLethal")
		toggle(page, "On more than x blocks", "BwClutchFar")
		UI.slider(page, "Blocks", "BwClutchBlocks", 1, 20, 1, tostring)
		toggle(page, "Limit blocks", "BwClutchLimit")
		UI.slider(page, "Max blocks", "BwClutchMax", 1, 16, 1, tostring)
		toggle(page, "Whitelist", "BwClutchHeld", "Only while you already hold a block.")
		UI.slider(page, "Fail delay", "BwClutchFail", 0, 1000, 10, function(v)
			return v .. " ms"
		end)
		toggle(page, "Silent aim", "BwClutchSilent", "Places blocks without moving your camera.")
		UI.slider(page, "Speed", "BwClutchSpeed", 1, 30, 1, function(v)
			return tostring(v)
		end, "How fast the camera turns to the block when Silent aim is off.")
		toggle(page, "Reset angle", "BwClutchReset", "Turns the camera back after the save.")
		UI.slider(page, "Reset angle delay", "BwClutchResetDelay", 0, 20, 1, function(v)
			return tostring(v)
		end, "In ticks (1/20 s).")
		toggle(page, "Return to last slot", "BwClutchReturn", "Switches back to what you were holding.")
		UI.slider(page, "Return delay", "BwClutchReturnDelay", 0, 20, 1, function(v)
			return tostring(v)
		end, "In ticks (1/20 s).")
		UI.slider(page, "Clutch move delay", "BwClutchMove", 0, 10, 1, function(v)
			return tostring(v)
		end, "Holds your sideways speed down after landing a save so you don't slide off. In ticks.")
		toggle(page, "Allow staircase up", "BwClutchStairs", "Holding jump after a save puts blocks under you so you can climb back.")
		toggle(page, "Show block count", "BwClutchCount", "Shows your remaining blocks below the crosshair.")
		heading(page, "DeviceSpoofer", "left")
		toggle(page, "DeviceSpoofer", "BwDeviceSpoofer", "Shows you to the server as playing on another device.")
		UI.segmented(page, "Device", "BwDeviceSpooferDevice", { "Mobile", "PC", "Gamepad" })
		heading(page, "FakeLag", "right")
		toggle(page, "FakeLag", "BwFakeLag", "Holds your movement back from the server in bursts.")
		UI.slider(page, "Latency from", "BwFakeLagLow", 0, 500, 10, function(v)
			return v .. " ms"
		end)
		UI.slider(page, "Latency to", "BwFakeLagHigh", 0, 500, 10, function(v)
			return v .. " ms"
		end)
		toggle(page, "Show your desync position", "BwFakeLagGhost")
		UI.segmented(page, "Mode", "BwFakeLagMode", { "Dynamic" })
		toggle(page, "Show bar", "BwFakeLagBar", "A bar that runs down while your movement is being held back.")
		UI.slider(page, "Visual Color", "BwFakeLagHue", 0, 1, 0.01, percent)
		heading(page, "InfiniteKrystal", "left")
		toggle(page, "InfiniteKrystal", "BwKrystal", "Keeps Krystal's skating momentum maxed out.")
		toggle(page, "Kit check", "BwKrystalKit", "Only while you play Krystal.")
		heading(page, "KitExtender", "right")
		toggle(page, "KitExtender", "BwKitExtender")
		toggle(page, "Jade Hammer", "BwKitExtenderJade", "Extends how high the Jade Hammer jump launches you.")
		UI.slider(page, "Jade Hammer multiplier", "BwKitExtenderJadeX", 1, 5, 0.1, function(v)
			return v .. "x"
		end)
		toggle(page, "Void Regent Dash", "BwKitExtenderRegent", "Extends how far the Void Regent axe dash launches you.")
		UI.slider(page, "Void Regent Dash multiplier", "BwKitExtenderRegentX", 1, 5, 0.1, function(v)
			return v .. "x"
		end)
		toggle(page, "Yamini Pounce", "BwKitExtenderPounce", "Extends how far the Yamini pounce launches you.")
		UI.slider(page, "Yamini Pounce multiplier", "BwKitExtenderPounceX", 1, 5, 0.1, function(v)
			return v .. "x"
		end)
		toggle(page, "Yamini Wall Kick", "BwKitExtenderWallKick", "Extends how high dropping off a climbed wall throws you.")
		UI.slider(page, "Yamini Wall Kick multiplier", "BwKitExtenderWallKickX", 1, 5, 0.1, function(v)
			return v .. "x"
		end)
		toggle(page, "Yuzi Dash", "BwKitExtenderYuzi", "Extends how far the Yuzi dash launches you.")
		UI.slider(page, "Yuzi Dash multiplier", "BwKitExtenderYuziX", 1, 5, 0.1, function(v)
			return v .. "x"
		end)
		toggle(page, "Xurot Wing Flap", "BwKitExtenderXurot", "Extends how high each wing flap throws you.")
		UI.slider(page, "Xurot Wing Flap multiplier", "BwKitExtenderXurotX", 1, 5, 0.1, function(v)
			return v .. "x"
		end)
		toggle(page, "Kaida summon range", "BwKitExtenderSummon", "Lifts the cap on how far away the summon circle can land.")
		UI.slider(page, "Summon range", "BwKitExtenderSummonRange", 45, 120, 1, studs)
		toggle(page, "Kit check", "BwKitExtenderCheck", "Only extends an ability while you have the kit it belongs to.")
		heading(page, "MatchHistoryViewer", "left")
		toggle(page, "MatchHistoryViewer", "BwMatchHistory", "Opens the game's match history window.")
		heading(page, "NickHider", "right")
		toggle(page, "NickHider", "BwNickHider", "Replaces your name on your own screen (name in the settings file, default hidden).")
		toggle(page, "Hide others", "BwNickHiderOthers")
		toggle(page, "Hide chat tags", "BwNickHiderTags")
		toggle(page, "Hide level", "BwNickHiderLevel")
		textField(page, "Name", "BwNickHiderName", "What your name is replaced with.")
		heading(page, "PickUpRange", "left")
		toggle(page, "PickUpRange", "BwPickUp", "Picks up items from a farther distance.")
		UI.slider(page, "Range", "BwPickUpRange", 1, 10, 1, studs)
		toggle(page, "Feet check", "BwPickUpFeet")
		heading(page, "Scaffold", "right")
		toggle(page, "Scaffold", "BwScaffold")
		UI.slider(page, "Expand", "BwScaffoldExpand", 1, 6, 1, tostring)
		toggle(page, "Tower", "BwScaffoldTower", "Goes up while you hold jump.")
		toggle(page, "Downwards", "BwScaffoldDown", "Hold Left Shift to build one layer lower.")
		toggle(page, "Diagonal", "BwScaffoldDiagonal")
		toggle(page, "Limit to items", "BwScaffoldItems", "Only while a block is in your hand.")
		toggle(page, "Require mouse down", "BwScaffoldMouse")
		toggle(page, "Visual", "BwScaffoldVisual", "Outlines the cell the next block goes into.")
		UI.slider(page, "Outline Color", "BwScaffoldHue", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color strength", "BwScaffoldSat", 0, 1, 0.01, percent)
		toggle(page, "Block Count", "BwScaffoldCount", "Shows how many blocks you have left.")
		textField(page, "HUD Position", "BwScaffoldHud", "Offset from the middle of the screen: x,y")
		local placed = UI.kv(page, "Blocks placed")
		live(function()
			placed.Text = tostring(BW.state.blocksPlaced or 0)
		end)
		heading(page, "SetEmote", "left")
		toggle(page, "SetEmote", "BwSetEmote", "Plays an emote on your character (name in the settings file, default nightmare).")
		textField(page, "Emote", "BwSetEmoteName", "The emote that is set (its id, for example nightmare).")
		heading(page, "StaffDetector", "right")
		toggle(page, "StaffDetector", "BwStaffDetector", "Tells you when someone who looks like staff is in your match.")
		toggle(page, "Users", "BwStaffUsers", "Checks a short list of known staff accounts.")
		toggle(page, "Group", "BwStaffGroup", "Checks the rank in the game's group.")
		toggle(page, "Clan", "BwStaffClan", "Checks staff clan tags.")
		toggle(page, "Chat", "BwStaffChat", "Checks staff chat tags.")
		UI.segmented(page, "Mode", "BwStaffMode", { "Notify", "Uninject" })
		toggle(page, "Viewer", "BwStaffViewer", "Lists spectators and their roles.")
		heading(page, "StunDisabler", "left")
		toggle(page, "StunDisabler", "BwStunDisabler", "Stops lassos, debuffs and traps from taking control of you. Switch off and on after changing its options.")
		toggle(page, "Anti lasso", "BwStunLasso")
		UI.slider(page, "Chance", "BwStunLassoChance", 0, 100, 1, percent)
		toggle(page, "Only when targeting", "BwStunLassoTargeting")
		toggle(page, "Anti effect", "BwStunEffects")
		toggle(page, "Dizzy", "BwStunDizzy")
		toggle(page, "Werewolf fear", "BwStunFear")
		toggle(page, "Vignettes", "BwStunVignettes")
		toggle(page, "Trap disabler", "BwStunTraps")
		toggle(page, "Landmines", "BwStunLandmines")
		toggle(page, "Teleport blocks", "BwStunTeleport")
		toggle(page, "Void portals", "BwStunPortals")
	end
	do
		local page = makePage("World", "Blocks, beds, chests and prompts.", "Match")
		heading(page, "Anti-AFK", "left")
		toggle(page, "Anti-AFK", "BwAntiAfk", "Lets you stay in the game without getting kicked for idling.")
		heading(page, "AutoTool", "right")
		toggle(page, "AutoTool", "BwAutoTool", "Holds the right tool for the block you break.")
		UI.segmented(page, "Mode", "BwAutoToolMode", { "Look", "Break" })
		toggle(page, "Switch back", "BwAutoToolBack", "Look mode: puts back what you held once you look away.")
		heading(page, "BedAssist", "left")
		toggle(page, "BedAssist", "BwBedAssist", "Aims at what has to be broken to reach an enemy bed, and mines it.")
		UI.segmented(page, "Mode", "BwBedAssistMode", { "Camera", "Silent" })
		UI.slider(page, "Aim speed", "BwBedAssistSpeed", 1, 20, 1, tostring)
		UI.slider(page, "Range", "BwBedAssistRange", 1, 30, 1, studs)
		UI.slider(page, "View angle", "BwBedAssistAngle", 5, 180, 5, function(v)
			return v .. " deg"
		end)
		toggle(page, "Auto mine", "BwBedAssistMine")
		toggle(page, "Mine bed", "BwBedAssistBed")
		toggle(page, "Limit to tools", "BwBedAssistTools", "Only while you hold something that breaks blocks.")
		toggle(page, "Path visual", "BwBedAssistPath", "Outlines the block being broken.")
		toggle(page, "Show aim direction", "BwBedAssistShowAim", "Draws an arrow at your feet pointing where Silent mode is aiming.")
		UI.slider(page, "Aim direction color", "BwBedAssistAimHue", 0, 1, 0.01, percent)
		heading(page, "BedProtector", "right")
		toggle(page, "BedProtector", "BwBedProtector", "Builds layers of your blocks around your own bed.")
		UI.segmented(page, "Trigger", "BwBedProtectorTrigger", { "Toggle", "On Key" })
		UI.slider(page, "Place Range", "BwBedProtectorRange", 1, 60, 1, studs)
		UI.slider(page, "Layers", "BwBedProtectorLayers", 1, 6, 1, tostring)
		toggle(page, "Wool only", "BwBedProtectorWool")
		toggle(page, "Prefer strongest", "BwBedProtectorStrongest", "Uses your strongest block on every layer.")
		textField(page, "Blacklist", "BwBedProtectorBlacklist", "Blocks never used for the cover, with commas.")
		UI.segmented(page, "Mode", "BwBedProtectorMode", { "Build", "Patch" })
		hint(page, "Build places layers of your blocks around the bed. Patch puts back the blocks an enemy broke out of your defense.")
		toggle(page, "Auto Switch", "BwBedProtectorSwitch", "Shows the block in your hand while it places.")
		toggle(page, "Auto Layer", "BwBedProtectorAutoLayer", "Counts the layers already around your bed and keeps that many filled.")
		textField(page, "Whitelist", "BwBedProtectorWhitelist", "Patch mode: only these block types are put back, with commas.")
		UI.slider(page, "Defense Radius", "BwBedProtectorRadius", 3, 30, 1, studs, "How far out from the bed still counts as your defense.")
		heading(page, "Block-In", "left")
		toggle(page, "Block-In", "BwBlockIn", "Builds walls, a floor and a roof around you.")
		UI.segmented(page, "Mode", "BwBlockInMode", { "On bind", "When near" })
		toggle(page, "Bed checker", "BwBlockInBedCheck", "Only near an enemy bed.")
		toggle(page, "Auto Patch", "BwBlockInPatch", "Stays on and refills broken walls.")
		UI.segmented(page, "Placement mode", "BwBlockInPlacement", { "Legit", "Blatant" })
		toggle(page, "Center", "BwBlockInCenter", "Blatant: holds you in the middle of your block while it builds.")
		UI.segmented(page, "Block priority", "BwBlockInPriority", { "Lowest cost", "Hardest" })
		toggle(page, "Wool only", "BwBlockInWool")
		toggle(page, "Switch", "BwBlockInSwitch", "Shows the block in your hand while it builds.")
		toggle(page, "Return to last slot", "BwBlockInReturn", "Goes back to what you were holding.")
		textField(page, "Blacklist", "BwBlockInBlacklist", "Blocks never used, with commas.")
		heading(page, "ChestSteal", "right")
		toggle(page, "ChestSteal", "BwChestSteal", "Grabs items from chests near you.")
		UI.slider(page, "Range", "BwChestStealRange", 0, 18, 1, studs)
		toggle(page, "Team check", "BwChestStealTeam", "Leaves your own team's chest alone.")
		toggle(page, "Only SkyWars", "BwChestStealSkywars")
		toggle(page, "Show", "BwChestStealShow", "Draws a box around the chest being looted.")
		UI.slider(page, "Fill Color", "BwChestStealFillHue", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color strength", "BwChestStealFillSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color", "BwChestStealOutlineHue", 0, 1, 0.01, percent)
		toggle(page, "Animate", "BwChestStealAnimate", "Glides the box onto the next chest instead of snapping to it.")
		UI.slider(page, "Animation time", "BwChestStealAnimTime", 0.01, 0.5, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		toggle(page, "GUI Check", "BwChestStealGui", "Only while you have a chest open yourself.")
		toggle(page, "Legit mode", "BwChestStealLegit", "Takes one item at a time, a fifth of a second apart.")
		heading(page, "CrosshairPlace", "left")
		toggle(page, "CrosshairPlace", "BwCrosshairPlace", "Phones: the Auto Bridge button places where your crosshair aims.")
		toggle(page, "Crosshair preview", "BwCrosshairPlacePreview")
		toggle(page, "Auto bridge fallback", "BwCrosshairPlaceFallback")
		heading(page, "FastProxPrompt", "right")
		toggle(page, "FastProxPrompt", "BwFastPrompt", "Shortens how long you have to hold proximity prompts.")
		UI.segmented(page, "Mode", "BwFastPromptMode", { "Signal", "Property" })
		UI.slider(page, "Modifier", "BwFastPromptModifier", 0, 100, 1, percent)
		heading(page, "Freecam", "left")
		toggle(page, "Freecam", "BwFreecam", "Flies your camera around without moving you. WASD, E / Q up and down, Shift slow.")
		UI.slider(page, "Speed", "BwFreecamSpeed", 1, 150, 1, studs)
		heading(page, "KitSpy", "right")
		toggle(page, "KitSpy", "BwKitSpy", "Tells you when enemies dig something up, pick up a bee or catch a fish.")
		toggle(page, "Metal Detector", "BwKitSpyDetector")
		toggle(page, "Beekeeper", "BwKitSpyBees")
		toggle(page, "Fisherman", "BwKitSpyFisher")
		heading(page, "Nuker", "left")
		toggle(page, "Nuker", "BwNuker", "Breaks blocks around you by itself.")
		toggle(page, "Beds", "BwNukerBeds")
		toggle(page, "Tesla traps", "BwNukerTesla")
		toggle(page, "Beehives", "BwNukerBeehive")
		toggle(page, "Iron ore", "BwNukerOre")
		UI.slider(page, "Range", "BwNukerRange", 1, 30, 1, studs)
		UI.slider(page, "Break delay", "BwNukerDelay", 0, 0.3, 0.01, function(v)
			return v .. " s"
		end, "Wait after each hit before the next one.")
		textField(page, "Custom blocks", "BwNukerBlocks", "Extra blocks to break by name, like wool_white.")
		toggle(page, "Closest to crosshair", "BwNukerCrosshair")
		toggle(page, "Own blocks", "BwNukerOwn", "Also breaks blocks you placed yourself.")
		toggle(page, "Legit mode", "BwNukerLegit", "Breaks what covers a bed before the bed, and only what you look at.")
		UI.slider(page, "View angle", "BwNukerAngle", 5, 180, 5, function(v)
			return v .. " deg"
		end)
		toggle(page, "Limit to tools", "BwNukerTools", "Only breaks while you hold a tool.")
		UI.slider(page, "Update rate", "BwNukerRate", 1, 120, 1, function(v)
			return tostring(v)
		end, "How many times a second Nuker looks for blocks.")
		UI.segmented(page, "Sort by", "BwNukerSort", { "Health", "Distance" })
		toggle(page, "Player check", "BwNukerPlayerCheck", "Skips a block while a player stands between you and it.")
		toggle(page, "Legit switch", "BwNukerLegitSwitch", "Shows the switch to the right tool on your own screen too.")
		UI.slider(page, "Switch delay from", "BwNukerSwitchLow", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end, "Random wait before swapping to the tool a block needs.")
		UI.slider(page, "Switch delay to", "BwNukerSwitchHigh", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		toggle(page, "Healthbar & effects", "BwNukerEffects", "Shows the block's health and the hit and break effects.")
		toggle(page, "Custom healthbar", "BwNukerCustomBar", "Potent's own bar instead of the game's.")
		toggle(page, "Target box", "BwNukerBox", "Red box on the block being broken, blue on the bed behind it.")
		UI.segmented(page, "Animation", "BwNukerAnimation", { "No Animation", "Minimal", "Full" })
		heading(page, "PhaseMine", "right")
		toggle(page, "PhaseMine", "BwPhaseMine", "Allows you to mine through opponents.")
		heading(page, "PhasePlace", "left")
		toggle(page, "PhasePlace", "BwPhasePlace", "Allows you to place blocks through opponents.")
		heading(page, "PromptExtender", "right")
		toggle(page, "PromptExtender", "BwPromptReach", "Lets you use proximity prompts from further away.")
		UI.slider(page, "Extra activation range", "BwPromptReachExtra", 0, 10, 0.5, studs)
	end
	do
		local page = makePage("Inventory", "Buying, eating, armour and chests.", "Match")
		heading(page, "ArmorSwitch", "left")
		toggle(page, "ArmorSwitch", "BwArmorSwitch", "Puts armour on / takes it off, for baiting.")
		UI.segmented(page, "Mode", "BwArmorSwitchMode", { "Toggle", "On Key" })
		UI.slider(page, "Range", "BwArmorSwitchRange", 1, 30, 1, studs)
		targetRows(page, "BwArmorSwitch", nil)
		heading(page, "AutoBank", "right")
		toggle(page, "AutoBank", "BwAutoBank", "Stores emeralds, diamonds and iron in your personal chest and pays shop prices from it.")
		UI.slider(page, "Range", "BwAutoBankRange", 1, 20, 1, studs)
		toggle(page, "Display resources", "BwAutoBankDisplay", "Shows what is in your personal chest above the hotbar.")
		toggle(page, "Withdraw at shop", "BwAutoBankWithdraw", "Takes the banked items out again near a shop.")
		textField(page, "Whitelist", "BwAutoBankItems", "What goes into the bank, with commas.")
		heading(page, "AutoBuy", "left")
		toggle(page, "AutoBuy", "BwAutoBuy", "Buys for you when you stand near the shop.")
		toggle(page, "Buy Sword", "BwAutoBuySword")
		toggle(page, "Buy Armor", "BwAutoBuyArmor")
		toggle(page, "Buy Axe", "BwAutoBuyAxe")
		toggle(page, "Buy Pickaxe", "BwAutoBuyPickaxe")
		toggle(page, "Buy Upgrades", "BwAutoBuyUpgrades", "Team upgrades (Protection and Damage) at the upgrade shopkeeper.")
		toggle(page, "Only Bedwars", "BwAutoBuyOnlyBedwars")
		toggle(page, "GUI check", "BwAutoBuyGui", "On: only buys while the shop menu is open. Off: pauses while it is open.")
		toggle(page, "Smart check", "BwAutoBuySmart", "Buys iron armour before an iron axe.")
		textField(page, "Upgrades to buy", "BwAutoBuyUpgradeList", "Upgrade names, with commas (ARMOR, DAMAGE, ...).")
		textField(page, "Item", "BwAutoBuyItems", "Extra items to buy, with commas.")
		heading(page, "AutoChestSplit", "right")
		toggle(page, "AutoChestSplit", "BwChestSplit", "Stores the chosen items in your personal chest when you stand near one.")
		UI.slider(page, "Range", "BwChestSplitRange", 1, 18, 1, studs)
		UI.slider(page, "Minimum", "BwChestSplitMinimum", 1, 64, 1, tostring, "Leaves the stack alone until you have at least this many.")
		toggle(page, "Enemy base only", "BwChestSplitEnemy")
		UI.slider(page, "Delay", "BwChestSplitDelay", 0, 5, 0.1, function(v)
			return v .. " s"
		end)
		textField(page, "Items", "BwChestSplitItems", "What is stored in your personal chest, with commas.")
		heading(page, "AutoConsume", "left")
		toggle(page, "AutoConsume", "BwAutoConsume", "Eats and drinks for you when health or shield is low.")
		UI.slider(page, "Health Percent", "BwAutoConsumeHealth", 1, 99, 1, percent)
		toggle(page, "Speed", "BwAutoConsumeSpeed")
		toggle(page, "Apple", "BwAutoConsumeApple")
		toggle(page, "Shield", "BwAutoConsumeShield")
		toggle(page, "Mushrooms", "BwAutoConsumeMushrooms", "Picks the mushrooms near you.")
		UI.slider(page, "Range", "BwAutoConsumeMushroomRange", 1, 12, 1, studs)
		toggle(page, "Speed mushrooms", "BwAutoConsumeMushroomSpeed")
		toggle(page, "Heal mushrooms", "BwAutoConsumeMushroomHeal")
		toggle(page, "Shield mushrooms", "BwAutoConsumeMushroomShield")
		toggle(page, "Dizzy", "BwAutoConsumeMushroomDizzy", "Also picks the dizzy mushroom.")
		UI.slider(page, "Delay", "BwAutoConsumeMushroomDelay", 0.05, 1, 0.05, function(v)
			return v .. " s"
		end)
		heading(page, "AutoFish", "right")
		toggle(page, "AutoFish", "BwAutoFish", "With a fishing rod in hand: casts, wins the bar game and tells you the loot.")
		toggle(page, "Auto cast", "BwAutoFishCast", "Finds water (or open air) within 17 studs and casts there, wherever you look.")
		toggle(page, "Auto Minigame", "BwAutoFishMinigame", "Wins the bar game by itself after the wait below. Keep the wait at 3 s or more: faster wins are usually not paid out.")
		UI.slider(page, "Complete delay from", "BwAutoFishDelayLow", 0, 25, 0.1, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Complete delay to", "BwAutoFishDelayHigh", 0, 25, 0.1, function(v)
			return v .. " s"
		end)
		toggle(page, "Show loot drops", "BwAutoFishShow", "Says what the next fish gives.")
		UI.segmented(page, "Minigame mode", "BwAutoFishMode", { "Instant", "Legit" })
		hint(page, "Instant wins after the Complete delay. Legit plays the bar out itself.")
		UI.slider(page, "Reaction from", "BwAutoFishReactLow", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end, "Legit: how long it takes to notice the fish moved away.")
		UI.slider(page, "Reaction to", "BwAutoFishReactHigh", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		UI.slider(page, "Clicks from", "BwAutoFishClicksLow", 3, 20, 1, tostring, "Legit: how fast it taps to hold the bar on the fish.")
		UI.slider(page, "Clicks to", "BwAutoFishClicksHigh", 3, 20, 1, tostring)
		toggle(page, "GUI Check", "BwAutoFishGui", "Waits while a game menu like the shop or your inventory is open.")
		textField(page, "Blacklisted loot", "BwAutoFishBlacklist", "A catch whose loot is all on this list is dropped by jumping. Names with commas.")
		heading(page, "AutoHotbar", "left")
		toggle(page, "AutoHotbar", "BwAutoHotbar", "Arranges your hotbar from the layout in the settings file.")
		UI.segmented(page, "Activation", "BwAutoHotbarMode", { "Toggle", "On Key" })
		toggle(page, "Clear Hotbar", "BwAutoHotbarClear", "Moves everything that is not in your layout off the hotbar.")
		textField(page, "Layout", "BwAutoHotbarLayout", "Slot order: item names with commas, first = slot 1.")
		heading(page, "AutoSteal", "right")
		toggle(page, "AutoSteal", "BwAutoSteal", "Takes the loot out of enemy team crates and puts it in your personal chest.")
		UI.slider(page, "Range", "BwAutoStealRange", 1, 18, 1, studs)
		toggle(page, "GUI check", "BwAutoStealGui", "Only steals while a chest menu is open.")
		UI.slider(page, "Delay", "BwAutoStealDelay", 0, 2, 0.05, function(v)
			return v .. " s"
		end)
		heading(page, "FastConsume", "left")
		toggle(page, "FastConsume", "BwFastConsume", "Eat and drink faster.")
		UI.slider(page, "Multiplier", "BwFastConsumeTicks", 0, 100, 1, function(v)
			return math.floor(v / 40 * 100) .. "% of normal"
		end)
	end
	local kitsPage
	do
		local page = makePage("Kits", "Kit helpers. Each one needs that kit (a few work with just its item).", "Match")
		kitsPage = page
		heading(page, "AutoAbaddon", "left")
		toggle(page, "Abaddon", "BwKitAbaddon", "Places scarab hives until enough of yours stand nearby.")
		UI.slider(page, "Hives", "BwKitAbaddonHives", 1, 10, 1, tostring)
		UI.slider(page, "Range", "BwKitAbaddonRange", 5, 100, 1, studs)
		UI.slider(page, "Delay", "BwKitAbaddonDelay", 0.1, 5, 0.1, tostring)
		heading(page, "AutoAdetunde", "right")
		toggle(page, "Adetunde", "BwKitAdetunde", "Spends frost crystals on the hammer upgrades ticked below.")
		toggle(page, "Buy shield", "BwKitAdetundeShield")
		toggle(page, "Buy speed", "BwKitAdetundeSpeed")
		toggle(page, "Buy strength", "BwKitAdetundeStrength")
		UI.segmented(page, "Last upgrade", "BwKitAdetundeLast", { "None", "Shield", "Speed", "Strength" })
		toggle(page, "GUI Check", "BwKitAdetundeGui", "Only upgrades when the frosty hammer menu is open.")
		heading(page, "AutoAgni", "left")
		toggle(page, "Agni", "BwKitAgni", "Rocket-boosts out of the void or away when low.")
		toggle(page, "Void save", "BwKitAgniVoid")
		toggle(page, "Escape", "BwKitAgniEscape")
		UI.slider(page, "Health", "BwKitAgniHealth", 1, 100, 1, percent)
		UI.slider(page, "Range", "BwKitAgniRange", 1, 60, 1, studs)
		heading(page, "AutoArachne", "right")
		toggle(page, "Arachne", "BwKitArachne", "Summons spiders when enough enemies are in range.")
		UI.slider(page, "Range", "BwKitArachneRange", 1, 60, 1, studs)
		UI.slider(page, "Enemy count", "BwKitArachneCount", 1, 8, 1, tostring)
		targetRows(page, "BwKitArachne", "Arachne")
		heading(page, "AutoBeekeeper", "left")
		toggle(page, "Beekeeper", "BwKitBeekeeper", "Catches bees near you and fills your hives.")
		toggle(page, "Collect bees", "BwKitBeeCollect")
		UI.slider(page, "Collect range", "BwKitBeeRange", 1, 22, 1, studs)
		UI.slider(page, "Collect delay", "BwKitBeeDelay", 0, 2, 0.05, function(v)
			return string.format("%.2f s", v)
		end)
		toggle(page, "Auto switch", "BwKitBeeSwitch", "Puts the bee net in your hand before catching; the server ignores the catch without it.")
		toggle(page, "Limit to item", "BwKitBeeHeld", "Only collects when you hold the bee net.")
		toggle(page, "Deposit bees", "BwKitBeeDeposit", "Puts the bees you carry into your own beehives.")
		UI.slider(page, "Deposit range", "BwKitBeeDepositRange", 1, 14, 1, studs)
		UI.slider(page, "Deposit delay", "BwKitBeeDepositDelay", 0, 2, 0.05, function(v)
			return string.format("%.2f s", v)
		end)
		heading(page, "AutoBountyHunter", "right")
		toggle(page, "Bounty Hunter", "BwKitBounty", "Keeps the tracker running; can reroll a far or dead bounty.")
		toggle(page, "Auto track", "BwKitBountyTrack")
		UI.slider(page, "Delay", "BwKitBountyDelay", 0, 5, 0.1, tostring)
		toggle(page, "Auto reroll", "BwKitBountyReroll", "Rerolls when your target is dead, gone or further than the range below.")
		UI.slider(page, "Reroll range", "BwKitBountyRange", 10, 500, 1, studs)
		heading(page, "AutoBuilder", "left")
		toggle(page, "Builder", "BwKitBuilder", "Fortifies placed blocks with the hammer.")
		toggle(page, "Bed Check", "BwKitBuilderBed", "Only blocks close to your bed.")
		toggle(page, "Animation", "BwKitBuilderAnimation")
		toggle(page, "Limit to items", "BwKitBuilderHeld", "Only while holding the hammer.")
		textField(page, "Blacklist", "BwKitBuilderBlacklist", "Blocks to leave alone, comma separated.")
		heading(page, "AutoCaitlyn", "right")
		toggle(page, "Caitlyn", "BwKitCaitlyn", "Takes the contract on the player you are fighting.")
		UI.segmented(page, "Contract mode", "BwKitCaitlynMode", { "On Hit", "On Low" })
		UI.slider(page, "Minimum Health", "BwKitCaitlynHealth", 1, 100, 1, tostring, "How low their health has to be before you contract them.")
		UI.segmented(page, "Target Mode", "BwKitCaitlynSort", { "Distance", "Health" })
		UI.slider(page, "Range", "BwKitCaitlynRange", 1, 50, 1, studs)
		toggle(page, "Target Priorities", "BwKitCaitlynPriority", "Takes the contract with the best reward and easiest kill in range right away.")
		toggle(page, "Drop Contract", "BwKitCaitlynDrop", "Drops a contract after 60 s when the target is dead or out of range.")
		heading(page, "AutoCard", "left")
		toggle(page, "Card", "BwKitCard", "Throws cards at anyone in range.")
		UI.slider(page, "Range", "BwKitCardRange", 1, 100, 1, studs)
		UI.slider(page, "Delay", "BwKitCardDelay", 0.1, 3, 0.1, tostring)
		targetRows(page, "BwKitCard", "Card")
		heading(page, "AutoCobalt", "right")
		toggle(page, "Cobalt", "BwKitCobalt", "Eats batteries within 10 studs.")
		heading(page, "AutoCogsworth", "left")
		toggle(page, "Cogsworth", "BwKitCogsworth", "Empties gather bots from far away and overclocks near enemies.")
		toggle(page, "Collect bots", "BwKitCogsworthCollect")
		toggle(page, "Steal enemy bots", "BwKitCogsworthSteal", "Also empties gather bots that somebody else placed.")
		UI.slider(page, "Range", "BwKitCogsworthRange", 5, 500, 1, studs)
		UI.slider(page, "Delay", "BwKitCogsworthDelay", 0.1, 3, 0.01, tostring)
		toggle(page, "Overclock", "BwKitCogsworthClock")
		UI.slider(page, "Overclock range", "BwKitCogsworthClockRange", 1, 60, 1, studs)
		targetRows(page, "BwKitCogsworth", "Cogsworth")
		heading(page, "AutoConqueror", "right")
		toggle(page, "Conqueror", "BwKitConqueror", "Puts your banner down by itself.")
		UI.segmented(page, "Banner", "BwKitConquerorBanner", { "Fire", "Defense", "Heal" })
		UI.segmented(page, "Place on", "BwKitConquerorWhen", { "On attack", "On near" })
		UI.slider(page, "Range", "BwKitConquerorRange", 5, 100, 1, studs, "How close an enemy has to be for On near.")
		UI.slider(page, "Cooldown", "BwKitConquerorCooldown", 1, 60, 1, function(v)
			return string.format("%.2f s", v)
		end, "Time before it puts another one down; a banner lasts 30 seconds.")
		toggle(page, "Legit switch", "BwKitConquerorLegit", "Holds the banner through the hotbar and puts your item back after.")
		UI.slider(page, "Switch delay", "BwKitConquerorSwitch", 0, 1, 0.01, function(v)
		targetRows(page, "BwKitConqueror", nil)
			return string.format("%.2f s", v)
		end)
		heading(page, "AutoCrocowolf", "left")
		toggle(page, "Crocowolf", "BwKitCrocowolf", "Transforms when enough enemies are in range.")
		UI.slider(page, "Range", "BwKitCrocowolfRange", 1, 60, 1, studs)
		UI.slider(page, "Enemy count", "BwKitCrocowolfCount", 1, 8, 1, tostring)
		toggle(page, "Crocowolf: also NPCs", "BwKitCrocowolfNpcs")
		heading(page, "AutoCyber", "right")
		toggle(page, "Cyber", "BwKitCyber", "Flies your drone to the listed items, grabs them and brings them back.")
		UI.segmented(page, "Drop mode", "BwKitCyberMode", { "Player", "Generator" })
		textField(page, "Whitelist", "BwKitCyberList", "Comma separated item names.")
		toggle(page, "Visualize", "BwKitCyberShow", "Highlights the item the drone is going for.")
		toggle(page, "Steal split", "BwKitCyberSplit", "Leaves what lies at your own generator alone and takes other teams'.")
		toggle(page, "Target check", "BwKitCyberTargets", "Skips items that have an enemy close by.")
		toggle(page, "Limit to item", "BwKitCyberHeld", "Only runs when you are holding the drone.")
		heading(page, "AutoDavey", "left")
		toggle(page, "AutoDavey", "BwAutoDavey", "When a cannon launches you it is broken as you leave, so you can pick the next jump.")
		toggle(page, "Break on impact", "BwAutoDaveyBreak", "Breaks the cannon when it launches you.")
		toggle(page, "Jump on impact", "BwAutoDaveyJump", "Jumps right after the cannon launches you.")
		toggle(page, "Legit switch", "BwAutoDaveyLegit", "Switches to the pickaxe on your hotbar like a player would, instead of silently.")
		toggle(page, "Limit to items", "BwAutoDaveyItems", "Only breaks while you hold a tool.")
		heading(page, "AutoDragonSword", "right")
		toggle(page, "Dragon Sword", "BwKitDragonSword", "Uses the ultimate when enough enemies are in range.")
		UI.slider(page, "Range", "BwKitDragonSwordRange", 1, 60, 1, studs)
		UI.slider(page, "Enemy count", "BwKitDragonSwordCount", 1, 8, 1, tostring)
		toggle(page, "Dragon Sword: also NPCs", "BwKitDragonSwordNpcs")
		heading(page, "AutoDrill", "left")
		toggle(page, "Drill", "BwKitDrill", "Empties your drills and makes them shoot at enemies near them.")
		toggle(page, "Auto collect", "BwKitDrillCollect")
		toggle(page, "Notify on collect", "BwKitDrillNotify")
		toggle(page, "Auto attack", "BwKitDrillAttack")
		UI.slider(page, "Range", "BwKitDrillRange", 1, 10, 1, studs)
		toggle(page, "Legit Range", "BwKitDrillLegit", "Uses the normal drill range instead of the slider.")
		UI.slider(page, "Attack delay", "BwKitDrillAttackDelay", 0.1, 1, 0.01, tostring)
		UI.slider(page, "Collect delay", "BwKitDrillCollectDelay", 0.1, 3, 0.1, tostring)
		UI.segmented(page, "Sort", "BwKitDrillSort", { "Distance", "Health" })
		targetRows(page, "BwKitDrill", "Drill")
		heading(page, "AutoElder", "right")
		toggle(page, "Elder", "BwKitElder", "Collects tree orbs near you.")
		toggle(page, "Streamer mode", "BwKitElderStreamer", "Holds the orb prompt for you instead.")
		toggle(page, "Animation", "BwKitElderAnimation")
		UI.slider(page, "Range", "BwKitElderRange", 1, 20, 1, studs)
		legitButton(page, "Elder: sync to legit range", "BwKitElderRange", "EldertreeController", "createTreeOrbInteraction", 10)
		UI.slider(page, "Delay", "BwKitElderDelay", 0, 1, 0.05, tostring)
		UI.slider(page, "Cast delay from", "BwAutoFishCastLow", 0, 5, 0.05, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Cast delay to", "BwAutoFishCastHigh", 0, 5, 0.05, function(v)
			return v .. " s"
		end)
		heading(page, "AutoEldric", "left")
		toggle(page, "Eldric", "BwKitEldric", "With the warlock staff in hand, links the nearest enemy or a hurt teammate.")
		UI.slider(page, "Range", "BwKitEldricRange", 1, 60, 1, studs)
		UI.button(page, "Sync to legit range", function()
			Config.BwKitEldricRange = 24
		end)
		UI.segmented(page, "Priority", "BwKitEldricPriority", { "Enemies", "Teammates" })
		toggle(page, "Heal teammates", "BwKitEldricHeal", "Links a hurt teammate when no enemy is in range.")
		UI.slider(page, "Ally health", "BwKitEldricAlly", 1, 100, 1, percent)
		targetRows(page, "BwKitEldric", nil)
		heading(page, "AutoElektra", "right")
		toggle(page, "Elektra", "BwKitElektra", "Dashes through the nearest enemy.")
		UI.slider(page, "Range", "BwKitElektraRange", 1, 60, 1, studs)
		toggle(page, "Face target", "BwKitElektraFace", "Turns you at them first so the dash goes through them.")
		targetRows(page, "BwKitElektra", "Elektra")
		heading(page, "AutoEmber", "left")
		toggle(page, "Ember", "BwKitEmber", "Releases the infernal saber's blast whenever an enemy is in range.")
		UI.slider(page, "Delay", "BwKitEmberDelay", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		UI.slider(page, "Range", "BwKitEmberRange", 1, 22, 1, studs)
		toggle(page, "Limit to item", "BwKitEmberHeld")
		targetRows(page, "BwKitEmber", nil)
		heading(page, "AutoEvelynn", "right")
		toggle(page, "Evelynn", "BwKitEvelynn", "Eats spirits near you.")
		UI.slider(page, "Range", "BwKitEvelynnRange", 1, 120, 1, studs)
		legitButton(page, "Evelynn: sync to legit range", "BwKitEvelynnRange", "SpiritAssassinController", "onKitLocalActivated", 120)
		UI.slider(page, "Delay", "BwKitEvelynnDelay", 0, 2, 0.1, tostring)
		toggle(page, "Enemy check", "BwKitEvelynnEnemy", "Only eats a spirit when somebody is still standing next to it.")
		heading(page, "AutoFalconer", "left")
		toggle(page, "Falconer", "BwKitFalconer", "Sends the falcon at enemies in range.")
		UI.slider(page, "Range", "BwKitFalconerRange", 1, 150, 1, studs)
		UI.slider(page, "Delay", "BwKitFalconerDelay", 0.1, 5, 0.1, tostring)
		toggle(page, "Recall when clear", "BwKitFalconerRecall", "Calls the falcon back once nobody is in range.")
		targetRows(page, "BwKitFalconer", "Falconer")
		heading(page, "AutoFarmer", "right")
		toggle(page, "Farmer", "BwKitFarmer", "Reaps ripe crops and picks up what they drop.")
		toggle(page, "Harvest crops", "BwKitFarmerHarvest")
		toggle(page, "Collect drops", "BwKitFarmerCollect")
		UI.slider(page, "Range", "BwKitFarmerRange", 1, 60, 1, studs, "The game's own prompt stops at 6 studs.")
		UI.button(page, "Farmer: sync to legit range", function()
			Config.BwKitFarmerRange = 6
			pcall(UI.refreshAll)
			return "Range set to 6 studs"
		end)
		UI.slider(page, "Delay", "BwKitFarmerDelay", 0.05, 3, 0.01, tostring)
		heading(page, "AutoFlora", "left")
		toggle(page, "Flora", "BwKitFlora", "Glides when you fall.")
		UI.segmented(page, "Mode", "BwKitFloraMode", { "Void", "Any Drop" })
		UI.slider(page, "Ground check", "BwKitFloraGround", 5, 200, 1, studs, "How far down to look for ground in Any Drop mode.")
		UI.slider(page, "Fall speed", "BwKitFloraFall", 1, 100, 1, tostring)
		heading(page, "AutoFreiya", "right")
		toggle(page, "Freiya", "BwKitFreiya", "Detonates once an enemy carries enough ice stacks.")
		UI.slider(page, "Range", "BwKitFreiyaRange", 1, 60, 1, studs)
		UI.slider(page, "Delay", "BwKitFreiyaDelay", 0, 2, 0.01, tostring)
		UI.slider(page, "Stacks", "BwKitFreiyaStacks", 1, 10, 1, tostring)
		heading(page, "AutoGingerbreadMan", "left")
		toggle(page, "GingerbreadMan", "BwKitGingerbread", "Keeps a bounce pad under you and clears pads after they launch you.")
		toggle(page, "Place pads", "BwKitGingerPlace", "Drops a bounce pad into the cell below you whenever it is empty.")
		UI.slider(page, "Place delay", "BwKitGingerPlaceDelay", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		toggle(page, "Break launch pad", "BwKitGingerBreak", "Breaks the launch pad after it launches you.")
		toggle(page, "Jump after launch", "BwKitGingerJump")
		toggle(page, "Legit switch", "BwKitGingerLegit", "Switches to the right tool before breaking the pad.")
		toggle(page, "Own pads only", "BwKitGingerOwn")
		toggle(page, "Successful launch only", "BwKitGingerSuccess", "Only reacts when the pad actually launched you.")
		UI.slider(page, "Range", "BwKitGingerRange", 1, 30, 1, studs)
		UI.slider(page, "Break delay", "BwKitGingerBreakDelay", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		heading(page, "AutoGrim", "right")
		toggle(page, "Grim", "BwKitGrim", "Eats a soul when your health is low.")
		UI.slider(page, "Range", "BwKitGrimRange", 1, 120, 1, studs)
		legitButton(page, "Grim: sync to legit range", "BwKitGrimRange", "GrimReaperController", "registerSoulInteractions", 12)
		UI.slider(page, "Health", "BwKitGrimHealth", 1, 100, 1, percent)
		UI.slider(page, "Delay", "BwKitGrimDelay", 0, 2, 0.1, tostring)
		heading(page, "AutoGrove", "left")
		toggle(page, "Grove", "BwKitGrove", "Waters your plants whenever the ability is ready.")
		UI.slider(page, "Delay", "BwKitGroveDelay", 0.5, 20, 0.1, tostring)
		heading(page, "AutoHannah", "right")
		toggle(page, "Hannah", "BwKitHannah", "Executes enemies that are low enough.")
		UI.segmented(page, "Target mode", "BwKitHannahSort", { "Health", "Distance" })
		UI.slider(page, "Range", "BwKitHannahRange", 1, 30, 1, studs)
		toggle(page, "Only killaura target", "BwKitHannahAura")
		targetRows(page, "BwKitHannah", "Hannah")
		heading(page, "AutoHephaestus", "left")
		toggle(page, "Hephaestus", "BwKitHephaestus", "Repairs the machine while you ride it and are not fighting.")
		toggle(page, "Summon tinker", "BwKitHephaestusSummon", "Calls the machine back whenever you are not mounted on it.")
		heading(page, "AutoJade", "right")
		toggle(page, "Jade", "BwKitJade", "Slams the hammer just before you land.")
		UI.slider(page, "Height", "BwKitJadeHeight", 3, 60, 1, studs, "Slams once the ground is this close beneath you.")
		UI.slider(page, "Fall speed", "BwKitJadeFall", 0, 100, 1, tostring, "Only slams once you are dropping this fast.")
		toggle(page, "Legit switch", "BwKitJadeLegit", "Takes the hammer out through the hotbar instead of silently.")
		UI.slider(page, "Switch delay", "BwKitJadeSwitch", 0, 1, 0.01, tostring)
		toggle(page, "Limit to items", "BwKitJadeHeld", "Only slams if the hammer is already in your hand.")
		heading(page, "AutoKaida", "left")
		toggle(page, "Kaida", "BwKitKaida", "Claw attacks at range, and can drop the summon circle for you.")
		UI.segmented(page, "Target mode", "BwKitKaidaSort", { "Distance", "Health" })
		UI.slider(page, "Swing range", "BwKitKaidaSwing", 1, 32, 1, studs)
		UI.slider(page, "Attack range", "BwKitKaidaAttack", 1, 32, 1, studs)
		toggle(page, "Auto summon", "BwKitKaidaSummon", "Charges and drops the summon circle on its own.")
		UI.segmented(page, "Summon at", "BwKitKaidaAt", { "Target", "Camera" })
		UI.slider(page, "Charge", "BwKitKaidaCharge", 1, 100, 1, percent)
		UI.slider(page, "Summon range", "BwKitKaidaSummonRange", 1, 120, 1, studs, "Capped at the range the game allows.")
		toggle(page, "Swing during ability", "BwKitKaidaDuring", "Keeps clawing while the ability is charging.")
		toggle(page, "Limit to items", "BwKitKaidaHeld", "Only attacks while the claw is held.")
		toggle(page, "Require mouse down", "BwKitKaidaMouse")
		toggle(page, "GUI check", "BwKitKaidaGui")
		targetRows(page, "BwKitKaida", nil)
		heading(page, "AutoKaliyah", "right")
		toggle(page, "Kaliyah", "BwKitKaliyah", "Punches an emblem-marked enemy in range.")
		toggle(page, "No Slow", "BwKitKaliyahNoSlow", "Stops you being slowed after punching.")
		UI.slider(page, "Range", "BwKitKaliyahRange", 1, 20, 1, studs)
		legitButton(page, "Kaliyah: sync to legit range", "BwKitKaliyahRange", "DragonSlayerController", "hasEligiblePunchTarget", 14.4)
		UI.slider(page, "Stacks", "BwKitKaliyahStacks", 1, 3, 1, tostring)
		UI.slider(page, "Delay", "BwKitKaliyahDelay", 0, 1, 0.01, tostring)
		heading(page, "AutoKrystal", "left")
		toggle(page, "Krystal", "BwKitKrystal", "Freezes when you are at an enemy bed that has placed blocks round it.")
		heading(page, "AutoLani", "right")
		toggle(page, "Lani", "BwKitLani", "Uses the paladin ability on the player you name.")
		playerPicker(page, "Lani: selected player", "BwKitLaniPlayer", "team", "Player to use the ability on.")
		playerPicker(page, "Lani: selected enemy", "BwKitLaniEnemy", "enemy", "Enemy to use the ability on.")
		toggle(page, "Use enemy", "BwKitLaniEnemyUse")
		UI.slider(page, "Delay", "BwKitLaniDelay", 1, 20, 0.1, tostring)
		heading(page, "AutoLasso", "left")
		toggle(page, "Lasso", "BwKitLasso", "Right after you swing at someone in front of you, throws the lasso at them.")
		UI.slider(page, "Range", "BwKitLassoRange", 1, 60, 1, studs, "How far away someone can be for you to throw the lasso.")
		UI.slider(page, "Fire rate from", "BwKitLassoRateLow", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end, "Extra random wait between lasso throws.")
		UI.slider(page, "Fire rate to", "BwKitLassoRateHigh", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		UI.slider(page, "Switch delay", "BwKitLassoSwitch", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end, "How long to wait after throwing before switching back.")
		targetRows(page, "BwKitLasso", nil)
		heading(page, "AutoLucia", "right")
		toggle(page, "Lucia", "BwKitLucia", "Puts your candy into your pinata.")
		toggle(page, "Legit range", "BwKitLuciaLegit", "Only when the pinata is within 6 studs. Off deposits from any distance.")
		heading(page, "AutoLumen", "left")
		toggle(page, "Lumen", "BwKitLumen", "With the light sword in hand, charges and releases a swing at enemies in range.")
		UI.slider(page, "Range", "BwKitLumenRange", 1, 120, 1, studs)
		toggle(page, "Full charge", "BwKitLumenFull", "Holds the swing until it is fully charged.")
		UI.slider(page, "Delay", "BwKitLumenDelay", 0, 2, 0.05, function(v)
			return string.format("%.2f s", v)
		end)
		targetRows(page, "BwKitLumen", nil)
		heading(page, "AutoMarina", "right")
		toggle(page, "Marina", "BwKitMarina", "Sets your jellyfish off when an enemy comes near one.")
		UI.slider(page, "Range", "BwKitMarinaRange", 1, 65, 1, studs)
		heading(page, "AutoMarrow", "left")
		toggle(page, "Marrow", "BwKitMarrow", "Drops the clouds when low or when an enemy is near.")
		UI.segmented(page, "Mode", "BwKitMarrowMode", { "Both", "Low Health", "Enemy Near" })
		UI.slider(page, "Range", "BwKitMarrowRange", 1, 40, 1, studs)
		UI.slider(page, "Health", "BwKitMarrowHealth", 1, 100, 1, percent)
		targetRows(page, "BwKitMarrow", "Marrow")
		heading(page, "AutoMartin", "right")
		toggle(page, "Martin", "BwKitMartin", "Fires the cactus when an enemy is in range.")
		UI.slider(page, "Range", "BwKitMartinRange", 1, 22, 1, studs)
		UI.slider(page, "Delay", "BwKitMartinDelay", 0, 2, 0.01, tostring)
		targetRows(page, "BwKitMartin", "Martin")
		heading(page, "AutoMelody", "left")
		toggle(page, "Melody", "BwKitMelody", "Plays the guitar for the most hurt player on your team.")
		toggle(page, "Self heal", "BwKitMelodySelf")
		toggle(page, "Teammate heal", "BwKitMelodyTeam")
		UI.slider(page, "Range", "BwKitMelodyRange", 1, 51, 1, studs, "The guitar reaches 51 studs.")
		toggle(page, "Use hotbar", "BwKitMelodyHotbar", "Visibly swaps onto the guitar before healing instead of playing it silently.")
		toggle(page, "Switch back", "BwKitMelodyBack", "Returns to whatever you were holding after the heal.")
		heading(page, "AutoMetal", "right")
		toggle(page, "Metal", "BwKitMetal", "Digs up hidden metal near you.")
		toggle(page, "Limit to item", "BwKitMetalHeld", "Only while holding the metal detector.")
		toggle(page, "Streamer mode", "BwKitMetalStreamer", "Holds the dig prompt for you instead.")
		toggle(page, "Animation", "BwKitMetalAnimation")
		UI.slider(page, "Range", "BwKitMetalRange", 1, 20, 1, studs)
		legitButton(page, "Metal: sync to legit range", "BwKitMetalRange", "HiddenMetalController", "onKitLocalActivated", 12)
		UI.slider(page, "Delay", "BwKitMetalDelay", 0, 1, 0.05, tostring)
		heading(page, "AutoMimic", "left")
		toggle(page, "Mimic", "BwKitMimic", "Picks pockets when ready.")
		UI.slider(page, "Range", "BwKitMimicRange", 1, 30, 1, studs)
		legitButton(page, "Mimic: sync to legit range", "BwKitMimicRange", "MimicController", "onKitLocalActivated", 25)
		toggle(page, "Hide when clear", "BwKitMimicHide", "Goes back into the block once nobody is in range.")
		targetRows(page, "BwKitMimic", "Mimic")
		heading(page, "AutoMiner", "right")
		toggle(page, "Miner", "BwKitMiner", "Breaks petrified players.")
		toggle(page, "Legit range", "BwKitMinerLegit", "Only within 6 studs. Off breaks them from any distance.")
		heading(page, "AutoMushroom", "left")
		toggle(page, "Mushroom", "BwKitMushroom", "Tops the flask up with the chosen ingredient.")
		UI.segmented(page, "Ingredient", "BwKitMushroomIngredient", { "Mushrooms", "Flowers", "Thorns" })
		UI.slider(page, "Delay", "BwKitMushroomDelay", 0.1, 5, 0.1, tostring)
		heading(page, "AutoNahila", "right")
		toggle(page, "Nahila", "BwKitNahila", "Heals at or below the set health.")
		UI.slider(page, "Health", "BwKitNahilaHealth", 1, 100, 1, percent)
		toggle(page, "Heal teammates", "BwKitNahilaTeam")
		UI.slider(page, "Ally range", "BwKitNahilaRange", 1, 60, 1, studs)
		heading(page, "AutoNazar", "left")
		toggle(page, "Nazar", "BwKitNazar", "Consumes life force when hurt and empowers attacks near enemies.")
		UI.slider(page, "Health", "BwKitNazarHealth", 1, 100, 1, percent)
		UI.slider(page, "Life force", "BwKitNazarForce", 1, 150, 1, tostring)
		UI.slider(page, "Range", "BwKitNazarRange", 1, 60, 1, studs)
		toggle(page, "Consume life force", "BwKitNazarConsume")
		toggle(page, "Empower attacks", "BwKitNazarEmpower")
		toggle(page, "Nazar: also NPCs", "BwKitNazarNpcs")
		heading(page, "AutoNecromancer", "right")
		toggle(page, "Necromancer", "BwKitNecromancer", "Raises gravestones near you.")
		UI.slider(page, "Range", "BwKitNecroRange", 1, 40, 1, studs)
		UI.slider(page, "Delay", "BwKitNecroDelay", 0.1, 3, 0.1, tostring)
		heading(page, "AutoNoelle", "left")
		toggle(page, "Noelle", "BwKitNoelle", "Sends each kind of slime to the teammate picked for it.")
		toggle(page, "Notify on direct", "BwKitNoelleNotify")
		toggle(page, "Limit to item", "BwKitNoelleHeld")
		playerPicker(page, "Frosty slime target", "BwKitNoelleFrosty", "team")
		playerPicker(page, "Heal slime target", "BwKitNoelleHeal", "team")
		playerPicker(page, "Sticky slime target", "BwKitNoelleSticky", "team")
		playerPicker(page, "Void slime target", "BwKitNoelleVoid", "team")
		heading(page, "AutoNyx", "right")
		toggle(page, "Nyx", "BwKitNyx", "Uses Midnight the moment one of your sword hits lands.")
		targetRows(page, "BwKitNyx", "Nyx")
		heading(page, "AutoPyro", "left")
		toggle(page, "Pyro", "BwKitPyro", "Buys flamethrower upgrades with the embers you carry.")
		UI.slider(page, "Delay", "BwKitPyroDelay", 0, 2, 0.05, function(v)
			return string.format("%.2f s", v)
		end, "Wait between each upgrade it buys.")
		toggle(page, "Buy Heat", "BwKitPyroheat")
		toggle(page, "Buy Range", "BwKitPyrorange")
		toggle(page, "Buy Power", "BwKitPyropower")
		heading(page, "AutoRagnar", "right")
		toggle(page, "Ragnar", "BwKitRagnar", "Rages when you are within 22 studs of an enemy bed.")
		heading(page, "AutoRamil", "left")
		toggle(page, "Ramil", "BwKitRamil", "Drops tornadoes on enemies in range.")
		UI.segmented(page, "Target Mode", "BwKitRamilSort", { "Distance", "Health" })
		UI.slider(page, "Range", "BwKitRamilRange", 1, 25, 1, studs)
		toggle(page, "Use Moving Tornado", "BwKitRamilMoving")
		UI.slider(page, "Tornado Range", "BwKitRamilTornado", 1, 35, 1, studs)
		targetRows(page, "BwKitRamil", "Ramil")
		heading(page, "AutoRaven", "right")
		toggle(page, "Raven", "BwKitRaven", "Arms the Teleport button below.")
		UI.button(page, "Teleport", function()
			if BW.ravenTeleport then
				task.spawn(BW.ravenTeleport)
			end
		end)
		hint(page, "Spawns a raven and teleports it to the player nearest your mouse.")
		heading(page, "AutoSheepHerder", "left")
		toggle(page, "Sheep Herder", "BwKitSheep", "Tames sheep near you.")
		UI.slider(page, "Range", "BwKitSheepRange", 1, 200, 1, studs)
		toggle(page, "Infinite range", "BwKitSheepInfinite", "Tames every sheep on the map; the server may still reject far ones.")
		UI.slider(page, "Delay", "BwKitSheepDelay", 0, 1, 0.01, tostring)
		heading(page, "AutoShielderUlt", "right")
		toggle(page, "Shielder", "BwKitShielder", "Slams the infernal shield ultimate when enough enemies are in range.")
		UI.slider(page, "Range", "BwKitShielderRange", 1, 60, 1, studs)
		UI.slider(page, "Enemy count", "BwKitShielderCount", 1, 8, 1, tostring)
		UI.slider(page, "Delay", "BwKitShielderDelay", 0.5, 10, 0.1, tostring)
		targetRows(page, "BwKitShielder", "Shielder")
		heading(page, "AutoSigrid", "left")
		toggle(page, "Sigrid", "BwKitSigrid", "Summons the elk; can charge whoever is in range while riding.")
		toggle(page, "Only in combat", "BwKitSigridCombat", "Waits until somebody is nearby instead of resummoning on cooldown.")
		toggle(page, "Charge attack", "BwKitSigridCharge")
		UI.slider(page, "Range", "BwKitSigridRange", 1, 80, 1, studs)
		UI.slider(page, "Charge range", "BwKitSigridChargeRange", 1, 40, 1, studs)
		targetRows(page, "BwKitSigrid", "Sigrid")
		heading(page, "AutoSilas", "right")
		toggle(page, "Silas", "BwKitSilas", "Shield when an enemy is close; damage aura near enemies, healing aura near hurt allies.")
		UI.slider(page, "Range", "BwKitSilasRange", 1, 60, 1, studs)
		toggle(page, "Swap aura", "BwKitSilasSwap")
		toggle(page, "Press the attack", "BwKitSilasShield", "Uses the shield ability when an enemy gets close.")
		toggle(page, "Silas: also NPCs", "BwKitSilasNpcs")
		heading(page, "AutoSkoll", "left")
		toggle(page, "Skoll", "BwKitSkoll", "Marks the nearest enemy and detonates the mark.")
		UI.segmented(page, "Target mode", "BwKitSkollSort", { "Distance", "Health" })
		UI.slider(page, "Range", "BwKitSkollRange", 1, 100, 1, studs, "Fenrir travels 39 studs a second and lives 3 seconds.")
		toggle(page, "Aim wolf", "BwKitSkollAim", "Throws Fenrir straight at your target instead of where the camera points.")
		toggle(page, "Auto detonate", "BwKitSkollDetonate", "Sets the mark off, which costs you the damage buff on them.")
		UI.segmented(page, "Detonate at", "BwKitSkollWhen", { "Low health", "Instantly", "Before it expires" })
		UI.slider(page, "Health", "BwKitSkollHealth", 1, 100, 1, percent)
		targetRows(page, "BwKitSkoll", "Skoll")
		heading(page, "AutoSmoke", "right")
		toggle(page, "Smoke", "BwKitSmoke", "Pops a smoke bomb when you are low and an enemy is close.")
		UI.slider(page, "Range", "BwKitSmokeRange", 1, 60, 1, studs)
		UI.slider(page, "Health", "BwKitSmokeHealth", 1, 100, 1, percent, "Pops the bomb at or below this much health.")
		UI.slider(page, "Delay", "BwKitSmokeDelay", 0.5, 15, 0.5, function(v)
			return string.format("%.2f s", v)
		end)
		targetRows(page, "BwKitSmoke", nil)
		heading(page, "AutoSophia", "left")
		toggle(page, "Sophia", "BwKitSophia", "Right after you swing, shoots the frost staff at the enemy in front of you.")
		UI.slider(page, "Range", "BwKitSophiaRange", 1, 60, 1, studs)
		UI.slider(page, "Fire rate from", "BwKitSophiaRateLow", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end, "Extra random wait between staff shots.")
		UI.slider(page, "Fire rate to", "BwKitSophiaRateHigh", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		UI.slider(page, "Switch delay", "BwKitSophiaSwitch", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end, "How long it holds the staff before swapping back.")
		toggle(page, "Also NPCs", "BwKitSophiaNpcs")
		heading(page, "AutoStarCollector", "right")
		toggle(page, "Star Collector", "BwKitStar", "Collects stars near you.")
		toggle(page, "Streamer mode", "BwKitStarStreamer", "Presses the star prompts for you instead.")
		toggle(page, "Animation", "BwKitStarAnimation")
		UI.slider(page, "Range", "BwKitStarRange", 1, 20, 1, studs)
		UI.slider(page, "Delay", "BwKitStarDelay", 0, 1, 0.05, tostring)
		heading(page, "AutoStyx", "left")
		toggle(page, "Styx", "BwKitStyx", "Connects your exit portals when you stand next to them.")
		heading(page, "AutoTaliyah", "right")
		toggle(page, "Taliyah", "BwKitTaliyah", "Sells your chicken at a shop within 20 studs when the price suits.")
		toggle(page, "Iron", "BwKitTaliyahIron")
		toggle(page, "Emerald", "BwKitTaliyahEmerald")
		toggle(page, "Diamond", "BwKitTaliyahDiamond")
		UI.slider(page, "Amount", "BwKitTaliyahAmount", 1, 1000, 1, tostring, "Only sells when the chicken is worth at least this much.")
		heading(page, "AutoTerra", "left")
		toggle(page, "Terra", "BwKitTerra", "Your kicked block flies at the enemy nearest your crosshair.")
		UI.slider(page, "Distance", "BwKitTerraDistance", 1, 1000, 1, tostring, "Pixels from the crosshair a target may be.")
		targetRows(page, "BwKitTerra", "Terra")
		heading(page, "AutoTrap", "right")
		toggle(page, "Trap", "BwKitTrap", "Rings a bed with traps or throws them ahead of enemies. Trapper traps need the kit; traps from your inventory do not.")
		UI.segmented(page, "Mode", "BwKitTrapMode", { "Bed ring", "Enemies" })
		UI.segmented(page, "Type", "BwKitTrapType", { "Auto", "Snap", "Venom", "Explosive" })
		UI.segmented(page, "Bed", "BwKitTrapBed", { "Your bed", "Enemy bed" })
		UI.slider(page, "Radius", "BwKitTrapRadius", 1, 5, 1, tostring, "Blocks out from the bed.")
		UI.slider(page, "Bed range", "BwKitTrapBedRange", 4, 60, 1, studs, "How close the bed has to be before placing.")
		UI.slider(page, "Amount", "BwKitTrapAmount", 1, 8, 1, tostring, "Traps each time around a bed.")
		UI.slider(page, "Place range", "BwKitTrapPlaceRange", 1, 45, 1, studs)
		UI.slider(page, "Delay", "BwKitTrapDelay", 0.35, 10, 0.05, tostring)
		toggle(page, "Auto detonate", "BwKitTrapDetonate", "Sets off your armed explosives when an enemy is inside the blast and will still be there.")
		toggle(page, "Switch back", "BwKitTrapBack", "Goes back to your old hotbar slot after placing an inventory trap.")
		toggle(page, "Notify", "BwKitTrapNotify")
		textField(page, "List", "BwKitTrapList", "Bed ring trap priority, comma separated.")
		targetRows(page, "BwKitTrap", nil)
		heading(page, "AutoTriton", "left")
		toggle(page, "Triton", "BwKitTriton", "Falling with nothing under you: throws the trident at ground nearby and pulls you there. Works with just the item.")
		UI.slider(page, "Fall speed", "BwKitTritonSpeed", 10, 200, 5, studs, "How fast you have to be falling before it throws.")
		UI.slider(page, "Search range", "BwKitTritonSearch", 4, 60, 4, studs, "How far out it looks for ground to land on.")
		toggle(page, "Legit switch", "BwKitTritonLegit", "Shows the item switch on your screen.")
		toggle(page, "Switch back", "BwKitTritonBack", "Goes back to your last item after throwing.")
		UI.slider(page, "Switch back delay from", "BwKitTritonBackLow", 0, 2, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		UI.slider(page, "Switch back delay to", "BwKitTritonBackHigh", 0, 2, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		toggle(page, "Limit to item", "BwKitTritonHeld", "Only throws when you are already holding the trident.")
		heading(page, "AutoTrixie", "right")
		toggle(page, "Trixie", "BwKitTrixie", "Warps onto the nearest enemy and rewinds when low.")
		toggle(page, "Warp to target", "BwKitTrixieWarp", "Turns you at the closest enemy before warping so the portal lands on them.")
		UI.slider(page, "Warp range", "BwKitTrixieRange", 5, 80, 1, studs)
		toggle(page, "Rewind on low health", "BwKitTrixieRewind")
		UI.slider(page, "Health", "BwKitTrixieHealth", 1, 100, 1, percent)
		toggle(page, "Infinite warp", "BwKitTrixieInfinite", "Removes Rift Warp's client-side cooldown. Turn the feature off and on after changing this.")
		targetRows(page, "BwKitTrixie", "Trixie")
		heading(page, "AutoUma", "left")
		toggle(page, "Uma", "BwKitUma", "Summons spirits and throws them at emeralds and diamonds lying nearby.")
		UI.slider(page, "Range", "BwKitUmaRange", 1, 80, 1, studs)
		toggle(page, "Limit to item", "BwKitUmaHeld", "Only throws when you are holding the spirit staff.")
		toggle(page, "Animation", "BwKitUmaAnimation")
		toggle(page, "Auto summon", "BwKitUmaSummon", "Summons spirits for you when you run out.")
		toggle(page, "Use heal spirit", "BwKitUmaHeal")
		toggle(page, "Use attack spirit", "BwKitUmaAttack")
		toggle(page, "Target item drops", "BwKitUmaDrops")
		toggle(page, "Emerald", "BwKitUmaEmerald")
		toggle(page, "Diamond", "BwKitUmaDiamond")
		heading(page, "AutoVanessa", "right")
		toggle(page, "Vanessa", "BwKitVanessa", "The triple shot needs no charge time.")
		heading(page, "AutoVoidKnight", "left")
		toggle(page, "Void Knight", "BwKitVoidKnight", "Feeds iron and emeralds to the kit and ascends when an enemy is close.")
		UI.slider(page, "Keep", "BwKitVoidKnightKeep", 0, 64, 1, tostring, "Resources left untouched in your inventory.")
		UI.slider(page, "Range", "BwKitVoidKnightRange", 1, 60, 1, studs)
		toggle(page, "Iron", "BwKitVoidKnightIron")
		toggle(page, "Emeralds", "BwKitVoidKnightEmerald")
		toggle(page, "Ascend", "BwKitVoidKnightAscend")
		targetRows(page, "BwKitVoidKnight", "Void Knight")
		heading(page, "AutoVoidRegent", "right")
		toggle(page, "Void Regent", "BwKitRegent", "Slams the void axe just before you land.")
		UI.slider(page, "Height", "BwKitRegentHeight", 3, 60, 1, studs)
		UI.slider(page, "Fall speed", "BwKitRegentFall", 0, 100, 1, tostring)
		toggle(page, "Legit switch", "BwKitRegentLegit")
		UI.slider(page, "Switch delay", "BwKitRegentSwitch", 0, 1, 0.01, tostring)
		toggle(page, "Limit to items", "BwKitRegentHeld", "Only slams if the axe is already held.")
		toggle(page, "Auto clutch", "BwKitRegentClutch", "Dashes the void axe back towards solid ground when you fall off the map.")
		UI.slider(page, "Clutch range", "BwKitRegentClutchRange", 10, 60, 1, studs)
		UI.slider(page, "Clutch depth", "BwKitRegentClutchDepth", 10, 150, 1, studs, "Nothing beneath you within this counts as the void.")
		UI.slider(page, "Clutch fall speed", "BwKitRegentClutchFall", 0, 100, 1, tostring)
		toggle(page, "Clutch face ground", "BwKitRegentFace", "Turns you towards the ground first: the dash goes where you face.")
		heading(page, "AutoVulcan", "left")
		toggle(page, "Vulcan", "BwKitVulcan", "Aims the turret you are controlling at an enemy.")
		UI.segmented(page, "Target mode", "BwKitVulcanSort", { "Distance", "Health" })
		UI.slider(page, "Range", "BwKitVulcanRange", 1, 1000, 1, studs)
		targetRows(page, "BwKitVulcan", "Vulcan")
		heading(page, "AutoWarden", "right")
		toggle(page, "Warden", "BwKitWarden", "Collects jailor souls.")
		UI.slider(page, "Range", "BwKitWardenRange", 1, 60, 1, studs)
		heading(page, "AutoWarrior", "left")
		toggle(page, "Warrior", "BwKitWarrior", "Strikes when enough enemies are in range.")
		UI.slider(page, "Range", "BwKitWarriorRange", 1, 40, 1, studs)
		UI.slider(page, "Enemy count", "BwKitWarriorCount", 1, 8, 1, tostring)
		toggle(page, "Warrior: also NPCs", "BwKitWarriorNpcs")
		heading(page, "AutoWhim", "right")
		toggle(page, "Whim", "BwKitWhim", "Casts the spellbook at whoever you are hitting and reads element tomes.")
		toggle(page, "Cast spells", "BwKitWhimCast", "Casts the magic book at whoever you are hitting.")
		UI.slider(page, "Range", "BwKitWhimRange", 1, 60, 1, studs)
		UI.slider(page, "Fire rate from", "BwKitWhimRateLow", 0, 1, 0.01, tostring)
		UI.slider(page, "Fire rate to", "BwKitWhimRateHigh", 0, 1, 0.01, tostring)
		UI.slider(page, "Switch delay", "BwKitWhimSwitch", 0, 1, 0.01, tostring)
		toggle(page, "Read tomes", "BwKitWhimTomes", "Reads every Tome of the Elements it can reach.")
		UI.slider(page, "Tome range", "BwKitWhimTomeRange", 1, 500, 1, studs, "The game's own prompt stops at 10 studs.")
		UI.slider(page, "Tome delay", "BwKitWhimTomeDelay", 0.1, 5, 0.1, tostring)
		toggle(page, "Notify", "BwKitWhimNotify", "Tells you which element you picked up.")
		targetRows(page, "BwKitWhim", nil)
		heading(page, "AutoWhisper", "left")
		toggle(page, "Whisper", "BwKitWhisper", "Heals and lifts the player your owl is on; can send the owl for you.")
		toggle(page, "Heal", "BwKitWhisperHeal")
		UI.slider(page, "Health", "BwKitWhisperHealth", 1, 100, 1, percent)
		toggle(page, "Fly", "BwKitWhisperFly", "Lifts them once they fall well below where they last stood.")
		toggle(page, "Auto owl", "BwKitWhisperAuto", "Sends the owl to the teammate you name as soon as the ability is up.")
		playerPicker(page, "Whisper: teammate", "BwKitWhisperTeammate", "team", "Who the owl gets summoned onto.")
		toggle(page, "FOV check", "BwKitWhisperFovCheck", "Only a teammate inside the FOV round your mouse; with no name it picks whoever is closest to the mouse.")
		UI.slider(page, "FOV", "BwKitWhisperFov", 1, 1000, 1, tostring)
		toggle(page, "Range Circle", "BwKitWhisperCircle")
		UI.slider(page, "Whisper: circle hue", "BwKitWhisperCircleHue", 0, 1, 0.01, tostring)
		UI.slider(page, "Whisper: circle saturation", "BwKitWhisperCircleSat", 0, 1, 0.01, tostring)
		UI.slider(page, "Circle transparency", "BwKitWhisperCircleAlpha", 0, 1, 0.1, tostring)
		UI.slider(page, "Circle thickness", "BwKitWhisperCircleThickness", 1, 10, 0.1, tostring)
		toggle(page, "Circle Filled", "BwKitWhisperCircleFilled")
		heading(page, "AutoXurot", "right")
		toggle(page, "Xurot", "BwKitXurot", "Breathes at the nearest enemy while you are the dragon.")
		UI.slider(page, "Range", "BwKitXurotRange", 1, 200, 1, studs)
		UI.slider(page, "Delay", "BwKitXurotDelay", 0.1, 3, 0.1, tostring)
		toggle(page, "Xurot: also NPCs", "BwKitXurotNpcs")
		heading(page, "AutoYeti", "left")
		toggle(page, "Yeti", "BwKitYeti", "Roars when enough enemies are in range.")
		UI.slider(page, "Range", "BwKitYetiRange", 1, 60, 1, studs)
		UI.slider(page, "Enemies", "BwKitYetiCount", 1, 8, 1, tostring)
		toggle(page, "Yeti: also NPCs", "BwKitYetiNpcs")
		heading(page, "AutoYuzi", "right")
		toggle(page, "Yuzi", "BwKitYuzi", "The dash is always fully charged.")
		heading(page, "AutoZeno", "left")
		toggle(page, "Zeno", "BwKitZeno", "Casts the staff's spells at the nearest enemy.")
		UI.segmented(page, "Target Mode", "BwKitZenoSort", { "Distance", "Health" })
		toggle(page, "Limit to item", "BwKitZenoHeld", "Only casts when you are holding a staff.")
		toggle(page, "AFK check", "BwKitZenoAfk", "Stops casting after 30 seconds without mouse or keyboard input.")
		toggle(page, "Use Lightning Strike", "BwKitZenoStrike")
		toggle(page, "Use Lightning Storm", "BwKitZenoStorm")
		toggle(page, "Auto Shockwave", "BwKitZenoWave")
		UI.slider(page, "Shockwave Range", "BwKitZenoWaveRange", 1, 12, 0.5, tostring)
		UI.slider(page, "Range", "BwKitZenoRange", 1, 60, 1, studs)
		UI.slider(page, "Delay", "BwKitZenoDelay", 0, 10, 0.1, tostring)
		targetRows(page, "BwKitZeno", "Zeno")
		heading(page, "AutoZephyr", "right")
		toggle(page, "Zephyr", "BwKitZephyr", "Air-jumps just before Fly or InfiniteJump would pull you down (needs their TP Down on).")
		UI.slider(page, "Lead", "BwKitZephyrLead", 0.05, 0.5, 0.01, tostring)
		heading(page, "AutoZola", "left")
		toggle(page, "Zola", "BwKitZola", "Soul-links enemies.")
		UI.segmented(page, "Mode", "BwKitZolaMode", { "On See", "On Hit" })
		UI.slider(page, "Range", "BwKitZolaRange", 1, 50, 1, studs)
		toggle(page, "Zola: also NPCs", "BwKitZolaNpcs")
	end
	do
		local page = makePage("Legit", "On-screen readouts and small view changes.", "Match")
		heading(page, "BedAlarm", "left")
		toggle(page, "BedAlarm", "BwBedAlarm", "Warns you when an enemy is near your bed.")
		toggle(page, "Highlight intruders", "BwBedAlarmHighlight")
		toggle(page, "Pearl detection", "BwBedAlarmPearl", "Also alarms the moment an enemy throws a pearl that is heading for your bed.")
		UI.slider(page, "Range", "BwBedAlarmRange", 1, 100, 1, studs)
		UI.slider(page, "Volume multiplier", "BwBedAlarmVolume", 0.1, 2, 0.1, tostring)
		heading(page, "BedBreakEffect", "right")
		toggle(page, "BedBreakEffect", "BwBedBreakEffect", "Plays the bed break effect named in the settings file when a bed breaks.")
		textField(page, "Effect", "BwBedBreakEffectName", "The bed break effect that is played (empty = the first one).")
		heading(page, "BlockOverlay", "left")
		toggle(page, "BlockOverlay", "BwBlockOverlay", "Your own outline on the block you aim at.")
		UI.slider(page, "Thickness", "BwBlockOverlayThickness", 0.01, 0.2, 0.01, tostring)
		UI.slider(page, "Fill Color", "BwBlockOverlayFillHue", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color strength", "BwBlockOverlayFillSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color", "BwBlockOverlayOutlineHue", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color strength", "BwBlockOverlayOutlineSat", 0, 1, 0.01, percent)
		toggle(page, "Animate", "BwBlockOverlayAnimate", "Glides the overlay onto the next block instead of snapping to it.")
		heading(page, "Clock", "right")
		toggle(page, "Clock", "BwClock", "The real-world time.")
		UI.segmented(page, "Clock Type", "BwClockType", { "Analog", "Digital" })
		toggle(page, "Clock background", "BwClockBack", "Render background.")
		UI.slider(page, "Clock Background Color", "BwClockBackHue", 0, 1, 0.01, percent)
		toggle(page, "Show date", "BwClockDate")
		heading(page, "Compass", "left")
		toggle(page, "Compass", "BwCompass", "Which way you are looking.")
		toggle(page, "Compass background", "BwCompassBack", "Render background.")
		UI.slider(page, "Compass Background Color", "BwCompassBackHue", 0, 1, 0.01, percent)
		heading(page, "Coords", "right")
		toggle(page, "Coords", "BwCoords", "Your X, Y, Z position.")
		toggle(page, "Coords background", "BwCoordsBack", "Render background.")
		UI.slider(page, "Coords Background Color", "BwCoordsBackHue", 0, 1, 0.01, percent)
		UI.segmented(page, "Display Type", "BwCoordsType", { "Horizontal", "Vertical" })
		heading(page, "CrossHair", "left")
		toggle(page, "CrossHair", "BwCrossHair", "Draws your own crosshair.")
		toggle(page, "Mouse", "BwCrossHairMouse", "Uses it as your mouse pointer too.")
		UI.slider(page, "Length", "BwCrossHairLength", 0, 40, 1, tostring)
		UI.slider(page, "Gap", "BwCrossHairGap", 0, 40, 1, tostring)
		UI.slider(page, "Rotation", "BwCrossHairRotation", 0, 90, 1, tostring)
		UI.slider(page, "Dot", "BwCrossHairDot", 0, 10, 1, tostring)
		toggle(page, "T Style", "BwCrossHairT", "Hides the top line.")
		toggle(page, "Outline", "BwCrossHairOutline")
		UI.slider(page, "Outline Color", "BwCrossHairOutlineHue", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color strength", "BwCrossHairOutlineSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color brightness", "BwCrossHairOutlineValue", 0, 1, 0.01, percent)
		UI.segmented(page, "Mode", "BwCrossHairMode", { "Custom", "Image" })
		UI.segmented(page, "Image", "BwCrossHairImage", { "PC", "Mobile", "Turret", "Mouse lock", "Image ID" })
		textField(page, "Image ID", "BwCrossHairImageId", "Any image id, used when Image is set to Image ID. Length sets its size.")
		heading(page, "DamageIndicator", "right")
		toggle(page, "DamageIndicator", "BwDamageIndicator", "Restyles the damage numbers.")
		UI.slider(page, "Size", "BwDamageIndicatorSize", 8, 64, 1, tostring)
		toggle(page, "Outline", "BwDamageIndicatorOutline")
		UI.slider(page, "Color: hue", "BwDamageIndicatorHue", 0, 1, 0.01, tostring)
		UI.slider(page, "Hold", "BwDamageIndicatorHold", 0, 2, 0.05, function(v)
			return v .. " s"
		end)
		heading(page, "FFlagEditor", "left")
		toggle(page, "FFlagEditor", "BwFFlagEditor", "Applies the Roblox flags listed in the settings file or BedWars/fflags.json.")
		textField(page, "FFlags", "BwFFlags", "Name=value pairs, with commas.")
		UI.button(page, "Import from file", function()
			-- BedWars/fflags.json -> the Flags box
			local ok, data = pcall(function()
				return game:GetService("HttpService"):JSONDecode(readfile("BedWars/fflags.json"))
			end)
			if ok and type(data) == "table" then
				local parts = {}
				for name, value in pairs(data) do
					table.insert(parts, tostring(name) .. "=" .. tostring(value))
				end
				table.sort(parts)
				Config.BwFFlags = table.concat(parts, ",")
			end
		end)
		UI.button(page, "Export to file", function()
			-- the Flags box -> BedWars/fflags.json
			local data = {}
			for text in tostring(Config.BwFFlags or ""):gmatch("[^,]+") do
				local name, value = text:match("^%s*(.-)%s*=%s*(.-)%s*$")
				if name and name ~= "" and value ~= "" then
					data[name] = value
				end
			end
			pcall(function()
				if not isfolder("BedWars") then
					makefolder("BedWars")
				end
				writefile("BedWars/fflags.json", game:GetService("HttpService"):JSONEncode(data))
			end)
		end)
		UI.button(page, "Reset", function()
			Config.BwFFlags = ""
			pcall(function()
				if isfile("BedWars/fflags.json") then
					delfile("BedWars/fflags.json")
				end
			end)
		end)
		heading(page, "FOV", "right")
		toggle(page, "FOV", "BwFov", "Changes how wide your camera sees.")
		UI.slider(page, "FOV value", "BwFovValue", 30, 120, 1, function(v)
			return v .. " deg"
		end)
		heading(page, "FPS", "left")
		toggle(page, "FPS", "BwFps", "The current framerate.")
		UI.segmented(page, "Font", "BwFpsFont", { "GothamMedium", "GothamBold", "SourceSans", "Arial", "Code", "Oswald", "TitilliumWeb" })
		heading(page, "FPSUnlocker", "right")
		toggle(page, "FPSUnlocker", "BwFpsUnlocker", "Removes the framerate cap.")
		heading(page, "HitColor", "left")
		toggle(page, "HitColor", "BwHitColor", "Changes the colour of the flash players get when they take damage.")
		UI.slider(page, "Hit hue", "BwHitColorHue", 0, 1, 0.01, tostring)
		UI.slider(page, "Opacity", "BwHitColorOpacity", 0, 1, 0.05, tostring)
		heading(page, "HitFix", "right")
		toggle(page, "HitFix", "BwHitFix", "Lines your hits up with the game's own raycast.")
		heading(page, "Keystrokes", "left")
		toggle(page, "Keystrokes", "BwKeystrokes", "Your movement keys and clicks per second.")
		UI.segmented(page, "Key Style", "BwKeystrokesStyle", { "Keyboard", "Arrow" })
		toggle(page, "Show Spacebar", "BwKeystrokesSpace")
		toggle(page, "Show CPS Only", "BwKeystrokesCpsOnly")
		heading(page, "Memory", "right")
		toggle(page, "Memory", "BwMemory", "The memory Roblox is using.")
		heading(page, "MotionBlur", "left")
		toggle(page, "MotionBlur", "BwMotionBlur", "Blurs the picture when you turn quickly.")
		UI.slider(page, "Strength", "BwMotionBlurStrength", 0.5, 10, 0.5, tostring)
		UI.slider(page, "Movement amount", "BwMotionBlurMove", 0, 10, 0.5, tostring)
		UI.slider(page, "Max blur", "BwMotionBlurMax", 2, 30, 1, tostring)
		UI.slider(page, "Smoothness", "BwMotionBlurSmooth", 2, 120, 1, tostring)
		heading(page, "NoClickDelay", "right")
		toggle(page, "NoClickDelay", "BwNoClickDelay", "Removes the 9 clicks a second cap on swinging.")
		UI.slider(page, "Delay", "BwNoClickDelayCps", 1, 30, 1, cps, "Highest clicks per second a swing still goes through at.")
		toggle(page, "Swing lock", "BwNoClickDelayLock")
		toggle(page, "Drill", "BwNoClickDelayDrill")
		heading(page, "Ping", "left")
		toggle(page, "Ping", "BwPing", "Your connection delay to the server.")
		heading(page, "PotionStatus", "right")
		toggle(page, "PotionStatus", "BwPotionStatus", "Lists the effects on you.")
		toggle(page, "PotionStatus background", "BwPotionStatusBack", "Render background.")
		UI.slider(page, "PotionStatus Background Color", "BwPotionStatusBackHue", 0, 1, 0.01, percent)
		toggle(page, "Show Positive Effects", "BwPotionStatusPositive")
		heading(page, "ReachDisplay", "left")
		toggle(page, "ReachDisplay", "BwReachDisplay", "Shows how far away the last player you hit was.")
		heading(page, "Speedmeter", "right")
		toggle(page, "Speedmeter", "BwSpeedmeter", "Your average speed in studs a second.")
		heading(page, "TimeChanger", "left")
		toggle(page, "TimeChanger", "BwTimeChanger", "Changes the time of day on your screen.")
		UI.slider(page, "Time", "BwTimeChangerTime", 0, 24, 0.5, function(v)
			return v .. " h"
		end)
		heading(page, "ViewModel", "right")
		toggle(page, "ViewModel", "BwViewModel", "Moves, resizes and turns your first-person hand.")
		UI.slider(page, "Depth", "BwViewModelDepth", 0, 2, 0.1, tostring)
		UI.slider(page, "Horizontal", "BwViewModelHorizontal", 0, 2, 0.1, tostring)
		UI.slider(page, "Vertical", "BwViewModelVertical", -0.2, 2, 0.1, tostring)
		UI.slider(page, "Size", "BwViewModelSize", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Rotation X", "BwViewModelRotX", 0, 360, 5, tostring)
		UI.slider(page, "Rotation Y", "BwViewModelRotY", 0, 360, 5, tostring)
		UI.slider(page, "Rotation Z", "BwViewModelRotZ", 0, 360, 5, tostring)
		toggle(page, "No Bobbing", "BwViewModelNoBob")
		toggle(page, "Visuals", "BwViewModelVisuals", "Highlights the item held in your hand.")
		UI.slider(page, "Fill Color", "BwViewModelFillHue", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color strength", "BwViewModelFillSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color", "BwViewModelOutlineHue", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color strength", "BwViewModelOutlineSat", 0, 1, 0.01, percent)
		heading(page, "WinEffect", "left")
		toggle(page, "WinEffect", "BwWinEffect", "Plays the win effect named in the settings file at the end of a match.")
		textField(page, "Effects", "BwWinEffectName", "The win effect that is played (empty = the first one).")
	end
	do
		local page = kitsPage
		registryCategory, registryLast = "Kits", nil
		heading(page, "DaveyAim", "left")
		toggle(page, "DaveyAim", "BwDaveyAim", "One press: turns a nearby cannon to land you where you point, and launches you. Switches itself off after.")
		UI.segmented(page, "Aim mode", "BwDaveyAimMode", { "Blatant", "Legit" })
		UI.segmented(page, "Position mode", "BwDaveyAimFrom", { "Mouse", "Camera" })
		UI.slider(page, "Search range", "BwDaveyAimRange", 1, 18, 1, function(v)
			return v .. " studs"
		end)
		toggle(page, "Place Cannon", "BwDaveyAimPlace", "Puts a cannon down next to you when none is in range.")
		toggle(page, "Auto switch", "BwDaveyAimSwitch", "Holds the cannon before placing it.")
		toggle(page, "Launch cannon", "BwDaveyAimLaunch", "Launches you by itself. Off: it only aims.")
		toggle(page, "Safe landing", "BwDaveyAimSafe", "Lands on the nearest clear block top near your cursor; point under a block to land on top of it.")
		toggle(page, "Flight assist", "BwDaveyAimAssist", "Keeps you heading for the spot and stops the slide on landing. Off: plain cannon flight.")
		toggle(page, "Show target", "BwDaveyAimShow", "Marks the block you are landing on until you land.")
		toggle(page, "Kit check", "BwDaveyAimKit", "Only works while your kit is Davey.")
		failures(page, { "BwHitreg", "BwSprint", "BwVelocity", "BwReach" })
		failures(page, { "BwSilentAim", "BwPearlAggro" })
		failures(page, { "BwClicker", "BwTrigger" })
		failures(page, { "BwAim", "BwAura" })
		failures(page, { "BwNoSlow", "BwKeepSprint", "BwSpeed", "BwFly", "BwFastBreak", "BwCannon", "BwAntiVoidFlag", "BwHighJump", "BwInfJump", "BwInfFly", "BwLongJump", "BwHitBoxes", "BwSpider", "BwNoFall", "BwAntiFall", "BwProjAura", "BwProjAim" })
		failures(page, { "BwKillaura" })
		failures(page, { "BwFastPrompt", "BwPromptReach", "BwPhasePlace", "BwPhaseMine", "BwFastConsume", "BwChestSteal", "BwChestSplit", "BwNuker" })
		failures(page, { "BwViewModel", "BwMotionBlur", "BwBedBreakEffect", "BwWinEffect", "BwFFlagEditor" })
		failures(page, { "BwHitColor", "BwReachDisplay", "BwDamageIndicator", "BwHitFix", "BwBlockOverlay", "BwBedAlarm", "BwPotionStatus" })
		failures(page, { "BwClock", "BwCompass", "BwCoords", "BwFps", "BwPing", "BwMemory", "BwSpeedmeter", "BwKeystrokes", "BwFpsUnlocker", "BwFov", "BwTimeChanger", "BwShaders", "BwCrossHair", "BwNoClickDelay" })
		failures(page, { "BwEsp", "BwChams", "BwBedEsp", "BwItemEsp", "BwStorageEsp", "BwStaffDetector", "BwBedPlates", "BwCropEsp", "BwHeadBlock", "BwFpsBooster" })
		failures(page, { "BwBedAssist", "BwBedProtector", "BwBlockIn", "BwCrosshairPlace" })
		failures(page, { "BwAutoBuy", "BwAutoConsume", "BwArmorSwitch", "BwAutoSteal", "BwAutoTool", "BwAutoBank", "BwAutoHotbar" })
		failures(page, { "BwScaffold", "BwAutoQueue", "BwAutoGamble", "BwMatchDodge", "BwPickUp", "BwVoidDrop", "BwAntiSuffocate", "BwAntiAfk", "BwKrystal", "BwClutch", "BwAutoPearl", "BwDeviceSpoofer", "BwFreecam", "BwKitSpy", "BwStunDisabler", "BwFakeLag", "BwNickHider", "BwAutoShoot", "BwCheatDetector", "BwMatchHistory", "BwSetEmote" })
		failures(page, { "BwKitTriton", "BwKitMelody", "BwKitSmoke", "BwKitEmber", "BwKitBeekeeper", "BwKitPyro", "BwKitLasso", "BwKitSophia", "BwKitConqueror", "BwKitEldric", "BwKitRaven", "BwKitMarina", "BwKitLumen", "BwKitGingerbread", "BwKitUma", "BwKitLucia", "BwKitMetal", "BwKitCobalt", "BwKitGrim", "BwKitNecromancer", "BwKitMiner", "BwKitWarden", "BwKitStar", "BwKitZephyr", "BwKitHannah", "BwKitEvelynn", "BwKitElder", "BwKitWhim", "BwKitKaida", "BwKitTrap", "BwKitAbaddon", "BwKitJade", "BwKitRegent", "BwKitNoelle", "BwKitCyber", "BwKitGrove", "BwKitRagnar", "BwKitMushroom", "BwKitWarrior", "BwKitKrystal", "BwKitArachne", "BwKitYeti", "BwKitCrocowolf", "BwKitMartin", "BwKitDragonSword", "BwKitFreiya", "BwKitNyx", "BwKitHephaestus", "BwKitStyx", "BwKitYuzi", "BwKitVanessa", "BwKitShielder", "BwKitCard", "BwKitNahila", "BwKitSheep", "BwKitElektra", "BwKitMarrow", "BwKitFalconer", "BwKitVulcan", "BwKitFlora", "BwKitVoidKnight", "BwKitXurot", "BwKitAdetunde", "BwKitRamil", "BwKitAgni", "BwKitSilas", "BwKitTaliyah", "BwKitSigrid", "BwKitBounty", "BwKitNazar", "BwKitCogsworth", "BwKitTerra", "BwKitZola", "BwKitMimic", "BwKitBuilder", "BwKitLani", "BwKitFarmer", "BwKitKaliyah", "BwKitTrixie", "BwKitDrill", "BwKitZeno", "BwKitSkoll", "BwKitCaitlyn", "BwKitWhisper" })
		failures(page, { "BwAutoDavey", "BwDaveyAim", "BwAutoFish", "BwKitExtender", "BwKitEsp" })
	end
	do
		local page = makePage("Fishing", "Plays the fishing bar for you.", "Play")
		heading(page, "Fishing bar", "left", "The same bar is used by the Fisherman kit and by ice fishing in the winter event.")
		toggle(page, "Play the bar", "BwFishPlay", "Holds and lets go of the left mouse button so your bar stays over the fish. Nothing is sent to the game by this script; the game reports the catch itself, as when you play by hand.")
		toggle(page, "Press Catch Fish in range", "BwFishCatch", "Ice fishing: when you stand within reach of a fishing spot, its Catch Fish prompt is pressed for you. You still walk to the spots yourself.")
		UI.slider(page, "Keep the fish at", "BwFishAim", 20, 80, 5, function(v)
			return v .. "% of your bar"
		end)
		heading(page, "Now", "right")
		local now = UI.infoLine(page, 20)
		local rounds = UI.kv(page, "Rounds: caught / lost")
		local share = UI.kv(page, "Fish inside your bar")
		UI.button(page, "Practice round", function()
			local ok = BW.practice()
			if not ok then
				UI.toast("Fishing", "The practice round could not start here.", 3)
			end
		end)
		UI.hint(page, "A practice round is the game's own bar on your screen only: nothing is caught and nothing is told to the server.")
		local last = UI.infoLine(page, 54)
		live(function()
			local bar = BW.bar
			now.Text = bar.frame and (bar.holding and "Round on: holding" or "Round on: letting go") or "No round on screen"
			rounds.Text = ("%d / %d"):format(BW.state.won, BW.state.lost)
			share.Text = BW.state.frames > 0 and (math.floor(100 * BW.state.insideFrames / BW.state.frames + 0.5) .. "% of this round") or "-"
			last.Text = BW.log[#BW.log] or ""
		end)
	end
	do
		local page = makePage("Winter games", "Helpers for the winter event's minigames.", "Play")
		heading(page, "Camera", "left")
		toggle(page, "Third person", "BwThirdPerson", "The event locks the camera into first person by setting the zoom limit to 0.5. This keeps the limit open so you can zoom out.")
		UI.slider(page, "Zoom out as far as", "BwZoom", 10, 100, 5, function(v)
			return v .. " studs"
		end)
		heading(page, "Lasers", "left", "Every laser's path and speed is in the game's own data, so the moment it reaches you is known ahead of time.")
		toggle(page, "Jump over lasers", "BwLaserJump", "Presses Space so you are at the top of your jump as the beam passes under you. You can still walk around; it only jumps.")
		toggle(page, "Float instead of jumping", "BwLaserFloat", "Holds you above each beam from just before it reaches you until just after it has gone, and lets you drop when no beam is near. Use this when jumps still get hit.")
		UI.slider(page, "Float above the beam by", "BwFloatHeight", 2, 12, 0.5, function(v)
			return v .. " studs"
		end)
		UI.slider(page, "Rise this long before a beam", "BwFloatBefore", 0.3, 1.5, 0.1, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Jump earlier by", "BwLaserEarly", -100, 200, 10, function(v)
			return v .. " ms"
		end)
		local lasers = UI.kv(page, "Jumps or floats / beams passed / too low")
		local nextLaser = UI.kv(page, "Next beam in")
		UI.button(page, "Practice laser", function()
			if not BW.practiceLaser(30) then
				UI.toast("Lasers", "No character to try it on.", 3)
			end
		end)
		UI.hint(page, "A practice laser is drawn on your screen only and cannot hit you. It comes from where the camera is looking.")
		heading(page, "Color Block", "right", "Not yet proven: the game's code does not say how the colour is announced, so this goes by what appears on screen when the game starts. It marks nothing unless exactly one floor colour is named.")
		toggle(page, "Mark the wanted colour", "BwColorEsp")
		toggle(page, "Rescue me in Color Block", "BwRescueColor", "If you are falling with nothing under you when the other colours go, you are put on the nearest tile that is still solid. Those are the correct colour.")
		heading(page, "Fading Platforms", "right")
		toggle(page, "Rescue me from the void", "BwRescueFading", "If you are falling with nothing solid under you, you are put on the nearest platform that is still solid, untouched ones first.")
		heading(page, "Snowboarding", "right")
		toggle(page, "Go to the finish after the first finisher", "BwSnowFinish", "When the game announces the first player across the line, you are put where that player is: the finish line.")
		UI.button(page, "Go to the finish now", function()
			local ok, why = BW.snowFinishNow()
			if not ok then
				UI.toast("Snowboarding", tostring(why), 3)
			end
		end)
		UI.keybind(page, "Finish now key", "BwKeySnowFinish")
		UI.slider(page, "Wait before going", "BwSnowDelay", 0, 5, 0.5, function(v)
			return v .. " s"
		end)
		UI.hint(page, "These three move your character in one step. BedWars checks movement on its server, so a move may be pulled back, and it is the kind of thing its anti-cheat looks for. The log line under Now says each time whether the move was kept.")
		local moves = UI.kv(page, "Rescues / pulled back / finish moves")
		local onNow = UI.kv(page, "Minigame on now")
		live(function()
			moves.Text = ("%d / %d / %d"):format(BW.state.rescues or 0, BW.state.rescuesLost or 0, BW.state.finishMoves or 0)
			onNow.Text = tostring(BW.mini.names[BW.mini.type] or "none")
		end)
		local lastLine = UI.infoLine(page, 54)
		live(function()
			lastLine.Text = BW.log[#BW.log] or ""
		end)
		local colour = UI.infoLine(page, 54)
		live(function()
			lasers.Text = ("%d / %d / %d"):format((BW.state.laserJumps or 0) + (BW.state.laserFloats or 0), BW.state.laserPassed or 0, BW.state.laserLow or 0)
			nextLaser.Text = BW.lasers.eta and (("%.1f s"):format(BW.lasers.eta)) or "no lasers"
			local c = BW.color
			local floors = 0
			for _ in pairs(c.groups) do
				floors += 1
			end
			colour.Text = not c.on and "Color Block is not running." or (c.chosen and ("Marked: " .. tostring(c.chosen.word or c.chosen.name) .. "\nRead from " .. tostring(c.source)) or ("Running: " .. floors .. " floor colours seen, wanted colour not read yet."))
		end)
	end
	-- ── "V4 layout": a second menu style built from the same modules ────────────────────────────────
	-- A main window with the categories, one column window per category, one row per module. A row is
	-- filled with the accent while its module is on; click to switch it, three dots (or right click) to
	-- open its options inside the column. Every control here drives the same Config keys as the Potent menu.
	registryCategory, registryLast = nil, nil
	UI.slider, UI.segmented, UI.cycler, UI.button = shellSlider, shellSegmented, shellCycler, shellButton
	do
		local modules, order, byCategory = {}, {}, {}
		for _, entry in ipairs(registry) do
			if entry.key then
				table.insert(modules, entry)
				if not byCategory[entry.category] then
					byCategory[entry.category] = {}
					table.insert(order, entry.category)
				end
				table.insert(byCategory[entry.category], entry)
			elseif modules[#modules] and modules[#modules].category == entry.category then
				-- rows recorded on a helper card belong to the module above it
				for _, row in ipairs(entry.rows) do
					table.insert(modules[#modules].rows, row)
				end
			end
		end
		local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
		local inputService = game:GetService("UserInputService")
		local httpService = game:GetService("HttpService")
		local old = guiParent:FindFirstChild("BedWarsV4")
		if old then
			old:Destroy()
		end
		local screen = Instance.new("ScreenGui")
		screen.Name, screen.ResetOnSpawn, screen.IgnoreGuiInset, screen.DisplayOrder, screen.Enabled = "BedWarsV4", false, true, 60, false
		screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screen.Parent = guiParent
		local camera = workspace.CurrentCamera
		local view = camera and camera.ViewportSize or Vector2.new(1920, 1080)
		-- the numbers below are for a 2559 px wide screen and shrink with the screen, as the reference layout does
		local scale = Config.V4Rescale ~= false and math.clamp(view.X / 2559, 0.5, 1.2) or 0.777
		local function s(value)
			return math.floor(value * scale + 0.5)
		end
		local WIDTH, ROW, HEAD, GAP, PAD = s(283), s(51), s(53), s(5), s(15)
		local SANS = Font.new("rbxassetid://12187365364", Enum.FontWeight.Regular)
		local SANS_BOLD = Font.new("rbxassetid://12187365364", Enum.FontWeight.Medium)
		local function roles()
			return UI.roles
		end
		local function make(class, props, parent)
			local object = Instance.new(class)
			for key, value in pairs(props) do
				object[key] = value
			end
			object.Parent = parent
			return object
		end
		local function label(props, parent, class)
			props.BackgroundTransparency = props.BackgroundTransparency or 1
			props.FontFace = props.FontFace or SANS
			props.TextSize = props.TextSize or s(18)
			props.TextColor3 = props.TextColor3 or roles().Font
			props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
			props.BorderSizePixel = 0
			if class == "TextButton" then
				props.AutoButtonColor = false
			end
			return make(class or "TextLabel", props, parent)
		end
		local function fire(callbacks, ...)
			for _, callback in ipairs(callbacks) do
				callback(...)
			end
		end
		--- A small arrow head drawn from two bars. Text = "v" points down, ">" points right.
		local function arrowHead(holder)
			holder.TextTransparency = 1
			local box = make("Frame", { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(12), s(12)), BackgroundTransparency = 1 }, holder)
			local bars = {}
			for index = 1, 2 do
				bars[index] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(8), math.max(1, s(2))), BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(110, 110, 110) }, box)
			end
			local function draw()
				if holder.Text == "v" then
					bars[1].Position, bars[1].Rotation = UDim2.new(0.5, -s(3), 0.5, 0), 45
					bars[2].Position, bars[2].Rotation = UDim2.new(0.5, s(2), 0.5, 0), -45
				else
					bars[1].Position, bars[1].Rotation = UDim2.new(0.5, 0, 0.5, -s(3)), 45
					bars[2].Position, bars[2].Rotation = UDim2.new(0.5, 0, 0.5, s(2)), -45
				end
			end
			holder:GetPropertyChangedSignal("Text"):Connect(draw)
			draw()
		end
		--- Small signs drawn from plain shapes, one per window.
		local function glyph(parent, kind, x)
			local box = make("Frame", { Name = "Glyph", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.fromOffset(s(18), s(18)), BackgroundTransparency = 1 }, parent)
			local parts = {}
			local function bar(w, h, px, py, turn, round)
				local part = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, s(px), 0.5, s(py)), Size = UDim2.fromOffset(math.max(1, s(w)), math.max(1, s(h))), Rotation = turn or 0, BorderSizePixel = 0 }, box)
				if round then
					make("UICorner", { CornerRadius = UDim.new(round == true and 1 or 0, round == true and 0 or s(round)) }, part)
				end
				table.insert(parts, part)
				return part
			end
			local function ring(size, px, py, thick)
				local part = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, s(px), 0.5, s(py)), Size = UDim2.fromOffset(s(size), s(size)), BackgroundTransparency = 1 }, box)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, part)
				table.insert(parts, make("UIStroke", { Thickness = math.max(1, s(thick or 2)) }, part))
			end
			if kind == "Combat" then
				bar(18, 3, 0, 0, -45, 1)
				bar(8, 3, -4, 4, 45, 1)
			elseif kind == "Blatant" then
				ring(13, 0, -1, 2)
				bar(3, 3, -3, -2, 0, true)
				bar(3, 3, 3, -2, 0, true)
				bar(7, 3, 0, 7, 0, 1)
			elseif kind == "Render" then
				ring(12, 0, 0, 2)
				bar(5, 5, 0, 0, 0, true)
			elseif kind == "Utility" then
				bar(18, 3, 0, 0, 45, 1)
				bar(18, 3, 0, 0, -45, 1)
			elseif kind == "World" then
				ring(14, 0, 0, 2)
				bar(2, 14, 0, 0, 25)
			elseif kind == "Inventory" then
				bar(18, 11, 0, 2, 0, 2)
				bar(8, 3, 0, -6, 0, 1)
			elseif kind == "Kits" then
				bar(8, 8, -1, -4, 0, true)
				bar(14, 7, -1, 6, 0, 3)
			elseif kind == "Profiles" then
				bar(18, 5, 0, -4, 0, 1)
				bar(11, 4, -3, 4, 0, 1)
			elseif kind == "Legit" then
				bar(3, 12, -5, 0, 0, 1)
				bar(3, 8, 0, -2, 0, 1)
				bar(3, 10, 5, -1, 0, 1)
			else
				bar(12, 12, 0, 0, 0, 3)
			end
			return function(color)
				for _, part in ipairs(parts) do
					if part:IsA("UIStroke") then
						part.Color = color
					else
						part.BackgroundColor3 = color
					end
				end
			end
		end
		local saved = {}
		pcall(function()
			saved = httpService:JSONDecode(Config.V4Windows ~= "" and Config.V4Windows or "{}")
		end)
		local function remember(name, key, value)
			saved[name] = saved[name] or {}
			saved[name][key] = value
			Config.V4Windows = httpService:JSONEncode(saved)
		end
		local function draggable(handle, frame, name)
			local dragging, from, start
			handle.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					dragging, from, start = true, input.Position, frame.Position
				end
			end)
			handle.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
					dragging = false
					remember(name, "x", frame.Position.X.Offset)
					remember(name, "y", frame.Position.Y.Offset)
				end
			end)
			table.insert(B.connections, inputService.InputChanged:Connect(function(input)
				if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
					local delta = input.Position - from
					frame.Position = UDim2.fromOffset(start.X.Offset + delta.X, start.Y.Offset + delta.Y)
				end
			end))
		end
		local repaint = {}
		local windows = {}
		--- A window: header strip (name, chevron that folds the body away) over a body list.
		local function window(name, x, y, title, startHidden)
			local place = saved[name] or {}
			local frame = make("Frame", { Name = name, Position = UDim2.fromOffset(place.x or x, place.y or y), Size = UDim2.fromOffset(WIDTH, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = roles().Main, BorderSizePixel = 0, ClipsDescendants = true }, screen)
			make("UICorner", { CornerRadius = UDim.new(0, s(7)) }, frame)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			windows[name] = { frame = frame, x = x, y = y, hidden = startHidden == true }
			local header = label({ Name = "Header", Size = UDim2.new(1, 0, 0, HEAD), Text = "", BackgroundTransparency = 0, BackgroundColor3 = roles().Background, LayoutOrder = 0 }, frame, "TextButton")
			local shadow = make("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.72, Thickness = math.max(1, s(2)) }, frame)
			local paintGlyph = name ~= "Main" and glyph(header, name, PAD + s(2)) or nil
			local caption = label({ Name = "Caption", Position = UDim2.fromOffset(paintGlyph and (PAD + s(32)) or PAD, 0), Size = UDim2.new(1, -PAD * 2 - s(50), 1, 0), Text = title or name, TextSize = s(17) }, header)
			make("Frame", { Name = "Edge", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(48, 48, 48), BackgroundTransparency = 0.4, BorderSizePixel = 0 }, header)
			local chevron = label({ Name = "Fold", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -s(6), 0, 0), Size = UDim2.fromOffset(s(34), HEAD), Text = "v", TextSize = s(15), TextColor3 = roles().Muted, TextXAlignment = Enum.TextXAlignment.Center }, header, "TextButton")
			arrowHead(chevron)
			local body = make("ScrollingFrame", { Name = "List", Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = s(3), ScrollBarImageColor3 = roles().Outline, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, frame)
			local layout = make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, body)
			local limit = math.min(ROW * 14, math.max(s(300), view.Y - (place.y or y) - HEAD - s(20)))
			local function fit()
				body.Size = UDim2.new(1, 0, 0, math.min(layout.AbsoluteContentSize.Y, limit))
			end
			layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
			chevron.MouseButton1Click:Connect(function()
				body.Visible = not body.Visible
				chevron.Text = body.Visible and "v" or ">"
				remember(name, "folded", not body.Visible)
			end)
			if place.folded then
				body.Visible = false
				chevron.Text = ">"
			end
			if place.hidden or (place.hidden == nil and startHidden) then
				frame.Visible = false
			end
			draggable(header, frame, name)
			table.insert(repaint, function()
				frame.BackgroundColor3, header.BackgroundColor3 = roles().Main, roles().Background
				caption.TextColor3, chevron.TextColor3 = roles().Font, roles().Muted
				shadow.Enabled = Config.V4Shadows ~= false
				if paintGlyph then
					paintGlyph(roles().Font)
				end
			end)
			return frame, body, header, caption
		end
		-- ── compact option rows ──
		local OPT = s(39)
		local function optionRow(parent, height, order)
			return make("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = order }, parent)
		end
		local function optionToggle(parent, row, order, refreshers)
			local frame = optionRow(parent, OPT, order)
			local button = label({ Size = UDim2.fromScale(1, 1), Text = "" }, frame, "TextButton")
			local name = label({ Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(1, -PAD * 2 - s(40), 1, 0), Text = row.label, TextSize = s(17), TextTruncate = Enum.TextTruncate.AtEnd }, frame)
			local pill = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD, 0.5, 0), Size = UDim2.fromOffset(s(29), s(15)), BorderSizePixel = 0 }, frame)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
			local knob = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(s(12), s(12)), BorderSizePixel = 0 }, pill)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
			local function paint()
				local on = Config[row.key] == true
				pill.BackgroundColor3 = on and roles().Accent or roles().Outline
				knob.BackgroundColor3 = roles().Main
				knob.Size = UDim2.fromOffset(s(9), s(9))
				knob.Position = on and UDim2.new(1, -s(12), 0.5, 0) or UDim2.new(0, s(3), 0.5, 0)
				name.TextColor3 = roles().Font
			end
			button.MouseButton1Click:Connect(function()
				Config[row.key] = not (Config[row.key] == true)
				paint()
				pcall(UI.refreshAll)
			end)
			table.insert(refreshers, paint)
		end
		local function optionSlider(parent, row, order, refreshers)
			local frame = optionRow(parent, s(62), order)
			local name = label({ Position = UDim2.fromOffset(PAD, s(6)), Size = UDim2.new(0.62, -PAD, 0, s(18)), Text = row.label, TextSize = s(12), TextTruncate = Enum.TextTruncate.AtEnd }, frame)
			local value = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, s(6)), Size = UDim2.new(0.38, 0, 0, s(18)), Text = "", TextSize = s(12), TextColor3 = roles().Muted, TextXAlignment = Enum.TextXAlignment.Right }, frame)
			local track = label({ Position = UDim2.new(0, PAD, 0, s(32)), Size = UDim2.new(1, -PAD * 2, 0, s(16)), Text = "" }, frame, "TextButton")
			local line = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, s(2)), BorderSizePixel = 0 }, track)
			local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, line)
			local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(15), s(15)), BorderSizePixel = 0 }, track)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
			local low, high, step = row.min, row.max, row.step or 1
			local function paint()
				local now = tonumber(Config[row.key]) or low
				local share = high > low and math.clamp((now - low) / (high - low), 0, 1) or 0
				fill.Size = UDim2.fromScale(share, 1)
				knob.Position = UDim2.fromScale(share, 0.5)
				line.BackgroundColor3, fill.BackgroundColor3, knob.BackgroundColor3 = roles().Outline, roles().Accent, roles().Accent
				local ok, shown = pcall(row.format or tostring, now)
				value.Text = ok and tostring(shown) or tostring(now)
				name.TextColor3, value.TextColor3 = roles().Muted:Lerp(roles().Font, 0.45), roles().Muted:Lerp(roles().Font, 0.45)
			end
			local sliding = false
			local function setFrom(x)
				local share = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
				local raw = low + share * (high - low)
				local snapped = math.clamp(math.floor(raw / step + 0.5) * step, low, high)
				Config[row.key] = math.floor(snapped * 1000 + 0.5) / 1000
				paint()
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = true
					setFrom(input.Position.X)
				end
			end)
			table.insert(B.connections, inputService.InputChanged:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
					setFrom(input.Position.X)
				end
			end))
			table.insert(B.connections, inputService.InputEnded:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = false
					pcall(UI.refreshAll)
				end
			end))
			table.insert(refreshers, paint)
		end
		local function optionDropdown(parent, row, order, refreshers)
			local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order }, parent)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			local head = label({ Size = UDim2.new(1, 0, 0, OPT), Text = "", LayoutOrder = 0 }, frame, "TextButton")
			local name = label({ Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(0.5, -PAD, 1, 0), Text = row.label, TextSize = s(15), TextTruncate = Enum.TextTruncate.AtEnd }, head)
			local value = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), Text = "", TextSize = s(14), TextColor3 = roles().Muted, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd }, head)
			local list = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = roles().Background, BorderSizePixel = 0, Visible = false, LayoutOrder = 1 }, frame)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
			local function current()
				if row.getLabel then
					local ok, text = pcall(row.getLabel)
					return ok and tostring(text) or ""
				end
				return tostring(Config[row.key] or (row.list and row.list[1]) or "")
			end
			local function paint()
				value.Text = current()
				name.TextColor3, value.TextColor3, list.BackgroundColor3 = roles().Font, roles().Muted, roles().Background
			end
			local function fill()
				for _, child in ipairs(list:GetChildren()) do
					if child:IsA("TextButton") then
						child:Destroy()
					end
				end
				local options = {}
				if row.getOptions then
					local ok, got = pcall(row.getOptions)
					options = ok and type(got) == "table" and got or {}
				else
					for _, choice in ipairs(row.list or {}) do
						table.insert(options, { id = choice, name = choice })
					end
				end
				for index, option in ipairs(options) do
					local shown = tostring(option.name or option.id)
					local item = label({ Size = UDim2.new(1, 0, 0, s(30)), Text = string.rep(" ", 6) .. shown, TextSize = s(14), TextColor3 = shown == current() and roles().Accent or roles().Font, LayoutOrder = index }, list, "TextButton")
					item.MouseButton1Click:Connect(function()
						if row.onPick then
							pcall(row.onPick, option)
						else
							Config[row.key] = option.id
						end
						list.Visible = false
						paint()
						pcall(UI.refreshAll)
					end)
				end
			end
			head.MouseButton1Click:Connect(function()
				list.Visible = not list.Visible
				if list.Visible then
					fill()
				end
			end)
			table.insert(refreshers, paint)
		end
		local function optionText(parent, row, order, refreshers)
			local frame = optionRow(parent, s(58), order)
			local name = label({ Position = UDim2.fromOffset(PAD, s(4)), Size = UDim2.new(1, -PAD * 2, 0, s(18)), Text = row.label, TextSize = s(15), TextTruncate = Enum.TextTruncate.AtEnd }, frame)
			local box = make("TextBox", { Position = UDim2.fromOffset(PAD, s(26)), Size = UDim2.new(1, -PAD * 2, 0, s(26)), Text = tostring(Config[row.key] or ""), ClearTextOnFocus = false, FontFace = SANS, TextSize = s(14), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BorderSizePixel = 0 }, frame)
			make("UICorner", { CornerRadius = UDim.new(0, s(4)) }, box)
			make("UIPadding", { PaddingLeft = UDim.new(0, s(6)) }, box)
			box.FocusLost:Connect(function()
				Config[row.key] = box.Text
				pcall(UI.refreshAll)
			end)
			table.insert(refreshers, function()
				if not box:IsFocused() then
					box.Text = tostring(Config[row.key] or "")
				end
				name.TextColor3, box.TextColor3, box.BackgroundColor3 = roles().Font, roles().Font, roles().Background
			end)
		end
		local function optionButton(parent, row, order, refreshers)
			local frame = optionRow(parent, OPT, order)
			local button = label({ Position = UDim2.fromOffset(PAD, s(4)), Size = UDim2.new(1, -PAD * 2, 1, -s(8)), Text = row.label, TextSize = s(14), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, TextTruncate = Enum.TextTruncate.AtEnd }, frame, "TextButton")
			make("UICorner", { CornerRadius = UDim.new(0, s(4)) }, button)
			button.MouseButton1Click:Connect(function()
				local ok, message = pcall(row.action)
				if type(message) == "string" then
					button.Text = message
					task.delay(1.6, function()
						button.Text = row.label
					end)
				end
				pcall(UI.refreshAll)
			end)
			local edge = make("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
			button.TextSize = s(16)
			table.insert(refreshers, function()
				button.BackgroundColor3, button.TextColor3, edge.Color = roles().Main, roles().Font, roles().Outline
			end)
		end
		--- "Target: Players, NPCs / Ignore invisible, behind walls": a summary box that opens its switches.
		local function optionTargets(parent, row, order, refreshers)
			local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order }, parent)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			local top = optionRow(frame, s(66), 0)
			local box = label({ Position = UDim2.fromOffset(PAD - s(2), s(6)), Size = UDim2.new(1, -PAD * 2 + s(4), 1, -s(12)), Text = "", BackgroundTransparency = 0 }, top, "TextButton")
			make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, box)
			local edge = make("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
			local first = label({ Position = UDim2.fromOffset(s(10), s(7)), Size = UDim2.new(1, -s(16), 0, s(22)), Text = "", TextSize = s(17), TextTruncate = Enum.TextTruncate.AtEnd }, box)
			local second = label({ Position = UDim2.fromOffset(s(10), s(30)), Size = UDim2.new(1, -s(16), 0, s(16)), Text = "", TextSize = s(12), TextTruncate = Enum.TextTruncate.AtEnd }, box)
			local inner = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 1 }, frame)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, inner)
			local innerRefresh = {}
			for index, item in ipairs(row.rows) do
				if item.kind == "toggle" then
					optionToggle(inner, item, index, innerRefresh)
				else
					optionDropdown(inner, item, index, innerRefresh)
				end
			end
			local function paint()
				local who, skip = {}, {}
				for _, item in ipairs(row.rows) do
					if item.kind == "toggle" and Config[item.key] == true then
						if item.label == "Players" or item.label == "NPCs" then
							table.insert(who, item.label)
						elseif item.label == "Ignore invisible" then
							table.insert(skip, "invisible")
						elseif item.label == "Ignore behind walls" then
							table.insert(skip, "behind walls")
						end
					end
				end
				first.Text = "Target: " .. (#who > 0 and table.concat(who, ", ") or "None")
				second.Text = #skip > 0 and ("Ignore " .. table.concat(skip, ", ")) or "Ignore none"
				first.TextColor3, second.TextColor3 = roles().Font, roles().Muted:Lerp(roles().Font, 0.45)
				box.BackgroundColor3, edge.Color = roles().Main, roles().Outline
				fire(innerRefresh)
			end
			box.MouseButton1Click:Connect(function()
				inner.Visible = not inner.Visible
				paint()
			end)
			table.insert(refreshers, paint)
		end
		--- Two values on one line (the "from" and "to" of a range), each with its own handle.
		local function optionRange(parent, row, order, refreshers)
			local frame = optionRow(parent, s(62), order)
			local name = label({ Position = UDim2.fromOffset(PAD, s(6)), Size = UDim2.new(0.55, -PAD, 0, s(18)), Text = row.label, TextSize = s(12), TextTruncate = Enum.TextTruncate.AtEnd }, frame)
			local value = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, s(6)), Size = UDim2.new(0.45, 0, 0, s(18)), Text = "", TextSize = s(12), TextXAlignment = Enum.TextXAlignment.Right }, frame)
			local track = label({ Position = UDim2.new(0, PAD, 0, s(32)), Size = UDim2.new(1, -PAD * 2, 0, s(18)), Text = "" }, frame, "TextButton")
			local line = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, s(2)), BorderSizePixel = 0 }, track)
			local fill = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(0, 0, 0, s(2)), BorderSizePixel = 0 }, track)
			local left = label({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(16), s(18)), Text = "\u{25B6}", TextSize = s(17), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Font.fromEnum(Enum.Font.SourceSans) }, track)
			local right = label({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(16), s(18)), Text = "\u{25C0}", TextSize = s(17), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Font.fromEnum(Enum.Font.SourceSans) }, track)
			local low, high, step = row.low.min, row.low.max, row.low.step or 1
			local function share(key)
				return high > low and math.clamp(((tonumber(Config[key]) or low) - low) / (high - low), 0, 1) or 0
			end
			local function show(v)
				local ok, text = pcall(row.low.format or tostring, v)
				return ok and tostring(text) or tostring(v)
			end
			local function paint()
				local a, b = share(row.low.key), share(row.high.key)
				left.Position, right.Position = UDim2.fromScale(a, 0.5), UDim2.fromScale(b, 0.5)
				fill.Position, fill.Size = UDim2.fromScale(a, 0.5), UDim2.new(math.max(b - a, 0), 0, 0, s(2))
				value.Text = show(tonumber(Config[row.low.key]) or low) .. "   \u{2194}   " .. show(tonumber(Config[row.high.key]) or low)
				local soft = roles().Muted:Lerp(roles().Font, 0.45)
				name.TextColor3, value.TextColor3, line.BackgroundColor3 = soft, soft, roles().Outline
				fill.BackgroundColor3, left.TextColor3, right.TextColor3 = roles().Accent, roles().Accent, roles().Accent
			end
			local sliding
			local function setFrom(x)
				local at = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
				if not sliding then
					sliding = math.abs(at - share(row.low.key)) <= math.abs(at - share(row.high.key)) and row.low.key or row.high.key
				end
				local snapped = math.clamp(math.floor((low + at * (high - low)) / step + 0.5) * step, low, high)
				snapped = math.floor(snapped * 1000 + 0.5) / 1000
				if sliding == row.low.key then
					snapped = math.min(snapped, tonumber(Config[row.high.key]) or high)
				else
					snapped = math.max(snapped, tonumber(Config[row.low.key]) or low)
				end
				Config[sliding] = snapped
				paint()
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = nil
					setFrom(input.Position.X)
				end
			end)
			table.insert(B.connections, inputService.InputChanged:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
					setFrom(input.Position.X)
				end
			end))
			table.insert(B.connections, inputService.InputEnded:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = nil
					pcall(UI.refreshAll)
				end
			end))
			table.insert(refreshers, paint)
		end
		--- Puts the rows of a module in the shape the options list draws: target switches become one box,
		-- "X from" + "X to" become one range.
		local TARGET_LABELS = { Players = true, NPCs = true, ["Ignore invisible"] = true, ["Ignore behind walls"] = true, Priority = true }
		local function shapeRows(rows)
			local out, index = {}, 1
			while index <= #rows do
				local row, nextRow = rows[index], rows[index + 1]
				if row.kind == "toggle" and row.label == "Players" and nextRow and nextRow.label == "NPCs" then
					local group = { kind = "targets", rows = {} }
					while rows[index] and TARGET_LABELS[rows[index].label] do
						table.insert(group.rows, rows[index])
						index += 1
					end
					table.insert(out, group)
				elseif row.kind == "slider" and nextRow and nextRow.kind == "slider" and row.label:sub(-5) == " from" and nextRow.label == row.label:sub(1, -6) .. " to" then
					table.insert(out, { kind = "range", label = row.label:sub(1, -6), low = row, high = nextRow })
					index += 2
				else
					table.insert(out, row)
					index += 1
				end
			end
			return out
		end
		local BUILDERS = { toggle = optionToggle, slider = optionSlider, dropdown = optionDropdown, text = optionText, button = optionButton, targets = optionTargets, range = optionRange }
		-- ── the columns ──
		local rows, columns = {}, {}
		local alertToggle
		local PILLS = { HitregAdjuster = "UPDATED", Killaura = "UPDATED", PhasePlace = "NEW" }
		local favorites, binds, binding = {}, {}, nil
		pcall(function()
			favorites = httpService:JSONDecode(Config.V4Favorites ~= "" and Config.V4Favorites or "{}")
			binds = httpService:JSONDecode(Config.V4Binds ~= "" and Config.V4Binds or "{}")
		end)
		local function paintRow(entry)
			local on = Config[entry.key] == true
			entry.row.BackgroundColor3 = on and roles().Accent or roles().Main
			entry.row.BackgroundTransparency = on and 0 or 1
			entry.label.TextColor3 = on and Color3.new(1, 1, 1) or roles().Font
			for _, dot in ipairs(entry.dots:GetChildren()) do
				dot.BackgroundColor3 = on and Color3.new(1, 1, 1) or roles().Muted
			end
			if entry.star then
				local open = entry.hover or (entry.holder ~= nil and entry.holder.Visible)
				entry.star.Visible = open or favorites[entry.name] == true
				entry.star.TextColor3 = favorites[entry.name] and Color3.fromRGB(255, 200, 60) or (on and Color3.fromRGB(150, 190, 180) or roles().Muted)
				entry.bind.Visible = (open or binds[entry.name] ~= nil) and Config.V4BindIcons ~= false
				if binding ~= entry then
					entry.bind.Text = binds[entry.name] and tostring(binds[entry.name]):sub(1, 3) or "\u{25A3}"
				end
				entry.bind.BackgroundColor3 = on and Color3.fromRGB(60, 165, 140) or roles().Outline
				entry.bind.TextColor3 = on and Color3.new(1, 1, 1) or roles().Font
				if entry.pill then
					entry.pill.BackgroundColor3 = on and Color3.fromRGB(60, 165, 140) or roles().Accent
					entry.pill.TextColor3 = Color3.new(1, 1, 1)
				end
			end
		end
		local function openOptions(entry)
			if not entry.holder then
				entry.refreshers = {}
				entry.holder = make("Frame", { Name = entry.name .. " options", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = roles().Main, BackgroundTransparency = 0, BorderSizePixel = 0, LayoutOrder = entry.position * 2 + 1 }, columns[entry.category].body)
				make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, entry.holder)
				make("UIPadding", { PaddingTop = UDim.new(0, s(4)), PaddingBottom = UDim.new(0, s(6)) }, entry.holder)
				local count = 0
				for index, row in ipairs(shapeRows(entry.rows)) do
					local build = BUILDERS[row.kind]
					if build then
						build(entry.holder, row, index, entry.refreshers)
						count += 1
					end
				end
				if count == 0 then
					label({ Size = UDim2.new(1, 0, 0, OPT), Text = string.rep(" ", 5) .. "No options", TextSize = s(14), TextColor3 = roles().Muted }, entry.holder)
				end
				entry.holder.Visible = false
			end
			entry.holder.Visible = not entry.holder.Visible
			if entry.holder.Visible then
				fire(entry.refreshers)
			end
			paintRow(entry)
		end
		-- One line about each module, shown while the pointer rests on its row.
		local TIPS = {
			AimAssist = "Turns your view toward the nearest valid target while you hold a sword.", AutoClicker = "Keeps clicking for as long as you hold the button down.",
			HitregAdjuster = "Changes how your hits are timed when they are sent to the server.", Reach = "Lets your swings, block breaking and placing land from further away.",
			SilentAim = "Sends your shots at the target without moving your view.", SilentAura = "Faces and hits targets near you by itself.",
			Sprint = "Holds sprint for you all the time, including after a respawn.", TriggerBot = "Swings as soon as your crosshair is over a target.", Velocity = "Cuts the knockback you take.",
			AntiFall = "Stops you from dropping into the void.", AntiVoidFlag = "Holds you above the void while the server pulls you back, then sets you on the closest floor.",
			CannonSpeed = "Changes how fast a cannon launches you.", FastBreak = "Shortens the wait between block hits.", Fly = "Lets you fly.", HighJump = "Makes your jump higher.",
			HitBoxes = "Makes enemies bigger targets for your own swings.", InfiniteFly = "Flies without the usual time limit.", InfiniteJump = "Lets you jump again in mid air.",
			KeepSprint = "Keeps your sprint while a speed potion is active.", Killaura = "Hits players around you\nwithout you aiming at them.", Conditions = "When Killaura is allowed to swing.",
			LongJump = "Makes your jump carry further.", NoFall = "Stops fall damage.", NoSlow = "Stops things from slowing you down.", ProjectileAimbot = "Points your shots at the target for you.",
			ProjectileAura = "Fires at people around you.", Speed = "Moves you faster, with several methods to pick from.", Spider = "Climb a wall by walking into it.",
			BedESP = "Shows every bed through walls.", BedPlates = "Shows which blocks cover each bed.", Chams = "Draws players through walls.", CropESP = "Shows crops through walls.",
			ESP = "Draws boxes and labels on players.", FPSBooster = "Removes detail from the game to raise your framerate.", HeadBlockESP = "Shows where a block overhead would stop your head while you build upward.",
			ItemESP = "Shows dropped items through walls.", KitDisplay = "Shows each player's kit during the draft.", KitESP = "Shows kit objects through walls.",
			KitSkinChanger = "Shows any kit skin on your own screen.", Shaders = "Lighting, weather and glow effects.", SkinChanger = "Changes the look of the items and blocks in your hand, on your screen only.",
			StorageESP = "Shows what is inside chests.", AntiSuffocate = "Lifts you out when blocks are placed over you.", AutoGamble = "Opens your lucky crates for you.",
			AutoMatchDodge = "Keeps you on the loading screen so you can leave a match before it counts.", AutoPearl = "Throws a pearl to nearby ground after you have fallen far enough.",
			AutoPearlAggro = "Throws your pearl after an enemy's, to where theirs will land.", AutoQueue = "Queues again once the match is over.", AutoShoot = "Fires your bow when a shot would land.",
			AutoVoidDrop = "Drops your resources when you fall into the void, so your team can take them.", CheatDetector = "Watches other players and reports the ones that are cheating.",
			Clutch = "Places blocks under you to save you from the void or a deadly fall.", DeviceSpoofer = "Changes the device the server thinks you play on.", FakeLag = "Makes you look laggy to the server.",
			InfiniteKrystal = "Keeps Krystal's skating speed at its top.", KitExtender = "Pushes kit movement abilities past their normal reach.", MatchHistoryViewer = "Opens the match history window.",
			NickHider = "Hides your name on your own screen.", PickUpRange = "Picks up items from further away.", Scaffold = "Places blocks under you as you walk.",
			SetEmote = "Plays the chosen emote in the lobby.", StaffDetector = "Warns you when game staff are in your match.", StunDisabler = "Stops lassos, debuffs and traps from taking control of you.",
			["Anti-AFK"] = "Keeps you from being kicked for standing still.", AutoTool = "Switches to the right tool for the block you break.", BedAssist = "Helps you break beds.",
			BedProtector = "Builds cover around your bed, or fills the holes in it.", ["Block-In"] = "Walls you in with blocks.", ChestSteal = "Takes items from chests near you.",
			CrosshairPlace = "On mobile: the Auto Bridge button places where your crosshair points.", FastProxPrompt = "Shortens how long a prompt has to be held.",
			Freecam = "Moves the camera freely while your character stays put. WASD to move, E and Q for up and down.", KitSpy = "Tells you what enemy kits are doing.",
			Nuker = "Breaks the blocks around you.", PhaseMine = "Lets you mine through opponents.", PhasePlace = "Lets you place blocks through opponents.", PromptExtender = "Lets you use prompts from further away.",
			ArmorSwitch = "Takes your armor off and puts it back on, for baiting.", AutoBank = "Moves resources to and from your personal chest.", AutoBuy = "Buys items when you come near the shop.",
			AutoChestSplit = "Puts your share of items in your personal chest when you stand at one.", AutoConsume = "Eats and drinks your items when they are needed.", AutoFish = "Fishes for you with a fishing rod.",
			AutoHotbar = "Keeps your hotbar arranged the way you set.", AutoSteal = "Empties enemy team crates into your personal chest.", FastConsume = "Makes eating and drinking quicker.",
			BedAlarm = "Tells you when an enemy is near your bed.", BedBreakEffect = "Changes the effect shown when a bed breaks.", BlockOverlay = "Changes the outline on the block you look at.",
			Clock = "Shows the real time of day.", Compass = "Shows which way you face.", Coords = "Shows your position.", CrossHair = "Replaces the first person crosshair.",
			DamageIndicator = "Changes how damage numbers look.", FFlagEditor = "Changes engine settings.", FOV = "Changes how wide the camera sees.", FPS = "Shows your framerate.",
			FPSUnlocker = "Lifts the framerate cap.", HitColor = "Changes the color players flash when hit.", HitFix = "Makes your hits register more reliably.",
			Keystrokes = "Shows your movement keys, mouse buttons and clicks per second.", Memory = "Shows how much memory Roblox is using.", MotionBlur = "Blurs the picture when you turn the camera.",
			NoClickDelay = "Removes the game's limit on how fast you can swing.", Ping = "Shows your connection delay to the server.", PotionStatus = "Shows your active effects.",
			ReachDisplay = "Shows how far away the last player you hit was.", Speedmeter = "Shows your speed in studs.", TimeChanger = "Changes the time of day on your screen.",
			ViewModel = "Moves, resizes and restyles your first person hand.", WinEffect = "Lets you pick the win effect you see.", DaveyAim = "Aims a nearby cannon where you point and launches you to a safe spot.",
		}
		local tipFrame = make("Frame", { Name = "Tip", AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = Color3.fromRGB(22, 21, 22), BorderSizePixel = 0, Visible = false, ZIndex = 50, AnchorPoint = Vector2.new(0.5, 0) }, screen)
		make("UICorner", { CornerRadius = UDim.new(0, s(7)) }, tipFrame)
		make("UIPadding", { PaddingLeft = UDim.new(0, s(10)), PaddingRight = UDim.new(0, s(10)), PaddingTop = UDim.new(0, s(6)), PaddingBottom = UDim.new(0, s(7)) }, tipFrame)
		local tipText = label({ AutomaticSize = Enum.AutomaticSize.XY, Text = "", TextSize = s(14), TextColor3 = Color3.fromRGB(205, 205, 205), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 51 }, tipFrame)
		make("UISizeConstraint", { MaxSize = Vector2.new(s(240), 400) }, tipText)
		tipText.TextWrapped = true
		local tipOwner
		local function tipFor(entry)
			if TIPS[entry.name] then
				return TIPS[entry.name]
			end
			if entry.category == "Kits" then
				local kit = entry.name:gsub("^Auto", ""):gsub("(%l)(%u)", "%1 %2")
				return "Uses the " .. kit .. " kit's abilities for you, only while you have that kit."
			end
		end
		local function hoverTip(button, entry)
			button.MouseEnter:Connect(function()
				local text = Config.V4Tips ~= false and tipFor(entry) or nil
				if text then
					tipOwner = button
					tipText.Text = text
					tipFrame.Position = UDim2.fromOffset(button.AbsolutePosition.X + button.AbsoluteSize.X / 2, button.AbsolutePosition.Y + game:GetService("GuiService"):GetGuiInset().Y + button.AbsoluteSize.Y - s(10))
					tipFrame.Visible = true
				end
			end)
			button.MouseLeave:Connect(function()
				if tipOwner == button then
					tipFrame.Visible = false
				end
			end)
		end
		local NAMES = { ["World (match)"] = "World" }
		local TOP, FIRST = s(77), s(8) + WIDTH + s(13)
		local columnX, columnY, wrapped = FIRST, TOP, false
		for index, category in ipairs(order) do
			if columnX + WIDTH > view.X and index > 1 then
				-- no room left on the first line: these start closed (their row in the main window opens them)
				columnX, columnY, wrapped = FIRST + WIDTH + GAP, TOP + HEAD + ROW * 4, true
			end
			local frame, body = window(category, columnX, columnY, NAMES[category] or category, wrapped)
			columnX += WIDTH + GAP
			columns[category] = { frame = frame, body = body }
			for position, entry in ipairs(byCategory[category]) do
				entry.position = position
				local row = label({ Name = entry.name, Size = UDim2.new(1, 0, 0, ROW), Text = "", BackgroundColor3 = roles().Main, LayoutOrder = position * 2 }, body, "TextButton")
				entry.row = row
				entry.label = label({ Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(1, -PAD - s(40), 1, 0), Text = entry.name, TextTruncate = Enum.TextTruncate.AtEnd }, row)
				make("Frame", { Name = "Divider", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(48, 48, 48), BackgroundTransparency = 0.52, BorderSizePixel = 0 }, row)
				entry.dots = label({ Name = "Dots", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(s(40), ROW), Text = "" }, row, "TextButton")
				for dot = -1, 1 do
					local mark = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, dot * s(8)), Size = UDim2.fromOffset(s(4), s(4)), BorderSizePixel = 0, BackgroundColor3 = roles().Muted }, entry.dots)
					make("UICorner", { CornerRadius = UDim.new(1, 0) }, mark)
				end
				hoverTip(row, entry)
				entry.extras = make("Frame", { Name = "Extras", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -s(40), 0.5, 0), Size = UDim2.fromOffset(0, s(24)), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1 }, row)
				make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, s(6)) }, entry.extras)
				entry.star = label({ Name = "Star", Size = UDim2.fromOffset(s(22), s(24)), Text = "\u{2605}", TextSize = s(22), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Font.fromEnum(Enum.Font.SourceSans), LayoutOrder = 1, Visible = false }, entry.extras, "TextButton")
				if PILLS[entry.name] then
					entry.pill = label({ Name = "Pill", Size = UDim2.fromOffset(s(PILLS[entry.name] == "NEW" and 46 or 78), s(22)), Text = PILLS[entry.name], TextSize = s(13), FontFace = SANS_BOLD, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, LayoutOrder = 2 }, entry.extras)
					make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, entry.pill)
				end
				entry.bind = label({ Name = "Bind", Size = UDim2.fromOffset(s(24), s(22)), Text = "", TextSize = s(12), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, LayoutOrder = 3, Visible = false }, entry.extras, "TextButton")
				make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, entry.bind)
				entry.star.MouseButton1Click:Connect(function()
					favorites[entry.name] = not favorites[entry.name] or nil
					Config.V4Favorites = httpService:JSONEncode(favorites)
					paintRow(entry)
				end)
				entry.bind.MouseButton1Click:Connect(function()
					entry.bind.Text = "..."
					binding = entry
				end)
				row.MouseEnter:Connect(function()
					entry.hover = true
					paintRow(entry)
				end)
				row.MouseLeave:Connect(function()
					entry.hover = false
					paintRow(entry)
				end)
				row.MouseButton1Click:Connect(function()
					Config[entry.key] = not (Config[entry.key] == true)
					paintRow(entry)
					if alertToggle then
						alertToggle(entry)
					end
					pcall(UI.refreshAll)
				end)
				entry.dots.MouseButton1Click:Connect(function()
					openOptions(entry)
				end)
				row.MouseButton2Click:Connect(function()
					openOptions(entry)
				end)
				table.insert(rows, entry)
				paintRow(entry)
			end
		end
		-- ── the main window ──
		local main, mainBody, mainHeader, mainCaption = window("Main", s(8), TOP, "Potent")
		mainCaption.FontFace, mainCaption.TextSize = SANS_BOLD, s(22)
		do
			-- the hub's own logo in place of the name, where the executor can show it
			local image, wide, high = UI.logo("logo")
			if image then
				local tall = s(30)
				make("ImageLabel", { Name = "Logo", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, PAD, 0.5, 0), Size = UDim2.fromOffset(math.floor(tall * wide / high + 0.5), tall), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, mainHeader)
				mainCaption.Text = ""
			else
				mainCaption.Text = "Potent Hub"
			end
		end
		mainHeader.Fold.Visible = false
		local gear = label({ Name = "Gear", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD, 0.5, 0), Size = UDim2.fromOffset(s(22), s(22)), Text = "" }, mainHeader, "TextButton")
		local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(14), s(14)), BackgroundTransparency = 1 }, gear)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
		local ringLine = make("UIStroke", { Thickness = s(3), Color = roles().Muted }, ring)
		local searchBar = make("Frame", { Name = "SearchBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, s(120), 0, s(16)), Size = UDim2.fromOffset(WIDTH, HEAD), BackgroundColor3 = roles().Background, BorderSizePixel = 0 }, screen)
		make("UICorner", { CornerRadius = UDim.new(0, s(6)) }, searchBar)
		do
			local image, wide, high = UI.logo("mark")
			if image then
				local tall = s(22)
				make("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, s(12), 0.5, 0), Size = UDim2.fromOffset(math.floor(tall * wide / high + 0.5), tall), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, searchBar)
			end
		end
		local search = make("TextBox", { Name = "Search", Position = UDim2.fromOffset(s(46), 0), Size = UDim2.new(1, -s(86), 1, 0), Text = "", PlaceholderText = "", ClearTextOnFocus = false, FontFace = SANS, TextSize = s(16), BorderSizePixel = 0, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left }, searchBar)
		local glass = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -s(16), 0.5, -s(1)), Size = UDim2.fromOffset(s(13), s(13)), BackgroundTransparency = 1 }, searchBar)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, glass)
		local glassLine = make("UIStroke", { Thickness = s(2), Color = roles().Muted }, glass)
		local glassHandle = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, s(2), 1, s(2)), Size = UDim2.fromOffset(s(7), s(2)), Rotation = 45, BorderSizePixel = 0, BackgroundColor3 = roles().Muted }, glass)
		local categoryButtons, homeParts = {}, {}
		local STRIP = { Legit = true }
		for index, category in ipairs(order) do
			if STRIP[category] then
				continue
			end
			local button = label({ Name = category, Size = UDim2.new(1, 0, 0, ROW), Text = "", LayoutOrder = index }, mainBody, "TextButton")
			local caption = label({ Position = UDim2.fromOffset(PAD + s(34), 0), Size = UDim2.new(1, -PAD * 2 - s(50), 1, 0), Text = NAMES[category] or category, TextSize = s(16) }, button)
			local arrow = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, 0), Size = UDim2.fromOffset(s(16), ROW), Text = ">", TextSize = s(15), TextXAlignment = Enum.TextXAlignment.Center }, button)
			arrowHead(arrow)
			local mark = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, PAD + s(4), 0.5, 0), Size = UDim2.fromOffset(s(14), s(14)), BorderSizePixel = 0 }, button)
			make("UICorner", { CornerRadius = UDim.new(0, s(3)) }, mark)
			mark:Destroy()
			categoryButtons[category] = { caption = caption, arrow = arrow, glyph = glyph(button, category, PAD + s(2)), button = button }
			table.insert(homeParts, button)
			button.MouseButton1Click:Connect(function()
				local frame = columns[category].frame
				frame.Visible = not frame.Visible
				remember(category, "hidden", not frame.Visible)
			end)
			table.insert(repaint, function()
				button.BackgroundColor3 = Color3.fromRGB(31, 30, 31)
			end)
			button.BackgroundTransparency, button.BackgroundColor3 = 0, Color3.fromRGB(31, 30, 31)
		end
		local divider = make("Frame", { Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, LayoutOrder = 100 }, mainBody)
		local misc = label({ Size = UDim2.new(1, 0, 0, s(34)), Text = string.rep(" ", 5) .. "MISC", TextSize = s(10), BackgroundTransparency = 0, BackgroundColor3 = roles().Background, LayoutOrder = 101 }, mainBody)
		local profileRow = label({ Name = "Profiles", Size = UDim2.new(1, 0, 0, ROW), Text = "", LayoutOrder = 102 }, mainBody, "TextButton")
		local profileCaption = label({ Position = UDim2.fromOffset(PAD + s(8), 0), Size = UDim2.new(0.5, 0, 1, 0), Text = "Profiles", TextSize = s(16) }, profileRow)
		local profilePill = label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD - s(22), 0.5, 0), Size = UDim2.fromOffset(s(86), s(30)), Text = "", TextSize = s(13), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, TextTruncate = Enum.TextTruncate.AtEnd }, profileRow)
		make("UICorner", { CornerRadius = UDim.new(0, s(6)) }, profilePill)
		local profileArrow = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, 0), Size = UDim2.fromOffset(s(16), ROW), Text = ">", TextSize = s(15), TextXAlignment = Enum.TextXAlignment.Center }, profileRow)
		for _, part in ipairs({ divider, misc, profileRow }) do
			table.insert(homeParts, part)
		end
		local strip = make("Frame", { Name = "Strip", Size = UDim2.new(1, 0, 0, s(58)), BackgroundColor3 = roles().Main, BorderSizePixel = 0, LayoutOrder = 103 }, mainBody)
		make("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(48, 48, 48), BackgroundTransparency = 0.4, BorderSizePixel = 0 }, strip)
		local favOnly = false
		local applyFilter
		local starButton = label({ Name = "Favorites", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD - s(30), 0.5, 0), Size = UDim2.fromOffset(s(24), s(24)), Text = "\u{2605}", TextSize = s(19), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Font.fromEnum(Enum.Font.SourceSans) }, strip, "TextButton")
		local legitButton = label({ Name = "Legit", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD + s(2), 0.5, 0), Size = UDim2.fromOffset(s(24), s(24)), Text = "" }, strip, "TextButton")
		local legitGlyph = glyph(legitButton, "Legit", s(3))
		legitButton.MouseButton1Click:Connect(function()
			if columns.Legit then
				local frame = columns.Legit.frame
				frame.Visible = not frame.Visible
				remember("Legit", "hidden", not frame.Visible)
			end
		end)
		starButton.MouseButton1Click:Connect(function()
			favOnly = not favOnly
			applyFilter()
		end)
		arrowHead(profileArrow)
		-- ── profiles: named copies of every setting ──
		local PROFILE_FOLDER = "BedWars/profiles"
		local function profilePath(name)
			return PROFILE_FOLDER .. "/" .. name:gsub("[^%w _%-]", "_") .. ".json"
		end
		local function snapshot()
			local copy = {}
			for key, value in pairs(Config) do
				local kind = type(value)
				if type(key) == "string" and (kind == "string" or kind == "number" or kind == "boolean") and key ~= "Profile" and key ~= "V4Windows" and key ~= "MenuStyle" then
					copy[key] = value
				end
			end
			return copy
		end
		local function saveProfile(name)
			pcall(function()
				if not isfolder("BedWars") then
					makefolder("BedWars")
				end
				if not isfolder(PROFILE_FOLDER) then
					makefolder(PROFILE_FOLDER)
				end
				writefile(profilePath(name), httpService:JSONEncode(snapshot()))
			end)
		end
		local function profileNames()
			local names = {}
			pcall(function()
				for _, path in ipairs(listfiles(PROFILE_FOLDER)) do
					local name = path:match("([^/\\]+)%.json$")
					if name then
						table.insert(names, name)
					end
				end
			end)
			table.sort(names, function(a, b)
				return a:lower() < b:lower()
			end)
			return names
		end
		local profiles, profileBody = window("Profiles", (saved.Combat and saved.Combat.x) or FIRST, TOP + HEAD + ROW * 9 + s(14), "Profiles")
		local newRow = make("Frame", { Size = UDim2.new(1, 0, 0, ROW), BackgroundTransparency = 1, LayoutOrder = 0 }, profileBody)
		local newName = make("TextBox", { Position = UDim2.fromOffset(PAD, s(6)), Size = UDim2.new(1, -PAD * 2, 1, -s(12)), Text = "", PlaceholderText = "Type name", ClearTextOnFocus = false, FontFace = SANS, TextSize = s(16), BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left }, newRow)
		make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, newName)
		make("UIPadding", { PaddingLeft = UDim.new(0, s(10)) }, newName)
		local plus = label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD - s(6), 0.5, 0), Size = UDim2.fromOffset(s(24), s(24)), Text = "+", TextSize = s(20), TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0 }, newRow, "TextButton")
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, plus)
		local profileRows = {}
		local drawProfiles
		local function loadProfile(name)
			local ok, data = pcall(function()
				return httpService:JSONDecode(readfile(profilePath(name)))
			end)
			if not (ok and type(data) == "table") then
				return false
			end
			-- what is running now is saved under its own name first, so nothing is lost by switching
			saveProfile(tostring(Config.Profile or "default"))
			for key, value in pairs(data) do
				Config[key] = value
			end
			Config.Profile = name
			pcall(UI.refreshAll)
			for _, entry in ipairs(rows) do
				paintRow(entry)
				if entry.refreshers then
					fire(entry.refreshers)
				end
			end
			drawProfiles()
			BW.state.profileLoads = (BW.state.profileLoads or 0) + 1
			return true
		end
		BW.loadProfile, BW.saveProfile, BW.profileNames = loadProfile, saveProfile, profileNames
		function drawProfiles()
			for _, row in ipairs(profileRows) do
				row:Destroy()
			end
			table.clear(profileRows)
			local active = tostring(Config.Profile or "default")
			for index, name in ipairs(profileNames()) do
				local isActive = name == active
				local holder = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = index }, profileBody)
				make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, holder)
				local inner = make("Frame", { Size = UDim2.new(1, 0, 0, ROW), BackgroundTransparency = 1, LayoutOrder = 0 }, holder)
				local row = label({ Position = UDim2.fromOffset(PAD, s(4)), Size = UDim2.new(1, -PAD * 2, 1, -s(8)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = isActive and roles().Accent or Color3.fromRGB(31, 30, 31) }, inner, "TextButton")
				make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, row)
				label({ Position = UDim2.fromOffset(s(12), 0), Size = UDim2.new(1, -s(46), 1, 0), Text = name, TextSize = s(16), TextColor3 = isActive and Color3.new(1, 1, 1) or roles().Muted, TextTruncate = Enum.TextTruncate.AtEnd }, row)
				local dots = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(s(34), ROW - s(8)), Text = "" }, row, "TextButton")
				for dot = -1, 1 do
					local mark = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, dot * s(7)), Size = UDim2.fromOffset(s(3), s(3)), BorderSizePixel = 0, BackgroundColor3 = isActive and Color3.new(1, 1, 1) or roles().Muted }, dots)
					make("UICorner", { CornerRadius = UDim.new(1, 0) }, mark)
				end
				local menu = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 1 }, holder)
				make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, menu)
				local save = label({ Size = UDim2.new(1, 0, 0, s(30)), Text = string.rep(" ", 8) .. "Save current settings here", TextSize = s(13), LayoutOrder = 0 }, menu, "TextButton")
				local remove = label({ Size = UDim2.new(1, 0, 0, s(30)), Text = string.rep(" ", 8) .. "Delete", TextSize = s(13), LayoutOrder = 1 }, menu, "TextButton")
				row.MouseButton1Click:Connect(function()
					loadProfile(name)
				end)
				dots.MouseButton1Click:Connect(function()
					menu.Visible = not menu.Visible
				end)
				save.MouseButton1Click:Connect(function()
					saveProfile(name)
					menu.Visible = false
				end)
				remove.MouseButton1Click:Connect(function()
					if name ~= active then
						pcall(delfile, profilePath(name))
						drawProfiles()
					end
				end)
				table.insert(profileRows, holder)
			end
			profilePill.Text = active
		end
		plus.MouseButton1Click:Connect(function()
			local name = newName.Text:gsub("^%s+", ""):gsub("%s+$", "")
			if name ~= "" then
				saveProfile(name)
				Config.Profile = name
				newName.Text = ""
				drawProfiles()
			end
		end)
		if #profileNames() == 0 then
			saveProfile(tostring(Config.Profile or "default"))
		end
		-- Three profiles come with the hub. Each is written once; after that it is the person's own file.
		--@PROFILES_BEGIN@
		local BUILTIN = {
			["Legit"] = [==[{"BwAim":true,"BwAimAngle":45,"BwAimArea":"Closest","BwAimBlockBreak":true,"BwAimClick":true,"BwAimDistance":16,"BwAimInvisible":true,"BwAimMilo":true,"BwAimMode":"Simple","BwAimMouse":true,"BwAimNpcs":true,"BwAimPlayers":true,"BwAimProjectileRange":200,"BwAimProjectiles":false,"BwAimShake":8,"BwAimShowAim":false,"BwAimShowHue":0,"BwAimSmooth":3,"BwAimSpeedMax":5,"BwAimSpeedMin":3,"BwAimStrafe":false,"BwAimTarget":"Angle","BwAimTargetPriority":"Players","BwAimWalls":true,"BwAntiAfk":false,"BwAntiFall":false,"BwAntiFallHue":0,"BwAntiFallMaterial":"ForceField","BwAntiFallMode":"Desync","BwAntiFallSat":1,"BwAntiFallShow":true,"BwAntiFallShowHue":0,"BwAntiFallShowSat":0,"BwAntiSuffocate":false,"BwAntiVoidFlag":false,"BwArmorSwitch":false,"BwArmorSwitchInvisible":false,"BwArmorSwitchMode":"Toggle","BwArmorSwitchNpcs":true,"BwArmorSwitchPlayers":true,"BwArmorSwitchRange":30,"BwArmorSwitchTargetPriority":"Players","BwArmorSwitchWalls":false,"BwAura":false,"BwAuraAimSpeed":6,"BwAuraAirMax":100,"BwAuraAirMin":100,"BwAuraAngle":180,"BwAuraAttackHue":0,"BwAuraAttackSat":1,"BwAuraDynamic":true,"BwAuraExtra":3,"BwAuraInvisible":false,"BwAuraItems":false,"BwAuraMouse":false,"BwAuraNpcs":true,"BwAuraPerspective":"Dynamic","BwAuraPlayers":true,"BwAuraShow":true,"BwAuraShowAim":false,"BwAuraSilent":true,"BwAuraSwing":0.42,"BwAuraSwingOnly":false,"BwAuraTarget":"Health","BwAuraTargetHue":1,"BwAuraTargetPriority":"Players","BwAuraWalls":false,"BwAutoBank":false,"BwAutoBankDisplay":true,"BwAutoBankItems":"emerald, diamond, iron","BwAutoBankRange":19,"BwAutoBankWithdraw":false,"BwAutoBuy":false,"BwAutoBuyArmor":true,"BwAutoBuyAxe":false,"BwAutoBuyGui":false,"BwAutoBuyItems":"","BwAutoBuyOnlyBedwars":true,"BwAutoBuyPickaxe":false,"BwAutoBuySmart":true,"BwAutoBuySword":false,"BwAutoBuyUpgrades":true,"BwAutoConsume":false,"BwAutoConsumeApple":true,"BwAutoConsumeHealth":60,"BwAutoConsumeMushroomDelay":0.1,"BwAutoConsumeMushroomDizzy":false,"BwAutoConsumeMushroomRange":10,"BwAutoConsumeMushrooms":false,"BwAutoConsumeShield":true,"BwAutoConsumeSpeed":true,"BwAutoDavey":true,"BwAutoDaveyBreak":true,"BwAutoDaveyItems":false,"BwAutoDaveyJump":true,"BwAutoDaveyLegit":true,"BwAutoFish":false,"BwAutoFishBlacklist":"iron","BwAutoFishCast":false,"BwAutoFishClicksHigh":13,"BwAutoFishClicksLow":8,"BwAutoFishDelayHigh":0.9,"BwAutoFishDelayLow":0.1,"BwAutoFishGui":false,"BwAutoFishMinigame":true,"BwAutoFishMode":"Instant","BwAutoFishReactHigh":0.19,"BwAutoFishReactLow":0.06,"BwAutoFishShow":false,"BwAutoGamble":false,"BwAutoHotbar":false,"BwAutoHotbarClear":false,"BwAutoHotbarMode":"Toggle","BwAutoPearl":true,"BwAutoPearlBack":true,"BwAutoPearlBackHigh":0.3,"BwAutoPearlBackLow":0.15,"BwAutoPearlCheck":true,"BwAutoPearlDelayHigh":0,"BwAutoPearlDelayLow":0,"BwAutoPearlHeld":false,"BwAutoPearlLegit":true,"BwAutoPearlWait":true,"BwAutoQueue":false,"BwAutoQueueDelay":0,"BwAutoQueueRandom":false,"BwAutoShoot":false,"BwAutoShootChargeHigh":0.75,"BwAutoShootChargeLow":0.25,"BwAutoShootFov":360,"BwAutoShootFrosty":false,"BwAutoShootInvisible":false,"BwAutoShootKit":false,"BwAutoShootNpcs":false,"BwAutoShootPlayers":true,"BwAutoShootProjectiles":"arrow, snowball","BwAutoShootRateHigh":0.12,"BwAutoShootRateLow":0.05,"BwAutoShootSwitchHigh":0.04,"BwAutoShootSwitchLow":0.02,"BwAutoShootTargetPriority":"Players","BwAutoShootWalls":true,"BwAutoSteal":false,"BwAutoStealDelay":0.2,"BwAutoStealGui":true,"BwAutoStealRange":12,"BwAutoTool":true,"BwAutoToolBack":false,"BwAutoToolMode":"Break","BwBedAlarm":true,"BwBedAlarmHighlight":true,"BwBedAlarmPearl":true,"BwBedAlarmRange":70,"BwBedAlarmVolume":1.4,"BwBedAssist":false,"BwBedAssistAimHue":0,"BwBedAssistAngle":60,"BwBedAssistBed":true,"BwBedAssistMine":true,"BwBedAssistPath":true,"BwBedAssistRange":18,"BwBedAssistShowAim":false,"BwBedAssistSpeed":7,"BwBedAssistTools":true,"BwBedBreakEffect":false,"BwBedBreakEffectName":"Bat-Splode","BwBedEsp":true,"BwBedEspBackground":true,"BwBedEspBar":true,"BwBedEspBarWidth":2,"BwBedEspBox":true,"BwBedEspDistance":true,"BwBedEspDistanceCheck":false,"BwBedEspDistanceHue":0,"BwBedEspDistanceSat":0,"BwBedEspDistanceScale":1,"BwBedEspHealth":false,"BwBedEspHealthScale":1,"BwBedEspHideOwn":true,"BwBedEspMaxDistance":250,"BwBedEspName":true,"BwBedEspNameScale":1,"BwBedEspScale":1,"BwBedEspTeamColor":true,"BwBedEspThickness":1,"BwBedPlates":false,"BwBedPlatesBackground":true,"BwBedPlatesCountHue":0,"BwBedPlatesCountSat":0,"BwBedPlatesHideOwn":false,"BwBedPlatesLayers":true,"BwBedPlatesScale":1,"BwBedProtector":false,"BwBedProtectorAutoLayer":false,"BwBedProtectorBlacklist":"siege_tnt, tnt","BwBedProtectorLayers":2,"BwBedProtectorMode":"Build","BwBedProtectorRadius":15,"BwBedProtectorRange":15,"BwBedProtectorStrongest":false,"BwBedProtectorSwitch":false,"BwBedProtectorTrigger":"Toggle","BwBedProtectorWhitelist":"wool, obsidian","BwBedProtectorWool":false,"BwBlockIn":false,"BwBlockInBedCheck":false,"BwBlockInBlacklist":"cannon, siege_tnt, tnt","BwBlockInCenter":true,"BwBlockInMode":"On bind","BwBlockInPatch":false,"BwBlockInPlacement":"Legit","BwBlockInPriority":"Lowest cost","BwBlockInReturn":true,"BwBlockInSwitch":true,"BwBlockInWool":false,"BwBlockOverlay":false,"BwBlockOverlayAnimate":true,"BwBlockOverlayFillHue":0,"BwBlockOverlayFillSat":0,"BwBlockOverlayOutlineHue":0,"BwBlockOverlayOutlineSat":0,"BwBlockOverlayThickness":0.04,"BwCannon":false,"BwCannonSpeed":200,"BwChams":false,"BwChamsFill":true,"BwChamsFillAlpha":50,"BwChamsModelAlpha":0,"BwChamsModelDistance":250,"BwChamsModelPlayers":6,"BwChamsOutline":true,"BwChamsOutlineAlpha":0,"BwChamsStyle":"X-Ray","BwChamsTeam":true,"BwChamsVisible":false,"BwChamsWalls":true,"BwCheatAntiFall":true,"BwCheatDetector":false,"BwCheatDevice":true,"BwCheatFly":true,"BwCheatSpeed":true,"BwCheatStrictness":"Lenient","BwChestSplit":false,"BwChestSplitDelay":0.5,"BwChestSplitEnemy":true,"BwChestSplitItems":"diamond, emerald","BwChestSplitMinimum":1,"BwChestSplitRange":18,"BwChestSteal":false,"BwChestStealAnimTime":0.08,"BwChestStealAnimate":true,"BwChestStealFillHue":0,"BwChestStealFillSat":0,"BwChestStealGui":true,"BwChestStealLegit":true,"BwChestStealOutlineHue":0,"BwChestStealRange":12,"BwChestStealSkywars":true,"BwChestStealTeam":true,"BwClicker":true,"BwClickerBlacklist":"","BwClickerBuyMax":40,"BwClickerBuyMin":20,"BwClickerPlace":true,"BwClickerPlaceMax":12,"BwClickerPlaceMin":8,"BwClickerShop":false,"BwClickerShopDelay":0.05,"BwClickerSwingMax":9,"BwClickerSwingMin":7,"BwClickerSword":true,"BwClickerWool":false,"BwClock":false,"BwClockDate":true,"BwClockType":"Analog","BwClutch":false,"BwClutchBlocks":5,"BwClutchCount":false,"BwClutchFail":100,"BwClutchFar":false,"BwClutchLethal":true,"BwClutchLimit":false,"BwClutchMax":4,"BwClutchMove":0,"BwClutchReset":true,"BwClutchResetDelay":3,"BwClutchReturn":true,"BwClutchReturnDelay":3,"BwClutchSilent":true,"BwClutchSpeed":15,"BwClutchStairs":true,"BwCompass":false,"BwCoords":false,"BwCoordsType":"Horizontal","BwCropEsp":false,"BwCropEspAlpha":0.5,"BwCropEspScale":1,"BwCrossHair":false,"BwCrossHairDot":0,"BwCrossHairGap":4,"BwCrossHairImage":"PC","BwCrossHairImageId":"","BwCrossHairLength":8,"BwCrossHairMode":"Custom","BwCrossHairMouse":false,"BwCrossHairOutline":true,"BwCrossHairOutlineHue":0,"BwCrossHairOutlineSat":1,"BwCrossHairRotation":0,"BwCrossHairT":false,"BwCrosshairPlace":false,"BwCrosshairPlaceFallback":false,"BwCrosshairPlacePreview":true,"BwDamageIndicator":false,"BwDamageIndicatorHold":0.4,"BwDamageIndicatorHue":0,"BwDamageIndicatorOutline":true,"BwDamageIndicatorSize":28,"BwDaveyAim":false,"BwDaveyAimAssist":true,"BwDaveyAimFrom":"Mouse","BwDaveyAimKit":true,"BwDaveyAimLaunch":true,"BwDaveyAimMode":"Blatant","BwDaveyAimPlace":true,"BwDaveyAimRange":10,"BwDaveyAimSafe":true,"BwDaveyAimShow":true,"BwDaveyAimSwitch":true,"BwDeviceSpoofer":false,"BwDeviceSpooferDevice":"Mobile","BwEsp":true,"BwEspBackAlpha":0.6,"BwEspBackground":true,"BwEspBox":true,"BwEspBoxHue":0,"BwEspBoxSat":0,"BwEspBoxStyle":"Corners","BwEspBoxThickness":1,"BwEspDevice":false,"BwEspDisplayName":true,"BwEspDistance":true,"BwEspDistanceCheck":false,"BwEspEnchant":false,"BwEspEquipment":false,"BwEspFilled":false,"BwEspHealth":false,"BwEspHealthBar":true,"BwEspHealthBarWidth":2,"BwEspHealthScale":1,"BwEspHeld":true,"BwEspHighlightHue":1,"BwEspIconScale":1,"BwEspInline":true,"BwEspInventory":false,"BwEspInventoryItems":"fireball, glue_projectile, telepearl, tnt","BwEspInvisible":false,"BwEspMaxDistance":250,"BwEspMode":"2D","BwEspName":true,"BwEspRank":false,"BwEspScale":1,"BwEspSelf":false,"BwEspStyle":"Modern","BwEspTransparency":0.5,"BwEspWalls":false,"BwFFlagEditor":false,"BwFFlags":"","BwFakeLag":false,"BwFakeLagBar":true,"BwFakeLagGhost":true,"BwFakeLagHigh":400,"BwFakeLagHue":0,"BwFakeLagLow":250,"BwFakeLagMode":"Dynamic","BwFastBreak":false,"BwFastBreakBed":false,"BwFastBreakHive":false,"BwFastBreakList":"","BwFastBreakSpeed":0.25,"BwFastBreakUseList":false,"BwFastConsume":false,"BwFastConsumeTicks":0,"BwFastPrompt":false,"BwFastPromptMode":"Signal","BwFastPromptModifier":50,"BwFly":false,"BwFlyBar":true,"BwFlySpeed":23,"BwFlyTpDown":true,"BwFlyVertical":50,"BwFlyWall":true,"BwFov":false,"BwFps":true,"BwFpsAccessories":false,"BwFpsBooster":false,"BwFpsClouds":true,"BwFpsCompat":true,"BwFpsCosmetics":true,"BwFpsExplosions":true,"BwFpsFreeze":false,"BwFpsGrass":true,"BwFpsKillEffects":false,"BwFpsLights":true,"BwFpsNametags":false,"BwFpsParticles":true,"BwFpsPost":true,"BwFpsQuality":true,"BwFpsReflections":true,"BwFpsShadows":true,"BwFpsUnlocker":false,"BwFpsVisualizer":false,"BwFpsWater":true,"BwFreecam":false,"BwFreecamSpeed":50,"BwHeadBlock":false,"BwHeadBlockCeiling":true,"BwHeadBlockHeight":4,"BwHeadBlockHue":0,"BwHeadBlockMargin":true,"BwHeadBlockRange":5,"BwHeadBlockWalls":true,"BwHighJump":false,"BwHighJumpMode":"Impulse","BwHighJumpOnce":true,"BwHighJumpVelocity":50,"BwHitBoxes":false,"BwHitBoxesExpand":14.4,"BwHitBoxesMode":"Sword","BwHitBoxesShow":false,"BwHitColor":false,"BwHitFix":true,"BwHitreg":false,"BwHitregRate":35,"BwInfFly":false,"BwInfFlyDistance":true,"BwInfFlySpeed":50,"BwInfJump":false,"BwItemEsp":true,"BwItemEspAllowed":"emerald, diamond, iron","BwItemEspAmount":true,"BwItemEspBackground":false,"BwItemEspBoxHue":0,"BwItemEspBoxSat":0,"BwItemEspBoxStyle":"Corners","BwItemEspBoxThickness":1,"BwItemEspBoxes":false,"BwItemEspDistance":true,"BwItemEspDistanceHue":0,"BwItemEspDistanceSat":0,"BwItemEspHives":false,"BwItemEspIcons":true,"BwItemEspName":true,"BwItemEspOwnTraps":false,"BwItemEspPots":false,"BwItemEspScale":0.9,"BwItemEspShadow":true,"BwItemEspTextHue":0,"BwItemEspTextSat":0,"BwItemEspTrapList":"Gloop, Grave, Landmine, Lucky Trap, Snap Trap, Spikes, Tesla","BwItemEspTraps":true,"BwKeepSprint":false,"BwKeystrokes":false,"BwKeystrokesCpsOnly":false,"BwKeystrokesSpace":true,"BwKeystrokesStyle":"Keyboard","BwKillaura":true,"BwKillauraAfk":true,"BwKillauraAimColorHue":0,"BwKillauraAirMax":95,"BwKillauraAirMin":75,"BwKillauraAngle":60,"BwKillauraAnim":false,"BwKillauraAnimMode":"Normal","BwKillauraAnimSpeed":1,"BwKillauraAttack":14.4,"BwKillauraAttackColorHue":0,"BwKillauraAttackColorSat":1,"BwKillauraAttackable":true,"BwKillauraBeginHue":0,"BwKillauraBoxEnd":1.4,"BwKillauraBoxStart":0.9,"BwKillauraBoxStyle":"Bounce","BwKillauraContinueHigh":0,"BwKillauraContinueLow":0,"BwKillauraEndHue":0,"BwKillauraFace":false,"BwKillauraFast":false,"BwKillauraFireRate":0.05,"BwKillauraGui":true,"BwKillauraInvisible":true,"BwKillauraItems":true,"BwKillauraLasso":false,"BwKillauraLegitSwitch":true,"BwKillauraMouse":true,"BwKillauraNazar":false,"BwKillauraNoSwing":false,"BwKillauraNoTween":false,"BwKillauraNpcs":true,"BwKillauraParticles":false,"BwKillauraPlayers":true,"BwKillauraProjectiles":"arrow, snowball","BwKillauraShow":false,"BwKillauraShowAim":false,"BwKillauraSophia":false,"BwKillauraSpeed":0,"BwKillauraSwing":14.4,"BwKillauraSwingMax":0.2,"BwKillauraSwingMin":0.12,"BwKillauraSwingOnly":true,"BwKillauraTarget":"Angle","BwKillauraTargetColorHue":1,"BwKillauraTargetPriority":"Players","BwKillauraTexture":"rbxassetid://14736249347","BwKillauraUmeko":false,"BwKillauraWalls":true,"BwKillauraWhim":false,"BwKitAbaddon":false,"BwKitAbaddonDelay":1.5,"BwKitAbaddonHives":3,"BwKitAbaddonRange":40,"BwKitAdetunde":false,"BwKitAdetundeGui":false,"BwKitAdetundeLast":"None","BwKitAgni":false,"BwKitAgniEscape":true,"BwKitAgniHealth":35,"BwKitAgniRange":20,"BwKitAgniVoid":true,"BwKitArachne":false,"BwKitArachneCount":1,"BwKitArachneInvisible":false,"BwKitArachneNpcs":false,"BwKitArachnePlayers":true,"BwKitArachneRange":30,"BwKitArachneTargetPriority":"Players","BwKitArachneWalls":true,"BwKitBeeCollect":true,"BwKitBeeDelay":0.1,"BwKitBeeDeposit":false,"BwKitBeeDepositDelay":0.1,"BwKitBeeDepositRange":14,"BwKitBeeHeld":false,"BwKitBeeRange":20,"BwKitBeeSwitch":true,"BwKitBeekeeper":false,"BwKitBounty":false,"BwKitBountyDelay":0.5,"BwKitBountyRange":250,"BwKitBountyReroll":false,"BwKitBountyTrack":true,"BwKitBuilder":false,"BwKitBuilderAnimation":true,"BwKitBuilderBed":false,"BwKitBuilderBlacklist":"cannon, wool","BwKitBuilderHeld":true,"BwKitCaitlyn":false,"BwKitCaitlynDrop":false,"BwKitCaitlynHealth":30,"BwKitCaitlynMode":"On Low","BwKitCaitlynPriority":false,"BwKitCaitlynRange":50,"BwKitCaitlynSort":"Distance","BwKitCard":false,"BwKitCardDelay":0.4,"BwKitCardInvisible":false,"BwKitCardNpcs":false,"BwKitCardPlayers":true,"BwKitCardRange":60,"BwKitCardTargetPriority":"Players","BwKitCardWalls":true,"BwKitCobalt":false,"BwKitCogsworth":false,"BwKitCogsworthClock":true,"BwKitCogsworthClockRange":25,"BwKitCogsworthCollect":true,"BwKitCogsworthDelay":0.3,"BwKitCogsworthInvisible":false,"BwKitCogsworthNpcs":false,"BwKitCogsworthPlayers":true,"BwKitCogsworthRange":250,"BwKitCogsworthSteal":false,"BwKitCogsworthTargetPriority":"Players","BwKitCogsworthWalls":true,"BwKitConqueror":false,"BwKitConquerorBanner":"Fire","BwKitConquerorCooldown":30,"BwKitConquerorInvisible":false,"BwKitConquerorLegit":false,"BwKitConquerorNpcs":false,"BwKitConquerorPlayers":true,"BwKitConquerorRange":30,"BwKitConquerorSwitch":0.08,"BwKitConquerorTargetPriority":"Players","BwKitConquerorWalls":true,"BwKitConquerorWhen":"On attack","BwKitCrocowolf":false,"BwKitCrocowolfCount":1,"BwKitCrocowolfRange":30,"BwKitCyber":false,"BwKitCyberHeld":false,"BwKitCyberList":"emerald, diamond","BwKitCyberMode":"Player","BwKitCyberShow":true,"BwKitCyberSplit":true,"BwKitCyberTargets":false,"BwKitDisplay":false,"BwKitDisplayParties":true,"BwKitDisplayPrevious":true,"BwKitDragonSword":false,"BwKitDragonSwordCount":1,"BwKitDragonSwordRange":25,"BwKitDrill":false,"BwKitDrillAttack":true,"BwKitDrillAttackDelay":0.3,"BwKitDrillCollect":true,"BwKitDrillCollectDelay":0.5,"BwKitDrillInvisible":false,"BwKitDrillLegit":true,"BwKitDrillNotify":false,"BwKitDrillNpcs":false,"BwKitDrillPlayers":true,"BwKitDrillRange":10,"BwKitDrillSort":"Distance","BwKitDrillTargetPriority":"Players","BwKitDrillWalls":true,"BwKitElder":false,"BwKitElderAnimation":true,"BwKitElderDelay":0.2,"BwKitElderRange":12,"BwKitElderStreamer":false,"BwKitEldric":false,"BwKitEldricAlly":70,"BwKitEldricHeal":true,"BwKitEldricInvisible":false,"BwKitEldricNpcs":false,"BwKitEldricPlayers":true,"BwKitEldricPriority":"Enemies","BwKitEldricRange":24,"BwKitEldricWalls":true,"BwKitElektra":false,"BwKitElektraFace":true,"BwKitElektraInvisible":false,"BwKitElektraNpcs":false,"BwKitElektraPlayers":true,"BwKitElektraRange":25,"BwKitElektraTargetPriority":"Players","BwKitElektraWalls":true,"BwKitEmber":false,"BwKitEmberDelay":0.1,"BwKitEmberHeld":false,"BwKitEmberInvisible":false,"BwKitEmberNpcs":false,"BwKitEmberPlayers":true,"BwKitEmberRange":22,"BwKitEmberTargetPriority":"Players","BwKitEmberWalls":true,"BwKitEsp":true,"BwKitEspBoxHue":0,"BwKitEspBoxSat":0,"BwKitEspBoxStyle":"Corners","BwKitEspBoxThickness":1,"BwKitEspBoxes":false,"BwKitEspDistance":true,"BwKitEspDistanceHue":0,"BwKitEspDistanceSat":0,"BwKitEspDistanceScale":1,"BwKitEspGargoyle":false,"BwKitEspGrove":false,"BwKitEspIconScale":1,"BwKitEspScale":1,"BwKitEspShadow":true,"BwKitEspTaliyah":false,"BwKitEvelynn":false,"BwKitEvelynnDelay":0.1,"BwKitEvelynnEnemy":false,"BwKitEvelynnRange":60,"BwKitExtender":false,"BwKitExtenderCheck":true,"BwKitExtenderJade":false,"BwKitExtenderJadeX":2,"BwKitExtenderPounce":false,"BwKitExtenderPounceX":2,"BwKitExtenderRegent":false,"BwKitExtenderRegentX":2,"BwKitExtenderSummon":false,"BwKitExtenderSummonRange":75,"BwKitExtenderWallKick":false,"BwKitExtenderWallKickX":2,"BwKitExtenderXurot":false,"BwKitExtenderXurotX":2,"BwKitExtenderYuzi":false,"BwKitExtenderYuziX":2,"BwKitFalconer":false,"BwKitFalconerDelay":1,"BwKitFalconerInvisible":false,"BwKitFalconerNpcs":false,"BwKitFalconerPlayers":true,"BwKitFalconerRange":80,"BwKitFalconerRecall":true,"BwKitFalconerTargetPriority":"Players","BwKitFalconerWalls":true,"BwKitFarmer":false,"BwKitFarmerCollect":true,"BwKitFarmerDelay":0.15,"BwKitFarmerHarvest":true,"BwKitFarmerRange":25,"BwKitFlora":false,"BwKitFloraFall":20,"BwKitFloraGround":40,"BwKitFloraMode":"Void","BwKitFreiya":false,"BwKitFreiyaDelay":0,"BwKitFreiyaRange":40,"BwKitFreiyaStacks":3,"BwKitGingerBreak":true,"BwKitGingerBreakDelay":0.05,"BwKitGingerJump":false,"BwKitGingerLegit":false,"BwKitGingerOwn":true,"BwKitGingerPlace":true,"BwKitGingerPlaceDelay":0,"BwKitGingerRange":30,"BwKitGingerSuccess":true,"BwKitGingerbread":false,"BwKitGrim":false,"BwKitGrimDelay":0.1,"BwKitGrimHealth":25,"BwKitGrimRange":12,"BwKitGrove":false,"BwKitGroveDelay":3,"BwKitHannah":false,"BwKitHannahAura":false,"BwKitHannahInvisible":false,"BwKitHannahNpcs":false,"BwKitHannahPlayers":true,"BwKitHannahRange":30,"BwKitHannahSort":"Health","BwKitHannahTargetPriority":"Players","BwKitHannahWalls":true,"BwKitHephaestus":false,"BwKitHephaestusSummon":false,"BwKitJade":false,"BwKitJadeFall":10,"BwKitJadeHeight":15,"BwKitJadeHeld":false,"BwKitJadeLegit":false,"BwKitJadeSwitch":0.05,"BwKitKaida":false,"BwKitKaidaAt":"Target","BwKitKaidaAttack":32,"BwKitKaidaCharge":100,"BwKitKaidaDuring":true,"BwKitKaidaGui":false,"BwKitKaidaHeld":false,"BwKitKaidaInvisible":false,"BwKitKaidaMouse":false,"BwKitKaidaNpcs":false,"BwKitKaidaPlayers":true,"BwKitKaidaSort":"Distance","BwKitKaidaSummon":false,"BwKitKaidaSummonRange":45,"BwKitKaidaSwing":32,"BwKitKaidaTargetPriority":"Players","BwKitKaidaWalls":true,"BwKitKaliyah":false,"BwKitKaliyahDelay":0.1,"BwKitKaliyahNoSlow":true,"BwKitKaliyahRange":18,"BwKitKaliyahStacks":1,"BwKitKrystal":false,"BwKitLani":false,"BwKitLaniDelay":5,"BwKitLaniEnemyUse":false,"BwKitLasso":false,"BwKitLassoInvisible":false,"BwKitLassoNpcs":false,"BwKitLassoPlayers":true,"BwKitLassoRange":22,"BwKitLassoRateHigh":0.12,"BwKitLassoRateLow":0.05,"BwKitLassoSwitch":0.02,"BwKitLassoTargetPriority":"Players","BwKitLassoWalls":true,"BwKitLucia":false,"BwKitLuciaLegit":false,"BwKitLumen":false,"BwKitLumenDelay":0.1,"BwKitLumenFull":true,"BwKitLumenInvisible":false,"BwKitLumenNpcs":false,"BwKitLumenPlayers":true,"BwKitLumenRange":60,"BwKitLumenTargetPriority":"Players","BwKitLumenWalls":true,"BwKitMarina":false,"BwKitMarinaRange":50,"BwKitMarrow":false,"BwKitMarrowHealth":45,"BwKitMarrowInvisible":false,"BwKitMarrowMode":"Both","BwKitMarrowNpcs":false,"BwKitMarrowPlayers":true,"BwKitMarrowRange":12,"BwKitMarrowTargetPriority":"Players","BwKitMarrowWalls":true,"BwKitMartin":false,"BwKitMartinDelay":0,"BwKitMartinInvisible":false,"BwKitMartinNpcs":false,"BwKitMartinPlayers":true,"BwKitMartinRange":22,"BwKitMartinTargetPriority":"Players","BwKitMartinWalls":true,"BwKitMelody":false,"BwKitMelodyBack":true,"BwKitMelodyHotbar":false,"BwKitMelodyRange":51,"BwKitMelodySelf":true,"BwKitMelodyTeam":true,"BwKitMetal":false,"BwKitMetalAnimation":true,"BwKitMetalDelay":0.2,"BwKitMetalHeld":false,"BwKitMetalRange":8,"BwKitMetalStreamer":false,"BwKitMimic":false,"BwKitMimicHide":false,"BwKitMimicInvisible":false,"BwKitMimicNpcs":false,"BwKitMimicPlayers":true,"BwKitMimicRange":25,"BwKitMimicTargetPriority":"Players","BwKitMimicWalls":true,"BwKitMiner":false,"BwKitMinerLegit":false,"BwKitMushroom":false,"BwKitMushroomDelay":0.5,"BwKitMushroomIngredient":"Mushrooms","BwKitNahila":false,"BwKitNahilaHealth":60,"BwKitNahilaRange":25,"BwKitNahilaTeam":true,"BwKitNazar":false,"BwKitNazarConsume":true,"BwKitNazarEmpower":true,"BwKitNazarForce":35,"BwKitNazarHealth":70,"BwKitNazarRange":25,"BwKitNecroDelay":0.3,"BwKitNecroRange":12,"BwKitNecromancer":false,"BwKitNoelle":false,"BwKitNoelleHeld":false,"BwKitNoelleNotify":false,"BwKitNyx":false,"BwKitNyxInvisible":false,"BwKitNyxNpcs":false,"BwKitNyxPlayers":true,"BwKitNyxTargetPriority":"Players","BwKitNyxWalls":true,"BwKitPyro":false,"BwKitPyroDelay":0.1,"BwKitRagnar":false,"BwKitRamil":false,"BwKitRamilInvisible":false,"BwKitRamilMoving":false,"BwKitRamilNpcs":false,"BwKitRamilPlayers":true,"BwKitRamilRange":25,"BwKitRamilSort":"Distance","BwKitRamilTargetPriority":"Players","BwKitRamilTornado":25,"BwKitRamilWalls":true,"BwKitRaven":false,"BwKitRegent":false,"BwKitRegentClutch":false,"BwKitRegentClutchDepth":60,"BwKitRegentClutchFall":10,"BwKitRegentClutchRange":45,"BwKitRegentFace":true,"BwKitRegentFall":10,"BwKitRegentHeight":15,"BwKitRegentHeld":false,"BwKitRegentLegit":false,"BwKitRegentSwitch":0.05,"BwKitSheep":false,"BwKitSheepDelay":0.1,"BwKitSheepInfinite":false,"BwKitSheepRange":20,"BwKitShielder":false,"BwKitShielderCount":1,"BwKitShielderDelay":2,"BwKitShielderInvisible":false,"BwKitShielderNpcs":false,"BwKitShielderPlayers":true,"BwKitShielderRange":25,"BwKitShielderTargetPriority":"Players","BwKitShielderWalls":true,"BwKitSigrid":false,"BwKitSigridCharge":false,"BwKitSigridChargeRange":20,"BwKitSigridCombat":false,"BwKitSigridInvisible":false,"BwKitSigridNpcs":false,"BwKitSigridPlayers":true,"BwKitSigridRange":40,"BwKitSigridTargetPriority":"Players","BwKitSigridWalls":true,"BwKitSilas":false,"BwKitSilasRange":30,"BwKitSilasShield":true,"BwKitSilasSwap":true,"BwKitSkoll":false,"BwKitSkollAim":true,"BwKitSkollDetonate":true,"BwKitSkollHealth":30,"BwKitSkollInvisible":false,"BwKitSkollNpcs":false,"BwKitSkollPlayers":true,"BwKitSkollRange":50,"BwKitSkollSort":"Distance","BwKitSkollTargetPriority":"Players","BwKitSkollWalls":true,"BwKitSkollWhen":"Low health","BwKitSmoke":false,"BwKitSmokeDelay":5,"BwKitSmokeHealth":50,"BwKitSmokeInvisible":false,"BwKitSmokeNpcs":false,"BwKitSmokePlayers":true,"BwKitSmokeRange":25,"BwKitSmokeTargetPriority":"Players","BwKitSmokeWalls":true,"BwKitSophia":false,"BwKitSophiaRange":22,"BwKitSophiaRateHigh":0.12,"BwKitSophiaRateLow":0.05,"BwKitSophiaSwitch":0.02,"BwKitSpy":false,"BwKitSpyBees":true,"BwKitSpyDetector":true,"BwKitSpyFisher":true,"BwKitStar":false,"BwKitStarAnimation":true,"BwKitStarDelay":0.2,"BwKitStarRange":12,"BwKitStarStreamer":false,"BwKitStyx":false,"BwKitTaliyah":false,"BwKitTaliyahAmount":2,"BwKitTaliyahDiamond":true,"BwKitTaliyahEmerald":true,"BwKitTaliyahIron":true,"BwKitTerra":false,"BwKitTerraDistance":1000,"BwKitTerraInvisible":false,"BwKitTerraNpcs":false,"BwKitTerraPlayers":true,"BwKitTerraTargetPriority":"Players","BwKitTerraWalls":true,"BwKitTrap":false,"BwKitTrapAmount":3,"BwKitTrapBack":true,"BwKitTrapBed":"Your bed","BwKitTrapBedRange":20,"BwKitTrapDelay":0.5,"BwKitTrapDetonate":true,"BwKitTrapInvisible":false,"BwKitTrapList":"snap_trap, venom_trap, explosive_trap, invisible_landmine, spike_trap, tesla_trap, grave_trap, lucky_block_trap","BwKitTrapMode":"Bed ring","BwKitTrapNpcs":false,"BwKitTrapPlaceRange":30,"BwKitTrapPlayers":true,"BwKitTrapRadius":2,"BwKitTrapTargetPriority":"Players","BwKitTrapType":"Auto","BwKitTrapWalls":false,"BwKitTriton":false,"BwKitTritonBack":true,"BwKitTritonBackHigh":0.2,"BwKitTritonBackLow":0.1,"BwKitTritonHeld":false,"BwKitTritonLegit":true,"BwKitTritonSearch":40,"BwKitTritonSpeed":60,"BwKitTrixie":false,"BwKitTrixieHealth":40,"BwKitTrixieInfinite":false,"BwKitTrixieInvisible":false,"BwKitTrixieNpcs":false,"BwKitTrixiePlayers":true,"BwKitTrixieRange":40,"BwKitTrixieRewind":true,"BwKitTrixieTargetPriority":"Players","BwKitTrixieWalls":true,"BwKitTrixieWarp":true,"BwKitUma":false,"BwKitUmaAnimation":true,"BwKitUmaAttack":true,"BwKitUmaDiamond":true,"BwKitUmaDrops":true,"BwKitUmaEmerald":true,"BwKitUmaHeal":true,"BwKitUmaHeld":true,"BwKitUmaRange":50,"BwKitUmaSummon":false,"BwKitVanessa":false,"BwKitVoidKnight":false,"BwKitVoidKnightAscend":true,"BwKitVoidKnightEmerald":true,"BwKitVoidKnightInvisible":false,"BwKitVoidKnightIron":true,"BwKitVoidKnightKeep":0,"BwKitVoidKnightNpcs":false,"BwKitVoidKnightPlayers":true,"BwKitVoidKnightRange":30,"BwKitVoidKnightTargetPriority":"Players","BwKitVoidKnightWalls":true,"BwKitVulcan":false,"BwKitVulcanInvisible":false,"BwKitVulcanNpcs":false,"BwKitVulcanPlayers":true,"BwKitVulcanRange":500,"BwKitVulcanSort":"Distance","BwKitVulcanTargetPriority":"Players","BwKitVulcanWalls":true,"BwKitWarden":false,"BwKitWardenRange":25,"BwKitWarrior":false,"BwKitWarriorCount":1,"BwKitWarriorRange":14,"BwKitWhim":false,"BwKitWhimCast":true,"BwKitWhimInvisible":false,"BwKitWhimNotify":true,"BwKitWhimNpcs":false,"BwKitWhimPlayers":true,"BwKitWhimRange":22,"BwKitWhimRateHigh":0.12,"BwKitWhimRateLow":0.05,"BwKitWhimSwitch":0.02,"BwKitWhimTargetPriority":"Players","BwKitWhimTomeDelay":0.5,"BwKitWhimTomeRange":10,"BwKitWhimTomes":true,"BwKitWhimWalls":true,"BwKitWhisper":false,"BwKitWhisperAuto":false,"BwKitWhisperCircle":false,"BwKitWhisperCircleAlpha":0.5,"BwKitWhisperCircleFilled":false,"BwKitWhisperCircleThickness":1,"BwKitWhisperFly":true,"BwKitWhisperFov":150,"BwKitWhisperFovCheck":false,"BwKitWhisperHeal":true,"BwKitWhisperHealth":99,"BwKitXurot":false,"BwKitXurotDelay":0.5,"BwKitXurotRange":120,"BwKitYeti":false,"BwKitYetiCount":1,"BwKitYetiRange":30,"BwKitYuzi":false,"BwKitZeno":false,"BwKitZenoAfk":false,"BwKitZenoDelay":0.5,"BwKitZenoHeld":true,"BwKitZenoInvisible":false,"BwKitZenoNpcs":false,"BwKitZenoPlayers":true,"BwKitZenoRange":35,"BwKitZenoSort":"Distance","BwKitZenoStrike":true,"BwKitZenoTargetPriority":"Players","BwKitZenoWalls":true,"BwKitZenoWave":false,"BwKitZenoWaveRange":12,"BwKitZephyr":false,"BwKitZephyrLead":0.15,"BwKitZola":false,"BwKitZolaMode":"On See","BwKitZolaRange":30,"BwKrystal":false,"BwKrystalKit":true,"BwLongJump":false,"BwLongJumpCamera":false,"BwLongJumpSpeed":37,"BwMatchDodge":false,"BwMatchDodgeMode":"Auto","BwMatchDodgePlayers":false,"BwMatchDodgeRank":true,"BwMatchDodgeSkill":true,"BwMatchDodgeTimeout":45,"BwMatchHistory":false,"BwMemory":false,"BwMotionBlur":false,"BwMotionBlurMax":14,"BwMotionBlurMove":0,"BwMotionBlurSmooth":14,"BwMotionBlurStrength":2.5,"BwNickHider":false,"BwNickHiderLevel":false,"BwNickHiderName":"hidden","BwNickHiderOthers":false,"BwNickHiderTags":false,"BwNoClickDelay":false,"BwNoClickDelayCps":20,"BwNoClickDelayDrill":true,"BwNoClickDelayLock":false,"BwNoFall":false,"BwNoFallBack":true,"BwNoFallBackHigh":0.3,"BwNoFallBackLow":0.15,"BwNoFallDamage":0,"BwNoFallFireball":true,"BwNoFallLegitSwitch":true,"BwNoFallMode":"Legit","BwNoFallPearl":true,"BwNoFallTrigger":20,"BwNoSlow":false,"BwNuker":false,"BwNukerAngle":35,"BwNukerAnimation":"Full","BwNukerBeds":true,"BwNukerBeehive":false,"BwNukerBlocks":"","BwNukerBox":true,"BwNukerCrosshair":false,"BwNukerCustomBar":true,"BwNukerDelay":0.3,"BwNukerEffects":true,"BwNukerLegit":true,"BwNukerLegitSwitch":true,"BwNukerOre":false,"BwNukerOwn":false,"BwNukerPlayerCheck":true,"BwNukerRange":12,"BwNukerRate":30,"BwNukerSort":"Distance","BwNukerSwitchHigh":0.4,"BwNukerSwitchLow":0.2,"BwNukerTesla":false,"BwNukerTools":false,"BwPearlAggro":false,"BwPearlAggroBack":true,"BwPearlAggroBackHigh":0.2,"BwPearlAggroBackLow":0.1,"BwPearlAggroCheck":true,"BwPearlAggroCooldown":1,"BwPearlAggroFast":true,"BwPearlAggroHealth":0,"BwPearlAggroHeld":false,"BwPearlAggroLegit":true,"BwPearlAggroLimit":150,"BwPearlAggroWait":false,"BwPhaseMine":false,"BwPhasePlace":false,"BwPickUp":false,"BwPickUpFeet":false,"BwPickUpRange":10,"BwPing":true,"BwPotionStatus":false,"BwPotionStatusPositive":true,"BwProjAim":true,"BwProjAimBlacklist":"telepearl, gloop, fireball","BwProjAimCharge":false,"BwProjAimFov":35,"BwProjAimFovFilled":false,"BwProjAimFovHue":0,"BwProjAimFovSat":0,"BwProjAimFovThickness":1,"BwProjAimInvisible":true,"BwProjAimKit":true,"BwProjAimLeadH":0.9,"BwProjAimLeadV":1,"BwProjAimMilo":true,"BwProjAimNpcs":false,"BwProjAimOther":true,"BwProjAimPlayers":true,"BwProjAimPots":true,"BwProjAimRange":80,"BwProjAimShowFov":false,"BwProjAimTargetPriority":"Players","BwProjAimWalls":true,"BwProjAura":false,"BwProjAuraAfk":false,"BwProjAuraDelayMax":0.12,"BwProjAuraDelayMin":0.05,"BwProjAuraInvisible":false,"BwProjAuraKit":false,"BwProjAuraNpcs":false,"BwProjAuraPlayers":true,"BwProjAuraProjectiles":"arrow, snowball","BwProjAuraRange":50,"BwProjAuraTargetPriority":"Players","BwProjAuraWalls":true,"BwPromptReach":false,"BwPromptReachExtra":5,"BwReach":false,"BwReachAirMax":100,"BwReachAirMin":100,"BwReachAttack":14.399999999999999,"BwReachBreak":true,"BwReachBreakRange":18,"BwReachDisplay":false,"BwReachPlace":true,"BwReachPlaceRange":24,"BwReachSword":true,"BwScaffold":false,"BwScaffoldCount":false,"BwScaffoldDiagonal":true,"BwScaffoldDown":true,"BwScaffoldExpand":1,"BwScaffoldHud":"0,60","BwScaffoldHue":0,"BwScaffoldItems":false,"BwScaffoldMouse":false,"BwScaffoldSat":1,"BwScaffoldTower":true,"BwScaffoldVisual":false,"BwSetEmote":false,"BwSetEmoteName":"2 Year Anniversary Baker","BwShaders":false,"BwShadersQuality":"High","BwShadersTime":"Day","BwSilentAim":false,"BwSilentAimBlacklist":"telepearl","BwSilentAimFov":1000,"BwSilentAimHeadHigh":0,"BwSilentAimHeadLow":0,"BwSilentAimHitHigh":100,"BwSilentAimHitLow":100,"BwSilentAimInvisible":false,"BwSilentAimKit":true,"BwSilentAimLeadH":1,"BwSilentAimLeadV":1,"BwSilentAimMilo":true,"BwSilentAimMode":"Distance","BwSilentAimNpcs":false,"BwSilentAimOther":true,"BwSilentAimPlayers":true,"BwSilentAimPots":true,"BwSilentAimRange":1000,"BwSilentAimTargetPriority":"Players","BwSilentAimWalls":true,"BwSpeed":false,"BwSpeedAlwaysJump":false,"BwSpeedAuto":true,"BwSpeedBoost":false,"BwSpeedExtra":10,"BwSpeedJump":false,"BwSpeedMode":"Blatant","BwSpeedValue":23,"BwSpeedWall":true,"BwSpeedmeter":false,"BwSpider":false,"BwSpiderClimb":false,"BwSpiderMode":"Velocity","BwSpiderSpeed":30,"BwSprint":true,"BwStaffChat":true,"BwStaffClan":true,"BwStaffDetector":true,"BwStaffGroup":true,"BwStaffMode":"Notify","BwStaffUsers":false,"BwStaffViewer":false,"BwStorageEsp":true,"BwStorageEspBackground":true,"BwStorageEspHue":0,"BwStorageEspItems":"","BwStorageEspSat":1,"BwStunDisabler":false,"BwStunDizzy":true,"BwStunEffects":true,"BwStunFear":true,"BwStunLandmines":true,"BwStunLasso":true,"BwStunLassoChance":100,"BwStunLassoTargeting":false,"BwStunPortals":false,"BwStunTeleport":false,"BwStunTraps":true,"BwStunVignettes":true,"BwTimeChanger":false,"BwTimeChangerTime":12,"BwTrigger":false,"BwTriggerAfk":false,"BwTriggerAngle":0,"BwTriggerBoxSpeed":0.9,"BwTriggerBoxStyle":"Bounce","BwTriggerColorHue":1,"BwTriggerContinue":false,"BwTriggerContinueTime":0.4,"BwTriggerCpsMax":9,"BwTriggerCpsMin":8,"BwTriggerFirstHit":false,"BwTriggerInvisible":false,"BwTriggerItems":true,"BwTriggerMouse":false,"BwTriggerNpcs":true,"BwTriggerPlayers":true,"BwTriggerRange":18,"BwTriggerRegion":true,"BwTriggerShow":false,"BwTriggerTargetPriority":"Players","BwTriggerWalls":true,"BwVelocity":true,"BwVelocityAfk":false,"BwVelocityAfkTime":10,"BwVelocityChanceMax":80,"BwVelocityChanceMin":60,"BwVelocityHorizontal":90,"BwVelocityInvisible":true,"BwVelocityNpcs":false,"BwVelocityPlayers":true,"BwVelocityTargetPriority":"Players","BwVelocityTargeting":true,"BwVelocityVertical":100,"BwVelocityWalls":false,"BwViewModel":false,"BwViewModelDepth":0.8,"BwViewModelFillHue":0,"BwViewModelFillSat":0,"BwViewModelHorizontal":0.8,"BwViewModelNoBob":true,"BwViewModelOutlineHue":0,"BwViewModelOutlineSat":1,"BwViewModelRotX":0,"BwViewModelRotY":0,"BwViewModelRotZ":0,"BwViewModelSize":1,"BwViewModelVertical":-0.2,"BwViewModelVisuals":false,"BwVoidDrop":false,"BwVoidDropOwl":true,"BwVoidDropPearl":false,"BwVoidDropReset":false,"BwWinEffect":false,"BwWinEffectName":"Angel Wings"}]==],
			["SS"] = [==[{"BwAim":true,"BwAimAngle":35,"BwAimArea":"Closest","BwAimBlockBreak":false,"BwAimClick":true,"BwAimDistance":14,"BwAimInvisible":true,"BwAimMode":"Simple","BwAimMouse":false,"BwAimNpcs":false,"BwAimPlayers":true,"BwAimProjectileRange":200,"BwAimProjectiles":true,"BwAimShake":12,"BwAimSmooth":6,"BwAimSpeedMax":3,"BwAimSpeedMin":2,"BwAimStrafe":false,"BwAimTarget":"Angle","BwAimTargetPriority":"Players","BwAimWalls":true,"BwAntiAfk":false,"BwAntiFall":false,"BwAntiFallMaterial":"ForceField","BwAntiFallShowHue":0,"BwAntiFallShowSat":1,"BwAntiSuffocate":false,"BwAntiVoidFlag":false,"BwArmorSwitch":false,"BwArmorSwitchInvisible":true,"BwArmorSwitchMode":"Toggle","BwArmorSwitchNpcs":true,"BwArmorSwitchPlayers":true,"BwArmorSwitchRange":30,"BwArmorSwitchTargetPriority":"Players","BwArmorSwitchWalls":true,"BwAura":false,"BwAuraAimSpeed":6,"BwAuraAirMax":100,"BwAuraAirMin":100,"BwAuraAngle":180,"BwAuraAttackHue":0,"BwAuraAttackSat":1,"BwAuraDynamic":true,"BwAuraExtra":3,"BwAuraInvisible":true,"BwAuraItems":false,"BwAuraMouse":false,"BwAuraNpcs":true,"BwAuraPlayers":true,"BwAuraShow":true,"BwAuraSilent":true,"BwAuraSwing":0.42,"BwAuraSwingOnly":false,"BwAuraTarget":"Health","BwAuraTargetHue":1,"BwAuraTargetPriority":"Players","BwAuraWalls":true,"BwAutoBuy":false,"BwAutoBuyArmor":true,"BwAutoBuyAxe":false,"BwAutoBuyGui":false,"BwAutoBuyItems":"","BwAutoBuyOnlyBedwars":true,"BwAutoBuyPickaxe":false,"BwAutoBuySmart":true,"BwAutoBuySword":false,"BwAutoBuyUpgrades":true,"BwAutoConsume":false,"BwAutoConsumeApple":true,"BwAutoConsumeHealth":70,"BwAutoConsumeMushrooms":false,"BwAutoDavey":false,"BwAutoDaveyBreak":true,"BwAutoDaveyItems":false,"BwAutoDaveyJump":false,"BwAutoDaveyLegit":false,"BwAutoFish":false,"BwAutoFishBlacklist":"iron","BwAutoFishCast":false,"BwAutoFishClicksHigh":13,"BwAutoFishClicksLow":8,"BwAutoFishDelayHigh":0.9,"BwAutoFishDelayLow":0.1,"BwAutoFishGui":false,"BwAutoFishMinigame":true,"BwAutoFishMode":"Instant","BwAutoFishReactHigh":0.19,"BwAutoFishReactLow":0.06,"BwAutoFishShow":false,"BwAutoHotbar":false,"BwAutoHotbarClear":false,"BwAutoHotbarMode":"Toggle","BwAutoPearl":false,"BwAutoPearlBack":true,"BwAutoPearlBackHigh":0.2,"BwAutoPearlBackLow":0.1,"BwAutoPearlCheck":true,"BwAutoPearlHeld":false,"BwAutoPearlLegit":true,"BwAutoPearlWait":false,"BwAutoQueue":false,"BwAutoQueueDelay":0,"BwAutoQueueRandom":false,"BwAutoShoot":false,"BwAutoShootChargeHigh":0.75,"BwAutoShootChargeLow":0.25,"BwAutoShootInvisible":true,"BwAutoShootNpcs":false,"BwAutoShootPlayers":true,"BwAutoShootProjectiles":"arrow, snowball","BwAutoShootRateHigh":0.12,"BwAutoShootRateLow":0.05,"BwAutoShootSwitchHigh":0.04,"BwAutoShootSwitchLow":0.02,"BwAutoShootTargetPriority":"Players","BwAutoShootWalls":true,"BwAutoSteal":false,"BwAutoStealDelay":0,"BwAutoStealGui":false,"BwAutoStealRange":18,"BwAutoTool":true,"BwAutoToolBack":false,"BwAutoToolMode":"Look","BwBedAlarm":false,"BwBedAlarmHighlight":true,"BwBedAlarmPearl":true,"BwBedAlarmRange":70,"BwBedAlarmVolume":1.4,"BwBedAssist":false,"BwBedAssistAngle":60,"BwBedAssistBed":true,"BwBedAssistMine":true,"BwBedAssistRange":18,"BwBedAssistSpeed":7,"BwBedBreakEffect":false,"BwBedBreakEffectName":"Bat-Splode","BwBedEsp":false,"BwBedEspBar":false,"BwBedEspBox":true,"BwBedEspDistanceCheck":false,"BwBedEspHideOwn":true,"BwBedEspMaxDistance":256,"BwBedEspName":false,"BwBedEspTeamColor":true,"BwBedPlates":false,"BwBedPlatesBackground":true,"BwBedPlatesCountHue":0,"BwBedPlatesCountSat":0,"BwBedPlatesLayers":true,"BwBedProtector":false,"BwBedProtectorBlacklist":"siege_tnt, tnt","BwBedProtectorLayers":2,"BwBedProtectorRange":15,"BwBedProtectorSwitch":false,"BwBedProtectorWool":false,"BwBlockIn":false,"BwBlockInBedCheck":false,"BwBlockInBlacklist":"cannon, siege_tnt, tnt","BwBlockInCenter":true,"BwBlockInMode":"On bind","BwBlockInPatch":false,"BwBlockInPlacement":"Legit","BwBlockInPriority":"Lowest cost","BwBlockInReturn":true,"BwBlockInSwitch":true,"BwBlockInWool":false,"BwCannon":false,"BwCannonSpeed":200,"BwChams":false,"BwChamsOutlineAlpha":0.5,"BwCheatAntiFall":true,"BwCheatDetector":false,"BwCheatFly":true,"BwCheatSpeed":true,"BwCheatStrictness":"Lenient","BwChestSplit":false,"BwChestSplitDelay":0.5,"BwChestSplitEnemy":true,"BwChestSplitItems":"diamond, emerald","BwChestSplitMinimum":1,"BwChestSplitRange":18,"BwChestSteal":false,"BwChestStealAnimTime":0.08,"BwChestStealAnimate":true,"BwChestStealFillHue":0,"BwChestStealFillSat":0,"BwChestStealGui":false,"BwChestStealLegit":false,"BwChestStealOutlineHue":0,"BwChestStealRange":18,"BwChestStealSkywars":true,"BwClicker":true,"BwClickerPlace":true,"BwClickerPlaceMax":12,"BwClickerPlaceMin":8,"BwClickerShop":false,"BwClickerSwingMax":9,"BwClickerSwingMin":7,"BwClickerWool":false,"BwClock":false,"BwClockDate":true,"BwClockType":"Analog","BwClutch":false,"BwClutchBlocks":3,"BwClutchCount":false,"BwClutchFail":0,"BwClutchFar":true,"BwClutchLimit":true,"BwClutchMax":5,"BwClutchMove":5,"BwClutchResetDelay":6,"BwClutchReturn":false,"BwClutchSilent":true,"BwClutchSpeed":20,"BwClutchStairs":false,"BwCompass":false,"BwCoords":false,"BwCoordsType":"Horizontal","BwCropEsp":false,"BwCropEspAlpha":0.5,"BwCropEspScale":1,"BwCrossHair":false,"BwDamageIndicator":false,"BwDamageIndicatorHold":0,"BwDamageIndicatorHue":0,"BwDamageIndicatorOutline":false,"BwDamageIndicatorSize":32,"BwDaveyAim":false,"BwDaveyAimFrom":"Mouse","BwDaveyAimKit":true,"BwDaveyAimLaunch":true,"BwDaveyAimMode":"Blatant","BwDaveyAimPlace":true,"BwDaveyAimRange":10,"BwDaveyAimShow":true,"BwDaveyAimSwitch":true,"BwDeviceSpoofer":false,"BwDeviceSpooferDevice":"Mobile","BwEsp":false,"BwEspBox":true,"BwEspDisplayName":true,"BwEspDistanceCheck":false,"BwEspFilled":false,"BwEspHealthBar":true,"BwEspInvisible":false,"BwEspMode":"2D","BwEspName":false,"BwEspWalls":false,"BwFFlagEditor":false,"BwFFlags":"","BwFastBreak":false,"BwFastBreakBed":false,"BwFastBreakHive":false,"BwFastBreakList":"","BwFastBreakSpeed":0.25,"BwFastBreakUseList":false,"BwFastConsume":false,"BwFastConsumeTicks":0,"BwFly":false,"BwFlyBar":true,"BwFlySpeed":23,"BwFlyTpDown":true,"BwFlyVertical":50,"BwFlyWall":true,"BwFov":false,"BwFps":false,"BwFpsAccessories":false,"BwFpsBooster":false,"BwFpsClouds":true,"BwFpsCompat":true,"BwFpsCosmetics":true,"BwFpsExplosions":true,"BwFpsFreeze":false,"BwFpsKillEffects":true,"BwFpsLights":true,"BwFpsNametags":true,"BwFpsParticles":true,"BwFpsPost":true,"BwFpsQuality":true,"BwFpsReflections":true,"BwFpsShadows":true,"BwFpsUnlocker":false,"BwFpsVisualizer":true,"BwFpsWater":true,"BwFreecam":false,"BwFreecamSpeed":50,"BwHighJump":false,"BwHighJumpMode":"Impulse","BwHighJumpOnce":true,"BwHighJumpVelocity":50,"BwHitBoxes":false,"BwHitBoxesExpand":14.4,"BwHitBoxesMode":"Sword","BwHitColor":false,"BwHitFix":false,"BwHitreg":false,"BwHitregRate":35,"BwInfFly":false,"BwInfFlyDistance":true,"BwInfFlySpeed":50,"BwInfJump":false,"BwItemEsp":false,"BwItemEspAllowed":"","BwItemEspBackAlpha":0.5,"BwItemEspBoxes":false,"BwItemEspDistance":false,"BwItemEspHives":false,"BwItemEspPots":false,"BwItemEspScale":1,"BwItemEspTraps":false,"BwKeepSprint":false,"BwKeystrokes":false,"BwKeystrokesCpsOnly":false,"BwKeystrokesSpace":true,"BwKeystrokesStyle":"Keyboard","BwKillaura":false,"BwKillauraAfk":false,"BwKillauraAirMax":100,"BwKillauraAirMin":100,"BwKillauraAngle":360,"BwKillauraAnim":false,"BwKillauraAnimMode":"Normal","BwKillauraAnimSpeed":1,"BwKillauraAttack":18.1,"BwKillauraAttackColorHue":0,"BwKillauraAttackColorSat":1,"BwKillauraAttackable":false,"BwKillauraBeginHue":0,"BwKillauraBoxEnd":1.4,"BwKillauraBoxStart":0.9,"BwKillauraBoxStyle":"Bounce","BwKillauraContinueHigh":0,"BwKillauraContinueLow":0,"BwKillauraEndHue":0,"BwKillauraFace":false,"BwKillauraFast":false,"BwKillauraFireRate":0.05,"BwKillauraGui":false,"BwKillauraInvisible":true,"BwKillauraItems":false,"BwKillauraLasso":false,"BwKillauraLegitSwitch":false,"BwKillauraMouse":false,"BwKillauraNazar":false,"BwKillauraNoSwing":false,"BwKillauraNoTween":false,"BwKillauraNpcs":true,"BwKillauraParticles":false,"BwKillauraPlayers":true,"BwKillauraProjectiles":"arrow, snowball","BwKillauraShow":false,"BwKillauraSophia":false,"BwKillauraSpeed":0,"BwKillauraSwing":28,"BwKillauraSwingMax":0.11,"BwKillauraSwingMin":0.11,"BwKillauraSwingOnly":false,"BwKillauraTargetColorHue":1,"BwKillauraTargetPriority":"Players","BwKillauraTexture":"rbxassetid://14736249347","BwKillauraUmeko":false,"BwKillauraWalls":true,"BwKillauraWhim":false,"BwKitAbaddon":false,"BwKitAbaddonDelay":1.5,"BwKitAbaddonHives":3,"BwKitAbaddonRange":40,"BwKitAdetunde":false,"BwKitAdetundeGui":false,"BwKitAdetundeLast":"None","BwKitAdetundeShield":true,"BwKitAdetundeSpeed":true,"BwKitAdetundeStrength":true,"BwKitAgni":false,"BwKitAgniEscape":true,"BwKitAgniHealth":35,"BwKitAgniRange":20,"BwKitAgniVoid":true,"BwKitArachne":false,"BwKitArachneRange":30,"BwKitBeeCollect":true,"BwKitBeeDelay":0.1,"BwKitBeeDeposit":false,"BwKitBeeDepositDelay":0.1,"BwKitBeeDepositRange":14,"BwKitBeeHeld":false,"BwKitBeeRange":20,"BwKitBeeSwitch":true,"BwKitBeekeeper":false,"BwKitBounty":false,"BwKitBountyDelay":0.5,"BwKitBountyRange":250,"BwKitBountyReroll":false,"BwKitBountyTrack":true,"BwKitBuilder":false,"BwKitBuilderAnimation":true,"BwKitBuilderBed":false,"BwKitBuilderHeld":true,"BwKitCaitlyn":false,"BwKitCaitlynDrop":false,"BwKitCaitlynHealth":30,"BwKitCaitlynMode":"On Hit","BwKitCaitlynPriority":false,"BwKitCaitlynRange":50,"BwKitCard":false,"BwKitCardDelay":0.4,"BwKitCardRange":60,"BwKitCogsworth":false,"BwKitCogsworthClock":true,"BwKitCogsworthClockRange":25,"BwKitCogsworthCollect":true,"BwKitCogsworthDelay":0.3,"BwKitCogsworthInvisible":true,"BwKitCogsworthNpcs":true,"BwKitCogsworthPlayers":true,"BwKitCogsworthRange":250,"BwKitCogsworthSteal":false,"BwKitCogsworthTargetPriority":"Players","BwKitCogsworthWalls":true,"BwKitConqueror":false,"BwKitConquerorBanner":"Fire","BwKitConquerorCooldown":30,"BwKitConquerorInvisible":true,"BwKitConquerorLegit":false,"BwKitConquerorNpcs":false,"BwKitConquerorPlayers":true,"BwKitConquerorRange":30,"BwKitConquerorSwitch":0.08,"BwKitConquerorTargetPriority":"Players","BwKitConquerorWalls":true,"BwKitConquerorWhen":"On attack","BwKitCrocowolf":false,"BwKitCrocowolfRange":30,"BwKitCyber":false,"BwKitCyberHeld":false,"BwKitCyberList":"emerald, diamond","BwKitCyberMode":"Player","BwKitCyberShow":true,"BwKitCyberSplit":true,"BwKitCyberTargets":false,"BwKitDisplay":false,"BwKitDisplayPrevious":true,"BwKitDragonSword":false,"BwKitDragonSwordRange":25,"BwKitDrill":false,"BwKitDrillAttack":true,"BwKitDrillAttackDelay":0.3,"BwKitDrillCollect":true,"BwKitDrillCollectDelay":0.5,"BwKitDrillInvisible":true,"BwKitDrillLegit":true,"BwKitDrillNotify":false,"BwKitDrillNpcs":false,"BwKitDrillPlayers":true,"BwKitDrillRange":10,"BwKitDrillSort":"Distance","BwKitDrillTargetPriority":"Players","BwKitDrillWalls":true,"BwKitElder":false,"BwKitElderAnimation":true,"BwKitElderDelay":0.2,"BwKitElderRange":12,"BwKitElderStreamer":false,"BwKitEldric":false,"BwKitEldricAlly":70,"BwKitEldricHeal":true,"BwKitEldricInvisible":true,"BwKitEldricNpcs":false,"BwKitEldricPlayers":true,"BwKitEldricPriority":"Enemies","BwKitEldricRange":24,"BwKitEldricWalls":true,"BwKitElektra":false,"BwKitElektraFace":true,"BwKitElektraInvisible":true,"BwKitElektraNpcs":true,"BwKitElektraPlayers":true,"BwKitElektraRange":25,"BwKitElektraTargetPriority":"Players","BwKitElektraWalls":true,"BwKitEmber":false,"BwKitEmberDelay":0.1,"BwKitEmberHeld":false,"BwKitEmberInvisible":true,"BwKitEmberNpcs":false,"BwKitEmberPlayers":true,"BwKitEmberRange":22,"BwKitEmberTargetPriority":"Players","BwKitEmberWalls":true,"BwKitEsp":false,"BwKitEspScale":1,"BwKitEvelynn":false,"BwKitEvelynnDelay":0.1,"BwKitEvelynnEnemy":false,"BwKitEvelynnRange":60,"BwKitExtender":false,"BwKitExtenderCheck":true,"BwKitExtenderJade":false,"BwKitExtenderJadeX":2,"BwKitExtenderPounce":false,"BwKitExtenderPounceX":2,"BwKitExtenderRegent":false,"BwKitExtenderRegentX":2,"BwKitExtenderSummon":false,"BwKitExtenderSummonRange":75,"BwKitExtenderWallKick":false,"BwKitExtenderWallKickX":2,"BwKitExtenderXurot":false,"BwKitExtenderXurotX":2,"BwKitExtenderYuzi":false,"BwKitExtenderYuziX":2,"BwKitFarmer":false,"BwKitFarmerCollect":true,"BwKitFarmerDelay":0.15,"BwKitFarmerHarvest":true,"BwKitFarmerRange":25,"BwKitFlora":false,"BwKitFloraFall":20,"BwKitFloraGround":40,"BwKitFloraMode":"Void","BwKitFreiya":false,"BwKitFreiyaDelay":0,"BwKitFreiyaRange":40,"BwKitFreiyaStacks":3,"BwKitGingerBreak":true,"BwKitGingerBreakDelay":0.05,"BwKitGingerJump":false,"BwKitGingerLegit":false,"BwKitGingerOwn":true,"BwKitGingerPlace":true,"BwKitGingerPlaceDelay":0,"BwKitGingerRange":30,"BwKitGingerSuccess":true,"BwKitGingerbread":false,"BwKitGrim":false,"BwKitGrimDelay":0.1,"BwKitGrimHealth":25,"BwKitGrimRange":12,"BwKitGrove":false,"BwKitGroveDelay":3,"BwKitHannah":false,"BwKitHannahAura":false,"BwKitHannahInvisible":true,"BwKitHannahNpcs":false,"BwKitHannahPlayers":true,"BwKitHannahRange":30,"BwKitHannahSort":"Health","BwKitHannahTargetPriority":"Players","BwKitHannahWalls":true,"BwKitHephaestus":false,"BwKitHephaestusSummon":false,"BwKitJade":false,"BwKitJadeFall":10,"BwKitJadeHeight":15,"BwKitJadeHeld":false,"BwKitJadeLegit":false,"BwKitJadeSwitch":0.05,"BwKitKaida":false,"BwKitKaidaAt":"Target","BwKitKaidaAttack":32,"BwKitKaidaCharge":100,"BwKitKaidaDuring":true,"BwKitKaidaGui":false,"BwKitKaidaHeld":false,"BwKitKaidaInvisible":true,"BwKitKaidaMouse":false,"BwKitKaidaNpcs":false,"BwKitKaidaPlayers":true,"BwKitKaidaSort":"Distance","BwKitKaidaSummon":false,"BwKitKaidaSummonRange":45,"BwKitKaidaSwing":32,"BwKitKaidaTargetPriority":"Players","BwKitKaidaWalls":true,"BwKitKaliyah":false,"BwKitKaliyahDelay":0.1,"BwKitKaliyahNoSlow":true,"BwKitKaliyahRange":18,"BwKitKaliyahStacks":1,"BwKitKrystal":false,"BwKitLani":false,"BwKitLaniDelay":5,"BwKitLaniEnemyUse":false,"BwKitLasso":false,"BwKitLassoInvisible":true,"BwKitLassoNpcs":false,"BwKitLassoPlayers":true,"BwKitLassoRange":22,"BwKitLassoRateHigh":0.12,"BwKitLassoRateLow":0.05,"BwKitLassoSwitch":0.02,"BwKitLassoTargetPriority":"Players","BwKitLassoWalls":true,"BwKitLumen":false,"BwKitLumenDelay":0.1,"BwKitLumenFull":true,"BwKitLumenInvisible":true,"BwKitLumenNpcs":false,"BwKitLumenPlayers":true,"BwKitLumenRange":60,"BwKitLumenTargetPriority":"Players","BwKitLumenWalls":true,"BwKitMarina":false,"BwKitMarinaRange":50,"BwKitMarrow":false,"BwKitMarrowHealth":45,"BwKitMarrowInvisible":true,"BwKitMarrowMode":"Both","BwKitMarrowNpcs":true,"BwKitMarrowPlayers":true,"BwKitMarrowRange":12,"BwKitMarrowTargetPriority":"Players","BwKitMarrowWalls":true,"BwKitMartin":false,"BwKitMartinDelay":0,"BwKitMartinInvisible":true,"BwKitMartinNpcs":false,"BwKitMartinPlayers":true,"BwKitMartinRange":22,"BwKitMartinTargetPriority":"Players","BwKitMartinWalls":true,"BwKitMelody":false,"BwKitMelodyBack":true,"BwKitMelodyHotbar":false,"BwKitMelodyRange":51,"BwKitMelodySelf":true,"BwKitMelodyTeam":true,"BwKitMetal":false,"BwKitMetalAnimation":true,"BwKitMetalDelay":0.2,"BwKitMetalHeld":false,"BwKitMetalRange":8,"BwKitMetalStreamer":false,"BwKitMiner":false,"BwKitMushroom":false,"BwKitMushroomDelay":0.5,"BwKitMushroomIngredient":"Mushrooms","BwKitNahila":false,"BwKitNahilaHealth":60,"BwKitNahilaRange":25,"BwKitNahilaTeam":true,"BwKitNazar":false,"BwKitNazarConsume":true,"BwKitNazarEmpower":true,"BwKitNazarForce":35,"BwKitNazarHealth":70,"BwKitNazarRange":25,"BwKitNoelle":false,"BwKitNoelleHeld":false,"BwKitNoelleNotify":false,"BwKitNyx":false,"BwKitNyxInvisible":true,"BwKitNyxNpcs":false,"BwKitNyxPlayers":true,"BwKitNyxTargetPriority":"Players","BwKitNyxWalls":true,"BwKitPyro":false,"BwKitPyroDelay":0.1,"BwKitPyroheat":true,"BwKitPyropower":true,"BwKitPyrorange":true,"BwKitRagnar":false,"BwKitRamil":false,"BwKitRamilInvisible":true,"BwKitRamilMoving":false,"BwKitRamilNpcs":false,"BwKitRamilPlayers":true,"BwKitRamilRange":25,"BwKitRamilTargetPriority":"Players","BwKitRamilTornado":25,"BwKitRamilWalls":true,"BwKitRegent":false,"BwKitRegentFall":10,"BwKitRegentHeight":15,"BwKitRegentHeld":false,"BwKitRegentLegit":false,"BwKitRegentSwitch":0.05,"BwKitSheep":false,"BwKitSheepDelay":0.1,"BwKitSheepInfinite":false,"BwKitSheepRange":20,"BwKitShielder":false,"BwKitShielderDelay":2,"BwKitShielderRange":25,"BwKitSigrid":false,"BwKitSigridCharge":false,"BwKitSigridChargeRange":20,"BwKitSigridCombat":false,"BwKitSigridInvisible":true,"BwKitSigridNpcs":true,"BwKitSigridPlayers":true,"BwKitSigridRange":40,"BwKitSigridTargetPriority":"Players","BwKitSigridWalls":true,"BwKitSilas":false,"BwKitSilasRange":30,"BwKitSilasShield":true,"BwKitSilasSwap":true,"BwKitSkoll":false,"BwKitSkollAim":true,"BwKitSkollDetonate":true,"BwKitSkollHealth":30,"BwKitSkollInvisible":true,"BwKitSkollNpcs":false,"BwKitSkollPlayers":true,"BwKitSkollRange":50,"BwKitSkollSort":"Distance","BwKitSkollTargetPriority":"Players","BwKitSkollWalls":true,"BwKitSkollWhen":"Low health","BwKitSmoke":false,"BwKitSmokeDelay":5,"BwKitSmokeHealth":50,"BwKitSmokeRange":25,"BwKitSophia":false,"BwKitSophiaRange":22,"BwKitSophiaRateHigh":0.12,"BwKitSophiaRateLow":0.05,"BwKitSophiaSwitch":0.02,"BwKitSpy":false,"BwKitSpyDetector":true,"BwKitSpyFisher":true,"BwKitStar":false,"BwKitStarAnimation":true,"BwKitStarDelay":0.2,"BwKitStarRange":12,"BwKitStarStreamer":false,"BwKitStyx":false,"BwKitTaliyah":false,"BwKitTaliyahAmount":2,"BwKitTaliyahDiamond":true,"BwKitTaliyahEmerald":true,"BwKitTaliyahIron":true,"BwKitTrap":false,"BwKitTrapAmount":3,"BwKitTrapBack":true,"BwKitTrapDelay":0.5,"BwKitTrapDetonate":true,"BwKitTrapInvisible":true,"BwKitTrapMode":"Bed ring","BwKitTrapNotify":false,"BwKitTrapNpcs":false,"BwKitTrapPlaceRange":30,"BwKitTrapPlayers":true,"BwKitTrapRadius":2,"BwKitTrapTargetPriority":"Players","BwKitTrapWalls":false,"BwKitTriton":false,"BwKitTritonBack":true,"BwKitTritonBackHigh":0.2,"BwKitTritonBackLow":0.1,"BwKitTritonHeld":false,"BwKitTritonLegit":true,"BwKitTritonSearch":40,"BwKitTritonSpeed":60,"BwKitTrixie":false,"BwKitTrixieHealth":40,"BwKitTrixieInvisible":true,"BwKitTrixieNpcs":true,"BwKitTrixiePlayers":true,"BwKitTrixieRange":40,"BwKitTrixieRewind":true,"BwKitTrixieTargetPriority":"Players","BwKitTrixieWalls":true,"BwKitTrixieWarp":true,"BwKitUma":false,"BwKitUmaAnimation":true,"BwKitUmaAttack":true,"BwKitUmaDiamond":true,"BwKitUmaDrops":true,"BwKitUmaEmerald":true,"BwKitUmaHeal":true,"BwKitUmaHeld":true,"BwKitUmaRange":50,"BwKitUmaSummon":false,"BwKitVanessa":false,"BwKitVoidKnight":false,"BwKitVoidKnightAscend":true,"BwKitVoidKnightEmerald":true,"BwKitVoidKnightIron":true,"BwKitVoidKnightKeep":0,"BwKitVoidKnightRange":30,"BwKitWarden":false,"BwKitWardenRange":25,"BwKitWarrior":false,"BwKitWarriorRange":14,"BwKitWhim":false,"BwKitWhimInvisible":true,"BwKitWhimNpcs":false,"BwKitWhimPlayers":true,"BwKitWhimRange":22,"BwKitWhimRateHigh":0.12,"BwKitWhimRateLow":0.05,"BwKitWhimSwitch":0.02,"BwKitWhimTargetPriority":"Players","BwKitWhimWalls":true,"BwKitWhisper":false,"BwKitWhisperAuto":false,"BwKitWhisperCircle":false,"BwKitWhisperCircleFilled":false,"BwKitWhisperFly":true,"BwKitWhisperFov":150,"BwKitWhisperFovCheck":false,"BwKitWhisperHeal":true,"BwKitWhisperHealth":99,"BwKitXurot":false,"BwKitXurotDelay":0.5,"BwKitXurotRange":120,"BwKitYeti":false,"BwKitYetiRange":30,"BwKitZeno":false,"BwKitZenoAfk":false,"BwKitZenoDelay":0.5,"BwKitZenoHeld":true,"BwKitZenoInvisible":true,"BwKitZenoNpcs":false,"BwKitZenoPlayers":true,"BwKitZenoRange":35,"BwKitZenoStorm":false,"BwKitZenoStrike":true,"BwKitZenoTargetPriority":"Players","BwKitZenoWalls":true,"BwKitZenoWave":false,"BwKitZenoWaveRange":12,"BwKitZephyr":false,"BwKitZephyrLead":0.15,"BwKitZola":false,"BwKitZolaMode":"On See","BwKitZolaRange":30,"BwKrystal":false,"BwKrystalKit":true,"BwLongJump":false,"BwLongJumpCamera":false,"BwLongJumpSpeed":37,"BwMatchDodge":false,"BwMatchDodgeMode":"Auto","BwMatchDodgePlayers":false,"BwMatchDodgeRank":true,"BwMatchDodgeSkill":true,"BwMatchDodgeTimeout":45,"BwMemory":false,"BwMotionBlur":false,"BwMotionBlurMax":14,"BwMotionBlurMove":2,"BwNickHider":false,"BwNickHiderLevel":false,"BwNickHiderName":"hidden","BwNickHiderOthers":false,"BwNickHiderTags":false,"BwNoClickDelay":false,"BwNoClickDelayDrill":true,"BwNoClickDelayLock":false,"BwNoFall":false,"BwNoFallDamage":0,"BwNoSlow":false,"BwNuker":false,"BwNukerAngle":60,"BwNukerAnimation":"No Animation","BwNukerBeds":true,"BwNukerBeehive":true,"BwNukerBlocks":"","BwNukerCrosshair":false,"BwNukerCustomBar":true,"BwNukerDelay":0.25,"BwNukerEffects":true,"BwNukerLegit":true,"BwNukerLegitSwitch":false,"BwNukerOre":true,"BwNukerOwn":false,"BwNukerPlayerCheck":false,"BwNukerRange":30,"BwNukerRate":60,"BwNukerSort":"Health","BwNukerSwitchHigh":0.3,"BwNukerSwitchLow":0.15,"BwNukerTesla":true,"BwNukerTools":false,"BwPearlAggro":false,"BwPearlAggroBack":true,"BwPearlAggroBackHigh":0.2,"BwPearlAggroBackLow":0.1,"BwPearlAggroCheck":true,"BwPearlAggroCooldown":1,"BwPearlAggroHealth":0,"BwPearlAggroHeld":false,"BwPearlAggroLegit":true,"BwPearlAggroLimit":150,"BwPhaseMine":false,"BwPickUp":false,"BwPickUpFeet":false,"BwPickUpRange":10,"BwPing":false,"BwPotionStatus":false,"BwPotionStatusPositive":true,"BwProjAim":false,"BwProjAimBlacklist":"telepearl","BwProjAimCharge":true,"BwProjAimFov":1000,"BwProjAimFovFilled":false,"BwProjAimFovHue":0,"BwProjAimFovSat":1,"BwProjAimFovThickness":1,"BwProjAimInvisible":true,"BwProjAimLeadH":1,"BwProjAimLeadV":1,"BwProjAimMilo":true,"BwProjAimNpcs":false,"BwProjAimOther":true,"BwProjAimPlayers":true,"BwProjAimPots":true,"BwProjAimRange":1000,"BwProjAimShowFov":false,"BwProjAimTargetPriority":"Players","BwProjAimWalls":true,"BwProjAura":false,"BwProjAuraAfk":false,"BwProjAuraDelayMax":0.12,"BwProjAuraDelayMin":0.05,"BwProjAuraInvisible":true,"BwProjAuraNpcs":false,"BwProjAuraPlayers":true,"BwProjAuraProjectiles":"arrow, snowball","BwProjAuraRange":50,"BwProjAuraTargetPriority":"Players","BwProjAuraWalls":true,"BwReach":false,"BwReachAirMax":100,"BwReachAirMin":100,"BwReachAttack":14.9,"BwReachBreak":false,"BwReachBreakRange":30,"BwReachDisplay":false,"BwReachPlace":false,"BwReachPlaceRange":18,"BwReachSword":true,"BwScaffold":false,"BwScaffoldCount":false,"BwScaffoldDiagonal":true,"BwScaffoldDown":true,"BwScaffoldExpand":1,"BwScaffoldHud":"0,60","BwScaffoldHue":0,"BwScaffoldItems":false,"BwScaffoldMouse":false,"BwScaffoldSat":1,"BwScaffoldTower":true,"BwScaffoldVisual":false,"BwSetEmote":false,"BwSetEmoteName":"2 Year Anniversary Baker","BwSilentAim":false,"BwSilentAimBlacklist":"gloop, telepearl","BwSilentAimFov":1000,"BwSilentAimHeadHigh":0,"BwSilentAimHeadLow":0,"BwSilentAimHitHigh":100,"BwSilentAimHitLow":100,"BwSilentAimInvisible":true,"BwSilentAimMilo":true,"BwSilentAimNpcs":false,"BwSilentAimOther":true,"BwSilentAimPlayers":true,"BwSilentAimTargetPriority":"Players","BwSilentAimWalls":true,"BwSpeed":false,"BwSpeedAlwaysJump":false,"BwSpeedBoost":false,"BwSpeedJump":false,"BwSpeedMode":"Blatant","BwSpeedValue":23,"BwSpeedWall":true,"BwSpeedmeter":false,"BwSpider":false,"BwSpiderClimb":false,"BwSpiderMode":"Velocity","BwSpiderSpeed":30,"BwSprint":true,"BwStaffDetector":true,"BwStaffMode":"Uninject","BwStaffViewer":false,"BwStorageEsp":false,"BwStorageEspBackground":true,"BwStorageEspHue":0,"BwStorageEspItems":"","BwStorageEspSat":1,"BwStunEffects":false,"BwStunLasso":false,"BwStunTraps":false,"BwTimeChanger":false,"BwTimeChangerTime":12,"BwTrigger":false,"BwTriggerAfk":false,"BwTriggerAngle":0,"BwTriggerBoxSpeed":0.9,"BwTriggerBoxStyle":"Bounce","BwTriggerColorHue":1,"BwTriggerContinue":false,"BwTriggerContinueTime":0.4,"BwTriggerCpsMax":7,"BwTriggerCpsMin":7,"BwTriggerInvisible":true,"BwTriggerItems":true,"BwTriggerMouse":false,"BwTriggerNpcs":true,"BwTriggerPlayers":true,"BwTriggerRange":18,"BwTriggerRegion":true,"BwTriggerShow":false,"BwTriggerTargetPriority":"Players","BwTriggerWalls":true,"BwVelocity":true,"BwVelocityAfk":false,"BwVelocityAfkTime":10,"BwVelocityChanceMax":70,"BwVelocityChanceMin":50,"BwVelocityHorizontal":93,"BwVelocityTargeting":true,"BwVelocityVertical":100,"BwViewModel":false,"BwViewModelDepth":0.8,"BwViewModelFillHue":0,"BwViewModelFillSat":0,"BwViewModelHorizontal":0.8,"BwViewModelNoBob":true,"BwViewModelOutlineHue":0,"BwViewModelOutlineSat":1,"BwViewModelRotX":0,"BwViewModelRotY":0,"BwViewModelRotZ":0,"BwViewModelSize":1,"BwViewModelVertical":-0.2,"BwViewModelVisuals":false,"BwVoidDrop":false,"BwVoidDropOwl":true,"BwVoidDropReset":false,"BwWinEffect":false,"BwWinEffectName":"Angel Wings"}]==],
			["Blatant"] = [==[{"BwAim":false,"BwAntiAfk":true,"BwAntiFall":true,"BwAntiSuffocate":true,"BwAntiVoidFlag":true,"BwArmorSwitch":false,"BwAura":false,"BwAutoBank":false,"BwAutoBuy":false,"BwAutoConsume":true,"BwAutoDavey":false,"BwAutoFish":false,"BwAutoGamble":false,"BwAutoHotbar":false,"BwAutoPearl":true,"BwAutoQueue":false,"BwAutoShoot":false,"BwAutoSteal":false,"BwAutoTool":true,"BwBedAlarm":true,"BwBedAssist":false,"BwBedBreakEffect":false,"BwBedEsp":true,"BwBedPlates":false,"BwBedProtector":false,"BwBlockIn":false,"BwBlockOverlay":false,"BwCannon":false,"BwChams":true,"BwCheatDetector":false,"BwChestSplit":false,"BwChestSteal":true,"BwClicker":false,"BwClock":false,"BwClutch":true,"BwCompass":false,"BwCoords":false,"BwCropEsp":false,"BwCrossHair":false,"BwCrosshairPlace":false,"BwDamageIndicator":false,"BwDaveyAim":false,"BwDeviceSpoofer":false,"BwEsp":true,"BwFFlagEditor":false,"BwFakeLag":false,"BwFastBreak":true,"BwFastConsume":true,"BwFastPrompt":true,"BwFly":false,"BwFov":false,"BwFps":false,"BwFpsBooster":false,"BwFpsUnlocker":false,"BwFreecam":false,"BwHeadBlock":false,"BwHighJump":false,"BwHitBoxes":true,"BwHitColor":false,"BwHitFix":true,"BwHitreg":false,"BwInfFly":false,"BwInfJump":true,"BwItemEsp":true,"BwKeepSprint":true,"BwKeystrokes":false,"BwKillaura":true,"BwKillauraAfk":false,"BwKillauraAirMax":100,"BwKillauraAirMin":100,"BwKillauraAngle":360,"BwKillauraAttack":19,"BwKillauraFast":true,"BwKillauraInvisible":false,"BwKillauraItems":false,"BwKillauraMouse":false,"BwKillauraNpcs":true,"BwKillauraPlayers":true,"BwKillauraSwing":40,"BwKillauraSwingMax":0.11,"BwKillauraSwingMin":0.11,"BwKillauraSwingOnly":false,"BwKillauraWalls":false,"BwKitAbaddon":false,"BwKitAdetunde":false,"BwKitAgni":false,"BwKitArachne":false,"BwKitBeekeeper":false,"BwKitBounty":false,"BwKitBuilder":false,"BwKitCaitlyn":false,"BwKitCard":false,"BwKitCobalt":false,"BwKitCogsworth":false,"BwKitConqueror":false,"BwKitCrocowolf":false,"BwKitCyber":false,"BwKitDisplay":false,"BwKitDragonSword":false,"BwKitDrill":false,"BwKitElder":false,"BwKitEldric":false,"BwKitElektra":false,"BwKitEmber":false,"BwKitEsp":true,"BwKitEvelynn":false,"BwKitExtender":false,"BwKitFalconer":false,"BwKitFarmer":false,"BwKitFlora":false,"BwKitFreiya":false,"BwKitGingerbread":false,"BwKitGrim":false,"BwKitGrove":false,"BwKitHannah":false,"BwKitHephaestus":false,"BwKitJade":false,"BwKitKaida":false,"BwKitKaliyah":false,"BwKitKrystal":false,"BwKitLani":false,"BwKitLasso":false,"BwKitLucia":false,"BwKitLumen":false,"BwKitMarina":false,"BwKitMarrow":false,"BwKitMartin":false,"BwKitMelody":false,"BwKitMetal":false,"BwKitMimic":false,"BwKitMiner":false,"BwKitMushroom":false,"BwKitNahila":false,"BwKitNazar":false,"BwKitNecromancer":false,"BwKitNoelle":false,"BwKitNyx":false,"BwKitPyro":false,"BwKitRagnar":false,"BwKitRamil":false,"BwKitRaven":false,"BwKitRegent":false,"BwKitSheep":false,"BwKitShielder":false,"BwKitSigrid":false,"BwKitSilas":false,"BwKitSkoll":false,"BwKitSmoke":false,"BwKitSophia":false,"BwKitSpy":false,"BwKitStar":false,"BwKitStyx":false,"BwKitTaliyah":false,"BwKitTerra":false,"BwKitTrap":false,"BwKitTriton":false,"BwKitTrixie":false,"BwKitUma":false,"BwKitVanessa":false,"BwKitVoidKnight":false,"BwKitVulcan":false,"BwKitWarden":false,"BwKitWarrior":false,"BwKitWhim":false,"BwKitWhisper":false,"BwKitXurot":false,"BwKitYeti":false,"BwKitYuzi":false,"BwKitZeno":false,"BwKitZephyr":false,"BwKitZola":false,"BwKrystal":false,"BwLongJump":false,"BwMatchDodge":false,"BwMatchHistory":false,"BwMemory":false,"BwMotionBlur":false,"BwNickHider":false,"BwNoClickDelay":true,"BwNoFall":true,"BwNoSlow":true,"BwNuker":true,"BwPearlAggro":false,"BwPhaseMine":false,"BwPhasePlace":false,"BwPickUp":true,"BwPing":false,"BwPotionStatus":false,"BwProjAim":true,"BwProjAimInvisible":false,"BwProjAimNpcs":true,"BwProjAimPlayers":true,"BwProjAimWalls":false,"BwProjAura":true,"BwProjAuraInvisible":false,"BwProjAuraNpcs":true,"BwProjAuraPlayers":true,"BwProjAuraWalls":false,"BwPromptReach":false,"BwReach":true,"BwReachDisplay":false,"BwScaffold":false,"BwSetEmote":false,"BwShaders":false,"BwSilentAim":true,"BwSilentAimInvisible":false,"BwSilentAimNpcs":true,"BwSilentAimPlayers":true,"BwSilentAimWalls":false,"BwSpeed":true,"BwSpeedmeter":false,"BwSpider":true,"BwSprint":true,"BwStaffDetector":true,"BwStorageEsp":true,"BwStunDisabler":true,"BwTimeChanger":false,"BwTrigger":false,"BwVelocity":true,"BwVelocityAfk":false,"BwVelocityChanceMax":100,"BwVelocityChanceMin":100,"BwVelocityHorizontal":0,"BwVelocityTargeting":false,"BwVelocityVertical":0,"BwViewModel":false,"BwVoidDrop":false,"BwWinEffect":false}]==],
		}
		--@PROFILES_END@
		pcall(function()
			if not isfolder("BedWars") then
				makefolder("BedWars")
			end
			if not isfolder(PROFILE_FOLDER) then
				makefolder(PROFILE_FOLDER)
			end
			for name, text in pairs(BUILTIN) do
				if not isfile(profilePath(name)) or Config.BuiltinProfiles ~= "1" then
					writefile(profilePath(name), text)
				end
			end
			Config.BuiltinProfiles = "1"
		end)
		drawProfiles()
		profileRow.MouseButton1Click:Connect(function()
			profiles.Visible = not profiles.Visible
			remember("Profiles", "hidden", not profiles.Visible)
		end)
		-- ── search ──
		function applyFilter()
			local wanted = search.Text:lower():gsub("%s", "")
			for _, entry in ipairs(rows) do
				local shown = (wanted == "" or entry.name:lower():find(wanted, 1, true) ~= nil) and (not favOnly or favorites[entry.name] == true)
				entry.row.Visible = shown
				if entry.holder and not shown then
					entry.holder.Visible = false
				end
			end
		end
		search:GetPropertyChangedSignal("Text"):Connect(applyFilter)
		-- ── settings: the ring button turns the main window into its settings pages ──
		local views, viewRefresh, currentView = {}, {}, "Home"
		local backButton = label({ Name = "BackButton", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, PAD - s(2), 0.5, 0), Size = UDim2.fromOffset(s(20), s(20)), Text = "<", TextSize = s(14), FontFace = SANS_BOLD, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, Visible = false }, mainHeader, "TextButton")
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, backButton)
		local closeButton = label({ Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD + s(2), 0.5, 0), Size = UDim2.fromOffset(s(22), s(22)), Text = "\u{00D7}", TextSize = s(22), TextXAlignment = Enum.TextXAlignment.Center, Visible = false }, mainHeader, "TextButton")
		local PARENT = { Settings = "Home", General = "Settings", GUI = "Settings", Notifications = "Settings" }
		local function view(name)
			local frame = make("Frame", { Name = name, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 50 }, mainBody)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			views[name], viewRefresh[name] = frame, {}
			return frame, viewRefresh[name]
		end
		local function showView(name)
			currentView = name
			local home = name == "Home"
			for _, part in ipairs(homeParts) do
				part.Visible = home
			end
			for key, frame in pairs(views) do
				frame.Visible = key == name
			end
			local logo = mainHeader:FindFirstChild("Logo")
			if logo then
				logo.Visible = home
			end
			gear.Visible, backButton.Visible, closeButton.Visible = home, not home, not home
			mainCaption.Text = home and (logo and "" or "Potent Hub") or name
			mainCaption.Position = UDim2.fromOffset(home and PAD or (PAD + s(32)), 0)
			mainCaption.FontFace, mainCaption.TextSize = home and SANS_BOLD or SANS, home and s(22) or s(17)
			if viewRefresh[name] then
				fire(viewRefresh[name])
			end
		end
		gear.MouseButton1Click:Connect(function()
			showView("Settings")
		end)
		backButton.MouseButton1Click:Connect(function()
			showView(PARENT[currentView] or "Home")
		end)
		closeButton.MouseButton1Click:Connect(function()
			showView("Home")
		end)
		local function navRow(parent, text, order, target)
			local button = label({ Size = UDim2.new(1, 0, 0, ROW), Text = "", LayoutOrder = order }, parent, "TextButton")
			local caption = label({ Position = UDim2.fromOffset(PAD - s(2), 0), Size = UDim2.new(1, -PAD * 2 - s(20), 1, 0), Text = text }, button)
			local arrow = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, 0), Size = UDim2.fromOffset(s(16), ROW), Text = ">", TextSize = s(15), TextXAlignment = Enum.TextXAlignment.Center }, button)
			arrowHead(arrow)
			button.MouseButton1Click:Connect(function()
				showView(target)
			end)
			return caption
		end
		local rebinding = false
		local potentSwitch
		do
			local frame, refresh = view("Settings")
			local captions = { navRow(frame, "General", 1, "General"), navRow(frame, "GUI", 2, "GUI"), navRow(frame, "Notifications", 3, "Notifications") }
			-- the accent color: one hue line
			local themeRow = optionRow(frame, s(72), 4)
			local themeName = label({ Position = UDim2.fromOffset(PAD - s(2), s(8)), Size = UDim2.new(0.5, 0, 0, s(18)), Text = "GUI Theme", TextSize = s(12) }, themeRow)
			local themeHex = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD - s(16), 0, s(8)), Size = UDim2.new(0.4, 0, 0, s(18)), Text = "", TextSize = s(12), TextXAlignment = Enum.TextXAlignment.Right }, themeRow)
			local themeDot = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD + s(2), 0, s(10)), Size = UDim2.fromOffset(s(13), s(13)), BorderSizePixel = 0 }, themeRow)
			make("UICorner", { CornerRadius = UDim.new(0, s(4)) }, themeDot)
			local track = label({ Position = UDim2.new(0, PAD - s(2), 0, s(38)), Size = UDim2.new(1, -PAD * 2 + s(4), 0, s(18)), Text = "" }, themeRow, "TextButton")
			local line = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, s(3)), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, track)
			local stops = {}
			for index = 0, 6 do
				table.insert(stops, ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6 * 0.999, 0.75, 0.9)))
			end
			make("UIGradient", { Color = ColorSequence.new(stops) }, line)
			local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(15), s(15)), BorderSizePixel = 0 }, track)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
			local function paintTheme()
				local hue = roles().Accent:ToHSV()
				knob.Position, knob.BackgroundColor3, themeDot.BackgroundColor3 = UDim2.fromScale(hue, 0.5), roles().Accent, roles().Accent
				themeHex.Text = "#" .. roles().Accent:ToHex():upper()
				local soft = roles().Muted:Lerp(roles().Font, 0.45)
				themeName.TextColor3, themeHex.TextColor3 = soft, roles().Muted
			end
			local sliding = false
			local function setHue(x)
				local hue = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 0.999)
				pcall(UI.useTheme, { ThemeAccent = Color3.fromHSV(hue, 0.96, 0.52):ToHex() })
				paintTheme()
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = true
					setHue(input.Position.X)
				end
			end)
			table.insert(B.connections, inputService.InputChanged:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
					setHue(input.Position.X)
				end
			end))
			table.insert(B.connections, inputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = false
				end
			end))
			local bindRow = label({ Size = UDim2.new(1, 0, 0, ROW), Text = "", LayoutOrder = 5 }, frame, "TextButton")
			local bindCaption = label({ Position = UDim2.fromOffset(PAD - s(2), 0), Size = UDim2.new(0.6, 0, 1, 0), Text = "Rebind GUI" }, bindRow)
			local bindChip = label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD + s(2), 0.5, 0), Size = UDim2.fromOffset(s(84), s(26)), Text = "", TextSize = s(13), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, TextTruncate = Enum.TextTruncate.AtEnd }, bindRow)
			make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, bindChip)
			bindRow.MouseButton1Click:Connect(function()
				rebinding = true
				bindChip.Text = "PRESS A KEY"
			end)
			local foot = label({ Size = UDim2.new(1, -s(6), 0, s(26)), Text = "Potent Hub", TextSize = s(11), TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = 6 }, frame)
			table.insert(refresh, function()
				for _, caption in ipairs(captions) do
					caption.TextColor3 = roles().Font
				end
				paintTheme()
				bindCaption.TextColor3, foot.TextColor3 = roles().Font, roles().Muted
				bindChip.BackgroundColor3, bindChip.TextColor3 = roles().Outline, roles().Muted
				if not rebinding then
					bindChip.Text = tostring(Config.MenuKey):upper()
				end
			end)
		end
		do
			local frame, refresh = view("General")
			make("UIPadding", { PaddingTop = UDim.new(0, s(4)), PaddingBottom = UDim.new(0, s(8)) }, frame)
			optionButton(frame, { label = "Self destruct", action = function()
				task.defer(function()
					pcall(B.detach)
				end)
			end }, 1, refresh)
			optionButton(frame, { label = "Potent menu", action = function()
				task.defer(function()
					potentSwitch()
				end)
			end }, 2, refresh)
			optionButton(frame, { label = "Restore built-in profiles", action = function()
				Config.BuiltinProfiles = ""
				return "Done on next load"
			end }, 3, refresh)
		end
		do
			local frame, refresh = view("GUI")
			optionToggle(frame, { label = "Blur background", key = "V4Blur" }, 1, refresh)
			optionSlider(frame, { label = "Blur intensity", key = "V4BlurSize", min = 1, max = 56, step = 1 }, 2, refresh)
			optionToggle(frame, { label = "GUI shadows", key = "V4Shadows" }, 3, refresh)
			optionToggle(frame, { label = "GUI bind indicator", key = "V4BindIcons" }, 4, refresh)
			optionToggle(frame, { label = "Show tooltips", key = "V4Tips" }, 5, refresh)
			optionToggle(frame, { label = "Auto rescale", key = "V4Rescale" }, 6, refresh)
			optionToggle(frame, { label = "Show legit mode", key = "V4Legit" }, 7, refresh)
			local function resetPlaces()
				saved = {}
				Config.V4Windows = ""
				for _, entry in pairs(windows) do
					entry.frame.Position = UDim2.fromOffset(entry.x, entry.y)
					if entry.frame.Name ~= "Main" then
						entry.frame.Visible = not entry.hidden
					end
				end
				return "Done"
			end
			optionButton(frame, { label = "Reset GUI positions", action = resetPlaces }, 8, refresh)
			optionButton(frame, { label = "Sort GUI", action = resetPlaces }, 9, refresh)
		end
		do
			local frame, refresh = view("Notifications")
			optionToggle(frame, { label = "Notifications", key = "V4Notify" }, 1, refresh)
			optionToggle(frame, { label = "Toggle alert", key = "V4ToggleAlert" }, 2, refresh)
		end
		function alertToggle(entry)
			if Config.V4Notify == true and Config.V4ToggleAlert ~= false then
				pcall(function()
					game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Potent Hub", Text = entry.name .. (Config[entry.key] == true and " enabled" or " disabled"), Duration = 2 })
				end)
			end
		end
		local blur = game:GetService("Lighting"):FindFirstChild("PotentV4Blur") or make("BlurEffect", { Name = "PotentV4Blur", Size = 24, Enabled = false }, game:GetService("Lighting"))
		local potentPanel
		local function findPanel()
			if not (potentPanel and potentPanel.Parent) then
				local hubGui = guiParent:FindFirstChild("BedWarsUI")
				potentPanel = hubGui and hubGui:FindFirstChild("Panel")
			end
			return potentPanel
		end
		local function paintAll()
			fire(repaint)
			for _, entry in ipairs(rows) do
				paintRow(entry)
				if entry.holder and entry.holder.Visible then
					entry.holder.BackgroundColor3 = roles().Main
					fire(entry.refreshers)
				end
			end
			for _, parts in pairs(categoryButtons) do
				parts.caption.TextColor3, parts.arrow.TextColor3 = roles().Accent, roles().Muted
				parts.glyph(roles().Accent)
			end
			divider.BackgroundColor3, misc.TextColor3, misc.BackgroundColor3 = roles().Background, roles().Muted, roles().Background
			strip.BackgroundColor3 = roles().Main
			starButton.TextColor3 = favOnly and roles().Accent or roles().Muted
			legitButton.Visible = Config.V4Legit ~= false
			legitGlyph(columns.Legit and columns.Legit.frame.Visible and roles().Accent or roles().Muted)
			profileCaption.TextColor3, profileArrow.TextColor3 = roles().Accent, roles().Muted
			profilePill.BackgroundColor3, profilePill.TextColor3 = roles().Background, roles().Muted
			searchBar.BackgroundColor3, search.TextColor3, glassLine.Color, glassHandle.BackgroundColor3 = roles().Background, roles().Font, roles().Muted, roles().Muted
			newName.BackgroundColor3, newName.TextColor3, newName.PlaceholderColor3 = roles().Background, roles().Font, roles().Muted
			plus.BackgroundColor3 = roles().Accent
			ringLine.Color = roles().Muted
			mainCaption.TextColor3 = roles().Font
			backButton.BackgroundColor3, backButton.TextColor3, closeButton.TextColor3 = roles().Muted, roles().Background, roles().Muted
			if viewRefresh[currentView] then
				fire(viewRefresh[currentView])
			end
			tipFrame.Visible = tipFrame.Visible and Config.V4Tips ~= false
			profilePill.Text = tostring(Config.Profile or "default")
		end
		local function setStyle(style, show)
			Config.MenuStyle = style
			local panel = findPanel()
			if style == "V4" then
				if panel then
					panel.Visible = false
				end
				paintAll()
				screen.Enabled = show ~= false
			else
				screen.Enabled = false
				if panel and show ~= false then
					panel.Visible = true
				end
			end
			BW.state.menuStyle = style
		end
		BW.setMenuStyle = setStyle
		function potentSwitch()
			showView("Home")
			setStyle("Potent")
		end
		table.insert(B.connections, inputService.InputBegan:Connect(function(input)
			if UI.capturing or inputService:GetFocusedTextBox() or input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			local key = input.KeyCode.Name
			if rebinding then
				rebinding = false
				if key ~= "Escape" then
					Config.MenuKey = key
				end
				return
			end
			if binding then
				local entry = binding
				binding = nil
				binds[entry.name] = (key ~= "Escape" and key ~= "Backspace") and key or nil
				Config.V4Binds = httpService:JSONEncode(binds)
				paintRow(entry)
				return
			end
			for _, entry in ipairs(rows) do
				if binds[entry.name] == key then
					Config[entry.key] = not (Config[entry.key] == true)
					paintRow(entry)
					alertToggle(entry)
					pcall(UI.refreshAll)
				end
			end
			if Config.MenuStyle ~= "V4" then
				return
			end
			if input.KeyCode.Name == Config.MenuKey then
				screen.Enabled = not screen.Enabled
				task.defer(function()
					local panel = findPanel()
					if panel and Config.MenuStyle == "V4" then
						panel.Visible = false
					end
				end)
			end
		end))
		live(function()
			blur.Enabled = screen.Enabled and Config.V4Blur ~= false
			blur.Size = tonumber(Config.V4BlurSize) or 24
			if screen.Enabled then
				paintAll()
			end
		end)
		table.insert(B.connections, { Disconnect = function()
			screen:Destroy()
			blur:Destroy()
		end })
		do
			local page = shellMakePage("Profiles", "Saved sets of every BedWars setting.", "Match")
			shellHeading(page, "Profiles", "left", "Legit and SS carry the settings of your own profiles of those names; Blatant switches on everything that keeps you alive and hitting. Loading one saves what you run now under its own name first.")
			shellCycler(page, "Load profile", function()
				local options = {}
				for _, name in ipairs(profileNames()) do
					table.insert(options, { id = name, name = name })
				end
				return options
			end, function()
				return tostring(Config.Profile or "default")
			end, function(option)
				loadProfile(option.id)
			end)
			shellButton(page, "Save current settings to this profile", function()
				saveProfile(tostring(Config.Profile or "default"))
				return "Saved"
			end)
		end
		-- the switch, in the Universal set
		local page = shellMakePage("V4 layout", "A second menu style: one column of modules per category.", "Universal")
		shellHeading(page, "V4 layout", "left", "Click a module to switch it on or off; the three dots (or a right click) open its options. The ring button in its main window opens its settings, where \"Potent menu\" brings this menu back.")
		shellButton(page, "Use the V4 layout", function()
			setStyle("V4")
			return "Switched"
		end, true)
		BW.state.menuModules = #rows
		BW.menuRegistry = modules
		task.defer(function()
			task.wait(1)
			if Config.MenuStyle == "V4" then
				setStyle("V4", not Config.HideOnExecute)
			end
		end)
	end
end)()
