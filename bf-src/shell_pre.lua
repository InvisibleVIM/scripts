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
			["ui_chams_hex"] = { 256, 256, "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" },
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
			["ui_legit_noclickdelay"] = { 16, 16, "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAHcklEQVR4Xs1aS4gcVRR9n+r0xAmNomgEPyAYBH878QMSycZsRDASV+pKXLjyt4hGRTREjOLCrSi4iATBLMQYdBGYEI1EEAKKPxBx0OhIMDNpq967912571P9umZ6qtPzcQ4009Vd1XXPved+3qsRYgSISPNXZVk+CQCzxphn0qlEVIy6bsOAiBQbAxZmKAIBD/f7/Wv5cyZIRHLDGNxEImCMOUpEDgAr5oGIfwPAw1k0fKQ2HJKEAODDaLhFQJuiYa19j4guidH43yTlZTICXh5EtOC/J0EkSCOic+igKIpHEPGktfYeKSWwnFLU1hPLEfBQSnkCJCjZJSMRq7W+vlDF5wDwnJRSSClditx6oZWAc65fWx6CwmwYBXI4yAmt9SsA8Fm/379aSonrWaVaCRDRfJaw4e2g9iiWDqKPxo5ut3vCWntvlBR/1/r7K0XrDZRS5+ubjC6aBQKCUuqqoiiOWGtfZjmth6RaCQghagkN0iCD5ICw/oV26NA5h0VR7EXET2iBrlxrSbUS0EKkKlSnQJMIJziLiwQpck45dFYptdNtdl9aa3dESa1J41uOgBc8EP3b0H08HEpozpX4BX9OhUNkEtcopY4CwFMcCSm50q5u42uNQFEUQUIULWY7JR+6QUKT4BJa6ypQkQVLiq/TWh9AxINEtGW1JdVKAABMHYFofDB1OKOHjij0DZYUnxkl9ZBz7nhVVbdESa1K924lQERVdG2w0RtX94I6CnWba3Aj4The3DNYUrcWRTEDALuzUruigbA1Bzqdznmv7yShdLvmbYcYJISQxcBxXoCUqqe1/sBa+2ostSvKi9YIVFVVOUTnRR5sGU7iwQeLy2zm3FCluNRypfWz1B4A+Ojs2bMXryQvWgl0u11LQrgsR0ejGZXmMcdDCknOD4Xcve/v9XozVVXdOGletBIoy9IqKY2SKo6nwf5suLsg+GobiHGV4ry4ifOCiHYmEheyUGrNAUSsSAgbSuei4jNAMwfScdRO+ptHkkJy8wjC64qPjTFPMwm+y7gkWiMwPT1thRA4lJdLwfevLHlz+Xjy3CzyC1MxlmkEoU6n8zoivpYld6t9rScI9r4QoRcsh4E0sjANjE6NLnFMXDwxnlpJyCipZ+MqcCoOg0tk0gDjEAAZSATpswaSXbls/FDXwKh7x0aXsyFBvFDyeaG1fsA5d+TcuXOXtclpHAJchVIzq3UyLPlwlCvIY+DmeBgTqcG0kT4sqb5SavvU1NQ+jgIvDEcFf5x2zt4vk4Xsp3ruqQ1pGJYZnp9f5wH53+BNmTzFpZRSMYQQF3n+Unaj4SNlNJIA3yD+CAFAklA9U9c5m7Sfezvr1n4G98NeiJAUwhFbqvWSXuVtGyHEz0T0tTGGuzWbMSgiDSwbAS5lkYifSMP7RgdYonmFll03jAFICFVov4/k0P0jpJgVQvykhPpWKHHaWvtjWZa/9Hq9v3I7kzOXQpuEkqM9gVAxRvSC+vOMYHYukXC60MoJsR+tPdzpdH4TQvweNT6E2AOYqF9DjNI/oy2Jk3/rHKhzYdSv5pVnODqBjnNbN23adFJKORvLJHfeDu9kHDp0yK/a2GhuaG3GM9oiEOyNqzKpuEGGWCxCNFZK4WKVbS4YNK+XlVKPGmPe7XQ6M8eOHdOx806McSMQJOStX8730intwb+7eFyKnyil9nH0t2/fHpd1k6ONQEJYF0fUrq3nHa6IkpRWPGU+DwBvRRLodyziFbyjx9uSWuu7EHFXktDk5rcg7bBZtG/yqoOXlwjgENABQHhZAETejPN4IkbqcgSc4507sMCv5vl8/D0RbebNr3EHt6UwXgRc6MSpJNU7ECRQF1orpfoA8KCU8m0iP8P8SYL2x6bkBhf6H2GDUWu9zVr7GEeBc6HNmRMhRQAA9votdgDDXo9RMHHbfZaI7oie52rid6nZuwDwQ3i2AJCiFv9ycBAA5ojoinj+eM5sYKyLnHNxf7RusaC06jjnThtj7pZSfsGlUEppY+njUsh582IWuLg+9otr7nQchUsB3JNt887EyCLwOKcAApacB9Hzny73gCM+glIAcDzmj015EyOIGAKxQETXrcnzhUSg3+/vjkb7TLXWvp++G7XTlj4nojt5F55llCV+LADWP/Gx1h6MElzdXIhekXNzcz1jzGFEnAWAPfFmrU9kEgk2MOQQ+hzKX7yrzQSNMbetCYkcZ86c2ZIZP3LETUglkoi2IWLfiwZ8ac1IhOdu/IBkzQikSExygxQFRHwjRaHuI5EIb7FEKd03yT3GxiQNJ4vCVp71+TktNzdO5NAIrc+PWG6/I6Ju7rA2jFVGE8aZDptIJVJK+QcR7eNBiGfSeqIKCxbF5UhrfUNsbvz16ib0SpA1tykA72U/ggyV1SAjjsZXbQv5HBcUgUmRNbcSEV/wHS3bZ/V9Lczp/Jh22k8c4WFIa6FYV2TN7URM6MoXUfD/BcDGU1VVL61pIq8EqSIZY25PlScBABaqqjpw6tSpNE9tLO/nvYHfl2W5CxG/QYRfEfGd+fn5mydxzn+o3TqCZ9pAXwAAAABJRU5ErkJggg==" },
			["ui_lens"] = { 256, 256, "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" },
			["ui_mist"] = { 128, 128, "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" },
			["ui_ripple"] = { 128, 128, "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" },
			["ui_splash"] = { 512, 512, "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5QkhWRZYwjDlepk6sm6e0E6o9Ds9kw2AjXQssZBWtzvnzyMnTuAe5oC3L8jz5zEnTqBngZO3ksx9dmZt70Ttc3O2df2+A26782RvZRvOtuaQnPQNwMfqXpOpOl1RLexepLiaUXEFeo2jgqHoWhW65sGErEi+LNhJqwGYx4dQVZxCJobYad5YwNBwKVWjLHdbqvP9NO4118hX+I/ufj0l46qlaI2eOGHIWbqzhHJgKGMoGIPLWiPyYogxNE2+AiyxNl8JBhAnuDDMX5ckEIX5vWyEIMsIjBA6IcBRMJLn6MhARDCZo6mOmg2pmYzVKGQ27mJloxVhO73X57lpAGydCnp3uDW5/Z8dd5K8relsBNKKpX6ylXWmNSxzuwFHKy4kt8fx2u/d5H34xt/OcEdjPz9XW+4F3MZtaPf0+IeCx2yrDcDWa8OpKcJGidCmlCWi5BKizBDYPMCXtBuAaSvWR6C3wr47Bc0ciXWkJiTWmHoWUCvWSfbvJ7lfMCHfAPQ8z3taWjHWVVVa4aXv+HPmjNozmv+59W+tv+fhaO98fTtEtarK48gu5z0cvX2e2+fqiZ2b9d/7LIdyf2Y33PM8z/M2s75iPn0aoRWY6fS6157u+KGdprnNP8l7nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5otFQ/AAAM6BJREFUnud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5T4vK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9cCD9hy0tpEtpcb17rbFBqAA5jLYQYhqSwS2DxOsYpsGa+oYKSOm0cp3UoJ6R8y2UsffSxv8rs0pTmv5UuOCI0u7ybIlXDkmnRsiPnZ7Uuh95wb4cuLBtXuDL4IdABuRV7DWILt3A/P562YcemwINzUFWYY2hnFchfgoymWYO4ZrzeXg7CYNwJOt1t95kMHLGI5BdDWfEFqcwFiLGIPcNMge06o7d8P8PGQO7R/CxeBuQnY8vy52fK/vM90AeBAPOg6000+cl9vsvG73+XtS3+Nt7pEqUgF1txrv0H7q53ZlcLodd8SIPkySXV/RP3kdkz7NZTARyFGQCZDZKWRfawXHzXaFPQSDm3zWHMBs/vOAQ91edHoKhvajw6BXQWPQ1rCiexYq+Pv5zDQAPM97nt3ZS8Q2VsR3x3PA9+54nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nud5nucB8P8HTn+X/AYirn4AAAAASUVORK5CYII=" },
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
			["fx_Glow"] = { 64, 64, "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAGtklEQVR4XuWb2W7jSBAE7b1P7P9/6eztRQ4Ug3RuVjdJWX5xAQIpWSKZUWf3YJ5fXl6ePrJ99ZHFyz48gG/eOQKeD97v3fLy0QBS8FEAaQ8D8ggALpLz9tlkEsv3m/A3hfGWAFLs7v0KgAwQfnR7ExBvBUBiXXCeJwxZpoML4lxHXvp+ir4bwr0AmlBgTH9r4rEmfPVZ/u603QOgeV1t1QFM56sIcK9P5/8WpZei4SqASRgAHESDcgaAxAKCc2oEn1+OhCsAUnyK1vv2Wf7OIUxhLsG6FsJ1DZ1z1O8yGk5FwlkALmISDgA/6ndTJLj3POQRrSMv7o9oB+cgDkM4A2ASn4K/voltIBJCtjUPdRfu5/9YnUG0R8qpdDgKYCce0Tr6uQQnkOwSLQJSsN5LOOEPBLdLEI4AaAUP76ZwAPhxBaFFQIrXtSRY13Hv6zyLKYDyuqMdAYCRxy3kEazr6ZxjAvEC6W00cx+PSyTiPX3SMue9WyxtB2DV7lycC9d5vs/UyDRwAIQ64v9+evr8SgA5SdIaW4qNRXEFYBX6ngLu/W9v4oHgx0yLFgHpeYTrfjr33yCYo88EvqBaFsVdBJBj2dvJa8Jd10G8jn7uf/NI2AGQ4L+iiDavJwCJZ6NnmwoTgFXou3j3PkIB8N0NhAPx2tAAZNjr+oJA+LeiOY3Lh1JhFwHZ/loB9DB38QIABI5eH1wUE50AkPMIPyKeFqjv5gpSGi7XAFKggcgKjziEf38DwPuE0AC4eJ8fPPSB1QYlxub0/gihRYCHJjfms6kFIj4jQBB4eUSQClxfovC+PP+n5b5/ZxLvrdIh4EAviq+i4UwX8NnfhxsvhF4HJFjif7CjQ9DvEgDidZ0WId4l/NyHJeYVhiKcV9NgVQSn8PeBKGeBKQJ+vIEQDCAgUqaHVfjL87pGwsnpkGLJ/YmASbxHwivbRcCqBkyzAFGAUInWSxAAQT3wdoX3f4/IcE8LUk6ZmZbZwUbxsgSQg8auHfrNW0t0CBL/U0DQb2TyoLwv8UDxusBM4OJTuE+KDQIgmBsqAOwsiKkjKJwTws8GAQdIoMQDhJRQVOjl7TMnyqPCayfYzQFOraXDqj16Z0gIv9wg6HOZvM+zKBokWn/j8+b5KTq9ZU6T4xfbAcg2uIOQ7TLXCRJFPfj1BkH26fZEXgjPis727c8+2g5AWiO68kQDonsKhGrCb3aDP6zAtWXzdJ8jzzgaBefD2tkIaMPEtBiZNjkIc8KeFFC+62/sB7CS210/rQ48k+0A5Ha1bPdAPq766s77PPdV2FMEBUSdQCD0XWBcAZJ7A5cBIBhbiWdayyUtwunztDqGGhlt0CE4iLMw/HmXNkWAE1x5PUVP4jUP+JDD4NMGoSMQuA/3nxyTjvufJQBCPldgeYO2FJ3E58pPv1VUCMo0Ch+B0J7hNIhVDcj85+J5Y4TnZkZufxFJCme1wWkxRKooYqgJUzp4fZiiIdP4la1SgNExq3krcr6W942MXNIy5bHen5bDQFCR1EvvgZAFMotk6x4jhF0EpHg2G1ihsQ5n99b38KYdH2b7th/AogfBDoB1AbtG3jKPQtjWACfli4dV+LNl7aszH0tzv481wm5LDAh+TAhZDDMNXE8W9s+2i4ApDYgAF+3/eOHV1zuFe//Ipihh7xCIAK89q1nhUg3I9oEX8ayLmtbe3Jjv5mZGRgnr/yymeD1rgIPYdYTRVkVwBUEP2RYnbh76+n6u7hqA3P2h4PmRcx+Ozs4FX2w3CrsXZXpoNhuB0Kx1itzI2AHwSPDCR6HMVPD89/Ol7WpA8yggJEAPyfuMmNzIpD1S/RsA0iAjAW9nB9gVQe9i1XYR4CurbIlpOTh5nfChKLewiLLsNFnkiAg/+ndWq8fTNWAV1m5tg6QJacNR/ra1Wqp7gzF5HxCHbBcBeGdKBf97RkgOS22XJ6+7g+CpwbmnWlsLLO0IgISgGzIRTgL4u47yVBuSpgjwAjotutrn/G6b925HAewgJPn2jxVt+3oC6GKa2Kz4l8TLzgBoEHLnta0d9J1JvC+GuP60+PLISEDpgMN2FkCrCcwFeggJ5WGYGUgHH5xkLQVWEHai66y/sysAEoJunHvy/hmArgJohc1bnkM7bVcBtEiQpVg8vROP5SzhXm0g/PuX7B4ADUKLhowObEoBv25W9AbkLrsXQHrO37OUzkLZhie39Oru/V32/ID/OeoCUzwpsTIEZyRMsO+yt4qA5sH2me8yHYXQUu3N7BEAdjCOmEfBQ+3RANLeTdhR+/D/OvzhAfwHjFxT3pLKV94AAAAASUVORK5CYII=" },
			["fx_Rain"] = { 16, 96, "iVBORw0KGgoAAAANSUhEUgAAABAAAABgCAYAAAAU0fKgAAAA1UlEQVR4Xu2XSw7DIAxEoe39L5pdL9CKJJayMUZ9jkwBS1lmPB9DnLy9P4nUg7xcqn+AnNL+qGVJQADXzioLzOBlxKh2lqoxEP1VH25l0FQ1BlfqqhdYgsVATI5jIJ1nZjBACtZ9YU5i/BygFFyOc7yJmMHsJpY5wB4ggKYVyPouoNOIPXCRgEzEElwAUArLxGPJRnOwTDxMfJ777k9bGk4BAwwS45+ngGMcYBKXBIdbeZk4jIn4SsMAaD/oYxKxBxgg1sTSXSSof7DWL0+sBJdBmiHGL8UEBY9MAs/sAAAAAElFTkSuQmCC" },
			["moon_2"] = { 64, 64, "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" },
			["moon_3"] = { 64, 64, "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" },
			["moon_4"] = { 64, 64, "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" },
			["moon_5"] = { 64, 64, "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" },
			["moon_6"] = { 64, 64, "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" },
			["moon_7"] = { 64, 64, "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAANv0lEQVR4XtVbW2wc1Rn+z5nL7szs2ru248QhhAIhDikFVUZQKIS0VUsf+lSKaMVThaiqVn1opaoVUpWiPvS1T5UCEjy0Uit4qVBfUB8cl4uAErWEcAmJAgkOudp7v86cc6rvzMxmvV6vd9aOCZ+0Wnu9njn/f77/ev4huoZQSnGllDk/P2+OcBtG1Hl9caCUYkrNm3jvXrVSylBK5S5fPnN3o1E4eGn57EONRuGbhw8f3k1Embvueii3Z889Y3NzcxYR8T4Sr7jeZmGUnekL7DZ2jDEmiCjAl8rNK/stRff6gTxQrl66V0gxY6VSOW5yyrgeKZJUawe/JpqaJ9MYY1ZK1FrCv23/g0KRqjI/KHHOyydOvF4lItV1Yyij+/eRsWEF9AhOV2qf7rKU/UMp5feDZvseJ5s1TJuo1WqRVJJ831dBEKhyuSx9P+BSBi0iklJRwJhUQmBNwjQ4c8k2pqWUct++B2rCooLDnIvHjv2r1iX8hhWxIQWA1tGO09LS+Tss2/gVKfWI63pjvt+mWq1OxWJRMMZUl6KYEILV6w1ynDRnkoXUDk1G4bv6V2I+3hnjTJDwuOTZpqrvnJ09UGrYcvHsu68WIkVsSAkjKSCyb033xcunZ8fd7G+EEI+7nmOXyxUqFAoB/ghbZowZoSChnHgXQpCUMvJxa6DLhzDGpSKYlmLCkhOpgOVnZw8Ummn26Zl3ForRFUZSRD9nMxAvvPACdh07JZeL53+R87Jvuq7z4yAI7OXlghBC4G9QLATfPMcVKYTDVLgSUIQt5Z37939tDz36KO4F5iS+XyIGxJR/++2FmbHc5POZrPdwrVqjRkPvuME517t9TRErglhAUjLBjF1731/Myz33nDh16q1ypIShHeTQDEA8B+Xfffc/X8+O5Y56nvtwuVQO4NCiHR9K+0opMgyDOMeth17nakSKgK9Q0nSYZd61b9+DM0mZMJQCIuGD/77z5pNp1zkilZqR8GSMQSlDCd4N0zTJdR0SAn5gg1CKwSS0ozXk7K0wiQTmsK4CkNQwxoLTn7z/5Pbt256BbXueJ92Mh8RmpNXj/8bGxmhiIk+WBSv0yUxkjD3oYoPJ+I23337gtmGVMFABoc1/I7hw6ZMnb7hh5zOO44h8Pkee53KlvfhoAGkQBUJT2ES3gSyUeFvyYJd2jkMwYU0FxA5v8cLH93mee7hWq0vf93W2N+rOx2EwCAIqlcpUrVZJSiSOm4hICQGx3bOz9+9cTwl9FRAlLfLChQvbM67zDwiMRXPOE9v7arYqqlZrmgGhI7wGgEkwoyUYv+2mux7KDVLCWiuAb1OWHfzFdd3pZrMlecLV9vON+KzdbutECD+P6EKGA5wjk9JqBfuiAqsvVikgpv75i5/8PJ/Pf7tUKgVJ4nts32AMmNOriCDYZMoPAONcGgalKxX71rVYsEIBMfUvXjy7J5Nx/1gql+HpEngpRuVymS5fvkJXrizpd+T83UrA7m8ZtD9gvrD4jr1zD031U0IvAzT1Gaffea6XDYJADhvnIWSjUadKpaJ3Hi8IWywWqdVqd5Rgmgn0uUngnEtW9b/Ur8/QUQB2H5ne5cuLs2kn/VihWITwiVbbaDRRuHSWHdq5omYTn4e1CpKgq1/YJAkHAb5AKhGYLHPnnfetYkE3A/Ry2kHrKdd1UyhqkhQXyOqCwF9l8xA89gdwepZlaSVo/7AF8msoBXcg223jRjp0aAXr9S8ob7H7CwsLM0LIRyqVKj64RjGKKJvN6AwQXZCtApOG8JXK7n/x5RVhMRLyiKb6+ITzeD6f86TUeX6iDUKKgMyuX5KEz7svh5+z2SxlMt7mZoLrgFlotsgd3V+LFHBQHjp0CDL8IPpjIuEBpAmmaa1SABRi23bfpaXTaUql8Dc0fzZSDAwBmIFUoiWM3P79j+Kmmn7o3sL5ybfeenV2amrqq+jZSYkaYIiLdgGZHXYVrbB2W3ezNCCk46SjDtBKbCSlHgmMKdPkdtNYhBlcgo+D2sECedMtu++fmpiwlwsF0D+R949hGJwmJye110fCY9sWpVKpkdZ6LWG3jVgBZB45ckTfy+TGARWyYmTPFGd+nufpa8b5wHUDpZhUUhpkZOPOET948KBQSqUVyQewc2scSiQCzAGvLaf4EECDVXLlzM19z9HCIvMrFAopqdT2KE9PaP1fMDCmpGRGgZo4gQqjgODNPZ7rpqP+Xl8FIHTB0ycsCgciYaTdNBiGYkGt5WrTD421nTNN11JKrcj94wUig2s2W9Rut3TchlePs7lRaY5r+75PfoBTNL0ZWwjFTC71TbUClOJ+ryBYII6zfD/AQQdVKuHxXJzOTk9v084OGV1SJeDaqBKLxRI16g2tAKTLWwlumLqnFymAnG46QiAIjEWhgYH2VUh9RjAQfIZSF44OuT0yuiTA9dEO0w3RkQLuxhEEbX1n7QMY4x0OQhG1Wk0LCaG7k5oY+FyIsOGBUre35h+EmPpQri43trA90I2UtLWvi1JhWZZR9wYC4zWss0PyA1OJ21zD4HrID4QdHuFHDLia+SWxxbinB4Hg0L5IQCzsKEApGSAChA5xZSK4VqjC590BM4kjBLs+rxAYg3GuBdUMSJv5D2rVWt00zRUHdnBy6XRKl7rdAoLutp1as/wdBFwHjhMVoj4T+BycoBBc+pwQ1rQCWK1Wa0hFlauHlleBeD8+ntPCxmUCzvVQ+YVn/CFWtLqGwPj4WFgofQ5OENmvl4t8wPz8vDEzM1MzOL2ZTqVQn8vuxgZ2DAJv2zalKz28T0xMaOcXmwyqPuzqsGaA70FhU1NTUQitJ1bgqFBScmJ+88vT00hAiGez2Wh0gy9EtqnCTg3veOu4ygNt4wwwLnjwOxKiYYWPEX9/2GizKUAdwJlh+6ry4osvgnvMnJub0yRsN8RrjVRD4mAkpP1YlP62O5VdvGg4MLAECkFaHHd/vwgwSbEgY5Q6potuEJqiJ0+ePGan2UnHcWYbjQZqAg7qQ8BwpgenPIgSpOkfe/LrIaYPDaWYT8xvpwQGrLQFx51fY+/evS0p6Z+uo8vkFSERjIjtHO8xbfvRPqwaESKvvl8XiOhv+FRZfOMN2H93JhgKbDDz+Wqtqud9uhcd7/J6ux2nucvLRX00ViiUopT3+mgxKCW5ZZkXu2WLM0GYAZ+cnHmv2Wq9ks1mMAOQKECFJ7++Frxer+taAjXF0tLy5ozCbBDw/kywhuNUl2L66yjQdV29TUKyP0ghE2dqUEA48BCe+8cNFKTWjUZja719LxhT6NrbnD47evQocvYOJTsKwMkQWDCz7cb5Sq16JJvNYAZoaBbgaAwVYm9Yi2cC+vmLrQJ2PxDUdJzm+e7d72UAEGpG0O+TsgACdmeGvT7kc0O0+2nDWOzd/VUKiFhgTE/vXqhUK3+eyOcNKeVQrRr4uaQFTtLvJwY8PyNTSFV8771XFvsNUfY7ANUOkan6b8vl0mnXdaGEdUfCBh2N4firV9gt6Qni0FcI5VqZj9Y671ilgHhae9u22yuVRutxpD6miRO09Sd6PA+NVphCOCARj8Kl084q80CEwDRJ0OkjDEW04aHnmZXFJTsVjdj3HabuewQeZYfGjTtufqNcrvxsfHysMxa/FiAwqrt8fkKX0PjZcRyanJxYMRUSRgvMF8dDE5sPHH4IkjYT/NyJE69/Nmh+eM0ZgMgfmDt33HJ4aWn58GR+MhzpHAAoAakzhMYrnAS9WiXGtI/7jSOfwQ0CYyogaXNFhQ8f+9apQcL3iwK9QGg0p6d2/7RQKjw7mZ+w0P0aZA69WWOv5axonW22BhhTgpTFpCzt3GYdp6efhu8aeJeBUyCRP4ASjInczp8USsVnpyamrMhE1nWM/XDNxuRg86C9lKUbpu13FxYW4FTWzcHXHYOJlKAjA5RQLC/9EpEhlbLxSFxiz7Xp9X/0iI0WXvBzp+7YdaxL+HU5NtRYRvTMD+iMw9Q/XVw6+0Hatp/P53MzhUJRNxaGnSnCmFyrFeYMeIn1I+zaiOI8zryVJT86+d7r5+jDztfXFX4YH9BB/JgMxue3T+5+ubhcuLtWr/8dEcJ1HS6lhKkMNAv4AzRRwoMVSUvLS1SuojfpUaKTsfAhLMyc2yREmUv638l33jg3DOV7MRQDuoHx+WicFuHlR0vFCy+lbOOpfD53B06JGo1GXD+ALatsEMIjXzhz5lN92aGbwvHTZFKi3WBKxZq+ojOnP3gdF4pH+oba9W6s6wP6IQqR2AY+mdvxt09OX5yrVmtPSCmPgxFjY2OGaRpMSV1MxWcOncVBCcgT0k667/W7aIc2lP4/KchkpCw0dbiUH497zaOn33/t7EaEBxIzIEbkHEFFJEltInru+PHjf7355u3f9UXwBBF9I5fPYRRFH51h+kRKJQ2D4YFJMkwuPdfjjutKIj8UNBJWz/hiqotFh7dEATNUkQl+adyrX4mKGiDO7hLvfIyRFdClCNh+/IwgFPESXrXalV31RuM7nLEHhRT3cs5ns1mXW6bFMxmfhBT6bIGU8oikRQqnlVIKxiXTDUizKZSqUrtdHh8Xy0ePHq130WXDgm+aAvQ2hDvXUUT0BCiqr+fwAktaraW9ktT25ULxK0QqVyyUVKvZNlq+/DcR/9QklmpwSzgkam3JghMnXsEjsr1OddMEv+ZQ6pB+dB7Cb+BmEDh+XRP8H9PWb4gsVXH2AAAAAElFTkSuQmCC" },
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
