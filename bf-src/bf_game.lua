
-- ── Blox Fruits: game layer ──────────────────────────────────────────────────────────────
-- Written from the game's own client scripts (bf-src/game-decompiles) and from what CokeBoys
-- can be SEEN to do (bf-src/COKEBOYS_INVENTORY.md, FINDINGS.md); none of its source is used.
-- Every feature that CokeBoys also has stands back while CokeBoys is loaded with that same
-- feature switched on (B.bf.yield), so the two never both act at once.
;(function()
	local B = BeyRivals
	B.VERSION = "bf-14"
	B.errors = B.errors or {}
	local BF = { log = {}, state = {}, tested = {} }
	B.bf = BF
	local collectionService = game:GetService("CollectionService")
	local replicatedStorage = game:GetService("ReplicatedStorage")
	local lighting = game:GetService("Lighting")
	local LOG_FILE = "BloxFruits/log.txt"

	local function log(text)
		local line = os.date("%H:%M:%S ") .. text
		table.insert(BF.log, line)
		if #BF.log > 120 then
			table.remove(BF.log, 1)
		end
		pcall(function()
			if not isfolder("BloxFruits") then
				makefolder("BloxFruits")
			end
			if isfile(LOG_FILE) and #readfile(LOG_FILE) < 400000 then
				appendfile(LOG_FILE, line .. "\n")
			else
				writefile(LOG_FILE, line .. "\n")
			end
		end)
	end
	BF.note = log
	local function character()
		return localPlayer.Character
	end
	local function root()
		local body = localPlayer.Character
		return body and body:FindFirstChild("HumanoidRootPart")
	end
	local function humanoid()
		local body = localPlayer.Character
		return body and body:FindFirstChildOfClass("Humanoid")
	end
	---Run a game module as the game would (identity 2), then come back to ours.
	local function gameRequire(module)
		local before = getthreadidentity and getthreadidentity() or 8
		if setthreadidentity then
			pcall(setthreadidentity, 2)
		end
		local ok, result = pcall(require, module)
		if setthreadidentity then
			pcall(setthreadidentity, before)
		end
		return ok and result or nil, ok and nil or result
	end
	BF.gameRequire = gameRequire
	---A loop that is restarted if it errors; the last error of each is kept for reading back.
	local function supervise(name, interval, step)
		task.spawn(function()
			while B.alive do
				local ok, problem = pcall(step)
				if not ok then
					if B.errors[name] ~= tostring(problem) then
						log(name .. " error: " .. tostring(problem))
					end
					B.errors[name] = tostring(problem)
				end
				if interval > 0 then
					task.wait(interval)
				else
					runService.Heartbeat:Wait()
				end
			end
		end)
	end
	BF.supervise = supervise
	local function decode(text, fallback)
		local ok, value = pcall(function()
			return httpService:JSONDecode(text)
		end)
		return ok and type(value) == "table" and value or fallback
	end
	function BF.table(key)
		return decode(Config[key] or "{}", {})
	end
	function BF.setTable(key, value)
		Config[key] = httpService:JSONEncode(value)
	end

	-- CokeBoys running beside us: which of its settings means "it is doing this already".
	local COKE = {
		BfAutoBuso = "AutoBuso", BfAutoKen = "AutoObservation", BfDash = "DashBoost", BfSpeed = "SpeedBoost", BfJump = "JumpBoost",
		BfWaterWalk = "WalkOnWater", BfAim = "SkillAimbot", BfFastAttack = "FastAttack", BfEsp = { "ESP", "Enabled" }, BfSky = "SkyChangerEnabled",
		BfHitbox = "HitboxExpander", BfAutoV3 = "AutoV3", BfCamLockOn = "PermanentCamLockMode",
	}
	function BF.cokeLoaded()
		local settings = getgenv().CokeboysSettings
		return type(settings) == "table" and localPlayer.PlayerGui:FindFirstChild("CokeboysUI") ~= nil and settings or nil
	end
	---True while CokeBoys is loaded and has its own version of this feature switched on.
	function BF.yield(key)
		local settings = BF.cokeLoaded()
		local theirs = settings and COKE[key]
		if not theirs then
			return false
		end
		if type(theirs) == "table" then
			local node = settings
			for _, part in ipairs(theirs) do
				node = type(node) == "table" and node[part] or nil
			end
			return node == true
		end
		return settings[theirs] == true
	end
	---Is this feature ours to run right now?
	local function on(key)
		return Config[key] == true and not BF.yield(key)
	end
	BF.on = on

	-- ── Haki ────────────────────────────────────────────────────────────────────────────
	-- Buso: the game's own Aura script calls CommF_("Buso") on the key press when the character
	-- carries the "Buso" tag; `HasBuso` in the character means it is on.
	-- Observation: the game's own Observation script flips Global.OM (setActive) and tells the
	-- server CommE("Ken", state); the player's KenActive attribute is the state. After the
	-- server forces it off (DisableKen) the game itself waits 5 s before it can go back on.
	do
		local lastBuso, kenOffAt, lastKen = 0, 0, 0
		local wasKen = false
		supervise("haki", 0.15, function()
			local body, life = character(), humanoid()
			if not (body and life and life.Health > 0) then
				return
			end
			local now = os.clock()
			if on("BfAutoBuso") and collectionService:HasTag(body, "Buso") and not body:FindFirstChild("HasBuso") and now - lastBuso > 0.4 then
				local remote = replicatedStorage:FindFirstChild("Remotes") and replicatedStorage.Remotes:FindFirstChild("CommF_")
				if remote then
					-- (bf-5. Tried live: it came back after 2.8 s and had been asked for twice, and the call
					-- is a switch, so a second one sent blind turns it off again. Now the server's answer
					-- is waited for, then the armour itself for up to a second, before anything else.)
					BF.state.busoCalls = (BF.state.busoCalls or 0) + 1
					pcall(remote.InvokeServer, remote, "Buso")
					local waited = os.clock()
					while os.clock() - waited < 1 and body.Parent and not body:FindFirstChild("HasBuso") do
						task.wait(0.03)
					end
					lastBuso = os.clock()
				end
			end
			local ken = localPlayer:GetAttribute("KenActive") == true
			if wasKen and not ken then
				kenOffAt = now
			end
			wasKen = ken
			if on("BfAutoKen") and not ken and collectionService:HasTag(body, "Ken") and not body:FindFirstChild("KenDisabled") and now - kenOffAt > 5.6 and now - lastKen > 3 then
				lastKen = now
				local global = gameRequire(replicatedStorage:FindFirstChild("Global"))
				local manager = global and global.OM
				local remote = replicatedStorage:FindFirstChild("Remotes") and replicatedStorage.Remotes:FindFirstChild("CommE")
				if manager and remote and not manager.active then
					manager.radius = 0
					pcall(function()
						manager:setActive(true)
					end)
					remote:FireServer("Ken", true)
					BF.state.kenCalls = (BF.state.kenCalls or 0) + 1
				end
			end
		end)
	end

	-- ── Movement ────────────────────────────────────────────────────────────────────────
	-- All four are things the game's own character scripts read on this side:
	--  * Dodge adds the character's `DashLength` attribute to the dash;
	--  * Movement + Swim adds `SpeedMultiplier - 1` to the run speed and lets you stand on the
	--    sea while `WaterWalking` is set;
	--  * the jump is Humanoid.JumpPower (the game keeps whatever it was last set to);
	--  * `Energy` in the character is what dashes and sky jumps spend.
	do
		local held = {}
		local function hold(body, name, wanted, active)
			local record = held[name]
			if active then
				if not record or record.body ~= body then
					record = { body = body, original = body:GetAttribute(name) }
					held[name] = record
				end
				if body:GetAttribute(name) ~= wanted then
					body:SetAttribute(name, wanted)
				end
			elseif record then
				if record.body == body and record.body.Parent then
					body:SetAttribute(name, record.original)
				end
				held[name] = nil
			end
		end
		local jumpWas
		supervise("movement", 0.15, function()
			local body, life = character(), humanoid()
			if not (body and life) then
				return
			end
			hold(body, "DashLength", tonumber(Config.BfDashLength) or 20, on("BfDash"))
			hold(body, "SpeedMultiplier", tonumber(Config.BfSpeedValue) or 2, on("BfSpeed"))
			hold(body, "WaterWalking", true, on("BfWaterWalk"))
			if on("BfJump") then
				jumpWas = jumpWas or life.JumpPower
				local want = tonumber(Config.BfJumpValue) or 50
				if math.abs(life.JumpPower - want) > 0.5 then
					life.JumpPower = want
				end
			elseif jumpWas then
				life.JumpPower = jumpWas
				jumpWas = nil
			end
			if Config.BfEnergy then
				local energy = body:FindFirstChild("Energy")
				if energy and energy.Value < energy.MaxValue then
					energy.Value = energy.MaxValue
				end
			end
		end)
		BF.releaseMovement = function()
			local body = character()
			if body then
				for name in pairs(held) do
					hold(body, name, nil, false)
				end
			end
			local life = humanoid()
			if life and jumpWas then
				life.JumpPower = jumpWas
			end
		end
	end

	-- ── Targets ─────────────────────────────────────────────────────────────────────────
	local Aim = { target = nil, since = 0, locked = false, keys = {}, lastSkill = 0, lastKey = nil }
	BF.aim = Aim
	local function candidates()
		local list = {}
		local me = root()
		if not me then
			return list
		end
		local mode = Config.BfAimMode
		local excluded = BF.table("BfExclude")
		local reach = tonumber(Config.BfAimDistance) or 900
		local function add(body, player)
			local life = body:FindFirstChildOfClass("Humanoid")
			local part = body:FindFirstChild("HumanoidRootPart")
			if life and part and life.Health > 0 and body ~= localPlayer.Character then
				local gap = (part.Position - me.Position).Magnitude
				if gap <= reach then
					table.insert(list, { body = body, part = part, life = life, player = player, gap = gap })
				end
			end
		end
		if mode ~= "NPCs" then
			for _, player in ipairs(playersService:GetPlayers()) do
				if player ~= localPlayer and player.Character and not excluded[player.Name] then
					local low = Config.BfIgnoreLowLevel and player:FindFirstChild("Data") and player.Data:FindFirstChild("Level") and player.Data.Level.Value < 2099
					local safe = Config.BfAimSafeZone and player:GetAttribute("InSafeZone") == true and Aim.target ~= player.Character
					if not low and not safe then
						add(player.Character, player)
					end
				end
			end
		end
		if mode ~= "Players" then
			local enemies = workspace:FindFirstChild("Enemies")
			for _, body in ipairs(enemies and enemies:GetChildren() or {}) do
				if body:IsA("Model") then
					add(body, nil)
				end
			end
		end
		-- the field of view, unless aiming all round
		if not Config.BfAim360 then
			local camera = workspace.CurrentCamera
			local centre = camera.ViewportSize / 2
			if Config.BfAimFovCursor then
				centre = userInputService:GetMouseLocation()
			end
			local radius = tonumber(Config.BfAimFov) or 350
			local kept = {}
			for _, item in ipairs(list) do
				local point, visible = camera:WorldToViewportPoint(item.part.Position)
				item.off = (Vector2.new(point.X, point.Y) - centre).Magnitude
				if (visible and item.off <= radius) or item.body == Aim.target then
					table.insert(kept, item)
				end
			end
			list = kept
		else
			local camera = workspace.CurrentCamera
			local centre = camera.ViewportSize / 2
			for _, item in ipairs(list) do
				local point = camera:WorldToViewportPoint(item.part.Position)
				item.off = (Vector2.new(point.X, point.Y) - centre).Magnitude
			end
		end
		local priority = Config.BfAimPriority
		table.sort(list, function(a, b)
			if priority == "Lowest HP" then
				return a.life.Health < b.life.Health
			elseif priority == "Crosshair" then
				return (a.off or 0) < (b.off or 0)
			end
			return a.gap < b.gap
		end)
		return list
	end
	BF.candidates = candidates
	local function valid(body)
		if not (body and body.Parent) then
			return false
		end
		local life, part, me = body:FindFirstChildOfClass("Humanoid"), body:FindFirstChild("HumanoidRootPart"), root()
		return life and part and me and life.Health > 0 and (part.Position - me.Position).Magnitude <= (tonumber(Config.BfAimDistance) or 900) * 1.25
	end
	supervise("targets", 0.08, function()
		local wanted = on("BfAim") or on("BfCamLockOn") or Config.BfSoruAim
		if not wanted then
			Aim.target, Aim.locked = nil, false
			return
		end
		local now = os.clock()
		if Aim.target and not valid(Aim.target) then
			Aim.target, Aim.locked = nil, false
		end
		if Aim.locked and Aim.target then
			return
		end
		local list = candidates()
		local best = list[1] and list[1].body
		if best ~= Aim.target then
			-- a target just picked is kept for a moment before another may take its place
			if not Aim.target or now - Aim.since >= (tonumber(Config.BfAimSwitchDelay) or 1) then
				Aim.target, Aim.since = best, now
			end
		end
	end)
	function Aim.swap()
		local list = candidates()
		if #list == 0 then
			return
		end
		local index = 0
		for place, item in ipairs(list) do
			if item.body == Aim.target then
				index = place
			end
		end
		Aim.target, Aim.since = list[index % #list + 1].body, os.clock()
	end
	function Aim.lock()
		if Aim.locked then
			Aim.locked = false
		elseif Aim.target then
			Aim.locked = true
		end
		UI.toast("Target lock", Aim.locked and ("Locked on " .. Aim.target.Name) or "Released", 2)
	end
	---Where a shot should go to meet the target: its position led by its speed for the time
	---the shot takes (distance / Prediction, plus your ping when Auto prediction is on).
	function Aim.point()
		local body = Aim.target
		local part = body and body:FindFirstChild("HumanoidRootPart")
		local me = root()
		if not (part and me) then
			return nil
		end
		local speed = math.max(tonumber(Config.BfPrediction) or 550, 50)
		local lead = (part.Position - me.Position).Magnitude / speed
		if Config.BfAutoPrediction then
			lead += math.clamp(localPlayer:GetNetworkPing(), 0, 0.4)
		end
		local velocity = part.AssemblyLinearVelocity
		return part.Position + Vector3.new(velocity.X, math.clamp(velocity.Y, -40, 40) * 0.5, velocity.Z) * lead, part
	end

	-- ── Skill aim ───────────────────────────────────────────────────────────────────────
	-- The game's skills read where you are pointing from ReplicatedStorage.Mouse (a table whose
	-- `Hit` and `Target` the game refreshes every frame; it even has a built-in "AAIM" branch
	-- that points it at the nearest player). While a skill key is down, and for a moment
	-- after, reads of those two fields are answered with the target instead. The game's own
	-- values are kept underneath and come back the moment the aim is off or unloaded.
	do
		local SKILL_KEYS = { Z = true, X = true, C = true, V = true, F = true }
		local TYPES = { ["Melee"] = "Melee", ["Blox Fruit"] = "Fruit", ["Sword"] = "Sword", ["Gun"] = "Gun" }
		local function weaponType()
			local body = character()
			local tool = body and body:FindFirstChildOfClass("Tool")
			return tool and TYPES[tool.ToolTip] or nil, tool
		end
		BF.weaponType = weaponType
		-- (bf-6. The game binds its skill keys and R itself, so Roblox reports those presses as
		-- "already handled": going by that flag, as bf-5 did, no skill key was ever seen. Only a
		-- text box having the keyboard counts as typing.)
		table.insert(B.connections, userInputService.InputBegan:Connect(function(input)
			if userInputService:GetFocusedTextBox() then
				return
			end
			local name = input.KeyCode.Name
			if SKILL_KEYS[name] then
				Aim.keys[name] = true
				Aim.lastSkill, Aim.lastKey = os.clock(), name
			elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
				Aim.keys.M1 = true
				Aim.lastM1 = os.clock()
				Aim.lastSkill, Aim.lastKey = os.clock(), "M1"
			end
		end))
		table.insert(B.connections, userInputService.InputEnded:Connect(function(input)
			local name = input.KeyCode.Name
			if SKILL_KEYS[name] then
				Aim.keys[name] = nil
				Aim.lastSkill = os.clock()
			elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
				Aim.keys.M1 = nil
				Aim.lastSkill = os.clock()
			end
		end))
		---Is a skill being cast right now that the aim may steer?
		function Aim.casting()
			local key
			for name in pairs(Aim.keys) do
				key = name
			end
			if not key and os.clock() - Aim.lastSkill < 0.45 then
				key = Aim.lastKey
			end
			-- (bf-11. Seen live: an X skill went on sending the pointer after the key was let go,
			-- and by then the aim had already stood down. While the game still marks you as busy
			-- with a skill, up to 4 s after the key, the aim stays on it.)
			if not key and Aim.lastKey and Aim.lastKey ~= "M1" and os.clock() - Aim.lastSkill < 4 then
				local body = character()
				local busy = body and body:FindFirstChild("Busy")
				if busy and busy.Value == true then
					key = Aim.lastKey
				end
			end
			if not key then
				return false
			end
			local kind = weaponType()
			if not kind then
				return false
			end
			if key == "M1" and kind ~= "Fruit" and kind ~= "Gun" then
				return false
			end
			return not BF.table("BfBlacklist")[kind .. "|" .. key]
		end
		local hooked, stillOurs
		local HALF_TURN = CFrame.Angles(0, math.pi, 0)
		local function answer(field)
			local forced = Aim.forceUntil and os.clock() < Aim.forceUntil
			if not (B.alive and Aim.target and (forced or (on("BfAim") and Aim.casting()))) then
				return nil
			end
			local point, part = Aim.point()
			if not point then
				return nil
			end
			BF.state.aimAnswers = (BF.state.aimAnswers or 0) + 1
			if field == "Target" then
				return part
			end
			return CFrame.new(point, workspace.CurrentCamera.CFrame.Position) * HALF_TURN
		end
		local function install()
			local module = replicatedStorage:FindFirstChild("Mouse")
			local mouse = module and gameRequire(module)
			if type(mouse) ~= "table" then
				return false, "the game's Mouse module did not load"
			end
			local meta = getmetatable(mouse)
			if type(meta) ~= "table" or type(meta.__index) ~= "function" then
				return false, "the game's Mouse table is not built as expected"
			end
			local shadow = { Hit = rawget(mouse, "Hit"), Target = rawget(mouse, "Target") }
			local oldIndex, oldNew = meta.__index, meta.__newindex
			-- (seen live: the metatable is read-only. It is opened for the change and shut again after.)
			local shut = {}
			for _, item in ipairs({ meta, mouse }) do
				if table.isfrozen(item) then
					if not setreadonly then
						return false, "the game's Mouse table is read-only and this executor cannot open it"
					end
					setreadonly(item, false)
					shut[item] = true
				end
			end
			local function reshut()
				for item in pairs(shut) do
					pcall(setreadonly, item, true)
				end
			end
			rawset(mouse, "Hit", nil)
			rawset(mouse, "Target", nil)
			meta.__newindex = function(self, key, value)
				if key == "Hit" or key == "Target" then
					shadow[key] = value
				else
					rawset(self, key, value)
				end
			end
			local ourIndex = function(self, key)
				if key == "Hit" or key == "Target" then
					local ok, ours = pcall(answer, key)
					if ok and ours then
						return ours
					end
					if not ok and BF.state.aimError ~= tostring(ours) then
						BF.state.aimError = tostring(ours)
					end
					return shadow[key]
				end
				return oldIndex(self, key)
			end
			meta.__index = ourIndex
			-- Is our answer still the one the game's Mouse table asks? (see the note at the loop below)
			stillOurs = function()
				return meta.__index == ourIndex
			end
			reshut()
			-- (Seen live with CokeBoys loaded: something can put a plain `Hit` straight back on the
			-- table, and a plain field is read without asking us. Any such value is moved under
			-- ours again on every frame, so the answer above stays the one that is read.)
			local function sweep()
				for _, field in ipairs({ "Hit", "Target" }) do
					local plain = rawget(mouse, field)
					if plain ~= nil then
						shadow[field] = plain
						rawset(mouse, field, nil)
					end
				end
			end
			local sweeps = { runService.Heartbeat:Connect(sweep), runService.RenderStepped:Connect(sweep), runService.Stepped:Connect(sweep) }
			hooked = function()
				for _, connection in ipairs(sweeps) do
					connection:Disconnect()
				end
				-- Only what is still ours is taken back off: a newer copy of this script may have put
				-- its own answer on since (that is what broke bf-9, see below).
				if meta.__index ~= ourIndex then
					return
				end
				for item in pairs(shut) do
					pcall(setreadonly, item, false)
				end
				meta.__index, meta.__newindex = oldIndex, oldNew
				rawset(mouse, "Hit", shadow.Hit)
				rawset(mouse, "Target", shadow.Target)
				reshut()
			end
			return true
		end
		-- bf-10. USER: "I enabled NPC targeting and used skills against NPCs. The skills were not
		-- aimed correctly". The log of that fight: "aim answers 0". Reproduced afterwards: a
		-- target was held, a real Z press was seen, the fruit's own code read Mouse.Hit 51 times,
		-- and not one read came to us: the game's own __index was back on the table. Cause: on a
		-- reload the copy being replaced tidies up a quarter of a second AFTER it is told to go,
		-- by which time the new copy had already put its answer on; the old copy then "restored"
		-- the table over it, and the new copy went on believing it was in place. Every reload
		-- since bf-4 left the aim dead. Now the old copy only removes an answer that is still its
		-- own, and this loop checks four times a second that ours is still there and puts it
		-- back if anything has taken it off.
		supervise("skill aim", 0.25, function()
			local want = on("BfAim") or Config.BfSoruAim == true
			if hooked and stillOurs and not stillOurs() then
				hooked = nil
				BF.state.aimRehooks = (BF.state.aimRehooks or 0) + 1
				log("Skill aim: our answer had been taken off the game's Mouse table; putting it back")
			end
			if want and not hooked then
				local ok, why = install()
				if not ok and BF.state.aimProblem ~= why then
					BF.state.aimProblem = why
					log("Skill aim could not start: " .. tostring(why))
				elseif ok then
					BF.state.aimProblem = nil
					log("Skill aim: answering the game's Mouse table")
				end
			elseif not want and hooked then
				hooked()
				hooked = nil
			end
		end)
		BF.releaseAim = function()
			if hooked then
				pcall(hooked)
				hooked = nil
			end
		end
	end

	-- ── Casting, and Soru ───────────────────────────────────────────────────────────────
	-- A skill is cast the way you cast it: the weapon is taken out (Humanoid:EquipTool) and
	-- its key is pressed as real input, so the game's own cast code, cooldowns and aim all
	-- apply. Soru (flash step) is the game's key R; it goes to where the game's Mouse points.
	do
		local virtualInput = game:GetService("VirtualInputManager")
		local TIPS = { Melee = "Melee", Fruit = "Blox Fruit", Sword = "Sword", Gun = "Gun" }
		local function findTool(kind)
			local body = character()
			for _, holder in ipairs({ body, localPlayer:FindFirstChild("Backpack") }) do
				for _, tool in ipairs(holder and holder:GetChildren() or {}) do
					if tool:IsA("Tool") and tool.ToolTip == TIPS[kind] then
						return tool, holder == body
					end
				end
			end
			return nil
		end
		BF.findTool = findTool
		local function press(keyName, hold)
			local code = Enum.KeyCode[keyName]
			virtualInput:SendKeyEvent(true, code, false, game)
			task.wait(hold and hold > 0 and hold or 0.05)
			virtualInput:SendKeyEvent(false, code, false, game)
		end
		BF.press = press
		---Is that skill off cooldown, as far as the character's own attributes say?
		function BF.ready(kind, keyName)
			local body = character()
			local value = body and body:GetAttribute(kind .. keyName .. "Cooldown")
			return not value or value <= 0
		end
		---Take the weapon out if needed and press the skill key. Returns false when there is no such weapon.
		function BF.cast(kind, keyName, hold)
			local life = humanoid()
			local tool, held = findTool(kind)
			if not (tool and life and life.Health > 0) then
				return false
			end
			if not held then
				life:EquipTool(tool)
				task.wait(0.08)
			end
			press(keyName, hold)
			return true
		end
		---Flash step to the target: the aim answers the game's Mouse for a moment and R is pressed.
		function BF.soruAim()
			if not Aim.target then
				UI.toast("Soru aim", "No target.", 2)
				return
			end
			Aim.forceUntil = os.clock() + 0.3
			press("R")
		end
		-- Soru then skills (CokeBoys: "Soru / Flash Step -> Skill"). A flash step of your own
		-- is seen as R going down and you being somewhere else a moment later; the chain
		-- (Config.BfSoruChain, in order) is then cast, each skill only if it is ready.
		local running = false
		-- (bf-7. The game's own handler for R runs before ours and has already moved you by the
		-- time we look, so "where you were" is taken from the frames just before the press.)
		local trail = {}
		table.insert(B.connections, runService.Heartbeat:Connect(function()
			local me = root()
			if me then
				table.insert(trail, me.Position)
				if #trail > 4 then
					table.remove(trail, 1)
				end
			end
		end))
		table.insert(B.connections, userInputService.InputBegan:Connect(function(input)
			if userInputService:GetFocusedTextBox() or input.KeyCode ~= Enum.KeyCode.R then
				return
			end
			if Config.BfSoruAimNormal and Config.BfSoruAim and Aim.target then
				Aim.forceUntil = os.clock() + 0.3
			end
			if not Config.BfSoruChainOn or running or BF.cokeLoaded() then
				return
			end
			local me = root()
			if not me then
				return
			end
			running = true
			task.spawn(function()
				local from, began = trail[1] or me.Position, os.clock()
				local moved = false
				while os.clock() - began < 0.45 do
					local now = root()
					if now and (now.Position - from).Magnitude > 12 then
						moved = true
						break
					end
					task.wait()
				end
				if moved then
					task.wait(math.max(tonumber(Config.BfSoruDelay) or 0.1, 0))
					local done = {}
					for _, step in ipairs(BF.table("BfSoruChain")) do
						local kind, keyName = tostring(step.Weapon), tostring(step.Key)
						if TIPS[kind] and Enum.KeyCode[keyName] and BF.ready(kind, keyName) and BF.cast(kind, keyName) then
							table.insert(done, kind .. " " .. keyName)
							task.wait(0.12)
						end
					end
					BF.state.soruChains = (BF.state.soruChains or 0) + 1
					BF.state.lastChain = #done > 0 and table.concat(done, ", ") or "nothing was ready"
				end
				running = false
			end)
		end))
	end

	-- ── Camera lock and the target mark ─────────────────────────────────────────────────
	do
		local line, ring
		pcall(function()
			line = Drawing.new("Line")
			line.Visible = false
			ring = Drawing.new("Circle")
			ring.Visible, ring.Filled, ring.NumSides = false, false, 64
		end)
		local COLOURS = { Gold = Color3.fromHex("F2B33D"), White = Color3.new(1, 1, 1), Red = Color3.fromHex("E5484D"), Green = Color3.fromHex("46C47E"), Pink = Color3.fromRGB(255, 83, 153), Blue = Color3.fromRGB(90, 160, 255) }
		BF.indicatorColours = { "Gold", "White", "Red", "Green", "Pink", "Blue" }
		table.insert(B.connections, runService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			local target = Aim.target
			local part = target and target:FindFirstChild("HumanoidRootPart")
			local me = root()
			if on("BfCamLockOn") and part and me then
				local eye = camera.CFrame.Position
				camera.CFrame = CFrame.lookAt(eye, part.Position)
			end
			if line then
				local show = part and me and Config.BfIndicator == "Line" and (on("BfAim") or on("BfCamLockOn"))
				if show then
					local from, fromSeen = camera:WorldToViewportPoint(me.Position)
					local to, toSeen = camera:WorldToViewportPoint(part.Position)
					show = fromSeen and toSeen
					if show then
						line.From, line.To = Vector2.new(from.X, from.Y), Vector2.new(to.X, to.Y)
						line.Color = COLOURS[Config.BfIndicatorColor] or COLOURS.Gold
						line.Thickness = tonumber(Config.BfIndicatorThickness) or 3
						line.Transparency = Aim.locked and 1 or 0.85
					end
				end
				line.Visible = show and true or false
			end
			if ring then
				local show = Config.BfAimShowFov and on("BfAim") and not Config.BfAim360
				if show then
					ring.Position = Config.BfAimFovCursor and userInputService:GetMouseLocation() or camera.ViewportSize / 2
					ring.Radius = tonumber(Config.BfAimFov) or 350
					ring.Color = COLOURS[Config.BfIndicatorColor] or COLOURS.Gold
					ring.Thickness = 1
				end
				ring.Visible = show and true or false
			end
		end))
		BF.releaseDrawings = function()
			pcall(function()
				line:Remove()
				ring:Remove()
			end)
		end
	end

	-- ── Fast attack ─────────────────────────────────────────────────────────────────────
	-- From the game's CombatController and CombatUtil: a basic attack is one RegisterAttack
	-- (how long the swing lasts, which swing of the combo) followed by the hits it found, which
	-- the game itself sends through Global.SendHitsToServer (first hit part, then the list of
	-- { character, part }). The game waits out each swing's animation before the next; this
	-- repeats the same two calls every "Attack delay" while you HOLD the mouse button with a
	-- melee weapon or sword out, on whatever is within reach in front of you.
	do
		-- bf-14. USER: "make potent hubs fast attack the same as cokeboys. exact same. i shouldn't
		-- have to hold m1 and the range on it should be higher than it currently is." Watched
		-- with CokeBoys loaded and M1 left alone: it hits whatever is near by itself, with melee
		-- or sword out. So "without holding the button" is now the way it works unless switched
		-- off. Settings saved before this are moved over once.
		if Config.BfFastRev ~= 2 then
			Config.BfFastRev = 2
			Config.BfFastAura = true
			-- (measured with CokeBoys loaded, M1 untouched, walking backwards from Forest Pirates:
			-- hits out to 60 studs steadily, a few to 75, none past 76)
			Config.BfFastReach = 60
		end
		local combo, lastAt, sent = 0, 0, 0
		local registerAttack, sendHits
		-- bf-10. USER: "I attacked NPCs, but fast attack did not work." The log of that fight:
		-- "fast attack error: Cannot require a non-RobloxScript module from a RobloxScript", on
		-- every attempt. The loop below runs once a frame (woken by Heartbeat), and a thread woken
		-- that way may not load the game's modules. The two things it needs are now fetched once,
		-- here, from an ordinary thread: the game's own SendHitsToServer function, and the
		-- RegisterAttack remote taken straight from where it sits (no module needed).
		task.spawn(function()
			while B.alive and not (registerAttack and sendHits) do
				local folder = replicatedStorage:FindFirstChild("Modules") and replicatedStorage.Modules:FindFirstChild("Net")
				registerAttack = registerAttack or (folder and folder:FindFirstChild("RE/RegisterAttack"))
				local global = gameRequire(replicatedStorage:FindFirstChild("Global"))
				if global and type(global.SendHitsToServer) == "function" then
					sendHits = global.SendHitsToServer
				end
				if not (registerAttack and sendHits) then
					task.wait(1)
				end
			end
			BF.state.fastReady = registerAttack ~= nil and sendHits ~= nil
		end)
		supervise("fast attack", 0, function()
			if not on("BfFastAttack") then
				return
			end
			local now = os.clock()
			local delay = math.max(tonumber(Config.BfFastDelay) or 0.02, 0.02)
			if now - lastAt < delay then
				return
			end
			-- (held, or clicked within the last half second: clicking fast counts as holding)
			local clicking = userInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or (Aim.lastM1 and now - Aim.lastM1 < 0.5)
			if not (Config.BfFastAura or clicking) or userInputService:GetFocusedTextBox() then
				return
			end
			local kind, tool = BF.weaponType()
			local body, me, life = character(), root(), humanoid()
			if not (tool and me and life and life.Health > 0) or (kind ~= "Melee" and kind ~= "Sword") then
				return
			end
			if body:FindFirstChild("Stun") and body.Stun.Value > 0 then
				return
			end
			local reach = tonumber(Config.BfFastReach) or 18
			local hits = {}
			local function consider(other)
				local part = other:FindFirstChild("HumanoidRootPart")
				local otherLife = other:FindFirstChildOfClass("Humanoid")
				if part and otherLife and otherLife.Health > 0 and other ~= body and (part.Position - me.Position).Magnitude <= reach then
					table.insert(hits, { other, part })
				end
			end
			local excluded = BF.table("BfExclude")
			for _, player in ipairs(playersService:GetPlayers()) do
				if player ~= localPlayer and player.Character and not excluded[player.Name] and player:GetAttribute("InSafeZone") ~= true then
					consider(player.Character)
				end
			end
			local enemies = workspace:FindFirstChild("Enemies")
			for _, other in ipairs(enemies and enemies:GetChildren() or {}) do
				consider(other)
			end
			if #hits == 0 then
				return
			end
			table.sort(hits, function(one, two)
				return (one[2].Position - me.Position).Magnitude < (two[2].Position - me.Position).Magnitude
			end)
			if not (registerAttack and sendHits) then
				error("the game's attack calls are not found yet")
			end
			lastAt = now
			combo = combo % 4 + 1
			-- bf-13. Measured live, both scripts on the same Forest Pirate: with (0.02, swing number)
			-- the hits were accepted but only at the game's normal pace (2,685 health every ~0.5 s);
			-- CokeBoys got the same hit every ~0.26 s, and what it sends as the swing's length is
			-- "not a number" (0/0), alone, about every 25 ms. A length the server cannot compare
			-- against is what lifts its wait between hits; so that is what is sent here too.
			registerAttack:FireServer(0 / 0)
			local first = table.remove(hits, 1)
			-- (how much health the first one has now, to see afterwards whether the hits count)
			local firstLife = first[1]:FindFirstChildOfClass("Humanoid")
			local healthBefore = firstLife and firstLife.Health
			-- bf-12. USER: "fast attack still doesn't work". Watched live while he fought: aim answers
			-- climbed, fast attacks stayed 0, with the same "Cannot require a non-RobloxScript
			-- module" error. It was never our own loading of a module: the game's SendHitsToServer
			-- itself calls require() inside, and it was being run with the executor's identity,
			-- under which the game's require refuses. It is now called as the game (identity 2).
			local before = getthreadidentity and getthreadidentity() or 8
			setthreadidentity(2)
			local okSend, sendProblem = pcall(sendHits, first[2], hits)
			setthreadidentity(before)
			if not okSend then
				error("SendHitsToServer: " .. tostring(sendProblem))
			end
			sent += 1
			BF.state.fastAttacks = sent
			if firstLife and healthBefore then
				local gap = (first[2].Position - me.Position).Magnitude
				BF.state.fastFurthestTried = math.max(BF.state.fastFurthestTried or 0, gap)
				task.delay(0.6, function()
					if firstLife.Parent and firstLife.Health < healthBefore - 0.5 then
						BF.state.fastDamaged = (BF.state.fastDamaged or 0) + 1
						-- (only when it was the one thing in reach is the distance a clean reading)
						if #hits == 0 then
							BF.state.fastFurthestHit = math.max(BF.state.fastFurthestHit or 0, gap)
						end
					end
				end)
			end
		end)
	end

	-- ── Race ability ────────────────────────────────────────────────────────────────────
	-- The game's RaceAbility script sends CommE("ActivateAbility") on T. Auto V3 sends the same
	-- every few seconds; with "Only in a fight" (CokeBoys' Smart V3, as far as its one line of
	-- description goes) it waits until the game marks you as in combat.
	do
		local lastAt = 0
		supervise("race", 0.5, function()
			if not on("BfAutoV3") then
				return
			end
			local body, life = character(), humanoid()
			if not (body and life and life.Health > 0) or os.clock() - lastAt < 4 then
				return
			end
			if Config.BfSmartV3 and body:GetAttribute("InCombat") ~= true then
				return
			end
			local remote = replicatedStorage:FindFirstChild("Remotes") and replicatedStorage.Remotes:FindFirstChild("CommE")
			if remote then
				lastAt = os.clock()
				remote:FireServer("ActivateAbility")
				BF.state.v3Calls = (BF.state.v3Calls or 0) + 1
			end
		end)
	end

	-- ── Hitboxes ────────────────────────────────────────────────────────────────────────
	-- For gun shots: other players' root parts are made bigger on your side (and put back),
	-- so a shot that passes near still meets one. Only the root part, which nothing stands on.
	do
		local grown = {}
		local function shrink(part)
			local record = grown[part]
			if record then
				if part.Parent then
					part.Size, part.Transparency, part.CanCollide = record.size, record.transparency, record.collide
				end
				grown[part] = nil
			end
		end
		supervise("hitboxes", 0.25, function()
			local want = on("BfHitbox")
			local size = tonumber(Config.BfHitboxSize) or 10
			local seen = {}
			if want then
				local excluded = BF.table("BfExclude")
				local bodies = {}
				for _, player in ipairs(playersService:GetPlayers()) do
					if player ~= localPlayer and player.Character and not excluded[player.Name] then
						table.insert(bodies, player.Character)
					end
				end
				if Config.BfHitboxNpcs then
					local enemies = workspace:FindFirstChild("Enemies")
					for _, body in ipairs(enemies and enemies:GetChildren() or {}) do
						table.insert(bodies, body)
					end
				end
				for _, body in ipairs(bodies) do
					local part = body:FindFirstChild("HumanoidRootPart")
					local life = body:FindFirstChildOfClass("Humanoid")
					if part and life and life.Health > 0 then
						if not grown[part] then
							grown[part] = { size = part.Size, transparency = part.Transparency, collide = part.CanCollide }
						end
						seen[part] = true
						local wanted = Vector3.new(size, size, size)
						if part.Size ~= wanted then
							part.Size = wanted
						end
						part.CanCollide = false
						part.Transparency = Config.BfHitboxShow and 0.75 or grown[part].transparency
					end
				end
			end
			for part in pairs(grown) do
				if not seen[part] then
					shrink(part)
				end
			end
		end)
		BF.releaseHitboxes = function()
			for part in pairs(grown) do
				shrink(part)
			end
		end
	end

	-- ── Player ESP ──────────────────────────────────────────────────────────────────────
	do
		local holder = Instance.new("Folder")
		holder.Name = "PotentBloxFruitsEsp"
		local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
		for _, old in ipairs(guiParent:GetChildren()) do
			if old.Name == holder.Name then
				old:Destroy()
			end
		end
		holder.Parent = guiParent
		local tags = {}
		local function short(value)
			if value >= 1e6 then
				return ("%.1fM"):format(value / 1e6)
			elseif value >= 1e3 then
				return ("%.0fK"):format(value / 1e3)
			end
			return tostring(math.floor(value))
		end
		local function bountyColour(bounty)
			if bounty >= 20e6 then
				return Color3.fromHex("E5484D")
			elseif bounty >= 10e6 then
				return Color3.fromRGB(255, 140, 60)
			elseif bounty >= 5e6 then
				return Color3.fromHex("F2B33D")
			elseif bounty >= 1e6 then
				return Color3.fromHex("46C47E")
			end
			return Color3.fromHex("E9EEF0")
		end
		local function build(player)
			local board = Instance.new("BillboardGui")
			board.AlwaysOnTop, board.LightInfluence, board.Size = true, 0, UDim2.fromOffset(260, 70)
			local head = Instance.new("TextLabel")
			head.BackgroundTransparency, head.Size, head.TextStrokeTransparency = 1, UDim2.new(1, 0, 0, 16), 0.2
			head.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
			head.Parent = board
			local back = Instance.new("Frame")
			back.BackgroundColor3, back.BorderSizePixel, back.AnchorPoint = Color3.fromHex("16212A"), 0, Vector2.new(0.5, 0)
			back.Parent = board
			local fill = Instance.new("Frame")
			fill.BorderSizePixel, fill.Size = 0, UDim2.fromScale(1, 1)
			fill.Parent = back
			local info = Instance.new("TextLabel")
			info.BackgroundTransparency, info.TextStrokeTransparency, info.TextYAlignment = 1, 0.3, Enum.TextYAlignment.Top
			info.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
			info.TextColor3 = Color3.fromHex("E9EEF0")
			info.Parent = board
			board.Parent = holder
			return { board = board, head = head, back = back, fill = fill, info = info }
		end
		supervise("esp", 0.12, function()
			local show = on("BfEsp")
			local me = root()
			local seen = {}
			if show and me then
				local size = tonumber(Config.BfEspTextSize) or 12
				for _, player in ipairs(playersService:GetPlayers()) do
					local body = player ~= localPlayer and player.Character
					local part = body and body:FindFirstChild("HumanoidRootPart")
					local life = body and body:FindFirstChildOfClass("Humanoid")
					local gap = part and (part.Position - me.Position).Magnitude
					if part and life and life.Health > 0 and not (Config.BfEspLimit and gap > (tonumber(Config.BfEspMax) or 2500)) then
						local tag = tags[player]
						if not tag then
							tag = build(player)
							tags[player] = tag
						end
						seen[player] = true
						tag.board.Adornee = part
						tag.board.StudsOffsetWorldSpace = Vector3.new(0, tonumber(Config.BfEspOffset) or 4, 0)
						local data = player:FindFirstChild("Data")
						local stats = player:FindFirstChild("leaderstats")
						local bounty = stats and stats:FindFirstChild("Bounty/Honor") and stats["Bounty/Honor"].Value or 0
						local words = {}
						if Config.BfEspName then
							table.insert(words, player.DisplayName)
						end
						if Config.BfEspLevel and data and data:FindFirstChild("Level") then
							table.insert(words, "Lv " .. data.Level.Value)
						end
						if Config.BfEspBounty then
							table.insert(words, short(bounty))
						end
						tag.head.Text, tag.head.TextSize = table.concat(words, "  "), size + 1
						tag.head.TextColor3 = Config.BfEspBountyColors and bountyColour(bounty) or Color3.fromHex("E9EEF0")
						tag.head.Visible = #words > 0
						local y = 18
						local share = math.clamp(life.Health / math.max(life.MaxHealth, 1), 0, 1)
						tag.back.Visible = Config.BfEspHealthBar == true
						if Config.BfEspHealthBar then
							tag.back.Position, tag.back.Size = UDim2.new(0.5, 0, 0, y), UDim2.fromOffset(tonumber(Config.BfEspBarWidth) or 120, 4)
							tag.fill.Size = UDim2.fromScale(share, 1)
							tag.fill.BackgroundColor3 = Color3.fromHex("E5484D"):Lerp(Color3.fromHex("46C47E"), share)
							y += 6
						end
						local lines = {}
						if Config.BfEspHealthText then
							table.insert(lines, ("%s / %s"):format(short(life.Health), short(life.MaxHealth)))
						end
						local second = {}
						if Config.BfEspRace and data and data:FindFirstChild("Race") then
							table.insert(second, tostring(data.Race.Value))
						end
						if Config.BfEspKen and player:GetAttribute("KenActive") ~= nil then
							table.insert(second, player:GetAttribute("KenActive") and "Ken on" or "Ken off")
						end
						if Config.BfEspDistance then
							table.insert(second, ("%dm"):format(gap / 3.5))
						end
						if #second > 0 then
							table.insert(lines, table.concat(second, "  "))
						end
						if Config.BfEspPvp then
							local state = player:GetAttribute("InSafeZone") and "safe zone" or (body:GetAttribute("InCombat") and "IN COMBAT" or nil)
							if state then
								table.insert(lines, state)
							end
						end
						tag.info.Position, tag.info.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, #lines * (size + 2))
						tag.info.Text, tag.info.TextSize = table.concat(lines, "\n"), size
						tag.board.Size = UDim2.fromOffset(260, y + #lines * (size + 2) + 2)
						tag.board.Enabled = true
					end
				end
			end
			for player, tag in pairs(tags) do
				if not seen[player] then
					tag.board:Destroy()
					tags[player] = nil
				end
			end
			BF.state.espShown = 0
			for _ in pairs(tags) do
				BF.state.espShown += 1
			end
		end)
		BF.releaseEsp = function()
			holder:Destroy()
		end
	end

	-- ── Sky ─────────────────────────────────────────────────────────────────────────────
	-- A Sky of our own is put into Lighting and the game's is set aside (not destroyed), and
	-- put back when this is off. "Flaming Sunset" is the sky seen in Lighting with CokeBoys'
	-- preset of that name on.
	do
		BF.SKIES = {
			["Flaming Sunset"] = { Bk = 415688378, Dn = 415688193, Ft = 415688242, Lf = 415688310, Rt = 415688274, Up = 415688354 },
		}
		BF.skyNames = { "Flaming Sunset" }
		local ours, asideParent = nil, {}
		local function restore()
			if ours then
				ours:Destroy()
				ours = nil
			end
			for sky in pairs(asideParent) do
				if sky.Parent == nil then
					pcall(function()
						sky.Parent = lighting
					end)
				end
			end
			asideParent = {}
		end
		supervise("sky", 1, function()
			local preset = on("BfSky") and BF.SKIES[Config.BfSkyPreset]
			if not preset then
				restore()
				return
			end
			if not ours or ours.Parent ~= lighting then
				ours = Instance.new("Sky")
				ours.Name = "PotentSky"
				ours.Parent = lighting
			end
			for face, id in pairs(preset) do
				local value = "rbxassetid://" .. id
				if ours["Skybox" .. face] ~= value then
					ours["Skybox" .. face] = value
				end
			end
			for _, sky in ipairs(lighting:GetChildren()) do
				if sky:IsA("Sky") and sky ~= ours then
					asideParent[sky] = true
					sky.Parent = nil
				end
			end
		end)
		BF.releaseSky = restore
	end

	-- ── Keys ────────────────────────────────────────────────────────────────────────────
	-- Each is a setting you can change on the Keys page (Backspace clears one).
	do
		local function flip(key, name)
			Config[key] = not Config[key]
			for _, refresh in ipairs(B.toggleRefreshers or {}) do
				pcall(refresh)
			end
			UI.toast(name, Config[key] and "On" or "Off", 2)
		end
		local ACTIONS = {
			BfKeyAim = function()
				flip("BfAim", "Skill aim")
			end,
			BfKeyFast = function()
				flip("BfFastAttack", "Fast attack")
			end,
			BfKeyCamLock = function()
				flip("BfCamLockOn", "Camera lock")
			end,
			BfKeyLock = function()
				Aim.lock()
			end,
			BfKeySwap = function()
				Aim.swap()
			end,
			BfKeySoru = function()
				if Config.BfSoruAim then
					BF.soruAim()
				end
			end,
		}
		BF.keyActions = ACTIONS
		table.insert(B.connections, userInputService.InputBegan:Connect(function(input)
			if UI.capturing or userInputService:GetFocusedTextBox() or input.KeyCode == Enum.KeyCode.Unknown then
				return
			end
			-- (CokeBoys answers the same keys while it is loaded: leave them to it)
			if BF.cokeLoaded() then
				return
			end
			local name = input.KeyCode.Name
			for key, action in pairs(ACTIONS) do
				if Config[key] == name then
					task.spawn(action)
				end
			end
		end))
	end

	-- ── The old Potent tools (fruit switcher, gacha, repair, fishing, boat speed, weather) ──
	-- They are being moved into this menu a piece at a time. Until each one is, the whole old
	-- script still runs from its own file with its own windows.
	function BF.legacy()
		local path
		for _, name in ipairs({ "Potent/bloxfruits_legacy.lua" }) do
			if isfile(name) then
				path = name
			end
		end
		if not path then
			return false, "Potent/bloxfruits_legacy.lua is not there"
		end
		local chunk, problem = loadstring(readfile(path), "=PotentBloxFruitsLegacy")
		if not chunk then
			return false, tostring(problem)
		end
		task.spawn(chunk)
		return true
	end

	-- Leaving: everything that was changed is put back.
	task.spawn(function()
		while B.alive do
			task.wait(0.25)
		end
		pcall(BF.releaseAim)
		pcall(BF.releaseMovement)
		pcall(BF.releaseDrawings)
		pcall(BF.releaseEsp)
		pcall(BF.releaseSky)
		pcall(BF.releaseHitboxes)
	end)
	-- What ran, once a minute, for reading back after a fight.
	task.spawn(function()
		local last = ""
		while B.alive do
			task.wait(60)
			local line = ("aim answers %d (put back %d times), fast attacks %d (%d followed by the target losing health), soru chains %d, buso calls %d, ken calls %d"):format(BF.state.aimAnswers or 0, BF.state.aimRehooks or 0, BF.state.fastAttacks or 0, BF.state.fastDamaged or 0, BF.state.soruChains or 0, BF.state.busoCalls or 0, BF.state.kenCalls or 0)
			if line ~= last then
				last = line
				log("so far: " .. line)
			end
		end
	end)
	log(("Blox Fruits %s loaded%s"):format(B.VERSION, BF.cokeLoaded() and "; CokeBoys is running, shared features stand back" or ""))
end)()
