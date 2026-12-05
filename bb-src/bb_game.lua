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
		else
			B.parry.skipped = (B.parry.skipped or 0) + 1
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
	local function arrival(ball, root)
		local offset = root.Position - ball.Position
		local away = math.max(offset.Magnitude - 2.5, 0)
		local velocity = ballVelocity(ball)
		local speed = velocity.Magnitude
		if speed <= 1 or offset.Magnitude < 0.1 then
			return math.huge, away, speed, 0
		end
		local toMe = offset.Unit
		local closing = velocity:Dot(toMe) - root.AssemblyLinearVelocity:Dot(toMe)
		closing = math.max(closing, speed * 0.5)
		return away / closing, away, speed, closing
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
	table.insert(B.connections, RunService.PreRender:Connect(function()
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
			local lag = Config.BBUsePing and ping() or 0
			local rival = rivalDistance(root)
			for _, ball in ipairs(balls()) do
				local state = incoming[ball]
				if ball:GetAttribute("target") ~= localPlayer.Name then
					if state and state.pressed then
						-- It was coming at me, a press went out, and now it is someone else's.
						B.parry.landed += 1
					end
					incoming[ball] = nil
					-- Keep hammering through a clash while the ball is on its way to the player
					-- beside me and about to come straight back.
					if Config.BBSpam and rival and rival <= Config.BBSpamRange and ball:GetAttribute("from") == localPlayer.Name then
						local speed = ballSpeed(ball)
						if speed > 60 and (ball.Position - root.Position).Magnitude <= Config.BBSpamRange and rival / speed < 0.25 then
							B.parry.clash = true
							hammer(now)
						end
					end
				else
					if not state then
						local low, high = math.min(Config.BBLeadMin, Config.BBLeadMax), math.max(Config.BBLeadMin, Config.BBLeadMax)
						state = { lead = (low + math.random() * (high - low)) / 1000, pressed = false }
						incoming[ball] = state
					end
					local eta, away, speed, closing = arrival(ball, root)
					B.parry.eta = eta
					watch.at, watch.eta, watch.away, watch.speed, watch.closing, watch.rival = now, eta, away, speed, closing, rival
					-- Clash: someone right beside me is hitting it straight back. No single
					-- well-timed press survives that, so the key is hammered, as players do.
					-- The hammering only starts once the ball is as close as a timed press would
					-- wait for. Started earlier, the first press swings at nothing, the block goes
					-- on cooldown and the ball arrives while it is still down.
					if Config.BBSpam and rival ~= nil and rival <= Config.BBSpamRange and speed > 40 and eta <= state.lead + lag + 0.03 then
						B.parry.clash = true
						state.pressed = true
						hammer(now)
					elseif eta <= state.lead + lag and (not state.pressed or now - lastPress > 0.6) then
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
end)()
