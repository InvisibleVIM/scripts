if not game:IsLoaded() then game.Loaded:Wait() end
game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
task.wait(1)
pcall(function() loadstring(readfile("Potent/KitPVPToolkit.lua"))() end)
pcall(function() loadstring(readfile("Potent/watch.lua"))() end)
pcall(queue_on_teleport, readfile("Potent/boot.lua"))
