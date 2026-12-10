-- Decompiled with Potassium's decompiler.

local TweenService = game:GetService("TweenService");
local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
u1.NearGreen = false;
local u2 = {};

function OnCompleted(u3)
    -- upvalues: u2 (copy), TweenService (copy)
    if u2[u3] then
        return;
    end;

    u2[u3] = true;
    task.spawn(function() -- Line: 18
        -- upvalues: u3 (copy), TweenService (ref)
        local Highlight = u3:FindFirstChild("Highlight");

        if not Highlight then
            return;
        end;

        TweenService:Create(Highlight, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
            FillTransparency = 0,
            FillColor = Color3.fromRGB(255, 255, 255)
        }):Play();
        wait(1);

        for _, descendant in pairs(u3:GetDescendants()) do
            if descendant:IsA("ParticleEmitter") then
                descendant.Enabled = true;
            end;
        end;

        u3.Material = Enum.Material.Neon;
        u3.Color = Color3.fromRGB(0, 190, 207);
        TweenService:Create(Highlight, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
            FillTransparency = 1
        }):Play();
        u3.PointLight.Enabled = true;
        local Glow = u3.Parent:FindFirstChild("Glow");

        if Glow then
            TweenService:Create(Glow, TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                Transparency = 0.8
            }):Play();
        end;

        task.spawn(function() -- Line: 40
            -- upvalues: Highlight (copy)
            wait(3);

            if Highlight then
                Highlight.Adornee = nil;
                Highlight:Destroy();
            end;
        end);
    end);
end;

function AdjustFillPart(u4, u5)
    -- upvalues: TweenService (copy)
    if not (u4 and u4.Parent) then
        return;
    end;

    local Crystal = u4.Parent.Parent:FindFirstChild("Crystal");

    if not u4:FindFirstChild("Highlight") then
        local Highlight = Instance.new("Highlight");
        Highlight.DepthMode = Enum.HighlightDepthMode.Occluded;
        Highlight.FillColor = Color3.fromRGB(255, 238, 0);
        Highlight.FillTransparency = 0.999;
        Highlight.OutlineTransparency = 1;
        Highlight.Parent = u4;
    end;

    if Crystal and not Crystal:FindFirstChild("Highlight") then
        local Highlight = Instance.new("Highlight");
        Highlight.DepthMode = Enum.HighlightDepthMode.Occluded;
        Highlight.FillColor = Color3.fromRGB(255, 238, 0);
        Highlight.FillTransparency = 0;
        Highlight.OutlineTransparency = 1;
        Highlight.Parent = Crystal;
    end;

    local v6 = math.clamp(u5, 0, 100) / 100;
    local Attribute = u4:GetAttribute("OriginalSize");
    local Attribute2 = u4:GetAttribute("OriginalPosition");

    if not Attribute then
        Attribute = u4.Size;
        u4:SetAttribute("OriginalSize", Attribute);
    end;

    if not Attribute2 then
        Attribute2 = u4.Position;
        u4:SetAttribute("OriginalPosition", Attribute2);
    end;

    local v7 = Attribute.Y * (1 - v6);
    local v8 = Attribute.Y - v7;
    TweenService:Create(u4, TweenInfo.new(0.3, Enum.EasingStyle.Linear), {
        Size = Vector3.new(Attribute.X, v7, Attribute.Z)
    }):Play();
    TweenService:Create(u4, TweenInfo.new(0.3, Enum.EasingStyle.Linear), {
        Position = Attribute2 + Vector3.new(0, v8 / 2, 0)
    }):Play();
    task.spawn(function() -- Line: 86
        -- upvalues: u5 (copy), Crystal (copy), u4 (copy)
        if u5 >= 100 then
            if Crystal then
                OnCompleted(Crystal);
            end;

            wait(0.35);

            if u4 then
                u4:Destroy();
            end;
        end;
    end);
end;

u1.PlayerInLight = nil;
local u9 = {};

function OnPlayerEntered(p10, p11)
    -- upvalues: u1 (copy), LocalPlayer (copy), Client (copy)
    if not (u1.PlayerInLight or (not p11:GetAttribute("LightCount") or p11:GetAttribute("LightCount") < 100)) then
        u1.PlayerInLight = p11;

        if p11:GetAttribute("IsCave") then
            u1.NearGreen = true;
        end;

        LocalPlayer:SetAttribute("CaveCrystal", true);
        Client.ColorCorrectionLightingClient.ForceUpdate();
    end;
end;

function OnPlayerExited(p12, p13)
    -- upvalues: u1 (copy), LocalPlayer (copy), Client (copy)
    if u1.PlayerInLight == p13 then
        u1.PlayerInLight = nil;
        LocalPlayer:SetAttribute("CaveCrystal", false);
        u1.NearGreen = false;
        Client.ColorCorrectionLightingClient.ForceUpdate();
    end;
end;

function ActivateLight(p14)
    -- upvalues: u9 (copy), LocalPlayer (copy)
    local TouchZone = p14:WaitForChild("TouchZone", 5);

    if not TouchZone then
        return;
    end;

    if u9[p14] then
        return;
    end;

    u9[p14] = true;

    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        local _ = LocalPlayer.Character.HumanoidRootPart;
        local TouchingParts = TouchZone:GetTouchingParts();

        for _, v in pairs(TouchingParts) do
            if v.Parent == LocalPlayer.Character then
                OnPlayerEntered(LocalPlayer, p14);

                return;
            end;
        end;
    end;
end;

function PartsAreTouching(p15, p16)
    local TouchingParts = p15:GetTouchingParts();

    for _, v in pairs(TouchingParts) do
        if v == p16 then
            return true;
        end;
    end;
end;

function SetupTouchParts(u17)
    -- upvalues: LocalPlayer (copy)
    local TouchZone = u17:WaitForChild("TouchZone");
    TouchZone.Touched:Connect(function(p18) -- Line: 157
        -- upvalues: LocalPlayer (ref), u17 (copy)
        if LocalPlayer.Character and p18 == LocalPlayer.Character.PrimaryPart then
            OnPlayerEntered(LocalPlayer, u17);
        end;
    end);
    TouchZone.TouchEnded:Connect(function(p19) -- Line: 163
        -- upvalues: LocalPlayer (ref), u17 (copy)
        if LocalPlayer.Character and p19 == LocalPlayer.Character.PrimaryPart then
            OnPlayerExited(LocalPlayer, u17);
        end;
    end);
end;

function CrystalAdded(u20)
    -- upvalues: LocalPlayer (copy), Client (copy)
    repeat
        wait(1);
    until u20.PrimaryPart and u20:IsDescendantOf(workspace);

    local u21 = {};
    u20.PrimaryPart.Touched:Connect(function(p22) -- Line: 211
        -- upvalues: u21 (copy), LocalPlayer (ref), Client (ref), u20 (copy)
        if u21[p22] then
            return;
        end;

        if LocalPlayer.Character and p22.Name == "TorchTouchZone" then
            u21[p22] = true;
            Client.Events.CrystalTorchHit:FireServer(u20);

            while true do
                task.wait(0.5);

                if not PartsAreTouching(u20.PrimaryPart, p22) then
                    break;
                end;

                Client.Events.CrystalTorchHit:FireServer(u20);
            end;

            u21[p22] = nil;
        end;
    end);
    u20:GetAttributeChangedSignal("Completed"):Connect(function() -- Line: 231
    end);
    local Part = u20:WaitForChild("FlashlightFill"):WaitForChild("Part");
    SetupTouchParts(u20);
    u20:GetAttributeChangedSignal("LightCount"):Connect(function() -- Line: 238
        -- upvalues: u20 (copy), Part (copy)
        if u20:GetAttribute("LightCount") >= 100 then
            task.spawn(function() -- Line: 240
                -- upvalues: u20 (ref)
                wait(2);
                ActivateLight(u20);
            end);
        end;

        if not Part then
            return;
        end;

        AdjustFillPart(Part, u20:GetAttribute("LightCount") or 0);
    end);
end;

Client.Utility.ForAllTagged("LightCrystal", CrystalAdded);

return u1;