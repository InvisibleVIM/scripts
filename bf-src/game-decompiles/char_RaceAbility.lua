-- Decompiled with Potassium's decompiler.

local ContextActionService = game:GetService("ContextActionService");
local LocalPlayer = game.Players.LocalPlayer;
local Character = LocalPlayer.Character;
local Humanoid = Character:WaitForChild("Humanoid");
local MobileUIController = require(game.ReplicatedStorage.Controllers.UI.MobileUIController);

local function find() -- Line: 9
    -- upvalues: LocalPlayer (copy), Character (copy)
    for _, v in { "Last Resort", "Agility", "Water Body", "Heavenly Blood", "Heightened Senses", "Energy Core", "Primordial Reign" } do
        if LocalPlayer.Backpack:FindFirstChild(v) or Character:FindFirstChild(v) then
            return true;
        end;
    end;
end;

if not find() then
    repeat
        LocalPlayer.Backpack.ChildAdded:Wait();
    until find();
end;

local function handleAction(p1, p2, p3) -- Line: 20
    -- upvalues: Humanoid (copy)
    if p2 == Enum.UserInputState.Begin and (p3.UserInputState == Enum.UserInputState.Begin and Humanoid.Health > 0) then
        game.ReplicatedStorage.Remotes.CommE:FireServer("ActivateAbility");
    end;
end;

MobileUIController:UnbindContextButton("BoundActionRaceAbility");
ContextActionService:UnbindAction("BoundActionRaceAbility");
local v4 = MobileUIController:CreateContextButton("BoundActionRaceAbility", handleAction, Enum.KeyCode.T, Enum.KeyCode.DPadUp);

if v4 then
    v4:SetAttribute("NonToolButton", true);

    return;
end;

ContextActionService:BindAction("BoundActionRaceAbility", handleAction, false, Enum.KeyCode.T, Enum.KeyCode.DPadUp);