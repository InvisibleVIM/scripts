-- Decompiled with Potassium's decompiler.

local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
game:GetService("RunService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local TweenService = game:GetService("TweenService");
local u2 = nil;
local u3 = nil;
u1.Inside = false;
u1.Clear = {};

function u1.Clear.Begin() -- Line: 24
end;

function u1.Clear.End() -- Line: 27
end;

local u4 = { "Texture", "Color", "Transparency", "Size", "Squash", "LightEmission", "LightInfluence", "Brightness", "Orientation", "EmissionDirection", "Lifetime", "Rate", "Rotation", "RotSpeed", "Speed", "SpreadAngle", "Acceleration", "Drag", "LockedToPart", "TimeScale", "VelocityInheritance", "ZOffset", "Shape", "ShapeInOut", "ShapeStyle", "WindAffectsDrag", "Enabled" };

function u1.GetWeather() -- Line: 41
    -- upvalues: u2 (ref)
    return u2;
end;

function GetRainParticles(p5)
    -- upvalues: u1 (copy)
    if u1.Rain.Emitter then
        local v6 = {};

        for _, child in pairs(u1.Rain.Emitter:GetChildren()) do
            if string.sub(child.Name, 1, 4) == "Rain" then
                table.insert(v6, child);

                if p5 == "On" then
                    child.Enabled = true;
                elseif p5 == "Off" then
                    child.Enabled = false;
                end;
            end;
        end;

        return v6;
    end;
end;

function GetSnowParticles(p7)
    -- upvalues: u1 (copy)
    if u1.Rain.Emitter then
        local v8 = {};

        for _, child in pairs(u1.Rain.Emitter:GetChildren()) do
            if string.sub(child.Name, 1, 4) == "Snow" then
                table.insert(v8, child);

                if p7 == "On" then
                    child.Enabled = true;
                elseif p7 == "Off" then
                    child.Enabled = false;
                end;
            end;
        end;

        return v8;
    end;
end;

function GetBlizzardParticles(p9)
    -- upvalues: u1 (copy)
    if u1.Blizzard.Emitter then
        local v10 = {};

        for _, child in pairs(u1.Blizzard.Emitter:GetChildren()) do
            if string.sub(child.Name, 1, 4) == "Snow" then
                table.insert(v10, child);

                if p9 == "On" then
                    child.Enabled = true;
                elseif p9 == "Off" then
                    child.Enabled = false;
                end;
            end;
        end;

        return v10;
    end;
end;

function u1.LessRain(p11) -- Line: 100
    -- upvalues: u2 (ref), u1 (copy), ReplicatedStorage (copy), u4 (copy)
    if u2 == "Rain" or (u2 == "Thunderstorm" or u2 == "Blizzard") then
        if p11 then
            local function makeLessRainAndSnow() -- Line: 104
                -- upvalues: u1 (ref)
                u1.Rain.Emitter.Rain_Thick.Transparency = NumberSequence.new(0.96);
                u1.Rain.Emitter.Rain_Thin.Transparency = NumberSequence.new(0.96);
                u1.Rain.Emitter.Rain_TopDown.Transparency = NumberSequence.new(0.96);
                u1.Rain.Emitter.Snow_Flakes.Transparency = NumberSequence.new(0.88);
                u1.Rain.Emitter.Snow_Mist.Transparency = NumberSequence.new(0.95);
                u1.Rain.Emitter.Snow_SmallFlake.Transparency = NumberSequence.new(0.88);
            end;

            if u2 == "Thunderstorm" then
                makeLessRainAndSnow();

                return;
            end;

            if u2 ~= "Blizzard" then
                makeLessRainAndSnow();

                return;
            end;

            u1.Blizzard.Emitter.ParticleEmitterBlizzard.Transparency = NumberSequence.new(0.8);
            u1.Blizzard.Emitter.ParticleEmitterBlizzard2.Transparency = NumberSequence.new(0.95);

            return;
        end;

        if u2 == "Thunderstorm" then
            GetSnowParticles();
            local Emitter = u1.Rain.Emitter;

            if not Emitter then
                return;
            end;

            local RainProperties = ReplicatedStorage.Assets.Particles.RainProperties;

            for _, v in pairs(u4) do
                Emitter.Snow_Flakes[v] = RainProperties.Blizzard_Flakes[v];
                Emitter.Snow_Mist[v] = RainProperties.Blizzard_Mist[v];
                Emitter.Snow_SmallFlake[v] = RainProperties.Blizzard_SmallFlake[v];
            end;

            return;
        end;

        if u2 == "Blizzard" then
            u1.Blizzard.Emitter.ParticleEmitterBlizzard.Transparency = NumberSequence.new(0.35);
            u1.Blizzard.Emitter.ParticleEmitterBlizzard2.Transparency = NumberSequence.new(0.85);

            return;
        end;

        GetSnowParticles();
        local Emitter = u1.Rain.Emitter;

        if not Emitter then
            return;
        end;

        local RainProperties = ReplicatedStorage.Assets.Particles.RainProperties;

        for _, v in pairs(u4) do
            Emitter.Snow_Flakes[v] = RainProperties.Snow_Flakes[v];
            Emitter.Snow_Mist[v] = RainProperties.Snow_Mist[v];
            Emitter.Snow_SmallFlake[v] = RainProperties.Snow_SmallFlake[v];
        end;
    end;
end;

function UpdateRainVisuals(p12, p13)
    -- upvalues: u1 (copy)
    local Emitter = u1.Blizzard.Emitter;

    if Emitter then
        for _, child in pairs(Emitter:GetChildren()) do
            if child:IsA("ParticleEmitter") then
                child.Enabled = not p12;
            end;
        end;
    end;

    local Emitter2 = u1.Rain.Emitter;

    if not Emitter2 then
        return;
    end;

    if p12 then
        for _, child in pairs(Emitter2:GetChildren()) do
            if child:IsA("ParticleEmitter") then
                child.Enabled = false;
            end;
        end;

        return;
    end;

    if p13 == "Snow" then
        GetRainParticles("Off");
        GetSnowParticles("On");

        return;
    end;

    GetRainParticles("On");
    GetSnowParticles("Off");
end;

function HideRain()
    -- upvalues: u1 (copy)
    if u1.Rain and u1.Rain.Emitter then
        for _, child in pairs(u1.Rain.Emitter:GetChildren()) do
            if child:IsA("ParticleEmitter") then
                child.Enabled = false;
            end;
        end;
    end;
end;

function RaycastIndoors()
    -- upvalues: LocalPlayer (copy), Client (copy), u1 (copy)
    if LocalPlayer.Character and LocalPlayer.Character.PrimaryPart then
        local RaycastParams_new_ret = RaycastParams.new();
        RaycastParams_new_ret.FilterDescendantsInstances = { workspace.Map.Landmarks };
        RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Include;
        RaycastParams_new_ret.IgnoreWater = true;
        local Position = LocalPlayer.Character.PrimaryPart.Position;
        local v14 = workspace:Raycast(Position, Vector3.new(0, 75, 0), RaycastParams_new_ret);
        local CurrentBiome = Client.BiomesClient.GetCurrentBiome();

        if Client.ZoneModule.GetZone(Position) ~= "Forest" and true or (v14 and true or false) then
            if not u1.Inside then
                u1.Inside = true;
                Client.Events.InsideToggle:FireServer(true);
            end;

            UpdateRainVisuals(true, CurrentBiome);

            return nil;
        end;

        if u1.Inside then
            u1.Inside = false;
            Client.Events.InsideToggle:FireServer(false);
        end;

        UpdateRainVisuals(false, CurrentBiome);

        return nil;
    end;
end;

function CheckInside()
    -- upvalues: u2 (ref)
    task.spawn(function() -- Line: 253
        -- upvalues: u2 (ref)
        while u2 ~= "Clear" do
            RaycastIndoors();
            task.wait(1);
        end;
    end);
end;

local Position = workspace.CurrentCamera.CFrame.Position;

function StartRain(p15)
    -- upvalues: u1 (copy), u2 (ref), Position (ref), LocalPlayer (copy), ReplicatedStorage (copy), u4 (copy), Client (copy)
    CheckInside();

    if not u1.Rain.Emitter then
        game.SoundService.Rain:Play();
        local u16 = game.ReplicatedStorage.Assets.Particles.RainEmitter:Clone();
        u16.Parent = workspace.Particles;
        u1.Rain.Emitter = u16.RainEmitter;
        task.spawn(function() -- Line: 276
            -- upvalues: u2 (ref), u16 (copy), Position (ref), LocalPlayer (ref)
            while (u2 == "Rain" or u2 == "Thunderstorm") and u16.Parent do
                local Position2 = workspace.CurrentCamera.CFrame.Position;
                local _ = (Position2 - Position) / 0.5;
                Position = Position2;
                local v17 = Vector3.new(0, 0, 0);
                local v18 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart");

                if v18 then
                    local v19 = v18.AssemblyLinearVelocity * Vector3.new(1, 0, 1);

                    if v19.Magnitude > 1 then
                        v17 = v19.Unit * 100;
                    end;
                end;

                if u16 and u16:FindFirstChild("RainEmitter") then
                    u16.RainEmitter.CFrame = CFrame.new(Position2 + Vector3.new(0, 50, 0) + v17) * CFrame.Angles(0, 0, 1.5707963267948966);
                end;

                wait(0.5);
            end;
        end);
    end;

    GetSnowParticles();
    local Emitter = u1.Rain.Emitter;

    if not Emitter then
        return;
    end;

    local RainProperties = ReplicatedStorage.Assets.Particles.RainProperties;

    if p15 then
        for _, v in pairs(u4) do
            Emitter.Snow_Flakes[v] = RainProperties.Blizzard_Flakes[v];
            Emitter.Snow_Mist[v] = RainProperties.Blizzard_Mist[v];
            Emitter.Snow_SmallFlake[v] = RainProperties.Blizzard_SmallFlake[v];
        end;

        if Client.CampfireEffectModule.PlayerNearFire then
            u1.LessRain(true);
        end;
    else
        for _, v in pairs(u4) do
            Emitter.Snow_Flakes[v] = RainProperties.Snow_Flakes[v];
            Emitter.Snow_Mist[v] = RainProperties.Snow_Mist[v];
            Emitter.Snow_SmallFlake[v] = RainProperties.Snow_SmallFlake[v];
            print("made smaller");
        end;

        if Client.CampfireEffectModule.PlayerNearFire then
            u1.LessRain(true);
        end;
    end;

    RaycastIndoors();
    Client.FireSourceModule.RainWarning(true);
end;

function StopRain()
    -- upvalues: u1 (copy), Client (copy)
    game.SoundService.Blizzard:Stop();
    game.SoundService.Rain:Stop();
    u1.Rain.Emitter:Destroy();
    u1.Rain.Emitter = nil;
    Client.FireSourceModule.RainWarning(false);
end;

function StartBlizzard()
    -- upvalues: u1 (copy), u2 (ref), Client (copy)
    CheckInside();

    if not u1.Blizzard.Emitter then
        game.SoundService.Blizzard:Play();
        local u20 = game.ReplicatedStorage.Assets.Particles.BlizzardEmitter:Clone();
        u20.Parent = workspace.Particles;
        u1.Blizzard.Emitter = u20.BlizzardEmitter;
        task.spawn(function() -- Line: 361
            -- upvalues: u2 (ref), u20 (copy)
            while u2 == "Blizzard" and u20.Parent do
                u20.BlizzardEmitter.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 50, 0)) * CFrame.Angles(0, 0, 1.5707963267948966);
                wait(0.5);
            end;
        end);
    end;

    u1.Blizzard.Emitter.ParticleEmitterBlizzard.Transparency = NumberSequence.new(0.35);
    Client.FireSourceModule.RainWarning(true);
end;

function StopBlizzard()
    -- upvalues: u1 (copy), Client (copy)
    game.SoundService.Blizzard:Stop();
    game.SoundService.Rain:Stop();
    u1.Blizzard.Emitter:Destroy();
    u1.Blizzard.Emitter = nil;
    Client.FireSourceModule.RainWarning(false);
end;

u1.Blizzard = {};

function u1.Blizzard.Begin() -- Line: 384
    -- upvalues: Client (copy)
    Client.PopUpUI.AddPopUp("a blizzard has started");
    StartBlizzard();
end;

function u1.Blizzard.End() -- Line: 388
    StopBlizzard();
end;

u1.Rain = {};

function u1.Rain.Begin() -- Line: 393
    -- upvalues: Client (copy)
    Client.PopUpUI.AddPopUp("it has started to rain");
    StartRain();
end;

function u1.Rain.End() -- Line: 397
    StopRain();
end;

u1.Thunderstorm = {};

function u1.Thunderstorm.Begin() -- Line: 402
    -- upvalues: Client (copy)
    StartRain(true);
    Client.PopUpUI.AddPopUp("it has started to rain and thunder");
    Client.Sound.Play("Thunder");
end;

function u1.Thunderstorm.End() -- Line: 407
    StopRain();
end;

function SetWeather(p21)
    -- upvalues: u2 (ref), u1 (copy)
    if u2 and u2 == p21 then
        return;
    end;

    if u2 and (u1[u2] and u1[u2].End) then
        u1[u2].End();
    end;

    u2 = p21;

    if u2 and (u1[u2] and u1[u2].Begin) then
        u1[u2].Begin();
    end;
end;

local function getGroundPosition(p22) -- Line: 426
    local RaycastParams_new_ret = RaycastParams.new();
    RaycastParams_new_ret.FilterDescendantsInstances = {};
    RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Exclude;
    RaycastParams_new_ret.IgnoreWater = true;
    local v23 = workspace:Raycast(p22, Vector3.new(0, -1000, 0), RaycastParams_new_ret);

    if v23 then
        return v23.Position, v23;
    end;

    return nil;
end;

local function getValue(p24) -- Line: 443
    return 0.1 + 3.4 * ((120 - p24) / 120);
end;

local Random_new_ret = Random.new();

function FlyAway(p25, p26)
    -- upvalues: Random_new_ret (copy)
    for _, descendant in ipairs(p25:GetDescendants()) do
        if descendant:IsA("BasePart") and descendant.Anchored == false then
            descendant.CFrame = descendant.CFrame * CFrame.Angles(Random_new_ret:NextNumber(0, 6.283185307179586), Random_new_ret:NextNumber(0, 6.283185307179586), Random_new_ret:NextNumber(0, 6.283185307179586));
            local Mass = descendant.Mass;
            local v27 = descendant.Position - p26;
            local v28 = Mass * 28 * 0.76472449133173 * math.sign(v27.X);
            local v29 = Mass * 28 * 0.76472449133173 * math.sign(v27.Z);
            descendant:ApplyImpulse((Vector3.new(v28, Mass * 70 * 0.76472449133173, v29)));
        end;
    end;
end;

function u1.LightningStrike(p30, u31, p32, p33) -- Line: 491
    -- upvalues: ReplicatedStorage (copy), TweenService (copy), u2 (ref), getGroundPosition (copy), LocalPlayer (copy), Client (copy), u3 (ref)
    local u34 = ReplicatedStorage.Assets.Particles.CloudTemplate:Clone();

    if p32 then
        p30 = p30 + Vector3.new(-1.5, 0, 5);
    end;

    u34:PivotTo(CFrame.new(p30));
    u34.Parent = workspace;
    u34.LightningWarning.Thunder:Play();
    local Cloud1 = u34.Cloud1;
    local Cloud2 = u34.Cloud2;
    local LightningWarning = u34.LightningWarning;
    local LightningStrike = u34.LightningStrike;
    local Circle = u34.Circle;
    local Random_new_ret2 = Random.new();
    TweenService:Create(Cloud1, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
        Transparency = 0.2,
        Position = Cloud1.Position + Vector3.new(7, 0, 0)
    }):Play();
    TweenService:Create(Cloud2, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
        Transparency = 0.2,
        Position = Cloud2.Position - Vector3.new(7, 0, 0)
    }):Play();
    local u35 = true;
    task.spawn(function() -- Line: 513
        -- upvalues: u31 (copy), u35 (ref)
        wait(u31);
        u35 = false;
    end);
    wait(1);

    while u35 and u2 == "Thunderstorm" do
        local u36 = LightningWarning:Clone();
        u36.PointLight.Enabled = true;
        u36.CFrame = u36.CFrame * CFrame.Angles(Random_new_ret2:NextNumber(0, 6.283185307179586), Random_new_ret2:NextNumber(0, 6.283185307179586), Random_new_ret2:NextNumber(0, 6.283185307179586));
        u36.Size = Vector3.new(13, 13, 13);
        u36.Transparency = 0.5;
        u36.Parent = LightningWarning.Parent;
        TweenService:Create(u36, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Size = Vector3.new(1, 1, 1)
        }):Play();
        task.spawn(function() -- Line: 534
            -- upvalues: TweenService (ref), u36 (copy)
            wait(0.4);
            TweenService:Create(u36, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                Transparency = 1
            }):Play();
            wait(0.15);

            if u36 and u36:FindFirstChild("PointLight") then
                u36.PointLight.Enabled = false;
            end;
        end);

        if u31 <= 0 then
            break;
        end;

        if u2 == "Thunderstorm" then
            local math_min_ret = math.min(u31, 0.5);
            local _ = math_min_ret - task.wait(math_min_ret);
        end;
    end;

    if u2 == "Thunderstorm" then
        for _, child in pairs(u34.LightningPhysical:GetChildren()) do
            if not p32 or child.Position.Y >= 15 then
                child.Transparency = 0.35;
                child.PointLight.Enabled = true;
                task.spawn(function() -- Line: 570
                    -- upvalues: TweenService (ref), child (copy)
                    TweenService:Create(child, TweenInfo.new(1.95, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                        Transparency = 1
                    }):Play();
                    wait(2);
                    child:Destroy();
                end);
            end;
        end;

        u34.LightningWarning.Lightning:Play();

        if p33 and p33:FindFirstChild("Primary") then
            p33.Primary.HitSound:Play();
        end;

        local v37, v38 = getGroundPosition(p30);

        if v37 and not p32 then
            LightningStrike.Position = v37;
            Circle.Position = v37;
        end;

        if v38 and not p32 then
            u34.FlyingParts:PivotTo(CFrame.new(v37) * CFrame.new(0, 0.05, 0));

            for _, child in pairs(u34.FlyingParts:GetChildren()) do
                child.Color = v38.Instance.Color;
                child.Transparency = 0;
                child.Anchored = false;
            end;

            FlyAway(u34.FlyingParts, v37);
        end;

        if not p32 then
            Circle.Transparency = 0.85;
            TweenService:Create(Circle, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Transparency = 1,
                Size = Vector3.new(0, 0, 0)
            }):Play();
        end;

        if v37 and (LocalPlayer.Character and (LocalPlayer.Character.PrimaryPart and LocalPlayer.Character:FindFirstChild("Left Leg"))) then
            local Magnitude = (LocalPlayer.Character.PrimaryPart.Position - v37).Magnitude;

            if not (Magnitude > Circle.Size.X / 2 and (LocalPlayer.Character["Left Leg"].Position - v37).Magnitude > Circle.Size.X / 2 or p32) then
                Client.Events.CheckLightningDamage:FireServer();
            end;

            if Magnitude < 120 then
                local v39 = 0.1 + 3.4 * ((120 - Magnitude) / 120);

                if not p32 then
                    Client.CamShake.ShakeOnce(5 * v39, 5 * v39, 0.08, 0.25);
                end;

                if game.Lighting.ExposureCompensation < v39 then
                    if u3 then
                        u3:Pause();
                    end;

                    game.Lighting.ExposureCompensation = v39;
                    u3 = TweenService:Create(game.Lighting, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {
                        ExposureCompensation = 0
                    });
                    u3:Play();
                end;
            end;
        end;
    end;

    task.spawn(function() -- Line: 634
        -- upvalues: TweenService (ref), Cloud1 (copy), Cloud2 (copy), u34 (copy)
        wait(1);
        TweenService:Create(Cloud1, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
            Transparency = 1
        }):Play();
        TweenService:Create(Cloud2, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
            Transparency = 1
        }):Play();
        wait(3);
        u34:Destroy();
    end);
end;

Client.Events.CreateLightning:Connect(function(p40, p41, p42, p43) -- Line: 644
    -- upvalues: u1 (copy)
    u1.LightningStrike(p40, p41, p42, p43);
end);

function u1.Init() -- Line: 648
    task.spawn(function() -- Line: 649
        workspace:GetAttributeChangedSignal("Weather"):Connect(function() -- Line: 650
            local Attribute = workspace:GetAttribute("Weather");
            SetWeather(Attribute);
        end);

        if workspace:GetAttribute("Weather") then
            SetWeather(workspace:GetAttribute("Weather"));
        end;
    end);
end;

return u1;