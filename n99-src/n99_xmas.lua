-- ── 99 Nights: the Christmas event (update 58, December 2026: Santa's missing reindeer).
-- Everything here is found by what is in the world right now (tags, attributes, remotes),
-- never by date or update number, so a week that adds a mission type shows up as "unknown"
-- on the page instead of breaking anything, and with no event in the map every loop here
-- returns at its first line.
--
-- Read from the game's own ChristmasModules and done by hand on 12 Dec 2026:
--   Santa's Sack     RequestBuySantaSack(name) from anywhere; prices are attributes of
--                    ReplicatedStorage.Shops.SantaSack (name without spaces, "...Sale" for the
--                    Reindeer Wrangler at level 2). The Sled arrives as a "Sled Blueprint".
--   Light missions   hold a Light Bundle, RequestGrabLightPlug(plug), then for each unlit
--                    ChristmasLightTree RequestHangLights(tree, myLink, {}) where myLink is the
--                    Configuration in ReplicatedStorage.LightChainState whose Holder is me.
--                    LightsInOrder places want LightOrder 2, 3, ...; an EndsChain tree is last.
--   Mail Rescue      sticker held at the reindeer's Head -> RequestLickMailSticker(place, sticker);
--                    held in StampTableZone -> RequestStampTableSticker (it becomes a stamped
--                    Envelope); held in MailZone -> RequestPostMailEnvelope. Three posts. Each
--                    call is refused unless the character itself stands close by.
--   Stuck In Snow    RequestVacuumSnow(pile, snowblower) until the place's piles are gone. The
--                    tank holds 100; RequestCreateSnowPile(position, tool) then
--                    RequestShootSnow(pile, tool) empties it.
--   Injured Reindeer LoadReindeerOnSled(reindeer, sled) with the sled within 30 studs, then the
--                    sled is driven to the CAMPFIRE (not to the sack).
--   Presents         a rescue drops a ChristmasPresent (LootTable ChristmasChest2). Only the
--                    game's own open routine spawns its candy canes, so it is always opened
--                    through that, never by the bare remote.
-- Not seen live yet (written from the modules alone): the Chubby Reindeer and the Ice Race.
;(function()
	local N = BeyRivals
	local World, Act, Travel = N.world, N.act, N.travel
	local log = N.log
	local CollectionService = game:GetService("CollectionService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local localPlayer = game:GetService("Players").LocalPlayer
	local X = {
		status = "", busy = false, stop = false, last = "",
		counts = { rescued = 0, presents = 0, canes = 0, bought = 0, spent = 0, failed = 0 },
		tried = {}, unknown = {}, retry = {}, finished = setmetatable({}, { __mode = "k" }),
	}
	N.xmas = X
	X.TYPES = { "lights", "mail", "snow", "scales", "lava", "injured", "race", "chubby" }
	X.LABEL = { lights = "Christmas lights", mail = "Mail Rescue", snow = "Stuck In Snow", scales = "Balance Scales", lava = "Lava Moat", injured = "Injured Reindeer", chubby = "Chubby Reindeer", race = "Ice Race" }
	X.SWITCH = { lights = "N99XLights", mail = "N99XMail", snow = "N99XSnow", scales = "N99XScales", lava = "N99XLava", injured = "N99XInjured", chubby = "N99XChubby", race = "N99XRace" }
	X.TOOL = { lights = "Light Bundle", snow = "Snowblower", scales = "Snowblower", lava = "Snowblower", injured = "Sled", chubby = "Sled", race = "Ice Skates" }
	-- the game tags each mission's landmark with its own name
	local BY_TAG = { ReindeerMailRescue = "mail", ReindeerStuckInSnow = "snow", ReindeerBalanceScales = "scales", ReindeerLavaMoat = "lava", ReindeerTangledLights = "lights", ReindeerHedgeMaze = "lights", ReindeerLightPattern = "lights" }

	local function remote(name)
		local folder = ReplicatedStorage:FindFirstChild("RemoteEvents")
		return folder and folder:FindFirstChild(name)
	end

	-- ── the books: what the event has paid, kept across runs in xmas_stats.json ──
	local HttpService = game:GetService("HttpService")
	local STATS = "NinetyNineNights/xmas_stats.json"
	local book = { life = {}, kinds = {}, runs = {} }
	pcall(function()
		local saved = HttpService:JSONDecode(readfile(STATS))
		if type(saved) == "table" and type(saved.life) == "table" then
			book = saved
		end
	end)
	book.kinds, book.runs = book.kinds or {}, book.runs or {}
	for _, key in ipairs({ "canes", "rescued", "failed", "presents", "spent", "seconds", "lobbyCanes" }) do
		book.life[key] = tonumber(book.life[key]) or 0
	end
	local session = { job = game.JobId, started = os.time(), canes = 0, rescued = 0, failed = 0, presents = 0, spent = 0, seconds = 0, waves = 0, called = 0 }
	if not N.inLobby then
		local last = book.runs[#book.runs]
		if last and last.job == game.JobId then
			-- the same run, after the script was loaded again
			session = last
			for key, value in pairs({ canes = 0, rescued = 0, failed = 0, presents = 0, spent = 0, seconds = 0, waves = 0, called = 0 }) do
				session[key] = tonumber(session[key]) or value
			end
		else
			book.runs[#book.runs + 1] = session
			while #book.runs > 40 do
				table.remove(book.runs, 1)
			end
		end
	end
	X.book, X.session = book, session
	local gains = {}
	local function tally(key, amount)
		session[key] = (session[key] or 0) + amount
		book.life[key] = (book.life[key] or 0) + amount
	end
	local function tallyKind(kind, ok, seconds)
		local row = book.kinds[kind] or { ok = 0, fail = 0, seconds = 0 }
		book.kinds[kind] = row
		if ok then
			row.ok += 1
			row.seconds += seconds
		else
			row.fail += 1
		end
	end
	do
		local seen = tonumber(localPlayer:GetAttribute("CandyCanes"))
		table.insert(N.connections, localPlayer:GetAttributeChangedSignal("CandyCanes"):Connect(function()
			local now = tonumber(localPlayer:GetAttribute("CandyCanes"))
			if now and seen and now > seen then
				if N.inLobby then
					book.life.lobbyCanes += now - seen
				else
					tally("canes", now - seen)
					gains[#gains + 1] = { at = os.clock(), amount = now - seen }

				end
			end
			seen = now or seen
		end))
		local ticks = 0
		N.loop("xmas-book", 5, function()
			if not N.inLobby and X.sack and X.sack() then
				tally("seconds", 5)
				session.day = tonumber(workspace:GetAttribute("RealDayCounter")) or session.day
			end
			-- where the night skipper's gems come from: each rise in the camp's count is written
			-- down with what Full Auto was doing (one gem is one skipped night, about 3 canes)
			if not N.inLobby then
				local gems = N.world and tonumber(N.world.gems)
				if gems and X.gemsSeen and gems > X.gemsSeen then
					session.gems = (session.gems or 0) + gems - X.gemsSeen
					log(("GEMS: +%d (now %d) during %s %s"):format(gems - X.gemsSeen, gems, tostring(N.task), tostring(N.detail):sub(1, 60)))
				end
				X.gemsSeen = gems or X.gemsSeen
			end
			ticks += 1
			if ticks % 12 == 0 then
				pcall(writefile, STATS, HttpService:JSONEncode(book))
			end
		end)
		-- each "N reindeer need help" notice is one wave: counted, with how many it called
		N.onPopup = function(line)
			local text = tostring(line):lower()
			if text:find("help around the map", 1, true) and os.clock() - (X.waveAt or -99) > 20 then
				X.waveAt = os.clock()
				session.waves += 1
				session.called += tonumber(text:match("(%d+) reindeer")) or 1
			end
		end
	end
	---Candy canes an hour: over this whole run, and over the last half hour.
	function X.rate()
		local whole = session.seconds > 60 and session.canes / (session.seconds / 3600) or 0
		local recent, since = 0, os.clock() - 1800
		for index = #gains, 1, -1 do
			if gains[index].at < since then
				table.remove(gains, index)
			else
				recent += gains[index].amount
			end
		end
		local window = math.min(1800, session.seconds)
		return whole, window > 300 and recent / (window / 3600) or whole
	end
	local function landmarks()
		local map = workspace:FindFirstChild("Map")
		local folder = map and map:FindFirstChild("Landmarks")
		return folder and folder:GetChildren() or {}
	end
	local function pivot(thing)
		local ok, at = pcall(function()
			return thing:IsA("BasePart") and thing.Position or thing:GetPivot().Position
		end)
		return ok and at or nil
	end
	local function me()
		local part = N.root()
		return part and part.Position
	end
	local function canes()
		return tonumber(localPlayer:GetAttribute("CandyCanes")) or 0
	end
	local function coins()
		return tonumber(localPlayer:GetAttribute("Coins")) or 0
	end
	local function carried(name)
		local bag = localPlayer:FindFirstChild("Inventory")
		return bag and bag:FindFirstChild(name)
	end
	local function say(detail)
		X.status = detail
		if Config.N99Auto and N.say then
			N.say("Christmas", detail)
		end
	end

	-- ── is the event here at all ──
	local sackSeen, sackAt = nil, 0
	---The Santa's Sack model of this run, or nil.
	function X.sack()
		if sackSeen and sackSeen.Parent then
			return sackSeen
		end
		if os.clock() - sackAt < 5 then
			return nil
		end
		sackAt = os.clock()
		sackSeen = nil
		for _, thing in ipairs(CollectionService:GetTagged("ScannerSantaSack")) do
			if thing:IsDescendantOf(workspace) then
				sackSeen = thing
				break
			end
		end
		return sackSeen
	end
	---True when this server has the Christmas event in it.
	function X.active()
		if N.inLobby then
			return workspace:FindFirstChild("Christmas") ~= nil and remote("RequestPurchaseChristmasItem") ~= nil
		end
		return remote("RequestBuySantaSack") ~= nil and (X.sack() ~= nil or #X.missions(true) > 0)
	end

	-- ── missions ──
	-- (a place far from the character is only a shell: its tag is there, its parts are not.
	-- The two kinds with no tag of their own are known by name until their parts stream in.)
	local BY_NAME = { { "Injured", "injured" }, { "Ice Race", "race" }, { "Chubby", "chubby" }, { "Hungry", "chubby" }, { "Fat Reindeer", "chubby" } }
	local function kindOf(place)
		for _, tag in ipairs(CollectionService:GetTags(place)) do
			if BY_TAG[tag] then
				return BY_TAG[tag]
			end
		end
		for _, pair in ipairs(BY_NAME) do
			if place.Name:find(pair[1], 1, true) then
				return pair[2]
			end
		end
		local kind
		for _, thing in ipairs(place:GetDescendants()) do
			local what = thing:GetAttribute("Interaction")
			if what == "HelpInjuredReindeer" then
				return "injured"
			elseif what == "GiveReindeerFood" or what == "TakeReindeerFoodCrate" then
				return "chubby"
			elseif thing:HasTag("RefereeReindeer") then
				return "race"
			elseif thing:HasTag("ChristmasLightTree") or thing:HasTag("ChristmasLightPlug") then
				kind = "lights"
			end
		end
		-- (snow piles alone say nothing: the Balance Scales and the Lava Moat have them too,
		-- and want the opposite done with them)
		return kind
	end
	local kinds = setmetatable({}, { __mode = "k" })
	local listed, listedAt = {}, -9
	---Every reindeer mission in the loaded map: { place, kind, at, done }.
	function X.missions(openOnly)
		if os.clock() - listedAt > 3 then
			listedAt = os.clock()
			listed = {}
			for _, place in ipairs(landmarks()) do
				-- (only what the game itself puts a reindeer on the map for: "Reindeer Food Shelter"
				-- has the word in its name and is just where the Chubby Reindeer's crate stands)
				if place:GetAttribute("MapIcon") == "Reindeer" then
					local done = place:GetAttribute("Rescued") == true or X.finished[place] == true
					local kind = kinds[place]
					if kind == nil then
						kind = kindOf(place) or false
						-- (a rescued place has lost the parts that say what it was: not remembered,
						-- and not worth a line in the log)
						if kind or not done then
							kinds[place] = kind
						end
						if not kind and not done and not X.unknown[place.Name] then
							X.unknown[place.Name] = true
							log(("XMAS: a reindeer landmark this script has no method for: %s"):format(place.Name))
						end
					end
					if kind == "race" and place:GetAttribute("LapsComplete") then
						done = true
					end
					listed[#listed + 1] = { place = place, kind = kind or "unknown", at = pivot(place), done = done }
				end
			end
		end
		if not openOnly then
			return listed
		end
		local open = {}
		for _, mission in ipairs(listed) do
			if not mission.done then
				open[#open + 1] = mission
			end
		end
		return open
	end

	-- ── Santa's Sack ──
	---What one of the sack's four things costs this player right now.
	function X.price(name)
		local shops = ReplicatedStorage:FindFirstChild("Shops")
		local shop = shops and shops:FindFirstChild("SantaSack")
		local key = name:gsub(" ", "")
		local price = shop and shop:GetAttribute(key)
		local class, level = localPlayer:GetAttribute("Class"), tonumber(localPlayer:GetAttribute("ClassLevel")) or 1
		if shop and level >= 2 and (class == "Reindeer Wrangler" or class == "Santa's Helper") then
			price = shop:GetAttribute(key .. "Sale") or price
		end
		return tonumber(price) or 25
	end
	local function mySled()
		local structures = workspace:FindFirstChild("Structures")
		local best, bestGap
		for _, sled in ipairs(CollectionService:GetTagged("Sled")) do
			if structures and sled:IsDescendantOf(structures) and sled:FindFirstChild("Cargo") then
				local driver = sled:GetAttribute("Driver")
				if not driver or driver == localPlayer.UserId then
					local gap = me() and pivot(sled) and (pivot(sled) - me()).Magnitude or 0
					if not best or gap < bestGap then
						best, bestGap = sled, gap
					end
				end
			end
		end
		return best
	end
	---True when the thing a mission needs is already owned.
	function X.has(name)
		if name == "Ice Skates" then
			return localPlayer:GetAttribute("IceSkates") ~= nil and localPlayer:GetAttribute("IceSkates") ~= false
		elseif name == "Sled" then
			return mySled() ~= nil or carried("Sled Blueprint") ~= nil
		end
		return carried(name) ~= nil
	end
	---Buys one thing from the sack. Works from anywhere on the map.
	function X.buy(name, why)
		local event = remote("RequestBuySantaSack")
		if not event then
			return false, "no Santa's Sack in this run"
		end
		if X.has(name) then
			return true, "already owned"
		end
		local price, purse = X.price(name), coins()
		local keep = Config.N99Auto and (tonumber(Config.N99XCoinKeep) or 0) or 0
		if purse - price < keep then
			return false, ("%d coins, the %s is %d%s"):format(purse, name, price, keep > 0 and (" and %d are kept back"):format(keep) or "")
		end
		event:FireServer(name)
		local started = os.clock()
		while os.clock() - started < 3 and not X.has(name) do
			task.wait(0.1)
		end
		if not X.has(name) then
			return false, ("the sack did not hand over a %s"):format(name)
		end
		X.counts.bought += 1
		X.counts.spent += math.max(0, purse - coins())
		tally("spent", math.max(0, purse - coins()))
		log(("XMAS: bought %s for %d coins (%s); %d coins left"):format(name, purse - coins(), why or "asked", coins()))
		return true
	end

	-- ── moving about ──
	local function stand(position, within)
		N.land()
		Travel.jump(position, within or 3)
		task.wait(0.6)
	end
	---Something hostile is close enough to matter while standing on the ground.
	local function pressed()
		if X.stop or not N.alive_() then
			return true
		end
		-- Hurt by something that is not on the enemy list (a jungle map's Mail Rescue took
		-- 25 four times in ten seconds with "nothing" near, and the run was lost because the
		-- mission kept walking back in): any real loss of health ends the visit.
		local hum = N.humanoid()
		if hum and X.healthAt and (hum.Health < X.healthAt - 18 or hum.Health < hum.MaxHealth * 0.5) then
			return true, "took damage: something unseen"
		end
		local mine = me()
		for _, foe in ipairs(N.enemies(24)) do
			if mine and foe.part and mine.Y - foe.part.Position.Y < 30 then
				return true, foe.model.Name
			end
		end
		return false
	end
	local function own(item)
		if item:GetAttribute("Owner") == localPlayer.UserId then
			return true
		end
		N.send("RequestStartDraggingItem", item)
		local started = os.clock()
		while os.clock() - started < 2 and item.Parent and item:GetAttribute("Owner") ~= localPlayer.UserId do
			task.wait(0.05)
		end
		return item:GetAttribute("Owner") == localPlayer.UserId
	end
	---Holds a dragged item still at a spot for long enough that the server has it there.
	local function holdAt(item, spot, beats)
		if not own(item) then
			return false
		end
		for _ = 1, beats or 7 do
			if not (item.Parent and item.PrimaryPart) then
				return false
			end
			item:PivotTo(CFrame.new(spot))
			item.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
			task.wait(0.1)
		end
		return true
	end
	local function groundHit(position)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local map = workspace:FindFirstChild("Map")
		params.FilterDescendantsInstances = { N.character(), workspace:FindFirstChild("Items"), workspace:FindFirstChild("Characters"), workspace:FindFirstChild("Structures"), map and map:FindFirstChild("Foliage") }
		return workspace:Raycast(position + Vector3.new(0, 14, 0), Vector3.new(0, -80, 0), params)
	end
	local function ground(position)
		local hit = groundHit(position)
		return hit and hit.Position or position
	end
	local function burning(hit)
		local part = hit.Instance
		return part:HasTag("OnFirePart") or part:HasTag("SnowblowerTarget") or part.Material == Enum.Material.Neon or part.Material == Enum.Material.CrackedLava or part.Name == "Lava"
	end
	---Solid, cold ground to stand on within reach of a point: never lava, never thin air.
	local function footing(near, wantSnow, radii)
		local fallback
		for _, radius in ipairs(radii or { 7, 10, 4, 13 }) do
			for step = 0, 7 do
				local angle = step * math.pi / 4
				local hit = groundHit(near + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius))
				if hit and not burning(hit) and math.abs(hit.Position.Y - near.Y) < 12 then
					if not wantSnow or hit.Material == Enum.Material.Snow or hit.Material == Enum.Material.Ice then
						return hit.Position
					end
					fallback = fallback or hit.Position
				end
			end
		end
		return fallback
	end

	-- ── the missions themselves. Each returns true, or false and why. ──
	local Do = {}
	local function myLink()
		local state = ReplicatedStorage:FindFirstChild("LightChainState")
		for _, link in ipairs(state and state:GetChildren() or {}) do
			if link:GetAttribute("Holder") == localPlayer.UserId then
				return link
			end
		end
	end
	function Do.lights(place)
		local plug, trees, source = nil, {}, nil
		for _, thing in ipairs(place:GetDescendants()) do
			if thing:HasTag("ChristmasLightPlug") and not plug then
				plug = thing
			elseif thing:HasTag("ChristmasLightTree") then
				if thing:GetAttribute("Lit") then
					source = source or thing
				else
					trees[#trees + 1] = thing
				end
			end
		end
		if #trees == 0 then
			X.finished[place] = true
			return true, "every tree is already lit"
		end
		local held = myLink()
		if not plug and not held then
			return false, "no plug to take the lights from"
		end
		local numbered = place:GetAttribute("LightsInOrder") == true
		for _, tree in ipairs(trees) do
			numbered = numbered or tree:GetAttribute("LightOrder") ~= nil
		end
		-- (the Hedge Maze says LightsInOrder; the pattern-board place, "Light Chain Test" /
		-- ReindeerLightPattern, does not say it and still pulls the whole chain back in when a
		-- tree is taken out of turn. Wherever the trees are numbered, the numbers are followed.)
		if numbered then
			table.sort(trees, function(a, b)
				return (a:GetAttribute("LightOrder") or 99) < (b:GetAttribute("LightOrder") or 99)
			end)
		else
			-- nearest next, the chain's last tree kept for the end
			local from = pivot(plug or source or trees[1])
			local chain, pool, final = {}, table.clone(trees), nil
			for index = #pool, 1, -1 do
				if pool[index]:GetAttribute("EndsChain") then
					final = table.remove(pool, index)
				end
			end
			while #pool > 0 do
				local pick, gap
				for index, tree in ipairs(pool) do
					local d = (pivot(tree) - from).Magnitude
					if not gap or d < gap then
						pick, gap = index, d
					end
				end
				from = pivot(pool[pick])
				chain[#chain + 1] = table.remove(pool, pick)
			end
			chain[#chain + 1] = final
			trees = chain
		end
		local ok, why = X.buy("Light Bundle", place.Name)
		if not ok then
			return false, why
		end
		local tool = carried("Light Bundle")
		if not held then
			-- (right under it: the plug hangs five studs up and some places answer only inside
			-- PlugPromptDistance 6; three studs to the side was one stud too far there)
			for try = 1, 3 do
				stand((footing(pivot(plug), false, { 1.5, 3 }) or ground(pivot(plug))) + Vector3.new(0, 3, 0), 1.5)
				if try >= 2 then
					-- held in the air right beside the plug itself
					N.hover(pivot(plug) + Vector3.new(0, -1, 1.5))
					task.wait(0.5)
				end
				Act.equip(tool, true)
				task.wait(0.3)
				remote("RequestGrabLightPlug"):FireServer(plug)
				local started = os.clock()
				while os.clock() - started < 2.5 and not myLink() do
					task.wait(0.1)
				end
				if myLink() or pressed() then
					break
				end
			end
			if not myLink() then
				return false, ("the plug did not give me the lights (%d studs from it, bundle %s)"):format(me() and (me() - pivot(plug)).Magnitude or -1, carried("Light Bundle") and "carried" or "gone")
			end
		end
		-- The game's own client drops the lights the moment the holder is further from the
		-- last tree than the chain's MaxRange (40 on some maps, and the pattern place has a
		-- 41-stud step): each tree is approached from the side the chain comes from.
		local from = pivot(source or plug or trees[1])
		for index, tree in ipairs(trees) do
			local danger, who = pressed()
			if danger then
				return false, (who and who:find("took damage", 1, true)) and who or "something hostile came close"
			end
			say(("%s: tree %d of %d"):format(place.Name, index, #trees))
			local lit = false
			local back = Vector3.new(from.X - pivot(tree).X, 0, from.Z - pivot(tree).Z)
			back = back.Magnitude > 1 and back.Unit or Vector3.new(1, 0, 0)
			for _ = 1, 2 do
				stand(pivot(tree) + back * 4, 2)
				local link = myLink()
				if not link then
					return false, ("the lights were dropped before tree %d"):format(index)
				end
				if tool and tool.Parent then
					Act.equip(tool)
				end
				remote("RequestHangLights"):FireServer(tree, link, {})
				local started = os.clock()
				while os.clock() - started < 2 and not tree:GetAttribute("Lit") do
					task.wait(0.1)
				end
				if tree:GetAttribute("Lit") then
					lit = true
					break
				end
			end
			if not lit then
				return false, ("tree %d would not take the lights"):format(index)
			end
			from = pivot(tree)
		end
		-- the reindeer may have a walk ahead of it (the maze); a chain hung in the wrong order
		-- is pulled back in instead, and the trees go dark again
		local started = os.clock()
		while os.clock() - started < 25 and not place:GetAttribute("Rescued") do
			task.wait(0.25)
			for _, tree in ipairs(trees) do
				if not tree:GetAttribute("Lit") then
					return false, "the chain was pulled back in: the trees want another order"
				end
			end
		end
		if not place:GetAttribute("Rescued") then
			X.finished[place] = true
			log(("XMAS: %s is fully lit and still reports no rescue; left alone from here"):format(place.Name))
		end
		return true
	end

	function Do.mail(place)
		local id = place:GetAttribute("MailRescueId")
		local reindeer = place:FindFirstChild("Functional") and place.Functional:FindFirstChild("Reindeer")
		local head = reindeer and reindeer:FindFirstChild("Head", true)
		local table_, box = place:FindFirstChild("StampTableZone"), place:FindFirstChild("MailZone")
		if not (id and head and table_ and box) then
			return false, "the post office is not all there"
		end
		local body = pivot(reindeer)
		local out = Vector3.new(head.Position.X - body.X, 0, head.Position.Z - body.Z)
		out = out.Magnitude > 0.5 and out.Unit or Vector3.new(1, 0, 0)
		local function find(wanted)
			for _, item in ipairs(workspace.Items:GetChildren()) do
				if item:GetAttribute("MailRescueId") == id and item.PrimaryPart and wanted(item) then
					return item
				end
			end
		end
		local started, stalled, note = os.clock(), 0, ""
		while not place:GetAttribute("Rescued") and os.clock() - started < 150 do
			local danger, who = pressed()
			if danger then
				return false, (who and who:find("took damage", 1, true)) and who or ("%s came close"):format(who or "something hostile")
			end
			local before = tonumber(place:GetAttribute("Delivered")) or 0
			say(("%s: letter %d"):format(place.Name, before + 1))
			local envelope = find(function(item)
				return item.Name == "Envelope" and item:GetAttribute("Stamped") and not item:GetAttribute("Destroyed")
			end)
			if not envelope then
				local sticker = find(function(item)
					return item.Name ~= "Envelope" and item:GetAttribute("Licked")
				end) or find(function(item)
					return item.Name ~= "Envelope"
				end)
				if not sticker then
					return false, "no stickers left"
				end
				if not sticker:GetAttribute("Licked") then
					stand(pivot(sticker) + Vector3.new(0, 0, 3))
					if not own(sticker) then
						return false, "could not pick a sticker up"
					end
					-- (on one volcanic map the jump "beside" this point set me down 94 and then 106
					-- studs away, and the lick was refused from there: a checked foothold first, and
					-- if the character is still not close, it is simply held in the air by the head)
					stand((footing(head.Position, false, { 6, 8, 4, 10 }) or ground(head.Position + out * 7)) + Vector3.new(0, 3, 0))
					if me() and (me() - head.Position).Magnitude > 14 then
						N.hover(head.Position + out * 5 + Vector3.new(0, 2, 0))
						task.wait(0.6)
					end
					holdAt(sticker, head.Position)
					pcall(function()
						remote("RequestLickMailSticker"):InvokeServer(place, sticker)
					end)
					note = ("lick %s (me %d studs from the head)"):format(sticker:GetAttribute("Licked") and "ok" or "refused", me() and (me() - head.Position).Magnitude or -1)
				end
				stand((footing(table_.Position, false, { 5, 7, 3 }) or table_.Position + Vector3.new(5, 0, 5)) + Vector3.new(0, 3, 0))
				if me() and (me() - table_.Position).Magnitude > 13 then
					N.hover(table_.Position + Vector3.new(0, 5, 0))
					task.wait(0.6)
				end
				note = ("%s; at the table %d studs off"):format(note, me() and (me() - table_.Position).Magnitude or -1)
				if sticker.Parent then
					holdAt(sticker, table_.Position)
					pcall(function()
						remote("RequestStampTableSticker"):InvokeServer(place, sticker)
					end)
					task.wait(0.5)
				end
				envelope = find(function(item)
					return item.Name == "Envelope" and item:GetAttribute("Stamped") and not item:GetAttribute("Destroyed")
				end)
			end
			if envelope then
				-- (the post office is turned a different way on every map: a fixed offset from
				-- the mailbox put me inside a wall on one, and three letters were refused)
				stand((footing(box.Position, false, { 5, 7, 3 }) or box.Position + Vector3.new(-5, 0, 5)) + Vector3.new(0, 3, 0))
				if me() and (me() - box.Position).Magnitude > 13 then
					N.hover(box.Position + Vector3.new(0, 5, 0))
					task.wait(0.6)
				end
				holdAt(envelope, box.Position)
				local posted
				pcall(function()
					posted = remote("RequestPostMailEnvelope"):InvokeServer(place, envelope)
				end)
				note = ("%s; post %s (me %d studs from the box)"):format(note, type(posted) == "table" and "ok" or "refused", me() and (me() - box.Position).Magnitude or -1)
				task.wait(0.4)
				if envelope.Parent then
					N.send("StopDraggingItem", envelope)
				end
			end
			if (tonumber(place:GetAttribute("Delivered")) or 0) > before or place:GetAttribute("Rescued") then
				stalled = 0
			else
				stalled += 1
				if stalled >= 3 then
					return false, ("three tries in a row posted nothing (%d delivered; %s; envelope %s)"):format(before, note, envelope and "made" or "never made")
				end
			end
		end
		return place:GetAttribute("Rescued") == true, "ran out of time at the post office"
	end

	---Empties the snowblower's tank onto open ground well away from any reindeer.
	local function emptyTank(tool, from)
		if (tonumber(tool:GetAttribute("Snow")) or 0) <= 0 then
			return true
		end
		local fire = N.firePosition()
		local away = Vector3.new(from.X - fire.X, 0, from.Z - fire.Z)
		away = away.Magnitude > 1 and away.Unit or Vector3.new(1, 0, 0)
		-- Sideways from the line to the camp, so the heap is neither on the mission nor on the
		-- way home. A heap can only be started on snow or ice: on a volcanic or jungle map the
		-- only snow there is lies on the mission's own tile, so its corners (28 studs from the
		-- reindeer, and a loose heap is not one of the mission's piles) are tried after that.
		local side = Vector3.new(-away.Z, 0, away.X)
		local mine, pile
		local function loose()
			local best, gap
			for _, heap in ipairs(CollectionService:GetTagged("SnowPile")) do
				if heap:IsA("BasePart") and heap.Parent == workspace and heap.Size.Y < 24 then
					local d = (heap.Position - mine).Magnitude
					if d < 22 and (not gap or d < gap) then
						best, gap = heap, d
					end
				end
			end
			return best
		end
		for _, centre in ipairs({ from + side * 70, from - side * 70, from + Vector3.new(21, 0, 21), from + Vector3.new(-21, 0, 21), from + Vector3.new(21, 0, -21), from + Vector3.new(-21, 0, -21) }) do
			local cold
			for _, offset in ipairs({ Vector3.zero, Vector3.new(6, 0, 0), Vector3.new(-6, 0, 0), Vector3.new(0, 0, 6), Vector3.new(0, 0, -6) }) do
				local hit = groundHit(centre + offset)
				if hit and not burning(hit) and (hit.Material == Enum.Material.Snow or hit.Material == Enum.Material.Ice) then
					cold = hit.Position
					break
				end
			end
			if cold then
				stand((footing(cold, false, { 6, 9, 4 }) or cold) + Vector3.new(0, 3, 0), 4)
				Act.equip(tool)
				mine = me()
				pile = loose()
				if not pile then
					remote("RequestCreateSnowPile"):FireServer(cold, tool)
					local started = os.clock()
					while os.clock() - started < 1.5 and not loose() do
						task.wait(0.1)
					end
					pile = loose()
				end
				if pile then
					break
				end
			end
		end
		if not pile then
			return false
		end
		local started = os.clock()
		while pile and pile.Parent and os.clock() - started < 14 and (tonumber(tool:GetAttribute("Snow")) or 0) > 0 do
			if pile.Size.Y >= 24 then
				pile = loose()
				if not pile then
					break
				end
			end
			remote("RequestShootSnow"):FireServer(pile, tool)
			task.wait(0.1)
		end
		return (tonumber(tool:GetAttribute("Snow")) or 0) <= 5
	end
	function Do.snow(place)
		local folder = place:FindFirstChild("SnowPiles")
		if not folder then
			return false, "no snow piles here"
		end
		local ok, why = X.buy("Snowblower", place.Name)
		if not ok then
			return false, why
		end
		local tool = carried("Snowblower")
		local started = os.clock()
		while not place:GetAttribute("Rescued") and os.clock() - started < 120 do
			local danger, who = pressed()
			if danger then
				return false, (who and who:find("took damage", 1, true)) and who or "something hostile came close"
			end
			-- the piles ON the reindeer first (only those hold it: on 12 Dec it was free with
			-- two outlying piles still standing); the one furthest out is where a full tank
			-- can always be emptied, whatever the ground is made of
			local deer = place:FindFirstChild("Functional") and place.Functional:FindFirstChild("Reindeer")
			local centre = deer and pivot(deer) or pivot(place)
			local pile, far, nearGap, farGap
			for _, heap in ipairs(folder:GetChildren()) do
				if heap:IsA("BasePart") then
					local d = (heap.Position - centre).Magnitude
					if not nearGap or d < nearGap then
						pile, nearGap = heap, d
					end
					if not farGap or d > farGap then
						far, farGap = heap, d
					end
				end
			end
			if not pile then
				break
			end
			if (tonumber(tool:GetAttribute("Snow")) or 0) >= 95 then
				say(("%s: emptying the snowblower"):format(place.Name))
				if not emptyTank(tool, pivot(place)) then
					if far and far ~= pile and farGap >= 9 then
						stand((footing(far.Position) or far.Position + Vector3.new(9, 0, 3)) + Vector3.new(0, 3, 0), 4)
						Act.equip(tool)
						local began = os.clock()
						while far.Parent and far.Size.Y < 24 and os.clock() - began < 12 and (tonumber(tool:GetAttribute("Snow")) or 0) > 0 do
							remote("RequestShootSnow"):FireServer(far, tool)
							task.wait(0.1)
						end
					end
					if (tonumber(tool:GetAttribute("Snow")) or 0) >= 95 then
						return false, "the snowblower would not empty"
					end
				end
			end
			say(("%s: %d piles left"):format(place.Name, #folder:GetChildren()))
			stand((footing(pile.Position) or pile.Position + Vector3.new(9, 0, 3)) + Vector3.new(0, 3, 0), 4)
			Act.equip(tool)
			local at, level, moved = os.clock(), tool:GetAttribute("Snow"), os.clock()
			while pile.Parent and os.clock() - at < 14 and not place:GetAttribute("Rescued") do
				remote("RequestVacuumSnow"):FireServer(pile, tool)
				task.wait(0.1)
				if tool:GetAttribute("Snow") ~= level then
					level, moved = tool:GetAttribute("Snow"), os.clock()
				elseif os.clock() - moved > 1.2 then
					break
				end
			end
			if pile.Parent and (tonumber(tool:GetAttribute("Snow")) or 0) < 95 and os.clock() - moved > 1.2 and not place:GetAttribute("Rescued") then
				return false, "a pile would not come up"
			end
		end
		local waited = os.clock()
		while os.clock() - waited < 4 and not place:GetAttribute("Rescued") do
			task.wait(0.2)
		end
		if place:GetAttribute("Rescued") and Config.N99XEmptyTank ~= false and (tonumber(tool:GetAttribute("Snow")) or 0) >= 60 then
			emptyTank(tool, pivot(place))
		end
		return place:GetAttribute("Rescued") == true, "the piles are gone and the reindeer is still stuck"
	end

	local function tank(tool)
		return tonumber(tool:GetAttribute("Snow")) or 0
	end
	---Vacuums one pile for as long as `more()` says so. Returns how much the tank gained.
	local function vacuum(pile, tool, more)
		local before, level, moved = tank(tool), tank(tool), os.clock()
		local started = os.clock()
		while pile.Parent and os.clock() - started < 14 and more() do
			remote("RequestVacuumSnow"):FireServer(pile, tool)
			task.wait(0.1)
			if tank(tool) ~= level then
				level, moved = tank(tool), os.clock()
			elseif os.clock() - moved > 1.2 then
				break
			end
		end
		return tank(tool) - before
	end
	-- Balance Scales (seen 12 Dec): the reindeer stands on one pan, held up in the air by the
	-- snow heaped on the other (piles 3 + 8 + 3 against ReindeerWeight 8). Snow comes off the
	-- pan until the two weigh the same within BalanceTolerance, and the reindeer walks off.
	-- Taking all of it (what the Stuck In Snow method did here first) drops the pan the other
	-- way and the game heaps the snow back.
	function Do.scales(place)
		local folder = place:FindFirstChild("SnowPiles")
		local pan = place:FindFirstChild("Scales") and place.Scales:FindFirstChild("SnowPan")
		if not (folder and pan) then
			return false, "the scales are not all there"
		end
		local ok, why = X.buy("Snowblower", place.Name)
		if not ok then
			return false, why
		end
		local tool = carried("Snowblower")
		local weight = tonumber(place:GetAttribute("ReindeerWeight")) or 8
		local slack = (tonumber(place:GetAttribute("BalanceTolerance")) or 0.5) * 0.7
		local span = (tonumber(place.Scales:GetAttribute("PanRadius")) or 7) + 2
		-- Only what lies ON the pan weighs anything. The folder also holds the spare heaps on
		-- the ground beside the scales (the place may start too LIGHT, 3+1+1 against 8, and
		-- those are what goes on): counting one of them read "8.0, level" twice while the
		-- reindeer sat in the air.
		local function heaped()
			local total, piles, spare = 0, {}, {}
			local centre = pivot(pan)
			for _, pile in ipairs(folder:GetChildren()) do
				if pile:IsA("BasePart") then
					local flat = Vector3.new(pile.Position.X - centre.X, 0, pile.Position.Z - centre.Z).Magnitude
					if flat <= span then
						total += pile.Size.Y
						piles[#piles + 1] = pile
					else
						spare[#spare + 1] = pile
					end
				end
			end
			table.sort(piles, function(a, b)
				return a.Size.Y < b.Size.Y
			end)
			return total, piles, spare
		end
		local base = footing(pivot(pan), false) or ground(pivot(pan) + Vector3.new(12, 0, 0))
		stand(base + Vector3.new(0, 3, 0), 4)
		task.wait(1.5)
		local started, level = os.clock(), nil
		while not place:GetAttribute("Rescued") and os.clock() - started < 120 do
			local danger, who = pressed()
			if danger then
				return false, (who and who:find("took damage", 1, true)) and who or "something hostile came close"
			end
			local total, piles, spare = heaped()
			local over = total - weight
			say(("%s: %.1f on the pan against %d"):format(place.Name, total, weight))
			if math.abs(over) <= slack then
				level = level or os.clock()
				if os.clock() - level > 30 then
					return false, "the pans are level and the reindeer has not moved"
				end
				task.wait(0.5)
			elseif over > 0 then
				level = nil
				if tank(tool) >= 95 then
					if not emptyTank(tool, pivot(place)) then
						return false, "the snowblower would not empty"
					end
					stand(base + Vector3.new(0, 3, 0), 4)
				end
				Act.equip(tool)
				-- the smallest pile that is not bigger than what has to come off, else the smallest
				local pick = piles[1]
				for _, pile in ipairs(piles) do
					if pile.Size.Y <= over + slack then
						pick = pile
					end
				end
				if not pick then
					return false, "no snow on the pan to take"
				end
				vacuum(pick, tool, function()
					return (heaped()) - weight > slack * 0.5 and tank(tool) < 100
				end)
				task.wait(0.3)
			else
				level = nil
				-- too light: some goes (back) on, out of the tank, and the tank is filled from
				-- the spare heaps beside the scales or any loose snow near by
				if tank(tool) <= 0 then
					local from = spare[1]
					if not from then
						for _, pile in ipairs(CollectionService:GetTagged("SnowPile")) do
							if pile:IsA("BasePart") and pile.Parent == workspace and (pile.Position - pivot(place)).Magnitude < 200 then
								from = pile
								break
							end
						end
					end
					if not from then
						return false, "the pan is too light and there is no snow near to add"
					end
					stand((footing(from.Position) or from.Position + Vector3.new(8, 0, 0)) + Vector3.new(0, 3, 0), 4)
					Act.equip(tool)
					vacuum(from, tool, function()
						return tank(tool) < math.min(100, -over * 10 + 10)
					end)
					stand(base + Vector3.new(0, 3, 0), 4)
					if tank(tool) <= 0 then
						return false, "the pan is too light and the spare snow would not come up"
					end
				end
				Act.equip(tool)
				local pile = piles[#piles]
				if pile then
					remote("RequestShootSnow"):FireServer(pile, tool)
				else
					local top = pan:FindFirstChild("Surface") or pan:FindFirstChildWhichIsA("BasePart")
					remote("RequestCreateSnowPile"):FireServer(top and top.Position or pivot(pan), tool)
				end
				task.wait(0.12)
			end
		end
		local total, piles, spare = heaped()
		return place:GetAttribute("Rescued") == true, ("ran out of time at the scales (%.1f on the pan in %d piles, %d spare, tank %d)"):format(total, #piles, #spare, tank(tool))
	end
	-- Lava Moat (seen 12 Dec): the reindeer is on an island in a ring of lava whose surface is
	-- tagged SnowblowerTarget; the landmark says SnowNeeded (150). Snow is taken from the piles
	-- beside the moat (and from any other loose pile near by when those are not enough) and
	-- blown onto the lava with RequestShootSnowTarget(surface, point, tool) until it sets.
	function Do.lava(place)
		local surface
		for _, thing in ipairs(place:GetDescendants()) do
			if thing:HasTag("SnowblowerTarget") and thing:IsA("BasePart") then
				surface = thing
				break
			end
		end
		if not surface then
			return false, "no lava to cool here"
		end
		local ok, why = X.buy("Snowblower", place.Name)
		if not ok then
			return false, why
		end
		local tool = carried("Snowblower")
		local folder = place:FindFirstChild("SnowPiles")
		local centre = surface.Position
		local reach = math.max(surface.Size.X, surface.Size.Z) / 2
		-- a place to stand just outside the moat, and the point on the lava in front of it
		local rim, aim
		for step = 0, 7 do
			local angle = step * math.pi / 4
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local hit = groundHit(centre + out * (reach + 7))
			if hit and not burning(hit) and math.abs(hit.Position.Y - centre.Y) < 10 then
				rim, aim = hit.Position, centre + out * (reach - 6)
				break
			end
		end
		if not rim then
			return false, "nowhere safe to stand by the moat"
		end
		local function source()
			local mine = pivot(place)
			local best, gap
			for _, pile in ipairs(folder and folder:GetChildren() or {}) do
				if pile:IsA("BasePart") then
					return pile
				end
			end
			for _, pile in ipairs(CollectionService:GetTagged("SnowPile")) do
				if pile:IsA("BasePart") and pile:IsDescendantOf(workspace) and pile.Size.Y >= 1 then
					local owner = pile:FindFirstAncestorWhichIsA("Model")
					local mission = false
					while owner and owner.Parent do
						if owner:GetAttribute("MapIcon") == "Reindeer" then
							mission = true
							break
						end
						owner = owner.Parent
					end
					local d = (pile.Position - mine).Magnitude
					if not mission and d < 260 and (not gap or d < gap) then
						best, gap = pile, d
					end
				end
			end
			return best
		end
		local started, dry = os.clock(), 0
		while not place:GetAttribute("Rescued") and os.clock() - started < 180 do
			local danger, who = pressed()
			if danger then
				return false, (who and who:find("took damage", 1, true)) and who or "something hostile came close"
			end
			if tank(tool) >= 5 then
				say(("%s: cooling the lava (%d in the tank)"):format(place.Name, tank(tool)))
				stand(rim + Vector3.new(0, 3, 0), 3)
				Act.equip(tool)
				local at, level, moved = os.clock(), tank(tool), os.clock()
				while tank(tool) > 0 and os.clock() - at < 12 and not place:GetAttribute("Rescued") do
					remote("RequestShootSnowTarget"):FireServer(surface, aim, tool)
					task.wait(0.1)
					if tank(tool) ~= level then
						level, moved = tank(tool), os.clock()
					elseif os.clock() - moved > 1.5 then
						break
					end
				end
				if os.clock() - moved > 1.5 and tank(tool) > 0 then
					-- (set already, and the reindeer is on its way across at ReindeerWalkSpeed?)
					local waited = os.clock()
					while os.clock() - waited < 12 and not place:GetAttribute("Rescued") do
						task.wait(0.25)
					end
					if place:GetAttribute("Rescued") then
						break
					end
					dry += 1
					if dry >= 2 then
						return false, "the lava would not take the snow"
					end
				end
			else
				local pile = source()
				if not pile then
					return false, "no snow left anywhere near to cool the lava with"
				end
				say(("%s: fetching snow"):format(place.Name))
				local spot = footing(pile.Position, false)
				if not spot then
					return false, "nowhere safe to stand by the snow"
				end
				stand(spot + Vector3.new(0, 3, 0), 3)
				Act.equip(tool)
				if vacuum(pile, tool, function()
					return tank(tool) < 100
				end) <= 0 then
					dry += 1
					if dry >= 3 then
						return false, "the snow would not come up"
					end
				end
			end
		end
		local waited = os.clock()
		while os.clock() - waited < 6 and not place:GetAttribute("Rescued") do
			task.wait(0.2)
		end
		return place:GetAttribute("Rescued") == true, "ran out of time at the moat"
	end

	local driving
	local function leaveSled()
		if driving then
			N.native("SledClient", "RequestExitSled")
			if driving.Parent and driving:GetAttribute("Driver") == localPlayer.UserId then
				N.send("RequestExitSled", driving)
			end
			driving = nil
			task.wait(0.3)
		end
	end
	---A sled of mine standing within 30 studs of `near`, driven by me. Buys and builds one if
	---there is none.
	local function sledAt(near, why)
		local sled = mySled()
		if not sled then
			local ok, problem = X.buy("Sled", why)
			if not ok then
				return nil, problem
			end
			local print_ = carried("Sled Blueprint")
			if not print_ then
				return nil, "no sled blueprint after buying one"
			end
			stand(ground(near + Vector3.new(9, 0, 6)) + Vector3.new(0, 3, 0))
			Act.equip(print_, true)
			task.wait(0.3)
			local mine = me()
			local spot = ground(mine + Vector3.new(4, 0, 0))
			N.ask("RequestPlaceStructure", print_, { Valid = true, Position = spot, CFrame = CFrame.new(spot) }, CFrame.new(), print_:GetAttribute("PlaceAnywhere"))
			local started = os.clock()
			while os.clock() - started < 3 and not mySled() do
				task.wait(0.1)
			end
			sled = mySled()
			if not sled then
				return nil, "the sled would not be set down"
			end
		end
		if driving ~= sled or sled:GetAttribute("Driver") ~= localPlayer.UserId then
			local ok
			for try = 1, 2 do
				-- (the game's sled module remembers "already driving" by itself: after the script
				-- is loaded again, or a drive that ended any way but its own exit, it answers a
				-- new push with nothing. Six pushes in a row were refused until it was told to
				-- let go first.)
				N.native("SledClient", "RequestExitSled")
				if sled:GetAttribute("Driver") == localPlayer.UserId then
					N.send("RequestExitSled", sled)
				end
				task.wait(0.4)
				stand((footing(pivot(sled), false, { 5, 7, 3 }) or pivot(sled) + Vector3.new(0, 0, 5)) + Vector3.new(0, 3, 0))
				ok = N.native("SledClient", "RequestEnterSled", nil, sled)
				local started = os.clock()
				while os.clock() - started < 2.5 and sled:GetAttribute("Driver") ~= localPlayer.UserId do
					task.wait(0.1)
				end
				if sled:GetAttribute("Driver") == localPlayer.UserId then
					break
				end
			end
			if sled:GetAttribute("Driver") ~= localPlayer.UserId then
				return nil, ("could not take hold of the sled (module answered %s, driver %s, %d studs from it)"):format(tostring(ok), tostring(sled:GetAttribute("Driver")), me() and (me() - pivot(sled)).Magnitude or -1)
			end
		end
		driving = sled
		if (pivot(sled) - near).Magnitude > 22 then
			stand(ground(near + Vector3.new(8, 0, 6)) + Vector3.new(0, 3, 0))
			task.wait(1.2)
		end
		return sled
	end
	function Do.injured(place)
		local deer
		for _, thing in ipairs(place:GetDescendants()) do
			if thing:GetAttribute("Interaction") == "HelpInjuredReindeer" then
				deer = thing
				break
			end
		end
		local sled = mySled()
		local loaded = sled and sled.Cargo:FindFirstChild("Reindeer") and sled.Cargo.Reindeer:GetAttribute("CargoVisible")
		if not loaded then
			if not deer or deer:GetAttribute("ReindeerGone") then
				return false, "the reindeer is not here any more"
			end
			local problem
			sled, problem = sledAt(pivot(deer), place.Name)
			if not sled then
				return false, problem
			end
			say(("%s: loading the reindeer"):format(place.Name))
			-- (the server wants the SLED within 30 studs, and the sled trails the character by
			-- a moment after a jump: asked too early, "the reindeer would not get on")
			local started = os.clock()
			while os.clock() - started < 6 and not sled.Cargo.Reindeer:GetAttribute("CargoVisible") do
				if (pivot(sled) - pivot(deer)).Magnitude <= 26 then
					remote("LoadReindeerOnSled"):FireServer(deer, sled)
					task.wait(0.6)
				else
					task.wait(0.15)
				end
			end
			if not sled.Cargo.Reindeer:GetAttribute("CargoVisible") then
				leaveSled()
				return false, "the reindeer would not get on the sled"
			end
		else
			local problem
			sled, problem = sledAt(pivot(sled), place.Name)
			if not sled then
				return false, problem
			end
		end
		say(("%s: taking the reindeer to the campfire"):format(place.Name))
		stand(N.firePosition() + Vector3.new(12, 2, 0))
		local started, nudged = os.clock(), false
		while os.clock() - started < 14 and sled.Cargo.Reindeer:GetAttribute("CargoVisible") do
			task.wait(0.2)
			-- (once, the sled had not caught up and the fire "did not take" it: a second,
			-- closer stop brings it in)
			if not nudged and os.clock() - started > 5 then
				nudged = true
				stand(N.firePosition() + Vector3.new(-9, 2, 4))
			end
		end
		local delivered = not sled.Cargo.Reindeer:GetAttribute("CargoVisible")
		leaveSled()
		return delivered, "the campfire did not take the reindeer"
	end
	-- (from FatReindeerClient alone; no Chubby Reindeer has spawned in a run of mine yet)
	function Do.chubby(place)
		local crate, mouth
		for _, thing in ipairs(place:GetDescendants()) do
			local what = thing:GetAttribute("Interaction")
			if what == "TakeReindeerFoodCrate" and thing:GetAttribute("CargoVisible") ~= false then
				crate = crate or thing
			elseif what == "GiveReindeerFood" then
				mouth = mouth or thing
			end
		end
		if not mouth then
			return false, "no hungry reindeer found here"
		end
		local sled = mySled()
		local carrying = sled and sled.Cargo:FindFirstChild("Reindeer Food") and sled.Cargo["Reindeer Food"]:GetAttribute("CargoVisible")
		if not carrying then
			if not crate then
				-- the crate may stand at another landmark
				for _, thing in ipairs(CollectionService:GetTagged("Interaction")) do
					if thing:GetAttribute("Interaction") == "TakeReindeerFoodCrate" and thing:GetAttribute("CargoVisible") ~= false and thing:IsDescendantOf(workspace) then
						crate = thing
						break
					end
				end
			end
			if not crate then
				return false, "no food crate anywhere in the loaded map"
			end
			local problem
			sled, problem = sledAt(pivot(crate), place.Name)
			if not sled then
				return false, problem
			end
			say(("%s: loading the food crate"):format(place.Name))
			remote("LoadFoodCrateOnSled"):FireServer(crate, sled)
			local started = os.clock()
			while os.clock() - started < 3 and not sled.Cargo["Reindeer Food"]:GetAttribute("CargoVisible") do
				task.wait(0.1)
			end
			if not sled.Cargo["Reindeer Food"]:GetAttribute("CargoVisible") then
				leaveSled()
				return false, "the crate would not go on the sled"
			end
		end
		local problem
		sled, problem = sledAt(pivot(mouth), place.Name)
		if not sled then
			return false, problem
		end
		say(("%s: feeding the reindeer"):format(place.Name))
		remote("GiveFoodToChubbyReindeer"):FireServer(mouth, sled)
		local started = os.clock()
		while os.clock() - started < 6 and not place:GetAttribute("Rescued") do
			task.wait(0.2)
		end
		leaveSled()
		return place:GetAttribute("Rescued") == true, "the food was offered and the reindeer is still waiting"
	end
	-- (from IceSkatingModule and ReindeerIceRaceClient alone; none has spawned for me yet)
	function Do.race(place)
		local rink, gates = nil, {}
		for _, thing in ipairs(place:GetDescendants()) do
			if thing.Name == "IceRaceGate" and thing:IsA("BasePart") then
				gates[#gates + 1] = thing
				rink = rink or thing.Parent.Parent
			end
		end
		if not rink then
			for _, thing in ipairs(place:GetDescendants()) do
				if thing:HasTag("RefereeReindeer") then
					rink = thing.Parent
				end
			end
		end
		if not rink then
			return false, "no rink found"
		end
		local ok, why = X.buy("Ice Skates", place.Name)
		if not ok then
			return false, why
		end
		table.sort(gates, function(a, b)
			return (a:GetAttribute("GateNumber") or 0) < (b:GetAttribute("GateNumber") or 0)
		end)
		local part = N.root()
		for lap = 1, 3 do
			say(("%s: lap %d of 3"):format(place.Name, lap))
			for _, gate in ipairs(gates) do
				local danger, who = pressed()
				if danger then
					return false, (who and who:find("took damage", 1, true)) and who or "something hostile came close"
				end
				stand(gate.Position + Vector3.new(0, 2, 0), 2)
				if firetouchinterest and part then
					pcall(firetouchinterest, part, gate, 0)
					pcall(firetouchinterest, part, gate, 1)
				end
				task.wait(0.15)
			end
		end
		if gates[1] then
			stand(gates[1].Position + Vector3.new(0, 2, 0), 2)
			if firetouchinterest and part then
				pcall(firetouchinterest, part, gates[1], 0)
				pcall(firetouchinterest, part, gates[1], 1)
			end
			task.wait(0.5)
		end
		if rink:GetAttribute("LapsComplete") == nil and not place:GetAttribute("Rescued") then
			local event = remote("ReindeerIceRaceComplete")
			if event then
				event:FireServer(rink)
			end
		end
		local started = os.clock()
		while os.clock() - started < 5 and not (place:GetAttribute("Rescued") or rink:GetAttribute("LapsComplete")) do
			task.wait(0.2)
		end
		return place:GetAttribute("Rescued") == true or rink:GetAttribute("LapsComplete") ~= nil, "three laps skated and the referee is not satisfied"
	end

	---Goes over a place and waits until its parts have streamed in.
	local function approach(place)
		local at, mine = pivot(place), me()
		if not (at and mine) then
			return
		end
		if (at - mine).Magnitude > 110 or #place:GetDescendants() < 40 then
			N.hover(at + Vector3.new(0, 45, 0))
			local started, last = os.clock(), -1
			while os.clock() - started < 5 do
				task.wait(0.4)
				local count = #place:GetDescendants()
				if count == last and count >= 40 then
					break
				end
				last = count
			end
		end
	end
	---Runs one mission start to finish. Safe to call by hand or from Full Auto.
	function X.run(mission)
		if X.busy then
			return false, "already on a mission"
		end
		X.busy, X.stop = true, false
		pcall(approach, mission.place)
		if not Do[mission.kind] then
			local kind = kindOf(mission.place)
			if kind then
				kinds[mission.place], mission.kind = kind, kind
			end
		end
		local method = Do[mission.kind]
		if not method then
			X.busy = false
			if Config.N99Auto then
				N.land()
			end
			X.tried[mission.place] = (X.tried[mission.place] or 0) + 1
			return false, "no method for this one yet"
		end
		local wasFighting, wasFree = N.fighting, N.hoverFree
		N.fighting, N.hoverFree = true, true
		local started, purse = os.clock(), canes()
		local hum = N.humanoid()
		X.healthAt = hum and hum.Health or nil
		local ok, done, why = pcall(method, mission.place)
		X.healthAt = nil
		pcall(leaveSled)
		N.fighting, N.hoverFree = wasFighting, wasFree
		if Config.N99Auto then
			N.land()
		end
		X.busy = false
		listedAt = -9
		local name = mission.place.Name
		if not ok then
			done, why = false, "error: " .. tostring(done)
		end
		if ok and not (not done and tostring(why):find("came close", 1, true)) then
			tallyKind(mission.kind, done == true, os.clock() - started)
			tally(done and "rescued" or "failed", 1)
		end
		if done then
			X.counts.rescued += 1
			X.retry[mission.place] = nil
			X.last = ("%s done in %.0f s"):format(name, os.clock() - started)
		elseif tostring(why):find("took damage", 1, true) or (hum and hum.Health < (hum.MaxHealth or 100) * 0.5) then
			-- twice hurt at the same place and it is left alone for the rest of the run
			X.hurt = X.hurt or {}
			X.hurt[mission.place] = (X.hurt[mission.place] or 0) + 1
			X.retry[mission.place] = os.clock() + 90
			if X.hurt[mission.place] >= 2 then
				X.tried[mission.place] = 3
				log(("XMAS: %s hurt me twice; left alone from here"):format(name))
			end
			if Config.N99Auto then
				N.hover(N.firePosition() + Vector3.new(0, 60, 0))
				task.wait(0.5)
			end
			X.last = ("%s: %s"):format(name, tostring(why))
		elseif tostring(why):find("came close", 1, true) then
			-- chased off, not failed: Full Auto clears the place and comes straight back
			X.retry[mission.place] = os.clock() + 6
			X.last = ("%s: %s"):format(name, tostring(why))
		else
			X.counts.failed += 1
			X.tried[mission.place] = (X.tried[mission.place] or 0) + 1
			X.retry[mission.place] = os.clock() + 45 * X.tried[mission.place]
			X.last = ("%s: %s"):format(name, tostring(why))
		end
		X.status = X.last
		log(("XMAS: %s (%s) %s in %.0f s%s; coins %d, candy canes %d"):format(name, mission.kind, done and "rescued" or "not done", os.clock() - started, done and "" or (" - " .. tostring(why)), coins(), purse))
		return done, why
	end
	---The open mission to do next: allowed by its switch, affordable, nearest first.
	function X.next(manual)
		local mine = me()
		local best, gap, note
		for _, mission in ipairs(X.missions(true)) do
			local switch = X.SWITCH[mission.kind]
			local tool = X.TOOL[mission.kind]
			if not Do[mission.kind] and (X.tried[mission.place] or 0) >= 1 then
				note = note or ("%s: no method yet"):format(mission.place.Name)
			elseif not manual and (Config[switch] == false or (X.tried[mission.place] or 0) >= 3 or (X.retry[mission.place] or 0) > os.clock()) then
				note = note or ("%s: %s"):format(mission.place.Name, Config[switch] == false and "switched off" or "waiting to retry")
			elseif tool and not X.has(tool) and (Config.N99XBuy == false and not manual or coins() - X.price(tool) < (manual and 0 or tonumber(Config.N99XCoinKeep) or 0)) then
				note = ("%s: needs a %s (%d coins, have %d)"):format(mission.place.Name, tool, X.price(tool), coins())
			else
				local d = mine and mission.at and (mission.at - mine).Magnitude or 0
				-- "Free first": a reindeer that needs nothing bought goes before one that does,
				-- so the first days' few coins are not what decides how many get rescued
				if Config.N99XOrder ~= "Nearest" and tool and not X.has(tool) then
					d += 100000 + X.price(tool) * 1000
				end
				if not gap or d < gap then
					best, gap = mission, d
				end
			end
		end
		return best, note
	end

	-- ── presents and candy canes ──
	local function caneFolder()
		local folder = workspace:FindFirstChild("Christmas")
		return folder and folder:FindFirstChild("CandyCanes")
	end
	---Takes every candy cane the game has spawned within `range` (all of them when nil).
	function X.takeCanes(range)
		local folder, mine, taken = caneFolder(), me(), 0
		for _, cane in ipairs(folder and folder:GetChildren() or {}) do
			if cane.Name == "Candy Cane" and cane:GetAttribute("CandyCaneSource") and not cane:GetAttribute("Taken") then
				local at = pivot(cane)
				if not range or (mine and at and (at - mine).Magnitude <= range) then
					if N.native("CandyCaneClient", "TakeClient", nil, cane) then
						taken += 1
					end
				end
			end
		end
		X.counts.canes += taken
		return taken
	end
	---Unopened reward presents lying in the world: the ones that hold candy canes
	---(LootTable ChristmasChest...). The loot presents scattered about the Christmas
	---landmarks (ChristmasPresent1) are ordinary chests to every other part of the script.
	function X.presents()
		local found = {}
		for _, present in ipairs(CollectionService:GetTagged("ChristmasPresent")) do
			if present.Parent == workspace:FindFirstChild("Items") and present.PrimaryPart and tostring(present:GetAttribute("LootTable")):find("^ChristmasChest") then
				found[#found + 1] = present
			end
		end
		return found
	end
	---Opens one present the way the game does (which is what spawns its candy canes).
	function X.open(present)
		local before = canes()
		local ok = N.native("InteractionHandler", "Interactions", "ItemChest", present)
		if not ok then
			ok = N.native("ChristmasPresentClient", "OpenChest", nil, present)
		end
		if not ok then
			return false
		end
		X.counts.presents += 1
		tally("presents", 1)
		task.wait(1.2)
		X.takeCanes()
		task.wait(1.5)
		log(("XMAS: present opened, candy canes %d -> %d"):format(before, canes()))
		return true
	end

	-- ── Full Auto's turn ──
	local checkAfter = 0
	---One Christmas job for the planner: a present to open, else a reindeer to rescue.
	function X.job()
		if N.inLobby or Config.N99Xmas == false or os.clock() < checkAfter or X.busy then
			return false
		end
		if not X.active() then
			checkAfter = os.clock() + 60
			return false
		end
		if N.campAlarm or World.health < World.maxHealth * 0.7 then
			return false
		end
		if Config.N99XPresents ~= false then
			for _, present in ipairs(X.presents()) do
				local at = pivot(present)
				if at and (X.tried[present] or 0) < 2 and (not N.safe or N.safe(at)) then
					X.tried[present] = (X.tried[present] or 0) + 1
					say("opening a reward present")
					N.fighting = true
					stand(at + Vector3.new(4, 0, 0), 4)
					X.open(present)
					N.fighting = false
					return true
				end
			end
		end
		if World.state ~= "Day" and Config.N99XNight ~= true then
			return false
		end
		if World.state == "Day" and World.left < 25 then
			return false
		end
		local mission, note = X.next(false)
		if not mission then
			X.status = note or (#X.missions(false) > 0 and "every reindeer found so far is free" or "no reindeer need help yet")
			checkAfter = os.clock() + 12
			return false
		end
		if N.safe and mission.at and not N.safe(mission.at) then
			X.status = ("%s: something I cannot beat is too close"):format(mission.place.Name)
			checkAfter = os.clock() + 15
			return false
		end
		-- Every mission has ground work, and most reindeer have a wolf pack for neighbours
		-- (an Alpha Wolf took 23 health at each of three visits to one of them): whatever
		-- hostile thing lives at the place is dealt with before the work starts.
		if Config.N99Fight ~= false and Config.N99XClear ~= false and N.fight and mission.at then
			local near = N.enemies(60, mission.at)
			if #near > 0 then
				say(("%s: clearing %d hostile things first"):format(mission.place.Name, #near))
				N.fight(near)
				return true
			end
		end
		X.run(mission)
		return true
	end
	N.xmasJob = X.job

	-- ── the Reindeer Wrangler (bought 12 Dec at the user's word): level 3 is one more candy
	-- cane a present. Its levels want presents opened (25, then 50) and can only be claimed
	-- in the lobby, so once the count is there Full Auto leaves the run, the lobby loop
	-- claims the level, and a new run starts. ──
	local WRANGLER_NEEDS = { 25, 50 }
	function X.wrangler()
		local folder = localPlayer:FindFirstChild("ClassProgress")
		local entry = folder and folder:FindFirstChild("Reindeer Wrangler")
		if N.inLobby then
			if not entry or entry:GetAttribute("Equipped") == false then
				return nil
			end
			-- the lobby has the game's own count: the book is set by it
			local level = tonumber(entry:GetAttribute("Level")) or 1
			local opened = tonumber(entry:GetAttribute("OpenGift")) or 0
			book.wrangler = { level = level, opened = opened }
			return level, opened, WRANGLER_NEEDS[level], entry:GetAttribute("CanLevelUp") == true
		end
		-- (a run does not carry ClassProgress at all: read there, the folder was empty. The
		-- presents opened with the class on are counted here instead.)
		if localPlayer:GetAttribute("Class") ~= "Reindeer Wrangler" then
			return nil
		end
		local level = tonumber(localPlayer:GetAttribute("ClassLevel")) or 1
		local mine = book.wrangler
		if type(mine) ~= "table" or mine.level ~= level then
			mine = { level = level, opened = 0 }
			book.wrangler = mine
		end
		return level, mine.opened, WRANGLER_NEEDS[level], false
	end
	if not N.inLobby then
		-- Every Christmas present counts for the class, the loot ones too (level 1 was claimed
		-- at OpenGift 27 after only seven reward presents): each one that was seen shut and is
		-- then gone or open is one more.
		local shut = {}
		N.loop("xmas-gifts", 3, function()
			if not X.wrangler() then
				return
			end
			local key, now = tostring(localPlayer.UserId) .. "Opened", {}
			for _, present in ipairs(CollectionService:GetTagged("ChristmasPresent")) do
				if present.Parent == workspace:FindFirstChild("Items") and not present:GetAttribute(key) then
					now[present] = true
				end
			end
			for present in pairs(shut) do
				if not now[present] and type(book.wrangler) == "table" then
					book.wrangler.opened += 1
				end
			end
			shut = now
		end)
		local leaving = false
		N.loop("xmas-class", 10, function()
			if leaving or not Config.N99Auto or not Config.N99AutoStart or Config.N99XClassRush == false or not N.leaveRun then
				return
			end
			local level, opened, need, ready = X.wrangler()
			-- (two over, in case one of mine did not count on the server)
			if not level or level >= 3 or not (ready or (need and opened >= need + 2)) then
				return
			end
			if X.busy or #X.presents() > 0 or N.campAlarm then
				return
			end
			leaving = true
			pcall(writefile, STATS, HttpService:JSONEncode(book))
			log(("XMAS: Reindeer Wrangler level %d has its %d presents (%d opened): leaving for the lobby to claim level %d"):format(level, need or 0, opened, level + 1))
			task.wait(2)
			N.leaveRun()
		end)
	end

	-- ── buttons (the Christmas page), for a run played by hand ──
	local function manual(label, body)
		if X.busy then
			X.stop = true
			return
		end
		task.spawn(function()
			local ok, problem = pcall(body)
			if not ok then
				X.busy = false
				N.fighting, N.hoverFree = false, nil
				X.status = label .. ": " .. tostring(problem)
				log("XMAS button: " .. tostring(problem))
			end
		end)
	end
	function X.doNearest(kind)
		manual("mission", function()
			local pick
			if kind and kind ~= "Nearest" then
				local mine, gap = me(), nil
				for _, mission in ipairs(X.missions(true)) do
					if X.LABEL[mission.kind] == kind then
						local d = mine and mission.at and (mission.at - mine).Magnitude or 0
						if not gap or d < gap then
							pick, gap = mission, d
						end
					end
				end
			else
				pick = X.next(true)
			end
			if not pick then
				X.status = "no open mission of that kind in the loaded map"
				return
			end
			X.tried[pick.place] = 0
			X.run(pick)
		end)
	end
	function X.doAll()
		manual("missions", function()
			local done = 0
			for _ = 1, 20 do
				local pick, note = X.next(true)
				if not pick or (X.tried[pick.place] or 0) >= 2 then
					X.status = ("%d rescued%s"):format(done, note and ("; " .. note) or "")
					return
				end
				if X.run(pick) then
					done += 1
				end
				if X.stop then
					return
				end
				X.openAll(true)
			end
		end)
	end
	function X.openAll(inline)
		local function body()
			local opened = 0
			for _, present in ipairs(X.presents()) do
				local at = pivot(present)
				if at then
					stand(at + Vector3.new(4, 0, 0), 4)
					if X.open(present) then
						opened += 1
					end
				end
			end
			X.status = ("%d presents opened, %d candy canes now"):format(opened, canes())
		end
		if inline then
			body()
		else
			manual("presents", body)
		end
	end
	function X.goTo(what)
		manual("go", function()
			local at
			if what == "sack" then
				at = X.sack() and pivot(X.sack())
			else
				local pick = X.next(true)
				at = pick and pick.at
			end
			if at then
				stand(ground(at + Vector3.new(8, 0, 8)) + Vector3.new(0, 3, 0), 4)
			else
				X.status = "nothing of that kind in the loaded map"
			end
		end)
	end
	function X.buyButton(name)
		manual("buy", function()
			local ok, why = X.buy(name, "button")
			X.status = ok and (why or ("bought a %s"):format(name)) or tostring(why)
		end)
	end

	-- ── standing help that looks like play (the Legit side): nothing here moves the character ──
	N.loop("xmas-legit", 0.35, function()
		if N.inLobby or X.busy then
			return
		end
		local folder = caneFolder()
		if not folder then
			return
		end
		-- candy canes: Full Auto takes all of them at once; by hand only those at your feet
		if Config.N99Auto and Config.N99Xmas ~= false then
			if #folder:GetChildren() > 2 then
				X.takeCanes()
			end
		elseif Config.N99XLegitCanes and #folder:GetChildren() > 2 then
			X.takeCanes(tonumber(Config.N99XLegitCaneRange) or 14)
		end
		if Config.N99Auto then
			return
		end
		local mine = me()
		if not mine or not N.alive_() then
			return
		end
		if Config.N99XLegitPresents then
			for _, present in ipairs(X.presents()) do
				local at = pivot(present)
				if at and (at - mine).Magnitude <= 11 and (X.tried[present] or 0) < 2 then
					X.tried[present] = (X.tried[present] or 0) + 1
					N.native("InteractionHandler", "Interactions", "ItemChest", present)
					X.counts.presents += 1
					break
				end
			end
		end
		-- lights: with the bundle in hand, the plug and the next tree are taken as you walk up
		-- to them, at the game's own prompt distance
		if Config.N99XLegitLights and carried("Light Bundle") then
			local ok, tool = N.native("InventoryHandler", "GetCurrentlyEquipped")
			if ok and tool and tool.Name == "Light Bundle" then
				local link = myLink()
				if not link then
					for _, plug in ipairs(CollectionService:GetTagged("ChristmasLightPlug")) do
						local at = plug:IsDescendantOf(workspace) and pivot(plug)
						if at and (at - mine).Magnitude <= 9 and (X.retry[plug] or 0) < os.clock() then
							X.retry[plug] = os.clock() + 2
							remote("RequestGrabLightPlug"):FireServer(plug)
							break
						end
					end
				else
					for _, tree in ipairs(CollectionService:GetTagged("ChristmasLightTree")) do
						local at = tree:IsDescendantOf(workspace) and not tree:GetAttribute("Lit") and pivot(tree)
						if at and (at - mine).Magnitude <= 8 and (X.retry[tree] or 0) < os.clock() then
							local place = tree.Parent
							local next_ = true
							if place:GetAttribute("LightsInOrder") then
								local lit = 0
								for _, other in ipairs(place:GetChildren()) do
									if other:GetAttribute("LightOrder") and other:GetAttribute("Lit") then
										lit += 1
									end
								end
								next_ = tree:GetAttribute("LightOrder") == lit + 1
							end
							if next_ then
								X.retry[tree] = os.clock() + 2
								remote("RequestHangLights"):FireServer(tree, link, {})
								break
							end
						end
					end
				end
			end
		end
	end)

	-- ── marks for the ESP ──
	local SHADE = { mission = Color3.fromRGB(255, 96, 96), present = Color3.fromRGB(120, 230, 140), sack = Color3.fromRGB(255, 205, 90), print_ = Color3.fromRGB(150, 200, 255) }
	N.espExtra = function(add, spot, mine)
		if N.inLobby or Config.N99EspXmas == false or not X.active() then
			return
		end
		for _, mission in ipairs(X.missions(false)) do
			if mission.at and not mission.done then
				local tool = X.TOOL[mission.kind]
				local needs = tool and not X.has(tool) and (" (needs a %s)"):format(tool) or ""
				add("xmas", spot("xmas:" .. mission.place.Name .. tostring(mission.at), mission.at + Vector3.new(0, 6, 0)), ("Reindeer: %s%s"):format(X.LABEL[mission.kind] or mission.place.Name, needs), SHADE.mission, N.gap(mission.at, mine.Position))
			end
		end
		for _, present in ipairs(X.presents()) do
			add("xmas", present.PrimaryPart, "Present (candy canes)", SHADE.present, N.gap(present.PrimaryPart.Position, mine.Position))
		end
		local sack = X.sack()
		local at = sack and pivot(sack)
		if at then
			add("xmas", spot("xmas:sack", at + Vector3.new(0, 5, 0)), "Santa's Sack", SHADE.sack, N.gap(at, mine.Position))
		end
		if Config.N99EspXmasPrints then
			for _, print_ in ipairs(CollectionService:GetTagged("ChristmasBlueprint")) do
				local part = print_:IsDescendantOf(workspace) and (print_.PrimaryPart or print_:FindFirstChildWhichIsA("BasePart", true))
				if part and not print_:IsDescendantOf(localPlayer) then
					add("xmas", part, tostring(print_:GetAttribute("StructureName") or print_.Name) .. " blueprint", SHADE.print_, N.gap(part.Position, mine.Position))
				end
			end
		end
	end

	-- ── the lobby: the free present, and the Christmas Shop wish list ──
	---The Christmas Shop's stock, read from the game's own table: { name, price, kind, owned, open }.
	function X.shop()
		local stock = {}
		local ok, data = pcall(function()
			setthreadidentity(2)
			return require(ReplicatedStorage.Databases.ChristmasShop)
		end)
		pcall(setthreadidentity, 8)
		if not ok or type(data) ~= "table" then
			return stock
		end
		local folder = workspace:FindFirstChild("Christmas")
		local owned = localPlayer:FindFirstChild("ChristmasShop")
		for index, item in pairs(data) do
			if type(item) == "table" and item.Name and not item.Placeholder then
				local release = folder and folder:GetAttribute("Release_" .. item.Name:gsub(" ", "_"))
				local have = owned and owned:FindFirstChild(item.Name)
				local count = have and (tonumber(have:GetAttribute("Quantity")) or 1) or 0
				stock[#stock + 1] = {
					index = tonumber(index) or 99, name = item.Name, price = tonumber(item.Price) or 0, kind = tostring(item.Type or "?"),
					owned = count, limit = tonumber(item.Quantity) or 1,
					open = not (item.ReleaseTime and workspace:GetServerTimeNow() < (tonumber(release) or tonumber(item.ReleaseTime) or 0)),
				}
			end
		end
		table.sort(stock, function(a, b)
			return a.index < b.index
		end)
		return stock
	end
	---The wish list as a set of names (kept in the settings as one line of text).
	function X.wishes()
		local set = {}
		for name in tostring(Config.N99XWishList or ""):gmatch("[^|]+") do
			set[name] = true
		end
		return set
	end
	function X.wish(name, on)
		local set = X.wishes()
		set[name] = on and true or nil
		local names = {}
		for key in pairs(set) do
			names[#names + 1] = key
		end
		table.sort(names)
		Config.N99XWishList = table.concat(names, "|")
	end
	if N.inLobby then
		N.loop("xmas-lobby", 4, function()
			if not X.active() then
				return
			end
			-- (reads the class's real count into the book, and writes it down for the run)
			if X.wrangler and X.wrangler() and not X.synced then
				X.synced = true
				pcall(writefile, STATS, HttpService:JSONEncode(book))
			end
			local folder = caneFolder()
			if Config.N99XLobbyPresent ~= false and folder then
				for _, present in ipairs(folder:GetChildren()) do
					if present.Name == "ChristmasPresent" and (X.tried[present] or 0) < 1 then
						X.tried[present] = 1
						local before, gems = canes(), tonumber(localPlayer:GetAttribute("Diamonds")) or 0
						local ok = N.native("ChristmasPresentClient", "OpenChest", nil, present)
						task.wait(3)
						pcall(function()
							localPlayer.PlayerGui.Interface.LobbyPresentFrame.Visible = false
						end)
						X.counts.presents += ok and 1 or 0
						log(("XMAS lobby: free present %s; candy canes %d -> %d, diamonds %d -> %d"):format(ok and "opened" or "could not be opened", before, canes(), gems, tonumber(localPlayer:GetAttribute("Diamonds")) or 0))
						return
					end
				end
			end
			-- the wish list: only what the user has switched on by name, cheapest first
			local wishes = X.wishes()
			if next(wishes) == nil then
				return
			end
			local stock = X.shop()
			table.sort(stock, function(a, b)
				return a.price < b.price
			end)
			for _, item in ipairs(stock) do
				if wishes[item.name] and item.open and item.owned < item.limit and item.kind ~= "Class" and canes() >= item.price and (X.retry[item.name] or 0) < os.clock() then
					X.retry[item.name] = os.clock() + 30
					local before = canes()
					remote("RequestPurchaseChristmasItem"):FireServer(item.name)
					task.wait(2)
					X.counts.bought += canes() < before and 1 or 0
					log(("XMAS lobby: wish list bought %s for %d candy canes: %s (%d left)"):format(item.name, item.price, canes() < before and "done" or "refused", canes()))
					return
				end
			end
		end)
	end
end)()
