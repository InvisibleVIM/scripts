-- Decompiled with Potassium's decompiler.

local ContextActionService = game:GetService("ContextActionService");
local CollectionService = game:GetService("CollectionService");
local Character = game.Players.LocalPlayer.Character;
local MobileUIController = require(game.ReplicatedStorage.Controllers.UI.MobileUIController);

local function handleAction(p1, p2, p3) -- Line: 9
    -- upvalues: Character (copy)
    if p2 == Enum.UserInputState.Begin and (p3.UserInputState == Enum.UserInputState.Begin and Character:HasTag("Buso")) then
        game.ReplicatedStorage.Remotes.CommF_:InvokeServer("Buso");
    end;
end;

MobileUIController:UnbindContextButton("BoundActionBuso");
ContextActionService:UnbindAction("BoundActionBuso");
local u4 = nil;

local function instanceAdded(p5) -- Line: 20
    -- upvalues: Character (copy), u4 (ref), MobileUIController (copy), handleAction (copy), ContextActionService (copy)
    if p5 == Character then
        if u4 then
            u4:Disconnect();
            u4 = nil;
        end;

        if MobileUIController:CreateContextButton("BoundActionBuso", handleAction, Enum.KeyCode.J, Enum.KeyCode.DPadDown) then
            return;
        end;

        ContextActionService:BindAction("BoundActionBuso", handleAction, false, Enum.KeyCode.J, Enum.KeyCode.DPadDown);
    end;
end;

if Character:HasTag("Buso") then
    instanceAdded(Character);
else
    u4 = CollectionService:GetInstanceAddedSignal("Buso"):Connect(instanceAdded);
end;

local function reflectHasAura() -- Line: 43
    -- upvalues: Character (copy), MobileUIController (copy)
    local v6 = Character:FindFirstChild("HasBuso") ~= nil;
    local ContextButton = MobileUIController:GetContextButton("BoundActionBuso");

    if ContextButton then
        ContextButton:SetAttribute("Selected", v6);
    end;
end;

Character.ChildRemoved:Connect(reflectHasAura);
Character.ChildAdded:Connect(reflectHasAura);