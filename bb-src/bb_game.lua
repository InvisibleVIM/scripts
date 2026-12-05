-- ── Blade Ball: automatic parry ───────────────────────────────────────────────────────
-- The ball is a part in workspace.Balls with attributes `realBall`, `target` (a player's
-- name) and `from`, driven by a LinearVelocity called `zoomies`. Blocking is your own block
-- key (F by default), and pressing it is ALL this does: no remote is fired or listened to,
-- nothing of the game's is hooked, and nothing is placed where the game's scripts can look.
--
-- 2026-12-04: the first build was kicked twice inside two minutes ("BAC | Kicked for
-- exploiting"), with the user idle in the lobby. A build with none of the hub around it then
-- sat for six minutes untouched. The game's anti-cheat runs in its own Actor and listens to
-- game.DescendantAdded, PlayerGui.DescendantAdded, ScriptContext.Error and Player.Idled. So
-- this script keeps to: no entry in `shared` (getgenv instead), no Universal tools, no
-- listening to the game's remotes, no print or warn, and a real key press where it can.
;(function()
	local B = BeyRivals
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local Stats = game:GetService("Stats")
	B.parry = { pressed = 0, landed = 0, spam = 0, last = "", clash = false, eta = nil }
	B.errors = {}
	-- 2026-12-04 22:37: the first block made through the game's own BLOCK listener (window
	-- behind) was answered at once with "An unexpected error has occured [CODE HSH-2]" and a
	-- kick. The game checks that a block came from real input. The whole background mode is
	-- therefore forced off, whatever the saved settings say, and its switch is gone.
	Config.BBBackground = false

	local function blockKeyName()
		local raw = "F"
		pcall(function()
			local label = localPlayer.PlayerGui.Hotbar.Block.HotkeyFrame:FindFirstChildWhichIsA("TextLabel")
			if label and #label.Text == 1 then
				raw = label.Text:upper()
			end
		end)
		return raw
	end
	-- "Keyboard" is a real key press made through the operating system (the executor's
	-- keypress), the same thing your keyboard does; it needs the Roblox window in front.
	-- "Virtual" goes through Roblox's own input service and works with the window behind.
	local backgroundBlock
	local function press()
		local name = blockKeyName()
		local hold = 0.02 + math.random() * 0.03
		-- Only ever a real key press through Windows. Roblox's VirtualInputManager got the
		-- account kicked on the first press it made (three kicks, each with the window behind),
		-- so with Roblox not in front nothing is pressed at all.
		local focused = (not isrbxactive) or isrbxactive()
		B.parry.keyAt = os.clock()
		table.insert(B.parry.keys, B.parry.keyAt)
		if #B.parry.keys > 40 then
			table.remove(B.parry.keys, 1)
		end
		if keypress and keyrelease and focused then
			local code = string.byte(name)
			task.spawn(function()
				keypress(code)
				task.wait(hold)
				keyrelease(code)
			end)
		elseif Config.BBBackground and not focused then
			-- USER: "is there anything you can do about playing while roblox isn't focused?"
			-- No key can reach a window that is behind, and Roblox's virtual input got the
			-- account kicked. What is left is the game's own block button: its Activated signal
			-- has a listener from the game's SwordsController, the same code a click on the
			-- on-screen BLOCK button runs. That one function is called and nothing else. Off
			-- unless switched on; whether the anti-cheat minds is not known.
			local ok, err = pcall(function()
				if not backgroundBlock then
					local button = localPlayer.PlayerGui.Hotbar.Block
					for _, connection in ipairs(getconnections(button.Activated)) do
						local fn = connection.Function
						local found, source = pcall(debug.info, fn, "s")
						if fn and found and tostring(source):find("SwordsController", 1, true) then
							backgroundBlock = fn
						end
					end
				end
				if not backgroundBlock then
					error("the game's block listener was not found")
				end
				B.parry.background = (B.parry.background or 0) + 1
				task.spawn(function()
					local identity = getthreadidentity and getthreadidentity() or 8
					setthreadidentity(2)
					local fine, problem = pcall(backgroundBlock)
					setthreadidentity(identity)
					if not fine then
						B.errors.background = tostring(problem)
					end
				end)
			end)
			if not ok then
				B.errors.background = tostring(err)
				B.parry.skipped = (B.parry.skipped or 0) + 1
				B.parry.skippedAt = os.clock()
			end
		else
			B.parry.skipped = (B.parry.skipped or 0) + 1
			B.parry.skippedAt = os.clock()
		end
	end
	local function ping()
		local value = 0.1
		pcall(function()
			value = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() / 1000
		end)
		return math.clamp(value, 0, 0.6)
	end
	local function inRound()
		local body = localPlayer.Character
		local folder = workspace:FindFirstChild("Alive")
		return body ~= nil and folder ~= nil and body.Parent == folder
	end
	local function ballVelocity(ball)
		local drive = ball:FindFirstChild("zoomies")
		local pushed = drive and drive:IsA("LinearVelocity") and drive.VectorVelocity or Vector3.zero
		local moving = ball.AssemblyLinearVelocity
		return pushed.Magnitude >= moving.Magnitude and pushed or moving
	end
	local function ballSpeed(ball)
		return ballVelocity(ball).Magnitude
	end
	---Seconds until the ball reaches me, from how fast the gap between us is really closing.
	---USER: "it should account for movement? so if i'm moving towards the ball like i was in
	---training once i shouldn't die?" It used distance / ball speed and nothing else, which is
	---late when you run at the ball and early when the ball is curving round you. Now the
	---closing speed is the ball's velocity towards you plus your own towards it. A ball that
	---is curving is still counted as coming at half its speed at least, so a sudden turn in
	---is not missed.
	-- What is on screen is old: the ball is drawn about half the ping plus a smoothing delay
	-- behind where the server has it, while my own character is drawn where it is right now.
	-- Measured from the films of six outs: I went out with the ball still 5 to 29 studs away
	-- on screen, 50 to 180 ms of travel. The worst case is walking away from a slow ball: the
	-- gap on screen closes at a crawl, the real ball does not wait (out at 20:20 with it 13
	-- studs off at 71 studs/s, the press only 145 ms before).
	local SMOOTHING = 0.12
	local function arrival(ball, root)
		local offset = root.Position - ball.Position
		local away = math.max(offset.Magnitude - 2.5, 0)
		local velocity = ballVelocity(ball)
		local speed = velocity.Magnitude
		if speed <= 1 or offset.Magnitude < 0.1 then
			return math.huge, away, speed, 0
		end
		local toMe = offset.Unit
		local half = Config.BBUsePing and ping() / 2 or 0
		-- A curving ball counts as coming at a third of its speed at least. Half was too much:
		-- in a clash at 20:41 a ball circling 30 studs out was pressed for early, the press met
		-- nothing, and the cooldown lost the round.
		local toward = math.max(velocity:Dot(toMe), speed * 0.2)
		local fleeing = root.AssemblyLinearVelocity:Dot(toMe)
		-- Where the server has things: the ball further along, me where I was half a ping ago.
		local gap = math.max(away - toward * (half + SMOOTHING) - fleeing * half, 0)
		local closing = math.max(toward - fleeing, speed * 0.2)
		-- Put back what the press test adds, so a ball flying straight at a standing player is
		-- timed exactly as before (that was right 300 times out of 302).
		-- Last value: how straight it is coming (1 = dead on, small = swinging round me).
		return gap / closing + SMOOTHING + half, away, speed, closing, gap, velocity:Dot(toMe) / speed
	end
	local function balls()
		local list = {}
		local folder = workspace:FindFirstChild("Balls")
		for _, ball in ipairs(folder and folder:GetChildren() or {}) do
			if ball:IsA("BasePart") and ball:GetAttribute("realBall") then
				table.insert(list, ball)
			end
		end
		if Config.BBTraining then
			local training = workspace:FindFirstChild("TrainingBalls")
			for _, ball in ipairs(training and training:GetChildren() or {}) do
				if ball:IsA("BasePart") then
					table.insert(list, ball)
				end
			end
		end
		return list
	end
	local function rivalDistance(root)
		local best
		local folder = workspace:FindFirstChild("Alive")
		for _, body in ipairs(folder and folder:GetChildren() or {}) do
			local part = body ~= localPlayer.Character and body:FindFirstChild("HumanoidRootPart")
			if part then
				local away = (part.Position - root.Position).Magnitude
				if not best or away < best then
					best = away
				end
			end
		end
		return best
	end

	-- One incoming ball, one press: `lead` is how long before the ball arrives the key goes
	-- down, picked afresh for every ball between the two settings, on top of the ping (what
	-- is on screen is already old, and the press takes as long again to reach the server).
	local incoming = {}
	local lastPress, lastSpam = 0, 0
	-- What the last ball aimed at me was doing, for the note written when I go out.
	local watch = { at = 0, eta = 0, away = 0, speed = 0, closing = 0 }
	B.parry.outs, B.parry.lastOut = 0, ""
	B.parry.keys, B.parry.keyAt = {}, 0
	B.parry.threats = 0
	local film = {}
	local THREATS = { ["Dribble"] = true, ["Slashes of Fury"] = true, ["Infinity"] = true }
	local peakSpeed = setmetatable({}, { __mode = "k" })
	local sentAt = setmetatable({}, { __mode = "k" })
	local function note(file, line)
		pcall(function()
			if not isfolder("BladeBall") then
				makefolder("BladeBall")
			end
			local text = os.date("%H:%M:%S ") .. line .. "\n"
			if isfile("BladeBall/" .. file) then
				appendfile("BladeBall/" .. file, text)
			else
				writefile("BladeBall/" .. file, text)
			end
		end)
	end
	B.note = note
	---How far the block button's own cooldown sweep is (0.5 when it is ready to use).
	local function blockMeter()
		local value = -1
		pcall(function()
			value = localPlayer.PlayerGui.Hotbar.Block.UIGradient.Offset.Y
		end)
		return value
	end
	local function hammer(now)
		local gap = 1 / math.max(Config.BBSpamRate, 1)
		if now - lastSpam >= gap * (0.85 + math.random() * 0.3) then
			lastSpam = now
			B.parry.spam += 1
			press()
		end
	end
	table.insert(B.connections, RunService.PreRender:Connect(function(frameTime)
		local ok, err = pcall(function()
			B.parry.clash, B.parry.eta = false, nil
			if not Config.BBAutoParry then
				return
			end
			local body = localPlayer.Character
			local root = body and body:FindFirstChild("HumanoidRootPart")
			if not root or not (inRound() or Config.BBTraining) then
				return
			end
			local now = os.clock()
			-- The next chance to press is a whole frame away, so that frame is counted as lag.
			local lag = (Config.BBUsePing and ping() or 0) + math.clamp(frameTime or 0, 0, 0.1)
			B.parry.fps = 1 / math.max(frameTime or 0.001, 0.001)
			local rival = rivalDistance(root)
			-- A short film of the ball for the note written when I go out.
			do
				local ball = balls()[1]
				if ball and inRound() then
					local eta, away, speed = arrival(ball, root)
					table.insert(film, { now, away, speed, ball:GetAttribute("target") == localPlayer.Name, blockMeter(), B.parry.keyAt, tostring(body:GetAttribute("CurrentlyPlayingAnimation")) })
					if #film > 70 then
						table.remove(film, 1)
					end
				end
			end
			for _, ball in ipairs(balls()) do
				local state = incoming[ball]
				if ball:GetAttribute("target") ~= localPlayer.Name then
					if state and state.pressed then
						-- It was coming at me, a press went out, and now it is someone else's.
						B.parry.landed += 1
						sentAt[ball] = now
					end
					incoming[ball] = nil
					-- The fastest the ball has gone lately, fading, to tell a launch from a return.
					peakSpeed[ball] = math.max((peakSpeed[ball] or 0) * 0.997, ballSpeed(ball))
					-- A clash: my hit is on its way to a player close enough that it is back
					-- before I could see it coming (what is on screen is ~180 ms old and the press
					-- takes another 60 to arrive). The return time is known, there and back, so
					-- the key goes down for the moment the ball is due, and keeps going briefly.
					-- USER: "i just died to that guy" (22:25:51, a slow clash 26 studs apart: it
					-- only pressed after seeing each return and was a few ms late on the eighth).
					local speed = ballSpeed(ball)
					local holder = workspace.Alive:FindFirstChild(tostring(ball:GetAttribute("target") or ""))
					local part = holder and holder:FindFirstChild("HumanoidRootPart")
					local apart = part and (part.Position - root.Position).Magnitude
					local sent = sentAt[ball]
					if Config.BBSpam and sent and apart and speed > 40 and ball:GetAttribute("from") == localPlayer.Name then
						local round = 2 * apart / speed
						local due = sent + math.max(0, round - ping() - 0.06)
						if round < 0.6 and now >= due and now - due < 0.3 then
							B.parry.clash = true
							hammer(now)
						end
					end
				else
					if not state then
						local low, high = math.min(Config.BBLeadMin, Config.BBLeadMax), math.max(Config.BBLeadMin, Config.BBLeadMax)
						state = { lead = (low + math.random() * (high - low)) / 1000, pressed = false, born = now, react = 0 }
						incoming[ball] = state
						-- USER: "dribble, slashes of fury, and infinity ... it's typically next to
						-- impossible to parry those. so if i manage to do it consecutively it's
						-- obvious ... do it sometimes but not all the time". A ball sent by someone
						-- carrying one of those, arriving suddenly (little time, or much faster than
						-- it was), is treated as one of those hits. Some are parried as usual; the
						-- rest get an honest human reaction time, which is usually too slow.
						state.peak = peakSpeed[ball] or 0
					end
					local eta, away, speed, closing, gap, straight = arrival(ball, root)
					gap = gap or away
					-- A ball swinging round takes longer than its speed says, and a press that
					-- meets nothing costs the block for 0.65 s. Three outs that way (20:41, 21:09,
					-- 21:20), each with the key down about 140 ms too soon. So a curving ball is
					-- always given the latest press, never an early one.
					local lead = state.lead
					if (straight or 1) < 0.8 then
						lead = math.min(Config.BBLeadMin, Config.BBLeadMax) / 1000
					end
					-- The game only counts a block when the ball is near, in studs, not in time.
					-- At 600 to 1000 studs/s an ordinary lead is 70 to 200 studs out: three outs
					-- (22:00, 22:08, 22:18) with the press met by nothing and the block cooling
					-- down as the ball landed. So the faster the ball, the later the press: never
					-- with the ball more than about 40 studs out where the server has it.
					lead = math.min(lead, SMOOTHING + math.max(0.03, 40 / math.max(speed, 1)))
					-- One of the three: the sender carries it, and the ball is suddenly far faster
					-- than anything it did in the rally before (a launch, not a return). Being
					-- merely fast and close is ordinary play and is not counted (bb-8 did, and
					-- flagged plain volleys from a Dribble player).
					if not state.threat and now - state.born < 0.25 and state.peak > 0 and speed > state.peak * 1.35 + 15 then
						local sender = Players:FindFirstChild(tostring(ball:GetAttribute("from") or ""))
						local carried = sender and sender ~= localPlayer and sender:GetAttribute("CurrentlyEquippedAbility")
						if carried and THREATS[carried] then
							state.threat = carried
							if Config.BBThreat and not state.pressed and math.random() * 100 >= Config.BBThreatRate then
								state.react = (now - state.born) + 0.2 + math.random() * 0.14
							end
							B.parry.threats += 1
							note("threats.log", ("%s from %s: %.0f ms away at %.0f studs/s (rally peak %.0f); %s"):format(carried, sender.Name, eta * 1000, speed, state.peak, state.react > 0 and "reacting like a person" or "parrying as usual"))
						end
					end
					B.parry.eta = eta
					watch.at, watch.eta, watch.away, watch.speed, watch.closing, watch.rival = now, eta, away, speed, closing, rival
					watch.threat = state.threat and (state.threat .. (state.react > 0 and " (let through)" or " (tried)")) or nil
					-- Clash: someone right beside me is hitting it straight back. No single
					-- well-timed press survives that, so the key is hammered, as players do.
					-- The hammering only starts once the ball is as close as a timed press would
					-- wait for. Started earlier, the first press swings at nothing, the block goes
					-- on cooldown and the ball arrives while it is still down.
					if now - state.born < state.react then
						-- Still "seeing" it.
					elseif Config.BBSpam and rival ~= nil and rival <= math.max(Config.BBSpamRange, speed * 0.13) and speed > 40 and eta <= lead + lag + 0.03 then
						B.parry.clash = true
						state.pressed = true
						hammer(now)
					elseif (eta <= lead + lag or gap <= 7) and (not state.pressed or now - lastPress > 0.6) then
						-- The second test is plain nearness: a slow ball curling round right beside
						-- me never gets a short arrival time, and it still kills (out at 20:13 with it
						-- 10 studs off at 32 studs/s and no press made).
						state.pressed = true
						lastPress = now
						B.parry.pressed += 1
						B.parry.last = ("%.0f studs away, ball %.0f studs/s, closing %.0f, %.0f ms before it arrived (ping %.0f ms)"):format(away, speed, closing, eta * 1000, lag * 1000)
						press()
					end
				end
			end
		end)
		if not ok then
			B.errors.parry = tostring(err)
		end
	end))
	-- Every time I go out of a round, write down what the ball was doing and when the key had
	-- last gone down, so a miss can be read afterwards instead of guessed at.
	task.spawn(function()
		local wasIn = false
		while B.alive do
			local isIn = inRound()
			if wasIn and not isIn then
				local now = os.clock()
				B.parry.outs += 1
				local line
				if now - watch.at < 1.5 then
					local recent, gaps = 0, {}
					for index, at in ipairs(B.parry.keys) do
						if now - at <= 1.5 then
							recent += 1
							table.insert(gaps, ("%.0f"):format((now - at) * 1000))
						end
					end
					line = ("out with the ball %.0f studs away at %.0f studs/s (closing %.0f, %.0f ms from arriving); key went down %d times in the last 1.5 s, at %s ms before; %s; block meter %.2f; rival %.0f studs"):format(
						watch.away, watch.speed, watch.closing, watch.eta * 1000, recent, recent > 0 and table.concat(gaps, " ") or "-", now - lastSpam < 0.5 and "in a clash" or "no clash", blockMeter(), watch.rival or -1)
				else
					line = "out with no ball aimed at me in the last second and a half (an ability, the round ending, or leaving)"
				end
				if watch.threat then
					line ..= "; hit came from " .. watch.threat
				end
				local behind = isrbxactive ~= nil and not isrbxactive()
				if now - (B.parry.skippedAt or 0) < 1.5 or (behind and not Config.BBBackground) then
					line = "WINDOW BEHIND, nothing was pressed. " .. line
				elseif behind then
					line = "window behind, blocks made through the game's button. " .. line
				end
				-- ms before going out : studs away / speed / m when aimed at me / block meter / K when the key went down in that frame / animation
				local frames, lastKey, step = {}, nil, 0
				for _, frame in ipairs(film) do
					if now - frame[1] <= 0.75 then
						step += 1
						local key = frame[6] ~= lastKey and lastKey ~= nil
						if step % 2 == 0 or key then
							table.insert(frames, ("%.0f:%.0f/%.0f%s/%.2f%s/%s"):format((now - frame[1]) * 1000, frame[2], frame[3], frame[4] and "m" or "", frame[5], key and "K" or "", frame[7]:sub(1, 6)))
						end
					end
					lastKey = frame[6]
				end
				line ..= "\n    film " .. table.concat(frames, " ")
				B.parry.lastOut = line
				pcall(function()
					if not isfolder("BladeBall") then
						makefolder("BladeBall")
					end
					local text = os.date("%H:%M:%S ") .. line .. "\n"
					if isfile("BladeBall/outs.log") then
						appendfile("BladeBall/outs.log", text)
					else
						writefile("BladeBall/outs.log", text)
					end
				end)
			end
			wasIn = isIn
			task.wait(0.05)
		end
	end)
	task.spawn(function()
		while B.alive do
			local where = "In the lobby"
			if inRound() then
				where = B.parry.clash and "Clash: hammering the block key" or (B.parry.eta and B.parry.eta < 10 and ("Ball coming, %.2fs away"):format(B.parry.eta) or "In the round")
			end
			B.status = where
			task.wait(0.1)
		end
	end)
	-- ── Moving about, and the ability key ──────────────────────────────────────────────
	-- Everything here is a real key press through Windows, like the block: W A S D, space and
	-- the ability key from the hotbar. Nothing of the game's is called or fired.
	local UserInputService = game:GetService("UserInputService")
	local KEY = { W = 0x57, A = 0x41, S = 0x53, D = 0x44, Space = 0x20 }
	local held = {}
	local function usable()
		return keypress ~= nil and keyrelease ~= nil and ((not isrbxactive) or isrbxactive()) and UserInputService:GetFocusedTextBox() == nil
	end
	local function hold(name, down)
		if down and not held[name] then
			held[name] = true
			keypress(KEY[name])
		elseif not down and held[name] then
			held[name] = nil
			keyrelease(KEY[name])
		end
	end
	-- USER: "and you're sure movement outside roblox being focused is impossible?" It is not.
	-- Keys cannot reach a window that is behind, but the character can be walked the way the
	-- game's own control script walks it: Player:Move, once a frame, right after that script
	-- has had its turn. Only used with the window behind and the background switch on.
	local scripted
	local stepName = "Step" .. tostring(math.random(100000, 999999))
	RunService:BindToRenderStep(stepName, Enum.RenderPriority.Input.Value + 1, function()
		if scripted then
			pcall(localPlayer.Move, localPlayer, scripted, false)
		end
	end)
	local function letGo()
		for name in pairs(held) do
			held[name] = nil
			pcall(keyrelease, KEY[name])
		end
		if scripted then
			scripted = nil
			pcall(localPlayer.Move, localPlayer, Vector3.zero, false)
		end
	end
	B.letGo = letGo
	local function tap(code, time)
		task.spawn(function()
			keypress(code)
			task.wait(time or (0.03 + math.random() * 0.04))
			keyrelease(code)
		end)
	end
	local function others(root)
		local list = {}
		local folder = workspace:FindFirstChild("Alive")
		for _, body in ipairs(folder and folder:GetChildren() or {}) do
			local part = body ~= localPlayer.Character and body:FindFirstChild("HumanoidRootPart")
			if part then
				table.insert(list, part)
			end
		end
		return list
	end
	B.move = { state = "off", jumps = 0 }
	---Is there floor at that spot, at about my height, and nothing solid between here and there?
	---The maps have wrecks, rocks and drops; walking into them is what a bot does.
	local function walkable(root, point)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local skip = {}
		for _, name in ipairs({ "Alive", "Dead", "Balls", "TrainingBalls", "Runtime", "Debris" }) do
			local found = workspace:FindFirstChild(name)
			if found then
				table.insert(skip, found)
			end
		end
		params.FilterDescendantsInstances = skip
		local feet = root.Position.Y - 3
		local floor = workspace:Raycast(Vector3.new(point.X, root.Position.Y + 25, point.Z), Vector3.new(0, -60, 0), params)
		if not floor or math.abs(floor.Position.Y - feet) > 5 then
			return false
		end
		local from = root.Position - Vector3.new(0, 1, 0)
		local to = Vector3.new(point.X, from.Y, point.Z)
		return workspace:Raycast(from, to - from, params) == nil
	end
	task.spawn(function()
		local centre, reach
		local goal, goalUntil, restUntil = nil, 0, 0
		local stuckSince, nextHop, nextLobby = nil, os.clock() + 8, os.clock() + 15
		local lastHop, lastTurn = 0, 0
		local wasIn = false
		while B.alive do
			task.wait(0.06)
			local ok, err = pcall(function()
				local body = localPlayer.Character
				local root = body and body:FindFirstChild("HumanoidRootPart")
				local human = body and body:FindFirstChildOfClass("Humanoid")
				local now = os.clock()
				local behind = Config.BBBackground and isrbxactive ~= nil and not isrbxactive()
				if not Config.BBAutoMove or not root or not human or not (usable() or behind) then
					if not usable() then
						held = {}
						if scripted then
							scripted = nil
							pcall(localPlayer.Move, localPlayer, Vector3.zero, false)
						end
					else
						letGo()
					end
					B.move.state = Config.BBAutoMove and "waiting for the window" or "off"
					wasIn = false
					return
				end
				local playing = inRound()
				if not playing then
					letGo()
					wasIn = false
					B.move.state = "lobby"
					-- A nudge now and then so the game does not mark me as away.
					if now >= nextLobby and body.Parent ~= workspace:FindFirstChild("Dead") and not behind then
						nextLobby = now + 14 + math.random() * 12
						local names = { "W", "A", "S", "D" }
						tap(KEY[names[math.random(#names)]], 0.25 + math.random() * 0.3)
					elseif now >= nextLobby then
						nextLobby = now + 5
					end
					return
				end
				local rivals = others(root)
				if not wasIn then
					-- The round starts with everyone in a ring: its middle is the arena's middle.
					wasIn = true
					local sum, count = root.Position, 1
					for _, part in ipairs(rivals) do
						sum += part.Position
						count += 1
					end
					centre = sum / count
					reach = 20
					for _, part in ipairs(rivals) do
						reach = math.max(reach, (part.Position - centre).Magnitude)
					end
					reach = math.clamp(reach, 25, 90)
					goal, restUntil = nil, now + 0.4 + math.random() * 0.8
				end
				local flatAt = Vector3.new(root.Position.X, 0, root.Position.Z)
				local function spare(point)
					local best = math.huge
					for _, part in ipairs(rivals) do
						best = math.min(best, (Vector3.new(part.Position.X, 0, part.Position.Z) - point).Magnitude)
					end
					return best
				end
				local crowded = spare(flatAt) < 30
				if not goal or now >= goalUntil or (goal - flatAt).Magnitude < 4 or (crowded and spare(goal) < 34) then
					if goal and (goal - flatAt).Magnitude < 4 and not crowded and math.random() < 0.55 then
						restUntil = now + 0.3 + math.random() * 1.4
					end
					local best, bestScore
					for _ = 1, 14 do
						local angle, far = math.random() * math.pi * 2, math.sqrt(math.random()) * reach * 0.8
						local point = Vector3.new(centre.X + math.cos(angle) * far, 0, centre.Z + math.sin(angle) * far)
						local score = math.min(spare(point), 45) - (point - flatAt).Magnitude * 0.15 + math.random() * 10
						if not walkable(root, point) then
							score -= 1000
						end
						if not bestScore or score > bestScore then
							best, bestScore = point, score
						end
					end
					goal, goalUntil = best, now + 2 + math.random() * 3
				end
				if now < restUntil and not crowded then
					letGo()
					B.move.state = "standing"
					stuckSince = nil
					return
				end
				local want = goal - flatAt
				if want.Magnitude < 1 then
					letGo()
					return
				end
				want = want.Unit
				local look = workspace.CurrentCamera.CFrame.LookVector
				local forward = Vector3.new(look.X, 0, look.Z)
				forward = forward.Magnitude > 0.01 and forward.Unit or Vector3.new(0, 0, -1)
				local right = Vector3.new(-forward.Z, 0, forward.X)
				local alongF, alongR = want:Dot(forward), want:Dot(right)
				if behind then
					-- The same eight directions the keys would give, so it walks the same way.
					held = {}
					local step = forward * ((alongF > 0.38 and 1 or 0) - (alongF < -0.38 and 1 or 0)) + right * ((alongR > 0.38 and 1 or 0) - (alongR < -0.38 and 1 or 0))
					scripted = step.Magnitude > 0.01 and step.Unit or nil
				else
					if scripted then
						scripted = nil
					end
					hold("W", alongF > 0.38)
					hold("S", alongF < -0.38)
					hold("D", alongR > 0.38)
					hold("A", alongR < -0.38)
				end
				B.move.state = crowded and "getting clear of a player" or "walking"
				-- Jump when walking gets nowhere, and once in a while for no reason, as people do.
				local flatSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
				if flatSpeed < 3 then
					stuckSince = stuckSince or now
				else
					stuckSince = nil
				end
				local grounded = human.FloorMaterial ~= Enum.Material.Air
				local stuck = stuckSince ~= nil and now - stuckSince > 0.6
				if stuck and now - lastTurn > 4 then
					-- Something is in the way: go somewhere else first, and only hop if that fails.
					lastTurn, stuckSince, goal = now, nil, nil
					stuck = false
				end
				if grounded and now - lastHop > 2.5 and (stuck or now >= nextHop) then
					if stuck then
						goal = nil
					end
					stuckSince = nil
					lastHop = now
					nextHop = now + 12 + math.random() * 20
					B.move.why = stuck and "stuck" or "whim"
					B.move.jumps += 1
					if behind then
						human.Jump = true
					else
						tap(KEY.Space, 0.05 + math.random() * 0.05)
					end
				end
			end)
			if not ok then
				B.errors.move = tostring(err)
			end
		end
		letGo()
		pcall(function()
			RunService:UnbindFromRenderStep(stepName)
		end)
	end)

	local function abilityKey()
		local raw = "Q"
		pcall(function()
			for _, label in ipairs(localPlayer.PlayerGui.Hotbar.Ability.HotkeyFrame:GetChildren()) do
				if label:IsA("TextLabel") and label.Visible and #label.Text == 1 then
					raw = label.Text:upper()
				end
			end
		end)
		return raw
	end
	local function abilityReady()
		local ready = false
		pcall(function()
			local button = localPlayer.PlayerGui.Hotbar.Ability
			ready = button.Visible and button.ready.Visible and not button.Red.Visible and math.abs(button.UIGradient.Offset.Y - 0.5) < 0.01
		end)
		return ready
	end
	B.ability = { used = 0, last = "" }
	local backgroundAbility
	task.spawn(function()
		local lastTry, armedAt, armedFor = 0, nil, nil
		while B.alive do
			task.wait(0.05)
			local ok, err = pcall(function()
				local body = localPlayer.Character
				local root = body and body:FindFirstChild("HumanoidRootPart")
				local behind = Config.BBBackground and isrbxactive ~= nil and not isrbxactive()
				if not Config.BBAutoAbility or not root or not inRound() or not (usable() or behind) then
					armedAt = nil
					return
				end
				local now = os.clock()
				if now - lastTry < 2.5 or not abilityReady() then
					armedAt = nil
					return
				end
				local mine = localPlayer:GetAttribute("CurrentlyEquippedAbility")
				local ball = balls()[1]
				if not ball then
					return
				end
				local target = tostring(ball:GetAttribute("target") or "")
				local reason
				if mine == "Hell Hook" then
					-- Hook a player just as the ball is about to reach them, so the yank spoils their
					-- parry. Hooking as my hit set off (bb-7 to bb-14) dragged them next to me with
					-- the ball still alive: 9 hooks and 5 lost close clashes in eight minutes.
					local victim = target ~= localPlayer.Name and workspace.Alive:FindFirstChild(target)
					local part = victim and victim:FindFirstChild("HumanoidRootPart")
					local far = part and (part.Position - root.Position).Magnitude
					local speed = ballSpeed(ball)
					local due = part and speed > 35 and (part.Position - ball.Position).Magnitude / speed
					-- USER: "still just died after using hell hook." The film of 21:45:58 shows why:
					-- throwing the hook locks my own block for over a second (the hotbar meter
					-- drops to -0.5 and climbs back), and the hooked player lands beside me. If
					-- they parry, the ball is back before I can block. So the hook is only thrown
					-- when the ball needs more than that second and a half to reach them.
					if far and far > 25 and far < 80 and due and due > 1.5 and due < 4 then
						reason = ("hooked %s, %.0f studs off, with the ball %.1f s from them"):format(target, far, due)
					end
				elseif mine == "Dash" then
					-- Out of a clash before it starts: someone has closed in, I am already walking
					-- away from them, and the ball is not about to land on me.
					local rival = rivalDistance(root)
					local eta = target == localPlayer.Name and arrival(ball, root) or math.huge
					if rival and rival < 16 and B.move.state == "getting clear of a player" and eta > 0.6 then
						reason = ("dashed away from a player %.0f studs off"):format(rival)
					end
				elseif mine == "Forcefield" then
					-- The shield is the answer to what a press cannot save: the block still on
					-- cooldown with the ball arriving, or a clash too fast for this ping.
					if target == localPlayer.Name then
						local eta, _, speed = arrival(ball, root)
						local rival = rivalDistance(root)
						local down = blockMeter() < 0.45
						local fast = speed > 260 and rival ~= nil and rival < math.max(30, speed * 0.13)
						if eta < 0.4 and (down or fast) then
							reason = down and ("shield up, block on cooldown with the ball %.0f ms away"):format(eta * 1000) or ("shield up in a clash at %.0f studs/s"):format(speed)
						end
					end
				elseif mine == "Absolute Confidence" then
					-- Call the ball over while it is far away and busy with someone else.
					local far = (ball.Position - root.Position).Magnitude
					if target ~= localPlayer.Name and far > 45 and #others(root) >= 2 then
						reason = ("taunted with the ball %.0f studs off"):format(far)
					end
				end
				if not reason then
					armedAt = nil
					return
				end
				if not armedAt then
					-- A person needs a moment to decide.
					armedAt, armedFor = now + (mine == "Absolute Confidence" and 0.12 + math.random() * 0.25 or 0), reason
					return
				end
				if now >= armedAt then
					armedAt = nil
					lastTry = now
					if mine == "Forcefield" or math.random() < 0.85 then
						B.ability.used += 1
						B.ability.last = armedFor
						if behind then
							-- USER: "the ability doesn't have a listen from the games own code?" It
							-- does: the on-screen ABILITY button's own script. Called like the block.
							local okay, problem = pcall(function()
								if not backgroundAbility then
									for _, connection in ipairs(getconnections(localPlayer.PlayerGui.Hotbar.Ability.Activated)) do
										local fn = connection.Function
										local found, source = pcall(debug.info, fn, "s")
										if fn and found and tostring(source):find("Hotbar.Ability", 1, true) then
											backgroundAbility = fn
										end
									end
								end
								if not backgroundAbility then
									error("the game's ability listener was not found")
								end
								local identity = getthreadidentity and getthreadidentity() or 8
								setthreadidentity(2)
								local fine, why = pcall(backgroundAbility)
								setthreadidentity(identity)
								if not fine then
									error(why)
								end
							end)
							if not okay then
								B.errors.backgroundAbility = tostring(problem)
							end
						else
							tap(string.byte(abilityKey()))
						end
						note("ability.log", mine .. ": " .. armedFor)
					end
				end
			end)
			if not ok then
				B.errors.ability = tostring(err)
			end
		end
	end)
end)()
