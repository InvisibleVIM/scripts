-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local UtilityAlec = require(ReplicatedStorage.Modules.UtilityAlec);
local u2 = false;
local u3 = {};
local u4 = {
    ["Bunny Foot"] = "rbxassetid://72329636183848",
    ["Wolf Pelt"] = "rbxassetid://94253978594094",
    ["Arctic Fox Pelt"] = "rbxassetid://129593073643545",
    ["Alpha Wolf Pelt"] = "rbxassetid://122754315206242",
    ["Bear Pelt"] = "rbxassetid://88308590406676",
    ["Mammoth Tusk"] = "rbxassetid://120268446129289",
    ["Polar Bear Pelt"] = "rbxassetid://74115997642133",
    ["Scorpion Shell"] = "rbxassetid://129221527940078",
    ["Cultist King Antler"] = "rbxassetid://118917734469182",
    ["Boar Tusk"] = "rbxassetid://105683130300245",
    ["Blue Frog Leg"] = "rbxassetid://125502863187276"
};
local u5 = {};

function AttemptConsumePelt(u6)
    -- upvalues: Client (copy)
    print("wants to consume pelt", u6:GetFullName());
    u6.Parent = game.ReplicatedStorage.TempStorage;
    HighlightClosestPelt();
    BigGameParticles(u6);
    task.delay(2, function() -- Line: 39
        -- upvalues: u6 (copy)
        if u6.Parent ~= nil then
            u6.Parent = workspace.Items;
            HighlightClosestPelt();
        end;
    end);
    Client.Events.RequestBGHConsumePelt:FireServer(u6);
end;

function GetClosestPelt()
    -- upvalues: LocalPlayer (copy), Client (copy), u3 (copy), u5 (copy)
    local v7 = nil;
    local v8 = (1 / 0);

    if LocalPlayer.Character == nil then
        return;
    end;

    local CurrentlyEquipped = Client.InventoryHandler.GetCurrentlyEquipped();

    if not CurrentlyEquipped or CurrentlyEquipped.Name ~= "Hammer" then
        local Position = LocalPlayer.Character:GetPivot().Position;

        for i in pairs(u3) do
            if i.Parent == workspace.Items and (i.Name ~= "Mammoth Tusk" or (LocalPlayer:GetAttribute("ClassLevel") or 1) >= 3) then
                local v9 = u5[i.Name];

                if v9 and v9:GetAttribute("Complete") then
                    print("remove from list", i);
                    u3[i] = nil;
                else
                    local Magnitude = (Position - i:GetPivot().Position).Magnitude;

                    if Magnitude < v8 then
                        v7 = i;
                        v8 = Magnitude;
                    end;
                end;
            end;
        end;

        return v7, v8;
    end;
end;

function HighlightClosestPelt()
    task.spawn(function() -- Line: 88
        local BigGameHunterHighlight = workspace:WaitForChild("Highlights"):WaitForChild("BigGameHunterHighlight");
        local v10, v11 = GetClosestPelt();
        local v12 = nil;

        if v10 then
            if v11 > 8 then
                v10 = v12;
            end;
        else
            v10 = v12;
        end;

        if v10 ~= CurrentFocus then
            if v10 then
                BigGameHunterHighlight.Adornee = v10;
                BigGameHunterHighlight.Enabled = true;
                Prompt.Enabled = true;
            else
                BigGameHunterHighlight.Adornee = nil;
                BigGameHunterHighlight.Enabled = false;
                Prompt.Enabled = false;
            end;
        end;

        if v10 then
            Attachment.WorldCFrame = v10:GetPivot();
        end;

        CurrentFocus = v10;
    end);
end;

function LoopCheckClosestPelt()
    task.spawn(function() -- Line: 117
        while true do
            HighlightClosestPelt();
            task.wait(1);
        end;
    end);
end;

function CreatePrompt()
    local Attachment2 = Instance.new("Attachment");
    Attachment2.Parent = workspace.Terrain;
    Attachment = Attachment2;
    local ProximityPrompt = Instance.new("ProximityPrompt");
    ProximityPrompt.MaxActivationDistance = 8;
    ProximityPrompt.ActionText = "Consume";
    ProximityPrompt.HoldDuration = 0.5;
    ProximityPrompt.Enabled = false;
    ProximityPrompt.Parent = Attachment2;
    ProximityPrompt.RequiresLineOfSight = false;
    Prompt = ProximityPrompt;
    ProximityPrompt.Triggered:Connect(function() -- Line: 139
        print("consume", CurrentFocus);
        AttemptConsumePelt(CurrentFocus);
    end);
end;

function PeltAdded(p13)
    -- upvalues: u5 (copy), u3 (copy)
    local v14 = u5[p13.Name];

    if not v14 or v14:GetAttribute("Complete") ~= nil then
        print("don\'t add", p13);

        return;
    end;

    u3[p13] = true;
    print("add", p13);
end;

function PeltRemoved(p15)
    -- upvalues: u3 (copy)
    u3[p15] = nil;
end;

function LoadPelts()
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("BigGameHunterPelt", PeltAdded, PeltRemoved);
end;

function EnableClass()
    -- upvalues: u2 (ref), u4 (copy), UtilityAlec (copy), LocalPlayer (copy), u5 (copy)
    if u2 then
        return;
    end;

    u2 = true;
    local v16 = {};

    for _, v in pairs(u4) do
        table.insert(v16, v);
    end;

    UtilityAlec.preload(v16);
    task.spawn(function() -- Line: 173
        -- upvalues: LocalPlayer (ref), u5 (ref)
        local PeltList = LocalPlayer:WaitForChild("PeltList");

        for _, child in pairs(PeltList:GetChildren()) do
            u5[child.Name] = child;
        end;

        CreatePrompt();
        LoadPelts();
        LoopCheckClosestPelt();
    end);
end;

function BigGameParticles(p17)
    -- upvalues: Client (copy), LocalPlayer (copy), ReplicatedStorage (copy), u4 (copy)
    Client.Sound.Play("BigGame", {
        Duplicate = true
    });

    if not (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")) then
        return;
    end;

    for _, child in pairs(ReplicatedStorage.Assets.Particles.PeltConsumed.HumanoidRootPart:GetChildren()) do
        local v18 = child:Clone();

        if LocalPlayer.Character.HumanoidRootPart:FindFirstChild("RootAttachment") then
            v18.Parent = LocalPlayer.Character.HumanoidRootPart.RootAttachment;

            if v18:IsA("ParticleEmitter") then
                v18:Emit(v18:GetAttribute("EmitCount"));
            end;

            if v18:FindFirstChild("Pelt") then
                v18.Pelt.Texture = u4[p17.Name] or "rbxassetid://94253978594094";
                v18.Pelt:Emit(v18:GetAttribute("EmitCount"));
            end;
        end;
    end;
end;

Client.Events.BigGameParticles:Connect(function(p19) -- Line: 207
    BigGameParticles(p19);
end);

function v1.Init() -- Line: 212
    -- upvalues: LocalPlayer (copy)
    local function check() -- Line: 213
        -- upvalues: LocalPlayer (ref)
        if LocalPlayer:GetAttribute("Class") == "Big Game Hunter" then
            EnableClass();
        end;
    end;

    LocalPlayer:GetAttributeChangedSignal("Class"):Connect(check);
    LocalPlayer:GetAttributeChangedSignal("ClassLevel"):Connect(check);

    if LocalPlayer:GetAttribute("Class") == "Big Game Hunter" then
        EnableClass();
    end;
end;

return v1;