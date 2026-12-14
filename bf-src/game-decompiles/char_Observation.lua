-- Decompiled with Potassium's decompiler.

local ContextActionService = game:GetService("ContextActionService");
local CollectionService = game:GetService("CollectionService");
local LocalPlayer = game.Players.LocalPlayer;
local Character = LocalPlayer.Character;
local Humanoid = Character:WaitForChild("Humanoid");
local MobileUIController = require(game.ReplicatedStorage.Controllers.UI.MobileUIController);
local DisableKen = game.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DisableKen");
local VisionRadius = LocalPlayer:WaitForChild("VisionRadius");
local ObservationManager = require(game.ReplicatedStorage.ObservationManager);
local Anims = require(game.ReplicatedStorage.Util.Anims);
local u1 = ObservationManager.new(game.Players.LocalPlayer);
require(game.ReplicatedStorage.Global).OM = u1;
Humanoid.Died:Connect(function() -- Line: 20
    -- upvalues: u1 (copy)
    u1:destroy();
end);
local u2 = 0;

if require(game.ReplicatedStorage.Global).connection then
    require(game.ReplicatedStorage.Global).connection:Disconnect();
end;

require(game.ReplicatedStorage.Global).connection = DisableKen.OnClientEvent:Connect(function() -- Line: 29
    -- upvalues: u2 (ref), u1 (copy), MobileUIController (copy)
    u2 = tick() + 5;
    u1:setActive(false);
    u1.radius = 0;
    local ContextButton = MobileUIController:GetContextButton("BoundActionKen");

    if ContextButton then
        ContextButton:SetAttribute("Selected", false);
    end;
end);

local function handleAction(p3, p4, p5) -- Line: 39
    -- upvalues: u1 (copy), Character (copy), Humanoid (copy), u2 (ref), MobileUIController (copy)
    if not u1.active and Character:FindFirstChild("KenDisabled") then
        return;
    end;

    if p4 == Enum.UserInputState.Begin and (p5.UserInputState == Enum.UserInputState.Begin and (Humanoid.Health > 0 and tick() - u2 > 0.4)) then
        u2 = tick();
        u1.radius = 0;
        u1:setActive(not u1.active);
        game.ReplicatedStorage.Remotes.CommE:FireServer("Ken", u1.active);
        local ContextButton = MobileUIController:GetContextButton(p3);

        if ContextButton then
            ContextButton:SetAttribute("Selected", u1.active);
        end;
    end;
end;

MobileUIController:UnbindContextButton("BoundActionKen");
ContextActionService:UnbindAction("BoundActionKen");

local function refreshDodgeInfo() -- Line: 59
    -- upvalues: LocalPlayer (copy), MobileUIController (copy), u1 (copy)
    local v6 = LocalPlayer:GetAttribute("KenMaxDodges") or 8;
    local v7 = LocalPlayer:GetAttribute("KenDodgesLeft") or v6;
    local ContextButton = MobileUIController:GetContextButton("BoundActionKen");
    local v8 = ContextButton and ContextButton:FindFirstChild("DodgesLeftLabel");

    if v8 then
        v8.Text = string.format("%s/%s", v7, v6);
        v8.TextLabel.Text = v8.Text;
        v8.Visible = u1.active;
    end;
end;

local u9 = nil;

local function instanceAdded(p10) -- Line: 75
    -- upvalues: Character (copy), u9 (ref), Anims (copy), MobileUIController (copy), handleAction (copy), refreshDodgeInfo (copy), LocalPlayer (copy), ContextActionService (copy)
    if p10 == Character then
        if u9 then
            u9:Disconnect();
            u9 = nil;
        end;

        for i = 1, 2 do
            Anims:Preload("Instinct" .. i .. "_" .. 1);
            Anims:Preload("Instinct" .. i .. "_" .. 2);
            Anims:Preload("Instinct" .. i .. "_" .. 3);
            local _ = i;
        end;

        local v11 = MobileUIController:CreateContextButton("BoundActionKen", handleAction, Enum.KeyCode.DPadLeft, Enum.KeyCode.E);

        if v11 then
            if v11:FindFirstChild("DodgesLeftLabel") then
                refreshDodgeInfo();
                LocalPlayer:GetAttributeChangedSignal("KenDodgesLeft"):Connect(refreshDodgeInfo);
                LocalPlayer:GetAttributeChangedSignal("KenMaxDodges"):Connect(refreshDodgeInfo);
                v11:GetAttributeChangedSignal("Selected"):Connect(refreshDodgeInfo);
            end;
        else
            ContextActionService:BindAction("BoundActionKen", handleAction, false, Enum.KeyCode.DPadLeft, Enum.KeyCode.E);
        end;
    end;
end;

if Character:HasTag("Ken") then
    instanceAdded(Character);
else
    u9 = CollectionService:GetInstanceAddedSignal("Ken"):Connect(instanceAdded);
end;

function game.ReplicatedStorage.Events.IsObservationActive.OnInvoke() -- Line: 109
    -- upvalues: u1 (copy)
    return u1.active;
end;

while task.wait(0.3) and (Humanoid.Health > 0 and Character:IsDescendantOf(workspace)) do
    u1.radius = math.clamp(u1.radius + VisionRadius.Value * 0.2, 0, VisionRadius.Value);
    u1:refresh();

    if u1.active and Character:FindFirstChild("KenDisabled") then
        u1:setActive(false);
    end;
end;

u1:destroy();