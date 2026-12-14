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
		toggle(page, "Smart observation", "BfSmartKen", "Observation stays on. When a player in range starts a move that is marked as breaking observation, it is switched off before the move lands and back on right after. Dodgeable and unknown moves leave it on.")
		UI.slider(page, "Watch players within", "BfKenRange", 50, 1000, 25, function(v)
			return v .. " studs"
		end)
		UI.slider(page, "Stay off for", "BfKenWindow", 0.3, 4, 0.1, function(v)
			return v .. " s"
		end)
		local kenSeen = UI.kv(page, "Casts seen / switched off / broken")
		local kenLast = UI.kv(page, "Last move seen near you")
		heading(page, "Moves", "left", "break: switch off for it. dodge: stay on. Marked (you) = told by you, (wiki) = from the wiki, untested, (seen) = learnt in a fight.")
		local pickedMove
		UI.dropdown(page, "Move", function()
			local names = {}
			for id, move in pairs(BF.ken.moves) do
				table.insert(names, ("%s: %s (%s)"):format(id:gsub("|", " "), move.v, move.src))
			end
			for _, cast in ipairs(BF.ken.pending) do
				if not BF.ken.moves[cast.id] then
					table.insert(names, (cast.id:gsub("|", " ")) .. ": unknown")
				end
			end
			table.sort(names)
			return names
		end, function()
			return pickedMove and (pickedMove:gsub("|", " ")) or "Choose"
		end, function(value)
			local name = tostring(value):match("^(.-): ")
			local weapon, key = name:match("^(.+) (%u)$")
			pickedMove = weapon and (weapon .. "|" .. key) or nil
		end)
		UI.buttonPair(page, "Mark: breaks", function()
			if pickedMove then
				BF.ken.set(pickedMove, "break", "you")
			end
		end, "Mark: dodgeable", function()
			if pickedMove then
				BF.ken.set(pickedMove, "dodge", "you")
			end
		end)
		live(function()
			kenSeen.Text = ("%d / %d / %d"):format(BF.state.kenCastsSeen or 0, BF.state.kenSaves or 0, BF.state.kenBreaks or 0)
			kenLast.Text = BF.ken.last or "none yet"
		end)
		heading(page, "Race V3", "left")
		toggle(page, "Auto V3", "BfAutoV3", "Uses your race ability (the T key) whenever it can. With Smart V3 on as well, Smart decides when.")
		toggle(page, "Smart V3", "BfSmartV3", "Works by itself, Auto V3 does not need to be on. Waits for the moment the ability is for. Human, Ghoul, Draco: in a fight with somebody within 120 studs. Fishman, Cyborg: right after you are hit. Mink, Skypiea: as soon as you are in combat.")
		heading(page, "Race V4", "left", "The game's own Awakening call, made only when the game itself would allow it: meter full, not stunned, not mid-move, not transformed.")
		toggle(page, "Auto V4", "BfAutoV4", "Transforms the moment the meter is full and you are free.")
		toggle(page, "Smart V4", "BfSmartV4", "Holds the full meter until a real fight: you are in combat, a player who can be fought is within range, and blows are being traded or your health is under three quarters. Waits for a fruit transformation to end.")
		UI.slider(page, "Smart V4 range", "BfSmartV4Range", 50, 600, 10, plain)
		local v4 = UI.kv(page, "V4 meter")
		UI.button(page, "Transform now", function()
			local ok, why = BF.v4Now()
			if not ok then
				UI.toast("V4", ({ meter = "The meter is not full, or you are transformed already.", busy = "Stunned or in a move.", form = "A fruit transformation is on." })[why] or tostring(why), 3)
			end
		end)
		live(function()
			local body = localPlayer.Character
			local energy, changed = body and body:FindFirstChild("RaceEnergy"), body and body:FindFirstChild("RaceTransformed")
			v4.Text = energy and ((changed and changed.Value) and "transformed" or ("%d%%"):format(math.floor(energy.Value * 100 + 0.5))) or "no V4"
		end)
		heading(page, "Defence", "right")
		toggle(page, "Unbreakable skills", "BfUnbreakable", "A skill you are holding is not cut short when you are hit or stunned (the game's own UnbreakableAll mark, kept on).")
		toggle(page, "Anti stun", "BfAntiStun", "Clears a stun on your side the moment it lands. Your own moves' locks are left alone.")
		heading(page, "Combo escape", "right", "When you are stunned by somebody or losing health fast with a player close, it casts an escape skill for you. In CokeBoys this was Anti Combo, which you had on.")
		toggle(page, "Escape combos", "BfAntiCombo")
		toggle(page, "Use Skull Guitar X", "BfEscapeGuitar", "Takes the guitar out and presses X when it is off cooldown.")
		toggle(page, "Use Portal X", "BfEscapePortal", "Only while Portal is the fruit you have eaten.")
		toggle(page, "Back to what I held", "BfEscapeReturn")
		UI.slider(page, "Fast damage means", "BfEscapeBurst", 5, 40, 1, function(v)
			return v .. "% of health in 1.5 s"
		end)
		UI.keybind(page, "Escape now", "BfKeyEscape")
		heading(page, "Safe mode", "right", "The same escape, once, when health falls under the line in a fight.")
		toggle(page, "Safe mode", "BfSafeMode")
		UI.slider(page, "Health line", "BfSafeHealth", 1000, 10000, 250, plain)
		local seen = UI.kv(page, "Stuns / escapes this session")
		live(function()
			seen.Text = ("%d / %d"):format(BF.state.stuns or 0, BF.state.escapes or 0)
		end)
		heading(page, "Energy", "right")
		toggle(page, "Keep energy full", "BfEnergy", "Holds the energy that dashes and sky jumps spend at its top, on your side.")
		heading(page, "Sea", "right")
		toggle(page, "Walk on water", "BfWaterWalk", "You stand on the sea instead of swimming.")
	end

	do
		local page = makePage("Macro", "A chain of skills on one key.", "Play")
		local Macro = BF.macro
		local WEAPONS = { "Off", "Melee", "Fruit", "Sword", "Gun", "Soru", "M1", "V3", "V4" }
		local KEYS = { "Z", "X", "C", "V", "F" }
		heading(page, "Slot", "left", "Five chains. The key starts the chosen one and stops it again.")
		UI.slider(page, "Slot", "BfMacroSlot", 1, 5, 1, plain)
		UI.keybind(page, "Start / stop", "BfKeyMacro")
		toggle(page, "Needs a target", "BfMacroNeedTarget", "With this and the next one on, the chain stops when there is no target left.")
		toggle(page, "Stop when the target is gone", "BfMacroStopDead")
		local state = UI.infoLine(page, 20)
		local summary = UI.infoLine(page, 170)
		UI.buttonPair(page, "Run / stop", function()
			task.spawn(Macro.run)
		end, "Copy this slot", function()
			local slot = Macro.slots()[tostring(Config.BfMacroSlot)]
			pcall(setclipboard, httpService:JSONEncode(slot))
			UI.toast("Macro", "The slot is on the clipboard as text.", 3)
		end)
		local paste = UI.textbox(page, "Paste a slot here", "{...}", "Text from Copy this slot. Press Load to put it in the chosen slot.")
		UI.buttonPair(page, "Load pasted slot", function()
			local ok, slot = pcall(httpService.JSONDecode, httpService, paste and paste.Text or "")
			if ok and type(slot) == "table" and type(slot.steps) == "table" then
				local all = Macro.slots()
				all[tostring(Config.BfMacroSlot)] = slot
				Macro.save(all)
				UI.toast("Macro", "Loaded into slot " .. tostring(Config.BfMacroSlot) .. ".", 3)
			else
				UI.toast("Macro", "That text is not a slot.", 3)
			end
		end, "Clear this slot", function()
			local all = Macro.slots()
			all[tostring(Config.BfMacroSlot)] = nil
			Macro.save(all)
		end)
		heading(page, "Step", "right", "Pick a step, then what it does.")
		UI.slider(page, "Step", "BfMacroStep", 1, 10, 1, plain)
		local function field(name)
			return function()
				local step = Macro.slots()[tostring(Config.BfMacroSlot)].steps[Config.BfMacroStep]
				return tostring(step[name])
			end
		end
		local function setField(name, numeric)
			return function(value)
				local all = Macro.slots()
				local step = all[tostring(Config.BfMacroSlot)].steps[Config.BfMacroStep]
				step[name] = numeric and tonumber(value) or value
				Macro.save(all)
			end
		end
		local function list(values)
			return function()
				return values
			end
		end
		UI.dropdown(page, "Does", list(WEAPONS), field("w"), setField("w"), "Soru: flash step (at the target when there is one). M1: basic attacks; the key box then counts them. V3 / V4: race abilities.")
		UI.dropdown(page, "Skill key", list(KEYS), field("k"), setField("k"))
		UI.dropdown(page, "Hold for (s)", list({ "0", "0.25", "0.5", "1", "1.5", "2", "3" }), field("hold"), setField("hold", true))
		UI.dropdown(page, "Then wait (s)", list({ "0.05", "0.1", "0.2", "0.3", "0.5", "0.75", "1", "1.5", "2" }), field("delay"), setField("delay", true))
		UI.dropdown(page, "Backup: use", list({ "Off", "Melee", "Fruit", "Sword", "Gun" }), field("bw"), setField("bw"), "Cast instead when the step's own skill is still cooling down.")
		UI.dropdown(page, "Backup key", list(KEYS), field("bk"), setField("bk"))
		live(function()
			local slot = Macro.slots()[tostring(Config.BfMacroSlot)]
			state.Text = Macro.running and ("Running, step " .. Macro.step) or "Idle"
			local lines = {}
			for index, step in ipairs(slot.steps) do
				if step.w ~= "Off" then
					table.insert(lines, ("%d. %s %s%s, wait %ss%s"):format(index, step.w, (step.w == "Soru" or step.w == "V3" or step.w == "V4") and "" or step.k, (tonumber(step.hold) or 0) > 0 and (" held " .. step.hold .. "s") or "", tostring(step.delay), step.bw ~= "Off" and step.bw and (" (else " .. step.bw .. " " .. step.bk .. ")") or ""))
				end
			end
			summary.Text = #lines > 0 and table.concat(lines, "\n") or "This slot is empty. Pick a step on the right and give it something to do."
		end)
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
		toggle(page, "Camera lock for chosen skills", "BfSkillCam", "The camera follows the target for a moment after one of the skills below is pressed.")
		UI.slider(page, "Follow for", "BfSkillCamTime", 0.5, 5, 0.25, function(v)
			return v .. " s"
		end)
		do
			local entries = {}
			for _, kind in ipairs({ "Melee", "Fruit", "Sword", "Gun" }) do
				for _, key in ipairs({ "Z", "X", "C", "V", "F" }) do
					table.insert(entries, { id = kind .. "|" .. key, name = kind:sub(1, 1) .. " " .. key })
				end
			end
			UI.chips(page, {
				perRow = 5,
				get = function()
					return entries
				end,
				isOn = function(id)
					return BF.table("BfSkillCamKeys")[id] == true
				end,
				toggle = function(id)
					listToggle("BfSkillCamKeys", id)()
				end,
			})
		end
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
		toggle(page, "Only with an aimbot target", "BfSoruNeedTarget", "The cast after a flash step only goes out while skill aim is on and has somebody targeted. A flash step used just to move casts nothing.")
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
		UI.keybind(page, "Auto V4 on / off", "BfKeyV4")
		UI.keybind(page, "Ragdoll after skill", "BfKeyRagdoll")
		UI.keybind(page, "Sanguine Z boost", "BfKeySangZ")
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
			heading(page, "Quick switch panel", "left", "A small window of its own: click a row to switch, click its star to keep it on top. It stays up with this menu closed, drags by its top, and wears the menu's theme.")
			toggle(page, "Show the panel", "BfQuick")
			UI.keybind(page, "Key for the panel", "BfKeyQuick")
			toggle(page, "Fruits on it", "BfQuickFruits")
			toggle(page, "Haki colours on it", "BfQuickHaki")
			toggle(page, "Swords on it", "BfQuickSwords")
			toggle(page, "Guns on it", "BfQuickGuns")
			toggle(page, "Accessories on it", "BfQuickWear")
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

		-- The quick switcher (bf-17). USER 13 Dec 20:12: "Make the standalone switcher panel slightly
		-- larger ... larger, filled star icon ... subtle accent-colored background or border ...
		-- Expand the panel beyond fruit switching ... Fruits. Haki colors. Swords. Guns. Accessories.
		-- Allow me to independently choose which categories appear ... automatically updates when my
		-- inventory changes and clearly indicates which item is currently equipped."
		-- One list per kind, picked by the strip under the title. A star on every row: starred rows
		-- sit on top with a tinted background. The row you have on wears a bar down its left edge.
		-- Swords, guns and accessories: stars start from the game's own favourites and are then yours
		-- (kept in BfGearFav). Fruit and haki stars are the earlier script's own lists.
		local CATS = {
			{ id = "Fruits", key = "BfQuickFruits", title = "Fruits", old = "Fruits" },
			{ id = "Haki", key = "BfQuickHaki", title = "Haki", old = "Haki" },
			{ id = "Swords", key = "BfQuickSwords", title = "Swords", old = "Sword" },
			{ id = "Guns", key = "BfQuickGuns", title = "Guns", old = "Gun" },
			{ id = "Wear", key = "BfQuickWear", title = "Wear", old = "Wardrobe" },
		}
		-- the files as they were before this version first touched anything
		pcall(function()
			if not isfolder("BloxFruits/backups") then
				makefolder("BloxFruits/backups")
			end
			for _, path in ipairs({ "Potent/FruitSwitcher.json", "Potent/FruitFavorites.json", "BloxFruits/settings.json", "CokeboysConfig_v1.json", "CokeboysProfiles_v1.json" }) do
				local copy = "BloxFruits/backups/" .. path:gsub("/", "_") .. ".before-bf17"
				if isfile(path) and not isfile(copy) then
					writefile(copy, readfile(path))
				end
			end
		end)
		-- first start of this version: the panel shows the kinds the earlier script had pinned
		if Config.BfMigrated ~= 17 then
			if type(S.quickSections) == "table" and (tonumber(Config.BfMigrated) or 0) < 17 then
				for _, cat in ipairs(CATS) do
					Config[cat.key] = table.find(S.quickSections, cat.old) ~= nil
				end
				if not (Config.BfQuickFruits or Config.BfQuickHaki or Config.BfQuickSwords or Config.BfQuickGuns or Config.BfQuickWear) then
					Config.BfQuickFruits = true
				end
			end
			Config.BfMigrated = 17
		end
		local function gearStarred(item)
			local own = BF.table("BfGearFav")[tostring(item.id)]
			if own ~= nil then
				return own == true
			end
			return item.gameFav == true
		end
		local function gearStar(item)
			local set = BF.table("BfGearFav")
			set[tostring(item.id)] = not gearStarred(item)
			BF.setTable("BfGearFav", set)
		end
		local GEAR_LIST = { Swords = "swords", Guns = "guns", Wear = "wardrobe" }
		---Rows for one kind: { key, label, starred, current(), pick(), star() }, starred first.
		local function entriesFor(id)
			local rows = {}
			if id == "Fruits" then
				for _, entry in ipairs(T.fruits()) do
					table.insert(rows, {
						key = entry.key, label = entry.label, starred = T.fruitFavorites[entry.key] == true,
						current = function()
							return T.isCurrent(entry) == true
						end,
						pick = function()
							T.switchFruit(entry)
						end,
						star = function()
							T.fruitFavorites[entry.key] = not T.fruitFavorites[entry.key] or nil
							T.save()
						end,
					})
				end
			elseif id == "Haki" then
				for _, item in ipairs(T.inventory.haki or {}) do
					local key = tostring(item.id)
					table.insert(rows, {
						key = key, label = tostring(item.name), starred = T.hakiFavorites[key] == true,
						current = function()
							return S.lastHaki == item.id
						end,
						pick = function()
							T.equipHaki(item)
						end,
						star = function()
							T.hakiFavorites[key] = not T.hakiFavorites[key] or nil
							T.save()
						end,
					})
				end
			else
				for _, item in ipairs(T.inventory[GEAR_LIST[id]] or {}) do
					table.insert(rows, {
						key = tostring(item.id), label = tostring(item.name), starred = gearStarred(item),
						current = function()
							return T.inventory.equipped[item.id] == true
						end,
						pick = function()
							T.equipItem(item)
						end,
						star = function()
							gearStar(item)
						end,
					})
				end
			end
			for index, row in ipairs(rows) do
				row.index = index
			end
			table.sort(rows, function(a, b)
				if a.starred ~= b.starred then
					return a.starred
				end
				return a.index < b.index
			end)
			return rows
		end
		BF.quick = { cats = CATS, entriesFor = entriesFor }

		do
			local W, H = 280, 404
			local STAR_FACE = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
			local frame = create("Frame", { Name = "QuickFruits", Size = UDim2.fromOffset(W, H), BorderSizePixel = 0, Active = true, Visible = Config.BfQuick == true, ZIndex = 5, Parent = B.gui })
			create("UICorner", { CornerRadius = UDim.new(0, 10), Parent = frame })
			local ring = create("UIStroke", { Thickness = 1, Parent = frame })
			local title = create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -100, 0, 20), Text = "Quick switch", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 17, ZIndex = 6, Parent = frame })
			local now = create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 16), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6, Parent = frame })
			local close = create("TextButton", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 7), Size = UDim2.fromOffset(26, 24), Text = "x", TextSize = 16, ZIndex = 7, Parent = frame })
			local edit = create("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -36, 0, 9), Size = UDim2.fromOffset(46, 20), BorderSizePixel = 0, Text = "Lists", TextSize = 12, AutoButtonColor = false, ZIndex = 7, Parent = frame })
			create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = edit })
			local strip = create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 52), Size = UDim2.new(1, -20, 0, 26), ZIndex = 6, Parent = frame }, {
				create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
			})
			local list = create("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 84), Size = UDim2.new(1, -20, 1, -84 - 46), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 6, Parent = frame }, {
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
			})
			local roll = create("TextButton", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(0.5, -14, 0, 30), BorderSizePixel = 0, Text = "Roll", TextSize = 14, AutoButtonColor = false, ZIndex = 6, Parent = frame })
			local again = create("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.new(0.5, -14, 0, 30), BorderSizePixel = 0, Text = "Refresh", TextSize = 14, AutoButtonColor = false, ZIndex = 6, Parent = frame })
			create("UICorner", { CornerRadius = UDim.new(0, 7), Parent = roll })
			create("UICorner", { CornerRadius = UDim.new(0, 7), Parent = again })
			for _, object in ipairs({ frame, title, now, close, edit, list, roll, again, ring }) do
				object:SetAttribute("NoTheme", true)
			end
			local rows, tabs, choosing = {}, {}, false
			local function shown()
				local on = {}
				for _, cat in ipairs(CATS) do
					if Config[cat.key] == true then
						table.insert(on, cat)
					end
				end
				return on
			end
			local function paint()
				local roles = UI.roles
				local face = UI.statusLabel and UI.statusLabel.FontFace
				frame.BackgroundColor3, ring.Color = roles.Main, roles.Outline
				title.TextColor3, now.TextColor3, close.TextColor3 = roles.Font, roles.Muted, roles.Muted
				list.ScrollBarImageColor3 = roles.Muted
				roll.BackgroundColor3, roll.TextColor3 = roles.Accent, UI.onAccent()
				again.BackgroundColor3, again.TextColor3 = roles.Control, roles.Font
				edit.BackgroundColor3 = choosing and roles.Accent or roles.Control
				edit.TextColor3 = choosing and UI.onAccent() or roles.Muted
				for _, label in ipairs({ title, now, close, edit, roll, again }) do
					if face then
						label.FontFace = face
					end
				end
				for _, tab in ipairs(tabs) do
					local on = tab.id == Config.BfQuickTab
					tab.button.BackgroundColor3 = on and roles.Accent or roles.Control
					tab.button.TextColor3 = on and UI.onAccent() or roles.Muted
					if face then
						tab.button.FontFace = face
					end
				end
				for _, row in ipairs(rows) do
					if row.switch then
						local on = Config[row.switch] == true
						row.button.BackgroundColor3 = on and roles.Control:Lerp(roles.Accent, 0.16) or roles.Control
						row.stroke.Color, row.stroke.Transparency = on and roles.Accent or roles.Outline, on and 0.45 or 0
						row.name.TextColor3 = on and roles.Font or roles.Muted
						row.star.Text, row.star.TextColor3, row.star.TextTransparency = on and "On" or "Off", on and roles.Accent or roles.Muted, 0
						row.bar.Visible = false
						if face then
							row.star.FontFace = face
						end
					else
						local current = row.entry.current()
						local starred = row.entry.starred
						row.button.BackgroundColor3 = starred and roles.Control:Lerp(roles.Accent, current and 0.26 or 0.16) or (current and roles.Raised or roles.Control)
						row.stroke.Color, row.stroke.Transparency = (starred or current) and roles.Accent or roles.Outline, current and 0 or (starred and 0.45 or 0)
						row.name.TextColor3 = current and roles.Accent or roles.Font
						row.bar.Visible, row.bar.BackgroundColor3 = current, roles.Accent
						row.star.TextColor3 = starred and roles.Accent or roles.Muted
						row.star.TextTransparency = starred and 0 or 0.55
					end
					if face then
						row.name.FontFace = face
					end
				end
			end
			local function makeRow(order, text)
				local button = create("TextButton", { Size = UDim2.new(1, -6, 0, 30), BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = order, ZIndex = 6, ClipsDescendants = true, Parent = list })
				button:SetAttribute("NoTheme", true)
				create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = button })
				local stroke = create("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
				local bar = create("Frame", { Size = UDim2.new(0, 4, 1, 0), BorderSizePixel = 0, Visible = false, ZIndex = 7, Parent = button })
				local name = create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -50, 1, 0), Text = text, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7, Parent = button })
				local star = create("TextButton", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 36, 1, 0), Text = "", TextSize = 20, FontFace = STAR_FACE, ZIndex = 8, Parent = button })
				for _, object in ipairs({ stroke, bar, name, star }) do
					object:SetAttribute("NoTheme", true)
				end
				local row = { button = button, stroke = stroke, bar = bar, name = name, star = star }
				table.insert(rows, row)
				return row
			end
			local builtFor
			local function rebuild()
				local on = shown()
				if #on > 0 then
					local keep = false
					for _, cat in ipairs(on) do
						keep = keep or cat.id == Config.BfQuickTab
					end
					if not keep then
						Config.BfQuickTab = on[1].id
					end
				end
				local entries = (not choosing and #on > 0) and entriesFor(Config.BfQuickTab) or {}
				local signature = { choosing and "choose" or tostring(Config.BfQuickTab) }
				for _, cat in ipairs(on) do
					table.insert(signature, cat.id)
				end
				for _, entry in ipairs(entries) do
					table.insert(signature, entry.key .. (entry.starred and "*" or ""))
				end
				signature = table.concat(signature, ",")
				if signature ~= builtFor then
					builtFor = signature
					for _, row in ipairs(rows) do
						row.button:Destroy()
					end
					for _, tab in ipairs(tabs) do
						tab.button:Destroy()
					end
					rows, tabs = {}, {}
					-- the strip is only there when there is something to choose between
					local many = #on > 1 and not choosing
					strip.Visible = many
					list.Position = UDim2.fromOffset(10, many and 84 or 52)
					list.Size = UDim2.new(1, -20, 1, -(many and 84 or 52) - 46)
					if many then
						for order, cat in ipairs(on) do
							local button = create("TextButton", { Size = UDim2.new(1 / #on, -4 * (#on - 1) / #on, 1, 0), BorderSizePixel = 0, Text = cat.title, TextSize = 13, AutoButtonColor = false, LayoutOrder = order, ZIndex = 7, Parent = strip })
							button:SetAttribute("NoTheme", true)
							create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = button })
							button.MouseButton1Click:Connect(function()
								Config.BfQuickTab = cat.id
								list.CanvasPosition = Vector2.zero
							end)
							table.insert(tabs, { id = cat.id, button = button })
						end
					end
					if choosing then
						for order, cat in ipairs(CATS) do
							local row = makeRow(order, cat.id == "Wear" and "Accessories" or cat.title)
							row.switch = cat.key
							local function flip()
								Config[cat.key] = not Config[cat.key]
							end
							row.button.MouseButton1Click:Connect(flip)
							row.star.MouseButton1Click:Connect(flip)
						end
					elseif #on == 0 then
						makeRow(1, "No lists chosen. Press Lists.").star.Visible = false
						rows[1].entry = { current = function() return false end, starred = false }
					else
						for order, entry in ipairs(entries) do
							local row = makeRow(order, entry.label)
							row.entry = entry
							row.star.Text = entry.starred and "\u{2605}" or "\u{2606}"
							row.button.MouseButton1Click:Connect(entry.pick)
							row.button.MouseButton2Click:Connect(entry.star)
							row.star.MouseButton1Click:Connect(entry.star)
						end
					end
				end
				paint()
			end
			BF.quick.rebuild = rebuild
			BF.quick.frame = frame
			table.insert(UI.colorRefreshers, paint)
			close.MouseButton1Click:Connect(function()
				Config.BfQuick = false
			end)
			edit.MouseButton1Click:Connect(function()
				choosing = not choosing
				rebuild()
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
				local x = (tonumber(Config.BfQuickX) or -1) >= 0 and Config.BfQuickX or view.X - W - 24
				local y = (tonumber(Config.BfQuickY) or -1) >= 0 and Config.BfQuickY or view.Y * 0.5 - H / 2
				frame.Position = UDim2.fromOffset(math.clamp(x, 0, math.max(view.X - W, 0)), math.clamp(y, 0, math.max(view.Y - H - 8, 0)))
			end
			place()
			local dragFrom, startAt
			table.insert(B.connections, frame.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 and input.Position.Y - frame.AbsolutePosition.Y < 50 then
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
			-- what you own is read again every two seconds from the game's own item list (no
			-- request leaves the PC for it), so a new sword or a changed fruit shows by itself
			local lastItems, lastFruits = 0, os.clock()
			live(function()
				frame.Visible = Config.BfQuick == true
				if os.clock() - lastItems >= 2 then
					lastItems = os.clock()
					T.refreshItems()
				end
				if os.clock() - lastFruits >= 45 and not T.busy() then
					lastFruits = os.clock()
					T.refreshFruits()
				end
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
			local function picker(title, id, side, note)
				heading(page, title, side, note)
				local chosen
				UI.dropdown(page, "Choose", function()
					local names = {}
					for _, entry in ipairs(entriesFor(id)) do
						table.insert(names, (entry.current() and "> " or "") .. (entry.starred and "* " or "") .. entry.label)
					end
					return names
				end, function()
					return chosen or "Choose"
				end, function(value)
					chosen = tostring(value):gsub("^> ", ""):gsub("^%* ", "")
				end)
				local function find()
					for _, entry in ipairs(entriesFor(id)) do
						if entry.label == chosen then
							return entry
						end
					end
				end
				UI.buttonPair(page, "Equip", function()
					local entry = find()
					if entry then
						entry.pick()
					end
				end, "Star / unstar", function()
					local entry = find()
					if entry then
						entry.star()
					end
				end)
			end
			picker("Haki colour", "Haki", "left", "> is the one you have on, * is starred.")
			picker("Sword", "Swords", "left", "Every sword you own. Starred ones come first.")
			picker("Gun", "Guns", "right", "Every gun you own.")
			picker("Accessory", "Wear", "right", "Every accessory you own. Equipping one you have on takes it off.")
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
