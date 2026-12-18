
-- BedWars pages.
;(function()
	local B = BeyRivals
	local BW = B.bw
	local function live(fn)
		task.spawn(function()
			while B.alive do
				pcall(fn)
				task.wait(0.5)
			end
		end)
	end
	local function studs(v)
		return v .. (v == 1 and " stud" or " studs")
	end
	local function percent(v)
		return v .. "%"
	end
	local function failures(page, keys)
		local line = UI.infoLine(page, 36)
		live(function()
			local text = ""
			for _, key in ipairs(keys) do
				local entry = BW.features.list[key]
				if entry and entry.failed then
					text = text .. entry.name .. " could not start: " .. entry.failed .. "\n"
				end
			end
			line.Text = text
		end)
	end
	do
		local page = makePage("Combat", "Fighting other players.", "Match")
		heading(page, "Sprint", "left")
		toggle(page, "Sprint", "BwSprint", "Keeps you sprinting all the time, also after you respawn.")
		heading(page, "Velocity", "left", "Reduces the knockback you take.")
		toggle(page, "Velocity", "BwVelocity")
		UI.slider(page, "Horizontal", "BwVelocityHorizontal", 0, 100, 1, percent)
		UI.slider(page, "Vertical", "BwVelocityVertical", 0, 100, 1, percent)
		UI.slider(page, "Chance from", "BwVelocityChanceMin", 0, 100, 1, percent, "Chance of the reduction taking effect: a value between the two is picked for every knockback.")
		UI.slider(page, "Chance to", "BwVelocityChanceMax", 0, 100, 1, percent)
		toggle(page, "Only when targeting", "BwVelocityTargeting", "Only while an enemy player is within 50 studs.")
		toggle(page, "AFK check", "BwVelocityAfk", "Takes full knockback while you stand still and have not pressed anything for the AFK time.")
		UI.slider(page, "AFK time", "BwVelocityAfkTime", 1, 60, 1, function(v)
			return v .. " s"
		end)
		local taken = UI.kv(page, "Knockbacks reduced")
		live(function()
			taken.Text = tostring(BW.state.knockbacks or 0)
		end)
		heading(page, "Reach", "right", "Attack, break and place from further away.")
		toggle(page, "Reach", "BwReach")
		toggle(page, "Sword reach", "BwReachSword")
		UI.slider(page, "Attack range", "BwReachAttack", 1, 18, 0.1, studs)
		UI.slider(page, "Air reach hit chance from", "BwReachAirMin", 0, 100, 1, percent, "Chance for a hit from past normal reach to go out while the target is off the ground, picked between the two on every swing.")
		UI.slider(page, "Air reach hit chance to", "BwReachAirMax", 0, 100, 1, percent)
		toggle(page, "Break reach", "BwReachBreak")
		UI.slider(page, "Break range", "BwReachBreakRange", 1, 30, 0.1, studs)
		toggle(page, "Placement reach", "BwReachPlace")
		UI.slider(page, "Place range", "BwReachPlaceRange", 1, 60, 1, studs)
		UI.button(page, "Sync to legit range", function()
			BW.reachLegit()
		end)
		failures(page, { "BwSprint", "BwVelocity", "BwReach" })
	end
	local function cps(v)
		return v .. " a second"
	end
	local function pair(page, text, low, high, minValue, maxValue, format, note)
		UI.slider(page, text .. " from", low, minValue, maxValue, 1, format, note)
		UI.slider(page, text .. " to", high, minValue, maxValue, 1, format)
	end
	do
		local page = makePage("Clicking", "AutoClicker and TriggerBot.", "Match")
		heading(page, "AutoClicker", "left", "Repeats clicks while you hold left click.")
		toggle(page, "AutoClicker", "BwClicker")
		toggle(page, "Swing sword", "BwClickerSword")
		pair(page, "Swing CPS", "BwClickerSwingMin", "BwClickerSwingMax", 1, 20, cps, "The game itself takes at most 9 swings a second.")
		toggle(page, "Place blocks", "BwClickerPlace")
		toggle(page, "Wool only", "BwClickerWool")
		pair(page, "Place CPS", "BwClickerPlaceMin", "BwClickerPlaceMax", 1, 20, cps)
		toggle(page, "Shop clicker", "BwClickerShop", "Keeps buying the shop item you hold click on.")
		UI.slider(page, "Shop delay", "BwClickerShopDelay", 0, 2, 0.01, function(v)
			return v .. " s"
		end)
		pair(page, "Buy CPS", "BwClickerBuyMin", "BwClickerBuyMax", 1, 40, cps)
		heading(page, "TriggerBot", "right", "Swings when an enemy is under your cursor.")
		toggle(page, "TriggerBot", "BwTrigger")
		toggle(page, "Also NPCs", "BwTriggerNpcs")
		UI.slider(page, "Range", "BwTriggerRange", 1, 18, 1, studs, "Clamped by the reach of what you hold.")
		UI.slider(page, "Angle", "BwTriggerAngle", 0, 360, 5, function(v)
			return v .. " degrees"
		end, "Swings at anything within this cone instead of only the one under the cursor.")
		pair(page, "CPS", "BwTriggerCpsMin", "BwTriggerCpsMax", 1, 9, cps)
		toggle(page, "Limit to items", "BwTriggerItems", "Only with a sword in hand.")
		toggle(page, "Continue after kill", "BwTriggerContinue")
		UI.slider(page, "Continue time", "BwTriggerContinueTime", 0.05, 2, 0.05, function(v)
			return v .. " s"
		end)
		toggle(page, "Require mouse down", "BwTriggerMouse")
		toggle(page, "Select first hit", "BwTriggerFirstHit", "Waits for the opponent to hit you first.")
		toggle(page, "AFK check", "BwTriggerAfk", "Stops after 30 seconds without input.")
		toggle(page, "Show target", "BwTriggerShow")
		failures(page, { "BwClicker", "BwTrigger" })
	end
	do
		local page = makePage("Aiming", "AimAssist and SilentAura.", "Match")
		heading(page, "AimAssist", "left", "Turns your view toward the closest valid target while you hold a sword.")
		toggle(page, "AimAssist", "BwAim")
		toggle(page, "Click aim", "BwAimClick", "Only for half a second after each sword swing.")
		toggle(page, "Require mouse down", "BwAimMouse")
		toggle(page, "Strafe increase", "BwAimStrafe")
		pair(page, "Aim speed", "BwAimSpeedMin", "BwAimSpeedMax", 1, 20, tostring)
		UI.slider(page, "Smoothness", "BwAimSmooth", 1, 20, 1, tostring)
		UI.slider(page, "Distance", "BwAimDistance", 1, 30, 1, studs)
		UI.slider(page, "Shake", "BwAimShake", 0, 100, 1, tostring)
		UI.slider(page, "Max angle", "BwAimAngle", 1, 360, 1, function(v)
			return v .. " degrees"
		end)
		UI.segmented(page, "Target mode", "BwAimTarget", { "Angle", "Distance", "Health" })
		UI.segmented(page, "Target area", "BwAimArea", { "Center", "Head" })
		heading(page, "SilentAura", "right", "Attacks the nearest target in reach without turning you.")
		toggle(page, "SilentAura", "BwAura")
		toggle(page, "Also NPCs", "BwAuraNpcs")
		UI.slider(page, "Swing time", "BwAuraSwing", 0, 0.5, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Extra swing distance", "BwAuraExtra", 0, 6, 0.5, studs, "Where the swinging starts, before hits can land.")
		UI.slider(page, "Max angle", "BwAuraAngle", 1, 360, 1, function(v)
			return v .. " degrees"
		end)
		pair(page, "Air hit chance", "BwAuraAirMin", "BwAuraAirMax", 0, 100, percent)
		UI.segmented(page, "Target mode", "BwAuraTarget", { "Health", "Distance", "Angle" })
		toggle(page, "Require mouse down", "BwAuraMouse")
		toggle(page, "Swing only", "BwAuraSwingOnly")
		toggle(page, "Show target", "BwAuraShow")
		toggle(page, "Limit to items", "BwAuraItems", "Only with the sword in hand.")
		local hits = UI.kv(page, "Aura hits sent / landed / farthest")
		live(function()
			hits.Text = ("%d / %d / %.1f studs"):format(BW.state.auraHits or 0, BW.state.auraLanded or 0, BW.state.auraFarthest or 0)
		end)
		failures(page, { "BwAim", "BwAura" })
	end
	do
		local page = makePage("Blatant", "Movement and the things a spectator would notice.", "Match")
		heading(page, "Sprinting", "left")
		toggle(page, "NoSlow", "BwNoSlow", "Prevents you from being slowed down.")
		toggle(page, "KeepSprint", "BwKeepSprint", "Lets you sprint with a speed potion.")
		heading(page, "Speed", "left", "Blatant moves you forward every frame; Legit raises your speed through the game's own speed system.")
		toggle(page, "Speed", "BwSpeed")
		UI.segmented(page, "Mode", "BwSpeedMode", { "Blatant", "Legit" })
		UI.slider(page, "Speed", "BwSpeedValue", 1, 23, 1, studs)
		toggle(page, "Wall check", "BwSpeedWall")
		toggle(page, "AutoJump", "BwSpeedJump", "Jumps while an enemy is near.")
		toggle(page, "Always jump", "BwSpeedAlwaysJump")
		heading(page, "Fly", "right", "Space goes up, Left Shift goes down.")
		toggle(page, "Fly", "BwFly")
		UI.slider(page, "Speed", "BwFlySpeed", 1, 23, 1, studs)
		UI.slider(page, "Vertical speed", "BwFlyVertical", 1, 150, 1, studs)
		toggle(page, "Wall check", "BwFlyWall")
		toggle(page, "TP down", "BwFlyTpDown", "Touches the ground under you every 1.7 s so the server does not count you as in the air too long.")
		heading(page, "Breaking and cannons", "right")
		toggle(page, "FastBreak", "BwFastBreak", "Decreases the block hit cooldown.")
		UI.slider(page, "Break speed", "BwFastBreakSpeed", 0, 0.3, 0.01, function(v)
			return v .. " s"
		end)
		toggle(page, "Bed check", "BwFastBreakBed", "No faster while breaking a bed.")
		toggle(page, "Blacklist beehive", "BwFastBreakHive")
		toggle(page, "CannonSpeed", "BwCannon", "Makes you go faster with a cannon.")
		UI.slider(page, "Cannon speed", "BwCannonSpeed", 1, 400, 5, studs)
		toggle(page, "AntiVoidFlag", "BwAntiVoidFlag", "Takes your character back when the server pulls you back over the void, and puts you on the nearest edge.")
		heading(page, "Jumping", "left")
		toggle(page, "HighJump", "BwHighJump", "Lets you jump higher.")
		UI.segmented(page, "HighJump mode", "BwHighJumpMode", { "Impulse", "Velocity", "CFrame", "Instant" })
		UI.slider(page, "HighJump velocity", "BwHighJumpVelocity", 1, 150, 1, studs)
		toggle(page, "Auto disable", "BwHighJumpOnce", "Jumps once and turns itself off; otherwise every jump is boosted while you hold Space.")
		toggle(page, "InfiniteJump", "BwInfJump", "Lets you jump again while in the air.")
		UI.segmented(page, "InfiniteJump mode", "BwInfJumpMode", { "Jump", "Velocity" })
		toggle(page, "InfiniteJump TP down", "BwInfJumpTpDown")
		toggle(page, "AntiFall", "BwAntiFall", "Prevents you from falling from lethal heights.")
		UI.segmented(page, "AntiFall mode", "BwAntiFallMode", { "Teleport", "Collide", "Velocity" })
		toggle(page, "Spider", "BwSpider", "Lets you climb straight up walls by walking into them.")
		UI.segmented(page, "Spider mode", "BwSpiderMode", { "Velocity", "Impulse", "CFrame", "Part" })
		UI.slider(page, "Spider speed", "BwSpiderSpeed", 0, 100, 1, studs)
		toggle(page, "Climb state", "BwSpiderClimb", "Puts your character in the climbing state while going up.")
		toggle(page, "NoFall", "BwNoFall", "Prevents taking fall damage.")
		heading(page, "ProjectileAura", "right", "Shoots people around you with the bow or other launcher you carry.")
		toggle(page, "ProjectileAura", "BwProjAura")
		UI.slider(page, "Range", "BwProjAuraRange", 1, 300, 1, studs)
		UI.segmented(page, "Target part", "BwProjAuraPart", { "Root", "Head" })
		toggle(page, "Wall check", "BwProjAuraWalls")
		toggle(page, "AFK check", "BwProjAuraAfk")
		local shots = UI.kv(page, "Shots sent / accepted / landed")
		live(function()
			shots.Text = ("%d / %d / %d"):format(BW.state.shots or 0, BW.state.shotsAccepted or 0, BW.state.shotsLanded or 0)
		end)
		toggle(page, "ProjectileAimbot", "BwProjAim", "Aims your own projectiles at the target for you.")
		UI.slider(page, "Aimbot FOV", "BwProjAimFov", 1, 1000, 1, function(v)
			return v .. " px"
		end, "How far from your crosshair a target can be on screen.")
		UI.slider(page, "Aimbot range", "BwProjAimRange", 1, 1000, 1, studs)
		UI.segmented(page, "Aimbot target part", "BwProjAimPart", { "Root", "Head" })
		heading(page, "HitBoxes", "right", "Makes enemies easier to hit with your own swings.")
		toggle(page, "HitBoxes", "BwHitBoxes")
		UI.segmented(page, "HitBoxes mode", "BwHitBoxesMode", { "Sword", "Player" })
		UI.slider(page, "Expand", "BwHitBoxesExpand", 0, 14.4, 0.1, studs)
		toggle(page, "Show box", "BwHitBoxesShow", "Player mode: draws the bigger box on every enemy.")
		failures(page, { "BwNoSlow", "BwKeepSprint", "BwSpeed", "BwFly", "BwFastBreak", "BwCannon", "BwAntiVoidFlag", "BwHighJump", "BwInfJump", "BwHitBoxes", "BwSpider", "BwNoFall", "BwAntiFall", "BwProjAura", "BwProjAim" })
	end
	do
		local page = makePage("Killaura", "Attacks players around you.", "Match")
		heading(page, "Killaura", "left")
		toggle(page, "Killaura", "BwKillaura")
		toggle(page, "Also NPCs", "BwKillauraNpcs")
		UI.slider(page, "Swing range", "BwKillauraSwing", 1, 40, 1, studs)
		UI.slider(page, "Attack range", "BwKillauraAttack", 1, 19, 0.5, studs, "Maximum distance to attack a target.")
		UI.slider(page, "Max angle", "BwKillauraAngle", 1, 360, 1, function(v)
			return v .. " degrees"
		end)
		pair(page, "Air hit chance", "BwKillauraAirMin", "BwKillauraAirMax", 0, 100, percent)
		UI.slider(page, "Swing time from", "BwKillauraSwingMin", 0.11, 2, 0.01, function(v)
			return v .. " s"
		end, "Seconds between swing animations.")
		UI.slider(page, "Swing time to", "BwKillauraSwingMax", 0.11, 2, 0.01, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Attack speed", "BwKillauraSpeed", 0, 1, 0.01, function(v)
			return v .. " s"
		end, "Extra wait between hits; the fastest is one hit every 0.29 s.")
		UI.segmented(page, "Target mode", "BwKillauraTarget", { "Distance", "Health", "Angle" })
		heading(page, "Conditions", "right")
		toggle(page, "Require mouse down", "BwKillauraMouse")
		toggle(page, "AFK check", "BwKillauraAfk", "Stops after 30 seconds without input.")
		toggle(page, "No swing", "BwKillauraNoSwing")
		toggle(page, "Face target", "BwKillauraFace", "Turns your character toward the target it attacks.")
		toggle(page, "Limit to items", "BwKillauraItems", "Only attacks when the sword is held.")
		toggle(page, "Swing only", "BwKillauraSwingOnly", "Only attacks while you are swinging yourself.")
		toggle(page, "Show target", "BwKillauraShow")
		local hits = UI.kv(page, "Hits sent / landed / farthest / kills")
		live(function()
			hits.Text = ("%d / %d / %.1f / %d"):format(BW.state.killHits or 0, BW.state.killLanded or 0, BW.state.killFarthest or 0, BW.state.kills or 0)
		end)
		failures(page, { "BwKillaura" })
	end
	do
		local page = makePage("Utility", "Building and match helpers.", "Match")
		heading(page, "Scaffold", "left", "Helps you make bridges: blocks appear under you as you walk.")
		toggle(page, "Scaffold", "BwScaffold")
		UI.slider(page, "Expand", "BwScaffoldExpand", 1, 6, 1, tostring)
		toggle(page, "Tower", "BwScaffoldTower", "Goes up while you hold jump.")
		toggle(page, "Downwards", "BwScaffoldDown", "Hold Left Shift to build one layer lower.")
		toggle(page, "Diagonal", "BwScaffoldDiagonal")
		toggle(page, "Limit to items", "BwScaffoldItems", "Only while a block is in your hand.")
		toggle(page, "Require mouse down", "BwScaffoldMouse")
		local placed = UI.kv(page, "Blocks placed")
		live(function()
			placed.Text = tostring(BW.state.blocksPlaced or 0)
		end)
		heading(page, "Items", "left")
		toggle(page, "PickUpRange", "BwPickUp", "Picks up items from a farther distance.")
		UI.slider(page, "Pick-up range", "BwPickUpRange", 1, 10, 1, studs)
		toggle(page, "Feet check", "BwPickUpFeet")
		toggle(page, "AutoVoidDrop", "BwVoidDrop", "Drops your iron, diamonds, emeralds and gold when you fall into the void.")
		toggle(page, "Owl check", "BwVoidDropOwl", "Keeps your items while an owl is carrying you.")
		toggle(page, "Reset", "BwVoidDropReset", "Resets your character right after the drop.")
		toggle(page, "Pearl check", "BwVoidDropPearl", "Keeps your items while you carry a telepearl.")
		heading(page, "Safety", "right")
		toggle(page, "AntiSuffocate", "BwAntiSuffocate", "Lifts you out when you are stuck inside blocks.")
		toggle(page, "Anti-AFK", "BwAntiAfk", "Lets you stay in the game without getting kicked for idling.")
		toggle(page, "InfiniteKrystal", "BwKrystal", "Keeps Krystal's skating momentum maxed out.")
		toggle(page, "Kit check", "BwKrystalKit", "Only while you play Krystal.")
		heading(page, "Queue", "right")
		toggle(page, "AutoQueue", "BwAutoQueue", "In the lobby: joins the queue for the chosen mode.")
		failures(page, { "BwScaffold", "BwAutoQueue", "BwPickUp", "BwVoidDrop", "BwAntiSuffocate", "BwAntiAfk", "BwKrystal" })
	end
	do
		local page = makePage("Fishing", "Plays the fishing bar for you.", "Play")
		heading(page, "Fishing bar", "left", "The same bar is used by the Fisherman kit and by ice fishing in the winter event.")
		toggle(page, "Play the bar", "BwFishPlay", "Holds and lets go of the left mouse button so your bar stays over the fish. Nothing is sent to the game by this script; the game reports the catch itself, as when you play by hand.")
		toggle(page, "Press Catch Fish in range", "BwFishCatch", "Ice fishing: when you stand within reach of a fishing spot, its Catch Fish prompt is pressed for you. You still walk to the spots yourself.")
		UI.slider(page, "Keep the fish at", "BwFishAim", 20, 80, 5, function(v)
			return v .. "% of your bar"
		end)
		heading(page, "Now", "right")
		local now = UI.infoLine(page, 20)
		local rounds = UI.kv(page, "Rounds: caught / lost")
		local share = UI.kv(page, "Fish inside your bar")
		UI.button(page, "Practice round", function()
			local ok = BW.practice()
			if not ok then
				UI.toast("Fishing", "The practice round could not start here.", 3)
			end
		end)
		UI.hint(page, "A practice round is the game's own bar on your screen only: nothing is caught and nothing is told to the server.")
		local last = UI.infoLine(page, 54)
		live(function()
			local bar = BW.bar
			now.Text = bar.frame and (bar.holding and "Round on: holding" or "Round on: letting go") or "No round on screen"
			rounds.Text = ("%d / %d"):format(BW.state.won, BW.state.lost)
			share.Text = BW.state.frames > 0 and (math.floor(100 * BW.state.insideFrames / BW.state.frames + 0.5) .. "% of this round") or "-"
			last.Text = BW.log[#BW.log] or ""
		end)
	end
	do
		local page = makePage("Winter games", "Helpers for the winter event's minigames.", "Play")
		heading(page, "Camera", "left")
		toggle(page, "Third person", "BwThirdPerson", "The event locks the camera into first person by setting the zoom limit to 0.5. This keeps the limit open so you can zoom out.")
		UI.slider(page, "Zoom out as far as", "BwZoom", 10, 100, 5, function(v)
			return v .. " studs"
		end)
		heading(page, "Lasers", "left", "Every laser's path and speed is in the game's own data, so the moment it reaches you is known ahead of time.")
		toggle(page, "Jump over lasers", "BwLaserJump", "Presses Space so you are at the top of your jump as the beam passes under you. You can still walk around; it only jumps.")
		toggle(page, "Float instead of jumping", "BwLaserFloat", "Holds you above each beam from just before it reaches you until just after it has gone, and lets you drop when no beam is near. Use this when jumps still get hit.")
		UI.slider(page, "Float above the beam by", "BwFloatHeight", 2, 12, 0.5, function(v)
			return v .. " studs"
		end)
		UI.slider(page, "Rise this long before a beam", "BwFloatBefore", 0.3, 1.5, 0.1, function(v)
			return v .. " s"
		end)
		UI.slider(page, "Jump earlier by", "BwLaserEarly", -100, 200, 10, function(v)
			return v .. " ms"
		end)
		local lasers = UI.kv(page, "Jumps or floats / beams passed / too low")
		local nextLaser = UI.kv(page, "Next beam in")
		UI.button(page, "Practice laser", function()
			if not BW.practiceLaser(30) then
				UI.toast("Lasers", "No character to try it on.", 3)
			end
		end)
		UI.hint(page, "A practice laser is drawn on your screen only and cannot hit you. It comes from where the camera is looking.")
		heading(page, "Color Block", "right", "Not yet proven: the game's code does not say how the colour is announced, so this goes by what appears on screen when the game starts. It marks nothing unless exactly one floor colour is named.")
		toggle(page, "Mark the wanted colour", "BwColorEsp")
		toggle(page, "Rescue me in Color Block", "BwRescueColor", "If you are falling with nothing under you when the other colours go, you are put on the nearest tile that is still solid. Those are the correct colour.")
		heading(page, "Fading Platforms", "right")
		toggle(page, "Rescue me from the void", "BwRescueFading", "If you are falling with nothing solid under you, you are put on the nearest platform that is still solid, untouched ones first.")
		heading(page, "Snowboarding", "right")
		toggle(page, "Go to the finish after the first finisher", "BwSnowFinish", "When the game announces the first player across the line, you are put where that player is: the finish line.")
		UI.button(page, "Go to the finish now", function()
			local ok, why = BW.snowFinishNow()
			if not ok then
				UI.toast("Snowboarding", tostring(why), 3)
			end
		end)
		UI.keybind(page, "Finish now key", "BwKeySnowFinish")
		UI.slider(page, "Wait before going", "BwSnowDelay", 0, 5, 0.5, function(v)
			return v .. " s"
		end)
		UI.hint(page, "These three move your character in one step. BedWars checks movement on its server, so a move may be pulled back, and it is the kind of thing its anti-cheat looks for. The log line under Now says each time whether the move was kept.")
		local moves = UI.kv(page, "Rescues / pulled back / finish moves")
		local onNow = UI.kv(page, "Minigame on now")
		live(function()
			moves.Text = ("%d / %d / %d"):format(BW.state.rescues or 0, BW.state.rescuesLost or 0, BW.state.finishMoves or 0)
			onNow.Text = tostring(BW.mini.names[BW.mini.type] or "none")
		end)
		local lastLine = UI.infoLine(page, 54)
		live(function()
			lastLine.Text = BW.log[#BW.log] or ""
		end)
		local colour = UI.infoLine(page, 54)
		live(function()
			lasers.Text = ("%d / %d / %d"):format((BW.state.laserJumps or 0) + (BW.state.laserFloats or 0), BW.state.laserPassed or 0, BW.state.laserLow or 0)
			nextLaser.Text = BW.lasers.eta and (("%.1f s"):format(BW.lasers.eta)) or "no lasers"
			local c = BW.color
			local floors = 0
			for _ in pairs(c.groups) do
				floors += 1
			end
			colour.Text = not c.on and "Color Block is not running." or (c.chosen and ("Marked: " .. tostring(c.chosen.word or c.chosen.name) .. "\nRead from " .. tostring(c.source)) or ("Running: " .. floors .. " floor colours seen, wanted colour not read yet."))
		end)
	end
end)()
