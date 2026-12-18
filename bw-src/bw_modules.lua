
-- ── BedWars: match features ──────────────────────────────────────────
-- USER 18 Dec 2026 12:29: "Add BedWars to the Potent hub as a full script ... Rebuild each feature as our own
-- code in bw-src, in the existing Potent hub UI, with the same grouping and the same defaults."
-- The list of features, their options and defaults is bw-src/CATVAPE_FEATURES.md. Each feature here is a
-- switch in Config; `feature()` starts it when the switch goes on and undoes everything it changed when it
-- goes off (or when the script unloads). All of them work on the game's own client objects (Knit
-- controllers and shared modules), read once and kept in `Game`.
;(function()
	local B = BeyRivals
	local BW = B.bw
	local players = game:GetService("Players")
	local replicatedStorage = game:GetService("ReplicatedStorage")
	local runService = game:GetService("RunService")
	local inputService = game:GetService("UserInputService")
	local me = players.LocalPlayer
	local log = BW.note
	local random = Random.new()

	-- ── The game's own objects ──
	local Game = { cache = {} }
	BW.game = Game
	-- Game modules are required as a game script would (identity 2), or they see the executor's globals.
	local function gameRequire(module)
		local identity = getthreadidentity and getthreadidentity() or 8
		setthreadidentity(2)
		local ok, result = pcall(require, module)
		setthreadidentity(identity)
		if not ok then
			error(tostring(result), 0)
		end
		return result
	end
	local function cached(name, find)
		local value = Game.cache[name]
		if value == nil then
			local ok, found = pcall(find)
			value = ok and found or false
			Game.cache[name] = value
			if not value then
				log("Game object not found: " .. name .. (ok and "" or (" (" .. tostring(found) .. ")")))
			end
		end
		return value or nil
	end
	function Game.knit()
		return cached("knit", function()
			return gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"].knit.src).KnitClient
		end)
	end
	function Game.controller(name)
		return cached("controller " .. name, function()
			return Game.knit().Controllers[name]
		end)
	end
	function Game.combatConstant()
		return cached("CombatConstant", function()
			return gameRequire(replicatedStorage.TS.combat["combat-constant"]).CombatConstant
		end)
	end
	function Game.knockbackUtil()
		return cached("KnockbackUtil", function()
			return gameRequire(replicatedStorage.TS.damage["knockback-util"]).KnockbackUtil
		end)
	end
	function Game.remotes()
		return cached("Client remotes", function()
			return gameRequire(replicatedStorage.TS.remotes).default.Client
		end)
	end
	function Game.store()
		return cached("ClientStore", function()
			return gameRequire(me.PlayerScripts.TS.ui.store).ClientStore
		end)
	end
	function Game.blockSelector()
		return cached("BlockSelector", function()
			return gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["block-engine"].out.client.select["block-selector"]).BlockSelector
		end)
	end

	-- ── Me and the others ──
	local function body()
		local character = me.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local life = character and character:FindFirstChildOfClass("Humanoid")
		if root and life and life.Health > 0 then
			return character, root, life
		end
	end
	BW.body = body
	local function team(player)
		return tostring(player:GetAttribute("Team"))
	end
	--- Is an enemy player within `range` studs of me?
	local function enemyNear(range)
		local _, root = body()
		if not root then
			return false
		end
		local mine = team(me)
		for _, player in ipairs(players:GetPlayers()) do
			if player ~= me and team(player) ~= mine then
				local theirs = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local life = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if theirs and life and life.Health > 0 and (theirs.Position - root.Position).Magnitude <= range then
					return true
				end
			end
		end
		return false
	end
	BW.enemyNear = enemyNear
	--- A value between the two ends of a "from / to" pair of sliders.
	local function between(lowKey, highKey)
		local low, high = tonumber(Config[lowKey]) or 0, tonumber(Config[highKey]) or 0
		if high < low then
			low, high = high, low
		end
		return low == high and low or random:NextNumber(low, high)
	end

	-- ── Features ──
	local Features = { list = {}, order = {} }
	BW.features = Features
	--- A feature: `start(undo)` runs when its switch goes on. Whatever it hands to `undo` is run when the
	--- switch goes off. A start that fails switches itself off and says why once.
	local function feature(key, name, start)
		local entry = { key = key, name = name, start = start, on = false, undo = {}, failed = nil }
		Features.list[key] = entry
		table.insert(Features.order, entry)
	end
	local function stop(entry)
		entry.on = false
		for index = #entry.undo, 1, -1 do
			local ok, problem = pcall(entry.undo[index])
			if not ok then
				log("ERROR undoing " .. entry.name .. ": " .. tostring(problem))
			end
		end
		table.clear(entry.undo)
	end
	local function begin(entry)
		entry.on = true
		entry.failed = nil
		local ok, problem = pcall(entry.start, function(fn)
			table.insert(entry.undo, fn)
		end, entry)
		if not ok then
			entry.failed = tostring(problem)
			B.errors[entry.name] = entry.failed
			log("ERROR " .. entry.name .. " could not start: " .. entry.failed)
			stop(entry)
			Config[entry.key] = false
		end
	end
	--- Swap a function in one of the game's tables and put the old one back on undo (only if ours is still there).
	local function swap(undo, object, field, make)
		local original = object[field]
		assert(type(original) == "function", field .. " is not a function here")
		local ours = make(original)
		object[field] = ours
		undo(function()
			if rawget(object, field) == ours then
				object[field] = original
			end
		end)
		return original
	end
	task.spawn(function()
		while B.alive do
			for _, entry in ipairs(Features.order) do
				local wanted = Config[entry.key] == true
				if wanted and not entry.on then
					begin(entry)
				elseif entry.on and not wanted then
					stop(entry)
				end
			end
			task.wait(0.15)
		end
		for _, entry in ipairs(Features.order) do
			if entry.on then
				stop(entry)
			end
		end
	end)

	-- ── Combat: Sprint ──
	-- The game stops your sprint on hits, item use and respawn. Its stopSprinting is followed by a start, and a
	-- slow check starts it again after a respawn.
	feature("BwSprint", "Sprint", function(undo, entry)
		local sprint = assert(Game.controller("SprintController"), "no SprintController")
		swap(undo, sprint, "stopSprinting", function(original)
			return function(...)
				local result = original(...)
				if entry.on then
					sprint:startSprinting()
				end
				return result
			end
		end)
		undo(function()
			pcall(sprint.stopSprinting, sprint)
		end)
		task.spawn(function()
			while entry.on and B.alive do
				if body() and not sprint.sprinting then
					pcall(sprint.startSprinting, sprint)
				end
				task.wait(0.25)
			end
		end)
	end)

	-- ── Combat: Velocity ──
	-- Knockback is applied on your own client by KnockbackUtil.applyKnockback(root, direction, options); the
	-- options carry a horizontal and a vertical multiplier. Both at 0 = the call is dropped.
	local lastInput = os.clock()
	table.insert(B.connections, inputService.InputBegan:Connect(function()
		lastInput = os.clock()
	end))
	feature("BwVelocity", "Velocity", function(undo, entry)
		local util = assert(Game.knockbackUtil(), "no KnockbackUtil")
		swap(undo, util, "applyKnockback", function(original)
			return function(root, direction, strength, options, ...)
				if not entry.on or random:NextNumber(0, 100) > between("BwVelocityChanceMin", "BwVelocityChanceMax") then
					return original(root, direction, strength, options, ...)
				end
				if Config.BwVelocityAfk then
					local _, _, life = body()
					if life and life.MoveDirection == Vector3.zero and os.clock() - lastInput >= (tonumber(Config.BwVelocityAfkTime) or 10) then
						return original(root, direction, strength, options, ...)
					end
				end
				if Config.BwVelocityTargeting and not enemyNear(50) then
					return original(root, direction, strength, options, ...)
				end
				local horizontal, vertical = tonumber(Config.BwVelocityHorizontal) or 0, tonumber(Config.BwVelocityVertical) or 0
				BW.state.knockbacks = (BW.state.knockbacks or 0) + 1
				if horizontal == 0 and vertical == 0 then
					return
				end
				options = options or {}
				options.horizontal = (options.horizontal or 1) * horizontal / 100
				options.vertical = (options.vertical or 1) * vertical / 100
				return original(root, direction, strength, options, ...)
			end
		end)
	end)

	-- ── Combat: Reach ──
	-- Sword: the client only sends a hit when its own ray reaches the target, and that ray's length is
	-- CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE. Breaking and placing ask BlockSelector:getMouseInfo(mode,
	-- options) for the block under the mouse; mode 0 is placing, 1 is breaking, options.range the distance.
	local legitSword
	feature("BwReach", "Reach", function(undo, entry)
		local constant = assert(Game.combatConstant(), "no CombatConstant")
		legitSword = legitSword or constant.RAYCAST_SWORD_CHARACTER_DISTANCE
		undo(function()
			constant.RAYCAST_SWORD_CHARACTER_DISTANCE = legitSword
		end)
		task.spawn(function()
			while entry.on and B.alive do
				local wanted = Config.BwReachSword and (tonumber(Config.BwReachAttack) or 18) + 2 or legitSword
				if constant.RAYCAST_SWORD_CHARACTER_DISTANCE ~= wanted then
					constant.RAYCAST_SWORD_CHARACTER_DISTANCE = wanted
				end
				task.wait(0.2)
			end
		end)
		local selector = Game.blockSelector()
		if selector then
			swap(undo, selector, "getMouseInfo", function(original)
				return function(self, mode, options)
					if entry.on then
						options = options and table.clone(options) or {}
						if mode == 0 then
							options.range = Config.BwReachPlace and (tonumber(Config.BwReachPlaceRange) or 24) or 24
						elseif mode == 1 then
							options.range = Config.BwReachBreak and (tonumber(Config.BwReachBreakRange) or 18) or 18
						end
					end
					return original(self, mode, options)
				end
			end)
		end
		-- Hit registration: the sword hit the client sends carries both positions (validate.selfPosition and
		-- validate.targetPosition) and the server measures between them. For a hit from past normal reach, my
		-- reported position is moved along the line to the target until the gap is just inside normal reach.
		local client = Game.remotes()
		if client and type(client.Get) == "function" then
			local proxies = {}
			swap(undo, client, "Get", function(original)
				return function(self, name, ...)
					local remote = original(self, name, ...)
					if name ~= "SwordHit" or not entry.on or remote == nil then
						return remote
					end
					local proxy = proxies[remote]
					if not proxy then
						proxy = setmetatable({
							SendToServer = function(_, payload, ...)
								if entry.on and Config.BwReachSword and type(payload) == "table" then
									local validate = payload.validate
									local mine = type(validate) == "table" and type(validate.selfPosition) == "table" and validate.selfPosition
									local theirs = type(validate) == "table" and type(validate.targetPosition) == "table" and validate.targetPosition
									if mine and theirs and typeof(mine.value) == "Vector3" and typeof(theirs.value) == "Vector3" then
										local gap = theirs.value - mine.value
										local distance = gap.Magnitude
										local over = distance - (legitSword - 0.001)
										BW.state.swordHits = (BW.state.swordHits or 0) + 1
										BW.state.lastHitGap = distance
										if distance > 0.001 and over > 0 then
											mine.value = mine.value + gap * (over / distance)
											BW.state.swordHitsMoved = (BW.state.swordHitsMoved or 0) + 1
										end
									end
								end
								return remote:SendToServer(payload, ...)
							end,
						}, { __index = remote })
						proxies[remote] = proxy
					end
					return proxy
				end
			end)
		end
		-- A hit from past normal reach on a target that is in the air stands out most: it only goes out on a roll.
		local sword = Game.controller("SwordController")
		if sword and type(sword.attackEntity) == "function" then
			swap(undo, sword, "attackEntity", function(original)
				return function(self, target, ...)
					local model = entry.on and Config.BwReachSword and target and type(target.getInstance) == "function" and target:getInstance() or nil
					local part = model and model.PrimaryPart
					local _, root = body()
					if part and root and (part.Position - root.Position).Magnitude > legitSword then
						local life = model:FindFirstChildWhichIsA("Humanoid")
						local airborne = (life and life.FloorMaterial == Enum.Material.Air) or math.abs(part.AssemblyLinearVelocity.Y) > 0.01
						if airborne and random:NextNumber(0, 100) > between("BwReachAirMin", "BwReachAirMax") then
							return original(self, nil, ...)
						end
					end
					return original(self, target, ...)
				end
			end)
		end
	end)
	function BW.reachLegit()
		Config.BwReachAttack, Config.BwReachBreakRange, Config.BwReachPlaceRange = 12.4, 18, 24
	end

	-- ── Blatant: NoSlow ──
	-- Slows (eating, charging a bow, some kits) are entries with moveSpeedMultiplier < 1 added to the sprint
	-- controller's movement modifier list. New ones are raised to 1 and the ones already there are removed.
	feature("BwNoSlow", "NoSlow", function(undo, entry)
		local sprint = assert(Game.controller("SprintController"), "no SprintController")
		local modifiers = assert(sprint:getMovementStatusModifier(), "no movement modifier list")
		swap(undo, modifiers, "addModifier", function(original)
			return function(self, modifier, ...)
				if entry.on and type(modifier) == "table" and modifier.moveSpeedMultiplier then
					modifier.moveSpeedMultiplier = math.max(modifier.moveSpeedMultiplier, 1)
				end
				return original(self, modifier, ...)
			end
		end)
		if type(modifiers.modifiers) == "table" then
			for modifier in pairs(modifiers.modifiers) do
				if type(modifier) == "table" and (modifier.moveSpeedMultiplier or 1) < 1 then
					modifiers:removeModifier(modifier)
				end
			end
		end
	end)

	-- ── Blatant: KeepSprint ──
	-- startSprinting refuses while the controller's `blockSprint` flag is set (speed potion). The field name is a
	-- constant of that function: pointed at a field that does not exist, the check always passes.
	feature("BwKeepSprint", "KeepSprint", function(undo)
		local sprint = assert(Game.controller("SprintController"), "no SprintController")
		local start = sprint.startSprinting
		assert(type(start) == "function" and islclosure(start), "startSprinting cannot be edited here")
		local slot
		for index, value in pairs(debug.getconstants(start)) do
			if value == "blockSprint" then
				slot = index
				break
			end
		end
		assert(slot, "startSprinting no longer reads blockSprint")
		debug.setconstant(start, slot, "blockSprinting")
		undo(function()
			if debug.getconstant(start, slot) == "blockSprinting" then
				debug.setconstant(start, slot, "blockSprint")
			end
			pcall(sprint.stopSprinting, sprint)
		end)
		pcall(sprint.stopSprinting, sprint)
	end)

	-- ── Queueing (Utility: AutoQueue, lobby and match) ──
	-- The game's own Play button ends in QueueController:joinQueue(queueType); it only works for the party
	-- leader while the party is not queued (store state Party.queueState == 0).
	function BW.queueState()
		local store = Game.store()
		local state = store and store:getState()
		local party = state and state.Party
		return party and party.queueState, party and party.leader and party.leader.userId == me.UserId, state and state.Game and state.Game.queueType
	end
	function BW.joinQueue(queueType)
		local queued, leader, current = BW.queueState()
		local controller = Game.controller("QueueController")
		if not controller or type(controller.joinQueue) ~= "function" then
			return false, "no QueueController"
		end
		if queued ~= 0 or not leader then
			return false, "queue state " .. tostring(queued) .. ", leader " .. tostring(leader)
		end
		queueType = queueType or current or "bedwars_to1"
		local ok, problem = pcall(controller.joinQueue, controller, queueType)
		log("Queue " .. tostring(queueType) .. ": " .. (ok and "asked" or tostring(problem)))
		return ok, problem
	end
	feature("BwAutoQueue", "AutoQueue", function(undo, entry)
		task.spawn(function()
			task.wait(tonumber(Config.BwAutoQueueDelay) or 3)
			while entry.on and B.alive do
				if game.PlaceId == 6872265039 then
					BW.joinQueue(Config.BwAutoQueueMode)
				end
				task.wait(5)
			end
		end)
	end)

	log("Match features ready: " .. #Features.order)
end)()
