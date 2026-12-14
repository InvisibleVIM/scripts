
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
	B.VERSION = "bw-1"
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

	local wasAlive = true
	task.spawn(function()
		while B.alive do
			task.wait(0.5)
		end
		setHold(false)
	end)
	log("BedWars " .. B.VERSION .. " loaded")
end)()
