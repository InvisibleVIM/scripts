-- Decompiled with Potassium's decompiler.

game:GetService("CollectionService");
game:GetService("ReplicatedStorage");
game:GetService("TweenService");
local RunService = game:GetService("RunService");
local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
Random.new();
local u2 = {};
local u3 = {};

function v1.Init() -- Line: 19
    Connections();
end;

function PivotModelToProcessor(p4, p5)
    if not p5 then
        return;
    end;

    p4:PivotTo(p5:FindFirstChild("IntakeInner").CFrame + Vector3.new(0, 2, 0));

    for _, descendant in pairs(p4:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.CanCollide = false;
            descendant.CanQuery = false;
            descendant.CanTouch = false;
            descendant.Anchored = true;
        end;
    end;
end;

function SpinShrinkAndDescend(p6: userdata, p7: any)
    -- upvalues: RunService (copy)
    local v8 = 0;

    while true do
        local v9 = RunService.RenderStepped:Wait();
        v8 = v8 + v9;
        p6:PivotTo(p6:GetPivot() * CFrame.new(0, -2 * v9, 0) * CFrame.Angles(0, math.rad(360 * v9), 0));
        p6:ScaleTo((math.clamp(1 - v8, 0.1, 1)));

        if v8 >= 1 then
            p6:Destroy();
        end;

        if v8 > 1 then
            return;
        end;
    end;
end;

function ProcessItem(u10, u11, u12, p13)
    -- upvalues: u2 (copy), u3 (copy)
    u2[u11] = true;
    task.delay(15, function() -- Line: 56
        -- upvalues: u2 (ref), u11 (copy)
        u2[u11] = nil;
    end);
    local _ = u11:GetPivot().Position;
    local _ = u10:FindFirstChild("Intake").Position + Vector3.new(0, 2, 0);
    local u14 = u11:Clone();
    u2[u14] = true;
    task.delay(15, function() -- Line: 64
        -- upvalues: u2 (ref), u14 (copy)
        u2[u14] = nil;
    end);

    for _, descendant in pairs(u14:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Anchored = true;
        end;
    end;

    local v15 = u14:FindFirstChildWhichIsA("Highlight", true);

    if v15 then
        v15:Destroy();
    end;

    local v16 = u14:FindFirstChildWhichIsA("BillboardGui", true);

    if v16 then
        v16:Destroy();
    end;

    u14:PivotTo(u11.PrimaryPart.CFrame);
    u14.Parent = u11.Parent;
    u11:Destroy();
    table.insert(u3, u14);
    task.spawn(function() -- Line: 89
        -- upvalues: u14 (copy), u10 (copy), u12 (copy), u3 (ref)
        PivotModelToProcessor(u14, u10);
        SpinShrinkAndDescend(u14, u12);

        if u14 then
            for i, v in pairs(u3) do
                if v == u14 then
                    table.remove(u3, i);
                end;
            end;
        end;
    end);
end;

function Connections()
    -- upvalues: Client (copy), u2 (copy), LocalPlayer (copy)
    Client.Events.ProcessItemToBiofuel:Connect(ProcessItem);
    Client.Utility.ForAllTagged("BiofuelProcessor", function(u17) -- Line: 106
        -- upvalues: u2 (ref), LocalPlayer (ref), Client (ref)
        local TouchZone = u17:WaitForChild("TouchZone");
        local AllowProcess = u17:WaitForChild("AllowProcess");
        TouchZone.Touched:Connect(function(p18) -- Line: 110
            -- upvalues: u2 (ref), AllowProcess (copy), LocalPlayer (ref), u17 (copy), Client (ref)
            local Parent = p18.Parent;

            if Parent and Parent.Parent then
                if u2[Parent] then
                    return;
                end;

                if not AllowProcess:GetAttribute(string.gsub(Parent.Name, "%W", "_")) then
                    return;
                end;

                local Attribute = Parent:GetAttribute("Owner");

                if Attribute == nil or Attribute == LocalPlayer.UserId then
                    local _ = Parent.Parent;
                    task.spawn(function() -- Line: 125
                        -- upvalues: u17 (ref), Parent (copy)
                        ProcessItem(u17, Parent, true);
                    end);
                    local v19 = Client.Events.RequestProcessToBiofuel:InvokeServer(u17, Parent);

                    if v19 then
                        local _ = v19.Success;
                    end;
                end;
            end;
        end);
    end);
end;

return v1;