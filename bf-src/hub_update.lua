-- Adds Blox Fruits to the Potent Hub's list of games (once), keeping a copy of the hub as it was.
local path = "Potent/PotentHub.lua"
if not isfile(path) then
	getgenv().BloxFruitsHubUpdate = "no hub file"
	return
end
local source = readfile(path)
if source:find('script = "BloxFruits"', 1, true) then
	getgenv().BloxFruitsHubUpdate = "already listed"
	return
end
local anchor = "local GAMES = {\n"
local at = source:find(anchor, 1, true)
if not at then
	getgenv().BloxFruitsHubUpdate = "hub layout not recognised; left alone"
	return
end
local entry = [[
	{
		script = "BloxFruits",
		names = { "blox fruits" },
		gameIds = { ]] .. tostring(game.GameId) .. [[ },
		fingerprint = function()
			local remotes = replicatedStorage:FindFirstChild("Remotes")
			local modules = replicatedStorage:FindFirstChild("Modules")
			return remotes and remotes:FindFirstChild("CommF_") and modules and modules:FindFirstChild("Net") and replicatedStorage:FindFirstChild("FruitInfo") and true
		end,
	},
]]
local updated = source:sub(1, at + #anchor - 1) .. entry .. source:sub(at + #anchor)
local ok, problem = loadstring(updated, "=PotentHubCheck")
if not ok then
	getgenv().BloxFruitsHubUpdate = "would not compile: " .. tostring(problem)
	return
end
writefile("Potent/PotentHub.bf.bak", source)
writefile(path, updated)
getgenv().BloxFruitsHubUpdate = "added (game id " .. tostring(game.GameId) .. ")"
