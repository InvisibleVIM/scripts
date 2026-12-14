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
		heading(page, "Energy", "right")
		toggle(page, "Keep energy full", "BfEnergy", "Holds the energy that dashes and sky jumps spend at its top, on your side.")
		heading(page, "Sea", "right")
		toggle(page, "Walk on water", "BfWaterWalk", "You stand on the sea instead of swimming.")
	end

	do
		local page = makePage("Movement", "Dash, speed and jump.", "Play")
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
		toggle(page, "Leave safe-zone players alone", "BfAimSafeZone", "Players standing in a safe zone are passed over unless they are already your target.")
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
		heading(page, "Fast attack", "left", "Hold the mouse button with a melee weapon or sword out.")
		toggle(page, "Fast attack", "BfFastAttack")
		UI.slider(page, "Attack delay", "BfFastDelay", 0.02, 1, 0.01, function(v)
			return ("%.2f s"):format(v)
		end, "Lower is faster. Try 0.05 to 0.1 if 0.02 gives trouble.")
		UI.slider(page, "Reach", "BfFastReach", 8, 60, 1, function(v)
			return ("%d studs"):format(v)
		end)
		toggle(page, "Without holding the button", "BfFastAura", "Attacks whatever comes within reach by itself.")
		local count = UI.kv(page, "Attacks sent")
		live(function()
			count.Text = tostring(BF.state.fastAttacks or 0)
		end)
	end

	do
		local page = makePage("Visuals", "Player labels, sky and fog.", "Play")
		heading(page, "Player labels", "left")
		toggle(page, "Player labels", "BfEsp", "A label above every other player.")
		toggle(page, "Name", "BfEspName")
		toggle(page, "Level", "BfEspLevel")
		toggle(page, "Bounty", "BfEspBounty")
		toggle(page, "Colour the name by bounty", "BfEspBountyColors")
		toggle(page, "Health bar", "BfEspHealthBar")
		toggle(page, "Health numbers", "BfEspHealthText")
		toggle(page, "Race", "BfEspRace")
		toggle(page, "Observation", "BfEspKen")
		toggle(page, "Distance", "BfEspDistance")
		toggle(page, "Safe zone / in combat", "BfEspPvp")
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
		local page = makePage("Keybinds", "Keys for the things you switch in a fight.", "Play")
		heading(page, "Keys", "left", "Click a box and press a key. Backspace clears it.")
		UI.keybind(page, "Skill aim on / off", "BfKeyAim")
		UI.keybind(page, "Lock / release the target", "BfKeyLock")
		UI.keybind(page, "Next target", "BfKeySwap")
		UI.keybind(page, "Camera lock on / off", "BfKeyCamLock")
		UI.keybind(page, "Fast attack on / off", "BfKeyFast")
		heading(page, "Kept for later", "right", "Set in CokeBoys; the features behind them are not in this menu yet.")
		UI.keybind(page, "Soru aim", "BfKeySoru")
		UI.keybind(page, "Ragdoll after skill", "BfKeyRagdoll")
		UI.keybind(page, "Sanguine Z boost", "BfKeySangZ")
		UI.keybind(page, "Run the macro", "BfKeyMacro")
	end

	do
		local page = makePage("Tools", "The earlier Potent tools.", "Play")
		heading(page, "Earlier tools", "left", "Fruit switcher and gacha, stat refund and race reroll, auto repair, perfect fishing, bait crafting, boat speed and weather. They still open in their own windows until they are moved in here.")
		local state = UI.infoLine(page, 30)
		UI.button(page, "Open the earlier tools", function()
			local ok, problem = BF.legacy()
			state.Text = ok and "Started. Its quick panel opens with Delete." or ("Could not start: " .. tostring(problem))
		end, true)
	end
end)()
