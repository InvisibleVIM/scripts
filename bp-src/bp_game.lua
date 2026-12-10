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
	-- USER (bp-7/8): "allow me add a keybind for the aimbot. default it to E" ... "when i'm
	-- holding e it should aimbot the person". Holding the key aims exactly as holding a mouse
	-- button does; it can be changed or cleared (Backspace) on the Home page.
	if Config.BPAimKey == nil then
		Config.BPAimKey = "E"
	end
	local function aimKeyDown()
		local name = Config.BPAimKey
		if not name or name == "None" or UI.capturing then
			return false
		end
		local ok, code = pcall(function()
			return Enum.KeyCode[name]
		end)
		return ok and code ~= nil and UserInputService:IsKeyDown(code)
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
		-- Every character is left out, not only the target: each one carries a big invisible
		-- Hitbox (4.5 x 6.5 x 2.5 and up), and a team mate standing anywhere near the line made
		-- a perfectly open enemy count as "behind cover" (bp-1 to bp-5).
		local skip = { body, camera }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(skip, player.Character)
			end
		end
		local debris = workspace:FindFirstChild("__DEBRIS")
		if debris then
			table.insert(skip, debris)
		end
		params.FilterDescendantsInstances = skip
		local from = camera.CFrame.Position
		return workspace:Raycast(from, point - from, params) == nil
	end

	-- bp-9, USER: "it's aiming at the wrong spots to hit them". Found by recording my own
	-- shots and then reading the game's own code (First Person Controller + "6 | Projectiles"):
	--   * the paintball does NOT leave the camera along the crosshair. It leaves the gun's
	--     barrel (about 8 studs from the camera) and flies toward the point where the
	--     screen-centre ray first hits the MAP (players are ignored; 2,500 studs if nothing);
	--   * its speed is exactly the equipped gun's `velocity` (High Tech Sniper 925), and my
	--     own measuring had read that gun as 379 and 774, which doubled the lead and the drop;
	--   * flight: forward v*cos(pitch)*t, up v*sin(pitch)*t - 23.1*t^2 (gravity 46.2, as used).
	-- So the crosshair has to be put where the map behind the target lines up with the path
	-- from the barrel, and the speed is taken from the game.
	-- ── bp-12, USER: "add an auto sprint. also make it so that holding right click (m2)
	-- doesn't use the scope on any gun." ──
	-- No scope: the game's own right-click handler reads the gun's `zoomAmount` at the moment
	-- of the press (field of view 55 / zoomAmount, and the scope picture when it is 2 or more).
	-- Each gun's zoomAmount is answered through a metatable instead: while the right button is
	-- down (and Q is not) it reads 55/80, which leaves the view exactly as it was; Q still
	-- scopes as before. Everything is put back when the script unloads.
	local zoomOf = {}
	local function noScope(guns)
		for _, gun in pairs(guns) do
			if type(gun) == "table" and rawget(gun, "zoomAmount") ~= nil and not zoomOf[gun] and not table.isfrozen(gun) and getrawmetatable(gun) == nil then
				zoomOf[gun] = rawget(gun, "zoomAmount")
				rawset(gun, "zoomAmount", nil)
				setmetatable(gun, {
					__index = function(_, key)
						if key ~= "zoomAmount" then
							return nil
						end
						if Config.BPNoScope and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and not UserInputService:IsKeyDown(Enum.KeyCode.Q) then
							return 55 / 80
						end
						return zoomOf[gun]
					end,
				})
			end
		end
	end
	table.insert(B.connections, {
		Disconnect = function()
			for gun, zoom in pairs(zoomOf) do
				pcall(setmetatable, gun, nil)
				pcall(rawset, gun, "zoomAmount", zoom)
			end
			zoomOf = {}
		end,
	})
	-- Auto sprint: the game's own Shift binding is pressed for you whenever you are moving
	-- and not shooting (shooting stops a sprint in this game, so it is pressed again after).
	B.sprint = { on = false, presses = 0 }
	task.spawn(function()
		local VirtualInput = game:GetService("VirtualInputManager")
		local pressed, firedAt = false, 0
		local function key(down)
			pcall(function()
				VirtualInput:SendKeyEvent(down, Enum.KeyCode.LeftShift, false, game)
			end)
		end
		while B.alive do
			if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				firedAt = os.clock()
			end
			local body = localPlayer.Character
			local human = body and body:FindFirstChildOfClass("Humanoid")
			local moving = human and human.Health > 0 and (human.MoveDirection.Magnitude > 0.1 or UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.D))
			local focused = (not isrbxactive) or isrbxactive()
			local want = Config.BPSprint and moving and focused and not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen and os.clock() - firedAt > 0.35
			if want and not B.sprint.on then
				-- Let go first: the game only starts a sprint on a fresh press.
				if pressed then
					key(false)
					task.wait(0.03)
				end
				key(true)
				pressed = true
				B.sprint.presses += 1
				task.wait(0.25)
			elseif not want and pressed then
				key(false)
				pressed = false
			end
			task.wait(0.1)
		end
		if pressed then
			key(false)
		end
	end)
	B.aim.barrel = Vector3.new(0.78, -0.66, -8)
	if not Config.BPPingFixed then
		Config.BPPingFixed = true
		Config.BPPing = false
	end
	if Config.BPCentre == nil then
		Config.BPCentre = true
	end
	local barrelSamples = {}
	task.spawn(function()
		local library
		while B.alive do
			pcall(function()
				if not library then
					setthreadidentity(2)
					local ok, found = pcall(require, game:GetService("ReplicatedStorage").Framework.Library)
					setthreadidentity(8)
					library = ok and found or nil
					if library then
						-- Whether the game has me sprinting: it announces every change of top speed.
						setthreadidentity(2)
						pcall(function()
							table.insert(B.connections, library.Signal.Fired("Change Max Walkspeed"):Connect(function(speed)
								B.sprint.speed = tonumber(speed)
								-- Walking is 17 plus the gun's own bonus; anything above that is a sprint.
								B.sprint.on = (tonumber(speed) or 0) - (B.aim.bonus or 0) > 18.5
							end))
							noScope(require(game:GetService("ReplicatedStorage").Framework.Modules["1 | Directory"]).Guns)
						end)
						setthreadidentity(8)
					end
				end
				local id, gun = library.GunCmds.GetEquipped(localPlayer)
				if type(gun) == "table" and tonumber(gun.velocity) then
					if B.aim.gunId ~= id then
						B.aim.gunId = id
						barrelSamples = {}
					end
					B.aim.gun = tostring(gun.displayName or id)
					B.aim.listed = tonumber(gun.velocity)
					B.aim.bonus = tonumber(gun.additionalSpeed) or 0
				end
			end)
			pcall(setthreadidentity, 8)
			task.wait(1)
		end
	end)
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
							local mine = firing and handle ~= nil and (ball.Position - handle.Position).Magnitude < 7
							seen[ball] = { at = now, mine = mine }
							if mine then
								-- Where my paintballs start, as seen from the camera: the gun's barrel.
								table.insert(barrelSamples, camera.CFrame:PointToObjectSpace(ball.Position))
								if #barrelSamples > 21 then
									table.remove(barrelSamples, 1)
								end
								if #barrelSamples >= 3 then
									local function middle(axis)
										local values = {}
										for _, sample in ipairs(barrelSamples) do
											values[#values + 1] = sample[axis]
										end
										table.sort(values)
										return values[math.ceil(#values / 2)]
									end
									local offset = Vector3.new(middle("X"), middle("Y"), middle("Z"))
									if offset.Magnitude < 20 then
										B.aim.barrel = offset
										B.aim.barrelKnown = #barrelSamples
									end
								end
							end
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
	local Stats = game:GetService("Stats")
	local function latency()
		local value = 0.1
		pcall(function()
			value = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() / 1000
		end)
		return math.clamp(value, 0, 0.5)
	end
	local function gunSpeed()
		if Config.BPSpeed > 0 then
			return Config.BPSpeed
		end
		return math.max(B.aim.listed or B.aim.speed, 60)
	end
	B.aim.gunSpeed = gunSpeed
	local mapParams = RaycastParams.new()
	mapParams.FilterType = Enum.RaycastFilterType.Include
	local function solve(camera, part)
		local eye = camera.CFrame.Position
		local from = camera.CFrame:PointToWorldSpace(B.aim.barrel)
		local speed = gunSpeed()
		local velocity = part.AssemblyLinearVelocity
		-- Players jump; following every hop throws the aim up and down. Sideways movement is
		-- led in full, up-and-down only a little.
		velocity = Vector3.new(velocity.X, velocity.Y * 0.25, velocity.Z)
		-- Where I see them is already old (about my ping), and my shot takes the trip back to
		-- count, so they are led by that too, not only by the paintball's flight.
		-- Hits are decided on my own screen (my paintball against where I see them), so no
		-- allowance for ping is needed; with it on, runners were led about 2 studs too far
		-- (measured over real shots, bp-9). Kept as an option, off by default.
		local behind = Config.BPPing and latency() or 0
		-- Every character carries one big invisible Hitbox (4.5 x 6.5 studs, measured) that a
		-- paintball counts against, and one hit is a kill wherever it lands. Its middle is the
		-- spot with the most room for error on every side: a head sits only 1.2 studs under
		-- its top edge. So with "Middle of the hitbox" on, head and body both mean that spot.
		local anchor = part.Position
		if Config.BPCentre and (part.Name == "Head" or part.Name == "UpperTorso" or part.Name == "LowerTorso") then
			local box = part.Parent and part.Parent:FindFirstChild("Hitbox")
			if box and box:IsA("BasePart") then
				anchor = box.Position
			end
		end
		local point = anchor
		local time = 0
		for _ = 1, 3 do
			time = (point - from).Magnitude / speed
			point = anchor + velocity * (time + behind) * (Config.BPLead / 100)
		end
		-- The launch direction from the barrel that carries the paintball through that point.
		local flat = Vector3.new(point.X - from.X, 0, point.Z - from.Z)
		local across, rise = math.max(flat.Magnitude, 0.01), point.Y - from.Y
		local pitch = math.atan2(rise, across)
		for _ = 1, 3 do
			time = across / (speed * math.max(math.cos(pitch), 0.05))
			pitch = math.atan2(rise + 0.5 * DROP * time * time * (Config.BPDrop / 100), across)
		end
		local launch = flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
		-- The game sends the paintball from the barrel toward wherever the crosshair's ray meets
		-- the map. So the crosshair goes on the spot along the launch line that the map ray
		-- actually lands on: start at the target's distance and follow the hit a few times.
		local map = workspace:FindFirstChild("__MAP")
		mapParams.FilterDescendantsInstances = { map }
		local along = (point - from).Magnitude
		local best, bestMiss
		for _ = 1, 4 do
			local spot = from + launch * along
			local ray = (spot - eye).Unit
			local hit = map and workspace:Raycast(eye, ray * 2500, mapParams)
			local landed = hit and hit.Position or (eye + ray * 2500)
			local reach = (landed - from):Dot(launch)
			-- How far off the launch line the paintball would really be sent, as an angle.
			local miss = ((landed - from) - launch * reach).Magnitude / math.max(reach, 1)
			if not bestMiss or miss < bestMiss then
				best, bestMiss = spot, miss
			end
			if miss < 0.0005 then
				break
			end
			along = math.max(reach, 3)
		end
		B.aim.parallax = bestMiss
		return best, time, velocity
	end

	---Head most of the time and the body otherwise; if neither can be hit, a leg or an arm.
	local favourite = setmetatable({}, { __mode = "k" })
	local function partOf(camera, body, keepPart)
		-- Stay on the part already being followed while it can still be hit: hopping between
		-- head and chest as cover comes and goes is what made the aim twitch.
		if keepPart and keepPart.Parent == body and inSight(camera, keepPart.Position, body) then
			return keepPart
		end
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
	local function gadgets(everyones)
		local list = {}
		local things = workspace:FindFirstChild("__THINGS")
		for folderName, label in pairs(GADGETS) do
			local folder = things and things:FindFirstChild(folderName)
			for _, model in ipairs(folder and folder:GetChildren() or {}) do
				local owner = Players:FindFirstChild(model.Name)
				local health = model:FindFirstChild("Health")
				local part = gadgetPart(model)
				local friendly = owner == localPlayer or (owner ~= nil and not enemy(owner))
				if part and (everyones or not friendly) and (not health or health.Value > 0) then
					table.insert(list, { model = model, part = part, label = label, health = health and health.Value or nil, owner = model.Name, friendly = friendly })
				end
			end
		end
		return list
	end
	B.gadgets = gadgets

	---Who to aim at. USER (bp-5): "priority is by who my cursor is closest to when i first
	---start autoclicking or holding rightclick." USER (bp-6): "something feels off ... the
	---priorities and stuff." What was off, as far as I can work out:
	---  * it locked on and never let go, so with an auto clicker running it could sit on a
	---    player behind a wall while an open one stood next to them;
	---  * the ten enemy sentries on the map were treated like players, and are bigger targets
	---    on screen, so they kept winning;
	---  * a team mate anywhere near the line made an open enemy count as hidden.
	---Now: among those that can be hit, the nearest to the cursor, players a little before
	---sentries. It stays on them while they can be hit. Someone behind cover is only aimed at
	---when nobody in the circle can be hit, and is dropped the moment somebody can.
	local lostAt
	local function pick(camera, at, keepBody, keepPart)
		local list = {}
		local function inCircle(position)
			local screen, shown = camera:WorldToViewportPoint(position)
			if not shown or screen.Z <= 0 or screen.Z > Config.BPRange then
				return nil
			end
			local away = (Vector2.new(screen.X, screen.Y) - at).Magnitude
			return away <= Config.BPFov and away or nil
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local body = player.Character
			local human = body and body:FindFirstChildOfClass("Humanoid")
			local root = body and body:FindFirstChild("HumanoidRootPart")
			local away = root and human and human.Health > 0 and enemy(player) and not body:FindFirstChildOfClass("ForceField") and inCircle(root.Position)
			if away then
				local part, hidden = partOf(camera, body, body == keepBody and keepPart or nil)
				if part then
					table.insert(list, { body = body, part = part, hidden = hidden == true, away = away, name = player.Name })
				end
			end
		end
		if Config.BPGadgets then
			for _, item in ipairs(gadgets()) do
				local away = inCircle(item.part.Position)
				if away then
					local hidden = not inSight(camera, item.part.Position, item.model)
					if not hidden or Config.BPThroughWalls then
						-- Players come a little before sentries and drones.
						table.insert(list, { body = item.model, part = item.part, hidden = hidden, away = away * 1.5 + 50, name = item.owner .. "'s " .. item.label:lower() })
					end
				end
			end
		end
		local kept, bestOpen, bestHidden
		for _, entry in ipairs(list) do
			if entry.body == keepBody then
				kept = entry
			end
			if entry.hidden then
				if not bestHidden or entry.away < bestHidden.away then
					bestHidden = entry
				end
			elseif not bestOpen or entry.away < bestOpen.away then
				bestOpen = entry
			end
		end
		local now = os.clock()
		local choice
		if kept and not kept.hidden then
			lostAt = nil
			choice = kept
		elseif kept and kept.hidden then
			-- They ducked behind something. Give them a moment before moving on.
			lostAt = lostAt or now
			if bestOpen and now - lostAt > 0.25 then
				choice = bestOpen
			else
				choice = kept
			end
		else
			choice = bestOpen or bestHidden
		end
		if choice ~= kept then
			lostAt = nil
		end
		if not choice then
			return nil
		end
		return choice.part, choice.body, choice.name, choice.hidden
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
			local held = aimKeyDown() or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) or (Config.BPLeftToo and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))
			-- An auto clicker lets go between clicks, so the hold is remembered for a moment.
			if held then
				heldAt = os.clock()
			end
			if os.clock() - heldAt > 0.3 then
				current, currentBody, lastError = nil, nil, nil
				B.aim.state = "ready (hold the aim key or a mouse button)"
				return
			end
			local now = os.clock()
			-- Choosing costs a few raycasts, so it is done several times a second, not every frame.
			if now >= recheck or not current or not current.Parent then
				recheck = now + 0.08
				local part, owner, ownerName, hidden = pick(camera, at, currentBody, current)
				B.aim.hidden = hidden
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
			local goal, flight, moving = solve(camera, current)
			local screen = camera:WorldToViewportPoint(goal)
			if screen.Z <= 0 then
				return
			end
			local error = Vector2.new(screen.X, screen.Y) - at
			local far = error.Magnitude
			B.aim.state = ("on %s, %s%s (%.2fs flight, gun %.0f studs/s)"):format(B.aim.target, B.aim.part, B.aim.hidden and ", behind cover" or "", flight, gunSpeed())
			B.aim.miss = (B.aim.miss or far) * 0.97 + far * 0.03
			-- Learn the sensitivity: how much of the last movement showed up as less error. Only
			-- from decent-sized movements, and never by much at once, or a target changing
			-- direction gets mistaken for the mouse.
			if lastError and lastMove and lastMove.Magnitude >= 4 then
				local done = (lastError - error):Dot(lastMove.Unit) / lastMove.Magnitude
				if done > 0.1 and done < 15 then
					gain += (math.clamp(done, gain * 0.5, gain * 2) - gain) * 0.08
				end
			end
			B.aim.gain = gain
			lastError, lastMove = error, nil
			-- Keeping up with a moving target: a pull towards where they are always trails a
			-- runner by a fixed distance. So how far the aim point will slide across the screen
			-- in the next frame (from their speed and mine, not from the camera turning) is
			-- added on top, and the pull only has to deal with what is left.
			local mine = body:FindFirstChild("HumanoidRootPart")
			local slide = Vector2.zero
			if mine then
				local nextPoint = goal + (moving - mine.AssemblyLinearVelocity) * frameTime
				local nextScreen = camera:WorldToViewportPoint(nextPoint)
				if nextScreen.Z > 0 then
					slide = Vector2.new(nextScreen.X - screen.X, nextScreen.Y - screen.Y)
					if slide.Magnitude > 40 then
						slide = Vector2.zero
					end
				end
			end
			if far < 1.5 and slide.Magnitude < 0.2 then
				return
			end
			-- A big gap is closed fast (a flick), a small one gently, so it lands without wobble.
			local quick = pace * (far > 80 and 0.55 or (far > 25 and 0.8 or 1.15))
			local share = 1 - math.exp(-math.clamp(frameTime, 0, 0.05) / math.max(quick, 0.008))
			share = math.min(share, 0.7) * Config.BPStrength / 100
			local scale = math.clamp(gain, 0.2, 12)
			local step = (error * share + slide * (Config.BPStrength / 100)) / scale
			local cap = 6000 * frameTime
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
			set.name.Size = 15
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
	-- USER (bp-5): "make the esp better and as highlights around the players and sentries
	-- instead of boxes. make it more easily visible. show my team sentries too. different
	-- color. show sentries and people in different colors."
	local RED = Color3.fromRGB(255, 45, 45)
	local GOLD = Color3.fromRGB(255, 150, 30) -- enemy players
	local WHITE = Color3.fromRGB(80, 235, 130) -- team mates
	local VIOLET = Color3.fromRGB(225, 70, 255) -- enemy sentries and drones
	local CYAN = Color3.fromRGB(40, 205, 255) -- my team's sentries and drones
	-- The glow is a Highlight kept in the executor's own gui container and only pointed at the
	-- character, so nothing is added to the character or the map. Roblox shows 31 at most, so
	-- the nearest ones get them.
	local glowHome = Instance.new("Folder")
	glowHome.Name = "Glow" .. tostring(math.random(100000, 999999))
	glowHome.Parent = (gethui and gethui()) or game:GetService("CoreGui")
	local glows = {}
	local function glowFor(model)
		local glow = glows[model]
		if not glow then
			glow = Instance.new("Highlight")
			glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			glow.FillTransparency = 0.55
			glow.OutlineTransparency = 0
			glow.Adornee = model
			glow.Parent = glowHome
			glows[model] = glow
		end
		return glow
	end
	table.insert(B.connections, RunService.PreRender:Connect(function()
		local ok, err = pcall(function()
			local camera = workspace.CurrentCamera
			local mine = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
			local shown = 0
			local lit = {}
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
					if draw then
						local far = (root.Position - camera.CFrame.Position).Magnitude
						if far <= Config.BPEspRange then
							table.insert(lit, { model = body, far = far, colour = (body == B.aim.body) and RED or (enemy(player) and GOLD or WHITE) })
						end
					end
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
						set.box.Visible = false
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
				for _, item in ipairs(gadgets(true)) do
					if not item.friendly or Config.BPEspTeamGadgets then
						local set = mark(item.model)
						live[item.model] = true
						local colour = item.model == B.aim.body and RED or (item.friendly and CYAN or VIOLET)
						local far = (item.part.Position - camera.CFrame.Position).Magnitude
						if far <= Config.BPEspRange then
							table.insert(lit, { model = item.model, far = far, colour = colour })
						end
						local size = item.model:GetExtentsSize()
						local top, seen = camera:WorldToViewportPoint(item.part.Position + Vector3.new(0, size.Y / 2 + 0.5, 0))
						if not set.name or not seen or top.Z <= 0 or top.Z > Config.BPEspRange then
							hide(set)
						else
							shown += 1
							set.box.Visible = false
							set.bar.Visible = false
							set.name.Visible = Config.BPEspNames
							set.name.Text = (item.friendly and "Team " or "") .. item.label .. (item.health and ("  %d hp"):format(item.health) or "")
							set.name.Color = colour
							set.name.Position = Vector2.new(top.X, top.Y - 15)
						end
					end
				end
			end
			for key in pairs(marks) do
				if typeof(key) == "Instance" and not key:IsA("Player") and not live[key] then
					drop(key)
				end
			end
			-- The glows: nearest first, thirty at most.
			table.sort(lit, function(one, two)
				return one.far < two.far
			end)
			local wanted = {}
			for index, entry in ipairs(lit) do
				if index > 30 or not Config.BPEspGlow then
					break
				end
				wanted[entry.model] = true
				local glow = glowFor(entry.model)
				glow.FillColor = entry.colour
				glow.OutlineColor = entry.colour
				glow.FillTransparency = 1 - Config.BPEspFill / 100
				glow.Enabled = true
			end
			for model, glow in pairs(glows) do
				if not wanted[model] then
					if model.Parent == nil then
						glow:Destroy()
						glows[model] = nil
					else
						glow.Enabled = false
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
		pcall(function()
			glowHome:Destroy()
		end)
	end)
	task.spawn(function()
		while B.alive do
			B.status = "Aim assist: " .. B.aim.state
			task.wait(0.15)
		end
	end)
end)()
