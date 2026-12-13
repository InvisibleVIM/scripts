-- Workspace.Hide Hunt.GameplayFunctions
-- Decompiled with Potassium's decompiler.

local u1 = {
    PlayerDebounces = {},
    Connections = {},
    IdleConnections = {}
};
minigame = script.Parent;

function u1.SetUpProps(p2) -- Line: 10
    -- upvalues: u1 (copy)
    for _, child in ipairs(p2:GetChildren()) do
        if child:IsA("Model") then
            u1.SetUpModel(child);
        end;
    end;
end;

function u1.ClearProps(p3) -- Line: 18
    -- upvalues: u1 (copy)
    for _, child in ipairs(p3:GetChildren()) do
        if child:IsA("Model") and child:FindFirstChild("ClickPart") then
            child.ClickPart:Destroy();
        end;
    end;

    for _, v in ipairs(u1.Connections) do
        v:Disconnect();
    end;

    for _, v in ipairs(u1.IdleConnections) do
        v:Disconnect();
    end;
end;

function checkSeeker(p4, p5)
    for _, v in next, p4 do
        if v.Value == p5 then
            return true;
        end;
    end;

    return false;
end;

function u1.New(p6, p7, p8, p9) -- Line: 42
    local Instance_new_ret = Instance.new(p6);

    if p9 then
        for i, v in pairs(p9) do
            Instance_new_ret[i] = v;
        end;
    end;

    if p8 then
        Instance_new_ret.Name = p8;
    end;

    if p7 then
        Instance_new_ret.Parent = p7;
    end;

    return Instance_new_ret;
end;

function u1.SetUpModel(u10) -- Line: 54
    -- upvalues: u1 (copy)
    if u10.PrimaryPart == nil then
        local BoundingBox, v11 = u10:GetBoundingBox();
        u10.PrimaryPart = u1.New("Part", u10, "BoundingBox", {
            CanCollide = false,
            Anchored = true,
            Transparency = 1,
            Size = v11,
            CFrame = BoundingBox
        });
    end;

    local PrimaryPart = u10.PrimaryPart;
    PrimaryPart.Transparency = 1;
    local v12 = u1.New("Part", u10, "ClickPart", {
        Transparency = 1,
        Anchored = true,
        CanCollide = false,
        CFrame = PrimaryPart.CFrame,
        Size = Vector3.new(PrimaryPart.Size.X + 2, PrimaryPart.Size.Y + 2, PrimaryPart.Size.Z + 2)
    });
    local v13 = u1.New("ClickDetector", v12);
    minigame.Seekers:GetChildren();
    local v18 = v13.MouseClick:Connect(function(p14) -- Line: 71
        -- upvalues: u1 (ref), u10 (copy)
        local function _(p15, p16) -- Line: 72
            for _, v in next, p15 do
                if v.Value == p16 then
                    return true;
                end;
            end;

            return false;
        end;

        local Children = minigame.Seekers:GetChildren();
        local Name = p14.Name;
        local v17 = false;

        for _, v in next, Children do
            if v.Value == Name then
                v17 = true;
                break;
            end;
        end;

        if v17 == false then
            if u1.PlayerDebounces[p14] then
                return;
            end;

            u1.PlayerDebounces[p14] = true;
            u1.PlayerBecomeProp(p14, u10);
            wait(2);
            u1.PlayerDebounces[p14] = nil;
        end;
    end);
    table.insert(u1.Connections, v18);

    return u10;
end;

function u1.PlayerBecomeProp(p19, p20) -- Line: 93
    -- upvalues: u1 (copy)
    if not (p19 and (p19.Character and (p19.Character:FindFirstChild("Humanoid") and (p19.inround.Value ~= false and p19.Character.Humanoid.Health >= 5)))) then
        return;
    end;

    local Humanoid = p19.Character.Humanoid;

    if p19.Character.Humanoid.Health <= 0 then
        return;
    end;

    local Character = p19.Character;
    local v21 = p20:Clone();
    local Y = v21.BoundingBox.Size.Y;
    local HumanoidRootPart = p19.Character.HumanoidRootPart;
    local v22 = Humanoid.RigType == Enum.HumanoidRigType.R15 and (Humanoid.HipHeight + Humanoid.BodyHeightScale.Value or 3) or 3;

    for _, descendant in ipairs(v21:GetDescendants()) do
        if descendant:IsA("BasePart") and descendant ~= v21.PrimaryPart then
            u1.New("WeldConstraint", v21.PrimaryPart, "Weld", {
                Part0 = descendant,
                Part1 = v21.PrimaryPart
            });
            descendant.CanCollide = false;
            descendant.Anchored = false;
            descendant.Massless = true;
        end;
    end;

    v21.PrimaryPart.Anchored = false;
    v21.ClickPart:Destroy();
    v21:SetPrimaryPartCFrame(HumanoidRootPart.CFrame * CFrame.new(0, -1 * v22 + Y / 2, 0));
    local v23 = u1.New("Part", v21, "BindingPart", {
        Transparency = 1,
        CanCollide = false,
        CFrame = HumanoidRootPart.CFrame
    });
    u1.New("WeldConstraint", v21.PrimaryPart, "Weld", {
        Part0 = v23,
        Part1 = v21.PrimaryPart
    });

    for _, descendant in ipairs(Character:GetDescendants()) do
        if descendant:IsA("BasePart") or descendant:IsA("Decal") then
            descendant.Transparency = 1;
        elseif descendant:IsA("ParticleEmitter") then
            descendant.Enabled = false;
        end;
    end;

    if Character:FindFirstChild("Prop") then
        Character.Prop:Destroy();
    end;

    v21.Name = "Prop";
    v21.Parent = Character;
    local v24 = HumanoidRootPart.CFrame:ToObjectSpace(v23.CFrame);
    u1.New("Weld", v23, "Weld", {
        Part0 = HumanoidRootPart,
        Part1 = v23,
        C1 = v24:Inverse()
    });

    if u1.IdleConnections[p19] then
        for _, v in next, u1.IdleConnections[p19] do
            v:Disconnect();
        end;
    end;

    u1.IdleConnections[p19] = {};
    local v25 = u1.IdleConnections[p19];
    local u26 = tick();
    v25.IdleConnection = game:GetService("RunService").Heartbeat:Connect(function() -- Line: 147
        -- upvalues: u26 (ref), Character (copy)
        if tick() - u26 > 3 and Character:FindFirstChild("Prop") then
            Character.Prop.PrimaryPart.Anchored = true;
            Character.Prop.PrimaryPart.Anchored = true;

            for _, descendant in ipairs(Character.Prop:GetDescendants()) do
                if descendant:IsA("BasePart") then
                    descendant.Anchored = true;
                end;
            end;
        end;
    end);
    Humanoid.Changed:Connect(function() -- Line: 162
        -- upvalues: Humanoid (copy), u26 (ref), Character (copy)
        if Humanoid.MoveDirection ~= Vector3.new(0, 0, 0) then
            u26 = tick();

            if Character:FindFirstChild("Prop") then
                Character.Prop.PrimaryPart.Anchored = false;

                for _, descendant in ipairs(Character.Prop:GetDescendants()) do
                    if descendant:IsA("BasePart") then
                        descendant.Anchored = false;
                    end;
                end;
            end;
        end;
    end);
    Humanoid:GetPropertyChangedSignal("Jump"):Connect(function() -- Line: 175
        -- upvalues: u26 (ref), Character (copy)
        u26 = tick();

        if Character:FindFirstChild("Prop") then
            Character.Prop.PrimaryPart.Anchored = false;

            for _, descendant in ipairs(Character.Prop:GetDescendants()) do
                if descendant:IsA("BasePart") then
                    descendant.Anchored = false;
                end;
            end;
        end;
    end);
end;

return u1;