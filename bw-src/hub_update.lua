-- Adds BedWars to the Potent Hub's list of games (once), keeping a copy of the hub as it was.
local path = "Potent/PotentHub.lua"
if not isfile(path) then
	getgenv().BedWarsHubUpdate = "no hub file"
	return
end
local source = readfile(path)
if source:find('script = "BedWars"', 1, true) then
	getgenv().BedWarsHubUpdate = "already listed"
	return
end
local anchor = "local GAMES = {\n"
local at = source:find(anchor, 1, true)
if not at then
	getgenv().BedWarsHubUpdate = "hub layout not recognised; left alone"
	return
end
local entry = [[
	{
		script = "BedWars",
		names = { "bedwars" },
		gameIds = { ]] .. tostring(game.GameId) .. [[ },
		fingerprint = function()
			local ts = replicatedStorage:FindFirstChild("TS")
			local games = ts and ts:FindFirstChild("games")
			return replicatedStorage:FindFirstChild("rbxts_include") and games and games:FindFirstChild("bedwars") and true
		end,
	},
]]
local updated = source:sub(1, at + #anchor - 1) .. entry .. source:sub(at + #anchor)
local ok, problem = loadstring(updated, "=PotentHubCheck")
if not ok then
	getgenv().BedWarsHubUpdate = "would not compile: " .. tostring(problem)
	return
end
writefile("Potent/PotentHub.bw.bak", source)
writefile(path, updated)
getgenv().BedWarsHubUpdate = "added (game id " .. tostring(game.GameId) .. ")"
