
do
do
	UI.musicSection(makePage("Music", "Your own songs while you play.", "Menu"))
	UI.themeSection(makePage("Themes", "Colors and the typeface of this menu.", "Menu"))
	local page = makePage("Settings", "The script itself: the menu and staying connected.", "Menu")
	heading(page, "Menu", "left")
	UI.keybind(page, "Show or hide the menu", "MenuKey")
	toggle(page, "Start hidden", "HideOnExecute", "The menu stays closed when the script loads.")
	toggle(page, "No notices", "MuteNotifications", "Hides the script's own pop-up notices.")
	heading(page, "Script", "right")
	button(page, "Unload the script", function()
		task.defer(function()
			BeyRivals.detach()
		end)
		return "Unloading"
	end)
end
end

do
	local okUniversal, made = pcall(PotentUniversal.install, {
		UI = UI, Config = Config, connections = BeyRivals.connections, gui = BeyRivals.gui,
		alive = function()
			return BeyRivals.alive
		end,
	})
	if okUniversal then
		BeyRivals.universal = made
	else
		warn("[Blox Fruits] Universal tools: " .. tostring(made))
	end
end
UI.finish("Home")

-- Autosave whenever a setting changes.
do
	local lastSaved = encodeSettings()
	local elapsed = 0
	table.insert(BeyRivals.connections, runService.Heartbeat:Connect(function(dt)
		elapsed = elapsed + dt
		if elapsed < 0.5 then
			return
		end
		elapsed = 0
		local encoded = encodeSettings()
		if encoded ~= lastSaved then
			lastSaved = encoded
			saveSettings()
		end
	end))
end
table.insert(BeyRivals.connections, runService.Heartbeat:Connect(function()
	statusLabel.Text = BeyRivals.status or "Blox Fruits"
end))

function BeyRivals.detach()
	BeyRivals.alive = false
	BeyRivals.detached = true
	saveSettings()
	if BeyRivals.universal then
		pcall(BeyRivals.universal.stop)
	end
	for _, connection in ipairs(BeyRivals.connections) do
		connection:Disconnect()
	end
	if BeyRivals.gui then
		BeyRivals.gui:Destroy()
	end
	if shared.BloxFruits == BeyRivals then
		shared.BloxFruits = nil
	end
end
shared.BloxFruits = BeyRivals
getgenv().BloxFruitsConfig = Config
table.insert(BeyRivals.connections, runService.Heartbeat:Connect(function()
	if shared.BloxFruits ~= BeyRivals then
		BeyRivals.detach()
	end
end))
