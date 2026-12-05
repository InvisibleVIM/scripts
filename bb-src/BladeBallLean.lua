-- Potent: Blade Ball automatic parry (lean build).
-- This build leaves nothing the game's own scripts can look at: no entry in `shared` or `_G`,
-- no object placed in any game service (the panel lives in the executor's hidden gui), no
-- hooks, no remote touched or listened to. It reads the ball and presses your block key.
local env = getgenv()
local token = {}
env.PotentBladeBallToken = token
task.wait(2)
if env.PotentBladeBallToken ~= token then
	return
end
if env.PotentBladeBall then
	pcall(env.PotentBladeBall.detach)
end

local B = { connections = {}, alive = true, VERSION = "bb-2", errors = {} }
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local localPlayer = Players.LocalPlayer

local FOLDER, SETTINGS = "BladeBall", "BladeBall/settings.json"
local Config = {
	AutoParry = true, LeadMin = 130, LeadMax = 230, UsePing = true, Training = false,
	Spam = true, SpamRange = 28, SpamRate = 16, Input = "Keyboard",
}
pcall(function()
	local saved = HttpService:JSONDecode(readfile(SETTINGS))
	for key, value in pairs(saved) do
		if Config[key] ~= nil and type(Config[key]) == type(value) then
			Config[key] = value
		end
	end
end)
local saving = false
local function save()
	if saving then
		return
	end
	saving = true
	task.delay(0.5, function()
		saving = false
		pcall(function()
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			writefile(SETTINGS, HttpService:JSONEncode(Config))
		end)
	end)
end
B.config = Config
B.parry = { pressed = 0, landed = 0, spam = 0, last = "", clash = false, eta = nil }

-- ── Pressing block ────────────────────────────────────────────────────────────────────
-- "Keyboard" is a real key press made through the operating system (the executor's
-- keypress), the same thing your keyboard does; it needs the Roblox window in front.
-- "Virtual" goes through Roblox's own input service and works with the window behind.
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
local function press()
	local name = blockKeyName()
	local hold = 0.02 + math.random() * 0.03
	local focused = (not isrbxactive) or isrbxactive()
	if Config.Input == "Keyboard" and keypress and keyrelease and focused then
		local code = string.byte(name)
		task.spawn(function()
			keypress(code)
			task.wait(hold)
			keyrelease(code)
		end)
	else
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

-- ── Reading the round ─────────────────────────────────────────────────────────────────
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
	if Config.Training then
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

-- ── The parry ─────────────────────────────────────────────────────────────────────────
-- One incoming ball, one press: `lead` is how long before the ball arrives the key goes
-- down, picked afresh for every ball between the two settings, on top of the ping (what is
-- on screen is already old, and the press takes as long again to reach the server).
local incoming = {}
local lastPress, lastSpam = 0, 0
table.insert(B.connections, RunService.PreRender:Connect(function()
	local ok, err = pcall(function()
		B.parry.clash, B.parry.eta = false, nil
		if not Config.AutoParry then
			return
		end
		local body = localPlayer.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		if not root or not (inRound() or Config.Training) then
			return
		end
		local now = os.clock()
		local lag = Config.UsePing and ping() or 0
		local rival = rivalDistance(root)
		for _, ball in ipairs(balls()) do
			local target = ball:GetAttribute("target")
			local state = incoming[ball]
			if target ~= localPlayer.Name then
				if state and state.pressed then
					-- It was coming at me, a press went out, and now it is someone else's.
					B.parry.landed += 1
				end
				incoming[ball] = nil
				-- Keep hammering through a clash while the ball is on its way to the player
				-- beside me and about to come straight back.
				if Config.Spam and rival and rival <= Config.SpamRange and ball:GetAttribute("from") == localPlayer.Name then
					local speed = ballSpeed(ball)
					if speed > 60 and (ball.Position - root.Position).Magnitude <= Config.SpamRange and rival / speed < 0.25 then
						B.parry.clash = true
						local gap = 1 / math.max(Config.SpamRate, 1)
						if now - lastSpam >= gap * (0.85 + math.random() * 0.3) then
							lastSpam = now
							B.parry.spam += 1
							press()
						end
					end
				end
			else
				if not state then
					local low, high = math.min(Config.LeadMin, Config.LeadMax), math.max(Config.LeadMin, Config.LeadMax)
					state = { lead = (low + math.random() * (high - low)) / 1000, pressed = false }
					incoming[ball] = state
				end
				local speed = ballSpeed(ball)
				local away = math.max((ball.Position - root.Position).Magnitude - 2.5, 0)
				local eta = speed > 1 and away / speed or math.huge
				B.parry.eta = eta
				-- Clash: someone right beside me is hitting it straight back. No single
				-- well-timed press survives that, so the key is hammered, as players do.
				local clash = Config.Spam and rival ~= nil and rival <= Config.SpamRange and speed > 40 and away <= Config.SpamRange + 10
				if clash then
					B.parry.clash = true
					state.pressed = true
					local gap = 1 / math.max(Config.SpamRate, 1)
					if now - lastSpam >= gap * (0.85 + math.random() * 0.3) then
						lastSpam = now
						B.parry.spam += 1
						press()
					end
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

-- ── Panel (in the executor's hidden gui; Right Ctrl shows or hides it) ────────────────
local Palette = {
	STEEL = Color3.fromHex("16212A"), PANEL = Color3.fromHex("1A2731"), RAISED = Color3.fromHex("223442"),
	LINE = Color3.fromHex("2F4757"), TEXT = Color3.fromHex("E9EEF0"), MUTED = Color3.fromHex("8DA2AE"),
	GOLD = Color3.fromHex("F2B33D"), WIN = Color3.fromHex("46C47E"), LOSS = Color3.fromHex("E5484D"),
}
local TITLE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Medium)
local BODY = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
local function create(class, properties, children)
	local instance = Instance.new(class)
	for key, value in pairs(properties or {}) do
		instance[key] = value
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	return instance
end
local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(B.connections, connection)
	return connection
end
local guiParent = gethui and gethui() or game:GetService("CoreGui")
for _, old in ipairs(guiParent:GetChildren()) do
	if old.Name == "PotentBladeBall" then
		old:Destroy()
	end
end
local screen = create("ScreenGui", { Name = "PotentBladeBall", ResetOnSpawn = false, DisplayOrder = 50, Parent = guiParent })
local panel = create("Frame", {
	Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(0, 24, 0.5, -230),
	BackgroundColor3 = Palette.STEEL, BorderSizePixel = 0, Parent = screen,
}, {
	create("UICorner", { CornerRadius = UDim.new(0, 10) }),
	create("UIStroke", { Color = Palette.LINE }),
	create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local order = 0
local function nextOrder()
	order += 1
	return order
end
local titleBar = create("TextLabel", {
	Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 20, TextColor3 = Palette.TEXT,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "POTENT  ·  BLADE BALL", LayoutOrder = nextOrder(), Active = true, Parent = panel,
})
do
	local dragging, origin, start
	connect(titleBar.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, origin, start = true, input.Position, panel.Position
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = input.Position - origin
			panel.Position = UDim2.new(start.X.Scale, start.X.Offset + delta.X, start.Y.Scale, start.Y.Offset + delta.Y)
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end)
end
local function heading(text)
	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, FontFace = TITLE, TextSize = 14, TextColor3 = Palette.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, Text = text:upper(), LayoutOrder = nextOrder(), Parent = panel,
	})
end
local function toggle(text, key)
	local row = create("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Palette.PANEL, AutoButtonColor = false, Text = "", LayoutOrder = nextOrder(), Parent = panel }, { create("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	create("TextLabel", { Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1, FontFace = BODY, TextSize = 14, TextColor3 = Palette.TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = text, Parent = row })
	local groove = create("Frame", { Size = UDim2.fromOffset(34, 16), Position = UDim2.new(1, -44, 0.5, -8), BackgroundColor3 = Palette.RAISED, Parent = row }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local knob = create("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = Palette.MUTED, Parent = groove }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local function refresh()
		local on = Config[key]
		knob.Position = UDim2.fromOffset(on and 20 or 2, 2)
		knob.BackgroundColor3 = on and Palette.STEEL or Palette.MUTED
		groove.BackgroundColor3 = on and Palette.WIN or Palette.RAISED
	end
	refresh()
	connect(row.MouseButton1Click, function()
		Config[key] = not Config[key]
		refresh()
		save()
	end)
end
local function slider(text, key, low, high, step, format)
	local row = create("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Palette.PANEL, LayoutOrder = nextOrder(), Parent = panel }, { create("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	create("TextLabel", { Size = UDim2.new(0.6, 0, 0, 20), Position = UDim2.fromOffset(10, 2), BackgroundTransparency = 1, FontFace = BODY, TextSize = 14, TextColor3 = Palette.TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = text, Parent = row })
	local value = create("TextLabel", { Size = UDim2.new(0.4, -10, 0, 20), Position = UDim2.new(0.6, 0, 0, 2), BackgroundTransparency = 1, FontFace = BODY, TextSize = 13, TextColor3 = Palette.GOLD, TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
	local track = create("TextButton", { Size = UDim2.new(1, -20, 0, 6), Position = UDim2.fromOffset(10, 27), BackgroundColor3 = Palette.RAISED, AutoButtonColor = false, Text = "", Parent = row }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Palette.GOLD, BorderSizePixel = 0, Parent = track }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local function refresh()
		fill.Size = UDim2.fromScale(math.clamp((Config[key] - low) / (high - low), 0, 1), 1)
		value.Text = format(Config[key])
	end
	refresh()
	local held = false
	local function set(x)
		local share = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		Config[key] = math.clamp(math.floor((low + share * (high - low)) / step + 0.5) * step, low, high)
		refresh()
		save()
	end
	connect(track.MouseButton1Down, function(x)
		held = true
		set(x)
	end)
	connect(UserInputService.InputChanged, function(input)
		if held and input.UserInputType == Enum.UserInputType.MouseMovement then
			set(input.Position.X)
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			held = false
		end
	end)
end
local function segmented(key, options)
	local row = create("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Palette.PANEL, LayoutOrder = nextOrder(), Parent = panel }, {
		create("UICorner", { CornerRadius = UDim.new(0, 6) }),
		create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
	local buttons = {}
	local function refresh()
		for option, button in pairs(buttons) do
			local on = Config[key] == option
			button.BackgroundColor3 = on and Palette.GOLD or Palette.RAISED
			button.TextColor3 = on and Palette.STEEL or Palette.TEXT
		end
	end
	for _, option in ipairs(options) do
		local button = create("TextButton", { Size = UDim2.new(1 / #options, -6, 0, 22), AutoButtonColor = false, FontFace = BODY, TextSize = 13, Text = option, Parent = row }, { create("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		buttons[option] = button
		connect(button.MouseButton1Click, function()
			Config[key] = option
			refresh()
			save()
		end)
	end
	refresh()
end
local function note(text)
	return create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, FontFace = BODY, TextSize = 12,
		TextColor3 = Palette.MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = text, LayoutOrder = nextOrder(), Parent = panel,
	})
end

heading("Parry")
toggle("Parry for me", "AutoParry")
slider("Earliest press", "LeadMax", 60, 400, 5, function(v)
	return ("%d ms before"):format(v)
end)
slider("Latest press", "LeadMin", 40, 400, 5, function(v)
	return ("%d ms before"):format(v)
end)
toggle("Add my ping", "UsePing")
toggle("Training balls too", "Training")
heading("Clashes")
toggle("Hammer the key in a clash", "Spam")
slider("Clash distance", "SpamRange", 10, 60, 1, function(v)
	return ("%d studs"):format(v)
end)
slider("Presses a second", "SpamRate", 6, 30, 1, function(v)
	return tostring(v)
end)
heading("How the key is pressed")
segmented("Input", { "Keyboard", "Virtual" })
note("Keyboard is a real key press and needs the Roblox window in front. Virtual works with the window behind.")
heading("Now")
local status = note("")
status.TextColor3 = Palette.TEXT
local unload = create("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Palette.RAISED, FontFace = BODY, TextSize = 14, TextColor3 = Palette.LOSS, Text = "Unload", LayoutOrder = nextOrder(), Parent = panel }, { create("UICorner", { CornerRadius = UDim.new(0, 6) }) })
note("Right Ctrl shows or hides this panel.")
connect(UserInputService.InputBegan, function(input)
	if input.KeyCode == Enum.KeyCode.RightControl then
		screen.Enabled = not screen.Enabled
	end
end)
task.spawn(function()
	while B.alive do
		pcall(function()
			local where = "In the lobby"
			if inRound() then
				where = B.parry.clash and "Clash: hammering the block key" or (B.parry.eta and B.parry.eta < 10 and ("Ball coming, %.2fs away"):format(B.parry.eta) or "In the round")
			end
			B.status = where
			status.Text = ("%s\nParries: %d pressed, %d sent the ball on.\nClash presses: %d.\nLast: %s"):format(where, B.parry.pressed, B.parry.landed, B.parry.spam, B.parry.last ~= "" and B.parry.last or "none yet")
		end)
		task.wait(0.25)
	end
end)

function B.detach()
	B.alive = false
	for _, connection in ipairs(B.connections) do
		connection:Disconnect()
	end
	screen:Destroy()
	if env.PotentBladeBall == B then
		env.PotentBladeBall = nil
	end
end
connect(unload.MouseButton1Click, B.detach)
env.PotentBladeBall = B
