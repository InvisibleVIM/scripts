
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
	-- Anything an earlier copy of this script left on the screen goes before this copy draws its own
	-- (an unloaded copy does not always get to run its clean-up, and two copies of a read-out overlap).
	pcall(function()
		local base = gethui and gethui() or game:GetService("CoreGui")
		for _, child in ipairs(base:GetChildren()) do
			local name = child.Name
			if name:match("^Bw%u") or name == "PotentAimArrow" or name == "PotentEsp" or name == "BedWarsWorld" or name == "BedWarsV4Hud" then
				child:Destroy()
			end
			-- boxes, wires and highlights that older copies put straight into this place without a name of their own
			if name == child.ClassName and (child:IsA("PVAdornment") or child:IsA("SelectionBox") or child:IsA("Highlight")) then
				child:Destroy()
			end
		end
	end)
	local Features = { list = {}, order = {} }
	BW.features = Features
	--- A feature: `start(undo)` runs when its switch goes on. Whatever it hands to `undo` is run when the
	--- switch goes off. A start that fails switches itself off and says why once.
	-- ── Activity log (owner, 2026-12-20: "use logs for everything to ensure they work") ──
	-- BedWars/activity_log.jsonl, one JSON line per event:
	--   on / off / failed  a module starting, stopping or failing to start (with the reason)
	--   counters           every 5 s, what each module counted since the last line (attempts, sends, things that
	--                      landed: the BW.state numbers every module already keeps), with ping and pull-backs
	--   life               deaths and respawns
	--   anything a module writes itself with BW.note(module, event, fields)
	-- The file is cut over to activity_log.old.jsonl at 3 MB. BW.logSummary() adds the current file up.
	do
		local http = game:GetService("HttpService")
		local FILE, OLD = "BedWars/activity_log.jsonl", "BedWars/activity_log.old.jsonl"
		local waiting = {}
		function BW.note(module, event, fields)
			local record = type(fields) == "table" and fields or {}
			record.m, record.e, record.t, record.b = module, event, os.time(), B.VERSION
			record.c = math.floor((os.clock() % 100000) * 1000)
			waiting[#waiting + 1] = record
		end
		local function flush()
			if #waiting == 0 then
				return
			end
			local lines = {}
			for index, record in ipairs(waiting) do
				local ok, line = pcall(http.JSONEncode, http, record)
				lines[index] = ok and line or ('{"m":"log","e":"unwritable"}')
			end
			table.clear(waiting)
			pcall(function()
				local text = table.concat(lines, "\n") .. "\n"
				if isfile and isfile(FILE) then
					if #readfile(FILE) > 3000000 then
						writefile(OLD, readfile(FILE))
						writefile(FILE, text)
					else
						appendfile(FILE, text)
					end
				else
					writefile(FILE, text)
				end
			end)
		end
		BW.flushLog = flush
		task.spawn(function()
			local seen = {}
			for key, value in pairs(BW.state) do
				if type(value) == "number" then
					seen[key] = value
				end
			end
			BW.note("log", "loaded", { place = game.PlaceId, profile = Config.Profile })
			local tick5 = 0
			while B.alive do
				task.wait(1)
				tick5 += 1
				if tick5 >= 5 then
					tick5 = 0
					local changed, any = {}, false
					for key, value in pairs(BW.state) do
						if type(value) == "number" and key ~= "lastPullBack" and key ~= "speedBoostUntil" then
							local before = seen[key] or 0
							-- counters only go up; a value that jumps around (a distance, a time) is written as it is
							if value ~= before then
								changed[key] = (value > before and value - before == math.floor(value - before)) and value - before or value
								seen[key] = value
								any = true
							end
						end
					end
					if any then
						local running = {}
						for _, entry in ipairs(Features.order) do
							if entry.on then
								running[#running + 1] = entry.name
							end
						end
						BW.note("log", "counters", { d = changed, ping = math.floor((me:GetNetworkPing() or 0) * 1000), profile = Config.Profile, on = table.concat(running, ",") })
					end
				end
				flush()
			end
			flush()
		end)
		local function watchLife(character)
			local life = character and character:WaitForChild("Humanoid", 10)
			if not life then
				return
			end
			BW.note("life", "spawned", {})
			life.Died:Connect(function()
				if B.alive then
					local root = character:FindFirstChild("HumanoidRootPart")
					BW.note("life", "died", { y = root and math.floor(root.Position.Y) or nil, lastDamage = character:GetAttribute("LastDamageTakenTime") })
				end
			end)
		end
		local lifeWatch = me.CharacterAdded:Connect(function(character)
			if B.alive then
				task.spawn(watchLife, character)
			end
		end)
		if me.Character then
			task.spawn(watchLife, me.Character)
		end
		task.spawn(function()
			while B.alive do
				task.wait(1)
			end
			lifeWatch:Disconnect()
		end)
		--- Adds the current log file up: per module how often it went on / failed, and the total of every counter.
		function BW.logSummary(build)
			local out = { modules = {}, counters = {}, failed = {}, lines = 0, deaths = 0 }
			if not (isfile and isfile(FILE)) then
				return out
			end
			for _, line in ipairs(readfile(FILE):split("\n")) do
				local ok, record = pcall(http.JSONDecode, http, line)
				if ok and type(record) == "table" and (not build or record.b == build) then
					out.lines += 1
					if record.e == "on" or record.e == "off" then
						local row = out.modules[record.m] or { on = 0, off = 0, seconds = 0 }
						row[record.e] += 1
						row.seconds += tonumber(record.ran) or 0
						out.modules[record.m] = row
					elseif record.e == "failed" then
						out.failed[record.m] = record.why
					elseif record.e == "counters" and type(record.d) == "table" then
						for key, value in pairs(record.d) do
							out.counters[key] = (out.counters[key] or 0) + (tonumber(value) or 0)
						end
					elseif record.e == "died" then
						out.deaths += 1
					end
				end
			end
			return out
		end
	end
	local function feature(key, name, start)
		local entry = { key = key, name = name, start = start, on = false, undo = {}, failed = nil }
		Features.list[key] = entry
		table.insert(Features.order, entry)
	end
	local function stop(entry)
		if entry.on and BW.note then
			BW.note(entry.name, "off", { ran = entry.since and math.floor(os.clock() - entry.since) or nil })
		end
		entry.on = false
		for index = #entry.undo, 1, -1 do
			-- An undo item is a function, a connection (disconnected) or an Instance (destroyed).
			local item = entry.undo[index]
			local ok, problem = pcall(function()
				local kind = typeof(item)
				if kind == "function" then
					item()
				elseif kind == "RBXScriptConnection" then
					item:Disconnect()
				elseif kind == "Instance" then
					item:Destroy()
				end
			end)
			if not ok then
				log("ERROR undoing " .. entry.name .. ": " .. tostring(problem))
			end
		end
		table.clear(entry.undo)
	end
	local function begin(entry)
		entry.on = true
		entry.failed = nil
		-- a start that follows a game call (profile load, a click passed through game code) can arrive at the
		-- game's own thread identity, where gethui and CoreGui are out of reach
		pcall(setthreadidentity, 8)
		local ok, problem = pcall(entry.start, function(fn)
			table.insert(entry.undo, fn)
		end, entry)
		pcall(setthreadidentity, 8)
		entry.since = os.clock()
		if BW.note then
			BW.note(entry.name, ok and "on" or "failed", { why = not ok and tostring(problem):sub(1, 300) or nil, profile = Config.Profile })
		end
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
		local inner = make(original)
		-- every call through one of our hooks is counted ("hook:<name>" in the activity log), so a module whose
		-- whole work is a hook (Sprint, NoSlow, KeepSprint, FastBreak ...) still shows whether it is being used
		local counter = "hook:" .. field
		local ours = function(...)
			BW.state[counter] = (BW.state[counter] or 0) + 1
			return inner(...)
		end
		object[field] = ours
		undo(function()
			if rawget(object, field) == ours then
				object[field] = original
			end
		end)
		return original
	end
	-- ── Lobby and match keep separate switches ──
	-- In the lobby only the lobby modules run (the queue, crate, dodge, history, emote and kit-skin modules,
	-- and the screen read-outs). A match module that is switched on is left alone there: it is not started, so
	-- it cannot fail and switch itself off, and it starts when the match does. The lobby modules' own on/off
	-- states are kept twice, one set for the lobby and one for matches, and swapped when the place changes.
	local LOBBY = game.PlaceId == 6872265039
	local LOBBY_KEYS = { "BwAutoQueue", "BwAutoGamble", "BwMatchDodge", "BwMatchHistory", "BwSetEmote", "BwKitSkinChanger", "BwClock", "BwCompass", "BwCoords", "BwFps", "BwPing", "BwMemory", "BwSpeedmeter", "BwKeystrokes", "BwFpsUnlocker", "BwFov", "BwTimeChanger", "BwCrossHair", "BwMotionBlur", "BwFFlagEditor", "BwFpsBooster", "BwShaders", "BwAntiAfk", "BwNickHider" }
	local LOBBY_ONLY = { BwAutoQueue = true, BwAutoGamble = true, BwMatchDodge = true, BwMatchHistory = true }
	local LOBBY_OK = {}
	for _, key in ipairs(LOBBY_KEYS) do
		LOBBY_OK[key] = true
	end
	BW.inLobby, BW.lobbyKeys = LOBBY, LOBBY_KEYS
	do
		local http = game:GetService("HttpService")
		local side = LOBBY and "lobby" or "match"
		local states = {}
		pcall(function()
			states = http:JSONDecode(Config.BwPlaceStates or "{}")
		end)
		if type(states) ~= "table" then
			states = {}
		end
		local function snapshot()
			local now = {}
			for _, key in ipairs(LOBBY_KEYS) do
				now[key] = Config[key] == true
			end
			return now
		end
		local last = (Config.BwPlaceLast == "lobby" or Config.BwPlaceLast == "match") and Config.BwPlaceLast or "match"
		if last ~= side then
			-- what is set right now belongs to the place the script last ran in
			states[last] = snapshot()
			if type(states[side]) == "table" then
				for _, key in ipairs(LOBBY_KEYS) do
					if type(states[side][key]) == "boolean" then
						Config[key] = states[side][key]
					end
				end
			elseif LOBBY then
				-- first time in the lobby: the lobby-only modules start off there
				for key in pairs(LOBBY_ONLY) do
					Config[key] = false
				end
			end
		end
		Config.BwPlaceLast = side
		states[side] = snapshot()
		Config.BwPlaceStates = http:JSONEncode(states)
		--- Before a profile is saved: both places' switches go into it, this place's as they are now.
		function BW.placeStatesFlush()
			states[side] = snapshot()
			Config.BwPlaceStates = http:JSONEncode(states)
		end
		--- After a profile is loaded: its own lobby / match switches take over; a profile without them
		-- (the built-in ones) gives both places the profile's values, with the lobby-only modules off in the lobby.
		function BW.placeStatesLoaded(carried)
			local loaded
			if carried then
				pcall(function()
					loaded = http:JSONDecode(Config.BwPlaceStates or "{}")
				end)
			end
			if type(loaded) == "table" and type(loaded[side]) == "table" then
				states = loaded
				for _, key in ipairs(LOBBY_KEYS) do
					if type(states[side][key]) == "boolean" then
						Config[key] = states[side][key]
					end
				end
			else
				states = {}
				if LOBBY then
					states.match = snapshot()
					for key in pairs(LOBBY_ONLY) do
						Config[key] = false
					end
				end
			end
			states[side] = snapshot()
			Config.BwPlaceStates = http:JSONEncode(states)
		end
		task.spawn(function()
			local written = Config.BwPlaceStates
			while B.alive do
				task.wait(2)
				states[side] = snapshot()
				local text = http:JSONEncode(states)
				if text ~= written then
					written = text
					Config.BwPlaceStates = text
				end
			end
		end)
	end
	task.spawn(function()
		while B.alive do
			for _, entry in ipairs(Features.order) do
				local wanted = Config[entry.key] == true and (not LOBBY or LOBBY_OK[entry.key] == true)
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
				if Config.BwVelocityTargeting and not (BW.kitTargets and #BW.kitTargets("BwVelocity", 50, false) > 0) then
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
	-- ── Where the server sees a sword hit ──
	-- The server measures a hit between where IT has both players, not where my screen has them: me a little in
	-- the past (my own movement reaches it late), the target a little ahead of what I see (theirs reaches me late).
	-- It allows about 3.6 studs past the sword's own reach between those two. So: a trail of my own positions gives
	-- "me, as the server has me"; the target is moved on by its speed; a hit only goes out when the worst case of
	-- those is inside reach + 3.52; and the position I report for myself is put on the line from the target toward
	-- my server-side position, never more than the sword's reach away. Numbers as in the reference (19f6dfc67b).
	local trailTimes, trailPlaces = {}, {}
	local lastClaimSent = 0
	do
		local trailWatch = runService.Heartbeat:Connect(function()
			local _, root = body()
			if not root then
				return
			end
			local now = os.clock()
			trailTimes[#trailTimes + 1], trailPlaces[#trailPlaces + 1] = now, root.Position
			while trailTimes[1] and now - trailTimes[1] > 1.2 do
				table.remove(trailTimes, 1)
				table.remove(trailPlaces, 1)
			end
		end)
		task.spawn(function()
			while B.alive do
				task.wait(1)
			end
			trailWatch:Disconnect()
		end)
	end
	local function trailAt(when, fallback)
		local count = #trailTimes
		if count == 0 then
			return fallback
		end
		if when <= trailTimes[1] then
			return trailPlaces[1]
		end
		for index = count, 2, -1 do
			if trailTimes[index - 1] <= when then
				if trailTimes[index] <= when then
					return index == count and fallback or trailPlaces[index]
				end
				local span = trailTimes[index] - trailTimes[index - 1]
				return trailPlaces[index - 1]:Lerp(trailPlaces[index], span > 0 and (when - trailTimes[index - 1]) / span or 1)
			end
		end
		return fallback
	end
	--- For a hit on targetPart with a sword of the given reach: the distance the server will measure (worst
	-- case), the position to report for myself, the one for the target, and the direction between them.
	local function swordClaim(root, targetPart, reach)
		local now = os.clock()
		local here = root.Position
		local latency = me:GetNetworkPing() or 0.04
		latency = latency < 1 and latency or 0.04
		local uplink = math.min(latency * 0.55, 0.2)
		local low = trailAt(now - (0.072 + uplink), here)
		local high = trailAt(now - (0.11 + uplink), here)
		local server = trailAt(now - (0.091 + uplink), here)
		local there = targetPart.Position
		local speed = targetPart.AssemblyLinearVelocity
		local lag = 0.06 + math.min(latency * 0.85, 0.36)
		local pushX, pushZ = speed.X * lag, speed.Z * lag
		if now - lastClaimSent < 0.12 + latency * 0.5 then
			-- just after a hit of mine the target is being knocked away from me
			local awayX, awayZ = there.X - server.X, there.Z - server.Z
			local length = math.sqrt(awayX * awayX + awayZ * awayZ)
			if length > 0.001 then
				awayX, awayZ = awayX / length, awayZ / length
				local along = math.max(speed.Y < -1 and -0.9 or 0.5, pushX * awayX + pushZ * awayZ)
				pushX, pushZ = awayX * along, awayZ * along
			end
		end
		local pushed = math.sqrt(pushX * pushX + pushZ * pushZ)
		if pushed > 8 then
			pushX, pushZ = pushX * 8 / pushed, pushZ * 8 / pushed
		end
		local ahead = Vector3.new(there.X + pushX, there.Y, there.Z + pushZ)
		local measured = math.max((ahead - low).Magnitude, (ahead - high).Magnitude, (there - low).Magnitude - 3, (there - high).Magnitude - 3)
		local claimTarget = there
		if speed:Dot(speed) > 0.25 and speed:Dot(server - there) > 0 then
			local lead = speed * 0.04
			claimTarget = there + (lead.Magnitude > 2 and lead.Unit * 2 or lead)
		end
		local gap = claimTarget - server
		local distance = gap.Magnitude
		local direction = distance > 0.001 and gap / distance or Vector3.new(0, -1, 0)
		local claimSelf = claimTarget - direction * math.min(distance, reach - 0.05)
		return measured, claimSelf, claimTarget, direction
	end
	BW.swordClaim = swordClaim
	local SERVER_REACH = 3.52
	--- The server only takes a sword hit from the item it has in my hand. Anything that fires from another item
	-- (ProjectileAura, Fast Hits, Nuker, consumables) can leave it on that item: before a hit, the sword goes back.
	local function swordInServerHand(tool)
		local character = me.Character
		local holder = character and character:FindFirstChild("HandInvItem")
		if not (holder and tool) or holder.Value == tool then
			return true
		end
		local ok = pcall(function()
			return Game.remotes():Get("SetInvItem"):CallServerAsync({ hand = tool }):await()
		end)
		setthreadidentity(8)
		BW.state.swordHandFixes = (BW.state.swordHandFixes or 0) + 1
		return ok
	end

	-- Hit log (owner asked 2026-12-20, "my hits aren't registering"): one line per sword hit sent, and whether the
	-- target's health went down within 0.7 s. BedWars/hit_log.jsonl. Reads only; changes nothing that is sent.
	task.spawn(function()
		local client = Game.remotes()
		if not (client and type(client.Get) == "function") then
			return
		end
		local http = game:GetService("HttpService")
		local wrapped = {}
		local count = 0
		local function write(record)
			pcall(function()
				local line = http:JSONEncode(record) .. "\n"
				if appendfile and isfile and isfile("BedWars/hit_log.jsonl") then
					appendfile("BedWars/hit_log.jsonl", line)
				else
					writefile("BedWars/hit_log.jsonl", line)
				end
			end)
		end
		local function health(model)
			local life = model and model:FindFirstChildOfClass("Humanoid")
			return model and (tonumber(model:GetAttribute("Health")) or (life and life.Health)) or nil
		end
		-- Pull-backs: the server putting me back shows as my position jumping several studs in one frame against
		-- the way I was moving.
		local lastPlace, lastSend = nil, 0
		local watch = runService.Heartbeat:Connect(function(dt)
			local _, root = body()
			if not root then
				lastPlace = nil
				return
			end
			local place = root.Position
			if lastPlace then
				local moved = place - lastPlace
				local expected = root.AssemblyLinearVelocity * dt
				if (moved - expected).Magnitude > 5 and moved.Magnitude < 60 then
					BW.state.pullBacks = (BW.state.pullBacks or 0) + 1
					BW.state.lastPullBack = os.clock()
					BW.state.lastPullBackSize = math.floor(moved.Magnitude * 10) / 10
				end
			end
			lastPlace = place
		end)
		task.spawn(function()
			while B.alive do
				task.wait(1)
			end
			watch:Disconnect()
		end)
		local before = client.Get
		client.Get = function(self, name, ...)
			local remote = before(self, name, ...)
			if name ~= "SwordHit" or not B.alive or remote == nil then
				return remote
			end
			local proxy = wrapped[remote]
			if not proxy then
				proxy = setmetatable({
					SendToServer = function(_, payload, ...)
						if B.alive and type(payload) == "table" then
							pcall(function()
								count += 1
								local validate = type(payload.validate) == "table" and payload.validate or {}
								local mine = type(validate.selfPosition) == "table" and validate.selfPosition.value
								local theirs = type(validate.targetPosition) == "table" and validate.targetPosition.value
								local model = typeof(payload.entityInstance) == "Instance" and payload.entityInstance or nil
								local _, root = body()
								local part = model and (model.PrimaryPart or model:FindFirstChild("HumanoidRootPart"))
								local was = health(model)
								local record = {
									id = count, build = B.VERSION, at = os.time(), profile = Config.Profile,
									ping = math.floor((me:GetNetworkPing() or 0) * 1000),
									weapon = typeof(payload.weapon) == "Instance" and payload.weapon.Name or tostring(payload.weapon),
									target = model and model.Name, charged = type(payload.chargedAttack) == "table" and payload.chargedAttack.chargeRatio or nil,
									sentGap = typeof(mine) == "Vector3" and typeof(theirs) == "Vector3" and math.floor((theirs - mine).Magnitude * 10) / 10 or nil,
									realGap = root and part and math.floor((part.Position - root.Position).Magnitude * 10) / 10 or nil,
									selfShift = typeof(mine) == "Vector3" and root and math.floor((mine - root.Position).Magnitude * 10) / 10 or nil,
									speed = root and math.floor(root.AssemblyLinearVelocity.Magnitude) or nil,
									health = was,
									ms = math.floor((os.clock() % 1000) * 1000), sinceLast = math.floor((os.clock() - lastSend) * 1000),
									targetSpeed = part and math.floor(part.AssemblyLinearVelocity.Magnitude) or nil,
									hand = (function()
										local character = me.Character
										local holder = character and character:FindFirstChild("HandInvItem")
										return holder and holder.Value and holder.Value.Name or nil
									end)(),
									boost = (BW.state.speedBoostUntil or 0) > os.clock(),
									pullBackAgo = BW.state.lastPullBack and math.floor((os.clock() - BW.state.lastPullBack) * 1000) or nil,
									pullBackSize = BW.state.lastPullBackSize, pullBacks = BW.state.pullBacks,
									speedValue = Config.BwSpeed and Config.BwSpeedValue or nil, speedBoost = Config.BwSpeed and Config.BwSpeedBoost or nil,
									nuker = Config.BwNuker == true, velocity = Config.BwVelocity == true,
									modules = (function()
										local list = {}
										for _, running in ipairs(Features.order) do
											if running.on then
												list[#list + 1] = running.name
											end
										end
										table.sort(list)
										return table.concat(list, ",")
									end)(),
									on = { ka = Config.BwKillaura == true, aura = Config.BwAura == true, reach = Config.BwReach == true, boxes = Config.BwHitBoxes == true, hitreg = Config.BwHitreg == true, speed = Config.BwSpeed == true },
								}
								lastSend = os.clock()
								task.delay(0.7, function()
									local now = health(model)
									record.landed = was ~= nil and now ~= nil and now < was - 0.01 or (model ~= nil and model.Parent == nil) or false
									record.healthAfter = now
									write(record)
								end)
							end)
						end
						if B.alive and type(payload) == "table" and typeof(payload.weapon) == "Instance" then
							local character = me.Character
							local holder = character and character:FindFirstChild("HandInvItem")
							if holder and holder.Value ~= payload.weapon then
								-- sent anyway after the switch: the server takes calls in order
								task.spawn(swordInServerHand, payload.weapon)
							end
							lastClaimSent = os.clock()
						end
						return remote:SendToServer(payload, ...)
					end,
				}, { __index = remote })
				wrapped[remote] = proxy
			end
			return proxy
		end
	end)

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

	-- ── What I hold, and who can be hit ──
	function Game.items()
		return cached("item meta", function()
			return gameRequire(replicatedStorage.TS.item["item-meta"]).items
		end)
	end
	--- The item in my hand: its tool Instance, its item-meta entry and "sword" / "block" / "".
	local function hand()
		local store = Game.store()
		local state = store and store:getState()
		local inventory = state and state.Inventory and state.Inventory.observedInventory
		local held = inventory and inventory.inventory and inventory.inventory.hand
		local tool = held and held.tool
		local meta = tool and Game.items() and Game.items()[tool.Name]
		return tool, meta, meta and ((meta.sword and "sword") or (meta.block and "block")) or ""
	end
	BW.hand = hand
	--- True while the game's main menu layer (inventory, shop, kit menus) is open.
	local function gameMenuOpen()
		local ok, open = pcall(function()
			local layers = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out).UILayers
			return Game.apps():isLayerOpen(layers.MAIN) == true
		end)
		setthreadidentity(8)
		return ok and open == true
	end
	BW.menuOpen = gameMenuOpen
	local mouseDown = false
	-- The game binds the left button itself, so every click arrives marked as already handled: that mark
	-- cannot be used to tell menu clicks apart here. A focused text box is the only thing skipped.
	table.insert(B.connections, inputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and not inputService:GetFocusedTextBox() then
			mouseDown = true
		end
	end))
	table.insert(B.connections, inputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			mouseDown = false
		end
	end))
	local function swordRange(meta)
		local legit = meta and meta.sword and meta.sword.attackRange or 14.4
		if Config.BwReach and Config.BwReachSword then
			return math.max(legit, tonumber(Config.BwReachAttack) or 18)
		end
		return legit
	end
	--- Living enemy players (and, when asked, the game's non-player entities) with distance and view angle.
	local function targets(range, npcs)
		local list = {}
		local _, root = body()
		if not root then
			return list, nil
		end
		local camera = workspace.CurrentCamera
		local look = camera.CFrame.LookVector
		local mine = team(me)
		local function add(model, player)
			local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			local life = model:FindFirstChildOfClass("Humanoid")
			if part and life and life.Health > 0 then
				local offset = part.Position - root.Position
				local distance = offset.Magnitude
				if distance <= range then
					local angle = math.deg(math.acos(math.clamp(look:Dot((part.Position - camera.CFrame.Position).Unit), -1, 1)))
					table.insert(list, { model = model, player = player, part = part, life = life, distance = distance, angle = angle })
				end
			end
		end
		for _, player in ipairs(players:GetPlayers()) do
			if player ~= me and team(player) ~= mine and player.Character then
				add(player.Character, player)
			end
		end
		-- BW.testNpcs is a test switch only: lets every targeting feature see the game's creatures too
		if npcs or BW.testNpcs then
			for _, model in ipairs(game:GetService("CollectionService"):GetTagged("entity")) do
				-- only what stands in the world: Chams' own copies of players (in its viewport) carry the same tag
				-- and were being picked as targets, so every hit went to a copy (found in the log, 2026-12-20)
				if model:IsA("Model") and model:IsDescendantOf(workspace) and not players:GetPlayerFromCharacter(model) and model ~= me.Character then
					add(model, nil)
				end
			end
		end
		return list, root
	end
	BW.targets = targets
	--- CatVape's per-module target options (Players, NPCs, Ignore invisible, Ignore behind walls, Priority),
	--- read from Config[prefix .. "Players" / "Npcs" / "Invisible" / "Walls" / "TargetPriority"]. Used by the
	--- combat modules and by the kit handlers.
	local function kitTargets(prefix, range, wallsDefault)
		local _, root = body()
		if not root then
			return {}
		end
		local wantPlayers = Config[prefix .. "Players"] ~= false
		local wantNpcs = Config[prefix .. "Npcs"] == true or BW.testNpcs == true
		local skipInvisible = Config[prefix .. "Invisible"] == true
		local skipWalled = Config[prefix .. "Walls"]
		if skipWalled == nil then
			skipWalled = wallsDefault ~= false
		end
		local map = workspace:FindFirstChild("Map")
		local sight
		if skipWalled and map then
			sight = RaycastParams.new()
			sight.FilterType = Enum.RaycastFilterType.Include
			sight.FilterDescendantsInstances = { map }
		end
		local kept = {}
		for _, target in ipairs(targets(range, wantNpcs)) do
			local model = target.model
			local ok = (target.player ~= nil and wantPlayers) or (target.player == nil and wantNpcs)
			if ok and skipInvisible and (model:GetAttribute("StatusEffect_invisibility") ~= nil or model:GetAttribute("StatusEffect_smoke_invisibility") ~= nil or model:GetAttribute("StatusEffect_ninja_invisible") ~= nil) then
				ok = false
			end
			if ok and sight then
				-- hidden only when both the body line and the head line are blocked
				local from, to = root.Position, target.part.Position
				local up = Vector3.new(0, 2.5, 0)
				if workspace:Raycast(from, to - from, sight) and workspace:Raycast(from + up, to - from, sight) then
					ok = false
				end
			end
			if ok then
				kept[#kept + 1] = target
			end
		end
		local priority = Config[prefix .. "TargetPriority"]
		if priority and priority ~= "None" and #kept > 1 then
			local camera = workspace.CurrentCamera
			local centre = camera and camera.ViewportSize / 2
			local function rank(target)
				if priority == "Players" then
					return target.player and 0 or 1
				elseif priority == "NPCs" then
					return target.player and 1 or 0
				elseif priority == "Closest" then
					return target.distance
				elseif priority == "Farthest" then
					return -target.distance
				elseif priority == "Lowest health" then
					return target.life.Health
				elseif priority == "Highest health" then
					return -target.life.Health
				elseif priority == "Crosshair" and camera then
					local point, visible = camera:WorldToViewportPoint(target.part.Position)
					return visible and (Vector2.new(point.X, point.Y) - centre).Magnitude or math.huge
				end
				return 0
			end
			local ranks, order = {}, {}
			for index, target in ipairs(kept) do
				ranks[target], order[target] = rank(target), index
			end
			table.sort(kept, function(a, b)
				if ranks[a] ~= ranks[b] then
					return ranks[a] < ranks[b]
				end
				return order[a] < order[b]
			end)
		end
		return kept
	end
	BW.kitTargets = kitTargets
	--- The two "ignore" checks of the Targets block for one model, for the drawing modules (ESP, Chams).
	function BW.targetHidden(model, part, skipInvisible, skipWalled)
		if skipInvisible and (model:GetAttribute("StatusEffect_invisibility") ~= nil or model:GetAttribute("StatusEffect_smoke_invisibility") ~= nil or model:GetAttribute("StatusEffect_ninja_invisible") ~= nil) then
			return true
		end
		local _, root = body()
		local map = workspace:FindFirstChild("Map")
		if skipWalled and root and map and part then
			local sight = RaycastParams.new()
			sight.FilterType = Enum.RaycastFilterType.Include
			sight.FilterDescendantsInstances = { map }
			local from, to = root.Position, part.Position
			return workspace:Raycast(from, to - from, sight) ~= nil and workspace:Raycast(from + Vector3.new(0, 2.5, 0), to - from, sight) ~= nil
		end
		return false
	end
	local KIT_TARGETED = { BwAutoSophia = true, BwAutoWarrior = true, BwAutoYeti = true, BwAutoXurot = true, BwAutoAgni = true, BwKitArachne = true, BwKitCard = true, BwKitCogsworth = true, BwKitConqueror = true, BwKitDrill = true, BwKitEldric = true, BwKitElektra = true, BwKitEmber = true, BwKitFalconer = true, BwKitHannah = true, BwKitKaida = true, BwKitLasso = true, BwKitLumen = true, BwKitMarrow = true, BwKitMartin = true, BwKitMimic = true, BwKitNyx = true, BwKitRamil = true, BwKitShielder = true, BwKitSigrid = true, BwKitSkoll = true, BwKitSmoke = true, BwKitTerra = true, BwKitTrap = true, BwKitTrixie = true, BwKitVoidKnight = true, BwKitVulcan = true, BwKitWhim = true, BwKitZeno = true }
	--- CatVape's body-part choice. choice: Root, Head, Torso, Left arm, Right arm, Left leg, Right leg,
	--- Closest (part nearest the mouse), Random (a part per target, changed every second), Dynamic (head with
	--- headshot bows - headhunter, tactical, or the Archer kit - and the body with everything else).
	local PART_GROUPS = {
		Torso = { "UpperTorso", "LowerTorso" },
		["Left arm"] = { "LeftUpperArm", "LeftLowerArm", "LeftHand" },
		["Right arm"] = { "RightUpperArm", "RightLowerArm", "RightHand" },
		["Left leg"] = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" },
		["Right leg"] = { "RightUpperLeg", "RightLowerLeg", "RightFoot" },
	}
	local PART_RANDOM = { "Head", "Torso", "Left arm", "Right arm", "Left leg", "Right leg" }
	local partPicks = {}
	local function nearestPartToMouse(model)
		local camera = workspace.CurrentCamera
		if not camera then
			return nil
		end
		local mouse = (inputService.TouchEnabled and not inputService.MouseEnabled) and camera.ViewportSize * 0.5 or inputService:GetMouseLocation()
		local best, nearest
		for _, part in ipairs(model:GetChildren()) do
			if part:IsA("BasePart") then
				local point, visible = camera:WorldToViewportPoint(part.Position)
				local gap = (Vector2.new(point.X, point.Y) - mouse).Magnitude
				if visible and (not nearest or gap < nearest) then
					best, nearest = part, gap
				end
			end
		end
		return best
	end
	local function headshotWeapon(itemName)
		itemName = tostring(itemName or "")
		return itemName:find("headhunter", 1, true) ~= nil or itemName:find("tactical", 1, true) ~= nil or tostring(me:GetAttribute("PlayingAsKits")) == "archer"
	end
	local function partOf(target, choice, itemName)
		local model = target.model
		if choice == "Dynamic" then
			choice = headshotWeapon(itemName) and "Head" or "Root"
		end
		if choice == "Random" then
			local now = os.clock()
			local held = partPicks[model]
			if not held or now > held.untilAt then
				for other in pairs(partPicks) do
					if not other.Parent then
						partPicks[other] = nil
					end
				end
				held = { value = PART_RANDOM[math.random(1, #PART_RANDOM)], untilAt = now + 1 }
				partPicks[model] = held
			end
			choice = held.value
		end
		if choice == "Closest" then
			return nearestPartToMouse(model) or target.part
		end
		if choice == "Head" then
			return model:FindFirstChild("Head") or target.part
		end
		for _, name in ipairs(PART_GROUPS[choice] or {}) do
			local part = model:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				return part
			end
		end
		return target.part
	end
	BW.partOf, BW.nearestPartToMouse, BW.headshotWeapon = partOf, nearestPartToMouse, headshotWeapon
	--- The best sword damage a player carries (their "threat"), read from their replicated inventory.
	local threatCache, threatAt = {}, 0
	local function threatOf(target)
		if os.clock() - threatAt > 0.5 then
			table.clear(threatCache)
			threatAt = os.clock()
		end
		local player = target.player
		if not player then
			return 0
		end
		if threatCache[player] ~= nil then
			return threatCache[player]
		end
		local most = 0
		local folder = replicatedStorage:FindFirstChild("Inventories")
		folder = folder and folder:FindFirstChild(player.Name)
		local metas = Game.items() or {}
		for _, item in ipairs(folder and folder:GetChildren() or {}) do
			local sword = metas[item.Name] and metas[item.Name].sword
			if sword and (tonumber(sword.damage) or 0) > most then
				most = tonumber(sword.damage) or 0
			end
		end
		threatCache[player] = most
		return most
	end
	--- Picks one target. Modes: Distance, Health, Angle, and three more ordered as the reference orders
	-- them: Damage (hit longest ago first), Threat (best sword first), Contract (your bounty target first).
	-- Kit (the reference ranks kits by a table of its own) falls back to distance here.
	local function pick(list, mode)
		local best, bestScore
		local contract
		if mode == "Contract" then
			local state = Game.store() and Game.store():getState()
			local kit = state and state.Kit
			contract = kit and ((kit.activeContract and kit.activeContract.target) or kit.bountyHunterTarget)
		end
		for _, target in ipairs(list) do
			local score = (mode == "Health" and target.life.Health) or (mode == "Angle" and target.angle) or target.distance
			if mode == "Damage" then
				score = tonumber(target.model:GetAttribute("LastDamageTakenTime")) or 0
			elseif mode == "Threat" then
				score = -threatOf(target) * 1000 + target.distance
			elseif mode == "Contract" and contract ~= nil and (target.model == contract or target.player == contract) then
				score = -1
			end
			if not bestScore or score < bestScore then
				best, bestScore = target, score
			end
		end
		return best
	end
	-- One marker for "this is the target": a Highlight moved from character to character.
	local marker
	local function mark(model, color)
		if not model then
			if marker then
				marker.Adornee = nil
			end
			return
		end
		if not (marker and marker.Parent) then
			marker = Instance.new("Highlight")
			marker.Name = "PotentTarget"
			marker.FillTransparency = 0.5
			marker.OutlineTransparency = 0
			marker.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			marker.Parent = gethui and gethui() or game:GetService("CoreGui")
			table.insert(B.connections, { Disconnect = function()
				marker:Destroy()
			end })
		end
		marker.FillColor = color or Color3.fromRGB(255, 60, 60)
		marker.Adornee = model
	end

	-- ── Combat: AutoClicker ──
	-- While the left button is held: sword in hand = the game's own swing (SwordController:swingSwordAtMouse) at
	-- the chosen rate, never faster than its 9-a-second floor; block in hand = the block placer's own placeBlock at
	-- the mouse spot; the item shop open = the card under the mouse is pressed again and again.
	feature("BwClicker", "AutoClicker", function(undo, entry)
		local sword = assert(Game.controller("SwordController"), "no SwordController")
		local floor = 1 / 9 + 0.001
		local touches, touchPlace = 0, false
		undo(inputService.InputBegan:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.Touch then
				touches += 1
				if not processed then
					touchPlace = true
				end
			end
		end))
		undo(inputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				touches = math.max(touches - 1, 0)
				if touches == 0 then
					touchPlace = false
				end
			end
		end))
		task.spawn(function()
			local nextAt, shopSince = 0, nil
			while entry.on and B.alive do
				runService.Heartbeat:Wait()
				local now = os.clock()
				-- Touch place (ported from CatVape 19f6dfc67b on 2026-12-19, untested: phones only): a finger held
				-- anywhere on the screen keeps placing while a block is in hand and Place blocks is on
				local touching = touches > 0 and touchPlace and Config.BwClickerPlace and Config.BwAutoClickerTouchPlace and select(3, hand()) == "block"
				if not mouseDown and not touching then
					shopSince = nil
					continue
				end
				local gui = me:FindFirstChildOfClass("PlayerGui")
				local shopOpen = false
				if Config.BwClickerShop and gui then
					local at = inputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
					for _, object in ipairs(gui:GetGuiObjectsAtPosition(at.X, at.Y)) do
						if object.Name:sub(-12) == "ShopItemCard" and object:IsA("GuiButton") then
							shopOpen = true
							shopSince = shopSince or now
							local item = object.Name:gsub("_ShopItemCard", "")
							item = item:find("wool", 1, true) and "wool" or item
							local blocked = ("," .. tostring(Config.BwClickerBlacklist or ""):gsub("%s", "") .. ","):find("," .. item .. ",", 1, true)
							if not blocked and now - shopSince >= (tonumber(Config.BwClickerShopDelay) or 0.05) and now >= nextAt then
								nextAt = now + 1 / math.max(between("BwClickerBuyMin", "BwClickerBuyMax"), 1)
								pcall(firesignal, object.Activated)
								BW.state.shopClicks = (BW.state.shopClicks or 0) + 1
							end
							break
						end
					end
				end
				if shopOpen or now < nextAt then
					continue
				end
				local tool, meta, kind = hand()
				if kind == "sword" and Config.BwClickerSword then
					local casting = me:GetAttribute("IsCasting")
					if not sword.disableSwingState and not (casting and casting ~= 0 and casting ~= "") and meta.sword.chargedAttack == nil then
						nextAt = now + math.max(1 / math.max(between("BwClickerSwingMin", "BwClickerSwingMax"), 1), floor)
						pcall(sword.swingSwordAtMouse, sword, 0.39)
						BW.state.autoSwings = (BW.state.autoSwings or 0) + 1
					end
				elseif kind == "block" and Config.BwClickerPlace and (not Config.BwClickerWool or tool.Name:find("wool", 1, true)) then
					local placement = Game.controller("BlockPlacementController")
					local placer = placement and placement.blockPlacer
					if placer and not placement.disabled then
						nextAt = now + 1 / math.max(between("BwClickerPlaceMin", "BwClickerPlaceMax"), 1)
						local info = placer.clientManager:getBlockSelector():getMouseInfo(0)
						if info and info.placementPosition == info.placementPosition then
							task.spawn(placer.placeBlock, placer, info.placementPosition, info)
							BW.state.autoPlaces = (BW.state.autoPlaces or 0) + 1
						end
					end
				end
			end
		end)
	end)

	-- ── Combat: TriggerBot ──
	-- Swings (the game's own swing) when an enemy is under the cursor, or inside the chosen cone, and in reach.
	feature("BwTrigger", "TriggerBot", function(undo, entry)
		local sword = assert(Game.controller("SwordController"), "no SwordController")
		undo(function()
			mark(nil)
		end)
		task.spawn(function()
			local nextAt, keepUntil = 0, 0
			local hitMe = {}
			while entry.on and B.alive do
				runService.Heartbeat:Wait()
				local now = os.clock()
				local tool, meta, kind = hand()
				local found
				if (kind == "sword" or not Config.BwTriggerItems) and (not Config.BwTriggerMouse or mouseDown) and not (Config.BwTriggerAfk and now - lastInput > 30) and not (Config.BwTriggerBotGUICheck and gameMenuOpen()) then
					local range = math.min(tonumber(Config.BwTriggerRange) or 18, swordRange(meta))
					local list = kitTargets("BwTrigger", range)
					local cone = tonumber(Config.BwTriggerAngle) or 0
					local camera = workspace.CurrentCamera
					local at = inputService:GetMouseLocation()
					local ray = camera:ViewportPointToRay(at.X, at.Y)
					local params = RaycastParams.new()
					params.FilterDescendantsInstances = { me.Character }
					params.FilterType = Enum.RaycastFilterType.Exclude
					local hit = workspace:Raycast(ray.Origin, ray.Direction * 60, params)
					for _, target in ipairs(list) do
						local under = hit and hit.Instance:IsDescendantOf(target.model)
						-- Region check: also counts an enemy inside the sword's own hit area (close and in front)
						local region = Config.BwTriggerRegion ~= false and target.distance <= math.min(range, 9) and target.angle <= 45
						if under or region or (cone > 0 and target.angle <= cone / 2) then
							if not Config.BwTriggerFirstHit or not target.player or me.Character:GetAttribute("LastDamagedByUser") == target.player.UserId or hitMe[target.player] then
								hitMe[target.player or target.model] = true
								found = target
								break
							end
						end
					end
				end
				if found then
					keepUntil = now + (Config.BwTriggerContinue and (tonumber(Config.BwTriggerContinueTime) or 0.4) or 0)
				end
				mark(Config.BwTriggerShow and found and found.model or nil, Color3.fromHSV(tonumber(Config.BwTriggerColorHue) or 0.6, tonumber(Config.BwTriggerColorSat) or 1, tonumber(Config.BwTriggerColorVal) or 1))
				if (found or now < keepUntil) and now >= nextAt and not sword.disableSwingState then
					nextAt = now + 1 / math.max(between("BwTriggerCpsMin", "BwTriggerCpsMax"), 1)
					pcall(sword.swingSwordAtMouse, sword)
					setthreadidentity(8)
					BW.state.triggerSwings = (BW.state.triggerSwings or 0) + 1
					if found and Config.BwTriggerShow and marker and marker.Parent then
						-- Box animation: the marker flashes solid on each swing and eases back
						local style = Enum.EasingStyle.Quad
						pcall(function()
							style = Enum.EasingStyle[Config.BwTriggerBoxStyle or "Bounce"]
						end)
						local length = math.max(tonumber(Config.BwTriggerBoxSpeed) or 0.9, 0) * 0.1
						local tweens = game:GetService("TweenService")
						local up = tweens:Create(marker, TweenInfo.new(length, style), { FillTransparency = 0.1 })
						up:Play()
						up.Completed:Once(function()
							if marker and marker.Parent then
								tweens:Create(marker, TweenInfo.new(length, style), { FillTransparency = 0.5 }):Play()
							end
						end)
					end
					if found then
						local before, life = found.life.Health, found.life
						task.delay(0.35, function()
							if life.Health < before then
								BW.state.triggerLanded = (BW.state.triggerLanded or 0) + 1
							end
						end)
					end
				end
			end
		end)
	end)

	-- ── Combat: AimAssist ──
	-- Turns the camera toward the chosen enemy a little every frame. "Click aim" only does so for half a second
	-- after each of your sword swings (SwordController.lastSwing).
	feature("BwAim", "AimAssist", function(undo, entry)
		local sword = Game.controller("SwordController")
		pcall(setthreadidentity, 8)
		local speed, speedAt, locked, lockedAt = 6, 0, nil, 0
		local turned = false
		-- Show aim direction: a small arrow beside the cursor pointing at the spot being aimed for
		local pointerGui = Instance.new("ScreenGui")
		pointerGui.Name, pointerGui.IgnoreGuiInset, pointerGui.ResetOnSpawn, pointerGui.DisplayOrder = "PotentAimArrow", true, false, 45
		local pointer = Instance.new("Frame")
		pointer.AnchorPoint, pointer.Size, pointer.BorderSizePixel, pointer.Visible = Vector2.new(0.5, 0.5), UDim2.fromOffset(26, 3), 0, false
		pointer.Parent = pointerGui
		pointerGui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
		undo(pointerGui)
		local blockParams = RaycastParams.new()
		blockParams.FilterType = Enum.RaycastFilterType.Exclude
		local connection = runService.RenderStepped:Connect(function(dt)
			local tool, meta, kind = hand()
			pointer.Visible = false
			-- Projectiles: with a bow (or another launcher) in hand it leads the shot instead
			local launcher
			if kind ~= "sword" and Config.BwAimProjectiles and meta and meta.projectileSource and BW.launchers then
				for _, candidate in ipairs(BW.launchers()) do
					if candidate.item.tool == tool then
						launcher = candidate
						break
					end
				end
			end
			-- Limit to items: only with a sword in hand (or a launcher while Projectiles is on). Off: any item.
			if (Config.BwAimAssistLimitToItems == true and kind ~= "sword" and not launcher) or (Config.BwAimMouse and not mouseDown) then
				if turned then
					turned = false
					local humanoid = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
					if humanoid then
						humanoid.AutoRotate = true
					end
				end
				return
			end
			if not launcher and Config.BwAimClick and not (sword and type(sword.lastSwing) == "number" and tick() - sword.lastSwing <= 0.5) then
				return
			end
			if Config.BwAimBlockBreak and mouseDown and workspace.CurrentCamera then
				-- breaking a block: the cursor is on a block in reach, so the camera is left alone
				local at = inputService:GetMouseLocation()
				local ray = workspace.CurrentCamera:ViewportPointToRay(at.X, at.Y)
				blockParams.FilterDescendantsInstances = { me.Character }
				local hit = workspace:Raycast(ray.Origin, ray.Direction * 24, blockParams)
				if hit and game:GetService("CollectionService"):HasTag(hit.Instance, "block") then
					BW.state.aimBlockHeld = (BW.state.aimBlockHeld or 0) + 1
					return
				end
			end
			local list = kitTargets("BwAim", launcher and (tonumber(Config.BwAimProjectileRange) or 200) or (tonumber(Config.BwAimDistance) or 30))
			local limit = (tonumber(Config.BwAimAngle) or 70) / 2
			for index = #list, 1, -1 do
				if list[index].angle > limit or (Config.BwAimMilo and BW.disguised and BW.disguised(list[index].player)) then
					table.remove(list, index)
				end
			end
			local target = pick(list, Config.BwAimTarget or "Angle")
			if not target then
				locked = nil
				if turned then
					turned = false
					local humanoid = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
					if humanoid then
						humanoid.AutoRotate = true
					end
				end
				return
			end
			local now = os.clock()
			if target.model ~= locked or now - speedAt > 1 then
				if target.model ~= locked then
					lockedAt = now
				end
				locked, speedAt, speed = target.model, now, between("BwAimSpeedMin", "BwAimSpeedMax")
			end
			local camera = workspace.CurrentCamera
			local aimAt = target.part.Position
			local areaPart = (Config.BwAimArea == "Closest" and nearestPartToMouse(target.model)) or (Config.BwAimArea == "Head" and target.model:FindFirstChild("Head")) or nil
			aimAt = areaPart and areaPart.Position or aimAt
			if launcher then
				local shot = Game.projectileMeta()[launcher.projectile]
				local origin = camera.CFrame.Position
				local direction = shot and type(shot.launchVelocity) == "number" and BW.ballistic(origin, aimAt, target.part.AssemblyLinearVelocity, shot.launchVelocity, shot.gravitationalAcceleration or 196.2)
				if direction then
					aimAt = origin + direction * 100
					BW.state.aimLeads = (BW.state.aimLeads or 0) + 1
				end
			end
			if Config.BwAimShowAim then
				local spot, onScreen = camera:WorldToViewportPoint(aimAt)
				local cursor = inputService:GetMouseLocation()
				local delta = Vector2.new(spot.X - cursor.X, spot.Y - cursor.Y)
				if onScreen and delta.Magnitude > 6 then
					pointer.Visible = true
					pointer.Position = UDim2.fromOffset(cursor.X + delta.Unit.X * 30, cursor.Y + delta.Unit.Y * 30)
					pointer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
					pointer.BackgroundColor3 = Color3.fromHSV(tonumber(Config.BwAimShowHue) or 0.44, 1, tonumber(Config.BwAimShowVal) or 1)
				end
			end
			local shake = (tonumber(Config.BwAimShake) or 0) / 100
			if shake > 0 then
				aimAt += Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)) * shake
			end
			local wanted = CFrame.lookAt(camera.CFrame.Position, aimAt)
			-- Simple: steady speed. Adaptive: eases in over the first second on a new target.
			local strafing = Config.BwAimStrafe and (inputService:IsKeyDown(Enum.KeyCode.A) or inputService:IsKeyDown(Enum.KeyCode.D))
			local rate
			if Config.BwAimMode == "Adaptive" then
				local since = math.min(now - (lockedAt or now), 1)
				local ease = since < 0.5 and 4 * since * since * since or 1 - math.pow(-2 * since + 2, 3) * 0.5
				rate = speed * 0.1 * ease + (1 - ease) + (strafing and 10 or 5)
			else
				rate = speed + (strafing and 10 or 0)
			end
			local step = math.clamp(rate / math.max(tonumber(Config.BwAimSmooth) or 1, 1) * dt, 0, 1)
			-- Aim perspective: First person turns the camera and only while zoomed all the way in; Third person
			-- turns the character instead (a launcher still uses the camera); Dynamic does whichever fits.
			local character = me.Character
			local head = character and character:FindFirstChild("Head")
			local firstPerson = head ~= nil and head.LocalTransparencyModifier == 1
			local perspective = Config.BwAimAssistAimPerspective or "Dynamic"
			if perspective == "First person" or (perspective == "Dynamic" and firstPerson) then
				if firstPerson then
					camera.CFrame = camera.CFrame:Lerp(wanted, step)
					BW.state.aimFrames = (BW.state.aimFrames or 0) + 1
				end
			elseif not firstPerson then
				if launcher then
					camera.CFrame = camera.CFrame:Lerp(wanted, step)
					BW.state.aimFrames = (BW.state.aimFrames or 0) + 1
				else
					local root = character and character:FindFirstChild("HumanoidRootPart")
					local humanoid = character and character:FindFirstChildOfClass("Humanoid")
					local flat = root and Vector3.new(aimAt.X - root.Position.X, 0, aimAt.Z - root.Position.Z)
					if root and humanoid and flat.Magnitude > 0.1 then
						humanoid.AutoRotate = false
						turned = true
						root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + flat), step)
						BW.state.aimTurns = (BW.state.aimTurns or 0) + 1
					end
				end
			end
		end)
		undo(function()
			connection:Disconnect()
			local humanoid = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and turned then
				humanoid.AutoRotate = true
			end
		end)
	end)

	-- ── Combat: HitregAdjuster ──
	-- Swaps the game's attack cooldown for a hit count of your own. The client-side swing cooldown is lifted (the
	-- SwordSwing sync event's attackSpeed is set to 0 for the game's own check and put back for everyone after
	-- it), and SwordController.sendServerRequest is paced instead: hits leave no closer together than
	-- 10 s / Hitreg. A hit that comes too early is held and sent the moment it is due.
	feature("BwHitreg", "HitregAdjuster", function(undo, entry)
		local sword = assert(Game.controller("SwordController"), "no SwordController")
		assert(type(sword.sendServerRequest) == "function", "sendServerRequest is missing")
		local events = gameRequire(me.PlayerScripts.TS["client-sync-events"])
		events = events and (events.ClientSyncEvents or events)
		local swing = assert(events and events.SwordSwing, "no SwordSwing sync event")
		local stock
		local early = swing:setPriority(150):connect(function(event)
			stock = event.attackSpeed
			if entry.on then
				event.attackSpeed = 0
			end
		end)
		local late = swing:setPriority(300):connect(function(event)
			if stock ~= nil then
				event.attackSpeed = stock
			end
		end)
		undo(function()
			pcall(function()
				early:Destroy()
			end)
			pcall(function()
				late:Destroy()
			end)
		end)
		local function spacing()
			local rate = math.clamp(tonumber(Config.BwHitregRate) or 35, 1, 36)
			-- 35 and 36 mean "as fast as the server takes them": measured, hits sent 0.278 s apart get some
			-- thrown away (29 landed per 10 s, fewer than the game's own 32), so the floor is the 0.295 s
			-- window that Killaura uses.
			local gap = rate >= 35 and 0.295 or math.max(10 / math.max(rate - 1, 1), 0.295)
			-- a fury potion speeds the game's own swings up: keep that
			local character = me.Character
			local fury = character and tonumber(character:GetAttribute("StatusEffect_fury_potion"))
			if fury and fury - workspace:GetServerTimeNow() > 0.3 then
				gap *= 0.8
			end
			return gap
		end
		local lastSent, pending, waiting = 0, nil, false
		swap(undo, sword, "sendServerRequest", function(original)
			return function(...)
				if not entry.on then
					return original(...)
				end
				local due = lastSent + spacing()
				if os.clock() >= due then
					lastSent = os.clock()
					BW.state.hitregSent = (BW.state.hitregSent or 0) + 1
					return original(...)
				end
				-- too early: keep only the newest one and let it go when its time comes
				pending = table.pack(...)
				if not waiting then
					waiting = true
					task.spawn(function()
						local giveUp = os.clock() + 0.6
						while entry.on and pending and os.clock() < giveUp do
							if os.clock() >= lastSent + spacing() then
								local args = pending
								pending = nil
								lastSent = os.clock()
								BW.state.hitregSent = (BW.state.hitregSent or 0) + 1
								BW.state.hitregHeld = (BW.state.hitregHeld or 0) + 1
								pcall(original, table.unpack(args, 1, args.n))
								setthreadidentity(8)
								break
							end
							runService.Heartbeat:Wait()
						end
						pending, waiting = nil, false
					end)
				end
				return nil
			end
		end)
	end)

	-- ── Combat: SilentAura ──
	-- Picks an enemy in sword reach and reports the hit itself, without turning you: the same SwordHit message a
	-- real swing sends ({weapon, chargedAttack, entityInstance, validate = {raycast, targetPosition, selfPosition}}),
	-- fetched through Client:Get so Reach's hit-registration step applies to it too. The swing animation is the
	-- game's own. Rate: one hit every 0.3 s (34 per 10 s is the game's ceiling).
	feature("BwAura", "SilentAura", function(undo, entry)
		local sword = assert(Game.controller("SwordController"), "no SwordController")
		local client = assert(Game.remotes(), "no remotes")
		undo(function()
			mark(nil)
		end)
		local arrow = Instance.new("Part")
		arrow.Name, arrow.Anchored, arrow.CanCollide, arrow.CanQuery, arrow.CanTouch = "PotentAuraAim", true, false, false, false
		arrow.Size, arrow.Material = Vector3.new(0.35, 0.1, 4), Enum.Material.Neon
		undo(arrow)
		task.spawn(function()
			local nextHit, nextSwing = 0, 0
			while entry.on and B.alive do
				runService.Heartbeat:Wait()
				local now = os.clock()
				local tool, meta, kind = hand()
				local _, root = body()
				if not root or (kind ~= "sword" and (Config.BwAuraItems or not meta or not meta.sword)) or (Config.BwAuraMouse and not mouseDown) then
					mark(nil)
					continue
				end
				local reach = swordRange(meta)
				local extra = tonumber(Config.BwAuraExtra) or 3
				local list = kitTargets("BwAura", reach + extra, false)
				local limit = (tonumber(Config.BwAuraAngle) or 180) / 2
				for index = #list, 1, -1 do
					if list[index].angle > limit then
						table.remove(list, index)
					end
				end
				local target = pick(list, Config.BwAuraTarget or "Health")
				mark(Config.BwAuraShow and target and target.model or nil, target and target.distance <= reach and Color3.fromHSV(tonumber(Config.BwAuraAttackHue) or 0, tonumber(Config.BwAuraAttackSat) or 0, tonumber(Config.BwAuraAttackVal) or 1) or Color3.fromHSV(tonumber(Config.BwAuraTargetHue) or 1, tonumber(Config.BwAuraTargetSat) or 1, tonumber(Config.BwAuraTargetVal) or 1))
				if not target then
					arrow.Parent = nil
					continue
				end
				-- Target area: Center is the body, Closest the body part nearest your cursor
				local aimPart = Config.BwSilentAuraTargetArea == "Closest" and BW.nearestPartToMouse and BW.nearestPartToMouse(target.model) or target.part
				local toTarget = Vector3.new(aimPart.Position.X - root.Position.X, 0, aimPart.Position.Z - root.Position.Z)
				if Config.BwAuraSilent == false and toTarget.Magnitude > 0.5 then
					-- Silent Aim off: you really turn to the target, at Aim speed, in the chosen view
					local camera = workspace.CurrentCamera
					local head = me.Character and me.Character:FindFirstChild("Head")
					local firstPerson = camera and head and (camera.CFrame.Position - head.Position).Magnitude < 1.5
					local view = Config.BwAuraPerspective or "Dynamic"
					local rate = math.clamp((tonumber(Config.BwAuraAimSpeed) or 6) * 2 * (1 / 60), 0, 1)
					if firstPerson and view ~= "Third person" then
						camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, aimPart.Position), rate)
						BW.state.auraTurns = (BW.state.auraTurns or 0) + 1
					elseif not firstPerson and view ~= "First person" then
						root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + toTarget), rate)
						BW.state.auraTurns = (BW.state.auraTurns or 0) + 1
					end
				end
				if Config.BwAuraShowAim and toTarget.Magnitude > 0.5 then
					local feet = root.Position - Vector3.new(0, 2.9, 0)
					arrow.CFrame = CFrame.lookAt(feet + toTarget.Unit * 3, feet + toTarget.Unit * 6)
					arrow.Color = Color3.fromHSV(tonumber(Config.BwSilentAuraAimDirectionColorHue) or 0.44, tonumber(Config.BwSilentAuraAimDirectionColorSat) or 1, tonumber(Config.BwSilentAuraAimDirectionColorVal) or 1)
					arrow.Transparency = 1 - (tonumber(Config.BwSilentAuraAimDirectionColorAlpha) or 1)
					if entry.on then
						arrow.Parent = workspace
					end
				else
					arrow.Parent = nil
				end
				if now >= nextSwing then
					-- Perfect Swing: the swing follows the held sword's own attack speed instead of the slider
					local own = meta and meta.sword and tonumber(meta.sword.attackSpeed)
					nextSwing = now + ((Config.BwSilentAuraPerfectSwing ~= false and own) or math.max(tonumber(Config.BwAuraSwing) or 0.42, 0.11))
					if type(sword.playSwordEffect) == "function" then
						pcall(sword.playSwordEffect, sword, meta, false)
					end
				end
				if Config.BwAuraSwingOnly or target.distance > reach or now < nextHit then
					continue
				end
				-- Dynamic hits: 36 hits per 10 s, timed to the server's tick; off keeps the safe 34
				nextHit = now + (Config.BwAuraDynamic ~= false and 10 / 36 or 10 / 34)
				local airborne = target.life.FloorMaterial == Enum.Material.Air
				if airborne and random:NextNumber(0, 100) > between("BwAuraAirMin", "BwAuraAirMax") then
					continue
				end
				local mine, theirs = root.Position, target.part.Position
				local direction = (theirs - mine).Unit
				local ok, problem = pcall(function()
					client:Get("SwordHit"):SendToServer({
						weapon = tool,
						chargedAttack = { chargeRatio = 0 },
						entityInstance = target.model,
						validate = {
							raycast = { cameraPosition = { value = mine }, cursorDirection = { value = direction } },
							targetPosition = { value = theirs },
							selfPosition = { value = mine },
						},
					})
				end)
				setthreadidentity(8)
				BW.state.auraHits = (BW.state.auraHits or 0) + 1
				BW.state.auraVictim, BW.state.auraVictimAt = target.model, os.clock()
				-- Did it count? The target's health a moment later says so.
				local before, life, far = target.life.Health, target.life, target.distance
				task.delay(0.35, function()
					if life.Health < before then
						BW.state.auraLanded = (BW.state.auraLanded or 0) + 1
						BW.state.auraFarthest = math.max(BW.state.auraFarthest or 0, far)
					end
				end)
				if not ok then
					B.errors.SilentAura = tostring(problem)
				end
			end
		end)
	end)

	-- ── Blatant: Speed and Fly ──
	-- The server lets a walking player cover about 23 studs a second. Both features leave the humanoid's own
	-- speed alone (velocity stays at 20) and add the rest by sliding the root forward each physics step, stopping
	-- short of walls. Only while this client simulates the character (network owner): after a server pull-back
	-- it does not, and pushing then makes the pull-back worse.
	local moveParams = RaycastParams.new()
	moveParams.RespectCanCollide = true
	moveParams.FilterType = Enum.RaycastFilterType.Exclude
	local function slide(root, character, step, wallCheck)
		if step.Magnitude <= 0 then
			return
		end
		if wallCheck then
			moveParams.FilterDescendantsInstances = { character, workspace.CurrentCamera }
			local hit = workspace:Raycast(root.Position, step, moveParams)
			if hit then
				step = hit.Position + hit.Normal - root.Position
			end
		end
		root.CFrame += step
	end
	local function owned(root)
		local ok, mine = pcall(isnetworkowner, root)
		return not ok or mine
	end
	local flying = false
	BW.steer = nil -- test driver: a direction to walk in when no key is held
	local function moveDirection(life)
		local direction = life.MoveDirection
		if direction == Vector3.zero and BW.steer then
			return BW.steer
		end
		return direction
	end
	feature("BwSpeed", "Speed", function(undo, entry)
		local sprint = Game.controller("SprintController")
		local modifiers = sprint and sprint:getMovementStatusModifier()
		local legit, handle
		local boostHooked, boostUntil, boostExtra = false, 0, 0
		-- The game cancels extra movement for a moment after knockback (lastImpulseTime); Blatant mode switches that off.
		local knock = Game.controller("StatefulEntityKnockbackController")
		undo(function()
			if handle then
				pcall(handle.Destroy, handle)
			end
			if knock then
				knock.lastImpulseTime = time()
			end
		end)
		local connection = runService.PreSimulation:Connect(function(dt)
			local character, root, life = body()
			if not root or flying then
				return
			end
			local speed = tonumber(Config.BwSpeedValue) or 23
			if Config.BwSpeedMode == "Legit" then
				-- The game's own speed system: a modifier on the sprint controller, as a speed potion adds one.
				if not handle and modifiers then
					legit = { moveSpeedMultiplier = speed / 20 }
					handle = modifiers:addModifier(legit)
				elseif legit and legit.moveSpeedMultiplier ~= speed / 20 then
					legit.moveSpeedMultiplier = speed / 20
					modifiers:updateModifiers()
				end
				return
			end
			if handle then
				pcall(handle.Destroy, handle)
				handle, legit = nil, nil
			end
			if knock and knock.lastImpulseTime ~= math.huge then
				knock.lastImpulseTime = math.huge
			end
			local direction = moveDirection(life)
			local state = life:GetState()
			if direction == Vector3.zero or not owned(root) or state == Enum.HumanoidStateType.Climbing then
				return
			end
			local walk = math.min(life.WalkSpeed, 20)
			if Config.BwSpeedBoost then
				-- Damage Boost: for a moment after a hit that knocked me back the server allows more
				if not boostHooked and BW.onDamage then
					boostHooked = true
					BW.onDamage(undo, function(entity)
						if entity == me.Character and entry.on and Config.BwSpeedBoost then
							local _, mine = body()
							local push = mine and Vector3.new(mine.AssemblyLinearVelocity.X, 0, mine.AssemblyLinearVelocity.Z).Magnitude or 0
							local ping = me:GetNetworkPing()
							boostExtra = Config.BwSpeedAuto ~= false and math.clamp((push - 20) * math.clamp(1 - ping * 2, 0.3, 1), 2, 40) or (tonumber(Config.BwSpeedExtra) or 10)
							boostUntil = os.clock() + math.clamp(0.6 - ping, 0.25, 0.6)
							BW.state.speedBoostUntil = boostUntil
							BW.state.speedBoosts = (BW.state.speedBoosts or 0) + 1
							BW.state.speedBoostExtra = boostExtra
						end
					end)
				end
				if os.clock() < boostUntil then
					speed += boostExtra
				end
			end
			slide(root, character, direction * (math.max(speed - walk, 0) * dt), Config.BwSpeedWall)
			root.AssemblyLinearVelocity = Vector3.new(direction.X * walk, root.AssemblyLinearVelocity.Y, direction.Z * walk)
			BW.state.speedFrames = (BW.state.speedFrames or 0) + 1
			if Config.BwSpeedJump and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed) and (Config.BwSpeedAlwaysJump or enemyNear(20)) then
				life:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)
		undo(function()
			connection:Disconnect()
		end)
	end)
	-- Fly: gravity is cancelled by holding the root's vertical velocity (Space up, Left Shift down). The server
	-- counts time off the ground; "TP Down" touches the ground under you every 1.7 s and comes straight back.
	local FLY_AIR_TIME = 1.7
	feature("BwFly", "Fly", function(undo, entry)
		undo(function()
			-- Pop Balloons: flying on balloons leaves them inflated, so they are let go when Fly stops
			if Config.BwFlyPopBalloons == false then
				return
			end
			local character = me.Character
			local count = character and tonumber(character:GetAttribute("InflatedBalloons")) or 0
			local balloons = Game.controller("BalloonController")
			if count > 0 and balloons and type(balloons.deflateBalloon) == "function" then
				for _ = 1, count do
					pcall(balloons.deflateBalloon, balloons)
				end
				setthreadidentity(8)
				BW.state.balloonsPopped = (BW.state.balloonsPopped or 0) + count
			end
		end)
		flying = true
		local airSince, parked, parkedUntil = os.clock(), nil, 0
		BW.flyVertical = 0 -- test driver: -1..1
		-- Show Progressbar: counts down to the next touch of the ground
		local barGui = Instance.new("ScreenGui")
		barGui.Name, barGui.IgnoreGuiInset, barGui.ResetOnSpawn = "PotentFlyBar", true, false
		local barBack = Instance.new("Frame")
		barBack.AnchorPoint, barBack.Position, barBack.Size, barBack.BorderSizePixel = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 56), UDim2.fromOffset(140, 6), 0
		barBack.BackgroundColor3 = Color3.fromRGB(22, 33, 42)
		local barFill = Instance.new("Frame")
		barFill.BorderSizePixel, barFill.BackgroundColor3 = 0, Color3.fromRGB(242, 179, 61)
		barFill.Parent = barBack
		barBack.Parent = barGui
		barGui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
		undo(barGui)
		undo(runService.RenderStepped:Connect(function()
			local left = math.clamp(1 - (os.clock() - airSince) / FLY_AIR_TIME, 0, 1)
			barBack.Visible = Config.BwFlyBar ~= false and Config.BwFlyTpDown == true and left < 1
			barFill.Size = UDim2.fromScale(left, 1)
			BW.state.flyBar = barBack.Visible and left or nil
		end))
		undo(function()
			flying = false
			BW.flyVertical = 0
		end)
		local connection = runService.PreSimulation:Connect(function(dt)
			local character, root, life = body()
			if not root or not owned(root) then
				return
			end
			local now = os.clock()
			if life.FloorMaterial ~= Enum.Material.Air then
				airSince = now
			end
			local up = (inputService:IsKeyDown(Enum.KeyCode.Space) and not inputService:GetFocusedTextBox()) and 1 or 0
			local down = (inputService:IsKeyDown(Enum.KeyCode.LeftShift) and not inputService:GetFocusedTextBox()) and -1 or 0
			local vertical = math.clamp(up + down + (BW.flyVertical or 0), -1, 1) * (tonumber(Config.BwFlyVertical) or 50)
			local direction = moveDirection(life)
			if parked then
				if now >= parkedUntil then
					root.CFrame = CFrame.lookAlong(Vector3.new(root.Position.X, parked, root.Position.Z), root.CFrame.LookVector)
					parked, airSince = nil, now
				else
					vertical = 0
				end
			elseif Config.BwFlyTpDown and now - airSince > FLY_AIR_TIME then
				moveParams.FilterDescendantsInstances = { character, workspace.CurrentCamera }
				local ground = workspace:Raycast(root.Position, Vector3.new(0, -1000, 0), moveParams)
				if ground then
					local standing = life.HipHeight + root.Size.Y * 0.5 + (life.RigType == Enum.HumanoidRigType.R6 and 2 or 0)
					parked, parkedUntil = root.Position.Y, now + 0.11
					root.CFrame = CFrame.lookAlong(Vector3.new(root.Position.X, ground.Position.Y + standing, root.Position.Z), root.CFrame.LookVector)
					BW.state.flyTouches = (BW.state.flyTouches or 0) + 1
					vertical = 0
				end
			end
			local speed = tonumber(Config.BwFlySpeed) or 23
			if BW.steer and life.MoveDirection == Vector3.zero then
				-- Test driver: no key is held, so the humanoid brakes any sideways velocity (2 studs a second was all
				-- that was left). The whole step is slid instead.
				slide(root, character, direction * (speed * dt), Config.BwFlyWall)
				root.AssemblyLinearVelocity = Vector3.new(0, -0.02 + vertical, 0)
			else
				slide(root, character, direction * (math.max(speed - 20, 0) * dt), Config.BwFlyWall)
				root.AssemblyLinearVelocity = Vector3.new(direction.X * 20, -0.02 + vertical, direction.Z * 20)
			end
			BW.state.flyFrames = (BW.state.flyFrames or 0) + 1
		end)
		undo(function()
			connection:Disconnect()
		end)
	end)

	-- ── Blatant: FastBreak ──
	-- The block breaker waits `cooldown` between hits (0.3 s normally): it is set to the chosen time while you
	-- are on a block that is allowed, and back to 0.3 otherwise.
	feature("BwFastBreak", "FastBreak", function(undo, entry)
		local controller = assert(Game.controller("BlockBreakController"), "no BlockBreakController")
		local breaker
		undo(function()
			if breaker then
				pcall(breaker.setCooldown, breaker, 0.3)
			end
		end)
		task.spawn(function()
			local last
			-- The breaker only exists in a match: in the lobby this waits instead of failing (a failure would
			-- switch the feature off and the saved setting would stay off in the match).
			while entry.on and B.alive and not (controller.blockBreaker and type(controller.blockBreaker.setCooldown) == "function") do
				task.wait(1)
			end
			breaker = controller.blockBreaker
			while entry.on and B.alive do
				local wanted = tonumber(Config.BwFastBreakSpeed) or 0.25
				if Config.BwFastBreakBed or Config.BwFastBreakHive or Config.BwFastBreakUseList then
					local ok, info = pcall(function()
						return breaker.clientManager:getBlockSelector():getMouseInfo(1)
					end)
					local block = ok and info and info.target and info.target.blockInstance
					local name = block and block.Name
					if (Config.BwFastBreakBed and name == "bed") or (Config.BwFastBreakHive and name == "beehive") then
						wanted = 0.3
					end
					if name and Config.BwFastBreakUseList then
						for word in tostring(Config.BwFastBreakList or ""):gmatch("[^,%s]+") do
							local match = word:find("iron", 1, true) and "iron_ore_mesh_block" or word
							if name == match or name:find(match, 1, true) then
								wanted = 0.3
								break
							end
						end
					end
				end
				if wanted ~= last then
					last = wanted
					breaker:setCooldown(wanted)
				end
				task.wait(0.05)
			end
		end)
	end)

	-- ── Blatant: CannonSpeed ──
	-- The launch speed of a cannon ride is a number constant inside CannonHandController.launchSelf (200).
	feature("BwCannon", "CannonSpeed", function(undo, entry)
		local controller = assert(Game.controller("CannonHandController"), "no CannonHandController")
		local class = getmetatable(controller)
		local launch = class and type(class.__index) == "table" and rawget(class.__index, "launchSelf") or controller.launchSelf
		assert(type(launch) == "function" and islclosure(launch), "launchSelf cannot be edited here")
		local slot, legit
		for index, value in pairs(debug.getconstants(launch)) do
			if type(value) == "number" and value > 0 then
				slot, legit = index, value
				break
			end
		end
		assert(slot, "no launch speed found in launchSelf")
		BW.state.cannonLegit = legit
		undo(function()
			debug.setconstant(launch, slot, legit)
		end)
		task.spawn(function()
			while entry.on and B.alive do
				local wanted = tonumber(Config.BwCannonSpeed) or 200
				if debug.getconstant(launch, slot) ~= wanted then
					debug.setconstant(launch, slot, wanted)
				end
				task.wait(0.2)
			end
		end)
	end)

	-- ── Blatant: AntiVoidFlag ──
	-- When the server pulls you back it takes over your character (you stop being its network owner). If that
	-- happens over the void you fall with no control. This asks for a seat weld through the snowball rider's own
	-- seat signal, which hands the character back; once it is yours again you are put on the nearest block edge.
	feature("BwAntiVoidFlag", "AntiVoidFlag", function(undo, entry)
		assert(type(replicatesignal) == "function", "this executor cannot replicate signals")
		local seat = replicatedStorage.Assets.Effects.snowball_rider.Handle.Seat
		local held = false
		undo(function()
			if held then
				pcall(replicatesignal, seat.RemoteDestroySeatWeld)
			end
		end)
		local down = Vector3.new(0, -1000, 0)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		local function nearestGround(from)
			local best, bestGap
			for _, side in ipairs({ Vector3.xAxis, Vector3.zAxis, -Vector3.xAxis, -Vector3.zAxis }) do
				for reach = 1, 18 do
					local hit = workspace:Raycast(from + Vector3.new(0, 500, 0) + side * reach, down, params)
					if hit then
						local gap = (Vector3.new(from.X, 0, from.Z) - Vector3.new(hit.Position.X, 0, hit.Position.Z)).Magnitude
						if not bestGap or gap < bestGap then
							best, bestGap = hit.Position, gap
						end
						break
					end
				end
			end
			return best
		end
		task.spawn(function()
			while entry.on and B.alive do
				local _, root, life = body()
				local map = workspace:FindFirstChild("Map")
				if root and map then
					params.FilterDescendantsInstances = { map }
					local mine = owned(root)
					if not mine and not workspace:Raycast(root.Position, down, params) then
						root.AssemblyLinearVelocity = Vector3.zero
						life:ChangeState(Enum.HumanoidStateType.Jumping)
						if pcall(replicatesignal, seat.RemoteCreateSeatWeld, life) then
							held = true
							BW.state.voidFlags = (BW.state.voidFlags or 0) + 1
						end
					elseif held and mine then
						local ground = nearestGround(root.Position)
						if ground then
							root.AssemblyLinearVelocity = Vector3.new(0, 2.5, 0)
							root.CFrame = CFrame.lookAlong(ground + Vector3.new(0, 2.5, 0), root.CFrame.LookVector)
							BW.state.voidSaves = (BW.state.voidSaves or 0) + 1
							log("AntiVoidFlag: back on the map")
						end
						pcall(replicatesignal, seat.RemoteDestroySeatWeld)
						held = false
					end
				end
				task.wait()
			end
		end)
	end)

	-- ── Blatant: AntiFall ──
	-- Teleport: the last place you stood on the map is remembered; when you are falling with no map under you
	-- and have dropped below it, you are put back there (after 0.2 s, as theirs waits). Collide / Velocity: an
	-- unseen plane under the map's lowest block that you land on / that throws you back up.
	feature("BwAntiFall", "AntiFall", function(undo, entry)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		local plane
		undo(function()
			if plane then
				plane:Destroy()
			end
		end)
		local safe, fallingSince
		local seat, seated = nil, false
		local holding, ghost = false, nil
		local carryUntil
		undo(function()
			if holding and type(setfflag) == "function" then
				pcall(setfflag, "PhysicsSenderMaxBandwidthBps", "38760")
				pcall(setfflag, "S2PhysicsSenderRate", "15")
			end
			if ghost then
				ghost:Destroy()
			end
		end)
		local down = Vector3.new(0, -1000, 0)
		local connection = runService.PreSimulation:Connect(function()
			local _, root, life = body()
			local map = workspace:FindFirstChild("Map")
			if not root or not map or flying then
				fallingSince = nil
				return
			end
			params.FilterDescendantsInstances = { map }
			local mode = Config.BwAntiFallMode
			if mode == "Collide" or mode == "Velocity" or mode == "Normal" then
				if not (plane and plane.Parent) then
					local low = math.huge
					for _, part in ipairs(map:GetDescendants()) do
						if part:IsA("BasePart") and part.CanCollide then
							low = math.min(low, part.Position.Y - part.Size.Y / 2)
						end
					end
					plane = Instance.new("Part")
					plane.Name = "PotentAntiFall"
					plane.Anchored, plane.Size, plane.Transparency = true, Vector3.new(2048, 1, 2048), 1
					plane.Position = Vector3.new(root.Position.X, low - 2, root.Position.Z)
					plane.Parent = workspace
				end
				plane.CanCollide = mode == "Collide"
				plane.Position = Vector3.new(root.Position.X, plane.Position.Y, root.Position.Z)
				-- how the plane looks: hidden, or a material in your colour
				local look = Config.BwAntiFallMaterial
				local material = look and look ~= "Hidden" and Enum.Material[look] or nil
				plane.Transparency = material and 0.5 or 1
				if material then
					plane.Material = material
					plane.Color = Color3.fromHSV(tonumber(Config.BwAntiFallHue) or 0.55, tonumber(Config.BwAntiFallSat) or 0.8, tonumber(Config.BwAntiFallVal) or 1)
				end
				if mode == "Normal" then
					-- the last block you stood on is remembered; touching the plane carries you back to it
					local under = workspace:Raycast(root.Position, down, params)
					if life.FloorMaterial ~= Enum.Material.Air and under and not carryUntil then
						safe = root.CFrame
					elseif safe and not carryUntil and root.Position.Y < plane.Position.Y + 6 then
						carryUntil = os.clock() + 5
					end
					if carryUntil and safe and owned(root) then
						-- up first, then across: the way back must not run into the side of the island
						local goal = safe.Position + Vector3.new(0, 4, 0)
						local gap = goal - root.Position
						local flat = Vector3.new(gap.X, 0, gap.Z)
						if (flat.Magnitude < 3 and math.abs(gap.Y) < 6) or os.clock() > carryUntil then
							if flat.Magnitude < 12 then
								root.CFrame = safe + Vector3.new(0, 1, 0)
								BW.state.antiFalls = (BW.state.antiFalls or 0) + 1
							end
							root.AssemblyLinearVelocity = Vector3.zero
							carryUntil = nil
						elseif gap.Y > 2 then
							root.AssemblyLinearVelocity = Vector3.new(0, math.min(gap.Y * 6 + 20, 90), 0)
						else
							root.AssemblyLinearVelocity = flat.Unit * math.min(flat.Magnitude * 6 + 10, 70) + Vector3.new(0, gap.Y * 6, 0)
						end
					end
				end
				if mode == "Velocity" and root.Position.Y < plane.Position.Y + 6 and root.AssemblyLinearVelocity.Y < 0 then
					root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 100, root.AssemblyLinearVelocity.Z)
					BW.state.antiFalls = (BW.state.antiFalls or 0) + 1
				end
				return
			elseif plane then
				plane:Destroy()
				plane = nil
			end
			local below = workspace:Raycast(root.Position, down, params)
			if life.FloorMaterial ~= Enum.Material.Air and below then
				safe, fallingSince = root.CFrame, nil
				return
			end
			if below or not safe or root.Position.Y > safe.Position.Y - 4 then
				fallingSince = nil
				return
			end
			fallingSince = fallingSince or os.clock()
			if mode == "Desync" and type(setfflag) == "function" and not holding and owned(root) then
				-- the fall is never sent: my position updates stop, I am put back on safe ground, then they start again
				holding = true
				fallingSince = nil
				local seenAt = root.CFrame
				pcall(setfflag, "PhysicsSenderMaxBandwidthBps", "0")
				pcall(setfflag, "S2PhysicsSenderRate", "0")
				if Config.BwAntiFallShow ~= false then
					ghost = Instance.new("Part")
					ghost.Name, ghost.Anchored, ghost.CanCollide, ghost.CanQuery, ghost.CanTouch = "PotentDesync", true, false, false, false
					ghost.Size, ghost.Material, ghost.Transparency = Vector3.new(4, 5, 2), Enum.Material.ForceField, 0.3
					ghost.Color = Color3.fromHSV(tonumber(Config.BwAntiFallShowHue) or 0, tonumber(Config.BwAntiFallShowSat) or 0.8, tonumber(Config.BwAntiFallShowVal) or 1)
					ghost.CFrame = safe
					ghost.Parent = workspace
				end
				root.CFrame = safe
				root.AssemblyLinearVelocity = Vector3.zero
				BW.state.antiFalls = (BW.state.antiFalls or 0) + 1
				BW.state.antiFallDesync = tostring(seenAt.Position)
				task.delay(0.35, function()
					pcall(setfflag, "PhysicsSenderMaxBandwidthBps", "38760")
					pcall(setfflag, "S2PhysicsSenderRate", "15")
					task.wait(0.4)
					if ghost then
						ghost:Destroy()
						ghost = nil
					end
					holding = false
				end)
				return
			end
			if holding then
				return
			end
			-- Work on flag (ported from CatVape 19f6dfc67b on 2026-12-19, untested: needs the server to have
			-- taken my character over). While I do not own my root, the game's snowball-rider seat is welded
			-- to me through its own signal, which hands the character back; once I own it again I am put on the
			-- safe spot and the weld is removed.
			if seated and owned(root) then
				root.CFrame = safe
				root.AssemblyLinearVelocity = Vector3.zero
				pcall(replicatesignal, seat.RemoteDestroySeatWeld)
				seated, fallingSince = false, nil
				BW.state.antiFalls = (BW.state.antiFalls or 0) + 1
				BW.state.antiFallFlagSaves = (BW.state.antiFallFlagSaves or 0) + 1
				return
			end
			if not owned(root) and Config.BwAntiFallWorkOnFlag and type(replicatesignal) == "function" then
				if not seat or not seat.Parent then
					local ok, found = pcall(function()
						return replicatedStorage.Assets.Effects.snowball_rider.Handle.Seat
					end)
					seat = ok and found or nil
					if seat then
						root.AssemblyLinearVelocity = Vector3.zero
						life:ChangeState(Enum.HumanoidStateType.Jumping)
						if pcall(replicatesignal, seat.RemoteCreateSeatWeld, life) then
							seated = true
						end
					end
				end
				return
			end
			if os.clock() - fallingSince >= 0.2 and owned(root) then
				root.CFrame = safe
				root.AssemblyLinearVelocity = Vector3.zero
				fallingSince = nil
				BW.state.antiFalls = (BW.state.antiFalls or 0) + 1
				log("AntiFall: put back on the last safe spot")
			end
		end)
		undo(function()
			connection:Disconnect()
			if seated and seat and type(replicatesignal) == "function" then
				pcall(replicatesignal, seat.RemoteDestroySeatWeld)
			end
		end)
	end)

	-- ── Blatant: HighJump ──
	-- A bigger jump while Space is held on the ground (or one jump and off, with Auto disable).
	local function highJump(still)
		local _, root, life = body()
		if not root then
			return
		end
		local power, mode = tonumber(Config.BwHighJumpVelocity) or 50, Config.BwHighJumpMode
		BW.state.highJumps = (BW.state.highJumps or 0) + 1
		if mode == "Velocity" then
			life:ChangeState(Enum.HumanoidStateType.Jumping)
			local velocity = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, power, velocity.Z)
		elseif mode == "Impulse" then
			life:ChangeState(Enum.HumanoidStateType.Jumping)
			task.defer(function()
				if root.Parent then
					root:ApplyImpulse(Vector3.new(0, (power - root.AssemblyLinearVelocity.Y) * root.AssemblyMass, 0))
				end
			end)
		else
			-- CFrame: lifted over a few frames along the arc a jump of that speed would take. Instant: all at once.
			local rise = math.max(power - life.JumpHeight, 0)
			repeat
				root.CFrame += Vector3.new(0, rise * 0.016, 0)
				rise -= workspace.Gravity * 0.016
				if mode == "CFrame" then
					task.wait()
				end
			until rise <= 0 or not root.Parent or not still()
		end
	end
	feature("BwHighJump", "HighJump", function(undo, entry)
		if Config.BwHighJumpOnce then
			task.spawn(highJump, function()
				return true
			end)
			task.defer(function()
				Config.BwHighJump = false
			end)
			return
		end
		local busy, last = false, 0
		local connection = runService.RenderStepped:Connect(function()
			local _, root, life = body()
			if busy or not root then
				return
			end
			if tick() - last > 0.2 and life.FloorMaterial ~= Enum.Material.Air and not inputService:GetFocusedTextBox() and inputService:IsKeyDown(Enum.KeyCode.Space) then
				busy, last = true, tick()
				task.spawn(function()
					highJump(function()
						return entry.on
					end)
					busy = false
				end)
			end
		end)
		undo(function()
			connection:Disconnect()
		end)
	end)

	-- ── Blatant: InfiniteJump ──
	-- Every jump press jumps again in the air ("Jump"), or every second press gives one jump's worth of upward
	-- speed ("Velocity"). TP down is the same ground touch Fly uses.
	feature("BwInfJump", "InfiniteJump", function(undo, entry)
		local presses = 0
		local connection = inputService.JumpRequest:Connect(function()
			local _, root, life = body()
			if not root then
				presses = 0
				return
			end
			presses += 1
			if Config.BwInfJumpMode == "Velocity" then
				if presses > 1 then
					local velocity = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(velocity.X, math.sqrt(2 * workspace.Gravity * life.JumpHeight), velocity.Z)
					presses = 0
					BW.state.airJumps = (BW.state.airJumps or 0) + 1
				end
			else
				life:ChangeState(Enum.HumanoidStateType.Jumping)
				BW.state.airJumps = (BW.state.airJumps or 0) + 1
			end
		end)
		undo(function()
			connection:Disconnect()
		end)
		task.spawn(function()
			local airSince = os.clock()
			while entry.on and B.alive do
				local character, root, life = body()
				if root and life.FloorMaterial ~= Enum.Material.Air then
					airSince = os.clock()
				end
				if root and Config.BwInfJumpTpDown and os.clock() - airSince > FLY_AIR_TIME then
					moveParams.FilterDescendantsInstances = { character, workspace.CurrentCamera }
					local ground = workspace:Raycast(root.Position, Vector3.new(0, -1000, 0), moveParams)
					if ground then
						local height = root.Position.Y
						local standing = life.HipHeight + root.Size.Y * 0.5 + (life.RigType == Enum.HumanoidRigType.R6 and 2 or 0)
						root.CFrame = CFrame.lookAlong(Vector3.new(root.Position.X, ground.Position.Y + standing, root.Position.Z), root.CFrame.LookVector)
						task.wait(0.1)
						if entry.on and root.Parent then
							root.CFrame = CFrame.lookAlong(Vector3.new(root.Position.X, height, root.Position.Z), root.CFrame.LookVector)
						end
						airSince = os.clock()
					end
				end
				task.wait(0.1)
			end
		end)
	end)

	-- ── Blatant: HitBoxes ──
	-- Sword: the swing checks a region in front of you whose reach is the constant 3.8 inside
	-- SwordController.swingSwordInRegion; it becomes Expand / 3. Player: a bigger, non-solid part welded to every
	-- enemy's root, which the game's own sword ray then hits.
	feature("BwHitBoxes", "HitBoxes", function(undo, entry)
		if Config.BwHitBoxesMode ~= "Player" then
			local sword = assert(Game.controller("SwordController"), "no SwordController")
			local swing = sword.swingSwordInRegion
			assert(type(swing) == "function" and islclosure(swing), "swingSwordInRegion cannot be edited here")
			local slot
			for index, value in pairs(debug.getconstants(swing)) do
				if value == 3.8 then
					slot = index
					break
				end
			end
			assert(slot, "the swing range (3.8) is no longer in swingSwordInRegion")
			undo(function()
				debug.setconstant(swing, slot, 3.8)
			end)
			task.spawn(function()
				while entry.on and B.alive and Config.BwHitBoxesMode ~= "Player" do
					local wanted = (tonumber(Config.BwHitBoxesExpand) or 14.4) / 3
					if debug.getconstant(swing, slot) ~= wanted then
						debug.setconstant(swing, slot, wanted)
					end
					task.wait(0.2)
				end
				if entry.on then
					-- The mode was changed while on: start again in the new mode.
					Config.BwHitBoxes = false
					task.delay(0.4, function()
						Config.BwHitBoxes = true
					end)
				end
			end)
			return
		end
		local boxes = {}
		undo(function()
			for _, box in pairs(boxes) do
				box:Destroy()
			end
		end)
		task.spawn(function()
			while entry.on and B.alive and Config.BwHitBoxesMode == "Player" do
				local size = Vector3.new(3, 6, 3) + Vector3.one * ((tonumber(Config.BwHitBoxesExpand) or 14.4) * 0.2)
				local show = Config.BwHitBoxesShow == true
				for _, target in ipairs((targets(5000, false))) do
					local box = boxes[target.model]
					if not (box and box.Parent) then
						box = Instance.new("Part")
						box.Name = "HitBox"
						box.CanCollide, box.CanTouch, box.Massless, box.CastShadow, box.Archivable = false, false, true, false, false
						box.Material = Enum.Material.SmoothPlastic
						box.Color = Color3.fromRGB(255, 60, 60)
						box.CFrame = target.part.CFrame
						local weld = Instance.new("WeldConstraint")
						weld.Part0, weld.Part1 = target.part, box
						weld.Parent = box
						box.Parent = target.model
						boxes[target.model] = box
					end
					box.Size = size
					box.Transparency = show and 0.75 or 1
				end
				for model, box in pairs(boxes) do
					local life = model:FindFirstChildOfClass("Humanoid")
					if not model.Parent or not box.Parent or (life and life.Health <= 0) then
						box:Destroy()
						boxes[model] = nil
					end
				end
				task.wait(0.25)
			end
			if entry.on then
				Config.BwHitBoxes = false
				task.delay(0.4, function()
					Config.BwHitBoxes = true
				end)
			end
		end)
	end)

	-- ── Blatant: Spider ──
	-- Walking into a wall carries you up it: a short ray along your walking direction finds an upright surface,
	-- and your upward speed is held while it is there. "Part" instead keeps an unseen ladder in front of you.
	feature("BwSpider", "Spider", function(undo, entry)
		local truss
		local climbing = false
		local params = RaycastParams.new()
		params.RespectCanCollide = true
		undo(function()
			if truss then
				truss:Destroy()
			end
		end)
		local connection = runService.PreSimulation:Connect(function(dt)
			local character, root, life = body()
			if not root then
				return
			end
			local mode = Config.BwSpiderMode
			if mode == "Part" then
				if not (truss and truss.Parent) then
					truss = Instance.new("TrussPart")
					truss.Size, truss.Transparency, truss.Anchored = Vector3.new(2, 2, 2), 1, true
					truss.Parent = workspace.CurrentCamera
				end
			elseif truss then
				truss:Destroy()
				truss = nil
			end
			local direction = moveDirection(life)
			if not truss and direction == Vector3.zero then
				if climbing then
					local velocity = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
					climbing = false
				end
				return
			end
			local ignore = { character, workspace.CurrentCamera }
			for _, player in ipairs(players:GetPlayers()) do
				if player.Character then
					table.insert(ignore, player.Character)
				end
			end
			params.FilterDescendantsInstances = ignore
			local feet = root.Position - Vector3.new(0, life.HipHeight - 0.5, 0)
			if truss then
				local hit = workspace:Raycast(feet, root.CFrame.LookVector * 2, params)
				truss.Position = hit and (hit.Position - hit.Normal * 0.9) or Vector3.zero
				return
			end
			local hit = workspace:Raycast(feet, direction * 2.5, params)
			local velocity = root.AssemblyLinearVelocity
			if climbing and not hit then
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
			end
			climbing = hit ~= nil and hit.Normal.Y == 0
			if not climbing then
				return
			end
			BW.state.spiderFrames = (BW.state.spiderFrames or 0) + 1
			if Config.BwSpiderClimb then
				life:ChangeState(Enum.HumanoidStateType.Climbing)
			end
			local speed = tonumber(Config.BwSpiderSpeed) or 30
			if mode == "CFrame" then
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
				root.CFrame += Vector3.new(0, speed * dt, 0)
			elseif mode == "Impulse" then
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
				root:ApplyImpulse(Vector3.new(0, speed * root.AssemblyMass, 0))
			else
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, speed, velocity.Z)
			end
		end)
		undo(function()
			connection:Disconnect()
		end)
	end)

	-- ── Blatant: NoFall ──
	-- Fall damage is worked out on your own client (the fall-damage controller listens to your humanoid's state
	-- changes) and reported with the GroundHit remote. Blatant mode switches those listeners off, and during a
	-- long fall it "lands" you in mid-air for one frame (state Landed, speed back the next frame) and reports
	-- that small landing itself, so the fall the server knows about never grows.
	feature("BwNoFall", "NoFall", function(undo, entry)
		local groundHit = assert(Game.remotes(), "no remotes"):Get("GroundHit")
		local frozen = {}
		local function freeze(life)
			for _, connection in ipairs(getconnections(life.StateChanged)) do
				local source = type(connection.Function) == "function" and debug.info(connection.Function, "s") or nil
				if connection.Enabled ~= false and source and source:find("fall-damage-controller", 1, true) then
					connection:Disable()
					table.insert(frozen, connection)
				end
			end
		end
		local function thaw()
			for _, connection in ipairs(frozen) do
				pcall(connection.Enable, connection)
			end
			table.clear(frozen)
		end
		undo(thaw)
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		local down = Vector3.new(0, -500, 0)
		--- Legit: the item is put in hand, thrown straight down, and the old item comes back.
		local function throw(item, name, speed, switchTime)
			local client = Game.remotes()
			local before = hand()
			local _, root = body()
			if not root then
				return
			end
			if before ~= item.tool then
				pcall(function()
					client:Get("SetInvItem"):CallServerAsync({ hand = item.tool })
				end)
				setthreadidentity(8)
				if Config.BwNoFallLegitSwitch ~= false then
					BW.selectOnHotbar(item.tool)
				end
				task.wait(switchTime)
			end
			_, root = body()
			if not (entry.on and root and Config.BwNoFallMode == "Legit") then
				return
			end
			pcall(function()
				client:Get("ProjectileFire"):CallServerAsync(item.tool, name, name, root.Position, root.Position, Vector3.new(0, -speed, 0), Game.idUtil().generateId(8), { shotId = Game.idUtil().generateId(8), drawDurationSec = 1 }, workspace:GetServerTimeNow() - 0.045)
			end)
			setthreadidentity(8)
			BW.state.noFallThrows = (BW.state.noFallThrows or 0) + 1
			BW.state.noFallLast = name
			if Config.BwNoFallBack ~= false and before and before ~= item.tool and before.Parent then
				task.wait(between("BwNoFallBackLow", "BwNoFallBackHigh"))
				if entry.on and Config.BwNoFallMode == "Legit" then
					pcall(function()
						client:Get("SetInvItem"):CallServerAsync({ hand = before })
					end)
					setthreadidentity(8)
					if Config.BwNoFallLegitSwitch ~= false then
						BW.selectOnHotbar(before)
					end
				end
			end
		end
		local seen, mode
		local lastSpeed, lastSent, busy = 0, 0, false
		local lastY, final = nil, false
		local peak, thrown = nil, false
		local connection = runService.PostSimulation:Connect(function(step)
			local character, root, life = body()
			if not root or busy then
				lastSpeed, lastY, final, peak, thrown = 0, nil, false, nil, false
				return
			end
			local wanted = Config.BwNoFallMode == "Legit" and "Legit" or "Blatant"
			if wanted ~= mode or life ~= seen then
				mode, seen = wanted, life
				thaw()
				if wanted == "Blatant" then
					task.delay(0.5, function()
						if entry.on and life.Parent and mode == "Blatant" then
							freeze(life)
						end
					end)
				end
			end
			if life.FloorMaterial ~= Enum.Material.Air then
				lastSpeed, lastY, final, peak, thrown = 0, nil, false, nil, false
				return
			end
			local velocity = root.AssemblyLinearVelocity
			local position = root.Position
			local stand = life.HipHeight + root.Size.Y * 0.5
			rayParams.FilterDescendantsInstances = { character }
			if mode == "Legit" then
				-- the fall is counted from its highest point (also the part still to come while going up)
				local gravity = workspace.Gravity
				local rising = math.max(velocity.Y, 0)
				peak = math.max(peak or position.Y, position.Y + rising * rising / (2 * gravity))
				if thrown or velocity.Y >= 0 then
					return
				end
				local hit = workspace:Raycast(position, down, rayParams)
				if not hit then
					return
				end
				local groundY = hit.Position.Y
				if peak - (groundY + stand) - 21.5 < (tonumber(Config.BwNoFallTrigger) or 10) then
					return
				end
				local drop = math.max(position.Y - stand - groundY, 0)
				local impact = math.sqrt(velocity.Y * velocity.Y + 2 * gravity * drop)
				local ping = me:GetNetworkPing()
				local height = position.Y - groundY
				local metas = Game.projectileMeta() or {}
				local held = hand()
				for _, name in ipairs({ "fireball", "telepearl" }) do
					local allowed = (name == "fireball" and Config.BwNoFallFireball ~= false) or (name == "telepearl" and Config.BwNoFallPearl ~= false)
					local item = allowed and BW.carried(name) or nil
					local meta = metas[name]
					if item and item.tool and meta and type(meta.launchVelocity) == "number" and meta.launchVelocity > 0 then
						local speed, pull = meta.launchVelocity, meta.gravitationalAcceleration or 0
						local flight = pull > 0 and (math.sqrt(speed * speed + 2 * pull * height) - speed) / pull or height / speed
						local switchTime = held == item.tool and 0 or math.max(0.04, ping)
						local spare = (velocity.Y + impact) / gravity - (switchTime + ping + flight)
						if spare >= 0 then
							if spare <= step * 2 + (name == "fireball" and 0.05 or 0.15) then
								thrown = true
								task.spawn(throw, item, name, speed, switchTime)
							end
							break
						end
					end
				end
				return
			end
			-- Blatant. Fall Damage > 0: the last reset happens at the exact height that still costs that much.
			local keepLine
			local keep = tonumber(Config.BwNoFallDamage) or 0
			if keep > 0 and velocity.Y < -5 then
				local hit = workspace:Raycast(position, down, rayParams)
				if hit then
					keepLine = hit.Position.Y + stand + 21.5 + keep - math.max(-velocity.Y, 0) * (me:GetNetworkPing() * 2 + 0.08)
				end
			end
			local crossing = keepLine ~= nil and lastY ~= nil and lastY > keepLine and position.Y <= keepLine
			local normal = lastSpeed < -45 and (not keepLine or position.Y > keepLine)
			lastY = position.Y
			if not final and (crossing or normal) then
				final = crossing
				busy = true
				root.AssemblyLinearVelocity = Vector3.new(0, 2.5, 0)
				life:ChangeState(Enum.HumanoidStateType.Landed)
				runService.PreRender:Wait()
				busy = false
				if entry.on and root.Parent then
					root.AssemblyLinearVelocity = velocity
					local now = os.clock()
					if now - lastSent >= 0.1 then
						lastSent = now
						groundHit:SendToServer(nil, Vector3.new(0, lastSpeed, 0), workspace:GetServerTimeNow())
						BW.state.fallResets = (BW.state.fallResets or 0) + 1
					end
				end
			end
			lastSpeed = velocity.Y
		end)
		undo(function()
			connection:Disconnect()
		end)
	end)

	-- ── Utility: Scaffold ──
	-- Blocks live on a 3-stud grid in the game's block engine: getBlockPosition(world) gives the cell,
	-- getStore():getBlockAt(cell) what is in it. Each frame the cells under your feet and ahead of you (Expand)
	-- are filled through the game's own block placer (blockPlacer.blockType = item, placeBlock(cell)), no faster
	-- than the game's place rate. Tower: holding Space puts a block under you and lifts you.
	function Game.blockEngine()
		return cached("BlockEngine", function()
			return gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["block-engine"].out).BlockEngine
		end)
	end
	local function blockItem(needHeld, banned)
		local tool, meta, kind = hand()
		local function barred(name)
			local lower = tostring(name):lower()
			for word in tostring(banned or ""):lower():gmatch("[^,%s]+") do
				if lower == word or lower:find(word, 1, true) then
					return true
				end
			end
			return false
		end
		if kind == "block" and tool and not barred(tool.Name) then
			return tool.Name
		end
		if needHeld then
			return nil
		end
		local store = Game.store()
		local state = store and store:getState()
		local inventory = state and state.Inventory and state.Inventory.observedInventory
		local items, metas = inventory and inventory.inventory and inventory.inventory.items, Game.items()
		local other
		for _, item in ipairs(items or {}) do
			if barred(item.itemType) then
				continue
			end
			if tostring(item.itemType):find("wool", 1, true) then
				return item.itemType
			end
			if not other and metas and metas[item.itemType] and metas[item.itemType].block then
				other = item.itemType
			end
		end
		return other
	end
	BW.blockItem = blockItem
	--- Place `itemType` in the cell that holds the world point. True when the game's placer was called.
	function BW.placeAt(point, itemType)
		local placement = Game.controller("BlockPlacementController")
		local engine = Game.blockEngine()
		-- The controller only has a placer while a block is in your hand, so this keeps one of its own (the
		-- game's BlockPlacer class on the same engine).
		local placer = engine and cached("BlockPlacer", function()
			local class = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["block-engine"].out.client.placement["block-placer"]).BlockPlacer
			return class.new(engine, "wool_white")
		end)
		if not (placer and engine) or (placement and placement.disabled) then
			return false
		end
		local cell = engine:getBlockPosition(point)
		if engine:getStore():getBlockAt(cell) then
			return false
		end
		placer.blockType = itemType
		task.spawn(placer.placeBlock, placer, cell)
		BW.state.blocksPlaced = (BW.state.blocksPlaced or 0) + 1
		return true
	end
	feature("BwScaffold", "Scaffold", function(undo, entry)
		local jumpOff
		undo(function()
			if jumpOff then
				pcall(function()
					jumpOff:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
				end)
			end
		end)
		local nextAt = 0
		local towerCell, towerAt = nil, 0
		-- Visual: an outlined box on the cell the next block goes into. Block Count: how many of that block are left.
		local preview = Instance.new("Part")
		preview.Name, preview.Anchored, preview.CanCollide, preview.CanQuery, preview.CanTouch = "PotentScaffold", true, false, false, false
		preview.Size, preview.Transparency = Vector3.new(3, 3, 3), 1
		local outline = Instance.new("SelectionBox")
		outline.Adornee, outline.LineThickness, outline.SurfaceTransparency = preview, 0.05, 0.85
		outline.Parent = preview
		undo(preview)
		local hud = Instance.new("ScreenGui")
		hud.Name, hud.ResetOnSpawn, hud.IgnoreGuiInset = "PotentScaffoldCount", false, true
		local count = Instance.new("TextLabel")
		count.AnchorPoint, count.Size, count.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromOffset(160, 20), 1
		count.Font, count.TextSize, count.TextColor3, count.TextStrokeTransparency = Enum.Font.GothamBold, 16, Color3.new(1, 1, 1), 0.4
		count.Parent = hud
		hud.Parent = (gethui and gethui()) or game:GetService("CoreGui")
		undo(hud)
		local function draw(item, feet, direction)
			local engine = Game.blockEngine()
			if Config.BwScaffoldVisual and item and engine then
				local cell = engine:getBlockPosition(feet + direction * 3)
				preview.Position = Vector3.new(cell.X * 3, cell.Y * 3, cell.Z * 3)
				local colour = Color3.fromHSV(tonumber(Config.BwScaffoldHue) or 0.55, tonumber(Config.BwScaffoldSat) or 0.8, tonumber(Config.BwScaffoldVal) or 1)
				outline.Color3 = colour
				outline.SurfaceColor3 = Color3.fromHSV(tonumber(Config.BwScaffoldFillColorHue) or 0.44, tonumber(Config.BwScaffoldFillColorSat) or 0, tonumber(Config.BwScaffoldFillColorVal) or 1)
				outline.SurfaceTransparency = 1 - (tonumber(Config.BwScaffoldFillColorAlpha) or 0.4)
				preview.Parent = workspace
			else
				preview.Parent = nil
			end
			if Config.BwScaffoldCount and item then
				local total = 0
				local state = Game.store() and Game.store():getState()
				local inventory = state and state.Inventory and state.Inventory.observedInventory
				for _, entryItem in ipairs(inventory and inventory.inventory and inventory.inventory.items or {}) do
					if entryItem.itemType == item then
						total += entryItem.amount or 1
					end
				end
				local x, y = tostring(Config.BwScaffoldHud or "0,60"):match("^%s*(-?%d+)%s*,%s*(-?%d+)")
				count.Position = UDim2.new(0.5, tonumber(x) or 0, 0.5, tonumber(y) or 60)
				count.Text = tostring(total) .. " blocks"
				count.TextColor3 = total > 16 and Color3.new(1, 1, 1) or Color3.fromRGB(229, 72, 77)
				count.Visible = true
			else
				count.Visible = false
			end
		end
		local connection = runService.PreSimulation:Connect(function()
			local _, root, life = body()
			if not root or (Config.BwScaffoldMouse and not mouseDown) then
				draw(nil)
				return
			end
			local item = blockItem(Config.BwScaffoldItems)
			if not item then
				draw(nil)
				return
			end
			local now = os.clock()
			local jumping = Config.BwScaffoldTower and inputService:IsKeyDown(Enum.KeyCode.Space) and not inputService:GetFocusedTextBox()
			local feet = root.Position - Vector3.new(0, life.HipHeight + root.Size.Y * 0.5 + 1.5, 0)
			if Config.BwScaffoldDown and inputService:IsKeyDown(Enum.KeyCode.LeftShift) then
				feet -= Vector3.new(0, 3, 0)
			end
			local direction = moveDirection(life)
			if not Config.BwScaffoldDiagonal and direction ~= Vector3.zero then
				direction = math.abs(direction.X) > math.abs(direction.Z) and Vector3.new(math.sign(direction.X), 0, 0) or Vector3.new(0, 0, math.sign(direction.Z))
			end
			draw(item, feet, direction)
			local blockUp = Config.BwScaffoldTowerMode == "Block up"
			if jumpOff and (not jumping or not blockUp) then
				pcall(function()
					jumpOff:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
				end)
				jumpOff = nil
			end
			if jumping and not blockUp then
				-- Tower mode "Jump": Space pushes you up at 38 studs a second and the scaffold fills in under you
				-- (only while a block is within a few studs under your feet: without that the push outruns the
				-- placing and carries you up into open air)
				local engine = Game.blockEngine()
				local store = engine and engine:getStore()
				local soles = root.Position.Y - life.HipHeight - root.Size.Y * 0.5
				local supported = false
				if store then
					for drop = 1.5, 5.5, 2 do
						if store:getBlockAt(engine:getBlockPosition(Vector3.new(root.Position.X, soles - drop, root.Position.Z))) then
							supported = true
							break
						end
					end
				end
				if supported then
					local velocity = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(velocity.X, 38, velocity.Z)
				end
			end
			if jumping and blockUp then
				if jumpOff ~= life then
					jumpOff = life
					life:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
				end
				-- Tower mode "Block up": no jump; one block goes into the lowest free cell under your feet each
				-- time you are clear of it. It must touch a block, be at or below your feet, and the same cell is
				-- not asked for twice within half a second (bw-20 asked every frame and burned 21 wool).
				local engine = Game.blockEngine()
				local store = engine and engine:getStore()
				if not store or now < nextAt then
					return
				end
				local soles = root.Position.Y - life.HipHeight - root.Size.Y * 0.5
				local cell = engine:getBlockPosition(Vector3.new(root.Position.X, soles - 1.5, root.Position.Z))
				while store:getBlockAt(cell) and cell.Y * 3 - 1.5 <= soles + 3 do
					cell += Vector3.yAxis
				end
				if life.MoveDirection.Magnitude < 0.1 and life.FloorMaterial ~= Enum.Material.Air and owned(root) then
					root.CFrame = CFrame.new(cell.X * 3, root.Position.Y, cell.Z * 3) * root.CFrame.Rotation
				end
				local touching = false
				for _, side in ipairs({ -Vector3.yAxis, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }) do
					if store:getBlockAt(cell + side) then
						touching = true
						break
					end
				end
				if not touching or cell.Y * 3 - 1.5 > soles + 0.15 or (cell == towerCell and now - towerAt < 0.5) then
					return
				end
				if store:getBlockAt(cell) or store:getBlockAt(cell + Vector3.yAxis) or store:getBlockAt(cell + Vector3.new(0, 2, 0)) then
					return
				end
				towerCell, towerAt = cell, now
				nextAt = now + 1 / 12
				BW.placeAt(Vector3.new(cell.X * 3, cell.Y * 3, cell.Z * 3), item)
				BW.state.towerBlocks = (BW.state.towerBlocks or 0) + 1
				return
			end
			if now >= nextAt then
				for ahead = 0, math.max((tonumber(Config.BwScaffoldExpand) or 1) - 1, 0) do
					if BW.placeAt(feet + direction * (ahead * 3), item) then
						nextAt = now + 1 / 12
						break
					end
				end
			end
		end)
		undo(function()
			connection:Disconnect()
		end)
	end)

	-- ── Blatant: ProjectileAura ──
	-- Shoots what you carry (bow + arrows and other launchers) at an enemy in range without you aiming: the
	-- launcher is put in your hand on the server (SetInvItem), and the shot itself is the game's ProjectileFire call
	-- with a launch direction worked out from the projectile's speed and gravity and the target's own velocity.
	function Game.projectileMeta()
		return cached("ProjectileMeta", function()
			return gameRequire(replicatedStorage.TS.projectile["projectile-meta"]).ProjectileMeta
		end)
	end
	function Game.idUtil()
		return cached("IdUtil", function()
			return gameRequire(replicatedStorage.TS.util["id-util"]).IdUtil
		end)
	end
	local function inventoryItems()
		local store = Game.store()
		local state = store and store:getState()
		local inventory = state and state.Inventory and state.Inventory.observedInventory
		return inventory and inventory.inventory and inventory.inventory.items or {}
	end
	BW.inventoryItems = inventoryItems
	--- Launchers I carry that have ammunition: {item, source, ammo, projectile}.
	local function launchers()
		local metas, list, have = Game.items(), {}, {}
		for _, item in ipairs(inventoryItems()) do
			have[item.itemType] = item
		end
		for _, item in ipairs(inventoryItems()) do
			local meta = metas and metas[item.itemType]
			local source = meta and meta.projectileSource
			if source and item.tool then
				for _, ammo in ipairs(source.ammoItemTypes or { item.itemType }) do
					if have[ammo] then
						local projectile = type(source.projectileType) == "function" and source.projectileType(ammo) or source.projectileType
						if projectile then
							table.insert(list, { item = item, source = source, ammo = ammo, projectile = projectile })
							break
						end
					end
				end
			end
		end
		return list
	end
	BW.launchers = launchers
	--- Unit launch direction and flight time to hit `target` moving at `velocity`, or nil when out of range.
	local function ballistic(origin, target, velocity, speed, gravity)
		local aim, time = target, 0
		for _ = 1, 3 do
			local offset = aim - origin
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local distance = flat.Magnitude
			if distance < 0.01 then
				return nil
			end
			local root = speed ^ 4 - gravity * (gravity * distance * distance + 2 * offset.Y * speed * speed)
			if root < 0 then
				return nil
			end
			local angle = math.atan2(speed * speed - math.sqrt(root), gravity * distance)
			time = distance / (speed * math.cos(angle))
			local direction = (flat.Unit * math.cos(angle) + Vector3.yAxis * math.sin(angle))
			aim = target + velocity * time
			if _ == 3 then
				return direction, time
			end
		end
	end
	BW.ballistic = ballistic
	feature("BwProjAura", "ProjectileAura", function(undo, entry)
		local client = assert(Game.remotes(), "no remotes")
		local ready = {}
		local sightParams = RaycastParams.new()
		sightParams.FilterType = Enum.RaycastFilterType.Exclude
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.03)
				local character, root = body()
				local metas = Game.projectileMeta()
				if not root or not metas or (Config.BwProjAuraAfk and os.clock() - lastInput > 30) then
					continue
				end
				-- As the reference does: never within half a second of a sword swing. A shot moves the server's idea
				-- of what is in my hand to the launcher, and sword hits sent while it is there are thrown away
				-- (logged 2026-12-20: about half of all sword hits lost with this on).
				local swords = Game.controller("SwordController")
				if swords and workspace:GetServerTimeNow() - (tonumber(swords.lastAttack) or 0) <= 0.5 then
					continue
				end
				local list = kitTargets("BwProjAura", tonumber(Config.BwProjAuraRange) or 50)
				local target = pick(list, "Distance")
				if not target then
					continue
				end
				local heldBefore, moved = hand(), false
				for _, launcher in ipairs(launchers()) do
					local meta = metas[launcher.projectile]
					local now = os.clock()
					if not meta or type(meta.launchVelocity) ~= "number" or now < (ready[launcher.item.itemType] or 0) then
						continue
					end
					-- Projectiles list for plain launchers; kit launchers (staffs, spellbook, chakram ...) only with Use Kit Items
					local toolName = launcher.item.itemType
					local plain = toolName:find("bow", 1, true) or toolName:find("snowball", 1, true) or toolName:find("fireball", 1, true) or toolName:find("potion", 1, true) or toolName:find("pearl", 1, true)
					if plain then
						local wanted = false
						for word in tostring(Config.BwProjAuraProjectiles or "arrow,snowball"):gmatch("[^,%s]+") do
							if word == launcher.ammo or word == launcher.projectile then
								wanted = true
								break
							end
						end
						if not wanted then
							continue
						end
					elseif not Config.BwProjAuraKit then
						continue
					end
					local aimAt = target.part.Position
					local wantedPart = Config.BwProjAuraPart
					if wantedPart == "Random" then
						wantedPart = ({ "Root", "Head", "Torso" })[math.random(1, 3)]
					elseif wantedPart == "Dynamic" then
						wantedPart = headshotWeapon(toolName) and "Head" or "Root"
					end
					local aimPart = (wantedPart == "Head" and target.model:FindFirstChild("Head")) or (wantedPart == "Torso" and (target.model:FindFirstChild("UpperTorso") or target.model:FindFirstChild("Torso"))) or nil
					aimAt = aimPart and aimPart:IsA("BasePart") and aimPart.Position or aimAt
					local origin = root.Position + Vector3.new(0, 1.5, 0)
					local direction, time = ballistic(origin, aimAt, target.part.AssemblyLinearVelocity, meta.launchVelocity, meta.gravitationalAcceleration or 196.2)
					if not direction or time > (meta.lifetimeSec or 3) then
						continue
					end
					if Config.BwProjAuraWalls then
						sightParams.FilterDescendantsInstances = { character, target.model, workspace.CurrentCamera }
						if workspace:Raycast(origin, aimAt - origin, sightParams) then
							continue
						end
					end
					ready[launcher.item.itemType] = now + (launcher.source.fireDelaySec or 0.1) + between("BwProjAuraDelayMin", "BwProjAuraDelayMax")
					local held = hand()
					if held ~= launcher.item.tool then
						local ok = pcall(function()
							return client:Get("SetInvItem"):CallServerAsync({ hand = launcher.item.tool }):await()
						end)
						if not ok then
							continue
						end
						moved = true
					end
					local ok, result = pcall(function()
						return client:Get("ProjectileFire"):CallServer(launcher.item.tool, launcher.ammo, launcher.projectile, origin, root.Position, direction * meta.launchVelocity, Game.idUtil().generateId(8), { shotId = Game.idUtil().generateId(8), drawDurationSec = math.max(1, launcher.source.maxStrengthChargeSec or 0) }, workspace:GetServerTimeNow() - me:GetNetworkPing() * 0.1)
					end)
					BW.state.shots = (BW.state.shots or 0) + 1
					if ok and type(result) == "table" and result.accepted == true then
						BW.state.shotsAccepted = (BW.state.shotsAccepted or 0) + 1
						local before, life = target.life.Health, target.life
						task.delay(time + 0.4, function()
							if life.Health < before then
								BW.state.shotsLanded = (BW.state.shotsLanded or 0) + 1
							end
						end)
					elseif not ok then
						B.errors.ProjectileAura = tostring(result)
					end
				end
				-- and the hand goes straight back to what I am really holding, so the next sword hit counts
				if moved and heldBefore and heldBefore.Parent then
					pcall(function()
						return client:Get("SetInvItem"):CallServerAsync({ hand = heldBefore }):await()
					end)
					setthreadidentity(8)
					BW.state.projAuraHandBack = (BW.state.projAuraHandBack or 0) + 1
				end
			end
		end)
	end)

	--- Is the thing in hand a kit's launcher (frost staff, spellbook, chakram ...) rather than a plain bow?
	local function kitLauncher(toolName)
		toolName = toolName or ""
		return toolName ~= "" and not (toolName:find("bow", 1, true) or toolName:find("snowball", 1, true) or toolName:find("fireball", 1, true) or toolName:find("potion", 1, true) or toolName:find("pearl", 1, true))
	end
	--- The shared rule for "may this shot be aimed": prefix names the feature's settings (Kit / Pots / Other).
	local function shotAllowed(prefix, projectile, toolName)
		if kitLauncher(toolName) or projectile == "harpoon_projectile" or projectile == "spear" then
			return Config[prefix .. "Kit"] and true or false
		elseif projectile:find("splash_potion", 1, true) then
			return Config[prefix .. "Pots"] and true or false
		end
		return Config[prefix .. "Other"] ~= false or projectile:find("arrow", 1, true) ~= nil or projectile == ""
	end
	--- True while that player is Milo disguised as a block.
	local function disguised(player)
		local disguises = player and Game.controller("BlockDisguiseController")
		if disguises and type(disguises.getPlayerBlockModel) == "function" then
			local ok, model = pcall(disguises.getPlayerBlockModel, disguises, player)
			return ok and model ~= nil
		end
		return false
	end
	BW.disguised = disguised
	--- Shows the pearl (or any tool) in hand the way a player would: picks its hotbar slot. False when it is not on the hotbar.
	local function selectOnHotbar(tool)
		local state = Game.store() and Game.store():getState()
		local observed = state and state.Inventory and state.Inventory.observedInventory
		for index, slot in ipairs(observed and observed.hotbar or {}) do
			if slot.item and slot.item.tool == tool then
				if observed.hotbarSlot ~= index - 1 then
					pcall(function()
						Game.store():dispatch({ type = "InventorySelectHotbarSlot", slot = index - 1 })
					end)
					setthreadidentity(8)
				end
				return true
			end
		end
		return false
	end
	BW.selectOnHotbar = selectOnHotbar
	--- Waits until none of my pearls is in the air any more (or the limit runs out).
	local function pearlLanded(limit)
		local deadline = os.clock() + limit
		task.wait(0.15)
		while os.clock() < deadline do
			local flying = false
			for _, child in ipairs(workspace:GetChildren()) do
				if child.Name == "telepearl" and child:GetAttribute("ProjectileShooter") == me.UserId then
					flying = true
					break
				end
			end
			if not flying then
				return
			end
			task.wait(0.05)
		end
	end
	-- ── Blatant: ProjectileAimbot ──
	-- Your own shots are re-aimed: the game works out every launch in
	-- ProjectileController:calculateImportantLaunchValues(info); the result's launch velocity is turned toward the
	-- enemy nearest your crosshair (within FOV pixels and Range studs), keeping its speed, with the drop and the
	-- target's movement allowed for.
	feature("BwProjAim", "ProjectileAimbot", function(undo, entry)
		local controller = assert(Game.controller("ProjectileController"), "no ProjectileController")
		local lastProjectile = ""
		--- May this shot be aimed? Blacklist first, then by kind: kit items, splash potions, arrows, the rest.
		local function allowed(projectile)
			local name = (projectile == "glue_trap" or projectile == "glue_projectile") and "gloop" or projectile
			if name ~= "" then
				for word in tostring(Config.BwProjAimBlacklist or ""):gmatch("[^,%s]+") do
					if word == name then
						return false
					end
				end
			end
			local held = hand()
			local toolName = held and held.Name or ""
			local plain = toolName:find("bow", 1, true) or toolName:find("snowball", 1, true) or toolName:find("fireball", 1, true) or toolName:find("potion", 1, true) or toolName == ""
			if not plain or projectile == "harpoon_projectile" or projectile == "spear" then
				return Config.BwProjAimKit
			elseif projectile:find("splash_potion", 1, true) then
				return Config.BwProjAimPots
			end
			return Config.BwProjAimOther or projectile:find("arrow", 1, true) ~= nil or projectile == ""
		end
		local function adjust(values, count)
				if not entry.on or type(values) ~= "table" then
					return values
				end
				if not allowed(lastProjectile) then
					return values
				end
				if not BW.state.launchKeys then
					local keys = {}
					for key, value in pairs(values) do
						table.insert(keys, tostring(key) .. ":" .. typeof(value))
					end
					BW.state.launchKeys = table.concat(keys, " ")
				end
				local velocity, from = values.initialVelocity, values.positionFrom
				if typeof(velocity) ~= "Vector3" or typeof(from) ~= "Vector3" then
					return values
				end
				local camera = workspace.CurrentCamera
				local mouse = inputService:GetMouseLocation()
				if mouse.X < 0 then
					mouse = camera.ViewportSize / 2
				end
				local best, bestGap
				local disguises = Config.BwProjAimMilo and Game.controller("BlockDisguiseController")
				for _, target in ipairs(kitTargets("BwProjAim", tonumber(Config.BwProjAimRange) or 1000)) do
					if disguises and target.player and type(disguises.getPlayerBlockModel) == "function" then
						-- Milo hiding as a block: leave him alone
						local ok, model = pcall(disguises.getPlayerBlockModel, disguises, target.player)
						if ok and model ~= nil then
							continue
						end
					end
					local point, visible = camera:WorldToViewportPoint(target.part.Position)
					local gap = (Vector2.new(point.X, point.Y) - mouse).Magnitude
					if not visible then
						-- behind or beside the camera the screen point means nothing: rank those by distance, last
						gap = 100000 + target.distance
					end
					-- Target Mode: Mouse = nearest the crosshair, Distance = nearest to you; the FOV still limits both
					local inside = (tonumber(Config.BwProjAimFov) or 1000) >= 1000 or (visible and gap <= (tonumber(Config.BwProjAimFov) or 1000))
					local score = Config.BwProjectileAimbotTargetMode == "Mouse" and gap or target.distance
					if inside and (not bestGap or score < bestGap) then
						best, bestGap = target, score
					end
				end
				if not best then
					return values
				end
				local aimAt = best.part.Position
				local heldNow = hand()
				aimAt = partOf(best, Config.BwProjAimPart or "Root", heldNow and heldNow.Name).Position
				local speed = velocity.Magnitude
				local meta = Game.projectileMeta()[lastProjectile]
				local charge = Config.BwProjAimCharge and meta and type(meta.launchVelocity) == "number"
				if charge then
					-- Auto charge: every shot leaves at the projectile's full speed
					speed = meta.launchVelocity
				end
				local moving = best.part.AssemblyLinearVelocity
				local lead = Vector3.new(moving.X, 0, moving.Z) * (tonumber(Config.BwProjAimLeadH) or 1) + Vector3.new(0, moving.Y, 0) * (tonumber(Config.BwProjAimLeadV) or 1)
				local direction = ballistic(from, aimAt, lead, speed, values.gravitationalAcceleration or 196.2)
				if direction then
					if charge then
						values.drawDurationSeconds = 5
					end
					values.initialVelocity = direction * speed
					if count then
						-- counted once per real shot (the aim line asks for these numbers every frame)
						BW.state.aimedShots = (BW.state.aimedShots or 0) + 1
						local before, life = best.life.Health, best.life
						task.delay(2, function()
							if life.Health < before then
								BW.state.aimedLanded = (BW.state.aimedLanded or 0) + 1
							end
						end)
					end
				end
				return values
		end
		swap(undo, controller, "calculateImportantLaunchValues", function(original)
			return function(self, info, ...)
				if type(info) == "table" and type(info.projectile) == "string" then
					lastProjectile = info.projectile
				end
				return adjust(original(self, info, ...), false)
			end
		end)
		-- Show FOV: a ring around the mouse the size of the FOV setting
		if Drawing and Drawing.new then
			local ring = Drawing.new("Circle")
			ring.NumSides = 64
			undo(function()
				pcall(function()
					ring:Remove()
				end)
			end)
			undo(runService.RenderStepped:Connect(function()
				local show = Config.BwProjAimShowFov and (tonumber(Config.BwProjAimFov) or 1000) < 1000
				ring.Visible = show and true or false
				if show then
					ring.Position = inputService:GetMouseLocation()
					ring.Radius = tonumber(Config.BwProjAimFov) or 100
					ring.Color = Color3.fromHSV(tonumber(Config.BwProjAimFovHue) or 0, tonumber(Config.BwProjAimFovSat) or 0, tonumber(Config.BwProjAimFovVal) or 1)
					ring.Thickness = tonumber(Config.BwProjAimFovThickness) or 1
					ring.Filled = Config.BwProjAimFovFilled and true or false
					ring.Transparency = Config.BwProjAimFovFilled and 0.25 or 1
				end
			end))
		end
		-- the shot itself leaves through launchProjectileWithValues(values, tool, source, ammo): turned there too
		if type(controller.launchProjectileWithValues) == "function" then
			swap(undo, controller, "launchProjectileWithValues", function(original)
				return function(self, values, ...)
					if entry.on and type(values) == "table" then
						adjust(values, true)
					end
					return original(self, values, ...)
				end
			end)
		end
	end)


	-- ── Utility: AntiSuffocate ──
	-- A block in the cell at your head for a quarter of a second = you are stuck inside blocks: you are lifted
	-- in steps of one block until the three cells of your body are free (30 studs at most).
	feature("BwAntiSuffocate", "AntiSuffocate", function(undo, entry)
		task.spawn(function()
			local since
			while entry.on and B.alive do
				local _, root, life = body()
				local engine = Game.blockEngine()
				local store = engine and engine:getStore()
				if root and store then
					local at = root.Position
					local soles = at.Y - life.HipHeight - root.Size.Y * 0.5
					if store:getBlockAt(engine:getBlockPosition(Vector3.new(at.X, soles + 4.5, at.Z))) then
						since = since or os.clock()
						if os.clock() - since >= 0.25 then
							local lift = 0
							repeat
								lift += 3
								local free = true
								for _, height in ipairs({ 0.5, 2.5, 4.5 }) do
									if store:getBlockAt(engine:getBlockPosition(Vector3.new(at.X, soles + lift + height, at.Z))) then
										free = false
									end
								end
							until free or lift >= 30
							root.CFrame += Vector3.new(0, lift, 0)
							root.AssemblyLinearVelocity = Vector3.zero
							BW.state.unstuck = (BW.state.unstuck or 0) + 1
							since = nil
						end
					else
						since = nil
					end
				else
					since = nil
				end
				task.wait(0.05)
			end
		end)
	end)

	-- ── Utility: AutoVoidDrop ──
	-- Once you are 44 studs under the map's lowest block (a fall you will not survive) your iron, diamonds,
	-- emeralds and gold are dropped with the game's DropItem call, so they are not lost with you; optionally the
	-- character is then reset at once. Not while you could still come back (balloon, Fly, an owl, a pearl).
	feature("BwVoidDrop", "AutoVoidDrop", function(undo, entry)
		task.spawn(function()
			local floor, floorMap, done
			while entry.on and B.alive do
				local character, root = body()
				local map = workspace:FindFirstChild("Map")
				if map and map ~= floorMap then
					local low = math.huge
					for _, part in ipairs(map:GetDescendants()) do
						if part:IsA("BasePart") and part.CanCollide then
							low = math.min(low, part.Position.Y - part.Size.Y / 2)
						end
					end
					floor, floorMap = low - 44, map
				end
				if root and floor and done ~= character and root.Position.Y < floor then
					local carried = {}
					for _, item in ipairs(inventoryItems()) do
						carried[item.itemType] = item
					end
					local saved = (character:GetAttribute("InflatedBalloons") or 0) > 0 or flying or carried.balloon ~= nil
					saved = saved or (Config.BwVoidDropOwl and root:FindFirstChild("OwlLiftForce") ~= nil)
					saved = saved or (Config.BwVoidDropPearl and carried.telepearl ~= nil)
					if not saved then
						done = character
						local dropped = 0
						for _, name in ipairs({ "iron", "diamond", "emerald", "gold" }) do
							local item = carried[name]
							if item then
								local ok, drop = pcall(function()
									return Game.remotes():Get("DropItem"):CallServer({ item = item.tool, amount = item.amount })
								end)
								if ok and drop then
									dropped += 1
								end
							end
						end
						BW.state.voidDrops = (BW.state.voidDrops or 0) + dropped
						log("AutoVoidDrop: dropped " .. dropped .. " kinds of resources in the void")
						if dropped > 0 and Config.BwVoidDropReset and entry.on then
							pcall(function()
								Game.remotes():Get("ResetCharacter"):SendToServer()
							end)
						end
					end
				end
				task.wait(0.1)
			end
		end)
	end)

	-- ── Utility: PickUpRange ──
	-- Item drops (tag ItemDrop) within the chosen distance are asked for with the game's PickupItemDrop call
	-- instead of waiting until you touch them.
	feature("BwPickUp", "PickUpRange", function(undo, entry)
		local asked = {}
		task.spawn(function()
			while entry.on and B.alive do
				local _, root, life = body()
				if root then
					local range = tonumber(Config.BwPickUpRange) or 10
					for _, drop in ipairs(game:GetService("CollectionService"):GetTagged("ItemDrop")) do
						if drop:IsA("BasePart") and not asked[drop] then
							local offset = root.Position - drop.Position
							local fresh = tick() - (drop:GetAttribute("ClientDropTime") or 0) < 2
							if offset.Magnitude <= range and not fresh and not (Config.BwPickUpFeet and offset.Y < life.HipHeight - 1) then
								asked[drop] = true
								task.spawn(function()
									local ok, got = pcall(function()
										return Game.remotes():Get("PickupItemDrop"):CallServerAsync({ itemDrop = drop }):expect()
									end)
									asked[drop] = nil
									if ok and got then
										BW.state.pickups = (BW.state.pickups or 0) + 1
									end
								end)
							end
						end
					end
				end
				task.wait(0.1)
			end
		end)
	end)

	-- ── World: Anti-AFK ──
	-- The idle kick is driven by Player.Idled listeners and by a Heartbeat listener that reports AfkInfo: both are
	-- switched off, and the server is told once that you are not AFK.
	feature("BwAntiAfk", "Anti-AFK", function(undo, entry)
		local stopped = {}
		undo(function()
			for _, connection in ipairs(stopped) do
				pcall(connection.Enable, connection)
			end
		end)
		for _, connection in ipairs(getconnections(me.Idled)) do
			if connection.Enabled ~= false and pcall(connection.Disable, connection) then
				table.insert(stopped, connection)
			end
		end
		for _, connection in ipairs(getconnections(runService.Heartbeat)) do
			if connection.Enabled ~= false and type(connection.Function) == "function" and islclosure(connection.Function) then
				local ok, constants = pcall(debug.getconstants, connection.Function)
				if ok and table.find(constants, "AfkInfo") and pcall(connection.Disable, connection) then
					table.insert(stopped, connection)
				end
			end
		end
		BW.state.afkStopped = #stopped
		pcall(function()
			Game.remotes():Get("AfkInfo"):SendToServer({ afk = false })
		end)
	end)

	-- ── Utility: InfiniteKrystal ──
	-- Krystal's skating speed comes from GlacialSkaterController.momentum, refreshed in updateMomentum: it is set
	-- to 1000 before every refresh.
	feature("BwKrystal", "InfiniteKrystal", function(undo, entry)
		local controller = assert(Game.controller("GlacialSkaterController"), "no GlacialSkaterController")
		swap(undo, controller, "updateMomentum", function(original)
			return function(self, ...)
				local kit = tostring(me:GetAttribute("PlayingAsKits") or "")
				if entry.on and (not Config.BwKrystalKit or kit:find("glacial_skater", 1, true)) then
					self.momentum = 1000
					self.lastMomentumReport = workspace:GetServerTimeNow()
				end
				return original(self, ...)
			end
		end)
	end)

	-- ── World: FastProxPrompt and PromptExtender ──
	-- Hold-to-use prompts (chests, shops' extras, kit stations). Signal mode fires the prompt after the chosen
	-- share of its hold time; Property mode writes the shorter time onto the prompt while it is shown.
	feature("BwFastPrompt", "FastProxPrompt", function(undo, entry)
		local prompts = game:GetService("ProximityPromptService")
		local original, pending = {}, nil
		undo(function()
			if pending then
				pcall(task.cancel, pending)
			end
			for prompt, duration in pairs(original) do
				if prompt.Parent then
					prompt.HoldDuration = duration
				end
			end
		end)
		if Config.BwFastPromptMode == "Property" then
			-- prompts already on screen never fire PromptShown again: shorten the ones in reach right away
			local _, root = body()
			for _, prompt in ipairs(workspace:GetDescendants()) do
				if root and prompt:IsA("ProximityPrompt") and prompt.HoldDuration > 0 then
					local holder = prompt.Parent
					local part = holder and (holder:IsA("BasePart") and holder or holder:IsA("Model") and (holder.PrimaryPart or holder:FindFirstChildWhichIsA("BasePart", true)) or holder:IsA("Attachment") and holder.Parent)
					if part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude <= prompt.MaxActivationDistance + 4 then
						original[prompt] = prompt.HoldDuration
						prompt.HoldDuration = original[prompt] * (tonumber(Config.BwFastPromptModifier) or 50) / 100
					end
				end
			end
		end
		local connections = {
			prompts.PromptButtonHoldBegan:Connect(function(prompt, player)
				if player ~= me or Config.BwFastPromptMode == "Property" then
					return
				end
				if pending then
					pcall(task.cancel, pending)
				end
				pending = task.delay(prompt.HoldDuration * (tonumber(Config.BwFastPromptModifier) or 50) / 100, function()
					pending = nil
					if entry.on and prompt.Parent then
						pcall(fireproximityprompt, prompt)
						BW.state.fastPrompts = (BW.state.fastPrompts or 0) + 1
					end
				end)
			end),
			prompts.PromptButtonHoldEnded:Connect(function(_, player)
				if player == me and pending then
					pcall(task.cancel, pending)
					pending = nil
				end
			end),
			prompts.PromptShown:Connect(function(prompt)
				if Config.BwFastPromptMode ~= "Property" then
					return
				end
				original[prompt] = original[prompt] or prompt.HoldDuration
				prompt.HoldDuration = original[prompt] * (tonumber(Config.BwFastPromptModifier) or 50) / 100
			end),
			prompts.PromptHidden:Connect(function(prompt)
				if original[prompt] then
					if prompt.Parent then
						prompt.HoldDuration = original[prompt]
					end
					original[prompt] = nil
				end
			end),
		}
		undo(function()
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
		end)
	end)
	feature("BwPromptReach", "PromptExtender", function(undo, entry)
		local original = {}
		local function attach(prompt)
			if prompt:IsA("ProximityPrompt") and original[prompt] == nil then
				original[prompt] = prompt.MaxActivationDistance
				prompt.MaxActivationDistance = original[prompt] + (tonumber(Config.BwPromptReachExtra) or 5)
			end
		end
		local connection = workspace.DescendantAdded:Connect(attach)
		for _, prompt in ipairs(workspace:GetDescendants()) do
			attach(prompt)
		end
		BW.state.promptsExtended = 0
		for _ in pairs(original) do
			BW.state.promptsExtended += 1
		end
		undo(function()
			connection:Disconnect()
			for prompt, distance in pairs(original) do
				if prompt.Parent then
					prompt.MaxActivationDistance = distance
				end
			end
		end)
		task.spawn(function()
			local last = tonumber(Config.BwPromptReachExtra) or 5
			while entry.on and B.alive do
				local extra = tonumber(Config.BwPromptReachExtra) or 5
				if extra ~= last then
					last = extra
					for prompt, distance in pairs(original) do
						if prompt.Parent then
							prompt.MaxActivationDistance = distance + extra
						end
					end
				end
				task.wait(0.3)
			end
		end)
	end)

	-- ── World: PhasePlace and PhaseMine ──
	-- The block selector's ray stops at other players, so you cannot place or mine "through" someone standing in
	-- the way. PhasePlace marks every other character's parts with the block engine's own ignore attribute;
	-- PhaseMine tells the game's query helper to ignore them.
	local function eachOtherCharacter(undo, entry, mark, unmark)
		local marked, connections = {}, {}
		local function add(character)
			if not entry.on or not character.Parent then
				return
			end
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") and not marked[part] then
					marked[part] = true
					mark(part)
				end
			end
			table.insert(connections, character.DescendantAdded:Connect(function(part)
				if part:IsA("BasePart") and not marked[part] then
					marked[part] = true
					mark(part)
				end
			end))
		end
		local function watch(player)
			if player == me then
				return
			end
			table.insert(connections, player.CharacterAdded:Connect(function(character)
				task.delay(1, add, character)
			end))
			if player.Character then
				add(player.Character)
			end
		end
		for _, player in ipairs(players:GetPlayers()) do
			watch(player)
		end
		table.insert(connections, players.PlayerAdded:Connect(watch))
		undo(function()
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
			for part in pairs(marked) do
				if part.Parent then
					pcall(unmark, part)
				end
			end
		end)
		return marked
	end
	feature("BwPhasePlace", "PhasePlace", function(undo, entry)
		local marked = eachOtherCharacter(undo, entry, function(part)
			part:SetAttribute("BlockEngine_Select_IgnorePlaceMode", true)
		end, function(part)
			part:SetAttribute("BlockEngine_Select_IgnorePlaceMode", nil)
		end)
		BW.state.phasePlaceParts = marked
	end)
	function Game.queryUtil()
		return cached("GameQueryUtil", function()
			return gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out).GameQueryUtil
		end)
	end
	feature("BwPhaseMine", "PhaseMine", function(undo, entry)
		local query = assert(Game.queryUtil(), "no GameQueryUtil")
		eachOtherCharacter(undo, entry, function(part)
			query:setQueryIgnored(part, true)
		end, function(part)
			query:setQueryIgnored(part, false)
		end)
	end)

	-- ── Inventory: FastConsume ──
	-- Eating and drinking are "hold to use" clicks run by the game's ClickHold class; its startClick is given a
	-- shorter duration (never more than 0.2 s shorter than the real one, as theirs).
	feature("BwFastConsume", "FastConsume", function(undo, entry)
		local clickHold = assert(cached("ClickHold", function()
			return gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.client.ui.lib.util["click-hold"]).ClickHold
		end), "no ClickHold")
		swap(undo, clickHold, "startClick", function(original)
			return function(self, ...)
				if not entry.on or type(self.durationSeconds) ~= "number" then
					return original(self, ...)
				end
				local real = self.durationSeconds
				self.durationSeconds = math.max(real * (tonumber(Config.BwFastConsumeTicks) or 20) / 40, real - 0.2)
				BW.state.fastConsumes = (BW.state.fastConsumes or 0) + 1
				local results = table.pack(original(self, ...))
				self.durationSeconds = real
				return table.unpack(results, 1, results.n)
			end
		end)
	end)

	-- ── World: ChestSteal, Inventory: AutoChestSplit ──
	-- A chest (tags "chest", "team-crate", "personal-chest") points at a folder of items with its
	-- ChestFolderValue; the items are Accessory children. Taking: Inventory/SetObservedChest(folder) then
	-- Inventory/ChestGetItem(folder, item) for each. Storing: Inventory/ChestGiveItem(myPersonalFolder, tool).
	local function chestPart(chest)
		if chest:IsA("BasePart") then
			return chest
		end
		return chest:IsA("Model") and (chest.PrimaryPart or chest:FindFirstChildWhichIsA("BasePart", true)) or nil
	end
	local function inventoryRemote(name)
		return Game.remotes():GetNamespace("Inventory"):Get(name)
	end
	feature("BwChestSteal", "ChestSteal", function(undo, entry)
		local collection = game:GetService("CollectionService")
		local looted = {}
		-- Show: a box on the chest being looted; it glides to the next one (Animate) or snaps
		local box = Instance.new("Part")
		box.Name, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency = "PotentChestBox", true, false, false, false, 1
		local shell = Instance.new("BoxHandleAdornment")
		shell.Adornee, shell.AlwaysOnTop, shell.ZIndex = box, true, 3
		shell.Parent = box
		local edge = Instance.new("SelectionBox")
		edge.Adornee, edge.LineThickness = box, 0.04
		edge.Parent = box
		undo(box)
		local boxUntil = 0
		local function showBox(part)
			if not Config.BwChestStealShow or not part then
				return
			end
			box.Size = part.Size + Vector3.new(0.3, 0.3, 0.3)
			shell.Size = box.Size
			shell.Color3 = Color3.fromHSV(tonumber(Config.BwChestStealFillHue) or 0, tonumber(Config.BwChestStealFillSat) or 0, tonumber(Config.BwChestStealFillVal) or 1)
			shell.Transparency = 0.75
			edge.Color3 = Color3.fromHSV(tonumber(Config.BwChestStealOutlineHue) or 0, tonumber(Config.BwChestStealOutlineSat) or 0, tonumber(Config.BwChestStealOutlineVal) or 1)
			if box.Parent and Config.BwChestStealAnimate ~= false then
				game:GetService("TweenService"):Create(box, TweenInfo.new(math.clamp(tonumber(Config.BwChestStealAnimTime) or 0.08, 0.01, 0.5)), { CFrame = part.CFrame }):Play()
			else
				box.CFrame = part.CFrame
			end
			box.Parent = workspace
			boxUntil = os.clock() + 1.2
		end
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.1)
				if box.Parent and os.clock() > boxUntil then
					box.Parent = nil
				end
				local character, root = body()
				local state = Game.store() and Game.store():getState()
				local queue = tostring(state and state.Game and state.Game.queueType or "")
				if not root or (Config.BwChestStealSkywars and not queue:find("skywars", 1, true)) then
					continue
				end
				if Config.BwChestStealGui then
					-- GUI Check: only while you have a chest open yourself
					local apps = Game.apps()
					local ok, open = pcall(function()
						return apps:isAppOpen("ChestApp")
					end)
					setthreadidentity(8)
					if not (ok and open) then
						continue
					end
				end
				local range, mine = tonumber(Config.BwChestStealRange) or 18, team(me)
				for _, chest in ipairs(collection:GetTagged("chest")) do
					local part = chestPart(chest)
					local folderValue = chest:FindFirstChild("ChestFolderValue")
					local folder = folderValue and folderValue.Value
					local friendly = Config.BwChestStealTeam and chest:GetAttribute("Team") ~= nil and tostring(chest:GetAttribute("Team")) == mine
					if part and folder and not friendly and (part.Position - root.Position).Magnitude <= range and (looted[folder] or 0) < os.clock() then
						local items = {}
						for _, item in ipairs(folder:GetChildren()) do
							if item:IsA("Accessory") then
								table.insert(items, item)
							end
						end
						if #items > 0 then
							looted[folder] = os.clock() + 0.2
							setthreadidentity(8)
							showBox(part)
							local observed = character:FindFirstChild("ObservedChestFolder")
							local before = observed and observed.Value
							pcall(function()
								inventoryRemote("SetObservedChest"):SendToServer(folder)
								for _, item in ipairs(items) do
									task.spawn(pcall, function()
										inventoryRemote("ChestGetItem"):CallServer(folder, item)
									end)
									BW.state.chestItems = (BW.state.chestItems or 0) + 1
									if Config.BwChestStealLegit then
										-- Legit mode: one item at a time, a fifth of a second apart
										task.wait(0.2)
									end
								end
								if before ~= folder then
									inventoryRemote("SetObservedChest"):SendToServer(before)
								end
							end)
						end
					end
				end
			end
		end)
	end)
	feature("BwChestSplit", "AutoChestSplit", function(undo, entry)
		local collection = game:GetService("CollectionService")
		task.spawn(function()
			local nextAt = 0
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				if not root or os.clock() < nextAt then
					continue
				end
				local range, near = tonumber(Config.BwChestSplitRange) or 18, false
				for _, chest in ipairs(collection:GetTagged("personal-chest")) do
					local part = chestPart(chest)
					if part and (part.Position - root.Position).Magnitude <= range then
						near = true
						break
					end
				end
				if near and Config.BwChestSplitEnemy then
					-- "Enemy base": the nearest team crate is not my team's.
					local closest, gap
					for _, crate in ipairs(collection:GetTagged("team-crate")) do
						local part = chestPart(crate)
						local distance = part and (part.Position - root.Position).Magnitude
						if distance and (not gap or distance < gap) then
							closest, gap = crate, distance
						end
					end
					near = closest ~= nil and tostring(closest:GetAttribute("Team")) ~= team(me)
				end
				-- The personal chest's folder is under PlayerGui.PrivateInventory (seen live); older builds kept it
				-- in ReplicatedStorage.Inventories.
				local gui = me:FindFirstChildOfClass("PlayerGui")
				local private = gui and gui:FindFirstChild("PrivateInventory")
				local inventories = replicatedStorage:FindFirstChild("Inventories")
				local personal = (private and private:FindFirstChild(me.Name .. "_personal")) or (inventories and inventories:FindFirstChild(me.Name .. "_personal"))
				if not near or not personal then
					continue
				end
				nextAt = os.clock() + (tonumber(Config.BwChestSplitDelay) or 0.5)
				local wanted = "," .. tostring(Config.BwChestSplitItems or "diamond,emerald"):gsub("%s", "") .. ","
				for _, item in ipairs(inventoryItems()) do
					if item.tool and wanted:find("," .. item.itemType .. ",", 1, true) and (item.amount or 1) >= (tonumber(Config.BwChestSplitMinimum) or 1) then
						task.spawn(pcall, function()
							inventoryRemote("ChestGiveItem"):CallServer(personal, item.tool)
						end)
						BW.state.chestStored = (BW.state.chestStored or 0) + 1
					end
				end
			end
		end)
	end)

	-- ── Buying (the item shop's own call) ──
	-- The shop's Buy button ends in Client:Get("BedwarsPurchaseItem"):CallServerAsync({itemType, shopId}); shopId
	-- is the name of a shopkeeper part (tag BedwarsItemShop) within 20 studs of you.
	function BW.nearestShop()
		local _, root = body()
		local best, bestGap
		for _, part in ipairs(game:GetService("CollectionService"):GetTagged("BedwarsItemShop")) do
			if part:IsA("BasePart") then
				local gap = root and (part.Position - root.Position).Magnitude or 0
				if not bestGap or gap < bestGap then
					best, bestGap = part, gap
				end
			end
		end
		return best, bestGap
	end
	function BW.buy(itemType)
		local shop, gap = BW.nearestShop()
		if not shop then
			return false, "no shop found"
		end
		if gap > 20 then
			return false, ("shop is %.0f studs away (20 needed)"):format(gap)
		end
		local ok, result = pcall(function()
			return Game.remotes():Get("BedwarsPurchaseItem"):CallServerAsync({ itemType = itemType, shopId = shop.Name }):expect()
		end)
		log(("Buy %s at %s: %s"):format(tostring(itemType), shop.Name, ok and tostring(result ~= nil and result ~= false) or tostring(result)))
		return ok and result ~= nil and result ~= false, result
	end

	-- ── Inventory: AutoSteal, AutoConsume, AutoBuy, ArmorSwitch · World: AutoTool ──
	function Game.shop()
		return cached("BedwarsShop", function()
			return gameRequire(replicatedStorage.TS.games.bedwars.shop["bedwars-shop"]).BedwarsShop
		end)
	end
	function Game.upgradeMeta()
		return cached("TeamUpgradeMeta", function()
			return gameRequire(replicatedStorage.TS.games.bedwars["team-upgrade"]["team-upgrade-meta"]).TeamUpgradeMeta
		end)
	end
	--- The game's own slot mover (the thing behind shift-clicking an item): :transact{operation, slot}.
	function Game.dragging()
		return cached("InventoryDraggingController", function()
			local flamework = gameRequire(replicatedStorage.rbxts_include.node_modules["@flamework"].core.out).Flamework
			setthreadidentity(2)
			local ok, controller = pcall(flamework.resolveDependency, "client/controllers/global/inventory/inventory-dragging-controller@InventoryDraggingController")
			setthreadidentity(8)
			return ok and controller or nil
		end)
	end
	function Game.abilities()
		return cached("AbilityController", function()
			local flamework = gameRequire(replicatedStorage.rbxts_include.node_modules["@flamework"].core.out).Flamework
			setthreadidentity(2)
			local ok, controller = pcall(flamework.resolveDependency, "@easy-games/game-core:client/controllers/ability/ability-controller@AbilityController")
			setthreadidentity(8)
			return ok and controller or nil
		end)
	end
	function Game.apps()
		return cached("AppController", function()
			local flamework = gameRequire(replicatedStorage.rbxts_include.node_modules["@flamework"].core.out).Flamework
			setthreadidentity(2)
			local ok, controller = pcall(flamework.resolveDependency, "@easy-games/game-core:client/controllers/app-controller@AppController")
			setthreadidentity(8)
			return ok and controller or nil
		end)
	end
	local function inventoryState()
		local state = Game.store() and Game.store():getState()
		local observed = state and state.Inventory and state.Inventory.observedInventory
		return observed and observed.inventory or {}, observed or {}, state or {}
	end
	local function carried(itemType)
		local first, total = nil, 0
		for _, item in ipairs(inventoryItems()) do
			if item.itemType == itemType then
				first, total = first or item, total + (item.amount or 1)
			end
		end
		return first, total
	end
	BW.carried = carried
	--- Where an item sits: {container = "hotbar" | "inventory" | "armor", index} from the game's slot list.
	local function slotOf(tool)
		local _, _, state = inventoryState()
		local snapshot = state.Inventory and state.Inventory.slotSnapshot and state.Inventory.slotSnapshot.player
		for _, slot in ipairs(snapshot and snapshot.slots or {}) do
			if slot.tool == tool then
				return slot
			end
		end
		return nil
	end
	local function quickMove(container, index)
		local dragging = Game.dragging()
		if not dragging then
			return false
		end
		-- sendTransaction (not transact): goes straight to the server and answers true when the move happened.
		local ok, result = pcall(function()
			return dragging:sendTransaction({ operation = "quick_move", slot = { container = container, index = index } }, nil):expect()
		end)
		setthreadidentity(8)
		return ok and result == true
	end
	--- Test helper: gets an item onto the hotbar (the slot comes from the game's own slot list, not from the
	--- order of the item list) and into the hand. Returns the name of what is then held.
	function BW.toHotbar(itemType)
		local item = carried(itemType)
		if not item or not item.tool then
			return nil
		end
		for _ = 1, 3 do
			if selectOnHotbar(item.tool) then
				task.wait(0.35)
				local held = hand()
				return held and held.Name
			end
			local where = slotOf(item.tool)
			if where then
				quickMove(where.container, where.index)
			end
			task.wait(0.35)
		end
		local held = hand()
		return held and held.Name
	end
	local function personalFolder()
		local gui = me:FindFirstChildOfClass("PlayerGui")
		local private = gui and gui:FindFirstChild("PrivateInventory")
		local inventories = replicatedStorage:FindFirstChild("Inventories")
		return (private and private:FindFirstChild(me.Name .. "_personal")) or (inventories and inventories:FindFirstChild(me.Name .. "_personal"))
	end
	local function nearTagged(tag, range, accept)
		local _, root = body()
		for _, object in ipairs(game:GetService("CollectionService"):GetTagged(tag)) do
			local part = chestPart(object)
			if root and part and (part.Position - root.Position).Magnitude <= range and (not accept or accept(object)) then
				return object, part
			end
		end
		return nil
	end
	local function screenOpen(name)
		local gui = me:FindFirstChildOfClass("PlayerGui")
		local screen = gui and gui:FindFirstChild(name, true)
		return screen ~= nil
	end

	-- AutoSteal: empties enemy team crates in range (same two chest calls as ChestSteal), remembers what it
	-- took for 5 s and puts those item types in my personal chest when one is in range.
	feature("BwAutoSteal", "AutoSteal", function(undo, entry)
		local collection = game:GetService("CollectionService")
		local pending = {}
		task.spawn(function()
			local nextAt = 0
			while entry.on and B.alive do
				task.wait(0.1)
				local character, root = body()
				local _, _, state = inventoryState()
				if not root or os.clock() < nextAt or not state.Game or state.Game.matchState == 0 then
					continue
				end
				local open = not Config.BwAutoStealGui or screenOpen("ChestApp")
				if not open and #pending == 0 then
					continue
				end
				nextAt = os.clock() + (tonumber(Config.BwAutoStealDelay) or 0)
				local range, mine = tonumber(Config.BwAutoStealRange) or 18, team(me)
				if open then
					for _, crate in ipairs(collection:GetTagged("team-crate")) do
						local part = chestPart(crate)
						local folderValue = crate:FindFirstChild("ChestFolderValue")
						local folder = folderValue and folderValue.Value
						if part and folder and tostring(crate:GetAttribute("Team")) ~= mine and (part.Position - root.Position).Magnitude <= range then
							local observed = character:FindFirstChild("ObservedChestFolder")
							local before = observed and observed.Value
							local any = false
							for _, item in ipairs(folder:GetChildren()) do
								if item:IsA("Accessory") then
									if not any then
										any = true
										pcall(function()
											inventoryRemote("SetObservedChest"):SendToServer(folder)
										end)
									end
									task.spawn(function()
										local ok, result = pcall(function()
											return inventoryRemote("ChestGetItem"):CallServer(folder, item)
										end)
										if ok and result and entry.on then
											BW.state.stolen = (BW.state.stolen or 0) + 1
											table.insert(pending, { type = item.Name, expire = os.clock() + 5 })
										end
									end)
								end
							end
							if any then
								pcall(function()
									inventoryRemote("SetObservedChest"):SendToServer(before)
								end)
							end
						end
					end
				end
				local personal = #pending > 0 and nearTagged("personal-chest", range) and personalFolder()
				if personal then
					local list = pending
					pending = {}
					for _, taken in ipairs(list) do
						local item = carried(taken.type)
						if item and item.tool then
							task.spawn(function()
								local ok, result = pcall(function()
									return inventoryRemote("ChestGiveItem"):CallServer(personal, item.tool)
								end)
								if ok and result then
									BW.state.banked = (BW.state.banked or 0) + 1
								elseif os.clock() < taken.expire and entry.on then
									table.insert(pending, taken)
								end
							end)
						elseif os.clock() < taken.expire then
							table.insert(pending, taken)
						end
					end
				end
			end
		end)
	end)

	-- AutoConsume: StartConsume{item}, the item's own eating time, then ConsumeItem{item}. Apples when health is
	-- under the threshold, a speed potion when no speed effect runs, a shield potion when the shield is empty.
	-- Mushrooms (forest plants) are collected with CollectCollectableEntity{id, collectableName}.
	feature("BwAutoConsume", "AutoConsume", function(undo, entry)
		local busy, picked = {}, {}
		local function consume(item, tries)
			if busy[item.itemType] then
				return
			end
			busy[item.itemType] = true
			local meta = Game.items() and Game.items()[item.itemType]
			local eatTime = meta and meta.consumable and meta.consumable.consumeTime or 0
			for _ = 1, tries do
				local tool = item.tool
				if not entry.on or not tool or not tool.Parent or not body() then
					break
				end
				if not pcall(function()
					Game.remotes():Get("StartConsume"):SendToServer({ item = tool })
				end) then
					break
				end
				task.wait(eatTime)
				if not entry.on or not tool.Parent then
					break
				end
				local ok, result = pcall(function()
					return Game.remotes():Get("ConsumeItem"):CallServer({ item = tool })
				end)
				if ok and result then
					BW.state.consumed = (BW.state.consumed or 0) + 1
					break
				end
				if not ok then
					break
				end
			end
			busy[item.itemType] = nil
		end
		task.spawn(function()
			local nextMushroom = 0
			while entry.on and B.alive do
				task.wait(0.15)
				local character, root = body()
				if not root then
					continue
				end
				local health, most = character:GetAttribute("Health"), character:GetAttribute("MaxHealth")
				local low = type(health) == "number" and type(most) == "number" and most > 0 and health / most <= (tonumber(Config.BwAutoConsumeHealth) or 70) / 100
				if Config.BwAutoConsumeSpeed and not character:GetAttribute("StatusEffect_speed") then
					local potion = carried("speed_potion")
					if potion then
						task.spawn(consume, potion, 4)
					end
				end
				if Config.BwAutoConsumeApple and low then
					local food = carried("orange") or (not character:GetAttribute("StatusEffect_golden_apple") and carried("golden_apple")) or carried("apple")
					if food then
						task.spawn(consume, food, 1)
					end
				end
				if Config.BwAutoConsumeShield and (character:GetAttribute("Shield_POTION") or 0) == 0 then
					local potion = carried("big_shield") or carried("mini_shield")
					if potion then
						task.spawn(consume, potion, 1)
					end
				end
				if Config.BwAutoConsumeMushrooms and os.clock() >= nextMushroom then
					nextMushroom = os.clock() + (tonumber(Config.BwAutoConsumeMushroomDelay) or 0.1)
					local range = tonumber(Config.BwAutoConsumeMushroomRange) or 10
					local hurt = type(health) == "number" and type(most) == "number" and health < most
					for _, plant in ipairs(game:GetService("CollectionService"):GetTagged("forest_environment_plant")) do
						local part = chestPart(plant)
						local id, kind = plant:GetAttribute("Id"), plant:GetAttribute("MushroomType")
						local wanted = (kind == 2 and Config.BwAutoConsumeMushroomSpeed) or (kind == 0 and Config.BwAutoConsumeMushroomHeal and hurt) or (kind == 1 and Config.BwAutoConsumeMushroomShield) or (kind == 3 and Config.BwAutoConsumeMushroomDizzy)
						if part and id and wanted and (picked[plant] or 0) < os.clock() and (part.Position - root.Position).Magnitude <= range then
							picked[plant] = os.clock() + 1
							if Config.BwAutoConsumeAnimation ~= false then
								-- the pickup animation: a punch, and the first-person use-item swing
								pcall(function()
									local types = gameRequire(replicatedStorage.TS.animation["animation-type"]).AnimationType
									gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.shared.util["animation-util"]).AnimationUtil:playAnimation(me.Character, types.PUNCH)
									local viewmodel = Game.controller("ViewmodelController")
									if viewmodel then
										viewmodel:playAnimation(types.FP_USE_ITEM)
									end
								end)
								setthreadidentity(8)
							end
							pcall(function()
								Game.remotes():Get("CollectCollectableEntity"):SendToServer({ id = id, collectableName = plant.Name })
							end)
							BW.state.mushrooms = (BW.state.mushrooms or 0) + 1
						end
					end
				end
			end
		end)
	end)

	-- AutoBuy: within 20 studs of an item shop / upgrade shopkeeper it buys the next tier of armour, sword,
	-- axe and pickaxe (BedwarsPurchaseItem{itemType, shopId}), the chosen team upgrades
	-- (RequestPurchaseTeamUpgrade(upgradeId)) and the "item/amount" entries of the Items list.
	local SWORDS = { "wood_sword", "stone_sword", "iron_sword", "diamond_sword", "emerald_sword" }
	local ARMOURS = { "none", "leather_chestplate", "iron_chestplate", "diamond_chestplate", "emerald_chestplate" }
	local AXES = { "none", "wood_axe", "stone_axe", "iron_axe", "diamond_axe" }
	local PICKAXES = { "none", "wood_pickaxe", "stone_pickaxe", "iron_pickaxe", "diamond_pickaxe" }
	local function tierOf(ladder)
		local best = ladder[1] == "none" and 1 or 0
		local inventory = inventoryState()
		local seen = {}
		for _, item in ipairs(inventory.items or {}) do
			seen[item.itemType] = true
		end
		for _, worn in ipairs(inventory.armor or {}) do
			if type(worn) == "table" then
				seen[worn.itemType] = true
			end
		end
		for index, itemType in ipairs(ladder) do
			if seen[itemType] then
				best = index
			end
		end
		return best
	end
	BW.tierOf = function(name)
		return tierOf(({ sword = SWORDS, armour = ARMOURS, axe = AXES, pickaxe = PICKAXES })[name])
	end
	feature("BwAutoBuy", "AutoBuy", function(undo, entry)
		local function purchase(shopItem, shopId, budget)
			budget[shopItem.currency] -= shopItem.price
			task.spawn(function()
				local ok, result = pcall(function()
					return Game.remotes():Get("BedwarsPurchaseItem"):CallServerAsync({ itemType = shopItem.itemType, shopId = shopId }):expect()
				end)
				if ok and result then
					BW.state.bought = (BW.state.bought or 0) + 1
					log("AutoBuy: bought " .. tostring(shopItem.itemType))
				end
			end)
		end
		local function affordable(shopItem, budget, count)
			if budget[shopItem.currency] == nil then
				local _, amount = carried(shopItem.currency)
				budget[shopItem.currency] = amount
			end
			if shopItem.disabled or shopItem.lockedByForge then
				return false
			end
			-- Kit-only items (LIVE: apple needs the baker kit; the server answers false without it).
			if shopItem.requiresKit and #shopItem.requiresKit > 0 then
				local mine = "," .. tostring(me:GetAttribute("PlayingAsKits") or "") .. ","
				local has = false
				for _, kit in ipairs(shopItem.requiresKit) do
					has = has or mine:find("," .. tostring(kit) .. ",", 1, true) ~= nil
				end
				if not has then
					return false
				end
			end
			return budget[shopItem.currency] >= shopItem.price * (count or 1)
		end
		local function buyLadder(ladder, shopId, budget, isTool)
			local shop = Game.shop()
			local choice
			for index = tierOf(ladder) + 1, #ladder do
				setthreadidentity(2)
				local ok, shopItem = pcall(shop.getShopItem, ladder[index], me)
				setthreadidentity(8)
				if ok and shopItem then
					if affordable(shopItem, budget) then
						-- Smart check: an iron axe / pickaxe or better waits for iron armour and a stone sword.
						if Config.BwAutoBuySmart and isTool and index > 3 then
							if Config.BwAutoBuyArmor and tierOf(ARMOURS) < 3 then
								break
							end
							if Config.BwAutoBuySword and tierOf(SWORDS) < 2 then
								break
							end
						end
						choice = shopItem
					end
					if shopItem.nextTier then
						break
					end
				end
			end
			if choice then
				purchase(choice, shopId, budget)
			end
			return choice ~= nil
		end
		task.spawn(function()
			local nextAt = 0
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				local _, _, state = inventoryState()
				local queue = tostring(state.Game and state.Game.queueType or "")
				if not root or os.clock() < nextAt or not state.Game or state.Game.matchState == 2 or queue == "" or (Config.BwAutoBuyOnlyBedwars and not queue:find("bedwars", 1, true)) then
					continue
				end
				local shopPart = select(2, nearTagged("BedwarsItemShop", 20))
				local upgrader = nearTagged("TeamUpgradeShopkeeper", 20)
				local menu = screenOpen("BedwarsItemShopApp") or screenOpen("TeamUpgradeApp")
				if not (shopPart or upgrader) or (Config.BwAutoBuyGui and not menu) or (not Config.BwAutoBuyGui and menu) then
					continue
				end
				local budget, any = {}, false
				if shopPart then
					local shopId = shopPart.Name
					if Config.BwAutoBuyArmor and buyLadder(ARMOURS, shopId, budget, false) then
						any = true
					end
					if Config.BwAutoBuySword and buyLadder(SWORDS, shopId, budget, false) then
						any = true
					end
					if Config.BwAutoBuyAxe and buyLadder(AXES, shopId, budget, true) then
						any = true
					end
					if Config.BwAutoBuyPickaxe and buyLadder(PICKAXES, shopId, budget, true) then
						any = true
					end
					-- Items list: "item/amount" entries, comma separated (theirs is priority/item/amount/after).
					for text in tostring(Config.BwAutoBuyItems or ""):gmatch("[^,]+") do
						local itemType, wanted = text:gsub("%s", ""):match("^([%w_]+)/(%d+)")
						setthreadidentity(2)
						local ok, shopItem = pcall(Game.shop().getShopItem, itemType, me)
						setthreadidentity(8)
						if itemType and ok and shopItem then
							local have = itemType
							if itemType == "wool_white" then
								local okWool, wool = pcall(Game.shop().getTeamWoolById, me:GetAttribute("Team"))
								have = okWool and wool or itemType
							end
							local _, amount = carried(have)
							local count = math.floor((tonumber(wanted) - amount) / math.max(shopItem.amount or 1, 1))
							if count > 0 and affordable(shopItem, budget, count) then
								for _ = 1, math.min(count, 32) do
									purchase(shopItem, shopId, budget)
								end
								any = true
							end
						end
					end
				end
				if upgrader and Config.BwAutoBuyUpgrades then
					local meta, mine = Game.upgradeMeta(), me:GetAttribute("Team")
					local all = state.Bedwars and state.Bedwars.teamUpgrades
					local owned = all and mine ~= nil and (all[mine] or all[tostring(mine)]) or {}
					for id, upgrade in pairs(meta or {}) do
						local blocked = upgrade.disabledInQueue and table.find(upgrade.disabledInQueue, queue)
						-- one switch per team upgrade, named as the shop names it ("Armor" is the Protection switch)
						local shown = tostring(upgrade.name or id)
						local switch = "BwAutoBuyBuy" .. (shown == "Armor" and "Protection" or shown):gsub("[^%w]", "")
						if Config[switch] == true and not blocked then
							for index = (owned[id] or 0) + 1, #upgrade.tiers do
								local tier = upgrade.tiers[index]
								if not tier.availableOnlyInQueue or table.find(tier.availableOnlyInQueue, queue) then
									local price = { currency = tier.currency or "diamond", price = tier.cost }
									if not affordable(price, budget) then
										break
									end
									budget[price.currency] -= price.price
									task.spawn(pcall, function()
										Game.remotes():Get("RequestPurchaseTeamUpgrade"):CallServerAsync(id)
									end)
									BW.state.upgrades = (BW.state.upgrades or 0) + 1
									any = true
								end
							end
						end
					end
				end
				nextAt = os.clock() + (any and 0.4 or 1)
			end
		end)
	end)

	-- ArmorSwitch: takes armour off / puts the best pieces back on with the game's own shift-click move
	-- (quick_move on the piece's slot, sent with sendTransaction).
	-- "Toggle": worn while an enemy is within Range, off otherwise. "On Key": flips once, then switches off.
	feature("BwArmorSwitch", "ArmorSwitch", function(undo, entry)
		local function bestPieces()
			local best, strength = {}, { [0] = 0, [1] = 0, [2] = 0 }
			local metas = Game.items() or {}
			for _, item in ipairs(inventoryItems()) do
				local armour = metas[item.itemType] and metas[item.itemType].armor
				if armour and strength[armour.slot] and (armour.damageReductionMultiplier or 0) > strength[armour.slot] then
					best[armour.slot], strength[armour.slot] = item, armour.damageReductionMultiplier or 0
				end
			end
			return best
		end
		--- Pieces the server says I wear: [slot 0..2] = true.
		local function wearing()
			local _, _, state = inventoryState()
			local snapshot = state.Inventory and state.Inventory.slotSnapshot and state.Inventory.slotSnapshot.player
			local worn, any = {}, false
			for _, slot in ipairs(snapshot and snapshot.slots or {}) do
				if slot.container == "armor" then
					worn[slot.index], any = true, true
				end
			end
			return worn, any
		end
		local function set(wear)
			local worn = wearing()
			local best = wear and bestPieces() or {}
			for slot = 0, 2 do
				if wear and not worn[slot] and best[slot] then
					local where = slotOf(best[slot].tool)
					if where and where.container ~= "armor" and quickMove(where.container, where.index) then
						BW.state.armorMoves = (BW.state.armorMoves or 0) + 1
					end
				elseif not wear and worn[slot] and quickMove("armor", slot) then
					BW.state.armorMoves = (BW.state.armorMoves or 0) + 1
				end
			end
		end
		task.spawn(function()
			if Config.BwArmorSwitchMode ~= "Toggle" then
				local _, any = wearing()
				set(not any)
				Config.BwArmorSwitch = false
				return
			end
			while entry.on and B.alive do
				task.wait(0.1)
				if body() then
					local list = kitTargets("BwArmorSwitch", tonumber(Config.BwArmorSwitchRange) or 30, false)
					set(#list > 0)
				end
			end
		end)
	end)

	-- AutoTool: holds the right tool for the block you are breaking. The block's item-meta says what breaks
	-- it (block.breakType); the best carried tool is the one with the highest breakBlock[breakType].
	-- "Break": swaps while the mouse button is down on a block. "Look": swaps as soon as you aim at one.
	feature("BwAutoTool", "AutoTool", function(undo, entry)
		local userInput = game:GetService("UserInputService")
		local previous
		local moving = false
		local function select(tool)
			local _, observed = inventoryState()
			for index, slot in ipairs(observed.hotbar or {}) do
				if slot.item and slot.item.tool == tool then
					if observed.hotbarSlot ~= index - 1 then
						Game.store():dispatch({ type = "InventorySelectHotbarSlot", slot = index - 1 })
						setthreadidentity(8)
						BW.state.toolSwaps = (BW.state.toolSwaps or 0) + 1
					end
					return true
				end
			end
			-- Not on the hotbar: bring it onto the hotbar the way a player would, then hold it.
			if moving then
				return false
			end
			moving = true
			task.spawn(function()
				pcall(BW.toHotbar, tool.Name)
				setthreadidentity(8)
				moving = false
			end)
			BW.state.toolSwaps = (BW.state.toolSwaps or 0) + 1
			return true
		end
		local function toolFor(blockName)
			local metas = Game.items() or {}
			local block = metas[blockName] and metas[blockName].block
			local kind = block and block.breakType
			if not kind then
				return nil
			end
			local best, power
			for _, item in ipairs(inventoryItems()) do
				local breaks = metas[item.itemType] and metas[item.itemType].breakBlock
				local value = breaks and breaks[kind]
				if value and item.tool and (not power or value > power) then
					best, power = item.tool, value
				end
			end
			return best
		end
		-- Which block counts, and which tool: the game's own block picker says what the crosshair is on (the
		-- same call its breaking uses), a block marked NoBreak (for everyone or for my team: map blocks,
		-- bedrock, protected beds) is left alone, and the tool is the best one I carry for that block's
		-- break type. No tool for it in my pockets = nothing happens and what I hold stays.
		local function looked()
			local breaker = Game.controller("BlockBreakController")
			local placement = Game.controller("BlockPlacementController")
			local owner = (breaker and breaker.blockBreaker) or (placement and placement.blockPlacer)
			local ok, info = pcall(function()
				return owner.clientManager:getBlockSelector():getMouseInfo(1)
			end)
			setthreadidentity(8)
			return ok and info and info.target and info.target.blockInstance or nil
		end
		local function breakable(block)
			if not block or not block.Parent then
				return false
			end
			if block:GetAttribute("NoBreak") then
				return false
			end
			local team = localPlayer:GetAttribute("Team") or 0
			if block:GetAttribute("Team" .. tostring(team) .. "NoBreak") then
				return false
			end
			-- two cases beyond the reference: blocks only a match host may break (bedrock, barriers) and a bed
			-- under a shield. Players cannot break either, so the held item stays.
			local meta = (Game.items() or {})[block.Name]
			if meta and meta.block and meta.block.breakableOnlyByHosts then
				return false
			end
			if (block:GetAttribute("BedShieldEndTime") or 0) > workspace:GetServerTimeNow() then
				return false
			end
			return true
		end
		local function busyElsewhere()
			return userInput:GetFocusedTextBox() ~= nil or game:GetService("GuiService").MenuIsOpen
		end
		local watched, readyAt, lastSwap = nil, 0, 0
		BW.state.toolSkips = BW.state.toolSkips or 0
		undo(runService.Heartbeat:Connect(function()
			local _, root = body()
			if not root or busyElsewhere() then
				return
			end
			local look = Config.BwAutoToolMode == "Look"
			local held = hand()
			local metas = Game.items() or {}
			-- Both modes only act while a breaking tool (pickaxe, axe, shears) is already in hand: with a sword,
			-- a block or an empty hand a look at or a click on a block changes nothing. (Owner's rule, 2026-12-20;
			-- the reference checks this in Look mode, and in Break mode only its break routine calls in.)
			local heldMeta = held and metas[held.Name]
			if not (heldMeta and heldMeta.breakBlock) then
				watched, previous = nil, nil
				return
			end
			if not look and not userInput:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				watched = nil
				return
			end
			local block = looked()
			if block and not breakable(block) then
				if watched ~= block then
					BW.state.toolSkips += 1
					BW.state.toolLastSkip = block.Name
				end
				watched = block
				return
			end
			if not block then
				watched = nil
				if look and Config.BwAutoToolBack and previous then
					if previous.Parent then
						select(previous)
					end
					previous = nil
				elseif not look then
					previous = nil
				end
				return
			end
			if look then
				-- the same block has to stay under the crosshair for the delay (rolled between the two values)
				if watched ~= block then
					watched, readyAt = block, os.clock() + between("BwAutoToolDelayMin", "BwAutoToolDelayMax")
					return
				end
				if os.clock() < readyAt then
					return
				end
			end
			watched = block
			local tool = toolFor(block.Name)
			if tool and held ~= tool and os.clock() - lastSwap > 0.35 then
				lastSwap = os.clock()
				previous = previous or held
				BW.state.toolLastBlock, BW.state.toolLastTool = block.Name, tool.Name
				select(tool)
			end
		end))
	end)

	-- ── Inventory: AutoBank, AutoHotbar · World: Nuker ──
	local function sendMove(transaction)
		local dragging = Game.dragging()
		if not dragging then
			return false
		end
		local ok, result = pcall(function()
			return dragging:sendTransaction(transaction, nil):expect()
		end)
		setthreadidentity(8)
		return ok and result == true
	end
	local function listed(text, name)
		local wanted = "," .. tostring(text or ""):gsub("%s", "") .. ","
		return wanted:find("," .. name .. ",", 1, true) ~= nil
	end
	--- "wool_blue" -> "wool": one whitelist word covers every wool colour.
	local function bankName(itemType)
		return itemType:find("wool_", 1, true) and "wool" or itemType
	end

	-- AutoBank: near my personal chest every whitelisted stack goes in (ChestGiveItem); what I take out myself
	-- stays out for 6 s. "Withdraw at shop": near a shop within chest range everything whitelisted comes back
	-- out (ChestGetItem). A purchase that my pockets cannot pay but pockets + bank can is paid from the bank
	-- (the purchase call waits for the withdrawal).
	feature("BwAutoBank", "AutoBank", function(undo, entry)
		local hold, sending, lastBank = {}, {}, {}
		local function banked(folder, itemType)
			local list, total = {}, 0
			for _, item in ipairs(folder:GetChildren()) do
				if item.Name == itemType then
					table.insert(list, item)
					total += item:GetAttribute("Amount") or 1
				end
			end
			return list, total
		end
		local function range()
			return tonumber(Config.BwAutoBankRange) or 19
		end
		local function withdraw(folder, itemType, seconds)
			hold[itemType] = os.clock() + seconds
			for _, item in ipairs((banked(folder, itemType))) do
				pcall(function()
					inventoryRemote("ChestGetItem"):CallServer(folder, item)
				end)
				BW.state.bankOut = (BW.state.bankOut or 0) + 1
			end
		end
		--- Called before a purchase: pulls `currency` from the bank when that makes the price payable.
		local function cover(currency, price)
			local _, held = carried(currency)
			local folder = personalFolder()
			if held >= price or not folder or not nearTagged("personal-chest", range()) then
				return
			end
			local _, inBank = banked(folder, currency)
			if held + inBank < price then
				return
			end
			withdraw(folder, currency, 5)
			local limit = os.clock() + 1.5
			repeat
				task.wait()
			until select(2, carried(currency)) >= price or os.clock() > limit
		end
		BW.bankCover = cover
		--- "Withdraw now": everything on the whitelist comes out of the personal chest, when it is in range.
		function BW.bankWithdrawNow()
			local folder = personalFolder()
			if not folder or not nearTagged("personal-chest", range()) then
				pcall(function()
					UI.toast("AutoBank", "Not near your personal chest", 5)
				end)
				return false
			end
			local seen = {}
			for _, item in ipairs(folder:GetChildren()) do
				if not seen[item.Name] and listed(Config.BwAutoBankItems, bankName(item.Name)) then
					seen[item.Name] = true
					withdraw(folder, item.Name, 6)
				end
			end
			return true
		end
		undo(function()
			BW.bankCover = nil
			BW.bankWithdrawNow = nil
		end)
		-- The game's own shop buttons: wrap the purchase call so it first pulls the price from the bank.
		pcall(function()
			local remote = Game.remotes():Get("BedwarsPurchaseItem")
			local meta = getmetatable(remote)
			local promise = gameRequire(replicatedStorage.rbxts_include.RuntimeLib).Promise
			if type(meta) ~= "table" or type(rawget(meta, "CallServerAsync")) ~= "function" or not promise then
				return
			end
			swap(undo, meta, "CallServerAsync", function(original)
				return function(self, payload, ...)
					local extra = table.pack(...)
					if not entry.on or type(self) ~= "table" or rawget(self, "name") ~= "BedwarsPurchaseItem" or type(payload) ~= "table" or type(payload.itemType) ~= "string" then
						return original(self, payload, ...)
					end
					return promise.new(function(resolve)
						pcall(function()
							setthreadidentity(2)
							local ok, shopItem = pcall(Game.shop().getShopItem, payload.itemType, me)
							setthreadidentity(8)
							if ok and shopItem and shopItem.currency and shopItem.price then
								cover(shopItem.currency, shopItem.price)
							end
						end)
						resolve(original(self, payload, table.unpack(extra, 1, extra.n)))
					end)
				end
			end)
		end)
		-- Counts above the hotbar.
		local label
		pcall(function()
			local gui = Instance.new("ScreenGui")
			gui.Name = "BwBank"
			gui.ResetOnSpawn = false
			gui.DisplayOrder = 5
			label = Instance.new("TextLabel")
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.Position = UDim2.new(0.5, 0, 1, -135)
			label.Size = UDim2.fromOffset(420, 20)
			label.BackgroundTransparency = 1
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.3
			label.Font = Enum.Font.Arial
			label.TextSize = 15
			label.Text = ""
			label.Parent = gui
			gui.Parent = gethui and gethui() or game:GetService("CoreGui")
			undo(gui)
		end)
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				local folder = personalFolder()
				if label then
					label.Visible = Config.BwAutoBankDisplay == true
					if folder and label.Visible then
						local counts, parts = {}, {}
						for _, item in ipairs(folder:GetChildren()) do
							local name = bankName(item.Name)
							counts[name] = (counts[name] or 0) + (item:GetAttribute("Amount") or 1)
						end
						for name in tostring(Config.BwAutoBankItems or ""):gmatch("[^,%s]+") do
							table.insert(parts, name .. " " .. (counts[name] or 0))
						end
						label.Text = "Bank: " .. table.concat(parts, "  ·  ")
					end
				end
				local _, _, state = inventoryState()
				if not root or not folder or not state.Game or state.Game.matchState == 0 or not nearTagged("personal-chest", range()) then
					continue
				end
				-- Something I took out stays out for 6 s.
				local now = {}
				for _, item in ipairs(folder:GetChildren()) do
					now[item.Name] = (now[item.Name] or 0) + (item:GetAttribute("Amount") or 1)
				end
				for name, amount in pairs(lastBank) do
					if (now[name] or 0) < amount then
						hold[name] = math.max(hold[name] or 0, os.clock() + 6)
					end
				end
				lastBank = now
				local shopping = screenOpen("BedwarsItemShopApp") or screenOpen("TeamUpgradeApp")
				local atShop = Config.BwAutoBankWithdraw and (nearTagged("BedwarsItemShop", 20) or nearTagged("TeamUpgradeShopkeeper", 20))
				if atShop then
					for _, item in ipairs(folder:GetChildren()) do
						if listed(Config.BwAutoBankItems, bankName(item.Name)) and (hold[item.Name] or 0) < os.clock() then
							task.spawn(withdraw, folder, item.Name, 3)
						end
					end
				elseif not shopping and not screenOpen("ChestApp") then
					for _, item in ipairs(inventoryItems()) do
						local tool = item.tool
						if tool and not sending[tool] and listed(Config.BwAutoBankItems, bankName(item.itemType)) and (hold[item.itemType] or 0) < os.clock() then
							sending[tool] = true
							task.spawn(function()
								local ok, result = pcall(function()
									return inventoryRemote("ChestGiveItem"):CallServer(folder, tool)
								end)
								sending[tool] = nil
								if ok and result then
									BW.state.bankIn = (BW.state.bankIn or 0) + 1
								else
									hold[item.itemType] = os.clock() + 0.75
								end
							end)
						end
					end
				end
			end
		end)
	end)

	-- AutoHotbar: puts items on the hotbar slots you list ("1=diamond_sword,2=wool_white,..."). The names
	-- diamond_sword / diamond_pickaxe / diamond_axe / wood_bow / wool_white mean "my best sword / pickaxe /
	-- axe / bow / my smallest block stack". Moves are the game's swap_hotbar; Clear Hotbar shift-clicks the rest out.
	feature("BwAutoHotbar", "AutoHotbar", function(undo, entry)
		local function best(ladder, fallback)
			local have = {}
			for _, item in ipairs(inventoryItems()) do
				have[item.itemType] = true
			end
			local found = fallback
			for _, itemType in ipairs(ladder) do
				if have[itemType] then
					found = itemType
				end
			end
			return found
		end
		local function resolve(name)
			if name == "diamond_sword" then
				return best(SWORDS, "wood_sword")
			elseif name == "diamond_pickaxe" then
				return best(PICKAXES, "wood_pickaxe")
			elseif name == "diamond_axe" then
				return best(AXES, "wood_axe")
			elseif name == "wood_bow" then
				local list = launchers()
				return list[1] and list[1].item.itemType or "wood_bow"
			elseif name == "wool_white" then
				local metas, smallest, count = Game.items() or {}, nil, math.huge
				for _, item in ipairs(inventoryItems()) do
					local block = metas[item.itemType] and metas[item.itemType].block
					if block and not block.seeThrough and (item.amount or 0) < count then
						smallest, count = item.itemType, item.amount or 0
					end
				end
				return smallest or name
			end
			return name
		end
		local function slots()
			local _, _, state = inventoryState()
			local snapshot = state.Inventory and state.Inventory.slotSnapshot and state.Inventory.slotSnapshot.player
			return snapshot and snapshot.slots or {}
		end
		local function arrange()
			local want, wantedTypes = {}, {}
			for index, name in tostring(Config.BwAutoHotbarLayout or ""):gsub("%s", ""):gmatch("(%d)=([%w_]+)") do
				local slot = tonumber(index)
				if slot >= 1 and slot <= 9 then
					want[slot] = resolve(name)
					wantedTypes[want[slot]] = true
				end
			end
			local placed = {}
			for _, slot in ipairs(slots()) do
				if slot.container == "hotbar" and want[slot.index + 1] == slot.itemType then
					placed[slot.index] = true
				end
			end
			for index = 1, 9 do
				local itemType = want[index]
				if itemType and not placed[index - 1] and entry.on then
					local from
					for _, slot in ipairs(slots()) do
						if slot.itemType == itemType and slot.container ~= "armor" and not (slot.container == "hotbar" and placed[slot.index]) then
							from = slot
							break
						end
					end
					if from and sendMove({ operation = "swap_hotbar", slot = { container = from.container, index = from.index }, target = { container = "hotbar", index = index - 1 } }) then
						placed[index - 1] = true
						BW.state.hotbarMoves = (BW.state.hotbarMoves or 0) + 1
						task.wait(0.15)
					end
				end
			end
			if Config.BwAutoHotbarClear then
				for _, slot in ipairs(table.clone(slots())) do
					if slot.container == "hotbar" and not wantedTypes[slot.itemType] and entry.on then
						sendMove({ operation = "quick_move", slot = { container = "hotbar", index = slot.index } })
					end
				end
			end
		end
		task.spawn(function()
			if Config.BwAutoHotbarMode == "On Key" then
				pcall(arrange)
				Config.BwAutoHotbar = false
				return
			end
			local seen
			while entry.on and B.alive do
				-- Re-arranges when what I carry changes.
				local parts = {}
				for _, slot in ipairs(slots()) do
					table.insert(parts, slot.itemType .. slot.container .. slot.index)
				end
				table.sort(parts)
				local now = table.concat(parts, "|") .. tostring(Config.BwAutoHotbarLayout)
				if now ~= seen and body() then
					pcall(arrange)
					seen = nil
					task.wait(0.3)
					parts = {}
					for _, slot in ipairs(slots()) do
						table.insert(parts, slot.itemType .. slot.container .. slot.index)
					end
					table.sort(parts)
					seen = table.concat(parts, "|") .. tostring(Config.BwAutoHotbarLayout)
				end
				task.wait(0.25)
			end
		end)
	end)

	-- Breaking a block the way the game does: BlockEngineRemotes DamageBlock{blockRef = {blockPosition},
	-- hitPosition, hitNormal}; the right tool is put in hand on the server first (SetInvItem).
	function Game.blockRemotes()
		return cached("BlockEngineRemotes", function()
			return gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["block-engine"].out.shared.remotes).BlockEngineRemotes.Client
		end)
	end
	local function breakTool(blockName)
		local metas = Game.items() or {}
		local block = metas[blockName] and metas[blockName].block
		local kind = block and block.breakType
		local best, power
		for _, item in ipairs(inventoryItems()) do
			local breaks = metas[item.itemType] and metas[item.itemType].breakBlock
			local value = breaks and (breaks[kind or "stone"] or breaks.stone)
			if value and item.tool and (not power or value > power) then
				best, power = item.tool, value
			end
		end
		return best
	end
	--- One hit on the block at `part`. Returns the server's answer ("destroyed", "cancelled", ...) or nil.
	local function hitBlock(part, serverHand)
		local engine = Game.blockEngine()
		local character, root = body()
		if not engine or not root or me:GetAttribute("DenyBlockBreak") then
			return nil, "not allowed to break"
		end
		local cell = engine:getBlockPosition(part.Position)
		local okBreakable, breakable = pcall(function()
			return engine:isBlockBreakable({ blockPosition = cell }, me)
		end)
		setthreadidentity(8)
		if not okBreakable or not breakable then
			return nil, "game says not breakable"
		end
		local tool = breakTool(part.Name)
		local holder = character:FindFirstChild("HandInvItem")
		if tool and holder and holder.Value ~= tool then
			local ok, result = pcall(function()
				return Game.remotes():Get("SetInvItem"):CallServerAsync({ hand = tool }):expect()
			end)
			setthreadidentity(8)
			if not ok or result == false then
				return nil, "tool switch refused: " .. tostring(result)
			end
			-- as the reference does: my own copy of "what is in my hand" follows, so the tool shows in the hand and
			-- the next hit does not ask for the same switch again
			pcall(function()
				if holder.Parent then
					holder.Value = tool
				end
			end)
			BW.state.nukerSwaps = (BW.state.nukerSwaps or 0) + 1
		end
		local ok, result = pcall(function()
			return Game.blockRemotes():Get("DamageBlock"):CallServerAsync({ blockRef = { blockPosition = cell }, hitPosition = cell * 3, hitNormal = Vector3.new(0, 1, 0) }):expect()
		end)
		setthreadidentity(8)
		if not ok then
			return nil, "call failed: " .. tostring(result)
		end
		return result, nil
	end
	BW.hitBlock = hitBlock

	--- A small progress bar under the crosshair: update(fraction 0..1, text) shows it, update(nil) hides it.
	local function screenBar(undo, name, offsetY)
		local back
		return function(part, text)
			if part == nil then
				if back then
					back.Visible = false
				end
				return
			end
			if not back then
				local gui = Instance.new("ScreenGui")
				gui.Name, gui.ResetOnSpawn = "BwBar" .. name, false
				back = Instance.new("Frame")
				back.AnchorPoint, back.Position, back.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, offsetY or 60), UDim2.fromOffset(180, 16)
				back.BackgroundColor3, back.BackgroundTransparency, back.BorderSizePixel = Color3.fromRGB(26, 25, 26), 0.25, 0
				Instance.new("UICorner", back).CornerRadius = UDim.new(0, 4)
				local fill = Instance.new("Frame")
				fill.Name, fill.Size, fill.BorderSizePixel, fill.BackgroundColor3 = "Fill", UDim2.fromScale(0, 1), 0, Color3.fromRGB(5, 133, 104)
				Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)
				fill.Parent = back
				local label = Instance.new("TextLabel")
				label.Name, label.Size, label.BackgroundTransparency, label.TextColor3, label.TextSize, label.Font = "Text", UDim2.fromScale(1, 1), 1, Color3.new(1, 1, 1), 12, Enum.Font.Arial
				label.Parent = back
				back.Parent = gui
				gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
				undo(gui)
			end
			back.Visible = true
			back.Fill.Size = UDim2.fromScale(math.clamp(part, 0, 1), 1)
			back.Text.Text = text or ("%s %d%%"):format(name, math.clamp(part, 0, 1) * 100)
		end
	end
	-- Nuker: breaks beds / tesla traps / beehives / iron ore / listed blocks around you. Legit mode (their
	-- default) breaks what covers a bed first (the first block a line from your head to the bed meets) and only
	-- inside the view angle.
	feature("BwNuker", "Nuker", function(undo, entry)
		local dealt = setmetatable({}, { __mode = "k" })
		local breakBar, breakBarUntil = screenBar(undo, "Breaker", 84), 0
		local collection = game:GetService("CollectionService")
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		-- The map has tens of thousands of tagged blocks (LIVE: one pass took ~3.7 s), so the wanted ones are
		-- collected once in slices and then kept up to date from the tag's added / removed signals.
		local pool, poolKey = {}, nil
		local skip = setmetatable({}, { __mode = "k" })
		local function wantedNames()
			local wanted = {}
			if Config.BwNukerTesla then
				wanted.tesla_trap = true
			end
			if Config.BwNukerBeehive then
				wanted.beehive = true
			end
			if Config.BwNukerOre then
				wanted.iron_ore = true
			end
			if Config.BwNukerLuckyBlocks then
				-- every lucky block kind the game has an item for
				for name in pairs(Game.items() or {}) do
					if type(name) == "string" and name:find("lucky_block", 1, true) then
						wanted[name] = true
					end
				end
			end
			for name in tostring(Config.BwNukerBlocks or ""):gmatch("[^,%s]+") do
				wanted[name] = true
			end
			return wanted
		end
		local poolWanted = {}
		-- what is drawn: a red box on the block being broken, a blue one on the bed it covers, and my own health bar
		local overlay = Instance.new("Folder")
		overlay.Name = "PotentNuker"
		overlay.Parent = (gethui and gethui()) or game:GetService("CoreGui")
		undo(overlay)
		local function box(color)
			local outline = Instance.new("SelectionBox")
			outline.Color3, outline.LineThickness, outline.SurfaceColor3, outline.SurfaceTransparency = color, 0.04, color, 0.8
			outline.Parent = overlay
			return outline
		end
		local targetBox, bedBox = box(Color3.fromRGB(229, 72, 77)), box(Color3.fromRGB(70, 130, 255))
		local bar = Instance.new("BillboardGui")
		bar.Size, bar.AlwaysOnTop, bar.StudsOffset, bar.Enabled = UDim2.fromScale(4, 0.5), true, Vector3.new(0, 2.6, 0), false
		local back = Instance.new("Frame")
		back.Size, back.BackgroundColor3, back.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(22, 33, 42), 0
		back.Parent = bar
		local fill = Instance.new("Frame")
		fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(70, 196, 126), 0
		fill.Parent = back
		bar.Parent = overlay
		local barUntil, nextHit = 0, 0
		local handChanged, lastHitAt = false, 0
		local function show(target, bed)
			local on = Config.BwNukerBox ~= false
			targetBox.Adornee = on and target or nil
			bedBox.Adornee = on and bed ~= target and bed or nil
		end
		undo(collection:GetInstanceAddedSignal("block"):Connect(function(block)
			if poolWanted[block.Name] then
				pool[block] = true
			end
		end))
		undo(collection:GetInstanceRemovedSignal("block"):Connect(function(block)
			pool[block] = nil
		end))
		task.spawn(function()
			while entry.on and B.alive do
				local key = table.concat({ tostring(Config.BwNukerTesla), tostring(Config.BwNukerBeehive), tostring(Config.BwNukerOre), tostring(Config.BwNukerLuckyBlocks), tostring(Config.BwNukerBlocks) }, "|")
				if key ~= poolKey then
					poolKey = key
					poolWanted = wantedNames()
					local fresh = {}
					if next(poolWanted) then
						for index, block in ipairs(collection:GetTagged("block")) do
							if poolWanted[block.Name] then
								fresh[block] = true
							end
							if index % 4000 == 0 then
								task.wait()
							end
						end
					end
					pool = fresh
				end
				task.wait(0.5)
			end
		end)
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(1 / math.clamp(tonumber(Config.BwNukerRate) or 60, 1, 120))
				if os.clock() > barUntil then
					bar.Enabled = false
				end
				local character, root = body()
				local camera = workspace.CurrentCamera
				if not root or not camera then
					continue
				end
				if Config.BwNukerTools then
					local _, meta = hand()
					if not (meta and meta.breakBlock) then
						continue
					end
				end
				local range = tonumber(Config.BwNukerRange) or 30
				local noBreak = "Team" .. tostring(me:GetAttribute("Team") or -1) .. "NoBreak"
				local head = character:FindFirstChild("Head")
				local eye = head and head.Position or root.Position
				local look = camera.CFrame.LookVector
				local legit = Config.BwNukerLegit
				local cosine = math.cos(math.rad(tonumber(Config.BwNukerAngle) or 60))
				local now = workspace:GetServerTimeNow()
				local best, bestScore
				local function consider(block)
					if not block:IsA("BasePart") or block:GetAttribute(noBreak) or block:GetAttribute("NoBreak") == true or (block:GetAttribute("BedShieldEndTime") or 0) > now or (skip[block] or 0) > os.clock() then
						return
					end
					local placer = block:GetAttribute("PlacedByUserId")
					if placer == me.UserId and not Config.BwNukerOwn then
						return
					end
					local owner = placer and players:GetPlayerByUserId(placer)
					if owner and owner ~= me and team(owner) == team(me) then
						return
					end
					local offset = block.Position - root.Position
					if offset.Magnitude > range then
						return
					end
					if legit and (tonumber(Config.BwNukerAngle) or 60) < 180 and (block.Position - eye).Unit:Dot(look) < cosine then
						return
					end
					local score = offset.Magnitude
					if Config.BwNukerCrosshair then
						score = 1 - (block.Position - eye).Unit:Dot(look)
					elseif Config.BwNukerSort ~= "Distance" then
						-- weakest first, the nearer one when two are as weak
						score = (tonumber(block:GetAttribute("Health")) or 1000000) + offset.Magnitude / 1000
					end
					if not bestScore or score < bestScore then
						best, bestScore = block, score
					end
				end
				if Config.BwNukerBeds then
					for _, bed in ipairs(collection:GetTagged("bed")) do
						consider(bed)
					end
				end
				local size = 0
				for _ in pairs(pool) do
					size += 1
				end
				BW.state.nukerPool = size
				for block in pairs(pool) do
					if block.Parent then
						consider(block)
					else
						pool[block] = nil
					end
				end
				if not best then
					show(nil, nil)
					-- nothing left to break: the hand goes back to what the hotbar says I hold (a sword stays a sword)
					if handChanged and os.clock() - lastHitAt > 0.5 then
						handChanged = false
						pcall(function()
							local _, observed = inventoryState()
							local slot = observed and observed.hotbar and observed.hotbar[(observed.hotbarSlot or 0) + 1]
							local mine = slot and slot.item and slot.item.tool
							local holder = character:FindFirstChild("HandInvItem")
							if holder and holder.Value ~= mine then
								local ok, result = pcall(function()
									return Game.remotes():Get("SetInvItem"):CallServerAsync({ hand = mine }):expect()
								end)
								setthreadidentity(8)
								if ok and result ~= false and holder.Parent then
									holder.Value = mine
								end
							end
						end)
						setthreadidentity(8)
					end
					continue
				end
				-- never in the middle of a fight: not within 0.4 s of my last sword hit (the reference's rule)
				local swords = Game.controller("SwordController")
				setthreadidentity(8)
				if swords and workspace:GetServerTimeNow() - (tonumber(swords.lastAttack) or 0) <= 0.4 then
					continue
				end
				local target = best
				if legit and collection:HasTag(best, "bed") then
					-- What covers the bed goes first.
					params.FilterDescendantsInstances = { character }
					local hit = workspace:Raycast(eye, best.Position - eye, params)
					if hit and hit.Instance ~= best and not hit.Instance:IsDescendantOf(best) and collection:HasTag(hit.Instance, "block") then
						target = hit.Instance
					end
				end
				if Config.BwNukerPlayerCheck then
					-- someone standing between me and the block: leave it for now
					local bodies = {}
					for _, player in ipairs(players:GetPlayers()) do
						if player ~= me and player.Character then
							table.insert(bodies, player.Character)
						end
					end
					if #bodies > 0 then
						local only = RaycastParams.new()
						only.FilterType = Enum.RaycastFilterType.Include
						only.FilterDescendantsInstances = bodies
						if workspace:Raycast(eye, target.Position - eye, only) then
							show(nil, nil)
							BW.state.nukerBlocked = (BW.state.nukerBlocked or 0) + 1
							continue
						end
					end
				end
				show(target, best)
				if os.clock() < nextHit then
					continue
				end
				local tool = breakTool(target.Name)
				local holder = character:FindFirstChild("HandInvItem")
				if tool and holder and holder.Value ~= tool then
					local pause = between("BwNukerSwitchLow", "BwNukerSwitchHigh")
					if pause > 0 then
						task.wait(pause)
					end
					if Config.BwNukerLegitSwitch then
						-- on my own screen too: the hotbar slot with the tool, and a tool that is not on the hotbar is
						-- brought onto it first, the way a player would
						if not selectOnHotbar(tool) then
							pcall(BW.toHotbar, tool.Name)
							setthreadidentity(8)
							task.wait(0.15)
							selectOnHotbar(tool)
						end
						local waited = os.clock() + 0.4
						while holder.Value ~= tool and os.clock() < waited do
							task.wait()
						end
					else
						handChanged = true
					end
				end
				lastHitAt = os.clock()
				local healthBefore = tonumber(target:GetAttribute("Health"))
				-- the Health attribute only moves when the game's own breaker hits; for hits sent from here the
				-- damage is the game's own figure for this tool and block, added up per block
				local perHit = 0
				pcall(function()
					local engine = Game.blockEngine()
					perHit = tonumber(engine:calculateBlockDamage(me, { blockPosition = engine:getBlockPosition(target.Position) })) or 0
				end)
				setthreadidentity(8)
				local result, why = hitBlock(target)
				if result == "damaged" then
					dealt[target] = (dealt[target] or 0) + perHit
				end
				nextHit = os.clock() + math.max(tonumber(Config.BwNukerDelay) or 0.25, 0.03)
				if result and result ~= "cancelled" then
					local breakController = Game.controller("BlockBreakController")
					local breaker = breakController and breakController.blockBreaker
					local engine = Game.blockEngine()
					local cell = engine and engine:getBlockPosition(target.Position)
					if Config.BwNukerEffects ~= false and cell then
						local health = target.Parent and tonumber(target:GetAttribute("Health")) or 0
						local most = tonumber(target:GetAttribute("MaxHealth")) or healthBefore or health
						if health >= (healthBefore or health) and (dealt[target] or 0) > 0 then
							health = math.max((most or health) - dealt[target], 0)
						end
						if result == "destroyed" then
							health = 0
						end
						if Config.BwNukerShowBlockBreaking then
							-- Show block breaking: how far through the current block the breaker is
							local _, mine = body()
							if mine and (target.Position - mine.Position).Magnitude <= 30 and most and most > 0 then
								breakBar(math.clamp(1 - health / most, 0, 0.99), nil)
								breakBarUntil = os.clock() + 1.2
								task.delay(1.25, function()
									if os.clock() >= breakBarUntil then
										breakBar(nil)
									end
								end)
							end
						end
						if Config.BwNukerCustomBar ~= false then
							if most and most > 0 and result ~= "destroyed" then
								bar.Adornee, bar.Enabled = target, true
								fill.Size = UDim2.fromScale(math.clamp(health / most, 0, 1), 1)
								barUntil = os.clock() + 1.5
							else
								bar.Enabled = false
							end
						elseif breaker and type(breaker.updateHealthbar) == "function" then
							pcall(breaker.updateHealthbar, breaker, { blockPosition = cell }, health, most or health, math.max((healthBefore or health) - health, 0), target)
							setthreadidentity(8)
						end
						local effect = breaker and breaker.breakEffect
						if effect then
							pcall(function()
								if result == "destroyed" then
									effect:playBreak(target.Name, cell, me)
								else
									effect:playHit(target.Name, cell, me)
								end
							end)
							setthreadidentity(8)
						end
					end
					local animation = Config.BwNukerAnimation
					if animation == "Minimal" or animation == "Full" then
						-- the game's own block-hit swing; Minimal cuts it off right after it starts
						pcall(function()
							local util = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.shared.util["animation-util"]).AnimationUtil
							setthreadidentity(2)
							local track = util:playAnimation(me, engine:getAnimationController():getAssetId(1))
							setthreadidentity(8)
							if animation == "Minimal" and track then
								task.delay(0.1, function()
									pcall(function()
										track:Stop(0.05)
									end)
								end)
							end
						end)
						setthreadidentity(8)
					end
				end
				BW.state.nukerTarget = target.Name .. (why and (" (" .. why .. ")") or "")
				if not result or result == "cancelled" then
					-- Not breakable right now (protected, too far for the server): look at the others for 3 s.
					skip[target] = os.clock() + 3
				end
				if result then
					BW.state.nukerHits = (BW.state.nukerHits or 0) + 1
					BW.state.nukerLast = target.Name .. ": " .. tostring(result)
					if result == "destroyed" then
						BW.state.nukerBroken = (BW.state.nukerBroken or 0) + 1
					end
				end
			end
		end)
	end)

	-- ── World: BedProtector, Block-In, CrosshairPlace, BedAssist ──
	local function blockAt(point)
		local engine = Game.blockEngine()
		return engine and engine:getStore():getBlockAt(engine:getBlockPosition(point)) or nil
	end
	--- Blocks I carry: {type, health, amount}, strongest first (or weakest first).
	local function buildBlocks(woolOnly, blacklist, weakestFirst)
		local metas, list = Game.items() or {}, {}
		for _, item in ipairs(inventoryItems()) do
			local block = metas[item.itemType] and metas[item.itemType].block
			local wool = item.itemType:find("wool", 1, true) ~= nil
			if block and (not woolOnly or wool) and (woolOnly or not listed(blacklist, wool and "wool" or item.itemType)) then
				table.insert(list, { type = item.itemType, health = block.health or 0, amount = item.amount or 0 })
			end
		end
		table.sort(list, function(a, b)
			if weakestFirst then
				return a.health < b.health
			end
			return a.health > b.health
		end)
		return list
	end
	local PLACE_GAP = 1 / 12
	--- Places `offsets` (world points) with the listed blocks, one per place tick. Returns how many were sent.
	local function placeAll(points, blocks, entry, pick, gap)
		local sent = 0
		for index, point in ipairs(points) do
			if not entry.on or not body() then
				break
			end
			if not blockAt(point) then
				local choice
				local first = pick and pick(index) or 1
				for step = 0, #blocks - 1 do
					local candidate = blocks[(first + step - 1) % #blocks + 1]
					if candidate.amount > 0 then
						choice = candidate
						break
					end
				end
				if not choice then
					break
				end
				if BW.placeAt(point, choice.type) then
					choice.amount -= 1
					sent += 1
					task.wait(gap or PLACE_GAP)
				end
			end
		end
		return sent
	end
	--- Layer L of their bed pyramid, as offsets in the bed's own space (the bed is two cells long).
	local function pyramid(layer)
		local offsets = {}
		for ring = layer, 0, -1 do
			local y = (layer - ring) * 3
			for side = ring, 0, -1 do
				local x, front, back = side * 3, (ring + 1 - side) * 3, -(ring - side) * 3
				table.insert(offsets, Vector3.new(x, y, front))
				table.insert(offsets, Vector3.new(-x, y, front))
				table.insert(offsets, Vector3.new(x, y, back))
				table.insert(offsets, Vector3.new(-x, y, back))
			end
		end
		return offsets
	end
	local function myBed(range)
		local _, root = body()
		local mine = "Team" .. tostring(me:GetAttribute("Team") or -1) .. "NoBreak"
		for _, bed in ipairs(game:GetService("CollectionService"):GetTagged("bed")) do
			if root and bed:IsA("BasePart") and bed:GetAttribute(mine) and (bed.Position - root.Position).Magnitude < range then
				return bed
			end
		end
		return nil
	end
	local function enemyBed(range)
		local _, root = body()
		local mine = "Team" .. tostring(me:GetAttribute("Team") or -1) .. "NoBreak"
		local best, gap
		for _, bed in ipairs(game:GetService("CollectionService"):GetTagged("bed")) do
			if root and bed:IsA("BasePart") and not bed:GetAttribute(mine) and (bed:GetAttribute("BedShieldEndTime") or 0) <= workspace:GetServerTimeNow() then
				local distance = (bed.Position - root.Position).Magnitude
				if distance < range and (not gap or distance < gap) then
					best, gap = bed, distance
				end
			end
		end
		return best, gap
	end

	-- BedProtector (Build): layers of blocks around my own bed, strongest block on the inner layer.
	feature("BwBedProtector", "BedProtector", function(undo, entry)
		local collection = game:GetService("CollectionService")
		-- Patch mode: every block that disappears inside the defense radius of my bed is remembered and put back
		local broken = {}
		local function whitelisted(name)
			local list = tostring(Config.BwBedProtectorWhitelist or "wool,obsidian")
			for word in list:gmatch("[^,%s]+") do
				if name:find(word, 1, true) then
					return true
				end
			end
			return list:gsub("[,%s]", "") == ""
		end
		undo(collection:GetInstanceRemovedSignal("block"):Connect(function(block)
			if Config.BwBedProtectorMode ~= "Patch" or not block:IsA("BasePart") then
				return
			end
			local bed = myBed(200)
			if bed and (block.Position - bed.Position).Magnitude <= (tonumber(Config.BwBedProtectorRadius) or 15) and whitelisted(block.Name) then
				table.insert(broken, { point = block.Position, type = block.Name, at = os.clock() })
				BW.state.bedBroken = (BW.state.bedBroken or 0) + 1
			end
		end))
		--- How many whole layers already stand around the bed (a layer counts when most of its cells are filled).
		local function standing(bed)
			local count = 0
			for layer = 1, 6 do
				local cells, filled = 0, 0
				for _, offset in ipairs(pyramid(layer)) do
					cells += 1
					if blockAt(bed.CFrame:PointToWorldSpace(offset)) then
						filled += 1
					end
				end
				if cells == 0 or filled / cells < 0.6 then
					break
				end
				count = layer
			end
			return count
		end
		-- No Animation (Patch mode; ported from CatVape 19f6dfc67b on 2026-12-19): the block-place arm swing is
		-- dropped while a patch is being placed.
		local patching = 0
		pcall(function()
			local util = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.shared.util["animation-util"]).AnimationUtil
			local animations = Game.blockEngine() and Game.blockEngine():getAnimationController()
			local placeId = animations and animations:getAssetId(0)
			if placeId ~= nil and type(util.playAnimation) == "function" then
				swap(undo, util, "playAnimation", function(original)
					return function(a, b, c, d, ...)
						if entry.on and patching > 0 and Config.BwBedProtectorNoAnimation and Config.BwBedProtectorMode == "Patch" and c == placeId then
							BW.state.bedSwingsHidden = (BW.state.bedSwingsHidden or 0) + 1
							return
						end
						return original(a, b, c, d, ...)
					end
				end)
			end
		end)
		setthreadidentity(8)
		local function switchTo(itemType)
			if Config.BwBedProtectorSwitch and not Config.BwBedProtectorLimitToBlocks then
				local item = carried(itemType)
				if item and item.tool then
					selectOnHotbar(item.tool)
				end
			end
		end
		local keep
		task.spawn(function()
			repeat
				local _, root = body()
				local bed = root and myBed(60)
				local reach = tonumber(Config.BwBedProtectorRange) or 15
				if bed and Config.BwBedProtectorMode == "Patch" then
					for index = #broken, 1, -1 do
						local hole = broken[index]
						if os.clock() - hole.at > 60 or blockAt(hole.point) then
							table.remove(broken, index)
						elseif (hole.point - root.Position).Magnitude <= reach then
							local useType = hole.type
							local item
							if Config.BwBedProtectorLimitToBlocks then
								-- Limit to blocks: only with a block in hand, and only that block (when it is on the
								-- whitelist; with Wool only, only wool). Nothing is switched.
								local held, _, kind = hand()
								local wool = held and held.Name:find("wool", 1, true) ~= nil
								if kind == "block" and held and (not Config.BwBedProtectorWool or wool) and whitelisted(wool and "wool" or held.Name) then
									useType, item = held.Name, held
								end
							else
								item = carried(hole.type)
							end
							if item then
								if not Config.BwBedProtectorLimitToBlocks then
									switchTo(hole.type)
								end
								patching += 1
								local placed = BW.placeAt(hole.point, useType)
								task.delay(0.3, function()
									patching -= 1
								end)
								if placed then
									BW.state.bedPatched = (BW.state.bedPatched or 0) + 1
									table.remove(broken, index)
									task.wait(1 / 12)
								end
							end
						end
					end
				elseif bed then
					local blocks = buildBlocks(Config.BwBedProtectorWool, Config.BwBedProtectorBlacklist, false)
					if Config.BwBedProtectorLimitToBlocks then
						local held, _, kind = hand()
						for index = #blocks, 1, -1 do
							if not (kind == "block" and held and blocks[index].type == held.Name) then
								table.remove(blocks, index)
							end
						end
					end
					if #blocks > 0 then
						local layers = math.clamp(tonumber(Config.BwBedProtectorLayers) or 2, 1, 6)
						if Config.BwBedProtectorAutoLayer then
							-- Auto Layer: the number of layers found the first time is the number kept filled
							keep = keep or math.max(standing(bed), 1)
							layers = keep
							BW.state.bedLayersKept = keep
						else
							keep = nil
						end
						for layer = 1, layers do
							local points = {}
							for _, offset in ipairs(pyramid(layer)) do
								local point = bed.CFrame:PointToWorldSpace(offset)
								if (point - root.Position).Magnitude <= reach then
									table.insert(points, point)
								end
							end
							local sent = placeAll(points, blocks, entry, function()
								local choice = Config.BwBedProtectorStrongest and 1 or math.min(layer, #blocks)
								switchTo(blocks[choice].type)
								return choice
							end)
							BW.state.bedBlocks = (BW.state.bedBlocks or 0) + sent
						end
					end
				end
				if Config.BwBedProtectorTrigger == "On Key" then
					Config.BwBedProtector = false
					return
				end
				task.wait(0.5)
			until not entry.on or not B.alive
		end)
	end)

	-- Block-In: walls you in: floor if missing, four sides at foot and head height, a roof.
	-- "On bind" builds once (and keeps patching with Auto Patch); "When near" keeps it up near an enemy bed.
	feature("BwBlockIn", "Block-In", function(undo, entry)
		local function enclosure(origin)
			local points = {}
			if not blockAt(origin + Vector3.new(0, -3, 0)) then
				table.insert(points, origin + Vector3.new(0, -3, 0))
			end
			for _, height in ipairs({ 0, 3 }) do
				for _, side in ipairs({ Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new(0, 0, 3), Vector3.new(0, 0, -3) }) do
					table.insert(points, origin + side + Vector3.new(0, height, 0))
				end
			end
			table.insert(points, origin + Vector3.new(0, 6, 0))
			return points
		end
		local function build()
			local _, root = body()
			if not root then
				return 0
			end
			local feet = root.Position.Y - 3
			local origin = Vector3.new(math.round(root.Position.X / 3) * 3, math.round(feet / 3) * 3 + 3, math.round(root.Position.Z / 3) * 3)
			if Config.BwBlockInCenter and Config.BwBlockInPlacement == "Blatant" then
				root.CFrame = CFrame.new(Vector3.new(origin.X, root.Position.Y, origin.Z)) * root.CFrame.Rotation
			end
			local blocks = buildBlocks(Config.BwBlockInWool, Config.BwBlockInBlacklist, Config.BwBlockInPriority ~= "Hardest")
			if #blocks == 0 then
				return 0
			end
			local before = hand()
			local switched = false
			if Config.BwBlockInSwitch ~= false then
				-- Switch: the block is shown in your hand while it builds
				local item = carried(blocks[1].type)
				if item and item.tool and before ~= item.tool then
					switched = selectOnHotbar(item.tool)
				end
			end
			-- Legit placement: at most "Placement speed" blocks a second (never above the game's own 12)
			local sent = placeAll(enclosure(origin), blocks, entry, nil, Config.BwBlockInPlacement ~= "Blatant" and 1 / math.max(math.min(12, tonumber(Config.BwBlockInPlacementSpeed) or 12), 1) or nil)
			BW.state.blockInPlaced = (BW.state.blockInPlaced or 0) + sent
			if switched and Config.BwBlockInReturn ~= false and before and before.Parent then
				selectOnHotbar(before)
				BW.state.blockInReturned = (BW.state.blockInReturned or 0) + 1
			end
			return sent
		end
		task.spawn(function()
			if Config.BwBlockInBedCheck and not enemyBed(14) then
				log("Block-In: no enemy bed within 14 studs")
				Config.BwBlockIn = false
				return
			end
			if Config.BwBlockInMode ~= "When near" then
				build()
				if not Config.BwBlockInPatch then
					Config.BwBlockIn = false
					return
				end
			end
			while entry.on and B.alive do
				if Config.BwBlockInMode ~= "When near" or enemyBed(14) then
					build()
				end
				task.wait(0.3)
			end
		end)
	end)

	-- CrosshairPlace (made for phones): the Auto Bridge button places where the crosshair aims, and the
	-- placement outline follows the crosshair. Two wraps: BlockPlacer.autoBridge and BlockSelector.getMouseInfo.
	feature("BwCrosshairPlace", "CrosshairPlace", function(undo, entry)
		local function crosshairRay()
			local camera = workspace.CurrentCamera
			if not camera then
				return nil
			end
			return camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
		end
		local placerClass = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["block-engine"].out.client.placement["block-placer"]).BlockPlacer
		local selector = Game.blockSelector()
		if type(placerClass) ~= "table" or type(placerClass.autoBridge) ~= "function" or type(selector) ~= "table" then
			error("the game's block placer was not found")
		end
		local shared = { ray = nil }
		swap(undo, placerClass, "autoBridge", function(original)
			return function(self, ...)
				local ray = crosshairRay()
				local picker = self and self.clientManager and self.clientManager:getBlockSelector()
				if ray and picker then
					shared.ray = ray
					local info = picker:getMouseInfo(0, shared)
					shared.ray = nil
					if info and info.placementPosition == info.placementPosition then
						BW.state.crosshairPlaced = (BW.state.crosshairPlaced or 0) + 1
						return self:placeBlock(info.placementPosition, info)
					end
				end
				if Config.BwCrosshairPlaceFallback then
					return original(self, ...)
				end
				return nil
			end
		end)
		-- Hold to place (ported from CatVape 19f6dfc67b on 2026-12-19, untested: phones only). While the Auto
		-- Bridge button is held, the placer's autoBridge is called "Place CPS" times a second, under the same
		-- conditions: a block in hand, no menu open, placement enabled, not casting, 1/24 s since the last block.
		do
			local buildImage = "" -- read from the game's own image list just below
			pcall(function()
				local ids = gameRequire(replicatedStorage.TS.image["image-id"]).BedwarsImageId
				if type(ids) == "table" and type(ids.BUILD_MOBILE) == "string" then
					buildImage = ids.BUILD_MOBILE
				end
			end)
			setthreadidentity(8)
			local holding
			local function stopHold()
				if holding then
					holding:Disconnect()
					holding = nil
				end
			end
			undo(stopHold)
			local function placeAtCrosshair()
				local _, _, kind = hand()
				if not entry.on or kind ~= "block" or BW.menuOpen() then
					return
				end
				local placement = Game.controller("BlockPlacementController")
				local placer = placement and placement.blockPlacer
				if not placer or placement.disabled then
					return
				end
				local casting = me:GetAttribute("IsCasting")
				if casting and casting ~= 0 and casting ~= "" then
					return
				end
				local cps = Game.controller("BlockCpsController")
				local now = workspace:GetServerTimeNow()
				if now - (cps and cps.lastPlaceTimestamp or 0) < (1 / 12) * 0.5 then
					return
				end
				local knock = Game.controller("KnockbackController")
				local lastKnock = 0
				pcall(function()
					lastKnock = knock and knock:getLastKnockbackTime() or 0
				end)
				task.spawn(function()
					pcall(placer.autoBridge, placer, now - lastKnock >= 0.2)
					setthreadidentity(8)
				end)
				BW.state.crosshairHeld = (BW.state.crosshairHeld or 0) + 1
			end
			local function startHold()
				stopHold()
				if Config.BwCrosshairPlaceHoldToPlace == false then
					return
				end
				local waited, gap = 0, 1 / math.max(between("BwCrosshairPlacePlaceCPSMin", "BwCrosshairPlacePlaceCPSMax"), 1)
				holding = runService.Heartbeat:Connect(function(delta)
					if not entry.on or Config.BwCrosshairPlaceHoldToPlace == false then
						stopHold()
						return
					end
					waited += delta
					if waited >= gap then
						waited, gap = 0, 1 / math.max(between("BwCrosshairPlacePlaceCPSMin", "BwCrosshairPlacePlaceCPSMax"), 1)
						placeAtCrosshair()
					end
				end)
			end
			BW.crosshairHold = { start = startHold, stop = stopHold }
			local hooked = {}
			local function isBridgeButton(object)
				if not object:IsA("GuiButton") or buildImage == "" then
					return false
				end
				if object:IsA("ImageButton") and object.Image == buildImage then
					return true
				end
				for _, child in ipairs(object:GetDescendants()) do
					if (child:IsA("ImageLabel") or child:IsA("ImageButton")) and child.Image == buildImage then
						return true
					end
				end
				return false
			end
			local function hookButton(object)
				if hooked[object] or not isBridgeButton(object) then
					return
				end
				hooked[object] = true
				undo(object.MouseButton1Down:Connect(startHold))
				undo(object.MouseButton1Up:Connect(stopHold))
				undo(object.Destroying:Once(function()
					hooked[object] = nil
					stopHold()
				end))
			end
			local function watchMobile(gui)
				if gui.Name ~= "MobileUI" then
					return
				end
				for _, object in ipairs(gui:GetDescendants()) do
					hookButton(object)
				end
				undo(gui.DescendantAdded:Connect(hookButton))
			end
			local playerGui = me:FindFirstChildOfClass("PlayerGui")
			if playerGui then
				for _, gui in ipairs(playerGui:GetChildren()) do
					watchMobile(gui)
				end
				undo(playerGui.ChildAdded:Connect(watchMobile))
			end
		end
		swap(undo, selector, "getMouseInfo", function(original)
			return function(self, mode, options, ...)
				if Config.BwCrosshairPlacePreview and mode == 0 and (type(options) ~= "table" or options.ray == nil) then
					local ray = crosshairRay()
					if ray then
						local copy = type(options) == "table" and table.clone(options) or {}
						copy.ray = ray
						options = copy
						BW.state.crosshairPreview = (BW.state.crosshairPreview or 0) + 1
					end
				end
				return original(self, mode, options, ...)
			end
		end)
	end)

	-- BedAssist: near an enemy bed it aims at what has to be broken (the first block between your head and
	-- the bed, then the bed) and, with Auto mine, breaks it. Camera turns your view; Silent leaves it alone.
	feature("BwBedAssist", "BedAssist", function(undo, entry)
		local assistArrow
		local collection = game:GetService("CollectionService")
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local target
		local box = Instance.new("SelectionBox")
		box.LineThickness = 0.05
		box.Color3 = Color3.fromRGB(80, 140, 255)
		box.Parent = gethui and gethui() or game:GetService("CoreGui")
		undo(box)
		undo(runService.RenderStepped:Connect(function(delta)
			local camera = workspace.CurrentCamera
			box.Adornee = Config.BwBedAssistPath and target and target.Parent and target or nil
			if not (target and target.Parent and camera) or (Config.BwBedAssistMode ~= "Camera" and Config.BwBedAssistMode ~= "Mouse") then
				return
			end
			-- Shake: random jitter on the aim point, 0.005 studs per point of the slider
			local shake = (tonumber(Config.BwBedAssistShake) or 0) * 0.005
			local point = target.Position
			if shake > 0 then
				point += Vector3.new(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1) * shake
			end
			local ease = 1 - math.exp(-(tonumber(Config.BwBedAssistSpeed) or 7) * delta)
			if Config.BwBedAssistMode == "Mouse" then
				-- Mouse: the pointer itself is moved toward the block (needs the executor's mousemoverel)
				if type(mousemoverel) == "function" then
					local spot, visible = camera:WorldToViewportPoint(point)
					local mouse = inputService:GetMouseLocation()
					if visible then
						pcall(mousemoverel, (spot.X - mouse.X) * ease, (spot.Y - mouse.Y) * ease)
						BW.state.bedAssistMouse = (BW.state.bedAssistMouse or 0) + 1
					end
				end
				return
			end
			camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, point), math.clamp(ease, 0, 1))
		end))
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.25)
				target = nil
				local character, root = body()
				local camera = workspace.CurrentCamera
				if not root or not camera then
					continue
				end
				if Config.BwBedAssistTools then
					local _, meta = hand()
					if not (meta and meta.breakBlock) then
						continue
					end
				end
				local bed = enemyBed(tonumber(Config.BwBedAssistRange) or 18)
				if not bed then
					continue
				end
				local head = character:FindFirstChild("Head")
				local eye = head and head.Position or root.Position
				local angle = tonumber(Config.BwBedAssistAngle) or 60
				if angle < 180 and (bed.Position - eye).Unit:Dot(camera.CFrame.LookVector) < math.cos(math.rad(angle)) then
					continue
				end
				params.FilterDescendantsInstances = { character }
				local hit = workspace:Raycast(eye, bed.Position - eye, params)
				local cover = hit and hit.Instance ~= bed and collection:HasTag(hit.Instance, "block") and not hit.Instance:GetAttribute("NoBreak") and hit.Instance or nil
				if cover then
					target = cover
				elseif Config.BwBedAssistBed then
					target = bed
				end
				if target and Config.BwBedAssistShowAim and Config.BwBedAssistMode == "Silent" then
					-- the arrow at my feet shows where Silent mode is really aiming
					local _, mine = body()
					local flat = mine and Vector3.new(target.Position.X - mine.Position.X, 0, target.Position.Z - mine.Position.Z)
					if flat and flat.Magnitude > 0.5 then
						if not assistArrow then
							assistArrow = Instance.new("Part")
							assistArrow.Name, assistArrow.Anchored, assistArrow.CanCollide, assistArrow.CanQuery, assistArrow.CanTouch = "PotentBedAim", true, false, false, false
							assistArrow.Size, assistArrow.Material = Vector3.new(0.35, 0.1, 4), Enum.Material.Neon
							undo(assistArrow)
						end
						local feet = mine.Position - Vector3.new(0, 2.9, 0)
						assistArrow.CFrame = CFrame.lookAt(feet + flat.Unit * 3, feet + flat.Unit * 6)
						assistArrow.Color = Color3.fromHSV(tonumber(Config.BwBedAssistAimHue) or 0.44, 1, tonumber(Config.BwBedAssistAimVal) or 1)
						if entry.on then
							assistArrow.Parent = workspace
						end
					end
				elseif assistArrow and assistArrow.Parent then
					assistArrow.Parent = nil
				end
				if target and Config.BwBedAssistMine then
					local aimed = Config.BwBedAssistMode ~= "Camera" or (target.Position - camera.CFrame.Position).Unit:Dot(camera.CFrame.LookVector) > math.cos(math.rad(8))
					if aimed then
						local result = hitBlock(target)
						if result then
							BW.state.bedAssistHits = (BW.state.bedAssistHits or 0) + 1
							BW.state.bedAssistLast = target.Name .. ": " .. tostring(result)
						end
					end
				end
			end
		end)
	end)

	-- ── Utility: DeviceSpoofer, AutoPearl, Clutch · World: Freecam, KitSpy ──
	local function toast(title, text, seconds)
		log(title .. ": " .. text)
		pcall(function()
			UI.toast(title, text, seconds or 5)
		end)
	end

	-- DeviceSpoofer: tells the server I play on another device (SendUserInputType) and makes the game's own
	-- "what device is this" answer match.
	feature("BwDeviceSpoofer", "DeviceSpoofer", function(undo, entry)
		local controller = Game.controller("UserInputController")
		if type(controller) ~= "table" or type(controller.getUserInputType) ~= "function" then
			error("the game's input controller was not found")
		end
		local real = controller:getUserInputType()
		local function send(device)
			pcall(function()
				Game.remotes():Get("SendUserInputType"):SendToServer({ userInputType = device })
			end)
			setthreadidentity(8)
		end
		local sent
		swap(undo, controller, "getUserInputType", function()
			return function()
				return string.upper(tostring(Config.BwDeviceSpooferDevice or "Mobile"))
			end
		end)
		undo(function()
			send(real)
		end)
		task.spawn(function()
			while entry.on and B.alive do
				local device = string.upper(tostring(Config.BwDeviceSpooferDevice or "Mobile"))
				if device ~= sent then
					sent = device
					send(device)
					BW.state.deviceSent = device
				end
				task.wait(0.5)
			end
		end)
	end)

	-- Freecam: the game's camera keeps orbiting, but around a point I move with WASD / E / Q instead of around
	-- my character (the camera controller's GetSubjectPosition is wrapped). The character stays where it is.
	feature("BwFreecam", "Freecam", function(undo, entry)
		local camera = workspace.CurrentCamera
		local holder
		for _, connection in ipairs(getconnections(camera:GetPropertyChangedSignal("CameraType"))) do
			if type(connection.Function) == "function" then
				local ok, value = pcall(debug.getupvalue, connection.Function, 1)
				if ok and type(value) == "table" and value.activeCameraController then
					holder = value
					break
				end
			end
		end
		local controller = holder and holder.activeCameraController
		if not controller then
			error("could not find the game camera controller")
		end
		local original = controller.GetSubjectPosition
		local point = original(controller) or Vector3.zero
		BW.state.freecamStart = point
		swap(undo, controller, "GetSubjectPosition", function()
			return function()
				return point
			end
		end)
		local userInput = game:GetService("UserInputService")
		local actions = game:GetService("ContextActionService")
		local name = "BwFreecam" .. tostring(math.random(1, 1e6))
		actions:BindActionAtPriority(name, function()
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.E, Enum.KeyCode.Q, Enum.KeyCode.Up, Enum.KeyCode.Down)
		undo(function()
			actions:UnbindAction(name)
		end)
		undo(runService.PreSimulation:Connect(function(delta)
			if userInput:GetFocusedTextBox() then
				return
			end
			local forward = (userInput:IsKeyDown(Enum.KeyCode.W) and 1 or 0) - (userInput:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
			local right = (userInput:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (userInput:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
			local up = (userInput:IsKeyDown(Enum.KeyCode.E) and 1 or 0) - (userInput:IsKeyDown(Enum.KeyCode.Q) and 1 or 0)
			local push = BW.freecamPush
			if push then
				forward, right, up = forward + push.Z, right + push.X, up + push.Y
			end
			local view = workspace.CurrentCamera
			if (forward == 0 and right == 0 and up == 0) or not view then
				return
			end
			local step = (tonumber(Config.BwFreecamSpeed) or 50) * delta * (userInput:IsKeyDown(Enum.KeyCode.LeftShift) and 0.25 or 1)
			local frame = CFrame.lookAlong(point, view.CFrame.LookVector)
			point += (frame.RightVector * right + frame.UpVector * up + frame.LookVector * forward) * step
			BW.state.freecamPoint = point
		end))
	end)

	-- KitSpy: tells you what enemies do with their kits: metal-detector digs (their dig animation, then what
	-- landed in their backpack in the last 3 s), bee pick-ups (BeeRemoved), fisherman catches (FishCaught).
	feature("BwKitSpy", "KitSpy", function(undo, entry)
		local function watched(player)
			if not player or not player:IsA("Player") or player == me or team(player) == team(me) then
				return nil
			end
			return player.DisplayName
		end
		local digAnimation
		pcall(function()
			local animationUtil = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.shared.util["animation-util"]).AnimationUtil
			local types = gameRequire(replicatedStorage.TS.animation["animation-type"]).AnimationType
			setthreadidentity(2)
			digAnimation = animationUtil:getAssetId(types.SHOVEL_DIG)
			setthreadidentity(8)
		end)
		setthreadidentity(8)
		BW.state.kitSpyDig = tostring(digAnimation)
		local function loot(player)
			local ok, inventory = pcall(function()
				local util = gameRequire(replicatedStorage.TS.inventory["inventory-util"]).InventoryUtil
				return util.getInventory(player)
			end)
			setthreadidentity(8)
			local names, metas, now = {}, Game.items() or {}, workspace:GetServerTimeNow()
			for _, item in ipairs(ok and type(inventory) == "table" and inventory.items or {}) do
				if now - (item.addedToBackpackTime or 0) <= 3 then
					local meta = metas[item.itemType]
					table.insert(names, ((item.amount or 1) > 1 and (item.amount .. "x ") or "") .. (meta and meta.displayName or item.itemType))
				end
			end
			return table.concat(names, ", ")
		end
		local function watch(player)
			local function load(character)
				local humanoid = character:WaitForChild("Humanoid", 10)
				local animator = humanoid and humanoid:WaitForChild("Animator", 10)
				if not animator or not entry.on then
					return
				end
				undo(animator.AnimationPlayed:Connect(function(track)
					if not Config.BwKitSpyDetector or not digAnimation or not track.Animation or track.Animation.AnimationId ~= digAnimation then
						return
					end
					task.delay(0.5, function()
						local name = watched(player)
						local found = name and entry.on and loot(player) or ""
						if found ~= "" then
							toast("KitSpy", name .. " dug up " .. found, 6)
						end
					end)
				end))
			end
			undo(player.CharacterAdded:Connect(load))
			if player.Character then
				task.spawn(load, player.Character)
			end
		end
		for _, player in ipairs(players:GetPlayers()) do
			watch(player)
		end
		undo(players.PlayerAdded:Connect(watch))
		local beeSpots = {}
		undo(game:GetService("CollectionService"):GetInstanceRemovedSignal("bee"):Connect(function(bee)
			local id = bee:GetAttribute("BeeId")
			if id ~= nil and Config.BwKitSpyBees then
				beeSpots[id] = bee:IsA("Model") and bee:GetPivot().Position or (bee:IsA("BasePart") and bee.Position) or nil
			end
		end))
		undo(Game.remotes():Get("BeeRemoved"):Connect(function(data)
			task.wait()
			local spot = type(data) == "table" and beeSpots[data.beeId]
			if not spot or not Config.BwKitSpyBees then
				return
			end
			beeSpots[data.beeId] = nil
			local nearest, gap
			for _, player in ipairs(players:GetPlayers()) do
				local root = player.Character and player.Character.PrimaryPart
				local distance = root and (root.Position - spot).Magnitude
				if distance and distance <= 20 and (not gap or distance < gap) then
					nearest, gap = player, distance
				end
			end
			local name = watched(nearest)
			if name then
				toast("KitSpy", name .. " picked up a bee", 5)
			end
		end))
		undo(Game.remotes():Get("FishCaught"):Connect(function(data)
			if not Config.BwKitSpyFisher or type(data) ~= "table" then
				return
			end
			local name = watched(data.catchingPlayer)
			local drops = name and data.dropData and data.dropData.drops
			if not drops then
				return
			end
			local names, metas = {}, Game.items() or {}
			for _, drop in ipairs(drops) do
				local meta = metas[drop.itemType]
				table.insert(names, ((drop.amount or 1) > 1 and (drop.amount .. "x ") or "") .. (meta and meta.displayName or drop.itemType))
			end
			if #names > 0 then
				toast("KitSpy", name .. " fished up " .. table.concat(names, ", "), 6)
			end
		end))
	end)

	--- Am I falling with nothing under me? Returns "void", "lethal", "far" or nil, and the last ground spot.
	local lastGround
	local function falling()
		local character, root, life = body()
		if not root then
			return nil
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
			lastGround = root.Position
			return nil
		end
		if not lastGround or root.Position.Y > lastGround.Y - 1 then
			return nil
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		local below = workspace:Raycast(root.Position, Vector3.new(0, -1000, 0), params)
		if not below then
			return "void", lastGround
		end
		local drop = lastGround.Y - below.Position.Y
		local health = character:GetAttribute("Health") or 100
		if (drop - 10) * 1.25 >= health then
			return "lethal", lastGround, drop
		end
		return "far", lastGround, lastGround.Y - root.Position.Y
	end

	-- AutoPearl: when I fall into the void and carry a telepearl, it is thrown onto ground near where I last
	-- stood (ProjectileFire, the pearl put in hand on the server first).
	feature("BwAutoPearl", "AutoPearl", function(undo, entry)
		local flying = {}
		for _, child in ipairs(workspace:GetChildren()) do
			if child.Name == "telepearl" then
				flying[child] = true
			end
		end
		undo(workspace.ChildAdded:Connect(function(child)
			if child.Name == "telepearl" then
				flying[child] = true
			end
		end))
		undo(workspace.ChildRemoved:Connect(function(child)
			flying[child] = nil
		end))
		local function mineFlying()
			for pearl in pairs(flying) do
				if pearl.Parent == workspace and pearl:GetAttribute("ProjectileShooter") == me.UserId then
					return true
				end
			end
			return false
		end
		--- Walks the pearl's arc in short steps: true when it reaches the target (or stops within 5 studs of it).
		local function flightClear(origin, velocity, gravity, target, params)
			local last = origin
			for step = 1, 80 do
				local t = step * 0.05
				local point = origin + velocity * t - Vector3.new(0, 0.5 * gravity * t * t, 0)
				local hit = workspace:Raycast(last, point - last, params)
				if hit then
					return (hit.Position - target).Magnitude < 5
				end
				if (point - target).Magnitude < 4 then
					return true
				end
				last = point
			end
			return false
		end
		local function landing(origin, ground)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { me.Character }
			local meta = Game.projectileMeta().telepearl
			local speed, gravity = meta.launchVelocity, meta.gravitationalAcceleration or 196.2
			for radius = 0, 36, 6 do
				for step = 1, radius > 0 and 8 or 1 do
					local angle = step * math.pi / 4
					local probe = Vector3.new(origin.X + math.cos(angle) * radius, ground.Y + 3, origin.Z + math.sin(angle) * radius)
					local hit = workspace:Raycast(probe, Vector3.new(0, -300, 0), params)
					if hit then
						local direction = ballistic(origin, hit.Position, Vector3.zero, speed, gravity)
						-- the throw only counts when nothing stands in its way before the landing spot
						if direction and flightClear(origin, direction * speed, gravity, hit.Position, params) then
							return direction * speed
						end
					end
				end
			end
			-- Nothing under the ring around me: aim back at where I stood.
			local direction = ballistic(origin, ground, Vector3.zero, speed, gravity)
			return direction and direction * speed or nil
		end
		task.spawn(function()
			local since, thrown
			while entry.on and B.alive do
				task.wait()
				local state, ground = falling()
				local character, root = body()
				local busy = Config.BwFly or Config.BwInfJump or Config.BwLongJump or Config.BwInfFly or (Config.BwAntiFall and Config.BwAntiFallMode ~= "Teleport")
				if state ~= "void" or not root or busy then
					since, thrown = nil, false
					continue
				end
				since = since or os.clock()
				local pearl = carried("telepearl")
				local held = hand()
				if thrown or not pearl or not pearl.tool or os.clock() - since < between("BwAutoPearlDelayLow", "BwAutoPearlDelayHigh") or (Config.BwAutoPearlCheck and mineFlying()) or (Config.BwAutoPearlHeld and (not held or held.Name ~= "telepearl")) then
					continue
				end
				local velocity = landing(root.Position, ground)
				if not velocity then
					continue
				end
				thrown = true
				local before = held
				local client = Game.remotes()
				if Config.BwAutoPearlLegit then
					selectOnHotbar(pearl.tool)
				end
				local ok, result = pcall(function()
					if held ~= pearl.tool then
						client:Get("SetInvItem"):CallServerAsync({ hand = pearl.tool }):await()
					end
					return client:Get("ProjectileFire"):CallServer(pearl.tool, "telepearl", "telepearl", root.Position, root.Position, velocity, Game.idUtil().generateId(8), { shotId = Game.idUtil().generateId(8), drawDurationSec = 1 }, workspace:GetServerTimeNow() - me:GetNetworkPing() * 0.1)
				end)
				setthreadidentity(8)
				BW.state.pearls = (BW.state.pearls or 0) + 1
				BW.state.pearlResult = tostring(ok) .. " " .. tostring(result)
				if Config.BwAutoPearlBack and before and before.Parent then
					if Config.BwAutoPearlWait then
						pearlLanded(10)
					end
					task.wait(between("BwAutoPearlBackLow", "BwAutoPearlBackHigh"))
					if Config.BwAutoPearlLegit then
						selectOnHotbar(before)
					end
					pcall(function()
						client:Get("SetInvItem"):CallServerAsync({ hand = before })
					end)
					setthreadidentity(8)
				end
			end
		end)
	end)

	-- Clutch: puts a block under you when you fall into the void, when the fall would kill you, or after
	-- falling more than x blocks.
	feature("BwClutch", "Clutch", function(undo, entry)
		local used, failUntil = 0, 0
		local session, serial = nil, 0
		local dampUntil, stairAt = 0, 0
		local label
		undo(function()
			if label then
				label.Parent:Destroy()
				label = nil
			end
		end)
		--- Ends a save: old item back in hand, camera back to where it looked, both after their own delays.
		local function finish()
			local done = session
			session = nil
			if not done then
				return
			end
			serial += 1
			local mine = serial
			dampUntil = os.clock() + (tonumber(Config.BwClutchMove) or 0) * 0.05
			if Config.BwClutchReturn ~= false and done.hand and done.switched then
				task.delay((tonumber(Config.BwClutchReturnDelay) or 3) * 0.05, function()
					if entry.on and serial == mine and done.hand.Parent then
						if not selectOnHotbar(done.hand) then
							pcall(function()
								Game.remotes():Get("SetInvItem"):CallServerAsync({ hand = done.hand })
							end)
							setthreadidentity(8)
						end
					end
				end)
			end
			if not Config.BwClutchSilent and Config.BwClutchReset ~= false and done.look then
				task.delay((tonumber(Config.BwClutchResetDelay) or 3) * 0.05, function()
					local started = os.clock()
					while entry.on and serial == mine and os.clock() - started < 0.6 do
						local step = runService.PreRender:Wait()
						local camera = workspace.CurrentCamera
						if not camera then
							return
						end
						local goal = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + done.look)
						camera.CFrame = camera.CFrame:Lerp(goal, math.clamp(step * math.max(tonumber(Config.BwClutchSpeed) or 15, 1) * 1.5, 0, 1))
						if camera.CFrame.LookVector:Dot(done.look) >= 0.999 then
							return
						end
					end
				end)
			end
		end
		undo(function()
			session = nil
		end)
		undo(runService.PreSimulation:Connect(function(step)
			local state, ground, amount = falling()
			local _, root, life = body()
			local now = os.clock()
			if Config.BwClutchCount then
				if not label then
					local gui = Instance.new("ScreenGui")
					gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "PotentClutchCount", false, true
					label = Instance.new("TextLabel")
					label.AnchorPoint, label.Position, label.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.5, 28), UDim2.fromOffset(160, 18)
					label.BackgroundTransparency, label.Font, label.TextSize = 1, Enum.Font.GothamBold, 15
					label.TextColor3, label.TextStrokeTransparency = Color3.new(1, 1, 1), 0.4
					label.Parent = gui
					gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
				end
				local name = blockItem(Config.BwClutchHeld, Config.BwClutchBlacklist)
				local _, total = carried(name or "")
				label.Text = name and (tostring(total) .. " blocks") or "no blocks"
				label.TextColor3 = (total or 0) > 8 and Color3.new(1, 1, 1) or Color3.fromRGB(229, 72, 77)
			elseif label then
				label.Parent:Destroy()
				label = nil
			end
			if not root then
				used = 0
				session = nil
				return
			end
			-- Clutch move delay: after a save, sideways speed is held down for a moment so you don't slide off
			if now < dampUntil and life.FloorMaterial ~= Enum.Material.Air then
				local velocity = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(velocity.X * 0.2, velocity.Y, velocity.Z * 0.2)
			end
			-- Staircase up: for a few seconds after a save, holding jump puts a block under you at the top of each jump
			if Config.BwClutchStairs ~= false and now - stairAt < 4 and not state and life.FloorMaterial == Enum.Material.Air and inputService:IsKeyDown(Enum.KeyCode.Space) and not inputService:GetFocusedTextBox() and now >= failUntil then
				-- a block can only go next to another one: the lowest free cell under the feet that rests on a block
				local engine = Game.blockEngine()
				local store = engine and engine:getStore()
				local item = store and blockItem(Config.BwClutchHeld, Config.BwClutchBlacklist)
				if item then
					local soles = root.Position.Y - life.HipHeight - root.Size.Y * 0.5
					local cell = engine:getBlockPosition(Vector3.new(root.Position.X, soles - 1.5, root.Position.Z))
					local base
					for depth = 0, 4 do
						if store:getBlockAt(cell - Vector3.yAxis * depth) then
							base = cell - Vector3.yAxis * (depth - 1)
							break
						end
					end
					if base and base.Y * 3 + 1.5 <= soles + 0.15 and not store:getBlockAt(base) then
						if BW.placeAt(Vector3.new(base.X * 3, base.Y * 3, base.Z * 3), item) then
							stairAt = now
							BW.state.clutchStairs = (BW.state.clutchStairs or 0) + 1
						end
						failUntil = now + 0.12
					end
				end
			end
			if not state then
				used = 0
				if session and life.FloorMaterial ~= Enum.Material.Air then
					finish()
				end
				return
			end
			local go = (state == "void" and Config.BwClutchOnVoid ~= false) or (state == "lethal" and Config.BwClutchLethal) or (Config.BwClutchFar and lastGround and lastGround.Y - root.Position.Y > (tonumber(Config.BwClutchBlocks) or 5) * 3)
			if not go or now < failUntil or Config.BwFly or (Config.BwClutchLimit and used >= (tonumber(Config.BwClutchMax) or 4)) then
				return
			end
			local item = blockItem(Config.BwClutchHeld, Config.BwClutchBlacklist)
			if not item then
				return
			end
			-- Under my feet, a little ahead of where I am falling to.
			local velocity = root.AssemblyLinearVelocity
			local spot = root.Position + Vector3.new(velocity.X, velocity.Y, velocity.Z) * 0.08 - Vector3.new(0, 4.5, 0)
			local camera = workspace.CurrentCamera
			if not session then
				local held = hand()
				local block = carried(item)
				session = { hand = held, look = camera and camera.CFrame.LookVector, began = now, switched = false }
				if block and block.tool and held ~= block.tool then
					session.switched = selectOnHotbar(block.tool)
				end
			end
			if not Config.BwClutchSilent and camera then
				-- the camera really turns to the spot; the block goes down once it nearly faces it
				local goal = CFrame.lookAt(camera.CFrame.Position, spot)
				camera.CFrame = camera.CFrame:Lerp(goal, math.clamp(step * math.max(tonumber(Config.BwClutchSpeed) or 15, 1) * 1.5, 0, 1))
				if camera.CFrame.LookVector:Dot(goal.LookVector) < 0.9 and now - session.began < 0.35 then
					return
				end
			end
			if BW.placeAt(spot, item) then
				used += 1
				stairAt = now
				BW.state.clutchPlaced = (BW.state.clutchPlaced or 0) + 1
				failUntil = now + 0.05
			else
				failUntil = now + (tonumber(Config.BwClutchFail) or 100) / 1000
			end
		end))
	end)

	-- ── Utility: StunDisabler, FakeLag, NickHider, AutoShoot ──
	-- StunDisabler: lasso (an Accessory with a Rope lands on me -> I anchor myself until it is gone), the
	-- client-side halves of dizzy / werewolf fear (their RenderStep bindings are unbound), screen vignettes off,
	-- and the "I stepped on it" reports for landmines / teleport blocks / void portals are swallowed.
	feature("BwStunDisabler", "StunDisabler", function(undo, entry)
		local anchored = {}
		local function watch(character)
			undo(character.ChildAdded:Connect(function(child)
				if not Config.BwStunLasso or not child:IsA("Accessory") or not child:FindFirstChild("Rope") or math.random(1, 100) > (tonumber(Config.BwStunLassoChance) or 100) then
					return
				end
				if Config.BwStunLassoTargeting and #targets(50, false) == 0 then
					return
				end
				local root = character.PrimaryPart
				if not root then
					return
				end
				root.Anchored = true
				anchored[root] = child
				BW.state.lassos = (BW.state.lassos or 0) + 1
				child.Destroying:Once(function()
					task.wait(0.5)
					if anchored[root] == child then
						if root.Parent then
							root.Anchored = false
						end
						anchored[root] = nil
					end
				end)
			end))
			for _, effect in ipairs({ { "StatusEffect_dizzy", "dizzy-status", "BwStunDizzy" }, { "StatusEffect_werewolf_fear", "werewolf-fear-status", "BwStunFear" } }) do
				undo(character:GetAttributeChangedSignal(effect[1]):Connect(function()
					if Config.BwStunEffects and Config[effect[3]] then
						task.defer(pcall, runService.UnbindFromRenderStep, runService, effect[2])
						BW.state.stunEffects = (BW.state.stunEffects or 0) + 1
					end
				end))
			end
		end
		if me.Character then
			watch(me.Character)
		end
		undo(me.CharacterAdded:Connect(function(character)
			task.delay(1, function()
				if entry.on and me.Character == character then
					watch(character)
				end
			end)
		end))
		undo(function()
			for root in pairs(anchored) do
				if root.Parent then
					root.Anchored = false
				end
			end
		end)
		if Config.BwStunEffects and Config.BwStunVignettes then
			local vignettes = Game.controller("VignetteController")
			if vignettes then
				local before = vignettes.enableOnScreenEffects
				vignettes.enableOnScreenEffects = false
				pcall(function()
					vignettes:destroyAllVignettes()
				end)
				setthreadidentity(8)
				BW.state.vignettesOff = true
				undo(function()
					vignettes.enableOnScreenEffects = before
					BW.state.vignettesOff = false
				end)
			end
		end
		if Config.BwStunTraps then
			local client = Game.remotes()
			local silent = { SendToServer = function() end }
			swap(undo, client, "Get", function(original)
				return function(self, name, ...)
					if entry.on and Config.BwStunTraps and ((name == "TriggerInvisibleLandmine" and Config.BwStunLandmines) or (name == "StepOnTeleportBlock" and Config.BwStunTeleport) or (name == "StepOnVoidPortal" and Config.BwStunPortals)) then
						BW.state.trapsDropped = (BW.state.trapsDropped or 0) + 1
						return silent
					end
					return original(self, name, ...)
				end
			end)
		end
	end)

	-- FakeLag: holds my movement packets back for a random 250-400 ms, lets them through for a few frames,
	-- and so on (setfflag PhysicsSenderMaxBandwidthBps / S2PhysicsSenderRate). A box shows where the server has me.
	feature("BwFakeLag", "FakeLag", function(undo, entry)
		if type(setfflag) ~= "function" then
			error("this executor has no setfflag, FakeLag cannot hold packets back")
		end
		local function paused(yes)
			pcall(setfflag, "PhysicsSenderMaxBandwidthBps", yes and "0" or "38760")
			pcall(setfflag, "S2PhysicsSenderRate", yes and "0" or "15")
			BW.state.fakeLagPaused = yes
		end
		undo(function()
			paused(false)
		end)
		local ghost = Instance.new("Part")
		ghost.Size = Vector3.one
		ghost.Transparency = 1
		ghost.Anchored, ghost.CanCollide, ghost.CanTouch, ghost.CanQuery = true, false, false, false
		ghost.Parent = workspace
		local box = Instance.new("BoxHandleAdornment")
		box.AlwaysOnTop = true
		box.Size = Vector3.new(2.5, 6, 2.5)
		box.CFrame = CFrame.new(0, -0.5, 0)
		box.ZIndex = 10
		box.Transparency = 0.5
		box.Adornee = ghost
		box.Parent = ghost
		undo(ghost)
		-- Show bar: how much of the current hold is left
		local barGui = Instance.new("ScreenGui")
		barGui.Name, barGui.IgnoreGuiInset, barGui.ResetOnSpawn = "PotentFakeLag", true, false
		local barBack = Instance.new("Frame")
		barBack.AnchorPoint, barBack.Position, barBack.Size, barBack.BorderSizePixel = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 70), UDim2.fromOffset(120, 6), 0
		barBack.BackgroundColor3 = Color3.fromRGB(22, 33, 42)
		local barFill = Instance.new("Frame")
		barFill.BorderSizePixel = 0
		barFill.Parent = barBack
		barBack.Parent = barGui
		barGui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
		undo(barGui)
		local holdStart, holdFor = 0, 0
		undo(runService.RenderStepped:Connect(function()
			local color = Color3.fromHSV(tonumber(Config.BwFakeLagHue) or 0, tonumber(Config.BwFakeLagSat) or 0.8, tonumber(Config.BwFakeLagVal) or 1)
			box.Color3, barFill.BackgroundColor3 = color, color
			local left = holdFor > 0 and math.clamp(1 - (os.clock() - holdStart) / holdFor, 0, 1) or 0
			barBack.Visible = Config.BwFakeLagBar ~= false and left > 0
			barFill.Size = UDim2.fromScale(left, 1)
		end))
		task.spawn(function()
			while entry.on and B.alive do
				local _, root = body()
				box.Visible = Config.BwFakeLagGhost == true
				if root then
					ghost.CFrame = CFrame.new(root.Position)
					paused(false)
					for _ = 1, 5 do
						runService.PostSimulation:Wait()
					end
					if not entry.on then
						break
					end
					local hold = between("BwFakeLagLow", "BwFakeLagHigh") / 1000
					paused(true)
					holdStart, holdFor = os.clock(), hold
					BW.state.fakeLagCycles = (BW.state.fakeLagCycles or 0) + 1
					task.wait(hold)
					holdFor = 0
				else
					paused(false)
					task.wait(0.1)
				end
			end
			paused(false)
		end)
	end)

	-- NickHider: my name (and, with Hide others, everyone's) is replaced wherever it is written on my screen,
	-- and the game's own name / level / clan tag lookups answer the fake name.
	feature("BwNickHider", "NickHider", function(undo, entry)
		local fake = tostring(Config.BwNickHiderName or "hidden")
		if fake == "" then
			fake = "hidden"
		end
		local names = {}
		local function collect(player)
			for _, name in ipairs({ player.Name, player.DisplayName }) do
				if name ~= "" and not fake:lower():find(name:lower(), 1, true) then
					names[name:lower()] = true
				end
			end
		end
		for _, player in ipairs(players:GetPlayers()) do
			if player == me or Config.BwNickHiderOthers then
				collect(player)
			end
		end
		local original, written, busy = {}, {}, nil
		local function replace(label)
			if busy == label then
				return
			end
			local ok, text = pcall(function()
				return label.Text
			end)
			if not ok or type(text) ~= "string" or written[label] == text then
				return
			end
			local lower, changed = text:lower(), text
			for name in pairs(names) do
				local from = 1
				while true do
					local first, last = changed:lower():find(name, from, true)
					if not first then
						break
					end
					changed = changed:sub(1, first - 1) .. fake .. changed:sub(last + 1)
					from = first + #fake
				end
			end
			if changed == text then
				return
			end
			if original[label] == nil then
				original[label] = text
				undo(label:GetPropertyChangedSignal("Text"):Connect(function()
					if entry.on then
						replace(label)
					end
				end))
			end
			written[label] = changed
			busy = label
			pcall(function()
				label.Text = changed
			end)
			busy = nil
			BW.state.nickReplaced = (BW.state.nickReplaced or 0) + 1
		end
		local hiddenKits = {}
		undo(function()
			for frame, visible in pairs(hiddenKits) do
				pcall(function()
					frame.Visible = visible
				end)
			end
		end)
		local function visit(object)
			if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
				replace(object)
			end
			-- Hide kit: my row's kit icon in the tab list
			if Config.BwNickHiderHideKit and object.Name == "PlayerKitFrame" and object:IsA("GuiObject") and hiddenKits[object] == nil then
				task.defer(function()
					local label = object.Parent and object.Parent:FindFirstChild("PlayerName", true)
					local text = label and (label:IsA("TextLabel") or label:IsA("TextButton")) and label.Text or nil
					if entry.on and Config.BwNickHiderHideKit and text and (text:find(fake, 1, true) or text:find(me.Name, 1, true) or text:find(me.DisplayName, 1, true)) then
						hiddenKits[object] = object.Visible
						object.Visible = false
						BW.state.nickKitHidden = (BW.state.nickKitHidden or 0) + 1
					end
				end)
			end
		end
		local function watch(container)
			if not container then
				return
			end
			undo(container.DescendantAdded:Connect(function(object)
				if entry.on then
					visit(object)
				end
			end))
			task.spawn(function()
				for index, object in ipairs(container:GetDescendants()) do
					visit(object)
					if index % 400 == 0 then
						task.wait()
					end
				end
			end)
		end
		watch(me:FindFirstChildOfClass("PlayerGui"))
		watch(me.Character)
		undo(me.CharacterAdded:Connect(watch))
		pcall(watch, game:GetService("CoreGui"))
		undo(function()
			for label, text in pairs(original) do
				if label.Parent then
					busy = label
					pcall(function()
						label.Text = text
					end)
				end
			end
			busy = nil
		end)
		-- The game's own lookups.
		pcall(function()
			local util = gameRequire(replicatedStorage.TS.player["player-util"]).GamePlayerUtil
			setthreadidentity(2)
			local gamePlayer = util.getGamePlayer(me)
			setthreadidentity(8)
			local meta = gamePlayer and getmetatable(gamePlayer)
			local class = type(meta) == "table" and type(rawget(meta, "__index")) == "table" and rawget(meta, "__index") or nil
			if not class then
				return
			end
			local function hidden(self)
				local player = self:getPlayer()
				return player and (player == me or Config.BwNickHiderOthers)
			end
			for _, method in ipairs({ "getUsername", "getDisplayName" }) do
				swap(undo, class, method, function(before)
					return function(self, ...)
						if entry.on and hidden(self) then
							return fake
						end
						return before(self, ...)
					end
				end)
			end
			swap(undo, class, "getClanTag", function(before)
				return function(self, ...)
					if entry.on and Config.BwNickHiderTags and self:getPlayer() == me then
						return ""
					end
					return before(self, ...)
				end
			end)
			swap(undo, class, "getLevel", function(before)
				return function(self, ...)
					local player = self:getPlayer()
					if entry.on and player and (Config.BwNickHiderOthers or (player == me and Config.BwNickHiderLevel)) then
						return -1
					end
					return before(self, ...)
				end
			end)
			BW.state.nickHooks = true
		end)
		setthreadidentity(8)
	end)

	-- AutoShoot: while you are swinging your sword at someone, the bow / snowballs on your hotbar are fired at
	-- the enemy in front of you too (same ProjectileFire call as ProjectileAura), then the sword comes back.
	feature("BwAutoShoot", "AutoShoot", function(undo, entry)
		local ready = {}
		task.spawn(function()
			local swingingSince, wait
			while entry.on and B.alive do
				task.wait(0.02)
				local character, root = body()
				local sword = Game.controller("SwordController")
				local held, _, kind = hand()
				local swinging = root and kind == "sword" and sword and type(sword.lastSwing) == "number" and tick() - sword.lastSwing < 0.2
				if not swinging then
					swingingSince = nil
					continue
				end
				if not swingingSince then
					swingingSince, wait = os.clock(), between("BwAutoShootChargeLow", "BwAutoShootChargeHigh")
				end
				if os.clock() - swingingSince < wait then
					continue
				end
				local camera = workspace.CurrentCamera
				local fov = tonumber(Config.BwAutoShootFov) or 360
				local target
				for _, candidate in ipairs(BW.kitTargets("BwAutoShoot", 60)) do
					local offset = candidate.part.Position - camera.CFrame.Position
					if fov >= 360 or offset.Unit:Dot(camera.CFrame.LookVector) >= math.cos(math.rad(fov / 2)) then
						target = candidate
						break
					end
				end
				if not target then
					continue
				end
				local onHotbar = {}
				local _, observed = inventoryState()
				for _, slot in ipairs(observed.hotbar or {}) do
					if slot.item and slot.item.tool then
						onHotbar[slot.item.tool] = true
					end
				end
				local metas, client, fired = Game.projectileMeta(), Game.remotes(), false
				for _, launcher in ipairs(launchers()) do
					local meta = metas[launcher.projectile]
					local kitItem = kitLauncher(launcher.item.itemType)
					if Config.BwAutoShootFrosty and launcher.item.itemType:find("frost_staff", 1, true) then
						-- Auto Frosty: Sophia's staff is taken out of mist mode by its own ability first
						kitItem = false
						pcall(function()
							local frosty = Game.controller("FrostyGunController")
							local modes = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits["frosty-gun"]["frosty-gun-util"]).FrostyGunMode
							local abilities = Game.abilities()
							if frosty and modes and frosty.projectileMode ~= modes.PROJECTILE and abilities:canUseAbility("frosty_gun_swap") then
								abilities:useAbility("frosty_gun_swap")
								BW.state.frostySwaps = (BW.state.frostySwaps or 0) + 1
							end
						end)
						setthreadidentity(8)
					end
					if meta and type(meta.launchVelocity) == "number" and onHotbar[launcher.item.tool] and ((Config.BwAutoShootFrosty and launcher.item.itemType:find("frost_staff", 1, true) ~= nil) or (kitItem and Config.BwAutoShootKit) or (not kitItem and listed(Config.BwAutoShootProjectiles, launcher.ammo))) and os.clock() >= (ready[launcher.item.itemType] or 0) then
						local origin = root.Position + Vector3.new(0, 1.5, 0)
						local direction, time = ballistic(origin, target.part.Position, target.part.AssemblyLinearVelocity, meta.launchVelocity, meta.gravitationalAcceleration or 196.2)
						if direction and time <= (meta.lifetimeSec or 3) then
							ready[launcher.item.itemType] = os.clock() + (launcher.source.fireDelaySec or 0.1) + between("BwAutoShootRateLow", "BwAutoShootRateHigh")
							local ok, result = pcall(function()
								client:Get("SetInvItem"):CallServerAsync({ hand = launcher.item.tool }):await()
								return client:Get("ProjectileFire"):CallServer(launcher.item.tool, launcher.ammo, launcher.projectile, origin, root.Position, direction * meta.launchVelocity, Game.idUtil().generateId(8), { shotId = Game.idUtil().generateId(8), drawDurationSec = math.max(1, launcher.source.maxStrengthChargeSec or 0) }, workspace:GetServerTimeNow() - me:GetNetworkPing() * 0.1)
							end)
							setthreadidentity(8)
							BW.state.autoShots = (BW.state.autoShots or 0) + 1
							if ok and type(result) == "table" and result.accepted == true then
								BW.state.autoShotsAccepted = (BW.state.autoShotsAccepted or 0) + 1
							end
							fired = true
							task.wait(between("BwAutoShootSwitchLow", "BwAutoShootSwitchHigh"))
						end
					end
				end
				if fired and held and held.Parent then
					pcall(function()
						client:Get("SetInvItem"):CallServerAsync({ hand = held })
					end)
					setthreadidentity(8)
					swingingSince = nil
				end
			end
		end)
	end)

	-- ── Utility: CheatDetector, MatchHistoryViewer, SetEmote ──
	-- CheatDetector: watches the other players and says so when one keeps moving faster than their walk speed
	-- allows, holds altitude in mid air, stops falling over the void, or reports a console device. Strikes
	-- build up and decay, so one laggy moment says nothing.
	local STRICT = { Lenient = { speed = 10, reach = 3, hits = 6, interval = 0.06 }, Balanced = { speed = 6, reach = 2, hits = 4, interval = 0.04 }, Strict = { speed = 3, reach = 1, hits = 3, interval = 0.02 } }
	feature("BwCheatDetector", "CheatDetector", function(undo, entry)
		local seen = {}
		local function state(player)
			local record = seen[player]
			if not record then
				record = { speedAt = 0, speedStrikes = 0, flyStrikes = 0, fallStrikes = 0, told = {} }
				seen[player] = record
			end
			return record
		end
		undo(players.PlayerRemoving:Connect(function(player)
			seen[player] = nil
		end))
		local function tell(record, player, kind, text)
			if (record.told[kind] or 0) > os.clock() then
				return
			end
			record.told[kind] = os.clock() + 20
			BW.state.cheatFlags = (BW.state.cheatFlags or 0) + 1
			BW.state.cheatLast = player.Name .. " " .. text
			toast("CheatDetector", player.Name .. " " .. text, 10)
		end
		local function exempt(player, character, root, humanoid)
			if not character or not root or not humanoid or humanoid.Health <= 0 or character:FindFirstChildOfClass("ForceField") then
				return true
			end
			if workspace:GetServerTimeNow() - (player:GetAttribute("LastTeleported") or 0) <= 1.5 then
				return true
			end
			local record = seen[player]
			if record and os.clock() - (record.lastDamaged or 0) < 1.5 then
				return true
			end
			return humanoid.SeatPart ~= nil or (character:GetAttribute("InflatedBalloons") or 0) > 0 or character:FindFirstChildOfClass("VehicleSeat") ~= nil
		end
		local function deviceCheck(player)
			local device = player:GetAttribute("UserInputType")
			if (player ~= me or BW.cheatTestSelf) and Config.BwCheatDevice and type(device) == "string" and (device:upper() == "GAMEPAD" or device:upper() == "CONSOLE") then
				tell(state(player), player, "device", "may be cheating (device is set to console)")
			end
		end
		local function watchDevice(player)
			if player ~= me or BW.cheatTestSelf then
				undo(player:GetAttributeChangedSignal("UserInputType"):Connect(function()
					deviceCheck(player)
				end))
				deviceCheck(player)
			end
		end
		for _, player in ipairs(players:GetPlayers()) do
			watchDevice(player)
		end
		undo(players.PlayerAdded:Connect(watchDevice))
		-- Killaura, Reach, FastBreak, Scaffold, ChestSteal: ported from CatVape 19f6dfc67b on 2026-12-19, untested
		-- (a private match has no second player to set them off). Same events, limits and strike counts.
		local function rulesNow()
			return STRICT[Config.BwCheatStrictness] or STRICT.Balanced
		end
		local function strike(record, key)
			record[key] = (record[key] or 0) + 1
			task.delay(45, function()
				if entry.on and seen[record.player] == record and (record[key] or 0) > 0 then
					record[key] -= 1
				end
			end)
		end
		local function heldBy(player)
			local ok, inventory = pcall(function()
				return gameRequire(replicatedStorage.TS.inventory["inventory-util"]).InventoryUtil.getInventory(player)
			end)
			setthreadidentity(8)
			if ok and type(inventory) == "table" then
				return inventory.hand and inventory.hand.tool or nil, inventory
			end
			return nil, nil
		end
		pcall(function()
			BW.onDamage(undo, function(entity, _, damageType, _, fromEntity)
				if damageType ~= 0 or not fromEntity then
					return
				end
				local now = os.clock()
				local attacker = players:GetPlayerFromCharacter(fromEntity)
				local victim = entity and players:GetPlayerFromCharacter(entity)
				if victim then
					state(victim).lastDamaged = now
				end
				local ping = me:GetNetworkPing()
				if not attacker or attacker == me or ping > 0.35 then
					return
				end
				local record, rules = state(attacker), rulesNow()
				record.player = attacker
				local tool, meta, looked
				if Config.BwCheatDetectorKillaura and ((record.auraSwing or 0) == 0 or now - record.auraSwing >= 0.05) then
					record.auraSwing = now
					tool = heldBy(attacker)
					meta = tool and (Game.items() or {})[tool.Name] or nil
					looked = true
					local speed = (meta and meta.sword and meta.sword.attackSpeed) or 0.3
					local last = record.auraAttack or 0
					record.auraAttack = now
					if last > 0 then
						if now - last >= speed - rules.interval then
							if (record.auraStrikes or 0) > 0 then
								record.auraStrikes -= 1
							end
						else
							strike(record, "auraStrikes")
							if record.auraStrikes > rules.hits then
								tell(record, attacker, "killaura", "may be using killaura (swung faster than the weapon allows)")
							end
						end
					end
				end
				if not Config.BwCheatDetectorReach then
					return
				end
				local from, to = fromEntity.PrimaryPart, entity and entity.PrimaryPart
				if not from or not to then
					return
				end
				if workspace:GetServerTimeNow() - (attacker:GetAttribute("LastTeleported") or 0) <= 1 or now - (record.lastDamaged or 0) < 1.5 then
					return
				end
				if not looked then
					tool = heldBy(attacker)
					meta = tool and (Game.items() or {})[tool.Name] or nil
				end
				local constant = Game.combatConstant()
				local reach = (meta and meta.sword and meta.sword.attackRange) or (constant and constant.RAYCAST_SWORD_CHARACTER_DISTANCE) or 14.4
				local limit = (reach + rules.reach) * (1 + ping)
				local gap = (from.Position - to.Position).Magnitude
				if gap <= limit then
					if (record.reachStrikes or 0) > 0 then
						record.reachStrikes -= 1
					end
				else
					strike(record, "reachStrikes")
					if record.reachStrikes >= 3 then
						tell(record, attacker, "reach", ("may be using reach (landed hits from %d studs)"):format(math.round(gap)))
					end
				end
			end)
		end)
		pcall(function()
			local zap = Game.network().BreakBlockEventZap
			local disconnect = zap.On(function(...)
				local breaker = select(4, ...)
				if not Config.BwCheatDetectorFastBreak or typeof(breaker) ~= "Instance" or breaker == me then
					return
				end
				local ping = me:GetNetworkPing()
				if ping > 0.35 then
					return
				end
				local now = os.clock()
				local record = state(breaker)
				record.player = breaker
				local last = record.breakAt or 0
				record.breakAt = now
				if last == 0 or now - last < 0.02 then
					return
				end
				local tool = heldBy(breaker)
				local meta = tool and (Game.items() or {})[tool.Name] or nil
				local best = 2
				for _, value in pairs(meta and meta.breakBlock or {}) do
					if type(value) == "number" and value > best then
						best = value
					end
				end
				local floor = math.max(0.3 - best * 0.02 - math.clamp(ping, 0, 0.2), 0.08)
				if now - last >= floor then
					if (record.breakStrikes or 0) > 0 then
						record.breakStrikes -= 1
					end
				else
					strike(record, "breakStrikes")
					if record.breakStrikes >= rulesNow().hits then
						tell(record, breaker, "fastbreak", ("may be using fastbreak (broke blocks under %d ms apart)"):format(math.round(floor * 1000)))
					end
				end
				setthreadidentity(8)
			end)
			undo(function()
				if type(disconnect) == "function" then
					disconnect()
				end
			end)
		end)
		undo(game:GetService("CollectionService"):GetInstanceAddedSignal("block"):Connect(function(block)
			if not Config.BwCheatDetectorScaffold and not Config.BwCheatAntiFall then
				return
			end
			task.defer(function()
				if not entry.on then
					return
				end
				local placer = players:GetPlayerByUserId(block:GetAttribute("PlacedByUserId") or 0)
				if not placer or placer == me then
					return
				end
				local now = os.clock()
				local record = state(placer)
				record.player = placer
				record.lastPlaced = now
				if not Config.BwCheatDetectorScaffold or me:GetNetworkPing() > 0.35 then
					return
				end
				local tool, inventory = heldBy(placer)
				local metas = Game.items() or {}
				local meta = tool and metas[tool.Name] or nil
				if not meta or meta.block or not (inventory and inventory.items) then
					return
				end
				local hasBlock = false
				for _, item in pairs(inventory.items) do
					if metas[item.itemType] and metas[item.itemType].block then
						hasBlock = true
						break
					end
				end
				if not hasBlock then
					return
				end
				strike(record, "scaffoldStrikes")
				if record.scaffoldStrikes >= rulesNow().hits + 2 then
					tell(record, placer, "scaffold", "may be using scaffold (placed blocks without holding one)")
				end
			end)
		end))
		do
			local bursts, watched = {}, {}
			local function chestAdded(chest)
				task.spawn(function()
					local value = chest:WaitForChild("ChestFolderValue", 10)
					local folder = value and value.Value or nil
					if not folder or not entry.on or not chest:IsA("BasePart") or watched[folder] then
						return
					end
					watched[folder] = folder.ChildRemoved:Connect(function(child)
						if not Config.BwCheatDetectorChestSteal or not child:IsA("Accessory") or not folder.Parent or not chest.Parent then
							return
						end
						local now = os.clock()
						local burst = bursts[folder]
						if not burst then
							burst = { time = now + 0.05, count = 0, told = false }
							bursts[folder] = burst
						elseif now > burst.time then
							burst.time, burst.count, burst.told = now + 0.05, 0, false
						end
						burst.count += 1
						if burst.count < 6 or burst.told then
							return
						end
						burst.told = true
						local nearest, nearestGap = nil, 120
						for _, player in ipairs(players:GetPlayers()) do
							local root = player.Character and player.Character.PrimaryPart
							local life = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
							if root and life and life.Health > 0 then
								local gap = (chest.Position - root.Position).Magnitude
								if gap < nearestGap then
									nearest, nearestGap = player, gap
								end
							end
						end
						if nearest and nearest ~= me and nearestGap >= 16 then
							local record = state(nearest)
							if now >= (record.chestTold or 0) then
								record.chestTold = now + 15
								record.told.chest = 0
								tell(record, nearest, "chest", ("may be using cheststeal (emptied a chest from %d studs)"):format(math.round(nearestGap)))
							end
						end
					end)
				end)
			end
			undo(game:GetService("CollectionService"):GetInstanceAddedSignal("chest"):Connect(chestAdded))
			undo(function()
				for folder, connection in pairs(watched) do
					connection:Disconnect()
					watched[folder] = nil
				end
			end)
			for _, chest in ipairs(game:GetService("CollectionService"):GetTagged("chest")) do
				chestAdded(chest)
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.RespectCanCollide = true
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.12)
				local rules = STRICT[Config.BwCheatStrictness] or STRICT.Balanced
				local ping = me:GetNetworkPing()
				local _, _, gameState = inventoryState()
				if ping > 0.35 or not gameState.Game or gameState.Game.matchState ~= 1 then
					continue
				end
				local now = os.clock()
				for _, player in ipairs(players:GetPlayers()) do
					local character = player.Character
					local root = character and character.PrimaryPart
					local humanoid = character and character:FindFirstChildOfClass("Humanoid")
					-- BW.cheatTestSelf (test rig only) lets it judge me, since a private match has nobody else.
					if player == me and not BW.cheatTestSelf then
						continue
					end
					local record = state(player)
					if exempt(player, character, root, humanoid) then
						record.speedAt, record.speedStrikes, record.flyY, record.flyStrikes, record.fallY, record.fallStrikes = 0, 0, nil, 0, nil, 0
						continue
					end
					local position, velocity = root.Position, root.AssemblyLinearVelocity
					-- Speed: on the ground, further than walk speed (+ margin) allows over a quarter second.
					if Config.BwCheatSpeed then
						local window = 0.25 + math.clamp(ping, 0, 0.5)
						if record.speedAt > 0 then
							local elapsed = now - record.speedAt
							if elapsed >= window then
								if humanoid.FloorMaterial ~= Enum.Material.Air then
									local limit = (math.max(humanoid.WalkSpeed, 20) + rules.speed) * (1 + math.clamp(ping, 0, 0.5))
									local flat = Vector3.new(position.X - record.speedX, 0, position.Z - record.speedZ).Magnitude
									if flat > limit * elapsed then
										record.speedStrikes += 1
										if record.speedStrikes > rules.hits then
											tell(record, player, "speed", ("may be speeding (held over %d studs a second)"):format(limit))
										end
									elseif record.speedStrikes > 0 then
										record.speedStrikes -= 1
									end
								end
								record.speedAt, record.speedX, record.speedZ = now, position.X, position.Z
							end
						else
							record.speedAt, record.speedX, record.speedZ = now, position.X, position.Z
						end
					end
					-- Fly / AntiFall: nothing under them (18 / 300 studs) and the height does not change, or rises
					-- again without upward speed.
					if Config.BwCheatFly or Config.BwCheatAntiFall then
						params.FilterDescendantsInstances = { character, me.Character, workspace.CurrentCamera }
						local standing = blockAt(position - Vector3.new(0, 4, 0)) ~= nil
						if Config.BwCheatFly then
							if record.flyY and math.abs(position.Y - record.flyY) < 0.4 and not standing and not workspace:Raycast(position, Vector3.new(0, -18, 0), params) then
								record.flyStrikes += 1
								if record.flyStrikes > rules.hits * 3 then
									tell(record, player, "fly", "may be using fly (held altitude in mid air)")
								end
							elseif record.flyStrikes > 0 then
								record.flyStrikes -= 1
							end
							record.flyY = position.Y
						end
						if Config.BwCheatAntiFall then
							if record.fallY then
								local change = position.Y - record.fallY
								local odd = (change > 3 and velocity.Y <= 1) or (math.abs(change) < 0.4 and velocity.Y > -5)
								if odd and now - (record.lastPlaced or 0) >= 2 and not standing and not workspace:Raycast(position, Vector3.new(0, -300, 0), params) then
									record.fallStrikes += change > 3 and 2 or 1
									if record.fallStrikes > rules.hits * 3 then
										tell(record, player, "antifall", "may be using antifall (stopped falling over the void)")
									end
								elseif record.fallStrikes > 0 then
									record.fallStrikes -= 1
								end
							end
							record.fallY = position.Y
						end
					end
				end
			end
		end)
	end)

	-- MatchHistoryViewer: opens the game's own match-history window for my account (RequestMatchHistory).
	feature("BwMatchHistory", "MatchHistoryViewer", function(undo, entry)
		task.spawn(function()
			local ok, problem = pcall(function()
				local app = gameRequire(me.PlayerScripts.TS.controllers.global["match-history"].ui["match-history-moderation-app"]).MatchHistoryModerationApp
				local offline = gameRequire(replicatedStorage.TS.player["offline-player-util"]).OfflinePlayerUtil
				local apps = Game.apps()
				if not apps then
					return false
				end
				setthreadidentity(2)
				local player = offline.getOfflinePlayersByUserIds({ me.UserId }):expect()[1]
				apps:openApp({ app = app, appId = "MatchHistoryApp" }, { player = player, matchHistory = {} })
				setthreadidentity(8)
				BW.state.historyOpened = true
				local result = Game.remotes():Get("RequestMatchHistory"):CallServer(me.Name)
				setthreadidentity(2)
				BW.state.historyMatches = type(result) == "table" and type(result.matchHistory) == "table" and #result.matchHistory or -1
				if BW.state.historyMatches > 0 and apps:isAppOpen("MatchHistoryApp") then
					apps:closeApp("MatchHistoryApp")
					apps:openApp({ app = app, appId = "MatchHistoryApp" }, { player = player, matchHistory = result.matchHistory })
				end
				setthreadidentity(8)
			end)
			setthreadidentity(8)
			if not ok then
				toast("MatchHistoryViewer", "Could not open match history: " .. tostring(problem), 5)
				B.errors.MatchHistoryViewer = tostring(problem)
			end
			Config.BwMatchHistory = false
		end)
	end)

	--- Every emote the game knows, by display name, sorted (the list the Emote dropdown offers).
	function BW.emoteNames()
		local names, seen = {}, {}
		pcall(function()
			local folder = replicatedStorage.TS.locker.emote
			local metas = gameRequire(folder["emote-meta"]).EmoteMeta
			local none = gameRequire(folder["emote-type"]).EmoteType.NONE
			for id, meta in pairs(metas) do
				local name = type(meta) == "table" and meta.name
				if id ~= none and type(name) == "string" and not seen[name] then
					seen[name] = true
					table.insert(names, name)
				end
			end
		end)
		setthreadidentity(8)
		table.sort(names)
		return names
	end
	-- SetEmote: plays the chosen emote on my character (PlayingEmote attribute + its animation or picture).
	feature("BwSetEmote", "SetEmote", function(undo, entry)
		task.spawn(function()
			local ok, problem = pcall(function()
				local character = body()
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if not humanoid then
					return
				end
				local metas = gameRequire(replicatedStorage.TS.locker.emote["emote-meta"]).EmoteMeta
				local wanted, key, meta = tostring(Config.BwSetEmoteEmote or Config.BwSetEmoteName or "nightmare"):lower(), nil, nil
				for id, entryMeta in pairs(metas) do
					if type(entryMeta) == "table" and (tostring(entryMeta.name):lower() == wanted or tostring(id):lower() == wanted) then
						key, meta = id, entryMeta
						break
					end
				end
				if not meta then
					error("no emote called " .. wanted)
				end
				character:SetAttribute("PlayingEmote", key)
				local animation = meta.animation
				if not animation and meta.emoteDisplayType then
					local display = gameRequire(replicatedStorage.TS.locker.emote["emote-display-meta"]).EmoteDisplayMeta[meta.emoteDisplayType]
					animation = display and display.animation
				end
				local track, billboard
				if animation and animation.type then
					local util = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.shared.util["animation-util"]).AnimationUtil
					setthreadidentity(2)
					local object = util:getAnimation(animation.type)
					setthreadidentity(8)
					if object then
						track = humanoid:LoadAnimation(object)
						track.Looped = animation.looped or false
						track:Play(nil, nil, animation.speed or 1)
					end
				end
				local head = character:FindFirstChild("Head")
				if not meta.animation and head and type(meta.image) == "string" then
					billboard = Instance.new("BillboardGui")
					billboard.Size = UDim2.fromScale(6, 2.5)
					billboard.StudsOffset = Vector3.new(0, 2, 0)
					billboard.AlwaysOnTop = true
					billboard.Adornee = head
					local image = Instance.new("ImageLabel")
					image.AnchorPoint = Vector2.new(0.5, 1)
					image.Position = UDim2.fromScale(0.5, 1)
					image.Size = UDim2.fromScale(1, 1)
					image.Image = meta.image
					image.BackgroundTransparency = 1
					image.ScaleType = Enum.ScaleType.Fit
					image.Parent = billboard
					billboard.Parent = head
				end
				BW.state.emotePlayed = tostring(key) .. (track and " (animation)" or billboard and " (picture)" or " (attribute only)")
				task.delay(6, function()
					if track then
						track:Stop()
						track:Destroy()
					end
					if billboard then
						billboard:Destroy()
					end
					if character.Parent and character:GetAttribute("PlayingEmote") == key then
						character:SetAttribute("PlayingEmote", nil)
					end
				end)
			end)
			setthreadidentity(8)
			if not ok then
				B.errors.SetEmote = tostring(problem)
			end
			Config.BwSetEmote = false
		end)
	end)

	-- ── Utility: StaffDetector · Render: ESP, Chams, BedESP, ItemESP, StorageESP ──
	-- Everything this script draws in the world (name tags, boxes, highlights) lives in one folder of its own:
	-- a newer copy of the script removes the older copy's folder, so nothing is ever drawn twice.
	local guiRoot
	do
		local base = gethui and gethui() or game:GetService("CoreGui")
		for _, child in ipairs(base:GetChildren()) do
			if child.Name == "BedWarsWorld" or child.Name == "BwTag" then
				child:Destroy()
			end
		end
		guiRoot = Instance.new("Folder")
		guiRoot.Name = "BedWarsWorld"
		guiRoot.Parent = base
		task.spawn(function()
			while B.alive do
				task.wait(0.5)
			end
			guiRoot:Destroy()
		end)
	end
	--- A text tag floating over `part`; `update()` returns the text (and optionally a colour) every 0.2 s.
	local function tag(undo, part, offset, size)
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "BwTag"
		billboard.AlwaysOnTop = true
		billboard.Size = UDim2.fromOffset(220, 46)
		billboard.StudsOffset = offset or Vector3.new(0, 3, 0)
		billboard.Adornee = part
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.3
		label.Font = Enum.Font.GothamMedium
		label.TextSize = size or 13
		label.RichText = true
		label.Text = ""
		label.Parent = billboard
		billboard.Parent = guiRoot
		if type(undo) == "function" then
			undo(billboard)
		end
		return billboard, label
	end
	local function teamColor(player)
		return player and player.Team and player.TeamColor.Color or Color3.new(1, 1, 1)
	end

	-- StaffDetector: tells you (or unloads the hub) when someone who looks like staff is in the match:
	-- a short list of known accounts, rank 100+ in the game's group, staff clan tags, staff chat tags.
	local STAFF_USERS = { [1502104539] = true, [3826146717] = true, [4531785383] = true, [1049767300] = true, [4926350670] = true, [653085195] = true, [184655415] = true, [2752307430] = true, [5087196317] = true, [5744061325] = true, [1536265275] = true }
	local STAFF_CLANS = { gg = true, gg2 = true, dv = true, dv2 = true }
	local STAFF_TAGS = { ["AC MOD"] = true, ["AC MANAGER"] = true, ["LEAD MOD"] = true, ["SR MOD"] = true, ["JR MOD"] = true, MOD = true, ADMIN = true, STAFF = true, DEV = true, OWNER = true, MANAGER = true, DIRECTOR = true, ENGINEER = true }
	feature("BwStaffDetector", "StaffDetector", function(undo, entry)
		local ranks, alerted, tracked = {}, {}, {}
		local label
		pcall(function()
			local gui = Instance.new("ScreenGui")
			gui.Name = "BwStaff"
			gui.ResetOnSpawn = false
			label = Instance.new("TextLabel")
			label.AnchorPoint = Vector2.new(1, 0)
			label.Position = UDim2.new(1, -12, 0, 120)
			label.Size = UDim2.fromOffset(260, 80)
			label.BackgroundTransparency = 0.5
			label.BackgroundColor3 = Color3.fromRGB(22, 33, 42)
			label.TextColor3 = Color3.new(1, 1, 1)
			label.Font = Enum.Font.GothamMedium
			label.TextSize = 12
			label.TextYAlignment = Enum.TextYAlignment.Top
			label.Text = ""
			label.Parent = gui
			gui.Parent = guiRoot
			undo(gui)
		end)
		local function role(player)
			if Config.BwStaffUsers and STAFF_USERS[player.UserId] then
				return "Staff"
			end
			if Config.BwStaffGroup then
				if ranks[player.UserId] == nil then
					local ok, rank = pcall(player.GetRankInGroup, player, 5774246)
					ranks[player.UserId] = ok and type(rank) == "number" and rank or false
				end
				local rank = ranks[player.UserId]
				if rank and rank >= 100 then
					local ok, name = pcall(player.GetRoleInGroup, player, 5774246)
					return ok and name ~= "" and name or ("Staff (" .. rank .. ")")
				end
			end
			if Config.BwStaffClan then
				local clan = player:GetAttribute("ClanTag")
				if type(clan) == "string" and STAFF_CLANS[clan:lower()] then
					return "Clan (" .. clan .. ")"
				end
			end
			if Config.BwStaffChat then
				local tags = player:FindFirstChild("Tags")
				for _, value in ipairs(tags and tags:GetChildren() or {}) do
					if value:IsA("StringValue") then
						local text = value.Value:gsub("<[^>]+>", " "):gsub("[^%w]+", " "):match("^%s*(.-)%s*$"):upper()
						if STAFF_TAGS[text] then
							return text
						end
					end
				end
			end
			return nil
		end
		local function refresh()
			if not label then
				return
			end
			local lines, watchers = {}, 0
			for player, info in pairs(tracked) do
				watchers += info.spectator and 1 or 0
				table.insert(lines, player.DisplayName .. "  " .. info.role .. (info.spectator and "  (spectating)" or ""))
			end
			label.Visible = Config.BwStaffViewer == true
			if Config.BwStaffDetectorCompact ~= false then
				-- Compact: only how many of each role
				local counts, order = {}, {}
				for _, info in pairs(tracked) do
					if not counts[info.role] then
						counts[info.role] = 0
						table.insert(order, info.role)
					end
					counts[info.role] += 1
				end
				table.sort(order)
				lines = {}
				for _, name in ipairs(order) do
					table.insert(lines, name .. ": " .. counts[name])
				end
			end
			label.Text = (#lines == 0 and "NOBODY WATCHING" or table.concat(lines, "\n")) .. "\nSPECTATORS: " .. watchers
		end
		local function check(player)
			if player == me and not BW.staffTestSelf then
				return
			end
			local found = role(player)
			local spectator = player:GetAttribute("Spectator") == true
			if not found and not spectator then
				tracked[player] = nil
			else
				tracked[player] = { role = found or "Spectator", spectator = spectator }
			end
			refresh()
			if found and not alerted[player] then
				alerted[player] = true
				BW.state.staffFound = (BW.state.staffFound or 0) + 1
				BW.state.staffLast = player.Name .. " (" .. found .. ")"
				toast("StaffDetector", ("A potential staff member %s (@%s) %s (%s)"):format(player.DisplayName, player.Name, spectator and "started spectating you" or "is in your game", found), 20)
				if Config.BwStaffMode == "Uninject" then
					task.delay(1, function()
						toast("StaffDetector", "Unloading the script in 9 seconds", 9)
						task.delay(9, function()
							pcall(B.detach)
						end)
					end)
				elseif Config.BwStaffMode == "Profile" and BW.loadProfile then
					-- Profile: switch to the chosen profile (ported from CatVape 19f6dfc67b on 2026-12-19, untested with real staff)
					task.spawn(pcall, BW.loadProfile, tostring(Config.BwStaffDetectorProfile or "default"))
				end
			end
		end
		BW.staffCheck = check
		local function watch(player)
			undo(player:GetAttributeChangedSignal("Spectator"):Connect(function()
				check(player)
			end))
			undo(player:GetAttributeChangedSignal("ClanTag"):Connect(function()
				check(player)
			end))
			undo(player.DescendantAdded:Connect(function(object)
				if object.Name == "Tags" or (object.Parent and object.Parent.Name == "Tags") then
					check(player)
				end
			end))
			task.spawn(check, player)
		end
		for _, player in ipairs(players:GetPlayers()) do
			watch(player)
		end
		undo(players.PlayerAdded:Connect(watch))
		undo(players.PlayerRemoving:Connect(function(player)
			tracked[player], alerted[player] = nil, nil
			refresh()
		end))
		refresh()
	end)

	-- ESP. Modern: a box (corners / full / rounded / dot, 2D, 3D or skeleton), health bar, name tag with icons,
	-- equipment and inventory, all drawn on one screen layer. Legacy: the old plain name tag over the head.
	feature("BwEsp", "ESP", function(undo, entry)
		local BONES = {
			{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
			{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
			{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
			{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
			{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
		}
		local DEVICES = { PC = "PC", GAMEPAD = "Console", MOBILE = "Mobile" }
		local layer = Instance.new("ScreenGui")
		layer.Name, layer.ResetOnSpawn, layer.IgnoreGuiInset, layer.DisplayOrder = "PotentEsp", false, true, 40
		layer.Parent = guiRoot
		undo(layer)
		local records, legacy = {}, {}
		local enchantImages, rankImages, ranks = nil, nil, {}
		local function frame(parent, color)
			local made = Instance.new("Frame")
			made.BorderSizePixel, made.BackgroundColor3 = 0, color or Color3.new(1, 1, 1)
			made.Parent = parent
			return made
		end
		local function text(parent)
			local label = Instance.new("TextLabel")
			label.AutomaticSize, label.BackgroundColor3, label.BorderSizePixel = Enum.AutomaticSize.XY, Color3.new(0, 0, 0), 0
			label.RichText, label.TextStrokeTransparency, label.TextColor3 = true, 0.5, Color3.new(1, 1, 1)
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 2), UDim.new(0, 2)
			pad.Parent = label
			label.Parent = parent
			return label
		end
		local function build()
			local record = { corners = {}, bones = {}, icons = {} }
			record.holder = Instance.new("Frame")
			record.holder.BackgroundTransparency, record.holder.Size = 1, UDim2.fromScale(1, 1)
			record.holder.Parent = layer
			record.box = frame(record.holder)
			record.stroke = Instance.new("UIStroke")
			record.stroke.Parent = record.box
			record.round = Instance.new("UICorner")
			record.round.Parent = record.box
			for index = 1, 8 do
				record.corners[index] = frame(record.holder)
			end
			record.dot = frame(record.holder)
			record.dot.AnchorPoint = Vector2.new(0.5, 0.5)
			local circle = Instance.new("UICorner")
			circle.CornerRadius = UDim.new(1, 0)
			circle.Parent = record.dot
			record.barBack = frame(record.holder, Color3.new(0, 0, 0))
			record.barFill = frame(record.barBack, Color3.fromRGB(70, 196, 126))
			record.barFill.AnchorPoint, record.barFill.Position = Vector2.new(0, 1), UDim2.fromScale(0, 1)
			record.name = text(record.holder)
			record.name.AnchorPoint = Vector2.new(0.5, 1)
			record.info = text(record.holder)
			record.info.AnchorPoint = Vector2.new(0.5, 0)
			record.row = Instance.new("Frame")
			record.row.BackgroundTransparency, record.row.AnchorPoint, record.row.AutomaticSize = 1, Vector2.new(0.5, 1), Enum.AutomaticSize.X
			local list = Instance.new("UIListLayout")
			list.FillDirection, list.Padding = Enum.FillDirection.Horizontal, UDim.new(0, 2)
			list.Parent = record.row
			record.row.Parent = record.holder
			for index = 1, 14 do
				record.bones[index] = frame(record.holder)
				record.bones[index].AnchorPoint = Vector2.new(0.5, 0.5)
			end
			record.cube = Instance.new("BoxHandleAdornment")
			record.cube.AlwaysOnTop, record.cube.ZIndex, record.cube.Size = true, 5, Vector3.new(4, 6, 2)
			record.cube.Parent = layer
			record.outline = Instance.new("SelectionBox")
			record.outline.Parent = layer
			return record
		end
		local function drop(key)
			local record = records[key]
			if record then
				record.holder:Destroy()
				record.cube:Destroy()
				record.outline:Destroy()
				records[key] = nil
			end
			if legacy[key] then
				legacy[key].billboard:Destroy()
				legacy[key] = nil
			end
		end
		undo(function()
			for key in pairs(records) do
				drop(key)
			end
			for key in pairs(legacy) do
				drop(key)
			end
		end)
		undo(players.PlayerRemoving:Connect(drop))
		local function hue(prefix, fallback)
			return Color3.fromHSV(tonumber(Config[prefix .. "Hue"]) or fallback, tonumber(Config[prefix .. "Sat"]) or 0, 1)
		end
		--- Who is shown: other players by the settings, and with the test switch the map's creatures too.
		local function subjects(root)
			local list = {}
			for _, player in ipairs(players:GetPlayers()) do
				local character = player.Character
				local theirRoot = character and character.PrimaryPart
				if theirRoot and character:FindFirstChild("Head") and (player ~= me or Config.BwEspSelf) and (not Config.BwESPTeamCheck or player == me or team(player) ~= team(me)) and (player == me or (Config.BwEspPlayers ~= false and not BW.targetHidden(character, theirRoot, Config.BwEspInvisible == true, Config.BwEspWalls == true))) then
					table.insert(list, { key = player, player = player, character = character, root = theirRoot })
				end
			end
			if BW.testNpcs or Config.BwEspNpcs == true then
				for _, model in ipairs(game:GetService("CollectionService"):GetTagged("entity")) do
					if model:IsA("Model") and model:IsDescendantOf(workspace) and model.PrimaryPart and not players:GetPlayerFromCharacter(model) and not BW.targetHidden(model, model.PrimaryPart, Config.BwEspInvisible == true, Config.BwEspWalls == true) then
						table.insert(list, { key = model, character = model, root = model.PrimaryPart })
					end
				end
			end
			local limit = Config.BwEspDistanceCheck and (tonumber(Config.BwEspMaxDistance) or 250) or math.huge
			for index = #list, 1, -1 do
				list[index].distance = root and (list[index].root.Position - root.Position).Magnitude or 0
				if list[index].distance > limit then
					table.remove(list, index)
				end
			end
			return list
		end
		--- The slow part (texts, icons), a few times a second.
		local function describe(subject, record)
			local player, character = subject.player, subject.character
			local name = player and (Config.BwEspDisplayName and player.DisplayName or player.Name) or character.Name
			local health, most = character:GetAttribute("Health"), character:GetAttribute("MaxHealth")
			record.ratio = type(health) == "number" and math.clamp(health / math.max(most or 100, 1), 0, 1) or 1
			local healthText = type(health) == "number" and ("%d"):format(health) or nil
			local distanceText = ("%dm"):format(subject.distance)
			local device = Config.BwEspDevice and player and DEVICES[tostring(player:GetAttribute("UserInputType"))] or nil
			local top, under = {}, {}
			if device then
				table.insert(top, "[" .. device .. "]")
			end
			local base = 13 * (tonumber(Config.BwEspScale) or 1)
			if Config.BwEspName then
				table.insert(top, ('<font size="%d">%s</font>'):format(math.max(math.floor(base * (tonumber(Config.BwESPNameScale) or 1)), 6), name))
			end
			local distanceSize = math.max(math.floor(base * (tonumber(Config.BwESPDistanceScale) or 1)), 6)
			local distanceColor = Color3.fromHSV(tonumber(Config.BwESPDistanceColorHue) or 0, tonumber(Config.BwESPDistanceColorSat) or 0, tonumber(Config.BwESPDistanceColorVal) or 0.85)
			distanceText = ('<font size="%d" color="rgb(%d,%d,%d)">%s</font>'):format(distanceSize, distanceColor.R * 255, distanceColor.G * 255, distanceColor.B * 255, distanceText)
			local healthSize = math.max(math.floor(13 * (tonumber(Config.BwEspScale) or 1) * (tonumber(Config.BwEspHealthScale) or 1)), 6)
			for _, piece in ipairs({ Config.BwEspHealth and healthText and ('<font size="%d" color="rgb(110,230,140)">%s</font>'):format(healthSize, healthText) or false, Config.BwEspDistance and distanceText or false }) do
				if piece then
					table.insert(Config.BwEspInline ~= false and top or under, piece)
				end
			end
			local items = player and (Config.BwEspHeld or Config.BwEspEquipment or Config.BwESPArmor or Config.BwEspInventory) and Game.items() or nil
			local images = {}
			if items then
				local ok, inventory = pcall(function()
					return gameRequire(replicatedStorage.TS.inventory["inventory-util"]).InventoryUtil.getInventory(player)
				end)
				setthreadidentity(8)
				if ok and type(inventory) == "table" then
					local handMeta = inventory.hand and items[inventory.hand.itemType]
					if Config.BwEspHeld and handMeta then
						table.insert(under, handMeta.displayName or inventory.hand.itemType)
					end
					if Config.BwESPArmor and not Config.BwEspEquipment then
						-- Armor: helmet, chestplate, boots, in that order
						local bySlot = {}
						for _, piece in pairs(inventory.armor or {}) do
							local meta = type(piece) == "table" and items[piece.itemType]
							if meta and meta.armor and meta.armor.slot ~= nil and meta.image then
								bySlot[meta.armor.slot] = meta.image
							end
						end
						for slot = 0, 2 do
							if bySlot[slot] then
								table.insert(images, bySlot[slot])
							end
						end
					end
					if Config.BwEspEquipment then
						if handMeta and handMeta.image then
							table.insert(images, handMeta.image)
						end
						for _, piece in pairs(inventory.armor or {}) do
							local meta = type(piece) == "table" and items[piece.itemType]
							if meta and meta.image then
								table.insert(images, meta.image)
							end
						end
						local kit = player:GetAttribute("PlayingAsKits") or player:GetAttribute("PlayingAsKit")
						if kit and kit ~= "none" then
							table.insert(under, "kit: " .. tostring(kit))
						end
					end
					if Config.BwEspInventory then
						local wanted, counts, order = tostring(Config.BwEspInventoryItems or ""), {}, {}
						for _, item in ipairs(inventory.items or {}) do
							if wanted == "" or listed(wanted, item.itemType) then
								if not counts[item.itemType] then
									table.insert(order, item.itemType)
								end
								counts[item.itemType] = (counts[item.itemType] or 0) + (item.amount or 1)
							end
						end
						local parts = {}
						for _, itemType in ipairs(order) do
							table.insert(parts, ("%s x%d"):format(items[itemType] and items[itemType].displayName or itemType, counts[itemType]))
						end
						if #parts > 0 then
							table.insert(under, table.concat(parts, ", "))
						end
					end
				end
			end
			if Config.BwEspEnchant and player then
				if not enchantImages then
					enchantImages = {}
					pcall(function()
						for _, meta in pairs(gameRequire(replicatedStorage.TS.enchant["enchant-meta"]).EnchantMeta) do
							enchantImages["StatusEffect_" .. tostring(meta.statusEffect):gsub("_%d+$", "")] = meta.image
						end
					end)
					setthreadidentity(8)
				end
				for attribute in pairs(character:GetAttributes()) do
					local image = enchantImages[(attribute:gsub("_%d+$", ""))]
					if image then
						table.insert(images, image)
						break
					end
				end
			end
			if Config.BwEspRank and player then
				-- asked once per player
				if ranks[player] == nil then
					ranks[player] = ""
					task.spawn(function()
						local ok, result = pcall(function()
							return Game.remotes():Get("FetchRanks"):CallServer({ player.UserId })
						end)
						setthreadidentity(8)
						local division = ok and type(result) == "table" and result[1] and result[1].rankDivision
						if division then
							pcall(function()
								rankImages = rankImages or gameRequire(replicatedStorage.TS.rank["rank-meta"]).RankMeta
								ranks[player] = rankImages[division] and rankImages[division].image or ""
							end)
							setthreadidentity(8)
						end
					end)
				elseif ranks[player] ~= "" then
					table.insert(images, ranks[player])
				end
			end
			local size = math.floor(22 * (tonumber(Config.BwEspIconScale) or 1))
			for index, image in ipairs(images) do
				local icon = record.icons[index]
				if not icon then
					icon = Instance.new("ImageLabel")
					icon.BackgroundTransparency, icon.ScaleType = 1, Enum.ScaleType.Fit
					icon.Parent = record.row
					record.icons[index] = icon
				end
				icon.Image, icon.Size, icon.Visible = image, UDim2.fromOffset(size, size), true
			end
			for index = #images + 1, #record.icons do
				record.icons[index].Visible = false
			end
			record.iconCount, record.iconSize = #images, size
			record.name.Text = table.concat(top, "  ")
			record.info.Text = table.concat(under, "\n")
			local marked = player and Config.BwEspHighlighted and Config.BwEspHighlighted ~= "" and (listed(Config.BwEspHighlighted, player.Name) or listed(Config.BwEspHighlighted, player.DisplayName))
			record.color = marked and hue("BwEspHighlight", 0.83) or (player and teamColor(player) or Color3.fromRGB(255, 170, 60))
			-- Name color: used once it has any strength; at strength 0 the name keeps the team colour
			record.nameColor = (not marked and (tonumber(Config.BwESPNameColorSat) or 0) > 0) and Color3.fromHSV(tonumber(Config.BwESPNameColorHue) or 0, tonumber(Config.BwESPNameColorSat) or 0, tonumber(Config.BwESPNameColorVal) or 1) or nil
			record.teamColor = player and teamColor(player) or record.color
		end
		local nextDescribe = 0
		undo(runService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			local _, root = body()
			if not camera then
				return
			end
			local modern = Config.BwEspStyle ~= "Legacy"
			local now = os.clock()
			local slow = now >= nextDescribe
			if slow then
				nextDescribe = now + 0.2
			end
			local live = {}
			local list = subjects(root)
			for _, subject in ipairs(list) do
				live[subject.key] = true
				if not modern then
					if records[subject.key] then
						records[subject.key].holder:Destroy()
						records[subject.key].cube:Destroy()
						records[subject.key].outline:Destroy()
						records[subject.key] = nil
					end
					local head = subject.character:FindFirstChild("Head") or subject.root
					local old = legacy[subject.key]
					if not old or old.head ~= head then
						if old then
							old.billboard:Destroy()
						end
						local billboard, label = tag(undo, head, Vector3.new(0, 2.4, 0), 13)
						old = { billboard = billboard, label = label, head = head }
						legacy[subject.key] = old
					end
					if slow then
						local parts = {}
						if Config.BwEspName or Config.BwESPBoxName then
							table.insert(parts, subject.player and (Config.BwEspDisplayName and subject.player.DisplayName or subject.player.Name) or subject.character.Name)
						end
						local health = subject.character:GetAttribute("Health")
						if Config.BwEspHealth and type(health) == "number" then
							table.insert(parts, ("%d/%d"):format(health, subject.character:GetAttribute("MaxHealth") or 100))
						end
						if Config.BwEspDistance then
							table.insert(parts, ("%dm"):format(subject.distance))
						end
						old.label.Text = table.concat(parts, "  ")
						old.label.TextColor3 = subject.player and teamColor(subject.player) or Color3.fromRGB(255, 170, 60)
						old.label.TextSize = 13 * (tonumber(Config.BwEspScale) or 1) * (tonumber(Config.BwESPNameScale) or 1)
						old.label.BackgroundColor3 = Color3.new(0, 0, 0)
						old.label.BackgroundTransparency = Config.BwESPShowBackground and 0.5 or 1
						local asset = tostring(Config.BwESPFontAsset or "")
						if asset ~= "" and old.fontAsset ~= asset then
							old.fontAsset = asset
							pcall(function()
								old.label.FontFace = Font.new(asset:match("^%d+$") and ("rbxassetid://" .. asset) or asset)
							end)
						end
					end
					continue
				end
				if legacy[subject.key] then
					legacy[subject.key].billboard:Destroy()
					legacy[subject.key] = nil
				end
				local record = records[subject.key]
				if not record then
					record = build()
					records[subject.key] = record
					describe(subject, record)
				elseif slow then
					describe(subject, record)
				end
				local centre = subject.root.Position
				local topPoint, topOn = camera:WorldToViewportPoint(centre + Vector3.new(0, 3.2, 0))
				local bottomPoint = camera:WorldToViewportPoint(centre - Vector3.new(0, 3.2, 0))
				local onScreen = topOn and topPoint.Z > 0
				record.holder.Visible = onScreen
				local mode = Config.BwEspMode or "2D"
				local showBox = Config.BwEspBox ~= false
				local boxColor = (tonumber(Config.BwEspBoxSat) or 0) > 0 and hue("BwEspBox", 0) or record.color
				local fillAlpha = tonumber(Config.BwEspTransparency) or 0.5
				-- 3D: a real box around the body
				record.cube.Adornee = (showBox and mode == "3D" and Config.BwEspFilled) and subject.root or nil
				record.cube.Color3, record.cube.Transparency = boxColor, fillAlpha
				record.outline.Adornee = (showBox and mode == "3D") and subject.character or nil
				record.outline.Color3, record.outline.LineThickness = boxColor, 0.02 * (tonumber(Config.BwEspBoxThickness) or 1)
				if not onScreen then
					continue
				end
				local height = math.abs(bottomPoint.Y - topPoint.Y)
				local width = height * 0.55
				local left, top = topPoint.X - width / 2, math.min(topPoint.Y, bottomPoint.Y)
				local thick = math.clamp(tonumber(Config.BwEspBoxThickness) or 1, 1, 4)
				local style = Config.BwEspBoxStyle or "Corners"
				local flat = showBox and mode == "2D"
				record.box.Visible = flat and (style == "Full" or style == "Rounded")
				if record.box.Visible then
					record.box.Position, record.box.Size = UDim2.fromOffset(left, top), UDim2.fromOffset(width, height)
					record.box.BackgroundColor3, record.box.BackgroundTransparency = boxColor, Config.BwEspFilled and fillAlpha or 1
					record.stroke.Color, record.stroke.Thickness = boxColor, thick
					record.round.CornerRadius = UDim.new(0, style == "Rounded" and math.max(width * 0.12, 3) or 0)
				end
				local cornersOn = flat and style == "Corners"
				local arm = math.max(width * 0.25, 3)
				for index, corner in ipairs(record.corners) do
					corner.Visible = cornersOn
					if cornersOn then
						local right, low, upright = index % 2 == 0, index > 4, index == 3 or index == 4 or index == 7 or index == 8
						corner.BackgroundColor3 = boxColor
						corner.Size = upright and UDim2.fromOffset(thick, arm) or UDim2.fromOffset(arm, thick)
						local x = right and (left + width - (upright and thick or arm)) or left
						local y = low and (top + height - (upright and arm or thick)) or top
						corner.Position = UDim2.fromOffset(x, y)
					end
				end
				record.dot.Visible = flat and style == "Dot"
				if record.dot.Visible then
					local size = 4 + thick * 3
					record.dot.Size, record.dot.Position, record.dot.BackgroundColor3 = UDim2.fromOffset(size, size), UDim2.fromOffset(topPoint.X, (topPoint.Y + bottomPoint.Y) / 2), record.teamColor
				end
				-- skeleton
				local bonesOn = showBox and mode == "Skeleton"
				for index, bone in ipairs(record.bones) do
					local first = bonesOn and subject.character:FindFirstChild(BONES[index][1])
					local second = first and subject.character:FindFirstChild(BONES[index][2])
					if first and second then
						local a, aOn = camera:WorldToViewportPoint(first.Position)
						local b, bOn = camera:WorldToViewportPoint(second.Position)
						bone.Visible = aOn and bOn
						if bone.Visible then
							local delta = Vector2.new(b.X - a.X, b.Y - a.Y)
							bone.Size, bone.Position = UDim2.fromOffset(delta.Magnitude, thick), UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
							bone.Rotation, bone.BackgroundColor3 = math.deg(math.atan2(delta.Y, delta.X)), boxColor
						end
					else
						bone.Visible = false
					end
				end
				-- health bar on the left
				record.barBack.Visible = Config.BwEspHealthBar ~= false and subject.character:GetAttribute("Health") ~= nil
				if record.barBack.Visible then
					local barWidth = math.clamp(tonumber(Config.BwEspHealthBarWidth) or 2, 1, 6)
					record.barBack.Position, record.barBack.Size = UDim2.fromOffset(left - barWidth - 3, top), UDim2.fromOffset(barWidth, height)
					record.barFill.Size = UDim2.fromScale(1, record.ratio or 1)
					record.barFill.BackgroundColor3 = Color3.fromHSV((record.ratio or 1) * 0.33, 0.8, 0.9)
				end
				-- texts
				local scale = tonumber(Config.BwEspScale) or 1
				local font = Enum.Font.GothamBold
				pcall(function()
					font = (function(name, fallback)
						local ok, found = pcall(function()
							return Enum.Font[name]
						end)
						return ok and found or Enum.Font[fallback]
					end)(Config.BwEspFont, "GothamBold")
				end)
				local backAlpha = Config.BwEspBackground and (tonumber(Config.BwEspBackAlpha) or 0.6) or 1
				for _, label in ipairs({ record.name, record.info }) do
					label.Font, label.TextSize, label.BackgroundTransparency = font, math.max(math.floor(13 * scale), 6), backAlpha
				end
				record.name.TextColor3, record.info.TextColor3 = record.nameColor or record.color, Color3.new(1, 1, 1)
				record.name.Visible = record.name.Text ~= ""
				record.name.Position = UDim2.fromOffset(topPoint.X, top - 3)
				record.info.Visible = record.info.Text ~= ""
				record.info.Position = UDim2.fromOffset(topPoint.X, top + height + 3)
				record.row.Visible = (record.iconCount or 0) > 0
				record.row.Size = UDim2.fromOffset(0, record.iconSize or 22)
				record.row.Position = UDim2.fromOffset(topPoint.X, top - 5 - (record.name.Visible and record.name.AbsoluteSize.Y or 0))
			end
			BW.state.espTags = 0
			for key in pairs(records) do
				if not live[key] then
					drop(key)
				else
					BW.state.espTags += 1
				end
			end
			for key in pairs(legacy) do
				if not live[key] then
					drop(key)
				else
					BW.state.espTags += 1
				end
			end
		end))
	end)

	-- Chams. Highlight: fill + outline on the character. X-Ray / Model: a live copy of the character drawn on
	-- a screen layer over everything (Model only while they are behind a wall). ForceField / Neon: a glowing
	-- shell on every body part. Grid / Scanlines: lines drawn on every body part, through walls.
	feature("BwChams", "Chams", function(undo, entry)
		local npcLights = {}
		undo(function()
			for model, light in pairs(npcLights) do
				light:Destroy()
				npcLights[model] = nil
			end
		end)
		local lights, shells, copies = {}, {}, {}
		local view = Instance.new("ViewportFrame")
		view.Name, view.BackgroundTransparency, view.Size, view.Ambient, view.LightColor = "PotentChams", 1, UDim2.fromScale(1, 1), Color3.new(1, 1, 1), Color3.new(1, 1, 1)
		local screen = Instance.new("ScreenGui")
		screen.Name, screen.IgnoreGuiInset, screen.ResetOnSpawn, screen.DisplayOrder = "PotentChams", true, false, 30
		view.Parent = screen
		screen.Parent = guiRoot
		undo(screen)
		local function clearShell(player)
			for _, object in ipairs(shells[player] or {}) do
				object:Destroy()
			end
			shells[player] = nil
		end
		local function clearCopy(player)
			if copies[player] then
				copies[player].model:Destroy()
				copies[player] = nil
			end
		end
		local function clear(player)
			if lights[player] then
				lights[player]:Destroy()
				lights[player] = nil
			end
			clearShell(player)
			clearCopy(player)
		end
		undo(function()
			for _, set in ipairs({ lights, shells, copies }) do
				for player in pairs(set) do
					clear(player)
				end
			end
		end)
		undo(players.PlayerRemoving:Connect(clear))
		local sight = RaycastParams.new()
		sight.FilterType = Enum.RaycastFilterType.Exclude
		local function inSight(character)
			local camera = workspace.CurrentCamera
			local theirRoot = character.PrimaryPart
			if not camera or not theirRoot then
				return false
			end
			sight.FilterDescendantsInstances = { character, me.Character, camera }
			return workspace:Raycast(camera.CFrame.Position, theirRoot.Position - camera.CFrame.Position, sight) == nil
		end
		local function bodyParts(character)
			local list = {}
			for _, part in ipairs(character:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					table.insert(list, part)
				end
			end
			return list
		end
		--- ForceField / Neon / Grid / Scanlines: one shell (and its lines) per body part.
		local function shell(player, character, style, color, walls)
			local key = style .. tostring(walls)
			if shells[player] and shells[player].key == key and shells[player].character == character then
				for _, object in ipairs(shells[player]) do
					if object:IsA("BoxHandleAdornment") then
						object.Color3 = color
					elseif object:IsA("SurfaceGui") then
						for _, line in ipairs(object:GetChildren()) do
							line.BackgroundColor3 = color
						end
					end
				end
				return
			end
			clearShell(player)
			local made = { key = key, character = character }
			for _, part in ipairs(bodyParts(character)) do
				if style == "ForceField" or style == "Neon" then
					local box = Instance.new("BoxHandleAdornment")
					box.Adornee, box.Size, box.AlwaysOnTop, box.ZIndex = part, part.Size + Vector3.new(0.08, 0.08, 0.08), walls, 4
					box.Color3, box.Transparency = color, style == "Neon" and 0.15 or 0.65
					box.Parent = guiRoot
					table.insert(made, box)
				else
					for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
						local surface = Instance.new("SurfaceGui")
						surface.Adornee, surface.Face, surface.AlwaysOnTop, surface.LightInfluence = part, face, walls, 0
						surface.CanvasSize = Vector2.new(60, 60)
						for row = 0, 5 do
							local line = Instance.new("Frame")
							line.BorderSizePixel, line.BackgroundColor3 = 0, color
							line.Size, line.Position = UDim2.new(1, 0, 0, 3), UDim2.fromOffset(0, row * 11 + 2)
							line.Parent = surface
						end
						if style == "Grid" then
							for column = 0, 5 do
								local line = Instance.new("Frame")
								line.BorderSizePixel, line.BackgroundColor3 = 0, color
								line.Size, line.Position = UDim2.new(0, 3, 1, 0), UDim2.fromOffset(column * 11 + 2, 0)
								line.Parent = surface
							end
						end
						surface.Parent = guiRoot
						table.insert(made, surface)
					end
				end
			end
			shells[player] = made
		end
		--- X-Ray / Model: a copy of the character inside the screen layer, moved with the real one every frame.
		local function copy(player, character, flat, color)
			local record = copies[player]
			if not record or record.character ~= character or record.flat ~= flat then
				clearCopy(player)
				local was = character.Archivable
				character.Archivable = true
				local ok, model = pcall(character.Clone, character)
				character.Archivable = was
				if not ok or not model then
					return
				end
				record = { model = model, character = character, flat = flat, pairs = {} }
				for _, object in ipairs(model:GetDescendants()) do
					if object:IsA("LuaSourceContainer") or object:IsA("BillboardGui") or object:IsA("Sound") or object:IsA("ParticleEmitter") then
						object:Destroy()
					elseif object:IsA("BasePart") then
						object.Anchored = true
						local real = character:FindFirstChild(object.Name, true)
						if real and real:IsA("BasePart") then
							table.insert(record.pairs, { object, real })
						end
						if flat then
							object.Color, object.Material = color, Enum.Material.SmoothPlastic
							if object:IsA("MeshPart") then
								object.TextureID = ""
							end
						end
					elseif flat and (object:IsA("Decal") or object:IsA("Shirt") or object:IsA("Pants") or object:IsA("SurfaceAppearance")) then
						object:Destroy()
					end
				end
				model.Parent = view
				copies[player] = record
			end
			return record
		end
		undo(runService.RenderStepped:Connect(function()
			view.CurrentCamera = workspace.CurrentCamera
			view.ImageTransparency = math.clamp((tonumber(Config.BwChamsModelAlpha) or 0) / 100, 0, 1)
			for _, record in pairs(copies) do
				if record.shown then
					for _, pair in ipairs(record.pairs) do
						if pair[2].Parent then
							pair[1].CFrame = pair[2].CFrame
						end
					end
				end
			end
		end))
		task.spawn(function()
			while entry.on and B.alive do
				BW.state.chams = 0
				local style = Config.BwChamsStyle or "Highlight"
				local _, root = body()
				local list = {}
				for _, player in ipairs(players:GetPlayers()) do
					local character = player.Character
					if character and character.PrimaryPart and (player ~= me or BW.chamsTestSelf or Config.BwChamsShowSelf) and (Config.BwChamsTeam or team(player) ~= team(me) or player == me) and (player == me or (Config.BwChamsPlayers ~= false and not BW.targetHidden(character, character.PrimaryPart, Config.BwChamsInvisible == true, Config.BwChamsHideWalled == true))) then
						table.insert(list, { player = player, character = character, distance = root and (character.PrimaryPart.Position - root.Position).Magnitude or 0 })
					else
						clear(player)
					end
				end
				-- NPCs: a plain highlight on every non-player entity (the other styles are player-only)
				local liveNpcs = {}
				if Config.BwChamsNpcs == true or BW.testNpcs then
					for _, model in ipairs(game:GetService("CollectionService"):GetTagged("entity")) do
						if model:IsA("Model") and model:IsDescendantOf(workspace) and model.PrimaryPart and not players:GetPlayerFromCharacter(model) and not BW.targetHidden(model, model.PrimaryPart, Config.BwChamsInvisible == true, Config.BwChamsHideWalled == true) then
							liveNpcs[model] = true
							local light = npcLights[model]
							if not light then
								light = Instance.new("Highlight")
								light.Adornee = model
								light.Parent = guiRoot
								npcLights[model] = light
							end
							local tint = (tonumber(Config.BwChamsFillColorSat) or 0) > 0 and Color3.fromHSV(tonumber(Config.BwChamsFillColorHue) or 0, tonumber(Config.BwChamsFillColorSat) or 0, tonumber(Config.BwChamsFillColorVal) or 1) or Color3.fromRGB(255, 170, 60)
							light.FillColor, light.OutlineColor = tint, tint
							light.FillTransparency = Config.BwChamsFill and (tonumber(Config.BwChamsFillAlpha) or 50) / 100 or 1
							light.OutlineTransparency = Config.BwChamsOutline and (tonumber(Config.BwChamsOutlineAlpha) or 0) / 100 or 1
							light.DepthMode = Config.BwChamsWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
						end
					end
				end
				for model, light in pairs(npcLights) do
					if not liveNpcs[model] or not model.Parent then
						light:Destroy()
						npcLights[model] = nil
					end
				end
				table.sort(list, function(a, b)
					return a.distance < b.distance
				end)
				local drawn = 0
				for _, item in ipairs(list) do
					local player, character = item.player, item.character
					local color = teamColor(player)
					local seen = (Config.BwChamsVisible or style == "Model") and inSight(character)
					if Config.BwChamsVisible and seen and style ~= "Model" and style ~= "X-Ray" then
						color = Color3.fromHSV(tonumber(Config.BwChamsVisibleFillColorHue) or 0.33, tonumber(Config.BwChamsVisibleFillColorSat) or 1, tonumber(Config.BwChamsVisibleFillColorVal) or 1)
					end
					-- Fill color / Outline color: used once they have any strength; at strength 0 the team colour stays
					local fillColor, outlineColor = color, color
					if not (Config.BwChamsVisible and seen) and (tonumber(Config.BwChamsFillColorSat) or 0) > 0 then
						fillColor = Color3.fromHSV(tonumber(Config.BwChamsFillColorHue) or 0, tonumber(Config.BwChamsFillColorSat) or 0, tonumber(Config.BwChamsFillColorVal) or 1)
					end
					if (tonumber(Config.BwChamsOutlineColorSat) or 0) > 0 then
						outlineColor = Color3.fromHSV(tonumber(Config.BwChamsOutlineColorHue) or 0, tonumber(Config.BwChamsOutlineColorSat) or 0, tonumber(Config.BwChamsOutlineColorVal) or 1)
					end
					if style == "Highlight" then
						clearShell(player)
						clearCopy(player)
						local light = lights[player]
						if not light or light.Adornee ~= character then
							if light then
								light:Destroy()
							end
							light = Instance.new("Highlight")
							light.Adornee = character
							light.Parent = guiRoot
							lights[player] = light
						end
						light.FillColor, light.OutlineColor = fillColor, outlineColor
						light.FillTransparency = Config.BwChamsFill and (tonumber(Config.BwChamsFillAlpha) or 50) / 100 or 1
						light.OutlineTransparency = Config.BwChamsOutline and (tonumber(Config.BwChamsOutlineAlpha) or 0) / 100 or 1
						light.DepthMode = Config.BwChamsWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
						BW.state.chams += 1
					else
						if lights[player] then
							lights[player]:Destroy()
							lights[player] = nil
						end
						if style == "Model" or style == "X-Ray" then
							clearShell(player)
							local near = item.distance <= (tonumber(Config.BwChamsModelDistance) or 250) and drawn < (tonumber(Config.BwChamsModelPlayers) or 6)
							local wanted = near and (style == "X-Ray" or not seen)
							if near then
								local record = copy(player, character, style == "X-Ray", color)
								if record then
									record.shown = wanted
									record.model.Parent = wanted and view or nil
									if wanted then
										drawn += 1
										BW.state.chams += 1
									end
								end
							else
								clearCopy(player)
							end
						elseif style == "Hex" then
							-- not built: falls back to the grid
							clearCopy(player)
							shell(player, character, "Grid", color, Config.BwChamsWalls == true)
							BW.state.chams += 1
						else
							clearCopy(player)
							shell(player, character, style, color, Config.BwChamsWalls == true)
							BW.state.chams += 1
						end
					end
				end
				BW.state.chamsStyle = style
				task.wait(0.3)
			end
		end)
	end)

	-- BedESP: a box, the team name, health and distance on every bed (your own hidden by default).
	feature("BwBedEsp", "BedESP", function(undo, entry)
		-- Drawn flat on the screen, like the reference: a box around the bed (corner brackets or a full frame, in
		-- the team colour with a dark edge), a thin health bar on its left, the name above and the distance below.
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "BwBedEsp", false, true, 4
		gui.Parent = guiRoot
		undo(gui)
		local shown = {}
		local function bar(parent, z)
			local frame = Instance.new("Frame")
			frame.BorderSizePixel, frame.ZIndex = 0, z
			frame.Parent = parent
			return frame
		end
		local function text(parent)
			local label = Instance.new("TextLabel")
			label.AutomaticSize, label.Size = Enum.AutomaticSize.XY, UDim2.fromOffset(0, 0)
			label.BackgroundColor3, label.BorderSizePixel = Color3.new(0, 0, 0), 0
			label.Font, label.RichText, label.TextStrokeTransparency = Enum.Font.GothamMedium, true, 0.5
			label.ZIndex = 3
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 1), UDim.new(0, 2)
			pad.Parent = label
			label.Parent = parent
			return label
		end
		local function make(bed)
			local holder = Instance.new("Frame")
			holder.BackgroundTransparency, holder.Size = 1, UDim2.fromScale(1, 1)
			holder.Parent = gui
			local record = { holder = holder, edges = {}, backs = {} }
			-- 8 pieces: with "Corners" they are the two arms of each corner, with a full box the four sides
			for index = 1, 8 do
				record.backs[index] = bar(holder, 1)
				record.backs[index].BackgroundColor3 = Color3.new(0, 0, 0)
				record.edges[index] = bar(holder, 2)
			end
			record.healthBack = bar(holder, 1)
			record.healthBack.BackgroundColor3 = Color3.new(0, 0, 0)
			record.healthFill = bar(holder, 2)
			record.name = text(holder)
			record.name.AnchorPoint = Vector2.new(0.5, 1)
			record.distance = text(holder)
			record.distance.AnchorPoint = Vector2.new(0.5, 0)
			shown[bed] = record
			return record
		end
		local function clear(bed)
			if shown[bed] then
				shown[bed].holder:Destroy()
				shown[bed] = nil
			end
		end
		-- slow part: which beds, their team, colour and texts
		task.spawn(function()
			while entry.on and B.alive do
				local _, root = body()
				local mine = "Team" .. tostring(me:GetAttribute("Team") or -1) .. "NoBreak"
				local live = {}
				for _, bed in ipairs(game:GetService("CollectionService"):GetTagged("bed")) do
					local distance = root and (bed.Position - root.Position).Magnitude or 0
					local show = bed:IsA("BasePart") and not (Config.BwBedEspHideOwn and bed:GetAttribute(mine)) and not (Config.BwBedEspDistanceCheck and distance > (tonumber(Config.BwBedEspMaxDistance) or 250))
					if show then
						live[bed] = true
						local record = shown[bed] or make(bed)
						local color, name = Color3.new(1, 1, 1), "Bed"
						-- Team name from the game's TeamController, colour from the Roblox team of that name.
						local okTeam, info = pcall(function()
							return Game.controller("TeamController"):getTeamById(tostring(bed:GetAttribute("TeamId")))
						end)
						setthreadidentity(8)
						if okTeam and info and info.name then
							name = info.name .. " Bed"
							local side = game:GetService("Teams"):FindFirstChild(info.name)
							if side and Config.BwBedEspTeamColor then
								color = side.TeamColor.Color
							end
						end
						local nameTint = color
						if not Config.BwBedEspTeamColor then
							-- with Team color off: Color paints the box, Name color the text
							color = Color3.fromHSV(tonumber(Config.BwBedESPColorHue) or 0, tonumber(Config.BwBedESPColorSat) or 0, tonumber(Config.BwBedESPColorVal) or 1)
							nameTint = Color3.fromHSV(tonumber(Config.BwBedESPNameColorHue) or 0, tonumber(Config.BwBedESPNameColorSat) or 0, tonumber(Config.BwBedESPNameColorVal) or 1)
						end
						local whole = tonumber(Config.BwBedEspScale) or 1
						local health, most = tonumber(bed:GetAttribute("Health")), tonumber(bed:GetAttribute("MaxHealth"))
						record.color, record.part = color, (health and most and most > 0) and math.clamp(health / most, 0, 1) or nil
						local top = {}
						if Config.BwBedEspName then
							table.insert(top, name)
						end
						if Config.BwBedEspHealth and health and most then
							table.insert(top, ('<font size="%d">%d/%d</font>'):format(math.max(math.floor(13 * whole * (tonumber(Config.BwBedEspHealthScale) or 1)), 5), health, most))
						end
						record.name.Text = table.concat(top, "  ")
						record.name.Visible = #top > 0
						record.name.TextSize = math.max(math.floor(13 * whole * (tonumber(Config.BwBedEspNameScale) or 1)), 5)
						record.name.TextColor3 = nameTint
						record.distance.Visible = Config.BwBedEspDistance == true
						record.distance.Text = ("%dm"):format(distance)
						record.distance.TextSize = math.max(math.floor(12 * whole * (tonumber(Config.BwBedEspDistanceScale) or 1)), 5)
						record.distance.TextColor3 = Color3.fromHSV(tonumber(Config.BwBedEspDistanceHue) or 0, tonumber(Config.BwBedEspDistanceSat) or 0, tonumber(Config.BwBedEspDistanceVal) or 0.85)
						local plate = Config.BwBedEspBackground ~= false and (tonumber(Config.BwBedESPBackgroundTransparency) or 0.6) or 1
						record.name.BackgroundTransparency, record.distance.BackgroundTransparency = plate, plate
					end
				end
				BW.state.bedEsp = 0
				for bed in pairs(shown) do
					if not live[bed] or not bed.Parent then
						clear(bed)
					else
						BW.state.bedEsp += 1
					end
				end
				task.wait(0.3)
			end
		end)
		-- fast part: where the box is on the screen
		local SIGNS = { -1, 1 }
		undo(runService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			local thick = math.clamp(tonumber(Config.BwBedEspThickness) or 1, 1, 4)
			local corners = Config.BwBedESPBoxStyle ~= "Full" and Config.BwBedESPBoxStyle ~= "Rounded"
			local wantBox, wantBar = Config.BwBedEspBox == true, Config.BwBedEspBar ~= false
			local barWide = math.clamp(tonumber(Config.BwBedEspBarWidth) or 2, 1, 6)
			for bed, record in pairs(shown) do
				local left, top, right, bottom, behind = math.huge, math.huge, -math.huge, -math.huge, false
				if bed.Parent then
					local half, frame = bed.Size / 2, bed.CFrame
					for _, x in ipairs(SIGNS) do
						for _, y in ipairs(SIGNS) do
							for _, z in ipairs(SIGNS) do
								-- a bed is two blocks long: the tagged part is one block, the other lies one block further along its Z
								local point = camera:WorldToViewportPoint(frame * Vector3.new(half.X * x, half.Y * y, z < 0 and -half.Z or half.Z + 3))
								if point.Z <= 0 then
									behind = true
								end
								left, right = math.min(left, point.X), math.max(right, point.X)
								top, bottom = math.min(top, point.Y), math.max(bottom, point.Y)
							end
						end
					end
				else
					behind = true
				end
				record.holder.Visible = not behind
				if not behind then
					local wide, high = math.max(right - left, 4), math.max(bottom - top, 4)
					local color = record.color or Color3.new(1, 1, 1)
					local function piece(index, x, y, w, h)
						local edge, back = record.edges[index], record.backs[index]
						edge.Visible, back.Visible = wantBox, wantBox
						if wantBox then
							edge.Position, edge.Size, edge.BackgroundColor3 = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), color
							back.Position, back.Size = UDim2.fromOffset(x - 1, y - 1), UDim2.fromOffset(w + 2, h + 2)
						end
					end
					if corners then
						local armX, armY = math.max(wide * 0.25, 3), math.max(high * 0.25, 3)
						piece(1, left, top, armX, thick)
						piece(2, left, top, thick, armY)
						piece(3, right - armX, top, armX, thick)
						piece(4, right - thick, top, thick, armY)
						piece(5, left, bottom - thick, armX, thick)
						piece(6, left, bottom - armY, thick, armY)
						piece(7, right - armX, bottom - thick, armX, thick)
						piece(8, right - thick, bottom - armY, thick, armY)
					else
						piece(1, left, top, wide, thick)
						piece(2, left, bottom - thick, wide, thick)
						piece(3, left, top, thick, high)
						piece(4, right - thick, top, thick, high)
						for index = 5, 8 do
							record.edges[index].Visible, record.backs[index].Visible = false, false
						end
					end
					local showBar = wantBar and record.part ~= nil
					record.healthBack.Visible, record.healthFill.Visible = showBar, showBar
					if showBar then
						local x = left - barWide - 4
						record.healthBack.Position, record.healthBack.Size = UDim2.fromOffset(x - 1, top - 1), UDim2.fromOffset(barWide + 2, high + 2)
						local filled = high * record.part
						record.healthFill.Position, record.healthFill.Size = UDim2.fromOffset(x, bottom - filled), UDim2.fromOffset(barWide, filled)
						record.healthFill.BackgroundColor3 = Color3.fromHSV(record.part * 0.33, 0.8, 0.9)
					end
					record.name.Position = UDim2.fromOffset((left + right) / 2, top - 4)
					record.distance.Position = UDim2.fromOffset((left + right) / 2, bottom + 4)
				end
			end
		end))
	end)

	-- ItemESP: a tag on every dropped item (icon, name, amount, distance), and on request the things that have
	-- no visual of their own: traps and landmines, desert pots, beehives. "Allowed items" narrows the drops.
	feature("BwItemEsp", "ItemESP", function(undo, entry)
		local collection = game:GetService("CollectionService")
		local TRAPS = { glue_trap = "Gloop", grave_trap = "Grave", grave_trap_block = "Grave", invisible_landmine = "Landmine", lucky_block_trap = "Lucky Trap", snap_trap = "Snap Trap", spike_trap = "Spikes", tesla_trap = "Tesla" }
		local shown = {}
		local function clear(object)
			local record = shown[object]
			if record then
				record.billboard:Destroy()
				record.frame:Destroy()
				shown[object] = nil
			end
		end
		undo(function()
			for object in pairs(shown) do
				clear(object)
			end
		end)
		-- placed blocks worth showing are remembered from the tag signals (the map has tens of thousands of blocks)
		local placed = {}
		local function consider(block)
			if block:IsA("BasePart") and (TRAPS[block.Name] or block.Name == "desert_pot") then
				placed[block] = true
			end
		end
		undo(collection:GetInstanceAddedSignal("block"):Connect(consider))
		undo(collection:GetInstanceRemovedSignal("block"):Connect(function(block)
			placed[block] = nil
		end))
		task.spawn(function()
			for index, block in ipairs(collection:GetTagged("block")) do
				consider(block)
				if index % 4000 == 0 then
					task.wait()
				end
			end
		end)
		local function colour(prefix, fallbackHue, fallbackSat)
			return Color3.fromHSV(tonumber(Config[prefix .. "Hue"]) or fallbackHue, tonumber(Config[prefix .. "Sat"]) or fallbackSat, 1)
		end
		local function hex(color)
			return ("rgb(%d,%d,%d)"):format(color.R * 255, color.G * 255, color.B * 255)
		end
		local function build(part)
			local billboard, label = tag(undo, part, Vector3.new(0, 1.6, 0), 12)
			label.AutomaticSize, label.Size, label.BackgroundColor3 = Enum.AutomaticSize.XY, UDim2.fromOffset(0, 0), Color3.new(0, 0, 0)
			label.AnchorPoint, label.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			local icon = Instance.new("ImageLabel")
			icon.BackgroundTransparency, icon.AnchorPoint, icon.Position, icon.Size = 1, Vector2.new(1, 0.5), UDim2.new(0, -3, 0.5, 0), UDim2.fromOffset(18, 18)
			icon.Parent = label
			-- the box: a second billboard the size of the item, with a stroke (Full / Rounded) or four corner pieces
			local frame = Instance.new("BillboardGui")
			frame.AlwaysOnTop, frame.Adornee, frame.Size = true, part, UDim2.fromScale(math.max(part.Size.X, 1.6), math.max(part.Size.Y, 1.6))
			local inner = Instance.new("Frame")
			inner.BackgroundTransparency, inner.Size = 1, UDim2.fromScale(1, 1)
			inner.Parent = frame
			local stroke = Instance.new("UIStroke")
			stroke.Parent = inner
			local round = Instance.new("UICorner")
			round.Parent = inner
			local corners = {}
			for index = 1, 8 do
				local piece = Instance.new("Frame")
				piece.BorderSizePixel = 0
				piece.Parent = frame
				corners[index] = piece
			end
			frame.Parent = guiRoot
			return { billboard = billboard, label = label, icon = icon, frame = frame, inner = inner, stroke = stroke, round = round, corners = corners }
		end
		local function style(record, image)
			local scale = tonumber(Config.BwItemEspScale) or 1
			record.label.TextSize = 12 * scale
			record.label.TextColor3 = colour("BwItemEspText", 0, 0)
			record.label.BackgroundTransparency = Config.BwItemEspBackground and (tonumber(Config.BwItemEspBackAlpha) or 0.6) or 1
			record.label.TextStrokeTransparency = Config.BwItemEspShadow ~= false and 0.3 or 1
			record.icon.Visible = Config.BwItemEspIcons == true and image ~= nil
			if record.icon.Visible then
				record.icon.Image = image
				record.icon.Size = UDim2.fromOffset(18 * scale * (tonumber(Config.BwItemESPIconScale) or 1), 18 * scale * (tonumber(Config.BwItemESPIconScale) or 1))
			end
			local boxes, boxStyle = Config.BwItemEspBoxes == true, Config.BwItemEspBoxStyle or "Corners"
			local boxColor = colour("BwItemEspBox", 0, 0)
			local thick = math.clamp(tonumber(Config.BwItemEspBoxThickness) or 1, 1, 4)
			record.frame.Enabled = boxes
			record.stroke.Enabled = boxStyle ~= "Corners"
			record.stroke.Color, record.stroke.Thickness = boxColor, thick
			record.round.CornerRadius = UDim.new(boxStyle == "Rounded" and 0.2 or 0, 0)
			for index, piece in ipairs(record.corners) do
				local right, low, upright = index % 2 == 0, index > 4, index == 3 or index == 4 or index == 7 or index == 8
				piece.Visible = boxStyle == "Corners"
				piece.BackgroundColor3 = boxColor
				piece.Size = upright and UDim2.new(0, thick, 0.25, 0) or UDim2.new(0.25, 0, 0, thick)
				piece.AnchorPoint = Vector2.new(right and 1 or 0, low and 1 or 0)
				piece.Position = UDim2.fromScale(right and 1 or 0, low and 1 or 0)
			end
		end
		task.spawn(function()
			while entry.on and B.alive do
				local _, root = body()
				local folder = workspace:FindFirstChild("ItemDrops")
				local live, metas = {}, Game.items() or {}
				local allowed = tostring(Config.BwItemEspAllowed or "")
				local distanceColor = hex(colour("BwItemEspDistance", 0, 0))
				local function entryFor(object, part, name, amount, image)
					live[object] = true
					local record = shown[object]
					if not record then
						record = build(part)
						shown[object] = record
					end
					local parts = {}
					local base = 12 * (tonumber(Config.BwItemEspScale) or 1)
					local function sizeOf(key)
						return math.max(math.floor(base * (tonumber(Config[key]) or 1)), 5)
					end
					if Config.BwItemEspName then
						table.insert(parts, ('<font size="%d">%s</font>'):format(sizeOf("BwItemESPNameScale"), name))
					end
					if Config.BwItemEspAmount and amount and amount > 1 then
						local tint = Color3.fromHSV(tonumber(Config.BwItemESPAmountColorHue) or 0, tonumber(Config.BwItemESPAmountColorSat) or 0, tonumber(Config.BwItemESPAmountColorVal) or 1)
						table.insert(parts, ('<font size="%d" color="%s">x%d</font>'):format(sizeOf("BwItemESPAmountScale"), hex(tint), amount))
					end
					if Config.BwItemEspDistance and root then
						table.insert(parts, ('<font size="%d" color="%s">%dm</font>'):format(sizeOf("BwItemESPDistanceScale"), distanceColor, (part.Position - root.Position).Magnitude))
					end
					record.label.Text = table.concat(parts, " ")
					style(record, image)
				end
				for _, drop in ipairs(folder and folder:GetChildren() or {}) do
					local part = drop:IsA("BasePart") and drop or drop:FindFirstChildWhichIsA("BasePart", true)
					if part and (allowed == "" or listed(allowed, drop.Name)) then
						local meta = metas[drop.Name]
						entryFor(drop, part, meta and meta.displayName or drop.Name, drop:GetAttribute("Amount") or part:GetAttribute("Amount"), meta and meta.image)
					end
				end
				if Config.BwItemEspTraps or Config.BwItemEspPots then
					local trapList = tostring(Config.BwItemEspTrapList or "Gloop,Grave,Landmine,Lucky Trap,Snap Trap,Spikes,Tesla")
					for block in pairs(placed) do
						if not block.Parent then
							placed[block] = nil
						elseif block.Name == "desert_pot" then
							if Config.BwItemEspPots then
								entryFor(block, block, "Pot", nil, metas.desert_pot and metas.desert_pot.image)
							end
						elseif Config.BwItemEspTraps then
							local name = TRAPS[block.Name]
							local wanted = false
							for word in trapList:gmatch("[^,]+") do
								if word:gsub("^%s+", ""):gsub("%s+$", "") == name then
									wanted = true
									break
								end
							end
							local owner = players:GetPlayerByUserId(block:GetAttribute("PlacedByUserId") or 0)
							local ours = owner ~= nil and team(owner) == team(me)
							if wanted and (not ours or Config.BwItemEspOwnTraps ~= false) then
								entryFor(block, block, name .. (ours and " (yours)" or ""), nil, metas[block.Name] and metas[block.Name].image)
							end
						end
					end
				end
				if Config.BwItemEspHives then
					for _, hive in ipairs(collection:GetTagged("beehive")) do
						if hive:IsA("BasePart") then
							local owner = players:GetPlayerByUserId(hive:GetAttribute("PlacedByUserId") or 0)
							local bees = hive:GetAttribute("BeeCount") or hive:GetAttribute("Bees")
							entryFor(hive, hive, (owner and (owner.DisplayName .. "'s hive") or "Beehive") .. (bees and (" (" .. tostring(bees) .. " bees)") or ""), nil, metas.beehive and metas.beehive.image)
						end
					end
				end
				BW.state.itemEsp = 0
				for object in pairs(shown) do
					if not live[object] then
						clear(object)
					else
						BW.state.itemEsp += 1
					end
				end
				task.wait(0.3)
			end
		end)
	end)

	-- StorageESP: lists what is inside every chest above it ("Item" narrows it to the listed item types).
	feature("BwStorageEsp", "StorageESP", function(undo, entry)
		local shown = {}
		local function clear(chest)
			if shown[chest] then
				shown[chest].billboard:Destroy()
				shown[chest] = nil
			end
		end
		undo(function()
			for chest in pairs(shown) do
				clear(chest)
			end
		end)
		task.spawn(function()
			while entry.on and B.alive do
				local metas, live = Game.items() or {}, {}
				local wanted = tostring(Config.BwStorageEspItems or "")
				for _, chest in ipairs(game:GetService("CollectionService"):GetTagged("chest")) do
					local part = chestPart(chest)
					local folderValue = chest:FindFirstChild("ChestFolderValue")
					local folder = folderValue and folderValue.Value
					local lines = {}
					for _, item in ipairs(folder and folder:GetChildren() or {}) do
						if item:IsA("Accessory") and (wanted == "" or listed(wanted, item.Name)) then
							local meta = metas[item.Name]
							table.insert(lines, (meta and meta.displayName or item.Name) .. (Config.BwStorageESPShowAmount ~= false and (" x" .. tostring(item:GetAttribute("Amount") or 1)) or ""))
						end
					end
					if part and #lines > 0 then
						live[chest] = true
						local record = shown[chest]
						if not record then
							local billboard, label = tag(undo, part, Vector3.new(0, 3, 0), 12)
							label.BackgroundColor3 = Color3.fromRGB(22, 33, 42)
							record = { billboard = billboard, label = label }
							shown[chest] = record
						end
						record.label.BackgroundTransparency = Config.BwStorageEspBackground and 0.5 or 1
						record.label.BackgroundColor3 = Color3.fromHSV(tonumber(Config.BwStorageEspHue) or 0.57, tonumber(Config.BwStorageEspSat) or 0.48, tonumber(Config.BwStorageEspValue) or 0.16)
						record.billboard.Size = UDim2.fromOffset(180, 16 * #lines + 6)
						record.label.Text = table.concat(lines, "\n")
					end
				end
				BW.state.storageEsp = 0
				for chest in pairs(shown) do
					if not live[chest] then
						clear(chest)
					else
						BW.state.storageEsp += 1
					end
				end
				task.wait(0.5)
			end
		end)
	end)

	-- ── Render: BedPlates, CropESP, HeadBlockESP, FPSBooster ──
	-- BedPlates: above every bed, what it is covered with (block type x count, counted on the cells of the
	-- first three cover layers around the bed).
	feature("BwBedPlates", "BedPlates", function(undo, entry)
		local shown = {}
		local function clear(bed)
			if shown[bed] then
				shown[bed].billboard:Destroy()
				shown[bed] = nil
			end
		end
		undo(function()
			for bed in pairs(shown) do
				clear(bed)
			end
		end)
		task.spawn(function()
			while entry.on and B.alive do
				local mine = "Team" .. tostring(me:GetAttribute("Team") or -1) .. "NoBreak"
				local metas, live = Game.items() or {}, {}
				for _, bed in ipairs(game:GetService("CollectionService"):GetTagged("bed")) do
					if bed:IsA("BasePart") and not (Config.BwBedPlatesHideOwn and bed:GetAttribute(mine)) then
						local counts, seen, layers = {}, {}, 0
						for layer = 1, 3 do
							local filled, total = 0, 0
							for _, offset in ipairs(pyramid(layer)) do
								local key = tostring(offset)
								if not seen[key] then
									seen[key] = true
									total += 1
									local block = blockAt(bed.CFrame:PointToWorldSpace(offset))
									if block and block ~= bed and block:GetAttribute("PlacedByUserId") ~= 0 then
										filled += 1
										counts[block.Name] = (counts[block.Name] or 0) + 1
									end
								end
							end
							if total > 0 and filled >= total * 0.25 then
								layers = layer
							end
						end
						local lines = {}
						for name, count in pairs(counts) do
							table.insert(lines, { name = name, count = count })
						end
						table.sort(lines, function(a, b)
							return a.count > b.count
						end)
						if #lines > 0 then
							live[bed] = true
							local record = shown[bed]
							if not record then
								local billboard, label = tag(undo, bed, Vector3.new(0, 6, 0), 13)
								record = { billboard = billboard, label = label }
								shown[bed] = record
							end
							record.label.BackgroundColor3 = Color3.fromHSV(tonumber(Config.BwBedPlatesBackgroundColorHue) or 0.44, tonumber(Config.BwBedPlatesBackgroundColorSat) or 1, tonumber(Config.BwBedPlatesBackgroundColorVal) or 0)
							if Config.BwBedPlatesBackground ~= false then
								record.label.BackgroundTransparency = 1 - (tonumber(Config.BwBedPlatesBackgroundColorAlpha) or 0.5)
							end
							local text = {}
							for _, line in ipairs(lines) do
								local meta = metas[line.name]
								local counter = Color3.fromHSV(tonumber(Config.BwBedPlatesCountHue) or 0.12, tonumber(Config.BwBedPlatesCountSat) or 0, tonumber(Config.BwBedPlatesCountVal) or 1)
								table.insert(text, ('%s <font color="rgb(%d,%d,%d)">x%s</font>'):format(meta and meta.displayName or line.name, counter.R * 255, counter.G * 255, counter.B * 255, tostring(line.count)))
							end
							if Config.BwBedPlatesLayers then
								table.insert(text, 1, layers .. (layers == 1 and " layer" or " layers"))
							end
							record.label.BackgroundTransparency = Config.BwBedPlatesBackground and (1 - (tonumber(Config.BwBedPlatesBackgroundColorAlpha) or 0.5)) or 1
							record.label.TextSize = 13 * (tonumber(Config.BwBedPlatesScale) or 1)
							record.billboard.Size = UDim2.fromOffset(200, (16 * #text + 6) * (tonumber(Config.BwBedPlatesScale) or 1))
							record.label.Text = table.concat(text, "\n")
						end
					end
				end
				BW.state.bedPlates = 0
				for bed in pairs(shown) do
					if not live[bed] or not bed.Parent then
						clear(bed)
					else
						BW.state.bedPlates += 1
						BW.state.bedPlatesText = shown[bed].label.Text
					end
				end
				task.wait(0.5)
			end
		end)
	end)

	-- CropESP: a name tag on every crop that is ready to harvest (tag "HarvestableCrop").
	feature("BwCropEsp", "CropESP", function(undo, entry)
		local collection = game:GetService("CollectionService")
		local shown = {}
		local function added(crop)
			local part = chestPart(crop)
			if shown[crop] or not part then
				return
			end
			local billboard, label = tag(undo, part, Vector3.new(0, 1.5, 0), 14 * (tonumber(Config.BwCropEspScale) or 1))
			local meta = Game.items() and Game.items()[crop.Name]
			label.Text = meta and meta.displayName or "Crop"
			label.TextColor3 = Color3.fromHSV(tonumber(Config.BwCropESPTextColorHue) or 0.44, tonumber(Config.BwCropESPTextColorSat) or 1, tonumber(Config.BwCropESPTextColorVal) or 1)
			label.BackgroundColor3 = Color3.fromRGB(22, 33, 42)
			label.BackgroundTransparency = tonumber(Config.BwCropEspAlpha) or 0.5
			shown[crop] = billboard
			BW.state.cropEsp = (BW.state.cropEsp or 0) + 1
		end
		local function removed(crop)
			if shown[crop] then
				shown[crop]:Destroy()
				shown[crop] = nil
				BW.state.cropEsp = math.max((BW.state.cropEsp or 1) - 1, 0)
			end
		end
		BW.state.cropEsp = 0
		for _, crop in ipairs(collection:GetTagged("HarvestableCrop")) do
			added(crop)
		end
		undo(collection:GetInstanceAddedSignal("HarvestableCrop"):Connect(added))
		undo(collection:GetInstanceRemovedSignal("HarvestableCrop"):Connect(removed))
		undo(function()
			for crop in pairs(shown) do
				removed(crop)
			end
		end)
	end)

	-- HeadBlockESP: marks the floor cells around you that have a solid block low overhead (within Height
	-- blocks), i.e. where your head would hit when you bridge upward; optionally the ceiling blocks too.
	feature("BwHeadBlock", "HeadBlockESP", function(undo, entry)
		local folder = Instance.new("Folder")
		folder.Name = "BwHeadBlock"
		folder.Parent = workspace.CurrentCamera
		undo(folder)
		local pool = {}
		local function marker(index)
			local part = pool[index]
			if not part then
				part = Instance.new("Part")
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
				part.Material = Enum.Material.Neon
				local shell = Instance.new("BoxHandleAdornment")
				shell.Name, shell.Adornee, shell.ZIndex = "Shell", part, 3
				shell.Parent = part
				part.Parent = folder
				pool[index] = part
			end
			-- Through walls: the shell is drawn over everything and the part itself is hidden
			local walls = Config.BwHeadBlockWalls ~= false
			local color = Color3.fromHSV(tonumber(Config.BwHeadBlockHue) or 0.99, tonumber(Config.BwHeadBlockSat) or 0.69, 0.9)
			part.Color, part.Transparency = color, walls and 1 or 0.55
			part.Shell.AlwaysOnTop, part.Shell.Visible, part.Shell.Color3, part.Shell.Transparency = true, walls, color, 0.6
			local edge = part:FindFirstChild("Edge")
			if not edge then
				edge = Instance.new("SelectionBox")
				edge.Name, edge.Adornee, edge.LineThickness = "Edge", part, 0.03
				edge.Parent = part
			end
			edge.Color3 = Color3.fromHSV(tonumber(Config.BwHeadBlockESPOutlineColorHue) or 0, tonumber(Config.BwHeadBlockESPOutlineColorSat) or 0.9, tonumber(Config.BwHeadBlockESPOutlineColorVal) or 1)
			edge.Transparency = 1 - (tonumber(Config.BwHeadBlockESPOutlineColorAlpha) or 1)
			return part
		end
		task.spawn(function()
			while entry.on and B.alive do
				local character, root = body()
				local engine = Game.blockEngine()
				local used = 0
				if root and engine then
					local humanoid = character:FindFirstChildOfClass("Humanoid")
					local feet = root.Position.Y - (humanoid and humanoid.HipHeight or 2) - root.Size.Y / 2
					local cell = engine:getBlockPosition(Vector3.new(root.Position.X, feet - 1.5, root.Position.Z))
					local range = math.floor(tonumber(Config.BwHeadBlockRange) or 5)
					local height = math.floor(tonumber(Config.BwHeadBlockHeight) or 4) + 1
					local margin = Config.BwHeadBlockMargin and math.max(root.Size.X, root.Size.Z) / 2 or 0
					local store = engine:getStore()
					for x = -range, range do
						for z = -range, range do
							local ceiling
							for y = 2, height do
								local block = store:getBlockAt(Vector3.new(cell.X + x, cell.Y + y, cell.Z + z))
								if block and block:IsA("BasePart") and block.CanCollide then
									ceiling = cell.Y + y
									break
								end
							end
							if ceiling then
								used += 1
								local floor = marker(used)
								floor.Size = Vector3.new(3 + margin * 2, 0.14, 3 + margin * 2)
								floor.Shell.Size = floor.Size
								floor.CFrame = CFrame.new((cell.X + x) * 3, feet + 0.07, (cell.Z + z) * 3)
								if Config.BwHeadBlockCeiling then
									used += 1
									local top = marker(used)
									top.Size = Vector3.new(3.1, 3.1, 3.1)
									top.Shell.Size = top.Size
									top.CFrame = CFrame.new((cell.X + x) * 3, ceiling * 3, (cell.Z + z) * 3)
								end
							end
						end
					end
				end
				for index = used + 1, #pool do
					pool[index].CFrame = CFrame.new(0, -5000, 0)
				end
				BW.state.headBlocks = used
				task.wait(0.5)
			end
		end)
	end)

	-- FPSBooster: switches off the expensive parts of the picture; everything is put back when it is off.
	feature("BwFpsBooster", "FPSBooster", function(undo, entry)
		local lighting = game:GetService("Lighting")
		local saved = {}
		local function set(object, property, value)
			local ok, before = pcall(function()
				return object[property]
			end)
			if not ok or before == value then
				return
			end
			if pcall(function()
				object[property] = value
			end) then
				table.insert(saved, { object, property, before })
				BW.state.fpsChanges = (BW.state.fpsChanges or 0) + 1
			end
		end
		undo(function()
			for index = #saved, 1, -1 do
				local record = saved[index]
				pcall(function()
					record[1][record[2]] = record[3]
				end)
			end
			BW.state.fpsChanges = 0
		end)
		BW.state.fpsChanges = 0
		if Config.BwFPSBoosterNoTextures then
			-- map and placed blocks: smooth plastic, face textures hidden, colours kept
			local function strip(block)
				if block:IsA("BasePart") then
					set(block, "Material", Enum.Material.SmoothPlastic)
				end
				for _, child in ipairs(block:GetDescendants()) do
					if child:IsA("Texture") or child:IsA("Decal") then
						set(child, "Transparency", 1)
					elseif child:IsA("BasePart") then
						set(child, "Material", Enum.Material.SmoothPlastic)
					end
				end
			end
			local tags = game:GetService("CollectionService")
			undo(tags:GetInstanceAddedSignal("block"):Connect(function(block)
				task.defer(strip, block)
			end))
			task.spawn(function()
				for index, block in ipairs(tags:GetTagged("block")) do
					if not entry.on then
						return
					end
					strip(block)
					if index % 300 == 0 then
						task.wait()
					end
				end
			end)
		end
		if Config.BwFpsQuality then
			set(settings().Rendering, "QualityLevel", Enum.QualityLevel.Level01)
		end
		if Config.BwFpsShadows then
			set(lighting, "GlobalShadows", false)
		end
		if Config.BwFpsReflections then
			set(lighting, "EnvironmentSpecularScale", 0)
			set(lighting, "EnvironmentDiffuseScale", 0)
		end
		if Config.BwFpsWater then
			local terrain = workspace.Terrain
			set(terrain, "WaterWaveSize", 0)
			set(terrain, "WaterWaveSpeed", 0)
			set(terrain, "WaterReflectance", 0)
			set(terrain, "WaterTransparency", 1)
		end
		if Config.BwFpsGrass and type(sethiddenproperty) == "function" then
			local ok, before = pcall(gethiddenproperty, workspace.Terrain, "Decoration")
			if pcall(sethiddenproperty, workspace.Terrain, "Decoration", false) then
				undo(function()
					pcall(sethiddenproperty, workspace.Terrain, "Decoration", not ok or before ~= false)
				end)
			end
		end
		if Config.BwFpsClouds then
			local clouds = workspace:FindFirstChild("Clouds")
			if clouds then
				local parent = clouds.Parent
				clouds.Parent = nil
				BW.state.fpsClouds = true
				undo(function()
					clouds.Parent = parent
					BW.state.fpsClouds = false
				end)
			end
		end
		if Config.BwFpsCompat and type(sethiddenproperty) == "function" then
			-- the cheapest renderer Roblox has
			local ok, before = pcall(gethiddenproperty, lighting, "Technology")
			if pcall(sethiddenproperty, lighting, "Technology", Enum.Technology.Compatibility) then
				BW.state.fpsCompat = true
				undo(function()
					if ok and before then
						pcall(sethiddenproperty, lighting, "Technology", before)
					end
					BW.state.fpsCompat = false
				end)
			end
		end
		if Config.BwFpsKillEffects then
			-- every kill effect is swapped for one that does nothing and lets the plain default play
			local controller = Game.controller("KillEffectController")
			local effects = controller and controller.killEffects
			if type(effects) == "table" then
				local quiet = { onKill = function() end, isPlayDefaultKillEffect = function()
					return true
				end }
				local stand = { new = function()
					return quiet
				end }
				local kept = {}
				for name, effect in pairs(effects) do
					if not tostring(name):find("Custom", 1, true) then
						kept[name] = effect
						effects[name] = stand
					end
				end
				BW.state.fpsKillEffects = 0
				for _ in pairs(kept) do
					BW.state.fpsKillEffects += 1
				end
				undo(function()
					for name, effect in pairs(kept) do
						effects[name] = effect
					end
					BW.state.fpsKillEffects = 0
				end)
			end
		end
		if Config.BwFpsVisualizer then
			-- the game's own visual effect helpers are replaced by empty functions
			local ok, utils = pcall(function()
				return gameRequire(me.PlayerScripts.TS.lib.visualizer["visualizer-utils"]).VisualizerUtils
			end)
			setthreadidentity(8)
			if ok and type(utils) == "table" then
				local kept = {}
				BW.state.fpsVisualizer = 0
				for name, value in pairs(utils) do
					if type(value) == "function" then
						kept[name] = value
						utils[name] = function() end
						BW.state.fpsVisualizer += 1
					end
				end
				undo(function()
					for name, value in pairs(kept) do
						utils[name] = value
					end
					BW.state.fpsVisualizer = 0
				end)
			end
		end
		if Config.BwFpsNametags then
			-- no new game nametags, and the ones already up are hidden
			local controller = Game.controller("NametagController")
			if controller and type(controller.addGameNametag) == "function" then
				swap(undo, controller, "addGameNametag", function()
					return function() end
				end)
			end
			local hidden = {}
			local function hide(character)
				for _, object in ipairs(character:GetDescendants()) do
					if object:IsA("BillboardGui") and object.Name:lower():find("nametag", 1, true) and object.Enabled then
						object.Enabled = false
						table.insert(hidden, object)
					end
				end
			end
			for _, player in ipairs(players:GetPlayers()) do
				if player.Character then
					hide(player.Character)
				end
			end
			BW.state.fpsNametags = #hidden
			undo(function()
				for _, object in ipairs(hidden) do
					if object.Parent then
						object.Enabled = true
					end
				end
				BW.state.fpsNametags = 0
			end)
		end
		if Config.BwFpsFreeze then
			-- everyone else stops animating (they slide around instead)
			local hooked = setmetatable({}, { __mode = "k" })
			local frozen = true
			local function hook(character)
				local animator = character and character:FindFirstChildWhichIsA("Animator", true)
				if not animator or hooked[animator] then
					return
				end
				hooked[animator] = true
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					track:AdjustSpeed(0)
				end
				undo(animator.AnimationPlayed:Connect(function(track)
					if frozen then
						track:AdjustSpeed(0)
					end
				end))
				BW.state.fpsFrozen = (BW.state.fpsFrozen or 0) + 1
			end
			BW.state.fpsFrozen = 0
			task.spawn(function()
				while entry.on and frozen do
					for _, player in ipairs(players:GetPlayers()) do
						if player ~= me then
							hook(player.Character)
						end
					end
					if BW.testNpcs then
						for _, model in ipairs(game:GetService("CollectionService"):GetTagged("entity")) do
							if not players:GetPlayerFromCharacter(model) then
								hook(model)
							end
						end
					end
					task.wait(2)
				end
			end)
			undo(function()
				frozen = false
				for animator in pairs(hooked) do
					for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
						track:AdjustSpeed(1)
					end
				end
				BW.state.fpsFrozen = 0
			end)
		end
		local BODY = { Head = true, UpperTorso = true, LowerTorso = true, LeftUpperArm = true, LeftLowerArm = true, LeftHand = true, RightUpperArm = true, RightLowerArm = true, RightHand = true, LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true, RightUpperLeg = true, RightLowerLeg = true, RightFoot = true, HumanoidRootPart = true }
		local function visit(object)
			if Config.BwFpsCosmetics and object:IsA("BasePart") and not BODY[object.Name] then
				-- skins: anything on another player's character that is not the body, an item or armour
				local character = object:FindFirstAncestorWhichIsA("Model")
				while character and character.Parent ~= workspace do
					character = character.Parent and character.Parent:IsA("Model") and character.Parent or nil
				end
				local owner = character and players:GetPlayerFromCharacter(character)
				if owner and owner ~= me then
					local accessory = object:FindFirstAncestorWhichIsA("Accessory")
					local items = Game.items()
					if not (accessory and items and items[accessory.Name]) and not (accessory and not Config.BwFpsAccessories and accessory.Parent == character and accessory:FindFirstChild("Handle") == object and accessory.AccessoryType ~= Enum.AccessoryType.Unknown) then
						set(object, "LocalTransparencyModifier", 1)
						BW.state.fpsCosmetics = (BW.state.fpsCosmetics or 0) + 1
					end
				end
			end
			if Config.BwFpsPost and (object:IsA("PostEffect") or object:IsA("Atmosphere")) and object:IsDescendantOf(lighting) then
				if object:IsA("Atmosphere") then
					set(object, "Density", 0)
				else
					set(object, "Enabled", false)
				end
			elseif Config.BwFpsLights and object:IsA("Light") then
				set(object, "Enabled", false)
			elseif Config.BwFpsParticles and (object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") or object:IsA("Fire") or object:IsA("Smoke") or object:IsA("Sparkles")) then
				set(object, "Enabled", false)
			elseif Config.BwFpsExplosions and object:IsA("Explosion") then
				set(object, "Visible", false)
			elseif Config.BwFpsAccessories and object:IsA("Accessory") then
				local owner = players:GetPlayerFromCharacter(object.Parent)
				local handle = owner and owner ~= me and not (Game.items() and Game.items()[object.Name]) and object:FindFirstChild("Handle")
				if handle then
					set(handle, "LocalTransparencyModifier", 1)
				end
			end
		end
		for _, object in ipairs(lighting:GetDescendants()) do
			visit(object)
		end
		task.spawn(function()
			for index, object in ipairs(workspace:GetDescendants()) do
				if not entry.on then
					return
				end
				visit(object)
				if index % 3000 == 0 then
					task.wait()
				end
			end
			BW.state.fpsSwept = true
		end)
		undo(workspace.DescendantAdded:Connect(function(object)
			if entry.on then
				visit(object)
			end
		end))
	end)

	-- ── Legit: on-screen readouts (Clock, Compass, Coords, FPS, Ping, Memory, Speedmeter, Keystrokes) ──
	-- One small column of text lines at the top left; each readout adds its own line while it is on.
	local Hud = { lines = 0 }
	local function hudLine(undo, order, update, prefix)
		if not Hud.gui or not Hud.gui.Parent then
			local gui = Instance.new("ScreenGui")
			gui.Name = "BwHud"
			gui.ResetOnSpawn = false
			gui.IgnoreGuiInset = false
			local frame = Instance.new("Frame")
			frame.Position = UDim2.fromOffset(12, 150)
			frame.Size = UDim2.fromOffset(260, 0)
			frame.AutomaticSize = Enum.AutomaticSize.Y
			frame.BackgroundTransparency = 1
			frame.Parent = gui
			local layout = Instance.new("UIListLayout")
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Padding = UDim.new(0, 2)
			layout.Parent = frame
			gui.Parent = guiRoot
			Hud.gui, Hud.frame = gui, frame
		end
		local label = Instance.new("TextLabel")
		label.LayoutOrder = order
		label.Size = UDim2.fromOffset(0, 18)
		label.AutomaticSize = Enum.AutomaticSize.XY
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
		pad.Parent = label
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.4
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 14
		label.Text = ""
		label.Parent = Hud.frame
		Hud.lines += 1
		local alive = true
		task.spawn(function()
			while alive and B.alive do
				local ok, text = pcall(update)
				if ok and text then
					label.Text = text
					BW.state["hud" .. order] = text
				end
				if prefix then
					-- each readout's own "Render background", "Background Color" and font
					label.BackgroundTransparency = Config[prefix .. "Back"] ~= false and 0.4 or 1
					label.BackgroundColor3 = Color3.fromHSV(tonumber(Config[prefix .. "BackHue"]) or 0.57, tonumber(Config[prefix .. "BackSat"]) or 0.48, tonumber(Config[prefix .. "BackValue"]) or 0.16)
					pcall(function()
						label.Font = (function(name, fallback)
						local ok, found = pcall(function()
							return Enum.Font[name]
						end)
						return ok and found or Enum.Font[fallback]
					end)(Config[prefix .. "Font"], "GothamMedium")
					end)
				end
				task.wait(0.25)
			end
		end)
		undo(function()
			alive = false
			label:Destroy()
			Hud.lines -= 1
			if Hud.lines <= 0 and Hud.gui then
				Hud.gui:Destroy()
				Hud.gui = nil
			end
		end)
		return label
	end
	feature("BwClock", "Clock", function(undo, entry)
		local label = hudLine(undo, 1, function()
			if Config.BwClockType == "Analog" then
				return Config.BwClockDate and os.date("%a %d %b") or " "
			end
			return os.date(Config.BwClockDate and "%H:%M:%S  %a %d %b" or "%H:%M:%S")
		end, "BwClock")
		-- Analog: a small clock face with three hands under the line
		local face = Instance.new("Frame")
		face.Name, face.Size, face.Position, face.BorderSizePixel = "Face", UDim2.fromOffset(64, 64), UDim2.new(0, 0, 1, 2), 0
		face.BackgroundColor3, face.Visible = Color3.fromRGB(22, 33, 42), false
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = face
		local ring = Instance.new("UIStroke")
		ring.Color, ring.Thickness = Color3.new(1, 1, 1), 1.5
		ring.Parent = face
		local hands = {}
		for index, spec in ipairs({ { 16, 3 }, { 24, 2 }, { 28, 1 } }) do
			local arm = Instance.new("Frame")
			arm.AnchorPoint, arm.Position, arm.Size, arm.BorderSizePixel, arm.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(spec[2], spec[1] * 2), 0, 1
			local half = Instance.new("Frame")
			half.Size, half.BorderSizePixel = UDim2.fromScale(1, 0.5), 0
			half.BackgroundColor3 = index == 3 and Color3.fromRGB(229, 72, 77) or Color3.new(1, 1, 1)
			half.Parent = arm
			arm.Parent = face
			hands[index] = arm
		end
		face.Parent = label
		undo(runService.RenderStepped:Connect(function()
			local analog = Config.BwClockType == "Analog"
			face.Visible = analog
			label.Size = UDim2.fromOffset(0, analog and 86 or 18)
			label.TextYAlignment = analog and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
			face.Position = UDim2.fromOffset(4, 20)
			if analog then
				local now = os.date("*t")
				hands[1].Rotation = (now.hour % 12 + now.min / 60) * 30
				hands[2].Rotation = (now.min + now.sec / 60) * 6
				hands[3].Rotation = now.sec * 6
				BW.state.clockHands = ("%d/%d/%d"):format(hands[1].Rotation, hands[2].Rotation, hands[3].Rotation)
			end
		end))
	end)
	feature("BwCompass", "Compass", function(undo)
		local names = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
		hudLine(undo, 2, function()
			local look = workspace.CurrentCamera.CFrame.LookVector
			local degrees = (math.deg(math.atan2(look.X, -look.Z)) + 360) % 360
			return ("Compass  %s  %d°"):format(names[math.floor((degrees + 22.5) / 45) % 8 + 1], degrees)
		end, "BwCompass")
	end)
	feature("BwCoords", "Coords", function(undo)
		hudLine(undo, 3, function()
			local _, root = body()
			local position = root and root.Position or workspace.CurrentCamera.CFrame.Position
			if Config.BwCoordsType == "Vertical" then
				return ("X %d\nY %d\nZ %d"):format(position.X, position.Y, position.Z)
			end
			return ("XYZ  %d, %d, %d"):format(position.X, position.Y, position.Z)
		end, "BwCoords")
	end)
	feature("BwFps", "FPS", function(undo)
		local frames, last, shown = 0, os.clock(), 0
		undo(runService.RenderStepped:Connect(function()
			frames += 1
			local now = os.clock()
			if now - last >= 0.5 then
				shown = math.floor(frames / (now - last) + 0.5)
				frames, last = 0, now
			end
		end))
		hudLine(undo, 4, function()
			return shown .. " FPS"
		end, "BwFps")
	end)
	feature("BwPing", "Ping", function(undo)
		hudLine(undo, 5, function()
			return ("%d ms"):format(me:GetNetworkPing() * 1000)
		end)
	end)
	feature("BwMemory", "Memory", function(undo)
		hudLine(undo, 6, function()
			return ("%d MB"):format(game:GetService("Stats"):GetTotalMemoryUsageMb())
		end)
	end)
	feature("BwSpeedmeter", "Speedmeter", function(undo)
		local samples = {}
		hudLine(undo, 7, function()
			local _, root = body()
			local velocity = root and root.AssemblyLinearVelocity or Vector3.zero
			table.insert(samples, Vector3.new(velocity.X, 0, velocity.Z).Magnitude)
			if #samples > 8 then
				table.remove(samples, 1)
			end
			local total = 0
			for _, value in ipairs(samples) do
				total += value
			end
			return ("%.1f studs/s"):format(total / #samples)
		end)
	end)
	-- Keystrokes: a small pad on the screen, like the reference: W over A S D, the space bar, the two mouse
	-- buttons (as keys, or as the owner's mouse picture) and the clicks per second of each. A key lights up while
	-- it is held. "Arrow" shows the owner's arrow pictures on W A S D; "Show CPS Only" leaves just the counter.
	-- The pad can be dragged while the menu is open; its place is kept.
	feature("BwKeystrokes", "Keystrokes", function(undo)
		local userInput = game:GetService("UserInputService")
		local tweens = game:GetService("TweenService")
		local LIT, DARK, INK = Color3.fromRGB(255, 255, 255), Color3.fromRGB(20, 20, 20), Color3.fromRGB(20, 20, 20)
		local QUICK = TweenInfo.new(0.05, Enum.EasingStyle.Linear)
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "BwKeystrokes", false, true, 6
		gui.Parent = guiRoot
		undo(gui)
		local pad = Instance.new("Frame")
		pad.BackgroundTransparency = 1
		pad.Position = UDim2.fromOffset(tonumber(Config.BwKeystrokesX) or 24, tonumber(Config.BwKeystrokesY) or 320)
		pad.Active = true
		pad.Parent = gui
		local function make(class, props, parent)
			local object = Instance.new(class)
			for key, value in pairs(props) do
				object[key] = value
			end
			object.Parent = parent
			return object
		end
		local ARROWS = { W = "key_up", A = "key_left", S = "key_down", D = "key_right" }
		local keys = {}
		for _, name in ipairs({ "W", "A", "S", "D", "Space", "LMB", "RMB" }) do
			local box = make("Frame", { Name = name, BackgroundColor3 = DARK, BackgroundTransparency = 0.294, BorderSizePixel = 0 }, pad)
			make("UICorner", { CornerRadius = UDim.new(0, 5) }, box)
			local text = make("TextLabel", { Name = "Label", BackgroundTransparency = 1, Size = UDim2.fromOffset(200, 20), Font = Enum.Font.GothamMedium, Text = name == "Space" and "" or name, TextColor3 = LIT, TextSize = 14 }, box)
			local bar = make("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(60, 3), BackgroundColor3 = LIT, BorderSizePixel = 0, Visible = name == "Space" }, box)
			local key = { box = box, text = text, bar = bar, down = false }
			if ARROWS[name] then
				key.icon = make("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(8.8, 8.8), Image = UI.logo("ui_" .. ARROWS[name]) or "", ImageColor3 = LIT, Visible = false }, box)
			end
			keys[name] = key
		end
		-- the mouse picture: two halves and the wheel
		local mouse = make("Frame", { Name = "MouseIcons", BackgroundTransparency = 1, Size = UDim2.fromOffset(96, 48), Visible = false }, pad)
		for _, name in ipairs({ "LMB", "RMB" }) do
			keys[name].mouse = make("ImageLabel", { Name = name, BackgroundTransparency = 1, Image = UI.logo(name == "RMB" and "ui_key_rmb" or "ui_key_lmb") or "", ImageColor3 = DARK, ImageTransparency = 0.294, Position = UDim2.fromOffset(name == "RMB" and 40 or 0, 0), Size = UDim2.fromOffset(50.2, 48) }, mouse)
		end
		make("ImageLabel", { Name = "MMB", BackgroundTransparency = 1, Image = UI.logo("ui_key_mmb") or "", ImageColor3 = Color3.fromRGB(225, 225, 225), Position = UDim2.fromOffset(43, 14), Size = UDim2.fromOffset(3.9, 13.8), ZIndex = 2 }, mouse)
		-- the counter
		local cps = make("Frame", { Name = "CPS", BackgroundTransparency = 1, Size = UDim2.fromOffset(110, 20) }, pad)
		local cpsBack = make("Frame", { Name = "Background", BackgroundColor3 = DARK, BackgroundTransparency = 0.294, BorderSizePixel = 0, ZIndex = 0 }, cps)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, cpsBack)
		local divider = make("Frame", { Name = "Divider", BackgroundColor3 = Color3.fromRGB(209, 209, 209), BorderSizePixel = 0, Size = UDim2.fromOffset(2, 18) }, cps)
		local function word(name, text)
			return make("TextLabel", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 22), Font = Enum.Font.GothamMedium, Text = text, TextColor3 = Color3.fromRGB(209, 209, 209), TextSize = 13.5 }, cps)
		end
		local leftWord, rightWord, cpsWord = word("Left", "0"), word("Right", "0"), word("Label", "CPS")
		local function press(key, down)
			if key.down == down then
				return
			end
			key.down = down
			tweens:Create(key.box, QUICK, down and { BackgroundColor3 = LIT, BackgroundTransparency = 0 } or { BackgroundColor3 = DARK, BackgroundTransparency = 0.294 }):Play()
			tweens:Create(key.bar, QUICK, { BackgroundColor3 = down and INK or LIT }):Play()
			tweens:Create(key.text, QUICK, { TextColor3 = down and INK or LIT }):Play()
			if key.icon then
				tweens:Create(key.icon, QUICK, { ImageColor3 = down and INK or LIT }):Play()
			end
			if key.mouse then
				tweens:Create(key.mouse, QUICK, down and { ImageColor3 = LIT, ImageTransparency = 0 } or { ImageColor3 = DARK, ImageTransparency = 0.294 }):Play()
			end
		end
		--- Whether one of Potent's own menus is on the screen.
		local function ownMenuOpen()
			local base = gethui and gethui() or game:GetService("CoreGui")
			for _, name in ipairs({ "BedWarsV4", "BedWarsUI" }) do
				local screen = base:FindFirstChild(name, true)
				if screen and screen:IsA("ScreenGui") and screen.Enabled then
					if name == "BedWarsV4" then
						return true
					end
					local first = screen:FindFirstChildWhichIsA("GuiObject")
					if first and first.Visible then
						return true
					end
				end
			end
			return false
		end
		local shape
		local function layout()
			local icons = Config.BwKeystrokesMouse == "Icon"
			local arrows = Config.BwKeystrokesStyle == "Arrow"
			local space = Config.BwKeystrokesSpace ~= false
			local only = Config.BwKeystrokesCpsOnly == true
			local now = table.concat({ tostring(icons), tostring(arrows), tostring(space), tostring(only) }, "|")
			if now == shape then
				return
			end
			shape = now
			for name, key in pairs(keys) do
				key.box.Visible = not only and (name ~= "Space" or space) and not (icons and (name == "LMB" or name == "RMB"))
				key.text.Visible = not arrows or name == "LMB" or name == "RMB" or name == "Space"
				if key.icon then
					key.icon.Visible = arrows
				end
			end
			mouse.Visible = icons and not only
			divider.Visible, cpsWord.Visible, rightWord.Visible = not only, only, not only
			local words
			if only then
				pad.Size = UDim2.fromOffset(150, 40)
				cps.Position, cps.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(110, 20)
				cpsBack.Position, cpsBack.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(70, 24)
				words = { { leftWord, 22, 14, Enum.TextXAlignment.Right }, { cpsWord, 25, 14, Enum.TextXAlignment.Left } }
			else
				local top = icons and 8 or 4
				local side = icons and 122 or 0
				local low = (icons and top - 12 or top + 80) + (space and 28 or 0)
				local wide = icons and 80 or 110
				pad.Size = UDim2.fromOffset(108 + (icons and 96 or 0), (icons and 80 or 144) + (space and 28 or 0))
				mouse.Position = UDim2.fromOffset(side - 4, low)
				cps.Position, cps.Size = UDim2.fromOffset(side, low + (icons and 44 or 34)), UDim2.fromOffset(wide, 20)
				cpsBack.Position, cpsBack.Size = UDim2.fromOffset(0, 4), UDim2.fromOffset(wide, 24)
				divider.Position = UDim2.fromOffset(wide / 2, 8)
				words = { { leftWord, 10, 16, Enum.TextXAlignment.Left }, { rightWord, wide - 10, 16, Enum.TextXAlignment.Right } }
				for _, spot in ipairs({ { "W", 38, top - 4, 34, 34 }, { "A", 0, top + 38, 34, 34 }, { "S", 38, top + 38, 34, 34 }, { "D", 76, top + 38, 34, 34 }, { "Space", 0, top + 79, 110.5, 22 }, { "LMB", side, low, 52.7, 32 }, { "RMB", side + 56.7, low, 52.7, 32 } }) do
					local key = keys[spot[1]]
					key.box.Position, key.box.Size = UDim2.fromOffset(spot[2], spot[3] - 1), UDim2.fromOffset(spot[4], spot[5] + 1)
					key.text.Position = UDim2.fromOffset(spot[4] / 2 - 100, 5.75)
					if key.icon then
						key.icon.Position = UDim2.fromOffset(spot[4] / 2 - 4.4, 6)
					end
				end
			end
			for _, item in ipairs(words) do
				item[1].AnchorPoint = Vector2.new(item[4] == Enum.TextXAlignment.Right and 1 or 0, 0.5)
				item[1].Position, item[1].TextXAlignment = UDim2.fromOffset(item[2], item[3]), item[4]
			end
		end
		layout()
		local NAMES = { [Enum.KeyCode.W] = "W", [Enum.KeyCode.A] = "A", [Enum.KeyCode.S] = "S", [Enum.KeyCode.D] = "D", [Enum.KeyCode.Space] = "Space" }
		local clicks = { LMB = {}, RMB = {} }
		local dragFrom, padFrom
		local function input(event, down)
			local name = NAMES[event.KeyCode]
			if event.UserInputType == Enum.UserInputType.MouseButton1 then
				name = "LMB"
			elseif event.UserInputType == Enum.UserInputType.MouseButton2 then
				name = "RMB"
			end
			if name and clicks[name] and down then
				table.insert(clicks[name], os.clock() + 1)
			end
			if name and keys[name] then
				press(keys[name], down)
			end
			if event.UserInputType == Enum.UserInputType.MouseButton1 and not down and dragFrom then
				dragFrom = nil
				Config.BwKeystrokesX, Config.BwKeystrokesY = pad.Position.X.Offset, pad.Position.Y.Offset
			end
		end
		undo(userInput.InputBegan:Connect(function(event)
			input(event, true)
		end))
		undo(userInput.InputEnded:Connect(function(event)
			input(event, false)
		end))
		-- moving it: only while the menu is open, so a click in a fight never grabs it
		undo(pad.InputBegan:Connect(function(event)
			if event.UserInputType == Enum.UserInputType.MouseButton1 and ownMenuOpen() then
				dragFrom, padFrom = userInput:GetMouseLocation(), Vector2.new(pad.Position.X.Offset, pad.Position.Y.Offset)
			end
		end))
		local shownLeft, shownRight = -1, -1
		undo(runService.RenderStepped:Connect(function()
			layout()
			if dragFrom then
				local moved = userInput:GetMouseLocation() - dragFrom
				pad.Position = UDim2.fromOffset(padFrom.X + moved.X, padFrom.Y + moved.Y)
			end
			local now = os.clock()
			for _, list in pairs(clicks) do
				while list[1] and list[1] < now do
					table.remove(list, 1)
				end
			end
			if #clicks.LMB ~= shownLeft then
				shownLeft = #clicks.LMB
				leftWord.Text = tostring(shownLeft)
			end
			if #clicks.RMB ~= shownRight then
				shownRight = #clicks.RMB
				rightWord.Text = tostring(shownRight)
			end
		end))
	end)

	-- ── Legit: FPSUnlocker, FOV, TimeChanger, CrossHair, NoClickDelay ──
	feature("BwFpsUnlocker", "FPSUnlocker", function(undo)
		if type(setfpscap) ~= "function" then
			error("this executor does not support setfpscap")
		end
		local before = type(getfpscap) == "function" and select(2, pcall(getfpscap)) or nil
		setfpscap(9999)
		BW.state.fpsCap = "9999 (was " .. tostring(before) .. ")"
		undo(function()
			pcall(setfpscap, type(before) == "number" and before or 60)
			BW.state.fpsCap = "restored to " .. tostring(type(before) == "number" and before or 60)
		end)
	end)
	feature("BwFov", "FOV", function(undo, entry)
		local camera = workspace.CurrentCamera
		local before = camera.FieldOfView
		local connection = runService.RenderStepped:Connect(function()
			local view = workspace.CurrentCamera
			local wanted = tonumber(Config.BwFovValue) or 90
			if view and view.FieldOfView ~= wanted then
				view.FieldOfView = wanted
			end
		end)
		undo(function()
			connection:Disconnect()
			workspace.CurrentCamera.FieldOfView = before
		end)
	end)
	feature("BwTimeChanger", "TimeChanger", function(undo, entry)
		local lighting = game:GetService("Lighting")
		local before = lighting.ClockTime
		local connection = runService.Heartbeat:Connect(function()
			local wanted = tonumber(Config.BwTimeChangerTime) or 12
			if math.abs(lighting.ClockTime - wanted) > 0.01 then
				lighting.ClockTime = wanted
			end
		end)
		undo(function()
			connection:Disconnect()
			lighting.ClockTime = before
		end)
	end)
	-- Shaders (small version): a time-of-day look and a weather look made only from Lighting values and three
	-- post effects of our own. No drawing mode, no rain or snow, no sky textures.
	feature("BwShaders", "Shaders", function(undo, entry)
		local lighting = game:GetService("Lighting")
		local rgb = Color3.fromRGB
		local TIMES = {
			Day = { clock = 15.65, brightness = 2.65, exposure = -0.14, ambient = rgb(65, 71, 81), outdoor = rgb(110, 123, 139), shift = rgb(0, 0, 0), softness = 0.43, contrast = 0.055, saturation = 0.035, tint = rgb(255, 254, 250), bloom = 0.42, bloomSize = 54, rays = 0.18, spread = 0.84 },
			Midday = { clock = 12, brightness = 3, exposure = -0.24, ambient = rgb(69, 76, 87), outdoor = rgb(122, 135, 150), shift = rgb(0, 0, 0), softness = 0.3, contrast = 0.055, saturation = 0.025, tint = rgb(255, 255, 252), bloom = 0.42, bloomSize = 54, rays = 0.13, spread = 0.7 },
			Afternoon = { clock = 16.3, brightness = 2.35, exposure = -0.1, ambient = rgb(65, 70, 82), outdoor = rgb(110, 119, 133), shift = rgb(12, 5, 0), softness = 0.46, contrast = 0.055, saturation = 0.045, tint = rgb(255, 250, 239), bloom = 0.42, bloomSize = 54, rays = 0.2, spread = 0.86 },
			Evening = { clock = 17.65, brightness = 1.5, exposure = -0.06, ambient = rgb(55, 59, 78), outdoor = rgb(83, 91, 115), shift = rgb(24, 9, 1), softness = 0.62, contrast = 0.045, saturation = 0.045, tint = rgb(255, 241, 222), bloom = 0.42, bloomSize = 54, rays = 0.23, spread = 0.88 },
			Night = { clock = 23.4, brightness = 0.8, exposure = -0.08, ambient = rgb(38, 43, 52), outdoor = rgb(63, 73, 88), shift = rgb(0, 0, 0), softness = 0.38, contrast = 0.045, saturation = -0.055, tint = rgb(249, 252, 255), bloom = 0.51, bloomSize = 58, rays = 0, spread = 0.8 },
		}
		-- direct = sun strength, sky = ambient strength, fog = how far you can see (1 = unchanged)
		local WEATHER = {
			Clear = { direct = 1, sky = 1, rays = 1, tint = rgb(255, 255, 255), fog = 1 },
			Cloudy = { direct = 0.72, sky = 0.94, rays = 0.58, tint = rgb(221, 229, 238), fog = 0.75 },
			Overcast = { direct = 0.37, sky = 0.88, rays = 0.07, tint = rgb(183, 195, 211), fog = 0.43 },
			Fog = { direct = 0.55, sky = 0.92, rays = 0.24, tint = rgb(204, 215, 222), fog = 0.075 },
			Rain = { direct = 0.3, sky = 0.76, rays = 0.04, tint = rgb(183, 192, 202), fog = 0.3, rain = 0.7, wind = 4.5 },
			Thunderstorm = { direct = 0.13, sky = 0.56, rays = 0, tint = rgb(133, 142, 155), fog = 0.18, rain = 1, wind = 13, bolts = { 6, 16 } },
			Superstorm = { direct = 0.065, sky = 0.46, rays = 0, tint = rgb(105, 116, 130), fog = 0.115, rain = 1.35, wind = 24, bolts = { 3, 8 } },
			Snow = { direct = 0.42, sky = 0.96, rays = 0.08, tint = rgb(226, 232, 239), fog = 0.3, rain = 0.65, wind = 2.4, snow = true },
		}
		WEATHER.Storm = WEATHER.Thunderstorm
		-- rain / snow: one emitter on a plate that rides above the camera; lightning: a short brightness flash.
		-- (CatVape simulates every drop and splash; this is the simple version of the same weather settings.)
		local plate = Instance.new("Part")
		plate.Name, plate.Anchored, plate.CanCollide, plate.CanQuery, plate.CanTouch, plate.Transparency, plate.Size = "BwShaderSky", true, false, false, false, 1, Vector3.new(90, 1, 90)
		local fall = Instance.new("ParticleEmitter")
		fall.EmissionDirection, fall.Enabled, fall.LockedToPart, fall.LightInfluence = Enum.NormalId.Bottom, false, false, 1
		fall.Parent = plate
		plate.Parent = workspace.CurrentCamera
		local fallLook, flashUntil, nextBolt = nil, 0, 0
		-- The fall is not one sheet over the camera: the plate holds a grid of cells, each with a copy of the
		-- emitter, and each cell looks straight down for the first surface under it. Its drops live just long
		-- enough to reach that surface, so rain ends on a roof instead of coming through it, and a cell whose top
		-- is already inside a block makes none.
		local GRID, CELL = 6, 15
		local cells, cellsFor, cellsAt, raining = {}, nil, 0, false
		local snowing, wetness, covered = false, 0, false
		-- Rain on the ground and on the lens, drawn with the owner's own pictures: a splash (a 4 by 4 strip of
		-- frames) and a ring where drops land, a low mist in heavy weather, and drops that run down the screen
		-- while the camera is out in the rain.
		local lensGui = Instance.new("ScreenGui")
		lensGui.Name, lensGui.ResetOnSpawn, lensGui.IgnoreGuiInset, lensGui.DisplayOrder = "BwShaderLens", false, true, 2
		lensGui.Parent = guiRoot
		undo(lensGui)
		local lensNext = 0
		local function lensDrops(camera)
			local quality = Config.BwShadersQuality or "High"
			local image = UI.logo("ui_lens")
			if not image or not raining or snowing or covered or quality == "Low" or os.clock() < lensNext then
				return
			end
			lensNext = os.clock() + (quality == "Ultra" and 0.35 or (quality == "Balanced" and 1.1 or 0.6)) / math.max(wetness, 0.2)
			local view = camera.ViewportSize
			local size = math.random(26, 64)
			local drop = Instance.new("ImageLabel")
			drop.BackgroundTransparency, drop.Image, drop.ImageTransparency = 1, image, 1
			-- the picture holds four drops, two by two
			drop.ImageRectSize = Vector2.new(128, 128)
			drop.ImageRectOffset = Vector2.new(math.random(0, 1) * 128, math.random(0, 1) * 128)
			drop.Size = UDim2.fromOffset(size, size)
			drop.Position = UDim2.fromOffset(math.random(0, math.floor(view.X)), math.random(0, math.floor(view.Y * 0.8)))
			drop.Parent = lensGui
			local tweens = game:GetService("TweenService")
			local life = 1.6 + math.random() * 2.2
			tweens:Create(drop, TweenInfo.new(0.2), { ImageTransparency = 0.45 }):Play()
			tweens:Create(drop, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = drop.Position + UDim2.fromOffset(0, size * (1.5 + math.random() * 3)) }):Play()
			task.delay(life - 0.5, function()
				pcall(function()
					tweens:Create(drop, TweenInfo.new(0.5), { ImageTransparency = 1 }):Play()
				end)
			end)
			task.delay(life + 0.1, function()
				pcall(function()
					drop:Destroy()
				end)
			end)
		end
		local function groundEmitters(part)
			local made = {}
			local splash = Instance.new("ParticleEmitter")
			splash.Texture = UI.logo("ui_splash") or ""
			splash.FlipbookLayout, splash.FlipbookMode, splash.FlipbookFramerate = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot, NumberRange.new(1)
			splash.Orientation, splash.EmissionDirection = Enum.ParticleOrientation.FacingCameraWorldUp, Enum.NormalId.Top
			splash.Speed, splash.Lifetime, splash.Size = NumberRange.new(0), NumberRange.new(0.4, 0.5), NumberSequence.new(1.3)
			splash.Transparency, splash.LightInfluence, splash.Rotation = NumberSequence.new(0.25), 1, NumberRange.new(0)
			splash.Color = ColorSequence.new(rgb(206, 218, 230))
			made.splash = splash
			local ring = Instance.new("ParticleEmitter")
			ring.Texture = UI.logo("ui_ripple") or ""
			-- lying flat: across a (tiny) upward velocity
			ring.Orientation, ring.EmissionDirection = Enum.ParticleOrientation.VelocityPerpendicular, Enum.NormalId.Top
			ring.Speed, ring.Lifetime = NumberRange.new(0.01), NumberRange.new(0.55, 0.75)
			ring.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1.7) })
			ring.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
			ring.LightInfluence, ring.Color = 1, ColorSequence.new(rgb(206, 218, 230))
			made.ring = ring
			local mist = Instance.new("ParticleEmitter")
			mist.Texture = UI.logo("ui_mist") or ""
			mist.Orientation, mist.EmissionDirection = Enum.ParticleOrientation.FacingCamera, Enum.NormalId.Top
			mist.Speed, mist.Lifetime, mist.Rotation, mist.RotSpeed = NumberRange.new(0.4, 1), NumberRange.new(4, 6), NumberRange.new(0, 360), NumberRange.new(-6, 6)
			mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 12) })
			mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.9), NumberSequenceKeypoint.new(1, 1) })
			mist.LightInfluence, mist.Color = 1, ColorSequence.new(rgb(214, 222, 230))
			made.mist = mist
			for _, emitter in pairs(made) do
				emitter.Enabled, emitter.LockedToPart = false, false
				emitter.Parent = part
			end
			return made
		end
		local look = RaycastParams.new()
		look.FilterType = Enum.RaycastFilterType.Exclude
		local function rainCells(camera)
			if cellsFor ~= fallLook then
				cellsFor = fallLook
				for _, cell in ipairs(cells) do
					cell.part:Destroy()
					cell.ground:Destroy()
				end
				table.clear(cells)
				if raining then
					for index = 1, GRID * GRID do
						local part = Instance.new("Part")
						part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Transparency, part.Size = "BwShaderCell", true, false, false, false, 1, Vector3.new(CELL, 1, CELL)
						local emitter = fall:Clone()
						emitter.Rate = fall.Rate / (GRID * GRID)
						emitter.Parent = part
						part.Parent = plate
						local ground = Instance.new("Part")
						ground.Name, ground.Anchored, ground.CanCollide, ground.CanQuery, ground.CanTouch, ground.Transparency, ground.Size = "BwShaderGround", true, false, false, false, 1, Vector3.new(CELL, 0.2, CELL)
						ground.Parent = plate
						local on = groundEmitters(ground)
						-- the splash picture stands on the floor, so it comes from a plane half its height up
						local lifted = ground:Clone()
						lifted:ClearAllChildren()
						lifted.Name = "BwShaderSplash"
						lifted.Parent = ground
						on.splash.Parent = lifted
						cells[index] = { part = part, emitter = emitter, ground = ground, lifted = lifted, on = on }
					end
				end
			end
			if #cells == 0 or os.clock() - cellsAt < 0.2 then
				return
			end
			cellsAt = os.clock()
			look.FilterDescendantsInstances = { camera, me.Character }
			local eye = camera.CFrame.Position
			local speed = (fall.Speed.Min + fall.Speed.Max) / 2
			local longest = fall.Lifetime.Max
			local baseX, baseZ = math.floor(eye.X / CELL), math.floor(eye.Z / CELL)
			for index, cell in ipairs(cells) do
				local column, line = (index - 1) % GRID, math.floor((index - 1) / GRID)
				local top = Vector3.new((baseX + column - GRID / 2 + 0.5) * CELL, eye.Y + 45, (baseZ + line - GRID / 2 + 0.5) * CELL)
				cell.part.CFrame = CFrame.new(top)
				local hit = workspace:Raycast(top, Vector3.new(0, -speed * longest, 0), look)
				local drop = hit and (top.Y - hit.Position.Y) or speed * longest
				cell.emitter.Enabled = drop > 4
				if drop > 4 then
					local life = math.min(drop / speed, longest)
					cell.emitter.Lifetime = NumberRange.new(life * 0.9, life)
				end
				-- where this cell's rain lands: splashes and rings on a floor (not on a wall or a slope), mist near it
				local quality = Config.BwShadersQuality or "High"
				local floor = hit ~= nil and drop > 4 and hit.Normal.Y > 0.8 and not snowing and quality ~= "Low"
				local share = quality == "Ultra" and 1.5 or (quality == "Balanced" and 0.5 or 1)
				cell.on.splash.Enabled, cell.on.ring.Enabled = floor, floor
				cell.on.mist.Enabled = floor and wetness >= 1 and quality ~= "Balanced"
				if floor then
					cell.ground.CFrame = CFrame.new(top.X, hit.Position.Y + 0.05, top.Z)
					cell.lifted.CFrame = CFrame.new(top.X, hit.Position.Y + 0.55, top.Z)
					cell.on.splash.Rate, cell.on.ring.Rate, cell.on.mist.Rate = 7 * wetness * share, 9 * wetness * share, 0.35 * share
				end
			end
			local above = workspace:Raycast(eye, Vector3.new(0, 60, 0), look)
			covered = above ~= nil
			lensDrops(camera)
		end
		local FIELDS = { "ClockTime", "Brightness", "ExposureCompensation", "Ambient", "OutdoorAmbient", "ColorShift_Top", "ShadowSoftness", "FogEnd", "FogStart", "FogColor" }
		local before, hidden = {}, {}
		for _, field in ipairs(FIELDS) do
			before[field] = lighting[field]
		end
		local color = Instance.new("ColorCorrectionEffect")
		color.Name = "BwShaderColor"
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "BwShaderBloom"
		local rays = Instance.new("SunRaysEffect")
		rays.Name = "BwShaderRays"
		local ours = { [color] = true, [bloom] = true, [rays] = true }
		-- Mode "Drawing": a full-screen pass drawn by the executor's own shader support, written for Potent: a glow
		-- around the bright parts of the picture, a soft halo and a thin streak around the sun (or the moon at
		-- night) while it is in view and not behind anything, and a slight darkening toward the corners. Where
		-- the executor has no shader support the mode says so and goes back to "Roblox".
		local pass, passFailed, sunShown = nil, false, 0
		local PASS_VERTEX = [[
struct Corner
{
    float4 Place : SV_POSITION;
    float2 At : TEXCOORD0;
};
Corner main(uint Index : SV_VertexID)
{
    Corner Out;
    Out.At = float2((Index << 1) & 2, Index & 2);
    Out.Place = float4(Out.At * float2(2.0, -2.0) + float2(-1.0, 1.0), 0.0, 1.0);
    return Out;
}
]]
		local PASS_PIXEL = [[
cbuffer Params : register(b0)
{
    float time;
    float2 resolution;
    float2 mouse;
};
cbuffer User : register(b1)
{
    float4 Glow;
    float4 Sun;
    float4 SunTint;
};
Texture2D Scene : register(t0);
SamplerState Linear : register(s0);
struct Corner
{
    float4 Place : SV_POSITION;
    float2 At : TEXCOORD0;
};
float3 Take(float2 at, float2 fit)
{
    return Scene.SampleLevel(Linear, saturate(at) * fit, 0).rgb;
}
float3 Bright(float2 at, float2 fit, float cut)
{
    float3 c = Take(at, fit);
    float l = dot(c, float3(0.2126, 0.7152, 0.0722));
    return c * saturate((l - cut) / max(1.0 - cut, 0.001));
}
float4 main(Corner In) : SV_TARGET
{
    uint wide = 0, high = 0;
    Scene.GetDimensions(wide, high);
    float2 size = float2(max(wide, 1), max(high, 1));
    // The place on the screen comes from the pixel being drawn, not from the corner values: with display
    // scaling the pass covers more than the window, and the corner values would show the picture enlarged.
    float2 fit = float2(1.0, 1.0);
    float2 at = In.Place.xy / size;
    float2 texel = 1.0 / size;
    float3 base = Take(at, fit);
    float3 glow = float3(0.0, 0.0, 0.0);
    float weight = 0.0;
    for (int ring = 1; ring <= 3; ring++)
    {
        float reach = Glow.y * ring;
        float share = 1.0 / ring;
        for (int tap = 0; tap < 8; tap++)
        {
            float turn = 6.2831853 * (tap + 0.5 * ring) / 8.0;
            glow += Bright(at + float2(cos(turn), sin(turn)) * texel * reach, fit, Glow.z) * share;
            weight += share;
        }
    }
    float3 color = base + glow / max(weight, 0.001) * Glow.x;
    if (Sun.z > 0.001)
    {
        float2 away = (at - Sun.xy) * float2(resolution.x / max(resolution.y, 1.0), 1.0);
        float span = length(away);
        float halo = exp(-span * span / max(Sun.w * Sun.w, 0.0001));
        float streak = exp(-abs(away.y) * 70.0) * exp(-abs(away.x) * 2.2);
        color += SunTint.rgb * (halo * 0.5 + streak * 0.22) * Sun.z;
    }
    float2 mid = at - 0.5;
    color *= 1.0 - dot(mid, mid) * Glow.w;
    return float4(color, 1.0);
}
]]
		local function passStop()
			if pass then
				pcall(function()
					pass.Visible = false
				end)
				pcall(function()
					pass:Remove()
				end)
				pass = nil
			end
		end
		local function passStart()
			local ok, problem = pcall(function()
				assert(type(Drawing) == "table" and type(Drawing.new) == "function", "no Drawing library")
				local made = Drawing.new("Shader")
				assert(made, "no shader object")
				made.Visible = false
				made.Vertex, made.Pixel = PASS_VERTEX, PASS_PIXEL
				assert(made:Create() ~= false, "the shader did not compile")
				made.ZIndex = 1
				pass = made
			end)
			if not ok then
				passFailed = true
				passStop()
				BW.state.shaderPass = tostring(problem)
				pcall(function()
					UI.toast("Shaders", "Drawing mode is not available here; using Roblox mode", 6)
				end)
				Config.BwShadersMode = "Roblox"
			end
		end
		undo(passStop)
		local passLook = RaycastParams.new()
		passLook.FilterType = Enum.RaycastFilterType.Exclude
		undo(runService.RenderStepped:Connect(function(step)
			local want = Config.BwShadersMode == "Drawing"
			if not want then
				passFailed = false
				if pass then
					passStop()
				end
				return
			end
			if not pass and not passFailed then
				passStart()
			end
			local camera = workspace.CurrentCamera
			if not pass or not camera then
				return
			end
			local quality = Config.BwShadersQuality or "High"
			local strength = quality == "Low" and 0.3 or (quality == "Balanced" and 0.45 or (quality == "Ultra" and 0.75 or 0.6))
			local toward, power = lighting:GetSunDirection(), 1
			if toward.Y < -0.04 then
				toward, power = lighting:GetMoonDirection(), 0.35
			end
			local eye = camera.CFrame.Position
			local point = camera:WorldToViewportPoint(eye + toward * 2000)
			local view = camera.ViewportSize
			local seen = point.Z > 0 and point.X > -view.X * 0.2 and point.X < view.X * 1.2 and point.Y > -view.Y * 0.2 and point.Y < view.Y * 1.2
			if seen then
				passLook.FilterDescendantsInstances = { camera, me.Character }
				seen = workspace:Raycast(eye, toward * 700, passLook) == nil
			end
			-- overcast skies and rain take the glare away
			local clear = 1 - math.clamp(wetness, 0, 1) * 0.85
			sunShown += ((seen and power * clear or 0) - sunShown) * math.clamp(step * 6, 0, 1)
			pcall(function()
				pass:Set("Glow", { strength, quality == "Low" and 4 or 7, 0.7, 0.35 })
				pass:Set("Sun", { point.X / math.max(view.X, 1), point.Y / math.max(view.Y, 1), sunShown, 0.16 })
				pass:Set("SunTint", { 1, 0.93, 0.78, 0 })
				pass.Visible = true
			end)
			BW.state.shaderPass = "on"
		end))
		-- the map's own post effects would stack on ours: switch them off and remember which
		for _, child in ipairs(lighting:GetChildren()) do
			if (child:IsA("PostEffect") or child:IsA("Atmosphere")) and not ours[child] then
				if child:IsA("Atmosphere") then
					hidden[child] = child.Density
					child.Density = 0
				elseif child.Enabled then
					hidden[child] = true
					child.Enabled = false
				end
			end
		end
		color.Parent, bloom.Parent, rays.Parent = lighting, lighting, lighting
		-- Moon cycle (Night only): the moon's picture for the chosen phase; Auto follows the real lunar phase
		-- (29.530588853 days from the new moon of 6 January 2000). The sky's own values come back on stop.
		local MOONS = { "" }
		for phase = 2, 8 do
			MOONS[phase] = UI.logo("moon_" .. phase) or ""
		end
		local MOON_NAMES = { New = 1, ["Waxing Crescent"] = 2, ["First Quarter"] = 3, ["Waxing Gibbous"] = 4, Full = 5, ["Waning Gibbous"] = 6, ["Last Quarter"] = 7, ["Waning Crescent"] = 8 }
		local moonSky, moonBefore, moonKey, madeSky
		local function moonRestore()
			if moonSky and moonBefore then
				pcall(function()
					moonSky.MoonTextureId, moonSky.MoonAngularSize = moonBefore[1], moonBefore[2]
				end)
			end
			if madeSky then
				madeSky:Destroy()
			end
			moonSky, moonBefore, moonKey, madeSky = nil, nil, nil, nil
		end
		undo(moonRestore)
		local function moon()
			if Config.BwShadersTime ~= "Night" then
				if moonSky then
					moonRestore()
				end
				return
			end
			local phase = MOON_NAMES[Config.BwShadersMoonCycle]
			if not phase then
				local part = ((os.time() - 947182440) / (29.530588853 * 86400)) % 1
				phase = math.floor(part * 8 + 0.5) % 8 + 1
			end
			if moonKey == phase and moonSky and moonSky.Parent then
				return
			end
			if not (moonSky and moonSky.Parent) then
				moonSky = lighting:FindFirstChildOfClass("Sky")
				if not moonSky then
					madeSky = Instance.new("Sky")
					madeSky.Name = "BwShaderMoon"
					madeSky.Parent = lighting
					moonSky = madeSky
				end
				moonBefore = { moonSky.MoonTextureId, moonSky.MoonAngularSize }
			end
			moonKey = phase
			pcall(function()
				if phase == 1 then
					moonSky.MoonAngularSize = 0
				else
					moonSky.MoonAngularSize = moonBefore[2] > 0 and moonBefore[2] or 11
					if MOONS[phase] ~= "" then
						moonSky.MoonTextureId = MOONS[phase]
					end
				end
			end)
			BW.state.shaderMoon = phase
		end
		local function apply()
			moon()
			local look = TIMES[Config.BwShadersTime] or TIMES.Day
			local sky = WEATHER[Config.BwShadersWeather] or WEATHER.Clear
			local nowClock = os.clock()
			local camera = workspace.CurrentCamera
			if camera then
				if plate.Parent ~= camera then
					plate.Parent = camera
				end
				plate.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0))
			end
			local quality = Config.BwShadersQuality or "High"
			local amount = (sky.rain or 0) * (quality == "Low" and 0.35 or (quality == "Balanced" and 0.7 or (quality == "Ultra" and 1.4 or 1)))
			local lookKey = tostring(Config.BwShadersWeather) .. quality
			if fallLook ~= lookKey then
				fallLook = lookKey
				raining = amount > 0
				snowing, wetness = sky.snow == true, sky.rain or 0
				fall.Enabled = false
				if sky.snow then
					fall.Texture = UI.logo("fx_Glow") or "rbxasset://textures/particles/sparkles_main.dds"
					fall.Size, fall.Squash = NumberSequence.new(0.28), NumberSequence.new(0)
					fall.Speed, fall.Lifetime, fall.Rate = NumberRange.new(9, 14), NumberRange.new(5, 7), 380 * amount
					fall.Rotation, fall.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-40, 40)
					fall.Orientation, fall.Transparency, fall.Color = Enum.ParticleOrientation.FacingCamera, NumberSequence.new(0.15), ColorSequence.new(Color3.new(1, 1, 1))
				else
					-- rain: the owner's streak picture, a thin line that already has its length, laid along the fall
					local streak = UI.logo("ui_streak")
					fall.Texture = streak or "rbxasset://textures/particles/sparkles_main.dds"
					fall.Size, fall.Squash = NumberSequence.new(streak and 3 or 0.16), NumberSequence.new(streak and 0 or 2.6)
					fall.Speed, fall.Lifetime, fall.Rate = NumberRange.new(95, 120), NumberRange.new(0.6, 0.8), 900 * amount
					fall.Rotation, fall.RotSpeed = NumberRange.new(0), NumberRange.new(0)
					-- the streak stands upright in its picture: kept upright toward the camera (laid along the velocity it showed sideways)
					fall.Orientation = streak and Enum.ParticleOrientation.FacingCameraWorldUp or Enum.ParticleOrientation.VelocityParallel
					fall.Transparency, fall.Color = NumberSequence.new(streak and 0.2 or 0.45), ColorSequence.new(rgb(196, 210, 224))
					fall.LightEmission = streak and 0.3 or 0
				end
				fall.Acceleration = Vector3.new((sky.wind or 0) * (sky.snow and 1 or 2.5), 0, 0)
				nextBolt = nowClock + (sky.bolts and math.random(sky.bolts[1], sky.bolts[2]) or math.huge)
			end
			if sky.bolts and nowClock >= nextBolt then
				flashUntil = nowClock + 0.14
				nextBolt = nowClock + math.random(sky.bolts[1], sky.bolts[2])
				BW.state.shaderBolts = (BW.state.shaderBolts or 0) + 1
			end
			if camera then
				rainCells(camera)
			end
			BW.state.shaderRain = raining and fall.Rate or 0
			local wanted = {
				ClockTime = look.clock,
				Brightness = look.brightness * sky.direct,
				ExposureCompensation = look.exposure + (nowClock < flashUntil and 1.6 or 0),
				Ambient = look.ambient:Lerp(Color3.new(0, 0, 0), 1 - sky.sky),
				OutdoorAmbient = look.outdoor:Lerp(Color3.new(0, 0, 0), 1 - sky.sky),
				ColorShift_Top = look.shift,
				ShadowSoftness = look.softness,
				FogStart = 0,
				FogEnd = sky.fog >= 1 and 100000 or 2400 * sky.fog,
				FogColor = sky.tint:Lerp(Color3.new(0, 0, 0), look == TIMES.Night and 0.75 or 0.15),
			}
			for field, value in pairs(wanted) do
				if lighting[field] ~= value then
					lighting[field] = value
				end
			end
			color.Contrast, color.Saturation = look.contrast, look.saturation
			color.TintColor = look.tint:Lerp(sky.tint, 0.5)
			bloom.Intensity, bloom.Size, bloom.Threshold = look.bloom, look.bloomSize, 0.93
			rays.Intensity, rays.Spread = look.rays * sky.rays, look.spread
			-- Quality: Low = colour only, Balanced = + bloom, High = + sun rays, Ultra = stronger bloom and rays
			bloom.Enabled = quality ~= "Low"
			rays.Enabled = quality == "High" or quality == "Ultra"
			if quality == "Ultra" then
				bloom.Intensity, bloom.Size = look.bloom * 1.4, look.bloomSize * 1.3
				rays.Intensity = look.rays * sky.rays * 1.5
			end
			BW.state.shaderQuality = quality
			BW.state.shaderLook = tostring(Config.BwShadersTime) .. " / " .. tostring(Config.BwShadersWeather)
		end
		apply()
		-- the game keeps writing its own clock: put ours back each frame
		local connection = runService.Heartbeat:Connect(apply)
		undo(function()
			connection:Disconnect()
			color:Destroy()
			bloom:Destroy()
			rays:Destroy()
			plate:Destroy()
			for child, value in pairs(hidden) do
				if child.Parent then
					if child:IsA("Atmosphere") then
						child.Density = value
					else
						child.Enabled = true
					end
				end
			end
			for field, value in pairs(before) do
				lighting[field] = value
			end
			BW.state.shaderLook = nil
		end)
	end)
	-- CrossHair: draws your own crosshair (four lines + dot) at the screen centre and hides the mouse icon.
	feature("BwCrossHair", "CrossHair", function(undo, entry)
		local userInput = game:GetService("UserInputService")
		local gui = Instance.new("ScreenGui")
		gui.Name = "BwCrossHair"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 20
		local holder = Instance.new("Frame")
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.Size = UDim2.fromOffset(2, 2)
		holder.BackgroundTransparency = 1
		holder.Parent = gui
		local parts = {}
		for index = 1, 5 do
			local line = Instance.new("Frame")
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.BorderSizePixel = 0
			line.BackgroundColor3 = Color3.new(1, 1, 1)
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.new(0, 0, 0)
			stroke.Parent = line
			line.Parent = holder
			parts[index] = { line = line, stroke = stroke }
		end
		local picture = Instance.new("ImageLabel")
		picture.AnchorPoint, picture.Position, picture.BackgroundTransparency, picture.Visible = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 1, false
		picture.Parent = gui
		local gameImages
		local function imageFor(choice)
			if choice == "Mouse lock" then
				return "rbxasset://textures/MouseLockedCursor.png"
			elseif choice == "Image ID" then
				local id = tostring(Config.BwCrossHairImageId or ""):match("%d+")
				return id and ("rbxassetid://" .. id) or ""
			end
			if gameImages == nil then
				gameImages = false
				pcall(function()
					local images = gameRequire(replicatedStorage.TS.asphalt.generated.images)
					gameImages = { PC = images.ui.hud.viewmodel_crosshair, Mobile = images.ui.mobile_controls.mobile_crosshairs, Turret = images.ui.common.turret_crosshair }
				end)
				setthreadidentity(8)
			end
			local found = gameImages and gameImages[choice]
			return type(found) == "string" and found or ""
		end
		gui.Parent = guiRoot
		undo(gui)
		local iconBefore = userInput.MouseIconEnabled
		undo(function()
			userInput.MouseIconEnabled = iconBefore
		end)
		undo(runService.RenderStepped:Connect(function()
			local asImage = Config.BwCrossHairMode == "Image"
			holder.Visible, picture.Visible = not asImage, asImage
			if asImage then
				local size = math.max((tonumber(Config.BwCrossHairLength) or 8) * 4, 16)
				picture.Image, picture.Size = imageFor(Config.BwCrossHairImage or "PC"), UDim2.fromOffset(size, size)
				BW.state.crossHairImage = picture.Image
			end
			local outlineColor = Color3.fromHSV(tonumber(Config.BwCrossHairOutlineHue) or 0, tonumber(Config.BwCrossHairOutlineSat) or 0, tonumber(Config.BwCrossHairOutlineValue) or 0)
			for _, part in ipairs(parts) do
				part.stroke.Color = outlineColor
			end
			local length, gap = tonumber(Config.BwCrossHairLength) or 8, tonumber(Config.BwCrossHairGap) or 4
			local dot = tonumber(Config.BwCrossHairDot) or 0
			holder.Rotation = tonumber(Config.BwCrossHairRotation) or 0
			local reach = gap + length / 2
			local spots = { { 0, -reach, 2, length }, { 0, reach, 2, length }, { -reach, 0, length, 2 }, { reach, 0, length, 2 } }
			for index = 1, 4 do
				local spot, part = spots[index], parts[index]
				part.line.Visible = length > 0 and not (index == 1 and Config.BwCrossHairT)
				part.line.Position = UDim2.new(0.5, spot[1], 0.5, spot[2])
				part.line.Size = UDim2.fromOffset(spot[3], spot[4])
				part.stroke.Enabled = Config.BwCrossHairOutline == true
			end
			parts[5].line.Visible = dot > 0
			parts[5].line.Position = UDim2.fromScale(0.5, 0.5)
			parts[5].line.Size = UDim2.fromOffset(dot, dot)
			parts[5].stroke.Enabled = Config.BwCrossHairOutline == true
			-- In first person (mouse locked) the game's own crosshair is the mouse icon.
			if userInput.MouseBehavior == Enum.MouseBehavior.LockCenter or Config.BwCrossHairMouse then
				userInput.MouseIconEnabled = false
			else
				userInput.MouseIconEnabled = iconBefore
			end
		end))
	end)
	-- NoClickDelay: the game refuses swings faster than about 9 a second (SwordController.isClickingTooFast);
	-- this replaces that check with your own limit, and optionally the "swinging is off" and drill checks.
	feature("BwNoClickDelay", "NoClickDelay", function(undo, entry)
		local sword = Game.controller("SwordController")
		if type(sword) ~= "table" or type(sword.isClickingTooFast) ~= "function" then
			error("the game's sword controller was not found")
		end
		local last = 0
		swap(undo, sword, "isClickingTooFast", function()
			return function(self)
				local now = os.clock()
				if now - last < 1 / (tonumber(Config.BwNoClickDelayCps) or 20) then
					return true
				end
				last = now
				self.lastSwing = now
				BW.state.swingsAllowed = (BW.state.swingsAllowed or 0) + 1
				return false
			end
		end)
		if Config.BwNoClickDelayLock and type(sword.getSwordSwingDisabled) == "function" then
			swap(undo, sword, "getSwordSwingDisabled", function()
				return function()
					return false
				end
			end)
		end
		local drill = Config.BwNoClickDelayDrill and Game.controller("DrillTabletController")
		if type(drill) == "table" and type(drill.isClickingTooFast) == "function" then
			swap(undo, drill, "isClickingTooFast", function()
				return function()
					return false
				end
			end)
		end
	end)

	-- ── Legit: HitColor, ReachDisplay, DamageIndicator, HitFix, BlockOverlay, BedAlarm, PotionStatus ──
	function Game.network()
		return cached("Network", function()
			return gameRequire(me.PlayerScripts.TS.lib.network)
		end)
	end
	--- Calls fn(entity, damage, damageType, fromPosition, fromEntity) for every damage event the server sends.
	local function onDamage(undo, fn)
		local network = Game.network()
		local zap = network and network.EntityDamageEventZap
		if type(zap) ~= "table" or type(zap.On) ~= "function" then
			error("the game's damage event was not found")
		end
		local disconnect = zap.On(function(entity, damage, damageType, fromPosition, fromEntity)
			local ok, problem = pcall(fn, entity, damage, damageType, fromPosition, fromEntity)
			setthreadidentity(8)
			if not ok then
				log("damage listener: " .. tostring(problem))
			end
		end)
		undo(function()
			if type(disconnect) == "function" then
				disconnect()
			end
		end)
	end
	BW.onDamage = onDamage

	-- LongJump: blows something up at your own feet (fireball thrown straight down, or TNT placed in your
	-- cell) and rides the blast: for 2.5 s you are carried forward. Holds you still until the blast lands.
	feature("BwLongJump", "LongJump", function(undo, entry)
		local character, root = body()
		if not root then
			error("not alive")
		end
		local launcher
		for _, name in ipairs({ "fireball", "tnt" }) do
			local item = carried(name)
			if item and item.tool then
				launcher = { name = name, item = item }
				break
			end
		end
		if not launcher then
			error("needs a fireball or TNT")
		end
		local camera = workspace.CurrentCamera
		local look = (Config.BwLongJumpCamera and camera or root).CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local direction = flat.Magnitude > 0.01 and flat.Unit or Vector3.zAxis
		local hold = root.Position
		local started = os.clock()
		local boostUntil, boost = 0, 0
		BW.state.longJump = "waiting for the blast (" .. launcher.name .. ")"
		onDamage(undo, function(entity, damage, damageType, fromPosition, fromEntity)
			if boostUntil > 0 or entity ~= me.Character or (fromEntity and fromEntity ~= me.Character) then
				return
			end
			local util = Game.knockbackUtil()
			local ok, velocity = pcall(function()
				return util.calculateKnockbackVelocity(Vector3.one, 1, { vertical = 0, horizontal = 1 })
			end)
			setthreadidentity(8)
			boost = math.min((ok and typeof(velocity) == "Vector3" and velocity.Magnitude * 1.1 or 20), tonumber(Config.BwLongJumpSpeed) or 37)
			boostUntil = os.clock() + 2.5
			BW.state.longJump = ("boost %.0f"):format(boost)
		end)
		local jumpBar
		undo(runService.PreSimulation:Connect(function(delta)
			local _, now = body()
			if not now then
				Config.BwLongJump = false
				return
			end
			local left = boostUntil - os.clock()
			if Config.BwLongJumpShowProgressbar ~= false then
				if not jumpBar then
					local gui = Instance.new("ScreenGui")
					gui.Name, gui.ResetOnSpawn = "BwLongJumpBar", false
					local back = Instance.new("Frame")
					back.AnchorPoint, back.Position, back.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 60), UDim2.fromOffset(180, 16)
					back.BackgroundColor3, back.BackgroundTransparency, back.BorderSizePixel = Color3.fromRGB(26, 25, 26), 0.25, 0
					Instance.new("UICorner", back).CornerRadius = UDim.new(0, 4)
					local fill = Instance.new("Frame")
					fill.Name, fill.Size, fill.BorderSizePixel, fill.BackgroundColor3 = "Fill", UDim2.fromScale(0, 1), 0, Color3.fromRGB(5, 133, 104)
					Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)
					fill.Parent = back
					local text = Instance.new("TextLabel")
					text.Name, text.Size, text.BackgroundTransparency, text.TextColor3, text.TextSize, text.Font = "Text", UDim2.fromScale(1, 1), 1, Color3.new(1, 1, 1), 12, Enum.Font.Arial
					text.Parent = back
					back.Parent = gui
					gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
					undo(gui)
					jumpBar = back
				end
				local part = boostUntil == 0 and 0 or math.clamp(1 - left / 2.5, 0, 1)
				jumpBar.Fill.Size = UDim2.fromScale(part, 1)
				jumpBar.Text.Text = boostUntil == 0 and "LongJump (Waiting)" or ("LongJump %d%%"):format(part * 100)
			end
			if boostUntil == 0 then
				-- nothing has gone off yet: stay put so the blast hits where it was aimed
				now.CFrame = CFrame.lookAlong(hold, now.CFrame.LookVector)
				now.AssemblyLinearVelocity = Vector3.zero
				if os.clock() - started > 6 then
					BW.state.longJump = "no blast within 6 s"
					Config.BwLongJump = false
				end
			elseif left > 0 then
				if left > 1.1 then
					now.CFrame += direction * (boost * delta)
				end
				now.AssemblyLinearVelocity = direction * 20 + Vector3.new(0, 15, 0)
			else
				BW.state.longJump = "done"
				Config.BwLongJump = false
			end
		end))
		task.spawn(function()
			local client = Game.remotes()
			if launcher.name == "fireball" then
				pcall(function()
					client:Get("SetInvItem"):CallServerAsync({ hand = launcher.item.tool }):await()
					task.wait(0.1)
					local ids = Game.idUtil()
					local origin = hold - direction * 0.1
					local result = client:Get("ProjectileFire"):CallServer(launcher.item.tool, "fireball", "fireball", origin, origin, Vector3.new(0, -60, 0), ids.generateId(8), { shotId = ids.generateId(8), drawDurationSec = 1 }, workspace:GetServerTimeNow() - 0.045)
					BW.state.longJumpFire = type(result) == "table" and tostring(result.accepted) or tostring(result)
				end)
			else
				local cell = Vector3.new(math.round(hold.X / 3) * 3, math.round((hold.Y - 1.5) / 3) * 3, math.round(hold.Z / 3) * 3)
				local ok, result = pcall(BW.placeAt, cell, "tnt")
				BW.state.longJumpFire = tostring(ok) .. " " .. tostring(result)
			end
			setthreadidentity(8)
		end)
	end)

	-- HitColor: the flash a damaged player gets (a Highlight named _DamageHighlight_) in your own colour.
	feature("BwHitColor", "HitColor", function(undo, entry)
		local changed = {}
		onDamage(undo, function(entity)
			task.defer(function()
				local flash = entity and entity:FindFirstChild("_DamageHighlight_")
				if entry.on and flash and flash:IsA("Highlight") then
					changed[flash] = true
					flash.FillColor = Color3.fromHSV(tonumber(Config.BwHitColorHue) or 0.6, 1, tonumber(Config.BwHitColorVal) or 1)
					flash.FillTransparency = 1 - (tonumber(Config.BwHitColorOpacity) or 0.6)
					BW.state.hitColored = (BW.state.hitColored or 0) + 1
				end
			end)
		end)
		undo(function()
			for flash in pairs(changed) do
				if flash.Parent then
					flash.FillColor, flash.FillTransparency = Color3.fromRGB(255, 0, 0), 0.4
				end
			end
		end)
	end)

	-- ReachDisplay: how far away the last player you hit was (shown for a second).
	feature("BwReachDisplay", "ReachDisplay", function(undo, entry)
		local text, stamp = "0.00 studs", 0
		onDamage(undo, function(entity, _, _, _, fromEntity)
			local _, root = body()
			if fromEntity ~= me.Character or not entity or not entity.PrimaryPart or not root then
				return
			end
			text = ("%.2f studs"):format((root.Position - entity.PrimaryPart.Position).Magnitude)
			BW.state.reachShown = text
			stamp += 1
			local mine = stamp
			task.delay(1, function()
				if stamp == mine then
					text = "0.00 studs"
				end
			end)
		end)
		hudLine(undo, 9, function()
			return "Reach  " .. text
		end)
	end)

	-- DamageIndicator: restyles the damage numbers (the settings table inside the game's spawnDamageIndicator).
	feature("BwDamageIndicator", "DamageIndicator", function(undo, entry)
		local controller = Game.controller("DamageIndicatorController")
		local spawner = controller and controller.spawnDamageIndicator
		local settings
		for _, value in ipairs(type(spawner) == "function" and debug.getupvalues(spawner) or {}) do
			if type(value) == "table" and rawget(value, "textSize") and rawget(value, "baseColor") then
				settings = value
				break
			end
		end
		if not settings then
			error("could not find the damage number settings, the game probably updated")
		end
		local before = table.clone(settings)
		local function apply()
			local size = tonumber(Config.BwDamageIndicatorSize) or 28
			settings.strokeThickness = Config.BwDamageIndicatorOutline and 1.5 or 0
			settings.textSize, settings.blowUpSize = size, size
			settings.blowUpDuration, settings.blowUpCompleteDuration = 0, 0
			settings.baseColor = Color3.fromHSV(tonumber(Config.BwDamageIndicatorHue) or 0.01, 0.73, tonumber(Config.BwDamageIndicatorVal) or 1)
			settings.anchoredDuration = tonumber(Config.BwDamageIndicatorHold) or 0.4
			-- Font: whichever setting of the game's table holds a font gets yours
			local okFont, font = pcall(function()
				return (function(name, fallback)
						local ok, found = pcall(function()
							return Enum.Font[name]
						end)
						return ok and found or Enum.Font[fallback]
					end)(Config.BwDamageIndicatorFont, "GothamBold")
			end)
			if okFont and font then
				for key, value in pairs(settings) do
					if typeof(value) == "EnumItem" and value.EnumType == Enum.Font then
						settings[key] = font
						BW.state.damageNumberFont = tostring(key) .. "=" .. font.Name
					end
				end
			end
		end
		apply()
		BW.state.damageNumberSize = settings.textSize
		local alive = true
		task.spawn(function()
			while alive and entry.on do
				apply()
				task.wait(0.5)
			end
		end)
		undo(function()
			alive = false
			for key, value in pairs(before) do
				settings[key] = value
			end
			BW.state.damageNumberSize = settings.textSize
		end)
	end)

	-- HitFix: the game's sword swing aims with workspace:Raycast; this points it at the game's own query
	-- helper instead (GameQueryUtil:raycast), which ignores the things the server ignores.
	feature("BwHitFix", "HitFix", function(undo, entry)
		local sword = Game.controller("SwordController")
		local swing = sword and sword.swingSwordAtMouse
		local query = Game.queryUtil()
		if type(swing) ~= "function" or not query then
			error("couldn't find SwordController.swingSwordAtMouse")
		end
		local constantAt, upvalueAt
		for index, value in ipairs(debug.getconstants(swing)) do
			if value == "Raycast" then
				constantAt = index
				break
			end
		end
		for index, value in ipairs(debug.getupvalues(swing)) do
			if value == workspace then
				upvalueAt = index
				break
			end
		end
		if not (constantAt and upvalueAt) then
			-- LIVE 18 Dec: swingSwordAtMouse already holds GameQueryUtil (no workspace:Raycast left in it).
			for _, value in ipairs(debug.getupvalues(swing)) do
				if value == query then
					error("not needed any more: the game's swing already uses its own raycast helper")
				end
			end
			error("couldn't find the sword raycast reference, the game probably updated")
		end
		debug.setconstant(swing, constantAt, "raycast")
		debug.setupvalue(swing, upvalueAt, query)
		BW.state.hitFix = "on"
		undo(function()
			pcall(debug.setconstant, swing, constantAt, "Raycast")
			pcall(debug.setupvalue, swing, upvalueAt, workspace)
			BW.state.hitFix = "off"
		end)
	end)

	-- BlockOverlay: your own outline on the block you aim at, instead of the game's.
	feature("BwBlockOverlay", "BlockOverlay", function(undo, entry)
		local part = Instance.new("Part")
		part.Size = Vector3.one * 3
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Transparency = 1
		local box = Instance.new("SelectionBox")
		box.Adornee = part
		box.LineThickness = tonumber(Config.BwBlockOverlayThickness) or 0.04
		box.Color3 = Color3.new(1, 1, 1)
		box.SurfaceColor3 = Color3.new(1, 1, 1)
		box.SurfaceTransparency = 0.75
		box.Parent = part
		local current
		local function bind(candidate)
			if not (entry.on and candidate:IsA("BasePart") and candidate ~= part and candidate.Anchored and candidate.Transparency == 1) then
				return
			end
			local theirs = candidate:FindFirstChildOfClass("SelectionBox")
			if not theirs then
				return
			end
			theirs.Visible = false
			current = candidate
			box.LineThickness = tonumber(Config.BwBlockOverlayThickness) or 0.04
			part.CFrame, part.Size = candidate.CFrame, candidate.Size
			part.Parent = workspace.CurrentCamera
			BW.state.overlayBound = (BW.state.overlayBound or 0) + 1
		end
		for _, child in ipairs(workspace:GetChildren()) do
			bind(child)
		end
		undo(workspace.ChildAdded:Connect(function(child)
			task.defer(bind, child)
		end))
		undo(workspace.ChildRemoved:Connect(function(child)
			if child == current then
				current = nil
				part.Parent = nil
			end
		end))
		undo(runService.RenderStepped:Connect(function(step)
			box.Color3 = Color3.fromHSV(tonumber(Config.BwBlockOverlayOutlineHue) or 0, tonumber(Config.BwBlockOverlayOutlineSat) or 0, tonumber(Config.BwBlockOverlayOutlineVal) or 1)
			box.SurfaceColor3 = Color3.fromHSV(tonumber(Config.BwBlockOverlayFillHue) or 0, tonumber(Config.BwBlockOverlayFillSat) or 0, tonumber(Config.BwBlockOverlayFillVal) or 1)
			box.SurfaceTransparency = 1 - (tonumber(Config.BwBlockOverlayFillAlpha) or 0.25)
			if current and current.Parent then
				part.Size = current.Size
				if Config.BwBlockOverlayAnimate ~= false and (part.Position - current.Position).Magnitude < 12 then
					-- glides onto the next block
					part.CFrame = part.CFrame:Lerp(current.CFrame, math.clamp(step * 22, 0, 1))
				else
					part.CFrame = current.CFrame
				end
			end
		end))
		undo(function()
			if current then
				local theirs = current:FindFirstChildOfClass("SelectionBox")
				if theirs then
					theirs.Visible = true
				end
			end
			part:Destroy()
		end)
	end)

	-- BedAlarm: tells you (the game's own notice + alarm sound + intruder outline) when an enemy comes within
	-- Range of your bed.
	feature("BwBedAlarm", "BedAlarm", function(undo, entry)
		local marked = {}
		-- Pearl detection: an enemy's pearl in the air that is heading for my bed
		undo(workspace.ChildAdded:Connect(function(child)
			if child.Name ~= "telepearl" or Config.BwBedAlarmPearl == false then
				return
			end
			task.wait()
			local bed = myBed(100000)
			local shooter = players:GetPlayerByUserId(tonumber(child:GetAttribute("ProjectileShooter")) or 0)
			-- the pearl the client is told about is an empty marker (no parts, gone in a moment), so the throw
			-- is judged from the thrower: inside the range, or within 200 studs and facing the bed
			local part = shooter and shooter.Character and shooter.Character.PrimaryPart
			if not (entry.on and bed and part and shooter) or (shooter == me and not BW.bedAlarmTestSelf) or (shooter ~= me and team(shooter) == team(me)) then
				return
			end
			local range = tonumber(Config.BwBedAlarmRange) or 70
			local toBed = bed.Position - part.Position
			local look, flatToBed = Vector3.new(part.CFrame.LookVector.X, 0, part.CFrame.LookVector.Z), Vector3.new(toBed.X, 0, toBed.Z)
			local heading = look.Magnitude > 0.1 and flatToBed.Magnitude > 1 and look.Unit:Dot(flatToBed.Unit) or 0
			if toBed.Magnitude <= range or (toBed.Magnitude <= 200 and heading > 0.92) then
				BW.state.bedAlarmPearls = (BW.state.bedAlarmPearls or 0) + 1
				toast("BedAlarm", shooter.DisplayName .. " threw a pearl at your bed!", 5)
				pcall(function()
					Game.controller("NotificationController"):sendInfoNotification({ message = "[Bed Alarm]: A pearl is coming for your bed!" })
				end)
				setthreadidentity(8)
			end
		end))
		task.spawn(function()
			local quietUntil = 0
			while entry.on and B.alive do
				task.wait(0.1)
				local bed = myBed(100000)
				local _, root = body()
				if not bed or not root or os.clock() < quietUntil then
					continue
				end
				local range = tonumber(Config.BwBedAlarmRange) or 70
				local intruders = {}
				for _, player in ipairs(players:GetPlayers()) do
					local theirRoot = player.Character and player.Character.PrimaryPart
					local enemy = (player ~= me and team(player) ~= team(me)) or (player == me and BW.bedAlarmTestSelf)
					if enemy and theirRoot and (theirRoot.Position - bed.Position).Magnitude <= range then
						table.insert(intruders, player)
					end
				end
				if #intruders == 0 then
					continue
				end
				quietUntil = os.clock() + 3.05
				BW.state.bedAlarms = (BW.state.bedAlarms or 0) + 1
				local near = (root.Position - bed.Position).Magnitude < 30
				pcall(function()
					if Config.BwBedAlarmHighlight then
						local alarm = Game.controller("BedAlarmController")
						for _, player in ipairs(intruders) do
							if alarm and not marked[player.Character] then
								marked[player.Character] = true
								alarm:addIntruderPlayerHighlight(player)
							end
						end
					end
				end)
				setthreadidentity(8)
				local okNotice = pcall(function()
					local notices = Game.controller("NotificationController")
					notices:sendInfoNotification({ message = "[Bed Alarm]: An intruder is near your bed!" })
				end)
				setthreadidentity(8)
				if not okNotice then
					toast("BedAlarm", "An intruder is near your bed!", 4)
				end
				pcall(function()
					local core = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out)
					local sounds = gameRequire(replicatedStorage.TS.sound["game-sound"]).GameSound
					setthreadidentity(2)
					core.AudioManager:playAudio(near and sounds.BED_ALARM or sounds.BED_ALARM_TRIGGERED_FAR, { volumeMultiplier = tonumber(Config.BwBedAlarmVolume) or 1.4, position = near and bed.Position or nil, rollOffMaxDistance = 100 })
					BW.state.bedAlarmSound = true
				end)
				setthreadidentity(8)
			end
		end)
	end)

	-- PotionStatus: lists the status effects on you (the StatusEffect_* attributes of your character).
	feature("BwPotionStatus", "PotionStatus", function(undo, entry)
		local harmful = { dizzy = true, decay = true, frozen = true, burn = true, poison = true, slowness = true, werewolf_fear = true, soaked = true, static = true }
		hudLine(undo, 10, function()
			local character = body()
			local names = {}
			for name, value in pairs(character and character:GetAttributes() or {}) do
				local effect = name:match("^StatusEffect_(.+)$")
				if effect and value and (Config.BwPotionStatusPositive or harmful[effect]) then
					table.insert(names, (effect:gsub("_", " ")))
				end
			end
			table.sort(names)
			return "Effects  " .. (#names > 0 and table.concat(names, ", ") or "none")
		end, "BwPotionStatus")
	end)

	-- ── Render: SkinChanger ──
	-- Ported from CatVape 19f6dfc67b on 2026-12-19. Only your own screen: the item's skin name is written into
	-- your inventory entries and the tool's ItemSkin attribute, then the game's own view-model code redraws the
	-- item. Nothing is bought, equipped on the server or sent anywhere. Sword skins also bring their swing and
	-- hit sounds; the "claw" choices swap the held model.
	do
		local skinData
		local function titleize(text)
			return (text:gsub("_", " "):gsub("%a+", function(word)
				return word:sub(1, 1):upper() .. word:sub(2)
			end))
		end
		--- Families of items that share one dropdown, with every skin they can show. nil outside a match.
		function BW.skinData()
			if skinData ~= nil then
				return skinData or nil
			end
			local ok, result = pcall(function()
				local folder = replicatedStorage.TS.games.bedwars["item-skin"]
				local types = gameRequire(folder["item-skin-types"]).ItemSkinType
				local metaOf = gameRequire(folder["item-skin-meta"]).getItemSkinMeta
				local items = Game.items()
				local TIERS = { leather = true, chainmail = true, wood = true, stone = true, gold = true, iron = true, diamond = true, emerald = true }
				local PREFIX = { tactical = true, flower = true, falconer = true, life = true, feather = true }
				local data = { metaOf = metaOf, byItem = {}, familyOf = {}, members = {}, skins = {}, title = {}, order = {}, claws = {}, lists = {}, keys = {} }
				for _, skin in pairs(types) do
					local okMeta, meta = pcall(metaOf, skin)
					local item = okMeta and meta and meta.itemType and items[meta.itemType]
					if item and not (item.block and not item.image) then
						local name = "_" .. tostring(skin) .. "_"
						for word in meta.itemType:gmatch("[^_]+") do
							name = name:gsub("_" .. word:gsub("%p", "%%%0") .. "_", "_")
						end
						name = name:gsub("^_+", ""):gsub("_+$", "")
						name = titleize(name ~= "" and name or tostring(skin))
						data.byItem[meta.itemType] = data.byItem[meta.itemType] or {}
						data.byItem[meta.itemType][name] = skin
					end
				end
				for itemType in pairs(data.byItem) do
					local family = itemType:gsub("_%d+$", "")
					local first, rest = family:match("^([^_]+)_(.+)$")
					family = first and TIERS[first] and rest or family
					first, rest = family:match("^([^_]+)_(.+)$")
					family = first and PREFIX[first] and rest or family
					family = family:gsub("_left$", "")
					family = family:gsub("_helmet$", "_armor"):gsub("_chestplate$", "_armor"):gsub("_leggings$", "_armor"):gsub("_boots$", "_armor")
					if not data.members[family] then
						data.members[family] = {}
						table.insert(data.order, family)
					end
					data.familyOf[itemType] = family
					table.insert(data.members[family], itemType)
				end
				for family, list in pairs(data.members) do
					table.sort(list)
					local merged = {}
					for _, itemType in ipairs(list) do
						for name, skin in pairs(data.byItem[itemType]) do
							if not merged[name] then
								merged[name] = skin
							end
						end
					end
					data.skins[family] = merged
					data.title[family] = titleize(#list > 1 and family or list[1])
					data.keys[family] = "BwSkinChanger" .. data.title[family]:gsub("%W", "")
				end
				table.sort(data.order, function(a, b)
					return data.title[a] < data.title[b]
				end)
				local models = replicatedStorage:FindFirstChild("Items")
				for _, id in ipairs({ "lobby_kaida_claw", "bear_claws", "summoner_claw_1", "summoner_claw_2", "summoner_claw_3", "summoner_claw_4" }) do
					if models and models:FindFirstChild(id) then
						data.claws[titleize((id:gsub("^lobby_", "")))] = id
					end
				end
				for _, family in ipairs(data.order) do
					local names, seen = {}, {}
					for _, itemType in ipairs(data.members[family]) do
						for name in pairs(data.byItem[itemType]) do
							if not seen[name] then
								seen[name] = true
								table.insert(names, name)
							end
						end
					end
					for _, itemType in ipairs(data.members[family]) do
						if items[itemType] and items[itemType].sword then
							for name in pairs(data.claws) do
								table.insert(names, name)
							end
							break
						end
					end
					table.sort(names)
					table.insert(names, 1, "None")
					data.lists[family] = names
				end
				return data
			end)
			setthreadidentity(8)
			skinData = ok and result or false
			if not ok then
				log("SkinChanger: the game's skin list could not be read (" .. tostring(result) .. ")")
			end
			return skinData or nil
		end

		feature("BwSkinChanger", "SkinChanger", function(undo, entry)
			local data = assert(BW.skinData(), "the game's item skins are not loaded here (works in a match)")
			local models = replicatedStorage:FindFirstChild("Items")
			local swapped, before, restored, sounds = {}, {}, {}, {}
			local restoring = false
			local lastHand
			local function resolve(itemType)
				if restoring or not entry.on then
					return nil, nil
				end
				local family = data.familyOf[itemType]
				local choice = family and Config[data.keys[family]]
				if not choice or choice == "None" then
					return nil, nil
				end
				if data.claws[choice] then
					return nil, data.claws[choice]
				end
				local skin = data.byItem[itemType][choice] or data.skins[family][choice]
				return skin, skin
			end
			local function setEntry(item, skin, isHand)
				local tool = item.tool
				if skin then
					if typeof(tool) == "Instance" then
						if not before[tool] then
							before[tool] = { value = tool:GetAttribute("ItemSkin"), store = item.itemSkin ~= "" and item.itemSkin or nil }
						end
						if tool:GetAttribute("ItemSkin") ~= skin then
							tool:SetAttribute("ItemSkin", skin)
						end
					end
					if (item.itemSkin or "") ~= skin then
						item.itemSkin = skin
						return true
					end
				elseif typeof(tool) == "Instance" and before[tool] then
					local old = before[tool]
					restored[tool] = true
					if tool:GetAttribute("ItemSkin") ~= old.value then
						tool:SetAttribute("ItemSkin", old.value)
					end
					local back
					if old.store ~= nil then
						back = old.store
					elseif isHand then
						back = ""
					end
					if (item.itemSkin or "") ~= (back or "") then
						item.itemSkin = back
						return true
					end
				end
				return false
			end
			local function applyModel(accessory)
				if swapped[accessory] then
					return
				end
				local _, model = resolve(accessory.Name)
				if not model then
					return
				end
				local handle = accessory:FindFirstChild("Handle")
				local source = models and models:FindFirstChild(model)
				local sourceHandle = source and source:FindFirstChild("Handle")
				if not handle or not handle:IsA("BasePart") or not sourceHandle or not sourceHandle:IsA("BasePart") then
					return
				end
				local grip = handle:FindFirstChild("RightGripAttachment")
				local sourceGrip = sourceHandle:FindFirstChild("RightGripAttachment")
				local parts = {}
				swapped[accessory] = { model = model, parts = parts, size = handle.Size, grip = grip and grip:IsA("Attachment") and grip.CFrame or nil }
				accessory.Destroying:Once(function()
					swapped[accessory] = nil
				end)
				for _, child in ipairs(handle:GetChildren()) do
					if child:IsA("BasePart") and child:GetAttribute("SkinHidden") == nil then
						child:SetAttribute("SkinHidden", child.Transparency)
						child.Transparency = 1
					end
				end
				if handle:IsA("MeshPart") and sourceHandle:IsA("MeshPart") then
					pcall(handle.ApplyMesh, handle, sourceHandle)
				end
				handle.Size = sourceHandle.Size
				if grip and grip:IsA("Attachment") and sourceGrip and sourceGrip:IsA("Attachment") then
					grip.CFrame = sourceGrip.CFrame
				end
				local here, there = handle.CFrame, sourceHandle.CFrame:Inverse()
				for _, child in ipairs(sourceHandle:GetChildren()) do
					if child:IsA("BasePart") then
						local copy = child:Clone()
						copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.Massless = false, false, false, true
						copy.CFrame = here * (there * child.CFrame)
						copy.Parent = handle
						local weld = Instance.new("WeldConstraint")
						weld.Part0, weld.Part1 = handle, copy
						weld.Parent = copy
						table.insert(parts, copy)
					end
				end
			end
			local function restoreModel(accessory)
				local record = swapped[accessory]
				if not record then
					return
				end
				swapped[accessory] = nil
				for _, part in ipairs(record.parts) do
					part:Destroy()
				end
				local handle = accessory:FindFirstChild("Handle")
				if not handle or not handle:IsA("BasePart") then
					return
				end
				for _, child in ipairs(handle:GetChildren()) do
					local hidden = child:GetAttribute("SkinHidden")
					if hidden then
						child.Transparency = hidden
						child:SetAttribute("SkinHidden", nil)
					end
				end
				local source = models and models:FindFirstChild(accessory.Name)
				local sourceHandle = source and source:FindFirstChild("Handle")
				if sourceHandle and handle:IsA("MeshPart") and sourceHandle:IsA("MeshPart") then
					pcall(handle.ApplyMesh, handle, sourceHandle)
				end
				handle.Size = record.size
				local grip = handle:FindFirstChild("RightGripAttachment")
				if grip and grip:IsA("Attachment") and record.grip then
					grip.CFrame = record.grip
				end
			end
			local function applySounds()
				local items = Game.items()
				for itemType in pairs(data.byItem) do
					local item = items[itemType]
					if item and item.sword then
						local skin = resolve(itemType)
						local okMeta, meta = pcall(data.metaOf, skin)
						local sword = skin and okMeta and meta and meta.sword
						if sword and (sword.swingSounds or sword.hitSounds) then
							sounds[itemType] = sounds[itemType] or { swing = item.sword.swingSounds, hit = item.sword.hitSounds }
							item.sword.swingSounds = sword.swingSounds or sounds[itemType].swing
							item.sword.hitSounds = sword.hitSounds or sounds[itemType].hit
						elseif sounds[itemType] then
							item.sword.swingSounds, item.sword.hitSounds = sounds[itemType].swing, sounds[itemType].hit
							sounds[itemType] = nil
						end
					end
				end
			end
			local function applySkins(force)
				local inventory = inventoryState()
				local held = inventory.hand
				local heldSkin = held and held.itemSkin or ""
				local changed = force == true
				table.clear(restored)
				for _, item in pairs(inventory.items or {}) do
					if setEntry(item, (resolve(item.itemType)), false) then
						changed = true
					end
				end
				if held and setEntry(held, (resolve(held.itemType)), true) then
					changed = true
				end
				for tool in pairs(restored) do
					before[tool] = nil
				end
				local heldType = held and held.itemType
				if changed or heldType ~= lastHand then
					local redraw = heldType ~= lastHand or (held and held.itemSkin or "") ~= heldSkin
					lastHand = heldType
					local viewmodel = Game.controller("InventoryViewmodelController")
					if redraw and viewmodel and type(viewmodel.handleStore) == "function" then
						pcall(viewmodel.handleStore, viewmodel, Game.store():getState())
						setthreadidentity(8)
						BW.state.skinRedraws = (BW.state.skinRedraws or 0) + 1
					end
					local character = me.Character
					for _, child in ipairs(character and character:GetChildren() or {}) do
						if child:IsA("Accessory") then
							local _, model = resolve(child.Name)
							if swapped[child] and swapped[child].model ~= model then
								restoreModel(child)
							end
							applyModel(child)
						end
					end
				end
			end
			undo(function()
				restoring = true
				pcall(applySounds)
				pcall(applySkins, true)
				for accessory in pairs(swapped) do
					restoreModel(accessory)
				end
				for tool, old in pairs(before) do
					if tool.Parent and tool:GetAttribute("ItemSkin") ~= old.value then
						tool:SetAttribute("ItemSkin", old.value)
					end
				end
				table.clear(before)
				restoring = false
			end)
			pcall(function()
				BW.onDamage(undo, function(victim, _, damageType, _, fromEntity)
					if fromEntity ~= me.Character or damageType ~= 0 then
						return
					end
					local tool, _, kind = hand()
					local skin = kind == "sword" and tool and before[tool] and tool:GetAttribute("ItemSkin")
					if not skin then
						return
					end
					local okMeta, meta = pcall(data.metaOf, skin)
					local list = okMeta and meta and meta.sword and meta.sword.hitSounds
					if not list or #list == 0 then
						return
					end
					local core = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out)
					setthreadidentity(2)
					core.AudioManager:playAudio(list[math.random(1, #list)], { position = victim and victim.PrimaryPart and victim.PrimaryPart.Position or nil })
					setthreadidentity(8)
				end)
			end)
			task.spawn(function()
				local lastChoices
				while entry.on and B.alive do
					local parts = {}
					for _, family in ipairs(data.order) do
						table.insert(parts, tostring(Config[data.keys[family]]))
					end
					local choices = table.concat(parts, "|")
					local fresh = choices ~= lastChoices
					lastChoices = choices
					local ok, problem = pcall(function()
						if fresh then
							applySounds()
						end
						applySkins(fresh)
					end)
					setthreadidentity(8)
					if not ok then
						B.errors.SkinChanger = tostring(problem)
					end
					task.wait(0.25)
				end
			end)
		end)
	end

	-- ── Render: KitSkinChanger ──
	-- Ported from CatVape 19f6dfc67b on 2026-12-19: the kit-skin list (Kit / Kit skin dropdowns, the skin last
	-- picked per kit) and "Kit item skins" (the skin's weapon, tool and armor item skins with their sword
	-- sounds, on your own screen). NOT built: the skin's 3D body model. The reference takes that from a model
	-- pack on its own server, or copies it from another player wearing the skin; neither is done here.
	do
		local catalog
		function BW.kitSkinCatalog()
			if catalog ~= nil then
				return catalog or nil
			end
			local ok, result = pcall(function()
				local folder = replicatedStorage.TS.games.bedwars
				local skins = gameRequire(folder["kit-skin"]["bedwars-kit-skin-meta"]).BedwarsKitSkinMeta
				local kits = gameRequire(folder.kit["bedwars-kit-meta"]).BedwarsKitMeta
				local entries = {}
				for id, meta in pairs(skins) do
					if type(meta) == "table" and meta.kit and id ~= "default" then
						local name = meta.name or id
						if meta.variantOfSkin and meta.variantOfSkin.variantName then
							name = ("%s (%s)"):format(name, meta.variantOfSkin.variantName)
						end
						local kit = kits[meta.kit]
						table.insert(entries, { id = id, label = tostring(name), kit = meta.kit, kitName = tostring(kit and kit.name or meta.kit), meta = meta })
					end
				end
				table.sort(entries, function(a, b)
					if a.label ~= b.label then
						return a.label < b.label
					end
					return tostring(a.id) < tostring(b.id)
				end)
				local data = { kits = {}, all = { "None" }, byKit = {}, byLabel = {}, shown = { "None" } }
				for _, item in ipairs(entries) do
					if data.byLabel[item.label] then
						item.label = ("%s [%s]"):format(item.label, tostring(item.id))
					end
					data.byLabel[item.label] = item
					table.insert(data.all, item.label)
					if not data.byKit[item.kitName] then
						data.byKit[item.kitName] = {}
						table.insert(data.kits, item.kitName)
					end
					table.insert(data.byKit[item.kitName], item.label)
				end
				table.sort(data.kits)
				table.insert(data.kits, 1, "All")
				for _, list in pairs(data.byKit) do
					table.sort(list)
					table.insert(list, 1, "None")
				end
				return data
			end)
			setthreadidentity(8)
			catalog = ok and result or false
			if not ok then
				log("KitSkinChanger: the game's kit skin list could not be read (" .. tostring(result) .. ")")
			end
			return catalog or nil
		end
		--- Keeps the "Kit skin" list in step with the "Kit" choice, and remembers the skin picked per kit.
		function BW.kitSkinSync()
			local data = BW.kitSkinCatalog()
			if not data then
				return
			end
			local kit = tostring(Config.BwKitSkinChangerKit or "All")
			local wanted = kit == "All" and data.all or (data.byKit[kit] or { "None" })
			local remembered = {}
			pcall(function()
				remembered = game:GetService("HttpService"):JSONDecode(Config.BwKitSkinChangerChoices or "{}")
			end)
			if data.shownFor ~= kit then
				data.shownFor = kit
				table.clear(data.shown)
				for _, name in ipairs(wanted) do
					table.insert(data.shown, name)
				end
				local last = remembered[kit]
				if last and table.find(data.shown, last) and Config.BwKitSkinChangerKitSkin ~= last then
					Config.BwKitSkinChangerKitSkin = last
				end
			end
			local picked = data.byLabel[Config.BwKitSkinChangerKitSkin]
			local changed = false
			if picked and remembered[picked.kitName] ~= picked.label then
				remembered[picked.kitName], changed = picked.label, true
			elseif not picked and kit ~= "All" and remembered[kit] ~= nil then
				remembered[kit], changed = nil, true
			end
			if changed then
				Config.BwKitSkinChangerChoices = game:GetService("HttpService"):JSONEncode(remembered)
			end
		end

		feature("BwKitSkinChanger", "KitSkinChanger", function(undo, entry)
			local data = assert(BW.kitSkinCatalog(), "the game's kit skins are not loaded here")
			local metaOf = gameRequire(replicatedStorage.TS.games.bedwars["item-skin"]["item-skin-meta"]).getItemSkinMeta
			setthreadidentity(8)
			local toolBefore, entryBefore, sounds, finished = {}, {}, {}, {}
			local mapping, mappedFor = {}, nil
			local function buildMapping(skin)
				local map = {}
				for _, itemSkin in pairs(skin and type(skin.meta.itemSkins) == "table" and skin.meta.itemSkins or {}) do
					local ok, meta = pcall(metaOf, itemSkin)
					if ok and meta and meta.itemType then
						map[meta.itemType] = itemSkin
					end
				end
				return map
			end
			local function syncEntry(item, skin)
				if type(item) ~= "table" then
					return false
				end
				local tool = typeof(item.tool) == "Instance" and item.tool or nil
				if skin then
					if tool then
						local now = tool:GetAttribute("ItemSkin")
						-- false stands for "had none" (written out: `x == nil and false or x` gives nil again)
						if toolBefore[tool] == nil then
							if now == nil then
								toolBefore[tool] = false
							else
								toolBefore[tool] = now
							end
						end
						if entryBefore[tool] == nil then
							if item.itemSkin == nil then
								entryBefore[tool] = false
							else
								entryBefore[tool] = item.itemSkin
							end
						end
						if now ~= skin then
							tool:SetAttribute("ItemSkin", skin)
						end
					end
					if item.itemSkin ~= skin then
						item.itemSkin = skin
						return true
					end
				elseif tool and entryBefore[tool] ~= nil then
					local attribute, stored = toolBefore[tool], entryBefore[tool]
					-- the records are dropped after the whole pass: the hand entry is a second table for the same tool
					finished[tool] = true
					pcall(function()
						-- (a direct call: handing SetAttribute to pcall drops the trailing nil that clears the attribute)
						if attribute ~= false then
							tool:SetAttribute("ItemSkin", attribute)
						else
							tool:SetAttribute("ItemSkin", nil)
						end
					end)
					local back = stored ~= false and stored or nil
					if item.itemSkin ~= back then
						item.itemSkin = back
						return true
					end
				end
				return false
			end
			local function setSounds(map)
				local items = Game.items()
				for itemType, record in pairs(sounds) do
					if not map[itemType] and items[itemType] and items[itemType].sword then
						items[itemType].sword.swingSounds, items[itemType].sword.hitSounds = record.swing, record.hit
						sounds[itemType] = nil
					end
				end
				for itemType, itemSkin in pairs(map) do
					local item = items[itemType]
					local ok, meta = pcall(metaOf, itemSkin)
					local sword = ok and meta and meta.sword
					if item and item.sword and sword and (sword.swingSounds or sword.hitSounds) then
						sounds[itemType] = sounds[itemType] or { swing = item.sword.swingSounds, hit = item.sword.hitSounds }
						item.sword.swingSounds = sword.swingSounds or sounds[itemType].swing
						item.sword.hitSounds = sword.hitSounds or sounds[itemType].hit
					end
				end
			end
			local function redraw()
				local viewmodel = Game.controller("InventoryViewmodelController")
				if viewmodel and type(viewmodel.handleStore) == "function" then
					pcall(viewmodel.handleStore, viewmodel, Game.store():getState())
					setthreadidentity(8)
					BW.state.kitSkinRedraws = (BW.state.kitSkinRedraws or 0) + 1
				end
			end
			local function apply(map)
				local inventory = inventoryState()
				local changed = false
				for _, item in pairs(inventory.items or {}) do
					if syncEntry(item, map[item.itemType]) then
						changed = true
					end
				end
				if inventory.hand and syncEntry(inventory.hand, map[inventory.hand.itemType]) then
					changed = true
				end
				for tool in pairs(finished) do
					toolBefore[tool], entryBefore[tool] = nil, nil
				end
				table.clear(finished)
				local character = me.Character
				for _, slot in ipairs({ "InventoryFolder", "HandInvItem" }) do
					local value = character and character:FindFirstChild(slot)
					local target = value and value:IsA("ObjectValue") and value.Value
					for _, tool in ipairs(target and (slot == "InventoryFolder" and target:GetChildren() or { target }) or {}) do
						local skin = map[tool.Name]
						if skin then
							if toolBefore[tool] == nil then
								local now = tool:GetAttribute("ItemSkin")
								if now == nil then
									toolBefore[tool] = false
								else
									toolBefore[tool] = now
								end
							end
							if tool:GetAttribute("ItemSkin") ~= skin then
								tool:SetAttribute("ItemSkin", skin)
							end
						end
					end
				end
				if changed then
					redraw()
				end
				return changed
			end
			undo(function()
				setSounds({})
				pcall(apply, {})
				for tool, attribute in pairs(toolBefore) do
					if tool.Parent then
						pcall(function()
						-- (a direct call: handing SetAttribute to pcall drops the trailing nil that clears the attribute)
						if attribute ~= false then
							tool:SetAttribute("ItemSkin", attribute)
						else
							tool:SetAttribute("ItemSkin", nil)
						end
					end)
					end
				end
				table.clear(toolBefore)
				table.clear(entryBefore)
				redraw()
			end)
			pcall(function()
				BW.onDamage(undo, function(victim, _, damageType, _, fromEntity)
					if fromEntity ~= me.Character or damageType ~= 0 or not Config.BwKitSkinChangerKitItemSkins then
						return
					end
					local tool, _, kind = hand()
					local skin = kind == "sword" and tool and toolBefore[tool] ~= nil and tool:GetAttribute("ItemSkin")
					if not skin then
						return
					end
					local ok, meta = pcall(metaOf, skin)
					local list = ok and meta and meta.sword and meta.sword.hitSounds
					if not list or #list == 0 then
						return
					end
					local core = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out)
					setthreadidentity(2)
					core.AudioManager:playAudio(list[math.random(1, #list)], { position = victim and victim.PrimaryPart and victim.PrimaryPart.Position or nil })
					setthreadidentity(8)
				end)
			end)
			task.spawn(function()
				while entry.on and B.alive do
					local ok, problem = pcall(function()
						BW.kitSkinSync()
						local skin = data.byLabel[Config.BwKitSkinChangerKitSkin]
						local key = tostring(skin and skin.id) .. "|" .. tostring(Config.BwKitSkinChangerKitItemSkins)
						if key ~= mappedFor then
							mappedFor = key
							mapping = (skin and Config.BwKitSkinChangerKitItemSkins ~= false) and buildMapping(skin) or {}
							setSounds(mapping)
							BW.state.kitSkin = skin and (skin.label .. ": " .. tostring((function()
								local count = 0
								for _ in pairs(mapping) do
									count += 1
								end
								return count
							end)()) .. " item skins") or "none"
						end
						apply(mapping)
					end)
					setthreadidentity(8)
					if not ok then
						B.errors.KitSkinChanger = tostring(problem)
					end
					task.wait(0.25)
				end
			end)
		end)
	end

	-- ── Legit: ViewModel, MotionBlur, BedBreakEffect, WinEffect, FFlagEditor ──
	-- ViewModel: moves / resizes / turns your first-person hand. Offsets are attributes the game's viewmodel
	-- script reads (ConstantManager_*_OFFSET); size and rotation are applied to the Viewmodel in the camera.
	feature("BwViewModel", "ViewModel", function(undo, entry)
		local script = me.PlayerScripts.TS.controllers.global.viewmodel["viewmodel-controller"]
		local wristBefore, applied
		local glow = {}
		undo(function()
			for _, light in pairs(glow) do
				light:Destroy()
			end
		end)
		--- Visuals: a Highlight on the item in the first-person hand.
		local function visuals(model)
			local live = {}
			if Config.BwViewModelVisuals and model then
				for _, accessory in ipairs(model:GetDescendants()) do
					local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
					if handle then
						live[handle] = true
						local light = glow[handle]
						if not light then
							light = Instance.new("Highlight")
							light.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							light.Parent = handle
							glow[handle] = light
						end
						light.FillColor = Color3.fromHSV(tonumber(Config.BwViewModelFillHue) or 0, tonumber(Config.BwViewModelFillSat) or 0, tonumber(Config.BwViewModelFillVal) or 1)
						light.FillTransparency = tonumber(Config.BwViewModelFillAlpha) or 0.5
						light.OutlineColor = Color3.fromHSV(tonumber(Config.BwViewModelOutlineHue) or 0, tonumber(Config.BwViewModelOutlineSat) or 0, tonumber(Config.BwViewModelOutlineVal) or 1)
						light.OutlineTransparency = 0
					end
				end
			end
			BW.state.viewModelGlow = 0
			for handle, light in pairs(glow) do
				if not live[handle] then
					light:Destroy()
					glow[handle] = nil
				else
					BW.state.viewModelGlow += 1
				end
			end
		end
		local function apply()
			script:SetAttribute("ConstantManager_DEPTH_OFFSET", -(tonumber(Config.BwViewModelDepth) or 0.8))
			script:SetAttribute("ConstantManager_HORIZONTAL_OFFSET", tonumber(Config.BwViewModelHorizontal) or 0.8)
			script:SetAttribute("ConstantManager_VERTICAL_OFFSET", tonumber(Config.BwViewModelVertical) or -0.2)
			local model = workspace.CurrentCamera and workspace.CurrentCamera:FindFirstChild("Viewmodel")
			visuals(model)
			local hand = model and model:FindFirstChild("RightHand")
			local wrist = hand and hand:FindFirstChild("RightWrist")
			if model and wrist and wrist:IsA("Motor6D") then
				if applied ~= model then
					applied, wristBefore = model, wrist.C1
				end
				local size = tonumber(Config.BwViewModelSize) or 1
				if math.abs(model:GetScale() - size) > 0.001 then
					model:ScaleTo(size)
				end
				wrist.C1 = wristBefore * CFrame.Angles(math.rad(tonumber(Config.BwViewModelRotX) or 0), math.rad(tonumber(Config.BwViewModelRotY) or 0), math.rad(tonumber(Config.BwViewModelRotZ) or 0))
				BW.state.viewModelApplied = true
			end
		end
		local alive = true
		task.spawn(function()
			while alive and entry.on do
				pcall(apply)
				task.wait(0.25)
			end
		end)
		local controller = Game.controller("ViewmodelController")
		if Config.BwViewModelNoBob and type(controller) == "table" and type(controller.playAnimation) == "function" then
			local walk
			pcall(function()
				walk = gameRequire(replicatedStorage.TS.animation["animation-type"]).AnimationType.FP_WALK
			end)
			if walk ~= nil then
				swap(undo, controller, "playAnimation", function(original)
					return function(self, animation, ...)
						if entry.on and animation == walk then
							return
						end
						return original(self, animation, ...)
					end
				end)
			end
		end
		undo(function()
			alive = false
			for _, name in ipairs({ "ConstantManager_DEPTH_OFFSET", "ConstantManager_HORIZONTAL_OFFSET", "ConstantManager_VERTICAL_OFFSET" }) do
				script:SetAttribute(name, 0)
			end
			if applied and applied.Parent then
				applied:ScaleTo(1)
				local hand = applied:FindFirstChild("RightHand")
				local wrist = hand and hand:FindFirstChild("RightWrist")
				if wrist and wristBefore then
					wrist.C1 = wristBefore
				end
			end
			BW.state.viewModelApplied = false
		end)
	end)

	-- MotionBlur: a blur that grows with how fast you turn the camera (and optionally how fast you move).
	feature("BwMotionBlur", "MotionBlur", function(undo, entry)
		local blur = Instance.new("BlurEffect")
		blur.Name = "BwMotionBlur"
		blur.Size = 0
		blur.Parent = game:GetService("Lighting")
		undo(blur)
		local lastLook, lastSpot, current = nil, nil, 0
		undo(runService.RenderStepped:Connect(function(delta)
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			local look, spot = camera.CFrame.LookVector, camera.CFrame.Position
			if not lastLook then
				lastLook, lastSpot = look, spot
				return
			end
			local step = math.clamp(delta, 0.001, 0.1)
			local strength = tonumber(Config.BwMotionBlurStrength) or 3
			local scale = strength >= 3 and 1 + (strength - 3) * (3 / 7) or strength / 3
			local turn = (look - lastLook).Magnitude * (math.deg(1) / 240) / step / camera.FieldOfView * camera.ViewportSize.Y * scale
			local move = (tonumber(Config.BwMotionBlurMove) or 0) > 0 and (spot - lastSpot).Magnitude / step * (tonumber(Config.BwMotionBlurMove) or 0) * 0.002 or 0
			local wanted = math.clamp(turn * 0.63 + move, 0, tonumber(Config.BwMotionBlurMax) or 14)
			lastLook, lastSpot = look, spot
			current += (wanted - current) * (1 - math.exp(-(tonumber(Config.BwMotionBlurSmooth) or 100) * delta))
			blur.Size = current < 0.05 and 0 or current
			BW.state.motionBlurPeak = math.max(BW.state.motionBlurPeak or 0, blur.Size)
		end))
	end)

	-- BedBreakEffect: when a bed breaks, the bed-break effect you picked is played on your screen (the game's
	-- own BedBreakEffectTriggered handler is fired with your effect).
	feature("BwBedBreakEffect", "BedBreakEffect", function(undo, entry)
		if type(firesignal) ~= "function" then
			error("this executor can't trigger the game's bed break effect")
		end
		local metas = gameRequire(replicatedStorage.TS.locker["bed-break-effect"]["bed-break-effect-meta"]).BedBreakEffectMeta
		local function chosen()
			local wanted = tostring(Config.BwBedBreakEffectName or ""):lower()
			local first
			for id, meta in pairs(metas) do
				first = first or id
				if tostring(meta.name):lower() == wanted or tostring(id):lower() == wanted then
					return id
				end
			end
			return first
		end
		BW.state.bedBreakEffect = tostring(chosen())
		local client = Game.remotes()
		local connection
		task.spawn(function()
			local ok, remote = pcall(function()
				return client:WaitFor("BedwarsBedBreak"):expect()
			end)
			setthreadidentity(8)
			if not ok or not entry.on then
				return
			end
			connection = remote:Connect(function(data)
				local trigger = client:Get("BedBreakEffectTriggered")
				local instance = trigger and trigger.instance or (trigger and trigger.Remote and trigger.Remote.instance)
				if not instance or not data.brokenBedTeam then
					return
				end
				local spot = data.bedBlockPosition * 3
				pcall(firesignal, instance.OnClientEvent, { player = data.player, cframe = CFrame.new(spot), effectType = chosen(), teamId = data.brokenBedTeam.id, centerBedPosition = spot })
				BW.state.bedBreakPlayed = (BW.state.bedBreakPlayed or 0) + 1
			end)
		end)
		undo(function()
			if connection then
				pcall(function()
					connection:Disconnect()
				end)
			end
		end)
	end)

	-- WinEffect: at the end of a match the win effect you picked is played on your screen (the game's own
	-- WinEffectTriggered handlers are called with it).
	feature("BwWinEffect", "WinEffect", function(undo, entry)
		local metas = gameRequire(replicatedStorage.TS.locker["win-effect"]["win-effect-meta"]).WinEffectMeta
		local function chosen()
			local wanted = tostring(Config.BwWinEffectName or ""):lower()
			local first
			for id, meta in pairs(metas) do
				first = first or id
				if tostring(meta.name):lower() == wanted or tostring(id):lower() == wanted then
					return id
				end
			end
			return first
		end
		BW.state.winEffect = tostring(chosen())
		local function play()
			local trigger = Game.remotes():Get("WinEffectTriggered")
			local instance = trigger and (trigger.instance or (trigger.Remote and trigger.Remote.instance))
			if not instance then
				return false
			end
			for _, connection in ipairs(getconnections(instance.OnClientEvent)) do
				if type(connection.Function) == "function" then
					task.spawn(pcall, connection.Function, { winEffectType = chosen(), winningPlayer = me })
				end
			end
			setthreadidentity(8)
			BW.state.winEffectPlayed = (BW.state.winEffectPlayed or 0) + 1
			return true
		end
		BW.winEffectTest = play
		undo(function()
			BW.winEffectTest = nil
		end)
		task.spawn(function()
			local last
			while entry.on and B.alive do
				local _, _, state = inventoryState()
				local now = state.Game and state.Game.matchState
				if now == 2 and last ~= 2 and last ~= nil then
					pcall(play)
				end
				last = now
				task.wait(0.25)
			end
		end)
	end)

	-- FFlagEditor: applies the Roblox flags listed in the setting BwFFlags ("Name=Value, Name=Value") and in
	-- the file BedWars/fflags.json. They take effect in the next game you join; restart Roblox to drop them.
	feature("BwFFlagEditor", "FFlagEditor", function(undo, entry)
		if type(setfflag) ~= "function" then
			error("this executor can't set fflags")
		end
		local prefixes = { "DFFlag", "DFInt", "DFLog", "DFString", "SFFlag", "FFlag", "FInt", "FLog", "FString" }
		local pairsToSet = {}
		for text in tostring(Config.BwFFlags or ""):gmatch("[^,]+") do
			local name, value = text:match("^%s*(.-)%s*=%s*(.-)%s*$")
			if name and name ~= "" and value ~= "" then
				pairsToSet[name] = value
			end
		end
		pcall(function()
			if isfile("BedWars/fflags.json") then
				for name, value in pairs(game:GetService("HttpService"):JSONDecode(readfile("BedWars/fflags.json"))) do
					pairsToSet[tostring(name)] = tostring(value)
				end
			end
		end)
		local applied = 0
		for name, value in pairs(pairsToSet) do
			for _, prefix in ipairs(prefixes) do
				if name:sub(1, #prefix) == prefix then
					name = name:sub(#prefix + 1)
					break
				end
			end
			if pcall(setfflag, name, value) then
				applied += 1
			end
		end
		BW.state.fflagsApplied = applied
		if applied > 0 then
			toast("FFlagEditor", ("Applied %d fflag%s, join a new game for them to take effect"):format(applied, applied == 1 and "" or "s"), 12)
		end
	end)

	-- ── Combat: SilentAim · Utility: AutoPearlAggro ──
	-- SilentAim: like ProjectileAimbot it turns the launch the game works out
	-- (ProjectileController:calculateImportantLaunchValues) toward an enemy, with its own choices: who is
	-- picked, body part, hit chance, headshot chance, how much of the target's movement is led, a blacklist.
	feature("BwSilentAim", "SilentAim", function(undo, entry)
		local controller = assert(Game.controller("ProjectileController"), "no ProjectileController")
		-- Server side only: one __namecall hook for the session (it cannot be taken off again cleanly), with a
		-- handler slot this module fills while it is on. The handler rewrites the launch velocity (6th value)
		-- of the ProjectileFire call whose start point (4th value) matches a shot recorded below.
		local pending, serverSide = {}, false
		if Config.BwSilentAimServerSideOnly then
			local slot = getgenv().PotentSilentAimHook
			if not slot and type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
				slot = {}
				local original
				local function raw(self, ...)
					if slot.handler and getnamecallmethod() == "InvokeServer" then
						return slot.handler(original, self, ...)
					end
					return original(self, ...)
				end
				local ok, old = pcall(hookmetamethod, game, "__namecall", type(newcclosure) == "function" and newcclosure(raw) or raw)
				if ok and type(old) == "function" then
					original = old
					getgenv().PotentSilentAimHook = slot
				else
					slot = nil
				end
			end
			if slot then
				serverSide = true
				local function handler(original, remote, ...)
					if entry.on and Config.BwSilentAimServerSideOnly and next(pending) ~= nil and typeof(remote) == "Instance" and remote.Name == "ProjectileFire" then
						local args = table.pack(...)
						local shot = typeof(args[4]) == "Vector3" and pending[args[4]] or nil
						if shot then
							pending[args[4]] = nil
							if os.clock() <= shot.expires then
								args[6] = shot.velocity
								return original(remote, table.unpack(args, 1, args.n))
							end
						end
					end
					return original(remote, ...)
				end
				slot.handler = handler
				undo(function()
					if slot.handler == handler then
						slot.handler = nil
					end
				end)
			else
				toast("SilentAim", "Namecall hook failed, falling back to normal aiming", 8)
			end
		end
		local function adjust(values, info)
				if not entry.on or type(values) ~= "table" or typeof(values.initialVelocity) ~= "Vector3" or typeof(values.positionFrom) ~= "Vector3" then
					return values
				end
				local projectile = type(info) == "table" and tostring(info.projectile or info.projectileType or "") or ""
				for name in tostring(Config.BwSilentAimBlacklist or "telepearl"):gmatch("[^,%s]+") do
					if projectile ~= "" and projectile:find(name, 1, true) then
						return values
					end
				end
				local heldNow = hand()
				if not shotAllowed("BwSilentAim", projectile, heldNow and heldNow.Name) then
					return values
				end
				if math.random(1, 100) > between("BwSilentAimHitLow", "BwSilentAimHitHigh") then
					return values
				end
				local camera = workspace.CurrentCamera
				local mouse = inputService:GetMouseLocation()
				if mouse.X < 0 then
					mouse = camera.ViewportSize / 2
				end
				local fov = tonumber(Config.BwSilentAimFov) or 1000
				local best, bestScore
				for _, target in ipairs(BW.kitTargets("BwSilentAim", tonumber(Config.BwSilentAimRange) or 1000)) do
					if Config.BwSilentAimMilo and disguised(target.player) then
						continue
					end
					local point, visible = camera:WorldToViewportPoint(target.part.Position)
					local gap = (Vector2.new(point.X, point.Y) - mouse).Magnitude
					if fov >= 1000 or (visible and gap <= fov) then
						local score = Config.BwSilentAimMode == "Mouse" and gap or (target.part.Position - values.positionFrom).Magnitude
						if not bestScore or score < bestScore then
							best, bestScore = target, score
						end
					end
				end
				if not best then
					return values
				end
				local part = best.part
				local wanted = Config.BwSilentAimPart
				if math.random(1, 100) <= between("BwSilentAimHeadLow", "BwSilentAimHeadHigh") then
					wanted = "Head"
				end
				local heldNow = hand()
				part = BW.partOf(best, wanted or "Root", heldNow and heldNow.Name)
				local speed = values.initialVelocity.Magnitude
				local moving = best.part.AssemblyLinearVelocity
				local lead = Vector3.new(moving.X, 0, moving.Z) * (tonumber(Config.BwSilentAimLeadH) or 1) + Vector3.new(0, moving.Y, 0) * (tonumber(Config.BwSilentAimLeadV) or 1)
				local direction = ballistic(values.positionFrom, part.Position, lead, speed, values.gravitationalAcceleration or 196.2)
				if direction then
					values.initialVelocity = direction * speed
				end
				return values
		end
		swap(undo, controller, "calculateImportantLaunchValues", function(original)
			return function(self, info, ...)
				if Config.BwSilentAimServerSideOnly and serverSide then
					-- server side only: what you see keeps flying where you aimed
					return original(self, info, ...)
				end
				return adjust(original(self, info, ...), info)
			end
		end)
		-- Show FOV: a ring around the mouse the size of the FOV setting
		if Drawing and Drawing.new then
			local ring = Drawing.new("Circle")
			ring.NumSides = 64
			undo(function()
				pcall(function()
					ring:Remove()
				end)
			end)
			undo(runService.RenderStepped:Connect(function()
				local show = Config.BwSilentAimShowFOV and true or false
				ring.Visible = show
				if show then
					ring.Position = inputService:GetMouseLocation()
					ring.Radius = tonumber(Config.BwSilentAimFov) or 100
					ring.Color = Color3.fromHSV(tonumber(Config.BwSilentAimFOVColorHue) or 0, tonumber(Config.BwSilentAimFOVColorSat) or 0, tonumber(Config.BwSilentAimFOVColorVal) or 1)
					ring.Thickness = tonumber(Config.BwSilentAimFOVThickness) or 1
					ring.Filled = Config.BwSilentAimFOVFilled and true or false
					ring.Transparency = math.clamp(tonumber(Config.BwSilentAimFOVColorAlpha) or 1, 0.05, 1) * (Config.BwSilentAimFOVFilled and 0.35 or 1)
				end
			end))
		end
		-- the shot itself leaves through launchProjectileWithValues(values, tool, source, ammo): the values are turned there
		-- too, because the aim line's numbers are not always the ones the shot uses
		if type(controller.launchProjectileWithValues) == "function" then
			swap(undo, controller, "launchProjectileWithValues", function(original)
				return function(self, values, ...)
					if entry.on and type(values) == "table" then
						local before = values.initialVelocity
						if Config.BwSilentAimServerSideOnly and serverSide then
							-- the shot on your screen is left alone; the turned velocity is kept for the call to the
							-- server, matched there by the shot's start point (valid for one second)
							local copy = table.clone(values)
							adjust(copy, { projectile = select(3, ...) })
							if typeof(before) == "Vector3" and copy.initialVelocity ~= before and typeof(values.positionFrom) == "Vector3" then
								table.clear(pending)
								pending[values.positionFrom] = { velocity = copy.initialVelocity, expires = os.clock() + 1 }
								BW.state.silentShots = (BW.state.silentShots or 0) + 1
								BW.state.silentServerShots = (BW.state.silentServerShots or 0) + 1
							end
							return original(self, values, ...)
						end
						adjust(values, { projectile = select(3, ...) })
						if typeof(before) == "Vector3" and (values.initialVelocity - before).Magnitude > 0.01 then
							BW.state.silentShots = (BW.state.silentShots or 0) + 1
						end
					end
					return original(self, values, ...)
				end
			end)
		end
	end)

	-- AutoPearlAggro: the moment an enemy throws a pearl, mine is thrown at the spot theirs will land on
	-- (their launch comes in on ProjectileLaunchClient; the landing spot is the arc followed until it hits).
	feature("BwPearlAggro", "AutoPearlAggro", function(undo, entry)
		local nextAt = 0
		local function landing(origin, velocity, gravity)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { me.Character }
			local last = origin
			for step = 1, 80 do
				local time = step * 0.05
				local point = origin + velocity * time - Vector3.new(0, 0.5 * gravity * time * time, 0)
				local hit = workspace:Raycast(last, point - last, params)
				if hit then
					return hit.Position
				end
				last = point
			end
			return nil
		end
		local function follow(data)
			local character, root = body()
			if not root or type(data) ~= "table" or data.projectileType ~= "telepearl" or os.clock() < nextAt then
				return
			end
			local shooter = data.shooter
			local owner = typeof(shooter) == "Instance" and (shooter:IsA("Player") and shooter or players:GetPlayerFromCharacter(shooter))
			if not owner or owner == me or team(owner) == team(me) then
				return
			end
			local origin, velocity = data.positionFrom or data.origin, data.initialVelocity or data.launchVelocity
			if typeof(origin) ~= "Vector3" or typeof(velocity) ~= "Vector3" then
				return
			end
			local pearl = carried("telepearl")
			local held = hand()
			if not pearl or not pearl.tool or (Config.BwPearlAggroHeld and (not held or held.Name ~= "telepearl")) then
				return
			end
			if Config.BwPearlAggroCheck then
				for _, child in ipairs(workspace:GetChildren()) do
					if child.Name == "telepearl" and child:GetAttribute("ProjectileShooter") == me.UserId then
						return
					end
				end
			end
			if (tonumber(Config.BwPearlAggroHealth) or 0) > 0 and (character:GetAttribute("Health") or 0) < (tonumber(Config.BwPearlAggroHealth) or 0) then
				return
			end
			local meta = Game.projectileMeta().telepearl
			local gravity = meta.gravitationalAcceleration or 196.2
			local spot = landing(origin, velocity, gravity)
			if not spot then
				return
			end
			local away = (spot - root.Position).Magnitude
			-- Not into the void, not further than the limit, not closer to me than the thrower stood.
			if away > (tonumber(Config.BwPearlAggroLimit) or 150) or away < 12 or away < (origin - root.Position).Magnitude then
				return
			end
			local speed = meta.launchVelocity * (Config.BwPearlAggroFast and 2 or 1)
			local direction = ballistic(root.Position, spot, Vector3.zero, speed, gravity)
			if not direction then
				return
			end
			nextAt = os.clock() + (tonumber(Config.BwPearlAggroCooldown) or 1)
			local client = Game.remotes()
			if Config.BwPearlAggroLegit then
				selectOnHotbar(pearl.tool)
			end
			local ok, result = pcall(function()
				if held ~= pearl.tool then
					client:Get("SetInvItem"):CallServerAsync({ hand = pearl.tool }):await()
				end
				return client:Get("ProjectileFire"):CallServer(pearl.tool, "telepearl", "telepearl", root.Position, root.Position, direction * speed, Game.idUtil().generateId(8), { shotId = Game.idUtil().generateId(8), drawDurationSec = 1 }, workspace:GetServerTimeNow() - me:GetNetworkPing() * 0.1)
			end)
			setthreadidentity(8)
			BW.state.aggroPearls = (BW.state.aggroPearls or 0) + 1
			BW.state.aggroResult = tostring(ok) .. " " .. tostring(result)
			if Config.BwPearlAggroBack and held and held.Parent then
				if Config.BwPearlAggroWait then
					pearlLanded(10)
				end
				task.wait(between("BwPearlAggroBackLow", "BwPearlAggroBackHigh"))
				if Config.BwPearlAggroLegit then
					selectOnHotbar(held)
				end
				pcall(function()
					client:Get("SetInvItem"):CallServerAsync({ hand = held })
				end)
				setthreadidentity(8)
			end
		end
		BW.pearlAggroTest = follow
		local connection
		task.spawn(function()
			local ok, remote = pcall(function()
				return Game.remotes():WaitFor("ProjectileLaunchClient"):expect()
			end)
			setthreadidentity(8)
			if ok and remote and entry.on then
				connection = remote:Connect(function(data)
					task.spawn(follow, data)
				end)
				BW.state.aggroListening = true
			end
		end)
		undo(function()
			BW.pearlAggroTest = nil
			BW.state.aggroListening = false
			if connection then
				pcall(function()
					connection:Disconnect()
				end)
			end
		end)
	end)

	-- ── Private-match host helpers (test rig; the host panel's own calls) ──
	--- Keep Inventory on Death on, team / emerald / diamond generators at `multiplier`.
	function BW.customHost(multiplier)
		local controller = Game.controller("CustomMatchController")
		local ok = pcall(function()
			controller:setToggle("KeepInventoryOnDeath", "on")
			controller:setTeamOreGenerators(multiplier or 10, me:GetAttribute("Team"))
			controller:setGlobalOreGenerators(multiplier or 10, "emerald")
			controller:setGlobalOreGenerators(multiplier or 10, "diamond")
		end)
		setthreadidentity(8)
		return ok
	end
	--- Puts me on another team (id "1".."4") without moving me: my old base then counts as an enemy's.
	function BW.customTeam(id)
		local ok = pcall(function()
			local target = Game.controller("TeamController"):getTeamById(tostring(id))
			Game.controller("CustomMatchController"):setPlayerTeam(me, target.name)
		end)
		setthreadidentity(8)
		return ok
	end

	-- ── Test driver (not a feature: used to make test conditions happen) ──
	-- USER 18 Dec 13:17: "don't wait for things to happen, make them happen ... Walk, bridge or fly to the nearest
	-- enemy and test on them." Flies (Fly + Speed switches are turned on for the trip) toward the nearest enemy
	-- and stops `gap` studs away.
	local Drive = { on = false, note = "" }
	BW.drive = Drive
	function Drive.stop()
		Drive.on = false
		BW.steer, BW.flyVertical = nil, 0
	end
	--- Flies to a point and lands there.
	function Drive.toPoint(point, seconds)
		Drive.stop()
		Drive.on = true
		local token = {}
		Drive.token = token
		Config.BwFly = true
		task.spawn(function()
			local deadline = os.clock() + (seconds or 40)
			while Drive.on and Drive.token == token and B.alive and os.clock() < deadline do
				local _, root = body()
				if not root then
					Drive.note = "I am dead"
					break
				end
				local offset = point - root.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				Drive.distance = offset.Magnitude
				if flat.Magnitude <= 3 then
					Drive.note = "arrived"
					break
				end
				BW.steer = flat.Unit
				BW.flyVertical = math.clamp((offset.Y + 5) / 8, -0.3, 0.3)
				Drive.note = "flying"
				task.wait(0.05)
			end
			if Drive.token == token then
				BW.steer, BW.flyVertical = nil, 0
				Drive.on = false
				Config.BwFly = false
			end
		end)
	end
	function Drive.toEnemy(gap, seconds)
		Drive.stop()
		Drive.on = true
		local token = {}
		Drive.token = token
		Config.BwFly = true
		task.spawn(function()
			local deadline = os.clock() + (seconds or 60)
			local locked
			while Drive.on and Drive.token == token and B.alive and os.clock() < deadline do
				-- One target for the whole trip (bw-29 re-picked the nearest every poll and zig-zagged), and a slow
				-- climb: the trip log showed the server taking the character over (a pull-back) seconds after a
				-- 50 studs/s rise, and a fall into the void while it held it.
				local list, root = targets(5000, false)
				local target
				for _, candidate in ipairs(list) do
					if candidate.model == locked then
						target = candidate
					end
				end
				target = target or pick(list, "Distance")
				locked = target and target.model
				if not root or not target then
					Drive.note = root and "no enemy alive" or "I am dead"
					break
				end
				local offset = target.part.Position - root.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				Drive.distance = offset.Magnitude
				if flat.Magnitude <= (gap or 8) then
					Drive.note = "arrived"
					BW.steer = nil
					BW.flyVertical = math.clamp((offset.Y + 1) / 4, -0.3, 0.3)
					if math.abs(offset.Y) < 4 then
						break
					end
				else
					BW.steer = flat.Unit
					BW.flyVertical = math.clamp((offset.Y + 6) / 8, -0.3, 0.3)
					Drive.note = "flying"
				end
				task.wait(0.05)
			end
			if Drive.token == token then
				BW.steer, BW.flyVertical = nil, 0
				Drive.on = false
				Config.BwFly = false
			end
		end)
	end

	-- ── Blatant: Killaura ──
	-- Attacks the chosen enemy in Attack range by itself. The hit is the same SwordHit message SilentAura sends;
	-- for a target past the sword's normal reach my reported position is moved toward it (the hit-registration
	-- step), whether or not Reach is on. The swing animation plays out to Swing range.
	feature("BwKillaura", "Killaura", function(undo, entry)
		local sword = assert(Game.controller("SwordController"), "no SwordController")
		local client = assert(Game.remotes(), "no remotes")
		undo(function()
			mark(nil)
		end)
		local tweens = game:GetService("TweenService")
		local sightParams = RaycastParams.new()
		sightParams.FilterType = Enum.RaycastFilterType.Exclude
		local function colour(prefix, hue)
			return Color3.fromHSV(tonumber(Config[prefix .. "Hue"]) or hue, tonumber(Config[prefix .. "Sat"]) or 1, 1)
		end
		--- GUI check: true while one of the game's main windows (shop, inventory ...) is open.
		local function guiOpen()
			local ok, open = pcall(function()
				local apps = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.client.controllers["app-controller"]).AppController
				local layers = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out).UILayers
				setthreadidentity(2)
				return apps:isLayerOpen(layers.MAIN) == true
			end)
			setthreadidentity(8)
			return ok and open
		end
		-- the arrow at my feet (Show aim direction) and the particles on the target
		local arrow = Instance.new("Part")
		arrow.Name, arrow.Anchored, arrow.CanCollide, arrow.CanQuery, arrow.CanTouch = "PotentAim", true, false, false, false
		arrow.Size, arrow.Material = Vector3.new(0.35, 0.1, 4), Enum.Material.Neon
		undo(arrow)
		local holder, emitter
		local function buildParticles()
			holder = Instance.new("Attachment")
			holder.Name = "PotentParticles"
			emitter = Instance.new("ParticleEmitter")
			emitter.Rate, emitter.Lifetime, emitter.Speed, emitter.SpreadAngle = 14, NumberRange.new(0.6, 1), NumberRange.new(2, 4), Vector2.new(180, 180)
			emitter.Size, emitter.LightEmission = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) }), 0.6
			emitter.Parent = holder
		end
		buildParticles()
		undo(function()
			pcall(function()
				holder:Destroy()
			end)
		end)
		local function particles(part)
			if part and Config.BwKillauraParticles then
				-- the holder dies with a target that is removed while it sits on it: a new one is made then
				local ok = pcall(function()
					do
						-- an image id of your own if the Texture box has one, otherwise Potent's own glow picture
						local wanted = tostring(Config.BwKillauraTexture or "")
						-- (the id below was the old default, an image that is not Potent's: a saved copy of it counts as "none")
						if not wanted:match("%d") or wanted:find("14736249347", 1, true) then
							wanted = UI.logo("fx_Glow") or ""
						end
						emitter.Texture = wanted
					end
					emitter.Color = ColorSequence.new(colour("BwKillauraBegin", 0), colour("BwKillauraEnd", 0.6))
					local size = (tonumber(Config.BwKillauraSize) or 0.2) * 3.5
					if emitter:GetAttribute("Size") ~= size then
						emitter:SetAttribute("Size", size)
						emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
					end
					if holder.Parent ~= part then
						holder.Parent = part
					end
				end)
				if not ok then
					buildParticles()
				end
			elseif holder.Parent then
				pcall(function()
					holder.Parent = nil
				end)
			end
		end
		--- Box animation: the marker flashes solid on a hit (Start speed) and fades back (End speed).
		local function flash()
			if not (marker and marker.Parent and Config.BwKillauraShow) then
				return
			end
			local style = Enum.EasingStyle.Quad
			pcall(function()
				style = Enum.EasingStyle[Config.BwKillauraBoxStyle or "Bounce"]
			end)
			local up = tweens:Create(marker, TweenInfo.new(math.max(tonumber(Config.BwKillauraBoxStart) or 0.9, 0) * 0.1, style), { FillTransparency = 0.1 })
			up:Play()
			up.Completed:Once(function()
				if marker and marker.Parent then
					tweens:Create(marker, TweenInfo.new(math.max(tonumber(Config.BwKillauraBoxEnd) or 1.4, 0) * 0.1, style), { FillTransparency = 0.5 }):Play()
				end
			end)
		end
		--- Is this launcher allowed for Fast Hits? Kit items each have their own switch.
		local function fastAllowed(itemType, ammo)
			if itemType:find("frost_staff", 1, true) then
				return Config.BwKillauraSophia
			elseif itemType == "mage_spellbook" or itemType == "wizard_stick" then
				return Config.BwKillauraWhim
			elseif itemType:find("ninja_chakram", 1, true) then
				local chakram = Game.controller("ChakramController")
				return Config.BwKillauraUmeko and not (chakram and chakram.chakramIsLaunched)
			elseif itemType == "lasso" then
				return Config.BwKillauraLasso
			elseif itemType:find("light_", 1, true) or itemType:find("headhunter", 1, true) or itemType:find("crossbow", 1, true) then
				return Config.BwKillauraNazar
			end
			for word in tostring(Config.BwKillauraProjectiles or "arrow,snowball"):gmatch("[^,%s]+") do
				if word == ammo then
					return true
				end
			end
			return false
		end
		local shotReady, firing = {}, false
		--- Fast Hits: one projectile at the target between sword hits, then the sword goes back in hand.
		local function fastShot(target, swordTool)
			if firing then
				return
			end
			firing = true
			local character, root = body()
			local metas = Game.projectileMeta() or {}
			local now = os.clock()
			for _, launcher in ipairs(launchers()) do
				local meta = metas[launcher.projectile]
				local itemType = launcher.item.itemType
				if root and meta and type(meta.launchVelocity) == "number" and now >= (shotReady[itemType] or 0) and fastAllowed(itemType, launcher.ammo) then
					local origin = root.Position + Vector3.new(0, 1.5, 0)
					local direction, time = ballistic(origin, target.part.Position, target.part.AssemblyLinearVelocity, meta.launchVelocity, meta.gravitationalAcceleration or 196.2)
					if direction and time <= (meta.lifetimeSec or 3) then
						shotReady[itemType] = now + (launcher.source.fireDelaySec or 0.1)
						pcall(function()
							client:Get("SetInvItem"):CallServerAsync({ hand = launcher.item.tool }):await()
						end)
						setthreadidentity(8)
						if Config.BwKillauraLegitSwitch then
							selectOnHotbar(launcher.item.tool)
						end
						local ok, result = pcall(function()
							return client:Get("ProjectileFire"):CallServer(launcher.item.tool, launcher.ammo, launcher.projectile, origin, root.Position, direction * meta.launchVelocity, Game.idUtil().generateId(8), { shotId = Game.idUtil().generateId(8), drawDurationSec = math.max(1, launcher.source.maxStrengthChargeSec or 0) }, workspace:GetServerTimeNow() - me:GetNetworkPing() * 0.1)
						end)
						setthreadidentity(8)
						BW.state.killShots = (BW.state.killShots or 0) + 1
						if ok and type(result) == "table" and result.accepted == true then
							BW.state.killShotsAccepted = (BW.state.killShotsAccepted or 0) + 1
						end
						if swordTool and swordTool.Parent then
							pcall(function()
								client:Get("SetInvItem"):CallServerAsync({ hand = swordTool }):await()
							end)
							setthreadidentity(8)
							if Config.BwKillauraLegitSwitch then
								selectOnHotbar(swordTool)
							end
						end
						break
					end
				end
			end
			firing = false
		end
		-- Custom Animation: the first-person sword hand runs through a pose set while hits are going out.
		local POSES = {
			Slide = { CFrame.new(0, 0, -0.6) * CFrame.Angles(math.rad(-30), 0, 0), CFrame.new(0, -0.3, 0.2) * CFrame.Angles(math.rad(-80), 0, 0) },
			Stab = { CFrame.new(0, 0.1, 0.4) * CFrame.Angles(math.rad(-90), 0, 0), CFrame.new(0, 0.1, -1) * CFrame.Angles(math.rad(-90), 0, 0) },
			Spin = { CFrame.Angles(0, 0, math.rad(120)), CFrame.Angles(0, 0, math.rad(240)), CFrame.Angles(0, 0, math.rad(360)) },
			Block = { CFrame.new(-0.4, 0, 0) * CFrame.Angles(math.rad(-40), math.rad(60), 0), CFrame.new(-0.4, -0.15, 0) * CFrame.Angles(math.rad(-55), math.rad(60), 0) },
			Chop = { CFrame.Angles(math.rad(40), 0, 0), CFrame.new(0, -0.4, -0.3) * CFrame.Angles(math.rad(-100), 0, 0) },
		}
		local lastHitAt, posedWrist, posedBase = 0, nil, nil
		local function unpose()
			if posedWrist and posedWrist.Parent and posedBase then
				posedWrist.C0 = posedBase
			end
			posedWrist, posedBase = nil, nil
		end
		undo(unpose)
		task.spawn(function()
			while entry.on and B.alive do
				local frames = Config.BwKillauraAnim and POSES[Config.BwKillauraAnimMode or "Normal"]
				local camera = workspace.CurrentCamera
				local model = camera and camera:FindFirstChild("Viewmodel")
				local handPart = model and model:FindFirstChild("RightHand")
				local wrist = handPart and handPart:FindFirstChild("RightWrist")
				if frames and wrist and os.clock() - lastHitAt < 0.45 then
					if posedWrist ~= wrist then
						unpose()
						posedWrist, posedBase = wrist, wrist.C0
					end
					local each = 0.12 / math.max(tonumber(Config.BwKillauraAnimSpeed) or 1, 0.1)
					for _, pose in ipairs(frames) do
						if not (entry.on and wrist.Parent) then
							break
						end
						if Config.BwKillauraNoTween then
							wrist.C0 = posedBase * pose
							task.wait(each)
						else
							local tween = tweens:Create(wrist, TweenInfo.new(each, Enum.EasingStyle.Sine), { C0 = posedBase * pose })
							tween:Play()
							tween.Completed:Wait()
						end
						BW.state.killPoses = (BW.state.killPoses or 0) + 1
					end
				else
					unpose()
					task.wait(0.05)
				end
			end
		end)
		task.spawn(function()
			local nextHit, nextSwing = 0, 0
			local nextShot, lastTargetAt, keepSwing = 0, 0, 0
			local serverHand
			while entry.on and B.alive do
				runService.Heartbeat:Wait()
				BW.state.kaLoop = (BW.state.kaLoop or 0) + 1
				local now = os.clock()
				local tool, meta, kind = hand()
				local _, root, life = body()
				local swordTool, swordMeta = tool, meta
				if root and kind ~= "sword" and not Config.BwKillauraItems then
					-- Not limited to the held item: the best sword carried is used for the hit.
					local metas = Game.items()
					for _, item in ipairs(inventoryItems()) do
						local itemMeta = metas and metas[item.itemType]
						if itemMeta and itemMeta.sword and item.tool and (not swordMeta or not swordMeta.sword or (itemMeta.sword.damage or 0) > (swordMeta.sword.damage or 0)) then
							swordTool, swordMeta = item.tool, itemMeta
						end
					end
				end
				if not root or not (swordMeta and swordMeta.sword) or (Config.BwKillauraMouse and not mouseDown) or (Config.BwKillauraAfk and now - lastInput > 30) then
					local why = (not root and "noBody") or (not (swordMeta and swordMeta.sword) and "noSword") or (Config.BwKillauraMouse and not mouseDown and "mouseUp") or "afk"
					BW.state["kaSkip_" .. why] = (BW.state["kaSkip_" .. why] or 0) + 1
					mark(nil)
					continue
				end
				if Config.BwKillauraSwingOnly and not (type(sword.lastSwing) == "number" and tick() - sword.lastSwing < 0.4) then
					mark(nil)
					continue
				end
				if Config.BwKillauraAttackable then
					-- stunned, carried by an elk or frozen: I could not attack by hand either
					local character = me.Character
					if character and ((character:GetAttribute("StunnedUntilTime") or 0) > workspace:GetServerTimeNow() or character:FindFirstChild("elk") or character:GetAttribute("StatusEffect_frozen")) then
						mark(nil)
						particles(nil)
						arrow.Parent = nil
						continue
					end
				end
				if Config.BwKillauraGui and guiOpen() then
					mark(nil)
					particles(nil)
					arrow.Parent = nil
					BW.state.killGuiHeld = (BW.state.killGuiHeld or 0) + 1
					continue
				end
				local attackRange = tonumber(Config.BwKillauraAttack) or 19
				local list = BW.kitTargets("BwKillaura", math.max(tonumber(Config.BwKillauraSwing) or 40, attackRange), false)
				local limit = (tonumber(Config.BwKillauraAngle) or 360) / 2
				for index = #list, 1, -1 do
					if list[index].angle > limit then
						table.remove(list, index)
					end
				end
				-- in reach = the distance the server will measure, capped at what it allows past the sword's own reach.
				-- The target mode chooses among the targets that can be hit now; only when none can is one further
				-- away shown (as the reference does: its mode sorts the hittable list).
				local swordReach = swordMeta.sword.attackRange or 14.4
				local reachLimit = math.min(attackRange, swordReach + SERVER_REACH)
				local hittable = {}
				for _, candidate in ipairs(list) do
					if swordClaim(root, candidate.part, swordReach) <= reachLimit then
						hittable[#hittable + 1] = candidate
					end
				end
				local target = pick(#hittable > 0 and hittable or list, Config.BwKillauraTarget or "Distance")
				local measured, claimSelf, claimTarget, claimDirection
				if target then
					measured, claimSelf, claimTarget, claimDirection = swordClaim(root, target.part, swordReach)
				end
				local inReach = target and measured <= reachLimit
				BW.state.kaFrames = (BW.state.kaFrames or 0) + 1
				if not target then
					BW.state.kaSkip_noTarget = (BW.state.kaSkip_noTarget or 0) + 1
				elseif not inReach then
					BW.state.kaSkip_outOfReach = (BW.state.kaSkip_outOfReach or 0) + 1
					BW.state.kaLastFar = math.floor(measured * 10) / 10
				end
				mark(Config.BwKillauraShow and target and target.model or nil, inReach and colour("BwKillauraAttackColor", 0) or colour("BwKillauraTargetColor", 0.6))
				particles(target and target.part or nil)
				if not (target and inReach and Config.BwKillauraFace and Config.BwKillauraShowAim) then
					arrow.Parent = nil
				end
				if not target then
					-- Continue swing: the swing keeps playing for a moment after the target is gone
					if not Config.BwKillauraNoSwing and now < lastTargetAt + keepSwing and now >= nextSwing then
						nextSwing = now + between("BwKillauraSwingMin", "BwKillauraSwingMax")
						if type(sword.playSwordEffect) == "function" then
							pcall(sword.playSwordEffect, sword, swordMeta, false)
						end
						BW.state.killExtraSwings = (BW.state.killExtraSwings or 0) + 1
					end
					continue
				end
				lastTargetAt, keepSwing = now, between("BwKillauraContinueLow", "BwKillauraContinueHigh") / 1000
				if inReach and Config.BwKillauraFace and Config.BwKillauraShowAim then
					local flat = Vector3.new(target.part.Position.X - root.Position.X, 0, target.part.Position.Z - root.Position.Z)
					if flat.Magnitude > 0.5 then
						local feet = root.Position - Vector3.new(0, life.HipHeight + root.Size.Y * 0.5 - 0.1, 0)
						arrow.CFrame = CFrame.lookAt(feet + flat.Unit * 3, feet + flat.Unit * 6)
						arrow.Color = colour("BwKillauraAimColor", 0.44)
						if entry.on then
							arrow.Parent = workspace
						end
					end
				end
				if Config.BwKillauraFace and inReach and owned(root) then
					local flat = Vector3.new(target.part.Position.X, root.Position.Y, target.part.Position.Z)
					if (flat - root.Position).Magnitude > 0.5 then
						root.CFrame = CFrame.lookAt(root.Position, flat)
					end
				end
				if not Config.BwKillauraNoSwing and now >= nextSwing then
					nextSwing = now + between("BwKillauraSwingMin", "BwKillauraSwingMax")
					if type(sword.playSwordEffect) == "function" then
						pcall(sword.playSwordEffect, sword, swordMeta, false)
					end
				end
				if not inReach or now < nextHit then
					if inReach then
						BW.state.kaWaitCooldown = (BW.state.kaWaitCooldown or 0) + 1
					end
					continue
				end
				nextHit = now + math.max(tonumber(Config.BwKillauraSpeed) or 0, 0.29)
				if target.life.FloorMaterial == Enum.Material.Air and random:NextNumber(0, 100) > between("BwKillauraAirMin", "BwKillauraAirMax") then
					BW.state.kaSkip_airRoll = (BW.state.kaSkip_airRoll or 0) + 1
					continue
				end
				-- The server only takes a hit from the item it believes is in your hand: with something else held,
				-- the sword is put in hand on the server first (your own screen keeps what you hold).
				if not swordInServerHand(swordTool) then
					BW.state.kaSkip_handSwitch = (BW.state.kaSkip_handSwitch or 0) + 1
					continue
				end
				serverHand = swordTool
				-- positions measured again at the moment of sending (the switch above can take a round trip)
				measured, claimSelf, claimTarget, claimDirection = swordClaim(root, target.part, swordReach)
				if measured > reachLimit then
					BW.state.kaSkip_movedOut = (BW.state.kaSkip_movedOut or 0) + 1
					continue
				end
				local mine, theirs = claimSelf, claimTarget
				local ok, problem = pcall(function()
					Game.remotes():Get("SwordHit"):SendToServer({
						weapon = swordTool,
						chargedAttack = { chargeRatio = 0 },
						entityInstance = target.model,
						validate = {
							raycast = { cameraPosition = { value = mine }, cursorDirection = { value = claimDirection } },
							targetPosition = { value = theirs },
							selfPosition = { value = mine },
						},
					})
				end)
				BW.state.killHits = (BW.state.killHits or 0) + 1
				lastHitAt = now
				setthreadidentity(8)
				flash()
				if Config.BwKillauraFast and now >= nextShot then
					nextShot = now + math.max(tonumber(Config.BwKillauraFireRate) or 0.05, 0.05)
					serverHand = nil
					task.spawn(fastShot, target, swordTool)
				end
				if not ok then
					B.errors.Killaura = tostring(problem)
				end
				local before, enemyLife, far = target.life.Health, target.life, target.distance
				task.delay(0.35, function()
					if enemyLife.Health < before then
						BW.state.killLanded = (BW.state.killLanded or 0) + 1
						BW.state.killFarthest = math.max(BW.state.killFarthest or 0, far)
					end
					if enemyLife.Health <= 0 and before > 0 then
						BW.state.kills = (BW.state.kills or 0) + 1
					end
				end)
			end
		end)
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
	-- ── Private custom match (a match with nobody else in it) ──
	-- USER 18 Dec 14:32 (with a picture of the Custom menu): "click custom. then create a game. and pick a map.
	-- then start it. you'll end up in a solo match." The menu's Create Match button ends in
	-- LobbyCustomMatchesController:createMatch(queueType, mapId, {mapName, liveServerInfo = {visibilityMode, title},
	-- isMapSave}); mapId "" is Random, "to4_Sandbox" the Sandbox map. In the match the host picks a team
	-- (CustomMatches/SelectTeam with the team's name) and presses START MATCH (CustomMatches/StartGame).
	function BW.customCreate(queueType, mapId, mapName)
		local controller = Game.controller("LobbyCustomMatchesController")
		if not controller then
			return false, "only in the lobby"
		end
		local ok, result = pcall(function()
			return controller:createMatch(queueType or "bedwars_to4", mapId or "", {
				mapName = mapName or (mapId == "to4_Sandbox" and "Sandbox" or "Random"),
				liveServerInfo = { visibilityMode = "private", title = me.Name .. "'s Game" },
				isMapSave = false,
			}):expect()
		end)
		log("Custom match " .. tostring(queueType) .. " / " .. tostring(mapId) .. ": " .. tostring(ok and result or result))
		return ok and result == true, result
	end
	function BW.customStart(teamName)
		local remotes = Game.remotes():GetNamespace("CustomMatches")
		local picked = pcall(function()
			return remotes:Get("SelectTeam"):CallServerAsync(teamName or "Blue"):expect()
		end)
		local started = pcall(function()
			return remotes:Get("StartGame"):CallServerAsync():expect()
		end)
		return picked, started
	end
	function BW.customRestart()
		return pcall(function()
			return Game.remotes():GetNamespace("CustomMatches"):Get("RestartCustomMatch"):CallServerAsync():expect()
		end)
	end
	-- Set BwCustomNext to a queue type ("bedwars_to4") and BwCustomMap to a map id before going to the lobby: the
	-- match is created on arrival, and in it the team is picked and the match started.
	task.spawn(function()
		task.wait(4)
		local wanted = Config.BwCustomNext
		if type(wanted) ~= "string" or wanted == "" then
			return
		end
		if game.PlaceId == 6872265039 then
			BW.customCreate(wanted, Config.BwCustomMap or "")
		else
			local state = Game.store() and Game.store():getState()
			if state and state.Game and state.Game.customMatch and state.Game.customMatch.hostUserId == me.UserId and state.Game.matchState == 0 then
				Config.BwCustomNext = ""
				BW.customStart("Blue")
			end
		end
	end)

	feature("BwAutoQueue", "AutoQueue", function(undo, entry)
		task.spawn(function()
			task.wait(tonumber(Config.BwAutoQueueDelay) or 3)
			while entry.on and B.alive do
				if game.PlaceId == 6872265039 then
					local mode = Config.BwAutoQueueMode
					if Config.BwAutoQueueRandom then
						-- Random: one of the three plain BedWars queues (never ranked)
						local plain = { "bedwars_to1", "bedwars_to2", "bedwars_to4" }
						mode = plain[math.random(1, #plain)]
						BW.state.queueRandom = mode
					end
					BW.joinQueue(mode)
				end
				task.wait(5)
			end
		end)
	end)

	--- Opens reward crates the account already owns on the lobby altar, one at a time. Never buys one.
	feature("BwAutoGamble", "AutoGamble", function(undo, entry)
		if game.PlaceId ~= 6872265039 then error("lobby only") end
		local altar = Game.controller("CrateAltarController")
		if not (altar and type(altar.pickCrate) == "function") then error("crate altar not found") end
		local namespace = Game.remotes():GetNamespace("RewardCrate")
		local opened = namespace:Get("CrateOpened")
		local openRemote = namespace:Get("OpenRewardCrate")
		local meta
		pcall(function() meta = Game.crateMeta and Game.crateMeta() end)
		if opened then
			undo(opened:Connect(function(data)
				if type(data) ~= "table" or data.openingPlayer ~= me or type(data.reward) ~= "table" then return end
				local kind = data.reward.itemType
				local info = meta and meta[kind]
				BW.state.cratesOpened = (BW.state.cratesOpened or 0) + 1
				BW.state.lastCrateReward = tostring(info and info.displayName or kind)
				toast("AutoGamble", "Won " .. BW.state.lastCrateReward, 5)
			end))
		end
		task.spawn(function()
			while entry.on and B.alive do
				local owned
				local inventory = Game.store():getState().Consumable
				inventory = type(inventory) == "table" and inventory.inventory
				for _, item in pairs(type(inventory) == "table" and inventory or {}) do
					if type(item) == "table" and type(item.consumable) == "string" and item.consumable:sub(-5) == "crate" and item.status == "inventory" then
						owned = item.consumable
						break
					end
				end
				BW.state.cratesLeft = owned ~= nil
				-- activeCrates[altar] is the list of crates standing on that altar
				local standing = altar.activeCrates[1]
				local mine
				for _, crate in pairs(type(standing) == "table" and standing or {}) do
					local attributes = type(crate) == "table" and crate.attributes
					if type(attributes) == "table" and attributes.crateId and attributes.owner == me.UserId then mine = attributes break end
				end
				if mine then
					pcall(function() openRemote:SendToServer({ crateId = mine.crateId, altarId = mine.altarId or 1 }) end)
					setthreadidentity(8)
					task.wait(1.5)
				elseif owned then
					pcall(altar.pickCrate, altar, owned, 1)
					setthreadidentity(8)
					local limit = os.clock() + 4
					while entry.on and not (type(altar.activeCrates[1]) == "table" and next(altar.activeCrates[1])) and os.clock() < limit do task.wait(0.1) end
				end
				task.wait(1)
			end
		end)
	end)

	-- ── Kits: Davey (cannons) ──
	-- A cannon is a placed block (tag "cannon", 8 health, broken with a pickaxe). Its direction is set with
	-- AimCannon{cannonBlockPos, lookVector} (the block's LookVector attribute confirms it) and
	-- CannonHandController:launchSelf(cannon) fires you along it at 200 studs a second.
	local function cannonSpeed()
		local controller = Game.controller("CannonHandController")
		local class = controller and getmetatable(controller)
		local launch = class and type(class.__index) == "table" and rawget(class.__index, "launchSelf")
		if type(launch) == "function" and islclosure(launch) then
			for _, value in pairs(debug.getconstants(launch)) do
				if type(value) == "number" and value > 0 then
					return value
				end
			end
		end
		return 200
	end
	--- Hits the cannon until one more hit would break it (never the last hit). Returns true when the next hit
	--- breaks it. The Health attribute lags behind the hits, so the health is counted here: the first hit also
	--- brings the pickaxe out, after which the game's own calculateBlockDamage gives what one hit takes off.
	local function weakenCannon(cannon)
		local engine = Game.blockEngine()
		local health = cannon:GetAttribute("Health")
		if type(health) ~= "number" then
			return false
		end
		local function perHit()
			local ok, damage = pcall(function()
				return engine:calculateBlockDamage(me, { blockPosition = engine:getBlockPosition(cannon.Position) })
			end)
			setthreadidentity(8)
			return ok and type(damage) == "number" and damage > 0 and damage or nil
		end
		-- with the wrong thing in hand the figure is too small; the tool's own figure can only be larger
		local tool = breakTool(cannon.Name)
		if Config.BwAutoDaveyLegit and tool then
			-- Legit switch: the pickaxe is picked on the hotbar the way a player would, so it shows in hand
			if selectOnHotbar(tool) then
				task.wait(0.05)
			end
		end
		local toolMeta = tool and Game.items()[tool.Name]
		local damage = perHit()
		local best = toolMeta and toolMeta.breakBlock and toolMeta.breakBlock.stone
		if type(best) == "number" and (not damage or best > damage) then
			damage = best
		end
		if not damage then
			return false
		end
		for _ = 1, 8 do
			if health <= damage then
				return cannon.Parent ~= nil
			end
			local result, why = hitBlock(cannon)
			if why or not cannon.Parent then
				return false
			end
			health -= damage
			local now = perHit()
			if now and now > damage then
				-- that hit was made with the pickaxe, so it took off the larger figure
				health -= now - damage
				damage = now
			end
		end
		return false
	end
	-- AutoDavey: when you launch yourself from a cannon it is broken as you leave, so it is back in your hands
	-- for the next jump (hit down to its last hit first, finished off the moment you fly), and you can jump on
	-- launch.
	-- AutoDavey, as the reference does it (kit handler "Davey", 19f6dfc67b):
	--   * the moment you start aiming a cannon it is hit down until ONE hit is left (wood pickaxe: one hit);
	--   * at the launch the same is done again in case that was not finished, then the game's own launch runs,
	--     then (Jump on impact) a jump, then, once the launch has really moved you, the last hit breaks it;
	--   * Legit switch: the pickaxe is picked on the hotbar like a player would and the hit waits until it is
	--     in the hand; without it the hand is only changed on the server's side;
	--   * Limit to items: only while a tool is in the hand; never within 0.4 s of a sword swing.
	-- Hits left = the block's health / what one hit of my best tool for it takes off; hits already sent but not
	-- yet shown in the health are counted, so the "one left" stop does not overshoot and break it early.
	feature("BwAutoDavey", "AutoDavey", function(undo, entry)
		local hands = assert(Game.controller("CannonHandController"), "no CannonHandController")
		local cannons = Game.controller("CannonController")
		local runs, records = {}, {}
		local function ping()
			return me:GetNetworkPing() or 0.05
		end
		local function hitsLeft(cannon)
			local metas = Game.items()
			local meta = metas[cannon.Name]
			local kind = meta and meta.block and meta.block.breakType
			local tool = breakTool(cannon.Name)
			local toolMeta = tool and metas[tool.Name]
			local perHit = kind and toolMeta and toolMeta.breakBlock and toolMeta.breakBlock[kind] or 2
			local health
			pcall(function()
				local engine = Game.blockEngine()
				local data = engine:getStore():getBlockData(engine:getBlockPosition(cannon.Position))
				health = data and (data:GetAttribute("1") or data:GetAttribute("Health"))
			end)
			pcall(setthreadidentity, 8)
			health = tonumber(health) or tonumber(cannon:GetAttribute("Health")) or 0
			return health / perHit, tool
		end
		local function canBreak()
			if not Config.BwAutoDaveyItems then
				return true
			end
			local held = hand()
			local meta = held and Game.items()[held.Name]
			return meta ~= nil and meta.breakBlock ~= nil
		end
		--- One hit on the cannon with the right tool. True when the hit went out.
		local function hitOnce(cannon, tool)
			local swords = Game.controller("SwordController")
			if swords and workspace:GetServerTimeNow() - (tonumber(swords.lastAttack) or 0) <= 0.4 then
				return false
			end
			if tool and Config.BwAutoDaveyLegit and hand() ~= tool and selectOnHotbar(tool) then
				-- wait until the pickaxe really is the held item (the reference waits for the inventory to change)
				local limit = os.clock() + math.max(0.5, ping() * 4)
				while hand() ~= tool and os.clock() < limit and entry.on do
					task.wait()
				end
				BW.state.daveyLegitSwitches = (BW.state.daveyLegitSwitches or 0) + 1
			end
			local result, why = hitBlock(cannon)
			pcall(setthreadidentity, 8)
			if why or not result or result == "cancelled" then
				BW.state.daveyHitRefused = (BW.state.daveyHitRefused or 0) + 1
				BW.state.daveyLastRefusal = tostring(why or result)
				return false
			end
			BW.state.daveyHits = (BW.state.daveyHits or 0) + 1
			-- the hit is shown like one made by hand (the reference passes "show" for both): the block's health
			-- bar and hit/break effect, the arm's block-hit swing and the first-person swing
			local shownPlace, shownName = cannon.Position, cannon.Name
			local shownMost, shownHealth = tonumber(cannon:GetAttribute("MaxHealth")) or 0, tonumber(cannon:GetAttribute("Health"))
			task.spawn(function()
				local shown, problem = pcall(function()
					local engine = Game.blockEngine()
					local cell = engine:getBlockPosition(shownPlace)
					local breakers = Game.controller("BlockBreakController")
					local breaker = breakers and breakers.blockBreaker
					local metas = Game.items()
					local toolMeta = tool and metas[tool.Name]
					local kind = metas[shownName] and metas[shownName].block and metas[shownName].block.breakType
					local took = kind and toolMeta and toolMeta.breakBlock and toolMeta.breakBlock[kind] or 2
					local most = shownMost
					local before = shownHealth or most
					setthreadidentity(2)
					if breaker and type(breaker.updateHealthbar) == "function" and result ~= "destroyed" then
						pcall(breaker.updateHealthbar, breaker, { blockPosition = cell }, before, math.max(most, before), took, cannon)
					end
					local effect = breaker and breaker.breakEffect
					if effect then
						pcall(function()
							if result == "destroyed" then
								effect:playBreak(shownName, cell, me)
								if breaker.blockHealthbar then
									breaker.blockHealthbar:destroy()
								end
							else
								effect:playHit(shownName, cell, me)
							end
						end)
					end
					setthreadidentity(8)
					local util = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.shared.util["animation-util"]).AnimationUtil
					setthreadidentity(2)
					local track = util:playAnimation(me, engine:getAnimationController():getAssetId(1))
					local view = Game.controller("ViewmodelController")
					if view and type(view.playAnimation) == "function" then
						pcall(view.playAnimation, view, 15)
					end
					setthreadidentity(8)
					BW.state.daveyShown = (BW.state.daveyShown or 0) + 1
					task.wait(0.3)
					if track then
						track:Stop()
						track:Destroy()
					end
				end)
				pcall(setthreadidentity, 8)
				if not shown then
					BW.state.daveyShowError = tostring(problem)
					BW.note("AutoDavey", "showFailed", { why = tostring(problem):sub(1, 200) })
				end
			end)
			return true
		end
		--- keepLast: stop while one hit is still needed. Without it: hit until it is gone.
		local function breakCannon(cannon, keepLast)
			local run = (runs[cannon] or 0) + 1
			runs[cannon] = run
			local deadline = os.clock() + 0.6 + ping()
			local record = records[cannon]
			if not record then
				record = { baseline = hitsLeft(cannon), sent = 0 }
				records[cannon] = record
			end
			local function pending(left)
				return left - math.max(record.sent - math.max(record.baseline - left, 0), 0)
			end
			local sentNow = 0
			repeat
				local _, root, life = body()
				if not entry.on or not B.alive or not root or not life or life.Health <= 0 or not canBreak() or runs[cannon] ~= run then
					return sentNow
				end
				local offset = cannon.Position - root.Position
				if offset:Dot(offset) > 900 then
					return sentNow
				end
				local left, tool = hitsLeft(cannon)
				if keepLast and pending(left) <= 1.001 then
					return sentNow
				end
				if hitOnce(cannon, tool) then
					record.sent += 1
					sentNow += 1
					if keepLast and pending(left) <= 1.001 then
						return sentNow
					end
					task.wait(0.1)
				else
					task.wait(0.03)
				end
			until not cannon.Parent or os.clock() > deadline
			return sentNow
		end
		if cannons and type(cannons.startAiming) == "function" then
			swap(undo, cannons, "startAiming", function(original)
				return function(self, cannon, ...)
					local results = table.pack(original(self, cannon, ...))
					pcall(setthreadidentity, 8)
					if entry.on and Config.BwAutoDaveyBreak and typeof(cannon) == "Instance" and cannon.Parent and canBreak() then
						local left = hitsLeft(cannon)
						if left > 1 then
							task.spawn(function()
								local sent = breakCannon(cannon, true)
								BW.note("AutoDavey", "aim", { hitsLeft = math.floor(left * 100) / 100, sent = sent, legit = Config.BwAutoDaveyLegit == true, held = hand() and hand().Name })
							end)
						end
					end
					return table.unpack(results, 1, results.n)
				end
			end)
		end
		swap(undo, hands, "launchSelf", function(original)
			return function(self, cannon, ...)
				if not entry.on or typeof(cannon) ~= "Instance" then
					return original(self, cannon, ...)
				end
				local _, root, life = body()
				local near = false
				if Config.BwAutoDaveyBreak and cannon.Parent and root and canBreak() then
					local offset = cannon.Position - root.Position
					near = offset:Dot(offset) <= 900
				end
				local leftBefore = cannon.Parent and hitsLeft(cannon) or nil
				local sentBefore = 0
				if near then
					local ok, sent = pcall(breakCannon, cannon, true)
					sentBefore = ok and sent or 0
				else
					runs[cannon] = (runs[cannon] or 0) + 1
				end
				pcall(setthreadidentity, 8)
				local speedBefore = root and root.AssemblyLinearVelocity or Vector3.zero
				local started = os.clock()
				local aimFlight = BW.state.daveyAimFlight == true
				local results = table.pack(pcall(original, self, cannon, ...))
				pcall(setthreadidentity, 8)
				BW.state.daveyLaunches = (BW.state.daveyLaunches or 0) + 1
				local jumped = false
				if Config.BwAutoDaveyJump and life and life.Health > 0 and not aimFlight then
					life:ChangeState(Enum.HumanoidStateType.Jumping)
					jumped = true
					BW.state.daveyJumps = (BW.state.daveyJumps or 0) + 1
				end
				local record = { hitsLeft = leftBefore and math.floor(leftBefore * 100) / 100, sentBefore = sentBefore, near = near, jumped = jumped, legit = Config.BwAutoDaveyLegit == true, ok = results[1], ping = math.floor(ping() * 1000) }
				if near and cannon.Parent then
					task.spawn(function()
						local answer = results[2]
						if results[1] and type(answer) == "table" and type(answer.await) == "function" then
							pcall(answer.await, answer)
							pcall(setthreadidentity, 8)
						elseif os.clock() - started < 0.02 then
							-- the launch has to have moved me before the last hit, or the cannon is gone under me
							local limit = os.clock() + 0.05
							repeat
								runService.Heartbeat:Wait()
								local _, nowRoot = body()
								if not cannon.Parent or not nowRoot then
									break
								end
								local change = nowRoot.AssemblyLinearVelocity - speedBefore
							until change:Dot(change) > 1600 or os.clock() >= limit
						end
						local sentAfter = 0
						if cannon.Parent then
							sentAfter = breakCannon(cannon)
						end
						task.wait(0.25)
						record.sentAfter, record.broken = sentAfter, cannon.Parent == nil
						record.afterMs = math.floor((os.clock() - started) * 1000)
						record.held = hand() and hand().Name
						if record.broken then
							BW.state.daveyBroken = (BW.state.daveyBroken or 0) + 1
						end
						BW.note("AutoDavey", "launch", record)
						records[cannon], runs[cannon] = nil, nil
					end)
				else
					BW.note("AutoDavey", "launch", record)
					records[cannon], runs[cannon] = nil, nil
				end
				if not results[1] then
					error(results[2], 0)
				end
				return table.unpack(results, 2, results.n)
			end
		end)
	end)
	-- DaveyAim: one press = one cannon jump to where you point. Uses a cannon within range (or puts one down),
	-- turns it to the arc that lands on the spot under your mouse, launches you, and holds you on that arc until
	-- you land (the game slows you sideways in the air otherwise). Switches itself off after.
	feature("BwDaveyAim", "DaveyAim", function(undo, entry)
		local character, root = body()
		if not root then
			error("not alive")
		end
		if Config.BwDaveyAimKit then
			local state = Game.store():getState()
			local kit = state.Bedwars and state.Bedwars.kit
			if kit ~= "davey" then
				error("Kit check is on and your kit is not Davey")
			end
		end
		local controller = assert(Game.controller("CannonHandController"), "no CannonHandController")
		local engine = assert(Game.blockEngine(), "no block engine")
		local collection = game:GetService("CollectionService")
		local camera = workspace.CurrentCamera
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		-- where to land
		local ray
		if Config.BwDaveyAimFrom == "Camera" then
			ray = Ray.new(camera.CFrame.Position, camera.CFrame.LookVector)
		else
			local at = inputService:GetMouseLocation()
			ray = camera:ViewportPointToRay(at.X, at.Y)
		end
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
		local target = BW.daveyTarget or (hit and hit.Position)
		if not target then
			error("point at a block to land on")
		end
		if Config.BwDaveyAimSafe then
			-- Safe landing: the nearest spot around the cursor that has a floor and room to stand; pointing at
			-- the side or underside of a block means "on top of it".
			local best, bestGap
			for dx = -6, 6, 3 do
				for dz = -6, 6, 3 do
					local top = workspace:Raycast(target + Vector3.new(dx, 40, dz), Vector3.new(0, -80, 0), params)
					if top and top.Normal.Y > 0.9 and not workspace:Raycast(top.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, 7, 0), params) then
						local gap = (top.Position - target).Magnitude
						if not bestGap or gap < bestGap then
							best, bestGap = top.Position, gap
						end
					end
				end
			end
			target = best or target
		end
		local marker
		if Config.BwDaveyAimShow then
			marker = Instance.new("Part")
			marker.Name = "BwDaveyTarget"
			marker.Anchored, marker.CanCollide, marker.CanQuery, marker.CanTouch = true, false, false, false
			marker.Size = Vector3.new(3, 0.3, 3)
			marker.Material = Enum.Material.Neon
			marker.Color = Color3.fromRGB(70, 196, 126)
			marker.Transparency = 0.35
			marker.Position = target + Vector3.new(0, 0.2, 0)
			marker.Parent = workspace
			undo(marker)
		end
		target += Vector3.new(0, 3, 0)
		-- the cannon
		local range = tonumber(Config.BwDaveyAimRange) or 10
		local function nearest()
			local best, gap
			for _, block in ipairs(collection:GetTagged("cannon")) do
				-- right after placing there is a client-side copy first; only the server's block can be aimed
				if block:IsA("BasePart") and block:GetAttribute("ServerPlaced") then
					local distance = (block.Position - root.Position).Magnitude
					if distance <= range and (not gap or distance < gap) then
						best, gap = block, distance
					end
				end
			end
			return best
		end
		local stopped = false
		undo(function()
			stopped = true
		end)
		task.spawn(function()
			local function finish(text)
				BW.state.daveyAim = text
				Config.BwDaveyAim = false
			end
			local cannon = nearest()
			if not cannon and Config.BwDaveyAimPlace then
				local item = carried("cannon")
				if not (item and item.tool) then
					return finish("no cannon in range and none carried")
				end
				if not Config.BwDaveyAimSwitch then
					local held = hand()
					if held ~= item.tool then
						return finish("Auto switch is off: hold the cannon yourself to place it")
					end
				end
				pcall(function()
					Game.remotes():Get("SetInvItem"):CallServerAsync({ hand = item.tool }):await()
				end)
				setthreadidentity(8)
				selectOnHotbar(item.tool)
				task.wait(0.15)
				local feet = root.Position - Vector3.new(0, 1.5, 0)
				for _, offset in ipairs({ Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new(0, 0, 3), Vector3.new(0, 0, -3), Vector3.new(6, 0, 0), Vector3.new(-6, 0, 0), Vector3.new(0, 0, 6), Vector3.new(0, 0, -6) }) do
					local spot = feet + offset
					-- needs ground under it and room above it
					if workspace:Raycast(spot + Vector3.new(0, 1, 0), Vector3.new(0, -4, 0), params) and not workspace:Raycast(spot, Vector3.new(0, 5, 0), params) and BW.placeAt(spot, "cannon") then
						local limit = os.clock() + 1.2
						repeat
							task.wait(0.05)
							cannon = nearest()
						until cannon or os.clock() > limit
						if cannon then
							break
						end
					end
				end
				setthreadidentity(8)
			end
			if not cannon then
				return finish("no cannon in range")
			end
			if stopped then
				return
			end
			-- the arc: low one first, the high one when the low one is blocked
			local speed, gravity = cannonSpeed() * 0.96, workspace.Gravity
			local origin = root.Position
			local offset = target - origin
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local distance = flat.Magnitude
			local inside = speed ^ 4 - gravity * (gravity * distance * distance + 2 * offset.Y * speed * speed)
			if distance < 6 or inside < 0 then
				return finish(distance < 6 and "too close" or "too far for a cannon")
			end
			local chosen, flight
			for _, sign in ipairs({ -1, 1 }) do
				local angle = math.atan2(speed * speed + sign * math.sqrt(inside), gravity * distance)
				local direction = flat.Unit * math.cos(angle) + Vector3.yAxis * math.sin(angle)
				local time = distance / (speed * math.cos(angle))
				local clear, last = true, origin
				for step = 1, 40 do
					local t = time * step / 40
					local point = origin + direction * speed * t - Vector3.new(0, 0.5 * gravity * t * t, 0)
					local blocked = workspace:Raycast(last, point - last, params)
					if blocked and blocked.Instance ~= cannon and (blocked.Position - target).Magnitude > 6 then
						clear = false
						break
					end
					last = point
				end
				if clear then
					chosen, flight = direction, time
					break
				end
			end
			if not chosen then
				return finish("something is in the way of both arcs")
			end
			if Config.BwDaveyAimMode == "Legit" then
				-- Legit: the camera turns to the launch direction first, the way aiming by hand would look
				local from = camera.CFrame
				local goal = CFrame.lookAt(from.Position, from.Position + chosen)
				for step = 1, 12 do
					if stopped then
						break
					end
					camera.CFrame = from:Lerp(goal, step / 12)
					runService.RenderStepped:Wait()
				end
				task.wait(0.15)
			end
			local cell = engine:getBlockPosition(cannon.Position)
			local aim = Game.remotes():Get("AimCannon")
			local limit, matched = os.clock() + 1.5, false
			repeat
				pcall(function()
					aim:SendToServer({ cannonBlockPos = cell, lookVector = chosen })
				end)
				setthreadidentity(8)
				task.wait(0.1)
				local now = cannon.Parent and cannon:GetAttribute("LookVector")
				matched = typeof(now) == "Vector3" and (now - chosen).Magnitude < 0.01
			until matched or os.clock() > limit or stopped
			if not matched then
				return finish("the cannon refused the aim")
			end
			if not Config.BwDaveyAimLaunch then
				return finish("aimed, launch it yourself")
			end
			local started = os.clock()
			-- AutoDavey does not jump during an aimed flight (as the reference)
			BW.state.daveyAimFlight = true
			pcall(controller.launchSelf, controller, cannon)
			BW.state.daveyAimFlight = false
			setthreadidentity(8)
			BW.state.daveyAim = ("flying %.0f studs, %.1f s"):format(distance, flight)
			if Config.BwDaveyAimAssist then
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				-- the flight starts when the launch has really thrown me (speed jumps), not when the call returns
				local waitUntil = os.clock() + 1
				while not stopped and root.Parent and root.AssemblyLinearVelocity.Magnitude < speed * 0.5 and os.clock() < waitUntil do
					runService.PreSimulation:Wait()
				end
				started = os.clock()
				local cruise = (chosen * speed * Vector3.new(1, 0, 1)).Magnitude
				-- sideways only: keep heading for the spot (the game bleeds sideways speed off in the air), slow
				-- down on the way in, and stand still over it. Up and down is left to the cannon and gravity.
				while not stopped and root.Parent and os.clock() - started < flight + 4 do
					local elapsed = os.clock() - started
					if elapsed > 0.2 and humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
						break
					end
					local left = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
					local now = root.AssemblyLinearVelocity
					local sideways = left.Magnitude < 1.5 and Vector3.zero or left.Unit * math.min(cruise, math.max(left.Magnitude * 5, 12))
					root.AssemblyLinearVelocity = Vector3.new(sideways.X, now.Y, sideways.Z)
					runService.PreSimulation:Wait()
				end
				if root.Parent then
					local now = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(0, now.Y, 0)
				end
			end
			task.wait(0.3)
			local _, after = body()
			finish(after and ("landed %.0f studs from the spot"):format((after.Position - target).Magnitude) or "died")
		end)
	end)

	-- ── Kits: Fisherman (AutoFish) ──
	-- With a fishing rod in hand: casts at water (or open air) within 17 studs through the rod's own controller,
	-- wins the bar game the moment it opens (FishingMinigameController.startMinigame's callback is answered
	-- with {win = true} after a short wait), says what the next fish gives, and jumps to drop a catch whose
	-- loot is all on your blacklist.
	feature("BwAutoFish", "AutoFish", function(undo, entry)
		local RODS = { fishing_rod = true, fishing_rod_1 = true, fishing_rod_2 = true, fishing_rod_3 = true }
		local rod = assert(Game.controller("FishingRodController"), "no FishingRodController")
		local minigame = Game.controller("FishingMinigameController")
		local bobber
		local function mine(child)
			return child.Name == "fisherman_bobber" and child:GetAttribute("ProjectileShooter") == me.UserId
		end
		for _, child in ipairs(workspace:GetChildren()) do
			if mine(child) then
				bobber = child
			end
		end
		undo(workspace.ChildAdded:Connect(function(child)
			-- the shooter attribute can arrive a moment after the bobber
			task.wait()
			if mine(child) then
				bobber = child
			end
		end))
		undo(workspace.ChildRemoved:Connect(function(child)
			if child == bobber then
				bobber = nil
			end
		end))
		--- GUI Check: true while a game window (shop, inventory) is open.
		local function guiHeld()
			if not Config.BwAutoFishGui then
				return false
			end
			local ok, open = pcall(function()
				local layers = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out).UILayers
				setthreadidentity(2)
				return Game.apps():isLayerOpen(layers.MAIN) == true
			end)
			setthreadidentity(8)
			return ok and open
		end
		BW.fishGuiHeld = guiHeld
		-- Legit minigame: the bar is played out. The marker is nudged right by "taps" and falls back left by
		-- itself, exactly what clicking does; it is kept on the fish zone until the game calls the catch.
		local playing
		local function playLegit(marker, zone)
			if playing == marker then
				return
			end
			playing = marker
			local tweens = game:GetService("TweenService")
			local util
			pcall(function()
				local module = replicatedStorage.TS:FindFirstChild("fisherman-util", true)
				util = module and gameRequire(module).FishermanUtil
			end)
			setthreadidentity(8)
			local startSpeed = util and util.startingMarkerIncrementSpeed or 0.25
			local holdSpeed = util and util.holdMinimumMarkerIncrementSpeed or 0.08
			local decay = util and util.totalDecaySpeedSec or 1.5
			local step = util and util.markerIncrementAmount or 0.08
			local speed, wobble = startSpeed, 0
			local function right(seconds)
				tweens:Create(marker, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Position = UDim2.new(math.min(marker.Position.X.Scale + step, 1 - marker.Size.X.Scale), 0, 0.5, 0) }):Play()
			end
			local function left()
				tweens:Create(marker, TweenInfo.new(decay * (marker.Position.X.Scale + marker.Size.X.Scale), Enum.EasingStyle.Linear), { Position = UDim2.new(0, 0, 0.5, 0) }):Play()
				speed = startSpeed
			end
			BW.state.fishLegit = (BW.state.fishLegit or 0) + 1
			while entry.on and Config.BwAutoFishMinigame and Config.BwAutoFishMode == "Legit" and marker.Parent and zone.Parent do
				if guiHeld() then
					left()
					task.wait(0.1)
				else
					local width = marker.AbsoluteSize.X
					local centre = marker.AbsolutePosition.X + width * 0.5
					local offset = ((zone.AbsolutePosition.X + zone.AbsoluteSize.X * 0.5 + wobble) - centre) / math.max(width, 1)
					if offset > 0.2 then
						right(math.max(speed, holdSpeed))
						speed -= 0.01
						task.wait(0.05)
					elseif offset < -0.2 then
						-- the fish moved away: noticed after the reaction time
						left()
						wobble = (math.random() - 0.5) * width * 0.1
						task.wait(between("BwAutoFishReactLow", "BwAutoFishReactHigh"))
					else
						local tap = 1 / math.max(between("BwAutoFishClicksLow", "BwAutoFishClicksHigh"), 1)
						right(math.max(startSpeed, holdSpeed))
						task.wait(tap * (0.35 + math.random() * 0.25))
						if marker.Parent then
							left()
							wobble = (math.random() - 0.5) * width * 0.1
							task.wait(tap * (0.35 + math.random() * 0.25))
						end
						BW.state.fishTaps = (BW.state.fishTaps or 0) + 1
					end
				end
			end
			if playing == marker then
				playing = nil
			end
		end
		local playerGui = me:FindFirstChildOfClass("PlayerGui")
		if playerGui then
			undo(playerGui.DescendantAdded:Connect(function(object)
				local parent = object.Parent
				if parent and parent.Name == "Minigame" and (object.Name == "Marker" or object.Name == "FishZone") then
					local marker, zone = parent:FindFirstChild("Marker"), parent:FindFirstChild("FishZone")
					if marker and zone and entry.on and Config.BwAutoFishMinigame and Config.BwAutoFishMode == "Legit" then
						task.spawn(playLegit, marker, zone)
					end
				end
			end))
		end
		if minigame and type(minigame.startMinigame) == "function" then
			swap(undo, minigame, "startMinigame", function(original)
				return function(self, ...)
					local callback = select(2, ...)
					if not entry.on or not Config.BwAutoFishMinigame or type(callback) ~= "function" or Config.BwAutoFishMode == "Legit" then
						return original(self, ...)
					end
					task.wait(between("BwAutoFishDelayLow", "BwAutoFishDelayHigh"))
					while entry.on and guiHeld() do
						task.wait(0.1)
					end
					if not entry.on then
						return original(self, ...)
					end
					BW.state.fishWon = (BW.state.fishWon or 0) + 1
					return callback({ win = true })
				end
			end)
		end
		local okFound, found = pcall(function()
			return Game.remotes():Get("FishFound")
		end)
		setthreadidentity(8)
		if okFound and found then
			local connection = found:Connect(function(data)
				local drops = type(data) == "table" and type(data.dropData) == "table" and data.dropData.drops
				if type(drops) ~= "table" then
					return
				end
				local unwanted, parts = true, {}
				for _, drop in pairs(drops) do
					local meta = Game.items()[drop.itemType]
					table.insert(parts, tostring(drop.amount or 1) .. " " .. tostring(meta and meta.displayName or drop.itemType))
					if not listed(Config.BwAutoFishBlacklist, drop.itemType) then
						unwanted = false
					end
				end
				BW.state.fishFound = (BW.state.fishFound or 0) + 1
				BW.state.fishLoot = table.concat(parts, ", ")
				if Config.BwAutoFishShow then
					toast("AutoFish", "Next fish: " .. BW.state.fishLoot, 8)
				end
				local character = me.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if unwanted and #parts > 0 and humanoid then
					humanoid.Jump = true
					BW.state.fishDropped = (BW.state.fishDropped or 0) + 1
				end
			end)
			undo(function()
				pcall(function()
					connection:Disconnect()
				end)
			end)
		end
		local failed = {}
		local function castSpot(root)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { me.Character }
			local open
			for radius = 5, 17, 3 do
				for step = 0, 11 do
					local angle = math.rad(step * 30)
					local point = root.Position + Vector3.new(-math.sin(angle), 0, -math.cos(angle)) * radius
					local hit = workspace:Raycast(point + Vector3.new(0, 8, 0), Vector3.new(0, -26, 0), params)
					local spot = hit and hit.Position or point
					local bad = false
					for _, old in ipairs(failed) do
						if (old - spot).Magnitude < 4 then
							bad = true
							break
						end
					end
					if not bad then
						if hit and hit.Material == Enum.Material.Water then
							return spot
						elseif not hit and not open then
							open = point
						end
					end
				end
			end
			return open
		end
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.1)
				local character, root = body()
				local held = hand()
				if not (Config.BwAutoFishCast and root and held and RODS[held.Name]) or (bobber and bobber.Parent == workspace) then
					continue
				end
				local spot = castSpot(root)
				if not spot and #failed > 0 then
					table.clear(failed)
					spot = castSpot(root)
				end
				if not spot then
					continue
				end
				task.wait(between("BwAutoFishCastLow", "BwAutoFishCastHigh"))
				held = hand()
				if not (entry.on and held and RODS[held.Name]) or (bobber and bobber.Parent == workspace) then
					continue
				end
				local ok, problem = pcall(function()
					local item = rod:getHandItem()
					if not item or rod.projectileHandler or not rod:canLaunch() then
						return
					end
					rod:beginHolding(item, nil, rod.aimingMaid, false)
					task.wait()
					local handler = rod.projectileHandler
					if handler then
						local meta = Game.projectileMeta().fisherman_bobber
						local projectiles = Game.controller("ProjectileController")
						local from = (projectiles and projectiles:getLaunchPosition(item.tool) or root.Position) + (handler.fromPositionOffset or Vector3.zero)
						local direction = ballistic(from, spot + Vector3.new(0, 0.5, 0), Vector3.zero, meta.launchVelocity, meta.gravitationalAcceleration or 0.001)
						handler.targetPoint = direction and from + direction * meta.launchVelocity or spot
					end
					rod:releaseChargeInput(rod.aimingMaid, function()
						return true
					end, nil)
					BW.state.fishCasts = (BW.state.fishCasts or 0) + 1
				end)
				setthreadidentity(8)
				if not ok then
					BW.state.fishProblem = tostring(problem)
				end
				task.wait(2.5)
				if entry.on and not (bobber and bobber.Parent == workspace and bobber:GetAttribute("WaitingForFish")) then
					table.insert(failed, spot)
				end
			end
		end)
	end)

	-- ── Blatant: InfiniteFly ──
	-- You fly without ever "flying": the real character is kept falling high in the sky (put back at height
	-- 195 each time it has dropped to where you appear to be), which is ordinary falling to the game, while
	-- your screen follows a stand-in at the height you steer with Space / Left Shift. You move sideways by
	-- walking in the air as usual. Switching off sets you down on the ground under the stand-in.
	feature("BwInfFly", "InfiniteFly", function(undo, entry)
		local character, root = body()
		if not root then
			error("not alive")
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		if workspace:Raycast(root.Position, Vector3.new(0, 250, 0), params) then
			error("cannot fly from under a roof")
		end
		local camera = workspace.CurrentCamera
		local start = root.Position
		local view = Instance.new("Part")
		view.Name = "BwInfFlyView"
		view.Anchored, view.CanCollide, view.CanQuery, view.CanTouch = true, false, false, false
		view.Transparency = 1
		view.Size = Vector3.new(1, 1, 1)
		view.CFrame = CFrame.new(root.Position + Vector3.new(0, 1.5, 0))
		view.Parent = workspace
		params.FilterDescendantsInstances = { character, view }
		-- the stand-in you see: a copy of your character that rides along at the steered height
		local ghost
		pcall(function()
			character.Archivable = true
			ghost = character:Clone()
			character.Archivable = false
			ghost.Name = "BwInfFlyGhost"
			for _, item in ipairs(ghost:GetDescendants()) do
				if item:IsA("BasePart") then
					item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch = true, false, false, false
				elseif item:IsA("LuaSourceContainer") or item:IsA("BillboardGui") then
					item:Destroy()
				end
			end
			ghost.Parent = workspace
			params.FilterDescendantsInstances = { character, view, ghost }
		end)
		local hidden = {}
		local function hide(item)
			if item:IsA("BasePart") or item:IsA("Decal") then
				hidden[item] = item.LocalTransparencyModifier
				item.LocalTransparencyModifier = 1
			end
		end
		for _, item in ipairs(character:GetDescendants()) do
			hide(item)
		end
		local added = character.DescendantAdded:Connect(hide)
		local oldSubject = camera.CameraSubject
		camera.CameraSubject = view
		local up, down = 0, 0
		local label
		local connections = {
			added,
			inputService.InputBegan:Connect(function(input)
				if inputService:GetFocusedTextBox() then
					return
				end
				if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
					up = 1
				elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL2 then
					down = -1
				end
			end),
			inputService.InputEnded:Connect(function(input)
				if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
					up = 0
				elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL2 then
					down = 0
				end
			end),
		}
		local viewY = view.Position.Y
		local landed = false
		local function land()
			if landed then
				return
			end
			landed = true
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
			local _, now = body()
			if now then
				local spot = workspace:Raycast(Vector3.new(now.Position.X, viewY + 2, now.Position.Z), Vector3.new(0, -600, 0), params)
				if not spot then
					toast("InfiniteFly", "Nothing to land on under you: you are falling from the sky.", 6)
				end
				if spot then
					-- a moment of real falling first, so the drop to the ground is not one instant jump
					local height = math.max(now.Position.Y - spot.Position.Y, 0)
					task.wait(math.min(math.sqrt(2 * height / workspace.Gravity) / 2.55, 1.2))
					local _, again = body()
					if again then
						Config.BwNoFall = true
						again.CFrame = CFrame.new(spot.Position + Vector3.new(0, 3.2, 0)) * again.CFrame.Rotation
						again.AssemblyLinearVelocity = Vector3.zero
					end
				end
			end
			for item, value in pairs(hidden) do
				if item.Parent then
					item.LocalTransparencyModifier = value
				end
			end
			if camera.CameraSubject == view then
				local humanoid = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
				camera.CameraSubject = humanoid or oldSubject
			end
			view:Destroy()
			if ghost then
				ghost:Destroy()
			end
			if label then
				label:Destroy()
			end
			BW.state.infFly = "landed"
		end
		undo(land)
		BW.state.infFly = "flying"
		table.insert(connections, runService.PreSimulation:Connect(function(delta)
			local _, now = body()
			if not now or now ~= root then
				Config.BwInfFly = false
				return
			end
			local position = now.Position
			if workspace:Raycast(position, Vector3.new(0, 250, 0), params) then
				BW.state.infFly = "forced landing (roof above)"
				Config.BwInfFly = false
				return
			end
			viewY += (up + down) * (tonumber(Config.BwInfFlySpeed) or 50) * delta
			-- never steer into the ground
			local floor = workspace:Raycast(Vector3.new(position.X, viewY + 3, position.Z), Vector3.new(0, -6, 0), params)
			if floor then
				viewY = math.max(viewY, floor.Position.Y + 3)
			end
			if position.Y <= viewY + 4 or workspace:Raycast(position, Vector3.new(0, -12, 0), params) then
				now.CFrame = CFrame.lookAlong(Vector3.new(position.X, math.max(195, viewY + 60), position.Z), now.CFrame.LookVector)
				BW.state.infFlyResets = (BW.state.infFlyResets or 0) + 1
			end
		end))
		table.insert(connections, runService.RenderStepped:Connect(function()
			local _, now = body()
			if not now then
				return
			end
			local spot = Vector3.new(now.Position.X, viewY, now.Position.Z)
			view.CFrame = CFrame.new(spot)
			if ghost and ghost.PrimaryPart then
				ghost:PivotTo(CFrame.new(spot - Vector3.new(0, 1.5, 0)) * now.CFrame.Rotation)
			end
			if Config.BwInfFlyDistance then
				if not label then
					label = Instance.new("ScreenGui")
					label.Name = "BwInfFly"
					label.ResetOnSpawn = false
					local text = Instance.new("TextLabel")
					text.AnchorPoint = Vector2.new(0.5, 0)
					text.Position = UDim2.new(0.5, 0, 0.5, 60)
					text.Size = UDim2.fromOffset(160, 20)
					text.BackgroundTransparency = 1
					text.TextColor3 = Color3.new(1, 1, 1)
					text.TextStrokeTransparency = 0.3
					text.Font = Enum.Font.GothamMedium
					text.TextSize = 18
					text.Parent = label
					label.Parent = guiRoot
				end
				label:FindFirstChildOfClass("TextLabel").Text = math.round((spot - start).Magnitude / 3) .. " blocks"
			elseif label then
				label:Destroy()
				label = nil
			end
		end))
	end)

	-- ── Utility: AutoMatchDodge ──
	-- Holds you on the loading screen of a match so you can leave before it counts. The hold itself is set up
	-- at the very top of this file (it has to be there before the game says it has loaded). This switch
	-- writes the file that arms it for the NEXT match, and in a held match decides when to load in:
	-- Manual waits for the Load button; Auto loads after the timeout unless a check says to dodge.
	feature("BwMatchDodge", "AutoMatchDodge", function(undo, entry)
		local hold = getgenv().BedWarsMatchHold
		assert(hold, "the hold was not set up at start")
		assert(hookmetamethod and getnamecallmethod and checkcaller, "this executor cannot hold the loading screen")
		pcall(function()
			if not isfolder("BedWars") then
				makefolder("BedWars")
			end
			writefile(hold.flag, "true")
		end)
		undo(function()
			pcall(writefile, hold.flag, "false")
			hold.release()
		end)
		BW.state.matchDodge = hold.held and "holding" or (hold.inMatch and "loaded (armed for the next match)" or "armed for the next match")
		if not hold.held then
			return
		end
		hold.claimed = true
		local function queue()
			local data = game:GetService("TeleportService"):GetLocalPlayerTeleportData()
			local match = type(data) == "table" and (data.match or data.customMatch)
			local name = match and match.queueType or Game.store():getState().Game.queueType or "bedwars_test"
			local meta
			pcall(function()
				meta = gameRequire(replicatedStorage.TS.game["queue-meta"]).QueueMeta[name]
			end)
			setthreadidentity(8)
			return name, meta
		end
		local profiles = {}
		--- My own simple strength figure for a player: win share in this queue, kills per death, rank, level.
		local function strength(player, queueName)
			local known = profiles[player]
			if known == nil then
				profiles[player] = false
				task.spawn(function()
					local ok, data = pcall(function()
						return Game.remotes():Get("RequestProfileData"):CallServer(player)
					end)
					local okRank, ranks = pcall(function()
						return Game.remotes():Get("FetchRanks"):CallServer({ player.UserId })
					end)
					setthreadidentity(8)
					profiles[player] = { data = ok and type(data) == "table" and data or {}, rank = okRank and type(ranks) == "table" and ranks[1] and ranks[1].rankDivision or 0 }
				end)
				return nil
			end
			if not known then
				return nil
			end
			local row = type(known.data.queues) == "table" and known.data.queues[queueName] or {}
			local wins, losses = tonumber(row.wins) or 0, tonumber(row.losses) or 0
			local kills, deaths = tonumber(row.kills) or 0, tonumber(row.deaths) or 0
			local share = (wins + 5) / (wins + losses + 10)
			return math.log(share / (1 - share)) + 0.5 * math.log((kills + 10) / (deaths + 10)) + 0.2 * (tonumber(known.rank) or 0) + 0.2 * math.log(1 + (tonumber(known.data.level) or 0))
		end
		local function check()
			local queueName, meta = queue()
			local ranked = meta ~= nil and meta.rankCategory ~= nil
			if Config.BwMatchDodgeRank and not ranked then
				return nil, true
			end
			local myTeam = me:GetAttribute("Team")
			if Config.BwMatchDodgeSkill then
				local mine = strength(me, queueName)
				local better = 0
				for _, player in ipairs(players:GetPlayers()) do
					local team = player:GetAttribute("Team")
					if player ~= me and team ~= nil and team ~= myTeam and not player:GetAttribute("Spectator") then
						local theirs = strength(player, queueName)
						if mine and theirs and mine < theirs then
							better += 1
						end
					end
				end
				if better > 1 then
					return 'Dodging because multiple opponents look "better" than you'
				end
			end
			if Config.BwMatchDodgePlayers and myTeam ~= nil then
				local friends = {}
				for name in tostring(Config.BwMatchDodgeList or ""):gmatch("[^,%s]+") do
					friends[name:lower()] = true
				end
				local mineCount, total, unknown, others = 1, 1, false, {}
				for _, player in ipairs(players:GetPlayers()) do
					if player ~= me and not player:GetAttribute("Spectator") then
						total += 1
						local team = player:GetAttribute("Team")
						if friends[player.Name:lower()] or team == myTeam then
							mineCount += 1
						elseif team == nil then
							unknown = true
						else
							others[team] = (others[team] or 0) + 1
						end
					end
				end
				local expected = 0
				for _, team in pairs(Game.store():getState().Game.teams or {}) do
					for _ in pairs(type(team) == "table" and team.members or {}) do
						expected += 1
					end
				end
				local largest = 0
				for _, count in pairs(others) do
					largest = math.max(largest, count)
				end
				if not unknown and total >= expected and mineCount < largest then
					return ("Dodging because you have fewer players (%d) than the enemy team (%d)"):format(mineCount, largest)
				end
			end
			return nil
		end
		BW.matchDodgeLoad = function()
			hold.release()
			BW.state.matchDodge = "loaded"
		end
		task.spawn(function()
			local deadline = hold.started + (tonumber(Config.BwMatchDodgeTimeout) or 45)
			while entry.on and hold.held do
				if Config.BwMatchDodgeMode == "Auto" then
					local ok, reason, notRanked = pcall(check)
					setthreadidentity(8)
					if not ok or notRanked then
						hold.release()
						break
					end
					if reason then
						BW.state.matchDodge = reason
						toast("AutoMatchDodge", reason .. ". Leave now and the match does not count.", 12)
						break
					end
					if os.clock() > deadline then
						hold.release()
						break
					end
				end
				task.wait(0.1)
			end
			if not hold.held and BW.state.matchDodge == "holding" then
				BW.state.matchDodge = "loaded"
			end
		end)
	end)

	-- ── Render: KitDisplay ──
	-- In the match draft (ranked) every player card gets that player's kit picture, the kits of their last 8
	-- games (newest first) and a party badge (P1, P2 ...) for players who are together: the match's party
	-- list, my own party, the same team in their recent games, or Roblox friends. The draft window is the
	-- PlayerGui's MatchDraftApp: Team1Column / Team2Column hold full cards, TeamsColumn holds compact rows.
	feature("BwKitDisplay", "KitDisplay", function(undo, entry)
		local kitMeta = gameRequire(replicatedStorage.TS.games.bedwars.kit["bedwars-kit-meta"]).BedwarsKitMeta
		local PARTY_COLOURS = { Color3.fromRGB(70, 196, 126), Color3.fromRGB(242, 179, 61), Color3.fromRGB(96, 165, 250), Color3.fromRGB(229, 72, 77), Color3.fromRGB(192, 132, 252), Color3.fromRGB(45, 212, 191) }
		local made, cards, histories, fetching, friends, seen, images = {}, {}, {}, {}, {}, {}, {}
		local function keep(instance)
			table.insert(made, instance)
			return instance
		end
		undo(function()
			for _, item in ipairs(made) do
				if typeof(item) == "RBXScriptConnection" then
					item:Disconnect()
				elseif typeof(item) == "Instance" then
					item:Destroy()
				end
			end
		end)
		local function kitOf(player)
			local playing = player:GetAttribute("PlayingAsKits")
			if type(playing) == "string" and playing ~= "" then
				local first = playing:match("^[^,]+")
				if first and first ~= "none" then
					return first
				end
			end
			local draft = Game.store():getState().Draft
			local id = tostring(player.UserId)
			local pick = draft and draft.teamData and draft.teamData.kitSelection and draft.teamData.kitSelection[id]
			if not pick and draft and type(draft.enemyTeamData) == "table" then
				for _, team in pairs(draft.enemyTeamData) do
					pick = type(team) == "table" and team.kitSelection and team.kitSelection[id]
					if pick then
						break
					end
				end
			end
			if type(pick) == "table" and type(pick.kit) == "string" and pick.kit ~= "" then
				return pick.kit
			end
			return "none"
		end
		local function setKit(image, player)
			local meta = kitMeta[kitOf(player)] or kitMeta.none
			local picture = meta and meta.renderImage or ""
			if image.Image ~= picture then
				image.Image = picture
			end
		end
		--- The kits of a player's last 8 games (newest first) and who shared their team in the last 5.
		local function history(player)
			local id = player.UserId
			if histories[id] then
				return histories[id]
			end
			local limit = os.clock() + 15
			while fetching[id] and os.clock() < limit and entry.on do
				task.wait(0.05)
			end
			if histories[id] then
				return histories[id]
			end
			fetching[id] = true
			local result = { kits = {}, mates = {} }
			pcall(function()
				local answer = Game.remotes():Get("RequestMatchHistory"):CallServer(player.Name)
				local list = type(answer) == "table" and answer.matchHistory
				if type(list) ~= "table" then
					return
				end
				table.sort(list, function(a, b)
					return (tonumber(a.matchStartTime) or 0) > (tonumber(b.matchStartTime) or 0)
				end)
				for index, match in ipairs(list) do
					if index > 8 then
						break
					end
					local kit, team = "none", nil
					for _, row in pairs(match.players or {}) do
						if row.playerInfo and row.playerInfo.userId == id then
							kit = row.bedwars and row.bedwars.kit or "none"
							team = row.teamId
							break
						end
					end
					if index <= 5 and team ~= nil and match.queueType ~= "bedwars_to1" then
						for _, row in pairs(match.players or {}) do
							local other = row.playerInfo and row.playerInfo.userId
							if other and other ~= id and row.teamId == team then
								result.mates[other] = true
							end
						end
					end
					table.insert(result.kits, kit)
				end
				histories[id] = result
			end)
			setthreadidentity(8)
			fetching[id] = nil
			return histories[id] or result
		end
		local function areFriends(a, b)
			local key = a.UserId < b.UserId and (a.UserId .. ":" .. b.UserId) or (b.UserId .. ":" .. a.UserId)
			if friends[key] == nil then
				local ok, yes = pcall(a.IsFriendsWith, a, b.UserId)
				friends[key] = ok and yes == true
			end
			return friends[key]
		end
		local function refreshParties(team)
			local members = {}
			for holder, card in pairs(cards) do
				if not holder.Parent or not card.frame.Parent then
					cards[holder] = nil
				elseif card.team == team then
					table.insert(members, card)
				end
			end
			if not Config.BwKitDisplayParties then
				for _, card in ipairs(members) do
					local badge = card.frame:FindFirstChild("PartyBadge")
					if badge then
						badge:Destroy()
					end
				end
				return
			end
			local parent, known = {}, {}
			for _, card in ipairs(members) do
				parent[card.player.UserId] = card.player.UserId
				known[card.player.UserId] = true
			end
			local function find(id)
				while parent[id] ~= id do
					id = parent[id]
				end
				return id
			end
			local function union(a, b)
				if known[a] and known[b] then
					local x, y = find(a), find(b)
					if x ~= y then
						parent[math.max(x, y)] = math.min(x, y)
					end
				end
			end
			local matches = Game.controller("MatchController")
			if matches and type(matches.parties) == "table" then
				for _, party in pairs(matches.parties) do
					if type(party) == "table" and type(party.members) == "table" and #party.members >= 2 then
						for index = 2, #party.members do
							if type(party.members[1]) == "number" and type(party.members[index]) == "number" then
								union(party.members[1], party.members[index])
							end
						end
					end
				end
			end
			local mine = Game.store():getState().Party
			if type(mine) == "table" and type(mine.leader) == "table" and type(mine.members) == "table" then
				for _, member in pairs(mine.members) do
					if type(member) == "table" and type(member.userId) == "number" and type(mine.leader.userId) == "number" then
						union(mine.leader.userId, member.userId)
					end
				end
			end
			for first = 1, #members do
				for second = first + 1, #members do
					local a, b = members[first].player, members[second].player
					local ha, hb = histories[a.UserId], histories[b.UserId]
					if (ha and ha.mates[b.UserId]) or (hb and hb.mates[a.UserId]) or areFriends(a, b) then
						union(a.UserId, b.UserId)
					end
				end
			end
			local sizes, order = {}, {}
			for _, card in ipairs(members) do
				local root = find(card.player.UserId)
				sizes[root] = (sizes[root] or 0) + 1
			end
			for root, size in pairs(sizes) do
				if size >= 2 then
					table.insert(order, root)
				end
			end
			table.sort(order)
			local number = {}
			for index, root in ipairs(order) do
				number[root] = index
			end
			for _, card in ipairs(members) do
				local index = number[find(card.player.UserId)]
				local badge = card.frame:FindFirstChild("PartyBadge")
				if not index then
					if badge then
						badge:Destroy()
					end
				else
					if not badge then
						badge = keep(Instance.new("TextLabel"))
						badge.Name = "PartyBadge"
						badge.BackgroundTransparency = 0.15
						badge.BorderSizePixel = 0
						badge.Font = Enum.Font.GothamBold
						badge.TextColor3 = Color3.fromRGB(15, 17, 23)
						if card.compact then
							badge.LayoutOrder = 2
							badge.Size = UDim2.fromOffset(22, 15)
							badge.TextSize = 9
							badge.ZIndex = 7
						else
							badge.AnchorPoint = Vector2.new(0, 1)
							badge.Position = UDim2.new(0, 6, 1, -6)
							badge.Size = UDim2.fromOffset(26, 16)
							badge.TextSize = 10
							badge.ZIndex = 6
						end
						local corner = Instance.new("UICorner")
						corner.CornerRadius = UDim.new(0, 4)
						corner.Parent = badge
						badge.Parent = card.frame
					end
					badge.BackgroundColor3 = PARTY_COLOURS[(index - 1) % #PARTY_COLOURS + 1]
					badge.Text = "P" .. index
				end
			end
			BW.state.kitDisplayParties = #order
		end
		local function previousKits(frame, player, team, compact)
			local old = frame:FindFirstChild("PreviousKits")
			if old then
				old:Destroy()
			end
			if not Config.BwKitDisplayPrevious and not Config.BwKitDisplayParties then
				return
			end
			local data = history(player)
			if not entry.on or not frame.Parent then
				return
			end
			if Config.BwKitDisplayParties then
				refreshParties(team)
			end
			if not Config.BwKitDisplayPrevious or #data.kits == 0 then
				return
			end
			local row = keep(Instance.new("Frame"))
			row.Name = "PreviousKits"
			row.BackgroundTransparency = 1
			row.BorderSizePixel = 0
			row.ClipsDescendants = true
			if compact then
				row.LayoutOrder = 3
				row.Size = UDim2.fromScale(2.8, 0.84)
				row.SizeConstraint = Enum.SizeConstraint.RelativeYY
				row.ZIndex = 6
			else
				row.AnchorPoint = Vector2.new(0.5, 0)
				row.Position = UDim2.fromScale(0.5, 0.03)
				row.Size = UDim2.fromScale(0.86, 0.24)
				row.ZIndex = 3
			end
			local layout = Instance.new("UIListLayout")
			layout.FillDirection = Enum.FillDirection.Horizontal
			layout.HorizontalAlignment = compact and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center
			layout.VerticalAlignment = Enum.VerticalAlignment.Center
			layout.Padding = UDim.new(0, compact and 1 or 2)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = row
			for index, kit in ipairs(data.kits) do
				local meta = kitMeta[kit:match("^[^,]+") or kit] or kitMeta.none
				local picture = Instance.new("ImageLabel")
				picture.Name = "Kit" .. index
				picture.LayoutOrder = index
				picture.Size = UDim2.fromScale(1, 1)
				picture.SizeConstraint = Enum.SizeConstraint.RelativeYY
				picture.BackgroundTransparency = 1
				picture.Image = meta and meta.renderImage or ""
				picture.ScaleType = Enum.ScaleType.Fit
				picture.ZIndex = compact and 6 or 4
				picture.Parent = row
				local order = Instance.new("TextLabel")
				order.Name = "Order"
				order.BackgroundTransparency = 1
				order.Position = UDim2.fromOffset(1, 1)
				order.Size = compact and UDim2.fromOffset(9, 9) or UDim2.fromOffset(13, 13)
				order.Font = Enum.Font.GothamBold
				order.Text = tostring(index)
				order.TextColor3 = Color3.new(1, 1, 1)
				order.TextSize = compact and 7 or 9
				order.ZIndex = compact and 7 or 5
				order.Parent = picture
			end
			row.Parent = frame
		end
		local function playerNamed(name, holder)
			for _, player in ipairs(players:GetPlayers()) do
				if player.Name == name or player.DisplayName == name or player:GetAttribute("DisguiseDisplayName") == name then
					return player
				end
			end
			local render = holder:FindFirstChild("PlayerRender", true)
			local id = render and render:IsA("ImageLabel") and tonumber(render.Image:match("id=(%d+)"))
			return id and players:GetPlayerByUserId(id) or nil
		end
		--- A full card in Team1Column / Team2Column.
		local function fullCard(holder, team)
			task.wait(0.3)
			local label = holder:FindFirstChild("PlayerName", true)
			if not entry.on or not holder.Parent or not (label and label:IsA("TextLabel")) then
				return
			end
			local name = label:GetAttribute("NickHiderOriginalText") or label.Text
			local player = playerNamed(name, holder)
			local first = holder:FindFirstChild("1")
			local frame = first and first:FindFirstChild("MatchDraftPlayerCard")
			if not player or not frame then
				return
			end
			local image = frame:FindFirstChild("KitImage")
			if not image then
				image = keep(Instance.new("ImageLabel"))
				image.Name = "KitImage"
				image.BackgroundTransparency = 1
				image.AnchorPoint = Vector2.new(1, 0.5)
				image.Position = UDim2.fromScale(1.05, 0.5)
				image.Size = UDim2.fromScale(1.5, 1.5)
				image.ImageTransparency = 0.4
				image.ScaleType = Enum.ScaleType.Crop
				local ratio = Instance.new("UIAspectRatioConstraint")
				ratio.AspectRatio = 1
				ratio.Parent = image
				image.Parent = frame
			end
			cards[holder] = { frame = frame, player = player, team = team, compact = false }
			images[image] = player
			setKit(image, player)
			BW.state.kitDisplayCards = (BW.state.kitDisplayCards or 0) + 1
			keep(player:GetAttributeChangedSignal("PlayingAsKits"):Connect(function()
				if entry.on and image.Parent then
					setKit(image, player)
				end
			end))
			keep(label:GetPropertyChangedSignal("Text"):Once(function()
				task.spawn(fullCard, holder, team)
			end))
			task.spawn(previousKits, frame, player, team, false)
		end
		--- A compact row entry (a PlayerRender picture) in the many-teams layout.
		local function compactCard(render, team)
			task.wait(0.2)
			if not entry.on or not render.Parent or seen[render] then
				return
			end
			local id = tonumber(render.Image:match("id=(%d+)"))
			local player = id and players:GetPlayerByUserId(id)
			if not player then
				keep(render:GetPropertyChangedSignal("Image"):Once(function()
					task.spawn(compactCard, render, team)
				end))
				return
			end
			seen[render] = true
			local row = render:FindFirstChild("KitDisplayRow")
			if not row then
				row = keep(Instance.new("Frame"))
				row.Name = "KitDisplayRow"
				row.AnchorPoint = Vector2.new(0, 0.5)
				row.Position = UDim2.new(1, 4, 0.5, 0)
				row.Size = UDim2.fromScale(4.8, 1)
				row.SizeConstraint = Enum.SizeConstraint.RelativeYY
				row.BackgroundTransparency = 1
				row.ZIndex = 6
				local layout = Instance.new("UIListLayout")
				layout.FillDirection = Enum.FillDirection.Horizontal
				layout.VerticalAlignment = Enum.VerticalAlignment.Center
				layout.Padding = UDim.new(0, 3)
				layout.SortOrder = Enum.SortOrder.LayoutOrder
				layout.Parent = row
				row.Parent = render
			end
			local image = row:FindFirstChild("KitImage")
			if not image then
				image = Instance.new("ImageLabel")
				image.Name = "KitImage"
				image.LayoutOrder = 1
				image.Size = UDim2.fromScale(1, 1)
				image.SizeConstraint = Enum.SizeConstraint.RelativeYY
				image.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
				image.BackgroundTransparency = 0.35
				image.BorderSizePixel = 0
				image.ScaleType = Enum.ScaleType.Fit
				image.ZIndex = 6
				image.Parent = row
			end
			cards[render] = { frame = row, player = player, team = team, compact = true }
			images[image] = player
			setKit(image, player)
			BW.state.kitDisplayCards = (BW.state.kitDisplayCards or 0) + 1
			task.spawn(previousKits, row, player, team, true)
		end
		local function watchApp(app)
			if app.Name ~= "MatchDraftApp" or seen[app] then
				return
			end
			seen[app] = true
			BW.state.kitDisplayApp = true
			local function column(object)
				if seen[object] then
					return
				end
				if object.Name == "Team1Column" or object.Name == "Team2Column" then
					seen[object] = true
					keep(object.ChildAdded:Connect(function(child)
						task.spawn(fullCard, child, object.Name)
					end))
					for _, child in ipairs(object:GetChildren()) do
						task.spawn(fullCard, child, object.Name)
					end
				end
			end
			local function look(object)
				if object.Name == "Team1Column" or object.Name == "Team2Column" then
					column(object)
				elseif object.Name == "PlayerRender" and object:IsA("ImageLabel") and not object:FindFirstAncestor("MatchDraftPlayerCard") then
					-- the row it sits in tells the team
					local rowName = "Multi"
					local step = object.Parent
					while step and step ~= app do
						local teamLabel = step:FindFirstChild("TeamName", true)
						if teamLabel and teamLabel:IsA("TextLabel") then
							rowName = "Multi_" .. teamLabel.Text
							break
						end
						step = step.Parent
					end
					task.spawn(compactCard, object, rowName)
				end
			end
			keep(app.DescendantAdded:Connect(look))
			for _, object in ipairs(app:GetDescendants()) do
				look(object)
			end
		end
		-- picks change during the draft: every shown picture follows the store's Draft state
		local changed = Game.store().changed:connect(function(now, before)
			if not entry.on or now.Draft == before.Draft then
				return
			end
			for image, player in pairs(images) do
				if image.Parent then
					setKit(image, player)
				else
					images[image] = nil
				end
			end
		end)
		undo(function()
			pcall(function()
				changed:disconnect()
			end)
		end)
		local gui = me:FindFirstChildOfClass("PlayerGui")
		if gui then
			local app = gui:FindFirstChild("MatchDraftApp")
			if app then
				watchApp(app)
			end
			keep(gui.ChildAdded:Connect(watchApp))
		end
	end)

	-- ── Kits: KitESP ──
	-- Icons on the things your kit cares about (bees, tree orbs, stars, hidden metal ...), for every kit you have
	-- (both in Kit Fusion: the PlayingAsKits attribute). Each kit names a CollectionService tag (or a folder in
	-- workspace) and the item whose picture is shown.
	local KIT_OBJECTS = {
		alchemist = { tag = "alchemist_ingedients", icon = "wild_flower" },
		beekeeper = { tag = "bee", icon = "bee" },
		bigman = { tag = "treeOrb", icon = "natures_essence_1" },
		black_market_trader = { tag = "shadow_coin", icon = "shadow_coin" },
		gargoyle = { tag = "gargoyle_statue", icon = "gargoyle_statue", also = "GargoyleStatueFigure" },
		ghost_catcher = { tag = "ghost", icon = "ghost_orb" },
		jailor = { tag = "jailor_soul", icon = "spirit" },
		metal_detector = { tag = "hidden-metal", icon = "iron" },
		sheep_herder = { folder = "SheepModel", icon = "purple_hay_bale" },
		sorcerer = { tag = "alchemy_crystal", icon = "wild_flower" },
		spirit_gardener = { tag = "spirit_gardener_energy", icon = "spirit" },
		star_collector = { tag = "stars", icon = "crit_star" },
		taliyah = { tag = "HarvestableCrop", icon = "chicken_egg_block", named = "chicken_egg_block" },
	}
	BW.kitObjects = KIT_OBJECTS
	local function myKit()
		local state = Game.store():getState()
		return state.Bedwars and state.Bedwars.kit
	end
	BW.myKit = myKit
	feature("BwKitEsp", "KitESP", function(undo, entry)
		local collection = game:GetService("CollectionService")
		local tags, watchers, watching = {}, {}, ""
		local function partOf(object)
			if object:IsA("BasePart") then
				return object
			end
			if object:IsA("Model") then
				return object.PrimaryPart or object:FindFirstChild("Root") or object:FindFirstChildWhichIsA("BasePart", true)
			end
			return object:FindFirstChildWhichIsA("BasePart", true)
		end
		local function remove(object)
			local made = tags[object]
			if made then
				made.gui:Destroy()
				if made.box then
					made.box:Destroy()
				end
				tags[object] = nil
			end
		end
		local function add(object, icon)
			if tags[object] then
				return
			end
			local part = partOf(object)
			if not part then
				return
			end
			local meta = Game.items()[icon]
			local image = meta and meta.image or (icon:sub(1, 13) == "rbxassetid://" and icon or "")
			local gui = Instance.new("BillboardGui")
			gui.Name = "BwKitEsp"
			gui.AlwaysOnTop = true
			gui.Adornee = part
			gui.Size = UDim2.fromOffset(120, 60)
			local picture = Instance.new("ImageLabel")
			picture.BackgroundTransparency = 1
			picture.AnchorPoint = Vector2.new(0.5, 1)
			picture.Position = UDim2.fromScale(0.5, 1)
			picture.Image = image
			picture.Parent = gui
			local distance = Instance.new("TextLabel")
			distance.BackgroundTransparency = 1
			distance.AnchorPoint = Vector2.new(0.5, 1)
			distance.Size = UDim2.new(1, 0, 0, 16)
			distance.Font = Enum.Font.GothamMedium
			distance.Parent = gui
			gui.Parent = guiRoot
			tags[object] = { gui = gui, picture = picture, distance = distance, part = part, object = object }
			BW.state.kitEspSeen = (BW.state.kitEspSeen or 0) + 1
		end
		local function clear()
			for _, connection in ipairs(watchers) do
				connection:Disconnect()
			end
			table.clear(watchers)
			for object in pairs(tags) do
				remove(object)
			end
		end
		undo(clear)
		local function watch(info)
			if info.folder then
				local function bind(folder)
					table.insert(watchers, folder.ChildAdded:Connect(function(child)
						add(child, info.icon)
					end))
					table.insert(watchers, folder.ChildRemoved:Connect(remove))
					for _, child in ipairs(folder:GetChildren()) do
						add(child, info.icon)
					end
				end
				local folder = workspace:FindFirstChild(info.folder)
				if folder then
					bind(folder)
				end
				table.insert(watchers, workspace.ChildAdded:Connect(function(child)
					if child.Name == info.folder then
						bind(child)
					end
				end))
				return
			end
			for _, tagName in ipairs({ info.tag, info.also }) do
				table.insert(watchers, collection:GetInstanceAddedSignal(tagName):Connect(function(object)
					if not info.named or object.Name == info.named then
						add(object, info.icon)
					end
				end))
				table.insert(watchers, collection:GetInstanceRemovedSignal(tagName):Connect(remove))
				for _, object in ipairs(collection:GetTagged(tagName)) do
					if not info.named or object.Name == info.named then
						add(object, info.icon)
					end
				end
			end
		end
		-- which kits count: mine, both in Kit Fusion, plus the three "show anyway" switches
		task.spawn(function()
			while entry.on and B.alive do
				local wanted, seen = {}, {}
				local fusion = me:GetAttribute("PlayingAsKits")
				for name in (tostring(myKit() or "") .. "," .. (type(fusion) == "string" and fusion or "")):gmatch("[^,]+") do
					if name ~= "none" and KIT_OBJECTS[name] and not seen[name] then
						seen[name] = true
						table.insert(wanted, name)
					end
				end
				for name, on in pairs({ gargoyle = Config.BwKitEspGargoyle, taliyah = Config.BwKitEspTaliyah, spirit_gardener = Config.BwKitEspGrove }) do
					if on and not seen[name] then
						seen[name] = true
						table.insert(wanted, name)
					end
				end
				if BW.kitEspTest and KIT_OBJECTS[BW.kitEspTest] and not seen[BW.kitEspTest] then
					table.insert(wanted, BW.kitEspTest)
				end
				table.sort(wanted)
				local key = table.concat(wanted, ",")
				if key ~= watching then
					watching = key
					clear()
					for _, name in ipairs(wanted) do
						watch(KIT_OBJECTS[name])
					end
					BW.state.kitEspKits = key
				end
				task.wait(1)
			end
		end)
		undo(runService.RenderStepped:Connect(function()
			local _, root = body()
			local scale = tonumber(Config.BwKitEspScale) or 1
			local iconSize = 28 * scale * (tonumber(Config.BwKitEspIconScale) or 1)
			local textSize = 13 * scale * (tonumber(Config.BwKitEspDistanceScale) or 1)
			local textColor = Color3.fromHSV(tonumber(Config.BwKitEspDistanceHue) or 0, tonumber(Config.BwKitEspDistanceSat) or 0, 0.85)
			local boxColor = Color3.fromHSV(tonumber(Config.BwKitEspBoxHue) or 0, tonumber(Config.BwKitEspBoxSat) or 0, tonumber(Config.BwKitEspBoxVal) or 1)
			for object, made in pairs(tags) do
				if not object.Parent or not made.part.Parent then
					remove(object)
					continue
				end
				local shown = object:IsDescendantOf(workspace)
				made.gui.Enabled = shown
				made.picture.Size = UDim2.fromOffset(iconSize, iconSize)
				local label = made.distance
				label.Visible = Config.BwKitEspDistance and root ~= nil
				if label.Visible then
					label.Position = UDim2.new(0.5, 0, 1, -iconSize - 2)
					label.TextSize = textSize
					label.TextColor3 = textColor
					label.TextStrokeTransparency = Config.BwKitEspShadow and 0.3 or 1
					label.Text = math.floor((made.part.Position - root.Position).Magnitude) .. "m"
				end
				-- Boxes: Full = square outline, Rounded = the same with round corners, Corners = a thin dashed look
				if Config.BwKitEspBoxes and shown then
					local style = Config.BwKitEspBoxStyle
					if not made.box or made.style ~= style then
						if made.box then
							made.box:Destroy()
						end
						local box = Instance.new("BillboardGui")
						box.Name = "BwKitEspBox"
						box.AlwaysOnTop = true
						box.Adornee = made.part
						local frame = Instance.new("Frame")
						frame.BackgroundTransparency = 1
						frame.Size = UDim2.fromScale(1, 1)
						frame.Parent = box
						local line = Instance.new("UIStroke")
						line.Parent = frame
						if style == "Rounded" then
							local corner = Instance.new("UICorner")
							corner.CornerRadius = UDim.new(0.25, 0)
							corner.Parent = frame
						elseif style == "Corners" then
							-- only the corners stay: a gradient hides the middle of every side
							local gradient = Instance.new("UIGradient")
							gradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.24, 0), NumberSequenceKeypoint.new(0.25, 1), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(0.76, 0), NumberSequenceKeypoint.new(1, 0) })
							gradient.Parent = line
						end
						box.Parent = guiRoot
						made.box, made.style, made.line = box, style, line
					end
					local size = object:IsA("Model") and object:GetExtentsSize() or made.part.Size
					made.box.Size = UDim2.fromScale(math.max(size.X, size.Z) + 0.5, size.Y + 0.5)
					made.line.Color = boxColor
					made.line.Thickness = math.clamp(math.floor(tonumber(Config.BwKitEspBoxThickness) or 1), 1, 4)
				elseif made.box then
					made.box:Destroy()
					made.box, made.style, made.line = nil, nil, nil
				end
			end
		end))
	end)

	--- `who` is either a module's option prefix (uses its target options) or a plain "also NPCs" flag.
	local function kitList(range, who)
		if type(who) == "string" then
			return kitTargets(who, range)
		end
		return targets(range, who == true or BW.testNpcs == true)
	end
	-- ── Kits: handlers (one feature per kit; each needs that kit's item, most also need the kit itself) ──
	local function kitSwitch(tool, legit)
		local before = hand()
		if before ~= tool then
			pcall(function()
				Game.remotes():Get("SetInvItem"):CallServerAsync({ hand = tool }):await()
			end)
			setthreadidentity(8)
			if legit then
				selectOnHotbar(tool)
			end
		end
		return before
	end
	local function kitBack(before, tool, legit)
		if before and before ~= tool and before.Parent then
			pcall(function()
				Game.remotes():Get("SetInvItem"):CallServerAsync({ hand = before })
			end)
			setthreadidentity(8)
			if legit then
				selectOnHotbar(before)
			end
		end
	end

	-- Triton: when you fall fast with nothing under you, the trident is thrown at ground nearby and pulls you there.
	feature("BwKitTriton", "Triton", function(undo, entry)
		local params = RaycastParams.new()
		params.RespectCanCollide = true
		params.FilterType = Enum.RaycastFilterType.Include
		local down = Vector3.new(0, -400, 0)
		--- Ground near a point: rings of 12 directions, nearest ring first.
		local function nearGround(origin)
			local top = origin + Vector3.new(0, 30, 0)
			for ring = 1, math.floor((tonumber(Config.BwKitTritonSearch) or 40) / 4) do
				for step = 0, 11 do
					local angle = math.rad(step * 30)
					local hit = workspace:Raycast(top + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (ring * 4), down, params)
					if hit then
						return hit.Position
					end
				end
			end
			return nil
		end
		task.spawn(function()
			local readyAt, lastStand = 0, nil
			while entry.on and B.alive do
				task.wait(0.1)
				local character, root, life = body()
				local map = workspace:FindFirstChild("Map")
				local held = hand()
				if not (root and map) or os.clock() < readyAt or (Config.BwKitTritonHeld and not (held and held.Name == "harpoon")) then
					continue
				end
				params.FilterDescendantsInstances = { map }
				if life.FloorMaterial ~= Enum.Material.Air then
					lastStand = root.Position
				end
				if root.AssemblyLinearVelocity.Y > -(tonumber(Config.BwKitTritonSpeed) or 60) or workspace:Raycast(root.Position, down, params) then
					continue
				end
				local item = carried("harpoon")
				local spot = item and (nearGround(root.Position) or (lastStand and nearGround(lastStand)))
				local meta = Game.projectileMeta().harpoon_projectile
				if not (spot and meta) then
					continue
				end
				local origin = root.Position + Vector3.new(0, 1.5, 0)
				local direction = ballistic(origin, spot, Vector3.zero, meta.launchVelocity, meta.gravitationalAcceleration or 196.2)
				if not direction then
					continue
				end
				local source = Game.items().harpoon and Game.items().harpoon.projectileSource
				readyAt = os.clock() + (source and source.fireDelaySec or 8)
				local legit = Config.BwKitTritonLegit ~= false
				local before = kitSwitch(item.tool, legit)
				local ok, result = pcall(function()
					local ids = Game.idUtil()
					return Game.remotes():Get("ProjectileFire"):CallServer(item.tool, nil, "harpoon_projectile", origin, root.Position, direction * meta.launchVelocity, ids.generateId(8), { shotId = ids.generateId(8), drawDurationSec = 1 }, workspace:GetServerTimeNow() - 0.045)
				end)
				setthreadidentity(8)
				BW.state.tritonThrows = (BW.state.tritonThrows or 0) + 1
				BW.state.tritonAccepted = ok and type(result) == "table" and result.accepted == true
				if Config.BwKitTritonBack ~= false then
					task.wait(between("BwKitTritonBackLow", "BwKitTritonBackHigh"))
					kitBack(before, item.tool, legit)
				end
			end
		end)
	end)

	-- Melody: plays the guitar for whoever on your team (you included) is hurt and lowest.
	feature("BwKitMelody", "Melody", function(undo, entry)
		local client = Game.remotes()
		undo(function()
			pcall(function()
				client:Get("StopPlayingGuitar"):SendToServer()
			end)
		end)
		local cooldown = 1
		pcall(function()
			cooldown = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits.melody["melody-kit-balance"]).MelodyKitBalance.HEAL_COOLDOWN
		end)
		setthreadidentity(8)
		task.spawn(function()
			local readyAt = 0
			while entry.on and B.alive do
				task.wait(0.1)
				local character, root = body()
				local guitar = carried("guitar")
				if not (root and guitar) or os.clock() < readyAt then
					continue
				end
				local lowest, who = math.huge, nil
				local health, most = character:GetAttribute("Health") or 100, character:GetAttribute("MaxHealth") or 100
				if Config.BwKitMelodySelf ~= false and health < most then
					lowest, who = health, character
				end
				if Config.BwKitMelodyTeam ~= false then
					local range = tonumber(Config.BwKitMelodyRange) or 51
					for _, player in ipairs(players:GetPlayers()) do
						local theirs = player.Character
						local theirRoot = theirs and theirs.PrimaryPart
						local theirHealth = theirs and theirs:GetAttribute("Health")
						if player ~= me and theirRoot and theirHealth and theirHealth > 0 and theirHealth < (theirs:GetAttribute("MaxHealth") or 100) and theirHealth < lowest and team(player) == team(me) and (theirRoot.Position - root.Position).Magnitude <= range then
							lowest, who = theirHealth, theirs
						end
					end
				end
				if not who then
					continue
				end
				local before
				if Config.BwKitMelodyHotbar then
					before = hand()
					selectOnHotbar(guitar.tool)
				end
				readyAt = os.clock() + cooldown
				pcall(function()
					client:Get("PlayGuitar"):SendToServer({ healTarget = who })
				end)
				setthreadidentity(8)
				BW.state.melodyHeals = (BW.state.melodyHeals or 0) + 1
				if before and Config.BwKitMelodyBack ~= false and before ~= guitar.tool and before.Parent then
					selectOnHotbar(before)
				end
			end
		end)
	end)

	-- Smoke: pops a smoke bomb when you are low and an enemy is close.
	feature("BwKitSmoke", "Smoke", function(undo, entry)
		task.spawn(function()
			local readyAt = 0
			while entry.on and B.alive do
				task.wait(0.1)
				local character, root = body()
				local bomb = carried("smoke_bomb")
				if not (root and bomb) or os.clock() < readyAt then
					continue
				end
				local health, most = character:GetAttribute("Health") or 100, character:GetAttribute("MaxHealth") or 100
				if health > most * (tonumber(Config.BwKitSmokeHealth) or 50) / 100 or #kitTargets("BwKitSmoke", tonumber(Config.BwKitSmokeRange) or 25) == 0 then
					continue
				end
				readyAt = os.clock() + (tonumber(Config.BwKitSmokeDelay) or 5)
				local ok, result = pcall(function()
					return Game.remotes():Get("ConsumeItem"):CallServer({ item = bomb.tool })
				end)
				setthreadidentity(8)
				BW.state.smokeUsed = (BW.state.smokeUsed or 0) + 1
				BW.state.smokeAnswer = tostring(ok and result)
			end
		end)
	end)

	-- Ember: releases the infernal saber's charged blast whenever an enemy is in range.
	feature("BwKitEmber", "Ember", function(undo, entry)
		local release = Game.remotes():Get("HellBladeRelease")
		task.spawn(function()
			local last = 0
			while entry.on and B.alive do
				runService.Heartbeat:Wait()
				local _, root = body()
				local saber = carried("infernal_saber")
				local now = os.clock()
				if not (root and saber) or now - last < (tonumber(Config.BwKitEmberDelay) or 0.1) or (Config.BwKitEmberHeld and hand() ~= saber.tool) then
					continue
				end
				if #kitTargets("BwKitEmber", tonumber(Config.BwKitEmberRange) or 22) == 0 then
					continue
				end
				last = now
				pcall(function()
					release:SendToServer({ chargeTime = 1, weapon = saber.tool, player = me })
				end)
				setthreadidentity(8)
				BW.state.emberBlasts = (BW.state.emberBlasts or 0) + 1
			end
		end)
	end)

	-- Beekeeper: catches bees in range with the net, and puts carried bees into your own hives.
	feature("BwKitBeekeeper", "Beekeeper", function(undo, entry)
		local collection = game:GetService("CollectionService")
		task.spawn(function()
			local tried = setmetatable({}, { __mode = "k" })
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				if not root then
					continue
				end
				local held = hand()
				local net = carried("bee_net")
				if Config.BwKitBeeCollect ~= false and (not Config.BwKitBeeHeld or (held and held.Name == "bee_net")) then
					local range = tonumber(Config.BwKitBeeRange) or 20
					local before, switched
					for _, bee in ipairs(collection:GetTagged("bee")) do
						local part = bee.PrimaryPart or bee:FindFirstChild("Root")
						if part and (part.Position - root.Position).Magnitude <= range and (tried[bee] or 0) < os.clock() then
							-- the server ignores the catch without the net in hand
							if Config.BwKitBeeSwitch ~= false and net and not switched and hand() ~= net.tool then
								before = kitSwitch(net.tool, false)
								switched = true
							end
							tried[bee] = os.clock() + 3
							pcall(function()
								Game.remotes():Get("PickUpBee"):SendToServer({ beeId = bee:GetAttribute("BeeId") })
							end)
							setthreadidentity(8)
							BW.state.beesCaught = (BW.state.beesCaught or 0) + 1
							task.wait(tonumber(Config.BwKitBeeDelay) or 0.1)
						end
					end
					if switched then
						task.wait(0.05)
						kitBack(before, net.tool, false)
					end
				end
				if Config.BwKitBeeDeposit and carried("bee") and type(fireproximityprompt) == "function" then
					local range = tonumber(Config.BwKitBeeDepositRange) or 14
					for _, hive in ipairs(collection:GetTagged("beehive")) do
						if not carried("bee") then
							break
						end
						if hive:IsA("BasePart") and (hive.Position - root.Position).Magnitude <= range and (hive:GetAttribute("Level") or 0) < 10 and hive:GetAttribute("PlacedByUserId") == me.UserId then
							local prompt = hive:FindFirstChildWhichIsA("ProximityPrompt")
							if prompt then
								task.spawn(pcall, fireproximityprompt, prompt)
								BW.state.beesDeposited = (BW.state.beesDeposited or 0) + 1
								task.wait(tonumber(Config.BwKitBeeDepositDelay) or 0.1)
							end
						end
					end
				end
			end
		end)
	end)

	-- Pyro: buys the flamethrower's upgrades (heat, range, power) as soon as you carry the embers for the next tier.
	feature("BwKitPyro", "Pyro", function(undo, entry)
		local meta = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits.pyro["flamethrower-upgrade"]).FlamethrowerUpgradeMeta
		assert(type(meta) == "table", "flamethrower upgrade list not found")
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.1)
				local thrower = carried("flamethrower")
				if not thrower then
					continue
				end
				for _, upgrade in ipairs({ "heat", "range", "power" }) do
					if Config["BwKitPyro" .. upgrade] ~= false and meta[upgrade] then
						local level = thrower.tool:GetAttribute(upgrade) or -1
						local nextTier = level < 3 and meta[upgrade].tiers[level + 2]
						local purse, amount
						if nextTier then
							purse, amount = carried(nextTier.currency)
						end
						if nextTier and purse and (amount or 0) >= nextTier.price then
							local ok, result = pcall(function()
								return Game.remotes():Get("UpgradeFlamethrower"):CallServer(upgrade)
							end)
							setthreadidentity(8)
							BW.state.pyroBuys = (BW.state.pyroBuys or 0) + 1
							BW.state.pyroAnswer = upgrade .. ": " .. tostring(ok and result)
							-- refused (not playing Pyro): ask again only every few seconds
							task.wait((ok and result) and math.max(tonumber(Config.BwKitPyroDelay) or 0.1, 0.05) or 3)
						end
					end
				end
			end
		end)
	end)

	--- The first enemy in range that is in front of me (within 60 degrees of where I face).
	local function kitFacing(range, npcs)
		local _, root = body()
		if not root then
			return nil
		end
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		for _, target in ipairs(kitList(range, npcs)) do
			local flat = Vector3.new(target.part.Position.X - root.Position.X, 0, target.part.Position.Z - root.Position.Z)
			if look.Magnitude < 0.01 or flat.Magnitude < 0.01 or look.Unit:Dot(flat.Unit) >= 0.5 then
				return target
			end
		end
		return nil
	end
	local function swungJustNow(window)
		local sword = Game.controller("SwordController")
		return sword and type(sword.lastSwing) == "number" and tick() - sword.lastSwing < window
	end

	-- Lasso: right after you swing at someone in front of you, the lasso is thrown at them and your item comes back.
	feature("BwKitLasso", "Lasso", function(undo, entry)
		local watching = {}
		undo(function()
			for connection in pairs(watching) do
				connection:Disconnect()
			end
		end)
		task.spawn(function()
			local readyAt = 0
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				local held, _, kind = hand()
				local lasso = carried("lasso")
				if not (root and lasso) or os.clock() < readyAt or not (kind == "sword" or (held and held.Name == "lasso")) or not (swungJustNow(0.3) or BW.kitTestSwing) then
					continue
				end
				local target = kitFacing(tonumber(Config.BwKitLassoRange) or 22, "BwKitLasso")
				local meta = Game.projectileMeta().lasso
				local source = Game.items().lasso and Game.items().lasso.projectileSource
				if not (target and meta and source) then
					continue
				end
				readyAt = os.clock() + 0.5
				local before = kitSwitch(lasso.tool, true)
				task.wait(math.max(me:GetNetworkPing() * 2, 0.05))
				_, root = body()
				if not (entry.on and root and target.part.Parent) then
					continue
				end
				local gravity = meta.gravitationalAcceleration or 196.2
				local origin = root.Position + Vector3.new(0, 1.5, 0)
				local direction, time = ballistic(origin, target.part.Position, target.part.AssemblyLinearVelocity, meta.launchVelocity, gravity)
				if direction then
					local ids = Game.idUtil()
					local shot = ids.generateId(8)
					local velocity = direction * meta.launchVelocity
					local projectile = type(source.projectileType) == "function" and source.projectileType("lasso") or "lasso"
					task.spawn(pcall, function()
						Game.remotes():Get("ProjectileFire"):CallServer(lasso.tool, "lasso", projectile, origin, root.Position, velocity, shot, { shotId = ids.generateId(8), drawDurationSec = math.max(1, source.maxStrengthChargeSec or 0) }, workspace:GetServerTimeNow() - 0.045)
					end)
					BW.state.lassoThrows = (BW.state.lassoThrows or 0) + 1
					-- the rope's flight is followed here; when it reaches the target the hit is reported
					local started, life = os.clock(), meta.lifetimeSec or 2
					local connection
					connection = runService.Heartbeat:Connect(function()
						local t = os.clock() - started
						if not entry.on or t > life or not target.part.Parent then
							connection:Disconnect()
							watching[connection] = nil
							return
						end
						local at = origin + velocity * t - Vector3.new(0, 0.5 * gravity * t * t, 0)
						if (at - target.part.Position).Magnitude <= 4.5 then
							connection:Disconnect()
							watching[connection] = nil
							pcall(function()
								Game.remotes():Get("ProjectileHit"):SendToServer(shot, target.model)
							end)
							setthreadidentity(8)
							BW.state.lassoHits = (BW.state.lassoHits or 0) + 1
						end
					end)
					watching[connection] = true
					readyAt = os.clock() + (source.fireDelaySec or 1) + between("BwKitLassoRateLow", "BwKitLassoRateHigh")
					task.wait(tonumber(Config.BwKitLassoSwitch) or 0.02)
				end
				kitBack(before, lasso.tool, true)
			end
		end)
	end)

	-- Sophia: right after you swing, the frost staff is shot at the enemy in front of you (taken out of mist mode first).
	feature("BwKitSophia", "Sophia", function(undo, entry)
		task.spawn(function()
			local readyAt, swapAt = 0, 0
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				local _, _, kind = hand()
				if not root or os.clock() < readyAt or kind ~= "sword" or not (swungJustNow(0.2) or BW.kitTestSwing) then
					continue
				end
				local staff
				for _, name in ipairs({ "frost_staff_3", "frost_staff_2", "frost_staff_1" }) do
					staff = staff or carried(name)
				end
				local source = staff and Game.items()[staff.itemType] and Game.items()[staff.itemType].projectileSource
				local target = source and kitFacing(tonumber(Config.BwKitSophiaRange) or 22, "BwAutoSophia")
				if not target then
					continue
				end
				-- mist mode cannot shoot: the staff's own swap ability is used first
				local inMist = false
				pcall(function()
					local frosty = Game.controller("FrostyGunController")
					local modes = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits["frosty-gun"]["frosty-gun-util"]).FrostyGunMode
					inMist = frosty ~= nil and modes ~= nil and frosty.projectileMode ~= modes.PROJECTILE
				end)
				setthreadidentity(8)
				local before = kitSwitch(staff.tool, true)
				task.wait(0.05)
				if inMist then
					if os.clock() >= swapAt then
						swapAt = os.clock() + 1
						pcall(function()
							local abilities = Game.abilities()
							if abilities:canUseAbility("frosty_gun_swap") then
								abilities:useAbility("frosty_gun_swap")
							end
						end)
						setthreadidentity(8)
						BW.state.sophiaSwaps = (BW.state.sophiaSwaps or 0) + 1
					end
				else
					local projectile = type(source.projectileType) == "function" and source.projectileType(staff.itemType) or staff.itemType
					local meta = Game.projectileMeta()[projectile]
					local origin = root.Position + Vector3.new(0, 1.5, 0)
					local direction = meta and ballistic(origin, target.part.Position, target.part.AssemblyLinearVelocity, meta.launchVelocity, meta.gravitationalAcceleration or 196.2)
					if direction then
						local ok, result = pcall(function()
							local ids = Game.idUtil()
							return Game.remotes():Get("ProjectileFire"):CallServer(staff.tool, staff.itemType, projectile, origin, root.Position, direction * meta.launchVelocity, ids.generateId(8), { shotId = ids.generateId(8), drawDurationSec = math.max(1, source.maxStrengthChargeSec or 0) }, workspace:GetServerTimeNow() - 0.045)
						end)
						setthreadidentity(8)
						BW.state.sophiaShots = (BW.state.sophiaShots or 0) + 1
						BW.state.sophiaAccepted = ok and type(result) == "table" and result.accepted and true or false
						readyAt = os.clock() + (source.fireDelaySec or 0.5) + between("BwKitSophiaRateLow", "BwKitSophiaRateHigh")
					end
				end
				task.wait(tonumber(Config.BwKitSophiaSwitch) or 0.02)
				kitBack(before, staff.tool, true)
			end
		end)
	end)

	-- Conqueror: puts your banner down when a fight starts (or as soon as an enemy walks up), one per cooldown.
	feature("BwKitConqueror", "Conqueror", function(undo, entry)
		local BANNERS = { Fire = "damage_banner", Defense = "defense_banner", Heal = "heal_banner" }
		local collection = game:GetService("CollectionService")
		local readyAt, busy = 0, false
		local function place()
			local _, root, life = body()
			if busy or not root or os.clock() < readyAt then
				return
			end
			local name = BANNERS[Config.BwKitConquerorBanner or "Fire"] or "damage_banner"
			local banner = carried(name)
			if not banner then
				return
			end
			local radius = 20
			pcall(function()
				radius = gameRequire(replicatedStorage.TS:FindFirstChild("conqueror-balance", true)).ConquerorBalance.CONQUEROR_FLAG_RADIUS
			end)
			setthreadidentity(8)
			for _, flag in ipairs(collection:GetTagged("flag-kit")) do
				if flag:IsA("BasePart") and flag.Name == name and (flag.Position - root.Position).Magnitude <= radius * 0.5 then
					return
				end
			end
			-- a free cell beside my feet that stands on a block
			local engine = Game.blockEngine()
			local store = engine and engine:getStore()
			if not store then
				return
			end
			local feetY = root.Position.Y - (life.HipHeight + 1.5)
			local base = Vector3.new(math.round(root.Position.X / 3) * 3, math.round(feetY / 3) * 3, math.round(root.Position.Z / 3) * 3)
			local spot
			for _, offset in ipairs({ Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new(0, 0, 3), Vector3.new(0, 0, -3), Vector3.new(3, 0, 3), Vector3.new(-3, 0, -3) }) do
				local point = base + offset
				if not store:getBlockAt(engine:getBlockPosition(point)) and store:getBlockAt(engine:getBlockPosition(point - Vector3.new(0, 3, 0))) then
					spot = point
					break
				end
			end
			if not spot then
				return
			end
			busy = true
			readyAt = os.clock() + (tonumber(Config.BwKitConquerorCooldown) or 30)
			local before = hand()
			if Config.BwKitConquerorLegit then
				selectOnHotbar(banner.tool)
				task.wait(tonumber(Config.BwKitConquerorSwitch) or 0.08)
			end
			if entry.on and BW.placeAt(spot, name) then
				BW.state.bannersPlaced = (BW.state.bannersPlaced or 0) + 1
			end
			if Config.BwKitConquerorLegit then
				task.wait(tonumber(Config.BwKitConquerorSwitch) or 0.08)
				if before and before.Parent then
					selectOnHotbar(before)
				end
			end
			busy = false
		end
		onDamage(undo, function(entity, _, _, _, fromEntity)
			if Config.BwKitConquerorWhen ~= "On near" and (entity == me.Character or fromEntity == me.Character) then
				task.spawn(place)
			end
		end)
		task.spawn(function()
			while entry.on and B.alive do
				if Config.BwKitConquerorWhen == "On near" and #kitTargets("BwKitConqueror", tonumber(Config.BwKitConquerorRange) or 30) > 0 then
					place()
				end
				task.wait(0.1)
			end
		end)
	end)

	-- Eldric: with the warlock staff in hand, links the nearest enemy (or a hurt teammate) by itself.
	feature("BwKitEldric", "Eldric", function(undo, entry)
		task.spawn(function()
			local linked
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				local held = hand()
				if not (root and held and held.Name == "warlock_staff") then
					linked = nil
					continue
				end
				local range = tonumber(Config.BwKitEldricRange) or 24
				local function hurtAlly()
					local best, lowest
					for _, player in ipairs(players:GetPlayers()) do
						local theirs = player.Character
						local theirRoot = theirs and theirs.PrimaryPart
						local health, most = theirs and theirs:GetAttribute("Health"), theirs and theirs:GetAttribute("MaxHealth") or 100
						if player ~= me and theirRoot and health and health > 0 and team(player) == team(me) and (theirRoot.Position - root.Position).Magnitude <= range then
							local ratio = health / most
							if ratio <= (tonumber(Config.BwKitEldricAlly) or 70) / 100 and (not lowest or ratio < lowest) then
								best, lowest = theirs, ratio
							end
						end
					end
					return best
				end
				local target
				local alliesFirst = Config.BwKitEldricPriority == "Teammates" and Config.BwKitEldricHeal ~= false
				if alliesFirst then
					target = hurtAlly()
				end
				if not target then
					local enemy = kitTargets("BwKitEldric", range)[1]
					target = enemy and enemy.model
				end
				if not target and Config.BwKitEldricHeal ~= false and not alliesFirst then
					target = hurtAlly()
				end
				if not target then
					linked = nil
				elseif target ~= linked then
					local ok, result = pcall(function()
						local abilities = Game.abilities()
						if not abilities:canUseAbility("WARLOCK_LINK") then
							return "ability not ready"
						end
						abilities:useAbility("WARLOCK_LINK")
						task.wait(0.05)
						linked = target
						return Game.remotes():Get("WarlockLinkTarget"):CallServer({ target = target })
					end)
					setthreadidentity(8)
					BW.state.eldricLinks = (BW.state.eldricLinks or 0) + 1
					BW.state.eldricAnswer = tostring(result)
				end
			end
		end)
	end)

	-- Raven: the Teleport button sends a raven onto the enemy nearest your mouse and sets it off.
	feature("BwKitRaven", "Raven", function(undo, entry)
		BW.ravenTeleport = function()
			if not (entry.on and carried("raven")) then
				return false, "no raven carried"
			end
			local target = pick(targets(120, BW.testNpcs == true), "Angle")
			if not target then
				return false, "no enemy"
			end
			local ok, bird = pcall(function()
				return Game.remotes():Get("SpawnRaven"):CallServerAsync():expect()
			end)
			setthreadidentity(8)
			BW.state.ravenAnswer = tostring(ok and bird)
			if not (ok and typeof(bird) == "Instance" and bird.PrimaryPart) then
				return false, "the server gave no raven"
			end
			local lift = Instance.new("BodyForce")
			lift.Force = Vector3.new(0, bird.PrimaryPart.AssemblyMass * workspace.Gravity, 0)
			lift.Parent = bird.PrimaryPart
			for _ = 1, 20 do
				if not (entry.on and bird.Parent and target.part.Parent) then
					break
				end
				bird:PivotTo(CFrame.lookAlong(target.part.Position, workspace.CurrentCamera.CFrame.LookVector))
				task.wait(0.05)
			end
			local controller = Game.controller("RavenController")
			if entry.on and controller and type(controller.detonateRaven) == "function" then
				pcall(controller.detonateRaven, controller)
				setthreadidentity(8)
			end
			BW.state.ravenTeleports = (BW.state.ravenTeleports or 0) + 1
			return true
		end
		undo(function()
			BW.ravenTeleport = nil
		end)
	end)

	-- Marina: sets your jellyfish off when an enemy comes near one of them.
	feature("BwKitMarina", "Marina", function(undo, entry)
		local collection = game:GetService("CollectionService")
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				if not root then
					continue
				end
				local ok, ready = pcall(function()
					return Game.abilities():canUseAbility("electrify_jellyfish")
				end)
				setthreadidentity(8)
				if not (ok and ready) then
					continue
				end
				local range = tonumber(Config.BwKitMarinaRange) or 50
				for _, jelly in ipairs(collection:GetTagged("jellyfish")) do
					local part = jelly.PrimaryPart
					if part and jelly:GetAttribute("PlacedByUserId") == me.UserId then
						local near = false
						for _, target in ipairs(targets(400, BW.testNpcs == true)) do
							if (target.part.Position - part.Position).Magnitude <= range then
								near = true
								break
							end
						end
						if near then
							pcall(function()
								Game.abilities():useAbility("electrify_jellyfish")
							end)
							setthreadidentity(8)
							BW.state.marinaShocks = (BW.state.marinaShocks or 0) + 1
							break
						end
					end
				end
			end
		end)
	end)

	-- Lumen: with the light sword in hand and an enemy in range, charges a swing (to full, if chosen) and lets it go.
	feature("BwKitLumen", "Lumen", function(undo, entry)
		local SWORD = "light_sword"
		local charger = assert(Game.controller("SwordChargeController"), "no SwordChargeController")
		assert(type(charger.getChargeState) == "function", "the charge controller has changed")
		local idle = charger:getChargeState()
		undo(function()
			pcall(function()
				if charger:getChargeState() ~= idle then
					charger:stopCharging(SWORD)
				end
			end)
		end)
		task.spawn(function()
			local readyAt = 0
			while entry.on and B.alive do
				task.wait(0.1)
				local _, root = body()
				local held = hand()
				if not (root and held and held.Name == SWORD) or os.clock() < readyAt or #kitTargets("BwKitLumen", tonumber(Config.BwKitLumenRange) or 60) == 0 then
					continue
				end
				local ok, problem = pcall(function()
					if charger:getChargeState() ~= idle then
						return
					end
					charger:startCharging(SWORD)
					local started = charger:getChargeStartTime()
					if started == 0 then
						return
					end
					local meta = Game.items()[SWORD]
					local charged = meta and meta.sword and meta.sword.chargedAttack
					local least, most = charged and charged.minChargeTimeSec or 0.65, charged and charged.maxChargeTimeSec or 1.25
					local goal = (Config.BwKitLumenFull ~= false and most or least) + 0.05
					local began = os.clock()
					repeat
						task.wait()
					until not entry.on or not body() or os.clock() - began >= goal
					local time = os.clock() - began
					charger:stopCharging(SWORD)
					local tool = hand()
					if entry.on and tool and tool.Name == SWORD then
						local sword = Game.controller("SwordController")
						if not (charged and charged.skipSwingDamage and time > least) then
							sword:swingSwordAtMouse(time)
						end
						local events = gameRequire(me.PlayerScripts.TS["client-sync-events"])
						events = events and (events.ClientSyncEvents or events)
						if events and events.SwordChargedSwing then
							events.SwordChargedSwing:fire(me, tool, { chargeTime = time })
						end
						BW.state.lumenSwings = (BW.state.lumenSwings or 0) + 1
						readyAt = os.clock() + (tonumber(Config.BwKitLumenDelay) or 0.1)
					end
				end)
				setthreadidentity(8)
				if not ok then
					BW.state.lumenProblem = tostring(problem)
					readyAt = os.clock() + 1
				end
			end
		end)
	end)

	-- GingerbreadMan: keeps a gumdrop bounce pad under you, and breaks a pad again after it has launched you.
	feature("BwKitGingerbread", "GingerbreadMan", function(undo, entry)
		local nextAt = 0
		local padLook = RaycastParams.new()
		padLook.FilterType = Enum.RaycastFilterType.Exclude
		-- Legit switch for placing (the reference only has it for breaking, and places from an empty hand): the pad
		-- is taken into the hand shortly before landing, placed from the hand right before the feet touch down,
		-- and the slot that was held before comes back once you are on your way again.
		local SWITCH_AT, PLACE_AT = 0.45, 0.14
		--- The game only launches from a pad once the server's copy of it has come back, about one round trip
		-- after placing (logged: 105 ms at 55 ping; at 152 ping a pad 1 stud ahead was walked over before it
		-- counted). Everything below leads by this much.
		local function confirmTime()
			return math.clamp((me:GetNetworkPing() or 0.05) * 2 + 0.03, 0.1, 0.45)
		end
		local function placeAt()
			return math.clamp(confirmTime(), PLACE_AT, 0.3)
		end
		local function leadPast(flatSpeed, untilLanding)
			return math.max(-0.8, flatSpeed * math.max(0, confirmTime() - (untilLanding or 0)) - 0.9)
		end
		-- A record of every pad: what was pressed and when, where I was and how fast, which cell was picked, and
		-- what happened in the 2.5 s after (did the block appear, how close I came to it, where I touched down,
		-- did it launch me). One line per event in BedWars/ginger_log.jsonl, read back to tune the timing.
		local httpService = game:GetService("HttpService")
		local padCount = 0
		local function note(record)
			record.at = os.time()
			record.build = BW.VERSION or (B and B.VERSION)
			pcall(function()
				local line = httpService:JSONEncode(record) .. "\n"
				if appendfile and isfile and isfile("BedWars/ginger_log.jsonl") then
					appendfile("BedWars/ginger_log.jsonl", line)
				else
					writefile("BedWars/ginger_log.jsonl", line)
				end
			end)
		end
		local function round1(value)
			return math.floor(value * 10 + 0.5) / 10
		end
		local function track(kind, mode, cell, untilLanding, switchTook, accepted)
			padCount += 1
			local id = padCount
			local _, root, life = body()
			if not root then
				return
			end
			local pos, vel = root.Position, root.AssemblyLinearVelocity
			local feet = pos.Y - (life.HipHeight + root.Size.Y / 2)
			note({ id = id, event = "place", kind = kind, mode = mode, legit = Config.BwKitGingerLegit == true, pos = { round1(pos.X), round1(pos.Y), round1(pos.Z) }, feet = round1(feet), vel = { round1(vel.X), round1(vel.Y), round1(vel.Z) }, cell = { cell.X, cell.Y, cell.Z }, off = { round1(cell.X - pos.X), round1(cell.Z - pos.Z) }, untilLanding = untilLanding and round1(untilLanding * 100) / 100 or nil, switchMs = switchTook and math.floor(switchTook * 1000) or nil, accepted = accepted, ping = math.floor((me:GetNetworkPing() or 0) * 1000) })
			task.spawn(function()
				local started = os.clock()
				local padsNow = Game.controller("LaunchPadController")
				setthreadidentity(8)
				local launchBefore = padsNow and padsNow.lastLaunch or 0
				local engine = Game.blockEngine()
				local store = engine and engine:getStore()
				local appeared, closest, touched, touchAt, launched, air = nil, math.huge, nil, nil, nil, life.FloorMaterial == Enum.Material.Air
				while os.clock() - started < 2.5 and root.Parent do
					local now = os.clock() - started
					local at = root.Position
					closest = math.min(closest, (Vector3.new(at.X, 0, at.Z) - Vector3.new(cell.X, 0, cell.Z)).Magnitude)
					if not appeared and store then
						local block = store:getBlockAt(engine:getBlockPosition(cell))
						if block and block.Name == "gumdrop_bounce_pad" then
							appeared = now
						end
					end
					local grounded = life.FloorMaterial ~= Enum.Material.Air
					if air and grounded and not touched then
						touched, touchAt = now, at
					end
					if not grounded then
						air = true
					end
					if not launched and padsNow and (padsNow.lastLaunch or 0) ~= launchBefore then
						launched = now
						break
					end
					runService.Heartbeat:Wait()
				end
				note({ id = id, event = "after", kind = kind, mode = mode, appearedMs = appeared and math.floor(appeared * 1000) or nil, closest = round1(closest), touchedMs = touched and math.floor(touched * 1000) or nil, touchOff = touchAt and { round1(touchAt.X - cell.X), round1(touchAt.Z - cell.Z) } or nil, launchedMs = launched and math.floor(launched * 1000) or nil })
			end)
		end
		local heldBefore, giveBackAt, switching = nil, 0, false
		local function padTool()
			for _, item in ipairs(inventoryItems()) do
				if item.itemType == "gumdrop_bounce_pad" and item.tool then
					return item.tool
				end
			end
			return nil
		end
		local function slotNow()
			local _, observed = inventoryState()
			return observed and observed.hotbarSlot
		end
		local function giveBack()
			if heldBefore ~= nil then
				local slot = heldBefore
				heldBefore = nil
				if slotNow() ~= slot then
					pcall(function()
						Game.store():dispatch({ type = "InventorySelectHotbarSlot", slot = slot })
					end)
					setthreadidentity(8)
				end
			end
		end
		undo(giveBack)
		-- "Place pad" (a key of its own): one pad a block ahead of you, in the direction you are moving (the way
		-- you face when standing still); in the air, a block ahead of where you will land. With Legit switch the
		-- pad is taken into the hand first and the old slot comes back afterwards.
		-- What the log showed (41 pads, 2026-12-20): the game launches you when your body's centre is within 2
		-- studs of the pad's centre, and standing on a pad that centre is 1.5 above it, so you have to be within
		-- about 1.3 studs sideways. Landing in the right cell but near its edge did nothing until you walked
		-- back. So the cell is chosen along your path: the first cell whose centre your path passes within reach.
		local REACH = 1.2
		local function cellOnPath(origin, direction, least, free)
			local baseX, baseZ = math.round(origin.X / 3), math.round(origin.Z / 3)
			local best, bestAlong
			for dx = -4, 4 do
				for dz = -4, 4 do
					local centre = Vector3.new((baseX + dx) * 3, origin.Y, (baseZ + dz) * 3)
					local rel = Vector3.new(centre.X - origin.X, 0, centre.Z - origin.Z)
					local along = rel:Dot(direction)
					local side = (rel - direction * along).Magnitude
					if along >= least and along <= 11 and side <= REACH and (not bestAlong or along < bestAlong) then
						local cell = free(centre)
						if cell then
							best, bestAlong = cell, along
						end
					end
				end
			end
			return best
		end
		--- After a pad is down: if you are standing on that pad's own cell and the game has not launched you
		-- (you came down near its edge, or touched down before the pad was there), the game's own launch is asked
		-- for once you are on it. Only on the pad itself, never from beside it.
		local function launchFromPad(cell)
			task.spawn(function()
				local padsNow = Game.controller("LaunchPadController")
				setthreadidentity(8)
				local engine = Game.blockEngine()
				local store = engine and engine:getStore()
				if not (padsNow and store and type(padsNow.attemptLaunch) == "function") then
					return
				end
				local before = padsNow.lastLaunch or 0
				local started = os.clock()
				task.wait(0.18)
				while os.clock() - started < 1.6 and entry.on do
					local _, root, life = body()
					if not root or (padsNow.lastLaunch or 0) ~= before then
						return
					end
					local block = store:getBlockAt(engine:getBlockPosition(cell))
					if not block or block.Name ~= "gumdrop_bounce_pad" then
						return
					end
					local at = root.Position
					local feet = at.Y - (life.HipHeight + root.Size.Y / 2)
					if life.FloorMaterial ~= Enum.Material.Air and math.abs(at.X - cell.X) <= 1.5 and math.abs(at.Z - cell.Z) <= 1.5 and math.abs(feet - (cell.Y - 1.5)) <= 2 then
						pcall(function()
							padsNow:attemptLaunch(block, me:GetAttribute("Team"))
						end)
						setthreadidentity(8)
						if (padsNow.lastLaunch or 0) ~= before then
							BW.state.gingerAssists = (BW.state.gingerAssists or 0) + 1
							note({ event = "assist", cell = { cell.X, cell.Y, cell.Z }, afterMs = math.floor((os.clock() - started) * 1000) })
							return
						end
					end
					task.wait(0.1)
				end
			end)
		end
		local placing = false
		function BW.gingerPlacePad()
			local character, root, life = body()
			if placing or not root or not carried("gumdrop_bounce_pad") then
				return false
			end
			placing = true
			task.spawn(function()
				pcall(function()
					local engine = Game.blockEngine()
					local store = engine and engine:getStore()
					if not store then
						return
					end
					padLook.FilterDescendantsInstances = { character }
					local legit = Config.BwKitGingerLegit == true
					--- The free cell on top of the floor at this spot, or nil (no floor, taken, or a pad underneath).
					local function freeCell(spot, feet)
						local floor = workspace:Raycast(Vector3.new(spot.X, feet + 2, spot.Z), Vector3.new(0, -60, 0), padLook)
						if not floor then
							return nil
						end
						local try = Vector3.new(math.round(spot.X / 3) * 3, math.round((floor.Position.Y + 1.5) / 3) * 3, math.round(spot.Z / 3) * 3)
						local support = store:getBlockAt(engine:getBlockPosition(try - Vector3.new(0, 3, 0)))
						if support and support.Name ~= "gumdrop_bounce_pad" and not store:getBlockAt(engine:getBlockPosition(try)) then
							return try
						end
						return nil
					end
					local switchTook
					local function takeInHand()
						local began = os.clock()
						local tool = padTool()
						local holder = character:FindFirstChild("HandInvItem")
						if not (legit and tool and holder) or holder.Value == tool then
							return
						end
						switching = true
						if heldBefore == nil then
							heldBefore = slotNow()
						end
						giveBackAt = os.clock() + 6
						if not selectOnHotbar(tool) then
							pcall(BW.toHotbar, "gumdrop_bounce_pad")
							setthreadidentity(8)
							task.wait(0.1)
							selectOnHotbar(tool)
						end
						local limit = os.clock() + 0.35
						while holder.Parent and holder.Value ~= tool and os.clock() < limit do
							task.wait()
						end
						switching = false
						switchTook = os.clock() - began
					end
					local cell
					local pressedMode, pressedUntil = "still", nil
					if life.FloorMaterial == Enum.Material.Air then
						pressedMode = "air"
						-- Pressed in the air: it waits for the landing. The pad is taken into the hand on the way down
						-- and put into the cell you land in right before your feet touch (worked out again every frame,
						-- so steering in the air is followed).
						local deadline = os.clock() + 6
						local inHand = false
						while os.clock() < deadline and root.Parent and life.FloorMaterial == Enum.Material.Air do
							local at, speed = root.Position, root.AssemblyLinearVelocity
							local feet = at.Y - (life.HipHeight + root.Size.Y / 2)
							local under = workspace:Raycast(Vector3.new(at.X, feet + 1, at.Z), Vector3.new(0, -200, 0), padLook)
							if under then
								local gravity = math.max(workspace.Gravity, 1)
								local drop = math.max(feet - under.Position.Y, 0)
								local untilLanding = (speed.Y + math.sqrt(speed.Y * speed.Y + 2 * gravity * drop)) / gravity
								if not inHand and untilLanding <= placeAt() + 0.31 then
									inHand = true
									takeInHand()
								elseif untilLanding <= placeAt() then
									-- the cell under you; when you will have left it before you touch down (you are far
									-- forward in it), the next cell on in the direction you are moving, never further
									local flat = Vector3.new(speed.X, 0, speed.Z)
									local land = at + flat * untilLanding
									if flat.Magnitude > 2 then
										-- the first cell your path reaches from the landing spot (one a little behind
										-- the spot still counts: you come down inside its reach)
										cell = cellOnPath(land, flat.Unit, leadPast(flat.Magnitude, untilLanding), function(centre)
											return freeCell(centre, feet)
										end)
									end
									cell = cell or freeCell(land, feet) or freeCell(at, feet)
									pressedUntil = untilLanding
									break
								end
							end
							runService.Heartbeat:Wait()
						end
					else
						-- Pressed on the ground. Standing still: the cell you stand in, under you. Walking: the cell
						-- one block ahead in the direction you move (close, so you step straight into it), and the
						-- cell you stand in when that one is taken or has no floor.
						local at, speed = root.Position, root.AssemblyLinearVelocity
						local flat = Vector3.new(speed.X, 0, speed.Z)
						local feet = at.Y - (life.HipHeight + root.Size.Y / 2)
						if flat.Magnitude > 2 then
							pressedMode = "walk"
							-- the nearest cell ahead that your path runs through the middle of
							cell = cellOnPath(at, flat.Unit, math.max(0.6, leadPast(flat.Magnitude, 0)), function(centre)
								return freeCell(centre, feet)
							end) or freeCell(at + flat.Unit * 3, feet) or freeCell(at, feet)
						else
							cell = freeCell(at, feet)
						end
						if cell then
							takeInHand()
						end
					end
					if not cell then
						BW.state.gingerManual = "no free spot"
						local _, rootNow = body()
						note({ event = "nospot", kind = "key", mode = pressedMode, pos = rootNow and { round1(rootNow.Position.X), round1(rootNow.Position.Y), round1(rootNow.Position.Z) } or nil })
						if heldBefore ~= nil then
							giveBackAt = os.clock() + 0.2
						end
						return
					end
					local accepted = BW.placeAt(cell, "gumdrop_bounce_pad") == true
					if accepted then
						BW.state.gingerPads = (BW.state.gingerPads or 0) + 1
						BW.state.gingerManual = "placed"
					end
					track("key", pressedMode, cell, pressedUntil, switchTook, accepted)
					if accepted then
						launchFromPad(cell)
					end
					if heldBefore ~= nil then
						giveBackAt = os.clock() + 0.45
					end
				end)
				setthreadidentity(8)
				switching, placing = false, false
			end)
			return true
		end
		undo(function()
			BW.gingerPlacePad = nil
		end)
		undo(runService.Heartbeat:Connect(function()
			local character, root, life = body()
			local now = os.clock()
			if heldBefore ~= nil and now >= giveBackAt and not switching then
				giveBack()
			end
			if Config.BwKitGingerPlace == false then
				return
			end
			if not root or now < nextAt or not carried("gumdrop_bounce_pad") then
				return
			end
			local engine = Game.blockEngine()
			local store = engine and engine:getStore()
			if not store then
				return
			end
			-- Where the pad goes: the cell you are about to LAND in, not the one under you now. While you are in the
			-- air the landing spot is worked out from your speed (how long until your feet reach the floor, and how
			-- far you travel in that time).
			if life.FloorMaterial ~= Enum.Material.Air then
				return
			end
			local at, speed = root.Position, root.AssemblyLinearVelocity
			local feet = at.Y - (life.HipHeight + root.Size.Y / 2)
			padLook.FilterDescendantsInstances = { root.Parent }
			local under = workspace:Raycast(Vector3.new(at.X, feet + 1, at.Z), Vector3.new(0, -40, 0), padLook)
			if not under then
				return
			end
			local gravity = math.max(workspace.Gravity, 1)
			local drop = math.max(feet - under.Position.Y, 0)
			local untilLanding = (speed.Y + math.sqrt(speed.Y * speed.Y + 2 * gravity * drop)) / gravity
			local legit = Config.BwKitGingerLegit == true
			if untilLanding > (legit and placeAt() + 0.31 or placeAt()) then
				return
			end
			local landX, landZ = at.X + speed.X * untilLanding, at.Z + speed.Z * untilLanding
			local floor = workspace:Raycast(Vector3.new(landX, feet + 1, landZ), Vector3.new(0, -40, 0), padLook) or under
			local cell = Vector3.new(math.round(landX / 3) * 3, math.round((floor.Position.Y + 1.5) / 3) * 3, math.round(landZ / 3) * 3)
			local flatSpeed = Vector3.new(speed.X, 0, speed.Z)
			if flatSpeed.Magnitude > 2 then
				-- moving: the first cell along the path from the landing spot whose middle you pass within reach
				local onPath = cellOnPath(Vector3.new(landX, at.Y, landZ), flatSpeed.Unit, leadPast(flatSpeed.Magnitude, math.min(untilLanding, placeAt())), function(centre)
					local ground = workspace:Raycast(Vector3.new(centre.X, feet + 1, centre.Z), Vector3.new(0, -40, 0), padLook)
					return ground and Vector3.new(centre.X, math.round((ground.Position.Y + 1.5) / 3) * 3, centre.Z) or nil
				end)
				cell = onPath or cell
			end
			-- Only onto a floor: the cell has to be empty and have a block right under it, and never a pad on a pad
			-- (landing on a pad that is already there needs nothing).
			local support = store:getBlockAt(engine:getBlockPosition(cell - Vector3.new(0, 3, 0)))
			if not support or support.Name == "gumdrop_bounce_pad" or store:getBlockAt(engine:getBlockPosition(cell)) then
				return
			end
			if legit then
				local tool = padTool()
				local holder = character:FindFirstChild("HandInvItem")
				if tool and holder and holder.Value ~= tool then
					-- take the pad into the hand first (onto the hotbar if it is not there), and wait for it
					if not switching then
						switching = true
						if heldBefore == nil then
							heldBefore = slotNow()
						end
						giveBackAt = now + 1.2
						task.spawn(function()
							if not selectOnHotbar(tool) then
								pcall(BW.toHotbar, "gumdrop_bounce_pad")
								setthreadidentity(8)
								task.wait(0.1)
								selectOnHotbar(tool)
							end
							switching = false
						end)
					end
					return
				end
				if untilLanding > placeAt() then
					return
				end
			end
			nextAt = now + math.max(tonumber(Config.BwKitGingerPlaceDelay) or 0, 1 / 12)
			local accepted = BW.placeAt(cell, "gumdrop_bounce_pad") == true
			if accepted then
				BW.state.gingerPads = (BW.state.gingerPads or 0) + 1
			end
			track("auto", "air", cell, untilLanding, nil, accepted)
			if accepted then
				launchFromPad(cell)
			end
			if heldBefore ~= nil then
				-- back to what was held once the pad has sent you off again
				giveBackAt = now + 0.45
			end
		end))
		local pads = Game.controller("LaunchPadController")
		if pads and type(pads.attemptLaunch) == "function" then
			swap(undo, pads, "attemptLaunch", function(original)
				return function(self, pad, ...)
					local before = self and self.lastLaunch or 0
					local result = original(self, pad, ...)
					local launched = self and self.lastLaunch and self.lastLaunch ~= before
					if entry.on and (Config.BwKitGingerSuccess == false or launched) then
						local _, root, life = body()
						if Config.BwKitGingerBreak ~= false and root and typeof(pad) == "Instance" and pad:IsA("BasePart") and (Config.BwKitGingerOwn == false or pad:GetAttribute("PlacedByUserId") == me.UserId) and (pad.Position - root.Position).Magnitude <= (tonumber(Config.BwKitGingerRange) or 30) then
							task.delay(tonumber(Config.BwKitGingerBreakDelay) or 0.05, function()
								if not (entry.on and pad.Parent) then
									return
								end
								if Config.BwKitGingerLegit then
									local tool = breakTool(pad.Name)
									if tool then
										selectOnHotbar(tool)
									end
								end
								for _ = 1, 12 do
									if not pad.Parent then
										break
									end
									hitBlock(pad)
									task.wait(0.26)
								end
								if not pad.Parent then
									BW.state.gingerBroken = (BW.state.gingerBroken or 0) + 1
								end
							end)
						end
						if Config.BwKitGingerJump and life then
							life:ChangeState(Enum.HumanoidStateType.Jumping)
						end
						BW.state.gingerLaunches = (BW.state.gingerLaunches or 0) + 1
					end
					return result
				end
			end)
		end
	end)

	-- Uma: summons spirits when you run out and throws them at emeralds / diamonds lying nearby.
	local function kitUmaShow()
		pcall(function()
			local animations = gameRequire(replicatedStorage.TS.animation["animation-type"]).AnimationType
			gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.shared.util["animation-util"]).AnimationUtil:playAnimation(me.Character, animations.WIZARD_BALL_CAST)
			local sounds = gameRequire(replicatedStorage.TS.sound["game-sound"]).GameSound
			local sample = Instance.new("Sound")
			sample.SoundId, sample.Volume, sample.PlayOnRemove = sounds.SPIRIT_SUMMONER_CHANGE_AFFINITY, 0.6, true
			sample.Parent = workspace
			sample:Destroy()
		end)
		setthreadidentity(8)
	end
	feature("BwKitUma", "Uma", function(undo, entry)
		local collection = game:GetService("CollectionService")
		local sight = RaycastParams.new()
		sight.FilterType = Enum.RaycastFilterType.Exclude
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.1)
				local character, root = body()
				if not root then
					continue
				end
				local staff
				if Config.BwKitUmaHeld ~= false then
					local held = hand()
					staff = held and held.Name == "spirit_staff" and held or nil
				else
					local item = carried("spirit_staff")
					staff = item and item.tool
				end
				local attack, heal = me:GetAttribute("ReadySummonedAttackSpirits") or 0, me:GetAttribute("ReadySummonedHealSpirits") or 0
				if Config.BwKitUmaSummon and carried("summon_stone") then
					pcall(function()
						local abilities = Game.abilities()
						if Config.BwKitUmaAttack ~= false and attack < 1 then
							abilities:useAbility("summon_attack_spirit")
						end
						if Config.BwKitUmaHeal ~= false and heal < 1 then
							abilities:useAbility("summon_heal_spirit")
						end
					end)
					setthreadidentity(8)
				end
				local spirit = (Config.BwKitUmaAttack ~= false and attack > 0 and "attack_spirit") or (Config.BwKitUmaHeal ~= false and heal > 0 and "heal_spirit") or nil
				if not (staff and spirit and Config.BwKitUmaDrops ~= false) then
					continue
				end
				local range = (tonumber(Config.BwKitUmaRange) or 50) + 1
				local best, gap
				for _, drop in ipairs(collection:GetTagged("ItemDrop")) do
					if drop:IsA("BasePart") and ((drop.Name == "emerald" and Config.BwKitUmaEmerald ~= false) or (drop.Name == "diamond" and Config.BwKitUmaDiamond ~= false)) then
						local distance = (drop.Position - root.Position).Magnitude
						if distance <= range and (not gap or distance < gap) then
							sight.FilterDescendantsInstances = { workspace.CurrentCamera, character, drop }
							if not workspace:Raycast(root.Position, drop.Position - root.Position, sight) then
								best, gap = drop, distance
							end
						end
					end
				end
				local meta = best and Game.projectileMeta()[spirit]
				if meta then
					local origin = root.Position + Vector3.new(0, 1.5, 0)
					local direction = ballistic(origin, best.Position, Vector3.zero, meta.launchVelocity, meta.gravitationalAcceleration or 196.2)
					if direction then
						local ok, result = pcall(function()
							local ids = Game.idUtil()
							return Game.remotes():Get("ProjectileFire"):CallServer(staff, nil, spirit, origin, root.Position, direction * meta.launchVelocity, ids.generateId(8), { shotId = ids.generateId(8), drawDurationSec = 1 }, workspace:GetServerTimeNow() - 0.045)
						end)
						setthreadidentity(8)
						BW.state.umaThrows = (BW.state.umaThrows or 0) + 1
						if Config.BwKitUmaAnimation ~= false and ok and type(result) == "table" and result.accepted then
							kitUmaShow()
						end
						BW.state.umaAnswer = tostring(ok and type(result) == "table" and (result.accepted and "accepted" or "refused") or result)
						task.wait(1.5)
					end
				end
			end
		end)
	end)
	-- Collect-what-the-kit-spawns handlers. Their objects only exist while somebody plays the kit.
	local kitTags = game:GetService("CollectionService")
	local function kitPart(thing)
		if thing:IsA("BasePart") then
			return thing
		end
		return thing:IsA("Model") and (thing.PrimaryPart or thing:FindFirstChildWhichIsA("BasePart", true)) or nil
	end
	local function kitGrounded(character)
		local ok, blocked = pcall(function()
			local util = gameRequire(replicatedStorage.TS["status-effect"]["status-effect-util"]).StatusEffectUtil
			return util:isActive(character, "grounded") or util:isActive(character, "frosted")
		end)
		setthreadidentity(8)
		return ok and blocked == true
	end
	local function kitCollectShow(animation, sound)
		pcall(function()
			local animations = gameRequire(replicatedStorage.TS.animation["animation-type"]).AnimationType
			gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out.shared.util["animation-util"]).AnimationUtil:playAnimation(me.Character, animations[animation])
			if sound then
				local sounds = gameRequire(replicatedStorage.TS.sound["game-sound"]).GameSound
				local sample = Instance.new("Sound")
				sample.SoundId, sample.Volume, sample.PlayOnRemove = sounds[sound], 0.6, true
				sample.Parent = workspace
				sample:Destroy()
			end
		end)
		setthreadidentity(8)
	end
	--- Runs `step(root, character)` every 0.1 s while the feature is on.
	local function kitLoop(entry, step)
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.1)
				local character, root = body()
				if root then
					step(root, character)
				end
			end
		end)
	end
	--- Holds a proximity prompt for the player ("Streamer mode").
	local function kitPrompts(undo, entry, promptName, wanted)
		undo(game:GetService("ProximityPromptService").PromptShown:Connect(function(prompt)
			if prompt.Name == promptName and wanted() then
				task.wait(0.1)
				if entry.on and wanted() and prompt.Parent then
					prompt:InputHoldBegin()
				end
			end
		end))
	end
	--- The range the game's own prompt uses: the number that follows "maxActivationDistance" in the
	--- controller function's constants. Falls back to the given default.
	function BW.legitRange(controllerName, method, fallback)
		local found = fallback
		pcall(function()
			local controller = Game.controller(controllerName)
			local work = controller and controller[method]
			if type(work) == "function" and type(debug.getconstants) == "function" then
				local after = false
				for _, value in pairs(debug.getconstants(work)) do
					if after then
						found = type(value) == "number" and value or found
						break
					end
					after = value == "maxActivationDistance"
				end
			end
		end)
		setthreadidentity(8)
		return found
	end
	feature("BwKitLucia", "Lucia", function(undo, entry)
		kitLoop(entry, function(root)
			if not carried("candy") then
				return
			end
			for _, pinata in ipairs(kitTags:GetTagged(me.Name .. ":pinata")) do
				local part = kitPart(pinata)
				if part and (Config.BwKitLuciaLegit ~= true or (part.Position - root.Position).Magnitude <= 6) then
					if not carried("candy") then
						break
					end
					pcall(function()
						Game.remotes():Get("DepositCoins"):CallServer(pinata)
					end)
					setthreadidentity(8)
					BW.state.luciaDeposits = (BW.state.luciaDeposits or 0) + 1
				end
			end
		end)
	end)
	feature("BwKitMetal", "Metal", function(undo, entry)
		local done = {}
		local function holding()
			local held = hand()
			return Config.BwKitMetalHeld ~= true or (held and held.Name == "metal_detector")
		end
		kitPrompts(undo, entry, "hidden-metal-prompt", function()
			return Config.BwKitMetalStreamer == true and holding()
		end)
		kitLoop(entry, function(root)
			if Config.BwKitMetalStreamer == true or not holding() then
				return
			end
			local range = tonumber(Config.BwKitMetalRange) or 8
			for _, metal in ipairs(kitTags:GetTagged("hidden-metal")) do
				local part = metal:FindFirstChild("Part")
				if part and os.clock() > (done[metal] or 0) and (part.Position - root.Position).Magnitude <= range then
					task.wait(tonumber(Config.BwKitMetalDelay) or 0.2)
					local _, now = body()
					if entry.on and now and metal.Parent and part.Parent and (part.Position - now.Position).Magnitude <= range then
						if Config.BwKitMetalAnimation ~= false then
							kitCollectShow("SHOVEL_DIG", "SNAP_TRAP_CONSUME_MARK")
						end
						pcall(function()
							Game.remotes():Get("CollectCollectableEntity"):SendToServer({ id = metal:GetAttribute("Id") })
						end)
						setthreadidentity(8)
						done[metal] = os.clock() + 1
						BW.state.metalCollected = (BW.state.metalCollected or 0) + 1
					end
				end
			end
		end)
	end)
	feature("BwKitCobalt", "Cobalt", function(undo, entry)
		kitLoop(entry, function(root)
			local controller = Game.controller("BatteryEffectsController")
			if not (controller and controller.liveBatteries and type(controller.getBatteryInfo) == "function") then
				return
			end
			local now = workspace:GetServerTimeNow()
			for id, battery in pairs(controller.liveBatteries) do
				if (battery.position - root.Position).Magnitude <= 10 then
					local info = controller:getBatteryInfo(id)
					if info and info.activateTime < now and info.consumeTime + 0.1 < now then
						info.consumeTime = now
						pcall(function()
							Game.remotes():Get("ConsumeBattery"):SendToServer({ batteryId = id })
						end)
						BW.state.cobaltEaten = (BW.state.cobaltEaten or 0) + 1
					end
				end
			end
			setthreadidentity(8)
		end)
	end)
	feature("BwKitGrim", "Grim", function(undo, entry)
		local last = 0
		kitLoop(entry, function(root, character)
			if os.clock() - last < (tonumber(Config.BwKitGrimDelay) or 0.1) or character:GetAttribute("GrimReaperChannel") then
				return
			end
			local health, most = character:GetAttribute("Health"), character:GetAttribute("MaxHealth")
			if not (health and most and most > 0 and health <= most * (tonumber(Config.BwKitGrimHealth) or 25) / 100) then
				return
			end
			local range = tonumber(Config.BwKitGrimRange) or 12
			for _, soul in ipairs(kitTags:GetTagged("GrimSoul")) do
				if (soul:GetPivot().Position - root.Position).Magnitude <= range then
					pcall(function()
						Game.remotes():Get("ConsumeGrimReaperSoul"):CallServer({ secret = soul:GetAttribute("GrimReaperSoulSecret") })
					end)
					setthreadidentity(8)
					last = os.clock()
					BW.state.grimSouls = (BW.state.grimSouls or 0) + 1
					break
				end
			end
		end)
	end)
	feature("BwKitNecromancer", "Necromancer", function(undo, entry)
		local done, nextAt = {}, 0
		kitLoop(entry, function(root)
			if os.clock() < nextAt then
				return
			end
			local range = tonumber(Config.BwKitNecroRange) or 12
			for _, stone in ipairs(kitTags:GetTagged("Gravestone")) do
				local secret = stone:GetAttribute("GravestoneSecret")
				if secret and not done[stone] and (stone:GetPivot().Position - root.Position).Magnitude <= range then
					done[stone] = true
					nextAt = os.clock() + (tonumber(Config.BwKitNecroDelay) or 0.3)
					pcall(function()
						Game.remotes():Get("ActivateGravestone"):CallServer({
							secret = secret,
							position = stone:GetAttribute("GravestonePosition"),
							skeletonData = {
								associatedPlayerUserId = stone:GetAttribute("GravestonePlayerUserId"),
								armorType = stone:GetAttribute("ArmorType"),
								weaponType = stone:GetAttribute("SwordType"),
								bowType = stone:GetAttribute("BowType"),
							},
						})
					end)
					setthreadidentity(8)
					BW.state.necroStones = (BW.state.necroStones or 0) + 1
					break
				end
			end
		end)
	end)
	feature("BwKitMiner", "Miner", function(undo, entry)
		kitLoop(entry, function(root)
			for _, statue in ipairs(kitTags:GetTagged("petrified-player")) do
				local part = kitPart(statue)
				if part and (Config.BwKitMinerLegit ~= true or (part.Position - root.Position).Magnitude <= 6) then
					pcall(function()
						Game.remotes():Get("DestroyPetrifiedPlayer"):SendToServer({ petrifyId = statue:GetAttribute("PetrifyId") })
					end)
					BW.state.minerBroken = (BW.state.minerBroken or 0) + 1
				end
			end
			setthreadidentity(8)
		end)
	end)
	--- Shared by Warden and Star Collector: both pick up tagged entities through their controller.
	local function kitEntities(entry, tagName, controllerName, rangeKey, fallback, delayKey, animationKey, stateKey, skip)
		local done = {}
		kitLoop(entry, function(root)
			if skip and skip() then
				return
			end
			local controller = Game.controller(controllerName)
			if not (controller and type(controller.collectEntity) == "function") then
				return
			end
			local range = tonumber(Config[rangeKey]) or fallback
			for _, thing in ipairs(kitTags:GetTagged(tagName)) do
				local part = thing.PrimaryPart
				if part and os.clock() > (done[thing] or 0) and (part.Position - root.Position).Magnitude <= range then
					if delayKey then
						task.wait(tonumber(Config[delayKey]) or 0.2)
					end
					local _, now = body()
					part = thing.PrimaryPart
					if entry.on and now and thing.Parent and part and (part.Position - now.Position).Magnitude <= range then
						if animationKey and Config[animationKey] ~= false then
							kitCollectShow("PUNCH")
						end
						pcall(function()
							controller:collectEntity(me, thing, thing.Name)
						end)
						setthreadidentity(8)
						done[thing] = os.clock() + (delayKey and 1 or math.huge)
						BW.state[stateKey] = (BW.state[stateKey] or 0) + 1
					end
				end
			end
		end)
	end
	feature("BwKitWarden", "Warden", function(undo, entry)
		kitEntities(entry, "jailor_soul", "JailorController", "BwKitWardenRange", 25, nil, nil, "wardenSouls")
	end)
	feature("BwKitStar", "StarCollector", function(undo, entry)
		kitPrompts(undo, entry, "stars_ProximityPrompt", function()
			return Config.BwKitStarStreamer == true
		end)
		kitEntities(entry, "stars", "StarCollectorController", "BwKitStarRange", 12, "BwKitStarDelay", "BwKitStarAnimation", "starsCollected", function()
			return Config.BwKitStarStreamer == true
		end)
	end)
	feature("BwKitZephyr", "Zephyr", function(undo, entry)
		local watched, watching
		local jumps, nextAt, floorAt = 0, 0, os.clock()
		undo(function()
			if watching then
				watching:Disconnect()
			end
		end)
		undo(runService.PreSimulation:Connect(function()
			local _, root, life = body()
			if not (root and life) then
				return
			end
			if life ~= watched then
				if watching then
					watching:Disconnect()
				end
				watched, jumps = life, 0
				watching = life.StateChanged:Connect(function(old, new)
					if new == Enum.HumanoidStateType.Landed then
						jumps = 0
					elseif old == Enum.HumanoidStateType.Freefall and new == Enum.HumanoidStateType.Jumping then
						jumps += 1
					end
				end)
			end
			local now = os.clock()
			if life.FloorMaterial ~= Enum.Material.Air then
				floorAt = now
				return
			end
			-- Only matters while Fly or InfiniteJump is about to pull you down to the ground.
			local pulling = (Config.BwFly == true and Config.BwFlyTpDown == true) or (Config.BwInfJump == true and Config.BwInfJumpTpDown == true)
			if not pulling or now < nextAt then
				return
			end
			local controller = Game.controller("JumpHeightController")
			if jumps < (controller and controller.allowedAirJumps or 0) and 1.7 - (now - floorAt) <= (tonumber(Config.BwKitZephyrLead) or 0.15) then
				nextAt = now + 0.25
				pcall(function()
					Game.remotes():Get("NotifyAirJump"):SendToServer()
				end)
				setthreadidentity(8)
				life:ChangeState(Enum.HumanoidStateType.Jumping)
				floorAt = now
				BW.state.zephyrJumps = (BW.state.zephyrJumps or 0) + 1
			end
		end))
	end)
	feature("BwKitHannah", "Hannah", function(undo, entry)
		local tried = {}
		kitLoop(entry, function(root, character)
			if kitGrounded(character) then
				return
			end
			local threshold = 0.3
			pcall(function()
				local balance = gameRequire(replicatedStorage.TS.balance["balance-file"]).BalanceFile
				threshold = balance.HANNAH_BASE_EXECUTE_THRESHOLD + balance.HANNAH_MAX_COMBO * balance.HANNAH_COMBO_EXECUTE_BOOST
			end)
			setthreadidentity(8)
			local list = kitTargets("BwKitHannah", tonumber(Config.BwKitHannahRange) or 30)
			table.sort(list, function(a, b)
				if Config.BwKitHannahSort == "Distance" then
					return a.distance < b.distance
				end
				return a.life.Health < b.life.Health
			end)
			local now = os.clock()
			for _, target in ipairs(list) do
				local model = target.model
				local health, most = model:GetAttribute("Health") or target.life.Health, model:GetAttribute("MaxHealth") or target.life.MaxHealth
				local auraOnly = Config.BwKitHannahAura == true and not (BW.state.auraVictim == model and now - (BW.state.auraVictimAt or 0) < 1)
				if model:HasTag("HannahExecuteInteraction") and health <= most * threshold and not auraOnly and now - (tried[model] or 0) >= 0.3 then
					tried[model] = now
					local ok, answer = pcall(function()
						return Game.remotes():Get("HannahPromptTrigger"):CallServer({ user = me, victimEntity = model })
					end)
					setthreadidentity(8)
					BW.state.hannahTries = (BW.state.hannahTries or 0) + 1
					if ok and answer then
						local icon = model:FindFirstChild("Hannah Execution Icon")
						if icon then
							icon:Destroy()
						end
					end
					break
				end
			end
		end)
	end)
	feature("BwKitEvelynn", "Evelynn", function(undo, entry)
		local last = 0
		kitLoop(entry, function(root, character)
			if os.clock() - last < (tonumber(Config.BwKitEvelynnDelay) or 0.1) or kitGrounded(character) then
				return
			end
			local range = tonumber(Config.BwKitEvelynnRange) or 60
			local enemies = Config.BwKitEvelynnEnemy == true and targets(range + 20, false) or nil
			for _, soul in ipairs(kitTags:GetTagged("EvelynnSoul")) do
				local spot = soul:GetPivot().Position
				if (spot - root.Position).Magnitude <= range then
					local wanted = enemies == nil
					for _, enemy in ipairs(enemies or {}) do
						if (enemy.part.Position - spot).Magnitude <= 18 then
							wanted = true
							break
						end
					end
					if wanted then
						pcall(function()
							Game.remotes():Get("UseSpirit"):CallServer({ secret = soul:GetAttribute("SpiritSecret") })
						end)
						setthreadidentity(8)
						last = os.clock()
						BW.state.evelynnSpirits = (BW.state.evelynnSpirits or 0) + 1
						break
					end
				end
			end
		end)
	end)
	feature("BwKitElder", "Elder", function(undo, entry)
		local done = {}
		kitPrompts(undo, entry, "treeOrb", function()
			return Config.BwKitElderStreamer == true
		end)
		kitLoop(entry, function(root)
			if Config.BwKitElderStreamer == true then
				return
			end
			local range = tonumber(Config.BwKitElderRange) or 12
			for _, orb in ipairs(kitTags:GetTagged("treeOrb")) do
				if orb.Parent and os.clock() > (done[orb] or 0) and (orb:GetPivot().Position - root.Position).Magnitude <= range then
					task.wait(tonumber(Config.BwKitElderDelay) or 0.2)
					local _, now = body()
					if entry.on and now and orb.Parent and (orb:GetPivot().Position - now.Position).Magnitude <= range then
						if Config.BwKitElderAnimation ~= false then
							kitCollectShow("PUNCH", "CROP_HARVEST")
						end
						local ok, taken = pcall(function()
							return Game.remotes():Get("ConsumeTreeOrb"):CallServer({ treeOrbSecret = orb:GetAttribute("TreeOrbSecret") })
						end)
						setthreadidentity(8)
						if ok and taken then
							orb:Destroy()
						end
						done[orb] = os.clock() + 1
						BW.state.elderOrbs = (BW.state.elderOrbs or 0) + 1
					end
				end
			end
		end)
	end)
	local function kitMenuOpen()
		local ok, open = pcall(function()
			local layers = gameRequire(replicatedStorage.rbxts_include.node_modules["@easy-games"]["game-core"].out).UILayers
			return Game.apps():isLayerOpen(layers.MAIN) == true
		end)
		setthreadidentity(8)
		return ok and open == true
	end
	-- Whim: casts the spellbook at whoever you are hitting, and reads the element tomes for you.
	feature("BwKitWhim", "Whim", function(undo, entry)
		local readyAt, tomeAt, tried = 0, 0, {}
		local function mageUtil()
			return gameRequire(replicatedStorage.TS.games.bedwars.kit.kits.mage["mage-kit-util"]).MageKitUtil
		end
		local function spell(root)
			local book = carried("mage_spellbook")
			if not book then
				return
			end
			local source
			pcall(function()
				local util = mageUtil()
				local cycle = gameRequire(replicatedStorage.TS.balance["balance-file"]).BalanceFile.MAGE_ELEMENT_CYCLE
				local element = cycle[(me:GetAttribute("MageElementIndex") or 0) + 1]
				if not element or table.find(util.getUnlockedMageElements(me), element) == nil then
					element = "BASE"
				end
				source = util.MageElementMeta[element] and util.MageElementMeta[element].projectileSource
			end)
			setthreadidentity(8)
			local target = source and kitFacing(tonumber(Config.BwKitWhimRange) or 22, "BwKitWhim")
			if not target then
				return
			end
			local projectile = type(source.projectileType) == "function" and source.projectileType("mage_spellbook") or source.projectileType
			local meta = projectile and Game.projectileMeta()[projectile]
			if not meta then
				return
			end
			local before = kitSwitch(book.tool, true)
			task.wait(0.05)
			local _, now = body()
			if entry.on and now and target.part.Parent then
				local origin = now.Position + Vector3.new(0, 1.5, 0)
				local gravity = meta.gravitationalAcceleration or 196.2
				local direction, flight = ballistic(origin, target.part.Position, target.part.AssemblyLinearVelocity, meta.launchVelocity, gravity)
				if direction then
					local shot
					local ok, result = pcall(function()
						local ids = Game.idUtil()
						shot = ids.generateId(8)
						local item = Game.items()[book.itemType]
						local draw = math.max(1, item and item.projectileSource and item.projectileSource.maxStrengthChargeSec or 0)
						return Game.remotes():Get("ProjectileFire"):CallServer(book.tool, projectile, projectile, origin, now.Position, direction * meta.launchVelocity, shot, { shotId = ids.generateId(8), drawDurationSec = draw }, workspace:GetServerTimeNow() - 0.045)
					end)
					setthreadidentity(8)
					local accepted = ok and type(result) == "table" and result.accepted and true or false
					BW.state.whimShots = (BW.state.whimShots or 0) + 1
					BW.state.whimAccepted = accepted
					if accepted then
						pcall(function()
							if typeof(result.model) == "Instance" then
								result.model.Parent = replicatedStorage
							end
						end)
						-- the game expects the thrower to report the hit: done when the spell would arrive
						local model, part = target.model, target.part
						local landing = part.Position
						task.delay(math.clamp(tonumber(flight) or (landing - origin).Magnitude / meta.launchVelocity, 0.03, meta.lifetimeSec or 2), function()
							if entry.on and model.Parent and part.Parent and (part.Position - landing).Magnitude <= 8 then
								pcall(function()
									Game.remotes():Get("ProjectileHit"):SendToServer(shot, model)
								end)
								setthreadidentity(8)
								BW.state.whimHits = (BW.state.whimHits or 0) + 1
							end
						end)
						readyAt = os.clock() + (source.fireDelaySec or 0.5) + between("BwKitWhimRateLow", "BwKitWhimRateHigh")
						task.wait(tonumber(Config.BwKitWhimSwitch) or 0.02)
					else
						readyAt = os.clock() + 1
					end
				end
			end
			kitBack(before, book.tool, true)
		end
		local function learn(tome)
			local secret = tome:GetAttribute("TomeSecret")
			if not secret or (tried[secret] or 0) > os.clock() then
				return
			end
			tried[secret] = os.clock() + 3
			local ok, answer = pcall(function()
				return Game.remotes():Get("LearnElementTome"):CallServer({ secret = secret })
			end)
			setthreadidentity(8)
			BW.state.whimTomes = (BW.state.whimTomes or 0) + 1
			if not (ok and type(answer) == "table" and answer.element) then
				return
			end
			pcall(function()
				local controller = Game.controller("MageController")
				controller:destroyTomeGuidingBeam()
				controller:playLearnTomeEffect(me, tome, answer.element)
				local wait = gameRequire(replicatedStorage.TS.balance["balance-file"]).BalanceFile.LEARN_TOME_DURATION or 2
				task.delay(wait, function()
					pcall(function()
						controller:fadeOutTome(tome)
						if me.Character then
							mageUtil().changeMageKitAppearance(me, me.Character, answer.element)
						end
					end)
				end)
			end)
			setthreadidentity(8)
			if Config.BwKitWhimNotify ~= false then
				toast("Whim", "Learned the " .. tostring(answer.element) .. " element")
			end
		end
		kitLoop(entry, function(root)
			local now = os.clock()
			local _, _, kind = hand()
			if Config.BwKitWhimCast ~= false and kind == "sword" and now >= readyAt and (swungJustNow(0.2) or BW.kitTestSwing) then
				spell(root)
			end
			if Config.BwKitWhimTomes ~= false and now >= tomeAt then
				tomeAt = now + (tonumber(Config.BwKitWhimTomeDelay) or 0.5)
				local range = tonumber(Config.BwKitWhimTomeRange) or 10
				for _, tome in ipairs(kitTags:GetTagged("ElementTome")) do
					local part = tome.Parent and kitPart(tome)
					if part and (part.Position - root.Position).Magnitude <= range then
						learn(tome)
					end
				end
			end
		end)
	end)
	-- Kaida: claw attacks at range and (optionally) charges and drops the summon circle.
	feature("BwKitKaida", "Kaida", function(undo, entry)
		local busyUntil, lastClaw = 0, 0
		local function kaida()
			local util, balance
			pcall(function()
				util = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits.summoner["summoner-kit-util"])
				util = type(util.summoner_isItemClaw) == "function" and util or nil
				balance = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits.summoner["summoner-kit-balance"]).SummonerKitBalance
			end)
			setthreadidentity(8)
			return util, balance
		end
		local function claw(util)
			local held = hand()
			if held and util.summoner_isItemClaw(held.Name) then
				return held
			end
			if Config.BwKitKaidaHeld == true then
				return nil
			end
			for _, item in ipairs(inventoryItems()) do
				if util.summoner_isItemClaw(item.itemType) then
					return item.tool
				end
			end
			return nil
		end
		local function sorted(range)
			local list, root = kitTargets("BwKitKaida", range)
			table.sort(list, function(a, b)
				if Config.BwKitKaidaSort == "Health" then
					return a.life.Health < b.life.Health
				end
				return a.distance < b.distance
			end)
			return list[1], root
		end
		local function cast(util, balance)
			local _, root = body()
			if not root then
				return
			end
			local limit = math.min(tonumber(Config.BwKitKaidaSummonRange) or 45, balance and tonumber(balance.SPELL_CAST_RANGE) or 45)
			local point
			local ok = pcall(function()
				local indicator = gameRequire(replicatedStorage.TS.games.bedwars.items["ability-indicator"]["ability-indicator-util"]).AbilityIndicatorUtil
				local rules = { allowArenaBarrierTarget = false }
				if Config.BwKitKaidaAt == "Camera" then
					local view = workspace.CurrentCamera.CFrame
					local spot = indicator:calculateBlockTargetPoint(view.Position, view.LookVector, 300, nil, rules)
					if spot and (spot - root.Position).Magnitude <= limit then
						point = spot
					end
				else
					local target = sorted(limit)
					if target then
						local spot = indicator:calculateBlockTargetPoint(target.part.Position + Vector3.new(0, 3, 0), Vector3.new(0, -1, 0), 30, nil, rules)
						point = spot and (spot - root.Position).Magnitude <= limit and spot or target.part.Position
					end
				end
			end)
			setthreadidentity(8)
			local abilities = Game.abilities()
			if not (ok and point and abilities:canUseAbility("summoner_start_charging")) then
				setthreadidentity(8)
				return
			end
			busyUntil = os.clock() + 6
			pcall(function()
				abilities:useAbility("summoner_start_charging", nil, { targetPosition = point })
			end)
			setthreadidentity(8)
			BW.state.kaidaCasts = (BW.state.kaidaCasts or 0) + 1
			local needed = 1
			pcall(function()
				local level = util.summoner_getPlayerSpellLevel(me) or 1
				needed = math.max(util.summoner_getTotalCastTimeRequired(level) * (tonumber(Config.BwKitKaidaCharge) or 100) / 100, balance.SPELL_MINIMUM_CAST_TIME or 0)
			end)
			local controller = Game.controller("SummonerKitController")
			local function casting()
				local good, value = pcall(function()
					return controller:isPlayerCastingSpell(me)
				end)
				return good and value == true
			end
			local untilAt = os.clock() + needed
			while os.clock() < untilAt and entry.on and body() and casting() do
				task.wait()
			end
			if entry.on and body() and casting() then
				pcall(function()
					abilities:useAbility("summoner_finish_charging")
				end)
				BW.state.kaidaReleased = (BW.state.kaidaReleased or 0) + 1
			end
			setthreadidentity(8)
			busyUntil = 0
		end
		kitLoop(entry, function(root)
			local util, balance = kaida()
			if not util then
				return
			end
			local controller = Game.controller("SummonerKitController")
			local casting = false
			pcall(function()
				casting = controller:isPlayerCastingSpell(me) == true
			end)
			local canCast = false
			if Config.BwKitKaidaSummon == true and os.clock() > busyUntil and not casting then
				pcall(function()
					canCast = Game.abilities():canUseAbility("summoner_start_charging") == true
				end)
			end
			setthreadidentity(8)
			if canCast then
				task.spawn(cast, util, balance)
			end
			if Config.BwKitKaidaMouse == true and not inputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				return
			end
			if Config.BwKitKaidaGui == true and kitMenuOpen() then
				return
			end
			local tool = claw(util)
			local hands = Game.controller("SummonerClawHandController")
			local last = hands and type(hands.lastAttackTime) == "number" and hands.lastAttackTime or lastClaw
			local serverNow = workspace:GetServerTimeNow()
			if not tool or serverNow - last <= (balance and balance.CLAW_COOLDOWN or 0.5) or (casting and Config.BwKitKaidaDuring == false) then
				return
			end
			local target = sorted(tonumber(Config.BwKitKaidaSwing) or 32)
			if not target then
				return
			end
			local offset = target.part.Position - root.Position
			local distance = offset.Magnitude
			local direction = distance > 0.001 and offset / distance or root.CFrame.LookVector
			kitSwitch(tool, false)
			if distance <= (tonumber(Config.BwKitKaidaAttack) or 32) then
				pcall(function()
					Game.remotes():Get("SummonerClawAttackRequest"):SendToServer({ position = root.Position + direction * math.max(distance - 16.399, 0), direction = direction, clientTime = serverNow })
				end)
				BW.state.kaidaClaws = (BW.state.kaidaClaws or 0) + 1
			end
			lastClaw = serverNow
			pcall(function()
				if hands then
					hands.lastAttackTime = serverNow
				end
				local show = Game.controller("SummonerClawController")
				if show and type(show.clawAttack) == "function" then
					show:clawAttack(me, root.Position, direction, tool.Name)
				end
			end)
			setthreadidentity(8)
		end)
	end)
	-- Abaddon: keeps a set number of your scarab hives standing around you.
	feature("BwKitAbaddon", "Abaddon", function(undo, entry)
		local nextAt = 0
		kitLoop(entry, function(root)
			local abilities = Game.abilities()
			local usable = false
			pcall(function()
				usable = os.clock() >= nextAt and abilities:canUseAbility("place_scarab_hive", { disableBlockedAbilityAlert = true }) == true
			end)
			setthreadidentity(8)
			if not usable then
				return
			end
			local range, wanted, standing = tonumber(Config.BwKitAbaddonRange) or 40, tonumber(Config.BwKitAbaddonHives) or 3, 0
			for _, hive in ipairs(kitTags:GetTagged("scarab_spawner")) do
				local part = kitPart(hive)
				if part and (hive:GetAttribute("PlacedByUserId") == me.UserId or part:GetAttribute("PlacedByUserId") == me.UserId) and (part.Position - root.Position).Magnitude <= range then
					standing += 1
				end
			end
			if standing < wanted then
				nextAt = os.clock() + (tonumber(Config.BwKitAbaddonDelay) or 1.5)
				pcall(function()
					abilities:useAbility("place_scarab_hive")
				end)
				setthreadidentity(8)
				BW.state.abaddonHives = (BW.state.abaddonHives or 0) + 1
			end
		end)
	end)
	-- Trap: rings a bed with traps or throws them ahead of enemies; sets off armed explosives.
	feature("BwKitTrap", "Trap", function(undo, entry)
		local TYPES = { Snap = "snap_trap", Venom = "venom_trap", Explosive = "explosive_trap" }
		local recent = {}
		local throwAt, switchAt, detonateAt, ringCount = 0, 0, 0, 0
		local sight = RaycastParams.new()
		sight.FilterType = Enum.RaycastFilterType.Exclude
		local function modules()
			local util, constants, armed
			pcall(function()
				local folder = replicatedStorage.TS.games.bedwars.kit.kits.trapper
				util = gameRequire(folder["trapper-util"])
				constants = gameRequire(folder["trapper-constants"])
				armed = gameRequire(folder["snap-trap-state"]).SnapTrapState.ACTIVE
			end)
			setthreadidentity(8)
			return util, constants, armed
		end
		local function ray(origin, direction)
			return workspace:Raycast(origin, direction, sight)
		end
		local function blockAtPoint(point)
			local engine = Game.blockEngine()
			return engine:getStore():getBlockAt(engine:getBlockPosition(point))
		end
		kitLoop(entry, function(root, character)
			local util, constants, armedState = modules()
			if not (util and constants) then
				return
			end
			local controller = Game.controller("TrapperController")
			local abilities = Game.abilities()
			local quiet = { disableBlockedAbilityAlert = true }
			local balance = constants.TrapperBalance
			local now = os.clock()
			local function call(work, fallback)
				local ok, value = pcall(work)
				setthreadidentity(8)
				if ok then
					return value
				end
				return fallback
			end
			local function stocked(trap)
				return call(function()
					local meta = constants.TrapperTrapMeta[trap]
					return meta ~= nil and controller ~= nil and controller:canUseAbilities() and util.getTrapCount(me, trap) > 0 and util.getPlacedTrapCount(me, trap) < meta.maxPlaced
				end, false) == true
			end
			local function chooseTrap(forEnemies)
				local fixed = TYPES[Config.BwKitTrapType]
				if fixed then
					return stocked(fixed) and fixed or nil
				end
				if forEnemies then
					local selected = call(function()
						return util.getSelectedTrap(me)
					end)
					if selected and stocked(selected) then
						return selected
					end
					for _, trap in ipairs(constants.TrapperTraps) do
						if stocked(trap) then
							return trap
						end
					end
					return nil
				end
				for name in tostring(Config.BwKitTrapList or ""):gmatch("[^,%s]+") do
					local kitTrap = util.isTrapperTrap(name)
					if (kitTrap and stocked(name)) or (not kitTrap and carried(name)) then
						return name
					end
				end
				return nil
			end
			local function ground(point)
				local hit = ray(point + Vector3.new(0, 3, 0), Vector3.new(0, -24, 0))
				if hit and hit.Normal.Y > 0.99 then
					local spot = hit.Position + Vector3.new(0, 0.15, 0)
					return Vector3.new(math.round(spot.X / 3) * 3, math.round(spot.Y / 3) * 3, math.round(spot.Z / 3) * 3)
				end
				return nil
			end
			local function place(spot, trap)
				local key = tostring(spot)
				if now < (recent[key] or 0) or blockAtPoint(spot) then
					return false
				end
				local eye = root.Position + Vector3.new(0, 1, 0)
				local reach = math.min(tonumber(Config.BwKitTrapPlaceRange) or 30, balance.ThrowRange)
				if (spot - eye).Magnitude > reach then
					return false
				end
				if util.isTrapperTrap(trap) then
					if not call(function()
						return util.canThrowTrap(eye, spot, ray, Vector3.yAxis)
					end, false) or not stocked(trap) or controller.currentAim then
						return false
					end
					if call(function()
						return util.getSelectedTrap(me)
					end) ~= trap then
						if now >= switchAt and call(function()
							return abilities:canUseAbility("trapper_switch", quiet)
						end, false) then
							switchAt = now + math.max(balance.SwitchCooldown, 0.25)
							call(function()
								abilities:useAbility("trapper_switch", nil, { trapType = trap })
							end)
						end
						return false
					end
					local aim = { character = character, trapType = trap, source = "binding", released = true, payload = { trapType = trap, target = spot, normal = Vector3.yAxis } }
					controller.currentAim = aim
					local thrown = call(function()
						if not abilities:canUseAbility("trapper_throw", quiet) then
							return false
						end
						abilities:useAbility("trapper_throw", nil, aim.payload)
						return true
					end, false)
					if controller.currentAim == aim then
						call(function()
							controller:cancelAim()
						end)
						controller.currentAim = nil
					end
					if not thrown then
						return false
					end
				else
					local casting = me:GetAttribute("IsCasting")
					if not blockAtPoint(spot - Vector3.new(0, 3, 0)) or (casting and casting ~= 0 and casting ~= "") then
						return false
					end
					local held = hand()
					BW.placeAt(spot, trap)
					if Config.BwKitTrapBack ~= false and held and BW.selectOnHotbar then
						task.delay(0.15, BW.selectOnHotbar, held)
					end
				end
				recent[key] = now + 2
				BW.state.trapPlaced = (BW.state.trapPlaced or 0) + 1
				if Config.BwKitTrapNotify == true then
					toast("Trap", "Placed " .. trap, 3)
				end
				return true
			end
			local explosivesArmed = Config.BwKitTrapDetonate ~= false and call(function()
				return util.getArmedTrapCount(me, "explosive_trap") > 0
			end, false) == true
			local enemiesMode = Config.BwKitTrapMode == "Enemies"
			local list = {}
			if (explosivesArmed and now >= detonateAt) or (enemiesMode and now >= throwAt) then
				list = kitTargets("BwKitTrap", explosivesArmed and 1000 or (tonumber(Config.BwKitTrapPlaceRange) or 30) + 15)
				table.sort(list, function(a, b)
					return a.distance < b.distance
				end)
			end
			local filter = { workspace.CurrentCamera, character }
			for _, target in ipairs(list) do
				filter[#filter + 1] = target.model
			end
			for _, thing in ipairs(kitTags:GetTagged("DontBlockAbilityRaycast")) do
				filter[#filter + 1] = thing
			end
			sight.FilterDescendantsInstances = filter
			if explosivesArmed and now >= detonateAt and call(function()
				return controller:canUseAbilities() and abilities:canUseAbility("trapper_detonate", quiet)
			end, false) then
				local radius = balance.ExplosionRadius or 10
				for _, trap in ipairs(kitTags:GetTagged("trapper_trap")) do
					if trap.Name == "explosive_trap" and trap:GetAttribute("PlacedByUserId") == me.UserId and trap:GetAttribute("SnapTrapState") == armedState then
						local centre = call(function()
							return util.trapSurfacePosition(trap.Position, trap:GetAttribute("TrapperSurfaceNormal") or Vector3.yAxis)
						end, trap.Position)
						for _, target in ipairs(list) do
							local at = target.part.Position
							if (at - centre).Magnitude <= radius and (at + target.part.AssemblyLinearVelocity * balance.ExplosionDelay - centre).Magnitude <= radius then
								detonateAt = now + math.max(balance.DetonateCooldown, balance.ExplosionDelay)
								call(function()
									abilities:useAbility("trapper_detonate")
								end)
								BW.state.trapDetonations = (BW.state.trapDetonations or 0) + 1
								break
							end
						end
					end
					if detonateAt > now then
						break
					end
				end
			end
			if now >= throwAt then
				local trap = chooseTrap(enemiesMode)
				local done = false
				if trap and enemiesMode then
					local eye = root.Position + Vector3.new(0, 1, 0)
					local setup = balance.SettleTime + (constants.TrapperTrapMeta[trap] and constants.TrapperTrapMeta[trap].setupTime or 0) + me:GetNetworkPing()
					for _, target in ipairs(list) do
						if done then
							continue
						end
						local at = target.part.Position
						local lead = target.part.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * (call(function()
							return util.trapThrowDuration(eye, at)
						end, 0.5) + setup)
						if lead.Magnitude > 18 then
							lead = lead.Unit * 18
						end
						local feet = Vector3.new(at.X, at.Y - (target.life.HipHeight - 1.5), at.Z)
						for _, share in ipairs({ 1, 0.5, 0 }) do
							local spot = ground(feet + lead * share)
							if spot and place(spot, trap) then
								done = true
								break
							end
						end
					end
				elseif trap then
					local wantMine = Config.BwKitTrapBed ~= "Enemy bed"
					local noBreak = "Team" .. tostring(me:GetAttribute("Team") or -1) .. "NoBreak"
					local bed, nearest = nil, tonumber(Config.BwKitTrapBedRange) or 20
					for _, candidate in ipairs(kitTags:GetTagged("bed")) do
						local distance = (candidate.Position - root.Position).Magnitude
						if (candidate:GetAttribute(noBreak) and true or false) == wantMine and distance < nearest then
							bed, nearest = candidate, distance
						end
					end
					if bed then
						local edge = (tonumber(Config.BwKitTrapRadius) or 2) * 3
						for x = -edge, edge, 3 do
							for z = -edge, edge, 3 do
								if not done and (math.abs(x) == edge or math.abs(z) == edge) then
									local spot = ground(bed.Position + Vector3.new(x, 0, z))
									if spot and place(spot, trap) then
										done = true
									end
								end
							end
						end
					end
				end
				if done then
					ringCount = enemiesMode and 0 or ringCount + 1
					local rest = enemiesMode or ringCount >= (tonumber(Config.BwKitTrapAmount) or 3)
					throwAt = os.clock() + math.max(balance.ThrowCooldown or 0.35, rest and (tonumber(Config.BwKitTrapDelay) or 0.5) or 0)
					if rest then
						ringCount = 0
					end
				end
			end
			for key, expires in pairs(recent) do
				if now >= expires then
					recent[key] = nil
				end
			end
		end)
	end)
	-- Jade and Void Regent: slam the hammer / axe just before you land; the axe can also dash back from the void.
	local function kitSlam(entry, tool, legitKey, delayKey, ability, use)
		-- the tool in the hand and the one in the inventory list are different objects: compare by name
		local function holding()
			local held = hand()
			return held ~= nil and held.Name == tool.Name
		end
		if not holding() then
			kitSwitch(tool, Config[legitKey] == true)
			task.wait(tonumber(Config[delayKey]) or 0.05)
			local limit = os.clock() + 0.3
			while Config[legitKey] == true and not holding() and os.clock() < limit do
				task.wait()
			end
		end
		-- the silent switch never shows in the hand, and the game accepts the slam without it
		if entry.on and body() and (Config[legitKey] ~= true or holding()) then
			local ok = pcall(function()
				if Game.abilities():canUseAbility(ability, { disableBlockedAbilityAlert = true }) then
					use()
				end
			end)
			setthreadidentity(8)
			return ok
		end
		return false
	end
	local function kitMapRay()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		return function(origin, direction)
			local map = workspace:FindFirstChild("Map")
			params.FilterDescendantsInstances = map and { map } or {}
			return workspace:Raycast(origin, direction, params)
		end
	end
	local function kitAbilityReady(ability)
		local ok, ready = pcall(function()
			return Game.abilities():canUseAbility(ability, { disableBlockedAbilityAlert = true })
		end)
		setthreadidentity(8)
		return ok and ready == true
	end
	feature("BwKitJade", "Jade", function(undo, entry)
		local nextAt = 0
		local ray = kitMapRay()
		undo(runService.Heartbeat:Connect(function()
			local _, root = body()
			local controller = Game.controller("JadeHammerController")
			local now = os.clock()
			if not (root and controller) or now < nextAt or root.AssemblyLinearVelocity.Y > -(tonumber(Config.BwKitJadeFall) or 10) then
				return
			end
			if not ray(root.Position, Vector3.new(0, -(tonumber(Config.BwKitJadeHeight) or 15), 0)) or not kitAbilityReady("jade_hammer_jump") then
				return
			end
			local held = hand()
			local hammer = held and held.Name:find("jade_hammer", 1, true) and held or nil
			if not hammer and Config.BwKitJadeHeld ~= true then
				for _, item in ipairs(inventoryItems()) do
					if item.itemType:find("jade_hammer", 1, true) then
						hammer = item.tool
						break
					end
				end
			end
			if hammer then
				local cooldown = 3
				pcall(function()
					local module = gameRequire(replicatedStorage.TS.balance["jade-balance"])
					cooldown = (module.JadeBalance or module).HAMMER_COOLDOWN or cooldown
				end)
				setthreadidentity(8)
				nextAt = now + cooldown
				task.spawn(function()
					if kitSlam(entry, hammer, "BwKitJadeLegit", "BwKitJadeSwitch", "jade_hammer_jump", function()
						controller:useJadeHammer()
					end) then
						BW.state.jadeSlams = (BW.state.jadeSlams or 0) + 1
					end
				end)
			end
		end))
	end)
	feature("BwKitRegent", "VoidRegent", function(undo, entry)
		local nextAt, clutchAt = 0, 0
		local ray = kitMapRay()
		local function axe()
			local held = hand()
			if held and held.Name == "void_axe" then
				return held
			end
			if Config.BwKitRegentHeld == true then
				return nil
			end
			local item = carried("void_axe")
			return item and item.tool or nil
		end
		--- Nearest block top within `range` that has air above it.
		local function nearGround(point, range)
			local engine = Game.blockEngine()
			local store = engine:getStore()
			local low, high = engine:getBlockPosition(point - Vector3.new(range, range, range)), engine:getBlockPosition(point + Vector3.new(range, range, range))
			local best, bestDistance = nil, range * range
			for x = low.X, high.X do
				for y = low.Y, high.Y do
					for z = low.Z, high.Z do
						local centre = Vector3.new(x * 3, y * 3, z * 3)
						local offset = point - centre
						local distance = offset:Dot(offset)
						if distance < bestDistance and store:getBlockAt(Vector3.new(x, y, z)) and not store:getBlockAt(Vector3.new(x, y + 1, z)) then
							best, bestDistance = centre + Vector3.new(0, 3, 0), distance
						end
					end
				end
			end
			return best
		end
		local function slam(tool, counter)
			task.spawn(function()
				local controller = Game.controller("VoidAxeController")
				if kitSlam(entry, tool, "BwKitRegentLegit", "BwKitRegentSwitch", "void_axe_jump", function()
					controller:useVoidAxe()
				end) then
					BW.state[counter] = (BW.state[counter] or 0) + 1
				end
			end)
		end
		undo(runService.Heartbeat:Connect(function()
			local _, root = body()
			if not (root and Game.controller("VoidAxeController")) then
				return
			end
			local now = os.clock()
			local falling = root.AssemblyLinearVelocity.Y
			local position = root.Position
			if Config.BwKitRegentClutch == true and now >= clutchAt and falling < -(tonumber(Config.BwKitRegentClutchFall) or 10) and not ray(position, Vector3.new(0, -(tonumber(Config.BwKitRegentClutchDepth) or 60), 0)) and kitAbilityReady("void_axe_jump") then
				local tool = axe()
				clutchAt = now + 0.5
				local ground = tool and nearGround(position, math.min(tonumber(Config.BwKitRegentClutchRange) or 45, 60))
				if ground and (Vector3.new(ground.X, 0, ground.Z) - Vector3.new(position.X, 0, position.Z)).Magnitude > 0 then
					if Config.BwKitRegentFace ~= false then
						root.CFrame = CFrame.lookAt(position, Vector3.new(ground.X, position.Y, ground.Z))
					end
					slam(tool, "regentClutches")
				end
			end
			if now >= nextAt and falling <= -(tonumber(Config.BwKitRegentFall) or 10) and ray(position, Vector3.new(0, -(tonumber(Config.BwKitRegentHeight) or 15), 0)) and kitAbilityReady("void_axe_jump") then
				local tool = axe()
				if tool then
					local cooldown = 3
					pcall(function()
						local module = gameRequire(replicatedStorage.TS.balance["void-regent-balance"])
						cooldown = (module.VoidRegentBalance or module).AXE_COOLDOWN or cooldown
					end)
					setthreadidentity(8)
					nextAt = now + cooldown
					slam(tool, "regentSlams")
				end
			end
		end))
	end)
	-- Noelle: sends each kind of slime to the teammate picked for it.
	feature("BwKitNoelle", "Noelle", function(undo, entry)
		local KINDS = { ["Frosty Slime"] = "BwKitNoelleFrosty", ["Heal Slime"] = "BwKitNoelleHeal", ["Sticky Slime"] = "BwKitNoelleSticky", ["Void Slime"] = "BwKitNoelleVoid" }
		local function playerNamed(text)
			text = tostring(text or ""):lower():gsub("%s", "")
			if text == "" or text == "none" then
				return nil
			end
			for _, player in ipairs(players:GetPlayers()) do
				if (player == me or team(player) == team(me)) and (player.Name:lower() == text or player.DisplayName:lower():gsub("%s", "") == text) then
					return player
				end
			end
			return nil
		end
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.5)
				local held = hand()
				local folder = workspace:FindFirstChild("SlimeModelFolder")
				if body() and folder and (Config.BwKitNoelleHeld ~= true or (held and held.Name == "slime_tamer_flute")) then
					for _, slime in ipairs(folder:GetChildren()) do
						local data = slime:FindFirstChild("SlimeData")
						local record = data and data.Value
						local tamer = record and record:FindFirstChild("Tamer")
						if tamer and tamer.Value == me.UserId then
							local kind = slime.Name:gsub("_" .. me.Name, ""):gsub("Slime", " Slime")
							local target = KINDS[kind] and playerNamed(Config[KINDS[kind]])
							local following = record:FindFirstChild("Following")
							if target and following and following.Value ~= target.UserId then
								local ok, answer = pcall(function()
									return Game.remotes():Get("RequestMoveSlime"):CallServer({ slimeId = record:GetAttribute("Id"), targetPlayerUserId = target.UserId })
								end)
								setthreadidentity(8)
								BW.state.noelleMoves = (BW.state.noelleMoves or 0) + 1
								if ok and answer then
									if following.Parent then
										following.Value = target.UserId
									end
									if Config.BwKitNoelleNotify == true then
										toast("Noelle", "Directed " .. kind .. " to " .. target.DisplayName .. " (" .. target.Name .. ")")
									end
								end
							end
						end
					end
				end
			end
		end)
	end)
	-- Cyber: flies your drone to emeralds / diamonds, grabs them and brings them to you or your generator.
	feature("BwKitCyber", "Cyber", function(undo, entry)
		local SKY = 10000
		local skip, watched = {}, {}
		local drone, glow, lastThrow
		local function teamGenerator()
			local generator = kitTags:GetTagged(tostring(me:GetAttribute("Team")) .. "_TeamOreGenerator")[1]
			return generator and generator.PrimaryPart
		end
		local function getDrone()
			local held = hand()
			if Config.BwKitCyberHeld == true and not (held and held.Name == "drone") then
				return nil
			end
			if drone and drone.Parent and drone.PrimaryPart then
				return drone
			end
			drone = nil
			for _, model in ipairs(kitTags:GetTagged("Drone")) do
				if model:GetAttribute("PlayerUserId") == me.UserId and model.PrimaryPart then
					if not watched[model] then
						local function changed()
							if not model:GetAttribute("HeldItem") then
								return
							end
							repeat
								local part = model.PrimaryPart
								if not part or not model.Parent then
									break
								end
								pcall(function()
									Game.remotes():Get("DropDroneItem"):SendToServer({ direction = Vector3.new(1000, 10, 0), position = part.Position })
								end)
								setthreadidentity(8)
								BW.state.cyberDrops = (BW.state.cyberDrops or 0) + 1
								lastThrow = { at = os.clock(), name = model:GetAttribute("HeldItem"), from = part.Position }
								task.wait(0.1)
							until not model:GetAttribute("HeldItem") or not entry.on
						end
						watched[model] = { model:GetAttributeChangedSignal("HeldItem"):Connect(changed), model:GetAttributeChangedSignal("HeldItemAmount"):Connect(changed) }
					end
					drone = model
					return model
				end
			end
			if carried("drone") then
				local ok, launched = pcall(function()
					return Game.remotes():Get("FireGuidedProjectile"):CallServer("drone")
				end)
				setthreadidentity(8)
				BW.state.cyberLaunches = (BW.state.cyberLaunches or 0) + 1
				BW.state.cyberLaunchAnswer = ok and launched and true or false
				task.wait(0.5)
			end
			return nil
		end
		local function ascend(model)
			local part = model.PrimaryPart
			if part and model.Parent then
				part.AssemblyLinearVelocity = Vector3.zero
				part.CFrame = CFrame.new(part.Position.X, SKY, part.Position.Z)
			end
		end
		local function wantedDrop(model)
			local part = model.PrimaryPart
			local drops = workspace:FindFirstChild("ItemDrops")
			if not (part and drops) then
				return nil
			end
			if Config.BwKitCyberTargets == true then
				for _, player in ipairs(players:GetPlayers()) do
					local theirs = player ~= me and team(player) ~= team(me) and player.Character and player.Character.PrimaryPart
					if theirs and (theirs.Position - part.Position).Magnitude <= 60 then
						return nil
					end
				end
			end
			local mine = Config.BwKitCyberSplit ~= false and teamGenerator()
			local best, nearest
			for _, drop in ipairs(drops:GetChildren()) do
				if drop:IsA("BasePart") and listed(Config.BwKitCyberList, drop.Name) and os.clock() > (skip[drop] or 0) and drop.Position.Y > 0 and drop.AssemblyLinearVelocity.Y == 0 and not (mine and (drop.Position - mine.Position).Magnitude <= 20) then
					local distance = (drop.Position - part.Position).Magnitude
					if not nearest or distance < nearest then
						best, nearest = drop, distance
					end
				end
			end
			return best
		end
		--- Glides the drone level towards a point; true once it is within `close` studs (flat).
		local function glide(model, goal, close, keepGoing)
			local flatDistance = math.huge
			repeat
				local part = model.PrimaryPart
				if not (part and model.Parent) then
					return false, flatDistance
				end
				part.CanCollide = false
				part.AssemblyAngularVelocity = Vector3.zero
				local flat = (goal() - part.Position) * Vector3.new(1, 0, 1)
				flatDistance = flat.Magnitude
				part.AssemblyLinearVelocity = flatDistance > 0.001 and flat.Unit * 30 or Vector3.zero
				task.wait()
			until not entry.on or flatDistance <= close or not keepGoing()
			return flatDistance <= close, flatDistance
		end
		local function watchDrops(folder)
			undo(folder.ChildAdded:Connect(function(drop)
				if not drop:IsA("BasePart") then
					return
				end
				-- what the drone lets go of is thrown hard along +X: that is how its drops are told apart
				-- (the speed often has not arrived yet when the drop appears, so a drop of the item the drone just
				-- let go of, appearing where it was, counts too)
				local thrown = drop.AssemblyLinearVelocity.X > 100
				for _ = 1, 6 do
					if thrown then
						break
					end
					task.wait()
					thrown = drop.Parent ~= nil and drop.AssemblyLinearVelocity.X > 100
				end
				local recent = lastThrow and os.clock() - lastThrow.at < 1.5 and (lastThrow.name == nil or lastThrow.name == drop.Name)
				if not thrown and recent and drop.Parent then
					local drone = getDrone()
					local from = drone and drone.PrimaryPart and drone.PrimaryPart.Position or lastThrow.from
					thrown = (drop.Position - from).Magnitude <= 60 or (drop.Position - lastThrow.from).Magnitude <= 60
				end
				if not entry.on or not drop.Parent or not thrown then
					return
				end
				BW.state.cyberThrown = (BW.state.cyberThrown or 0) + 1
				skip[drop] = os.clock() + 5
				local amount, parent = drop:GetAttribute("Amount") or 1, drop.Parent
				local _, hadBefore = carried(drop.Name)
				if Config.BwKitCyberMode ~= "Generator" then
					repeat
						local _, root = body()
						if not root then
							break
						end
						drop.AssemblyLinearVelocity = Vector3.zero
						drop.CFrame = root.CFrame - Vector3.new(0, 4, 0)
						task.spawn(function()
							pcall(function()
								Game.remotes():Get("PickupItemDrop"):CallServer({ itemDrop = drop })
							end)
							setthreadidentity(8)
						end)
						task.wait(0.02)
					until not entry.on or drop.Parent ~= parent
					task.wait(0.3)
					-- only what really reached the pockets counts: a drop can also just vanish
					if drop.Parent ~= parent and (select(2, carried(drop.Name)) or 0) > (hadBefore or 0) then
						BW.state.cyberCollected = (BW.state.cyberCollected or 0) + amount
						toast("Cyber", "Collected " .. amount .. " " .. drop.Name, 4)
					end
				else
					local generator = teamGenerator()
					local started = os.clock()
					while generator and generator.Parent and entry.on and os.clock() - started < 1 and drop.Parent == parent do
						drop.AssemblyLinearVelocity = Vector3.zero
						drop.CFrame = generator.CFrame
						task.wait()
					end
					toast("Cyber", generator and ("Dropped " .. amount .. " " .. drop.Name) or "Generator not found", 8)
				end
			end))
		end
		local drops = workspace:FindFirstChild("ItemDrops")
		if drops then
			watchDrops(drops)
		else
			local waiting
			waiting = workspace.ChildAdded:Connect(function(child)
				if child.Name == "ItemDrops" then
					waiting:Disconnect()
					watchDrops(child)
				end
			end)
			undo(waiting)
		end
		undo(function()
			for _, model in ipairs(kitTags:GetTagged("Drone")) do
				if model:GetAttribute("PlayerUserId") == me.UserId and model.PrimaryPart then
					local at = model.PrimaryPart.CFrame
					model.PrimaryPart.CFrame = CFrame.new(at.X, 500, at.Z)
				end
			end
			for _, connections in pairs(watched) do
				for _, connection in ipairs(connections) do
					connection:Disconnect()
				end
			end
			if glow then
				glow:Destroy()
			end
		end)
		task.spawn(function()
			while entry.on and B.alive do
				task.wait()
				local model = getDrone()
				local part = model and model.PrimaryPart
				if not part then
					task.wait(0.2)
					continue
				end
				local drop = wantedDrop(model)
				if drop then
					ascend(model)
					task.wait(0.3)
					if Config.BwKitCyberShow ~= false then
						glow = Instance.new("Highlight")
						glow.FillColor, glow.FillTransparency, glow.OutlineTransparency, glow.OutlineColor = Color3.new(1, 1, 1), 0, 0.5, Color3.new()
						pcall(function()
							glow.Parent = drop
						end)
					end
					local folder = drop.Parent
					local spot = drop.Position
					local arrived, away = glide(model, function()
						spot = drop.Parent and drop.Position or spot
						return spot
					end, 2, function()
						return drop.Parent == folder
					end)
					if entry.on and model.Parent and away <= 5 then
						local started, under = os.clock(), nil
						repeat
							local body = model.PrimaryPart
							if body and model.Parent then
								if not under then
									local map = workspace:FindFirstChild("Map")
									local params = RaycastParams.new()
									params.FilterType = Enum.RaycastFilterType.Include
									params.FilterDescendantsInstances = map and { map } or {}
									local floor = workspace:Raycast(spot + Vector3.new(0, 1, 0), Vector3.new(0, -5, 0), params)
									local box = model:FindFirstChild("Hitbox")
									under = CFrame.new(spot.X, (floor and floor.Position.Y or spot.Y) - (box and box:IsA("BasePart") and box.Size.Y or body.Size.Y), spot.Z)
								end
								body.AssemblyLinearVelocity = Vector3.zero
								body.AssemblyAngularVelocity = Vector3.new(0, -30, 0)
								body.CFrame = under
							end
							task.wait(0.02)
						until not entry.on or not model.Parent or os.clock() - started >= 1.25
						BW.state.cyberGrabs = (BW.state.cyberGrabs or 0) + 1
						ascend(model)
					end
					if glow then
						glow:Destroy()
						glow = nil
					end
				else
					ascend(model)
					for name in tostring(Config.BwKitCyberList or ""):gmatch("[^,%s]+") do
						local nearest, distance
						for _, generator in ipairs(kitTags:GetTagged(name .. "_OreGenerator")) do
							local base = generator.PrimaryPart
							if base and (not distance or (base.Position - part.Position).Magnitude < distance) then
								nearest, distance = base, (base.Position - part.Position).Magnitude
							end
						end
						if nearest then
							glide(model, function()
								return nearest.Position
							end, 5, function()
								return model.Parent ~= nil and wantedDrop(model) == nil
							end)
						end
					end
				end
			end
		end)
	end)
	-- Ability kits: each one presses a kit ability when its condition holds.
	local function kitUse(ability, payload)
		local ok = pcall(function()
			if payload ~= nil then
				Game.abilities():useAbility(ability, nil, payload)
			else
				Game.abilities():useAbility(ability)
			end
		end)
		setthreadidentity(8)
		BW.state.abilityUses = BW.state.abilityUses or {}
		BW.state.abilityUses[ability] = (BW.state.abilityUses[ability] or 0) + 1
		return ok
	end
	local function kitEnemyBedNear(root, range)
		local noBreak = "Team" .. tostring(me:GetAttribute("Team") or -1) .. "NoBreak"
		for _, bed in ipairs(kitTags:GetTagged("bed")) do
			if not bed:GetAttribute(noBreak) and (bed.Position - root.Position).Magnitude <= range then
				return bed
			end
		end
		return nil
	end
	--- key, name, ability, check(root, character) -> true to press, delayKey (seconds between presses)
	local function abilityKit(key, name, ability, check, delayKey)
		feature(key, name, function(undo, entry)
			local nextAt = 0
			kitLoop(entry, function(root, character)
				local id = type(ability) == "function" and ability() or ability
				if os.clock() < nextAt or not id or not kitAbilityReady(id) then
					return
				end
				local wanted = check == nil or check(root, character)
				setthreadidentity(8)
				if wanted then
					nextAt = os.clock() + (delayKey and tonumber(Config[delayKey]) or 0)
					kitUse(id)
				end
			end)
		end)
	end
	local function enemiesWithin(rangeKey, fallback, countKey, npcsKey)
		return function()
			local prefix = npcsKey and npcsKey:gsub("Npcs$", "")
			local list = kitList(tonumber(Config[rangeKey]) or fallback, prefix and KIT_TARGETED[prefix] and prefix or (npcsKey and Config[npcsKey] == true))
			return #list >= (countKey and tonumber(Config[countKey]) or 1)
		end
	end
	abilityKit("BwKitGrove", "Grove", "spirit_gardener_water", nil, "BwKitGroveDelay")
	abilityKit("BwKitRagnar", "Ragnar", "berserker_rage", function(root)
		return kitEnemyBedNear(root, 22) ~= nil
	end)
	abilityKit("BwKitMushroom", "Mushroom", function()
		return ({ Mushrooms = "alchemist_add_mushrooms", Flowers = "alchemist_add_flower", Thorns = "alchemist_add_thorns" })[Config.BwKitMushroomIngredient]
	end, nil, "BwKitMushroomDelay")
	abilityKit("BwKitWarrior", "Warrior", "warrior_strike", enemiesWithin("BwKitWarriorRange", 14, "BwKitWarriorCount", "BwAutoWarriorNpcs"))
	abilityKit("BwKitKrystal", "Krystal", "skating_freeze", function(root)
		local bed = kitEnemyBedNear(root, 22)
		if not bed then
			return false
		end
		for _, block in ipairs(kitTags:GetTagged("block")) do
			if block:GetAttribute("PlacedByUserId") and (block.Position - bed.Position).Magnitude <= 20 then
				return true
			end
		end
		return false
	end)
	abilityKit("BwKitArachne", "Arachne", "spider_queen_summon_spiders", enemiesWithin("BwKitArachneRange", 30, "BwKitArachneCount", "BwKitArachneNpcs"))
	abilityKit("BwKitYeti", "Yeti", "yeti_glacial_roar", enemiesWithin("BwKitYetiRange", 30, "BwKitYetiCount", "BwAutoYetiNpcs"))
	abilityKit("BwKitCrocowolf", "Crocowolf", "beast_form", enemiesWithin("BwKitCrocowolfRange", 30, "BwKitCrocowolfCount", "BwKitCrocowolfNpcs"))
	abilityKit("BwKitMartin", "Martin", "cactus_fire", enemiesWithin("BwKitMartinRange", 22, nil, "BwKitMartinNpcs"), "BwKitMartinDelay")
	abilityKit("BwKitDragonSword", "DragonSword", "dragon_sword_ult", enemiesWithin("BwKitDragonSwordRange", 25, "BwKitDragonSwordCount", "BwKitDragonSwordNpcs"))
	abilityKit("BwKitFreiya", "Freiya", "ice_queen", function()
		for _, target in ipairs(targets(tonumber(Config.BwKitFreiyaRange) or 40, true)) do
			if (target.model:GetAttribute("IceQueenStacks") or 0) >= (tonumber(Config.BwKitFreiyaStacks) or 3) then
				return true
			end
		end
		return false
	end, "BwKitFreiyaDelay")
	-- Nyx: Midnight the moment one of your sword hits lands with an enemy in reach.
	feature("BwKitNyx", "Nyx", function(undo, entry)
		onDamage(undo, function(entity, damage, damageType, fromPosition, fromEntity)
			if not entry.on or damageType ~= 0 or fromEntity ~= me.Character or not kitAbilityReady("midnight") then
				return
			end
			if #kitTargets("BwKitNyx", 14.4) > 0 then
				kitUse("midnight")
			end
		end)
	end)
	-- Hephaestus: repairs the machine while you ride it and are not fighting; can call it back.
	feature("BwKitHephaestus", "Hephaestus", function(undo, entry)
		local repairAt, summonAt = 0, 0
		kitLoop(entry, function()
			local now = os.clock()
			local controller = Game.controller("TinkerKitController")
			if controller and controller.mounted then
				if now >= repairAt and kitAbilityReady("tinker_self_repair") then
					local sword = Game.controller("SwordController")
					local last = sword and type(sword.lastAttack) == "number" and sword.lastAttack or 0
					if workspace:GetServerTimeNow() - last > 1 then
						repairAt = now + 0.5
						kitUse("tinker_self_repair")
					end
				end
			elseif Config.BwKitHephaestusSummon == true and now >= summonAt and kitAbilityReady("tinker_summon") then
				summonAt = now + 1
				kitUse("tinker_summon")
			end
		end)
	end)
	-- Styx: connects your exit portals when you stand next to them.
	feature("BwKitStyx", "Styx", function(undo, entry)
		local tried = {}
		kitLoop(entry, function(root)
			local controller = Game.controller("StyxKitController")
			if not (controller and controller.exitPortals) then
				return
			end
			pcall(function()
				for _, portal in pairs(controller.exitPortals) do
					local prompt = portal.proximityPrompt
					if prompt and prompt.ActionText == "Connect" and os.clock() - (tried[portal] or 0) >= 1 and (portal.worldPosition - root.Position).Magnitude <= 10 then
						tried[portal] = os.clock()
						controller:tryOpenExitPortal(portal)
						BW.state.styxPortals = (BW.state.styxPortals or 0) + 1
					end
				end
			end)
			setthreadidentity(8)
		end)
	end)
	-- Yuzi: the dash is always fully charged. Vanessa: the triple shot needs no charge time.
	feature("BwKitYuzi", "Yuzi", function(undo, entry)
		local controller = Game.controller("DaoController")
		if not (controller and type(controller.enterChargingState) == "function") then
			error("the dash controller was not found")
		end
		swap(undo, controller, "enterChargingState", function(original)
			return function(self, ...)
				local result = original(self, ...)
				if entry.on and self.chargingMaid then
					self.beginChargeTime = time() - 60
				end
				return result
			end
		end)
	end)
	feature("BwKitVanessa", "Vanessa", function(undo, entry)
		local controller = Game.controller("TripleShotProjectileController")
		if not (controller and type(controller.getChargeTime) == "function") then
			error("the triple shot controller was not found")
		end
		local before = controller.overchargeStartTime
		swap(undo, controller, "getChargeTime", function(original)
			return function(self, ...)
				if not entry.on then
					return original(self, ...)
				end
				return 0
			end
		end)
		controller.overchargeStartTime = os.clock()
		undo(function()
			controller.overchargeStartTime = before
		end)
	end)
	local function kitLow(character, percentKey, fallback)
		local health, most = character:GetAttribute("Health"), character:GetAttribute("MaxHealth")
		if not (health and most and most > 0) then
			local life = character:FindFirstChildOfClass("Humanoid")
			health, most = life and life.Health or 100, life and life.MaxHealth or 100
		end
		return health <= most * (tonumber(Config[percentKey]) or fallback) / 100
	end
	local function kitNoFloor(root, depth)
		local map = workspace:FindFirstChild("Map")
		if not map then
			return false
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { map }
		return workspace:Raycast(root.Position, Vector3.new(0, -depth, 0), params) == nil
	end
	feature("BwKitShielder", "ShielderUlt", function(undo, entry)
		local nextAt = 0
		kitLoop(entry, function()
			local controller = Game.controller("InfernalShieldController")
			if os.clock() < nextAt or not (controller and type(controller.useUlt) == "function") then
				return
			end
			if enemiesWithin("BwKitShielderRange", 25, "BwKitShielderCount", "BwKitShielderNpcs")() then
				nextAt = os.clock() + (tonumber(Config.BwKitShielderDelay) or 2)
				pcall(function()
					controller:useUlt()
				end)
				setthreadidentity(8)
				BW.state.shielderUlts = (BW.state.shielderUlts or 0) + 1
			end
		end)
	end)
	abilityKit("BwKitCard", "Card", "CARD_THROW", enemiesWithin("BwKitCardRange", 60, nil, "BwKitCardNpcs"), "BwKitCardDelay")
	abilityKit("BwKitNahila", "Nahila", "oasis_heal_veil", function(root, character)
		if kitLow(character, "BwKitNahilaHealth", 60) then
			return true
		end
		if Config.BwKitNahilaTeam == false then
			return false
		end
		for _, player in ipairs(players:GetPlayers()) do
			local theirs = player ~= me and team(player) == team(me) and player.Character
			local part = theirs and theirs.PrimaryPart
			if part and (part.Position - root.Position).Magnitude <= (tonumber(Config.BwKitNahilaRange) or 25) and kitLow(theirs, "BwKitNahilaHealth", 60) then
				return true
			end
		end
		return false
	end)
	feature("BwKitSheep", "SheepHerder", function(undo, entry)
		kitLoop(entry, function(root)
			local folder = workspace:FindFirstChild("SheepModel")
			if not folder then
				return
			end
			for _, sheep in ipairs(folder:GetChildren()) do
				local part = sheep:IsA("Model") and sheep.PrimaryPart
				if part and (Config.BwKitSheepInfinite == true or (part.Position - root.Position).Magnitude <= (tonumber(Config.BwKitSheepRange) or 20)) then
					local wait = tonumber(Config.BwKitSheepDelay) or 0.1
					if wait > 0 then
						task.wait(wait)
					end
					local data = sheep.Parent and sheep:FindFirstChild("SheepData")
					if entry.on and body() and data and data.Value then
						pcall(function()
							Game.remotes():GetNamespace("SheepHerder"):Get("TameSheep"):SendToServer(data.Value)
						end)
						setthreadidentity(8)
						BW.state.sheepTamed = (BW.state.sheepTamed or 0) + 1
					end
				end
			end
		end)
	end)
	feature("BwKitElektra", "Elektra", function(undo, entry)
		local nextAt = 0
		kitLoop(entry, function(root)
			if os.clock() < nextAt or not kitAbilityReady("ELECTRIC_DASH") then
				return
			end
			local list = kitTargets("BwKitElektra", tonumber(Config.BwKitElektraRange) or 25)
			table.sort(list, function(a, b)
				return a.distance < b.distance
			end)
			local target = list[1]
			if target then
				if Config.BwKitElektraFace ~= false then
					local flat = (target.part.Position - root.Position) * Vector3.new(1, 0, 1)
					if flat.Magnitude > 0.001 then
						root.CFrame = CFrame.lookAlong(root.Position, flat)
					end
				end
				nextAt = os.clock() + 0.5
				kitUse("ELECTRIC_DASH")
			end
		end)
	end)
	abilityKit("BwKitMarrow", "Marrow", "skeleton_ability", function(root, character)
		local mode = Config.BwKitMarrowMode or "Both"
		if (mode == "Low Health" or mode == "Both") and kitLow(character, "BwKitMarrowHealth", 45) then
			return true
		end
		return (mode == "Enemy Near" or mode == "Both") and enemiesWithin("BwKitMarrowRange", 12, nil, "BwKitMarrowNpcs")()
	end)
	feature("BwKitFalconer", "Falconer", function(undo, entry)
		local nextAt = 0
		kitLoop(entry, function()
			if os.clock() < nextAt then
				return
			end
			local canSend = kitAbilityReady("SEND_FALCON")
			local canRecall = Config.BwKitFalconerRecall ~= false and kitAbilityReady("RECALL_FALCON")
			if not (canSend or canRecall) then
				return
			end
			local anyone = enemiesWithin("BwKitFalconerRange", 80, nil, "BwKitFalconerNpcs")()
			if anyone and canSend then
				nextAt = os.clock() + (tonumber(Config.BwKitFalconerDelay) or 1)
				kitUse("SEND_FALCON")
			elseif not anyone and canRecall then
				kitUse("RECALL_FALCON")
			end
		end)
	end)
	-- Vulcan: aims the turret you are controlling at the nearest enemy.
	feature("BwKitVulcan", "Vulcan", function(undo, entry)
		kitLoop(entry, function()
			local turret
			pcall(function()
				turret = Game.store():getState().Game.selectedTurret
			end)
			setthreadidentity(8)
			local pivot = turret and turret:FindFirstChild("Rotate")
			if not pivot then
				return
			end
			local best, nearest
			local range = tonumber(Config.BwKitVulcanRange) or 500
			for _, target in ipairs(kitTargets("BwKitVulcan", 1000)) do
				local score = Config.BwKitVulcanSort == "Health" and target.life.Health or (target.part.Position - pivot.Position).Magnitude
				if (target.part.Position - pivot.Position).Magnitude <= range and (not nearest or score < nearest) then
					best, nearest = target, score
				end
			end
			local camera = Game.controller("TurretCameraController")
			local direction = best and camera and ballistic(pivot.Position, best.part.Position, best.part.AssemblyLinearVelocity, 320, 10)
			if direction then
				camera.angleX = math.atan2(-direction.X, -direction.Z)
				camera.angleY = math.clamp(math.atan2(direction.Y, math.sqrt(direction.X * direction.X + direction.Z * direction.Z)), -0.8, 0.8)
				BW.state.vulcanAims = (BW.state.vulcanAims or 0) + 1
			end
		end)
	end)
	abilityKit("BwKitFlora", "Flora", "QUEEN_BEE_GLIDE", function(root)
		if root.AssemblyLinearVelocity.Y > -(tonumber(Config.BwKitFloraFall) or 20) then
			return false
		end
		return kitNoFloor(root, Config.BwKitFloraMode == "Any Drop" and (tonumber(Config.BwKitFloraGround) or 40) or 2000)
	end, "BwKitFloraDelay")
	feature("BwKitVoidKnight", "VoidKnight", function(undo, entry)
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.2)
				if body() then
					local function feed(itemType, ability)
						local _, amount = carried(itemType)
						if (amount or 0) > (tonumber(Config.BwKitVoidKnightKeep) or 0) and kitAbilityReady(ability) then
							kitUse(ability)
						end
					end
					if Config.BwKitVoidKnightIron ~= false then
						feed("iron", "void_knight_consume_iron")
					end
					if Config.BwKitVoidKnightEmerald ~= false then
						feed("emerald", "void_knight_consume_emerald")
					end
					if Config.BwKitVoidKnightAscend ~= false and kitAbilityReady("void_knight_ascend") and enemiesWithin("BwKitVoidKnightRange", 30, nil, "BwKitVoidKnightNpcs")() then
						kitUse("void_knight_ascend")
					end
				end
			end
		end)
	end)
	-- Xurot: breathes at the nearest enemy while you are the dragon.
	feature("BwKitXurot", "Xurot", function(undo, entry)
		local dragon, nextAt = false, 0
		pcall(function()
			undo(Game.remotes():Get("VoidDragonAction"):Connect(function(event)
				if type(event) == "table" and (event.player == nil or event.player == me) then
					if event.action == "transform" then
						dragon = true
					elseif event.action == "dragon_deactive" then
						dragon = false
					end
				end
			end))
			undo(Game.remotes():Get("VoidDragonDeactive"):Connect(function(event)
				if type(event) ~= "table" or event.player == nil or event.player == me then
					dragon = false
				end
			end))
		end)
		setthreadidentity(8)
		undo(me.CharacterAdded:Connect(function()
			dragon = false
		end))
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.05)
				local _, root = body()
				if dragon and root and os.clock() >= nextAt then
					local list = kitList(tonumber(Config.BwKitXurotRange) or 120, "BwAutoXurot")
					table.sort(list, function(a, b)
						return a.distance < b.distance
					end)
					if list[1] then
						nextAt = os.clock() + (tonumber(Config.BwKitXurotDelay) or 0.5)
						pcall(function()
							Game.remotes():Get("DragonBreath"):SendToServer({ player = me, targetPoint = list[1].part.Position })
						end)
						setthreadidentity(8)
						BW.state.xurotBreaths = (BW.state.xurotBreaths or 0) + 1
					end
				end
			end
		end)
	end)
	-- Adetunde: spends frost crystals on the hammer upgrades you ticked.
	feature("BwKitAdetunde", "Adetunde", function(undo, entry)
		local ORDER = { "shield", "speed", "strength" }
		local KEYS = { shield = "BwKitAdetundeShield", speed = "BwKitAdetundeSpeed", strength = "BwKitAdetundeStrength" }
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.5)
				local open = true
				if Config.BwKitAdetundeGui == true then
					open = false
					pcall(function()
						open = Game.apps():isAppOpen("FrostyHammerApp") == true
					end)
					setthreadidentity(8)
				end
				if open and carried("frost_crystal") then
					local meta, owned
					pcall(function()
						local folder = replicatedStorage.TS.games.bedwars.items["frosty-hammer"]
						meta = gameRequire(folder["frosty-hammer-upgrades"]).FrostyHammerUpgradeMeta
						owned = gameRequire(folder["frosty-hammer-util"]).FrostyHammerUtil.getUpgradesFromHammer(me) or {}
					end)
					setthreadidentity(8)
					if meta and owned then
						local last = Config.BwKitAdetundeLast ~= "None" and tostring(Config.BwKitAdetundeLast):lower() or nil
						local order, othersLeft = {}, false
						for _, name in ipairs(ORDER) do
							if owned[name] ~= nil and name ~= last then
								order[#order + 1] = name
								if Config[KEYS[name]] ~= false and meta[name] and meta[name].tiers[owned[name] + 1] then
									othersLeft = true
								end
							end
						end
						if last and owned[last] ~= nil and not othersLeft then
							order[#order + 1] = last
						end
						for _, name in ipairs(order) do
							local _, crystals = carried("frost_crystal")
							local tier = Config[KEYS[name]] ~= false and meta[name] and meta[name].tiers[owned[name] + 1]
							if tier and (crystals or 0) >= tier.price then
								pcall(function()
									Game.remotes():Get("UpgradeFrostyHammer"):CallServer(name)
								end)
								setthreadidentity(8)
								BW.state.adetundeUpgrades = (BW.state.adetundeUpgrades or 0) + 1
								task.wait(0.1)
							end
						end
					end
				end
			end
		end)
	end)
	feature("BwKitRamil", "Ramil", function(undo, entry)
		kitLoop(entry, function(root)
			local still = kitAbilityReady("airbender_tornado")
			local moving = Config.BwKitRamilMoving == true and kitAbilityReady("airbender_moving_tornado")
			if not (still or moving) then
				return
			end
			local near, far = tonumber(Config.BwKitRamilRange) or 25, tonumber(Config.BwKitRamilTornado) or 25
			local list = kitTargets("BwKitRamil", math.max(still and near or 0, moving and far or 0))
			table.sort(list, function(a, b)
				if Config.BwKitRamilSort == "Health" then
					return a.life.Health < b.life.Health
				end
				return a.distance < b.distance
			end)
			local target = list[1]
			if target then
				if still and target.distance <= near then
					kitUse("airbender_tornado")
				end
				if moving and target.distance <= far then
					kitUse("airbender_moving_tornado")
				end
			end
		end)
	end)
	abilityKit("BwKitAgni", "Agni", "rocket_detonate", function(root, character)
		if Config.BwKitAgniVoid ~= false and root.AssemblyLinearVelocity.Y <= -20 and kitNoFloor(root, 2000) then
			return true
		end
		return Config.BwKitAgniEscape ~= false and kitLow(character, "BwKitAgniHealth", 35) and enemiesWithin("BwKitAgniRange", 20, nil, "BwAutoAgniNpcs")()
	end, "BwKitAgniDelay")
	local function kitNearest(range, npcs)
		local list = kitList(range, npcs)
		table.sort(list, function(a, b)
			return a.distance < b.distance
		end)
		return list[1], list
	end
	local function kitPress(ability)
		if kitAbilityReady(ability) then
			kitUse(ability)
			return true
		end
		return false
	end
	-- Silas: shield when an enemy is close; damage aura near enemies, healing aura near hurt allies.
	feature("BwKitSilas", "Silas", function(undo, entry)
		local aura = ""
		task.spawn(function()
			pcall(function()
				local remote = Game.remotes():WaitFor("UpdateRebellionAura"):expect()
				if entry.on then
					undo(remote:Connect(function(event)
						if event.player == me then
							aura = event.newAura
						end
					end))
				end
			end)
			setthreadidentity(8)
		end)
		kitLoop(entry, function(root)
			if Config.BwKitSilasShield == false and Config.BwKitSilasSwap == false then
				return
			end
			local range = tonumber(Config.BwKitSilasRange) or 30
			local enemy = kitNearest(range, Config.BwKitSilasNpcs)
			if Config.BwKitSilasShield ~= false and enemy then
				kitPress("rebellion_shield")
			end
			if Config.BwKitSilasSwap ~= false then
				local wanted = enemy and "damage" or nil
				if not wanted then
					for _, player in ipairs(players:GetPlayers()) do
						local theirs = player ~= me and team(player) == team(me) and player.Character
						local part = theirs and theirs.PrimaryPart
						if part and (theirs:GetAttribute("Health") or 100) < (theirs:GetAttribute("MaxHealth") or 100) and (part.Position - root.Position).Magnitude <= range then
							wanted = "healing"
							break
						end
					end
				end
				if wanted and aura ~= wanted then
					kitPress("rebellion_aura_swap")
				end
			end
		end)
	end)
	-- Taliyah: sells the chicken at a shop when the price suits you.
	feature("BwKitTaliyah", "Taliyah", function(undo, entry)
		local nextAt = 0
		kitLoop(entry, function(root)
			if os.clock() < nextAt then
				return
			end
			local item, price
			pcall(function()
				item = Game.shop().getShopItem("chicken_shop_item", me)
				price = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits.taliyah["taliyah-util"]).TaliyahUtil:getPrice()
			end)
			setthreadidentity(8)
			local currency = price and price.currency
			local allowed = (currency == "emerald" and Config.BwKitTaliyahEmerald ~= false) or (currency == "iron" and Config.BwKitTaliyahIron ~= false) or (currency == "diamond" and Config.BwKitTaliyahDiamond ~= false)
			if not (item and price and allowed and price.price >= (tonumber(Config.BwKitTaliyahAmount) or 2)) then
				return
			end
			for _, shop in ipairs(kitTags:GetTagged("BedwarsItemShop")) do
				if (shop.Position - root.Position).Magnitude <= 20 then
					nextAt = os.clock() + 0.5
					local ok, bought = pcall(function()
						return Game.remotes():Get("BedwarsPurchaseItem"):CallServerAsync({ itemType = item.itemType, shopId = shop.Name }):expect()
					end)
					setthreadidentity(8)
					BW.state.taliyahSales = (BW.state.taliyahSales or 0) + 1
					if ok and bought then
						pcall(function()
							Game.store():dispatch({ type = "BedwarsAddItemPurchased", itemType = item.itemType })
						end)
						setthreadidentity(8)
					end
					break
				end
			end
		end)
	end)
	-- Sigrid: summons the elk and charges whoever is in range while riding it.
	feature("BwKitSigrid", "Sigrid", function(undo, entry)
		local summonAt, chargeAt = 0, 0
		kitLoop(entry, function(root, character)
			local now = os.clock()
			if now >= summonAt and kitAbilityReady("elk_summon") and (Config.BwKitSigridCombat ~= true or kitNearest(tonumber(Config.BwKitSigridRange) or 40, "BwKitSigrid")) then
				summonAt = now + 1
				kitUse("elk_summon")
			end
			if Config.BwKitSigridCharge == true and now >= chargeAt and character:FindFirstChild("elk") and kitAbilityReady("elk_antler_uppercut") then
				local target = kitNearest(tonumber(Config.BwKitSigridChargeRange) or 20, "BwKitSigrid")
				if target then
					local flat = (target.part.Position - root.Position) * Vector3.new(1, 0, 1)
					if flat.Magnitude > 0.001 then
						root.CFrame = CFrame.lookAlong(root.Position, flat)
					end
					chargeAt = now + 1
					kitUse("elk_antler_uppercut")
				end
			end
		end)
	end)
	-- Bounty Hunter: keeps the tracker running and rerolls a bounty that is gone or too far away.
	feature("BwKitBounty", "BountyHunter", function(undo, entry)
		local trackAt, rerollAt = 0, 0
		local function trackAbility()
			local enabled = Game.abilities().enabledAbilities
			if type(enabled) == "table" then
				for _, name in ipairs({ "bounty_hunter_4", "bounty_hunter_3", "bounty_hunter_2", "bounty_hunter_1" }) do
					if enabled[name] then
						return name
					end
				end
			end
			local level = 0
			pcall(function()
				level = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits.bountyhunter["bounty-hunter-util"]).BountyHunterUtil.getBountyHunterLevel(me) or 0
			end)
			setthreadidentity(8)
			return "bounty_hunter_" .. math.clamp(level + 1, 1, 4)
		end
		kitLoop(entry, function(root)
			local now = os.clock()
			local bounty
			pcall(function()
				local kit = Game.store():getState().Kit
				bounty = kit and kit.bountyHunterTarget
			end)
			setthreadidentity(8)
			if Config.BwKitBountyTrack ~= false and bounty and now >= trackAt and kitPress(trackAbility()) then
				trackAt = now + (tonumber(Config.BwKitBountyDelay) or 0.5)
			end
			if Config.BwKitBountyReroll == true and now >= rerollAt then
				local part = typeof(bounty) == "Instance" and bounty:IsA("Model") and bounty.PrimaryPart
				local gap = part and (part.Position - root.Position).Magnitude or math.huge
				if gap > (tonumber(Config.BwKitBountyRange) or 250) and kitPress("bounty_hunter_reroll") then
					rerollAt = now + 1
				end
			end
		end)
	end)
	-- Nazar: turns stored life force into health when hurt; empowered attacks on while an enemy is close.
	feature("BwKitNazar", "Nazar", function(undo, entry)
		local empowered, nextAt, lastAbility, retryAt = false, 0, nil, 0
		kitLoop(entry, function(root, character)
			local force = me:GetAttribute("LifeForce") or 0
			if force <= 0 then
				empowered = false
			end
			if Config.BwKitNazarConsume ~= false and force >= (tonumber(Config.BwKitNazarForce) or 35) and kitLow(character, "BwKitNazarHealth", 70) then
				kitPress("consume_life_foce")
			end
			local now = os.clock()
			if now < nextAt then
				return
			end
			local wanted = Config.BwKitNazarEmpower ~= false and force > 0 and kitNearest(tonumber(Config.BwKitNazarRange) or 25, Config.BwKitNazarNpcs) ~= nil
			local enabled = Game.abilities().enabledAbilities
			local canOn = type(enabled) == "table" and enabled.enable_life_force_attack ~= nil
			local canOff = type(enabled) == "table" and enabled.disable_life_force_attack ~= nil
			local isOn = empowered
			if canOff then
				isOn = true
			elseif canOn then
				isOn = false
			end
			if isOn == wanted then
				empowered, lastAbility, retryAt = wanted, nil, 0
				return
			end
			local ability = wanted and "enable_life_force_attack" or "disable_life_force_attack"
			local known = not (canOn or canOff) or enabled[ability] ~= nil
			if known and (ability ~= lastAbility or now >= retryAt) and kitPress(ability) then
				empowered, nextAt, lastAbility, retryAt = wanted, now + 0.35, ability, now + 2.5
			end
		end)
	end)
	-- Cogsworth: empties gather bots from far away and overclocks when an enemy is close.
	feature("BwKitCogsworth", "Cogsworth", function(undo, entry)
		local collectAt, clockAt = 0, 0
		kitLoop(entry, function(root)
			local now = os.clock()
			if Config.BwKitCogsworthCollect ~= false and now >= collectAt then
				local controller = Game.controller("GatherBotBasicController")
				local bots = controller and controller.gatherBotMap
				if type(bots) == "table" then
					for bot in pairs(bots) do
						if typeof(bot) == "Instance" and bot.Parent and (Config.BwKitCogsworthSteal == true or bot:GetAttribute("PlacedByUserId") == me.UserId) and (bot:GetAttribute("HeldItemAmount") or 0) > 0 and (bot:GetPivot().Position - root.Position).Magnitude <= (tonumber(Config.BwKitCogsworthRange) or 250) then
							pcall(function()
								Game.remotes():Get("GatherBotCollectItems"):SendToServer({ gatherBot = bot })
							end)
							setthreadidentity(8)
							BW.state.cogsworthCollects = (BW.state.cogsworthCollects or 0) + 1
							collectAt = now + (tonumber(Config.BwKitCogsworthDelay) or 0.3)
							break
						end
					end
				end
			end
			if Config.BwKitCogsworthClock ~= false and now >= clockAt and kitAbilityReady("STEAM_ENGINEER_OVERCLOCK") and kitNearest(tonumber(Config.BwKitCogsworthClockRange) or 25, "BwKitCogsworth") then
				clockAt = now + 1
				kitUse("STEAM_ENGINEER_OVERCLOCK")
			end
		end)
	end)
	-- Terra: the kicked block flies at the enemy nearest your crosshair instead of straight ahead.
	feature("BwKitTerra", "Terra", function(undo, entry)
		if type(debug.getstack) ~= "function" or type(debug.setstack) ~= "function" then
			error("this executor cannot rewrite the kick direction")
		end
		local controller = Game.controller("BlockKickerKitController")
		if not (controller and type(controller.getKickBlockProjectileOriginPosition) == "function") then
			error("the block kicker controller was not found")
		end
		swap(undo, controller, "getKickBlockProjectileOriginPosition", function(original)
			local hook
			hook = function(self, origin, direction, ...)
				if entry.on and typeof(origin) == "Vector3" and typeof(direction) == "Vector3" then
					local camera = workspace.CurrentCamera
					local centre = camera.ViewportSize / 2
					local best, nearest
					for _, target in ipairs(kitTargets("BwKitTerra", 300)) do
						local point, visible = camera:WorldToViewportPoint(target.part.Position)
						local gap = (Vector2.new(point.X, point.Y) - centre).Magnitude
						if visible and gap <= (tonumber(Config.BwKitTerraDistance) or 1000) and (not nearest or gap < nearest) then
							best, nearest = target, gap
						end
					end
					local aimed = best and ballistic(origin, best.part.Position, best.part.AssemblyLinearVelocity, 100, 20)
					if aimed then
						-- the caller keeps the direction in a local: that local is what gets rewritten
						pcall(function()
							for level = 2, 4 do
								if debug.info(level, "s") ~= "[C]" then
									for index, value in pairs(debug.getstack(level)) do
										if typeof(value) == "Vector3" and value == direction then
											debug.setstack(level, index, aimed)
										end
									end
									break
								end
							end
						end)
						BW.state.terraAims = (BW.state.terraAims or 0) + 1
					end
				end
				return original(self, origin, direction, ...)
			end
			return hook
		end)
	end)
	-- Zola: soul-links enemies when you see them or when you hit them.
	feature("BwKitZola", "Zola", function(undo, entry)
		local linked, nextAt = {}, 0
		local function constants()
			local ok, value = pcall(function()
				return gameRequire(replicatedStorage.TS.games.bedwars.kit.kits["soul-broker"]["soul-broker-constants"]).SoulBrokerConstants
			end)
			setthreadidentity(8)
			return ok and value or {}
		end
		local function link(model)
			local now = os.clock()
			if not model or now < nextAt or (linked[model] or 0) > now then
				return
			end
			local live = 0
			for other, expires in pairs(linked) do
				if expires > now then
					live += 1
				else
					linked[other] = nil
				end
			end
			if live < (constants().MAX_SOUL_LINKS or 1) then
				linked[model], nextAt = now + 1, now + 1
				task.spawn(function()
					pcall(function()
						Game.remotes():Get("AttemptSoulLink"):CallServer(model)
					end)
					setthreadidentity(8)
				end)
				BW.state.zolaLinks = (BW.state.zolaLinks or 0) + 1
			end
		end
		pcall(function()
			undo(Game.remotes():Get("SoulLinkFormed"):Connect(function(event)
				if event.broker == me and not event.guard then
					linked[event.target] = os.clock() + (constants().SOUL_LINK_DURATION or 10)
				end
			end))
			undo(Game.remotes():Get("SoulLinkRemoved"):Connect(function(event)
				if event.broker == me and not event.guard then
					linked[event.target] = nil
				end
			end))
		end)
		setthreadidentity(8)
		onDamage(undo, function(entity, damage, damageType, fromPosition, fromEntity)
			local _, root = body()
			if not entry.on or Config.BwKitZolaMode ~= "On Hit" or fromEntity ~= me.Character or not root then
				return
			end
			for _, target in ipairs(targets(tonumber(Config.BwKitZolaRange) or 30, Config.BwKitZolaNpcs == true)) do
				if target.model == entity then
					link(entity)
					break
				end
			end
		end)
		kitLoop(entry, function(root)
			if Config.BwKitZolaMode == "On Hit" or os.clock() < nextAt then
				return
			end
			local sight = RaycastParams.new()
			sight.FilterType = Enum.RaycastFilterType.Exclude
			local _, list = kitNearest(tonumber(Config.BwKitZolaRange) or 30, Config.BwKitZolaNpcs)
			for _, target in ipairs(list) do
				sight.FilterDescendantsInstances = { me.Character, target.model, workspace.CurrentCamera }
				if (linked[target.model] or 0) <= os.clock() and not workspace:Raycast(root.Position, target.part.Position - root.Position, sight) then
					link(target.model)
					break
				end
			end
		end)
	end)
	-- Mimic: picks pockets when the game says it is ready; can hide again once nobody is near.
	feature("BwKitMimic", "Mimic", function(undo, entry)
		local ready, tried = false, {}
		pcall(function()
			undo(Game.remotes():Get("MimicBlockPickPocketReady"):Connect(function(event)
				if event.player == me then
					ready = event.ready and true or false
				end
			end))
		end)
		setthreadidentity(8)
		kitLoop(entry, function()
			if not (ready or Config.BwKitMimicHide == true) then
				return
			end
			local _, list = kitNearest(tonumber(Config.BwKitMimicRange) or 25, "BwKitMimic")
			if ready then
				for _, target in ipairs(list) do
					if target.player and target.model:HasTag("MimicBLockPickPocketPlayer") and os.clock() - (tried[target.model] or 0) >= 0.5 then
						tried[target.model] = os.clock()
						ready = false
						pcall(function()
							Game.remotes():Get("MimicBlockPickPocketPlayer"):CallServer(target.player)
						end)
						setthreadidentity(8)
						BW.state.mimicPicks = (BW.state.mimicPicks or 0) + 1
						break
					end
				end
			end
			if #list == 0 and Config.BwKitMimicHide == true then
				kitPress("MIMIC_BLOCK_HIDDEN")
			end
		end)
	end)
	-- Builder: fortifies placed blocks with the hammer.
	feature("BwKitBuilder", "Builder", function(undo, entry)
		kitLoop(entry, function(root)
			local held = hand()
			local hasHammer
			if Config.BwKitBuilderHeld ~= false then
				hasHammer = held ~= nil and held.Name == "hammer"
			else
				hasHammer = carried("hammer") ~= nil
			end
			if not hasHammer then
				return
			end
			local bed
			if Config.BwKitBuilderBed == true then
				local noBreak = "Team" .. tostring(me:GetAttribute("Team") or -1) .. "NoBreak"
				local nearest
				for _, candidate in ipairs(kitTags:GetTagged("bed")) do
					local gap = (candidate.Position - root.Position).Magnitude
					if candidate:GetAttribute(noBreak) and (not nearest or gap < nearest) then
						bed, nearest = candidate.Position, gap
					end
				end
				if not bed then
					return
				end
			end
			local engine = Game.blockEngine()
			local shown = false
			for _, block in ipairs(kitTags:GetTagged("block")) do
				local name = block.Name:find("wool_", 1, true) and "wool" or block.Name
				if block:GetAttribute("PlacedByUserId") and not block:GetAttribute("NoBreak") and not listed(Config.BwKitBuilderBlacklist, name) and (not bed or (bed - block.Position).Magnitude <= 30) and not block:FindFirstChild("BuilderFortify") then
					pcall(function()
						Game.remotes():Get("FortifyBlock"):SendToServer(engine:getBlockPosition(block.Position))
					end)
					BW.state.builderFortified = (BW.state.builderFortified or 0) + 1
					if Config.BwKitBuilderAnimation ~= false and not shown then
						shown = true
						kitCollectShow("BUILDER_HAMMER_HIT", "FORTIFY_BLOCK")
					end
				end
			end
			setthreadidentity(8)
		end)
	end)
	-- Lani: uses the paladin ability on the chosen player a moment after it becomes available.
	feature("BwKitLani", "Lani", function(undo, entry)
		local seen = me:GetAttribute("PaladinStartTime")
		local pending
		undo(function()
			if pending then
				pcall(task.cancel, pending)
			end
		end)
		undo(me:GetAttributeChangedSignal("PaladinStartTime"):Connect(function()
			local started = me:GetAttribute("PaladinStartTime")
			if started and started ~= seen then
				local wanted = tostring(Config.BwKitLaniEnemyUse == true and Config.BwKitLaniEnemy or Config.BwKitLaniPlayer or ""):lower():gsub("%s", "")
				local chosen
				for _, player in ipairs(players:GetPlayers()) do
					if wanted ~= "" and player ~= me and (player.Name:lower() == wanted or player.DisplayName:lower():gsub("%s", "") == wanted) then
						chosen = player
					end
				end
				if chosen then
					if pending then
						pcall(task.cancel, pending)
					end
					pending = task.delay(tonumber(Config.BwKitLaniDelay) or 5, function()
						pending = nil
						if entry.on and chosen.Parent then
							pcall(function()
								Game.remotes():Get("PaladinAbilityRequest"):SendToServer({ target = chosen })
							end)
							setthreadidentity(8)
							BW.state.laniUses = (BW.state.laniUses or 0) + 1
						end
					end)
				end
			end
			seen = started
		end))
	end)
	-- Farmer: reaps ripe crops and picks up what they drop.
	feature("BwKitFarmer", "Farmer", function(undo, entry)
		local CROPS = { carrot = true, carrot_seeds = true, melon = true, melon_seeds = true, watermelon = true, pumpkin = true, pumpkin_block = true, pumpkin_seeds = true }
		local nextAt = 0
		kitLoop(entry, function(root)
			if os.clock() < nextAt then
				return
			end
			local range = tonumber(Config.BwKitFarmerRange) or 25
			local done = false
			if Config.BwKitFarmerHarvest ~= false then
				for _, crop in ipairs(kitTags:GetTagged("HarvestableCrop")) do
					if crop:IsA("BasePart") and (crop.Position - root.Position).Magnitude <= range then
						local owner = crop:GetAttribute("PlacedByUserId") or 0
						local planter = owner ~= 0 and players:GetPlayerByUserId(owner) or nil
						if not planter or team(planter) == team(me) then
							pcall(function()
								Game.remotes():Get("CropHarvest"):CallServer({ position = Game.blockEngine():getBlockPosition(crop.Position) })
							end)
							setthreadidentity(8)
							BW.state.farmerHarvests = (BW.state.farmerHarvests or 0) + 1
							done = true
							break
						end
					end
				end
			end
			if not done and Config.BwKitFarmerCollect ~= false then
				local now = workspace:GetServerTimeNow()
				for _, drop in ipairs(kitTags:GetTagged("ItemDrop")) do
					if CROPS[drop.Name] and (drop.Position - root.Position).Magnitude <= range and (drop:GetAttribute("PickupReadyTime") or math.huge) < now then
						task.spawn(function()
							pcall(function()
								Game.remotes():Get("PickupItemDrop"):CallServer({ itemDrop = drop })
							end)
							setthreadidentity(8)
						end)
						BW.state.farmerPickups = (BW.state.farmerPickups or 0) + 1
						done = true
						break
					end
				end
			end
			if done then
				nextAt = os.clock() + (tonumber(Config.BwKitFarmerDelay) or 0.15)
			end
		end)
	end)
	-- Kaliyah: punches an emblem-marked enemy in range; "No slow" keeps you moving through the punch.
	feature("BwKitKaliyah", "Kaliyah", function(undo, entry)
		local freeUntil = 0
		local hooked = false
		local function punch()
			if Config.BwKitKaliyahNoSlow ~= false then
				if not hooked then
					pcall(function()
						local modifier = Game.controller("SprintController"):getMovementStatusModifier()
						if modifier and type(modifier.addModifier) == "function" then
							hooked = true
							swap(undo, modifier, "addModifier", function(original)
								return function(self, change, ...)
									if entry.on and Config.BwKitKaliyahNoSlow ~= false and os.clock() < freeUntil and type(change) == "table" and change.moveSpeedMultiplier == 0 then
										change.moveSpeedMultiplier = 1
									end
									return original(self, change, ...)
								end
							end)
						end
					end)
					setthreadidentity(8)
				end
				freeUntil = math.max(freeUntil, os.clock() + (tonumber(Config.BwKitKaliyahDelay) or 0.1) + 0.1)
			end
			task.wait(tonumber(Config.BwKitKaliyahDelay) or 0.1)
			if entry.on then
				kitUse("dragon_slayer_punch")
			end
		end
		kitLoop(entry, function(root)
			local controller = Game.controller("DragonSlayerController")
			if not (controller and type(controller.dragonEmblems) == "table" and kitAbilityReady("dragon_slayer_punch")) then
				return
			end
			for model, emblem in pairs(controller.dragonEmblems) do
				local part = typeof(model) == "Instance" and model:IsA("Model") and model.PrimaryPart
				if part and type(emblem) == "table" and (emblem.stackCount or 0) >= (tonumber(Config.BwKitKaliyahStacks) or 1) and (part.Position - root.Position).Magnitude <= (tonumber(Config.BwKitKaliyahRange) or 18) then
					punch()
					break
				end
			end
		end)
	end)
	-- Trixie: warps onto the nearest enemy, rewinds when low; "Infinite warp" drops the warp's client cooldown.
	feature("BwKitTrixie", "Trixie", function(undo, entry)
		local abilities = Game.abilities()
		local cooldowns = abilities and abilities.cooldownController
		if not cooldowns then
			error("the ability cooldown controller was not found")
		end
		swap(undo, cooldowns, "setOnCooldown", function(original)
			return function(self, ability, ...)
				if entry.on and Config.BwKitTrixieInfinite == true and ability == "void_walker_warp" then
					return
				end
				return original(self, ability, ...)
			end
		end)
		swap(undo, abilities, "useAbility", function(original)
			return function(self, ability, ...)
				if entry.on and Config.BwKitTrixieInfinite == true and ability == "void_walker_warp" then
					local character = me.Character
					if character and self:canUseAbility(ability) then
						gameRequire(me.PlayerScripts.TS["client-sync-events"]).ClientSyncEvents.AbilityUsed:fire(character, ability, ...)
					end
					return
				end
				return original(self, ability, ...)
			end
		end)
		if Config.BwKitTrixieInfinite == true then
			pcall(function()
				cooldowns:removeCooldown("void_walker_warp")
			end)
		end
		local nextAt = 0
		kitLoop(entry, function(root, character)
			if os.clock() < nextAt then
				return
			end
			if Config.BwKitTrixieRewind ~= false and kitLow(character, "BwKitTrixieHealth", 40) and kitAbilityReady("void_walker_rewind") then
				nextAt = os.clock() + 1
				kitUse("void_walker_rewind")
			elseif Config.BwKitTrixieWarp ~= false and kitAbilityReady("void_walker_warp") then
				local target = kitNearest(tonumber(Config.BwKitTrixieRange) or 40, "BwKitTrixie")
				if target then
					local flat = (target.part.Position - root.Position) * Vector3.new(1, 0, 1)
					if flat.Magnitude > 0.001 then
						root.CFrame = CFrame.lookAlong(root.Position, flat)
					end
					nextAt = os.clock() + 1
					kitUse("void_walker_warp")
				end
			end
		end)
	end)
	-- Drill: empties your drills and makes them shoot at enemies near them.
	feature("BwKitDrill", "Drill", function(undo, entry)
		local attackAt, collectAt = {}, {}
		local driving
		local function myDrills()
			local found = {}
			local function add(drill)
				if typeof(drill) == "Instance" and not found[drill] and drill:GetAttribute("PlacedByUserId") == me.UserId then
					local part = (drill:IsA("Model") and drill.PrimaryPart) or drill:FindFirstChild("RootPart") or drill:FindFirstChildWhichIsA("BasePart")
					if part then
						found[drill] = part
					end
				end
			end
			for _, drill in ipairs(kitTags:GetTagged("Drill")) do
				add(drill)
			end
			local tablet = Game.controller("DrillTabletController")
			if tablet and type(tablet.drillList) == "table" then
				for _, drill in pairs(tablet.drillList) do
					add(drill)
				end
			end
			return found
		end
		kitLoop(entry, function()
			if Config.BwKitDrillCollect == false and Config.BwKitDrillAttack == false then
				return
			end
			local now = os.clock()
			local reach = Config.BwKitDrillLegit ~= false and 10 or (tonumber(Config.BwKitDrillRange) or 10)
			for drill, part in pairs(myDrills()) do
				if Config.BwKitDrillCollect ~= false and now > (collectAt[drill] or 0) and ((drill:GetAttribute("diamond") or 0) + (drill:GetAttribute("emerald") or 0)) > 0 then
					pcall(function()
						Game.remotes():Get("ExtractFromDrill"):SendToServer({ drill = drill })
					end)
					setthreadidentity(8)
					collectAt[drill] = now + (tonumber(Config.BwKitDrillCollectDelay) or 0.5)
					BW.state.drillCollects = (BW.state.drillCollects or 0) + 1
					if Config.BwKitDrillNotify == true then
						toast("Auto Drill", "Collected drill resources", 4)
					end
				end
				if Config.BwKitDrillAttack ~= false and now > (attackAt[drill] or 0) then
					local best, score
					for _, target in ipairs(kitTargets("BwKitDrill", 1000)) do
						local gap = (target.part.Position - part.Position).Magnitude
						local value = Config.BwKitDrillSort == "Health" and target.life.Health or gap
						if gap <= reach and (not score or value < score) then
							best, score = target, value
						end
					end
					if best then
						if driving ~= drill then
							local ok, answer = pcall(function()
								return Game.remotes():Get("PlayerUseDrillController"):CallServer({ drill = drill })
							end)
							setthreadidentity(8)
							if ok and answer ~= false then
								driving = drill
							end
						end
						if driving == drill and entry.on and best.part.Parent then
							pcall(function()
								Game.remotes():Get("DrillAttack"):SendToServer({ targetPosition = best.part.Position })
							end)
							setthreadidentity(8)
							attackAt[drill] = now + (tonumber(Config.BwKitDrillAttackDelay) or 0.3)
							BW.state.drillAttacks = (BW.state.drillAttacks or 0) + 1
						end
					end
				end
			end
		end)
	end)
	-- Zeno: casts the staff's spells at the nearest enemy.
	feature("BwKitZeno", "Zeno", function(undo, entry)
		local castAt = {}
		local lastInput = os.clock()
		local function touched(input)
			if input.UserInputType ~= Enum.UserInputType.MouseMovement or input.Delta.Magnitude > 0 then
				lastInput = os.clock()
			end
		end
		undo(inputService.InputBegan:Connect(touched))
		undo(inputService.InputChanged:Connect(touched))
		local function wizard()
			local ok, util = pcall(function()
				return gameRequire(replicatedStorage.TS.games.bedwars.kit.kits.wizard["wizard-util"]).WizardUtil
			end)
			setthreadidentity(8)
			return ok and util or nil
		end
		local function staff(util)
			local held = hand()
			if held and util:isWizardStaff(held.Name) then
				return held, held.Name
			end
			if Config.BwKitZenoHeld ~= false then
				return nil
			end
			for _, item in ipairs(inventoryItems()) do
				if item.tool and util:isWizardStaff(item.itemType) then
					return item.tool, item.itemType
				end
			end
			return nil
		end
		kitLoop(entry, function(root)
			local util = wizard()
			if not util or (Config.BwKitZenoAfk == true and os.clock() - lastInput >= 30) then
				return
			end
			local tool, itemType = staff(util)
			local controller = Game.controller("WizardStaffController")
			if not (tool and controller) then
				return
			end
			local function call(work, fallback)
				local ok, value = pcall(work)
				setthreadidentity(8)
				if ok then
					return value
				end
				return fallback
			end
			local range = math.min(tonumber(Config.BwKitZenoRange) or 35, call(function()
				return util:getCastRange(itemType)
			end, 35))
			local waveRange = tonumber(Config.BwKitZenoWaveRange) or 12
			local wave = Config.BwKitZenoWave == true and call(function()
				return util:hasAbility(itemType, "SHOCKWAVE")
			end, false)
			local list = kitTargets("BwKitZeno", math.max(range, wave and waveRange or 0))
			table.sort(list, function(a, b)
				if Config.BwKitZenoSort == "Health" then
					return a.life.Health < b.life.Health
				end
				return a.distance < b.distance
			end)
			local target = list[1]
			if not target then
				return
			end
			local aim = target.part.Position + target.life.MoveDirection * (1 + me:GetNetworkPing())
			local now = os.clock()
			local delay = tonumber(Config.BwKitZenoDelay) or 0.5
			local function cast(ability)
				if (castAt[ability] or 0) > now or not call(function()
					return util:hasAbility(itemType, ability)
				end, false) or not kitAbilityReady(ability) then
					return false, false
				end
				local held = hand()
				if not (held and held.Name == tool.Name) then
					kitSwitch(tool, false)
				end
				if not call(function()
					return controller:canCastAbility(ability)
				end, false) then
					return false, false
				end
				castAt[ability] = now + math.max(delay, 0.25)
				local done = call(function()
					Game.abilities():useAbility(ability, newproxy(true), { target = ability == "SHOCKWAVE" and Vector3.zero or aim })
					return true
				end, false)
				BW.state.zenoCasts = (BW.state.zenoCasts or 0) + 1
				return done, done
			end
			local tried, done = false, false
			if Config.BwKitZenoStorm == true and target.distance <= range then
				tried, done = cast("LIGHTNING_STORM")
			end
			if not tried and wave and target.distance <= waveRange then
				tried, done = cast("SHOCKWAVE")
			end
			if not tried and Config.BwKitZenoStrike ~= false and target.distance <= range then
				tried, done = cast("LIGHTNING_STRIKE")
			end
			if done then
				task.wait(delay)
			end
		end)
	end)
	-- Skoll: marks the nearest enemy (the wolf is thrown straight at them) and detonates the mark.
	feature("BwKitSkoll", "Skoll", function(undo, entry)
		local marks = {}
		local function pickTarget()
			local list = kitTargets("BwKitSkoll", tonumber(Config.BwKitSkollRange) or 50)
			table.sort(list, function(a, b)
				if Config.BwKitSkollSort == "Health" then
					return a.life.Health < b.life.Health
				end
				return a.distance < b.distance
			end)
			return list[1]
		end
		local controller = Game.controller("VoidHunterKitController")
		if controller and type(controller.onAbilityUsed) == "function" then
			swap(undo, controller, "onAbilityUsed", function(original)
				return function(self, character, used, ...)
					if entry.on and Config.BwKitSkollAim ~= false and type(used) == "table" and used.ability == "void_hunter_mark" and character == me.Character and character.PrimaryPart then
						local from = character.PrimaryPart.Position
						local target = pickTarget()
						if target and (target.part.Position - from).Magnitude > 0 then
							Game.remotes():Get("VoidHunter_MarkAbilityRequest"):SendToServer({ originPosition = from, direction = (target.part.Position - from).Unit })
							return
						end
					end
					return original(self, character, used, ...)
				end
			end)
		end
		pcall(function()
			undo(Game.remotes():Get("VoidHunter_TargetMarked"):Connect(function(event)
				if event.userPlayer == me and event.targetEntityInstance then
					local lasts = 10
					pcall(function()
						lasts = gameRequire(replicatedStorage.TS.games.bedwars.kit.kits["void-hunter"]["void-hunter-kit-balance"]).VoidHunterKitBalance.MARK_DURATION or lasts
					end)
					marks[event.targetEntityInstance] = os.clock() + lasts
				end
			end))
			undo(Game.remotes():Get("VoidHunter_TargetMarkRemoved"):Connect(function(event)
				if event.userPlayer == me and event.targetEntityInstance then
					marks[event.targetEntityInstance] = nil
				end
			end))
		end)
		setthreadidentity(8)
		local function shouldDetonate()
			if Config.BwKitSkollDetonate == false then
				return false
			end
			local now = os.clock()
			local percent, expires
			for model, untilAt in pairs(marks) do
				if not model.Parent or now >= untilAt then
					marks[model] = nil
				else
					local life = model:FindFirstChildWhichIsA("Humanoid")
					if life and life.MaxHealth > 0 then
						percent = (life.Health + math.max(model:GetAttribute("TotalShield") or 0, 0)) / life.MaxHealth * 100
						expires = untilAt
						break
					end
				end
			end
			local when = Config.BwKitSkollWhen or "Low health"
			if when == "Instantly" then
				return true
			end
			if not percent then
				return false
			end
			if when == "Low health" then
				return percent <= (tonumber(Config.BwKitSkollHealth) or 30)
			end
			return now >= expires - 1
		end
		kitLoop(entry, function()
			if kitAbilityReady("void_hunter_detonate") and shouldDetonate() then
				kitUse("void_hunter_detonate")
				table.clear(marks)
			elseif kitAbilityReady("void_hunter_mark") and pickTarget() then
				kitUse("void_hunter_mark")
			end
		end)
	end)
	-- Caitlyn: takes the contract on the player you are fighting (or the best one in range) and drops stale ones.
	feature("BwKitCaitlyn", "Caitlyn", function(undo, entry)
		local hitAt, hurtBy, bedCache = {}, {}, {}
		local dropAt, pendingId, pendingUntil, sticky = 0, nil, 0, nil
		local abandonAfter = 60
		onDamage(undo, function(entity, damage, damageType, fromPosition, fromEntity)
			local mine = me.Character
			if not mine then
				return
			end
			if entity == mine then
				local attacker = typeof(fromEntity) == "Instance" and players:GetPlayerFromCharacter(fromEntity)
				if attacker then
					hurtBy[attacker] = os.clock() + 3
				end
			elseif fromEntity == mine or fromEntity == me then
				hitAt[entity] = os.clock() + 1
			end
		end)
		local function select(id)
			pcall(function()
				Game.remotes():Get("BloodAssassinSelectContract"):SendToServer({ contractId = id })
			end)
			setthreadidentity(8)
			BW.state.caitlynContracts = (BW.state.caitlynContracts or 0) + 1
		end
		local function inRange(range, needSight)
			local found = {}
			local _, root = body()
			local sight = RaycastParams.new()
			sight.FilterType = Enum.RaycastFilterType.Exclude
			for _, target in ipairs(targets(range, false)) do
				local spectator = target.player and target.player.Team and target.player.Team.Name == "Spectators"
				sight.FilterDescendantsInstances = { me.Character, target.model, workspace.CurrentCamera }
				if target.player and not spectator and (not needSight or not workspace:Raycast(root.Position, target.part.Position - root.Position, sight)) then
					found[#found + 1] = target
				end
			end
			return found
		end
		local function bedStanding(player)
			local id = player:GetAttribute("Team")
			if id == nil then
				return true
			end
			local cached = bedCache[id]
			if cached and cached[2] > os.clock() then
				return cached[1]
			end
			local standing = true
			pcall(function()
				local ok, bed = pcall(function()
					return Game.controller("BedwarsController"):getTeamBed(id)
				end)
				standing = not ok or (bed ~= nil and bed.Parent ~= nil)
			end)
			setthreadidentity(8)
			bedCache[id] = { standing, os.clock() + 1 }
			return standing
		end
		local function contractPlayer(contract)
			local target = contract.target
			if typeof(target) == "Instance" then
				return target:IsA("Player") and target or players:GetPlayerFromCharacter(target)
			end
			return nil
		end
		local function best(contracts, root)
			local rewarded = false
			for _, contract in ipairs(contracts) do
				if contract.rewardValue or contract.rewardUpgrade then
					rewarded = true
					break
				end
			end
			if not rewarded then
				return nil, false
			end
			local range = tonumber(Config.BwKitCaitlynRange) or 50
			local byPlayer = {}
			for _, target in ipairs(inRange(range, true)) do
				byPlayer[target.player] = target
			end
			local now = os.clock()
			local top, topScore, kept, keptScore
			for _, contract in ipairs(contracts) do
				local player = contractPlayer(contract)
				local target = player and byPlayer[player]
				if target then
					local health = target.life.Health
					local score = 30 + (tonumber(contract.rewardValue) or 0) * 35
					score += (1 - math.clamp(health / math.max(target.life.MaxHealth, 1), 0, 1)) * 35
					score += math.max(1 - target.distance / range, 0) * 20
					if health <= (tonumber(Config.BwKitCaitlynHealth) or 30) then
						score += 20
					end
					if (hurtBy[player] or 0) > now then
						score += 30
					end
					if target.model:GetAttribute("BleedSource") == me.UserId then
						score += 25
					end
					if not bedStanding(player) then
						score += 20
					end
					local why = contract.rewardExplanation
					if type(why) == "table" then
						score += (why.assassin and 10 or 0) + (why.kitClass and 8 or 0) + (why.gear and 6 or 0)
					end
					if sticky and contract.id == sticky then
						kept, keptScore = contract, score
					end
					if not topScore or score > topScore then
						top, topScore = contract, score
					end
				end
			end
			if kept and top ~= kept and topScore < keptScore + 15 then
				top = kept
			end
			sticky = top and top.id or nil
			return top, true
		end
		local function normal(contracts)
			local byName = {}
			for _, contract in ipairs(contracts) do
				local player = contractPlayer(contract)
				if player then
					byName[player.Name] = contract
				end
			end
			local list = inRange(tonumber(Config.BwKitCaitlynRange) or 50, false)
			table.sort(list, function(a, b)
				if Config.BwKitCaitlynSort == "Health" then
					return a.life.Health < b.life.Health
				end
				return a.distance < b.distance
			end)
			local low = Config.BwKitCaitlynMode ~= "On Hit"
			for _, target in ipairs(list) do
				local contract = byName[target.player.Name]
				if contract and (hitAt[target.model] or 0) > os.clock() and (not low or target.life.Health < (tonumber(Config.BwKitCaitlynHealth) or 30)) then
					return contract
				end
			end
			return nil
		end
		task.spawn(function()
			while entry.on and B.alive do
				task.wait(0.2)
				local _, root = body()
				if not root then
					table.clear(hitAt)
					pendingId, sticky = nil, nil
					continue
				end
				local kit
				pcall(function()
					kit = Game.store():getState().Kit
				end)
				setthreadidentity(8)
				local now = os.clock()
				local active = kit and kit.activeContract
				if not kit or active then
					pendingId = nil
					sticky = active and active.id or nil
					if active and Config.BwKitCaitlynDrop == true and dropAt <= now then
						local taken = tonumber(active.activationTime)
						if taken and workspace:GetServerTimeNow() - taken >= abandonAfter then
							local player = contractPlayer(active)
							local theirs = player and player.Character
							local part = theirs and theirs.PrimaryPart
							local alive = part and (theirs:GetAttribute("Health") or 1) > 0
							if not alive or (part.Position - root.Position).Magnitude > (tonumber(Config.BwKitCaitlynRange) or 50) then
								select(nil)
								dropAt = now + 5
							end
						end
					end
					continue
				end
				if pendingId and pendingUntil > now then
					continue
				end
				pendingId = nil
				local contracts = kit.availableContracts
				if type(contracts) ~= "table" or #contracts == 0 then
					continue
				end
				local chosen
				if Config.BwKitCaitlynPriority == true then
					local scored
					chosen, scored = best(contracts, root)
					if not scored then
						chosen = normal(contracts)
					end
				else
					sticky = nil
					chosen = normal(contracts)
				end
				if chosen then
					select(chosen.id)
					pendingId, pendingUntil = chosen.id, now + 1
				end
			end
		end)
	end)
	-- Whisper: sends the owl to a teammate, heals them and lifts them out of the void.
	feature("BwKitWhisper", "Whisper", function(undo, entry)
		local controller = Game.controller("OwlKitController")
		if not (controller and type(controller.onAbilityUsed) == "function") then
			error("the owl controller was not found")
		end
		local MARGIN = 12
		local mapBottom
		local watched, standY = nil, -math.huge
		local function owlTarget()
			local wanted = tostring(Config.BwKitWhisperTeammate or ""):lower():gsub("%s", "")
			local picked
			if wanted ~= "" and wanted ~= "none" then
				for _, player in ipairs(players:GetPlayers()) do
					if player ~= me and team(player) == team(me) and (player.Name:lower() == wanted or player.DisplayName:lower():gsub("%s", "") == wanted) then
						picked = player
					end
				end
			end
			if Config.BwKitWhisperFovCheck ~= true then
				return picked
			end
			local _, root = body()
			local camera = workspace.CurrentCamera
			if not (root and camera) then
				return nil
			end
			local mouse = inputService.TouchEnabled and camera.ViewportSize * 0.5 or inputService:GetMouseLocation()
			local best, nearest = nil, tonumber(Config.BwKitWhisperFov) or 150
			local function consider(player)
				local part = player ~= me and team(player) == team(me) and not player:GetAttribute("IsOwlTarget") and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if part and (part.Position - root.Position).Magnitude <= 60 then
					local point, visible = camera:WorldToViewportPoint(part.Position)
					local gap = (Vector2.new(point.X, point.Y) - mouse).Magnitude
					if visible and gap <= nearest then
						best, nearest = player, gap
					end
				end
			end
			if picked then
				consider(picked)
			else
				for _, player in ipairs(players:GetPlayers()) do
					consider(player)
				end
			end
			return best
		end
		swap(undo, controller, "onAbilityUsed", function(original)
			return function(self, character, used, ...)
				if entry.on and Config.BwKitWhisperAuto == true and type(used) == "table" and used.ability == "SUMMON_OWL" and character == me.Character then
					local target = owlTarget()
					if target and target ~= me then
						Game.remotes():Get("SummonOwl"):CallServer(target)
						return
					end
				end
				return original(self, character, used, ...)
			end
		end)
		-- the FOV ring round the mouse: a Drawing circle like CatVape's, a screen overlay where Drawing is missing
		local circle
		if Drawing and Drawing.new then
			pcall(function()
				circle = Drawing.new("Circle")
				circle.NumSides, circle.Visible = 100, false
			end)
		end
		local screen, ring, stroke
		if circle then
			undo(function()
				pcall(function()
					circle.Visible = false
					circle:Remove()
				end)
			end)
		else
			screen = Instance.new("ScreenGui")
			screen.Name, screen.ResetOnSpawn, screen.IgnoreGuiInset = "PotentOwlFov", false, true
			ring = Instance.new("Frame")
			ring.AnchorPoint, ring.BorderSizePixel, ring.Visible = Vector2.new(0.5, 0.5), 0, false
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(1, 0)
			round.Parent = ring
			stroke = Instance.new("UIStroke")
			stroke.Parent = ring
			ring.Parent = screen
			screen.Parent = (gethui and gethui()) or game:GetService("CoreGui")
			undo(screen)
		end
		BW.state.whisperRing = circle and "drawing" or "overlay"
		undo(runService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			local show = Config.BwKitWhisperAuto == true and Config.BwKitWhisperFovCheck == true and Config.BwKitWhisperCircle == true and camera ~= nil
			if circle then
				circle.Visible = show
			else
				ring.Visible = show
			end
			BW.state.whisperRingShown = show
			if not show then
				return
			end
			local mouse = inputService.TouchEnabled and camera.ViewportSize * 0.5 or inputService:GetMouseLocation()
			local radius = tonumber(Config.BwKitWhisperFov) or 150
			local color = Color3.fromHSV(tonumber(Config.BwKitWhisperCircleHue) or 0, tonumber(Config.BwKitWhisperCircleSat) or 0, tonumber(Config.BwKitWhisperCircleVal) or 1)
			local alpha = tonumber(Config.BwKitWhisperCircleAlpha) or 0.5
			local thickness = tonumber(Config.BwKitWhisperCircleThickness) or 1
			if circle then
				circle.Position, circle.Radius, circle.Color = mouse, radius, color
				circle.Transparency, circle.Thickness, circle.Filled = 1 - alpha, thickness, Config.BwKitWhisperCircleFilled == true
			else
				ring.Position, ring.Size = UDim2.fromOffset(mouse.X, mouse.Y), UDim2.fromOffset(radius * 2, radius * 2)
				ring.BackgroundColor3, ring.BackgroundTransparency = color, Config.BwKitWhisperCircleFilled == true and alpha or 1
				stroke.Color, stroke.Transparency, stroke.Thickness = color, alpha, thickness
			end
		end))
		kitLoop(entry, function()
			local owl = Game.controller("OwlAbilityController")
			local abilities = Game.abilities()
			local target = owl and owl.target or nil
			if Config.BwKitWhisperAuto == true and owl and not target and owlTarget() and kitAbilityReady("SUMMON_OWL") then
				kitUse("SUMMON_OWL")
				target = owl.target
			end
			local character = target
			if typeof(target) == "Instance" and target:IsA("Player") then
				character = target.Character
			end
			if typeof(character) ~= "Instance" then
				return
			end
			local function live(ability)
				local ok, value = pcall(function()
					return abilities:getEnabledAbility(ability)
				end)
				setthreadidentity(8)
				return ok and value ~= nil and kitAbilityReady(ability)
			end
			local part = character.PrimaryPart
			if part then
				if watched ~= character then
					if not mapBottom then
						mapBottom = math.huge
						for _, block in ipairs(kitTags:GetTagged("block")) do
							mapBottom = math.min(mapBottom, block.Position.Y - block.Size.Y * 0.5)
						end
						mapBottom = mapBottom == math.huge and -math.huge or mapBottom
					end
					watched, standY = character, mapBottom + MARGIN
				end
				if math.abs(part.AssemblyLinearVelocity.Y) < 2 then
					standY = part.Position.Y
				end
				if Config.BwKitWhisperFly ~= false and part.Position.Y < standY - MARGIN and live("OWL_LIFT") then
					kitUse("OWL_LIFT")
				end
			end
			if Config.BwKitWhisperHeal ~= false then
				local health, most = character:GetAttribute("Health"), character:GetAttribute("MaxHealth")
				local limit = tonumber(Config.BwKitWhisperHealth) or 99
				if (limit >= 100 or (health and most and most > 0 and health / most <= limit / 100)) and live("OWL_HEAL") then
					kitUse("OWL_HEAL")
				end
			end
		end)
	end)

	-- ── Kits: KitExtender ──
	-- Pushes kit movement abilities further: each ability's own controller method is wrapped and an extra
	-- shove is added after it (strength = (multiplier - 1) x that ability's base push). Kaida's summon circle
	-- range is a number in the kit's balance table.
	local EXTENDS = {
		{ key = "Jade", name = "Jade Hammer", kit = "jade", controller = "JadeHammerController", method = "useJadeHammer", ability = "jade_hammer_jump", push = function(root, amount)
			return Vector3.new(0, amount * 20.5, 0)
		end },
		{ key = "Regent", name = "Void Regent Dash", kit = "regent", controller = "VoidAxeController", method = "useVoidAxe", ability = "void_axe_jump", push = function(root, amount)
			return root.CFrame.LookVector * Vector3.new(1, 0, 1) * amount * 70
		end },
		{ key = "Pounce", name = "Yamini Pounce", kit = "cat", controller = "CatController", method = "leap", direction = 2, push = function(root, amount, direction)
			local flat = Vector3.new(direction.X, 0, direction.Z)
			return flat.Magnitude > 0 and flat.Unit * amount * 70 or nil
		end },
		{ key = "WallKick", name = "Yamini Wall Kick", kit = "cat", controller = "CatController", method = "dismountWall", push = function(root, amount)
			return Vector3.new(0, amount * 25, 0)
		end },
		{ key = "Yuzi", name = "Yuzi Dash", kit = "dasher", controller = "DaoController", method = "dashForward", direction = 1, push = function(root, amount, direction)
			local flat = Vector3.new(direction.X, 0, direction.Z)
			return flat.Magnitude > 0 and flat.Unit * amount * 70 or nil
		end },
		{ key = "Xurot", name = "Xurot Wing Flap", kit = "void_dragon", controller = "VoidDragonController", method = "flapWings", push = function(root, amount)
			return Vector3.new(0, amount * 40, 0)
		end },
	}
	BW.kitExtends = EXTENDS
	feature("BwKitExtender", "KitExtender", function(undo, entry)
		local hooked = 0
		for _, item in ipairs(EXTENDS) do
			local controller = Game.controller(item.controller)
			if controller and type(controller[item.method]) == "function" then
				hooked += 1
				swap(undo, controller, item.method, function(original)
					return function(self, ...)
						local ready = true
						if item.ability then
							-- only when the ability can really be used now, or a refused press would still shove you
							local abilities = Game.abilities()
							local ok, can = pcall(function()
								return abilities:canUseAbility(item.ability, { disableBlockedAbilityAlert = true })
							end)
							ready = ok and can and true or false
						end
						local direction = item.direction and select(item.direction, ...)
						local results = table.pack(original(self, ...))
						if entry.on and ready and Config["BwKitExtender" .. item.key] and (not Config.BwKitExtenderCheck or myKit() == item.kit) then
							local _, root = body()
							if item.key == "Pounce" then
								-- leap(character, direction): the character that leaps is the first argument
								local who = select(1, ...)
								root = typeof(who) == "Instance" and who:FindFirstChild("HumanoidRootPart") or root
							end
							local amount = (tonumber(Config["BwKitExtender" .. item.key .. "X"]) or 2) - 1
							if root and amount > 0 and (not item.direction or typeof(direction) == "Vector3") then
								local push = item.push(root, amount, direction)
								if push then
									-- the ability's own shove can arrive a moment after the call and replaces whatever
									-- speed you had: ours is added once that shove is seen (or after 0.4 s at the latest)
									local before = root.AssemblyLinearVelocity
									task.spawn(function()
										local limit = os.clock() + 0.4
										while root.Parent and os.clock() < limit and (root.AssemblyLinearVelocity - before).Magnitude < 15 do
											runService.Heartbeat:Wait()
										end
										if root.Parent and entry.on then
											root:ApplyImpulse(push * root.AssemblyMass)
											BW.state.kitExtends = (BW.state.kitExtends or 0) + 1
										end
									end)
								end
							end
						end
						return table.unpack(results, 1, results.n)
					end
				end)
			end
		end
		BW.state.kitExtendHooks = hooked
		-- Kaida: how far away the summon circle may land
		local balance
		pcall(function()
			for _, module in ipairs(replicatedStorage.TS:GetDescendants()) do
				if module:IsA("ModuleScript") and module.Name == "summoner-kit-balance" then
					balance = gameRequire(module).SummonerKitBalance
					break
				end
			end
		end)
		setthreadidentity(8)
		local stock = balance and type(balance.SPELL_CAST_RANGE) == "number" and balance.SPELL_CAST_RANGE
		if stock then
			BW.state.summonRangeStock = stock
			undo(function()
				balance.SPELL_CAST_RANGE = stock
			end)
			task.spawn(function()
				while entry.on and B.alive do
					local wanted = Config.BwKitExtenderSummon and math.max(tonumber(Config.BwKitExtenderSummonRange) or 75, stock) or stock
					if balance.SPELL_CAST_RANGE ~= wanted then
						balance.SPELL_CAST_RANGE = wanted
					end
					task.wait(0.2)
				end
			end)
		end
	end)

	log("Match features ready: " .. #Features.order)
end)()
