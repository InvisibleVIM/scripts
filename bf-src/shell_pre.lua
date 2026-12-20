-- Potent: Blox Fruits. Right Ctrl shows and hides the menu.
-- Settings are kept in the executor's workspace/BloxFruits.
local loadToken = {}
getgenv().BloxFruitsLoadToken = loadToken
if not game:IsLoaded() then
	game.Loaded:Wait()
end
game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui", 30)
task.wait(3)
if getgenv().BloxFruitsLoadToken ~= loadToken then
	return
end
if not shared then
	return warn("No shared, no script.")
end
loadstring("getfenv().LPH_NO_VIRTUALIZE = function(...) return ... end")()

local BeyRivals = { connections = {}, toggleRefreshers = {}, segmentRefreshers = {}, VERSION = "ss-11", alive = true }
if shared.BloxFruits then
	pcall(shared.BloxFruits.detach)
end
if shared.PotentUniversal then
	pcall(shared.PotentUniversal.detach)
end

-- Services.

local playersService = game:GetService("Players")
local runService = game:GetService("RunService")
local userInputService = game:GetService("UserInputService")
local tweenService = game:GetService("TweenService")
local httpService = game:GetService("HttpService")

local localPlayer = playersService.LocalPlayer

-- Constants.

local SETTINGS_FOLDER = "BloxFruits"
local SETTINGS_FILE = SETTINGS_FOLDER .. "/settings.json"

local STEEL = Color3.fromHex("16212A")
local PANEL = Color3.fromHex("1A2731")
local RAISED = Color3.fromHex("223442")
local LINE = Color3.fromHex("2F4757")
local TEXT = Color3.fromHex("E9EEF0")
local MUTED = Color3.fromHex("8DA2AE")
local GOLD = Color3.fromHex("F2B33D")
local WIN = Color3.fromHex("46C47E")
local LOSS = Color3.fromHex("E5484D")

local DISPLAY_FONT = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local TAB_FONT = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Medium)
local BODY_FONT = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)
local BODY_BOLD = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
local Config = {
	ThemeBackground = "141414",
	ThemeMain = "1E1E1E",
	ThemeAccent = "96D9CF",
	ThemeOutline = "323232",
	ThemeFont = "EBEBEB",
	MenuKey = "RightControl",
	HideOnExecute = false,
	MuteNotifications = false,
	MyMusicOn = false,
	MenuFont = "Own",
	UiLook = "",
	MusicOn = false,
	MyMusicShuffle = true,
	MyMusicMuteGame = true,
	MyMusicVolume = 50,
	MyMusicPlaylist = "All",
	WindowX = -1,
	WindowY = -1,
	UseDefaultTheme = true,
	ThemeName = "Potent",
	AntiAfk = true,
	AutoBattle = false,
	AutoLaunch = true,
	PerfectRip = true,
	TiltLaunch = false,
	PilotLevel = 1,
	Lookahead = true,
	LookaheadMs = 8,
	FrameCapMs = 14,
	PerfectClash = true,
	AutoCounter = true,
	AutoGuard = true,
	Aggression = 1.5,
	ModelHumans = true,
	SafeRidge = true,
	RunClock = true,
	CrushGuard = true,
	AbsBurst = true,
	SpinOutRace = true,
	StadiumAware = true,
	BossCrushGuard = true,
	DeepFinish = true,
	AbilityCrushGuard = true,
	MutualCrush = true,
	PlayStyle = "Auto",
	RimAbilityGuard = true,
	LongGuardVeto = true,
	RushGuard = true,
	RushGuardSpeed = 22,
	SafeCounter = true,
	Assist = false,
	AssistGuard = true,
	AssistCounter = true,
	AssistClash = true,
	AssistRip = true,
	AssistDodge = false,
	AssistRim = true,
	Spot2v2 = "1st",
	Spot3v3 = "1st",
	AutoReady = true,
	DeepMs = 5,
	DeepHorizon = 600,
	DeepTolerance = 0.3,
	RimBrace = true,
	SweepDodge = true,
	SpinRace = true,
	ClassicAI = true,
	TraitItem = "",
	DrawSize = "x10",
	DrawKeep = 0,
	DrawMax = 0,
	DrawWant_bey = true,
	DrawWant_aura = false,
	DrawWant_break = false,
	DrawWant_launch = false,
	DrawWant_trail = false,
	DrawWant_finish = false,
	DrawWant_emote = false,
	PullSize = "x10",
	PullStop = "Mythic",
	PullTickets = true,
	PullMax = 0,
	NameStop = "Mythic",
	NameLucky = false,
	NameMax = 0,
	NameSlot = 0,
	NameBoost = 0,
	TraitSlot = 1,
	TraitUseCoins = true,
	TraitMaxRolls = 0,
	TraitWant_Apex = true,
	TraitWant_Balanced = false,
	TraitWant_Sharp3 = false,
	TraitWant_Sturdy3 = false,
	TraitWant_Enduring3 = false,
	TraitWant_Swift2 = false,
	TraitWant_Sharp2 = false,
	TraitWant_Sturdy2 = false,
	TraitWant_Enduring2 = false,
	TraitWant_Swift1 = false,
	TraitWant_Sharp1 = false,
	TraitWant_Sturdy1 = false,
	TraitWant_Enduring1 = false,
	PlanLaunch = true,
	AutoQueue = false,
	QueueMode = "Queue",
	AutoSkipReplay = false,
	StayActive = true,
}
-- ============================================================
-- Universal tools: the same set in every game. A host script (a game's own script, or the
-- standalone Universal one) hands over its menu kit and its settings table; this block adds the
-- pages (group "Universal") and runs every feature off the settings, so a switch in the menu, a
-- key bound to it and a saved setting are all the same thing. Fly is Infinite Yield's (sFLY /
-- NOFLY: BodyGyro + BodyVelocity on the root, W A S D and Q E, 50 studs a second times the
-- speed); max zoom is its maxzoom (CameraMaxZoomDistance); spectate is its view.
-- ============================================================
local PotentUniversal = {}
PotentUniversal.DEFAULTS = {
	UFly = false, K_UFly = "None", P_UFly = false, UFlyVehicle = false, K_UFlyVehicle = "None", P_UFlyVehicle = false,
	NoClip = false, K_NoClip = "None", P_NoClip = false, ClickTeleport = false, K_ClickTeleport = "None", P_ClickTeleport = false,
	USpeedOn = false, K_USpeedOn = "None", P_USpeedOn = false, UJumpOn = false, K_UJumpOn = "None", P_UJumpOn = false,
	UInfJump = false, K_UInfJump = "None", P_UInfJump = false, UBhop = false, K_UBhop = "None", P_UBhop = false,
	UAirWalk = false, K_UAirWalk = "None", P_UAirWalk = false, UFloat = false, K_UFloat = "None", P_UFloat = false,
	UGravityOn = false, K_UGravityOn = "None", P_UGravityOn = false, USpin = false, K_USpin = "None", P_USpin = false,
	UDirection = false, K_UDirection = "None", P_UDirection = false, UFollow = false, K_UFollow = "None", P_UFollow = false,
	UJoinNotes = false, K_UJoinNotes = "None", P_UJoinNotes = false, UEsp = false, K_UEsp = "None", P_UEsp = false,
	UEspChams = true, K_UEspChams = "None", P_UEspChams = false, UEspNames = true, K_UEspNames = "None", P_UEspNames = false,
	UEspDistance = true, K_UEspDistance = "None", P_UEspDistance = false, UEspHealth = true, K_UEspHealth = "None", P_UEspHealth = false,
	UEspTracers = false, K_UEspTracers = "None", P_UEspTracers = false, UEspSkeleton = false, K_UEspSkeleton = "None", P_UEspSkeleton = false,
	UEspTeam = true, K_UEspTeam = "None", P_UEspTeam = false, UEspTeamCheck = false, K_UEspTeamCheck = "None", P_UEspTeamCheck = false,
	UEspNpc = false, K_UEspNpc = "None", P_UEspNpc = false, UFullbright = false, K_UFullbright = "None", P_UFullbright = false,
	UNoFog = false, K_UNoFog = "None", P_UNoFog = false, UCrosshair = false, K_UCrosshair = "None", P_UCrosshair = false,
	UFovOn = false, K_UFovOn = "None", P_UFovOn = false, UZoomOn = false, K_UZoomOn = "None", P_UZoomOn = false,
	UThirdPerson = false, K_UThirdPerson = "None", P_UThirdPerson = false, UFirstPerson = false, K_UFirstPerson = "None", P_UFirstPerson = false,
	UFreecam = false, K_UFreecam = "None", P_UFreecam = false, USensOn = false, K_USensOn = "None", P_USensOn = false,
	URollOn = false, K_URollOn = "None", P_URollOn = false, UNoShake = false, K_UNoShake = "None", P_UNoShake = false,
	UHideSelf = false, K_UHideSelf = "None", P_UHideSelf = false, UNoAccessories = false, K_UNoAccessories = "None", P_UNoAccessories = false,
	UNoAnim = false, K_UNoAnim = "None", P_UNoAnim = false, UAnimSpeedOn = false, K_UAnimSpeedOn = "None", P_UAnimSpeedOn = false,
	UNoRagdoll = false, K_UNoRagdoll = "None", P_UNoRagdoll = false, UXray = false, K_UXray = "None", P_UXray = false,
	UNoParticles = false, K_UNoParticles = "None", P_UNoParticles = false, UNoTextures = false, K_UNoTextures = "None", P_UNoTextures = false,
	UNoShadows = false, K_UNoShadows = "None", P_UNoShadows = false, UNoEffects = false, K_UNoEffects = "None", P_UNoEffects = false,
	UClickDelete = false, K_UClickDelete = "None", P_UClickDelete = false, UEspTouch = false, K_UEspTouch = "None", P_UEspTouch = false,
	UEspPrompt = false, K_UEspPrompt = "None", P_UEspPrompt = false, UEspClick = false, K_UEspClick = "None", P_UEspClick = false,
	UEspTool = false, K_UEspTool = "None", P_UEspTool = false, UFps = false, K_UFps = "None", P_UFps = false,
	UPing = false, K_UPing = "None", P_UPing = false, UFpsCapOn = false, K_UFpsCapOn = "None", P_UFpsCapOn = false,
	UHideGui = false, K_UHideGui = "None", P_UHideGui = false, UAntiAfk = true, K_UAntiAfk = "None", P_UAntiAfk = false,
	UOffOnDeath = false, K_UOffOnDeath = "None", P_UOffOnDeath = false, UFlySpeed = 1, UFlyKeyHold = false, ClickTeleportKey = "LeftControl",
	USpeed = 50, UJump = 100, UGravity = 60, USpinSpeed = 10, UEspRange = 2000, UEspObjRange = 500,
	UCrosshairSize = 8, UFov = 90, UZoom = 2000, UFreecamSpeed = 60, USens = 1, USelfAlpha = 1,
	UAnimSpeed = 1, URoll = 0, UDeleteKey = "LeftAlt", UFpsCap = 240, UWaypoints = "{}", UPanicKey = "End",
	MenuSet = "Game", UBinds = "{}", UBindsRev = 1, UMoveRev = 1,
}
-- The keys a game starts with until you set your own there.
PotentUniversal.BINDS = {  }
-- Every switch, in menu order. Each one can have a key (settings key "K_" .. key), and can show
-- that key beside itself (settings key "P_" .. key).
PotentUniversal.TOGGLES = {
	{ key = "UFly", name = "Fly", page = "Movement" },
	{ key = "UFlyVehicle", name = "Vehicle fly", page = "Movement" },
	{ key = "NoClip", name = "No clip", page = "Movement" },
	{ key = "ClickTeleport", name = "Click teleport", page = "Movement" },
	{ key = "USpeedOn", name = "Walk speed", page = "Movement" },
	{ key = "UJumpOn", name = "Jump power", page = "Movement" },
	{ key = "UInfJump", name = "Infinite jump", page = "Movement" },
	{ key = "UBhop", name = "Bunny hop", page = "Movement" },
	{ key = "UAirWalk", name = "Air walk", page = "Movement" },
	{ key = "UFloat", name = "Float", page = "Movement" },
	{ key = "UGravityOn", name = "Gravity", page = "Movement" },
	{ key = "USpin", name = "Spin", page = "Movement" },
	{ key = "UDirection", name = "Direction indicator", page = "Movement" },
	{ key = "UFollow", name = "Follow player", page = "Players" },
	{ key = "UJoinNotes", name = "Join and leave notices", page = "Players" },
	{ key = "UEsp", name = "Player ESP", page = "ESP" },
	{ key = "UEspChams", name = "ESP outlines", page = "ESP" },
	{ key = "UEspNames", name = "ESP names", page = "ESP" },
	{ key = "UEspDistance", name = "ESP distance", page = "ESP" },
	{ key = "UEspHealth", name = "ESP health bars", page = "ESP" },
	{ key = "UEspTracers", name = "ESP tracers", page = "ESP" },
	{ key = "UEspSkeleton", name = "ESP skeletons", page = "ESP" },
	{ key = "UEspTeam", name = "ESP team colours", page = "ESP" },
	{ key = "UEspTeamCheck", name = "ESP hides teammates", page = "ESP" },
	{ key = "UEspNpc", name = "NPC ESP", page = "ESP" },
	{ key = "UFullbright", name = "Fullbright", page = "ESP" },
	{ key = "UNoFog", name = "Remove fog", page = "ESP" },
	{ key = "UCrosshair", name = "Crosshair", page = "ESP" },
	{ key = "UFovOn", name = "Field of view", page = "Camera" },
	{ key = "UZoomOn", name = "Max zoom", page = "Camera" },
	{ key = "UThirdPerson", name = "Allow third person", page = "Camera" },
	{ key = "UFirstPerson", name = "First person", page = "Camera" },
	{ key = "UFreecam", name = "Free camera", page = "Camera" },
	{ key = "USensOn", name = "Mouse sensitivity", page = "Camera" },
	{ key = "URollOn", name = "Camera roll", page = "Camera" },
	{ key = "UNoShake", name = "Steady camera", page = "Camera" },
	{ key = "UHideSelf", name = "Hide my character", page = "Character" },
	{ key = "UNoAccessories", name = "Hide my accessories", page = "Character" },
	{ key = "UNoAnim", name = "Stop my animations", page = "Character" },
	{ key = "UAnimSpeedOn", name = "Animation speed", page = "Character" },
	{ key = "UNoRagdoll", name = "No ragdoll", page = "Character" },
	{ key = "UXray", name = "X-ray", page = "World" },
	{ key = "UNoParticles", name = "No particles", page = "World" },
	{ key = "UNoTextures", name = "No textures", page = "World" },
	{ key = "UNoShadows", name = "No shadows", page = "World" },
	{ key = "UNoEffects", name = "No screen effects", page = "World" },
	{ key = "UClickDelete", name = "Click delete", page = "World" },
	{ key = "UEspTouch", name = "Touch trigger ESP", page = "World" },
	{ key = "UEspPrompt", name = "Prompt ESP", page = "World" },
	{ key = "UEspClick", name = "Click detector ESP", page = "World" },
	{ key = "UEspTool", name = "Tool ESP", page = "World" },
	{ key = "UFps", name = "Show FPS", page = "Server" },
	{ key = "UPing", name = "Show ping", page = "Server" },
	{ key = "UFpsCapOn", name = "FPS cap", page = "Server" },
	{ key = "UHideGui", name = "Hide the game's GUI", page = "Server" },
	{ key = "UAntiAfk", name = "Anti-AFK", page = "Server" },
	{ key = "UOffOnDeath", name = "Movement off on death", page = "Server" },
}
---host: { UI, Config, connections, alive = function, gui = ScreenGui, ownsClip, ownsAfk }
function PotentUniversal.install(host)
	local UI, Config = host.UI, host.Config
	local players = game:GetService("Players")
	local runService = game:GetService("RunService")
	local input = game:GetService("UserInputService")
	local lighting = game:GetService("Lighting")
	local teleports = game:GetService("TeleportService")
	local httpService = game:GetService("HttpService")
	local me = players.LocalPlayer
	local U = { saved = {}, esp = {}, marks = {}, deleted = {} }
	PotentUniversal.state = U
	for key, value in pairs(PotentUniversal.DEFAULTS) do
		if Config[key] == nil or type(Config[key]) ~= type(value) then
			Config[key] = value
		end
	end
	-- These never start by themselves when the script loads.
	for _, key in ipairs({ "UFly", "UFreecam", "UFollow", "UAirWalk", "UFloat", "USpin", "UClickDelete", "UHideGui" }) do
		Config[key] = false
	end
	-- A teleport is under way: the place is being taken apart while the next one loads. Four crashes
	-- on 2026-11-24 all came 1.5 s into a lobby -> match teleport (one inside Roblox's own teardown,
	-- "HardAssert (Invalid Facet Access)", one in executor memory on the thread that was closing the
	-- old place). The cause is not proven; what is certain is that nothing here has any business
	-- reading or writing a place that is being closed, so from the moment a teleport starts every
	-- loop and every signal handler stands still. A failed teleport lets them carry on.
	local leaving = false
	local function alive()
		return host.alive() and not leaving
	end
	local function running()
		return host.alive()
	end
	local function hook(signal, fn)
		local connection = signal:Connect(fn)
		table.insert(host.connections, connection)
		return connection
	end
	local function character()
		return me.Character
	end
	local function humanoid()
		local model = me.Character
		return model and model:FindFirstChildOfClass("Humanoid")
	end
	local function root()
		local model = me.Character
		return model and (model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso"))
	end
	local function keyOf(name)
		if name == nil or name == "None" or name == "" then
			return nil
		end
		local ok, code = pcall(function()
			return Enum.KeyCode[tostring(name)]
		end)
		return ok and code or nil
	end
	local function typing()
		return input:GetFocusedTextBox() ~= nil or UI.capturing == true
	end
	local function copy(text)
		local set = setclipboard or toclipboard
		if not set then
			return "No clipboard function"
		end
		set(tostring(text))
		return "Copied"
	end
	local function whole(value)
		return tostring(math.floor(value + 0.5))
	end
	local function teleportTo(position)
		local model = character()
		if model and position then
			model:PivotTo(model:GetPivot().Rotation + position + Vector3.new(0, 3.5, 0))
			local part = root()
			if part then
				part.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
	local holder = Instance.new("Folder")
	holder.Name = "PotentUniversal"
	holder.Parent = host.gui

	-- Keys are kept per game (the universe id, so a game's sub-places share them); which switches
	-- show their key beside them (P_ settings) is the same everywhere. USER: "the toggles i've
	-- chosen to have the keybind button next to should save for all games but the actual keybinds
	-- should only save per game". The K_ settings are the keys of the game you are in: read from
	-- UBinds when the script loads, written back whenever one changes.
	local GAME = tostring(game.GameId)
	local function bindsRead()
		local ok, all = pcall(function()
			return httpService:JSONDecode(Config.UBinds)
		end)
		return (ok and type(all) == "table") and all or {}
	end
	-- USER: "nothing should be keybinded in a game i haven't set up until i set the keybind for it
	-- ... Keep panic keybinded on end though." Earlier builds wrote Fly = F and Free camera = P into
	-- every game they loaded in; those two are cleared once from what was saved.
	if Config.UBindsRev ~= 2 then
		local all = bindsRead()
		for _, saved in pairs(all) do
			if type(saved) == "table" then
				if saved.K_UFly == "F" then
					saved.K_UFly = "None"
				end
				if saved.K_UFreecam == "P" then
					saved.K_UFreecam = "None"
				end
			end
		end
		Config.UBinds = httpService:JSONEncode(all)
		Config.UBindsRev = 2
	end
	-- USER (universal-3): "nothing should be saved for every game except the settings i put
	-- keybind selection behind. the menu only/beside stuff. the rest should be saved as a per
	-- game basis. so like if i turned on esp in anime advenutes and then join a different game
	-- it shouldn't have esp in that game too". Every Universal setting but the P_ ones is kept
	-- per game, in the same per-game table the keys were already in; the P_ ones are kept in a
	-- file of their own that every script with these pages reads.
	local PER_GAME = {}
	for key in pairs(PotentUniversal.DEFAULTS) do
		if key:sub(1, 2) ~= "P_" and key ~= "MenuSet" and key ~= "UBinds" and key ~= "UBindsRev" then
			table.insert(PER_GAME, key)
		end
	end
	table.sort(PER_GAME)
	do
		local mine = bindsRead()[GAME]
		for _, key in ipairs(PER_GAME) do
			local default = PotentUniversal.DEFAULTS[key]
			if Config[key] ~= nil then
				if type(mine) == "table" and type(mine[key]) == type(default) then
					Config[key] = mine[key]
				elseif key == "UPanicKey" then
					Config[key] = "End"
				elseif key:sub(1, 2) == "K_" then
					Config[key] = PotentUniversal.BINDS[key:sub(3)] or "None"
				elseif host.shared then
					-- One settings file for every game (the standalone script): a game with
					-- nothing saved for it starts from the defaults, not from the last game.
					Config[key] = default
				end
				-- (A game's own script keeps its own file: what is in it is already this game's.)
			end
		end
	end
	local PIN_FILE = "Potent/universal_pins.json"
	local function pinsText()
		local on = {}
		for _, entry in ipairs(PotentUniversal.TOGGLES) do
			if Config["P_" .. entry.key] == true then
				table.insert(on, entry.key)
			end
		end
		table.sort(on)
		return httpService:JSONEncode(on)
	end
	pcall(function()
		if isfile(PIN_FILE) then
			local saved = httpService:JSONDecode(readfile(PIN_FILE))
			if type(saved) == "table" then
				for _, entry in ipairs(PotentUniversal.TOGGLES) do
					if Config["P_" .. entry.key] ~= nil then
						Config["P_" .. entry.key] = table.find(saved, entry.key) ~= nil
					end
				end
			end
		end
	end)
	local stepCount = 0
	local function bindsStep()
		stepCount += 1
		if stepCount % 4 ~= 1 then
			return
		end
		local now = {}
		for _, key in ipairs(PER_GAME) do
			now[key] = Config[key]
		end
		local text = httpService:JSONEncode(now)
		if text ~= U.bindsText then
			local first = U.bindsText == nil
			U.bindsText = text
			local all = bindsRead()
			if not first or type(all[GAME]) ~= "table" or all[GAME].UAntiAfk == nil then
				all[GAME] = now
				Config.UBinds = httpService:JSONEncode(all)
			end
		end
		local pins = pinsText()
		if pins ~= U.pinsText then
			local first = U.pinsText == nil
			U.pinsText = pins
			pcall(function()
				if not first or not isfile(PIN_FILE) then
					if not isfolder("Potent") then
						makefolder("Potent")
					end
					writefile(PIN_FILE, pins)
				end
			end)
		end
	end
	local KEY_NAMES = { None = "Not set", LeftControl = "L Ctrl", RightControl = "R Ctrl", LeftShift = "L Shift", RightShift = "R Shift", LeftAlt = "L Alt", RightAlt = "R Alt" }
	---Click a button, press a key: stored under the settings key. Backspace clears, Escape keeps.
	local function capture(button, settingKey, done)
		UI.capturing = true
		button.Text = "Press a key"
		local connection
		connection = input.InputBegan:Connect(function(pressed)
			if pressed.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			connection:Disconnect()
			if pressed.KeyCode == Enum.KeyCode.Backspace then
				Config[settingKey] = "None"
			elseif pressed.KeyCode ~= Enum.KeyCode.Escape then
				Config[settingKey] = pressed.KeyCode.Name
			end
			task.defer(function()
				UI.capturing = false
			end)
			pcall(UI.refreshAll)
			if done then
				done()
			end
		end)
	end
	local function small(parent, width)
		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 0)
		button.Size = UDim2.fromOffset(width, 22)
		button.BackgroundColor3 = UI.roles and UI.roles.Control or Color3.fromRGB(40, 40, 40)
		button.BorderSizePixel = 0
		button.AutoButtonColor = false
		button.Font = Enum.Font.GothamMedium
		button.TextSize = 12
		button.TextColor3 = UI.roles and UI.roles.Font or Color3.fromRGB(240, 240, 240)
		button.TextTruncate = Enum.TextTruncate.AtEnd
		button.ZIndex = 5
		button.Parent = parent
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
		return button
	end
	---A switch row. With its P_ setting on, the switch's key sits beside it and can be set there.
	---USER: "add the ? thing next to settings that may be confusing and put a short description of
	---what the setting does when you hover over the ?". Descriptions are a "?" beside the row,
	---never a line of text under its name.
	local function tip(page, note)
		if note and note ~= "" and UI.hint then
			UI.hint(page, note)
		end
	end
	local function switch(page, text, key, note)
		local row = UI.toggle(page, text, key)
		if typeof(row) ~= "Instance" then
			return row
		end
		tip(page, note)
		local mark = row:FindFirstChild("Tip")
		local markAt = mark and mark.Position
		local keyButton = small(row, 66)
		keyButton.Position = UDim2.new(1, -44, 0, 0)
		-- The row's caption gives up the room the button takes.
		local captionFrame, captionSize
		for _, child in ipairs(row:GetChildren()) do
			if child:IsA("GuiObject") and child ~= keyButton and child.Size.X.Scale == 1 then
				captionFrame, captionSize = child, child.Size
			end
		end
		local function refresh()
			local shown = Config["P_" .. key] == true
			keyButton.Visible = shown
			local name = tostring(Config["K_" .. key] or "None")
			keyButton.Text = KEY_NAMES[name] or name
			keyButton.BackgroundColor3 = UI.roles and UI.roles.Control or keyButton.BackgroundColor3
			keyButton.TextColor3 = UI.roles and (name == "None" and UI.roles.Muted or UI.roles.Font) or keyButton.TextColor3
			if mark then
				-- The "?" steps left of the key button.
				mark.Position = shown and UDim2.new(markAt.X.Scale, markAt.X.Offset - 72, markAt.Y.Scale, markAt.Y.Offset) or markAt
			end
			if captionFrame then
				captionFrame.Size = shown and UDim2.new(captionSize.X.Scale, captionSize.X.Offset - 72, captionSize.Y.Scale, captionSize.Y.Offset) or captionSize
			end
		end
		keyButton.MouseButton1Click:Connect(function()
			capture(keyButton, "K_" .. key, refresh)
		end)
		table.insert(UI.refreshers, refresh)
		refresh()
		return row
	end
	---A slider whose number can also be typed (click the number). A typed value may go past the
	---slider's ends; dragging the slider brings it back inside them.
	local function slide(page, text, key, minValue, maxValue, step, format, note)
		local row = UI.slider(page, text, key, minValue, maxValue, step, format)
		if typeof(row) ~= "Instance" then
			return row
		end
		tip(page, note)
		local shown
		for _, object in ipairs(row:GetDescendants()) do
			if object:IsA("TextLabel") and object.AnchorPoint.X == 1 and object.TextXAlignment == Enum.TextXAlignment.Right then
				shown = object
			end
		end
		if not shown then
			return row
		end
		local box = Instance.new("TextBox")
		box.AnchorPoint, box.Position, box.Size = shown.AnchorPoint, shown.Position, shown.Size
		box.BackgroundTransparency = 1
		box.ClearTextOnFocus = false
		box.Text = ""
		box.PlaceholderText = ""
		box.FontFace = shown.FontFace
		box.TextSize = shown.TextSize
		box.TextColor3 = shown.TextColor3
		box.TextXAlignment = Enum.TextXAlignment.Right
		box.ZIndex = shown.ZIndex + 1
		box.Parent = shown.Parent
		box.Focused:Connect(function()
			shown.TextTransparency = 1
			box.TextColor3 = shown.TextColor3
			box.Text = tostring(Config[key])
			box.CursorPosition = #box.Text + 1
		end)
		box.FocusLost:Connect(function()
			local typed = tonumber((box.Text:gsub("[^%d%.%-]", "")))
			if typed and typed == typed and math.abs(typed) < 1e9 then
				Config[key] = typed
			end
			box.Text = ""
			shown.TextTransparency = 0
			pcall(UI.refreshAll)
		end)
		return row
	end

	-- Fly (Infinite Yield's sFLY / NOFLY) ---------------------------------------------------
	local fly = { on = false }
	function fly.stop()
		fly.on = false
		if fly.gyro then
			fly.gyro:Destroy()
		end
		if fly.velocity then
			fly.velocity:Destroy()
		end
		fly.gyro, fly.velocity, fly.root = nil, nil, nil
		local human = humanoid()
		if human then
			human.PlatformStand = false
		end
	end
	function fly.start()
		local part = root()
		if not part then
			return
		end
		fly.stop()
		fly.on, fly.root = true, part
		local gyro = Instance.new("BodyGyro")
		local velocity = Instance.new("BodyVelocity")
		gyro.P = 9e4
		gyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
		gyro.CFrame = part.CFrame
		velocity.Velocity = Vector3.zero
		velocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
		gyro.Parent, velocity.Parent = part, part
		fly.gyro, fly.velocity = gyro, velocity
	end
	function fly.step()
		local want = Config.UFly == true
		if want and (not fly.on or not fly.root or not fly.root.Parent or fly.root ~= root()) then
			fly.start()
		elseif not want and fly.on then
			fly.stop()
		end
		if not fly.on or not fly.velocity then
			return
		end
		local camera = workspace.CurrentCamera
		local human = humanoid()
		if human and not Config.UFlyVehicle then
			human.PlatformStand = true
		end
		local speed = tonumber(Config.UFlySpeed) or 1
		local F, B, L, R, Q, E = 0, 0, 0, 0, 0, 0
		if not typing() then
			F = input:IsKeyDown(Enum.KeyCode.W) and speed or 0
			B = input:IsKeyDown(Enum.KeyCode.S) and -speed or 0
			L = input:IsKeyDown(Enum.KeyCode.A) and -speed or 0
			R = input:IsKeyDown(Enum.KeyCode.D) and speed or 0
			Q = input:IsKeyDown(Enum.KeyCode.E) and speed * 2 or 0
			E = input:IsKeyDown(Enum.KeyCode.Q) and -speed * 2 or 0
		end
		if L + R ~= 0 or F + B ~= 0 or Q + E ~= 0 then
			fly.velocity.Velocity = ((camera.CFrame.LookVector * (F + B)) + ((camera.CFrame * CFrame.new(L + R, (F + B + Q + E) * 0.2, 0).Position) - camera.CFrame.Position)) * 50
		else
			fly.velocity.Velocity = Vector3.zero
		end
		fly.gyro.CFrame = camera.CFrame
	end

	-- No clip (skipped when the host script already runs it) -----------------------------------
	local clipped = {}
	local function clipStep()
		if host.ownsClip then
			return
		end
		if not Config.NoClip then
			if next(clipped) then
				for part in pairs(clipped) do
					if part.Parent then
						part.CanCollide = true
					end
				end
				table.clear(clipped)
			end
			return
		end
		local model = character()
		for _, part in ipairs(model and model:GetDescendants() or {}) do
			if part:IsA("BasePart") and part.CanCollide then
				part.CanCollide = false
				clipped[part] = true
			end
		end
	end

	-- Walk speed, jump, gravity, bunny hop, air walk, float, spin ---------------------------------
	-- USER (universal-4): "make it so that the default values are game specific. right now when
	-- i reset movement values they go to 50 and that's not normal jumppower/walkspeed for this
	-- game." The game's own walk speed, jump power and gravity: what the character has while
	-- nothing here holds them (the value put aside while a switch is on counts as the game's).
	local function gameOwn()
		local human = humanoid()
		local starter = game:GetService("StarterPlayer")
		local held = U.saved.jump
		local speed = U.saved.speed or (human and human.WalkSpeed) or starter.CharacterWalkSpeed
		local usePower = starter.CharacterUseJumpPower
		if human then
			usePower = human.UseJumpPower
		end
		local power = held and held.power or (human and human.JumpPower) or starter.CharacterJumpPower
		local height = held and held.height or (human and human.JumpHeight) or starter.CharacterJumpHeight
		local jump = usePower and power or math.sqrt(2 * 196.2 * math.max(height, 0))
		return math.floor(speed + 0.5), math.floor(jump + 0.5), math.floor((U.saved.gravity or workspace.Gravity) + 0.5)
	end
	local function bodyStep()
		local human, part = humanoid(), root()
		if human then
			if Config.UMoveRev ~= 2 then
				-- Once a game: the three values start from the game's own, not from 50 / 100 /
				-- 60. A value whose switch is on is in use and is left alone; a game that has
				-- you at 0 right now (frozen at spawn) is asked again on the next step.
				local speed, jump, gravity = gameOwn()
				if speed > 0 and jump > 0 then
					if not Config.USpeedOn then
						Config.USpeed = speed
					end
					if not Config.UJumpOn then
						Config.UJump = jump
					end
					if not Config.UGravityOn then
						Config.UGravity = gravity
					end
					Config.UMoveRev = 2
					pcall(UI.refreshAll)
				end
			end
			if Config.USpeedOn then
				if U.saved.speed == nil then
					U.saved.speed = human.WalkSpeed
				end
				human.WalkSpeed = tonumber(Config.USpeed) or 16
			elseif U.saved.speed ~= nil then
				human.WalkSpeed = U.saved.speed
				U.saved.speed = nil
			end
			if Config.UJumpOn then
				if U.saved.jump == nil then
					U.saved.jump = { power = human.JumpPower, height = human.JumpHeight }
				end
				local power = tonumber(Config.UJump) or 50
				if human.UseJumpPower then
					human.JumpPower = power
				else
					human.JumpHeight = power * power / (2 * 196.2)
				end
			elseif U.saved.jump ~= nil then
				human.JumpPower, human.JumpHeight = U.saved.jump.power, U.saved.jump.height
				U.saved.jump = nil
			end
			-- No ragdoll: the tumbling states are switched off on your own humanoid.
			if Config.UNoRagdoll then
				U.ragdollOff = human
				for _, state in ipairs({ Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.FallingDown }) do
					human:SetStateEnabled(state, false)
					if human:GetState() == state then
						human:ChangeState(Enum.HumanoidStateType.GettingUp)
					end
				end
			elseif U.ragdollOff then
				pcall(function()
					U.ragdollOff:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
					U.ragdollOff:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
				end)
				U.ragdollOff = nil
			end
			if Config.UBhop and human.MoveDirection.Magnitude > 0 and human.FloorMaterial ~= Enum.Material.Air then
				human:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end
		if Config.UGravityOn then
			if U.saved.gravity == nil then
				U.saved.gravity = workspace.Gravity
			end
			workspace.Gravity = tonumber(Config.UGravity) or 196.2
		elseif U.saved.gravity ~= nil then
			workspace.Gravity = U.saved.gravity
			U.saved.gravity = nil
		end
		-- Air walk: a see-through slab that stays under your feet at the height you switched it on.
		if Config.UAirWalk and part then
			if not U.slab or not U.slab.Parent then
				local slab = Instance.new("Part")
				slab.Name = "PotentAirWalk"
				slab.Anchored, slab.CanCollide = true, true
				slab.Size = Vector3.new(7, 1, 7)
				slab.Transparency = 0.75
				slab.Material = Enum.Material.ForceField
				slab.Parent = workspace
				U.slab = slab
				U.slabY = part.Position.Y - (human and human.HipHeight or 2) - part.Size.Y / 2 - 0.5
			end
			U.slab.CFrame = CFrame.new(part.Position.X, U.slabY, part.Position.Z)
		elseif U.slab then
			U.slab:Destroy()
			U.slab = nil
		end
		-- Float: holds your height; you still walk sideways.
		if Config.UFloat and part and not fly.on then
			if not U.floatForce or U.floatForce.Parent ~= part then
				if U.floatForce then
					U.floatForce:Destroy()
				end
				local force = Instance.new("BodyVelocity")
				force.MaxForce = Vector3.new(0, 9e9, 0)
				force.Velocity = Vector3.zero
				force.Parent = part
				U.floatForce = force
			end
		elseif U.floatForce then
			U.floatForce:Destroy()
			U.floatForce = nil
		end
		if Config.USpin and part then
			if not U.spin or U.spin.Parent ~= part then
				if U.spin then
					U.spin:Destroy()
				end
				local spin = Instance.new("BodyAngularVelocity")
				spin.MaxTorque = Vector3.new(0, 9e9, 0)
				spin.Parent = part
				U.spin = spin
			end
			U.spin.AngularVelocity = Vector3.new(0, tonumber(Config.USpinSpeed) or 10, 0)
		elseif U.spin then
			U.spin:Destroy()
			U.spin = nil
		end
	end

	-- Camera -------------------------------------------------------------------------------------
	local freecam = { on = false }
	function freecam.stop()
		if not freecam.on then
			return
		end
		freecam.on = false
		local camera = workspace.CurrentCamera
		camera.CameraType = freecam.type or Enum.CameraType.Custom
		local human = humanoid()
		if human then
			camera.CameraSubject = human
		end
		if freecam.anchored and freecam.anchored.Parent then
			freecam.anchored.Anchored = false
		end
		freecam.anchored = nil
		input.MouseBehavior = Enum.MouseBehavior.Default
	end
	function freecam.start()
		local camera = workspace.CurrentCamera
		freecam.on, freecam.type, freecam.cf = true, camera.CameraType, camera.CFrame
		local x, y = camera.CFrame:ToOrientation()
		freecam.pitch, freecam.yaw = x, y
		camera.CameraType = Enum.CameraType.Scriptable
		local part = root()
		if part and not part.Anchored then
			part.Anchored = true
			freecam.anchored = part
		end
	end
	function freecam.step(dt)
		if Config.UFreecam and not freecam.on then
			freecam.start()
		elseif not Config.UFreecam and freecam.on then
			freecam.stop()
		end
		if not freecam.on then
			return
		end
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		if input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			input.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			local delta = input:GetMouseDelta()
			freecam.yaw -= delta.X * 0.004
			freecam.pitch = math.clamp(freecam.pitch - delta.Y * 0.004, -1.5, 1.5)
		else
			input.MouseBehavior = Enum.MouseBehavior.Default
		end
		local move = Vector3.zero
		if not typing() then
			local function axis(plus, minus)
				return (input:IsKeyDown(plus) and 1 or 0) - (input:IsKeyDown(minus) and 1 or 0)
			end
			move = Vector3.new(axis(Enum.KeyCode.D, Enum.KeyCode.A), axis(Enum.KeyCode.E, Enum.KeyCode.Q), -axis(Enum.KeyCode.W, Enum.KeyCode.S))
		end
		local speed = (tonumber(Config.UFreecamSpeed) or 60) * (input:IsKeyDown(Enum.KeyCode.LeftShift) and 3 or 1)
		local rotation = CFrame.fromOrientation(freecam.pitch, freecam.yaw, 0)
		freecam.cf = CFrame.new(freecam.cf.Position + rotation:VectorToWorldSpace(move) * speed * dt) * rotation
		camera.CFrame = freecam.cf
	end
	---A property held at a value while a switch is on, put back when it goes off.
	local function hold(name, on, object, property, value)
		if on then
			if U.saved[name] == nil then
				U.saved[name] = { object = object, value = object[property] }
			end
			if object[property] ~= value then
				object[property] = value
			end
		elseif U.saved[name] ~= nil then
			pcall(function()
				U.saved[name].object[property] = U.saved[name].value
			end)
			U.saved[name] = nil
		end
	end
	local function cameraStep()
		local camera = workspace.CurrentCamera
		hold("fov", Config.UFovOn, camera, "FieldOfView", tonumber(Config.UFov) or 70)
		hold("zoom", Config.UZoomOn, me, "CameraMaxZoomDistance", tonumber(Config.UZoom) or 400)
		hold("sens", Config.USensOn, input, "MouseDeltaSensitivity", tonumber(Config.USens) or 1)
		local mode = Config.UFirstPerson and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
		hold("mode", Config.UFirstPerson or Config.UThirdPerson, me, "CameraMode", mode)
		if Config.UThirdPerson and not Config.UFirstPerson and not Config.UZoomOn and me.CameraMaxZoomDistance < 20 then
			me.CameraMaxZoomDistance = 100
		end
		hold("bright", Config.UFullbright, lighting, "Brightness", 2)
		hold("clock", Config.UFullbright, lighting, "ClockTime", 14)
		hold("shadows", Config.UFullbright or Config.UNoShadows, lighting, "GlobalShadows", false)
		hold("ambient", Config.UFullbright, lighting, "Ambient", Color3.fromRGB(178, 178, 178))
		hold("outdoor", Config.UFullbright, lighting, "OutdoorAmbient", Color3.fromRGB(178, 178, 178))
		hold("fog", Config.UFullbright or Config.UNoFog, lighting, "FogEnd", 1e6)
		local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
		if atmosphere then
			hold("haze", Config.UNoFog, atmosphere, "Density", 0)
		end
		if Config.UFpsCapOn and setfpscap then
			local cap = math.floor(tonumber(Config.UFpsCap) or 240)
			if U.capSet ~= cap then
				U.capSet = cap
				pcall(setfpscap, cap >= 1000 and 0 or cap)
			end
		elseif U.capSet then
			U.capSet = nil
			pcall(setfpscap, 60)
		end
		-- The game's own interface, hidden (ours lives outside PlayerGui).
		local playerGui = me:FindFirstChildOfClass("PlayerGui")
		if Config.UHideGui and playerGui then
			U.hidden = U.hidden or {}
			for _, gui in ipairs(playerGui:GetChildren()) do
				if gui:IsA("ScreenGui") and gui.Enabled then
					gui.Enabled = false
					U.hidden[gui] = true
				end
			end
		elseif U.hidden then
			for gui in pairs(U.hidden) do
				if gui.Parent then
					gui.Enabled = true
				end
			end
			U.hidden = nil
		end
	end
	---Every frame: my own character's look (the camera scripts write these too).
	local function selfStep()
		local model = character()
		if not model then
			return
		end
		local alpha = Config.UHideSelf and math.clamp(tonumber(Config.USelfAlpha) or 1, 0, 1) or 0
		if alpha > 0 or Config.UNoAccessories or U.selfDirty then
			U.selfDirty = alpha > 0 or Config.UNoAccessories
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("BasePart") then
					local inAccessory = part.Parent and part.Parent:IsA("Accessory")
					part.LocalTransparencyModifier = (inAccessory and Config.UNoAccessories) and 1 or alpha
				end
			end
		end
	end
	local function animStep()
		local human = humanoid()
		local animator = human and human:FindFirstChildOfClass("Animator")
		if not animator or not (Config.UNoAnim or Config.UAnimSpeedOn or U.animDirty) then
			return
		end
		U.animDirty = Config.UNoAnim or Config.UAnimSpeedOn
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			if Config.UNoAnim then
				track:Stop(0)
			else
				track:AdjustSpeed(Config.UAnimSpeedOn and (tonumber(Config.UAnimSpeed) or 1) or 1)
			end
		end
	end

	-- Spectate (Infinite Yield's view) and follow ----------------------------------------------
	local function watchStep()
		local target = U.viewing
		if target and target.Parent ~= players then
			U.viewing, target = nil, nil
		end
		local camera = workspace.CurrentCamera
		if target then
			local human = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
			if human and camera.CameraSubject ~= human and not freecam.on then
				camera.CameraSubject = human
			end
			U.wasViewing = true
		elseif U.wasViewing then
			U.wasViewing = nil
			local human = humanoid()
			if human then
				camera.CameraSubject = human
			end
		end
		if Config.UFollow then
			local player = U.pick and players:FindFirstChild(U.pick)
			local theirs = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local model = character()
			if theirs and model then
				model:PivotTo(theirs.CFrame * CFrame.new(0, 0, 4))
			end
		end
	end

	-- ESP ----------------------------------------------------------------------------------------
	local function tag(parent)
		local board = Instance.new("BillboardGui")
		board.AlwaysOnTop = true
		board.Size = UDim2.fromOffset(240, 40)
		board.StudsOffset = Vector3.new(0, 2.8, 0)
		board.Parent = parent
		local text = Instance.new("TextLabel")
		text.Size = UDim2.new(1, 0, 0, 18)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.GothamMedium
		text.TextSize = 13
		text.TextStrokeTransparency = 0.4
		text.Parent = board
		return board, text
	end
	local function espClear(player)
		local entry = U.esp[player]
		if entry then
			entry.highlight:Destroy()
			entry.board:Destroy()
			if entry.line then
				pcall(function()
					entry.line:Remove()
				end)
			end
			for _, bone in ipairs(entry.bones or {}) do
				pcall(function()
					bone:Remove()
				end)
			end
			U.esp[player] = nil
		end
	end
	local function espStep()
		if not Config.UEsp then
			for player in pairs(U.esp) do
				espClear(player)
			end
			return
		end
		local mine = root()
		for player in pairs(U.esp) do
			if player.Parent ~= players then
				espClear(player)
			end
		end
		for _, player in ipairs(players:GetPlayers()) do
			if player ~= me then
				local model = player.Character
				local head = model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart"))
				local human = model and model:FindFirstChildOfClass("Humanoid")
				local distance = (head and mine) and (head.Position - mine.Position).Magnitude or 0
				local mate = Config.UEspTeamCheck and player.Team ~= nil and player.Team == me.Team
				if not head or mate or distance > (tonumber(Config.UEspRange) or 2000) then
					espClear(player)
				else
					local entry = U.esp[player]
					if not entry then
						local highlight = Instance.new("Highlight")
						highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						highlight.FillTransparency = 0.8
						highlight.Parent = holder
						local board, text = tag(holder)
						local back = Instance.new("Frame")
						back.Position = UDim2.new(0.25, 0, 0, 22)
						back.Size = UDim2.new(0.5, 0, 0, 4)
						back.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
						back.BorderSizePixel = 0
						back.Parent = board
						local bar = Instance.new("Frame")
						bar.Size = UDim2.fromScale(1, 1)
						bar.BorderSizePixel = 0
						bar.Parent = back
						entry = { highlight = highlight, board = board, text = text, back = back, bar = bar }
						U.esp[player] = entry
					end
					local color = (Config.UEspTeam and player.Team and player.TeamColor.Color) or Color3.fromRGB(255, 80, 80)
					entry.highlight.Adornee = model
					entry.highlight.Enabled = Config.UEspChams == true
					entry.highlight.FillColor, entry.highlight.OutlineColor = color, color
					entry.board.Adornee = head
					local parts = {}
					if Config.UEspNames then
						table.insert(parts, player.DisplayName ~= player.Name and (player.DisplayName .. " (@" .. player.Name .. ")") or player.Name)
					end
					if Config.UEspDistance then
						table.insert(parts, string.format("%d studs", distance))
					end
					entry.text.Text = table.concat(parts, "  ")
					entry.text.TextColor3 = color
					entry.back.Visible = Config.UEspHealth == true and human ~= nil
					if human then
						local share = math.clamp(human.Health / math.max(human.MaxHealth, 1), 0, 1)
						entry.bar.Size = UDim2.fromScale(share, 1)
						entry.bar.BackgroundColor3 = Color3.fromRGB(255, 70, 70):Lerp(Color3.fromRGB(80, 220, 110), share)
					end
					entry.root, entry.color, entry.model = head, color, model
				end
			end
		end
	end
	local BONES = {
		{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
		{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
		{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
		{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
		{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
		{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
	}
	---Tracers: a line from the bottom of the screen to every ESP player (needs the Drawing API).
	local function tracerStep()
		local can = Drawing ~= nil and Config.UEsp and Config.UEspTracers
		local camera = workspace.CurrentCamera
		for _, entry in pairs(U.esp) do
			if can and entry.root and entry.root.Parent then
				if not entry.line then
					local okLine, line = pcall(Drawing.new, "Line")
					if okLine then
						line.Thickness = 1
						entry.line = line
					end
				end
				if entry.line then
					local point, onScreen = camera:WorldToViewportPoint(entry.root.Position)
					entry.line.Visible = onScreen
					entry.line.Color = entry.color
					entry.line.From = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y)
					entry.line.To = Vector2.new(point.X, point.Y)
				end
			elseif entry.line then
				entry.line.Visible = false
			end
			-- Skeletons: a line along every limb (R15 and R6 rigs).
			local bonesOn = Drawing ~= nil and Config.UEsp and Config.UEspSkeleton and entry.model and entry.model.Parent
			if bonesOn then
				entry.bones = entry.bones or {}
				local index = 0
				for _, pair in ipairs(BONES) do
					local from, to = entry.model:FindFirstChild(pair[1]), entry.model:FindFirstChild(pair[2])
					if from and to then
						index += 1
						local bone = entry.bones[index]
						if not bone then
							local okBone, made = pcall(Drawing.new, "Line")
							if not okBone then
								break
							end
							made.Thickness = 1.5
							entry.bones[index] = made
							bone = made
						end
						local a, aOn = camera:WorldToViewportPoint(from.Position)
						local b, bOn = camera:WorldToViewportPoint(to.Position)
						bone.Visible = aOn and bOn
						bone.Color = entry.color
						bone.From, bone.To = Vector2.new(a.X, a.Y), Vector2.new(b.X, b.Y)
					end
				end
				for extra = index + 1, #entry.bones do
					entry.bones[extra].Visible = false
				end
			elseif entry.bones then
				for _, bone in ipairs(entry.bones) do
					bone.Visible = false
				end
			end
		end
	end
	---Marks: NPCs, tools, proximity prompts, click detectors and search results get an outline and
	---a name. Looked for again every two seconds. Only those inside the range are marked (the
	---player ESP range for NPCs, the object range for the rest), nearest first, at most MARK_CAP of
	---each. USER: "esp all touch triggers in a 500 stud radius. (let me change the range)".
	local MARK_CAP = 500
	local MARKS = {
		{ key = "UEspNpc", range = "UEspRange", color = Color3.fromRGB(255, 170, 60), find = function(object)
			if object:IsA("Humanoid") and object.Parent and object.Parent:IsA("Model") and not players:GetPlayerFromCharacter(object.Parent) then
				return object.Parent, object.Parent.Name
			end
		end },
		{ key = "UEspTool", color = Color3.fromRGB(90, 200, 255), find = function(object)
			if object:IsA("Tool") and object:FindFirstChild("Handle") and not object:FindFirstAncestorOfClass("Backpack") and not players:GetPlayerFromCharacter(object.Parent) then
				return object, object.Name
			end
		end },
		{ key = "UEspPrompt", color = Color3.fromRGB(120, 255, 140), find = function(object)
			if object:IsA("ProximityPrompt") and object.Parent then
				return object.Parent, (object.ActionText ~= "" and object.ActionText or "Prompt") .. (object.ObjectText ~= "" and (": " .. object.ObjectText) or "")
			end
		end },
		{ key = "UEspTouch", color = Color3.fromRGB(255, 110, 110), find = function(object)
			if object:IsA("TouchTransmitter") and object.Parent and not object.Parent:FindFirstAncestorOfClass("Tool") then
				local model = object.Parent:FindFirstAncestorOfClass("Model")
				if not (model and model:FindFirstChildOfClass("Humanoid")) then
					return object.Parent, "Touch: " .. object.Parent.Name
				end
			end
		end },
		{ key = "UEspClick", color = Color3.fromRGB(230, 130, 255), find = function(object)
			if object:IsA("ClickDetector") and object.Parent then
				return object.Parent, "Click: " .. object.Parent.Name
			end
		end },
	}
	local function markClear(key)
		for _, entry in ipairs(U.marks[key] or {}) do
			entry.highlight:Destroy()
			entry.board:Destroy()
			if entry.edge then
				entry.edge:Destroy()
			end
		end
		U.marks[key] = nil
	end
	local function markSet(key, color, found)
		markClear(key)
		local list = {}
		for index, item in ipairs(found) do
			if index > MARK_CAP then
				break
			end
			-- Roblox draws only about 31 Highlights at a time, so single parts get a see-through
			-- box instead: those have no limit. Models keep the Highlight.
			local highlight
			if item.object:IsA("BasePart") then
				highlight = Instance.new("BoxHandleAdornment")
				highlight.Size = item.object.Size
				highlight.AlwaysOnTop = true
				highlight.ZIndex = 5
				highlight.Transparency = 0.7
				highlight.Color3 = color
				highlight.Adornee = item.object
				highlight.Parent = holder
			else
				highlight = Instance.new("Highlight")
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				highlight.FillTransparency = 0.85
				highlight.FillColor, highlight.OutlineColor = color, color
				highlight.Adornee = item.object
				highlight.Parent = holder
			end
			local board, text = tag(holder)
			board.StudsOffset = Vector3.new(0, 1.5, 0)
			board.Adornee = item.object
			text.Text = item.name
			text.TextColor3 = color
			table.insert(list, { highlight = highlight, board = board })
		end
		U.marks[key] = list
	end
	local function markStep()
		local wanted = {}
		for _, kind in ipairs(MARKS) do
			if Config[kind.key] then
				table.insert(wanted, kind)
			elseif U.marks[kind.key] then
				markClear(kind.key)
			end
		end
		if #wanted == 0 or os.clock() - (U.markAt or 0) < 2 then
			return
		end
		U.markAt = os.clock()
		local found = {}
		for _, kind in ipairs(wanted) do
			found[kind.key] = {}
		end
		local part = root()
		local from = part and part.Position or workspace.CurrentCamera.CFrame.Position
		for index, object in ipairs(workspace:GetDescendants()) do
			for _, kind in ipairs(wanted) do
				local target, name = kind.find(object)
				if target then
					local okSpot, spot = pcall(function()
						return target:IsA("BasePart") and target.Position or target:GetPivot().Position
					end)
					local away = okSpot and (spot - from).Magnitude or 0
					if away <= (tonumber(Config[kind.range or "UEspObjRange"]) or 500) then
						table.insert(found[kind.key], { object = target, name = name, away = away })
					end
				end
			end
			if index % 4000 == 0 then
				task.wait()
				if leaving then
					return
				end
			end
		end
		for _, kind in ipairs(wanted) do
			table.sort(found[kind.key], function(a, b)
				return a.away < b.away
			end)
			markSet(kind.key, kind.color, found[kind.key])
		end
	end

	-- World: things switched off for you alone, and put back when the switch goes off ----------
	local RULES = {
		UXray = { test = function(object)
			if not object:IsA("BasePart") or object.Name == "PotentAirWalk" then
				return false
			end
			local model = object:FindFirstAncestorOfClass("Model")
			return not (model and model:FindFirstChildOfClass("Humanoid"))
		end, property = "LocalTransparencyModifier", value = 0.65 },
		UNoParticles = { test = function(object)
			return object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") or object:IsA("Fire") or object:IsA("Smoke") or object:IsA("Sparkles")
		end, property = "Enabled", value = false },
		UNoTextures = { test = function(object)
			return object:IsA("Decal") or object:IsA("Texture")
		end, property = "Transparency", value = 1 },
		UNoEffects = { test = function(object)
			return object:IsA("PostEffect")
		end, property = "Enabled", value = false, where = "effects" },
	}
	local ruleSaved = {}
	local function ruleApply(key, rule, object)
		local okTest, match = pcall(rule.test, object)
		if okTest and match then
			ruleSaved[key] = ruleSaved[key] or setmetatable({}, { __mode = "k" })
			if ruleSaved[key][object] == nil then
				ruleSaved[key][object] = object[rule.property]
			end
			object[rule.property] = rule.value
		end
	end
	local function ruleStep()
		for key, rule in pairs(RULES) do
			if Config[key] and not U["rule" .. key] then
				U["rule" .. key] = true
				task.spawn(function()
					local places = rule.where == "effects" and { lighting, workspace.CurrentCamera } or { workspace }
					for _, place in ipairs(places) do
						for index, object in ipairs(place:GetDescendants()) do
							if not Config[key] then
								return
							end
							if leaving then
								-- (Not finished: done again from the start if the teleport fails.)
								U["rule" .. key] = nil
								return
							end
							pcall(ruleApply, key, rule, object)
							if index % 3000 == 0 then
								task.wait()
							end
						end
					end
				end)
			elseif not Config[key] and U["rule" .. key] then
				U["rule" .. key] = nil
				for object, value in pairs(ruleSaved[key] or {}) do
					pcall(function()
						object[rule.property] = value
					end)
				end
				ruleSaved[key] = nil
			end
		end
	end
	hook(workspace.DescendantAdded, function(object)
		if not alive() then
			return
		end
		for key, rule in pairs(RULES) do
			if Config[key] and rule.where ~= "effects" then
				pcall(ruleApply, key, rule, object)
			end
		end
	end)

	-- FPS and ping tag, crosshair ---------------------------------------------------------------
	local meter = Instance.new("TextLabel")
	meter.Name = "PotentMeter"
	meter.AnchorPoint = Vector2.new(1, 0)
	meter.Position = UDim2.new(1, -12, 0, 8)
	meter.Size = UDim2.fromOffset(170, 24)
	meter.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
	meter.BackgroundTransparency = 0.25
	meter.BorderSizePixel = 0
	meter.Font = Enum.Font.GothamMedium
	meter.TextSize = 13
	meter.TextColor3 = Color3.fromRGB(240, 240, 240)
	meter.Visible = false
	meter.ZIndex = 300
	meter.Parent = host.gui
	Instance.new("UICorner", meter).CornerRadius = UDim.new(0, 6)
	local cross = Instance.new("Frame")
	cross.Name = "PotentCrosshair"
	cross.AnchorPoint = Vector2.new(0.5, 0.5)
	cross.Position = UDim2.fromScale(0.5, 0.5)
	cross.BackgroundTransparency = 1
	cross.Visible = false
	cross.ZIndex = 299
	cross.Parent = host.gui
	local crossH, crossV = Instance.new("Frame"), Instance.new("Frame")
	for _, bar in ipairs({ crossH, crossV }) do
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		bar.BorderColor3 = Color3.fromRGB(0, 0, 0)
		bar.BorderSizePixel = 1
		bar.Parent = cross
	end
	-- Direction indicator: an arrow for where you are moving relative to where you look, and how fast.
	local compass = Instance.new("Frame")
	compass.Name = "PotentDirection"
	compass.AnchorPoint = Vector2.new(0.5, 1)
	compass.Position = UDim2.new(0.5, 0, 1, -90)
	compass.Size = UDim2.fromOffset(70, 70)
	compass.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
	compass.BackgroundTransparency = 0.4
	compass.BorderSizePixel = 0
	compass.Visible = false
	compass.ZIndex = 298
	compass.Parent = host.gui
	Instance.new("UICorner", compass).CornerRadius = UDim.new(1, 0)
	local arrow = Instance.new("TextLabel")
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.42)
	arrow.Size = UDim2.fromOffset(40, 40)
	arrow.BackgroundTransparency = 1
	arrow.Font = Enum.Font.GothamBold
	arrow.Text = "^"
	arrow.TextSize = 30
	arrow.TextColor3 = Color3.fromRGB(255, 255, 255)
	arrow.ZIndex = 299
	arrow.Parent = compass
	local pace = Instance.new("TextLabel")
	pace.AnchorPoint = Vector2.new(0.5, 1)
	pace.Position = UDim2.new(0.5, 0, 1, -6)
	pace.Size = UDim2.fromOffset(60, 14)
	pace.BackgroundTransparency = 1
	pace.Font = Enum.Font.GothamMedium
	pace.TextSize = 11
	pace.TextColor3 = Color3.fromRGB(230, 230, 230)
	pace.ZIndex = 299
	pace.Parent = compass
	local function compassStep()
		compass.Visible = Config.UDirection == true
		local part = root()
		if not compass.Visible or not part then
			return
		end
		local velocity = part.AssemblyLinearVelocity
		local flat = Vector3.new(velocity.X, 0, velocity.Z)
		local look = workspace.CurrentCamera.CFrame.LookVector
		local speed = flat.Magnitude
		pace.Text = string.format("%d studs/s", speed)
		arrow.Visible = speed > 0.5
		if speed > 0.5 then
			local turn = math.atan2(flat.X, flat.Z) - math.atan2(look.X, look.Z)
			arrow.Rotation = -math.deg(turn)
		end
	end
	-- Camera roll and the steady camera run right after the game's own camera each frame.
	local ROLL_STEP = "PotentUniversalCamera" .. tostring(math.random(1e6))
	pcall(function()
		runService:BindToRenderStep(ROLL_STEP, Enum.RenderPriority.Camera.Value + 1, function()
			if not alive() then
				return
			end
			if Config.UNoShake then
				local human = humanoid()
				if human and human.CameraOffset ~= Vector3.zero then
					human.CameraOffset = Vector3.zero
				end
			end
			if Config.URollOn and not freecam.on then
				local camera = workspace.CurrentCamera
				camera.CFrame = camera.CFrame * CFrame.Angles(0, 0, math.rad(tonumber(Config.URoll) or 0))
			end
		end)
	end)
	local frames, frameClock, fps = 0, os.clock(), 0
	function U.ping()
		local ok, value = pcall(function()
			return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		return ok and tonumber(value) or nil
	end
	local function meterStep()
		meter.Visible = Config.UFps == true or Config.UPing == true
		if meter.Visible then
			local parts = {}
			if Config.UFps then
				table.insert(parts, string.format("%d FPS", fps))
			end
			if Config.UPing then
				local ping = U.ping()
				table.insert(parts, ping and string.format("%d ms", ping) or "ping ?")
			end
			meter.Text = table.concat(parts, "   ")
			meter.Size = UDim2.fromOffset(#parts > 1 and 170 or 90, 24)
		end
		cross.Visible = Config.UCrosshair == true
		local size = tonumber(Config.UCrosshairSize) or 8
		cross.Size = UDim2.fromOffset(size * 2, size * 2)
		crossH.Size, crossV.Size = UDim2.fromOffset(size * 2, 2), UDim2.fromOffset(2, size * 2)
	end

	-- The loops ---------------------------------------------------------------------------------
	hook(runService.RenderStepped, function(dt)
		frames += 1
		if os.clock() - frameClock >= 0.5 then
			fps = frames / (os.clock() - frameClock)
			frames, frameClock = 0, os.clock()
		end
		if not alive() then
			return
		end
		pcall(fly.step)
		pcall(freecam.step, dt)
		pcall(selfStep)
		pcall(tracerStep)
		pcall(compassStep)
	end)
	hook(runService.Stepped, function()
		if alive() then
			pcall(clipStep)
		end
	end)
	task.spawn(function()
		while running() do
			if leaving then
				task.wait(0.5)
				continue
			end
			pcall(bodyStep)
			pcall(cameraStep)
			pcall(animStep)
			pcall(watchStep)
			pcall(espStep)
			pcall(meterStep)
			pcall(ruleStep)
			pcall(bindsStep)
			task.wait(0.15)
		end
	end)
	task.spawn(function()
		while running() do
			if leaving then
				task.wait(0.5)
				continue
			end
			pcall(markStep)
			task.wait(0.5)
		end
	end)
	hook(me.OnTeleport, function(state)
		leaving = state ~= Enum.TeleportState.Failed
		U.leaving = leaving
		if leaving then
			-- Everything drawn on the world goes at once. The crashes of 2026-11-24/25 only ever
			-- came when leaving the lobby (9 of ~110, against 0 of ~60 leaving a match) and began
			-- minutes after Touch trigger ESP was first switched on: the lobby is full of touch
			-- triggers and a match has none. Boxes, outlines and name tags that point at parts of
			-- a place being closed are the one thing that fits both facts.
			local marksGone, espGone = 0, 0
			for key, list in pairs(U.marks) do
				marksGone += #list
				pcall(markClear, key)
			end
			for player in pairs(U.esp) do
				espGone += 1
				pcall(espClear, player)
			end
			pcall(function()
				-- (appendfile refuses a file that does not exist yet.)
				local line = ("%s %s place %s marks %d esp %d\n"):format(os.date("!%Y-%m-%d %H:%M:%S"), tostring(state.Name), tostring(game.PlaceId), marksGone, espGone)
				if appendfile and isfile and isfile("PotentTeleports.txt") then
					appendfile("PotentTeleports.txt", line)
				else
					writefile("PotentTeleports.txt", line)
				end
			end)
		end
		if type(host.onLeaving) == "function" then
			pcall(host.onLeaving, leaving)
		end
	end)
	hook(input.JumpRequest, function()
		if alive() and Config.UInfJump then
			local human = humanoid()
			if human then
				human:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end
	end)
	local PANIC_KEEPS = { UAntiAfk = true, UEspChams = true, UEspNames = true, UEspDistance = true, UEspHealth = true, UEspTracers = true, UEspSkeleton = true, UEspTeam = true, UEspTeamCheck = true, UOffOnDeath = true }
	function U.panic()
		-- Turns every feature off and leaves Anti-AFK, the keys and the option switches (what ESP
		-- draws, and so on) as they are, so a feature switched back on looks the way it did.
		for _, entry in ipairs(PotentUniversal.TOGGLES) do
			if not PANIC_KEEPS[entry.key] then
				Config[entry.key] = false
			end
		end
		U.viewing = nil
		pcall(UI.refreshAll)
		return "Everything off"
	end
	hook(input.InputBegan, function(pressed, processed)
		if not alive() then
			return
		end
		if pressed.UserInputType == Enum.UserInputType.Keyboard and not typing() then
			if pressed.KeyCode == keyOf(Config.UPanicKey) then
				U.panic()
				return
			end
			local changed = false
			for _, entry in ipairs(PotentUniversal.TOGGLES) do
				if pressed.KeyCode == keyOf(Config["K_" .. entry.key]) then
					Config[entry.key] = not Config[entry.key]
					changed = true
				end
			end
			if changed then
				pcall(UI.refreshAll)
			end
		end
		if pressed.UserInputType ~= Enum.UserInputType.MouseButton1 or processed then
			return
		end
		local function aimed()
			local camera = workspace.CurrentCamera
			local at = input:GetMouseLocation()
			local ray = camera:ViewportPointToRay(at.X, at.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { character() }
			return workspace:Raycast(ray.Origin, ray.Direction * 5000, params)
		end
		local deleteKey = keyOf(Config.UDeleteKey)
		if Config.UClickDelete and deleteKey and input:IsKeyDown(deleteKey) then
			local hit = aimed()
			if hit and hit.Instance and not hit.Instance:IsA("Terrain") then
				table.insert(U.deleted, { object = hit.Instance, parent = hit.Instance.Parent })
				hit.Instance.Parent = nil
			end
			return
		end
		if host.ownsClip or not Config.ClickTeleport then
			return
		end
		local key = keyOf(Config.ClickTeleportKey)
		if key and input:IsKeyDown(key) and character() then
			local hit = aimed()
			if hit then
				teleportTo(hit.Position)
			end
		end
	end)
	if not host.ownsAfk then
		hook(me.Idled, function()
			if alive() and Config.UAntiAfk then
				pcall(function()
					local virtual = game:GetService("VirtualUser")
					virtual:CaptureController()
					virtual:ClickButton2(Vector2.new())
					-- The click alone did not stop "disconnected for being idle 20 minutes" (a
					-- Day-313 run of 99 Nights ended on it): a real pointer nudge goes with it.
					local vim = game:GetService("VirtualInputManager")
					local spot = game:GetService("UserInputService"):GetMouseLocation()
					vim:SendMouseMoveEvent(spot.X + 1, spot.Y, game)
					vim:SendMouseMoveEvent(spot.X, spot.Y, game)
				end)
			end
		end)
	end
	local function onCharacter(model)
		local human = model:WaitForChild("Humanoid", 10)
		if human then
			human.Died:Connect(function()
				if alive() and Config.UOffOnDeath then
					for _, key in ipairs({ "UFly", "UFloat", "UAirWalk", "USpin", "UBhop", "UFreecam", "UFollow" }) do
						Config[key] = false
					end
					pcall(UI.refreshAll)
				end
			end)
		end
		-- (Everything else is held by the loops, so it comes back by itself after a respawn.)
		U.saved.speed, U.saved.jump = nil, nil
	end
	hook(me.CharacterAdded, onCharacter)
	if me.Character then
		task.spawn(onCharacter, me.Character)
	end
	hook(players.PlayerAdded, function(player)
		if alive() and Config.UJoinNotes then
			pcall(UI.toast, "Joined", player.DisplayName .. " (@" .. player.Name .. ")", 4)
		end
	end)
	hook(players.PlayerRemoving, function(player)
		if alive() and Config.UJoinNotes then
			pcall(UI.toast, "Left", player.DisplayName .. " (@" .. player.Name .. ")", 4)
		end
	end)

	-- Actions -----------------------------------------------------------------------------------
	function U.reset()
		local human = humanoid()
		if human then
			human.Health = 0
		end
		return "Resetting"
	end
	function U.refresh()
		local model, human = character(), humanoid()
		if not model or not human then
			return "No character"
		end
		local at = model:GetPivot()
		human.Health = 0
		task.spawn(function()
			local fresh = me.CharacterAdded:Wait()
			fresh:WaitForChild("HumanoidRootPart", 10)
			task.wait(0.3)
			pcall(function()
				fresh:PivotTo(at)
			end)
		end)
		return "Respawning here"
	end
	function U.rejoin()
		if #players:GetPlayers() <= 1 then
			teleports:Teleport(game.PlaceId, me)
		else
			teleports:TeleportToPlaceInstance(game.PlaceId, game.JobId, me)
		end
		return "Rejoining"
	end
	function U.serverHop()
		local http = request or http_request
		if not http then
			return "No http request function"
		end
		local ok, response = pcall(http, { Url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Desc&limit=100", Method = "GET" })
		local okList, list = pcall(function()
			return httpService:JSONDecode(response.Body)
		end)
		local open = {}
		for _, server in ipairs((ok and okList and type(list) == "table" and type(list.data) == "table") and list.data or {}) do
			if server.id ~= game.JobId and (tonumber(server.playing) or 0) < (tonumber(server.maxPlayers) or 0) then
				table.insert(open, server.id)
			end
		end
		if #open == 0 then
			return "No other server found"
		end
		teleports:TeleportToPlaceInstance(game.PlaceId, open[math.random(#open)], me)
		return "Hopping"
	end
	function U.playerOptions()
		local options = {}
		for _, player in ipairs(players:GetPlayers()) do
			if player ~= me then
				table.insert(options, { id = player.Name, name = player.DisplayName ~= player.Name and (player.DisplayName .. " (@" .. player.Name .. ")") or player.Name, current = U.pick == player.Name })
			end
		end
		table.sort(options, function(a, b)
			return a.name:lower() < b.name:lower()
		end)
		return options
	end
	function U.picked()
		return U.pick and players:FindFirstChild(U.pick) or nil
	end
	-- Waypoints, kept per place in the settings.
	local function waypoints()
		local ok, all = pcall(function()
			return httpService:JSONDecode(Config.UWaypoints)
		end)
		all = (ok and type(all) == "table") and all or {}
		local place = tostring(game.PlaceId)
		all[place] = type(all[place]) == "table" and all[place] or {}
		return all, all[place]
	end
	local function waypointSave(all)
		Config.UWaypoints = httpService:JSONEncode(all)
	end

	-- Pages --------------------------------------------------------------------------------------
	do
		local page = UI.makePage("Movement", "Flying, walking through walls, speed and jumping.", "Universal")
		UI.heading(page, "Fly", "left", "Infinite Yield's fly: W A S D to move, E up, Q down.")
		switch(page, "Fly", "UFly", "W A S D to move, E up, Q down. Switches itself off when the script loads.")
		slide(page, "Fly speed", "UFlySpeed", 0.5, 10, 0.5, function(value)
			return string.format("%d studs/s", value * 50)
		end)
		switch(page, "Vehicle fly", "UFlyVehicle", "Leaves your character sitting, so the seat (and the vehicle) flies with you.")
		UI.heading(page, "Through things", "left")
		switch(page, "No clip", "NoClip", "Your character walks through walls and scenery. The floor still holds you.")
		switch(page, "Click teleport", "ClickTeleport", "Hold the key below and click: your character is put where you clicked.")
		UI.keybind(page, "Click teleport key", "ClickTeleportKey")
		tip(page, "Hold this key and click: you are put where you clicked. Click teleport must be on.")
		UI.heading(page, "In the air", "left")
		switch(page, "Infinite jump", "UInfJump", "Jump again in mid-air, as often as you like.")
		switch(page, "Bunny hop", "UBhop", "Jumps the moment you land while you are moving.")
		switch(page, "Air walk", "UAirWalk", "A see-through slab under your feet at the height you switch it on.")
		switch(page, "Float", "UFloat", "Holds your height; you can still move sideways.")
		UI.heading(page, "Walk and jump", "right")
		switch(page, "Set walk speed", "USpeedOn", "On: your walk speed is held at the value below. Off: the game's own speed comes back.")
		slide(page, "Walk speed", "USpeed", 0, 300, 1, whole, "Starts at this game's own walk speed; Reset movement values puts it back there.")
		switch(page, "Set jump power", "UJumpOn", "On: your jump is held at the value below. Off: the game's own jump comes back.")
		slide(page, "Jump power", "UJump", 0, 500, 1, whole, "Starts at this game's own jump. Games that use jump height get the matching height.")
		switch(page, "Set gravity", "UGravityOn", "On: gravity is held at the value below, for you only. Off: the game's own gravity comes back.")
		slide(page, "Gravity", "UGravity", 5, 400, 1, whole, "Starts at this game's own gravity (Roblox's normal is 196).")
		switch(page, "Direction indicator", "UDirection", "A small dial at the bottom of the screen: which way you are moving compared with where you look, and how fast.")
		switch(page, "Spin", "USpin", "Turns your character round on the spot.")
		slide(page, "Spin speed", "USpinSpeed", 1, 60, 1, whole)
		UI.button(page, "Reset movement values", function()
			for _, key in ipairs({ "USpeedOn", "UJumpOn", "UGravityOn", "USpin", "UFloat", "UAirWalk", "UBhop", "UInfJump", "UFly" }) do
				Config[key] = false
			end
			Config.USpeed, Config.UJump, Config.UGravity = gameOwn()
			Config.UFlySpeed, Config.USpinSpeed = 1, 10
			pcall(UI.refreshAll)
			return "Back to the game's own values"
		end)
	end
	do
		local page = UI.makePage("Positions", "Saved spots, waypoints and where you are.", "Universal")
		UI.heading(page, "Where you are", "left")
		local spot, facing = UI.kv(page, "Position"), UI.kv(page, "Facing")
		UI.button(page, "Copy position", function()
			local part = root()
			return part and copy(string.format("%.1f, %.1f, %.1f", part.Position.X, part.Position.Y, part.Position.Z)) or "No character"
		end)
		UI.button(page, "Copy CFrame", function()
			local model = character()
			return model and copy("CFrame.new(" .. tostring(model:GetPivot()) .. ")") or "No character"
		end)
		UI.heading(page, "Saved spot", "left")
		UI.button(page, "Save this spot", function()
			local model = character()
			if not model then
				return "No character"
			end
			U.spot = model:GetPivot()
			return "Saved"
		end)
		UI.button(page, "Return to the saved spot", function()
			local model = character()
			if not model or not U.spot then
				return U.spot and "No character" or "Nothing saved yet"
			end
			model:PivotTo(U.spot)
			return "Back"
		end)
		UI.heading(page, "Waypoints", "right", "Kept for this game between sessions.")
		local nameBox = UI.textbox(page, "Name", "Waypoint name")
		UI.button(page, "Add a waypoint here", function()
			local part = root()
			if not part then
				return "No character"
			end
			local all, list = waypoints()
			local name = nameBox.Text ~= "" and nameBox.Text or ("Waypoint " .. tostring(#list + 1))
			table.insert(list, { name = name, x = part.Position.X, y = part.Position.Y, z = part.Position.Z })
			waypointSave(all)
			U.waypoint = name
			nameBox.Text = ""
			pcall(UI.refreshAll)
			return "Added " .. name
		end)
		UI.cycler(page, "Waypoint", function()
			local _, list = waypoints()
			local options = {}
			for _, entry in ipairs(list) do
				table.insert(options, { id = entry.name, name = entry.name, current = entry.name == U.waypoint })
			end
			return options
		end, function()
			return U.waypoint or "Pick one"
		end, function(option)
			U.waypoint = option.id
		end)
		UI.button(page, "Teleport to the waypoint", function()
			local _, list = waypoints()
			for _, entry in ipairs(list) do
				if entry.name == U.waypoint then
					teleportTo(Vector3.new(entry.x, entry.y - 3.5, entry.z))
					return "Teleported"
				end
			end
			return "Pick a waypoint first"
		end)
		UI.button(page, "Delete the waypoint", function()
			local all, list = waypoints()
			for index, entry in ipairs(list) do
				if entry.name == U.waypoint then
					table.remove(list, index)
					waypointSave(all)
					U.waypoint = nil
					pcall(UI.refreshAll)
					return "Deleted"
				end
			end
			return "Pick a waypoint first"
		end)
		task.spawn(function()
			while running() and page.Parent do
				if leaving then
					task.wait(0.5)
					continue
				end
				local part = root()
				spot.Text = part and string.format("%.0f, %.0f, %.0f", part.Position.X, part.Position.Y, part.Position.Z) or "?"
				local look = part and part.CFrame.LookVector
				facing.Text = look and string.format("%d deg", (math.deg(math.atan2(-look.X, -look.Z)) + 360) % 360) or "?"
				task.wait(0.25)
			end
		end)
	end
	do
		local page = UI.makePage("ESP", "ESP, lighting and a crosshair.", "Universal")
		UI.heading(page, "Player ESP", "left", "Seen through walls.")
		switch(page, "Player ESP", "UEsp")
		switch(page, "Outlines (chams)", "UEspChams", "A coloured glow over each player that shows through walls.")
		switch(page, "Names", "UEspNames")
		switch(page, "Distance", "UEspDistance")
		switch(page, "Health bars", "UEspHealth")
		switch(page, "Tracers", "UEspTracers", Drawing and "A line from the bottom of the screen to each player." or "Your executor has no Drawing API: this one does nothing here.")
		switch(page, "Skeletons", "UEspSkeleton", Drawing and "A line along every limb." or "Your executor has no Drawing API: this one does nothing here.")
		switch(page, "Team colours", "UEspTeam", "Off: everyone is red.")
		switch(page, "Hide teammates", "UEspTeamCheck", "Players on your own team are not marked.")
		slide(page, "Range", "UEspRange", 100, 5000, 100, function(value)
			return whole(value) .. " studs"
		end, "Players farther away than this are not marked.")
		UI.heading(page, "NPC ESP", "right", "Touch triggers, prompts, click detectors and tools are on the World tab.")
		switch(page, "NPCs", "UEspNpc", "Anything with a humanoid that is not a player. Uses the player ESP range and is looked for again every two seconds.")
		UI.heading(page, "Light and aim", "right")
		switch(page, "Fullbright", "UFullbright", "Daylight, no fog, no shadows.")
		switch(page, "Remove fog", "UNoFog", "Only the fog goes; the lighting stays as the game set it.")
		switch(page, "Crosshair", "UCrosshair")
		slide(page, "Crosshair size", "UCrosshairSize", 3, 30, 1, whole)
	end
	do
		local page = UI.makePage("Camera", "Field of view, zoom and a free camera.", "Universal")
		UI.heading(page, "View", "left")
		switch(page, "Set field of view", "UFovOn", "On: the camera's field of view is held at the value below. Roblox's normal is 70.")
		slide(page, "Field of view", "UFov", 30, 120, 1, whole)
		switch(page, "Set max zoom", "UZoomOn", "How far the camera can zoom out (Infinite Yield's maxzoom).")
		slide(page, "Max zoom", "UZoom", 50, 10000, 50, function(value)
			return whole(value) .. " studs"
		end)
		switch(page, "Allow third person", "UThirdPerson", "For games that lock you in first person.")
		switch(page, "First person", "UFirstPerson", "Locks the camera inside your character's head.")
		switch(page, "Set mouse sensitivity", "USensOn", "On: how fast the camera turns with the mouse is held at the value below. 1 is normal.")
		slide(page, "Sensitivity", "USens", 0.1, 5, 0.1, function(value)
			return string.format("%.1fx", value)
		end)
		switch(page, "Roll the camera", "URollOn", "Tilts the view sideways by the angle below.")
		slide(page, "Roll", "URoll", -180, 180, 5, function(value)
			return whole(value) .. " deg"
		end)
		switch(page, "Steady camera", "UNoShake", "Cancels shake that a game does by nudging your character's camera offset. Shake a game applies straight to the camera itself cannot be told apart from normal movement and stays.")
		UI.heading(page, "Free camera", "right", "The camera leaves your character: W A S D, E up, Q down, hold right mouse to look, Shift to go faster.")
		switch(page, "Free camera", "UFreecam", "Your character stays where it is while the camera flies. Switches itself off when the script loads.")
		slide(page, "Camera speed", "UFreecamSpeed", 10, 400, 10, function(value)
			return whole(value) .. " studs/s"
		end)
	end
	do
		local page = UI.makePage("Character", "How your own character looks and moves, on your screen only.", "Universal")
		UI.heading(page, "Look", "left", "Only you see these.")
		switch(page, "Hide my character", "UHideSelf", "For screenshots.")
		slide(page, "How hidden", "USelfAlpha", 0.1, 1, 0.1, function(value)
			return string.format("%d%%", value * 100)
		end, "100% is fully invisible; lower leaves you faintly visible.")
		switch(page, "Hide my accessories", "UNoAccessories", "Hats, hair and other accessories on your character, for you only.")
		UI.heading(page, "Animations", "left")
		switch(page, "Stop my animations", "UNoAnim", "Stops every animation playing on your character.")
		switch(page, "Set animation speed", "UAnimSpeedOn", "On: your animations play at the speed below. 1 is normal.")
		slide(page, "Animation speed", "UAnimSpeed", 0.1, 5, 0.1, function(value)
			return string.format("%.1fx", value)
		end)
		switch(page, "No ragdoll", "UNoRagdoll", "Switches the tumbling and falling-down states off on your character. Games that ragdoll you with their own physics are not affected.")
		UI.heading(page, "Actions", "right")
		UI.button(page, "Sit", function()
			local human = humanoid()
			if human then
				human.Sit = true
			end
			return "Sitting"
		end)
		UI.button(page, "Stand up", function()
			local human = humanoid()
			if human then
				human.Sit = false
				human:ChangeState(Enum.HumanoidStateType.Jumping)
			end
			return "Standing"
		end)
		UI.button(page, "Reset character", function()
			return U.reset()
		end)
		UI.button(page, "Respawn at this spot", function()
			return U.refresh()
		end)
	end
	do
		local page = UI.makePage("World", "Things switched off or removed on your screen only.", "Universal")
		UI.heading(page, "Object ESP", "left", "Pick what to mark. Everything of that kind inside the range is boxed and named through walls.")
		switch(page, "Touch triggers", "UEspTouch", "Parts that fire something when touched: kill bricks, checkpoints, pads.")
		switch(page, "Proximity prompts", "UEspPrompt", "Things you use by holding a key near them: doors, pickups, shops.")
		switch(page, "Click detectors", "UEspClick", "Parts that do something when you click them with the mouse.")
		switch(page, "Tools on the ground", "UEspTool", "Tools lying in the world that you can pick up.")
		slide(page, "Range", "UEspObjRange", 50, 5000, 50, function(value)
			return whole(value) .. " studs"
		end, "Only things within this many studs of you are marked. It follows you: the list is redone every two seconds. Click the number to type any distance. The nearest " .. MARK_CAP .. " of each kind are shown.")
		UI.heading(page, "Graphics", "left", "Put back when the switch goes off.")
		switch(page, "X-ray", "UXray", "The map goes see-through; characters stay solid.")
		switch(page, "No particles", "UNoParticles", "Particles, trails, beams, fire and smoke.")
		switch(page, "No textures", "UNoTextures", "Decals and textures.")
		switch(page, "No shadows", "UNoShadows")
		switch(page, "No screen effects", "UNoEffects", "Blur, bloom, depth of field, colour correction and sun rays.")
		UI.button(page, "Low graphics: all five on", function()
			Config.UNoParticles, Config.UNoTextures, Config.UNoShadows, Config.UNoEffects, Config.UNoFog = true, true, true, true, true
			pcall(UI.refreshAll)
			return "On"
		end)
		UI.heading(page, "Delete", "left")
		switch(page, "Click delete", "UClickDelete", "Hold the key below and click a part: it is gone, for you only.")
		UI.keybind(page, "Delete key", "UDeleteKey")
		tip(page, "Hold this key and click a part to delete it. Click delete must be on.")
		UI.button(page, "Undo the last delete", function()
			local last = table.remove(U.deleted)
			if not last then
				return "Nothing to undo"
			end
			pcall(function()
				last.object.Parent = last.parent
			end)
			return "Put back"
		end)
		UI.button(page, "Put everything back", function()
			local count = #U.deleted
			for index = #U.deleted, 1, -1 do
				pcall(function()
					U.deleted[index].object.Parent = U.deleted[index].parent
				end)
			end
			table.clear(U.deleted)
			return count .. " put back"
		end)
		UI.heading(page, "Find", "right", "Search the workspace by name.")
		local findBox = UI.textbox(page, "Name contains", "door, chest, coin...")
		local findLine = UI.note(page, "")
		UI.button(page, "Search and mark", function()
			local want = findBox.Text:lower()
			if want == "" then
				return "Type a name first"
			end
			local found = {}
			for index, object in ipairs(workspace:GetDescendants()) do
				if object.Name:lower():find(want, 1, true) and (object:IsA("BasePart") or object:IsA("Model")) then
					table.insert(found, { object = object, name = object.Name })
				end
				if index % 4000 == 0 then
					task.wait()
				end
			end
			U.found = found
			markSet("search", Color3.fromRGB(255, 235, 90), found)
			findLine.Text = #found .. " found" .. (#found > MARK_CAP and " (first " .. MARK_CAP .. " marked)." or ".")
			return #found .. " found"
		end)
		UI.button(page, "Teleport to the nearest", function()
			local part, best, bestAt = root(), nil, math.huge
			for _, item in ipairs(U.found or {}) do
				local okAt, at = pcall(function()
					return item.object:IsA("Model") and item.object:GetPivot().Position or item.object.Position
				end)
				if okAt and part and (at - part.Position).Magnitude < bestAt then
					best, bestAt = at, (at - part.Position).Magnitude
				end
			end
			if not best then
				return "Search first"
			end
			teleportTo(best)
			return "Teleported"
		end)
		UI.button(page, "Clear the marks", function()
			markClear("search")
			U.found = nil
			findLine.Text = ""
			return "Cleared"
		end)
		UI.heading(page, "What is in this place", "right")
		local prompts, clicks, touches, parts = UI.kv(page, "Proximity prompts"), UI.kv(page, "Click detectors"), UI.kv(page, "Touch triggers"), UI.kv(page, "Parts")
		UI.button(page, "Scan now", function()
			local count = { p = 0, c = 0, t = 0, b = 0 }
			for index, object in ipairs(workspace:GetDescendants()) do
				if object:IsA("ProximityPrompt") then
					count.p += 1
				elseif object:IsA("ClickDetector") then
					count.c += 1
				elseif object:IsA("TouchTransmitter") then
					count.t += 1
				elseif object:IsA("BasePart") then
					count.b += 1
				end
				if index % 5000 == 0 then
					task.wait()
				end
			end
			prompts.Text, clicks.Text, touches.Text, parts.Text = tostring(count.p), tostring(count.c), tostring(count.t), tostring(count.b)
			return "Scanned"
		end)
	end
	do
		local page = UI.makePage("Players", "Watch, reach and read the other players in the server.", "Universal")
		UI.heading(page, "Pick a player", "left")
		UI.cycler(page, "Player", U.playerOptions, function()
			local player = U.picked()
			return player and player.DisplayName or "Pick one"
		end, function(option)
			U.pick = option.id
		end)
		local health, distance, team, where, watching = UI.kv(page, "Health"), UI.kv(page, "Distance"), UI.kv(page, "Team"), UI.kv(page, "Position"), UI.kv(page, "Spectating")
		UI.heading(page, "Do", "right")
		UI.button(page, "Spectate", function()
			local player = U.picked()
			if not player then
				return "Pick a player first"
			end
			Config.UFreecam = false
			U.viewing = player
			return "Watching " .. player.DisplayName
		end)
		UI.button(page, "Stop spectating", function()
			U.viewing = nil
			return "Stopped"
		end)
		UI.button(page, "Teleport to them", function()
			local player = U.picked()
			local part = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not part then
				return player and "They have no character" or "Pick a player first"
			end
			teleportTo(part.Position)
			return "Teleported"
		end)
		switch(page, "Follow them", "UFollow", "Keeps you right behind the picked player.")
		UI.heading(page, "Copy", "right")
		UI.button(page, "Copy username", function()
			local player = U.picked()
			return player and copy(player.Name) or "Pick a player first"
		end)
		UI.button(page, "Copy display name", function()
			local player = U.picked()
			return player and copy(player.DisplayName) or "Pick a player first"
		end)
		UI.button(page, "Copy user id", function()
			local player = U.picked()
			return player and copy(player.UserId) or "Pick a player first"
		end)
		switch(page, "Join and leave notices", "UJoinNotes", "A note whenever someone joins or leaves the server.")
		task.spawn(function()
			while running() and page.Parent do
				if leaving then
					task.wait(0.5)
					continue
				end
				local player = U.picked()
				local model = player and player.Character
				local human = model and model:FindFirstChildOfClass("Humanoid")
				local theirs, mine = model and model:FindFirstChild("HumanoidRootPart"), root()
				health.Text = human and string.format("%d / %d", human.Health, human.MaxHealth) or "-"
				distance.Text = (theirs and mine) and string.format("%d studs", (theirs.Position - mine.Position).Magnitude) or "-"
				team.Text = player and (player.Team and player.Team.Name or "None") or "-"
				where.Text = theirs and string.format("%.0f, %.0f, %.0f", theirs.Position.X, theirs.Position.Y, theirs.Position.Z) or "-"
				watching.Text = U.viewing and U.viewing.DisplayName or "Nobody"
				task.wait(0.4)
			end
		end)
	end
	do
		local page = UI.makePage("Server", "This server, your frame rate and a few comforts.", "Universal")
		UI.heading(page, "This server", "left")
		local fpsRow, physics, pingRow, memory, count, age = UI.kv(page, "FPS"), UI.kv(page, "Physics FPS"), UI.kv(page, "Ping"), UI.kv(page, "Memory"), UI.kv(page, "Players"), UI.kv(page, "Server age")
		UI.button(page, "Rejoin this server", function()
			return U.rejoin()
		end)
		UI.button(page, "Hop to another server", function()
			return U.serverHop()
		end)
		UI.button(page, "Copy place id", function()
			return copy(game.PlaceId)
		end)
		UI.button(page, "Copy server id", function()
			return copy(game.JobId)
		end)
		UI.heading(page, "On screen", "right")
		switch(page, "Show FPS", "UFps", "A small tag at the top right of the screen.")
		switch(page, "Show ping", "UPing", "Added to the same tag as the FPS, at the top right of the screen.")
		switch(page, "Set an FPS cap", "UFpsCapOn", setfpscap and "The slider at its top end means no cap." or "Your executor has no setfpscap: this one does nothing here.")
		slide(page, "FPS cap", "UFpsCap", 30, 1000, 10, function(value)
			return value >= 1000 and "No cap" or whole(value)
		end)
		switch(page, "Hide the game's GUI", "UHideGui", "Every game screen is hidden until you switch this off. This menu stays.")
		UI.heading(page, "One game screen", "right", "Hide a single piece of the game's interface, for you only.")
		UI.cycler(page, "Screen", function()
			local options = {}
			local playerGui = me:FindFirstChildOfClass("PlayerGui")
			for _, gui in ipairs(playerGui and playerGui:GetChildren() or {}) do
				if gui:IsA("ScreenGui") then
					table.insert(options, { id = gui.Name, name = gui.Name .. (gui.Enabled and "" or " (hidden)"), current = gui.Name == U.guiPick })
				end
			end
			table.sort(options, function(a, b)
				return a.name:lower() < b.name:lower()
			end)
			return options
		end, function()
			return U.guiPick or "Pick one"
		end, function(option)
			U.guiPick = option.id
		end)
		UI.button(page, "Hide or show it", function()
			local playerGui = me:FindFirstChildOfClass("PlayerGui")
			local gui = playerGui and U.guiPick and playerGui:FindFirstChild(U.guiPick)
			if not gui or not gui:IsA("ScreenGui") then
				return "Pick a screen first"
			end
			U.guiOff = U.guiOff or {}
			gui.Enabled = not gui.Enabled
			U.guiOff[gui] = (not gui.Enabled) or nil
			pcall(UI.refreshAll)
			return gui.Enabled and "Shown" or "Hidden"
		end)
		UI.button(page, "Show them all again", function()
			for gui in pairs(U.guiOff or {}) do
				if gui.Parent then
					gui.Enabled = true
				end
			end
			U.guiOff = nil
			pcall(UI.refreshAll)
			return "All shown"
		end)
		UI.heading(page, "Comfort", "right")
		if not host.ownsAfk then
			switch(page, "Anti-AFK", "UAntiAfk", "Keeps Roblox from kicking you for standing still.")
		end
		switch(page, "Movement off when you die", "UOffOnDeath", "Fly, float, air walk, spin, bunny hop, free camera and follow are switched off on death. Off: they carry on after you respawn.")
		UI.button(page, "Panic: everything off", function()
			return U.panic()
		end)
		task.spawn(function()
			while running() and page.Parent do
				if leaving then
					task.wait(0.5)
					continue
				end
				fpsRow.Text = string.format("%d", fps)
				physics.Text = string.format("%d", workspace:GetRealPhysicsFPS())
				local ping = U.ping()
				pingRow.Text = ping and string.format("%d ms", ping) or "?"
				local okMemory, used = pcall(function()
					return game:GetService("Stats"):GetTotalMemoryUsageMb()
				end)
				memory.Text = okMemory and string.format("%d MB", used) or "?"
				count.Text = string.format("%d / %d", #players:GetPlayers(), players.MaxPlayers)
				local seconds = math.floor(workspace.DistributedGameTime)
				age.Text = string.format("%dh %02dm", seconds // 3600, seconds // 60 % 60)
				task.wait(0.5)
			end
		end)
	end
	do
		local page = UI.makePage("Keybinds", "A key for every switch, kept separately for every game. Click a box and press a key; Backspace clears it. Beside switch puts the key next to the switch on its own page, in every game.", "Universal")
		UI.heading(page, "Panic", "left")
		UI.keybind(page, "Everything off", "UPanicKey")
		tip(page, "Switches every Universal feature off at once, except Anti-AFK. Your keys and the ESP option switches stay as they are.")
		local seen = {}
		for _, entry in ipairs(PotentUniversal.TOGGLES) do
			if not seen[entry.page] then
				seen[entry.page] = true
				UI.heading(page, entry.page)
			end
			if not (host.ownsAfk and entry.key == "UAntiAfk") then
				local row = UI.keybind(page, entry.name, "K_" .. entry.key)
				if typeof(row) == "Instance" then
					-- "Beside switch": the key also shows next to the switch itself, on its own page.
					local pin = small(row, 86)
					pin.Position = UDim2.new(1, -112, 0, 4)
					for _, child in ipairs(row:GetChildren()) do
						if child:IsA("GuiObject") and child ~= pin and child.Size.X.Scale == 1 then
							child.Size = UDim2.new(1, child.Size.X.Offset - 92, child.Size.Y.Scale, child.Size.Y.Offset)
						end
					end
					local function refresh()
						local on = Config["P_" .. entry.key] == true
						pin.Text = on and "Beside switch" or "Menu only"
						if UI.roles then
							pin.BackgroundColor3 = on and UI.roles.Accent or UI.roles.Control
							pin.TextColor3 = on and (UI.onAccent and UI.onAccent() or UI.roles.Font) or UI.roles.Muted
						end
					end
					pin.MouseButton1Click:Connect(function()
						Config["P_" .. entry.key] = not Config["P_" .. entry.key]
						pcall(UI.refreshAll)
					end)
					table.insert(UI.refreshers, refresh)
					refresh()
				end
			end
		end
	end

	---Put everything back the way the game had it.
	function U.stop()
		-- Everything is switched off for the clean-up below and the settings put back after it,
		-- so what was on is on again the next time the script loads.
		local kept = {}
		for _, entry in ipairs(PotentUniversal.TOGGLES) do
			kept[entry.key] = Config[entry.key]
			if not (host.ownsClip and (entry.key == "NoClip" or entry.key == "ClickTeleport")) then
				Config[entry.key] = false
			end
		end
		U.viewing = nil
		pcall(fly.stop)
		pcall(freecam.stop)
		for part in pairs(clipped) do
			if part.Parent then
				part.CanCollide = true
			end
		end
		for player in pairs(U.esp) do
			espClear(player)
		end
		for key in pairs(U.marks) do
			markClear(key)
		end
		pcall(bodyStep)
		pcall(cameraStep)
		pcall(ruleStep)
		pcall(selfStep)
		pcall(animStep)
		pcall(watchStep)
		pcall(meterStep)
		for key, value in pairs(kept) do
			Config[key] = value
		end
		pcall(function()
			runService:UnbindFromRenderStep(ROLL_STEP)
		end)
		for gui in pairs(U.guiOff or {}) do
			if gui.Parent then
				gui.Enabled = true
			end
		end
		holder:Destroy()
		meter:Destroy()
		cross:Destroy()
		compass:Destroy()
	end
	return U
end


for key, value in pairs(PotentUniversal.DEFAULTS) do
	Config[key] = value
end
--@BF_DEFAULTS@
Config.AntiAfk = false

local function encodeSettings()
	return httpService:JSONEncode(Config)
end

---Write settings to the workspace folder.
local function saveSettings()
	pcall(function()
		if not isfolder(SETTINGS_FOLDER) then
			makefolder(SETTINGS_FOLDER)
		end
		writefile(SETTINGS_FILE, encodeSettings())
	end)
end

---Apply saved settings over the defaults, ignoring unknown or mistyped keys.
local function loadSettings()
	local ok, data = pcall(function()
		return isfile(SETTINGS_FILE) and httpService:JSONDecode(readfile(SETTINGS_FILE))
	end)
	if not (ok and type(data) == "table") then
		return
	end
	for key, value in pairs(data) do
		if Config[key] ~= nil and type(value) == type(Config[key]) then
			Config[key] = value
		end
	end
end

loadSettings()
if Config.UiLook ~= "dusk" then
	Config.UiLook, Config.WindowX, Config.WindowY = "dusk", -1, -1
end
local status = "Blox Fruits"

local UI = { order = {}, current = {}, columns = {}, refreshers = {}, capturing = false, groups = {} }
BeyRivals.ui = UI

-- (In a function of its own, like the pages: the main chunk has no registers to spare.)
;(function()
	local THEME = {
		-- Dusk: ink-blue night with a gold accent (the Anime Adventures menu's own look).
		{ role = "Background", key = "ThemeBackground", default = "11141D" },
		{ role = "Main", key = "ThemeMain", default = "191E2B" },
		{ role = "Accent", key = "ThemeAccent", default = "F2B33D" },
		{ role = "Outline", key = "ThemeOutline", default = "2A3145" },
		{ role = "Font", key = "ThemeFont", default = "E8EBF3" },
	}
	UI.THEME = THEME
	-- The hub's own logo (the owner's artwork), kept inside the script and written to the workspace once so
	-- it can be shown as an image. UI.logo("mark") is the sign alone, UI.logo("logo") the sign with the name.
	do
		local LOGOS = {
			mark = { 110, 96, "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" },
			logo = { 362, 80, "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" },
			["ui_add"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAs0lEQVQ4jaWSUQ6CMBBEm+gBvIToTUT/OYKC8YYSTgKc5ZlNimxhN8Q6SX+607ftdkJwBJyAW1yF50sE7IEnMLLWADTi8Q4fgI5tteK1OneGuYrLgsw3AV5WK1W3VGvAmAEYpuLZe+wGQFRI8ao2KnPC6bz0TErZKP8AXKbA5D9BFEPyK6APytBkAO7LILWGyQvSG9h9AREiUbYg1uE0youb1M5MeuCx6uxJJhwzIt989Hwf8buIIGJ7rVUAAAAASUVORK5CYII=" },
			["ui_aim"] = { 18, 12, "iVBORw0KGgoAAAANSUhEUgAAABIAAAAMCAYAAABvEu28AAAACXBIWXMAAAsTAAALEwEAmpwYAAAAqElEQVQoka2Tuw2DQBBEjwQHBBSDI8qgBSO3AhXRAwUQmtCOneDIetbKg3TB+hAyK23AzOy7DxCCU8AZqBy9Ms+b8SA1sACT403y6i1ICdyBN9A4fiPPMmUK1POtLtJy6+i5U6b/BcmAB/AECmlX4KVupRXKWDaLASNwA2atNEg/CbDWsu7MMtJmzY4pUL4LtHG0VgDrS/Joh192OPL1K/z/BxkN7P5FPpZCg6r8NS/FAAAAAElFTkSuQmCC" },
			["ui_aimarrow"] = { 192, 96, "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" },
			["ui_allowedicon"] = { 19, 16, "iVBORw0KGgoAAAANSUhEUgAAABMAAAAQCAYAAAD0xERiAAAACXBIWXMAAAsTAAALEwEAmpwYAAABV0lEQVQ4ja2SLUgEURSFLypiEI3+1A0iBi2CyR802C2CxaLVZBCESerctyps2KAIIsLMvechBgUVhc1mMRg2GAwKVmERXJmZ3dkfV3SHPXDKPO435537iFopAFMAHlQ134wB3Pu+n6qBqeo2gGJCL9Un6wawDGC1SS/mcrmOltZUIwDtIjIpInO/2Vo7DaCzMYCHCLxG3lZfANv8Zz+ZH6Cz/QES80ZqiqTmgkRkAcDHH6CCqq7UgBynjdTclUCBs5RY4m7EIDF5Os30JASlx0lMoQT6JHEnwu/W2hEA5wBuS74Onko0xDMk/EjChwQnWgDc3jBJORV4Pf6Jqu426Og5OuSTylX4ko6dLlL2Kz3xTdhdWZ7nDQJIAzgIrKpZa+1slMKMkfB71fBTFfyVYPqb7GdnNBysbC0AfRHMfLLCfXeY1LxUwfaSgWKgSZHwFQkfxcuo0zeYIIBqHlvasgAAAABJRU5ErkJggg==" },
			["ui_allowediconmini"] = { 14, 12, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAMCAYAAABSgIzaAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA9ElEQVQokaWQsUoDQRRFH4hFOpWUVoLiR4iFxNLOWlDQ3sLWNsy4IaWspTDse4dZBLso2tj5HQqCpbYSye4oG4tkwYHDMMw7zL0jeZ4vxhjX5lGW5ao0F3AFjFuy2xS3gEsgn4WZZSGErvx7AfvAHXDfxMxGZnY6NRz6y6LuQXDnE7E/o9PtlGgeMT8Wc6P20cwdJelTYrYpk8Kq2ktsAwsSsq6oPxAGnUqKbl3Uf9SiP/7peN2Mp6p7ot6noUe5GS6Jued0Ln8TFEWxAZwkDoFOFcX8W4r2Xu3qXoTByvxOtfyaXvoSLnbaf0jd7UlwZ3+vvgGnBu59HJWxwgAAAABJRU5ErkJggg==" },
			["ui_arrowmodule"] = { 512, 512, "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" },
			["ui_assistant_arrow"] = { 48, 48, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA3ElEQVRoge2YUQqDMBAFPYPXkkIRBHv/E/grhSmC0iJadbMxsX0DQr5236whkBSFEEIIIYQQ2QKUQDt+5aX6ARXQ8WZY39zSzhhqL/SrioBJfBab6IHaVPR7v3qsPacz/QmgWSgWRYL18BONt4CbBNvhzQJrW8hNgn3hbVtobHDf0cAksTN8P2QwhT/Y6Ak8ItRsg8LHkDg9vKdEsvAeEsnDh0hkE94ikV14wzEY5Rg+UyKvyTtKpJu8g0T6yQdI5DN5g0R+kz8gkX/4jathtKvoTzwGCCGEEEL8Iy8Z6FvYz0zwCgAAAABJRU5ErkJggg==" },
			["ui_assistant_history"] = { 48, 48, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAACXBIWXMAAAsTAAALEwEAmpwYAAADQ0lEQVRoge2ZTWwNURTHp230qYrPEJ9RIrFgIRJiI5RI2fCahpBIkFCrahDaTWlCIopaWBGRxkIQIenCpkurVwuRoD4WPkJRn5EKjY+fXI5kOu6dmTdzZ95bvF8ySZN377nn37nnnLnnOk6JEsUDUA0sBLLABnnqgMXASKfYAEaIg2eBZ/jzHbgDnANWAeW2nakE6uWpDBg7DjgMfCA6T4CDypYN5zNAzmVc/Z0xiGyN6biXN8COWG9E9qyXrGfMbKCX5MgBM6MKaNQYbHT9vg74GODAL+A2cBE4BOwHWoA24DLwCPgZYOMVsNSqAIkJFYAm7gJNwIwQ60yTLfjQx95X9Q+zIgBYAwz5BOGWKHtXzQF2AgMG21+AJXEFdIohHVeAMXGzGn+zWbdhjddATRwBpm3TYiurud5Gh2Gtm0CZE1GAjjZbWU0zp9Ow5nZbArrCOB8mq/m8ieuaeSpOJsQV8AIYn6QAhXIUeJv3tg0hYL2vAUsCFJKdvDz2jYUAAYPALhmje/7LMjEFlANPNfNXRhUQhmFZJo4AhVRvL6edBAUMyzIWBMzSzO/NN+0VTIACeO6ZP2Q8FGkKT0G3kAK4qrGxyAlR+k3BGjeIzwBVRgc8AMc0NlY4aeATUwPyiR0oBGjXzF+bloCgmOoHmv2EiFAvDWkJCBtT/SJEd3w9qRm/OhUBLhHN4mQQOa8I4Jpm3NzUBLgcqQopJOuZp46gbn4EdUsKLSTrGjtP83ufUwwYhOQ8deSARsBxp5gQIfXeOiL1SPcxtyyxTl0KNaQfqMjHiO5MW52o586fdSdLb8jLHhuF6FKoA3Z058uAG4buxCgbAhStCQroMKzZFMVYRlrhOtoTcP6EYa2eyE1fYA7w3mC4Cxhrac93+3z4TY27QJ1UQB0vgY1R4kIuRrbK/tahOoK1sZx3LbYZ+IaZB1KYJoWwVSNjVV/VxKA1510L1wKfCKYPOA8cAfZK1/oocCGgI/0PtWWXW3XeJWI+cIvk6AGmJ+K8S0SFbIHPFh1/B+xOssbohEyRWxgVyFFRc/cBo1Nz3JBNGuSa9Z5cM/lxHzilzramdntBASaqmxVJv5uAbXLLsyCww1yihFMQfgNV0T2snknLHAAAAABJRU5ErkJggg==" },
			["ui_assistant_new"] = { 48, 48, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAACXBIWXMAAAsTAAALEwEAmpwYAAAB90lEQVRoge2au0oDQRSGF5TEWHjBwt5arSSlbyCoeYdAWovY2isi+AZCCntFq9RK8gCKTyCICsb6kyEbyC6z2cvMObtCfphql+X/zjkzO3N2g6CiAtaAZ6L6BppB1QWsAEPs+gL2gioLWABuEgDSMwEsA7tAC2gXHEdATRWCsfEr4Bc/MjVcz2h4HTgzxmMQvRnP/4ybH+BfhxnND8L7e3kgph9iIo82AFHz5IWYjr6vsslcQtjN54G4m1w0EzauF6ArNYkT1vm4boHFhIn9ACxNLpjVJq5uIKSUyGfJxEkks2HE4moLmc8S+ZmZsD1UBaCg+XQIDYCcZWPTfeKCIA0ArDpEPjphtQHEzUsCqJiXAlAzLwGgat43gLp5nwClmPcFUJp5HwAezD8WNu8KEG4PZN6wSgAdycgDtXBrnrw9dwS4FjRfj5Wm/YDkCNCXMG9kjqOZjqiOAO8S5nP5KgoAbEiZ1wLYlzKvBdCRXOdRAEhbgT7CQ3mhdR4FgP5Ux3gYtjxOgQNgq4hpbYAmsBkICWkAaTEHKFnMM1CymGfgH2WgpdlezyrGL8W4jm032j5wvDp+4HAdXeDN4mvbBtAARlRfP4mbQuCS6ut8Vr01HFsj0noyHtMmTSPMRJXKaQRc5O2Vmm7AjuOvBq6jZSasc8+o6voD6nUQGBJ0xg4AAAAASUVORK5CYII=" },
			["ui_assistant_send"] = { 120, 120, "iVBORw0KGgoAAAANSUhEUgAAAHgAAAB4CAYAAAA5ZDbSAAAACXBIWXMAAAsTAAALEwEAmpwYAAACz0lEQVR4nO3dQU7bQBiG4bkD4hYBFu1JmquUdss9cgZOlWWrrrP7qqk8G1qpYPuf+efz+0pISEAY/MjITkZ/SiEiIiIiIqKjJelO0hdJX5eP+vnd6HXRxiTdS7pIuunvbsvX7jnQEybpQdJV/69+z8Po9dIHkvQk6afeX/3eJw6yJ24LZGPcFsjGuC2Qk+L+0H79kvR59N9FMbgtkI1xWyAb47ZANsZtgWyM2wJ5oluhtXELZXjmvo0z2Ri3BbIxbgtkY9wWyBNfUL03LrwMz9y3cSYb47ZANsZtgWyM2wLZGLcFsjFuC2Rj3NZxkYPuc+vjvW74+degNR1rS27QmVvPlk+SXjY8xkvg2o5xJkfiLo+/CbjErtEbORp3L+AayAlx9wSugZwMd2/gGsiJcCOAayAnwY0CroGcADcSuAbyYNxo4NrhkUfi9gA+NPJo3F7Ah0TOgNsT+FDIWXB7Ax8CORPuCGBr5Gy4o4AtkSU9ZnztdBRw8Gvcj2XABLlrxhfGRwIHIl+7TuRbRgCm3PUwGjgQ+VI6Dvb81+zHFFtaMgAHId+6DFCVdM68XykLcBDyuUQn6XuGq+UZgAOurr+V6OovyYqbEXhn5Ocywb/o0G2kGYF3/Hd9zn6RFb5HOCvwDsh9LrI23CZ12QCeGXgjcp/bpJVPdHTb3Z8deCVy3yc6lkWeMo7MnwF4xVsOnMqIMr7pxSzAWY9f+retmQk44/FL34zA9IEANg9g8wA2D2DzADYPYPMANg9g8wA2D2DzADYPYPMANg9g8wA2D2DzADYPYPMANg9g8wA2D2DzADYPYPMANg9g8wA2D2DzADYPYPMANg9g8wA2D2DzADYPYPMANg9g8wA2D2DzADZv40T659Hrp9iJ9GcOcPI2TKS/MQB0klZOpL+MXjfFTaS/ppjLTGET6U8c2wnTLBPVaVtiojoRERERERGVP/0Ga9bjCaUo3Q8AAAAASUVORK5CYII=" },
			["ui_backmini"] = { 14, 14, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAYAAAAfSC3RAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAtUlEQVQokZ2SSwrCQAxAw3gRcWNFcO8xaj2gn6tYXSpeQNwILuwN9EkgljikoA0E5pOXv4gTYAAsgS1Qm26ACkje1kMT4Ey3nIAigprA+Jndmxa29KJIF2AG7IPISaymCBqa4znwyv4XYsV3QVPgHjhe6efBPVyBkUEFcCOWWqzl/4I7NVj3TbXq0ZzyMw5tcQRH4zi2W2T1/LIAD2Ccb4/CUWQf6RtycNLhavHaOVM9l/mSvwHJqG1+Rsh0YgAAAABJRU5ErkJggg==" },
			["ui_bind"] = { 10, 10, "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAACXBIWXMAAAsTAAALEwEAmpwYAAAAbElEQVQYlaWQMQqAMAxFM3Wu5+hWdwcv5eronVx7IOsFnqQEKcWKYOBD+HkQeCIiAgxABMYmUW9SQSf9yYBXMFiRgK1JsluowRVwwGxx1j2CU/VS9//gp9c7sDTR7gZVjyrozVH0mEv/IrxAF/OzUJI7WsCyAAAAAElFTkSuQmCC" },
			["ui_bindbkg"] = { 155, 40, "iVBORw0KGgoAAAANSUhEUgAAAJsAAAAoCAYAAADpP4hXAAAACXBIWXMAAAsTAAALEwEAmpwYAAABmElEQVR4nO3cIUsEURSG4dFgMBmUueeeO7MIpjXabBbBZjPabDajyaZNMNiMNpvRZjPaxGI0KYgIgn7+BEHkS+/C/oGXh3vOMLu3i9rElwbxhwYl8qNEe4jIs74fl7vfPkADWvxPg7eIYRNsgJKjQYl8WRzH4GQDnCzgah6DDWyyNIh8BBvY5GpQSlniAQFwcjToMzfABjZ5RmnbBxvYZMJ2DjawybKz1XYLNrDJc7Lla9d1M7xBAJwcDWqtA9jAJssoLbkFNrDJtLcdgA1sMu1tF2ADmzwN8g5sYJNpjL53XTfL79kAJ0eD1toK2MAmz97WtsEGNplG6SHYwCYLtshLsIFNngZ5DzawybOz5ed0Op3j31WAk6NB3w+rYAObHA1qHXbABjaZRukR2MAmR4NS8wpsYJMFW7QHsIFNpgZfETHPXR+Ak2dvG9fABjZ59ra6CzawyXOy5QnYwCYPtnYNNrDJM0bbE9jAJlOD78lkssDNk4CTo0GtdR1sYJNnb8s9sIFNpr3tFGxgk+dkazdgA5tMDZ5/AHnl6HnvszjlAAAAAElFTkSuQmCC" },
			["ui_blatant"] = { 14, 14, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAYAAAAfSC3RAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABLUlEQVQokW3Sv0uXURTH8a/mmtJQKCTU0tbcHNQgOKktCi7+Bw3h0NRQ1NIiLuEkmpNTm1AokeCWCe5lEAqK5g9M9BUXP8rl4fvA4Z7n3M/7Pp9znttCK9GRdRjLOEyUfKihaTWhNy6fi6x1/rbWXoElnjTE51nrQ542v1jifTa/42cl/oX15FPtwI9YSd6HbezgTmqfsdgOfInV5Pexm7iXWhnSq3ZgNzZicz+Deoe91DZxqwkWO4OBZ9PPetXbAnqi6a3BFxGMoR9z+IY1zMfus2ie1+AWjnCcPgfQia4AZdJ/8Q8/arBM8XbsvMYpfuMPDjCJm9HcrcHxDGMEn3L6Uuye5B+PYjqtXIMz8V9O/4CHqRe7j/El+2d4VIMP0uNE3m8EKnGl+VpfgP8Bdp/aGYH6cwAAAABJRU5ErkJggg==" },
			["ui_blurnoti"] = { 309, 533, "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GEhSSk0wkKSUmmAgSSk1wUCSUmqCgSSl1AQDSUqpCQaSlFITDCQppSYYSFJKTTCQpJSaYCBJKTXBQJJSaoKBJKXUBANJSqkJBpKUUhMMJCmlJhhIUkpNMJCklJpgIEkpNcFAklJqgoEkpdQEA0lKqQkGkpRSEwwkKaUmGEhSSk0wkKSUmmAgSSk1wUCSUmqCgSSl1AQDSUqpCQaSlFITDCQppSYYSFJKTTCQpJSaYCBJKTXBQJJSaoKBJKXUBANJSqkJBpKUUhMMJCmlJhhIUkpNMJCklJpgIIlSEwxEKTs1wUCSUmqCgSSl1AQDSUqpCQaSlFITDCQppSYYSFJKTTCQpJSaYCBJKTXBQJJSaoKBJKXUBANJSqkJBpKUUhMMJCmlJhhIUkpNMJCklJpgIEkpNcFAklJqgoEkpdQEA0lKqQkGkpRSEwwkKaUmGEhSSk0wkKSUmmAgSSk1wUCSUmqCgSSl1AQDSUqpCQaSlFITDCQppSYYSFJKTTCQpJSaYCBJKTXBQJJSaoKBJKXUBANJSqkJBpKUUhMMJCmlJhhIUkpNMJCklJpgIEkpNcFAklJqgoEkpdQEA0lKqQkGkpRSEwwkKaUmGEhSSk0wkKSUmmAgSSk1wUCSUmqCgSSl1AQDSUqpCQaSKDXBQJSyUxMMJCmlJhhIUkpNMJCklJpgIEkpNcFAklJqgoEkpdQEA0lKqQkGkpRSEwwkKaUmGEhSSk0wkKSUmmAgSSk1wUCSUmqCgSSl1AQDSUqpCQaSlFITDCQppSYYSFJKTTCQpJSaYCBJKTXBQJJSaoKBJKXUBANJSqkJBpKUUhMMJCmlJhhIUkpNMJCklJpgIEkpNcFAklJqgoEkpdQEA0lKqQkGkpRSEwwkKaUmGEhSSk0wkKSUmmAgSSk1wUCSUmqCgSSl1AQDSUqpCQaSlFITDCQppSYYSFJKTTCQpJSaYCBJKTXBQJJSaoKBJKXUBANJSqkJBpKUUhMMJCmlJhhIUkpNMJCklJpgIEkpNcFAklJqgoEkpdQEA0lKqQkGkpRSEwwkKaUmGEhSSk0wkKSUmmAgSSk1wUCSUmqCgSSl1AQDSUqpCQaSlFITDCQppSYYSFJKTTCQpJSaYCBJKTXBQJJSaoKBJKXUBANJSqkJBpKUUhMMJCmlJhhIUkpNMJCklJpgIEkpNcFAklJqgoEkpdQEA0lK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" },
			["ui_chams_grid"] = { 256, 256, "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" },
			["ui_chams_hex"] = { 256, 256, "iVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAYAAABccqhmAAAACXBIWXMAAAsTAAALEwEAmpwYAAAKNUlEQVR4nO3dMY4UWRAE0DQwEJfA5SzdBiY3GbtOwCX6Dthtt8UF8HExUkJCqFaDsWhmtOyoquk/VfFWamkZGqIVxI/6P39mR1XVvPTV3b9ea/4O+Pinvxq5/giQAD0AKvcBOPwDwMc//RUDYEAM2AOo7ADsQOzA7EDLEcARxBHMEbTUANQg1GDUoEoRUBFSEVYRutwCuIVwC+MWqlwDuoZ0DesauvUB6EPQh6EPpTQCaUTSiKURrXQC6kTUiakTtbQCa0XWiq0VvcwCmEUwi2EWpa44DPT69et5mqb558+fv173/3//s1ttPeHjn/6ma62/57/5/fv38+Vy+QX6+L/7n93/3v17/tbCh49/+rtce/39+Q1v376dT6fT/O3bt3/Bvn//Pn/69Gl+9+7d//7+2kUPH//0d/qb6+/pD1+9ejXf3d3NX758eeAwnz9/nj98+PCff9nhcJjP5/P848ePf//c169f548fP85v3rx59qKHj3/6u7vV+vv9i+PxOHQBw8c//Z1vu/5s4R1hHOFOsUfYUsRTxFTEnWOL2OUazzWma9wp9hq7fKmnYaJbCe/xyzRjD59mZAAMgAFUrgEyAAbAAIoBxDogfPxXsP7sACyA6AXQ4fgMIFwA8DuafwYQLgD4Hc0/AwgXAPyO5p8BhAsAfkfzzwDCBQC/o/lnAOECgN/R/DOAcAHA72j+GUC4AOB3NP8MIFwA8DuafwYQLgD4Hc0/AwgXAPyO5p8BhAsAfkfzzwDCBQC/o/lnAOECgN/R/DOAcAHA72j+GUC4AOB3NP8MIFwA8DuafwYQLgD4Hc0/AwgXAPyO5l8wiGAQwSBTcDDI6Ggi+Pinv3lcNNjocEL4+Ke/07hw0Cvki18tHhw+/unvfOv1d70FfJRvL99+4AOE/o5L9GcL7wjjCFe5R9h1RQRFPEU8Rbx5y0X0bV9jwMc//U1r1t+2Gxng45/+ag0HFiADYsCV+wAa/gHg45/+igEwIAbsAVR2AHYgdmB2oOUI4AjiCOYIWmoAahBqMGpQpQioCKkIqwhdbgHcQriFcQvlGtA1pGtY19CtD0Afgj4MfSilEUgjkkYsjWilE1Anok5MnailFVgrslZsrehlFsAsglkMsyhlGMgwkmEsw2hlGtA0omlM06hlHNg4snHsMo5uHt/3Efg+gkr+PoLhHwA+/umvGAADYsAeQGUHYAdiB2YHWo4AjiCOYI6gpQagBqEGowZVL6gIKJhDMIlglmkvwTTPf7NoMNFoouEue4vGq/RwRPj4n4P1d7145oN8e/n2A+PB6e+wLh5cvvpxqIDxj//zrfW3gy0MfPzTXy1bf3WFIsKzX4qIioiKiJcXVUSsHVxjwMc//dWy9VeGeQwz3cp4H78Mk/XwYToGwAAYQOUaIANgAAygGECsA8LHfwXrzw7AAoheAB2OzwDCBQC/o/lnAOECgN/R/DOAcAHA72j+GUC4AOBn888AwgUAv6P5ZwDhAoDf0fwzgHABwO9o/hlAuADgdzT/DCBcAPA7mn8GEC4A+B3NPwMIFwD8juafAYQLAH5H888AwgUAv6P5ZwDhAoDf0fwzgHABwO9o/hlAuADgdzT/DCBcAPA7mn8GEC4A+B3NPwMIFwD8juZfMIhgEsEsU24wjWgw0Wii4ebcaDzhoMJJhbOecsNpH8SDy1dflK/+5CXfflk8Ov0dRujvegKWby/ffqSB0t9xCf/b3sLAxz/9ndasv20XMeDjn/7mNetv29cY8PFPf9Oa9bftRgb4+Ke/WsOBBciAGHDlPoCGfwD4+Ke/YgAMiAF7AJUdgB2IHZgdaDkCOII4gjmClhqAGoQajBpUKQIqQirCKkKXWwC3EG5h3EKVa0DXkK5hXUO3PgB9CPow9KGURiCNSBqxNKKVTkCdiDoxdaKWVmCtyFqxtaKXWQCzCGYxzKKUYSDDSIaxDKOVaUDTiKYxTaOWcWDjyMaxZ+Po5vF9H4HvI5iDvw9j+AeAj3/6KwbAgBiwB1DZAdiB2IHZgZYjgCOII5gjaKkBqEGowahB1QsqAgrmEEwimGXaSzDN898smks0mWi2y96i6f78BuGcwkmFs572HE779Ify7eXbL4nnPozJt4dfq/j//Qv56sehAsY//s+31t8OtjDw8U9/tWz91Q6KGPDxT3+1bP3VDq4x4OOf/mrZ+ivDPIaZbmW8j1+GyXr4MB0DYAAMoHINkAEwAAZQDCDWAeHjv4L1ZwdgAUQvgA7HZwDhAoDf0fwzgHABwO9o/hlAuADgdzT/DCBcAPCz+WcA4QKA39H8M4BwAcDvaP4ZQLgA4Hc0/wwgXADwO5p/BhAuAPgdzT8DCBcA/I7mnwGECwB+R/PPAMIFAL+j+WcA4QKA39H8M4BwAcDvaP4ZQLgA4Hc0/wwgXADwO5p/BhAuAPgdzT8DCBcA/I7mnwGECwB+R/MvGEQwiWCWKTeYRjSYaDLRbHNuNJ1wUOGkwllPueG0D+LB5bvLtx8Zj05/hxH8X+8fUL69fPuRBkJ/xyX8b3sLAx//9Hdas/62XcSAj3/6m9esv21fY8DHP/1Na9bfthsZ4OOf/moNBxYgA2LAlfsAGv4B4OOf/ooBMCAG7AFUdgB2IHZgdqDlCOAI4gjmCFpqAGoQajBqUKUIqAipCKsIXW4B3EK4hXELVa4BXUO6hnUN3foA9CHow9CHUhqBNCJpxNKIVjoBdSLqxNSJWlqBtSJrxdaKXmYBzCKYxTCLUoaBDCMZxjKMVqYBTSOaxjSNWsaBjSMbx56No5vH930Evo9gDv4+jOEfAD7+6a8YAANiwB5AZQdgB2IHZgdajgCOII5gjqClBqAGoQajBlUvqAgomEMwiWCWaS/BNM9/s2gu0WSi2S57i6b78xuEcwonFc562nM47dMfyneXb78knvswJt8efq3i//cv5KsfhwoY//g/31p/O9jCwMc//dWy9Vc7KGLAxz/91bL1Vzu4xoCPf/qrZeuvDPMYZrqV8T5+GSbr4cN0DIABMIDKNUAGwAAYQDGAWAeEj/8K1p8dgAUQvQA6HJ8BhAsAfkfzzwDCBQC/o/lnAOECgN/R/DOAcAHAz+afAYQLAH5H888AwgUAv6P5ZwDhAoDf0fwzgHABwO9o/hlAuADgdzT/DCBcAPA7mn8GEC4A+B3NPwMIFwD8juafAYQLAH5H888AwgUAv6P5ZwDhAoDf0fwzgHABwO9o/hlAuADgdzT/DCBcAPA7mn8GEC4A+B3Nv2AQwSSCWabcYBrRYKLJRLPNudF0wkGFkwpnPeWG0z6IB5fvLt9+ZDw6/R1G8H+9f0D59vLtRxoI/R2X8L/tLQx8/NPfac3623YRAz7+6W9es/62fY0BH//0N61Zf9tuZICPf/qrNRxYgAyIAVfuA2j4B4CPf/orBsCAGLAHUNkB2IHYgdmBliOAI4gjmCNoqQGoQajBqEGVIqAipCKsInS5BXAL4RbGLVRd5xbuH5BzYp472RxBAAAAAElFTkSuQmCC" },
			["ui_chams_scan"] = { 256, 256, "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" },
			["ui_cheat_switch"] = { 29, 15, "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAPCAYAAAAYjcSfAAAACXBIWXMAAAsTAAALEwEAmpwYAAABUUlEQVQ4jeWUvUoDQRCATy0UCcKhYqEJxMrGBxAbUUsLC/McKdKlkJQpomBnJYiFjWgrBMEXsLJQULSxMgRELPz/ZGD2XJbL7op2Dizs/Ox8x9zMJMm/E2DI0RtAO3C2I3NPAcdAxTZWgUcgtWx3xMkgMAPMAeM5wBJwrbEPohtHS41lK/giAvgMXFn6B3AITGiOSeDWedP2QaUky55TB957fMwlMAKsAC/AutqfgK4PWuwBmwb6gZtAFRqmVySv2lpZ7/ywvPfArN73gSZwovqW6ufAmZUrg2Zda0GlIfoCjST/cV7vSxpbU31M9V1pHh+0q7U2NW9GQEeBt0B5j3xQmTdbVkNQ9e94gJ/Agg9a0vkR2YuYUwMtAKc5fhmbqjOrqe6BbzuwphsjjdhIm1bMAPDqQA/cBZHkbLxfCdBxoBt/ltwDlbk1M7wIDIfefAGG6rCDHJSyCAAAAABJRU5ErkJggg==" },
			["ui_close"] = { 24, 24, "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAYAAADgdz34AAAACXBIWXMAAAsTAAALEwEAmpwYAAAAk0lEQVRIie2VQQqAIBBFPYMZdHBP5iKP80IoCDJnVKZVH1oo3/+m0tG5Xz0CPBDPJwyu8y1jMVxKwKoIX0/vpagFiBCe4SIgVBakGuQlvIyX3lcuysAmePa7ZxjCbLjiE6TKnLgZeiBzlXdA0nDlSkC2rH4eYvqTaWxFFOdkONy1PTLEvFXwQbOL1u3am144v1xFBwrG7oCJzPmnAAAAAElFTkSuQmCC" },
			["ui_closemini"] = { 20, 20, "iVBORw0KGgoAAAANSUhEUgAAABQAAAAUCAYAAACNiR0NAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAh0lEQVQ4jdWUsQ3AIAwEvUQyAgULpgPKTMsKH6FEkUDGYOQiuRL+X8YYiH4FgA2AU+hd8fQ2dwAZN2EiLDzaXLycwKMmCWGp0fqeMI5CmbA4OsrRGM7lMMGYuDXSwFSqr6yFqUpf2UTg21OLsOX+JdRE6fZFpNFQh8JysGH99GD9OZD19/VZLm7468w9RQRJAAAAAElFTkSuQmCC" },
			["ui_closetiny"] = { 18, 17, "iVBORw0KGgoAAAANSUhEUgAAABIAAAARCAYAAADQWvz5AAAACXBIWXMAAAsTAAALEwEAmpwYAAAApUlEQVQ4jc3TMQrCMBTG8Ra9gCCUUpCCB+s1OvcETi6OTp7Exc3NwcFDuP6k0GLAahUz9INAeO+fL8nLS5JMVsiwRfUFW3VsNpSsPdV8MGkCrh4CStwCaIM0yKddrFfLlu92W+ESwHvMMcMuiF+xHrt/jnOw6NCNXm0uH6tjb7bA0atOWH5lEpgVuAcm7bz41eT/E4lRIzFeTaw+ErGzsyh/bTJ6AAZHq0qCpSYVAAAAAElFTkSuQmCC" },
			["ui_colorpreview"] = { 12, 12, "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAR0lEQVQokWP4//8/2////zv/////7D9u8PT///8dILUMUAaxoIOBgMno4DlIA0mAYaRqeEqC+iekRlw7SAMoaYA04bMJnjQAfLY1dhh/IWoAAAAASUVORK5CYII=" },
			["ui_combat"] = { 13, 14, "iVBORw0KGgoAAAANSUhEUgAAAA0AAAAOCAYAAAD0f5bSAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABBklEQVQokYXRvyvFYRTH8fv1Y2ISi5JBicGk+A8MbLdsymhSd2D0Z0jKIP+AUqabTRlsJismC1kI8dKTc/JkuPfUt9PznPN+Puf7OS20+nwDaDCNDrr9gMHIO3jzGye9gKHIm9H8GbndD1gNhY8ALjHaa6QlPOErgC7GSi0bm2hOYA73/uIUI2lMrdBEnsRNBRyEgzl2k8AUtkL+ogL2KjOW8/GEZvGIu+oftrGO2zi/4AwzBRgOsChllJfL3Xmc3yvL11KpSD+H0gOO4n4/GovlZYJvLJbCYQDF3gXMx2i5p1QqcV3MKIWruNj4t9h08zjqr1jJPU1gF+PVcnNf+c9lmnbu6QfpWGHnuvKWTQAAAABJRU5ErkJggg==" },
			["ui_compassarrow"] = { 18, 31, "iVBORw0KGgoAAAANSUhEUgAAABIAAAAfCAYAAADqUJ2JAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA6klEQVRIiWNgoBb4b+G1/L+l93+KsIX3Mob/9v4C/y29HpFviNfT/xZuQlBXebv8t/T+R4ZB//6be3qietHSazIZBk3CDCt7e47/Fl5XSPDS9f/GPlw4At7H6L+l9y8iAvf3f3Mvc/yxaOndQIRr6gknB3t7lv+W3ifwGHTmv7ExK0GDwIZZeSj/t/D6jGmI19f/Vu7qRBkCN8zCOwfTIM9skgwBG8TAwPjf0nsbkkG7QGIkGwQ2zMpP6r+l99v/Fl7v/5v4y5JlCNwwS+8IEKbIkFFAHPgPjX4ilY8aRAn4PxrYIzmMGIgEAGF0gATklTxiAAAAAElFTkSuQmCC" },
			["ui_customtheme"] = { 26, 12, "iVBORw0KGgoAAAANSUhEUgAAABoAAAAMCAYAAAB8xa1IAAAACXBIWXMAAAsTAAALEwEAmpwYAAABsklEQVQ4ja3TT0sicRgH8HkNdrPolofNfQXOuKDhJZV9AbuOdVvc2BF0Pe6atvQC/HNRiAhmFKKOK2RCa65b4jA/LUrIyHKWdmfBtaQ6fWOKKSoKUb/Xh+f3gYfvj6K6TKA6P2rfifNjtVR7WMq0jdkCb0pXR6lBJiFyNh8Jnzl24zDU0hgmGRjXC6AFcmaP1m0DQfIlN5MUvR1/JQwVGqulm3opI6sQk6rAGal33ME/TF/I/19vh/JbrJwUvfCR0JFjL27SZq9yP2k6RRrO6CHYr4rs8WCoZ+hvcVLIb7O4gSpzd4gWMy8xN1BQATdzKbz4GD5YgIAF+GYBIhZg0QqsWoGcFUrRDhVKlLmT5/Ydkbp8C11hdvoC0alTCO4a1tgSRFcWjfcr6LxbQHeQyP3uG3opStHOa6cLVEP04zkjSGbtdJ8+XvJUr2kVbLofW66mCvlJuDG5E7tr1+vsppkWKscq5AoqTa8XOqqfbGyzpkSZO7+vd0p+UO9o/ZwN/ntSlJ6SLHMTPhJqP/6wjEDaztjBxEAQLZ+lLyOO3diSYT/d0pPvrfHs5tKbZWmk2/1ri2ZCx7Y3dOoAAAAASUVORK5CYII=" },
			["ui_discord"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABdElEQVQ4jZVTS0oDQRDtjXoXP/fwArEbxY30JBF0pYLZCYpEQckPxYULQVeewF8IiCdIvIIo4qdqkokMJiU1k+n0aIbEghq6quv19Kt6LcQvm0+7M1JjUTrQkA42Q4eG0liYW3KnRZLNrtKE0nAkNXSUgzTY4Vs6UEmlaHwQuJoMjLt04C52iHTgeFSwcY1lizOYa29sNal679PLa4dOztqB85pzvGfTUdqdEtywKJldd+njs0tJxnvZNbdPReOhUBoeo8R1zadhdlX17VvUhdLocrCQRfLa4d93Cx7li54B2THXLGRML1Dwh4PcTssAuHiv5CXGue1WRAEMhf1yv2CY5UtejEKBg8VlpNOLNr29d+npuUPnl19Ue/AD5zXneI9ruLZH4UCwPIOR9BrDmyub9rhC55wFDMaYyuBkJKTKf4XE4zdKZFkqDbejqxBu0mkai72H8BAs23QGPiaNxT9g21ierDDucKCRQCdQ54YZzpb9ALIYhbDMxWasAAAAAElFTkSuQmCC" },
			["ui_downexpand"] = { 9, 4, "iVBORw0KGgoAAAANSUhEUgAAAAkAAAAECAYAAABcDxXOAAAACXBIWXMAAAsTAAALEwEAmpwYAAAASklEQVQImU3MsQ2AMAxE0exAm6HSpmQ0lmAOmIKWDR6ycCSfZJ3++eyGI2drRcFrFzDx4sHIwkiOfK6rjtOvKz241++rvOMOr/kHMNlVaABxJ38AAAAASUVORK5CYII=" },
			["ui_downexpandslider"] = { 10, 5, "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAFCAYAAAB8ZH1oAAAACXBIWXMAAAsTAAALEwEAmpwYAAAATUlEQVQImWP4//9/1////xf9//9fkAENgMSgcl0gzvT/EHD/////ZkiKzKBiIDAdJMD4////gv////+EYhAbnc+IbA2yCRg24HIThpsBzTh4n/gNsAEAAAAASUVORK5CYII=" },
			["ui_edit"] = { 10, 10, "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAACXBIWXMAAAsTAAALEwEAmpwYAAAAZUlEQVQYlZXQsQmAQBBE0bvA2A4swaa0lEtMxcQK7EtMrgm/LIygJ6v448csbAhOQAQS0IUP1AALsAO9hyYgA61w8tBZ1nIs0XhB1vwfCQ4FsvN3JLi9LgnVesGq5ScSrAy7T1UHH3C6XFWWKQwAAAAASUVORK5CYII=" },
			["ui_editlarge"] = { 12, 12, "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAZklEQVQokb2RwQmAMAxFO4kUJ3QEl9CrTiJdwqOUTvKkJAURbHLyX3J57weSEIwAEdjrtNgmTEhyV9LmpHNWaevB+dmMbIoW3JK+mgfgesEFGH+EgwiLG1ahns8Hq3ACB7C6P+rNDUuc4YwVrl2HAAAAAElFTkSuQmCC" },
			["ui_empty"] = { 36, 27, "iVBORw0KGgoAAAANSUhEUgAAACQAAAAbCAYAAAAULC3gAAAACXBIWXMAAAPoAAAD6AG1e1JrAAACcUlEQVRIic2Xz6tNURTHz+U9r/xK6THgT2BiICUTE5+BsowMGDAykTIzkB/JEwNFGPAmeAOGkplCfuVFShigpPyIQpQfce892q/v1mp377n33HPvy+Dbumfvdb7re9Zee+19M7AswUzZrWA52B+w37JVEDjqspsVY0YaPxUTHVaB/ZKgpmw/ELm+gS1vJSoVVJO9qhc/g50DOws2XhFnwM6LM3BPdBIUl2qL+6KDyVwVxMAnxN0AW5fyp5mZD/ZUL7wAW6jxIb1UBcPiWgr2VjHug414DWl2drnsbOtjdtI4O1ycnX7OZ2cJ2Bs5TabK6Q8i1xywx4r1HGxBnPeqT7m1XT+A7GQJ5wa36w7FOotOa8B+avJSux5B/xC5LyrmV7AVvoauuP6wbBoFrQT7rtgXoqCNrsCOynGkxS6pVaydlG+W5o4pdujia8PAIw0888XVhrRWsZhbjS0Cey0N1zIpCw8PwfaAHQE77DAGtglsXgF5JyGjYNvFPea4w/M+sCcxS5l2VdH505C97Na+G1HRZ7YaoOdqd8Y1syRwvQA52OoSBR+3d6zReNq3wr8D3AsqQl12r4IMu5pqhyH5nk44CtGtoIbr4N0sW5ybC/ayw3L1JCh3ad2vQ3exdkgRTpYRU1ZQLlGB/CPYO7D3bRDmPsm/1AWvF0H1Afj2LCh3WeoG+XQIygeIqT7U+F/EgDWCoB+u+DyiU1qUzRLw77QSEMdjUj4EQcf1ULoA6R+ioN2x6x4AewB2W5iU+lc6dP1XhkZ3E+we2HWd1OHSHn7fBbsjG3y+6ENvuYt9QGgNN+QX/v+Fe9jU3XpQF7Ce8Reed1vzLnWXegAAAABJRU5ErkJggg==" },
			["ui_expandarrow"] = { 4, 8, "iVBORw0KGgoAAAANSUhEUgAAAAQAAAAICAYAAADeM14FAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAQUlEQVQImW3NMQ3AMBADwEgFUACFUUihUiZRYYRJEARBtuv0Q/T1eJLtghe1RPBg4Q440DFwBl6YaBlS5W90u/0AjDBTzddDxngAAAAASUVORK5CYII=" },
			["ui_favoritesicon"] = { 24, 22, "iVBORw0KGgoAAAANSUhEUgAAABgAAAAWCAYAAADafVyIAAAACXBIWXMAAAsTAAALEwEAmpwYAAABF0lEQVRIibXUvUrDUBiH8baCTqV3oRfg5tbFwc9BdHMRoaM6uYo6SEFvwVHs2IsQ/LwCER0duoqI+pNApLWmbU6a/CEQeN/zPOeQN6dUCggucRGyJgS+qJuFIgTXPYI7lPOEL/ufpTwFNwmC+1xOgVWDszIuvIaHIYKoVhsFqWIeDZyghVt0hoD704nXtGJGI2ZWI8GT4vIYCQ4LFBxEgjKaBcCbf6YMO/jKAfyN/UEffBMfY8A/sZ3mr33LAH/HWtr5r2cQ1FPBY8FMBsF0iGAjg2A9RHCcQXAUImgPGL/z+Ine+9MOEbwkXM1zPfVZXPX1PKeFT/Xs8BVbqCT0VeJa1PN7wsk0ggmcYXfkVdy90vdwmrSRH6WJZuR9d+JKAAAAAElFTkSuQmCC" },
			["ui_inventory"] = { 15, 14, "iVBORw0KGgoAAAANSUhEUgAAAA8AAAAOCAYAAADwikbvAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABJklEQVQokY3Rry/GcRAH8C/TTaAI/hJTETATbbIiYBSyYCJFo1AEfwGaKYqmaNgwZsPjebzsuM/23TPMe/vs7t5397lfFSp0oCv1YTz5RivlI0bS35XxVRidtQ9CnuIIgxjHEI6TqzIuXmcY8XowgG5cYiv53pSbuEAf+lN+VV7CLe5wjXc0stWnlG9oZtwNHrAYyc8514f/4SPlfZVLKdUaqUeVOpo1fyPtViTv1DZbfo221rGKjbbuWqlvR/IEZmIGrGANo1jAOeYwlvwqljGNqSqXEafYxx4OMJl6YDcCcZhcxJ1E+2XmgqKfZbXZlOdtfmXmMkcsobzgYu6rPGHYdf/XfiK5BLefo3B1ve5v/nXnkvQTH7iL5Hm8/PJBO4r/Na7wCTh0D4eJKBymAAAAAElFTkSuQmCC" },
			["ui_key_down"] = { 33, 38, "iVBORw0KGgoAAAANSUhEUgAAACEAAAAmCAYAAABK4fLXAAAACXBIWXMAAAsTAAALEwEAmpwYAAABsElEQVRYhe2YPUsDQRCGV0FRLMRGEcLuvDO7IgEFiYWNCIqVv8DO2kKwsgnRX2BnLRbWNjZqZ2NnIQgatBUsBAsREfxg1UhMzJE7bxOQe2E49hh2npub3blbpWIon893E7kiIOdE8gTYt4p9jv19V/R+KpQAu1cdOML2ggAw82STAB/m/VOHIHIrcSC8fwAIW4oHYUupQwCyEQfC+2cQyDKBrCZstjresn0C/3HH7GDmWd/1iOxaY5OjeA1MjqLncys+ro/vu+N6vCdM13x8/7W0004IH99nYqadEMw8Vym6g/ZAyMF3ZTLzIJG9bDHAtdajwz+WiNaOAblpBQCRvQUw8utaZeYxQO4CA9wbYyciNw1j7BQgD4EgHgE33dTuBdj52j+sv2dAnpndQlMAFTG7RcC+pATxaoxbUkkE2OWUIFYTASRvXHWFuK7SEJFsJqyDLZWiOgDZjgmwq5TqTBNCFQqFLiLZbxLgMNgZRS6X6yWS42gIORkaGu9TIcXM/YCcNijCM631QFCA6oYHyEXNK7iqa0ihpbVjIlv+ykDZj1sKUJExpscfC/nrX+Z5B8ZJRvfhI3oSAAAAAElFTkSuQmCC" },
			["ui_key_left"] = { 38, 33, "iVBORw0KGgoAAAANSUhEUgAAACYAAAAhCAYAAAC1ONkWAAAACXBIWXMAAAsTAAALEwEAmpwYAAABR0lEQVRYhc3Yv0rEQBAG8LVQ0Mo2EJLvy0xUYhnQ1sLON/ARRC2Vaw7sbHwHG0tLBSsbX0DstLW0VUGQyHL+uZM7Y/QuOwNf/2PZ3Zld58ZQZL5O6jGgXWehkmQpIuWC1OojaSprgVELBPSuH+UDyE4wlIgsk3L/HdWD6V4QFJCvkvIwDBUMlmX5BqmPo1BBYFmmm4C8/IRqHUbqFqmvdahWYYDu/wbEFmFTgB41QXHSsLIspwE5aYpiL+d+lZsn3xWRciQqiqI5QM/+iKr+G0BOi6KYGUClaToP6FUoFD8jnYG+B+h1eJT6fXrzvlKLAPQ2NIhfeXZxHM8aQ1U+fpZaCY3gMJjZFTO6x56c6VNp+h4zffOPqVdeknLYMAe1vdL0dGF9HrM9wZqe+U2/kky/K02/xOv+LkjZdqErsfjb01+T+B97A7RhRn6Rdny8AAAAAElFTkSuQmCC" },
			["ui_key_lmb"] = { 179, 171, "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" },
			["ui_key_mmb"] = { 13, 46, "iVBORw0KGgoAAAANSUhEUgAAAA0AAAAuCAYAAADz05PkAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAyElEQVRIie2WPQ7CMAyFPcEhOFclllYcoGH1kz3kdvxM7VUQ7EGu2hJEVRo2qliyoib++iwnUUzUm3NuC8iRWS6APgANNto3szpbp9hEZAdI2wdOOrM2FhcrtHNADHaKlhIWAC+XmgC9pkF6Jma5p0AWT4kqwTxDmChEWR5CUew/3OaToaqagbDCfSpz9TRXD/nshX+7uVgJxOnP5+3Xh1pdGiR113xYU7EsNW2895uxzfkGvrU5g9kfTNpyHopjI7OebH5UIKIn+wVdXpAXmk4AAAAASUVORK5CYII=" },
			["ui_key_right"] = { 38, 33, "iVBORw0KGgoAAAANSUhEUgAAACYAAAAhCAYAAAC1ONkWAAAACXBIWXMAAAsTAAALEwEAmpwYAAABRElEQVRYheWYPUoEQRCFW0ERI9NJtutVV4NMJIyhkZ7AI3gBBQNNBDHzAsZGxkYKRiZewMDEQFOzTQVhW8ZZdpl1QUZG+oENL20++ue9qnKun7UgYqdAuFTVHceyVHUbsDRVuBsM1ovcXE7EDtpgX3Cvqhpzgx19B7MkYm/exw06MDQaquoWI1gSCe/e6y4dGBq4D1XbowNDoxEQDhnB0vjHnpOCWX21F865xR83V9XN2o9E7LirALvtCjaGu6qqamkuUFmWy4Bd/2Zj9CARuymKYnXONcSTXFCYwj1479daYEB4yg2GBu6xla+1+eWGwkThZZKv+WFs9uSevfcrdGCApdoheE9MeN9YYP2VkdPHSlbnn81KIJzV6d9Ndt97VtJXF/+9HhvRVbDCWPMLaZc0pOsrJX8nHvcpZxfKOu35i/nYJ9KRRz/vA4kqAAAAAElFTkSuQmCC" },
			["ui_key_rmb"] = { 179, 171, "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" },
			["ui_key_up"] = { 33, 38, "iVBORw0KGgoAAAANSUhEUgAAACEAAAAmCAYAAABK4fLXAAAACXBIWXMAAAsTAAALEwEAmpwYAAABrUlEQVRYhe3Vv0vDQBQH8FNQKQ6Cg0W5Ju/de6ESUJCCuAgOOvkfODkLGZyki/Q/cHOVLm4dHUo3FzcXXRS6OjiIg1gU/MHRJkapNmkujUMePEJLuPvwvWufEAlKSllAdFb1U2RRluUoAL5F5A/91J9HClBKzQHwjQZ8NbUta3F+VIAZRLr8Dug2AF9J6c6mCpBSFgDovB8glMhFsbg8nQqgUqlMAPDZ3wA/EWox85RpwxginUQBhCCnQohxYwJEOooDCEGOTQFqwwBCd6SWEMB7yQBB7w8FUIp3EPnNEOLdtp3duAlsAdCLIYB/P16VcrYjAWyb1xDpySQg1M+IzvqAI1BLiPyQEqCXCD/aNq/0BTAzIdJdmoDQ0dwDlMsRBhKn3NQulcoLoYtIzdECAkizdxFpIxuA386m/jnWs0VwXQDwYZYIvX9wJADkAfDB702teItTa8B6nt430p/X8IMs4eDqVznCrzwJv/Ik/MqT8CtP4l8lATGnbTAdzSLIizlFPeMIIqrEQej3RRoFQI2IKTRSAehyXXcSkaoAfI3InR+bd7rfU1W/F2fdTxITRtgwNDegAAAAAElFTkSuQmCC" },
			["ui_legit_atmosphere"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA/ElEQVQ4jbXSr0pEQRgF8HsV0cXmBk2ymAxiMVgsRkF8ATeYRdi0a1owmgQfQww+g0lFs2AyiMEiIgYR5SezjjDsv3tVPPDBzJw5Z87MN1n2H8AoVtHCLjZQKStewrVePGC9SLyIZzyhgVlMYxO3+MBav7gtPMaTXrDQx7waTUKS8ZQ4iMIz7GFlSMJ63NvGyPdiwBHyEu8zgcuOgpNOEl9YLhInJmNJ6v0fGyRGp7gPg3cch8dMyBrmuqqW8JO4Ce3OcBhTXGAbWwYjcDM4j/N6MMhjG+/wink04w9Mqxn/RDB5w073nXJMlbx/dRAR+ntVUO1hzn8z+A0+AeR0wxPZZUbpAAAAAElFTkSuQmCC" },
			["ui_legit_bedalarm"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABCUlEQVQ4ja3RPUpDQRTF8YldLMRGrWwUVxBstBUrXYBCCskSRFyCWOkixEa7pLAStbYWwQ+0EbVRsFT4yeANDCF5IeCFCzPvnPOfmftSSimhhi3MpCGVPeGtlR+b/qoV+2ns4zI6r2dDa4W32Q1P4AVPGMcK3sN0F53rC6uo4wGvmMyAwzCsxck5/Iyl4oaNOOANU1iPzEEWv9EOY76qMlxAlkPbi307Z1M5PFzkK1cM8B7n5TBTj+E2D60CcIWbQeIYPnFSATjFR/b2ExfjjdsVgJ3wNPqJx/jBfAVgITxHvcJmkPP/3R3Sj+HdKAEdo1enBNQxN2LXBz21CzzDdXReDw78O2CU+gV6Avb7uACkWAAAAABJRU5ErkJggg==" },
			["ui_legit_bedbreakeffect"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAi0lEQVQ4jcWTvQ2AIBBG2cCBbB1AC4aycABdwIRBqJ3AVZ4hnkoM/nAWvuQrDsKDg2DM7wAl0AOFVjCy0mgFTgT2swCopQ6pNQLHgZP5mTRTuD/zQnDH+NgC0EZjW/y+CYegE8mbdCmBBhcLfOKoV0m2YDOePrSxCwYpqgxBJWuGUBQ5i08S3f+JWQBKfcv70wZIgAAAAABJRU5ErkJggg==" },
			["ui_legit_breadcrumbs"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABkElEQVQ4jW3TzYuPURQH8GuGmaRYeGs2zD+AhY1CKWUnUWPBgiWLWSgLSZRSbJQSGwurWaBsLGb+gCkaioXdWIhEkSyQl/HR+XXOdPs1p85z7z3fe77PebsNLXU9NuMBDmAWjxJbgxGsSi2fFp/VGMdT3MdX3MQnvMOGvFwEsR/tCfbgBS7hJE5gJ26lbQzXsQsbsaknbLiMsziN5/iSGs4t7SF3sYg72JfptrhwDtN56V9qyWTWI9I5gtu4gA84HtE0rMObdPiTBH/zvDujOIwZ3MsfHsQ8zgS4Bd+6CJZyH+kEvh0f01bET7A/atOyCwsJLHUEUczAp/L8Kwl+5/kajlY/L6axwLcZWWB7u7r06T2uIjZsy8qXRJEmEosIX3URRp1CbhTBSF58OBTFoW7i5oZq8D3notUfYj2f4I9cp9O+Fe+7LoVcqWFqXQQ78LNL41jao+99ZM+wNrHBJA42uZ7CS1zt5j0cqgs98QBfflUraJHGPJTEm4mHt4wPO9WLi7UiiBH+jNfdZFba7T8QD3LgtG/eiwAAAABJRU5ErkJggg==" },
			["ui_legit_bullettracers"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAuUlEQVQ4jaXRMWoCQRQG4GWF2MVEiFhsEY8i5ByWFpaeaFNZegar9AlLiggWHuSTwQEHyU7YyQ/LsgPf+2d5VVUYjPFYAh+wwiEMqQbCNc6u2Qxt3rvl3NuOGou7sxm6ZMAmh9/xcYe/IuziTcZ9uMUJr/HsBZ8Rf2Oea26LcAi2OKIZjEPwHJ4inKYPpwUluIm/t83hSbKq8J4l+Ac7jHIDlr/gaWwO26mz14/gDU/JdxgQtvM3/k8uyeFhF9WhQNwAAAAASUVORK5CYII=" },
			["ui_legit_cape"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABbElEQVQ4jW3Sv0sWYBAH8McyqEbJiOzXEs1NbtHS1BBBLQ1Ba2tUIkJLKCTkkEPQ0B/Q0FKRUUJDQYFEUyINYpFTCYKCiX7iebu3zof34OGeu/ve97m75wpKOn2hB/HUX3mBQ0383yk9kvsjqcrv0G+xtxdJScbu0LdS8q9EMtrgdhDsCn0EP7GMK9HKVfwIsmMNvrSvT+Ij9jXAWv4H3E9t9iS4gVmcTKA9OIXXuNm2UZrBnMAYJnAZD3EJ93AHx9tBlmQM4AvW8TyI1mN4b7CGBRzIJCWVU8urspG+bn/o7N/RRknGXAJu4X3E3jUEc72GeMZ/WcF8bGKNPcHX+N6unG0JplNwBp/wOGIPovdXCTOdCQ7iWwRWcTvuIwG6njaxLlOVuliHuwQV2JVxTMX9YhCcC/sR7iZsfahD8DkcL3Eem9jGcBCcDl+VC3gW95rXIaj7PhT/Wvd/EUvhq/GjUfJ3XAtfjXX24Q8LyGWNZHv8VwAAAABJRU5ErkJggg==" },
			["ui_legit_chinahat"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABHElEQVQ4jaXTPUoEQRAF4HbUQEH3AOsBNFNQUAzMDMTUO+gZjNRQDDQTPICgewADLyD+gJ5AzDcwU9f9pKEGm2UWlC14dFFd7/X01OuENArSQGEM45G3cBtoRW0iehoFqkDOt/DqN96w3dCXanJ96hROg9THdyDnOc4wXXJSQV7AfTR+oVd8QS9qOR4wX4ukSHbQLcj1iWX0C5FucFImHxfEj2jsDUHe+yyETrJAB+/FXfM6LMqezOnUV5jDOs7xgiNc4TpwiUM84wJrwUn17OvZzuAGKw0jWw1PzBaeqUoPTEa+FNPYi1o2zy4eYy9FvWpyYhVrO/+gEHqKvD3Q02jlVPhiMQTusDyw9yeBfWxiAwdNpw8TGOk1/hs/5oVRTIXykGkAAAAASUVORK5CYII=" },
			["ui_legit_cleankit"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA1klEQVQ4jb2SMQ4BURCGN6sUWYleRMMRSESiod2OxBm25ArOIFbjLA6g0nABlahIFJ8Mk3hedme38nezme+f+edtEPxTwAjYAglQKWruenULePBVUmSwAOpOPeFXaZHBHpg7dRU4KnwHhhY80MYDEHomY6BpwQ3g7Ky6MlfNmHzysr7zinEe1AGWmtnSDdgBM6Dmm0RyMM2cpadu0XdvkrVNKJk9+AL0ciER0NYJsdapM9mGgw+wUeCqtbyEZLZ/FscgFhhYO9/kYMXTDdOpebASBlGZvheUemBNiPA1vgAAAABJRU5ErkJggg==" },
			["ui_legit_clock"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABIElEQVQ4jX2TS06CQRCE/4Bxi+wEwxHAayh6BONBfFzAKxAIO3ysjHGNj2t4BONKXaGfKSikw98/lXQy3VNd090zUxQVAJpA19as4pUAHAMvwIwVZo71NyVuA2MnfALXwIXtBvjy3kjcTGBswj2w69itzOsW8GDOMCt7mVwL8Q9Z8GtBZNUO8Oqy5ydXCTjWdjtPcdo/6jNpqyQQWtNgG3L2XdJZhcA30FmLa7BCT07PznkiMPHeO3AU4peOd+XsuJyshS3gCvi1nTp+99+CADx7MK0igU4H3oATYM/caST0XZKuqJ6JmFcHHs09WN8cBZF2kqyTl8mDTF1PeWiCStRVaVgy9azbmCenTzkIHeqRJJ9pWip7EzTh8J0X007wBynB8fMa2Hw9AAAAAElFTkSuQmCC" },
			["ui_legit_compass"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABRklEQVQ4jXWTu0pDURREr4JgmaDxA2wEH6WP7/AFIiiJYqGFmCCClZWfEKN+ho2dBit7ezX6CYoakCVjBtzenDtw4OzH7DOZu5NlCQBlYAWo++heTvX+AzAGXAJd+qHcOVApIk8DHTffAFVg3qcG3Lr2rN7Uyx3gA1hPvtDrOwU+PeRPCXDh6UkyMA5cA8fAhntb0bCuZCeIQ8A+8Aa8AyPOt80pZXZYqObIM8BDMPEs1LacW1Jw6GA2NAwA9zZSBn4DE6EuY4WGgoaDudCw5pzIq8BVTt2C63UFy/EnAMPAY5AuJZO5AduuLUYT2y4eufgC7ACDCXPvgK9fEwVvmLALvAInUpIlAGy6txmTFS+Hpu6liIGsRXoCRvNFrbKGCPrO+lQyS0d3yRZEnip6QUpaBX8mqWv2vVwwqKQlAQ58dO8ZlsMPWsoygzQa9w0AAAAASUVORK5CYII=" },
			["ui_legit_coords"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABH0lEQVQ4jYXTvyuFURgH8HvJJq7FzzKIIimTSYYrf4dMBguyKCWj/AWMUuzMDDexWGSzScRktPDR0bl1HOfyraee9/vjed/3PO9bqRSAKoYxj3rsqyXvD2AAB3jzG4HbR3+rcB8e/Y8H9JYG7GTGZ6xiLfYptksDjjLTbKLNZdphacBeZupKtO5M2y0NWMhM64m2kWn1Vqu7y4xXsVLctlwplvyPxWI4AG24/CN8jfZKCejABMbxXggHbjJ6OvLwGG5CxeutwoDNqH37MNoMD+EVx2FdyaucJeHTwEUtrPQELxgMxEr8hKfRkzxVDfexagnfE71PWA7EIC7wGe/2gUY0T4WKfSNqTc95+PnSc+jECGaaoeycwrCgBU9nk/8CLWt47PpS31gAAAAASUVORK5CYII=" },
			["ui_legit_crosshair"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA4klEQVQ4jZWTTQ6CQAyFScRbiF5EXRuih8Ml/hxH1AsY3bkX5Qafqb6JMmEgNGkyafteO68zUdRiwNq8rSZowBC4y+M+wDGwByp+ZuctkHSB58BToIOA5oViJTALgScCv4CFrwGQiqxsnATYqcsHHGhiJGYbPxGL/eDFB+Ze7Kgpv8ICmZR2YmV/4BtwdSSqdeIaJusiMPCllcC7QhF1X+EksWvxSHs2S2uJes1SNXlTMtGKKkfirXGl3AMYhTrMRGJmaruHdFbMwNPQhP+TbLQqZ3bOg50DRCZs/8/kkXR+5zfKHL+x+s4ErQAAAABJRU5ErkJggg==" },
			["ui_legit_damageindicator"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABN0lEQVQ4jaWTvyuGURTHb7zFIosymMliEIpZ/gLFYDGQYlUGq3rfegeTxaQUZfVPyCYTowyiUH7kx/s+H536njpOUnLqdu6553s+99zO8xSg/GcVbfqAHeABqIATYCYIh4Fj4AN4AfaAAQf0qsCsLYDbGNAPXCuupDE7t4sL0NDBu5IuuAS6gYOQd8ib9nUDXIWEWUt+FRgPnUXz+LSkpO9vgC5gO0GzPRvgPnTgXTwBK0AP0EztR39hgEMFn4HsN+5rCmepQ9fuWnIEeEwCB8wBSynn/hYY8jkvhkKn26wnUvs+xkrwYsUdgmxK6CNaB6ZC3Aqdramm0zvIEBcuAPPh3e1YHD/l4gfAMvCqog3FZvaZzybtN4Ctmvy03m4FR8AdMJo0PwIifRCYBLb8x4k3/wb40/oCW82Ip+3t8P0AAAAASUVORK5CYII=" },
			["ui_legit_disguise"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAAA3UlEQVQ4jd3SO0oDQBAG4CWVILbmAjZ6BkHEQgyKjRcQTZtC8A6CvYIGsbKy8RRW4gMrb6AQhIAGEf1kzSwutmmMA8Pu/DPzz2M3IY2i6X8QXGAJy9jBPtpoVoHT2MQedrGCRZxn54OhfMT5GecjtrEV99pXYm8zwXEYzzjDCW6qhJJ0j0OcohdYNxOsh9HHbNV214/kpEbgMxXBRgYmcisBXGEBU7GPIp3A5nEZ2B0mS7VVvP+aM8sLXiu79q2VV2gESQvXGMTSjjAXeoAnvEXlPPZ3bvoTHymNN8EXt35CpyX1HDoAAAAASUVORK5CYII=" },
			["ui_legit_fflageditor"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAkElEQVQ4je3SsQkCURBF0cUGxC4MVMwFEysw+BWYGAtuDwoWIJgL24UViG4Jm9uBHAN/IPIVVxQTbzQMb24wvCz7BGjjhCV2cT5ihV4i38DodhFcqaQpscAEc+xR1BGk+At86QclhmihixkOieMzpilB8aBoHeTYxLL17wPhmeCVKoefC8ZRsH1X0MQag7q3F/doJIey0LjXAAAAAElFTkSuQmCC" },
			["ui_legit_fixguis"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAyElEQVQ4jZ3TPU5CQRiF4SkoDAVxHYbKgkAjG9AFGBupYBluwRoXYGECG4DG5LoNEnuFgo7wmMmdyE+Ee8e3mmTmPSdfZiaECtBAHwPcVp0/ANdYKFmhF+qibN6Xu7XlCG7sGIdc8OiQp6P9Hu7OBTwcBfyGJDmOdX9KbqHwNy9JjlzlyvtM/iuv8YxmjlzER4QOLk41f5yRW1VX9oovzLDNkkMZ8IlhWs+z5CR94x0jLNM49eQU8JZaN5hmySkgfpw2LrPEEMIPM3mqIRu+JWMAAAAASUVORK5CYII=" },
			["ui_legit_fov"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAy0lEQVQ4jc2SMQrCQBREt9DCQCLREyiIIB7EYBMIegDxWnoYsRXRylrFSjv7JwsjWdZEMY0ObDP/z/ydv2vM3wGoA3NgDdx1VsAMqH0Sd4Et5dgAnTLxELio8QhkQKiTAgfVzsDAF/eBmyNuFQyIVbO4Ar1nIQD2zjUz8WNNOwGJuInTtwMallx6OUM1W+ETR3GR17v41qBZZBB4EVI1JzKxuUfipi8RCpZotx0bD0DbuVW+xDfPOFHmSJNPpc9ocpPqH8kxqf6Vf4IHyNPveS5l0rkAAAAASUVORK5CYII=" },
			["ui_legit_fps"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAYElEQVQ4jdWSsQ3AIAwEWYTskezBUOxBGg/FHqkuIqH42kDBSW5e9jX+ELYDqPw8wOkRKGmdADiAAhiQPYKkm2sFQOwHbaJHcEtYPAKT0PYUZAm/nwNXr2ujimCsytN5AfIGl5I/4QflAAAAAElFTkSuQmCC" },
			["ui_legit_fpsboost"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAsUlEQVQ4jZXSMWpCQRSF4ScWirWLCIpb0AWkVUgnVi7BztLUllZWlm4gvSuwdA+pQiCCfvJwIDrIvDc/THf/w2HuLYoK8IZvd3pV80+gi1OQj0UOaOPgn2WO3MDuQc6rj1Uk16+PWSTXr48R/lTzi2FqXSnOeE+tK8UFH6+qDzCJ3iaSr5jnfOY6CljUlkuiI/osckATP0HeloeVG9AP8r4My5JDwBRfaGXLIWCMTp3ZG8ETctcqJQ4OAAAAAElFTkSuQmCC" },
			["ui_legit_fpsunlocker"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAm0lEQVQ4jaWSMQqDQBBF13Sp7IznCLmk5CaKlUcwbXDT5QBinypdngi/MOquy/pgYJk/84dh1pgFQA40rJlyl2X9H0AKvNXwAWqg0htpqc/grsInkM3yGdBJK3wGg4quG9pNWu9qPqvg6xnwAFqXmMjgZ2JBxDaXs5OVe+GcHkqoQQfYWAMLnBT2qMErdgV7ZAUvrjMGx+6/CGUE9oMMiEufzu0AAAAASUVORK5CYII=" },
			["ui_legit_hideshield"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABCklEQVQ4jZXUvy4EURTH8dkVUVoh2UQjRK/TiWYlEpV4gUWn0ShEpfEIQkcn9CQ6L6HSiAeQKCQSiY9cznJzM3bXr5tzfvOd8+feqdDGFppVISxhHWNlLjd1feusB0EL5371jGMs1gGa8fIPBNfxnCCbuMNHxO6xi0Y/yDI6xYdmcYin8M3kyQa2cVO2U1PxfnjmSnrSXtnOsICFCO7UzeQ/FRxkLZ1G7AIjgwCjeMVlv+38CUiK1b1gfMCK07DfMNXzfQlrYTwq4nWQydxTZX3f4h2rRa7vYKvMOI3HmMdGFu/E4RoKMo+HOLon2Z1IMxq6kglchTEpQVo17XRrARlopbwTGST9Atqf6IQxkbFOtg4AAAAASUVORK5CYII=" },
			["ui_legit_hitcolor"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA1klEQVQ4jZ2TOwrCQBCGI1gIdoKtfe6QyhDIBawFvYPewHsoCCLBO1imELyBbbAQQSSFj08GVlziZBP9YWCeH7sM43kOAW0xV0+pgAawAjbi/wOY8tHk1+EIuFsA8aO6wx0g41tHoFsHsKBc86rhmGrFLsCuBmCvbgUIgSewNvZwQEINkABnKz44AIkGyMy6WiYeA7cSQKYBclMcWbkeMFMAuQZITfECDIGmyQ8UQKoBAuBqNZ2ArQV+S3qCsjX6wNK8oijJSc1XhwsguUT5f9+Y+OpFvgALg/n9UbfYfAAAAABJRU5ErkJggg==" },
			["ui_legit_hitfix"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABWElEQVQ4jXWTTU4CURCEZy0bMODe4E63/uwEjyC6MmBQLyDEqxCBwyjxBoh7JVGX4kol0c/UUBkew9BJJ/26u+pV95uJogwDCsAp0LIrLmT1LhiwAfSBKcumXBcorQLvAGM33wFNYN9+Ady79qLerJvHwBdwlholkQ7UgW+TzJUAPbPHYOAIGAXyFVddazh3G94ylewA/At8eGaRT5yruGdgTD7yhmVNF58M3gRy9rJJHt1zaUxNhxsfdq3mT/IMfAfegDWrUW3di5W1RdD2YS8g6Bok8Kvjvmt54MCYlghOUiOMLLdsoHwL+ASG7rky5jhc4sDFqhc28QJ7Bit36J4H4CdeosySZXWfK1qYc5I9DMDnzndicDRLlvxx6CNpBHnNO7tlDlbPM1BMCFzUpywSmd5ZT6VlyRVLtkzg7QVwSomeMOtn0sydpZtXEEl6Dbi2K05GCe0fTomc4FbgbswAAAAASUVORK5CYII=" },
			["ui_legit_hitsound"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAx0lEQVQ4jc3SMU4CQRTG8SXakZjYiZUeQBMPQ024AEYPYpQLSLyBttDR0thDQaKHoOFnXjKrkxXZXQvj10zmm/n+k/fmFcW/FQ7wUPE6GKJXF+7iBSr+MTZ4xdFP4VMsIlwCspdPMMAWk13hS6zLcAYoX57jMMIJchWHfXuUwW+SdY2zBLhvA4gy3jBN+yVmbQHvGWDVFnCbrBHOUwl31SZeNGzi02cTf/GNsYYev4WLL0gM0nNeQvLrBym7HKM8rnjNRvlP9QHD/7reVnxNMwAAAABJRU5ErkJggg==" },
			["ui_legit_interface"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAjElEQVQ4jc2TywmAMBBEhTSiFmAsQwuwII1tmALSozwJ7GFZEkH04MBAyAwP8tmm+UJAD0QgKQfAiXeT5W6nAZGyJnFJhwakSmkRl5T+BQiFwgkMgJe11aoBTi5rUfYq9ybLXWcB8w1gNNlsAaFyBH9zhO1fr5DeAl5/5S5vmIFZ1TBtJsvd9sG81nUBDYzGsLzdmHIAAAAASUVORK5CYII=" },
			["ui_legit_keybinds"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAaUlEQVQ4jcWS0QnAMAhEHSRrOVYmcZAM0kFef6S1fkRIAzk4uEvwUFHkOIAG6CKbuFiFxoALMGAkb67xv+g1BpiP9PH+Zk9B9rwFw3VPXkNXPXnduoNtAVpwHiD13ZQdWMH9O2i/Tvk4brpXmLPBKgMUAAAAAElFTkSuQmCC" },
			["ui_legit_keystrokes"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAzklEQVQ4ja2TQQrCMBBFQ6mudGXrAQTPoDdwo4JCTtOtnkLxIHoRjyCia93ok4RfqNqWtvphID/585nMJMYYY4AYmAO2YjhtbJTcB67Ux8WbADOaY2pUUlPYvxoctU4ygiSHW2m/DO5AFwiBs5oU5vAOcCu6wkKT2QIbP6YPDizLerCTaKJoKzzX2a7M4AQEQEuRPpyUB9IUGjiMMqUfgH2Gj3mHzTNYSTwAHsATGGpvXcWAGvAGPz9l9xPdjOvC5URpcyJVUvU7O23P5b4A4NJ2JsmwUh4AAAAASUVORK5CYII=" },
			["ui_legit_killeffect"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA5ElEQVQ4jZWRzwoBURSHJ2LlLbBjKXkIKQ+gKC8wT8KGrbKTsJQnwCPIzsLIbFhKfRqdy3Exf766NX33nN+9c67j/ADIATWgLiv4zv2q/QAoAjPgxjeBmwKFf81V4Eo0F6BiN2eBPfHZARkd0CQ5DR3QVxtrYAB4yh3FbZTr6YCFak6pgd5l5cWlgK3UznXASuTAmo0PnC03lNqlljORnnkmoKuu21G3Oomb6IC2Kr7LyTa+7BlaOiANjBO8wMjM6gOgHKO55ITBm0Pwn7KC7yehzVbAa0gSEjvAnOoq5xofGZCUB1udWxQvWJ5xAAAAAElFTkSuQmCC" },
			["ui_legit_killsound"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAy0lEQVQ4jbXQMUpDQRSF4WCXBWiXxuAKHjZJG9yD2YaIS5DsQ2y0TJEqaGprERIlKU1jIK3wyeAVHvLeJA/0wIHLnDv/nTut1n8IRxjhMZzqzr6XB1j71jyctMXZPpPXWKFXOi+wxDsOc4BRTOtVZP3IrnOAh/TkTL7ANAd4SZ+WyWd4rgsPsMFdBnCPj9RbFZ7GjhcZwGX0FFXhLT7RzQBOoufmdzAM8iuudvgtes/LgLHmGpcBbRw3dLtu1R/gBE/hVNdf+HNAE30BoBKBM6wOceIAAAAASUVORK5CYII=" },
			["ui_legit_memory"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAeUlEQVQ4jc2S3QmAMBCDO8gtonvcUBW6SN1CH9zCPcSHSCVCOXyotaAfBHIQ0h/Ouc8BIAC0UuJoatHmBYHzUjirLVD+y1g8o3FBePuEp2iTAmHJTiU/MzBQiekmJ/lGntDH64TshtHm7EqvSfQewAagA9DTe5v7BwdAMYbjQDgP7AAAAABJRU5ErkJggg==" },
			["ui_legit_mode_icon"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA3klEQVQ4ja2SQQrCMBBFB91Zb1BQD1EQV8VlxI2VnkjvYdc9gDdR3HkAD2BB4UnoFEKb2IJ+CIT8yc9M/hcREWAKbIBcl91H4gBYAFmHp758o4trUwSsgcrLU6uFYFTgFOSpWwohV4EyyPMHAfPrCJF+SBsXYKICKfAM8aIixrHReGycOzZ2+EEAxsDSR6x1zlKX3aeeugQ4iidhlecP7Mwzp24EnIEHELsC2RcXMm070csN7sDOplj6cgCsgIO+3OAFFINzoJ3G+vIb2Loj9OagNW7hc6E3B07d3j37AMQ/yobpuNg0AAAAAElFTkSuQmCC" },
			["ui_legit_ping"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA8UlEQVQ4ja3QvS5EURTF8UuiHIl2Wo3KSKbkASgoBBH9TCaUIp5iakoRHa9B7eMFmMrXK/CTwxbHxL3mhpXs5GSftf77nF0U/ymMYwmHuMYjHnCFAywmT1l4BTe+6zUqVwIv58EGjjLDJbYxjYmodN6J8KdSppEA/Wg8YxNjv3xxK7xJ/dRsB6QZpkns4SL+f49z7Ka78DQj0x6esIGnih2kpa6XPa+XhU4xn+1gAWcZqPcToIsBVit2sBaebpnnXZjBCe5wi+PUK0aVjynDGtQBdLCPqah07owMKL5Ac2jVDka4hZeo+pAhwOxfXlE5/Q3qI6ycV5lYpAAAAABJRU5ErkJggg==" },
			["ui_legit_potionstatus"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABNUlEQVQ4jY3TzSu2QRTH8ctrPVvFjo2NHRtZWyiRDSsWZGehJ+WPsPUXKBsLWbCWPSuh9NSTbBV5La83H01marqbG6emMzPXOd9zZuZ3VajiaI5+ADVf9hFHsEf01sVWKTnf7MYR3nCIY7xjH10xpqkEqNAS/ThO47wN5xipr14CNGeA42zvP0Z/A2iNPgSfZF2dZR2kmIZ3MIh/2Mu+HcQjDXx3iRWm8YQVdGT7nVjFCyYbddCPe0xlraZKyc/hDn0lwDbW6l4jJbfjT1xvYaMEuMQMxrCMWfRk756g87gqAV7xkCkw2C3WsYi/2IzHrJUA1zGpFmFJzrkl8EUJsBM/BgnnCWEdgMGHFwpWvIPhWDXoPgSnajko+GcMNdLBUqHtvPVgCz8pcSKq8CZLCvPd0g/1CVWdWpJB507XAAAAAElFTkSuQmCC" },
			["ui_legit_reachdisplay"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAoElEQVQ4jd2SvQ2DMBBGXTIEBWNAwxAUrEKZ1CwSiUWYB4mO4qGPxNHJDsJxySed5Pt5J5/Pzt1LQJNdAzTAktBgBdowWAvmrenC+NTWHi4N/I/ElL7JkNHgEY4xKJrwBjHsBTzdhaIaoEhZ38nWCh06YDOJChh/AKNyxt/EOqC3s4e+iUt95HvA7Hk++Q+SctY/GujKr4QPFJqY70jZ2gGyx4z2+opo7wAAAABJRU5ErkJggg==" },
			["ui_legit_songbeats"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAy0lEQVQ4jbXSTUoDQRDF8SG4c/QiHkDQLL3CgCuvIZpNFll4iJzAK2Qb8CMX8ADiRnCtEPiFwkxo2p4wE/CtGt6rf3dVdVUdIJzgbEjBMa4wxQI/eOxT8IDltiBXGYBXrAsFvQH79I23oYDPCOMGp2j6AmY4xyjz+wGq7gEfBsAEH/j6A/D7MSIwLwFwXZjNU2seYZW7GWAHTvTcmuPSvjLAfSFy15qXBfM9A0SLL+ntqNMWUjN0Wxhi5OKyizjnZr19ZvTadK3wX7QBtJ7sKT46C7UAAAAASUVORK5CYII=" },
			["ui_legit_soundchanger"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAApklEQVQ4ja3TPQ4BURiF4UlEoWQLNDQmsRAa+2AjROxCyyYkCtFTiBK17pHhaiYMM+N0N+c7b3K/nyjKEGK0smo+CjXccIiKCHVPXfOEqphiUBQQh9A6DcAKO1SyAL0Q2rwBXMO7ng51cMH4VwDmOKGRGMNgLHIAEj9R7y+ANs4Y5QDMcHx8oXQTc4xxie23MVYxQb/QIqVgpQGvY9oXAgRIF82smjvU3L2nz3Db6wAAAABJRU5ErkJggg==" },
			["ui_legit_speedmeter"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABAklEQVQ4jdWSPU5CQRSFX6xQE1sXIAsQjcRnS0/BBjCsACsLIqyAn0BoBVaj6AZsaNGKikRjMJ+5ch5cXwaoOckk756feffOTBQFANwADWCoZd9xyPsPwAXwwmaMzbMpXAK+ZJwCTaCs1QLepX2aNx2+cuEukAn84BDoyWPeSy++SugF21v7MkA/GSchY9f20ZbwCXBnHnkNeRMeVLR2hJ+Aguq2MrVI12S43RGeAAfiKsoMrBipKG8JG+4dn2zwaEU9NAJwDsylfQOnTuv4Ea5Dh6i7T/Dm+GPgY3WIBvf66n/EkisCP8DCn4/r+Dn9hGdAdUUu+SxwluKq8uY8v8f4BfkXwkitKJCYAAAAAElFTkSuQmCC" },
			["ui_legit_switch"] = { 29, 16, "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAQCAYAAADqDXTRAAAACXBIWXMAAAsTAAALEwEAmpwYAAABd0lEQVQ4jeXUv0tWYRQH8PeVfiD9WhJdHLQh6BWHAv0LXBskt6g1wclFgoamWgxxaPEPaAoJhRaXnIOKUoMca4psiUjU+sSD58bTy72X9w1p8cDh3uf7nHO+93yfc59G49gb7mKtC19Cs0w49GMF13PwDr7gQoZ90r1dLCEcwFbs76R1sTEf4FAW/KFLwgOcayPsywgLe1ZHegVTHfhNLGMTr/A4yRk1buAXFqP+Hr7XkZ7BcIWfipjzeF/S9eeiVsg7FPjinyOoIH1dI+WTiFmI9UuMo4XVwJ5ntQrS+Vz7fyVNkiYbyfLO4gd2M0X+JsUbfAxwG7MdyHsyYoq8w4k8xJr4ip9J/irSt21dTAfeqhmewYh5GjnpHz0R2Fxg7yrlxTXsB/gCPYGnrqtsNWIuh5Ti+S3e08ROtF0OqfP7+Znei8vhUoYth0xl/jCLu13yUY9KLolR9DaOwjBWQnrrSIp3QLqB9f9FehUPcDomdwaTdTm/AXtgseQIztosAAAAAElFTkSuQmCC" },
			["ui_legit_timechanger"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAABL0lEQVQ4jZ3SzyvmURgF8JdYjFia9KaRDbNQU7KTWMyMIrLRy2ZsTGqWdsrK3h+gbCxJTRYTllKyEymRhbCZ1GxslB8ffXmavm7vmzh1F/c855x7n3ufQuGNQPdbPf+Bj1gvvAf4gDXP+FVJVIsxLOI3FlDCJE69xDp68uYvOMEttrGCHdzhEBO4CPMGinlzG/5hC62xspBi1HbxF6M4Q3169U3sZ33Gvj9OeroiGnCMVfxMzS14wHCOexEQ3Hi005wGjIS4rkzA9xzXGNy3NKCEe9TkuE+4xhUGcm1kGEoDOqPQlfCf412y9r6iN3RtaUBVfN9yheGZRhP+YC/VFEI4GG3MoTqp1WA+HrCvbEAIp2KIDjCDH5jFEW6yfUVzLqQDS7iMsPMY6/ZXze/FI6sHu47sHI4mAAAAAElFTkSuQmCC" },
			["ui_legit_uicleanup"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAyUlEQVQ4jZ2RsQ0CMQxFwzEFRwoGYASWgAm4CmjYhY6OkgXo6CgRG1CwxxU8hLB1CXEUDkuWom//7/jbuUIAI6ABqlJvEoAH7nzi0EuEjtwC514ixOQ5MAD2InIEhj+TXYeXRYh3Xhv1StZI1yGe3MrbZ0TUk0bBcUBeSJoi4onWagUvSs40+hzmgAnwBHbGd0PCxvwVsJJ9tpmrqAimL0BtnS2oqx/vWFpD3NcFQh9CM6cmOSNyk9TJjwDTvAIzS+RkNFuZCvwTL+Js5zIkQo+kAAAAAElFTkSuQmCC" },
			["ui_legit_viewmodel"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABPUlEQVQ4jY2TvUoDURCF1yha5gF8ARsLW8XKxMpnULGy0UKw0DL+FEIKUSx8Ax8gpLGx8AHEPxAUFSQRFCMB8Sfmk8Fzw82whB0Yzuzs2bMzc+cmQBJ5X4RnwImeBx2v44mCnHAUOAZmgDpwCywAN8CI43YJDAnn+LcN4B64BPaUK4jTnyYwIJwVuQQ8AudAWbmpXgJLwCowL/Im8ABcA/tZKniRr4m8rRas90PlitFAc17gA6gB6yJvqYIrYDdLBQ3gFTgQuQK8AU86lbiCFWDaCzRFskq8/QgngEXFd16grhdt4a9i85ZyZbWJBt4l8O4E0uxTeBodexIEahkE2hKZTBvikUihXG/fwh1/EkFgXMOyvwQMs/hSfAHk3aXrCJgvu3JjtJ0Y63WZQtKWpQo8qx1bJJv+cNrHlvsDWqd4z1sqI+IAAAAASUVORK5CYII=" },
			["ui_legit_wineffect"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABOklEQVQ4jZ2STytGURDGz70iC19AvoAoGx/ARr6B8gUoS2WDjSzUu7ez8SdsKMVGUgorWcjGiqxsKJb+/jSvZ96mcy/K1NwzZ+Z5nnvOnElAAST5Id/2TtU8dxDwhX12gBvgFnjhb3sN+C0T+ABWgHHgWiDL5eY5w0wAG8BzktK0jmRJs7caAc9tCjsLXFmwDJwrOfNLD1xgTthLYMmCARFGgd4f7v0Z4j5gTIL93s0pFXeBpxqSxw/AtvaTxk1AKZER4Bi4U8NiI31vtSNgWJyy9Z5hHtqA1Yxotqaa45s/TmEoynAaWxfCCRazmscpCri3ax0MAkNZreUpS/g1uoH5INAAejJMRaDQ2gnsi2hj6++/B3TlIjnZ/KRmmEzI7Czcv8nJBTo0qhfAqQj3wKONLbAuTEXg3/4FLWd82c+h1EwAAAAASUVORK5CYII=" },
			["ui_min"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAuUlEQVQ4jZWTUQrCMAyGc4M9bXiXnUJkl1C8TkEvMNxx9MGj7PGTYDpDGTb9YWxkzdf0byJSETACN6BzsQG46z8JAGa+Orrkl8VSBLDY4qlI1nffAjgDT/t+A4dqcgFY3c6DRMUPkCEXO87JGxsxcU9Jgtf4sEr8o7GxviCwQ/pT4hwBdGbIZAZlt1VLFZBVNMnaBAD6okmuYYAl+/bUSvQ4YUA2ceswHZwWE/UadTS39jRjdYSr1/gBLvikXDEWHDQAAAAASUVORK5CYII=" },
			["ui_newhide"] = { 24, 20, "iVBORw0KGgoAAAANSUhEUgAAABgAAAAUCAYAAACXtf2DAAAACXBIWXMAAAsTAAALEwEAmpwYAAABWElEQVQ4ja3VsUubQRjHcSmIJUEh4BJrFxdxdpEsrVRK/4L+AVkKLi6Ks1uW4uBcQbBLWxx1CA5CKaRDaYdCqR3UQVBQFBct6qecvGmPNK95E97vesd977m753d9qPrHOvr78gQVXEaSTRTyljzFeSRpYDhvySSOIsl3PI7G51HHFtawhBcodiMZw69IsofxZGwIn/zPBd4052WRPMNZtMAJpjpIAr/xGgNpCz9ADTcpu3yeQRL4jEetiz/EB/dzhZcZJT9Rjnf+Tjau8Sqj5Nvdc8ey7qklkiJ27pm3GiYt6o2VpPo0Sah2rnlMsymX24m3IVraHNcpZlovehqHuqeOwaiSXUykPdURbPQgaYRoSSopZWm2J9jGbReSEC2jWZq5NToW8B4/cIBjfEn6JuTRfrtoyQ2U8bVdtOQpKeFjJPkbLXlKCsln1SR8YpW8JaEnwrfbpPoH7pMmPsnJH80AAAAASUVORK5CYII=" },
			["ui_noti_alert"] = { 126, 116, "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" },
			["ui_noti_info"] = { 120, 120, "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" },
			["ui_noti_warning"] = { 120, 124, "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" },
			["ui_notification"] = { 15, 15, "iVBORw0KGgoAAAANSUhEUgAAAA8AAAAPCAYAAAA71pVKAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAj0lEQVQoka3RMQrCUBCE4XcAsXjkZSazaVVyAL2RnkE9muAFxGNobRF7JYRAChXf6g9bfkyxIfyzGOO0LG0P2Jm0O2mPdxfGAfWK1PUT4CssaQHo9i3kGJM65kAOmGSTCzngqrKNGwO2+2V57cZFYTM37iLt4MaS5u4/9+v1EtDFhbtSShPAtoBOpLVZOKcnMMXNX7M4AUYAAAAASUVORK5CYII=" },
			["ui_npcs"] = { 12, 16, "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAQCAYAAAAiYZ4HAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA20lEQVQokY3RzSrEURzG8b/xspbF2Ch7t2ChkZRmY8mKko1ScgfmQhTCDSh2JCvJHZgllhYWFupj4Zz8HGc0T51OPc/z7XdemqYiLKNdy/4II3jAYjOMsORbB8MCxwnoo5W82UHlFt78aD/5RxirAXN+6wNbeEG3LG9izWAdxnIb7+j9A/QjsJ3M57Rf46YCzWTgpAgW0KkA8xl4DOZtmHxXAKs5eArmTgB2y8k5iOddCUA3+J+YzsFeCE4xldZ58M/iK03gonLJrHtMlh83inVc4jWtK2xgPPe+AMpTyhCPJxdhAAAAAElFTkSuQmCC" },
			["ui_overlaydots"] = { 2, 12, "iVBORw0KGgoAAAANSUhEUgAAAAIAAAAMCAYAAABIvGxUAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAQElEQVQImVXMsQmAQBAEwAs09vuvRR478DFWWxnZQMGDhQl2r7ChFy6cQcNS32FOggMjGNiDKfmVM2/B/T7sWB/Hl0XCwBU0jwAAAABJRU5ErkJggg==" },
			["ui_overlays"] = { 24, 24, "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAYAAADgdz34AAAACXBIWXMAAAsTAAALEwEAmpwYAAAAYklEQVRIie2UQQqAMAwE8zyL//9A4z+mCIJQxD0k9KCZYzYwsKQ1+wTADhzcONCycrsGMz0rPxceycpLYFWRrbgiF+8gLGiTpANbmkBRAkn4s1OoIwgLJCsE/tphFNmh/ZkBr25YqvWGmjUAAAAASUVORK5CYII=" },
			["ui_overlayslarge"] = { 14, 12, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAMCAYAAABSgIzaAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAc0lEQVQokc2SsQ2AMAwEU7BCRoANyFLsAGxFmR7EKjAAxaEXLoKEUEjFSS5s+VzYdq4UIAA7FwtQAQNwWPRWW61HvUFixx0PxCSPVkvp/iNOST59ERtgtKizxYfN+1JR59CpxAa0WeLbA2iKmDW9+JtyOAHUL6N4UdEExAAAAABJRU5ErkJggg==" },
			["ui_pin"] = { 14, 14, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAYAAAAfSC3RAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAnUlEQVQokb3RMQ4BQRQGYBTOQMI9tEqFTpzAHSSOoRGFPYGtHMBB6MQdqD6ZZLA2u7Nb+ZNpZubLvPem00kEMzywRzd1twxz32xbYfSQFWAzDofYqc5v2VhgHdexBn1eLsIxrtrlWS6xCWdxYPOq/qY16BAGlhrKOf7drYDyWhThCndMMMIlwk0KDXDCsLD3xkkYeutX7Ae8rIV/ywtwflR+AVPcXQAAAABJRU5ErkJggg==" },
			["ui_players"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABRElEQVQ4jaWTvyvGcRDHP8+PxWTxDxhsKFkkUQxSVtRTRpkMikH5I8wGxSKDiUGxSTHIyCKyGEQ9Mvj1fF863tdzfVJPcvXp7j5397679/fzTUD6z0nZRVnH7Kp0N3DCj9wDs7ov5QClANImuwO4UXGDpowrXsmLh4Ej4ArYBQaA/QDwIXsrApTl9AF1JXxKXwJDwIP8N+ntCFCVs6bgq7qZNlkGNmX7BFO/AWwo+J51WwWWZN8B817sJFZ0UQu7FmGVUWBd/gWwCHQ64Skwb3oFeFHyEzANLITxHbiuWIrF7cAMcKrkPWACGAPOAojzYBwN+gQjwK0CRaaPgV7gIKzo/OxYcQ/wGDo0wv5O6Ll1U14RAK4NwL5pZD8Xv7cv4WT6Gt8ARlYcORd/VIdAPzAHTOrVdhnAcwsAX8mIbPk3/vl8AaZrhJ/9KVjVAAAAAElFTkSuQmCC" },
			["ui_profiles"] = { 17, 10, "iVBORw0KGgoAAAANSUhEUgAAABEAAAAKCAYAAABSfLWiAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAMklEQVQokWP4////0f+UgcMM/6kAGKhlyGEKzTjEMHjAf+Ji5zAhQ4gCdDGEmNjBGwMAdV6sgpSOzswAAAAASUVORK5CYII=" },
			["ui_rainbow_1"] = { 12, 12, "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAPElEQVQoke3LsRGAIBAAQaAXDWwfK7AiHQpYZ5zP/YyEi/dKWc0ONQs3dDwZvGOIMsMZ9sLxhxvuGD78AgMZOWz/9AovAAAAAElFTkSuQmCC" },
			["ui_rainbow_2"] = { 12, 12, "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAVElEQVQoke3PwQmAMBAF0RxMXxajacFKrMSiBGsQnggRAmpMAc55/jIbws8z6NAjtcgDVpkveb5EbFhq8pjFHRNiTY5FxtTSfT54ZbxfLgYpD27NB5E/ZVQQqDLoAAAAAElFTkSuQmCC" },
			["ui_rainbow_3"] = { 12, 12, "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAcklEQVQokc3QsQ3CMBQE0IgwAgVii/QegSpM5U3IBtkiU9BTUBI9ZMmWIiTjlFz97uvsrvuroG+BA0ZMeGD9hQcsvlLDV7yyeSIi4FK7XPCMU2tzmZHwsfXI22ZG/fKmcM+F2MS5kL4uJezBPd65cK65D7+MmqQln+r5AAAAAElFTkSuQmCC" },
			["ui_rainbow_4"] = { 12, 12, "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAh0lEQVQokY3QMQrCQBRF0ckydAEBwUZckF0WYSVkN6YP2OtWdAsWJkdGphiCjvPaf+/n8UIoBBscccMd0y+wxRmzRb7BBzzTfcKIDnusl/Ape3bBttQ3fpZq9GhKcJvV6EtDfIIhq9GEiulmvIqdMyHuHDP+hZNwTUJXKzySsKsVYveYVQ3/BguKxUlBKGz4AAAAAElFTkSuQmCC" },
			["ui_range"] = { 9, 16, "iVBORw0KGgoAAAANSUhEUgAAAAkAAAAQCAYAAADESFVDAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAcUlEQVQokaXSsQkCQRCG0eMizQ7MrcEOzK4HKzG1AsFCrgYzK9ASvFQwM/HJYL6/4Is/2GFmO5zQdy2+JixTVC5YpajcsE5RmbFJUXliTFF5YZei8sbhl2j/13MPbFuD39MKrmmZZwzpwIvWgY/pq3wAgL1PE+42SJMAAAAASUVORK5CYII=" },
			["ui_rangeindicator"] = { 12, 6, "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAGCAYAAAD37n+BAAAACXBIWXMAAAsTAAALEwEAmpwYAAAATklEQVQYlZXOwQmAMABD0U4kgkN40iGkOEf3FHEGwfsTwYKUHmxu+eFDQniDDkvuH75iKOGIE6kiJFyYM9j8z9Eq7C2XpnLoEStCfLbcb1NypB83QJW6AAAAAElFTkSuQmCC" },
			["ui_render"] = { 15, 14, "iVBORw0KGgoAAAANSUhEUgAAAA8AAAAOCAYAAADwikbvAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABMElEQVQokXXSu0peURAF4F9/L4V4qQXBUlALkSCmFQI2QQvRNxCsfAGLNAEfwcZOsbdQ1CpvoJ1FKk2VBFvvn8zvbN0cdGCf2WftvdZZM2daaKE78zA2cY4rfE+8J/MaRnPfVRPncOk1/mKmIdzCKb7lvl3AWfzzHquJ92YeSiziAGPo7yjgl/e4QF/Yqog/cFPdOcRCHC4ncJd5p9hq2J7EA37Wto8a5LfDqtbiYh9fi2g8/icpVCN2P2hUIc9jpOA1+Snzbww2SLVIV8FbWXwhF4Gt6v+200V39f725aUkPOK5Etr45Ou9GC/kODxL0n2jhBOsYBpTWMwGB9Yhx5rAdSUQzSsNLK5iRex9NJ6hHjMdUdsvEdh2VXOHXAsMYB3H+IPbnLgYnC/V3U4fXgDYy8gjNof9OgAAAABJRU5ErkJggg==" },
			["ui_search"] = { 14, 14, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAYAAAAfSC3RAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA40lEQVQokY3SMUpDQRSF4RcEY2ERENFONyBZQCAriBYp3INiGd2BtamyAW2ClSAILsFS12GXyiCfXLjCQOY9Pc0wc+9/5s5hmqYQTnCLR9zjCoOmTdjCHN829YlJG3iXTe84xT6OMMMKXxg3lfHipg/sVkxHWGe9VxbiTaGzjqc8ZM+wPIwgQnsd4EX2nNfcjjvAm42pMvLQrAXq4S1zOCwLg4w80htVoEUaL2uuk4x8naNf4jpv+tUr+jV4nJGXivGWeMl9rDttQQwjvfwIB3m2jac/4RbDPp4Tnv8bLOD4ntMf3TNygh8RkXgAAAAASUVORK5CYII=" },
			["ui_settingdots"] = { 3, 16, "iVBORw0KGgoAAAANSUhEUgAAAAMAAAAQCAYAAADTasWKAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAT0lEQVQImZXPuwmAQACD4VtE19PaxwqKTuhrCcX+k8OzstE04YcQkoARJ4aAw609Qo0VVfgo5CijR1hS2xxhTjA9sQLZj+oWG5rX0D5d6C6cFW2gkDyj+AAAAABJRU5ErkJggg==" },
			["ui_settings"] = { 14, 14, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAYAAAAfSC3RAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAt0lEQVQokaWSwQ3CMAxFMwMqExGWoNzYBgHTlDMq69AL5d6HXGzhJubEl6JW9n+xYzmlQMCWr3Lk8eYD0Or/xYEnjbXiiaBJjQO1Bv1OC1hv83oCnZ6xyO3Kqg9N3ICVizdAb5U9kIGzJkYPFfDL3jwPrGijSz8EXL3xLzAXrTYBtK5aDYbTe5gPdK+Go8l90bLcLq3JsUqmeUkM9Atglb0stlwAB9vKyTtMR43VKxcMQwZm2kSeN+06zwYhqytoAAAAAElFTkSuQmCC" },
			["ui_spotify"] = { 14, 14, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAYAAAAfSC3RAAAACXBIWXMAAAsTAAALEwEAmpwYAAABD0lEQVQokYXSzSpFURgG4J3MlIGQO5DLUMqM6ChlwMhIbsDoIJmZuAJcgIGRzBST42cgMxdACgeZ4NHiW1pOR+etr3bfXu/a78+uqgIYxDou8BJzjrX0rjxbkmbQ9D+aqLUjfeqMz19yyEu3vaOBLSxjEfPYwH6h5gkDVXhKmG3rIYAeLOAeq2lxGcQ6VnCEK9xEMHtYQh968Zb2VUsg1yF1DpOYikQbQTjNQZXEO3RhGGMxI+gOqRP4yD6r6EyEk4wnPOA2dq/YxWah7FtqkpKxg6GWQMZx2FJLvawj4QQH4ekY2xiNNDMe0Z9vrnX4AbK3dGY6KyrJ2WM7pC/9JRXkgVQuzvAck55Txz/yAl8gm1gQEskZIAAAAABJRU5ErkJggg==" },
			["ui_star"] = { 24, 22, "iVBORw0KGgoAAAANSUhEUgAAABgAAAAWCAYAAADafVyIAAAACXBIWXMAAAsTAAALEwEAmpwYAAABF0lEQVRIibXUvUrDUBiH8baCTqV3oRfg5tbFwc9BdHMRoaM6uYo6SEFvwVHs2IsQ/LwCER0duoqI+pNApLWmbU6a/CEQeN/zPOeQN6dUCggucRGyJgS+qJuFIgTXPYI7lPOEL/ufpTwFNwmC+1xOgVWDszIuvIaHIYKoVhsFqWIeDZyghVt0hoD704nXtGJGI2ZWI8GT4vIYCQ4LFBxEgjKaBcCbf6YMO/jKAfyN/UEffBMfY8A/sZ3mr33LAH/HWtr5r2cQ1FPBY8FMBsF0iGAjg2A9RHCcQXAUImgPGL/z+Ine+9MOEbwkXM1zPfVZXPX1PKeFT/Xs8BVbqCT0VeJa1PN7wsk0ggmcYXfkVdy90vdwmrSRH6WJZuR9d+JKAAAAAElFTkSuQmCC" },
			["ui_targetinfo"] = { 14, 14, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAYAAAAfSC3RAAAACXBIWXMAAAsTAAALEwEAmpwYAAAA1ElEQVQokaXSwUrCQRDHcc+Fl8yDr+BFEk8eAsFDJ59FMOjQ0VsXkUKqh5Cg6FD3nsSjSkR5/YQ4fxDbtaCBYZmZ/e7s/HZLpf8Y3rDM+AK9HPiBJ1wk/By1feAgkS9jhqM/gzjFg409ovMriEuscBvgXcTDLBidVmhF3I61gS90f4A4wBSTzEijEPGwSLyjH0IU1t6Bmlu1eZHsrSXHcZx4n+l4g1dUU8VOzNiI+CTWOj5xlnya2DQMIcZxteuArrLQFtzFc4Avezsl4PXPmaOyW/sGCjBXig3/vwgAAAAASUVORK5CYII=" },
			["ui_textgui"] = { 16, 12, "iVBORw0KGgoAAAANSUhEUgAAABAAAAAMCAYAAABr5z2BAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAXUlEQVQokaXSzQmAMAyA0Sxl3ch5pG7U4s1t6jlf8VDowUJIAjnmkT8BbvxRBdAAoB+QgceZp4QD2IHDkGkFvMZ52wpoUSAZR9jiC5P/Di7H+fIMeB5JZ6A6gDLqOyM5ABwfZZkiAAAAAElFTkSuQmCC" },
			["ui_textguiline"] = { 8, 9, "iVBORw0KGgoAAAANSUhEUgAAAAgAAAAJCAYAAAAPU20uAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAMklEQVQYlWP4//+/9////5/8xwSP////78kAZfzHAR6BFOAFg0UBQV944lD06P///x4AU2gbN4qK6PcAAAAASUVORK5CYII=" },
			["ui_theme"] = { 26, 12, "iVBORw0KGgoAAAANSUhEUgAAABoAAAAMCAYAAAB8xa1IAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAj0lEQVQ4jb2UwQrCMAxA+wnirmU/It6KXyrqaR+14c5i2/OTQA7DYRvs2INASJO8S6hzRoAeuANvDcl767xVcgEia6K8bSU5A5nfZOlplRyAiToz0LWIHtgZast2we0mKqEnbOVWXGY4htEgeQLHv0UqOwGpIEnS0yRZyIL+Bt9ILWwiWcg8cAVeGpJ76/wHJyM83TfVA3kAAAAASUVORK5CYII=" },
			["ui_utility"] = { 15, 14, "iVBORw0KGgoAAAANSUhEUgAAAA8AAAAOCAYAAADwikbvAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABMUlEQVQokV2SuUoEURBFe9xDzSeYDzDSSNww0EgYMRKE8RMMBmVABBFzcyP9AhHELxBNjAVTQSN3UHGbI1dvYdkF1dVd9U71e7deAXQBBdDi106AIec6HCuOfcA8MKBvJbpdUNx1g0ug6nynYxU4cn0/4ANgzAsGgUcvWE5/K1LjD2Ap4FvgGqgDh/xZ05B8KjXdiLwem05+AW3g3d/SQPVp586AWtZCL73AnoG2XfYKbAP3FrG/pEERSqrTsLc3C9ykJhehLgksw7m4bvDNW26meiXDGVoDXoAn4Bi4SgJulRtksJVGIVsERoBPO9bg37blqy6G0g/AuGsLnkQ03cnwSjqf7C6BPY4NN9AEZNLkBz5N5xI4UdIh7r5ulewZmAl41OM49xkzEB7TmAMmI/8NokHLD+HVMtkAAAAASUVORK5CYII=" },
			["ui_world"] = { 14, 14, "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAOCAYAAAAfSC3RAAAACXBIWXMAAAPoAAAD6AG1e1JrAAABU0lEQVQokV3Sv0vWURQG8LdXMwqamtpEkUgng2iI/oOiIRyEqKkfENSUlJMNYVO/SGhzbRAJ0sIwarBGNxf3CAMH0YyI+sSJ59Uv7xfu97n3Oc+59zn3nhZa6AkOYApz+IQfWMMTjDa1NWmHuIIdbONcuHe4jYuZXwvfrl+Nq/a/l7iFCRxGXzRnsZnY/xMH8T1Jv/EVP/EoCYeCl6LZwnArgvp+BcvqWMdSsMbj8JN4XsR7fMMqXuBChL04kPlBvE4Z57FQ5Hx2WsTpxkntJNT6ftz8Ce4WuZzgMO7hIe7gSOPExa5ydopcwvEIRhu7vsVQ+FO4i/XEVop8husRnMAG/kbwueuSZsM/qMUIPuBYgpcbb1rvW1zZLnwVu/2dq76JN6npTJKmu9rxKL7gRnfLVXLVVVdeFjt8ORnHx0ZJey3X2fUkZtKXC8Gy9zQl7Wn/AeGWmo31aK1uAAAAAElFTkSuQmCC" },
			["ui_streak"] = { 256, 256, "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" },
			["ui_legit_blockoverlay"] = { 16, 16, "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" },
			["ui_legit_motionblur"] = { 16, 16, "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" },
			["ui_legit_noclickdelay"] = { 16, 16, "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" },
			["icon_Pencil"] = { 48, 48, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAEJklEQVR4Xs2a26uUZRTGn5WaXnRldlH+AXprF6Z4SBPUEFHMDMoUEyLpDzCKksgLRS0CMShIgq66CMogBLupEIIiCA83Qd14YR46UR62ez/yDGvJ2h8z7nfv+d6ZWTDMZs838/3WWs+73vWuGcOIGMnZZnaH5CIALwB4BMCPAD41s1skHzCziRHBnWwk5+g/JLeT/JOT7SzJx/z1WSPnQIJ/PnHfJjlGdp5lF0bSCcnGI7vTQSUhPSbSI5w4R/LRkclEgn8xwY834MORcOL8SGRCC7JL5HvBN52QnBYOLRPSPMlZ5D3NS+tTwTeduBhOdCIxKPNSOGZm4wAuA7gOQOuAhQy6dgzAYgBfk5xf+L7+LWn+KZJrXALLSF73NaBM5MV7v79jTRzpn6zAEvxaktqU/iW53J1YkWp/swL1ckLXSXY/F9y+P0vw60j+51GWXUtOrCT51zQyEQ5op65nCX49yf8btV4m+SybQSaURdn+avQJfiPJGx75LBFpvpkJySky0UtOof9TJOdWcSDBP03yZhf40HZ24gnPxCqSf6ds5XUQkVcFmkvSWncg9TabpoC/nxOru2Qi4L8i+aA72+420IDXDQVZUlkiE1dJLnW4J0n+45lQFmVfCF6Rj928NUuy2exdZCl8MxNyIhb2mpSJz3WPWvDRz2/xNni68N3kFPvEBpKfqP2oLZttDq8NpkQ2vTapkNMVkuuyRLot2r4WgTRvZrrhNgCfAZ3PU1/Tz+cq0jcBLACgE5r0rgbQzKy0Z5ra0oJ9xiPeb+SbHedJLVR/tFsuE/yz3pO0Df+x613Rrwa/w8tk2/AfxWKtCf9cpch/6PA68FSLvKYH0qsiX3qSKuntPxgEfMkBvPRQouuiMTsxCPhdvp23Hfnjg4DfXTD6mEnk368JH0OnlyrBv1cTPnqbvZXg360JH5F/uRL8sZrw0fG9Ugn+aE34GPftS9OBNut8Z4bjU7nWN6mAX1SpVB52+M6BZOpWsdyi7Y3n1d4Oa/TX743uAFAxOGxm+/3ENt5qS5z69uiz17YALgv4Q2b2Wi34jkVKSc4j+XuPcUbpJqU1E+3BwVqymWTprPl4atJKgfN1Gf6dgcC7hELrq1w+0v90TRLU+6T5g2b2ZlXZZEsZ+HIaw9VekX97UJFvOvEQycuphJZKKMvmwFDg/aYaqspKNy5dl78GfWto8H7j190BVZBu0Y9zr17XzCfbG0OF95uf7qJ/gcYXzk3TlxNnSO7x9w/tG3Rt7Q8DWOI7sKqJNiEBxUN2C8A5AN8D+AbAD2b2h8PrNwwzqVytmFpnTYM1BVM57ZwD3H4DcBbAGYGb2a+N6qX2Q9OyocHL5MAOh78E4CcA3wL4DsAvZqYR3z3z2q4sTYzML0dIvkpyK0lloVleNZ+RzPqZdVa1u5OvHvKJemzKAAAAAElFTkSuQmCC" },
			["icon_StarB"] = { 48, 48, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAFGklEQVR4Xs1aTaxdUxT+tqJotSRFRRQJZVBC/AQREqk8IToQE5EU0fgZMjCSDiQSA0xNiIGGiYFJhRADoqmJxISIRGIiVBQl6M/rJ99+a90s5+17zrn37OO+L7l5992z717/a6+19gVGAMnU3JbkKSOQwipCQyHmU0okeRqA+wFsArA/pfSDPxtKYzSIQWma5AaSn0gKwyGSO/z5aAwMBclTtQfJPcb4UZJ/2/t37Nm6oXRGg/s5yQMkl0meIHnSXkdIXmBCVHfdwSBXNEvy2sC0Q4IIj9mabKkaqOmPrtXdWEkOywUG9Uw4WYP5avC0SXIjSWUbQa4Tof+Pk9xuVqiivCqbAFhnQuwCcKFpv+nnsohc50HTXC3awxGC9wPTvPt8hIJa+ErxUjrsFoLA/HaSxwquUxLi9loptYYZfY9HAOj0LQWvw4P3oYVouwk7WXX6nkHye1O1u0oJHtg/kzynxpkw1ALK/QrWewBsM+237enpdYu+Y+436GSeHCgWVJ45YgZpZhMVY/5atsJtzxwu8WhK6S0zk2jE1ypj2weTv6I7WeSn6KywbCJNKnjbXKcJrdWZsGsIbfE70S7JswCca+XvRgDy0bPt/81ANrtqGV+j53p/RdBO01rTIO352m8B/ArgdwBH7HUYwCH7/DcAfwL4w57p7+GUktYjl78AngdyFhFTEqQvI4vAUSAL9TqAvRLgSQCvNjiJfl5qQGKsuO/OC6XWpo9HRFrNBPGEgngJwHH7hgf1UKZmwayZUMKeMAJL+vJBO4A8Jtay+zjEow7NTxW860m+bWnCG5C1CmUvz3av5b47lMJ7A9ezpMT/C7FAfGZyils54N3UA2Ru/QTl6bUC5+VHkncb8/+taENDrpbwmzUkhDN/kOTlxny5JQ1CbCH53oLjIvr7myTPbGXeEY92ki8uKC6ivz8beOuXcm04lReTfDjMdkqdVm24y/xC8t6iv/eBBbcPqm4m+Z1x2mzWa8Kz3xckr+zlMl0IcbGV5GfWMo6RZn3PdzXdqMJ88L3TbcNbenRd88CtKhe9eBbm+wUFIAJam2c6ofiqBZUGKupE4zI7XEtF5Cr0FUAdkAiodRxDAEH7S5Al67Z61WSdAthMX/65AUAeh2iQVUv1Ac7wnfZZ23Rjgk4BzKzCTQC2Bk3VhvNyHclLrNfu5K9zQejOcg0y4mDWJxbrAdxhtDr561ygUYkF1c6+mwZ4Z9cXHrhqsoTOQG4VQJnHAupSADts0z7BJcLyYe/sevlzcNfb1KeklGOvlV6XBXTfpQ3uAqCzQK1clwDOuAJdE4RjFvTKMl33AuJHwussuLqPxbsE8AGS+38bXOtiXIK+BOAqANcA2GfaFT09a3MNV4Bnoy6FlRE6tU1kvmUUptVBsfn5mOSNzV1J3mejdce0wtA//ygHwbz3y+HOa2dL+RBr9p9IPuWMq4YK167e8en69QWb5AmlHtyVpM7wPBNidiuEIu6VQnfm10WON0he5MRKWmv0GdeT2VLTrOFW0EX5fKPP4EKfN25doum/JKkAX8l5dk88DbFEt/WPk9lyQrSmXFJ0Xu6zbxHBhfYbgX/CSOMvks8p1bmGutJdhDVM2S1IbiO5r2ENXZALTw8SwDR2Q9CS8D5JZRbX4tx1UbSYBfnXQRD9VGGzX6JMs2prcIQfbpwP4FZNjFNKB4JW8v3AtM37wCynA1MupMZd6VOp9EM/yAbRaAbkWD/YKN0T9HHLfwFoGHdcB3ME7QAAAABJRU5ErkJggg==" },
			["card_Clock"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAD0UlEQVR4XsWXzctVVRTGn21+DEoKBcEiR1ppFmgUfUCmlFEDo5IaRST9ATYRZ0YEjTKIRgXRMIioQURfIDjJqJSygqBBQSpSmX1J6uv7k2e39m157rnvPS8OXLC53HPWx7Oevdda+0iXWMp84wO2WSCN2SKJUsrsfH0OEmABcNk05aF6TaYy0DIupZyzEbBU0oZYV4ajGUmfS/qulHIk9Oy7XBQjzqYhBdYDrwI/Mll+A94B7kt2U1nrlUa3MwZeBk514p4Gfon1Zw+m94Hrgo35gUjBNwBfJuf/AG8ATwFrA5wBXgs8AuwFjiR9A3xsXiAa7cBNwInk7E3gxkwXcIVX59kK4DngXLJ9chAIHzhnH5l9HQ7s6Jm0p4uBhcAm4GSsu8NuSdK7H/gVmIXK3M0BYnSuxiRR/0pCX4NH0FEpAluSzpaWYSSxKP7fAZwNvYPAkijT8epL1N8AnAmjt8LRoijHDHJzZOcMN3cphhGInYO2ImX/WhiYttVd2pKeATTpA9C206x8G2fiGwNryVjqfviBGw1wlaQH/UjS26WUHxxwQDMZo7SUYh/Vr6S9EWutpNv8riXSDkT7XS/p6ujznwTSqd1S0kxuWknaXNgv6XSA2BTvq98WuAW5JV6eknQgspg0XJxhk+XBUqO9+vOzSOInSd+H8sb4rfbdklgWL/+WdDwr9sgTUgVnil9w3yilzJjyoHiUXCnljKRj4aPF6AVQB06maA5ZFQm4zV4v6QvgQ+Ahl1vKvusvxxhjwFPNsljS5ROC+wCZ4l2SDks6kWy2SnpXkmt+Z0skDpynqKXFqNJoavt5MJRcDbemy8f/aZQya4pLKYdiJK+RdKek1yWdDMV1cTmxnjNeKdUDbrFdjv1fGfoJcA3wexT3i/FsYR8Tfac+7HfHSHb9u3OagW2pZ2wLvxdOyNRg3gvlo8Cyia0zgKf5MTZyk8+PomvaZ92K3IyqJOXc45+Pd7W3T5MA60FlYJU5YGsEtzzbm32TNA+M2OIGc28DMYZ6gqQ54NF8LHwdB5YHuP7mlvZsdboL+FJxVwLpDOve5vjtMpqSWAl8lvZ++5zZpwB1L4FHk/G/LivA5XkBYxPAPAD8nOxfGhS8B8QO4I/k6CvgaWBd2+Nkswp4GPigcz8cBR+6hd1DuRE40HFqRg4DH8f6tAPUYgYej8wn34LmklQZPoBm41AHSJ/42r4HWDGE9qmj1nvc7gNxwG6XdE/6MLGPs54FsfaVUv5qwdsHzUVJazZDncQFdWpylkFK6aDlD9P6MZpAeZ/9v86KoWAvuZwHlDrR/577yBAAAAAASUVORK5CYII=" },
			["card_Compass"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAECklEQVR4Xs2XSaicVRCFz42+BBQxRokmEQSVJGgcEhUjKgniuAzGYedI1gq6dsCdoCCudCOuBBduREREQRSfU4IjZBchMQajOAYzvU/Opaqt/N3J60cWWtDc7v7rVp06Vbfq/tJ/LG2h/gHvWSSN7UUSrbW5hdqcSoBFwCnzKU+rlzIvAxlxa+2oNwFnSFofnzODicOSPpP0XWttT+jZdjspRhxNIgXWAS8Buzi+/Ay8AdxS9s3L2kRJuh0x8AJwYOD3b2Av8APw2wRMbwGrg42FgSjO1wNfFON/Aa8ADwBrgZuAbcD5wFbgOWBP0f8JuHtBIJJ24DLgl2LsNeDSShfwFPDR4L/lwNPA0bL3vqlAuOAcfdD+VRiwoUdLTk8FZqCvnwJzwEWxb3HRuw3YH8/N3OUBYlRXY1Kof7Gg787D4egoAtcCR0Lv8aLjIGbi93XA4dDZDiyJYzp++gr1zu2h2PR6GHLEfZOBxPpsAflxGK6nJkE8MlUqSvQvxwbTdvGQtkjTYmBnSdFBYE3VLel0Sr+Nmvgm0ncsAyW6pVHFzuurw8IpIE2/a8OfpPixytCArYcK2Our3aQs13WSVkZ3ezeAVbT5/a6YB+77ufd+6EXYO2ZIzoUPJB0M3U3xrNvKzWn4qnh4QNJsa80DphsxmNaai+50SfcOHB2RtFbSFd6TTLkNRxDfS9oZtjfEatsjACnL4sufkvZVxaJ7u6RVktzdXJAOwqt/9/M+mJQGfkjS3niWPjqAXtFFKn3Do9I3SLKxLZJ+Def5vwFcEKep2klJe8c8GwIwlRbn0lTbSUo62i5pprW2qyIHTjNrQbtZSf1MiaeoJX10yRqoxi1LJV1TLh/mMXX2S7owGlN2RUd/paQfw0nXjbrx9xVSL3DLjli77wSQ1fp1ifrGcDpKheltrbmaf5d0jouytea7gAGYFQ8f53yUlgjChZcMzFaQ//Ibtx3gzTizHrPLauss/eI84OpRbsC5H+v1xeY7MRNsswNJW5MAeMSmPBPKva0Wh45sU2nLG4GzBjrZsm8N55Ynw97k+0GZB0Zs8bm/OUFEe+1pMwPAufHf5liH88Kj2ZcWyz7g7Ko3Jkm3Z0C5CzivvX0WIJ6KK30/AFYBl4Rhg0yAK4BPCptbTxh9pTcU7yybff3yVKvz3kBvgD73fWSrjTuA3WX/81M5nwDiwcF970vg4YjYLKzOC2gU4hbg7eLYMnI+VngnklLBG4DZgVEz4hvTe8CHvpZNuJiagXsi8uPfgqYE4dyajR0DIJPE1/YngOXT0D7Ni4mbT05ER7JR0uZ4MXHHtLgZfR6f91trf6TzfKE5KcnbzbRG4oI6b3CWqZRKcdYX0/4yWkDlAJorrfj/L/8AEOQh0ilvBjIAAAAASUVORK5CYII=" },
			["card_Coords"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACwklEQVR4XtWXPWgUURSF7zMxoiCKWIiNQhAFexFEC0XBShsLC7FKraS00Sat9qKNNoJEtBFSWtpYWQRFO5NYiiYSY/aTM94rl83M7uyPggeGGd68uef+nn1bbAQAJT4vpTCMqT8G2gKY8L2dTNq03g+tHYhou0j3OsHXUspmkAHbSimdfuRCKweyQeC8mV01s+NmdsRJls1s0cxemNmTUsoPZSQ7NTREro+Bg8BL+uMtcMq/iXINh0R+Alhy7k1gA6p7xy89//R1Qe9nRnJC5Ko7cAD47OQyHAhHtCbygJ7lmKBy5QZtjxT9QgN5N+RQdk5OrAD7PZBW/VYhRgo46xZzhEH0AbgL3AFe+76IPMog3Habk63DTw488nRG6oP8MbAnGwRmU48I0SPvgaksWn3hKZsE3iSjYfAjsMuj2g7VVXU78CxlLBp0FTjk76uJytiyIHIXm91mdtg3q34SFt3nSylrIi6lbOjSuvfMg2RceyXPcnY62entQJeBLQ6a2TdPZ9b+eF5tIKqzU2HLC0XvBGtmtuIGRRB7L3qGtE9lUvonXXov+f6QYWVh3cyWkp3+SDV93tCEs91WgDPA9y5xEj4BO70H2o2iIvMPrvUYw6fAZeAccA+Q/gsxijE5D91We1kO4QB2AO9qnMjznhHruks7dB1rmoCeSEp4MqU1EwdBSHL3O+HmwNFnpF6YcWHJitiE2HN/JPKA5t0NSRWzxNYhxEplq7RhIAWsgxuZAKaBL0li6xDRXxlL9CkLIbW3ahoyEOQLYyWP+VU/+I/KYjqEBNSASv86cDTS319xBkBqyAs1WYjo58YefcNUxCElTj/KwDKwbyyN14R0TFOale7QAOH6X42+piHnkvS+imkZoKrDIc230q0zn3D6n0Rfk4UbwPwo5O1+HmvgCieVnDL7fRAZ9g/q/4uBz/s1+AXEMAfUuRBslAAAAABJRU5ErkJggg==" },
			["card_CrossHair"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADe0lEQVR4XtWXOWhVURCG58a4JURjXLEQ3BEs1cY0QcXCwk5LiZUiWomkEe0DKlaKC1qIuBV2gnYWFlFEYyFxTRWNuKPRbJ/8lznPyTMveTcRxB8u93HPOf/MmfPPzHlm/xjZRO0DWjvLLOf4kWXZj4lyFYIb1rsReA58Ag6JBKgtRGZmNUUXBGhtk5nNNrO6ifIUcsB3PwWYYmbDZjagjZvZkH+rTRGqFlWHTAayLBsys0EPt5zQBqSBGh/TeJz7d5DOFpgGbAfOAZ3AIDAMvAGuAa3AAneipmg0RkUQ3VY3Oh56gAOJbFJOKOwiAI6UWX0F3AQ+Azr/p8DDsjlXgLm+vni6h7AfDcS9wG6gHpgKfPWxwx52Rel+mH/bHZBeqocrWu/NfsZCB7AyhHY60Ay0AMvC9wbgfHDiSBDt+EghA2Z6aIV3wFInkhD/CKmvy7PKf99zJ/qBNUmYFT0IhvNcBraFXexygqmRwLNCkSgRh+itAr45R3taX7UmgLMe/m43JKdKOx9L3cGJG87xJDpZXk7T7lXb5/izyMyavcg88lI7LcsyVb18vn4DO4CDo4RVNaDRzDqcY7mZrff+0eQ2fhdBYLY3Fqn8LfA+hP+La0AO5WH3984w57h/SxrQZp4BH4OIxZP49d6oNckLnaG8HA0NZvlT74PpGJaEyavLFopvhX/Lo+Yc4knI+ZIDfWbWZmYzvLlIbHvMbJ6ZdZnZJX8LA37+x8xssTve6qxqUMJP59tkZlu8f5w2s97ggHgrA7ju4Xsw5sRRkAQHnPBj6h6XQ5XPnxn+VmMR1Gy0kxEXjpT3PjemoQSoR2VYZ631F72sJ+7KbTvUg/kuRhGozueXjpRilXYeSrg6ZkLLeGtHIOTxvkByIZCrSamoKHuUunXxOgbsDeuuFjKeEJyQFhLuAmvDnC7gA7DfjSwEzoT5LyHP++J3g3AU2uGtQPod8grXFrrhHeAU5HeBBDm3zh0rdPWLUYilV225LxhIkEbKcVkinJTxEOZSD1D4gXbgcXBGDqjjvfCrmvI+R6X6PyFE9XtKbfBSK5xMWZIMj9WsIqq+FevW6zvS7VjVsNPM+p2sJ8syaUOVdMBvyFWhkDiyLFOp1U1Y2lBdUJ3Xt7zPa6yIcaGQAwnelmVc/w3FUWrVRVH1EZQZF754o1Hjeu3j+R+T/wq/AMYJkiH6KuiZAAAAAElFTkSuQmCC" },
			["card_FPS"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABoElEQVR4Xu1WS04EIRQsHDX+jfE6rowHcumJPIDHcGNcqydQR2PczThlqvPe2DK0DSTEzVRCGrqh36MoCoA1/hmhZXySyf+HENgybhFaM7ADYBeAz1jxZiGEz6IsS0FyU2NIXpGcknwm+WL1G/u2oWfXsSH2AJxE/z/ut1sn8GX0z4GO/gnQ1ZfITqBS0QqaKuUJtNo6JQw0UXSnxL/gigZwCeAJwAOAR6tfm6InWiIvRnsWshkAhhUdQpDY+phlRS/choOKJulbzQ1HE3vrGdAgVhhIqN3dMqXmOcktAPcADiyKktDSngEYdbyVBBJqz6Hz1JYo3uKjh86vBGz2RzaDEjqVpPp7EQOjwZcaUGCbuWzyDljaZS6dsfKzD7l4CTRQdB5GqlG/rBmVIrUNq+msQSqBajprMOqErbFO4N8ZSIlwAXTFTcWhtn9zoaot1Iz5MaIe9GN5QMyM2tv2Xk+H7nxCyZj92K/7/v8B4CJxSur8fwVwa8y4003tjndu970+hsa8W6cmxlaMFc8mqZtrDF/reGl0iCxqxhRn2grfiFalChbXXKUAAAAASUVORK5CYII=" },
			["card_Ping"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAC+UlEQVR4Xu2WTYiNURjHnzPGjJIRC8Y0saJBykfjq6RB1CQrxIbI2MkoO4psFWWjhKWShRWhsZZkwaSsLKahfIt8m/np/3rOde7b/XpnlM386+3e995znuc5//P/P+eYTWAC/xmhSH5A49MnBf4yGkKI3+uioQKASUocQvhVN6JZHC/ULaZmAZ64FMTfF5hZp5l1m1mz8jkrg2Y2bGZPQghfYqGaE0IYaaTwEkS1J8sArAVOA4+Bb9TGM+ASsA1o8fmK19RQEelAYCNwu0q+j8Arf95UGaOC9ydsiLHqiKsGpgHngNEk8GfgOnAY2ADMBWb6MwtYD+zz1Q/nCroFaOtSfZQjSb4MeJgEeAGcALpqVp8AmA0cAB4lcV4DO72IciaS5N3Au2TSVaCjUmKgOWFgapUxLcDJHJN9ZUUkyRcDb5PkR/JBgU6gH7jmgnzpGpDwbjpTS1IHeLItUKaTPaXtkOicMgURtO8HfUCrf3YAl4H3dRwgyCV3gNW5GGJXC1R8PXJWiJZrB+568H6fOCWp/nku8aCLTdrQcwa4l7Pod7HlMaIdV3qc+5Ax3hTba/R7r/eATCRAXy7xFWANMLnKni8CTgFfk3kX0j0HeqC0uD+N0Ht8/B73bXtOwbsKuGBVzkliSFtdKjz2m2yl8fBIu5+ZzfOEn8ysN4TwQAFCCD/VJ8ysx8yW+pghMxsIIcj/zSEEUbxJv5nZcm/V6oQjSXsfrbqgyAiwFdic20f5e6iCGCXQs0qQzJ8P7M6z3BByLVmebwUu5hJ/yPUNQWKUa0q9v+FzoILvtRol12EyB7JuJjwF9iY9ZB0w4P/98DNEczQ309S4kFAqu54HZjith4BjQLu/HwcWjonyIgDacirX/q+IMVJX/VPIBS6yo063ul70/A3/r2KPqIbGLgl/gd9upvtPug0phizV5v8Vu/0UgTcTiaurgvrjUTt+0dVCtBRk9wZdUHSG7HDhFWV0bKgksrF6vaFreSV4Qs3PbsWFb74TcPwGGbd+6k1bZE8AAAAASUVORK5CYII=" },
			["card_Memory"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADD0lEQVR4Xs1Xz4tOYRR+zvww+RUaFpYIJWWasiFENnaUIhtFURYspOQfsPBfkLKb7KaQsrASw8pOtowZIgtjPHpu59ze+brve9+Z2cxTt+9+57v3vOd9zjnPeT+gEiRNV/p4rW1NY8mOSiC5CcAogJ9m9lfP1tpWBZJDvtgUyTmSR8Ih2W8jOVwKoHFeiS0AtjkLgVpbFiP5n1oMOQuLYh1ovsd7fbbi7oViAKryJN8LQFMzc8uwLZJU3SjQTmQD8MVJcj+A8wD2OgM3SX52b/sytn8AbpF8bGYvwlcv26LarxEVD8kDJGcVxSpw0X2NJv7b7lvCgJkpcqH5JHkOwDiA3wD++G9qwdiNcixnUQuCbCpuUb8BwHUze5JLQ6NuZg3V6vNHAPQpp1pkF4DdAL4DmATwwxfI6YfeUfC6ngI4DuArgPfuU3a9e8fMZpriDnklOV6gWf2/uTeHCUgq9zmccYaHR7R7f0+7O+qdIRpF62UAV/x+jOQvACcBnPBdho5oZ7r/BOChsxd+3wC47b9Hij+kqc6C5F3fwheSOzzqB4WdabEGJJ/5c9Ml5vqEqEspxYIKUVcqSGJtvmOx4rxRu/UVYVR2QEHFwvGpRRRAqnwR/KTYyBVhysAYgLMZuqqnZoJ4ZzuA0wN+dwKYUVDLKcKACkkFqisWCamNImu1BCgXYcuA6/vrgVaK0ZvK6PoOuoN6aUhbh37zzcxedTGrDlxOEYbDjwBeOgOxcLThuw7dL6avRgn3aAICzeCZT+S6Ez6qFdBz14zZyLdrx4qVcF2pnweR6EAXqpXwGoBLALS4hEXFpt1FOtRqMYzSNpXtoKdJKbuxUiU8tooxHLhXYm7wnL9ESMxsgeQFAFcBHPLR/NanojDh58RB21ag0fspAPeT6dq2cjKD8kj/iJCc9i0dbvuswtZ3Ki62oZ8TdLBQ3uPZjXFUr7D1HkprjuWLZhbK1xw21IrejlGUOVv2MJpWbC10vFLA6a5qbStHcmKaIHmKpAqsAdlvG/xDu+ZQPWa98Bo5jRaqtZXwH3LVH9OCT0W0AAAAAElFTkSuQmCC" },
			["card_Speedmeter"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAC4UlEQVR4Xu2Wu2tUURDGv7PGREEUX8RG0EZB0M4iiI2mtBCstNFCexttFCJYCFY2goWCkj/AwkosBFEUYuEDJGKVRsUHqGBMYpKfzHXOOrnZu3d3QU2RD5a73HvONzPfPM6RlvGfkXq1DyzYm1KiF66uHAAakuxHSmkuGmz3rR06csDJUzQKrJY0IBUc8ymlr9mQq9MoO9kKtQ4AKzIRsFPSIUnDkuz/GiedlTQu6amk2ymlx/be9rpzPaUnR14YBm4A3+kMd4GDJUU6V8AlNMnngZOSLkta7wzTkt5IGpM04e/WSRqStEvS2mDpiqSzKaWfxtlxoZp0tgG4FgKedBX2AH2twgG2AiPAO2DO9z4ENjpfbcqNpCAHLgTjr4F9pao3J/vCr0kODALvgSnnuOcOWE1Uw4vGnsOAyW8YAza4U2awUZ4B/s0U6/fvV4HpUrmMhMJcDPfQyI1k3B34CGzPxmucX+nrTgfDj6D4GWa8i5rFvQAh+hOB4LiTFuRVCGk7FZR7CawCtoVU3KxUwaUzBZ44yXNgoEpyJ7L1OXIznvEZ2J0dBq77h2/AlpyyZkA+6ey5A4pqN5xvJ33e42vKxvf6+35/7g/KZFX/pDTIf8Tbx/r2QFXl5iL0AXUUmHWnLfJs3Aq2iNLb8K2vs9nQTFuOILfeJSey9tm0SKrfG+0wsufFUOnW85+i8SB/0TWeWkMe0wVPXphn9StJ9yV9kTRVLjoz7tPRJt45P4hsMprUoykla9n+lNJM3GsTEHggadLPi94QUjUUWuuH/7f2s2jbtmtbhFlQyNMKuSuAO6HqJ3z62fuW4zZ02QLu+tlcQjBg7XdM0mZJt1JKH7o6cByV3tYkKV9Cmue8p6fu3LcjsW7Nv0U8wYrzGrBbzqjfdszbrtPUApnnTErpWe6m2IYRds87/Jd0GCynvtkyITd2ubSzv/d2qsYL/1REvyRQ1QXtby69w67vS6sLlvELu/BWmSBjDGAAAAAASUVORK5CYII=" },
			["card_Keystrokes"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADAUlEQVR4XsWWO2tVURCFv4lR4gN8NxamMAEF8S0oiK2FnQo2Fj5A1MJK/AOCiCBa+ANSaGuhRAIRwUKxUFsbtdNGiTHER3xkybruHU5u7r3nHOIlCw7ncs/smdkzs9besMCIuvElLYL26yLid12flSGpdsJlqOzQwSNCko4AW4FfQE8KoPR7PCJulwWtjVR2v486gxLccIC8pgy9ZQYJuVK77BsYAZ4WKjANbATOAPsKVSlF1QQyJtMAjkbEzaJ3STuAs9CwqYy6CeSer5DktX5ckT/A6hQ121RCLeMmOHDzUxt1K+CAxveI8K79NCAplz7bVELdBJakoIOSDgIWJcOJbEvvxZUi10Hqt98Xyzgo6V6qSE6uI2aEKKlcu0W2c2n9vg4NOnrXRSHytzHgHPApVaddO6YjwtSth/8pxdmXtTVL7NqUfatp96wMR8RLSceBLYAPneYKTETELUmm5IUW23NFPCMPIuKVpB5n0iOpT9Kzkv5+kHS5wgzckDRSYjcmacCb73UvJC0FdgPfAGv5VOHIddYngU3AsTQLj4AnTVLcD5wCDgPrTNXk60eTrxPAZqA/It5kDq+UNOGn1VRIGpXkRB+mnV2a0ydpZ/r2XNL7gi7MQvJhXwf8oagD7qd9eBa+pKw92Z5W89+/M0s6SbFt7Mvz5UqMt/HVYGArIcryOiNybbhSRYpLfRUTyMa+VMziqKR8zcr/d5Ji2xR9zch1EihfZBo/ixVwOVw2Lz4k6WtT2VYl4VneQYq3p299hVbZVz7CczvXpOD/JNtUkOSemmadMCVpqAINhyW9rmBn1jVaYCGaTHe9q6k8zjbLtEtou7vAEGCm5N0WhcjwwJ0GBoFrHXzdSaJW6bzoCopS3JPEaD1wPvWv3W3ZM1J2ibFNsYJF5PX3I+KFVdj9t0Pz/DGwvyvbnYvPwF7gXZbiZcCeJMH52O0W8v1xICLe9qZe/AQ+Ahu6FbUFHG8OC66UzMB84Rnw5JsFPo4XjgUZxStZ4wCZ7xarIt2q+QsPmYwmu/6twQAAAABJRU5ErkJggg==" },
			["card_FPSUnlocker"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACuklEQVR4XsVXTWsUQRSs51dA8QPPuUbNRYmg4tE/oRAEQTx5E8+C4B/wqCB4U8jBmwj5B6KIIErw5E1QESOGaDbZkhpeSzM7r+djN1iwDNszPa/6vXrVPcB/hg2NT3Iv8G8+AYzNTNfdBck9JBuJO6le6JUBBTezsSKQvAjgEoB9AN4CeGFmI5Ews51eLLpAwT3wEslVTuIdycv+jMozO2TBT5P8nsVeJ/mlxuXaTEmo3l73OZJvPJhSfY/kPMnjJK9nRDZILqR5U6eBpGqs69VspbfqL5YmSP4iuUPywcyykJRN8hnJMcmPGhOx1BEk5zzgEyepLBz1saLQq9VFUBqlaJJHAJzzvl/1Mak9dcS26+QpgIMAXgGoSE2F1O8iQPKTr+6h13cmSi+KRM7mvf8TwJqv5pQ73oTreUlSeTp5TGsJZDSqPYD9TmDLhSlHrEoQQER0SxYdPhcS8PrrDVsupj8eaGRm231qmztoHY0EUnCShwHcACARnvDJJ0nedUFGm4/Gqw0KwIqZqXMk6PbNKjMeGczLBsvti28kz3Y2psx4bnuk32TlfPIAQVf910960C/9r183fc7zyJhKIjzmKVS75c9VwvR7qYu0+zW1pZ5V2g95+SZKUGpDCS26rxfpngJvePCoviIRbs8lAlEfS1i69xrAGQALAB77WNRuoSeUCDRBq9TLNgEsm9l7M/vsnfLBs1Lyhgn0JSCIwAjAV1f2ATea9ajOJfQlkOopX7gvMZqZuuAmgAuZaDujaMWRxbqydfI5T/IHAJ0PB2EIgVQG1XoxS3unzaeOthKUrFNzRUIt1hY8fE9bBlLN2wJEfa5xEU07aTuyY9Zi7QQ8Da5EVhx94VQfICSXANzx3VDPtmUiId8NH5nZSmlLbnac4PNrCNJ3RROKK/KJaUMZiupgO3TyruMvGDXFw4mBxMAAAAAASUVORK5CYII=" },
			["card_FOV"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACsklEQVR4Xu2XvWsUURTF38uuCUYlaRMbLUwqGxFTK0IgpY35A+wkrY2F/geCpVqrrZVaiqAWsdFCUAQ/EfGj0MKvmJ+c533D3bezs+6uiwg5MLAz8z7uOffc+2ZD2MI/Rhxlf6CaH2NklLUGgjYGJvyk8n5sAFp5cWAXMJWfAe1xbizWaQNgBrgA3AduAreABXs38dfVKFgvA4/oxgdgzakzuhqW6yS5sT4P/LS9vwKngGPAKxfP9UKN4Yzeh/UdYMmxnQcuuyCGV8NY51y3gXPApi3+BTgDTJoqHeyAVeBFoca8jW35sq1FwXoJEtOMDta26DQwW5RjqYYCWu3rDedwsRZLsRXEXipkVVQNu4GLxvY9cM2nxII7ASkVGUpRsxpapGAtty+78lJwc8Dzmir4ARy1FOYULUAyZUaHGjlS1e0scBb47ljL8TMuf1mBS64KpI6ub/ZMAU96H9n8tUKNq8Ceql8Ap93G94AjLmeVeazzvbFNszEzVJ56lqpDi+fL7vcBV1ywUqad+/l223AjhPAshLBuk8R605lM91P1Fq4wbb9UITqg0h4xxichhIduvR3pvcm1H7jhcvW6dK4qxMbmnGbZhQ273vm0ORXlLSmb8RhYSVXna1OttMG5ObcHXV+Q7LkzCidNuaSSJC4qSmO9t373kSJXpXNfAseLWtd58MAx0hgFr7xnsx4A7roxVUVlY3el0h+nNWpUkbvKOAQcBnYWASqYj7Z5yVqq9D4fatS43YtFCWCxqHspk/pIT9a94KTc1pRHt3iTf5pZNwRRfXb16JKSf29RQWXv7871IKg5Hf05IeQzQ+jf74dFzUm5DnyG1Bnf/tGJV4OBvlbMva0YoxqPnL8YQvik7hZjfGpB6vd4P9HrPjq9QoNgIAWKWtdc/8fEnxlb+H/wC8+gCIJWIQz6AAAAAElFTkSuQmCC" },
			["card_TimeChanger"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADVUlEQVR4XtVXXYtNYRhdL4OpUTNjQqYYl0qhRtwpjd8xRfkDfgH3foNyyx0loUgaTT7CnQsupCkyRVGGmVla7zzP7jn7vHuffU4uWLU7Z5993udzPR87YUSQTADGAGymlDZGFPMfguQ2mU1yjuRlkot2r4j8PUiRhbkHJLebwgVuYdnus2F1SEZJjkM5LB5KKW26ZyklFv62BuRrtSRjwNkKfVbLcykkeYLkrH0vebcDwC4Akw1OuJzd/rwUiR7Bll8pnwfwEsBtktOKRjjs0ZDnDwEsmYIqSuaEzkwBeELyJskJAK3pqPJF8jDJZ5bjJZJ7B+Wy7iXJSTKfFV6T3NNJhnsqz4OAeyTHREATos9MRs+1Pc/ENWVSKsiInKY2MvYglNoUyVskF0xANiAolpfT8bAZMmFhf2VpqGR2Rt3amuILJB+Q/ExyVaVoPaGHkOQWAd2hoeE5C6GfIXnXQlvCW5KnotJhwp4ZGq+QX+VW133T+ovkOkkxXdcGmX8TPpHc71wZ2us6Quc7bwrWWiLgRlx3zhScyM6UFI1b6YhYulS3VUsm+di8ledN8Ih8IznThfmyRh1NuATgI4B39nlDP1pLFrmO6Bbo754Beq6GJPIdDdWyaOm7Y59X3bniLChAIXNDu0D/32kOKFrHAZwLB/fZ9xRretx6u2M9pfTDWKxcPgdwTAsIkO9L8Hb8UxFLKX2w84cAzFl0pPNrSulNpwpRY7FwXQkV0ITf9uCRVU1xRJdNr5VgaMlegiLm+2CECOfQdyl3EmqYxQqSjNy+7epmWDTCBJ4kuRIUq/51OWTERfuvZkf79GtDmAfVPDfBB0heI/klKP5O5oF1OnoeqmC4da02jDRQ8jx3PpgSjdczJM+SPBiUOWe0smmQaSfoPg9C2Jvmec5nPXpxTNtEVEQEjeM8MQeyPhBR3rXO8yZhQYaWGF9ItNxoyem0EcnD1nkeoqQOp9VcNR5T54NMS80Lq455M6C9AmpzvzjPA0e0BwjVwhK44JUzqwW3iQd9rTiu4Cklsbta0QvQYurreQ98kU0prQBQ6RblNM4Cj0TDO4FDQ0qreXFO2EqvdDQ60WjAAMXe85/WXk76XmBMTunF5t/AcB2qBiOjZOgVfSQv/wD5bLBZ3ke6aQAAAABJRU5ErkJggg==" },
			["card_MotionBlur"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACSklEQVR4Xu2WvYoUURCFT7k//qAgBmqkiJkimpoYiOIDCAaCgotvoJuYCwaa+AQ+gaDhYioIgriCidliosEuYqTu7nxy2rrD7ZGZaWcmcw500Ldvd506VXVuS3PM8b8jZi0A0P9mRDDu+zMjACw4WETslqDAHi9J6g0j0yeQzDsRioheFaR5pwQA9kvam0G/12Tq92aCWm7gKvAc2AC2gK/AK2AFWHTAVKSF8MOI2AFuS7olyRI2cg7AWVvS9Yi4n5K7xockPZZ0d0RWryWtRMQnk26VA1hKdk/ohvXcv+SMgLV8bRtwIrtALy/fe934Ahw3gVoJ3zSMgJOSfDmrUb3wTdJHNxvwQNJDSb8kLY9QYFuSE12LiGsmMFU/ZBZHgc0q43GwGsblVLAps2vaGa47sJw1vCTpSAfF+oOQe6/nQqPyYocmLCVZjYj3Zd4lncsPjjWbKqCDnsn7ZpQ9HqXe5yVdGSHHsZr5v6pXoaW6Cezkw6eSXoyQ9EPuK063keQ7mVel1ueBRLojx65pHuA08GOCJryZ7zfmNBFKHwDPsrN/jhkBT4C9wUa0L6foj4V3aMKCvhNKWs0eOCzpraRT6QWe9bokblCXrGR7MSLetHxgGidMKS8A7yoFnKlNyleB/eJG7m814UROGBFNQ5ZMAJ8H9yTdkXSiquumpJeSHuU5sFAf100JJmqCCrWcwAFJZyUdzOmyZW8l2b+CtwhUPw/j4MOj/z+QH3ci9vf+z0hBOTWHef/UCgyo0RCp1ob+Cc0xxxwFvwEO/2m7IG1ayAAAAABJRU5ErkJggg==" },
			["card_FFlagEditor"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACM0lEQVR4Xu2Xz44OQRTFf3eQEBEsrK09wGytBGE3jyAIL+ApPAFbLzArK7ETiYWFhRAjEWLHxCAmmDlyKlVfWk/1n/nSvZnMSSrd39d/7qlT955bHVQgKcrfEaHaPQcGi5k2Iek4cALYBX7mo2ZXQ9JRE5F0T9JXSW8lHSnkJK34t+/LR59XJzEWKWAFJ4GzkK5fl/QS2IqIbz05swILRZ03Vm8wh7oI+AUeXop14BfwQ9Jr4D3wDngBbPo8Inzc6SBnYh67EZFINdFFIJHPww85HzzOARdb79iUZEIfgVfAB2ADMNkvOeiewAV9BArMvpSiX1TOTdDXvFSreaw1yHm5Pkv6lFV7HBHrzqOmEmMIFDWMRUI2sFjvTK4odxrSuJAVue/gjQkkjCXQBwesEfsDHAOeA5cj4rsrpl3KZjQH/ubgTtRrObil3+OqcxBwnlhZB7/iCmmvexNTE3BwL8kT4OpQcGNqApbYBDYiwk5qJXqb2dQEnIxW4bakhxHhXLB9d9r11ASKqg58U9KDiLBDdpIYU4ZVix2AZ7wN3JK0ExF3k0lUynCIQFeNj0HxhjuS7JY3TErSfw2qrxkZNpNnkCRdBk5AP3seWIuIR203HCKwBVyKiN/LRK+h3RHHLMEpSW63Xo7ekur160orHtsLUh+vJdAUmKMM94VDAocKdCnghmILXsaG94UuAt4B20rPNPb6s6BtRMVo3gBPIe1sbccHF10fp2XP721s50fFFPgHRCTlOtI5vTcAAAAASUVORK5CYII=" },
			["card_BedAlarm"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACnElEQVR4XrWXO4sUURCFz911hdXdRRcFIwXBRyCL+AADxchAEEwEY3NjE0MzQ0Fjf4CxgoGCYKCJkRgpmynKKmKi7uOTM9SV2z09r+6ZA830dN963TpVt1pqCWAuiwLzLdW0A5AsacPA3rjvPZs5cuTAeeA98Bm4FU7835WZwJFH1MvAR6pYi3cTOTH24tj2+ZTSdkrpl6QFSTuSNuPa8jtJcyU/poKc89jmU8B94CuwE9dv4DFwpSDm2MENRZHzFeAB8Ke29XU8BY5nkg7XPgIF21eBN4WlzYi8xBawHQ82TNJOxCwItwS8DcV/GwzXYeeM78BaaydycwEeFsbHRXbiHbDbaSx5NBKF8cthMSucBFnm7sR8yB4DL8Oi8zspXCHmhPlwMFLa1y37SsXGU0qu7xOSLrrjSmrDZhuz7KqkaymlRj1NtZqfXZW0S5KbSxfY8PVQ4PsKmhzIiy7Fyi6HjPVb/iywx52yTsYmB5w7R35kCg70+Cdpv6QDTfoqDti7yNWKpKNTcCDzwEf2sZEOFLDXffnqCBO7D9M5MDqgqQy9bV2INwjuKyP7QOaAz/hpw/OC01oJuvLHDSi8NGOnvQv7gMWUUn9wuU0Ch4BXwA9o1X4HwYH9BD4BF3q1WUzV/uO69++9ove7/w+78tlv2MCo9fk8eV060DNc4FvcT9r7na5xZb6U/aDnQErJ3lnJI0mHJZ2JgbNeJZlEzqO727lQti7pg6TFkKvzJ/eUDUm3Q6axL4yFGDJeRLqcivU8B3ZGnu1jJqj/5unmTjGo5Nw+C5mFAbLW5S+pyu7UOeB0DDx+TbYo1eWI1Gtz41qKd71y7rwTTSgmpZNRqiVuBrvHJWM7FN8Jp4EnwHPgRl9tzxJNPb3t59g/nurpPX1UyGQAAAAASUVORK5CYII=" },
			["card_BedBreakEffect"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACUklEQVR4XtWXP2sVURDFzyT+TSIaFSzVxtbe2u+hrSAiWmgjyUcQsbJT7OxSCFZ2gpU2QnoLxWA6UROTn5yXucuNrkne5ibBA8u+3bc758y5c2fekw4Y0ZIfKPEiItZbxu4FMFFIK/L9QU0IHDIrcAlYAC7ndVOHO1RZnwfOJNkM8IYN3Mp7k83tMHlafxRYBL4A94BHSf4kySeak9dZAdeS0PiYn98CUylyPPvLS/X5zwx6sl8HVpJ8Cbi4X9lfT9JVGB3G1SQfFeTYAI4Bs8CpPM/UQSpnzgKfYJT9jyS/PZgcOJwv3weWgc95XqjthI2KBuaS9Huenw0ml1TbNSVpVtKaJJOdLA44+4hYszuSbuT9m5JOS3qR14M6Xy3AxEhaleQt9KtaAgvy9QNJ5yR9kPQ0IrpnhrbeWoCrvj7cZv29ye328XRsWdLDtH1a0koK3zFq4XUNzOealsJ61Rexdc/v2zKlg7mvz6crXhofduNnFqSf872dNhw/a3yNiMcluT4BJeAFSXM79nUMuGFFxF0nslXTsGIXZks4njmvbOVAgZ0Y1tX+Dcf0Mn4rj+zNxNoeHe9BCeiwXQ2Uym2B3mS3ElCa0p6iT0Dp6e8l3cm2PKjPVz3khKTnkjZNWKNPQLF9KSJet0g/W7pnzF9NqxbgLL1PyzFZdbzdOuApWuIbXbxagIeN96jHsjGdI9izeJCAHOMeMX7fIsqv5G4pLKBYvijJlnu6HZH0LoW02Am2/6U0qgWjZezdoSuKHLObimSo9X3wf4n6fsvY/zd+A1ftu3FdgZnzAAAAAElFTkSuQmCC" },
			["card_BlockOverlay"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADOklEQVR4XrWXu2tUURDGzzEPY6UiKiatYpEUwUK7iMRC/wIrIWppqa2gjZ0oVqJW9jaKD1QQwUoQBBEEKyVEQRRR8RFjfvLdzLnMHs5N7l2TD5a9y+45883jm5kNoQ8AERjwR/PPawIzPJguBzbq5T4PAOtW3XjB8ChwA3gDPAceA3szInFViPjQAtuAM8B7lrAAfLHnP8BVYMIRGRT5vojIcDoMDAMzwFszJtwGdgNbgEvAb/vuF3BWZPuKiHLo82iGXzjD94GDuVfAuEUgYc6i1VMjy0bDh0tGoDKWIBIzzquKaK4IYBq45869MifW62xjSly4J4C77gKFXeEfTheUJGdkag/NgafunpfA4SIBy7e8Oepy+Ro4DezwuVw2hEse1lIERoAjwBNH5DIwVKfZeb4JqrwJf4GbwFjXii5Idgy4DpVKFk05U4msJ7AZ+Ar8BL45Ijo8ulJFF2pBkpU65IzwA/hkz9MlAupq3+1He4ArwLwdkO6l/x5plVLjekWKpjyXE7usOBWF/U0E5LlIjNgPVJC3XP5E5KQryFqyDb1CatjniD6yu5YlIBJKR17RXhm5JFVojb3CyInsw7YEqubhu6F9zg2J1J0WvaIaUP0QqPp4Jq3Ult85w7NZanp6RZJc3wQaim0r8MxkVbXmvBn5rtkUgXq2t0GMUZJSVIZijB+lmBCCakUDSO8xxrjQ5q6EzstDjJEQgsZwRcQuGhA5BaGLcaEzgQQjkgx2NrxSBFbs+V2RUpSfyyMgT4gxfrYQ/zcRU0BK0bylqY6YJ6BnvbRGnVCIVVD5gtIWaTbEGBdjjGrH6v87VaiudpZgOteIPN+0+WS9IJdVPd0K0zDflB5Yp62WmUQgNRzN72PZ7qdZMO57QWrTrrFMmeFq6zGnNA0vZrviOWC7fd+8rBa2Xy2c+cYrIqm3H8gMa3L6aZifLRsvzHTt/9fcWE4bb/JC4RQm7ezxLHr5NKw37WXRIo8fgFP2h0Tz/YK15YSezdnXTye02HilEo/i5tzJaAmFjfcQVOu2oBVOc8EvKsXNuYTmSizAql/9QWHfEEKYDCFoBszFGGeTpG0urB0a/he0K7AM/wBrBiSaflqzKQAAAABJRU5ErkJggg==" },
			["card_DamageIndicator"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACX0lEQVR4XuVXsWoVQRQ9E7WxUeMXWFlJRFTQwuA3KIqSSlBbP0Hsg72VnY1fYEAQi4jpxFIEW0GLiCAmeUfOeG+4b53dmWWfQfDAY99m795zZubce1+A/x2ptgEkDwFzcQQwSynpOocxsVWQXCLZK9DIMsbEdlEkUPKU0p4lvwDgMoDjAHYAvAHwOqW04yJaYz1uEJ6U5DmSGyzjPcmbnshiXwzE3rDF6Dj7EcjXSG5bwj2SWq1/dgPRI5K3G2PX/biKCnSOFrBC8ruRiLQEiZrZA78OxbroO92d2PeACdD9SwBXAOwCODx8YLki9I5f+zCzB98AnAbwWfeqJF/1UkpJQWeNXN9r5DlHA7kgHuU8BuCWlXD2g5+HX1dNqStuQbWXGFzsVbvPfaRriOUWxgmQCJVztkJJwA9/8JcgUnHsw3fA2+qmnWu5VKbBjbplaTKHE6mUtD3qch/s77kTLghOrpzPij4LTeha6AFe41Px0xI8zof/e8D9iSBi3V5QA5kqwpvQK+WvDS6JyPVP8r6R93W4Fvi7T0geqZI7goiHxuJbOAZOvmELSkPjfQ4KlGJ78WllLpTg2/6O5Elb+bjKMhEScpTk2+CJGjSo9PlC8syg6WoIE/IEyY9hPPdBhvVJeWkSefBDLhmS50l+DQQl+LnftXdaBlodwZTXgym75dmt9cWQh51wUz4omNJX/txWrpJrnZLtCDuhuhbkdnf8Fpm9MvhrehKsMjIByc2wE3L8KVv9uHIbC69pksskP5mIiwtxfCvCzFglee9AyYMpuz9oDx52HMP/bPzr+AU4falRLYVZXAAAAABJRU5ErkJggg==" },
			["card_HitColor"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACTklEQVR4XtWXO4sUURCF6/oMREVQNFJ0YQPBwB+gi2BkKhhvvn9iUxMjY3PZWDDyFSmIwWIgBsaCrzVTd3c+OT1VWONMz7S3ZwY8cJlLN33r1OvUHbMeAApwoMcR/yncc3l/Dri89EgAhxQ74B6w7fuDS4mncu4eXwS+McTtpZGAoafAlhvfBz4AJ/VO5BYWiWR8zY3vAbu+33RiTXrmjig05R94DQyg8V6/IrIDXFpYQSbvN5L3AREQthZSC6ntTgFfk+cZQWJt7iRS292f4H0g0qH0HJ1bQabQr3rBhaFJiCisexQO9yrGaCngOPA0FVwbRE7roxTSSdTNilT1x4BXqednQV0hfAauVJNIoX/gB0a/d0GkYtsFqlHPzulIxm9UGA/8+kugus8K13uxftIh720IofoEnPFUjEVhrEBkvJQyMLMVM7vmYevO/g9kDDM7bWa32s6ZVKHxTIIiXReZWoiA1k0/QPsRTGuRC20f/QMUBa3zNQTG2PZA61nTIrDTw2CGjH/3B7OL0HMmPPd9TQEGZFxGn3UmUEqRlOqjt2b2zj+sKUQZV4R/mtmjtnPaUqBW1Id33YMaAvtO4GEp5b3Ezdt7NtIcOAK8rFBDSbEiqbvDStUtKf7x+DVLBwmS1xg2k6B3eWb0uy0nEleBN8liXEb1Gysb/gLcaSrab9HVSCROAJs+69vwA5rpudrVeKcRmeaD9mdd26+7wukMacYLM3tcSmk6x4tOhTgfeCHN1AS/C04TuBF0isCIrA01IohkidXzQedWc/wGuhYW2ggon0QAAAAASUVORK5CYII=" },
			["card_HitFix"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACL0lEQVR4Xs2XP0tcQRTFZ/zTBA0YBIuUwTogJGlstkyj3yEYrPwEEQTrQDpLwTJfIIQoVoIknaRLOlFIE4JWIdH9hTOZu1zX91bf23HxwOCyPN+55/45czeGwgBiCGEsH4EQQjfG2C1MdR3AeB0JMJaDuwJFWwQikEpgOoTQCSEsZPXHIYRPMcbTlA6IMUZlpRxMObACnHAd58A791wx4Ul5VrbleC+Av+4YPgOPlYWqcjSGU/QqM4j0si8BKou+F34BL3IAKfDWMBXAFPAzE/eTKxOGj8Cc9UFrYoNTvwxJpScT9J1wBqy5/xtOuXvRRFaz6dJvsIDeA/P5ucoxLBFN1Ts0ZjpHMcbvOWiNabnxg14GXmfZdSX4osZzWSgh+v/45fMQ0pz7uhssKE3BhitfkSa0HlAG/lSMX38Qwq56YmgfqEi/mk5HY2gmpL92zAd+A0+H8oGa2hv5IBwAT4bygQHkplAN9xJ4C+wDe8A2sARMWiO2MqFbks8MerndG43RhFxK5ZJuSvRZp13nNyRvl94q5E61unmz8bebap7S3jq9NeS91QpGTO7c6gGw6mx2JMp1v8ti14FjZ68jIU9pB944N7E73RaNO6t5GhFttMAPZ6GCyHUOgUfFG85bozo6bzDycFNvLreYn02XUHGYWQA7bsPRLSd8y7tfe0O5CW7JnAU+uD74Cjy7k9Tf4NvPgY5zwnZW2hRVy0JRl+tDrSr3Q1O/bMstk/cN/wB3gIGU3fMQAQAAAABJRU5ErkJggg==" },
			["card_NoClickDelay"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACd0lEQVR4Xr2XO2tUURSF14nGLmD8D6JWElARbII/IlhYpQmoRUoVRG1sLKwECYiPzv/gI9jEShD8CbYWNtGQZD5Zl33gZJi572TBMDP33jl77b3Xfow0B8ACkObdPzGcOIlsELgMLNpT4NRxebww4+Bs7Lakr8DZlNIhcPo4SMwikPFH0nVJO8C1lNJBjsiYqCNgjyeSLkr6CKynlPadjjF1UUfA8P09SUuSXgNPnI6UEmPpoomAYU0Q0XgMfACWx9JFGwKG+4Gf3Ze0JukTsBK6GCTOtgQyXJYHklaCxFqQ6N20uhIw7PGhpGVJTsdmSmnSVxd9CJS6MJEXgAW6FLro1LT6Esi6sDGnZD1Scr4riSEEMpwSk7gq6RtwI5No0y/GIFDq4pykbWDDJGKO1NoYi4A7puEyNV4BL6s8pTSpi8RYBHyO9eAyzX3hjqQfwIWokJm7RZ8m4q6YD8ufv0vV8PJ1X/PLKXALf+RSlfTbkTCZcph1JeBQl1Hzd3u+k1K6N29KeruaNpzRJQXTxst+sAFcikm5GOucu2PVIa2DeeTaEnCZ+dltSashthxKH+5I3g/luyuWryMhb0TefDx6PXOB3XjfKu69j2teUgxvTP8sOHtszxsN1eSr0gXg0euDja1c0xFWG9oDXGJGJvIunuvUjo+g8PJpHP68MG7vqsOBN4VxExknCgWBZ8CD7FGxLVefgStF+MsovB0chTjAbXXmSl6o/MtUCrwz/vVKn6PWWwt1BxRpWA0CNpx1YDwcHIWmSZaVDnwOEsZP4JbTOKgS2qCIwk3gF3AXONPmt6MivPV6ltPWvwSHYOw/LJ3QpJc6/AfB5EyvFNJCegAAAABJRU5ErkJggg==" },
			["card_PotionStatus"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADJElEQVR4XsWXP2xPURTHz602lFQZqM1CGiIhEoYOhJiZrKSJyWSSEAZGBiYRpCFWBjaxEgkhUiFMGiSILoI0bX/tR74v5/5y+/Le792ng2/y0te+e8753vO/Zv8Zock+0BdCWAT2m9k+M1s0s74aOcwKnVMhhLtACCHob/8OoF/SwCXy8dJl6oh2USjPxC8zm3UPDNTIdNwD05k6WxEYNLOVDYrjhYZyCTRCcXR3bgEOALc9Ep0kIgv+/srP7HaZxhxrDeCMG5tPCEQyj9sqzM4BQHFXBazqYaQfWKE8CCEoHxrRmKUJVFMLKogeWuMZEc1CGwIRveIaYs7kIjsEaj6ufM69IG9E6F3EOmo83juyvJBFQHENIciw3je6sbQko55hP6sElUxKshKNZRIVAbvM7KqZqSV/MbMXZjbpWjeb2V4z225mH83sdAjh3rJbsWe0fh4H5oCfwDiwtnwduR04BLz28rwsAlFHayTGD7rC58CGqEjf3WgsvQJu9JrLnPO/qTTz4UrEfh0wDUwCw65soC7TnVTsnLecxFhrEsntL7iSnU6qbgh14SREcjUwBTxzAnkln/T+NcAMcD/1nRuQ+7sJHGNdjjdw0i+wJ9sLFbH/ATzw5BspkVH8l5QyMAQcBh4CXwEtMxedQHPZJwvIeRdO8Q2YAI4A3T7gyTgG3AA+V+wtxZDSdlXOxF6MiqFiZvPJCiYPjPvzwcOjoXPUzLYlytUFNTP0yEZtFfQiENmKRFQghepu+jZqZmcTo/oW98UoGzthbQJWEYjTLna5tFvqPcrIWOz3MqCnfNPohTdOVGeWzIgqZvHAUzP744qrRrBkRUZP3Q1FWM8jJ5C3ISeVcKdi+8mF5oee98BgbG5Z7TBmKzAKxbqlR+XUBpodwrHsHlBuOC54KvFCDgmdmXUZTUTtEe1mQTpwnMT15Oqa9XJtmYx+TxfVJ8D6Vq6vQhKOE8D3UgxinFMyuv0VX2K7rX1ZSEiMQDGg3nlepPgE3AR2JB5sTLrGA2k44orlMd1qZpv8+28zextCmEkSbnHZ/5iW4fGs7Z4+KWu7XhX+AkBI+fM14h6JAAAAAElFTkSuQmCC" },
			["card_ReachDisplay"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAACbElEQVR4Xu2WP2sUURTFf9fEEBKDKAh2fgN7i4hGsLS2EAsJWImdhZWNjWXaKFj6BUQhhdgIorZa+glMFEEkiR45z/uWN8NKxmWNzR4Y5s3sm3vuPffPW5hhhv+MML8k3+e8jIgf/9Knw+QaDklnJN2TdL1RZKqQdCRtV65rIwJJa/qN17mpbJ4mJDnFvl9Krld+rkS7wD6w05La68zZxKjEDTpc1QEX4XwWYoHJI+JnRNjhUqyTwEVd5U90uP4k9bzJJZ2V9ACwF4OdaOS+JemqbTVqd+CoW5hoLiJ2JZ0DtoAPFsQGJNnQENS9p4ENScsR8SiD6ATdV6DMAUk3gZfAMrDtNPh93r0+6NrzHuAbYKcfStrMd9/bCPoKWL77wF3AA8lGliSdcBryeQhc8f5+JaV34a1LOgk8aWphNAkvAC+gbFxoiEy6B3wewjoGVnAp7ZU0pip+txURl/sKmNywbKVvgaPAqQkdaCvfDhgmH6E6UIvrPfAJWM3ITf4RePyXKXCktnkRsLpVWduy0jc66ZS0mtPpqV2T5KIxXJDPJo1e0h1J+2nrrWsgW9t4brv9Llj0y4hYB27n7yuS5iUt5N3rg65F78kucio3gbWI2O6ns18DHj5lUkWE+/crcCUrurThEDUkOQhHblsbEeFg6lHsou6iSYEHTz0D6uFxvDdKByPbrhCnIl6fz5SUFFQFHJn7djTpciB5Kn4ZzNiDJa9niknz5w5XrYF6EB1rbaQTg8+AMcpGngP9zrO6hasq4NZze7xrvCwYmvdx6H1bFahcbyZVdqpo/5SW9RjJporsjEPhmmGGQfgFTt2lCRMZc+QAAAAASUVORK5CYII=" },
			["card_ViewModel"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAB+UlEQVR4XuWXu0oDURCGz3rDQlGINmItNoL3S2NhnkRBBfUFfBXxERQ7wcLCUhBre2+Nilp4109mnZEx2RBiTrbJ3xyyC/nn/+fMZUNoNgAtuWgGklIiIwfacglCYIEYKbAGzOm7+G44wkGgS4na9dwAHoBuH1x0SBBADzDqlC/xgx0lb5Uzei7UgZYkSUTpZgjhETgKIWxLRkIIJ6q47I7UDVWeKgO2VLHHO1D0DkRDBfIXZT8H9oAPoDd6/quQ3wJjSroIPw5FQxXyO2CqIZabjabI5dxs9+TpZY+qvgbl0SutCcjV3rI+nYvtfor50ZkrOTAAjNvNzY1cifqAU+AJmCyZZtZeK5bavyE1KpMLONT2+QlpLVsQ2/o8PrktB+rAPHDjJsgVsKu/3/QsazJR4FamaVUvLhhkkgnuXXuN22TUgQ51ZBZSu2WCifIv4BoY0fdRyH//RMiTJJGFQcgKIYR5XVi+1F551xi4PU4qYF/tl40mCz4FcZZKyb1WwEEJ4ytwDKy7iyn3QmZ8sVLHrAlOfQF4hvSyCYmckndboWaU2LASbcSqkk7gTP9dlAskgGG32U4Al8CqlW5NaivBld8UcOGCWHY9IiXTC/pnTkSBS0U/sAAM2dZjBC7Q+Ct1lqVZH5JZ33z1IOsDUp6J3dIYrAc0DN/N2d24hlOZcwAAAABJRU5ErkJggg==" },
			["card_WinEffect"] = { 32, 32, "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADKUlEQVR4Xs2XT28OURTGz1WVEFraBF+ADQsiai0kSG2RIBESX4AVOx/ASkKIlUV3ElsiFtLGysKii4YIsSkhTUVD+u8nz/ScN7fT6TszVeFJJm9z58xzzj3/m6wGQKqT6YaUEl3fV70ENpiZnoU6giYANpoZKaWFsvwKA6Q8pbQYgsCOJkoqoJuL/3soljfLF1pmANAjYWCvmZ00s1EzGzGznWswIgw4Z2bie5NSGo2QrvCslEsJcBWYZQkXgU/+91pxNvvwruvYsCy3POb6veTCc8BDYD8wCSwC8ox+mz7zLnsCuAF8ce570hc6i7j4sxX46h+dd0v7gCn/UIrbQAYLR51rX2bEkJ/1FNnu8ZDgoJmNpZRGPCTK3k5CrhWeW+Nm9kBRNrMzzpWi3ISDfvjMszVKRjJ/Al1Q3hDPc6+MQ05YHAZUEbJuVkJAr0rIzN6HcAsrogJmzOxt9v1c3Dy4ZEAQf3TrDnsf6E0pzZsV50XIWhggSMmUmSmvxKXvDzjPh44hUQ7ALuAnMANIcEkrXMsqoymiAp5kPFuAcSc45dzKsUJJ9IDbLvAOuAL0A3ugQ9gUMkC47PzDwAs/GwM2d8rQBRTzIh+A+5mWsPSlnwVxN0Sf+KY2DkV5B14BA6FzWUijH/jLC8BjYMjPj7UwQE1MuOVcMkJc14FtfrZ6ZZXHb+aZp04cbboKEXt1z0HveOV5Uz/eNT6zvCj6NrAb+NzFiDw8x0u5JQ5x1iuvQuYFhWSi4urRpqeVvLnydUNmhObDHZ+Y6nAxpNRBNXY7suuOLCxyp7JciKQ74so3tVHcts/L1Yrjdu90OVRuxRr3VwxwxZFEVRNSrbaYAXlJ12GpFdYg2+WKeSC3V3wy7/1e86NA1Q5YRiMDRFxaTvsrQqC2rQVWYZCHpvPldjV0rctsPX/kS6qIY4foKxnxw6wYtzGKNfGGzWxSyluv99mUHAB+NZ1CJSxrSFVoEgLdSIuJ3Bu3Ky5VIsz3BXlK72sroqkBcncT2TJq98lVST3xFO9pM7tpZqc9uep6R+TJhJm99lDWGvLP0Gg6eQtuvRNW/TP63+E35CSui9sOIzYAAAAASUVORK5CYII=" },
			["fx_Glow"] = { 64, 64, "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" },
			["fx_Rain"] = { 16, 96, "iVBORw0KGgoAAAANSUhEUgAAABAAAABgCAYAAAAU0fKgAAAA1UlEQVR4Xu2XSw7DIAxEoe39L5pdL9CKJJayMUZ9jkwBS1lmPB9DnLy9P4nUg7xcqn+AnNL+qGVJQADXzioLzOBlxKh2lqoxEP1VH25l0FQ1BlfqqhdYgsVATI5jIJ1nZjBACtZ9YU5i/BygFFyOc7yJmMHsJpY5wB4ggKYVyPouoNOIPXCRgEzEElwAUArLxGPJRnOwTDxMfJ777k9bGk4BAwwS45+ngGMcYBKXBIdbeZk4jIn4SsMAaD/oYxKxBxgg1sTSXSSof7DWL0+sBJdBmiHGL8UEBY9MAs/sAAAAAElFTkSuQmCC" },
			["moon_2"] = { 64, 64, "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" },
			["moon_3"] = { 64, 64, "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" },
			["moon_4"] = { 64, 64, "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" },
			["moon_5"] = { 64, 64, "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" },
			["moon_6"] = { 64, 64, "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" },
			["moon_7"] = { 64, 64, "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" },
			["moon_8"] = { 64, 64, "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" },
			["icon_Gear"] = { 48, 48, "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" },
			["icon_GearHover"] = { 48, 48, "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" },
			["icon_Combat"] = { 48, 48, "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" },
			["icon_Blatant"] = { 48, 48, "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" },
			["icon_Render"] = { 48, 48, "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" },
			["icon_Utility"] = { 48, 48, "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" },
			["icon_World"] = { 48, 48, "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" },
			["icon_Inventory"] = { 48, 48, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAFjElEQVR4Xu1a3atmUxj/Pb6GoTGIuJjI0biQxoUkaigplCK5ElGKuJj/QZIGt5M7H7kQN0oUhZTx0dy5UYy5ETcYgzHOzJxzfvqt8zxnnned/e53v/vd55z3wq92e5937bXW8/2x1zHMCJJnAzAAy2bGLsuRPAuArhUzW+kyZxy0cW+IkEyAMyMmKGZIan0RqruuGFuOTTXH7Mzf06I3AyLOibwFwCMAbgZwaRAp6QKQdkLawYB+/xnA5wDeMrMjszIxFUS4JO/XKyRXJOqe+JvkkyLAtbfxiI1IHnCiT5M8SfJUw6Xfmy69u5iYf3RTmEjE3+vEi4glv6bRhOYsk4V53Y+TvMaZkMl1xjmd31xFRJln/Tk2k63LMX8AsJTezc4b2A7gWvcRzT8N4EIAjwF4LqLTlHRNhkcU3XeQ/CWZjyR4jOQd7hdjA4OPbyP5tEtempA5SXsf9tFAZ3js1n0XWZxPkH0Ln/rmrVEtCWE7yd+qNQ52WaPGiAlVcbuGIo9U22SjouU8xXpJtkUqGtewzOhU9Z7GRE9JIGPWUOweWX+NgYjrbstjQfL3hkFl4ZqgNkj69fiSmYX/tO1ftBxZvzCQkpIG7wFwkych7RJmIcmfC+AqAJK2xuS8uu8m+aLvKi1F0gptlQzsDqs5FwHYkQKBxhZIvuBzFz0YaJ1waDF3yMw+yzSXpOQLXQngbQB7W2W3iiw+PU8V+hLyOl2rAtGo5PdvKVkSAx8BuBvAyST1oq1EdIRFSbEmRBIaR0RtL3qvDuF6Z6IJufbfMLPHSwni6rgNgKKA7DgW7iqRzUTUWKLtejP7MVR/YzKLkPI8IlvA1SIw2+48E96EYiHBwPCp+wwiAg0NRcJ10aNTR9UTQ60d6xSHryPBEI4bkSTWytqVxusINg2yEMq6wcCQ0lGya4NKgS55IyfR/FwCZ6wRDMiexJEW7yshzdd67wP4GCjZVGFZmtgG4AIA9wO4y+N9GxMh0Liv9dNOo/YpPrDKDrm3Z0sYiGbmpUn2QPIdnzRNA9SE3dqrZGJ9WSC5D8AzAC5xLZTq0jnOdpylERFGElGRtwfACZ+3M5moNPGXKkmSama+8rG8VtZINpncFMlCjgJ43szeLLS7BuILw/kALk5qj45JDGR1CjVTKkGOuTAeBPCqzwkhPAzgS7ddfb0Q0znERk2WkXNT7P+HmamVLTQXH4jSVANuu71AUg4sxq4DcIVrT0SIuAUzO+gb/9prg4S6nH7ICzkVdGECocas5kAdIuX4fwL4xl+QNqTucGIxpt63RD6St7tThxbr8K2/tabGQ/vxnUkWokDwmpl9HVFI0nrKr774HsANPlmmKAIUeQL6TVAf8B5QfGQWvFuk4StIUkpAktKkOF4jwqfMLz4nfgfgSPIBvXPYW1Y9q5YXI9JSLf1JiFBffCKXznqOnrdetKnxyE6t93cpAJjZUZIfAPgkJawiHP8UeTmAy1Iy6lpEZhoiAIy0fLV9Z8QmmbH8mwhU+H1ZkxSJzOyEmR33a9FDqMxqvyehccIah0ZGQwNdUnsb4sPWEyQXgBIM5MiFH7/LH+4DcOuMGX/EOoboviJKSQiyT/XUbX21tNW3XFmHupib1qFqswsmxvUXkRNmwUjhWTMwRFUa5wEbjZGOLGMIJjYNTc7b14yGRidBBgNB9LwQPw7r8tGs4XMj0ZZMhcJM/irRSWVbhCbaSqQLBr7tUZNsBaJCVs12WASotFVHdoikKsQH0nf7of2hSYpd98hz1SkeMLOfypmdH5uqtdypImzG3ngz8LoOU+I4a6SlLJ5B3glAh9eqXeqWL0pZzWvKtiGpODdoaoqavgbGaX7er+6L/1EvbWZfNNpunF/NO8Ji6hpmDemfN+YR687I/sdW4z/KjZFSV6ctbAAAAABJRU5ErkJggg==" },
			["icon_Kits"] = { 48, 48, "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" },
			["icon_Profiles"] = { 48, 48, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAACkUlEQVR4Xu2YzWoUURCFTxlFXyEgouBCUJC4UZ8jK30An8WFGx9BshU37gT37oN7QdyJSwVNpuTc1Glr2snYPXPpTOP9oOl0z/2re+vndIBGo9FoNGaMae3uzr+75w3wLfuPwc2M853h7pfG9N4FYsOXd9zdrwO4LLsALGhfPOuEeNd7Gc42J9E3b8afXTobJ4/Fdhwrvy/7GRd/Yxu105wLM/usTbSw5DaAIwB3UweyyoA8STbgNAzQonQXHKubNxa/ygCNT/oGaIxjAE8BfCo+7+6vARwCZRF7u+Aia9Aa35jZodzlVuw2LdwmkKdArs01d/5O/+VxzcEAxQZPYing5kJOBH8ZsM59+tnioikBfV7KW8UuxUZXNBXEvyJ4eR+bhSatwJEpue6fOYhfAngE4NpF+8VAuPgXbFsKGXWFu98H8DAGoH/xoqVXwtUUAyX6A75jG2UvPvcrbC5guUjl9+qnvpxDLps1GtvRSz6Y2UfJiblqoRK/WY2qbM8B6qFyggpiHW3/uKujiasypZzmXJ3vViAHMd3pZqRR1QepRQVpVp+Cv2XJq6DLSlZB+t3MvlRYd4fk9B0ArwDci7jof+Ao1+u9XE3fBlq0yrx0lZ51p+Z6B+AZgG8lCPOX1aa4+1vmUXc/ibtYuJdrLOf1OY2Bnpegc88xuBEaYP8fcjp/WQ1lVR+eACv9jVRHtkIGTCWn6Vo0oJquysE6JVdrTTa1AUtavgb9dDkF+iSsgmKA6o5+SaG0ScAOheNTHJYUWi0W3P3J2Dy5BV/d/YDVuIYCyJX4MYAHkU5Jv/qKnEH62okuKbmdi5lc9QeA9/zHlGT80KNbS01tMoSa82U5XTU/r6GTwo1Go9Fo/Pf8Bnq/w5UbIOQWAAAAAElFTkSuQmCC" },
			["icon_Star"] = { 48, 48, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAFVElEQVR4XtVaSYgdVRQ9r5MYx8QBgoJENE4gGgUNBlFxCCoEUcE2RsUgulQQwY0gZCO4cenShYIgQXCji7hwABFdiQgqQSRkIQ6JRjFKhj5yXp/787pSv4b+1Z/vgeJ3/fp1607nvntfNbACIJmqYuu+m0mUipLcTnInyfOk7P/CCJJzJE8n+T5P4keSm3xtbiY9bw+v9qe8LvxL8h///YavrZplA7J3SX5I8gTJY/7U37+SPHdmU0npYeWuJnnUii+Q+ZAhwg7xgFyM1BAYMh9D1mMA1gA4UaPg4yklAlgYQvnBYK/KsyLvD/b2cXtfEVAK6fMIyY2O1CDOG0QIgCDmPQAuA3AcWCJb64K+OwPAvD03yLMHESLeOjWetHJKkypicXvE60Fdik0fBXkvIfm3UyVSJkgcn/H9TUOV1CEiEDKeAHCmU+WUVsKQ13Vtp8/H/W56MIHXkPy+hrzVCIjYwgGSZw2xJiw7AkU9lxfvBHClS2eTTF0TmS8GsM3pt3qSHmm0oFiIlImw1oVX5BRhF0xaKaN7n3bMVd/bnBIE35VSeq9cE2xQqUOJsjDE8xdB9u9PSK4luZ7kQ+55RNBx5K0js/qkectY2zfpo3ho8UnyJskLHNp1QD7O9+d6AOphdK5DrbHO9ZuzAWxoKJ1tkLd/AfCXjz+BfBwCcBDAHz4/DOQjzg+klH4epR7J50n+5hLYF308XxeJ5eB3ki/IO3L9zQA+L3I457mPcYtRyZM6rvRB+azI83ELYTwrVv4tIvH1ftpRN2GTKtQX40jbBOl6GoDNqhgfA6MvZmN5b4Z0lPJHAHwyl1L6DsAOk0URyaVxRiHdpKNI/nBKaZ84sCqlJCJuBvAOgKsAHPMPZwlSXnPGVwAeleNH5T8mJJVSkh+4LMQ4WK0c0z6Xc6MFeZvkOV67lk51YY1bhNdshJQtB5NpKx+jqPBSpMPYhbfc9iD5jFdYQYKmrbzmauEQyQejY2jtm8qhm+RWMu/pCBI4LSNC+a9JXlObMm0oeHERyY8KXqy0EZHve0iqXRnp0hsFL9Tvv96h35/EuGhJhN2t+d4V5kVenUUkp9FKEFsyxbVdnfO96P0b4UioP1Hnud8roXr/odoOyVZX8JM74myDZ45GtA0fJfSQW6y8FpWhlA9HyiFy0A0amLrK72pAnhkA3GeL6rrFSaEeR13mXRbUSbfWH3ngUX6qgbq9j/CeiIhu832dth9bDShm3GsBbPIM2+W+vgiZW0huUBq1LlodBvCS6No2lJdWquWO7UfV/q1dI93FkxHKuy20K3nFExnbx+DglpzVqUo27tM7/xXKCwHc2NUrVlqEDPlhRJvD4vqt3nVoNb5NYMyeIq/a2LbyKQ/G0KG/9wDY6+oiWW3DkvTRfZpJrvBuSaOObQZESO9tGPQD8pbkaej4DMBtKaX5lJLSQd3kPl+LCI1DDC539Ij4qYgK4A2s6EjrWgh9Fw3YQZLPFfdq2zBePa0j+aq72uhu6zbCYgZ4V1otZ9Mto2jkVNbKtyzlVnm0vcJbJC/1vXlUDbdU/pa8T4vNoOqsIaMEbVzF9NW1cJxE0U6/XDMPxEOFb0jeXyhbWxiqL/dIPus3l0JEMZwTEc2r8rKiUBjwph+gvUwpHl7X+67dJPVOID8k0qUJle52I5nn3IBkS/l4t/yUZfd/q1mkULy0LrGX5HV1KdIV5atWkg+Q1C5DCRlzuQ1oKzb1KMj4IslvSX5JLnolPNNluR8Hp1XmiqYvkq/4OV+QVOXLERsroA8q/8Qhkg4juJLjpdxJnLMElSrSPx87oLKZsKSKNeE/dtoJnJRvNs8AAAAASUVORK5CYII=" },
			["icon_Bind"] = { 48, 48, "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" },
		}
		local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local function decode(text)
			local values = {}
			for index = 1, #ALPHABET do
				values[string.byte(ALPHABET, index)] = index - 1
			end
			local out = buffer.create(math.floor(#text / 4) * 3)
			local at = 0
			for index = 1, #text, 4 do
				local a, b, c, d = string.byte(text, index, index + 3)
				local word = values[a] * 262144 + values[b] * 4096 + (values[c] or 0) * 64 + (values[d] or 0)
				buffer.writeu8(out, at, bit32.rshift(word, 16))
				buffer.writeu8(out, at + 1, bit32.band(bit32.rshift(word, 8), 255))
				buffer.writeu8(out, at + 2, bit32.band(word, 255))
				at += 3
			end
			local pad = (string.sub(text, -2) == "==" and 2) or (string.sub(text, -1) == "=" and 1) or 0
			return buffer.readstring(out, 0, at - pad)
		end
		local made = {}
		--- @return asset id (or nil when the executor cannot show its own files), width, height
		function UI.logo(kind)
			local entry = LOGOS[kind]
			if not entry then
				return nil, 0, 0
			end
			if made[kind] == nil then
				made[kind] = false
				pcall(function()
					local path = "PotentHub/" .. kind .. "_v1.png"
					if not isfolder("PotentHub") then
						makefolder("PotentHub")
					end
					if not isfile(path) then
						writefile(path, decode(entry[3]))
					end
					made[kind] = getcustomasset(path)
				end)
			end
			return made[kind] or nil, entry[1], entry[2]
		end
	end

	-- Type. The menu carries its own typeface instead of using one of Roblox's built-in families:
	-- Fishstrap (and Bloxstrap) replace the font files those families point at, so every
	-- "rbxasset://fonts/families/..." name renders in the user's custom font (measured on this
	-- client: Oswald, Arcade, Source Sans and Builder Sans all came out the same 279 px wide).
	-- Families from the Creator Store are fetched by asset id and are not touched by that
	-- (Barlow 170 px, Inter 194 px for the same line).
	-- Barlow: built for road signs and dashboards, narrow enough that a setting's full name fits
	-- a column, with clear numerals. Inter is the stand-in if Barlow can't be fetched; if neither
	-- loads, the menu falls back to a built-in family and shrinks its text to the same widths.
	local Type = { own = false, scale = 1, name = "Builder Sans", family = "rbxasset://fonts/families/BuilderSans.json" }
	UI.type = Type
	do
		local textService = game:GetService("TextService")
		local REFERENCE = "Place units 0123456789"
		local WEIGHTS = { Enum.FontWeight.Regular, Enum.FontWeight.Medium, Enum.FontWeight.SemiBold, Enum.FontWeight.Bold }
		---Width of the reference line at 20 px, or nil if the family didn't load in time.
		local function width(family, weight, seconds)
			local result
			task.spawn(function()
				local ok, bounds = pcall(function()
					local params = Instance.new("GetTextBoundsParams")
					params.Text, params.Size, params.Width = REFERENCE, 20, 4000
					params.Font = Font.new(family, weight)
					return textService:GetTextBoundsAsync(params)
				end)
				result = ok and bounds.X or false
			end)
			local started = os.clock()
			while result == nil and os.clock() - started < seconds do
				task.wait(0.05)
			end
			return result or nil
		end
		-- { name, family, expected width of the reference line in Regular }
		local CANDIDATES = {
			{ "Barlow", "rbxassetid://12187372847", 170 },
			{ "Inter", "rbxassetid://12187365364", 194 },
		}
		Type.tried = {}
		if Config.MenuFont ~= "Roblox" then
			for _, candidate in ipairs(CANDIDATES) do
				local measured = width(candidate[2], WEIGHTS[1], 6)
				Type.tried[candidate[1]] = measured or "no answer"
				-- The right width means the real file arrived (a family that was swapped out or
				-- failed to load measures like the fallback).
				if measured and math.abs(measured - candidate[3]) / candidate[3] < 0.05 then
					for index = 2, #WEIGHTS do
						width(candidate[2], WEIGHTS[index], 4)
					end
					Type.own, Type.name, Type.family = true, candidate[1], candidate[2]
					break
				end
			end
		end
		if not Type.own then
			local measured = width(Type.family, WEIGHTS[1], 3)
			Type.tried.builtIn = measured or "no answer"
			Type.scale = measured and math.clamp(CANDIDATES[1][3] / measured, 0.72, 1) or 1
		end
	end
	local CODE = Font.new(Type.family, Enum.FontWeight.Regular)
	local CODE_MEDIUM = Font.new(Type.family, Enum.FontWeight.Medium)
	local CODE_BOLD = Font.new(Type.family, Enum.FontWeight.SemiBold)
	---A text size from the scale below, shrunk when the fallback font is wider than the design.
	local function px(size)
		return math.max(math.floor(size * Type.scale + 0.5), 9)
	end
	-- Type scale: 12 small print, 13 notes, 14 values, 15 names, 16 card titles, 19 status,
	-- 22 page titles, 24 figures. Notes and wrapped text sit at a line height of 1.2.
	local TEXT_SIZE = px(15)
	-- Spacing (px): 4 inside a control, 8 between a name and its control, 12 between rows,
	-- 16 inside a card, 20 around the page. Corners: 14 window, 10 cards, 7 controls.
	local WINDOW_WIDTH, WINDOW_HEIGHT, SIDEBAR, HEADER, GUTTER = 900, 640, 172, 70, 20

	local function readColor(key, default)
		local ok, color = pcall(Color3.fromHex, tostring(Config[key] or default))
		if not ok then
			Config[key] = default
			return Color3.fromHex(default)
		end
		return color
	end

	local function computeRoles()
		local roles = {}
		for _, entry in ipairs(THEME) do
			roles[entry.role] = readColor(entry.key, entry.default)
		end
		roles.Control = roles.Main:Lerp(roles.Font, 0.07)
		roles.Raised = roles.Main:Lerp(roles.Font, 0.13)
		roles.Muted = roles.Font:Lerp(roles.Main, 0.42)
		return roles
	end
	UI.roles = computeRoles()
	---Text / knob color that reads on top of the accent, whatever accent the theme picks.
	function UI.onAccent()
		local accent = UI.roles.Accent
		return (0.299 * accent.R + 0.587 * accent.G + 0.114 * accent.B) > 0.5 and UI.roles.Background or UI.roles.Font
	end

	-- The scripts' own custom rows use the palette constants: point them at the theme.
	local function syncConstants()
		local roles = UI.roles
		STEEL, PANEL, RAISED, LINE, TEXT, MUTED, GOLD = roles.Background, roles.Main, roles.Control, roles.Outline, roles.Font, roles.Muted, roles.Accent
		DISPLAY_FONT, TAB_FONT, BODY_FONT, BODY_BOLD = CODE_BOLD, CODE_MEDIUM, CODE, CODE_BOLD
	end

	-- A script may name the theme it wants to start on (GAME_THEME, set by its own layer). It is applied
	-- once; after that the person's own choice stands.
	local GAME_THEME = nil --@GAME_THEME@
	if type(GAME_THEME) == "table" and Config.GameThemeApplied ~= (GAME_THEME.stamp or GAME_THEME.name) then
		for key, value in pairs(GAME_THEME.colors) do
			Config[key] = value
		end
		Config.ThemeName, Config.UseDefaultTheme, Config.GameThemeApplied = GAME_THEME.name, false, GAME_THEME.stamp or GAME_THEME.name
	end
	-- Start on the shared default theme unless this script's colors were changed by hand.
	if Config.UseDefaultTheme ~= false then
		pcall(function()
			if isfile("PotentHub/default_theme.json") then
				local theme = httpService:JSONDecode(readfile("PotentHub/default_theme.json"))
				for _, entry in ipairs(THEME) do
					if type(theme[entry.key]) == "string" and pcall(Color3.fromHex, theme[entry.key]) then
						Config[entry.key] = theme[entry.key]
					end
				end
				UI.roles = computeRoles()
			end
		end)
	end
	syncConstants()

	local function create(class, props, children)
		local instance = Instance.new(class)
		for key, value in pairs(props or {}) do
			instance[key] = value
		end
		for _, child in ipairs(children or {}) do
			child.Parent = instance
		end
		return instance
	end
	UI.create = create

	UI.corner = function(radius)
		return create("UICorner", { CornerRadius = UDim.new(0, radius or 7) })
	end
	local function round(parent, radius)
		return create("UICorner", { CornerRadius = UDim.new(0, radius or 7), Parent = parent })
	end

	local function tween(instance, props, duration)
		tweenService:Create(instance, TweenInfo.new(duration or 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
	end
	UI.tween = tween

	local function stroke(parent, role)
		return create("UIStroke", { Color = UI.roles[role or "Outline"], Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent })
	end

	local function label(props)
		props.BackgroundTransparency = 1
		props.FontFace = props.FontFace or CODE
		props.TextSize = props.TextSize or TEXT_SIZE
		props.TextColor3 = props.TextColor3 or UI.roles.Font
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
		return create("TextLabel", props)
	end
	UI.label, UI.px = label, px
	---Text that wraps and grows downwards instead of being cut off.
	local function wrapped(props)
		props.AutomaticSize = Enum.AutomaticSize.Y
		props.TextWrapped = true
		props.LineHeight = props.LineHeight or 1.2
		props.TextYAlignment = Enum.TextYAlignment.Top
		return label(props)
	end
	UI.wrapped = wrapped

	-- Only with the fallback font (a custom one may be much wider than the design): one-line
	-- text that doesn't fit its box scales down instead of being cut.
	function UI.fitText(object)
		if Type.own or not (object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox")) then
			return
		end
		if object.AutomaticSize ~= Enum.AutomaticSize.None or object.TextScaled or object.TextWrapped or object:FindFirstChildOfClass("UITextSizeConstraint") then
			return
		end
		local designed = object.TextSize
		object.TextScaled = true
		create("UITextSizeConstraint", { MaxTextSize = designed, MinTextSize = 8, Parent = object })
	end

	-- Small marks drawn from bars, so no glyph depends on what a font happens to carry.
	---kind: "down", "up", "cross", "check". Returns the holder; recolor with UI.tint(holder, color).
	local function icon(parent, kind, size, color, props)
		local holder = create("Frame", { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
		for key, value in pairs(props or {}) do
			holder[key] = value
		end
		local function bar(length, angle, x, y)
			local line = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x, y),
				Size = UDim2.fromOffset(math.floor(length * size + 0.5), 2),
				Rotation = angle,
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Parent = holder,
			})
			round(line, 1)
		end
		if kind == "cross" then
			bar(0.8, 45, 0.5, 0.5)
			bar(0.8, -45, 0.5, 0.5)
		elseif kind == "down" then
			bar(0.5, 45, 0.34, 0.5)
			bar(0.5, -45, 0.66, 0.5)
		elseif kind == "up" then
			bar(0.5, -45, 0.34, 0.5)
			bar(0.5, 45, 0.66, 0.5)
		elseif kind == "check" then
			bar(0.38, 45, 0.3, 0.62)
			bar(0.7, -50, 0.62, 0.48)
		end
		return holder
	end
	UI.icon = icon
	function UI.tint(holder, color)
		for _, child in ipairs(holder:GetChildren()) do
			if child:IsA("Frame") then
				child.BackgroundColor3 = color
			end
		end
	end

	local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
	do
		local old = guiParent:FindFirstChild("BloxFruitsUI")
		if old then
			old:Destroy()
		end
	end
	local screenGui = create("ScreenGui", {
		Name = "BloxFruitsUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 50,
	})
	UI.screenGui, UI.guiParent = screenGui, guiParent
	BeyRivals.gui = screenGui
	table.insert(BeyRivals.connections, screenGui.DescendantAdded:Connect(function(object)
		task.defer(function()
			pcall(UI.fitText, object)
			pcall(UI.classify, object)
		end)
	end))

	local panel, tabBar, content
	do
		local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
		-- Small screens: the whole window scales down instead of hanging off the edge.
		local windowScale = math.clamp(math.min((viewport.X - 24) / WINDOW_WIDTH, (viewport.Y - 24) / WINDOW_HEIGHT), 0.6, 1)
		-- First run: centered. After that: wherever it was last dragged to (kept on screen).
		local position = UDim2.new(0.5, -WINDOW_WIDTH * windowScale / 2, 0.5, -WINDOW_HEIGHT * windowScale / 2)
		if type(Config.WindowX) == "number" and type(Config.WindowY) == "number" and Config.WindowX >= 0 and Config.WindowY >= 0 then
			position = UDim2.fromOffset(math.clamp(Config.WindowX, 0, math.max(viewport.X - 160, 0)), math.clamp(Config.WindowY, 0, math.max(viewport.Y - 80, 0)))
		end
		panel = create("Frame", {
			Name = "Panel",
			Position = position,
			Size = UDim2.fromOffset(WINDOW_WIDTH, WINDOW_HEIGHT),
			BackgroundColor3 = UI.roles.Background,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Parent = screenGui,
		}, { create("UIScale", { Scale = windowScale }) })
		round(panel, 14)
		stroke(panel, "Outline")
		UI.panel = panel
		BeyRivals.panel = panel
		-- Old spinning marks are gone; scripts that still rotate one get an invisible frame.
		UI.mark = create("Frame", { Visible = false, Parent = panel })

		-- Left side: what this is, then the pages in three groups.
		local side = create("Frame", { Name = "Side", Size = UDim2.new(0, SIDEBAR, 1, 0), BackgroundTransparency = 1, Parent = panel })
		create("Frame", { Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = UI.roles.Outline, BorderSizePixel = 0, Parent = side })
		local brand = create("Frame", { Size = UDim2.new(1, 0, 0, HEADER), BackgroundTransparency = 1, Parent = side })
		local brandShift = 0
		do
			local image, wide, high = UI.logo("mark")
			if image then
				local size = 34
				create("ImageLabel", { Name = "Logo", Position = UDim2.fromOffset(GUTTER - 2, 19), Size = UDim2.fromOffset(math.floor(size * wide / high + 0.5), size), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit, Parent = brand })
				brandShift = math.floor(size * wide / high + 0.5) + 6
			end
		end
		label({ Position = UDim2.fromOffset(GUTTER + brandShift, 17), Size = UDim2.new(1, -GUTTER - 8 - brandShift, 0, 20), Text = "Blox Fruits", FontFace = CODE_BOLD, TextSize = px(16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = brand })
		label({ Position = UDim2.fromOffset(GUTTER + brandShift, 38), Size = UDim2.new(1, -GUTTER - 8 - brandShift, 0, 16), Text = "Potent Hub " .. tostring(BeyRivals.VERSION), TextSize = px(12), TextColor3 = UI.roles.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Parent = brand })
		tabBar = create("ScrollingFrame", {
			Position = UDim2.fromOffset(10, HEADER),
			Size = UDim2.new(1, -20, 1, -HEADER - 44),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Parent = side,
		}, { create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) })
		UI.keyHint = label({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, GUTTER, 1, -14),
			Size = UDim2.new(1, -GUTTER - 8, 0, 16),
			Text = "",
			TextSize = px(12),
			TextColor3 = UI.roles.Muted,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = side,
		})

		-- Top strip: the one place that answers "what is it doing?". Big line = the script's
		-- status; under it the level and wave (or what it will join next); on the right two
		-- figures for the session; along its bottom edge the base's health during a match.
		local now = create("Frame", {
			Name = "Now",
			Position = UDim2.fromOffset(SIDEBAR + 1, 0),
			Size = UDim2.new(1, -SIDEBAR - 1, 0, HEADER),
			BackgroundTransparency = 1,
			Parent = panel,
		})
		create("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = UI.roles.Outline, BorderSizePixel = 0, Parent = now })
		local nowDot = create("Frame", { Position = UDim2.fromOffset(GUTTER, 22), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = UI.roles.Muted, BorderSizePixel = 0, Parent = now })
		round(nowDot, 4)
		UI.statusLabel = label({
			Position = UDim2.fromOffset(GUTTER + 18, 13),
			Size = UDim2.new(1, -GUTTER - 18 - 250, 0, 26),
			Text = "",
			FontFace = CODE_BOLD,
			TextSize = px(19),
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = now,
		})
		local nowSub = label({
			Position = UDim2.fromOffset(GUTTER + 18, 39),
			Size = UDim2.new(1, -GUTTER - 18 - 250, 0, 18),
			Text = "",
			TextSize = px(13),
			TextColor3 = UI.roles.Muted,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = now,
		})
		local function nowStat(offset)
			local value = label({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -offset, 0, 13),
				Size = UDim2.fromOffset(110, 26),
				Text = "0",
				FontFace = CODE_BOLD,
				TextSize = px(19),
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = now,
			})
			local caption = label({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -offset, 0, 39),
				Size = UDim2.fromOffset(110, 18),
				Text = "",
				TextSize = px(13),
				TextColor3 = UI.roles.Muted,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = now,
			})
			return value, caption
		end
		local statB, captionB = nowStat(GUTTER)
		local statA, captionA = nowStat(GUTTER + 120)
		local healthTrack = create("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = UI.roles.Control, BorderSizePixel = 0, Visible = false, Parent = now })
		local healthFill = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.roles.Accent, BorderSizePixel = 0, Parent = healthTrack })
		---Feed the strip. info: sub, busy, health (base health fraction, nil outside a match),
		---figures = { { value, caption }, { value, caption } }.
		function UI.setNow(info)
			nowSub.Text = info.sub or ""
			nowDot.BackgroundColor3 = info.busy and UI.roles.Accent or UI.roles.Muted
			local figures = info.figures or {}
			statA.Text, captionA.Text = tostring(figures[1] and figures[1][1] or ""), tostring(figures[1] and figures[1][2] or "")
			statB.Text, captionB.Text = tostring(figures[2] and figures[2][1] or ""), tostring(figures[2] and figures[2][2] or "")
			healthTrack.Visible = info.health ~= nil
			if info.health then
				healthFill.Size = UDim2.fromScale(math.clamp(info.health, 0, 1), 1)
			end
		end

		-- The window moves by its top strip or by the name in the corner.
		do
			local dragging, dragStart, startPosition = false, nil, nil
			for _, handle in ipairs({ now, brand }) do
				handle.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						dragging, dragStart, startPosition = true, input.Position, panel.Position
					end
				end)
			end
			table.insert(BeyRivals.connections, userInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					local delta = input.Position - dragStart
					panel.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
				end
			end))
			table.insert(BeyRivals.connections, userInputService.InputEnded:Connect(function(input)
				if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and dragging then
					dragging = false
					-- AbsolutePosition is measured under the top bar; the window ignores the inset.
					local inset = game:GetService("GuiService"):GetGuiInset()
					Config.WindowX = math.floor(panel.AbsolutePosition.X + inset.X)
					Config.WindowY = math.floor(panel.AbsolutePosition.Y + inset.Y)
				end
			end))
		end

		content = create("Frame", {
			Position = UDim2.fromOffset(SIDEBAR + 1, HEADER),
			Size = UDim2.new(1, -SIDEBAR - 1, 1, -HEADER),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Parent = panel,
		})
	end

	local pages, tabButtons = {}, {}
	UI.pages, UI.tabButtons = pages, tabButtons

	local layoutOrder = 0
	function UI.nextOrder()
		layoutOrder += 1
		return layoutOrder
	end

	function UI.refreshAll()
		for _, refresh in ipairs(UI.refreshers) do
			pcall(refresh)
		end
	end

	---A card. side: "left", "right", "full" (above the columns) or "bottom" (under them).
	---note: one muted line under the title.
	local function newBox(page, title, side, note)
		local columns = UI.columns[page]
		if side ~= "left" and side ~= "right" and side ~= "full" and side ~= "bottom" then
			side = columns.height.left <= columns.height.right and "left" or "right"
		end
		local box = create("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = UI.roles.Main,
			BorderSizePixel = 0,
			LayoutOrder = UI.nextOrder(),
			Parent = columns[side],
		})
		round(box, 10)
		stroke(box, "Outline")
		local body = create("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = box,
		}, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }),
			create("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
		})
		if columns.height[side] then
			columns.height[side] += 44
		end
		UI.current[page] = { body = body, side = side, box = box }
		if title and title ~= "" then
			-- (No list layout here: a "?" may be put beside the title.)
			local head = create("Frame", { Name = "Head", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = UI.nextOrder(), Parent = body })
			label({ Name = "Title", Size = UDim2.new(1, 0, 0, 20), Text = title, FontFace = CODE_BOLD, TextSize = px(16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = head })
			if note and note ~= "" then
				wrapped({ Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, 0, 0, 16), Text = note, TextSize = px(13), TextColor3 = UI.roles.Muted, Parent = head })
			end
			if columns.height[side] then
				columns.height[side] += 30
			end
		end
		return body
	end

	---Where the next control on this page goes (a new untitled card if none is open).
	local function slot(page, height)
		local current = UI.current[page] or { body = newBox(page) }
		current = UI.current[page]
		if UI.columns[page].height[current.side] then
			UI.columns[page].height[current.side] += (height or 24) + 12
		end
		return current.body
	end
	UI.slot = slot

	---A page. about: one or two sentences under its title. group: its heading in the page list.
	function UI.makePage(name, about, group)
		local page = create("ScrollingFrame", {
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = UI.roles.Outline,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Visible = false,
			Parent = content,
		}, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 14) }),
			create("UIPadding", { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, GUTTER), PaddingLeft = UDim.new(0, GUTTER), PaddingRight = UDim.new(0, GUTTER) }),
		})
		local intro = create("Frame", { Name = "Intro", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = page }, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
		})
		label({ Size = UDim2.new(1, 0, 0, 28), Text = name, FontFace = CODE_BOLD, TextSize = px(22), LayoutOrder = 1, Parent = intro })
		if about and about ~= "" then
			wrapped({ Size = UDim2.new(1, 0, 0, 18), Text = about, TextSize = px(14), TextColor3 = UI.roles.Muted, LayoutOrder = 2, Parent = intro })
		end
		local full = create("Frame", { Name = "Full", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Visible = false, Parent = page }, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 14) }),
		})
		full.ChildAdded:Connect(function()
			full.Visible = true
		end)
		local holder = create("Frame", { Name = "Columns", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3, Parent = page })
		local function column(x)
			return create("Frame", {
				Position = UDim2.new(x, x == 0 and 0 or 7, 0, 0),
				Size = UDim2.new(0.5, -7, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Parent = holder,
			}, {
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 14) }),
				create("UIPadding", { PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 1), PaddingTop = UDim.new(0, 1) }),
			})
		end
		local left, right = column(0), column(0.5)
		local bottom = create("Frame", { Name = "Bottom", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 4, Visible = false, Parent = page }, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 14) }),
		})
		bottom.ChildAdded:Connect(function()
			bottom.Visible = true
		end)
		UI.columns[page] = { left = left, right = right, full = full, bottom = bottom, intro = intro, height = { left = 0, right = 0 } }
		-- Custom rows that a script parents straight to the page land in the open card.
		page.ChildAdded:Connect(function(child)
			if child ~= intro and child ~= full and child ~= holder and child ~= bottom and child:IsA("GuiObject") then
				task.defer(function()
					if child.Parent == page then
						child.Parent = slot(page, child.AbsoluteSize.Y > 0 and child.AbsoluteSize.Y or 24)
					end
				end)
			end
		end)
		pages[name] = page
		table.insert(UI.order, name)
		UI.groups[name] = group or "More"
		return page
	end

	function UI.selectTab(name)
		if not pages[name] then
			return
		end
		for pageName, page in pairs(pages) do
			page.Visible = pageName == name
		end
		for buttonName, tabButton in pairs(tabButtons) do
			local active = buttonName == name
			tabButton.BackgroundColor3 = UI.roles.Main
			tabButton.BackgroundTransparency = active and 0 or 1
			tabButton.TextColor3 = active and UI.roles.Font or UI.roles.Muted
			tabButton.FontFace = active and CODE_BOLD or CODE_MEDIUM
			local bar = tabButton:FindFirstChild("Bar")
			if bar then
				bar.BackgroundColor3 = UI.roles.Accent
				bar.Visible = active
			end
		end
		UI.activeTab = name
		UI.showTip(nil)
	end

	function UI.makeTab(name, order)
		local tabButton = create("TextButton", {
			Name = name,
			Size = UDim2.new(1, 0, 0, 30),
			BackgroundColor3 = UI.roles.Main,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			FontFace = CODE_MEDIUM,
			Text = name,
			TextSize = px(15),
			TextColor3 = UI.roles.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false,
			LayoutOrder = order or 0,
			Parent = tabBar,
		}, { create("UIPadding", { PaddingLeft = UDim.new(0, 14) }) })
		round(tabButton, 7)
		local bar = create("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -8, 0.5, 0), Size = UDim2.fromOffset(3, 14), BackgroundColor3 = UI.roles.Accent, BorderSizePixel = 0, Visible = false, Parent = tabButton })
		round(bar, 2)
		tabButtons[name] = tabButton
		tabButton.MouseEnter:Connect(function()
			if UI.activeTab ~= name then
				tabButton.TextColor3 = UI.roles.Font
			end
		end)
		tabButton.MouseLeave:Connect(function()
			if UI.activeTab ~= name then
				tabButton.TextColor3 = UI.roles.Muted
			end
		end)
		tabButton.MouseButton1Click:Connect(function()
			UI.selectTab(name)
		end)
		return tabButton
	end
	---The heading of a group of pages in the list.
	function UI.makeGroup(name, order)
		local caption = label({ Size = UDim2.new(1, 0, 0, order > 1 and 32 or 20), Text = name, FontFace = Font.new(Type.family, Enum.FontWeight.Bold), TextSize = px(12), TextColor3 = UI.roles.Muted, TextYAlignment = Enum.TextYAlignment.Bottom, LayoutOrder = order, Parent = tabBar })
		create("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingBottom = UDim.new(0, 5), Parent = caption })
		return caption
	end

	-- Longer explanations sit behind a "?" beside the control they explain and show while the
	-- cursor is on it. What a control does in a line is written under its name instead.
	UI.lastRow = {}
	function UI.showTip(text)
		local tip = UI.tipFrame
		if not tip then
			tip = create("TextLabel", {
				Name = "PotentTip",
				Size = UDim2.fromOffset(300, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = UI.roles.Raised,
				BorderSizePixel = 0,
				FontFace = CODE,
				TextSize = px(14),
				LineHeight = 1.2,
				TextColor3 = UI.roles.Font,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Visible = false,
				ZIndex = 200,
				Parent = screenGui,
			}, {
				create("UICorner", { CornerRadius = UDim.new(0, 8) }),
				create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
				create("UIStroke", { Color = UI.roles.Outline, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			})
			UI.tipFrame = tip
		end
		if not text or text == "" then
			tip.Visible = false
			return
		end
		tip.Text = text
		local mouse = userInputService:GetMouseLocation()
		local view = screenGui.AbsoluteSize
		local x = mouse.X + 16
		if x + 310 > view.X then
			x = mouse.X - 316
		end
		tip.Position = UDim2.fromOffset(math.max(x, 4), math.clamp(mouse.Y + 18, 4, math.max(view.Y - math.max(tip.AbsoluteSize.Y, 140) - 4, 4)))
		tip.Visible = true
	end
	---Put a "?" on a row. `spot` = { position (UDim2, anchored at its right edge), row, caption }.
	function UI.attachTip(spot, text)
		if spot.icon then
			spot.text = spot.text .. "\n\n" .. text
			return spot
		end
		spot.text = text
		local caption = spot.caption
		if caption then
			-- Leave room for the "?" beside the name.
			caption.Size = UDim2.new(caption.Size.X.Scale, caption.Size.X.Offset - 26, caption.Size.Y.Scale, caption.Size.Y.Offset)
		end
		local mark = create("TextLabel", {
			Name = "Tip",
			AnchorPoint = Vector2.new(1, 0),
			Position = spot.position,
			Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			FontFace = CODE_BOLD,
			Text = "?",
			TextSize = px(13),
			TextColor3 = UI.roles.Muted,
			TextXAlignment = Enum.TextXAlignment.Center,
			Active = true,
			ZIndex = 3,
			Parent = spot.row,
		}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local ring = stroke(mark, "Outline")
		spot.icon = mark
		mark.MouseEnter:Connect(function()
			ring.Color = UI.roles.Accent
			mark.TextColor3 = UI.roles.Font
			UI.showTip(spot.text)
		end)
		mark.MouseMoved:Connect(function()
			UI.showTip(spot.text)
		end)
		mark.MouseLeave:Connect(function()
			ring.Color = UI.roles.Outline
			mark.TextColor3 = UI.roles.Muted
			UI.showTip(nil)
		end)
		return spot
	end
	---A "?" beside the title of the open card.
	function UI.cardTip(page, text)
		local current = UI.current[page]
		local head = current and current.body:FindFirstChild("Head")
		if head then
			UI.attachTip({ row = head, position = UDim2.new(1, 0, 0, 1), caption = head:FindFirstChild("Title") }, text)
		end
	end
	---Builders call this so the hint that follows knows which row it explains.
	---`whole`: the full row when `row` is only its top line (so a mode gate can hide all of it).
	function UI.markRow(page, row, position, captionLabel, whole)
		UI.lastRow[page] = { row = row, position = position, body = (whole or row).Parent, caption = captionLabel, whole = whole }
	end

	---The left part of a row: its name and, under it, one short note. `reserve` px stay free on
	---the right for the control. Returns the holder and the note label (nil without a note).
	local function caption(row, text, note, reserve)
		local holder = create("Frame", {
			Name = "Caption",
			Size = UDim2.new(1, -(reserve or 0), 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = row,
		}, { create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) })
		local name = wrapped({ Name = "Name", Size = UDim2.new(1, 0, 0, 20), Text = text, FontFace = CODE_MEDIUM, LayoutOrder = 1, Parent = holder })
		local noteLabel
		if note and note ~= "" then
			noteLabel = wrapped({ Name = "Note", Size = UDim2.new(1, 0, 0, 16), Text = note, TextSize = px(13), TextColor3 = UI.roles.Muted, LayoutOrder = 2, Parent = holder })
		end
		return holder, noteLabel, name
	end

	-- Controls. Every builder takes the page; heading() opens a new card.
	function UI.heading(page, text, side, note)
		newBox(page, text, side, note)
		UI.lastRow[page] = nil
	end

	---A row in the open card. Grows with its content; `height` is its least height.
	function UI.rowBase(page, height, clickable)
		local row = create(clickable and "TextButton" or "Frame", {
			Size = UDim2.new(1, 0, 0, height),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = UI.nextOrder(),
			Parent = slot(page, height),
		})
		if clickable then
			row.Text = ""
			row.AutoButtonColor = false
		end
		return row
	end

	function UI.rowLabel(row, text, y, width)
		return label({
			Position = UDim2.fromOffset(0, y or 0),
			Size = width or UDim2.new(1, -110, 0, y and 20 or row.Size.Y.Offset),
			Text = text,
			Parent = row,
		})
	end

	---On / off switch: the name (and a note) on the left, a pill on the right that slides and
	---fills when on.
	function UI.toggle(page, text, key, note)
		local row = UI.rowBase(page, 22, true)
		local holder, _, name = caption(row, text, note, 50)
		UI.markRow(page, row, UDim2.new(1, -46, 0, 2), holder)
		local track = create("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 1),
			Size = UDim2.fromOffset(36, 20),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			Parent = row,
		})
		round(track, 10)
		local outline = stroke(track, "Outline")
		local knob = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = UI.roles.Muted,
			BorderSizePixel = 0,
			Parent = track,
		})
		round(knob, 7)
		local shown
		local function refresh()
			local on = Config[key] and true or false
			local quick = (shown == nil or shown == on) and 0 or 0.14
			shown = on
			tween(track, { BackgroundColor3 = on and UI.roles.Accent or UI.roles.Control }, quick)
			tween(knob, { Position = UDim2.new(0, on and 19 or 3, 0.5, 0), BackgroundColor3 = on and UI.onAccent() or UI.roles.Muted }, quick)
			outline.Color = on and UI.roles.Accent or UI.roles.Outline
			name.TextColor3 = on and UI.roles.Font or UI.roles.Font:Lerp(UI.roles.Muted, 0.5)
		end
		row.MouseButton1Click:Connect(function()
			Config[key] = not Config[key]
			UI.refreshAll()
		end)
		table.insert(UI.refreshers, refresh)
		if type(BeyRivals.toggleRefreshers) == "table" then
			table.insert(BeyRivals.toggleRefreshers, refresh)
		end
		refresh()
		return row
	end

	function UI.slider(page, text, key, minValue, maxValue, step, format, note)
		local row = UI.rowBase(page, 44, false)
		create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = row })
		local top = create("Frame", { Size = UDim2.new(1, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = row })
		local holder = caption(top, text, note, 84)
		UI.markRow(page, top, UDim2.new(1, -80, 0, 2), holder, row)
		local valueLabel = label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(78, 20),
			TextXAlignment = Enum.TextXAlignment.Right,
			FontFace = CODE_BOLD,
			TextSize = px(14),
			Text = "",
			Parent = top,
		})
		-- Tall invisible hit area around a thin track: easy to grab, light to look at.
		local hit = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = 2,
			Parent = row,
		})
		local track = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 7, 0.5, 0),
			Size = UDim2.new(1, -14, 0, 4),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			Parent = hit,
		})
		round(track, 2)
		local fill = create("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = UI.roles.Accent, BorderSizePixel = 0, Parent = track })
		round(fill, 2)
		local knob = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = UI.roles.Font,
			BorderSizePixel = 0,
			Parent = track,
		})
		round(knob, 7)
		local function refresh()
			local fraction = math.clamp((Config[key] - minValue) / (maxValue - minValue), 0, 1)
			fill.Size = UDim2.new(fraction, 0, 1, 0)
			knob.Position = UDim2.fromScale(fraction, 0.5)
			valueLabel.Text = format(Config[key])
		end
		local dragging = false
		local function setFromX(x)
			local fraction = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local value = minValue + fraction * (maxValue - minValue)
			Config[key] = math.clamp(math.floor(value / step + 0.5) * step, minValue, maxValue)
			refresh()
		end
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setFromX(input.Position.X)
			end
		end)
		table.insert(BeyRivals.connections, userInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setFromX(input.Position.X)
			end
		end))
		table.insert(BeyRivals.connections, userInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))
		table.insert(UI.refreshers, refresh)
		refresh()
		return row
	end

	---Pick one of a few: the chosen option is a filled pill, the rest are plain words.
	---`names` maps an option to the word shown for it.
	function UI.segmented(page, text, key, options, note, names)
		local hasLabel = text ~= nil and text ~= ""
		local row = UI.rowBase(page, 32, false)
		create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), Parent = row })
		if hasLabel then
			local top = create("Frame", { Size = UDim2.new(1, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = row })
			local holder = caption(top, text, note, 0)
			UI.markRow(page, top, UDim2.new(1, 0, 0, 2), holder, row)
		end
		local group = create("Frame", {
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			LayoutOrder = 2,
			Parent = row,
		}, {
			create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
			create("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }),
		})
		round(group, 8)
		local buttons = {}
		local function refresh()
			for option, optionButton in pairs(buttons) do
				local active = Config[key] == option
				optionButton.BackgroundColor3 = UI.roles.Accent
				optionButton.BackgroundTransparency = active and 0 or 1
				optionButton.TextColor3 = active and UI.onAccent() or UI.roles.Muted
				optionButton.FontFace = active and CODE_BOLD or CODE_MEDIUM
			end
		end
		for index, option in ipairs(options) do
			local optionButton = create("TextButton", {
				Size = UDim2.new(1 / #options, -2 + 2 / #options, 1, 0),
				BackgroundColor3 = UI.roles.Accent,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				FontFace = CODE_MEDIUM,
				Text = tostring(names and names[option] or option),
				TextSize = px(14),
				TextColor3 = UI.roles.Muted,
				TextTruncate = Enum.TextTruncate.AtEnd,
				AutoButtonColor = false,
				LayoutOrder = index,
				Parent = group,
			})
			round(optionButton, 6)
			buttons[option] = optionButton
			optionButton.MouseEnter:Connect(function()
				if Config[key] ~= option then
					optionButton.TextColor3 = UI.roles.Font
				end
			end)
			optionButton.MouseLeave:Connect(function()
				if Config[key] ~= option then
					optionButton.TextColor3 = UI.roles.Muted
				end
			end)
			optionButton.MouseButton1Click:Connect(function()
				Config[key] = option
				UI.refreshAll()
			end)
		end
		table.insert(UI.refreshers, refresh)
		if type(BeyRivals.segmentRefreshers) == "table" then
			table.insert(BeyRivals.segmentRefreshers, refresh)
		end
		refresh()
		return row
	end

	---A longer explanation for the row above (a "?" beside it). With no row above, a plain note.
	function UI.hint(page, text)
		local last = UI.lastRow[page]
		if text ~= "" and last and UI.current[page] and last.body == UI.current[page].body and last.row.Parent then
			UI.attachTip(last, text)
			-- Callers may keep the label and rewrite it: the "?" follows.
			local proxy = label({ Size = UDim2.new(), Text = text, Visible = false, Parent = last.row })
			proxy:GetPropertyChangedSignal("Text"):Connect(function()
				last.text = proxy.Text
			end)
			return proxy
		end
		return UI.note(page, text)
	end
	---A muted line of small print in the open card.
	function UI.note(page, text)
		return wrapped({
			Size = UDim2.new(1, 0, 0, 16),
			Text = text,
			TextSize = px(13),
			TextColor3 = UI.roles.Muted,
			LayoutOrder = UI.nextOrder(),
			Parent = slot(page, 18),
		})
	end

	---A line (or block) of live text in the open card.
	function UI.infoLine(page, height)
		local tall = (height or 20) > 20
		return label({
			Size = UDim2.new(1, 0, 0, tall and 18 or 20),
			AutomaticSize = tall and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
			Text = "",
			TextSize = px(14),
			LineHeight = 1.2,
			TextWrapped = tall,
			TextTruncate = tall and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = UI.nextOrder(),
			Parent = slot(page, height or 20),
		})
	end

	---A "name ........ value" line; returns the value label.
	function UI.kv(page, name)
		local row = UI.rowBase(page, 20, false)
		label({ Size = UDim2.new(0.44, 0, 0, 20), Text = name, TextColor3 = UI.roles.Muted, TextSize = px(14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		return label({ Position = UDim2.fromScale(0.44, 0), Size = UDim2.new(0.56, 0, 0, 20), Text = "", FontFace = CODE_MEDIUM, TextSize = px(14), TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
	end
	---A grid of figures (big value over its name); returns name -> value label.
	function UI.tiles(page, names, perRow)
		perRow = perRow or 2
		local rows = math.ceil(#names / perRow)
		local grid = UI.rowBase(page, rows * 60 + (rows - 1) * 8, false)
		grid.AutomaticSize = Enum.AutomaticSize.None
		UI.grid(grid, perRow, 8, 60)
		local values = {}
		for index, name in ipairs(names) do
			local tile = create("Frame", { BackgroundColor3 = UI.roles.Control, BorderSizePixel = 0, LayoutOrder = index, Parent = grid }, { create("UICorner", { CornerRadius = UDim.new(0, 8) }) })
			values[name] = label({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 26), Text = "0", FontFace = CODE_BOLD, TextSize = px(22), TextTruncate = Enum.TextTruncate.AtEnd, Parent = tile })
			label({ Position = UDim2.fromOffset(12, 35), Size = UDim2.new(1, -24, 0, 16), Text = name, TextSize = px(13), TextColor3 = UI.roles.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Parent = tile })
		end
		return values
	end
	---A stack of rows that is rebuilt whenever its content changes (banner odds, drop tables).
	---Returns set(rows). A row is one of:
	---  { title = "Summer 2026", right = "150 Summer Pearls a pull" }   group heading
	---  { name = "Phoenix", value = "0.25%", extra = "1 in 400", accent = true, tick = true }
	---  { note = "..." }                                               wrapped small print
	---  { gap = true }
	function UI.list(page)
		local body = slot(page, 80)
		local holder = create("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = UI.nextOrder(),
			Parent = body,
		}, { create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }) })
		-- A hint() after the list becomes a "?" at the end of the card's title.
		local head = body:FindFirstChild("Head")
		if head then
			UI.markRow(page, head, UDim2.new(1, 0, 0, 1), head:FindFirstChild("Title"))
		end
		local signature
		return function(rows)
			local now = httpService:JSONEncode(rows)
			if now == signature then
				return
			end
			signature = now
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			for index, row in ipairs(rows) do
				if row.gap then
					create("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundTransparency = 1, LayoutOrder = index, Parent = holder })
				elseif row.bar then
					-- A progress bar (0 to 1) under the row before it; green once full.
					local track = create("Frame", { Size = UDim2.new(1, 0, 0, row.tall and 8 or 5), BackgroundColor3 = UI.roles.Control, BorderSizePixel = 0, LayoutOrder = index, Parent = holder }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
					local share = math.clamp(tonumber(row.bar) or 0, 0, 1)
					if share > 0 then
						local fill = create("Frame", { Size = UDim2.fromScale(share, 1), BackgroundColor3 = share >= 1 and WIN or UI.roles.Accent, BorderSizePixel = 0, Parent = track }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
						if share >= 1 then
							fill:SetAttribute("NoTheme", true)
						end
					end
				elseif row.title then
					local head = create("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = index, Parent = holder }, {
						create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
					})
					label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = row.title, FontFace = CODE_BOLD, TextSize = px(14), LayoutOrder = 1, Parent = head })
					create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = label({ Size = UDim2.new(0, 0, 1, 0), Text = row.right or "", TextSize = px(13), TextColor3 = UI.roles.Muted, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, Parent = head }) })
				elseif row.note then
					wrapped({ Size = UDim2.new(1, 0, 0, 16), Text = row.note, TextSize = px(13), TextColor3 = UI.roles.Muted, LayoutOrder = index, Parent = holder })
				else
					local line = create("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = UI.roles.Control, BorderSizePixel = 0, LayoutOrder = index, Parent = holder }, {
						create("UICorner", { CornerRadius = UDim.new(0, 6) }),
						create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
						create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
					})
					if row.accent then
						create("Frame", { Size = UDim2.fromOffset(3, 14), BackgroundColor3 = UI.roles.Accent, BorderSizePixel = 0, LayoutOrder = 1, Parent = line }, { create("UICorner", { CornerRadius = UDim.new(0, 2) }) })
					end
					local name = label({ Size = UDim2.new(0, 0, 1, 0), Text = tostring(row.name), TextSize = px(14), FontFace = row.accent and CODE_MEDIUM or CODE, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, Parent = line })
					create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = name })
					if row.tick then
						icon(line, "check", 12, WIN, { LayoutOrder = 3 }):SetAttribute("NoTheme", true)
					end
					if row.extra then
						label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = row.extra, TextSize = px(13), TextColor3 = UI.roles.Muted, LayoutOrder = 4, Parent = line })
					end
					if row.value then
						label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = row.value, TextSize = px(14), FontFace = CODE_MEDIUM, TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = 5, Parent = line })
					end
				end
			end
		end
	end

	---Unfolding option list under a row (scrolls past 8 options).
	local function optionList(row, onChoose)
		local list = create("ScrollingFrame", {
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = UI.roles.Outline,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
			LayoutOrder = UI.nextOrder(),
			Parent = row.Parent,
		}, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
			create("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8) }),
		})
		round(list, 7)
		stroke(list, "Outline")
		local function fill(entries)
			for _, child in ipairs(list:GetChildren()) do
				if child:IsA("TextButton") then
					child:Destroy()
				end
			end
			for index, entry in ipairs(entries) do
				local item = create("TextButton", {
					Size = UDim2.new(1, 0, 0, 28),
					BackgroundColor3 = UI.roles.Raised,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					FontFace = entry.current and CODE_BOLD or CODE,
					Text = tostring(entry.text),
					TextSize = px(14),
					TextColor3 = entry.current and UI.roles.Accent or UI.roles.Font,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					AutoButtonColor = false,
					LayoutOrder = index,
					Parent = list,
				}, { create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
				round(item, 5)
				item.MouseEnter:Connect(function()
					item.BackgroundTransparency = 0
				end)
				item.MouseLeave:Connect(function()
					item.BackgroundTransparency = 1
				end)
				item.MouseButton1Click:Connect(function()
					list.Visible = false
					onChoose(entry.value)
				end)
			end
			list.Size = UDim2.new(1, 0, 0, math.min(#entries, 8) * 30 + 6)
		end
		return list, fill
	end

	---The box of a drop-down: its value and a mark that it opens.
	local function valueBox(row)
		local box = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = 2,
			Parent = row,
		})
		round(box, 7)
		local outline = stroke(box, "Outline")
		box.MouseEnter:Connect(function()
			outline.Color = UI.roles.Muted
		end)
		box.MouseLeave:Connect(function()
			outline.Color = UI.roles.Outline
		end)
		local value = label({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -38, 1, 0), Text = "", TextSize = px(14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
		icon(box, "down", 12, UI.roles.Muted, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -11, 0.5, 0) })
		return box, value
	end
	---The shared body of both drop-downs: name (and note) above, the box under it.
	local function dropRow(page, text, note)
		local row = UI.rowBase(page, 56, false)
		create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), Parent = row })
		local top = create("Frame", { Size = UDim2.new(1, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = row })
		local holder = caption(top, text, note, 0)
		UI.markRow(page, top, UDim2.new(1, 0, 0, 2), holder, row)
		return row
	end

	---Pick-one drop-down for lists of option tables ({ ..., name =, current = }).
	function UI.cycler(page, text, getOptions, getLabel, onPick, note)
		local row = dropRow(page, text, note)
		local box, value = valueBox(row)
		local function refresh()
			value.Text = tostring(getLabel())
		end
		local list, fill = optionList(row, function(option)
			onPick(option)
			UI.refreshAll()
		end)
		box.MouseButton1Click:Connect(function()
			list.Visible = not list.Visible
			if list.Visible then
				local entries = {}
				for _, option in ipairs(getOptions()) do
					local name = option.name or option.label or option.id or option.uid or option.slot
					table.insert(entries, { text = (name == "" or name == nil) and "None" or name, value = option, current = option.current })
				end
				fill(entries)
			end
		end)
		table.insert(UI.refreshers, refresh)
		refresh()
		return refresh
	end

	---Drop-down over plain string options.
	function UI.dropdown(page, text, getOptions, getValue, onPick, note)
		local row = dropRow(page, text, note)
		local box, value = valueBox(row)
		local function refresh()
			value.Text = tostring(getValue() or "None")
		end
		local list, fill = optionList(row, function(option)
			onPick(option)
			UI.refreshAll()
		end)
		box.MouseButton1Click:Connect(function()
			list.Visible = not list.Visible
			if list.Visible then
				local entries = {}
				-- An option is a string, or { text = what the row shows, value = what is picked }.
				for _, option in ipairs(getOptions()) do
					if type(option) == "table" then
						table.insert(entries, { text = option.text, value = option.value, current = option.value == getValue() })
					else
						table.insert(entries, { text = option, value = option, current = option == getValue() })
					end
				end
				fill(entries)
			end
		end)
		table.insert(UI.refreshers, refresh)
		refresh()
		return refresh
	end

	---Shared look and press feedback of every push button. props.Primary fills it with the accent.
	local function pushButton(props, text, action)
		local primary = props.Primary
		props.Primary = nil
		props.BackgroundColor3 = primary and UI.roles.Accent or UI.roles.Control
		props.BorderSizePixel = 0
		props.FontFace = primary and CODE_BOLD or CODE_MEDIUM
		props.Text = text
		props.TextSize = px(15)
		props.TextColor3 = primary and UI.onAccent() or UI.roles.Font
		props.TextTruncate = Enum.TextTruncate.AtEnd
		props.AutoButtonColor = false
		local buttonFrame = create("TextButton", props)
		round(buttonFrame, 7)
		local outline = stroke(buttonFrame, primary and "Accent" or "Outline")
		buttonFrame.MouseEnter:Connect(function()
			if primary then
				buttonFrame.BackgroundTransparency = 0.12
			else
				buttonFrame.BackgroundColor3 = UI.roles.Raised
				outline.Color = UI.roles.Muted
			end
		end)
		buttonFrame.MouseLeave:Connect(function()
			if primary then
				buttonFrame.BackgroundTransparency = 0
			else
				buttonFrame.BackgroundColor3 = UI.roles.Control
				outline.Color = UI.roles.Outline
			end
		end)
		if primary then
			table.insert(UI.colorRefreshers, function()
				buttonFrame.BackgroundColor3, buttonFrame.TextColor3, outline.Color = UI.roles.Accent, UI.onAccent(), UI.roles.Accent
			end)
		end
		buttonFrame.MouseButton1Click:Connect(function()
			if not action then
				return
			end
			task.spawn(function()
				buttonFrame.Text = "Working"
				local ok, message = pcall(action)
				pcall(function()
					buttonFrame.Text = (ok and message) and tostring(message) or text
				end)
				UI.refreshAll()
				task.wait(1.5)
				pcall(function()
					buttonFrame.Text = text
				end)
			end)
		end)
		return buttonFrame
	end
	UI.colorRefreshers = {}

	function UI.button(page, text, action, primary)
		local made = pushButton({ Size = UDim2.new(1, 0, 0, 34), LayoutOrder = UI.nextOrder(), Parent = slot(page, 34), Primary = primary }, text, action)
		UI.lastRow[page] = nil
		return made
	end

	---Two buttons side by side in one row.
	function UI.buttonPair(page, leftText, leftAction, rightText, rightAction)
		local row = UI.rowBase(page, 34, false)
		row.AutomaticSize = Enum.AutomaticSize.None
		UI.lastRow[page] = nil
		pushButton({ Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0.5, -4, 1, 0), Parent = row }, leftText, leftAction)
		pushButton({ Position = UDim2.new(0.5, 4, 0, 0), Size = UDim2.new(0.5, -4, 1, 0), Parent = row }, rightText, rightAction)
		return row
	end

	local SHORT_KEYS = { None = "Not set", RightControl = "Right Ctrl", LeftControl = "Left Ctrl", RightShift = "Right Shift", LeftShift = "Left Shift", RightAlt = "Right Alt", LeftAlt = "Left Alt", Insert = "Insert", Delete = "Delete" }
	function UI.keybind(page, text, key, note)
		local row = UI.rowBase(page, 30, false)
		local holder = caption(row, text, note, 116)
		UI.markRow(page, row, UDim2.new(1, -112, 0, 2), holder)
		local box = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(106, 30),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			FontFace = CODE_MEDIUM,
			TextSize = px(14),
			TextColor3 = UI.roles.Font,
			TextTruncate = Enum.TextTruncate.AtEnd,
			AutoButtonColor = false,
			Parent = row,
		})
		round(box, 7)
		stroke(box, "Outline")
		local function refresh()
			box.Text = SHORT_KEYS[Config[key]] or tostring(Config[key])
			if key == "MenuKey" and UI.keyHint then
				UI.keyHint.Text = box.Text .. " hides the menu"
			end
		end
		box.MouseButton1Click:Connect(function()
			UI.capturing = true
			box.Text = "Press a key"
			local connection
			connection = userInputService.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.Keyboard then
					return
				end
				connection:Disconnect()
				if input.KeyCode == Enum.KeyCode.Backspace and key ~= "MenuKey" then
					Config[key] = "None"
				elseif input.KeyCode ~= Enum.KeyCode.Escape then
					Config[key] = input.KeyCode.Name
				end
				refresh()
				task.defer(function()
					UI.capturing = false
				end)
			end)
		end)
		refresh()
		return row
	end

	function UI.textbox(page, text, placeholder, note)
		local row = dropRow(page, text, note)
		local box = create("TextBox", {
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			FontFace = CODE,
			TextSize = px(14),
			TextColor3 = UI.roles.Font,
			PlaceholderText = placeholder or "",
			PlaceholderColor3 = UI.roles.Muted,
			Text = "",
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 2,
			Parent = row,
		}, { create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
		round(box, 7)
		local outline = stroke(box, "Outline")
		box.Focused:Connect(function()
			outline.Color = UI.roles.Accent
		end)
		box.FocusLost:Connect(function()
			outline.Color = UI.roles.Outline
		end)
		return box
	end

	---A tinted block of text that states a rule or a result. Returns the label.
	function UI.callout(page, text)
		local box = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = UI.roles.Control, BorderSizePixel = 0, LayoutOrder = UI.nextOrder(), Parent = slot(page, 44) }, {
			create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 12) }),
		})
		round(box, 8)
		create("Frame", { Position = UDim2.new(0, -14, 0, -2), Size = UDim2.new(0, 3, 1, 4), BackgroundColor3 = UI.roles.Accent, BorderSizePixel = 0, Parent = box }, { UI.corner(2) })
		UI.lastRow[page] = nil
		return wrapped({ Size = UDim2.new(1, 0, 0, 18), Text = text, TextSize = px(14), Parent = box })
	end

	---Pick one of a few big options, each with a line of what it does and three gauges.
	---choices: { { value, title, text, gauges = { { name, level 1-3 }, ... } } }.
	function UI.choiceCards(page, key, choices, onChange)
		local row = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = UI.nextOrder(), Parent = slot(page, 150) }, {
			create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10), HorizontalFlex = Enum.UIFlexAlignment.Fill, ItemLineAlignment = Enum.ItemLineAlignment.Stretch }),
		})
		UI.lastRow[page] = nil
		local cards = {}
		local function refresh()
			for value, card in pairs(cards) do
				local active = Config[key] == value
				card.ring.Color = active and UI.roles.Accent or UI.roles.Outline
				card.ring.Thickness = active and 2 or 1
				card.frame.BackgroundColor3 = active and UI.roles.Control or UI.roles.Main
				card.title.TextColor3 = UI.roles.Font
				card.text.TextColor3 = active and UI.roles.Font or UI.roles.Muted
				card.tag.Visible = active
				card.tag.BackgroundColor3, card.tag.TextColor3 = UI.roles.Accent, UI.onAccent()
				for _, pip in ipairs(card.pips) do
					pip.frame.BackgroundColor3 = pip.on and (active and UI.roles.Accent or UI.roles.Muted) or UI.roles.Raised
				end
			end
		end
		for index, choice in ipairs(choices) do
			local frame = create("TextButton", { Size = UDim2.new(0, 100, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = UI.roles.Main, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = index, Parent = row }, {
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }),
				create("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }),
			})
			frame:SetAttribute("NoTheme", true)
			round(frame, 10)
			local ring = create("UIStroke", { Color = UI.roles.Outline, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = frame })
			ring:SetAttribute("NoTheme", true)
			local head = create("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = 1, Parent = frame })
			local title = label({ Size = UDim2.new(1, -58, 1, 0), Text = choice.title, FontFace = CODE_BOLD, TextSize = px(17), TextTruncate = Enum.TextTruncate.AtEnd, Parent = head })
			local tag = label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(52, 20), Text = "Active", FontFace = CODE_BOLD, TextSize = px(12), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, Visible = false, Parent = head })
			tag.BackgroundTransparency = 0
			tag:SetAttribute("NoTheme", true)
			round(tag, 10)
			local text = wrapped({ Size = UDim2.new(1, 0, 0, px(13) * 1.2 * 3 + 1), Text = choice.text, TextSize = px(13), TextColor3 = UI.roles.Muted, LayoutOrder = 2, Parent = frame })
			text:SetAttribute("NoTheme", true)
			local pips = {}
			local gauges = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3, Parent = frame }, {
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }),
			})
			for gaugeIndex, gauge in ipairs(choice.gauges or {}) do
				local line = create("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, LayoutOrder = gaugeIndex, Parent = gauges })
				label({ Size = UDim2.new(1, -86, 1, 0), Text = gauge[1], TextSize = px(13), TextColor3 = UI.roles.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Parent = line })
				for step = 1, 3 do
					local pip = create("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(3 - step) * 27, 0.5, 0), Size = UDim2.fromOffset(23, 5), BackgroundColor3 = UI.roles.Raised, BorderSizePixel = 0, Parent = line })
					pip:SetAttribute("NoTheme", true)
					round(pip, 3)
					table.insert(pips, { frame = pip, on = step <= gauge[2] })
				end
			end
			cards[choice.value] = { frame = frame, ring = ring, title = title, text = text, tag = tag, pips = pips }
			frame.MouseEnter:Connect(function()
				if Config[key] ~= choice.value then
					ring.Color = UI.roles.Muted
				end
			end)
			frame.MouseLeave:Connect(function()
				refresh()
			end)
			frame.MouseButton1Click:Connect(function()
				Config[key] = choice.value
				if onChange then
					pcall(onChange, choice.value)
				end
				UI.refreshAll()
			end)
		end
		table.insert(UI.refreshers, refresh)
		table.insert(UI.colorRefreshers, refresh)
		refresh()
		return row
	end

	---Lays a holder out as a grid of equal cells, perRow across. Two things the plain layout
	---got wrong: cells that add up to exactly the row's width wrap one short on some window
	---widths (rounding), so each cell gives up half a pixel; and the holder follows the grid's
	---real height, so a grid that does wrap grows its card instead of spilling over the next.
	function UI.grid(holder, perRow, gap, height)
		local layout = create("UIGridLayout", { CellSize = UDim2.new(1 / perRow, -gap * (perRow - 1) / perRow - 0.5, 0, height), CellPadding = UDim2.fromOffset(gap, gap), FillDirectionMaxCells = perRow, SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
		local function fit()
			local content = layout.AbsoluteContentSize.Y
			if content > 0 and math.abs(holder.Size.Y.Offset - content) >= 1 then
				holder.Size = UDim2.new(1, 0, 0, content)
			end
		end
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
		fit()
		return layout
	end

	---A list the user edits: one row per entry with a remove button, and an up arrow when the
	---order matters. options:
	---  get() -> names           remove(index, name)        moveUp(index)      ordered, empty
	---  marks(name, index) -> a muted word at the right; a second result of true paints it in the accent
	---  tag(name, index) -> text, tone ("bad" | "good" | "accent"): a small label before the buttons
	---  detail(name, index) -> a wrapped line under the name
	---  maxHeight -> past this height the list scrolls inside its own frame
	function UI.editList(page, options)
		local scrolls = options.maxHeight ~= nil
		local holder = create(scrolls and "ScrollingFrame" or "Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = scrolls and Enum.AutomaticSize.None or Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = UI.nextOrder(), Parent = slot(page, 60) })
		local layout = create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = holder })
		if scrolls then
			holder.ScrollBarThickness = 4
			holder.ScrollBarImageColor3 = UI.roles.Outline
			holder.ScrollingDirection = Enum.ScrollingDirection.Y
			holder.CanvasSize = UDim2.new()
			local pad = create("UIPadding", { Parent = holder })
			local function fit()
				local content = layout.AbsoluteContentSize.Y
				holder.Size = UDim2.new(1, 0, 0, math.min(content, options.maxHeight))
				holder.CanvasSize = UDim2.fromOffset(0, content)
				pad.PaddingRight = UDim.new(0, content > options.maxHeight and 8 or 0)
			end
			layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
			fit()
		end
		UI.lastRow[page] = nil
		local signature
		local function smallButton(parent, kind, order, action)
			local button = create("TextButton", { Size = UDim2.fromOffset(24, 24), BackgroundColor3 = UI.roles.Raised, BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = order, Parent = parent })
			round(button, 6)
			local mark = icon(button, kind, 10, UI.roles.Muted, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			button.MouseEnter:Connect(function()
				button.BackgroundTransparency = 0
				UI.tint(mark, UI.roles.Font)
			end)
			button.MouseLeave:Connect(function()
				button.BackgroundTransparency = 1
				UI.tint(mark, UI.roles.Muted)
			end)
			button.MouseButton1Click:Connect(action)
			return button
		end
		local function refresh()
			local names = options.get()
			local rows, parts = {}, { UI.roles.Accent:ToHex(), UI.roles.Font:ToHex() }
			for index, name in ipairs(names) do
				local row = { name = name }
				if options.marks then
					row.mark, row.markAccent = options.marks(name, index)
				end
				if options.tag then
					row.tag, row.tone = options.tag(name, index)
				end
				if options.detail then
					row.detail = options.detail(name, index)
				end
				rows[index] = row
				table.insert(parts, table.concat({ name, tostring(row.mark), tostring(row.markAccent), tostring(row.tag), tostring(row.detail) }, "~"))
			end
			local now = table.concat(parts, "|")
			if now == signature then
				return
			end
			signature = now
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			if #names == 0 then
				wrapped({ Size = UDim2.new(1, 0, 0, 16), Text = options.empty or "Nothing here yet.", TextSize = px(13), TextColor3 = UI.roles.Muted, LayoutOrder = 1, Parent = holder })
				return
			end
			for index, row in ipairs(rows) do
				local line = create("Frame", { Size = UDim2.new(1, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = UI.roles.Control, BorderSizePixel = 0, LayoutOrder = index, Parent = holder }, {
					create("UICorner", { CornerRadius = UDim.new(0, 6) }),
					create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
				})
				local top = create("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 1, Parent = line }, {
					create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 3) }),
					create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
				})
				if options.ordered then
					label({ Size = UDim2.fromOffset(18, 30), Text = tostring(index), FontFace = CODE_BOLD, TextSize = px(13), TextColor3 = UI.roles.Accent, LayoutOrder = 1, Parent = top })
				end
				local nameLabel = label({ Size = UDim2.new(0, 0, 1, 0), Text = row.name, TextSize = px(14), TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, Parent = top })
				create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = nameLabel })
				if row.tag and row.tag ~= "" then
					-- Red for a curse, green for a blessing, pulled toward the text color so it
					-- reads on any theme. The word says it too.
					local tone = row.tone == "bad" and Color3.fromRGB(235, 87, 87) or row.tone == "good" and Color3.fromRGB(72, 199, 142) or row.tone == "accent" and UI.roles.Accent or UI.roles.Muted
					local pill = create("Frame", { Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = UI.roles.Raised, BorderSizePixel = 0, LayoutOrder = 3, Parent = top }, {
						create("UICorner", { CornerRadius = UDim.new(0, 5) }),
						create("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }),
					})
					pill:SetAttribute("NoTheme", true)
					label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = row.tag, FontFace = CODE_BOLD, TextSize = px(12), TextColor3 = (row.tone == "bad" or row.tone == "good") and tone:Lerp(UI.roles.Font, 0.2) or tone, Parent = pill })
				end
				if row.mark and row.mark ~= "" then
					local markLabel = label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = row.mark, FontFace = row.markAccent and CODE_BOLD or CODE, TextSize = px(12), TextColor3 = row.markAccent and UI.roles.Accent or UI.roles.Muted, LayoutOrder = 4, Parent = top })
					if row.markAccent then
						markLabel:SetAttribute("NoTheme", true)
					end
				end
				if options.ordered and index > 1 then
					smallButton(top, "up", 5, function()
						options.moveUp(index)
						UI.refreshAll()
					end)
				end
				smallButton(top, "cross", 6, function()
					options.remove(index, row.name)
					UI.refreshAll()
				end)
				if row.detail and row.detail ~= "" then
					local under = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = line }, {
						create("UIPadding", { PaddingLeft = UDim.new(0, options.ordered and 34 or 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8) }),
					})
					wrapped({ Size = UDim2.new(1, 0, 0, 16), Text = row.detail, TextSize = px(13), TextColor3 = UI.roles.Muted, Parent = under })
				end
			end
		end
		table.insert(UI.refreshers, refresh)
		table.insert(UI.colorRefreshers, function()
			signature = nil
			refresh()
		end)
		refresh()
		return refresh, holder
	end

	-- The script's own notices, in the menu's typeface (Roblox's notification box uses the
	-- client's font). They stack in the bottom right corner and leave on their own.
	function UI.toast(title, text, seconds)
		if Config.MuteNotifications then
			return
		end
		local stack = UI.toastStack
		if not stack then
			stack = create("Frame", { Name = "PotentToasts", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 150, Parent = screenGui }, {
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom }),
			})
			UI.toastStack = stack
		end
		local toast = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = UI.roles.Main, BorderSizePixel = 0, LayoutOrder = UI.nextOrder(), ZIndex = 150, Parent = stack }, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
			create("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }),
		})
		round(toast, 10)
		stroke(toast, "Outline")
		label({ Size = UDim2.new(1, 0, 0, 20), Text = title, FontFace = CODE_BOLD, TextSize = px(15), TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, ZIndex = 151, Parent = toast })
		wrapped({ Size = UDim2.new(1, 0, 0, 16), Text = text, TextSize = px(14), TextColor3 = UI.roles.Muted, LayoutOrder = 2, ZIndex = 151, Parent = toast })
		task.delay(seconds or 5, function()
			toast:Destroy()
		end)
		return toast
	end

	---Theme presets as small pictures of the window in that theme; click one to wear it.
	function UI.themeGrid(page)
		local perRow = 4
		local rows = math.ceil(#UI.PRESETS / perRow)
		local grid = UI.rowBase(page, rows * 96 + (rows - 1) * 10, false)
		grid.AutomaticSize = Enum.AutomaticSize.None
		UI.grid(grid, perRow, 10, 96)
		local rings = {}
		local function paint(parent, props, color, radius)
			props.BackgroundColor3 = color
			props.BorderSizePixel = 0
			props.Parent = parent
			local frame = create("Frame", props, { create("UICorner", { CornerRadius = UDim.new(0, radius or 3) }) })
			frame:SetAttribute("NoTheme", true)
			return frame
		end
		local function refresh()
			for name, ring in pairs(rings) do
				local current = (Config.ThemeName or "") == name
				ring.Thickness = current and 2 or 1
				ring.Transparency = current and 0 or 0.4
			end
		end
		for index, preset in ipairs(UI.PRESETS) do
			local back, main, accent, outline, font = Color3.fromHex(preset[2]), Color3.fromHex(preset[3]), Color3.fromHex(preset[4]), Color3.fromHex(preset[5]), Color3.fromHex(preset[6])
			local card = create("TextButton", { BackgroundColor3 = back, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = index, Parent = grid }, { create("UICorner", { CornerRadius = UDim.new(0, 9) }) })
			card:SetAttribute("NoTheme", true)
			local ring = create("UIStroke", { Color = accent, Thickness = 1, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
			ring:SetAttribute("NoTheme", true)
			rings[preset[1]] = ring
			-- The window in miniature: the page list, a title, two lines of text, a switch.
			paint(card, { Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(18, 4) }, font, 2)
			paint(card, { Position = UDim2.fromOffset(10, 22), Size = UDim2.fromOffset(12, 4) }, outline, 2)
			paint(card, { Position = UDim2.fromOffset(10, 30), Size = UDim2.fromOffset(14, 4) }, outline, 2)
			paint(card, { Position = UDim2.fromOffset(10, 38), Size = UDim2.fromOffset(10, 4) }, outline, 2)
			local sheet = paint(card, { Position = UDim2.fromOffset(38, 10), Size = UDim2.new(1, -48, 0, 44) }, main, 5)
			paint(sheet, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0.5, 0, 0, 4) }, font, 2)
			paint(sheet, { Position = UDim2.fromOffset(8, 18), Size = UDim2.new(0.7, -8, 0, 3) }, font:Lerp(main, 0.55), 2)
			paint(sheet, { Position = UDim2.fromOffset(8, 26), Size = UDim2.new(0.5, -8, 0, 3) }, font:Lerp(main, 0.55), 2)
			paint(sheet, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.fromOffset(16, 8) }, accent, 4)
			local caption = label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -9), Size = UDim2.new(1, -20, 0, 18), Text = preset[1], FontFace = CODE_BOLD, TextSize = px(14), TextColor3 = font, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
			caption:SetAttribute("NoTheme", true)
			card.MouseButton1Click:Connect(function()
				Config.ThemeName = preset[1]
				Config.UseDefaultTheme = false
				UI.useTheme({ ThemeBackground = preset[2], ThemeMain = preset[3], ThemeAccent = preset[4], ThemeOutline = preset[5], ThemeFont = preset[6] })
				refresh()
			end)
		end
		table.insert(UI.refreshers, refresh)
		refresh()
	end

	-- Theme registry: every element remembers which theme role each of its colors belongs to
	-- (decided once, when it is created), so recoloring never confuses two roles that happen to
	-- share a color. Elements built by the scripts themselves are classified the same way.
	local PROPERTIES = { "BackgroundColor3", "TextColor3", "Color", "ScrollBarImageColor3", "PlaceholderColor3", "ImageColor3" }
	local ROLE_ORDER = { "Accent", "Font", "Muted", "Outline", "Raised", "Control", "Main", "Background" }
	-- Strong keys on purpose: Instance proxies in a weak table get collected while the
	-- instance still exists, which silently drops them from the theme.
	local painted = {}
	UI.painted = painted
	local function same(a, b)
		return math.abs(a.R - b.R) < 0.004 and math.abs(a.G - b.G) < 0.004 and math.abs(a.B - b.B) < 0.004
	end
	function UI.classify(object)
		if painted[object] ~= nil or object:GetAttribute("NoTheme") or (object.Parent and object.Parent:GetAttribute("NoTheme")) then
			return
		end
		local entry = nil
		for _, property in ipairs(PROPERTIES) do
			local ok, value = pcall(function()
				return object[property]
			end)
			if ok and typeof(value) == "Color3" then
				for _, role in ipairs(ROLE_ORDER) do
					if same(value, UI.roles[role]) then
						entry = entry or {}
						entry[property] = role
						break
					end
				end
			end
		end
		painted[object] = entry or false
	end

	function UI.applyTheme()
		UI.roles = computeRoles()
		syncConstants()
		for object, entry in pairs(painted) do
			if not object.Parent then
				painted[object] = nil
			elseif entry then
				for property, role in pairs(entry) do
					pcall(function()
						object[property] = UI.roles[role]
					end)
				end
			end
		end
		UI.refreshAll()
		for _, refresh in ipairs(UI.colorRefreshers) do
			pcall(refresh)
		end
		if UI.activeTab then
			UI.selectTab(UI.activeTab)
		end
	end

	-- Controls of the trait roller: a card with two panes, a list to pick one rich row from,
	-- chips to tick any number of options, and a button whose label follows a state.

	---Two panes side by side inside the open card. Returns left, right and into(pane): controls
	---built after into(pane) land in that pane, into(nil) goes back to the card itself.
	function UI.split(page, share)
		share = share or 0.5
		local body = slot(page, 0)
		local row = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = UI.nextOrder(), Parent = body })
		local function pane(x, width, offset)
			return create("Frame", { Position = UDim2.new(x, offset, 0, 0), Size = UDim2.new(width, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = row }, {
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }),
			})
		end
		local left, right = pane(0, share, 0), pane(share, 1 - share, 10)
		local current = UI.current[page]
		return left, right, function(target)
			current.body = target or body
			UI.lastRow[page] = nil
		end
	end

	---A small heading inside a card or pane.
	function UI.subhead(page, text, note)
		local holder = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = UI.nextOrder(), Parent = slot(page, 20) }, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
		})
		label({ Size = UDim2.new(1, 0, 0, 20), Text = text, FontFace = CODE_BOLD, TextSize = px(15), TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, Parent = holder })
		local noteLabel
		if note and note ~= "" then
			noteLabel = wrapped({ Size = UDim2.new(1, 0, 0, 16), Text = note, TextSize = px(13), TextColor3 = UI.roles.Muted, LayoutOrder = 2, Parent = holder })
		end
		UI.lastRow[page] = nil
		return noteLabel
	end

	---A list to pick one row from. options: get() -> rows { id, title, sub, tag, section },
	---selected() -> id, pick(id), height, empty. Rows of one section sit under its name. The
	---picked row is filled, ringed in the accent and ticked. Returns refresh().
	function UI.pickList(page, options)
		local frame = create("ScrollingFrame", {
			Size = UDim2.new(1, 0, 0, options.height or 280),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = UI.roles.Outline,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			LayoutOrder = UI.nextOrder(),
			Parent = slot(page, options.height or 280),
		}, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
			create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10) }),
		})
		round(frame, 8)
		stroke(frame, "Outline")
		UI.lastRow[page] = nil
		local signature
		local function refresh()
			local rows = options.get()
			local picked = options.selected()
			local parts = { tostring(picked), UI.roles.Accent:ToHex(), UI.roles.Raised:ToHex() }
			for _, row in ipairs(rows) do
				table.insert(parts, table.concat({ tostring(row.id), tostring(row.title), tostring(row.sub), tostring(row.tag), tostring(row.section), tostring(row.note) }, "~"))
			end
			local now = table.concat(parts, "|")
			if now == signature then
				return
			end
			signature = now
			for _, child in ipairs(frame:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			if #rows == 0 then
				wrapped({ Size = UDim2.new(1, -8, 0, 16), Text = options.empty or "Nothing to show.", TextSize = px(13), TextColor3 = UI.roles.Muted, LayoutOrder = 1, Parent = frame })
				return
			end
			local section
			local order = 0
			for _, row in ipairs(rows) do
				if row.note then
					order += 1
					wrapped({ Size = UDim2.new(1, -8, 0, 16), Text = row.note, TextSize = px(13), TextColor3 = UI.roles.Muted, LayoutOrder = order, Parent = frame })
				else
					if row.section and row.section ~= section then
						section = row.section
						order += 1
						local head = create("Frame", { Size = UDim2.new(1, 0, 0, order == 1 and 22 or 30), BackgroundTransparency = 1, LayoutOrder = order, Parent = frame })
						label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -2), Size = UDim2.new(1, -12, 0, 16), Text = section, FontFace = CODE_BOLD, TextSize = px(12), TextColor3 = UI.roles.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Parent = head })
					end
					order += 1
					local isPicked = row.id == picked
					local item = create("TextButton", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = UI.roles.Raised, BackgroundTransparency = isPicked and 0 or 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = order, Parent = frame })
					item:SetAttribute("NoTheme", true)
					round(item, 7)
					local ring = create("UIStroke", { Color = UI.roles.Accent, Thickness = 1.5, Transparency = isPicked and 0 or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = item })
					ring:SetAttribute("NoTheme", true)
					local reserve = isPicked and 34 or 12
					local hasTag = row.tag ~= nil and row.tag ~= ""
					if hasTag then
						label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -reserve, 0, 7), Size = UDim2.fromOffset(52, 16), Text = row.tag, FontFace = CODE_BOLD, TextSize = px(12), TextColor3 = UI.roles.Accent, TextXAlignment = Enum.TextXAlignment.Right, Parent = item })
					end
					label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -(reserve + 12 + (hasTag and 58 or 0)), 0, 18), Text = tostring(row.title), FontFace = isPicked and CODE_BOLD or CODE_MEDIUM, TextSize = px(15), TextTruncate = Enum.TextTruncate.AtEnd, Parent = item })
					label({ Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, -24, 0, 16), Text = tostring(row.sub or ""), TextSize = px(13), TextColor3 = UI.roles.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Parent = item })
					if isPicked then
						icon(item, "check", 13, UI.roles.Accent, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8) })
					end
					item.MouseEnter:Connect(function()
						if not isPicked then
							item.BackgroundTransparency = 0.45
						end
					end)
					item.MouseLeave:Connect(function()
						if not isPicked then
							item.BackgroundTransparency = 1
						end
					end)
					item.MouseButton1Click:Connect(function()
						options.pick(row.id)
						UI.refreshAll()
					end)
				end
			end
		end
		table.insert(UI.refreshers, refresh)
		table.insert(UI.colorRefreshers, function()
			signature = nil
			refresh()
		end)
		refresh()
		return refresh
	end

	---Chips to tick any number of options. options: get() -> { { id, name, note } } (read once),
	---isOn(id), toggle(id), perRow. A ticked chip is ringed and its box filled.
	function UI.chips(page, options)
		local entries = options.get()
		local perRow = options.perRow or 2
		local rows = math.max(math.ceil(#entries / perRow), 1)
		local grid = UI.rowBase(page, rows * 34 + (rows - 1) * 6, false)
		grid.AutomaticSize = Enum.AutomaticSize.None
		UI.lastRow[page] = nil
		UI.grid(grid, perRow, 6, 34)
		local chips = {}
		local function refresh()
			for id, chip in pairs(chips) do
				local on = options.isOn(id) == true
				chip.frame.BackgroundColor3 = on and UI.roles.Raised or UI.roles.Control
				chip.ring.Color = on and UI.roles.Accent or UI.roles.Outline
				chip.ring.Thickness = on and 1.5 or 1
				chip.box.BackgroundColor3 = UI.roles.Accent
				chip.box.BackgroundTransparency = on and 0 or 1
				chip.boxRing.Color = on and UI.roles.Accent or UI.roles.Muted
				chip.mark.Visible = on
				UI.tint(chip.mark, UI.onAccent())
				chip.name.TextColor3 = UI.roles.Font
				chip.name.FontFace = on and CODE_BOLD or CODE
				chip.note.TextColor3 = UI.roles.Muted
			end
		end
		for index, entry in ipairs(entries) do
			local frame = create("TextButton", { BackgroundColor3 = UI.roles.Control, BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = index, Parent = grid })
			frame:SetAttribute("NoTheme", true)
			round(frame, 7)
			local ring = create("UIStroke", { Color = UI.roles.Outline, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = frame })
			ring:SetAttribute("NoTheme", true)
			local box = create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = UI.roles.Accent, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = frame })
			box:SetAttribute("NoTheme", true)
			round(box, 4)
			local boxRing = create("UIStroke", { Color = UI.roles.Muted, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = box })
			local mark = icon(box, "check", 10, UI.onAccent(), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			mark:SetAttribute("NoTheme", true)
			local hasNote = entry.note ~= nil and entry.note ~= ""
			local name = label({ Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, hasNote and -96 or -42, 1, 0), Text = tostring(entry.name), TextSize = px(14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame })
			local note = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 52, 1, 0), Text = tostring(entry.note or ""), TextSize = px(12), TextColor3 = UI.roles.Muted, TextXAlignment = Enum.TextXAlignment.Right, Parent = frame })
			chips[entry.id] = { frame = frame, ring = ring, box = box, boxRing = boxRing, mark = mark, name = name, note = note }
			frame.MouseEnter:Connect(function()
				if not options.isOn(entry.id) then
					ring.Color = UI.roles.Muted
				end
			end)
			frame.MouseLeave:Connect(refresh)
			frame.MouseButton1Click:Connect(function()
				options.toggle(entry.id)
				UI.refreshAll()
			end)
		end
		table.insert(UI.refreshers, refresh)
		table.insert(UI.colorRefreshers, refresh)
		refresh()
		return refresh
	end

	---A button whose label and look follow a state: state() -> text, primary. Returns refresh().
	function UI.liveButton(page, state, action)
		local button = create("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = UI.roles.Control, BorderSizePixel = 0, AutoButtonColor = false, FontFace = CODE_BOLD, Text = "", TextSize = px(15), TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = UI.nextOrder(), Parent = slot(page, 38) })
		button:SetAttribute("NoTheme", true)
		round(button, 7)
		local outline = create("UIStroke", { Color = UI.roles.Outline, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
		UI.lastRow[page] = nil
		local function refresh()
			local text, primary = state()
			button.Text = tostring(text)
			button.BackgroundColor3 = primary and UI.roles.Accent or UI.roles.Control
			button.TextColor3 = primary and UI.onAccent() or UI.roles.Font
			outline.Color = primary and UI.roles.Accent or UI.roles.Outline
		end
		button.MouseEnter:Connect(function()
			button.BackgroundTransparency = 0.14
		end)
		button.MouseLeave:Connect(function()
			button.BackgroundTransparency = 0
		end)
		local busy = false
		button.MouseButton1Click:Connect(function()
			if busy then
				return
			end
			busy = true
			task.spawn(function()
				pcall(action)
				busy = false
				UI.refreshAll()
			end)
		end)
		table.insert(UI.refreshers, refresh)
		table.insert(UI.colorRefreshers, refresh)
		refresh()
		return refresh
	end

	-- Color picker: a saturation / brightness square with the hue bar on its right.
	local picker = {}
	do
		local frame = create("Frame", {
			Name = "PotentPicker",
			Size = UDim2.fromOffset(238, 232),
			BackgroundColor3 = UI.roles.Background,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 50,
			Parent = screenGui,
		})
		create("UIStroke", { Color = UI.roles.Outline, Parent = frame })
		round(frame, 10)
		local title = label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 18), Text = "", FontFace = CODE_BOLD, TextSize = px(14), ZIndex = 51, Parent = frame })
		local square = create("TextButton", {
			Position = UDim2.fromOffset(12, 36),
			Size = UDim2.fromOffset(186, 150),
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 51,
			Parent = frame,
		})
		create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = square })
		local white = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 52, Parent = square }, {
			create("UICorner", { CornerRadius = UDim.new(0, 4) }),
			create("UIGradient", { Transparency = NumberSequence.new(0, 1) }),
		})
		create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 53, Parent = square }, {
			create("UICorner", { CornerRadius = UDim.new(0, 4) }),
			create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }),
		})
		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 55,
			Parent = square,
		}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }), create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })
		local hueKeys = {}
		for i = 0, 6 do
			table.insert(hueKeys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 1, 1)))
		end
		local hueBar = create("TextButton", {
			Position = UDim2.fromOffset(208, 36),
			Size = UDim2.fromOffset(18, 150),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 51,
			Parent = frame,
		}, { create("UICorner", { CornerRadius = UDim.new(0, 8) }), create("UIGradient", { Rotation = 90, Color = ColorSequence.new(hueKeys) }) })
		local hueKnob = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(14, 14),
			BorderSizePixel = 0,
			ZIndex = 55,
			Parent = hueBar,
		}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }), create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })
		local preview = create("Frame", { Position = UDim2.fromOffset(12, 196), Size = UDim2.fromOffset(24, 24), BorderSizePixel = 0, ZIndex = 51, Parent = frame })
		create("UIStroke", { Color = UI.roles.Outline, Parent = preview })
		round(preview, 6)
		local hexBox = create("TextBox", {
			Position = UDim2.fromOffset(44, 196),
			Size = UDim2.fromOffset(96, 24),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			FontFace = CODE,
			TextSize = px(14),
			TextColor3 = UI.roles.Font,
			Text = "",
			ClearTextOnFocus = false,
			ZIndex = 51,
			Parent = frame,
		})
		create("UIStroke", { Color = UI.roles.Outline, Parent = hexBox })
		round(hexBox, 6)
		local done = create("TextButton", {
			Position = UDim2.fromOffset(148, 196),
			Size = UDim2.fromOffset(78, 24),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			FontFace = CODE_MEDIUM,
			TextSize = px(14),
			TextColor3 = UI.roles.Font,
			Text = "Done",
			AutoButtonColor = false,
			ZIndex = 51,
			Parent = frame,
		})
		create("UIStroke", { Color = UI.roles.Outline, Parent = done })
		round(done, 6)
		picker.frame = frame
		for _, object in ipairs({ square, white, dot, hueBar, hueKnob }) do
			object:SetAttribute("NoTheme", true)
		end
		for _, object in ipairs(square:GetChildren()) do
			object:SetAttribute("NoTheme", true)
		end

		local h, s, v, key, anchor = 0, 0, 1, nil, nil
		local function show()
			local color = Color3.fromHSV(h, s, v)
			square.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			dot.Position = UDim2.fromScale(s, 1 - v)
			dot.BackgroundColor3 = color
			hueKnob.Position = UDim2.fromScale(0.5, h)
			hueKnob.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			preview.BackgroundColor3 = color
			if not hexBox:IsFocused() then
				hexBox.Text = "#" .. color:ToHex():upper()
			end
		end
		local function commit()
			if key then
				Config[key] = Color3.fromHSV(h, s, v):ToHex():upper()
				Config.UseDefaultTheme = false
				Config.ThemeName = "Custom"
				UI.applyTheme()
			end
			show()
		end
		local dragging = nil
		local function update(position)
			if dragging == "square" then
				s = math.clamp((position.X - square.AbsolutePosition.X) / square.AbsoluteSize.X, 0, 1)
				v = 1 - math.clamp((position.Y - square.AbsolutePosition.Y) / square.AbsoluteSize.Y, 0, 1)
			elseif dragging == "hue" then
				h = math.clamp((position.Y - hueBar.AbsolutePosition.Y) / hueBar.AbsoluteSize.Y, 0, 0.999)
			end
			commit()
		end
		for target, name in pairs({ [square] = "square", [hueBar] = "hue" }) do
			target.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = name
					update(input.Position)
				end
			end)
		end
		table.insert(BeyRivals.connections, userInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				update(input.Position)
			end
		end))
		table.insert(BeyRivals.connections, userInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = nil
			end
		end))
		-- Close when clicking anywhere outside the picker (or on Done).
		table.insert(BeyRivals.connections, userInputService.InputBegan:Connect(function(input)
			if frame.Visible and input.UserInputType == Enum.UserInputType.MouseButton1 then
				local p, a, z = input.Position, frame.AbsolutePosition, frame.AbsoluteSize
				local inside = p.X >= a.X and p.X <= a.X + z.X and p.Y >= a.Y and p.Y <= a.Y + z.Y
				local onAnchor = false
				if anchor then
					local b, w = anchor.AbsolutePosition, anchor.AbsoluteSize
					onAnchor = p.X >= b.X and p.X <= b.X + w.X and p.Y >= b.Y and p.Y <= b.Y + w.Y
				end
				if not inside and not onAnchor then
					frame.Visible = false
				end
			end
		end))
		done.MouseButton1Click:Connect(function()
			frame.Visible = false
		end)
		hexBox.FocusLost:Connect(function()
			local ok, color = pcall(Color3.fromHex, (hexBox.Text:gsub("#", "")))
			if ok then
				h, s, v = color:ToHSV()
				commit()
			else
				show()
			end
		end)

		function picker.open(forKey, text, swatch)
			if frame.Visible and key == forKey then
				frame.Visible = false
				return
			end
			key, anchor = forKey, swatch
			local ok, color = pcall(Color3.fromHex, Config[forKey])
			h, s, v = (ok and color or Color3.new(1, 1, 1)):ToHSV()
			title.Text = text
			-- Beside the window (right side if there's room, else left), level with the swatch.
			local at = swatch.AbsolutePosition
			local viewport = screenGui.AbsoluteSize
			local left, width = panel.AbsolutePosition.X, panel.AbsoluteSize.X
			local x = left + width + 6
			if x + 238 > viewport.X then
				x = left - 244
			end
			x = math.clamp(x, 0, math.max(viewport.X - 238, 0))
			local y = math.clamp(at.Y - 90, 0, math.max(viewport.Y - 232, 0))
			frame.Position = UDim2.fromOffset(x, y)
			frame.BackgroundColor3, title.TextColor3 = UI.roles.Background, UI.roles.Font
			frame.Visible = true
			show()
		end
	end

	---Theme color row: the swatch opens the color picker.
	function UI.colorRow(page, text, key)
		local row = UI.rowBase(page, 24, true)
		row.AutomaticSize = Enum.AutomaticSize.None
		label({ Size = UDim2.new(1, -60, 1, 0), Text = text, FontFace = CODE_MEDIUM, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local swatch = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(46, 22),
			BorderSizePixel = 0,
			Parent = row,
		})
		swatch:SetAttribute("NoTheme", true)
		round(swatch, 6)
		stroke(swatch, "Outline")
		local function refresh()
			local ok, color = pcall(Color3.fromHex, Config[key])
			swatch.BackgroundColor3 = ok and color or Color3.new(1, 1, 1)
		end
		row.MouseButton1Click:Connect(function()
			picker.open(key, text, swatch)
		end)
		table.insert(UI.colorRefreshers, refresh)
		refresh()
		return row
	end

	-- Themes: built-in presets, your own saved themes (shared by every Potent script), and a
	-- default theme every script starts with.
	local THEME_FOLDER = "PotentHub/themes"
	local DEFAULT_FILE = "PotentHub/default_theme.json"
	UI.PRESETS = {
		{ "Dusk", "11141D", "191E2B", "F2B33D", "2A3145", "E8EBF3" },
		{ "Potent", "111111", "1A1A1A", "96D9CF", "2E2E2E", "EBEBEB" },
		{ "V4", "1A191A", "262526", "058568", "3A393A", "D2D2D2" },
		{ "Crimson", "0A0707", "130E0F", "E2323C", "3B1A1D", "F4E9E9" },
		{ "Mint", "0D1210", "141B18", "4FE0A0", "26332E", "E6F2EC" },
		{ "Ocean", "0B0F16", "121823", "4A8CFF", "22304A", "E4EAF5" },
		{ "Amethyst", "0F0D14", "18141F", "A57BF7", "30283F", "ECE6F5" },
		{ "Gold", "110F0B", "1A1712", "E8AE3C", "3A3226", "F2EDE4" },
		{ "Steel", "141D24", "1A2731", "F2B33D", "2F4757", "E9EEF0" },
		{ "Mono", "0E0E0E", "171717", "F0F0F0", "2F2F2F", "D8D8D8" },
		{ "Rose", "17131A", "211B25", "FF6F91", "3A2D3D", "F4ECF2" },
		{ "Lavender", "15141D", "1E1C2A", "B49CFF", "34304A", "ECEAF7" },
		{ "Cherry", "181214", "22191C", "FF5C6C", "3F2A2F", "F6EAEC" },
		{ "Arctic", "DCE6EA", "EEF4F6", "17879B", "B9CBD2", "16323A" },
		{ "Blossom", "F1DDE6", "FAEEF3", "C2276B", "E2BFCF", "3D1228" },
		{ "Light", "E4E7EC", "F5F6F8", "2463EB", "C9CED8", "1C2230" },
		{ "High Contrast", "000000", "0A0A0A", "FFE23D", "FFFFFF", "FFFFFF" },
	}
	local function currentTheme()
		local theme = {}
		for _, entry in ipairs(THEME) do
			theme[entry.key] = Config[entry.key]
		end
		return theme
	end
	local function useTheme(theme)
		for _, entry in ipairs(THEME) do
			local value = theme[entry.key]
			if type(value) == "string" and pcall(Color3.fromHex, value) then
				Config[entry.key] = value:upper()
			end
		end
		UI.applyTheme()
	end
	UI.useTheme = useTheme
	local function ensureFolder()
		pcall(function()
			if not isfolder("PotentHub") then
				makefolder("PotentHub")
			end
			if not isfolder(THEME_FOLDER) then
				makefolder(THEME_FOLDER)
			end
		end)
	end
	local function customThemes()
		local names = {}
		pcall(function()
			for _, path in ipairs(listfiles(THEME_FOLDER)) do
				local name = tostring(path):match("([^/\\]+)%.json$")
				if name then
					table.insert(names, name)
				end
			end
		end)
		table.sort(names)
		return names
	end
	function UI.themeSection(page)
		UI.heading(page, "Presets", "full", "Click one to wear it.")
		UI.themeGrid(page)
		UI.heading(page, "Your own colors", "left", "Click a swatch to change it.")
		UI.colorRow(page, "Window", "ThemeBackground")
		UI.colorRow(page, "Cards", "ThemeMain")
		UI.colorRow(page, "Accent", "ThemeAccent")
		UI.colorRow(page, "Lines", "ThemeOutline")
		UI.colorRow(page, "Text", "ThemeFont")
		UI.button(page, "Use these colors in every Potent script", function()
			ensureFolder()
			writefile(DEFAULT_FILE, httpService:JSONEncode(currentTheme()))
			Config.UseDefaultTheme = true
			return "Saved as the default"
		end)
		UI.button(page, "Back to the first preset", function()
			local preset = UI.PRESETS[1]
			Config.ThemeName = preset[1]
			Config.UseDefaultTheme = false
			useTheme({ ThemeBackground = preset[2], ThemeMain = preset[3], ThemeAccent = preset[4], ThemeOutline = preset[5], ThemeFont = preset[6] })
			return "Done"
		end)
		UI.heading(page, "Saved themes", "right", "Kept in PotentHub/themes and shared by every Potent script.")
		local nameBox = UI.textbox(page, "Name", "Name this theme")
		local selected = nil
		UI.dropdown(page, "Saved", customThemes, function()
			return selected or "None picked"
		end, function(name)
			selected = name
			nameBox.Text = name
		end)
		UI.buttonPair(page, "Save", function()
			local name = (nameBox.Text:gsub("[^%w%s%-_]", "")):sub(1, 30)
			if name == "" then
				return "Name it first"
			end
			ensureFolder()
			writefile(THEME_FOLDER .. "/" .. name .. ".json", httpService:JSONEncode(currentTheme()))
			selected = name
			return "Saved"
		end, "Load", function()
			local name = selected or nameBox.Text
			local path = THEME_FOLDER .. "/" .. name .. ".json"
			if name == "" or not isfile(path) then
				return "Pick a theme"
			end
			Config.ThemeName = name
			Config.UseDefaultTheme = false
			useTheme(httpService:JSONDecode(readfile(path)))
			return "Loaded"
		end)
		UI.heading(page, "Typeface", "right")
		UI.segmented(page, "Menu typeface", "MenuFont", { "Own", "Roblox" }, "Own is the same on every client. Roblox uses whatever your client renders, a Fishstrap font included. Applies the next time the script loads.", { Own = "The menu's own", Roblox = "Roblox's" })
		local using = UI.note(page, "")
		using.Text = Type.own and ("Showing " .. Type.name .. ", fetched from Roblox by asset id. Fishstrap's font swap doesn't reach it.")
			or (Config.MenuFont == "Roblox" and "Showing your client's font. Text is sized down to fit where it runs wider."
				or "The menu's own typeface could not be fetched, so this is your client's font, sized down to fit. It is tried again on the next load.")
	end

	-- (Own function scope: the scripts sit close to Luau's 200-local limit.)
	;(function()
	-- My songs: your own files in Potent/music/<Playlist>/ (shared by every Potent script).
	-- One player for every game: playlist filter, search, shuffle, and the playing song lit up.
	local MUSIC_ROOT = "Potent/music"
	local Player = { queue = {}, index = 0, rows = {}, cache = {} }
	UI.player = Player

	local function fileName(path)
		return tostring(path):match("([^/\\]+)$") or tostring(path)
	end

	function Player.playlists()
		local names = {}
		pcall(function()
			if not isfolder(MUSIC_ROOT) then
				makefolder(MUSIC_ROOT)
			end
			for _, path in ipairs(listfiles(MUSIC_ROOT)) do
				if isfolder(path) then
					table.insert(names, fileName(path))
				end
			end
		end)
		table.sort(names)
		return names
	end

	---Songs in one playlist (or "All", duplicates dropped). "Artist - Title.mp3" splits into both.
	function Player.songs(playlist, refresh)
		if playlist ~= "All" and Player.cache[playlist] and not refresh then
			return Player.cache[playlist]
		end
		if playlist == "All" then
			local list, seen = {}, {}
			for _, name in ipairs(Player.playlists()) do
				for _, song in ipairs(Player.songs(name, refresh)) do
					local key = (song.artist .. "|" .. song.title):lower()
					if not seen[key] then
						seen[key] = true
						table.insert(list, song)
					end
				end
			end
			table.sort(list, function(a, b)
				return a.label:lower() < b.label:lower()
			end)
			return list
		end
		local list = {}
		pcall(function()
			for _, path in ipairs(listfiles(MUSIC_ROOT .. "/" .. playlist)) do
				local file = fileName(path)
				local base, ext = file:match("^(.+)%.(%w+)$")
				ext = ext and ext:lower()
				if base and (ext == "mp3" or ext == "ogg" or ext == "wav" or ext == "flac") then
					local artist, title = base:match("^(.-) %- (.+)$")
					table.insert(list, {
						path = MUSIC_ROOT .. "/" .. playlist .. "/" .. file,
						title = title or base,
						artist = artist or "",
						playlist = playlist,
						label = title and (title .. "  -  " .. artist) or base,
					})
				end
			end
		end)
		table.sort(list, function(a, b)
			return a.label:lower() < b.label:lower()
		end)
		Player.cache[playlist] = list
		return list
	end

	---What the list shows: the picked playlist, narrowed by the search text.
	function Player.visible()
		local list = Player.songs(Config.MyMusicPlaylist or "All")
		local query = (Player.query or ""):lower()
		if query == "" then
			return list
		end
		local found = {}
		for _, song in ipairs(list) do
			if song.label:lower():find(query, 1, true) then
				table.insert(found, song)
			end
		end
		return found
	end

	local function shuffled(list, first)
		local copy = table.clone(list)
		for i = #copy, 2, -1 do
			local j = math.random(i)
			copy[i], copy[j] = copy[j], copy[i]
		end
		if first then
			for i, song in ipairs(copy) do
				if song.path == first.path then
					table.remove(copy, i)
					break
				end
			end
			table.insert(copy, 1, first)
		end
		return copy
	end

	local function soundObject()
		if not (Player.sound and Player.sound.Parent) then
			Player.sound = create("Sound", { Name = "PotentMyMusic", Looped = false, Parent = game:GetService("SoundService") })
			Player.sound.Ended:Connect(function()
				task.defer(Player.next, 1)
			end)
		end
		return Player.sound
	end

	function Player.play(song)
		if not song then
			return
		end
		local ok, asset = pcall(getcustomasset, song.path)
		if not ok then
			Player.status = "Can't open " .. song.title
			return
		end
		local sound = soundObject()
		Player.current = song
		Player.paused = false
		sound.SoundId = asset
		sound.Volume = (Config.MyMusicVolume or 50) / 100
		sound.TimePosition = 0
		sound:Play()
		Player.startedAt = os.clock()
		Player.highlight()
	end

	---Start a queue from a list; with shuffle on it's shuffled (the clicked song still plays first).
	function Player.start(list, song)
		if #list == 0 then
			return
		end
		if Config.MyMusicShuffle then
			Player.queue = shuffled(list, song)
			Player.index = 1
		else
			Player.queue, Player.index = list, 1
			for i, entry in ipairs(list) do
				if song and entry.path == song.path then
					Player.index = i
				end
			end
		end
		Config.MyMusicOn = true
		Player.play(Player.queue[Player.index])
	end

	function Player.next(step)
		if not Config.MyMusicOn then
			return
		end
		if #Player.queue == 0 then
			Player.start(Player.visible())
			return
		end
		Player.index = (Player.index - 1 + (step or 1)) % #Player.queue + 1
		if Player.index == 1 and (step or 1) > 0 and Config.MyMusicShuffle then
			Player.queue = shuffled(Player.queue)
		end
		Player.play(Player.queue[Player.index])
	end

	function Player.togglePause()
		local sound = Player.sound
		if not (sound and Player.current) then
			Player.start(Player.visible())
			return "Playing"
		end
		if Player.paused then
			sound:Resume()
			Player.paused = false
			return "Playing"
		end
		sound:Pause()
		Player.paused = true
		return "Paused"
	end

	function Player.stop()
		if Player.sound then
			Player.sound:Stop()
		end
		Player.current, Player.paused = nil, false
		Player.highlight()
	end

	---Quiet the game's own long tracks while your song plays (effects stay).
	-- Quiet the game's own long tracks while our music plays (effects stay). Lobby/map music
	-- scripts fade their volume back up, so each muted track is held at 0 by a Volume watcher
	-- (the game's latest volume is kept for when it's given back). One muter per music engine.
	function UI.makeMuter()
		local muted, groupVolume, scanAt = {}, nil, 0
		local function check(sound)
			if sound:IsA("Sound") and sound.Name ~= "PotentMusic" and sound.Name ~= "PotentMyMusic" and sound.Name ~= "PotentClassicTheme"
				and sound.TimeLength > 40 and not muted[sound] and (sound.IsPlaying or sound.Volume > 0) then
				local record = { volume = sound.Volume }
				record.connection = sound:GetPropertyChangedSignal("Volume"):Connect(function()
					if sound.Volume > 0 then
						record.volume = sound.Volume
						sound.Volume = 0
					end
				end)
				muted[sound] = record
				sound.Volume = 0
			end
		end
		return function(mute)
			local group = game:GetService("SoundService"):FindFirstChild("Music")
			group = group and group:IsA("SoundGroup") and group or nil
			if not mute then
				for sound, record in pairs(muted) do
					record.connection:Disconnect()
					pcall(function()
						sound.Volume = record.volume
					end)
				end
				table.clear(muted)
				if group and groupVolume then
					group.Volume = groupVolume
				end
				groupVolume, scanAt = nil, 0
				return
			end
			if group then
				groupVolume = groupVolume or group.Volume
				group.Volume = 0
			end
			if os.clock() - scanAt < 3 then
				return
			end
			scanAt = os.clock()
			for _, sound in ipairs(game:GetService("SoundService"):GetDescendants()) do
				check(sound)
			end
			for _, child in ipairs(workspace:GetChildren()) do
				if child:IsA("Sound") then
					check(child)
				elseif child:IsA("Folder") or child:IsA("Configuration") then
					for _, sound in ipairs(child:GetDescendants()) do
						check(sound)
					end
				end
			end
			local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
			for _, sound in ipairs(playerGui and playerGui:GetDescendants() or {}) do
				check(sound)
			end
			for sound, record in pairs(muted) do
				if not sound.Parent then
					record.connection:Disconnect()
					muted[sound] = nil
				end
			end
		end
	end
	Player.muteGame = UI.makeMuter()

	local function clock(seconds)
		seconds = math.max(0, math.floor(seconds or 0))
		return string.format("%d:%02d", seconds // 60, seconds % 60)
	end

	-- The playing song's row: accent bar on the left, accent text, "> " in front.
	function Player.highlight()
		for _, row in ipairs(Player.rows) do
			local playing = Player.current ~= nil and row.song.path == Player.current.path
			row.button.BackgroundColor3 = playing and UI.roles.Accent or UI.roles.Main
			row.button.BackgroundTransparency = playing and 0.82 or 1
			row.button.TextColor3 = playing and UI.roles.Accent or UI.roles.Font
			row.button.Text = (playing and (Player.paused and "  || " or "  > ") or "    ") .. row.song.label
			row.bar.Visible = playing
			row.bar.BackgroundColor3 = UI.roles.Accent
		end
	end
	table.insert(UI.colorRefreshers, function()
		Player.highlight()
	end)

	function UI.musicSection(page)
		UI.heading(page, "My songs", "left", "Your own files, shared by every Potent script.")
		UI.toggle(page, "Play my songs", "MyMusicOn")
		UI.toggle(page, "Shuffle", "MyMusicShuffle")
		UI.toggle(page, "Mute the game's music", "MyMusicMuteGame")
		UI.slider(page, "Volume", "MyMusicVolume", 0, 100, 5, function(v)
			return v .. "%"
		end)
		local nowLine = UI.infoLine(page, 36)
		UI.buttonPair(page, "Previous", function()
			Player.next(-1)
		end, "Next", function()
			Player.next(1)
		end)
		UI.buttonPair(page, "Shuffle all", function()
			Config.MyMusicShuffle = true
			for _, refresh in ipairs(UI.refreshers) do
				pcall(refresh)
			end
			Player.start(Player.visible())
			return "Shuffled"
		end, "Pause or play", function()
			return Player.togglePause()
		end)
		UI.button(page, "Play in order", function()
			local was = Config.MyMusicShuffle
			Config.MyMusicShuffle = false
			Player.start(Player.visible())
			Config.MyMusicShuffle = was
			return "Playing"
		end)
		UI.note(page, "To add songs, put files in workspace/" .. MUSIC_ROOT .. "/<playlist name>/ and press Rescan files.")

		UI.heading(page, "Song list", "left")
		local fillList
		UI.dropdown(page, "Playlist", function()
			local options = { "All" }
			for _, name in ipairs(Player.playlists()) do
				table.insert(options, name)
			end
			return options
		end, function()
			return Config.MyMusicPlaylist
		end, function(name)
			Config.MyMusicPlaylist = name
			fillList()
		end)
		local search = UI.textbox(page, "Search", "Song or artist")
		search:GetPropertyChangedSignal("Text"):Connect(function()
			Player.query = search.Text
			fillList()
		end)
		local countLine = UI.infoLine(page, 16)
		countLine.TextColor3 = UI.roles.Muted
		local scroller = create("ScrollingFrame", {
			Size = UDim2.new(1, 0, 0, 300),
			BackgroundColor3 = UI.roles.Background,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = UI.roles.Outline,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			LayoutOrder = UI.nextOrder(),
			Parent = slot(page, 300),
		}, {
			create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
			create("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8) }),
			UI.corner(7),
		})
		stroke(scroller, "Outline")
		UI.button(page, "Rescan files", function()
			table.clear(Player.cache)
			fillList()
			return #Player.visible() .. " songs"
		end)

		fillList = function()
			for _, row in ipairs(Player.rows) do
				row.button:Destroy()
			end
			table.clear(Player.rows)
			local list = Player.visible()
			countLine.Text = #list .. " songs" .. ((Config.MyMusicPlaylist or "All") ~= "All" and (" in " .. Config.MyMusicPlaylist) or "")
			for index, song in ipairs(list) do
				local button = create("TextButton", {
					Size = UDim2.new(1, 0, 0, 26),
					BackgroundColor3 = UI.roles.Main,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					FontFace = CODE,
					Text = "    " .. song.label,
					TextSize = px(14),
					TextColor3 = UI.roles.Font,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					AutoButtonColor = false,
					LayoutOrder = index,
					Parent = scroller,
				})
				button:SetAttribute("NoTheme", true)
				UI.corner(5).Parent = button
				local bar = create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(3, 14), BackgroundColor3 = UI.roles.Accent, BorderSizePixel = 0, Visible = false, Parent = button }, { UI.corner(2) })
				bar:SetAttribute("NoTheme", true)
				local row = { button = button, bar = bar, song = song }
				button.MouseEnter:Connect(function()
					if not (Player.current and Player.current.path == song.path) then
						button.BackgroundTransparency = 0.6
					end
				end)
				button.MouseLeave:Connect(function()
					Player.highlight()
				end)
				button.MouseButton1Click:Connect(function()
					Player.start(Player.visible(), song)
					for _, refresh in ipairs(UI.refreshers) do
						pcall(refresh)
					end
				end)
				table.insert(Player.rows, row)
			end
			Player.highlight()
		end
		task.defer(fillList)

		-- Player loop: next song at the end, skip files that won't load, keep the game's music
		-- quiet, and give way to the script's own music mode (if it has one).
		task.spawn(function()
			local wasOn, otherWas = false, Config.MusicOn
			-- The window is parented at the end of finish(); wait for it before watching it.
			local waited = os.clock()
			while not screenGui.Parent and os.clock() - waited < 15 do
				task.wait(0.2)
			end
			while screenGui.Parent do
				pcall(function()
					if Config.MusicOn ~= nil and Config.MusicOn ~= otherWas then
						otherWas = Config.MusicOn
						if Config.MusicOn and Config.MyMusicOn then
							Config.MyMusicOn = false
							for _, refresh in ipairs(UI.refreshers) do
								pcall(refresh)
							end
						end
					end
					if Config.MyMusicOn and not wasOn and Config.MusicOn then
						Config.MusicOn, otherWas = false, false
						for _, refresh in ipairs(UI.refreshers) do
							pcall(refresh)
						end
					end
					local sound = Player.sound
					if Config.MyMusicOn then
						if not wasOn then
							wasOn = true
							if not Player.current then
								Player.start(Player.visible())
							elseif sound and Player.paused == false then
								sound:Resume()
							end
						end
						if sound then
							sound.Volume = (Config.MyMusicVolume or 50) / 100
							if not Player.paused and not sound.IsLoaded and os.clock() - (Player.startedAt or 0) > 12 then
								Player.next(1)
							elseif not Player.paused and sound.IsLoaded and not sound.IsPlaying and os.clock() - (Player.startedAt or 0) > 3 then
								Player.next(1)
							end
						end
						Player.muteGame(Config.MyMusicMuteGame and sound ~= nil and sound.IsPlaying)
						local current = Player.current
						if current and sound then
							nowLine.Text = (Player.paused and "Paused: " or "Now: ") .. current.title .. (current.artist ~= "" and (" - " .. current.artist) or "") .. "\n" .. clock(sound.TimePosition) .. " of " .. clock(sound.TimeLength) .. ", " .. current.playlist .. ((Config.MyMusicShuffle and ", shuffled") or "")
						else
							nowLine.Text = Player.status or "No songs found."
						end
					else
						if wasOn then
							wasOn = false
							if sound then
								sound:Pause()
							end
							Player.muteGame(false)
							Player.highlight()
						end
						nowLine.Text = Player.current and ("Off. Last played: " .. Player.current.title) or "Off."
					end
				end)
				task.wait(0.5)
			end
			Player.muteGame(false)
			if Player.sound then
				Player.sound:Destroy()
			end
		end)
	end
	end)()

	---Last step: the list of pages, the menu key, and showing the window.
	function UI.finish(firstTab)
		-- The page list holds two sets: this game's pages and the Universal ones. The button at
		-- the top of the list swaps which set is listed and is named after the set it takes you to.
		local order = 0
		local sets = { Game = { rows = {}, first = nil }, Universal = { rows = {}, first = nil } }
		for _, group in ipairs({ "Match", "Play", "Menu", "Universal" }) do
			local set = sets[group == "Universal" and "Universal" or "Game"]
			local opened = false
			for _, name in ipairs(UI.order) do
				if UI.groups[name] == group then
					if not opened then
						opened = true
						order += 1
						table.insert(set.rows, UI.makeGroup(group == "Universal" and "Universal tools" or group, order))
					end
					order += 1
					table.insert(set.rows, UI.makeTab(name, order))
					set.first = set.first or name
				end
			end
		end
		UI.sets = sets
		local switch = create("TextButton", {
			Name = "SetSwitch",
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = UI.roles.Control,
			BorderSizePixel = 0,
			FontFace = CODE_BOLD,
			Text = "",
			TextSize = px(14),
			TextColor3 = UI.roles.Font,
			AutoButtonColor = false,
			LayoutOrder = -1,
			Parent = tabBar,
		})
		round(switch, 7)
		function UI.showSet(which, select)
			if not sets[which] or #sets[which].rows == 0 then
				which = "Game"
			end
			Config.MenuSet = which
			for name, set in pairs(sets) do
				for _, row in ipairs(set.rows) do
					row.Visible = name == which
				end
			end
			switch.Text = which == "Game" and "Universal" or "Blox Fruits"
			switch.Visible = #sets.Universal.rows > 0
			if select and sets[which].first then
				UI.selectTab((which == "Game" and pages[firstTab]) and firstTab or sets[which].first)
			end
		end
		switch.MouseButton1Click:Connect(function()
			UI.showSet(Config.MenuSet == "Universal" and "Game" or "Universal", true)
		end)
		screenGui.Parent = guiParent
		for _, object in ipairs(screenGui:GetDescendants()) do
			pcall(UI.fitText, object)
			pcall(UI.classify, object)
		end
		UI.selectTab(pages[firstTab] and firstTab or UI.order[1])
		UI.showSet(Config.MenuSet == "Universal" and "Universal" or "Game", Config.MenuSet == "Universal")
		panel.Visible = not Config.HideOnExecute

		table.insert(BeyRivals.connections, userInputService.InputBegan:Connect(function(input)
			if UI.capturing or userInputService:GetFocusedTextBox() then
				return
			end
			if input.KeyCode.Name == Config.MenuKey then
				panel.Visible = not panel.Visible
				UI.showTip(nil)
			end
		end))
		if Config.HideOnExecute then
			UI.toast("Blox Fruits is running", (SHORT_KEYS[Config.MenuKey] or tostring(Config.MenuKey)) .. " opens the menu.", 6)
		end
	end
end)()
local create, statusLabel, panel, nextOrder, makePage, rowBase, rowLabel, heading, toggle, slider, segmented, hint, cycler, button = UI.create, UI.statusLabel, UI.panel, UI.nextOrder, UI.makePage, UI.rowBase, UI.rowLabel, UI.heading, UI.toggle, UI.slider, UI.segmented, UI.hint, UI.cycler, UI.button
