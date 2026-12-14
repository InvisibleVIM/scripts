-- Reload the minigame helpers from the executor workspace and keep surviving teleports.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
task.wait(5)
loadstring(readfile("Potent/MinigameRecorder.lua"), "MinigameRecorder")()
loadstring(readfile("Potent/MinigameHelpers.lua"), "MinigameHelpers")()
if isfile("Potent/MinigameAutopilot.lua") then
	loadstring(readfile("Potent/MinigameAutopilot.lua"), "MinigameAutopilot")()
end
local queue = queue_on_teleport or queueonteleport
if queue then
	queue('loadstring(readfile("Potent/Loader.lua"), "PotentLoader")()')
end
