-- Blox Fruits pages.
;(function()
	local B = BeyRivals
	local BF = B.bf
	local function live(fn)
		task.spawn(function()
			while B.alive do
				pcall(fn)
				task.wait(0.5)
			end
		end)
	end
	local function plain(v)
		return tostring(v)
	end
	local function listToggle(configKey, name)
		return function()
			local set = BF.table(configKey)
			set[name] = not set[name] or nil
			BF.setTable(configKey, set)
		end
	end

	do
		local page = makePage("Home", "What is running right now.", "Play")
		heading(page, "Now", "left")
		local statusLine = UI.infoLine(page, 20)
		local coke = UI.infoLine(page, 54)
		heading(page, "You", "left")
		local level, bounty, race, fruit = UI.kv(page, "Level"), UI.kv(page, "Bounty / honor"), UI.kv(page, "Race"), UI.kv(page, "Fruit")
		heading(page, "Target", "right", "Who skill aim, the camera lock and the target mark are on.")
		local targetLine = UI.infoLine(page, 40)
		UI.buttonPair(page, "Lock / release", function()
			BF.aim.lock()
		end, "Next target", function()
			BF.aim.swap()
		end)
		heading(page, "Recent", "right", "The same lines go to BloxFruits/log.txt in the executor's workspace folder.")
		local recent = UI.infoLine(page, 150)
		live(function()
			statusLine.Text = "Potent Blox Fruits " .. tostring(B.VERSION)
			coke.Text = BF.cokeLoaded() and "CokeBoys is loaded. Anything it has switched on is left to it, and its keys are its own. Unload it (its Settings page) and this menu takes those over with the same settings." or "Running on its own."
			local data = localPlayer:FindFirstChild("Data")
			local stats = localPlayer:FindFirstChild("leaderstats")
			level.Text = data and data:FindFirstChild("Level") and tostring(data.Level.Value) or "?"
			bounty.Text = stats and stats:FindFirstChild("Bounty/Honor") and tostring(stats["Bounty/Honor"].Value) or "?"
			race.Text = data and data:FindFirstChild("Race") and tostring(data.Race.Value) or "?"
			fruit.Text = data and data:FindFirstChild("DevilFruit") and tostring(data.DevilFruit.Value) or "?"
			local target = BF.aim.target
			local life = target and target:FindFirstChildOfClass("Humanoid")
			targetLine.Text = target and ("%s%s\n%d / %d health"):format(target.Name, BF.aim.locked and "  (locked)" or "", life and life.Health or 0, life and life.MaxHealth or 0) or "Nobody."
			local lines = {}
			for index = math.max(1, #BF.log - 7), #BF.log do
				table.insert(lines, BF.log[index])
			end
			recent.Text = #lines > 0 and table.concat(lines, "\n") or "Nothing yet."
		end)
	end

	do
		local page = makePage("Haki", "Haki, race and defence.", "Play")
		heading(page, "Haki", "left")
		toggle(page, "Auto Buso", "BfAutoBuso", "Switches armament haki back on whenever it is off.")
		toggle(page, "Auto observation", "BfAutoKen", "Switches observation haki back on whenever it is off. After the game forces it off it waits out the game's own five seconds.")
		heading(page, "Race", "left")
		toggle(page, "Auto V3", "BfAutoV3", "Uses your race ability (the T key) whenever it can.")
		toggle(page, "Only in a fight", "BfSmartV3", "Waits until the game marks you as in combat.")
		heading(page, "Energy", "right")
		toggle(page, "Keep energy full", "BfEnergy", "Holds the energy that dashes and sky jumps spend at its top, on your side.")
		heading(page, "Sea", "right")
		toggle(page, "Walk on water", "BfWaterWalk", "You stand on the sea instead of swimming.")
	end

	do
		local page = makePage("Dash & Speed", "Dash, speed and jump.", "Play")
		heading(page, "Dash", "left")
		toggle(page, "Dash boost", "BfDash", "Changes how far a dash carries you.")
		UI.slider(page, "Dash length", "BfDashLength", 1, 200, 1, plain, "20 is what you used in CokeBoys.")
		heading(page, "Speed", "left")
		toggle(page, "Speed boost", "BfSpeed", "Adds run speed through the game's own speed multiplier.")
		UI.slider(page, "Speed multiplier", "BfSpeedValue", 1, 10, 0.5, plain)
		heading(page, "Jump", "right")
		toggle(page, "Jump boost", "BfJump", "Changes how high a normal jump goes.")
		UI.slider(page, "Jump power", "BfJumpValue", 20, 200, 5, plain, "The game's own is 50.")
	end

	do
		local page = makePage("Aim", "Skill aim, targets and prediction.", "Play")
		heading(page, "Skill aim", "left", "While a skill key is down your skills are pointed at the target instead of at the pointer.")
		toggle(page, "Skill aim", "BfAim")
		UI.segmented(page, "Aim at", "BfAimMode", { "Players", "NPCs", "Both" })
		UI.segmented(page, "Pick the", "BfAimPriority", { "Closest", "Lowest HP", "Crosshair" })
		UI.slider(page, "Aim distance", "BfAimDistance", 50, 1500, 10, function(v)
			return ("%d studs"):format(v)
		end)
		UI.slider(page, "Keep a new target for", "BfAimSwitchDelay", 0, 5, 0.1, function(v)
			return ("%.1f s"):format(v)
		end, "How long a target just picked is safe from being swapped for another.")
		UI.note(page, "Players with PvP off, and players standing in a safe zone, are never targeted, and a target who becomes either is let go at once. NPCs are not affected.")
		toggle(page, "Aim gun shots too", "BfGunAim", "Your gun's M1 goes at the target. Works on its own, with skill aim on or off.")
		toggle(page, "Ignore low levels", "BfIgnoreLowLevel", "Passes over players under level 2099.")
		heading(page, "Field of view", "left")
		toggle(page, "Aim all round", "BfAim360", "Targets behind you and off the screen count too. The circle is ignored; the distance still applies.")
		UI.slider(page, "Circle radius", "BfAimFov", 10, 900, 10, plain)
		toggle(page, "Circle follows the pointer", "BfAimFovCursor")
		toggle(page, "Show the circle", "BfAimShowFov")
		heading(page, "Prediction", "right", "How far ahead of a moving target the skill is pointed.")
		UI.slider(page, "Prediction", "BfPrediction", 400, 800, 10, plain, "Shots landing behind the target: lower it a step. Going too far ahead: raise it a step. 550 is the usual start.")
		toggle(page, "Add my ping", "BfAutoPrediction", "Adds your ping to the lead.")
		heading(page, "Camera", "right")
		toggle(page, "Camera lock", "BfCamLockOn", "Keeps the camera turned to the target.")
		heading(page, "Target mark", "right")
		UI.segmented(page, "Mark", "BfIndicator", { "Line", "None" })
		UI.segmented(page, "Colour", "BfIndicatorColor", BF.indicatorColours)
		UI.slider(page, "Line thickness", "BfIndicatorThickness", 1, 6, 1, plain)
	end

	do
		local page = makePage("Skills", "Which skills the aim may steer.", "Play")
		heading(page, "Leave these alone", "left", "A skill switched on here is never steered by skill aim.")
		local KEYS = { Fruit = { "M1", "Z", "X", "C", "V", "F" }, Melee = { "Z", "X", "C" }, Sword = { "Z", "X" }, Gun = { "M1", "Z", "X" } }
		for _, kind in ipairs({ "Fruit", "Melee", "Sword", "Gun" }) do
			UI.subhead(page, kind)
			local entries = {}
			for _, key in ipairs(KEYS[kind]) do
				table.insert(entries, { id = kind .. "|" .. key, name = key })
			end
			UI.chips(page, {
				perRow = 3,
				get = function()
					return entries
				end,
				isOn = function(id)
					return BF.table("BfBlacklist")[id] == true
				end,
				toggle = function(id)
					listToggle("BfBlacklist", id)()
				end,
			})
		end
		heading(page, "Leave these players alone", "right", "Skill aim, the camera lock and fast attack pass over them. You can still hit them yourself.")
		local list = UI.infoLine(page, 60)
		local box = UI.textbox(page, "Player name", "exact user name")
		UI.buttonPair(page, "Add / remove", function()
			local name = box and box.Text or ""
			if name ~= "" then
				listToggle("BfExclude", name)()
			end
		end, "Clear all", function()
			BF.setTable("BfExclude", {})
		end)
		live(function()
			local names = {}
			for name in pairs(BF.table("BfExclude")) do
				table.insert(names, name)
			end
			table.sort(names)
			list.Text = #names > 0 and table.concat(names, ", ") or "Nobody is left out."
		end)
	end

	do
		local page = makePage("Combat", "Fast attack.", "Play")
		heading(page, "Fast attack", "left", "With a melee weapon or sword out it hits whatever is within reach, by itself.")
		toggle(page, "Fast attack", "BfFastAttack")
		UI.slider(page, "Attack delay", "BfFastDelay", 0.02, 1, 0.01, function(v)
			return ("%.2f s"):format(v)
		end, "Lower is faster. Try 0.05 to 0.1 if 0.02 gives trouble.")
		UI.slider(page, "Reach", "BfFastReach", 8, 100, 1, function(v)
			return ("%d studs"):format(v)
		end)
		toggle(page, "Without holding the button", "BfFastAura", "On: attacks whatever comes within reach by itself. Off: only while you hold or click the mouse button.")
		heading(page, "Hitboxes", "right", "For gun shots: other players are easier to hit.")
		toggle(page, "Bigger hitboxes", "BfHitbox")
		UI.slider(page, "Size", "BfHitboxSize", 1, 50, 1, plain)
		toggle(page, "NPCs too", "BfHitboxNpcs")
		toggle(page, "Show them", "BfHitboxShow")
		local count = UI.kv(page, "Attacks sent")
		live(function()
			count.Text = tostring(BF.state.fastAttacks or 0)
		end)
	end

	do
		local page = makePage("Soru", "Flash step: aimed, and followed by skills.", "Play")
		heading(page, "Aimed Soru", "left", "Flash step goes to your current target instead of to the pointer.")
		toggle(page, "Soru aim", "BfSoruAim", "Lets the key on the Keys page flash step to the target.")
		toggle(page, "Aim my normal Soru too", "BfSoruAimNormal", "Your own R press goes to the target as well. Needs Soru aim on.")
		heading(page, "Soru, then skills", "right", "After a flash step of yours these are cast in order, each only if it is off cooldown.")
		toggle(page, "Cast after Soru", "BfSoruChainOn")
		UI.slider(page, "Wait after the flash step", "BfSoruDelay", 0, 1, 0.05, function(v)
			return ("%.2f s"):format(v)
		end)
		local chain = UI.infoLine(page, 40)
		local weapon, key = "Fruit", "X"
		UI.dropdown(page, "Weapon", function()
			return { "Melee", "Fruit", "Sword", "Gun" }
		end, function()
			return weapon
		end, function(value)
			weapon = value
		end)
		UI.dropdown(page, "Skill key", function()
			return { "Z", "X", "C", "V", "F" }
		end, function()
			return key
		end, function(value)
			key = value
		end)
		UI.buttonPair(page, "Add to the end", function()
			local steps = BF.table("BfSoruChain")
			table.insert(steps, { Weapon = weapon, Key = key })
			BF.setTable("BfSoruChain", steps)
		end, "Remove the last", function()
			local steps = BF.table("BfSoruChain")
			table.remove(steps)
			BF.setTable("BfSoruChain", steps)
		end)
		local last = UI.kv(page, "Last chain")
		live(function()
			local words = {}
			for index, step in ipairs(BF.table("BfSoruChain")) do
				table.insert(words, ("%d. %s %s"):format(index, tostring(step.Weapon), tostring(step.Key)))
			end
			chain.Text = #words > 0 and table.concat(words, "   ") or "Nothing in the chain."
			last.Text = BF.state.lastChain or "none yet"
		end)
	end

	do
		local page = makePage("Visuals", "Player labels, sky and fog.", "Play")
		heading(page, "Player labels", "left")
		toggle(page, "Player labels", "BfEsp", "A label above every other player.")
		toggle(page, "Name", "BfEspName")
		toggle(page, "Level", "BfEspLevel")
		toggle(page, "Bounty", "BfEspBounty")
		toggle(page, "Team colour on the name", "BfEspBountyColors", "Pirates red, marines blue, as CokeBoys shows them.")
		toggle(page, "Health bar", "BfEspHealthBar")
		toggle(page, "Health numbers in the bar", "BfEspHealthText")
		toggle(page, "Extra info lines", "BfEspInfo", "Two more lines under the bar, made of the four below. Off in your CokeBoys setup.")
		toggle(page, "Race", "BfEspRace")
		toggle(page, "Observation", "BfEspKen")
		toggle(page, "Distance", "BfEspDistance")
		toggle(page, "PvP state", "BfEspPvp", "Safe Zone, PvP Off, In Combat or PvP On.")
		heading(page, "Label layout", "right")
		UI.slider(page, "Text size", "BfEspTextSize", 6, 24, 1, plain)
		UI.slider(page, "Height above the player", "BfEspOffset", 0, 12, 1, plain)
		UI.slider(page, "Health bar width", "BfEspBarWidth", 70, 220, 5, plain)
		toggle(page, "Hide far players", "BfEspLimit")
		UI.slider(page, "Furthest shown", "BfEspMax", 500, 10000, 100, plain)
		heading(page, "World", "right")
		toggle(page, "Change the sky", "BfSky", "Only on your screen. Off puts the game's own sky back.")
		UI.segmented(page, "Sky", "BfSkyPreset", BF.skyNames)
		toggle(page, "Remove fog", "UNoFog")
		toggle(page, "FPS cap", "UFpsCapOn")
		UI.slider(page, "Frames per second", "UFpsCap", 30, 360, 10, plain)
	end

	do
		local page = makePage("Keys", "Keys for the things you switch in a fight.", "Play")
		heading(page, "Keys", "left", "Click a box and press a key. Backspace clears it.")
		UI.keybind(page, "Skill aim on / off", "BfKeyAim")
		UI.keybind(page, "Lock / release the target", "BfKeyLock")
		UI.keybind(page, "Next target", "BfKeySwap")
		UI.keybind(page, "Camera lock on / off", "BfKeyCamLock")
		UI.keybind(page, "Fast attack on / off", "BfKeyFast")
		UI.keybind(page, "Soru to the target", "BfKeySoru")
		heading(page, "Kept for later", "right", "Set in CokeBoys; the features behind them are not in this menu yet.")
		UI.keybind(page, "Ragdoll after skill", "BfKeyRagdoll")
		UI.keybind(page, "Sanguine Z boost", "BfKeySangZ")
		UI.keybind(page, "Run the macro", "BfKeyMacro")
	end

	-- The earlier Potent tools, now pages of this menu. Their own settings file
	-- (Potent/FruitSwitcher.json) is still the one that counts, so nothing set before is lost.
	local T = BF.tools
	if T and T.ok then
		local S = T.settings
		local MAP = { BfToolRepair = "autoRepair", BfToolBoat = "boatSpeedEnabled", BfToolBoatSpeed = "boatSpeed", BfToolWeather = "disableWeather", BfToolInstant = "instantCatch" }
		for key, field in pairs(MAP) do
			Config[key] = S[field]
		end
		Config.BfToolFish = (S.fishMode == "Assist" or S.fishMode == "Auto") and S.fishMode or "Off"
		live(function()
			local changed = false
			for key, field in pairs(MAP) do
				if S[field] ~= Config[key] then
					S[field] = Config[key]
					changed = true
				end
			end
			if S.fishMode ~= Config.BfToolFish then
				-- (the old script's own switch: it also clears the reel's state)
				if Config.BfToolFish == "Off" then
					T.Fishing.setFishMode(S.fishMode)
				else
					S.fishMode = "Off"
					T.Fishing.setFishMode(Config.BfToolFish)
				end
			end
			if changed then
				T.save()
			end
		end)
		local function statusLine(page)
			local line = UI.infoLine(page, 20)
			live(function()
				line.Text = (os.clock() - (T.L.statusAt or 0) < 6 and T.L.status ~= "") and T.L.status or (T.busy() and "Working..." or "")
			end)
		end

		do
			local page = makePage("Fruits", "Switch between the fruits you own, and roll for a new one.", "Tools")
			heading(page, "Your fruit", "left")
			local current = UI.kv(page, "Eating now")
			local picked
			UI.dropdown(page, "Switch to", function()
				local names = {}
				for _, entry in ipairs(T.fruits()) do
					table.insert(names, (T.fruitFavorites[entry.key] and "* " or "") .. entry.label)
				end
				return names
			end, function()
				return picked and picked.label or "Choose"
			end, function(value)
				local label = tostring(value):gsub("^%* ", "")
				for _, entry in ipairs(T.fruits()) do
					if entry.label == label then
						picked = entry
					end
				end
			end, "Fruits you own for good. Starred ones come first.")
			UI.buttonPair(page, "Switch", function()
				if picked then
					T.switchFruit(picked)
				end
			end, "Star / unstar", function()
				if picked then
					T.fruitFavorites[picked.key] = not T.fruitFavorites[picked.key] or nil
					T.save()
				end
			end)
			UI.button(page, "Read my fruits and items again", function()
				T.refresh()
			end)
			toggle(page, "Small fruit panel", "BfQuick", "A small window of its own with your fruits: click one to switch. It stays up with this menu closed, can be dragged anywhere, and wears the menu's theme.")
			UI.keybind(page, "Key for the small panel", "BfKeyQuick")
			statusLine(page)
			heading(page, "Roll a fruit", "right", "The game's own random fruit for Beli. Nothing here costs Robux.")
			local timer = UI.kv(page, "Next roll")
			UI.button(page, "Roll now", function()
				T.roll()
			end, true)
			heading(page, "Fragments", "right", "Each spends Fragments. Press twice within three seconds.")
			local armed = {}
			local function twice(name, label)
				return function()
					if armed[name] and os.clock() - armed[name] < 3 then
						armed[name] = nil
						T.trade(name, label)
					else
						armed[name] = os.clock()
						UI.toast(label, "Press again to confirm.", 3)
					end
				end
			end
			UI.buttonPair(page, "Refund stats (2,500)", twice("Refund", "Stat refund"), "Reroll race (3,000)", twice("Reroll", "Race reroll"))
			live(function()
				current.Text = T.currentFruit()
				local left = T.rollIn()
				timer.Text = left == nil and "checking" or (left > 0 and T.formatTime(left) or "ready")
			end)
		end

		-- The small fruit panel (bf-15). USER: "Restore the small standalone fruit-switching panel
		-- from the previous Potent Blox Fruits script ... independently toggleable from the main
		-- Potent menu ... remain accessible while the main menu is closed ... automatically
		-- inherits my selected theme ... draggable and remember its position, visibility".
		-- It sits beside the menu's window in the same ScreenGui, so hiding the menu leaves it.
		-- Click a fruit to switch to it; right-click stars it (starred ones come first). Its
		-- colours and typeface are taken from the menu's on every theme change.
		do
			local frame = create("Frame", { Name = "QuickFruits", Size = UDim2.fromOffset(236, 318), BorderSizePixel = 0, Active = true, Visible = Config.BfQuick == true, ZIndex = 5, Parent = B.gui })
			create("UICorner", { CornerRadius = UDim.new(0, 10), Parent = frame })
			local ring = create("UIStroke", { Thickness = 1, Parent = frame })
			local title = create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -44, 0, 18), Text = "Fruits", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, ZIndex = 6, Parent = frame })
			local now = create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -24, 0, 14), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6, Parent = frame })
			local close = create("TextButton", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(24, 22), Text = "x", TextSize = 14, ZIndex = 7, Parent = frame })
			local list = create("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 48), Size = UDim2.new(1, -16, 1, -92), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 6, Parent = frame }, {
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
			})
			local roll = create("TextButton", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(0.5, -12, 0, 28), BorderSizePixel = 0, Text = "Roll", TextSize = 13, AutoButtonColor = false, ZIndex = 6, Parent = frame })
			local again = create("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.new(0.5, -12, 0, 28), BorderSizePixel = 0, Text = "Refresh", TextSize = 13, AutoButtonColor = false, ZIndex = 6, Parent = frame })
			create("UICorner", { CornerRadius = UDim.new(0, 7), Parent = roll })
			create("UICorner", { CornerRadius = UDim.new(0, 7), Parent = again })
			for _, object in ipairs({ frame, title, now, close, list, roll, again, ring }) do
				object:SetAttribute("NoTheme", true)
			end
			local rows = {}
			local function paint()
				local roles = UI.roles
				local face = UI.statusLabel and UI.statusLabel.FontFace
				frame.BackgroundColor3, ring.Color = roles.Main, roles.Outline
				title.TextColor3, now.TextColor3, close.TextColor3 = roles.Font, roles.Muted, roles.Muted
				list.ScrollBarImageColor3 = roles.Muted
				roll.BackgroundColor3, roll.TextColor3 = roles.Accent, UI.onAccent()
				again.BackgroundColor3, again.TextColor3 = roles.Control, roles.Font
				for _, label in ipairs({ title, now, close, roll, again }) do
					if face then
						label.FontFace = face
					end
				end
				for _, row in ipairs(rows) do
					local current = T.isCurrent(row.entry)
					row.button.BackgroundColor3 = current and roles.Raised or roles.Control
					row.button.TextColor3 = current and roles.Accent or roles.Font
					row.stroke.Color = current and roles.Accent or roles.Outline
					if face then
						row.button.FontFace = face
					end
				end
			end
			local builtFor
			local function rebuild()
				local fruits = T.fruits()
				local signature = {}
				for _, entry in ipairs(fruits) do
					table.insert(signature, entry.key .. (T.fruitFavorites[entry.key] and "*" or ""))
				end
				signature = table.concat(signature, ",")
				if signature ~= builtFor then
					builtFor = signature
					for _, row in ipairs(rows) do
						row.button:Destroy()
					end
					rows = {}
					for order, entry in ipairs(fruits) do
						local button = create("TextButton", { Size = UDim2.new(1, -6, 0, 26), BorderSizePixel = 0, Text = (T.fruitFavorites[entry.key] and "*  " or "   ") .. entry.label, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 13, AutoButtonColor = false, LayoutOrder = order, ZIndex = 6, Parent = list })
						button:SetAttribute("NoTheme", true)
						create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = button })
						create("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = button })
						local stroke = create("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
						stroke:SetAttribute("NoTheme", true)
						button.MouseButton1Click:Connect(function()
							T.switchFruit(entry)
						end)
						button.MouseButton2Click:Connect(function()
							T.fruitFavorites[entry.key] = not T.fruitFavorites[entry.key] or nil
							T.save()
						end)
						table.insert(rows, { button = button, stroke = stroke, entry = entry })
					end
				end
				paint()
			end
			table.insert(UI.colorRefreshers, paint)
			close.MouseButton1Click:Connect(function()
				Config.BfQuick = false
			end)
			roll.MouseButton1Click:Connect(function()
				T.roll()
			end)
			again.MouseButton1Click:Connect(function()
				T.refresh()
			end)
			-- where it was left; dragged by its top strip
			local function place()
				local view = workspace.CurrentCamera.ViewportSize
				local x = (tonumber(Config.BfQuickX) or -1) >= 0 and Config.BfQuickX or view.X - 260
				local y = (tonumber(Config.BfQuickY) or -1) >= 0 and Config.BfQuickY or view.Y * 0.5 - 160
				frame.Position = UDim2.fromOffset(math.clamp(x, 0, math.max(view.X - 236, 0)), math.clamp(y, 0, math.max(view.Y - 60, 0)))
			end
			place()
			local dragFrom, startAt
			table.insert(B.connections, frame.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 and input.Position.Y - frame.AbsolutePosition.Y < 46 then
					dragFrom, startAt = input.Position, frame.Position
				end
			end))
			table.insert(B.connections, userInputService.InputChanged:Connect(function(input)
				if dragFrom and input.UserInputType == Enum.UserInputType.MouseMovement then
					local moved = input.Position - dragFrom
					Config.BfQuickX, Config.BfQuickY = startAt.X.Offset + moved.X, startAt.Y.Offset + moved.Y
					place()
				end
			end))
			table.insert(B.connections, userInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					dragFrom = nil
				end
			end))
			BF.keyActions.BfKeyQuick = function()
				Config.BfQuick = not Config.BfQuick
				for _, refresh in ipairs(B.toggleRefreshers or {}) do
					pcall(refresh)
				end
			end
			live(function()
				frame.Visible = Config.BfQuick == true
				if frame.Visible then
					rebuild()
					local left = T.rollIn()
					now.Text = "Eating " .. T.currentFruit() .. (os.clock() - (T.L.statusAt or 0) < 5 and T.L.status ~= "" and ("  -  " .. T.L.status) or "")
					roll.Text = left == nil and "Roll" or (left > 0 and ("Roll in " .. T.formatTime(left)) or "Roll now")
				end
			end)
		end

		do
			local page = makePage("Gear", "Haki colour, swords, guns and what you wear.", "Tools")
			local function picker(title, listKey, equip, side)
				heading(page, title, side)
				local chosen
				UI.dropdown(page, "Choose", function()
					local names = {}
					for _, item in ipairs(T.inventory[listKey] or {}) do
						table.insert(names, (T.inventory.equipped[item.id] and "> " or "") .. tostring(item.name))
					end
					return names
				end, function()
					return chosen and chosen.name or "Choose"
				end, function(value)
					local name = tostring(value):gsub("^> ", "")
					for _, item in ipairs(T.inventory[listKey] or {}) do
						if item.name == name then
							chosen = item
						end
					end
				end)
				UI.button(page, "Equip", function()
					if chosen then
						equip(chosen)
					end
				end)
			end
			picker("Haki colour", "haki", T.equipHaki, "left")
			picker("Sword", "swords", T.equipItem, "left")
			picker("Gun", "guns", T.equipItem, "right")
			picker("Wearing", "wardrobe", T.equipItem, "right")
			statusLine(page)
		end

		do
			local page = makePage("Fishing", "Perfect casts, the reel, and bait.", "Tools")
			heading(page, "Fishing", "left")
			UI.segmented(page, "Help", "BfToolFish", { "Off", "Assist", "Auto" }, "Assist: you cast and it lets go at a perfect cast and works the reel. Auto: it casts, reels and goes again by itself.")
			toggle(page, "Instant catch", "BfToolInstant")
			local casts, catches = UI.kv(page, "Perfect casts"), UI.kv(page, "Fish caught")
			heading(page, "Bait", "right", "Crafted from your own materials when you run out.")
			UI.dropdown(page, "Keep me stocked with", function()
				local names = { "Off" }
				for _, bait in ipairs(T.FISHING.BAITS) do
					table.insert(names, bait.name)
				end
				return names
			end, function()
				return S.autoBuyBait or "Off"
			end, function(value)
				S.autoBuyBait = value ~= "Off" and value or false
				T.save()
			end)
			local buy = "Basic Bait"
			UI.dropdown(page, "Craft one now", function()
				local names = {}
				for _, bait in ipairs(T.FISHING.BAITS) do
					table.insert(names, bait.name)
				end
				return names
			end, function()
				return buy
			end, function(value)
				buy = value
			end)
			UI.button(page, "Craft it", function()
				task.spawn(function()
					pcall(T.Fishing.buyBait, buy)
				end)
			end)
			statusLine(page)
			live(function()
				casts.Text = tostring(T.fishState.perfectCasts)
				catches.Text = tostring(T.fishState.catches)
			end)
		end

		do
			local page = makePage("Ship & Sea", "Repairs, boat speed and the weather.", "Tools")
			heading(page, "Ship", "left")
			toggle(page, "Auto repair", "BfToolRepair", "Plays the repair hammer's bar for you and lets go inside the goal every time.")
			local perfect = UI.kv(page, "Perfect repairs")
			toggle(page, "Boat speed", "BfToolBoat", "Sets the speed of the boat you are steering.")
			UI.slider(page, "Speed", "BfToolBoatSpeed", T.BOAT.SPEED_MIN, T.BOAT.SPEED_MAX, 10, plain)
			heading(page, "Sea", "right")
			toggle(page, "Calm the weather", "BfToolWeather", "Hides the storm layers and holds the sea's danger look down, on your screen.")
			statusLine(page)
			live(function()
				perfect.Text = tostring(T.repairState.perfectCount)
			end)
		end
	else
		local page = makePage("Tools", "The earlier Potent tools.", "Tools")
		UI.callout(page, "The earlier tools could not start: " .. tostring(T and T.problem or "not built in"))
	end
end)()
