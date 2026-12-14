-- Workspace.Sweeping Singe.LocalGameplay.RotateTween
-- Decompiled with Potassium's decompiler.

local Value = script.Event.Value;
local TweenService = game:GetService("TweenService");
game:GetService("Debris");

function CountdownLights(p1, p2)
    -- upvalues: TweenService (copy)
    wait(0.5);
    local IndicatorSound = p1.Parent.SoundEffects.IndicatorSound;

    for i = 1, 8 do
        local v3 = p1["light" .. i];
        local TweenInfo_new_ret = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut);
        TweenService:Create(v3, TweenInfo_new_ret, {
            Color = Color3.fromRGB(13, 10, 5)
        }):Play();
        TweenService:Create(v3.PointLight, TweenInfo_new_ret, {
            Color = Color3.fromRGB(13, 10, 5)
        }):Play();
        task.wait(0.15);

        if game.Players.LocalPlayer.viewinground.Value then
            IndicatorSound:Play();
        end;

        task.wait(p2 / 8 - 0.15);
        local _ = i;
    end;
end;

function ResetCountdown(p4)
    -- upvalues: TweenService (copy)
    for _, descendant in pairs(p4:GetDescendants()) do
        TweenService:Create(descendant, TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
            Color = Color3.fromRGB(122, 198, 22)
        }):Play();
    end;
end;

Value.OnClientEvent:Connect(function(p5, p6, p7, u8) -- Line: 35
    -- upvalues: TweenService (copy)
    local ParticleDebris = p6.Parent.Parent.ParticleDebris;
    local TweenInfo_new_ret = TweenInfo.new(u8, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut);
    local Lights = ParticleDebris.Parent.Lights;
    local SoundEffects = Lights.Parent.SoundEffects;
    local Cog1 = ParticleDebris.Parent.Cog1;
    local Cog = Cog1.Parent.Cog;
    local TweenInfo_new_ret2 = TweenInfo.new(u8 / 7 - 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut, 7, false, 0);
    local math_random_ret = math.random(0, 1);
    local v9 = math_random_ret == 0 and -1 or math_random_ret;
    TweenService:Create(Cog1, TweenInfo.new(u8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
        Orientation = Vector3.new(0, 3600, 0)
    }):Play();

    for _, child in pairs(Cog:GetChildren()) do
        if child.Name == "Cog" then
            TweenService:Create(child, TweenInfo_new_ret2, {
                CFrame = child.CFrame * CFrame.Angles(0, math.rad(v9 * 180), 0)
            }):Play();
        end;
    end;

    if game.Players.LocalPlayer.viewinground.Value then
        SoundEffects.GearsTurningSound:Play();
    end;

    coroutine.wrap(function() -- Line: 63
        -- upvalues: Lights (copy), u8 (copy)
        CountdownLights(Lights, u8);
    end)();
    p6.Value = math.random(0, 8) * 45;
    wait();
    p5:FindFirstChild("Spin").Transparency = 0.8;
    TweenService:Create(p6, TweenInfo_new_ret, {
        Value = p7
    }):Play();
    task.wait(u8);
    SoundEffects.GearsTurningSound:Stop();
    local Burn = p5.Burn;
    local _ = p5.Hitbox;
    p5:FindFirstChild("Hitbox2");
    local Particles = p5.Particles;
    p5.Spin.Transparency = 1;

    for i = 1, 4 do
        task.wait(0.12);
        p5.Spin.Transparency = 0.8;

        if game.Players.LocalPlayer.viewinground.Value then
            SoundEffects.WarnSound:Play();
        end;

        task.wait(0.12);
        p5.Spin.Transparency = 1;
        local _ = i;
    end;

    Burn.Transparency = 0;

    if game.Players.LocalPlayer.viewinground.Value then
        SoundEffects.StartBurningSound:Play();
        SoundEffects.BurningSound:Play();
    end;

    for _, child in pairs(Particles:GetChildren()) do
        child.Flame.Enabled = true;
        child.FlameSmall.Enabled = true;
        delay(3.3, function() -- Line: 106
            -- upvalues: child (copy)
            child.Flame.Enabled = false;
            child.FlameSmall.Enabled = false;
        end);
    end;

    task.wait(3.3);
    Burn.Transparency = 1;

    if game.Players.LocalPlayer.viewinground.Value then
        SoundEffects.StartBurningSound:Play();
    end;

    SoundEffects.BurningSound:Stop();
    ResetCountdown(Lights);
end);