-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local OverlapParams_new_ret = OverlapParams.new();
OverlapParams_new_ret.FilterType = Enum.RaycastFilterType.Include;
OverlapParams_new_ret.FilterDescendantsInstances = { workspace.Map.ExplodableModels };
local TweenService = game:GetService("TweenService");
local Random_new_ret = Random.new();
local u2 = {};

function Range(p3, p4)
    -- upvalues: Random_new_ret (copy)
    return p3 + (p4 - p3) * Random_new_ret:NextNumber();
end;

function u2.MetalGate(u5, p6) -- Line: 20
    -- upvalues: Client (copy), Random_new_ret (copy)
    local Parent = u5.Parent;
    u5.Parent = game.ReplicatedStorage.TempStorage;
    local Pivot = u5:GetPivot();
    local v7 = p6 + -u5:GetPivot().LookVector * 10;
    local Children = game.ReplicatedStorage.Assets.Caves.MetalGate:GetChildren();
    local StakeLong = game.ReplicatedStorage.Assets.Caves.MetalGate.StakeLong;
    Client.Sound.Play("ExplodeMetalGate", {
        Position = Pivot.Position
    });
    local u8 = {};

    for i = 1, 22 do
        local u9 = Children[Random_new_ret:NextInteger(1, #Children)]:Clone();

        if i > 12 then
            u9 = StakeLong:Clone();
        end;

        table.insert(u8, u9);
        task.delay(Range(5, 8), function() -- Line: 47
            -- upvalues: u9 (ref)
            u9:Destroy();
        end);
        u9:ScaleTo(Range(0.4, 0.8));
        local v10 = Range(-7.5, 7.5);
        local v11 = Range(-5, 5);
        local v12 = Pivot * CFrame.new(v10, v11, 0);
        u9:PivotTo(v12);
        local _ = i;

        for _, child in pairs(u9:GetChildren()) do
            child.CollisionGroup = "Particles";
            child.Anchored = false;
        end;

        u9.Parent = workspace.Particles;
        u9.PrimaryPart:ApplyImpulse((v12.Position - v7).Unit * u9.PrimaryPart.AssemblyMass * 70);
    end;

    return function() -- Line: 68, Name: undo
        -- upvalues: u8 (copy), u5 (copy), Parent (copy)
        for _, v in pairs(u8) do
            v:Destroy();
        end;

        u5.Parent = Parent;
    end;
end;

function u2.CrackedWall(u13, p14) -- Line: 78
    local Parent = u13.Parent;
    u13.Parent = game.ReplicatedStorage.TempStorage;
    local Pivot = u13:GetPivot();
    local v15 = p14 + -u13:GetPivot().LookVector * 10;
    local u16 = {};

    for i = 1, 12 do
        local u17 = game.ReplicatedStorage.Assets.Caves.Rock:Clone();
        table.insert(u16, u17);
        task.delay(Range(5, 8), function() -- Line: 95
            -- upvalues: u17 (copy)
            u17:Destroy();
        end);
        u17:ScaleTo(Range(0.4, 0.8));
        local v18 = Range(-7.5, 7.5);
        local v19 = Range(-5, 5);
        local v20 = Pivot * CFrame.new(v18, v19, 0);
        u17:PivotTo(v20);
        local _ = i;

        for _, child in pairs(u17:GetChildren()) do
            child.CollisionGroup = "Particles";
        end;

        u17.Parent = workspace.Particles;
        u17.PrimaryPart:ApplyImpulse((v20.Position - v15).Unit * u17.PrimaryPart.AssemblyMass * 50);
    end;

    return function() -- Line: 115, Name: undo
        -- upvalues: u16 (copy), u13 (copy), Parent (copy)
        for _, v in pairs(u16) do
            v:Destroy();
        end;

        u13.Parent = Parent;
    end;
end;

function ExplosionParticles(p21, p22)
    -- upvalues: Client (copy)
    Client.Sound.Play("GenericExplosion", {
        Volume = 0.3,
        Position = p21
    });
    Client.Utility.SpawnParticles("GenericExplosion", CFrame.new(p21));
end;

Client.Events.ExplosionParticles:Connect(ExplosionParticles);

function v1.LightTNT(p23: userdata, p24: number) -- Line: 135
    -- upvalues: Client (copy), TweenService (copy), LocalPlayer (copy)
    if p23:GetAttribute("Ignited") then
        return;
    end;

    p23:SetAttribute("Ignited", true);

    if p23.PrimaryPart and p23.PrimaryPart:FindFirstChild("ProximityAttachment") then
        p23.PrimaryPart.ProximityAttachment:Destroy();
    end;

    for _, descendant in pairs(p23.Fuse:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("PointLight") then
            descendant.Enabled = true;
        end;
    end;

    local ProjectileId = Client.ProjectileClass.GetProjectileId();
    local DynamiteFuse = p23.PrimaryPart:FindFirstChild("DynamiteFuse");

    if DynamiteFuse then
        DynamiteFuse:Play();
    end;

    if not p24 then
        local v25 = Client.Events.RequestIgniteTNT:InvokeServer(p23, ProjectileId);

        if not (v25 and v25.Success) then
            return;
        end;

        p24 = v25.ExplosionTime;
    end;

    local v26 = p24 - workspace:GetServerTimeNow();
    local math_clamp_ret = math.clamp(v26, 0, 10);
    TweenService:Create(p23.Fuse.FuseAttachment, TweenInfo.new(math_clamp_ret), {
        Position = p23.Fuse.FuseEnd.CFrame.Position
    }):Play();
    task.wait(math_clamp_ret);
    local Pivot = p23:GetPivot();

    if DynamiteFuse then
        DynamiteFuse:Stop();
    end;

    Client.Events.RequestDetonateTNT:FireServer(Pivot, p23, ProjectileId);
    Explosion(LocalPlayer, Pivot.Position, p23:GetAttribute("ExplosionRadius"), ProjectileId);
end;

function Explosion(p27, p28, p29, p30)
    -- upvalues: LocalPlayer (copy), Client (copy), OverlapParams_new_ret (copy), u2 (copy)
    ExplosionParticles(p28, p29);

    if LocalPlayer.Character then
        local Magnitude = (p28 - LocalPlayer.Character:GetPivot().Position).Magnitude;

        if Magnitude <= p29 then
            Client.ToolModule.ApplyKnockback(p28, {
                Vertical = 25,
                Horizontal = 20
            });
        end;

        local v31 = p29 * 3;

        if Magnitude <= v31 then
            local v32 = 1 - math.clamp(Magnitude / v31, 0.3, 1);
            Client.CamShake.ShakeOnce(v32 * 5, 25, 0.07, 0.25);
        end;
    end;

    local PartBoundsInRadius = workspace:GetPartBoundsInRadius(p28, p29, OverlapParams_new_ret);
    local v33 = {};

    for _, v in pairs(PartBoundsInRadius) do
        local Parent = v.Parent;

        if Parent:HasTag("ExplodableModel") and Parent:GetAttribute("ExplosionAnimated") == nil then
            v33[Parent] = true;
        end;
    end;

    for i in pairs(v33) do
        local Attribute = i:GetAttribute("ExplosionEffect");

        if Attribute and u2[Attribute] then
            local u34 = u2[Attribute](i, p28);
            i:SetAttribute("ExplosionAnimated", true);
            local v35 = Client.Events.RequestExplodeModel:InvokeServer(i, p30);

            if not (v35 and v35.Success) then
                task.delay(0.5, function() -- Line: 220
                    -- upvalues: u34 (copy), i (copy)
                    u34();
                    i:SetAttribute("ExplosionAnimated", nil);
                end);
            end;
        end;
    end;
end;

v1.Explosion = Explosion;

function DynamiteAdded(u36: userdata)
    if u36:GetAttribute("Ignited") then
        return;
    end;

    local ProximityAttachment = u36.PrimaryPart:FindFirstChild("ProximityAttachment");
    local v37;

    if ProximityAttachment then
        v37 = ProximityAttachment:FindFirstChild("ProximityInteraction");
    else
        v37 = ProximityAttachment;
    end;

    if not v37 then
        return;
    end;

    local u38 = false;
    v37.PromptHidden:Connect(function() -- Line: 242
        -- upvalues: u38 (ref)
        u38 = false;
    end);
    v37.PromptShown:Connect(function() -- Line: 245
        -- upvalues: u38 (ref), u36 (copy), ProximityAttachment (copy)
        u38 = true;

        while u38 do
            ProximityAttachment.WorldCFrame = u36:GetPivot() + Vector3.new(0, 4, 0);
            task.wait();
        end;
    end);
end;

function v1.Init() -- Line: 255
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("Dynamite", DynamiteAdded);
end;

return v1;