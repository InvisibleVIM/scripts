	-- Emotes beside Roblox's wheel ---------------------------------------------------------------
	-- USER (universal-8): "allow me to click '.' to bring up the emote wheel like normal but allow
	-- me to add more emotes to it. make it the same circle normally. next to the circle add
	-- additional emotes i can pick". Roblox's wheel has eight slots, but every owned emote is in
	-- the HumanoidDescription and Humanoid:PlayEmote plays it with or without a slot (checked
	-- live: "Pats & Pets" played from outside the wheel). The wheel is left as it is; while it is
	-- open a panel of tiles stands beside it, and a tile plays its emote and closes the wheel.
	-- Opening the wheel from a script is refused (GuiService:SetEmotesMenuOpen and a virtual "."
	-- both did nothing), so the wheel's own frame is watched instead.
	do
		local guiService = game:GetService("GuiService")
		local coreGui = game:GetService("CoreGui")
		local emotes = { owned = {}, equipped = {}, signature = "", wasOpen = false }
		U.emotes = emotes
		local function wheelFrame()
			local gui = coreGui:FindFirstChild("RobloxGui")
			local menu = gui and gui:FindFirstChild("EmotesMenu")
			local children = menu and menu:FindFirstChild("Children")
			local main = children and children:FindFirstChild("Main")
			return main and main:FindFirstChild("EmotesWheel") or nil
		end
		local function wheelOpen()
			local wheel = wheelFrame()
			if wheel then
				return wheel.Visible, wheel
			end
			local ok, open = pcall(guiService.GetEmotesMenuOpen, guiService)
			return ok and open == true, nil
		end
		---Reads the avatar's emotes: every owned one, and which of them sit in the wheel.
		function emotes.refresh()
			local human = humanoid()
			if not human then
				return false
			end
			local ok, description = pcall(human.GetAppliedDescription, human)
			if not ok or not description then
				return false
			end
			local owned, equipped = {}, {}
			for name, ids in pairs(description:GetEmotes()) do
				table.insert(owned, { name = name, id = type(ids) == "table" and tonumber(ids[1]) or nil })
			end
			table.sort(owned, function(a, b)
				return a.name:lower() < b.name:lower()
			end)
			for _, slot in ipairs(description:GetEquippedEmotes()) do
				equipped[slot.Name] = slot.Slot
			end
			emotes.owned, emotes.equipped = owned, equipped
			return true
		end
		local function emoteId(name)
			for _, entry in ipairs(emotes.owned) do
				if entry.name == name then
					return entry.id
				end
			end
			return nil
		end
		local function owns(name)
			return emoteId(name) ~= nil
		end
		local function picks()
			local ok, list = pcall(function()
				return httpService:JSONDecode(Config.UEmoteList)
			end)
			local names = {}
			if ok and type(list) == "table" then
				for _, name in ipairs(list) do
					if type(name) == "string" then
						table.insert(names, name)
					end
				end
			end
			return names
		end
		local function savePicks(names)
			Config.UEmoteList = httpService:JSONEncode(names)
		end
		-- USER: "allow me to favorite emotes so they show up at the top / are more easily visible".
		local function favourites()
			local ok, list = pcall(function()
				return httpService:JSONDecode(Config.UEmoteFavs)
			end)
			local names = {}
			if ok and type(list) == "table" then
				for _, name in ipairs(list) do
					if type(name) == "string" then
						table.insert(names, name)
					end
				end
			end
			return names
		end
		local function saveFavourites(names)
			Config.UEmoteFavs = httpService:JSONEncode(names)
		end
		function emotes.isFavourite(name)
			return table.find(favourites(), name) ~= nil
		end
		function emotes.toggleFavourite(name)
			local names = favourites()
			local at = table.find(names, name)
			if at then
				table.remove(names, at)
			else
				table.insert(names, name)
			end
			saveFavourites(names)
			return at == nil
		end
		-- USER: "allow me to add keybinds to emotes as well. the keybinds should save for every
		-- game. allow me to say rightclick an emote and it'll let me keybind it". One key per
		-- emote, { [emote name] = KeyCode name }, in the shared emote file like the favourites.
		local function emoteKeys()
			local ok, map = pcall(function()
				return httpService:JSONDecode(Config.UEmoteKeys)
			end)
			local keys = {}
			if ok and type(map) == "table" then
				for name, key in pairs(map) do
					if type(name) == "string" and type(key) == "string" and key ~= "" then
						keys[name] = key
					end
				end
			end
			return keys
		end
		local function keyFor(name)
			return emoteKeys()[name]
		end
		local function setKey(name, key)
			local keys = emoteKeys()
			for other, bound in pairs(keys) do
				if key ~= nil and bound == key then
					keys[other] = nil
				end
			end
			keys[name] = key
			Config.UEmoteKeys = httpService:JSONEncode(keys)
		end
		emotes.keys, emotes.setKey = emoteKeys, setKey
		---What the panel shows, in order: your favourites first, then every owned emote outside
		---the wheel, or your own list.
		function emotes.shown()
			local names, seen = {}, {}
			for _, name in ipairs(favourites()) do
				if not seen[name] and (owns(name) or #emotes.owned == 0) then
					seen[name] = true
					table.insert(names, name)
				end
			end
			if Config.UEmoteAuto then
				for _, entry in ipairs(emotes.owned) do
					if not emotes.equipped[entry.name] and not seen[entry.name] then
						seen[entry.name] = true
						table.insert(names, entry.name)
					end
				end
			else
				for _, name in ipairs(picks()) do
					if not seen[name] then
						seen[name] = true
						table.insert(names, name)
					end
				end
			end
			return names
		end
		function emotes.play(name)
			local human = humanoid()
			if not human then
				return false
			end
			local ok, played = pcall(human.PlayEmote, human, name)
			return ok and played == true
		end
		function emotes.closeWheel()
			pcall(guiService.SetEmotesMenuOpen, guiService, false)
			task.delay(0.1, function()
				local wheel = wheelFrame()
				if wheel and wheel.Visible then
					-- Roblox's menu keeps its own open flag; its own key is the other way to close it.
					pcall(function()
						local virtualInput = game:GetService("VirtualInputManager")
						virtualInput:SendKeyEvent(true, Enum.KeyCode.Period, false, game)
						virtualInput:SendKeyEvent(false, Enum.KeyCode.Period, false, game)
					end)
				end
			end)
		end

		local function role(name, fallback)
			return (UI.roles and UI.roles[name]) or fallback
		end
		local function make(class, props, parent)
			local object = Instance.new(class)
			for key, value in pairs(props) do
				object[key] = value
			end
			object.Parent = parent
			return object
		end
		local face = UI.statusLabel and UI.statusLabel.FontFace or Font.fromEnum(Enum.Font.Gotham)
		local bold = Font.new(face.Family, Enum.FontWeight.Bold)
		local gui = make("ScreenGui", { Name = "PotentEmotes", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60, Enabled = false }, UI.guiParent or (gethui and gethui()) or coreGui)
		U.emotesGui = gui
		local panel = make("Frame", { Name = "Panel", BorderSizePixel = 0, BackgroundColor3 = role("Main", Color3.fromRGB(30, 30, 30)) }, gui)
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, panel)
		local edge = make("UIStroke", { Thickness = 1, Color = role("Accent", Color3.fromRGB(150, 217, 207)) }, panel)
		local title = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 20), FontFace = bold, Text = "More emotes", TextSize = 14, TextColor3 = role("Font", Color3.fromRGB(235, 235, 235)), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, panel)
		local grid = make("ScrollingFrame", { Name = "Grid", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 30), Size = UDim2.new(1, -16, 1, -38), ScrollBarThickness = 4, ScrollBarImageColor3 = role("Outline", Color3.fromRGB(50, 50, 50)), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, panel)
		local layout = make("UIGridLayout", { SortOrder = Enum.SortOrder.LayoutOrder, CellPadding = UDim2.fromOffset(6, 6), CellSize = UDim2.fromOffset(72, 90) }, grid)
		local empty = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, 0), FontFace = face, Text = "", TextSize = 13, TextColor3 = role("Muted", Color3.fromRGB(140, 140, 140)), TextWrapped = true, Visible = false }, grid)

		-- Right-click menu on a tile: favourite, set or clear its key, play it.
		local menu = make("Frame", { Name = "Menu", Visible = false, BorderSizePixel = 0, BackgroundColor3 = role("Main", Color3.fromRGB(30, 30, 30)), Size = UDim2.fromOffset(210, 10), ZIndex = 20 }, gui)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, menu)
		local menuEdge = make("UIStroke", { Thickness = 1, Color = role("Accent", Color3.fromRGB(150, 217, 207)) }, menu)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, menu)
		make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, menu)
		local function menuClose()
			emotes.menuFor = nil
			menu.Visible = false
		end
		local function menuItem(text, order, action, muted)
			local item = make("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = role("Control", Color3.fromRGB(40, 40, 40)), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, FontFace = muted and bold or face, Text = text, TextSize = 13, TextColor3 = muted and role("Muted", Color3.fromRGB(140, 140, 140)) or role("Font", Color3.fromRGB(235, 235, 235)), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = order, ZIndex = 21 }, menu)
			make("UICorner", { CornerRadius = UDim.new(0, 6) }, item)
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, item)
			if action then
				item.MouseEnter:Connect(function()
					item.BackgroundTransparency = 0
				end)
				item.MouseLeave:Connect(function()
					item.BackgroundTransparency = 1
				end)
				item.MouseButton1Down:Connect(function()
					if alive() then
						action()
					end
				end)
			end
			return item
		end
		---Waits for one key and binds it to the emote. Backspace clears the key, Escape keeps it.
		function emotes.captureFor(name, done)
			emotes.capturing = name
			UI.capturing = true
			local connection
			connection = input.InputBegan:Connect(function(pressed)
				if pressed.UserInputType ~= Enum.UserInputType.Keyboard then
					return
				end
				connection:Disconnect()
				if pressed.KeyCode == Enum.KeyCode.Backspace then
					setKey(name, nil)
				elseif pressed.KeyCode ~= Enum.KeyCode.Escape then
					setKey(name, pressed.KeyCode.Name)
				end
				emotes.capturing = nil
				task.defer(function()
					UI.capturing = false
				end)
				if done then
					done()
				end
				pcall(UI.refreshAll)
			end)
			table.insert(host.connections, connection)
		end
		function emotes.showMenu(name)
			if menu.Visible and emotes.menuFor == name then
				return
			end
			emotes.menuFor = name
			if not gui.Enabled then
				gui.Enabled = true
			end
			for _, child in ipairs(menu:GetChildren()) do
				if child:IsA("TextButton") then
					child:Destroy()
				end
			end
			menu.BackgroundColor3 = role("Main", menu.BackgroundColor3)
			menuEdge.Color = role("Accent", menuEdge.Color)
			local count = 0
			local function add(text, action, muted)
				count += 1
				return menuItem(text, count, action, muted)
			end
			add(name, nil, true)
			add(emotes.isFavourite(name) and "Remove from favourites" or "Add to favourites", function()
				emotes.toggleFavourite(name)
				menuClose()
				emotes.rebuild(emotes.shown())
				pcall(UI.refreshAll)
			end)
			local current = keyFor(name)
			local setItem = add(current and ("Change key  (" .. (KEY_NAMES[current] or current) .. ")") or "Set a key", function() end)
			setItem.MouseButton1Down:Connect(function()
				if emotes.capturing then
					return
				end
				setItem.Text = "Press a key  (Backspace clears, Esc keeps)"
				emotes.captureFor(name, function()
					menuClose()
					emotes.rebuild(emotes.shown())
				end)
			end)
			if current then
				add("Clear key", function()
					setKey(name, nil)
					menuClose()
					emotes.rebuild(emotes.shown())
					pcall(UI.refreshAll)
				end)
			end
			add("Play", function()
				emotes.play(name)
				menuClose()
			end)
			menu.Size = UDim2.fromOffset(210, count * 28 + 6)
			local at = input:GetMouseLocation()
			local screen = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
			-- Under the pointer, so the press that opened it is inside it.
			menu.Position = UDim2.fromOffset(math.clamp(at.X - 6, 8, math.max(8, screen.X - 218)), math.clamp(at.Y - 6, 8, math.max(8, screen.Y - menu.Size.Y.Offset - 8)))
			menu.Visible = true
			emotes.menuOpenedAt = os.clock()
		end
		---The tile under a screen position, or nil. Positions under this gui are measured without
		---the top-bar inset while the mouse is measured with it.
		function emotes.tileAt(at)
			local inset = guiService:GetGuiInset()
			local gridX, gridY = grid.AbsolutePosition.X + inset.X, grid.AbsolutePosition.Y + inset.Y
			if at.X < gridX or at.X > gridX + grid.AbsoluteSize.X or at.Y < gridY or at.Y > gridY + grid.AbsoluteSize.Y then
				return nil
			end
			for _, button in ipairs(grid:GetChildren()) do
				if button:IsA("TextButton") then
					local x, y = button.AbsolutePosition.X + inset.X, button.AbsolutePosition.Y + inset.Y
					if at.X >= x and at.X <= x + button.AbsoluteSize.X and at.Y >= y and at.Y <= y + button.AbsoluteSize.Y then
						return button
					end
				end
			end
			return nil
		end
		-- A press outside the menu closes it; a right press on a tile opens it (from the raw input:
		-- Roblox closes the wheel on that same press, and the panel goes before the tile's own
		-- event can fire, so the tile is found by position, up to 0.3 s after the panel hid); a
		-- bound key plays its emote anywhere.
		hook(input.InputBegan, function(pressed)
			if not alive() then
				return
			end
			if pressed.UserInputType == Enum.UserInputType.MouseButton2 then
				local at = input:GetMouseLocation()
				local recent = os.clock() - (emotes.hiddenAt or 0) < 0.3
				local hit = emotes.hovered or (os.clock() - (emotes.hoveredAt or 0) < 0.3 and emotes.lastHovered) or nil
				if not hit then
					hit = emotes.tileAt(at)
				end
				emotes.debug = { at = tostring(at), enabled = gui.Enabled, recent = recent, menu = menu.Visible, hovered = emotes.hovered and emotes.hovered.Name, lastHovered = emotes.lastHovered and emotes.lastHovered.Name, hit = hit and hit.Name, wheel = tostring(wheelOpen()), when = os.clock(), inset = tostring(guiService:GetGuiInset()), panel = tostring(gui.Panel.AbsolutePosition) .. " / " .. tostring(gui.Panel.Position) }
				if not menu.Visible and Config.UWheelExtra == true and (gui.Enabled or recent) and hit and hit.Parent then
					emotes.showMenu(hit.Name)
					return
				end
			end
			if menu.Visible and (pressed.UserInputType == Enum.UserInputType.MouseButton1 or pressed.UserInputType == Enum.UserInputType.MouseButton2) then
				-- The tile's own right-click handler runs before this one and has just opened the
				-- menu: that press must not count as a press outside it (it did, and the menu
				-- opened and closed in the same frame: USER "rightclicking a tile doesn't show the menu").
				if os.clock() - (emotes.menuOpenedAt or 0) < 0.15 then
					return
				end
				local at = input:GetMouseLocation()
				local x, y = menu.Position.X.Offset, menu.Position.Y.Offset
				if at.X < x or at.X > x + menu.Size.X.Offset or at.Y < y or at.Y > y + menu.Size.Y.Offset then
					if not emotes.capturing then
						task.defer(menuClose)
					end
				end
				return
			end
			if pressed.UserInputType ~= Enum.UserInputType.Keyboard or UI.capturing or emotes.capturing or typing() then
				return
			end
			local keyName = pressed.KeyCode.Name
			for name, bound in pairs(emoteKeys()) do
				if bound == keyName then
					emotes.play(name)
					return
				end
			end
		end)

		local function tile(name, order, size, withName)
			local id = emoteId(name)
			local button = make("TextButton", { Name = name, Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = role("Control", Color3.fromRGB(40, 40, 40)), LayoutOrder = order }, grid)
			make("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
			local ring = make("UIStroke", { Thickness = 1, Color = role("Outline", Color3.fromRGB(50, 50, 50)) }, button)
			local image = make("ImageLabel", { BackgroundColor3 = role("Raised", Color3.fromRGB(55, 55, 55)), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(size - 12, size - 12), Image = id and string.format("rbxthumb://type=Asset&id=%d&w=150&h=150", id) or "", ScaleType = Enum.ScaleType.Fit }, button)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, image)
			if not id then
				make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = bold, Text = "?", TextSize = math.max(14, size // 3), TextColor3 = role("Muted", Color3.fromRGB(140, 140, 140)) }, image)
			end
			if withName then
				make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 4, 0, size - 4), Size = UDim2.new(1, -8, 0, 16), FontFace = face, Text = name, TextSize = 12, TextColor3 = role("Font", Color3.fromRGB(235, 235, 235)), TextTruncate = Enum.TextTruncate.AtEnd }, button)
			end
			if emotes.isFavourite(name) then
				ring.Color = role("Accent", ring.Color)
				make("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 1), Size = UDim2.fromOffset(16, 16), FontFace = bold, Text = utf8.char(9733), TextSize = 14, TextColor3 = role("Accent", Color3.fromRGB(242, 179, 61)), ZIndex = 2 }, button)
			end
			local bound = keyFor(name)
			if bound then
				local badge = make("TextLabel", { BackgroundColor3 = role("Accent", Color3.fromRGB(242, 179, 61)), BorderSizePixel = 0, Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, FontFace = bold, Text = " " .. (KEY_NAMES[bound] or bound) .. " ", TextSize = 11, TextColor3 = (UI.onAccent and UI.onAccent()) or Color3.new(0, 0, 0), ZIndex = 2 }, button)
				make("UICorner", { CornerRadius = UDim.new(0, 4) }, badge)
			end
			button.MouseButton2Down:Connect(function()
				if alive() then
					emotes.showMenu(name)
				end
			end)
			button.MouseEnter:Connect(function()
				emotes.hovered, emotes.hoveredAt = button, os.clock()
				ring.Color = role("Accent", ring.Color)
				ring.Thickness = 1.5
				button.BackgroundColor3 = role("Raised", button.BackgroundColor3)
			end)
			button.MouseLeave:Connect(function()
				if emotes.hovered == button then
					emotes.hovered, emotes.hoveredAt = nil, os.clock()
					emotes.lastHovered = button
				end
				ring.Color = emotes.isFavourite(name) and role("Accent", ring.Color) or role("Outline", ring.Color)
				ring.Thickness = 1
				button.BackgroundColor3 = role("Control", button.BackgroundColor3)
			end)
			-- On the press, not the click: Roblox closes the wheel on any press outside it, and the
			-- panel goes with the wheel before a release could arrive.
			button.MouseButton1Down:Connect(function()
				if not alive() then
					return
				end
				emotes.played = name
				emotes.play(name)
				emotes.closeWheel()
				gui.Enabled = false
			end)
			return button
		end
		---Rebuilds the tiles when what they show has changed.
		function emotes.rebuild(names)
			local size, withName = math.clamp(math.floor(Config.UEmoteTile), 40, 160), Config.UEmoteNames == true
			local accent = role("Accent", Color3.new()):ToHex()
			local signature = table.concat(names, "\1") .. "|" .. Config.UEmoteFavs .. "|" .. Config.UEmoteKeys .. "|" .. size .. "|" .. tostring(withName) .. "|" .. accent .. "|" .. role("Main", Color3.new()):ToHex()
			if signature == emotes.signature then
				return
			end
			emotes.signature = signature
			for _, child in ipairs(grid:GetChildren()) do
				if child:IsA("TextButton") then
					child:Destroy()
				end
			end
			panel.BackgroundColor3 = role("Main", panel.BackgroundColor3)
			edge.Color = role("Accent", edge.Color)
			title.TextColor3 = role("Font", title.TextColor3)
			empty.TextColor3 = role("Muted", empty.TextColor3)
			layout.CellSize = UDim2.fromOffset(size, size + (withName and 18 or 0))
			for order, name in ipairs(names) do
				tile(name, order, size, withName)
			end
			empty.Visible = #names == 0
			empty.Text = Config.UEmoteAuto and "Every emote you own is already in the wheel." or "Nothing picked yet: add emotes on the Emotes page of the menu."
		end
		---Puts the panel beside the wheel, on the side you chose, as tall as it needs up to the screen.
		function emotes.place(wheel, count)
			local size, withName = math.clamp(math.floor(Config.UEmoteTile), 40, 160), Config.UEmoteNames == true
			local columns = math.clamp(math.floor(Config.UEmoteCols), 1, 6)
			local cellHeight = size + (withName and 18 or 0)
			local rows = math.max(math.ceil(count / columns), 1)
			local screen = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
			local width = columns * size + (columns - 1) * 6 + 16 + 6
			local height = math.min(rows * cellHeight + (rows - 1) * 6 + 38 + 4, screen.Y - 40)
			if count == 0 then
				width, height = math.max(width, 200), 90
			end
			local centerX, centerY, radius = screen.X / 2, screen.Y / 2, 200
			if wheel then
				-- Roblox's gui measures from under the top bar; this panel ignores the inset, so
				-- the wheel's position is moved down by it (58 px) to line the two up.
				local inset = guiService:GetGuiInset()
				centerX = wheel.AbsolutePosition.X + inset.X + wheel.AbsoluteSize.X / 2
				centerY = wheel.AbsolutePosition.Y + inset.Y + wheel.AbsoluteSize.Y / 2
				radius = wheel.AbsoluteSize.X / 2
			end
			local x = Config.UEmoteSide == "Left" and (centerX - radius - 20 - width) or (centerX + radius + 20)
			x = math.clamp(x, 8, math.max(8, screen.X - width - 8))
			local y = math.clamp(centerY - height / 2, 8, math.max(8, screen.Y - height - 8))
			panel.Position = UDim2.fromOffset(x, y)
			panel.Size = UDim2.fromOffset(width, height)
		end
		---Shows or hides the panel to match the wheel. Tiles are built while the wheel is closed,
		---so opening only places the panel. USER: "make the potent emote menu show up faster".
		function emotes.update()
			if not alive() then
				if gui.Enabled then
					gui.Enabled = false
				end
				return
			end
			local open, wheel = wheelOpen()
			local want = (open or emotes.menuFor ~= nil or emotes.capturing ~= nil) and Config.UWheelExtra == true
			if not want and menu.Visible then
				menuClose()
			end
			local names = emotes.shown()
			if want then
				emotes.rebuild(names)
				emotes.place(wheel, #names)
			end
			if gui.Enabled ~= want then
				gui.Enabled = want
				if not want then
					emotes.hiddenAt = os.clock()
				end
			end
			if want and not emotes.wasOpen then
				-- Read the emotes again after the panel is up, in case the wheel's slots changed.
				task.defer(function()
					if alive() and emotes.refresh() then
						local fresh = emotes.shown()
						emotes.rebuild(fresh)
						emotes.place(wheel, #fresh)
					end
				end)
			elseif not want then
				emotes.rebuild(names)
			end
			emotes.wasOpen = open
		end
		local watched, watching
		local function watchWheel()
			local wheel = wheelFrame()
			if wheel == watched then
				return
			end
			if watching then
				watching:Disconnect()
			end
			watched = wheel
			watching = wheel and wheel:GetPropertyChangedSignal("Visible"):Connect(function()
				if alive() then
					emotes.update()
				end
			end) or nil
			if watching then
				table.insert(host.connections, watching)
			end
		end
		pcall(function()
			hook(guiService.EmotesMenuOpenChanged, function()
				if alive() then
					emotes.update()
				end
			end)
		end)
		local clock = 0
		hook(runService.Heartbeat, function(dt)
			clock += dt
			if clock < 0.25 then
				return
			end
			clock = 0
			watchWheel()
			emotes.update()
		end)
		hook(me.CharacterAdded, function()
			task.delay(1, function()
				if alive() then
					emotes.refresh()
				end
			end)
		end)
		task.defer(function()
			pcall(emotes.refresh)
		end)

		local page = UI.makePage("Emotes", "More emotes beside Roblox's emote wheel: press . as usual, and the emotes you pick here stand next to the circle.", "Universal")
		UI.heading(page, "Beside the wheel", "left", "The wheel itself stays as it is. Everything here is one list for every game.")
		switch(page, "Extra emotes beside the wheel", "UWheelExtra", "Press . as usual. The emotes below stand beside the wheel; click one to play it and the wheel closes.")
		UI.toggle(page, "Every emote not in the wheel", "UEmoteAuto")
		tip(page, "On: the panel shows every emote you own that has no wheel slot, so nothing needs picking. Off: it shows your own list from the right.")
		UI.segmented(page, "Side of the wheel", "UEmoteSide", { "Left", "Right" })
		slide(page, "Columns", "UEmoteCols", 1, 6, 1, function(value)
			return string.format("%d", value)
		end, "How many tiles sit side by side.")
		slide(page, "Tile size", "UEmoteTile", 48, 120, 4, function(value)
			return string.format("%d px", value)
		end)
		UI.toggle(page, "Show names under the tiles", "UEmoteNames")
		UI.button(page, "Refresh owned emotes", function()
			if emotes.refresh() then
				local count, inWheel = #emotes.owned, 0
				for _ in pairs(emotes.equipped) do
					inWheel += 1
				end
				return string.format("%d owned, %d in the wheel", count, inWheel)
			end
			return "No character yet"
		end)
		tip(page, "Reads your emotes again. Done by itself every time the wheel opens and after a respawn.")
		UI.heading(page, "Favourites", "left", "Favourites are the first tiles beside the wheel and carry a star. Right-click a tile there for favourite and key options.")
		UI.dropdown(page, "Favourite an emote", function()
			local options = {}
			for _, entry in ipairs(emotes.owned) do
				if not emotes.isFavourite(entry.name) then
					table.insert(options, { text = entry.name, value = entry.name })
				end
			end
			if #options == 0 then
				table.insert(options, { text = #emotes.owned == 0 and "No emotes read yet" or "Every emote is a favourite", value = "" })
			end
			return options
		end, function()
			return string.format("%d favourites", #favourites())
		end, function(name)
			if name ~= nil and name ~= "" and not emotes.isFavourite(name) then
				emotes.toggleFavourite(name)
			end
		end)
		UI.editList(page, {
			ordered = true,
			maxHeight = 240,
			empty = "No favourites yet.",
			get = favourites,
			remove = function(index)
				local names = favourites()
				table.remove(names, index)
				saveFavourites(names)
			end,
			moveUp = function(index)
				local names = favourites()
				if index > 1 and names[index] then
					names[index - 1], names[index] = names[index], names[index - 1]
					saveFavourites(names)
				end
			end,
			marks = function(name)
				if #emotes.owned > 0 and not owns(name) then
					return "not owned", true
				end
				return nil
			end,
		})
		UI.heading(page, "Keys", "right", "A key plays its emote anywhere, wheel open or not, in every game. Right-click a tile beside the wheel and choose Set a key, or pick an emote here and press the key.")
		UI.dropdown(page, "Set a key for an emote", function()
			local options = {}
			for _, entry in ipairs(emotes.owned) do
				local bound = keyFor(entry.name)
				table.insert(options, { text = bound and (entry.name .. "  (" .. (KEY_NAMES[bound] or bound) .. ")") or entry.name, value = entry.name })
			end
			if #options == 0 then
				table.insert(options, { text = "No emotes read yet", value = "" })
			end
			return options
		end, function()
			if emotes.capturing then
				return "Press a key for " .. emotes.capturing
			end
			local count = 0
			for _ in pairs(emoteKeys()) do
				count += 1
			end
			return string.format("%d keys set", count)
		end, function(name)
			if name ~= nil and name ~= "" and not emotes.capturing then
				emotes.captureFor(name)
			end
		end, "Pick an emote, then press the key you want. Backspace clears its key, Escape keeps it as it was.")
		UI.editList(page, {
			maxHeight = 240,
			empty = "No keys yet.",
			get = function()
				local names = {}
				for name in pairs(emoteKeys()) do
					table.insert(names, name)
				end
				table.sort(names)
				return names
			end,
			remove = function(_, name)
				setKey(name, nil)
			end,
			marks = function(name)
				local bound = keyFor(name)
				return bound and (KEY_NAMES[bound] or bound) or "", true
			end,
		})
		UI.heading(page, "Your own list", "right", "Used when 'Every emote not in the wheel' is off. Top of the list is the first tile.")
		UI.dropdown(page, "Add an emote", function()
			local have = {}
			for _, name in ipairs(picks()) do
				have[name] = true
			end
			local options = {}
			for _, entry in ipairs(emotes.owned) do
				if not have[entry.name] then
					table.insert(options, { text = emotes.equipped[entry.name] and (entry.name .. "  (in wheel)") or entry.name, value = entry.name })
				end
			end
			if #options == 0 then
				table.insert(options, { text = #emotes.owned == 0 and "No emotes read yet" or "Every emote is in the list", value = "" })
			end
			return options
		end, function()
			return string.format("%d picked", #picks())
		end, function(name)
			if name == nil or name == "" then
				return
			end
			local names = picks()
			if not table.find(names, name) then
				table.insert(names, name)
				savePicks(names)
			end
		end, "Every emote you own that is not in the list yet. Emotes already in the wheel are marked.")
		UI.buttonPair(page, "Add all outside the wheel", function()
			emotes.refresh()
			local names = picks()
			local added = 0
			for _, entry in ipairs(emotes.owned) do
				if not emotes.equipped[entry.name] and not table.find(names, entry.name) then
					table.insert(names, entry.name)
					added += 1
				end
			end
			savePicks(names)
			return string.format("Added %d", added)
		end, "Clear the list", function()
			savePicks({})
			return "Cleared"
		end)
		UI.editList(page, {
			ordered = true,
			maxHeight = 330,
			empty = "Nothing picked yet. Add emotes above, or leave 'Every emote not in the wheel' on.",
			get = picks,
			remove = function(index)
				local names = picks()
				table.remove(names, index)
				savePicks(names)
			end,
			moveUp = function(index)
				local names = picks()
				if index > 1 and names[index] then
					names[index - 1], names[index] = names[index], names[index - 1]
					savePicks(names)
				end
			end,
			marks = function(name)
				if emotes.equipped[name] then
					return "in wheel", false
				elseif #emotes.owned > 0 and not owns(name) then
					return "not owned", true
				end
				return nil
			end,
		})
	end
