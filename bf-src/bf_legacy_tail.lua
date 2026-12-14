
-- ── Start-up and the hand-over to the new pages (bf-8) ────────────────────────────────────
renderAll = function()
	L.changed = os.clock()
end
renderHub, rebuildQuickSections = renderAll, renderAll
local function refreshAll()
	task.spawn(function()
		pcall(fetchInventory)
		pcall(fetchOwnedFruits)
		pcall(checkRollCooldown)
		renderAll()
	end)
end
local okStart, startProblem = pcall(function()
	loadSettings()
	loadGameModules()
	local host = BeyRivals
	local function guard(name, step)
		return function()
			local ok, problem = pcall(step)
			if not ok then
				host.errors = host.errors or {}
				host.errors["tools: " .. name] = tostring(problem)
			end
		end
	end
	table.insert(host.connections, runService.RenderStepped:Connect(guard("repair", Repair.updateAutoRepair)))
	table.insert(host.connections, runService.Heartbeat:Connect(guard("boat", Boat.updateBoatSpeed)))
	table.insert(host.connections, runService.Heartbeat:Connect(guard("weather", Weather.updateWeather)))
	table.insert(host.connections, runService.Heartbeat:Connect(guard("fishing", Fishing.updateAutoFish)))
	Fishing.installFishingHooks()
	table.insert(host.connections, runService.PreAnimation:Connect(function()
		pcall(Fishing.applyAim)
	end))
	local devilFruit = localPlayer:WaitForChild("Data"):WaitForChild("DevilFruit")
	table.insert(host.connections, devilFruit.Changed:Connect(renderAll))
	task.spawn(function()
		local lastPoll = -math.huge
		while host.alive do
			local dueAtZero = rollCooldownKnown and not rollReadyConfirmed and rollCooldownEnds <= serverNow()
			if os.clock() - lastPoll >= GACHA.POLL_INTERVAL or (dueAtZero and os.clock() - lastPoll >= 5) then
				lastPoll = os.clock()
				task.spawn(checkRollCooldown)
			end
			task.wait(1)
		end
		alive = false
		pcall(Repair.stopAutoRepair)
		pcall(Boat.restoreBoatSpeeds)
		pcall(Weather.restoreWeather)
		pcall(Fishing.uninstallFishingHooks)
	end)
	refreshAll()
end)
BeyRivals.bf.tools = {
	ok = okStart, problem = startProblem, L = L, settings = settings, save = saveSettings, refresh = refreshAll,
	FISHING = FISHING, BOAT = BOAT, Fishing = Fishing, fishState = fishState, repairState = repairState, inventory = inventory,
	fruitFavorites = fruitFavorites, hakiFavorites = hakiFavorites,
	fruits = function()
		local list = {}
		for _, fruit in ipairs(ownedFruits) do
			for _, entry in ipairs(expandFruit(fruit)) do
				table.insert(list, entry)
			end
		end
		table.sort(list, function(a, b)
			local fa, fb = fruitFavorites[a.key] == true, fruitFavorites[b.key] == true
			if fa ~= fb then
				return fa
			end
			return a.label < b.label
		end)
		return list
	end,
	isCurrent = isCurrentEntry, currentFruit = getCurrentFruitLabel, switchFruit = switchFruit,
	equipItem = equipItem, equipHaki = equipHaki, roll = rollFruit, trade = blackbeardTrade, formatTime = formatTime,
	rollIn = function()
		return rollCooldownKnown and (rollCooldownEnds - serverNow()) or nil
	end,
	refreshItems = function()
		pcall(fetchInventory)
	end,
	refreshFruits = function()
		task.spawn(function()
			pcall(fetchOwnedFruits)
		end)
	end,
	busy = function()
		return busy
	end,
}
if not okStart then
	BeyRivals.bf.note("The earlier tools did not start: " .. tostring(startProblem))
end
end)()
