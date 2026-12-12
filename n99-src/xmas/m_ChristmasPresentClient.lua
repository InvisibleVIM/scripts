Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.ChristmasPresentClient
-- Decompiled with Potassium's decompiler.

local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local Random_new_ret = Random.new();

function PresentAdded(u2: userdata)
    -- upvalues: Random_new_ret (copy), Client (copy)
    if u2.Parent ~= workspace.Items then
        return;
    end;

    local ProximityInteraction = u2:WaitForChild("Main"):WaitForChild("ProximityAttachment"):WaitForChild("ProximityInteraction");
    local ChestLid = u2:WaitForChild("ChestLid");
    local Base = u2:WaitForChild("Base");
    local v3 = u2:GetAttribute("OrigCF") or u2:GetPivot();
    u2:SetAttribute("OrigCF", v3);
    local v4 = v3:ToObjectSpace(ChestLid:GetPivot());
    local u5 = ChestLid:GetAttribute("OrigCF") or v4;
    ChestLid:SetAttribute("OrigCF", u5);
    local u6 = Base:GetAttribute("OrigCF") or v3:ToObjectSpace(Base:GetPivot());
    Base:SetAttribute("OrigCF", u6);
    local u7 = 0;
    local u8 = 0;
    local u9 = 0;
    local u10 = 0;
    local u11 = 0;
    ProximityInteraction.PromptButtonHoldBegan:Connect(function() -- Line: 34
        -- upvalues: u7 (ref), ProximityInteraction (copy), Random_new_ret (ref), u8 (ref), u9 (ref), u10 (ref), u11 (ref), u2 (copy), Base (copy), u6 (copy), u5 (copy), ChestLid (copy), Client (ref)
        local v12 = u7 + 1;
        u7 = v12;
        local HoldDuration = ProximityInteraction.HoldDuration;
        local v13 = Random_new_ret:NextNumber() * 100;
        local v14 = Random_new_ret:NextNumber() * 100;
        local v15 = Random_new_ret:NextNumber() * 100;
        local v16 = Random_new_ret:NextNumber() * 100;
        local math_noise_ret = math.noise(v13, 0);
        local math_noise_ret2 = math.noise(v14, 0);
        local math_noise_ret3 = math.noise(v15, 0);
        local math_noise_ret4 = math.noise(v16, 0);
        local v17 = 0;
        local v18 = 0;

        while u7 == v12 do
            local task_wait_ret = task.wait();
            v17 = v17 + task_wait_ret;
            local v19 = v17 / HoldDuration;
            v18 = v18 + task_wait_ret * (math.clamp(v19, 0.3, 0.55) * 15);
            local v20 = (math.noise(v13, v18) - math_noise_ret) * v19;
            local v21 = (math.noise(v14, v18) - math_noise_ret2) * v19;
            local v22 = (math.noise(v15, v18) - math_noise_ret3) * v19;
            local v23 = (math.noise(v16, v18) - math_noise_ret4) * v19;
            u8 = math.rad(v20 * 8);
            u9 = math.rad(v21 * 8);
            u10 = math.rad(v22 * 7);
            u11 = math.rad(v23 * 7);
            local v24 = u2:GetAttribute("OrigCF") * CFrame.Angles(u8, 0, u9);
            Base:PivotTo(v24 * u6);
            ChestLid:PivotTo(v24 * u5 * CFrame.Angles(u10, 0, u11));
        end;

        Client.TweenModule.new(function(p25) -- Line: 81
            -- upvalues: u8 (ref), u9 (ref), u10 (ref), u11 (ref), u2 (ref), Base (ref), u6 (ref), u5 (ref), ChestLid (ref)
            local v26 = u2:GetAttribute("OrigCF") * CFrame.Angles(u8 * (1 - p25), 0, u9 * (1 - p25));
            Base:PivotTo(v26 * u6);
            ChestLid:PivotTo(v26 * u5 * CFrame.Angles(u10 * (1 - p25), 0, u11 * (1 - p25)));
        end, 0.25):Play();
    end);
    ProximityInteraction.PromptButtonHoldEnded:Connect(function() -- Line: 95
        -- upvalues: u7 (ref)
        u7 = u7 + 1;
    end);
end;

function Rand(p27, p28)
    -- upvalues: Random_new_ret (copy)
    return p27 + Random_new_ret:NextNumber() * (p28 - p27);
end;

function SpawnCandyCanes(p29: userdata)
    -- upvalues: LocalPlayer (copy), Random_new_ret (copy), Client (copy)
    local v30 = p29:GetPivot() * CFrame.Angles(1.5707963267948966, 0, 0);
    local v31 = game.ReplicatedStorage.Assets.Christmas["Candy Cane"];
    local v32 = LocalPlayer:GetAttribute("Class") == "Santa\'s Helper" and (LocalPlayer:GetAttribute("ClassLevel") or 1) >= 3 and 7 or 6;

    for i = 1, LocalPlayer:GetAttribute("Class") == "Reindeer Wrangler" and (LocalPlayer:GetAttribute("ClassLevel") or 1) >= 3 and 7 or v32 do
        local v33 = v30 * CFrame.Angles(0, 0, Random_new_ret:NextNumber() * 3.141592653589793 * 2) * CFrame.Angles(0.5235987755982988, 0, 0);
        Client.CandyCaneClient.SpawnCandyCane(v33, "Present", v33.LookVector * 40 * v31.PrimaryPart.AssemblyMass);
        local _ = i;
    end;
end;

Client.Events.VisualOpenPresent:Connect(function(p34: userdata) -- Line: 126
    -- upvalues: u1 (copy)
    u1.OpenChest(p34, false, true);
end);

function u1.OpenChest(p35, p36, p37) -- Line: 130
    -- upvalues: Client (copy), Random_new_ret (copy)
    if p36 then
        p35:Destroy();

        return;
    end;

    if not p37 then
        Client.Events.RequestOpenItemChest:FireServer(p35);
    end;

    Client.Sound.Play("PresentOpen");

    if p37 then
        if p35.PrimaryPart:FindFirstChild("ProximityAttachment") then
            p35.PrimaryPart.ProximityAttachment:Destroy();
        end;

        p35:RemoveTag("Interaction");
    end;

    local Attribute = p35:GetAttribute("OrigCF");
    p35:PivotTo(Attribute);
    p35.Base:PivotTo(Attribute * p35.Base:GetAttribute("OrigCF"));
    local u38 = p35:Clone();
    u38.Parent = workspace.Particles;
    p35:Destroy();

    for _, descendant in pairs(u38:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.CollisionGroup = "Presents";

            if descendant.Name ~= "Main" and descendant.Name ~= "Base" then
                descendant.Anchored = false;
            end;
        end;
    end;

    if u38:GetAttribute("LootTable") == "ChristmasChest2" and not u38:GetAttribute("SingleUse") then
        SpawnCandyCanes(u38);
    end;

    local PrimaryPart = u38.PrimaryPart;
    Client.Utility.SpawnParticles("PresentVFX", PrimaryPart.CFrame);
    local ChestLid = u38:WaitForChild("ChestLid");
    local v39 = CFrame.Angles(0, Random_new_ret:NextNumber() * 3.141592653589793 * 2, 0) * CFrame.Angles(0.2617993877991494, 0, 0);
    ChestLid.PrimaryPart:ApplyImpulse(v39.UpVector * (ChestLid.PrimaryPart.AssemblyMass * 70));
    ChestLid.PrimaryPart:ApplyAngularImpulse(v39.LookVector * 120);

    for _, child in pairs(u38.Base:GetChildren()) do
        if child.Name == "Side" then
            child:ApplyImpulse((child.Position - PrimaryPart.Position).Unit * 10);
        end;
    end;

    task.delay(10, function() -- Line: 204
        -- upvalues: ChestLid (copy)
        ChestLid:Destroy();
    end);
    task.delay(20, function() -- Line: 207
        -- upvalues: u38 (copy)
        u38:Destroy();
    end);
end;

function u1.Init() -- Line: 212
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("ChristmasPresent", PresentAdded);
end;

return u1;