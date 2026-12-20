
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
	function UI.button(page, text, action, primary, bindKey)
		-- bindKey: the setting that holds a key for this action (the V4 layout shows the row as a key bind)
		record(page, { kind = "button", label = text, action = action, bindKey = bindKey })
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
		if registryLast and registryLast.page == page and #registryLast.rows > 0 and not registryQuiet then
			-- the choices are the players in the match, so the list stays live; the key lets profiles carry it
			registryLast.rows[#registryLast.rows].key = key
		end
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
		if registryLast and registryLast.page == page and #registryLast.rows > 0 and not registryQuiet then
			local last = registryLast.rows[#registryLast.rows]
			last.key, last.list, last.getOptions, last.getLabel, last.onPick = key, list, nil, nil, nil
		end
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
		UI.slider(page, "Projectile Range", "BwAimProjectileRange", 1, 300, 1, studs)
		toggle(page, "Show aim direction", "BwAimShowAim", "Draws an arrow beside your cursor pointing where it is aiming.")
		UI.slider(page, "Aim direction color", "BwAimShowHue", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Saturation", "BwAimShowSat", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Vibrance", "BwAimShowVal", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Opacity", "BwAimShowAlpha", 0, 1, 0.01, percent)
		toggle(page, "Click aim", "BwAimClick", "Only for half a second after each sword swing.")
		toggle(page, "Require mouse down", "BwAimMouse")
		toggle(page, "Strafe increase", "BwAimStrafe")
		pair(page, "Aim speed", "BwAimSpeedMin", "BwAimSpeedMax", 1, 20, tostring)
		UI.slider(page, "Smoothness", "BwAimSmooth", 1, 20, 0.1, tostring)
		UI.slider(page, "Distance", "BwAimDistance", 1, 30, 1, studs)
		UI.slider(page, "Shake", "BwAimShake", 0, 100, 1, tostring)
		UI.slider(page, "Max angle", "BwAimAngle", 1, 360, 1, function(v)
			return v .. " degrees"
		end)
		UI.segmented(page, "Target mode", "BwAimTarget", { "Angle", "Distance", "Health", "Damage", "Threat", "Kit" })
		UI.segmented(page, "Target area", "BwAimArea", { "Center", "Closest", "Head" })
		UI.segmented(page, "Mode", "BwAimMode", { "Simple", "Adaptive" })
		choice(page, "Aim perspective", "BwAimAssistAimPerspective", { "First person", "Third person", "Dynamic" }, "First person: turns your camera, only while zoomed all the way in. Third person: turns your character instead. Dynamic: whichever view you are in.")
		toggle(page, "Limit to items", "BwAimAssistLimitToItems", "Only with a sword in hand, or a launcher while Projectiles is on.")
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
		toggle(page, "Touch place", "BwAutoClickerTouchPlace", "Phones: hold anywhere on the screen to keep placing while a block is in hand.")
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
		UI.segmented(page, "Target Mode", "BwSilentAimMode", { "Distance", "Mouse", "Damage", "Threat", "Kit" })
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
		UI.slider(page, "Horizontal prediction", "BwSilentAimLeadH", 0, 2, 0.01, tostring)
		UI.slider(page, "Vertical prediction", "BwSilentAimLeadV", 0, 2, 0.01, tostring)
		toggle(page, "Show FOV", "BwSilentAimShowFOV", "Draws a circle around your mouse the size of the FOV.")
		UI.slider(page, "FOV color", "BwSilentAimFOVColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "FOV color Saturation", "BwSilentAimFOVColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "FOV color Vibrance", "BwSilentAimFOVColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "FOV color Opacity", "BwSilentAimFOVColorAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "FOV thickness", "BwSilentAimFOVThickness", 1, 10, 0.1, tostring)
		toggle(page, "FOV filled", "BwSilentAimFOVFilled")
		toggle(page, "Server side only", "BwSilentAimServerSideOnly", "Your shot flies where you aimed on your screen; only the server gets the corrected one. Turn the module off and on after changing this.")
		heading(page, "SilentAura", "right")
		toggle(page, "SilentAura", "BwAura")
		targetRows(page, "BwAura", nil)
		UI.slider(page, "Swing time", "BwAuraSwing", 0, 0.5, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Extra swing distance", "BwAuraExtra", 0, 6, 0.2, studs, "Where the swinging starts, before hits can land.")
		UI.slider(page, "Max angle", "BwAuraAngle", 1, 360, 1, function(v)
			return v .. " degrees"
		end)
		pair(page, "Air hit chance", "BwAuraAirMin", "BwAuraAirMax", 0, 100, percent)
		UI.segmented(page, "Target mode", "BwAuraTarget", { "Health", "Distance", "Angle", "Damage", "Threat", "Kit" })
		toggle(page, "Require mouse down", "BwAuraMouse")
		toggle(page, "Swing only", "BwAuraSwingOnly")
		toggle(page, "Show target", "BwAuraShow")
		toggle(page, "Limit to items", "BwAuraItems", "Only with the sword in hand.")
		toggle(page, "Dynamic hits", "BwAuraDynamic", "36 hits every 10 seconds instead of a safe 34.")
		toggle(page, "Silent Aim", "BwAuraSilent", "Hits without turning you. Off really turns you to the target.")
		UI.slider(page, "Aim speed", "BwAuraAimSpeed", 1, 10, 0.2, tostring, "How fast it turns you when Silent Aim is off.")
		UI.segmented(page, "Aim perspective", "BwAuraPerspective", { "Dynamic", "First person", "Third person" })
		toggle(page, "Show aim direction", "BwAuraShowAim", "Draws an arrow at your feet pointing at the target being hit.")
		UI.slider(page, "Target color", "BwAuraTargetHue", 0, 1, 0.01, percent)
		UI.slider(page, "Target color Saturation", "BwAuraTargetSat", 0, 1, 0.01, percent)
		UI.slider(page, "Target color Vibrance", "BwAuraTargetVal", 0, 1, 0.01, percent)
		UI.slider(page, "Target color Opacity", "BwAuraTargetAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Attack color", "BwAuraAttackHue", 0, 1, 0.01, percent)
		UI.slider(page, "Attack color Saturation", "BwAuraAttackSat", 0, 1, 0.01, percent)
		UI.slider(page, "Attack color Vibrance", "BwAuraAttackVal", 0, 1, 0.01, percent)
		UI.slider(page, "Attack color Opacity", "BwAuraAttackAlpha", 0, 1, 0.01, percent)
		local hits = UI.kv(page, "Aura hits sent / landed / farthest")
		live(function()
			hits.Text = ("%d / %d / %.1f studs"):format(BW.state.auraHits or 0, BW.state.auraLanded or 0, BW.state.auraFarthest or 0)
		end)
		choice(page, "Target area", "BwSilentAuraTargetArea", { "Center", "Closest" }, "Where the aura aims: the middle of the body, or the body part nearest your cursor.")
		toggle(page, "Perfect Swing", "BwSilentAuraPerfectSwing", "Swings at the held sword's own attack speed instead of the Swing time slider.")
		UI.slider(page, "Aim direction color", "BwSilentAuraAimDirectionColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Saturation", "BwSilentAuraAimDirectionColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Vibrance", "BwSilentAuraAimDirectionColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Opacity", "BwSilentAuraAimDirectionColorAlpha", 0, 1, 0.01, percent)
		heading(page, "Sprint", "left")
		toggle(page, "Sprint", "BwSprint", "Keeps you sprinting all the time, also after you respawn.")
		heading(page, "TriggerBot", "right")
		toggle(page, "TriggerBot", "BwTrigger")
		targetRows(page, "BwTrigger", nil)
		UI.slider(page, "Range", "BwTriggerRange", 1, 18, 0.1, studs, "Clamped by the reach of what you hold.")
		UI.slider(page, "Angle", "BwTriggerAngle", 0, 360, 1, function(v)
			return v .. " degrees"
		end, "Swings at anything within this cone instead of only the one under the cursor.")
		pair(page, "CPS", "BwTriggerCpsMin", "BwTriggerCpsMax", 1, 9, cps)
		toggle(page, "Limit to items", "BwTriggerItems", "Only with a sword in hand.")
		toggle(page, "Continue after kill", "BwTriggerContinue")
		UI.slider(page, "Continue time", "BwTriggerContinueTime", 0.05, 2, 0.01, function(v)
			return v .. " s"
		end)
		toggle(page, "Require mouse down", "BwTriggerMouse")
		toggle(page, "Select first hit", "BwTriggerFirstHit", "Waits for the opponent to hit you first.")
		toggle(page, "AFK check", "BwTriggerAfk", "Stops after 30 seconds without input.")
		toggle(page, "Show target", "BwTriggerShow")
		toggle(page, "Region check", "BwTriggerRegion", "Also swings when an enemy is inside your sword's hit area, close and in front.")
		UI.segmented(page, "Box Animation", "BwTriggerBoxStyle", { "Bounce", "Linear", "Sine", "Back", "Quad", "Quart", "Quint", "Elastic", "Exponential", "Circular", "Cubic" })
		UI.slider(page, "Animation Speed", "BwTriggerBoxSpeed", 0, 10, 1 / 30, tostring)
		UI.slider(page, "Target Color", "BwTriggerColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Target Color Saturation", "BwTriggerColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Target Color Vibrance", "BwTriggerColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Target Color Opacity", "BwTriggerColorAlpha", 0, 1, 0.01, percent)
		toggle(page, "GUI check", "BwTriggerBotGUICheck", "Does nothing while the inventory, shop or a kit menu is open.")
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
		UI.slider(page, "Color Saturation", "BwAntiFallSat", 0, 1, 0.01, percent)
		UI.slider(page, "Color Vibrance", "BwAntiFallVal", 0, 1, 0.01, percent)
		UI.slider(page, "Color Opacity", "BwAntiFallAlpha", 0, 1, 0.01, percent)
		toggle(page, "Show your desync position", "BwAntiFallShow", "Desync mode: a ghost marks where you are put back.")
		UI.slider(page, "Visual Color", "BwAntiFallShowHue", 0, 1, 0.01, percent)
		UI.slider(page, "Visual Color Saturation", "BwAntiFallShowSat", 0, 1, 0.01, percent)
		UI.slider(page, "Visual Color Vibrance", "BwAntiFallShowVal", 0, 1, 0.01, percent)
		UI.slider(page, "Visual Color Opacity", "BwAntiFallShowAlpha", 0, 1, 0.01, percent)
		toggle(page, "Work on flag", "BwAntiFallWorkOnFlag", "AntiFall keeps working after the game has flagged you and taken over your character.")
		heading(page, "AntiVoidFlag", "right")
		toggle(page, "AntiVoidFlag", "BwAntiVoidFlag", "Takes your character back when the server pulls you back over the void, and puts you on the nearest edge.")
		heading(page, "CannonSpeed", "left")
		toggle(page, "CannonSpeed", "BwCannon", "Makes you go faster with a cannon.")
		UI.slider(page, "Speed", "BwCannonSpeed", 1, 400, 1, studs)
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
		toggle(page, "Pop Balloons", "BwFlyPopBalloons", "Lets go of your inflated balloons when Fly switches off.")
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
		UI.segmented(page, "Mode", "BwInfJumpMode", { "Velocity", "Jump" })
		toggle(page, "TP down", "BwInfJumpTpDown")
		heading(page, "KeepSprint", "right")
		toggle(page, "KeepSprint", "BwKeepSprint", "Lets you sprint with a speed potion.")
		heading(page, "Killaura", "left")
		toggle(page, "Killaura", "BwKillaura")
		targetRows(page, "BwKillaura", nil)
		UI.slider(page, "Swing range", "BwKillauraSwing", 1, 40, 1, studs)
		UI.slider(page, "Attack range", "BwKillauraAttack", 1, 19, 0.1, studs, "Maximum distance to attack a target.")
		UI.button(page, "Sync to legit ranges", function()
			-- both ranges drop to what the best sword you carry reaches by hand (14.4 without one)
			local reach = 14.4
			pcall(function()
				local metas, best = BW.game.items() or {}, -1
				for _, item in ipairs(BW.inventoryItems()) do
					local sword = metas[item.itemType] and metas[item.itemType].sword
					if sword and (sword.damage or 0) > best then
						best, reach = sword.damage or 0, sword.attackRange or 14.4
					end
				end
			end)
			Config.BwKillauraSwing, Config.BwKillauraAttack = reach, reach
			pcall(UI.refreshAll)
			return "Set to " .. reach
		end)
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
		UI.segmented(page, "Target mode", "BwKillauraTarget", { "Damage", "Distance", "Health", "Angle", "Threat", "Kit" })
		toggle(page, "Require mouse down", "BwKillauraMouse")
		toggle(page, "AFK check", "BwKillauraAfk", "Stops after 30 seconds without input.")
		toggle(page, "No swing", "BwKillauraNoSwing")
		toggle(page, "Face target", "BwKillauraFace", "Turns your character toward the target it attacks.")
		toggle(page, "Limit to items", "BwKillauraItems", "Only attacks when the sword is held.")
		toggle(page, "Swing only", "BwKillauraSwingOnly", "Only attacks while you are swinging yourself.")
		toggle(page, "Show target", "BwKillauraShow")
		UI.segmented(page, "Box Animation", "BwKillauraBoxStyle", { "Bounce", "Linear", "Sine", "Back", "Quad", "Quart", "Quint", "Elastic", "Exponential", "Circular", "Cubic" })
		UI.slider(page, "Start Animation Speed", "BwKillauraBoxStart", 0, 10, 1 / 30, function(v)
			return tostring(v)
		end)
		UI.slider(page, "End Animation Speed", "BwKillauraBoxEnd", 0, 10, 1 / 30, function(v)
			return tostring(v)
		end)
		UI.slider(page, "Target Color", "BwKillauraTargetColorHue", 0, 1, 0.01, percent, "The target in swing range.")
		UI.slider(page, "Target Color Saturation", "BwKillauraTargetColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Target Color Vibrance", "BwKillauraTargetColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Target Color Opacity", "BwKillauraTargetColorAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Attack Color", "BwKillauraAttackColorHue", 0, 1, 0.01, percent, "The target being hit.")
		UI.slider(page, "Attack Color Saturation", "BwKillauraAttackColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Attack Color Vibrance", "BwKillauraAttackColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Attack Color Opacity", "BwKillauraAttackColorAlpha", 0, 1, 0.01, percent)
		toggle(page, "Target particles", "BwKillauraParticles")
		textField(page, "Texture", "BwKillauraTexture", "Particle image id.")
		UI.slider(page, "Color Begin", "BwKillauraBeginHue", 0, 1, 0.01, percent)
		UI.slider(page, "Color Begin Saturation", "BwKillauraBeginSat", 0, 1, 0.01, percent)
		UI.slider(page, "Color Begin Vibrance", "BwKillauraBeginVal", 0, 1, 0.01, percent)
		UI.slider(page, "Color Begin Opacity", "BwKillauraBeginAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Color End", "BwKillauraEndHue", 0, 1, 0.01, percent)
		UI.slider(page, "Color End Saturation", "BwKillauraEndSat", 0, 1, 0.01, percent)
		UI.slider(page, "Color End Vibrance", "BwKillauraEndVal", 0, 1, 0.01, percent)
		UI.slider(page, "Color End Opacity", "BwKillauraEndAlpha", 0, 1, 0.01, percent)
		toggle(page, "Show aim direction", "BwKillauraShowAim", "Draws an arrow at your feet pointing where Face target is aiming you.")
		UI.slider(page, "Aim direction color", "BwKillauraAimColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Saturation", "BwKillauraAimColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Vibrance", "BwKillauraAimColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Opacity", "BwKillauraAimColorAlpha", 0, 1, 0.01, percent)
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
		UI.slider(page, "Continue swing from", "BwKillauraContinueLow", 0, 1000, 1, function(v)
			return string.format("%d ms", v)
		end, "Keeps playing the swing for a random time after you stop targeting.")
		UI.slider(page, "Continue swing to", "BwKillauraContinueHigh", 0, 1000, 1, function(v)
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
		UI.slider(page, "Size", "BwKillauraSize", 0, 1, 0.01, tostring, "Size of the target particles.")
		heading(page, "LongJump", "right")
		toggle(page, "LongJump", "BwLongJump", "Needs a fireball or TNT: sets it off at your feet and rides the blast forward. Switches itself off after.")
		UI.slider(page, "Speed", "BwLongJumpSpeed", 1, 37, 1, function(v) return v .. " studs" end)
		toggle(page, "Camera direction", "BwLongJumpCamera", "Jumps where the camera looks instead of where you face.")
		toggle(page, "Show Progressbar", "BwLongJumpShowProgressbar", "A bar under the crosshair: waiting for the blast, then how far through the jump you are.")
		heading(page, "NoFall", "left")
		toggle(page, "NoFall", "BwNoFall", "Prevents taking fall damage.")
		UI.segmented(page, "Mode", "BwNoFallMode", { "Blatant", "Legit" })
		hint(page, "Blatant takes no fall damage at all. Legit uses a fireball or pearl just before you land.")
		UI.slider(page, "Fall Damage", "BwNoFallDamage", 0, 100, 0.1, function(v)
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
		UI.slider(page, "FOV color", "BwProjAimFovHue", 0, 1, 0.01, percent)
		UI.slider(page, "FOV color Saturation", "BwProjAimFovSat", 0, 1, 0.01, percent)
		UI.slider(page, "FOV color Vibrance", "BwProjAimFovVal", 0, 1, 0.01, percent)
		UI.slider(page, "FOV color Opacity", "BwProjAimFovAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "FOV thickness", "BwProjAimFovThickness", 1, 10, 0.1, tostring)
		toggle(page, "FOV filled", "BwProjAimFovFilled")
		UI.slider(page, "Horizontal prediction", "BwProjAimLeadH", 0, 2, 0.01, tostring, "Scales how far ahead of the target you aim sideways.")
		UI.slider(page, "Vertical prediction", "BwProjAimLeadV", 0, 2, 0.01, tostring, "Scales how far ahead of the target you aim while it rises or falls.")
		toggle(page, "Auto Charge", "BwProjAimCharge", "Fires every shot at full charge, so it flies at full speed and deals full damage.")
		toggle(page, "Use Kit Items", "BwProjAimKit", "Also aims shots from kit items like frost staffs, the spellbook, chakrams, the lasso and the harpoon.")
		toggle(page, "Other Projectiles", "BwProjAimOther", "Aims everything that is not an arrow or a splash potion.")
		toggle(page, "Shoot pots", "BwProjAimPots", "Aims heal, poison and sleep splash potions.")
		textField(page, "Blacklist", "BwProjAimBlacklist", "Projectiles that are never aimed (glue counts as gloop), with commas.")
		toggle(page, "Milo check", "BwProjAimMilo", "Skips Milo players while they are disguised as a block.")
		choice(page, "Target Mode", "BwProjectileAimbotTargetMode", { "Distance", "Mouse", "Damage", "Threat", "Kit" }, "Which target in range gets the shot: the nearest one, or the one nearest your crosshair.")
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
		UI.slider(page, "Max distance", "BwBedEspMaxDistance", 10, 1000, 1, studs)
		UI.slider(page, "Scale", "BwBedEspScale", 0.1, 1.5, 0.1, tostring)
		UI.slider(page, "Name scale", "BwBedEspNameScale", 0.1, 2, 0.1, tostring)
		toggle(page, "Health bar", "BwBedEspBar")
		UI.slider(page, "Health bar width", "BwBedEspBarWidth", 1, 6, 1, tostring)
		UI.slider(page, "Health scale", "BwBedEspHealthScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Distance scale", "BwBedEspDistanceScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Distance color", "BwBedEspDistanceHue", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Saturation", "BwBedEspDistanceSat", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Vibrance", "BwBedEspDistanceVal", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Opacity", "BwBedEspDistanceAlpha", 0, 1, 0.01, percent)
		toggle(page, "Text background", "BwBedEspBackground")
		choice(page, "Box style", "BwBedESPBoxStyle", { "Corners", "Full", "Rounded" }, "Corners draws only the box corners; Full and Rounded draw every edge.")
		UI.slider(page, "Color", "BwBedESPColorHue", 0, 1, 0.01, percent, "Used when Team color is off.")
		UI.slider(page, "Color Saturation", "BwBedESPColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Color Vibrance", "BwBedESPColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Color Opacity", "BwBedESPColorAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Name color", "BwBedESPNameColorHue", 0, 1, 0.01, percent, "Used when Team color is off.")
		UI.slider(page, "Name color Saturation", "BwBedESPNameColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Name color Vibrance", "BwBedESPNameColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Name color Opacity", "BwBedESPNameColorAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Background transparency", "BwBedESPBackgroundTransparency", 0, 1, 0.1, tostring)
		heading(page, "BedPlates", "right")
		toggle(page, "BedPlates", "BwBedPlates", "Shows what each bed is covered with.")
		toggle(page, "Layer Counter", "BwBedPlatesLayers")
		toggle(page, "Exclude own bed", "BwBedPlatesHideOwn")
		UI.slider(page, "Counter Text Color", "BwBedPlatesCountHue", 0, 1, 0.01, percent)
		UI.slider(page, "Counter Text Color Saturation", "BwBedPlatesCountSat", 0, 1, 0.01, percent)
		UI.slider(page, "Counter Text Color Vibrance", "BwBedPlatesCountVal", 0, 1, 0.01, percent)
		UI.slider(page, "Counter Text Color Opacity", "BwBedPlatesCountAlpha", 0, 1, 0.01, percent)
		toggle(page, "Background", "BwBedPlatesBackground")
		UI.slider(page, "Scale", "BwBedPlatesScale", 0.5, 2, 0.1, tostring)
		UI.slider(page, "Background Color", "BwBedPlatesBackgroundColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Saturation", "BwBedPlatesBackgroundColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Vibrance", "BwBedPlatesBackgroundColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Opacity", "BwBedPlatesBackgroundColorAlpha", 0, 1, 0.01, percent)
		heading(page, "Chams", "left")
		toggle(page, "Chams", "BwChams", "Highlights players through walls.")
		toggle(page, "Fill", "BwChamsFill")
		UI.slider(page, "Fill transparency", "BwChamsFillAlpha", 0, 100, 1, percent)
		toggle(page, "Outline", "BwChamsOutline")
		toggle(page, "Through walls", "BwChamsWalls")
		toggle(page, "Players", "BwChamsPlayers")
		toggle(page, "NPCs", "BwChamsNpcs")
		toggle(page, "Ignore invisible", "BwChamsInvisible")
		toggle(page, "Ignore behind walls", "BwChamsHideWalled")
		toggle(page, "Teammates", "BwChamsTeam")
		UI.slider(page, "Outline transparency", "BwChamsOutlineAlpha", 0, 100, 1, tostring)
		UI.segmented(page, "Style", "BwChamsStyle", { "Highlight", "Model", "X-Ray", "ForceField", "Neon", "Grid", "Scanlines" })
		UI.slider(page, "Model distance", "BwChamsModelDistance", 25, 1000, 1, studs, "Model and X-Ray skip players farther than this.")
		UI.slider(page, "Model players", "BwChamsModelPlayers", 1, 20, 1, tostring, "Most players drawn at once in Model and X-Ray, nearest first.")
		UI.slider(page, "Model transparency", "BwChamsModelAlpha", 0, 100, 1, percent)
		toggle(page, "Visible color", "BwChamsVisible", "Players in plain sight get their own colour. Not in Model and X-Ray.")
		UI.slider(page, "Fill color", "BwChamsFillColorHue", 0, 1, 0.01, percent, "Saturation 0 keeps the team colour.")
		UI.slider(page, "Fill color Saturation", "BwChamsFillColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Fill color Vibrance", "BwChamsFillColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Fill color Opacity", "BwChamsFillColorAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Outline color", "BwChamsOutlineColorHue", 0, 1, 0.01, percent, "Saturation 0 keeps the team colour.")
		UI.slider(page, "Outline color Saturation", "BwChamsOutlineColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline color Vibrance", "BwChamsOutlineColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Outline color Opacity", "BwChamsOutlineColorAlpha", 0, 1, 0.01, percent)
		toggle(page, "Show self", "BwChamsShowSelf")
		UI.slider(page, "Visible fill color", "BwChamsVisibleFillColorHue", 0, 1, 0.01, percent, "The colour for players in plain sight when Visible color is on.")
		UI.slider(page, "Visible fill color Saturation", "BwChamsVisibleFillColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Visible fill color Vibrance", "BwChamsVisibleFillColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Visible fill color Opacity", "BwChamsVisibleFillColorAlpha", 0, 1, 0.01, percent)
		heading(page, "CropESP", "right")
		toggle(page, "CropESP", "BwCropEsp", "Marks crops that are ready to harvest.")
		UI.slider(page, "Transparency", "BwCropEspAlpha", 0, 1, 0.01, tostring)
		UI.slider(page, "Scale", "BwCropEspScale", 0.1, 1.5, 0.1, tostring)
		UI.slider(page, "Text Color", "BwCropESPTextColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Text Color Saturation", "BwCropESPTextColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Text Color Vibrance", "BwCropESPTextColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Text Color Opacity", "BwCropESPTextColorAlpha", 0, 1, 0.01, percent)
		heading(page, "ESP", "left")
		toggle(page, "ESP", "BwEsp", "Name, health and distance over every other player, through walls.")
		toggle(page, "Show self", "BwEspSelf")
		toggle(page, "Players", "BwEspPlayers")
		toggle(page, "NPCs", "BwEspNpcs")
		toggle(page, "Ignore invisible", "BwEspInvisible")
		toggle(page, "Ignore behind walls", "BwEspWalls")
		toggle(page, "Name", "BwEspName")
		toggle(page, "Use displayname", "BwEspDisplayName")
		toggle(page, "Health text", "BwEspHealth")
		toggle(page, "Distance", "BwEspDistance")
		toggle(page, "Held item", "BwEspHeld")
		toggle(page, "Distance check", "BwEspDistanceCheck")
		UI.slider(page, "Max distance", "BwEspMaxDistance", 10, 1000, 1, studs)
		UI.slider(page, "Scale", "BwEspScale", 0.1, 1.5, 0.1, tostring)
		UI.segmented(page, "Style", "BwEspStyle", { "Modern", "Legacy" })
		toggle(page, "Bounding box", "BwEspBox")
		UI.segmented(page, "Mode", "BwEspMode", { "2D", "3D", "Skeleton" })
		UI.segmented(page, "Box style", "BwEspBoxStyle", { "Corners", "Full", "Rounded", "Dot" })
		UI.slider(page, "Box color", "BwEspBoxHue", 0, 1, 0.01, percent, "Strength 0 uses the team colour.")
		UI.slider(page, "Box color Saturation", "BwEspBoxSat", 0, 1, 0.01, percent)
		UI.slider(page, "Box color Vibrance", "BwEspBoxVal", 0, 1, 0.01, percent)
		UI.slider(page, "Box color Opacity", "BwEspBoxAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Box thickness", "BwEspBoxThickness", 1, 4, 1, tostring)
		toggle(page, "Filled", "BwEspFilled")
		UI.slider(page, "Transparency", "BwEspTransparency", 0, 1, 0.1, tostring)
		toggle(page, "Inline tag", "BwEspInline", "Health and distance inside the name tag; off shows them under the box.")
		toggle(page, "Device", "BwEspDevice", "Shows PC, Console or Mobile before the name.")
		toggle(page, "Health bar", "BwEspHealthBar")
		UI.slider(page, "Health bar width", "BwEspHealthBarWidth", 1, 6, 1, tostring)
		UI.slider(page, "Health scale", "BwEspHealthScale", 0.1, 2, 0.1, tostring)
		toggle(page, "Text background", "BwEspBackground")
		UI.slider(page, "Background transparency", "BwEspBackAlpha", 0, 1, 0.1, tostring)
		UI.segmented(page, "Font", "BwEspFont", { "Vape", "GothamBold", "Gotham", "SourceSans", "Arial", "Code", "Oswald", "TitilliumWeb" })
		toggle(page, "Equipment", "BwEspEquipment", "Icons of what they hold and wear, and their kit.")
		toggle(page, "Enchant", "BwEspEnchant", "Icon of the enchant they have active.")
		toggle(page, "Rank", "BwEspRank", "Their ranked division icon, asked once per player.")
		UI.slider(page, "Icon scale", "BwEspIconScale", 0.2, 2, 0.1, tostring)
		toggle(page, "Inventory", "BwEspInventory", "How many of each listed item they carry.")
		textField(page, "Inventory items", "BwEspInventoryItems", "Item types to count, with commas. Empty shows everything.")
		textField(page, "Highlighted players", "BwEspHighlighted", "Usernames or display names, with commas.")
		UI.slider(page, "Highlight color", "BwEspHighlightHue", 0, 1, 0.01, percent)
		UI.slider(page, "Highlight color Saturation", "BwEspHighlightSat", 0, 1, 0.01, percent)
		UI.slider(page, "Highlight color Vibrance", "BwEspHighlightVal", 0, 1, 0.01, percent)
		UI.slider(page, "Highlight color Opacity", "BwEspHighlightAlpha", 0, 1, 0.01, percent)
		toggle(page, "Team check", "BwESPTeamCheck", "Hides your teammates.")
		UI.slider(page, "Name color", "BwESPNameColorHue", 0, 1, 0.01, percent, "Saturation 0 keeps the team colour.")
		UI.slider(page, "Name color Saturation", "BwESPNameColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Name color Vibrance", "BwESPNameColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Name color Opacity", "BwESPNameColorAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Name scale", "BwESPNameScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Distance scale", "BwESPDistanceScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Distance color", "BwESPDistanceColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Saturation", "BwESPDistanceColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Vibrance", "BwESPDistanceColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Opacity", "BwESPDistanceColorAlpha", 0, 1, 0.01, percent)
		toggle(page, "Armor", "BwESPArmor", "Shows the helmet, chestplate and boots they are wearing.")
		toggle(page, "Box name", "BwESPBoxName", "Legacy style: the name over the box, separate from the name tag.")
		toggle(page, "Show background", "BwESPShowBackground", "Legacy style: a dark plate behind the text.")
		textField(page, "Font Asset", "BwESPFontAsset", "Legacy style: a font asset id to use instead of the Font choice.")
		toggle(page, "Drawing", "BwESPDrawing", "Kept for profiles. Potent draws the ESP with interface objects either way; the picture is the same.")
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
		toggle(page, "No textures", "BwFPSBoosterNoTextures", "Blocks turn to smooth plastic with their face textures hidden; colours stay. Turn the module off and on to apply.")
		heading(page, "HeadBlockESP", "left")
		toggle(page, "HeadBlockESP", "BwHeadBlock", "Marks where a low block overhead would stop you when bridging up.")
		UI.slider(page, "Range", "BwHeadBlockRange", 1, 10, 1, tostring)
		UI.slider(page, "Height", "BwHeadBlockHeight", 2, 8, 1, tostring)
		toggle(page, "Ceiling blocks", "BwHeadBlockCeiling")
		toggle(page, "Hitbox margin", "BwHeadBlockMargin")
		toggle(page, "Through walls", "BwHeadBlockWalls", "Draws the blocked cells and ceiling blocks through obstacles.")
		UI.slider(page, "Fill color", "BwHeadBlockHue", 0, 1, 0.01, percent)
		UI.slider(page, "Fill color Saturation", "BwHeadBlockSat", 0, 1, 0.01, percent)
		UI.slider(page, "Fill color Vibrance", "BwHeadBlockVal", 0, 1, 0.01, percent)
		UI.slider(page, "Fill color Opacity", "BwHeadBlockAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Outline color", "BwHeadBlockESPOutlineColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Outline color Saturation", "BwHeadBlockESPOutlineColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline color Vibrance", "BwHeadBlockESPOutlineColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Outline color Opacity", "BwHeadBlockESPOutlineColorAlpha", 0, 1, 0.01, percent)
		heading(page, "ItemESP", "right")
		toggle(page, "ItemESP", "BwItemEsp", "A tag on every dropped item.")
		toggle(page, "Name", "BwItemEspName")
		toggle(page, "Amount", "BwItemEspAmount")
		toggle(page, "Distance", "BwItemEspDistance")
		UI.slider(page, "Scale", "BwItemEspScale", 0.1, 1.5, 0.1, tostring)
		textField(page, "Allowed items", "BwItemEspAllowed", "Only these items are shown (empty = all), with commas.")
		toggle(page, "Icons", "BwItemEspIcons", "Shows the item icon.")
		UI.slider(page, "Text color", "BwItemEspTextHue", 0, 1, 0.01, percent)
		UI.slider(page, "Text color Saturation", "BwItemEspTextSat", 0, 1, 0.01, percent)
		UI.slider(page, "Text color Vibrance", "BwItemEspTextVal", 0, 1, 0.01, percent)
		UI.slider(page, "Text color Opacity", "BwItemEspTextAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color", "BwItemEspDistanceHue", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Saturation", "BwItemEspDistanceSat", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Vibrance", "BwItemEspDistanceVal", 0, 1, 0.01, percent)
		UI.slider(page, "Distance color Opacity", "BwItemEspDistanceAlpha", 0, 1, 0.01, percent)
		toggle(page, "Text background", "BwItemEspBackground")
		UI.slider(page, "Background transparency", "BwItemEspBackAlpha", 0, 1, 0.1, tostring)
		toggle(page, "Text shadow", "BwItemEspShadow", "A dark edge behind the text so it reads on bright floors.")
		toggle(page, "Traps", "BwItemEspTraps", "Also shows traps and landmines, which have no visual at all.")
		toggle(page, "Your traps", "BwItemEspOwnTraps", "Also shows the ones your own team placed.")
		textField(page, "Trap list", "BwItemEspTrapList", "Which traps, with commas.")
		toggle(page, "Pots", "BwItemEspPots", "Also shows desert pots.")
		toggle(page, "Beehives", "BwItemEspHives", "Also shows beehives with their owner.")
		toggle(page, "Boxes", "BwItemEspBoxes", "Draws a box around each entry.")
		UI.segmented(page, "Box style", "BwItemEspBoxStyle", { "Corners", "Full", "Rounded" })
		UI.slider(page, "Box color", "BwItemEspBoxHue", 0, 1, 0.01, percent)
		UI.slider(page, "Box color Saturation", "BwItemEspBoxSat", 0, 1, 0.01, percent)
		UI.slider(page, "Box color Vibrance", "BwItemEspBoxVal", 0, 1, 0.01, percent)
		UI.slider(page, "Box color Opacity", "BwItemEspBoxAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Box thickness", "BwItemEspBoxThickness", 1, 4, 1, tostring)
		UI.slider(page, "Name scale", "BwItemESPNameScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Icon scale", "BwItemESPIconScale", 0.2, 2, 0.1, tostring)
		UI.slider(page, "Amount scale", "BwItemESPAmountScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Amount color", "BwItemESPAmountColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Amount color Saturation", "BwItemESPAmountColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Amount color Vibrance", "BwItemESPAmountColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Amount color Opacity", "BwItemESPAmountColorAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Distance scale", "BwItemESPDistanceScale", 0.1, 2, 0.1, tostring)
		heading(page, "KitDisplay", "left")
		toggle(page, "KitDisplay", "BwKitDisplay", "Lets you see everyone's kit in the match draft (ranked).")
		toggle(page, "Show previous kits", "BwKitDisplayPrevious", "Shows the kits each player used in their last 8 games, newest first.")
		toggle(page, "Parties", "BwKitDisplayParties", "Tags players who are partied together (P1, P2...) using match party data, recent shared-team history, and Roblox friends.")
		heading(page, "KitESP", "right")
		toggle(page, "KitESP", "BwKitEsp")
		toggle(page, "Distance", "BwKitEspDistance", "Shows how far away each object is.")
		UI.slider(page, "Distance scale", "BwKitEspDistanceScale", 0.1, 2, 0.1, tostring)
		UI.slider(page, "Distance colour", "BwKitEspDistanceHue", 0, 1, 0.01, percent)
		UI.slider(page, "Distance colour Saturation", "BwKitEspDistanceSat", 0, 1, 0.01, percent)
		UI.slider(page, "Distance colour Vibrance", "BwKitEspDistanceVal", 0, 1, 0.01, percent)
		UI.slider(page, "Distance colour Opacity", "BwKitEspDistanceAlpha", 0, 1, 0.01, percent)
		toggle(page, "Text shadow", "BwKitEspShadow", "Draws a dark edge on the text so it reads on bright floors.")
		UI.slider(page, "Scale", "BwKitEspScale", 0.1, 1.5, 0.1, tostring)
		UI.slider(page, "Icon scale", "BwKitEspIconScale", 0.2, 2, 0.1, tostring)
		toggle(page, "Boxes", "BwKitEspBoxes", "Draws a box around each object.")
		UI.segmented(page, "Box style", "BwKitEspBoxStyle", { "Corners", "Full", "Rounded" })
		UI.slider(page, "Box colour", "BwKitEspBoxHue", 0, 1, 0.01, percent)
		UI.slider(page, "Box colour Saturation", "BwKitEspBoxSat", 0, 1, 0.01, percent)
		UI.slider(page, "Box colour Vibrance", "BwKitEspBoxVal", 0, 1, 0.01, percent)
		UI.slider(page, "Box colour Opacity", "BwKitEspBoxAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Box thickness", "BwKitEspBoxThickness", 1, 4, 1, function(v)
			return v .. " px"
		end)
		toggle(page, "Gargoyle statues", "BwKitEspGargoyle", "Shows Gargoyle statues even when you are not playing Gargoyle.")
		toggle(page, "Taliyah eggs", "BwKitEspTaliyah", "Shows Taliyah eggs even when you are not playing Taliyah.")
		toggle(page, "Grove orbs", "BwKitEspGrove", "Shows Grove spirit orbs even when your kit has not synced yet.")
		heading(page, "SkinChanger", "right")
		toggle(page, "SkinChanger", "BwSkinChanger", "Reskins the items you hold, on your own screen only. Nothing is bought or sent.")
		do
			local data = BW.skinData and BW.skinData()
			for _, family in ipairs(data and data.order or {}) do
				if Config[data.keys[family]] == nil then
					Config[data.keys[family]] = "None"
				end
				choice(page, data.title[family], data.keys[family], data.lists[family])
			end
		end
		heading(page, "KitSkinChanger", "left")
		toggle(page, "KitSkinChanger", "BwKitSkinChanger", "Shows a kit skin's item skins on your own screen. The skin's body model is not built.")
		do
			local data = BW.kitSkinCatalog and BW.kitSkinCatalog()
			if data then
				BW.kitSkinSync()
				choice(page, "Kit", "BwKitSkinChangerKit", data.kits, "Narrows the skin list to one kit and brings back the skin you last picked for it.")
				choice(page, "Kit skin", "BwKitSkinChangerKitSkin", data.shown)
				task.spawn(function()
					while B.alive do
						task.wait(0.3)
						pcall(BW.kitSkinSync)
					end
				end)
			end
			toggle(page, "Kit item skins", "BwKitSkinChangerKitItemSkins", "Also applies the kit skin's weapon, tool and armor skins.")
		end
		heading(page, "Shaders", "left")
		toggle(page, "Shaders", "BwShaders", "A time-of-day and weather look for the whole map. Only you see it.")
		UI.segmented(page, "Time", "BwShadersTime", { "Day", "Midday", "Afternoon", "Evening", "Night" })
		choice(page, "Weather", "BwShadersWeather", { "Clear", "Cloudy", "Overcast", "Fog", "Rain", "Thunderstorm", "Superstorm", "Snow" })
		UI.segmented(page, "Quality", "BwShadersQuality", { "Low", "Balanced", "High", "Ultra" })
		choice(page, "Mode", "BwShadersMode", { "Roblox", "Drawing" }, "Drawing adds a glow and sun glare drawn by the executor's shader support, where it has it.")
		choice(page, "Moon cycle", "BwShadersMoonCycle", { "Auto", "New", "Waxing Crescent", "First Quarter", "Waxing Gibbous", "Full", "Waning Gibbous", "Last Quarter", "Waning Crescent" }, "Night only. Auto follows the real lunar phase.")
		heading(page, "StorageESP", "right")
		toggle(page, "StorageESP", "BwStorageEsp", "Shows what is inside chests.")
		toggle(page, "Background", "BwStorageEspBackground")
		UI.slider(page, "Background Color", "BwStorageEspHue", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Saturation", "BwStorageEspSat", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Vibrance", "BwStorageEspVal", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Opacity", "BwStorageEspAlpha", 0, 1, 0.01, percent)
		textField(page, "Item", "BwStorageEspItems", "Only chests holding these items are shown (empty = all), with commas.")
		toggle(page, "Show Amount", "BwStorageESPShowAmount", "Shows how many of each item the chest holds.")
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
		textField(page, "Players whitelist", "BwMatchDodgeList", "Names that count as your team for the player check, with commas.")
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
		UI.slider(page, "Distance limit", "BwPearlAggroLimit", 10, 200, 1, studs)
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
		toggle(page, "Killaura", "BwCheatDetectorKillaura")
		toggle(page, "Reach", "BwCheatDetectorReach")
		toggle(page, "FastBreak", "BwCheatDetectorFastBreak")
		toggle(page, "Scaffold", "BwCheatDetectorScaffold")
		toggle(page, "ChestSteal", "BwCheatDetectorChestSteal")
		heading(page, "Clutch", "right")
		toggle(page, "Clutch", "BwClutch", "Places a block under you when you fall into the void or from a deadly height.")
		toggle(page, "On lethal fall", "BwClutchLethal")
		toggle(page, "On more than x blocks", "BwClutchFar")
		UI.slider(page, "Blocks", "BwClutchBlocks", 1, 20, 1, tostring)
		toggle(page, "Limit blocks", "BwClutchLimit")
		UI.slider(page, "Max blocks", "BwClutchMax", 1, 16, 1, tostring)
		toggle(page, "Held whitelist", "BwClutchHeld", "Only while you already hold a block.")
		UI.slider(page, "Fail delay", "BwClutchFail", 0, 1000, 1, function(v)
			return v .. " ms"
		end)
		toggle(page, "Silent aim", "BwClutchSilent", "Places blocks without moving your camera.")
		UI.slider(page, "Speed", "BwClutchSpeed", 1, 30, 0.1, function(v)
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
		toggle(page, "On void", "BwClutchOnVoid", "Saves you when you fall over the void.")
		textField(page, "Blacklist", "BwClutchBlacklist", "Block names Clutch may not place, with commas. Part of a name counts (wool covers every wool).")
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
		UI.slider(page, "Visual Color Saturation", "BwFakeLagSat", 0, 1, 0.01, percent)
		UI.slider(page, "Visual Color Vibrance", "BwFakeLagVal", 0, 1, 0.01, percent)
		UI.slider(page, "Visual Color Opacity", "BwFakeLagAlpha", 0, 1, 0.01, percent)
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
		toggle(page, "Hide kit", "BwNickHiderHideKit", "Hides your kit icon in the tab list.")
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
		UI.slider(page, "Outline Color Saturation", "BwScaffoldSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Vibrance", "BwScaffoldVal", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Opacity", "BwScaffoldAlpha", 0, 1, 0.01, percent)
		toggle(page, "Block Count", "BwScaffoldCount", "Shows how many blocks you have left.")
		textField(page, "HUD Position", "BwScaffoldHud", "Offset from the middle of the screen: x,y")
		local placed = UI.kv(page, "Blocks placed")
		live(function()
			placed.Text = tostring(BW.state.blocksPlaced or 0)
		end)
		choice(page, "Tower mode", "BwScaffoldTowerMode", { "Jump", "Block up" }, "Jump: Space pushes you up and blocks go under you. Block up: no jump, blocks are placed into you and lift you, keeping you centred when standing still.")
		UI.slider(page, "Fill Color", "BwScaffoldFillColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Saturation", "BwScaffoldFillColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Vibrance", "BwScaffoldFillColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Opacity", "BwScaffoldFillColorAlpha", 0, 1, 0.01, percent)
		heading(page, "SetEmote", "left")
		toggle(page, "SetEmote", "BwSetEmote", "Plays the chosen emote on your character.")
		do
			local emotes = BW.emoteNames and BW.emoteNames() or {}
			if #emotes == 0 then
				emotes = { "nightmare" }
			end
			choice(page, "Emote", "BwSetEmoteEmote", emotes, "Every emote the game has, by name.")
		end
		heading(page, "StaffDetector", "right")
		toggle(page, "StaffDetector", "BwStaffDetector", "Tells you when someone who looks like staff is in your match.")
		toggle(page, "Users", "BwStaffUsers", "Checks a short list of known staff accounts.")
		toggle(page, "Group", "BwStaffGroup", "Checks the rank in the game's group.")
		toggle(page, "Clan", "BwStaffClan", "Checks staff clan tags.")
		toggle(page, "Chat", "BwStaffChat", "Checks staff chat tags.")
		UI.segmented(page, "Mode", "BwStaffMode", { "Notify", "Profile", "Uninject" })
		toggle(page, "Player viewer", "BwStaffViewer", "Lists spectators and their roles.")
		choice(page, "Profile", "BwStaffDetectorProfile", (BW.profileNames and BW.profileNames()) or { "default", "Legit", "SS", "Blatant" }, "Profile to switch to when Mode is Profile.")
		toggle(page, "Compact", "BwStaffDetectorCompact", "The player viewer shows only the count of each role.")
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
		toggle(page, "AutoTool", "BwAutoTool", "Holds the right tool for the block you break. Blocks that cannot be broken (map blocks, bedrock, protected ones) are left alone.")
		UI.segmented(page, "Mode", "BwAutoToolMode", { "Look", "Break" })
		toggle(page, "Switch back", "BwAutoToolBack", "Look mode: puts back what you held once you look away.")
		UI.slider(page, "Delay from", "BwAutoToolDelayMin", 0, 1, 0.01, tostring, "Look mode: how long the same block has to be under the crosshair before the tool changes.")
		UI.slider(page, "Delay to", "BwAutoToolDelayMax", 0, 1, 0.01, tostring)
		heading(page, "BedAssist", "left")
		toggle(page, "BedAssist", "BwBedAssist", "Aims at what has to be broken to reach an enemy bed, and mines it.")
		UI.segmented(page, "Mode", "BwBedAssistMode", { "Mouse", "Camera", "Silent" })
		UI.slider(page, "Aim speed", "BwBedAssistSpeed", 1, 20, 1, tostring)
		UI.slider(page, "Range", "BwBedAssistRange", 1, 30, 1, studs)
		UI.slider(page, "View angle", "BwBedAssistAngle", 5, 180, 1, function(v)
			return v .. " deg"
		end)
		toggle(page, "Auto mine", "BwBedAssistMine")
		toggle(page, "Mine bed", "BwBedAssistBed")
		toggle(page, "Limit to tools", "BwBedAssistTools", "Only while you hold something that breaks blocks.")
		toggle(page, "Path visual", "BwBedAssistPath", "Outlines the block being broken.")
		toggle(page, "Show aim direction", "BwBedAssistShowAim", "Draws an arrow at your feet pointing where Silent mode is aiming.")
		UI.slider(page, "Aim direction color", "BwBedAssistAimHue", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Saturation", "BwBedAssistAimSat", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Vibrance", "BwBedAssistAimVal", 0, 1, 0.01, percent)
		UI.slider(page, "Aim direction color Opacity", "BwBedAssistAimAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Shake", "BwBedAssistShake", 0, 100, 1, tostring, "Random jitter on the aim, to look like a hand.")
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
		toggle(page, "Limit to blocks", "BwBedProtectorLimitToBlocks", "Only places while you hold a block, and only that block.")
		toggle(page, "No Animation", "BwBedProtectorNoAnimation", "Patch mode: hides the arm swing every patched block would play.")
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
		UI.slider(page, "Placement speed", "BwBlockInPlacementSpeed", 1, 12, 1, function(v)
			return v .. " blocks/s"
		end, "Blocks placed per second in Legit mode.")
		heading(page, "ChestSteal", "right")
		toggle(page, "ChestSteal", "BwChestSteal", "Grabs items from chests near you.")
		UI.slider(page, "Range", "BwChestStealRange", 0, 18, 1, studs)
		toggle(page, "Team check", "BwChestStealTeam", "Leaves your own team's chest alone.")
		toggle(page, "Only SkyWars", "BwChestStealSkywars")
		toggle(page, "Visualize", "BwChestStealShow", "Draws a box around the chest being looted.")
		UI.slider(page, "Fill Color", "BwChestStealFillHue", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Saturation", "BwChestStealFillSat", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Vibrance", "BwChestStealFillVal", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Opacity", "BwChestStealFillAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color", "BwChestStealOutlineHue", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Saturation", "BwChestStealOutlineSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Vibrance", "BwChestStealOutlineVal", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Opacity", "BwChestStealOutlineAlpha", 0, 1, 0.01, percent)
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
		toggle(page, "Hold to place", "BwCrosshairPlaceHoldToPlace", "Keeps placing blocks at your crosshair while the Auto Bridge button is held.")
		UI.slider(page, "Place CPS from", "BwCrosshairPlacePlaceCPSMin", 1, 20, 1, tostring, "Blocks per second while the button is held.")
		UI.slider(page, "Place CPS to", "BwCrosshairPlacePlaceCPSMax", 1, 20, 1, tostring)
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
		UI.slider(page, "View angle", "BwNukerAngle", 5, 180, 1, function(v)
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
		toggle(page, "Lucky blocks", "BwNukerLuckyBlocks")
		toggle(page, "Show block breaking", "BwNukerShowBlockBreaking", "A Breaker bar under the crosshair: how far through the current block it is.")
		heading(page, "PhaseMine", "right")
		toggle(page, "PhaseMine", "BwPhaseMine", "Allows you to mine through opponents.")
		heading(page, "PhasePlace", "left")
		toggle(page, "PhasePlace", "BwPhasePlace", "Allows you to place blocks through opponents.")
		heading(page, "PromptExtender", "right")
		toggle(page, "PromptExtender", "BwPromptReach", "Lets you use proximity prompts from further away.")
		UI.slider(page, "Extra activation range", "BwPromptReachExtra", 0, 10, 0.1, studs)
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
		UI.button(page, "Withdraw now", function()
			if BW.bankWithdrawNow then
				BW.bankWithdrawNow()
			end
		end, nil, "BwAutoBankWithdrawKey")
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
		textField(page, "Item", "BwAutoBuyItems", "Extra items to buy, with commas.")
		toggle(page, "Buy Damage", "BwAutoBuyBuyDamage")
		toggle(page, "Buy Team Gen", "BwAutoBuyBuyTeamGen")
		toggle(page, "Buy Break Speed", "BwAutoBuyBuyBreakSpeed")
		toggle(page, "Buy Diamond Gen", "BwAutoBuyBuyDiamondGen")
		toggle(page, "Buy Protection", "BwAutoBuyBuyProtection")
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
		toggle(page, "Speed Potions", "BwAutoConsumeSpeed")
		toggle(page, "Apple", "BwAutoConsumeApple")
		toggle(page, "Shield Potions", "BwAutoConsumeShield")
		toggle(page, "Mushrooms", "BwAutoConsumeMushrooms", "Picks the mushrooms near you.")
		UI.slider(page, "Range", "BwAutoConsumeMushroomRange", 1, 12, 1, studs)
		toggle(page, "Speed", "BwAutoConsumeMushroomSpeed")
		toggle(page, "Heal", "BwAutoConsumeMushroomHeal")
		toggle(page, "Shield", "BwAutoConsumeMushroomShield")
		toggle(page, "Dizzy", "BwAutoConsumeMushroomDizzy", "Also picks the dizzy mushroom.")
		UI.slider(page, "Delay", "BwAutoConsumeMushroomDelay", 0.05, 1, 0.01, function(v)
			return v .. " s"
		end)
		toggle(page, "Animation", "BwAutoConsumeAnimation", "Plays the pickup animation when a mushroom is collected.")
		heading(page, "AutoFish", "right")
		toggle(page, "AutoFish", "BwAutoFish", "With a fishing rod in hand: casts, wins the bar game and tells you the loot.")
		toggle(page, "Auto cast", "BwAutoFishCast", "Finds water (or open air) within 17 studs and casts there, wherever you look.")
		toggle(page, "Auto Minigame", "BwAutoFishMinigame", "Wins the bar game by itself after the wait below. Keep the wait at 3 s or more: faster wins are usually not paid out.")
		UI.slider(page, "Complete delay from", "BwAutoFishDelayLow", 0, 25, 0.2, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Complete delay to", "BwAutoFishDelayHigh", 0, 25, 0.2, function(v)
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
		UI.slider(page, "Cast delay from", "BwAutoFishCastLow", 0, 5, 0.2, tostring, "How long after a catch the next cast waits, rolled between the two values.")
		UI.slider(page, "Cast delay to", "BwAutoFishCastHigh", 0, 5, 0.2, tostring)
		heading(page, "AutoHotbar", "left")
		toggle(page, "AutoHotbar", "BwAutoHotbar", "Arranges your hotbar from the layout in the settings file.")
		UI.segmented(page, "Activation", "BwAutoHotbarMode", { "Toggle", "On Key" })
		toggle(page, "Clear Hotbar", "BwAutoHotbarClear", "Moves everything that is not in your layout off the hotbar.")
		textField(page, "Hotbars", "BwAutoHotbarLayout", "Your hotbar, slot by slot: item names with commas, first = slot 1.")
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
		toggle(page, "Adetunde buy shield", "BwKitAdetundeShield")
		toggle(page, "Adetunde buy speed", "BwKitAdetundeSpeed")
		toggle(page, "Adetunde buy strength", "BwKitAdetundeStrength")
		UI.segmented(page, "Last upgrade", "BwKitAdetundeLast", { "None", "Shield", "Speed", "Strength" })
		toggle(page, "GUI Check", "BwKitAdetundeGui", "Only upgrades when the frosty hammer menu is open.")
		heading(page, "AutoAgni", "left")
		toggle(page, "Agni", "BwKitAgni", "Rocket-boosts out of the void or away when low.")
		toggle(page, "Void save", "BwKitAgniVoid")
		toggle(page, "Escape", "BwKitAgniEscape")
		UI.slider(page, "Health", "BwKitAgniHealth", 1, 100, 1, percent)
		UI.slider(page, "Range", "BwKitAgniRange", 1, 60, 1, studs)
		targetRows(page, "BwAutoAgni", nil)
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
		UI.segmented(page, "Target Mode", "BwKitCaitlynSort", { "Distance", "Health", "Damage", "Threat", "Kit", "Contract" })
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
		legitButton(page, "Sync to legit range", "BwKitElderRange", "EldertreeController", "createTreeOrbInteraction", 10)
		UI.slider(page, "Delay", "BwKitElderDelay", 0, 1, 0.05, tostring)
		UI.slider(page, "Cast delay from", "BwAutoFishCastLow", 0, 5, 0.2, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Cast delay to", "BwAutoFishCastHigh", 0, 5, 0.2, function(v)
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
		legitButton(page, "Sync to legit range", "BwKitEvelynnRange", "SpiritAssassinController", "onKitLocalActivated", 120)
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
		UI.button(page, "Sync to legit range", function()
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
		toggle(page, "Place pads", "BwKitGingerPlace", "Puts a bounce pad where you are about to land, right before you land.")
		UI.slider(page, "Place delay", "BwKitGingerPlaceDelay", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		UI.button(page, "Place pad", function()
			if BW.gingerPlacePad then
				BW.gingerPlacePad()
			end
		end, nil, "BwKitGingerPlaceKey")
		toggle(page, "Break launch pad", "BwKitGingerBreak", "Breaks the launch pad after it launches you.")
		toggle(page, "Jump after launch", "BwKitGingerJump")
		toggle(page, "Legit switch", "BwKitGingerLegit", "Takes the pad into your hand before placing it, and the right tool before breaking it.")
		toggle(page, "Own pads only", "BwKitGingerOwn")
		toggle(page, "Successful launch only", "BwKitGingerSuccess", "Only reacts when the pad actually launched you.")
		UI.slider(page, "Range", "BwKitGingerRange", 1, 30, 1, studs)
		UI.slider(page, "Break delay", "BwKitGingerBreakDelay", 0, 1, 0.01, function(v)
			return string.format("%.2f s", v)
		end)
		heading(page, "AutoGrim", "right")
		toggle(page, "Grim", "BwKitGrim", "Eats a soul when your health is low.")
		UI.slider(page, "Range", "BwKitGrimRange", 1, 120, 1, studs)
		legitButton(page, "Sync to legit range", "BwKitGrimRange", "GrimReaperController", "registerSoulInteractions", 12)
		UI.slider(page, "Health", "BwKitGrimHealth", 1, 100, 1, percent)
		UI.slider(page, "Delay", "BwKitGrimDelay", 0, 2, 0.1, tostring)
		heading(page, "AutoGrove", "left")
		toggle(page, "Grove", "BwKitGrove", "Waters your plants whenever the ability is ready.")
		UI.slider(page, "Delay", "BwKitGroveDelay", 0.5, 20, 0.1, tostring)
		heading(page, "AutoHannah", "right")
		toggle(page, "Hannah", "BwKitHannah", "Executes enemies that are low enough.")
		UI.segmented(page, "Target mode", "BwKitHannahSort", { "Health", "Distance", "Damage", "Threat", "Kit" })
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
		UI.segmented(page, "Target mode", "BwKitKaidaSort", { "Distance", "Health", "Damage", "Threat", "Kit" })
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
		legitButton(page, "Sync to legit range", "BwKitKaliyahRange", "DragonSlayerController", "hasEligiblePunchTarget", 14.4)
		UI.slider(page, "Stacks", "BwKitKaliyahStacks", 1, 3, 1, tostring)
		UI.slider(page, "Delay", "BwKitKaliyahDelay", 0, 1, 0.01, tostring)
		heading(page, "AutoKrystal", "left")
		toggle(page, "Krystal", "BwKitKrystal", "Freezes when you are at an enemy bed that has placed blocks round it.")
		heading(page, "AutoLani", "right")
		toggle(page, "Lani", "BwKitLani", "Uses the paladin ability on the player you name.")
		playerPicker(page, "Selected player", "BwKitLaniPlayer", "team", "Player to use the ability on.")
		playerPicker(page, "Selected enemy", "BwKitLaniEnemy", "enemy", "Enemy to use the ability on.")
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
		legitButton(page, "Sync to legit range", "BwKitMetalRange", "HiddenMetalController", "onKitLocalActivated", 12)
		UI.slider(page, "Delay", "BwKitMetalDelay", 0, 1, 0.05, tostring)
		heading(page, "AutoMimic", "left")
		toggle(page, "Mimic", "BwKitMimic", "Picks pockets when ready.")
		UI.slider(page, "Range", "BwKitMimicRange", 1, 30, 1, studs)
		legitButton(page, "Sync to legit range", "BwKitMimicRange", "MimicController", "onKitLocalActivated", 25)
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
		toggle(page, "Pyro buy heat", "BwKitPyroheat")
		toggle(page, "Pyro buy range", "BwKitPyrorange")
		toggle(page, "Pyro buy power", "BwKitPyropower")
		heading(page, "AutoRagnar", "right")
		toggle(page, "Ragnar", "BwKitRagnar", "Rages when you are within 22 studs of an enemy bed.")
		heading(page, "AutoRamil", "left")
		toggle(page, "Ramil", "BwKitRamil", "Drops tornadoes on enemies in range.")
		UI.segmented(page, "Target Mode", "BwKitRamilSort", { "Distance", "Health", "Damage", "Threat", "Kit" })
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
		UI.segmented(page, "Target mode", "BwKitSkollSort", { "Distance", "Health", "Damage", "Threat", "Kit" })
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
		targetRows(page, "BwAutoSophia", nil)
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
		toggle(page, "Trap notify", "BwKitTrapNotify")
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
		UI.segmented(page, "Target mode", "BwKitVulcanSort", { "Distance", "Health", "Damage", "Threat", "Kit" })
		UI.slider(page, "Range", "BwKitVulcanRange", 1, 1000, 1, studs)
		targetRows(page, "BwKitVulcan", "Vulcan")
		heading(page, "AutoWarden", "right")
		toggle(page, "Warden", "BwKitWarden", "Collects jailor souls.")
		UI.slider(page, "Range", "BwKitWardenRange", 1, 60, 1, studs)
		heading(page, "AutoWarrior", "left")
		toggle(page, "Warrior", "BwKitWarrior", "Strikes when enough enemies are in range.")
		UI.slider(page, "Range", "BwKitWarriorRange", 1, 40, 1, studs)
		UI.slider(page, "Enemy count", "BwKitWarriorCount", 1, 8, 1, tostring)
		targetRows(page, "BwAutoWarrior", nil)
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
		playerPicker(page, "Teammate", "BwKitWhisperTeammate", "team", "Who the owl gets summoned onto.")
		toggle(page, "FOV check", "BwKitWhisperFovCheck", "Only a teammate inside the FOV round your mouse; with no name it picks whoever is closest to the mouse.")
		UI.slider(page, "FOV", "BwKitWhisperFov", 1, 1000, 1, tostring)
		toggle(page, "Range Circle", "BwKitWhisperCircle")
		UI.slider(page, "Circle color", "BwKitWhisperCircleHue", 0, 1, 0.01, percent)
		UI.slider(page, "Circle color Saturation", "BwKitWhisperCircleSat", 0, 1, 0.01, percent)
		UI.slider(page, "Circle color Vibrance", "BwKitWhisperCircleVal", 0, 1, 0.01, percent)
		UI.slider(page, "Circle color Opacity", "BwKitWhisperCircleAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Circle transparency", "BwKitWhisperCircleAlpha", 0, 1, 0.1, tostring)
		UI.slider(page, "Circle thickness", "BwKitWhisperCircleThickness", 1, 10, 0.1, tostring)
		toggle(page, "Circle Filled", "BwKitWhisperCircleFilled")
		heading(page, "AutoXurot", "right")
		toggle(page, "Xurot", "BwKitXurot", "Breathes at the nearest enemy while you are the dragon.")
		UI.slider(page, "Range", "BwKitXurotRange", 1, 200, 1, studs)
		UI.slider(page, "Delay", "BwKitXurotDelay", 0.1, 3, 0.1, tostring)
		targetRows(page, "BwAutoXurot", nil)
		heading(page, "AutoYeti", "left")
		toggle(page, "Yeti", "BwKitYeti", "Roars when enough enemies are in range.")
		UI.slider(page, "Range", "BwKitYetiRange", 1, 60, 1, studs)
		UI.slider(page, "Enemies", "BwKitYetiCount", 1, 8, 1, tostring)
		targetRows(page, "BwAutoYeti", nil)
		heading(page, "AutoYuzi", "right")
		toggle(page, "Yuzi", "BwKitYuzi", "The dash is always fully charged.")
		heading(page, "AutoZeno", "left")
		toggle(page, "Zeno", "BwKitZeno", "Casts the staff's spells at the nearest enemy.")
		UI.segmented(page, "Target Mode", "BwKitZenoSort", { "Distance", "Health", "Damage", "Threat", "Kit" })
		toggle(page, "Limit to item", "BwKitZenoHeld", "Only casts when you are holding a staff.")
		toggle(page, "AFK check", "BwKitZenoAfk", "Stops casting after 30 seconds without mouse or keyboard input.")
		toggle(page, "Use Lightning Strike", "BwKitZenoStrike")
		toggle(page, "Zeno use lightning storm", "BwKitZenoStorm")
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
		UI.slider(page, "Volume multiplier", "BwBedAlarmVolume", 0.1, 2, 0.01, tostring)
		heading(page, "BedBreakEffect", "right")
		toggle(page, "BedBreakEffect", "BwBedBreakEffect", "Plays the bed break effect named in the settings file when a bed breaks.")
		textField(page, "Effect", "BwBedBreakEffectName", "The bed break effect that is played (empty = the first one).")
		heading(page, "BlockOverlay", "left")
		toggle(page, "BlockOverlay", "BwBlockOverlay", "Your own outline on the block you aim at.")
		UI.slider(page, "Thickness", "BwBlockOverlayThickness", 0.01, 0.2, 0.01, tostring)
		UI.slider(page, "Fill Color", "BwBlockOverlayFillHue", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Saturation", "BwBlockOverlayFillSat", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Vibrance", "BwBlockOverlayFillVal", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Opacity", "BwBlockOverlayFillAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color", "BwBlockOverlayOutlineHue", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Saturation", "BwBlockOverlayOutlineSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Vibrance", "BwBlockOverlayOutlineVal", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Opacity", "BwBlockOverlayOutlineAlpha", 0, 1, 0.01, percent)
		toggle(page, "Animate", "BwBlockOverlayAnimate", "Glides the overlay onto the next block instead of snapping to it.")
		heading(page, "Clock", "right")
		toggle(page, "Clock", "BwClock", "The real-world time.")
		UI.segmented(page, "Clock Type", "BwClockType", { "Analog", "Digital" })
		toggle(page, "Render background", "BwClockBack", "Render background.")
		UI.slider(page, "Background Color", "BwClockBackHue", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Saturation", "BwClockBackSat", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Vibrance", "BwClockBackVal", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Opacity", "BwClockBackAlpha", 0, 1, 0.01, percent)
		toggle(page, "Show date", "BwClockDate")
		heading(page, "Compass", "left")
		toggle(page, "Compass", "BwCompass", "Which way you are looking.")
		toggle(page, "Render background", "BwCompassBack", "Render background.")
		UI.slider(page, "Background Color", "BwCompassBackHue", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Saturation", "BwCompassBackSat", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Vibrance", "BwCompassBackVal", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Opacity", "BwCompassBackAlpha", 0, 1, 0.01, percent)
		heading(page, "Coords", "right")
		toggle(page, "Coords", "BwCoords", "Your X, Y, Z position.")
		toggle(page, "Render background", "BwCoordsBack", "Render background.")
		UI.slider(page, "Background Color", "BwCoordsBackHue", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Saturation", "BwCoordsBackSat", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Vibrance", "BwCoordsBackVal", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Opacity", "BwCoordsBackAlpha", 0, 1, 0.01, percent)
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
		UI.slider(page, "Outline Color Saturation", "BwCrossHairOutlineSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Vibrance", "BwCrossHairOutlineVal", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Opacity", "BwCrossHairOutlineAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color brightness", "BwCrossHairOutlineValue", 0, 1, 0.01, percent)
		UI.segmented(page, "Mode", "BwCrossHairMode", { "Custom", "Image" })
		UI.segmented(page, "Image", "BwCrossHairImage", { "PC", "Mobile", "Turret", "Mouse lock", "Image ID" })
		textField(page, "Image ID", "BwCrossHairImageId", "Any image id, used when Image is set to Image ID. Length sets its size.")
		heading(page, "DamageIndicator", "right")
		toggle(page, "DamageIndicator", "BwDamageIndicator", "Restyles the damage numbers.")
		UI.slider(page, "Size", "BwDamageIndicatorSize", 8, 64, 1, tostring)
		toggle(page, "Outline", "BwDamageIndicatorOutline")
		UI.slider(page, "Color", "BwDamageIndicatorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Color Saturation", "BwDamageIndicatorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Color Vibrance", "BwDamageIndicatorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Color Opacity", "BwDamageIndicatorAlpha", 0, 1, 0.01, percent)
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
		UI.slider(page, "FOV", "BwFovValue", 30, 120, 1, function(v)
			return v .. " deg"
		end)
		heading(page, "FPS", "left")
		toggle(page, "FPS", "BwFps", "The current framerate.")
		UI.segmented(page, "Font", "BwFpsFont", { "Vape", "GothamMedium", "GothamBold", "SourceSans", "Arial", "Code", "Oswald", "TitilliumWeb" })
		heading(page, "FPSUnlocker", "right")
		toggle(page, "FPSUnlocker", "BwFpsUnlocker", "Removes the framerate cap.")
		heading(page, "HitColor", "left")
		toggle(page, "HitColor", "BwHitColor", "Changes the colour of the flash players get when they take damage.")
		UI.slider(page, "Hit", "BwHitColorHue", 0, 1, 0.01, percent)
		UI.slider(page, "Hit Saturation", "BwHitColorSat", 0, 1, 0.01, percent)
		UI.slider(page, "Hit Vibrance", "BwHitColorVal", 0, 1, 0.01, percent)
		UI.slider(page, "Hit Opacity", "BwHitColorAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Opacity", "BwHitColorOpacity", 0, 1, 0.05, tostring)
		heading(page, "HitFix", "right")
		toggle(page, "HitFix", "BwHitFix", "Lines your hits up with the game's own raycast.")
		heading(page, "Keystrokes", "left")
		toggle(page, "Keystrokes", "BwKeystrokes", "Your movement keys and clicks per second.")
		UI.segmented(page, "Key Style", "BwKeystrokesStyle", { "Keyboard", "Arrow" })
		UI.segmented(page, "Mouse Style", "BwKeystrokesMouse", { "Button", "Icon" })
		toggle(page, "Show Spacebar", "BwKeystrokesSpace")
		toggle(page, "Show CPS Only", "BwKeystrokesCpsOnly")
		heading(page, "Memory", "right")
		toggle(page, "Memory", "BwMemory", "The memory Roblox is using.")
		heading(page, "MotionBlur", "left")
		toggle(page, "MotionBlur", "BwMotionBlur", "Blurs the picture when you turn quickly.")
		UI.slider(page, "Strength", "BwMotionBlurStrength", 0.5, 10, 0.1, tostring)
		UI.slider(page, "Movement amount", "BwMotionBlurMove", 0, 10, 0.1, tostring)
		UI.slider(page, "Max blur", "BwMotionBlurMax", 2, 30, 0.1, tostring)
		UI.slider(page, "Smoothness", "BwMotionBlurSmooth", 2, 120, 0.1, tostring)
		heading(page, "NoClickDelay", "right")
		toggle(page, "NoClickDelay", "BwNoClickDelay", "Removes the 9 clicks a second cap on swinging.")
		UI.slider(page, "Delay", "BwNoClickDelayCps", 1, 30, 1, cps, "Highest clicks per second a swing still goes through at.")
		toggle(page, "Swing lock", "BwNoClickDelayLock")
		toggle(page, "Drill", "BwNoClickDelayDrill")
		heading(page, "Ping", "left")
		toggle(page, "Ping", "BwPing", "Your connection delay to the server.")
		heading(page, "PotionStatus", "right")
		toggle(page, "PotionStatus", "BwPotionStatus", "Lists the effects on you.")
		toggle(page, "Render background", "BwPotionStatusBack", "Render background.")
		UI.slider(page, "Background Color", "BwPotionStatusBackHue", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Saturation", "BwPotionStatusBackSat", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Vibrance", "BwPotionStatusBackVal", 0, 1, 0.01, percent)
		UI.slider(page, "Background Color Opacity", "BwPotionStatusBackAlpha", 0, 1, 0.01, percent)
		toggle(page, "Show Positive Effects", "BwPotionStatusPositive")
		heading(page, "ReachDisplay", "left")
		toggle(page, "ReachDisplay", "BwReachDisplay", "Shows how far away the last player you hit was.")
		heading(page, "Speedmeter", "right")
		toggle(page, "Speedmeter", "BwSpeedmeter", "Your average speed in studs a second.")
		heading(page, "TimeChanger", "left")
		toggle(page, "TimeChanger", "BwTimeChanger", "Changes the time of day on your screen.")
		UI.slider(page, "Time", "BwTimeChangerTime", 0, 24, 1, function(v)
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
		UI.slider(page, "Fill Color Saturation", "BwViewModelFillSat", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Vibrance", "BwViewModelFillVal", 0, 1, 0.01, percent)
		UI.slider(page, "Fill Color Opacity", "BwViewModelFillAlpha", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color", "BwViewModelOutlineHue", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Saturation", "BwViewModelOutlineSat", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Vibrance", "BwViewModelOutlineVal", 0, 1, 0.01, percent)
		UI.slider(page, "Outline Color Opacity", "BwViewModelOutlineAlpha", 0, 1, 0.01, percent)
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
	-- A main window with the categories, one column window per category, one row per module. Every size,
	-- color and position below is in the units of a 220 wide column (the layout this style follows) and is
	-- multiplied by one scale for the screen. Every control drives the same Config keys as the Potent menu.
	registryCategory, registryLast = nil, nil
	UI.slider, UI.segmented, UI.cycler, UI.button = shellSlider, shellSegmented, shellCycler, shellButton
	local v4Modules, v4Order, v4ByCategory = {}, {}, {}
	for _, entry in ipairs(registry) do
		if entry.key then
			table.insert(v4Modules, entry)
			if not v4ByCategory[entry.category] then
				v4ByCategory[entry.category] = {}
				table.insert(v4Order, entry.category)
			end
			table.insert(v4ByCategory[entry.category], entry)
		elseif v4Modules[#v4Modules] and v4Modules[#v4Modules].category == entry.category then
			-- rows recorded on a helper card belong to the module above it
			for _, row in ipairs(entry.rows) do
				table.insert(v4Modules[#v4Modules].rows, row)
			end
		end
	end
	local v4Connections, v4Token, v4First = {}, 0, true
	local buildV4
	function buildV4()
		v4Token += 1
		local token = v4Token
		for _, connection in ipairs(v4Connections) do
			pcall(function()
				connection:Disconnect()
			end)
		end
		table.clear(v4Connections)
		local function own(connection)
			table.insert(v4Connections, connection)
			table.insert(B.connections, connection)
			return connection
		end
		local modules, order, byCategory = v4Modules, v4Order, v4ByCategory
		for _, entry in ipairs(modules) do
			entry.holder, entry.refreshers, entry.row, entry.hover = nil, nil, nil, false
		end
		local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
		local inputService = game:GetService("UserInputService")
		local httpService = game:GetService("HttpService")
		local tweenService = game:GetService("TweenService")
		local wasOpen = false
		local old = guiParent:FindFirstChild("BedWarsV4")
		if old then
			wasOpen = old.Enabled
			old:Destroy()
		end
		local screen = Instance.new("ScreenGui")
		screen.Name, screen.ResetOnSpawn, screen.IgnoreGuiInset, screen.DisplayOrder, screen.Enabled = "BedWarsV4", false, true, 60, false
		screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screen.Parent = guiParent
		local camera = workspace.CurrentCamera
		local view = camera and camera.ViewportSize or Vector2.new(1920, 1080)
		-- the scale snaps to whole text sizes so letters stay sharp: 14 px text at a 1920 x 1080 screen
		local scale
		do
			local size
			if Config.V4Rescale ~= false then
				size = math.max(math.round(14 * math.min(view.X / 1920, view.Y / 1080)), 6)
			else
				size = math.max(math.round(14 * (tonumber(Config.V4Scale) or 1)), 6)
			end
			scale = size == 14 and 1 or (size + 0.01) / 14
		end
		local function s(value)
			return math.floor(value * scale + 0.5)
		end
		local WIDTH, ROW, HEAD, GAP, PAD = s(220), s(40), s(37), s(4), s(12)
		local SANS = Font.new("rbxassetid://12187365364", Enum.FontWeight.Regular)
		local SANS_BOLD = Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold)
		local TWEEN = TweenInfo.new(0.16, Enum.EasingStyle.Linear)
		-- ── colors: four base palettes, the shades are steps of brightness from them ──
		local P = {}
		do
			local KEYS = { "Main", "Text", "Arrow", "ArrowHover", "Stroke", "Secondary", "Star", "Input", "Primary" }
			local BASES = {
				Dark = { { 26, 25, 26 }, { 200, 200, 200 }, { 140, 140, 140 }, { 220, 220, 220 }, { 85, 85, 85 }, { 163, 163, 163 }, { 122, 122, 122 }, { 20, 20, 20 }, { 209, 209, 209 } },
				Light = { { 247, 247, 249 }, { 50, 50, 57 }, { 101, 101, 109 }, { 22, 22, 27 }, { 204, 204, 212 }, { 88, 88, 96 }, { 137, 137, 145 }, { 240, 240, 243 }, { 40, 40, 46 } },
				Pink = { { 244, 228, 236 }, { 86, 40, 66 }, { 138, 84, 113 }, { 58, 20, 42 }, { 222, 176, 200 }, { 122, 70, 99 }, { 168, 118, 145 }, { 238, 218, 228 }, { 72, 32, 55 } },
				Blue = { { 21, 26, 40 }, { 213, 221, 237 }, { 147, 159, 186 }, { 243, 246, 252 }, { 52, 63, 91 }, { 163, 174, 198 }, { 101, 113, 142 }, { 10, 13, 21 }, { 225, 231, 244 } },
			}
			local SHADES = {
				Panel = { "Main", -0.02 }, Deep = { "Main", -0.04 }, Hover = { "Main", 0.02 }, Track = { "Main", 0.034 }, Badge = { "Main", 0.04 }, Raised = { "Main", 0.05 }, Lift = { "Main", 0.0875 },
				Edge = { "Main", 0.1 }, Off = { "Main", 0.14 }, Icon = { "Main", 0.37 }, Dim = { "Text", -0.16 }, Faded = { "Text", -0.29 }, Hint = { "Text", -0.31 }, Quiet = { "Text", -0.4 },
				Muted = { "Text", -0.43 }, Bright = { "Text", 0.2 },
			}
			local base = BASES[Config.V4Theme] or BASES.Dark
			for index, key in ipairs(KEYS) do
				P[key] = Color3.fromRGB(base[index][1], base[index][2], base[index][3])
			end
			local _, _, mainValue = P.Main:ToHSV()
			local sign = mainValue > 0.5 and -1 or 1
			for name, rule in pairs(SHADES) do
				local hue, sat, value = P[rule[1]]:ToHSV()
				P[name] = Color3.fromHSV(hue, sat, math.clamp(value + rule[2] * sign, 0, 1))
			end
			P.OnAccent = Color3.new(1, 1, 1)
		end
		local C = {
			window = P.Main, options = P.Panel, nested = P.Deep, main = P.Panel, mainRow = P.Hover, text = P.Text, soft = P.Dim, dim = P.Icon, chevron = P.Arrow, line = P.Track,
			off = P.Off, chip = P.Badge, misc = P.Muted, profile = P.Quiet, edge = P.Raised, star = P.Star, faded = P.Faded, stroke = P.Stroke,
		}
		-- ── the accent: one of seven colors, or a custom one, or a moving rainbow ──
		local ACCENTS = { "FA3238", "F26321", "FCB316", "058568", "2F7AE5", "7E54D9", "E86098" }
		local accentNow = Color3.fromHex(ACCENTS[4])
		local function computeAccent()
			if Config.V4Rainbow == true then
				local hue = (os.clock() * 0.1 * (tonumber(Config.V4RainbowSpeed) or 1)) % 1
				return Color3.fromHSV(hue, tonumber(Config.V4Sat) or 0.96, math.max(tonumber(Config.V4Vib) or 0.52, 0.5))
			elseif Config.V4Custom == true then
				return Color3.fromHSV(tonumber(Config.V4Hue) or 0.46, tonumber(Config.V4Sat) or 0.96, tonumber(Config.V4Vib) or 0.52)
			end
			return Color3.fromHex(ACCENTS[math.clamp(tonumber(Config.V4Accent) or 4, 1, #ACCENTS)])
		end
		accentNow = computeAccent()
		local function accent()
			return accentNow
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
			props.TextSize = props.TextSize or s(14)
			props.TextColor3 = props.TextColor3 or P.Text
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
		--- A small arrow head drawn from two bars. Text = "v" points down, "^" up, ">" right.
		--- One of the owner's menu pictures at its own pixel size (scaled with the menu), centred in its parent.
		local function art(parent, name, props)
			local image, wide, high = UI.logo("ui_" .. name)
			if not image then
				return nil
			end
			local picture = make("ImageLabel", { Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(wide), s(high)), BackgroundTransparency = 1, Image = image }, parent)
			for key, value in pairs(props or {}) do
				picture[key] = value
			end
			return picture
		end
		--- The same, for a button that used a text sign: the picture takes over the sign and keeps following the
		-- button's text colour and transparency, so its hover and state colours go on working.
		local function artFollow(holder, name, props)
			local picture = art(holder, name, props)
			if picture then
				holder.Text = ""
				local function follow()
					picture.ImageColor3, picture.ImageTransparency = holder.TextColor3, holder.TextTransparency
				end
				holder:GetPropertyChangedSignal("TextColor3"):Connect(follow)
				holder:GetPropertyChangedSignal("TextTransparency"):Connect(follow)
				follow()
			end
			return picture
		end
		local function arrowHead(holder, color, kind)
			holder.TextTransparency = 1
			do
				-- the side arrow turns to point down or up; the two down arrows flip when open
				local name = kind or "expandarrow"
				local picture = art(holder, name, { ImageColor3 = color or P.Arrow })
				if picture then
					local function turn()
						if name == "expandarrow" then
							picture.Rotation = holder.Text == "v" and 90 or holder.Text == "^" and -90 or 0
						else
							picture.Rotation = holder.Text == "^" and 180 or 0
						end
					end
					holder:GetPropertyChangedSignal("Text"):Connect(turn)
					turn()
					return { picture }
				end
			end
			local box = make("Frame", { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(9), s(9)), BackgroundTransparency = 1 }, holder)
			local bars = {}
			for index = 1, 2 do
				bars[index] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(6), 1), BorderSizePixel = 0, BackgroundColor3 = color or P.Arrow }, box)
			end
			local function draw()
				local reach = s(2)
				if holder.Text == "v" then
					bars[1].Position, bars[1].Rotation = UDim2.new(0.5, -reach, 0.5, 0), 38
					bars[2].Position, bars[2].Rotation = UDim2.new(0.5, reach, 0.5, 0), -38
				elseif holder.Text == "^" then
					bars[1].Position, bars[1].Rotation = UDim2.new(0.5, -reach, 0.5, 0), -40
					bars[2].Position, bars[2].Rotation = UDim2.new(0.5, reach, 0.5, 0), 40
				else
					bars[1].Position, bars[1].Rotation = UDim2.new(0.5, 0, 0.5, -reach), 45
					bars[2].Position, bars[2].Rotation = UDim2.new(0.5, 0, 0.5, reach), -45
				end
			end
			holder:GetPropertyChangedSignal("Text"):Connect(draw)
			draw()
			return bars
		end
		--- Small signs, one per window: the owner's pictures where there is one, plain shapes otherwise.
		-- Returns a function that colors it.
		local OWN_ICONS = { Combat = true, Blatant = true, Render = true, Utility = true, World = true, Inventory = true, Kits = true, Profiles = true, StarB = true, Bind = true }
		local UI_ICONS = { Back = "backmini", Overlays = "overlays", Search = "search" }
		local function glyph(parent, kind, x, y)
			local box = make("Frame", { Name = "Glyph", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, y and 0 or 0.5, y or 0), Size = UDim2.fromOffset(s(OWN_ICONS[kind] and 16 or 14), s(OWN_ICONS[kind] and 16 or 14)), BackgroundTransparency = 1 }, parent)
			local parts = {}
			local ownImage = OWN_ICONS[kind] and "icon_" .. kind or UI_ICONS[kind] and "ui_" .. UI_ICONS[kind]
			if ownImage then
				-- the owner's own artwork for this sign, tinted like the drawn ones
				local image = UI.logo(ownImage)
				if image then
					local picture = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, box)
					return function(color)
						picture.ImageColor3 = color
					end, box
				end
			end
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
				bar(14, 2, 0, 0, -45, 1)
				bar(6, 2, -3, 3, 45, 1)
			elseif kind == "Blatant" then
				ring(10, 0, -1, 2)
				bar(2, 2, -2, -2, 0, true)
				bar(2, 2, 2, -2, 0, true)
				bar(6, 2, 0, 6, 0, 1)
			elseif kind == "Render" then
				ring(10, 0, 0, 2)
				bar(4, 4, 0, 0, 0, true)
			elseif kind == "Utility" then
				bar(14, 2, 0, 0, 45, 1)
				bar(14, 2, 0, 0, -45, 1)
			elseif kind == "World" then
				ring(11, 0, 0, 2)
				bar(2, 11, 0, 0, 25)
			elseif kind == "Inventory" then
				bar(14, 9, 0, 2, 0, 2)
				bar(6, 2, 0, -5, 0, 1)
			elseif kind == "Kits" then
				bar(6, 6, -1, -3, 0, true)
				bar(11, 6, -1, 5, 0, 3)
			elseif kind == "Profiles" then
				bar(14, 4, 0, -3, 0, 1)
				bar(9, 3, -3, 3, 0, 1)
			elseif kind == "Overlays" then
				bar(3, 9, -4, 0, 0, 1)
				bar(3, 6, 0, -1, 0, 1)
				bar(3, 8, 4, -1, 0, 1)
			elseif kind == "Settings" then
				ring(8, 0, 0, 3)
			elseif kind == "Search" then
				ring(8, -1, -1, 2)
				bar(5, 2, 4, 4, 45, 1)
			elseif kind == "Back" then
				bar(14, 14, 0, 0, 0, true)
			elseif kind == "Star" then
				bar(10, 10, 0, 0, 45, 2)
			else
				bar(10, 10, 0, 0, 0, 3)
			end
			return function(color)
				for _, part in ipairs(parts) do
					if part:IsA("UIStroke") then
						part.Color = color
					else
						part.BackgroundColor3 = color
					end
				end
			end, box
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
		local dragging = false
		local function draggable(handle, frame, name)
			local held, from, start
			handle.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					held, from, start = true, input.Position, frame.Position
				end
			end)
			handle.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 and held then
					held = false
					task.delay(0.05, function()
						dragging = false
					end)
					-- positions are kept in layout units so they survive a change of scale
					remember(name, "x", frame.Position.X.Offset / scale)
					remember(name, "y", frame.Position.Y.Offset / scale)
				end
			end)
			own(inputService.InputChanged:Connect(function(input)
				if held and input.UserInputType == Enum.UserInputType.MouseMovement then
					local delta = input.Position - from
					if delta.Magnitude > 3 then
						dragging = true
					end
					frame.Position = UDim2.fromOffset(start.X.Offset + delta.X, start.Y.Offset + delta.Y)
				end
			end))
		end
		local repaint = {}
		local windows = {}
		--- A window: a header (sign, name, fold arrow) over a list. Folding and showing are kept per window.
		local function window(name, x, y, title, options)
			options = options or {}
			local place = saved[name] or {}
			local head = s(options.head or 37)
			local frame = make("Frame", { Name = name, Position = UDim2.fromOffset(s(place.x or x), s(place.y or y)), Size = UDim2.fromOffset(WIDTH, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = options.color or P.Main, BorderSizePixel = 0 }, screen)
			make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, frame)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			make("UIStroke", { Color = P.Stroke, Thickness = 1, Transparency = 0.8 }, frame)
			local shadow
			pcall(function()
				shadow = Instance.new("UIShadow")
				shadow.Parent = frame
			end)
			windows[name] = { frame = frame, x = x, y = y, hidden = options.hidden == true }
			local header = label({ Name = "Header", Size = UDim2.new(1, 0, 0, head), Text = "", LayoutOrder = 0 }, frame, "TextButton")
			local middle = s(options.middle or 20)
			local paintGlyph = options.sign ~= false and glyph(header, name, PAD, middle) or nil
			if paintGlyph then
				paintGlyph(P.Text)
			end
			local caption = label({ Name = "Caption", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(paintGlyph and s(options.titleX or 33) or PAD, middle), Size = UDim2.new(1, -s(70), 0, s(20)), Text = title or name, TextSize = s(13) }, header)
			local chevron = label({ Name = "Fold", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(s(191), middle), Size = UDim2.fromOffset(s(27), s(36)), Text = "v", TextXAlignment = Enum.TextXAlignment.Center }, header, "TextButton")
			arrowHead(chevron, nil, "downexpand")
			local body = make("ScrollingFrame", { Name = "List", Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = math.max(1, s(2)), ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.75, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, LayoutOrder = 1 }, frame)
			local layout = make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, s(options.padding or 0)) }, body)
			local foot = make("Frame", { Name = "Foot", Size = UDim2.new(1, 0, 0, s(options.foot or 4)), BackgroundTransparency = 1, LayoutOrder = 2 }, frame)
			local limit = s(options.limit or 560)
			local function fit()
				body.Size = UDim2.new(1, 0, 0, math.min(layout.AbsoluteContentSize.Y, limit))
			end
			layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
			local function fold(closed)
				body.Visible, foot.Visible = not closed, not closed
				chevron.Text = closed and ">" or "v"
			end
			chevron.MouseButton1Click:Connect(function()
				fold(body.Visible)
				remember(name, "folded", not body.Visible)
			end)
			header.MouseButton2Click:Connect(function()
				fold(body.Visible)
				remember(name, "folded", not body.Visible)
			end)
			if place.folded then
				fold(true)
			end
			if place.hidden or (place.hidden == nil and options.hidden) then
				frame.Visible = false
			end
			draggable(header, frame, name)
			table.insert(repaint, function()
				if shadow then
					shadow.Enabled = Config.V4Shadows ~= false
				end
			end)
			return frame, body, header, caption, chevron
		end
		-- ── option rows: sizes, colors and order are those of the reference menu (220-wide base) ──
		local function optionRow(parent, height, order)
			return make("Frame", { Size = UDim2.new(1, 0, 0, s(height)), BackgroundTransparency = 1, LayoutOrder = order }, parent)
		end
		local function rounded(object, radius)
			make("UICorner", { CornerRadius = UDim.new(0, s(radius)) }, object)
			return object
		end
		--- The bordered box several rows share: an outer plate one pixel larger than the inner one.
		local function plate(frame, x, y, w, h, radius, outerColor)
			local outer = rounded(make("Frame", { Position = UDim2.fromOffset(s(x), s(y)), Size = UDim2.fromOffset(s(w), s(h)), BackgroundColor3 = outerColor or C.line, BorderSizePixel = 0 }, frame), radius)
			local inner = rounded(label({ Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), Text = "", BackgroundTransparency = 0, BackgroundColor3 = C.window }, outer, "TextButton"), radius)
			return inner, outer
		end
		local function optionToggle(parent, row, order, refreshers)
			local frame = optionRow(parent, 30, order)
			local button = label({ Size = UDim2.fromScale(1, 1), Text = "" }, frame, "TextButton")
			local name = label({ Position = UDim2.fromOffset(s(10), 0), Size = UDim2.new(1, -s(44), 1, 0), Text = row.label, TextSize = s(14), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, frame)
			local pill = make("Frame", { Position = UDim2.fromOffset(s(190), s(9)), Size = UDim2.fromOffset(s(22), s(12)), BorderSizePixel = 0 }, frame)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
			local knob = make("Frame", { Size = UDim2.fromOffset(s(8), s(8)), BorderSizePixel = 0, BackgroundColor3 = C.window, Position = UDim2.fromOffset(s(2), s(2)) }, pill)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
			local shown
			local function paint(animate)
				local on = Config[row.key] == true
				if shown ~= on then
					local goal = { Position = UDim2.fromOffset(on and s(12) or s(2), s(2)) }
					if animate == true and shown ~= nil then
						game:GetService("TweenService"):Create(knob, TweenInfo.new(0.1, Enum.EasingStyle.Linear), goal):Play()
						game:GetService("TweenService"):Create(pill, TweenInfo.new(0.1, Enum.EasingStyle.Linear), { BackgroundColor3 = on and accent() or C.off }):Play()
					else
						knob.Position = goal.Position
						pill.BackgroundColor3 = on and accent() or C.off
					end
					shown = on
				elseif on then
					pill.BackgroundColor3 = accent()
				end
			end
			button.MouseButton1Click:Connect(function()
				Config[row.key] = not (Config[row.key] == true)
				paint(true)
				pcall(UI.refreshAll)
				if row.changed then
					row.changed()
				end
			end)
			button.MouseEnter:Connect(function()
				name.TextColor3 = C.text
			end)
			button.MouseLeave:Connect(function()
				name.TextColor3 = C.soft
			end)
			table.insert(refreshers, paint)
		end
		--- A value shown at the right of a slider row; click it to type the number.
		local function valueText(frame, rightEdge, getText, onTyped)
			local shown = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(s(rightEdge), s(9)), Size = UDim2.fromOffset(s(60), s(15)), Text = "", TextSize = s(11), TextColor3 = C.soft, TextXAlignment = Enum.TextXAlignment.Right }, frame, "TextButton")
			local box = make("TextBox", { AnchorPoint = Vector2.new(1, 0), Position = shown.Position, Size = shown.Size, Text = "", Visible = false, ClearTextOnFocus = false, BackgroundTransparency = 1, FontFace = SANS, TextSize = s(11), TextColor3 = C.soft, TextXAlignment = Enum.TextXAlignment.Right, BorderSizePixel = 0 }, frame)
			shown.MouseButton1Click:Connect(function()
				box.Text = (getText():match("^-?[%d%.]+") or "")
				shown.Visible, box.Visible = false, true
				box:CaptureFocus()
			end)
			box.FocusLost:Connect(function()
				local typed = tonumber(box.Text)
				shown.Visible, box.Visible = true, false
				if typed then
					onTyped(typed)
				end
			end)
			return shown
		end
		local function optionSlider(parent, row, order, refreshers)
			local frame = optionRow(parent, 50, order)
			label({ Position = UDim2.fromOffset(s(10), s(2)), Size = UDim2.fromOffset(s(130), s(30)), Text = row.label, TextSize = s(11), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, frame)
			local low, high, step = row.min, row.max, row.step or 1
			local paint
			local function show(v)
				local ok, text = pcall(row.format or tostring, v)
				return ok and tostring(text) or tostring(v)
			end
			local value = valueText(frame, 211, function()
				return show(tonumber(Config[row.key]) or low)
			end, function(typed)
				Config[row.key] = math.clamp(typed, low, high)
				paint()
				pcall(UI.refreshAll)
			end)
			local track = label({ Position = UDim2.fromOffset(s(10), s(29)), Size = UDim2.fromOffset(s(200), s(18)), Text = "" }, frame, "TextButton")
			local line = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, s(2)), BorderSizePixel = 0, BackgroundColor3 = C.line }, track)
			local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, line)
			local gap = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(24), s(4)), BorderSizePixel = 0, BackgroundColor3 = C.options }, track)
			local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(14), s(14)), BorderSizePixel = 0 }, gap)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
			function paint()
				local now = tonumber(Config[row.key]) or low
				local share = high > low and math.clamp((now - low) / (high - low), 0, 1) or 0
				-- the handle keeps inside the line, as in the reference (its center runs from 8 to 192 of 200)
				local at = (s(8) + share * (track.AbsoluteSize.X > 0 and (track.AbsoluteSize.X - s(16)) or s(184))) / math.max(track.AbsoluteSize.X, s(200))
				fill.Size = UDim2.fromScale(at, 1)
				gap.Position = UDim2.fromScale(at, 0.5)
				fill.BackgroundColor3, knob.BackgroundColor3 = accent(), accent()
				value.Text = show(now)
			end
			local sliding = false
			local function setFrom(x)
				local share = math.clamp((x - track.AbsolutePosition.X - s(8)) / math.max(track.AbsoluteSize.X - s(16), 1), 0, 1)
				local snapped = math.clamp(math.floor((low + share * (high - low)) / step + 0.5) * step, low, high)
				Config[row.key] = math.floor(snapped * 1000 + 0.5) / 1000
				paint()
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = true
					setFrom(input.Position.X)
				end
			end)
			own(inputService.InputChanged:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
					setFrom(input.Position.X)
				end
			end))
			own(inputService.InputEnded:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = false
					pcall(UI.refreshAll)
					if row.changed then
						row.changed()
					end
				end
			end))
			table.insert(refreshers, paint)
		end
		local function optionDropdown(parent, row, order, refreshers)
			local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order }, parent)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			local top = optionRow(frame, 40, 0)
			local head = plate(top, 10, 4, 200, 29, 6)
			local name = label({ Position = UDim2.fromOffset(s(9), 0), Size = UDim2.new(1, -s(26), 1, 0), Text = "", TextSize = s(13), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, head)
			local arrow = label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -s(8), 0.5, 0), Size = UDim2.fromOffset(s(12), s(12)), Text = "v" }, head)
			arrowHead(arrow)
			local list = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 1 }, frame)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
			make("UIPadding", { PaddingBottom = UDim.new(0, s(4)) }, list)
			local function current()
				if row.getLabel then
					local ok, text = pcall(row.getLabel)
					return ok and tostring(text) or ""
				end
				return tostring(Config[row.key] or (row.list and row.list[1]) or "")
			end
			local function paint()
				name.Text = row.label .. " - " .. current()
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
					local item = label({ Size = UDim2.new(1, 0, 0, s(26)), Text = "", LayoutOrder = index }, list, "TextButton")
					local text = label({ Position = UDim2.fromOffset(s(20), 0), Size = UDim2.new(1, -s(30), 1, 0), Text = shown, TextSize = s(13), TextColor3 = shown == current() and accent() or C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, item)
					item.MouseEnter:Connect(function()
						if shown ~= current() then
							text.TextColor3 = C.text
						end
					end)
					item.MouseLeave:Connect(function()
						text.TextColor3 = shown == current() and accent() or C.soft
					end)
					item.MouseButton1Click:Connect(function()
						if row.onPick then
							pcall(row.onPick, option)
						else
							Config[row.key] = option.id
						end
						list.Visible = false
						arrow.Text = "v"
						paint()
						pcall(UI.refreshAll)
						if row.changed then
							row.changed()
						end
					end)
				end
			end
			head.MouseButton1Click:Connect(function()
				list.Visible = not list.Visible
				arrow.Text = list.Visible and "^" or "v"
				if list.Visible then
					fill()
				end
			end)
			table.insert(refreshers, paint)
		end
		local function optionText(parent, row, order, refreshers)
			local frame = optionRow(parent, 50, order)
			local inner = plate(frame, 10, 4, 200, 41, 4)
			inner.Active = false
			label({ Position = UDim2.fromOffset(s(10), s(5)), Size = UDim2.new(1, -s(16), 0, s(15)), Text = row.label, TextSize = s(11), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, inner)
			local box = make("TextBox", { Position = UDim2.fromOffset(s(10), s(19)), Size = UDim2.new(1, -s(16), 0, s(17)), Text = tostring(Config[row.key] or ""), PlaceholderText = "Click to set", PlaceholderColor3 = C.misc, ClearTextOnFocus = false, FontFace = SANS, TextSize = s(13), TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BorderSizePixel = 0, BackgroundTransparency = 1 }, inner)
			box.FocusLost:Connect(function()
				Config[row.key] = box.Text
				pcall(UI.refreshAll)
			end)
			table.insert(refreshers, function()
				if not box:IsFocused() then
					box.Text = tostring(Config[row.key] or "")
				end
			end)
		end
		--- A list of entries (item names, player names): the row shows how many there are and what they are; a click
		-- opens a small panel beside it with a box to add an entry and one line per entry with a remove button.
		-- Stored as one comma separated text, the same value the plain text box wrote.
		local LIST_ROWS = { ["AutoBank"] = { ["whitelist"] = true }, ["AutoBuilder"] = { ["blacklist"] = true }, ["AutoBuy"] = { ["item"] = true }, ["AutoChestSplit"] = { ["items"] = true }, ["AutoClicker"] = { ["blacklist"] = true }, ["AutoCyber"] = { ["whitelist"] = true }, ["AutoFish"] = { ["blacklisted loot"] = true }, ["AutoMatchDodge"] = { ["players whitelist"] = true }, ["AutoShoot"] = { ["projectiles"] = true }, ["AutoTrap"] = { ["list"] = true }, ["BedProtector"] = { ["blacklist"] = true, ["whitelist"] = true }, ["Block-In"] = { ["blacklist"] = true }, ["Clutch"] = { ["blacklist"] = true }, ["ESP"] = { ["inventory items"] = true, ["highlighted players"] = true }, ["FastBreak"] = { ["blocks"] = true }, ["ItemESP"] = { ["trap list"] = true, ["allowed items"] = true }, ["Killaura"] = { ["projectiles"] = true }, ["Nuker"] = { ["custom blocks"] = true }, ["ProjectileAimbot"] = { ["blacklist"] = true }, ["ProjectileAura"] = { ["projectiles"] = true }, ["SilentAim"] = { ["blacklist"] = true }, ["StorageESP"] = { ["item"] = true } }
		local listPanel
		local function optionList(parent, row, order, refreshers)
			local frame = optionRow(parent, 50, order)
			local inner = plate(frame, 10, 4, 200, 41, 4)
			art(inner, "allowediconmini", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(s(10), s(14)) })
			label({ Position = UDim2.fromOffset(s(35), s(6)), Size = UDim2.fromOffset(s(130), s(15)), Text = row.label, TextSize = s(15), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, inner)
			local count = label({ Position = UDim2.fromOffset(0, s(6)), Size = UDim2.fromOffset(s(185), s(15)), Text = "0", TextSize = s(15), TextColor3 = C.soft, TextXAlignment = Enum.TextXAlignment.Right }, inner)
			local summary = label({ Position = UDim2.fromOffset(s(35), s(21)), Size = UDim2.fromOffset(s(155), s(15)), Text = "None", TextSize = s(11), TextColor3 = Color3.fromHex("5A5A5A"), TextTruncate = Enum.TextTruncate.AtEnd }, inner)
			local function values()
				local out = {}
				for piece in tostring(Config[row.key] or ""):gmatch("[^,]+") do
					piece = piece:match("^%s*(.-)%s*$")
					if piece ~= "" then
						table.insert(out, piece)
					end
				end
				return out
			end
			local redraw
			local function paint()
				local list = values()
				count.Text = tostring(#list)
				summary.Text = #list > 0 and table.concat(list, ", ") or "None"
				if redraw then
					redraw(list)
				end
			end
			local function store(list)
				Config[row.key] = table.concat(list, ", ")
				paint()
				pcall(UI.refreshAll)
			end
			local function close()
				if listPanel then
					listPanel.frame:Destroy()
					listPanel = nil
				end
				redraw = nil
			end
			local function open()
				local mine = listPanel and listPanel.row == row
				if listPanel then
					listPanel.frame:Destroy()
					listPanel = nil
				end
				if mine then
					redraw = nil
					return
				end
				local panel = rounded(label({ Name = "ListPanel", Size = UDim2.fromOffset(s(220), s(85)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Main, ZIndex = 20, Active = true }, screen, "TextButton"), 5)
				panel.AutoButtonColor = false
				make("UIStroke", { Color = Color3.fromHex("555555"), Thickness = 1, Transparency = 0.8 }, panel)
				local x = frame.AbsolutePosition.X + frame.AbsoluteSize.X + s(6)
				if x + s(220) > screen.AbsoluteSize.X then
					x = frame.AbsolutePosition.X - s(226)
				end
				panel.Position = UDim2.fromOffset(x, math.max(frame.AbsolutePosition.Y + game:GetService("GuiService"):GetGuiInset().Y, 0))
				listPanel = { frame = panel, row = row }
				art(panel, "allowedicon", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(s(10), s(13)) })
				label({ Position = UDim2.fromOffset(s(36), s(11)), Size = UDim2.fromOffset(s(145), s(20)), Text = row.label, TextSize = s(13), TextColor3 = P.Text, TextTruncate = Enum.TextTruncate.AtEnd }, panel)
				local shut = label({ Name = "Close", Position = UDim2.fromOffset(s(185), s(9)), Size = UDim2.fromOffset(s(24), s(24)), Text = "\u{00D7}", TextSize = s(18), TextColor3 = Color3.fromRGB(251, 251, 251), TextTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Center }, panel, "TextButton")
				artFollow(shut, "close")
				shut.MouseEnter:Connect(function()
					shut.TextTransparency = 0
				end)
				shut.MouseLeave:Connect(function()
					shut.TextTransparency = 0.5
				end)
				shut.MouseButton1Click:Connect(close)
				local entryOuter = rounded(make("Frame", { Position = UDim2.fromOffset(s(10), s(45)), Size = UDim2.fromOffset(s(200), s(31)), BackgroundColor3 = Color3.fromHex("1F1E1F"), BorderSizePixel = 0 }, panel), 5)
				rounded(make("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundColor3 = P.Panel, BorderSizePixel = 0 }, entryOuter), 5)
				local box = make("TextBox", { Position = UDim2.fromOffset(s(10), 0), Size = UDim2.fromOffset(s(160), s(31)), Text = "", PlaceholderText = "Add entry...", PlaceholderColor3 = C.misc, ClearTextOnFocus = false, FontFace = SANS, TextSize = s(13), TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1 }, entryOuter)
				local plus = label({ Name = "Add", Position = UDim2.fromOffset(s(174), s(8)), Size = UDim2.fromOffset(s(16), s(16)), Text = "+", TextSize = s(15), TextColor3 = accent(), TextTransparency = 0.3, TextXAlignment = Enum.TextXAlignment.Center }, entryOuter, "TextButton")
				artFollow(plus, "add")
				local function add()
					local text = box.Text:match("^%s*(.-)%s*$")
					if text == "" then
						return
					end
					local list = values()
					for _, have in ipairs(list) do
						if have:lower() == text:lower() then
							box.Text = ""
							return
						end
					end
					table.insert(list, text)
					box.Text = ""
					store(list)
				end
				plus.MouseButton1Click:Connect(add)
				box.FocusLost:Connect(function(enter)
					if enter then
						add()
					end
				end)
				local lines, drawn = {}, nil
				function redraw(list)
					-- only when the entries changed: this is called on every refresh, and rebuilding the lines
					-- between a press and its release would swallow the click on a remove button
					local now = table.concat(list, "\0")
					if now == drawn then
						return
					end
					drawn = now
					for _, line in ipairs(lines) do
						line:Destroy()
					end
					table.clear(lines)
					for index, text in ipairs(list) do
						local line = rounded(make("Frame", { Name = "Entry", Position = UDim2.fromOffset(s(10), s(82) + (index - 1) * s(35)), Size = UDim2.fromOffset(s(200), s(31)), BackgroundColor3 = Color3.fromHex("1F1E1F"), BorderSizePixel = 0 }, panel), 5)
						local dot = make("Frame", { Position = UDim2.fromOffset(s(10), s(11)), Size = UDim2.fromOffset(s(10), s(10)), BackgroundColor3 = accent(), BorderSizePixel = 0 }, line)
						make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
						label({ Position = UDim2.fromOffset(s(30), 0), Size = UDim2.fromOffset(s(140), s(31)), Text = text, TextSize = s(15), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, line)
						local remove = label({ Name = "Remove", Position = UDim2.fromOffset(s(173), s(7)), Size = UDim2.fromOffset(s(18), s(17)), Text = "\u{00D7}", TextSize = s(14), TextColor3 = Color3.fromRGB(251, 251, 251), TextTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Center }, line, "TextButton")
						artFollow(remove, "closetiny")
						remove.MouseEnter:Connect(function()
							remove.TextTransparency = 0
						end)
						remove.MouseLeave:Connect(function()
							remove.TextTransparency = 0.5
						end)
						remove.MouseButton1Click:Connect(function()
							local now = values()
							table.remove(now, index)
							store(now)
						end)
						table.insert(lines, line)
					end
					panel.Size = UDim2.fromOffset(s(220), s(85) + #list * s(35))
				end
				redraw(values())
			end
			inner.MouseButton1Click:Connect(open)
			table.insert(refreshers, paint)
			paint()
		end
		local function optionButton(parent, row, order, refreshers)
			local frame = optionRow(parent, 31, order)
			local button = plate(frame, 10, 2, 200, 27, 5, C.edge)
			button.Text, button.TextSize, button.TextColor3, button.TextXAlignment, button.TextTruncate = row.label, s(14), C.soft, Enum.TextXAlignment.Center, Enum.TextTruncate.AtEnd
			button.Position, button.Size = UDim2.fromOffset(s(2), s(2)), UDim2.new(1, -s(4), 1, -s(4))
			button.MouseEnter:Connect(function()
				button.TextColor3 = C.text
			end)
			button.MouseLeave:Connect(function()
				button.TextColor3 = C.soft
			end)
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
		end
		--- AutoHotbar's "Hotbars": a list of saved hotbars. The top line adds an empty one; each line under it shows
		-- its nine slots, a click makes it the one in use, a click on the one in use opens the editor (nine slots,
		-- an item search and a grid: left click a slot to pick it, right click to clear it, click an item to put it
		-- in the picked slot). The hotbar in use is also written to the plain layout text the module reads.
		local hotbarWindow
		local showTip, hideTip
		local function optionHotbars(parent, row, order, refreshers)
			local frame = optionRow(parent, 40, order)
			local SLOTS = { "1", "2", "3", "4", "5", "6", "7", "8", "9" }
			local STARTERS = { "diamond_sword", "diamond_pickaxe", "diamond_axe", "shears", "wood_bow", "wool_white", "fireball", "apple", "iron", "gold", "diamond", "emerald" }
			local MEANING = { diamond_sword = "Best sword you have", diamond_pickaxe = "Best pickaxe you have", diamond_axe = "Best axe you have", wood_bow = "Best bow you have", wool_white = "Any solid block you have" }
			local sets = { Selected = 1, Hotbars = {} }
			local function items()
				local ok, list = pcall(function()
					return BW.game.items()
				end)
				setthreadidentity(8)
				return ok and type(list) == "table" and list or {}
			end
			local function picture(name)
				local meta = name and items()[name]
				return meta and meta.image or ""
			end
			local function load()
				sets = { Selected = 1, Hotbars = {} }
				local ok, data = pcall(function()
					return httpService:JSONDecode(Config.BwAutoHotbarSets)
				end)
				if ok and type(data) == "table" and type(data.Hotbars) == "table" then
					for _, one in ipairs(data.Hotbars) do
						local copy = {}
						if type(one) == "table" then
							for slot, name in pairs(one) do
								copy[tostring(slot)] = tostring(name)
							end
						end
						table.insert(sets.Hotbars, copy)
					end
					sets.Selected = math.clamp(tonumber(data.Selected) or 1, 1, math.max(#sets.Hotbars, 1))
				elseif tostring(Config[row.key] or "") ~= "" then
					-- a layout typed before this editor existed becomes the first hotbar
					local first = {}
					for slot, name in tostring(Config[row.key]):gsub("%s", ""):gmatch("(%d)=([%w_]+)") do
						first[slot] = name
					end
					table.insert(sets.Hotbars, first)
				end
			end
			local function save()
				Config.BwAutoHotbarSets = httpService:JSONEncode({ Selected = sets.Selected, Hotbars = sets.Hotbars })
				local parts, active = {}, sets.Hotbars[sets.Selected]
				for _, slot in ipairs(SLOTS) do
					if active and active[slot] then
						table.insert(parts, slot .. "=" .. active[slot])
					end
				end
				Config[row.key] = table.concat(parts, ", ")
			end
			local inner, outer = plate(frame, 10, 4, 200, 31, 4)
			inner.Text, inner.TextSize, inner.TextColor3, inner.TextXAlignment = "   " .. row.label, s(14), C.soft, Enum.TextXAlignment.Left
			local plus = art(inner, "add", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(1, -s(26), 0, s(7)), Size = UDim2.fromOffset(s(14), s(14)), ImageColor3 = accent(), ImageTransparency = 0.3 })
			inner.MouseEnter:Connect(function()
				if plus then
					plus.ImageTransparency = 0
				end
			end)
			inner.MouseLeave:Connect(function()
				if plus then
					plus.ImageTransparency = 0.3
				end
			end)
			local lines, build = {}, nil
			local editing, picked, paintEditor = nil, 1, nil
			local function closeEditor()
				if hotbarWindow then
					hotbarWindow:Destroy()
					hotbarWindow = nil
				end
				editing, paintEditor = nil, nil
			end
			local function openEditor(index)
				closeEditor()
				editing, picked = index, 1
				local window = rounded(label({ Name = "HotbarEditor", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(416), s(347)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Main, ZIndex = 40, Active = true }, screen, "TextButton"), 5)
				window.AutoButtonColor = false
				make("UIStroke", { Color = Color3.fromHex("555555"), Thickness = 1, Transparency = 0.8 }, window)
				hotbarWindow = window
				label({ Position = UDim2.fromOffset(s(12), s(11)), Size = UDim2.new(1, -s(60), 0, s(20)), Text = "Hotbar " .. index, TextSize = s(13), TextColor3 = P.Text, FontFace = SANS_BOLD, ZIndex = 41 }, window)
				local shut = label({ Name = "Close", Position = UDim2.new(1, -s(35), 0, s(9)), Size = UDim2.fromOffset(s(24), s(24)), Text = "\u{00D7}", TextSize = s(18), TextColor3 = Color3.fromRGB(251, 251, 251), TextTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 41 }, window, "TextButton")
				local shutArt = artFollow(shut, "close")
				if shutArt then
					shutArt.ZIndex = 41
				end
				shut.MouseEnter:Connect(function()
					shut.TextTransparency = 0.3
				end)
				shut.MouseLeave:Connect(function()
					shut.TextTransparency = 0.5
				end)
				shut.MouseButton1Click:Connect(closeEditor)
				label({ Position = UDim2.fromOffset(s(12), s(90)), Size = UDim2.new(1, -s(24), 0, s(14)), Text = "Left click a slot to pick it, right click to clear it", TextSize = s(11), TextColor3 = P.Muted, ZIndex = 41 }, window)
				local slotIcons, slotStrokes = {}, {}
				function paintEditor()
					local now = sets.Hotbars[editing]
					for position, slot in ipairs(SLOTS) do
						slotIcons[position].Image = picture(now and now[slot])
						slotStrokes[position].Color = position == picked and accent() or P.Hover
						slotStrokes[position].Thickness = position == picked and 2 or 1
					end
				end
				for position, slot in ipairs(SLOTS) do
					local cell = rounded(label({ Name = "Slot" .. slot, Position = UDim2.fromOffset(s(12) + (position - 1) * s(44), s(44)), Size = UDim2.fromOffset(s(40), s(40)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Panel, ZIndex = 41 }, window, "TextButton"), 5)
					cell.AutoButtonColor = false
					slotStrokes[position] = make("UIStroke", { Color = P.Hover, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, cell)
					slotIcons[position] = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(28), s(28)), BackgroundTransparency = 1, ZIndex = 41 }, cell)
					label({ Position = UDim2.fromOffset(s(4), s(3)), Size = UDim2.fromOffset(s(10), s(10)), Text = slot, TextSize = s(9), TextColor3 = P.Muted, ZIndex = 42 }, cell)
					cell.MouseButton1Click:Connect(function()
						picked = position
						paintEditor()
					end)
					cell.MouseButton2Click:Connect(function()
						local now = sets.Hotbars[editing]
						if now and now[slot] ~= nil then
							now[slot] = nil
							save()
							paintEditor()
							build()
						end
					end)
				end
				local findOuter = rounded(make("Frame", { Position = UDim2.fromOffset(s(12), s(110)), Size = UDim2.fromOffset(s(392), s(31)), BackgroundColor3 = P.Hover, BorderSizePixel = 0, ZIndex = 41 }, window), 5)
				rounded(make("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundColor3 = P.Panel, BorderSizePixel = 0, ZIndex = 41 }, findOuter), 5)
				local find = make("TextBox", { Position = UDim2.fromOffset(s(10), 0), Size = UDim2.new(1, -s(40), 1, 0), Text = "", PlaceholderText = "Search items...", PlaceholderColor3 = P.Muted, ClearTextOnFocus = false, FontFace = SANS, TextSize = s(13), TextColor3 = P.Text, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, ZIndex = 42 }, findOuter)
				art(findOuter, "search", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(1, -s(26), 0, s(8)), ImageColor3 = P.Icon, ZIndex = 42 })
				local grid = make("ScrollingFrame", { Position = UDim2.fromOffset(s(12), s(151)), Size = UDim2.fromOffset(s(396), s(184)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = math.max(2, s(2)), ScrollBarImageTransparency = 0.75, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 41 }, window)
				make("UIGridLayout", { CellPadding = UDim2.fromOffset(s(4), s(4)), CellSize = UDim2.fromOffset(s(40), s(40)), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
				local cells, lastQuery = {}, nil
				local function fill()
					local query = find.Text:lower():gsub(" ", "_")
					if query == lastQuery then
						return
					end
					lastQuery = query
					for _, cell in ipairs(cells) do
						cell:Destroy()
					end
					table.clear(cells)
					local names, all = STARTERS, items()
					if query ~= "" then
						names = {}
						for name, meta in pairs(all) do
							if type(meta) == "table" and meta.image and name:find(query, 1, true) then
								table.insert(names, name)
							end
						end
						table.sort(names)
					end
					for position, name in ipairs(names) do
						if position > 300 then
							break
						end
						local cell = rounded(label({ Name = name, Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Panel, LayoutOrder = position, ZIndex = 41 }, grid, "TextButton"), 5)
						cell.AutoButtonColor = false
						make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(28), s(28)), BackgroundTransparency = 1, Image = picture(name), ZIndex = 42 }, cell)
						cell.MouseEnter:Connect(function()
							cell.BackgroundColor3 = C.line
							showTip(cell, MEANING[name] or name)
						end)
						cell.MouseLeave:Connect(function()
							cell.BackgroundColor3 = P.Panel
							hideTip(cell)
						end)
						cell.MouseButton1Click:Connect(function()
							local now = sets.Hotbars[editing]
							if now then
								now[SLOTS[picked]] = name
								save()
								paintEditor()
								build()
							end
						end)
						table.insert(cells, cell)
					end
				end
				find:GetPropertyChangedSignal("Text"):Connect(fill)
				fill()
				paintEditor()
			end
			function build()
				for _, line in ipairs(lines) do
					line:Destroy()
				end
				table.clear(lines)
				frame.Size = UDim2.new(1, 0, 0, s(40) + #sets.Hotbars * s(31))
				for index, one in ipairs(sets.Hotbars) do
					local active = index == sets.Selected
					local line = rounded(label({ Name = "Hotbar" .. index, Position = UDim2.fromOffset(s(10), s(40) + (index - 1) * s(31)), Size = UDim2.new(1, -s(20), 0, s(28)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = active and C.line or C.window }, frame, "TextButton"), 4)
					line.AutoButtonColor = false
					for position, slot in ipairs(SLOTS) do
						rounded(make("ImageLabel", { Position = UDim2.fromOffset(s(6) + (position - 1) * s(19), s(5)), Size = UDim2.fromOffset(s(18), s(18)), BackgroundColor3 = P.Panel, BorderSizePixel = 0, Image = picture(one[slot]), ImageTransparency = active and 0 or 0.45 }, line), 3)
					end
					local remove = label({ Name = "Remove", Position = UDim2.new(1, -s(22), 0, s(6)), Size = UDim2.fromOffset(s(16), s(16)), Text = "\u{00D7}", TextSize = s(13), TextColor3 = Color3.fromRGB(251, 251, 251), TextTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Center }, line, "TextButton")
					artFollow(remove, "closemini", { Size = UDim2.fromOffset(s(16), s(16)) })
					remove.MouseEnter:Connect(function()
						remove.TextTransparency = 0.3
					end)
					remove.MouseLeave:Connect(function()
						remove.TextTransparency = 0.5
					end)
					line.MouseEnter:Connect(function()
						if index ~= sets.Selected then
							line.BackgroundColor3 = P.Hover
						end
						showTip(line, index == sets.Selected and "Active hotbar, click to edit it" or "Click to make this the active hotbar")
					end)
					line.MouseLeave:Connect(function()
						line.BackgroundColor3 = index == sets.Selected and C.line or C.window
						hideTip(line)
					end)
					line.MouseButton1Click:Connect(function()
						if index == sets.Selected then
							openEditor(index)
							return
						end
						sets.Selected = index
						save()
						build()
					end)
					remove.MouseButton1Click:Connect(function()
						table.remove(sets.Hotbars, index)
						if index < sets.Selected then
							sets.Selected -= 1
						elseif index == sets.Selected then
							sets.Selected = 1
						end
						if editing == index then
							closeEditor()
						elseif editing and editing > index then
							closeEditor()
						end
						save()
						build()
					end)
					table.insert(lines, line)
				end
			end
			inner.MouseButton1Click:Connect(function()
				table.insert(sets.Hotbars, {})
				save()
				build()
			end)
			local seen
			table.insert(refreshers, function()
				local now = tostring(Config.BwAutoHotbarSets) .. "|" .. tostring(Config[row.key])
				if now ~= seen then
					seen = now
					load()
					build()
				end
			end)
			load()
			build()
			seen = tostring(Config.BwAutoHotbarSets) .. "|" .. tostring(Config[row.key])
		end
		--- An action with a key of its own (AutoBank's "Withdraw now"): the name on the left and a small chip on the
		-- right. A click on the chip waits for a key; a click while it waits takes the key away again. The chip shows
		-- the key once there is one, the pencil under the pointer, and the cross while it waits.
		local optionBinding, optionBindPaint = nil, {}
		local function optionBind(parent, row, order, refreshers)
			local frame = optionRow(parent, 40, order)
			label({ Position = UDim2.fromOffset(s(10), 0), Size = UDim2.new(1, -s(44), 1, 0), Text = row.label, TextSize = s(14), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, frame)
			local chip = label({ Name = "Bind", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -s(10), 0, s(10)), Size = UDim2.fromOffset(s(20), s(20)), Text = "", BackgroundTransparency = 0.92, BackgroundColor3 = Color3.new(1, 1, 1) }, frame, "TextButton")
			chip.AutoButtonColor = false
			rounded(chip, 4)
			local mark = art(chip, "bind", { ImageColor3 = P.Muted })
			local key = label({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = s(12), TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Center }, chip)
			local hover = false
			local function paint()
				local waiting = optionBinding == row
				local bound = tostring(Config[row.bindKey] or "")
				local showKey = bound ~= "" and not hover and not waiting
				key.Visible = showKey
				key.Text = bound:sub(1, 3):upper()
				chip.Size = UDim2.fromOffset(showKey and math.max(s(20), key.TextBounds.X + s(10)) or s(20), s(20))
				if mark then
					mark.Visible = not showKey
					mark.Image = UI.logo(waiting and "ui_close" or (hover and "ui_edit" or "ui_bind")) or mark.Image
					mark.Size = waiting and UDim2.fromOffset(s(12), s(12)) or UDim2.fromOffset(s(10), s(10))
					mark.ImageColor3 = (hover or waiting) and P.Dim or P.Muted
				end
			end
			chip.MouseEnter:Connect(function()
				hover = true
				paint()
			end)
			chip.MouseLeave:Connect(function()
				hover = false
				paint()
			end)
			chip.MouseButton1Click:Connect(function()
				if optionBinding == row then
					optionBinding = nil
					Config[row.bindKey] = ""
				else
					optionBinding = row
				end
				paint()
			end)
			optionBindPaint[row] = paint
			table.insert(refreshers, paint)
			paint()
		end
		--- "Target: Players, NPCs / Ignore invisible, behind walls": a summary box that opens its switches.
		local function optionTargets(parent, row, order, refreshers)
			local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order }, parent)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			local top = optionRow(frame, 50, 0)
			local box = plate(top, 10, 4, 200, 41, 4)
			local first = label({ Position = UDim2.fromOffset(s(5), s(6)), Size = UDim2.new(1, -s(8), 0, s(15)), Text = "", TextSize = s(15), TextColor3 = C.text, TextTruncate = Enum.TextTruncate.AtEnd }, box)
			local second = label({ Position = UDim2.fromOffset(s(5), s(21)), Size = UDim2.new(1, -s(8), 0, s(15)), Text = "", TextSize = s(11), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, box)
			local inner = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.nested, BorderSizePixel = 0, Visible = false, LayoutOrder = 1 }, frame)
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
			local frame = optionRow(parent, 50, order)
			label({ Position = UDim2.fromOffset(s(10), s(2)), Size = UDim2.fromOffset(s(90), s(30)), Text = row.label, TextSize = s(11), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, frame)
			local low, high, step = row.low.min, row.low.max, row.low.step or 1
			local paint
			local function show(key)
				local v = tonumber(Config[key]) or low
				local ok, text = pcall(row.low.format or tostring, v)
				return ok and tostring(text) or tostring(v)
			end
			local function typed(key)
				return function(value)
					value = math.clamp(value, low, high)
					if key == row.low.key then
						value = math.min(value, tonumber(Config[row.high.key]) or high)
					else
						value = math.max(value, tonumber(Config[row.low.key]) or low)
					end
					Config[key] = value
					paint()
					pcall(UI.refreshAll)
				end
			end
			local lowText = valueText(frame, 155, function()
				return show(row.low.key)
			end, typed(row.low.key))
			local highText = valueText(frame, 211, function()
				return show(row.high.key)
			end, typed(row.high.key))
			-- the small double arrow between the two numbers
			local between = make("Frame", { Position = UDim2.fromOffset(s(164), s(10)), Size = UDim2.fromOffset(s(12), s(6)), BackgroundTransparency = 1 }, frame)
			if not art(between, "rangeindicator", { ImageColor3 = Color3.fromHex("3E3B3E") }) then
				make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.off, BorderSizePixel = 0 }, between)
				for _, side in ipairs({ 0, 1 }) do
					for _, turn in ipairs({ 45, -45 }) do
						make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(side, side == 0 and s(2) or -s(2), 0.5, (turn == 45) == (side == 0) and -s(1) or s(1)), Size = UDim2.fromOffset(s(4), 1), Rotation = turn, BackgroundColor3 = C.off, BorderSizePixel = 0 }, between)
					end
				end
			end
			local track = label({ Position = UDim2.fromOffset(s(10), s(29)), Size = UDim2.fromOffset(s(200), s(18)), Text = "" }, frame, "TextButton")
			make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, s(2)), BorderSizePixel = 0, BackgroundColor3 = C.line }, track)
			local fill = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(0, 0, 0, s(2)), BorderSizePixel = 0 }, track)
			local handles = {}
			for index = 1, 2 do
				local gap = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(16), s(4)), BorderSizePixel = 0, BackgroundColor3 = C.options }, track)
				handles[index] = { gap = gap, head = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(12), s(18)), Text = index == 1 and "\u{25B6}" or "\u{25C0}", TextSize = s(15), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Font.fromEnum(Enum.Font.SourceSans) }, gap) }
				artFollow(handles[index].head, "range", { Rotation = index == 1 and 0 or 180 })
			end
			local function share(key)
				return high > low and math.clamp(((tonumber(Config[key]) or low) - low) / (high - low), 0, 1) or 0
			end
			local function place(value)
				-- handle centers run from 8 to 192 of the 200 wide line
				return (8 + value * 184) / 200
			end
			function paint()
				local a, b = place(share(row.low.key)), place(share(row.high.key))
				handles[1].gap.Position, handles[2].gap.Position = UDim2.fromScale(a, 0.5), UDim2.fromScale(b, 0.5)
				fill.Position, fill.Size = UDim2.fromScale(a, 0.5), UDim2.new(math.max(b - a, 0), 0, 0, s(2))
				lowText.Text, highText.Text = show(row.low.key), show(row.high.key)
				fill.BackgroundColor3, handles[1].head.TextColor3, handles[2].head.TextColor3 = accent(), accent(), accent()
			end
			local sliding
			local function setFrom(x)
				local at = math.clamp((x - track.AbsolutePosition.X - s(8)) / math.max(track.AbsoluteSize.X - s(16), 1), 0, 1)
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
			own(inputService.InputChanged:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
					setFrom(input.Position.X)
				end
			end))
			own(inputService.InputEnded:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = nil
					pcall(UI.refreshAll)
				end
			end))
			table.insert(refreshers, paint)
		end
		--- A color: the hue on a rainbow line, and under it (opened by the small arrow) saturation, vibrance
		-- and opacity. The square at the right shows the result.
		local function optionColor(parent, row, order, refreshers)
			local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order }, parent)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			local paints = {}
			local function current()
				return Color3.fromHSV(math.clamp(tonumber(Config[row.hue.key]) or 0, 0, 1), math.clamp(tonumber(row.sat and Config[row.sat.key]) or 1, 0, 1), math.clamp(tonumber(row.val and Config[row.val.key]) or 1, 0, 1))
			end
			local function line(holder, text, key, default, colors, order2, nested)
				local part = optionRow(holder, 50, order2)
				if nested then
					part.BackgroundTransparency, part.BackgroundColor3 = 0, C.nested
				end
				local name = label({ Position = UDim2.fromOffset(s(10), s(2)), Size = UDim2.fromOffset(s(120), s(30)), Text = text, TextSize = s(11), TextColor3 = C.soft, TextTruncate = Enum.TextTruncate.AtEnd }, part)
				local bar = label({ Position = UDim2.fromOffset(s(10), s(29)), Size = UDim2.fromOffset(s(200), s(18)), Text = "" }, part, "TextButton")
				local strip = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, s(2)), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, bar)
				local gradient = make("UIGradient", {}, strip)
				local gap = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(24), s(4)), BorderSizePixel = 0, BackgroundColor3 = nested and C.nested or C.options }, bar)
				local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(14), s(14)), BorderSizePixel = 0, BackgroundColor3 = C.text }, gap)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
				table.insert(paints, function()
					local value = math.clamp(tonumber(Config[key]) or default, 0, 1)
					gap.Position = UDim2.fromScale((8 + value * 184) / 200, 0.5)
					gradient.Color = colors()
					if not nested then
						knob.BackgroundColor3 = current()
					end
				end)
				local sliding = false
				local function setFrom(x)
					Config[key] = math.floor(math.clamp((x - bar.AbsolutePosition.X - s(8)) / math.max(bar.AbsoluteSize.X - s(16), 1), 0, 1) * 100 + 0.5) / 100
					fire(paints)
				end
				bar.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						sliding = true
						setFrom(input.Position.X)
					end
				end)
				own(inputService.InputChanged:Connect(function(input)
					if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
						setFrom(input.Position.X)
					end
				end))
				own(inputService.InputEnded:Connect(function(input)
					if sliding and input.UserInputType == Enum.UserInputType.MouseButton1 then
						sliding = false
						pcall(UI.refreshAll)
					end
				end))
				return part, name
			end
			local top, name = line(frame, row.label, row.hue.key, 0, function()
				local stops = {}
				for index = 0, 6 do
					table.insert(stops, ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(math.min(index / 6, 0.999), 0.9, 0.9)))
				end
				return ColorSequence.new(stops)
			end, 0, false)
			local swatch = make("Frame", { Position = UDim2.fromOffset(s(198), s(10)), Size = UDim2.fromOffset(s(12), s(12)), BorderSizePixel = 0 }, top)
			make("UICorner", { CornerRadius = UDim.new(0, s(3)) }, swatch)
			local more = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 1 }, frame)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, more)
			local expand = label({ Position = UDim2.fromOffset(s(14) + math.min(name.TextBounds.X, s(110)), s(9)), Size = UDim2.fromOffset(s(17), s(13)), Text = "v" }, top, "TextButton")
			arrowHead(expand, P.Muted, "downexpandslider")
			name:GetPropertyChangedSignal("TextBounds"):Connect(function()
				expand.Position = UDim2.fromOffset(s(14) + math.min(name.TextBounds.X, s(110)), s(9))
			end)
			if row.sat then
				line(more, "Saturation", row.sat.key, 1, function()
					local hue = tonumber(Config[row.hue.key]) or 0
					return ColorSequence.new(Color3.fromHSV(hue, 0, 0.8), Color3.fromHSV(hue, 1, 0.9))
				end, 1, true)
			end
			if row.val then
				line(more, "Vibrance", row.val.key, 1, function()
					local hue = tonumber(Config[row.hue.key]) or 0
					return ColorSequence.new(Color3.fromHSV(hue, 0.9, 0.05), Color3.fromHSV(hue, 0.9, 1))
				end, 2, true)
			end
			if row.alpha then
				line(more, "Opacity", row.alpha.key, 1, function()
					return ColorSequence.new(C.nested, current())
				end, 3, true)
			end
			expand.MouseButton1Click:Connect(function()
				more.Visible = not more.Visible
				expand.Text = more.Visible and "^" or "v"
				fire(paints)
			end)
			table.insert(refreshers, function()
				swatch.BackgroundColor3 = current()
				fire(paints)
			end)
		end
		--- Puts the rows of a module in the shape the options list draws: target switches become one box,
		-- "X from" + "X to" become one range, the four lines of a color become one color.
		local TARGET_LABELS = { Players = true, NPCs = true, ["Ignore invisible"] = true, ["Ignore behind walls"] = true, Priority = true }
		local function shapeRows(rows, module)
			local out, index = {}, 1
			local lists = module and LIST_ROWS[module]
			while index <= #rows do
				local row, nextRow = rows[index], rows[index + 1]
				if row.kind == "toggle" and row.label == "Players" and nextRow and nextRow.label == "NPCs" then
					local group = { kind = "targets", rows = {} }
					while rows[index] and TARGET_LABELS[rows[index].label] do
						table.insert(group.rows, rows[index])
						index += 1
					end
					table.insert(out, group)
				elseif row.kind == "slider" and type(row.key) == "string" and row.key:sub(-3) == "Hue" then
					local stem = row.key:sub(1, -4)
					local group = { kind = "color", label = row.label, hue = row }
					index += 1
					while rows[index] and rows[index].kind == "slider" and type(rows[index].key) == "string" and (rows[index].key == stem .. "Sat" or rows[index].key == stem .. "Val" or rows[index].key == stem .. "Alpha") do
						local part = rows[index].key:sub(#stem + 1)
						group[part == "Sat" and "sat" or (part == "Val" and "val" or "alpha")] = rows[index]
						index += 1
					end
					table.insert(out, group)
				elseif row.kind == "slider" and nextRow and nextRow.kind == "slider" and row.label:sub(-5) == " from" and nextRow.label == row.label:sub(1, -6) .. " to" then
					table.insert(out, { kind = "range", label = row.label:sub(1, -6), low = row, high = nextRow })
					index += 2
				elseif module == "AutoHotbar" and row.kind == "text" and row.label == "Hotbars" then
					table.insert(out, setmetatable({ kind = "hotbars" }, { __index = row }))
					index += 1
				elseif row.kind == "button" and row.bindKey then
					table.insert(out, setmetatable({ kind = "bind" }, { __index = row }))
					index += 1
				elseif lists and row.kind == "text" and row.label and lists[row.label:lower()] then
					table.insert(out, setmetatable({ kind = "list" }, { __index = row }))
					index += 1
				else
					table.insert(out, row)
					index += 1
				end
			end
			return out
		end
		local BUILDERS = { toggle = optionToggle, slider = optionSlider, dropdown = optionDropdown, text = optionText, button = optionButton, targets = optionTargets, range = optionRange, color = optionColor, list = optionList, bind = optionBind, hotbars = optionHotbars }
		-- ── the columns ──
		local rows, columns = {}, {}
		local alertToggle
		local PILLS = { HitregAdjuster = "UPDATED", Killaura = "UPDATED", PhasePlace = "NEW" }
		local favorites, binds, binding = {}, {}, nil
		pcall(function()
			favorites = httpService:JSONDecode(Config.V4Favorites ~= "" and Config.V4Favorites or "{}")
			binds = httpService:JSONDecode(Config.V4Binds ~= "" and Config.V4Binds or "{}")
		end)
		local bindNotice
		local function paintRow(entry)
			if not entry.row then
				return
			end
			local on = Config[entry.key] == true
			if entry.shown ~= on then
				-- the fill fades in and out like the reference (0.16 s, even speed)
				if entry.shown ~= nil and screen.Enabled then
					tweenService:Create(entry.row, TWEEN, { BackgroundColor3 = on and accent() or P.Main }):Play()
				else
					entry.row.BackgroundColor3 = on and accent() or P.Main
				end
				entry.shown, entry.changed = on, os.clock()
			elseif on and os.clock() - (entry.changed or 0) > 0.2 then
				entry.row.BackgroundColor3 = accent()
			end
			entry.label.TextColor3 = on and P.OnAccent or ((entry.hover or (entry.holder and entry.holder.Visible)) and P.Text or P.Dim)
			entry.divider.Visible = on
			for _, dot in ipairs(entry.dotMarks) do
				dot.ImageColor3 = on and P.OnAccent or P.Icon
			end
			local open = entry.hover or (entry.holder ~= nil and entry.holder.Visible)
			local capturing = binding == entry
			local bindShown = (open or binds[entry.name] ~= nil or capturing or entry.notice ~= nil) and Config.V4BindIcons ~= false
			entry.bind.Visible = bindShown
			entry.bindPrompt.Visible = capturing or entry.notice ~= nil
			entry.bindPrompt.Text = capturing and "PRESS A KEY TO BIND" or (entry.notice or "")
			entry.bind.BackgroundColor3 = Color3.new(1, 1, 1)
			entry.bind.BackgroundTransparency = on and 0.85 or 0.92
			-- one face at a time: the cross while a key is awaited, the pencil under the pointer, the key, or the chip
			local ink = on and P.OnAccent or P.Dim
			local face = capturing and "cross" or (entry.bindHover and "pencil" or (binds[entry.name] and "key" or "chip"))
			entry.bindCross.Visible, entry.bindCross.TextColor3 = face == "cross", ink
			entry.bindPencil.Visible, entry.bindPencil.ImageColor3 = face == "pencil", ink
			entry.bindText.Visible = face == "key"
			entry.bindText.Text = binds[entry.name] and tostring(binds[entry.name]):upper():sub(1, 4) or ""
			entry.bindText.TextColor3 = ink
			entry.bindMark.Visible = face == "chip"
			if entry.bindMark:IsA("ImageLabel") then
				entry.bindMark.ImageColor3 = ink
			else
				entry.bindMark.BackgroundColor3 = ink
			end
			entry.extras.Position = UDim2.new(0, bindShown and s(158) or s(187), 0.5, 0)
			entry.star.Visible = open or favorites[entry.name] == true
			-- yellow once picked; otherwise grey, and brighter under the pointer
			local starColor = favorites[entry.name] and Color3.fromRGB(255, 200, 40) or (entry.starHover and (on and P.OnAccent or P.ArrowHover) or (on and P.OnAccent or P.Star))
			local starFade = (on and not favorites[entry.name] and not entry.starHover) and 0.45 or 0
			entry.star.TextColor3, entry.star.TextTransparency = starColor, starFade
			entry.starIcon.ImageColor3, entry.starIcon.ImageTransparency = starColor, starFade
			if entry.pill then
				entry.pill.BackgroundColor3 = on and Color3.new(1, 1, 1) or accent()
				entry.pill.BackgroundTransparency = on and 0.85 or 0
			end
		end
		--- A short line over the left of a row ("BOUND TO S", "BIND REMOVED"), gone after a second.
		function bindNotice(entry, text)
			entry.notice = text
			paintRow(entry)
			local stamp = os.clock()
			entry.noticeAt = stamp
			task.delay(1.2, function()
				if entry.noticeAt == stamp then
					entry.notice = nil
					paintRow(entry)
				end
			end)
		end
		-- ── Option rows that only show while another option allows it (a slider under its toggle, a row that
		-- belongs to one mode). The conditions are in the table below, by module and option name; v(name) is the
		-- value of another option of the same module. A row with no condition, or whose condition names an option
		-- this menu does not have, is always shown. ──
		local SHOWN_WHEN = {
			--@VIS_BEGIN@
			["Abaddon"] = { ["background color"] = function(v) return v("delay") end },
			["AimAssist"] = { ["aim direction color"] = function(v) return v("show aim direction") end, ["projectile range"] = function(v) return v("projectiles") end },
			["AutoClicker"] = { ["blacklist"] = function(v) return v("shop clicker") end, ["buy cps"] = function(v) return v("shop clicker") end, ["delay"] = function(v) return v("shop clicker") end, ["place cps"] = function(v) return v("place blocks") end, ["swing cps"] = function(v) return v("swing sword") end, ["touch place"] = function(v) return v("place blocks") end, ["wool only"] = function(v) return v("place blocks") end },
			["AutoConsume"] = { ["animation"] = function(v) return v("mushrooms") end, ["delay"] = function(v) return v("mushrooms") end, ["dizzy"] = function(v) return v("mushrooms") end, ["heal"] = function(v) return v("mushrooms") end, ["range"] = function(v) return v("mushrooms") end, ["shield"] = function(v) return v("mushrooms") end, ["speed"] = function(v) return v("mushrooms") end },
			["AutoFish"] = { ["cast delay"] = function(v) return v("auto cast") end, ["clicks"] = function(v) return v("auto minigame") and v("minigame mode")=='Legit' end, ["complete delay"] = function(v) return v("auto minigame") and v("minigame mode")=='Instant' end, ["minigame mode"] = function(v) return v("auto minigame") end, ["reaction"] = function(v) return v("auto minigame") and v("minigame mode")=='Legit' end },
			["AutoMatchDodge"] = { ["load timeout"] = function(v) return (v("mode")=='Auto') end, ["player check"] = function(v) return (v("mode")=='Auto') end, ["players whitelist"] = function(v) return v("mode")=='Auto'and v("player check") end, ["rank check"] = function(v) return (v("mode")=='Auto') end, ["skill check"] = function(v) return (v("mode")=='Auto') end },
			["AutoPearl"] = { ["switch back delay"] = function(v) return v("switch back") end, ["wait for landing"] = function(v) return v("switch back") end },
			["AutoPearlAggro"] = { ["switch back delay"] = function(v) return v("switch back") end, ["wait for landing"] = function(v) return v("switch back") end },
			["AutoTool"] = { ["switch back"] = function(v) return v("mode")=='Look' end },
			["BedAssist"] = { ["aim direction color"] = function(v) return v("show aim direction") and v("mode")=='Silent' end, ["aim speed"] = function(v) return v("mode")~='Silent' end, ["show aim direction"] = function(v) return v("mode")=='Silent' end, ["view angle"] = function(v) return v("mode")~='Silent' end },
			["BedESP"] = { ["box thickness"] = function(v) return (v("bounding box")) end, ["color"] = function(v) return not (v("team color")) end, ["distance color"] = function(v) return v("distance") end, ["health bar width"] = function(v) return v("health bar") end, ["health scale"] = function(v) return v("health text") end, ["max distance"] = function(v) return v("distance check") end, ["name scale"] = function(v) return (v("name")) end },
			["BedPlates"] = { ["counter text color"] = function(v) return v("layer counter") end },
			["BedProtector"] = { ["layers"] = function(v) return v("mode")=='Build'and not v("auto layer") end },
			["Block-In"] = { ["auto patch"] = function(v) return v("mode")=='On bind' end, ["center"] = function(v) return v("placement mode")=='Blatant' end },
			["Chams"] = { ["model distance"] = function(v) return v("style")=='Model'or v("style")=='X-Ray' end, ["model players"] = function(v) return v("style")=='Model' end, ["model transparency"] = function(v) return v("style")=='Model' end, ["visible fill color"] = function(v) return v("visible color") end },
			["Clock"] = { ["background color"] = function(v) return v("render background") end, ["show date"] = function(v) return (v("clock type")=='Digital') end },
			["Clutch"] = { ["blocks"] = function(v) return v("on more than x blocks") end, ["max blocks"] = function(v) return v("limit blocks") end, ["reset angle"] = function(v) return (not v("silent aim")) end, ["reset angle delay"] = function(v) return (not v("silent aim")) and v("reset angle") end, ["return delay"] = function(v) return v("return to last slot") end, ["speed"] = function(v) return (not v("silent aim")) end },
			["Compass"] = { ["background color"] = function(v) return v("render background") end },
			["Coords"] = { ["background color"] = function(v) return v("render background") end },
			["CrossHair"] = { ["dot"] = function(v) return v("mode")=='Custom' end, ["gap"] = function(v) return v("mode")=='Custom' end, ["image"] = function(v) return v("mode") =='Image' end, ["image id"] = function(v) return v("mode")=='Image'and v("image")=='Image ID' end, ["length"] = function(v) return v("mode")=='Custom' end, ["mouse"] = function(v) return v("mode")=='Custom' end, ["outline"] = function(v) return v("mode")=='Custom' end, ["outline color"] = function(v) return v("outline") and v("mode")== 'Custom' end, ["rotation"] = function(v) return v("mode")=='Custom' end, ["t style"] = function(v) return v("mode")=='Custom' end },
			["CrosshairPlace"] = { ["place cps"] = function(v) return v("hold to place") end },
			["Davey"] = { ["auto switch"] = function(v) return v("place cannon") end },
			["ESP"] = { ["bounding box"] = function(v) return (not (v("style")=='Legacy') or v("mode")=='2D') end, ["box color"] = function(v) return (v("style")=='Legacy') or (v("bounding box")) end, ["box name"] = function(v) return (v("style")=='Legacy') and (not (v("style")=='Legacy') or v("mode")=='2D') end, ["box style"] = function(v) return not (v("style")=='Legacy') and (v("bounding box")) end, ["box thickness"] = function(v) return (not (v("style")=='Legacy') or v("mode")=='2D') and (v("bounding box")) end, ["device"] = function(v) return (v("name")) end, ["distance color"] = function(v) return v("distance") end, ["distance scale"] = function(v) return v("distance") end, ["drawing"] = function(v) return (v("style")=='Legacy') end, ["equipment"] = function(v) return (v("style")=='Legacy') end, ["filled"] = function(v) return (v("style")=='Legacy') and (not (v("style")=='Legacy') or v("mode")=='2D') end, ["font"] = function(v) return (v("style")=='Legacy') end, ["health bar"] = function(v) return (not (v("style")=='Legacy') or v("mode")=='2D') end, ["health bar width"] = function(v) return (not (v("style")=='Legacy') or v("mode")=='2D') and v("health bar") end, ["health scale"] = function(v) return v("health text") end, ["held item"] = function(v) return not (v("style")=='Legacy') end, ["icon scale"] = function(v) return ((v("style")=='Legacy')) end, ["inline tag"] = function(v) return not (v("style")=='Legacy') and (v("name")) end, ["inventory"] = function(v) return (v("style")=='Legacy') end, ["inventory items"] = function(v) return (v("style")=='Legacy') and v("inventory") end, ["max distance"] = function(v) return v("distance check") end, ["mode"] = function(v) return (v("style")=='Legacy') end, ["name color"] = function(v) return (v("name")) end, ["name scale"] = function(v) return (v("name")) end, ["show background"] = function(v) return (v("style")=='Legacy') and (not (v("style")=='Legacy') or v("mode")=='2D') and (v("box name")) end, ["transparency"] = function(v) return (v("style")=='Legacy') end, ["use displayname"] = function(v) return (v("name")) or((v("style")=='Legacy') and (not (v("style")=='Legacy') or v("mode")=='2D') and (v("box name"))) end },
			["FastBreak"] = { ["blocks"] = function(v) return v("use blacklist") end },
			["ItemESP"] = { ["amount scale"] = function(v) return (v("amount")) end, ["background transparency"] = function(v) return v("text background") end, ["box color"] = function(v) return (v("boxes")) end, ["box style"] = function(v) return (v("boxes")) end, ["box thickness"] = function(v) return (v("boxes")) end, ["distance color"] = function(v) return (v("distance")) end, ["icon scale"] = function(v) return v("icons") end, ["name scale"] = function(v) return (v("name")) end, ["text color"] = function(v) return (v("name")) end, ["trap list"] = function(v) return (v("traps")) end, ["your traps"] = function(v) return (v("traps")) end },
			["KitESP"] = { ["box color"] = function(v) return (v("boxes")) end, ["box style"] = function(v) return (v("boxes")) end, ["box thickness"] = function(v) return (v("boxes")) end, ["distance color"] = function(v) return (v("distance")) end, ["distance scale"] = function(v) return (v("distance")) end },
			["KitExtender"] = { ["summon range"] = function(v) return v("kaida summon range") end },
			["Nuker"] = { ["custom healthbar"] = function(v) return v("healthbar & effects") end, ["sort by"] = function(v) return not v("closest to crosshair") end, ["view angle"] = function(v) return v("legit mode") end },
			["PotionStatus"] = { ["background color"] = function(v) return v("render background") end },
			["ProjectileAimbot"] = { ["fov color"] = function(v) return v("show fov") end, ["fov filled"] = function(v) return v("show fov") end, ["fov thickness"] = function(v) return v("show fov") end },
			["Reach"] = { ["air reach hit chance"] = function(v) return v("sword reach") end, ["attack range"] = function(v) return v("sword reach") end, ["break range"] = function(v) return v("break reach") end, ["place range"] = function(v) return v("placement reach") end },
			["Scaffold"] = { ["outline color"] = function(v) return v("visual") end, ["tower mode"] = function(v) return v("tower") end },
			["SilentAim"] = { ["fov color"] = function(v) return v("show fov") end, ["fov filled"] = function(v) return v("show fov") end, ["fov thickness"] = function(v) return v("show fov") end },
			["SilentAura"] = { ["show aim direction"] = function(v) return v("silent aim") end },
			["Speed"] = { ["always jump"] = function(v) return v("autojump") end, ["extra speed"] = function(v) return v("damage boost") and not v("auto calculate") end, ["wall check"] = function(v) return v("mode")=='Blatant' end },
			["Spider"] = { ["climb state"] = function(v) return (v("mode")~='Part') end },
			["StaffDetector"] = { ["compact"] = function(v) return v("player viewer") end, ["profile"] = function(v) return v("mode")=='Profile' end },
			["StorageESP"] = { ["background color"] = function(v) return v("background") end },
			["StunDisabler"] = { ["chance"] = function(v) return v("anti lasso") end, ["dizzy"] = function(v) return v("anti effect") end, ["landmines"] = function(v) return v("trap disabler") end, ["only when targeting"] = function(v) return v("anti lasso") end, ["teleport blocks"] = function(v) return v("trap disabler") end, ["vignettes"] = function(v) return v("anti effect") end, ["void portals"] = function(v) return v("trap disabler") end, ["werewolf fear"] = function(v) return v("anti effect") end },
			["TexturePacks"] = { ["hotbar scale"] = function(v) return v("hotbar") end, ["texture pack"] = function(v) return v("sword packs") end },
			["TriggerBot"] = { ["animation speed"] = function(v) return v("show target") end, ["box animation"] = function(v) return v("show target") end, ["continue time"] = function(v) return v("continue after kill") end, ["target color"] = function(v) return v("show target") end },
			["Velocity"] = { ["afk time"] = function(v) return v("afk check") end },
			["ViewModel"] = { ["fill color"] = function(v) return v("visuals") end, ["outline color"] = function(v) return v("visuals") end },
			--@VIS_END@
		}
		local watched = {}
		local function watchRow(entry, row, frame)
			local rules = SHOWN_WHEN[entry.name]
			local rule = rules and row.label and rules[row.label:lower()]
			if not rule or not frame then
				return
			end
			local function value(name)
				for _, other in ipairs(entry.rows) do
					local text = other.label and other.label:lower()
					if other.key and (text == name or text == name .. " from") then
						return Config[other.key]
					end
				end
				error("no such option")
			end
			table.insert(watched, { frame = frame, holder = frame.Parent, check = function()
				local ok, shown = pcall(rule, value)
				return (not ok) or (shown and true or false)
			end })
			local ok, shown = pcall(rule, value)
			frame.Visible = (not ok) or (shown and true or false)
		end
		--- Builds one option row and hands back the frame the builder made for it.
		local function buildWatched(entry, holder, row, index, refreshers)
			local before = {}
			for _, child in ipairs(holder:GetChildren()) do
				before[child] = true
			end
			BUILDERS[row.kind](holder, row, index, refreshers)
			for _, child in ipairs(holder:GetChildren()) do
				if not before[child] and child:IsA("GuiObject") then
					watchRow(entry, row, child)
					return
				end
			end
		end
		task.spawn(function()
			while token == v4Token and screen.Parent do
				task.wait(0.15)
				if screen.Enabled then
					for _, item in ipairs(watched) do
						if item.frame.Parent and item.holder.Visible then
							local shown = item.check()
							if item.frame.Visible ~= shown then
								item.frame.Visible = shown
							end
						end
					end
				end
			end
		end)
		local function openOptions(entry)
			if not entry.holder then
				entry.refreshers = {}
				entry.holder = make("Frame", { Name = entry.name .. " options", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.options, BorderSizePixel = 0, LayoutOrder = entry.position * 2 + 1, Visible = false }, columns[entry.category].body)
				make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, entry.holder)
				local count = 0
				for index, row in ipairs(shapeRows(entry.rows, entry.name)) do
					local build = BUILDERS[row.kind]
					if build then
						buildWatched(entry, entry.holder, row, index, entry.refreshers)
						count += 1
					end
				end
				if count == 0 then
					label({ Size = UDim2.new(1, 0, 0, s(30)), Text = "   No options", TextSize = s(11), TextColor3 = P.Muted }, entry.holder)
				end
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
		local tipFrame = make("Frame", { Name = "Tip", AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = P.Panel, BorderSizePixel = 0, Visible = false, ZIndex = 50 }, screen)
		make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, tipFrame)
		make("UIStroke", { Color = P.Stroke, Thickness = 1, Transparency = 0.8 }, tipFrame)
		make("UIPadding", { PaddingLeft = UDim.new(0, s(8)), PaddingRight = UDim.new(0, s(8)), PaddingTop = UDim.new(0, s(4)), PaddingBottom = UDim.new(0, s(5)) }, tipFrame)
		local tipText = label({ AutomaticSize = Enum.AutomaticSize.XY, Text = "", TextSize = s(12), TextColor3 = P.Dim, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 51 }, tipFrame)
		local tipOwner
		local function tipFor(entry)
			if TIPS[entry.name] then
				return TIPS[entry.name]
			end
			if entry.category == "Kits" then
				local kit = entry.name:gsub("^Auto", ""):gsub("(%l)(%u)", "%1 %2")
				return "Uses the " .. kit .. " kit's abilities for you,\nonly while you have that kit."
			end
			return nil
		end
		--- Breaks a description into lines of about 30 letters, as the reference shows them.
		local function wrapTip(text)
			if text:find("\n") then
				return text
			end
			local lines, line = {}, ""
			for word in text:gmatch("%S+") do
				if #line + #word + 1 > 30 and line ~= "" then
					table.insert(lines, line)
					line = word
				else
					line = line == "" and word or (line .. " " .. word)
				end
			end
			table.insert(lines, line)
			return table.concat(lines, "\n")
		end
		function showTip(owner, text)
			if Config.V4Tips == false or not text or dragging then
				return
			end
			tipOwner = owner
			tipText.Text = wrapTip(text)
			tipFrame.Visible = true
		end
		function hideTip(owner)
			if tipOwner == owner then
				tipOwner = nil
				tipFrame.Visible = false
			end
		end
		--- A row can leave the screen without the pointer leaving it (its window is hidden, another view opens):
		-- the tip goes as soon as its row is no longer shown under the pointer.
		local function tipStillOver()
			if typeof(tipOwner) ~= "Instance" then
				return true
			end
			local walk = tipOwner
			while walk and walk ~= screen do
				if walk:IsA("GuiObject") and not walk.Visible then
					return false
				end
				walk = walk.Parent
			end
			if walk ~= screen or not screen.Enabled then
				return false
			end
			local mouse = inputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
			local at, size = tipOwner.AbsolutePosition, tipOwner.AbsoluteSize
			return mouse.X >= at.X and mouse.X <= at.X + size.X and mouse.Y >= at.Y and mouse.Y <= at.Y + size.Y
		end
		task.spawn(function()
			while token == v4Token and screen.Parent do
				task.wait(0.15)
				if tipFrame.Visible and not tipStillOver() then
					tipOwner = nil
					tipFrame.Visible = false
				end
			end
		end)
		own(inputService.InputChanged:Connect(function(input)
			if tipFrame.Visible and input.UserInputType == Enum.UserInputType.MouseMovement then
				local inset = game:GetService("GuiService"):GetGuiInset()
				tipFrame.Position = UDim2.fromOffset(input.Position.X + s(13), input.Position.Y + inset.Y + s(12))
			end
		end))
		local NAMES = { ["World (match)"] = "World" }
		local TOP, FIRST, PITCH = 60, 236, 224
		local LEGIT = { Legit = true }
		do
			local slot = 0
			for _, category in ipairs(order) do
				local hidden = false
				local x, y = FIRST + slot * PITCH, TOP
				if LEGIT[category] then
					x, y, hidden = FIRST + PITCH, TOP + 420, true
				else
					slot += 1
				end
				local frame, body = window(category, x, y, NAMES[category] or category, { hidden = hidden })
				columns[category] = { frame = frame, body = body }
				for position, entry in ipairs(byCategory[category]) do
					entry.position, entry.shown = position, nil
					local row = label({ Name = entry.name, Size = UDim2.new(1, 0, 0, ROW), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Main, LayoutOrder = position * 2 }, body, "TextButton")
					entry.row = row
					entry.label = label({ Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(1, -PAD - s(27), 1, 0), Text = entry.name, TextColor3 = P.Dim, TextTruncate = Enum.TextTruncate.AtEnd }, row)
					entry.divider = make("Frame", { Name = "Divider", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = P.Lift, BackgroundTransparency = 0.52, BorderSizePixel = 0, Visible = false }, row)
					entry.dots = label({ Name = "Dots", Position = UDim2.fromOffset(s(195), 0), Size = UDim2.fromOffset(s(25), ROW), Text = "" }, row, "TextButton")
					entry.dotMarks = {}
					local mark = art(entry.dots, "settingdots", { Position = UDim2.new(0, s(6), 0.5, 0), ImageColor3 = P.Icon })
					if mark then
						table.insert(entry.dotMarks, mark)
					end
					-- right side, from the dots leftward: bind button, then the pill and the star
					entry.bind = label({ Name = "Bind", Position = UDim2.fromOffset(s(164), s(10)), Size = UDim2.fromOffset(s(20), s(20)), Text = "", BackgroundTransparency = 0.92, BackgroundColor3 = Color3.new(1, 1, 1), Visible = false }, row, "TextButton")
					make("UICorner", { CornerRadius = UDim.new(0, s(4)) }, entry.bind)
					entry.bindText = label({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = s(12), TextXAlignment = Enum.TextXAlignment.Center }, entry.bind)
					do
						local image = UI.logo("ui_bind") or UI.logo("icon_Bind")
						if image then
							entry.bindMark = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(10), s(10)), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, entry.bind)
						else
							entry.bindMark = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(8), s(8)), BorderSizePixel = 0 }, entry.bind)
							make("UICorner", { CornerRadius = UDim.new(0, s(2)) }, entry.bindMark)
						end
					end
					do
						local image = UI.logo("ui_edit") or UI.logo("icon_Pencil")
						entry.bindPencil = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(12), s(12)), BackgroundTransparency = 1, Image = image or "", ScaleType = Enum.ScaleType.Fit, Visible = false }, entry.bind)
						entry.bindCross = label({ Size = UDim2.fromScale(1, 1), Text = "\u{00D7}", TextSize = s(17), TextXAlignment = Enum.TextXAlignment.Center, Visible = false }, entry.bind)
						artFollow(entry.bindCross, "close", { Size = UDim2.fromOffset(s(14), s(14)) })
					end
					entry.bind.MouseEnter:Connect(function()
						entry.bindHover = true
						paintRow(entry)
					end)
					entry.bind.MouseLeave:Connect(function()
						entry.bindHover = false
						paintRow(entry)
					end)
					entry.bindPrompt = label({ Name = "BindPrompt", Size = UDim2.fromOffset(s(127), ROW), Text = "PRESS A KEY TO BIND", TextSize = s(11), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, BackgroundColor3 = P.Panel, Visible = false, ZIndex = 3 }, row)
					do
						local slab = art(entry.bindPrompt, "bindbkg", { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(12, 12, 143, 28), ZIndex = 3 })
						if slab then
							-- the words go on a label of their own above the slab (a child always draws over its parent's text)
							local words = label({ Size = UDim2.fromScale(1, 1), Text = entry.bindPrompt.Text, TextSize = s(11), TextColor3 = entry.bindPrompt.TextColor3, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, entry.bindPrompt)
							entry.bindPrompt.BackgroundTransparency, entry.bindPrompt.TextTransparency = 1, 1
							entry.bindPrompt:GetPropertyChangedSignal("Text"):Connect(function()
								words.Text = entry.bindPrompt.Text
							end)
						end
					end
					entry.extras = make("Frame", { Name = "Indicators", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, s(187), 0.5, 0), Size = UDim2.fromOffset(0, s(21)), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1 }, row)
					make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, s(5)) }, entry.extras)
					entry.star = label({ Name = "Favorite", Size = UDim2.fromOffset(s(21), s(21)), Text = "", LayoutOrder = 1, Visible = false }, entry.extras, "TextButton")
					do
						local image = UI.logo("icon_StarB")
						entry.starIcon = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(20), s(20)), BackgroundTransparency = 1, Image = image or "", ScaleType = Enum.ScaleType.Fit }, entry.star)
						if not image then
							entry.star.Text, entry.star.TextSize, entry.star.TextXAlignment, entry.star.FontFace = "\u{2605}", s(20), Enum.TextXAlignment.Center, Font.fromEnum(Enum.Font.SourceSans)
						end
					end
					entry.pill = nil
					if PILLS[entry.name] then
						entry.pill = label({ Name = PILLS[entry.name], Size = UDim2.fromOffset(s(PILLS[entry.name] == "NEW" and 34 or 61), s(15)), Text = PILLS[entry.name], TextSize = s(11), TextColor3 = Color3.new(1, 1, 1), FontFace = SANS_BOLD, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, LayoutOrder = 2 }, entry.extras)
						make("UICorner", { CornerRadius = UDim.new(0, s(4)) }, entry.pill)
					end
					row.MouseButton1Click:Connect(function()
						if dragging then
							return
						end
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
					entry.star.MouseButton1Click:Connect(function()
						favorites[entry.name] = not favorites[entry.name] or nil
						Config.V4Favorites = httpService:JSONEncode(favorites)
						paintRow(entry)
					end)
					entry.bind.MouseButton1Click:Connect(function()
						if binding == entry then
							-- the cross: take the key away
							binding = nil
							binds[entry.name] = nil
							Config.V4Binds = httpService:JSONEncode(binds)
							bindNotice(entry, "BIND REMOVED")
							return
						end
						if binding then
							local last = binding
							binding = nil
							paintRow(last)
						end
						binding = entry
						entry.notice = nil
						paintRow(entry)
					end)
					entry.star.MouseEnter:Connect(function()
						entry.starHover = true
						paintRow(entry)
					end)
					entry.star.MouseLeave:Connect(function()
						entry.starHover = false
						paintRow(entry)
					end)
					row.MouseEnter:Connect(function()
						entry.hover = true
						paintRow(entry)
						showTip(row, tipFor(entry))
					end)
					row.MouseLeave:Connect(function()
						entry.hover = false
						paintRow(entry)
						hideTip(row)
					end)
					table.insert(rows, entry)
					paintRow(entry)
				end
			end
		end
		-- ── the main window ──
		local main, mainBody, mainHeader, mainCaption, mainFold = window("Main", 6, TOP, "", { sign = false, color = P.Panel, limit = 2000, foot = 5 })
		mainFold.Visible = false
		mainCaption.Position = UDim2.fromOffset(PAD, s(20))
		local logo
		do
			-- the hub's own logo in place of a name, where the executor can show its own files
			local image, wide, high = UI.logo("logo")
			if image then
				local tall = s(16)
				logo = make("ImageLabel", { Name = "Logo", Position = UDim2.fromOffset(PAD, s(11)), Size = UDim2.fromOffset(math.floor(tall * wide / high + 0.5), tall), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, mainHeader)
			end
		end
		local gear = label({ Name = "Gear", Position = UDim2.fromOffset(s(180), 0), Size = UDim2.fromOffset(s(40), s(40)), Text = "" }, mainHeader, "TextButton")
		-- the owner's two gear pictures: the darker one at rest, the lighter one under the pointer
		local gearDark, gearLight = UI.logo("icon_Gear"), UI.logo("icon_GearHover")
		if gearDark and gearLight then
			local picture = make("ImageLabel", { Name = "Glyph", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(s(22), s(19)), Size = UDim2.fromOffset(s(16), s(16)), BackgroundTransparency = 1, Image = gearDark, ScaleType = Enum.ScaleType.Fit }, gear)
			own(gear.MouseEnter:Connect(function()
				picture.Image = gearLight
			end))
			own(gear.MouseLeave:Connect(function()
				picture.Image = gearDark
			end))
		else
			local paintGear = glyph(gear, "Settings", s(15), s(19))
			paintGear(P.Icon)
			own(gear.MouseEnter:Connect(function()
				paintGear(P.ArrowHover)
			end))
			own(gear.MouseLeave:Connect(function()
				paintGear(P.Icon)
			end))
		end
		local categoryButtons, homeParts = {}, {}
		--- A category row in the main window is in the accent colour only while its window is open.
		local function paintCategories()
			for category, parts in pairs(categoryButtons) do
				local open = columns[category] and columns[category].frame.Visible
				parts.caption.TextColor3 = open and accent() or P.Text
				parts.glyph(open and accent() or P.Text)
			end
		end
		task.spawn(function()
			while token == v4Token and screen.Parent do
				task.wait(0.3)
				if screen.Enabled then
					paintCategories()
				end
			end
		end)
		local function showColumn(category, shown)
			local column = columns[category]
			if column then
				column.frame.Visible = shown
				remember(category, "hidden", not shown)
			end
			paintCategories()
		end
		for index, category in ipairs(order) do
			if not LEGIT[category] then
				local button = label({ Name = category, Size = UDim2.new(1, 0, 0, ROW), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Hover, LayoutOrder = index }, mainBody, "TextButton")
				local caption = label({ Position = UDim2.fromOffset(s(39), 0), Size = UDim2.new(1, -s(60), 1, 0), Text = NAMES[category] or category }, button)
				local arrow = label({ Position = UDim2.fromOffset(s(202), 0), Size = UDim2.fromOffset(s(12), ROW), Text = ">", TextXAlignment = Enum.TextXAlignment.Center }, button)
				local head = arrowHead(arrow, P.Icon)
				-- the arrow lights up with the row under the pointer
				button.MouseEnter:Connect(function()
					for _, part in ipairs(head or {}) do
						pcall(function()
							part.ImageColor3 = P.ArrowHover or P.Text
						end)
					end
				end)
				button.MouseLeave:Connect(function()
					for _, part in ipairs(head or {}) do
						pcall(function()
							part.ImageColor3 = P.Icon
						end)
					end
				end)
				categoryButtons[category] = { caption = caption, glyph = glyph(button, category, s(16)) }
				table.insert(homeParts, button)
				button.MouseButton1Click:Connect(function()
					showColumn(category, not columns[category].frame.Visible)
				end)
			end
		end
		local misc = label({ Size = UDim2.new(1, 0, 0, s(27)), Text = "MISC", TextSize = s(9), TextColor3 = P.Muted, LayoutOrder = 101 }, mainBody)
		make("UIPadding", { PaddingLeft = UDim.new(0, PAD) }, misc)
		local profileRow = label({ Name = "Profiles", Size = UDim2.new(1, 0, 0, ROW), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Hover, LayoutOrder = 102 }, mainBody, "TextButton")
		local profileCaption = label({ Position = UDim2.fromOffset(s(17), 0), Size = UDim2.new(0.5, 0, 1, 0), Text = "Profiles" }, profileRow)
		local profilePill = label({ Position = UDim2.fromOffset(s(131), s(8)), Size = UDim2.fromOffset(s(53), s(24)), Text = "", TextSize = s(12), TextColor3 = P.Faded, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, BackgroundColor3 = P.Badge, TextTruncate = Enum.TextTruncate.AtEnd }, profileRow)
		make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, profilePill)
		local profileArrow = label({ Position = UDim2.fromOffset(s(202), 0), Size = UDim2.fromOffset(s(12), ROW), Text = ">", TextXAlignment = Enum.TextXAlignment.Center }, profileRow)
		arrowHead(profileArrow, P.Icon)
		table.insert(homeParts, misc)
		table.insert(homeParts, profileRow)
		local strip = make("Frame", { Name = "Overlays", Size = UDim2.new(1, 0, 0, s(36)), BackgroundColor3 = P.Main, BorderSizePixel = 0, LayoutOrder = 300 }, mainBody)
		make("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = P.Hover, BorderSizePixel = 0 }, strip)
		local applyFilter
		local overlayButton = label({ Name = "OverlaysButton", Position = UDim2.fromOffset(s(186), s(7)), Size = UDim2.fromOffset(s(24), s(24)), Text = "" }, strip, "TextButton")
		local paintOverlay = glyph(overlayButton, "Overlays", s(5))
		local starButton = label({ Name = "Favorites", Position = UDim2.fromOffset(s(162), s(7)), Size = UDim2.fromOffset(s(24), s(24)), Text = "" }, strip, "TextButton")
		local paintStar = glyph(starButton, "StarB", s(4))
		-- ── Favorites window: the starred modules in one list. The star in the main window opens and closes it. ──
		do
			local frame, body = window("Favorites", FIRST + PITCH * 2, TOP + 420, "Favorites", {})
			frame.Visible = Config.V4FavWindow == true
			local made, key = {}, nil
			local empty = label({ Size = UDim2.new(1, 0, 0, ROW), Text = "No favorites yet", TextSize = s(12), TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 99999 }, body)
			local function rebuild()
				for _, item in ipairs(made) do
					item.row:Destroy()
					if item.holder then
						item.holder:Destroy()
					end
				end
				table.clear(made)
				for position, entry in ipairs(rows) do
					if favorites[entry.name] == true then
						local row = label({ Name = entry.name, Size = UDim2.new(1, 0, 0, ROW), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Main, LayoutOrder = position * 2 }, body, "TextButton")
						local text = label({ Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(1, -PAD - s(80), 1, 0), Text = entry.name, TextColor3 = P.Dim, TextTruncate = Enum.TextTruncate.AtEnd }, row)
						local where = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, 0), Size = UDim2.fromOffset(s(70), ROW), Text = NAMES[entry.category] or entry.category, TextSize = s(11), TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Right }, row)
						row.MouseButton1Click:Connect(function()
							if dragging then
								return
							end
							Config[entry.key] = not (Config[entry.key] == true)
							paintRow(entry)
							if alertToggle then
								alertToggle(entry)
							end
							pcall(UI.refreshAll)
						end)
						-- right click: the module's settings open under its row here, the same as in its own window
						local item = { row = row, text = text, where = where, entry = entry }
						row.MouseButton2Click:Connect(function()
							if not item.holder then
								item.refreshers = {}
								item.holder = make("Frame", { Name = entry.name .. " options", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.options, BorderSizePixel = 0, LayoutOrder = position * 2 + 1, Visible = false }, body)
								make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, item.holder)
								local count = 0
								for index, option in ipairs(shapeRows(entry.rows, entry.name)) do
									if BUILDERS[option.kind] then
										buildWatched(entry, item.holder, option, index, item.refreshers)
										count += 1
									end
								end
								if count == 0 then
									label({ Size = UDim2.new(1, 0, 0, s(30)), Text = "   No options", TextSize = s(11), TextColor3 = P.Muted }, item.holder)
								end
							end
							item.holder.Visible = not item.holder.Visible
							if item.holder.Visible then
								fire(item.refreshers)
							end
						end)
						table.insert(made, item)
					end
				end
				empty.Visible = #made == 0
			end
			task.spawn(function()
				while token == v4Token and screen.Parent do
					if frame.Visible and screen.Enabled then
						local now = tostring(Config.V4Favorites)
						if now ~= key then
							key = now
							rebuild()
						end
						for _, item in ipairs(made) do
							local on = Config[item.entry.key] == true
							item.row.BackgroundColor3 = on and accent() or P.Main
							item.text.TextColor3 = on and P.OnAccent or P.Dim
							item.where.TextColor3 = on and P.OnAccent or P.Muted
						end
					end
					task.wait(0.2)
				end
			end)
			starButton.MouseButton1Click:Connect(function()
				Config.V4FavWindow = not (Config.V4FavWindow == true)
				frame.Visible = Config.V4FavWindow == true
				key = nil
			end)
			table.insert(repaint, function()
				paintStar(Config.V4FavWindow == true and accent() or P.Star)
			end)
		end
		-- ── Overlays: Text GUI, Target Info and Keybinds. They sit on the screen whether the menu is open or not;
		-- the overlays button in the main window opens the window that switches them. ──
		do
			local frame, body = window("Overlays", FIRST + PITCH * 3, TOP + 420, "Overlays", {})
			frame.Visible = false
			local old = guiParent:FindFirstChild("BedWarsV4Hud")
			if old then
				old:Destroy()
			end
			local hud = Instance.new("ScreenGui")
			hud.Name, hud.ResetOnSpawn, hud.IgnoreGuiInset, hud.DisplayOrder = "BedWarsV4Hud", false, true, 55
			hud.Parent = guiParent
			local function panel(name, anchor, position, width)
				local box = make("Frame", { Name = name, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = P.Main, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false }, hud)
				make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, box)
				make("UIStroke", { Color = Color3.fromHex("555555"), Thickness = 1, Transparency = 0.8 }, box)
				return box
			end
			-- Text GUI: every module that is on, longest name first, top right
			local textGui = make("Frame", { Name = "TextGui", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -s(8), 0, s(70)), Size = UDim2.fromOffset(s(220), 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false }, hud)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }, textGui)
			local textLines, textKey = {}, nil
			-- Target Info: the nearest target, its health as a bar
			local target = panel("TargetInfo", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.62, 0), s(220))
			make("UIPadding", { PaddingLeft = UDim.new(0, s(10)), PaddingRight = UDim.new(0, s(10)), PaddingTop = UDim.new(0, s(8)), PaddingBottom = UDim.new(0, s(10)) }, target)
			local targetName = label({ Size = UDim2.new(1, 0, 0, s(18)), Text = "", TextSize = s(14), TextColor3 = P.Text, TextTruncate = Enum.TextTruncate.AtEnd }, target)
			local targetNote = label({ Position = UDim2.fromOffset(0, s(18)), Size = UDim2.new(1, 0, 0, s(14)), Text = "", TextSize = s(11), TextColor3 = P.Dim }, target)
			local track = make("Frame", { Position = UDim2.fromOffset(0, s(38)), Size = UDim2.new(1, 0, 0, s(6)), BackgroundColor3 = P.Off, BorderSizePixel = 0 }, target)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
			local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = accent(), BorderSizePixel = 0 }, track)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
			-- Keybinds: every bound module with its key
			local keys = panel("Keybinds", Vector2.new(0, 0), UDim2.new(0, s(8), 0.45, 0), s(170))
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, keys)
			label({ Size = UDim2.new(1, 0, 0, s(24)), Text = "   Keybinds", TextSize = s(13), TextColor3 = P.Text, LayoutOrder = 0 }, keys)
			local keyLines, keyKey = {}, nil
			local SWITCHES = { { "Text GUI", "V4TextGui", "textgui" }, { "Target Info", "V4TargetInfo", "targetinfo" }, { "Keybinds", "V4KeybindList", "legit_keybinds" } }
			local paints = {}
			for position, spec in ipairs(SWITCHES) do
				local row = label({ Name = spec[1], Size = UDim2.new(1, 0, 0, ROW), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Main, LayoutOrder = position }, body, "TextButton")
				local text = label({ Position = UDim2.fromOffset(s(33), 0), Size = UDim2.new(1, -s(70), 1, 0), Text = spec[1], TextColor3 = P.Dim }, row)
				art(row, spec[3], { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, s(12), 0.5, 0), ImageColor3 = P.Text })
				local pill = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, s(190), 0.5, 0), Size = UDim2.fromOffset(s(22), s(12)), BackgroundColor3 = P.Off, BorderSizePixel = 0 }, row)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
				local knob = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, s(2), 0.5, 0), Size = UDim2.fromOffset(s(8), s(8)), BackgroundColor3 = P.Main, BorderSizePixel = 0 }, pill)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
				local function paint()
					local on = Config[spec[2]] == true
					pill.BackgroundColor3 = on and accent() or P.Off
					knob.Position = UDim2.new(0, on and s(12) or s(2), 0.5, 0)
					text.TextColor3 = on and P.Text or P.Dim
				end
				row.MouseButton1Click:Connect(function()
					if dragging then
						return
					end
					Config[spec[2]] = not (Config[spec[2]] == true)
					paint()
				end)
				table.insert(paints, paint)
			end
			overlayButton.MouseButton1Click:Connect(function()
				frame.Visible = not frame.Visible
			end)
			-- Each overlay has a bar of its own above it while the menu is open: its sign and name, and a pin. The
			-- bar drags the overlay to a new place (kept). With the menu closed an overlay stays on the screen only
			-- when it is pinned, as in the reference.
			local pins, places = {}, {}
			pcall(function()
				pins = httpService:JSONDecode(Config.V4OverlayPins ~= "" and Config.V4OverlayPins or "{}")
				places = httpService:JSONDecode(Config.V4OverlayPlaces ~= "" and Config.V4OverlayPlaces or "{}")
			end)
			local overlays = {}
			local userInput = game:GetService("UserInputService")
			-- this layer ignores the top bar inset, and AbsolutePosition does not: add it back when placing by it
			local inset = game:GetService("GuiService"):GetGuiInset()
			for _, spec in ipairs({ { "Text GUI", "V4TextGui", "textgui", textGui }, { "Target Info", "V4TargetInfo", "targetinfo", target }, { "Keybinds", "V4KeybindList", "legit_keybinds", keys } }) do
				local name, panel = spec[1], spec[4]
				if type(places[name]) == "table" and tonumber(places[name][1]) and tonumber(places[name][2]) then
					panel.AnchorPoint, panel.Position = Vector2.new(0, 0), UDim2.fromOffset(places[name][1], places[name][2])
				end
				local bar = label({ Name = name .. " bar", Size = UDim2.fromOffset(s(220), s(41)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Main, Visible = false, ZIndex = 30 }, screen, "TextButton")
				bar.AutoButtonColor = false
				make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, bar)
				make("UIStroke", { Color = Color3.fromHex("555555"), Thickness = 1, Transparency = 0.8 }, bar)
				art(bar, spec[3], { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, s(12), 0.5, 0), ImageColor3 = P.Text, ZIndex = 31 })
				label({ Position = UDim2.fromOffset(s(36), 0), Size = UDim2.new(1, -s(80), 1, 0), Text = name, TextSize = s(13), TextColor3 = P.Text, ZIndex = 31 }, bar)
				local pin = label({ Name = "Pin", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -s(17), 0, s(9)), Size = UDim2.fromOffset(s(24), s(24)), Text = "", ZIndex = 31 }, bar, "TextButton")
				local pinArt = art(pin, "pin", { ZIndex = 31 })
				local record = { name = name, key = spec[2], panel = panel, bar = bar }
				local function paintPin()
					if pinArt then
						pinArt.ImageColor3 = pins[name] == true and P.Text or (record.pinHover and P.Dim or P.Muted)
					end
				end
				pin.MouseEnter:Connect(function()
					record.pinHover = true
					paintPin()
				end)
				pin.MouseLeave:Connect(function()
					record.pinHover = false
					paintPin()
				end)
				pin.MouseButton1Click:Connect(function()
					pins[name] = not (pins[name] == true) or nil
					Config.V4OverlayPins = httpService:JSONEncode(pins)
					paintPin()
				end)
				paintPin()
				bar.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						local at = panel.AbsolutePosition + inset
						panel.AnchorPoint, panel.Position = Vector2.new(0, 0), UDim2.fromOffset(at.X, at.Y)
						record.dragFrom, record.panelFrom = userInput:GetMouseLocation(), at
					end
				end)
				table.insert(overlays, record)
			end
			own(userInput.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					for _, record in ipairs(overlays) do
						if record.dragFrom then
							record.dragFrom = nil
							places[record.name] = { record.panel.Position.X.Offset, record.panel.Position.Y.Offset }
							Config.V4OverlayPlaces = httpService:JSONEncode(places)
						end
					end
				end
			end))
			own(game:GetService("RunService").RenderStepped:Connect(function()
				for _, record in ipairs(overlays) do
					if record.dragFrom then
						local moved = userInput:GetMouseLocation() - record.dragFrom
						record.panel.Position = UDim2.fromOffset(record.panelFrom.X + moved.X, record.panelFrom.Y + moved.Y)
					end
					if record.bar.Visible then
						local at, size, bar = record.panel.AbsolutePosition + inset, record.panel.AbsoluteSize, record.bar.AbsoluteSize
						-- right edges together, the bar above the overlay; kept on the screen, and under the overlay when there is no room above
						local x = math.clamp(at.X + size.X - bar.X, 0, math.max(hud.AbsoluteSize.X - bar.X, 0))
						local y = at.Y - bar.Y - s(3)
						if y < 0 then
							y = at.Y + size.Y + s(3)
						end
						record.bar.Position = UDim2.fromOffset(x, y)
					end
				end
			end))
			--- Whether an overlay is to be on the screen now, and its bar with it.
			local function overlayShown(index)
				local record = overlays[index]
				local on = Config[record.key] == true
				record.bar.Visible = on and screen.Enabled
				return on and (screen.Enabled or pins[record.name] == true)
			end
			task.spawn(function()
				local textService = game:GetService("TextService")
				while token == v4Token and screen.Parent do
					for _, paint in ipairs(paints) do
						paint()
					end
					textGui.Visible = overlayShown(1)
					if textGui.Visible then
						local names = {}
						for _, entry in ipairs(rows) do
							if Config[entry.key] == true then
								table.insert(names, entry.name)
							end
						end
						table.sort(names, function(a, b)
							if #a ~= #b then
								return #a > #b
							end
							return a < b
						end)
						local joined = table.concat(names, "|") .. tostring(accent())
						if joined ~= textKey then
							textKey = joined
							for _, line in ipairs(textLines) do
								line:Destroy()
							end
							table.clear(textLines)
							for position, name in ipairs(names) do
								local line = label({ Size = UDim2.fromOffset(0, s(17)), AutomaticSize = Enum.AutomaticSize.X, Text = name .. " ", TextSize = s(14), TextColor3 = accent(), TextXAlignment = Enum.TextXAlignment.Right, BackgroundTransparency = 0.55, BackgroundColor3 = Color3.new(0, 0, 0), LayoutOrder = position }, textGui)
								make("UIPadding", { PaddingLeft = UDim.new(0, s(5)), PaddingRight = UDim.new(0, s(3)) }, line)
								table.insert(textLines, line)
							end
						end
					end
					target.Visible = false
					if overlayShown(2) then
						local best
						pcall(function()
							for _, found in ipairs(BW.targets(30, true)) do
								if not best or found.distance < best.distance then
									best = found
								end
							end
						end)
						if best and best.life then
							local most = math.max(best.life.MaxHealth, 1)
							target.Visible = true
							targetName.Text = best.player and best.player.DisplayName or best.model.Name
							targetNote.Text = ("%d / %d health   %d studs"):format(best.life.Health, most, best.distance)
							fill.Size = UDim2.fromScale(math.clamp(best.life.Health / most, 0, 1), 1)
							fill.BackgroundColor3 = accent()
						end
					end
					keys.Visible = overlayShown(3)
					if keys.Visible then
						local list = {}
						for name, key in pairs(binds) do
							table.insert(list, name .. "\0" .. tostring(key))
						end
						table.sort(list)
						local joined = table.concat(list, "|")
						if joined ~= keyKey then
							keyKey = joined
							for _, line in ipairs(keyLines) do
								line:Destroy()
							end
							table.clear(keyLines)
							for position, item in ipairs(list) do
								local name, key = item:match("^(.-)%z(.*)$")
								local line = label({ Size = UDim2.new(1, 0, 0, s(20)), Text = "   " .. tostring(name), TextSize = s(12), TextColor3 = P.Dim, LayoutOrder = position }, keys)
								label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -s(10), 0, 0), Size = UDim2.fromOffset(s(60), s(20)), Text = tostring(key), TextSize = s(12), TextColor3 = P.Text, TextXAlignment = Enum.TextXAlignment.Right }, line)
								table.insert(keyLines, line)
							end
							if #list == 0 then
								table.insert(keyLines, label({ Size = UDim2.new(1, 0, 0, s(20)), Text = "   none bound", TextSize = s(12), TextColor3 = P.Muted, LayoutOrder = 1 }, keys))
							end
						end
					end
					task.wait(0.2)
				end
				hud:Destroy()
			end)
		end
		-- ── profiles: named copies of every setting ──
		local PROFILE_FOLDER = "BedWars/profiles"
		local function profilePath(name)
			return PROFILE_FOLDER .. "/" .. name:gsub("[^%w _%-]", "_") .. ".json"
		end
		local function snapshot()
			local copy = {}
			if BW.placeStatesFlush then
				BW.placeStatesFlush()
			end
			for key, value in pairs(Config) do
				local kind = type(value)
				if type(key) == "string" and (kind == "string" or kind == "number" or kind == "boolean") and key ~= "Profile" and key ~= "MenuStyle" and key:sub(1, 2) ~= "V4" and key ~= "BuiltinProfiles" and key ~= "BwPlaceLast" then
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
		local profiles, profileBody = window("Profiles", FIRST - 1, TOP + 404, "Profiles", { head = 45, middle = 22, titleX = 36, padding = 4, limit = 468 })
		local newRow = make("Frame", { Size = UDim2.new(1, 0, 0, s(31)), BackgroundTransparency = 1, LayoutOrder = 0 }, profileBody)
		local newBox = make("Frame", { Position = UDim2.fromOffset(s(10), 0), Size = UDim2.fromOffset(s(200), s(31)), BackgroundColor3 = P.Hover, BorderSizePixel = 0 }, newRow)
		make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, newBox)
		local newInner = make("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundColor3 = P.Panel, BorderSizePixel = 0 }, newBox)
		make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, newInner)
		local newName = make("TextBox", { Position = UDim2.fromOffset(s(10), 0), Size = UDim2.fromOffset(s(165), s(31)), Text = "", PlaceholderText = "Type name", PlaceholderColor3 = P.Text, ClearTextOnFocus = false, FontFace = SANS, TextSize = s(15), TextColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left }, newBox)
		local plus = label({ Position = UDim2.fromOffset(s(174), s(8)), Size = UDim2.fromOffset(s(16), s(16)), Text = "+", TextSize = s(15), TextColor3 = P.Panel, FontFace = SANS_BOLD, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0.3 }, newBox, "TextButton")
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, plus)
		local plusArt = art(plus, "add", { ImageTransparency = 0.3 })
		if plusArt then
			plus.Text, plus.BackgroundTransparency = "", 1
			plus.MouseEnter:Connect(function()
				plusArt.ImageTransparency = 0
			end)
			plus.MouseLeave:Connect(function()
				plusArt.ImageTransparency = 0.3
			end)
		end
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
				if type(key) == "string" and key:sub(1, 2) ~= "V4" and key ~= "MenuStyle" and key ~= "BuiltinProfiles" and key ~= "BwPlaceLast" then
					Config[key] = value
				end
			end
			if BW.placeStatesLoaded then
				BW.placeStatesLoaded(data.BwPlaceStates ~= nil)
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
				local holder = make("Frame", { Name = name, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = index }, profileBody)
				make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, holder)
				local inner = make("Frame", { Size = UDim2.new(1, 0, 0, s(32)), BackgroundTransparency = 1, LayoutOrder = 0 }, holder)
				local row = label({ Name = "Row", Position = UDim2.fromOffset(s(10), 0), Size = UDim2.fromOffset(s(200), s(32)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = isActive and accent() or P.Hover }, inner, "TextButton")
				make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, row)
				local title = label({ Name = "Title", Position = UDim2.fromOffset(s(10), 0), Size = UDim2.new(1, -s(36), 1, 0), Text = name, TextSize = s(15), TextColor3 = isActive and P.OnAccent or P.Quiet, TextTruncate = Enum.TextTruncate.AtEnd }, row)
				local dots = label({ Name = "Dots", Position = UDim2.fromOffset(s(175), 0), Size = UDim2.fromOffset(s(25), s(32)), Text = "" }, row, "TextButton")
				art(dots, "settingdots", { ImageColor3 = isActive and P.OnAccent or P.Icon })
				if not isActive then
					row.MouseEnter:Connect(function()
						title.TextColor3 = P.Text
					end)
					row.MouseLeave:Connect(function()
						title.TextColor3 = P.Quiet
					end)
				end
				local menu = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 1 }, holder)
				make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, menu)
				local menuRefresh = {}
				optionButton(menu, { label = "Save current settings here", action = function()
					saveProfile(name)
					return "Saved"
				end }, 0, menuRefresh)
				optionButton(menu, { label = "Delete", action = function()
					if name == active then
						return "In use"
					end
					pcall(delfile, profilePath(name))
					task.defer(drawProfiles)
				end }, 1, menuRefresh)
				row.MouseButton1Click:Connect(function()
					if not dragging then
						loadProfile(name)
					end
				end)
				dots.MouseButton1Click:Connect(function()
					menu.Visible = not menu.Visible
				end)
				row.MouseButton2Click:Connect(function()
					menu.Visible = not menu.Visible
				end)
				table.insert(profileRows, holder)
			end
			profilePill.Text = active
		end
		local function addProfile()
			local name = newName.Text:gsub("^%s+", ""):gsub("%s+$", "")
			if name ~= "" then
				saveProfile(name)
				Config.Profile = name
				newName.Text = ""
				drawProfiles()
			end
		end
		plus.MouseButton1Click:Connect(addProfile)
		newName.FocusLost:Connect(function(entered)
			if entered then
				addProfile()
			end
		end)
		if #profileNames() == 0 then
			saveProfile(tostring(Config.Profile or "default"))
		end
		if v4First then
			-- Three profiles come with the hub. Each is written once; after that it is the person's own file.
			--@PROFILES_BEGIN@
			local BUILTIN_STAMP = "966c9e18"
			local BUILTIN = {
				["Legit"] = [==[{"BwAim":true,"BwAimAngle":45,"BwAimArea":"Closest","BwAimAssistAimPerspective":"First person","BwAimAssistLimitToItems":true,"BwAimBlockBreak":true,"BwAimClick":true,"BwAimDistance":16,"BwAimInvisible":true,"BwAimMilo":true,"BwAimMode":"Simple","BwAimMouse":true,"BwAimNpcs":true,"BwAimPlayers":true,"BwAimProjectileRange":200,"BwAimProjectiles":false,"BwAimShake":8,"BwAimShowAim":false,"BwAimShowAlpha":1,"BwAimShowHue":0.44,"BwAimShowSat":1,"BwAimShowVal":1,"BwAimSmooth":3,"BwAimSpeedMax":5,"BwAimSpeedMin":3,"BwAimStrafe":false,"BwAimTarget":"Angle","BwAimTargetPriority":"Players","BwAimWalls":true,"BwAntiAfk":false,"BwAntiFall":false,"BwAntiFallAlpha":0.5,"BwAntiFallHue":0.44,"BwAntiFallMaterial":"ForceField","BwAntiFallMode":"Desync","BwAntiFallSat":1,"BwAntiFallShow":true,"BwAntiFallShowAlpha":0.5,"BwAntiFallShowHue":0.44,"BwAntiFallShowSat":0,"BwAntiFallShowVal":1,"BwAntiFallVal":1,"BwAntiFallWorkOnFlag":false,"BwAntiSuffocate":false,"BwAntiVoidFlag":false,"BwArmorSwitch":false,"BwArmorSwitchInvisible":false,"BwArmorSwitchMode":"Toggle","BwArmorSwitchNpcs":true,"BwArmorSwitchPlayers":true,"BwArmorSwitchRange":30,"BwArmorSwitchTargetPriority":"Players","BwArmorSwitchWalls":false,"BwAura":false,"BwAuraAimSpeed":6,"BwAuraAirMax":100,"BwAuraAirMin":100,"BwAuraAngle":180,"BwAuraAttackAlpha":0.5,"BwAuraAttackHue":0.44,"BwAuraAttackSat":1,"BwAuraAttackVal":1,"BwAuraDynamic":true,"BwAuraExtra":3,"BwAuraInvisible":false,"BwAuraItems":false,"BwAuraMouse":false,"BwAuraNpcs":true,"BwAuraPerspective":"Dynamic","BwAuraPlayers":true,"BwAuraShow":true,"BwAuraShowAim":false,"BwAuraSilent":true,"BwAuraSwing":0.42,"BwAuraSwingOnly":false,"BwAuraTarget":"Health","BwAuraTargetAlpha":0.5,"BwAuraTargetHue":1,"BwAuraTargetPriority":"Players","BwAuraTargetSat":1,"BwAuraTargetVal":1,"BwAuraWalls":false,"BwAutoAgniInvisible":false,"BwAutoAgniNpcs":false,"BwAutoAgniPlayers":true,"BwAutoAgniTargetPriority":"Players","BwAutoAgniWalls":true,"BwAutoBank":false,"BwAutoBankDisplay":true,"BwAutoBankItems":"emerald, diamond, iron","BwAutoBankRange":19,"BwAutoBankWithdraw":false,"BwAutoBuy":false,"BwAutoBuyArmor":true,"BwAutoBuyAxe":false,"BwAutoBuyBuyBreakSpeed":false,"BwAutoBuyBuyDamage":true,"BwAutoBuyBuyDiamondGen":false,"BwAutoBuyBuyProtection":true,"BwAutoBuyBuyTeamGen":false,"BwAutoBuyGui":false,"BwAutoBuyItems":"","BwAutoBuyOnlyBedwars":true,"BwAutoBuyPickaxe":false,"BwAutoBuySmart":true,"BwAutoBuySword":false,"BwAutoBuyUpgrades":true,"BwAutoClickerTouchPlace":false,"BwAutoConsume":false,"BwAutoConsumeAnimation":true,"BwAutoConsumeApple":true,"BwAutoConsumeHealth":60,"BwAutoConsumeMushroomDelay":0.1,"BwAutoConsumeMushroomDizzy":false,"BwAutoConsumeMushroomHeal":true,"BwAutoConsumeMushroomRange":10,"BwAutoConsumeMushroomShield":true,"BwAutoConsumeMushroomSpeed":true,"BwAutoConsumeMushrooms":false,"BwAutoConsumeShield":true,"BwAutoConsumeSpeed":true,"BwAutoDavey":true,"BwAutoDaveyBreak":true,"BwAutoDaveyItems":false,"BwAutoDaveyJump":true,"BwAutoDaveyLegit":true,"BwAutoFish":false,"BwAutoFishBlacklist":"iron","BwAutoFishCast":false,"BwAutoFishCastHigh":1.2,"BwAutoFishCastLow":0.3,"BwAutoFishClicksHigh":13,"BwAutoFishClicksLow":8,"BwAutoFishDelayHigh":0.9,"BwAutoFishDelayLow":0.1,"BwAutoFishGui":false,"BwAutoFishMinigame":true,"BwAutoFishMode":"Instant","BwAutoFishReactHigh":0.19,"BwAutoFishReactLow":0.06,"BwAutoFishShow":false,"BwAutoGamble":false,"BwAutoHotbar":false,"BwAutoHotbarClear":false,"BwAutoHotbarMode":"Toggle","BwAutoPearl":true,"BwAutoPearlBack":true,"BwAutoPearlBackHigh":0.3,"BwAutoPearlBackLow":0.15,"BwAutoPearlCheck":true,"BwAutoPearlDelayHigh":0,"BwAutoPearlDelayLow":0,"BwAutoPearlHeld":false,"BwAutoPearlLegit":true,"BwAutoPearlWait":true,"BwAutoQueue":false,"BwAutoQueueDelay":0,"BwAutoQueueRandom":false,"BwAutoShoot":false,"BwAutoShootChargeHigh":0.75,"BwAutoShootChargeLow":0.25,"BwAutoShootFov":360,"BwAutoShootFrosty":false,"BwAutoShootInvisible":false,"BwAutoShootKit":false,"BwAutoShootNpcs":false,"BwAutoShootPlayers":true,"BwAutoShootProjectiles":"arrow, snowball","BwAutoShootRateHigh":0.12,"BwAutoShootRateLow":0.05,"BwAutoShootSwitchHigh":0.04,"BwAutoShootSwitchLow":0.02,"BwAutoShootTargetPriority":"Players","BwAutoShootWalls":true,"BwAutoSophiaInvisible":false,"BwAutoSophiaNpcs":false,"BwAutoSophiaPlayers":true,"BwAutoSophiaTargetPriority":"Players","BwAutoSophiaWalls":true,"BwAutoSteal":false,"BwAutoStealDelay":0.2,"BwAutoStealGui":true,"BwAutoStealRange":12,"BwAutoTool":true,"BwAutoToolBack":false,"BwAutoToolDelayMax":0.16,"BwAutoToolDelayMin":0.06,"BwAutoToolMode":"Break","BwAutoWarriorInvisible":false,"BwAutoWarriorNpcs":false,"BwAutoWarriorPlayers":true,"BwAutoWarriorTargetPriority":"Players","BwAutoWarriorWalls":true,"BwAutoXurotInvisible":false,"BwAutoXurotNpcs":false,"BwAutoXurotPlayers":true,"BwAutoXurotTargetPriority":"Players","BwAutoXurotWalls":true,"BwAutoYetiInvisible":false,"BwAutoYetiNpcs":false,"BwAutoYetiPlayers":true,"BwAutoYetiTargetPriority":"Players","BwAutoYetiWalls":true,"BwBedAlarm":true,"BwBedAlarmHighlight":true,"BwBedAlarmPearl":true,"BwBedAlarmRange":70,"BwBedAlarmVolume":1.4,"BwBedAssist":false,"BwBedAssistAimAlpha":1,"BwBedAssistAimHue":0.44,"BwBedAssistAimSat":1,"BwBedAssistAimVal":1,"BwBedAssistAngle":60,"BwBedAssistBed":true,"BwBedAssistMine":true,"BwBedAssistMode":"Mouse","BwBedAssistPath":true,"BwBedAssistRange":18,"BwBedAssistShake":3,"BwBedAssistShowAim":false,"BwBedAssistSpeed":7,"BwBedAssistTools":true,"BwBedBreakEffect":false,"BwBedBreakEffectName":"Bat-Splode","BwBedESPBackgroundTransparency":0.6,"BwBedESPBoxStyle":"Corners","BwBedESPColorAlpha":1,"BwBedESPColorHue":0.44,"BwBedESPColorSat":0,"BwBedESPColorVal":1,"BwBedESPNameColorAlpha":1,"BwBedESPNameColorHue":0.44,"BwBedESPNameColorSat":0,"BwBedESPNameColorVal":1,"BwBedEsp":true,"BwBedEspBackground":true,"BwBedEspBar":true,"BwBedEspBarWidth":2,"BwBedEspBox":true,"BwBedEspDistance":true,"BwBedEspDistanceAlpha":1,"BwBedEspDistanceCheck":false,"BwBedEspDistanceHue":0.44,"BwBedEspDistanceSat":0,"BwBedEspDistanceScale":1,"BwBedEspDistanceVal":0.85,"BwBedEspHealth":false,"BwBedEspHealthScale":1,"BwBedEspHideOwn":true,"BwBedEspMaxDistance":250,"BwBedEspName":true,"BwBedEspNameScale":1,"BwBedEspScale":1,"BwBedEspTeamColor":true,"BwBedEspThickness":1,"BwBedPlates":false,"BwBedPlatesBackground":true,"BwBedPlatesBackgroundColorAlpha":0.5,"BwBedPlatesBackgroundColorHue":0.44,"BwBedPlatesBackgroundColorSat":1,"BwBedPlatesBackgroundColorVal":0,"BwBedPlatesCountAlpha":1,"BwBedPlatesCountHue":0.44,"BwBedPlatesCountSat":0,"BwBedPlatesCountVal":1,"BwBedPlatesHideOwn":false,"BwBedPlatesLayers":true,"BwBedPlatesScale":1,"BwBedProtector":false,"BwBedProtectorAutoLayer":false,"BwBedProtectorBlacklist":"siege_tnt, tnt","BwBedProtectorLayers":2,"BwBedProtectorLimitToBlocks":false,"BwBedProtectorMode":"Build","BwBedProtectorNoAnimation":false,"BwBedProtectorRadius":15,"BwBedProtectorRange":15,"BwBedProtectorStrongest":false,"BwBedProtectorSwitch":false,"BwBedProtectorTrigger":"Toggle","BwBedProtectorWhitelist":"wool, obsidian","BwBedProtectorWool":false,"BwBlockIn":false,"BwBlockInBedCheck":false,"BwBlockInBlacklist":"cannon, siege_tnt, tnt","BwBlockInCenter":true,"BwBlockInMode":"On bind","BwBlockInPatch":false,"BwBlockInPlacement":"Legit","BwBlockInPlacementSpeed":12,"BwBlockInPriority":"Lowest cost","BwBlockInReturn":true,"BwBlockInSwitch":true,"BwBlockInWool":false,"BwBlockOverlay":false,"BwBlockOverlayAnimate":true,"BwBlockOverlayFillAlpha":0.25,"BwBlockOverlayFillHue":0.44,"BwBlockOverlayFillSat":0,"BwBlockOverlayFillVal":1,"BwBlockOverlayOutlineAlpha":1,"BwBlockOverlayOutlineHue":0.44,"BwBlockOverlayOutlineSat":0,"BwBlockOverlayOutlineVal":1,"BwBlockOverlayThickness":0.04,"BwCannon":false,"BwCannonSpeed":200,"BwChams":false,"BwChamsFill":true,"BwChamsFillAlpha":50,"BwChamsFillColorAlpha":1,"BwChamsFillColorHue":0,"BwChamsFillColorSat":0.73,"BwChamsFillColorVal":1,"BwChamsHideWalled":false,"BwChamsInvisible":false,"BwChamsModelAlpha":0,"BwChamsModelDistance":250,"BwChamsModelPlayers":6,"BwChamsNpcs":false,"BwChamsOutline":true,"BwChamsOutlineAlpha":0,"BwChamsOutlineColorAlpha":1,"BwChamsOutlineColorHue":0.44,"BwChamsOutlineColorSat":0,"BwChamsOutlineColorVal":1,"BwChamsPlayers":true,"BwChamsShowSelf":false,"BwChamsStyle":"X-Ray","BwChamsTeam":true,"BwChamsVisible":false,"BwChamsVisibleFillColorAlpha":1,"BwChamsVisibleFillColorHue":0.33,"BwChamsVisibleFillColorSat":0.73,"BwChamsVisibleFillColorVal":1,"BwChamsWalls":true,"BwCheatAntiFall":true,"BwCheatDetector":false,"BwCheatDetectorChestSteal":true,"BwCheatDetectorFastBreak":true,"BwCheatDetectorKillaura":true,"BwCheatDetectorReach":true,"BwCheatDetectorScaffold":true,"BwCheatDevice":true,"BwCheatFly":true,"BwCheatSpeed":true,"BwCheatStrictness":"Lenient","BwChestSplit":false,"BwChestSplitDelay":0.5,"BwChestSplitEnemy":true,"BwChestSplitItems":"diamond, emerald","BwChestSplitMinimum":1,"BwChestSplitRange":18,"BwChestSteal":false,"BwChestStealAnimTime":0.08,"BwChestStealAnimate":true,"BwChestStealFillAlpha":0.25,"BwChestStealFillHue":0.44,"BwChestStealFillSat":0,"BwChestStealFillVal":1,"BwChestStealGui":true,"BwChestStealLegit":true,"BwChestStealOutlineAlpha":1,"BwChestStealOutlineHue":0.44,"BwChestStealOutlineSat":0,"BwChestStealOutlineVal":1,"BwChestStealRange":12,"BwChestStealShow":false,"BwChestStealSkywars":true,"BwChestStealTeam":true,"BwClicker":true,"BwClickerBlacklist":"","BwClickerBuyMax":40,"BwClickerBuyMin":20,"BwClickerPlace":true,"BwClickerPlaceMax":12,"BwClickerPlaceMin":8,"BwClickerShop":false,"BwClickerShopDelay":0.05,"BwClickerSwingMax":9,"BwClickerSwingMin":7,"BwClickerSword":true,"BwClickerWool":false,"BwClock":false,"BwClockDate":true,"BwClockType":"Analog","BwClutch":false,"BwClutchBlacklist":"","BwClutchBlocks":5,"BwClutchCount":false,"BwClutchFail":100,"BwClutchFar":false,"BwClutchHeld":false,"BwClutchLethal":true,"BwClutchLimit":false,"BwClutchMax":4,"BwClutchMove":0,"BwClutchOnVoid":true,"BwClutchReset":true,"BwClutchResetDelay":3,"BwClutchReturn":true,"BwClutchReturnDelay":3,"BwClutchSilent":true,"BwClutchSpeed":15,"BwClutchStairs":true,"BwCompass":false,"BwCoords":false,"BwCoordsType":"Horizontal","BwCropESPTextColorAlpha":1,"BwCropESPTextColorHue":0.44,"BwCropESPTextColorSat":1,"BwCropESPTextColorVal":1,"BwCropEsp":false,"BwCropEspAlpha":0.5,"BwCropEspScale":1,"BwCrossHair":false,"BwCrossHairDot":0,"BwCrossHairGap":4,"BwCrossHairImage":"PC","BwCrossHairImageId":"","BwCrossHairLength":8,"BwCrossHairMode":"Custom","BwCrossHairMouse":false,"BwCrossHairOutline":true,"BwCrossHairOutlineAlpha":0.6,"BwCrossHairOutlineHue":0.44,"BwCrossHairOutlineSat":1,"BwCrossHairOutlineVal":0,"BwCrossHairRotation":0,"BwCrossHairT":false,"BwCrosshairPlace":false,"BwCrosshairPlaceFallback":false,"BwCrosshairPlaceHoldToPlace":true,"BwCrosshairPlacePlaceCPSMax":12,"BwCrosshairPlacePlaceCPSMin":12,"BwCrosshairPlacePreview":true,"BwDamageIndicator":false,"BwDamageIndicatorAlpha":1,"BwDamageIndicatorHold":0.4,"BwDamageIndicatorHue":0.01,"BwDamageIndicatorOutline":true,"BwDamageIndicatorSat":0.73,"BwDamageIndicatorSize":28,"BwDamageIndicatorVal":1,"BwDaveyAim":false,"BwDaveyAimAssist":true,"BwDaveyAimFrom":"Mouse","BwDaveyAimKit":true,"BwDaveyAimLaunch":true,"BwDaveyAimMode":"Blatant","BwDaveyAimPlace":true,"BwDaveyAimRange":10,"BwDaveyAimSafe":true,"BwDaveyAimShow":true,"BwDaveyAimSwitch":true,"BwDeviceSpoofer":false,"BwDeviceSpooferDevice":"Mobile","BwESPArmor":false,"BwESPBoxName":false,"BwESPDistanceColorAlpha":1,"BwESPDistanceColorHue":0.44,"BwESPDistanceColorSat":0,"BwESPDistanceColorVal":0.85,"BwESPDistanceScale":1,"BwESPDrawing":false,"BwESPFontAsset":"","BwESPNameColorAlpha":1,"BwESPNameColorHue":0.44,"BwESPNameColorSat":0,"BwESPNameColorVal":1,"BwESPNameScale":1,"BwESPShowBackground":false,"BwESPTeamCheck":false,"BwEsp":true,"BwEspBackAlpha":0.6,"BwEspBackground":true,"BwEspBox":true,"BwEspBoxAlpha":1,"BwEspBoxHue":0.44,"BwEspBoxSat":0,"BwEspBoxStyle":"Corners","BwEspBoxThickness":1,"BwEspBoxVal":1,"BwEspDevice":false,"BwEspDisplayName":true,"BwEspDistance":true,"BwEspDistanceCheck":false,"BwEspEnchant":false,"BwEspEquipment":false,"BwEspFilled":false,"BwEspFont":"Vape","BwEspHealth":false,"BwEspHealthBar":true,"BwEspHealthBarWidth":2,"BwEspHealthScale":1,"BwEspHeld":true,"BwEspHighlightAlpha":1,"BwEspHighlightHue":0.85,"BwEspHighlightSat":0.9,"BwEspHighlightVal":1,"BwEspIconScale":1,"BwEspInline":true,"BwEspInventory":false,"BwEspInventoryItems":"fireball, glue_projectile, telepearl, tnt","BwEspInvisible":false,"BwEspMaxDistance":250,"BwEspMode":"2D","BwEspName":true,"BwEspNpcs":false,"BwEspPlayers":true,"BwEspRank":false,"BwEspScale":1,"BwEspSelf":false,"BwEspStyle":"Modern","BwEspTransparency":0.5,"BwEspWalls":false,"BwFFlagEditor":false,"BwFFlags":"","BwFPSBoosterNoTextures":false,"BwFakeLag":false,"BwFakeLagAlpha":0.5,"BwFakeLagBar":true,"BwFakeLagGhost":true,"BwFakeLagHigh":400,"BwFakeLagHue":0.44,"BwFakeLagLow":250,"BwFakeLagMode":"Dynamic","BwFakeLagSat":0,"BwFakeLagVal":1,"BwFastBreak":false,"BwFastBreakBed":false,"BwFastBreakHive":false,"BwFastBreakList":"","BwFastBreakSpeed":0.25,"BwFastBreakUseList":false,"BwFastConsume":false,"BwFastConsumeTicks":0,"BwFastPrompt":false,"BwFastPromptMode":"Signal","BwFastPromptModifier":50,"BwFly":false,"BwFlyBar":true,"BwFlyPopBalloons":true,"BwFlySpeed":23,"BwFlyTpDown":true,"BwFlyVertical":50,"BwFlyWall":true,"BwFov":false,"BwFps":true,"BwFpsAccessories":false,"BwFpsBooster":false,"BwFpsClouds":true,"BwFpsCompat":true,"BwFpsCosmetics":true,"BwFpsExplosions":true,"BwFpsFont":"Vape","BwFpsFreeze":false,"BwFpsGrass":true,"BwFpsKillEffects":false,"BwFpsLights":true,"BwFpsNametags":false,"BwFpsParticles":true,"BwFpsPost":true,"BwFpsQuality":true,"BwFpsReflections":true,"BwFpsShadows":true,"BwFpsUnlocker":false,"BwFpsVisualizer":false,"BwFpsWater":true,"BwFreecam":false,"BwFreecamSpeed":50,"BwHeadBlock":false,"BwHeadBlockAlpha":0.35,"BwHeadBlockCeiling":true,"BwHeadBlockESPOutlineColorAlpha":1,"BwHeadBlockESPOutlineColorHue":0,"BwHeadBlockESPOutlineColorSat":0.9,"BwHeadBlockESPOutlineColorVal":1,"BwHeadBlockHeight":4,"BwHeadBlockHue":0,"BwHeadBlockMargin":true,"BwHeadBlockRange":5,"BwHeadBlockSat":0.85,"BwHeadBlockVal":1,"BwHeadBlockWalls":true,"BwHighJump":false,"BwHighJumpMode":"Impulse","BwHighJumpOnce":true,"BwHighJumpVelocity":50,"BwHitBoxes":false,"BwHitBoxesExpand":14.4,"BwHitBoxesMode":"Sword","BwHitBoxesShow":false,"BwHitColor":false,"BwHitFix":true,"BwHitreg":false,"BwHitregRate":35,"BwInfFly":false,"BwInfFlyDistance":true,"BwInfFlySpeed":50,"BwInfJump":false,"BwInfJumpMode":"Jump","BwInfJumpTpDown":false,"BwItemESPAmountColorAlpha":1,"BwItemESPAmountColorHue":0.44,"BwItemESPAmountColorSat":0,"BwItemESPAmountColorVal":1,"BwItemESPAmountScale":1,"BwItemESPDistanceScale":1,"BwItemESPIconScale":1,"BwItemESPNameScale":1,"BwItemEsp":true,"BwItemEspAllowed":"emerald, diamond, iron","BwItemEspAmount":true,"BwItemEspBackAlpha":0.6,"BwItemEspBackground":false,"BwItemEspBoxAlpha":1,"BwItemEspBoxHue":0.44,"BwItemEspBoxSat":0,"BwItemEspBoxStyle":"Corners","BwItemEspBoxThickness":1,"BwItemEspBoxVal":1,"BwItemEspBoxes":false,"BwItemEspDistance":true,"BwItemEspDistanceAlpha":1,"BwItemEspDistanceHue":0.44,"BwItemEspDistanceSat":0,"BwItemEspDistanceVal":0.85,"BwItemEspHives":false,"BwItemEspIcons":true,"BwItemEspName":true,"BwItemEspOwnTraps":false,"BwItemEspPots":false,"BwItemEspScale":0.9,"BwItemEspShadow":true,"BwItemEspTextAlpha":1,"BwItemEspTextHue":0.44,"BwItemEspTextSat":0,"BwItemEspTextVal":1,"BwItemEspTrapList":"Gloop, Grave, Landmine, Lucky Trap, Snap Trap, Spikes, Tesla","BwItemEspTraps":true,"BwKeepSprint":false,"BwKeystrokes":false,"BwKeystrokesCpsOnly":false,"BwKeystrokesMouse":"Button","BwKeystrokesSpace":true,"BwKeystrokesStyle":"Keyboard","BwKillaura":true,"BwKillauraAfk":true,"BwKillauraAimColorAlpha":1,"BwKillauraAimColorHue":0.44,"BwKillauraAimColorSat":1,"BwKillauraAimColorVal":1,"BwKillauraAirMax":95,"BwKillauraAirMin":75,"BwKillauraAngle":60,"BwKillauraAnim":false,"BwKillauraAnimMode":"Normal","BwKillauraAnimSpeed":1,"BwKillauraAttack":14.4,"BwKillauraAttackColorAlpha":0.5,"BwKillauraAttackColorHue":0.44,"BwKillauraAttackColorSat":1,"BwKillauraAttackColorVal":1,"BwKillauraAttackable":true,"BwKillauraBeginAlpha":1,"BwKillauraBeginHue":0.44,"BwKillauraBeginSat":1,"BwKillauraBeginVal":1,"BwKillauraBoxEnd":1.4,"BwKillauraBoxStart":0.9,"BwKillauraBoxStyle":"Bounce","BwKillauraContinueHigh":0,"BwKillauraContinueLow":0,"BwKillauraEndAlpha":1,"BwKillauraEndHue":0.44,"BwKillauraEndSat":1,"BwKillauraEndVal":1,"BwKillauraFace":false,"BwKillauraFast":false,"BwKillauraFireRate":0.05,"BwKillauraGui":true,"BwKillauraInvisible":true,"BwKillauraItems":true,"BwKillauraLasso":false,"BwKillauraLegitSwitch":true,"BwKillauraMouse":true,"BwKillauraNazar":false,"BwKillauraNoSwing":false,"BwKillauraNoTween":false,"BwKillauraNpcs":true,"BwKillauraParticles":false,"BwKillauraPlayers":true,"BwKillauraProjectiles":"arrow, snowball","BwKillauraShow":false,"BwKillauraShowAim":false,"BwKillauraSize":0.2,"BwKillauraSophia":false,"BwKillauraSpeed":0,"BwKillauraSwing":14.4,"BwKillauraSwingMax":0.2,"BwKillauraSwingMin":0.12,"BwKillauraSwingOnly":true,"BwKillauraTarget":"Angle","BwKillauraTargetColorAlpha":0.5,"BwKillauraTargetColorHue":0.6,"BwKillauraTargetColorSat":1,"BwKillauraTargetColorVal":1,"BwKillauraTargetPriority":"Players","BwKillauraTexture":"","BwKillauraUmeko":false,"BwKillauraWalls":true,"BwKillauraWhim":false,"BwKitAbaddon":false,"BwKitAbaddonDelay":1.5,"BwKitAbaddonHives":3,"BwKitAbaddonRange":40,"BwKitAdetunde":false,"BwKitAdetundeGui":false,"BwKitAdetundeLast":"None","BwKitAdetundeShield":true,"BwKitAdetundeSpeed":true,"BwKitAdetundeStrength":true,"BwKitAgni":false,"BwKitAgniEscape":true,"BwKitAgniHealth":35,"BwKitAgniRange":20,"BwKitAgniVoid":true,"BwKitArachne":false,"BwKitArachneCount":1,"BwKitArachneInvisible":false,"BwKitArachneNpcs":false,"BwKitArachnePlayers":true,"BwKitArachneRange":30,"BwKitArachneTargetPriority":"Players","BwKitArachneWalls":true,"BwKitBeeCollect":true,"BwKitBeeDelay":0.1,"BwKitBeeDeposit":false,"BwKitBeeDepositDelay":0.1,"BwKitBeeDepositRange":14,"BwKitBeeHeld":false,"BwKitBeeRange":20,"BwKitBeeSwitch":true,"BwKitBeekeeper":false,"BwKitBounty":false,"BwKitBountyDelay":0.5,"BwKitBountyRange":250,"BwKitBountyReroll":false,"BwKitBountyTrack":true,"BwKitBuilder":false,"BwKitBuilderAnimation":true,"BwKitBuilderBed":false,"BwKitBuilderBlacklist":"cannon, wool","BwKitBuilderHeld":true,"BwKitCaitlyn":false,"BwKitCaitlynDrop":false,"BwKitCaitlynHealth":30,"BwKitCaitlynMode":"On Low","BwKitCaitlynPriority":false,"BwKitCaitlynRange":50,"BwKitCaitlynSort":"Distance","BwKitCard":false,"BwKitCardDelay":0.4,"BwKitCardInvisible":false,"BwKitCardNpcs":false,"BwKitCardPlayers":true,"BwKitCardRange":60,"BwKitCardTargetPriority":"Players","BwKitCardWalls":true,"BwKitCobalt":false,"BwKitCogsworth":false,"BwKitCogsworthClock":true,"BwKitCogsworthClockRange":25,"BwKitCogsworthCollect":true,"BwKitCogsworthDelay":0.3,"BwKitCogsworthInvisible":false,"BwKitCogsworthNpcs":false,"BwKitCogsworthPlayers":true,"BwKitCogsworthRange":250,"BwKitCogsworthSteal":false,"BwKitCogsworthTargetPriority":"Players","BwKitCogsworthWalls":true,"BwKitConqueror":false,"BwKitConquerorBanner":"Fire","BwKitConquerorCooldown":30,"BwKitConquerorInvisible":false,"BwKitConquerorLegit":false,"BwKitConquerorNpcs":false,"BwKitConquerorPlayers":true,"BwKitConquerorRange":30,"BwKitConquerorSwitch":0.08,"BwKitConquerorTargetPriority":"Players","BwKitConquerorWalls":true,"BwKitConquerorWhen":"On attack","BwKitCrocowolf":false,"BwKitCrocowolfCount":1,"BwKitCrocowolfRange":30,"BwKitCyber":false,"BwKitCyberHeld":false,"BwKitCyberList":"emerald, diamond","BwKitCyberMode":"Player","BwKitCyberShow":true,"BwKitCyberSplit":true,"BwKitCyberTargets":false,"BwKitDisplay":false,"BwKitDisplayParties":true,"BwKitDisplayPrevious":true,"BwKitDragonSword":false,"BwKitDragonSwordCount":1,"BwKitDragonSwordRange":25,"BwKitDrill":false,"BwKitDrillAttack":true,"BwKitDrillAttackDelay":0.3,"BwKitDrillCollect":true,"BwKitDrillCollectDelay":0.5,"BwKitDrillInvisible":false,"BwKitDrillLegit":true,"BwKitDrillNotify":false,"BwKitDrillNpcs":false,"BwKitDrillPlayers":true,"BwKitDrillRange":10,"BwKitDrillSort":"Distance","BwKitDrillTargetPriority":"Players","BwKitDrillWalls":true,"BwKitElder":false,"BwKitElderAnimation":true,"BwKitElderDelay":0.2,"BwKitElderRange":12,"BwKitElderStreamer":false,"BwKitEldric":false,"BwKitEldricAlly":70,"BwKitEldricHeal":true,"BwKitEldricInvisible":false,"BwKitEldricNpcs":false,"BwKitEldricPlayers":true,"BwKitEldricPriority":"Enemies","BwKitEldricRange":24,"BwKitEldricTargetPriority":"Players","BwKitEldricWalls":true,"BwKitElektra":false,"BwKitElektraFace":true,"BwKitElektraInvisible":false,"BwKitElektraNpcs":false,"BwKitElektraPlayers":true,"BwKitElektraRange":25,"BwKitElektraTargetPriority":"Players","BwKitElektraWalls":true,"BwKitEmber":false,"BwKitEmberDelay":0.1,"BwKitEmberHeld":false,"BwKitEmberInvisible":false,"BwKitEmberNpcs":false,"BwKitEmberPlayers":true,"BwKitEmberRange":22,"BwKitEmberTargetPriority":"Players","BwKitEmberWalls":true,"BwKitEsp":true,"BwKitEspBoxAlpha":1,"BwKitEspBoxHue":0.44,"BwKitEspBoxSat":0,"BwKitEspBoxStyle":"Corners","BwKitEspBoxThickness":1,"BwKitEspBoxVal":1,"BwKitEspBoxes":false,"BwKitEspDistance":true,"BwKitEspDistanceAlpha":1,"BwKitEspDistanceHue":0.44,"BwKitEspDistanceSat":0,"BwKitEspDistanceScale":1,"BwKitEspDistanceVal":0.85,"BwKitEspGargoyle":false,"BwKitEspGrove":false,"BwKitEspIconScale":1,"BwKitEspScale":1,"BwKitEspShadow":true,"BwKitEspTaliyah":false,"BwKitEvelynn":false,"BwKitEvelynnDelay":0.1,"BwKitEvelynnEnemy":false,"BwKitEvelynnRange":60,"BwKitExtender":false,"BwKitExtenderCheck":true,"BwKitExtenderJade":false,"BwKitExtenderJadeX":2,"BwKitExtenderPounce":false,"BwKitExtenderPounceX":2,"BwKitExtenderRegent":false,"BwKitExtenderRegentX":2,"BwKitExtenderSummon":false,"BwKitExtenderSummonRange":75,"BwKitExtenderWallKick":false,"BwKitExtenderWallKickX":2,"BwKitExtenderXurot":false,"BwKitExtenderXurotX":2,"BwKitExtenderYuzi":false,"BwKitExtenderYuziX":2,"BwKitFalconer":false,"BwKitFalconerDelay":1,"BwKitFalconerInvisible":false,"BwKitFalconerNpcs":false,"BwKitFalconerPlayers":true,"BwKitFalconerRange":80,"BwKitFalconerRecall":true,"BwKitFalconerTargetPriority":"Players","BwKitFalconerWalls":true,"BwKitFarmer":false,"BwKitFarmerCollect":true,"BwKitFarmerDelay":0.15,"BwKitFarmerHarvest":true,"BwKitFarmerRange":25,"BwKitFlora":false,"BwKitFloraFall":20,"BwKitFloraGround":40,"BwKitFloraMode":"Void","BwKitFreiya":false,"BwKitFreiyaDelay":0,"BwKitFreiyaRange":40,"BwKitFreiyaStacks":3,"BwKitGingerBreak":true,"BwKitGingerBreakDelay":0.05,"BwKitGingerJump":false,"BwKitGingerLegit":false,"BwKitGingerOwn":true,"BwKitGingerPlace":true,"BwKitGingerPlaceDelay":0,"BwKitGingerRange":30,"BwKitGingerSuccess":true,"BwKitGingerbread":false,"BwKitGrim":false,"BwKitGrimDelay":0.1,"BwKitGrimHealth":25,"BwKitGrimRange":12,"BwKitGrove":false,"BwKitGroveDelay":3,"BwKitHannah":false,"BwKitHannahAura":false,"BwKitHannahInvisible":false,"BwKitHannahNpcs":false,"BwKitHannahPlayers":true,"BwKitHannahRange":30,"BwKitHannahSort":"Health","BwKitHannahTargetPriority":"Players","BwKitHannahWalls":true,"BwKitHephaestus":false,"BwKitHephaestusSummon":false,"BwKitJade":false,"BwKitJadeFall":10,"BwKitJadeHeight":15,"BwKitJadeHeld":false,"BwKitJadeLegit":false,"BwKitJadeSwitch":0.05,"BwKitKaida":false,"BwKitKaidaAt":"Target","BwKitKaidaAttack":32,"BwKitKaidaCharge":100,"BwKitKaidaDuring":true,"BwKitKaidaGui":false,"BwKitKaidaHeld":false,"BwKitKaidaInvisible":false,"BwKitKaidaMouse":false,"BwKitKaidaNpcs":false,"BwKitKaidaPlayers":true,"BwKitKaidaSort":"Distance","BwKitKaidaSummon":false,"BwKitKaidaSummonRange":45,"BwKitKaidaSwing":32,"BwKitKaidaTargetPriority":"Players","BwKitKaidaWalls":true,"BwKitKaliyah":false,"BwKitKaliyahDelay":0.1,"BwKitKaliyahNoSlow":true,"BwKitKaliyahRange":18,"BwKitKaliyahStacks":1,"BwKitKrystal":false,"BwKitLani":false,"BwKitLaniDelay":5,"BwKitLaniEnemy":"","BwKitLaniEnemyUse":false,"BwKitLaniPlayer":"","BwKitLasso":false,"BwKitLassoInvisible":false,"BwKitLassoNpcs":false,"BwKitLassoPlayers":true,"BwKitLassoRange":22,"BwKitLassoRateHigh":0.12,"BwKitLassoRateLow":0.05,"BwKitLassoSwitch":0.02,"BwKitLassoTargetPriority":"Players","BwKitLassoWalls":true,"BwKitLucia":false,"BwKitLuciaLegit":false,"BwKitLumen":false,"BwKitLumenDelay":0.1,"BwKitLumenFull":true,"BwKitLumenInvisible":false,"BwKitLumenNpcs":false,"BwKitLumenPlayers":true,"BwKitLumenRange":60,"BwKitLumenTargetPriority":"Players","BwKitLumenWalls":true,"BwKitMarina":false,"BwKitMarinaRange":50,"BwKitMarrow":false,"BwKitMarrowHealth":45,"BwKitMarrowInvisible":false,"BwKitMarrowMode":"Both","BwKitMarrowNpcs":false,"BwKitMarrowPlayers":true,"BwKitMarrowRange":12,"BwKitMarrowTargetPriority":"Players","BwKitMarrowWalls":true,"BwKitMartin":false,"BwKitMartinDelay":0,"BwKitMartinInvisible":false,"BwKitMartinNpcs":false,"BwKitMartinPlayers":true,"BwKitMartinRange":22,"BwKitMartinTargetPriority":"Players","BwKitMartinWalls":true,"BwKitMelody":false,"BwKitMelodyBack":true,"BwKitMelodyHotbar":false,"BwKitMelodyRange":51,"BwKitMelodySelf":true,"BwKitMelodyTeam":true,"BwKitMetal":false,"BwKitMetalAnimation":true,"BwKitMetalDelay":0.2,"BwKitMetalHeld":false,"BwKitMetalRange":8,"BwKitMetalStreamer":false,"BwKitMimic":false,"BwKitMimicHide":false,"BwKitMimicInvisible":false,"BwKitMimicNpcs":false,"BwKitMimicPlayers":true,"BwKitMimicRange":25,"BwKitMimicTargetPriority":"Players","BwKitMimicWalls":true,"BwKitMiner":false,"BwKitMinerLegit":false,"BwKitMushroom":false,"BwKitMushroomDelay":0.5,"BwKitMushroomIngredient":"Mushrooms","BwKitNahila":false,"BwKitNahilaHealth":60,"BwKitNahilaRange":25,"BwKitNahilaTeam":true,"BwKitNazar":false,"BwKitNazarConsume":true,"BwKitNazarEmpower":true,"BwKitNazarForce":35,"BwKitNazarHealth":70,"BwKitNazarRange":25,"BwKitNecroDelay":0.3,"BwKitNecroRange":12,"BwKitNecromancer":false,"BwKitNoelle":false,"BwKitNoelleFrosty":"","BwKitNoelleHeal":"","BwKitNoelleHeld":false,"BwKitNoelleNotify":false,"BwKitNoelleSticky":"","BwKitNoelleVoid":"","BwKitNyx":false,"BwKitNyxInvisible":false,"BwKitNyxNpcs":false,"BwKitNyxPlayers":true,"BwKitNyxTargetPriority":"Players","BwKitNyxWalls":true,"BwKitPyro":false,"BwKitPyroDelay":0.1,"BwKitPyroheat":true,"BwKitPyropower":true,"BwKitPyrorange":true,"BwKitRagnar":false,"BwKitRamil":false,"BwKitRamilInvisible":false,"BwKitRamilMoving":false,"BwKitRamilNpcs":false,"BwKitRamilPlayers":true,"BwKitRamilRange":25,"BwKitRamilSort":"Distance","BwKitRamilTargetPriority":"Players","BwKitRamilTornado":25,"BwKitRamilWalls":true,"BwKitRaven":false,"BwKitRegent":false,"BwKitRegentClutch":false,"BwKitRegentClutchDepth":60,"BwKitRegentClutchFall":10,"BwKitRegentClutchRange":45,"BwKitRegentFace":true,"BwKitRegentFall":10,"BwKitRegentHeight":15,"BwKitRegentHeld":false,"BwKitRegentLegit":false,"BwKitRegentSwitch":0.05,"BwKitSheep":false,"BwKitSheepDelay":0.1,"BwKitSheepInfinite":false,"BwKitSheepRange":20,"BwKitShielder":false,"BwKitShielderCount":1,"BwKitShielderDelay":2,"BwKitShielderInvisible":false,"BwKitShielderNpcs":false,"BwKitShielderPlayers":true,"BwKitShielderRange":25,"BwKitShielderTargetPriority":"Players","BwKitShielderWalls":true,"BwKitSigrid":false,"BwKitSigridCharge":false,"BwKitSigridChargeRange":20,"BwKitSigridCombat":false,"BwKitSigridInvisible":false,"BwKitSigridNpcs":false,"BwKitSigridPlayers":true,"BwKitSigridRange":40,"BwKitSigridTargetPriority":"Players","BwKitSigridWalls":true,"BwKitSilas":false,"BwKitSilasRange":30,"BwKitSilasShield":true,"BwKitSilasSwap":true,"BwKitSkinChanger":false,"BwKitSkinChangerKit":"All","BwKitSkinChangerKitItemSkins":true,"BwKitSkinChangerKitSkin":"None","BwKitSkoll":false,"BwKitSkollAim":true,"BwKitSkollDetonate":true,"BwKitSkollHealth":30,"BwKitSkollInvisible":false,"BwKitSkollNpcs":false,"BwKitSkollPlayers":true,"BwKitSkollRange":50,"BwKitSkollSort":"Distance","BwKitSkollTargetPriority":"Players","BwKitSkollWalls":true,"BwKitSkollWhen":"Low health","BwKitSmoke":false,"BwKitSmokeDelay":5,"BwKitSmokeHealth":50,"BwKitSmokeInvisible":false,"BwKitSmokeNpcs":false,"BwKitSmokePlayers":true,"BwKitSmokeRange":25,"BwKitSmokeTargetPriority":"Players","BwKitSmokeWalls":true,"BwKitSophia":false,"BwKitSophiaRange":22,"BwKitSophiaRateHigh":0.12,"BwKitSophiaRateLow":0.05,"BwKitSophiaSwitch":0.02,"BwKitSpy":false,"BwKitSpyBees":true,"BwKitSpyDetector":true,"BwKitSpyFisher":true,"BwKitStar":false,"BwKitStarAnimation":true,"BwKitStarDelay":0.2,"BwKitStarRange":12,"BwKitStarStreamer":false,"BwKitStyx":false,"BwKitTaliyah":false,"BwKitTaliyahAmount":2,"BwKitTaliyahDiamond":true,"BwKitTaliyahEmerald":true,"BwKitTaliyahIron":true,"BwKitTerra":false,"BwKitTerraDistance":1000,"BwKitTerraInvisible":false,"BwKitTerraNpcs":false,"BwKitTerraPlayers":true,"BwKitTerraTargetPriority":"Players","BwKitTerraWalls":true,"BwKitTrap":false,"BwKitTrapAmount":3,"BwKitTrapBack":true,"BwKitTrapBed":"Your bed","BwKitTrapBedRange":20,"BwKitTrapDelay":0.5,"BwKitTrapDetonate":true,"BwKitTrapInvisible":false,"BwKitTrapList":"snap_trap, venom_trap, explosive_trap, invisible_landmine, spike_trap, tesla_trap, grave_trap, lucky_block_trap","BwKitTrapMode":"Bed ring","BwKitTrapNotify":false,"BwKitTrapNpcs":false,"BwKitTrapPlaceRange":30,"BwKitTrapPlayers":true,"BwKitTrapRadius":2,"BwKitTrapTargetPriority":"Players","BwKitTrapType":"Auto","BwKitTrapWalls":false,"BwKitTriton":false,"BwKitTritonBack":true,"BwKitTritonBackHigh":0.2,"BwKitTritonBackLow":0.1,"BwKitTritonHeld":false,"BwKitTritonLegit":true,"BwKitTritonSearch":40,"BwKitTritonSpeed":60,"BwKitTrixie":false,"BwKitTrixieHealth":40,"BwKitTrixieInfinite":false,"BwKitTrixieInvisible":false,"BwKitTrixieNpcs":false,"BwKitTrixiePlayers":true,"BwKitTrixieRange":40,"BwKitTrixieRewind":true,"BwKitTrixieTargetPriority":"Players","BwKitTrixieWalls":true,"BwKitTrixieWarp":true,"BwKitUma":false,"BwKitUmaAnimation":true,"BwKitUmaAttack":true,"BwKitUmaDiamond":true,"BwKitUmaDrops":true,"BwKitUmaEmerald":true,"BwKitUmaHeal":true,"BwKitUmaHeld":true,"BwKitUmaRange":50,"BwKitUmaSummon":false,"BwKitVanessa":false,"BwKitVoidKnight":false,"BwKitVoidKnightAscend":true,"BwKitVoidKnightEmerald":true,"BwKitVoidKnightInvisible":false,"BwKitVoidKnightIron":true,"BwKitVoidKnightKeep":0,"BwKitVoidKnightNpcs":false,"BwKitVoidKnightPlayers":true,"BwKitVoidKnightRange":30,"BwKitVoidKnightTargetPriority":"Players","BwKitVoidKnightWalls":true,"BwKitVulcan":false,"BwKitVulcanInvisible":false,"BwKitVulcanNpcs":false,"BwKitVulcanPlayers":true,"BwKitVulcanRange":500,"BwKitVulcanSort":"Distance","BwKitVulcanTargetPriority":"Players","BwKitVulcanWalls":true,"BwKitWarden":false,"BwKitWardenRange":25,"BwKitWarrior":false,"BwKitWarriorCount":1,"BwKitWarriorRange":14,"BwKitWhim":false,"BwKitWhimCast":true,"BwKitWhimInvisible":false,"BwKitWhimNotify":true,"BwKitWhimNpcs":false,"BwKitWhimPlayers":true,"BwKitWhimRange":22,"BwKitWhimRateHigh":0.12,"BwKitWhimRateLow":0.05,"BwKitWhimSwitch":0.02,"BwKitWhimTargetPriority":"Players","BwKitWhimTomeDelay":0.5,"BwKitWhimTomeRange":10,"BwKitWhimTomes":true,"BwKitWhimWalls":true,"BwKitWhisper":false,"BwKitWhisperAuto":false,"BwKitWhisperCircle":false,"BwKitWhisperCircleAlpha":0.5,"BwKitWhisperCircleFilled":false,"BwKitWhisperCircleHue":0.44,"BwKitWhisperCircleSat":1,"BwKitWhisperCircleThickness":1,"BwKitWhisperCircleVal":1,"BwKitWhisperFly":true,"BwKitWhisperFov":150,"BwKitWhisperFovCheck":false,"BwKitWhisperHeal":true,"BwKitWhisperHealth":99,"BwKitWhisperTeammate":"","BwKitXurot":false,"BwKitXurotDelay":0.5,"BwKitXurotRange":120,"BwKitYeti":false,"BwKitYetiCount":1,"BwKitYetiRange":30,"BwKitYuzi":false,"BwKitZeno":false,"BwKitZenoAfk":false,"BwKitZenoDelay":0.5,"BwKitZenoHeld":true,"BwKitZenoInvisible":false,"BwKitZenoNpcs":false,"BwKitZenoPlayers":true,"BwKitZenoRange":35,"BwKitZenoSort":"Distance","BwKitZenoStorm":false,"BwKitZenoStrike":true,"BwKitZenoTargetPriority":"Players","BwKitZenoWalls":true,"BwKitZenoWave":false,"BwKitZenoWaveRange":12,"BwKitZephyr":false,"BwKitZephyrLead":0.15,"BwKitZola":false,"BwKitZolaMode":"On See","BwKitZolaRange":30,"BwKrystal":false,"BwKrystalKit":true,"BwLongJump":false,"BwLongJumpCamera":false,"BwLongJumpShowProgressbar":true,"BwLongJumpSpeed":37,"BwMatchDodge":false,"BwMatchDodgeMode":"Auto","BwMatchDodgePlayers":false,"BwMatchDodgeRank":true,"BwMatchDodgeSkill":true,"BwMatchDodgeTimeout":45,"BwMatchHistory":false,"BwMemory":false,"BwMotionBlur":false,"BwMotionBlurMax":14,"BwMotionBlurMove":0,"BwMotionBlurSmooth":14,"BwMotionBlurStrength":2.5,"BwNickHider":false,"BwNickHiderHideKit":false,"BwNickHiderLevel":false,"BwNickHiderName":"hidden","BwNickHiderOthers":false,"BwNickHiderTags":false,"BwNoClickDelay":false,"BwNoClickDelayCps":20,"BwNoClickDelayDrill":true,"BwNoClickDelayLock":false,"BwNoFall":false,"BwNoFallBack":true,"BwNoFallBackHigh":0.3,"BwNoFallBackLow":0.15,"BwNoFallDamage":0,"BwNoFallFireball":true,"BwNoFallLegitSwitch":true,"BwNoFallMode":"Legit","BwNoFallPearl":true,"BwNoFallTrigger":20,"BwNoSlow":false,"BwNuker":false,"BwNukerAngle":35,"BwNukerAnimation":"Full","BwNukerBeds":true,"BwNukerBeehive":false,"BwNukerBlocks":"","BwNukerBox":true,"BwNukerCrosshair":false,"BwNukerCustomBar":true,"BwNukerDelay":0.3,"BwNukerEffects":true,"BwNukerLegit":true,"BwNukerLegitSwitch":true,"BwNukerLuckyBlocks":false,"BwNukerOre":false,"BwNukerOwn":false,"BwNukerPlayerCheck":true,"BwNukerRange":12,"BwNukerRate":30,"BwNukerShowBlockBreaking":false,"BwNukerSort":"Distance","BwNukerSwitchHigh":0.4,"BwNukerSwitchLow":0.2,"BwNukerTesla":false,"BwNukerTools":false,"BwPearlAggro":false,"BwPearlAggroBack":true,"BwPearlAggroBackHigh":0.2,"BwPearlAggroBackLow":0.1,"BwPearlAggroCheck":true,"BwPearlAggroCooldown":1,"BwPearlAggroFast":true,"BwPearlAggroHealth":0,"BwPearlAggroHeld":false,"BwPearlAggroLegit":true,"BwPearlAggroLimit":150,"BwPearlAggroWait":false,"BwPhaseMine":false,"BwPhasePlace":false,"BwPickUp":false,"BwPickUpFeet":false,"BwPickUpRange":10,"BwPing":true,"BwPotionStatus":false,"BwPotionStatusPositive":true,"BwProjAim":true,"BwProjAimBlacklist":"telepearl, gloop, fireball","BwProjAimCharge":false,"BwProjAimFov":35,"BwProjAimFovAlpha":0.5,"BwProjAimFovFilled":false,"BwProjAimFovHue":0.44,"BwProjAimFovSat":0,"BwProjAimFovThickness":1,"BwProjAimFovVal":1,"BwProjAimInvisible":true,"BwProjAimKit":true,"BwProjAimLeadH":0.9,"BwProjAimLeadV":1,"BwProjAimMilo":true,"BwProjAimNpcs":false,"BwProjAimOther":true,"BwProjAimPart":"Torso","BwProjAimPlayers":true,"BwProjAimPots":true,"BwProjAimRange":80,"BwProjAimShowFov":false,"BwProjAimTargetPriority":"Players","BwProjAimWalls":true,"BwProjAura":false,"BwProjAuraAfk":false,"BwProjAuraDelayMax":0.12,"BwProjAuraDelayMin":0.05,"BwProjAuraInvisible":false,"BwProjAuraKit":false,"BwProjAuraNpcs":false,"BwProjAuraPart":"Root","BwProjAuraPlayers":true,"BwProjAuraProjectiles":"arrow, snowball","BwProjAuraRange":50,"BwProjAuraTargetPriority":"Players","BwProjAuraWalls":true,"BwProjectileAimbotTargetMode":"Mouse","BwPromptReach":false,"BwPromptReachExtra":5,"BwReach":false,"BwReachAirMax":100,"BwReachAirMin":100,"BwReachAttack":14.399999999999999,"BwReachBreak":true,"BwReachBreakRange":18,"BwReachDisplay":false,"BwReachPlace":true,"BwReachPlaceRange":24,"BwReachSword":true,"BwScaffold":false,"BwScaffoldAlpha":1,"BwScaffoldCount":false,"BwScaffoldDiagonal":true,"BwScaffoldDown":true,"BwScaffoldExpand":1,"BwScaffoldFillColorAlpha":0.4,"BwScaffoldFillColorHue":0.44,"BwScaffoldFillColorSat":0,"BwScaffoldFillColorVal":1,"BwScaffoldHud":"0,60","BwScaffoldHue":0.44,"BwScaffoldItems":false,"BwScaffoldMouse":false,"BwScaffoldSat":1,"BwScaffoldTower":true,"BwScaffoldTowerMode":"Jump","BwScaffoldVal":0,"BwScaffoldVisual":false,"BwSetEmote":false,"BwSetEmoteEmote":"2 Year Anniversary Baker","BwShaders":false,"BwShadersMode":"Roblox","BwShadersMoonCycle":"Auto","BwShadersQuality":"High","BwShadersTime":"Day","BwShadersWeather":"Clear","BwSilentAim":false,"BwSilentAimBlacklist":"telepearl","BwSilentAimFOVColorAlpha":0.5,"BwSilentAimFOVColorHue":0.44,"BwSilentAimFOVColorSat":0,"BwSilentAimFOVColorVal":1,"BwSilentAimFOVFilled":false,"BwSilentAimFOVThickness":1,"BwSilentAimFov":1000,"BwSilentAimHeadHigh":0,"BwSilentAimHeadLow":0,"BwSilentAimHitHigh":100,"BwSilentAimHitLow":100,"BwSilentAimInvisible":false,"BwSilentAimKit":true,"BwSilentAimLeadH":1,"BwSilentAimLeadV":1,"BwSilentAimMilo":true,"BwSilentAimMode":"Distance","BwSilentAimNpcs":false,"BwSilentAimOther":true,"BwSilentAimPart":"Root","BwSilentAimPlayers":true,"BwSilentAimPots":true,"BwSilentAimRange":1000,"BwSilentAimServerSideOnly":false,"BwSilentAimShowFOV":false,"BwSilentAimTargetPriority":"Players","BwSilentAimWalls":true,"BwSilentAuraAimDirectionColorAlpha":1,"BwSilentAuraAimDirectionColorHue":0.44,"BwSilentAuraAimDirectionColorSat":1,"BwSilentAuraAimDirectionColorVal":1,"BwSilentAuraPerfectSwing":true,"BwSilentAuraTargetArea":"Center","BwSkinChanger":false,"BwSkinChangerApple":"None","BwSkinChangerAxe":"None","BwSkinChangerBee":"None","BwSkinChangerBeeNet":"None","BwSkinChangerBeehive":"None","BwSkinChangerBeehiveGrenade":"None","BwSkinChangerBow":"None","BwSkinChangerCameraTurret":"None","BwSkinChangerCannon":"None","BwSkinChangerClusterBomb":"None","BwSkinChangerCritStar":"None","BwSkinChangerCrossbow":"None","BwSkinChangerDao":"None","BwSkinChangerDefenseScanner":"None","BwSkinChangerDrawbridge":"None","BwSkinChangerDrone":"None","BwSkinChangerExplosiveTrap":"None","BwSkinChangerFishingRod":"None","BwSkinChangerFrostCrystal":"None","BwSkinChangerFrostedSnowball":"None","BwSkinChangerFrostyHammer":"None","BwSkinChangerGoldenApple":"None","BwSkinChangerGuitar":"None","BwSkinChangerGumdropBouncePad":"None","BwSkinChangerGunBlade":"None","BwSkinChangerHammer":"None","BwSkinChangerHarpoon":"None","BwSkinChangerHeadhunter":"None","BwSkinChangerIceSword":"None","BwSkinChangerInfernalSaber":"None","BwSkinChangerInfernalShield":"None","BwSkinChangerJadeHammer":"None","BwSkinChangerLasso":"None","BwSkinChangerLightSword":"None","BwSkinChangerMinerPickaxe":"None","BwSkinChangerNecromancerStaff":"None","BwSkinChangerNoctiumBlade":"None","BwSkinChangerOilSpitter":"None","BwSkinChangerOwlOrb":"None","BwSkinChangerPickaxe":"None","BwSkinChangerPie":"None","BwSkinChangerRageblade":"None","BwSkinChangerRaven":"None","BwSkinChangerScaffold":"None","BwSkinChangerSnapTrap":"None","BwSkinChangerSoulvineFlower":"None","BwSkinChangerSpirit":"None","BwSkinChangerSpiritDagger":"None","BwSkinChangerSpiritLantern":"None","BwSkinChangerSpiritStaff":"None","BwSkinChangerSword":"None","BwSkinChangerTablet":"None","BwSkinChangerTearbloomFlower":"None","BwSkinChangerTinkerWeapon":"None","BwSkinChangerVacuum":"None","BwSkinChangerVenomTrap":"None","BwSkinChangerVitalityStar":"None","BwSkinChangerWarlockStaff":"None","BwSkinChangerWarriorArmor":"None","BwSkinChangerWizardStaff":"None","BwSpeed":false,"BwSpeedAlwaysJump":false,"BwSpeedAuto":true,"BwSpeedBoost":false,"BwSpeedExtra":10,"BwSpeedJump":false,"BwSpeedMode":"Blatant","BwSpeedValue":23,"BwSpeedWall":true,"BwSpeedmeter":false,"BwSpider":false,"BwSpiderClimb":false,"BwSpiderMode":"Velocity","BwSpiderSpeed":30,"BwSprint":true,"BwStaffChat":true,"BwStaffClan":true,"BwStaffDetector":true,"BwStaffDetectorCompact":true,"BwStaffDetectorProfile":"default","BwStaffGroup":true,"BwStaffMode":"Notify","BwStaffUsers":false,"BwStaffViewer":false,"BwStorageESPShowAmount":false,"BwStorageEsp":true,"BwStorageEspAlpha":0.5,"BwStorageEspBackground":true,"BwStorageEspHue":0.44,"BwStorageEspItems":"","BwStorageEspSat":1,"BwStorageEspVal":0,"BwStunDisabler":false,"BwStunDizzy":true,"BwStunEffects":true,"BwStunFear":true,"BwStunLandmines":true,"BwStunLasso":true,"BwStunLassoChance":100,"BwStunLassoTargeting":false,"BwStunPortals":false,"BwStunTeleport":false,"BwStunTraps":true,"BwStunVignettes":true,"BwTimeChanger":false,"BwTimeChangerTime":12,"BwTrigger":false,"BwTriggerAfk":false,"BwTriggerAngle":0,"BwTriggerBotGUICheck":false,"BwTriggerBoxSpeed":0.9,"BwTriggerBoxStyle":"Bounce","BwTriggerColorAlpha":0.5,"BwTriggerColorHue":0.6,"BwTriggerColorSat":1,"BwTriggerColorVal":1,"BwTriggerContinue":false,"BwTriggerContinueTime":0.4,"BwTriggerCpsMax":9,"BwTriggerCpsMin":8,"BwTriggerFirstHit":false,"BwTriggerInvisible":false,"BwTriggerItems":true,"BwTriggerMouse":false,"BwTriggerNpcs":true,"BwTriggerPlayers":true,"BwTriggerRange":18,"BwTriggerRegion":true,"BwTriggerShow":false,"BwTriggerTargetPriority":"Players","BwTriggerWalls":true,"BwVelocity":true,"BwVelocityAfk":false,"BwVelocityAfkTime":10,"BwVelocityChanceMax":80,"BwVelocityChanceMin":60,"BwVelocityHorizontal":90,"BwVelocityInvisible":true,"BwVelocityNpcs":false,"BwVelocityPlayers":true,"BwVelocityTargetPriority":"Players","BwVelocityTargeting":true,"BwVelocityVertical":100,"BwVelocityWalls":false,"BwViewModel":false,"BwViewModelDepth":0.8,"BwViewModelFillAlpha":0.5,"BwViewModelFillHue":0.44,"BwViewModelFillSat":0,"BwViewModelFillVal":1,"BwViewModelHorizontal":0.8,"BwViewModelNoBob":true,"BwViewModelOutlineAlpha":1,"BwViewModelOutlineHue":0.44,"BwViewModelOutlineSat":1,"BwViewModelOutlineVal":0,"BwViewModelRotX":0,"BwViewModelRotY":0,"BwViewModelRotZ":0,"BwViewModelSize":1,"BwViewModelVertical":-0.2,"BwViewModelVisuals":false,"BwVoidDrop":false,"BwVoidDropOwl":true,"BwVoidDropPearl":false,"BwVoidDropReset":false,"BwWinEffect":false,"BwWinEffectName":"Angel Wings"}]==],
				["SS"] = [==[{"BwAim":true,"BwAimAngle":35,"BwAimArea":"Closest","BwAimAssistAimPerspective":"First person","BwAimAssistLimitToItems":true,"BwAimBlockBreak":false,"BwAimClick":true,"BwAimDistance":14,"BwAimInvisible":true,"BwAimMode":"Simple","BwAimMouse":false,"BwAimNpcs":false,"BwAimPlayers":true,"BwAimProjectileRange":200,"BwAimProjectiles":true,"BwAimShake":12,"BwAimSmooth":6,"BwAimSpeedMax":3,"BwAimSpeedMin":2,"BwAimStrafe":false,"BwAimTarget":"Angle","BwAimTargetPriority":"Players","BwAimWalls":true,"BwAntiAfk":false,"BwAntiFall":false,"BwAntiFallMaterial":"ForceField","BwAntiFallMode":"Normal","BwAntiFallShowAlpha":0.5,"BwAntiFallShowHue":0.44,"BwAntiFallShowSat":1,"BwAntiFallShowVal":1,"BwAntiSuffocate":false,"BwAntiVoidFlag":false,"BwArmorSwitch":false,"BwArmorSwitchInvisible":true,"BwArmorSwitchMode":"Toggle","BwArmorSwitchNpcs":true,"BwArmorSwitchPlayers":true,"BwArmorSwitchRange":30,"BwArmorSwitchTargetPriority":"Players","BwArmorSwitchWalls":true,"BwAura":false,"BwAuraAimSpeed":6,"BwAuraAirMax":100,"BwAuraAirMin":100,"BwAuraAngle":180,"BwAuraAttackAlpha":0.5,"BwAuraAttackHue":0.44,"BwAuraAttackSat":1,"BwAuraAttackVal":1,"BwAuraDynamic":true,"BwAuraExtra":3,"BwAuraInvisible":true,"BwAuraItems":false,"BwAuraMouse":false,"BwAuraNpcs":true,"BwAuraPlayers":true,"BwAuraShow":true,"BwAuraSilent":true,"BwAuraSwing":0.42,"BwAuraSwingOnly":false,"BwAuraTarget":"Health","BwAuraTargetAlpha":0.5,"BwAuraTargetHue":1,"BwAuraTargetPriority":"Players","BwAuraTargetSat":1,"BwAuraTargetVal":1,"BwAuraWalls":true,"BwAutoAgniInvisible":true,"BwAutoAgniNpcs":true,"BwAutoAgniPlayers":true,"BwAutoAgniTargetPriority":"Players","BwAutoAgniWalls":true,"BwAutoBuy":false,"BwAutoBuyArmor":true,"BwAutoBuyAxe":false,"BwAutoBuyBuyBreakSpeed":false,"BwAutoBuyBuyDamage":true,"BwAutoBuyBuyDiamondGen":false,"BwAutoBuyBuyProtection":true,"BwAutoBuyBuyTeamGen":false,"BwAutoBuyGui":false,"BwAutoBuyItems":"","BwAutoBuyOnlyBedwars":true,"BwAutoBuyPickaxe":false,"BwAutoBuySmart":true,"BwAutoBuySword":false,"BwAutoBuyUpgrades":true,"BwAutoConsume":false,"BwAutoConsumeApple":true,"BwAutoConsumeHealth":70,"BwAutoConsumeMushrooms":false,"BwAutoConsumeShield":true,"BwAutoConsumeSpeed":true,"BwAutoDavey":false,"BwAutoDaveyBreak":true,"BwAutoDaveyItems":false,"BwAutoDaveyJump":false,"BwAutoDaveyLegit":false,"BwAutoFish":false,"BwAutoFishBlacklist":"iron","BwAutoFishCast":false,"BwAutoFishCastHigh":1.2,"BwAutoFishCastLow":0.3,"BwAutoFishClicksHigh":13,"BwAutoFishClicksLow":8,"BwAutoFishDelayHigh":0.9,"BwAutoFishDelayLow":0.1,"BwAutoFishGui":false,"BwAutoFishMinigame":true,"BwAutoFishMode":"Instant","BwAutoFishReactHigh":0.19,"BwAutoFishReactLow":0.06,"BwAutoFishShow":false,"BwAutoHotbar":false,"BwAutoHotbarClear":false,"BwAutoHotbarMode":"Toggle","BwAutoPearl":false,"BwAutoPearlBack":true,"BwAutoPearlBackHigh":0.2,"BwAutoPearlBackLow":0.1,"BwAutoPearlCheck":true,"BwAutoPearlHeld":false,"BwAutoPearlLegit":true,"BwAutoPearlWait":false,"BwAutoQueue":false,"BwAutoQueueDelay":0,"BwAutoQueueRandom":false,"BwAutoShoot":false,"BwAutoShootChargeHigh":0.75,"BwAutoShootChargeLow":0.25,"BwAutoShootInvisible":true,"BwAutoShootNpcs":false,"BwAutoShootPlayers":true,"BwAutoShootProjectiles":"arrow, snowball","BwAutoShootRateHigh":0.12,"BwAutoShootRateLow":0.05,"BwAutoShootSwitchHigh":0.04,"BwAutoShootSwitchLow":0.02,"BwAutoShootTargetPriority":"Players","BwAutoShootWalls":true,"BwAutoSophiaInvisible":true,"BwAutoSophiaNpcs":false,"BwAutoSophiaPlayers":true,"BwAutoSophiaTargetPriority":"Players","BwAutoSophiaWalls":true,"BwAutoSteal":false,"BwAutoStealDelay":0,"BwAutoStealGui":false,"BwAutoStealRange":18,"BwAutoTool":true,"BwAutoToolBack":false,"BwAutoToolDelayMax":0.16,"BwAutoToolDelayMin":0.06,"BwAutoToolMode":"Look","BwBedAlarm":false,"BwBedAlarmHighlight":true,"BwBedAlarmPearl":true,"BwBedAlarmRange":70,"BwBedAlarmVolume":1.4,"BwBedAssist":false,"BwBedAssistAngle":60,"BwBedAssistBed":true,"BwBedAssistMine":true,"BwBedAssistMode":"Camera","BwBedAssistRange":18,"BwBedAssistShake":3,"BwBedAssistSpeed":7,"BwBedAssistTools":true,"BwBedBreakEffect":false,"BwBedBreakEffectName":"Bat-Splode","BwBedESPColorAlpha":1,"BwBedESPColorHue":0.44,"BwBedESPColorSat":1,"BwBedESPColorVal":1,"BwBedEsp":false,"BwBedEspBackground":false,"BwBedEspBar":false,"BwBedEspBox":true,"BwBedEspDistanceCheck":false,"BwBedEspHideOwn":true,"BwBedEspMaxDistance":256,"BwBedEspName":false,"BwBedEspTeamColor":true,"BwBedPlates":false,"BwBedPlatesBackground":true,"BwBedPlatesBackgroundColorAlpha":0.5,"BwBedPlatesBackgroundColorHue":0.44,"BwBedPlatesBackgroundColorSat":1,"BwBedPlatesBackgroundColorVal":0,"BwBedPlatesCountAlpha":1,"BwBedPlatesCountHue":0.44,"BwBedPlatesCountSat":0,"BwBedPlatesCountVal":1,"BwBedPlatesLayers":true,"BwBedProtector":false,"BwBedProtectorBlacklist":"siege_tnt, tnt","BwBedProtectorLayers":2,"BwBedProtectorRange":15,"BwBedProtectorSwitch":false,"BwBedProtectorTrigger":"Toggle","BwBedProtectorWool":false,"BwBlockIn":false,"BwBlockInBedCheck":false,"BwBlockInBlacklist":"cannon, siege_tnt, tnt","BwBlockInCenter":true,"BwBlockInMode":"On bind","BwBlockInPatch":false,"BwBlockInPlacement":"Legit","BwBlockInPlacementSpeed":12,"BwBlockInPriority":"Lowest cost","BwBlockInReturn":true,"BwBlockInSwitch":true,"BwBlockInWool":false,"BwCannon":false,"BwCannonSpeed":200,"BwChams":false,"BwChamsFillAlpha":0.7,"BwChamsFillColorAlpha":1,"BwChamsFillColorHue":0.44,"BwChamsFillColorSat":1,"BwChamsFillColorVal":1,"BwChamsHideWalled":false,"BwChamsInvisible":false,"BwChamsNpcs":false,"BwChamsOutlineAlpha":0.5,"BwChamsOutlineColorAlpha":1,"BwChamsOutlineColorHue":0.44,"BwChamsOutlineColorSat":0,"BwChamsOutlineColorVal":1,"BwChamsPlayers":true,"BwChamsStyle":"Highlight","BwChamsWalls":true,"BwCheatAntiFall":true,"BwCheatDetector":false,"BwCheatDetectorChestSteal":true,"BwCheatDetectorFastBreak":true,"BwCheatDetectorKillaura":true,"BwCheatDetectorReach":true,"BwCheatDetectorScaffold":true,"BwCheatFly":true,"BwCheatSpeed":true,"BwCheatStrictness":"Lenient","BwChestSplit":false,"BwChestSplitDelay":0.5,"BwChestSplitEnemy":true,"BwChestSplitItems":"diamond, emerald","BwChestSplitMinimum":1,"BwChestSplitRange":18,"BwChestSteal":false,"BwChestStealAnimTime":0.08,"BwChestStealAnimate":true,"BwChestStealFillAlpha":0.25,"BwChestStealFillHue":0.44,"BwChestStealFillSat":0,"BwChestStealFillVal":1,"BwChestStealGui":false,"BwChestStealLegit":false,"BwChestStealOutlineAlpha":1,"BwChestStealOutlineHue":0.44,"BwChestStealOutlineSat":0,"BwChestStealOutlineVal":1,"BwChestStealRange":18,"BwChestStealShow":false,"BwChestStealSkywars":true,"BwClicker":true,"BwClickerPlace":true,"BwClickerPlaceMax":12,"BwClickerPlaceMin":8,"BwClickerShop":false,"BwClickerSwingMax":9,"BwClickerSwingMin":7,"BwClickerWool":false,"BwClock":false,"BwClockBack":true,"BwClockBackAlpha":0.4,"BwClockBackHue":0.833,"BwClockBackSat":0.038,"BwClockBackVal":0.102,"BwClockDate":true,"BwClockType":"Analog","BwClutch":false,"BwClutchBlocks":3,"BwClutchCount":false,"BwClutchFail":0,"BwClutchFar":true,"BwClutchHeld":false,"BwClutchLethal":true,"BwClutchLimit":true,"BwClutchMax":5,"BwClutchMove":5,"BwClutchOnVoid":false,"BwClutchResetDelay":6,"BwClutchReturn":false,"BwClutchSilent":true,"BwClutchSpeed":20,"BwClutchStairs":false,"BwCompass":false,"BwCompassBack":true,"BwCompassBackAlpha":0.4,"BwCompassBackHue":0.833,"BwCompassBackSat":0.038,"BwCompassBackVal":0.102,"BwCoords":false,"BwCoordsBack":true,"BwCoordsBackAlpha":0.4,"BwCoordsBackHue":0.833,"BwCoordsBackSat":0.038,"BwCoordsBackVal":0.102,"BwCoordsType":"Horizontal","BwCropESPTextColorAlpha":1,"BwCropESPTextColorHue":0.44,"BwCropESPTextColorSat":1,"BwCropESPTextColorVal":1,"BwCropEsp":false,"BwCropEspAlpha":0.5,"BwCropEspScale":1,"BwCrossHair":false,"BwCrossHairMode":"Custom","BwDamageIndicator":false,"BwDamageIndicatorAlpha":1,"BwDamageIndicatorHold":0,"BwDamageIndicatorHue":0,"BwDamageIndicatorOutline":false,"BwDamageIndicatorSat":1,"BwDamageIndicatorSize":32,"BwDamageIndicatorVal":1,"BwDaveyAim":false,"BwDaveyAimFrom":"Mouse","BwDaveyAimKit":true,"BwDaveyAimLaunch":true,"BwDaveyAimMode":"Blatant","BwDaveyAimPlace":true,"BwDaveyAimRange":10,"BwDaveyAimShow":true,"BwDaveyAimSwitch":true,"BwDeviceSpoofer":false,"BwDeviceSpooferDevice":"Mobile","BwESPShowBackground":false,"BwEsp":false,"BwEspBox":true,"BwEspBoxAlpha":1,"BwEspBoxHue":0.44,"BwEspBoxSat":1,"BwEspBoxVal":1,"BwEspDisplayName":true,"BwEspDistanceCheck":false,"BwEspFilled":false,"BwEspHealthBar":true,"BwEspInvisible":false,"BwEspMaxDistance":256,"BwEspMode":"2D","BwEspName":false,"BwEspNpcs":false,"BwEspPlayers":true,"BwEspWalls":false,"BwFFlagEditor":false,"BwFFlags":"","BwFastBreak":false,"BwFastBreakBed":false,"BwFastBreakHive":false,"BwFastBreakList":"","BwFastBreakSpeed":0.25,"BwFastBreakUseList":false,"BwFastConsume":false,"BwFastConsumeTicks":0,"BwFly":false,"BwFlyBar":true,"BwFlyPopBalloons":true,"BwFlySpeed":23,"BwFlyTpDown":true,"BwFlyVertical":50,"BwFlyWall":true,"BwFov":false,"BwFovValue":30,"BwFps":false,"BwFpsAccessories":false,"BwFpsBooster":false,"BwFpsClouds":true,"BwFpsCompat":true,"BwFpsCosmetics":true,"BwFpsExplosions":true,"BwFpsFont":"Vape","BwFpsFreeze":false,"BwFpsKillEffects":true,"BwFpsLights":true,"BwFpsNametags":true,"BwFpsParticles":true,"BwFpsPost":true,"BwFpsQuality":true,"BwFpsReflections":true,"BwFpsShadows":true,"BwFpsUnlocker":false,"BwFpsVisualizer":true,"BwFpsWater":true,"BwFreecam":false,"BwFreecamSpeed":50,"BwHighJump":false,"BwHighJumpMode":"Impulse","BwHighJumpOnce":true,"BwHighJumpVelocity":50,"BwHitBoxes":false,"BwHitBoxesExpand":14.4,"BwHitBoxesMode":"Sword","BwHitColor":false,"BwHitColorAlpha":0.4,"BwHitColorHue":0.44,"BwHitColorSat":1,"BwHitColorVal":1,"BwHitFix":false,"BwHitreg":false,"BwHitregRate":35,"BwInfFly":false,"BwInfFlyDistance":true,"BwInfFlySpeed":50,"BwInfJump":false,"BwInfJumpMode":"Velocity","BwInfJumpTpDown":false,"BwItemEsp":false,"BwItemEspAllowed":"","BwItemEspBoxes":false,"BwItemEspDistance":false,"BwItemEspHives":false,"BwItemEspPots":false,"BwItemEspScale":1,"BwItemEspTraps":false,"BwKeepSprint":false,"BwKeystrokes":false,"BwKeystrokesCpsOnly":false,"BwKeystrokesMouse":"Button","BwKeystrokesSpace":true,"BwKeystrokesStyle":"Keyboard","BwKillaura":false,"BwKillauraAfk":false,"BwKillauraAirMax":100,"BwKillauraAirMin":100,"BwKillauraAngle":360,"BwKillauraAnim":false,"BwKillauraAnimMode":"Normal","BwKillauraAnimSpeed":1,"BwKillauraAttack":18.1,"BwKillauraAttackColorAlpha":0.5,"BwKillauraAttackColorHue":0.44,"BwKillauraAttackColorSat":1,"BwKillauraAttackColorVal":1,"BwKillauraAttackable":false,"BwKillauraBeginAlpha":1,"BwKillauraBeginHue":0.44,"BwKillauraBeginSat":1,"BwKillauraBeginVal":1,"BwKillauraBoxEnd":1.4,"BwKillauraBoxStart":0.9,"BwKillauraBoxStyle":"Bounce","BwKillauraContinueHigh":0,"BwKillauraContinueLow":0,"BwKillauraEndAlpha":1,"BwKillauraEndHue":0.44,"BwKillauraEndSat":1,"BwKillauraEndVal":1,"BwKillauraFace":false,"BwKillauraFast":false,"BwKillauraFireRate":0.05,"BwKillauraGui":false,"BwKillauraInvisible":true,"BwKillauraItems":false,"BwKillauraLasso":false,"BwKillauraLegitSwitch":false,"BwKillauraMouse":false,"BwKillauraNazar":false,"BwKillauraNoSwing":false,"BwKillauraNoTween":false,"BwKillauraNpcs":true,"BwKillauraParticles":false,"BwKillauraPlayers":true,"BwKillauraProjectiles":"arrow, snowball","BwKillauraShow":false,"BwKillauraSize":0.2,"BwKillauraSophia":false,"BwKillauraSpeed":0,"BwKillauraSwing":28,"BwKillauraSwingMax":0.11,"BwKillauraSwingMin":0.11,"BwKillauraSwingOnly":false,"BwKillauraTarget":"Damage","BwKillauraTargetColorAlpha":0.5,"BwKillauraTargetColorHue":0.6,"BwKillauraTargetColorSat":1,"BwKillauraTargetColorVal":1,"BwKillauraTargetPriority":"Players","BwKillauraTexture":"","BwKillauraUmeko":false,"BwKillauraWalls":true,"BwKillauraWhim":false,"BwKitAbaddon":false,"BwKitAbaddonDelay":1.5,"BwKitAbaddonHives":3,"BwKitAbaddonRange":40,"BwKitAdetunde":false,"BwKitAdetundeGui":false,"BwKitAdetundeLast":"None","BwKitAdetundeShield":true,"BwKitAdetundeSpeed":true,"BwKitAdetundeStrength":true,"BwKitAgni":false,"BwKitAgniEscape":true,"BwKitAgniHealth":35,"BwKitAgniRange":20,"BwKitAgniVoid":true,"BwKitArachne":false,"BwKitArachneCount":1,"BwKitArachneRange":30,"BwKitBeeCollect":true,"BwKitBeeDelay":0.1,"BwKitBeeDeposit":false,"BwKitBeeDepositDelay":0.1,"BwKitBeeDepositRange":14,"BwKitBeeHeld":false,"BwKitBeeRange":20,"BwKitBeeSwitch":true,"BwKitBeekeeper":false,"BwKitBounty":false,"BwKitBountyDelay":0.5,"BwKitBountyRange":250,"BwKitBountyReroll":false,"BwKitBountyTrack":true,"BwKitBuilder":false,"BwKitBuilderAnimation":true,"BwKitBuilderBed":false,"BwKitBuilderBlacklist":"cannon, wool","BwKitBuilderHeld":true,"BwKitCaitlyn":false,"BwKitCaitlynDrop":false,"BwKitCaitlynHealth":30,"BwKitCaitlynMode":"On Hit","BwKitCaitlynPriority":false,"BwKitCaitlynRange":50,"BwKitCaitlynSort":"Damage","BwKitCard":false,"BwKitCardDelay":0.4,"BwKitCardRange":60,"BwKitCogsworth":false,"BwKitCogsworthClock":true,"BwKitCogsworthClockRange":25,"BwKitCogsworthCollect":true,"BwKitCogsworthDelay":0.3,"BwKitCogsworthInvisible":true,"BwKitCogsworthNpcs":true,"BwKitCogsworthPlayers":true,"BwKitCogsworthRange":250,"BwKitCogsworthSteal":false,"BwKitCogsworthTargetPriority":"Players","BwKitCogsworthWalls":true,"BwKitConqueror":false,"BwKitConquerorBanner":"Fire","BwKitConquerorCooldown":30,"BwKitConquerorInvisible":true,"BwKitConquerorLegit":false,"BwKitConquerorNpcs":false,"BwKitConquerorPlayers":true,"BwKitConquerorRange":30,"BwKitConquerorSwitch":0.08,"BwKitConquerorTargetPriority":"Players","BwKitConquerorWalls":true,"BwKitConquerorWhen":"On attack","BwKitCrocowolf":false,"BwKitCrocowolfCount":1,"BwKitCrocowolfRange":30,"BwKitCyber":false,"BwKitCyberHeld":false,"BwKitCyberList":"emerald, diamond","BwKitCyberMode":"Player","BwKitCyberShow":true,"BwKitCyberSplit":true,"BwKitCyberTargets":false,"BwKitDisplay":false,"BwKitDisplayPrevious":true,"BwKitDragonSword":false,"BwKitDragonSwordCount":1,"BwKitDragonSwordRange":25,"BwKitDrill":false,"BwKitDrillAttack":true,"BwKitDrillAttackDelay":0.3,"BwKitDrillCollect":true,"BwKitDrillCollectDelay":0.5,"BwKitDrillInvisible":true,"BwKitDrillLegit":true,"BwKitDrillNotify":false,"BwKitDrillNpcs":false,"BwKitDrillPlayers":true,"BwKitDrillRange":10,"BwKitDrillSort":"Distance","BwKitDrillTargetPriority":"Players","BwKitDrillWalls":true,"BwKitElder":false,"BwKitElderAnimation":true,"BwKitElderDelay":0.2,"BwKitElderRange":12,"BwKitElderStreamer":false,"BwKitEldric":false,"BwKitEldricAlly":70,"BwKitEldricHeal":true,"BwKitEldricInvisible":true,"BwKitEldricNpcs":false,"BwKitEldricPlayers":true,"BwKitEldricPriority":"Enemies","BwKitEldricRange":24,"BwKitEldricTargetPriority":"Players","BwKitEldricWalls":true,"BwKitElektra":false,"BwKitElektraFace":true,"BwKitElektraInvisible":true,"BwKitElektraNpcs":true,"BwKitElektraPlayers":true,"BwKitElektraRange":25,"BwKitElektraTargetPriority":"Players","BwKitElektraWalls":true,"BwKitEmber":false,"BwKitEmberDelay":0.1,"BwKitEmberHeld":false,"BwKitEmberInvisible":true,"BwKitEmberNpcs":false,"BwKitEmberPlayers":true,"BwKitEmberRange":22,"BwKitEmberTargetPriority":"Players","BwKitEmberWalls":true,"BwKitEsp":false,"BwKitEspScale":1,"BwKitEvelynn":false,"BwKitEvelynnDelay":0.1,"BwKitEvelynnEnemy":false,"BwKitEvelynnRange":60,"BwKitExtender":false,"BwKitExtenderCheck":true,"BwKitExtenderJade":false,"BwKitExtenderJadeX":2,"BwKitExtenderPounce":false,"BwKitExtenderPounceX":2,"BwKitExtenderRegent":false,"BwKitExtenderRegentX":2,"BwKitExtenderSummon":false,"BwKitExtenderSummonRange":75,"BwKitExtenderWallKick":false,"BwKitExtenderWallKickX":2,"BwKitExtenderXurot":false,"BwKitExtenderXurotX":2,"BwKitExtenderYuzi":false,"BwKitExtenderYuziX":2,"BwKitFarmer":false,"BwKitFarmerCollect":true,"BwKitFarmerDelay":0.15,"BwKitFarmerHarvest":true,"BwKitFarmerRange":25,"BwKitFlora":false,"BwKitFloraFall":20,"BwKitFloraGround":40,"BwKitFloraMode":"Void","BwKitFreiya":false,"BwKitFreiyaDelay":0,"BwKitFreiyaRange":40,"BwKitFreiyaStacks":3,"BwKitGingerBreak":true,"BwKitGingerBreakDelay":0.05,"BwKitGingerJump":false,"BwKitGingerLegit":false,"BwKitGingerOwn":true,"BwKitGingerPlace":true,"BwKitGingerPlaceDelay":0,"BwKitGingerRange":30,"BwKitGingerSuccess":true,"BwKitGingerbread":false,"BwKitGrim":false,"BwKitGrimDelay":0.1,"BwKitGrimHealth":25,"BwKitGrimRange":12,"BwKitGrove":false,"BwKitGroveDelay":3,"BwKitHannah":false,"BwKitHannahAura":false,"BwKitHannahInvisible":true,"BwKitHannahNpcs":false,"BwKitHannahPlayers":true,"BwKitHannahRange":30,"BwKitHannahSort":"Health","BwKitHannahTargetPriority":"Players","BwKitHannahWalls":true,"BwKitHephaestus":false,"BwKitHephaestusSummon":false,"BwKitJade":false,"BwKitJadeFall":10,"BwKitJadeHeight":15,"BwKitJadeHeld":false,"BwKitJadeLegit":false,"BwKitJadeSwitch":0.05,"BwKitKaida":false,"BwKitKaidaAt":"Target","BwKitKaidaAttack":32,"BwKitKaidaCharge":100,"BwKitKaidaDuring":true,"BwKitKaidaGui":false,"BwKitKaidaHeld":false,"BwKitKaidaInvisible":true,"BwKitKaidaMouse":false,"BwKitKaidaNpcs":false,"BwKitKaidaPlayers":true,"BwKitKaidaSort":"Distance","BwKitKaidaSummon":false,"BwKitKaidaSummonRange":45,"BwKitKaidaSwing":32,"BwKitKaidaTargetPriority":"Players","BwKitKaidaWalls":true,"BwKitKaliyah":false,"BwKitKaliyahDelay":0.1,"BwKitKaliyahNoSlow":true,"BwKitKaliyahRange":18,"BwKitKaliyahStacks":1,"BwKitKrystal":false,"BwKitLani":false,"BwKitLaniDelay":5,"BwKitLaniEnemy":"","BwKitLaniEnemyUse":false,"BwKitLaniPlayer":"","BwKitLasso":false,"BwKitLassoInvisible":true,"BwKitLassoNpcs":false,"BwKitLassoPlayers":true,"BwKitLassoRange":22,"BwKitLassoRateHigh":0.12,"BwKitLassoRateLow":0.05,"BwKitLassoSwitch":0.02,"BwKitLassoTargetPriority":"Players","BwKitLassoWalls":true,"BwKitLumen":false,"BwKitLumenDelay":0.1,"BwKitLumenFull":true,"BwKitLumenInvisible":true,"BwKitLumenNpcs":false,"BwKitLumenPlayers":true,"BwKitLumenRange":60,"BwKitLumenTargetPriority":"Players","BwKitLumenWalls":true,"BwKitMarina":false,"BwKitMarinaRange":50,"BwKitMarrow":false,"BwKitMarrowHealth":45,"BwKitMarrowInvisible":true,"BwKitMarrowMode":"Both","BwKitMarrowNpcs":true,"BwKitMarrowPlayers":true,"BwKitMarrowRange":12,"BwKitMarrowTargetPriority":"Players","BwKitMarrowWalls":true,"BwKitMartin":false,"BwKitMartinDelay":0,"BwKitMartinInvisible":true,"BwKitMartinNpcs":false,"BwKitMartinPlayers":true,"BwKitMartinRange":22,"BwKitMartinTargetPriority":"Players","BwKitMartinWalls":true,"BwKitMelody":false,"BwKitMelodyBack":true,"BwKitMelodyHotbar":false,"BwKitMelodyRange":51,"BwKitMelodySelf":true,"BwKitMelodyTeam":true,"BwKitMetal":false,"BwKitMetalAnimation":true,"BwKitMetalDelay":0.2,"BwKitMetalHeld":false,"BwKitMetalRange":8,"BwKitMetalStreamer":false,"BwKitMiner":false,"BwKitMushroom":false,"BwKitMushroomDelay":0.5,"BwKitMushroomIngredient":"Mushrooms","BwKitNahila":false,"BwKitNahilaHealth":60,"BwKitNahilaRange":25,"BwKitNahilaTeam":true,"BwKitNazar":false,"BwKitNazarConsume":true,"BwKitNazarEmpower":true,"BwKitNazarForce":35,"BwKitNazarHealth":70,"BwKitNazarRange":25,"BwKitNoelle":false,"BwKitNoelleFrosty":"","BwKitNoelleHeal":"","BwKitNoelleHeld":false,"BwKitNoelleNotify":false,"BwKitNoelleSticky":"","BwKitNoelleVoid":"","BwKitNyx":false,"BwKitNyxInvisible":true,"BwKitNyxNpcs":false,"BwKitNyxPlayers":true,"BwKitNyxTargetPriority":"Players","BwKitNyxWalls":true,"BwKitPyro":false,"BwKitPyroDelay":0.1,"BwKitPyroheat":true,"BwKitPyropower":true,"BwKitPyrorange":true,"BwKitRagnar":false,"BwKitRamil":false,"BwKitRamilInvisible":true,"BwKitRamilMoving":false,"BwKitRamilNpcs":false,"BwKitRamilPlayers":true,"BwKitRamilRange":25,"BwKitRamilSort":"Damage","BwKitRamilTargetPriority":"Players","BwKitRamilTornado":25,"BwKitRamilWalls":true,"BwKitRegent":false,"BwKitRegentFall":10,"BwKitRegentHeight":15,"BwKitRegentHeld":false,"BwKitRegentLegit":false,"BwKitRegentSwitch":0.05,"BwKitSheep":false,"BwKitSheepDelay":0.1,"BwKitSheepInfinite":false,"BwKitSheepRange":20,"BwKitShielder":false,"BwKitShielderCount":1,"BwKitShielderDelay":2,"BwKitShielderRange":25,"BwKitSigrid":false,"BwKitSigridCharge":false,"BwKitSigridChargeRange":20,"BwKitSigridCombat":false,"BwKitSigridInvisible":true,"BwKitSigridNpcs":true,"BwKitSigridPlayers":true,"BwKitSigridRange":40,"BwKitSigridTargetPriority":"Players","BwKitSigridWalls":true,"BwKitSilas":false,"BwKitSilasRange":30,"BwKitSilasShield":true,"BwKitSilasSwap":true,"BwKitSkoll":false,"BwKitSkollAim":true,"BwKitSkollDetonate":true,"BwKitSkollHealth":30,"BwKitSkollInvisible":true,"BwKitSkollNpcs":false,"BwKitSkollPlayers":true,"BwKitSkollRange":50,"BwKitSkollSort":"Distance","BwKitSkollTargetPriority":"Players","BwKitSkollWalls":true,"BwKitSkollWhen":"Low health","BwKitSmoke":false,"BwKitSmokeDelay":5,"BwKitSmokeHealth":50,"BwKitSmokeRange":25,"BwKitSophia":false,"BwKitSophiaRange":22,"BwKitSophiaRateHigh":0.12,"BwKitSophiaRateLow":0.05,"BwKitSophiaSwitch":0.02,"BwKitSpy":false,"BwKitSpyBees":true,"BwKitSpyDetector":true,"BwKitSpyFisher":true,"BwKitStar":false,"BwKitStarAnimation":true,"BwKitStarDelay":0.2,"BwKitStarRange":12,"BwKitStarStreamer":false,"BwKitStyx":false,"BwKitTaliyah":false,"BwKitTaliyahAmount":2,"BwKitTaliyahDiamond":true,"BwKitTaliyahEmerald":true,"BwKitTaliyahIron":true,"BwKitTrap":false,"BwKitTrapAmount":3,"BwKitTrapBack":true,"BwKitTrapBed":"Your bed","BwKitTrapDelay":0.5,"BwKitTrapDetonate":true,"BwKitTrapInvisible":true,"BwKitTrapList":"snap_trap, venom_trap, explosive_trap, invisible_landmine, spike_trap, tesla_trap, grave_trap, lucky_block_trap","BwKitTrapMode":"Bed ring","BwKitTrapNotify":false,"BwKitTrapNpcs":false,"BwKitTrapPlaceRange":30,"BwKitTrapPlayers":true,"BwKitTrapRadius":2,"BwKitTrapTargetPriority":"Players","BwKitTrapType":"Auto","BwKitTrapWalls":false,"BwKitTriton":false,"BwKitTritonBack":true,"BwKitTritonBackHigh":0.2,"BwKitTritonBackLow":0.1,"BwKitTritonHeld":false,"BwKitTritonLegit":true,"BwKitTritonSearch":40,"BwKitTritonSpeed":60,"BwKitTrixie":false,"BwKitTrixieHealth":40,"BwKitTrixieInvisible":true,"BwKitTrixieNpcs":true,"BwKitTrixiePlayers":true,"BwKitTrixieRange":40,"BwKitTrixieRewind":true,"BwKitTrixieTargetPriority":"Players","BwKitTrixieWalls":true,"BwKitTrixieWarp":true,"BwKitUma":false,"BwKitUmaAnimation":true,"BwKitUmaAttack":true,"BwKitUmaDiamond":true,"BwKitUmaDrops":true,"BwKitUmaEmerald":true,"BwKitUmaHeal":true,"BwKitUmaHeld":true,"BwKitUmaRange":50,"BwKitUmaSummon":false,"BwKitVanessa":false,"BwKitVoidKnight":false,"BwKitVoidKnightAscend":true,"BwKitVoidKnightEmerald":true,"BwKitVoidKnightIron":true,"BwKitVoidKnightKeep":0,"BwKitVoidKnightRange":30,"BwKitWarden":false,"BwKitWardenRange":25,"BwKitWarrior":false,"BwKitWarriorCount":1,"BwKitWarriorRange":14,"BwKitWhim":false,"BwKitWhimInvisible":true,"BwKitWhimNpcs":false,"BwKitWhimPlayers":true,"BwKitWhimRange":22,"BwKitWhimRateHigh":0.12,"BwKitWhimRateLow":0.05,"BwKitWhimSwitch":0.02,"BwKitWhimTargetPriority":"Players","BwKitWhimWalls":true,"BwKitWhisper":false,"BwKitWhisperAuto":false,"BwKitWhisperCircle":false,"BwKitWhisperCircleAlpha":1,"BwKitWhisperCircleFilled":false,"BwKitWhisperCircleHue":0.44,"BwKitWhisperCircleSat":1,"BwKitWhisperCircleThickness":1,"BwKitWhisperCircleVal":1,"BwKitWhisperFly":true,"BwKitWhisperFov":150,"BwKitWhisperFovCheck":false,"BwKitWhisperHeal":true,"BwKitWhisperHealth":99,"BwKitWhisperTeammate":"","BwKitXurot":false,"BwKitXurotDelay":0.5,"BwKitXurotRange":120,"BwKitYeti":false,"BwKitYetiCount":1,"BwKitYetiRange":30,"BwKitZeno":false,"BwKitZenoAfk":false,"BwKitZenoDelay":0.5,"BwKitZenoHeld":true,"BwKitZenoInvisible":true,"BwKitZenoNpcs":false,"BwKitZenoPlayers":true,"BwKitZenoRange":35,"BwKitZenoSort":"Damage","BwKitZenoStorm":false,"BwKitZenoStrike":true,"BwKitZenoTargetPriority":"Players","BwKitZenoWalls":true,"BwKitZenoWave":false,"BwKitZenoWaveRange":12,"BwKitZephyr":false,"BwKitZephyrLead":0.15,"BwKitZola":false,"BwKitZolaMode":"On See","BwKitZolaRange":30,"BwKrystal":false,"BwKrystalKit":true,"BwLongJump":false,"BwLongJumpCamera":false,"BwLongJumpSpeed":37,"BwMatchDodge":false,"BwMatchDodgeMode":"Auto","BwMatchDodgePlayers":false,"BwMatchDodgeRank":true,"BwMatchDodgeSkill":true,"BwMatchDodgeTimeout":45,"BwMemory":false,"BwMotionBlur":false,"BwMotionBlurMax":14,"BwMotionBlurMove":2,"BwMotionBlurSmooth":12,"BwNickHider":false,"BwNickHiderHideKit":false,"BwNickHiderLevel":false,"BwNickHiderName":"hidden","BwNickHiderOthers":false,"BwNickHiderTags":false,"BwNoClickDelay":false,"BwNoClickDelayDrill":true,"BwNoClickDelayLock":false,"BwNoFall":false,"BwNoFallDamage":0,"BwNoSlow":false,"BwNuker":false,"BwNukerAngle":60,"BwNukerAnimation":"No Animation","BwNukerBeds":true,"BwNukerBeehive":true,"BwNukerBlocks":"","BwNukerCrosshair":false,"BwNukerCustomBar":true,"BwNukerDelay":0.25,"BwNukerEffects":true,"BwNukerLegit":true,"BwNukerLegitSwitch":false,"BwNukerLuckyBlocks":true,"BwNukerOre":true,"BwNukerOwn":false,"BwNukerPlayerCheck":false,"BwNukerRange":30,"BwNukerRate":60,"BwNukerSort":"Health","BwNukerSwitchHigh":0.3,"BwNukerSwitchLow":0.15,"BwNukerTesla":true,"BwNukerTools":false,"BwPearlAggro":false,"BwPearlAggroBack":true,"BwPearlAggroBackHigh":0.2,"BwPearlAggroBackLow":0.1,"BwPearlAggroCheck":true,"BwPearlAggroCooldown":1,"BwPearlAggroHealth":0,"BwPearlAggroHeld":false,"BwPearlAggroLegit":true,"BwPearlAggroLimit":150,"BwPearlAggroWait":false,"BwPhaseMine":false,"BwPickUp":false,"BwPickUpFeet":false,"BwPickUpRange":10,"BwPing":false,"BwPotionStatus":false,"BwPotionStatusBack":true,"BwPotionStatusBackAlpha":0.5,"BwPotionStatusBackHue":0.44,"BwPotionStatusBackSat":1,"BwPotionStatusBackVal":0,"BwPotionStatusPositive":true,"BwProjAim":false,"BwProjAimBlacklist":"telepearl","BwProjAimCharge":true,"BwProjAimFov":1000,"BwProjAimFovAlpha":1,"BwProjAimFovFilled":false,"BwProjAimFovHue":0.44,"BwProjAimFovSat":1,"BwProjAimFovThickness":1,"BwProjAimFovVal":1,"BwProjAimInvisible":true,"BwProjAimKit":false,"BwProjAimLeadH":1,"BwProjAimLeadV":1,"BwProjAimMilo":true,"BwProjAimNpcs":false,"BwProjAimOther":true,"BwProjAimPart":"Root","BwProjAimPlayers":true,"BwProjAimPots":true,"BwProjAimRange":1000,"BwProjAimShowFov":false,"BwProjAimTargetPriority":"Players","BwProjAimWalls":true,"BwProjAura":false,"BwProjAuraAfk":false,"BwProjAuraDelayMax":0.12,"BwProjAuraDelayMin":0.05,"BwProjAuraInvisible":true,"BwProjAuraKit":false,"BwProjAuraNpcs":false,"BwProjAuraPart":"Root","BwProjAuraPlayers":true,"BwProjAuraProjectiles":"arrow, snowball","BwProjAuraRange":50,"BwProjAuraTargetPriority":"Players","BwProjAuraWalls":true,"BwProjectileAimbotTargetMode":"Distance","BwReach":false,"BwReachAirMax":100,"BwReachAirMin":100,"BwReachAttack":14.9,"BwReachBreak":false,"BwReachBreakRange":30,"BwReachDisplay":false,"BwReachPlace":false,"BwReachPlaceRange":18,"BwReachSword":true,"BwScaffold":false,"BwScaffoldAlpha":1,"BwScaffoldCount":false,"BwScaffoldDiagonal":true,"BwScaffoldDown":true,"BwScaffoldExpand":1,"BwScaffoldFillColorAlpha":0.4,"BwScaffoldFillColorHue":0.44,"BwScaffoldFillColorSat":0,"BwScaffoldFillColorVal":1,"BwScaffoldHud":"0,60","BwScaffoldHue":0.44,"BwScaffoldItems":false,"BwScaffoldMouse":false,"BwScaffoldSat":1,"BwScaffoldTower":true,"BwScaffoldVal":0,"BwScaffoldVisual":false,"BwSetEmote":false,"BwSetEmoteEmote":"2 Year Anniversary Baker","BwSilentAim":false,"BwSilentAimBlacklist":"gloop, telepearl","BwSilentAimFov":1000,"BwSilentAimHeadHigh":0,"BwSilentAimHeadLow":0,"BwSilentAimHitHigh":100,"BwSilentAimHitLow":100,"BwSilentAimInvisible":true,"BwSilentAimLeadH":1,"BwSilentAimLeadV":1,"BwSilentAimMilo":true,"BwSilentAimMode":"Damage","BwSilentAimNpcs":false,"BwSilentAimOther":true,"BwSilentAimPart":"Root","BwSilentAimPlayers":true,"BwSilentAimTargetPriority":"Players","BwSilentAimWalls":true,"BwSilentAuraPerfectSwing":true,"BwSilentAuraTargetArea":"Center","BwSkinChanger":false,"BwSkinChangerApple":"None","BwSkinChangerAxe":"None","BwSkinChangerBee":"None","BwSkinChangerBeeNet":"None","BwSkinChangerBeehive":"None","BwSkinChangerBow":"None","BwSkinChangerCameraTurret":"None","BwSkinChangerCannon":"None","BwSkinChangerClusterBomb":"None","BwSkinChangerCrossbow":"None","BwSkinChangerDao":"None","BwSkinChangerDefenseScanner":"None","BwSkinChangerDrawbridge":"None","BwSkinChangerExplosiveTrap":"None","BwSkinChangerFishingRod":"None","BwSkinChangerFrostCrystal":"None","BwSkinChangerFrostyHammer":"None","BwSkinChangerGoldenApple":"None","BwSkinChangerGuitar":"None","BwSkinChangerGunBlade":"None","BwSkinChangerHammer":"None","BwSkinChangerHarpoon":"None","BwSkinChangerHeadhunter":"None","BwSkinChangerIceSword":"None","BwSkinChangerInfernalSaber":"None","BwSkinChangerInfernalShield":"None","BwSkinChangerJadeHammer":"None","BwSkinChangerLasso":"None","BwSkinChangerLightSword":"None","BwSkinChangerMinerPickaxe":"None","BwSkinChangerNecromancerStaff":"None","BwSkinChangerNoctiumBlade":"None","BwSkinChangerOilSpitter":"None","BwSkinChangerOwlOrb":"None","BwSkinChangerPickaxe":"None","BwSkinChangerPie":"None","BwSkinChangerRageblade":"None","BwSkinChangerRaven":"None","BwSkinChangerScaffold":"None","BwSkinChangerSnapTrap":"None","BwSkinChangerSoulvineFlower":"None","BwSkinChangerSpirit":"None","BwSkinChangerSpiritDagger":"None","BwSkinChangerSpiritLantern":"None","BwSkinChangerSpiritStaff":"None","BwSkinChangerSword":"None","BwSkinChangerTablet":"None","BwSkinChangerTearbloomFlower":"None","BwSkinChangerTinkerWeapon":"None","BwSkinChangerVacuum":"None","BwSkinChangerVenomTrap":"None","BwSkinChangerWarlockStaff":"None","BwSkinChangerWarriorArmor":"None","BwSkinChangerWizardStaff":"None","BwSpeed":false,"BwSpeedAlwaysJump":false,"BwSpeedBoost":false,"BwSpeedJump":false,"BwSpeedMode":"Blatant","BwSpeedValue":23,"BwSpeedWall":true,"BwSpeedmeter":false,"BwSpider":false,"BwSpiderClimb":false,"BwSpiderMode":"Velocity","BwSpiderSpeed":30,"BwSprint":true,"BwStaffClan":true,"BwStaffDetector":true,"BwStaffDetectorProfile":"default","BwStaffMode":"Uninject","BwStaffViewer":false,"BwStorageESPShowAmount":false,"BwStorageEsp":false,"BwStorageEspAlpha":0.5,"BwStorageEspBackground":true,"BwStorageEspHue":0.44,"BwStorageEspItems":"","BwStorageEspSat":1,"BwStorageEspVal":0,"BwStunEffects":false,"BwStunLasso":false,"BwStunTraps":false,"BwTimeChanger":false,"BwTimeChangerTime":12,"BwTrigger":false,"BwTriggerAfk":false,"BwTriggerAngle":0,"BwTriggerBotGUICheck":false,"BwTriggerBoxSpeed":0.9,"BwTriggerBoxStyle":"Bounce","BwTriggerColorAlpha":0.5,"BwTriggerColorHue":0.6,"BwTriggerColorSat":1,"BwTriggerColorVal":1,"BwTriggerContinue":false,"BwTriggerContinueTime":0.4,"BwTriggerCpsMax":7,"BwTriggerCpsMin":7,"BwTriggerInvisible":true,"BwTriggerItems":true,"BwTriggerMouse":false,"BwTriggerNpcs":true,"BwTriggerPlayers":true,"BwTriggerRange":18,"BwTriggerRegion":true,"BwTriggerShow":false,"BwTriggerTargetPriority":"Players","BwTriggerWalls":true,"BwVelocity":true,"BwVelocityAfk":false,"BwVelocityAfkTime":10,"BwVelocityChanceMax":70,"BwVelocityChanceMin":50,"BwVelocityHorizontal":93,"BwVelocityTargeting":true,"BwVelocityVertical":100,"BwViewModel":false,"BwViewModelDepth":0.8,"BwViewModelFillAlpha":0.5,"BwViewModelFillHue":0.44,"BwViewModelFillSat":0,"BwViewModelFillVal":1,"BwViewModelHorizontal":0.8,"BwViewModelNoBob":true,"BwViewModelOutlineAlpha":0,"BwViewModelOutlineHue":0.44,"BwViewModelOutlineSat":1,"BwViewModelOutlineVal":0,"BwViewModelRotX":0,"BwViewModelRotY":0,"BwViewModelRotZ":0,"BwViewModelSize":1,"BwViewModelVertical":-0.2,"BwViewModelVisuals":false,"BwVoidDrop":false,"BwVoidDropOwl":true,"BwVoidDropReset":false,"BwWinEffect":false,"BwWinEffectName":"Angel Wings"}]==],
				["Blatant"] = [==[{"BwAim":false,"BwAimAngle":70,"BwAimArea":"Center","BwAimAssistAimPerspective":"Dynamic","BwAimAssistLimitToItems":false,"BwAimBlockBreak":false,"BwAimClick":true,"BwAimDistance":30,"BwAimInvisible":false,"BwAimMilo":true,"BwAimMode":"Simple","BwAimMouse":false,"BwAimNpcs":false,"BwAimPlayers":true,"BwAimProjectileRange":200,"BwAimProjectiles":false,"BwAimShake":0,"BwAimShowAim":false,"BwAimShowAlpha":1,"BwAimShowHue":0.44,"BwAimShowSat":1,"BwAimShowVal":1,"BwAimSmooth":1,"BwAimSpeedMax":6,"BwAimSpeedMin":6,"BwAimStrafe":false,"BwAimTarget":"Angle","BwAimTargetPriority":"Players","BwAimWalls":true,"BwAntiAfk":true,"BwAntiFall":false,"BwAntiFallAlpha":0.5,"BwAntiFallHue":0.44,"BwAntiFallMaterial":"Hidden","BwAntiFallMode":"Desync","BwAntiFallSat":1,"BwAntiFallShow":true,"BwAntiFallShowAlpha":0.5,"BwAntiFallShowHue":0.44,"BwAntiFallShowSat":0,"BwAntiFallShowVal":1,"BwAntiFallVal":1,"BwAntiFallWorkOnFlag":false,"BwAntiSuffocate":true,"BwAntiVoidFlag":false,"BwArmorSwitch":true,"BwArmorSwitchInvisible":false,"BwArmorSwitchMode":"Toggle","BwArmorSwitchNpcs":true,"BwArmorSwitchPlayers":true,"BwArmorSwitchRange":30,"BwArmorSwitchTargetPriority":"Players","BwArmorSwitchWalls":false,"BwAura":false,"BwAuraAimSpeed":6,"BwAuraAirMax":100,"BwAuraAirMin":100,"BwAuraAngle":180,"BwAuraAttackAlpha":0.5,"BwAuraAttackHue":0.44,"BwAuraAttackSat":1,"BwAuraAttackVal":1,"BwAuraDynamic":true,"BwAuraExtra":3,"BwAuraInvisible":false,"BwAuraItems":false,"BwAuraMouse":false,"BwAuraNpcs":true,"BwAuraPerspective":"Dynamic","BwAuraPlayers":true,"BwAuraShow":true,"BwAuraShowAim":false,"BwAuraSilent":true,"BwAuraSwing":0.42,"BwAuraSwingOnly":false,"BwAuraTarget":"Health","BwAuraTargetAlpha":0.5,"BwAuraTargetHue":1,"BwAuraTargetPriority":"Players","BwAuraTargetSat":1,"BwAuraTargetVal":1,"BwAuraWalls":false,"BwAutoAgniInvisible":false,"BwAutoAgniNpcs":false,"BwAutoAgniPlayers":true,"BwAutoAgniTargetPriority":"Players","BwAutoAgniWalls":true,"BwAutoBank":true,"BwAutoBankDisplay":true,"BwAutoBankItems":"emerald,diamond,iron","BwAutoBankRange":19,"BwAutoBankWithdraw":false,"BwAutoBuy":true,"BwAutoBuyArmor":true,"BwAutoBuyAxe":false,"BwAutoBuyBuyBreakSpeed":false,"BwAutoBuyBuyDamage":true,"BwAutoBuyBuyDiamondGen":false,"BwAutoBuyBuyProtection":true,"BwAutoBuyBuyTeamGen":false,"BwAutoBuyGui":false,"BwAutoBuyItems":"","BwAutoBuyOnlyBedwars":true,"BwAutoBuyPickaxe":false,"BwAutoBuySmart":true,"BwAutoBuySword":false,"BwAutoBuyUpgrades":true,"BwAutoClickerTouchPlace":false,"BwAutoConsume":true,"BwAutoConsumeAnimation":true,"BwAutoConsumeApple":true,"BwAutoConsumeHealth":70,"BwAutoConsumeMushroomDelay":0.1,"BwAutoConsumeMushroomDizzy":false,"BwAutoConsumeMushroomHeal":true,"BwAutoConsumeMushroomRange":10,"BwAutoConsumeMushroomShield":true,"BwAutoConsumeMushroomSpeed":true,"BwAutoConsumeMushrooms":false,"BwAutoConsumeShield":true,"BwAutoConsumeSpeed":true,"BwAutoDavey":true,"BwAutoDaveyBreak":true,"BwAutoDaveyItems":false,"BwAutoDaveyJump":false,"BwAutoDaveyLegit":false,"BwAutoFish":false,"BwAutoFishBlacklist":"iron","BwAutoFishCast":false,"BwAutoFishCastHigh":1.2,"BwAutoFishCastLow":0.3,"BwAutoFishClicksHigh":13,"BwAutoFishClicksLow":8,"BwAutoFishDelayHigh":0.9,"BwAutoFishDelayLow":0.1,"BwAutoFishGui":false,"BwAutoFishMinigame":true,"BwAutoFishMode":"Instant","BwAutoFishReactHigh":0.19,"BwAutoFishReactLow":0.06,"BwAutoFishShow":false,"BwAutoGamble":false,"BwAutoHotbar":false,"BwAutoHotbarClear":false,"BwAutoHotbarLayout":"","BwAutoHotbarMode":"Toggle","BwAutoPearl":true,"BwAutoPearlBack":true,"BwAutoPearlBackHigh":0.2,"BwAutoPearlBackLow":0.1,"BwAutoPearlCheck":true,"BwAutoPearlDelayHigh":0,"BwAutoPearlDelayLow":0,"BwAutoPearlHeld":false,"BwAutoPearlLegit":true,"BwAutoPearlWait":false,"BwAutoQueue":false,"BwAutoQueueDelay":3,"BwAutoQueueMode":"bedwars_to1","BwAutoQueueRandom":false,"BwAutoShoot":true,"BwAutoShootChargeHigh":0.75,"BwAutoShootChargeLow":0.25,"BwAutoShootFov":360,"BwAutoShootFrosty":false,"BwAutoShootInvisible":false,"BwAutoShootKit":false,"BwAutoShootNpcs":false,"BwAutoShootPlayers":true,"BwAutoShootProjectiles":"arrow,snowball","BwAutoShootRateHigh":0.12,"BwAutoShootRateLow":0.05,"BwAutoShootSwitchHigh":0.04,"BwAutoShootSwitchLow":0.02,"BwAutoShootTargetPriority":"Players","BwAutoShootWalls":true,"BwAutoSophiaInvisible":false,"BwAutoSophiaNpcs":false,"BwAutoSophiaPlayers":true,"BwAutoSophiaTargetPriority":"Players","BwAutoSophiaWalls":true,"BwAutoSteal":true,"BwAutoStealDelay":0,"BwAutoStealGui":false,"BwAutoStealRange":18,"BwAutoTool":true,"BwAutoToolBack":false,"BwAutoToolDelayMax":0,"BwAutoToolDelayMin":0,"BwAutoToolMode":"Break","BwAutoWarriorInvisible":false,"BwAutoWarriorNpcs":false,"BwAutoWarriorPlayers":true,"BwAutoWarriorTargetPriority":"Players","BwAutoWarriorWalls":true,"BwAutoXurotInvisible":false,"BwAutoXurotNpcs":false,"BwAutoXurotPlayers":true,"BwAutoXurotTargetPriority":"Players","BwAutoXurotWalls":true,"BwAutoYetiInvisible":false,"BwAutoYetiNpcs":false,"BwAutoYetiPlayers":true,"BwAutoYetiTargetPriority":"Players","BwAutoYetiWalls":true,"BwBedAlarm":true,"BwBedAlarmHighlight":true,"BwBedAlarmPearl":true,"BwBedAlarmRange":70,"BwBedAlarmVolume":1.4,"BwBedAssist":true,"BwBedAssistAimAlpha":1,"BwBedAssistAimHue":0.44,"BwBedAssistAimSat":1,"BwBedAssistAimVal":1,"BwBedAssistAngle":60,"BwBedAssistBed":true,"BwBedAssistMine":true,"BwBedAssistMode":"Camera","BwBedAssistPath":true,"BwBedAssistRange":18,"BwBedAssistShake":3,"BwBedAssistShowAim":false,"BwBedAssistSpeed":7,"BwBedAssistTools":true,"BwBedBreakEffect":false,"BwBedBreakEffectName":"","BwBedESPBackgroundTransparency":0.6,"BwBedESPBoxStyle":"Corners","BwBedESPColorAlpha":1,"BwBedESPColorHue":0.44,"BwBedESPColorSat":0,"BwBedESPColorVal":1,"BwBedESPNameColorAlpha":1,"BwBedESPNameColorHue":0.44,"BwBedESPNameColorSat":0,"BwBedESPNameColorVal":1,"BwBedEsp":true,"BwBedEspBackground":true,"BwBedEspBar":true,"BwBedEspBarWidth":2,"BwBedEspBox":true,"BwBedEspDistance":true,"BwBedEspDistanceAlpha":1,"BwBedEspDistanceCheck":false,"BwBedEspDistanceHue":0.44,"BwBedEspDistanceSat":0,"BwBedEspDistanceScale":1,"BwBedEspDistanceVal":0.85,"BwBedEspHealth":false,"BwBedEspHealthScale":1,"BwBedEspHideOwn":true,"BwBedEspMaxDistance":250,"BwBedEspName":true,"BwBedEspNameScale":1,"BwBedEspScale":1,"BwBedEspTeamColor":true,"BwBedEspThickness":1,"BwBedPlates":true,"BwBedPlatesBackground":true,"BwBedPlatesBackgroundColorAlpha":0.5,"BwBedPlatesBackgroundColorHue":0.44,"BwBedPlatesBackgroundColorSat":1,"BwBedPlatesBackgroundColorVal":0,"BwBedPlatesCountAlpha":1,"BwBedPlatesCountHue":0.44,"BwBedPlatesCountSat":0,"BwBedPlatesCountVal":1,"BwBedPlatesHideOwn":false,"BwBedPlatesLayers":true,"BwBedPlatesScale":1,"BwBedProtector":false,"BwBedProtectorAutoLayer":false,"BwBedProtectorBlacklist":"siege_tnt,tnt","BwBedProtectorLayers":2,"BwBedProtectorLimitToBlocks":false,"BwBedProtectorMode":"Build","BwBedProtectorNoAnimation":false,"BwBedProtectorRadius":15,"BwBedProtectorRange":15,"BwBedProtectorStrongest":false,"BwBedProtectorSwitch":false,"BwBedProtectorTrigger":"Toggle","BwBedProtectorWhitelist":"wool,obsidian","BwBedProtectorWool":false,"BwBlockIn":false,"BwBlockInBedCheck":false,"BwBlockInBlacklist":"cannon,siege_tnt,tnt","BwBlockInCenter":true,"BwBlockInMode":"On bind","BwBlockInPatch":false,"BwBlockInPlacement":"Legit","BwBlockInPlacementSpeed":12,"BwBlockInPriority":"Lowest cost","BwBlockInReturn":true,"BwBlockInSwitch":true,"BwBlockInWool":false,"BwBlockOverlay":false,"BwBlockOverlayAnimate":true,"BwBlockOverlayFillAlpha":0.25,"BwBlockOverlayFillHue":0.44,"BwBlockOverlayFillSat":0,"BwBlockOverlayFillVal":1,"BwBlockOverlayOutlineAlpha":1,"BwBlockOverlayOutlineHue":0.44,"BwBlockOverlayOutlineSat":0,"BwBlockOverlayOutlineVal":1,"BwBlockOverlayThickness":0.04,"BwCannon":true,"BwCannonSpeed":200,"BwChams":true,"BwChamsFill":true,"BwChamsFillAlpha":50,"BwChamsFillColorAlpha":1,"BwChamsFillColorHue":0,"BwChamsFillColorSat":0.73,"BwChamsFillColorVal":1,"BwChamsHideWalled":false,"BwChamsInvisible":false,"BwChamsModelAlpha":0,"BwChamsModelDistance":250,"BwChamsModelPlayers":6,"BwChamsNpcs":false,"BwChamsOutline":true,"BwChamsOutlineAlpha":0,"BwChamsOutlineColorAlpha":1,"BwChamsOutlineColorHue":0.44,"BwChamsOutlineColorSat":0,"BwChamsOutlineColorVal":1,"BwChamsPlayers":true,"BwChamsShowSelf":false,"BwChamsStyle":"X-Ray","BwChamsTeam":true,"BwChamsVisible":false,"BwChamsVisibleFillColorAlpha":1,"BwChamsVisibleFillColorHue":0.33,"BwChamsVisibleFillColorSat":0.73,"BwChamsVisibleFillColorVal":1,"BwChamsWalls":true,"BwCheatAntiFall":true,"BwCheatDetector":true,"BwCheatDetectorChestSteal":true,"BwCheatDetectorFastBreak":true,"BwCheatDetectorKillaura":true,"BwCheatDetectorReach":true,"BwCheatDetectorScaffold":true,"BwCheatDevice":true,"BwCheatFly":true,"BwCheatSpeed":true,"BwCheatStrictness":"Lenient","BwChestSplit":false,"BwChestSplitDelay":0.5,"BwChestSplitEnemy":true,"BwChestSplitItems":"diamond,emerald","BwChestSplitMinimum":1,"BwChestSplitRange":18,"BwChestSteal":true,"BwChestStealAnimTime":0.08,"BwChestStealAnimate":true,"BwChestStealFillAlpha":0.25,"BwChestStealFillHue":0.44,"BwChestStealFillSat":0,"BwChestStealFillVal":1,"BwChestStealGui":false,"BwChestStealLegit":false,"BwChestStealOutlineAlpha":1,"BwChestStealOutlineHue":0,"BwChestStealOutlineSat":0,"BwChestStealOutlineVal":1,"BwChestStealRange":18,"BwChestStealShow":false,"BwChestStealSkywars":true,"BwChestStealTeam":true,"BwClicker":false,"BwClickerBlacklist":"","BwClickerBuyMax":40,"BwClickerBuyMin":20,"BwClickerPlace":true,"BwClickerPlaceMax":20,"BwClickerPlaceMin":20,"BwClickerShop":false,"BwClickerShopDelay":0.05,"BwClickerSwingMax":20,"BwClickerSwingMin":20,"BwClickerSword":true,"BwClickerWool":false,"BwClock":false,"BwClockBack":true,"BwClockBackAlpha":0.4,"BwClockBackHue":0.8333,"BwClockBackSat":0.0385,"BwClockBackVal":0.102,"BwClockDate":true,"BwClockType":"Analog","BwClutch":true,"BwClutchBlacklist":"","BwClutchBlocks":5,"BwClutchCount":false,"BwClutchFail":100,"BwClutchFar":false,"BwClutchHeld":false,"BwClutchLethal":true,"BwClutchLimit":false,"BwClutchMax":4,"BwClutchMove":0,"BwClutchOnVoid":true,"BwClutchReset":true,"BwClutchResetDelay":3,"BwClutchReturn":true,"BwClutchReturnDelay":3,"BwClutchSilent":true,"BwClutchSpeed":15,"BwClutchStairs":true,"BwCompass":false,"BwCompassBack":true,"BwCompassBackAlpha":0.4,"BwCompassBackHue":0.8333,"BwCompassBackSat":0.0385,"BwCompassBackVal":0.102,"BwCoords":false,"BwCoordsBack":true,"BwCoordsBackAlpha":0.4,"BwCoordsBackHue":0.8333,"BwCoordsBackSat":0.0385,"BwCoordsBackVal":0.102,"BwCoordsType":"Horizontal","BwCropESPTextColorAlpha":1,"BwCropESPTextColorHue":0.44,"BwCropESPTextColorSat":1,"BwCropESPTextColorVal":1,"BwCropEsp":true,"BwCropEspAlpha":0.5,"BwCropEspScale":1,"BwCrossHair":false,"BwCrossHairDot":0,"BwCrossHairGap":4,"BwCrossHairImage":"PC","BwCrossHairImageId":"","BwCrossHairLength":8,"BwCrossHairMode":"Custom","BwCrossHairMouse":false,"BwCrossHairOutline":true,"BwCrossHairOutlineAlpha":0.6,"BwCrossHairOutlineHue":0.44,"BwCrossHairOutlineSat":1,"BwCrossHairOutlineVal":0,"BwCrossHairOutlineValue":0,"BwCrossHairRotation":0,"BwCrossHairT":false,"BwCrosshairPlace":false,"BwCrosshairPlaceFallback":false,"BwCrosshairPlaceHoldToPlace":true,"BwCrosshairPlacePlaceCPSMax":12.0,"BwCrosshairPlacePlaceCPSMin":12.0,"BwCrosshairPlacePreview":true,"BwDamageIndicator":false,"BwDamageIndicatorAlpha":1,"BwDamageIndicatorHold":0.4,"BwDamageIndicatorHue":0.01,"BwDamageIndicatorOutline":true,"BwDamageIndicatorSat":0.73,"BwDamageIndicatorSize":28,"BwDamageIndicatorVal":1,"BwDaveyAim":true,"BwDaveyAimAssist":true,"BwDaveyAimFrom":"Mouse","BwDaveyAimKit":false,"BwDaveyAimLaunch":true,"BwDaveyAimMode":"Blatant","BwDaveyAimPlace":true,"BwDaveyAimRange":10,"BwDaveyAimSafe":true,"BwDaveyAimShow":true,"BwDaveyAimSwitch":true,"BwDeviceSpoofer":false,"BwDeviceSpooferDevice":"Mobile","BwESPArmor":false,"BwESPBoxName":false,"BwESPDistanceColorAlpha":1,"BwESPDistanceColorHue":0.44,"BwESPDistanceColorSat":0,"BwESPDistanceColorVal":0.85,"BwESPDistanceScale":1,"BwESPDrawing":false,"BwESPFontAsset":"","BwESPNameColorAlpha":1,"BwESPNameColorHue":0.44,"BwESPNameColorSat":0,"BwESPNameColorVal":1,"BwESPNameScale":1,"BwESPShowBackground":false,"BwESPTeamCheck":false,"BwEsp":true,"BwEspBackAlpha":0.6,"BwEspBackground":false,"BwEspBox":true,"BwEspBoxAlpha":1,"BwEspBoxHue":0.44,"BwEspBoxSat":0,"BwEspBoxStyle":"Corners","BwEspBoxThickness":1,"BwEspBoxVal":1,"BwEspDevice":false,"BwEspDisplayName":true,"BwEspDistance":true,"BwEspDistanceCheck":false,"BwEspEnchant":false,"BwEspEquipment":false,"BwEspFilled":false,"BwEspFont":"GothamBold","BwEspHealth":false,"BwEspHealthBar":true,"BwEspHealthBarWidth":2,"BwEspHealthScale":1,"BwEspHeld":false,"BwEspHighlightAlpha":1,"BwEspHighlightHue":0.85,"BwEspHighlightSat":0.9,"BwEspHighlightVal":1,"BwEspHighlighted":"","BwEspIconScale":1,"BwEspInline":true,"BwEspInventory":false,"BwEspInventoryItems":"fireball,glue_projectile,telepearl,tnt","BwEspInvisible":false,"BwEspMaxDistance":250,"BwEspMode":"2D","BwEspName":true,"BwEspNpcs":false,"BwEspPlayers":true,"BwEspRank":false,"BwEspScale":1,"BwEspSelf":false,"BwEspStyle":"Modern","BwEspTransparency":0.5,"BwEspWalls":false,"BwFFlagEditor":false,"BwFFlags":"","BwFPSBoosterNoTextures":false,"BwFakeLag":false,"BwFakeLagAlpha":0.5,"BwFakeLagBar":true,"BwFakeLagGhost":true,"BwFakeLagHigh":400,"BwFakeLagHue":0.44,"BwFakeLagLow":250,"BwFakeLagMode":"Dynamic","BwFakeLagSat":0,"BwFakeLagVal":1,"BwFastBreak":true,"BwFastBreakBed":false,"BwFastBreakHive":false,"BwFastBreakList":"","BwFastBreakSpeed":0.25,"BwFastBreakUseList":false,"BwFastConsume":true,"BwFastConsumeTicks":0,"BwFastPrompt":true,"BwFastPromptMode":"Signal","BwFastPromptModifier":50,"BwFly":false,"BwFlyBar":true,"BwFlyPopBalloons":true,"BwFlySpeed":23,"BwFlyTpDown":true,"BwFlyVertical":50,"BwFlyWall":true,"BwFov":false,"BwFovValue":90,"BwFps":true,"BwFpsAccessories":false,"BwFpsBooster":false,"BwFpsClouds":true,"BwFpsCompat":true,"BwFpsCosmetics":true,"BwFpsExplosions":true,"BwFpsFont":"GothamMedium","BwFpsFreeze":false,"BwFpsGrass":true,"BwFpsKillEffects":false,"BwFpsLights":true,"BwFpsNametags":false,"BwFpsParticles":true,"BwFpsPost":true,"BwFpsQuality":true,"BwFpsReflections":true,"BwFpsShadows":true,"BwFpsUnlocker":false,"BwFpsVisualizer":false,"BwFpsWater":true,"BwFreecam":false,"BwFreecamSpeed":50,"BwHeadBlock":true,"BwHeadBlockAlpha":0.35,"BwHeadBlockCeiling":true,"BwHeadBlockESPOutlineColorAlpha":1,"BwHeadBlockESPOutlineColorHue":0,"BwHeadBlockESPOutlineColorSat":0.9,"BwHeadBlockESPOutlineColorVal":1,"BwHeadBlockHeight":4,"BwHeadBlockHue":0,"BwHeadBlockMargin":true,"BwHeadBlockRange":5,"BwHeadBlockSat":0.85,"BwHeadBlockVal":1,"BwHeadBlockWalls":true,"BwHighJump":false,"BwHighJumpMode":"Impulse","BwHighJumpOnce":true,"BwHighJumpVelocity":50,"BwHitBoxes":true,"BwHitBoxesExpand":14.4,"BwHitBoxesMode":"Sword","BwHitBoxesShow":false,"BwHitColor":false,"BwHitColorAlpha":1,"BwHitColorHue":0,"BwHitColorOpacity":0.6,"BwHitColorSat":1,"BwHitColorVal":1,"BwHitFix":true,"BwHitreg":true,"BwHitregRate":35,"BwInfFly":false,"BwInfFlyDistance":true,"BwInfFlySpeed":50,"BwInfJump":true,"BwInfJumpMode":"Jump","BwInfJumpTpDown":false,"BwItemESPAmountColorAlpha":1,"BwItemESPAmountColorHue":0.44,"BwItemESPAmountColorSat":0,"BwItemESPAmountColorVal":1,"BwItemESPAmountScale":1,"BwItemESPDistanceScale":1,"BwItemESPIconScale":1,"BwItemESPNameScale":1,"BwItemEsp":true,"BwItemEspAllowed":"","BwItemEspAmount":true,"BwItemEspBackAlpha":0.6,"BwItemEspBackground":false,"BwItemEspBoxAlpha":1,"BwItemEspBoxHue":0.44,"BwItemEspBoxSat":0,"BwItemEspBoxStyle":"Corners","BwItemEspBoxThickness":1,"BwItemEspBoxVal":1,"BwItemEspBoxes":false,"BwItemEspDistance":false,"BwItemEspDistanceAlpha":1,"BwItemEspDistanceHue":0.44,"BwItemEspDistanceSat":0,"BwItemEspDistanceVal":0.85,"BwItemEspHives":false,"BwItemEspIcons":false,"BwItemEspName":true,"BwItemEspOwnTraps":true,"BwItemEspPots":false,"BwItemEspScale":1,"BwItemEspShadow":true,"BwItemEspTextAlpha":1,"BwItemEspTextHue":0.44,"BwItemEspTextSat":0,"BwItemEspTextVal":1,"BwItemEspTrapList":"Gloop,Grave,Landmine,Lucky Trap,Snap Trap,Spikes,Tesla","BwItemEspTraps":false,"BwKeepSprint":true,"BwKeystrokes":false,"BwKeystrokesCpsOnly":false,"BwKeystrokesMouse":"Button","BwKeystrokesSpace":true,"BwKeystrokesStyle":"Keyboard","BwKillaura":true,"BwKillauraAfk":false,"BwKillauraAimColorAlpha":1,"BwKillauraAimColorHue":0.44,"BwKillauraAimColorSat":1,"BwKillauraAimColorVal":1,"BwKillauraAirMax":100,"BwKillauraAirMin":100,"BwKillauraAngle":360,"BwKillauraAnim":false,"BwKillauraAnimMode":"Normal","BwKillauraAnimSpeed":1,"BwKillauraAttack":19,"BwKillauraAttackColorAlpha":0.5,"BwKillauraAttackColorHue":0.44,"BwKillauraAttackColorSat":1,"BwKillauraAttackColorVal":1,"BwKillauraAttackable":false,"BwKillauraBeginAlpha":1,"BwKillauraBeginHue":0.44,"BwKillauraBeginSat":1,"BwKillauraBeginVal":1,"BwKillauraBoxEnd":1.4,"BwKillauraBoxStart":0.9,"BwKillauraBoxStyle":"Bounce","BwKillauraContinueHigh":0,"BwKillauraContinueLow":0,"BwKillauraEndAlpha":1,"BwKillauraEndHue":0.44,"BwKillauraEndSat":1,"BwKillauraEndVal":1,"BwKillauraFace":false,"BwKillauraFast":false,"BwKillauraFireRate":0.05,"BwKillauraGui":false,"BwKillauraInvisible":false,"BwKillauraItems":false,"BwKillauraLasso":false,"BwKillauraLegitSwitch":false,"BwKillauraMouse":false,"BwKillauraNazar":false,"BwKillauraNoSwing":false,"BwKillauraNoTween":false,"BwKillauraNpcs":true,"BwKillauraParticles":false,"BwKillauraPlayers":true,"BwKillauraProjectiles":"arrow,snowball","BwKillauraShow":true,"BwKillauraShowAim":false,"BwKillauraSize":0.2,"BwKillauraSophia":false,"BwKillauraSpeed":0,"BwKillauraSwing":40,"BwKillauraSwingMax":0.11,"BwKillauraSwingMin":0.11,"BwKillauraSwingOnly":false,"BwKillauraTarget":"Damage","BwKillauraTargetColorAlpha":0.5,"BwKillauraTargetColorHue":0.6,"BwKillauraTargetColorSat":1,"BwKillauraTargetColorVal":1,"BwKillauraTargetPriority":"Players","BwKillauraTexture":"","BwKillauraUmeko":false,"BwKillauraWalls":false,"BwKillauraWhim":false,"BwKitAbaddon":true,"BwKitAbaddonDelay":1.5,"BwKitAbaddonHives":3,"BwKitAbaddonRange":40,"BwKitAdetunde":true,"BwKitAdetundeGui":false,"BwKitAdetundeLast":"None","BwKitAdetundeShield":true,"BwKitAdetundeSpeed":true,"BwKitAdetundeStrength":true,"BwKitAgni":true,"BwKitAgniEscape":true,"BwKitAgniHealth":35,"BwKitAgniRange":20,"BwKitAgniVoid":true,"BwKitArachne":true,"BwKitArachneCount":1,"BwKitArachneInvisible":false,"BwKitArachneNpcs":false,"BwKitArachnePlayers":true,"BwKitArachneRange":30,"BwKitArachneTargetPriority":"Players","BwKitArachneWalls":true,"BwKitBeeCollect":true,"BwKitBeeDelay":0.1,"BwKitBeeDeposit":false,"BwKitBeeDepositDelay":0.1,"BwKitBeeDepositRange":14,"BwKitBeeHeld":false,"BwKitBeeRange":20,"BwKitBeeSwitch":true,"BwKitBeekeeper":true,"BwKitBounty":true,"BwKitBountyDelay":0.5,"BwKitBountyRange":250,"BwKitBountyReroll":false,"BwKitBountyTrack":true,"BwKitBuilder":true,"BwKitBuilderAnimation":true,"BwKitBuilderBed":false,"BwKitBuilderBlacklist":"cannon,wool","BwKitBuilderHeld":true,"BwKitCaitlyn":true,"BwKitCaitlynDrop":false,"BwKitCaitlynHealth":30,"BwKitCaitlynMode":"On Low","BwKitCaitlynPriority":false,"BwKitCaitlynRange":50,"BwKitCaitlynSort":"Distance","BwKitCard":true,"BwKitCardDelay":0.4,"BwKitCardInvisible":false,"BwKitCardNpcs":false,"BwKitCardPlayers":true,"BwKitCardRange":60,"BwKitCardTargetPriority":"Players","BwKitCardWalls":true,"BwKitCobalt":true,"BwKitCogsworth":true,"BwKitCogsworthClock":true,"BwKitCogsworthClockRange":25,"BwKitCogsworthCollect":true,"BwKitCogsworthDelay":0.3,"BwKitCogsworthInvisible":false,"BwKitCogsworthNpcs":false,"BwKitCogsworthPlayers":true,"BwKitCogsworthRange":250,"BwKitCogsworthSteal":false,"BwKitCogsworthTargetPriority":"Players","BwKitCogsworthWalls":true,"BwKitConqueror":true,"BwKitConquerorBanner":"Fire","BwKitConquerorCooldown":30,"BwKitConquerorInvisible":false,"BwKitConquerorLegit":false,"BwKitConquerorNpcs":false,"BwKitConquerorPlayers":true,"BwKitConquerorRange":30,"BwKitConquerorSwitch":0.08,"BwKitConquerorTargetPriority":"Players","BwKitConquerorWalls":true,"BwKitConquerorWhen":"On attack","BwKitCrocowolf":true,"BwKitCrocowolfCount":1,"BwKitCrocowolfNpcs":false,"BwKitCrocowolfRange":30,"BwKitCyber":true,"BwKitCyberHeld":false,"BwKitCyberList":"emerald,diamond","BwKitCyberMode":"Player","BwKitCyberShow":true,"BwKitCyberSplit":true,"BwKitCyberTargets":false,"BwKitDisplay":true,"BwKitDisplayParties":true,"BwKitDisplayPrevious":true,"BwKitDragonSword":true,"BwKitDragonSwordCount":1,"BwKitDragonSwordNpcs":false,"BwKitDragonSwordRange":25,"BwKitDrill":true,"BwKitDrillAttack":true,"BwKitDrillAttackDelay":0.3,"BwKitDrillCollect":true,"BwKitDrillCollectDelay":0.5,"BwKitDrillInvisible":false,"BwKitDrillLegit":true,"BwKitDrillNotify":false,"BwKitDrillNpcs":false,"BwKitDrillPlayers":true,"BwKitDrillRange":10,"BwKitDrillSort":"Distance","BwKitDrillTargetPriority":"Players","BwKitDrillWalls":true,"BwKitElder":true,"BwKitElderAnimation":true,"BwKitElderDelay":0.2,"BwKitElderRange":12,"BwKitElderStreamer":false,"BwKitEldric":true,"BwKitEldricAlly":70,"BwKitEldricHeal":true,"BwKitEldricInvisible":false,"BwKitEldricNpcs":false,"BwKitEldricPlayers":true,"BwKitEldricPriority":"Enemies","BwKitEldricRange":24,"BwKitEldricTargetPriority":"Players","BwKitEldricWalls":true,"BwKitElektra":true,"BwKitElektraFace":true,"BwKitElektraInvisible":false,"BwKitElektraNpcs":false,"BwKitElektraPlayers":true,"BwKitElektraRange":25,"BwKitElektraTargetPriority":"Players","BwKitElektraWalls":true,"BwKitEmber":true,"BwKitEmberDelay":0.1,"BwKitEmberHeld":false,"BwKitEmberInvisible":false,"BwKitEmberNpcs":false,"BwKitEmberPlayers":true,"BwKitEmberRange":22,"BwKitEmberTargetPriority":"Players","BwKitEmberWalls":true,"BwKitEsp":true,"BwKitEspBoxAlpha":1,"BwKitEspBoxHue":0.44,"BwKitEspBoxSat":0,"BwKitEspBoxStyle":"Corners","BwKitEspBoxThickness":1,"BwKitEspBoxVal":1,"BwKitEspBoxes":false,"BwKitEspDistance":false,"BwKitEspDistanceAlpha":1,"BwKitEspDistanceHue":0.44,"BwKitEspDistanceSat":0,"BwKitEspDistanceScale":1,"BwKitEspDistanceVal":0.85,"BwKitEspGargoyle":false,"BwKitEspGrove":false,"BwKitEspIconScale":1,"BwKitEspScale":1,"BwKitEspShadow":true,"BwKitEspTaliyah":false,"BwKitEvelynn":true,"BwKitEvelynnDelay":0.1,"BwKitEvelynnEnemy":false,"BwKitEvelynnRange":60,"BwKitExtender":true,"BwKitExtenderCheck":true,"BwKitExtenderJade":true,"BwKitExtenderJadeX":2,"BwKitExtenderPounce":true,"BwKitExtenderPounceX":2,"BwKitExtenderRegent":true,"BwKitExtenderRegentX":2,"BwKitExtenderSummon":true,"BwKitExtenderSummonRange":75,"BwKitExtenderWallKick":true,"BwKitExtenderWallKickX":2,"BwKitExtenderXurot":true,"BwKitExtenderXurotX":2,"BwKitExtenderYuzi":true,"BwKitExtenderYuziX":2,"BwKitFalconer":true,"BwKitFalconerDelay":1,"BwKitFalconerInvisible":false,"BwKitFalconerNpcs":false,"BwKitFalconerPlayers":true,"BwKitFalconerRange":80,"BwKitFalconerRecall":true,"BwKitFalconerTargetPriority":"Players","BwKitFalconerWalls":true,"BwKitFarmer":true,"BwKitFarmerCollect":true,"BwKitFarmerDelay":0.15,"BwKitFarmerHarvest":true,"BwKitFarmerRange":25,"BwKitFlora":true,"BwKitFloraFall":20,"BwKitFloraGround":40,"BwKitFloraMode":"Void","BwKitFreiya":true,"BwKitFreiyaDelay":0,"BwKitFreiyaRange":40,"BwKitFreiyaStacks":3,"BwKitGingerBreak":true,"BwKitGingerBreakDelay":0.05,"BwKitGingerJump":false,"BwKitGingerLegit":false,"BwKitGingerOwn":true,"BwKitGingerPlace":true,"BwKitGingerPlaceDelay":0,"BwKitGingerRange":30,"BwKitGingerSuccess":true,"BwKitGingerbread":true,"BwKitGrim":true,"BwKitGrimDelay":0.1,"BwKitGrimHealth":25,"BwKitGrimRange":12,"BwKitGrove":true,"BwKitGroveDelay":3,"BwKitHannah":true,"BwKitHannahAura":false,"BwKitHannahInvisible":false,"BwKitHannahNpcs":false,"BwKitHannahPlayers":true,"BwKitHannahRange":30,"BwKitHannahSort":"Health","BwKitHannahTargetPriority":"Players","BwKitHannahWalls":true,"BwKitHephaestus":true,"BwKitHephaestusSummon":false,"BwKitJade":true,"BwKitJadeFall":10,"BwKitJadeHeight":15,"BwKitJadeHeld":false,"BwKitJadeLegit":false,"BwKitJadeSwitch":0.05,"BwKitKaida":true,"BwKitKaidaAt":"Target","BwKitKaidaAttack":32,"BwKitKaidaCharge":100,"BwKitKaidaDuring":true,"BwKitKaidaGui":false,"BwKitKaidaHeld":false,"BwKitKaidaInvisible":false,"BwKitKaidaMouse":false,"BwKitKaidaNpcs":false,"BwKitKaidaPlayers":true,"BwKitKaidaSort":"Distance","BwKitKaidaSummon":false,"BwKitKaidaSummonRange":45,"BwKitKaidaSwing":32,"BwKitKaidaTargetPriority":"Players","BwKitKaidaWalls":true,"BwKitKaliyah":true,"BwKitKaliyahDelay":0.1,"BwKitKaliyahNoSlow":true,"BwKitKaliyahRange":18,"BwKitKaliyahStacks":1,"BwKitKrystal":true,"BwKitLani":true,"BwKitLaniDelay":5,"BwKitLaniEnemy":"","BwKitLaniEnemyUse":false,"BwKitLaniPlayer":"","BwKitLasso":true,"BwKitLassoInvisible":false,"BwKitLassoNpcs":false,"BwKitLassoPlayers":true,"BwKitLassoRange":22,"BwKitLassoRateHigh":0.12,"BwKitLassoRateLow":0.05,"BwKitLassoSwitch":0.02,"BwKitLassoTargetPriority":"Players","BwKitLassoWalls":true,"BwKitLucia":true,"BwKitLuciaLegit":false,"BwKitLumen":true,"BwKitLumenDelay":0.1,"BwKitLumenFull":true,"BwKitLumenInvisible":false,"BwKitLumenNpcs":false,"BwKitLumenPlayers":true,"BwKitLumenRange":60,"BwKitLumenTargetPriority":"Players","BwKitLumenWalls":true,"BwKitMarina":true,"BwKitMarinaRange":50,"BwKitMarrow":true,"BwKitMarrowHealth":45,"BwKitMarrowInvisible":false,"BwKitMarrowMode":"Both","BwKitMarrowNpcs":false,"BwKitMarrowPlayers":true,"BwKitMarrowRange":12,"BwKitMarrowTargetPriority":"Players","BwKitMarrowWalls":true,"BwKitMartin":true,"BwKitMartinDelay":0,"BwKitMartinInvisible":false,"BwKitMartinNpcs":false,"BwKitMartinPlayers":true,"BwKitMartinRange":22,"BwKitMartinTargetPriority":"Players","BwKitMartinWalls":true,"BwKitMelody":true,"BwKitMelodyBack":true,"BwKitMelodyHotbar":false,"BwKitMelodyRange":51,"BwKitMelodySelf":true,"BwKitMelodyTeam":true,"BwKitMetal":true,"BwKitMetalAnimation":true,"BwKitMetalDelay":0.2,"BwKitMetalHeld":false,"BwKitMetalRange":8,"BwKitMetalStreamer":false,"BwKitMimic":true,"BwKitMimicHide":false,"BwKitMimicInvisible":false,"BwKitMimicNpcs":false,"BwKitMimicPlayers":true,"BwKitMimicRange":25,"BwKitMimicTargetPriority":"Players","BwKitMimicWalls":true,"BwKitMiner":true,"BwKitMinerLegit":false,"BwKitMushroom":true,"BwKitMushroomDelay":0.5,"BwKitMushroomIngredient":"Mushrooms","BwKitNahila":true,"BwKitNahilaHealth":60,"BwKitNahilaRange":25,"BwKitNahilaTeam":true,"BwKitNazar":true,"BwKitNazarConsume":true,"BwKitNazarEmpower":true,"BwKitNazarForce":35,"BwKitNazarHealth":70,"BwKitNazarNpcs":false,"BwKitNazarRange":25,"BwKitNecroDelay":0.3,"BwKitNecroRange":12,"BwKitNecromancer":true,"BwKitNoelle":true,"BwKitNoelleFrosty":"","BwKitNoelleHeal":"","BwKitNoelleHeld":false,"BwKitNoelleNotify":false,"BwKitNoelleSticky":"","BwKitNoelleVoid":"","BwKitNyx":true,"BwKitNyxInvisible":false,"BwKitNyxNpcs":false,"BwKitNyxPlayers":true,"BwKitNyxTargetPriority":"Players","BwKitNyxWalls":true,"BwKitPyro":true,"BwKitPyroDelay":0.1,"BwKitPyroheat":true,"BwKitPyropower":true,"BwKitPyrorange":true,"BwKitRagnar":true,"BwKitRamil":true,"BwKitRamilInvisible":false,"BwKitRamilMoving":false,"BwKitRamilNpcs":false,"BwKitRamilPlayers":true,"BwKitRamilRange":25,"BwKitRamilSort":"Distance","BwKitRamilTargetPriority":"Players","BwKitRamilTornado":25,"BwKitRamilWalls":true,"BwKitRaven":true,"BwKitRegent":true,"BwKitRegentClutch":false,"BwKitRegentClutchDepth":60,"BwKitRegentClutchFall":10,"BwKitRegentClutchRange":45,"BwKitRegentFace":true,"BwKitRegentFall":10,"BwKitRegentHeight":15,"BwKitRegentHeld":false,"BwKitRegentLegit":false,"BwKitRegentSwitch":0.05,"BwKitSheep":true,"BwKitSheepDelay":0.1,"BwKitSheepInfinite":false,"BwKitSheepRange":20,"BwKitShielder":true,"BwKitShielderCount":1,"BwKitShielderDelay":2,"BwKitShielderInvisible":false,"BwKitShielderNpcs":false,"BwKitShielderPlayers":true,"BwKitShielderRange":25,"BwKitShielderTargetPriority":"Players","BwKitShielderWalls":true,"BwKitSigrid":true,"BwKitSigridCharge":false,"BwKitSigridChargeRange":20,"BwKitSigridCombat":false,"BwKitSigridInvisible":false,"BwKitSigridNpcs":false,"BwKitSigridPlayers":true,"BwKitSigridRange":40,"BwKitSigridTargetPriority":"Players","BwKitSigridWalls":true,"BwKitSilas":true,"BwKitSilasNpcs":false,"BwKitSilasRange":30,"BwKitSilasShield":true,"BwKitSilasSwap":true,"BwKitSkinChanger":false,"BwKitSkinChangerKit":"All","BwKitSkinChangerKitItemSkins":true,"BwKitSkinChangerKitSkin":"None","BwKitSkoll":true,"BwKitSkollAim":true,"BwKitSkollDetonate":true,"BwKitSkollHealth":30,"BwKitSkollInvisible":false,"BwKitSkollNpcs":false,"BwKitSkollPlayers":true,"BwKitSkollRange":50,"BwKitSkollSort":"Distance","BwKitSkollTargetPriority":"Players","BwKitSkollWalls":true,"BwKitSkollWhen":"Low health","BwKitSmoke":true,"BwKitSmokeDelay":5,"BwKitSmokeHealth":50,"BwKitSmokeInvisible":false,"BwKitSmokeNpcs":false,"BwKitSmokePlayers":true,"BwKitSmokeRange":25,"BwKitSmokeTargetPriority":"Players","BwKitSmokeWalls":true,"BwKitSophia":true,"BwKitSophiaRange":22,"BwKitSophiaRateHigh":0.12,"BwKitSophiaRateLow":0.05,"BwKitSophiaSwitch":0.02,"BwKitSpy":true,"BwKitSpyBees":true,"BwKitSpyDetector":true,"BwKitSpyFisher":true,"BwKitStar":true,"BwKitStarAnimation":true,"BwKitStarDelay":0.2,"BwKitStarRange":12,"BwKitStarStreamer":false,"BwKitStyx":true,"BwKitTaliyah":true,"BwKitTaliyahAmount":2,"BwKitTaliyahDiamond":true,"BwKitTaliyahEmerald":true,"BwKitTaliyahIron":true,"BwKitTerra":true,"BwKitTerraDistance":1000,"BwKitTerraInvisible":false,"BwKitTerraNpcs":false,"BwKitTerraPlayers":true,"BwKitTerraTargetPriority":"Players","BwKitTerraWalls":true,"BwKitTrap":true,"BwKitTrapAmount":3,"BwKitTrapBack":true,"BwKitTrapBed":"Your bed","BwKitTrapBedRange":20,"BwKitTrapDelay":0.5,"BwKitTrapDetonate":true,"BwKitTrapInvisible":false,"BwKitTrapList":"snap_trap,venom_trap,explosive_trap,invisible_landmine,spike_trap,tesla_trap,grave_trap,lucky_block_trap","BwKitTrapMode":"Bed ring","BwKitTrapNotify":false,"BwKitTrapNpcs":false,"BwKitTrapPlaceRange":30,"BwKitTrapPlayers":true,"BwKitTrapRadius":2,"BwKitTrapTargetPriority":"Players","BwKitTrapType":"Auto","BwKitTrapWalls":true,"BwKitTriton":true,"BwKitTritonBack":true,"BwKitTritonBackHigh":0.2,"BwKitTritonBackLow":0.1,"BwKitTritonHeld":false,"BwKitTritonLegit":true,"BwKitTritonSearch":40,"BwKitTritonSpeed":60,"BwKitTrixie":true,"BwKitTrixieHealth":40,"BwKitTrixieInfinite":false,"BwKitTrixieInvisible":false,"BwKitTrixieNpcs":false,"BwKitTrixiePlayers":true,"BwKitTrixieRange":40,"BwKitTrixieRewind":true,"BwKitTrixieTargetPriority":"Players","BwKitTrixieWalls":true,"BwKitTrixieWarp":true,"BwKitUma":true,"BwKitUmaAnimation":true,"BwKitUmaAttack":true,"BwKitUmaDiamond":true,"BwKitUmaDrops":true,"BwKitUmaEmerald":true,"BwKitUmaHeal":true,"BwKitUmaHeld":true,"BwKitUmaRange":50,"BwKitUmaSummon":false,"BwKitVanessa":true,"BwKitVoidKnight":true,"BwKitVoidKnightAscend":true,"BwKitVoidKnightEmerald":true,"BwKitVoidKnightInvisible":false,"BwKitVoidKnightIron":true,"BwKitVoidKnightKeep":0,"BwKitVoidKnightNpcs":false,"BwKitVoidKnightPlayers":true,"BwKitVoidKnightRange":30,"BwKitVoidKnightTargetPriority":"Players","BwKitVoidKnightWalls":true,"BwKitVulcan":true,"BwKitVulcanInvisible":false,"BwKitVulcanNpcs":false,"BwKitVulcanPlayers":true,"BwKitVulcanRange":500,"BwKitVulcanSort":"Distance","BwKitVulcanTargetPriority":"Players","BwKitVulcanWalls":true,"BwKitWarden":true,"BwKitWardenRange":25,"BwKitWarrior":true,"BwKitWarriorCount":1,"BwKitWarriorRange":14,"BwKitWhim":true,"BwKitWhimCast":true,"BwKitWhimInvisible":false,"BwKitWhimNotify":true,"BwKitWhimNpcs":false,"BwKitWhimPlayers":true,"BwKitWhimRange":22,"BwKitWhimRateHigh":0.12,"BwKitWhimRateLow":0.05,"BwKitWhimSwitch":0.02,"BwKitWhimTargetPriority":"Players","BwKitWhimTomeDelay":0.5,"BwKitWhimTomeRange":10,"BwKitWhimTomes":true,"BwKitWhimWalls":true,"BwKitWhisper":true,"BwKitWhisperAuto":false,"BwKitWhisperCircle":false,"BwKitWhisperCircleAlpha":0.5,"BwKitWhisperCircleFilled":false,"BwKitWhisperCircleHue":0,"BwKitWhisperCircleSat":0,"BwKitWhisperCircleThickness":1,"BwKitWhisperCircleVal":1,"BwKitWhisperFly":true,"BwKitWhisperFov":150,"BwKitWhisperFovCheck":false,"BwKitWhisperHeal":true,"BwKitWhisperHealth":99,"BwKitWhisperTeammate":"","BwKitXurot":true,"BwKitXurotDelay":0.5,"BwKitXurotRange":120,"BwKitYeti":true,"BwKitYetiCount":1,"BwKitYetiRange":30,"BwKitYuzi":true,"BwKitZeno":true,"BwKitZenoAfk":false,"BwKitZenoDelay":0.5,"BwKitZenoHeld":true,"BwKitZenoInvisible":false,"BwKitZenoNpcs":false,"BwKitZenoPlayers":true,"BwKitZenoRange":35,"BwKitZenoSort":"Distance","BwKitZenoStorm":false,"BwKitZenoStrike":true,"BwKitZenoTargetPriority":"Players","BwKitZenoWalls":true,"BwKitZenoWave":false,"BwKitZenoWaveRange":12,"BwKitZephyr":true,"BwKitZephyrLead":0.15,"BwKitZola":true,"BwKitZolaMode":"On See","BwKitZolaNpcs":false,"BwKitZolaRange":30,"BwKrystal":true,"BwKrystalKit":true,"BwLongJump":false,"BwLongJumpCamera":false,"BwLongJumpShowProgressbar":true,"BwLongJumpSpeed":37,"BwMatchDodge":false,"BwMatchDodgeList":"","BwMatchDodgeMode":"Auto","BwMatchDodgePlayers":false,"BwMatchDodgeRank":true,"BwMatchDodgeSkill":true,"BwMatchDodgeTimeout":45,"BwMatchHistory":false,"BwMemory":false,"BwMotionBlur":false,"BwMotionBlurMax":14,"BwMotionBlurMove":0,"BwMotionBlurSmooth":100,"BwMotionBlurStrength":3,"BwNickHider":false,"BwNickHiderHideKit":false,"BwNickHiderLevel":false,"BwNickHiderName":"hidden","BwNickHiderOthers":false,"BwNickHiderTags":false,"BwNoClickDelay":true,"BwNoClickDelayCps":20,"BwNoClickDelayDrill":true,"BwNoClickDelayLock":false,"BwNoFall":true,"BwNoFallBack":true,"BwNoFallBackHigh":0.2,"BwNoFallBackLow":0.1,"BwNoFallDamage":0,"BwNoFallFireball":true,"BwNoFallLegitSwitch":true,"BwNoFallMode":"Blatant","BwNoFallPearl":true,"BwNoFallTrigger":10,"BwNoSlow":true,"BwNuker":true,"BwNukerAngle":60,"BwNukerAnimation":"No Animation","BwNukerBeds":true,"BwNukerBeehive":true,"BwNukerBlocks":"","BwNukerBox":true,"BwNukerCrosshair":false,"BwNukerCustomBar":true,"BwNukerDelay":0.25,"BwNukerEffects":true,"BwNukerLegit":true,"BwNukerLegitSwitch":false,"BwNukerLuckyBlocks":true,"BwNukerOre":true,"BwNukerOwn":false,"BwNukerPlayerCheck":false,"BwNukerRange":30,"BwNukerRate":60,"BwNukerShowBlockBreaking":false,"BwNukerSort":"Health","BwNukerSwitchHigh":0.3,"BwNukerSwitchLow":0.15,"BwNukerTesla":true,"BwNukerTools":false,"BwPearlAggro":false,"BwPearlAggroBack":true,"BwPearlAggroBackHigh":0.2,"BwPearlAggroBackLow":0.1,"BwPearlAggroCheck":true,"BwPearlAggroCooldown":1,"BwPearlAggroFast":true,"BwPearlAggroHealth":0,"BwPearlAggroHeld":false,"BwPearlAggroLegit":true,"BwPearlAggroLimit":150,"BwPearlAggroWait":false,"BwPhaseMine":true,"BwPhasePlace":true,"BwPickUp":true,"BwPickUpFeet":false,"BwPickUpRange":10,"BwPing":true,"BwPotionStatus":false,"BwPotionStatusBack":true,"BwPotionStatusBackAlpha":0.5,"BwPotionStatusBackHue":0.44,"BwPotionStatusBackSat":1,"BwPotionStatusBackVal":0,"BwPotionStatusPositive":true,"BwProjAim":true,"BwProjAimBlacklist":"telepearl","BwProjAimCharge":true,"BwProjAimFov":1000,"BwProjAimFovAlpha":0.5,"BwProjAimFovFilled":false,"BwProjAimFovHue":0.44,"BwProjAimFovSat":0,"BwProjAimFovThickness":1,"BwProjAimFovVal":1,"BwProjAimInvisible":false,"BwProjAimKit":true,"BwProjAimLeadH":1,"BwProjAimLeadV":1,"BwProjAimMilo":true,"BwProjAimNpcs":false,"BwProjAimOther":true,"BwProjAimPart":"Root","BwProjAimPlayers":true,"BwProjAimPots":true,"BwProjAimRange":1000,"BwProjAimShowFov":false,"BwProjAimTargetPriority":"Players","BwProjAimWalls":true,"BwProjAura":true,"BwProjAuraAfk":false,"BwProjAuraDelayMax":0.12,"BwProjAuraDelayMin":0.05,"BwProjAuraInvisible":false,"BwProjAuraKit":false,"BwProjAuraNpcs":false,"BwProjAuraPart":"Root","BwProjAuraPlayers":true,"BwProjAuraProjectiles":"arrow,snowball","BwProjAuraRange":50,"BwProjAuraTargetPriority":"Players","BwProjAuraWalls":true,"BwProjectileAimbotTargetMode":"Distance","BwPromptReach":true,"BwPromptReachExtra":5,"BwReach":true,"BwReachAirMax":100,"BwReachAirMin":100,"BwReachAttack":18,"BwReachBreak":true,"BwReachBreakRange":18,"BwReachDisplay":false,"BwReachPlace":true,"BwReachPlaceRange":24,"BwReachSword":true,"BwScaffold":false,"BwScaffoldAlpha":1,"BwScaffoldCount":false,"BwScaffoldDiagonal":true,"BwScaffoldDown":true,"BwScaffoldExpand":1,"BwScaffoldFillColorAlpha":0.4,"BwScaffoldFillColorHue":0.44,"BwScaffoldFillColorSat":0,"BwScaffoldFillColorVal":1,"BwScaffoldHud":"0,60","BwScaffoldHue":0.44,"BwScaffoldItems":false,"BwScaffoldMouse":false,"BwScaffoldSat":1,"BwScaffoldTower":true,"BwScaffoldTowerMode":"Jump","BwScaffoldVal":0,"BwScaffoldVisual":false,"BwSetEmote":false,"BwSetEmoteEmote":"nightmare","BwShaders":false,"BwShadersMode":"Roblox","BwShadersMoonCycle":"Auto","BwShadersQuality":"High","BwShadersTime":"Day","BwShadersWeather":"Clear","BwSilentAim":true,"BwSilentAimBlacklist":"telepearl","BwSilentAimFOVColorAlpha":0.5,"BwSilentAimFOVColorHue":0.44,"BwSilentAimFOVColorSat":0,"BwSilentAimFOVColorVal":1,"BwSilentAimFOVFilled":false,"BwSilentAimFOVThickness":1,"BwSilentAimFov":1000,"BwSilentAimHeadHigh":0,"BwSilentAimHeadLow":0,"BwSilentAimHitHigh":100,"BwSilentAimHitLow":100,"BwSilentAimInvisible":false,"BwSilentAimKit":true,"BwSilentAimLeadH":1,"BwSilentAimLeadV":1,"BwSilentAimMilo":true,"BwSilentAimMode":"Distance","BwSilentAimNpcs":false,"BwSilentAimOther":true,"BwSilentAimPart":"Root","BwSilentAimPlayers":true,"BwSilentAimPots":true,"BwSilentAimRange":1000,"BwSilentAimServerSideOnly":false,"BwSilentAimShowFOV":false,"BwSilentAimTargetPriority":"Players","BwSilentAimWalls":true,"BwSilentAuraAimDirectionColorAlpha":1,"BwSilentAuraAimDirectionColorHue":0.44,"BwSilentAuraAimDirectionColorSat":1,"BwSilentAuraAimDirectionColorVal":1,"BwSilentAuraPerfectSwing":true,"BwSilentAuraTargetArea":"Center","BwSkinChanger":false,"BwSkinChangerApple":"None","BwSkinChangerAxe":"None","BwSkinChangerBee":"None","BwSkinChangerBeeNet":"None","BwSkinChangerBeehive":"None","BwSkinChangerBeehiveGrenade":"None","BwSkinChangerBow":"None","BwSkinChangerCameraTurret":"None","BwSkinChangerCannon":"None","BwSkinChangerClusterBomb":"None","BwSkinChangerCritStar":"None","BwSkinChangerCrossbow":"None","BwSkinChangerDao":"None","BwSkinChangerDefenseScanner":"None","BwSkinChangerDrawbridge":"None","BwSkinChangerDrone":"None","BwSkinChangerExplosiveTrap":"None","BwSkinChangerFishingRod":"None","BwSkinChangerFrostCrystal":"None","BwSkinChangerFrostedSnowball":"None","BwSkinChangerFrostyHammer":"None","BwSkinChangerGoldenApple":"None","BwSkinChangerGuitar":"None","BwSkinChangerGumdropBouncePad":"None","BwSkinChangerGunBlade":"None","BwSkinChangerHammer":"None","BwSkinChangerHarpoon":"None","BwSkinChangerHeadhunter":"None","BwSkinChangerIceSword":"None","BwSkinChangerInfernalSaber":"None","BwSkinChangerInfernalShield":"None","BwSkinChangerJadeHammer":"None","BwSkinChangerLasso":"None","BwSkinChangerLightSword":"None","BwSkinChangerMinerPickaxe":"None","BwSkinChangerNecromancerStaff":"None","BwSkinChangerNoctiumBlade":"None","BwSkinChangerOilSpitter":"None","BwSkinChangerOwlOrb":"None","BwSkinChangerPickaxe":"None","BwSkinChangerPie":"None","BwSkinChangerRageblade":"None","BwSkinChangerRaven":"None","BwSkinChangerScaffold":"None","BwSkinChangerSnapTrap":"None","BwSkinChangerSoulvineFlower":"None","BwSkinChangerSpirit":"None","BwSkinChangerSpiritDagger":"None","BwSkinChangerSpiritLantern":"None","BwSkinChangerSpiritStaff":"None","BwSkinChangerSword":"None","BwSkinChangerTablet":"None","BwSkinChangerTearbloomFlower":"None","BwSkinChangerTinkerWeapon":"None","BwSkinChangerVacuum":"None","BwSkinChangerVenomTrap":"None","BwSkinChangerVitalityStar":"None","BwSkinChangerWarlockStaff":"None","BwSkinChangerWarriorArmor":"None","BwSkinChangerWizardStaff":"None","BwSpeed":true,"BwSpeedAlwaysJump":false,"BwSpeedAuto":true,"BwSpeedBoost":false,"BwSpeedExtra":10,"BwSpeedJump":false,"BwSpeedMode":"Blatant","BwSpeedValue":23,"BwSpeedWall":true,"BwSpeedmeter":false,"BwSpider":true,"BwSpiderClimb":false,"BwSpiderMode":"Velocity","BwSpiderSpeed":30,"BwSprint":true,"BwStaffChat":true,"BwStaffClan":true,"BwStaffDetector":true,"BwStaffDetectorCompact":true,"BwStaffDetectorProfile":"default","BwStaffGroup":true,"BwStaffMode":"Notify","BwStaffUsers":true,"BwStaffViewer":false,"BwStorageESPShowAmount":false,"BwStorageEsp":true,"BwStorageEspAlpha":0.5,"BwStorageEspBackground":true,"BwStorageEspHue":0.44,"BwStorageEspItems":"","BwStorageEspSat":1,"BwStorageEspVal":0,"BwStunDisabler":true,"BwStunDizzy":true,"BwStunEffects":true,"BwStunFear":true,"BwStunLandmines":true,"BwStunLasso":true,"BwStunLassoChance":100,"BwStunLassoTargeting":false,"BwStunPortals":false,"BwStunTeleport":false,"BwStunTraps":true,"BwStunVignettes":true,"BwTimeChanger":false,"BwTimeChangerTime":12,"BwTrigger":false,"BwTriggerAfk":false,"BwTriggerAngle":0,"BwTriggerBotGUICheck":false,"BwTriggerBoxSpeed":0.9,"BwTriggerBoxStyle":"Bounce","BwTriggerColorAlpha":0.5,"BwTriggerColorHue":0.6,"BwTriggerColorSat":1,"BwTriggerColorVal":1,"BwTriggerContinue":false,"BwTriggerContinueTime":0.4,"BwTriggerCpsMax":7,"BwTriggerCpsMin":7,"BwTriggerFirstHit":false,"BwTriggerInvisible":false,"BwTriggerItems":true,"BwTriggerMouse":false,"BwTriggerNpcs":true,"BwTriggerPlayers":true,"BwTriggerRange":18,"BwTriggerRegion":true,"BwTriggerShow":false,"BwTriggerTargetPriority":"Players","BwTriggerWalls":true,"BwVelocity":true,"BwVelocityAfk":false,"BwVelocityAfkTime":10,"BwVelocityChanceMax":100,"BwVelocityChanceMin":100,"BwVelocityHorizontal":0,"BwVelocityInvisible":false,"BwVelocityNpcs":false,"BwVelocityPlayers":true,"BwVelocityTargetPriority":"Players","BwVelocityTargeting":false,"BwVelocityVertical":0,"BwVelocityWalls":false,"BwViewModel":false,"BwViewModelDepth":0.8,"BwViewModelFillAlpha":0.5,"BwViewModelFillHue":0.44,"BwViewModelFillSat":0,"BwViewModelFillVal":1,"BwViewModelHorizontal":0.8,"BwViewModelNoBob":true,"BwViewModelOutlineAlpha":1,"BwViewModelOutlineHue":0.44,"BwViewModelOutlineSat":1,"BwViewModelOutlineVal":0,"BwViewModelRotX":0,"BwViewModelRotY":0,"BwViewModelRotZ":0,"BwViewModelSize":1,"BwViewModelVertical":-0.2,"BwViewModelVisuals":false,"BwVoidDrop":false,"BwVoidDropOwl":true,"BwVoidDropPearl":false,"BwVoidDropReset":false,"BwWinEffect":false,"BwWinEffectName":""}]==],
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
					if not isfile(profilePath(name)) or Config.BuiltinProfiles ~= BUILTIN_STAMP then
						writefile(profilePath(name), text)
					end
				end
				Config.BuiltinProfiles = BUILTIN_STAMP
			end)
		end
		drawProfiles()
		--- Like the category rows: the Profiles row is in the accent colour only while its window is open.
		local function paintProfileRow()
			profileCaption.TextColor3 = profiles.Visible and accent() or P.Text
		end
		profileRow.MouseButton1Click:Connect(function()
			profiles.Visible = not profiles.Visible
			remember("Profiles", "hidden", not profiles.Visible)
			paintProfileRow()
		end)
		task.spawn(function()
			while token == v4Token and screen.Parent do
				task.wait(0.3)
				if screen.Enabled then
					paintProfileRow()
				end
			end
		end)
		-- ── search: a bar of its own at the top; matches are listed under it ──
		local searchBar = make("Frame", { Name = "Search", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, s(13)), Size = UDim2.fromOffset(WIDTH, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = P.Panel, BorderSizePixel = 0, Visible = Config.V4SearchStyle ~= "None" }, screen)
		make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, searchBar)
		make("UIStroke", { Color = P.Stroke, Thickness = 1, Transparency = 0.8 }, searchBar)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, searchBar)
		local searchTop = make("Frame", { Size = UDim2.new(1, 0, 0, s(37)), BackgroundTransparency = 1, LayoutOrder = 0 }, searchBar)
		local legitSwitch = label({ Name = "LegitSwitch", Position = UDim2.fromOffset(s(8), s(8)), Size = UDim2.fromOffset(s(29), s(22)), Text = "" }, searchTop, "TextButton")
		do
			local image, wide, high = UI.logo("mark")
			if image then
				local tall = s(16)
				make("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(math.floor(tall * wide / high + 0.5), tall), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, legitSwitch)
			else
				glyph(legitSwitch, "Overlays", 0)(accent())
			end
		end
		make("Frame", { Position = UDim2.fromOffset(s(43), s(13)), Size = UDim2.fromOffset(math.max(1, s(2)), s(12)), BackgroundColor3 = P.Off, BorderSizePixel = 0 }, searchTop)
		local search = make("TextBox", { Name = "Box", Position = UDim2.fromOffset(s(50), 0), Size = UDim2.fromOffset(s(140), s(37)), Text = "", PlaceholderText = "", ClearTextOnFocus = false, FontFace = SANS, TextSize = s(12), TextColor3 = P.Text, BorderSizePixel = 0, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left }, searchTop)
		glyph(searchTop, "Search", s(195), s(18))(P.Icon)
		local results = make("Frame", { Name = "Results", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1 }, searchBar)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, results)
		-- ── Legit window: the 700 x 380 grid the search bar's left sign opens (measured from the reference menu:
		-- cards 163 x 114 with 6 between, tabs Favorite / All / HUD / Game, search box, settings panel on its right) ──
		do
			local HUD = { Clock = true, Compass = true, Coords = true, FFlagEditor = true, FPS = true, FPSUnlocker = true, Keystrokes = true, Memory = true, MotionBlur = true, Ping = true, Speedmeter = true, TexturePacks = true }
			local light = Config.V4Theme == "Light"
			local bright = light and P.Text or Color3.new(1, 1, 1)
			local legitGui = make("Frame", { Name = "LegitGui", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, screen)
			local frame = label({ Name = "LegitWindow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(700), s(380)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Main, AutoButtonColor = false }, legitGui, "TextButton")
			make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, frame)
			make("UIStroke", { Color = Color3.fromHex("555555"), Thickness = 1, Transparency = 0.8 }, frame)
			do
				local image, wide, high = UI.logo("mark")
				if image then
					make("ImageLabel", { Position = UDim2.fromOffset(s(18), s(11)), Size = UDim2.fromOffset(math.floor(s(16) * wide / high + 0.5), s(16)), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit }, frame)
				end
			end
			local close = label({ Name = "Close", Position = UDim2.fromOffset(s(665), s(7)), Size = UDim2.fromOffset(s(24), s(24)), Text = "\u{00D7}", TextSize = s(20), TextColor3 = Color3.fromHex("5A5A5A"), TextXAlignment = Enum.TextXAlignment.Center }, frame, "TextButton")
			artFollow(close, "close")
			-- search box
			local box = make("Frame", { Name = "Search", Position = UDim2.fromOffset(s(447), s(42)), Size = UDim2.fromOffset(s(242), s(29)), BackgroundColor3 = P.Panel, BorderSizePixel = 0 }, frame)
			make("UICorner", { CornerRadius = UDim.new(0, s(4)) }, box)
			make("UIStroke", { Color = P.Hover, Thickness = 1 }, box)
			local find = make("TextBox", { Position = UDim2.fromOffset(s(8), 0), Size = UDim2.fromOffset(s(209), s(29)), Text = "", PlaceholderText = "", ClearTextOnFocus = false, FontFace = SANS, TextSize = s(14), TextColor3 = P.Dim, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left }, box)
			glyph(box, "Search", s(217), s(15))(P.Icon)
			-- grid
			local grid = make("ScrollingFrame", { Name = "Cards", Position = UDim2.fromOffset(s(14), s(76)), Size = UDim2.fromOffset(s(684), s(301)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = math.max(2, s(2)), ScrollBarImageColor3 = P.Icon, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, frame)
			make("UIGridLayout", { CellSize = UDim2.fromOffset(s(163), s(114)), CellPadding = UDim2.fromOffset(s(6), s(6)), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
			local empty = make("Frame", { Name = "Empty", Position = UDim2.fromOffset(s(14), s(76)), Size = UDim2.fromOffset(s(684), s(301)), BackgroundTransparency = 1, Visible = false }, frame)
			label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, s(156)), Size = UDim2.fromOffset(s(200), s(20)), Text = "No Favorites", TextSize = s(16), TextColor3 = Color3.fromHex("5A5A5A"), TextXAlignment = Enum.TextXAlignment.Center }, empty)
			do
				local star = UI.logo("icon_StarB")
				if star then
					make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, s(100)), Size = UDim2.fromOffset(s(44), s(44)), BackgroundTransparency = 1, Image = star, ImageColor3 = P.Text, ScaleType = Enum.ScaleType.Fit }, empty)
				end
			end
			-- tabs
			local tab, tabs = "All", {}
			local refresh
			for _, spec in ipairs({ { "Favorite", 25 }, { "All", 101 }, { "HUD", 149 }, { "Game", 208 } }) do
				local button = label({ Name = spec[1], Position = UDim2.fromOffset(s(spec[2]), s(46)), Size = UDim2.fromOffset(s(#spec[1] * 6), s(20)), Text = spec[1], TextSize = s(12), TextColor3 = P.Dim, TextXAlignment = Enum.TextXAlignment.Left }, frame, "TextButton")
				-- as wide as its own text (the dotted underline is cut to that width, plus 2)
				local function fitTab()
					if button.TextBounds.X > 0 then
						button.Size = UDim2.fromOffset(button.TextBounds.X, s(20))
					end
				end
				own(button:GetPropertyChangedSignal("TextBounds"):Connect(fitTab))
				task.defer(fitTab)
				local line = make("Frame", { Name = "Underline", Position = UDim2.new(0, 0, 0, s(17)), Size = UDim2.new(1, s(2), 0, math.max(2, s(2))), BackgroundTransparency = 1, ClipsDescendants = true, Visible = false }, button)
				for dot = 0, 14 do
					make("Frame", { Position = UDim2.fromOffset(dot * math.max(4, s(4)), 0), Size = UDim2.fromOffset(math.max(2, s(2)), math.max(2, s(2))), BackgroundColor3 = P.Text, BorderSizePixel = 0 }, line)
				end
				tabs[spec[1]] = { button = button, line = line }
				button.MouseButton1Click:Connect(function()
					tab = spec[1]
					refresh()
				end)
			end
			-- settings panel on the right of the window
			local shade = label({ Name = "Settings", Size = UDim2.fromScale(1, 1), Text = "", BackgroundTransparency = 1, Visible = false, AutoButtonColor = false, ZIndex = 5 }, frame, "TextButton")
			local panel = label({ Name = "Panel", Position = UDim2.fromOffset(s(700), 0), Size = UDim2.fromOffset(s(220), s(380)), Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Main, AutoButtonColor = false, ZIndex = 5 }, shade, "TextButton")
			make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, panel)
			make("UIStroke", { Color = Color3.fromHex("555555"), Thickness = 1, Transparency = 0.8 }, panel)
			local panelTitle = label({ Position = UDim2.fromOffset(s(36), s(12)), Size = UDim2.fromOffset(s(120), s(20)), Text = "", TextSize = s(13), TextColor3 = P.Dim }, panel)
			local back = label({ Position = UDim2.fromOffset(s(6), s(8)), Size = UDim2.fromOffset(s(26), s(26)), Text = "<", TextSize = s(14), TextColor3 = P.Icon, TextXAlignment = Enum.TextXAlignment.Center }, panel, "TextButton")
			local bindButton = label({ Name = "Bind", Position = UDim2.fromOffset(s(186), s(8)), Size = UDim2.fromOffset(s(22), s(26)), Text = "", TextSize = s(12), TextColor3 = P.Text, TextXAlignment = Enum.TextXAlignment.Center }, panel, "TextButton")
			local bindMark
			do
				local image = UI.logo("ui_bind") or UI.logo("icon_Bind")
				if image then
					bindMark = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(16), s(15)), BackgroundTransparency = 1, Image = image, ImageColor3 = P.Icon, ScaleType = Enum.ScaleType.Fit }, bindButton)
				end
			end
			local favButton = label({ Name = "Favorite", Position = UDim2.fromOffset(s(162), s(10)), Size = UDim2.fromOffset(s(22), s(22)), Text = "" }, panel, "TextButton")
			local paintFav = glyph(favButton, "StarB", s(3))
			local children = make("ScrollingFrame", { Name = "Children", Position = UDim2.fromOffset(0, s(41)), Size = UDim2.fromOffset(s(220), s(335)), BackgroundColor3 = P.Main, BorderSizePixel = 0, ScrollBarThickness = math.max(2, s(2)), ScrollBarImageColor3 = P.Icon, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
			local opened
			local function closePanel()
				if opened and opened.legitHolder then
					opened.legitHolder.Visible = false
				end
				opened = nil
				shade.Visible = false
			end
			shade.MouseButton1Click:Connect(closePanel)
			back.MouseButton1Click:Connect(closePanel)
			local function openPanel(entry)
				closePanel()
				opened = entry
				panelTitle.Text = entry.name
				if not entry.legitHolder then
					entry.legitRefreshers = {}
					entry.legitHolder = make("Frame", { Name = entry.name, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.options, BorderSizePixel = 0 }, children)
					make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, entry.legitHolder)
					local count = 0
					for index, row in ipairs(shapeRows(entry.rows, entry.name)) do
						local build = BUILDERS[row.kind]
						if build then
							buildWatched(entry, entry.legitHolder, row, index, entry.legitRefreshers)
							count += 1
						end
					end
					if count == 0 then
						label({ Size = UDim2.new(1, 0, 0, s(30)), Text = "   No options", TextSize = s(11), TextColor3 = P.Muted }, entry.legitHolder)
					end
				end
				entry.legitHolder.Visible = true
				fire(entry.legitRefreshers)
				shade.Visible = true
			end
			favButton.MouseButton1Click:Connect(function()
				if opened then
					favorites[opened.name] = not favorites[opened.name] or nil
					Config.V4Favorites = httpService:JSONEncode(favorites)
					paintRow(opened)
					refresh()
				end
			end)
			bindButton.MouseButton1Click:Connect(function()
				if not opened then
					return
				end
				if binding == opened then
					binding = nil
					binds[opened.name] = nil
					Config.V4Binds = httpService:JSONEncode(binds)
				else
					binding = opened
				end
				paintRow(opened)
			end)
			-- cards
			local cards = {}
			for position, entry in ipairs(byCategory.Legit or {}) do
				local card = label({ Name = entry.name, Text = "", BackgroundTransparency = 0, BackgroundColor3 = P.Hover, AutoButtonColor = false, LayoutOrder = (HUD[entry.name] and 0 or 100) + position }, grid, "TextButton")
				make("UICorner", { CornerRadius = UDim.new(0, s(5)) }, card)
				local picture = UI.logo("ui_legit_" .. entry.name:lower()) or UI.logo("card_" .. entry.name) or UI.logo(HUD[entry.name] and "icon_Render" or "icon_Utility")
				local icon = picture and make("ImageLabel", { Position = UDim2.fromOffset(s(18), s(12)), Size = UDim2.fromOffset(s(16), s(16)), BackgroundTransparency = 1, Image = picture, ImageColor3 = P.Star, ScaleType = Enum.ScaleType.Fit }, card)
				local name = label({ Position = UDim2.fromOffset(s(16), s(81)), Size = UDim2.fromOffset(s(140), s(20)), Text = entry.name, TextSize = s(13), TextColor3 = Color3.fromHex("787878"), TextTruncate = Enum.TextTruncate.AtEnd }, card)
				local pill = make("Frame", { Position = UDim2.fromOffset(s(106), s(15)), Size = UDim2.fromOffset(s(22), s(12)), BackgroundColor3 = P.Off, BorderSizePixel = 0 }, card)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
				local knob = make("Frame", { Position = UDim2.fromOffset(s(2), s(2)), Size = UDim2.fromOffset(s(8), s(8)), BackgroundColor3 = P.Main, BorderSizePixel = 0 }, pill)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
				local dots = label({ Name = "Dots", Position = UDim2.fromOffset(s(132), s(9)), Size = UDim2.fromOffset(s(22), s(24)), Text = "" }, card, "TextButton")
				art(dots, "overlaydots", { ImageColor3 = Color3.fromHex("787378") })
				local record = { entry = entry, card = card, shown = nil }
				function record.paint(animate)
					local on = Config[entry.key] == true
					if record.shown == on then
						return
					end
					record.shown = on
					local goal = { Position = UDim2.fromOffset(s(on and 12 or 2), s(2)) }
					if animate then
						tweenService:Create(knob, TWEEN, goal):Play()
						tweenService:Create(pill, TWEEN, { BackgroundColor3 = on and accent() or P.Off }):Play()
					else
						knob.Position, pill.BackgroundColor3 = goal.Position, on and accent() or P.Off
					end
					name.TextColor3 = on and bright or Color3.fromHex("787878")
					if icon then
						icon.ImageColor3 = on and bright or P.Star
					end
				end
				card.MouseButton1Click:Connect(function()
					Config[entry.key] = not (Config[entry.key] == true)
					record.paint(true)
					paintRow(entry)
					if alertToggle then
						alertToggle(entry)
					end
					pcall(UI.refreshAll)
				end)
				card.MouseButton2Click:Connect(function()
					openPanel(entry)
				end)
				dots.MouseButton1Click:Connect(function()
					openPanel(entry)
				end)
				card.MouseEnter:Connect(function()
					card.BackgroundColor3 = P.Raised
					if showTip and tipFor then
						local text = tipFor(entry)
						if text then
							showTip(card, text)
						end
					end
				end)
				card.MouseLeave:Connect(function()
					card.BackgroundColor3 = P.Hover
					if hideTip then
						hideTip(card)
					end
				end)
				table.insert(cards, record)
			end
			function refresh()
				local wanted = find.Text:lower():gsub("%s", "")
				local shown = 0
				for _, record in ipairs(cards) do
					local name = record.entry.name
					local fits = (tab == "All") or (tab == "Favorite" and favorites[name] == true) or (tab == "HUD" and HUD[name] == true) or (tab == "Game" and not HUD[name])
					if fits and wanted ~= "" and not name:lower():find(wanted, 1, true) then
						fits = false
					end
					record.card.Visible = fits
					shown += fits and 1 or 0
					record.paint(false)
				end
				empty.Visible = shown == 0 and tab == "Favorite"
				for name, parts in pairs(tabs) do
					parts.button.TextColor3 = name == tab and bright or Color3.fromHex("A3A3A3")
					parts.line.Visible = name == tab
				end
			end
			find:GetPropertyChangedSignal("Text"):Connect(function()
				refresh()
			end)
			-- showing it swaps it with the click menu, as in the reference
			local hiddenFrames = {}
			local function showLegit(shown)
				if shown == legitGui.Visible then
					return
				end
				if shown then
					table.clear(hiddenFrames)
					for _, child in ipairs(screen:GetChildren()) do
						if child:IsA("GuiObject") and child ~= legitGui and child.Visible and child.Name ~= "Tip" then
							hiddenFrames[child] = true
							child.Visible = false
						end
					end
					refresh()
				else
					closePanel()
					for child in pairs(hiddenFrames) do
						if child.Parent then
							child.Visible = true
						end
					end
					table.clear(hiddenFrames)
				end
				legitGui.Visible = shown
			end
			BW.v4Legit = showLegit
			close.MouseButton1Click:Connect(function()
				showLegit(false)
			end)
			legitSwitch.MouseButton1Click:Connect(function()
				if Config.V4Legit ~= false then
					showLegit(true)
				end
			end)
			-- keep the cards and the panel's buttons in step with changes made elsewhere (binds, profiles)
			task.spawn(function()
				while token == v4Token and screen.Parent do
					task.wait(0.25)
					if legitGui.Visible and screen.Enabled then
						for _, record in ipairs(cards) do
							if record.card.Visible then
								record.paint(true)
							end
						end
						if opened then
							paintFav(favorites[opened.name] and Color3.fromRGB(255, 200, 40) or P.Star)
							local key = binds[opened.name]
							local capturing = binding == opened
							bindButton.Text = capturing and "\u{00D7}" or (key and tostring(key):sub(1, 3) or "")
							if bindMark then
								bindMark.Visible = not capturing and key == nil
							end
						end
					elseif not screen.Enabled and legitGui.Visible then
						-- the menu was closed while the grid was up: next time it opens on the click menu again
						showLegit(false)
					end
				end
			end)
		end
		function applyFilter()
			local wanted = search.Text:lower():gsub("%s", "")
			for _, child in ipairs(results:GetChildren()) do
				if child:IsA("TextButton") then
					child:Destroy()
				end
			end
			local count = 0
			for _, entry in ipairs(rows) do
				local favorite = true
				entry.row.Visible = favorite
				if entry.holder and not favorite then
					entry.holder.Visible = false
				end
				if wanted ~= "" and count < 9 and entry.name:lower():find(wanted, 1, true) then
					count += 1
					local item = label({ Name = entry.name, Size = UDim2.new(1, 0, 0, ROW), Text = "", BackgroundTransparency = 0, BackgroundColor3 = Config[entry.key] == true and accent() or P.Main, LayoutOrder = count }, results, "TextButton")
					local text = label({ Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(1, -PAD * 2, 1, 0), Text = entry.name, TextColor3 = Config[entry.key] == true and P.OnAccent or P.Dim }, item)
					label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, 0), Size = UDim2.fromOffset(s(70), ROW), Text = NAMES[entry.category] or entry.category, TextSize = s(11), TextColor3 = Config[entry.key] == true and P.OnAccent or P.Muted, TextXAlignment = Enum.TextXAlignment.Right }, item)
					item.MouseButton1Click:Connect(function()
						Config[entry.key] = not (Config[entry.key] == true)
						local on = Config[entry.key] == true
						item.BackgroundColor3, text.TextColor3 = on and accent() or P.Main, on and P.OnAccent or P.Dim
						paintRow(entry)
						if alertToggle then
							alertToggle(entry)
						end
						pcall(UI.refreshAll)
					end)
				end
			end
		end
		search:GetPropertyChangedSignal("Text"):Connect(applyFilter)
		-- ── settings: the ring button turns the main window into its settings pages ──
		local views, viewRefresh, currentView = {}, {}, "Home"
		local paintBack, backBox = glyph(mainHeader, "Back", PAD, s(21))
		paintBack(P.Icon)
		local backArrow = label({ Size = UDim2.fromScale(1, 1), Text = "<", TextSize = s(11), TextColor3 = P.Panel, FontFace = SANS_BOLD, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2 }, backBox, "TextButton")
		local closeButton = label({ Name = "Close", Position = UDim2.fromOffset(s(192), s(11)), Size = UDim2.fromOffset(s(20), s(20)), Text = "\u{00D7}", TextSize = s(17), TextColor3 = Color3.fromRGB(251, 251, 251), TextTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Center, Visible = false }, mainHeader, "TextButton")
		artFollow(closeButton, "closemini")
		backBox.Visible = false
		local PARENT = { Settings = "Home", General = "Settings", GUI = "Settings", Notifications = "Settings" }
		local homeHeight = 0
		local function view(name)
			local frame = make("Frame", { Name = name, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = P.Main, BorderSizePixel = 0, Visible = false, LayoutOrder = 50 }, mainBody)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
			make("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = -1 }, frame)
			views[name], viewRefresh[name] = frame, {}
			return frame, viewRefresh[name]
		end
		local spacer = make("Frame", { Name = "Spacer", Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = P.Main, BorderSizePixel = 0, LayoutOrder = 60, Visible = false }, mainBody)
		local showView
		local function sizeView()
			-- a settings page is at least as tall as the home list; the strip stays only while the page fits
			local frame = views[currentView]
			if not frame then
				spacer.Visible, strip.Visible = false, true
				return
			end
			local room = homeHeight - frame.AbsoluteSize.Y
			spacer.Visible = room > 0
			spacer.Size = UDim2.new(1, 0, 0, math.max(room, 0))
			strip.Visible = room >= 0
		end
		function showView(name)
			if currentView == "Home" then
				local total = 0
				for _, part in ipairs(homeParts) do
					total += part.AbsoluteSize.Y
				end
				homeHeight = total > 0 and total or homeHeight
			end
			currentView = name
			local home = name == "Home"
			for _, part in ipairs(homeParts) do
				part.Visible = home
			end
			for key, frame in pairs(views) do
				frame.Visible = key == name
			end
			if logo then
				logo.Visible = home
			end
			gear.Visible, backBox.Visible, closeButton.Visible = home, not home, not home
			mainCaption.Text = home and (logo and "" or "Potent Hub") or name
			mainCaption.Position = UDim2.fromOffset(home and PAD or s(36), s(21))
			if viewRefresh[name] then
				fire(viewRefresh[name])
			end
			task.defer(sizeView)
			task.delay(0.1, sizeView)
		end
		gear.MouseButton1Click:Connect(function()
			showView("Settings")
		end)
		backArrow.MouseButton1Click:Connect(function()
			showView(PARENT[currentView] or "Home")
		end)
		closeButton.MouseButton1Click:Connect(function()
			showView("Home")
		end)
		local function navRow(parent, text, order, target)
			local button = label({ Name = text, Size = UDim2.new(1, 0, 0, ROW), Text = "", LayoutOrder = order }, parent, "TextButton")
			local caption = label({ Position = UDim2.fromOffset(s(10), 0), Size = UDim2.new(1, -s(40), 1, 0), Text = text, TextColor3 = P.Dim }, button)
			local arrow = label({ Position = UDim2.fromOffset(s(196), 0), Size = UDim2.fromOffset(s(12), ROW), Text = ">", TextXAlignment = Enum.TextXAlignment.Center }, button)
			arrowHead(arrow, P.Icon)
			button.MouseEnter:Connect(function()
				caption.TextColor3 = P.Text
			end)
			button.MouseLeave:Connect(function()
				caption.TextColor3 = P.Dim
			end)
			button.MouseButton1Click:Connect(function()
				showView(target)
			end)
		end
		local rebinding = false
		local potentSwitch
		local function rebuild(reopen)
			-- scale and palette are fixed when the windows are made, so a change of either makes them again
			local keep = currentView
			task.defer(function()
				buildV4()
				if BW.v4Show then
					BW.v4Show(reopen and keep or nil)
				end
			end)
		end
		--- A line of color to pick a value on (hue, saturation or brightness), with a round handle.
		local function colorLine(parent, text, order, key, default, colors, refresh)
			local frame = optionRow(parent, 50, order)
			frame.BackgroundTransparency, frame.BackgroundColor3 = 0, P.Panel
			label({ Position = UDim2.fromOffset(s(10), s(2)), Size = UDim2.fromOffset(s(120), s(30)), Text = text, TextSize = s(11), TextColor3 = P.Dim }, frame)
			local trackButton = label({ Position = UDim2.fromOffset(s(10), s(29)), Size = UDim2.fromOffset(s(200), s(18)), Text = "" }, frame, "TextButton")
			local line = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, s(2)), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, trackButton)
			local gradient = make("UIGradient", {}, line)
			local gap = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(24), s(4)), BorderSizePixel = 0, BackgroundColor3 = P.Panel }, trackButton)
			local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s(14), s(14)), BorderSizePixel = 0, BackgroundColor3 = P.Text }, gap)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
			local function paint()
				local value = math.clamp(tonumber(Config[key]) or default, 0, 1)
				gap.Position = UDim2.fromScale((8 + value * 184) / 200, 0.5)
				gradient.Color = colors()
			end
			local sliding = false
			local function setFrom(x)
				Config[key] = math.floor(math.clamp((x - trackButton.AbsolutePosition.X - s(8)) / math.max(trackButton.AbsoluteSize.X - s(16), 1), 0, 1) * 1000 + 0.5) / 1000
				Config.V4Custom = true
				accentNow = computeAccent()
				fire(refresh)
			end
			trackButton.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = true
					setFrom(input.Position.X)
				end
			end)
			own(inputService.InputChanged:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
					setFrom(input.Position.X)
				end
			end))
			own(inputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = false
				end
			end))
			table.insert(refresh, paint)
			return frame
		end
		do
			local frame, refresh = view("Settings")
			navRow(frame, "General", 1, "General")
			navRow(frame, "GUI", 2, "GUI")
			navRow(frame, "Notifications", 3, "Notifications")
			-- the accent: seven set colors on one line, and a custom color underneath when opened
			local themeRow = optionRow(frame, 50, 4)
			label({ Position = UDim2.fromOffset(s(10), s(2)), Size = UDim2.fromOffset(s(52), s(30)), Text = "GUI Theme", TextSize = s(11), TextColor3 = P.Dim }, themeRow)
			local expand = label({ Position = UDim2.fromOffset(s(62), s(9)), Size = UDim2.fromOffset(s(17), s(13)), Text = "v" }, themeRow, "TextButton")
			arrowHead(expand, P.Muted, "downexpandslider")
			local themeHex = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(s(172), s(9)), Size = UDim2.fromOffset(s(62), s(13)), Text = "", TextSize = s(11), TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Right }, themeRow)
			local rainbowButton = label({ Position = UDim2.fromOffset(s(178), s(10)), Size = UDim2.fromOffset(s(12), s(12)), Text = "" }, themeRow, "TextButton")
			local rainbowRing = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(s(10), s(10)), BackgroundTransparency = 1 }, rainbowButton)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, rainbowRing)
			local rainbowLine = make("UIStroke", { Thickness = math.max(1, s(2)), Color = P.Icon }, rainbowRing)
			-- the owner's four arcs in place of the drawn ring
			local rainbowArcs = {}
			for arc = 1, 4 do
				rainbowArcs[arc] = art(rainbowButton, "rainbow_" .. arc, { ImageColor3 = P.Icon })
			end
			if rainbowArcs[1] then
				rainbowLine.Enabled = false
			end
			local themeDot = make("Frame", { Position = UDim2.fromOffset(s(198), s(10)), Size = UDim2.fromOffset(s(12), s(12)), BorderSizePixel = 0 }, themeRow)
			make("UICorner", { CornerRadius = UDim.new(0, s(3)) }, themeDot)
			local themeDotArt = art(themeDot, "colorpreview")
			if themeDotArt then
				themeDot.BackgroundTransparency = 1
			end
			local segments = label({ Position = UDim2.fromOffset(s(10), s(29)), Size = UDim2.fromOffset(s(200), s(18)), Text = "" }, themeRow, "TextButton")
			for index, hex in ipairs(ACCENTS) do
				make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new((index - 1) / 7, 0, 0.5, 0), Size = UDim2.new(1 / 7, -1, 0, s(2)), BackgroundColor3 = Color3.fromHex(hex), BorderSizePixel = 0 }, segments)
			end
			local themeKnob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s(26), s(12)), BorderSizePixel = 0 }, segments)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, themeKnob)
			local themeKnobArt = art(themeKnob, "theme")
			if themeKnobArt then
				themeKnob.BackgroundTransparency = 1
			end
			local custom = make("Frame", { Name = "Custom", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = P.Panel, BorderSizePixel = 0, Visible = Config.V4ThemeOpen == true, LayoutOrder = 5 }, frame)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, custom)
			local hueRow = colorLine(custom, "Custom color", 1, "V4Hue", 0.46, function()
				local stops = {}
				for index = 0, 6 do
					table.insert(stops, ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(math.min(index / 6, 0.999), 0.9, 0.9)))
				end
				return ColorSequence.new(stops)
			end, refresh)
			local reset = label({ Position = UDim2.fromOffset(s(168), s(5)), Size = UDim2.fromOffset(s(45), s(20)), Text = "RESET", TextSize = s(11), TextColor3 = P.Dim, TextXAlignment = Enum.TextXAlignment.Center }, hueRow, "TextButton")
			colorLine(custom, "Saturation", 2, "V4Sat", 0.96, function()
				local hue = tonumber(Config.V4Hue) or 0.46
				return ColorSequence.new(Color3.fromHSV(hue, 0, 0.7), Color3.fromHSV(hue, 1, 0.9))
			end, refresh)
			colorLine(custom, "Vibrance", 3, "V4Vib", 0.52, function()
				local hue = tonumber(Config.V4Hue) or 0.46
				return ColorSequence.new(Color3.fromHSV(hue, 0.9, 0.1), Color3.fromHSV(hue, 0.9, 1))
			end, refresh)
			reset.MouseButton1Click:Connect(function()
				Config.V4Custom, Config.V4Rainbow = false, false
				accentNow = computeAccent()
				fire(refresh)
			end)
			expand.MouseButton1Click:Connect(function()
				Config.V4ThemeOpen = not (Config.V4ThemeOpen == true)
				custom.Visible = Config.V4ThemeOpen == true
				expand.Text = custom.Visible and "^" or "v"
				task.defer(sizeView)
			end)
			expand.Text = custom.Visible and "^" or "v"
			rainbowButton.MouseButton1Click:Connect(function()
				Config.V4Rainbow = not (Config.V4Rainbow == true)
				accentNow = computeAccent()
				fire(refresh)
			end)
			local picking = false
			local function pick(x)
				local index = math.clamp(math.floor((x - segments.AbsolutePosition.X) / math.max(segments.AbsoluteSize.X, 1) * 7) + 1, 1, 7)
				Config.V4Accent, Config.V4Custom, Config.V4Rainbow = index, false, false
				accentNow = computeAccent()
				fire(refresh)
			end
			segments.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					picking = true
					pick(input.Position.X)
				end
			end)
			own(inputService.InputChanged:Connect(function(input)
				if picking and input.UserInputType == Enum.UserInputType.MouseMovement then
					pick(input.Position.X)
				end
			end))
			own(inputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					picking = false
				end
			end))
			local bindRow = label({ Name = "Rebind GUI", Size = UDim2.new(1, 0, 0, ROW), Text = "", LayoutOrder = 6 }, frame, "TextButton")
			label({ Position = UDim2.fromOffset(s(10), 0), Size = UDim2.new(0.6, 0, 1, 0), Text = "Rebind GUI", TextColor3 = P.Dim }, bindRow)
			local bindChip = label({ Position = UDim2.fromOffset(s(160), s(10)), Size = UDim2.fromOffset(s(50), s(20)), Text = "", TextSize = s(12), TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0.92, BackgroundColor3 = Color3.new(1, 1, 1), TextTruncate = Enum.TextTruncate.AtEnd }, bindRow)
			make("UICorner", { CornerRadius = UDim.new(0, s(4)) }, bindChip)
			bindRow.MouseButton1Click:Connect(function()
				rebinding = true
				bindChip.Text = "..."
			end)
			local foot = label({ Size = UDim2.new(1, 0, 0, s(16)), Text = "Potent Hub", TextSize = s(10), TextColor3 = P.Muted, TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = 9 }, frame)
			make("UIPadding", { PaddingRight = UDim.new(0, s(4)) }, foot)
			table.insert(refresh, function()
				local index = math.clamp(tonumber(Config.V4Accent) or 4, 1, 7)
				local free = Config.V4Custom == true or Config.V4Rainbow == true
				themeKnob.Position = UDim2.fromScale(((free and 4 or index) - 0.5) / 7, 0.5)
				themeKnob.Visible = themeKnobArt ~= nil or not free
				if themeKnobArt then
					themeKnobArt.Image = UI.logo(free and "ui_customtheme" or "ui_theme") or themeKnobArt.Image
				end
				themeKnob.BackgroundColor3, themeDot.BackgroundColor3 = accent(), accent()
				themeHex.Text = "#" .. accent():ToHex():upper()
				rainbowLine.Color = Config.V4Rainbow == true and accent() or P.Icon
				for _, arc in pairs(rainbowArcs) do
					arc.ImageColor3 = rainbowLine.Color
				end
				if themeDotArt then
					themeDotArt.ImageColor3 = accent()
				end
				if themeKnobArt then
					themeKnobArt.ImageColor3 = (Config.V4Custom == true or Config.V4Rainbow == true) and Color3.new(1, 1, 1) or accent()
				end
				if not rebinding then
					bindChip.Text = tostring(Config.MenuKey):upper()
				end
			end)
		end
		do
			local frame, refresh = view("General")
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
		local sortWindows
		do
			local frame, refresh = view("GUI")
			local again = function()
				rebuild(true)
			end
			optionToggle(frame, { label = "Blur background", key = "V4Blur" }, 1, refresh)
			optionSlider(frame, { label = "Blur intensity", key = "V4BlurSize", min = 1, max = 56, step = 1 }, 2, refresh)
			optionToggle(frame, { label = "HUD blur", key = "V4HudBlur" }, 3, refresh)
			optionToggle(frame, { label = "GUI shadows", key = "V4Shadows" }, 4, refresh)
			optionToggle(frame, { label = "GUI bind indicator", key = "V4BindIcons" }, 5, refresh)
			optionToggle(frame, { label = "Show tooltips", key = "V4Tips" }, 6, refresh)
			optionToggle(frame, { label = "Auto rescale", key = "V4Rescale", changed = again }, 7, refresh)
			if Config.V4Rescale == false then
				optionSlider(frame, { label = "Scale", key = "V4Scale", min = 0.1, max = 2, step = 0.1, changed = again }, 8, refresh)
			end
			optionSlider(frame, { label = "Rainbow speed", key = "V4RainbowSpeed", min = 0.1, max = 10, step = 0.1 }, 9, refresh)
			optionSlider(frame, { label = "Rainbow update rate", key = "V4RainbowRate", min = 1, max = 144, step = 1, format = function(v)
				return v .. " hz"
			end }, 10, refresh)
			optionDropdown(frame, { label = "Theme", key = "V4Theme", list = { "Dark", "Light", "Pink", "Blue" }, changed = again }, 11, refresh)
			optionDropdown(frame, { label = "Search bar style", key = "V4SearchStyle", list = { "Floating", "None" }, changed = function()
				searchBar.Visible = Config.V4SearchStyle ~= "None"
			end }, 12, refresh)
			optionToggle(frame, { label = "Show legit mode", key = "V4Legit" }, 13, refresh)
			local function resetPlaces()
				saved = {}
				Config.V4Windows = ""
				for name, entry in pairs(windows) do
					entry.frame.Position = UDim2.fromOffset(s(entry.x), s(entry.y))
					if name ~= "Main" then
						entry.frame.Visible = not entry.hidden
					end
				end
				return "Done"
			end
			function sortWindows()
				-- open windows in one row after the main window, in menu order; a new row starts when the screen ends
				local x, y, tallest = FIRST, TOP, 0
				local list = {}
				for _, category in ipairs(order) do
					table.insert(list, category)
				end
				table.insert(list, "Profiles")
				windows.Main.frame.Position = UDim2.fromOffset(s(6), s(TOP))
				remember("Main", "x", 6)
				remember("Main", "y", TOP)
				for _, name in ipairs(list) do
					local entry = windows[name]
					if entry and entry.frame.Visible then
						local wide, tall = 220, entry.frame.AbsoluteSize.Y / scale
						if s(x + wide) > view.X and x > FIRST then
							x, y, tallest = FIRST, y + tallest + 10, 0
						end
						entry.frame.Position = UDim2.fromOffset(s(x), s(y))
						remember(name, "x", x)
						remember(name, "y", y)
						x += PITCH
						tallest = math.max(tallest, tall)
					end
				end
				return "Sorted"
			end
			optionButton(frame, { label = "Reset GUI positions", action = resetPlaces }, 14, refresh)
			optionButton(frame, { label = "Sort GUI", action = sortWindows }, 15, refresh)
			optionToggle(frame, { label = "Auto sort tabs", key = "V4AutoSort" }, 16, refresh)
		end
		do
			local frame, refresh = view("Notifications")
			optionToggle(frame, { label = "Notifications", key = "V4Notify" }, 1, refresh)
			optionToggle(frame, { label = "Toggle alert", key = "V4ToggleAlert" }, 2, refresh)
		end
		--- Notification cards, built like the reference's: the owner's card picture with its soft shadow behind,
		-- the icon for the kind (info, warning, alert) with a dark copy under it, a title, a line of text and a thin
		-- line along the bottom that runs out with the time. A card slides in from the right edge, the cards stack
		-- upward from the bottom right corner, and a card slides out again when its time is up.
		local notes = {}
		local NOTE_COLORS = { alert = Color3.fromRGB(250, 50, 56), warning = Color3.fromRGB(236, 129, 44) }
		local NOTE_SLIDE = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local function noteReflow()
			local up = 32
			for _, note in ipairs(notes) do
				up += note.height
				local goal = UDim2.new(1, 0, 1, -s(up))
				if note.card.Position.Y.Offset ~= 0 then
					tweenService:Create(note.card, NOTE_SLIDE, { Position = goal }):Play()
				else
					note.card.Position = goal
				end
				up += 3
			end
		end
		function BW.v4Notify(title, text, seconds, kind)
			local hud = guiParent:FindFirstChild("BedWarsV4Hud")
			if not hud then
				return
			end
			seconds, kind, text = seconds or 4, kind or "info", tostring(text or "")
			local tint = NOTE_COLORS[kind] or Color3.new(1, 1, 1)
			local textService = game:GetService("TextService")
			local okText, textSize = pcall(textService.GetTextSize, textService, text, s(14), Enum.Font.Gotham, Vector2.new(s(200), 1000))
			local okTitle, titleSize = pcall(textService.GetTextSize, textService, tostring(title), s(14), Enum.Font.GothamMedium, Vector2.new(1000, 1000))
			local lines = okText and math.max(math.floor(textSize.Y / s(16.8) + 0.5), 1) or 1
			local height = 75 + (lines - 1) * 16.8
			local wide = math.max((okText and textSize.X or 0) / math.max(scale, 0.01) + 80, (okTitle and titleSize.X or 0) / math.max(scale, 0.01) + 66, 266)
			local backImage, shadowImage, iconImage = UI.logo("ui_notification"), UI.logo("ui_blurnoti"), UI.logo("ui_noti_" .. kind) or UI.logo("ui_noti_info")
			local card = make("ImageLabel", { Name = "Note", BackgroundTransparency = backImage and 1 or 0, BackgroundColor3 = P.Main, Image = backImage or "", ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(7, 7, 9, 9), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(s(wide), s(height)), ZIndex = 5 }, hud)
			if shadowImage then
				make("ImageLabel", { BackgroundTransparency = 1, Image = shadowImage, Position = UDim2.fromOffset(-s(48), -s(31)), Size = UDim2.new(1, s(89), 1, s(52)), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(52, 31, 261, 502), SliceScale = scale }, card)
			end
			local under = make("ImageLabel", { BackgroundTransparency = 1, Image = iconImage or "", ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.5, Position = UDim2.fromOffset(-s(5), -s(8)), Size = UDim2.fromOffset(s(60), s(60)), ZIndex = 5 }, card)
			make("ImageLabel", { BackgroundTransparency = 1, Image = iconImage or "", Position = UDim2.fromOffset(-s(1), -s(1)), Size = UDim2.fromOffset(s(60), s(60)), ZIndex = 5 }, under)
			label({ Position = UDim2.fromOffset(s(46), s(16)), Size = UDim2.new(1, -s(56), 0, s(20)), Text = tostring(title), TextSize = s(14), TextColor3 = kind == "alert" and tint or Color3.new(1, 1, 1), FontFace = SANS_BOLD, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 }, card)
			local back = label({ Position = UDim2.fromOffset(s(47), s(44)), Size = UDim2.fromOffset(s(200), s(lines * 16.8)), Text = text, TextSize = s(14), TextColor3 = Color3.new(0, 0, 0), TextTransparency = 0.5, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 }, card)
			label({ Position = UDim2.fromOffset(-1, -1), Size = UDim2.fromScale(1, 1), Text = text, TextSize = s(14), TextColor3 = Color3.fromRGB(170, 170, 170), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 }, back)
			local progress = make("Frame", { Position = UDim2.new(0, s(3), 1, -s(4)), Size = UDim2.new(1, -s(13), 0, 1), BackgroundColor3 = tint, BorderSizePixel = 0, ZIndex = 5 }, card)
			local note = { card = card, height = height }
			table.insert(notes, note)
			noteReflow()
			tweenService:Create(card, NOTE_SLIDE, { AnchorPoint = Vector2.new(1, 0) }):Play()
			tweenService:Create(progress, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 1) }):Play()
			task.delay(seconds, function()
				pcall(function()
					tweenService:Create(card, NOTE_SLIDE, { AnchorPoint = Vector2.new(0, 0) }):Play()
				end)
				task.wait(0.25)
				local at = table.find(notes, note)
				if at then
					table.remove(notes, at)
				end
				pcall(function()
					card:Destroy()
				end)
				noteReflow()
			end)
		end
		function alertToggle(entry)
			if Config.V4Notify == true and Config.V4ToggleAlert ~= false then
				BW.v4Notify("Module Toggled", entry.name .. (Config[entry.key] == true and " enabled" or " disabled"), 2, Config[entry.key] == true and "info" or "warning")
			end
		end
		local function showColumnSorted(category, shown)
			showColumn(category, shown)
			if Config.V4AutoSort == true and sortWindows then
				task.defer(sortWindows)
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
		local lastAccent = 0
		local function paintAll()
			local rate = math.clamp(tonumber(Config.V4RainbowRate) or 60, 1, 144)
			if Config.V4Rainbow ~= true or os.clock() - lastAccent >= 1 / rate then
				lastAccent = os.clock()
				accentNow = computeAccent()
			end
			fire(repaint)
			for _, entry in ipairs(rows) do
				paintRow(entry)
				if entry.holder and entry.holder.Visible then
					fire(entry.refreshers)
				end
			end
			paintCategories()
			paintProfileRow()
			plus.BackgroundColor3 = accent()
			if plusArt then
				plusArt.ImageColor3 = accent()
			end
			paintOverlay(P.Icon)
			overlayButton.Visible = Config.V4Legit ~= false
			if viewRefresh[currentView] then
				fire(viewRefresh[currentView])
			end
			for _, holder in ipairs(profileRows) do
				local row = holder:FindFirstChild("Row", true)
				if row and holder.Name == tostring(Config.Profile or "default") then
					row.BackgroundColor3 = accent()
				end
			end
			profilePill.Text = tostring(Config.Profile or "default")
			if Config.V4Tips == false then
				tipFrame.Visible = false
			end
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
		function BW.v4Show(viewName)
			if Config.MenuStyle == "V4" then
				setStyle("V4")
				if viewName then
					-- any spelling of a known view; an unknown name goes home rather than to an empty window
					local wanted = tostring(viewName):lower()
					local known = "Home"
					for _, name in ipairs({ "Home", "Settings", "General", "GUI", "Notifications" }) do
						if name:lower() == wanted then
							known = name
						end
					end
					showView(known)
				end
			end
		end
		function potentSwitch()
			showView("Home")
			setStyle("Potent")
		end
		own(inputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then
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
				if key ~= "Escape" then
					binds[entry.name] = key
					Config.V4Binds = httpService:JSONEncode(binds)
					bindNotice(entry, "BOUND TO " .. key:upper())
				else
					paintRow(entry)
				end
				return
			end
			if optionBinding then
				local row = optionBinding
				optionBinding = nil
				if key ~= "Escape" then
					Config[row.bindKey] = key
				end
				for _, paint in pairs(optionBindPaint) do
					pcall(paint)
				end
				return
			end
			if UI.capturing or inputService:GetFocusedTextBox() then
				return
			end
			-- actions with a key of their own
			for _, entry in ipairs(rows) do
				for _, row in ipairs(entry.rows) do
					if row.bindKey and Config[row.bindKey] == key and row.action then
						task.spawn(pcall, row.action)
					end
				end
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
			if key == Config.MenuKey then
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
			if token ~= v4Token then
				return
			end
			blur.Enabled = screen.Enabled and Config.V4Blur ~= false
			blur.Size = tonumber(Config.V4BlurSize) or 24
			if screen.Enabled then
				paintAll()
			end
		end)
		own({ Disconnect = function()
			screen:Destroy()
			if token == v4Token then
				blur.Enabled = false
			end
		end })
		for category in pairs(columns) do
			-- the buttons in the main window re-sort the row when that is switched on
			columns[category].show = showColumnSorted
		end
		BW.state.menuModules = #rows
		BW.menuRegistry = modules
		if v4First then
			v4First = false
			do
				local page = shellMakePage("Profiles", "Saved sets of every BedWars setting.", "Match")
				shellHeading(page, "Profiles", "left", "Legit and SS carry the settings of your own profiles of those names; Blatant switches on everything that keeps you alive and hitting. Loading one saves what you run now under its own name first.")
				shellCycler(page, "Load profile", function()
					local options = {}
					for _, name in ipairs(BW.profileNames()) do
						table.insert(options, { id = name, name = name })
					end
					return options
				end, function()
					return tostring(Config.Profile or "default")
				end, function(option)
					BW.loadProfile(option.id)
				end)
				shellButton(page, "Save current settings to this profile", function()
					BW.saveProfile(tostring(Config.Profile or "default"))
					return "Saved"
				end)
			end
			-- the switch, in the Universal set
			local page = shellMakePage("V4 layout", "A second menu style: one column of modules per category.", "Menu")
			shellHeading(page, "V4 layout", "left", "Click a module to switch it on or off; the three dots (or a right click) open its options. The ring button in its main window opens its settings, where General > \"Potent menu\" brings this menu back.")
			shellButton(page, "Use the V4 layout", function()
				BW.setMenuStyle("V4")
				return "Switched"
			end, true)
			task.defer(function()
				task.wait(1)
				if Config.MenuStyle == "V4" then
					BW.setMenuStyle("V4", not Config.HideOnExecute)
				end
			end)
		elseif wasOpen then
			setStyle("V4")
		end
	end
	buildV4()
end)()
