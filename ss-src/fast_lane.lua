-- ss-10 fast lane (lives at the very top of the built ScarySushi file, before the hub loads).
-- A farm run that has just been won hops through the lobby only to get a fresh server. The hub used to load in
-- full there first (wait for the game, 3 s settle, build the menu, 2 s grace) before asking for the teleport:
-- about 5 s of every run. When the farm itself asked for the hop less than 90 s ago (PotentScarySushiHop.txt,
-- written by requeue) the teleport is asked for straight away. Arriving in the lobby any other way keeps the
-- old behaviour, grace period included. If this teleport fails the normal route below still runs.
pcall(function()
	local LOBBIES = { [16454399300] = true, [17646166259] = true }
	if not LOBBIES[game.PlaceId] or not (isfile and readfile) then
		return
	end
	if not (isfile("PotentScarySushiHop.txt") and isfile("PotentScarySushi.json")) then
		return
	end
	local hopAt = tonumber(readfile("PotentScarySushiHop.txt"))
	if not hopAt or os.time() - hopAt > 90 or os.time() - hopAt < 0 then
		return
	end
	local saved = game:GetService("HttpService"):JSONDecode(readfile("PotentScarySushi.json"))
	local target = type(saved) == "table" and ((saved.Chapter1 == true and 16454414227) or (saved.Chapter2 == true and 17821427181) or (saved.Survival == true and 17820412646))
	if not target then
		return
	end
	local players = game:GetService("Players")
	local started = os.clock()
	while not players.LocalPlayer and os.clock() - started < 20 do
		task.wait()
	end
	if not players.LocalPlayer then
		return
	end
	pcall(function()
		local line = os.date("%H:%M:%S ") .. tostring(game.JobId):sub(1, 8) .. " [Sushi] Lobby fast lane: teleporting on at once.\n"
		if isfile("PotentScarySushi.log") then
			appendfile("PotentScarySushi.log", line)
		end
	end)
	game:GetService("TeleportService"):Teleport(target, players.LocalPlayer)
end)
