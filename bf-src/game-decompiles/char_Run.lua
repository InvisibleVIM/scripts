-- Decompiled with Potassium's decompiler.

local ContextActionService = game:GetService("ContextActionService");
game:GetService("UserInputService");
local MobileUIController = require(game.ReplicatedStorage.Controllers.UI.MobileUIController);
local AttributeCounter = require(game.ReplicatedStorage.Util.AttributeCounter);
local LocalPlayer = game.Players.LocalPlayer;

repeat
    task.wait(0.1);
until LocalPlayer.Character:FindFirstChild("CharacterReady");

local function handleAction(p1, p2, p3) -- Line: 11
    if p2 == Enum.UserInputState.Begin and p3.UserInputState == Enum.UserInputState.Begin then
        require(game.ReplicatedStorage.Global).SetRunning(not require(game.ReplicatedStorage.Global).Running);
    end;
end;

ContextActionService:UnbindAction("BoundActionRun");
ContextActionService:BindAction("BoundActionRun", handleAction, false, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonL3);
MobileUIController:UnbindContextButton("BoundActionRun");
local u4 = MobileUIController:CreateContextButton("BoundActionRun", handleAction);
local Vector2_new_ret = Vector2.new(428, 0);
local Vector2_new_ret2 = Vector2.new(535, 0);
local u5 = true;
AttributeCounter.connect(LocalPlayer, "FORCED_WALKING_STATE", function(p6) -- Line: 31
    -- upvalues: u5 (ref)
    require(game.ReplicatedStorage.Global).SetRunning(u5);
end);

require(game.ReplicatedStorage.Global).SetRunning = function(p7) -- Line: 35
    -- upvalues: u5 (ref), AttributeCounter (copy), LocalPlayer (copy), u4 (copy), Vector2_new_ret (copy), Vector2_new_ret2 (copy)
    u5 = p7;

    if AttributeCounter.get(LocalPlayer, "FORCED_WALKING_STATE") > 0 then
        p7 = false;
    end;

    require(game.ReplicatedStorage.Global).Running = p7;

    if u4 then
        u4.Button.Icon.ImageRectOffset = p7 and Vector2_new_ret or Vector2_new_ret2;
    end;
end;

require(game.ReplicatedStorage.Global).SetRunning(true);