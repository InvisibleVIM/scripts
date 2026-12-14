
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
