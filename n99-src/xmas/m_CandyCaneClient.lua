Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.CandyCaneClient
-- Decompiled with Potassium's decompiler.

local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local TweenService = game:GetService("TweenService");
local Random_new_ret = Random.new();

function FlyCandy(u2)
    -- upvalues: Random_new_ret (copy), LocalPlayer (copy)
    if u2:GetAttribute("Animating") then
        return;
    end;

    u2:SetAttribute("Animating", true);
    u2:SetAttribute("Taken", true);
    task.spawn(function() -- Line: 17
        -- upvalues: u2 (copy), Random_new_ret (ref), LocalPlayer (ref)
        for _, descendant in pairs(u2:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Anchored = true;
                descendant.CanCollide = false;
                descendant.CanQuery = false;
            end;
        end;

        local Pivot = u2:GetPivot();
        local Position = Pivot.Position;
        local v3 = Random_new_ret:NextInteger(-60, 60);
        local math_rad_ret = math.rad(v3);
        local Magnitude = (LocalPlayer.Character.HumanoidRootPart.Position - Position).Magnitude;
        local v4 = 0;

        while true do
            v4 = v4 + task.wait();

            if not LocalPlayer.Character then
                break;
            end;

            local math_clamp_ret = math.clamp(v4 / 0.3, 0, 1);
            local Position2 = LocalPlayer.Character.HumanoidRootPart.Position;
            local v5 = Pivot.Position:Lerp(Position2, math_clamp_ret);
            local v6 = math.sin((Position2 - v5).Magnitude / Magnitude * 3.141592653589793) * 3;
            local v7 = CFrame.lookAt(v5, Position2) * CFrame.Angles(0, 0, math_rad_ret) * CFrame.new(0, v6, 0);
            u2:PivotTo(Pivot - Pivot.Position + v7.Position);

            if v4 >= 0.3 then
                break;
            end;
        end;

        for _, descendant in pairs(u2:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Transparency = 1;
            end;
        end;

        u2:GetPivot();
        task.spawn(function() -- Line: 70
            -- upvalues: u2 (ref)
            local _ = u2.PrimaryPart.Trail.Color;
        end);
        local Attribute = u2:GetAttribute("CandyCaneSource");
        AddCandy(1, Attribute);
        task.wait(2);
        u2:Destroy();
    end);
end;

function AddCandy(p8, p9)
    -- upvalues: Client (copy)
    Client.Events.RequestCollectCandyCane:FireServer(p8, p9);
end;

function u1.TakeClient(p10) -- Line: 87
    print("take", p10);
    p10:RemoveTag("Interaction");
    p10:SetAttribute("Interaction", nil);
    FlyCandy(p10);
end;

function SpawnCandyCane(p11, u12: string, p13: vector)
    -- upvalues: Random_new_ret (copy), LocalPlayer (copy), u1 (copy)
    if game.ReplicatedStorage:GetAttribute("GameMode") == "UpdateParty" then
        return;
    end;

    local u14 = game.ReplicatedStorage.Assets.Christmas["Candy Cane"]:Clone();

    for _, descendant in pairs(u14:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.CollisionGroup = "CandyCanes";
        end;
    end;

    local CFrame_Angles_ret = CFrame.Angles(Random_new_ret:NextNumber() * 3.141592653589793 * 2, Random_new_ret:NextNumber() * 3.141592653589793 * 2, Random_new_ret:NextNumber() * 3.141592653589793 * 2);
    u14:PivotTo(p11 * CFrame_Angles_ret);
    u14.Parent = workspace.Christmas.CandyCanes;
    u14.PrimaryPart:ApplyImpulse(p13 or p11.LookVector * 50);
    u14.PrimaryPart:ApplyAngularImpulse(CFrame_Angles_ret.LookVector * 20);
    u14:SetAttribute("CandyCaneSource", u12);
    task.delay(30, function() -- Line: 119
        -- upvalues: u14 (copy), LocalPlayer (ref), u1 (ref), u12 (copy)
        if u14:GetAttribute("Animating") then
            return;
        end;

        if u14.Parent == workspace.Christmas.CandyCanes and LocalPlayer.Parent == game.Players then
            print("timeout candy");

            if LocalPlayer.Character and (u14:GetPivot().Position - LocalPlayer.Character:GetPivot().Position).Magnitude < 30 then
                u1.TakeClient(u14);

                return;
            end;

            u14:Destroy();
            AddCandy(1, u12);
        end;
    end);
end;

u1.SpawnCandyCane = SpawnCandyCane;

function PlayCandyAnimation(p15)
    -- upvalues: Client (copy), TweenService (copy), LocalPlayer (copy)
    local CandyCaneCount = Client.Interface.CandyCaneCount;
    local CandyBig = CandyCaneCount.CandyBig;
    TweenService:Create(CandyBig, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
        Size = UDim2.new(1.7, 0, 1.7, 0)
    }):Play();
    task.spawn(function() -- Line: 146
        -- upvalues: TweenService (ref), CandyBig (copy)
        wait(0.15);
        TweenService:Create(CandyBig, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
            Size = UDim2.new(1.3, 0, 1.3, 0)
        }):Play();
    end);
    task.spawn(function() -- Line: 150
        -- upvalues: CandyCaneCount (copy), LocalPlayer (ref)
        wait(0.075);
        CandyCaneCount.Count.Text = LocalPlayer:GetAttribute("CandyCanes") or 0;
    end);

    for i = 1, p15 or 1 do
        local u16 = CandyCaneCount.SmallCandy:Clone();
        u16.Name = "CandyParticle";
        u16.ImageColor3 = Color3.fromRGB(255, 0, 0);
        u16.Parent = CandyCaneCount;
        u16.ZIndex = CandyBig.ZIndex + 1;
        u16.AnchorPoint = Vector2.new(0.5, 0.5);
        u16.Visible = true;
        local v17 = math.random() * 3.141592653589793 * 2;
        local math_random_ret = math.random(80, 150);
        local u18 = math.cos(v17) * math_random_ret;
        local u19 = math.sin(v17) * math_random_ret - 50;
        local u20 = tick();
        local AbsoluteSize = CandyCaneCount.AbsoluteSize;
        local u21 = nil;
        u21 = game:GetService("RunService").RenderStepped:Connect(function() -- Line: 178
            -- upvalues: u20 (copy), u21 (ref), u16 (copy), u18 (copy), u19 (copy), CandyBig (copy), AbsoluteSize (copy)
            local v22 = tick() - u20;

            if v22 >= 1.5 then
                u21:Disconnect();
                u16:Destroy();

                return;
            end;

            u16.Position = UDim2.new(CandyBig.Position.X.Scale + u18 * v22 / AbsoluteSize.X, 0, 0.5 + (u19 * v22 + 300 * v22 * v22) / AbsoluteSize.Y, 0);

            if v22 > 1 then
                u16.ImageTransparency = (v22 - 1) / 0.5;
            end;

            u16.Rotation = v22 * 80;
        end);
        local _ = i;
    end;
end;

local u23 = nil;

function u1.Init() -- Line: 205
    -- upvalues: Client (copy), LocalPlayer (copy), u23 (ref)
    local CandyCaneCount = Client.Interface.CandyCaneCount;
    local u24 = LocalPlayer:GetAttribute("CandyCanes") or 0;
    CandyCaneCount.Visible = false;
    CandyCaneCount.Count.Text = u24;

    local function scheduleHide() -- Line: 211
        -- upvalues: u23 (ref), CandyCaneCount (copy)
        if u23 then
            task.cancel(u23);
        end;

        u23 = task.delay(25, function() -- Line: 215
            -- upvalues: CandyCaneCount (ref), u23 (ref)
            CandyCaneCount.Visible = false;
            u23 = nil;
        end);
    end;

    LocalPlayer:GetAttributeChangedSignal("CandyCanes"):Connect(function() -- Line: 221
        -- upvalues: LocalPlayer (ref), u24 (ref), CandyCaneCount (copy), u23 (ref)
        local v25 = LocalPlayer:GetAttribute("CandyCanes") or 0;
        local v26 = v25 - u24;

        if u24 < v25 then
            PlayCandyAnimation((math.clamp(v26, 1, 3)));
        end;

        if u24 ~= v25 or u24 ~= 0 then
            CandyCaneCount.Visible = true;
        end;

        u24 = v25;

        if u23 then
            task.cancel(u23);
        end;

        u23 = task.delay(25, function() -- Line: 215
            -- upvalues: CandyCaneCount (ref), u23 (ref)
            CandyCaneCount.Visible = false;
            u23 = nil;
        end);
    end);
end;

return u1;