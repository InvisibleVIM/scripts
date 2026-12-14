-- Potent Hub loader: one script for every game.
--   loadstring(readfile("Potent/PotentHub.lua"))()
-- Works out which game you're in and runs that game's script from Potent/scripts/.
-- Re-runs itself after every teleport, so lobby <-> match keeps working.

-- Start-up trail (see PotentBoot.txt): where a crash right after a join happened.
local function crumb(stage)
	pcall(function()
		local line = string.format("%s %.2f %s %s HUB %s\n", os.date("%Y-%m-%d %H:%M:%S"), os.clock(), tostring(game.PlaceId), tostring(game.JobId):sub(1, 8), stage)
		if isfile("PotentBoot.txt") and #readfile("PotentBoot.txt") < 300000 then
			appendfile("PotentBoot.txt", line)
		else
			writefile("PotentBoot.txt", line)
		end
	end)
end
crumb("attached, autoexec=" .. tostring(getgenv().PotentAutoexec == true) .. ", loaded=" .. tostring(game:IsLoaded()))

if not game:IsLoaded() then
	game.Loaded:Wait()
end
crumb("game loaded")

local httpService = game:GetService("HttpService")
local replicatedStorage = game:GetService("ReplicatedStorage")
local localPlayer = game:GetService("Players").LocalPlayer

local FOLDER = "Potent"
local SCRIPTS = FOLDER .. "/scripts"
local KNOWN_FILE = FOLDER .. "/games.json"

-- Every supported game: name keywords (matched against the experience name) and a fingerprint of
-- the game's own folders as a fallback.
local GAMES = {
	{
		script = "TwentyOne",
		names = { "twenty one" },
		gameIds = { 5665954430 },
		fingerprint = function()
			local events = replicatedStorage:FindFirstChild("Events")
			return events and events:FindFirstChild("AskPlayer") and events:FindFirstChild("UseTrump") and true
		end,
	},
	{
		script = "EpicMinigames",
		names = { "epic minigames" },
		gameIds = { 110181652 },
		fingerprint = function()
			local values = workspace:FindFirstChild("WorkspaceVals")
			return values and values:FindFirstChild("fullminigamelist") and workspace:FindFirstChild("REs") and true
		end,
	},
	{
		script = "AnimeAdventures",
		names = { "anime adventures" },
		gameIds = {},
		fingerprint = function()
			local endpoints = replicatedStorage:FindFirstChild("endpoints")
			local src = replicatedStorage:FindFirstChild("src")
			return endpoints and endpoints:FindFirstChild("client_to_server") and src and src:FindFirstChild("Loader") and true
		end,
	},
	{
		script = "BeyRivals",
		names = { "bey rivals", "beyrivals" },
		gameIds = {},
		fingerprint = function()
			local bey = replicatedStorage:FindFirstChild("Bey")
			return bey and bey:FindFirstChild("Sim") and true
		end,
	},
	{
		script = "AnimeEyes",
		names = { "anime eyes" },
		gameIds = {},
		fingerprint = function()
			local shared = replicatedStorage:FindFirstChild("Shared")
			local remotes = replicatedStorage:FindFirstChild("Remotes")
			return shared and shared:FindFirstChild("Config") and remotes and remotes:FindFirstChild("Cast") and true
		end,
	},
	{
		script = "GrappleStrike",
		names = { "grapple strike" },
		gameIds = {},
		fingerprint = function()
			local shared = replicatedStorage:FindFirstChild("Shared")
			local remotes = replicatedStorage:FindFirstChild("Remotes")
			return shared and shared:FindFirstChild("Weapons") and remotes and remotes:FindFirstChild("Aim") and true
		end,
	},
	{
		script = "KartArena",
		names = { "kart arena" },
		gameIds = {},
		fingerprint = function()
			return false
		end,
	},
	{
		script = "BokuNoRoblox",
		names = { "boku no roblox" },
		gameIds = { 590359607 },
		fingerprint = function()
			local questing = replicatedStorage:FindFirstChild("Questing")
			return workspace:FindFirstChild("S1c2R5i66p5t5s51") and questing and questing:FindFirstChild("Main") and true
		end,
	},
	{
		script = "WordBomb",
		names = { "word bomb" },
		gameIds = { 953622098 },
		fingerprint = function()
			local src = replicatedStorage:FindFirstChild("src")
			local realms = src and src:FindFirstChild("realms")
			return realms and realms:FindFirstChild("word-bomb") and true
		end,
	},
}

local function notify(text)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Potent Hub", Text = text, Duration = 6 })
	end)
	print("[Potent Hub] " .. text)
end

-- Games found before (GameId -> script), so detection is instant after the first time.
local known = {}
pcall(function()
	if isfile(KNOWN_FILE) then
		known = httpService:JSONDecode(readfile(KNOWN_FILE))
	end
end)
if type(known) ~= "table" then
	known = {}
end

local function experienceName()
	local names = {}
	local http = request or http_request or (syn and syn.request)
	if http then
		local ok, response = pcall(http, { Url = "https://games.roblox.com/v1/games?universeIds=" .. game.GameId, Method = "GET" })
		if ok and response and response.StatusCode == 200 then
			local decoded = httpService:JSONDecode(response.Body)
			local entry = decoded.data and decoded.data[1]
			if entry and entry.name then
				table.insert(names, entry.name)
			end
		end
	end
	local ok, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	end)
	if ok and info and info.Name then
		table.insert(names, info.Name)
	end
	return table.concat(names, " | "):lower()
end

local function detect()
	local id = tostring(game.GameId)
	-- A game listed here by id goes first: Twenty One had been saved as "Universal" before it
	-- had a script, and the saved answer kept winning. A saved "Universal" is no answer either
	-- (it only meant "nothing found that day").
	for _, entry in ipairs(GAMES) do
		for _, gameId in ipairs(entry.gameIds) do
			if tostring(gameId) == id then
				return entry.script, "id"
			end
		end
	end
	if known[id] and known[id] ~= "Universal" then
		return known[id], "saved"
	end
	local name = experienceName()
	for _, entry in ipairs(GAMES) do
		for _, keyword in ipairs(entry.names) do
			if name:find(keyword, 1, true) then
				return entry.script, "name"
			end
		end
	end
	-- The game's folders can take a moment to replicate.
	for _ = 1, 20 do
		for _, entry in ipairs(GAMES) do
			local ok, found = pcall(entry.fingerprint)
			if ok and found then
				return entry.script, "fingerprint"
			end
		end
		task.wait(0.5)
	end
	return nil
end

-- One hub per server.
-- (Only a second start within 20 seconds of the first is the join firing twice. Later than that
-- it is you running the hub again: the game's script is loaded afresh; it unloads the old one.)
if getgenv().PotentHub and getgenv().PotentHub.jobId == game.JobId and os.clock() - (getgenv().PotentHub.at or -1e9) < 20 then
	return
end
-- Claim the server now: autoexec and the teleport queue both fire on join, and detect() can yield.
getgenv().PotentHub = { script = "detecting", jobId = game.JobId, placeId = game.PlaceId, at = os.clock() }

local scriptName, how = detect()
if not scriptName then
	-- No script for this game: the Universal tools.
	scriptName, how = "Universal", "fallback"
end

local path = SCRIPTS .. "/" .. scriptName .. ".lua"
if not isfile(path) then
	getgenv().PotentHub = nil
	return notify(scriptName .. " detected, but " .. path .. " is missing. Run the installer again.")
end

-- Remember this game for next time.
if how ~= "saved" and how ~= "fallback" then
	known[tostring(game.GameId)] = scriptName
	pcall(function()
		if not isfolder(FOLDER) then
			makefolder(FOLDER)
		end
		writefile(KNOWN_FILE, httpService:JSONEncode(known))
	end)
end

getgenv().PotentHub = { script = scriptName, jobId = game.JobId, placeId = game.PlaceId, at = os.clock() }

-- Come back after teleports (the per-game scripts skip their own re-queue when the hub is used).
-- Not when the executor's autoexec folder already starts the hub on every join (it sets
-- PotentAutoexec): the hub then ran twice per join, and the game kept crashing inside the
-- executor's own start-up step two seconds after a teleport, before any script had begun.
-- The teleport queue is the one teleport-only executor feature in use, so it goes.
if queue_on_teleport and not getgenv().PotentAutoexec then
	queue_on_teleport('if isfile("Potent/PotentHub.lua") then loadstring(readfile("Potent/PotentHub.lua"), "=PotentHub")() end')
	crumb("queued for the next teleport")
end

crumb("running " .. tostring(scriptName))
local chunk, err = loadstring(readfile(path), "=" .. scriptName)
if not chunk then
	return notify(scriptName .. " failed to load: " .. tostring(err))
end
task.spawn(chunk)
