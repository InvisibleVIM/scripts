-- ── BIG Paintball: aim assist ─────────────────────────────────────────────────────────
-- Moves your own mouse (the executor's mousemoverel, a real mouse movement through Windows)
-- towards an enemy while the right mouse button is held. The camera is never written to and
-- nothing of the game's is hooked or fired. It needs the Roblox window in front.
--
-- Paintballs are slow and they fall. Measured on 238 of them in flight (2026-12-05): they
-- drop at 46.2 studs/s² whatever the gun, and leave at the gun's own speed (172 for the SMG,
-- 235 for the starter, 700 for the Sniper). So the aim goes above the target by the drop over
-- the flight time, and ahead of it by how far it will have moved.
;(function()
	local B = BeyRivals
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local GuiService = game:GetService("GuiService")
	B.aim = { state = "off", target = "", part = "", locks = 0, speed = 235, measured = 0 }
	B.errors = {}
	-- USER (bp-4): "head and torso mainly. 85% should be head." Anyone still on the first
	-- default of 75 is moved up.
	if Config.BPHead == 75 then
		Config.BPHead = 85
	end
	if Config.BPWallCheck ~= nil then
		Config.BPWallCheck = nil
	end
	local DROP = 46.2
	local HEAD, BODY = { "Head" }, { "UpperTorso", "LowerTorso" }
	local LIMBS = { "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftFoot", "RightFoot", "LeftHand", "RightHand" }

	local function aimPoint(camera)
		if UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
			local at = UserInputService:GetMouseLocation()
			return Vector2.new(at.X, at.Y)
		end
		local size = camera.ViewportSize
		return Vector2.new(size.X / 2, size.Y / 2)
	end
	local function enemy(player)
		if player == localPlayer then
			return false
		end
		if Config.BPTeamCheck and player.Team ~= nil and player.Team == localPlayer.Team then
			return false
		end
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local function inSight(camera, point, body)
		local skip = { body, localPlayer.Character, camera }
		local debris = workspace:FindFirstChild("__DEBRIS")
		if debris then
			table.insert(skip, debris)
		end
		params.FilterDescendantsInstances = skip
		local from = camera.CFrame.Position
		return workspace:Raycast(from, point - from, params) == nil
	end

	-- My own paintballs: the ones that appear right in front of the camera. Their speed in the
	-- first moments is the speed of whatever gun is in my hands.
	task.spawn(function()
		local seen = setmetatable({}, { __mode = "k" })
		local recent = {}
		local clickedAt = 0
		while B.alive do
			if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				clickedAt = os.clock()
			end
			pcall(function()
				local folder = workspace.__DEBRIS.Projectiles
				local camera = workspace.CurrentCamera
				local now = os.clock()
				for _, ball in ipairs(folder:GetChildren()) do
					if ball:IsA("BasePart") then
						local note = seen[ball]
						if not note then
							-- Mine only if it appears at my own gun, with Roblox in front, while I am
							-- clicking. Anything else passing close by is someone else's (bp-2 read
							-- 153 studs/s with the window behind, from other players' shots).
							local gun = workspace.__DEBRIS.Guns:FindFirstChild(localPlayer.Name)
							local handle = gun and gun:FindFirstChild("Handle")
							local firing = ((not isrbxactive) or isrbxactive()) and now - clickedAt < 0.25
							seen[ball] = { at = now, mine = firing and handle ~= nil and (ball.Position - handle.Position).Magnitude < 7 }
						elseif note.mine and not note.done then
							-- Timed over a stretch of its flight, not from the moment it appears: the
							-- first frame or two it has not started moving (bp-1 read the starter gun
							-- as 120 studs/s when it is 235).
							if not note.from and now - note.at > 0.05 then
								note.from, note.fromAt = ball.Position, now
							elseif note.from and now - note.fromAt > 0.12 then
								note.done = true
								local speed = (ball.Position - note.from).Magnitude / (now - note.fromAt)
								if speed > 80 and speed < 1500 then
								B.aim.measured += 1
								table.insert(recent, speed)
								if #recent > 9 then
									table.remove(recent, 1)
								end
								local sorted = table.clone(recent)
								table.sort(sorted)
									B.aim.speed = sorted[math.ceil(#sorted / 2)]
								end
							end
						end
					end
				end
			end)
			task.wait()
		end
	end)

	---Where to point so a paintball fired now lands on that part: ahead of it and above it.
	local function solve(camera, part)
		local from = camera.CFrame.Position
		local speed = math.max(Config.BPSpeed > 0 and Config.BPSpeed or B.aim.speed, 60)
		local velocity = part.AssemblyLinearVelocity
		local point = part.Position
		local time = 0
		for _ = 1, 3 do
			time = (point - from).Magnitude / speed
			point = part.Position + velocity * time * (Config.BPLead / 100)
		end
		return point + Vector3.new(0, 0.5 * DROP * time * time * (Config.BPDrop / 100), 0), time
	end

	---Head most of the time and the body otherwise; if neither can be hit, a leg or an arm.
	local favourite = setmetatable({}, { __mode = "k" })
	local function partOf(camera, body)
		local first = favourite[body]
		if first == nil then
			first = math.random(100) <= Config.BPHead
			favourite[body] = first
		end
		local order = first and { HEAD, BODY, LIMBS } or { BODY, HEAD, LIMBS }
		for _, names in ipairs(order) do
			for _, name in ipairs(names) do
				local part = body:FindFirstChild(name)
				if part and part:IsA("BasePart") and inSight(camera, part.Position, body) then
					return part
				end
			end
		end
		-- Nothing of them can be hit. USER (bp-2): "make it do the same for people behind
		-- walls", so the aim still goes to the head or body, ready for when they step out.
		if Config.BPThroughWalls then
			for _, name in ipairs(order[1]) do
				local part = body:FindFirstChild(name)
				if part and part:IsA("BasePart") then
					return part, true
				end
			end
		end
		return nil
	end
	-- Sentries and drones: models in workspace.__THINGS named after the player who owns them,
	-- each with a Health value.
	local GADGETS = { ["Sentries"] = "Sentry", ["Mini Sentries"] = "Mini sentry", ["Armored Sentries"] = "Armored sentry", ["Dark Matter Sentries"] = "Dark matter sentry", ["Drones"] = "Drone" }
	local function gadgetPart(model)
		local hitbox = model:FindFirstChild("Hitbox")
		if hitbox and hitbox:IsA("BasePart") then
			return hitbox
		end
		local top = model:FindFirstChild("Top")
		local part = top and (top:IsA("Model") and top.PrimaryPart or top:FindFirstChildWhichIsA("BasePart", true))
		return part or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	end
	---Every enemy sentry and drone: { model, part, label, health }.
	local function gadgets()
		local list = {}
		local things = workspace:FindFirstChild("__THINGS")
		for folderName, label in pairs(GADGETS) do
			local folder = things and things:FindFirstChild(folderName)
			for _, model in ipairs(folder and folder:GetChildren() or {}) do
				local owner = Players:FindFirstChild(model.Name)
				local health = model:FindFirstChild("Health")
				local part = gadgetPart(model)
				if part and owner ~= localPlayer and (owner == nil or enemy(owner)) and (not health or health.Value > 0) then
					table.insert(list, { model = model, part = part, label = label, health = health and health.Value or nil, owner = model.Name })
				end
			end
		end
		return list
	end
	B.gadgets = gadgets

	---USER (bp-4): "players i can see have priority over players behind walls. players closer
	---to me have priority over players further away. being able to see them is first though."
	---So: everything inside the circle is sorted by can-be-hit first, then by distance from me.
	local function pick(camera, at, keepBody)
		local from = camera.CFrame.Position
		local best
		local function consider(body, part, hidden, name)
			if not part then
				return
			end
			local far = (part.Position - from).Magnitude
			-- Whoever is already being followed is kept unless someone is clearly closer.
			local rank = (hidden and 100000 or 0) + far * (body == keepBody and 0.8 or 1)
			if not best or rank < best.rank then
				best = { rank = rank, part = part, body = body, name = name }
			end
		end
		local function inCircle(position)
			local screen, shown = camera:WorldToViewportPoint(position)
			return shown and screen.Z > 0 and screen.Z <= Config.BPRange and (Vector2.new(screen.X, screen.Y) - at).Magnitude <= Config.BPFov
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local body = player.Character
			local human = body and body:FindFirstChildOfClass("Humanoid")
			local root = body and body:FindFirstChild("HumanoidRootPart")
			if root and human and human.Health > 0 and enemy(player) and not body:FindFirstChildOfClass("ForceField") and inCircle(root.Position) then
				local part, hidden = partOf(camera, body)
				consider(body, part, hidden, player.Name)
			end
		end
		if Config.BPGadgets then
			for _, item in ipairs(gadgets()) do
				if inCircle(item.part.Position) then
					local hidden = not inSight(camera, item.part.Position, item.model)
					if not hidden or Config.BPThroughWalls then
						consider(item.model, item.part, hidden, item.owner .. "'s " .. item.label:lower())
					end
				end
			end
		end
		if not best then
			return nil
		end
		return best.part, best.body, best.name
	end

	local ring
	pcall(function()
		ring = Drawing.new("Circle")
		ring.Thickness = 1
		ring.NumSides = 64
		ring.Filled = false
		ring.Transparency = 0.5
		ring.Color = Color3.fromRGB(242, 179, 61)
		ring.Visible = false
	end)

	-- How far the aim moves on screen for one unit of mouse movement is not known (it depends
	-- on the game's sensitivity and the zoom), so it is learnt from what each movement did.
	local current, currentBody, since, react, pace, carryX, carryY = nil, nil, 0, 0, 0.05, 0, 0
	local gain, lastError, lastMove = 1, nil, nil
	local recheck = 0
	local heldAt = 0
	table.insert(B.connections, RunService.PreRender:Connect(function(frameTime)
		local ok, err = pcall(function()
			local camera = workspace.CurrentCamera
			local at = aimPoint(camera)
			B.aim.body = nil
			if ring then
				ring.Visible = Config.BPAim and Config.BPShowFov
				ring.Radius = Config.BPFov
				ring.Position = at
			end
			local focused = (not isrbxactive) or isrbxactive()
			local body = localPlayer.Character
			local human = body and body:FindFirstChildOfClass("Humanoid")
			if not Config.BPAim or not focused or not human or human.Health <= 0 or UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then
				current, currentBody, lastError = nil, nil, nil
				B.aim.state = Config.BPAim and (focused and "waiting" or "window behind") or "off"
				return
			end
			-- USER (bp-2): "i'm going to just auto click make it so that left click also
			-- aimbots same as right click."
			local held = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) or (Config.BPLeftToo and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))
			-- An auto clicker lets go between clicks, so the hold is remembered for a moment.
			if held then
				heldAt = os.clock()
			end
			if os.clock() - heldAt > 0.3 then
				current, currentBody, lastError = nil, nil, nil
				B.aim.state = "ready (hold a mouse button)"
				return
			end
			local now = os.clock()
			-- Choosing costs a few raycasts, so it is done several times a second, not every frame.
			if now >= recheck or not current or not current.Parent then
				recheck = now + 0.08
				local part, owner, ownerName = pick(camera, at, currentBody)
				if not part then
					current, currentBody, lastError = nil, nil, nil
					B.aim.state = "nobody to hit in the circle"
					return
				end
				if part ~= current then
					local fresh = owner ~= currentBody
					current, currentBody = part, owner
					if fresh then
						since = now
						react = Config.BPReact / 1000 * (0.7 + math.random() * 0.6)
						pace = Config.BPSmooth / 1000 * (0.8 + math.random() * 0.4)
						carryX, carryY = 0, 0
						B.aim.locks += 1
					end
					B.aim.target, B.aim.part = ownerName or owner.Name, part.Name
				end
			end
			if now - since < react then
				B.aim.state = "noticed " .. B.aim.target
				B.aim.body = currentBody
				return
			end
			B.aim.body = currentBody
			local goal, flight = solve(camera, current)
			local screen = camera:WorldToViewportPoint(goal)
			if screen.Z <= 0 then
				return
			end
			local error = Vector2.new(screen.X, screen.Y) - at
			local far = error.Magnitude
			B.aim.state = ("on %s, %s (%.2fs flight, gun %.0f studs/s)"):format(B.aim.target, B.aim.part, flight, Config.BPSpeed > 0 and Config.BPSpeed or B.aim.speed)
			-- Learn the sensitivity: how much of the last movement showed up as less error.
			if lastError and lastMove and lastMove.Magnitude >= 2 then
				local done = (lastError - error):Dot(lastMove.Unit) / lastMove.Magnitude
				if done > 0.05 and done < 20 then
					gain += (done - gain) * 0.15
				end
			end
			lastError, lastMove = error, nil
			if far < 2 then
				return
			end
			local share = 1 - math.exp(-math.clamp(frameTime, 0, 0.05) / math.max(pace, 0.008))
			share *= Config.BPStrength / 100
			local step = error * share / math.clamp(gain, 0.2, 12)
			local cap = 5000 * frameTime
			if step.Magnitude > cap then
				step = step.Unit * cap
			end
			carryX += step.X
			carryY += step.Y
			local moveX = carryX >= 0 and math.floor(carryX) or math.ceil(carryX)
			local moveY = carryY >= 0 and math.floor(carryY) or math.ceil(carryY)
			if moveX ~= 0 or moveY ~= 0 then
				carryX -= moveX
				carryY -= moveY
				lastMove = Vector2.new(moveX, moveY)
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
				if player:IsA("Player") and player.Parent ~= Players then
					drop(player)
				end
			end
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= localPlayer then
					local set = mark(player)
					local body = player.Character
					local root = body and body:FindFirstChild("HumanoidRootPart")
					local human = body and body:FindFirstChildOfClass("Humanoid")
					local draw = Config.BPEsp and root and human and human.Health > 0 and (Config.BPEspMates or enemy(player))
					local top, bottom, seen
					if draw then
						top = camera:WorldToViewportPoint(root.Position + Vector3.new(0, 3, 0))
						bottom, seen = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
						draw = seen and top.Z > 0 and bottom.Z > 0 and bottom.Z <= Config.BPEspRange
					end
					if not draw or not set.box then
						hide(set)
					else
						shown += 1
						local tall = math.abs(bottom.Y - top.Y)
						local wide = tall * 0.55
						local middle = (top.X + bottom.X) / 2
						local colour = (body == B.aim.body) and RED or (enemy(player) and GOLD or WHITE)
						set.box.Visible = Config.BPEspBoxes
						set.box.Color = colour
						set.box.Size = Vector2.new(wide, tall)
						set.box.Position = Vector2.new(middle - wide / 2, math.min(top.Y, bottom.Y))
						local label = Config.BPEspNames and player.Name or ""
						if Config.BPEspDistance and mine then
							label ..= (label ~= "" and "  " or "") .. ("%d"):format((root.Position - mine.Position).Magnitude)
						end
						set.name.Visible = label ~= ""
						set.name.Text = label
						set.name.Color = colour
						set.name.Position = Vector2.new(middle, math.min(top.Y, bottom.Y) - 15)
						local health = math.clamp(human.Health / math.max(human.MaxHealth, 1), 0, 1)
						set.bar.Visible = Config.BPEspHealth
						set.bar.Color = Color3.fromRGB(229, 72, 77):Lerp(Color3.fromRGB(70, 196, 126), health)
						local left = middle - wide / 2 - 4
						local low = math.max(top.Y, bottom.Y)
						set.bar.From = Vector2.new(left, low)
						set.bar.To = Vector2.new(left, low - tall * health)
					end
				end
			end
			-- Sentries and drones.
			local live = {}
			if Config.BPEsp and Config.BPEspGadgets then
				for _, item in ipairs(gadgets()) do
					local set = mark(item.model)
					live[item.model] = true
					local size = item.model:GetExtentsSize()
					local centre = item.part.Position
					local top = camera:WorldToViewportPoint(centre + Vector3.new(0, size.Y / 2, 0))
					local bottom, seen = camera:WorldToViewportPoint(centre - Vector3.new(0, size.Y / 2, 0))
					if not set.box or not seen or top.Z <= 0 or bottom.Z <= 0 or bottom.Z > Config.BPEspRange then
						hide(set)
					else
						shown += 1
						local tall = math.max(math.abs(bottom.Y - top.Y), 6)
						local wide = tall * math.clamp(math.max(size.X, size.Z) / math.max(size.Y, 0.1), 0.5, 2)
						local middle = (top.X + bottom.X) / 2
						local colour = item.model == B.aim.body and RED or GOLD
						set.box.Visible = Config.BPEspBoxes
						set.box.Color = colour
						set.box.Size = Vector2.new(wide, tall)
						set.box.Position = Vector2.new(middle - wide / 2, math.min(top.Y, bottom.Y))
						set.name.Visible = true
						set.name.Text = item.label .. (item.health and ("  %d hp"):format(item.health) or "")
						set.name.Color = colour
						set.name.Position = Vector2.new(middle, math.min(top.Y, bottom.Y) - 15)
						set.bar.Visible = false
					end
				end
			end
			for key in pairs(marks) do
				if typeof(key) == "Instance" and not key:IsA("Player") and not live[key] then
					drop(key)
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
