
-- ── BedWars: game layer ──────────────────────────────────────────────
-- USER 14 Dec 2026 06:21: "look through these and make a handler for the fishing minigame. (Bedwars)"
-- Read from the game's own client code (bw-src/game-decompiles, 14 Dec):
--   * One bar game serves both the Fisherman kit and the winter event's ice fishing:
--     FishingMinigameController:startMinigame mounts FishermanMinigameApp.
--   * The app: a frame "Minigame" holding "Marker" (your bar) and "FishZone" (the fish). Holding the
--     "fishing-click" action (left mouse / R2 / touch, bound at High priority) slides the Marker right in
--     steps of 0.075 of the bar, faster the longer it is held; letting go lets it slide back left.
--     Every 0.4 s the fish jumps somewhere else. While the fish is wholly inside the Marker the progress
--     bar fills (0.006 a frame), otherwise it drains (0.004 x a rarity factor). Full bar = caught; the
--     clock (25 s unless the caller says otherwise) running out = lost.
--   * The game itself then tells the server (PullFishingRod for the kit, IceFishingFishCaught for the event),
--     and walking away from the spot cancels the round (15 studs for ice fishing, 0.5 for the kit).
-- So the handler only plays the bar: it presses and lets go of the left mouse button, as a hand would, so
-- that the Marker stays over the fish. It sends nothing to the server and does not move the character.
-- Ice fishing spots carry a "Catch Fish" prompt (range 10): pressing it when you stand in range is optional.
;(function()
	local B = BeyRivals
	B.VERSION = "bw-113"
	B.errors = B.errors or {}
	local BW = { log = {}, state = { rounds = 0, won = 0, lost = 0, presses = 0, insideFrames = 0, frames = 0 } }
	B.bw = BW
	local players = game:GetService("Players")
	local runService = game:GetService("RunService")
	local inputService = game:GetService("UserInputService")
	local collectionService = game:GetService("CollectionService")
	local virtualInput = game:GetService("VirtualInputManager")
	local me = players.LocalPlayer
	local LOG_FILE = "BedWars/log.txt"

	local function log(text)
		local line = os.date("%H:%M:%S ") .. text
		table.insert(BW.log, line)
		if #BW.log > 80 then
			table.remove(BW.log, 1)
		end
		pcall(function()
			if not isfolder("BedWars") then
				makefolder("BedWars")
			end
			if isfile(LOG_FILE) and #readfile(LOG_FILE) < 300000 then
				appendfile(LOG_FILE, line .. "\n")
			else
				writefile(LOG_FILE, line .. "\n")
			end
		end)
	end
	BW.note = log

	local function supervise(name, loop)
		task.spawn(function()
			while B.alive do
				local ok, problem = pcall(loop)
				if not ok then
					B.errors[name] = tostring(problem)
					log("ERROR " .. name .. ": " .. tostring(problem))
				end
				task.wait(1)
			end
		end)
	end

	-- ── The bar ──
	local Bar = { frame = nil, marker = nil, fish = nil, fill = nil, holding = false, startedAt = 0, lastFill = 0 }
	BW.bar = Bar
	local function setHold(state)
		if Bar.holding == state then
			return
		end
		Bar.holding = state
		local at = inputService:GetMouseLocation()
		virtualInput:SendMouseButtonEvent(at.X, at.Y, 0, state, game, 0)
		if state then
			BW.state.presses += 1
		end
	end
	BW.setHold = setHold
	local function findBar()
		local gui = me:FindFirstChildOfClass("PlayerGui")
		for _, object in ipairs(gui and gui:GetDescendants() or {}) do
			if object.Name == "Minigame" and object:IsA("GuiObject") then
				local marker, fish = object:FindFirstChild("Marker"), object:FindFirstChild("FishZone")
				if marker and fish and marker:IsA("GuiObject") and fish:IsA("GuiObject") then
					local progress = object.Parent and object.Parent:FindFirstChild("ProgressBar")
					local fill = progress and progress:FindFirstChildWhichIsA("Frame")
					return object, marker, fish, fill
				end
			end
		end
	end
	local function endRound()
		setHold(false)
		local won = Bar.lastFill >= 0.985
		BW.state.rounds += 1
		BW.state[won and "won" or "lost"] += 1
		local share = BW.state.frames > 0 and math.floor(100 * BW.state.insideFrames / BW.state.frames + 0.5) or 0
		log(("Fishing round %s after %.1f s (bar at %d%%, fish inside your bar %d%% of the time)"):format(won and "caught" or "not caught", os.clock() - Bar.startedAt, math.floor(Bar.lastFill * 100 + 0.5), share))
		Bar.frame, Bar.marker, Bar.fish, Bar.fill = nil, nil, nil, nil
	end
	table.insert(B.connections, runService.Heartbeat:Connect(function()
		local frame = Bar.frame
		if not frame then
			return
		end
		if not (frame.Parent and frame:IsDescendantOf(me) and Bar.marker.Parent and Bar.fish.Parent) then
			endRound()
			return
		end
		if Bar.fill and Bar.fill.Parent then
			Bar.lastFill = Bar.fill.Size.X.Scale
		end
		if not Config.BwFishPlay then
			setHold(false)
			return
		end
		local marker, fish = Bar.marker, Bar.fish
		local width = math.max(frame.AbsoluteSize.X, 1)
		local markLeft, markWidth = marker.AbsolutePosition.X, marker.AbsoluteSize.X
		local fishLeft, fishWidth = fish.AbsolutePosition.X, fish.AbsoluteSize.X
		local inside = fishLeft >= markLeft and fishLeft + fishWidth <= markLeft + markWidth
		BW.state.frames += 1
		if inside then
			BW.state.insideFrames += 1
		end
		-- Keep the fish a little left of the Marker's middle: the Marker falls back left much more slowly
		-- than it climbs, so room on the right is worth more than room on the left.
		local aim = markLeft + markWidth * (tonumber(Config.BwFishAim) or 40) / 100
		local fishMid = fishLeft + fishWidth / 2
		local slack = width * 0.006
		if fishMid > aim + slack then
			setHold(true)
		elseif fishMid < aim - slack then
			setHold(false)
		end
	end))
	supervise("fishing", function()
		while B.alive do
			if not Bar.frame then
				local frame, marker, fish, fill = findBar()
				if frame then
					Bar.frame, Bar.marker, Bar.fish, Bar.fill = frame, marker, fish, fill
					Bar.startedAt, Bar.lastFill = os.clock(), 0
					BW.state.frames, BW.state.insideFrames = 0, 0
					log("Fishing round started" .. (Config.BwFishPlay and ", playing it." or " (auto play is off)."))
				end
			end
			task.wait(Bar.frame and 0.25 or 0.1)
		end
	end)

	-- ── Ice fishing: press "Catch Fish" when you stand in range of a spot ──
	local lastPrompt = 0
	supervise("catch", function()
		while B.alive do
			task.wait(0.2)
			if Config.BwFishCatch and not Bar.frame and os.clock() - lastPrompt > 1.2 then
				local body = me.Character
				local root = body and body:FindFirstChild("HumanoidRootPart")
				local life = body and body:FindFirstChildOfClass("Humanoid")
				if root and life and life.Health > 0 then
					local best, bestGap
					for _, prompt in ipairs(collectionService:GetTagged("FishingPrompt")) do
						if prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Parent and prompt:IsDescendantOf(workspace) then
							local parent = prompt.Parent
							local at = parent:IsA("BasePart") and parent.Position or (parent:IsA("Model") and parent:GetPivot().Position) or (parent:IsA("Attachment") and parent.WorldPosition) or nil
							local gap = at and (at - root.Position).Magnitude
							if gap and gap <= prompt.MaxActivationDistance - 0.5 and (not bestGap or gap < bestGap) then
								best, bestGap = prompt, gap
							end
						end
					end
					if best then
						lastPrompt = os.clock()
						BW.state.prompts = (BW.state.prompts or 0) + 1
						fireproximityprompt(best)
					end
				end
			end
		end
	end)

	---A round on your own screen only: the game's own bar, started here with a callback of this script's, so
	---nothing is told to the server and nothing is won. For checking the handler.
	function BW.practice(seconds)
		local identity = getthreadidentity and getthreadidentity() or 8
		local ok, problem = pcall(function()
			setthreadidentity(2)
			local knit = require(game:GetService("ReplicatedStorage").rbxts_include.node_modules["@easy-games"].knit.src).KnitClient
			local controller = knit.Controllers.FishingMinigameController
			controller:startMinigame({ id = "ice_fishing_fish", drops = {}, weight = 0.5, fishModel = "fish_iron" }, function(result)
				BW.state.practiceResult = result and (tostring(result.win) .. " in " .. tostring(result.timeElapsed)) or "?"
			end, {
				cancelOnMove = false,
				duration = seconds,
				customUI = { size = UDim2.fromScale(0.3, 0.3), position = UDim2.fromScale(0.5, 0.8), anchorPoint = Vector2.new(0.5, 1) },
			})
		end)
		setthreadidentity(identity)
		if not ok then
			log("Practice round could not start: " .. tostring(problem))
		end
		return ok, problem
	end


	-- ── Lasers (winter event) ──
	-- USER 14 Dec 06:29: "make a handler to jump over them."
	-- From the game's code (lasers-minigame-controller, ReplicatedStorage.TS.minigame.lasers): every laser is a
	-- tagged instance ("lasers-minigame-laser") whose attributes say all there is to know: Origin, Direction
	-- (the way it sweeps), Cross (the way the beam lies), Speed, StartTime, HalfLength. Its middle is at
	-- Origin + Direction * (-86 + (serverTime - StartTime) * Speed), 1.4 studs above Origin, 0.6 thick, and it
	-- is gone at +64. So the moment a beam reaches you is known exactly, long before it does.
	-- The handler presses Space (a real key press) so that you are at the top of your jump as the beam passes
	-- under you: jump height 5.2 at gravity 196.2 = 0.23 s up, and your feet are above the beam from 0.06 s to
	-- 0.40 s after the press. The press goes out earlier by your ping, because the server sees your jump late.
	local Lasers = { lastJump = 0, pending = {} }
	BW.lasers = Lasers
	local LASER_TAG = "lasers-minigame-laser"
	local function readLaser(laser, now)
		local origin, direction, cross = laser:GetAttribute("Origin"), laser:GetAttribute("Direction"), laser:GetAttribute("Cross")
		local speed, started, half = laser:GetAttribute("Speed"), laser:GetAttribute("StartTime"), laser:GetAttribute("HalfLength")
		if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" or typeof(cross) ~= "Vector3" or type(speed) ~= "number" or type(started) ~= "number" or type(half) ~= "number" or speed <= 0 or direction.Magnitude < 0.01 or cross.Magnitude < 0.01 then
			return nil
		end
		return origin, direction.Unit, cross.Unit, speed, half, -86 + (now - started) * speed
	end
	---Follow one jump and learn when the feet are clear of a beam (2.3 studs up) on the way up and down.
	function Lasers.measure(root)
		task.spawn(function()
			local startY, started = root.Position.Y, os.clock()
			local up, down, peak
			peak = 0
			while os.clock() - started < 1.8 and root.Parent do
				runService.Heartbeat:Wait()
				local elapsed, y = os.clock() - started, root.Position.Y - startY
				peak = math.max(peak, y)
				if y >= 2.3 and not up then
					up = elapsed
				elseif up and y < 2.3 and not down then
					down = elapsed
					break
				end
			end
			if up and down and down - up > 0.1 and down < 1.6 then
				local middle = (up + down) / 2
				local old = tonumber(Config.BwJumpMiddle) or 0
				Config.BwJumpMiddle = old > 0 and (old * 0.5 + middle * 0.5) or middle
				Lasers.clearFor = down - up
				log(("Jump measured: clear of a beam from %.2f s to %.2f s after the key (top %.1f studs); middle now %.2f s"):format(up, down, peak, Config.BwJumpMiddle))
			end
		end)
	end
	-- one measuring jump when a lasers round begins, so the first beam is already timed right
	table.insert(B.connections, workspace:GetAttributeChangedSignal("LasersRunning"):Connect(function()
		if workspace:GetAttribute("LasersRunning") == true and Config.BwLaserJump then
			local body = me.Character
			local root = body and body:FindFirstChild("HumanoidRootPart")
			local life = body and body:FindFirstChildOfClass("Humanoid")
			if root and life and life.Health > 0 and life.FloorMaterial ~= Enum.Material.Air and os.clock() - Lasers.lastJump > 1 then
				Lasers.lastJump = os.clock()
				life.Jump = true
				life:ChangeState(Enum.HumanoidStateType.Jumping)
				Lasers.measure(root)
			end
		end
	end))
	-- (bw-5: the Space key sent through VirtualInputManager was dropped more often than not - in the bw-4 run
	-- four of five presses produced no jump and the beams passed at foot height - so the jump is asked of the
	-- Humanoid directly, which is what the key does in the end.)
	local function pressJump(life)
		life.Jump = true
		life:ChangeState(Enum.HumanoidStateType.Jumping)
	end
	table.insert(B.connections, runService.Heartbeat:Connect(function()
		if not Config.BwLaserJump then
			return
		end
		local tagged = collectionService:GetTagged(LASER_TAG)
		if #tagged == 0 then
			return
		end
		local body = me.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		local life = body and body:FindFirstChildOfClass("Humanoid")
		if not (root and life and life.Health > 0) then
			return
		end
		local now = workspace:GetServerTimeNow()
		local height = life.UseJumpPower and (life.JumpPower ^ 2 / (2 * workspace.Gravity)) or life.JumpHeight
		local rise = math.sqrt(2 * math.max(height, 0.1) / workspace.Gravity)
		-- (bw-3: the middle of the time your feet are above the beam is MEASURED on your own jumps and kept;
		-- the arithmetic from JumpHeight is only the first guess. In the first practice run a 30 studs/s beam
		-- passed 6.3 studs under the feet, far more than a 5.2 stud jump allows, so the game's jump is not
		-- the plain one and the sums alone cannot be trusted.)
		local middle = tonumber(Config.BwJumpMiddle) or 0
		if middle <= 0 then
			middle = rise
		end
		-- (bw-6: the server sees your jump late by something between half the ping and the whole of it. 0.7 of
		-- the ping keeps the server's view of you inside the clear part of the jump across that whole range.)
		local lead = middle + me:GetNetworkPing() * 0.7 + (tonumber(Config.BwLaserEarly) or 0) / 1000
		local soonest, soonestLaser, soonestSpeed
		for _, laser in ipairs(tagged) do
			local origin, direction, cross, speed, half, travel = readLaser(laser, now)
			if origin and travel < 64 then
				local offset = root.Position - origin
				if math.abs(offset:Dot(cross)) <= half + 2 then
					local eta = (offset:Dot(direction) - travel) / speed
					-- what really happened when a beam went under: how far above it your feet were
					if Lasers.pending[laser] and eta <= 0 then
						local feet = root.Position.Y - root.Size.Y / 2 - life.HipHeight
						local above = feet - (origin.Y + 1.7)
						Lasers.pending[laser] = nil
						BW.state.laserPassed = (BW.state.laserPassed or 0) + 1
						if above < 0 then
							BW.state.laserLow = (BW.state.laserLow or 0) + 1
						end
						log(("Laser passed (%.0f studs/s): feet %.1f studs %s the beam"):format(speed, math.abs(above), above >= 0 and "above" or "BELOW"))
					end
					if eta > 0 and (not soonest or eta < soonest) then
						soonest, soonestLaser, soonestSpeed = eta, laser, speed
					end
				end
			end
		end
		Lasers.eta = soonest
		-- bw-9 float. USER 14 Dec 06:54: "i just died to the lasers a minute ago. if i'm going to die just have me
		-- float over the lasers and drop down if i'm not over any". (The log of that round, 06:53:25-06:53:56:
		-- 17 jumps for 17 beams, every beam under the feet on this screen, none late - and the server still
		-- counted hits. So what the server sees of a jump cannot be trusted to line up, whatever the lead.)
		-- Floating does not depend on timing: from a little before a beam reaches you until a little after it
		-- has gone, you are held above it; with no beam near, nothing holds you and you drop.
		if Config.BwLaserFloat then
			local ping = me:GetNetworkPing()
			local before, after = (tonumber(Config.BwFloatBefore) or 0.6) + ping, 0.35 + ping
			local floorY
			for _, laser in ipairs(tagged) do
				local origin, direction, cross, speed, half, travel = readLaser(laser, now)
				if origin and travel < 64 + speed * after then
					local offset = root.Position - origin
					if math.abs(offset:Dot(cross)) <= half + 3 then
						local eta = (offset:Dot(direction) - travel) / speed
						if eta <= before and eta >= -after then
							floorY = math.max(floorY or -math.huge, origin.Y)
						end
					end
				end
			end
			if floorY then
				local targetY = floorY + 1.7 + (tonumber(Config.BwFloatHeight) or 4) + life.HipHeight + root.Size.Y / 2
				local velocity = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, math.clamp((targetY - root.Position.Y) * 14, -12, 50), velocity.Z)
				if not Lasers.floating then
					Lasers.floating = true
					BW.state.laserFloats = (BW.state.laserFloats or 0) + 1
				end
			elseif Lasers.floating then
				Lasers.floating = false
			end
			return
		end
		if soonest and soonest <= lead and os.clock() - Lasers.lastJump > 0.3 and life.FloorMaterial ~= Enum.Material.Air then
			Lasers.lastJump = os.clock()
			Lasers.pending[soonestLaser] = true
			BW.state.laserJumps = (BW.state.laserJumps or 0) + 1
			log(("Jump for a %.0f studs/s beam %.2f s away (lead %.2f s = %.2f middle + 0.7 ping)"):format(soonestSpeed, soonest, lead, middle))
			pressJump(life)
			Lasers.measure(root)
		end
	end))
	---A laser on your own screen only (the game draws it from a local tag): for checking the timing. The server
	---knows nothing of it, so it cannot hit you.
	function BW.practiceLaser(speed)
		local body = me.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		local life = body and body:FindFirstChildOfClass("Humanoid")
		if not (root and life) then
			return false
		end
		if life.FloorMaterial == Enum.Material.Air then
			return false
		end
		speed = tonumber(speed) or 30
		local look = workspace.CurrentCamera.CFrame.LookVector
		local direction = Vector3.new(-look.X, 0, -look.Z).Unit
		local floor = root.Position - Vector3.new(0, root.Size.Y / 2 + life.HipHeight, 0)
		local marker = Instance.new("Folder")
		marker.Name = "PotentPracticeLaser"
		marker:SetAttribute("Origin", floor)
		marker:SetAttribute("Direction", direction)
		marker:SetAttribute("Cross", direction:Cross(Vector3.yAxis).Unit)
		marker:SetAttribute("Speed", speed)
		marker:SetAttribute("StartTime", workspace:GetServerTimeNow() - (86 - 45) / speed)
		marker:SetAttribute("HalfLength", 25)
		marker.Parent = workspace
		local was = workspace:GetAttribute("LasersRunning")
		Lasers.lastJump = os.clock() - 0.31 -- (no measuring jump for a practice beam)
		workspace:SetAttribute("LasersRunning", true)
		collectionService:AddTag(marker, LASER_TAG)
		task.delay(45 / speed + 1.5, function()
			collectionService:RemoveTag(marker, LASER_TAG)
			marker:Destroy()
			if #collectionService:GetTagged(LASER_TAG) == 0 then
				workspace:SetAttribute("LasersRunning", was)
			end
		end)
		return true
	end

	-- ── Color Block (winter event) ──
	-- USER 14 Dec 06:29: "esp the color."
	-- The game's client code for this one is empty (color-block-minigame-controller only names itself; the HUD
	-- is a score bar), and the arena only exists while the game is on, so on 14 Dec nothing could be read about
	-- HOW the wanted colour is announced. What is done here, and it is unproven until a round has been seen:
	--   1. the floor is found as the groups of same-looking parts under and around you (by colour, or by name
	--      for textured blocks such as wool_red);
	--   2. the wanted colour is taken from something that appears AFTER the game starts and names exactly one of
	--      those groups: a new on-screen element in that colour or with that colour's word, or a value/attribute;
	--   3. that group's tiles get a see-through box, and a label says which colour and where it was read from.
	-- With no unambiguous match nothing is marked (a wrong mark is worse than none). Every round also writes
	-- what was there to BedWars/colorblock_dump.txt so the rule can be made exact.
	local Color = { on = false, groups = {}, boxes = {}, chosen = nil, source = nil, seenGui = setmetatable({}, { __mode = "k" }) }
	BW.color = Color
	local holder = Instance.new("Folder")
	holder.Name = "PotentColorBlock"
	holder.Parent = (gethui and gethui()) or game:GetService("CoreGui")
	table.insert(B.connections, { Disconnect = function()
		holder:Destroy()
	end })
	local WORDS = { "red", "orange", "yellow", "lime", "green", "cyan", "aqua", "teal", "blue", "purple", "pink", "magenta", "white", "black", "gray", "grey", "brown" }
	local function hex(color)
		return color:ToHex()
	end
	local function clearBoxes()
		for _, box in ipairs(Color.boxes) do
			box:Destroy()
		end
		table.clear(Color.boxes)
	end
	local function scanFloor()
		local body = me.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		local groups = {}
		if not root then
			return groups
		end
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { body }
		for _, part in ipairs(workspace:GetPartBoundsInBox(CFrame.new(root.Position - Vector3.new(0, 6, 0)), Vector3.new(160, 16, 160), params)) do
			if part.Anchored and part.Size.X >= 2 and part.Size.Z >= 2 and part.Transparency < 0.9 and not part:FindFirstAncestorOfClass("Tool") and not (part.Parent and part.Parent:FindFirstChildOfClass("Humanoid")) then
				local word
				local lower = part.Name:lower()
				for _, candidate in ipairs(WORDS) do
					if lower:find(candidate, 1, true) then
						word = candidate
						break
					end
				end
				local key = part.Name .. "|" .. hex(part.Color)
				local group = groups[key]
				if not group then
					group = { key = key, name = part.Name, color = part.Color, word = word, parts = {} }
					groups[key] = group
				end
				table.insert(group.parts, part)
			end
		end
		for key, group in pairs(groups) do
			if #group.parts < 3 then
				groups[key] = nil
			end
		end
		return groups
	end
	local function near(a, b)
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.06
	end
	---Which floor group, if exactly one, does something new on screen point at?
	local function readWanted()
		local gui = me:FindFirstChildOfClass("PlayerGui")
		local votes, sources = {}, {}
		local function vote(group, source)
			votes[group.key] = (votes[group.key] or 0) + 1
			sources[group.key] = source
		end
		for _, object in ipairs(gui and gui:GetDescendants() or {}) do
			if object:IsA("GuiObject") and not Color.seenGui[object] and object.Visible and not object:IsDescendantOf(B.gui) then
				local text = (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text:lower() or nil
				for _, group in pairs(Color.groups) do
					if text and group.word and text:find("%f[%a]" .. group.word .. "%f[%A]") then
						vote(group, 'the words "' .. object.Text:sub(1, 30) .. '"')
					elseif object.BackgroundTransparency < 0.5 and object.AbsoluteSize.X >= 16 and near(object.BackgroundColor3, group.color) and #hex(group.color) > 0 and not near(group.color, Color3.new(1, 1, 1)) and not near(group.color, Color3.new(0, 0, 0)) then
						vote(group, "a new " .. object.ClassName .. " in that colour (" .. object.Name .. ")")
					elseif object:IsA("ImageLabel") and object.ImageTransparency < 0.5 and not near(object.ImageColor3, Color3.new(1, 1, 1)) and near(object.ImageColor3, group.color) then
						vote(group, "a new picture tinted that colour (" .. object.Name .. ")")
					end
				end
			end
		end
		local best, count, kinds = nil, 0, 0
		for key, n in pairs(votes) do
			kinds += 1
			best, count = key, n
		end
		if kinds == 1 then
			return Color.groups[best], sources[best]
		end
	end
	local function dump(tag)
		pcall(function()
			local lines = { "== " .. os.date("%H:%M:%S ") .. tag }
			for _, group in pairs(Color.groups) do
				table.insert(lines, ("floor %s x%d in %s"):format(group.key, #group.parts, group.parts[1]:GetFullName():sub(1, 90)))
			end
			local gui = me:FindFirstChildOfClass("PlayerGui")
			local count = 0
			for _, object in ipairs(gui and gui:GetDescendants() or {}) do
				if object:IsA("GuiObject") and not Color.seenGui[object] and object.Visible and not object:IsDescendantOf(B.gui) and count < 60 then
					count += 1
					table.insert(lines, ("gui %s %s bg=%s/%.1f %s"):format(object.ClassName, object:GetFullName():sub(-80), hex(object.BackgroundColor3), object.BackgroundTransparency, (object:IsA("TextLabel") or object:IsA("TextButton")) and ('"' .. object.Text:sub(1, 50) .. '"') or (object:IsA("ImageLabel") and (object.Image .. " tint=" .. hex(object.ImageColor3)) or "")))
				end
			end
			for name, value in pairs(workspace:GetAttributes()) do
				table.insert(lines, "workspace attr " .. name .. "=" .. tostring(value))
			end
			for name, value in pairs(me:GetAttributes()) do
				table.insert(lines, "player attr " .. name .. "=" .. tostring(value))
			end
			local body = me.Character
			for name, value in pairs(body and body:GetAttributes() or {}) do
				table.insert(lines, "character attr " .. name .. "=" .. tostring(value))
			end
			local tool = body and body:FindFirstChildOfClass("Tool")
			table.insert(lines, "held " .. tostring(tool and tool.Name) .. " hand item " .. tostring(body and body:FindFirstChild("HandInvItem") and body.HandInvItem.Value))
			if not isfolder("BedWars") then
				makefolder("BedWars")
			end
			local path = "BedWars/colorblock_dump.txt"
			local text = table.concat(lines, "\n") .. "\n"
			if isfile(path) and #readfile(path) < 400000 then
				appendfile(path, text)
			else
				writefile(path, text)
			end
		end)
	end
	supervise("colorblock", function()
		local dumps, lastDump = 0, 0
		while B.alive do
			task.wait(0.25)
			local gui = me:FindFirstChildOfClass("PlayerGui")
			local running = (gui ~= nil and gui:FindFirstChild("ColorBlockHud", true) ~= nil) or BW.mini.type == 2
			if running and not Color.on then
				Color.on, Color.chosen, Color.source, dumps = true, nil, nil, 0
				table.clear(Color.seenGui)
				for _, object in ipairs(gui:GetDescendants()) do
					Color.seenGui[object] = true
				end
				log("Color Block started.")
			elseif not running and Color.on then
				Color.on, Color.chosen = false, nil
				clearBoxes()
				log("Color Block ended.")
			end
			if Color.on then
				Color.groups = scanFloor()
				if os.clock() - lastDump > 2.5 and dumps < 12 then
					dumps += 1
					lastDump = os.clock()
					dump("round sample " .. dumps)
				end
				local wanted, source = nil, nil
				if Config.BwColorEsp then
					wanted, source = readWanted()
				end
				local key = wanted and wanted.key or nil
				if key ~= (Color.chosen and Color.chosen.key or nil) then
					clearBoxes()
					Color.chosen, Color.source = wanted, source
					if wanted then
						log(("Color Block: marking %s (%d tiles), read from %s"):format(wanted.word or wanted.name, #wanted.parts, tostring(source)))
						for index, part in ipairs(wanted.parts) do
							if index > 400 then
								break
							end
							local box = Instance.new("BoxHandleAdornment")
							box.Adornee, box.Size = part, part.Size + Vector3.new(0.15, 0.15, 0.15)
							box.Color3, box.Transparency, box.AlwaysOnTop, box.ZIndex = Color3.fromRGB(60, 255, 120), 0.55, true, 4
							box.Parent = holder
							table.insert(Color.boxes, box)
						end
					end
				end
			end
		end
	end)


	-- ── Which winter minigame is on (bw-4) ──
	-- The game's own events, only listened to: MinigameStarted / MinigameEnded carry { minigame = { type } }.
	-- Types (ReplicatedStorage.TS.minigame.minigame-meta): 0 Snowball Dodgeball, 1 Ice Fishing, 2 Color Block,
	-- 3 Fading Platforms, 4 Snowboarding, 5 Lasers, 6 Knockback Arena.
	local Mini = { type = nil, startedAt = 0, names = { [0] = "Snowball Dodgeball", [1] = "Ice Fishing", [2] = "Color Block", [3] = "Fading Platforms", [4] = "Snowboarding", [5] = "Lasers", [6] = "Knockback Arena" } }
	BW.mini = Mini
	local function netEvent(name)
		local ok, found = pcall(function()
			return game:GetService("ReplicatedStorage").rbxts_include.node_modules["@rbxts"].net.out._NetManaged:FindFirstChild(name)
		end)
		return ok and found and found:IsA("RemoteEvent") and found or nil
	end
	local function listen(name, fn)
		local event = netEvent(name)
		if event then
			table.insert(B.connections, event.OnClientEvent:Connect(function(...)
				local ok, problem = pcall(fn, ...)
				if not ok then
					B.errors[name] = tostring(problem)
				end
			end))
		else
			log("The game's " .. name .. " event was not found here.")
		end
		return event ~= nil
	end
	listen("MinigameStarted", function(data)
		local kind = type(data) == "table" and type(data.minigame) == "table" and data.minigame.type or nil
		Mini.type, Mini.startedAt = kind, os.clock()
		Mini.finished, Mini.sentToFinish = nil, nil
		log("Minigame started: " .. tostring(Mini.names[kind] or kind))
	end)
	listen("MinigameEnded", function()
		log("Minigame ended: " .. tostring(Mini.names[Mini.type] or Mini.type))
		Mini.type = nil
	end)

	-- ── Void rescue: Fading Platforms and Color Block (bw-4) ──
	-- USER 14 Dec 06:35: "if i'm about to fall into the void/off the final platforms. teleport me to the nearest
	-- viable platform." and "for the color one add a feature that teleports me to the closest correct color
	-- platform if i'm not on it when the other platforms disappear."
	-- One rule serves both, and needs nothing to be known about how either game is built: while one of them is
	-- on, if you are falling with nothing solid under you, you are put on top of the nearest platform that is
	-- still solid at the height you were last standing at. In Color Block the tiles left solid after the others
	-- go ARE the right colour, so "nearest solid tile" is "nearest correct tile". In Fading Platforms a tile
	-- that has started to fade is passed over when an untouched one is within reach.
	-- This moves the character in one step. BedWars checks movement on the server; a long step may be pulled
	-- back or flagged. The user asked for it knowing that.
	local Rescue = { groundY = nil, fallingSince = nil, last = 0 }
	BW.rescue = Rescue
	local function solid(part, body)
		return part:IsA("BasePart") and part.CanCollide and part.Transparency < 0.6 and part.Anchored and not part:IsDescendantOf(body) and not (part.Parent and part.Parent:FindFirstChildOfClass("Humanoid"))
	end
	local function groundUnder(root, body, depth)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { body }
		local from = root.Position
		for _ = 1, 6 do
			local hit = workspace:Raycast(from, Vector3.new(0, -depth, 0), params)
			if not hit then
				return nil
			end
			if hit.Instance.CanCollide and hit.Instance.Transparency < 0.95 then
				return hit
			end
			-- a see-through or walk-through part: look past it
			local filter = params.FilterDescendantsInstances
			table.insert(filter, hit.Instance)
			params.FilterDescendantsInstances = filter
		end
	end
	---Nearest platform still worth standing on, around the height last stood at.
	function Rescue.find(root, body)
		local level = Rescue.groundY or (root.Position.Y - 3)
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { body }
		local best, bestScore
		for _, part in ipairs(workspace:GetPartBoundsInBox(CFrame.new(root.Position.X, level, root.Position.Z), Vector3.new(260, 14, 260), params)) do
			if solid(part, body) and part.Size.X >= 2.5 and part.Size.Z >= 2.5 then
				local top = part.Position.Y + part.Size.Y / 2
				if math.abs(top - level) <= 6 then
					local gap = (Vector3.new(part.Position.X, 0, part.Position.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
					-- a tile that is already fading counts as 25 studs further away
					local score = gap + (part.Transparency > 0.05 and 25 or 0)
					if not bestScore or score < bestScore then
						best, bestScore = part, score
					end
				end
			end
		end
		return best
	end
	table.insert(B.connections, runService.Heartbeat:Connect(function()
		local kind = Mini.type
		local wanted = (kind == 3 and Config.BwRescueFading) or (kind == 2 and Config.BwRescueColor) or (BW.color.on and Config.BwRescueColor)
		if not wanted then
			Rescue.fallingSince = nil
			return
		end
		local body = me.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		local life = body and body:FindFirstChildOfClass("Humanoid")
		if not (root and life and life.Health > 0) then
			return
		end
		local under = groundUnder(root, body, 9)
		if under then
			if life.FloorMaterial ~= Enum.Material.Air then
				Rescue.groundY = under.Position.Y
			end
			Rescue.fallingSince = nil
			return
		end
		if root.AssemblyLinearVelocity.Y > -6 then
			Rescue.fallingSince = nil
			return
		end
		Rescue.fallingSince = Rescue.fallingSince or os.clock()
		if os.clock() - Rescue.fallingSince < 0.1 or os.clock() - Rescue.last < 0.6 then
			return
		end
		local target = Rescue.find(root, body)
		if not target then
			if os.clock() - (Rescue.warned or 0) > 2 then
				Rescue.warned = os.clock()
				log("Falling with no solid platform within reach to put you on.")
			end
			return
		end
		Rescue.last, Rescue.fallingSince = os.clock(), nil
		local top = target.Position + Vector3.new(0, target.Size.Y / 2 + life.HipHeight + root.Size.Y / 2 + 0.3, 0)
		local moved = (top - root.Position).Magnitude
		local facing = root.CFrame - root.CFrame.Position
		root.AssemblyLinearVelocity = Vector3.zero
		body:PivotTo(CFrame.new(top) * facing)
		BW.state.rescues = (BW.state.rescues or 0) + 1
		log(("Void rescue (%s): put on %s, %.0f studs away%s"):format(tostring(Mini.names[kind] or "Color Block"), target.Name, moved, target.Transparency > 0.05 and " (it is already fading: nothing untouched was nearer)" or ""))
		-- was it kept? (a pull-back by the server shows as being far from there a moment later)
		task.delay(0.5, function()
			if root.Parent then
				local off = (root.Position - top).Magnitude
				if off > 12 then
					log(("...but half a second later you were %.0f studs from there: the move was not kept."):format(off))
					BW.state.rescuesLost = (BW.state.rescuesLost or 0) + 1
				end
			end
		end)
	end))

	-- ── Snowboarding: to the finish once somebody has finished (bw-4) ──
	-- USER 14 Dec 06:35: "after the first team reaches the finish line. teleport me to the finish line."
	-- The game tells every client when a player crosses the line (SnowboardingMinigamePlayerFinishedRace, with
	-- the player; the game puts confetti at that player's position). Where that player is at that moment is the
	-- finish line, so nothing about the course has to be known. On the first such event for somebody else you
	-- are put there, once per race.
	function BW.snowGoal()
		local map = workspace:FindFirstChild("Map")
		for _, piece in ipairs(map and map:GetChildren() or {}) do
			if piece.Name == "SnowboardingLevelPiece_End" then
				local goal = piece:FindFirstChild("GoalTouch", true)
				if goal and goal:IsA("BasePart") then
					return goal
				end
			end
		end
	end
	---Straight into the finish trigger, now. USER 14 Dec 06:45: "teleport me to finish of this now."
	function BW.snowFinishNow()
		local goal = BW.snowGoal()
		local body = me.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		local life = body and body:FindFirstChildOfClass("Humanoid")
		if not (goal and root and life and life.Health > 0) then
			return false, goal and "no character" or "no snowboarding course here"
		end
		local far = (goal.Position - root.Position).Magnitude
		root.AssemblyLinearVelocity = Vector3.zero
		body:PivotTo(CFrame.new(goal.Position) * (root.CFrame - root.CFrame.Position))
		BW.state.finishMoves = (BW.state.finishMoves or 0) + 1
		log(("Snowboarding: moved into the finish trigger, %.0f studs away."):format(far))
		return true
	end
	table.insert(B.connections, inputService.InputBegan:Connect(function(input)
		local key = Config.BwKeySnowFinish
		if type(key) == "string" and key ~= "None" and key ~= "" and input.KeyCode.Name == key and not inputService:GetFocusedTextBox() then
			BW.snowFinishNow()
		end
	end))
	listen("SnowboardingMinigamePlayerFinishedRace", function(data)
		local who = type(data) == "table" and data.player or nil
		if who == me then
			Mini.finished = true
			log("Snowboarding: you crossed the finish line.")
			return
		end
		if not Config.BwSnowFinish or Mini.finished or Mini.sentToFinish or typeof(who) ~= "Instance" then
			return
		end
		local theirs = who.Character and (who.Character.PrimaryPart or who.Character:FindFirstChild("HumanoidRootPart"))
		local body = me.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		local life = body and body:FindFirstChildOfClass("Humanoid")
		if not (theirs and root and life and life.Health > 0) then
			return
		end
		Mini.sentToFinish = true
		local wait = tonumber(Config.BwSnowDelay) or 0
		local spot = theirs.Position
		-- (bw-7: the course's last piece, SnowboardingLevelPiece_End, holds the finish trigger itself, a part
		-- named GoalTouch. Seen 14 Dec 06:45: a move into it counted as finishing at once.)
		local goal = BW.snowGoal()
		if goal then
			spot = goal.Position - Vector3.new(0, 2, 0)
		end
		task.delay(wait, function()
			if not (root.Parent and life.Health > 0) or Mini.finished then
				return
			end
			local far = (spot - root.Position).Magnitude
			local facing = root.CFrame - root.CFrame.Position
			root.AssemblyLinearVelocity = Vector3.zero
			body:PivotTo(CFrame.new(spot + Vector3.new(0, 2, 0)) * facing)
			BW.state.finishMoves = (BW.state.finishMoves or 0) + 1
			log(("Snowboarding: %s finished first; put you at that spot, %.0f studs away."):format(who.Name, far))
			task.delay(1.5, function()
				if root.Parent and not Mini.finished then
					log(("...1.5 s later the game has not counted you as finished (you are %.0f studs from the spot)."):format((root.Position - spot).Magnitude))
				end
			end)
		end)
	end)
	listen("MinigamePlayerEliminated", function(data)
		if type(data) == "table" and data.player == me then
			log("You were eliminated from " .. tostring(Mini.names[Mini.type] or "the minigame") .. ".")
		end
	end)

	-- ── Third person (bw-8) ──
	-- USER 14 Dec 06:47: "give me third person." The winter event sets Player.CameraMaxZoomDistance to 0.5 (seen:
	-- CameraMode Classic, max and min zoom both 0.5), which is what forces first person. While the switch is on
	-- the maximum is kept at the chosen distance, and the first time it is pushed out for you.
	local zoomHeld = false
	supervise("thirdperson", function()
		while B.alive do
			task.wait(0.3)
			if Config.BwThirdPerson then
				local far = tonumber(Config.BwZoom) or 40
				if me.CameraMode ~= Enum.CameraMode.Classic then
					me.CameraMode = Enum.CameraMode.Classic
				end
				if me.CameraMaxZoomDistance < far - 0.5 then
					me.CameraMaxZoomDistance = far
					me.CameraMinZoomDistance = math.min(12, far)
					task.wait(0.35)
					me.CameraMinZoomDistance = 0.5
				end
				zoomHeld = true
			elseif zoomHeld then
				zoomHeld = false
			end
		end
	end)

	local wasAlive = true
	task.spawn(function()
		while B.alive do
			task.wait(0.5)
		end
		setHold(false)
	end)
	log("BedWars " .. B.VERSION .. " loaded")
end)()
