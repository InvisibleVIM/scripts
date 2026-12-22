-- Epic Minigames: the game layer. In a function of its own: the main chunk has no registers to spare.
;(function()
	local EM = BeyRivals
	local V = workspace:WaitForChild("WorkspaceVals", 30)
	local RS = game:GetService("ReplicatedStorage")
	local FOLDER = SETTINGS_FOLDER
	EM.errors = {}
	EM.status = "Starting"
	EM.detail = ""
	EM.session = { rounds = 0, survived = 0, out = 0, wins = 0, started = os.time() }
	EM.games = {}
	EM.handlers = {}
	EM.log = {}

	local function supervise(name, loop)
		task.spawn(function()
			while EM.alive do
				local ok, err = pcall(loop)
				pcall(setthreadidentity, 8)
				if not ok then
					EM.errors[name] = tostring(err)
				end
				task.wait(1)
			end
		end)
	end
	EM.supervise = supervise

	---One line in EpicMinigames/log.txt (and the last 60 in memory for the Home page).
	local function log(text)
		local line = os.date("%H:%M:%S ") .. text
		table.insert(EM.log, line)
		if #EM.log > 60 then
			table.remove(EM.log, 1)
		end
		pcall(function()
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			local path = FOLDER .. "/log.txt"
			if isfile(path) and #readfile(path) < 400000 then
				appendfile(path, line .. "\n")
			else
				writefile(path, line .. "\n")
			end
		end)
	end
	EM.say = log

	local function val(name, default)
		local object = V and V:FindFirstChild(name)
		if object and object:IsA("ValueBase") then
			return object.Value
		end
		return default
	end
	local function mine(name, default)
		local object = localPlayer:FindFirstChild(name)
		if object and object:IsA("ValueBase") then
			return object.Value
		end
		return default
	end
	local function misc(name, default)
		local folder = localPlayer:FindFirstChild("Misc")
		local object = folder and folder:FindFirstChild(name)
		if object and object:IsA("ValueBase") then
			return object.Value
		end
		return default
	end
	EM.val, EM.mine, EM.misc = val, mine, misc

	local function character()
		return localPlayer.Character
	end
	local function root()
		local model = character()
		return model and model:FindFirstChild("HumanoidRootPart")
	end
	local function humanoid()
		local model = character()
		return model and model:FindFirstChildOfClass("Humanoid")
	end
	local function flat(v)
		return Vector3.new(v.X, 0, v.Z)
	end

	-- Categories come from the game's own list (ReplicatedStorage.MinigameCategories).
	local Categories = { list = {}, solo = {} }
	pcall(function()
		pcall(setthreadidentity, 2)
		local ok, module = pcall(require, RS:WaitForChild("MinigameCategories", 10))
		pcall(setthreadidentity, 8)
		if ok and type(module) == "table" then
			for category, names in pairs(module.MinigamesList or {}) do
				for _, name in pairs(names) do
					Categories.list[name] = category
				end
			end
			for _, name in pairs(module.SoloGames or {}) do
				Categories.solo[name] = true
			end
		end
	end)
	pcall(setthreadidentity, 8)
	function EM.category(name)
		return Categories.list[name] or "Unknown"
	end

	-- Per-minigame record kept across sessions: how often played, survived and won, and which
	-- brain played it.
	local STATS_FILE = FOLDER .. "/minigames.json"
	pcall(function()
		if isfile(STATS_FILE) then
			local data = httpService:JSONDecode(readfile(STATS_FILE))
			if type(data) == "table" then
				EM.games = data
			end
		end
	end)
	local function saveGames()
		pcall(function()
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			writefile(STATS_FILE, httpService:JSONEncode(EM.games))
		end)
	end

	local function wins()
		local text = tostring(misc("monthlywins", ""))
		return tonumber(text:match(",(%d+)$")) or 0
	end

	----------------------------------------------------------------------------------------------
	-- Recorder. A minigame's map, its local scripts and its tools only exist on this side while
	-- that minigame is being played, so each one is written to EpicMinigames/rec the first time
	-- it comes up. Handlers are written from these files.
	----------------------------------------------------------------------------------------------
	local Recorder = { seen = {} }
	EM.Recorder = Recorder
	local function describe(object, indent, depth, lines, maxKids)
		local counts, shown = {}, 0
		for _, child in ipairs(object:GetChildren()) do
			local key = child.Name .. "|" .. child.ClassName
			counts[key] = (counts[key] or 0) + 1
			if counts[key] <= 3 and shown < maxKids then
				shown += 1
				local extra = ""
				if child:IsA("ValueBase") then
					extra = " = " .. tostring(child.Value):sub(1, 60)
				elseif child:IsA("BasePart") then
					extra = (" pos(%d,%d,%d) size(%d,%d,%d)%s%s%s%s"):format(child.Position.X, child.Position.Y, child.Position.Z, child.Size.X, child.Size.Y, child.Size.Z,
						child.CanCollide and "" or " nc", child.Transparency >= 1 and " inv" or "", child.Anchored and "" or " loose", child:FindFirstChildOfClass("TouchTransmitter") and " TOUCH" or "")
				elseif child:IsA("Model") then
					local ok, cf, size = pcall(child.GetBoundingBox, child)
					if ok then
						extra = (" box pos(%d,%d,%d) size(%d,%d,%d)"):format(cf.Position.X, cf.Position.Y, cf.Position.Z, size.X, size.Y, size.Z)
					end
				end
				table.insert(lines, indent .. child.Name .. " <" .. child.ClassName .. ">" .. extra .. (#child:GetChildren() > 0 and " (" .. #child:GetChildren() .. ")" or ""))
				if depth > 0 and not child:IsA("Humanoid") then
					describe(child, indent .. "  ", depth - 1, lines, maxKids)
				end
			end
		end
		for key, count in pairs(counts) do
			if count > 3 then
				table.insert(lines, indent .. "  [x" .. count .. "] " .. key)
			end
		end
	end
	---Code that runs on this side and can be read: local scripts, modules, and plain Scripts set
	---to run on the client (Fishing Frenzy, Hurdle Hurry and Juggernaut are written that way,
	---which is why their code was missed at first).
	local function clientCode(object)
		if object:IsA("LocalScript") or object:IsA("ModuleScript") then
			return true
		end
		if object:IsA("Script") then
			local ok, context = pcall(function()
				return object.RunContext
			end)
			return ok and context == Enum.RunContext.Client
		end
		return false
	end
	local function safeName(text)
		return (tostring(text):gsub("[^%w]", "_"))
	end
	function Recorder.snapshot(model, name, tag)
		local folder = FOLDER .. "/rec"
		local mapName = model:FindFirstChild("mapn") and tostring(model.mapn.Value) or ""
		local key = safeName(name) .. "__" .. safeName(mapName) .. "__" .. tag
		if Recorder.seen[key] then
			return
		end
		Recorder.seen[key] = true
		if not isfolder(FOLDER) then
			makefolder(FOLDER)
		end
		if not isfolder(folder) then
			makefolder(folder)
		end
		if isfile(folder .. "/" .. key .. ".txt") then
			return
		end
		local lines = { "# " .. name .. " map=" .. mapName .. " tag=" .. tag .. " category=" .. EM.category(name) }
		local part = root()
		table.insert(lines, "me: " .. (part and tostring(part.Position) or "?") .. " inround=" .. tostring(mine("inround")) .. " team=" .. tostring(mine("team")) .. " notification=" .. tostring(val("notification")))
		for _, name2 in ipairs({ "teamGame", "respawningame", "num3canwin", "nofloat", "isnotp", "ccam", "controller", "mapname" }) do
			table.insert(lines, "val " .. name2 .. "=" .. tostring(val(name2)))
		end
		describe(model, "", 5, lines, 60)
		table.insert(lines, "## tools")
		for _, tool in ipairs(localPlayer.Backpack:GetChildren()) do
			table.insert(lines, "backpack " .. tool.Name .. " <" .. tool.ClassName .. ">")
		end
		for _, tool in ipairs(character() and character():GetChildren() or {}) do
			if tool:IsA("Tool") then
				table.insert(lines, "holding " .. tool.Name)
			end
		end
		table.insert(lines, "## players in the round")
		for _, player in ipairs(playersService:GetPlayers()) do
			local inRound = player:FindFirstChild("inround")
			local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if inRound and inRound.Value and body then
				table.insert(lines, ("%s pos(%d,%d,%d) team=%s"):format(player.Name == localPlayer.Name and "ME" or "p", body.Position.X, body.Position.Y, body.Position.Z, tostring(player:FindFirstChild("team") and player.team.Value)))
			end
		end
		writefile(folder .. "/" .. key .. ".txt", table.concat(lines, "\n"))
		if tag ~= "start" then
			return
		end
		local count = 0
		local function source(object, label)
			count += 1
			local ok, text = pcall(decompile, object)
			writefile(folder .. "/" .. safeName(name) .. "__src" .. count .. ".lua", "-- " .. label .. "\n" .. (ok and text or "-- could not be read"))
		end
		for _, object in ipairs(model:GetDescendants()) do
			if clientCode(object) then
				source(object, object:GetFullName())
			end
		end
		local gui = localPlayer:FindFirstChild("PlayerGui")
		for _, object in ipairs(gui and gui:GetChildren() or {}) do
			if object:IsA("LocalScript") and object.Name ~= "showguis" then
				source(object, object:GetFullName())
			end
		end
		for _, tool in ipairs(localPlayer.Backpack:GetChildren()) do
			if tool:IsA("Tool") and not Recorder.seen["tool" .. tool.Name] then
				Recorder.seen["tool" .. tool.Name] = true
				for _, object in ipairs(tool:GetDescendants()) do
					if object:IsA("LocalScript") then
						local ok, text = pcall(decompile, object)
						writefile(folder .. "/tool__" .. safeName(tool.Name) .. "__" .. safeName(object.Name) .. ".lua", "-- " .. object:GetFullName() .. "\n" .. (ok and text or "-- could not be read"))
					end
				end
			end
		end
	end

	---Tools and scripts that only turn up part-way through a round (Juggernaut hands out its
	---launcher ten seconds in, after the first snapshot): saved the first time each is seen.
	function Recorder.late(model, name)
		local folder = FOLDER .. "/rec"
		if not isfolder(folder) then
			return
		end
		local function keep(object, label)
			local key = "late|" .. name .. "|" .. label
			if Recorder.seen[key] then
				return
			end
			Recorder.seen[key] = true
			local path = folder .. "/" .. safeName(name) .. "__late__" .. safeName(label) .. ".lua"
			if isfile(path) then
				return
			end
			local ok, text = pcall(decompile, object)
			writefile(path, "-- " .. object:GetFullName() .. "\n" .. (ok and text or "-- could not be read"))
		end
		local function tool(item)
			local key = "latetool|" .. name .. "|" .. item.Name
			if Recorder.seen[key] or Recorder.seen["tool" .. item.Name] then
				return
			end
			Recorder.seen[key] = true
			local lines = { "# tool " .. item.Name .. " in " .. name }
			describe(item, "", 5, lines, 60)
			writefile(folder .. "/" .. safeName(name) .. "__tool__" .. safeName(item.Name) .. ".txt", table.concat(lines, "\n"))
			for _, object in ipairs(item:GetDescendants()) do
				if clientCode(object) then
					keep(object, item.Name .. "_" .. object.Name)
				end
			end
		end
		for _, place in ipairs({ localPlayer:FindFirstChild("Backpack"), character() }) do
			for _, item in ipairs(place and place:GetChildren() or {}) do
				if item:IsA("Tool") then
					tool(item)
				end
			end
		end
		local gui = localPlayer:FindFirstChild("PlayerGui")
		local ours = { Shiftlock = true, QuestMarkers = true, MenuGui = true, FrontGui = true, GameGui = true, SpectateGui = true, ProximityPrompts = true, SoundFX = true }
		for _, object in ipairs(gui and gui:GetChildren() or {}) do
			if clientCode(object) and object.Name ~= "showguis" then
				keep(object, "gui_" .. object.Name)
			elseif not ours[object.Name] and not object:IsA("BillboardGui") then
				-- A screen the minigame put up: its buttons may carry the code.
				for _, inner in ipairs(object:GetDescendants()) do
					if clientCode(inner) then
						keep(inner, "gui_" .. object.Name .. "_" .. inner.Name)
					end
				end
			end
		end
		-- (Some minigames put their script in your character: Hurdle Hurry has none anywhere else.)
		local usual = { GearEquipping = true, itemsLocal = true, Emoting = true, Animate = true, normalcam = true, forwardcam = true, normalforwardcam = true, stubbornforwardcam = true, unfpscam = true }
		for _, object in ipairs(character() and character():GetChildren() or {}) do
			if clientCode(object) and not usual[object.Name] then
				keep(object, "char_" .. object.Name)
			end
		end
		for _, object in ipairs(model:GetDescendants()) do
			if clientCode(object) then
				keep(object, "map_" .. object.Name)
			end
		end
		-- Some minigames keep their client code and parts in ReplicatedStorage.TempMinigameStorage
		-- for the length of the round (Deadly Dogfight's planes come from there).
		local temp = RS:FindFirstChild("TempMinigameStorage")
		if temp then
			if not Recorder.seen["temp|" .. name] and #temp:GetChildren() > 0 then
				Recorder.seen["temp|" .. name] = true
				local lines = { "# TempMinigameStorage during " .. name }
				describe(temp, "", 4, lines, 40)
				writefile(folder .. "/" .. safeName(name) .. "__temp.txt", table.concat(lines, "\n"))
			end
			for _, object in ipairs(temp:GetDescendants()) do
				if clientCode(object) then
					keep(object, "temp_" .. object.Name)
				end
			end
		end
	end

	----------------------------------------------------------------------------------------------
	-- Watching the other players. Every player in the round leaves a trail of where they stood
	-- and where they jumped. The generic brains follow a good player's trail on foot, which
	-- needs no knowledge of the minigame and moves the way a player moves.
	----------------------------------------------------------------------------------------------
	local Trails = { of = {} }
	EM.Trails = Trails
	local function playerAlive(player)
		local inRound = player:FindFirstChild("inround")
		local model = player.Character
		local human = model and model:FindFirstChildOfClass("Humanoid")
		return inRound and inRound.Value and human and human.Health > 0 and model:FindFirstChild("HumanoidRootPart") ~= nil
	end
	Trails.alive = playerAlive
	function Trails.reset()
		Trails.of = {}
	end
	function Trails.step()
		local now = os.clock()
		for _, player in ipairs(playersService:GetPlayers()) do
			if player ~= localPlayer and playerAlive(player) then
				local trail = Trails.of[player]
				if not trail then
					trail = { crumbs = {}, first = player.Character.HumanoidRootPart.Position, born = now }
					Trails.of[player] = trail
				end
				local part = player.Character.HumanoidRootPart
				local human = player.Character:FindFirstChildOfClass("Humanoid")
				local last = trail.crumbs[#trail.crumbs]
				local state = human:GetState()
				local airborne = state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall
				-- (By the speed as well: another player's humanoid state arrives late or not at all.)
				local rising = part.AssemblyLinearVelocity.Y
				local jumped = (airborne and not trail.airborne and rising > 8) or (rising > 30 and (trail.rising or 0) < 20)
				if jumped and now - (trail.jumpedAt or 0) < 0.3 then
					jumped = false
				end
				trail.airborne, trail.rising = airborne, rising
				if jumped then
					trail.jumpedAt = now
					-- The takeoff was where they last stood, not where they are now, part way up.
					if trail.stood and (trail.stood - part.Position).Magnitude < 9 then
						if last and (last.pos - trail.stood).Magnitude < 0.3 then
							last.jump = true
						else
							table.insert(trail.crumbs, { pos = trail.stood, t = now, jump = true })
						end
						jumped = false
						last = trail.crumbs[#trail.crumbs]
					end
				elseif math.abs(rising) < 14 then
					trail.stood = part.Position
				end
				if not last or (part.Position - last.pos).Magnitude > 1.5 or jumped then
					table.insert(trail.crumbs, { pos = part.Position, t = now, jump = jumped or nil })
					if #trail.crumbs > 1500 then
						table.remove(trail.crumbs, 1)
						trail.shift = (trail.shift or 0) + 1
					end
				end
				trail.seen = now
				trail.pos = part.Position
			elseif Trails.of[player] and not Trails.of[player].lost then
				Trails.of[player].lost = now
			end
		end
	end

	----------------------------------------------------------------------------------------------
	-- Moving. Only ever the way a player moves: Humanoid:MoveTo and a jump. This game puts walk
	-- speed, jump power and body movers back by itself and tells the server about some of them,
	-- so none of those are touched.
	----------------------------------------------------------------------------------------------
	local Move = { lastKey = 0 }
	EM.Move = Move
	local KEYS = { Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Space, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right }
	---True while you are steering yourself: the brains stand back for a moment after any movement key.
	function Move.yours()
		if userInputService:GetFocusedTextBox() == nil then
			for _, key in ipairs(KEYS) do
				if userInputService:IsKeyDown(key) then
					Move.lastKey = os.clock()
					break
				end
			end
		end
		return os.clock() - Move.lastKey < 1.2
	end
	---True while the game itself is not letting players move, so nothing here should either.
	---USER 14 Dec 08:36: "it shouldn't move when other people aren't allowed to move. or just in
	---general when the game doesn't actually let you move." A walk asked of the Humanoid still
	---works while the game has only switched the player's CONTROLS off, which is how it would
	---hold everybody at a start line. The signs looked for: movement mode set to Scriptable
	---(the game's own way of taking the keys away), the control module switched off, the
	---character anchored or sat down, or walk speed at zero.
	function Move.held()
		local human, part = humanoid(), root()
		if not (human and part) then
			return true, "no character"
		end
		if localPlayer.DevComputerMovementMode == Enum.DevComputerMovementMode.Scriptable then
			return true, "the game has taken the movement keys away"
		end
		if Move.controls == nil then
			Move.controls = false
			pcall(function()
				local identity = getthreadidentity and getthreadidentity() or 8
				setthreadidentity(2)
				local ok, controls = pcall(function()
					return require(localPlayer.PlayerScripts.PlayerModule):GetControls()
				end)
				setthreadidentity(identity)
				if ok and type(controls) == "table" then
					Move.controls = controls
				end
			end)
		end
		if Move.controls and rawget(Move.controls, "controlsEnabled") == false then
			return true, "the game has switched the controls off"
		end
		if part.Anchored then
			return true, "the game is holding you in place"
		end
		return false
	end
	function Move.to(position)
		local human = humanoid()
		local held, why = Move.held()
		if held then
			if Move.heldWhy ~= why then
				Move.heldWhy = why
				log("Not moving: " .. tostring(why))
			end
			return false
		end
		Move.heldWhy = nil
		if human and human.Health > 0 and not Move.yours() then
			human:MoveTo(position)
			return true
		end
		return false
	end
	---Hold a walking direction (a world vector, nil to let go). The game's own control script
	---tells the humanoid "no input" on every frame, which wipes a Humanoid:Move made from
	---anywhere else, so this one is repeated on every frame right after it (render priority
	---Input + 1). Minigames that read left/right off the humanoid (the horse race, the line)
	---see it as if you were holding the key.
	function Move.steer(direction)
		Move.heldWay = direction
		if not Move.bound then
			Move.bound = true
			-- (A copy of this script that was replaced leaves its own binding behind.)
			pcall(function()
				runService:UnbindFromRenderStep("EpicMinigamesSteer")
			end)
			pcall(function()
				runService:BindToRenderStep("EpicMinigamesSteer", Enum.RenderPriority.Input.Value + 1, function()
					local human = humanoid()
					if Move.heldWay and human and not Move.yours() and not Move.held() then
						human:Move(Move.heldWay, false)
						Move.wasHeld = true
					elseif Move.wasHeld and human and not Move.yours() then
						Move.wasHeld = false
						human:Move(Vector3.zero, false)
					end
				end)
			end)
		end
	end
	function Move.stop()
		local human, part = humanoid(), root()
		if human and part and not Move.yours() then
			human:MoveTo(part.Position)
		end
	end
	---The functions connected to a signal by the game's own scripts. Asked for as the game
	---(identity 2): from the executor's own identity those connections come back with no
	---function at all (em-51: seen live, 141 connections and only three with one), which is
	---why every "call the game's own key listener" quietly fell back to key presses.
	function Move.listeners(signal)
		local list, seen = {}, {}
		local function collect()
			local ok, found = pcall(getconnections, signal)
			for _, connection in ipairs(ok and found or {}) do
				local good, fn = pcall(function()
					return connection.Function
				end)
				if good and type(fn) == "function" and not seen[fn] then
					seen[fn] = true
					table.insert(list, fn)
				end
			end
		end
		if getconnections then
			local before = getthreadidentity and getthreadidentity() or 8
			if setthreadidentity then
				pcall(setthreadidentity, 2)
				collect()
				pcall(setthreadidentity, before)
			end
			collect()
		end
		return list
	end
	---Press a key as real input: any key (keypress() does not get the arrow keys through), and
	---the Roblox window need not be in front.
	local virtualInput
	pcall(function()
		virtualInput = game:GetService("VirtualInputManager")
	end)
	local CODES = { W = 0x57, A = 0x41, S = 0x53, D = 0x44, K = 0x4B, L = 0x4C, Space = 0x20, Up = 0x26, Left = 0x25, Down = 0x28, Right = 0x27 }
	function Move.key(key, hold)
		if virtualInput then
			local ok = pcall(function()
				virtualInput:SendKeyEvent(true, key, false, game)
			end)
			if ok then
				task.delay(hold or 0.04, function()
					pcall(function()
						virtualInput:SendKeyEvent(false, key, false, game)
					end)
				end)
				return true
			end
		end
		local code = CODES[key.Name]
		if code and keypress and keyrelease and (not isrbxactive or isrbxactive()) then
			keypress(code)
			task.delay(hold or 0.04, keyrelease, code)
			return true
		end
		return false
	end
	---Make this humanoid jump now. Humanoid.Jump alone is not enough: the game's control
	---script writes "not jumping" to it on every frame, and a jump asked for after the physics
	---step can be wiped before it is read (em-45: Hurdle Hurry "jumped 50" yet ran into
	---hurdles). Asking for the Jumping state as well takes off at once.
	---
	---USER 22 Dec 02:35: "figured out what instantly kills me ... jumping while i'm already mid
	---jump". The server kills a second takeoff in the air. FloorMaterial still names the floor
	---for a few frames after a takeoff, so it alone let a second jump through (and Humanoid.Jump
	---plus ChangeState were two requests for one jump). Every jump now passes Move.canLeap:
	---standing by floor AND by state, no jump already asked for (yours or mine), and none begun
	---in the last 0.35 s; and only one request is made.
	local GROUND_STATES = { [Enum.HumanoidStateType.Running] = true, [Enum.HumanoidStateType.RunningNoPhysics] = true, [Enum.HumanoidStateType.Landed] = true }
	Move.lastTakeoff = 0
	Move.refused = 0
	---Follow this humanoid's real takeoffs, whoever asked for them.
	function Move.watchJumps(human)
		if Move.watched == human then
			return
		end
		Move.watched = human
		if Move.watchLink then
			Move.watchLink:Disconnect()
		end
		local landed = true
		Move.watchLink = human.StateChanged:Connect(function(_, state)
			local now = os.clock()
			if state == Enum.HumanoidStateType.Jumping then
				if not landed then
					log(("DOUBLE TAKEOFF: a second jump %.2fs after the last with no landing between (last one asked for by %s)"):format(now - Move.lastTakeoff, now - (Move.lastLeap or 0) < 0.5 and "the script" or "you or the game"))
				end
				landed = false
				Move.lastTakeoff = now
			elseif GROUND_STATES[state] or state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Seated or state == Enum.HumanoidStateType.Swimming then
				landed = true
			end
		end)
	end
	function Move.canLeap(human)
		Move.watchJumps(human)
		return human.Health > 0 and human.FloorMaterial ~= Enum.Material.Air and GROUND_STATES[human:GetState()] == true and not human.Jump and os.clock() - math.max(Move.lastTakeoff, Move.lastLeap or 0) >= 0.35
	end
	---True when the jump was asked for; false when it would have been a jump in mid-air.
	function Move.leap(human)
		if not Move.canLeap(human) then
			Move.refused += 1
			return false
		end
		Move.lastLeap = os.clock()
		pcall(human.ChangeState, human, Enum.HumanoidStateType.Jumping)
		return true
	end
	function Move.jump()
		local human = humanoid()
		if human and not Move.yours() and Move.canLeap(human) then
			Move.leap(human)
		end
	end
	do
		local human = humanoid()
		if human then
			Move.watchJumps(human)
		end
	end
	table.insert(BeyRivals.connections, localPlayer.CharacterAdded:Connect(function(character)
		local human = character:WaitForChild("Humanoid", 10)
		if human and BeyRivals.alive then
			Move.watchJumps(human)
		end
	end))
	---Walk to a place by a route the game's own pathfinder works out (round houses and fences,
	---jumping where it says to), a step at a time. Returns true once you are there. Call it over
	---and over; `tag` names the destination so a new one starts a new route.
	local pathService = game:GetService("PathfindingService")
	function Move.path(round, goal, tag, near)
		local part = root()
		if not part then
			return false
		end
		local state = round.route
		local now = os.clock()
		if not state or state.tag ~= tag or state.redo or now - state.at > 6 then
			state = { tag = tag, at = now, index = 2, spot = part.Position, moved = now }
			round.route = state
			local path = pathService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
			local ok = pcall(function()
				path:ComputeAsync(part.Position, goal)
			end)
			if ok and path.Status == Enum.PathStatus.Success then
				state.points = path:GetWaypoints()
			end
			part = root()
			if not part then
				return false
			end
		end
		local point = state.points and state.points[state.index]
		while point and flat(point.Position - part.Position).Magnitude < 3 do
			state.index += 1
			point = state.points[state.index]
		end
		if point then
			Move.to(point.Position)
			if point.Action == Enum.PathWaypointAction.Jump then
				Move.jump()
			end
		else
			Move.to(goal)
		end
		-- Not getting anywhere: hop, and work the route out again from here.
		if (part.Position - state.spot).Magnitude > 2 then
			state.spot, state.moved = part.Position, now
		elseif now - state.moved > 1 then
			Move.jump()
			state.redo = now - state.moved > 2
		end
		return flat(goal - part.Position).Magnitude < (near or 4)
	end
	---Is there something to stand on under this point?
	function Move.ground(position, depth)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ignore = {}
		for _, player in ipairs(playersService:GetPlayers()) do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		params.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -(depth or 14), 0), params)
		return hit and hit.Instance.CanCollide and hit or nil
	end

	----------------------------------------------------------------------------------------------
	-- Brains.
	----------------------------------------------------------------------------------------------
	local Brain = {}
	EM.Brain = Brain

	---Things flying about: parts of the minigame that are moving right now. Used to step aside.
	local function movers(round)
		local now = os.clock()
		if round.moversAt and now - round.moversAt < 0.12 then
			return round.movers
		end
		local list = {}
		local seen = round.partPos or {}
		local nextSeen = {}
		local mePart = root()
		if mePart then
			for _, object in ipairs(round.model:GetDescendants()) do
				if object:IsA("BasePart") and (object.Position - mePart.Position).Magnitude < 70 then
					local before = seen[object]
					local dt = round.moversAt and (now - round.moversAt) or 0
					if before and dt > 0 then
						local velocity = (object.Position - before) / dt
						if velocity.Magnitude > 3 and velocity.Magnitude < 400 then
							table.insert(list, { part = object, pos = object.Position, vel = velocity, size = object.Size.Magnitude / 2 })
						end
					end
					nextSeen[object] = object.Position
				end
			end
		end
		round.partPos, round.moversAt, round.movers = nextSeen, now, list
		return list
	end
	---A step to the side when something is about to pass through where you stand, or nil.
	local function dodge(round)
		local part = root()
		if not part then
			return nil
		end
		local worst, away = 0, nil
		for _, mover in ipairs(movers(round)) do
			for _, ahead in ipairs({ 0.15, 0.35, 0.6 }) do
				local future = mover.pos + mover.vel * ahead
				local gap = flat(future - part.Position).Magnitude - math.min(mover.size, 14)
				if gap < 5 and math.abs(future.Y - part.Position.Y) < math.max(8, mover.size) then
					local threat = (5 - gap) / ahead
					if threat > worst then
						local path = flat(mover.vel)
						local side = path.Magnitude > 0.5 and Vector3.new(-path.Z, 0, path.X).Unit or flat(part.Position - future).Unit
						if side:Dot(flat(part.Position - mover.pos)) < 0 then
							side = -side
						end
						worst, away = threat, side
					end
				end
			end
		end
		if away then
			for _, reach in ipairs({ 9, 6 }) do
				local spot = part.Position + away * reach
				if Move.ground(spot) then
					return spot
				end
			end
		end
		return nil
	end

	local function pickGuide(round, mode)
		local part = root()
		local best, bestScore
		for player, trail in pairs(Trails.of) do
			if playerAlive(player) and trail.pos then
				local score
				if mode == "race" then
					score = (trail.pos - round.origin).Magnitude
				else
					local streak = player:FindFirstChild("streak")
					score = (streak and streak.Value or 0) * 40 - (part and (trail.pos - part.Position).Magnitude or 0)
				end
				if round.guide == player then
					score += mode == "race" and 14 or 60
				end
				if not bestScore or score > bestScore then
					best, bestScore = player, score
				end
			end
		end
		if best ~= round.guide then
			round.guide, round.cursor = best, nil
		end
		return best
	end

	---Racing: run the leader's trail, crumb by crumb, jumping where they jumped.
	function Brain.race(round)
		local stuckAt, stuckPos = os.clock(), nil
		while round.live() do
			local part, human = root(), humanoid()
			local guide = pickGuide(round, "race")
			local trail = guide and Trails.of[guide]
			if part and human and trail and #trail.crumbs > 0 then
				local crumbs = trail.crumbs
				local cursor = round.cursor and (round.cursor - (trail.shift or 0) + (round.shiftAt or 0)) or nil
				if not cursor or cursor < 1 or cursor > #crumbs then
					-- Join the trail at the crumb nearest to you.
					local nearest, distance = #crumbs, math.huge
					for index = 1, #crumbs do
						local d = (crumbs[index].pos - part.Position).Magnitude
						if d <= distance then
							nearest, distance = index, d
						end
					end
					cursor = nearest
				end
				while cursor < #crumbs and flat(crumbs[cursor].pos - part.Position).Magnitude < 3.2 and math.abs(crumbs[cursor].pos.Y - part.Position.Y) < 7 do
					if crumbs[cursor].jump then
						Move.jump()
					end
					cursor += 1
				end
				round.cursor, round.shiftAt = cursor, trail.shift or 0
				local target = crumbs[cursor]
				round.detail = ("following %s, %d steps behind"):format(guide.Name, #crumbs - cursor)
				local aside = dodge(round)
				Move.to(aside or target.pos)
				if target.jump and flat(target.pos - part.Position).Magnitude < 4.5 then
					Move.jump()
				elseif target.pos.Y - part.Position.Y > 2.2 and flat(target.pos - part.Position).Magnitude < 7 then
					Move.jump()
				end
				-- Stuck: jump, then give up on this crumb and rejoin the trail.
				if not stuckPos or (part.Position - stuckPos).Magnitude > 2.5 then
					stuckPos, stuckAt = part.Position, os.clock()
				elseif os.clock() - stuckAt > 0.8 and cursor < #crumbs then
					Move.jump()
					if os.clock() - stuckAt > 3.5 then
						round.cursor = nil
						stuckAt = os.clock()
					end
				end
			else
				round.detail = "waiting for someone to follow"
			end
			task.wait(0.07)
		end
	end

	---Staying alive: stand where a good player stood a moment ago, and step out of the way of
	---anything moving at you.
	function Brain.survive(round)
		while round.live() do
			local part, human = root(), humanoid()
			local guide = pickGuide(round, "survive")
			local trail = guide and Trails.of[guide]
			if part and human then
				local aside = dodge(round)
				if aside then
					round.detail = "stepping aside"
					Move.to(aside)
				elseif trail and #trail.crumbs > 0 then
					local crumbs = trail.crumbs
					local target = crumbs[#crumbs]
					local now = os.clock()
					for index = #crumbs, 1, -1 do
						if now - crumbs[index].t >= 0.35 then
							target = crumbs[index]
							break
						end
					end
					round.detail = "staying with " .. guide.Name
					local gap = flat(target.pos - part.Position)
					if gap.Magnitude > 4 then
						Move.to(target.pos - gap.Unit * 3)
					end
					if (target.jump and gap.Magnitude < 8) or (target.pos.Y - part.Position.Y > 2.5 and gap.Magnitude < 8) then
						Move.jump()
					end
				else
					round.detail = "nobody left to stay with"
				end
			end
			task.wait(0.07)
		end
	end

	----------------------------------------------------------------------------------------------
	-- Handlers written for one minigame each.
	----------------------------------------------------------------------------------------------

	-- Paint to Perfection. The painting to copy is `tpaint` (p1..p16 on the board); your easel is
	-- the model named after your player number, with the same sixteen cells under `paper`. A
	-- click on a cell moves it on to its next colour, and `pwon` goes true when all sixteen
	-- match. Nothing is assumed about the order of the colours: each cell is clicked until it
	-- shows the wanted one. USER: "do this ... this minigame".
	EM.handlers["Paint to Perfection"] = function(round)
		local model = round.model
		local clicks, started = 0, os.clock()
		local tries = {}
		local reported = false
		-- em-140. USER: "add a timer for the last minigame too. similar to the pivot paintings time".
		-- Config.EmPerfectSeconds is how long the whole painting should take. How many clicks it needs is
		-- not known beforehand (a cell is clicked until it shows the wanted colour), so the pace is set
		-- again before every click: the time that is left, over the cells still wrong times the clicks a
		-- cell has needed so far (three to begin with). 0 = as fast as it goes.
		local paintFrom, cellsDone, clicksOnDone = nil, 0, 0
		local wrongBefore, toldPlan = nil, false
		while round.live() do
			local target = model:FindFirstChild("tpaint")
			local easel = model:FindFirstChild(tostring(mine("playernum", 0)))
			local paper = easel and easel:FindFirstChild("paper")
			local allowed = model:FindFirstChild("canpaint")
			local part = root()
			local clicked = false
			if target and paper and part and (not allowed or allowed.Value) then
				local wrong, nextCell, nextDetector = 0, nil, nil
				for index = 1, 16 do
					local cell, want = paper:FindFirstChild("p" .. index), target:FindFirstChild("p" .. index)
					if cell and want and cell.BrickColor ~= want.BrickColor then
						wrong += 1
						local detector = cell:FindFirstChildOfClass("ClickDetector")
						if detector and not nextCell and (tries[cell] or 0) < 40 then
							nextCell, nextDetector = cell, detector
						end
					end
				end
				round.detail = wrong == 0 and "painting matches" or (wrong .. " cells to go")
				if wrong > 0 and not paintFrom then
					paintFrom = os.clock()
				end
				if wrongBefore and wrong < wrongBefore then
					cellsDone += wrongBefore - wrong
					clicksOnDone = clicks
				end
				wrongBefore = wrong
				if wrong == 0 and not reported then
					reported = true
					log(("Paint to Perfection: matched in %.1fs with %d clicks (%.1fs of painting; the time set is %s)"):format(os.clock() - started, clicks, paintFrom and os.clock() - paintFrom or 0, (tonumber(Config.EmPerfectSeconds) or 0) > 0 and (tostring(Config.EmPerfectSeconds) .. " s") or "as fast as it goes"))
				elseif wrong > 0 then
					reported = false
				end
				if nextCell then
					local reach = math.min(nextDetector.MaxActivationDistance, 28)
					local gap = (nextCell.Position - part.Position).Magnitude
					if gap > reach - 2 then
						-- Walk up to the easel first: a click from out of reach does nothing.
						Move.to(nextCell.Position + flat(part.Position - nextCell.Position).Unit * 5)
					elseif fireclickdetector then
						local before = nextCell.BrickColor
						fireclickdetector(nextDetector)
						clicks += 1
						tries[nextCell] = (tries[nextCell] or 0) + 1
						clicked = true
						local waited = 0
						while waited < 0.5 and nextCell.BrickColor == before do
							waited += task.wait()
						end
						local wantSeconds = tonumber(Config.EmPerfectSeconds) or 0
						if wantSeconds > 0 and paintFrom then
							local perCell = cellsDone > 0 and math.max(clicksOnDone / cellsDone, 1) or 3
							local toGo = math.max(wrong * perCell, 1)
							local leftTime = wantSeconds - (os.clock() - paintFrom)
							local pause = math.clamp(leftTime / toGo, 0.05, 4)
							if not toldPlan then
								toldPlan = true
								log(("Paint to Perfection: %d cells to paint, to be done in %d s (first guess one click every %.2fs)"):format(wrong, wantSeconds, pause))
							end
							-- (the wait for the colour to change above is part of the pause)
							local sofar = waited
							while round.live() and sofar < pause do
								sofar += task.wait()
							end
						else
							-- (About eight clicks a second, the pace of someone clicking quickly.)
							task.wait(0.07 + math.random() * 0.07)
						end
					else
						round.detail = "this executor cannot click for you"
					end
				end
			end
			if not clicked then
				task.wait(0.15)
			end
		end
	end

	-- Cake Delivery. You are handed a cake, a tool named after a house number, and the doors are
	-- parts of the minigame with that number written on them (a SurfaceGui label). Walking the
	-- cake into the door with the same number delivers it; `cakecount` suggests more than one
	-- cake a round, so it keeps going for as long as you are holding one. USER: "do this minigame".
	-- em-176. USER 17 Dec 20:31: "esp the correct door in this minigame too": the door with your
	-- cake's number gets an outline you can see through walls and a tag with its number and
	-- distance, whether it is you or the handler doing the walking.
	EM.handlers["Cake Delivery"] = function(round)
		local model = round.model
		local delivered, lastNumber = 0, nil
		local holder = Instance.new("Folder")
		holder.Name = "PotentCakeDoor"
		holder.Parent = (gethui and gethui()) or game:GetService("CoreGui")
		local glow = Instance.new("Highlight")
		glow.FillColor = Color3.fromRGB(70, 196, 126)
		glow.OutlineColor = Color3.fromRGB(255, 255, 255)
		glow.FillTransparency = 0.35
		glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		glow.Enabled = false
		glow.Parent = holder
		local tag = Instance.new("BillboardGui")
		tag.AlwaysOnTop = true
		tag.Size = UDim2.fromOffset(220, 44)
		tag.StudsOffset = Vector3.new(0, 5, 0)
		tag.Enabled = false
		tag.Parent = holder
		local words = Instance.new("TextLabel")
		words.BackgroundTransparency = 1
		words.Size = UDim2.fromScale(1, 1)
		words.Font = Enum.Font.GothamBold
		words.TextSize = 18
		words.TextColor3 = Color3.fromRGB(70, 196, 126)
		words.TextStrokeTransparency = 0.2
		words.Parent = tag
		local function mark(door, number, away)
			if door then
				glow.Adornee, tag.Adornee = door, door
				words.Text = ("YOUR DOOR: %s  %dm\n▼"):format(number, away / 3.5)
			end
			glow.Enabled, tag.Enabled = door ~= nil, door ~= nil
		end
		local function doorFor(number)
			for _, object in ipairs(model:GetChildren()) do
				if object:IsA("BasePart") then
					local face = object:FindFirstChildOfClass("SurfaceGui")
					local label = face and face:FindFirstChildOfClass("TextLabel")
					if label and label.Text == number then
						return object
					end
				end
			end
			return nil
		end
		while round.live() do
			local body, human = character(), humanoid()
			local cake
			for _, place in ipairs({ body, localPlayer:FindFirstChild("Backpack") }) do
				for _, item in ipairs(place and place:GetChildren() or {}) do
					if item:IsA("Tool") and tonumber(item.Name) then
						cake = item
					end
				end
			end
			if cake and body and human then
				if cake.Parent ~= body and not Move.yours() then
					human:EquipTool(cake)
				end
				if lastNumber and lastNumber ~= cake.Name then
					delivered += 1
				end
				lastNumber = cake.Name
				local door = doorFor(cake.Name)
				if door then
					local part = root()
					round.detail = ("cake %s, door %d studs away, %d delivered"):format(cake.Name, part and (door.Position - part.Position).Magnitude or 0, delivered)
					mark(door, cake.Name, part and (door.Position - part.Position).Magnitude or 0)
					-- The door is set into a wall: walk to just in front of whichever face is nearer
					-- to you, then straight into it.
					local front = door.Position + door.CFrame.LookVector * 3
					local back = door.Position - door.CFrame.LookVector * 3
					local stand = part and (back - part.Position).Magnitude < (front - part.Position).Magnitude and back or front
					if Move.path(round, stand, "door" .. cake.Name, 3.5) then
						Move.to(door.Position)
					end
				else
					round.detail = "cake " .. cake.Name .. ": no door with that number yet"
					mark(nil)
				end
			else
				mark(nil)
				if lastNumber then
					delivered += 1
					lastNumber = nil
					log("Cake Delivery: delivered " .. delivered)
				end
				round.detail = delivered > 0 and (delivered .. " delivered, waiting for the next cake") or "waiting for a cake"
			end
			task.wait(0.1)
		end
		holder:Destroy()
	end

	-- Block Hunt, the finding half. USER: "pathfind/collect and esp the other teams blocks". Each
	-- team hides its blocks in its own map, then the teams swap maps (`collecting` goes true)
	-- and a block is found by walking into it. The other team's dropped blocks are ordinary
	-- parts in `DroppedBlueBlocks` / `DroppedRedBlocks`: each gets a box and a distance tag you
	-- can see through walls, and the nearest is walked to by a worked-out route, then the next.
	EM.handlers["Block Hunt"] = function(round)
		local model = round.model
		local given, marks = {}, {}
		local target, since
		local function unmark(block)
			local mark = marks[block]
			if mark then
				mark.box:Destroy()
				mark.tag:Destroy()
				marks[block] = nil
			end
		end
		local function mark(block, colour)
			if marks[block] or not EM.gui then
				return
			end
			local box = Instance.new("BoxHandleAdornment")
			box.Adornee, box.Size, box.AlwaysOnTop, box.ZIndex = block, block.Size + Vector3.new(0.4, 0.4, 0.4), true, 5
			box.Color3, box.Transparency = colour, 0.45
			box.Parent = EM.gui
			local tag = Instance.new("BillboardGui")
			tag.Adornee, tag.AlwaysOnTop, tag.Size, tag.StudsOffset = block, true, UDim2.fromOffset(120, 20), Vector3.new(0, 2.2, 0)
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency, text.Size, text.TextColor3, text.TextStrokeTransparency = 1, UDim2.fromScale(1, 1), colour, 0.3
			text.Font, text.TextSize, text.Text = Enum.Font.GothamBold, 13, "block"
			text.Parent = tag
			tag.Parent = EM.gui
			marks[block] = { box = box, tag = tag, text = text }
		end
		-- The hiding half (em-72). USER: "for this minigame hide my blocks in impossible to find
		-- places". A block is found by walking into it, so the place nobody can find one is a
		-- place nobody can walk: the middle of a big solid piece of my own map, or failing
		-- that well under its floor. I am put there for a moment, the block is dropped, and I
		-- am put back. How the game's drop works could not be read (it is all on the server and
		-- the round had ended when this was written), so every attempt is logged with what
		-- happened, to be corrected from the first live round.
		-- USER, a minute later: "it drops it by me clicking where i want it placed". So the
		-- block goes where the mouse points, not where I stand, and moving me into a wall does
		-- nothing useful. Switched off until the click can be read in a live round.
		-- (em-99: no longer forced off; the new way only uses the mouse. Switched on once,
		-- because the user asked for it; after that the toggle is the user's.)
		if not Config.EmHideLegit then
			Config.EmHideLegit = true
			Config.EmHideBlocks = true
			for _, refresh in ipairs(BeyRivals.toggleRefreshers or {}) do
				pcall(refresh)
			end
		end
		local hidden, tried, home, spots = 0, 0, nil, nil
		local lastTry, gapNext, reach = 0, 1.2, nil
		local usedSpots = {}
		local plan, planAt, savedCamera, toldSource = nil, 0, nil, false
		local planFrom
		local refused, blanks, strays = 0, 0, 0
		-- em-102. USER: "Log places that the block is placeable and is a good spot for it to be
		-- placed. it should be map specific ... it should then use the logged places and avoid
		-- the ones it tried before. going for new better ones or if it can't find any it should
		-- go for the ones it got". A book of places is kept in EpicMinigames/blockhunt_spots.json,
		-- one page per map and side (the map's name and Red / Blue):
		--  * good: where a block really went down, with how good the place is (height, whether
		--    it can be walked to, how closed in) and how often a block left there was FOUND by
		--    the other team (each find counts heavily against it);
		--  * bad: where the game showed red or a click placed nothing. Never tried again.
		-- Each round the places are tried best first: a new place only goes ahead of a known
		-- good one when it rates higher; places near a known bad one are left out; and when
		-- nothing new works the known good ones are what it uses.
		local SPOTS = "EpicMinigames/blockhunt_spots.json"
		local book, page, pageKey
		local placedBlocks, newGood, newBad, reused, foundNow = {}, 0, 0, 0, 0
		local function loadBook()
			if book then
				return
			end
			book = {}
			pcall(function()
				if isfile and isfile(SPOTS) then
					local read = httpService:JSONDecode(readfile(SPOTS))
					if type(read) == "table" then
						book = read
					end
				end
			end)
		end
		local function saveBook()
			pcall(function()
				writefile(SPOTS, httpService:JSONEncode(book))
			end)
		end
		local function near(list, point, within)
			for _, item in ipairs(list) do
				if (Vector3.new(item.x, item.y, item.z) - point).Magnitude < within then
					return item
				end
			end
			return nil
		end
		local function rate(entry)
			return (entry.unreachable and 1000 or 0) + (entry.rise or 0) + (entry.closed or 0) * 5 - (entry.found or 0) * 300
		end
		local function restoreCamera()
			if savedCamera then
				local camera = workspace.CurrentCamera
				camera.CameraType = savedCamera.kind
				if savedCamera.kind == Enum.CameraType.Scriptable then
					camera.CFrame = savedCamera.frame
				end
				savedCamera = nil
			end
		end
		local function hidingSpots(map, around)
			local list = {}
			for _, part in ipairs(map:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide and part.Transparency < 0.5 then
					local size = part.Size
					if size.X >= 8 and size.Y >= 8 and size.Z >= 8 and (part.Position - around).Magnitude < 260 then
						table.insert(list, { at = part.Position, deep = math.min(size.X, size.Y, size.Z), how = ("inside a %d x %d x %d %s"):format(size.X, size.Y, size.Z, part.Name) })
					end
				end
			end
			-- Deepest inside first: the bigger the smallest side, the further from any face.
			table.sort(list, function(one, two)
				return one.deep > two.deep
			end)
			if #list < 6 then
				-- Under the floor: straight down from spots around where I stand.
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Include
				params.FilterDescendantsInstances = { map }
				for index = 1, 12 do
					local angle = index / 12 * math.pi * 2
					local from = around + Vector3.new(math.cos(angle) * (25 + index * 6), 30, math.sin(angle) * (25 + index * 6))
					local hit = workspace:Raycast(from, Vector3.new(0, -120, 0), params)
					if hit then
						table.insert(list, { at = hit.Position - Vector3.new(0, 9, 0), how = "9 studs under the floor" })
					end
				end
			end
			return list
		end
		-- em-146. USER, after a round where all three blocks went down within 9 studs of where
		-- he stood: "it just put all the blocks in front of me. it should put them in the corners
		-- of the map or something." The game only allows a block within 10 studs of you, so to
		-- spread them you have to WALK (walking is allowed; nothing is teleported). Hiding lasts
		-- about 36 seconds and you get 3 blocks. So the whole of your map is looked over once
		-- (every 6 studs: places you can stand, rated by how hidden a block there is and how
		-- near the edge and the corners it is), three of them well apart that the game's route
		-- finder can reach are picked, and you are walked to each in turn, nearest first; one
		-- block is hidden at each by the usual close look. A stop that takes over 9 seconds to
		-- reach is given up, and after 25 seconds whatever is left is dropped where you stand
		-- so no block is wasted. Your own movement keys still take over at any time.
		local tour, tourAt, tourBegan, hereCount, stopSince = nil, 1, nil, 0, nil
		local function buildTour(map, me)
			local main = map:FindFirstChild("Main") or map
			local onMain, onMap = RaycastParams.new(), RaycastParams.new()
			onMain.FilterType, onMap.FilterType = Enum.RaycastFilterType.Include, Enum.RaycastFilterType.Include
			onMain.FilterDescendantsInstances = { main }
			onMap.FilterDescendantsInstances = { map }
			local frame, size
			if main:IsA("Model") then
				frame, size = main:GetBoundingBox()
			else
				frame, size = map:GetBoundingBox()
			end
			local looks = {}
			for _, tier in ipairs({ { 8, 8 }, { 8, 35 }, { 4, 65 } }) do
				for step = 1, tier[1] do
					local turn, lift = step / tier[1] * math.pi * 2, math.rad(tier[2])
					table.insert(looks, Vector3.new(math.cos(turn) * math.cos(lift), math.sin(lift), math.sin(turn) * math.cos(lift)))
				end
			end
			local function share(centre)
				local blocked = 0
				for _, direction in ipairs(looks) do
					local hit = workspace:Raycast(centre + direction * 28, -direction * 27, onMap)
					if hit and hit.Instance.Transparency < 0.5 then
						blocked += 1
					end
				end
				return blocked / #looks
			end
			local found, count = {}, 0
			local halfX, halfZ = math.max(size.X / 2, 1), math.max(size.Z / 2, 1)
			local top, floor = frame.Position.Y + size.Y / 2 + 2, frame.Position.Y - size.Y / 2 - 2
			for x = -halfX, halfX, 6 do
				for z = -halfZ, halfZ, 6 do
					local column = (frame * CFrame.new(x, 0, z)).Position
					local y = top
					for _ = 1, 4 do
						if y - floor < 0.5 then
							break
						end
						local hit = workspace:Raycast(Vector3.new(column.X, y, column.Z), Vector3.new(0, -(y - floor), 0), onMain)
						if not hit then
							break
						end
						local at = hit.Position
						y = at.Y - 0.05
						if hit.Normal.Y > 0.7 and math.abs(at.Y - (me.Y - 3)) < 14 and not workspace:Raycast(at + Vector3.new(0, 0.2, 0), Vector3.new(0, 5.5, 0), onMap) then
							local hiddenShare = share(at + Vector3.new(0, 0.76, 0))
							local edgeX, edgeZ = math.abs(x) / halfX, math.abs(z) / halfZ
							table.insert(found, { at = at + Vector3.new(0, 3, 0), share = hiddenShare, edge = math.max(edgeX, edgeZ), q = hiddenShare * 100 + math.max(edgeX, edgeZ) * 15 + math.min(edgeX, edgeZ) * 20 + math.random() * 3 })
						end
					end
					count += 1
					if count % 40 == 0 then
						task.wait()
					end
				end
			end
			table.sort(found, function(a, b)
				return a.q > b.q
			end)
			local pathFinder = game:GetService("PathfindingService")
			local chosen, checks = {}, 0
			for _, place in ipairs(found) do
				if #chosen >= 3 or checks >= 14 then
					break
				end
				local apart = true
				for _, other in ipairs(chosen) do
					apart = apart and (other.at - place.at).Magnitude >= 30
				end
				if apart then
					checks += 1
					local path = pathFinder:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
					local ok = pcall(function()
						path:ComputeAsync(me, place.at)
					end)
					if ok and path.Status == Enum.PathStatus.Success then
						local length, last = 0, me
						for _, point in ipairs(path:GetWaypoints()) do
							length += (point.Position - last).Magnitude
							last = point.Position
						end
						-- (a walk of over about 8 seconds would eat the hiding time)
						if length < 130 then
							place.walk = length
							table.insert(chosen, place)
						end
					end
				end
			end
			-- nearest first, then the nearest to that one
			local ordered, from = {}, me
			while #chosen > 0 do
				local best = 1
				for index, place in ipairs(chosen) do
					if (place.at - from).Magnitude < (chosen[best].at - from).Magnitude then
						best = index
					end
				end
				from = chosen[best].at
				table.insert(ordered, table.remove(chosen, best))
			end
			local words = {}
			for _, place in ipairs(ordered) do
				table.insert(words, ("%d studs off, %d%% hidden, %d%% of the way to the edge"):format((place.at - me).Magnitude, place.share * 100, place.edge * 100))
			end
			log(("Block Hunt: map %d x %d looked over, %d places to stand, %d routes asked for; walking to %d: %s"):format(size.X, size.Z, #found, checks, #ordered, table.concat(words, "; ")))
			return ordered
		end
		local function hide()
			local dropping = model:FindFirstChild("wedroppinbois")
			local team = mine("team", "") == "red" and "Red" or "Blue"
			local map = model:FindFirstChild(team .. "Map")
			local folder = model:FindFirstChild("Dropped" .. team .. "Blocks")
			local part, body, human = root(), character(), humanoid()
			if not Config.EmHideBlocks or not (dropping and dropping.Value) or not map or not folder or not part or not human then
				restoreCamera()
				round.detail = Config.EmHideBlocks and "waiting for the hiding to start" or "hiding the blocks is left to you"
				return
			end
			local tool = body:FindFirstChild(team .. "Block") or localPlayer.Backpack:FindFirstChild(team .. "Block")
			if not tool then
				restoreCamera()
				round.detail = ("%d blocks hidden, none left to hide"):format(hidden)
				return
			end
			-- Hiding, third way (em-100). USER: "Move my character around when hiding ... you
			-- could also just not move my character and freecam or just move my camera and
			-- place the blocks where ever. they should have infinite placement range. the only
			-- issue is, not everywhere is a placeable spot ... the block has a outline where
			-- your cursor is. when the outline is red it can't be placed there. if it's green
			-- it can be placed there." So: your character stays put and only YOUR camera moves
			-- (nobody else sees a camera). The whole of your map is looked over from above once
			-- (a grid of drops onto every top surface); the places are tried from the highest
			-- down, the few highest being checked with the game's own route finder so that one
			-- nobody can walk to goes first, then closed-in corners on the ground. For each
			-- one the camera is put straight above it, the pointer in the middle of the screen,
			-- and the game's own preview (the tool's `Temp` and anything drawn round it) is
			-- read: green, a real click places it; red, the next place is tried. Where the
			-- colour cannot be read it clicks and sees whether a block appeared. The camera
			-- goes back to normal when the blocks are out or the hiding ends.
			if Config.EmHideSpread then
				if not tour then
					round.detail = "looking over your map for places well apart"
					tourBegan = os.clock()
					tour = {}
					tour = buildTour(map, part.Position)
					tourAt, hereCount, stopSince = 1, 0, nil
					return
				end
				if tourAt <= #tour and os.clock() - tourBegan > 25 then
					log(("Block Hunt: 25 seconds gone at stop %d of %d: the rest go down here"):format(tourAt, #tour))
					tourAt = #tour + 1
				end
				local stop = tour[tourAt]
				if stop and not stop.reached then
					stopSince = stopSince or os.clock()
					if os.clock() - stopSince > 9 then
						log(("Block Hunt: stop %d not reached in 9 seconds (%d studs short): hiding here instead"):format(tourAt, (stop.at - part.Position).Magnitude))
						stop.reached = true
						plan = nil
						return
					end
					restoreCamera()
					round.detail = ("walking to hiding place %d of %d, %d studs to go; %d blocks hidden"):format(tourAt, #tour, (stop.at - part.Position).Magnitude, hidden)
					if Move.path(round, stop.at, "hide" .. tourAt, 4) then
						stop.reached = true
						Move.stop()
						plan = nil
					end
					return
				end
			end
			if os.clock() - lastTry < gapNext then
				return
			end
			if isrbxactive and not isrbxactive() then
				round.detail = "click the Roblox window: blocks are placed with the real mouse"
				return
			end
			if not (mousemoverel and mouse1click) then
				round.detail = "cannot use the mouse here; hiding is left to you"
				return
			end
			lastTry = os.clock()
			gapNext = 0.35 + math.random() * 0.3
			local camera = workspace.CurrentCamera
			-- em-118. USER: "make block hiding for this minigame better. know where it's not
			-- allowed to place blocks and where it is. and place them in some spots it is."
			-- That round: 16 places tried, all 16 red, nothing placed (and 120 red places in the
			-- book from earlier rounds). The game's own rule was finally read from its client
			-- script (the `Block Hunt` module, the function that colours the preview). A place
			-- is green only when ALL of these hold:
			--   1. it is within 10 studs of your character (not "anywhere", as was believed);
			--   2. it is less than 5 studs above the ground under your character;
			--   3. the block would rest on a part of your map's `Main` (an upward face).
			-- So every high place was forbidden, and so was anything further than 10 studs
			-- away. Now only places that pass all three are considered, worked out afresh from
			-- where you stand (and again when you have walked on), and ranked by how well a
			-- block there is hidden: from 21 directions a hunter could look from, how many are
			-- blocked by the map. Places under a roof, in a closed corner or inside a solid
			-- thing come first. The camera is put just above the place (under whatever covers
			-- it) so the pointer lands on it, and the game's own green is still waited for.
			if plan and planFrom and (part.Position - planFrom).Magnitude > 3 then
				plan = nil
			end
			if not plan then
				round.detail = "working out where blocks are allowed from here"
				local main = map:FindFirstChild("Main") or map
				local ground = main:FindFirstChild("Ground") or main
				local onMain, onGround, onMap = RaycastParams.new(), RaycastParams.new(), RaycastParams.new()
				for _, params in ipairs({ onMain, onGround, onMap }) do
					params.FilterType = Enum.RaycastFilterType.Include
				end
				onMain.FilterDescendantsInstances = { main }
				onGround.FilterDescendantsInstances = { ground }
				onMap.FilterDescendantsInstances = { map }
				local me = part.Position
				local under = workspace:Raycast(me, Vector3.new(0, -32, 0), onGround)
				local ceiling = (under and under.Position.Y or (me.Y - 3)) + 5
				local REACH = 9.2
				-- where a hunter's eyes could be, as directions out from the block
				local looks = {}
				for _, tier in ipairs({ { 8, 8 }, { 8, 35 }, { 4, 65 }, { 1, 90 } }) do
					for step = 1, tier[1] do
						local turn = step / tier[1] * math.pi * 2
						local lift = math.rad(tier[2])
						table.insert(looks, Vector3.new(math.cos(turn) * math.cos(lift), math.sin(lift), math.sin(turn) * math.cos(lift)))
					end
				end
				---Is the block at `centre` hidden from an eye 28 studs out along `direction`?
				local function blockedFrom(centre, direction)
					local from = centre + direction * 28
					for _ = 1, 3 do
						local span = centre - from
						if span.Magnitude < 1.2 then
							return false
						end
						local hit = workspace:Raycast(from, span.Unit * (span.Magnitude - 1), onMap)
						if not hit then
							return false
						end
						-- (glass and unseen walls hide nothing: look on through them)
						if hit.Instance.Transparency < 0.5 then
							return true
						end
						from = hit.Position + span.Unit * 0.05
					end
					return false
				end
				loadBook()
				local mapName = tostring(val("mapname", ""))
				local named = model:FindFirstChild("mapn")
				if mapName == "" and named and named:IsA("StringValue") then
					mapName = named.Value
				end
				pageKey = (mapName ~= "" and mapName or "unnamed map") .. " | " .. team
				page = book[pageKey]
				if type(page) ~= "table" then
					page = {}
					book[pageKey] = page
				end
				page.good = type(page.good) == "table" and page.good or {}
				-- (the old "bad" places were all high ones the rule forbids anyway: start clean)
				if page.rule ~= 2 then
					page.bad, page.rule = {}, 2
				end
				page.bad = type(page.bad) == "table" and page.bad or {}
				plan = {}
				local columns, allowed, skipped, count = 0, 0, 0, 0
				for x = -REACH, REACH, 1.25 do
					for z = -REACH, REACH, 1.25 do
						if x * x + z * z <= REACH * REACH then
							columns += 1
							local floor = me.Y - REACH
							local y = math.min(ceiling - 0.3, me.Y + REACH)
							-- every upward face under this point, from the top down: on things,
							-- under things and inside solid things
							for _ = 1, 4 do
								if y - floor < 0.2 then
									break
								end
								local hit = workspace:Raycast(Vector3.new(me.X + x, y, me.Z + z), Vector3.new(0, -(y - floor), 0), onMain)
								if not hit then
									break
								end
								local at = hit.Position
								y = at.Y - 0.05
								if hit.Normal.Y > 0.7 and (at - me).Magnitude <= REACH and at.Y < ceiling - 0.3 then
									allowed += 1
									if near(page.bad, at, 1.5) then
										skipped += 1
									else
										local centre = at + Vector3.new(0, 0.76, 0)
										local blocked = 0
										for _, direction in ipairs(looks) do
											if blockedFrom(centre, direction) then
												blocked += 1
											end
										end
										local share = blocked / #looks
										local roof = workspace:Raycast(centre, Vector3.new(0, 9, 0), onMap)
										local how
										if share >= 0.99 then
											how = "shut in on every side (inside or under something)"
										elseif roof and share >= 0.6 then
											how = ("under cover, hidden from %d%% of the ways to look"):format(share * 100)
										elseif share >= 0.6 then
											how = ("in a closed corner, hidden from %d%% of the ways to look"):format(share * 100)
										else
											how = ("in the open, hidden from %d%% of the ways to look"):format(share * 100)
										end
										local known = near(page.good, at, 2)
										table.insert(plan, { at = at, how = how, hiddenShare = share, saved = known, q = share * 100 + (roof and 6 or 0) - (known and (known.found or 0) * 40 or 0) + math.random() })
									end
								end
								count += 1
								if count % 120 == 0 then
									task.wait()
								end
							end
						end
					end
				end
				table.sort(plan, function(a, b)
					return a.q > b.q
				end)
				planAt, planFrom = 0, me
				local best = plan[1]
				log(("Block Hunt: from where I stand %d places pass the game's rule (within 10 studs, under %.1f, on the map); %d known bad left out; best is %s, worst %d%% hidden"):format(allowed, ceiling, skipped, best and best.how or "none", plan[#plan] and plan[#plan].hiddenShare * 100 or 0))
				if #plan == 0 then
					round.detail = "no place here passes the game's rule: walk somewhere with ground around you"
					gapNext = 1.5
				end
				return
			end
			if tool.Parent ~= body then
				human:EquipTool(tool)
				task.wait(0.25)
			end
			local view = camera.ViewportSize
			local middle = view / 2
			---What the game's own preview says about the place under the pointer: true (green), false (red), nil (cannot tell).
			local function verdict()
				local temp = tool:FindFirstChild("Temp", true) or model:FindFirstChild("Temp", true)
				local shades = {}
				local function take(colour, from)
					table.insert(shades, { colour = colour, from = from })
				end
				if temp and temp:IsA("BasePart") then
					take(temp.Color, "Temp.Color")
					for _, child in ipairs(temp:GetDescendants()) do
						if child:IsA("SelectionBox") or child:IsA("HandleAdornment") then
							take(child.Color3, child.ClassName .. " in Temp")
						elseif child:IsA("Highlight") then
							take(child.OutlineColor, "Highlight in Temp")
						end
					end
				end
				for _, holder in ipairs({ localPlayer.PlayerGui, body, model }) do
					for _, child in ipairs(holder:GetDescendants()) do
						if (child:IsA("SelectionBox") or child:IsA("HandleAdornment")) and child.Adornee and (child.Adornee == temp or child.Adornee.Name == "Temp") then
							take(child.Color3, child.ClassName .. " on Temp")
						elseif child:IsA("Highlight") and child.Adornee and (child.Adornee == temp or child.Adornee.Name == "Temp") then
							take(child.OutlineColor, "Highlight on Temp")
						end
					end
				end
				local green, red, source
				for _, shade in ipairs(shades) do
					local colour = shade.colour
					if colour.G > colour.R + 0.2 and colour.G > colour.B + 0.1 then
						green, source = true, shade.from
					elseif colour.R > colour.G + 0.2 and colour.R > colour.B + 0.1 then
						red, source = true, shade.from
					end
				end
				if source and not toldSource then
					toldSource = true
					log("Block Hunt: reading placeable / not placeable from " .. source)
				end
				if red then
					return false, temp
				elseif green then
					return true, temp
				end
				return nil, temp
			end
			---Hold my camera straight above a place, pointer in the middle, for a moment.
			local function lookAt(point, seconds)
				if not savedCamera then
					savedCamera = { kind = camera.CameraType, frame = camera.CFrame }
				end
				-- (just above the place, under whatever covers it, so the pointer lands on it)
				local want = CFrame.lookAt(point + Vector3.new(0, 1.3, 0), point, Vector3.xAxis)
				local deadline = os.clock() + seconds
				while os.clock() < deadline and round.live() do
					camera.CameraType = Enum.CameraType.Scriptable
					camera.CFrame = want
					local offset = middle - userInputService:GetMouseLocation()
					if offset.Magnitude > 2.5 then
						local move = offset * 0.5
						if move.Magnitude > 120 then
							move = move.Unit * 120
						end
						mousemoverel(move.X, move.Y)
					end
					runService.RenderStepped:Wait()
				end
				-- (A nudge, so the game's preview follows even if it only listens for mouse movement.)
				mousemoverel(1, 0)
				runService.RenderStepped:Wait()
				mousemoverel(-1, 0)
				runService.RenderStepped:Wait()
			end
			local looked = 0
			while planAt < #plan and looked < 8 and round.live() do
				planAt += 1
				local spot = plan[planAt]
				local free = true
				for _, used in ipairs(usedSpots) do
					if (used - spot.at).Magnitude < 4 then
						free = false
					end
				end
				-- (you have stepped away since it was worked out: no longer in reach, so not tried)
				if (spot.at - part.Position).Magnitude > 9.7 then
					free = false
				end
				if free then
					looked += 1
					lookAt(spot.at, 0.22)
					local can, temp = verdict()
					-- em-105. The log of the first try (before the camera way): blocks that did go
					-- down landed 60-odd studs from where the pointer was aimed, so the game's own
					-- idea of what is under the pointer differs from mine in places (it looks
					-- through some parts). Its preview shows where it thinks: more than 8 studs
					-- from the aim, the place is not the one I meant and is left alone.
					local elsewhere = temp and temp:IsA("BasePart") and (temp.Position - spot.at).Magnitude > 2.5
					if elsewhere then
						strays += 1
						can = false
					end
					if can == false then
						refused += 1
						if not spot.saved and not near(page.bad, spot.at, 5) then
							table.insert(page.bad, { x = spot.at.X, y = spot.at.Y, z = spot.at.Z, why = "red" })
							newBad += 1
							saveBook()
						end
					else
						local before = {}
						for _, block in ipairs(folder:GetChildren()) do
							before[block] = true
						end
						tried += 1
						mouse1click()
						local landed
						local until_ = os.clock() + 0.9
						while os.clock() < until_ and not landed and round.live() do
							camera.CameraType = Enum.CameraType.Scriptable
							for _, block in ipairs(folder:GetChildren()) do
								if not before[block] and block:IsA("BasePart") then
									landed = block
								end
							end
							task.wait(0.05)
						end
						if landed then
							task.wait(0.2)
							hidden += 1
							table.insert(usedSpots, landed.Position)
							-- (em-146) one block per stop: on to the next place
							if tour and tourAt <= #tour then
								tourAt += 1
								stopSince = nil
								plan = nil
							end
							-- Into the book: a new good place, or one more use of a known one.
							local record = spot.saved
							if record then
								reused += 1
							else
								record = { x = landed.Position.X, y = spot.at.Y, z = landed.Position.Z, how = spot.how, hiddenShare = spot.hiddenShare, rise = spot.rise, closed = spot.closed, unreachable = spot.unreachable or nil, uses = 0, found = 0 }
								table.insert(page.good, record)
								newGood += 1
							end
							record.uses = (record.uses or 0) + 1
							placedBlocks[landed] = record
							saveBook()
							log(("Block Hunt: hid a block %s; preview said %s; it landed %.1f studs from where I aimed, %.0f studs from me"):format(spot.how, can == true and "green" or "nothing I could read", (landed.Position - spot.at).Magnitude, (landed.Position - part.Position).Magnitude))
							round.detail = ("%d blocks hidden, last one %s"):format(hidden, spot.how)
							return
						end
						blanks += 1
						if not spot.saved and not near(page.bad, spot.at, 5) then
							table.insert(page.bad, { x = spot.at.X, y = spot.at.Y, z = spot.at.Z, why = "nothing placed" })
							newBad += 1
							saveBook()
						end
						if blanks <= 3 then
							log(("Block Hunt: clicked %s and no block appeared (preview %s, preview part %s)"):format(spot.how, can == true and "green" or "unreadable", temp and ("%.0f studs from the aim"):format((temp.Position - spot.at).Magnitude) or "not found"))
						end
					end
				end
			end
			round.detail = ("%d blocks hidden; trying place %d of %d (%d refused by the game)"):format(hidden, planAt, #plan, refused)
			if planAt >= #plan then
				restoreCamera()
				round.detail = ("%d blocks hidden; nothing more is allowed from here: walk on and it looks again"):format(hidden)
				if tour and tourAt <= #tour then
					tourAt += 1
					stopSince = nil
				end
				-- (looked at again in a few seconds, and at once when you have moved)
				gapNext = 4
				plan = nil
			end
		end
		while round.live() do
			local collecting = model:FindFirstChild("collecting")
			local theirs = mine("team", "") == "red" and "Blue" or "Red"
			local folder = model:FindFirstChild("Dropped" .. theirs .. "Blocks")
			local part = root()
			if collecting and collecting.Value and folder and part then
				restoreCamera()
				-- One of my hidden blocks gone while the other team is hunting: it was found.
				for block, record in pairs(placedBlocks) do
					if block.Parent == nil and model.Parent and val("roundended", false) ~= true then
						record.found = (record.found or 0) + 1
						foundNow += 1
						placedBlocks[block] = nil
						saveBook()
					end
				end
				for block in pairs(marks) do
					if block.Parent ~= folder then
						unmark(block)
					end
				end
				for _, block in ipairs(folder:GetChildren()) do
					if block:IsA("BasePart") then
						mark(block, theirs == "Blue" and Color3.fromRGB(70, 140, 255) or Color3.fromRGB(255, 80, 80))
						marks[block].text.Text = ("block  %d studs"):format((block.Position - part.Position).Magnitude)
					end
				end
				if target and (target.Parent ~= folder or os.clock() - since > 12) then
					-- Gone (someone found it) or cannot be reached: leave it for now.
					if target.Parent == folder then
						given[target] = os.clock()
					end
					target = nil
				end
				if not target then
					local best
					for _, block in ipairs(folder:GetChildren()) do
						if block:IsA("BasePart") and (not given[block] or os.clock() - given[block] > 20) then
							local gap = (block.Position - part.Position).Magnitude
							if not best or gap < best then
								best, target = gap, block
							end
						end
					end
					since = os.clock()
				end
				if target then
					round.detail = ("going for a block %d studs away, %d left"):format((target.Position - part.Position).Magnitude, #folder:GetChildren())
					if Move.path(round, target.Position, "block" .. tostring(target.Position), 5) then
						Move.to(target.Position)
						if target.Position.Y - part.Position.Y > 2 then
							Move.jump()
						end
					end
				else
					round.detail = "no blocks left to find"
				end
			else
				target = nil
				hide()
			end
			task.wait(0.1)
		end
		for block in pairs(marks) do
			unmark(block)
		end
		restoreCamera()
		if hidden + refused + blanks > 0 then
			log(("Block Hunt hiding: %d blocks placed (%d on places from the book, %d new good places written down), %d places the game showed red, %d clicks that placed nothing (%d new bad places written down); %d of my blocks were found; %d times the game's preview was somewhere other than where I aimed"):format(hidden, reused, newGood, refused, blanks, newBad, foundNow, strays))
		end
	end

	-- Balcony Bolt. USER: "if you can tell which doors lead to the balcony esp those. if not
	-- make the handler show the paths i've already taken." Both can be told. The manor is 17
	-- pairs of doors (`doorl` models, two doors each, each door with a `portal` part): walking
	-- into one puts you out of its partner. Exactly one portal carries a `goal` script: that
	-- is the door to the balcony. Which doors share a room is worked out by asking Roblox for
	-- a walking route between them, and from that the chain of doors from where you stand to
	-- the balcony door. The chain is numbered in green, the balcony door is gold, and doors
	-- you have already been through turn red.
	EM.handlers["Balcony Bolt"] = function(round)
		local model = round.model
		local Pathfinding = game:GetService("PathfindingService")
		local portals, partner, goal = {}, {}, nil
		local deadline = os.clock() + 6
		repeat
			portals, partner, goal = {}, {}, nil
			for _, pair in ipairs(model:GetChildren()) do
				if pair.Name == "doorl" then
					local two = {}
					for _, door in ipairs(pair:GetChildren()) do
						local portal = door:FindFirstChild("portal")
						if portal and portal:IsA("BasePart") then
							table.insert(two, portal)
							table.insert(portals, portal)
							if portal:FindFirstChild("goal") then
								goal = portal
							end
						end
					end
					if #two == 2 then
						partner[two[1]], partner[two[2]] = two[2], two[1]
					end
				end
			end
			if not goal then
				task.wait(0.3)
			end
		until goal or os.clock() > deadline or not round.live()
		log(("Balcony Bolt: %d doors, balcony door %s"):format(#portals, goal and "found" or "NOT found"))

		local floorParams = RaycastParams.new()
		floorParams.FilterType = Enum.RaycastFilterType.Include
		floorParams.FilterDescendantsInstances = { model }
		---The spots just in front of and behind a door that have floor under them.
		local sides = {}
		local function standing(portal)
			local known = sides[portal]
			if known then
				return known
			end
			known = {}
			for _, sign in ipairs({ 1, -1 }) do
				local point = portal.Position + portal.CFrame.LookVector * 3.5 * sign
				local hit = workspace:Raycast(point, Vector3.new(0, -12, 0), floorParams)
				if hit then
					table.insert(known, Vector3.new(point.X, hit.Position.Y + 3, point.Z))
				end
			end
			sides[portal] = known
			return known
		end
		local function walkable(from, to)
			local path = Pathfinding:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
			local ok = pcall(function()
				path:ComputeAsync(from, to)
			end)
			return ok and path.Status == Enum.PathStatus.Success
		end
		---Every door that can be walked to from that spot.
		local function reach(from, skip)
			local list = {}
			for _, portal in ipairs(portals) do
				if portal ~= skip and math.abs(portal.Position.Y - from.Y) < 30 and (portal.Position - from).Magnitude < 320 then
					for _, point in ipairs(standing(portal)) do
						if walkable(from, point) then
							table.insert(list, portal)
							break
						end
					end
				end
				if not round.live() then
					break
				end
			end
			return list
		end
		-- The room you come out into when you leave by a door, worked out once per door.
		local beyond = {}
		local function roomBehind(exit)
			if beyond[exit] then
				return beyond[exit]
			end
			local best = {}
			for _, point in ipairs(standing(exit)) do
				local found = reach(point, exit)
				if #found > #best then
					best = found
				end
			end
			beyond[exit] = best
			return best
		end

		local marks = {}
		local used = {}
		local route, routeFor = nil, nil
		local function mark(portal)
			if marks[portal] or not EM.gui then
				return marks[portal]
			end
			local box = Instance.new("BoxHandleAdornment")
			box.Adornee, box.Size, box.AlwaysOnTop, box.ZIndex = portal, Vector3.new(5.4, 8.4, 0.6), true, 5
			box.Parent = EM.gui
			local tag = Instance.new("BillboardGui")
			tag.Adornee, tag.AlwaysOnTop, tag.Size, tag.StudsOffset = portal, true, UDim2.fromOffset(260, 44), Vector3.new(0, 6, 0)
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency, text.Size, text.TextStrokeTransparency = 1, UDim2.fromScale(1, 1), 0
			text.Font = Enum.Font.GothamBold
			text.Parent = tag
			tag.Parent = EM.gui
			marks[portal] = { box = box, tag = tag, text = text }
			return marks[portal]
		end
		local GOLD, GREEN, RED, GREY = Color3.fromRGB(255, 200, 40), Color3.fromRGB(60, 255, 120), Color3.fromRGB(255, 60, 60), Color3.fromRGB(190, 200, 210)

		-- Working the route out takes a second or two, so it runs beside the drawing.
		local planning = false
		local function plan(from)
			if planning or not goal then
				return
			end
			planning = true
			task.spawn(function()
				local ok, err = pcall(function()
					-- em-125. USER: "for this minigames and others like it with different maps.
					-- have the script figure out the correct doors to get to the balcony one."
					-- The old way asked Roblox for walking routes between doors, and on the
					-- Temple map it found none ("0 doors reachable from here", all round).
					-- Every map of this minigame is built the same way instead: nine rooms,
					-- each with an (empty) model named doors1a .. doors3c standing where its
					-- doors go, and the door pairs dealt out between them. So a door's room is
					-- simply the nearest of those nine, and the way to the balcony is a search
					-- over rooms: no walking routes needed. Where a map has no such models,
					-- doors within 70 studs on the same floor are taken as one room.
					local list, twin, target = {}, {}, nil
					for _, pair in ipairs(model:GetChildren()) do
						if pair.Name == "doorl" then
							local two = {}
							for _, door in ipairs(pair:GetChildren()) do
								local portal = door:FindFirstChild("portal")
								if portal and portal:IsA("BasePart") then
									table.insert(two, portal)
									if door.Name ~= "fdoor" then
										table.insert(list, portal)
									end
									if portal:FindFirstChild("goal") then
										target = portal
									end
								end
							end
							if #two == 2 then
								twin[two[1]], twin[two[2]] = two[2], two[1]
							end
						end
					end
					portals, partner, goal = list, twin, target or goal
					local anchors = {}
					for _, child in ipairs(model:GetChildren()) do
						if child.Name:match("^doors%d+%a$") then
							local okPivot, at = pcall(function()
								return child:GetPivot().Position
							end)
							if okPivot then
								table.insert(anchors, at)
							end
						end
					end
					local roomOf, rooms = {}, {}
					local function roomAt(position)
						local best, gap
						for index, at in ipairs(anchors) do
							local d = (at - position).Magnitude + math.abs(at.Y - position.Y) * 2
							if not gap or d < gap then
								best, gap = index, d
							end
						end
						return best
					end
					if #anchors >= 3 then
						for _, portal in ipairs(list) do
							roomOf[portal] = roomAt(portal.Position)
						end
					else
						local count = 0
						for _, portal in ipairs(list) do
							if not roomOf[portal] then
								count += 1
								roomOf[portal] = count
								local grew = true
								while grew do
									grew = false
									for _, other in ipairs(list) do
										if not roomOf[other] then
											for _, member in ipairs(list) do
												if roomOf[member] == count and (member.Position - other.Position).Magnitude < 70 and math.abs(member.Position.Y - other.Position.Y) < 20 then
													roomOf[other] = count
													grew = true
													break
												end
											end
										end
									end
								end
							end
						end
					end
					for _, portal in ipairs(list) do
						local room = roomOf[portal]
						rooms[room] = rooms[room] or {}
						table.insert(rooms[room], portal)
					end
					-- the room I am in: that of the door nearest me on my floor
					local here, gap
					for _, portal in ipairs(list) do
						local d = (portal.Position - from).Magnitude + math.abs(portal.Position.Y - from.Y) * 3
						if not gap or d < gap then
							here, gap = roomOf[portal], d
						end
					end
					local found
					if here and goal then
						local seen, queue, head = { [here] = true }, { { room = here, chain = {} } }, 1
						while queue[head] and not found do
							local item = queue[head]
							head += 1
							for _, portal in ipairs(rooms[item.room] or {}) do
								local chain = table.clone(item.chain)
								table.insert(chain, portal)
								if portal == goal then
									found = chain
									break
								end
								local out = twin[portal]
								local nextRoom = out and (roomOf[out] or (#anchors >= 3 and roomAt(out.Position)))
								if nextRoom and not seen[nextRoom] then
									seen[nextRoom] = true
									table.insert(queue, { room = nextRoom, chain = chain })
								end
							end
						end
					end
					local roomCount = 0
					for _ in pairs(rooms) do
						roomCount += 1
					end
					route = found
					routeFor = os.clock()
					local signature = ("%d/%d/%s/%s"):format(#list, roomCount, tostring(here), found and #found or "none")
					if signature ~= round.planSaid then
						round.planSaid = signature
						log(("Balcony Bolt: %d doors in %d rooms (%s), I am in room %s, balcony door %s: route %s"):format(#list, roomCount, #anchors >= 3 and (#anchors .. " room markers") or "grouped by distance", tostring(here), goal and "found" or "NOT found", found and (#found .. " doors long") or "not found"))
					end
				end)
				if not ok then
					log("Balcony Bolt: planning failed, " .. tostring(err))
				end
				planning = false
			end)
		end

		local last, lastPlan = nil, 0
		while round.live() do
			local part = root()
			if part then
				-- Going through a door shows as a sudden jump: the door nearest to where I was is
				-- the one I took, and I came out of its partner.
				if last and (part.Position - last).Magnitude > 25 then
					local took, gap
					for _, portal in ipairs(portals) do
						local away = (portal.Position - last).Magnitude
						if away < 14 and (not gap or away < gap) then
							took, gap = portal, away
						end
					end
					if took then
						used[took] = true
						if partner[took] then
							used[partner[took]] = true
						end
					end
					route = nil
					lastPlan = 0
				end
				last = part.Position
				if os.clock() - lastPlan > (route and 1.5 or 0.5) then
					lastPlan = os.clock()
					plan(part.Position)
				end
				local step = {}
				for index, portal in ipairs(route or {}) do
					step[portal] = index
				end
				for _, portal in ipairs(portals) do
					local entry = mark(portal)
					if entry then
						local far = (portal.Position - part.Position).Magnitude
						local colour, words, size, clear = GREY, "", 12, 0.85
						-- USER 2026-12-13: "esp those as green" (and, the same night: "keep text to a
						-- minimal"): the doors of the way are green and carry only their number,
						-- the balcony door is green and says BALCONY, the rest stay faint.
						if portal == goal then
							colour, words, size, clear = GREEN, "BALCONY", 22, 0.25
						end
						if step[portal] and portal ~= goal then
							colour, words, size, clear = GREEN, tostring(step[portal]), step[portal] == 1 and 30 or 22, step[portal] == 1 and 0.15 or 0.45
						elseif step[portal] and portal == goal then
							words = ("%d  BALCONY"):format(step[portal])
						elseif used[portal] and portal ~= goal then
							colour, words, size, clear = RED, "", 13, 0.7
						end
						entry.box.Color3, entry.box.Transparency = colour, clear
						entry.text.TextColor3, entry.text.TextSize = colour, size
						entry.text.Text = words
					end
				end
				round.detail = route and ("%d doors to the balcony, follow the green numbers"):format(#route) or (planning and "working out the route" or "balcony door marked, no route found yet")
			end
			task.wait(0.1)
		end
		for _, entry in pairs(marks) do
			entry.box:Destroy()
			entry.tag:Destroy()
		end
	end

	-- Hen Herding. USER: "can you make a handler for this? say controlling the chickens
	-- movement? or making it easier to control?" The hens (`Hens`, each with a `Walker` part
	-- the server moves) cannot be moved from here, but they are simple: measured in a live
	-- round, a hen runs straight away from the nearest player once that player is within
	-- about 20 studs (direction matched "directly away" to within a few degrees in 55 of 60
	-- samples). So the way to steer one is to stand on the far side of it from where you want
	-- it to go. The handler does that walking: it picks the hen that is cheapest to bring in,
	-- circles round behind it without spooking it the wrong way, and pushes it to the mouth of
	-- your pen (`Parts.Pen<your number>`) and in. Touch the keys and it lets go.
	EM.handlers["Hen Herding"] = function(round)
		local model = round.model
		local hens = model:WaitForChild("Hens", 8)
		local parts = model:WaitForChild("Parts", 8)
		local number = mine("playernum", 0)
		local pen = parts and parts:FindFirstChild("Pen" .. tostring(number))
		-- USER (em-75): "make sure the script knows which pen is mine." Two things say which:
		-- my player number (Pen<number>), and the glowing floor the game lays under my own pen
		-- (`ffx` / `FXFloor`). They agreed in the round this was measured in (number 1, glow at
		-- Pen1). If they ever disagree the glow wins, because that is what the game shows me.
		local glow = model:FindFirstChild("ffx") or model:FindFirstChild("FXFloor")
		local waited = os.clock()
		while not glow and os.clock() - waited < 3 and round.live() do
			task.wait(0.2)
			glow = model:FindFirstChild("ffx") or model:FindFirstChild("FXFloor")
		end
		if glow and glow:IsA("BasePart") and parts then
			local nearest, gap
			for _, other in ipairs(parts:GetChildren()) do
				if other.Name:sub(1, 3) == "Pen" then
					local away = (other:GetBoundingBox().Position - glow.Position).Magnitude
					if not gap or away < gap then
						nearest, gap = other, away
					end
				end
			end
			if nearest and gap < 30 then
				if nearest ~= pen then
					log(("Hen Herding: my number says %s but the glowing floor is at %s; using the glow"):format(pen and pen.Name or "no pen", nearest.Name))
				end
				pen = nearest
			end
		end
		-- em-84: every pen's `Floor` carries an `owner` (the player) and `number` (hens in it,
		-- counted by the server). The owner settles whose pen it is.
		for _, other in ipairs(parts and parts:GetChildren() or {}) do
			local floor = other.Name:sub(1, 3) == "Pen" and other:FindFirstChild("Floor")
			local owner = floor and floor:FindFirstChild("owner")
			if owner and owner.Value == localPlayer then
				if other ~= pen then
					log(("Hen Herding: the floor that names me as owner is %s, not %s; using it"):format(other.Name, pen and pen.Name or "no pen"))
				end
				pen = other
			end
		end
		log(("Hen Herding: my pen is %s (player number %s, glow %s)"):format(pen and pen.Name or "?", tostring(number), glow and "found" or "not found"))
		if not hens or not pen then
			round.detail = "could not find my pen"
			log("Hen Herding: no pen for player number " .. tostring(number))
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		local function flatten(vector)
			return Vector3.new(vector.X, 0, vector.Z)
		end
		-- em-84. USER: "make sure the chickens/hens actually go into the pen. also if someone
		-- is already chasing a hen it's only going to run from them. not from me too." Why they
		-- did not go in: the pen was measured by the box round the whole model, which includes
		-- the two fence wings beside the gate (27 x 49), so "in the pen" was anything within 22
		-- studs of its middle and the hen was dropped while still outside, and the gate was put
		-- 11 studs out from where it is. The real pen is its `Floor` (23 x 23), fenced on three
		-- sides (`Bound`); the fourth side has a gate about 9 studs wide in its middle (between
		-- `AA` and `CC`). So: in the pen = on the floor, the gate is the middle of the open side,
		-- and a hen is walked to a point straight out from the gate and then straight in.
		local boxes = {}
		for _, other in ipairs(parts:GetChildren()) do
			if other.Name:sub(1, 3) == "Pen" then
				local floor = other:FindFirstChild("Floor")
				if floor and floor:IsA("BasePart") then
					boxes[other] = { floor = floor }
				else
					local frame, size = other:GetBoundingBox()
					boxes[other] = { at = frame.Position, half = math.min(size.X, size.Z) / 2 }
				end
			end
		end
		local function penned(point)
			for other, box in pairs(boxes) do
				if box.floor then
					local at = box.floor.CFrame:PointToObjectSpace(point)
					if math.abs(at.X) < box.floor.Size.X / 2 - 0.5 and math.abs(at.Z) < box.floor.Size.Z / 2 - 0.5 then
						return other
					end
				elseif (flatten(point) - flatten(box.at)).Magnitude < box.half - 2 then
					return other
				end
			end
			return nil
		end
		local floor = pen:FindFirstChild("Floor")
		local inside, depth, outward
		if floor and floor:IsA("BasePart") then
			inside = flatten(floor.Position)
			depth = math.min(floor.Size.X, floor.Size.Z) / 2
			-- The three fences: two face each other, the third is the back. The gate is opposite it.
			local back = Vector3.zero
			for _, bound in ipairs(pen:GetChildren()) do
				if bound.Name == "Bound" and bound:IsA("BasePart") then
					back += flatten(bound.Position) - inside
				end
			end
			if back.Magnitude > 3 then
				outward = -back.Unit
				-- Square to the floor: whichever of its four sides that points nearest to.
				local best
				for _, side in ipairs({ floor.CFrame.RightVector, -floor.CFrame.RightVector, floor.CFrame.LookVector, -floor.CFrame.LookVector }) do
					local level = flatten(side)
					if level.Magnitude > 0.5 and (not best or level.Unit:Dot(outward) > best:Dot(outward)) then
						best = level.Unit
					end
				end
				outward = best or outward
			end
		end
		if not outward then
			local sum, count = Vector3.zero, 0
			for _, other in ipairs(parts:GetChildren()) do
				if other.Name:sub(1, 3) == "Pen" then
					sum += other:GetBoundingBox().Position
					count += 1
				end
			end
			local frame, size = pen:GetBoundingBox()
			inside = inside or flatten(frame.Position)
			depth = depth or math.min(size.X, size.Z) / 2
			outward = (flatten(sum / math.max(count, 1)) - inside).Unit
		end
		local mouth = inside + outward * depth
		local approach = mouth + outward * 12
		log(("Hen Herding: floor %s, gate at %d, %d facing %.1f, %.1f"):format(floor and "found" or "NOT found", mouth.X, mouth.Z, outward.X, outward.Z))
		-- Who each hen is running from: the first player to come within range holds it until
		-- they are well away again.
		local chaser = {}
		local function chasers()
			for _, hen in ipairs(hens:GetChildren()) do
				local at = hen:FindFirstChild("Walker")
				if at then
					local where = flatten(at.Position)
					local holder = chaser[hen]
					local holderPart = holder and holder.Character and holder.Character:FindFirstChild("HumanoidRootPart")
					if not holderPart or (flatten(holderPart.Position) - where).Magnitude > 26 then
						holder = nil
						local nearest = 20
						for _, player in ipairs(playersService:GetPlayers()) do
							local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
							local away = body and (flatten(body.Position) - where).Magnitude
							if away and away < nearest then
								holder, nearest = player, away
							end
						end
					end
					chaser[hen] = holder
				end
			end
		end
		local marker
		if EM.gui then
			marker = Instance.new("BillboardGui")
			marker.AlwaysOnTop, marker.Size, marker.StudsOffset = true, UDim2.fromOffset(200, 30), Vector3.new(0, 5, 0)
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency, text.Size, text.TextStrokeTransparency = 1, UDim2.fromScale(1, 1), 0
			text.Font, text.TextSize, text.TextColor3, text.Text = Enum.Font.GothamBold, 16, Color3.fromRGB(60, 255, 120), "▼ this hen"
			marker.Name = "HenMarker"
			text.Parent = marker
			marker.Parent = EM.gui
		end
		local target, since, brought, points = nil, 0, 0, 0
		local lost = 0
		local wasIn = {}
		-- em-169. USER 14 Dec 08:36: "and go around the hay bails when getting chickens". The bales
		-- are the models named Haybale in Parts (3 x 3 x 6, solid, often two side by side). When the
		-- straight line to where you are going passes through one, you go to a point beside it
		-- first, on the side the line already leans to.
		local bales = {}
		for _, object in ipairs(parts and parts:GetChildren() or {}) do
			if object.Name:lower():find("hay") then
				local at, size
				if object:IsA("Model") then
					local frame, box = object:GetBoundingBox()
					at, size = frame.Position, box
				elseif object:IsA("BasePart") then
					at, size = object.Position, object.Size
				end
				if at then
					table.insert(bales, { at = flatten(at), reach = math.max(size.X, size.Z) / 2 + 2.6 })
				end
			end
		end
		local detours = 0
		local lastBale
		local function around(from, to)
			local span = flatten(to - from)
			local length = span.Magnitude
			if length < 1 then
				return to
			end
			local way = span / length
			local best, bestAlong, bestOff
			for _, bale in ipairs(bales) do
				local offset = bale.at - from
				local along = offset:Dot(way)
				if along > -bale.reach and along < length then
					local off = offset - way * along
					if off.Magnitude < bale.reach and (not bestAlong or along < bestAlong) then
						best, bestAlong, bestOff = bale, along, off
					end
				end
			end
			if not best then
				lastBale = nil
				return to
			end
			if lastBale ~= best then
				lastBale = best
				detours += 1
			end
			local sideways = Vector3.new(-way.Z, 0, way.X)
			local sign = bestOff:Dot(sideways) > 0 and -1 or 1
			return best.at + sideways * sign * (best.reach + 1.5) + way * 1.5
		end
		local runningValue, timeUp = model:FindFirstChild("running"), model:FindFirstChild("timereached")
		local waits = 0
		while round.live() do
			local part = root()
			-- (em-169: the minigame's own `running` is false before the start and `timereached` true
			-- once the clock is out; nobody may move then, so neither does this.)
			if (runningValue and runningValue.Value == false) or (timeUp and timeUp.Value == true) or Move.held() then
				round.detail = "the game is not letting anybody move yet: waiting"
				waits += 1
				part = nil
			end
			if part then
				local me = flatten(part.Position)
				-- Count the ones that have gone into my pen.
				for _, hen in ipairs(hens:GetChildren()) do
					local walker = hen:FindFirstChild("Walker")
					if walker then
						local now = penned(walker.Position) == pen
						if now and not wasIn[hen] then
							brought += 1
							points += hen.Name == "dhen" and 3 or 1
						end
						wasIn[hen] = now
					end
				end
				chasers()
				local walker = target and target:FindFirstChild("Walker")
				local theirs = target and chaser[target] ~= nil and chaser[target] ~= localPlayer
				if target and (not walker or target.Parent ~= hens or penned(walker.Position) or theirs or os.clock() - since > 25) then
					if theirs then
						lost += 1
					end
					target = nil
				end
				if not target then
					local best
					for _, hen in ipairs(hens:GetChildren()) do
						local at = hen:FindFirstChild("Walker")
						-- Somebody else's hen runs from them only: not mine to move.
						if at and not penned(at.Position) and (chaser[hen] == nil or chaser[hen] == localPlayer) then
							local where = flatten(at.Position)
							-- Cheap = close to my pen's mouth, and not far for me to get behind.
							local cost = (where - approach).Magnitude + (where - me).Magnitude * 0.4 + 12
							-- A hen with somebody else already on it is not worth a fight.
							for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
								local rival = player ~= localPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
								if rival and (flatten(rival.Position) - where).Magnitude < 32 then
									cost += 25
								end
							end
							-- USER (em-75): "diamond ones are worth 3 points. regular ones are worth
							-- 1." (`dhen` is the diamond one.) Worth three times the walk.
							if hen.Name == "dhen" then
								cost /= 3
							end
							if not best or cost < best then
								best, target = cost, hen
							end
						end
					end
					since = os.clock()
					walker = target and target:FindFirstChild("Walker")
				end
				if target and walker then
					if marker then
						marker.Adornee = walker
						marker:FindFirstChildOfClass("TextLabel").Text = target.Name == "dhen" and "▼ DIAMOND hen (3)" or "▼ this hen"
					end
					local hen = flatten(walker.Position)
					-- Lined up with the mouth: straight in. Otherwise to the spot in front of it first.
					local off = hen - mouth
					local ahead = off:Dot(outward)
					local sideways = (off - outward * ahead).Magnitude
					-- In front of the gate and inside a narrow funnel to it: straight in, to the
					-- back of the floor. Anywhere else: first to the point straight out from the gate.
					local lined = ahead > -1 and sideways < 2.5 + math.max(ahead, 0) * 0.15
					local aim = (lined or (hen - approach).Magnitude < 3.5) and (inside - outward * (depth - 4)) or approach
					if ahead < 3 and sideways > 4 then
						-- Beside the gate against the fence: out to the front again.
						aim = approach
					end
					local push = hen - aim
					push = push.Magnitude > 0.5 and push.Unit or outward
					local behind = hen + push * (lined and 7 or 10)
					local mineOff = me - hen
					local angle = mineOff.Magnitude > 0.5 and math.deg(math.acos(math.clamp(mineOff.Unit:Dot(push), -1, 1))) or 0
					local go
					if angle > 55 and mineOff.Magnitude < 30 then
						-- On the wrong side: swing round it at a distance that does not move it.
						local turn = mineOff.Unit:Cross(push).Y >= 0 and 1 or -1
						local swing = math.rad(math.min(angle, 60)) * turn
						local unit = mineOff.Unit
						local turned = Vector3.new(unit.X * math.cos(swing) + unit.Z * math.sin(swing), 0, -unit.X * math.sin(swing) + unit.Z * math.cos(swing))
						go = hen + turned * 24
						round.detail = ("getting round behind a %shen (%d in the pen, %d points)"):format(target.Name == "dhen" and "diamond " or "", brought, points)
					else
						go = behind
						round.detail = ("pushing a %shen %d studs from the pen (%d in the pen, %d points)"):format(target.Name == "dhen" and "diamond " or "", (hen - mouth).Magnitude, brought, points)
					end
					go = around(me, go)
					Move.to(Vector3.new(go.X, part.Position.Y, go.Z))
				else
					if marker then
						marker.Adornee = nil
					end
					round.detail = ("no hens left to bring in (%d in the pen)"):format(brought)
				end
			end
			task.wait(0.08)
		end
		if marker then
			marker:Destroy()
		end
		local counted = floor and floor:FindFirstChild("number")
		log(("Hen Herding: %d hens went onto my floor, %d points; the game counts %s in my pen; gave up %d hens to other players"):format(brought, points, counted and tostring(counted.Value) or "?", lost))
	end

	-- Only One Path. USER: "for this minigame show me the path the whole time. esp it." The
	-- floor is map.tiles, 83 slabs named row + column ("7e"). Seen live with the path lit: 13
	-- of the tiles had no Script child and the rest had one, and those 13 (1e, 2c-2e, 3c, 4c,
	-- 5c, 7c, 7e, 8e, 9e, 10c, 13d among the ones listed) run from one side to the other, so
	-- the Script is what drops a wrong tile and a tile without one is the path. Those are
	-- boxed in green for the whole round. As a second opinion every tile seen lit while the
	-- path is being shown is remembered too, and used if a map has no such difference.
	EM.handlers["Only One Path"] = function(round)
		local model = round.model
		local map = model:WaitForChild("map", 8)
		local tiles = map and map:WaitForChild("tiles", 8)
		if not tiles then
			round.detail = "could not find the tiles"
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		local marks, lit = {}, {}
		local GREEN, AMBER = Color3.fromRGB(60, 255, 120), Color3.fromRGB(255, 200, 40)
		local function mark(tile, colour)
			local entry = marks[tile]
			if not entry and EM.gui then
				-- em-142: on the Chess map a tile is a Model of thin parts, not one slab (USER: "esp
				-- didn't show up for that path last minigame"; nothing was a BasePart, so nothing
				-- was counted). The box then hangs on its biggest part, sized to the whole tile.
				local anchor, size = tile, nil
				if tile:IsA("Model") then
					local best = 0
					anchor = nil
					for _, part in ipairs(tile:GetDescendants()) do
						if part:IsA("BasePart") then
							local spread = part.Size.X + part.Size.Y + part.Size.Z
							if spread > best then
								best, anchor = spread, part
							end
						end
					end
					if not anchor then
						return
					end
					local extents = tile:GetExtentsSize()
					local flat = anchor.CFrame:VectorToObjectSpace(extents)
					size = Vector3.new(math.abs(flat.X), math.abs(flat.Y), math.abs(flat.Z))
				else
					size = tile.Size
				end
				local box = Instance.new("BoxHandleAdornment")
				box.Adornee, box.AlwaysOnTop, box.ZIndex, box.Transparency = anchor, true, 5, 0.45
				box.Size = Vector3.new(math.max(size.X, 0.4), math.max(size.Y, 0.4), math.max(size.Z, 0.4)) + Vector3.new(0.3, 0.3, 0.3)
				box.Parent = EM.gui
				entry = { box = box }
				marks[tile] = entry
			end
			if entry then
				entry.box.Color3 = colour
			end
		end
		local logged = false
		while round.live() do
			local plain, total = {}, 0
			for _, tile in ipairs(tiles:GetChildren()) do
				if tile:IsA("BasePart") or tile:IsA("Model") then
					total += 1
					if not tile:FindFirstChildWhichIsA("Script", true) then
						table.insert(plain, tile)
					end
					local light = tile:FindFirstChildWhichIsA("SurfaceLight", true)
					if light and light.Enabled and light.Brightness > 0 then
						lit[tile] = true
					end
				end
			end
			-- "No script" only means something when it picks out a path, not every tile or none.
			local byScript = #plain >= 5 and #plain <= total * 0.5
			local shown = 0
			local wanted = {}
			if byScript then
				for _, tile in ipairs(plain) do
					wanted[tile] = GREEN
				end
			else
				for tile in pairs(lit) do
					if tile.Parent then
						wanted[tile] = AMBER
					end
				end
			end
			for tile, colour in pairs(wanted) do
				mark(tile, colour)
				shown += 1
			end
			for tile, entry in pairs(marks) do
				if not wanted[tile] or not tile.Parent then
					entry.box:Destroy()
					marks[tile] = nil
				end
			end
			if not logged and shown > 0 then
				logged = true
				local names = {}
				for tile in pairs(wanted) do
					table.insert(names, tile.Name)
				end
				table.sort(names, function(a, b)
					local one, two = tonumber(a:match("%d+")) or 0, tonumber(b:match("%d+")) or 0
					if one ~= two then
						return one < two
					end
					return a < b
				end)
				log(("Only One Path: %d of %d tiles marked (%s): %s"):format(shown, total, byScript and "tiles with no drop script" or "tiles seen lit", table.concat(names, " ")))
			end
			round.detail = shown > 0 and ("%d path tiles boxed in %s"):format(shown, byScript and "green" or "amber (seen lit)") or "watching for the path"
			task.wait(0.2)
		end
		for _, entry in pairs(marks) do
			entry.box:Destroy()
		end
	end

	-- Ring Diver. USER: "make a handler for this to swim into the circles and avoid the bombs";
	-- "the yellow/golden circles that spawn in give more points so prioritize those while
	-- avoiding the bombs and go for white circles if there isn't any gold ones". Everything
	-- comes down the Z axis at the swimmers, who stay in one flat sheet (camera fixed, looking
	-- along Z): `Rings` holds Ring (8 across), RingGold (10 across, unseen until it pops in)
	-- and Mine (a model, `Hitbox` 11 across). A ring that was taken is renamed "a". Each thing's
	-- speed is measured, so it is known when it reaches the sheet and where; the rings are
	-- chained by what can be swum to in time (gold counts five whites) and mines are kept
	-- SAFE studs away at the moment they pass. Written from the recorder's notes of one round:
	-- USER (em-81): "for ring diver movement is through WASD" (W up, S down). Steering way 1
	-- holds the same directions on the humanoid as those keys would; way 2 is the humanoid's
	-- own up/down; way 3 is real key presses. It moves on to the next when asked to go up or
	-- down for a second and nothing happened, and the log says which worked.
	EM.handlers["Ring Diver"] = function(round)
		local model = round.model
		local folder = model:WaitForChild("Rings", 8)
		if not folder then
			round.detail = "could not find the rings"
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		local SAFE, HORIZON = 10.5, 2.5
		local WORTH = { gold = 5, white = 1 }
		local tracks = {}
		local flow, top = nil, 0
		local mode, asked, askedFrom, switches = 1, 0, nil, 0
		local taken, missed = { gold = 0, white = 0 }, { gold = 0, white = 0 }
		local nearestMine, mineCount = math.huge, 0
		local low, high
		local previous, lastKeys = os.clock(), 0
		local lastHere, lastHereAt, steering, modeMoved = nil, 0, false, {}
		local planLooks, planRings, planChain = 0, 0, 0
		-- The camera looks along Z: when it looks towards +Z, D is -X on screen.
		local camera = workspace.CurrentCamera
		local sideFlip = camera ~= nil and camera.CFrame.RightVector.X < 0
		local centre = model:FindFirstChild("Centre")
		local DIRECTIONS = {}
		for step = 0, 15 do
			local angle = step / 16 * math.pi * 2
			table.insert(DIRECTIONS, Vector2.new(math.cos(angle), math.sin(angle)))
		end
		local function widen(point, pad)
			if not low then
				low, high = point - Vector2.new(pad, pad), point + Vector2.new(pad, pad)
			else
				low = Vector2.new(math.min(low.X, point.X - pad), math.min(low.Y, point.Y - pad))
				high = Vector2.new(math.max(high.X, point.X + pad), math.max(high.Y, point.Y + pad))
			end
		end
		if centre and centre:IsA("BasePart") then
			widen(Vector2.new(centre.Position.X, centre.Position.Y), 8)
		end
		while round.live() do
			local human, part = humanoid(), root()
			local now = os.clock()
			local dt = now - previous
			previous = now
			if human and part and human.Health > 0 then
				local position = part.Position
				local here = Vector2.new(position.X, position.Y)
				-- em-116. USER: "it should go for all of them every chance it gets. getting all of
				-- them is almost always possible. it's not tho." and "don't skip white ones for
				-- gold ones when both are gettable". That round's log: 11 of 14 gold and 15 of 21
				-- white, "I swam at up to 0", and 46 s in it changed steering way twice in two
				-- seconds and finished on single key taps. Two things were wrong. The swimmer is
				-- moved without any velocity on the part, so the speed read from it was always 0
				-- and every "can I get there in time" used a guessed, too-slow pace: rings that
				-- were reachable were written off. Speed is now measured from how far you actually
				-- moved. And one second of not rising (against the edge of the pool, or while you
				-- were steering) was taken for "this way of steering does not work": a way that
				-- has already moved you is now never dropped.
				if lastHere and now - lastHereAt >= 0.2 then
					local moved = (here - lastHere).Magnitude
					local speedNow = moved / (now - lastHereAt)
					if speedNow < 60 then
						if speedNow > top then
							top = speedNow
						end
						if steering then
							modeMoved[mode] = (modeMoved[mode] or 0) + moved
						end
					end
					lastHere, lastHereAt = here, now
				elseif not lastHere then
					lastHere, lastHereAt = here, now
				end
				-- (the best speed seen; before any is seen, the walking speed, which is what the swim uses)
				local pace = (top > 6 and top or math.max(human.WalkSpeed, 14)) * 0.95
				-- Where everything is and when it gets here.
				local rings, mines = {}, {}
				local alive = {}
				for _, child in ipairs(folder:GetChildren()) do
					local kind = (child.Name == "RingGold" and "gold") or (child.Name == "Ring" and "white") or (child.Name == "Mine" and "mine") or nil
					local body = child
					if kind == "mine" then
						body = child:FindFirstChild("Hitbox") or child:FindFirstChildWhichIsA("BasePart")
					end
					if kind and body and body:IsA("BasePart") then
						alive[child] = true
						local at = body.Position
						local track = tracks[child]
						if not track then
							track = { z = at.Z, t = now, kind = kind }
							tracks[child] = track
						elseif now - track.t >= 0.1 then
							local speed = (at.Z - track.z) / (now - track.t)
							if math.abs(speed) > 1 then
								track.speed = track.speed and (track.speed * 0.6 + speed * 0.4) or speed
								flow = flow and (flow * 0.9 + speed * 0.1) or speed
							end
							track.z, track.t = at.Z, now
						end
						local speed = track.speed or flow
						if speed and math.abs(speed) > 1 then
							local eta = (position.Z - at.Z) / speed
							local point = Vector2.new(at.X, at.Y)
							local away = (point - here).Magnitude
							if track.eta and track.eta > 0 and eta <= 0 and not track.done then
								-- It has just gone through the sheet: taken, missed, or how near a mine was.
								track.done = true
								if kind == "mine" then
									mineCount += 1
									nearestMine = math.min(nearestMine, away)
								elseif away <= body.Size.X / 2 then
									taken[kind] += 1
								else
									missed[kind] += 1
								end
							end
							track.eta = eta
							if kind == "mine" then
								local window = 9 / math.abs(speed) + 0.15
								if eta > -window and eta < HORIZON + 1.5 then
									table.insert(mines, { point = point, eta = eta, window = window })
								end
							elseif eta > 0.05 then
								widen(point, 3)
								table.insert(rings, { point = point, eta = eta, kind = kind, slack = body.Size.X / 2 - 1.5, seen = body.Transparency < 1 })
							end
						end
					end
				end
				for child, track in pairs(tracks) do
					if not alive[child] then
						if track.kind ~= "mine" and not track.done and track.eta and track.eta < 0.4 then
							-- Gone just before the sheet: the game took it away, so it was collected.
							taken[track.kind] += 1
						end
						tracks[child] = nil
					end
				end
				---How near a point gets to a mine while that mine is passing; `spot(t)` is where I am at t.
				local function clearance(spot)
					local worst = math.huge
					for _, mine in ipairs(mines) do
						if mine.eta < HORIZON then
							for _, shift in ipairs({ -1, -0.5, 0, 0.5, 1 }) do
								local when = math.max(mine.eta + shift * mine.window, 0)
								worst = math.min(worst, (spot(when) - mine.point).Magnitude)
							end
						end
					end
					return worst
				end
				-- The chain of rings worth most that can be swum, one after the other.
				table.sort(rings, function(a, b)
					return a.eta < b.eta
				end)
				local goal, goalWorth
				local chainCount = 0
				for index, ring in ipairs(rings) do
					ring.best = nil
					local blocked = false
					for _, mine in ipairs(mines) do
						if math.abs(mine.eta - ring.eta) < mine.window and (mine.point - ring.point).Magnitude < SAFE - 1 then
							blocked = true
							break
						end
					end
					if not blocked then
						local worth = WORTH[ring.kind] * (ring.seen and 1 or 0.6)
						if (ring.point - here).Magnitude - ring.slack <= pace * ring.eta then
							ring.best, ring.first, ring.count = worth, ring, 1
						end
						for before = 1, index - 1 do
							local other = rings[before]
							if other.best and (ring.point - other.point).Magnitude - ring.slack <= pace * (ring.eta - other.eta) and (not ring.best or other.best + worth > ring.best) then
								ring.best, ring.first, ring.count = other.best + worth, other.first, (other.count or 1) + 1
							end
						end
						if ring.best and (not goalWorth or ring.best > goalWorth + 0.01) then
							goal, goalWorth = ring.first, ring.best
							chainCount = ring.count or 1
						end
					end
				end
				local aim = goal and goal.point or (centre and centre:IsA("BasePart") and Vector2.new(centre.Position.X, centre.Position.Y)) or here
				if #rings > 0 then
					planLooks += 1
					planRings += #rings
					planChain += chainCount
				end
				-- The way to swim: straight at it unless a mine is in that, then the safe way that
				-- ends nearest to it.
				local reach = (aim - here).Magnitude
				local choices = { { direction = Vector2.zero, limit = 0 } }
				if reach > 0.6 then
					table.insert(choices, { direction = (aim - here).Unit, limit = reach, straight = true })
				end
				for _, direction in ipairs(DIRECTIONS) do
					table.insert(choices, { direction = direction, limit = pace * 0.8 })
				end
				local chosen, chosenScore, chosenClear
				for _, choice in ipairs(choices) do
					local function spot(when)
						return here + choice.direction * math.min(pace * when, choice.limit)
					end
					local clear = clearance(spot)
					local finish = spot(1)
					local score = -(finish - aim).Magnitude
					if choice.straight then
						score += 1.5
					end
					if clear < SAFE then
						score -= 1000 + (SAFE - clear) * 100
					end
					if low and (finish.X < low.X or finish.Y < low.Y or finish.X > high.X or finish.Y > high.Y) then
						score -= 200
					end
					if not chosenScore or score > chosenScore then
						chosen, chosenScore, chosenClear = choice, score, clear
					end
				end
				local direction = chosen.direction
				steering = direction.Magnitude > 0.1 and not Move.yours()
				if mode == 3 then
					-- Real key presses, a tenth of a second at a time.
					Move.steer(nil)
					if now - lastKeys >= 0.1 and direction.Magnitude > 0.1 then
						lastKeys = now
						if direction.Y > 0.38 then
							Move.key(Enum.KeyCode.W, 0.12)
						elseif direction.Y < -0.38 then
							Move.key(Enum.KeyCode.S, 0.12)
						end
						if direction.X > 0.38 then
							Move.key(sideFlip and Enum.KeyCode.A or Enum.KeyCode.D, 0.12)
						elseif direction.X < -0.38 then
							Move.key(sideFlip and Enum.KeyCode.D or Enum.KeyCode.A, 0.12)
						end
					end
				elseif Move.yours() then
					asked, askedFrom = 0, nil
				elseif direction.Magnitude < 0.1 then
					Move.steer(nil)
					asked, askedFrom = 0, nil
				else
					Move.steer(mode == 1 and Vector3.new(direction.X, 0, -direction.Y) or Vector3.new(direction.X, direction.Y, 0))
					-- Asked to go up or down for a second and did not: the other way of steering.
					if math.abs(direction.Y) > 0.6 then
						askedFrom = askedFrom or here.Y
						asked += dt
						if asked > 1 then
							if math.abs(here.Y - askedFrom) < 1 and switches < 2 and (modeMoved[mode] or 0) < 6 then
								mode += 1
								switches += 1
								log(("Ring Diver: asked to go %s for a second and moved %.1f studs; steering way %d now"):format(direction.Y > 0 and "up" or "down", math.abs(here.Y - askedFrom), mode))
							end
							asked, askedFrom = 0, nil
						end
					else
						asked, askedFrom = 0, nil
					end
				end
				round.detail = ("%s; %d rings and %d mines coming; got %d gold %d white")
					:format(goal and ("going for a %s ring %.0f studs off, here in %.1fs"):format(goal.kind, reach, goal.eta) or (chosenClear < SAFE + 3 and "getting out of a mine's way" or "waiting for a ring"), #rings, #mines, taken.gold, taken.white)
			end
			task.wait()
		end
		Move.steer(nil)
		log(("Ring Diver: gold %d taken %d missed, white %d taken %d missed; %d mines passed, nearest %.1f studs (hit under about 8); things came at %.0f studs/s, I swam at up to %.0f; steering way %d after %d changes; of the rings in view it planned to take %d%% on average; moved %d studs by way 1, %d by way 2")
			:format(taken.gold, missed.gold, taken.white, missed.white, mineCount, nearestMine == math.huge and -1 or nearestMine, math.abs(flow or 0), top, mode, switches, planRings > 0 and planChain / planRings * 100 or 0, modeMoved[1] or 0, modeMoved[2] or 0))
	end

	-- Blue Block Building. USER: "add an esp for the blocks that fall out of the sky." The
	-- blue blocks are parts named `bblock` (3 x 2 x 6, touched to pick up) dropped into
	-- `map.bspawners`; the one directly under the minigame's model is only the pattern they
	-- are copied from. Each gets a box that shows through everything and its distance over
	-- it: white while it is still falling, blue once it lies still. You fetch them yourself.
	EM.handlers["Blue Block Building"] = function(round)
		local model = round.model
		local holder = Instance.new("Folder")
		holder.Name = "EpicMinigamesBlocks"
		holder.Parent = EM.gui
		local marks = {}
		local most, seen, count = 0, {}, 0
		local BLUE, WHITE = Color3.fromRGB(40, 170, 255), Color3.fromRGB(255, 255, 255)
		while round.live() do
			local part = root()
			local map = model:FindFirstChild("map")
			local source = map and (map:FindFirstChild("bspawners") or map)
			local wanted, shown, nearestGap = {}, 0, math.huge
			for _, block in ipairs(source and source:GetDescendants() or {}) do
				if block.Name == "bblock" and block:IsA("BasePart") then
					wanted[block] = true
					shown += 1
					if not seen[block] then
						seen[block] = true
						count += 1
					end
					local mark = marks[block]
					if not mark then
						local box = Instance.new("BoxHandleAdornment")
						box.Adornee = block
						box.Size = block.Size + Vector3.new(0.6, 0.6, 0.6)
						box.Transparency = 0.3
						box.AlwaysOnTop = true
						box.ZIndex = 5
						box.Parent = holder
						local board = Instance.new("BillboardGui")
						board.Adornee = block
						board.AlwaysOnTop = true
						board.Size = UDim2.fromOffset(110, 24)
						board.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
						board.Parent = holder
						local text = Instance.new("TextLabel")
						text.BackgroundTransparency = 1
						text.Size = UDim2.fromScale(1, 1)
						text.Font = Enum.Font.GothamBold
						text.TextSize = 15
						text.TextStrokeTransparency = 0.3
						text.Parent = board
						mark = { box = box, board = board, text = text }
						marks[block] = mark
					end
					local falling = block.AssemblyLinearVelocity.Y < -3
					local colour = falling and WHITE or BLUE
					mark.box.Color3 = colour
					mark.text.TextColor3 = colour
					local gap = part and (block.Position - part.Position).Magnitude or 0
					mark.text.Text = (falling and "falling %d" or "%d"):format(gap)
					if not falling and gap < nearestGap then
						nearestGap = gap
					end
				end
			end
			for block, mark in pairs(marks) do
				if not wanted[block] then
					mark.box:Destroy()
					mark.board:Destroy()
					marks[block] = nil
				end
			end
			most = math.max(most, shown)
			round.detail = shown > 0 and ("%d blocks marked%s"):format(shown, nearestGap < math.huge and (", nearest %d studs"):format(nearestGap) or "") or "waiting for blocks to fall"
			task.wait(0.15)
		end
		holder:Destroy()
		log(("Blue Block Building: %d blocks marked over the round, %d at once at most"):format(count, most))
	end

	-- Big Bomb Boom. USER: "see if you can tell which one is the bomb" - no: the five
	-- detonators (`Map<n>.Ds.D1..D5`, each with Up / Active / Highlighted flags) are alike and
	-- the server only says what happened after a press (Coms "Bomb" { t = blew or not }).
	-- USER: "sure add that [a record of every press, to look for a pattern]. if it's luck
	-- anyways add a handler for it to pick a detonator at random. when it's my turn it should
	-- use A or D to move left or right and then spacebar to pick a detonator."
	--  * Every press seen, in any of the three groups, is written to EpicMinigames/bigbomb.csv:
	--    which detonators were offered, which one was lit when it was pressed, by whom, how
	--    many presses that group had had since its last bang, and whether it blew.
	--  * On my turn (`Map<n>.Chooser` is me): one of the offered detonators is picked at
	--    random, A or D is pressed until that one is the lit one (which way each key goes is
	--    learnt from what the first press does), then Space. A turn is 5 seconds; if the
	--    lit one cannot be told by 3.4 s in, Space goes on whatever is lit. Press a key
	--    yourself and it leaves that turn to you.
	EM.handlers["Big Bomb Boom"] = function(round)
		local model = round.model
		local coms = model:WaitForChild("Coms", 8)
		local FILE = "EpicMinigames/bigbomb.csv"
		local maps = {}
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("Model") and child:FindFirstChild("Ds") and child:FindFirstChild("Chooser") then
				maps[child] = { presses = 0, chooser = nil, offered = "", lit = 0 }
			end
		end
		local function detonators(map)
			local list = {}
			for _, item in ipairs(map.Ds:GetChildren()) do
				local index = tonumber(item.Name:match("%d+"))
				if index then
					table.insert(list, { index = index, item = item })
				end
			end
			table.sort(list, function(a, b)
				return a.index < b.index
			end)
			return list
		end
		local function flag(item, name)
			local value = item:FindFirstChild(name)
			return value ~= nil and value.Value == true
		end
		local noPress, noPressOut = 0, 0
		local function record(line)
			pcall(function()
				if isfile and isfile(FILE) then
					appendfile(FILE, line)
				else
					writefile(FILE, "time,group,player,offered,lit when pressed,press number since last bang,result,pressed\n" .. line)
				end
			end)
		end
		-- em-169: a turn that ends with no press at all (5 s ran out). Whether the game then
		-- puts that player out, presses for them or just moves on is not in the client's code,
		-- so it is written down: if not pressing costs nothing, that beats any pick.
		local function ended(map, state, gone, began, offered)
			task.delay(1.5, function()
				if (state.bombAt or 0) >= began or not gone.Parent then
					return
				end
				task.wait(2.5)
				local inFlag = gone:FindFirstChild("inround")
				local still = inFlag ~= nil and inFlag.Value == true
				noPress += 1
				if not still then
					noPressOut += 1
				end
				record(("%s,%s,%s,%s,0,%d,%s,0\n"):format(os.date("%Y-%m-%d %H:%M:%S"), map.Name, gone.Name, offered, state.presses, still and "no press: still in" or "no press: out"))
			end)
		end
		local function note(map)
			local state = maps[map]
			local who = map.Chooser.Value
			if who and who ~= state.chooser then
				if state.chooser then
					ended(map, state, state.chooser, state.turnAt or 0, state.offered)
				end
				-- A new turn: what is on offer now.
				state.chooser = who
				state.turnAt = os.clock()
				state.lit = 0
				local offered = {}
				for _, entry in ipairs(detonators(map)) do
					if flag(entry.item, "Active") then
						table.insert(offered, entry.index)
					end
				end
				state.offered = table.concat(offered, " ")
			elseif not who and state.chooser then
				ended(map, state, state.chooser, state.turnAt or 0, state.offered)
				state.chooserGone = state.chooser
				state.chooser = nil
			end
			for _, entry in ipairs(detonators(map)) do
				if flag(entry.item, "Highlighted") then
					state.lit = entry.index
				end
			end
		end
		local written, blew = 0, 0
		local connection = coms and coms.OnClientEvent:Connect(function(kind, data)
			if kind ~= "Bomb" or type(data) ~= "table" then
				return
			end
			local bomb = data.bomb
			local map = typeof(bomb) == "Instance" and bomb.Parent or nil
			local state = map and maps[map]
			if not state then
				return
			end
			state.presses += 1
			state.bombAt = os.clock()
			local who = state.chooser or state.chooserGone
			-- (Which one it was: the game walks the chooser to the pad `Cs.C<n>` in front of the
			-- detonator they have lit, so the nearest pad says which was pressed.)
			local pressed = 0
			local body = who and who.Character
			local standingAt = body and body:FindFirstChild("HumanoidRootPart")
			local pads = map:FindFirstChild("Cs")
			if standingAt and pads then
				local gap = 5
				for _, pad in ipairs(pads:GetChildren()) do
					local index = tonumber(pad.Name:match("^C(%d+)$"))
					if index and pad:IsA("BasePart") then
						local away = flat(pad.Position - standingAt.Position).Magnitude
						if away < gap then
							pressed, gap = index, away
						end
					end
				end
			end
			if who == localPlayer and state.lit > 0 then
				pressed = state.lit
			end
			record(("%s,%s,%s,%s,%d,%d,%s,%d\n"):format(os.date("%Y-%m-%d %H:%M:%S"), map.Name, who and who.Name or "?", state.offered, state.lit, state.presses, data.t and "BOOM" or "safe", pressed))
			written += 1
			if data.t then
				blew += 1
				state.presses = 0
			end
		end)
		local keyOf = {}
		local myPress, turns, picked = 0, 0, 0
		local function press(key)
			myPress = os.clock()
			Move.key(key, 0.05)
		end
		---A movement key that is down and was not pressed by this handler.
		local function yours()
			if os.clock() - myPress < 0.35 then
				return false
			end
			for _, key in ipairs({ Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Space, Enum.KeyCode.Left, Enum.KeyCode.Right }) do
				if userInputService:IsKeyDown(key) then
					return true
				end
			end
			return false
		end
		local turnOf, turnAt, want, left, nextAt
		while round.live() do
			local mineMap
			for map in pairs(maps) do
				if map.Parent then
					note(map)
					if map.Chooser.Value == localPlayer then
						mineMap = map
					end
				end
			end
			if mineMap then
				local now = os.clock()
				local list, offered = detonators(mineMap), {}
				for _, entry in ipairs(list) do
					if flag(entry.item, "Active") then
						table.insert(offered, entry)
					end
				end
				if turnOf ~= mineMap or not turnAt then
					-- My turn has just started.
					turnOf, turnAt, left = mineMap, now, false
					turns += 1
					want = #offered > 0 and offered[math.random(#offered)].index or nil
					nextAt = now + 0.45 + math.random() * 0.5
				end
				if yours() then
					left = true
				end
				local lit, litPlace, wantPlace
				for place, entry in ipairs(offered) do
					if flag(entry.item, "Highlighted") then
						lit, litPlace = entry.index, place
					end
					if entry.index == want then
						wantPlace = place
					end
				end
				round.detail = left and "your turn: left to you" or ("my turn: going for detonator %s (lit: %s)"):format(tostring(want), tostring(lit or "?"))
				if not left and now >= nextAt then
					local elapsed = now - turnAt
					if (lit and lit == want) or elapsed > 3.4 or not want then
						press(Enum.KeyCode.Space)
						picked += 1
						log(("Big Bomb Boom: turn %d, wanted detonator %s of [%s], pressed Space with %s lit, %.1fs into the turn"):format(turns, tostring(want), maps[mineMap].offered, tostring(lit or "none seen"), elapsed))
						left = true
					else
						-- Which key: the one known to go the right way, else try D and learn from it.
						local step = (litPlace and wantPlace) and (wantPlace > litPlace and 1 or -1) or 1
						local key = Enum.KeyCode.D
						if keyOf[step] then
							key = keyOf[step]
						elseif keyOf[-step] then
							key = keyOf[-step] == Enum.KeyCode.D and Enum.KeyCode.A or Enum.KeyCode.D
						end
						press(key)
						local before = litPlace
						task.wait(0.14 + math.random() * 0.1)
						local after
						for place, entry in ipairs(offered) do
							if flag(entry.item, "Highlighted") then
								after = place
							end
						end
						if before and after and after ~= before then
							-- (A jump of more than one place is the row wrapping round.)
							local went = after - before
							if math.abs(went) > 1 then
								went = -went
							end
							keyOf[went > 0 and 1 or -1] = key
						end
						nextAt = os.clock() + 0.05 + math.random() * 0.12
					end
				end
			else
				turnOf, turnAt = nil, nil
				round.detail = ("waiting for my turn (%d presses recorded)"):format(written)
			end
			task.wait(0.05)
		end
		if connection then
			connection:Disconnect()
		end
		log(("Big Bomb Boom: %d turns ended with no press, %d of those players were out afterwards"):format(noPress, noPressOut))
		log(("Big Bomb Boom: %d presses recorded to bigbomb.csv (%d bangs); my turns %d, picked for you %d; D goes %s"):format(written, blew, turns, picked, keyOf[1] == Enum.KeyCode.D and "up the numbers" or keyOf[-1] == Enum.KeyCode.D and "down the numbers" or "unknown"))
	end

	-- Mower Mania (team). USER: "make a handler for this. it should move me and mow the grass.
	-- make sure to move in between 2 grass sqaures so it mows both at the same time." Each
	-- team has a garden (`Red` / `Blue`) whose `Grasses` are tufts on a 4-stud grid; a mown
	-- tuft is renamed "a" and hidden. Your mower (`Mowers.<you>`, a 3-stud-wide `Hitbox`) is
	-- pushed in front of you and mows what it touches. The rows are taken two at a time: a
	-- lane is the line midway between two neighbouring rows, and walking along it puts the
	-- mower over both. It walks to the nearer end of the nearest lane that still has grass,
	-- mows to the other end, and takes the next; lanes a team-mate is working are left for
	-- last. Only walking, by Humanoid:MoveTo. Written from the recorder's notes of two rounds
	-- (the grid, the names), not yet watched live: the log says how it went.
	EM.handlers["Mower Mania"] = function(round)
		local model = round.model
		local function garden()
			local team = tostring(mine("team", ""))
			local named = model:FindFirstChild(team:sub(1, 1):upper() .. team:sub(2))
			if named and named:FindFirstChild("Grasses") then
				return named
			end
			-- Failing the name: the garden I am standing in.
			local part = root()
			local nearest, gap
			for _, child in ipairs(model:GetChildren()) do
				if child:IsA("Model") and child:FindFirstChild("Grasses") then
					local away = part and flat(child:GetBoundingBox().Position - part.Position).Magnitude or 0
					if not gap or away < gap then
						nearest, gap = child, away
					end
				end
			end
			return nearest
		end
		local mineIs
		local waited = os.clock()
		while round.live() and not mineIs and os.clock() - waited < 10 do
			mineIs = garden()
			if not mineIs then
				task.wait(0.3)
			end
		end
		local grasses = mineIs and mineIs:FindFirstChild("Grasses")
		if not grasses then
			round.detail = "could not find my team's grass"
			log("Mower Mania: no garden found for team " .. tostring(mine("team", "?")))
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		-- The grid: where the rows are (along Z) and how far apart.
		-- em-117. USER: "handler for the last minigame also doesn't work. the lawn mower one."
		-- That round's log: "garden Blue, 0 tufts". The garden was read the instant the round
		-- began, while the map was still arriving (the recorder's own look at the start of a
		-- round shows the same folder with 790 of its 907 tufts), so it found none, planned
		-- nothing and stood there. It now waits for the grass to be there and to stop growing
		-- (the same count twice, 0.6 s apart) before it reads the rows.
		do
			local before, since = -1, os.clock()
			while round.live() and os.clock() - since < 15 do
				local count = #grasses:GetChildren()
				if count > 0 and count == before then
					break
				end
				before = count
				round.detail = ("waiting for the grass to load (%d tufts so far)"):format(count)
				task.wait(0.6)
			end
			if os.clock() - since > 1.5 then
				log(("Mower Mania: waited %.1f s for the garden to load (%d tufts)"):format(os.clock() - since, #grasses:GetChildren()))
			end
		end
		local tufts = {}
		local lowZ, spacing = math.huge, nil
		local seenZ = {}
		for _, tuft in ipairs(grasses:GetChildren()) do
			if tuft:IsA("BasePart") then
				table.insert(tufts, tuft)
				lowZ = math.min(lowZ, tuft.Position.Z)
				seenZ[math.floor(tuft.Position.Z * 2 + 0.5) / 2] = true
			end
		end
		local levels = {}
		for z in pairs(seenZ) do
			table.insert(levels, z)
		end
		table.sort(levels)
		for index = 2, #levels do
			local step = levels[index] - levels[index - 1]
			if step > 1.5 and (not spacing or step < spacing) then
				spacing = step
			end
		end
		spacing = spacing or 4
		local startCount = 0
		for _, tuft in ipairs(tufts) do
			if tuft.Name == "Grass" then
				startCount += 1
			end
		end
		log(("Mower Mania: garden %s, %d tufts (%d unmown), rows %.1f studs apart"):format(mineIs.Name, #tufts, startCount, spacing))
		-- em-153. USER: "i think mower mania can be improved still." Watched live: a pass down
		-- lane 10 took its tufts from 57 to 31, so only ONE of the two rows was coming up. The
		-- sums say why: the mower's `Hitbox` is 3 studs wide and the two rows are 4 apart, each
		-- tuft 1 wide, so dead on the line between them the hitbox only just meets their edges,
		-- and a hair to either side it misses a whole row (and the lane then counted as "done"
		-- with a row standing, or the mower stalled at the garden's edge). The hitbox is yours
		-- (it is welded to you, and what it touches is worked out on this side), so it is made
		-- wider here by Config.EmMowerReach studs on each side: at the default 1.5 it is 6 wide
		-- and covers both rows fully. Wider still and a lane becomes three or four rows: the
		-- lanes are laid out for as many rows as the width really covers.
		local reachEach = math.clamp(tonumber(Config.EmMowerReach) or 0, 0, 8)
		local perLane = math.clamp(math.floor((3 + 2 * reachEach - 1) / spacing) + 1, 1, 6)
		if reachEach <= 0 then
			perLane = 2
		end
		local hitbox, hitboxSize
		local function widen()
			local mowers = model:FindFirstChild("Mowers")
			local mower = mowers and mowers:FindFirstChild(localPlayer.Name)
			local box = mower and mower:FindFirstChild("Hitbox")
			if box and box:IsA("BasePart") and reachEach > 0 then
				if box ~= hitbox then
					hitbox, hitboxSize = box, box.Size
				end
				local want = Vector3.new(hitboxSize.X + 2 * reachEach, hitboxSize.Y, hitboxSize.Z)
				if (box.Size - want).Magnitude > 0.05 then
					pcall(function()
						box.Size = want
					end)
				end
			end
		end
		log(("Mower Mania: mower made %.1f studs wider each side, so a lane is %d rows"):format(reachEach, perLane))
		local function laneOf(z)
			return math.floor(math.floor((z - lowZ) / spacing + 0.5) / perLane)
		end
		local function laneZ(lane)
			return lowZ + (lane * perLane + (perLane - 1) / 2) * spacing
		end
		local current, direction, entered
		local blocked = {}
		local lanesDone, stuckCount = 0, 0
		local lastSpot, lastMoved = nil, os.clock()
		-- em-102. USER: "handler for mowing isn't working." Watched live: in this minigame your
		-- WalkSpeed is 0 and the game itself pushes you along at a steady 7.5 studs a second
		-- (a BodyVelocity, BodyPosition and AlignOrientation named `power` on your root part),
		-- turning you to face the way you are steering. Humanoid:MoveTo does nothing at walk
		-- speed 0, so the handler stood at "walking to lane 1" all round with 0 lanes done.
		-- Now it steers: the direction to go is held on the humanoid on every frame, as a key
		-- would hold it. If the mower does not follow that for a second and a half, it falls
		-- back to pressing W, A, S and D for the same direction (worked out against the camera).
		local began = os.clock()
		local way, askedDir, askedAt, askedFrom = 1, nil, nil, nil
		-- em-134. USER: "lawn mower could be better still." (3 lanes in a round, "steering by keys" both
		-- times.) The game's own mower code was read at last (em-src/rec_MowerMania_client.lua): each frame
		-- it turns the mower towards Humanoid.MoveDirection and drives it at 7.5 studs a second, and only
		-- while the round's `running` flag is on. So holding a direction on the humanoid IS the control,
		-- exactly, in any direction. The "it did not move, use the keys" test was simply run during the
		-- countdown (`running` still off: nothing moves then whatever is pressed), so every round fell
		-- back to key taps: eight directions, dithered, wobbling off the line between the two rows. The
		-- test now waits for `running`, so the exact steering stays in use; the lane is joined in a curve
		-- (the mower turns at its own pace) instead of at a right angle; and it is never told to turn
		-- straight back on itself, which that code cannot do.
		local runFlag = model:FindFirstChild("running")
		local runningSince
		local travelled, onLaneTime, offLaneTime, lastAt, lastPos = 0, 0, 0, nil, nil
		local keysDown = {}
		local function key(code, down)
			if keysDown[code] ~= down then
				keysDown[code] = down
				if virtualInput then
					pcall(function()
						virtualInput:SendKeyEvent(down, code, false, game)
					end)
				end
			end
		end
		local function go(goal, from)
			local offset = flat(goal - from)
			local heading = offset.Magnitude > 0.3 and offset.Unit or nil
			do
				-- (Told to go exactly the way it came, the game's turning code has nothing to turn towards.)
				local body = root()
				local facing = body and flat(body.CFrame.LookVector)
				if heading and facing and facing.Magnitude > 0.1 and heading:Dot(facing.Unit) < -0.8 then
					local side = Vector3.new(-heading.Z, 0, heading.X)
					if side:Dot(facing.Unit) < 0 then
						side = -side
					end
					heading = (heading * 0.4 + side).Unit
				end
			end
			if Move.yours() and way == 1 then
				askedAt = nil
				return
			end
			if way == 1 then
				Move.steer(heading)
			else
				Move.steer(nil)
				local camera = workspace.CurrentCamera
				local forward, right = flat(camera.CFrame.LookVector), flat(camera.CFrame.RightVector)
				local ahead = heading and forward.Magnitude > 0.01 and heading:Dot(forward.Unit) or 0
				local side = heading and right.Magnitude > 0.01 and heading:Dot(right.Unit) or 0
				-- em-124. USER: "handler should collect better. collect two rows at the same time."
				-- A lane IS two rows (the line runs between them), but with the keys there were
				-- only eight directions to go in, so the mower wandered off the line and took
				-- one row. Each key is now held for the share of the time its part of the
				-- direction asks for (a slight lean is a key tapped a tenth of the time), which
				-- holds the line between the rows.
				local phase = (os.clock() * 9) % 1
				local function share(amount)
					return amount > 0.06 and amount >= phase * 0.9
				end
				key(Enum.KeyCode.W, share(ahead))
				key(Enum.KeyCode.S, share(-ahead))
				key(Enum.KeyCode.D, share(side))
				key(Enum.KeyCode.A, share(-side))
			end
			-- Is the mower going the way it is told?
			local now = os.clock()
			local held = (root() and root().Anchored) or (runFlag ~= nil and (not runningSince or now - runningSince < 1))
			if held or now - began < 5 then
				-- (still on the start pad: of course it has not moved. This check used to run
				-- during the countdown and switch to the keys two seconds into every round.)
				askedAt = nil
			elseif heading and way == 1 then
				if not askedAt or askedDir:Dot(heading) < 0.7 then
					askedAt, askedDir, askedFrom = now, heading, from
				elseif now - askedAt > 1.5 then
					local went = flat(from - askedFrom)
					if went.Magnitude < 2 or went.Unit:Dot(askedDir) < 0.3 then
						way = 2
						log(("Mower Mania: told to go one way for 1.5 s and went %.1f studs %s; pressing the keys instead"):format(went.Magnitude, went.Magnitude < 2 and "(hardly moved)" or "another way"))
					end
					askedAt = nil
				end
			end
		end
		local function halt()
			Move.steer(nil)
			for code, down in pairs(keysDown) do
				if down then
					key(code, false)
				end
			end
		end
		-- em-183. USER 18 Dec 08:45: "make this handler better. detect where grass still is and
		-- where the center of 2 are. turn better." Watched that round: the rows were paired off
		-- once (rows 1+2, 3+4, ...) and this garden has 31 rows, so the last "pair" was one row
		-- and a line outside the fence: it drove at the fence for the first 26 seconds. And
		-- every lane cost a long loop to get onto. Now:
		--  * which rows still have grass is read afresh all the time, and a lane is ANY two
		--    neighbouring rows with grass (more with a wider mower), driven exactly midway
		--    between them; the one picked is the one that mows the most grass for the distance,
		--    counting the turn, so at the end of a lane it takes the next rows over, not a
		--    far-off pair;
		--  * a lane ends when the mower's blade (not you, 3 studs behind it) has passed the
		--    last grass, and only the stretch that still has grass is driven;
		--  * turning follows how the game turns the mower (it swings a tenth of the way to
		--    where you steer every frame): straight across to the new line, then onto it,
		--    aiming from where the mower will be a moment from now, so it does not snake.
		local rowsN = 1
		for _, tuft in ipairs(tufts) do
			rowsN = math.max(rowsN, math.floor((tuft.Position.Z - lowZ) / spacing + 0.5) + 1)
		end
		local width = math.min(perLane, rowsN)
		while round.live() do
			local part, human = root(), humanoid()
			if part and human and human.Health > 0 then
				local me = part.Position
				local now = os.clock()
				if runFlag and runFlag.Value then
					runningSince = runningSince or now
				else
					runningSince = nil
				end
				if lastAt and runningSince then
					travelled += flat(me - lastPos).Magnitude
					if entered and current then
						onLaneTime += now - lastAt
					else
						offLaneTime += now - lastAt
					end
				end
				lastAt, lastPos = now, me
				widen()
				local facing = flat(part.CFrame.LookVector)
				facing = facing.Magnitude > 0.1 and facing.Unit or Vector3.new(1, 0, 0)
				-- The blade: that is what has to pass over the grass.
				local nose = hitbox and hitbox.Parent and hitbox.Position or (me + facing * 3)
				-- What is left, row by row.
				local rows, left = {}, 0
				for _, tuft in ipairs(tufts) do
					if tuft.Parent and tuft.Name == "Grass" then
						left += 1
						local at = tuft.Position
						local index = math.floor((at.Z - lowZ) / spacing + 0.5)
						local entry = rows[index]
						if not entry then
							entry = { xs = {} }
							rows[index] = entry
						end
						table.insert(entry.xs, at.X)
					end
				end
				---The grass on the rows of a lane: how much, from where to where, and how much
				---of it is still in front of the blade going one way.
				local function stretch(first, way)
					local count, low, high, ahead = 0, math.huge, -math.huge, 0
					for index = first, first + width - 1 do
						local entry = rows[index]
						if entry then
							for _, x in ipairs(entry.xs) do
								count += 1
								low, high = math.min(low, x), math.max(high, x)
								if way and (x - nose.X) * way > -0.8 then
									ahead += 1
								end
							end
						end
					end
					return count, low, high, ahead
				end
				-- Stuck against something in the garden: leave this lane alone for a while.
				if not lastSpot or flat(me - lastSpot).Magnitude > 1.2 then
					lastSpot, lastMoved = me, now
				elseif part.Anchored or now - began < 4 or (runFlag ~= nil and (not runningSince or now - runningSince < 1.5)) then
					lastMoved = now
				elseif current and now - lastMoved > 1.3 and not Move.yours() then
					blocked[current.first] = now + 8
					stuckCount += 1
					current, lastMoved = nil, now
				end
				if current then
					local count, _, _, ahead = stretch(current.first, direction)
					if count == 0 then
						lanesDone += entered and 1 or 0
						current = nil
					elseif entered and ahead == 0 then
						lanesDone += 1
						if count > 2 then
							round.rowsMissed = (round.rowsMissed or 0) + 1
							round.tuftsMissed = (round.tuftsMissed or 0) + count
						end
						current = nil
					end
				end
				if not current then
					local mates = {}
					for _, player in ipairs(playersService:GetPlayers()) do
						local body = player ~= localPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
						local team = player:FindFirstChild("team")
						if body and team and team.Value == mine("team", "") then
							table.insert(mates, body.Position)
						end
					end
					local best
					for first = 0, math.max(rowsN - width, 0) do
						if not (blocked[first] and blocked[first] > now) then
							local count, low, high = stretch(first, nil)
							if count > 0 then
								local z = lowZ + (first + (width - 1) / 2) * spacing
								local shared = 1
								for _, mate in ipairs(mates) do
									if math.abs(mate.Z - z) < spacing * (width / 2 + 0.2) and mate.X > low - 6 and mate.X < high + 6 then
										shared = 0.3
									end
								end
								for _, way in ipairs({ 1, -1 }) do
									local start = way == 1 and low or high
									-- How far the blade has to go before it is mowing: along, across,
									-- and a bit for having to come round.
									local travel = math.abs(nose.X - start) + math.abs(me.Z - z) * 1.15
									if facing.X * way < -0.3 and math.abs(me.Z - z) < 3 then
										travel += 9
									end
									local rate = count * shared / (travel + (high - low) + 4)
									if not best or rate > best then
										best = rate
										current = { first = first, z = z }
										direction = way
									end
								end
							end
						end
					end
					entered = false
				end
				if current then
					local count, low, high = stretch(current.first, nil)
					local z = current.z
					local from = direction == 1 and low or high
					local to = direction == 1 and high or low
					-- (The mower answers a quarter of a second late: aim from where it will be.)
					local soon = me + facing * 1.7
					local off = z - soon.Z
					local heading
					if not entered then
						local aligned = facing.X * direction > 0.55
						if math.abs(z - me.Z) < 2.2 and aligned and (from - nose.X) * direction > -6 then
							entered = true
						elseif math.abs(z - me.Z) < 1.2 and aligned then
							-- (Already on the line inside the lane: mow on from here.)
							entered = true
						elseif math.abs(off) > 3.2 then
							-- Straight across to the line, leaning along it so that the blade comes
							-- onto the line just before the first grass.
							local wantX = from - direction * 5.5
							local lean = math.clamp((wantX - me.X) / 5, -1.3, 1.3)
							heading = Vector3.new(lean, 0, off > 0 and 1 or -1)
						else
							-- Swing onto the line.
							heading = Vector3.new(direction * 3.2, 0, z - soon.Z)
						end
					end
					if entered then
						local reach = math.clamp(math.abs(to + direction - nose.X), 2.5, 6)
						heading = Vector3.new(direction * reach, 0, z - soon.Z)
					end
					go(me + heading.Unit * 6, me)
					round.detail = ("%s rows %d-%d (%d tufts, line at %.0f), %d left in the garden, %d lanes done"):format(entered and "mowing" or "turning onto", current.first + 1, current.first + width, count, z, left, lanesDone)
				else
					halt()
					round.detail = left == 0 and "all mown" or ("%d tufts left, none I can get to just now"):format(left)
				end
			end
			task.wait(0.03)
		end
		halt()
		if hitbox and hitbox.Parent and hitboxSize then
			pcall(function()
				hitbox.Size = hitboxSize
			end)
		end
		local remaining = 0
		for _, tuft in ipairs(tufts) do
			if tuft.Parent and tuft.Name == "Grass" then
				remaining += 1
			end
		end
		log(("Mower Mania: %d passes left tufts behind (%d tufts): a pass is %d rows, 0 means every row came up every time"):format(round.rowsMissed or 0, round.tuftsMissed or 0, perLane))
		log(("Mower Mania: moved %.0f studs in %.0f s of mowing time (%.1f studs/s; the mower's top speed is 7.5), %.0f s on a lane, %.0f s getting to one"):format(travelled, onLaneTime + offLaneTime, (onLaneTime + offLaneTime) > 0 and travelled / (onLaneTime + offLaneTime) or 0, onLaneTime, offLaneTime))
		log(("Mower Mania: %d of %d tufts mown by the team while it ran, %d lanes finished by me, stuck %d times, steering %s"):format(startCount - remaining, startCount, lanesDone, stuckCount, way == 1 and "by direction" or "by keys"))
	end

	-- Sharkbait. USER: "for this minigame esp the shark. if i'm the shark esp the players."
	-- One player is the shark (WorkspaceVals.controller is their name; the shark itself is
	-- the big part `shark`), everyone else is in a boat (`boats.boat_<name>`) with a harpoon.
	-- In a boat: the shark is lit red through the water with its distance and health
	-- (`sharkhealth`). As the shark: every player still in the round is lit, nearest shown first.
	EM.handlers["Sharkbait"] = function(round)
		local model = round.model
		local holder = Instance.new("Folder")
		holder.Name = "EpicMinigamesShark"
		holder.Parent = EM.gui
		local marks = {}
		local RED, ORANGE = Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 170, 40)
		local function mark(target, anchor, colour, lift)
			local entry = marks[target]
			if not entry then
				local glow = Instance.new("Highlight")
				glow.Adornee = target
				glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				glow.FillColor, glow.OutlineColor = colour, Color3.fromRGB(255, 255, 255)
				glow.FillTransparency = 0.45
				glow.Parent = holder
				local board = Instance.new("BillboardGui")
				board.Adornee = anchor
				board.AlwaysOnTop = true
				board.Size = UDim2.fromOffset(200, 26)
				board.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
				board.Parent = holder
				local text = Instance.new("TextLabel")
				text.BackgroundTransparency = 1
				text.Size = UDim2.fromScale(1, 1)
				text.Font = Enum.Font.GothamBold
				text.TextSize = 16
				text.TextColor3 = colour
				text.TextStrokeTransparency = 0.2
				text.Parent = board
				entry = { glow = glow, board = board, text = text }
				marks[target] = entry
			end
			return entry
		end
		local wasShark
		while round.live() do
			local part = root()
			local iAmShark = tostring(val("controller", "")) == localPlayer.Name
			if iAmShark ~= wasShark then
				wasShark = iAmShark
				log("Sharkbait: " .. (iAmShark and "I am the shark; marking the players" or ("the shark is " .. tostring(val("controller", "?")) .. "; marking it")))
			end
			local wanted = {}
			local shark = model:FindFirstChild("shark")
			if iAmShark then
				local list = {}
				for _, player in ipairs(playersService:GetPlayers()) do
					local body = player ~= localPlayer and player.Character
					local torso = body and body:FindFirstChild("HumanoidRootPart")
					local human = body and body:FindFirstChildOfClass("Humanoid")
					local inround = player:FindFirstChild("inround")
					if torso and human and human.Health > 0 and inround and inround.Value then
						local from = shark and shark:IsA("BasePart") and shark.Position or (part and part.Position) or torso.Position
						table.insert(list, { body = body, torso = torso, name = player.DisplayName, away = (torso.Position - from).Magnitude })
					end
				end
				table.sort(list, function(a, b)
					return a.away < b.away
				end)
				for index, item in ipairs(list) do
					if index > 30 then
						break
					end
					wanted[item.body] = true
					mark(item.body, item.torso, ORANGE, 5).text.Text = ("%s  %d"):format(item.name, item.away)
				end
				round.detail = ("I am the shark: %d players marked%s"):format(#list, list[1] and (", nearest %d studs"):format(list[1].away) or "")
			elseif shark and shark:IsA("BasePart") then
				wanted[shark] = true
				local away = part and (shark.Position - part.Position).Magnitude or 0
				local health = model:FindFirstChild("sharkhealth")
				mark(shark, shark, RED, 16).text.Text = ("SHARK  %d studs%s"):format(away, health and ("  hp %d"):format(health.Value) or "")
				round.detail = ("shark %d studs away%s"):format(away, health and (", health %d"):format(health.Value) or "")
			else
				round.detail = "no shark to be seen yet"
			end
			for target, entry in pairs(marks) do
				if not wanted[target] or not target.Parent then
					entry.glow:Destroy()
					entry.board:Destroy()
					marks[target] = nil
				end
			end
			task.wait(0.15)
		end
		holder:Destroy()
	end

	-- Mechanical Mayhem. USER: "make a handler for this. it should go around the circle and
	-- the goal is to avoid getting hit by the lazers. the lasers only appear sometimes
	-- though". Every map of it (Core, Sewer, Wireframe, ...) has a `mainspinner` that turns
	-- about the middle of the ring you stand on, carrying eight doors `laser1..8`: flat touch
	-- parts across the ring, invisible while off and shown while on. So the safe place is
	-- always the middle of the stretch between two doors, and that place travels round with
	-- the spinner: the handler walks you there and keeps you there, round and round. Doors
	-- are measured (where, how fast they turn) on every look. If the spinner ever turns
	-- faster than you can walk, it drops back through the door behind only while that door
	-- is off. Written from the recorder's notes of four rounds, not watched live.
	EM.handlers["Mechanical Mayhem"] = function(round)
		local model = round.model
		local spinner
		local waited = os.clock()
		while round.live() and not spinner and os.clock() - waited < 10 do
			spinner = model:FindFirstChild("mainspinner", true)
			if not spinner then
				task.wait(0.3)
			end
		end
		local lasers = {}
		for _, child in ipairs(spinner and spinner:GetChildren() or {}) do
			if child:IsA("BasePart") and child.Name:match("^laser%d+$") then
				table.insert(lasers, child)
			end
		end
		if #lasers < 2 then
			round.detail = "could not find the doors"
			log("Mechanical Mayhem: " .. #lasers .. " doors found; left to you")
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		-- The middle of the ring: the middle of the start spots, which sit on it.
		local centre, ringRadius
		local starts = model:FindFirstChild("starting") and model.starting:FindFirstChild("starts")
		if starts then
			local sum, count = Vector3.zero, 0
			for _, spot in ipairs(starts:GetChildren()) do
				if spot:IsA("BasePart") then
					sum += spot.Position
					count += 1
				end
			end
			if count >= 3 then
				local frame = starts:GetBoundingBox()
				centre = flat(frame.Position)
				local total = 0
				for _, spot in ipairs(starts:GetChildren()) do
					if spot:IsA("BasePart") then
						total += (flat(spot.Position) - centre).Magnitude
					end
				end
				ringRadius = total / count
			end
		end
		if not centre then
			centre = flat(spinner:GetBoundingBox().Position)
		end
		local function angleOf(position)
			local offset = flat(position) - centre
			return math.atan2(offset.Z, offset.X), offset.Magnitude
		end
		local function wrap(angle)
			return (angle + math.pi) % (2 * math.pi) - math.pi
		end
		local function isOn(laser)
			if laser.Transparency < 0.98 then
				return true
			end
			local shock = laser:FindFirstChildWhichIsA("ParticleEmitter")
			return shock ~= nil and shock.Enabled
		end
		local lastAngles, lastAt, turn = {}, os.clock(), 0
		local nearestOn, crossings, tooFast, onSeen = math.huge, 0, 0, 0
		local crossingNow = false
		local wasOn = {}
		-- em-111. USER: "i just got hit by a laser in this mode? handler is doing everything."
		-- That round's log: the spinner was faster than you can walk for 45 of 73 seconds
		-- (0.39 rad/s at radius 79 is 31 studs a second), a lit laser came within 0.2 studs,
		-- and the lasers came on 128 times - so each one blinks on and off every few seconds.
		-- It used to step back through a door whenever that door happened to be off and near,
		-- with no idea how long it would stay off. Now the blinking is timed: how long lasers
		-- stay on and stay off is measured as it happens, each door's coming off-spells are
		-- worked out from that, and the moment the door behind reaches you is CHOSEN - by
		-- running with the spin (latest), standing (sooner) or running against it (soonest) -
		-- to fall inside an off-spell with room either side. If no choice lands in one, it
		-- runs with the spin to put the meeting off and tries again.
		local timing, onTimes, offTimes = {}, {}, {}
		local timedCross, blindCross, noWindow = 0, 0, 0
		local quickCross = 0
		local function middleOf(list)
			if #list < 3 then
				return nil
			end
			local sorted = table.clone(list)
			table.sort(sorted)
			-- the usual length, and a cautious short one: the lower quarter, never under 0.6 of the usual
			local usual = sorted[math.ceil(#sorted / 2)]
			return usual, math.max(sorted[math.max(math.ceil(#sorted / 4), 1)], usual * 0.6), sorted[#sorted]
		end
		---The spells (seconds from now) in which this door's laser should be off, for the next 12 s.
		local function offSpells(laser, now)
			local record = timing[laser]
			local onFor, onLow = middleOf(onTimes)
			local offFor, offLow = middleOf(offTimes)
			local spells = {}
			if not record then
				return spells, false
			end
			local since = now - record.at
			if not (onFor and offFor) then
				-- Not timed yet: an off laser is trusted for a short while only.
				if not record.on then
					table.insert(spells, { 0, 0.5 })
				end
				return spells, false
			end
			-- (The shortest spells seen are used for "how long is it safe", the usual ones for "when next".)
			local clock
			if record.on then
				clock = math.max(onFor - since, 0) + 0.2
			else
				table.insert(spells, { 0, math.max(offLow - since - 0.2, 0) })
				clock = math.max(offFor - since, 0) + onFor + 0.2
			end
			while clock < 12 do
				table.insert(spells, { clock, clock + offLow - 0.4 })
				clock += offFor + onFor
			end
			return spells, true
		end
		log(("Mechanical Mayhem: %d doors, ring radius %s"):format(#lasers, ringRadius and ("%.0f"):format(ringRadius) or "unknown"))
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				-- Where the doors are and how fast they turn.
				local doors = {}
				local sumTurn, counted = 0, 0
				for _, laser in ipairs(lasers) do
					if laser.Parent then
						local angle = angleOf(laser.Position)
						if lastAngles[laser] and now - lastAt > 0.02 then
							sumTurn += wrap(angle - lastAngles[laser]) / (now - lastAt)
							counted += 1
						end
						lastAngles[laser] = angle
						local on = isOn(laser)
						if on and not wasOn[laser] then
							onSeen += 1
						end
						-- How long each laser stays on and off, as it happens.
						local record = timing[laser]
						if not record then
							timing[laser] = { on = on, at = now, fresh = true }
						elseif record.on ~= on then
							-- (em-113: a spell shorter than 0.35 s is the laser's fade or a flicker, not a
							-- real on or off; one of those as "the shortest off spell" emptied every window)
							if not record.fresh and now - record.at >= 0.35 then
								local list = record.on and onTimes or offTimes
								table.insert(list, now - record.at)
								if #list > 24 then
									table.remove(list, 1)
								end
							end
							record.on, record.at, record.fresh = on, now, false
						end
						wasOn[laser] = on
						table.insert(doors, { angle = angle, on = on, laser = laser })
					end
				end
				if counted > 0 then
					turn = turn * 0.7 + (sumTurn / counted) * 0.3
				end
				lastAt = now
				local mineAngle, mineRadius = angleOf(part.Position)
				local radius = ringRadius or mineRadius
				-- The door behind me and the door ahead of me, going round the way the angle grows.
				local behind, ahead, behindGap, aheadGap
				for _, door in ipairs(doors) do
					local off = wrap(door.angle - mineAngle)
					if door.on then
						nearestOn = math.min(nearestOn, math.abs(off) * mineRadius)
					end
					if off <= 0 and (not behindGap or off > behindGap) then
						behind, behindGap = door, off
					end
					if off > 0 and (not aheadGap or off < aheadGap) then
						ahead, aheadGap = door, off
					end
				end
				-- (With a door only on one side of the half circle, the other is the far one round.)
				if not behind then
					for _, door in ipairs(doors) do
						local off = wrap(door.angle - mineAngle) - 2 * math.pi
						if not behindGap or off > behindGap then
							behind, behindGap = door, off
						end
					end
				end
				if not ahead then
					for _, door in ipairs(doors) do
						local off = wrap(door.angle - mineAngle) + 2 * math.pi
						if not aheadGap or off < aheadGap then
							ahead, aheadGap = door, off
						end
					end
				end
				if not (behindGap and aheadGap) then
					-- em-105: the doors are taken away when they "stop" at the end; with none left
					-- there is nothing to measure (this stopped the handler with an error, 70 s
					-- into a round it then won).
					Move.stop()
					round.detail = "no doors left turning"
					task.wait(0.1)
					continue
				end
				local pace = math.max(human.WalkSpeed, 8)
				local need = math.abs(turn) * radius
				-- The middle of my stretch, as an offset round from me, a little ahead in time.
				local want = (behindGap + aheadGap) / 2 + turn * 0.3
				local margin = 4 / radius
				local state = "holding the middle"
				if need > pace * 0.92 then
					-- Cannot keep up: the door coming up from behind will reach me. Go with
					-- the turn to buy time; once that door is off and close, step back through it.
					tooFast += 1
					local chasing = turn > 0 and behind or ahead
					local chasingGap = turn > 0 and -behindGap or aheadGap
					local direction = turn > 0 and 1 or -1
					-- When will the door behind reach me, for each thing I can do, and is its laser
					-- off for the whole of that passing?
					local spells, timed = offSpells(chasing.laser, now)
					local gapStuds = math.max(chasingGap * radius, 0)
					local choices = {
						{ move = 1, speed = need - pace, name = "running with the spin" },
						{ move = 0, speed = need, name = "standing" },
						{ move = -1, speed = need + pace, name = "running back through the door" },
					}
					local pick, pickRoom
					for _, choice in ipairs(choices) do
						if choice.speed > 1 then
							local meet = gapStuds / choice.speed
							local half = 4 / choice.speed + 0.08
							for _, spell in ipairs(spells) do
								local room = math.min(meet - half - spell[1], spell[2] - (meet + half))
								if room > 0 and (not pickRoom or room > pickRoom) then
									pick, pickRoom = choice, room
								end
							end
						end
					end
					if pick then
						if gapStuds < 3 and not crossingNow then
							crossingNow = true
							crossings += 1
							if timed then
								timedCross += 1
							else
								blindCross += 1
							end
						elseif gapStuds > 8 then
							crossingNow = false
						end
						if pick.move > 0 then
							want = direction * math.max((turn > 0 and aheadGap or -behindGap) - margin, 0)
						elseif pick.move < 0 then
							want = -direction * (chasingGap + 10 / radius)
						else
							want = 0
						end
						state = ("%s: door reaches me in an off spell, %.1fs to spare"):format(pick.name, pickRoom)
					else
						-- em-113. USER: "last minigame handler is way worse than it was before." That
						-- round (out after 46 s): for 15 of the 18 too-fast seconds no timed moment was
						-- found, so it only ran with the spin - and a door that gains on you at a
						-- couple of studs a second takes seconds to pass over you, longer than any off
						-- spell, so it is certain to be lit while on you. The rule that won before
						-- em-111 is back for exactly this case: the door catching up is off right now
						-- and close, so turn and run back through it at once (a quarter of a second).
						noWindow += 1
						local record = timing[chasing.laser]
						local offFor = middleOf(offTimes)
						local crossIn = gapStuds / (need + pace) + 4 / (need + pace) + 0.1
						-- (when the blink is timed: only if it has enough of its off spell left)
						local stays = not (record and offFor) or (offFor - (now - record.at)) > crossIn
						if not chasing.on and stays and gapStuds < math.max(14, (need + pace) * 0.5) then
							want = -direction * (chasingGap + 10 / radius)
							state = "dropping back through a door that is off right now"
							if gapStuds < 3 and not crossingNow then
								crossingNow = true
								crossings += 1
								quickCross += 1
							end
						else
							crossingNow = gapStuds < 3 and crossingNow or false
							want = direction * math.max((turn > 0 and aheadGap or -behindGap) - margin, 0)
							state = "no safe moment for the door behind yet: running with the spin"
						end
					end
				else
					-- Never aim past a door.
					want = math.clamp(want, behindGap + margin, aheadGap - margin)
				end
				-- Walk round the ring, not across it: no more than a sixth of a turn at a time.
				local step = math.clamp(want, -0.5, 0.5)
				local aim = mineAngle + step
				local goal = centre + Vector3.new(math.cos(aim), 0, math.sin(aim)) * radius
				local away = flat(goal - part.Position).Magnitude
				if away > 1.2 then
					Move.to(Vector3.new(goal.X, part.Position.Y, goal.Z))
				else
					Move.stop()
				end
				local lit = 0
				for _, door in ipairs(doors) do
					if door.on then
						lit += 1
					end
				end
				round.detail = ("%s; %d of %d lasers on; doors %d and %d studs either side; spinner needs %d studs/s"):format(state, lit, #doors, -behindGap * radius, aheadGap * radius, need)
			end
			task.wait(0.05)
		end
		Move.stop()
		do
			local onFor, onLow = middleOf(onTimes)
			local offFor, offLow = middleOf(offTimes)
			log(("Mechanical Mayhem: %d doors dropped back through while off with no timed moment; blink samples on %d (usual %.1f, cautious %.1f), off %d (usual %.1f, cautious %.1f)"):format(quickCross, #onTimes, onFor or 0, onLow or 0, #offTimes, offFor or 0, offLow or 0))
		end
		log(("Mechanical Mayhem: lasers came on %d times; the nearest a lit one got was %.1f studs; let %d doors pass over me (%d timed, %d before the timing was known); spinner was too fast to follow for %.0f s, of which %.0f s with no safe moment in reach; last turn rate %.2f rad/s; lasers stay on about %.1f s and off about %.1f s"):format(onSeen, nearestOn == math.huge and -1 or nearestOn, crossings, timedCross, blindCross, tooFast * 0.05, noWindow * 0.05, turn, middleOf(onTimes) or -1, middleOf(offTimes) or -1))
	end

	-- Robot Rampage. USER: "make a handler for it that shoots at the closest robot. it should
	-- only shoot at it if it's on my screen or slightly off it. also it should shoot it in a
	-- legit manner but as if i was a very skilled human." From the game's own WeaponScript:
	-- the gun fires along the ground from you towards where the mouse points (Mouse.Hit,
	-- flattened to `bulletheight`), ten shots a second while the left button is held, and a
	-- shot lands at once on the first thing in the way (`Enemies` or the walls in
	-- `MouseTargetFilter.BulletsCanHit`). So this is done with the real mouse and nothing
	-- else: the pointer is moved onto the nearest robot that a shot can reach and that is on
	-- (or just off) the screen, and the left button is held while the pointer is on it. No
	-- message is sent and nothing of the game's is called. A new target is picked up after a
	-- short reaction time, the pointer travels there quickly but not instantly, and the
	-- button is let go when there is nothing to shoot. You do the walking. Needs the Roblox
	-- window in front. Written from the recorder's notes, not watched live.
	EM.handlers["Robot Rampage"] = function(round)
		local model = round.model
		local enemies = model:WaitForChild("Enemies", 8)
		local filter = model:FindFirstChild("MouseTargetFilter")
		local canHit = filter and filter:FindFirstChild("BulletsCanHit")
		local height = model:FindFirstChild("bulletheight")
		local holding, target, seenAt, lostAt = false, nil, 0, 0
		local kills, switches, heldTime, lastHealth = 0, 0, 0, {}
		local previous = os.clock()
		local reaction = 0.14
		local function release()
			if holding then
				holding = false
				if mouse1release then
					pcall(mouse1release)
				end
			end
		end
		if not (enemies and mousemoverel and mouse1press and mouse1release) then
			round.detail = "cannot move the mouse here; left to you"
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { enemies, canHit }
		local floorParams = RaycastParams.new()
		floorParams.FilterType = Enum.RaycastFilterType.Exclude
		floorParams.FilterDescendantsInstances = { localPlayer.Character, enemies }
		local gameMouse = localPlayer:GetMouse()
		local locked, trim = false, 0
		local pushOut, selfBlocked = 0, 0
		local aimFrames, aimError, onLine, movingFrames, movingOnLine = 0, 0, 0, 0, 0
		-- em-131. USER: "make this better. make sure it shoots at the right spot even if i'm
		-- moving account for all movement and bullet speet". The round's log: pointer on the
		-- robot's line 17% of the time, 42 degrees off on average. Dragging the real pointer
		-- round your character could not keep up with you and the camera both moving. The gun
		-- reads `Mouse.Hit`, so now the game is told the mouse points AT the robot: where the
		-- robot will be when the server acts on the shot (its own speed times the delay
		-- allowance; the shot itself lands at once, so there is no flight time to add). A line
		-- from wherever you are to that point goes through the robot, so your own movement
		-- cannot throw it off. The pointer is not moved at all. Dragging the pointer is kept
		-- only for an executor that cannot do this.
		local direct = EM.hookMouseHit and EM.hookMouseHit() or false
		local robotSpeed = setmetatable({}, { __mode = "k" })
		local directFrames = 0
		while round.live() do
			local now = os.clock()
			local dt = math.min(now - previous, 0.1)
			previous = now
			local part, human = root(), humanoid()
			local camera = workspace.CurrentCamera
			local front = direct or not isrbxactive or isrbxactive()
			if part and human and human.Health > 0 and camera and front then
				local level = height and height:IsA("BasePart") and height.Position.Y or part.Position.Y
				local from = Vector3.new(part.Position.X, level, part.Position.Z)
				local view = camera.ViewportSize
				-- The nearest robot a shot would reach, on the screen or just off it.
				local best, bestAway, bestPoint, bestAt
				-- the floor under you: the pointer is put on it
				local under = workspace:Raycast(part.Position, Vector3.new(0, -30, 0), floorParams)
				local floorY = under and under.Position.Y or (part.Position.Y - 3)
				for _, robot in ipairs(enemies:GetChildren()) do
					local body = robot:FindFirstChild("HumanoidRootPart") or robot:FindFirstChildWhichIsA("BasePart")
					local life = robot:FindFirstChildOfClass("Humanoid")
					if body and life and life.Health > 0 then
						local at = Vector3.new(body.Position.X, level, body.Position.Z)
						local away = (at - from).Magnitude
						local point, inFront = camera:WorldToViewportPoint(body.Position)
						local slack = 0.08
						local near = inFront and point.Z > 0 and point.X > -view.X * slack and point.X < view.X * (1 + slack) and point.Y > -view.Y * slack and point.Y < view.Y * (1 + slack)
						-- (The one already being shot keeps it unless another is clearly nearer.)
						local score = robot == target and away * 0.8 or away
						if near and away > 1 and (not bestAway or score < bestAway) then
							local hit = workspace:Raycast(from, at - from, params)
							if not hit or hit.Instance:IsDescendantOf(robot) or (hit.Position - from).Magnitude > away - 2 then
								best, bestAway, bestPoint = robot, score, Vector2.new(point.X, point.Y)
								bestAt = at
							end
						end
					end
				end
				for robot, health in pairs(lastHealth) do
					local life = robot.Parent == enemies and robot:FindFirstChildOfClass("Humanoid")
					if not life or life.Health <= 0 then
						if robot == target then
							kills += 1
						end
						lastHealth[robot] = nil
					end
				end
				if best ~= target then
					target = best
					locked, trim = false, 0
					if best then
						switches += 1
						seenAt = now
						-- A skilled player's reaction: a little over a tenth of a second, never the same twice.
						reaction = 0.11 + math.random() * 0.07
						lastHealth[best] = true
					else
						lostAt = now
					end
				end
				if target and bestAt and direct then
					local body = target:FindFirstChild("HumanoidRootPart") or target:FindFirstChildWhichIsA("BasePart")
					local velocity = body and body.AssemblyLinearVelocity or Vector3.zero
					velocity = Vector3.new(velocity.X, 0, velocity.Z)
					local kept = robotSpeed[target]
					kept = kept and kept:Lerp(velocity, math.clamp(dt * 12, 0, 1)) or velocity
					robotSpeed[target] = kept
					local delay = math.clamp((tonumber(Config.EmAimPing) or 80) / 1000, 0, 0.4)
					local lead = bestAt + kept * delay
					EM.shipAim = Vector3.new(lead.X, level, lead.Z)
					directFrames += 1
					aimFrames += 1
					onLine += 1
					if human.MoveDirection.Magnitude > 0.1 then
						movingFrames += 1
						movingOnLine += 1
					end
					round.detail = ("firing at the nearest robot, %d studs away, led by %.1f studs (%d down)"):format(bestAway, (kept * delay).Magnitude, kills)
				elseif direct then
					EM.shipAim = nil
					round.detail = ("firing; no robot in sight on screen (%d down)"):format(kills)
				elseif target and bestAt then
					-- em-114. USER: "it should still fire at the right spot even if i'm moving and my
					-- cursor should stay near my character still not be directly on the robots."
					-- The gun fires from you along the line to where the mouse points, so only the
					-- DIRECTION of the pointer from your character matters, not how far out it is.
					-- The pointer is kept on the ground a short way from your feet (a slider, 14
					-- studs by default) on the line to the robot. Each frame it is placed for where
					-- you will be a frame from now (your own speed), followed exactly once it is on
					-- the line (the smooth travel is only for changing target), and then checked:
					-- where the game says the mouse really points is compared with the line to the
					-- robot, and any angle left over is trimmed out.
					local velocity = part.AssemblyLinearVelocity
					local ahead = from + Vector3.new(velocity.X, 0, velocity.Z) * math.clamp(dt, 0.008, 0.05)
					local line = bestAt - ahead
					local dist = line.Magnitude
					if dist > 0.5 then
						local direction = line / dist
						local out = math.clamp((tonumber(Config.EmRobotAimStuds) or 14) + pushOut, 6, 48)
						-- (never past the robot itself)
						out = math.min(out, math.max(dist - 2, 4))
						local turned = CFrame.Angles(0, trim, 0):VectorToWorldSpace(direction)
						local ground = Vector3.new(ahead.X + turned.X * out, floorY, ahead.Z + turned.Z * out)
						local point = camera:WorldToViewportPoint(ground)
						local mouse = userInputService:GetMouseLocation()
						local offset = Vector2.new(math.clamp(point.X, 4, view.X - 4), math.clamp(point.Y, 4, view.Y - 4)) - mouse
						local miss = offset.Magnitude
						if now - seenAt >= reaction and point.Z > 0 then
							local move
							if locked then
								-- on the line: stay on it exactly, however you and the camera move
								move = offset
								local top = 9000 * dt
								if move.Magnitude > top then
									move = move.Unit * top
								end
							else
								-- a new target: most of the way there each frame, with a top speed
								move = offset * math.clamp(dt * 22, 0.08, 0.7)
								local top = 3200 * dt
								if move.Magnitude > top then
									move = move.Unit * top
								end
								if miss < 8 then
									locked = true
								end
							end
							if miss > 0.75 then
								mousemoverel(move.X, move.Y)
							end
						end
						-- Where the game says the pointer is, against the line to the robot.
						-- (aiming away from the camera, the line from the camera to a spot close behind
						-- you goes through your own body, and then the game's mouse is "on you" and the
						-- shot goes nowhere useful: the pointer is moved further out until it is clear)
						local over = gameMouse.Target
						if locked and over and localPlayer.Character and over:IsDescendantOf(localPlayer.Character) then
							pushOut = math.min(pushOut + 2, 30)
							selfBlocked += 1
						elseif pushOut > 0 and locked then
							pushOut = math.max(pushOut - dt * 2, 0)
						end
						local hit = gameMouse.Hit.Position
						local real = Vector3.new(hit.X - from.X, 0, hit.Z - from.Z)
						if locked and real.Magnitude > 2 then
							local want = Vector3.new(bestAt.X - from.X, 0, bestAt.Z - from.Z)
							local angle = math.atan2(real.X * want.Z - real.Z * want.X, real.X * want.X + real.Z * want.Z)
							-- how wide the robot is, seen from here: inside that the shot lands
							local width = math.atan2(1.6, math.max(want.Magnitude, 1))
							aimFrames += 1
							aimError += math.abs(angle)
							if math.abs(angle) <= width then
								onLine += 1
							end
							if human.MoveDirection.Magnitude > 0.1 then
								movingFrames += 1
								if math.abs(angle) <= width then
									movingOnLine += 1
								end
							end
							if miss < 3 and math.abs(angle) > 0.012 then
								trim = math.clamp(trim - angle * 0.35, -0.5, 0.5)
							end
						end
					end
					round.detail = ("firing; pointer kept by you on the line to the nearest robot, %d studs away (%d down)"):format(bestAway, kills)
				else
					round.detail = ("firing; no robot in sight on screen (%d down)"):format(kills)
				end
				-- em-97. USER: "instead of starting to fire only once the pointer is there. fire
				-- 24/7 or basically 24/7". The button is held for the whole round, target or not;
				-- only the aim waits for a reaction time.
				if not holding then
					holding = true
					pcall(mouse1press)
				end
				heldTime += dt
			else
				release()
				target = nil
				EM.shipAim = nil
				round.detail = front and "waiting" or "click the Roblox window: the mouse is only moved while it is in front"
			end
			task.wait()
		end
		release()
		EM.shipAim = nil
		if direct then
			log(("Robot Rampage: shots sent straight at the led robot for %d frames (pointer not moved)"):format(directFrames))
		end
		log(("Robot Rampage: %d robots went down while aimed at, %d targets taken, trigger held %.0f s; pointer on the robot's line %d%% of the aimed time (%d%% while you were moving, %d%% of the time), off by %.1f degrees on average; pointer pushed out %d times because your own character was under it"):format(kills, switches, heldTime, aimFrames > 0 and onLine / aimFrames * 100 or 0, movingFrames > 0 and movingOnLine / movingFrames * 100 or 0, aimFrames > 0 and movingFrames / aimFrames * 100 or 0, aimFrames > 0 and math.deg(aimError / aimFrames) or 0, selfBlocked))
	end

	-- Lava Forecast. USER: "make a handler for this that moves me to safe spots. aka spots
	-- where lava isn't falling". Every blob is a `lavarain` model straight under the
	-- minigame's model: `lavashadow` is the disc on the ground where it will land (12 across)
	-- and `lava` the 12-stud blob falling onto it (it kills on touch). So where and when each
	-- one lands is known: its shadow, and its height over how fast it is falling. The ground
	-- you can stand on is surveyed once (a grid over the start area, edges left out); the
	-- handler then keeps you on the spot that is furthest from every blob about to land,
	-- counting the walk there (a blob still high up can be walked under), and stays put when
	-- where you are is already good. Written from the recorder's notes, not watched live.
	EM.handlers["Lava Forecast"] = function(round)
		local model = round.model
		local REACH, STEP = 9.5, 4
		local cells
		local tracks = {}
		local target
		local moves, nearest, landed = 0, math.huge, 0
		-- em-106. USER: "it didn't avoid the lava falling from the sky that last game". The
		-- log said "0 blobs landed, changed spot 0 times": it never saw one. That round was on
		-- the Digsite map, where the blobs are named `lavaraindigsite`, not `lavarain` as on the
		-- two maps this was written from. A blob is now known by what it is made of (a model
		-- holding a `lava` part), whatever the map calls it.
		local everSeen = false
		local function isRain(child)
			if child.Name:sub(1, 8) == "lavarain" then
				return true
			end
			return child:IsA("Model") and child:FindFirstChild("lava") ~= nil and (child:FindFirstChild("lavashadow") ~= nil or #child:GetChildren() <= 3)
		end
		local function survey(part)
			local starts = model:FindFirstChild("starting") and model.starting:FindFirstChild("starts")
			local frame, size
			if starts and #starts:GetChildren() >= 3 then
				frame, size = starts:GetBoundingBox()
			else
				frame, size = CFrame.new(part.Position), Vector3.new(50, 1, 50)
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local ignore = { localPlayer.Character }
			for _, child in ipairs(model:GetChildren()) do
				if isRain(child) or child.Name == "starting" or child.Name == "eggos" or child.Name == "storm" then
					table.insert(ignore, child)
				end
			end
			for _, player in ipairs(playersService:GetPlayers()) do
				if player.Character then
					table.insert(ignore, player.Character)
				end
			end
			params.FilterDescendantsInstances = ignore
			local function floorAt(x, z)
				local hit = workspace:Raycast(Vector3.new(x, frame.Position.Y + 8, z), Vector3.new(0, -16, 0), params)
				return hit and hit.Instance.CanCollide and hit.Position or nil
			end
			local found = {}
			local halfX, halfZ = size.X / 2 + 8, size.Z / 2 + 8
			for x = -halfX, halfX, STEP do
				for z = -halfZ, halfZ, STEP do
					local wx, wz = frame.Position.X + x, frame.Position.Z + z
					local at = floorAt(wx, wz)
					-- Not on an edge: there has to be floor a little way off on every side too.
					if at and floorAt(wx + 3, wz) and floorAt(wx - 3, wz) and floorAt(wx, wz + 3) and floorAt(wx, wz - 3) then
						table.insert(found, at)
					end
				end
			end
			return found
		end
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				if not cells then
					cells = survey(part)
					log(("Lava Forecast: %d places to stand found"):format(#cells))
				end
				local here = flat(part.Position)
				local feet = part.Position.Y - 3
				-- Every blob: where it lands and in how many seconds.
				local blobs = {}
				local alive = {}
				for _, child in ipairs(model:GetChildren()) do
					if isRain(child) then
						everSeen = true
						local lava, shadow = child:FindFirstChild("lava"), child:FindFirstChild("lavashadow")
						if lava and lava:IsA("BasePart") then
							alive[child] = true
							local track = tracks[child]
							if not track then
								track = { y = lava.Position.Y, t = now, speed = 0 }
								tracks[child] = track
							elseif now - track.t > 0.08 then
								local speed = (track.y - lava.Position.Y) / (now - track.t)
								track.speed = track.speed * 0.5 + speed * 0.5
								track.y, track.t = lava.Position.Y, now
							end
							local spot = flat(shadow and shadow:IsA("BasePart") and shadow.Position or lava.Position)
							local ground = shadow and shadow:IsA("BasePart") and shadow.Position.Y or feet
							local drop = lava.Position.Y - lava.Size.Y / 2 - (ground + 5)
							-- (Falling speed not known yet: assume it is quick.)
							local eta = drop <= 0 and 0 or drop / math.max(track.speed, 40)
							table.insert(blobs, { spot = spot, eta = eta, reach = math.max(lava.Size.X, lava.Size.Z) / 2 + 3.5 })
							local away = (spot - here).Magnitude
							if eta < 0.15 then
								nearest = math.min(nearest, away)
								if not track.down then
									track.down = true
									landed += 1
								end
							end
						end
					end
				end
				for child in pairs(tracks) do
					if not alive[child] then
						tracks[child] = nil
					end
				end
				---How clear a point is of the blobs that are down or land between `from` and `to` seconds from now.
				local function clearance(point, from, to)
					local best = math.huge
					for _, blob in ipairs(blobs) do
						if blob.eta <= to and blob.eta >= from - 1.2 then
							best = math.min(best, (blob.spot - point).Magnitude - blob.reach)
						end
					end
					return best
				end
				if #blobs > 0 and #cells > 0 then
					local pace = math.max(human.WalkSpeed, 8)
					local choices = table.clone(cells)
					table.insert(choices, part.Position)
					local bestCell, bestScore, bestClear
					for _, cell in ipairs(choices) do
						local point = flat(cell)
						local away = (point - here).Magnitude
						local arrive = away / pace
						-- Safe when I get there and for the two seconds after; later ones count a little.
						local clear = clearance(point, arrive, arrive + 2)
						local later = clearance(point, arrive + 2, arrive + 5)
						if clear > 0 and away > 3 then
							-- The walk there: each part of it at the moment I would be on it.
							for _, share in ipairs({ 0.15, 0.35, 0.55, 0.75, 0.9 }) do
								local when = arrive * share
								clear = math.min(clear, clearance(here:Lerp(point, share), when - 0.1, when + 0.5))
							end
						end
						local score = math.min(clear, 16) * 10 + math.min(later, 16) * 3 - away * 0.8
						if clear < 1 then
							score -= 1000 + (1 - clear) * 100
						end
						if target and (point - flat(target)).Magnitude < 2 then
							score += 14
						end
						if not bestScore or score > bestScore then
							bestCell, bestScore, bestClear = cell, score, clear
						end
					end
					if bestCell then
						if not target or (flat(bestCell) - flat(target)).Magnitude > 2 then
							moves += 1
						end
						target = bestCell
						local away = (flat(target) - here).Magnitude
						round.detail = ("%d blobs; %s, nearest landing %.0f studs clear"):format(#blobs, away > 1.5 and ("%d studs from the safe spot"):format(away) or "on the safe spot", math.max(bestClear, 0))
						if away > 1.3 then
							Move.to(Vector3.new(target.X, part.Position.Y, target.Z))
						else
							Move.stop()
						end
					end
				elseif #blobs == 0 then
					round.detail = "no lava falling"
				else
					round.detail = "no ground found to stand on; left to you"
				end
			end
			task.wait(0.05)
		end
		Move.stop()
		if not everSeen then
			local names = {}
			for _, child in ipairs(model:GetChildren()) do
				if child:IsA("Model") and #names < 14 then
					table.insert(names, child.Name)
				end
			end
			log("Lava Forecast: NO lava was ever seen. Models in this map: " .. table.concat(names, ", "))
		end
		log(("Lava Forecast: %d blobs landed, the nearest %.1f studs from me (it reaches about 9.5); changed spot %d times"):format(landed, nearest == math.huge and -1 or nearest, moves))
	end

	-- Treacherous Tiles (em-169). USER 14 Dec 07:51: "make a handler for this minigame that walks
	-- off platforms that are about to sink and onto safe ones."
	-- From the game's client module (em-src/rec_TreacherousTiles_client.lua) and the live model:
	-- the floor is `Tiles`, 17 models named 1..17, each a 25 x 25 tile with a Vector3Value
	-- `oposition` (where it rests). The server names the tiles that are about to go in
	-- `platformevent(_, tiles, tweenTime, flickerGap, hold)`: their middle disc (`circlepart`)
	-- blinks red three times for `hold - 0.07` s, they sink 15 studs (20 on one map) over
	-- `tweenTime`, stay down for `hold`, and come back up. So the tiles that will sink are known
	-- the instant the warning starts, with the exact time left.
	-- The handler walks only (no jumps of position): when the tile you are on is named, it picks
	-- the nearest tile that is not named and is up, reached over tiles that will still be there
	-- while you cross them, and walks to the nearest point inside it. While nothing under you is
	-- named it keeps you off the outer rim of your tile.
	EM.handlers["Treacherous Tiles"] = function(round)
		local model = round.model
		local tiles = model:WaitForChild("Tiles", 8)
		local event = model:WaitForChild("platformevent", 8)
		if not (tiles and event) then
			log("Treacherous Tiles: the tiles or their event were not found; left to you.")
			return
		end
		local named = {}
		local warnings, moves, caught, lastGoal, stuckSince = 0, 0, 0, nil, nil
		local connection = event.OnClientEvent:Connect(function(_, list, tween, _, hold)
			if type(list) ~= "table" then
				return
			end
			local now = os.clock()
			tween, hold = tonumber(tween) or 1, tonumber(hold) or 2
			warnings += 1
			for _, tile in pairs(list) do
				if typeof(tile) == "Instance" then
					named[tile] = { at = now, drop = now + hold - 0.07, back = now + hold * 2 + tween * 2 + 0.4 }
				end
			end
			if warnings <= 3 then
				log(("Treacherous Tiles: warning %d names %d tiles, %.1f s to get off, down for %.1f s"):format(warnings, #list, hold - 0.07, hold + tween))
			end
		end)
		-- em-169: the game also keeps a Sound in the Tiles folder; taking it for a tile stopped
		-- the handler with an error at the first look (11:20, out after 12 s).
		local function every()
			local list = {}
			for _, tile in ipairs(tiles:GetChildren()) do
				if tile:IsA("PVInstance") then
					table.insert(list, tile)
				end
			end
			return list
		end
		-- em-171: on the Ignis map every tile's `oposition` is 0, 0, 0, so every tile was taken
		-- to sit at the world's origin, none was ever found under you and the handler never
		-- moved (13:30, out after 30 s). The middle of each tile is now read from the tile
		-- itself (its bounding box, taken while it is up), with `oposition` used only when it
		-- agrees with that.
		local centres = {}
		local function centreNow(tile)
			if tile:IsA("Model") then
				return tile:GetBoundingBox().Position
			end
			return tile:GetPivot().Position
		end
		local function rest(tile)
			local known = centres[tile]
			local current = centreNow(tile)
			if not known then
				known = current
				local value = tile:FindFirstChild("oposition")
				if value and value:IsA("Vector3Value") and flat(value.Value - current).Magnitude < 6 then
					known = Vector3.new(value.Value.X, current.Y, value.Value.Z)
				end
				centres[tile] = known
			elseif current.Y > known.Y then
				-- (Highest seen is "up".)
				known = Vector3.new(known.X, current.Y, known.Z)
				centres[tile] = known
			end
			return known
		end
		local function isUp(tile)
			return math.abs(centreNow(tile).Y - rest(tile).Y) < 1
		end
		---"safe": up and not named. "going": named but still up for at least `need` seconds. "gone" otherwise.
		local function state(tile, now, need)
			local mark = named[tile]
			if mark and now > mark.back then
				named[tile] = nil
				mark = nil
			end
			if not mark then
				return isUp(tile) and "safe" or "gone"
			end
			if now + need < mark.drop then
				return "going"
			end
			return "gone"
		end
		local function tileAt(position)
			local best, bestGap
			for _, tile in ipairs(every()) do
				local at = rest(tile)
				local dx, dz = math.abs(position.X - at.X), math.abs(position.Z - at.Z)
				if dx <= 12.6 and dz <= 12.6 then
					local gap = math.max(dx, dz)
					if not bestGap or gap < bestGap then
						best, bestGap = tile, gap
					end
				end
			end
			return best
		end
		---Can the straight line from `from` to `to` be walked: every step over a tile that will still be up.
		local function walkable(from, to, now, speed)
			local span = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
			local steps = math.max(1, math.ceil(span.Magnitude / 3))
			for index = 1, steps do
				local point = from + span * (index / steps)
				local tile = tileAt(point)
				if not tile then
					return false
				end
				local reachIn = span.Magnitude * (index / steps) / speed
				local found = state(tile, now, reachIn + 0.25)
				if found == "gone" then
					return false
				end
			end
			return true
		end
		while round.live() do
			local part, human = root(), humanoid()
			if part and human and human.Health > 0 then
				local now = os.clock()
				local speed = math.max(human.WalkSpeed, 8)
				local mine = tileAt(part.Position)
				local mineState = mine and state(mine, now, 0) or "gone"
				if mine and named[mine] and now >= named[mine].drop and now < named[mine].drop + 0.1 and not named[mine].told then
					named[mine].told = true
					caught += 1
					log("Treacherous Tiles: still on a tile as it sank.")
				end
				if mine and mineState == "safe" then
					-- nothing to flee: stay off the rim, where a neighbour's sinking edge is one slip away
					local at = rest(mine)
					local dx, dz = part.Position.X - at.X, part.Position.Z - at.Z
					if math.max(math.abs(dx), math.abs(dz)) > 8.5 then
						Move.to(Vector3.new(at.X + math.clamp(dx, -6, 6), part.Position.Y, at.Z + math.clamp(dz, -6, 6)))
					end
					lastGoal = nil
					round.detail = ("on a safe tile, %d warnings so far"):format(warnings)
				else
					local best, bestCost, bestPoint
					for _, tile in ipairs(every()) do
						if tile ~= mine and state(tile, now, 0) == "safe" then
							local at = rest(tile)
							local point = Vector3.new(math.clamp(part.Position.X, at.X - 7, at.X + 7), part.Position.Y, math.clamp(part.Position.Z, at.Z - 7, at.Z + 7))
							local gap = (Vector3.new(point.X - part.Position.X, 0, point.Z - part.Position.Z)).Magnitude
							local cost = gap + (walkable(part.Position, point, now, speed) and 0 or 200)
							if not bestCost or cost < bestCost then
								best, bestCost, bestPoint = tile, cost, point
							end
						end
					end
					if best then
						if lastGoal ~= best then
							lastGoal = best
							moves += 1
							stuckSince = nil
						end
						Move.to(bestPoint)
						-- the tiles have a raised rim: hop it if it stops you
						local flat = Vector3.new(part.AssemblyLinearVelocity.X, 0, part.AssemblyLinearVelocity.Z).Magnitude
						if flat < 2 and human.FloorMaterial ~= Enum.Material.Air and not Move.yours() then
							stuckSince = stuckSince or now
							if now - stuckSince > 0.25 then
								stuckSince = nil
								Move.leap(human)
							end
						else
							stuckSince = nil
						end
						local left = mine and named[mine] and (named[mine].drop - now) or 0
						round.detail = ("leaving tile %s for tile %s (%.1f s left%s)"):format(mine and mine.Name or "?", best.Name, math.max(left, 0), bestCost >= 200 and ", no clear way" or "")
					else
						round.detail = "every tile is named or down"
					end
				end
			end
			runService.Heartbeat:Wait()
		end
		connection:Disconnect()
		log(("Treacherous Tiles: %d warnings, %d moves to another tile, on a tile as it sank %d times; walking only"):format(warnings, moves, caught))
	end

	-- Sweeping Singe (em-169). USER 14 Dec 07:54: "for this minigame have it move me to a spot where
	-- the floor isn't heating up. don't move 24/7 just calculate where it's going to end up or move
	-- after it stops or is about to stop."
	-- From the game's own client scripts (em-src/rec_SweepingSinge_*.lua) and the recorder's
	-- snapshot of the model: the hot shape is the one model in Gameplay.CurrentSpin (a quarter,
	-- a half, two opposite quarters or three quarters of the round floor). The server sends
	-- `RoundOn.SpinningEvent(shape, RotationValue, finalAngle, seconds)`: the shape turns about
	-- `SpinCentre` for `seconds`, stops at exactly `finalAngle` degrees, blinks four times
	-- (0.96 s) and then burns for 3.3 s. What kills is the shape's `Hitbox` parts. So where the
	-- fire will be is known the moment the spin STARTS: the hitboxes as they sit now, turned to
	-- finalAngle about the centre.
	-- One decision per spin, at its start: if where you stand will be clear of the fire by 5 studs,
	-- you are left alone; otherwise you are walked, once, to the nearest spot that will be clear
	-- by 8, and then left alone again. Just before the fire lights it is checked once more.
	EM.handlers["Sweeping Singe"] = function(round)
		local model = round.model
		local gameplay = model:WaitForChild("Gameplay", 8)
		local roundOn = gameplay and gameplay:WaitForChild("RoundOn", 8)
		local event = roundOn and roundOn:WaitForChild("SpinningEvent", 8)
		local centre = gameplay and gameplay:WaitForChild("SpinCentre", 8)
		if not (event and centre and centre:IsA("BasePart")) then
			log("Sweeping Singe: the spin event or the centre was not found; left to you.")
			return
		end
		local zones, pending, goal = {}, nil, nil
		local spins, walks, burnsInside = 0, 0, 0
		local function clearance(position)
			local least = math.huge
			for _, zone in ipairs(zones) do
				local at = zone.frame:PointToObjectSpace(position)
				local dx, dz = math.abs(at.X) - zone.half.X, math.abs(at.Z) - zone.half.Z
				local out
				if dx <= 0 and dz <= 0 then
					out = math.max(dx, dz)
				else
					out = math.sqrt(math.max(dx, 0) ^ 2 + math.max(dz, 0) ^ 2)
				end
				least = math.min(least, out)
			end
			return least
		end
		---Nearest place on the floor that the fire will miss by `want` studs (or the clearest there is).
		local function safeSpot(from, want)
			local middle = centre.Position
			local best, bestGap, clearest, clearestBy
			for x = -39, 39, 3 do
				for z = -39, 39, 3 do
					local reach = math.sqrt(x * x + z * z)
					if reach <= 40 and reach >= 5 then
						local spot = Vector3.new(middle.X + x, from.Y, middle.Z + z)
						local by = clearance(spot)
						if by >= want then
							local gap = (spot - from).Magnitude
							if not bestGap or gap < bestGap then
								best, bestGap = spot, gap
							end
						end
						if not clearestBy or by > clearestBy then
							clearest, clearestBy = spot, by
						end
					end
				end
			end
			return best or clearest, best and want or clearestBy
		end
		local connection = event.OnClientEvent:Connect(function(shape, _, final, seconds)
			if typeof(shape) ~= "Instance" or type(final) ~= "number" then
				return
			end
			seconds = tonumber(seconds) or 3
			local now = os.clock()
			local turned = centre.CFrame * CFrame.Angles(0, math.rad(final), 0)
			local current = shape:GetPivot()
			local list = {}
			for _, part in ipairs(shape:GetChildren()) do
				if part:IsA("BasePart") and part.Name:sub(1, 6) == "Hitbox" then
					table.insert(list, { frame = turned * current:ToObjectSpace(part.CFrame), half = Vector3.new(part.Size.X / 2, 0, part.Size.Z / 2) })
				end
			end
			if #list == 0 then
				return
			end
			zones = list
			spins += 1
			pending = { n = spins, final = final, seconds = seconds, burnAt = now + seconds + 0.96, endAt = now + seconds + 0.96 + 3.3, shape = shape.Name }
		end)
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if pending and part and human and human.Health > 0 then
				if not pending.decided then
					pending.decided = true
					local by = clearance(part.Position)
					if by >= 5 then
						goal = nil
						log(("Sweeping Singe: spin %d (%s) stops at %d degrees in %.1f s; where you stand will be clear by %.0f studs: staying"):format(pending.n, pending.shape, math.floor(pending.final % 360 + 0.5), pending.seconds, by))
					else
						local spot, clear = safeSpot(part.Position, 8)
						goal = spot
						walks += 1
						log(("Sweeping Singe: spin %d (%s) stops at %d degrees in %.1f s; the fire will be %s you: walking %.0f studs to a spot clear by %.0f"):format(pending.n, pending.shape, math.floor(pending.final % 360 + 0.5), pending.seconds, by < 0 and "under" or "too near", spot and (spot - part.Position).Magnitude or -1, clear or -1))
					end
				elseif not pending.rechecked and now >= pending.burnAt - 0.9 then
					-- about to light: pushed or steered back in since the decision?
					pending.rechecked = true
					if not goal and clearance(part.Position) < 3 then
						goal = safeSpot(part.Position, 6)
						walks += 1
					end
				end
				if not pending.lit and now >= pending.burnAt then
					pending.lit = true
					local by = clearance(part.Position)
					if by < 0 then
						burnsInside += 1
						log(("Sweeping Singe: the fire lit with you %.0f studs inside it"):format(-by))
					end
				end
				if goal then
					local flat = Vector3.new(goal.X - part.Position.X, 0, goal.Z - part.Position.Z).Magnitude
					if flat > 1.5 then
						Move.to(Vector3.new(goal.X, part.Position.Y, goal.Z))
						round.detail = ("walking %.0f studs out of where the fire will be (lights in %.1f s)"):format(flat, math.max(pending.burnAt - now, 0))
					else
						goal = nil
					end
				else
					round.detail = now < pending.burnAt and ("clear by %.0f studs; fire in %.1f s"):format(clearance(part.Position), pending.burnAt - now) or "fire is on; standing clear"
				end
				if now > pending.endAt + 0.2 then
					pending, goal = nil, nil
				end
			elseif not pending then
				round.detail = ("waiting for the next spin (%d so far)"):format(spins)
			end
			runService.Heartbeat:Wait()
		end
		connection:Disconnect()
		log(("Sweeping Singe: %d spins, walked clear %d times, inside the fire as it lit %d times"):format(spins, walks, burnsInside))
	end

	-- Train Trouble (em-169). USER 14 Dec 08:05: "move to the left right or center depending on
	-- where the things are" ... "for the train minigame".
	-- From the recorder's snapshots of four maps and a live look: you stand on the roof of a
	-- train that does not move; the scenery slides past it, and with it come models named
	-- leftpostN / rightpostN / bothpostN. What kills are their parts that carry a touch script
	-- (non-solid, some invisible): a left post covers the left side AND the middle of the roof,
	-- a right post the right side and the middle, a both-post leaves only a gap in the middle.
	-- Nothing is assumed from the names: for each post that is coming, the handler takes its
	-- touch parts that are at body height, lays them across the roof's width, and stands you
	-- in the widest part that none of them cover. It moves sideways only, once per post, when
	-- the post is about three seconds away, and then stands still until the post has gone by.
	EM.handlers["Train Trouble"] = function(round)
		local model = round.model
		local starting = model:WaitForChild("starting", 8)
		local starts = starting and (starting:FindFirstChild("starts") or starting:FindFirstChild("nstarts"))
		local tracks = {}
		local handled, moved, crossed = 0, 0, 0
		local goalSide, current = nil, nil
		local function touchParts(post, feetY)
			local list = {}
			for _, part in ipairs(post:GetDescendants()) do
				if part:IsA("BasePart") and part:FindFirstChildOfClass("TouchTransmitter") then
					local low, high = part.Position.Y - part.Size.Y / 2, part.Position.Y + part.Size.Y / 2
					if high > feetY - 0.5 and low < feetY + 6.5 then
						table.insert(list, part)
					end
				end
			end
			return list
		end
		---Half-width of a part along a world direction.
		local function extent(part, direction)
			local frame, size = part.CFrame, part.Size / 2
			return math.abs(frame.RightVector:Dot(direction)) * size.X + math.abs(frame.UpVector:Dot(direction)) * size.Y + math.abs(frame.LookVector:Dot(direction)) * size.Z
		end
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				-- follow every post: where it is and how it is moving
				for _, child in ipairs(model:GetChildren()) do
					if child:IsA("Model") and child.Name:lower():find("post") then
						local at = child:GetPivot().Position
						local track = tracks[child]
						if not track then
							tracks[child] = { at = at, time = now, velocity = Vector3.zero }
						elseif now - track.time > 0.05 then
							local velocity = (at - track.at) / (now - track.time)
							track.velocity = track.velocity:Lerp(Vector3.new(velocity.X, 0, velocity.Z), 0.5)
							track.at, track.time = at, now
						end
					end
				end
				for post in pairs(tracks) do
					if not post.Parent then
						tracks[post] = nil
					end
				end
				-- the next one to reach you
				local nextPost, nextEta, forward
				for post, track in pairs(tracks) do
					local speed = track.velocity.Magnitude
					if speed > 3 and not track.done then
						local way = track.velocity.Unit
						local gap = (part.Position - track.at):Dot(way)
						if gap > -20 then
							local eta = gap / speed
							if not nextEta or eta < nextEta then
								nextPost, nextEta, forward = post, eta, way
							end
						else
							track.done = true
						end
					end
				end
				if nextPost and nextEta < 3.2 then
					local track = tracks[nextPost]
					local side = Vector3.new(-forward.Z, 0, forward.X)
					local mine = part.Position:Dot(side)
					if current ~= nextPost then
						current = nextPost
						handled += 1
						-- the roof's width: the spawn spots, a little wider
						local low, high = math.huge, -math.huge
						for _, spot in ipairs(starts and starts:GetChildren() or {}) do
							if spot:IsA("BasePart") then
								local value = spot.Position:Dot(side)
								low, high = math.min(low, value), math.max(high, value)
							end
						end
						if low == math.huge then
							low, high = mine - 6, mine + 6
						end
						low, high = math.min(low - 0.5, mine), math.max(high + 0.5, mine)
						local feetY = part.Position.Y - part.Size.Y / 2 - human.HipHeight
						local blocked = {}
						for _, piece in ipairs(touchParts(nextPost, feetY)) do
							local middle, half = piece.Position:Dot(side), extent(piece, side) + 2
							table.insert(blocked, { middle - half, middle + half })
						end
						-- the spot furthest from anything blocked
						local best, bestRoom
						for step = 0, 24 do
							local value = low + (high - low) * step / 24
							local room = math.huge
							for _, range in ipairs(blocked) do
								local out = math.max(range[1] - value, value - range[2])
								room = math.min(room, out)
							end
							-- (ties go to where you already are)
							if not bestRoom or room > bestRoom + 0.01 or (math.abs(room - bestRoom) <= 0.01 and math.abs(value - mine) < math.abs(best - mine)) then
								best, bestRoom = value, room
							end
						end
						local here = math.huge
						for _, range in ipairs(blocked) do
							here = math.min(here, math.max(range[1] - mine, mine - range[2]))
						end
						local share = (best - low) / math.max(high - low, 0.1)
						local where = share < 0.34 and "one side" or (share > 0.66 and "the other side" or "the middle")
						if here >= 1.5 then
							goalSide = nil
							log(("Train Trouble: %s in %.1f s: where you stand is clear by %.1f studs: staying"):format(nextPost.Name, nextEta, here == math.huge and 99 or here))
						else
							goalSide = best
							moved += 1
							log(("Train Trouble: %s in %.1f s covers where you stand: moving %.1f studs to %s (clear by %.1f)"):format(nextPost.Name, nextEta, math.abs(best - mine), where, bestRoom == math.huge and 99 or bestRoom))
						end
						track.blocked = blocked
					end
					if goalSide then
						local off = goalSide - mine
						if math.abs(off) > 0.6 then
							Move.to(part.Position + side * off)
						else
							goalSide = nil
						end
					end
					-- as it goes by: was it over you?
					if not track.judged and nextEta <= 0 then
						track.judged = true
						for _, range in ipairs(track.blocked or {}) do
							if mine > range[1] + 2 and mine < range[2] - 2 then
								crossed += 1
								log(("Train Trouble: %s went by with you under it"):format(nextPost.Name))
								break
							end
						end
					end
					round.detail = ("%s in %.1f s; %s"):format(nextPost.Name, math.max(nextEta, 0), goalSide and "moving aside" or "standing clear")
				else
					round.detail = ("waiting for the next post (%d so far)"):format(handled)
				end
			end
			runService.Heartbeat:Wait()
		end
		log(("Train Trouble: %d posts, moved aside %d times, under one as it passed %d times; sideways walking only"):format(handled, moved, crossed))
	end

	-- Hard-Pressed (em-169). USER 14 Dec 08:14: "make a handler for this that moves out of the way
	-- of the crusher" (the round before: out after 36 s with no handler).
	-- From the recorder's snapshots of three maps: you stand on a conveyor under a row of five
	-- presses (`map.presses.press1..5`, 12 studs apart). Each press has a plate `a` (11 x 11,
	-- hanging about 14 studs up) and two values the server sets: `ready` (true while it is idle)
	-- and `kills` (true while it is coming down or down). In the snapshots a press that had been
	-- called showed ready=false / kills=true with its plate only 1 to 4 studs into its fall, so
	-- the values change at the START of a press's stroke, before the plate is anywhere near you.
	-- The plates cover the conveyor's width, so the way out is along the row: when the press
	-- over you is called (or its plate is seen moving), you are walked to the middle of the
	-- nearest press that is idle and up. Otherwise it only walks to undo the conveyor's drift,
	-- when you have slid more than 3 studs from the middle of the press you are under.
	EM.handlers["Hard-Pressed"] = function(round)
		local model = round.model
		local map = model:WaitForChild("map", 8)
		local folder = map and map:WaitForChild("presses", 8)
		if not folder then
			log("Hard-Pressed: the presses were not found; left to you.")
			return
		end
		task.wait(0.5)
		local presses = {}
		-- em-170: on the Arctic map the plate is not called `a` (every part of a press is
		-- "Part"), so no press was found and you were left on your own (11:51, out after 21 s).
		-- Without an `a`, the plate is the lowest part of the press that is as wide as the
		-- conveyor (at least 8 x 8 seen from above).
		local function plateOf(press)
			local named = press:FindFirstChild("a")
			if named and named:IsA("BasePart") then
				return named
			end
			local best, bottom
			for _, piece in ipairs(press:GetDescendants()) do
				if piece:IsA("BasePart") and piece.Transparency < 1 then
					local box = piece.CFrame:VectorToWorldSpace(piece.Size)
					local wide, deep = math.abs(box.X), math.abs(box.Z)
					if wide >= 8 and deep >= 8 then
						local low = piece.Position.Y - math.abs(box.Y) / 2
						if not bottom or low < bottom then
							best, bottom = piece, low
						end
					end
				end
			end
			return best
		end
		for _, press in ipairs(folder:GetChildren()) do
			local plate = press:IsA("Model") and plateOf(press)
			if plate then
				table.insert(presses, { model = press, plate = plate, ready = press:FindFirstChild("ready"), kills = press:FindFirstChild("kills"), rest = plate.Position.Y, at = plate.Position, strokes = 0 })
			end
		end
		if #presses < 2 then
			log(("Hard-Pressed: fewer than two presses found (%d models in the folder); left to you."):format(#folder:GetChildren()))
			return
		end
		table.sort(presses, function(a, b)
			return a.model.Name < b.model.Name
		end)
		-- the row's direction, and each press's place along it
		local first, last = presses[1].at, presses[#presses].at
		local axis = Vector3.new(last.X - first.X, 0, last.Z - first.Z).Unit
		for _, press in ipairs(presses) do
			press.along = (press.at - first):Dot(axis)
			local frame, size = press.plate.CFrame, press.plate.Size / 2
			press.half = math.abs(frame.RightVector:Dot(axis)) * size.X + math.abs(frame.UpVector:Dot(axis)) * size.Y + math.abs(frame.LookVector:Dot(axis)) * size.Z
		end
		local function busy(press)
			local plate = press.plate
			if not plate.Parent then
				return false
			end
			press.rest = math.max(press.rest, plate.Position.Y)
			return (press.ready and press.ready.Value == false) or (press.kills and press.kills.Value == true) or plate.Position.Y < press.rest - 0.4
		end
		local dodges, drifts, notes, lastGoal, under = 0, 0, 0, nil, 0
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				local mine = (part.Position - first):Dot(axis)
				local own, ownGap
				for _, press in ipairs(presses) do
					local isBusy = busy(press)
					-- how long from "called" to the plate being down: written for the first few
					if isBusy and not press.calledAt then
						press.calledAt, press.low, press.lowAt = now, press.plate.Position.Y, now
						press.strokes += 1
					elseif isBusy then
						if press.plate.Position.Y < press.low - 0.05 then
							press.low, press.lowAt = press.plate.Position.Y, now
						end
					elseif press.calledAt then
						if notes < 6 then
							notes += 1
							log(("Hard-Pressed: %s plate was at its lowest %.1f s after it was called (fell %.0f studs); whole stroke %.1f s"):format(press.model.Name, press.lowAt - press.calledAt, press.rest - press.low, now - press.calledAt))
						end
						press.calledAt = nil
					end
					local gap = math.abs(mine - press.along)
					if not ownGap or gap < ownGap then
						own, ownGap = press, gap
					end
				end
				local danger = own and busy(own) and ownGap < own.half + 1.8
				if danger then
					local best, bestGap
					for _, press in ipairs(presses) do
						if press ~= own and not busy(press) then
							local gap = math.abs(mine - press.along)
							if not bestGap or gap < bestGap then
								best, bestGap = press, gap
							end
						end
					end
					if not best then
						-- every press is moving: the one whose plate is highest is the last to arrive
						for _, press in ipairs(presses) do
							if not best or press.plate.Position.Y > best.plate.Position.Y then
								best = press
							end
						end
					end
					if best and best ~= own then
						if lastGoal ~= best then
							lastGoal = best
							dodges += 1
							if dodges <= 8 then
								log(("Hard-Pressed: %s is coming down over you (plate %.0f studs up); walking %.0f studs to under %s"):format(own.model.Name, own.plate.Position.Y - (part.Position.Y - 3), math.abs(best.along - mine), best.model.Name))
							end
						end
						Move.to(part.Position + axis * (best.along - mine))
						round.detail = ("%s is coming down: going under %s"):format(own.model.Name, best.model.Name)
					end
					if own.plate.Position.Y - part.Position.Y < 3.5 and not own.told then
						own.told = true
						under += 1
						log(("Hard-Pressed: %s reached you while you were still under it"):format(own.model.Name))
					end
				else
					if own then
						own.told = nil
					end
					lastGoal = nil
					if own and not busy(own) and (ownGap > 3 or (own.drifting and ownGap > 0.8)) then
						-- the conveyor has carried you toward the next press: back to the middle of this one
						Move.to(part.Position + axis * (own.along - mine))
						if not own.drifting then
							own.drifting = true
							drifts += 1
						end
						round.detail = "walking back to the middle of a safe press"
					else
						if own then
							own.drifting = nil
						end
						round.detail = ("under %s, which is idle (%d dodges so far)"):format(own and own.model.Name or "?", dodges)
					end
				end
			end
			runService.Heartbeat:Wait()
		end
		log(("Hard-Pressed: moved out from under a press %d times, walked back against the conveyor %d times, still under one as it arrived %d times; walking only"):format(dodges, drifts, under))
	end

	-- Laser Cutting (em-169). USER 14 Dec 08:19: "make a handler for this. avoid the lasers and jump
	-- over the ones that come on the ground."
	-- Watched live for ten seconds: every few seconds a model named ldoorN appears at one end of the
	-- corridor and slides along it at about 9 studs a second. It is a wall of red laser pieces that
	-- kill on touch: upright ones 4 wide and 25 tall standing in fixed lanes 6 studs apart, with one
	-- or more lanes left empty, and on some doors a low bar (2.4 high) lying across the whole width.
	-- So for each door: stand in an empty lane, and if it has a low bar, jump it.
	-- Nothing is taken from the names. The door's upright pieces are laid across the corridor's
	-- width and you are put in the widest clear part, once, as soon as that door is the next one;
	-- a low piece is jumped as it reaches you, stepping toward it so that it passes under quickly.
	EM.handlers["Laser Cutting"] = function(round)
		local model = round.model
		local tracks = {}
		local low, high = math.huge, -math.huge
		local doors, moved, jumps, hits = 0, 0, 0, 0
		local current, goalSide, lastJump, pushUntil, pushWay = nil, nil, 0, 0, nil
		local Laser = {}
		local function pieces(door)
			local list = {}
			for _, part in ipairs(door:GetDescendants()) do
				if part:IsA("BasePart") and part:FindFirstChildOfClass("TouchTransmitter") then
					table.insert(list, part)
				end
			end
			return list
		end
		local function extent(part, direction)
			local frame, size = part.CFrame, part.Size / 2
			return math.abs(frame.RightVector:Dot(direction)) * size.X + math.abs(frame.UpVector:Dot(direction)) * size.Y + math.abs(frame.LookVector:Dot(direction)) * size.Z
		end
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				for _, child in ipairs(model:GetChildren()) do
					if child:IsA("Model") and child.Name:lower():find("door") then
						local lead = child:FindFirstChildWhichIsA("BasePart", true)
						if lead then
							local track = tracks[child]
							if not track then
								tracks[child] = { at = lead.Position, time = now, velocity = Vector3.zero, born = now }
								-- the corridor's usable width = from the outermost upright ever seen to the other
								-- (low bars reach past the walls and are not counted)
								for _, piece in ipairs(pieces(child)) do
									if piece.Size.Y > 8 then
										table.insert(Laser, piece.Position)
									end
								end
							elseif now - track.time > 0.05 then
								local velocity = (lead.Position - track.at) / (now - track.time)
								track.velocity = track.velocity:Lerp(Vector3.new(velocity.X, 0, velocity.Z), 0.4)
								track.at, track.time = lead.Position, now
							end
						end
					end
				end
				for door in pairs(tracks) do
					if not door.Parent then
						tracks[door] = nil
					end
				end
				local nextDoor, nextGap, forward, speed
				for door, track in pairs(tracks) do
					local pace = track.velocity.Magnitude
					if pace > 2 and not track.done then
						local way = track.velocity.Unit
						local gap = (part.Position - track.at):Dot(way)
						if gap > -4 then
							if not nextGap or gap < nextGap then
								nextDoor, nextGap, forward, speed = door, gap, way, pace
							end
						else
							track.done = true
						end
					end
				end
				if nextDoor then
					local track = tracks[nextDoor]
					local side = Vector3.new(-forward.Z, 0, forward.X)
					local mine = part.Position:Dot(side)
					local feetY = part.Position.Y - part.Size.Y / 2 - human.HipHeight
					if current ~= nextDoor then
						current = nextDoor
						doors += 1
						local walls, bars = {}, {}
						for _, piece in ipairs(pieces(nextDoor)) do
							local bottom, top = piece.Position.Y - piece.Size.Y / 2, piece.Position.Y + piece.Size.Y / 2
							local middle, half = piece.Position:Dot(side), extent(piece, side)
							if top <= feetY + 3.6 then
								table.insert(bars, piece)
							elseif bottom < feetY + 6.5 then
								table.insert(walls, { middle - half - 1.6, middle + half + 1.6 })
							end
						end
						track.walls, track.bars = walls, bars
						for _, seen in ipairs(Laser or {}) do
							local value = seen:Dot(side)
							low, high = math.min(low, value - 2), math.max(high, value + 2)
						end
						if low == math.huge then
							low, high = mine - 2, mine + 2
						end
						local from, to = math.min(low + 1.5, mine), math.max(high - 1.5, mine)
						local function room(value)
							local least = math.huge
							for _, range in ipairs(walls) do
								least = math.min(least, math.max(range[1] - value, value - range[2]))
							end
							return least
						end
						local here = room(mine)
						if here >= 0.4 then
							goalSide = nil
							log(("Laser Cutting: door %d (%d uprights%s) at %.0f studs/s: you are in a clear lane (by %.1f): staying"):format(doors, #walls, #bars > 0 and ", low bar" or "", speed, here == math.huge and 99 or here))
						else
							-- the nearest spot that is clear by a stud or more; failing that, the clearest
							local best, bestGap, clearest, clearestBy
							for step = 0, 60 do
								local value = from + (to - from) * step / 60
								local by = room(value)
								if by >= 1 and (not bestGap or math.abs(value - mine) < bestGap) then
									best, bestGap = value, math.abs(value - mine)
								end
								if not clearestBy or by > clearestBy then
									clearest, clearestBy = value, by
								end
							end
							-- into the middle of that gap, not its edge
							if best then
								local lowEdge, highEdge = best, best
								while lowEdge - 0.25 >= from and room(lowEdge - 0.25) >= 0 do
									lowEdge -= 0.25
								end
								while highEdge + 0.25 <= to and room(highEdge + 0.25) >= 0 do
									highEdge += 0.25
								end
								best = (lowEdge + highEdge) / 2
							end
							goalSide = best or clearest
							moved += 1
							log(("Laser Cutting: door %d (%d uprights%s) at %.0f studs/s covers your lane: moving %.1f studs sideways"):format(doors, #walls, #bars > 0 and ", low bar" or "", speed, math.abs(goalSide - mine)))
						end
					end
					local pushing = now < pushUntil
					if goalSide and math.abs(goalSide - mine) > 0.5 then
						Move.to(part.Position + side * (goalSide - mine) + (pushing and pushWay * 4 or Vector3.zero))
					elseif pushing then
						goalSide = nil
						Move.to(part.Position + pushWay * 4)
					else
						goalSide = nil
					end
					-- a low bar: over it as it arrives, stepping into it so it is under you only briefly
					if track.bars and #track.bars > 0 and not track.jumped then
						local reach = math.huge
						for _, bar in ipairs(track.bars) do
							if bar.Parent then
								local near = (part.Position - bar.Position):Dot(forward) - extent(bar, forward) - 1.2
								reach = math.min(reach, near)
							end
						end
						local closing = speed + human.WalkSpeed * 0.8
						if reach / closing <= 0.14 and reach > -1 and Move.canLeap(human) and not Move.yours() then
							track.jumped = true
							jumps += 1
							lastJump = now
							pushUntil, pushWay = now + 0.45, -forward
							Move.leap(human)
						end
					end
					if not track.judged and nextGap <= 0 then
						track.judged = true
						for _, range in ipairs(track.walls or {}) do
							if mine > range[1] + 1.6 and mine < range[2] - 1.6 then
								hits += 1
								log(("Laser Cutting: door %d went through you: an upright was in your lane"):format(doors))
								break
							end
						end
					end
					round.detail = ("door %d in %.1f s; %s"):format(doors, math.max(nextGap, 0) / math.max(speed, 1), goalSide and "moving to a clear lane" or (track.bars and #track.bars > 0 and not track.jumped and "in a clear lane, will jump the low bar" or "in a clear lane"))
				else
					round.detail = ("waiting for the next door (%d so far)"):format(doors)
				end
			end
			runService.Heartbeat:Wait()
		end
		log(("Laser Cutting: %d doors, changed lane %d times, jumped %d low bars, an upright in my lane as a door passed %d times"):format(doors, moved, jumps, hits))
	end

	-- Dizzying Decisions (em-169). USER 14 Dec 08:29: "make a handler for this that esps the correct
	-- platform and once they stop it walks onto it."
	-- Watched live through one cycle: four platforms (`map.plats.plat1..4`, 30 x 30) ring a round
	-- centre piece. Each has two values the server sets, `dohighlight` and `down`, and the script
	-- `rotateplats` has `spinspeed`. A cycle: one platform gets dohighlight = true (the safe one,
	-- shown to everybody for a moment), the ring spins (spinspeed away from 0), it stops
	-- (spinspeed back to 0), about seven seconds later the other three get down = true and drop,
	-- four seconds after that they come back and the next platform is highlighted.
	-- The highlighted platform is the same model all through the spin, so it only has to be
	-- remembered. It is outlined for you from the moment it is named until the others have
	-- dropped. While the ring spins you are left where you are, except that if you are standing
	-- on one of the other platforms you are walked to the centre piece once, to be within reach of
	-- any of them. When the ring stops you are walked onto the safe one and left there.
	EM.handlers["Dizzying Decisions"] = function(round)
		local model = round.model
		local map = model:WaitForChild("map", 8)
		local ring = map and map:WaitForChild("plats", 8)
		local spinner = model:WaitForChild("rotateplats", 8)
		local spin = spinner and spinner:WaitForChild("spinspeed", 8)
		local middle = ring and ring:FindFirstChild("middle")
		if not (ring and spin and middle) then
			log("Dizzying Decisions: the platforms were not found; left to you.")
			return
		end
		local holder = Instance.new("Folder")
		holder.Name = "PotentDizzy"
		holder.Parent = (gethui and gethui()) or game:GetService("CoreGui")
		local glow = Instance.new("Highlight")
		glow.FillColor, glow.OutlineColor = Color3.fromRGB(60, 255, 120), Color3.fromRGB(255, 255, 255)
		glow.FillTransparency, glow.OutlineTransparency = 0.45, 0
		glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		glow.Enabled = false
		glow.Parent = holder
		local safe, spun, stoppedAt, cycles, walked, late = nil, false, nil, 0, 0, 0
		local judged, walking = false, false
		local connections = {}
		local function top(plat)
			local slab = plat:FindFirstChild("Union") or plat:FindFirstChildWhichIsA("BasePart")
			return slab and (slab.Position + Vector3.new(0, slab.Size.Y / 2, 0)), slab
		end
		local function name(plat)
			if safe ~= plat then
				safe, spun, stoppedAt = plat, false, nil
				judged, walking = false, false
				cycles += 1
				local _, slab = top(plat)
				glow.Adornee = slab
				glow.Enabled = true
				log(("Dizzying Decisions: cycle %d: %s is the safe one; outlined"):format(cycles, plat.Name))
			end
		end
		for _, plat in ipairs(ring:GetChildren()) do
			local flag, down = plat:FindFirstChild("dohighlight"), plat:FindFirstChild("down")
			if plat:IsA("Model") and flag and flag:IsA("BoolValue") then
				if flag.Value then
					name(plat)
				end
				table.insert(connections, flag.Changed:Connect(function(value)
					if value then
						name(plat)
					end
				end))
				if down and down:IsA("BoolValue") then
					table.insert(connections, down.Changed:Connect(function(value)
						if value and safe and plat ~= safe and not judged then
							judged = true
							local was = safe
							-- the others are dropping: were you on the safe one?
							local part = root()
							local place = top(safe)
							local off = part and place and Vector3.new(part.Position.X - place.X, 0, part.Position.Z - place.Z).Magnitude or -1
							if off > 15 then
								late += 1
								log(("Dizzying Decisions: the others dropped with you %.0f studs from the middle of the safe platform"):format(off))
							end
							task.delay(1.5, function()
								if safe == was then
									safe = nil
									glow.Enabled = false
								end
							end)
						end
					end))
				end
			end
		end
		while round.live() do
			local part, human = root(), humanoid()
			if math.abs(spin.Value) > 0.001 then
				spun, stoppedAt = true, nil
			elseif spun and not stoppedAt then
				stoppedAt = os.clock()
			end
			if part and human and human.Health > 0 and safe and safe.Parent then
				local place = top(safe)
				local centre = middle.Position
				local fromCentre = Vector3.new(part.Position.X - centre.X, 0, part.Position.Z - centre.Z).Magnitude
				local toSafe = place and Vector3.new(part.Position.X - place.X, 0, part.Position.Z - place.Z).Magnitude or math.huge
				if stoppedAt then
					if toSafe > 8 then
						-- from another platform the straight line crosses the gap: by the centre piece first
						local targetFromCentre = Vector3.new(place.X - centre.X, 0, place.Z - centre.Z)
						local along = Vector3.new(part.Position.X - centre.X, 0, part.Position.Z - centre.Z):Dot(targetFromCentre.Unit)
						if fromCentre > 24 and along < fromCentre * 0.9 and toSafe > 22 then
							Move.to(Vector3.new(centre.X, part.Position.Y, centre.Z) + targetFromCentre.Unit * 12)
						else
							Move.to(Vector3.new(place.X, part.Position.Y, place.Z))
						end
						if not walking then
							walking = true
							walked += 1
						end
						round.detail = ("the ring stopped: walking onto %s (%.0f studs)"):format(safe.Name, toSafe)
					else
						round.detail = ("on %s, the safe one"):format(safe.Name)
					end
				elseif spun then
					if toSafe > 16 and fromCentre > 24 then
						Move.to(Vector3.new(centre.X, part.Position.Y, centre.Z))
						round.detail = "spinning: you are on another platform, walking to the centre"
					else
						round.detail = ("spinning: %s is outlined, waiting for the ring to stop"):format(safe.Name)
					end
				else
					round.detail = ("%s is the safe one; waiting for the spin"):format(safe.Name)
				end
			elseif not safe then
				round.detail = "waiting for the next safe platform to be shown"
			end
			runService.Heartbeat:Wait()
		end
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		holder:Destroy()
		log(("Dizzying Decisions: %d cycles, walked onto the safe platform %d times, off it as the others dropped %d times; walking only"):format(cycles, walked, late))
	end

	-- Lights On (em-165). USER 14 Dec 09:31: "jump over and move out of the way of the white
	-- lines". From the game's client module: a screen of tiles `tiles["<column>/<row>"]`, 14
	-- columns by 14 rows; rows 1-3 are the floor you stand on, rows 4-14 run up the back wall.
	-- A lit tile is Neon, and touching one while it is lit is a hit. `schedule` lists the
	-- patterns and when each starts; one step is 0.15 s:
	--  * wideswipedown: one whole row at a time comes down the wall and across the floor.
	--  * swipeacross: one whole column at a time crosses from one side (`info1`).
	--  * lotsdown: single lit tiles run down random columns.
	--  * interpattern: bands 6 tiles long come down every other column, then the columns
	--    between, 9 steps later.
	--  * cover: 8 columns from one side light one by one and stay lit for 5 s.
	-- Everything that comes down the wall shows what will reach the floor up to 11 steps
	-- (1.7 s) ahead, so:
	--  * a line one tile deep is jumped as it reaches the tile next to you;
	--  * a band too long to jump is side-stepped: you wait on the edge of your column next to
	--    the neighbouring one and hop across as that one clears;
	--  * before a cover you are walked to the side that stays dark;
	--  * the two end columns, where a crossing line starts with no warning, are never used.
	-- em-172. USER 17 Dec 20:10: "fix this minigames handler. it doesn't work right." The log:
	-- out 11 s in, during the single tiles running down (the second pattern), 4 jumps, and my
	-- own check said you were never on a lit tile. What that round showed was wrong:
	--  * it walked everyone's way to columns 7/8 at the start, across columns it was not
	--    watching, while tiles were already coming down. Now it stays in the column you are
	--    in (moved in only from the outer five on each side) and watches every tile your feet
	--    are over, also while walking;
	--  * it would not jump while you were pressing a movement key. Now it jumps anyway;
	--  * a step is 0.165 s on the real clock, not 0.15 (measured over a round);
	--  * every hit is now written down from the game's own test (a body part touching a lit
	--    floor tile), with the pattern and where you were, so the next miss names its cause.
	EM.handlers["Lights On"] = function(round)
		local model = round.model
		local tiles = model:WaitForChild("tiles", 8)
		local schedule = model:WaitForChild("schedule", 8)
		if not (tiles and schedule) then
			log("Lights On: no tiles or schedule in this map; left to you")
			return
		end
		local grid = {}
		local function tile(column, row)
			local key = column * 16 + row
			local found = grid[key]
			if found == nil then
				found = tiles:FindFirstChild(column .. "/" .. row) or false
				grid[key] = found
			end
			return found or nil
		end
		local function lit(column, row)
			local found = tile(column, row)
			return found ~= nil and found.Material == Enum.Material.Neon
		end
		local deadline = os.clock() + 8
		while round.live() and not (tile(1, 1) and tile(14, 1) and tile(1, 3)) and os.clock() < deadline do
			table.clear(grid)
			task.wait(0.2)
		end
		if not (tile(1, 1) and tile(14, 1) and tile(1, 3)) then
			log("Lights On: the floor tiles were not found; left to you")
			return
		end
		local values = workspace:FindFirstChild("WorkspaceVals")
		local bonus = values and values:FindFirstChild("isbonus")
		local scale = bonus and bonus.Value and 0.8 or 1
		local STEP, AIR = 0.165 * scale, 0.45
		local origin = tile(1, 1).Position
		local columnStep = (tile(14, 1).Position - origin) / 13
		local rowStep = (tile(1, 3).Position - origin) / 2
		local pitch, rowPitch = columnStep.Magnitude, rowStep.Magnitude
		local columnWay, rowWay = columnStep.Unit, rowStep.Unit
		local function place(column, row, along)
			return origin + columnStep * (column - 1) + rowStep * (row - 1) + columnWay * (along or 0)
		end
		-- When the show started, for the covers.
		local base
		local firstAt = math.huge
		local covers = {}
		for _, entry in ipairs(schedule:GetChildren()) do
			if entry:IsA("NumberValue") then
				firstAt = math.min(firstAt, entry.Value)
				if entry.Name == "cover" then
					local side = entry:FindFirstChild("info1")
					table.insert(covers, { at = entry.Value, left = not side or side.Value == "left" })
				end
			end
		end
		local link = schedule:GetPropertyChangedSignal("Value"):Connect(function()
			if schedule.Value == true then
				base = os.clock()
			end
		end)
		local jumps, hops, hits, lastHit, coverMoves = 0, 0, 0, 0, 0
		local stand, other, range = nil, nil, "rest"
		local entries = {}
		for _, entry in ipairs(schedule:GetChildren()) do
			if entry:IsA("NumberValue") then
				table.insert(entries, { at = entry.Value, name = entry.Name })
			end
		end
		table.sort(entries, function(a, b)
			return a.at < b.at
		end)
		local function pattern()
			if not base then
				return "pattern unknown"
			end
			local into, name = os.clock() - base, "before the first pattern"
			for _, entry in ipairs(entries) do
				if entry.at <= into then
					name = ("%s (%.1fs in)"):format(entry.name, into - entry.at)
				end
			end
			return ("%s, %.1fs into the show"):format(name, into)
		end
		-- The game's own test for a hit: one of your parts touching a floor tile that is lit.
		local links, struck, lastStruck = {}, 0, 0
		local function strike(found, how)
			local body = character()
			if not (body and found:IsDescendantOf(body)) or os.clock() - lastStruck < 0.4 then
				return
			end
			if body:FindFirstChildOfClass("ForceField") then
				return
			end
			lastStruck = os.clock()
			struck += 1
			return how
		end
		for line = 1, 3 do
			for index = 1, 14 do
				local floorTile = tile(index, line)
				if floorTile then
					table.insert(links, floorTile.Touched:Connect(function(found)
						if floorTile.Material == Enum.Material.Neon and strike(found, "touched") then
							local human = humanoid()
							log(("Lights On: HIT: your %s touched lit tile %d/%d; %s; %s; %s"):format(found.Name, index, line, pattern(), human and human.FloorMaterial == Enum.Material.Air and "in the air" or "on the floor", Move.yours() and "you were steering" or "I was steering"))
						end
					end))
					table.insert(links, floorTile:GetPropertyChangedSignal("Material"):Connect(function()
						if floorTile.Material ~= Enum.Material.Neon then
							return
						end
						for _, found in ipairs(floorTile:GetTouchingParts()) do
							if strike(found, "lit") then
								log(("Lights On: HIT: tile %d/%d lit up under your %s; %s; %s"):format(index, line, found.Name, pattern(), Move.yours() and "you were steering" or "I was steering"))
								break
							end
						end
					end))
				end
			end
		end
		local fullSince = {}
		local lastSide
		while round.live() do
			local part, human = root(), humanoid()
			if part and human then
				local now = os.clock()
				local offset = part.Position - origin
				local atColumn = offset:Dot(columnWay) / pitch + 1
				local atRow = offset:Dot(rowWay) / rowPitch + 1
				local column = math.clamp(math.floor(atColumn + 0.5), 1, 14)
				local row = math.clamp(math.floor(atRow + 0.5), 1, 3)
				-- Every column whose tile my feet are over or about to be.
				local mine = {}
				for index = 1, 14 do
					if math.abs(atColumn - index) * pitch < 5 + 1.7 then
						table.insert(mine, index)
					end
				end
				if #mine == 0 then
					mine[1] = column
				end
				local grounded = human.FloorMaterial ~= Enum.Material.Air
				-- Whole columns that are lit: a crossing line, or a cover once it has stayed.
				local full, covered, anyLit = {}, {}, false
				for index = 1, 14 do
					local count = 0
					for line = 1, 14 do
						if lit(index, line) then
							count += 1
						end
					end
					anyLit = anyLit or count > 0
					if count >= 12 then
						full[index] = true
						fullSince[index] = fullSince[index] or now
						covered[index] = now - fullSince[index] > 0.5
					else
						fullSince[index] = nil
					end
				end
				if not base and anyLit and firstAt < math.huge then
					base = now - firstAt
				end
				-- Which side a cover takes, from the clock (5 s early) or from what is lit.
				local side
				if base then
					for _, cover in ipairs(covers) do
						local into = now - base - cover.at
						if into > -5 and into < (8 * 0.45 + 8 * 0.15) * 1.1 * scale + 5.8 then
							side = cover.left and "left" or "right"
						end
					end
				end
				if not side then
					if covered[1] or covered[2] or covered[3] then
						side = "left"
					elseif covered[14] or covered[13] or covered[12] then
						side = "right"
					end
				end
				-- Where I may stand: clear of the cover when one is on or due, otherwise
				-- anywhere but the outer five columns of each side (near enough to either
				-- dark side to get there in time).
				local low, high = 6, 9
				if side == "left" then
					low, high = 10, 13
				elseif side == "right" then
					low, high = 2, 5
				end
				local wanted = side or "rest"
				if not stand or wanted ~= range then
					if stand and side and (stand < low or stand > high) then
						coverMoves += 1
					end
					range = wanted
					stand = math.clamp(stand or column, low, high)
					other = nil
				end
				if not other or other < low - 1 or other > high + 1 or math.abs(other - stand) ~= 1 then
					other = stand + 1 <= high and stand + 1 or stand - 1
				end
				lastSide = side
				---The next lit stretch coming down a column onto a row: steps until it arrives
				---and how many tiles deep it is.
				local function coming(index, line)
					for ahead = 1, 11 do
						if line + ahead > 14 then
							break
						end
						if lit(index, line + ahead) then
							local deep = 0
							while line + ahead + deep <= 14 and lit(index, line + ahead + deep) do
								deep += 1
							end
							return ahead, deep
						end
					end
					return nil, 0
				end
				local wantJump = false
				-- A crossing line next to me, or on me.
				for _, index in ipairs(mine) do
					if (full[index] and not covered[index]) or (full[index - 1] and not covered[index - 1]) or (full[index + 1] and not covered[index + 1]) then
						wantJump = true
					end
				end
				-- What is coming down onto where I am.
				local soonest, deepest
				for _, index in ipairs(mine) do
					local ahead, deep = coming(index, row)
					if ahead and (not soonest or ahead < soonest) then
						soonest, deepest = ahead, deep
					end
				end
				if soonest and soonest <= 1 then
					wantJump = true
				end
				local goal
				local onPair = column == stand or column == other
				local inset = pitch / 2 - 2.1
				if not onPair then
					goal = place(stand, 2, other > stand and inset or -inset)
					round.detail = side and ("cover coming from the %s: walking to the dark side"):format(side) or "walking to my spot"
				else
					local ahead, deep = coming(stand, 2)
					if ahead and deep >= 2 and column == stand then
						-- A band too deep to jump: step to the other column when it is, or is
						-- about to be, clear.
						local remaining = 0
						while 2 + remaining <= 14 and lit(other, 2 + remaining) do
							remaining += 1
						end
						local otherAhead = coming(other, 2)
						if remaining == 0 and (not otherAhead or otherAhead > ahead + 4) then
							stand, other = other, stand
							hops += 1
						elseif remaining > 0 and remaining * STEP <= AIR - 0.12 and ahead * STEP > 0.05 and grounded then
							stand, other = other, stand
							hops += 1
							wantJump = true
						end
						round.detail = ("a band %d deep is %d steps off; the next column clears in %d"):format(deep, ahead, remaining)
					else
						round.detail = soonest and ("a line is %d steps off"):format(soonest) or "clear"
					end
					goal = place(stand, 2, other > stand and inset or -inset)
				end
				if wantJump and Move.canLeap(human) then
					-- (Also while you are pressing a movement key: a jump does not fight that.)
					Move.leap(human)
					jumps += 1
				end
				if goal and flat(goal - part.Position).Magnitude > 0.6 then
					Move.to(Vector3.new(goal.X, part.Position.Y, goal.Z))
				end
				-- (For the log: standing on a lit tile.)
				if grounded and atRow < 3.6 and now - lastHit > 1 then
					for _, index in ipairs(mine) do
						if lit(index, row) then
							hits += 1
							lastHit = now
							log(("Lights On: on a lit tile at column %d row %d (%s; %s)"):format(index, row, full[index] and "a whole column was lit" or "a line or band from the wall", side and ("cover from the " .. side) or "no cover"))
							break
						end
					end
				end
			end
			runService.Heartbeat:Wait()
		end
		link:Disconnect()
		for _, made in ipairs(links) do
			made:Disconnect()
		end
		log(("Lights On: %d jumps, %d side steps, %d walks away from a cover, hit %d times (the game's test), standing on a lit tile %d times%s"):format(jumps, hops, coverMoves, struck, hits, base and "" or "; the show's start was never seen"))
	end

	-- Shock Absorbers (em-169). USER 14 Dec 09:34: "for this minigame move to the button that
	-- glows. jump if i need to hit the one above me." Everyone stands in a box
	-- (`map.boxes.box<n>`, yours is the one whose `plat.pname` is your name) with a
	-- `leftbutton`, a `rightbutton` and a `topbutton` overhead. The recordings show the button
	-- to press is the only one that can be touched at that moment (it carries the
	-- TouchTransmitter, and loses it once pressed), the same one in every box. So: walk into
	-- the side button that is live, or stand under the top one and jump, then go back to the
	-- middle. Walking and jumping only.
	EM.handlers["Shock Absorbers"] = function(round)
		local model = round.model
		local map = model:WaitForChild("map", 8)
		local boxes = map and map:WaitForChild("boxes", 8)
		if not boxes then
			log("Shock Absorbers: no boxes in this map; left to you")
			return
		end
		local box
		local presses, slowest, total, missed = 0, 0, 0, 0
		local live, liveAt, counted
		local NAMES = { "leftbutton", "rightbutton", "topbutton" }
		while round.live() do
			local part, human = root(), humanoid()
			if not (box and box.Parent) then
				box = nil
				for _, candidate in ipairs(boxes:GetChildren()) do
					local plat = candidate:FindFirstChild("plat")
					local owner = plat and plat:FindFirstChild("pname")
					if owner and owner.Value == localPlayer.Name then
						box = candidate
						break
					end
				end
				if not box then
					round.detail = "waiting to be put in a box"
				end
			end
			if box and part and human then
				local now = os.clock()
				local wanted
				for _, name in ipairs(NAMES) do
					local button = box:FindFirstChild(name)
					if button and button:IsA("BasePart") and button:FindFirstChildOfClass("TouchTransmitter") then
						wanted = button
						break
					end
				end
				if wanted ~= live then
					if live and liveAt then
						-- The last one went dead: pressed (or timed out).
						local took = now - liveAt
						presses += 1
						total += took
						slowest = math.max(slowest, took)
					end
					live, liveAt, counted = wanted, wanted and now or nil, false
				end
				local plat = box:FindFirstChild("plat")
				local grounded = human.FloorMaterial ~= Enum.Material.Air
				if wanted then
					local gap = flat(wanted.Position - part.Position).Magnitude
					local waited = now - liveAt
					if wanted.Name == "topbutton" then
						round.detail = ("the top button is live: under it and jumping (%.1fs)"):format(waited)
						if gap > 0.8 then
							Move.to(Vector3.new(wanted.Position.X, part.Position.Y, wanted.Position.Z))
						end
						if gap < 2.5 and grounded then
							Move.jump()
						end
					else
						round.detail = ("the %s button is live: walking into it (%.1fs)"):format(wanted.Name == "leftbutton" and "left" or "right", waited)
						Move.to(Vector3.new(wanted.Position.X, part.Position.Y, wanted.Position.Z))
						-- (Not pressed by walking into it: it may sit a little high or low.)
						if waited > 1.2 and gap < 4 and grounded then
							Move.jump()
						end
					end
					if waited > 3 and not counted then
						counted = true
						missed += 1
						log(("Shock Absorbers: %s still not pressed after 3s; I am %.1f studs from it (%.1f higher than me)"):format(wanted.Name, gap, wanted.Position.Y - part.Position.Y))
					end
				elseif plat then
					round.detail = ("no button live; %d pressed so far"):format(presses)
					if flat(plat.Position - part.Position).Magnitude > 1 then
						Move.to(Vector3.new(plat.Position.X, part.Position.Y, plat.Position.Z))
					end
				end
			end
			runService.Heartbeat:Wait()
		end
		log(("Shock Absorbers: %d buttons pressed, %.1fs each on average, slowest %.1fs, %d took over 3s%s"):format(presses, presses > 0 and total / presses or 0, slowest, missed, box and "" or "; never found my box"))
	end

	-- Nudge and Budge (em-169). USER 14 Dec 10:49: "make a handler for this. get to between
	-- 150 and 170m". From the game's client module: you push a block down your lane
	-- (`Lanes.L<Character.Ref>`) by pressing A and D in turn; the same key twice does nothing.
	-- Each press moves it 0.05 + power x 0.55 studs, power goes up 0.15 a press and drains by 1
	-- a second (bonus round: 0.9, 0.2 and 2 a second). The metres on screen are the block's
	-- studs from the start block (`model.Block`).
	-- USER, a minute later: "scratch that. 160-170m and don't get there instantly time it so
	-- that by the time the time for the minigame runs out i end up there".
	-- This presses A and D itself (real key presses) at whatever pace keeps the block on a
	-- straight line from the start to a spot picked between 163.5 and 166.5 m, arriving as
	-- the game's countdown runs out.
	EM.handlers["Nudge and Budge"] = function(round)
		local model = round.model
		local running = model:WaitForChild("running", 10)
		local lanes = model:WaitForChild("Lanes", 10)
		local startBlock = model:WaitForChild("Block", 10)
		if not (running and lanes and startBlock) then
			log("Nudge and Budge: the lanes were not found; left to you")
			return
		end
		local values = workspace:FindFirstChild("WorkspaceVals")
		local bonus = values and values:FindFirstChild("isbonus") and values.isbonus.Value
		local PER, GAIN, DRAIN = bonus and 0.9 or 0.6, bonus and 0.2 or 0.15, bonus and 2 or 1
		local goal = 163.5 + math.random() * 3
		while round.live() and not running.Value do
			round.detail = ("waiting for the start; going for %.0f m at the end"):format(goal)
			task.wait(0.05)
		end
		local lane
		local function block()
			if not (lane and lane.Parent) then
				local body = character()
				local ref = body and body:FindFirstChild("Ref")
				lane = ref and lanes:FindFirstChild("L" .. tostring(ref.Value)) or nil
			end
			return lane and lane:FindFirstChild("Block")
		end
		local function metres()
			local mine = block()
			return mine and math.max(mine.Position.Z - startBlock.Position.Z, 0) or 0
		end
		---Seconds left, from the game's own countdown line.
		local function left()
			local note = values and values:FindFirstChild("notification")
			local seconds = note and tostring(note.Value):match("in (%d+) second")
			return tonumber(seconds)
		end
		local tally, power, lastAt, presses, key = 0, 0, os.clock(), 0, Enum.KeyCode.A
		local startedAt = os.clock()
		local endAt, lastShown
		local corrected = 0
		while round.live() and running.Value do
			local now = os.clock()
			power = math.max(0, power - (now - lastAt) * DRAIN)
			lastAt = now
			local reached = metres()
			-- The countdown only shows whole seconds: the moment it ticks over is the exact one.
			local shown = left()
			if shown and shown ~= lastShown then
				local guess = now + shown
				endAt = (lastShown and guess) or (endAt and math.min(endAt, guess)) or guess + 0.5
				lastShown = shown
			end
			-- Where the block should be by now to arrive as the time runs out. The block trails
			-- what has been pressed by about a third of a second and stops dead at the end, so
			-- the pressing is planned to finish 0.9 s early.
			local due
			if endAt then
				local span = math.max(endAt - 0.9 - startedAt, 1)
				due = goal * math.clamp((now - startedAt) / span, 0, 1)
			else
				due = math.min(goal, (now - startedAt) * 5.5)
			end
			-- (Presses that did not count, or yours on top of mine: go by the block itself.)
			if tally - reached > 9 then
				tally = reached + 3
				corrected += 1
			elseif reached > tally then
				tally = reached
			end
			if tally < due and tally < goal then
				Move.key(key, 0.03)
				key = key == Enum.KeyCode.A and Enum.KeyCode.D or Enum.KeyCode.A
				tally += 0.05 + power * (PER - 0.05)
				power = math.min(1, power + GAIN)
				presses += 1
				round.detail = ("pushing: %.0f m, due %.0f of %.0f%s"):format(reached, due, goal, endAt and (", %.0fs left"):format(math.max(endAt - now, 0)) or "")
				-- Further behind = faster, never faster than 25 a second.
				task.wait(math.clamp(0.11 - (due - tally) * 0.03, 0.04, 0.11) + math.random() * 0.015)
			else
				round.detail = ("on pace: %.0f m, due %.0f of %.0f"):format(reached, due, goal)
				task.wait(0.02)
			end
		end
		task.wait(0.3)
		local final = metres()
		log(("Nudge and Budge: block at %.1f m (wanted 160 to 170, aimed for %.0f), %d presses in %.0fs, count put right %d times%s%s"):format(final, goal, presses, os.clock() - startedAt, corrected, endAt and "" or "; the countdown was never read", (final < 160 or final > 170) and " - OUTSIDE the range" or ""))
	end

	-- Penguin Pushover (em-169). USER 14 Dec 11:43: "make a handler for this minigame to avoid
	-- getting pushed off by the penguins". From the game's client module: for each penguin
	-- the server sends `Replicator` (model, start CFrame, sideways drift) and your own client
	-- runs a copy of it in `penguins`: a solid 8.5-stud-wide body sliding in a straight line
	-- down the ledge at 256 / 9.5 = 27 studs a second (34 in a bonus round), drifting sideways
	-- at a steady rate, then diving off the far end. So every penguin's path is a straight
	-- line that can be read from two looks at it.
	-- This works out where each penguin will be when it reaches you and side-steps to the
	-- spot across the ledge with the most room, counting only spots you can walk to in time;
	-- if you have been shoved towards the drop it walks you back up to where you started.
	-- Walking only.
	EM.handlers["Penguin Pushover"] = function(round)
		local model = round.model
		local herd = model:WaitForChild("penguins", 8)
		if not herd then
			log("Penguin Pushover: no penguins folder in this map; left to you")
			return
		end
		local values = workspace:FindFirstChild("WorkspaceVals")
		local bonus = values and values:FindFirstChild("isbonus") and values.isbonus.Value
		local PACE = 256 / (bonus and 7.5 or 9.5)
		local CLEAR = 8.54 / 2 + 2.3
		-- How wide the ledge is: between the two long side walls, and no wider than the
		-- start spots plus a little.
		local low, high = -math.huge, math.huge
		local spots = model:FindFirstChild("starting")
		if spots then
			local least, most
			for _, spot in ipairs(spots:GetDescendants()) do
				if spot:IsA("BasePart") then
					least = math.min(least or spot.Position.X, spot.Position.X)
					most = math.max(most or spot.Position.X, spot.Position.X)
				end
			end
			if least then
				low, high = least - 6, most + 6
			end
		end
		local bounds = model:FindFirstChild("Bounds")
		local first = root()
		if bounds and first then
			for _, wall in ipairs(bounds:GetChildren()) do
				if wall:IsA("BasePart") and wall.Size.Z > wall.Size.X * 2 then
					if wall.Position.X < first.Position.X then
						low = math.max(low, wall.Position.X + wall.Size.X / 2 + 2.5)
					else
						high = math.min(high, wall.Position.X - wall.Size.X / 2 - 2.5)
					end
				end
			end
		end
		if low == -math.huge or high == math.huge or high - low < 6 then
			log("Penguin Pushover: could not tell how wide the ledge is; left to you")
			return
		end
		local homeZ = first and first.Position.Z or 40
		local seen = {}
		local target, moves, closest, passed, lastDetail = nil, 0, math.huge, 0, 0
		log(("Penguin Pushover: ledge from x %.0f to %.0f, home row z %.0f, penguins at %.0f studs/s"):format(low, high, homeZ, PACE))
		while round.live() do
			local part, human = root(), humanoid()
			if part and human then
				local now = os.clock()
				local here = part.Position
				local speed = math.max(human.WalkSpeed, 8)
				-- Every penguin still coming: where it crosses my row and when.
				local coming = {}
				for _, penguin in ipairs(herd:GetChildren()) do
					local body = penguin:IsA("Model") and penguin:FindFirstChild("HumanoidRootPart")
					if body and body:IsA("BasePart") then
						local track = seen[penguin]
						local at = body.Position
						if not track then
							track = { at = at, time = now, velocity = body.CFrame.LookVector * PACE }
							seen[penguin] = track
						elseif now - track.time > 0.08 then
							local measured = (at - track.at) / (now - track.time)
							if measured.Magnitude > 5 then
								track.velocity = measured
							end
							track.at, track.time = at, now
						end
						local velocity = track.velocity
						-- (They run down the ledge: towards smaller z on this map; the sign is
						-- taken from the velocity so a mirrored map works too.)
						if math.abs(velocity.Z) > 3 and math.abs(at.Y - here.Y) < 14 then
							local eta = (here.Z - at.Z) / velocity.Z
							if eta > -0.25 and eta < 3.2 then
								table.insert(coming, { eta = math.max(eta, 0), x = at.X + velocity.X * math.max(eta, 0) })
								if eta < 0.05 and not track.counted then
									track.counted = true
									passed += 1
									closest = math.min(closest, math.abs(at.X - here.X) - CLEAR)
								end
							end
						end
					end
				end
				for penguin in pairs(seen) do
					if not penguin.Parent then
						seen[penguin] = nil
					end
				end
				---Room at a spot across the ledge: the least gap to any penguin as it goes by,
				---taking where I would actually have got to by then.
				local function room(x)
					local least = 12
					for _, entry in ipairs(coming) do
						local reach = speed * entry.eta
						local mine = here.X + math.clamp(x - here.X, -reach, reach)
						-- Sooner ones matter more than later ones.
						local gap = math.abs(mine - entry.x) - CLEAR
						least = math.min(least, gap + entry.eta * 0.8)
					end
					return least
				end
				local best, bestRoom
				for x = low, high, 1 do
					local found = room(x) - math.abs(x - here.X) * 0.04
					if not bestRoom or found > bestRoom then
						best, bestRoom = x, found
					end
				end
				local current = target and room(target) or -math.huge
				if not target or current < 1.5 and bestRoom > current + 1.5 then
					if target and math.abs(best - target) > 2 then
						moves += 1
					end
					target = best
				end
				-- Back up to the home row when pushed down the ledge, but never while a
				-- penguin is about to arrive.
				local goalZ = here.Z
				if math.abs(here.Z - homeZ) > 6 then
					goalZ = here.Z + math.clamp(homeZ - here.Z, -8, 8)
				end
				local goal = Vector3.new(target, here.Y, goalZ)
				if flat(goal - here).Magnitude > 0.8 then
					Move.to(goal)
				end
				if now - lastDetail > 0.2 then
					lastDetail = now
					round.detail = ("%d penguins coming, %.0f studs of room where I am heading; %d side steps"):format(#coming, math.max(room(target), 0), moves)
				end
			end
			runService.Heartbeat:Wait()
		end
		log(("Penguin Pushover: %d penguins went by, the nearest %.1f studs from brushing you (below 0 is a hit), %d side steps"):format(passed, closest == math.huge and 0 or closest, moves))
	end

	-- Pyre Pit (em-169). USER 14 Dec 11:45: "make a handler for this minigame too to avoid
	-- getting hit by the flames." / "there's also one that goes outwards from time to time.
	-- jump over that." From the game's client module: another player turns a spinner in the
	-- middle (`Mechanism.Spinn.C1..C6`, six nozzles 60 degrees apart). Three of them fire at
	-- a time (C2 C4 C6 to begin with), each a stream of flames flying straight out at 105
	-- studs a second for about a third of a second, so three beams 120 degrees apart that
	-- turn with the spinner. `Comms` 1 / -1 swaps to the other three after a second with no
	-- fire; `Comms` 0 is the wave: a second later the lava rises and a ring grows out from
	-- the middle to 47 studs in about 2 s, and it hits anyone it crosses whose feet are less
	-- than about half a stud off the floor.
	-- So: it keeps you in the middle of the gap between two beams and walks round with them
	-- (choosing a distance from the middle at which you can keep up with the turning), goes
	-- to the nearest gap of the new set when the nozzles swap, and jumps as the ring reaches
	-- you. If you are the one on the spinner it does nothing. Walking and jumping only.
	EM.handlers["Pyre Pit"] = function(round)
		local model = round.model
		local mechanism = model:WaitForChild("Mechanism", 10)
		local spinner = mechanism and mechanism:WaitForChild("Spinn", 10)
		local comms = model:WaitForChild("Comms", 10)
		if not (spinner and comms) then
			log("Pyre Pit: the spinner was not found; left to you")
			return
		end
		local values = workspace:FindFirstChild("WorkspaceVals")
		local boss = values and values:FindFirstChild("controller")
		if boss and boss.Value == localPlayer.Name then
			log("Pyre Pit: you are on the spinner this round; left to you")
			return
		end
		local SETS = { even = { "C2", "C4", "C6" }, odd = { "C1", "C3", "C5" } }
		local active, swaps, waves, waveAt = "even", 0, 0, nil
		local link = comms.OnClientEvent:Connect(function(what)
			if what == 1 then
				active = "even"
				swaps += 1
			elseif what == -1 then
				active = "odd"
				swaps += 1
			elseif what == 0 then
				waves += 1
				waveAt = os.clock()
			end
		end)
		local ring = model:FindFirstChild("Ring")
		local lastAngle, lastTime, turn, fastest = nil, nil, 0, 0
		local jumps, lastJump, lastRadius, lastRadiusAt, growth = 0, 0, nil, nil, 20
		local gapOf
		local function wrap(angle)
			return (angle + math.pi) % (2 * math.pi) - math.pi
		end
		while round.live() do
			local part, human = root(), humanoid()
			local pivot = mechanism:FindFirstChild("Root")
			local first = spinner:FindFirstChild("C2")
			if part and human and pivot and first then
				local now = os.clock()
				local centre = pivot.Position
				local away = flat(part.Position - centre)
				local distance = away.Magnitude
				local bearing = math.atan2(away.Z, away.X)
				-- How fast the spinner is turning.
				local look = first.CFrame.LookVector
				local angle = math.atan2(look.Z, look.X)
				if lastAngle and now - lastTime > 0.05 then
					local measured = wrap(angle - lastAngle) / (now - lastTime)
					turn = turn + (measured - turn) * 0.35
					fastest = math.max(fastest, math.abs(turn))
					lastAngle, lastTime = angle, now
				elseif not lastAngle then
					lastAngle, lastTime = angle, now
				end
				-- The three beams, and the middles of the gaps between them.
				local speed = math.max(human.WalkSpeed, 8)
				local radius = math.clamp(speed * 0.85 / math.max(math.abs(turn), 0.05), 15, 26)
				local rate = speed / radius
				local best, bestTime, nearestBeam = nil, nil, math.pi
				for _, name in ipairs(SETS[active]) do
					local nozzle = spinner:FindFirstChild(name)
					if nozzle then
						local way = nozzle.CFrame.LookVector
						local beam = math.atan2(way.Z, way.X)
						nearestBeam = math.min(nearestBeam, math.abs(wrap(beam - bearing)))
						local gap = beam + math.pi / 3
						local off = wrap(gap - bearing)
						-- (The gap turns with the spinner: walking to meet one that is coming
						-- towards you takes less time than chasing one that is going away.)
						local closing = rate - turn * (off >= 0 and 1 or -1)
						local taken = closing > 0.05 and math.abs(off) / closing or math.huge
						if not bestTime or taken < bestTime then
							best, bestTime = gap, taken
						end
					end
				end
				if best then
					local lead = best + turn * 0.25
					local goal = centre + Vector3.new(math.cos(lead), 0, math.sin(lead)) * radius
					if flat(goal - part.Position).Magnitude > 1 then
						Move.to(Vector3.new(goal.X, part.Position.Y, goal.Z))
					end
					round.detail = ("%.0f degrees from the nearest beam; spinner %.0f degrees a second; %d waves jumped"):format(math.deg(nearestBeam), math.deg(turn), jumps)
				end
				-- The wave: jump as the ring gets to me.
				if ring and ring.Transparency < 0.99 then
					local reach = ring.Size.X / 2
					if lastRadius and now > lastRadiusAt and reach > lastRadius then
						growth = (reach - lastRadius) / (now - lastRadiusAt)
					end
					lastRadius, lastRadiusAt = reach, now
					local eta = (distance - reach) / math.max(growth, 5)
					if eta > -0.05 and eta < 0.2 and now - lastJump > 0.7 and human.FloorMaterial ~= Enum.Material.Air then
						Move.jump()
						lastJump = now
						jumps += 1
					end
				else
					lastRadius = nil
				end
			end
			runService.Heartbeat:Wait()
		end
		link:Disconnect()
		log(("Pyre Pit: %d waves, %d jumps over them, %d nozzle swaps, spinner at most %.0f degrees a second (I can keep up with about %.0f at 15 studs out)"):format(waves, jumps, swaps, math.deg(fastest), math.deg(16 / 15)))
	end

	-- Skewer Shuffle (em-173). USER 17 Dec 20:16: "make a handler for this minigame." / "you
	-- have to get behind walls to say safe from the skewers/lances". From the game's client
	-- module: a 4 x 4 floor with lances on all four sides (`Spike.spikos1..4`, four lances
	-- `s1..s4` each, one per row or column) and three walls standing on cells. `Trigger`
	-- names the side about to strike: its lances pull back for a third of a second, wait
	-- (1.9 s at first, less as `timet` falls), then shoot across their lane until they meet a
	-- wall, stay out 1.5 s and go back. So for a strike from one side the safe cells are the
	-- ones with a wall between them and that side, in the same lane.
	-- This reads the lanes from where the lances sit and the walls from what stands on each
	-- cell, so it does not depend on the map. On a warning it walks you (round the walls,
	-- cell by cell) to the nearest cell that is behind a wall for every side now striking;
	-- between strikes it waits on the cell that is nearest to cover from all four sides.
	-- Walking only.
	EM.handlers["Skewer Shuffle"] = function(round)
		local model = round.model
		local spikes = model:WaitForChild("Spike", 10)
		local trigger = model:WaitForChild("Trigger", 10)
		local timet = model:FindFirstChild("timet")
		if not (spikes and trigger) then
			log("Skewer Shuffle: the lances were not found; left to you")
			return
		end
		task.wait(0.3)
		-- The four sides: which way each fires, and where its lanes are.
		local sides, middle, count = {}, Vector3.zero, 0
		for _, side in ipairs(spikes:GetChildren()) do
			local spots = {}
			for _, lance in ipairs(side:GetChildren()) do
				if lance:IsA("Model") then
					local head = lance:FindFirstChild("Part")
					table.insert(spots, head and head:IsA("BasePart") and head.Position or lance:GetBoundingBox().Position)
				end
			end
			if #spots >= 2 then
				local sum = Vector3.zero
				for _, spot in ipairs(spots) do
					sum += spot
				end
				local entry = { model = side, spots = spots, centre = sum / #spots }
				sides[side] = entry
				middle += entry.centre
				count += 1
			end
		end
		if count < 4 then
			log(("Skewer Shuffle: only %d sides of lances found; left to you"):format(count))
			return
		end
		middle /= count
		local xs, zs = {}, {}
		for _, entry in pairs(sides) do
			local lowX, highX, lowZ, highZ = math.huge, -math.huge, math.huge, -math.huge
			for _, spot in ipairs(entry.spots) do
				lowX, highX = math.min(lowX, spot.X), math.max(highX, spot.X)
				lowZ, highZ = math.min(lowZ, spot.Z), math.max(highZ, spot.Z)
			end
			-- Lances spread along x fire along z, and the other way round.
			entry.alongZ = highX - lowX > highZ - lowZ
			if entry.alongZ then
				entry.sign = middle.Z > entry.centre.Z and 1 or -1
				if #xs == 0 then
					for _, spot in ipairs(entry.spots) do
						table.insert(xs, spot.X)
					end
				end
			else
				entry.sign = middle.X > entry.centre.X and 1 or -1
				if #zs == 0 then
					for _, spot in ipairs(entry.spots) do
						table.insert(zs, spot.Z)
					end
				end
			end
		end
		table.sort(xs)
		table.sort(zs)
		if #xs < 2 or #zs < 2 then
			log("Skewer Shuffle: could not work out the floor's lanes; left to you")
			return
		end
		local pitch = (xs[#xs] - xs[1]) / (#xs - 1)
		local first = root()
		local level = first and first.Position.Y or middle.Y
		local function nearest(list, value)
			local best, gap = 1, math.huge
			for index, at in ipairs(list) do
				if math.abs(at - value) < gap then
					best, gap = index, math.abs(at - value)
				end
			end
			return best, gap
		end
		-- Which cells have a wall on them.
		local walls, wallsAt, wallCount = {}, 0, 0
		local blocks = model:FindFirstChild("Blocks")
		local function readWalls()
			local found, total = {}, 0
			if blocks and #blocks:GetChildren() > 0 then
				for _, block in ipairs(blocks:GetChildren()) do
					if block:IsA("PVInstance") then
						local at = block:IsA("Model") and block:GetBoundingBox().Position or block:GetPivot().Position
						local ix, gapX = nearest(xs, at.X)
						local iz, gapZ = nearest(zs, at.Z)
						if gapX < pitch * 0.6 and gapZ < pitch * 0.6 and not found[ix * 10 + iz] then
							found[ix * 10 + iz] = true
							total += 1
						end
					end
				end
			else
				local params = OverlapParams.new()
				local skip = { spikes }
				for _, other in ipairs(playersService:GetPlayers()) do
					if other.Character then
						table.insert(skip, other.Character)
					end
				end
				local dolls = workspace:FindFirstChild("Ragdolls")
				if dolls then
					table.insert(skip, dolls)
				end
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = skip
				for ix, x in ipairs(xs) do
					for iz, z in ipairs(zs) do
						for _, piece in ipairs(workspace:GetPartBoundsInBox(CFrame.new(x, level + 0.5, z), Vector3.new(5, 3, 5), params)) do
							if piece.Transparency < 1 and piece.Size.Y > 3 then
								found[ix * 10 + iz] = true
								total += 1
								break
							end
						end
					end
				end
			end
			walls, wallCount = found, total
		end
		---Cells with a wall between them and a side.
		local function cover(entry)
			local safe = {}
			if entry.alongZ then
				for ix = 1, #xs do
					local behind = false
					for step = 1, #zs do
						local iz = entry.sign > 0 and step or #zs + 1 - step
						if walls[ix * 10 + iz] then
							behind = true
						elseif behind then
							safe[ix * 10 + iz] = true
						end
					end
				end
			else
				for iz = 1, #zs do
					local behind = false
					for step = 1, #xs do
						local ix = entry.sign > 0 and step or #xs + 1 - step
						if walls[ix * 10 + iz] then
							behind = true
						elseif behind then
							safe[ix * 10 + iz] = true
						end
					end
				end
			end
			return safe
		end
		---Steps to every cell from one cell, going round the walls, and the way back.
		local function spread(from)
			local steps, back, queue, head = { [from] = 0 }, {}, { from }, 1
			while queue[head] do
				local cell = queue[head]
				head += 1
				local ix, iz = math.floor(cell / 10), cell % 10
				for _, move in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
					local nx, nz = ix + move[1], iz + move[2]
					local nextCell = nx * 10 + nz
					if nx >= 1 and nx <= #xs and nz >= 1 and nz <= #zs and not walls[nextCell] and not steps[nextCell] then
						steps[nextCell] = steps[cell] + 1
						back[nextCell] = cell
						table.insert(queue, nextCell)
					end
				end
			end
			return steps, back
		end
		local threats = {}
		local strikes, madeIt, late, noCover = 0, 0, 0, 0
		local link = trigger.OnClientEvent:Connect(function(side)
			local entry = sides[side]
			if not entry then
				return
			end
			local now = os.clock()
			local pause = math.max(2.2 - (2 - (timet and timet.Value or 2)) / 1.19, 0.2)
			strikes += 1
			threats[entry] = { strike = now + 0.33 + pause, till = now + 0.33 + pause + 3.4, number = strikes }
		end)
		local human = humanoid()
		local lastHealth = human and human.Health or 100
		local hurt = 0
		local healthLink = human and human.HealthChanged:Connect(function(value)
			if value < lastHealth - 1 then
				hurt += 1
				local part = root()
				local ix = part and nearest(xs, part.Position.X) or 0
				local iz = part and nearest(zs, part.Position.Z) or 0
				local live = 0
				for _ in pairs(threats) do
					live += 1
				end
				log(("Skewer Shuffle: lost %.0f health on cell %d,%d (%s; %d sides striking, %d walls seen)"):format(lastHealth - value, ix, iz, walls[ix * 10 + iz] and "a wall cell" or "open cell", live, wallCount))
			end
			lastHealth = value
		end)
		local goalCell, lastNote = nil, 0
		while round.live() do
			local part = root()
			if part then
				local now = os.clock()
				if now - wallsAt > 0.2 then
					wallsAt = now
					readWalls()
				end
				local ix, iz = nearest(xs, part.Position.X), nearest(zs, part.Position.Z)
				local here = ix * 10 + iz
				local steps, back = spread(here)
				-- Cells behind a wall for every side now striking; the soonest one alone if
				-- there is no cell that covers them all.
				local active, soonest = {}, nil
				for entry, threat in pairs(threats) do
					if now > threat.till then
						threats[entry] = nil
					else
						table.insert(active, entry)
						if not soonest or threat.strike < threats[soonest].strike then
							soonest = entry
						end
					end
				end
				local target, targetSteps
				local function pick(list)
					local covers = {}
					for _, entry in ipairs(list) do
						table.insert(covers, cover(entry))
					end
					local best, least
					for cell, far in pairs(steps) do
						local good = true
						for _, safe in ipairs(covers) do
							if not safe[cell] then
								good = false
								break
							end
						end
						if good and (not least or far < least) then
							best, least = cell, far
						end
					end
					return best, least
				end
				if #active > 0 then
					target, targetSteps = pick(active)
					if not target and #active > 1 then
						target, targetSteps = pick({ soonest })
					end
					local threat = threats[soonest]
					if not threat.judged and now >= threat.strike then
						threat.judged = true
						local safe = cover(soonest)
						if safe[here] then
							madeIt += 1
						elseif target then
							late += 1
							log(("Skewer Shuffle: strike %d arrived with you %d cells from cover"):format(threat.number, targetSteps or -1))
						else
							noCover += 1
							log(("Skewer Shuffle: strike %d: no cell behind a wall could be reached (%d walls seen)"):format(threat.number, wallCount))
						end
					end
					round.detail = target and ("lances coming from %d side(s): cover is %d cells away"):format(#active, targetSteps) or "lances coming and no cover in reach"
				else
					-- Waiting: the cell from which cover from any side is nearest.
					local best, least
					local covers = {}
					for _, entry in pairs(sides) do
						table.insert(covers, cover(entry))
					end
					for cell in pairs(steps) do
						local from = cell == here and steps or spread(cell)
						local total = 0
						for _, safe in ipairs(covers) do
							local near = 6
							for safeCell in pairs(safe) do
								if from[safeCell] and from[safeCell] < near then
									near = from[safeCell]
								end
							end
							total += near * near
						end
						total += steps[cell] * 0.1
						if not least or total < least - 0.001 then
							best, least = cell, total
						end
					end
					target = best
					round.detail = ("waiting for the next strike; %d walls seen, %d strikes so far"):format(wallCount, strikes)
				end
				if target then
					-- Walk it a cell at a time, round the walls.
					local stepTo = target
					while back[stepTo] and back[stepTo] ~= here do
						stepTo = back[stepTo]
					end
					local centreHere = Vector3.new(xs[ix], part.Position.Y, zs[iz])
					local goal = Vector3.new(xs[math.floor(stepTo / 10)], part.Position.Y, zs[stepTo % 10])
					-- (Square up on my own cell first when the way on turns a corner.)
					if stepTo ~= target and flat(centreHere - part.Position).Magnitude > pitch * 0.35 then
						local way = flat(goal - centreHere)
						local off = flat(part.Position - centreHere)
						if way.Magnitude > 0 and math.abs(off:Dot(way.Unit)) < off.Magnitude * 0.7 then
							goal = centreHere
						end
					end
					if flat(goal - part.Position).Magnitude > 0.8 then
						Move.to(goal)
					end
				end
			end
			runService.Heartbeat:Wait()
		end
		link:Disconnect()
		if healthLink then
			healthLink:Disconnect()
		end
		log(("Skewer Shuffle: %d strikes: behind a wall in time %d, late %d, no cover %d; hurt %d times; %d walls seen at the end (lanes %.0f apart)"):format(strikes, madeIt, late, noCover, hurt, wallCount, pitch))
	end

	-- Conveyor Conundrum (em-177). USER 17 Dec 20:32: "make a handler for this minigame that
	-- keeps going forward and avoiding the obstacles to stay on the conveyor". Watched for 22 s
	-- of a round (Cyber Factory): the belt (`map.conveyor`, 115 long and 53 wide) carries you
	-- at 12 studs a second towards the pit at its end, and crates (12 wide) and containers (24
	-- wide) in `obsts` come down it at 14 studs a second, one every 1.75 s, 12 tall so they
	-- cannot be jumped: one that catches you pushes you along to the pit.
	-- This walks you up the belt against its pull and keeps you about a third of the way
	-- down it (well clear of the pit, and far enough from where the crates come out to see
	-- them coming), and steps sideways to the nearest gap the next crate leaves, choosing
	-- the side that also clears the one after it when it can get there in time. Walking only.
	EM.handlers["Conveyor Conundrum"] = function(round)
		local model = round.model
		local map = model:WaitForChild("map", 10)
		local belts = map and map:WaitForChild("conveyor", 10)
		local crates = model:WaitForChild("obsts", 10)
		if not (belts and crates) then
			log("Conveyor Conundrum: the belt or the obstacles were not found; left to you")
			return
		end
		local belt
		for _, piece in ipairs(belts:GetDescendants()) do
			if piece:IsA("BasePart") and (not belt or piece.Size.X * piece.Size.Z > belt.Size.X * belt.Size.Z) then
				belt = piece
			end
		end
		if not belt then
			log("Conveyor Conundrum: no belt part; left to you")
			return
		end
		local function span(piece, way)
			local frame, size = piece.CFrame, piece.Size / 2
			return math.abs(frame.RightVector:Dot(way)) * size.X + math.abs(frame.UpVector:Dot(way)) * size.Y + math.abs(frame.LookVector:Dot(way)) * size.Z
		end
		-- Which way the belt carries: its own velocity, or its long side towards the pit.
		local flow = flat(belt.AssemblyLinearVelocity)
		local pull = flow.Magnitude
		if pull < 1 then
			local long = math.abs(belt.CFrame.RightVector.Y) < 0.5 and belt.Size.X >= belt.Size.Z and belt.CFrame.RightVector or belt.CFrame.LookVector
			local pit = map:FindFirstChild("pit") or map:FindFirstChild("pit2")
			flow = flat(long)
			if pit and (pit.Position - belt.Position):Dot(flow) < 0 then
				flow = -flow
			end
			pull = 12
		end
		flow = flow.Unit
		local side = Vector3.new(-flow.Z, 0, flow.X)
		local centre = belt.Position
		local halfLong, halfWide = span(belt, flow), span(belt, side)
		local edge = halfWide - 2.5
		-- Where to hold: between a fifth and a third of the way down from where they come out.
		local holdFar, holdNear = -halfLong + halfLong * 2 * 0.36, -halfLong + halfLong * 2 * 0.24
		local seen = {}
		local advancing = true
		local dodges, pushed, lastGoal, nearest = 0, 0, nil, math.huge
		local lastPushed = 0
		log(("Conveyor Conundrum: belt %.0f long, %.0f wide, carrying at %.0f studs/s"):format(halfLong * 2, halfWide * 2, pull))
		while round.live() do
			local part, human = root(), humanoid()
			if part and human then
				local now = os.clock()
				local speed = math.max(human.WalkSpeed, 8)
				local off = part.Position - centre
				local along, across = off:Dot(flow), off:Dot(side)
				-- Every obstacle: where it is along and across the belt, how wide, how fast.
				local list = {}
				for _, crate in ipairs(crates:GetChildren()) do
					local body = crate:FindFirstChild("middle")
					if not (body and body:IsA("BasePart")) and crate:IsA("Model") then
						body = crate.PrimaryPart or crate:FindFirstChildWhichIsA("BasePart")
					end
					if body and body:IsA("BasePart") then
						local at = body.Position - centre
						local track = seen[crate]
						local place = at:Dot(flow)
						if not track then
							track = { place = place, time = now, pace = 14 }
							seen[crate] = track
						elseif now - track.time > 0.15 then
							local measured = (place - track.place) / (now - track.time)
							if measured > 2 and measured < 60 then
								track.pace = measured
							end
							track.place, track.time = place, now
						end
						table.insert(list, { along = place, across = at:Dot(side), long = span(body, flow), wide = span(body, side), pace = track.pace })
					end
				end
				for crate in pairs(seen) do
					if not crate.Parent then
						seen[crate] = nil
					end
				end
				-- The ones still to pass me, soonest first, and any that is beside me now.
				local coming, beside = {}, {}
				for _, entry in ipairs(list) do
					local front = entry.along + entry.long
					local back = entry.along - entry.long
					if back > along + 1.5 then
						-- gone past
					elseif front >= along - 1.5 then
						table.insert(beside, entry)
						entry.eta = 0
						table.insert(coming, entry)
					else
						-- (I walk up the belt at my speed less its pull; it comes down at its pace.)
						entry.eta = (along - 1.5 - front) / math.max(entry.pace + (advancing and speed - pull or -pull), 4)
						if entry.eta < 4.5 then
							table.insert(coming, entry)
						end
					end
				end
				table.sort(coming, function(a, b)
					return a.eta < b.eta
				end)
				-- How far across I can go: not through something that is beside me.
				local low, high = -edge, edge
				for _, entry in ipairs(beside) do
					if math.abs(across - entry.across) >= entry.wide + 1 then
						if entry.across < across then
							low = math.max(low, entry.across + entry.wide + 1.6)
						else
							high = math.min(high, entry.across - entry.wide - 1.6)
						end
					end
				end
				local function blocked(entry, spot)
					return math.abs(spot - entry.across) < entry.wide + 2.6
				end
				local first, second = coming[1], coming[2]
				local best, bestCost
				local sideways = speed * 0.85
				for spot = -edge, edge, 1 do
					if spot >= low - 0.5 and spot <= high + 0.5 then
						local cost = math.abs(spot - across) * 0.6 + math.max(math.abs(spot) - (edge - 4), 0) * 2
						if first then
							if blocked(first, spot) then
								cost += 400
							elseif math.abs(spot - across) > sideways * first.eta + 1 then
								-- clear but too far to get to before it arrives
								cost += 150 + (math.abs(spot - across) - sideways * first.eta) * 6
							end
						end
						if second and blocked(second, spot) then
							-- (Fine if there is time to step out again between the two.)
							local between = second.eta - (first and first.eta or 0)
							cost += between > 1.1 and 12 or 60
						end
						if lastGoal and math.abs(spot - lastGoal) < 1.5 then
							cost -= 3
						end
						if not bestCost or cost < bestCost then
							best, bestCost = spot, cost
						end
					end
				end
				best = best or math.clamp(across, low, high)
				if lastGoal and math.abs(best - lastGoal) > 4 then
					dodges += 1
				end
				lastGoal = best
				if first then
					nearest = math.min(nearest, first.eta)
				end
				-- Being shoved: something right behind me and I am going its way.
				if first and first.eta == 0 and blocked(first, across) and flat(part.AssemblyLinearVelocity):Dot(flow) > pull * 0.9 then
					if now - lastPushed > 1.5 then
						pushed += 1
					end
					lastPushed = now
				end
				-- Up the belt when I am further down it than I want, coasting when far up it.
				if along > holdFar then
					advancing = true
				elseif along < holdNear then
					advancing = false
				end
				local sidestep = math.clamp((best - across) * 0.6, -1, 1)
				local urgent = first and first.eta < 1.2 and blocked(first, across)
				local forward = advancing and 1 or 0
				if along > halfLong * 0.55 then
					-- Close to the pit: getting up the belt comes first.
					sidestep = math.clamp(sidestep, -0.55, 0.55)
					forward = 1
				elseif urgent then
					forward = advancing and 0.5 or 0
				end
				local way = -flow * forward + side * sidestep
				if way.Magnitude > 0.08 then
					local goal = part.Position + way.Unit * 9
					Move.to(Vector3.new(goal.X, part.Position.Y, goal.Z))
				end
				round.detail = ("%s; %d coming%s; %d side steps"):format(advancing and "walking up the belt" or "holding my place", #coming, first and (", next in %.1fs"):format(first.eta) or "", dodges)
			end
			runService.Heartbeat:Wait()
		end
		log(("Conveyor Conundrum: %d side steps, caught by an obstacle %d times, the closest call was %.1fs"):format(dodges, pushed, nearest == math.huge and 0 or nearest))
	end

	-- Avalanche. USER: "make a handler for that last minigame to jump over the avalanche
	-- stuff". The avalanche is the parts named `snowball` straight under the minigame's
	-- model: flat discs 20 across and 5 high that slide down the slope through the ledge you
	-- stand on and kill on touch. Each one's path is read from how it is moving. Two things
	-- are done with that: (1) you are kept on the part of the ledge that the discs about to
	-- arrive will pass furthest from, and (2) whenever one is still going to pass under you,
	-- you jump so that the top of the jump is the moment its middle is under you. A jump
	-- clears 5 studs for only about a quarter of a second, so on a slow disc stepping aside
	-- is what saves you and the jump is the backstop. Written from the recorder's notes, not
	-- watched live: the log says how near each one came and whether you were in the air.
	EM.handlers["Avalanche"] = function(round)
		local model = round.model
		local STEP = 3
		local cells
		local tracks = {}
		local target
		local jumps, passes, underfoot, closest = 0, 0, 0, math.huge
		local lastPlan, tight, toldDown = "no disc had been coming", 0, false
		local function survey(part)
			local starting = model:FindFirstChild("starting")
			local starts = starting and (starting:FindFirstChild("starts") or starting:FindFirstChild("nstarts"))
			local frame, size
			if starts and #starts:GetChildren() >= 3 then
				frame, size = starts:GetBoundingBox()
			else
				frame, size = CFrame.new(part.Position), Vector3.new(40, 6, 16)
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local ignore = { localPlayer.Character }
			for _, child in ipairs(model:GetChildren()) do
				if child.Name == "snowball" or child.Name == "starting" or child.Name == "eggos" or child.Name == "avabar" then
					table.insert(ignore, child)
				end
			end
			for _, player in ipairs(playersService:GetPlayers()) do
				if player.Character then
					table.insert(ignore, player.Character)
				end
			end
			params.FilterDescendantsInstances = ignore
			local function floorAt(x, z)
				local hit = workspace:Raycast(Vector3.new(x, frame.Position.Y + size.Y / 2 + 10, z), Vector3.new(0, -(size.Y + 24), 0), params)
				return hit and hit.Instance.CanCollide and hit.Normal.Y > 0.5 and hit.Position or nil
			end
			local found = {}
			local halfX, halfZ = size.X / 2 + 4, size.Z / 2 + 4
			for x = -halfX, halfX, STEP do
				for z = -halfZ, halfZ, STEP do
					local wx, wz = frame.Position.X + x, frame.Position.Z + z
					local at = floorAt(wx, wz)
					if at and floorAt(wx + 2.5, wz) and floorAt(wx - 2.5, wz) and floorAt(wx, wz + 2.5) and floorAt(wx, wz - 2.5) then
						table.insert(found, at)
					end
				end
			end
			return found
		end
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				local here = flat(part.Position)
				local airborne = human.FloorMaterial == Enum.Material.Air
				-- Every disc on its way: where it is, which way and how fast, how wide.
				local balls = {}
				local alive = {}
				for _, child in ipairs(model:GetChildren()) do
					if child.Name == "snowball" and child:IsA("BasePart") then
						alive[child] = true
						local track = tracks[child]
						local position = flat(child.Position)
						if not track then
							track = { pos = position, t = now, vel = flat(child.AssemblyLinearVelocity), nearest = math.huge }
							tracks[child] = track
						elseif now - track.t > 0.06 then
							local measured = (position - track.pos) / (now - track.t)
							local before = track.vel.Magnitude
							track.vel = track.vel * 0.4 + measured * 0.6
							-- (how fast it is gaining speed down the slope, and how fast it sinks or climbs)
							track.gain = (track.gain or 0) * 0.6 + math.clamp((track.vel.Magnitude - before) / (now - track.t), -60, 120) * 0.4
							track.dropRate = (child.Position.Y - (track.y or child.Position.Y)) / (now - track.t)
							track.y = child.Position.Y
							track.pos, track.t = position, now
						end
						local speed = track.vel.Magnitude
						local radius = math.max(child.Size.X, child.Size.Z) / 2
						local to = here - position
						local gap = to.Magnitude
						track.nearest = math.min(track.nearest, gap)
						if gap < radius + 1 and not track.over then
							track.over = true
							underfoot += 1
							track.air = airborne
						end
						if speed > 3 then
							local heading = track.vel.Unit
							local along = to:Dot(heading)
							if along > -radius - 2 then
								local frame, size = child.CFrame, child.Size
								local halfTall = (math.abs(frame.RightVector.Y) * size.X + math.abs(frame.UpVector.Y) * size.Y + math.abs(frame.LookVector.Y) * size.Z) / 2
								table.insert(balls, { pos = position, heading = heading, speed = speed, radius = radius, level = child.Position.Y, gain = track.gain or 0, dropRate = track.dropRate or 0, halfTall = halfTall, track = track })
							end
						end
					end
				end
				for child, track in pairs(tracks) do
					if not alive[child] or (track.over and (flat(child.Position) - here).Magnitude > 40) then
						if track.nearest < 60 and not track.counted then
							track.counted = true
							passes += 1
							closest = math.min(closest, track.nearest)
							if track.over then
								log(("Avalanche: a disc went under me while I was %s"):format(track.air and "in the air" or "ON THE GROUND"))
							end
						end
						if not alive[child] then
							tracks[child] = nil
						end
					end
				end
				---How far to the side of a point each disc will pass; only discs that get there within `soon` seconds.
				local function clearance(point, soon)
					local best = math.huge
					for _, ball in ipairs(balls) do
						local to = point - ball.pos
						local along = to:Dot(ball.heading)
						if along > -ball.radius and (along - ball.radius) / ball.speed < soon then
							local side = (to - ball.heading * along).Magnitude
							best = math.min(best, side - ball.radius - 2.5)
						end
					end
					return best
				end
				-- em-152. USER, after going out with 2 jumps made and both discs cleared: "jump over
				-- the avalanche things." / "there's no need to move at all. you can just jump over
				-- them." The walking is gone: it kept you stepping about a ledge that is not level
				-- (so you were often off the ground just when a jump was due) and into the paths of
				-- other discs. You now stay where you are and only jump. For each disc that will pass
				-- under you: when its middle gets to you (its speed AND how fast it is speeding up),
				-- how high its top will be against your feet then, and so how long your jump is
				-- above it. The jump goes off so that its highest point is when the middle is under
				-- you. If you go down, the log says where the nearest disc was and what the plan was.
				if #balls > 0 then
					local gravity = workspace.Gravity
					local launch = human.UseJumpPower and human.JumpPower or math.sqrt(2 * gravity * human.JumpHeight)
					local rise = launch / gravity
					local apex = launch * launch / (2 * gravity)
					local feet = part.Position.Y - (human.HipHeight + part.Size.Y / 2)
					if human.RigType == Enum.HumanoidRigType.R6 then
						feet = part.Position.Y - 3
					end
					local soonest, plan
					for _, ball in ipairs(balls) do
						local to = here - ball.pos
						local along = to:Dot(ball.heading)
						local side = (to - ball.heading * along).Magnitude
						if side < ball.radius + 1.5 and along > 0 then
							-- along = speed * t + gain * t^2 / 2
							local arrives = along / ball.speed
							if ball.gain > 1 then
								arrives = (-ball.speed + math.sqrt(ball.speed * ball.speed + 2 * ball.gain * along)) / ball.gain
							end
							if not soonest or arrives < soonest then
								local top = ball.level + ball.dropRate * arrives + ball.halfTall
								local need = math.max(top - feet, 0) + 0.4
								local chord = math.sqrt(math.max(ball.radius * ball.radius - side * side, 0)) + 1.2
								local speedThen = ball.speed + math.max(ball.gain, 0) * arrives
								local under = 2 * chord / math.max(speedThen, 1)
								local above = apex > need and 2 * math.sqrt(2 * (apex - need) / gravity) or 0
								soonest = arrives
								plan = { arrives = arrives, need = need, under = under, above = above, speed = speedThen, side = side, ball = ball }
							end
						end
					end
					if plan then
						lastPlan = ("disc %.2fs away at %.0f studs/s, %.1f studs off its middle line; its top %.1f studs above my feet (a jump reaches %.1f); under me for %.2fs, I am above it for %.2fs"):format(plan.arrives, plan.speed, plan.side, plan.need - 0.4, apex, plan.under, plan.above)
						if plan.arrives <= rise + 0.035 and plan.arrives > rise - 0.14 and Move.canLeap(human) and not plan.ball.track.jumped then
							plan.ball.track.jumped = true
							Move.leap(human)
							jumps += 1
							if plan.above < plan.under then
								tight += 1
							end
						end
						round.detail = ("jumping only: next disc in %.1fs; %d jumps, %d passed"):format(plan.arrives, jumps, passes)
					else
						round.detail = ("jumping only: %d discs about, none coming under you; %d jumps"):format(#balls, jumps)
					end
				else
					round.detail = ("no disc on its way (%d passed, %d jumps)"):format(passes, jumps)
				end
			end
			if part and human and human.Health <= 0 and not toldDown then
				toldDown = true
				local nearest, gap
				for _, child in ipairs(model:GetChildren()) do
					if child.Name == "snowball" and child:IsA("BasePart") then
						local away = (flat(child.Position) - flat(part.Position)).Magnitude
						if not gap or away < gap then
							nearest, gap = child, away
						end
					end
				end
				log(("Avalanche: down. Nearest disc %s; the last plan was: %s"):format(nearest and ("%.1f studs from me (flat), its middle %.1f studs %s mine, size %s"):format(gap, math.abs(nearest.Position.Y - part.Position.Y), nearest.Position.Y > part.Position.Y and "above" or "below", tostring(nearest.Size)) or "none in the map", lastPlan))
			end
			task.wait(0.03)
		end
		log(("Avalanche: %d discs passed, %d went under me, nearest %.1f studs from its middle (it is 10 wide each way); %d jumps, %d of them with the disc under me for longer than the jump stays above it; jumping only, no walking"):format(passes, underfoot, closest == math.huge and -1 or closest, jumps, tight))
	end

	-- Missile Command (racing). USER: "make a handler for this minigame too. it should control
	-- the rocket with wasd, and avoid the obstacles, eventually getting to the end." From the
	-- game's own ShipLocalScript: the rocket flies itself forward at 50 studs a second; W and
	-- S tip the nose up and down and A and D turn it, each at 100 degrees a second, read
	-- straight off the keyboard (IsKeyDown); it dies when a short ray from its nose (5.3
	-- studs) meets anything in `Map`, and wins when that thing is the part named `Goal`.
	-- So the handler only holds and lets go of W, A, S and D. Twelve times a second it flies
	-- 81 short futures ahead in its head (each of left / straight / right and up / level /
	-- down for a third of a second, then again for the rest of 1.6 s), with the same ray the
	-- game uses plus feelers 3 studs to the sides, and holds the keys of the future that
	-- stays clear and ends nearest the goal. Written from the recorded script, not watched live.
	-- em-102. USER: "treat them as moving objects and avoid them." Parts of the course that
	-- move (found by watching every part for a change of place or facing) are taken out of
	-- the plain ray test and flown against where they WILL be: each one's motion is read as
	-- a slide (its speed) or a turn about a fixed centre (its axis, centre and rate, worked
	-- out from two looks a moment apart), its box is carried forward to each tenth of a
	-- second of the look-ahead, and the rocket's path for that tenth is tested against it
	-- (2 studs fatter than it is; 4.5 studs fatter counts as a near miss).
	EM.handlers["Missile Command"] = function(round)
		local model = round.model
		local map = model:WaitForChild("Map", 8)
		local started = model:FindFirstChild("Started")
		if not map then
			round.detail = "could not find the course"
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		local goal = map:FindFirstChild("Goal", true)
		local only = RaycastParams.new()
		only.FilterType = Enum.RaycastFilterType.Include
		only.FilterDescendantsInstances = { map }
		local held, method = {}, 1
		local courseParts = {}
		for _, item in ipairs(map:GetDescendants()) do
			if item:IsA("BasePart") and item.Name ~= "Goal" then
				table.insert(courseParts, item)
			end
		end
		local lastSeen, movers, moverCount, scannedAt = {}, {}, 0, 0
		local extraStatic, moversFolder, spinners, fixedThings = {}, nil, 0, 0
		local function refilter()
			local include, dirty = {}, {}
			for item in pairs(movers) do
				local top = item
				while top.Parent and top.Parent ~= map do
					top = top.Parent
				end
				dirty[top] = true
			end
			for _, child in ipairs(map:GetChildren()) do
				if not dirty[child] then
					table.insert(include, child)
				else
					if child:IsA("BasePart") and not movers[child] then
						table.insert(include, child)
					end
					for _, item in ipairs(child:GetDescendants()) do
						if item:IsA("BasePart") and not movers[item] then
							table.insert(include, item)
						end
					end
				end
			end
			for _, body in ipairs(extraStatic) do
				table.insert(include, body)
			end
			only.FilterDescendantsInstances = include
		end
		-- em-115. USER: "fix the handler for the last minigame". That round: out after 29 s,
		-- "0 moving parts tracked of 1890". The obstacles are not in `Map` at all. The game's
		-- ShipLocalScript clones `Movers` (a folder beside Map) three seconds in, and its death
		-- ray is tested against Map AND every Movers child's `Model`. The handler only ever
		-- looked at Map, so it flew straight through where the spinners are. Now every Movers
		-- child's Model is an obstacle; a Spinner / BigSpinner is flown against where it will
		-- be, from the game's own rule (it turns about its Center's own Z axis at 0.4 x Speed
		-- degrees a second, a BigSpinner at 0.08 x Speed, times the bonus-round speed, while
		-- within 300 studs of the camera), and anything else there is a fixed obstacle whose
		-- parts are also watched for movement like the rest of the course.
		local function adoptMovers()
			local folder = model:FindFirstChild("Movers")
			if not folder or folder == moversFolder then
				return
			end
			moversFolder = folder
			extraStatic = {}
			for item, mover in pairs(movers) do
				if mover.known then
					movers[item] = nil
					moverCount -= 1
				end
			end
			spinners, fixedThings = 0, 0
			local values = workspace:FindFirstChild("WorkspaceVals")
			local bonusOn = values and values:FindFirstChild("isbonus")
			local bonusSpeed = model:FindFirstChild("bonusspeed")
			local bonus = (bonusOn and bonusOn.Value and bonusSpeed) and bonusSpeed.Value / 10 or 1
			for _, child in ipairs(folder:GetChildren()) do
				local body = child:FindFirstChild("Model")
				local centre = child:FindFirstChild("Center")
				local rate = child:FindFirstChild("Speed")
				local factor = child.Name == "Spinner" and 0.4 or child.Name == "BigSpinner" and 0.08 or nil
				if body and factor and centre and centre:IsA("BasePart") and rate then
					spinners += 1
					local turn = math.rad(factor * rate.Value * bonus)
					for _, item in ipairs(body:GetDescendants()) do
						if item:IsA("BasePart") then
							local half = item.Size / 2
							movers[item] = { hx = half.X, hy = half.Y, hz = half.Z, radius = half.Magnitude, pred = {}, known = true, kind = "turn", axis = centre.CFrame.ZVector, centre = centre.Position, rate = turn }
							moverCount += 1
						end
					end
				elseif body then
					fixedThings += 1
					table.insert(extraStatic, body)
					for _, item in ipairs(body:GetDescendants()) do
						if item:IsA("BasePart") then
							table.insert(courseParts, item)
						end
					end
				end
			end
			refilter()
			log(("Missile Command: obstacles beside the course found: %d spinners (flown against where they will be), %d fixed"):format(spinners, fixedThings))
		end
		local function scan()
			adoptMovers()
			local changed = false
			for _, item in ipairs(courseParts) do
				if item.Parent and not movers[item] then
					local frame = item.CFrame
					local old = lastSeen[item]
					if old and ((frame.Position - old.Position).Magnitude > 0.05 or frame.LookVector:Dot(old.LookVector) < 0.99999 or frame.UpVector:Dot(old.UpVector) < 0.99999) then
						local half = item.Size / 2
						movers[item] = { hx = half.X, hy = half.Y, hz = half.Z, radius = half.Magnitude, pred = {} }
						moverCount += 1
						changed = true
					end
					lastSeen[item] = frame
				end
			end
			if changed then
				refilter()
			end
		end
		---Does the stretch from p0 to p1 (in the box's own space) pass through a box of these half sizes?
		local function throughBox(p0, p1, hx, hy, hz)
			local low, high = 0, 1
			local dx, dy, dz = p1.X - p0.X, p1.Y - p0.Y, p1.Z - p0.Z
			if math.abs(dx) < 1e-6 then
				if math.abs(p0.X) > hx then
					return false
				end
			else
				local one, two = (-hx - p0.X) / dx, (hx - p0.X) / dx
				if one > two then
					one, two = two, one
				end
				low, high = math.max(low, one), math.min(high, two)
				if low > high then
					return false
				end
			end
			if math.abs(dy) < 1e-6 then
				if math.abs(p0.Y) > hy then
					return false
				end
			else
				local one, two = (-hy - p0.Y) / dy, (hy - p0.Y) / dy
				if one > two then
					one, two = two, one
				end
				low, high = math.max(low, one), math.min(high, two)
				if low > high then
					return false
				end
			end
			if math.abs(dz) < 1e-6 then
				if math.abs(p0.Z) > hz then
					return false
				end
			else
				local one, two = (-hz - p0.Z) / dz, (hz - p0.Z) / dz
				if one > two then
					one, two = two, one
				end
				low, high = math.max(low, one), math.min(high, two)
				if low > high then
					return false
				end
			end
			return true
		end
		local function hold(key, down)
			if held[key] == down then
				return
			end
			held[key] = down
			if method == 1 and virtualInput then
				pcall(function()
					virtualInput:SendKeyEvent(down, key, false, game)
				end)
			else
				local code = CODES[key.Name]
				if code and keypress and keyrelease then
					if down then
						keypress(code)
					else
						keyrelease(code)
					end
				end
			end
		end
		local function letGo()
			for key, down in pairs(held) do
				if down then
					hold(key, false)
				end
			end
		end
		---Where my rocket is and which way it points.
		local function ship()
			local owner = localPlayer.PlayerGui:FindFirstChild("ShipLocalScript", true)
			if owner and getsenv then
				local ok, env = pcall(getsenv, owner)
				if ok and type(env) == "table" and typeof(env.ShipCF) == "CFrame" then
					return env.ShipCF.Position, env.ShipCF.LookVector, env.Sinking == true
				end
			end
			-- Failing that: the rocket model nearest to just in front of my camera.
			local camera = workspace.CurrentCamera
			local spot = camera.CFrame * Vector3.new(0, -1.75, -8.2)
			local best, gap
			for _, child in ipairs(model:GetChildren()) do
				local main = child.Name == "Rocket" and child:FindFirstChild("Main")
				if main and main:IsA("BasePart") then
					local away = (main.Position - spot).Magnitude
					if not gap or away < gap then
						best, gap = main, away
					end
				end
			end
			if best and gap < 12 then
				return best.Position, best.CFrame.LookVector, false
			end
			return nil
		end
		local OPTIONS = { -1, 0, 1 }
		local STEPS, DT, FIRST = 16, 0.1, 3
		local lastTurn, lastTip = 0, 0
		local speed, lastPos, lastAt = 50, nil, os.clock()
		local nearest, plans, noWay, sawYaw, askedSince = math.huge, 0, 0, nil, nil
		local finished, course
		while round.live() do
			local now = os.clock()
			local position, look, sinking = ship()
			if position and not sinking and (not started or started.Value) and (not isrbxactive or isrbxactive() or method == 1) then
				if lastPos and now - lastAt > 0.03 then
					local measured = (position - lastPos).Magnitude / (now - lastAt)
					if measured > 10 and measured < 400 then
						speed = speed * 0.7 + measured * 0.3
					end
				end
				lastPos, lastAt = position, now
				local theta = math.atan2(-look.X, -look.Z)
				local phi = math.asin(math.clamp(look.Y, -1, 1))
				if not course then
					local level = flat(look)
					course = level.Magnitude > 0.1 and level.Unit or nil
				end
				if goal and goal.Parent then
					nearest = math.min(nearest, (goal.Position - position).Magnitude)
				end
				-- Asked to turn and nothing turned: the keys are not getting through this way.
				if lastTurn ~= 0 then
					askedSince = askedSince or now
					sawYaw = sawYaw or theta
					if now - askedSince > 0.6 then
						if math.abs(theta - sawYaw) < math.rad(5) and method == 1 then
							letGo()
							method = 2
							log("Missile Command: the rocket did not turn to the first way of pressing keys; using real key presses")
						end
						askedSince, sawYaw = nil, nil
					end
				else
					askedSince, sawYaw = nil, nil
				end
				-- The moving parts: what each is doing, and where its box will be at each step.
				if now - scannedAt > 0.35 then
					scannedAt = now
					scan()
				end
				local near = {}
				for item, mover in pairs(movers) do
					if item.Parent then
						local frame = item.CFrame
						if mover.known then
							-- (a spinner: how it turns is known; only where it is now is read)
							mover.now, mover.nowAt = frame, now
						elseif not mover.now then
							mover.now, mover.nowAt = frame, now
						elseif now - mover.nowAt >= 0.07 then
							local span = now - mover.nowAt
							local change = frame * mover.now:Inverse()
							local axis, angle = change:ToAxisAngle()
							-- em-123 (USER: "still died on that rocket minigame": 670 of 1,890 course parts
							-- were being flown against as movers, 72 of 304 decisions found "no clear way",
							-- and the rocket met the course itself). A part that moved once, or only
							-- trembles, is no mover: two looks 0.07 s apart turn a tremble into a wild
							-- spin about a far-off centre, the part's real place leaves the look-ahead and
							-- phantom copies of it sweep the lane. So: a turn must be a believable one
							-- (0.05 to 7 rad/s, centre within 400 studs) and agree with the look before;
							-- a slide under 0.4 studs/s is standing still; anything else is flown against
							-- exactly where it is now.
							local rate = angle / span
							local turning = false
							if math.abs(angle) > 0.003 and math.abs(math.tan(angle / 2)) > 1e-4 and math.abs(rate) >= 0.05 and math.abs(rate) <= 7 then
								local shift = change.Position
								local across = shift - axis * shift:Dot(axis)
								local centre = 0.5 * (across + axis:Cross(across) / math.tan(angle / 2))
								centre = centre + axis * frame.Position:Dot(axis)
								if (centre - frame.Position).Magnitude < 400 then
									local same = mover.kind == "turn" and mover.axis and math.abs(mover.axis:Dot(axis)) > 0.9 and (mover.centre - centre).Magnitude < 6
									mover.steady = same and (mover.steady or 0) + 1 or 0
									if same and mover.axis:Dot(axis) < 0 then
										axis, rate = -axis, -rate
									end
									mover.kind, mover.axis, mover.centre = "turn", axis, centre
									mover.rate = same and (mover.rate * 0.6 + rate * 0.4) or rate
									turning = true
								end
							end
							if not turning then
								local velocity = (frame.Position - mover.now.Position) / span
								if velocity.Magnitude < 0.4 or velocity.Magnitude > 150 then
									velocity = Vector3.zero
								end
								mover.kind, mover.velocity, mover.steady = "slide", velocity, 0
							end
							mover.now, mover.nowAt = frame, now
						end
						if mover.kind and (frame.Position - position).Magnitude < 150 + mover.radius then
							local late = now - mover.nowAt
							for step = 1, STEPS do
								local ahead = late + (step - 0.5) * DT
								if mover.kind == "turn" and (mover.known or (mover.steady or 0) >= 2) then
									mover.pred[step] = CFrame.new(mover.centre) * CFrame.fromAxisAngle(mover.axis, mover.rate * ahead) * CFrame.new(-mover.centre) * mover.now
								elseif mover.kind == "turn" then
									-- (a turn seen only once or twice: where it is now, until it proves itself)
									mover.pred[step] = mover.now
								else
									mover.pred[step] = mover.now + mover.velocity * ahead
								end
							end
							mover.reach2 = (mover.radius + 14) ^ 2
							table.insert(near, mover)
						end
					else
						movers[item] = nil
					end
				end
				local turnRate = math.rad(100)
				local bestScore, bestTurn, bestTip, bestClear
				for _, turn1 in ipairs(OPTIONS) do
					for _, tip1 in ipairs(OPTIONS) do
						for _, turn2 in ipairs(OPTIONS) do
							for _, tip2 in ipairs(OPTIONS) do
								local at, yaw, pitch = position, theta, phi
								local score, crashed, won = 0, nil, nil
								for step = 1, STEPS do
									local turn, tip = turn1, tip1
									if step > FIRST then
										turn, tip = turn2, tip2
									end
									-- (D is +1 and turns right, which is the angle going down.)
									yaw -= turn * turnRate * DT
									pitch = math.clamp(pitch + tip * turnRate * DT, -1.2, 1.2)
									local cosine = math.cos(pitch)
									local heading = Vector3.new(-math.sin(yaw) * cosine, math.sin(pitch), -math.cos(yaw) * cosine)
									local travel = heading * speed * DT
									local hit = workspace:Raycast(at, travel + heading * 5.3, only)
									if hit then
										if hit.Instance.Name == "Goal" then
											won = step
										else
											crashed = step
										end
										break
									end
									-- Feelers to the sides, two at a time, so a near miss counts against it.
									local right = heading:Cross(Vector3.yAxis)
									right = right.Magnitude > 0.01 and right.Unit or Vector3.xAxis
									local up = right:Cross(heading)
									local offset = (step % 2 == 0 and right or up) * 3
									if workspace:Raycast(at + offset, travel, only) or workspace:Raycast(at - offset, travel, only) then
										score -= 25 * (1 - step / (STEPS + 1))
									end
									-- The moving parts, where they will be during this step.
									for _, mover in ipairs(near) do
										local frame = mover.pred[step]
										local gap = frame.Position - at
										if gap.X * gap.X + gap.Y * gap.Y + gap.Z * gap.Z < mover.reach2 then
											local p0 = frame:PointToObjectSpace(at)
											local p1 = frame:PointToObjectSpace(at + travel + heading * 5.3)
											if throughBox(p0, p1, mover.hx + 2, mover.hy + 2, mover.hz + 2) then
												crashed = step
												break
											elseif throughBox(p0, p1, mover.hx + 4.5, mover.hy + 4.5, mover.hz + 4.5) then
												score -= 25 * (1 - step / (STEPS + 1))
											end
										end
									end
									if crashed then
										break
									end
									at += travel
								end
								if won then
									score += 5000 - won * 20
								elseif crashed then
									score -= 3000 - crashed * 150
								end
								if goal and goal.Parent then
									score -= (goal.Position - at).Magnitude
								elseif course then
									-- (No goal part to be seen: keep going the way the course started.)
									score += (at - position):Dot(course)
								end
								-- Level flight unless there is a reason, and no flapping between choices.
								score -= math.abs(pitch) * 12
								if turn1 == lastTurn and tip1 == lastTip then
									score += 4
								end
								if not bestScore or score > bestScore then
									bestScore, bestTurn, bestTip, bestClear = score, turn1, tip1, not crashed
								end
							end
						end
					end
				end
				plans += 1
				if not bestClear then
					noWay += 1
				end
				lastTurn, lastTip = bestTurn, bestTip
				hold(Enum.KeyCode.D, bestTurn > 0)
				hold(Enum.KeyCode.A, bestTurn < 0)
				hold(Enum.KeyCode.W, bestTip > 0)
				hold(Enum.KeyCode.S, bestTip < 0)
				round.detail = ("flying: %s %s; %s; goal %s"):format(bestTurn < 0 and "left" or bestTurn > 0 and "right" or "straight", bestTip > 0 and "up" or bestTip < 0 and "down" or "level", bestClear and "clear ahead" or "NO clear way found", goal and goal.Parent and ("%d studs"):format((goal.Position - position).Magnitude) or "not found")
			else
				letGo()
				if sinking and not finished then
					finished = true
					local what = "nothing seen ahead"
					if position and look then
						local all = RaycastParams.new()
						all.FilterType = Enum.RaycastFilterType.Include
						all.FilterDescendantsInstances = { map, moversFolder }
						local ahead = workspace:Raycast(position - look * 10, look * 40, all)
						if ahead then
							local top = ahead.Instance
							while top.Parent and top.Parent ~= map and top.Parent ~= moversFolder do
								top = top.Parent
							end
							local struck = movers[ahead.Instance]
							local how = "a still part"
							if struck then
								how = struck.kind == "turn" and ("a mover read as turning %.2f rad/s, steady %d"):format(struck.rate or 0, struck.steady or -1) or struck.kind == "slide" and ("a mover read as sliding %.1f studs/s"):format(struck.velocity and struck.velocity.Magnitude or 0) or "a mover not yet read"
							end
							what = ("%s (%s) was in front: part %s, %s, size %s"):format(top.Name, top.Parent == moversFolder and "an obstacle beside the course" or "the course", ahead.Instance.Name, how, tostring(ahead.Instance.Size))
						end
					end
					log(("Missile Command: rocket gone %.0f studs from the goal after %d steering decisions (%d with no clear way); %s"):format(goal and goal.Parent and position and (goal.Position - position).Magnitude or -1, plans, noWay, what))
				end
				if not sinking and now - scannedAt > 0.35 then
					-- (Before the start is the time to learn which parts of the course move.)
					scannedAt = now
					scan()
				end
				round.detail = sinking and "the rocket is gone" or "waiting for the start"
			end
			task.wait(0.08)
		end
		letGo()
		log(("Missile Command: %d steering decisions, %d with no clear way; nearest to the goal %.0f studs; keys sent %s; goal part %s; %d moving parts tracked of %d; %d spinners and %d fixed obstacles beside the course"):format(plans, noWay, nearest == math.huge and -1 or nearest, method == 1 and "the first way" or "as real key presses", goal and "found" or "NOT found", moverCount, #courseParts, spinners, fixedThings))
	end

	-- Bowling Bustle. USER: "make a handler for this that avoids the bowling ball." One
	-- player (WorkspaceVals.controller) bowls; everyone else stands at the end of the lane
	-- as the pins. Watched live: the `Ball` (8 across) leaves z -226 at about 55 studs a
	-- second, the bowler bends it sideways while it is on the lane, and from the end of the
	-- lane (z about -22) it runs dead straight through the standing area (walled in by
	-- `PlayerWalls`: about 37 wide and 40 deep) in three quarters of a second. So: stand at
	-- the back, in the middle, where there is the most time and room; work out where the
	-- ball will cross my depth (its speed and its sideways bend so far); and when that is
	-- within 8.5 studs of me, step to 11 studs clear of it on the side with room. After each
	-- ball, back to the middle. Walking only.
	EM.handlers["Bowling Bustle"] = function(round)
		local model = round.model
		local walls = model:FindFirstChild("PlayerWalls")
		-- The standing area, read off its walls: the two long side walls and the wall at the back.
		local lowX, highX, backZ, frontZ = -18, 18, 19, -20
		if walls then
			local sides, back = {}, nil
			for _, wall in ipairs(walls:GetChildren()) do
				if wall:IsA("BasePart") then
					local frame, size = wall.CFrame, wall.Size
					local deep = math.abs(frame.RightVector.Z) * size.X + math.abs(frame.UpVector.Z) * size.Y + math.abs(frame.LookVector.Z) * size.Z
					local wide = math.abs(frame.RightVector.X) * size.X + math.abs(frame.UpVector.X) * size.Y + math.abs(frame.LookVector.X) * size.Z
					if wall.Name == "PlayerBound" and deep > 150 and wide < 10 then
						table.insert(sides, wall.Position.X)
					elseif wall.Name == "Back" then
						back = wall.Position.Z
					end
				end
			end
			if #sides >= 2 then
				lowX, highX = math.min(sides[1], sides[2]) + 3.5, math.max(sides[1], sides[2]) - 3.5
			end
			if back then
				backZ = back - 3.5
				frontZ = back - 41
			end
		end
		local middle = (lowX + highX) / 2
		local SAFE, CLEAR = 8.5, 11
		local endPart = walls and walls:FindFirstChild("End")
		local endZ = endPart and endPart:IsA("BasePart") and endPart.Position.Z or (frontZ - 2)
		local turned = 0
		local lastVx, lastAt, bend = nil, os.clock(), 0
		local dodges, balls, closest, side = 0, 0, math.huge, nil
		local wasRolling, thisClosest = false, math.huge
		local holdUntilFar, loose, toldDeath, lastState = false, 0, false, "waiting"
		log(("Bowling Bustle: standing area x %.0f to %.0f, back at z %.0f; steering ends at z %.0f (%s)"):format(lowX, highX, backZ, endZ, endPart and "the End part" or "guessed"))
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if tostring(val("controller", "")) == localPlayer.Name then
				round.detail = "you are the bowler: left to you"
			elseif part and human and human.Health > 0 then
				local me = part.Position
				local ball = model:FindFirstChild("Ball")
				local goalX, state = middle, "waiting in the middle at the back"
				local rolling = false
				if ball and ball:IsA("BasePart") then
					local at, velocity = ball.Position, ball.AssemblyLinearVelocity
					-- (Towards the back wall is +Z here; worked out from where the lane is.)
					local along = backZ > frontZ and 1 or -1
					local speed = velocity.Z * along
					local gap = (me.Z - at.Z) * along
					rolling = speed > 15 and gap > -6 and math.abs(at.Y - me.Y) < 12
					if rolling then
						if lastVx and now - lastAt > 0.04 then
							local measured = (velocity.X - lastVx) / (now - lastAt)
							bend = bend * 0.6 + math.clamp(measured, -90, 90) * 0.4
						end
						if not lastVx or now - lastAt > 0.04 then
							lastVx, lastAt = velocity.X, now
						end
						-- Where it crosses my depth: bending until the end of the lane, straight after.
						local toEnd = math.max((endZ - at.Z) * along, 0) / speed
						local total = math.max(gap, 0) / speed
						toEnd = math.min(toEnd, total)
						local crossing = at.X + velocity.X * toEnd + 0.5 * bend * toEnd * toEnd + (velocity.X + bend * toEnd) * (total - toEnd)
						local off = me.X - crossing
						thisClosest = math.min(thisClosest, (flat(at) - flat(me)).Magnitude)
						-- em-147. USER: "just died in bowling again". The last two deaths read the
						-- same in the log: "ball crossing 1-2 studs from me in 0.1s: stepping".
						-- The game's own bowler script (em-src/rec_BowlingBustle_controls.lua) shows
						-- why: the bowler pushes the ball sideways on EVERY frame until it passes
						-- PlayerWalls.End, and only after that does it run straight. The old way
						-- stepped aside as soon as the ball was aimed at you, picked a side once and
						-- kept to it: the bowler simply steered after you, and the ball carried that
						-- sideways speed on, faster than you walk. Now:
						--  * while the bowler can still steer (more than a quarter second from the
						--    End part) you hold the middle of the back, with room on both sides;
						--  * from then on the ball's line is fixed, and you walk to whichever side
						--    gets you 7.5 studs off that line soonest with the wall not in the way,
						--    worked out afresh on every look, so it can turn back if the line moved.
						-- From the End part the ball takes about 0.75 s to reach the back, which is
						-- 12 studs of walking; the furthest ever needed is 7.5.
						if toEnd > 0.25 then
							side = nil
							goalX = middle
							state = ("ball on the lane, aimed %.0f studs from me, %.1fs from where it can no longer be steered: holding the middle"):format(math.abs(off), toEnd - 0.25)
						elseif math.abs(off) < SAFE then
							local function need(way)
								local target = math.clamp(crossing + way * CLEAR, lowX, highX)
								if math.abs(target - crossing) < 7.5 then
									return nil
								end
								return math.max(0, 7.5 - way * off)
							end
							local plus, minus = need(1), need(-1)
							local pick = (plus and minus) and (plus <= minus and 1 or -1) or plus and 1 or minus and -1 or (off >= 0 and 1 or -1)
							if side and side ~= pick then
								local mine, other = side == 1 and plus or minus, pick == 1 and plus or minus
								if mine and other and mine - other < 2 then
									pick = side
								else
									turned += 1
								end
							end
							if not side then
								dodges += 1
							end
							side = pick
							goalX = math.clamp(crossing + side * CLEAR, lowX, highX)
							state = ("ball crossing %.1f studs from me in %.2fs (%.2fs of steering left, sideways %.0f studs/s): walking %s, %.1f studs to be clear"):format(math.abs(off), total, toEnd, velocity.X, side > 0 and "+x" or "-x", (side == 1 and plus or minus) or -1)
						else
							goalX = me.X
							state = ("ball will pass %.0f studs to the side"):format(math.abs(off))
						end
					else
						lastVx, bend = nil, 0
						-- em-119. USER: "just died in that last minigame. even though it has a
						-- handler". That round's log: 2 balls, 3 steps aside, nearest ball 10.3 studs
						-- - and out after 35 s. Everything above only watches a ball that is coming.
						-- You stand 3.5 studs from the back wall, so the ball always hits that wall
						-- beside you and comes back off it; the moment it stopped "coming" the
						-- handler walked you back to the middle, across the line the ball was
						-- rolling back along, and how near it got then was never even measured.
						-- Now a ball that is not coming is still a ball: while it is within 30
						-- studs you stay on the side you stepped to, and if it is within 13 studs
						-- or rolling at you, you move straight away from it.
						local flatGap = (flat(at) - flat(me)).Magnitude
						thisClosest = math.min(thisClosest, flatGap)
						local toMe = flat(me) - flat(at)
						local closing = flatGap > 0.1 and Vector3.new(velocity.X, 0, velocity.Z):Dot(toMe.Unit) or 0
						-- where it will be in the next second, against where I am
						local soon = math.huge
						for step = 1, 5 do
							local ahead = flat(at) + Vector3.new(velocity.X, 0, velocity.Z) * (step * 0.2)
							soon = math.min(soon, (ahead - flat(me)).Magnitude)
						end
						if math.abs(at.Y - me.Y) < 14 and (flatGap < 13 or (soon < 10 and closing > 4)) then
							local away = me.X >= at.X and 1 or -1
							-- (into the wall is no way out: the other side, round the ball's far side)
							if (away > 0 and me.X > highX - 1.5) or (away < 0 and me.X < lowX + 1.5) then
								away = -away
							end
							goalX = math.clamp(me.X + away * 9, lowX, highX)
							loose += 1
							state = ("loose ball %.0f studs away: keeping clear of it"):format(flatGap)
							holdUntilFar = true
						elseif holdUntilFar and flatGap < 30 and math.abs(at.Y - me.Y) < 14 then
							goalX = me.X
							state = ("staying put until the ball has gone (%.0f studs away)"):format(flatGap)
						else
							holdUntilFar = false
						end
					end
				end
				lastState = state
				if wasRolling and not rolling then
					holdUntilFar = true
					balls += 1
					closest = math.min(closest, thisClosest)
					thisClosest, side = math.huge, nil
				end
				wasRolling = rolling
				local goal = Vector3.new(goalX, me.Y, backZ)
				if flat(goal - me).Magnitude > 1.2 then
					Move.to(goal)
				else
					Move.stop()
				end
				round.detail = ("%s; %d balls so far, %d steps aside"):format(state, balls, dodges)
			elseif part and human and human.Health <= 0 and not toldDeath then
				-- Gone down: what the ball was doing, for the log.
				toldDeath = true
				local last = model:FindFirstChild("Ball")
				if last and last:IsA("BasePart") then
					log(("Bowling Bustle: down. Ball %.1f studs from me (flat), moving at %.0f studs/s (%.0f of it along the lane); just before, I was: %s"):format((flat(last.Position) - flat(part.Position)).Magnitude, last.AssemblyLinearVelocity.Magnitude, last.AssemblyLinearVelocity.Z, lastState))
				else
					log("Bowling Bustle: down with no ball in the map; just before, I was: " .. lastState)
				end
			end
			task.wait(0.03)
		end
		Move.stop()
		log(("Bowling Bustle: %d balls bowled, stepped aside %d times; the nearest the ball's middle came was %.1f studs, coming or loose (it reaches about 5.5); kept clear of a loose ball %d times"):format(balls, dodges, math.min(closest, thisClosest) == math.huge and -1 or math.min(closest, thisClosest), loose))
	end

	-- Lane Jumping (racing). USER: "make a handler for this. get to the other end of the map
	-- and avoid getting hit by the cars". A road-crossing game: `carspawns` holds a
	-- `carspawn` part at the side of every lane (where that lane's cars come from) and the
	-- cars themselves (`car1`..`car6`, 10 x 6 x 14, moved by their own script, deadly to
	-- touch); `Goal` is the far end. From those: the way to go (start to goal), each lane's
	-- place and width, the kerbs between lanes where it is safe to stand, and for every car
	-- its speed (measured as it moves). You wait on a kerb and cross the next lane (or run
	-- of lanes with no kerb between) only when, for the whole time you would be in each lane,
	-- no car in it will be within reach of where you are crossing - and a car that could
	-- appear at the spawn this instant could not get to you either. While waiting it walks
	-- along the kerb to the end furthest from where the cars come from, which gives the
	-- longest warning. Written from the recorder's notes of two maps, not watched live.
	EM.handlers["Lane Jumping"] = function(round)
		local model = round.model
		local spawns = model:WaitForChild("carspawns", 8)
		local goalModel = model:WaitForChild("Goal", 5)
		local goal = goalModel and (goalModel:IsA("BasePart") and goalModel or goalModel:FindFirstChildWhichIsA("BasePart", true))
		local part0 = root()
		if not (spawns and goal and part0) then
			round.detail = "could not find the road"
			log("Lane Jumping: carspawns " .. tostring(spawns ~= nil) .. ", goal " .. tostring(goal ~= nil))
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		local origin = flat(part0.Position)
		local forward = flat(goal.Position) - origin
		-- (The road runs square to the world: straighten the way to go onto X or Z.)
		forward = math.abs(forward.X) > math.abs(forward.Z) and Vector3.new(forward.X > 0 and 1 or -1, 0, 0) or Vector3.new(0, 0, forward.Z > 0 and 1 or -1)
		local side = Vector3.new(-forward.Z, 0, forward.X)
		local function spread(item, axis)
			local frame, size = item.CFrame, item.Size
			return math.abs(frame.RightVector:Dot(axis)) * size.X + math.abs(frame.UpVector:Dot(axis)) * size.Y + math.abs(frame.LookVector:Dot(axis)) * size.Z
		end
		local function alongOf(position)
			return (flat(position) - origin):Dot(forward)
		end
		local function acrossOf(position)
			return (flat(position) - origin):Dot(side)
		end
		local goalAlong = alongOf(goal.Position) - spread(goal, forward) / 2 + 3
		local lowSide = acrossOf(goal.Position) - spread(goal, side) / 2 + 4
		local highSide = acrossOf(goal.Position) + spread(goal, side) / 2 - 4
		-- The lanes: one for every spawn point.
		local lanes = {}
		for _, item in ipairs(spawns:GetChildren()) do
			if item:IsA("BasePart") and item.Name == "carspawn" then
				local along = alongOf(item.Position)
				local found
				for _, lane in ipairs(lanes) do
					if math.abs(lane.along - along) < 4 then
						found = lane
					end
				end
				if not found then
					table.insert(lanes, { along = along, half = spread(item, forward) / 2, spawn = acrossOf(item.Position), cars = {}, speed = nil })
				end
			end
		end
		table.sort(lanes, function(a, b)
			return a.along < b.along
		end)
		local BODY = 2.2
		-- Runs of lanes with no kerb to stand on between them are crossed in one go.
		local runs = {}
		for _, lane in ipairs(lanes) do
			local last = runs[#runs]
			local from, to = lane.along - lane.half - BODY, lane.along + lane.half + BODY
			lane.from, lane.to = from, to
			if last and from - last.to < 3.5 then
				last.to = to
				table.insert(last.lanes, lane)
			else
				table.insert(runs, { from = from, to = to, lanes = { lane } })
			end
		end
		log(("Lane Jumping: %d lanes in %d runs between me and the goal, %.0f studs away; crossing room %.0f studs wide"):format(#lanes, #runs, goalAlong, highSide - lowSide))
		local tracks = {}
		local anySpeed = 60
		local committed, crossed, waits, closest, topPace = nil, 0, 0, math.huge, 0
		local lastSpot, lastSpotAt = nil, os.clock()
		local function walk(point, from, human)
			if human.WalkSpeed >= 1 then
				Move.to(point)
			else
				local offset = flat(point - from)
				Move.steer(offset.Magnitude > 0.5 and offset.Unit or nil)
			end
		end
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				local me = part.Position
				local mineAlong, mineAcross = alongOf(me), acrossOf(me)
				if lastSpot and now - lastSpotAt > 0.2 then
					local pace = flat(me - lastSpot).Magnitude / (now - lastSpotAt)
					if pace > topPace and pace < 60 then
						topPace = pace
					end
				end
				if not lastSpot or now - lastSpotAt > 0.2 then
					lastSpot, lastSpotAt = me, now
				end
				local pace = (topPace > 6 and topPace or math.max(human.WalkSpeed, 14)) * 0.9
				-- The cars: which lane, where across, how fast.
				for _, lane in ipairs(lanes) do
					table.clear(lane.cars)
				end
				local alive = {}
				for _, item in ipairs(spawns:GetChildren()) do
					if item:IsA("BasePart") and item.Name:match("^car%d") then
						alive[item] = true
						local track = tracks[item]
						local across = acrossOf(item.Position)
						if not track then
							track = { across = across, t = now, speed = nil }
							tracks[item] = track
						elseif now - track.t > 0.08 then
							local speed = (across - track.across) / (now - track.t)
							if math.abs(speed) < 400 then
								track.speed = track.speed and (track.speed * 0.5 + speed * 0.5) or speed
							end
							track.across, track.t = across, now
						end
						local along = alongOf(item.Position)
						for _, lane in ipairs(lanes) do
							if math.abs(lane.along - along) < lane.half + 2 then
								local speed = track.speed
								if speed and math.abs(speed) > 2 then
									lane.speed = math.max(lane.speed or 0, math.abs(speed))
									lane.way = speed > 0 and 1 or -1
									anySpeed = math.max(anySpeed * 0.999, math.abs(speed))
								end
								-- (A car just seen has no measured speed yet: take the lane's.)
								table.insert(lane.cars, { across = across, speed = speed or ((lane.speed or anySpeed) * (lane.way or 1)), half = spread(item, side) / 2 })
								if math.abs(along - mineAlong) < lane.half + BODY then
									closest = math.min(closest, math.abs(across - mineAcross))
								end
								break
							end
						end
					end
				end
				for item in pairs(tracks) do
					if not alive[item] then
						tracks[item] = nil
					end
				end
				-- em-182. USER 18 Dec 08:05 "fix the handler for this minigame": on Metropolis it
				-- stood at the end of the first kerb for the whole round ("waiting for a gap, 0 of
				-- 7 crossed"). The first road there is two lanes with no kerb between and the
				-- cars in them go OPPOSITE ways, so the end of the kerb furthest from one lane's
				-- cars is right beside where the other lane's cars come out, and the rule about
				-- a car appearing this instant could never be met at either end. Now the room
				-- from every lane's spawn is worked out for each place along the kerb, the
				-- waiting place is the one with the most room for all of them at once, and if
				-- even that place has less than the rule wants, that much is accepted.
				---How much room a place on the kerb leaves, in studs, for a car that comes out of
				---any of this run's spawns right now (0 or more: none could reach me in time).
				local function room(run, at, startAlong)
					local least = math.huge
					for _, lane in ipairs(run.lanes) do
						local leave = math.max(lane.to - startAlong, 0) / pace + 0.2
						local speed = lane.speed or anySpeed
						local way = lane.way or (lane.spawn < (lowSide + highSide) / 2 and 1 or -1)
						least = math.min(least, (at - lane.spawn) * way - (speed * leave + 10))
					end
					return least
				end
				local function bestPlace(run, startAlong)
					local best, most
					for at = lowSide, highSide, 2 do
						local found = room(run, at, startAlong)
						if not most or found > most then
							best, most = at, found
						end
					end
					run.bestAt, run.bestRoom = best or (lowSide + highSide) / 2, most or 0
				end
				---Could I start across this run now, at this place across, and not meet a car?
				local function clear(run, at, startAlong)
					for _, lane in ipairs(run.lanes) do
						local enter = math.max(lane.from - startAlong, 0) / pace - 0.15
						local leave = math.max(lane.to - startAlong, 0) / pace + 0.2
						for _, car in ipairs(lane.cars) do
							local reach = car.half + BODY + 1.5
							for _, share in ipairs({ 0, 0.25, 0.5, 0.75, 1 }) do
								local when = math.max(enter + (leave - enter) * share, 0)
								if math.abs(at - (car.across + car.speed * when)) < reach then
									return false
								end
							end
							-- (Passing over my line between two of those moments.)
							local first, last = car.across + car.speed * math.max(enter, 0), car.across + car.speed * leave
							if (first - at) * (last - at) < 0 then
								return false
							end
						end
					end
					-- A car that comes out of a spawn this very moment must not reach me either
					-- (as far as the best place on the kerb allows: see `room` below).
					if room(run, at, startAlong) < math.min(0, run.bestRoom or 0) - 0.5 then
						return false
					end
					return true
				end
				-- Where am I: on a kerb before a run, or in the middle of one?
				local nextRun, inside
				for _, run in ipairs(runs) do
					if mineAlong < run.from - 0.3 then
						nextRun = nextRun or run
					elseif mineAlong <= run.to then
						inside = run
					end
				end
				local goalPoint
				if inside or committed then
					local run = inside or committed
					if not inside and mineAlong > run.to then
						committed = nil
						crossed += 1
					else
						-- In the road: straight on to the far kerb, no stopping.
						goalPoint = origin + forward * (run.to + 2.5) + side * mineAcross
						round.detail = ("crossing (%d runs done of %d)"):format(crossed, #runs)
					end
				end
				if not goalPoint then
					if nextRun then
						local kerb = nextRun.from - 1.6
						if mineAlong < kerb - 1.5 then
							-- Up to the kerb first.
							goalPoint = origin + forward * kerb + side * math.clamp(mineAcross, lowSide, highSide)
							round.detail = ("walking up to the next road (%d of %d crossed)"):format(crossed, #runs)
						elseif (function()
							bestPlace(nextRun, mineAlong)
							return clear(nextRun, mineAcross, mineAlong)
						end)() then
							committed = nextRun
							goalPoint = origin + forward * (nextRun.to + 2.5) + side * mineAcross
							round.detail = "clear: crossing now"
						else
							waits += 1
							-- Along the kerb to the place with the most warning from every lane.
							goalPoint = origin + forward * kerb + side * (nextRun.bestAt or mineAcross)
							round.detail = ("waiting for a gap (%d of %d crossed)"):format(crossed, #runs)
						end
					else
						goalPoint = origin + forward * (goalAlong + 4) + side * math.clamp(mineAcross, lowSide, highSide)
						round.detail = "past the last road: to the goal"
					end
				end
				if flat(goalPoint - me).Magnitude > 1 then
					walk(Vector3.new(goalPoint.X, me.Y, goalPoint.Z), me, human)
				else
					Move.steer(nil)
					Move.stop()
				end
			end
			task.wait(0.03)
		end
		Move.steer(nil)
		Move.stop()
		log(("Lane Jumping: crossed %d of %d runs of lanes; waited %.0f s for gaps; the nearest a car's middle came while I was in its lane was %.1f studs (it reaches about 9); my pace %.0f, fastest car %.0f studs/s"):format(crossed, #runs, waits * 0.03, closest == math.huge and -1 or closest, topPace, anySpeed))
	end

	-- Expedition Sprint (racing). USER: "in that last minigame esp the speed up pads". On the
	-- maps recorded (Canyon, Springtime Valley) a pad is a flat touch part named `SpeedBoost`
	-- (4 x 8, itself invisible) sitting in a small model that is the pad you see; other maps
	-- may word it differently, so anything that can be touched and has "boost" or "speed" in
	-- its own or its holder's name is taken. Each one gets a bright box that shows through
	-- everything and its distance. You run it yourself.
	EM.handlers["Expedition Sprint"] = function(round)
		local model = round.model
		local holder = Instance.new("Folder")
		holder.Name = "EpicMinigamesBoosts"
		holder.Parent = EM.gui
		local YELLOW = Color3.fromRGB(255, 230, 40)
		local marks, pads, lookedAt = {}, {}, 0
		local used, lastSpeed = 0, nil
		local function isPad(item)
			if not (item:IsA("BasePart") and item:FindFirstChildOfClass("TouchTransmitter")) then
				return false
			end
			local name = item.Name:lower()
			local parent = item.Parent and item.Parent.Name:lower() or ""
			return name:find("boost") ~= nil or name:find("speed") ~= nil or parent:find("boost") ~= nil
		end
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			-- (Maps load in pieces: look again every couple of seconds.)
			if now - lookedAt > 2 then
				lookedAt = now
				for _, item in ipairs(model:GetDescendants()) do
					if not marks[item] and isPad(item) then
						local size = Vector3.new(math.max(item.Size.X, 4), math.max(item.Size.Y, 1.5), math.max(item.Size.Z, 4))
						local box = Instance.new("BoxHandleAdornment")
						box.Adornee = item
						box.Size = size + Vector3.new(0.6, 0.6, 0.6)
						box.Color3 = YELLOW
						box.Transparency = 0.25
						box.AlwaysOnTop = true
						box.ZIndex = 6
						box.Parent = holder
						local board = Instance.new("BillboardGui")
						board.Adornee = item
						board.AlwaysOnTop = true
						board.Size = UDim2.fromOffset(120, 22)
						board.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
						board.Parent = holder
						local text = Instance.new("TextLabel")
						text.BackgroundTransparency = 1
						text.Size = UDim2.fromScale(1, 1)
						text.Font = Enum.Font.GothamBold
						text.TextSize = 15
						text.TextColor3 = YELLOW
						text.TextStrokeTransparency = 0.2
						text.Parent = board
						marks[item] = { box = box, board = board, text = text }
						table.insert(pads, item)
					end
				end
			end
			local nearest = math.huge
			for index = #pads, 1, -1 do
				local item = pads[index]
				local mark = marks[item]
				if not item.Parent then
					mark.box:Destroy()
					mark.board:Destroy()
					marks[item] = nil
					table.remove(pads, index)
				elseif part then
					local away = (item.Position - part.Position).Magnitude
					mark.text.Text = ("SPEED  %d"):format(away)
					nearest = math.min(nearest, away)
				end
			end
			if human then
				if lastSpeed and human.WalkSpeed > lastSpeed + 2 then
					used += 1
				end
				lastSpeed = human.WalkSpeed
			end
			round.detail = #pads > 0 and ("%d speed pads marked%s"):format(#pads, nearest < math.huge and (", nearest %d studs"):format(nearest) or "") or "no speed pad found on this map yet"
			task.wait(0.15)
		end
		holder:Destroy()
		local map = tostring(val("mapname", ""))
		log(("Expedition Sprint (%s): %d speed pads marked; your walk speed went up %d times"):format(map ~= "" and map or "map not named", #pads, used))
	end

	---One hook for every aimer that tells the game where "the mouse points" (`Mouse.Hit`):
	---the gun aim, Battleship Skirmish and Fishing Frenzy. Answers only the game's own scripts.
	function EM.hookMouseHit()
		if getgenv().EmMouseHitHook2 or not (hookmetamethod and newcclosure and checkcaller) then
			return getgenv().EmMouseHitHook2 == true
		end
		getgenv().EmMouseHitHook2 = true
		local old
		old = hookmetamethod(game, "__index", newcclosure(function(self, key)
			if key == "Hit" and not checkcaller() then
				local hub = shared.EpicMinigames
				local aim = hub and (hub.gunAim or hub.shipAim)
				if aim and typeof(self) == "Instance" and self.ClassName == "PlayerMouse" then
					return CFrame.new(aim)
				end
			end
			return old(self, key)
		end))
		return true
	end

	-- Juggernaut. USER: "esp and aimbot the juggernaut in that gamemode. if i'm the jugg esp
	-- the players. make the aimbot hit every bodypart at random. with smooth aiming so it's
	-- not clipping shots from the head to the leg instantly. i should just have to hold down
	-- the fire (hold/click m1) and it should fire the shot the right spot on its own".
	-- One player (WorkspaceVals.controller) is the juggernaut; the rest shoot it. From the
	-- blaster's own script: while the left button is held it fires at where the mouse points
	-- (Mouse.Hit) every cooldown, and the shot is a bolt flying at 305 studs a second that
	-- has to touch the juggernaut. So:
	--  * ESP: the juggernaut glows red through everything with its distance and health; if
	--    you are the juggernaut, every player still in the round glows orange instead.
	--  * Aim: only while YOU hold the left button, the real pointer is carried onto the
	--    juggernaut (a little ahead of it, for the bolt's flight time). The spot wanders over
	--    its body: a new body part is picked at random every second or so and the aim slides
	--    there over about a third of a second, never jumping. Let go and the mouse is yours.
	--    Nothing is sent to the game; the gun fires itself from your held button.
	EM.handlers["Juggernaut"] = function(round)
		local model = round.model
		local holder = Instance.new("Folder")
		holder.Name = "EpicMinigamesJuggernaut"
		holder.Parent = EM.gui
		local marks = {}
		local RED, ORANGE = Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 170, 40)
		local function mark(target, anchor, colour, lift)
			local entry = marks[target]
			if not entry then
				local glow = Instance.new("Highlight")
				glow.Adornee = target
				glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				glow.FillColor, glow.OutlineColor = colour, Color3.fromRGB(255, 255, 255)
				glow.FillTransparency = 0.5
				glow.Parent = holder
				local board = Instance.new("BillboardGui")
				board.Adornee = anchor
				board.AlwaysOnTop = true
				board.Size = UDim2.fromOffset(220, 26)
				board.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
				board.Parent = holder
				local text = Instance.new("TextLabel")
				text.BackgroundTransparency = 1
				text.Size = UDim2.fromScale(1, 1)
				text.Font = Enum.Font.GothamBold
				text.TextSize = 16
				text.TextColor3 = colour
				text.TextStrokeTransparency = 0.2
				text.Parent = board
				entry = { glow = glow, board = board, text = text }
				marks[target] = entry
			end
			return entry
		end
		local lastFrame = os.clock()
		local wasJugg
		while round.live() do
			local now = os.clock()
			local dt = math.min(now - lastFrame, 0.1)
			lastFrame = now
			local part = root()
			local name = tostring(val("controller", ""))
			local iAmJugg = name == localPlayer.Name
			if iAmJugg ~= wasJugg then
				wasJugg = iAmJugg
				log("Juggernaut: " .. (iAmJugg and "I am the juggernaut; marking the players" or ("the juggernaut is " .. (name ~= "" and name or "?") .. "; marking it")))
			end
			local wanted = {}
			local jugg = not iAmJugg and name ~= "" and playersService:FindFirstChild(name) or nil
			local body = jugg and jugg.Character
			local torso = body and body:FindFirstChild("HumanoidRootPart")
			local life = body and body:FindFirstChildOfClass("Humanoid")
			if iAmJugg then
				local count = 0
				for _, player in ipairs(playersService:GetPlayers()) do
					local theirs = player ~= localPlayer and player.Character
					local their = theirs and theirs:FindFirstChild("HumanoidRootPart")
					local human = theirs and theirs:FindFirstChildOfClass("Humanoid")
					local inround = player:FindFirstChild("inround")
					if their and human and human.Health > 0 and inround and inround.Value and count < 30 then
						count += 1
						wanted[theirs] = true
						mark(theirs, their, ORANGE, 5).text.Text = ("%s  %d"):format(player.DisplayName, part and (their.Position - part.Position).Magnitude or 0)
					end
				end
				round.detail = ("I am the juggernaut: %d players marked"):format(count)
			elseif torso and life and life.Health > 0 then
				wanted[body] = true
				local away = part and (torso.Position - part.Position).Magnitude or 0
				mark(body, torso, RED, 9).text.Text = ("JUGGERNAUT  %d studs  hp %d"):format(away, life.Health)
				-- em-129. USER: "make it so that it's like standard aimbots. if i'm holding
				-- rightclick it aimbots and if not it doesn't make the aimbot for the juggernaut
				-- minigame better as well." The aiming here (hold LEFT, pointer dragged along)
				-- is gone: the gun aim below does this round too now, on the right button,
				-- with the bolt's speed led for and the shot itself put on the juggernaut.
				round.detail = round.aim or ("juggernaut %d studs away, hp %d; hold the right button to aim"):format(away, life.Health)
			else
				round.detail = "no juggernaut to be seen yet"
			end
			for target, entry in pairs(marks) do
				if not wanted[target] or not target.Parent then
					entry.glow:Destroy()
					entry.board:Destroy()
					marks[target] = nil
				end
			end
			task.wait()
		end
		holder:Destroy()
	end

	-- Fishing Frenzy. USER: "fishing frenzy follows mouse". Your spot (`Spots.Spot<n>`) has a
	-- `Hook` that follows the mouse up and down, and fish swim past it in `LiveFish`: Fish,
	-- FishGold (worth more) and Shark (to be avoided). The code that moves the hook could not
	-- be found, so the real mouse pointer is moved instead: onto the point on screen where the
	-- next fish will cross the line. Only while the Roblox window is the one in front.
	EM.handlers["Fishing Frenzy"] = function(round)
		local spots = round.model:WaitForChild("Spots", 8)
		local seen = {}
		local catches, wasHooked = 0, false
		local offset = Vector2.zero
		-- em-69. USER: "handler for this isn't working right" (2 hooked in a round). It put the
		-- pointer on the screen spot of the fish's height and trusted the hook to follow there,
		-- with no check that it had: however the game maps the pointer to the hook, any offset
		-- left the hook beside the fish every time. Now the hook's own height is read back and
		-- the pointer is nudged until the hook really is at the wanted height (`lift`, in
		-- pixels), the height aimed for is where the fish's hook point will be when it crosses
		-- (it used the fish's middle, now), and how far off the hook was at each crossing is
		-- logged.
		local lift = 0
		local crossings, offSum, lastTarget, lastEta = 0, 0, nil, nil
		-- em-83. USER: "fishing frenzy still isn't right. when the fish is on the hook it needs
		-- to pull it all the way up (move mouse to the top) then go back down (move mouse down
		-- to another fish) for another (prioritize golden fish). avoid sharks. the hook only
		-- goes down the center of the screen. so go for fish in the middle/where the hook is
		-- closest." It did nothing at all once a fish was on (the log: 2 hooked in 74 s): the
		-- fish hung there for the rest of the round. Now the pointer goes to the top of the
		-- screen until the fish is landed, and the next fish is one the hook can get down to
		-- before it crosses (the hook's own speed is measured), gold before plain.
		local landed, hookedSince, reelMiss = 0, nil, 0
		local ticks, idle, idleWhy = 0, 0, nil
		local hookSpeed, hookLast, hookLastAt = 12, nil, 0
		-- em-110. USER: "it's got positionings wrong for fishing frenzy and still goes for
		-- sharks?" The round's log: 14 landed, but the hook was 1.5 studs off the fish on
		-- average and the pointer correction sat pinned at its limit (400 px). Two causes:
		--  * The correction added to itself thirty times a second while the hook was still on
		--    its way, so it always wound up to the limit and threw the next aim off. Replaced:
		--    whenever the hook has come to rest, where it rests on screen is compared with
		--    where the pointer is, and that (how the game really places the hook for a pointer
		--    position: a straight-line fit once there are enough looks, a plain offset before)
		--    is used to say where the pointer must go. Nothing accumulates.
		--  * Sharks were only checked at the fish's own moment of crossing. The hook sat
		--    waiting at the fish's height while a shark came through first, or went up or down
		--    through a shark's path. Now any shark about to pass at the hook's height, or
		--    between the hook and where it is going, makes the hook wait 3.8 studs to its own
		--    side of that shark until it has gone - reeling a caught fish up included.
		local settle = {}
		local fitA, fitB, bias = 1, 0, 0
		local stillSince, lastMouseY = nil, nil
		local sharkWaits = 0
		-- em-126. USER: "make this handler better" (the round's log: "did nothing for 70%",
		-- Roblox window not in front). The game's own fishing code was found at last
		-- (`Fishing Frenzy` LocalScript): every frame it sets the hook's target height to
		-- `Mouse.Hit.Y`, capped at the top of the line. So the pointer need not be moved at
		-- all: the game is simply told that the mouse is at the wanted height (the same
		-- answer-`Mouse.Hit` hook Battleship Skirmish uses). Exact, no pointer-to-hook
		-- guesswork, the real pointer stays free, and it works with the window in the
		-- background. Moving the real pointer remains the fallback.
		local direct = hookmetamethod ~= nil and newcclosure ~= nil and checkcaller ~= nil
		if direct then
			direct = EM.hookMouseHit()
		end
		local directTicks = 0
		local sharkReach, sharkSpan = 0, 0
		local function refit()
			local count = #settle
			if count == 0 then
				return
			end
			local offsets = {}
			for _, look in ipairs(settle) do
				table.insert(offsets, look.h - look.m)
			end
			table.sort(offsets)
			bias = offsets[math.ceil(count / 2)]
			fitA, fitB = 1, bias
			if count >= 8 then
				local sumM, sumH = 0, 0
				for _, look in ipairs(settle) do
					sumM += look.m
					sumH += look.h
				end
				local meanM, meanH = sumM / count, sumH / count
				local top, bottom = 0, 0
				for _, look in ipairs(settle) do
					top += (look.m - meanM) * (look.h - meanH)
					bottom += (look.m - meanM) ^ 2
				end
				-- (Only with looks spread over the screen, and only if it comes out sane.)
				if bottom / count > 50 * 50 then
					local slope = top / bottom
					if slope > 0.4 and slope < 2.5 then
						fitA, fitB = slope, meanH - slope * meanM
					end
				end
			end
		end
		while round.live() do
			local spot = spots and spots:FindFirstChild("Spot" .. tostring(mine("playernum", 0)))
			local hook = spot and spot:FindFirstChild("Hook")
			local fishes = spot and spot:FindFirstChild("LiveFish")
			local camera = workspace.CurrentCamera
			if hook and fishes and camera and (direct or (mousemoveabs and (not isrbxactive or isrbxactive()))) then
				local hooked = hook:FindFirstChild("Hooked")
				if hooked and hooked.Value and not wasHooked then
					catches += 1
				end
				local now = os.clock()
				if wasHooked and not (hooked and hooked.Value) then
					landed += 1
				end
				wasHooked = hooked and hooked.Value or false
				hookedSince = wasHooked and (hookedSince or now) or nil
				if hookLast and now - hookLastAt > 0.05 then
					local speed = math.abs(hook.Position.Y - hookLast) / (now - hookLastAt)
					if speed > hookSpeed and speed < 200 then
						hookSpeed = speed
					end
				end
				-- The hook at rest with the pointer at rest: one more look at how they line up.
				do
					local mouseNow = userInputService:GetMouseLocation()
					local rate = hookLast and now > hookLastAt and math.abs(hook.Position.Y - hookLast) / math.max(now - hookLastAt, 0.01) or 99
					local stillMouse = lastMouseY and math.abs(mouseNow.Y - lastMouseY) < 2
					lastMouseY = mouseNow.Y
					if not wasHooked and rate < 1.5 and stillMouse then
						stillSince = stillSince or now
						if now - stillSince > 0.15 then
							local where = camera:WorldToViewportPoint(hook.Position)
							if where.Z > 0 and math.abs(where.Y - mouseNow.Y) < 220 then
								table.insert(settle, { m = mouseNow.Y, h = where.Y })
								if #settle > 40 then
									table.remove(settle, 1)
								end
								refit()
							end
							stillSince = now
						end
					else
						stillSince = nil
					end
				end
				if not hookLast or now - hookLastAt > 0.05 then
					hookLast, hookLastAt = hook.Position.Y, now
				end
				-- USER: "avoid the sharks, priority aim gold fishes, otherwise regular fishes".
				-- Every fish on its way is listed with when it crosses the hook's line and at
				-- what height; sharks likewise. The pick is the soonest gold fish that no shark
				-- crosses beside, else the soonest plain fish that no shark crosses beside. With
				-- nothing safe to go for, the hook is simply kept away from the sharks.
				local best, bestEta
				local sharks, fishList = {}, {}
				---Half the length of a part along a direction, however it is turned.
				local function extent(part, axis)
					local frame, size = part.CFrame, part.Size
					return (math.abs(frame.RightVector:Dot(axis)) * size.X + math.abs(frame.UpVector:Dot(axis)) * size.Y + math.abs(frame.LookVector:Dot(axis)) * size.Z) / 2
				end
				for _, fish in ipairs(fishes:GetChildren()) do
					if fish:IsA("BasePart") then
						local record = seen[fish]
						if not record then
							record = { pos = fish.Position, t = now, vel = Vector3.zero }
							seen[fish] = record
						elseif now - record.t > 0.08 then
							record.vel = (fish.Position - record.pos) / (now - record.t)
							record.pos, record.t = fish.Position, now
						end
						local run = flat(record.vel)
						if run.Magnitude > 0.5 then
							-- Seconds until this one crosses the hook's line, and its height then.
							-- (Measured to the fish's `HookPart`: that, not its middle, is what the hook must touch.)
							local point = fish:FindFirstChild("HookPart")
							local from = point and point:IsA("BasePart") and point.Position or fish.Position
							local eta = flat(hook.Position - from):Dot(run.Unit) / run.Magnitude
							local height = (point and point:IsA("BasePart") and point.Position.Y or fish.Position.Y) + record.vel.Y * math.clamp(eta, 0, 1.5)
							if fish.Name:find("^Shark") then
								-- em-128. USER: "see the exact distance the hook has to be for a shark
								-- to get it. there's fish close to the shark that you can still get."
								-- The game's code: a shark takes the hook only when the Hook part
								-- touches the shark's own `HookPart` (a small unseen box at its
								-- mouth), not its body. So the danger is measured from those two
								-- parts' real sizes: how far apart in height they can touch, and for
								-- how long that box is on the hook's line. (It was a flat 3.2 studs
								-- and the whole 6-stud body's passing time.)
								if eta > -1.5 and eta < 4 then
									local box = point and point:IsA("BasePart") and point or fish
									local reach = extent(box, Vector3.yAxis) + extent(hook, Vector3.yAxis) + 0.35
									local along = extent(box, run.Unit) + extent(hook, run.Unit)
									sharkReach, sharkSpan = reach, along / run.Magnitude + 0.06
									table.insert(sharks, { eta = eta, height = height, span = sharkSpan, reach = reach })
								end
							elseif eta > -0.35 and eta < 4 then
								table.insert(fishList, { fish = fish, eta = eta, height = height, gold = fish.Name:find("Gold") ~= nil })
							end
						end
					end
				end
				local function sharkBeside(height, eta)
					for _, shark in ipairs(sharks) do
						-- (USER: "if a fish is close to a shark it should avoid the fish" - a little
						-- extra time either side of the shark counts as close.)
						if math.abs(shark.height - height) < shark.reach and math.abs(shark.eta - eta) < shark.span + 0.05 then
							return shark
						end
					end
					return nil
				end
				---A shark passing the line now or within `soon` seconds, at this height.
				local function sharkAt(height, soon)
					for _, shark in ipairs(sharks) do
						if shark.eta - shark.span < soon and shark.eta + shark.span > 0 and math.abs(shark.height - height) < shark.reach then
							return shark
						end
					end
					return nil
				end
				---Where the hook should be heading right now on its way to `goalY`, sharks allowed for.
				local function safeHeight(goalY)
					local hookY = hook.Position.Y
					local blocker = sharkAt(goalY, 0.25)
					if not blocker then
						for _, shark in ipairs(sharks) do
							if shark.eta - shark.span < 0.25 and shark.eta + shark.span > 0 and (shark.height - hookY) * (shark.height - goalY) < 0 then
								blocker = shark
								break
							end
						end
					end
					if not blocker then
						return goalY, false
					end
					local mySide = hookY >= blocker.height and 1 or -1
					local wait = blocker.height + mySide * (blocker.reach + 0.4)
					if sharkAt(wait, 0.25) then
						wait = blocker.height - mySide * (blocker.reach + 0.4)
					end
					return wait, true
				end
				local function pointerFor(height)
					local point, onScreen = camera:WorldToViewportPoint(Vector3.new(hook.Position.X, height, hook.Position.Z))
					return Vector2.new(point.X, (point.Y - fitB) / fitA), onScreen
				end
				table.sort(fishList, function(one, two)
					if one.gold ~= two.gold then
						return one.gold
					end
					return one.eta < two.eta
				end)
				local wantY = hook.Position.Y
				-- em-127. USER: "it goes up too early. it's going to grab a fish and then goes up
				-- before it actually grabs it? also it'll be going for a normal fish and when a
				-- gold one spawn even if it's able to get both it goes for the gold only? get both
				-- if possible. it also went up too early twice when it was about to get a gold
				-- fish" (30 hooked, 29 landed that round). Two causes:
				--  * A fish stopped counting 0.12 s BEFORE it reached the line, so the hook (54
				--    studs/s) set off for the next one just as this one arrived. Now the fish
				--    being lined up is held until it is on the hook or a third of a second past.
				--  * Gold always came first. Now a plain fish that crosses sooner is taken first
				--    whenever there is time to land it (up to the top and back down, at the
				--    hook's measured speed) before the gold one crosses.
				local function reachable(entry)
					return math.abs(entry.height - hook.Position.Y) <= hookSpeed * 0.8 * entry.eta + 1
				end
				local held
				if lastTarget and lastTarget.Parent then
					for _, entry in ipairs(fishList) do
						if entry.fish == lastTarget then
							held = entry
							break
						end
					end
				end
				if held and held.eta < 0.6 and not sharkBeside(held.height, math.max(held.eta, 0)) then
					best, bestEta, wantY = held.fish, held.eta, held.height
				else
					local gold, plain
					for _, entry in ipairs(fishList) do
						if entry.eta > 0.12 and reachable(entry) and not sharkBeside(entry.height, entry.eta) then
							if entry.gold then
								gold = gold or entry
							elseif not plain or entry.eta < plain.eta then
								plain = entry
							end
						end
					end
					local pick = gold or plain
					if gold and plain and plain.eta < gold.eta then
						local base = spot:FindFirstChild("StringBase")
						local top = base and base.Position.Y - 1 or math.max(plain.height, gold.height) + 8
						local pace = math.max(hookSpeed * 0.6, 8)
						local cycle = (top - plain.height) / pace + (top - gold.height) / pace + 0.45
						if plain.eta + cycle < gold.eta then
							pick = plain
						end
					end
					if not pick then
						-- Nothing reachable in time: the old pick, gold first then soonest.
						for _, entry in ipairs(fishList) do
							if entry.eta > 0.12 and not sharkBeside(entry.height, entry.eta) then
								pick = entry
								break
							end
						end
					end
					if pick then
						best, bestEta, wantY = pick.fish, pick.eta, pick.height
					end
				end
				local dodging = false
				if not best then
					-- Nothing safe to catch: stay clear of any shark about to pass the hook.
					local near = sharkBeside(wantY, 0.2)
					if near then
						wantY = near.height + (wantY >= near.height and 1 or -1) * (near.reach + 0.4)
						dodging = true
					end
				end
				-- A fish that was being lined up has just gone by: how far off was the hook?
				if lastTarget and lastEta and lastEta < 0.3 and (best ~= lastTarget) then
					crossings += 1
					offSum += math.abs(hook.Position.Y - (lastTarget.Parent and lastTarget.Position.Y or hook.Position.Y))
				end
				lastTarget, lastEta = best, bestEta
				round.detail = (wasHooked and "reeling it in" or best and ("lining up on " .. (best.Name:find("Gold") and "a gold fish" or "a fish")) or (dodging and "keeping clear of a shark" or "waiting for a fish")) .. ", " .. catches .. " hooked, " .. landed .. " landed"
				if direct then
					directTicks += 1
					local goal
					if wasHooked then
						-- A fish is on: straight to the top (the game caps it there and lands
						-- the fish), waiting under any shark about to pass above.
						local base = spot:FindFirstChild("StringBase")
						goal = (base and base.Position.Y or hook.Position.Y + 30) + 5
						for _, shark in ipairs(sharks) do
							if shark.eta - shark.span < 0.25 and shark.eta + shark.span > 0 and shark.height > hook.Position.Y + shark.reach * 0.5 and shark.height - shark.reach - 0.4 < goal then
								goal = shark.height - shark.reach - 0.4
								sharkWaits += 1
							end
						end
						if hookedSince and now - hookedSince > 4 then
							reelMiss = math.max(reelMiss, now - hookedSince)
						end
					else
						local headed, waiting = safeHeight(wantY)
						if waiting then
							sharkWaits += 1
						end
						goal = headed
					end
					EM.shipAim = Vector3.new(hook.Position.X, goal, hook.Position.Z)
				elseif wasHooked then
					-- A fish is on: pointer to the top of the screen, on the hook's line, until
					-- the game takes the fish off.
					local point = camera:WorldToViewportPoint(hook.Position)
					local x = point.Z > 0 and point.X or camera.ViewportSize.X / 2
					-- (Lower after two seconds without landing it, in case the very top does not count.)
					local y = (hookedSince and now - hookedSince > 2) and camera.ViewportSize.Y * 0.12 or 12
					-- A shark about to pass above the hook: wait under it, then go on up.
					local above
					for _, shark in ipairs(sharks) do
						if shark.eta - shark.span < 0.4 and shark.eta + shark.span > 0 and shark.height > hook.Position.Y + 1.5 and (not above or shark.height < above.height) then
							above = shark
						end
					end
					if above then
						local hold = pointerFor(above.height - 3.8)
						y = math.max(y, hold.Y)
						sharkWaits += 1
					end
					mousemoveabs(x + offset.X, y + offset.Y)
					if hookedSince and now - hookedSince > 4 then
						reelMiss = math.max(reelMiss, now - hookedSince)
					end
				else
					local headed, waiting = safeHeight(wantY)
					if waiting then
						sharkWaits += 1
					end
					local want, onScreen = pointerFor(headed)
					if onScreen then
						mousemoveabs(want.X + offset.X, want.Y + offset.Y)
						task.wait()
						-- (Where the pointer really ended up tells how this executor counts the top bar.)
						local got = userInputService:GetMouseLocation()
						local miss = want - got
						if miss.Magnitude > 2 and miss.Magnitude < 120 then
							offset += miss
						end
					end
				end
			else
				idle += 1
				idleWhy = not hook and "no hook found" or not fishes and "no fish folder" or not mousemoveabs and "no mouse function" or "Roblox window not in front"
				round.detail = (hook and fishes) and "click the Roblox window: the mouse is only moved while it is in front" or "waiting for the fishing spot"
			end
			ticks += 1
			if direct then
				runService.Heartbeat:Wait()
			else
				task.wait(0.03)
			end
		end
		EM.shipAim = nil
		log(("Fishing Frenzy: a shark takes the hook within %.2f studs of its mouth's height, for %.2f s as it passes (measured from the parts)"):format(sharkReach, sharkSpan))
		if direct then
			log(("Fishing Frenzy: hook steered through the game's own mouse reading for %d of %d ticks (pointer not moved)"):format(directTicks, ticks))
		end
		if idle > 0 then
			log(("Fishing Frenzy: did nothing for %d%% of the round (%s)"):format(idle / math.max(ticks, 1) * 100, tostring(idleWhy)))
		end
		log(("Fishing Frenzy: %d hooked, %d landed (longest a fish hung on the hook %.1fs); at %d crossings the hook was on average %.1f studs from the fish; pointer nudged %d px; hook moves up to %.0f studs/s; hook rests at %.2f x pointer %+.0f px on screen (%d looks); held back for a shark for %.1f s"):format(catches, landed, reelMiss, crossings, crossings > 0 and offSum / crossings or 0, lift, hookSpeed, fitA, fitB, #settle, sharkWaits * 0.03))
	end

	-- The Sweeper. USER: "jump over sweeper", then (em-44, out after 24 s with 3 jumps): "make
	-- a handler for this to jump", "it should jump over the red sweeper thing". A bar
	-- (`sweeper.a`, 128 long, 2 thick, lying just above the floor) turns about the middle of
	-- the platform and both arms sweep; its long side is the part's RightVector. From the
	-- game's client module: it turns 0.5 rad/s at first, climbing to 1.2 rad/s over a minute
	-- (x1.4 on bonus rounds), and on the plain map it also creeps upward. WHY IT FAILED: near
	-- the middle the bar crawls past (at 5 studs out, 2.5 studs/s) and takes longer to clear
	-- you than a jump lasts (about 0.4 s above it), so no timing can work there. You must be
	-- far enough out that it passes within one jump: radius x turn rate of 14 studs/s or
	-- more. So this walks you out along your own bearing to where that holds (kept 7 studs in
	-- from the platform's edge), and times the jump so its top is when the bar is under you.
	EM.handlers["The Sweeper"] = function(round)
		local sweeper = round.model:WaitForChild("sweeper", 8)
		local bar = sweeper and sweeper:WaitForChild("a", 5)
		local lastAngle, lastTime, turn = nil, nil, 0
		local jumps, lastJump = 0, 0
		local edge, edgeAt = nil, 0
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { round.model }
		---How far out the floor goes from the bar's middle along `direction`.
		local function reach(centre, direction, footY)
			local far = 0
			for radius = 4, 64, 2 do
				local hit = workspace:Raycast(centre + direction * radius + Vector3.new(0, 10, 0), Vector3.new(0, -24, 0), params)
				if hit and hit.Instance.CanCollide and not hit.Instance:IsDescendantOf(sweeper) and math.abs(hit.Position.Y - footY) < 3 then
					far = radius
				elseif far > 0 then
					break
				end
			end
			return far
		end
		-- em-64. USER: "fix handler for that minigame" (the round before: 0 jumps, out in 13 s).
		-- The game's client module turns the sweeper differently on each map: about a different
		-- axis of `a`, and on one map `a` is only the hub and the arms are `b` and `c`. Reading
		-- `a.RightVector` alone is right for one of those. So every long, level part of the
		-- sweeper is now followed for itself: where each of its ends points from the middle,
		-- how fast that turns, and when it reaches you. A late jump is taken rather than none
		-- (the window used to shut 0.16 s after it opened), and every pass is written down with
		-- whether a jump met it, so a miss can be read from the log.
		local tracks = {}
		local passes, missed, notes = 0, 0, 0
		local lastEta
		---The sweeping arms right now: for each, the angle it points at from the middle, how far
		---out it reaches, and how fast it turns (radians a second, signed).
		local function arms(centre, footY)
			local list = {}
			for _, piece in ipairs(sweeper:GetChildren()) do
				if piece:IsA("BasePart") then
					local size, frame = piece.Size, piece.CFrame
					local long, direction = size.X, frame.RightVector
					if size.Y > long then
						long, direction = size.Y, frame.UpVector
					end
					if size.Z > long then
						long, direction = size.Z, frame.LookVector
					end
					local low, high = piece.Position.Y - 3, piece.Position.Y + 3
					if long >= 16 and math.abs(direction.Y) < 0.35 and high > footY - 1 and low < footY + 7 then
						local angle = math.atan2(direction.Z, direction.X)
						local track = tracks[piece]
						local now = os.clock()
						if not track then
							track = { angle = angle, at = now, turn = 0 }
							tracks[piece] = track
						elseif now - track.at > 0.012 then
							local change = (angle - track.angle + math.pi / 2) % math.pi - math.pi / 2
							track.turn = track.turn * 0.6 + (change / (now - track.at)) * 0.4
							track.angle, track.at = angle, now
						end
						for _, sign in ipairs({ 1, -1 }) do
							local tip = flat(piece.Position + direction * (long / 2) * sign - centre)
							if tip.Magnitude > 3 then
								table.insert(list, { angle = math.atan2(tip.Z, tip.X), reach = tip.Magnitude, turn = track.turn })
							end
						end
					end
				end
			end
			return list
		end
		while round.live() do
			local part, human = root(), humanoid()
			if bar and bar.Parent and part and human then
				local now = os.clock()
				local centre = Vector3.new(bar.Position.X, part.Position.Y, bar.Position.Z)
				local out = flat(part.Position - bar.Position)
				local radius = out.Magnitude
				local footY = part.Position.Y - human.HipHeight - part.Size.Y / 2
				local bearing = math.atan2(out.Z, out.X)
				-- The arm that gets to me first.
				local eta, turn = nil, 0
				for _, arm in ipairs(arms(centre, footY)) do
					if math.abs(arm.turn) > math.abs(turn) then
						turn = arm.turn
					end
					if math.abs(arm.turn) > 0.05 and arm.reach >= radius - 1.5 then
						local gap = (bearing - arm.angle) % (2 * math.pi)
						if arm.turn < 0 then
							gap = 2 * math.pi - gap
						end
						local time = gap / math.abs(arm.turn)
						if not eta or time < eta then
							eta = time
						end
					end
				end
				local rate = math.max(math.abs(turn), 0.5)
				local grounded = human.FloorMaterial ~= Enum.Material.Air
				-- Where to stand: far enough out for the bar to pass within a jump.
				if radius > 1 and grounded then
					if now - edgeAt > 2 then
						edgeAt = now
						local found = reach(centre, out.Unit, footY)
						if found > 0 then
							edge = found
						end
					end
					local want = math.clamp(16 / rate + 2, 14, 46)
					if edge then
						want = math.min(want, math.max(edge - 7, 6))
					end
					if radius < want - 2 or (edge and radius > edge - 4) then
						Move.to(centre + out.Unit * want)
					end
				end
				if eta and radius > 1 then
					local lead = 0.255 + 0.05
					round.detail = ("bar in %.1fs, turning %d degrees a second, you are %d studs out, %d jumps"):format(eta, math.deg(math.abs(turn)), radius, jumps)
					-- (Any time from the right moment down to almost too late.)
					if eta <= lead and eta > 0.03 and Move.canLeap(human) and now - lastJump > 0.3 then
						Move.leap(human)
						jumps += 1
						lastJump = now
					end
					-- The arm has just gone by when the time to it jumps back up.
					if lastEta and lastEta < 0.25 and eta > lastEta + 0.5 then
						passes += 1
						if now - lastJump > 0.9 then
							missed += 1
							if notes < 6 then
								notes += 1
								log(("The Sweeper: NO JUMP for pass %d: %d studs out, turning %.2f rad/s, on the ground %s, last jump %.1fs ago"):format(passes, radius, turn, tostring(grounded), now - lastJump))
							end
						end
					end
					lastEta = eta
				else
					round.detail = "waiting for the bar to start"
				end
			end
			runService.Heartbeat:Wait()
		end
		local seen = 0
		for _ in pairs(tracks) do
			seen += 1
		end
		log(("The Sweeper: %d jumps for %d passes (%d not met), %d sweeping part%s followed, floor reaches %s studs out"):format(jumps, passes, missed, seen, seen == 1 and "" or "s", tostring(edge)))
	end

	-- Just Jump. USER: "jump over the rope". You cannot walk here (walk speed 0); a skipping rope
	-- made of short `rope` pieces (`map.rope`) turns about a level line through `rstart` and
	-- skims the ground under everyone once a turn (about 1.2 s a turn at first, then faster).
	-- The line it turns about is found from how the pieces move, the piece level with you is
	-- followed round, and the jump is timed so you are in the air as it passes your feet.
	EM.handlers["Just Jump"] = function(round)
		local map = round.model:WaitForChild("map", 8)
		local rope = map and map:WaitForChild("rope", 8)
		local pivot = rope and rope:WaitForChild("rstart", 5)
		local axis, lastAngle, lastTime, turn = nil, nil, nil, 0
		local jumps, lastJump = 0, 0
		while round.live() do
			local part, human = root(), humanoid()
			if rope and pivot and part and human then
				local centre = pivot.Position
				local pieces = {}
				for _, piece in ipairs(rope:GetChildren()) do
					if piece:IsA("BasePart") and piece ~= pivot and piece.Name == "rope" then
						table.insert(pieces, piece)
					end
				end
				-- The line the rope turns about runs through its two ends: the rope is an arch
				-- of pieces, and the two that are furthest apart are its ends, which stay put.
				-- (em-19. It used to take the cross product of one piece's old and new arm from
				-- the pivot; that is only the axis for a piece level with the pivot, and for
				-- any other it pointed somewhere else, so every angle after it was wrong. The
				-- round it ran alone it made 5 jumps and was out in 17 seconds.)
				if not axis and #pieces >= 2 then
					local far, a, b = 0, nil, nil
					for _, one in ipairs(pieces) do
						for _, two in ipairs(pieces) do
							local span = (one.Position - two.Position).Magnitude
							if span > far then
								far, a, b = span, one, two
							end
						end
					end
					if a and far > 6 then
						axis = (b.Position - a.Position).Unit
						round.ropeEnd = a
					end
				end
				if round.ropeEnd and round.ropeEnd.Parent then
					centre = round.ropeEnd.Position
				end
				if axis and #pieces > 0 then
					local side = axis:Cross(Vector3.yAxis)
					side = side.Magnitude > 0.1 and side.Unit or axis:Cross(Vector3.xAxis).Unit
					local up = side:Cross(axis)
					local function around(offset)
						return math.atan2(offset:Dot(up), offset:Dot(side))
					end
					local feet = part.Position - Vector3.new(0, 3, 0) - centre
					local along = feet:Dot(axis)
					local nearest, gap
					for _, piece in ipairs(pieces) do
						local d = math.abs((piece.Position - centre):Dot(axis) - along)
						if not gap or d < gap then
							nearest, gap = piece, d
						end
					end
					local angle = around(nearest.Position - centre)
					local now = os.clock()
					if lastAngle and round.ropePiece == nearest then
						local dt = now - lastTime
						if dt > 0.012 then
							local change = (angle - lastAngle + math.pi) % (2 * math.pi) - math.pi
							turn = turn * 0.6 + (change / dt) * 0.4
							lastAngle, lastTime = angle, now
						end
					else
						lastAngle, lastTime, round.ropePiece = angle, now, nearest
					end
					if math.abs(turn) > 0.3 then
						local ahead = (around(feet) - angle) % (2 * math.pi)
						if turn < 0 then
							ahead = 2 * math.pi - ahead
						end
						local eta = ahead / math.abs(turn)
						local lead = 0.255 + 0.05
						round.detail = ("rope in %.1fs, one turn every %.1fs, %d jumps"):format(eta, 2 * math.pi / math.abs(turn), jumps)
						if eta <= lead and eta > lead - 0.18 and Move.canLeap(human) and now - lastJump > 0.3 then
							Move.leap(human)
							jumps += 1
							lastJump = now
						end
					else
						round.detail = "waiting for the rope to swing"
					end
				end
			end
			runService.Heartbeat:Wait()
		end
		log(("Just Jump: %d jumps, the rope was turning once every %.1fs at the end"):format(jumps, math.abs(turn) > 0.01 and 2 * math.pi / math.abs(turn) or 0))
	end

	-- Toxic Reactions. USER: "go to the platform with the right color". Four 20x20 platforms in a
	-- row (models red, blue, yellow, green; Hearts, Spades, Diamonds, Clubs on the Gallery map)
	-- sit over acid. From the game's client module: the server sends `platformevent`
	-- (_, index 1-4, seconds); the sign shows that colour, the other three sink after
	-- `seconds`, stay down 0.8 x seconds and are back up 2.2 x seconds after the call; the
	-- seconds shrink as the round goes on (13.6 at first, 2.6 by the seventh call).
	-- em-45. USER (out when red was called with 2.6 s to get there and 13 studs still to go):
	-- "make it so that the handlers put me on the edge of the block. and if i'm going to fail
	-- making it or just in general. jump at the end to get on the area." The sign keeps showing
	-- the last colour on most maps, so the old version sat on that platform until the next
	-- call, up to three platforms from the next one. Now it listens to the call itself; once
	-- the other three are back up it waits on the edge nearest the middle of the row (never
	-- more than a platform and a bit from any of them); when a colour is called it heads for
	-- the nearest edge of that platform, 3 studs in, and jumps as it crosses onto it.
	-- em-169. USER 14 Dec 08:47: "fix the handler for the last minigame. i randomly die still."
	-- The log: every round since em-45 ended at the first sink (out after 10.6, 10.6, 11.8 s)
	-- with you standing ON the called platform, 2.8 studs in from its edge, and the platforms
	-- only sink on your own screen, so it is the server that decides who was on it. The first
	-- version stopped 5 studs in and lived through six sinks in a row. So the edge does not
	-- count: now it walks on to within 2 studs of the platform's middle and stays there until
	-- the others are back up, then goes to wait on the middle edge as before. Each sink it
	-- writes where everyone stood and who was still alive after, to pin the rule down.
	EM.handlers["Toxic Reactions"] = function(round)
		local model = round.model
		local gallery = val("mapname", "") == "Gallery" or (model:FindFirstChild("mapn") and model.mapn.Value == "Gallery")
		local NAMES = gallery and { "Hearts", "Spades", "Diamonds", "Clubs" } or { "red", "blue", "yellow", "green" }
		local FACES = gallery and { "Heart", "Spade", "Diamond", "Club" } or NAMES
		local moves, lastSafe, leapAt = 0, nil, 0
		local call, sunkSeen, calledAt, sankNoted = nil, false, nil, false
		local link
		local event = model:FindFirstChild("platformevent")
		local function plate(index)
			local holder = model:FindFirstChild(NAMES[index])
			local top = holder and (holder:FindFirstChild(NAMES[index]) or (holder:IsA("Model") and holder.PrimaryPart))
			return top and top:IsA("BasePart") and top or nil
		end
		local function standing(body, top, cframe)
			local part = body and body:FindFirstChild("HumanoidRootPart")
			local human = body and body:FindFirstChildOfClass("Humanoid")
			if not (part and human) then
				return nil
			end
			local offset = cframe:PointToObjectSpace(part.Position)
			local inside = math.min(top.Size.X / 2 - math.abs(offset.X), top.Size.Z / 2 - math.abs(offset.Z))
			return ("%.1f in, %.1f up%s"):format(inside, offset.Y - top.Size.Y / 2, human.FloorMaterial == Enum.Material.Air and ", in the air" or "")
		end
		-- (Who stood where when the others sank, and who was alive a moment later.)
		local function census(index, allowed)
			local top = plate(index)
			if not top then
				return
			end
			local cframe = top.CFrame
			task.wait(allowed)
			local seen = {}
			for _, other in ipairs(playersService:GetPlayers()) do
				local flag = other:FindFirstChild("inround")
				local where = flag and flag.Value == true and standing(other.Character, top, cframe)
				if where and not where:find("^%-") then
					table.insert(seen, { player = other, where = where })
				end
			end
			task.wait(1.2)
			local lived, died = {}, {}
			for _, entry in ipairs(seen) do
				local human = entry.player.Character and entry.player.Character:FindFirstChildOfClass("Humanoid")
				local flag = entry.player:FindFirstChild("inround")
				local alive = human and human.Health > 0 and flag and flag.Value == true
				local line = (entry.player == localPlayer and "YOU " or "") .. entry.where
				if alive and #lived < 8 then
					table.insert(lived, line)
				elseif not alive and #died < 8 then
					table.insert(died, line)
				end
			end
			log(("Toxic Reactions: %s sink after %.1fs. On it and alive after: %s. On it and out: %s"):format(NAMES[index], allowed, #lived > 0 and table.concat(lived, "; ") or "nobody", #died > 0 and table.concat(died, "; ") or "nobody"))
		end
		if event and event:IsA("RemoteEvent") then
			link = event.OnClientEvent:Connect(function(_, index, seconds)
				if type(index) == "number" then
					call = { index = math.clamp(index, 1, 4), at = os.clock(), allowed = tonumber(seconds) or 3 }
					moves += 1
					calledAt, sankNoted = os.clock(), false
					task.spawn(census, call.index, call.allowed)
				end
			end)
		end
		local life = humanoid()
		local diedLink = life and life.Died:Connect(function()
			local top = call and plate(call.index)
			if top then
				log(("Toxic Reactions: you went out %.1fs after %s was called (the others sink at %.1fs); you were %s; that platform is at height %.1f"):format(os.clock() - call.at, NAMES[call.index], call.allowed, standing(character(), top, top.CFrame) or "?", top.Position.Y))
			else
				log("Toxic Reactions: you went out before any colour was called")
			end
		end)
		local function edgeOf(platform, toward, inset)
			local reach = Vector3.new(math.max(platform.Size.X / 2 - inset, 0), 0, math.max(platform.Size.Z / 2 - inset, 0))
			local offset = platform.CFrame:PointToObjectSpace(toward)
			return platform.CFrame:PointToWorldSpace(Vector3.new(math.clamp(offset.X, -reach.X, reach.X), platform.Size.Y / 2, math.clamp(offset.Z, -reach.Z, reach.Z)))
		end
		while round.live() do
			local part, human = root(), humanoid()
			local sign = model:FindFirstChild("sign")
			local board = sign and sign:FindFirstChild("whatcolour")
			if part and human then
				local tops, count, sum = {}, 0, Vector3.zero
				for index, name in ipairs(NAMES) do
					local holder = model:FindFirstChild(name)
					local top = holder and (holder:FindFirstChild(name) or (holder:IsA("Model") and holder.PrimaryPart))
					if top and top:IsA("BasePart") then
						tops[index] = top
						count += 1
						sum += top.Position
					end
				end
				local safe, waiting = nil, false
				if call then
					safe = call.index
					waiting = os.clock() - call.at > call.allowed * 2.2 + 0.15
				elseif board then
					-- (No call heard yet, e.g. the script loaded mid round: read the sign.)
					for index, face in ipairs(FACES) do
						local shown = board:FindFirstChild(face)
						if shown and shown.Transparency < 0.5 then
							safe = index
						end
					end
					if safe ~= lastSafe then
						lastSafe, sunkSeen = safe, false
						if safe then
							moves += 1
							calledAt, sankNoted = os.clock(), false
						end
					end
				end
				local goal
				local top = safe and tops[safe]
				if top then
					local allUp = true
					for index, other in pairs(tops) do
						if index ~= safe and top.Position.Y - other.Position.Y > 0.6 then
							allUp = false
						end
					end
					if not allUp then
						sunkSeen = true
						-- (How long the call gave you, for the log.)
						if not sankNoted and calledAt then
							sankNoted = true
							local offset = top.CFrame:PointToObjectSpace(part.Position)
							local outside = math.max(math.abs(offset.X) - top.Size.X / 2, math.abs(offset.Z) - top.Size.Z / 2)
							log(("Toxic Reactions: %s called, the others sank %.1fs later, you were %s"):format(NAMES[safe], os.clock() - calledAt, outside <= 0 and ("on it, %.0f studs in from its edge"):format(-outside) or ("%.0f studs short of it"):format(outside)))
						end
					end
					if not call then
						waiting = sunkSeen and allUp
					end
				end
				if count > 0 and (waiting or not top) then
					local middle = sum / count
					local nearest, gap
					for _, other in pairs(tops) do
						local away = flat(other.Position - middle).Magnitude
						if not gap or away < gap then
							nearest, gap = other, away
						end
					end
					goal = edgeOf(nearest, middle, 2)
					round.detail = "waiting on the middle edge for the next colour"
				elseif top then
					goal = edgeOf(top, part.Position, 8)
					local offset = top.CFrame:PointToObjectSpace(part.Position)
					local outside = math.max(math.abs(offset.X) - top.Size.X / 2, math.abs(offset.Z) - top.Size.Z / 2)
					round.detail = ("%s is safe, %d studs to go%s"):format(NAMES[safe], flat(goal - part.Position).Magnitude, call and (", %.1fs left"):format(math.max(call.allowed - (os.clock() - call.at), 0)) or "")
					local grounded = human.FloorMaterial ~= Enum.Material.Air
					if outside > 0 and outside < 5 and grounded and os.clock() - leapAt > 0.6 then
						leapAt = os.clock()
						Move.jump()
					elseif top.Position.Y + top.Size.Y / 2 - (part.Position.Y - 3) > 1.2 and flat(goal - part.Position).Magnitude < 8 then
						Move.jump()
					end
				end
				if goal and flat(goal - part.Position).Magnitude > 1 then
					Move.to(Vector3.new(goal.X, part.Position.Y, goal.Z))
				end
			end
			task.wait(0.03)
		end
		if link then
			link:Disconnect()
		end
		if diedLink then
			task.delay(2, function()
				diedLink:Disconnect()
			end)
		end
		log(("Toxic Reactions: followed %d colour calls%s"):format(moves, call and "" or " (read from the sign; the call itself was never heard)"))
	end

	-- Balloon Platoon. USER: "make handler for this." Everyone stands in a room (E1, E2...,
	-- Character.RoomNumber) with a bow; grey balloons named Red, Magenta, Blue, Green, Teal and
	-- Yellow float up, the room's `colour` value names the one to pop and `ready` opens the
	-- bows. The bow's own script casts a ray from its FirePart at the mouse (against the room's
	-- map and balloons) and sends WepRemoteEvent "fired" (part, point, normal) and, when the
	-- part is a balloon, "hit" (part, point); one shot every 0.8 s. This sends the same two
	-- messages for the balloon whose name is the called colour, and only when that same ray
	-- reaches it, so nothing is sent that the bow would not send itself.
	EM.handlers["Balloon Platoon"] = function(round)
		local model = round.model
		local shots, hits, lastShot, called, calledAt = 0, 0, 0, nil, 0
		local done = {}
		-- em-112. USER: "only hit the amount of balloon i say in a random order. by default 4
		-- ... say hit the first, then the 3rd then the 4th then the 7th. so skipping one or two
		-- here and there. but in total hit 4". Which calls get a shot is drawn before the
		-- round: that many of the round's calls, never more than two skipped in a row, the
		-- first shot on one of the first three calls. A round is taken to have as many calls
		-- as the last one had (seven until one has been counted); if it runs longer and shots
		-- are still owed, the later calls are taken. Every other call is let go on purpose.
		local wantShots = math.clamp(math.floor(tonumber(Config.EmBalloonHits) or 4), 1, 20)
		local expected = math.max(EM.balloonCalls or 7, 3)
		local plan, planned = {}, {}
		if wantShots < expected then
			for _ = 1, 200 do
				local pool, picks = {}, {}
				for index = 1, expected do
					pool[index] = index
				end
				for _ = 1, wantShots do
					picks[#picks + 1] = table.remove(pool, math.random(#pool))
				end
				table.sort(picks)
				local fine = picks[1] <= 3
				for index = 2, #picks do
					fine = fine and picks[index] - picks[index - 1] <= 3
				end
				if fine then
					planned = picks
					break
				end
				planned = picks
			end
			for _, index in ipairs(planned) do
				plan[index] = true
			end
			log(("Balloon Platoon: shooting %d of about %d calls: number %s"):format(wantShots, expected, table.concat(planned, ", ")))
		else
			log(("Balloon Platoon: shooting every call (%d wanted, about %d calls a round)"):format(wantShots, expected))
		end
		local callNumber, wasReady, skipped, shotThisCall = 0, false, 0, false
		local function takeThisCall()
			if wantShots >= expected then
				return true
			end
			if hits >= wantShots then
				return false
			end
			return plan[callNumber] or callNumber > expected
		end
		-- em-92. USER: "it should actually shoot at and hit it ... it doesn't do the popping
		-- effect of the balloon." Sending the bow's two messages popped the balloon for the
		-- server but skipped everything the bow's own script does on your screen: the draw,
		-- the arrow, the bang and the pop (its PopBloon). So the shot is now made BY that
		-- script: its own click listener is called, exactly as a click would call it, and for
		-- that one call the mouse it aims with is swapped for a stand-in that points at the
		-- balloon (the listener keeps its mouse in an upvalue). It then casts its own ray, flies
		-- its own arrow, sends its own messages and pops the balloon itself. If the listener or
		-- its mouse cannot be found, it falls back to the two messages and says so in the log.
		local real, plain = 0, 0
		local function shootWithBow(bow, point)
			local owner = bow:FindFirstChild("WepLocalScript")
			if not (owner and getconnections and debug and debug.getupvalues and debug.setupvalue) then
				return false
			end
			for _, fn in ipairs(Move.listeners(userInputService.InputBegan)) do
				local ok, from = pcall(function()
					return getfenv(fn).script
				end)
				if ok and from == owner then
					local slot, mouse
					local okUp, ups = pcall(debug.getupvalues, fn)
					for index, value in pairs(okUp and ups or {}) do
						if typeof(value) == "Instance" and value:IsA("Mouse") then
							slot, mouse = index, value
							break
						end
					end
					if not slot then
						return false
					end
					local standIn = { Hit = CFrame.new(point), TargetFilter = mouse.TargetFilter }
					if not pcall(debug.setupvalue, fn, slot, standIn) then
						return false
					end
					-- (It reads the aim before its first wait, so the real mouse goes straight back.)
					local ran = pcall(function()
						task.spawn(fn, { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown, UserInputState = Enum.UserInputState.Begin }, false)
					end)
					pcall(debug.setupvalue, fn, slot, mouse)
					pcall(setthreadidentity, 8)
					return ran
				end
			end
			return false
		end
		local SHADES = {
			Red = Color3.new(1, 0, 0), Magenta = Color3.new(1, 0, 0.75), Blue = Color3.new(0, 0, 1),
			Green = Color3.new(0, 1, 0), Teal = Color3.new(0, 0.8, 0.8), Yellow = Color3.new(1, 1, 0),
		}
		while round.live() do
			local character = character()
			local number = character and character:FindFirstChild("RoomNumber")
			local room = number and model:FindFirstChild("E" .. tostring(number.Value))
			local bow = character and character:FindFirstChild("Bow_BP")
			local colour = room and room:FindFirstChild("colour")
			local ready = room and room:FindFirstChild("ready")
			local remote = bow and bow:FindFirstChild("WepRemoteEvent")
			local firePart = bow and bow:FindFirstChild("FirePart")
			local bloons = room and room:FindFirstChild("Bloons")
			if colour and ready and remote and firePart and bloons then
				local want = tostring(colour.Value)
				-- USER: "you shoot the one that the color at the top shows". The room's flag at
				-- the top carries that colour; when the value is empty but the flag is lit, the
				-- balloon name nearest to the flag's colour is the one.
				local flag = room:FindFirstChild("Flag")
				if want == "" and flag and flag:IsA("BasePart") and flag.Transparency < 0.5 then
					local bestGap
					for name, shade in pairs(SHADES) do
						local gap = (Vector3.new(shade.R, shade.G, shade.B) - Vector3.new(flag.Color.R, flag.Color.G, flag.Color.B)).Magnitude
						if not bestGap or gap < bestGap then
							want, bestGap = name, gap
						end
					end
				end
				local nowReady = ready.Value == true
				if want ~= called or (nowReady and not wasReady and shotThisCall) then
					called, calledAt = want, os.clock()
					-- A new call: every balloon may be shot again (the game reuses them).
					table.clear(done)
					if want ~= "" then
						callNumber += 1
						shotThisCall = false
						if not takeThisCall() then
							skipped += 1
							log(("Balloon Platoon: call %d (%s) let go on purpose"):format(callNumber, want))
						end
					end
				end
				wasReady = nowReady
				for bloon, at in pairs(done) do
					if not bloon.Parent or os.clock() - at > 2 then
						done[bloon] = nil
					end
				end
				-- A quarter of a second to "see" the colour, and the bow's own reload.
				if want ~= "" and ready.Value and takeThisCall() and not shotThisCall and os.clock() - calledAt > 0.25 and os.clock() - lastShot > 0.85 and not Move.yours() then
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Include
					params.FilterDescendantsInstances = { room:FindFirstChild("map"), bloons }
					for _, bloon in ipairs(bloons:GetChildren()) do
						if bloon:IsA("BasePart") and bloon.Name == want and not done[bloon] and bloon.Transparency < 1 then
							local origin = firePart.Position
							local direction = bloon.Position - origin
							local hit = direction.Magnitude > 1 and workspace:Raycast(origin, direction.Unit * 500, params)
							if hit and hit.Instance == bloon then
								done[bloon] = os.clock()
								lastShot = os.clock()
								shots += 1
								local way
								if shootWithBow(bow, hit.Position) then
									real += 1
									way = "with the bow's own shot"
								else
									plain += 1
									way = "by message only (the bow's own listener was not found)"
									remote:FireServer("fired", bloon, hit.Position, hit.Normal)
									remote:FireServer("hit", bloon, hit.Position)
								end
								hits += 1
								shotThisCall = true
								log(("Balloon Platoon: call %d, %s, shot %.2fs later from %d studs, %s (%d of %d)"):format(callNumber, want, os.clock() - calledAt, math.floor(direction.Magnitude), way, hits, wantShots))
								break
							end
						end
					end
				end
			end
			task.wait(0.05)
		end
		if callNumber >= 3 then
			EM.balloonCalls = callNumber
		end
		log(("Balloon Platoon: %d calls, %d shot and %d let go (%d wanted; %d with the bow's own shot, %d by message only)"):format(callNumber, shots, skipped, wantShots, real, plain))
	end

	-- Accurate Archery. USER: "shoot the targets. prioritize golden ones". model.targets holds
	-- archerytarget models (rings "1" bullseye to "5", `alive`, `golden`). The bow's script
	-- casts a ray from its FirePart at the mouse (past the other players and the aim helpers),
	-- sends WepRemoteEvent "fired" (part, point, normal), flies the arrow a frame per 7 studs
	-- and then sends "hit" (target model, point); one shot every 0.8 s. Same messages here,
	-- aimed at the bullseye, and only when that ray really reaches the target.
	EM.handlers["Accurate Archery"] = function(round)
		local model = round.model
		local shots, gold, lastShot = 0, 0, 0
		local done = {}
		-- em-109. USER: "for archery it should fire the normal way when hitting targets. not
		-- just instantly hit them without actually firing?" Same change as Balloon Platoon
		-- (where the log shows it working: 7 shots of 7 "with the bow's own shot"): the shot is
		-- made by the bow's own script - its click listener is called as a click would call
		-- it, with the mouse it aims with swapped for a stand-in pointing at the bullseye for
		-- that one call - so you draw, the arrow flies, and the bow sends its own messages.
		-- The two messages are only sent by hand if that listener cannot be found.
		local real, plain = 0, 0
		local function shootWithBow(bow, point)
			local owner = bow:FindFirstChild("WepLocalScript")
			if not (owner and getconnections and debug and debug.getupvalues and debug.setupvalue) then
				return false
			end
			for _, fn in ipairs(Move.listeners(userInputService.InputBegan)) do
				local ok, from = pcall(function()
					return getfenv(fn).script
				end)
				if ok and from == owner then
					local slot, mouse
					local okUp, ups = pcall(debug.getupvalues, fn)
					for index, value in pairs(okUp and ups or {}) do
						if typeof(value) == "Instance" and value:IsA("Mouse") then
							slot, mouse = index, value
							break
						end
					end
					if not slot then
						return false
					end
					local standIn = { Hit = CFrame.new(point), TargetFilter = mouse.TargetFilter }
					if not pcall(debug.setupvalue, fn, slot, standIn) then
						return false
					end
					-- (It reads the aim before its first wait, so the real mouse goes straight back.)
					local ran = pcall(function()
						task.spawn(fn, { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown, UserInputState = Enum.UserInputState.Begin }, false)
					end)
					pcall(debug.setupvalue, fn, slot, mouse)
					pcall(setthreadidentity, 8)
					return ran
				end
			end
			return false
		end
		while round.live() do
			local character = character()
			local bow = character and character:FindFirstChild("Bow")
			local remote = bow and bow:FindFirstChild("WepRemoteEvent")
			local firePart = bow and bow:FindFirstChild("FirePart")
			local targets = model:FindFirstChild("targets")
			-- The user's own ceiling: "make it so that the handler doesnt go above a limit i set.
			-- 0-100". Counted on the game's own score (Character.targethits).
			local score = character and character:FindFirstChild("targethits")
			local limit = tonumber(Config.EmArcheryLimit) or 100
			local under = not score or (tonumber(score.Value) or 0) < limit
			-- A target that has gone down comes back up later as the same model, so "already
			-- shot" only lasts until it is down. (em-12 never forgot one: it shot each target
			-- once, about 22 of them, and then had nothing left to aim at.)
			if targets then
				for target in pairs(done) do
					local alive = target:FindFirstChild("alive")
					if not target.Parent or (alive and not alive.Value) or os.clock() - done[target] > 2.5 then
						done[target] = nil
					end
				end
			end
			if under and remote and firePart and targets and os.clock() - lastShot > 0.85 and not Move.yours() then
				local ignore = { character, model:FindFirstChild("aimignore") }
				for _, child in ipairs(model:GetChildren()) do
					if child.Name:sub(1, 7) == "campart" then
						table.insert(ignore, child)
					end
				end
				for _, player in ipairs(playersService:GetPlayers()) do
					if player.Character and player.Character ~= character then
						table.insert(ignore, player.Character)
					end
				end
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = ignore
				-- Golden first, then the nearest; a target is tried once.
				local list = {}
				for _, target in ipairs(targets:GetChildren()) do
					local alive, bull = target:FindFirstChild("alive"), target:FindFirstChild("1")
					if target.Name == "archerytarget" and alive and alive.Value and bull and bull:IsA("BasePart") and bull.Transparency < 1 and not done[target] then
						local golden = target:FindFirstChild("golden")
						table.insert(list, { target = target, bull = bull, golden = golden and golden.Value == true, gap = (bull.Position - firePart.Position).Magnitude })
					end
				end
				table.sort(list, function(a, b)
					if a.golden ~= b.golden then
						return a.golden
					end
					return a.gap < b.gap
				end)
				for _, entry in ipairs(list) do
					local origin = firePart.Position
					local hit = entry.gap > 1 and workspace:Raycast(origin, (entry.bull.Position - origin).Unit * 500, params)
					if hit and hit.Instance.Parent == entry.target then
						done[entry.target] = os.clock()
						lastShot = os.clock()
						shots += 1
						gold += entry.golden and 1 or 0
						if shootWithBow(bow, hit.Position) then
							real += 1
						else
							plain += 1
							remote:FireServer("fired", hit.Instance, hit.Position, hit.Normal)
							-- The arrow's flight, as the bow does it: a frame for every 7 studs.
							for _ = 1, math.max(math.ceil(entry.gap / 7) - 1, 0) do
								runService.RenderStepped:Wait()
							end
							if entry.target.Parent and round.live() then
								remote:FireServer("hit", entry.target, hit.Position)
							end
						end
						break
					end
				end
			end
			task.wait(0.03)
		end
		local score = character() and character():FindFirstChild("targethits")
		log(("Accurate Archery: %d shots (%d golden; %d with the bow's own shot, %d by message only), the game counts %s for you, limit %s"):format(shots, gold, real, plain, tostring(score and score.Value), tostring(Config.EmArcheryLimit)))
	end

	-- Eagle Observation. USER: "space for every eagle". Birds and wolves fly past a camera and
	-- you count the eagles: Space sends model.Bridge:FireServer() (one count). The server tells
	-- the client about every animal through the same Bridge: ("Eagle", { gull = template model,
	-- cf, spd }) for birds, where the template is model.Eagle or model.Seagull, and ("Wolf",
	-- ...) for wolves. One count per bird whose template is the Eagle, sent while it is in
	-- flight (it crosses 180 studs in 2 / spd frames). Don't press Space yourself as well.
	EM.handlers["Eagle Observation"] = function(round)
		local model = round.model
		local bridge = model:WaitForChild("Bridge", 5)
		if not bridge then
			return
		end
		local eagles, others, counted = 0, 0, 0
		local connection = bridge.OnClientEvent:Connect(function(kind, info)
			if kind ~= "Eagle" or type(info) ~= "table" then
				if kind == "Wolf" then
					others += 1
				end
				return
			end
			local template = info.gull
			if typeof(template) ~= "Instance" or template.Name ~= "Eagle" then
				others += 1
				return
			end
			eagles += 1
			local speed = tonumber(info.spd) or 0.02
			local flight = 2 / math.max(speed, 0.001) / 60
			task.wait(math.clamp(flight * 0.4, 0.25, 1.5))
			if round.live() and bridge.Parent then
				-- Count it the way Space does, through the game's own key listener, so the
				-- counter on the screen and the camera flash happen too. (em-13 only sent the
				-- count: it saw 24 of 24 eagles and sent 24, but the number on the screen never
				-- moved, so it looked broken and any Space pressed on top made the total wrong.)
				local done = false
				if getconnections and debug and debug.getconstants then
					for _, fn in ipairs(Move.listeners(userInputService.InputBegan)) do
						local ok, constants = pcall(debug.getconstants, fn)
						if ok and type(constants) == "table" and table.find(constants, "Space") and table.find(constants, "ButtonA") and table.find(constants, "FireServer") then
							task.spawn(fn, { KeyCode = Enum.KeyCode.Space, UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }, false)
							done = true
							break
						end
					end
				end
				if not done then
					bridge:FireServer()
					local counter = model:FindFirstChild("Counter")
					local label = counter and counter:FindFirstChild("Count", true)
					if label and tonumber(label.Text) then
						label.Text = tostring(tonumber(label.Text) + 1)
					end
				end
				counted += 1
			end
		end)
		while round.live() do
			task.wait(0.2)
		end
		connection:Disconnect()
		local shown = model:FindFirstChild("Counter") and model.Counter:FindFirstChild("Count", true)
		log(("Eagle Observation: %d eagles seen, %d counted, %d other animals let pass, the screen's counter says %s (more than counted means Space was pressed too)"):format(eagles, counted, others, tostring(shown and shown.Text)))
	end

	-- Cannon Cooldown (team). USER: "this one you have to step on the pads and turn them
	-- green". Your side's pads are the models in tbpads (blue) or trpads (red), each with a
	-- `pad` part you step on; bpads / rpads count the ones still to do.
	-- em-59, USER: "it should go for the ones people aren't already going for. and it
	-- shouldn't wait for it to turn green. as soon as it gets grabbed move onto the next one".
	-- It used to stand on each pad until the colour changed (up to a second and a half). Now a
	-- pad counts as yours the moment you are on it, and it is off to the next; a pad a
	-- teammate is nearer to and heading for is left to them while there is another to take.
	-- One that has still not gone green three seconds after you stepped on it is tried again.
	EM.handlers["Cannon Cooldown"] = function(round)
		local model = round.model
		local stepped, turned, target, noted = 0, 0, nil, false
		local grabbed, counted = {}, {}
		local function green(part)
			local c = part.Color
			return c.G > 0.45 and c.G > c.R * 1.25 and c.G > c.B * 1.25
		end
		local function onPad(pad, position)
			local offset = pad.CFrame:PointToObjectSpace(position)
			return math.abs(offset.X) <= pad.Size.X / 2 + 0.4 and math.abs(offset.Z) <= pad.Size.Z / 2 + 0.4 and math.abs(offset.Y) < 8
		end
		while round.live() do
			local part = root()
			local myTeam = mine("team", "")
			local folder = model:FindFirstChild(myTeam == "blue" and "tbpads" or "trpads")
			if part and folder then
				local now = os.clock()
				-- The pads still to do.
				local open = {}
				for _, holder in ipairs(folder:GetChildren()) do
					local pad = holder:FindFirstChild("pad")
					if pad and pad:IsA("BasePart") then
						if green(pad) then
							if grabbed[pad] and not counted[pad] then
								counted[pad] = true
								turned += 1
								if not noted then
									noted = true
									log(("Cannon Cooldown: a pad went %s %.1fs after you stepped on it"):format(tostring(pad.BrickColor), now - grabbed[pad]))
								end
							end
						elseif not grabbed[pad] or now - grabbed[pad] > 3 then
							table.insert(open, pad)
						end
					end
				end
				-- Teammates in the round: where they are and where they are heading.
				local mates = {}
				for _, player in ipairs(playersService:GetPlayers()) do
					local team, inround = player:FindFirstChild("team"), player:FindFirstChild("inround")
					local body = player ~= localPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					if body and team and team.Value == myTeam and inround and inround.Value then
						table.insert(mates, { position = body.Position, velocity = flat(body.AssemblyLinearVelocity) })
					end
				end
				---Is a teammate nearer to this pad than you and walking at it (or all but on it)?
				local function taken(pad, myGap)
					for _, mate in ipairs(mates) do
						local to = flat(pad.Position - mate.position)
						local gap = to.Magnitude
						if gap < 4 then
							return true
						end
						if gap < myGap and mate.velocity.Magnitude > 4 and to.Unit:Dot(mate.velocity.Unit) > 0.8 then
							return true
						end
					end
					return false
				end
				-- Step on anything you are standing on right now.
				for _, pad in ipairs(open) do
					if onPad(pad, part.Position) and (not grabbed[pad] or now - grabbed[pad] > 3) then
						grabbed[pad] = now
						stepped += 1
						if pad == target then
							target = nil
						end
					end
				end
				if target and (not target.Parent or green(target) or (grabbed[target] and now - grabbed[target] <= 3)) then
					target = nil
				end
				-- The nearest pad nobody on your side is going for; failing that, the nearest.
				local best, bestGap, spare, spareGap
				for _, pad in ipairs(open) do
					if not (grabbed[pad] and now - grabbed[pad] <= 3) then
						local gap = flat(pad.Position - part.Position).Magnitude
						if not taken(pad, gap) then
							if not bestGap or gap < bestGap then
								best, bestGap = pad, gap
							end
						elseif not spareGap or gap < spareGap then
							spare, spareGap = pad, gap
						end
					end
				end
				local pick = best or spare
				-- (Keep to the one you are walking to unless another is clearly better or a teammate has taken it.)
				if pick and (not target or (target ~= pick and (taken(target, flat(target.Position - part.Position).Magnitude) or flat(pick.Position - part.Position).Magnitude + 6 < flat(target.Position - part.Position).Magnitude))) then
					target = pick
				end
				if target then
					local gap = flat(target.Position - part.Position).Magnitude
					if gap > 14 then
						Move.path(round, target.Position, target, 2)
					else
						Move.to(target.Position)
					end
					round.detail = ("%d pads left for your side, %d stepped on, going %d studs%s"):format(#open, stepped, gap, best and "" or " (teammates are on the rest)")
				else
					round.detail = ("%d stepped on, waiting for a pad"):format(stepped)
				end
			end
			task.wait(0.03)
		end
		log(("Cannon Cooldown: stepped on %d pads, %d of them seen to go green"):format(stepped, turned))
	end

	-- Timestamp Trace. USER: "click space when the timer infront of me is at the time behind
	-- me". Rooms Map<n> (Character.RoomNumber): the big clock behind you
	-- (Map.bigtimer.timer SurfaceGui TextLabel, e.g. "06.3") is the time to match, the small
	-- timer on your stand runs from the server's "go" on model.event. The game's own script
	-- answers "go" with event:FireServer("start", tick()) and Space with ("stop", tick()).
	-- This waits out the big clock's seconds from the same "go" and sends the same "stop".
	EM.handlers["Timestamp Trace"] = function(round)
		local model = round.model
		local event = model:WaitForChild("event", 5)
		if not event then
			return
		end
		local function target()
			local number = character() and character():FindFirstChild("RoomNumber")
			local map = number and model:FindFirstChild("Map" .. tostring(number.Value))
			local big = map and map:FindFirstChild("bigtimer")
			local label = big and big:FindFirstChildWhichIsA("TextLabel", true)
			return label and tonumber((label.Text:gsub("[^%d%.]", "")))
		end
		-- USER (em-31): "for this one have it show me the time regardless and let me actually
		-- click it. make that a toggle". The running time and the time to match are drawn on
		-- screen every round. With Config.EmTimestampSelf on nothing is sent for you: you press
		-- Space yourself and the game's own script sends the stop.
		local userInput = game:GetService("UserInputService")
		local holder = (gethui and gethui()) or game:GetService("CoreGui")
		local old = holder:FindFirstChild("EpicMinigamesClock")
		if old then
			old:Destroy()
		end
		local screen = Instance.new("ScreenGui")
		screen.Name = "EpicMinigamesClock"
		screen.ResetOnSpawn = false
		screen.IgnoreGuiInset = true
		screen.DisplayOrder = 50
		screen.Parent = holder
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 0.16, 0)
		label.Size = UDim2.fromOffset(420, 96)
		label.BackgroundColor3 = Color3.fromRGB(16, 21, 28)
		label.BackgroundTransparency = 0.2
		label.BorderSizePixel = 0
		label.Font = Enum.Font.GothamBold
		label.TextSize = 40
		label.TextColor3 = Color3.fromRGB(233, 238, 240)
		label.Text = "waiting for the clock"
		label.Parent = screen
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = label
		local sub = Instance.new("TextLabel")
		sub.AnchorPoint = Vector2.new(0.5, 1)
		sub.Position = UDim2.new(0.5, 0, 1, -6)
		sub.Size = UDim2.new(1, -12, 0, 18)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 14
		sub.TextColor3 = Color3.fromRGB(141, 162, 174)
		sub.Text = ""
		sub.Parent = label
		local pressedAt
		local pressConnection = userInput.InputBegan:Connect(function(input, typing)
			if not typing and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
				pressedAt = tick()
			end
		end)
		local goes, run = 0, 0
		local connection = event.OnClientEvent:Connect(function(kind)
			if kind ~= "go" then
				return
			end
			local started = tick()
			run += 1
			local mine = run
			goes += 1
			pressedAt = nil
			local want
			-- USER (em-82): "add a range for when to press the button. do it between -0.2 and
			-- + 0.2 of the exact time by default." One point in that range is picked for each go.
			local early, late = tonumber(Config.EmTimestampMin) or -0.2, tonumber(Config.EmTimestampMax) or 0.2
			if early > late then
				early, late = late, early
			end
			local shift = early + math.random() * (late - early)
			while round.live() and run == mine do
				want = target() or want
				local elapsed = tick() - started
				local yours = Config.EmTimestampSelf
				label.Text = want and ("%.2f  /  %.1f"):format(elapsed, want) or ("%.2f"):format(elapsed)
				label.TextColor3 = (want and math.abs(elapsed - want) <= 0.05) and Color3.fromRGB(70, 196, 126) or Color3.fromRGB(233, 238, 240)
				sub.Text = yours and "press Space when the two match" or ("pressed for you %+.2f s from the match"):format(shift)
				if yours then
					if pressedAt and pressedAt >= started then
						local at = pressedAt - started
						label.Text = want and ("%.3f  /  %.1f"):format(at, want) or ("%.3f"):format(at)
						sub.Text = want and ("you stopped %+.3f s from the clock"):format(at - want) or "you stopped it"
						log(("Timestamp Trace: the clock said %s, you stopped at %.3f"):format(want and ("%.1f"):format(want) or "?", at))
						break
					end
				elseif want and want > 0 and elapsed >= math.max(want + shift, 0.05) - 0.004 then
					local now = tick()
					event:FireServer("stop", now)
					label.Text = ("%.3f  /  %.1f"):format(now - started, want)
					sub.Text = "stopped for you"
					log(("Timestamp Trace: the clock said %.1f, stopped at %.3f (meant %+.2f, range %+.2f to %+.2f)"):format(want, now - started, shift, early, late))
					break
				end
				if elapsed > 60 then
					break
				end
				runService.RenderStepped:Wait()
			end
		end)
		while round.live() do
			task.wait(0.2)
		end
		connection:Disconnect()
		pressConnection:Disconnect()
		screen:Destroy()
		log(("Timestamp Trace: %d rounds timed"):format(goes))
	end

	-- Melee reach. USER: "increase my hitting range for the fist in brawls", then for Castle
	-- Clash: "for this one increase the range of my sword same as the fist". The fist (tool
	-- Punch, Backstreet Brawl) and the sword (tool Sword, Castle Clash and Solo Swordsman) are
	-- the same kind of weapon: a server script and a Handle that hits whatever it touches. A
	-- touch is reported by the client that owns the part, so a player inside the chosen reach
	-- (Config.EmFistReach studs, 0 = off) is reported as touched by the Handle with
	-- firetouchinterest. You still walk, aim and click yourself; only the reach is longer.
	-- Team-mates are left alone (the sword can hurt them: CanTeamkill is on). Nothing here
	-- hides from the game's own checks: if the server measures the distance itself, the far
	-- touches simply do nothing (the log line says how many landed).
	local function meleeReach(round, toolName)
		local touches, landed = 0, 0
		local watch = {}
		local flag = round.model:FindFirstChild("isteamgame")
		local teams = flag ~= nil and flag.Value == true
		while round.live() do
			local reach = tonumber(Config.EmFistReach) or 0
			local model, part = character(), root()
			-- (no name given: whatever tool is in the hand, e.g. King of the Hill's gear hammers)
			local weapon = model and (toolName and model:FindFirstChild(toolName) or not toolName and model:FindFirstChildOfClass("Tool"))
			local handle = weapon and weapon:FindFirstChild("Handle")
			if weapon and not toolName then
				round.reachTool = weapon.Name
			end
			if reach > 0 and handle and part and firetouchinterest then
				local myTeam = mine("team", "")
				for _, player in ipairs(playersService:GetPlayers()) do
					local theirs = player.Character
					local torso = theirs and (theirs:FindFirstChild("HumanoidRootPart") or theirs:FindFirstChild("Torso"))
					local human = theirs and theirs:FindFirstChildOfClass("Humanoid")
					local inround = player:FindFirstChild("inround")
					local team = player:FindFirstChild("team")
					local friend = teams and team and team.Value == myTeam
					if player ~= localPlayer and not friend and torso and human and human.Health > 0 and inround and inround.Value then
						local gap = (torso.Position - part.Position).Magnitude
						if gap <= reach then
							pcall(firetouchinterest, handle, torso, 0)
							pcall(firetouchinterest, handle, torso, 1)
							touches += 1
							-- Did a touch from beyond arm's length take health off them?
							local seen = watch[human]
							if seen and gap > 5 and human.Health < seen - 0.5 then
								landed += 1
							end
							watch[human] = human.Health
						else
							watch[human] = nil
						end
					end
				end
			end
			task.wait(0.1)
		end
		log(("%s: reach %d studs with the %s, %d touches sent, %d times someone beyond arm's length lost health"):format(round.name or "Melee", tonumber(Config.EmFistReach) or 0, toolName or round.reachTool or "tool in hand", touches, landed))
	end
	-- Destroy the Statue (em-169). USER 14 Dec 08:44: "make sure i have increased range in this
	-- minigame."
	-- From the sword's own script (rec: Destroy_the_Statue__late__dtsSword_Sword.lua): every touch
	-- of the sword's Handle on the other team's hit plate (`bhit` if you are red, `rhit` if you
	-- are blue: a 12 x 12 plate at the foot of their statue) adds 2 to that team's damage, and the
	-- script throws the touch away when the plate's middle is more than 12 studs from the Handle.
	-- So the most reach the game will ever accept is 12 studs from the plate's middle, whatever
	-- is done here; a plain swing needs the 4-stud blade to actually meet the plate.
	-- With the sword out and the plate's middle within reach (default 11 studs, under the game's
	-- own 12), the touch is reported for you a few times a second (default 3), about what a
	-- swinging blade resting on the plate gives. Other players get the same longer sword as in
	-- the other sword minigames (the fist and sword reach setting).
	EM.handlers["Destroy the Statue"] = function(round)
		local model = round.model
		local team = tostring(mine("team", ""))
		local wanted = team == "red" and "bhit" or (team == "blue" and "rhit" or nil)
		local counter = model:FindFirstChild(team == "red" and "bdamage" or "rdamage")
		local before = counter and counter.Value or 0
		local sent, last, target = 0, 0, nil
		task.spawn(function()
			meleeReach(round, "dtsSword")
		end)
		if not wanted then
			log("Destroy the Statue: could not tell which team you are on (" .. team .. "); only the reach on players is on.")
		end
		while round.live() do
			local body = character()
			local sword = body and body:FindFirstChild("dtsSword")
			local handle = sword and sword:FindFirstChild("Handle")
			if wanted and not (target and target.Parent) then
				target = nil
				for _, object in ipairs(model:GetDescendants()) do
					if object.Name == wanted and object:IsA("BasePart") then
						target = object
						break
					end
				end
			end
			local reach = math.clamp(tonumber(Config.EmStatueReach) or 11, 0, 11.8)
			local rate = math.clamp(tonumber(Config.EmStatueRate) or 3, 1, 10)
			if handle and target and reach > 0 and firetouchinterest then
				local gap = (target.Position - handle.Position).Magnitude
				if gap <= reach then
					if os.clock() - last >= 1 / rate then
						last = os.clock()
						pcall(firetouchinterest, handle, target, 0)
						pcall(firetouchinterest, handle, target, 1)
						sent += 1
					end
					round.detail = ("their statue is in reach (%.0f studs): %d hits sent, your team has done %d"):format(gap, sent, counter and counter.Value or 0)
				else
					round.detail = ("their statue's plate is %.0f studs away; your reach is %.0f"):format(gap, reach)
				end
			elseif not handle then
				round.detail = "take the sword out to hit their statue"
			end
			task.wait(0.05)
		end
		log(("Destroy the Statue: %d hits sent to their statue from up to %.0f studs; your team's damage went %d -> %d"):format(sent, math.clamp(tonumber(Config.EmStatueReach) or 11, 0, 11.8), before, counter and counter.Value or -1))
	end

	EM.handlers["Backstreet Brawl"] = function(round)
		meleeReach(round, "Punch")
	end
	-- Hide Hunt, seeking (em-148). USER: "if i'm a seeker in hide hunt esp all players. in the
	-- gamemode people can turn into items around the map so make sure they're still esped as
	-- items too." / "add the highlight effect around them." From the game's own module
	-- (em-src/rec_HideHunt_gameplay.lua): the seekers are the names in <minigame>.Seekers; a
	-- hider who clicks an item gets a copy of it as `Prop` inside their character and their
	-- own body turned see-through. So while you are a seeker every hider still in the round
	-- gets a Highlight (seen through walls) round their body, or round their `Prop` when they
	-- are an item, with a name and distance tag saying which. Nothing is shown when you hide.
	EM.handlers["Hide Hunt"] = function(round)
		local model = round.model
		local marks = {}
		local seenProps, most = 0, 0
		-- (a Highlight is drawn from a plain folder beside the menus, not from inside a ScreenGui)
		local holder = Instance.new("Folder")
		holder.Name = "PotentEpicHideHunt"
		holder.Parent = (gethui and gethui()) or game:GetService("CoreGui")
		local BODY, ITEM = Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 200, 40)
		local function clear(player)
			local mark = marks[player]
			if mark then
				mark.glow:Destroy()
				mark.tag:Destroy()
				marks[player] = nil
			end
		end
		while round.live() do
			local seekers = model:FindFirstChild("Seekers")
			local seeking, isSeeker = false, {}
			for _, entry in ipairs(seekers and seekers:GetChildren() or {}) do
				if entry:IsA("ValueBase") then
					isSeeker[tostring(entry.Value)] = true
				end
			end
			seeking = isSeeker[localPlayer.Name] == true
			local part = root()
			local wanted, shown, items = {}, 0, 0
			if seeking and Config.EmHideHuntEsp and EM.gui and part then
				for _, player in ipairs(playersService:GetPlayers()) do
					local body = player.Character
					local inRound = player:FindFirstChild("inround")
					local human = body and body:FindFirstChildOfClass("Humanoid")
					local base = body and body:FindFirstChild("HumanoidRootPart")
					if player ~= localPlayer and not isSeeker[player.Name] and inRound and inRound.Value and human and human.Health > 0 and base then
						local prop = body:FindFirstChild("Prop")
						local target = prop or body
						local mark = marks[player]
						if not mark then
							local glow = Instance.new("Highlight")
							glow.DepthMode, glow.FillTransparency, glow.OutlineTransparency = Enum.HighlightDepthMode.AlwaysOnTop, 0.55, 0
							glow.Parent = holder
							local tag = Instance.new("BillboardGui")
							tag.AlwaysOnTop, tag.Size, tag.StudsOffsetWorldSpace = true, UDim2.fromOffset(220, 20), Vector3.new(0, 4, 0)
							local text = Instance.new("TextLabel")
							text.BackgroundTransparency, text.Size, text.TextStrokeTransparency = 1, UDim2.fromScale(1, 1), 0.2
							text.Font, text.TextSize = Enum.Font.GothamBold, 13
							text.Parent = tag
							tag.Parent = EM.gui
							mark = { glow = glow, tag = tag, text = text }
							marks[player] = mark
						end
						if mark.target ~= target then
							mark.target = target
							mark.glow.Adornee = target
							if prop then
								seenProps += 1
							end
						end
						local colour = prop and ITEM or BODY
						mark.glow.FillColor, mark.glow.OutlineColor, mark.text.TextColor3 = colour, colour, colour
						mark.tag.Adornee = base
						mark.text.Text = ("%s%s  %d studs"):format(player.DisplayName, prop and " (as an item)" or "", (base.Position - part.Position).Magnitude)
						wanted[player] = true
						shown += 1
						items += prop and 1 or 0
					end
				end
			end
			for player in pairs(marks) do
				if not wanted[player] then
					clear(player)
				end
			end
			most = math.max(most, shown)
			round.detail = seeking and (Config.EmHideHuntEsp and ("seeking: %d hiders marked, %d of them as items"):format(shown, items) or "seeking: marking hiders is off") or "hiding: left to you"
			task.wait(0.15)
		end
		for player in pairs(marks) do
			clear(player)
		end
		holder:Destroy()
		if most > 0 then
			log(("Hide Hunt: as seeker, up to %d hiders marked at once; a hider was seen turned into an item %d times"):format(most, seenProps))
		end
	end
	-- Collection Contention (em-143). USER, after a round of it: "increase my collection range
	-- for that last minigame by 2.5" / "make it a slider set to 2.5 by defauly". The game's own
	-- client code (em-src/rec_CollectionContention_client.lua) picks a toy up when your
	-- HumanoidRootPart touches a part named "Drop" in <minigame>.Drops and then tells the
	-- server itself. So each "Drop" is made bigger on this side by Config.EmCollectReach studs
	-- in every direction (it is drawn by a mesh, so it looks the same and it cannot be bumped
	-- into): the touch, and the game's own message, then happen that much sooner. Nothing is
	-- sent from here and you are not moved. Bombs and the like have other names and are left
	-- alone. Whether the server accepts a toy taken from that far is told by the toy count.
	EM.handlers["Collection Contention"] = function(round)
		local drops = round.model:WaitForChild("Drops", 8)
		if not drops then
			round.detail = "could not find the toys"
			while round.live() do
				task.wait(0.5)
			end
			return
		end
		local original = setmetatable({}, { __mode = "k" })
		local touched, far, seen = 0, 0, setmetatable({}, { __mode = "k" })
		local connection, watched
		while round.live() do
			local reach = math.clamp(tonumber(Config.EmCollectReach) or 0, 0, 12)
			local root = root()
			if root and watched ~= root then
				if connection then
					connection:Disconnect()
				end
				watched = root
				connection = root.Touched:Connect(function(other)
					if other.Name == "Drop" and other.Parent == drops and not seen[other] then
						seen[other] = true
						touched += 1
						local plain = original[other] or other.Size
						local offset = other.CFrame:PointToObjectSpace(root.Position)
						local half = (plain + root.Size) / 2
						if math.abs(offset.X) > half.X + 0.3 or math.abs(offset.Z) > half.Z + 0.3 or math.abs(offset.Y) > half.Y + 0.3 then
							far += 1
						end
					end
				end)
			end
			local grown = 0
			for _, drop in ipairs(drops:GetChildren()) do
				if drop:IsA("BasePart") then
					if drop.Name == "Drop" and reach > 0 then
						if not original[drop] then
							original[drop] = drop.Size
						end
						local want = original[drop] + Vector3.new(reach, reach, reach) * 2
						if (drop.Size - want).Magnitude > 0.05 then
							drop.Size = want
						end
						grown += 1
					elseif original[drop] then
						drop.Size = original[drop]
						original[drop] = nil
					end
				end
			end
			round.detail = reach > 0 and ("%d toys reach %.1f studs further (%d taken, %d of them from beyond a plain touch)"):format(grown, reach, touched, far) or "reach is off"
			task.wait(0.1)
		end
		if connection then
			connection:Disconnect()
		end
		for drop, size in pairs(original) do
			if drop.Parent then
				drop.Size = size
			end
		end
		log(("Collection Contention: reach +%.1f studs, %d toys touched, %d of them from beyond a plain touch"):format(tonumber(Config.EmCollectReach) or 0, touched, far))
	end
	-- Whack-a-Block (em-141). USER, right after a round of it: "add range increase for the last
	-- minigame too. but make it less? make it a separate increase and set it to 5 by default".
	-- The blocks (`bcube`, `rcube`, the gold `bgcube` / `rgcube`, each with a `mined` script) are
	-- whacked by the Stone Hammer's Handle touching them. The reach is given by making that
	-- Handle bigger on this side by Config.EmWhackReach studs in every direction (its look does
	-- not change: the hammer is drawn by a mesh of its own size): a touch between your hammer
	-- and a block is worked out on your side, so every block inside the bigger box is touched for
	-- real as you swing or walk past. You still walk and swing yourself. 0 = hammer as made.
	EM.handlers["Whack-a-Block"] = function(round)
		local original = setmetatable({}, { __mode = "k" })
		local touched, far = 0, 0
		local connection, watched
		local function restore()
			for handle, size in pairs(original) do
				if handle.Parent then
					pcall(function()
						handle.Size = size
					end)
				end
				original[handle] = nil
			end
			if connection then
				connection:Disconnect()
				connection, watched = nil, nil
			end
		end
		while round.live() do
			local reach = math.clamp(tonumber(Config.EmWhackReach) or 0, 0, 20)
			local model = character()
			local weapon = model and model:FindFirstChildOfClass("Tool")
			local handle = weapon and weapon:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") and reach > 0 then
				if not original[handle] then
					original[handle] = handle.Size
				end
				local want = original[handle] + Vector3.new(reach, reach, reach) * 2
				if (handle.Size - want).Magnitude > 0.05 then
					pcall(function()
						handle.Massless = true
						handle.CanCollide = false
						handle.Size = want
					end)
				end
				if watched ~= handle then
					if connection then
						connection:Disconnect()
					end
					watched = handle
					local plain = original[handle]
					connection = handle.Touched:Connect(function(other)
						if other.Name:find("cube", 1, true) then
							touched += 1
							local gap = (other.Position - handle.Position).Magnitude - math.max(other.Size.X, other.Size.Y, other.Size.Z) / 2
							if gap > math.max(plain.X, plain.Y, plain.Z) / 2 + 0.5 then
								far += 1
							end
						end
					end)
				end
				round.detail = ("hammer reaches %d studs further (%d blocks touched, %d of them beyond the hammer itself)"):format(reach, touched, far)
			else
				restore()
				round.detail = reach > 0 and "no hammer in your hand" or "reach is off"
			end
			task.wait(0.2)
		end
		restore()
		log(("Whack-a-Block: reach +%d studs, %d block touches, %d of them from beyond the hammer itself"):format(tonumber(Config.EmWhackReach) or 0, touched, far))
	end
	-- USER 2026-12-13: "does range work for this minigame?" (King of the Hill: it did not,
	-- the round was "left to you"). Same reach as the fist, for whichever gear is held.
	EM.handlers["King of the Hill"] = function(round)
		meleeReach(round, nil)
	end
	EM.handlers["Castle Clash"] = function(round)
		meleeReach(round, "Sword")
	end
	EM.handlers["Solo Swordsman"] = function(round)
		meleeReach(round, "Sword")
	end
	-- em-181. USER 18 Dec 07:57: "make the sword reach apply to brickbattle". Brickbattle's
	-- Sword is the same kind of tool (a Handle that hits what it touches), so with it in your
	-- hand players inside the fist and sword reach are reported as touched. The other
	-- Brickbattle weapons are left as they are.
	EM.handlers["Brickbattle"] = function(round)
		meleeReach(round, "Sword")
	end
	-- Drawing the Line. USER: "make a handler for this. i have to trace the line on the
	-- ground"; em-21..38 traced the WRONG line (USER: "it's not doing it right"): the ropes on
	-- AtchPart are the line you have drawn so far, not the one to copy. From the game's own
	-- client module (in nil, named after the minigame): your lane is Lanes.A<character Ref>;
	-- the pen `E` starts at CFrame2 and each frame sits at CFrame2 * (v5, 0, v7), where v7
	-- runs forward on its own (0.045 a frame at 60 fps) and v5 = clamp(CFrame2.X - Mouse.Hit.X,
	-- -5, 5). Every half stud a point F<i> is dropped on AtchPart at local (v5, 0, -i/2) and
	-- the score compares it with Trace.F<i> (local positions, full marks within 0.07 studs,
	-- none beyond 1.43). So the pointer is put where Mouse.Hit.X = CFrame2.X - Trace.F<i>.X
	-- for the point about to be dropped, and what v5 really came out as corrects the aim.
	-- em-186. USER 22 Dec 02:48: "make handler for this better. have it just use my mouse the
	-- same way fishing frenzy does" (the round: aimed 98.1%, scored 44.5%, 3.66 studs off on
	-- average, 10 at worst, though the pointer was within 0.08 studs of where it was aimed).
	--  * The game is told where the mouse points (Mouse.Hit, the hook Fishing Frenzy uses): exact,
	--    the real pointer stays free, the window need not be in front.
	--  * What was wrong: the lane's middle was taken from the pen, but by the time the handler
	--    looked the pen had already gone up to 5 studs aside after the pointer. AtchPart is the
	--    lane's own zero (every drawn point F<i> is at local (v5, 0, -i/2) on it), so that is used.
	--  * Checked against the drawing itself: each point dropped is compared with what was asked for
	--    and any steady difference is taken out.
	-- Moving the real pointer (only while the Roblox window is in front) remains the fallback.
	EM.handlers["Drawing the Line"] = function(round)
		local direct = EM.hookMouseHit()
		local dotted, asked, fix, dots, dotOff, dotWorst = 0, {}, 0, 0, 0, 0
		local model = round.model
		local lane, pen, drawn, trace, origin
		local total = 0
		local bias, offset = 0, Vector2.zero
		local samples, off, worst = 0, 0, 0
		local hitFix, hitSamples, hitOff, frames, shown = 0, 0, 0, 0, 0
		-- How well to copy it, picked afresh each round between the two settings. (USER: "add
		-- a % i can set for the correctness. make it a random amount within 95-99.9% as the
		-- default".) A point scores full marks within 0.07 studs and nothing beyond 1.43, so
		-- a score of A needs the pen to sit 0.07 + (1 - A) * 1.36 studs off on average. The
		-- pen is swayed about the line like an unsteady hand, and the sway is widened or
		-- narrowed until the average really is that far off.
		local low, high = math.min(Config.EmDrawMin, Config.EmDrawMax), math.max(Config.EmDrawMin, Config.EmDrawMax)
		local accuracy = math.clamp(low + math.random() * (high - low), 0, 100)
		local wantOff = 0.07 + (1 - accuracy / 100) * 1.36
		local sway, phaseA, phaseB = 0, math.random() * 6.28, math.random() * 6.28
		log(("Drawing the Line: aiming for %.1f%% (about %.2f studs off the line)"):format(accuracy, wantOff))
		local function find()
			local lanes = model:FindFirstChild("Lanes")
			local body = character()
			local ref = body and body:FindFirstChild("Ref")
			local number = ref and ref.Value or mine("playernum", 0)
			lane = lanes and lanes:FindFirstChild("A" .. tostring(number))
			pen = lane and lane:FindFirstChild("E")
			drawn = lane and lane:FindFirstChild("AtchPart")
			trace = lane and lane:FindFirstChild("Trace")
			if not (pen and drawn and trace) then
				lane = nil
				return
			end
			for _, child in ipairs(trace:GetChildren()) do
				if child.Name:match("^F%d+$") then
					total += 1
				end
			end
			-- Where the pen started: undo the sideways and forward steps taken so far.
			local count, newest = 0, drawn:FindFirstChild("F")
			for _, child in ipairs(drawn:GetChildren()) do
				local index = tonumber(child.Name:match("^F(%d+)$"))
				if index and index > count then
					count, newest = index, child
				end
			end
			local side = newest and newest:IsA("Attachment") and newest.Position.X or 0
			origin = pen.CFrame * CFrame.new(-side, 0, count * 0.5)
			local fromPen = origin.Position
			origin = CFrame.new(drawn.Position) * origin.Rotation
			dotted = count
			log(("Drawing the Line: the lane's middle is at x %.2f; the pen would have said %.2f (that much off before em-186)"):format(origin.Position.X, fromPen.X))
			log(("Drawing the Line: lane %s, %d points to copy, %d already drawn"):format(lane.Name, total, count))
			-- Which lines there are in the lane and what colour each is, so "the blue line" can be
			-- checked against what is being copied.
			local kinds = {}
			for _, thing in ipairs(lane:GetDescendants()) do
				if thing:IsA("Beam") or thing:IsA("RopeConstraint") or thing:IsA("Trail") then
					local colour = thing:IsA("Beam") and thing.Color.Keypoints[1].Value or thing.Color.Color
					local holder = thing:FindFirstAncestor("Trace") and "Trace" or thing:FindFirstAncestor("AtchPart") and "AtchPart" or thing.Parent.Name
					local key = ("%s %s rgb(%d,%d,%d)"):format(holder, thing.ClassName, colour.R * 255, colour.G * 255, colour.B * 255)
					kinds[key] = (kinds[key] or 0) + 1
				end
			end
			local list = {}
			for key, n in pairs(kinds) do
				table.insert(list, key .. " x" .. n)
			end
			local kids = {}
			for _, child in ipairs(lane:GetChildren()) do
				table.insert(kids, child.Name .. ":" .. child.ClassName)
			end
			log("Drawing the Line: lane holds " .. table.concat(kids, ", ") .. "; lines: " .. (#list > 0 and table.concat(list, "; ") or "none found"))
		end
		---The sideways place the line to copy has at point number `index` (may be fractional).
		local function wanted(index)
			local low = math.clamp(math.floor(index), 1, math.max(total, 1))
			local high = math.min(low + 1, math.max(total, 1))
			local a, b = trace:FindFirstChild("F" .. low), trace:FindFirstChild("F" .. high)
			local function side(point)
				if not point then
					return nil
				elseif point:IsA("Attachment") then
					return point.Position.X
				end
				return origin:PointToObjectSpace(point.Position).X
			end
			local first, second = side(a), side(b)
			if not first then
				return nil
			end
			return first + ((second or first) - first) * math.clamp(index - low, 0, 1)
		end
		local lastStep, speed = nil, 0
		while round.live() do
			if not lane then
				find()
			end
			local camera = workspace.CurrentCamera
			if lane and pen.Parent and camera then
				local place = origin:PointToObjectSpace(pen.Position)
				local step = -place.Z / 0.5
				if lastStep then
					speed = speed * 0.8 + (step - lastStep) * 0.2
				end
				lastStep = step
				-- Aim for the point about to be dropped, a few frames ahead for the pointer's lag.
				local target = wanted(math.floor(step) + 1 + math.max(speed, 0) * 3)
				if direct and step < total + 1 then
					-- The points dropped since the last look, against the line and against what was asked.
					while true do
						local dot = drawn:FindFirstChild("F" .. (dotted + 1))
						local line = wanted(dotted + 1)
						if not dot or not dot:IsA("Attachment") or not line then
							break
						end
						dotted += 1
						local gap = math.abs(dot.Position.X - line)
						dots += 1
						dotOff += gap
						dotWorst = math.max(dotWorst, gap)
						if asked.at and dots > 1 then
							fix = math.clamp(fix + (asked.at - dot.Position.X) * 0.25, -6, 6)
						end
						sway = math.clamp(sway + (wantOff - dotOff / dots) * 0.04, 0, 1.2)
					end
					local ahead = wanted(math.max(step, 0) + math.clamp(speed, 0, 1))
					if ahead then
						ahead = math.clamp(ahead + sway * (0.7 * math.sin(step * 0.55 + phaseA) + 0.5 * math.sin(step * 1.37 + phaseB)), -5, 5)
						asked.at = ahead
						EM.shipAim = Vector3.new(origin.Position.X - ahead - fix, trace.Position.Y, pen.Position.Z + 7)
					end
					round.detail = ("point %d of %d, aiming for %.1f%%, %.2f studs off on average"):format(dotted, total, accuracy, dots > 0 and dotOff / dots or 0)
				elseif target and step < total + 1 then
					local miss = target - place.X
					if step > 0.2 then
						samples += 1
						off += math.abs(miss)
						worst = math.max(worst, math.abs(miss))
						-- Widen the sway while the average is closer than wanted, narrow it when further.
						sway = math.clamp(sway + (wantOff - off / samples) * 0.04, 0, 1.2)
					end
					-- (Steer for the swayed line; the score above is against the true one.)
					target += sway * (0.7 * math.sin(step * 0.55 + phaseA) + 0.5 * math.sin(step * 1.37 + phaseB))
					miss = target - place.X
					if mousemoveabs and (not isrbxactive or isrbxactive()) then
						bias = math.clamp(bias + miss * 0.12, -4, 4)
						-- Mouse.Hit.X must be origin.X - v5. A spot on the ground, clear of the pen.
						-- em-77. USER: "it's still not doing the tracing right. it's supposed to trace the
						-- blue line" (the log of that round: 2.10 studs off on average, 6.8 at worst,
						-- score 48.2% when 99% was asked for). The pen goes where the game's own
						-- Mouse.Hit.X says, and I was only assuming the pointer landed on the spot I
						-- aimed at: one spot 7 studs ahead of the pen, whether or not that spot was on
						-- screen or had something standing in front of it. Now (1) a spot on screen is
						-- looked for along the lane, and (2) what Mouse.Hit.X really came out as is
						-- read back each frame and the aim is corrected by the difference.
						local wantX = origin.Position.X - math.clamp(target + bias, -5.5, 5.5)
						local view = camera.ViewportSize
						local point, found
						for _, ahead in ipairs({ 7, 12, 4, 18, 1, 25, -3 }) do
							local spot, onScreen = camera:WorldToViewportPoint(Vector3.new(wantX + hitFix, trace.Position.Y, pen.Position.Z + ahead))
							if onScreen and spot.X > 20 and spot.Y > 60 and spot.X < view.X - 20 and spot.Y < view.Y - 20 then
								point, found = spot, true
								break
							end
						end
						frames += 1
						if found then
							shown += 1
							local want = Vector2.new(point.X, point.Y)
							mousemoveabs(want.X + offset.X, want.Y + offset.Y)
							runService.Heartbeat:Wait()
							-- (Where the pointer really ended up tells how this executor counts the top bar.)
							local got = userInputService:GetMouseLocation()
							local slip = want - got
							if slip.Magnitude > 2 and slip.Magnitude < 120 then
								offset += slip
							end
							-- Where the game says the pointer is on the ground, against where I wanted it.
							local okHit, hitX = pcall(function()
								return localPlayer:GetMouse().Hit.X
							end)
							if okHit and hitX then
								local wrong = hitX - wantX
								if math.abs(wrong) < 40 then
									hitFix = math.clamp(hitFix - wrong * 0.45, -12, 12)
									hitSamples += 1
									hitOff += math.abs(wrong)
								end
							end
						end
						round.detail = ("point %d of %d, aiming for %.1f%%, %.2f studs off on average"):format(math.clamp(math.floor(step), 0, total), total, accuracy, samples > 0 and off / samples or 0)
					else
						round.detail = "click the Roblox window: the mouse is only moved while it is in front"
					end
				end
			end
			runService.Heartbeat:Wait()
		end
		if direct then
			EM.shipAim = nil
		end
		local screen = lane and lane:FindFirstChild("Parts") and lane.Parts:FindFirstChild("Screen")
		local label = screen and screen:FindFirstChildWhichIsA("TextLabel", true)
		if direct then
			local shownScore = screen and screen:FindFirstChildWhichIsA("TextLabel", true)
			log(("Drawing the Line: told the game where the mouse is; aimed for %.1f%%, %d points dropped, %.3f studs off the line on average (wanted %.2f), %.2f at worst, steady difference taken out %.2f, score %s"):format(accuracy, dots, dots > 0 and dotOff / dots or 0, wantOff, dotWorst, fix, shownScore and shownScore.Text or "?"))
		end
		if samples > 0 then
			log(("Drawing the Line: aimed for %.1f%%; on average %.2f studs off the line to copy (wanted %.2f), at worst %.1f, score %s"):format(accuracy, off / samples, wantOff, worst, label and label.Text or "?"))
			log(("Drawing the Line: a spot to point at was on screen %d%% of the time; the game put the pointer %.2f studs from where I aimed on average; lane faces %s"):format(frames > 0 and shown / frames * 100 or 0, hitSamples > 0 and hitOff / hitSamples or -1, origin and tostring(origin.LookVector) or "?"))
		end
	end

	-- Cube Factory (team). USER: "click the squares to make the inner color the same as the
	-- outer color". Your control panel is the rpartspawner / bpartspawner model whose `num` is
	-- your playernum: four squares button1..4, each a part with a ClickDetector (the inner
	-- colour, red or green) and a `glow` child (the outer colour). A click flips the inner
	-- one; all four matching makes a cube and deals a new code. Clicks the ones that differ,
	-- one at a time, waiting for each to flip.
	EM.handlers["Cube Factory"] = function(round)
		local model = round.model
		local clicks, codes, wasDone = 0, 0, false
		local boxes, fresh, nextClick, gap = 0, true, 0, 0
		local function panel()
			local number = mine("playernum", 0)
			for _, child in ipairs(model:GetChildren()) do
				local num = child:FindFirstChild("num")
				if num and num.Value == number and child:FindFirstChild("button1") then
					return child
				end
			end
			return nil
		end
		while round.live() do
			local mineIs = panel()
			local done = mineIs ~= nil
			-- USER (em-81): "add a delay per box made and a limit/max boxes for me to make. delay
			-- per box is 0.5 seconds and max is 75 by default." (em-81): "don't wait 0.5 seconds
			-- after each. just take 0.5 seconds to make the box." So the clicks a code needs are
			-- spread evenly over that time, the last one landing at the end of it.
			local limit = Config.EmCubeMax or 75
			local wrong = 0
			if mineIs then
				for index = 1, 4 do
					local button = mineIs:FindFirstChild("button" .. index)
					local glow = button and button:FindFirstChild("glow")
					if button and glow and button.BrickColor ~= glow.BrickColor then
						wrong += 1
					end
				end
			end
			round.detail = boxes >= limit and ("made %d boxes, the most you set; stopped"):format(boxes) or ("%d of %d boxes made"):format(boxes, limit)
			if fresh and wrong > 0 then
				fresh = false
				gap = (Config.EmCubeDelay or 0.5) / wrong
				nextClick = os.clock() + gap
			end
			if mineIs and fireclickdetector and boxes < limit and not fresh and os.clock() >= nextClick then
				for index = 1, 4 do
					local button = mineIs:FindFirstChild("button" .. index)
					local glow = button and button:FindFirstChild("glow")
					local detector = button and button:FindFirstChildOfClass("ClickDetector")
					if button and glow and detector and button.BrickColor ~= glow.BrickColor then
						done = false
						local before = button.BrickColor
						pcall(fireclickdetector, detector)
						clicks += 1
						-- Wait for the flip (or for a new code) before touching anything else.
						local deadline = os.clock() + 0.5
						while os.clock() < deadline and button.BrickColor == before and round.live() do
							task.wait(0.03)
						end
						-- The last square that differed: that click made a box.
						nextClick += gap
						if wrong == 1 then
							boxes += 1
							fresh = true
						end
						break
					end
				end
			end
			if done and not wasDone then
				codes += 1
			end
			wasDone = done
			task.wait(done and 0.03 or 0.06)
		end
		log(("Cube Factory: %d clicks, %d boxes made (limit %d, %.2fs a box)"):format(clicks, boxes, Config.EmCubeMax or 75, Config.EmCubeDelay or 0.5))
	end

	-- Stallion Stampede. USER: "clicking whips the horse. don't let the meter go to max or the
	-- horse stops. go for the power ups. jump over the hurdles" and "it moves forward on its
	-- own. i only steer left and right". From the game's own LocalControlScript:
	--  * the horse runs the track by itself at 60 * (1 + whip + boost). A click sets whip to 1,
	--    fading to 0 over 3 s, and adds 0.275 to the meter; one click per 0.8 s. The meter
	--    drains 0.1 a second (not during those 0.8 s). At 1 the horse stops for 2.5 s.
	--  * the meter is the width of HorseGui.WhipBar.bar. So: click whenever it is at 0.69 or
	--    less (0.69 + 0.275 stays under 1), which is also as often as it can be kept up.
	--  * you sit in a lane, 0.1 to 0.9 across the 80-stud track, moved by left/right at one
	--    track width a second. Power-ups (model.powerups: `on`, `power` = boost for +100%
	--    speed over 6 s, or happy for an empty meter) are picked up by running through them.
	--  * hurdles are the parts named "hurdle" (the full width of the track, 7 studs high);
	--    the horse jumps when the game's Jump is asked for while it is on the ground.
	EM.handlers["Stallion Stampede"] = function(round)
		local model = round.model
		local whips, jumps, taken, lastWhip, lastJump = 0, 0, 0, 0, 0
		local wasOn = {}
		local restWhip = false
		-- em-91. USER: "i missed a power up last minigame" (the log only had "6 power-ups": it
		-- could not say which was missed or why). Every power-up that goes by still switched
		-- on is now written down with what the horse was doing: how far across it was from
		-- the power-up, whether that one was being steered for, the speed, whether the horse
		-- was in the air over a hurdle, and how much warning there was.
		local watch, missed = {}, 0
		local steerFlip, steerWrong, steerFlips, steerIntent, steerHave, steerAt = 1, 0, 0, nil, 0, 0
		local function horse()
			local control = localPlayer.PlayerGui:FindFirstChild("LocalControlScript")
			local value = control and control:FindFirstChild("Horse")
			return value and value.Value, control
		end
		---The game's own click handler, so no real mouse click is needed (a real one lands
		---wherever the pointer happens to be).
		local function whip(control)
			if getconnections then
				for _, fn in ipairs(Move.listeners(userInputService.InputBegan)) do
					local ok, owner = pcall(function()
						return fn and getfenv(fn).script
					end)
					if ok and owner == control then
						task.spawn(fn, { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown, UserInputState = Enum.UserInputState.Begin }, false)
						return true
					end
				end
			end
			if mouse1click and isrbxactive and isrbxactive() then
				mouse1click()
				return true
			end
			return false
		end
		local function across(node, position)
			local offset = node.CFrame:PointToObjectSpace(position)
			return (offset.Z + node.Size.Z / 2) / node.Size.Z
		end
		local function nodeAt(position)
			local nodes = model:FindFirstChild("track") and model.track:FindFirstChild("nodes")
			local best, bestGap
			for _, node in ipairs(nodes and nodes:GetChildren() or {}) do
				if node:IsA("BasePart") then
					local offset = node.CFrame:PointToObjectSpace(position)
					local half = node.Size / 2
					local gap = Vector3.new(math.max(math.abs(offset.X) - half.X, 0), 0, math.max(math.abs(offset.Z) - half.Z, 0)).Magnitude
					if not bestGap or gap < bestGap then
						best, bestGap = node, gap
					end
				end
			end
			return best
		end
		while round.live() do
			local mount, control = horse()
			local rider = humanoid()
			local body = mount and mount:FindFirstChild("HumanoidRootPart")
			local horseoid = mount and mount:FindFirstChild("Horseoid")
			local started = model:FindFirstChild("started")
			if body and horseoid and rider and control and started and started.Value then
				local now = os.clock()
				local velocity = flat(body.AssemblyLinearVelocity)
				local speed = velocity.Magnitude
				-- 1. The whip.
				local gui = localPlayer.PlayerGui:FindFirstChild("HorseGui")
				local bar = gui and gui:FindFirstChild("WhipBar") and gui.WhipBar:FindFirstChild("bar")
				local meter = bar and bar.Size.X.Scale or 1
				if meter <= 0.69 and now - lastWhip > 0.9 and speed > 5 and not restWhip then
					if whip(control) then
						lastWhip = now
						whips += 1
					end
				end
				-- 2. Hurdles: be at the top of the jump as the horse reaches one.
				if speed > 10 and now - lastJump > 0.6 then
					local rise = horseoid.UseJumpPower and horseoid.JumpPower / workspace.Gravity or math.sqrt(2 * horseoid.JumpHeight / workspace.Gravity)
					local heading = velocity.Unit
					for _, part in ipairs(model:GetDescendants()) do
						if part.Name == "hurdle" and part:IsA("BasePart") then
							local to = flat(part.Position - body.Position)
							local ahead = to:Dot(heading)
							-- (Its thin side faces along the track; it spans the width.)
							local face = flat(part.CFrame.LookVector)
							local gap = math.abs(to:Dot(face))
							local side = (to - face * to:Dot(face)).Magnitude
							if ahead > 0 and side < part.Size.X / 2 + 2 and gap < speed * rise + 4 and gap > 2 then
								local params = RaycastParams.new()
								params.FilterType = Enum.RaycastFilterType.Exclude
								params.FilterDescendantsInstances = { mount, character() }
								local ground = workspace:Raycast(body.Position, Vector3.new(0, -5, 0), params)
								local horseState = horseoid:GetState()
								if ground and ground.Instance.CanCollide and horseState ~= Enum.HumanoidStateType.Jumping and horseState ~= Enum.HumanoidStateType.Freefall then
									horseoid:ChangeState(Enum.HumanoidStateType.Jumping)
									lastJump = now
									jumps += 1
								end
								break
							end
						end
					end
				end
				-- 3. Power-ups. em-46, USER: "horse one missed a smiley face power up because of
				-- the speed power up before it. account for the speed when aiming for
				-- powerups." It used to line up on the nearest one and only look at the next
				-- after passing it; a boost roughly doubles the speed, so the next arrived
				-- before the horse could cross (it moves one track width a second). Now each
				-- one ahead is judged by the time there is to reach its lane; the horse runs
				-- through the nearest on the side the following one is on, using the speed it
				-- will have after a boost; and when a crossing is tight the whip is rested so
				-- the horse slows and makes it. Every power-up is gone for, none is skipped.
				local steer
				restWhip = false
				local powerups = model:FindFirstChild("powerups")
				if powerups and speed > 10 then
					local heading = velocity.Unit
					local here = nodeAt(body.Position)
					local have = here and across(here, body.Position)
					local ahead = {}
					for _, power in ipairs(powerups:GetChildren()) do
						local on = power:FindFirstChild("on")
						if on and power:IsA("BasePart") then
							if wasOn[power] and not on.Value and (power.Position - body.Position).Magnitude < 60 then
								taken += 1
							end
							wasOn[power] = on.Value
							local seen = watch[power]
							if seen and not on.Value then
								watch[power] = nil
							elseif seen and on.Value and here then
								local to = flat(power.Position - body.Position)
								if not seen.passedAt and to.Magnitude < 45 and to:Dot(heading) < 0 then
									-- Just gone by, still on. (Checked again shortly: the game may be slow to switch it off.)
									seen.passedAt = now
									seen.haveAtPass = have
									seen.speedAtPass = speed
									seen.air = horseoid.FloorMaterial == Enum.Material.Air
									seen.sinceJump = now - lastJump
									seen.height = body.Position.Y - power.Position.Y
								elseif seen.passedAt and now - seen.passedAt > 0.5 then
									missed += 1
									log(("Stallion Stampede: MISSED a %s power-up: it was at %.2f across, the horse passed at %.2f (reach %.2f); %s; speed %d; %s (%.1fs after a jump, %.1f studs above it); first seen %d studs ahead; whip %s"):format(
										seen.kind ~= "" and seen.kind or "?", seen.lane, seen.haveAtPass or -1, seen.slack,
										seen.targeted and "it was being steered for" .. (seen.wantAtPass and (" (aiming at %.2f)"):format(seen.wantAtPass) or "") or (seen.skipped and "judged out of reach and skipped" or "never the one being steered for"),
										seen.speedAtPass or 0, seen.air and "in the air" or "on the ground", seen.sinceJump or -1, seen.height or 0, seen.firstGap or -1, seen.rested and "was rested for it" or "not rested"))
									watch[power] = nil
								end
							end
							if on.Value and here then
								local to = flat(power.Position - body.Position)
								local gap = to.Magnitude
								if gap < 420 and gap > 6 and to.Unit:Dot(heading) > 0.5 then
									local node = nodeAt(power.Position)
									if node then
										local kind = power:FindFirstChild("power")
										table.insert(ahead, {
											power = power,
											gap = gap,
											lane = math.clamp(across(node, power.Position), 0.1, 0.9),
											kind = kind and tostring(kind.Value) or "",
											-- How far off its middle the horse can pass and still take it.
											slack = (math.max(power.Size.X, power.Size.Z) / 2 + 1.5) / node.Size.Z * 0.7,
										})
									end
								end
							end
						end
					end
					table.sort(ahead, function(a, b)
						return a.gap < b.gap
					end)
					for _, item in ipairs(ahead) do
						local seen = watch[item.power]
						if not seen then
							seen = { firstGap = item.gap }
							watch[item.power] = seen
						end
						if not seen.passedAt then
							seen.lane, seen.slack, seen.kind = item.lane, item.slack, item.kind
						end
					end
					local function reachable(item, fromLane, seconds)
						return math.abs(item.lane - fromLane) <= seconds * 0.95 + item.slack
					end
					local first, second
					local tight = false
					for index, item in ipairs(ahead) do
						-- (Judged at the unwhipped speed: resting the whip can still get there.)
						if reachable(item, have, item.gap / math.min(speed, 60)) then
							first, second = item, ahead[index + 1]
							break
						end
						watch[item.power].skipped = true
					end
					if first then
						local want = first.lane
						if second then
							-- (Unboosted, the horse tops out at 120; a boost adds another 60.)
							local after = (first.kind == "boost" and speed <= 125) and speed + 60 or speed
							local between = (second.gap - first.gap) / after
							-- USER: "it should still go for every power up ... essentially make
							-- sure every power up is collected." Neither is given up. When the
							-- crossing to the second is tight at this speed, the whip is rested
							-- (the horse falls back towards 60 studs a second, which doubles the
							-- time to cross) until it is through.
							-- em-169. USER: "it missed grabbing two power ups." That round's log: three
							-- missed, each "being steered for" from over 400 studs out, and each
							-- passed 0.10 to 0.15 to one side of its middle (0.54 passed at 0.44,
							-- 0.52 at 0.62, 0.23 at 0.38). That is this line's doing: it ran the
							-- horse through the first one at the very EDGE of what was guessed to
							-- be its reach, on the side of the next one, to save crossing later;
							-- the guess (0.07) is too generous and any drift put it outside. The
							-- first one is now taken through its middle: only a sliver (0.02) of
							-- lean towards the next while it is still far off, and none at all in
							-- the last 0.45 s. Whether the next can still be reached is judged from
							-- the middle too, with only half the guessed reach counted on.
							tight = math.abs(second.lane - first.lane) > between * 0.8 + (first.slack + second.slack) * 0.5
							local lean = first.gap / math.max(speed, 1) > 0.45 and 0.02 or 0
							want = math.clamp(second.lane, first.lane - lean, first.lane + lean)
						end
						if math.abs(first.lane - have) > first.gap / speed * 0.8 + first.slack * 0.5 then
							tight = true
						end
						restWhip = tight
						watch[first.power].targeted = true
						watch[first.power].wantAtPass = want
						if tight then
							watch[first.power].rested = true
						end
						round.detail = ("going for %s in %d studs%s"):format(first.kind ~= "" and first.kind or "a power-up", first.gap, second and (", then " .. (second.kind ~= "" and second.kind or "the next")) or "")
						if math.abs(want - have) > 0.012 then
							-- More "across" is the node's +Z; the game reads left/right off the
							-- camera, so push along the camera's right when that points the same way.
							local right = flat(workspace.CurrentCamera.CFrame.RightVector)
							local positive = flat(here.CFrame:VectorToWorldSpace(Vector3.zAxis))
							-- em-105. The log of a round with 3 of 6 power-ups missed: each was "being
							-- steered for" from over 300 studs out, and the horse went by pinned to
							-- the far edge (0.91 across for one at 0.41). So on some stretches this
							-- reading of left and right is backwards. It now checks itself: if the
							-- horse has moved the wrong way across the track for two looks running
							-- while being steered, the direction is turned round.
							local intent = want > have and 1 or -1
							if steerIntent and now - steerAt >= 0.2 then
								local moved = have - steerHave
								if math.abs(moved) > 0.015 then
									if (moved > 0) ~= (steerIntent > 0) then
										steerWrong += 1
									else
										steerWrong = 0
									end
									if steerWrong >= 2 then
										steerFlip = -steerFlip
										steerWrong = 0
										steerFlips += 1
									end
								end
								steerIntent = nil
							end
							if not steerIntent then
								steerIntent, steerHave, steerAt = intent, have, now
							end
							local sign = intent * (right:Dot(positive) >= 0 and 1 or -1) * steerFlip
							steer = right.Unit * sign
						else
							steerIntent = nil
						end
					end
				end
				Move.steer(steer)
			else
				Move.steer(nil)
			end
			task.wait(0.03)
		end
		Move.steer(nil)
		local laps = character() and character():FindFirstChild("lap")
		log(("Stallion Stampede: %d whips, %d hurdle jumps, %d power-ups taken, %d missed, lap %s; steering direction turned round %d times"):format(whips, jumps, taken, missed, tostring(laps and laps.Value), steerFlips))
	end

	-- Minefield March. USER: "see if you can see the mines before they're stepped on. if you
	-- can esp them". You can: every mine is in the model from the start, map.mines.mine.main
	-- (an 8 x 6 x 6 touch part), invisible until someone sets it off. Each hidden one gets a
	-- red slab on the ground that shows through everything; one that has gone off loses it.
	-- You walk the field yourself.
	EM.handlers["Minefield March"] = function(round)
		local model = round.model
		local holder = Instance.new("Folder")
		holder.Name = "EpicMinigamesMines"
		holder.Parent = EM.gui
		-- em-83. USER: "make the esp for mines better." The slab was drawn in the mine's own
		-- axes, and `main` is a cylinder lying on its side (8 long, 6 across, turned so the 8 is
		-- upright): every mark came out as a thin upright sheet instead of lying on the ground.
		-- Now each hidden mine gets, in the world's axes: a solid red disc on the ground the
		-- size of the mine, a fainter disc 2 studs wider (where your feet must not go), and a
		-- thin post over it so it is seen from far away. All show through everything.
		local boxes = {}
		local most = 0
		local RED = Color3.fromRGB(255, 30, 30)
		local function disc(main, ground, radius, height, lift, transparency, order)
			local mark = Instance.new("CylinderHandleAdornment")
			mark.Adornee = main
			mark.Radius, mark.Height = radius, height
			-- (The adornment's cylinder runs along its Z: stood upright in the world here.)
			mark.CFrame = main.CFrame:ToObjectSpace(CFrame.new(ground + Vector3.new(0, lift, 0)) * CFrame.Angles(math.rad(90), 0, 0))
			mark.Color3 = RED
			mark.Transparency = transparency
			mark.AlwaysOnTop = true
			mark.ZIndex = order
			mark.Parent = holder
			return mark
		end
		while round.live() do
			local map = model:FindFirstChild("map")
			local mines = map and map:FindFirstChild("mines")
			local part = root()
			local hidden, nearest = 0, math.huge
			for _, mine in ipairs(mines and mines:GetChildren() or {}) do
				local main = mine:FindFirstChild("main")
				if main and main:IsA("BasePart") then
					local live = main.Transparency > 0.5
					if live then
						hidden += 1
						if part then
							nearest = math.min(nearest, flat(main.Position - part.Position).Magnitude)
						end
					end
					if live and not boxes[main] then
						local frame, size = main.CFrame, main.Size
						-- How tall and how wide it really stands, whichever way it is turned.
						local tall = math.abs(frame.RightVector.Y) * size.X + math.abs(frame.UpVector.Y) * size.Y + math.abs(frame.LookVector.Y) * size.Z
						local wide = math.max(
							math.abs(frame.RightVector.X) * size.X + math.abs(frame.UpVector.X) * size.Y + math.abs(frame.LookVector.X) * size.Z,
							math.abs(frame.RightVector.Z) * size.X + math.abs(frame.UpVector.Z) * size.Y + math.abs(frame.LookVector.Z) * size.Z
						)
						local ground = main.Position - Vector3.new(0, tall / 2, 0)
						boxes[main] = {
							disc(main, ground, wide / 2, 0.5, 0.35, 0.15, 6),
							disc(main, ground, wide / 2 + 2, 0.2, 0.2, 0.7, 5),
							disc(main, ground, 0.3, 12, 6, 0.45, 5),
						}
					elseif not live and boxes[main] then
						for _, mark in ipairs(boxes[main]) do
							mark:Destroy()
						end
						boxes[main] = nil
					end
				end
			end
			for main, marks in pairs(boxes) do
				if not main.Parent then
					for _, mark in ipairs(marks) do
						mark:Destroy()
					end
					boxes[main] = nil
				end
			end
			most = math.max(most, hidden)
			round.detail = hidden .. " mines still hidden" .. (nearest < math.huge and (", nearest %d studs"):format(nearest) or "")
			task.wait(0.25)
		end
		holder:Destroy()
		log(("Minefield March: %d hidden mines were marked"):format(most))
	end

	-- Pivot Paintings. USER: "check if you can see pivot paintings. make a handler. you have to
	-- click the images and they rotate. align them all to make the full image. add a time for
	-- this so i can set how long it takes the handler to finish it". It can be seen: your
	-- painting is model.Areas.<playernum>.D1.Tiles, fifteen parts each with a `rotations`
	-- number that counts its quarter turns; a tile is upright when that is a multiple of 4.
	-- A click in the game is rotateTile:FireServer(tile, you) plus turning the tile a quarter
	-- on your own screen (the server does not send your own turn back to you). The handler
	-- does the same, tile by tile, re-reading the number after every click, and spreads the
	-- clicks evenly over Config.EmPaintSeconds.
	EM.handlers["Pivot Paintings"] = function(round)
		local model = round.model
		local remote = model:WaitForChild("rotateTile", 5)
		local clicks, startedAt, planned, gap = 0, nil, 0, 0.3
		local function tiles()
			local areas = model:FindFirstChild("Areas")
			local area = areas and areas:FindFirstChild(tostring(mine("playernum", 0)))
			local folder = area and area:FindFirstChild("Tiles", true)
			local list = {}
			for _, tile in ipairs(folder and folder:GetChildren() or {}) do
				local turns = tile:FindFirstChild("rotations")
				if tile:IsA("BasePart") and turns then
					table.insert(list, { tile = tile, turns = turns, order = tonumber(tile.Name) or 0 })
				end
			end
			table.sort(list, function(a, b)
				return a.order < b.order
			end)
			return list
		end
		local function owing(entry)
			return (4 - entry.turns.Value % 4) % 4
		end
		local finished = false
		while round.live() and remote do
			local list = tiles()
			local total = 0
			for _, entry in ipairs(list) do
				total += owing(entry)
			end
			if #list > 0 and total > 0 then
				finished = false
				if not startedAt then
					-- The whole job, spread over the time the user chose.
					startedAt, planned = os.clock(), total
					gap = math.max((tonumber(Config.EmPaintSeconds) or 10) / total, 0.05)
					log(("Pivot Paintings: %d tiles, %d quarter turns to make, one every %.2fs"):format(#list, total, gap))
				end
				for _, entry in ipairs(list) do
					if owing(entry) > 0 then
						local before = entry.turns.Value
						local tile = entry.tile
						tile.CFrame = tile.CFrame * CFrame.Angles(0, 0, math.pi / 2)
						remote:FireServer(tile, localPlayer)
						clicks += 1
						-- Wait for the server's count to move, and for the next click's turn.
						local sent = os.clock()
						while round.live() and (os.clock() - sent < gap or (entry.turns.Value == before and os.clock() - sent < 0.8)) do
							task.wait(0.03)
						end
						break
					end
				end
			else
				if #list > 0 and startedAt and not finished then
					finished = true
					log(("Pivot Paintings: all upright after %.1fs and %d clicks (%d were planned)"):format(os.clock() - startedAt, clicks, planned))
				end
				task.wait(0.2)
			end
		end
	end

	-- Crag Clamber. USER: "make a handler for this. click the key on the next stone". You climb
	-- your own cliff (Character.Ref -> Cliff<n>), stone C1, C2, ... each showing a key. The
	-- whole thing runs on your side: the game's script picks the keys itself and puts a
	-- picture of each on its stone (SGui.Icon.Image), so the picture tells the key:
	-- W/D/A/S on odd stones, the arrow keys on even ones. The stone to press next is the one
	-- with the lighter Aura. A right key climbs one stone, a wrong one drops one, and either
	-- way the game takes no key for half a second. Presses the key through the game's own
	-- key listener (found by the "WASD" it mentions); a real key press only as a fallback,
	-- which needs the Roblox window in front.
	EM.handlers["Crag Clamber"] = function(round)
		local model = round.model
		local KEYS = {
			["2547314300"] = Enum.KeyCode.W, ["2547324078"] = Enum.KeyCode.D, ["2547323665"] = Enum.KeyCode.A, ["2547323874"] = Enum.KeyCode.S,
			["2547266411"] = Enum.KeyCode.Up, ["2547286053"] = Enum.KeyCode.Left, ["2547284959"] = Enum.KeyCode.Down, ["2547285716"] = Enum.KeyCode.Right,
		}
		local VIRTUAL = { W = 0x57, A = 0x41, S = 0x53, D = 0x44, Up = 0x26, Left = 0x25, Down = 0x28, Right = 0x27 }
		local presses, highest, lastPress, unknown = 0, 0, 0, 0
		local listener
		local function press(key)
			if not listener and getconnections and debug and debug.getconstants then
				for _, fn in ipairs(Move.listeners(userInputService.InputBegan)) do
					local ok, constants = pcall(debug.getconstants, fn)
					if ok and type(constants) == "table" and table.find(constants, "WASD") and table.find(constants, "^<v>") then
						listener = fn
						break
					end
				end
			end
			if listener then
				task.spawn(listener, { KeyCode = key, UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }, false)
				return true
			end
			-- (em-51, USER: "it clicks the wasd keys but not he up down left right ones":
			-- keypress() does not get the arrow keys through. Move.key sends a real key
			-- event instead, any key, window in front or not.)
			return Move.key(key)
		end
		while round.live() do
			local reference = character() and character():FindFirstChild("Ref")
			local cliff = reference and reference.Value
			local stones = cliff and cliff:FindFirstChild("Stones")
			local running = model:FindFirstChild("running")
			if stones and (not running or running.Value) and os.clock() - lastPress > 0.56 then
				-- The next stone: the lighter Aura (the others are near black).
				local nextStone, number
				for _, stone in ipairs(stones:GetChildren()) do
					local aura = stone:FindFirstChild("Aura")
					local index = tonumber(stone.Name:match("%d+"))
					if aura and index and aura.Color.R > 0.15 and aura.Color.R < 0.3 and (not number or index < number) then
						nextStone, number = stone, index
					end
				end
				local icon = nextStone and nextStone:FindFirstChild("Icon", true)
				local id = icon and tostring(icon.Image):match("%d+$")
				local key = id and KEYS[id]
				if key then
					if press(key) then
						presses += 1
						lastPress = os.clock()
						highest = math.max(highest, number)
						round.detail = ("stone %d of %d"):format(number, #stones:GetChildren())
					end
				elseif nextStone then
					unknown += 1
				end
			end
			task.wait(0.03)
		end
		log(("Crag Clamber: %d keys pressed, reached stone %d%s%s"):format(presses, highest, listener and "" or ", by real key presses", unknown > 20 and ", a stone's picture was not one I know" or ""))
	end

	-- Bullet Evasion. USER: "for this one stand in a spot the bullets aren't going to hit."
	-- Everyone stands on a platform in the middle (about 55 studs across); turrets circling it
	-- fire rows of bullets (`bullets` holds the live ones: 6x8x6 parts with a TouchInterest, at
	-- `bulletspeed` studs a second, too tall to jump) straight across it, and a touch is out.
	-- Every tick each bullet's line is worked out from how it has moved, every standable spot on
	-- the platform is rated by how near any bullet will come to it from the moment you could be
	-- standing there, and you walk to the best one, keeping to a spot that is still good.
	EM.handlers["Bullet Evasion"] = function(round)
		local model = round.model
		local STEP, HORIZON, HIT = 3, 6, 5.2
		local tracks = setmetatable({}, { __mode = "k" })
		local cells, target
		local moves, nearest = 0, math.huge
		local function centre()
			local rings = model:FindFirstChild("bulletrings")
			local middle = rings and rings:FindFirstChild("middle", true)
			return middle and middle:IsA("BasePart") and middle.Position or nil
		end
		---The ground that can be stood on: a grid over the platform you are on, edges left out.
		local function survey(part)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local ignore = { localPlayer.Character }
			for _, name in ipairs({ "bullets", "bulletrings" }) do
				local found = model:FindFirstChild(name)
				if found then
					table.insert(ignore, found)
				end
			end
			for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
				if player.Character then
					table.insert(ignore, player.Character)
				end
			end
			params.FilterDescendantsInstances = ignore
			local feet = part.Position.Y - 3
			-- em-76. USER: "it just walked into a rocket ... and just walked into another", on
			-- the Stronghold map, where the log shows only 10 spots were found to stand on: the
			-- floor there is not one flat slab at foot height, and the test for "ground" threw
			-- nearly all of it away. With ten spots there is nowhere good to go and it walked
			-- through the fire to reach the least bad one. The test is looser now (ground within
			-- 4 studs of my feet), and looser again if that still finds few.
			local function ground(x, z, slack)
				local hit = workspace:Raycast(Vector3.new(x, feet + 8, z), Vector3.new(0, -16, 0), params)
				return hit ~= nil and hit.Instance.CanCollide and math.abs(hit.Position.Y - feet) < slack
			end
			local middle = centre() or part.Position
			local list = {}
			for _, try in ipairs({ { slack = 2, edge = 2.5 }, { slack = 4, edge = 2 }, { slack = 6, edge = 0 } }) do
				list = {}
				for dx = -48, 48, STEP do
					for dz = -48, 48, STEP do
						local x, z = middle.X + dx, middle.Z + dz
						local edge, slack = try.edge, try.slack
						if ground(x, z, slack) and (edge == 0 or (ground(x + edge, z, slack) and ground(x - edge, z, slack) and ground(x, z + edge, slack) and ground(x, z - edge, slack))) then
							table.insert(list, Vector3.new(x, part.Position.Y, z))
						end
					end
				end
				if #list >= 60 then
					break
				end
			end
			return list
		end
		while round.live() do
			local part = root()
			local human = humanoid()
			local live = model:FindFirstChild("bullets")
			if part and human and mine("inround") ~= false then
				if not cells or #cells == 0 then
					cells = survey(part)
					if #cells > 0 then
						log(("Bullet Evasion: %d spots to stand on"):format(#cells))
					end
				end
				-- Where every bullet is and where it is going.
				local now = os.clock()
				local speed = tonumber(val("bulletspeed")) or (model:FindFirstChild("bulletspeed") and model.bulletspeed.Value) or 24
				local middle = centre() or part.Position
				local bullets = {}
				for _, thing in ipairs(live and live:GetChildren() or {}) do
					-- A bullet may be a part or (rockets) a model.
					local bullet = thing:IsA("BasePart") and thing or (thing:IsA("Model") and (thing.PrimaryPart or thing:FindFirstChildWhichIsA("BasePart", true))) or nil
					if bullet then
						local position = bullet.Position
						local track = tracks[bullet]
						local velocity = flat(bullet.AssemblyLinearVelocity)
						if velocity.Magnitude < 1 then
							velocity = nil
						end
						if not track then
							track = { position = position, at = now }
							tracks[bullet] = track
						elseif now - track.at > 0.04 then
							local measured = flat(position - track.position) / (now - track.at)
							if measured.Magnitude > 1 then
								track.velocity = track.velocity and track.velocity:Lerp(measured, 0.5) or measured
							end
							track.position, track.at = position, now
						end
						velocity = velocity or track.velocity
						if not velocity then
							-- Not seen moving yet: fired at the middle.
							local toMiddle = flat(middle - position)
							velocity = toMiddle.Magnitude > 1 and toMiddle.Unit * speed or Vector3.zero
						end
						local reach = math.max(bullet.Size.X, bullet.Size.Z) / 2
						if thing:IsA("Model") then
							local size = thing:GetExtentsSize()
							reach = math.max(reach, math.max(size.X, size.Z) / 2)
						end
						table.insert(bullets, { position = flat(position), velocity = velocity, reach = reach })
						nearest = math.min(nearest, flat(position - part.Position).Magnitude - reach)
					end
				end
				---How close any bullet comes to a point between two moments from now (studs from
				---the bullet's side, so 0 is a touch on a point; a body needs about 2 more).
				local function clearance(point, from, to)
					local best = math.huge
					for _, bullet in ipairs(bullets) do
						local offset = bullet.position + bullet.velocity * from - point
						local span = math.max(to - from, 0)
						local along = 0
						local vv = bullet.velocity:Dot(bullet.velocity)
						if vv > 0.01 then
							along = math.clamp(-offset:Dot(bullet.velocity) / vv, 0, span)
						end
						local distance = (offset + bullet.velocity * along).Magnitude - bullet.reach
						if distance < best then
							best = distance
						end
					end
					return best
				end
				if #cells > 0 and #bullets > 0 then
					local here = flat(part.Position)
					local pace = math.max(human.WalkSpeed, 8)
					local bestCell, bestScore, bestClear
					-- Where I am now is always one of the choices: staying put is often right.
					local choices = table.clone(cells)
					table.insert(choices, Vector3.new(part.Position.X, part.Position.Y, part.Position.Z))
					for _, cell in ipairs(choices) do
						local point = flat(cell)
						local away = (point - here).Magnitude
						local arrive = away / pace
						-- The next few seconds matter most; what comes after can be dealt with then.
						local clear = clearance(point, arrive, arrive + 2.5)
						-- (em-169: a spot further off than the look-ahead made this window run backwards
						-- and the handler stopped with an error for the rest of the round.)
						local later = clearance(point, arrive + 2.5, math.max(HORIZON, arrive + 2.5))
						-- The way there has to be clear too: three points along it, each at the
						-- moment you would be passing.
						if clear > HIT - 2 and away > 3 then
							for _, share in ipairs({ 0.1, 0.25, 0.4, 0.55, 0.7, 0.85 }) do
								local when = arrive * share
								clear = math.min(clear, clearance(here:Lerp(point, share), math.max(when - 0.1, 0), when + 0.3))
							end
						end
						local score = math.min(clear, 14) * 10 + math.min(later, 14) * 3 - away * 0.7
						if clear < HIT - 2 then
							-- Would be hit there, or on the way: worse the nearer the miss.
							score -= 1000 + (HIT - 2 - clear) * 100
						end
						if target and (point - flat(target)).Magnitude < 2 then
							score += 12
						end
						if not bestScore or score > bestScore then
							bestCell, bestScore, bestClear = cell, score, clear
						end
					end
					if bestCell then
						if not target or (bestCell - target).Magnitude > 2 then
							moves += 1
						end
						target = bestCell
						local away = (flat(target) - here).Magnitude
						round.detail = ("%d bullets; standing %s, nearest pass %.0f studs"):format(#bullets, away > 1.5 and ("%d studs from the spot"):format(away) or "on the spot", math.max(bestClear, 0))
						if away > 1.2 then
							Move.to(Vector3.new(target.X, part.Position.Y, target.Z))
						else
							Move.stop()
						end
					end
				elseif #bullets == 0 then
					round.detail = "no bullets in the air"
				end
			end
			task.wait(0.05)
		end
		Move.stop()
		log(("Bullet Evasion: changed spot %d times; the nearest a bullet came was %.1f studs"):format(moves, nearest == math.huge and -1 or nearest))
	end

	-- Crystal Clear. USER: "for this one esp the crystals. make them visible." The crystals
	-- are parts named `gem` (1.9 x 7 x 1.9, a mesh, a TouchInterest and an `isup` flag) in the
	-- models whose names end in "gems" (igems, ogems, ogems36). Only a few are up at a time:
	-- an up one has isup = true and is drawn, the rest are down, invisible and cannot be taken.
	-- Each up crystal gets an outline and a tall box that show through everything, with its
	-- distance over it; a line of text says where the nearest one is. You fetch it yourself.
	EM.handlers["Crystal Clear"] = function(round)
		local model = round.model
		local holder = Instance.new("Folder")
		holder.Name = "EpicMinigamesCrystals"
		holder.Parent = EM.gui
		local marks = {}
		local most, seen = 0, {}
		local function unmark(gem)
			local mark = marks[gem]
			if mark then
				for _, object in ipairs(mark) do
					object:Destroy()
				end
				marks[gem] = nil
			end
		end
		while round.live() do
			local part = root()
			local up, nearest, nearestGap = 0, nil, math.huge
			for _, group in ipairs(model:GetChildren()) do
				if group:IsA("Model") and group.Name:lower():find("gems") then
					for _, gem in ipairs(group:GetChildren()) do
						if gem:IsA("BasePart") then
							local flag = gem:FindFirstChild("isup")
							local live = (flag == nil or flag.Value == true) and gem.Transparency < 0.5
							if live then
								up += 1
								seen[gem] = true
								if not marks[gem] then
									local glow = Instance.new("Highlight")
									glow.Adornee = gem
									glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
									glow.FillColor = Color3.fromRGB(70, 230, 255)
									glow.FillTransparency = 0.35
									glow.OutlineColor = Color3.fromRGB(255, 255, 255)
									glow.Parent = holder
									local box = Instance.new("BoxHandleAdornment")
									box.Adornee = gem
									box.Size = Vector3.new(3, 14, 3)
									box.Color3 = Color3.fromRGB(70, 230, 255)
									box.Transparency = 0.55
									box.AlwaysOnTop = true
									box.ZIndex = 5
									box.Parent = holder
									local board = Instance.new("BillboardGui")
									board.Adornee = gem
									board.AlwaysOnTop = true
									board.Size = UDim2.fromOffset(120, 26)
									board.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
									board.Parent = holder
									local text = Instance.new("TextLabel")
									text.BackgroundTransparency = 1
									text.Size = UDim2.fromScale(1, 1)
									text.Font = Enum.Font.GothamBold
									text.TextSize = 16
									text.TextColor3 = Color3.fromRGB(255, 255, 255)
									text.TextStrokeTransparency = 0.3
									text.Parent = board
									marks[gem] = { glow, box, board, text }
								end
								if part then
									local gap = (gem.Position - part.Position).Magnitude
									marks[gem][4].Text = ("crystal  %d"):format(gap)
									if gap < nearestGap then
										nearest, nearestGap = gem, gap
									end
								end
							else
								unmark(gem)
							end
						end
					end
				end
			end
			for gem in pairs(marks) do
				if not gem.Parent then
					unmark(gem)
				end
			end
			most = math.max(most, up)
			if nearest and part then
				local rise = nearest.Position.Y - part.Position.Y
				round.detail = ("%d crystals up; nearest %d studs away%s"):format(up, nearestGap, math.abs(rise) > 8 and (rise > 0 and (", %d up"):format(rise) or (", %d down"):format(-rise)) or "")
			else
				round.detail = up == 0 and "no crystal is up right now" or (up .. " crystals up")
			end
			task.wait(0.15)
		end
		for gem in pairs(marks) do
			unmark(gem)
		end
		holder:Destroy()
		local count = 0
		for _ in pairs(seen) do
			count += 1
		end
		log(("Crystal Clear: %d crystals marked over the round, at most %d up at once"):format(count, most))
	end

	-- Battleship Skirmish. USER: "for this show where to fire for the ships". You click the sea
	-- and all four guns fire at that point (ShipLocalScript: the mouse ignores `IgnoreParts`,
	-- so Mouse.Hit is on the water; the shell flies an arc and lands dist / 96 seconds later,
	-- 8 damage a shell on whatever enemy ship it runs into; 5 s reload). You steer and fire.
	-- em-47, USER: "the fire here sign on the ship mode needs to update continuously. the ships
	-- move. account for the bullet speed and speed of their ships when giving the fire here
	-- sign." WHY IT STOOD STILL: it read rounddata.players.<name>.cf, which only changes when
	-- that player's game reports in, every 0.5 to 1 s, so the mark sat and then jumped, and a
	-- speed worked out from it swung between nothing and far too much. What matters is the
	-- ship as drawn on YOUR screen: each enemy is a model named after its player in the round
	-- model, slid smoothly between reports, and it is your own game that decides whether your
	-- shell ran into it. So the drawn ship is followed every frame: its speed and how fast it
	-- is turning come from the last 0.8 s of its path, the shell's flight time from your own
	-- ship to the aim point (distance / 96), and the mark is put where the ship will be then,
	-- along its curve. Ships top out at 20 studs a second and 20 degrees a second.
	EM.handlers["Battleship Skirmish"] = function(round)
		local model = round.model
		local data = model:WaitForChild("rounddata", 5)
		local players = data and data:WaitForChild("players", 5)
		if not players then
			return
		end
		local parent = model:FindFirstChild("IgnoreParts") or EM.gui
		local SHELL = 96
		local marks, paths = {}, {}
		local marked = 0
		local function drop(name)
			local mark = marks[name]
			if mark then
				mark.disc:Destroy()
				marks[name] = nil
			end
			paths[name] = nil
		end
		---Where the drawn ship is: the model's Main part, or the reported place if it has none yet.
		local function placeOf(entry)
			local ship = model:FindFirstChild(entry.Name)
			local main = ship and ship:IsA("Model") and ship:FindFirstChild("Main")
			if main and main:IsA("BasePart") then
				return main.Position
			end
			local place = entry:FindFirstChild("cf")
			return place and place.Value.Position
		end
		while round.live() do
			local me = players:FindFirstChild(localPlayer.Name)
			local myTeam = me and me:FindFirstChild("team") and me.team.Value
			local mine = parent:FindFirstChild("Ship")
			local myMain = mine and mine:FindFirstChild("Main")
			local myPlace = (myMain and myMain:IsA("BasePart") and myMain.Position) or (me and me:FindFirstChild("cf") and me.cf.Value.Position)
			local now = os.clock()
			local afloat = 0
			for _, entry in ipairs(players:GetChildren()) do
				local name = entry.Name
				local team, sunk, health = entry:FindFirstChild("team"), entry:FindFirstChild("sunk"), entry:FindFirstChild("health")
				local position = placeOf(entry)
				local enemy = team and position and myTeam and team.Value ~= myTeam and not (sunk and sunk.Value) and (not health or health.Value > 0)
				if enemy and myPlace then
					afloat += 1
					position = Vector3.new(position.X, 0, position.Z)
					-- The last 0.8 s of its path.
					local path = paths[name]
					if not path then
						path = {}
						paths[name] = path
					end
					table.insert(path, { at = now, position = position })
					while #path > 2 and now - path[1].at > 0.8 do
						table.remove(path, 1)
					end
					local velocity, rate = Vector3.zero, 0
					local oldest = path[1]
					local span = now - oldest.at
					if span > 0.15 then
						velocity = (position - oldest.position) / span
						-- Turning: the heading over the newer half against the older half.
						local middle = path[math.max(math.floor(#path / 2), 1)]
						local early, late = middle.position - oldest.position, position - middle.position
						local gap = (now - oldest.at) / 2
						if span > 0.5 and early.Magnitude > 0.8 and late.Magnitude > 0.8 and gap > 0 then
							local turn = math.atan2(late.Z, late.X) - math.atan2(early.Z, early.X)
							turn = (turn + math.pi) % (2 * math.pi) - math.pi
							rate = math.clamp(turn / gap, -math.rad(22), math.rad(22))
						end
					end
					local speed = velocity.Magnitude
					---Where it will be `seconds` from now, along its curve.
					local function later(seconds)
						if speed < 0.5 then
							return position
						elseif math.abs(rate) < 0.02 then
							return position + velocity * seconds
						end
						local heading = math.atan2(velocity.Z, velocity.X)
						local radius = speed / rate
						local swept = heading + rate * seconds
						return position + Vector3.new(radius * (math.sin(swept) - math.sin(heading)), 0, -radius * (math.cos(swept) - math.cos(heading)))
					end
					local from = Vector3.new(myPlace.X, 0, myPlace.Z)
					local flight = (position - from).Magnitude / SHELL
					local aim = position
					for _ = 1, 4 do
						aim = later(flight)
						flight = (aim - from).Magnitude / SHELL
					end
					local mark = marks[name]
					if not mark then
						local disc = Instance.new("Part")
						disc.Name = "EpicMinigamesAim"
						disc.Shape = Enum.PartType.Cylinder
						disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch = true, false, false, false
						disc.Material = Enum.Material.Neon
						disc.Color = Color3.fromRGB(255, 60, 60)
						disc.Transparency = 0.25
						disc.Size = Vector3.new(0.6, 10, 10)
						local board = Instance.new("BillboardGui")
						board.AlwaysOnTop = true
						board.Size = UDim2.fromOffset(170, 44)
						board.StudsOffsetWorldSpace = Vector3.new(0, 10, 0)
						board.Parent = disc
						local text = Instance.new("TextLabel")
						text.BackgroundTransparency = 1
						text.Size = UDim2.fromScale(1, 1)
						text.Font = Enum.Font.GothamBold
						text.TextSize = 16
						text.TextColor3 = Color3.fromRGB(255, 255, 255)
						text.TextStrokeTransparency = 0.2
						text.Parent = board
						disc.Parent = parent
						mark = { disc = disc, text = text }
						marks[name] = mark
						marked += 1
					end
					mark.disc.CFrame = CFrame.new(aim.X, 0.6, aim.Z) * CFrame.Angles(0, 0, math.pi / 2)
					-- USER 2026-12-13: "only say fire here and show the esp. keep text to a minimal"
					mark.text.Text = "FIRE HERE"
					mark.aim = Vector3.new(aim.X, 0, aim.Z)
				else
					drop(name)
				end
			end
			for name in pairs(marks) do
				if not players:FindFirstChild(name) then
					drop(name)
				end
			end
			-- USER 2026-12-13: "whatever Fire here esp my cursor is closest to should be aimbotted.
			-- i still do the clicking manually". The ship's script fires at Mouse.Hit when you
			-- click; while this round runs, that reading is answered with the mark nearest your
			-- cursor on screen (it turns yellow), so the click lands on it wherever the pointer
			-- is. Nothing is clicked for you and the pointer is not moved.
			local chosen, chosenGap
			local camera = workspace.CurrentCamera
			if Config.EmShipAim ~= false and camera then
				local pointer = userInputService:GetMouseLocation()
				for _, mark in pairs(marks) do
					if mark.aim then
						local screen, visible = camera:WorldToViewportPoint(mark.aim)
						local gap = (Vector2.new(screen.X, screen.Y) - pointer).Magnitude + (visible and 0 or 5000)
						if not chosenGap or gap < chosenGap then
							chosen, chosenGap = mark, gap
						end
					end
				end
			end
			for _, mark in pairs(marks) do
				mark.disc.Color = mark == chosen and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(255, 60, 60)
			end
			EM.shipAim = chosen and chosen.aim or nil
			if chosen then
				EM.hookMouseHit()
			end
			round.detail = afloat > 0 and (chosen and "click: fires at the yellow mark" or "click the red marks") or "no enemy ship afloat"
			runService.RenderStepped:Wait()
		end
		EM.shipAim = nil
		for name in pairs(marks) do
			drop(name)
		end
		log(("Battleship Skirmish: aim marks shown for %d enemy ships"):format(marked))
	end

	-- Desert Dehydration. USER: "esp the bloxy cola that falls in this map. make sure it's
	-- easily visible." The colas are Tools named BloxyCola (a 1 stud Handle) dropped into
	-- `bloxycolas` from high above. Each one gets an outline, a big box and a tall pillar that
	-- all show through everything, with its distance over it. One somebody picked up leaves
	-- the folder and loses its mark. You fetch and drink them yourself.
	EM.handlers["Desert Dehydration"] = function(round)
		local model = round.model
		local holder = Instance.new("Folder")
		holder.Name = "EpicMinigamesColas"
		holder.Parent = EM.gui
		local COLOR = Color3.fromRGB(255, 60, 200)
		local marks = {}
		local function unmark(handle)
			local mark = marks[handle]
			if mark then
				for _, object in ipairs(mark) do
					object:Destroy()
				end
				marks[handle] = nil
			end
		end
		while round.live() do
			local part = root()
			local folder = model:FindFirstChild("bloxycolas", true)
			local live, count, nearest, nearestGap = {}, 0, nil, math.huge
			if folder then
				for _, tool in ipairs(folder:GetChildren()) do
					local handle = tool:IsA("Tool") and tool:FindFirstChild("Handle")
					if handle and handle:IsA("BasePart") then
						live[handle] = true
						count += 1
						if not marks[handle] then
							local glow = Instance.new("Highlight")
							glow.Adornee = handle
							glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							glow.FillColor = COLOR
							glow.FillTransparency = 0.2
							glow.OutlineColor = Color3.fromRGB(255, 255, 255)
							glow.Parent = holder
							local box = Instance.new("BoxHandleAdornment")
							box.Adornee = handle
							box.Size = Vector3.new(4, 4, 4)
							box.Color3 = COLOR
							box.Transparency = 0.4
							box.AlwaysOnTop = true
							box.ZIndex = 5
							box.Parent = holder
							local pillar = Instance.new("CylinderHandleAdornment")
							pillar.Adornee = handle
							pillar.Radius = 0.6
							pillar.Height = 60
							pillar.Color3 = COLOR
							pillar.Transparency = 0.5
							pillar.AlwaysOnTop = true
							pillar.ZIndex = 4
							pillar.Parent = holder
							local board = Instance.new("BillboardGui")
							board.Adornee = handle
							board.AlwaysOnTop = true
							board.Size = UDim2.fromOffset(140, 30)
							board.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
							board.Parent = holder
							local text = Instance.new("TextLabel")
							text.BackgroundTransparency = 1
							text.Size = UDim2.fromScale(1, 1)
							text.Font = Enum.Font.GothamBold
							text.TextSize = 20
							text.TextColor3 = Color3.fromRGB(255, 255, 255)
							text.TextStrokeTransparency = 0
							text.Parent = board
							marks[handle] = { glow, box, pillar, board, text }
						end
						-- The pillar must stand upright however the bottle tumbles.
						marks[handle][3].CFrame = handle.CFrame.Rotation:Inverse() * CFrame.new(0, 30, 0) * CFrame.Angles(math.rad(90), 0, 0)
						if part then
							local gap = (handle.Position - part.Position).Magnitude
							local rise = handle.Position.Y - part.Position.Y
							marks[handle][5].Text = rise > 12 and ("COLA  %d  falling"):format(gap) or ("COLA  %d"):format(gap)
							if gap < nearestGap then
								nearest, nearestGap = handle, gap
							end
						end
					end
				end
			end
			for handle in pairs(marks) do
				if not live[handle] or not handle.Parent then
					unmark(handle)
				end
			end
			if nearest then
				round.detail = ("%d colas out; nearest %d studs away"):format(count, nearestGap)
			else
				round.detail = "no cola out right now"
			end
			task.wait(0.1)
		end
		for handle in pairs(marks) do
			unmark(handle)
		end
		holder:Destroy()
	end

	-- Four Corners. USER: "see if you can tell which one is gonna sink before it does." The
	-- choice is made in server scripts, so the only hope is a tell that reaches the client
	-- before the corner moves. This handler does not play: it writes down, with times, every
	-- change to the four corners and the centre (first movement of each group per 0.3 s,
	-- every other property change, parts added or removed), every sound started, every
	-- notification and every remote, to rec/Four_Corners__trace_<time>.txt, so the order of
	-- events before a sink can be read afterwards.
	EM.handlers["Four Corners"] = function(round)
		local model = round.model
		local lines, links = {}, {}
		local began = os.clock()
		local function note(text)
			if #lines < 6000 then
				lines[#lines + 1] = ("%.2f %s"):format(os.clock() - began, text)
			end
		end
		local function link(signal, callback)
			links[#links + 1] = signal:Connect(callback)
		end
		local moved = {}
		local function watch(object, tag)
			if object:IsA("BasePart") then
				link(object:GetPropertyChangedSignal("Position"), function()
					if os.clock() - (moved[tag] or 0) > 0.3 then
						moved[tag] = os.clock()
						note(("%s moves, y %.1f"):format(tag, object.Position.Y))
					end
				end)
				for _, property in ipairs({ "Color", "Transparency", "Material", "CanCollide", "Anchored", "Size" }) do
					local last = 0
					link(object:GetPropertyChangedSignal(property), function()
						if os.clock() - last > 0.2 then
							last = os.clock()
							note(("%s/%s.%s = %s"):format(tag, object.Name, property, tostring(object[property])))
						end
					end)
				end
			elseif object:IsA("Sound") then
				link(object:GetPropertyChangedSignal("Playing"), function()
					note(("%s sound %s playing %s"):format(tag, object.Name, tostring(object.Playing)))
				end)
			elseif object:IsA("ValueBase") then
				link(object.Changed, function(value)
					note(("%s value %s = %s"):format(tag, object.Name, tostring(value)))
				end)
			elseif object:IsA("ParticleEmitter") or object:IsA("Light") or object:IsA("Beam") then
				link(object:GetPropertyChangedSignal("Enabled"), function()
					note(("%s %s %s enabled %s"):format(tag, object.ClassName, object.Name, tostring(object.Enabled)))
				end)
			end
		end
		for _, group in ipairs(model:GetChildren()) do
			if group.Name ~= "map" then
				local tag = group.Name
				watch(group, tag)
				for _, object in ipairs(group:GetDescendants()) do
					watch(object, tag)
				end
				link(group.DescendantAdded, function(object)
					note(("%s + %s [%s]"):format(tag, object.Name, object.ClassName))
					watch(object, tag)
				end)
				link(group.DescendantRemoving, function(object)
					note(("%s - %s"):format(tag, object.Name))
				end)
			end
		end
		link(model.ChildAdded, function(object)
			note(("model + %s [%s]"):format(object.Name, object.ClassName))
		end)
		for _, object in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
			if object:IsA("RemoteEvent") then
				link(object.OnClientEvent, function(...)
					local parts = {}
					for index, value in ipairs({ ... }) do
						if index <= 5 then
							parts[index] = tostring(value)
						end
					end
					note(("remote %s(%s)"):format(object.Name, table.concat(parts, ", ")))
				end)
			end
		end
		for _, object in ipairs(localPlayer.PlayerGui:GetDescendants()) do
			if object:IsA("TextLabel") and object.Name:lower():find("notif") then
				link(object:GetPropertyChangedSignal("Text"), function()
					note("says: " .. object.Text)
				end)
			end
		end
		while round.live() do
			local part = root()
			if part then
				local nearest, gap = "?", math.huge
				for _, name in ipairs({ "red", "blu", "yel", "gre" }) do
					local group = model:FindFirstChild(name)
					local base = group and group:FindFirstChildWhichIsA("BasePart")
					if base then
						local away = (flat(base.Position) - flat(part.Position)).Magnitude
						if away < gap then
							nearest, gap = name, away
						end
					end
				end
				note("me on " .. nearest)
			end
			round.detail = ("recording the corners (%d notes)"):format(#lines)
			task.wait(1)
		end
		for _, connection in ipairs(links) do
			connection:Disconnect()
		end
		pcall(writefile, ("EpicMinigames/rec/Four_Corners__trace_%d.txt"):format(os.time()), table.concat(lines, "\n"))
		log(("Four Corners: wrote %d trace notes"):format(#lines))
	end

	-- Rampant Rhythms. USER: "make handler for this." A four lane rhythm game run by the
	-- client module (it sits in nil, named after the minigame). Keys A S K L hit lanes
	-- n1..n4. Every note is a part in `Nodes` named n<lane>: until 2.4 s before its beat it
	-- rests at base.CFrame * (0, 0, -beat * 15), then slides to the base. A press within
	-- 0.033 s of the beat is Perfect (9), 0.067 Good (3), 0.1 Okay (1). The song clock starts
	-- at tick() when the track plays, so: read each note's beat from its resting place, find
	-- the clock's start from notes in flight (earliest estimate wins, since a read can only
	-- be late), and press each lane on its beat by calling the game's own key listener.
	EM.handlers["Rampant Rhythms"] = function(round)
		local model = round.model
		local KEYS = { n1 = Enum.KeyCode.A, n2 = Enum.KeyCode.S, n3 = Enum.KeyCode.K, n4 = Enum.KeyCode.L }
		local VIRTUAL = { n1 = 0x41, n2 = 0x53, n3 = 0x4B, n4 = 0x4C }
		local listener
		local function press(lane)
			if not listener and getconnections and debug and debug.getconstants then
				for _, fn in ipairs(Move.listeners(userInputService.InputBegan)) do
					local ok, constants = pcall(debug.getconstants, fn)
					if ok and type(constants) == "table" and table.find(constants, "ButtonL2") and table.find(constants, "n1") and table.find(constants, "n4") then
						listener = fn
						break
					end
				end
			end
			if listener then
				task.spawn(listener, { KeyCode = KEYS[lane], UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }, false)
				return true
			end
			return Move.key(KEYS[lane])
		end
		local bases
		local function findBases()
			local number = mine("playernum")
			local is36 = workspace.WorkspaceVals:FindFirstChild("is36")
			if type(number) ~= "number" then
				return nil
			end
			if is36 and is36.Value then
				number = (number - 1) % 12 + 1
			end
			local cubicle = model:FindFirstChild("Cubicle" .. number)
			if not cubicle then
				return nil
			end
			local found = {}
			for lane = 1, 4 do
				found["n" .. lane] = cubicle:FindFirstChild("Base" .. (5 - lane))
				if not found["n" .. lane] then
					return nil
				end
			end
			return found
		end
		local beats, done, lastAhead = {}, {}, {}
		local start
		local pressed, missed = 0, 0
		local nodes = model:WaitForChild("Nodes", 10)
		while round.live() and nodes do
			bases = bases or findBases()
			if bases then
				local now = tick()
				for _, node in ipairs(nodes:GetChildren()) do
					local base = bases[node.Name]
					if base and not done[node] then
						local ahead = -base.CFrame:ToObjectSpace(node.CFrame).Z
						local before = lastAhead[node]
						lastAhead[node] = ahead
						if not beats[node] then
							-- Only a resting note (small, still) gives its beat exactly.
							if before and math.abs(before - ahead) < 0.001 and math.abs(node.Size.X - model.Node.Size.X * 0.4) < 0.01 then
								beats[node] = ahead / 15
							end
						elseif ahead > -5 and ahead < 99 and before and math.abs(before - ahead) > 0.02 then
							-- Moving, so truly in flight: a resting early note also sits inside this range.
							local share = (-50 + math.sqrt(math.max(0, 2500 + 200 * ahead))) / 100
							local left = share * 2.4
							if left > 0.05 and left < 2.35 then
								local guess = now - (beats[node] - left)
								if not start or guess < start then
									start = guess
								end
							end
						end
					end
				end
				if start then
					local elapsed = now - start
					for node, beat in pairs(beats) do
						if not done[node] then
							local left = beat - elapsed
							if left <= 0.004 then
								done[node] = true
								if left > -0.1 and node.Parent then
									if press(node.Name) then
										pressed += 1
									end
								else
									missed += 1
								end
							end
						end
					end
				end
			end
			local sign = bases and bases.n1.Parent:FindFirstChild("Sign")
			local label = sign and sign:FindFirstChildWhichIsA("TextLabel", true)
			round.detail = ("pressed %d notes%s%s"):format(pressed, label and (", score " .. label.Text) or "", start and "" or " (waiting for the song)")
			runService.Heartbeat:Wait()
		end
		log(("Rampant Rhythms: pressed %d, skipped %d, %s"):format(pressed, missed, listener and "through the game's listener" or "with key presses"))
	end

	-- Blast Mining. USER: "hit when it's a rock and don't when it's a bomb." From the client
	-- module: your spot is Character.SpotRef.Value; a model named Rock or Bomb is dropped
	-- into it, and a quarter second later Space / a click plays the swing, whose "hit"
	-- keyframe mines whatever is in the spot then (+1 for a rock, -2 for a bomb). So: swing
	-- as soon as a rock is there and showing, never while a bomb is. The swing is started by
	-- calling the game's own input listener, or with a real Space press if it is not found.
	EM.handlers["Blast Mining"] = function(round)
		local listener
		local rocks, bombs, swings = 0, 0, 0
		local counted = {}
		local function swing()
			if not listener and getconnections and debug and debug.getconstants then
				for _, fn in ipairs(Move.listeners(userInputService.InputBegan)) do
					local ok, constants = pcall(debug.getconstants, fn)
					if ok and type(constants) == "table" and table.find(constants, "ButtonA") and table.find(constants, "Gamepad1") and table.find(constants, "Touch") and table.find(constants, "Space") then
						listener = fn
						break
					end
				end
			end
			if listener then
				task.spawn(listener, { KeyCode = Enum.KeyCode.Space, UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }, false)
				return true
			end
			return Move.key(Enum.KeyCode.Space)
		end
		local lastSwing = 0
		while round.live() do
			local body = character()
			local ref = body and body:FindFirstChild("SpotRef")
			local spot = ref and ref.Value
			if spot then
				local bomb = spot:FindFirstChild("Bomb")
				local rock = spot:FindFirstChild("Rock")
				if bomb and not counted[bomb] then
					counted[bomb] = true
					bombs += 1
				end
				if rock and not counted[rock] then
					counted[rock] = true
					rocks += 1
				end
				local stone = rock and rock:FindFirstChild("Rock")
				-- A bomb that has gone off (handle hidden) is no longer a reason to wait.
				local handle = bomb and bomb:FindFirstChild("Handle")
				if bomb and handle and handle.Transparency < 0.5 then
					counted[handle] = true
				elseif bomb and handle and counted[handle] and stone and stone.Transparency < 0.5 then
					bomb = nil
				end
				if stone and not bomb and stone.Transparency < 0.5 and os.clock() - lastSwing > 0.12 then
					lastSwing = os.clock()
					if swing() then
						swings += 1
					end
				end
				round.detail = bomb and "bomb: hands off" or (stone and stone.Transparency < 0.5 and "rock: swinging" or ("waiting, %d rocks so far"):format(rocks))
			end
			task.wait(0.03)
		end
		log(("Blast Mining: %d rocks and %d bombs came, %d swings sent %s"):format(rocks, bombs, swings, listener and "through the game's listener" or "with Space"))
	end

	-- Rowing Rush. USER: "make a handler for this". From PlayerGui.LocalGameplay: the game
	-- makes up a sequence of W A S D on the client (3 long, one longer after each right
	-- answer), shows it as fish jumping past your boat one a time (each a clone of
	-- boats.<playernum>["the boat"].fish with the letter in Fish.Buttons.PC.pc.center.Letter),
	-- then shows RRGui.PC and takes your key presses; a right answer sends "inc" itself and
	-- the boat moves on. So: note each fish's letter as it appears, and when the answer box
	-- opens, give the letters back through the game's own key listener (real key presses if
	-- that is not found). If a fish was missed (script loaded mid sequence) it leaves that
	-- one to you.
	EM.handlers["Rowing Rush"] = function(round)
		local model = round.model
		local KEYS = { Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D }
		local VIRTUAL = { [Enum.KeyCode.W] = 0x57, [Enum.KeyCode.A] = 0x41, [Enum.KeyCode.S] = 0x53, [Enum.KeyCode.D] = 0x44 }
		local byLetter = {}
		for _, key in ipairs(KEYS) do
			byLetter[userInputService:GetStringForKeyCode(key)] = key
		end
		local letters, links = {}, {}
		local right, typed, skipped = 0, 0, 0
		local viaListener = false
		local boats = model:WaitForChild("boats", 10)
		local mineIs = boats and boats:WaitForChild(tostring(mine("playernum", 0)), 10)
		local hull = mineIs and mineIs:WaitForChild("the boat", 10)
		if not hull then
			log("Rowing Rush: could not find your boat")
			return
		end
		table.insert(links, hull.ChildAdded:Connect(function(child)
			if child.Name ~= "fish" then
				return
			end
			task.defer(function()
				local ok, text = pcall(function()
					local badge = child.Fish.Buttons.PC.pc
					return badge.Visible and badge.center.Letter.Text or nil
				end)
				if ok and text and byLetter[text] then
					table.insert(letters, text)
				end
			end)
		end))
		local function press(key)
			if getconnections then
				for _, fn in ipairs(Move.listeners(userInputService.InputBegan)) do
					local ok, owner = pcall(function()
						return getfenv(fn).script
					end)
					if ok and typeof(owner) == "Instance" and owner.Name == "LocalGameplay" then
						viaListener = true
						task.spawn(fn, { KeyCode = key, UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }, false)
						return true
					end
				end
			end
			return Move.key(key)
		end
		local wasOpen = false
		while round.live() do
			local gui = localPlayer.PlayerGui:FindFirstChild("RRGui")
			local box = gui and gui:FindFirstChild("PC")
			local open = box ~= nil and box.Visible
			if open and not wasOpen then
				-- How many letters it wants: one Code frame each.
				task.wait(0.2)
				local want = 0
				for _, child in ipairs(box:GetChildren()) do
					if child.Name:match("^Code%d+$") then
						want += 1
					end
				end
				local answer = letters
				letters = {}
				if #answer == want and want > 0 then
					for _, text in ipairs(answer) do
						if not round.live() or not box.Visible then
							break
						end
						if press(byLetter[text]) then
							typed += 1
						end
						task.wait(0.07)
					end
					right += 1
					round.detail = ("answered %s (%d sequences so far)"):format(table.concat(answer, " "), right)
				else
					skipped += 1
					round.detail = ("saw %d of %d letters: this one is yours"):format(#answer, want)
				end
			elseif not open and #letters > 0 then
				-- (The letters are NOT wiped when the box closes: after a right answer the next
				-- sequence starts at once, and its first fish was being thrown away with the old
				-- ones, so every second sequence came up one short and was left to the user.
				-- USER: "it did it one time and then didn't the next". They are taken when the
				-- box opens, which is the only moment a sequence is complete.)
				round.detail = "watching: " .. table.concat(letters, " ")
			end
			wasOpen = open
			task.wait(0.05)
		end
		for _, connection in ipairs(links) do
			connection:Disconnect()
		end
		log(("Rowing Rush: answered %d sequences (%d keys %s), left %d to you"):format(right, typed, viaListener and "through the game's listener" or "as key presses", skipped))
	end

	-- What hurts and moves, followed from look to look so that its place a moment ahead can be told
	-- (turned and carried on as it has been). opts: each(add) hands over the parts, reach.
	function EM.makeDangers(opts)
		local D = { all = {}, listedAt = 0 }
		function D.look(now)
			if now - D.listedAt > 0.3 then
				D.listedAt = now
				local keep, me = {}, root()
				opts.each(function(part, name)
					if me and part:IsA("BasePart") and (part.Position - me.Position).Magnitude < (opts.reach or 60) then
						local said = part:GetAttribute("Velocity") or part:GetAttribute("velocity")
						keep[part] = D.all[part] or { frame = part.CFrame, at = now, name = name or part.Name, vel = typeof(said) == "Vector3" and said or Vector3.zero, falls = part:GetAttribute("gravity") }
					end
				end)
				D.all = keep
			end
			for part, danger in pairs(D.all) do
				if not part.Parent then
					D.all[part] = nil
				else
					local span = now - danger.at
					if span >= 0.045 then
						local far = (part.Position - danger.frame.Position).Magnitude
						local turned = part.CFrame.RightVector:Dot(danger.frame.RightVector) < 0.9999 or part.CFrame.LookVector:Dot(danger.frame.LookVector) < 0.9999
						danger.turn = (far > 0.03 or turned) and far < 16
						danger.move, danger.span = part.CFrame * danger.frame:Inverse(), span
						danger.vel = far < 16 and (part.Position - danger.frame.Position) / span or Vector3.zero
						danger.frame, danger.at = part.CFrame, now
					end
				end
			end
		end
		function D.covers(part, danger, place, ahead, room, tall)
			local frame = part.CFrame
			if danger.turn and ahead > 0 then
				local steps = math.min(ahead / danger.span, 24)
				local whole = math.floor(steps)
				for _ = 1, whole do
					frame = danger.move * frame
				end
				frame = frame:Lerp(danger.move * frame, steps - whole)
			end
			local inside = frame:PointToObjectSpace(place)
			local half = part.Size / 2
			-- (room is measured in the world's level plane as near as makes no matter for boxes)
			local up = frame:VectorToObjectSpace(Vector3.yAxis)
			local roomX = room + (tall or 2.6) * math.abs(up.X)
			local roomY = room + (tall or 2.6) * math.abs(up.Y)
			local roomZ = room + (tall or 2.6) * math.abs(up.Z)
			return math.abs(inside.X) < half.X + roomX and math.abs(inside.Y) < half.Y + roomY and math.abs(inside.Z) < half.Z + roomZ
		end
		return D
	end

	-- Colour Run (USER 22 Dec 03:25: "make a handler for this minigame"). The game runs you down a
	-- 2000-stud course by itself (32 studs/s, always forward); you steer left and right, jump and
	-- slide. Everything of your own colour is solid for you, everything of another colour is not, or
	-- is a closed door. So colours need no reading: what is solid on this client is the course.
	--  * Ten times a second the next ~90 studs are searched for the cheapest way over solid floor:
	--    steering, jumps (their arc is worked out against walls, spikes and floor), steps down, the
	--    ladder, my cannon and zipline.
	--  * What turns or slides (Helix, SemiHelix, SpinningCircle, MovingDoors) is looked at where it
	--    will be when I get there; the speeds are the game's own.
	--  * Fences are slid under (`slideignore`), low spikes too.
	-- It steers with the ARROW keys as real key presses (the game listens to them); any W A S D or
	-- Space of yours takes over at once, for 0.8 s after the last one. No teleports, no remotes.
	function Move.holdKey(key, down)
		Move.keysHeld = Move.keysHeld or {}
		if (Move.keysHeld[key] or false) == down then
			return
		end
		Move.keysHeld[key] = down
		pcall(function()
			game:GetService("VirtualInputManager"):SendKeyEvent(down, key, false, game)
		end)
	end
	EM.handlers["Colour Run"] = function(round)
		local model = round.model
		local map = model:WaitForChild("map", 10)
		if not map then
			log("Colour Run: no map found; left to you")
			return
		end
		local bonus = workspace:FindFirstChild("WorkspaceVals") and workspace.WorkspaceVals:FindFirstChild("isbonus") and workspace.WorkspaceVals.isbonus.Value
		local HELIX, CIRCLE, SEMI, DOOR = bonus and 0.3 or 0.2, bonus and 0.3927 or 0.31416, 0.15, bonus and 12 or 8
		local fences, spikes, turning, triggers, trusses = {}, {}, {}, {}, 0
		local rays = RaycastParams.new()
		rays.FilterType = Enum.RaycastFilterType.Exclude
		rays.RespectCanCollide = true
		local boxes = OverlapParams.new()
		boxes.FilterType = Enum.RaycastFilterType.Exclude
		boxes.RespectCanCollide = true
		local listedAt, colour = -9, nil
		local function list(now)
			listedAt = now
			local mineColour = localPlayer:FindFirstChild("ColourRunColour")
			colour = mineColour and tostring(mineColour.Value) or mine("team", nil)
			fences, spikes, turning, triggers = {}, {}, {}, {}
			local out = {}
			for _, player in ipairs(playersService:GetPlayers()) do
				if player.Character then
					table.insert(out, player.Character)
				end
			end
			for _, thing in ipairs(map:GetDescendants()) do
				local name = thing.Name
				if name == "slideignore" and thing:IsA("BasePart") then
					table.insert(out, thing)
					fences[math.floor(thing.Position.Z + 0.5)] = true
				elseif (name == "spikehit" or name == "spikelow") and thing:IsA("BasePart") then
					local half = thing.CFrame:VectorToWorldSpace(thing.Size) / 2
					table.insert(spikes, { at = thing.Position, x = math.abs(half.X) + 1.1, y = math.abs(half.Y), z = math.abs(half.Z) + 1.1, low = name == "spikelow" })
					if name == "spikelow" then
						fences[math.floor(thing.Position.Z + 0.5)] = true
					end
				elseif thing:IsA("BasePart") and colour and (name == "cannonhb" .. colour or name == "zipActivate" .. colour or name == "boost" .. colour) then
					table.insert(triggers, { at = thing.Position, x = thing.Size.X / 2, z = math.max(thing.Size.Z / 2, 1), carry = not name:find("^boost") })
				elseif thing:IsA("Model") and (name == "Helix" or name == "Helix2" or name == "SemiHelix" or name == "SemiHelix2" or name == "SpinningCircle") then
					local low, high = math.huge, -math.huge
					for _, part in ipairs(thing:GetDescendants()) do
						if part:IsA("BasePart") then
							local reach = part.CFrame:VectorToWorldSpace(part.Size) / 2
							local deep = name == "SpinningCircle" and part.Size.Magnitude / 2 or math.abs(reach.Z)
							low, high = math.min(low, part.Position.Z - deep), math.max(high, part.Position.Z + deep)
						end
					end
					table.insert(turning, { thing = thing, low = low, high = high, roll = name == "SpinningCircle" and 0 or (name == "SemiHelix" and -SEMI or name == "SemiHelix2" and SEMI or HELIX), pitch = name == "SpinningCircle" and CIRCLE or 0 })
				elseif name == "MovingDoors" then
					local door = thing:FindFirstChildWhichIsA("BasePart", true)
					if door then
						table.insert(turning, { doors = true, low = door.Position.Z - 1.3, high = door.Position.Z + 1.3 })
					end
				end
			end
			rays.FilterDescendantsInstances = out
			boxes.FilterDescendantsInstances = out
		end
		---How the thing at this distance will have moved `ahead` seconds from now (nil: it stands).
		local function moved(z, ahead)
			for _, one in ipairs(turning) do
				if z >= one.low and z <= one.high then
					if one.doors then
						return CFrame.new(-DOOR * ahead, 0, 0)
					end
					local pivot = one.thing:GetPivot()
					return pivot * CFrame.Angles(one.pitch * ahead, 0, one.roll * ahead) * pivot:Inverse()
				end
			end
		end
		local DOWN = Vector3.new(0, -1, 0)
		---The floor under a place: its height, or nil.
		local function floorAt(x, z, from, deep, ahead)
			local place = Vector3.new(x, from, z)
			local shift = moved(z, ahead)
			if shift then
				local back = shift:Inverse()
				local hit = workspace:Raycast(back * place, back:VectorToWorldSpace(DOWN * deep), rays)
				if hit and shift:VectorToWorldSpace(hit.Normal).Y > 0.6 then
					return (shift * hit.Position).Y
				end
				return nil
			end
			local hit = workspace:Raycast(place, DOWN * deep, rays)
			if hit and hit.Normal.Y > 0.3 then
				return hit.Position.Y, hit.Instance
			end
		end
		---Is a body with its feet at `feet` in something here? ("ladder": in my ladder.)
		local BODY = Vector3.new(2, 2.6, 1.8)
		local function blocked(x, z, feet, ahead)
			for _, spike in ipairs(spikes) do
				if not spike.low and math.abs(z - spike.at.Z) < spike.z and math.abs(x - spike.at.X) < spike.x and feet < spike.at.Y + spike.y + 0.3 and feet > spike.at.Y - 6 then
					return true
				end
			end
			local frame = CFrame.new(x, feet + 3.4, z)
			local shift = moved(z, ahead)
			if shift then
				frame = shift:Inverse() * frame
			end
			local hits = workspace:GetPartBoundsInBox(frame, BODY, boxes)
			if #hits == 0 then
				return false
			end
			for _, hit in ipairs(hits) do
				if hit:IsA("TrussPart") then
					return "ladder", hit.Position.Y + hit.Size.Y / 2
				end
			end
			return true
		end
		local STEP = 2 -- studs forward per layer; steering full moves one column (2 studs) per layer
		local LAYERS = 46
		local looks, slow = 0, 0
		---The way on from here. Returns the first thing to do, how far the way was found, its places.
		local function plan(here, feet, rise, grounded, speed, jumpSpeed, gravity)
			local started = os.clock()
			local dt = STEP / speed
			local floors, solids = {}, {}
			local function floorOf(column, layer, feetNow)
				local key = column * 1000 + layer + math.floor(feetNow / 4 + 0.5) * 1000000
				local known = floors[key]
				if known == nil then
					local x, z = here.X + column * STEP, here.Z + layer * STEP
					-- (Measured on a real round: the body stands and takes off up to 1.5 studs past an edge.)
					known = floorAt(x, z, feetNow + 3, 7, layer * dt) or floorAt(x, z - 1.2, feetNow + 3, 7, layer * dt) or floorAt(x, z + 1.2, feetNow + 3, 7, layer * dt) or false
					floors[key] = known
				end
				return known
			end
			local function solidOf(column, layer, feetNow)
				local key = column * 1000 + layer + math.floor(feetNow / 1.5 + 0.5) * 1000000
				local known = solids[key]
				if known == nil then
					local what, top = blocked(here.X + column * STEP, here.Z + layer * STEP, feetNow, layer * dt)
					known = { what, top }
					solids[key] = known
				end
				return known[1], known[2]
			end
			local layers = {}
			for layer = 0, LAYERS + 24 do
				layers[layer] = {}
			end
			local best
			local function reach(layer, column, height, cost, from, act, lands)
				if layer > LAYERS + 20 then
					return
				end
				for _, trigger in ipairs(triggers) do
					local x, z = here.X + column * STEP, here.Z + layer * STEP
					if math.abs(z - trigger.at.Z) <= trigger.z + 1 and math.abs(x - trigger.at.X) < trigger.x - 0.8 then
						if trigger.carry then
							local state = { layer = LAYERS + 15, column = column, height = height, cost = cost, from = from, act = act, z = layer }
							if not best or best.layer < state.layer or best.cost > cost then
								best = state
							end
							return
						end
						cost -= 5
					end
				end
				local old = layers[layer][column]
				if not old or cost < old.cost then
					layers[layer][column] = { layer = layer, column = column, height = height, cost = cost, from = from, act = act, lands = lands }
				end
			end
			---Through the air: from a place with an upward speed, holding `lean`, to the first floor.
			local function fly(state, lean, up, cost, act)
				local x, height = state.column, state.height
				for step = 1, 24 do
					local layer = state.layer + step
					local time = step * dt
					local now = height + up * time - gravity * time * time / 2
					x += lean
					local column = math.floor(x + 0.5)
					if now < height - 26 then
						return
					end
					local solid, top = solidOf(column, layer, now)
					if solid == "ladder" then
						reach(layer + 2, column, top, cost + 6, state, act, true)
						return
					elseif solid then
						return
					end
					local falling = up - gravity * time
					if falling < 0 then
						local before = height + up * (time - dt) - gravity * (time - dt) ^ 2 / 2
						local floor = floorAt(here.X + x * STEP, here.Z + layer * STEP, before + 1.5, before - now + 1.7, layer * dt)
							or floorAt(here.X + x * STEP, here.Z + layer * STEP + 1.2, before + 1.5, before - now + 1.7, layer * dt)
						if floor and floor >= now - 0.2 then
							-- (Coming down on a rim is a last resort: a studs' room on every side costs less.)
							local price = cost + math.abs(lean) * step * 0.2
							for _, side in ipairs({ -1.6, 1.6 }) do
								if not floorAt(here.X + x * STEP + side, here.Z + layer * STEP, floor + 2, 4, layer * dt) then
									price += 1.5
								end
							end
							if not floorAt(here.X + x * STEP, here.Z + layer * STEP - 1.5, floor + 2, 4, layer * dt) then
								price += 1
							end
							reach(layer, column, floor, price, state, act, true)
							return
						end
					end
				end
			end
			local start = { layer = 0, column = 0, height = feet, cost = 0 }
			if grounded then
				layers[0][0] = start
			else
				for _, lean in ipairs({ 0, -0.5, 0.5, -1, 1 }) do
					fly(start, lean, rise, 0, { lean = lean })
				end
			end
			for layer = 0, LAYERS - 1 do
				if os.clock() - started > 0.012 then
					slow += 1
					break
				end
				for column, state in pairs(layers[layer]) do
					if not best or state.layer > best.layer or (state.layer == best.layer and state.cost < best.cost) then
						best = state
					end
					local ends = false
					for lean = -1, 1 do
						local to = column + lean
						local solid, top = solidOf(to, layer + 1, state.height)
						if solid == "ladder" then
							reach(layer + 3, to, top, state.cost + 6 + math.abs(lean) * 0.2, state, { lean = lean })
						elseif not solid then
							local floor = floorOf(to, layer + 1, state.height)
							if floor and floor <= state.height + 2.6 then
								local cost = state.cost + math.abs(lean) * 0.2
								-- (Not along an edge, if the middle is as good.)
								if not floorOf(to - 1, layer + 1, state.height) then
									cost += 0.35
								end
								if not floorOf(to + 1, layer + 1, state.height) then
									cost += 0.35
								end
								if state.act and state.act.lean ~= lean then
									cost += 0.15
								end
								reach(layer + 1, to, floor, cost, state, { lean = lean })
							elseif not floor then
								fly(state, lean, 0, state.cost + 2, { lean = lean })
								ends = true
							end
						end
						if solid then
							ends = true
						end
					end
					-- A jump, where the way ahead is broken or shut.
					if not ends then
						for ahead = 2, 7 do
							if not floorOf(column, layer + ahead, state.height) or solidOf(column, layer + ahead, state.height) then
								ends = true
								break
							end
						end
					end
					if ends and (layer > 0 or grounded) then
						for _, lean in ipairs({ 0, -0.5, 0.5, -1, 1 }) do
							fly(state, lean, jumpSpeed, state.cost + 3, { lean = lean, jump = true })
						end
					end
				end
			end
			for layer = LAYERS + 14, math.max(best and best.layer or 0, 1), -1 do
				for _, state in pairs(layers[layer]) do
					if not best or state.layer > best.layer or (state.layer == best.layer and state.cost < best.cost) then
						best = state
					end
				end
			end
			looks += 1
			if not best or not best.from then
				return nil, 0
			end
			local far, first = best.layer, best
			local soon = false
			while first.from and first.from.from do
				if first.act.jump and first.from.layer < 5 then
					soon = true
				end
				first = first.from
			end
			return first.act, far * STEP, soon or first.act.jump, first.lands and here.X + first.column * STEP or nil
		end
		local LEFT, RIGHT, SLIDE = Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Down
		local function letGo()
			Move.holdKey(LEFT, false)
			Move.holdKey(RIGHT, false)
			Move.holdKey(SLIDE, false)
		end
		local yoursAt = -9
		local jumps, slides, resets, none, lastZ, act, far, plannedAt, sliding = 0, 0, 0, 0, nil, nil, 0, -9, false
		local before, soon, landing
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				local here, pace = part.Position, part.AssemblyLinearVelocity
				if userInputService:GetFocusedTextBox() == nil then
					for _, key in ipairs({ Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Space }) do
						if userInputService:IsKeyDown(key) then
							yoursAt = now
						end
					end
				end
				if now - listedAt > 1 then
					list(now)
				end
				if lastZ and here.Z < lastZ - 12 then
					resets += 1
					log(("Colour Run: put back from (%d, %d, %d) to z %d, doing: %s"):format(before.X, before.Y, before.Z, here.Z, tostring(round.detail)))
				end
				lastZ, before = here.Z, here
				if now - yoursAt < 0.8 then
					letGo()
					round.detail = "you are steering"
				elseif human.PlatformStand or not colour or human:GetState() == Enum.HumanoidStateType.Climbing then
					Move.holdKey(LEFT, false)
					Move.holdKey(RIGHT, false)
					round.detail = colour and "being carried, or climbing" or "waiting for my colour"
				else
					local feet = here.Y - human.HipHeight - part.Size.Y / 2
					local grounded = human.FloorMaterial ~= Enum.Material.Air
					local gravity = workspace.Gravity
					local jumpSpeed = human.UseJumpPower and human.JumpPower * 1.045 or math.sqrt(2 * gravity * human.JumpHeight)
					if now - plannedAt > (soon and 0.025 or 0.07) then
						plannedAt = now
						local lands
						act, far, soon, lands = plan(here, feet, pace.Y, grounded, math.clamp(pace.Z, 30, 60), jumpSpeed, gravity)
						if act then
							landing = lands
						else
							none += 1
							-- In the air with nothing found (a near miss by the numbers): on to where I
							-- meant to come down.
							if not grounded and landing then
								local off = landing - here.X
								act = { lean = math.abs(off) > 0.6 and math.sign(off) or 0 }
							end
						end
						if act and act.jump and grounded and Move.leap(human) then
							jumps += 1
						end
					end
					-- (Half steering in the air: the key half of the time. On screen right is lower x.)
					local lean = act and act.lean or 0
					if math.abs(lean) == 0.5 and now * 15 % 1 > 0.5 then
						lean = 0
					end
					Move.holdKey(LEFT, lean > 0)
					Move.holdKey(RIGHT, lean < 0)
					local under = false
					for z in pairs(fences) do
						if z > here.Z - 4 and z < here.Z + 24 then
							under = true
						end
					end
					if under and not sliding then
						slides += 1
					end
					sliding = under
					Move.holdKey(SLIDE, under)
					round.detail = ("%s: %s%s%s, way found for %d studs"):format(colour, act and (act.lean > 0 and "left" or act.lean < 0 and "right" or "straight") or "no way found", act and act.jump and " and jump" or "", under and ", sliding" or "", far)
				end
			else
				letGo()
				lastZ = nil
			end
			runService.Heartbeat:Wait()
		end
		letGo()
		log(("Colour Run (%s): got to z %d, %d jumps, %d fences slid under, put back %d times, no way found in %d of %d looks, %d looks cut short"):format(tostring(colour), before and before.Z or 0, jumps, slides, resets, none, looks, slow))
	end

	-- Castle Climb. USER 22 Dec 03:28: "make a handler for this. it's the same everytime i believe so
	-- you can do the same copy fastest player thing". Twelve lanes (S1..S12), all alike: lifts
	-- (B<n>, going up and down between their markers A and B), turning squares (A<n>) and small fixed
	-- blocks, one above the other, then over the top of the wall. Two ways up, in this order:
	--  1. COPY: every player in every lane is recorded from the moment the lifts start to move, in
	--     lane places and lift time. The fastest three that got over the top are kept in
	--     EpicMinigames/castleclimb.json. The lifts do the same every round, so being where they
	--     were WHEN they were there is the same climb.
	--  2. WORK IT OUT: when there is nothing to copy yet or I am off it: each jump is worked out
	--     against where the next piece will be when I come down on it.
	EM.handlers["Castle Climb"] = function(round)
		local model = round.model
		local FILE = "EpicMinigames/castleclimb.json"
		local part = root()
		local waited = os.clock()
		while round.live() and not (part and model:FindFirstChild("S1") and flat(part.Position - model.S1:GetPivot().Position).Magnitude < 700 and mine("inround", false)) and os.clock() - waited < 25 do
			part = root()
			task.wait(0.1)
		end
		local lanes = {}
		for index = 1, 12 do
			local folder = model:FindFirstChild("S" .. index)
			local cam = folder and folder:FindFirstChild("CamPos")
			if cam then
				table.insert(lanes, { folder = folder, x = cam.Position.X })
			end
		end
		if #lanes == 0 or not part then
			log("Castle Climb: no lanes found; left to you")
			return
		end
		local function laneOf(place)
			local best, gap
			for _, lane in ipairs(lanes) do
				local away = math.abs(lane.x - place.X)
				if not gap or away < gap then
					best, gap = lane, away
				end
			end
			return best
		end
		local lane = laneOf(part.Position)
		-- The pieces of my lane, from the bottom up.
		local pieces, first = {}, nil
		for _, thing in ipairs(lane.folder:GetChildren()) do
			local kind, number = thing.Name:match("^([AB])(%d+)$")
			local body = thing:FindFirstChild("Part")
			if kind == "B" and body and thing:FindFirstChild("A") and thing:FindFirstChild("B") then
				local low, high = thing.A.Position.Y, thing.B.Position.Y
				local piece = { name = thing.Name, kind = "lift", body = body, x = body.Position.X, mid = (low + high) / 2, reach = math.abs(high - low) / 2, half = body.Size.X / 2, tall = body.Size.Y / 2, rates = {} }
				piece.y = piece.mid
				table.insert(pieces, piece)
				if tonumber(number) == 1 then
					first = piece
				end
			elseif kind == "A" and body then
				table.insert(pieces, { name = thing.Name, kind = "square", body = body, x = body.Position.X, mid = body.Position.Y, y = body.Position.Y, half = body.Size.X / 2, rates = {} })
			elseif thing.Name == "Block" and thing:IsA("BasePart") then
				table.insert(pieces, { name = "Block", kind = "still", body = thing, x = thing.Position.X, mid = thing.Position.Y, y = thing.Position.Y, half = thing.Size.X / 2, tall = thing.Size.Y / 2 })
			end
		end
		table.sort(pieces, function(a, b)
			return a.mid < b.mid
		end)
		local z = pieces[1] and pieces[1].body.Position.Z or part.Position.Z
		local depth = z
		local wallTop = 602.5
		do
			local parts = model:FindFirstChild("Parts", true)
			for _, stone in ipairs(parts and parts:GetChildren() or {}) do
				if stone:IsA("BasePart") and stone.Size.X > 600 and stone.Size.Y > 200 and stone.CanCollide and stone.Transparency < 0.9 then
					wallTop = stone.Position.Y + stone.Size.Y / 2
				end
			end
		end
		---Follow how each piece moves.
		local function watch(now)
			for _, piece in ipairs(pieces) do
				if piece.kind ~= "still" and piece.body.Parent then
					local value
					if piece.kind == "lift" then
						value = piece.body.Position.Y
					else
						local right = piece.body.CFrame.RightVector
						value = math.atan2(right.Y, right.X)
					end
					if piece.at and now - piece.at >= 0.08 then
						local change = value - piece.value
						if piece.kind == "square" then
							change = (change + math.pi) % (2 * math.pi) - math.pi
						end
						piece.speed = change / (now - piece.at)
						local rate
						if piece.kind == "lift" then
							local off = ((value + piece.value) / 2 - piece.mid) / piece.reach
							if math.abs(off) < 0.75 then
								rate = math.abs(piece.speed) / (piece.reach * math.sqrt(1 - off * off))
							end
						else
							rate = piece.speed
						end
						if rate and math.abs(rate) > 0.05 then
							table.insert(piece.rates, rate)
							if #piece.rates > 15 then
								table.remove(piece.rates, 1)
							end
							local sorted = table.clone(piece.rates)
							table.sort(sorted)
							piece.rate = #sorted >= 3 and sorted[math.ceil(#sorted / 2)] or nil
						end
						piece.at, piece.value = now, value
					elseif not piece.at then
						piece.at, piece.value = now, value
					end
					piece.now = value
				end
			end
		end
		---The top of a piece at a place across, `ahead` seconds from now (nil: not over it).
		local function topOf(piece, x, ahead, room)
			local off = x - piece.x
			if piece.kind == "still" then
				return math.abs(off) <= piece.half + room and piece.y + piece.tall or nil
			elseif piece.kind == "lift" then
				if math.abs(off) > piece.half + room then
					return nil
				end
				local y = piece.now or piece.body.Position.Y
				if piece.rate and piece.speed then
					local sine = math.clamp((y - piece.mid) / piece.reach, -1, 1)
					local cosine = math.clamp(piece.speed / (piece.reach * piece.rate), -1, 1)
					y = piece.mid + piece.reach * math.sin(math.atan2(sine, cosine) + piece.rate * ahead)
				end
				return y + piece.tall
			end
			local angle = (piece.now or 0) + (piece.rate or 0) * ahead
			local best
			for quarter = 0, 3 do
				-- one side of the square, as a line; it is on top where its outside looks up
				local turn = angle + quarter * math.pi / 2
				local nx, ny = -math.sin(turn), math.cos(turn)
				if ny > 0.05 then
					local cx, cy = nx * piece.half, ny * piece.half
					local along = (off - cx) / math.cos(turn)
					if math.abs(along) <= piece.half + 0.05 then
						local height = cy + math.sin(turn) * along
						if not best or height > best then
							best = height
						end
					end
				end
			end
			return best and piece.y + best or nil
		end
		local JUMP, WALK, GRAVITY = 52, 16, workspace.Gravity
		---Would a jump now from x at `feet` come down on this piece? Waits `hold` s before moving over.
		local function tryJump(x, feet, piece, wide, later)
			local best
			for hold = 0, 0.45, 0.075 do
				local across, landed = x, nil
				local side = x < piece.x and 1 or -1
				for step = 1, 48 do
					local time = step * 0.025
					local y = feet + JUMP * time - GRAVITY * time * time / 2
					if time > hold and (piece.x - across) * side > 0.4 then
						across += side * WALK * 0.97 * 0.025
					end
					local top = topOf(piece, across, time + (later or 0), wide and 0.9 or 0.6)
					if top then
						local up = JUMP - GRAVITY * time
						if y < top - 0.5 then
							break -- into its side, or under it
						elseif up < 0 and y <= top + 0.05 then
							landed = math.abs(across - piece.x)
							break
						end
					end
					if y < feet - 22 then
						break
					end
				end
				if landed then
					-- well onto it is better than onto its rim
					local rim = piece.half - landed
					if not best or rim > best.rim then
						best = { hold = hold, rim = rim }
					end
				end
			end
			return best
		end
		-- ── The recorded climbs ──
		local runs = {}
		pcall(function()
			local saved = httpService:JSONDecode(readfile(FILE))
			if type(saved) == "table" then
				for _, run in ipairs(saved) do
					if type(run) == "table" and type(run.points) == "table" and #run.points > 40 and type(run.took) == "number" then
						table.insert(runs, run)
					end
				end
			end
		end)
		table.sort(runs, function(a, b)
			return a.took < b.took
		end)
		local zero, watching = nil, {}
		local function record(now)
			for _, player in ipairs(playersService:GetPlayers()) do
				local inRound = player:FindFirstChild("inround")
				local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if body and inRound and inRound.Value then
					local one = watching[player]
					if not one then
						one = { lane = laneOf(body.Position), points = {} }
						watching[player] = one
					end
					if not one.done then
						local place, last = body.Position, one.points[#one.points]
						local time = now - zero
						if not last or time - last[1] >= 0.045 then
							local rising = body.AssemblyLinearVelocity.Y
							local jumped = rising > 30 and (one.rising or 0) < 25
							one.rising = rising
							-- (Seen once it is under way: the takeoff was at the look before.)
							if jumped and last then
								last[5], jumped = 1, false
							end
							table.insert(one.points, { math.floor(time * 100) / 100, math.floor((place.X - one.lane.x) * 100) / 100, math.floor(place.Y * 100) / 100, math.floor((place.Z - depth) * 100) / 100, jumped and 1 or nil })
						end
						if place.Y > wallTop + 2 and place.Z < depth - 6 then
							one.done = true
							local run = { took = math.floor(time * 100) / 100, by = player.Name, at = os.time(), points = one.points, rate = first and first.rate and math.floor(first.rate * 1000) / 1000 or nil }
							log(("Castle Climb: %s got over the top %.1fs after the lifts started (best kept: %s)"):format(player.Name, run.took, runs[1] and ("%.1fs by %s"):format(runs[1].took, tostring(runs[1].by)) or "none"))
							table.insert(runs, run)
							table.sort(runs, function(a, b)
								return a.took < b.took
							end)
							while #runs > 3 do
								table.remove(runs)
							end
							pcall(function()
								writefile(FILE, httpService:JSONEncode(runs))
							end)
						end
					end
				end
			end
		end
		-- (Goes on after I am over or out: the others are still climbing.)
		task.spawn(function()
			local ends = os.clock() + 150
			local base = first and first.body.Position.Y
			while EM.alive and model.Parent and os.clock() < ends and (EM.round == nil or EM.round == round) do
				if not zero and first and first.body.Parent and math.abs(first.body.Position.Y - base) > 0.12 then
					zero = os.clock()
				end
				if zero then
					record(os.clock())
				end
				task.wait()
			end
		end)
		---Where a recorded climb was at this lift time.
		local function placeOf(run, time)
			local points = run.points
			local low, high = 1, #points
			if time <= points[1][1] or time >= points[high][1] then
				return nil
			end
			while high - low > 1 do
				local middle = math.floor((low + high) / 2)
				if points[middle][1] <= time then
					low = middle
				else
					high = middle
				end
			end
			local a, b = points[low], points[high]
			local share = (time - a[1]) / math.max(b[1] - a[1], 0.001)
			return Vector3.new(lane.x + a[2] + (b[2] - a[2]) * share, a[3] + (b[3] - a[3]) * share, depth + a[4] + (b[4] - a[4]) * share), low
		end
		-- With nothing to copy yet it only watches: the lifts it can work out, but how to get from a
		-- turning square onto the block beside it is not settled, and a fall there costs the race.
		local learning = #runs == 0
		if learning then
			log("Castle Climb: no climb to copy yet; this round is yours, whoever gets over the top first is learned")
		end
		local copying, lastJump, jumps, copied, planned, falls, copyJumps = nil, 0, 0, 0, 0, 0, {}
		local flight, highest, lastAt, running, waitOn, waitFrom = nil, 0, 1, nil, 0, os.clock()
		while round.live() do
			local body, human = root(), humanoid()
			local now = os.clock()
			watch(now)
			if learning then
				round.detail = "learning this one from whoever gets over the top: yours to climb"
			elseif body and human and human.Health > 0 and not Move.yours() then
				local here = body.Position
				local feet = here.Y - human.HipHeight - body.Size.Y / 2
				WALK = human.WalkSpeed
				JUMP = (human.UseJumpPower and human.JumpPower or math.sqrt(2 * GRAVITY * human.JumpHeight))
				local grounded = human.FloorMaterial ~= Enum.Material.Air
				highest = math.max(highest, feet)
				-- 1. The recorded climbs, the fastest first, if I am where it was at this moment.
				local time = zero and now - zero
				if time then
					if copying then
						local place = placeOf(copying, time)
						if not place or (place - here).Magnitude > 6 then
							if place then
								log(("Castle Climb: lost %s's climb at %.1fs, %.1f studs off, at height %d"):format(tostring(copying.by), time, (place - here).Magnitude, here.Y))
							end
							copying = nil
						end
					end
					if not copying and grounded then
						for _, run in ipairs(runs) do
							local place = placeOf(run, time)
							if place and (place - here).Magnitude < 2.6 and (not run.rate or not first or not first.rate or math.abs(run.rate - first.rate) < 0.06) then
								copying = run
								break
							end
						end
					end
				end
				if here.Y > wallTop + 1.5 then
					-- On the wall: over it.
					Move.to(Vector3.new(here.X, here.Y, depth - 40))
					round.detail = "on top of the wall"
				elseif copying then
					copied += 1
					flight = nil
					local ahead = placeOf(copying, time + 0.12) or placeOf(copying, time)
					Move.to(Vector3.new(ahead.X, here.Y, ahead.Z))
					local _, index = placeOf(copying, time + 0.05)
					for at = math.max(index - 5, 1), index do
						if copying.points[at][5] and not copyJumps[copying.points[at]] then
							if Move.leap(human) then
								copyJumps[copying.points[at]] = true
								jumps += 1
							end
						end
					end
					round.detail = ("copying %s's climb (%.1fs) at %.1fs"):format(tostring(copying.by), copying.took, time)
				else
					-- 2. Worked out. Which piece am I on?
					planned += 1
					local on = 0
					for index, piece in ipairs(pieces) do
						local top = topOf(piece, here.X, 0, 1)
						if top and math.abs(top - feet) < (piece.kind == "square" and 2.5 or 1.6) and math.abs(here.X - piece.x) < 9 then
							on = index
						end
					end
					if grounded then
						if on < lastAt - 1 then
							falls += 1
						end
						lastAt = on
						flight = flight and now - flight.at < 0.2 and flight or nil
					end
					if flight then
						-- Over it once I have risen enough (or straight away, as worked out).
						local x = here.X
						local piece = flight.piece
						local side = x < piece.x and 1 or -1
						-- Over it only if I am above its top by the time I reach its side; until then
						-- beside it.
						local clear = flight.wide or topOf(piece, x, 0, 0.8) ~= nil
						if not clear then
							clear = true
							local rise = body.AssemblyLinearVelocity.Y
							for step = 1, 24 do
								local time = step * 0.025
								local top = topOf(piece, x + side * WALK * time, time, 0.8)
								if top then
									clear = feet + rise * time - GRAVITY * time * time / 2 > top - 0.2
									break
								end
							end
						end
						if clear then
							x = piece.x
						end
						Move.to(Vector3.new(x, here.Y, flight.z or z))
						round.detail = "jumping to " .. flight.piece.name
					elseif grounded or on > 0 then
						local mineNow, nextOne = pieces[on], pieces[on + 1]
						-- (A jump really rises at 1.05 of JumpPower. Counted on in full only from the fixed
						-- blocks, which stand just that far apart, or after a long wait.)
						if on ~= waitOn then
							waitOn, waitFrom = on, now
						end
						JUMP *= (mineNow and mineNow.kind == "still" or now - waitFrom > 9) and 1.05 or mineNow and mineNow.kind == "square" and 0.99 or 1.02
						if not nextOne then
							-- The last square: up onto the wall behind it.
							Move.to(Vector3.new(mineNow and mineNow.x or here.X, here.Y, feet > wallTop - 6.3 and depth - 20 or z))
							if feet > wallTop - 6.3 and Move.leap(human) then
								jumps += 1
							end
							round.detail = "last jump, onto the wall"
						else
							-- (B3 to B4 is 10 studs of nothing: from the very edge onto the very edge.)
							local wide = mineNow and math.abs(nextOne.x - mineNow.x) - mineNow.half - nextOne.half > 5
							-- That one needs a running start: begun a moment early, for how things will be then.
							local edge, best = nil, nil
							if wide then
								local side = nextOne.x > mineNow.x and 1 or -1
								edge = mineNow.x + side * (mineNow.half + 0.7)
								local run = math.max((edge - here.X) * side, 0) / WALK
								if running and now - running > 0.6 then
									running = nil
								end
								if running then
									if (edge - here.X) * side < 0.35 then
										best = { hold = 0, rim = 0 }
									end
								elseif (here.X - mineNow.x) * side < 0.2 then
									run += 0.07
									local then_ = topOf(mineNow, mineNow.x, run, 0)
									if then_ and tryJump(edge, then_, nextOne, true, run) then
										running = now
									end
								end
							else
								running = nil
								best = tryJump(here.X, feet, nextOne)
							end
							if best and best.rim > (wide and -0.85 or 0.4) and (nextOne.kind == "still" or nextOne.rate) and now - lastJump > 0.3 and Move.leap(human) then
								lastJump, running = now, nil
								jumps += 1
								flight = { piece = nextOne, at = now, hold = best.hold, wide = wide }
							else
								-- Ready at the side the next one is on.
								local x = nextOne.x
								if mineNow then
									local side = nextOne.x > mineNow.x and 1 or -1
									local span = mineNow.kind == "square" and 2.5 or math.max(mineNow.half - 0.5, 0.5)
									x = mineNow.x + side * math.min(span, math.abs(nextOne.x - mineNow.x))
									if wide then
										x = running and edge + side * 3 or mineNow.x - side * 0.6
									end
								else
									local side = here.X > nextOne.x and 1 or -1
									x = nextOne.x + side * (nextOne.half + 1.6)
								end
								Move.to(Vector3.new(x, here.Y, z))
							end
							round.detail = ("on %s, waiting to jump to %s"):format(mineNow and mineNow.name or "the ground", nextOne.name)
						end
					end
				end
			elseif body then
				copying, flight = nil, nil
			end
			task.wait()
		end
		log(("Castle Climb: highest %d of %d, %d jumps, fell back %d times, copied for %d looks, worked out for %d; runs kept: %d%s"):format(highest, wallTop, jumps, falls, copied, planned, #runs, (function()
			local turns = {}
			for _, piece in ipairs(pieces) do
				if piece.rate and (piece == first or piece.kind == "square") then
					table.insert(turns, ("%s %.2f"):format(piece.name, piece.rate))
				end
			end
			return #turns > 0 and "; turning at " .. table.concat(turns, ", ") or ""
		end)()))
	end

	-- Backforth Dash. USER 22 Dec 03:03: "make a handler for this too. lots of obstacles to avoid and
	-- stuff make sure it's done right". Run from one zone (`zone1` / `zone2`, each with a `touchpart`)
	-- to the other and back as often as time allows, over platforms standing in deadly `water`. The
	-- platforms change all the time (sinkable ones go down under you, others tip and drop, new ones
	-- rise, planks fall), and there are a turning sweeper, red bullets, spike towers, cannonballs,
	-- jumping piranhas and shocking strips. Nothing is known in advance, so nothing is: four times a
	-- second every level top that is up right now is read, and the shortest chain of jumps over them
	-- to the zone is worked out, leaving out what is sinking, spiked, or under a cannonball. Then:
	-- run to the edge, look whether the landing will be clear when I get there, jump at the very
	-- edge, and steer for the landing as it moves. A low danger coming at me on a platform is hopped.
	EM.handlers["Backforth Dash"] = function(round)
		local model = round.model
		local zones = {}
		for _, name in ipairs({ "zone1", "zone2" }) do
			local zone = model:FindFirstChild(name, true) or model:WaitForChild(name, 4)
			local touch = zone and zone:FindFirstChild("touchpart", true)
			if touch then
				local arrow = zone:FindFirstChild("arrow", true)
				table.insert(zones, { name = name, touch = touch, arrow = arrow and arrow:IsA("BasePart") and arrow or nil })
			end
		end
		if #zones < 2 then
			log("Backforth Dash: the two zones were not found; left to you")
			return
		end
		local water
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") and part.Name == "water" then
				water = part
				break
			end
		end
		local waterTop = water and water.Position.Y + water.Size.Y / 2 or -math.huge
		local middle = (zones[1].touch.Position + zones[2].touch.Position) / 2
		local span = flat(zones[1].touch.Position - zones[2].touch.Position).Magnitude
		local only = RaycastParams.new()
		only.FilterType = Enum.RaycastFilterType.Include
		only.FilterDescendantsInstances = { model }
		only.RespectCanCollide = true
		local function inZone(place, zone)
			local inside = zone.touch.CFrame:PointToObjectSpace(place)
			local half = zone.touch.Size / 2
			return math.abs(inside.X) < half.X + 1 and math.abs(inside.Y) < half.Y + 4 and math.abs(inside.Z) < half.Z + 1
		end
		local dangers = EM.makeDangers({
			reach = 70,
			each = function(add)
				for _, thing in ipairs(model:GetDescendants()) do
					if thing:IsA("TouchTransmitter") and thing.Parent and thing.Parent:IsA("BasePart") then
						local part = thing.Parent
						if part ~= water and part.Name ~= "touchpart" and part.Name ~= "Ro" and not part.Name:find("^water") and part.Size.X * part.Size.Z < 1500 then
							add(part, part.Name)
						end
					elseif thing.Name == "cannonball" and thing:IsA("BasePart") and thing.Transparency < 0.9 then
						add(thing, "cannonball")
					end
				end
			end,
		})
		-- 1. The tops that can be stood on now.
		local tops, seenTop, fell = {}, {}, {}
		local function readTops(now, feet)
			tops = {}
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide and flat(part.Position - middle).Magnitude < span * 0.5 + 40 then
					local size, frame = part.Size, part.CFrame
					-- Which of its sides is up, and is it level?
					local upX, upY, upZ = math.abs(frame.RightVector.Y), math.abs(frame.UpVector.Y), math.abs(frame.LookVector.Y)
					local tall, wideAxis, longAxis, wide, long
					if upY > 0.97 then
						tall, wideAxis, longAxis, wide, long = size.Y, frame.RightVector, frame.LookVector, size.X, size.Z
					elseif upX > 0.97 then
						tall, wideAxis, longAxis, wide, long = size.X, frame.UpVector, frame.LookVector, size.Y, size.Z
					elseif upZ > 0.97 then
						tall, wideAxis, longAxis, wide, long = size.Z, frame.RightVector, frame.UpVector, size.X, size.Y
					end
					if tall and wide >= 1.8 and long >= 1.8 and wide * long >= 12 then
						local top = part.Position.Y + tall / 2
						if top > waterTop + 4 and math.abs(top - feet) < 14 then
							local before = seenTop[part]
							local drop, vel = 0, Vector3.zero
							if before and now - before.at > 0.05 then
								drop = (top - before.top) / (now - before.at)
								vel = flat(part.Position - before.place) / (now - before.at)
								-- (Put back to its start: how it moves from here is not known yet.)
								if vel.Magnitude > 60 then
									vel, before = Vector3.zero, nil
								end
							elseif before then
								drop, vel = before.drop, before.vel
							end
							seenTop[part] = { at = now, top = top, drop = drop, vel = vel, place = part.Position }
							-- One look says nothing about whether it moves: from the second look on.
							local known = before ~= nil
							table.insert(tops, { known = known, part = part, top = top, a = wideAxis, b = longAxis, ha = wide / 2, hb = long / 2, at = Vector3.new(part.Position.X, top, part.Position.Z), drop = drop, vel = vel, moving = vel.Magnitude > 2, thin = math.min(wide, long) < 3.5 })
						end
					end
				end
			end
			-- Out: spiked or struck tops, and tops hidden under another one.
			for index = #tops, 1, -1 do
				local one = tops[index]
				local bad = not one.known
				for part, danger in pairs(dangers.all) do
					local to = part.Position - one.at
					if not danger.turn or danger.name == "spike" then
						if danger.name == "spike" and math.abs(to.Y) < 2.5 and math.abs(to:Dot(one.a)) < one.ha and math.abs(to:Dot(one.b)) < one.hb then
							bad = true
							break
						end
					end
					if danger.name == "cannonball" and to.Y > 0 and flat(to).Magnitude < 7 + math.min(one.ha, one.hb) and to.Y / math.max(-danger.vel.Y, 20) < 1.4 then
						bad = true
						break
					end
				end
				if not bad then
					local hit = workspace:Raycast(one.at + Vector3.new(0, 3.5, 0), Vector3.new(0, -4.2, 0), only)
					if hit and hit.Position.Y > one.top + 1.2 then
						bad = true
					end
				end
				if bad then
					table.remove(tops, index)
				end
			end
			for part in pairs(seenTop) do
				if not part.Parent then
					seenTop[part] = nil
				end
			end
		end
		---The point of a top nearest to a place, kept `inset` in from its edges.
		local function nearest(one, place, inset)
			local to = place - one.at
			local ha, hb = math.max(one.ha - inset, 0.15), math.max(one.hb - inset, 0.15)
			local x, z = math.clamp(to:Dot(one.a), -ha, ha), math.clamp(to:Dot(one.b), -hb, hb)
			return one.at + one.a * x + one.b * z
		end
		---The closest pair of places between two tops: where to leave the one, where to land on the other.
		local function pair(from, to, start)
			-- (The body may hang over an edge by nearly a stud at both ends: from the very edge, onto the
			-- very edge. What is aimed at is further in; the gap is what has to be carried.)
			local leave = nearest(from, start or to.at, 0)
			local land
			for _ = 1, 6 do
				land = nearest(to, leave, 0)
				leave = nearest(from, land, 0)
			end
			-- (They run side by side: leave from beside where I am.)
			if start then
				local mine = nearest(from, start, 0)
				local other = nearest(to, mine, 0)
				if flat(other - mine).Magnitude < flat(land - leave).Magnitude + 0.15 then
					leave, land = mine, other
				end
			end
			return leave, nearest(to, leave, 1.3), flat(land - leave).Magnitude
		end
		local function under(place)
			local best, bestGap
			for _, one in ipairs(tops) do
				local to = place - one.at
				if math.abs(to:Dot(one.a)) <= one.ha + 1 and math.abs(to:Dot(one.b)) <= one.hb + 1 and to.Y > 0 and to.Y < 7 then
					if not bestGap or to.Y < bestGap then
						best, bestGap = one, to.Y
					end
				end
			end
			return best
		end
		local jumpSpeed, walk, gravity = 50, 16, workspace.Gravity
		---How far a jump carries onto something `rise` higher (nil: cannot get up there).
		local function carry(rise)
			local under2 = jumpSpeed * jumpSpeed - 2 * gravity * rise
			if under2 < 0 then
				return nil
			end
			local air = (jumpSpeed + math.sqrt(under2)) / gravity
			return walk * air * 0.97, air
		end
		-- 2. The way: cheapest chain of tops from the one I am on to the zone.
		local function route(from, zone, here)
			local cost, back, link, done = { [from] = 0 }, {}, {}, {}
			while true do
				local current
				for one, price in pairs(cost) do
					if not done[one] and (not current or price < cost[current]) then
						current = one
					end
				end
				if not current then
					return nil
				end
				done[current] = true
				if inZone(current.at + Vector3.new(0, 3, 0), zone) then
					local chain = {}
					while current ~= from do
						table.insert(chain, 1, link[current])
						current = back[current]
					end
					return chain
				end
				local start = current == from and here or link[current].land
				-- (A top that moves is taken where it will be when I am on it.)
				local base = current ~= from and link[current].seen or current
				for _, other in ipairs(tops) do
					if not done[other] and (other.moving or flat(other.at - base.at).Magnitude < 34 + other.ha + other.hb) then
						local rise = other.top - current.top
						local far = carry(rise + 0.1)
						local leave, land, gap = pair(base, other, start)
						local seen, patience = nil, 0
						if other.moving then
							-- It passes by: the first moment in the next seconds it is near enough.
							for ahead = 0.3, 5, 0.15 do
								local there = table.clone(other)
								there.at = other.at + other.vel * ahead
								local leaveThen, landThen, gapThen = pair(base, there, start)
								if gapThen < gap - 0.05 then
									leave, land, gap, seen, patience = leaveThen, landThen, gapThen, there, ahead
									if far and gap <= far * 0.8 then
										break
									end
								end
							end
						end
						local step = gap < 1 and math.abs(rise) < 1.6 and not other.moving
						if (step or (far and gap <= far + 1)) and rise > -9 then
							local price = cost[current] + flat(leave - start).Magnitude + gap + 3
							-- Going down already, thin, or a jump near the limit: only if it must be.
							if other.drop < -0.6 then
								price += 60
							elseif other.top < zone.touch.Position.Y - 9 then
								price += 12
							end
							price += other.thin and 9 or 0
							price += far and not step and gap > far * 0.9 and 8 or 0
							price += patience * 9 + (other.moving and 6 or 0)
							price += (fell[other.part] or 0) * 10
							if not cost[other] or price < cost[other] then
								cost[other], back[other] = price, current
								link[other] = { from = current, to = other, leave = leave, land = land, gap = gap, step = step, rise = rise, seen = seen }
							end
						end
					end
				end
			end
		end
		---Will a place be free of dangers around `ahead` seconds from now?
		local function free(place, ahead)
			for part, danger in pairs(dangers.all) do
				if danger.name ~= "spike" then
					for _, when in ipairs({ ahead - 0.12, ahead, ahead + 0.15 }) do
						if dangers.covers(part, danger, place + Vector3.new(0, 3, 0), math.max(when, 0), 1.3) then
							return false, danger.name
						end
					end
				end
			end
			return true
		end
		local goal, crossings, jumps, hops, waits, falls, lastDeath = nil, 0, 0, 0, 0, 0, nil
		local plan, plannedAt, flight, waitSince, stuckAt, stuckSpot = nil, -9, nil, nil, os.clock(), nil
		local lastTop, hopTo, onGround, wasHealth, wasHuman
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human and human.Health > 0 then
				local here = part.Position
				local feet = here.Y - (human.HipHeight > 0 and human.HipHeight + part.Size.Y / 2 or 3)
				jumpSpeed = human.UseJumpPower and human.JumpPower or math.sqrt(2 * gravity * human.JumpHeight)
				walk = human.WalkSpeed
				local lag = math.clamp(localPlayer:GetNetworkPing() * 2, 0.03, 0.2)
				dangers.look(now)
				if wasHealth and human == wasHuman and human.Health < wasHealth - 1 then
					local close, closest
					for thing, danger in pairs(dangers.all) do
						local gap = thing.Parent and (thing.Position - here).Magnitude
						if gap and (not closest or gap < closest) then
							close, closest = danger.name, gap
						end
					end
					log(("Backforth Dash: health %d -> %d at (%d, %d, %d), doing: %s; nearest danger %s at %.1f"):format(wasHealth, human.Health, here.X, here.Y, here.Z, tostring(round.detail), tostring(close), closest or 0))
				end
				wasHealth, wasHuman = human.Health, human
				-- Which way now? The lit arrow says; else the other zone than the one last stood in.
				for index, zone in ipairs(zones) do
					if inZone(here, zone) then
						if goal == zone then
							crossings += 1
							goal, plan = nil, nil
						end
						if not goal then
							goal = zones[3 - index]
						end
					end
				end
				local one, two = zones[1].arrow, zones[2].arrow
				if one and two and (one.Transparency < 0.5) ~= (two.Transparency < 0.5) then
					local lit = one.Transparency < 0.5 and zones[1] or zones[2]
					if lit ~= goal and not inZone(here, lit) then
						goal, plan = lit, nil
					end
				end
				if not goal then
					goal = flat(zones[1].touch.Position - here).Magnitude > flat(zones[2].touch.Position - here).Magnitude and zones[1] or zones[2]
				end
				local standing = human.FloorMaterial ~= Enum.Material.Air
				if standing then
					onGround = round.detail
				end
				if standing and flight and now - flight.at > 0.25 then
					flight = nil
					plan = nil
				end
				if hopTo and (standing and now - hopTo.at > 0.25 or now - hopTo.at > 1) then
					hopTo = nil
				end
				if not standing then
					-- In the air: over the landing, where it is now and is going.
					if flight then
						local onto, target = flight.to, flight.land
						if onto.moving then
							-- (Its front end was aimed at; keep the same spot of it.)
							target = flight.land + flat(onto.part.Position - flight.was) - onto.vel * math.min(now - flight.at, flight.air)
						elseif onto.part.Parent then
							target = nearest({ at = Vector3.new(onto.part.Position.X, onto.top, onto.part.Position.Z), a = onto.a, b = onto.b, ha = onto.ha, hb = onto.hb }, flight.land, 1.3)
						end
						Move.to(Vector3.new(target.X, here.Y, target.Z))
						round.detail = ("jumping to %s, %d studs"):format(flight.to.part.Name, flat(target - here).Magnitude)
					elseif hopTo then
						Move.to(hopTo.place)
					else
						-- Stepped or knocked off: the nearest top still under me.
						readTops(now, feet)
						local best, bestGap
						for _, top in ipairs(tops) do
							if top.top < feet + 1 then
								local spot = nearest(top, here, 1)
								local gap = flat(spot - here).Magnitude
								if not bestGap or gap < bestGap then
									best, bestGap = spot, gap
								end
							end
						end
						if best then
							Move.to(Vector3.new(best.X, here.Y, best.Z))
						end
						round.detail = "in the air, steering for the nearest top"
					end
				else
					if not plan or now - plannedAt > 0.25 and now > (plan.sure or 0) then
						plannedAt = now
						readTops(now, feet)
						local mineTop = under(here)
						lastTop = mineTop or lastTop
						plan = mineTop and route(mineTop, goal, here) or nil
						if plan then
							plan.on = mineTop
						end
					end
					local nextStep = plan and plan[1]
					if plan and plan.on and plan.on.moving and plan.on.part.Parent then
						local at = plan.on.part.Position
						plan.on.at = Vector3.new(at.X, plan.on.top, at.Z)
					end
					if inZone(here, goal) then
						round.detail = "in the zone"
						plan = nil
					elseif plan and not nextStep then
						-- On the zone's own floor already: into its middle.
						Move.to(Vector3.new(goal.touch.Position.X, here.Y, goal.touch.Position.Z))
					elseif nextStep then
						-- The landing as it will be when I come down on it.
						local onto = nextStep.to
						local _, airThen = carry(nextStep.rise)
						if onto.part.Parent then
							local edgeThen = flat(nextStep.leave - here).Magnitude
							local live = table.clone(onto)
							live.at = Vector3.new(onto.part.Position.X, onto.top, onto.part.Position.Z) + onto.vel * ((onto.moving and math.min(edgeThen, 3) / walk or 0) + (airThen or 0.5))
							if onto.moving then
								-- (On its front end: it slides on under me while I cross it.)
								local ahead = onto.vel.Unit
								local lead = math.abs(ahead:Dot(onto.a)) * onto.ha + math.abs(ahead:Dot(onto.b)) * onto.hb - 0.7
								local across = nearest(live, here, 0.9) - live.at
								nextStep.land = live.at + across - ahead * across:Dot(ahead) + ahead * math.max(lead, 0)
								nextStep.leave = nearest(plan.on, nextStep.land, 0)
							end
						end
						local toLand = flat(nextStep.land - here)
						local way = toLand.Magnitude > 0.1 and toLand.Unit or Vector3.zAxis
						local toLeave = flat(nextStep.leave - here)
						local _, air = carry(nextStep.rise)
						air = air or 0.5
						if nextStep.step then
							Move.to(Vector3.new(nextStep.land.X, here.Y, nextStep.land.Z))
							if nextStep.rise > 0.9 and toLand.Magnitude < 4 then
								Move.jump()
							end
							round.detail = "walking over to " .. nextStep.to.part.Name
						else
							-- How far from here to the edge along the way to the landing?
							local edge = 0
							for reach = 0.15, 6, 0.15 do
								local ahead = here + way * reach
								local to = ahead - plan.on.at
								if math.abs(to:Dot(plan.on.a)) <= plan.on.ha and math.abs(to:Dot(plan.on.b)) <= plan.on.hb then
									edge = reach
								elseif edge > 0 or reach > 1.6 then
									-- (Just come down on the near rim I am still outside it: its far edge counts.)
									break
								end
							end
							local far = carry(nextStep.rise + 0.3) or 0
							-- (The aim is 1.3 in from the edge; the last of that is a bonus, not needed.)
							local inReach = toLand.Magnitude <= far + (onto.moving and 1.9 or 2.7)
							if onto.moving and not inReach and toLand.Magnitude - edge > far + 1.8 then
								-- Not here yet: stand ready at the edge.
								waits += 1
								-- Where its track passes closest to me, a run-up back from the edge: what
								-- moves nearly as fast as I walk is met, not chased.
								local ahead = onto.vel.Unit
								local track = onto.at + ahead * flat(here - onto.at):Dot(ahead)
								local ready = nearest(plan.on, track, math.min(plan.on.ha, plan.on.hb) > 3 and 3 or 1.2)
								Move.to(Vector3.new(ready.X, here.Y, ready.Z))
								round.detail = ("standing ready for the %s, %d studs off"):format(onto.part.Name, toLand.Magnitude)
							end
							local held = onto.moving and not inReach and toLand.Magnitude - edge > far + 1.8
							local clear, what = free(nextStep.land, edge / walk + air * 0.9 + lag)
							local sinking = plan.on.moving or plan.on.drop < -0.4 or feet < goal.touch.Position.Y - 12
							if held then
								waitSince = nil
							elseif plan.on.moving and edge > 0.3 and toLand.Magnitude > far + 2 then
								-- On something that slides away under me: with it, and to its edge.
								Move.to(here + way * 6)
								round.detail = "crossing the " .. plan.on.part.Name
							elseif not clear and not sinking and (not waitSince or now - waitSince < 4) and edge < 3 then
								waitSince = waitSince or now
								waits += 1
								Move.to(here)
								round.detail = ("waiting for the %s before the jump to %s"):format(what, nextStep.to.part.Name)
							else
								if clear then
									waitSince = nil
								end
								-- The run-up to something that moves has begun: no second thoughts at the edge.
								if (onto.moving or plan.on.moving) and not plan.sure then
									plan.sure = now + 0.45
								end
								if (edge <= 0.3 or plan.on.moving and toLand.Magnitude <= far + 2) and inReach then
									-- At the edge, and it carries: go.
									Move.to(here + way * 9)
									local pace = part.AssemblyLinearVelocity
									local along = Vector3.new(pace.X, 0, pace.Z):Dot(way)
									if not Move.yours() and (along > walk * 0.45 or toLand.Magnitude < 5 or edge < 0.3) and Move.leap(human) then
										jumps += 1
										flight = { to = nextStep.to, land = nextStep.land, at = now, air = air, was = nextStep.to.part.Position }
									end
								elseif edge <= 0.3 and not plan.on.moving then
									-- At the edge with too far to go: back from it, not over it.
									Move.to(here - way * 1.5)
								elseif toLeave.Magnitude < 3 or inReach then
									Move.to(here + way * 6)
								else
									Move.to(Vector3.new(nextStep.leave.X, here.Y, nextStep.leave.Z))
								end
								round.detail = ("to %s: %.1f studs to the edge, %.1f to the landing (a jump carries %.1f), %d jumps left"):format(nextStep.to.part.Name, edge, toLand.Magnitude, far, #plan)
							end
						end
					else
						-- No chain of jumps right now. In a zone or on something steady: wait for one.
						waits += 1
						if lastTop and lastTop.part.Parent then
							local rest = nearest(lastTop, here, 1)
							if flat(rest - here).Magnitude > 1.5 then
								Move.to(Vector3.new(rest.X, here.Y, rest.Z))
							end
						end
						round.detail = ("no way over just now (%d tops up): waiting"):format(#tops)
					end
					-- Something low is about to sweep the place I am at: hop, and come down here.
					if not flight and not hopTo then
						for thing, danger in pairs(dangers.all) do
							if danger.name ~= "spike" and thing.Parent and thing.Position.Y < feet + 3 and thing.Position.Y > feet - 2 then
								local pace = part.AssemblyLinearVelocity
								local hit = false
								-- (A strip that lies still only matters while I am walking onto it, not once
								-- it is behind me.)
								local still = not danger.turn
								local rest = flat(thing.CFrame:PointToWorldSpace(Vector3.new(
									math.clamp(thing.CFrame:PointToObjectSpace(here).X, -thing.Size.X / 2, thing.Size.X / 2), 0,
									math.clamp(thing.CFrame:PointToObjectSpace(here).Z, -thing.Size.Z / 2, thing.Size.Z / 2))) - here)
								for _, ahead in ipairs({ 0.05, 0.12, 0.2 }) do
									local place = Vector3.new(here.X + pace.X * (ahead + lag), here.Y, here.Z + pace.Z * (ahead + lag))
									if still and rest.Magnitude > 0.5 and rest:Dot(Vector3.new(pace.X, 0, pace.Z)) < 1 then
										break
									end
									if dangers.covers(thing, danger, place, still and 0 or ahead + lag, still and 0.7 or 1.1) then
										hit = true
										break
									end
								end
								if hit and Move.leap(human) then
									hops += 1
									local on = plan and plan.on or lastTop
									local place = here
									if on and on.part.Parent then
										local way2 = Vector3.new(pace.X, 0, pace.Z)
										if still and way2.Magnitude <= 2 then
											-- Standing on it: off it, towards where I want to go.
											way2 = nextStep and flat(nextStep.leave - here) or flat(goal.touch.Position - here)
										end
										local over = here + (way2.Magnitude > 2 and way2.Unit * 3.4 or way2)
										place = nearest(on, over, 1)
									end
									hopTo = { at = now, place = Vector3.new(place.X, here.Y, place.Z) }
									Move.to(hopTo.place)
									break
								end
							end
						end
					end
				end
				if here.Y < waterTop + 6 and lastDeath ~= human then
					lastDeath = human
					falls += 1
					if flight then
						fell[flight.to.part] = (fell[flight.to.part] or 0) + 1
					end
					log(("Backforth Dash: in the water at (%d, %d), doing: %s; %s"):format(here.X, here.Z, tostring(round.detail), flight and ("jumped %.2fs before for %s, landing (%d, %d), top then %.1f now %.1f"):format(now - flight.at, flight.to.part.Name, flight.land.X, flight.land.Z, flight.to.top, flight.to.part.Parent and flight.to.part.Position.Y or 0) or "no jump; last on the ground: " .. tostring(onGround)))
					flight = nil
				end
				if not stuckSpot or (here - stuckSpot).Magnitude > 2 then
					stuckSpot, stuckAt = here, now
				elseif now - stuckAt > 5 and standing and not waitSince and not inZone(here, zones[1]) and not inZone(here, zones[2]) then
					stuckAt, plan = now, nil
					Move.jump()
				end
			else
				flight, plan = nil, nil
			end
			runService.Heartbeat:Wait()
		end
		log(("Backforth Dash (%s): %d crossings, %d jumps, %d hops over dangers, %d falls, waited %d looks"):format(tostring(val("mapname", "")), crossings, jumps, hops, falls, waits))
	end

	-- Monster Melee. USER 22 Dec 03:01: "make a handler for monster melee too". A boss (`boss`, its
	-- health an attribute, no Humanoid) and its creatures (`minions`, `eggs`) against everyone, with a
	-- ray gun that hits at once wherever Mouse.Hit points (hold the left button). Two halves:
	--  * Aim: the gun aim (right button held, as in every gun round) now knows these creatures; it
	--    does not shoot for you.
	--  * Moving: at 40 to 75 studs from the boss, off every place something is about to land
	--    (`bolts`, `CrystalBomb`, falling platforms by their `Shadow`, pools and webs), and hopping
	--    what runs along the ground (`buster`, `Wave`, `Saw`). Your own movement keys win.
	EM.handlers["Monster Melee"] = function(round)
		local model = round.model
		-- em-189, from the round's own script: a bolt hits within 7 studs of where it lands (its
		-- `velocity` and `gravity` are written on it), a CrystalBomb within 6, a `saw` runs on with its
		-- `Velocity` and hits by touch. `buster`s come in three volleys, one aimed at each player.
		local LANDS = { bolt = 9.5, CrystalBomb = 9.5, missile = 11, spitPool = 8, Spiderweb = 8, IceStalag = 10, Flame = 8, AtkCrystal = 9, NodeLevl = 7, NodeDiag = 7 }
		local RUNS = { buster = true, Wave = true, Saw = true, saw = true }
		local folders = { "bolts", "pillars", "Projectiles", "minions", "eggs" }
		local things = EM.makeDangers({
			reach = 160,
			each = function(add)
				for _, name in ipairs(folders) do
					local folder = model:FindFirstChild(name)
					for _, thing in ipairs(folder and folder:GetChildren() or {}) do
						if thing:IsA("BasePart") and (LANDS[thing.Name] or RUNS[thing.Name]) then
							add(thing)
						end
						local shadow = name == "pillars" and thing:FindFirstChild("Shadow")
						if shadow and shadow:IsA("BasePart") then
							add(shadow, "Shadow")
						end
					end
				end
				for _, thing in ipairs(model:GetChildren()) do
					-- (The originals are kept far below the floor.)
					if thing:IsA("BasePart") and (LANDS[thing.Name] or RUNS[thing.Name]) and thing.Position.Y > -40 then
						add(thing)
					end
				end
			end,
		})
		-- USER 22 Dec 03:18: "it doesn't show me actually firing bullets at it?". The gun draws its own
		-- shots while the LEFT button is held; counted here, with how long each button was held.
		local shotsOut, leftHeld, rightHeld, lastLook = 0, 0, 0, os.clock()
		-- (A shot is on me in half a second: known the moment it appears, not at the next listing.)
		local news = {}
		for _, name in ipairs({ "bolts", "Projectiles", "pillars" }) do
			local folder = model:FindFirstChild(name)
			if folder then
				table.insert(news, folder.ChildAdded:Connect(function(thing)
					if thing.Name == "Bullet" and thing:IsA("BasePart") then
						local tool = character() and character():FindFirstChildOfClass("Tool")
						local handle = tool and tool:FindFirstChild("Handle")
						if handle and (thing.Position - handle.Position).Magnitude < 14 then
							shotsOut += 1
						end
					end
					if LANDS[thing.Name] or RUNS[thing.Name] or name == "pillars" then
						things.listedAt = 0
					end
				end))
			end
		end
		local walls = RaycastParams.new()
		walls.FilterType = Enum.RaycastFilterType.Include
		walls.FilterDescendantsInstances = { model:FindFirstChild("Map") or model }
		walls.RespectCanCollide = true
		local goal, goalAt, hops, moves, hits, watched, lastHealth, spin = nil, 0, 0, 0, 0, nil, nil, 1
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human then
				local here = part.Position
				things.look(now)
				local since = math.min(now - lastLook, 0.2)
				lastLook = now
				leftHeld += userInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and since or 0
				rightHeld += userInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and since or 0
				if human ~= watched then
					watched, lastHealth = human, human.Health
				end
				if human.Health < lastHealth - 1 then
					hits += 1
					local close = {}
					for _, near in ipairs(workspace:GetPartBoundsInRadius(here, 16)) do
						if near:IsDescendantOf(model) and not near:FindFirstAncestor("Map") and #close < 8 then
							table.insert(close, near.Parent.Name .. "/" .. near.Name)
						end
					end
					log(("Monster Melee: hit, %d -> %d at (%d, %d), %s; near: %s"):format(lastHealth, human.Health, here.X, here.Z, tostring(round.detail) .. (goal and ("; going to (%d, %d), speed %d"):format(goal.X, goal.Z, flat(part.AssemblyLinearVelocity).Magnitude) or ""), table.concat(close, ", ")))
				end
				lastHealth = human.Health
				local boss = model:FindFirstChild("boss")
				local bossPart = boss and (boss:FindFirstChild("RootPart", true) or boss:FindFirstChild("HumanoidRootPart", true) or boss.PrimaryPart or boss:FindFirstChildWhichIsA("BasePart", true))
				local alive = boss and (tonumber(boss:GetAttribute("Health")) or 1) > 0
				-- Where things land, and when.
				local spots, runs = {}, {}
				for thing, danger in pairs(things.all) do
					if thing.Parent then
						local at, vel = thing.Position, danger.vel
						if danger.name == "Shadow" then
							table.insert(spots, { at = at, r = thing.Size.X / 2 + 3.5, w = 3 })
						elseif RUNS[danger.name] then
							table.insert(runs, { at = at, vel = Vector3.new(vel.X, 0, vel.Z), size = math.max(thing.Size.X, thing.Size.Z) / 2, thing = thing, danger = danger })
						else
							local ground = at
							local pull = tonumber(danger.falls)
							if pull and at.Y > here.Y - 3 then
								-- Its whole flight is known: where it is at my feet's height.
								pull = math.max(math.abs(pull), 0.01)
								local high = at.Y - here.Y + 3
								local time = (vel.Y + math.sqrt(math.max(vel.Y * vel.Y + 2 * pull * high, 0))) / pull
								ground = at + Vector3.new(vel.X, 0, vel.Z) * math.min(time, 4)
							elseif vel.Y < -8 and at.Y > here.Y then
								ground = at + vel * math.min((at.Y - here.Y + 3) / -vel.Y, 2)
							end
							if at.Y < here.Y + 60 or vel.Y < -8 then
								table.insert(spots, { at = ground, r = LANDS[danger.name] or 8, w = 2 })
							end
						end
					end
				end
				for _, name in ipairs({ "minions" }) do
					local folder = model:FindFirstChild(name)
					for _, creature in ipairs(folder and folder:GetChildren() or {}) do
						local body = creature:IsA("Model") and (creature:FindFirstChild("HumanoidRootPart") or creature.PrimaryPart)
						if body then
							table.insert(spots, { at = body.Position, r = 15, w = 1 })
						end
					end
				end
				local function price(place)
					local sum = 0
					for _, spot in ipairs(spots) do
						local inside = spot.r + 2 - flat(place - spot.at).Magnitude
						if inside > 0 then
							sum += spot.w * (6 + inside)
						end
					end
					for _, run in ipairs(runs) do
						-- the strip it will pass over in the next second
						local along = run.vel.Magnitude
						local to = flat(place - run.at)
						if along > 5 then
							local ahead = to:Dot(run.vel.Unit)
							local aside = (to - run.vel.Unit * ahead).Magnitude
							if ahead > -2 and ahead < along and aside < run.size + 3 then
								sum += 5
							end
						elseif to.Magnitude < run.size + 5 then
							sum += 6
						end
					end
					if bossPart and alive then
						local gap = flat(place - bossPart.Position).Magnitude
						sum += math.max(0, 40 - gap) * 0.35 + math.max(0, gap - 75) * 0.05
					end
					return sum
				end
				local herePrice = price(here)
				if not goal or now - goalAt > 0.35 or price(goal) > 4 then
					-- Everything is aimed at where I am when it is fired, so standing still is what gets hit:
					-- always on round the boss, and only the price decides where.
					local best, bestPrice, onward = here, herePrice + 1.5, false
					local around = bossPart and flat(here - bossPart.Position) or Vector3.xAxis
					local side = around.Magnitude > 1 and Vector3.new(-around.Unit.Z, 0, around.Unit.X) * spin or Vector3.xAxis
					for step = 0, 15 do
						local angle = step / 16 * math.pi * 2
						local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
						for _, reach in ipairs({ 9, 18 }) do
							local place = here + way * reach
							local cost = price(place) + price(here + way * reach / 2) * 0.5 - way:Dot(side) * 2
							if cost < bestPrice and Move.ground(place, 9) and not workspace:Raycast(here, way * (reach + 2), walls) then
								best, bestPrice, onward = place, cost, way:Dot(side) > 0.2
							end
						end
					end
					if not onward then
						spin = -spin -- nothing better this way round: circle the other way
					elseif not goal or flat(best - goal).Magnitude > 4 then
						moves += 1
					end
					goal, goalAt = best, now
				end
				if flat(goal - here).Magnitude > 1.2 then
					Move.to(Vector3.new(goal.X, here.Y, goal.Z))
				end
				-- Along the ground at me: hop.
				local lag = math.clamp(localPlayer:GetNetworkPing() * 2, 0.03, 0.2)
				if human.FloorMaterial ~= Enum.Material.Air then
					for _, run in ipairs(runs) do
						if run.vel.Magnitude > 5 and run.thing.Position.Y < here.Y + 2 then
							for _, ahead in ipairs({ 0.05, 0.13, 0.2 }) do
								local mine = here + part.AssemblyLinearVelocity * (ahead + lag)
								if things.covers(run.thing, run.danger, Vector3.new(mine.X, here.Y, mine.Z), ahead + lag, 2) then
									if Move.leap(human) then
										hops += 1
									end
									break
								end
							end
						end
					end
				end
				local health = boss and tonumber(boss:GetAttribute("Health"))
				round.detail = ("%s%d places to stay off, %d things running, %s"):format(health and ("boss health %d, "):format(health) or "", #spots, #runs, round.aim or "hold the right button to aim at the nearest creature")
			end
			task.wait(0.03)
		end
		for _, link in ipairs(news) do
			link:Disconnect()
		end
		log(("Monster Melee (%s): hit %d times, moved off %d times, %d hops; left button held %.1fs, right %.1fs, about %d shots of yours seen"):format(tostring(val("mapname", "?")), hits, moves, hops, leftHeld, rightHeld, shotsOut))
	end

	-- Copying another player's way exactly (em-185 for The Crusher, shared since em-187). opts:
	-- finished(place), solid (raycast filter), goal() -> place, tail(above) -> text, wait(seconds,
	-- above) -> keep waiting behind a guide who stands still?, hold(here, to, above) -> name of
	-- something deadly on the next step, holdMax, maxDrop (a guide who dropped further than this
	-- fell off), floorOnly (join a trail only over floor).
	--FOLLOWER-BEGIN
	function EM.makeFollower(round, opts)
		local Follow = { bad = {}, done = {}, cursor = nil, guide = nil, why = "nobody to follow", jumps = 0, switches = 0, held = 0, used = {} }
		function Follow.finished(points)
			local last = points[#points]
			return last ~= nil and opts.finished(last.pos) or false
		end
		---Where to step onto a trail: the last point about as near as the nearest one (the last, so a
		---wrong turn they came back from is skipped).
		function Follow.join(points, here, falling)
			local tall = falling and 12 or 4.5
			local least
			for index = 1, #points do
				local rise = math.abs(points[index].pos.Y - here.Y)
				if rise < tall then
					local gap = flat(points[index].pos - here).Magnitude + rise * 0.5
					if not least or gap < least then
						least = gap
					end
				end
			end
			if not least then
				return nil
			end
			for index = #points, 1, -1 do
				local rise = math.abs(points[index].pos.Y - here.Y)
				if rise < tall and flat(points[index].pos - here).Magnitude + rise * 0.5 <= least + 1.5 then
					return index, least
				end
			end
		end
		function Follow.ahead(points, index)
			local total = 0
			for at = index + 1, #points do
				total += (points[at].pos - points[at - 1].pos).Magnitude
				if total > 160 then
					break
				end
			end
			return total
		end
		---Who to copy from here: whoever's trail passes me and goes furthest on.
		function Follow.choose(here, falling)
			local now = os.clock()
			local best, bestScore, bestIndex, bestPoints
			local function consider(key, points, extra)
				if #points < 4 or (Follow.bad[key] or 0) > now then
					return
				end
				local index, gap = Follow.join(points, here, falling)
				if not index or gap > 30 then
					return
				end
				local on = Follow.ahead(points, index)
				-- (The one being copied is kept while I am right behind them.)
				if on < 6 and Follow.guide ~= key then
					return
				end
				local score = on - gap * 3 + extra + (Follow.finished(points) and 60 or 0) + (Follow.guide == key and 40 or 0)
				-- something solid between me and their trail: only if there is nothing better
				if gap > 5 and opts.solid and workspace:Raycast(here, points[index].pos - here, opts.solid) then
					score -= 80
				end
				-- (Where a missing floor is death: only join over floor.)
				if opts.floorOnly and gap > 4 then
					local to = points[index].pos - here
					for at = 2.5, to.Magnitude, 2.5 do
						if not Move.ground(here + to.Unit * at, 12) then
							return
						end
					end
				end
				if not bestScore or score > bestScore then
					best, bestScore, bestIndex, bestPoints = key, score, index, points
				end
			end
			for player, trail in pairs(Trails.of) do
				if playerAlive(player) or Follow.finished(trail.crumbs) then
					-- Among those here: whoever is through the most floors, and was there first.
					local lead = 0
					if opts.race then
						if (trail.countedTo or 0) > #trail.crumbs then
							trail.countedTo, trail.floors, trail.level = 0, 0, nil
						end
						for at = (trail.countedTo or 0) + 1, #trail.crumbs do
							local crumb = trail.crumbs[at]
							trail.level = trail.level or crumb.pos.Y
							if crumb.pos.Y < trail.level - 20 then
								trail.floors, trail.level, trail.floorAt = (trail.floors or 0) + 1, crumb.pos.Y, crumb.t
							end
						end
						trail.countedTo = #trail.crumbs
						for other, rival in pairs(Trails.of) do
							if other ~= player and ((trail.floors or 0) > (rival.floors or 0) or (trail.floors or 0) == (rival.floors or 0) and (trail.floorAt or math.huge) < (rival.floorAt or math.huge)) then
								lead += 8
							end
						end
					end
					consider(player, trail.crumbs, lead)
				end
			end
			if Follow.recorded then
				-- USER 22 Dec 03:25: "make sure to copy what the player who finishes fastest does for the
				-- crusher": the fastest timed finish on this map comes before anybody in this round.
				consider("recorded", Follow.recorded, Follow.fastest and 130 or -60)
			end
			return best, bestIndex, bestPoints
		end
		---One step along the trail. False when there is nobody to copy (the planner takes over).
		function Follow.step(part, human, above)
			local now = os.clock()
			local here = part.Position
			local falling = part.AssemblyLinearVelocity.Y < -14
			local standing = human.FloorMaterial ~= Enum.Material.Air
			if not Follow.guide or now - (Follow.choseAt or 0) > 0.5 or (Follow.bad[Follow.guide] or 0) > now then
				Follow.choseAt = now
				local guide, index, points = Follow.choose(here, falling)
				if guide ~= Follow.guide and (standing or not Follow.guide) then
					Follow.guide, Follow.points, Follow.cursor = guide, points, index
					Follow.done, Follow.shift = {}, guide and guide ~= "recorded" and Trails.of[guide] and Trails.of[guide].shift or 0
					Follow.spot, Follow.movedAt, Follow.endAt = here, now, nil
					if guide then
						Follow.switches += 1
						Follow.used[guide == "recorded" and "a saved round" or guide.Name] = true
					end
				end
			end
			local points = Follow.points
			if not Follow.guide or not points or not Follow.cursor then
				return false
			end
			-- (A very long trail loses points at its front.)
			local trail = Follow.guide ~= "recorded" and Trails.of[Follow.guide]
			if trail and (trail.shift or 0) ~= Follow.shift then
				Follow.cursor = math.max(1, Follow.cursor - ((trail.shift or 0) - Follow.shift))
				Follow.shift, Follow.done = trail.shift or 0, {}
			end
			local name = Follow.guide == "recorded" and "a saved round" or Follow.guide.Name
			local cursor = math.min(Follow.cursor, #points)
			-- They walked a loop and came by here again later: leave the loop out.
			if standing and now - (Follow.cutAt or 0) > 0.4 then
				Follow.cutAt = now
				for index = #points, cursor + 6, -1 do
					local gap = points[index].pos - here
					if flat(gap).Magnitude < 2.2 and math.abs(gap.Y) < 1.5 then
						cursor, Follow.cursor = index, index
						Follow.cuts = (Follow.cuts or 0) + 1
						break
					end
				end
			end
			-- Carried elsewhere (a portal, a respawn), or thrown off: pick the trail up again here.
			if flat(points[cursor].pos - here).Magnitude > 12 and now - (Follow.rejoinAt or 0) > 0.3 then
				Follow.rejoinAt = now
				local index = Follow.join(points, here, falling)
				if index then
					cursor, Follow.cursor = index, index
				end
			end
			-- Is their way going down from here? (Coming down from a jump is falling too: taking that
			-- for a drop ran the place on the trail far ahead of me, em-185.)
			local drop = false
			for index = cursor, math.min(cursor + 14, #points) do
				if points[index].pos.Y < here.Y - 7 then
					drop = true
					break
				end
			end
			if opts.maxDrop and standing then
				for index = cursor, math.min(cursor + 7, #points) do
					if points[index].pos.Y < here.Y - opts.maxDrop then
						-- they fell off here: not the way
						Follow.bad[Follow.guide] = now + 5
						Move.to(here)
						round.detail = name .. " fell off here: looking for somebody else"
						return true
					end
				end
			end
			if falling and drop then
				-- In a drop: be over the point they were over at this height.
				while cursor < #points and points[cursor].pos.Y > here.Y - 3 do
					cursor += 1
				end
				Follow.cursor = cursor
				local aim = cursor
				while aim < #points and points[aim].pos.Y > here.Y - 12 and points[aim + 1].pos.Y < points[aim].pos.Y do
					aim += 1
				end
				Follow.spot, Follow.movedAt = here, now
				Move.to(Vector3.new(points[aim].pos.X, here.Y, points[aim].pos.Z))
				round.detail = ("dropping where %s dropped%s"):format(name, opts.tail(above))
				return true
			end
			-- Tick off what has been passed, but never past a jump not yet made.
			local furthest
			for index = cursor, math.min(cursor + 14, #points) do
				local point = points[index]
				if flat(point.pos - here).Magnitude < 2.4 and math.abs(point.pos.Y - here.Y) < (standing and 4.5 or 8) then
					furthest = index
				end
				if point.jump and not Follow.done[index] then
					break
				end
			end
			if furthest then
				cursor = furthest
			end
			local point = points[cursor]
			if point.jump and not Follow.done[cursor] and flat(point.pos - here).Magnitude < 2.4 then
				if not standing then
					-- Still coming down from the last jump: land on the takeoff spot first, then jump.
					-- (Below it already: it was stepped off, and is past.)
					if here.Y < point.pos.Y - 3 then
						Follow.done[cursor] = true
					end
				elseif Follow.nearing ~= cursor then
					Follow.nearing, Follow.nearGap = cursor, flat(point.pos - here).Magnitude
				elseif flat(point.pos - here).Magnitude > 0.9 and flat(point.pos - here).Magnitude < Follow.nearGap - 0.01 then
					-- Still closing in on the exact spot they took off from: 2 studs early misses a ledge.
					Follow.nearGap = flat(point.pos - here).Magnitude
				elseif Move.canLeap(human) then
					local onward = points[math.min(cursor + 3, #points)].pos - here
					if flat(onward).Magnitude > 0.5 then
						Move.to(here + flat(onward).Unit * 8)
					end
					if not Move.yours() and not Move.held() and Move.leap(human) then
						Follow.done[cursor] = true
						Follow.jumps += 1
					end
				end
			end
			if (not point.jump or Follow.done[cursor]) and cursor < #points and flat(point.pos - here).Magnitude < 2.4 then
				cursor += 1
			end
			Follow.cursor = cursor
			-- Aim a few studs along the trail so the walk does not stop at every point, but not past a
			-- jump, and not round a corner.
			local aim = cursor
			while aim < #points and not (points[aim].jump and not Follow.done[aim]) and flat(points[aim + 1].pos - here).Magnitude < 5.5 and math.abs(points[aim + 1].pos.Y - here.Y) < 6 do
				aim += 1
			end
			local target = points[aim].pos
			local to = flat(target - here)
			if cursor >= #points and to.Magnitude < 3 then
				if Follow.finished(points) and opts.goal and opts.goal() then
					Move.to(opts.goal())
					round.detail = "at the end of the way, going to the goal"
					return true
				end
				Follow.endAt = Follow.endAt or now
				Follow.spot, Follow.movedAt = here, now -- waiting is not being stuck
				round.detail = ("right behind %s%s"):format(name, opts.tail(above))
				-- they are standing still: find my own way on
				return opts.wait(now - Follow.endAt, above)
			end
			Follow.endAt = nil
			-- Something deadly is on the next step this instant: wait for it to clear.
			if standing and opts.hold and to.Magnitude > 0.5 then
				local what = opts.hold(here, to, above)
				if what then
					Follow.heldAt = Follow.heldAt or now
					if now - Follow.heldAt < (opts.holdMax or 1.5) then
						Follow.held += 1
						Move.to(here)
						Follow.spot, Follow.movedAt = here, now
						round.detail = ("waiting for %s to clear, behind %s"):format(what, name)
						return true
					end
				else
					Follow.heldAt = nil
				end
			end
			-- (Past the point, not at it: a humanoid stops dead on the place it is sent to.)
			Move.to(to.Magnitude > 0.3 and here + to.Unit * math.max(to.Magnitude, 4) or target)
			if (here - Follow.spot).Magnitude > 1.8 or Move.yours() then
				Follow.spot, Follow.movedAt = here, now
			elseif now - Follow.movedAt > 2.4 then
				-- this one cannot be followed from here
				Follow.bad[Follow.guide] = now + 6
				Follow.spot, Follow.movedAt = here, now
			elseif now - Follow.movedAt > 0.45 then
				Move.jump()
			end
			round.detail = ("copying %s, %d steps behind%s"):format(name, #points - cursor, opts.tail(above))
			return true
		end
		return Follow
	end
	--FOLLOWER-END

	-- The Block Chain (racing). USER 22 Dec 02:57: "make a handler for this". A course of 7-stud
	-- blocks, different every round, that ends at `Finish`; falling off is out. What hurts all hangs
	-- in `Debris` and answers to touch: Spinner hitboxes (bars 2 high turning over the blocks) and
	-- bullets (low: jump them), LaserGun Sparks and electric fences (only while they carry a
	-- TouchInterest: wait). Portals carry you on. So: copy the way of whoever is furthest on, jump
	-- what is low, wait for what is not. With nobody ahead: the game's pathfinder to the finish.
	EM.handlers["The Block Chain"] = function(round)
		local model = round.model
		local debris = model:WaitForChild("Debris", 6)
		local finish = model:FindFirstChild("Finish")
		local finishLow, finishAt = math.huge, nil
		local function findFinish()
			finish = finish or model:FindFirstChild("Finish")
			if finish and not finishAt then
				local sum, count = Vector3.zero, 0
				for _, part in ipairs(finish:GetDescendants()) do
					if part:IsA("BasePart") and part.CanCollide then
						finishLow = math.min(finishLow, part.Position.Z)
						sum += part.Position
						count += 1
					end
				end
				if count > 0 then
					finishAt = sum / count
				end
			end
		end
		findFinish()
		local solid = RaycastParams.new()
		solid.FilterType = Enum.RaycastFilterType.Include
		solid.FilterDescendantsInstances = { model }
		solid.RespectCanCollide = true
		-- Dangers, each with how it moved since the last look.
		local dangers, listedAt = {}, 0
		local function list(now)
			if now - listedAt < 0.35 then
				return
			end
			listedAt = now
			local keep = {}
			local me = root()
			for _, touch in ipairs(debris and debris:GetDescendants() or {}) do
				local part = touch:IsA("TouchTransmitter") and touch.Parent
				if part and part:IsA("BasePart") and part.Name ~= "Teleport" and not part:FindFirstAncestor("Portal") and me and (part.Position - me.Position).Magnitude < 60 then
					keep[part] = dangers[part] or { frame = part.CFrame, at = now, name = part.Parent and part.Parent.Name == "Hitboxes" and "Spinner" or part.Name }
				end
			end
			dangers = keep
		end
		---Does this danger cover a place `ahead` seconds from now? (Turned and moved on as it has been.)
		local function covers(part, danger, place, ahead, room)
			local frame = part.CFrame
			if danger.turn and ahead > 0 then
				local steps = math.min(ahead / danger.span, 12)
				local whole = math.floor(steps)
				for _ = 1, whole do
					frame = danger.move * frame
				end
				frame = frame:Lerp(danger.move * frame, steps - whole)
			end
			local inside = frame:PointToObjectSpace(place)
			local half = part.Size / 2
			return math.abs(inside.X) < half.X + room and math.abs(inside.Y) < half.Y + 2.6 and math.abs(inside.Z) < half.Z + room
		end
		local hops, pathed, followed, out = 0, 0, 0, nil
		local Follow = EM.makeFollower(round, {
			finished = function(place)
				return finishAt ~= nil and place.Z > finishLow - 3 and math.abs(place.X - finishAt.X) < 40
			end,
			solid = solid,
			goal = function()
				return finishAt
			end,
			tail = function()
				return ""
			end,
			wait = function(seconds)
				return seconds < 1.5
			end,
			hold = function(here, to)
				local next = here + to.Unit * math.min(to.Magnitude, 4)
				for part, danger in pairs(dangers) do
					if part.Parent and not danger.turn and part.Size.Y > 2.4 and part:FindFirstChildOfClass("TouchTransmitter") and covers(part, danger, next, 0, 1.4) and not covers(part, danger, here, 0, 1.4) then
						return danger.name
					end
				end
			end,
			holdMax = 5,
			maxDrop = 11,
			floorOnly = true,
		})
		while round.live() do
			local now = os.clock()
			local part, human = root(), humanoid()
			if part and human then
				list(now)
				if not finishAt then
					findFinish()
				end
				for thing, danger in pairs(dangers) do
					if thing.Parent then
						local span = now - danger.at
						if span >= 0.045 then
							local moved = thing.CFrame * danger.frame:Inverse()
							local far = (thing.Position - danger.frame.Position).Magnitude
							danger.turn = far > 0.03 and far < 14
							danger.move, danger.span = moved, span
							danger.frame, danger.at = thing.CFrame, now
						end
					else
						dangers[thing] = nil
					end
				end
				if Follow.step(part, human, 99) then
					followed += 1
				elseif finishAt then
					-- Nobody ahead to copy.
					local way = flat(human.MoveDirection)
					local path = round.route and round.route.points
					if not path and way.Magnitude > 0.1 and not Move.ground(part.Position + way.Unit * 3, 14) then
						Move.to(part.Position)
						round.detail = "nobody ahead and no way found: waiting on the block"
						if round.route and now - round.route.at > 1.5 then
							round.route = nil
						end
					else
						pathed += 1
						Move.path(round, finishAt, "finish", 4)
						round.detail = "nobody ahead: pathfinding to the finish"
						if not (round.route and round.route.points) then
							Move.to(part.Position)
							round.detail = "nobody ahead and no way found: waiting on the block"
						end
					end
				end
				-- Low and about to reach me: hop.
				local lag = math.clamp(localPlayer:GetNetworkPing() * 2, 0.03, 0.2)
				if human.FloorMaterial ~= Enum.Material.Air then
					for thing, danger in pairs(dangers) do
						if thing.Parent and danger.turn and thing.Position.Y + thing.Size.Y / 2 < part.Position.Y + 1.5 then
							local soon = false
							for _, ahead in ipairs({ 0.06, 0.12, 0.18 }) do
								local mine = part.Position + part.AssemblyLinearVelocity * (ahead + lag)
								if covers(thing, danger, Vector3.new(mine.X, part.Position.Y, mine.Z), ahead + lag, 1.3) then
									soon = true
									break
								end
							end
							if soon then
								if Move.leap(human) then
									hops += 1
								end
								break
							end
						end
					end
				end
				out = ("(%d, %d, %d) %s"):format(part.Position.X, part.Position.Y, part.Position.Z, tostring(round.detail))
			end
			runService.Heartbeat:Wait()
		end
		local names = {}
		for name in pairs(Follow.used) do
			table.insert(names, name)
		end
		log(("The Block Chain (%s): copied %s (%d changes, %d jumps of theirs), %d hops over dangers, waited %d looks for lasers, pathfinding %d looks of %d; ended at %s, finish at %s"):format(tostring(val("mapname", "?")), #names > 0 and table.concat(names, ", ") or "nobody", Follow.switches, Follow.jumps, hops, Follow.held, pathed, pathed + followed, tostring(out), finishAt and ("(%d, %d, %d)"):format(finishAt.X, finishAt.Y, finishAt.Z) or "not found"))
	end

	-- Colossal Assault (a boss on one side of a strip that runs along z). USER 22 Dec 02:53: "make a
	-- handler for this". Measured through a whole Obseruvos round (em-187):
	--  * Runners (`missiles.missile`): cross the strip along z at 230 studs a second from z +69 or
	--    -71. `mode` 0 is low (its box is 38..46 high, over the full width: jump it), 1 is high
	--    (45..53: stay down). Far too fast to answer on sight, but each is announced: the `warn`
	--    sound of catSpawn<Bot|Top><A|B> plays 3.64 s before it starts, in the same order.
	--  * Waves (`missiles.wave`): two start in the middle (z -2) and run outward at about 150 a
	--    second, knee high: jump. No warning known, so the middle is not stood in without need.
	--  * `Targets.Target` (8 x 8): where something lands in the next two seconds; `cyl` (9 wide): a
	--    column of light. Stay off both. `ShadowPos` while `fistshadow` is on: a fist, 17 wide.
	--  * Pads (`WeakSpot<X>`): lit while Transparency is 0 (7 s): stand on one and jump, which fires
	--    the ballistas. Other bosses have weak spots of the same name to touch.
	-- A hit is 35 health. What was near at every hit goes to the log, to learn the rest from.
	EM.handlers["Colossal Assault"] = function(round)
		local model = round.model
		local missiles, targets = model:WaitForChild("missiles", 4), model:FindFirstChild("Targets")
		local links = {}
		local RUN, WAVE, DELAY = 230, 150, 3.64
		local due = {} -- announced runners: { at = when it starts, z = where, high = bool, kind }
		local lowEnd, highEnd, sumX, starts = math.huge, -math.huge, 0, 0
		for _, spot in ipairs(model:WaitForChild("starting"):GetDescendants()) do
			if spot:IsA("BasePart") then
				lowEnd, highEnd = math.min(lowEnd, spot.Position.Z), math.max(highEnd, spot.Position.Z)
				sumX += spot.Position.X
				starts += 1
			end
		end
		if starts == 0 then
			lowEnd, highEnd = (root() and root().Position.Z or 0) - 40, (root() and root().Position.Z or 0) + 40
		end
		local jumps, runners, waves, padTicks, padJumps, hits, spotsLeft = 0, 0, 0, 0, 0, 0, 0
		local function lag()
			return math.clamp(localPlayer:GetNetworkPing() * 2, 0.03, 0.25)
		end
		for _, spawnAt in ipairs(model:GetChildren()) do
			local side = spawnAt.Name:match("^catSpawn(%a%a%a)")
			local warn = side and spawnAt:FindFirstChild("warn")
			if warn and warn:IsA("Sound") then
				table.insert(links, warn:GetPropertyChangedSignal("Playing"):Connect(function()
					if warn.Playing then
						table.insert(due, { warned = os.clock(), at = os.clock() + DELAY, z = spawnAt.Position.Z, high = side == "Top" })
					end
				end))
			end
		end
		if missiles then
			table.insert(links, missiles.ChildAdded:Connect(function(thing)
				local now = os.clock()
				if thing.Name == "missile" then
					runners += 1
					-- The announced one this is: from now on its real start is known.
					for _, one in ipairs(due) do
						if not one.started and now - one.warned > 2 then
							one.started = true
							local took = now - one.warned
							if took > 2.5 and took < 5 then
								DELAY = DELAY * 0.5 + took * 0.5
								for _, later in ipairs(due) do
									if not later.started then
										later.at = later.warned + DELAY
									end
								end
							end
							one.at = now
							return
						end
					end
					-- (Not announced: taken from the thing itself.)
					task.defer(function()
						local box = thing:FindFirstChild("hitbox") or thing:FindFirstChildWhichIsA("BasePart")
						if box then
							local mode = thing:FindFirstChild("mode")
							table.insert(due, { warned = now, at = now, started = true, z = box.Position.Z, high = mode and mode.Value == 1 or false })
						end
					end)
				elseif thing.Name == "wave" and thing:IsA("BasePart") then
					waves += 1
					table.insert(due, { warned = now, at = now, started = true, wave = thing, z = thing.Position.Z })
				end
			end))
		end
		local goal, lastHealth, watched, padAt = nil, nil, nil, 0
		local pads, padsAt = {}, -9
		while round.live() do
			local part, human = root(), humanoid()
			local now = os.clock()
			if part and human then
				local here = part.Position
				if human ~= watched then
					watched, lastHealth = human, human.Health
				end
				if human.Health < lastHealth - 1 then
					hits += 1
					local close = {}
					for _, near in ipairs(workspace:GetPartBoundsInRadius(here, 14)) do
						if near:IsDescendantOf(model) and not near:FindFirstAncestor("Map") and not near:FindFirstAncestor("ballistas") and #close < 9 then
							table.insert(close, near.Parent.Name .. "/" .. near.Name)
						end
					end
					local nextOne = due[1]
					log(("Colossal Assault: hit, %d -> %d at z %.0f, %s, doing: %s; next announced: %s; near: %s"):format(lastHealth, human.Health, here.Z, human:GetState().Name, tostring(round.detail), nextOne and ("%s in %.2fs"):format(nextOne.wave and "wave" or nextOne.high and "high" or "low", nextOne.at - now) or "none", table.concat(close, ", ")))
				end
				lastHealth = human.Health
				-- 1. What has to be jumped, and when.
				local rise = human.UseJumpPower and human.JumpPower / workspace.Gravity or math.sqrt(2 * human.JumpHeight / workspace.Gravity)
				local soon, soonHigh
				for index = #due, 1, -1 do
					local one = due[index]
					local reach
					if one.wave then
						if not one.wave.Parent then
							reach = -9
						else
							local gap = here.Z - one.wave.Position.Z
							-- each wave runs away from the middle; one that has gone by is no matter
							one.way = one.way or (math.abs(one.wave.Position.Z - one.z) > 1 and math.sign(one.wave.Position.Z - one.z) or nil)
							if one.way then
								reach = (gap * one.way - 4) / WAVE
							else
								reach = (math.abs(gap) - 4) / WAVE
							end
							if reach < -0.08 then
								reach = -9
							end
						end
					else
						reach = one.at + (math.abs(here.Z - one.z) - 3.5) / RUN - now
					end
					if reach < -0.4 then
						table.remove(due, index)
					elseif one.high then
						soonHigh = math.min(soonHigh or reach, reach)
					elseif not one.jumped and (not soon or reach < soon.reach) then
						soon = { reach = reach, one = one }
					end
				end
				local leapLead = lag() + (soon and soon.one.wave and math.min(rise, 0.2) or rise - 0.03)
				local underHigh = soonHigh and soonHigh < 0.62 + lag() and soonHigh > -0.2
				if soon and soon.reach <= leapLead then
					if soon.reach < -0.12 then
						soon.one.jumped = true
					elseif Move.leap(human) then
						soon.one.jumped = true
						jumps += 1
					end
				end
				-- 2. Where not to stand.
				local bad = {}
				local function block(z, half, fire)
					table.insert(bad, { z = z, half = half + 2.2, fire = fire })
				end
				if targets then
					for _, mark in ipairs(targets:GetChildren()) do
						if mark:IsA("BasePart") then
							block(mark.Position.Z, mark.Size.Z / 2)
						end
					end
				end
				for _, thing in ipairs(model:GetChildren()) do
					if thing.Name == "cyl" and thing:IsA("BasePart") then
						block(thing.Position.Z, thing.Size.Z / 2, true)
					end
				end
				local shadow, fist = model:FindFirstChild("ShadowPos"), model:FindFirstChild("fistshadow")
				if shadow and fist and fist.Value then
					block(shadow.Position.Z, shadow.Size.Z / 2)
				end
				-- 3. A lit pad near enough to get to.
				local pad, padGap
				if now - padsAt > 1.5 then
					padsAt, pads = now, {}
					for _, thing in ipairs(model:GetDescendants()) do
						if thing:IsA("BasePart") and thing.Name:match("^WeakSpot%w?$") then
							table.insert(pads, thing)
						end
					end
				end
				for _, thing in ipairs(pads) do
					if thing.Parent and thing.Transparency < 0.5 then
						local to = thing.Position - here
						if math.abs(to.X) < 14 and math.abs(to.Y) < 12 and (not padGap or math.abs(to.Z) < padGap) then
							pad, padGap = thing, math.abs(to.Z)
						end
					end
				end
				-- 4. The cheapest place.
				local best, bestPrice, stay
				for z = lowEnd - 3, highEnd + 3, 1.5 do
					local price = math.abs(z - here.Z) * 0.05
					for _, spot in ipairs(bad) do
						local inside = spot.half - math.abs(z - spot.z)
						if inside > 0 then
							price += 40 + inside
						elseif spot.fire and (z - spot.z) * (here.Z - spot.z) < 0 then
							price += 60 -- through a column of light
						end
					end
					if pad then
						price += math.min(math.abs(z - pad.Position.Z), 60) * 0.4
					else
						-- away from where the waves start, and not in the ends where runners start
						price += math.max(0, 24 - math.abs(z + 2)) * 0.12 + math.max(0, 6 - math.min(z - lowEnd, highEnd - z)) * 0.1
					end
					if goal and math.abs(z - goal) < 0.8 then
						stay = price
					end
					if not bestPrice or price < bestPrice then
						best, bestPrice = z, price
					end
				end
				if not goal or not stay or stay > bestPrice + 1 then
					goal = best
				end
				local spotX = pad and pad.Position.X or (starts > 0 and math.clamp(here.X, sumX / starts, sumX / starts + 12) or here.X)
				local spot = Vector3.new(spotX, here.Y, goal)
				local gone = flat(spot - here)
				if gone.Magnitude > 1 then
					Move.to(gone.Magnitude > 3 and here + gone.Unit * math.min(gone.Magnitude, 6) or spot)
				end
				if #bad > 0 then
					spotsLeft += 1
				end
				if pad then
					padTicks += 1
					if flat(pad.Position - here).Magnitude < 3.6 and now - padAt > 0.65 and not underHigh and not (soon and soon.reach < 0.9) then
						padAt = now
						if Move.leap(human) then
							padJumps += 1
						end
					end
				end
				round.detail = ("%s, %d marks to stay off, %s, %d jumps"):format(pad and ("going to the lit pad, %d studs"):format(padGap) or ("standing at %d"):format(goal), #bad, soon and ("%s in %.1fs"):format(soon.one.wave and "wave" or "low runner", soon.reach) or soonHigh and ("high runner in %.1fs: staying down"):format(soonHigh) or "nothing coming", jumps)
			end
			runService.Heartbeat:Wait()
		end
		for _, link in ipairs(links) do
			link:Disconnect()
		end
		log(("Colossal Assault (%s): %d runners, %d waves, %d jumps over them, %d hits taken, %d jumps on pads, warning to start %.2fs"):format(tostring(val("mapname", "?")), runners, waves, jumps, hits, padJumps, DELAY))
	end

	-- Bombs Away (controller). USER 22 Dec 02:43: "make a handler for this avoiding the bombs".
	-- One player stands at the top and drops bombs from six slots down a wall of pegs (the chute is
	-- the plane of `pegs`, about 47 wide and 27 high); everyone else is on a narrow strip at its
	-- foot. The bombs are the children of `bombs` (all but `mkeep`). Where one comes out is known
	-- only roughly while it is high up and well once it is low, so every spot on the strip is priced
	-- by the bombs that could reach it: each bomb by where it is heading, how sure that is, and where
	-- I would be standing by the time it is down. Then the cheapest spot is walked to. No jumps.
	-- How far a blast reaches is not known from the recordings: 11 studs until an Explosion is seen
	-- (its BlastRadius is then used and kept in EpicMinigames/bombsaway.json), and the log says how
	-- far off others were when they were blown up.
	EM.handlers["Bombs Away"] = function(round)
		local model = round.model
		local bombs, pegs = model:WaitForChild("bombs", 10), model:WaitForChild("pegs", 10)
		if not bombs or not pegs then
			log("Bombs Away: no bombs or pegs folder, left to you")
			return
		end
		local FILE = "EpicMinigames/bombsaway.json"
		local known = {}
		pcall(function()
			local saved = httpService:JSONDecode(readfile(FILE))
			if type(saved) == "table" then
				known = saved
			end
		end)
		local blast = tonumber(known.blast) or 11
		local boxAt, boxSize = pegs:GetBoundingBox()
		local reach = boxAt:VectorToWorldSpace(boxSize)
		local low, high = boxAt.Position.Z - math.abs(reach.Z) / 2 + 1.5, boxAt.Position.Z + math.abs(reach.Z) / 2 - 1.5
		local chuteX, bottom = boxAt.Position.X, boxAt.Position.Y - math.abs(reach.Y) / 2
		local links, live = {}, {}
		local seen, nearest, killedFar, sparedNear, moved = 0, nil, 0, nil, 0
		local ends = {}
		local function placeOf(object)
			local part = object:IsA("BasePart") and object or object:FindFirstChildWhichIsA("BasePart", true)
			return part and part.Position, part and part.AssemblyLinearVelocity
		end
		local function follow(object)
			if object.Name == "mkeep" or live[object] or object:IsA("Explosion") then
				return
			end
			local at = placeOf(object)
			if at and at.Y < 220 then
				live[object] = { born = os.clock(), at = at, vel = Vector3.zero }
				seen += 1
			end
		end
		---A bomb is gone: who stood how far off, and who of them was out a moment later.
		local function ended(bomb)
			local part = root()
			if part then
				local gap = (part.Position - bomb.at).Magnitude
				nearest = math.min(nearest or gap, gap)
			end
			if #ends < 6 then
				table.insert(ends, ("(%d,%d,%d) after %.1fs"):format(bomb.at.X, bomb.at.Y, bomb.at.Z, os.clock() - bomb.born))
			end
			local stood = {}
			for _, player in ipairs(playersService:GetPlayers()) do
				local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if body and Trails.alive(player) and body.Position.Y < bottom + 12 then
					stood[player] = (body.Position - bomb.at).Magnitude
				end
			end
			task.delay(0.35, function()
				for player, gap in pairs(stood) do
					if not Trails.alive(player) then
						if gap < 30 then
							killedFar = math.max(killedFar, gap)
						end
					else
						sparedNear = math.min(sparedNear or gap, gap)
					end
				end
			end)
		end
		table.insert(links, workspace.DescendantAdded:Connect(function(object)
			if object:IsA("Explosion") and math.abs(object.Position.X - chuteX) < 25 and object.Position.Z > low - 15 and object.Position.Z < high + 15 then
				if object.BlastRadius > 0 and object.BlastRadius < 40 and object.BlastRadius ~= known.blast then
					blast, known.blast = object.BlastRadius, object.BlastRadius
					log(("Bombs Away: a blast reaches %.1f studs"):format(object.BlastRadius))
					pcall(function()
						writefile(FILE, httpService:JSONEncode(known))
					end)
				end
			end
		end))
		local goal
		while round.live() do
			local part, human = root(), humanoid()
			for _, object in ipairs(bombs:GetChildren()) do
				follow(object)
			end
			for object, bomb in pairs(live) do
				local at, vel = nil, nil
				if object.Parent then
					at, vel = placeOf(object)
				end
				if at then
					bomb.at, bomb.vel = at, vel
				else
					live[object] = nil
					ended(bomb)
				end
			end
			if part and human then
				if part.Position.Y > bottom + 14 then
					round.detail = "you are the one dropping them: left to you"
				else
					local here, pace = part.Position, math.max(human.WalkSpeed, 8)
					-- As far from the chute as the strip lets me stand.
					local awayX = here.X
					for step = 0, 6 do
						local x = here.X + (here.X >= chuteX and 1 or -1) * step
						if math.abs(x - chuteX) > 13 or not Move.ground(Vector3.new(x, here.Y, here.Z)) or workspace:Raycast(here, Vector3.new(x - here.X + (here.X >= chuteX and 1.2 or -1.2), 0, 0), (function()
							local params = RaycastParams.new()
							params.FilterType = Enum.RaycastFilterType.Include
							params.FilterDescendantsInstances = { model }
							params.RespectCanCollide = true
							return params
						end)()) then
							break
						end
						awayX = x
					end
					local offX = math.abs(awayX - chuteX)
					local list = {}
					for _, bomb in pairs(live) do
						local height = math.max(bomb.at.Y - bottom, 0)
						local down = math.max(-bomb.vel.Y, 12)
						local eta = height > 0.5 and height / math.clamp(down, 12, 45) or 0
						local toward = math.clamp(bomb.at.Z + bomb.vel.Z * math.min(eta, 0.25), low - 2, high + 2)
						local across = height > 4 and offX or math.abs(awayX - bomb.at.X)
						table.insert(list, { z = toward, eta = eta, unsure = 0.8 + 0.85 * math.sqrt(height), span = math.sqrt(math.max(blast * blast - across * across, 9)) + 1.5 })
					end
					local best, bestPrice, stay
					for z = low, high, 1 do
						local price = math.abs(z - here.Z) * 0.004 + math.max(0, 4 - math.min(z - low, high - z)) * 0.02
						for _, bomb in ipairs(list) do
							local there = here.Z + math.clamp(z - here.Z, -pace * bomb.eta, pace * bomb.eta)
							local clearBy = math.abs(there - bomb.z) - bomb.span
							price += (1 / (0.4 + bomb.eta)) / (1 + math.exp(math.clamp(clearBy / bomb.unsure * 1.7, -30, 30)))
						end
						if goal and math.abs(z - goal) < 0.6 then
							stay = price
						end
						if not bestPrice or price < bestPrice then
							best, bestPrice = z, price
						end
					end
					-- (Only change your mind for a spot that is clearly better: no dithering between two.)
					if not goal or not stay or stay > bestPrice + 0.06 then
						if goal and math.abs(best - goal) > 2 then
							moved += 1
						end
						goal = best
					end
					if #list == 0 and not (round.detail or ""):find("bombs", 1, true) then
						goal = (low + high) / 2
					end
					local spot = Vector3.new(awayX, here.Y, goal)
					if flat(spot - here).Magnitude > 0.7 and Move.ground(Vector3.new(here.X, here.Y, here.Z + math.clamp(goal - here.Z, -3, 3))) then
						Move.to(spot)
					end
					round.detail = ("%d bombs coming down, going to %d (I am at %d), blast taken as %.0f"):format(#list, goal, here.Z, blast)
				end
			end
			task.wait(0.04)
		end
		for _, link in ipairs(links) do
			link:Disconnect()
		end
		task.wait(0.4)
		log(("Bombs Away: %d bombs, changed spot %d times, nearest one went off %s studs from me; others were blown up at up to %.1f studs and spared as near as %s; blast taken as %.1f; bombs ended at: %s"):format(seen, moved, nearest and ("%.1f"):format(nearest) or "?", killedFar, sparedNear and ("%.1f"):format(sparedNear) or "?", blast, table.concat(ends, ", ")))
	end

	-- The Crusher. USER: "for this one pathfind to the open squares and go through them. make
	-- it a toggle tho"; "crusher handler should work for this too. for all maps."; "at the
	-- start the first drop is covered and says "Start" over it. it should stand on top of
	-- that."; "make sure it avoids the spikes". A ceiling (`Crusher`, 84 across) comes down at
	-- `crushspeed` and kills on touch or once you are above it; under it are floors, each
	-- with a way down, and the `Goal` at the bottom. Six maps, built differently (Sunshine:
	-- tiled floors in `map`; Casino Frenzy: `Floors`; Ancient Temple: an obstacle course of
	-- spears that stab up through the floor, water and lava that kill, pits, platforms).
	-- WHAT KILLED IT (em-52's log): "health 100 -> 0 ... touching: Spear2/Union". The game's
	-- pathfinder knows nothing of things that kill on touch. So this finds its own way:
	--  * dangers: every part with a touch script or a telling name (kill, lava, hurt, spear,
	--    spike, abyss, ...), found again every 2 s;
	--  * the ground round you is probed every 3 studs: a spot is floor, blocked (something
	--    solid stands there), deadly (a danger is on it, under it or within 2.75 studs, at
	--    any height it could come up to), a way down (nothing for 12 studs, something to
	--    land on below and no danger on the way) or nothing;
	--  * the shortest safe route over floor to a way down at least 6 studs wide is taken,
	--    keeping off spots next to deadly ones where it can, hopping low dangers and one
	--    spot gaps only when there is no other way; then it jumps in;
	--  * while falling it steers for the nearest safe spot under you.
	-- It does not understand moving platforms or things that push. Toggle: "The Crusher: go
	-- through the gaps" (EmCrusher). Health drops and deaths go to the log either way.
	EM.handlers["The Crusher"] = function(round)
		local model = round.model
		local crusher = model:WaitForChild("Crusher", 8)
		if not crusher then
			return
		end
		local STEP = 3
		local centre, half = crusher.Position, math.max(crusher.Size.X, crusher.Size.Z) / 2
		local side = math.floor((half * 2 - 4) / STEP)
		local goalModel = model:FindFirstChild("Goal")
		local solid = RaycastParams.new()
		solid.FilterType = Enum.RaycastFilterType.Include
		solid.FilterDescendantsInstances = { model }
		solid.RespectCanCollide = true
		local harm = RaycastParams.new()
		harm.FilterType = Enum.RaycastFilterType.Include
		local near = OverlapParams.new()
		near.FilterType = Enum.RaycastFilterType.Include
		local standing = OverlapParams.new()
		standing.FilterType = Enum.RaycastFilterType.Include
		standing.FilterDescendantsInstances = { model }
		standing.RespectCanCollide = true
		-- 1. Dangers.
		local WORDS = { "kill", "lava", "hurt", "spear", "spike", "abyss", "acid", "damage", "death", "saw", "laser", "trap" }
		local MOVING = { "spear", "spike", "saw", "trap" }
		-- Learned the hard way: what you were touching when you died, kept between rounds in
		-- EpicMinigames/crusher_dangers.json, so the same thing is not walked into twice.
		local LEARNED_FILE = "EpicMinigames/crusher_dangers.json"
		local learned = {}
		pcall(function()
			local saved = httpService:JSONDecode(readfile(LEARNED_FILE))
			if type(saved) == "table" then
				learned = saved
			end
		end)
		local function signature(part)
			return ("%s/%s/%d,%d,%d"):format(part.Parent and part.Parent.Name or "?", part.Name, part.Size.X * 2 + 0.5, part.Size.Y * 2 + 0.5, part.Size.Z * 2 + 0.5)
		end
		local dangers, isDanger, dangersAt = {}, {}, -10
		local sure, isSure = {}, {}
		local firstPlace, moves = {}, {}
		local rising = OverlapParams.new()
		rising.FilterType = Enum.RaycastFilterType.Include
		local function findDangers()
			dangers, isDanger = {}, {}
			sure, isSure = {}, {}
			local movers, still = {}, {}
			for _, part in ipairs(model:GetDescendants()) do
				-- A danger answers to touch (the game's kill scripts all hang off a touch), and
				-- either carries a script or has a telling name, its own or its model's.
				if part:IsA("BasePart") and part ~= crusher and part:FindFirstChildOfClass("TouchTransmitter") and not (goalModel and part:IsDescendantOf(goalModel)) then
					-- Sure: a telling name (its own, its model's or its script's), or learned from
					-- a death. Only suspected: any other script on a touch part. (Deep Into the
					-- Sea hangs a harmless "LightingChanger" with a plain Script in every gap;
					-- em-53 took those for dangers and found no way down at all.) A suspect is
					-- not walked through on a floor, but does not close a way down.
					local name = (part.Name .. " " .. (part.Parent and part.Parent.Name or "")):lower()
					local scripted = false
					for _, child in ipairs(part:GetChildren()) do
						if child:IsA("LuaSourceContainer") then
							scripted = true
							name ..= " " .. child.Name:lower()
						end
					end
					local certain = learned[signature(part)] ~= nil
					if not certain then
						for _, word in ipairs(WORDS) do
							if name:find(word, 1, true) then
								certain = true
								break
							end
						end
					end
					local bad = certain or scripted
					if certain then
						table.insert(sure, part)
						isSure[part] = true
					end
					if bad then
						table.insert(dangers, part)
						isDanger[part] = true
						-- One that moves (spears stab up through the floor) is deadly over its
						-- whole travel, not just where it is now.
						if not firstPlace[part] then
							firstPlace[part] = part.Position
						elseif (part.Position - firstPlace[part]).Magnitude > 0.3 then
							moves[part] = true
						end
						if not moves[part] then
							for _, word in ipairs(MOVING) do
								if name:find(word, 1, true) then
									moves[part] = true
									break
								end
							end
						end
						table.insert(moves[part] and movers or still, part)
					end
				end
			end
			harm.FilterDescendantsInstances = sure
			near.FilterDescendantsInstances = still
			rising.FilterDescendantsInstances = movers
		end
		-- 2. The ground round a height.
		local function build(feet)
			local nodes = {}
			local up, down = feet + 9, feet - 12
			for column = 0, side do
				for row = 0, side do
					local x = centre.X - half + 2 + column * STEP
					local z = centre.Z - half + 2 + row * STEP
					local node = { x = x, z = z, column = column, row = row }
					local hit = workspace:Raycast(Vector3.new(x, up, z), Vector3.new(0, down - up, 0), solid)
					if hit then
						node.h = hit.Position.Y
						if isDanger[hit.Instance] then
							node.kind = "deadly"
						elseif #dangers > 0 and #workspace:GetPartBoundsInBox(CFrame.new(x, node.h, z), Vector3.new(STEP + 2.5, 17, STEP + 2.5), rising) > 0 then
							-- Something that moves is here, above or below: never stood on or hopped.
							node.kind = "deadly"
						elseif #dangers > 0 and #workspace:GetPartBoundsInBox(CFrame.new(x, node.h + 2.7, z), Vector3.new(STEP + 2.5, 6.4, STEP + 2.5), near) > 0 then
							node.kind = "deadly"
							-- (Low enough to hop: nothing of it in the upper part of a jump.)
							node.low = #workspace:GetPartBoundsInBox(CFrame.new(x, node.h + 6.5, z), Vector3.new(STEP + 2.5, 6, STEP + 2.5), near) == 0
						elseif #workspace:GetPartBoundsInBox(CFrame.new(x, node.h + 3.7, z), Vector3.new(2.2, 4.4, 2.2), standing) > 0 then
							node.kind = "blocked"
						else
							node.kind = "floor"
						end
					else
						local deep = workspace:Raycast(Vector3.new(x, down, z), Vector3.new(0, -90, 0), solid)
						local floorY = deep and deep.Position.Y or (down - 90)
						local bad = (deep and isSure[deep.Instance]) or (#sure > 0 and workspace:Raycast(Vector3.new(x, up, z), Vector3.new(0, floorY - 0.5 - up, 0), harm) ~= nil)
						if bad then
							node.kind, node.low = "deadly", true
						elseif deep then
							node.kind = "down"
						else
							node.kind = "nothing"
						end
					end
					nodes[column * 100 + row] = node
				end
			end
			-- Ways down wide enough to fall through: groups of at least 4 touching spots.
			local seen = {}
			for key, node in pairs(nodes) do
				if node.kind == "down" and not seen[key] then
					local queue, members = { key }, {}
					seen[key] = true
					while #queue > 0 do
						local current = table.remove(queue)
						table.insert(members, current)
						for _, shift in ipairs({ 100, -100, 1, -1 }) do
							local other = nodes[current + shift]
							if other and other.kind == "down" and not seen[current + shift] then
								seen[current + shift] = true
								table.insert(queue, current + shift)
							end
						end
					end
					if #members >= 4 then
						local sumX, sumZ = 0, 0
						for _, member in ipairs(members) do
							sumX += nodes[member].x
							sumZ += nodes[member].z
						end
						for _, member in ipairs(members) do
							nodes[member].way = Vector3.new(sumX / #members, feet, sumZ / #members)
						end
					end
				end
			end
			-- Floor beside something deadly costs more to cross.
			for key, node in pairs(nodes) do
				if node.kind == "floor" then
					for _, shift in ipairs({ 100, -100, 1, -1, 101, 99, -101, -99 }) do
						local other = nodes[key + shift]
						if other and other.kind == "deadly" then
							node.edge = true
							break
						end
					end
				end
			end
			return nodes
		end
		local function keyAt(position)
			local column = math.clamp(math.floor((position.X - (centre.X - half + 2)) / STEP + 0.5), 0, side)
			local row = math.clamp(math.floor((position.Z - (centre.Z - half + 2)) / STEP + 0.5), 0, side)
			return column * 100 + row
		end
		---The floor spot to start from: the one under you, or the nearest safe one.
		local function footing(nodes, position, reach)
			local best, bestGap
			for key, node in pairs(nodes) do
				if node.kind == "floor" then
					local gap = (Vector3.new(node.x, 0, node.z) - flat(position)).Magnitude + (node.edge and 1.5 or 0)
					if gap <= reach and (not bestGap or gap < bestGap) then
						best, bestGap = key, gap
					end
				end
			end
			return best
		end
		local STEPS = { { 100, 1 }, { -100, 1 }, { 1, 1 }, { -1, 1 }, { 101, 1.41 }, { 99, 1.41 }, { -101, 1.41 }, { -99, 1.41 } }
		---Is there nothing solid between two spots at waist height? (A pillar taller than the
		---probe starts looks like floor from above.)
		local function clear(a, b)
			local height = math.max(a.h, b.h) + 2.6
			local from = Vector3.new(a.x, height, a.z)
			return workspace:Raycast(from, Vector3.new(b.x, height, b.z) - from, solid) == nil
		end
		---The cheapest safe route from `start` to a spot beside a way down. Returns the list of
		---steps ({ node, hop }) and the way down's middle.
		local function route(nodes, start)
			local cost, from, hopped, open = { [start] = 0 }, {}, {}, { start }
			local closed = {}
			local goal, way
			while #open > 0 do
				local bestIndex, bestKey
				for index, key in ipairs(open) do
					if not bestKey or cost[key] < cost[bestKey] then
						bestIndex, bestKey = index, key
					end
				end
				table.remove(open, bestIndex)
				if not closed[bestKey] then
					closed[bestKey] = true
					local node = nodes[bestKey]
					for _, shift in ipairs({ 100, -100, 1, -1 }) do
						local other = nodes[bestKey + shift]
						if other and other.way then
							goal, way = bestKey, other.way
							break
						end
					end
					if goal then
						break
					end
					for _, step in ipairs(STEPS) do
						local otherKey = bestKey + step[1]
						local other = nodes[otherKey]
						-- (Columns and rows must both stay on the grid: a key off one edge is another row.)
						if other and math.abs(other.column - node.column) <= 1 and math.abs(other.row - node.row) <= 1 then
							if other.kind == "floor" and other.h - node.h <= 6 and clear(node, other) then
								local price = cost[bestKey] + step[2] + (other.edge and 4 or 0) + (other.h - node.h > 1.5 and 2 or 0)
								if not cost[otherKey] or price < cost[otherKey] then
									cost[otherKey], from[otherKey], hopped[otherKey] = price, bestKey, other.h - node.h > 1.5
									table.insert(open, otherKey)
								end
							elseif step[2] == 1 and ((other.kind == "deadly" and other.low) or other.kind == "down" or other.kind == "nothing") then
								-- A hop over one low danger or one missing spot, as a last resort.
								local farKey = otherKey + step[1]
								local far = nodes[farKey]
								if far and far.kind == "floor" and math.abs(far.column - node.column) <= 2 and math.abs(far.row - node.row) <= 2 and math.abs(far.h - node.h) <= 3 and clear({ x = node.x, z = node.z, h = node.h + 3 }, { x = far.x, z = far.z, h = far.h + 3 }) then
									local price = cost[bestKey] + 14 + (far.edge and 4 or 0)
									if not cost[farKey] or price < cost[farKey] then
										cost[farKey], from[farKey], hopped[farKey] = price, bestKey, true
										table.insert(open, farKey)
									end
								end
							end
						end
					end
				end
			end
			if not goal then
				return nil
			end
			local steps = {}
			local key = goal
			while key and key ~= start do
				table.insert(steps, 1, { node = nodes[key], hop = hopped[key] })
				key = from[key]
			end
			return steps, way
		end
		-- (For checking the planner against a model without playing a round.)
		EM.crusherPlan = function(position)
			findDangers()
			local grid = build(position.Y - 3)
			local start = footing(grid, position, 6)
			local found, down = nil, nil
			if start then
				found, down = route(grid, start)
			end
			return grid, start, found, down, side, #dangers
		end
		local dropped, landedY = 0, nil
		local followed, pathed = 0, 0
		local watched, lastFall = nil, 0
		local links = {}
		local trail, trailAt = {}, 0
		local leapAt, builtAt, nodes, builtFeet = 0, 0, nil, nil
		local besideAt
		-- em-55, USER: "do you see the movements i made that time? can you just copy those?"
		-- Yes, from now on: every Crusher round is recorded (where you were, every stud or so,
		-- and where you jumped), and a round that reaches the goal is kept for its map in
		-- EpicMinigames/crusher_routes.json (the quickest one wins). When this map has one, it
		-- is walked again point for point, jumps included, in place of working a route out;
		-- the gaps and dangers are in the same places every round. If it ends up far off the
		-- recorded path it goes back to planning.
		-- em-58, USER: "it's not the exact same everytime so recording it exactly isn't a
		-- fix." Right: the start pad, the crowd and the timing of what moves all differ. So
		-- the recorded round is no longer walked; every round is planned afresh from what is
		-- there. Rounds are still recorded (they show me how a map is meant to be crossed).
		local REPLAY = false
		local ROUTES_FILE = "EpicMinigames/crusher_routes.json"
		local routes = {}
		pcall(function()
			local saved = httpService:JSONDecode(readfile(ROUTES_FILE))
			if type(saved) == "table" then
				routes = saved
			end
		end)
		local mapName = model:FindFirstChild("mapn") and tostring(model.mapn.Value) or tostring(val("mapname", "?"))
		if mapName == "" then
			mapName = "plain"
		end
		---A whole round, top to bottom? (em-55 kept a "2 second round" of 26 points: the
		---script had been reloaded when you were nearly at the goal, and being the quickest it
		---replaced the real one.)
		local function whole(points)
			return type(points) == "table" and #points >= 60 and points[1][2] - points[#points][2] >= 220
		end
		for name, entry in pairs(routes) do
			if type(entry) ~= "table" or not whole(entry.points) then
				routes[name] = nil
			end
		end
		local saved = routes[mapName]
		local recording, recordedAt, reached, reachedAt, startedAt, fellAt = {}, 0, false, nil, nil, nil
		local replayIndex, replayed = 1, 0
		local goalPart = goalModel and goalModel:FindFirstChild("Goal")
		local goalY = goalPart and goalPart:IsA("BasePart") and goalPart.Position.Y or nil
		local function sample(part, jumped)
			if reached then
				return
			end
			local last = recording[#recording]
			local position = part.Position
			if last and position.Y - last[2] > 60 then
				return
			end
			if jumped or not last or (Vector3.new(last[1], last[2], last[3]) - position).Magnitude > 1.2 then
				startedAt = startedAt or os.clock()
				if #recording < 4000 then
					table.insert(recording, { math.floor(position.X * 10) / 10, math.floor(position.Y * 10) / 10, math.floor(position.Z * 10) / 10, jumped and 1 or nil })
				end
			end
			if not fellAt and recording[1] and position.Y < recording[1][2] - 12 then
				fellAt = os.clock()
			end
			if goalY and position.Y < goalY + 22 then
				reached, reachedAt = true, os.clock()
			end
		end
		-- ── Copying the other players (em-185) ──
		-- USER 22 Dec 02:42: "make the crusher handler better/actually work? if you don't know which
		-- way to go through just regular pathfinding. see what other plays do and copy that exactly".
		-- What failed: Christmas Trial, "no safe way down found from here" for 8 s, then crushed. That
		-- map lands you at height 301 and the way on CLIMBS to 330 before the next drop; the planner
		-- below only ever looks for a hole in the floor you are standing on. Order now:
		--   1. the exact trail of a player who is further on (walked, jumped and dropped where they did);
		--   2. a round that reached the goal on this map (yours, or another player's seen since em-185);
		--   3. the planner; 4. the game's pathfinder toward whoever is ahead, the nearest hole, the goal.
		local function onCover(feet)
			local door = model:FindFirstChild("Door")
			return door ~= nil and door:IsA("BasePart") and door.CanCollide and math.abs(door.Position.Y - feet) < 8
		end
		local Follow = EM.makeFollower(round, {
			finished = function(place)
				return goalY ~= nil and place.Y < goalY + 22
			end,
			solid = solid,
			goal = function()
				return goalPart and goalPart.Position
			end,
			race = true,
			tail = function(above)
				return (", crusher %d above"):format(above)
			end,
			wait = function(seconds, above)
				return seconds < 1.2 and above > 25
			end,
			hold = function(here, to, above)
				-- (Unless the crusher leaves no time.)
				if above > 22 and #sure > 0 then
					local next = here + to.Unit * math.min(to.Magnitude, 4)
					local hits = workspace:GetPartBoundsInBox(CFrame.new(next.X, here.Y - 0.5, next.Z), Vector3.new(3, 5, 3), rising)
					return hits[1] and hits[1].Name
				end
			end,
		})
		if saved then
			Follow.recorded = {}
			Follow.fastest = type(saved.run) == "number"
			for index, point in ipairs(saved.points) do
				Follow.recorded[index] = { pos = Vector3.new(point[1], point[2], point[3]), jump = point[4] and true or nil }
			end
		end
		-- Every player who reaches the goal teaches this map, also after I am out: their trail is
		-- kept as the map's saved round when it is the quickest.
		local taughtBy = {}
		task.spawn(function()
			local ends = os.clock() + 150
			while EM.alive and model.Parent and os.clock() < ends and (EM.round == nil or EM.round == round) do
				Trails.step()
				for player, trail in pairs(Trails.of) do
					local crumbs = trail.crumbs
					if not taughtBy[player] and #crumbs > 60 and Follow.finished(crumbs) then
						taughtBy[player] = true
						local points, sound = {}, true
						for index, crumb in ipairs(crumbs) do
							points[index] = { math.floor(crumb.pos.X * 10) / 10, math.floor(crumb.pos.Y * 10) / 10, math.floor(crumb.pos.Z * 10) / 10, crumb.jump and 1 or nil }
							if index > 1 and flat(crumb.pos - crumbs[index - 1].pos).Magnitude > 14 then
								sound = false -- teleported, or seen in pieces
							end
						end
						-- (em-190. Timed from the first drop: before it everybody is waiting for the cover.)
						local fell = crumbs[1].t
						for index = 2, #crumbs do
							if crumbs[index].pos.Y < crumbs[1].pos.Y - 12 then
								fell = crumbs[index].t
								break
							end
						end
						local took = crumbs[#crumbs].t - fell
						local kept = routes[mapName]
						if sound and whole(points) and (not kept or type(kept.run) ~= "number" or took < kept.run) then
							routes[mapName] = { run = math.floor(took * 10) / 10, took = math.floor(took * 10) / 10, points = points, at = os.time(), by = player.Name }
							pcall(function()
								writefile(ROUTES_FILE, httpService:JSONEncode(routes))
							end)
							log(("The Crusher: learned %s from %s (%.1fs, %d points)"):format(mapName, player.Name, took, #points))
						end
					end
				end
				task.wait(0.05)
			end
		end)
		---Walk the recorded round again. False when there is none, or it has been lost.
		local function follow(part, human)
			if not saved or type(saved.points) ~= "table" or #saved.points < 10 then
				return false
			end
			local points = saved.points
			local here = part.Position
			local function gapTo(point)
				return math.sqrt((point[1] - here.X) ^ 2 + (point[3] - here.Z) ^ 2)
			end
			-- (em-56. The first replay stood still for a whole round: it aimed two points
			-- ahead but only counted a point as passed within 2.2 studs of it, so starting
			-- from a different pad it walked to the point it was aiming at, never came near
			-- the one before, and waited there. Now anything passed is skipped in one go and,
			-- when off the path, it picks the path up at the nearest point on this level.)
			-- Points above you are behind you.
			while replayIndex < #points and points[replayIndex][2] - here.Y > 8 do
				replayIndex += 1
			end
			-- Past the furthest of the next few points that is within reach.
			local furthest
			for index = replayIndex, math.min(replayIndex + 10, #points) do
				local point = points[index]
				if point[2] - here.Y < -8 then
					break
				end
				if math.abs(point[2] - here.Y) < 8 and gapTo(point) < 2.4 then
					furthest = index
				end
			end
			if furthest then
				for index = replayIndex, furthest do
					if points[index][4] and human.FloorMaterial ~= Enum.Material.Air and os.clock() - leapAt > 0.35 then
						leapAt = os.clock()
						Move.jump()
					end
				end
				replayIndex = math.min(furthest + 1, #points)
			end
			local point = points[replayIndex]
			if not furthest and gapTo(point) > 5 and math.abs(point[2] - here.Y) < 8 then
				-- Off the path: the nearest later point on this level, if one is close.
				local best, bestGap
				for index = replayIndex, #points do
					local other = points[index]
					if other[2] - here.Y < -8 then
						break
					end
					if math.abs(other[2] - here.Y) < 6 then
						local gap = gapTo(other)
						if not bestGap or gap < bestGap then
							best, bestGap = index, gap
						end
					end
				end
				if best and bestGap <= 14 then
					replayIndex, point = best, points[best]
				else
					return false
				end
			end
			-- A point or two ahead keeps the walk smooth, but never past a jump or a drop.
			local aim = point
			if gapTo(point) < 4 then
				for look = 1, 2 do
					local nextPoint = points[replayIndex + look]
					if not nextPoint or aim[4] or math.abs(nextPoint[2] - here.Y) > 4 then
						break
					end
					aim = nextPoint
				end
			end
			Move.to(Vector3.new(aim[1], part.Position.Y, aim[3]))
			replayed = math.max(replayed, replayIndex)
			return true
		end
		local steps, way
		while round.live() do
			local part, human = root(), humanoid()
			if os.clock() - dangersAt > 2 then
				dangersAt = os.clock()
				findDangers()
			end
			if part and human then
				-- (em-54. "Falling" used to mean "nothing under the feet", which is also true
				-- standing on another player's head beside a gap everyone is queuing for; it
				-- then hovered there steering for a spot "below" until the crusher came. Now
				-- falling means actually dropping, and the feet are wherever solid ground is.)
				local feet = part.Position.Y - 3
				local under = workspace:Raycast(part.Position, Vector3.new(0, -13, 0), solid)
				local dropping = part.AssemblyLinearVelocity.Y < -14 and not (under and part.Position.Y - under.Position.Y < 6)
				local grounded = not dropping
				if grounded and under then
					feet = under.Position.Y
				end
				if human.FloorMaterial ~= Enum.Material.Air then
					if landedY and landedY - feet > 20 then
						dropped += 1
					end
					if not landedY or math.abs(landedY - feet) > 20 then
						landedY = feet
					end
				end
				if human ~= watched then
					watched = human
					local lastHealth = human.Health
					local touches = {}
					table.insert(links, human.StateChanged:Connect(function(_, state)
						if state == Enum.HumanoidStateType.Jumping and mine("inround", false) then
							local body = root()
							if body then
								sample(body, true)
							end
						end
					end))
					table.insert(links, human.Touched:Connect(function(hit)
						if hit and hit.Parent and not hit:IsDescendantOf(human.Parent) then
							table.insert(touches, { at = os.clock(), part = hit, name = ("%s/%s %dx%dx%d%s%s%s%s"):format(hit.Parent.Name, hit.Name, hit.Size.X, hit.Size.Y, hit.Size.Z, hit:FindFirstChildOfClass("TouchTransmitter") and " TOUCH" or "", hit:FindFirstChildWhichIsA("LuaSourceContainer") and " SCRIPT" or "", hit.CanCollide and "" or " ghost", hit.Transparency >= 1 and " unseen" or "") })
							if #touches > 12 then
								table.remove(touches, 1)
							end
						end
					end))
					table.insert(links, human.HealthChanged:Connect(function(health)
						if health < lastHealth - 0.5 then
							local body = root()
							local recent, seen = {}, {}
							local taught = 0
							for _, touch in ipairs(touches) do
								if os.clock() - touch.at < 1 and not seen[touch.name] then
									seen[touch.name] = true
									table.insert(recent, touch.name)
								end
								-- Killed outright while touching something that answers to touch
								-- (and is not the crusher, a player or the goal): remember it.
								local hit = touch.part
								if health <= 0 and lastHealth > 50 and os.clock() - touch.at < 0.5 and hit and hit.Parent and hit ~= crusher and hit:IsDescendantOf(model) and hit:FindFirstChildOfClass("TouchTransmitter") and not (goalModel and hit:IsDescendantOf(goalModel)) and not learned[signature(hit)] then
									learned[signature(hit)] = tostring(val("mapname", "?"))
									taught += 1
								end
							end
							if taught > 0 then
								pcall(function()
									writefile(LEARNED_FILE, httpService:JSONEncode(learned))
								end)
								table.insert(recent, ("(%d of these now remembered as deadly)"):format(taught))
							end
							log(("The Crusher: health %d -> %d at (%d, %d, %d), speed down %d, state %s, crusher at %d, toggle %s, doing: %s; touching: %s; where you were each second: %s"):format(lastHealth, health, body and body.Position.X or 0, body and body.Position.Y or 0, body and body.Position.Z or 0, body and -body.AssemblyLinearVelocity.Y or 0, human:GetState().Name, crusher.Position.Y, Config.EmCrusher and "on" or "off", tostring(round.detail), #recent > 0 and table.concat(recent, ", ") or "nothing", table.concat(trail, " ")))
						end
						lastHealth = health
					end))
				end
				if part.AssemblyLinearVelocity.Y < -5 then
					lastFall = part.AssemblyLinearVelocity.Y
				end
				if os.clock() - trailAt >= 1 then
					trailAt = os.clock()
					table.insert(trail, ("(%d,%d,%d)"):format(part.Position.X, part.Position.Y, part.Position.Z))
					if #trail > 8 then
						table.remove(trail, 1)
					end
				end
				local above = crusher.Position.Y - part.Position.Y
				if mine("inround", false) then
					sample(part, false)
				end
				if not Config.EmCrusher then
					round.detail = "left to you (the toggle is off)"
				elseif REPLAY and follow(part, human) then
					round.detail = ("walking your recorded round, point %d of %d, crusher %d above"):format(replayIndex, #saved.points, above)
				elseif onCover(feet) then
					-- em-189. USER 03:19: "yea i just died still": before the start everybody wanders about
					-- the top and I copied that wandering, so I was 3 seconds late through the hole and
					-- the crusher had me on the climb. Until the cover opens: on it, nothing else.
					local cover = model.Door.Position
					if flat(cover - part.Position).Magnitude > 1.5 then
						Move.to(Vector3.new(cover.X, part.Position.Y, cover.Z))
					end
					Follow.guide = nil
					round.detail = "on the Start cover until it opens"
				elseif Follow.step(part, human, above) then
					followed += 1
				elseif grounded then
					-- On the ground: look, plan, walk.
					if not nodes or os.clock() - builtAt > 0.5 or math.abs(builtFeet - feet) > 4 then
						builtAt, builtFeet = os.clock(), feet
						nodes = build(feet)
						local start = footing(nodes, part.Position, 6)
						steps, way = nil, nil
						if start then
							steps, way = route(nodes, start)
						end
					end
					if steps and way then
						-- The first step still more than 2 studs off.
						while #steps > 0 and (Vector3.new(steps[1].node.x, 0, steps[1].node.z) - flat(part.Position)).Magnitude < 2 do
							table.remove(steps, 1)
						end
						local nextStep = steps[1]
						if nextStep then
							besideAt = nil
							local ahead = steps[2] and not steps[2].hop and not nextStep.hop and steps[2] or nextStep
							Move.to(Vector3.new(ahead.node.x, part.Position.Y, ahead.node.z))
							if nextStep.hop and os.clock() - leapAt > 0.6 then
								leapAt = os.clock()
								Move.to(Vector3.new(nextStep.node.x, part.Position.Y, nextStep.node.z))
								Move.jump()
							end
							round.detail = ("%d steps to the way down, crusher %d above, %d dangers known"):format(#steps, above, #dangers)
						else
							-- Beside it: walk in. A jump only if that has not got you falling within
							-- half a second (one map has an unseen rim round a gap), because a
							-- jump by a crowded gap lands on somebody's head.
							Move.to(Vector3.new(way.X, part.Position.Y, way.Z))
							besideAt = besideAt or os.clock()
							if os.clock() - besideAt > 0.5 and os.clock() - leapAt > 0.7 then
								leapAt = os.clock()
								Move.jump()
							end
							round.detail = ("stepping into the way down, crusher %d above"):format(above)
						end
					else
						-- No way down that can be reached safely (yet).
						local door = model:FindFirstChild("Door")
						if door and door:IsA("BasePart") and math.abs(door.Position.Y - feet) < 8 then
							local goal = Vector3.new(door.Position.X, part.Position.Y, door.Position.Z)
							local away = flat(goal - part.Position).Magnitude
							if away > 1.5 then
								Move.to(goal)
							end
							round.detail = away > 1.5 and ("walking onto the Start cover, %d studs"):format(away) or "standing on the Start cover"
						else
							-- The game's own pathfinder: toward whoever is furthest on, else the nearest
							-- hole, else the goal.
							local aim, tag, bestGap
							for player, trail in pairs(Trails.of) do
								if playerAlive(player) and trail.pos then
									local gap = (trail.pos - part.Position).Magnitude
									if gap > 8 and trail.first and (not bestGap or #trail.crumbs > bestGap) then
										aim, tag, bestGap = trail.pos, player.Name, #trail.crumbs
									end
								end
							end
							if not aim and nodes then
								for _, node in pairs(nodes) do
									if node.way then
										local gap = flat(node.way - part.Position).Magnitude
										if not bestGap or gap < bestGap then
											aim, tag, bestGap = Vector3.new(node.way.X, part.Position.Y, node.way.Z), "a hole", gap
										end
									end
								end
							end
							if not aim and goalPart then
								aim, tag = goalPart.Position, "the goal"
							end
							if aim then
								pathed += 1
								Move.path(round, aim, "crusher " .. tag, 3)
								round.detail = ("pathfinding toward %s, crusher %d above"):format(tag, above)
							else
								round.detail = ("nothing to go toward (crusher %d above)"):format(above)
							end
						end
					end
				else
					-- Falling: steer for the nearest safe spot under you.
					besideAt = nil
					local under = workspace:Raycast(part.Position, Vector3.new(0, -140, 0), solid)
					if under and part.Position.Y - under.Position.Y > 8 then
						local landing = under.Position.Y
						if not nodes or math.abs(builtFeet - landing) > 4 or os.clock() - builtAt > 0.4 then
							builtAt, builtFeet = os.clock(), landing
							nodes = build(landing)
							steps, way = nil, nil
						end
						local safe = footing(nodes, part.Position, 12)
						if safe then
							Move.to(Vector3.new(nodes[safe].x, part.Position.Y, nodes[safe].z))
						end
						round.detail = ("falling, %s, crusher %d above"):format(safe and "steering for a safe spot" or "no safe spot in reach", above)
					elseif not under then
						-- Nothing solid below within reach: a danger may still be (a pit).
						local landing = feet - 30
						if not nodes or math.abs(builtFeet - landing) > 12 then
							builtAt, builtFeet = os.clock(), landing
							nodes = build(landing)
						end
						local safe = footing(nodes, part.Position, 12)
						if safe then
							Move.to(Vector3.new(nodes[safe].x, part.Position.Y, nodes[safe].z))
						end
						round.detail = "falling"
					end
				end
			end
			task.wait(0.05)
		end
		for _, connection in ipairs(links) do
			connection:Disconnect()
		end
		local kept = ""
		if reached and startedAt and whole(recording) then
			local took = reachedAt - (fellAt or startedAt)
			local saved = routes[mapName]
			if not saved or type(saved.run) ~= "number" or took < saved.run then
				routes[mapName] = { run = math.floor(took * 10) / 10, took = math.floor(took * 10) / 10, points = recording, at = os.time(), by = localPlayer.Name }
				pcall(function()
					writefile(ROUTES_FILE, httpService:JSONEncode(routes))
				end)
				kept = (", this round (%.1fs, %d points) is the quickest on record for this map"):format(took, #recording)
			else
				kept = (", reached the goal in %.1fs (the kept round took %.1fs)"):format(took, saved.took)
			end
		end
		local names = {}
		for name in pairs(Follow.used) do
			table.insert(names, name)
		end
		log(("The Crusher: copied players for %d looks (%s; %d changes, %d jumps, waited %d looks for spikes), pathfinding %d looks, last doing: %s"):format(followed, #names > 0 and table.concat(names, ", ") or "nobody", Follow.switches, Follow.jumps, Follow.held, pathed, tostring(round.detail)))
		log(("The Crusher: went down %d floors (map %s, %d dangers known%s)%s"):format(dropped, mapName, #dangers, REPLAY and saved and (", copied your recorded round up to point %d of %d"):format(replayed, #saved.points) or "", kept))
	end

	-- Hurdle Hurry. You are carried down your lane on your own (walk speed is 0, about 18 studs a
	-- second) and the only thing to do is jump. Each lane (`Lanes.L<n>`) holds its hurdles in
	-- `Hurdles`; the bar is the 7-wide part and its top is level with your waist. A jump at the
	-- game's own jump power is above the bar from 0.07 s to 0.44 s after take-off, so the jump is
	-- timed to put the top of the arc (0.255 s) over the bar. USER: "jump over the hurdles on this one".
	EM.handlers["Hurdle Hurry"] = function(round)
		local lanes = round.model:WaitForChild("Lanes", 8)
		local bars = {}
		local function barsOf(lane)
			if not bars[lane] then
				local list = {}
				local folder = lane:FindFirstChild("Hurdles")
				for _, hurdle in ipairs(folder and folder:GetChildren() or {}) do
					for _, piece in ipairs(hurdle:GetChildren()) do
						if piece:IsA("BasePart") and piece.Transparency < 1 and math.max(piece.Size.X, piece.Size.Z) >= 6 then
							table.insert(list, piece)
							break
						end
					end
				end
				bars[lane] = list
			end
			return bars[lane]
		end
		local jumps, lastJump, pairsCleared, quick = 0, 0, 0, 0
		-- One jump: above the bar from RISE to FALL seconds after take-off, down again at AIR;
		-- LAG is what the jump takes to start. USER: "it should jump over every hurdle.
		-- sometimes hurdles are right next to each other so right after jumping one you have to
		-- jump instantly again. make sure it accounts for that". So the take-off is no longer
		-- timed for the nearest bar alone: every bar in the next 45 studs is planned for
		-- together. Bars that fit under one arc are taken in one jump; a bar just past the
		-- landing moves the jump before it earlier, so there is room to rise again, and that
		-- next jump goes the moment the feet are down.
		local RISE, FALL, AIR, LAG, MARGIN = 0.07, 0.44, 0.51, 0.05, 0.35
		---Where to take off next so that the fewest bars ahead are hit. `at` is where I am along the
		---lane, `bars` the bars' places along it (sorted), `speed` studs a second.
		local function plan(at, bars, speed)
			local lag, rise, fall, air = speed * LAG, speed * RISE, speed * FALL, speed * AIR
			local offsets = {}
			for offset = rise + MARGIN + 0.05, fall - MARGIN - 0.05, 0.6 do
				table.insert(offsets, offset)
			end
			table.insert(offsets, fall - MARGIN - 0.05)
			local function search(pos, first, depth)
				-- (first: index of the first bar not yet behind me)
				if not bars[first] or bars[first] - at > 45 then
					return 0, nil
				end
				if depth > 5 then
					-- Out of jumps to think about: whatever is left counts against this line.
					local left = 0
					for index = first, #bars do
						if bars[index] - at <= 45 then
							left += 1
						end
					end
					return left * 60, nil
				end
				local best, bestAt
				local tried = {}
				local function try(q)
					q = math.max(q, pos)
					local key = math.floor(q * 20 + 0.5)
					if tried[key] then
						return
					end
					tried[key] = true
					local cost, index = 0.2, first
					-- Bars run into on the ground before the take-off.
					while bars[index] and bars[index] <= q do
						cost += 100
						index += 1
					end
					local from, land = q + lag, q + lag + air
					while bars[index] and bars[index] <= land do
						local over = bars[index] - from
						local slack = math.min(over - rise, fall - over)
						if slack < 0 then
							cost += 100
						elseif slack < MARGIN then
							cost += 30
						else
							cost += 1 / (slack + 0.5)
						end
						index += 1
					end
					if best and cost >= best then
						return
					end
					local rest = search(land, index, depth + 1)
					if not best or cost + rest < best then
						best, bestAt = cost + rest, q
					end
				end
				try(pos)
				for target = first, math.min(first + 2, #bars) do
					for _, offset in ipairs(offsets) do
						try(bars[target] - lag - offset)
					end
				end
				return best or 0, bestAt
			end
			local start = 1
			while bars[start] and bars[start] <= at do
				start += 1
			end
			local _, q = search(at, start, 1)
			return q
		end

		local axis, target, plannedAt = nil, nil, 0
		while round.live() do
			local part, human = root(), humanoid()
			if part and human and lanes then
				local velocity = flat(part.AssemblyLinearVelocity)
				local speed = velocity.Magnitude
				if speed > 4 then
					axis = axis or velocity.Unit
					local at = part.Position:Dot(axis)
					-- Every bar straight ahead, by its place along the lane. (Every lane is looked
					-- at; only a bar in line with you counts.)
					local ahead = {}
					for _, lane in ipairs(lanes:GetChildren()) do
						for _, bar in ipairs(barsOf(lane)) do
							if bar.Parent then
								local to = flat(bar.Position - part.Position)
								local distance = to:Dot(axis)
								if distance > 0 and distance < 60 and (to - axis * distance).Magnitude < 4 then
									table.insert(ahead, at + distance)
								end
							end
						end
					end
					table.sort(ahead)
					local nearest = ahead[1]
					round.detail = nearest and ("next hurdle in %d studs, %d jumps"):format(nearest - at, jumps) or (jumps .. " jumps, no hurdle ahead")
					local grounded = Move.canLeap(human)
					if nearest and grounded and os.clock() - lastJump > 0.1 then
						if not target or os.clock() - plannedAt > 0.15 then
							target, plannedAt = plan(at, ahead, speed), os.clock()
						end
						if target and at >= target - speed / 120 then
							-- (For the log: how many bars this jump is meant to carry, and whether it
							-- came straight after the last landing.)
							local from, carried = at + speed * LAG, 0
							for _, bar in ipairs(ahead) do
								if bar - from >= speed * RISE and bar - from <= speed * FALL then
									carried += 1
								end
							end
							if carried > 1 then
								pairsCleared += 1
							end
							if os.clock() - lastJump < AIR + LAG + 0.15 then
								quick += 1
							end
							Move.leap(human)
							jumps += 1
							lastJump = os.clock()
							target = nil
						end
					elseif not grounded then
						target = nil
					end
				else
					round.detail = "waiting for the start"
				end
			end
			runService.Heartbeat:Wait()
		end
		log(("Hurdle Hurry: %d jumps, %d of them over two or more hurdles at once, %d taken straight after landing"):format(jumps, pairsCleared, quick))
	end

	-- Compactor Crash. USER (out after 11 s with nothing playing it): "i just died for no
	-- reason?". Watched live: it is musical chairs. While the crusher is up, a few tubes open
	-- (`tubes.Part.tubescript.ready` goes true), fewer than there are players; a tube closes
	-- the moment someone steps into it, and whoever is not in a tube when the crusher comes
	-- down is out. So: the instant tubes open, walk to the open one you can reach before
	-- anyone else, and switch if it is taken first.
	EM.handlers["Compactor Crash"] = function(round)
		local tubes = round.model:WaitForChild("tubes", 8)
		local reached, cycles, switched = 0, 0, 0
		local target, wasOpen, safe = nil, false, false
		local function ready(tube)
			local script = tube:FindFirstChild("tubescript")
			local flag = script and script:FindFirstChild("ready")
			return flag ~= nil and flag.Value == true
		end
		while round.live() do
			local part = root()
			if part and tubes then
				local open = {}
				for _, tube in ipairs(tubes:GetChildren()) do
					if tube:IsA("BasePart") and ready(tube) then
						table.insert(open, tube)
					end
				end
				if #open > 0 and not wasOpen then
					cycles += 1
					safe, target = false, nil
				end
				wasOpen = #open > 0
				-- In a tube already: the closed one I am standing in.
				if not safe and target and not ready(target) and flat(target.Position - part.Position).Magnitude < 5 then
					safe = true
					reached += 1
				end
				if safe then
					round.detail = ("in a tube (%d of %d rounds)"):format(reached, cycles)
				elseif #open > 0 then
					-- The open tube with the fewest players nearer to it than me, then the nearest.
					local best, bestRivals, bestDistance
					for _, tube in ipairs(open) do
						local distance = flat(tube.Position - part.Position).Magnitude
						local rivals = 0
						for _, player in ipairs(playersService:GetPlayers()) do
							local inRound = player:FindFirstChild("inround")
							local body = player ~= localPlayer and player.Character
							local torso = body and body:FindFirstChild("HumanoidRootPart")
							local human = body and body:FindFirstChildOfClass("Humanoid")
							if torso and human and human.Health > 0 and inRound and inRound.Value and flat(tube.Position - torso.Position).Magnitude < distance - 2 then
								rivals += 1
							end
						end
						if not best or rivals < bestRivals or (rivals == bestRivals and distance < bestDistance) then
							best, bestRivals, bestDistance = tube, rivals, distance
						end
					end
					if target and target ~= best then
						switched += 1
					end
					target = best
					Move.to(Vector3.new(best.Position.X, part.Position.Y, best.Position.Z))
					round.detail = ("going to a free tube %d studs away, %d open"):format(bestDistance, #open)
				else
					round.detail = "waiting for the tubes to open"
				end
			end
			runService.Heartbeat:Wait()
		end
		log(("Compactor Crash: got into a tube in %d of %d rounds, changed tube %d times"):format(reached, cycles, switched))
	end

	-- Haunted Hallways. USER: "esp the ghosts and see if you can tell which doors are locked. if
	-- you can tell both esp only the correct doors". The map is a run of `doorset` models,
	-- each with five doors (doors.door1..5), and every door carries an IntValue `chosen`.
	-- Read from two recordings of one round: in each set one door has chosen = 3, and that
	-- was the door standing open later; one has chosen = 2 and a `ghost` part behind it; the
	-- other three have chosen = 1 and never opened (locked). So the right door of every set
	-- is known from the start: only those are marked, in green, through walls. You walk.
	EM.handlers["Haunted Hallways"] = function(round)
		local parent = (gethui and gethui()) or game:GetService("CoreGui")
		local folder = Instance.new("Folder")
		folder.Name = "PotentEpicDoors"
		folder.Parent = parent
		local GREEN = Color3.fromHex("46C47E")
		local marked, count, ghosts = {}, 0, 0
		local function mark(door)
			local anchor = door:FindFirstChildWhichIsA("BasePart", true)
			if not anchor then
				return
			end
			local glow = Instance.new("Highlight")
			glow.Adornee, glow.DepthMode = door, Enum.HighlightDepthMode.AlwaysOnTop
			glow.FillColor, glow.OutlineColor, glow.FillTransparency = GREEN, GREEN, 0.45
			glow.Parent = folder
			local board = Instance.new("BillboardGui")
			board.Adornee, board.AlwaysOnTop, board.Size = anchor, true, UDim2.fromOffset(220, 40)
			board.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
			label.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
			label.TextSize, label.TextColor3, label.TextStrokeTransparency = 20, GREEN, 0.2
			label.Text = "THIS DOOR"
			label.Parent = board
			board.Parent = folder
			marked[door] = { anchor = anchor, label = label }
			count += 1
		end
		while round.live() do
			pcall(function()
				for _, value in ipairs(round.model:GetDescendants()) do
					if value.Name == "chosen" and value:IsA("IntValue") and value.Parent and value.Parent:IsA("Model") then
						local door = value.Parent
						if value.Value == 3 and not marked[door] then
							mark(door)
						elseif value.Value == 2 and marked[door] == nil then
							marked[door] = false
							ghosts += 1
						end
					end
				end
				local part = root()
				local nearest
				for _, entry in pairs(marked) do
					if entry and entry.anchor.Parent and part then
						local away = (entry.anchor.Position - part.Position).Magnitude
						entry.label.Text = ("THIS DOOR  %dm"):format(away / 3.5)
						nearest = math.min(nearest or away, away)
					end
				end
				round.detail = count > 0 and ("%d right doors marked in green, nearest %d studs away"):format(count, nearest or 0) or "looking for the doors"
			end)
			task.wait(0.3)
		end
		folder:Destroy()
		log(("Haunted Hallways: %d right doors marked (%d ghost doors left unmarked)"):format(count, ghosts))
	end

	-- Manic Mining. USER: "what about handler for this?" ("be one of the first 3 to mine a
	-- hidden emerald"). The floor is 116 dirt tiles (`dirts`), and the hidden emeralds are not
	-- hidden from the client at all: they are the parts named `emerald` straight under the
	-- minigame's model (12 x 2 x 12, dressed as dirt), there from the start and removed as
	-- they are found. So: mark every emerald through walls, walk to the nearest one, and
	-- swing the pickaxe on it.
	EM.handlers["Manic Mining"] = function(round)
		local parent = (gethui and gethui()) or game:GetService("CoreGui")
		local folder = Instance.new("Folder")
		folder.Name = "PotentEpicEmeralds"
		folder.Parent = parent
		local GREEN = Color3.fromHex("46C47E")
		local marked, seen, swings = {}, 0, 0
		local lastSwing = 0
		local function mark(emerald)
			local glow = Instance.new("Highlight")
			glow.Adornee, glow.DepthMode = emerald, Enum.HighlightDepthMode.AlwaysOnTop
			glow.FillColor, glow.OutlineColor, glow.FillTransparency = GREEN, GREEN, 0.35
			glow.Parent = folder
			local board = Instance.new("BillboardGui")
			board.Adornee, board.AlwaysOnTop, board.Size = emerald, true, UDim2.fromOffset(220, 40)
			board.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
			label.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
			label.TextSize, label.TextColor3, label.TextStrokeTransparency = 20, GREEN, 0.2
			label.Text = "EMERALD"
			label.Parent = board
			board.Parent = folder
			marked[emerald] = { glow = glow, board = board, label = label }
			seen += 1
		end
		while round.live() do
			pcall(function()
				local part, human = root(), humanoid()
				local nearest, nearestAway
				for _, child in ipairs(round.model:GetChildren()) do
					if child.Name == "emerald" and child:IsA("BasePart") then
						if not marked[child] then
							mark(child)
						end
						if part then
							local away = flat(child.Position - part.Position).Magnitude
							marked[child].label.Text = ("EMERALD  %dm"):format(away / 3.5)
							if not nearestAway or away < nearestAway then
								nearest, nearestAway = child, away
							end
						end
					end
				end
				for emerald, entry in pairs(marked) do
					if not emerald.Parent or emerald.Parent ~= round.model then
						entry.glow:Destroy()
						entry.board:Destroy()
						marked[emerald] = nil
					end
				end
				if nearest and part and human then
					round.detail = ("nearest emerald %d studs away; you walk and mine"):format(nearestAway)
					-- em-95. USER: "don't move my character. just esp it." It used to walk to the
					-- nearest emerald and swing the pickaxe; now it only marks them. You walk and mine.
				else
					round.detail = seen > 0 and "no emerald left to mine" or "looking for the emeralds"
				end
			end)
			task.wait(0.1)
		end
		folder:Destroy()
		log(("Manic Mining: %d emeralds marked"):format(seen))
	end

	----------------------------------------------------------------------------------------------
	-- Gun aim (em-120). USER: "for the last minigame [Flintlock Fight] and any others with
	-- guns. make aimbots. make sure to account for my movement, other players movements, and
	-- the bullets speed and drop."
	-- Every gun in the game works the same way underneath (read from Flintlock, LaserGun,
	-- FreezeRay, RocketLauncher, the Juggernaut blasters and the dodgeball): on a click it
	-- sends the server where the mouse points (Mouse.Hit) and the shot leaves the gun towards
	-- that point. So one aimer serves them all, with the real mouse and nothing else:
	--   * who: the nearest enemy to where you are already pointing that is alive, in the
	--     round, on your screen and not behind a wall (the other team; everyone in a free
	--     for all; only the one "controller" player in one-against-all; monsters if there
	--     are no players to shoot);
	--   * where: not at them but where they will be when the shot arrives. Their speed, the
	--     shot's speed and the delay before the server acts on your click give the meeting
	--     point; the shot's fall over that time is added on top; your own movement is taken
	--     as where your gun will be when the click is acted on;
	--   * how: the pointer is moved until the line from your GUN (not your camera) to where
	--     the game says the mouse points goes through that meeting point, and is checked and
	--     corrected every frame. Then it clicks, if "Fire by itself" is on.
	-- What a gun's shot does is MEASURED: each time you fire, the thing that leaves the gun is
	-- followed for half a second and its speed and fall are kept per gun in
	-- EpicMinigames/guns.json. Until a gun has been measured it uses the figure from its own
	-- script where there is one, or is treated as hitting at once.
	----------------------------------------------------------------------------------------------
	do
		-- (guns2: the first file's falling speeds were averages of a bad measurement; see the measuring below.)
		local GUNS_FILE = "EpicMinigames/guns2.json"
		-- (speed in studs a second, `drop` the downward pull on the shot in studs a second squared)
		local SEED = {
			LaserGun = { speed = 300, drop = 0, from = "its script" },
			DFL_Blaster = { speed = 305, drop = 0, from = "its script" },
			Orinthian_Blaster = { speed = 305, drop = 0, from = "a guess from the DFL blaster" },
			TL_333 = { speed = 305, drop = 0, from = "a guess from the DFL blaster" },
			Lava_Launcher = { speed = 250, drop = 196, from = "its script" },
			bal = { speed = 160, drop = 30, from = "its script" },
			RocketLauncher = { speed = 60, drop = 0, from = "a guess (the classic rocket)" },
			PaintballGun = { speed = 200, drop = 20, from = "a guess (the classic paintball gun)" },
			Slingshot = { speed = 85, drop = 196, from = "a guess (the classic slingshot)" },
			Superball = { speed = 200, drop = 196, from = "a guess (the classic superball)" },
			Flintlock = { speed = 0, drop = 0, from = "not known: treated as hitting at once" },
			-- (Not a ray after all: the tool holds a SnowballLauncher, and 10 measured shots gave 55 studs/s.)
			FreezeRay = { speed = 55, drop = 0, from = "measured 13 Dec: a snowball, 55 studs/s" },
			HarpoonGun = { speed = 0, drop = 0, from = "its script (a ray)" },
		}
		-- Minigames that already aim for themselves, or where the "gun" is not for shooting people.
		-- (em-135. USER, right after an Above Water round with the rocket launcher: "turn off the aimbot for
		-- that last minigame". Above Water is in this list for that reason: no aiming there at all.)
		local OWN = { ["Above Water"] = true, ["Robot Rampage"] = true, ["Accurate Archery"] = true, ["Balloon Platoon"] = true, ["Battleship Skirmish"] = true, ["Block Hunt"] = true, ["Blow Dryer Battle"] = true }
		local NOT_GUNS = { Sword = true, dtsSword = true, Hammer = true, Punch = true, Cutlass = true, Axe = true, Pickaxe = true, Whip = true, Racket = true, BanHammer = true, Stone_Hammer = true, BloxyCola = true, Timebomb = true, Trowel = true, BlowDryer = true, RedBlock = true, BlueBlock = true, Bow = true, Bow_BP = true }
		local learned = {}
		pcall(function()
			if isfile and isfile(GUNS_FILE) then
				local read = httpService:JSONDecode(readfile(GUNS_FILE))
				if type(read) == "table" then
					learned = read
				end
			end
		end)
		local function profile(name)
			local known = learned[name]
			if type(known) == "table" and (known.shots or 0) >= 2 then
				return known, ("measured over %d shots"):format(known.shots)
			end
			local seed = SEED[name]
			if seed then
				return seed, seed.from
			end
			return { speed = 0, drop = 0 }, "not known yet: treated as hitting at once"
		end
		local function isGun(tool)
			if not tool or NOT_GUNS[tool.Name] then
				return false
			end
			if SEED[tool.Name] or learned[tool.Name] then
				return true
			end
			local name = tool.Name:lower()
			for _, word in ipairs({ "gun", "blaster", "launcher", "rifle", "pistol", "ray", "laser", "cannon", "flintlock", "musket", "shooter", "slingshot", "phaser", "tl 333" }) do
				if name:find(word, 1, true) then
					return true
				end
			end
			return false
		end
		local gameMouse = localPlayer:GetMouse()
		local stats = { round = nil, shots = 0, frames = 0, onTarget = 0, targets = 0, told = {} }
		local target, targetLostAt, lastClick = nil, 0, 0
		-- (Juggernaut: the spot wanders over its body, as asked for that round.)
		local wanderPart, wanderOffset, wanderNext = nil, Vector3.zero, 0
		local sensitivity = 1
		pcall(function()
			sensitivity = UserSettings():GetService("UserGameSettings").MouseSensitivity
		end)
		local speeds = setmetatable({}, { __mode = "k" })
		-- ── measuring a gun: follow what leaves it ──
		local watching, lastShotAt, lastShotTool, lastShotFrom, lastShotAlong = false, 0, nil, nil, nil
		local function noteShot(tool, from, along)
			lastShotAt, lastShotTool, lastShotFrom, lastShotAlong = os.clock(), tool, from, along
		end
		table.insert(BeyRivals.connections, workspace.DescendantAdded:Connect(function(thing)
			if watching or not lastShotTool or os.clock() - lastShotAt > 0.6 or not thing:IsA("BasePart") then
				return
			end
			local body = character()
			if body and thing:IsDescendantOf(body) then
				return
			end
			for _, player in ipairs(playersService:GetPlayers()) do
				if player.Character and thing:IsDescendantOf(player.Character) then
					return
				end
			end
			local toolName, from, along = lastShotTool, lastShotFrom, lastShotAlong
			watching = true
			task.spawn(function()
				runService.Heartbeat:Wait()
				runService.Heartbeat:Wait()
				local ok = pcall(function()
					-- (it may already be well on its way by the time it is seen here)
					local out = thing.Parent and (thing.Position - from) or nil
					if not out or out.Magnitude > 90 or (out.Magnitude > 4 and out.Unit:Dot(along) < 0.85) then
						return
					end
					-- em-138. USER: "the aimbot also sucks... just a bit ago it was bugging". That round's log: the
					-- freeze ray's shot was "measured" as falling at 45, 48 and then 0 studs/s2 and the aim went by
					-- the average, far too high. The fall was worked out from three positions 0.2 s apart, and a
					-- shot's position arrives from the server in steps, so the answer was mostly noise. It is read
					-- from the shot's own velocity now (which is sent as it is), over a longer stretch, and what is
					-- kept is the MIDDLE value of the last shots, not a running average one bad reading can drag.
					local t0, p0, v0 = os.clock(), thing.Position, thing.AssemblyLinearVelocity
					task.wait(0.2)
					if not thing.Parent then
						return
					end
					local t1, p1 = os.clock(), thing.Position
					task.wait(0.25)
					local t2 = os.clock()
					local p2 = thing.Parent and thing.Position or nil
					local v2 = thing.Parent and thing.AssemblyLinearVelocity or nil
					local first = (p1 - p0) / (t1 - t0)
					local speed = first.Magnitude
					-- it has to be leaving the gun the way it was aimed, and fast
					if speed < 25 or speed > 3000 or first.Unit:Dot(along) < 0.8 then
						return
					end
					if v0.Magnitude > 20 and math.abs(v0.Magnitude - speed) < speed * 0.5 then
						speed = v0.Magnitude
					end
					local drop
					if v2 and v0.Magnitude > 20 and v2.Magnitude > 5 then
						drop = math.clamp(-(v2.Y - v0.Y) / (t2 - t0), 0, 400)
					elseif p2 then
						local second = (p2 - p1) / (t2 - t1)
						drop = math.clamp(-(second.Y - first.Y) / ((t2 - t0) / 2), 0, 400)
					end
					-- (a shot that is held up against gravity says so itself)
					for _, child in ipairs(thing:GetChildren()) do
						if child:IsA("BodyForce") and thing:IsA("BasePart") then
							drop = math.clamp(workspace.Gravity - child.Force.Y / math.max(thing.AssemblyMass, 0.001), 0, 400)
						end
					end
					local known = type(learned[toolName]) == "table" and learned[toolName] or { shots = 0 }
					known.speeds, known.drops = known.speeds or {}, known.drops or {}
					table.insert(known.speeds, speed)
					if drop then
						table.insert(known.drops, drop)
					end
					for _, list in ipairs({ known.speeds, known.drops }) do
						while #list > 9 do
							table.remove(list, 1)
						end
					end
					local function middle(list, fallback)
						if #list == 0 then
							return fallback
						end
						local sorted = table.clone(list)
						table.sort(sorted)
						return sorted[math.ceil(#sorted / 2)]
					end
					known.speed = middle(known.speeds, speed)
					known.drop = middle(known.drops, 0)
					known.shots = (known.shots or 0) + 1
					drop = drop or 0
					learned[toolName] = known
					pcall(function()
						writefile(GUNS_FILE, httpService:JSONEncode(learned))
					end)
					if known.shots <= 3 or known.shots % 20 == 0 then
						log(("Gun aim: measured the %s's shot: %.0f studs/s, falling at %.0f; kept as %.0f and %.0f over %d shots"):format(toolName, speed, drop, known.speed, known.drop, known.shots))
					end
				end)
				watching = false
			end)
		end))
		-- your own clicks count as shots to measure too
		table.insert(BeyRivals.connections, userInputService.InputBegan:Connect(function(input, onMenu)
			if onMenu or input.UserInputType ~= Enum.UserInputType.MouseButton1 or not EM.round then
				return
			end
			local body = character()
			local tool = body and body:FindFirstChildOfClass("Tool")
			local handle = tool and tool:FindFirstChild("Handle")
			if tool and isGun(tool) and handle and handle:IsA("BasePart") then
				local aim = gameMouse.Hit.Position - handle.Position
				if aim.Magnitude > 1 then
					noteShot(tool.Name, handle.Position, aim.Unit)
				end
			end
		end))
		local aimParts = setmetatable({}, { __mode = "k" })
		---Everyone (or everything) that is mine to shoot this round.
		local function enemies(round)
			local list = {}
			-- em-188. Monster Melee: players are all on one side, the boss has no Humanoid (its health
			-- is an attribute) and is one big model: aim at its largest part that a shot can meet.
			local monster = round.model and round.model:FindFirstChild("boss")
			-- USER 22 Dec 03:07: "make sure the aim helper doesn't aimbot other players during it". So in
			-- this round players are never on the list, not even before the boss is there.
			if round.name == "Monster Melee" or (monster and monster:GetAttribute("Health") ~= nil) then
				local function biggest(thing)
					if thing:IsA("BasePart") then
						return thing
					end
					local kept = aimParts[thing]
					if kept and kept.part.Parent and os.clock() - kept.at < 2 then
						return kept.part
					end
					local best, bestSize
					for _, piece in ipairs(thing:GetDescendants()) do
						if piece:IsA("BasePart") and piece.Transparency < 0.9 and piece.CanQuery then
							local size = piece.Size.X * piece.Size.Y * piece.Size.Z
							if not bestSize or size > bestSize then
								best, bestSize = piece, size
							end
						end
					end
					if best then
						aimParts[thing] = { part = best, at = os.clock() }
					end
					return best
				end
				local function addThing(thing, health)
					local piece = (tonumber(health) or 0) > 0 and biggest(thing)
					if piece then
						table.insert(list, { body = thing, part = piece, name = thing.Name })
					end
				end
				if monster then
					addThing(monster, monster:GetAttribute("Health"))
				end
				for _, name in ipairs({ "minions", "eggs" }) do
					local folder = round.model and round.model:FindFirstChild(name)
					for _, thing in ipairs(folder and folder:GetChildren() or {}) do
						local life = thing:FindFirstChildOfClass("Humanoid")
						addThing(thing, thing:GetAttribute("Health") or (life and life.Health))
					end
				end
				local weapon = round.model and round.model:FindFirstChild("weapon")
				if weapon and weapon:GetAttribute("Active") then
					addThing(weapon, weapon:GetAttribute("Health"))
				end
				return list
			end
			local myTeam = tostring(mine("team", "nteam"))
			local boss = tostring(val("controller", ""))
			-- em-150. USER, after Laser Tag: "it's not aimbotting everyone? it aimbots some people
			-- but not others?" Laser Tag is everyone for themselves, but the game still gives
			-- every player a `team` of red or blue (left over or just for colours), and anyone
			-- with the same word as you was taken for a team-mate and never aimed at. The team
			-- only counts when the round itself says it is a team game.
			local flag = round.model and round.model:FindFirstChild("isteamgame")
			local teams = (flag ~= nil and flag.Value == true) or val("teamGame", false) == true
			for _, player in ipairs(playersService:GetPlayers()) do
				if player ~= localPlayer then
					local inRound = player:FindFirstChild("inround")
					local team = player:FindFirstChild("team")
					local body = player.Character
					local life = body and body:FindFirstChildOfClass("Humanoid")
					local part = body and body:FindFirstChild("HumanoidRootPart")
					if inRound and inRound.Value and life and life.Health > 0 and part then
						local theirs = team and tostring(team.Value) or "nteam"
						local foe
						if boss ~= "" then
							-- one against all: the one, or (when I am the one) all
							foe = boss == localPlayer.Name or player.Name == boss
						else
							foe = not teams or myTeam == "nteam" or theirs == "nteam" or theirs ~= myTeam
						end
						if foe then
							table.insert(list, { body = body, part = part, life = life, name = player.Name })
						end
					end
				end
			end
			if #list == 0 and round.model then
				-- no players to shoot: the round's own creatures
				local mineBody = character()
				for _, thing in ipairs(round.model:GetDescendants()) do
					if thing:IsA("Humanoid") and thing.Health > 0 and thing.Parent and thing.Parent ~= mineBody and not playersService:GetPlayerFromCharacter(thing.Parent) then
						local part = thing.Parent:FindFirstChild("HumanoidRootPart") or thing.Parent:FindFirstChild("Torso") or thing.Parent:FindFirstChildWhichIsA("BasePart")
						if part then
							table.insert(list, { body = thing.Parent, part = part, life = thing, name = thing.Parent.Name })
						end
					end
				end
			end
			return list
		end
		---Where to point so that a shot from `muzzle` meets something at `at` moving at `velocity`.
		local function meeting(muzzle, at, velocity, shot, delay)
			local lead = delay
			local speed = shot.speed or 0
			if speed > 1 then
				-- |at + velocity * (delay + t) - muzzle| = speed * t
				local later = at + velocity * delay
				local gap = later - muzzle
				local a = velocity:Dot(velocity) - speed * speed
				local b = 2 * gap:Dot(velocity)
				local c = gap:Dot(gap)
				local flight
				if math.abs(a) < 1e-6 then
					flight = b ~= 0 and -c / b or nil
				else
					local under = b * b - 4 * a * c
					if under >= 0 then
						local one, two = (-b - math.sqrt(under)) / (2 * a), (-b + math.sqrt(under)) / (2 * a)
						if one > 0 and two > 0 then
							flight = math.min(one, two)
						else
							flight = math.max(one, two)
						end
					end
				end
				if not flight or flight <= 0 or flight > 6 then
					flight = math.min(gap.Magnitude / speed, 6)
				end
				local point = at + velocity * (delay + flight)
				-- the shot falls this far on the way: aim that much higher
				return point + Vector3.new(0, 0.5 * (shot.drop or 0) * flight * flight, 0), flight
			end
			return at + velocity * lead, 0
		end
		local function summary(round)
			if stats.round and stats.frames > 30 then
				log(("Gun aim in %s: on %d targets, shot on the target's line %d%% of the time the right button was held, %d shots fired by it"):format(stats.round, stats.targets, stats.onTarget / stats.frames * 100, stats.shots))
			end
			stats.round, stats.shots, stats.frames, stats.onTarget, stats.targets, stats.told = round and round.name or nil, 0, 0, 0, 0, {}
		end
		-- em-131. USER (Juggernaut): "have it be mostly body and head. if both are covered by
		-- a wall but arm or legs aren't aim for those." Every part of the target is checked
		-- for a clear line from the gun: body and head first, arms and legs only when those
		-- are behind something. Used for every gun round, not only that one.
		local CORE = { UpperTorso = true, LowerTorso = true, Torso = true, Head = true }
		local function clear(from, piece, walls)
			local hit = workspace:Raycast(from, piece.Position - from, walls)
			return not hit or hit.Instance.Transparency >= 0.9 or not hit.Instance.CanCollide
		end
		---The target's body-and-head parts a shot can reach, and (asked for) its limbs.
		local function openParts(foe, from, walls, withLimbs)
			local core, limbs, any = {}, {}, false
			for _, piece in ipairs(foe.body:GetChildren()) do
				if piece:IsA("BasePart") and piece.Name ~= "HumanoidRootPart" and piece.Transparency < 1 then
					if CORE[piece.Name] then
						any = true
						if clear(from, piece, walls) then
							table.insert(core, piece)
						end
					elseif withLimbs and clear(from, piece, walls) then
						table.insert(limbs, piece)
					end
				end
			end
			if not any and clear(from, foe.part, walls) then
				-- (not built like a person: its middle will do)
				table.insert(core, foe.part)
			end
			return core, limbs
		end
		supervise("gun aim", function()
			local previous = os.clock()
			while EM.alive do
				local now = os.clock()
				local dt = math.clamp(now - previous, 1 / 240, 0.1)
				previous = now
				local round = EM.round
				if (round and round.name or nil) ~= stats.round then
					summary(round)
				end
				local body, part, human = character(), root(), humanoid()
				local tool = body and body:FindFirstChildOfClass("Tool")
				local camera = workspace.CurrentCamera
				-- em-129. USER: "make the aimbot way better. make it so that it's like standard
				-- aimbots. if i'm holding rightclick it aimbots and if not it doesn't". It used to
				-- aim all the time and the right button switched it OFF. Now:
				--  * nothing happens until the right button is held;
				--  * on the press it locks onto the enemy nearest the pointer (inside the aim
				--    circle) and stays on that one until you let go, it dies or goes behind a wall;
				--  * holding the right button turns the camera in Roblox, so the VIEW is turned
				--    (by the angle that is off, not by pixels: that overshot) until the pointer
				--    sits on the meeting point;
				--  * and the game is told the mouse points exactly at the meeting point
				--    (`Mouse.Hit`, which every gun here reads), so the shot goes there even while
				--    the view is still catching up.
				local holding = userInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and userInputService:GetFocusedTextBox() == nil
				local exact = Config.EmAimExact ~= false and EM.hookMouseHit()
				if Config.EmAimbot and holding and round and round.live() and not OWN[round.name] and part and human and human.Health > 0 and tool and isGun(tool) and camera and (mousemoverel or exact) and (not isrbxactive or isrbxactive()) then
					local shot, how = profile(tool.Name)
					if not stats.told[tool.Name] then
						stats.told[tool.Name] = true
						log(("Gun aim: %s in %s: shot %s, falling at %.0f (%s)"):format(tool.Name, round.name, (shot.speed or 0) > 1 and ("%.0f studs/s"):format(shot.speed) or "lands at once", shot.drop or 0, how))
					end
					local handle = tool:FindFirstChild("Handle")
					local delay = math.clamp((tonumber(Config.EmAimPing) or 80) / 1000, 0, 0.4)
					local myVelocity = part.AssemblyLinearVelocity
					local muzzleNow = handle and handle:IsA("BasePart") and handle.Position or (part.Position + Vector3.new(0, 1.5, 0))
					-- where the gun will be when the server acts on the click
					local muzzle = muzzleNow + Vector3.new(myVelocity.X, 0, myVelocity.Z) * delay
					local view = camera.ViewportSize
					local pointer = userInputService:GetMouseLocation()
					local circle = tonumber(Config.EmAimFov) or 600
					if circle >= 2000 then
						circle = math.huge
					end
					local walls = RaycastParams.new()
					walls.FilterType = Enum.RaycastFilterType.Exclude
					local best, bestScore
					for _, foe in ipairs(enemies(round)) do
						local velocity = foe.part.AssemblyLinearVelocity
						local kept = speeds[foe.part]
						-- smoothed, and only a little of the up-and-down (a jump is not a path)
						-- em-138. USER: "people jump often". A quarter of the up-and-down speed was carried along as
						-- if it lasted; for a jumper that is wrong both ways. The lead is worked out on the level
						-- now, and somebody in the air is then put where the jump's arc has them when the shot
						-- arrives (their own speed up, gravity down, never below the floor under them).
						local rise = velocity.Y
						velocity = Vector3.new(velocity.X, 0, velocity.Z)
						kept = kept and kept:Lerp(velocity, math.clamp(dt * 12, 0, 1)) or velocity
						speeds[foe.part] = kept
						local point, flight = meeting(muzzle, foe.part.Position, kept, shot, delay)
						do
							local life = foe.life
							local state = life and life:IsA("Humanoid") and life:GetState()
							if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then
								local ahead = flight + delay
								local change = rise * ahead - 0.5 * workspace.Gravity * ahead * ahead
								if change < 0 then
									local floorCheck = RaycastParams.new()
									floorCheck.FilterType = Enum.RaycastFilterType.Exclude
									floorCheck.FilterDescendantsInstances = { foe.body }
									local under = workspace:Raycast(foe.part.Position, Vector3.new(0, -60, 0), floorCheck)
									local room = under and math.max(under.Distance - 3, 0) or 0
									change = math.max(change, -room)
								end
								point += Vector3.new(0, change, 0)
							end
						end
						local screen = camera:WorldToViewportPoint(point)
						local locked = foe.body == target
						-- (the one already locked on may leave the screen: the view follows it)
						if screen.Z > 0 or locked or camera:WorldToViewportPoint(foe.part.Position).Z > 0 then
							walls.FilterDescendantsInstances = { body, foe.body }
							local juggernaut = round.name == "Juggernaut"
							local core, limbs = openParts(foe, muzzleNow, walls, juggernaut)
							if #core == 0 and not juggernaut then
								core, limbs = openParts(foe, muzzleNow, walls, true)
							end
							if #core > 0 or #limbs > 0 then
								-- em-135. USER: "also make sure the aimbot aims for the person closest to my cursor when
								-- i hold right click". The distance to the pointer was measured to where the SHOT had
								-- to go, not to the person: with a slow shot (the rocket: 54 studs/s) that point is far
								-- ahead of a runner, so somebody else could count as "closest". It is the person now.
								local bodyAt = camera:WorldToViewportPoint(foe.part.Position)
								local away = (Vector2.new(bodyAt.X, bodyAt.Y) - pointer).Magnitude
								if locked or (bodyAt.Z > 0 and away <= circle) then
									local score = locked and -1 or away
									if not bestScore or score < bestScore then
										best, bestScore = { foe = foe, point = point, flight = flight, core = core, limbs = limbs }, score
									end
								end
							end
						end
					end
					if best then
						if best.foe.body ~= target then
							target = best.foe.body
							stats.targets += 1
							wanderPart = nil
						end
						targetLostAt = now
						-- Which part of it: the middle when that is open, else the head, else a limb.
						-- Juggernaut: mostly body and head, a new one every second or so, slid to and
						-- never jumped; a part that goes behind a wall is left at once.
						local function among(list, piece)
							return piece ~= nil and table.find(list, piece) ~= nil
						end
						-- em-138. USER: "aim for the torso too. head shots are next to impossible to land". The torso
						-- is the target whenever any of it is open, in every round (the juggernaut included: its
						-- spot now moves between the parts of its torso only); the head only when the torso is
						-- behind something, arms and legs only when the head is too.
						local torso, head = {}, nil
						for _, piece in ipairs(best.core) do
							if piece.Name == "Head" then
								head = piece
							else
								table.insert(torso, piece)
							end
						end
						local pool = #torso > 0 and torso or (head and { head }) or best.limbs
						if round.name == "Juggernaut" and Config.EmJuggAim ~= false and #torso > 1 then
							if not among(torso, wanderPart) or now >= wanderNext then
								wanderPart = torso[math.random(#torso)]
								wanderNext = now + 0.7 + math.random() * 0.9
							end
						else
							wanderPart = #torso > 0 and best.foe.part or pool[1]
						end
						local goal = wanderPart == best.foe.part and Vector3.zero or (wanderPart.Position - best.foe.part.Position)
						wanderOffset = wanderOffset:Lerp(goal, math.clamp(dt * (round.name == "Juggernaut" and 7 or 14), 0, 1))
						best.point += wanderOffset
						local want = best.point - muzzle
						local range = want.Magnitude
						if exact then
							EM.gunAim = best.point
						else
							EM.gunAim = nil
						end
						-- Turning the view: the angle between where the pointer looks and where
						-- the meeting point is, seen from the camera, as mouse travel.
						local origin = camera.CFrame.Position
						local ray = camera:ViewportPointToRay(pointer.X, pointer.Y)
						local toPoint = (best.point - origin).Unit
						local frame = camera.CFrame
						local function angles(direction)
							local localDir = frame:VectorToObjectSpace(direction)
							return math.atan2(localDir.X, -localDir.Z), math.atan2(localDir.Y, math.sqrt(localDir.X ^ 2 + localDir.Z ^ 2))
						end
						local yawNow, pitchNow = angles(ray.Direction)
						local yawWant, pitchWant = angles(toPoint)
						local yawOff, pitchOff = yawWant - yawNow, pitchWant - pitchNow
						local viewAngle = math.acos(math.clamp(ray.Direction.Unit:Dot(toPoint), -1, 1))
						if mousemoverel and viewAngle > 0.002 then
							local move
							if userInputService.MouseBehavior == Enum.MouseBehavior.Default then
								-- (pointer free: it is the pointer that travels, in pixels)
								local screen = camera:WorldToViewportPoint(best.point)
								move = screen.Z > 0 and (Vector2.new(screen.X, screen.Y) - pointer) * 0.75 or Vector2.new(yawOff > 0 and 200 or -200, 0)
							else
								-- (view turning: Roblox turns half a degree per pixel of mouse travel,
								-- times the sensitivity setting, and a little less up and down)
								local perPixel = math.rad(0.5) * math.max(sensitivity, 0.05)
								move = Vector2.new(yawOff / perPixel, -pitchOff / (perPixel * 0.77)) * 0.6
							end
							local top = math.clamp(tonumber(Config.EmAimSpeed) or 3500, 300, 20000) * dt
							if move.Magnitude > top then
								move = move.Unit * top
							end
							if move.Magnitude > 0.3 then
								mousemoverel(move.X, move.Y)
							end
						end
						-- inside the target's own width, seen from here, the shot lands
						local width = math.atan2(1.4, math.max(range, 1))
						stats.frames += 1
						if exact or viewAngle <= width then
							stats.onTarget += 1
							if (Config.EmAimFire or (Config.EmMeleeFire and round and round.name == "Monster Melee")) and mouse1click and now - lastClick > 0.14 then
								lastClick = now
								noteShot(tool.Name, muzzleNow, want.Unit)
								stats.shots += 1
								task.spawn(mouse1click)
							end
						end
						round.aim = ("locked on %s (%s), %d studs, shot takes %.2fs"):format(best.foe.name, wanderPart and wanderPart.Name or "middle", range, best.flight)
					else
						EM.gunAim = nil
						if target and now - targetLostAt > 0.35 then
							target = nil
						end
						round.aim = "right button held: nobody in the aim circle"
					end
				else
					target = nil
					EM.gunAim = nil
					if round then
						round.aim = nil
					end
				end
				runService.RenderStepped:Wait()
			end
		end)
	end

	---Which brain plays this minigame, or nil when it is left to you.
	function EM.pick(name)
		if not Config.EmAuto then
			return nil
		end
		local special = EM.handlers[name]
		if special and Config.EmSpecial then
			return special, "its own handler"
		end
		local category = EM.category(name)
		-- Racing minigames without a handler are the user's to play. USER: "following the person
		-- in the 'lead' basically never works. stop that." (The log agreed: every race it
		-- "won" was 64-98% steered by the user.) Brain.race is kept but no longer chosen.
		-- The same for "stay with a good player" (Other and Luck minigames): USER, asked whether
		-- it should go as well: "turn it off too". Brain.survive is kept but no longer chosen.
		-- Only minigames with their own handler are played for the user now.
		return nil
	end

	----------------------------------------------------------------------------------------------
	-- Rounds.
	----------------------------------------------------------------------------------------------
	local function finish(round, why)
		round.over = true
		EM.round = nil
		local seconds = os.clock() - round.t0
		local model = round.model
		local ended = val("roundended", false) or not val("roundon", true) or (model and model.Parent and model:FindFirstChild("RoundEnd") and model.RoundEnd.Enabled) or false
		local result = ended and "survived" or "out"
		local before = round.wins
		task.spawn(function()
			-- (Stopped at the declaration, the win is added a little later than it used to be.)
			task.wait(round.declared and 9 or 4)
			local won = wins() > before
			local entry = EM.games[round.name] or { played = 0, survived = 0, wins = 0 }
			entry.played += 1
			entry.category = round.category
			entry.brain = round.label or "you"
			if result == "survived" then
				entry.survived += 1
				EM.session.survived += 1
			else
				EM.session.out += 1
			end
			if won then
				entry.wins += 1
				EM.session.wins += 1
			end
			EM.session.rounds += 1
			EM.games[round.name] = entry
			saveGames()
			local steered = round.label and round.ticks and math.floor((round.yoursTicks or 0) / round.ticks * 100 + 0.5) or nil
			entry.steered = steered
			log(("%s (%s) %s: %s after %ds%s"):format(round.name, round.category, round.label or "you played", won and "WON" or result, seconds, steered and steered > 0 and (", you steered " .. steered .. "% of it") or ""))
		end)
	end

	local function begin(name, model)
		local part = root()
		local round = { name = name, model = model, t0 = os.clock(), category = EM.category(name), origin = part and part.Position or Vector3.zero, wins = wins(), detail = "" }
		-- em-85. USER: "after the match has ended the handler should stop. match ends soon as
		-- winners are declared at the top of my screen." The game sets WorkspaceVals.roundended
		-- then, a few seconds before it takes you out of the round (`inround`), and the handlers
		-- kept playing through those seconds. A round is over the moment that flag comes on
		-- (having been seen off first, in case it is still on from the round before).
		function round.live()
			local ended = val("roundended", false) == true
			if not ended then
				round.running = true
			elseif round.running and not round.declared then
				round.declared = true
				log(("%s: winners declared (%s); handler stopped"):format(name, tostring(val("notification", "")):sub(1, 80)))
			end
			return EM.alive and not round.over and not round.declared and mine("inround", false) and model.Parent ~= nil and val("mname", "") == name
		end
		EM.round = round
		Trails.reset()
		local brain, label = EM.pick(name)
		round.label = label
		if brain then
			task.spawn(function()
				-- (The round starts with everyone frozen on their start pad.)
				-- (em-169: an error used to end the handler for the rest of the round; now it is
				-- started again, up to three times, while the round is still on.)
				for attempt = 1, 4 do
					local ok, err = pcall(brain, round)
					pcall(setthreadidentity, 8)
					if ok then
						break
					end
					EM.errors["brain " .. name] = tostring(err)
					log("brain error in " .. name .. ": " .. tostring(err) .. (attempt < 4 and "; starting it again" or "; giving up"))
					task.wait(0.3)
					if attempt == 4 or not (EM.alive and EM.round == round and round.live and round.live()) then
						break
					end
				end
			end)
		end
		return round
	end

	supervise("rounds", function()
		while EM.alive do
			local name = val("mname", "")
			local model = name ~= "" and workspace:FindFirstChild(name) or nil
			local round = EM.round
			if round then
				if not round.live() then
					finish(round)
				else
					Trails.step()
					round.ticks = (round.ticks or 0) + 1
					if Move.yours() then
						round.yoursTicks = (round.yoursTicks or 0) + 1
					end
					local elapsed = os.clock() - round.t0
					if Config.EmRecord then
						if os.clock() - (round.lateAt or 0) > 1.5 then
							round.lateAt = os.clock()
							pcall(Recorder.late, model, name)
						end
						if elapsed > 10 then
							pcall(Recorder.snapshot, model, name, "t10")
						end
						if elapsed > 30 then
							pcall(Recorder.snapshot, model, name, "t30")
						end
					end
				end
			elseif model and mine("inround", false) and val("roundended", false) ~= true then
				begin(name, model)
				if Config.EmRecord then
					pcall(Recorder.snapshot, model, name, "start")
				end
			elseif model and Config.EmRecord and not Recorder.seen["peek" .. name] then
				-- Watching from the lobby still shows the map.
				Recorder.seen["peek" .. name] = true
				pcall(Recorder.snapshot, model, name, "start")
			end
			round = EM.round
			if round then
				EM.status = round.name
				EM.detail = (round.label and (round.label .. ": " .. (round.detail or "")) or (round.aim and ("gun aim: " .. round.aim) or "left to you")) .. (Move.yours() and " (you are steering)" or "")
			elseif name ~= "" and val("roundon", false) then
				EM.status = "Watching " .. name
				EM.detail = tostring(val("notification", ""))
			else
				EM.status = "Lobby"
				EM.detail = tostring(val("notification", ""))
			end
			task.wait(0.1)
		end
	end)

	----------------------------------------------------------------------------------------------
	-- Chores: staying in the rounds and collecting what the game hands out for playing.
	----------------------------------------------------------------------------------------------
	local PLAYTIME = { 300, 600, 900, 1200, 1500, 1800, 2400, 3000, 3600 }
	EM.claims = {}
	-- The obby coin. USER: "auto grabs this coin infront of me as fast as possible ... make it
	-- a toggle". The coin at the end of the lobby obby is workspace.Stuff._ItemSmall.ObbyCoin
	-- (the 3 stud invisible part carries the TouchInterest); a touch gives 3 coins
	-- (Misc.points) and the server puts a new one out about 19 seconds after it goes. The
	-- touch is honoured from anywhere (tested 477 studs away, mid lobby), so this touches
	-- each new coin the moment it appears. The 19 seconds are the server's and cannot be cut.
	-- USER: "make it so that collecting it doesn't give me a white glow and teleport me to
	-- the start area". Watched live: 0.9 s after the coins arrive the server adds a part
	-- `TeleFX` to workspace.Stuff (the glow) and 0.1 s later moves you to the lobby spawn,
	-- wherever you were. Nothing on the client asks for it, so it cannot be refused; instead,
	-- for a few seconds after each grab, the glow is removed as it appears and a jump that
	-- lands at the lobby spawn is undone before the frame is drawn.
	EM.coins = { taken = 0, earned = 0, undone = 0, guard = 0 }
	do
		local lastFrame
		table.insert(BeyRivals.connections, runService.RenderStepped:Connect(function()
			local part = root()
			if not part then
				lastFrame = nil
				return
			end
			if lastFrame and os.clock() < EM.coins.guard and Config.EmObbyCoin and (part.Position - lastFrame.Position).Magnitude > 12 then
				local lobby = workspace:FindFirstChild("Lobby")
				local spawns = lobby and lobby:FindFirstChild("spawns")
				local spawn = spawns and spawns:FindFirstChildWhichIsA("BasePart")
				if spawn and (flat(part.Position) - flat(spawn.Position)).Magnitude < 30 then
					part.CFrame = lastFrame
					EM.coins.undone += 1
					return
				end
			end
			lastFrame = part.CFrame
		end))
		local function watch(stuff)
			table.insert(BeyRivals.connections, stuff.ChildAdded:Connect(function(child)
				if child.Name == "TeleFX" and Config.EmObbyCoin and os.clock() < EM.coins.guard then
					task.defer(function()
						pcall(function()
							child:Destroy()
						end)
					end)
				end
			end))
		end
		task.spawn(function()
			local stuff = workspace:WaitForChild("Stuff", 30)
			if stuff and EM.alive then
				watch(stuff)
			end
		end)
	end
	-- The community chest. USER: "have it auto claim the community chest thing too. it's the
	-- chest i'm standing ontop of." workspace.Lobby.GroupChest.Collect carries a "Claim"
	-- ProximityPrompt that is switched off while the hourly timer over it runs down
	-- (Misc.lastgroupbonus is the time of the last claim). Tested live from 6 studs: firing
	-- the prompt the moment it came on gave 30 coins and restarted the hour. Whether the
	-- server takes it from across the lobby was not seen: it is tried from wherever you are
	-- every few seconds, never by moving you, and the log says from how far it worked.
	EM.chest = { claimed = 0 }
	supervise("groupchest", function()
		local lastTry, told = 0, false
		while EM.alive do
			local lobby = workspace:FindFirstChild("Lobby")
			local chest = lobby and lobby:FindFirstChild("GroupChest")
			local collect = chest and chest:FindFirstChild("Collect")
			local prompt = collect and collect:FindFirstChildOfClass("ProximityPrompt")
			if Config.EmGroupChest and prompt and prompt.Enabled and fireproximityprompt and os.clock() - lastTry > 4 then
				lastTry = os.clock()
				local misc = localPlayer:FindFirstChild("Misc")
				local stamp = misc and misc:FindFirstChild("lastgroupbonus")
				local coins = misc and misc:FindFirstChild("points")
				local before, had = stamp and stamp.Value, coins and coins.Value
				local part = root()
				local away = part and (part.Position - collect.Position).Magnitude or -1
				pcall(fireproximityprompt, prompt)
				local deadline = os.clock() + 3
				while os.clock() < deadline and prompt.Enabled and (not stamp or stamp.Value == before) do
					task.wait(0.1)
				end
				if not prompt.Enabled or (stamp and stamp.Value ~= before) then
					EM.chest.claimed += 1
					told = false
					task.wait(0.5)
					log(("claimed the community chest from %d studs away (%+d coins)"):format(away, coins and had and coins.Value - had or 0))
				elseif not told then
					told = true
					log(("community chest is ready but the claim did not take from %d studs away; it will go through when you are near it"):format(away))
				end
			end
			task.wait(1)
		end
	end)
	supervise("obbycoin", function()
		local touched = {}
		while EM.alive do
			task.wait(0.2)
			if Config.EmObbyCoin and firetouchinterest then
				local stuff = workspace:FindFirstChild("Stuff")
				local item = stuff and stuff:FindFirstChild("_ItemSmall")
				local part = root()
				if item and part then
					for _, coin in ipairs(item:GetChildren()) do
						if coin.Name == "ObbyCoin" and coin:FindFirstChildOfClass("TouchTransmitter") then
							local before = misc("points", 0)
							pcall(firetouchinterest, part, coin, 0)
							pcall(firetouchinterest, part, coin, 1)
							EM.coins.guard = os.clock() + 3.5
							if not touched[coin] then
								touched[coin] = true
								task.delay(2.5, function()
									local gain = misc("points", 0) - before
									if gain > 0 and not coin.Parent then
										EM.coins.taken += 1
										EM.coins.earned += gain
									end
								end)
							end
						end
					end
				end
			end
		end
	end)
	supervise("chores", function()
		while EM.alive do
			task.wait(3)
			local remotes = workspace:FindFirstChild("REs")
			-- The game takes you out of the rounds after a minute without input.
			if Config.EmJoin and mine("playing", true) == false and not val("isparty", false) then
				local playing = localPlayer:FindFirstChild("playing")
				if playing and remotes and remotes:FindFirstChild("otherOption") then
					playing.Value = true
					remotes.otherOption:FireServer("playing", true)
					log("back in the rounds (the game had set you to AFK)")
				end
			end
			local folder = RS:FindFirstChild("RemoteFolder")
			local playEvent = folder and folder:FindFirstChild("PlayEvent")
			if playEvent and mine("dayready", false) then
				if Config.EmDaily and misc("lastday", "") ~= "" and misc("lastday", "") ~= misc("lastclaimday", "") and EM.claims.daily ~= misc("lastday", "") then
					EM.claims.daily = misc("lastday", "")
					playEvent:FireServer("redeemdaily")
					log("claimed the daily reward")
				end
				if Config.EmPlaytime then
					local ok, rewards = pcall(function()
						return httpService:JSONDecode(misc("playtimerewards2", "[]"))
					end)
					local played = misc("playtimetoday2", 0)
					if ok and type(rewards) == "table" then
						for index, reward in ipairs(rewards) do
							local need = PLAYTIME[index]
							local key = "playtime" .. tostring(misc("lastday", "")) .. index
							if need and played >= need and type(reward) == "table" and not reward[3] and not EM.claims[key] then
								EM.claims[key] = true
								playEvent:FireServer("redeemplaytime", index)
								log(("claimed playtime reward %d (%s %s)"):format(index, tostring(reward[1]), tostring(reward[2])))
								task.wait(1)
							end
						end
					end
				end
			end
		end
	end)
end)()

-- ── Why was I out? ────────────────────────────────────────────────────────────────────
-- USER (out 11 to 13 s into four different minigames in half an hour): "i just died for no
-- reason?". Nothing in the log could say why. This keeps the last few seconds of where you
-- were, your health and what you touched, and writes them down whenever a round ends for
-- you inside its first 30 seconds.
;(function()
	local EM = BeyRivals
	local samples, touched = {}, {}
	local startedAt, wasIn, bound = nil, false, nil
	local function note(text)
		pcall(function()
			appendfile("EpicMinigames/log.txt", os.date("%H:%M:%S ") .. text .. "\n")
		end)
	end
	local function watch(body)
		if bound == body then
			return
		end
		bound = body
		for _, piece in ipairs(body:GetDescendants()) do
			if piece:IsA("BasePart") then
				table.insert(EM.connections, piece.Touched:Connect(function(hit)
					if hit and not hit:IsDescendantOf(body) and hit.Parent then
						local name = hit:GetFullName():gsub("^Workspace%.", "")
						if touched[#touched] == nil or touched[#touched].name ~= name then
							table.insert(touched, { name = name, at = os.clock() })
							if #touched > 8 then
								table.remove(touched, 1)
							end
						end
					end
				end))
			end
		end
		local human = body:FindFirstChildOfClass("Humanoid")
		if human then
			table.insert(EM.connections, human.Died:Connect(function()
				table.insert(touched, { name = "(Humanoid.Died fired)", at = os.clock() })
			end))
		end
	end
	task.spawn(function()
		while EM.alive do
			pcall(function()
				local body = localPlayer.Character
				local flag = localPlayer:FindFirstChild("inround")
				local inRound = flag ~= nil and flag.Value == true
				local part = body and body:FindFirstChild("HumanoidRootPart")
				local human = body and body:FindFirstChildOfClass("Humanoid")
				if body then
					watch(body)
				end
				local now = os.clock()
				if inRound and not wasIn then
					startedAt, samples = now, {}
				end
				if inRound and part and human then
					table.insert(samples, { at = now, position = part.Position, health = human.Health, state = human:GetState().Name, floor = human.FloorMaterial.Name, speed = part.AssemblyLinearVelocity.Magnitude })
					if #samples > 40 then
						table.remove(samples, 1)
					end
				end
				if wasIn and not inRound and startedAt and now - startedAt < 30 and #samples > 2 then
					local last, first = samples[#samples], samples[1]
					local jump, lowest = 0, last.health
					for index = 2, #samples do
						jump = math.max(jump, (samples[index].position - samples[index - 1].position).Magnitude)
						lowest = math.min(lowest, samples[index].health)
					end
					local recent = {}
					for _, entry in ipairs(touched) do
						if now - entry.at < 4 then
							table.insert(recent, ("%s (%.1fs before)"):format(entry.name:sub(-70), now - entry.at))
						end
					end
					local health = human and human.Health or -1
					note(("OUT EARLY after %.1fs in %s: health %d at the end (lowest %d in the last %.1fs), biggest move between two looks %.1f studs, height %.1f -> %.1f, last seen %s on %s at %.0f studs/s. Touched: %s"):format(
						now - startedAt, tostring(EM.status), health, lowest, last.at - first.at, jump, first.position.Y, last.position.Y, last.state, last.floor, last.speed, #recent > 0 and table.concat(recent, "; ") or "nothing"))
				end
				wasIn = inRound
			end)
			task.wait(0.1)
		end
	end)
end)()

-- ── Quest items in minigames (Pest Hammer and the like) ───────────────────────────────
-- A quest item ("Find a Pest Hammer in minigames") appears in workspace.Stuff inside the
-- game's _ItemSmall / _ItemBig carrier, the same one the obby coin uses. Whatever sits in a
-- carrier that is not part of the empty carrier and not a coin is marked through walls.
;(function()
	local EM = BeyRivals
	local drops = game:GetService("ReplicatedStorage"):FindFirstChild("Drops")
	local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
	for _, old in ipairs(guiParent:GetChildren()) do
		if old.Name == "PotentEpicItems" then
			old:Destroy()
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "PotentEpicItems"
	folder.Parent = guiParent
	local GOLD = Color3.fromHex("F2B33D")
	local marked = {}
	EM.items = { marked = marked, seen = 0, last = "" }
	local function itemIn(carrier)
		local template = drops and drops:FindFirstChild(carrier.Name)
		for _, child in ipairs(carrier:GetChildren()) do
			local plain = template and template:FindFirstChild(child.Name)
			if not plain and child.Name ~= "ObbyCoin" and (child:IsA("BasePart") or child:IsA("Model") or child:IsA("Tool")) then
				return child
			end
		end
		return nil
	end
	local PINK = Color3.fromRGB(255, 40, 170)
	local function isBone(item)
		return typeof(item) == "Instance" and item.Name:sub(1, 13) == "Skeleton Limb"
	end
	local function mark(carrier, item)
		local anchor = carrier:IsA("BasePart") and carrier or (carrier:IsA("Model") and carrier.PrimaryPart) or carrier:FindFirstChildWhichIsA("BasePart", true)
		if not anchor then
			return
		end
		-- USER (em-71): "esp the hidden bones within the minigames. make sure they're very
		-- visible". The bones are the drops called Skeleton Limb1 to Skeleton Limb5. They get
		-- a solid hot-pink glow, a much bigger label and an arrow over them.
		local bone = isBone(item)
		local colour = bone and PINK or GOLD
		local glow = Instance.new("Highlight")
		glow.Adornee, glow.DepthMode = carrier, Enum.HighlightDepthMode.AlwaysOnTop
		glow.FillColor, glow.OutlineColor, glow.FillTransparency = colour, bone and Color3.new(1, 1, 1) or colour, bone and 0.1 or 0.5
		glow.Parent = folder
		local board = Instance.new("BillboardGui")
		board.Adornee, board.AlwaysOnTop, board.Size = anchor, true, bone and UDim2.fromOffset(420, 110) or UDim2.fromOffset(260, 40)
		board.StudsOffsetWorldSpace = Vector3.new(0, bone and 6 or 4, 0)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency, label.Size = 1, bone and UDim2.new(1, 0, 0.45, 0) or UDim2.fromScale(1, 1)
		label.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
		label.TextSize, label.TextColor3, label.TextStrokeTransparency = bone and 30 or 18, colour, bone and 0 or 0.2
		label.Parent = board
		if bone then
			local arrow = Instance.new("TextLabel")
			arrow.BackgroundTransparency, arrow.Size, arrow.Position = 1, UDim2.new(1, 0, 0.55, 0), UDim2.new(0, 0, 0.45, 0)
			arrow.FontFace = label.FontFace
			arrow.Text, arrow.TextSize, arrow.TextColor3, arrow.TextStrokeTransparency = "▼", 54, colour, 0
			arrow.Parent = board
		end
		board.Parent = folder
		marked[carrier] = { glow = glow, board = board, label = label, anchor = anchor, name = bone and "HIDDEN BONE" or item.Name }
		EM.items.seen += 1
		EM.items.last = item.Name
		if UI.toast then
			if isBone(item) then
				pcall(UI.toast, "Hidden bone", "One is in this minigame. Look for the pink arrow.", 10)
			elseif typeof(item) == "Instance" then
				pcall(UI.toast, "Quest item", item.Name .. " is in this minigame. It is marked in gold.", 8)
			else
				pcall(UI.toast, "Quest", item.Name .. " is marked in gold in the lobby.", 8)
			end
		end
	end
	local looseBones = {}
	local function noteBone(thing)
		if thing.Name:sub(1, 13) == "Skeleton Limb" and (thing:IsA("BasePart") or thing:IsA("Model") or thing:IsA("Tool")) then
			looseBones[thing] = true
		end
	end
	table.insert(EM.connections, workspace.DescendantAdded:Connect(noteBone))
	task.spawn(function()
		for _, thing in ipairs(workspace:GetDescendants()) do
			noteBone(thing)
		end
	end)
	task.spawn(function()
		while EM.alive do
			pcall(function()
				local stuff = workspace:FindFirstChild("Stuff")
				if Config.EmItemEsp and stuff then
					for _, carrier in ipairs(stuff:GetChildren()) do
						if (carrier.Name == "_ItemSmall" or carrier.Name == "_ItemBig") and not marked[carrier] then
							local item = itemIn(carrier)
							if item then
								mark(carrier, item)
							end
						end
					end
				end
				-- A bone lying in the map by itself, not in a carrier.
				if Config.EmItemEsp then
					for bone in pairs(looseBones) do
						if bone:IsDescendantOf(workspace) then
							local holder = bone.Parent
							local inCarrier = holder and (holder.Name == "_ItemSmall" or holder.Name == "_ItemBig")
							if not inCarrier and not marked[bone] and (bone:IsA("BasePart") or bone:FindFirstChildWhichIsA("BasePart", true)) then
								mark(bone, bone)
							end
						else
							looseBones[bone] = nil
						end
					end
				end
				-- Places a quest sends you to. USER (em-70): "esp the beehive", for the Odd
				-- Treasure Hunt step "Find 1 Bottle of Honey": the hive in the lobby with the
				-- "Take honey" prompt. Marked only while the quest list asks for honey.
				local wantsHoney = false
				pcall(function()
					for _, label in ipairs(localPlayer.PlayerGui.GameGui.Objectives.ScrollingFrame:GetDescendants()) do
						if label:IsA("TextLabel") and label.Text:find("Honey", 1, true) then
							wantsHoney = true
						end
					end
				end)
				local hive
				pcall(function()
					hive = workspace.Lobby.QuestStuff.Sets.Beehive.beehive
				end)
				if hive and Config.EmItemEsp and wantsHoney and not marked[hive] then
					mark(hive, { Name = "Beehive (take honey)" })
				end
				local camera = workspace.CurrentCamera
				for carrier, entry in pairs(marked) do
					if not Config.EmItemEsp or not carrier:IsDescendantOf(workspace) or not entry.anchor.Parent or (carrier == hive and not wantsHoney) then
						entry.glow:Destroy()
						entry.board:Destroy()
						marked[carrier] = nil
					elseif camera then
						entry.label.Text = ("%s  %dm"):format(entry.name, (camera.CFrame.Position - entry.anchor.Position).Magnitude / 3.5)
					end
				end
			end)
			task.wait(0.25)
		end
		folder:Destroy()
	end)
end)()

-- ── Lobby quest marks (em-132) ─────────────────────────────────────────────────────────
-- USER: "esp for letter of the day. and how do i do candy cane craze?" Both are lobby quests of
-- the 2026 Christmas event, and what they want is all on this side to read:
--  * Letter of the Day (quest xmas2026_daily): each day's things sit at the unseen markers in
--    Lobby.QuestStuff.Objects.letterLocs.Day<step>.l<n>; the quest's own checklist (in
--    Misc.quests) says which are still to be found. Those markers are shown, the found ones not.
--  * Candy Cane Craze (xmas2026_a, step 1): the igloo's ice block (it only melts while a gear
--    with a lit flame is in your hand: hold its "Melt" prompt 3 s), then the candy cane piles
--    behind it, then back to the Crazed Elf.
-- Shown only in the lobby (never during a round), with "Mark quest items" on.
;(function()
	local EM = BeyRivals
	local httpService = game:GetService("HttpService")
	local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
	for _, old in ipairs(guiParent:GetChildren()) do
		if old.Name == "PotentEpicQuestMarks" then
			old:Destroy()
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "PotentEpicQuestMarks"
	folder.Parent = guiParent
	local GREEN, GOLD, ICE = Color3.fromRGB(60, 255, 120), Color3.fromHex("F2B33D"), Color3.fromRGB(120, 220, 255)
	local marks = {}
	EM.questMarks = { shown = 0, note = "" }
	local function show(part, text, colour, big)
		local entry = marks[part]
		if not entry then
			local board = Instance.new("BillboardGui")
			board.Adornee, board.AlwaysOnTop, board.Size = part, true, UDim2.fromOffset(300, big and 74 or 54)
			board.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency, label.Size = 1, UDim2.new(1, 0, 0.5, 0)
			label.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
			label.TextSize, label.TextStrokeTransparency = big and 22 or 16, 0.1
			label.Parent = board
			local arrow = Instance.new("TextLabel")
			arrow.BackgroundTransparency, arrow.Size, arrow.Position = 1, UDim2.new(1, 0, 0.5, 0), UDim2.new(0, 0, 0.5, 0)
			arrow.FontFace, arrow.Text, arrow.TextSize, arrow.TextStrokeTransparency = label.FontFace, "▼", big and 34 or 24, 0
			arrow.Parent = board
			board.Parent = folder
			local dot = Instance.new("SphereHandleAdornment")
			dot.Adornee, dot.AlwaysOnTop, dot.ZIndex, dot.Radius, dot.Transparency = part, true, 4, big and 1.6 or 1, 0.35
			dot.Parent = folder
			entry = { board = board, label = label, arrow = arrow, dot = dot }
			marks[part] = entry
		end
		entry.wanted = true
		entry.label.TextColor3, entry.arrow.TextColor3, entry.dot.Color3 = colour, colour, colour
		local camera = workspace.CurrentCamera
		entry.label.Text = ("%s  %dm"):format(text, camera and (camera.CFrame.Position - part.Position).Magnitude / 3.5 or 0)
	end
	local function questState()
		local value
		pcall(function()
			value = httpService:JSONDecode(localPlayer.Misc.quests.Value)
		end)
		return type(value) == "table" and value or {}
	end
	task.spawn(function()
		while EM.alive do
			for _, entry in pairs(marks) do
				entry.wanted = false
			end
			pcall(function()
				local round = EM.round
				local inRound = round and round.live and round.live()
				local body = localPlayer.Character
				local rootPart = body and body:FindFirstChild("HumanoidRootPart")
				local lobby = workspace:FindFirstChild("Lobby")
				local stuffRoot = lobby and lobby:FindFirstChild("QuestStuff")
				if not (Config.EmItemEsp and rootPart and stuffRoot) or inRound then
					return
				end
				local state = questState()
				local shown, notes = 0, {}
				-- Letter of the Day.
				local daily = state.xmas2026_daily
				local locs = stuffRoot:FindFirstChild("Objects") and stuffRoot.Objects:FindFirstChild("letterLocs")
				if type(daily) == "table" and locs and (tonumber(daily[2]) or -1) >= 0 then
					local dayFolder = locs:FindFirstChild("Day" .. tostring(daily[1]))
					local list = {}
					pcall(function()
						list = httpService:JSONDecode(daily[3])
					end)
					for _, spot in ipairs(dayFolder and dayFolder:GetChildren() or {}) do
						local index = tonumber(spot.Name:match("^l(%d+)$"))
						local item = index and type(list) == "table" and list[index]
						local done = type(item) == "table" and item.Completed == true
						if spot:IsA("BasePart") and index and not done and (rootPart.Position - spot.Position).Magnitude < 900 then
							local words = type(item) == "table" and tostring(item.Text or ""):gsub("^Find the ", ""):gsub("^Find ", "") or ("letter item " .. index)
							show(spot, words, GREEN, true)
							shown += 1
						end
					end
					if shown > 0 then
						table.insert(notes, ("Letter of the Day: %d to find"):format(shown))
					end
				end
				-- Candy Cane Craze.
				local craze = state.xmas2026_a
				local sets = stuffRoot:FindFirstChild("Sets")
				if type(craze) == "table" and craze[1] == 1 and craze[2] == 0 and sets then
					local ice = sets:FindFirstChild("IglooIceBlock")
					local piles = sets:FindFirstChild("CandyCanePiles")
					local left = 0
					if ice and ice:IsA("BasePart") and ice.Transparency < 1 then
						local held = body:FindFirstChildWhichIsA("Tool")
						local lit = false
						for _, piece in ipairs(held and held:GetDescendants() or {}) do
							lit = lit or (piece:IsA("Fire") and piece.Enabled)
						end
						show(ice, lit and "MELT: hold E 3s" or "MELT: hold a lit fire gear", ICE, true)
						shown += 1
					elseif piles then
						for _, pile in ipairs(piles:GetChildren()) do
							local promptPart = pile:IsA("Model") and pile:FindFirstChild("promptPart")
							local prompt = promptPart and promptPart:FindFirstChildOfClass("ProximityPrompt")
							if prompt and prompt.Enabled then
								show(promptPart, "take", GOLD, false)
								left += 1
								shown += 1
							end
						end
					end
					table.insert(notes, ice and ice.Parent and "Candy Cane Craze: melt the igloo's ice" or ("Candy Cane Craze: %d piles left"):format(left))
				-- (em-133. USER: "I handed in the candy canes already. take away the esp for it." A progress of -1
				-- is the quest FINISHED, not "ready to hand in"; the hand-in mark is for a full count only.)
				elseif type(craze) == "table" and craze[1] == 1 and (tonumber(craze[2]) or 0) >= 1 then
					local elf = stuffRoot:FindFirstChild("NPCs") and stuffRoot.NPCs:FindFirstChild("Crazed Elf")
					local head = elf and elf:FindFirstChild("Head")
					if head then
						show(head, "hand in", GOLD, true)
						shown += 1
					end
				end
				-- Sprucing Up the Tree (em-144. USER: "what does sprucing up the tree quest want me to
				-- do?" then "yes" to marks). Step 6 is "Charge the Portals": the game's hint is "Use the
				-- Bauble Staff near the portals to charge them up", and its list is
				-- {"shopPortal":0,"icePortal":0}. Each of those two models in Sets is marked until its
				-- number is no longer 0. Other steps of this quest are not known yet and get no marks.
				local tree = state.xmas2026
				if type(tree) == "table" and tree[1] == 6 and (tonumber(tree[2]) or -1) >= 0 and sets then
					local list = {}
					pcall(function()
						list = httpService:JSONDecode(tree[3])
					end)
					local held = body:FindFirstChild("Bauble Staff")
					local left = 0
					for name, value in pairs(type(list) == "table" and list or {}) do
						local portal = sets:FindFirstChild(tostring(name))
						local spot = portal and (portal:FindFirstChild("touchpart") or portal:FindFirstChildWhichIsA("BasePart", true))
						if spot and (tonumber(value) or 0) == 0 then
							show(spot, (name == "shopPortal" and "WORKSHOP PORTAL: " or name == "icePortal" and "ICE PORTAL: " or "PORTAL: ") .. (held and "use the Bauble Staff here" or "take out the Bauble Staff"), ICE, true)
							left += 1
							shown += 1
						end
					end
					if left > 0 then
						table.insert(notes, ("Sprucing Up the Tree: %d portals to charge"):format(left))
					end
				end
				-- (em-145) Step 7, "Collect 5 Star Fragments": two in the Workshop Room, two in the Ice
				-- Room (through the portals), one on top of the Christmas tree. Their places are
				-- Objects.starLocs.l1..l5, in the order of the quest's own list.
				local stars = stuffRoot:FindFirstChild("Objects") and stuffRoot.Objects:FindFirstChild("starLocs")
				if type(tree) == "table" and tree[1] == 7 and (tonumber(tree[2]) or -1) >= 0 and stars then
					local list = {}
					pcall(function()
						list = httpService:JSONDecode(tree[3])
					end)
					local left = 0
					for index, item in ipairs(type(list) == "table" and list or {}) do
						local spot = stars:FindFirstChild("l" .. index)
						if spot and spot:IsA("BasePart") and type(item) == "table" and item.Completed ~= true then
							local words = tostring(item.Text or ""):lower()
							local where = words:find("workshop") and "Workshop Room" or words:find("ice") and "Ice Room" or words:find("tree") and "top of the tree" or ""
							show(spot, ("STAR FRAGMENT %d  %s"):format(index, where), GOLD, true)
							left += 1
							shown += 1
						end
					end
					if left > 0 then
						table.insert(notes, ("Sprucing Up the Tree: %d star fragments to find"):format(left))
					end
				end
				EM.questMarks.shown, EM.questMarks.note = shown, table.concat(notes, "; ")
			end)
			for part, entry in pairs(marks) do
				if not entry.wanted or not part.Parent then
					entry.board:Destroy()
					entry.dot:Destroy()
					marks[part] = nil
				end
			end
			task.wait(0.3)
		end
		folder:Destroy()
	end)
end)()

-- ── Baubles (em-149) ─────────────────────────────────────────────────────────────────
-- USER: "esp the bubbles around the map. make it a toggle to esp them." / "they're in the
-- lobby and in minigames". Watched live: they are the Christmas baubles. Each one is a model
-- named `_ItemSmall` in workspace.Stuff holding an unseen `Ro` part and the bauble itself
-- (`blueBauble`, 2 across); in a minigame they come up at the `Ro` spots of the map's `eggos`.
-- Every bauble there gets a Highlight you can see through walls and a tag with its colour
-- and distance, in the lobby and in rounds alike. Only shown, never fetched.
;(function()
	local EM = BeyRivals
	local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
	for _, old in ipairs(guiParent:GetChildren()) do
		if old.Name == "PotentEpicBaubles" then
			old:Destroy()
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "PotentEpicBaubles"
	folder.Parent = guiParent
	local marks = {}
	EM.baubles = { shown = 0, seen = 0 }
	local told = {}
	task.spawn(function()
		while EM.alive do
			local wanted = {}
			pcall(function()
				local stuff = workspace:FindFirstChild("Stuff")
				local body = localPlayer.Character
				local base = body and body:FindFirstChild("HumanoidRootPart")
				if not (Config.EmBaubleEsp and stuff) then
					return
				end
				for _, item in ipairs(stuff:GetChildren()) do
					if item:IsA("Model") and item.Name:sub(1, 5) == "_Item" then
						for _, part in ipairs(item:GetChildren()) do
							if part:IsA("BasePart") and part.Name:lower():find("bauble", 1, true) then
								local mark = marks[part]
								if not mark then
									local glow = Instance.new("Highlight")
									glow.Adornee, glow.DepthMode, glow.FillTransparency, glow.OutlineTransparency = part, Enum.HighlightDepthMode.AlwaysOnTop, 0.35, 0
									glow.FillColor, glow.OutlineColor = part.Color, Color3.new(1, 1, 1)
									glow.Parent = folder
									local tag = Instance.new("BillboardGui")
									tag.Adornee, tag.AlwaysOnTop, tag.Size, tag.StudsOffsetWorldSpace = part, true, UDim2.fromOffset(220, 40), Vector3.new(0, 3, 0)
									local text = Instance.new("TextLabel")
									text.BackgroundTransparency, text.Size, text.TextStrokeTransparency = 1, UDim2.fromScale(1, 1), 0.1
									text.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
									text.TextSize, text.TextColor3 = 16, Color3.fromHex("F2B33D")
									text.Parent = tag
									tag.Parent = folder
									mark = { glow = glow, tag = tag, text = text }
									marks[part] = mark
									EM.baubles.seen += 1
									if not told[part.Name] then
										told[part.Name] = true
										pcall(function()
											appendfile("EpicMinigames/log.txt", os.date("%H:%M:%S ") .. ("Baubles: a %s came up at %d, %d, %d; marked"):format(part.Name, part.Position.X, part.Position.Y, part.Position.Z) .. "\n")
										end)
									end
								end
								local name = part.Name:gsub("[Bb]auble", ""):lower()
								mark.text.Text = ("%s bauble  %dm\n▼"):format(name ~= "" and name or "a", base and (base.Position - part.Position).Magnitude / 3.5 or 0)
								wanted[part] = true
							end
						end
					end
				end
			end)
			-- em-151. USER, standing 7 studs from one in a round: "here's it's infront of me and
			-- not esped." What he meant is the sparkling SPOT the bauble comes out of, not only
			-- the bauble once it is out: an unseen part named `baubleLocation` (one in
			-- workspace.Stuff for the lobby, one inside each minigame's model), whose `glow` and
			-- `star` sparkles are on while it has not been used yet. Those are marked too, with a
			-- ball and a tag where the sparkles are, until the sparkles go off.
			pcall(function()
				if not Config.EmBaubleEsp then
					return
				end
				local body = localPlayer.Character
				local base = body and body:FindFirstChild("HumanoidRootPart")
				local spots = {}
				for _, holder in ipairs(workspace:GetChildren()) do
					if holder:IsA("Model") or holder:IsA("Folder") then
						for _, child in ipairs(holder:GetChildren()) do
							if child.Name == "baubleLocation" and child:IsA("BasePart") then
								table.insert(spots, child)
							end
						end
					end
				end
				for _, spot in ipairs(spots) do
					local lit = false
					for _, piece in ipairs(spot:GetDescendants()) do
						lit = lit or (piece:IsA("ParticleEmitter") and piece.Enabled)
					end
					if lit then
						local anchor = spot:FindFirstChildOfClass("Attachment")
						local offset = anchor and anchor.Position or Vector3.zero
						local mark = marks[spot]
						if not mark then
							local glow = Instance.new("SphereHandleAdornment")
							glow.Adornee, glow.AlwaysOnTop, glow.ZIndex, glow.Radius, glow.Transparency = spot, true, 4, 1.4, 0.3
							glow.CFrame, glow.Color3 = CFrame.new(offset), Color3.fromRGB(120, 220, 255)
							glow.Parent = folder
							local tag = Instance.new("BillboardGui")
							tag.Adornee, tag.AlwaysOnTop, tag.Size, tag.StudsOffset = spot, true, UDim2.fromOffset(260, 44), offset + Vector3.new(0, 3.5, 0)
							local text = Instance.new("TextLabel")
							text.BackgroundTransparency, text.Size, text.TextStrokeTransparency = 1, UDim2.fromScale(1, 1), 0.1
							text.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
							text.TextSize, text.TextColor3 = 18, Color3.fromRGB(120, 220, 255)
							text.Parent = tag
							tag.Parent = folder
							mark = { glow = glow, tag = tag, text = text }
							marks[spot] = mark
							EM.baubles.seen += 1
							pcall(function()
								appendfile("EpicMinigames/log.txt", os.date("%H:%M:%S ") .. ("Baubles: a sparkling bauble spot in %s; marked"):format(spot.Parent and spot.Parent.Name or "?") .. "\n")
							end)
						end
						local at = spot.Position + offset
						mark.text.Text = ("BAUBLE SPOT  %dm\n▼"):format(base and (base.Position - at).Magnitude / 3.5 or 0)
						wanted[spot] = true
					end
				end
			end)
			local shown = 0
			for part, mark in pairs(marks) do
				if not wanted[part] or not part.Parent then
					mark.glow:Destroy()
					mark.tag:Destroy()
					marks[part] = nil
				else
					shown += 1
				end
			end
			EM.baubles.shown = shown
			task.wait(0.3)
		end
		folder:Destroy()
	end)
end)()

-- ── Baubles taken from anywhere (em-174) ─────────────────────────────────────────
-- USER 17 Dec 20:22: "make it so that baubles are collected from anywhere on the map. add a
-- toggle for their collection ... it shouldn't teleport to them or anything. see if you can
-- just collect it from anywhere."
-- From the game's own drops code (PlayerScripts ... dropsModule): a bauble that is out is
-- picked up by YOUR client, when one of your parts touches the item's part, and your client
-- then tells the server which item it was. So the touch is reported for you from wherever
-- you stand and the game's own pick-up code does the rest; your character does not move.
-- Tried live and NOT possible from afar: getting a bauble OUT of a sparkling spot with the
-- Bauble Staff. From 132 and from 807 studs the staff did nothing, and the server never
-- asks where you are pointing, so it goes by where you stand. Those still need you there.
;(function()
	local EM = BeyRivals
	EM.baubleTake = { tried = 0, taken = 0 }
	local asked = {}
	task.spawn(function()
		while EM.alive do
			pcall(function()
				local stuff = workspace:FindFirstChild("Stuff")
				local body = localPlayer.Character
				local base = body and body:FindFirstChild("HumanoidRootPart")
				if not (Config.EmBaubleCollect and stuff and base and firetouchinterest) then
					return
				end
				local now = os.clock()
				-- em-179: USER 17 Dec 20:38 "it's not the same type of thing is why i think. it's
				-- infront of me": what a LOBBY spot gives is a big one, a model `_ItemBig` straight
				-- under workspace (an unseen `Ro` to touch and a `Handle` to look at, nothing
				-- named bauble). Tried on that one: taken from 19 studs without moving, and the
				-- bauble count went 259 -> 268. So every `_ItemBig` is taken too, wherever the
				-- game puts it.
				local items = {}
				for _, holder in ipairs({ stuff, workspace }) do
					for _, item in ipairs(holder:GetChildren()) do
						if item:IsA("Model") and item.Name:sub(1, 5) == "_Item" then
							table.insert(items, item)
						end
					end
				end
				for _, item in ipairs(items) do
					do
						local bauble
						for _, part in ipairs(item:GetDescendants()) do
							if part:IsA("BasePart") and part.Name:lower():find("bauble", 1, true) then
								bauble = part
								break
							end
						end
						if not bauble and item.Name == "_ItemBig" then
							bauble = item:FindFirstChild("Ro") or item:FindFirstChildWhichIsA("BasePart", true)
						end
						local state = asked[item]
						if bauble and (not state or (now - state.at > 1.5 and state.times < 6)) then
							if not state then
								state = { times = 0, from = (bauble.Position - base.Position).Magnitude, name = item.Name == "_ItemBig" and "big bauble" or bauble.Name }
								asked[item] = state
								EM.baubleTake.tried += 1
								local charge = localPlayer:FindFirstChild("Misc") and localPlayer.Misc:FindFirstChild("baublecharge26")
								state.before = charge and charge.Value
							end
							state.at = now
							state.times += 1
							-- em-178: USER 17 Dec 20:37 "it's not collecting the bauble". The pick-up
							-- is a Touched handler on YOUR client, and a touch reported to the server
							-- (firetouchinterest) never runs it: the log showed 4 touches from 5
							-- studs and no bauble counted. So the game's own handler is now called
							-- directly with one of your parts, as a real touch would; the reported
							-- touch is kept as well.
							for _, part in ipairs(item:GetDescendants()) do
								if part:IsA("BasePart") and part:FindFirstChildOfClass("TouchTransmitter") then
									if getconnections then
										local ok, links = pcall(getconnections, part.Touched)
										for _, made in ipairs(ok and links or {}) do
											state.handlers = (state.handlers or 0) + 1
											if made.Function then
												task.spawn(pcall, made.Function, base)
											elseif made.Fire then
												pcall(made.Fire, made, base)
											end
										end
									end
									pcall(firetouchinterest, base, part, 0)
									pcall(firetouchinterest, base, part, 1)
								end
							end
						end
					end
				end
				for item, state in pairs(asked) do
					if not item.Parent then
						asked[item] = nil
						EM.baubleTake.taken += 1
						local charge = localPlayer:FindFirstChild("Misc") and localPlayer.Misc:FindFirstChild("baublecharge26")
						pcall(function()
							appendfile("EpicMinigames/log.txt", os.date("%H:%M:%S ") .. ("Baubles: a %s %.0f studs away is gone after %d tries (%d of the game's own pick-up handlers called); your bauble count %s -> %s%s"):format(state.name, state.from, state.times, state.handlers or 0, tostring(state.before), tostring(charge and charge.Value), (charge and state.before and charge.Value <= state.before) and " - NOT counted" or "") .. "\n")
						end)
					elseif state.times >= 6 and not state.told then
						state.told = true
						pcall(function()
							appendfile("EpicMinigames/log.txt", os.date("%H:%M:%S ") .. ("Baubles: a %s %.0f studs away did not go after 6 touches from afar; left for you to walk to"):format(state.name, state.from) .. "\n")
						end)
					end
				end
			end)
			task.wait(0.3)
		end
	end)
end)()

-- ── Bauble Staff at sparkling spots (em-175) ─────────────────────────────────────
-- USER 17 Dec 20:28: "make it so that as soon as i'm close enough to a sparkling spot it
-- switches to my staff, gets the bauble out, then switches back to what i was using. or if i
-- was using switch off the staff."
-- A sparkling spot is a part named `baubleLocation` (in workspace.Stuff in the lobby, inside
-- the minigame's model in a round) whose sparkles are still on. The staff is used the way its
-- own script does it: the tool's ServerControls is told "Down", held (the cast sound is 2 s),
-- then "Up". How near the server wants you is not in anything the client can read (it did
-- nothing from 132 studs), so a try that brings nothing out is not repeated at that spot
-- until you are 2 studs nearer, and the distance of every success is written to the log.
-- Not done within 30 studs of the two portals or the big tree, where the staff spends baubles.
;(function()
	local EM = BeyRivals
	EM.baubleStaff = { tries = 0, got = 0, farthest = 0 }
	local failed = {}
	local function sparkling(spot)
		local holder = spot:FindFirstChild("Attachment")
		local glow = holder and holder:FindFirstChild("glow")
		return spot:IsA("BasePart") and glow ~= nil and glow.Enabled
	end
	local function note(text)
		pcall(function()
			appendfile("EpicMinigames/log.txt", os.date("%H:%M:%S ") .. text .. "\n")
		end)
	end
	task.spawn(function()
		while EM.alive do
			EM.baubleStaff.beat = os.clock()
			pcall(function()
				local body = localPlayer.Character
				local base = body and body:FindFirstChild("HumanoidRootPart")
				local human = body and body:FindFirstChildOfClass("Humanoid")
				if not (Config.EmBaubleStaff and base and human and human.Health > 0) then
					return
				end
				local bag = localPlayer:FindFirstChildOfClass("Backpack")
				local staff = body:FindFirstChild("Bauble Staff") or (bag and bag:FindFirstChild("Bauble Staff"))
				local remotes = staff and staff:FindFirstChild("Remotes")
				local controls = remotes and remotes:FindFirstChild("ServerControls")
				if not controls then
					return
				end
				local reach = math.clamp(tonumber(Config.EmBaubleReach) or 14, 4, 40)
				local now = os.clock()
				local spot, gap
				local function look(found)
					if found and sparkling(found) then
						local away = (found.Position - base.Position).Magnitude
						local last = failed[found]
						if away <= reach and (not last or away < last.gap - 2 or now - last.at > 20) and (not gap or away < gap) then
							spot, gap = found, away
						end
					end
				end
				for _, child in ipairs(workspace:GetChildren()) do
					if child.Name == "Stuff" then
						for _, inner in ipairs(child:GetChildren()) do
							if inner.Name == "baubleLocation" then
								look(inner)
							end
						end
					elseif child:IsA("Model") or child:IsA("Folder") then
						look(child:FindFirstChild("baubleLocation"))
					end
				end
				if not spot then
					return
				end
				-- (Where the staff spends baubles instead of fetching them.)
				local lobby = workspace:FindFirstChild("Lobby")
				local sets = lobby and lobby:FindFirstChild("QuestStuff") and lobby.QuestStuff:FindFirstChild("Sets")
				if sets then
					for _, name in ipairs({ "shopPortal", "icePortal", "BigChristmasTree" }) do
						local place = sets:FindFirstChild(name)
						if place and (place:GetPivot().Position - base.Position).Magnitude < 30 then
							return
						end
					end
				end
				local held = body:FindFirstChildOfClass("Tool")
				EM.baubleStaff.tries += 1
				if held ~= staff then
					human:EquipTool(staff)
					task.wait(0.35)
				end
				if staff.Parent ~= body then
					note("Bauble Staff: could not take the staff out here (the minigame may not allow tools)")
					failed[spot] = { gap = 0, at = now }
					return
				end
				task.spawn(function()
					pcall(function()
						controls:InvokeServer("Down")
					end)
				end)
				local began = os.clock()
				while os.clock() - began < 4.5 and spot.Parent and sparkling(spot) and staff.Parent == body do
					task.wait(0.1)
				end
				-- em-180: USER 18 Dec 07:45 "it's not collecting the sparkling spots". This call
				-- used to be waited for, and one night the server never answered it (the staff
				-- is taken away and handed back between rounds): the whole watcher stood still
				-- from 02:26 on. Neither call is waited for any more.
				task.spawn(function()
					pcall(function()
						controls:InvokeServer("Up")
					end)
				end)
				task.wait(0.3)
				local done = not (spot.Parent and sparkling(spot))
				if done then
					EM.baubleStaff.got += 1
					EM.baubleStaff.farthest = math.max(EM.baubleStaff.farthest, gap)
					note(("Bauble Staff: got the bauble out of a spot from %.0f studs in %.1fs (farthest that has worked: %.0f)"):format(gap, os.clock() - began, EM.baubleStaff.farthest))
				else
					failed[spot] = { gap = gap, at = os.clock() }
					note(("Bauble Staff: nothing came out from %.0f studs; trying again when you are nearer"):format(gap))
				end
				-- Back to what was in your hand, or nothing if nothing was.
				if held ~= staff and staff.Parent == body then
					if held and held.Parent and held.Parent ~= body then
						human:EquipTool(held)
					else
						human:UnequipTools()
					end
				end
			end)
			task.wait(0.2)
		end
	end)
end)()

-- ── Pets and aura off while hiding (em-137) ────────────────────────────────────────────
-- USER: "two minigames. the zombie one and the hide hunt one. for both of those. remove my pets
-- and aura effects. bring them back as soon as the minigame is over." A pet trailing behind and
-- a glowing aura give a hiding place away. They are taken off the way the shop's own Equip
-- button does it (workspace.REs.shopInteract with the item's name and which slot: tried live,
-- it works in the middle of a round and a second press puts the item back), for both pet slots
-- and both effect slots, and put back the moment the round is over. What was taken off is kept
-- in EpicMinigames/cosmetics.json until it is back on, so a reload or a crash in between still
-- restores it. Only things already owned and equipped are ever sent: nothing is bought.
;(function()
	local EM = BeyRivals
	local httpService = game:GetService("HttpService")
	local FILE = "EpicMinigames/cosmetics.json"
	-- (USER, of Undead Aboard: "not this." The zombie one is Outbreak.)
	local ROUNDS = { ["Hide Hunt"] = true, ["Outbreak"] = true }
	local SLOTS = {
		{ value = "petselected", second = false },
		{ value = "petselected2", second = true },
		{ value = "effectselected", second = false },
		{ value = "effectselected2", second = true },
	}
	local function note(text)
		pcall(function()
			appendfile("EpicMinigames/log.txt", os.date("%H:%M:%S ") .. text .. "\n")
		end)
	end
	local function misc(name)
		local folder = localPlayer:FindFirstChild("Misc")
		return folder and folder:FindFirstChild(name)
	end
	local function remote()
		local folder = workspace:FindFirstChild("REs")
		return folder and folder:FindFirstChild("shopInteract")
	end
	local function owned(name)
		local ok, amount = pcall(function()
			return require(game:GetService("ReplicatedStorage").Inventory).getamount(localPlayer, name)
		end)
		return ok and (tonumber(amount) or 0) > 0
	end
	local function readSaved()
		local ok, data = pcall(function()
			return httpService:JSONDecode(readfile(FILE))
		end)
		return ok and type(data) == "table" and data or nil
	end
	---One press of the shop's Equip button for this item and slot, then wait for the slot to change.
	local function press(name, second, slot, want)
		local event = remote()
		if not event or not owned(name) then
			return false
		end
		event:FireServer(name, second)
		local started = os.clock()
		while os.clock() - started < 2.5 do
			if slot.Value == want then
				return true
			end
			task.wait(0.1)
		end
		return slot.Value == want
	end
	local busy = false
	local function takeOff()
		-- (One at a time: a put-back starting half way through a take-off left an aura off in my own test.)
		while busy do
			task.wait(0.05)
		end
		busy = true
		local saved = readSaved() or {}
		local count = 0
		for _, entry in ipairs(SLOTS) do
			local slot = misc(entry.value)
			local name = slot and slot.Value
			if slot and type(name) == "string" and name ~= "" and name ~= "none" then
				saved[entry.value] = name
				pcall(writefile, FILE, httpService:JSONEncode(saved))
				if press(name, entry.second, slot, "none") then
					count += 1
				end
			end
		end
		busy = false
		return count
	end
	local function putBack()
		while busy do
			task.wait(0.05)
		end
		local saved = readSaved()
		if not saved then
			return 0
		end
		busy = true
		local count, left = 0, {}
		for _, entry in ipairs(SLOTS) do
			local name = saved[entry.value]
			local slot = misc(entry.value)
			if name and slot then
				-- (Something else was put on in the meantime: leave that alone.)
				if slot.Value == "none" or slot.Value == "" then
					if press(name, entry.second, slot, name) then
						count += 1
					else
						left[entry.value] = name
					end
				end
			end
		end
		if next(left) then
			pcall(writefile, FILE, httpService:JSONEncode(left))
		else
			pcall(function()
				if delfile then
					delfile(FILE)
				else
					writefile(FILE, "{}")
				end
			end)
		end
		busy = false
		return count, next(left) ~= nil
	end
	EM.cosmetics = { off = false, takeOff = takeOff, putBack = putBack }
	task.spawn(function()
		task.wait(2)
		while EM.alive do
			pcall(function()
				local round = EM.round
				local hiding = Config.EmHideCosmetics ~= false and round ~= nil and ROUNDS[round.name] == true and round.live ~= nil and round.live()
				if hiding and not EM.cosmetics.off then
					EM.cosmetics.off = true
					local count = takeOff()
					note(("%s: %d pets and effects taken off for the round"):format(round.name, count))
				elseif not hiding then
					local saved = readSaved()
					if EM.cosmetics.off or (saved and next(saved)) then
						local count, missing = putBack()
						EM.cosmetics.off = false
						if count > 0 or missing then
							note(("pets and effects put back: %d%s"):format(count, missing and " (some did not take; trying again)" or ""))
						end
					end
				end
			end)
			task.wait(0.25)
		end
	end)
end)()
