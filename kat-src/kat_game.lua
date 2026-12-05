-- ── KAT: aim assist ───────────────────────────────────────────────────────────────────
-- All this does is move your own mouse (the executor's mousemoverel, a real mouse movement
-- through Windows) a little each frame towards a body part that is already near where you
-- are aiming. Nothing of the game's is read except where characters are, nothing is hooked
-- or fired, and the camera is never written to. It needs the Roblox window in front.
;(function()
	local B = BeyRivals
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local GuiService = game:GetService("GuiService")
	B.aim = { state = "off", target = "", part = "", locks = 0 }
	B.errors = {}
	-- USER (kat-2): "Make this a toggle. by default it's off. so it does hit players behind
	-- walls." It was a switch already, on by default; anyone who had it saved as on from
	-- kat-1 is moved to off once.
	if not Config.KATWallsMoved then
		Config.KATWallsMoved = true
		Config.KATWallCheck = false
	end
	local PARTS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

	---Where I am aiming, in screen pixels: the cursor, or the middle when the mouse is locked.
	local function aimPoint(camera)
		if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
			local size = camera.ViewportSize
			return Vector2.new(size.X / 2, size.Y / 2)
		end
		local at = UserInputService:GetMouseLocation()
		return Vector2.new(at.X, at.Y)
	end
	local function enemy(player)
		if player == localPlayer then
			return false
		end
		if Config.KATTeamCheck and player.Team ~= nil and not player.Neutral and player.Team == localPlayer.Team then
			return false
		end
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	---Nothing solid between the camera and that part (other than the two of us).
	local function inSight(camera, part, body)
		local skip = { body, localPlayer.Character, camera }
		for _, name in ipairs({ "Ragdolls", "WorldIgnore", "garbage", "Sprays", "Void" }) do
			local found = workspace:FindFirstChild(name)
			if found then
				table.insert(skip, found)
			end
		end
		params.FilterDescendantsInstances = skip
		local from = camera.CFrame.Position
		return workspace:Raycast(from, part.Position - from, params) == nil
	end
	---The best thing to aim at: the wanted body part of whoever is nearest my aim, inside
	---the circle, alive and in plain sight.
	local function pick(camera, at, keep)
		local best, bestAway, bestBody
		for _, player in ipairs(Players:GetPlayers()) do
			local body = player.Character
			local human = body and body:FindFirstChildOfClass("Humanoid")
			if body and human and human.Health > 0 and enemy(player) then
				local names = Config.KATPart == "Closest part" and PARTS or { Config.KATPart }
				for _, name in ipairs(names) do
					local part = body:FindFirstChild(name)
					if part and part:IsA("BasePart") then
						local screen, shown = camera:WorldToViewportPoint(part.Position)
						if shown and screen.Z > 0 then
							local away = (Vector2.new(screen.X, screen.Y) - at).Magnitude
							-- Stay with the part already being followed unless another is clearly nearer.
							if part == keep then
								away -= 12
							end
							if away <= Config.KATFov and (not bestAway or away < bestAway) and (screen.Z <= Config.KATRange) then
								best, bestAway, bestBody = part, away, body
							end
						end
					end
				end
			end
		end
		if best and Config.KATWallCheck and not inSight(camera, best, bestBody) then
			return nil
		end
		return best, bestBody
	end
	local function wanted()
		if Config.KATWhen == "Always" then
			return true
		end
		return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	end

	-- The circle on screen (an executor overlay, not part of the game).
	local ring
	pcall(function()
		ring = Drawing.new("Circle")
		ring.Thickness = 1
		ring.NumSides = 48
		ring.Filled = false
		ring.Transparency = 0.6
		ring.Color = Color3.fromRGB(242, 179, 61)
		ring.Visible = false
	end)

	-- One target at a time. A person does not snap: they notice (a reaction time), swing most
	-- of the way quickly, settle the last part slowly, and never sit dead centre. So each new
	-- target gets its own reaction delay, its own speed and its own spot on the body part, and
	-- the hand keeps a little wobble.
	local current, since, react, pace, spot, carryX, carryY = nil, 0, 0, 0.1, Vector3.zero, 0, 0
	local wobble = 0
	table.insert(B.connections, RunService.PreRender:Connect(function(frameTime)
		local ok, err = pcall(function()
			local camera = workspace.CurrentCamera
			local at = aimPoint(camera)
			if ring then
				ring.Visible = Config.KATAim and Config.KATShowFov
				ring.Radius = Config.KATFov
				ring.Position = at
			end
			local focused = (not isrbxactive) or isrbxactive()
			local body = localPlayer.Character
			local human = body and body:FindFirstChildOfClass("Humanoid")
			if not Config.KATAim or not focused or not human or human.Health <= 0 or UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then
				current = nil
				B.aim.state = Config.KATAim and (focused and "waiting" or "window behind") or "off"
				return
			end
			if not wanted() then
				current = nil
				B.aim.state = "ready (hold a mouse button)"
				return
			end
			local part, owner = pick(camera, at, current)
			if not part then
				current = nil
				B.aim.state = "nobody in the circle"
				return
			end
			local now = os.clock()
			if part ~= current then
				local switching = current ~= nil
				current, since = part, now
				react = (switching and 0.05 or Config.KATReact / 1000) * (0.75 + math.random() * 0.5)
				pace = Config.KATSmooth / 1000 * (0.8 + math.random() * 0.45)
				local half = part.Size * 0.3
				spot = Vector3.new((math.random() - 0.5) * half.X, (math.random() - 0.5) * half.Y, (math.random() - 0.5) * half.Z)
				carryX, carryY = 0, 0
				B.aim.locks += 1
				B.aim.target, B.aim.part = owner.Name, part.Name
			end
			if now - since < react then
				B.aim.state = "noticed " .. B.aim.target
				return
			end
			local lead = part.AssemblyLinearVelocity * (Config.KATLead / 1000)
			local screen = camera:WorldToViewportPoint(part.CFrame:PointToWorldSpace(spot) + lead)
			local error = Vector2.new(screen.X, screen.Y) - at
			local far = error.Magnitude
			B.aim.state = ("on %s's %s"):format(B.aim.target, B.aim.part:lower())
			-- Close enough: a hand does not keep correcting a couple of pixels.
			if far < 2.5 then
				return
			end
			-- Fraction of the remaining distance covered this frame, from the smoothing time.
			local share = 1 - math.exp(-math.clamp(frameTime, 0, 0.05) / math.max(pace, 0.01))
			share *= Config.KATStrength / 100
			-- Slower for the last few pixels, like settling onto a target.
			if far < 14 then
				share *= 0.45 + 0.55 * (far / 14)
			end
			wobble += frameTime * (7 + math.random() * 5)
			local sway = Vector2.new(math.sin(wobble * 1.3), math.cos(wobble * 0.9)) * math.min(far * 0.04, 1.2)
			local step = error * share + sway * share * 4
			-- Never faster than a quick flick.
			local cap = 2600 * frameTime
			if step.Magnitude > cap then
				step = step.Unit * cap
			end
			-- Whole pixels only; what is left over is carried to the next frame.
			carryX += step.X
			carryY += step.Y
			local moveX = carryX >= 0 and math.floor(carryX) or math.ceil(carryX)
			local moveY = carryY >= 0 and math.floor(carryY) or math.ceil(carryY)
			if moveX ~= 0 or moveY ~= 0 then
				carryX -= moveX
				carryY -= moveY
				mousemoverel(moveX, moveY)
			end
		end)
		if not ok then
			B.errors.aim = tostring(err)
		end
	end))
	task.spawn(function()
		while B.alive do
			task.wait(0.3)
		end
		pcall(function()
			ring:Remove()
		end)
	end)
	-- ── ESP ────────────────────────────────────────────────────────────────────────────
	-- Drawn with the executor's own overlay (Drawing), so nothing is added to the game.
	B.esp = { shown = 0 }
	local marks = {}
	local function mark(player)
		local set = marks[player]
		if set then
			return set
		end
		set = {}
		pcall(function()
			set.box = Drawing.new("Square")
			set.box.Thickness = 1
			set.box.Filled = false
			set.name = Drawing.new("Text")
			set.name.Size = 13
			set.name.Center = true
			set.name.Outline = true
			set.bar = Drawing.new("Line")
			set.bar.Thickness = 2
		end)
		marks[player] = set
		return set
	end
	local function hide(set)
		for _, item in pairs(set) do
			item.Visible = false
		end
	end
	local function drop(player)
		local set = marks[player]
		if set then
			for _, item in pairs(set) do
				pcall(function()
					item:Remove()
				end)
			end
			marks[player] = nil
		end
	end
	local GOLD, RED, WHITE = Color3.fromRGB(242, 179, 61), Color3.fromRGB(229, 72, 77), Color3.fromRGB(233, 238, 240)
	table.insert(B.connections, RunService.PreRender:Connect(function()
		local ok, err = pcall(function()
			local camera = workspace.CurrentCamera
			local mine = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
			local shown = 0
			for player in pairs(marks) do
				if player.Parent ~= Players then
					drop(player)
				end
			end
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= localPlayer then
					local set = mark(player)
					local body = player.Character
					local root = body and body:FindFirstChild("HumanoidRootPart")
					local human = body and body:FindFirstChildOfClass("Humanoid")
					local draw = Config.KATEsp and root and human and human.Health > 0 and (Config.KATEspMates or enemy(player))
					local top, bottom, seen
					if draw then
						top = camera:WorldToViewportPoint(root.Position + Vector3.new(0, 3.1, 0))
						bottom, seen = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3.1, 0))
						draw = seen and top.Z > 0 and bottom.Z > 0 and bottom.Z <= Config.KATEspRange
					end
					if not draw or not set.box then
						hide(set)
					else
						shown += 1
						local tall = math.abs(bottom.Y - top.Y)
						local wide = tall * 0.55
						local middle = (top.X + bottom.X) / 2
						local colour = (B.aim.target == player.Name and B.aim.state:sub(1, 3) == "on ") and RED or (enemy(player) and GOLD or WHITE)
						set.box.Visible = Config.KATEspBoxes
						set.box.Color = colour
						set.box.Size = Vector2.new(wide, tall)
						set.box.Position = Vector2.new(middle - wide / 2, math.min(top.Y, bottom.Y))
						local label = Config.KATEspNames and player.Name or ""
						if Config.KATEspDistance and mine then
							label ..= (label ~= "" and "  " or "") .. ("%d"):format((root.Position - mine.Position).Magnitude)
						end
						set.name.Visible = label ~= ""
						set.name.Text = label
						set.name.Color = colour
						set.name.Position = Vector2.new(middle, math.min(top.Y, bottom.Y) - 15)
						local health = math.clamp(human.Health / math.max(human.MaxHealth, 1), 0, 1)
						set.bar.Visible = Config.KATEspHealth
						set.bar.Color = Color3.fromRGB(229, 72, 77):Lerp(Color3.fromRGB(70, 196, 126), health)
						local left = middle - wide / 2 - 4
						local low = math.max(top.Y, bottom.Y)
						set.bar.From = Vector2.new(left, low)
						set.bar.To = Vector2.new(left, low - tall * health)
					end
				end
			end
			B.esp.shown = shown
		end)
		if not ok then
			B.errors.esp = tostring(err)
		end
	end))
	task.spawn(function()
		while B.alive do
			task.wait(0.3)
		end
		for player in pairs(marks) do
			drop(player)
		end
	end)
	task.spawn(function()
		while B.alive do
			B.status = "Aim assist: " .. B.aim.state
			task.wait(0.15)
		end
	end)
end)()
