-- ── Tower of Hell: tower farm ──────────────────────────────────────
-- What the game pays, measured 2026-12-13 in the user's own server (he is admin there):
--   * Nothing is paid at the door. The reward is paid when the ROUND ENDS, to everyone, by
--     how high their `highestSection` got:  ((highest - 2) / (sections - 2)) ^ 2  of the
--     tower's maxCoins (325 on an 18-part tower), the same again in XP
--     (ReplicatedStorage.Library.Utility.CurrencyUtil). "/skip" ends the round: 145 -> 470
--     coins and level 0 -> 2 one second after it was sent.
--   * `highestSection` (ReplicatedStorage.data.<UserId>) follows the section whose floor
--     the character is standing on. Standing on a step of the finish section sets the
--     character's `currentSection` to the last section at once, but the server only
--     counts it once the round is old enough: arrived at 27 s and at 69 s -> held at 0;
--     counted at 80.0 s exactly on a 20-section tower; arrived at 84 s and later ->
--     counted on the spot. So about 4 s a section, and no faster way was found.
--   * The sixteen `tower.finishes` parts are not the way: fifteen hang over the drop
--     outside the tower, and standing in the real one (at the glowing door) with every
--     section counted paid nothing.
--   * Straight after a skip `workspace.tower` is still the OLD tower for a moment; its
--     step positions are wrong for the new one (teleporting to them was a death a second).
-- So the whole farm is: wait for the new tower, stand on the finish steps until the
-- section counts, send /skip, take the payout, again. Only the one command the user's own
-- script already sent is used; nothing is bought and nothing else is fired.
;(function()
	local B = BeyRivals
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local UserInputService = game:GetService("UserInputService")
	local HttpService = game:GetService("HttpService")
	local T = {
		state = "starting", detail = "", admin = nil, rounds = 0, coins = 0, xp = 0, started = os.clock(),
		lastPay = 0, lastCycle = 0, cycles = {}, gate = {}, deaths = 0, zeroPays = 0,
	}
	B.toh = T
	if (tonumber(Config.TohSettle) or 6) < 3 then
		-- (toh-1's 1.5 s was what got the character sent back)
		Config.TohSettle = 6
	end
	B.errors = B.errors or {}
	local FOLDER = "TowerOfHell"
	pcall(function()
		if not isfolder(FOLDER) then
			makefolder(FOLDER)
		end
	end)
	local function log(text)
		local line = os.date("!%H:%M:%S ") .. tostring(text) .. "\n"
		local path = FOLDER .. "/log.txt"
		if not pcall(function()
			if isfile(path) then
				appendfile(path, line)
			else
				writefile(path, line)
			end
		end) then
			pcall(writefile, path, line)
		end
	end
	T.log = log
	local book = { coins = 0, xp = 0, rounds = 0, seconds = 0, gate = {} }
	pcall(function()
		local saved = HttpService:JSONDecode(readfile(FOLDER .. "/stats.json"))
		if type(saved) == "table" then
			for key, value in pairs(saved) do
				book[key] = value
			end
		end
	end)
	book.gate = type(book.gate) == "table" and book.gate or {}
	for key, value in pairs(book.gate) do
		-- (a time written down by a round that was joined late says nothing)
		if type(value) ~= "number" or value > (tonumber(key) or 20) * 4 + 6 then
			book.gate[key] = nil
		end
	end
	T.book = book
	local function saveBook()
		pcall(writefile, FOLDER .. "/stats.json", HttpService:JSONEncode(book))
	end

	-- ── reading the game ──
	local function data()
		local folder = ReplicatedStorage:FindFirstChild("data")
		return folder and folder:FindFirstChild(tostring(localPlayer.UserId))
	end
	local function number(parent, name)
		local value = parent and parent:FindFirstChild(name)
		return value and tonumber(value.Value) or 0
	end
	local function gameValue(name)
		local folder = ReplicatedStorage:FindFirstChild("GameValues")
		local value = folder and folder:FindFirstChild(name)
		return value and value.Value
	end
	local function body()
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local human = character and character:FindFirstChildOfClass("Humanoid")
		if root and human and human.Health > 0 then
			return root, human, character
		end
	end
	---The live tower's finish steps, or nil while the tower is being rebuilt.
	local function steps()
		local tower = workspace:FindFirstChild("tower")
		local sections = tower and tower:FindFirstChild("sections")
		local finish = sections and sections:FindFirstChild("finish")
		local folder = finish and finish:FindFirstChild("steps")
		local count = tower and tower:FindFirstChild("sectionCount")
		local top = tower and tower:FindFirstChild("top")
		if not (folder and count and top) or gameValue("towerRegenerating") then
			return nil
		end
		local stops = {}
		for _, part in ipairs(folder:GetChildren()) do
			-- (a step that belongs to this tower sits just under its top)
			if part.Name == "stop" and part:IsA("BasePart") and math.abs(part.Position.Y - top.Value) < 60 then
				stops[#stops + 1] = part
			end
		end
		if #stops == 0 then
			return nil
		end
		return stops, count.Value, tower
	end
	T.steps = steps
	---What ending the round now would pay, by the game's own sum.
	function T.pending()
		local mine, tower = data(), workspace:FindFirstChild("tower")
		if not (mine and tower and tower:FindFirstChild("sectionCount")) then
			return 0
		end
		local span = tower.sectionCount.Value - 2
		if span <= 0 then
			return 0
		end
		local factor = math.max(0, (number(mine, "highestSection") - 2) / span) ^ 2
		return math.floor(factor * number(tower, "maxCoins")) * (number(mine, "coinMultiplier") + number(tower, "coinMultiplier"))
	end
	function T.others()
		return #Players:GetPlayers() - 1
	end
	---Am I allowed to send commands here (asked the way the game's own chat does).
	-- (Moderation.isAdmin answers nil even for the owner whose /skip works; the chat's own
	-- command list, Chat.RetrieveCommands, says { skip = true, setlength = true, ... } there.)
	local function isAdmin()
		if T.admin == nil then
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local ask = remotes and remotes:FindFirstChild("Chat") and remotes.Chat:FindFirstChild("RetrieveCommands")
			local ok, answer = pcall(function()
				return ask:InvokeServer()
			end)
			T.commands = ok and type(answer) == "table" and answer or {}
			T.admin = T.commands.skip == true
			log(("commands I may send here: skip %s, setlength %s"):format(tostring(T.commands.skip), tostring(T.commands.setlength)))
		end
		return T.admin
	end
	local function command(text)
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local send = remotes and remotes:FindFirstChild("Moderation") and remotes.Moderation:FindFirstChild("executeCommand")
		if not send then
			return false
		end
		return pcall(function()
			send:InvokeServer(text)
		end)
	end
	-- USER 2026-12-13: "have script set tower size to 18 as well so i get the max amount of
	-- credits possible (325)". Configuration.parts is the length in force; the command is
	-- only sent when it is something else, and at most twice a server.
	local lengthTries = 0
	local function wantLength()
		local want = math.floor(tonumber(Config.TohLength) or 0)
		local configuration = ReplicatedStorage:FindFirstChild("Configuration")
		local parts = configuration and configuration:FindFirstChild("parts")
		if want <= 0 or not parts or parts.Value == want or lengthTries >= 2 or not isAdmin() or not T.commands.setlength then
			return
		end
		lengthTries += 1
		local before = parts.Value
		command("/setlength " .. want)
		task.wait(1)
		log(("tower length asked for: %d (was %s, now %s; it applies from the next tower)"):format(want, tostring(before), tostring(parts.Value)))
	end
	local function skip()
		return command("/skip")
	end

	-- ── moving ──
	local hop = 0
	---Stands the character on the next finish step.
	local function toTop(stops)
		local root = body()
		if not root then
			return false
		end
		hop += 1
		local step = stops[(hop - 1) % #stops + 1]
		if not step.Parent then
			return false
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(step.Position + Vector3.new(0, 3.5, 0))
		return true
	end
	-- USER 2026-12-13: "touch the white door at the top as early as possible since it doubles
	-- how fast the timer at the top goes down" and "make sure it's on the inner side of the
	-- white door so that i'm on the ground instead of over the void". Seen: after the door
	-- counts, GameValues.roundTime runs at twice timeLinear (and the top section is counted
	-- by roundTime, so it counts in half the wait). Of the sixteen `finishes` only the one at
	-- the glowing door (FinishGlow, at the far end of the exit carpet) is over a floor.
	local function door()
		local tower = workspace:FindFirstChild("tower")
		local finish = tower and tower:FindFirstChild("sections") and tower.sections:FindFirstChild("finish")
		local glow = finish and finish:FindFirstChild("FinishGlow")
		local carpet = finish and finish:FindFirstChild("exit") and finish.exit:FindFirstChild("carpet")
		local folder = tower and tower:FindFirstChild("finishes")
		if not (glow and carpet and folder) then
			return nil
		end
		local best, gap
		for _, part in ipairs(folder:GetChildren()) do
			if part:IsA("BasePart") then
				local d = (part.Position - glow.Position).Magnitude
				if not gap or d < gap then
					best, gap = part, d
				end
			end
		end
		if not best or gap > 8 then
			return nil
		end
		local inward = Vector3.new(carpet.Position.X - best.Position.X, 0, carpet.Position.Z - best.Position.Z)
		if inward.Magnitude < 1 then
			return nil
		end
		return best, inward.Unit, carpet
	end
	---Is the round clock running faster than real time (someone has gone through the door)?
	local function fast()
		local clock, straight = tonumber(gameValue("roundTime")) or 0, tonumber(gameValue("timeLinear")) or 0
		return clock - straight > 1.5
	end
	T.fast = fast
	---Touches the door from the inner side, feet on the carpet. True once the clock runs fast.
	local function touchDoor()
		if fast() then
			return true
		end
		local part, inward, carpet = door()
		local root = body()
		if not (part and root) then
			return false
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { carpet }
		-- inner side first (inside the door's 3-stud slab, over the carpet), then deeper in
		-- towards its middle; never past the middle, where the floor ends
		for _, inside in ipairs({ 1.2, 0.6, 0.1 }) do
			local spot = part.Position + inward * inside
			local hit = workspace:Raycast(spot + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), params)
			if hit then
				local startClock, startStraight = tonumber(gameValue("roundTime")) or 0, tonumber(gameValue("timeLinear")) or 0
				-- walk the last few studs into it, so it is a real touch, then stand in it
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.lookAlong(hit.Position + inward * 4 + Vector3.new(0, 3.2, 0), -inward)
				task.wait(0.15)
				root.CFrame = CFrame.lookAlong(hit.Position + Vector3.new(0, 3.2, 0), -inward)
				local began = os.clock()
				while os.clock() - began < 1.6 do
					task.wait(0.1)
					local clock, straight = tonumber(gameValue("roundTime")) or 0, tonumber(gameValue("timeLinear")) or 0
					if (clock - startClock) - (straight - startStraight) > 0.25 or fast() then
						T.doorWay = ("inner side, %.1f studs in"):format(inside)
						return true
					end
				end
			end
		end
		-- the way the user's own script did it: the middle of the door, two studs up, and
		-- straight back onto the carpet
		local startClock, startStraight = tonumber(gameValue("roundTime")) or 0, tonumber(gameValue("timeLinear")) or 0
		for _ = 1, 3 do
			root.CFrame = CFrame.new(part.Position + Vector3.new(0, 2, 0))
			task.wait(0.06)
			root.CFrame = CFrame.new(part.Position + inward * 6 + Vector3.new(0, 2, 0))
			task.wait(0.12)
		end
		local began = os.clock()
		while os.clock() - began < 1.2 do
			task.wait(0.1)
			local clock, straight = tonumber(gameValue("roundTime")) or 0, tonumber(gameValue("timeLinear")) or 0
			if (clock - startClock) - (straight - startStraight) > 0.25 then
				T.doorWay = "middle of the door"
				return true
			end
		end
		return false
	end
	T.touchDoor = touchDoor
	function T.goTop()
		local stops = steps()
		if not stops then
			T.detail = "no tower to go up right now"
			return false
		end
		return toTop(stops)
	end
	function T.skipNow()
		if not isAdmin() then
			T.detail = "/skip is for the server's owner; you are not admin here"
			return false
		end
		return skip()
	end
	function T.anchor(on)
		local root = body()
		if root then
			root.Anchored = on and true or false
		end
	end

	-- ── the farm ──
	local function paid(before, beforeXp, cycle, sections)
		local mine = data()
		local gain, gainXp = number(mine, "coins") - before, number(mine, "xp") - beforeXp
		T.rounds += 1
		T.lastPay, T.lastCycle = gain, cycle
		T.coins += math.max(gain, 0)
		T.xp += math.max(gainXp, 0)
		book.rounds += 1
		book.coins += math.max(gain, 0)
		book.xp += math.max(gainXp, 0)
		table.insert(T.cycles, cycle)
		if #T.cycles > 20 then
			table.remove(T.cycles, 1)
		end
		if gain <= 0 then
			T.zeroPays += 1
		else
			T.zeroPays = 0
		end
		log(("round %d: %+d coins, %+d xp in %.1f s (%d sections, door %s); coins %d, level %s"):format(T.rounds, gain, gainXp, cycle, sections, tostring(T.doorWay or "not taken"), number(mine, "coins"), tostring(localPlayer:FindFirstChild("leaderstats") and localPlayer.leaderstats:FindFirstChild("Level") and localPlayer.leaderstats.Level.Value)))
		saveBook()
	end
	---Coins an hour over this session's farming time.
	function T.rate()
		local spent = 0
		for _, cycle in ipairs(T.cycles) do
			spent += cycle
		end
		if #T.cycles == 0 or spent <= 0 then
			return 0, 0
		end
		return T.coins / math.max(os.clock() - T.farmSince, 1) * 3600, spent / #T.cycles
	end
	local function farm()
		T.farmSince = T.farmSince or os.clock()
		-- 1. a tower that is really there
		local stops, sections, tower = steps()
		local waited = os.clock()
		-- Going up in a round's first seconds marks the character for that whole round: every
		-- later move to the top is answered with a respawn in the lobby a tenth of a second
		-- after it (seen twice with a first move at 2 s; never with one at 27 s or later; the
		-- user's own script waited 5 s). So a new tower is left alone for TohSettle seconds,
		-- and the wait grows by itself if a round still sends me back.
		local settle = math.max(tonumber(Config.TohSettle) or 6, tonumber(book.settle) or 0)
		while B.alive and Config.TohAuto and not (stops and body() and (tonumber(gameValue("roundTime")) or 0) >= settle) do
			T.state, T.detail = "Waiting", ("for the new tower to settle (%.0f s)"):format(settle)
			task.wait(0.1)
			stops, sections, tower = steps()
			if os.clock() - waited > 60 then
				log("no tower for a minute")
				waited = os.clock()
			end
		end
		if not (B.alive and Config.TohAuto) then
			return
		end
		local mine = data()
		if not mine then
			task.wait(1)
			return
		end
		local began = os.clock()
		local coins, xp = number(mine, "coins"), number(mine, "xp")
		local roundAt = tonumber(gameValue("roundTime")) or 0
		local arrivedAt = roundAt
		wantLength()
		-- the door first: from then on the round clock runs double
		local doorTries, doorDone = 0, Config.TohDoor == false
		if not doorDone and not (Config.TohAloneOnly and T.others() > 0) then
			T.state, T.detail = "At the door", "touching it from the inner side"
			doorDone = touchDoor()
			doorTries = 1
			if doorDone then
				T.doors = (T.doors or 0) + 1
			end
		end
		-- 2. on the finish steps until the section counts
		local lastHop, gone = 0, false
		local sentBack, wentUpAt = 0, nil
		while B.alive and Config.TohAuto do
			if not tower.Parent or workspace:FindFirstChild("tower") ~= tower then
				gone = true
				break
			end
			local now = tonumber(gameValue("roundTime")) or 0
			if now + 2 < roundAt then
				gone = true
				break
			end
			roundAt = now
			local highest = number(mine, "highestSection")
			if highest >= sections then
				local key = tostring(sections)
				-- (only a wait that was really sat through says when the game counts it)
				if now - arrivedAt > 3 and (not T.gate[key] or now < T.gate[key]) then
					T.gate[key] = now
					if not book.gate[key] or now < book.gate[key] then
						book.gate[key] = math.floor(now * 10) / 10
					end
				end
				break
			end
			if Config.TohAloneOnly and T.others() > 0 then
				T.state, T.detail = "Paused", ("%d other players here"):format(T.others())
				task.wait(1)
			else
				-- was the last move up undone?
				if wentUpAt and os.clock() - wentUpAt > 0.45 then
					local root = body()
					if root and root.Position.Y < stops[1].Position.Y - 150 then
						sentBack += 1
					elseif root then
						sentBack = 0
					end
					wentUpAt = nil
				end
				if sentBack >= 4 then
					book.settle = math.min(math.max(settle, 6) + 3, 20)
					log(("round %.0f s old: sent back to the lobby %d times running; giving this round up, settle time now %d s"):format(now, sentBack, book.settle))
					saveBook()
					break
				end
				if os.clock() - lastHop >= (tonumber(Config.TohHop) or 1) then
					lastHop = os.clock()
					wentUpAt = os.clock()
					if not toTop(stops) then
						if not body() then
							T.deaths += 1
							task.wait(0.5)
						end
						local fresh = steps()
						stops = fresh or stops
					end
				end
				-- the door again a little later if the first touch did not take
				if not doorDone and doorTries < 4 and os.clock() - began > doorTries * 4 then
					doorTries += 1
					doorDone = touchDoor()
					if doorDone then
						T.doors = (T.doors or 0) + 1
					end
					lastHop = 0
				end
				local gate = book.gate[tostring(sections)] or sections * 4
				T.state = "At the top"
				T.detail = ("waiting to be counted: about %d s on the round clock, now %d s%s"):format(gate, now, fast() and " and running double" or doorDone and "" or "; the door has not taken yet")
				task.wait(0.05)
			end
		end
		if not (B.alive and Config.TohAuto) then
			return
		end
		if gone then
			-- the round ended by itself while I was up there
			task.wait(1)
			paid(coins, xp, os.clock() - began, sections)
			return
		end
		-- 3. end the round
		if Config.TohSkip and isAdmin() then
			local hold = tonumber(Config.TohHold) or 0
			if hold > 0 then
				T.state, T.detail = "At the top", ("counted; skipping in %.1f s"):format(hold)
				task.wait(hold)
			end
			T.state, T.detail = "Skipping", ("this round pays %d"):format(T.pending())
			skip()
			local sent = os.clock()
			while os.clock() - sent < 6 and number(mine, "coins") == coins and workspace:FindFirstChild("tower") == tower do
				task.wait(0.03)
			end
			task.wait(0.2)
			paid(coins, xp, os.clock() - began, sections)
			if T.zeroPays >= 3 then
				T.state, T.detail = "Paused", "three rounds in a row paid nothing; waiting 30 s"
				log("three rounds in a row paid nothing")
				task.wait(30)
				T.zeroPays = 0
			end
		else
			-- no command to send: stay up until the round runs out, and take what it pays
			local left = (tonumber(gameValue("roundTimeout")) or 720) - (tonumber(gameValue("roundTime")) or 0)
			while B.alive and Config.TohAuto and workspace:FindFirstChild("tower") == tower and (tonumber(gameValue("roundTime")) or 0) + 2 >= roundAt do
				roundAt = tonumber(gameValue("roundTime")) or roundAt
				left = (tonumber(gameValue("roundTimeout")) or 720) - roundAt
				T.state = "At the top"
				T.detail = ("counted; this round pays %d when it ends (%d s)%s"):format(T.pending(), math.max(left, 0), isAdmin() and "" or "; no /skip here, you are not admin")
				if number(mine, "highestSection") < sections and os.clock() - lastHop >= 1 then
					lastHop = os.clock()
					toTop(steps() or stops)
				end
				task.wait(0.25)
			end
			task.wait(1)
			paid(coins, xp, os.clock() - began, sections)
		end
	end
	task.spawn(function()
		while B.alive do
			if Config.TohAuto then
				local ok, problem = pcall(farm)
				if not ok then
					B.errors.farm = tostring(problem)
					log("farm: " .. tostring(problem))
					task.wait(1)
				end
			else
				T.state, T.detail = "Off", "press the button, or P, to go up by hand"
				T.farmSince = nil
				task.wait(0.2)
			end
		end
	end)
	task.spawn(function()
		while B.alive do
			task.wait(5)
			if Config.TohAuto then
				book.seconds += 5
			end
			B.status = ("%s: %s"):format(T.state, T.detail)
		end
	end)

	-- ── by hand: P goes up, the anchor holds you there ──
	table.insert(B.connections, UserInputService.InputBegan:Connect(function(input, typing)
		if typing then
			return
		end
		if Config.TohKeys and input.KeyCode == Enum.KeyCode.P then
			T.goTop()
		end
	end))
	table.insert(B.connections, localPlayer.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and Config.TohAnchor and not Config.TohAuto then
			root.Anchored = true
		end
	end))
	-- the 20-minute idle kick
	table.insert(B.connections, localPlayer.Idled:Connect(function()
		if Config.TohAntiAfk then
			pcall(function()
				local user = game:GetService("VirtualUser")
				user:CaptureController()
				user:ClickButton2(Vector2.new())
			end)
		end
	end))
	log(("loaded %s; coins %d, xp %d"):format(tostring(B.VERSION), number(data(), "coins"), number(data(), "xp")))
end)()
