-- Decompiled with Potassium's decompiler.

local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local Random_new_ret = Random.new();
local TweenService = game:GetService("TweenService");
local u2 = 0;

function FadeBack(p3)
    -- upvalues: Client (copy), TweenService (copy)
    local CaveFadeScreen = Client.Interface.CaveFadeScreen;
    local v4 = p3 or 0.5;
    TweenService:Create(CaveFadeScreen, TweenInfo.new(v4), {
        BackgroundTransparency = 1
    }):Play();
    task.wait(v4 + 0.1);
    CaveFadeScreen.Visible = false;
end;

function FadeToColour(p5, p6: number)
    -- upvalues: Client (copy), u2 (ref), TweenService (copy)
    local CaveFadeScreen = Client.Interface.CaveFadeScreen;
    CaveFadeScreen.BackgroundTransparency = 1;
    CaveFadeScreen.BackgroundColor3 = p5;
    CaveFadeScreen.Visible = true;
    u2 = u2 + 1;
    TweenService:Create(CaveFadeScreen, TweenInfo.new(p6 or 0.5), {
        BackgroundTransparency = 0
    }):Play();
end;

function Rand(p7, p8)
    -- upvalues: Random_new_ret (copy)
    return p7 + Random_new_ret:NextNumber() * (p8 - p7);
end;

function AnimateDetonator(u9: userdata)
    -- upvalues: Client (copy), Random_new_ret (copy)
    u9:SetAttribute("Detonated", true);
    print("KABOOOOOM");
    task.delay(8, function() -- Line: 52
        -- upvalues: u9 (copy)
        u9:Destroy();
    end);
    local Rockfall = u9.Rockfall;
    local PrimaryPart = Rockfall.PrimaryPart;

    if PrimaryPart:FindFirstChild("ArmSound") then
        PrimaryPart.ArmSound:Play();
    end;

    task.wait(0.75);

    if PrimaryPart:FindFirstChild("ExplodeSound") then
        PrimaryPart.ExplodeSound:Play();
    end;

    Client.Utility.RunParticles(PrimaryPart);
    Client.CamShake.ShakeOnce(5, 25, 0.1, 0.4);
    local Position = PrimaryPart.Position;

    for _, child in pairs(Rockfall:GetChildren()) do
        if child.Name == "Rock" then
            local v10 = child;

            for i = 1, Random_new_ret:NextInteger(3, 5) do
                local u11 = v10:Clone();
                u11.Size = v10.Size * Rand(0.1, 0.35);
                local CFrame = v10.CFrame;
                local v12 = Rand(-2, 2);
                local v13 = Rand(-2, 2);
                u11.CFrame = CFrame + Vector3.new(v12, v13, Rand(-2, 2));
                u11.Anchored = false;
                u11.Parent = workspace.Particles;
                u11:ApplyImpulse((u11.Position - Position).Unit * Random_new_ret:NextInteger(250, 280) * u11:GetMass());
                task.delay(Rand(5, 7), function() -- Line: 85
                    -- upvalues: u11 (copy)
                    u11:Destroy();
                end);
                local _ = i;
            end;

            v10:Destroy();
        end;
    end;
end;

Client.Events.AnimateCaveDetonator:Connect(AnimateDetonator);

function LocalAnimateDetonator(p14: userdata)
    -- upvalues: Client (copy)
    if p14:GetAttribute("LeverPushed") == nil then
        p14:SetAttribute("LeverPushed", true);
        local Lever = p14.Detonator.Lever;
        local Pivot = Lever:GetPivot();
        Client.TweenModule.new(function(p15) -- Line: 104
            -- upvalues: Pivot (copy), Lever (copy)
            Lever:PivotTo(Pivot - Vector3.new(0, 2 * p15, 0));
        end, 0.15):Play();
    end;

    print("click");
    local ProximityInteraction = p14.PrimaryPart.ProximityAttachment.ProximityInteraction;
    ProximityInteraction.Enabled = false;
    task.delay(10, function() -- Line: 115
        -- upvalues: ProximityInteraction (copy)
        if ProximityInteraction.Parent then
            ProximityInteraction.Enabled = true;
        end;
    end);
end;

function u1.TriggerDetonator(p16: userdata) -- Line: 122
    -- upvalues: Client (copy)
    if p16:GetAttribute("Detonated") then
        return;
    end;

    if not p16.Parent:GetAttribute("Unlocked") then
        return;
    end;

    LocalAnimateDetonator(p16);
    Client.Events.RequestDetonateCaveEntrance:FireServer(p16);
end;

function u1.PopUpWarning() -- Line: 136
    -- upvalues: Client (copy)
    Client.PopUpUI.AddPopUp("You won\'t be able to re-enter until everyone else leaves. Are you sure?", "warning", 9);
end;

function u1.TeleportTo(u17: string) -- Line: 142
    -- upvalues: LocalPlayer (copy), Client (copy), u1 (copy)
    if LocalPlayer:GetAttribute("CaveTeleporting") then
        return;
    end;

    if workspace:GetAttribute("CaveResetting") or workspace:GetAttribute("CavesLocked") then
        Client.PopUpUI.AddPopUp("Caves are currently locked", "warning");

        return;
    end;

    if LocalPlayer:GetAttribute("LastCaveExit") and LocalPlayer:GetAttribute("LastCaveExit") > (workspace:GetAttribute("LastCaveReset") or 0) then
        Client.PopUpUI.AddPopUp("You can\'t re-enter an active cave", "warning");

        return;
    end;

    local Attribute = workspace:GetAttribute("CaveTeleport_" .. u17);

    if not Attribute then
        Client.PopUpUI.AddPopUp("This cave section is blocked", "warning");

        return;
    end;

    if string.sub(u17, 1, 4) == "Exit" and (Attribute.Position * Vector3.new(1, 0, 1)).Magnitude > (workspace:GetAttribute("MapRange") or 100) then
        Client.PopUpUI.AddPopUp("You have not expanded the fire enough yet", "warning");

        return;
    end;

    if string.sub(u17, 1, 4) == "Exit" and LocalPlayer:GetAttribute("CaveExitWarning") == nil then
        LocalPlayer:SetAttribute("CaveExitWarning", true);
        u1.PopUpWarning();

        return;
    end;

    LocalPlayer:SetAttribute("CaveTeleporting", true);
    local v18;

    if string.sub(u17, 1, 4) == "Exit" then
        v18 = Client.TeleportingClient.AnimateTeleportScreen({
            CoverType = "Forest",
            FadeDelay = 0,
            FadeDuration = 0.5,
            PreloadLighting = "Forest",
            FadeColour = Color3.fromRGB(255, 255, 255)
        });
    else
        v18 = Client.TeleportingClient.AnimateTeleportScreen({
            CoverType = "Cave",
            FadeDelay = 0,
            FadeDuration = 0.5,
            PreloadLighting = "Cave"
        });
    end;

    local u19 = nil;
    task.spawn(function() -- Line: 214
        -- upvalues: u19 (ref), Client (ref), u17 (copy)
        local v20 = workspace:GetServerTimeNow() + 0.5;
        u19 = Client.Events.RequestCaveTeleport:InvokeServer(u17, v20);
    end);
    task.wait(0.9);

    if not u19 then
        local v21 = 0;

        while v21 < 2 and u19 == nil do
            v21 = v21 + task.wait();
        end;
    end;

    Client.Events.CloseMap:Fire();

    if v18 then
        v18();
    end;

    task.wait(0.5);
    LocalPlayer:SetAttribute("CaveTeleporting", nil);
end;

return u1;