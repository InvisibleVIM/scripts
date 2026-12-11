-- Humiliation badge: die on your own Bear Traps. Run LAST in a run (solo death ends it).
-- Verified live: a trap bites ~6 s after being armed, only when WALKED onto, for 3 through
-- armour; health comes back 0.3/s once 6 s pass without damage. So eight traps in a ring,
-- bitten one after another and re-armed behind, about 2 damage a second.
local N = shared.NinetyNineNights
local C = getgenv().NinetyNineNightsConfig
local lp = game.Players.LocalPlayer
local BADGE = 1578027557968563
local function note(text)
	pcall(N.history, "HUMILIATION: " .. text)
end
local function has()
	local ok, value = pcall(function()
		return game:GetService("BadgeService"):UserHasBadgeAsync(lp.UserId, BADGE)
	end)
	return ok and value
end
if has() then
	note("already held")
	return
end
local traps = {}
for _, piece in ipairs(workspace.Structures:GetChildren()) do
	if piece.Name == "Bear Trap" and piece:GetAttribute("BuiltBy") == lp.UserId then
		traps[#traps + 1] = piece
	end
end
if #traps == 0 then
	note("no trap of mine stands")
	return
end
-- the run that follows a death is the Vegetarian one
if getgenv().N99NextRun then
	for key, value in pairs(getgenv().N99NextRun) do
		C[key] = value
	end
end
C.N99Auto = false
task.wait(1.5)
local character = lp.Character
local hum = character and character:FindFirstChildOfClass("Humanoid")
local root = character and character:FindFirstChild("HumanoidRootPart")
if not (hum and root) then
	C.N99Auto = true
	note("no character")
	return
end
for _, trap in ipairs(traps) do
	N.send("RequestSetTrap", trap)
end
N.noCatch = os.clock() + 900
N.hover(traps[1]:GetPivot().Position + Vector3.new(10, 8, 0))
task.wait(7)
N.hoverFree = false
N.land()
local armed, started, bites, from = {}, os.clock(), 0, hum.Health
for _, trap in ipairs(traps) do
	armed[trap] = os.clock() - 7
end
note(("starting on %d traps at %d health"):format(#traps, from))
while hum.Health > 0 and os.clock() - started < 600 and shared.NinetyNineNights == N do
	-- something hostile close: up and away, this death must be the trap's
	local foe
	for _, enemy in ipairs(N.enemies(28)) do
		if enemy.model.Name ~= "Bunny" and not enemy.model.Name:find("Kid", 1, true) then
			foe = enemy
			break
		end
	end
	if foe then
		N.hover(root.Position + Vector3.new(0, 40, 0))
		task.wait(3)
		N.hoverFree = false
	else
		local pick
		for _, trap in ipairs(traps) do
			if trap.Parent and os.clock() - armed[trap] >= 6.5 and (not pick or armed[trap] < armed[pick]) then
				pick = trap
			end
		end
		if pick then
			if not pick:GetAttribute("TrapSet") then
				N.send("RequestSetTrap", pick)
				armed[pick] = os.clock()
			else
				local at = pick:GetPivot().Position
				local before = hum.Health
				character:PivotTo(CFrame.new(at + Vector3.new(5, 3.2, 0)))
				task.wait(0.15)
				hum:MoveTo(at)
				local waited = os.clock()
				while pick:GetAttribute("TrapSet") and hum.Health > 0 and os.clock() - waited < 1.6 do
					task.wait(0.05)
				end
				if hum.Health < before then
					bites += 1
				end
				N.send("RequestSetTrap", pick)
				armed[pick] = os.clock()
			end
		else
			task.wait(0.2)
		end
	end
end
task.wait(2)
local got = has()
note(("ended: health %d after %d bites in %d s; badge %s"):format(hum.Health, bites, os.clock() - started, tostring(got)))
if hum.Health > 0 then
	C.N99Auto = true
end
return got
