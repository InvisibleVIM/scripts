-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
Client.Events.UnlockJungleTempleAnimation:Connect(function(p2: userdata) -- Line: 8
    -- upvalues: Client (copy)
    if not p2 then
        return;
    end;

    if (workspace.CurrentCamera.Focus.Position - p2:GetPivot().Position).Magnitude > 400 then
        return;
    end;

    local Center = p2:WaitForChild("Functional"):WaitForChild("Center");
    Client.Sound.Play("StoneMechanism", {
        Volume = 1,
        Position = Center.Position
    });
    task.delay(1, function() -- Line: 24
        -- upvalues: Client (ref)
        Client.Events.StopSound:Fire("StoneMechanism", {
            FadeTime = 1
        });
    end);
    Client.CamShake.ShakeOnce(1.2, 22, 0.5, 8);
end);

function AnimateJungleTempleStairs(p3: userdata, p4: boolean)
    -- upvalues: Client (copy)
    if not p3 then
        return;
    end;

    if (workspace.CurrentCamera.Focus.Position - p3:GetPivot().Position).Magnitude > 400 then
        return;
    end;

    local Moving = p3:WaitForChild("Functional", 2):WaitForChild("Stairwell", 2):WaitForChild("Moving", 2);

    if not Moving then
        return;
    end;

    Client.Sound.Play("HeavyStoneSliding", {
        Volume = 0.3
    });
    local v5 = 0;

    for _, child in pairs(Moving:GetChildren()) do
        local v6 = tonumber(child.Name);

        if v6 > 0 then
            local Attribute = child:GetAttribute("OrigHeight");
            local Attribute2 = child:GetAttribute("OrigY");
            local u7 = Attribute;

            if p4 then
                u7 = u7 + v6;
            end;

            local Y = child.Size.Y;
            local v8 = v6 / 5;
            local v11 = Client.TweenModule.new(function(p9) -- Line: 68
                -- upvalues: Y (copy), u7 (ref), child (copy), Attribute2 (copy)
                local v10 = Y + (u7 - Y) * p9;
                child.Size = Vector3.new(child.Size.X, v10, child.Size.Z);
                child.CFrame = child.CFrame - child.Position + Vector3.new(child.Position.X, Attribute2 + v10 / 2, child.Position.Z);
            end, v8);

            if v5 >= v8 then
                v8 = v5;
            end;

            v11:Play();
            v5 = v8;
        end;
    end;

    task.delay(v5, function() -- Line: 84
        -- upvalues: Client (ref)
        Client.Sound.Play("HeavyStoneHit", {
            Volume = 0.3,
            Duplicate = true
        });
        Client.Events.StopSound:Fire("HeavyStoneSliding", {
            FadeTime = 0.15
        });
    end);
end;

Client.Events.AnimateJungleTempleStairs:Connect(AnimateJungleTempleStairs);
Client.Events.JungleTempleCollapsing:Connect(function(u12) -- Line: 95
    -- upvalues: Client (copy), LocalPlayer (copy), ReplicatedStorage (copy)
    local u13 = Client.CamShake.ShakeOnce(3, 20, 2, 4);
    local v14 = LocalPlayer.Character:GetPivot() + Vector3.new(0, 40, 0);
    Client.Utility.SpawnParticles("RocksRaining", v14, {
        Duration = 4
    });
    task.spawn(function() -- Line: 104
        -- upvalues: ReplicatedStorage (ref), LocalPlayer (ref), u12 (copy), u13 (copy)
        ReplicatedStorage.Core.Sounds.TempleRumbling:Play();
        local v15 = 0;

        while v15 < 5 do
            v15 = v15 + task.wait(0.1);

            if LocalPlayer.Character and LocalPlayer.Character:GetPivot().Y > u12.Y then
                print("LEFT CAVE");
                u13:StartFadeOut(0.1);
                break;
            end;
        end;

        ReplicatedStorage.Core.Sounds.TempleRumbling:Stop();
    end);
end);

function AddPodium(u16)
    -- upvalues: Client (copy), LocalPlayer (copy)
    local TouchZone = u16:WaitForChild("TouchZone");
    local u17 = u16:WaitForChild("Jungle Key");
    local u18 = false;
    u16:GetAttributeChangedSignal("GemAdded"):Connect(function() -- Line: 129
        -- upvalues: u16 (copy), u17 (copy), Client (ref), u18 (ref)
        local Attribute = u16:GetAttribute("GemAdded");

        for _, descendant in pairs(u17:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant.Name ~= "Main" then
                descendant.Transparency = Attribute and 0.2 or 1;
            end;
        end;

        if Attribute and not u16:GetAttribute("LocalAdded") then
            for _, child in pairs(u16.PrimaryPart.ItemAttach:GetChildren()) do
                child:Emit(child:GetAttribute("EmitCount") or 1);
            end;

            Client.Utility.SpawnParticles("TempleSkullPlaced", u17:GetPivot());

            return;
        end;

        u16:SetAttribute("LocalAdded", nil);
        u18 = false;
    end);
    TouchZone.Touched:Connect(function(p19) -- Line: 149
        -- upvalues: u18 (ref), u16 (copy), u17 (copy), Client (ref), LocalPlayer (ref)
        local Parent = p19.Parent;

        if u18 then
            return;
        end;

        if Parent:GetAttribute("BeingUsed") then
            return;
        end;

        if u16:GetAttribute("GemAdded") then
            return;
        end;

        if Parent:GetAttribute("Destroyed") then
            return;
        end;

        if u16:GetAttribute("LocalAdded") then
            return;
        end;

        if Parent:HasTag("JungleKey") then
            local function undo() -- Line: 169
                -- upvalues: u16 (ref), Parent (copy), u17 (ref)
                u16:SetAttribute("LocalAdded", nil);
                Parent:SetAttribute("BeingUsed", nil);
                Parent.Parent = workspace.Items;

                if not u16:GetAttribute("GemAdded") then
                    for _, descendant in pairs(u17:GetDescendants()) do
                        if descendant:IsA("BasePart") or descendant:IsA("Decal") then
                            descendant.Transparency = 1;
                        end;
                    end;
                end;
            end;

            u18 = true;
            Parent:SetAttribute("BeingUsed", true);
            u16:SetAttribute("LocalAdded", true);
            Parent.Parent = game.ReplicatedStorage.TempStorage;

            for _, descendant in pairs(u17:GetDescendants()) do
                if descendant:IsA("BasePart") and descendant.Name ~= "Main" then
                    descendant.Transparency = 0.2;
                end;
            end;

            for _, child in pairs(u16.PrimaryPart.ItemAttach:GetChildren()) do
                child:Emit(child:GetAttribute("EmitCount") or 1);
            end;

            Client.Utility.SpawnParticles("TempleSkullPlaced", u17:GetPivot());
            Client.Sound.Play("SkullPlaced", {
                Volume = 0.55,
                Replicate = true,
                Duplicate = true,
                ReplicationProperties = {
                    Volume = 0.4,
                    Instance = LocalPlayer.Character.Head
                }
            });
            local v20 = Client.Events.RequestAddJungleTempleGem:InvokeServer(Parent, u16);

            if not (v20 and v20.Success) then
                task.spawn(function() -- Line: 207
                    -- upvalues: undo (copy), u18 (ref)
                    wait(0.5);
                    undo();
                    wait(1);
                    u18 = false;
                end);
            end;
        end;
    end);
end;

function TemplePodiumAdded(p21: userdata)
    if not p21:IsDescendantOf(workspace) then
        return;
    end;

    local Functional = p21:WaitForChild("Functional");

    for _, child in pairs(Functional:WaitForChild("Podiums"):GetChildren()) do
        AddPodium(child);
    end;
end;

function v1.Init() -- Line: 229
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("JungleTemplePodium", TemplePodiumAdded);
end;

return v1;