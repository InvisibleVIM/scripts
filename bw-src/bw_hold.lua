-- AutoMatchDodge's hold. This runs before anything else in the file, because it only works when it is in
-- place before the game reports "I have loaded": while the switch file says true, the two messages the game
-- sends to join the match (PlayerConnect and PlayerReady) are kept back and sent later by release().
do
	local env = getgenv()
	local hold = env.BedWarsMatchHold
	local players = game:GetService("Players")
	if not hold or hold.place ~= game.JobId then
		hold = { held = false, claimed = false, started = os.clock(), place = game.JobId, flag = "BedWars/matchdodge.txt" }
		env.BedWarsMatchHold = hold
		function hold.release()
			if not hold.held then
				return
			end
			hold.held = false
			local connect, ready = hold.connect, hold.ready
			hold.connect, hold.ready = nil, nil
			if connect then
				pcall(function()
					connect.remote:FireServer(table.unpack(connect.args, 1, connect.args.n))
				end)
			end
			if ready then
				pcall(function()
					ready:FireServer()
				end)
			end
			hold.releasedAt = os.clock()
		end
		local wanted = false
		pcall(function()
			wanted = isfile(hold.flag) and readfile(hold.flag) == "true"
		end)
		local me = players.LocalPlayer
		local inMatch = game.GameId == 2619619496 and game.PlaceId ~= 6872265039
		hold.wanted, hold.inMatch = wanted, inMatch
		hold.connectedAtStart = me and me:GetAttribute("PlayerConnected") or false
		if wanted and inMatch and hookmetamethod and getnamecallmethod and checkcaller and not hold.connectedAtStart then
			local original
			local ok, old = pcall(hookmetamethod, game, "__namecall", (newcclosure or function(f)
				return f
			end)(function(self, ...)
				if hold.held and not checkcaller() and getnamecallmethod() == "FireServer" and typeof(self) == "Instance" then
					local name = self.Name
					if name == "PlayerConnect" then
						hold.connect = { remote = self, args = table.pack(...) }
						return nil
					elseif name == "PlayerReady" then
						hold.ready = self
						return nil
					end
				end
				return original(self, ...)
			end))
			if ok and type(old) == "function" then
				original = old
				hold.held = true
				-- nobody took charge of it (the hub failed to load): let the match go on by itself
				task.delay(45, function()
					if not hold.claimed then
						hold.release()
					end
				end)
			end
		end
	end
end

