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
		local focused = (not isrbxactive) or isrbxactive()
		if Config.BBInput == "Keyboard" and keypress and keyrelease and focused then
			local code = string.byte(name)
			task.spawn(function()
				keypress(code)
				task.wait(hold)
				keyrelease(code)
			end)
		elseif Config.BBInput ~= "Keyboard" or Config.BBFallback then
			local ok, key = pcall(function()
				return Enum.KeyCode[name]
			end)
			key = ok and key or Enum.KeyCode.F
			local virtual = game:GetService("VirtualInputManager")
			task.spawn(function()
				virtual:SendKeyEvent(true, key, false, game)
				task.wait(hold)
				virtual:SendKeyEvent(false, key, false, game)
			end)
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
	local function ballSpeed(ball)
		local drive = ball:FindFirstChild("zoomies")
		local speed = drive and drive:IsA("LinearVelocity") and drive.VectorVelocity.Magnitude or 0
		return math.max(speed, ball.AssemblyLinearVelocity.Magnitude)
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
					local speed = ballSpeed(ball)
					local away = math.max((ball.Position - root.Position).Magnitude - 2.5, 0)
					local eta = speed > 1 and away / speed or math.huge
					B.parry.eta = eta
					-- Clash: someone right beside me is hitting it straight back. No single
					-- well-timed press survives that, so the key is hammered, as players do.
					if Config.BBSpam and rival ~= nil and rival <= Config.BBSpamRange and speed > 40 and away <= Config.BBSpamRange + 10 then
						B.parry.clash = true
						state.pressed = true
						hammer(now)
					elseif eta <= state.lead + lag and (not state.pressed or now - lastPress > 0.6) then
						state.pressed = true
						lastPress = now
						B.parry.pressed += 1
						B.parry.last = ("%.0f studs away at %.0f studs/s, %.0f ms before it arrived (ping %.0f ms)"):format(away, speed, eta * 1000, lag * 1000)
						press()
					end
				end
			end
		end)
		if not ok then
			B.errors.parry = tostring(err)
		end
	end))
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
