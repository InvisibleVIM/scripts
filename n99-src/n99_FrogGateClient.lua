-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
Client.Events.UnlockGateAnimation:Connect(function(u2) -- Line: 6
    -- upvalues: Client (copy)
    if not (u2 and u2.Parent) then
        return;
    end;

    task.wait(0.5);

    for _, child in pairs(u2.Functional:GetChildren()) do
        if child.Name == "FrogLock" then
            local Key = child.Key;
            local Pivot = Key:GetPivot();
            Client.TweenModule.new(function(p3) -- Line: 18
                -- upvalues: Key (copy), Pivot (copy)
                Key:PivotTo(Pivot * CFrame.Angles(0, 0, -1.5707963267948966 * p3));
            end, 1):Play();
        end;
    end;

    if u2:FindFirstChild("Functional") and u2.Functional:FindFirstChild("TouchZone") then
        u2.Functional.TouchZone.Unlock:Play();
    end;

    task.wait(1.25);
    local Pivot = u2:GetPivot();
    Client.TweenModule.new(function(p4) -- Line: 32
        -- upvalues: u2 (copy), Pivot (copy)
        u2:PivotTo(Pivot + Vector3.new(0, 14 * p4, 0));
    end, 5):Play();

    if u2:FindFirstChild("Functional") and u2.Functional:FindFirstChild("TouchZone") then
        u2.Functional.TouchZone.Opening:Play();
    end;
end);

function AddLock(u5)
    u5:GetAttributeChangedSignal("Unlocked"):Connect(function() -- Line: 42
        -- upvalues: u5 (copy)
        for _, descendant in pairs(u5.Key:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant.Name ~= "Main" then
                descendant.Transparency = 0;
            elseif descendant:IsA("PointLight") then
                descendant.Enabled = true;
            end;
        end;
    end);
end;

local u6 = {};

function GetEmptyLock(p7)
    -- upvalues: u6 (copy)
    local Functional = p7:WaitForChild("Functional");

    for _, child in pairs(Functional:GetChildren()) do
        if child.Name == "FrogLock" and not (child:GetAttribute("Unlocked") or u6[child]) then
            return child;
        end;
    end;
end;

function ConnectFrogGate(u8)
    -- upvalues: LocalPlayer (copy), u6 (copy), Client (copy)
    u8:WaitForChild("Functional"):WaitForChild("TouchZone").Touched:Connect(function(p9) -- Line: 67
        -- upvalues: u8 (copy), LocalPlayer (ref), u6 (ref), Client (ref)
        local Parent = p9.Parent;
        local u10 = GetEmptyLock(u8);

        if Parent:GetAttribute("Owner") and Parent:GetAttribute("Owner") ~= LocalPlayer.UserId then
            return;
        end;

        if not u10 then
            return;
        end;

        if u6[Parent] then
            return;
        end;

        if u10:GetAttribute("Unlocked") then
            return;
        end;

        if Parent:GetAttribute("Destroyed") then
            return;
        end;

        if Parent.Name == "Frog Key" then
            local function undo() -- Line: 88
                -- upvalues: u6 (ref), Parent (copy), u10 (copy)
                u6[Parent] = nil;
                u6[u10] = nil;
                Parent.Parent = workspace.Items;

                if not u10:GetAttribute("Unlocked") then
                    for _, descendant in pairs(u10.Key:GetDescendants()) do
                        if descendant:IsA("BasePart") then
                            descendant.Transparency = 1;
                        elseif descendant:IsA("PointLight") then
                            descendant.Enabled = false;
                        end;
                    end;
                end;
            end;

            u6[Parent] = true;
            u6[u10] = true;
            Parent.Parent = game.ReplicatedStorage.TempStorage;

            for _, descendant in pairs(u10.Key:GetDescendants()) do
                if descendant:IsA("BasePart") and descendant.Name ~= "Main" then
                    descendant.Transparency = 0;
                elseif descendant:IsA("PointLight") then
                    descendant.Enabled = true;
                end;
            end;

            if u8:FindFirstChild("Functional") and u8.Functional:FindFirstChild("TouchZone") then
                u8.Functional.TouchZone.KeyAdded:Play();
            end;

            local v11 = Client.Events.RequestAddFrogKey:InvokeServer(Parent, u10);

            if not (v11 and v11.Success) then
                task.spawn(function() -- Line: 120
                    -- upvalues: undo (copy)
                    wait(0.5);
                    undo();
                end);
            end;
        end;
    end);
end;

function AddLockOld(u12)
    -- upvalues: Client (copy)
    local TouchZone = u12:WaitForChild("TouchZone");
    local u13 = false;
    local u14 = nil;
    u12:GetAttributeChangedSignal("Unlocked"):Connect(function() -- Line: 134
        -- upvalues: u14 (ref), u12 (copy)
        u14:Disconnect();

        for _, descendant in pairs(u12.Key:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant.Name ~= "Main" then
                descendant.Transparency = 0;
            elseif descendant:IsA("PointLight") then
                descendant.Enabled = true;
            end;
        end;
    end);
    u14 = TouchZone.Touched:Connect(function(p15) -- Line: 145
        -- upvalues: u13 (ref), u12 (copy), Client (ref)
        local Parent = p15.Parent;

        if u13 then
            return;
        end;

        if Parent:GetAttribute("BeingUsed") then
            return;
        end;

        if u12:GetAttribute("Unlocked") then
            return;
        end;

        if Parent:GetAttribute("Destroyed") then
            return;
        end;

        if Parent.Name == "Frog Key" then
            local function u16() -- Line: 162
                -- upvalues: Parent (copy), u12 (ref)
                Parent:SetAttribute("BeingUsed", nil);
                Parent.Parent = workspace.Items;

                if not u12:GetAttribute("Unlocked") then
                    for _, descendant in pairs(u12.Key:GetDescendants()) do
                        if descendant:IsA("BasePart") then
                            descendant.Transparency = 1;
                        elseif descendant:IsA("PointLight") then
                            descendant.Enabled = false;
                        end;
                    end;
                end;
            end;

            u13 = true;
            Parent:SetAttribute("BeingUsed", true);
            Parent.Parent = game.ReplicatedStorage.TempStorage;

            for _, descendant in pairs(u12.Key:GetDescendants()) do
                if descendant:IsA("BasePart") and descendant.Name ~= "Main" then
                    descendant.Transparency = 0;
                elseif descendant:IsA("PointLight") then
                    descendant.Enabled = true;
                end;
            end;

            local v17 = Client.Events.RequestAddFrogKey:InvokeServer(Parent, u12);

            if not (v17 and v17.Success) then
                task.spawn(function() -- Line: 189
                    -- upvalues: u16 (copy), u13 (ref)
                    wait(0.5);
                    u16();
                    wait(1);
                    u13 = false;
                end);
            end;
        end;
    end);
end;

function FrogGateAdded(p18)
    if not p18:IsDescendantOf(workspace) then
        return;
    end;

    local Functional = p18:WaitForChild("Functional");

    for _, child in pairs(Functional:GetChildren()) do
        if child.Name == "FrogLock" then
            AddLock(child);
        end;
    end;

    ConnectFrogGate(p18);
end;

function v1.Init() -- Line: 215
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("FrogGate", FrogGateAdded);
end;

return v1;