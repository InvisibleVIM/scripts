-- Decompiled with Potassium's decompiler.

local TweenService = game:GetService("TweenService");
local RunService = game:GetService("RunService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local v1 = {};
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
Random.new();
local u2 = {};
local u3 = 0;
local u4 = nil;

function EmitParticles(p5)
    -- upvalues: u2 (copy)
    for _, v in pairs(u2) do
        if v:IsA("ParticleEmitter") and (string.find(v.Name, p5 .. "_") or string.find(v.Name, "All_")) then
            v:Clear();
            local Attribute = v:GetAttribute("EmitCount");
            local Attribute2 = v:GetAttribute("EmitDelay");
            local Attribute3 = v:GetAttribute("EmitDuration");
            local u6 = Attribute == nil and 0 or Attribute;
            local u7 = Attribute3 == nil and 0 or Attribute3;
            task.delay(Attribute2 == nil and 0 or Attribute2, function() -- Line: 33
                -- upvalues: v (copy), u6 (ref), u7 (ref)
                v:Emit(u6);

                if u7 ~= 0 then
                    v.Enabled = true;
                    task.delay(u7, function() -- Line: 37
                        -- upvalues: v (ref)
                        v.Enabled = false;
                    end);
                end;
            end);
        end;
    end;
end;

local u8 = 0;
local u9 = {};
local u10 = {};

function SacrificeReceived(p11)
    -- upvalues: u3 (ref), u4 (ref), u8 (ref), u9 (copy), u10 (ref), TweenService (copy)
    u3 = p11;

    if not u4 then
        return;
    end;

    u8 = u8 + 1;
    local u12 = u8;
    local Sacrifice = u4:WaitForChild("Functional"):WaitForChild("Sacrifice");
    local Lanterns = Sacrifice:WaitForChild("Lanterns");

    for i, v in pairs(u9) do
        v:Cancel();
        u9[i] = nil;
    end;

    if p11 == 8 then
        local v13 = Sacrifice.Altar:WaitForChild("Platform").LargeSound:Clone();
        v13.Parent = Sacrifice.Altar.Platform;
        v13:Play();
        u10 = {};
    elseif p11 > 0 then
        local v14 = Sacrifice.Altar:WaitForChild("Platform").SmallSound:Clone();
        v14.Parent = Sacrifice.Altar.Platform;
        v14:Play();
    end;

    local v15 = true;

    for i = 1, 8 do
        if u10[i] == nil then
            v15 = false;
            break;
        end;

        local _ = i;
    end;

    for i = 1, 8 do
        local v16 = Lanterns:WaitForChild(i);
        local v17;

        if v16 then
            v16:WaitForChild("Part");
            v17 = i;

            for _, descendant in pairs(v16.Light:GetDescendants()) do
                if descendant:IsA("PointLight") then
                    descendant.Enabled = v17 <= p11;
                end;

                if descendant:IsA("BasePart") then
                    if p11 == 8 then
                        descendant.Material = Enum.Material.Neon;

                        if v15 then
                            descendant.Color = Color3.fromRGB(255, 85, 255);
                        else
                            descendant.Color = Color3.fromRGB(213, 70, 34);
                        end;

                        local v18 = TweenService:Create(descendant, TweenInfo.new(4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                            Color = Color3.fromRGB(0, 0, 0)
                        });
                        table.insert(u9, v18);
                        v18:Play();
                        task.spawn(function() -- Line: 105
                            -- upvalues: u12 (copy), u8 (ref)
                            wait(4);
                            local _ = u12 == u8;
                        end);
                    elseif v17 <= p11 then
                        descendant.Material = Enum.Material.Neon;

                        if u10[v17] then
                            descendant.Color = Color3.fromRGB(255, 85, 255);
                        else
                            descendant.Color = Color3.fromRGB(213, 115, 61);
                        end;
                    else
                        descendant.Color = Color3.fromRGB(0, 0, 0);
                    end;
                end;
            end;
        else
            v17 = i;
        end;
    end;

    if p11 == 0 then
        return;
    end;

    if p11 ~= 8 then
        EmitParticles("Red");

        return;
    end;

    u3 = 0;

    if v15 then
        EmitParticles("Purple");

        return;
    end;

    EmitParticles("Red");
end;

Client.Events.AddSacrificeParticles:Connect(function(p19) -- Line: 140
    -- upvalues: ReplicatedStorage (copy)
    local u20 = ReplicatedStorage.Assets.Particles.LavaSplashVFX:Clone();
    u20:PivotTo(CFrame.new(p19.Position) + Vector3.new(0, 32, 0));
    u20.Parent = workspace.Particles;
    u20.LavaSplashVfx.Sound:Play();

    for _, descendant in pairs(u20:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") then
            descendant:Clear();
            local Attribute = descendant:GetAttribute("EmitCount");
            local Attribute2 = descendant:GetAttribute("EmitDelay");
            local Attribute3 = descendant:GetAttribute("EmitDuration");
            local u21 = Attribute == nil and 0 or Attribute;
            local u22 = Attribute3 == nil and 0 or Attribute3;
            task.delay(Attribute2 == nil and 0 or Attribute2, function() -- Line: 158
                -- upvalues: descendant (copy), u21 (ref), u22 (ref)
                descendant:Emit(u21);

                if u22 ~= 0 then
                    descendant.Enabled = true;
                    task.delay(u22, function() -- Line: 164
                        -- upvalues: descendant (ref)
                        descendant.Enabled = false;
                    end);
                end;
            end);
        end;
    end;

    task.spawn(function() -- Line: 173
        -- upvalues: u20 (copy)
        wait(10);
        u20:Destroy();
    end);
end);
Client.Events.SacrificeAdded:Connect(function(u23, u24, u25) -- Line: 179
    -- upvalues: u4 (ref), ReplicatedStorage (copy), TweenService (copy), u10 (ref), RunService (copy)
    local u26 = nil;
    task.spawn(function() -- Line: 182
        -- upvalues: u24 (copy), u4 (ref), u26 (ref), u25 (copy), ReplicatedStorage (ref), TweenService (ref)
        wait(2);
        local v27 = u24 - workspace:GetServerTimeNow();

        if v27 > 0 and (u4 and (u4:FindFirstChild("Functional") and (u4.Functional:FindFirstChild("Sacrifice") and u4.Functional.Sacrifice:FindFirstChild("Fuse")))) then
            u26 = u25 and ReplicatedStorage.Assets.Particles.VolcanoEasterSparks:Clone() or ReplicatedStorage.Assets.Particles.VolcanoSparks:Clone();
            u26:PivotTo(u4.Functional.Sacrifice.Fuse.Start.WorldCFrame);
            u26.Parent = workspace.Particles;
            u26.Sound:Play();
            TweenService:Create(u26, TweenInfo.new(v27, Enum.EasingStyle.Linear), {
                CFrame = u4.Functional.Sacrifice.Fuse.End.WorldCFrame
            }):Play();
        end;
    end);

    if u24 > workspace:GetServerTimeNow() then
        local u28 = nil;
        u28 = RunService.Heartbeat:Connect(function() -- Line: 211
            -- upvalues: u24 (copy), u26 (ref), u25 (copy), u10 (ref), u23 (copy), u28 (ref)
            if u24 <= workspace:GetServerTimeNow() then
                if u26 then
                    u26:Destroy();
                end;

                if u25 then
                    u10[u23] = true;
                else
                    u10 = {};
                end;

                SacrificeReceived(u23);
                u28:Disconnect();
            end;
        end);

        return;
    end;

    if u26 then
        u26:Destroy();
    end;

    if u25 then
        u10[u23] = true;
    else
        u10 = {};
    end;

    SacrificeReceived(u23);
end);

function VolcanoAdded(p29)
    -- upvalues: u4 (ref), u3 (ref), u2 (copy)
    if not p29:IsDescendantOf(workspace) then
        return;
    end;

    u4 = p29;
    SacrificeReceived(u3 or 0);

    for _, descendant in pairs(p29:WaitForChild("Functional"):WaitForChild("Sacrifice"):WaitForChild("Altar"):WaitForChild("Platform"):GetDescendants()) do
        if descendant:IsA("ParticleEmitter") and not table.find(u2, descendant) then
            table.insert(u2, descendant);
        end;
    end;
end;

function v1.Init() -- Line: 251
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("Volcano", VolcanoAdded);
end;

return v1;