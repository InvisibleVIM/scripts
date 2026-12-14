
-- ── Blox Fruits: game layer ──────────────────────────────────────────────────────────────
-- Written from the game's own client scripts (bf-src/game-decompiles) and from what CokeBoys
-- can be SEEN to do (bf-src/COKEBOYS_INVENTORY.md, FINDINGS.md); none of its source is used.
-- Every feature that CokeBoys also has stands back while CokeBoys is loaded with that same
-- feature switched on (B.bf.yield), so the two never both act at once.
;(function()
	local B = BeyRivals
	B.VERSION = "bf-23"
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
		BfHitbox = "HitboxExpander", BfAutoV3 = "AutoV3", BfAutoV4 = "AutoV4", BfSmartV4 = "SmartV4", BfAntiCombo = "AntiCombo", BfAntiStun = "AntiStun", BfUnbreakable = "UnbreakableSkills", BfSafeMode = "SafeModeEnabled", BfCamLockOn = "PermanentCamLockMode",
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
			-- Smart observation keeps it on like Auto does; its own part (the ken trick and the
			-- switch-off on moves that go through it) is further down, with the defence code.
			local smart = Config.BfSmartKen == true and not BF.cokeLoaded()
			local wanted = now >= (BF.state.kenHoldUntil or 0)
			if (on("BfAutoKen") or smart) and wanted and not ken and collectionService:HasTag(body, "Ken") and not body:FindFirstChild("KenDisabled") and now - kenOffAt > 5.6 and now - lastKen > 3 then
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
	-- bf-15. USER: "Player aimbot should only target players who have PvP enabled and are outside
	-- a safe zone. Never target players with PvP disabled or players currently protected by a
	-- safe zone ... Immediately release a target if they enter a safe zone or become
	-- ineligible." Both are attributes the game keeps on every player (PvpDisabled, InSafeZone).
	-- This is a rule, not a setting, and it is checked again on every pass, locked or not.
	-- NPCs are untouched by it.
	function Aim.playerOpen(player)
		return player:GetAttribute("PvpDisabled") ~= true and player:GetAttribute("InSafeZone") ~= true
	end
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
				if player ~= localPlayer and player.Character and not excluded[player.Name] and Aim.playerOpen(player) then
					local low = Config.BfIgnoreLowLevel and player:FindFirstChild("Data") and player.Data:FindFirstChild("Level") and player.Data.Level.Value < 2099
					if not low then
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
		local owner = playersService:GetPlayerFromCharacter(body)
		if owner then
			if not Aim.playerOpen(owner) or Config.BfAimMode == "NPCs" or BF.table("BfExclude")[owner.Name] then
				return false
			end
		elseif Config.BfAimMode == "Players" then
			return false
		end
		return life and part and me and life.Health > 0 and (part.Position - me.Position).Magnitude <= (tonumber(Config.BfAimDistance) or 900) * 1.25
	end
	supervise("targets", 0.08, function()
		local wanted = on("BfAim") or on("BfCamLockOn") or Config.BfSoruAim or Config.BfGunAim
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
				-- skill camera lock (bf-19): this weapon's key is on the list -> the camera follows
				-- the target for the set time
				if Config.BfSkillCam then
					local kind = weaponType()
					if kind and BF.table("BfSkillCamKeys")[kind .. "|" .. name] then
						Aim.camUntil = os.clock() + (tonumber(Config.BfSkillCamTime) or 1.5)
					end
				end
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
			-- (bf-15) Gun shots have a switch of their own, apart from skill aim.
			if key == "M1" and kind == "Gun" then
				return Config.BfGunAim == true and not BF.yield("BfAim")
			end
			if not on("BfAim") then
				return false
			end
			return not BF.table("BfBlacklist")[kind .. "|" .. key]
		end
		local hooked, stillOurs
		local HALF_TURN = CFrame.Angles(0, math.pi, 0)
		local function answer(field)
			local forced = Aim.forceUntil and os.clock() < Aim.forceUntil
			if not (B.alive and Aim.target and (forced or Aim.casting())) then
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
			local want = on("BfAim") or Config.BfSoruAim == true or Config.BfGunAim == true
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
			-- (seen live 13 Dec: casting Gun X moved XGunCooldown to the server time at which it
			-- is ready again; GunXCooldown stayed 0 throughout and says nothing)
			local NAMES = { Fruit = "BloxFruit", Melee = "Melee", Sword = "Sword", Gun = "Gun" }
			local value = body and body:GetAttribute(keyName .. (NAMES[kind] or kind) .. "Cooldown")
			return type(value) ~= "number" or value <= workspace:GetServerTimeNow()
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
		-- bf-15. USER: "Pressing R is an attempt to use Soru, not confirmation that Soru actually
		-- occurred. Fruit X must not activate when: Soru is on cooldown; the intended destination
		-- is out of reach; Soru fails or is otherwise rejected; the character does not actually
		-- perform Soru; R is pressed repeatedly without a successful Soru ... Only trigger Fruit X
		-- once per confirmed successful activation. Do not rely on arbitrary delays or the R
		-- keypress alone." The key is no longer looked at for this. When a flash step really
		-- happens the SERVER stamps your character with `LastSoru` (the time it took place; seen
		-- live on you and on other players). The chain runs once for each new stamp and for
		-- nothing else: a press on cooldown, out of reach, while stunned or busy leaves the stamp
		-- as it was, so nothing is cast.
		local running = false
		local watched, stampConnection, lastStamp
		local function onStamp(body)
			local stamp = body:GetAttribute("LastSoru")
			if stamp == nil or stamp == lastStamp then
				return
			end
			local first = lastStamp == nil and (BF.state.soruSeen or 0) == 0 and os.time() - stamp > 3
			lastStamp = stamp
			-- (the stamp already on the character when the script starts is not a new flash step)
			if first then
				return
			end
			BF.state.soruSeen = (BF.state.soruSeen or 0) + 1
			if not Config.BfSoruChainOn or running or BF.cokeLoaded() then
				return
			end
			-- bf-23. USER 14 Dec 07:39: "it shouldn't use fruit x unless i'm actually aimbotting someone."
			-- A flash step with no aimbot target (aim off, or nobody picked) is just travel: no cast.
			if Config.BfSoruNeedTarget ~= false and not (Config.BfAim and Aim.target) then
				BF.state.soruNoTarget = (BF.state.soruNoTarget or 0) + 1
				return
			end
			running = true
			task.spawn(function()
				local wait = math.max(tonumber(Config.BfSoruDelay) or 0, 0)
				if wait > 0 then
					task.wait(wait)
				end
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
				running = false
			end)
		end
		supervise("soru watch", 0.5, function()
			local body = character()
			if body and body ~= watched then
				if stampConnection then
					stampConnection:Disconnect()
				end
				watched = body
				lastStamp = body:GetAttribute("LastSoru")
				BF.state.soruSeen = BF.state.soruSeen or 0
				if lastStamp == nil then
					lastStamp = false
				end
				stampConnection = body:GetAttributeChangedSignal("LastSoru"):Connect(function()
					onStamp(body)
				end)
				table.insert(B.connections, stampConnection)
			end
		end)
		table.insert(B.connections, userInputService.InputBegan:Connect(function(input)
			if userInputService:GetFocusedTextBox() or input.KeyCode ~= Enum.KeyCode.R then
				return
			end
			BF.state.soruPresses = (BF.state.soruPresses or 0) + 1
			if Config.BfSoruAimNormal and Config.BfSoruAim and Aim.target then
				Aim.forceUntil = os.clock() + 0.3
			end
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
			if (on("BfCamLockOn") or (Config.BfSkillCam and Aim.camUntil and os.clock() < Aim.camUntil and not BF.cokeLoaded())) and part and me then
				local eye = camera.CFrame.Position
				camera.CFrame = CFrame.lookAt(eye, part.Position)
			end
			if line then
				local show = part and me and Config.BfIndicator == "Line" and (on("BfAim") or on("BfCamLockOn") or Config.BfGunAim)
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
						BF.state.lastDealt = os.clock()
						-- (only when it was the one thing in reach is the distance a clean reading)
						if #hits == 0 then
							BF.state.fastFurthestHit = math.max(BF.state.fastFurthestHit or 0, gap)
						end
					end
				end)
			end
		end)
	end

	-- ── Race abilities and defence (bf-18) ──────────────────────────────────────────────
	-- USER 13 Dec 20:12: "Auto V4, Smart V4, Smart Observation, and automatic Gun X are
	-- particularly important to me ... uses Soul Guitar X when I am being attacked or comboed."
	-- What the game's own code says (read 13 Dec):
	--   V3: the RaceAbility script sends CommE("ActivateAbility") on T.
	--   V4: the Awakening tool calls its own RemoteFunction:InvokeServer(true), and only when
	--       Stun is 0, Busy is off, RaceEnergy >= 1, RaceTransformed is off and no fruit
	--       transformation is on (Util.IsTransformed). The same checks are made here first.
	--   Skills held through a hit: MovesetClientRunner stops a held skill when Stun rises or
	--       health drops unless the character's UnbreakableAll attribute is set.
	--   A skill key is refused by the game while Stun > 0 or Busy.
	-- CokeBoys' lines for these are one sentence each and its code is closed, so the timing
	-- rules below are this script's own; each is written next to its switch in the menu.
	do
		local function inCombat(body)
			local value = body:GetAttribute("InCombat")
			return value ~= nil and value ~= false
		end
		---Nearest player who can be fought (PvP on, outside a safe zone), and how far.
		local function nearestEnemy()
			local me = root()
			local best, bestGap
			if me then
				for _, player in ipairs(playersService:GetPlayers()) do
					local part = player ~= localPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					local life = part and player.Character:FindFirstChildOfClass("Humanoid")
					if part and life and life.Health > 0 and Aim.playerOpen(player) then
						local gap = (part.Position - me.Position).Magnitude
						if not bestGap or gap < bestGap then
							best, bestGap = player, gap
						end
					end
				end
			end
			return best, bestGap
		end
		BF.nearestEnemy = nearestEnemy
		local lastHurt, lastHealth, hurtBy = 0, nil, 0
		local function hurtRecently(seconds)
			return os.clock() - lastHurt < seconds
		end
		-- health watch: when it dropped, and by how much over the last moments
		supervise("hurt", 0.05, function()
			local life = humanoid()
			if not life then
				lastHealth = nil
				return
			end
			if lastHealth and life.Health < lastHealth - 1 then
				hurtBy = (hurtRecently(1.5) and hurtBy or 0) + (lastHealth - life.Health)
				lastHurt = os.clock()
			end
			lastHealth = life.Health
		end)

		-- V3. Plain: whenever it can. Smart: by what the race's ability is for.
		local V3_USE = { Human = "attack", Mink = "fight", Fishman = "hurt", Skypiea = "fight", Ghoul = "attack", Cyborg = "hurt", Draco = "attack" }
		local lastV3 = 0
		supervise("race", 0.25, function()
			-- (bf-20. USER: "since smart v3 is on it should just use smart v3 anyways? auto v3
			-- doesn't need to be on too?" Either switch runs it; Smart decides the timing.)
			if not (on("BfAutoV3") or (Config.BfSmartV3 and not BF.cokeLoaded())) then
				return
			end
			local body, life = character(), humanoid()
			if not (body and life and life.Health > 0) or os.clock() - lastV3 < 4 then
				return
			end
			if Config.BfSmartV3 then
				local data = localPlayer:FindFirstChild("Data")
				local use = V3_USE[data and data:FindFirstChild("Race") and data.Race.Value or ""] or "fight"
				local _, gap = nearestEnemy()
				local okNow = false
				if use == "hurt" then
					okNow = hurtRecently(1.5)
				elseif use == "attack" then
					okNow = inCombat(body) and gap ~= nil and gap < 120
				else
					okNow = inCombat(body)
				end
				if not okNow then
					return
				end
			end
			local remote = replicatedStorage:FindFirstChild("Remotes") and replicatedStorage.Remotes:FindFirstChild("CommE")
			if remote then
				lastV3 = os.clock()
				remote:FireServer("ActivateAbility")
				BF.state.v3Calls = (BF.state.v3Calls or 0) + 1
			end
		end)

		-- V4.
		local isTransformed
		local lastV4 = 0
		local function v4Free(body)
			local stun, busy = body:FindFirstChild("Stun"), body:FindFirstChild("Busy")
			local energy, transformed = body:FindFirstChild("RaceEnergy"), body:FindFirstChild("RaceTransformed")
			if not (energy and transformed) or energy.Value < 1 or transformed.Value then
				return false, "meter"
			end
			if (stun and stun.Value > 0) or (busy and busy.Value) then
				return false, "busy"
			end
			if isTransformed == nil then
				local ok, fn = pcall(gameRequire, replicatedStorage.Util.IsTransformed)
				isTransformed = ok and type(fn) == "function" and fn or false
			end
			if isTransformed then
				local ok, yes = pcall(isTransformed, body, false, false)
				if ok and yes then
					return false, "form"
				end
			end
			return true
		end
		function BF.v4Now()
			local body = character()
			local tool = (body and body:FindFirstChild("Awakening")) or (localPlayer:FindFirstChild("Backpack") and localPlayer.Backpack:FindFirstChild("Awakening"))
			local call = tool and tool:FindFirstChild("RemoteFunction")
			if not (body and call) then
				return false, "no V4"
			end
			local free, why = v4Free(body)
			if not free then
				return false, why
			end
			lastV4 = os.clock()
			BF.state.v4Calls = (BF.state.v4Calls or 0) + 1
			task.spawn(function()
				local ok, result = pcall(call.InvokeServer, call, true)
				BF.state.v4Last = tostring(ok) .. " " .. tostring(result)
				log("V4 asked for" .. (Config.BfSmartV4 and " (smart)" or "") .. ": " .. tostring(result))
			end)
			return true
		end
		supervise("v4", 0.2, function()
			if not (on("BfAutoV4") or on("BfSmartV4")) or os.clock() - lastV4 < 3 then
				return
			end
			local body, life = character(), humanoid()
			if not (body and life and life.Health > 0) then
				return
			end
			if Config.BfSmartV4 then
				-- a fight that is really on: marked in combat, somebody fightable close, and
				-- either blows are being traded or health is already below three quarters
				local _, gap = nearestEnemy()
				if not (inCombat(body) and gap and gap < (tonumber(Config.BfSmartV4Range) or 200)) then
					return
				end
				if not (hurtRecently(3) or life.Health < life.MaxHealth * 0.75 or (BF.state.lastDealt and os.clock() - BF.state.lastDealt < 3)) then
					return
				end
			end
			BF.v4Now()
		end)

		-- Smart observation (bf-22). USER 13 Dec 20:48: "Ken tricking means using Observation
		-- Haki to successfully dodge an incoming attack ... Smart Observation should be
		-- predictive, not reactive ... Buddy Sword Z: Ken-trickable. Keep Observation enabled
		-- ... Buddy Sword X: Not ken-trickable. Disable Observation before the attack connects
		-- so it does not break my Observation and consume all my remaining dodges ... Regular
		-- M1 attacks: Ken-trickable ... Reenable Observation as soon as the threat has passed.
		-- Do not unnecessarily toggle Observation after successfully dodging ... Do not classify
		-- every attack that causes damage as an Observation-breaking attack."
		--
		-- How an incoming move is known before it lands (all seen live 13 Dec):
		--  * every character carries `<Key><BloxFruit|Melee|Sword|Gun>Cooldown` attributes, other
		--    players' included, at any distance; one jumps to a future server time when its
		--    owner casts that skill (on my own casts: 0.12 s after the key for Buddy Sword Z,
		--    0.31 s for Buddy Sword X). The owner's tool of that kind names the weapon.
		--  * the cast's animation starts earlier still. Animation ids are not known up front;
		--    each is tied to a move here once it has been seen twice right before that move's
		--    cooldown jump and before no other move. From then on the animation alone is enough.
		-- What is NOT known up front: which moves break observation. The game decides that on
		-- the server and ships no list. So there is a table (BloxFruits/ken_moves.json):
		--    "you"  = told by the user,   "wiki" = from the Blox Fruits wiki / guides, untested,
		--    "seen" = learnt in a fight: the server's DisableKen arrived right after that move
		--             (breaks), or a dodge was spent on it with no break (dodgeable).
		-- Only moves marked as breaking switch observation off. Unknown moves leave it on.
		-- Basic attacks have no cooldown attribute and are never acted on (they are dodgeable).
		-- Limits: a move whose cooldown jumps only when it lands (or whose hit is instant) and
		-- whose animation is not learnt yet cannot be beaten; the switch-off also needs one
		-- trip to the server (your ping) to count.
		local Ken = { moves = {}, anims = {}, animMove = {}, pending = {}, offUntil = 0, weOff = false, recent = {} }
		BF.ken = Ken
		local KEN_FILE = "BloxFruits/ken_moves.json"
		local SEED = {
			["Buddy Sword|Z"] = { "dodge", "you" }, ["Buddy Sword|X"] = { "break", "you" },
			["Godhuman|Z"] = { "break", "wiki" }, ["Godhuman|X"] = { "break", "wiki" }, ["Godhuman|C"] = { "break", "wiki" },
			["Sharkman Karate|X"] = { "break", "wiki" }, ["Sharkman Karate|C"] = { "break", "wiki" },
			["Electric Claw|C"] = { "break", "wiki" }, ["Cursed Dual Katana|Z"] = { "break", "wiki" },
			["Venom-Venom|X"] = { "break", "wiki" }, ["Dough-Dough|V"] = { "break", "wiki" }, ["Leopard-Leopard|C"] = { "break", "wiki" }, ["Control-Control|Z"] = { "break", "wiki" },
			["Spikey Trident|Z"] = { "dodge", "wiki" }, ["Spikey Trident|X"] = { "dodge", "wiki" },
		}
		pcall(function()
			if isfile(KEN_FILE) then
				local data = httpService:JSONDecode(readfile(KEN_FILE))
				Ken.moves, Ken.anims = type(data.moves) == "table" and data.moves or {}, type(data.anims) == "table" and data.anims or {}
			end
		end)
		for id, seed in pairs(SEED) do
			if not Ken.moves[id] or (Ken.moves[id].src == "wiki" and seed[2] == "you") then
				Ken.moves[id] = { v = seed[1], src = seed[2] }
			end
		end
		local dirty = false
		local function rebuildAnimMoves()
			table.clear(Ken.animMove)
			for anim, byMove in pairs(Ken.anims) do
				local only, count, kinds = nil, 0, 0
				for move, seen in pairs(byMove) do
					kinds += 1
					only, count = move, seen
				end
				if kinds == 1 and count >= 2 then
					Ken.animMove[anim] = only
				end
			end
		end
		rebuildAnimMoves()
		function Ken.set(id, verdict, source)
			Ken.moves[id] = verdict and { v = verdict, src = source or "you" } or nil
			dirty = true
		end
		local function verdictOf(id)
			local move = Ken.moves[id]
			return move and move.v or "unknown"
		end
		local function setKen(state)
			local body = character()
			if not body or (state and body:FindFirstChild("KenDisabled")) then
				return false
			end
			local global = gameRequire(replicatedStorage:FindFirstChild("Global"))
			local manager = global and global.OM
			local remote = replicatedStorage:FindFirstChild("Remotes") and replicatedStorage.Remotes:FindFirstChild("CommE")
			if not (manager and remote) or manager.active == state then
				return false
			end
			manager.radius = 0
			pcall(function()
				manager:setActive(state)
			end)
			remote:FireServer("Ken", state)
			return true
		end
		BF.setKen = setKen
		local function smartKen()
			return Config.BfSmartKen == true and not BF.cokeLoaded()
		end
		local function gapTo(player)
			local me = root()
			local part = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			return me and part and (part.Position - me.Position).Magnitude or math.huge
		end
		---A breaking move is on its way: observation off until it has passed.
		local function threat(player, id, how)
			if not (smartKen() and Aim.playerOpen(player)) or gapTo(player) > (tonumber(Config.BfKenRange) or 300) then
				return
			end
			local window = tonumber(Config.BfKenWindow) or 1.2
			Ken.offUntil = math.max(Ken.offUntil, os.clock() + window)
			BF.state.kenHoldUntil = Ken.offUntil + 0.05
			if localPlayer:GetAttribute("KenActive") == true and setKen(false) then
				Ken.weOff = true
				BF.state.kenSaves = (BF.state.kenSaves or 0) + 1
				log(("Observation off for %s's %s (%s, %d studs)"):format(player.Name, id:gsub("|", " "), how, math.floor(gapTo(player))))
			end
		end
		local TOOLTIP = { BloxFruit = "Blox Fruit", Melee = "Melee", Sword = "Sword", Gun = "Gun" }
		local function weaponOf(player, kind)
			for _, holder in ipairs({ player.Character, player:FindFirstChild("Backpack") }) do
				for _, tool in ipairs(holder and holder:GetChildren() or {}) do
					if tool:IsA("Tool") and tool.ToolTip == TOOLTIP[kind] then
						return tool.Name
					end
				end
			end
		end
		local function onCast(player, key, kind)
			local weapon = weaponOf(player, kind)
			if not weapon then
				return
			end
			local id = weapon .. "|" .. key
			local now = os.clock()
			BF.state.kenCastsSeen = (BF.state.kenCastsSeen or 0) + 1
			-- tie the animations that started just before to this move
			for anim, at in pairs(Ken.recent[player] or {}) do
				if now - at < 0.7 then
					Ken.anims[anim] = Ken.anims[anim] or {}
					Ken.anims[anim][id] = (Ken.anims[anim][id] or 0) + 1
					dirty = true
				end
			end
			if gapTo(player) <= (tonumber(Config.BfKenRange) or 300) then
				table.insert(Ken.pending, { id = id, at = now, player = player })
				Ken.last = id .. " (" .. verdictOf(id) .. ")"
			end
			if verdictOf(id) == "break" then
				threat(player, id, "cast")
			end
		end
		local function watch(player)
			if player == localPlayer then
				return
			end
			local function body(model)
				Ken.recent[player] = {}
				table.insert(B.connections, model.AttributeChanged:Connect(function(name)
					local key, kind = name:match("^([ZXCVF])(%a+)Cooldown$")
					if key and TOOLTIP[kind] then
						local value = model:GetAttribute(name)
						if type(value) == "number" and value > workspace:GetServerTimeNow() + 0.2 then
							onCast(player, key, kind)
						end
					end
				end))
				task.spawn(function()
					local life = model:WaitForChild("Humanoid", 10)
					local animator = life and life:WaitForChild("Animator", 10)
					if animator and B.alive then
						table.insert(B.connections, animator.AnimationPlayed:Connect(function(track)
							local anim = track.Animation and track.Animation.AnimationId
							if not anim then
								return
							end
							local recent = Ken.recent[player]
							if recent then
								recent[anim] = os.clock()
							end
							local id = Ken.animMove[anim]
							if id and verdictOf(id) == "break" then
								threat(player, id, "animation")
							end
						end))
					end
				end)
			end
			if player.Character then
				body(player.Character)
			end
			table.insert(B.connections, player.CharacterAdded:Connect(body))
		end
		for _, player in ipairs(playersService:GetPlayers()) do
			watch(player)
		end
		table.insert(B.connections, playersService.PlayerAdded:Connect(watch))
		table.insert(B.connections, playersService.PlayerRemoving:Connect(function(player)
			Ken.recent[player] = nil
		end))
		-- learning from what the server does next
		local function lastPending(within)
			for index = #Ken.pending, 1, -1 do
				local cast = Ken.pending[index]
				if os.clock() - cast.at <= within then
					return cast
				end
			end
		end
		local lastBreak = 0
		local breakRemote = replicatedStorage:FindFirstChild("Remotes") and replicatedStorage.Remotes:FindFirstChild("DisableKen")
		if breakRemote then
			table.insert(B.connections, breakRemote.OnClientEvent:Connect(function()
				lastBreak = os.clock()
				BF.state.kenBreaks = (BF.state.kenBreaks or 0) + 1
				local cast = lastPending(2)
				if cast then
					local known = Ken.moves[cast.id]
					if not known or known.src ~= "you" then
						Ken.set(cast.id, "break", "seen")
					end
					log(("Observation was broken right after %s's %s"):format(cast.player.Name, cast.id:gsub("|", " ")))
				else
					log("Observation was broken; no skill cast was seen before it (a basic attack chain, an NPC, or a move with no advance sign)")
				end
			end))
		end
		local lastLeft = localPlayer:GetAttribute("KenDodgesLeft")
		table.insert(B.connections, localPlayer:GetAttributeChangedSignal("KenDodgesLeft"):Connect(function()
			local left = localPlayer:GetAttribute("KenDodgesLeft")
			local dropped = lastLeft and left and left < lastLeft
			lastLeft = left
			if dropped then
				BF.state.kenDodges = (BF.state.kenDodges or 0) + 1
				local cast = lastPending(1.5)
				task.delay(0.4, function()
					if cast and os.clock() - lastBreak > 1 and not Ken.moves[cast.id] then
						Ken.set(cast.id, "dodge", "seen")
					end
				end)
			end
		end))
		supervise("smartken", 0.03, function()
			local now = os.clock()
			if Ken.weOff and now >= Ken.offUntil then
				Ken.weOff = false
				BF.state.kenHoldUntil = 0
				if smartKen() or on("BfAutoKen") then
					setKen(true)
				end
			end
			while Ken.pending[1] and now - Ken.pending[1].at > 3 do
				table.remove(Ken.pending, 1)
			end
		end)
		task.spawn(function()
			while B.alive do
				task.wait(5)
				if dirty then
					dirty = false
					rebuildAnimMoves()
					pcall(writefile, KEN_FILE, httpService:JSONEncode({ moves = Ken.moves, anims = Ken.anims }))
				end
			end
		end)

		-- Unbreakable skills and anti stun.
		local setUnbreakable = false
		supervise("defence", 0.1, function()
			local body = character()
			if not body then
				return
			end
			if on("BfUnbreakable") then
				if body:GetAttribute("UnbreakableAll") ~= true then
					body:SetAttribute("UnbreakableAll", true)
				end
				setUnbreakable = true
			elseif setUnbreakable then
				setUnbreakable = false
				body:SetAttribute("UnbreakableAll", false)
			end
		end)
		local stunWatched, stunConnection
		supervise("antistun", 0.25, function()
			local body = character()
			local stun = body and body:FindFirstChild("Stun")
			if stun ~= stunWatched then
				if stunConnection then
					stunConnection:Disconnect()
				end
				stunWatched = stun
				stunConnection = stun and stun:GetPropertyChangedSignal("Value"):Connect(function()
					if stun.Value > 0 then
						BF.state.stuns = (BF.state.stuns or 0) + 1
						BF.state.lastStun = os.clock()
						if on("BfAntiStun") then
							stun.Value = 0
							BF.state.stunsCleared = (BF.state.stunsCleared or 0) + 1
						end
					end
				end)
				if stunConnection then
					table.insert(B.connections, stunConnection)
				end
			end
		end)

		-- Combo escape. "Being comboed" = the game has you stunned by somebody else (Stun up
		-- while you are not in a move of your own), or health has fallen fast (three hits'
		-- worth inside 1.5 s) with a fightable player close. The escape is the first of your
		-- chosen skills that is on you and off cooldown. The stun is lifted on your side for
		-- the key press, because the game refuses skill keys while Stun is up.
		local ESCAPES = {
			{ key = "BfEscapeGuitar", kind = "Gun", skill = "X", name = "Skull Guitar", label = "Skull Guitar X" },
			{ key = "BfEscapePortal", kind = "Fruit", skill = "X", name = "Portal-Portal", label = "Portal X" },
		}
		local lastEscape = 0
		function BF.escapeNow(why)
			local body, life = character(), humanoid()
			if not (body and life and life.Health > 0) then
				return false, "down"
			end
			for _, escape in ipairs(ESCAPES) do
				if Config[escape.key] then
					local tool, held = BF.findTool(escape.kind)
					if tool and tool.Name == escape.name and BF.ready(escape.kind, escape.skill) then
						lastEscape = os.clock()
						BF.state.escapes = (BF.state.escapes or 0) + 1
						local stun, busy = body:FindFirstChild("Stun"), body:FindFirstChild("Busy")
						local was = held and tool or body:FindFirstChildOfClass("Tool")
						if stun and stun.Value > 0 then
							stun.Value = 0
						end
						if not held then
							life:EquipTool(tool)
							task.wait(0.06)
						end
						if stun and stun.Value > 0 then
							stun.Value = 0
						end
						Aim.forceUntil = os.clock() + 0.3
						BF.press(escape.skill, 0.06)
						log(("Escape: %s (%s)%s"):format(escape.label, tostring(why), busy and busy.Value and ", busy at the time" or ""))
						-- back to what was in hand
						if Config.BfEscapeReturn and was and was ~= tool and was.Parent then
							task.delay(1.2, function()
								local now = humanoid()
								if now and was.Parent == localPlayer:FindFirstChild("Backpack") then
									now:EquipTool(was)
								end
							end)
						end
						return true, escape.label
					end
				end
			end
			return false, "nothing ready"
		end
		supervise("escape", 0.05, function()
			if not on("BfAntiCombo") or os.clock() - lastEscape < 1 then
				return
			end
			local body = character()
			local stun, busy = body and body:FindFirstChild("Stun"), body and body:FindFirstChild("Busy")
			if not stun then
				return
			end
			local _, gap = nearestEnemy()
			local near = gap and gap < 250
			local stunned = (stun.Value > 0 or (BF.state.lastStun and os.clock() - BF.state.lastStun < 0.4)) and hurtRecently(1.5)
			local life = humanoid()
			local burst = life and hurtRecently(0.5) and hurtBy >= life.MaxHealth * (tonumber(Config.BfEscapeBurst) or 12) / 100
			if near and (stunned or burst) then
				BF.escapeNow(stunned and "stunned" or "fast damage")
			end
		end)

		-- Safe mode (CokeBoys: "Automatically escape when health falls below your threshold").
		-- Here: the same escape skills, once, when health goes under the line in a fight.
		local safeArmed = true
		supervise("safe", 0.1, function()
			local life = humanoid()
			if not (life and on("BfSafeMode")) then
				return
			end
			local line = tonumber(Config.BfSafeHealth) or 5000
			if life.Health > line * 1.3 then
				safeArmed = true
			elseif life.Health > 0 and life.Health < line and safeArmed and hurtRecently(3) then
				safeArmed = false
				local ok, what = BF.escapeNow("health under " .. line)
				log("Safe mode: health " .. math.floor(life.Health) .. (ok and "" or (", but " .. tostring(what))))
			end
		end)
		task.spawn(function()
			while B.alive do
				task.wait(0.5)
			end
			local body = character()
			if body and setUnbreakable then
				body:SetAttribute("UnbreakableAll", false)
			end
		end)
	end

	-- ── Macro (bf-19) ───────────────────────────────────────────────────────────────────
	-- CokeBoys' Smart Macro in this menu's terms: five slots of up to ten steps. A step is a
	-- weapon and a skill key (or Soru, or basic attacks), how long the key is held, and the
	-- wait after it. A step whose skill is still cooling down is skipped, or its backup
	-- skill is used when one is set and ready. The key (F6, as in CokeBoys) starts the
	-- chosen slot and stops it again. Skills go out as real key presses, so skill aim steers
	-- them like any other cast.
	do
		local Macro = { running = false, step = 0 }
		BF.macro = Macro
		local function blank()
			local slot = { name = "Slot", steps = {} }
			for index = 1, 10 do
				slot.steps[index] = { w = "Off", k = "Z", hold = 0, delay = 0.2, bw = "Off", bk = "X" }
			end
			return slot
		end
		function Macro.slots()
			local all = BF.table("BfMacros")
			for index = 1, 5 do
				local slot = all[tostring(index)]
				if type(slot) ~= "table" or type(slot.steps) ~= "table" then
					slot = blank()
					slot.name = "Slot " .. index
					all[tostring(index)] = slot
				end
				for step = 1, 10 do
					slot.steps[step] = slot.steps[step] or blank().steps[1]
				end
			end
			return all
		end
		function Macro.save(all)
			BF.setTable("BfMacros", all)
		end
		local function doStep(w, k, hold)
			if w == "Soru" then
				if Aim.target then
					Aim.forceUntil = os.clock() + 0.3
				end
				BF.press("R")
				return true
			elseif w == "M1" then
				for _ = 1, math.max(1, math.floor(tonumber(k) or 1)) do
					local at = userInputService:GetMouseLocation()
					local input = game:GetService("VirtualInputManager")
					input:SendMouseButtonEvent(at.X, at.Y, 0, true, game, 0)
					task.wait(0.05)
					input:SendMouseButtonEvent(at.X, at.Y, 0, false, game, 0)
					task.wait(0.12)
				end
				return true
			elseif w == "V4" then
				return (BF.v4Now())
			elseif w == "V3" then
				BF.press("T")
				return true
			end
			if not BF.ready(w, k) then
				return false
			end
			-- wait out a move that is still going, up to a second
			local body = character()
			local busy = body and body:FindFirstChild("Busy")
			local started = os.clock()
			while busy and busy.Value and os.clock() - started < 1 and Macro.running do
				task.wait(0.03)
			end
			return BF.cast(w, k, hold)
		end
		function Macro.run()
			if Macro.running then
				Macro.running = false
				return
			end
			local slot = Macro.slots()[tostring(math.clamp(math.floor(tonumber(Config.BfMacroSlot) or 1), 1, 5))]
			Macro.running, Macro.step = true, 0
			BF.state.macroRuns = (BF.state.macroRuns or 0) + 1
			local done, skipped = 0, 0
			for index, step in ipairs(slot.steps) do
				if not (Macro.running and B.alive) then
					break
				end
				local life = humanoid()
				if not (life and life.Health > 0) then
					break
				end
				if Config.BfMacroStopDead and Config.BfMacroNeedTarget and not Aim.target then
					break
				end
				if step.w ~= "Off" then
					Macro.step = index
					local ok = doStep(step.w, step.k, tonumber(step.hold) or 0)
					if not ok and step.bw and step.bw ~= "Off" then
						ok = doStep(step.bw, step.bk, tonumber(step.hold) or 0)
					end
					if ok then
						done += 1
						task.wait(math.max(tonumber(step.delay) or 0, 0.03))
					else
						skipped += 1
					end
				end
			end
			Macro.running, Macro.step = false, 0
			log(("Macro %s: %d steps cast, %d skipped (cooling down)"):format(tostring(slot.name), done, skipped))
		end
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
		-- bf-15. USER: "fully replicate CokeBoys' ESP system ... Match the placement, sizing,
		-- colors, spacing, readability, and behavior of its ESP elements." Its label was read
		-- off the screen with it loaded: a 168 x 26 board 4 studs over the root part, Gotham Bold;
		-- a 16 px header "Name LV.2444 B:2.3M" (name in the team's colour: pirates 230,55,55,
		-- marines 65,145,255; level 175,205,225; bounty 255,255,0); under it at y 18 a 120 x 6
		-- bar (back 25,25,25, fill 0,255,80) with "12330 / 12330 HP" inside in 7 px; and, with
		-- the extra panel on, two lines from y 26: "Race  |  Ken 3/8" (Ken Off 220,95,95, Ken on
		-- 90,230,170 with dodges left / most) and "10015m  |  In Combat" (255,95,95), "PvP On"
		-- (235,140,85) or "PvP Off" (120,120,135). Distances are studs. Ours is the same board,
		-- every piece with its own switch, plus a "Safe zone" state it does not show.
		-- The header and the two lines change rarely and are rewritten four times a second;
		-- only the bar is touched every pass.
		local GOTHAM = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
		local function build(player)
			local board = Instance.new("BillboardGui")
			board.AlwaysOnTop, board.LightInfluence, board.Size, board.MaxDistance = true, 0, UDim2.fromOffset(168, 26), 100000
			local head = Instance.new("TextLabel")
			head.BackgroundTransparency, head.Size, head.TextStrokeTransparency, head.RichText = 1, UDim2.new(1, 0, 0, 16), 0.22, true
			head.FontFace, head.TextColor3 = GOTHAM, Color3.new(1, 1, 1)
			head.Parent = board
			local back = Instance.new("Frame")
			back.BackgroundColor3, back.BorderSizePixel = Color3.fromRGB(25, 25, 25), 0
			back.Parent = board
			local fill = Instance.new("Frame")
			fill.BorderSizePixel, fill.Size, fill.BackgroundColor3 = 0, UDim2.fromScale(1, 1), Color3.fromRGB(0, 255, 80)
			fill.Parent = back
			local health = Instance.new("TextLabel")
			health.BackgroundTransparency, health.Size, health.TextStrokeTransparency, health.ZIndex = 1, UDim2.fromScale(1, 1), 0.18, 2
			health.FontFace, health.TextColor3 = GOTHAM, Color3.new(1, 1, 1)
			health.Parent = back
			local info = Instance.new("TextLabel")
			info.BackgroundTransparency, info.TextStrokeTransparency, info.TextYAlignment, info.RichText = 1, 0.32, Enum.TextYAlignment.Top, true
			info.FontFace, info.TextColor3 = GOTHAM, Color3.new(1, 1, 1)
			info.Parent = board
			board.Parent = holder
			return { board = board, head = head, back = back, fill = fill, health = health, info = info, textAt = 0 }
		end
		local function font(text, r, g, b)
			return ('<font color="rgb(%d,%d,%d)">%s</font>'):format(r, g, b, text)
		end
		local SEPARATOR = font("  |  ", 115, 115, 130)
		supervise("esp", 0.1, function()
			local show = on("BfEsp")
			local me = root()
			local seen = {}
			local now = os.clock()
			if show and me then
				local size = tonumber(Config.BfEspTextSize) or 12
				local barWidth = tonumber(Config.BfEspBarWidth) or 120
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
						if tag.board.Adornee ~= part then
							tag.board.Adornee = part
							tag.textAt = 0
						end
						-- the bar: every pass
						local share = math.clamp(life.Health / math.max(life.MaxHealth, 1), 0, 1)
						if Config.BfEspHealthBar then
							tag.fill.Size = UDim2.fromScale(share, 1)
							if Config.BfEspHealthText then
								tag.health.Text = ("%d / %d HP"):format(life.Health, life.MaxHealth)
							end
						end
						-- everything else: four times a second
						if now - tag.textAt >= 0.25 then
							tag.textAt = now
							tag.board.StudsOffset = Vector3.new(0, tonumber(Config.BfEspOffset) or 4, 0)
							local data = player:FindFirstChild("Data")
							local stats = player:FindFirstChild("leaderstats")
							local bounty = stats and stats:FindFirstChild("Bounty/Honor") and stats["Bounty/Honor"].Value or 0
							local words = {}
							if Config.BfEspName then
								local marine = player.Team and player.Team.Name == "Marines"
								if Config.BfEspBountyColors then
									table.insert(words, marine and font(player.DisplayName, 65, 145, 255) or font(player.DisplayName, 230, 55, 55))
								else
									table.insert(words, player.DisplayName)
								end
							end
							if Config.BfEspLevel and data and data:FindFirstChild("Level") then
								table.insert(words, font("LV." .. data.Level.Value, 175, 205, 225))
							end
							if Config.BfEspBounty then
								table.insert(words, font("B:" .. short(bounty), 255, 255, 0))
							end
							tag.head.Text, tag.head.TextSize, tag.head.Size = table.concat(words, " "), size, UDim2.new(1, 0, 0, size + 4)
							tag.head.Visible = #words > 0
							local y = #words > 0 and size + 6 or 0
							tag.back.Visible = Config.BfEspHealthBar == true
							if Config.BfEspHealthBar then
								local tall = Config.BfEspHealthText and math.max(6, math.floor(size / 2)) or 4
								tag.back.Position, tag.back.Size = UDim2.new(0.5, -barWidth / 2, 0, y), UDim2.fromOffset(barWidth, tall)
								tag.health.Visible, tag.health.TextSize = Config.BfEspHealthText == true, math.max(6, size - 5)
								y += tall + 2
							end
							local lines = {}
							local first = {}
							-- (CokeBoys' "Extended Info Panel": off in the user's setup, so off here to start)
							local extra = Config.BfEspInfo == true
							if extra and Config.BfEspRace and data and data:FindFirstChild("Race") then
								table.insert(first, font(tostring(data.Race.Value), 190, 195, 210))
							end
							if extra and Config.BfEspKen then
								if player:GetAttribute("KenActive") == true then
									local most = player:GetAttribute("KenMaxDodges")
									local left = player:GetAttribute("KenDodgesLeft")
									table.insert(first, font(most and ("Ken %s/%s"):format(tostring(left or most), tostring(most)) or "Ken On", 90, 230, 170))
								else
									table.insert(first, font("Ken Off", 220, 95, 95))
								end
							end
							if #first > 0 then
								table.insert(lines, table.concat(first, SEPARATOR))
							end
							local second = {}
							if extra and Config.BfEspDistance then
								table.insert(second, font(("%dm"):format(gap), 205, 205, 215))
							end
							if extra and Config.BfEspPvp then
								local combat = body:GetAttribute("InCombat")
								if player:GetAttribute("InSafeZone") == true then
									table.insert(second, font("Safe Zone", 90, 230, 170))
								elseif player:GetAttribute("PvpDisabled") == true then
									table.insert(second, font("PvP Off", 120, 120, 135))
								elseif combat ~= nil and combat ~= false then
									table.insert(second, font("In Combat", 255, 95, 95))
								else
									table.insert(second, font("PvP On", 235, 140, 85))
								end
							end
							if #second > 0 then
								table.insert(lines, table.concat(second, SEPARATOR))
							end
							tag.info.Visible = #lines > 0
							tag.info.Position, tag.info.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, #lines * (size + 2))
							tag.info.Text, tag.info.TextSize = table.concat(lines, "\n"), size
							tag.board.Size = UDim2.fromOffset(math.max(168, barWidth + 48), math.max(y + #lines * (size + 2), 10))
						end
					end
				end
			end
			for player, tag in pairs(tags) do
				if not seen[player] then
					tag.board:Destroy()
					tags[player] = nil
				end
			end
			local count = 0
			for _ in pairs(tags) do
				count += 1
			end
			BF.state.espShown = count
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
			BfKeyMacro = function()
				BF.macro.run()
			end,
			BfKeyV4 = function()
				flip("BfAutoV4", "Auto V4")
			end,
			BfKeyEscape = function()
				local ok, what = BF.escapeNow("key")
				if not ok then
					UI.toast("Escape", tostring(what), 2)
				end
			end,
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
