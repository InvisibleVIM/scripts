-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local TweenService = game:GetService("TweenService");

function BurnItem(u2: userdata)
    -- upvalues: TweenService (copy)
    if not u2:GetAttribute("Burning") then
        u2.Archivable = true;
        local u3 = u2:Clone();
        u2:SetAttribute("Burning", true);
        u3:SetAttribute("Destroyed", true);
        u2.Parent = game.ReplicatedStorage.TempStorage;

        for i in pairs(u3:GetAttributes()) do
            u3:SetAttribute(i, nil);
        end;

        u3:RemoveTag("Interaction");
        local TweenInfo_new_ret = TweenInfo.new(0.5);

        for _, descendant in pairs(u3:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Color = Color3.fromRGB(48, 48, 48);
                descendant.Anchored = false;
                descendant.CanCollide = false;
                descendant.CanTouch = false;
                descendant.CanQuery = false;
                TweenService:Create(descendant, TweenInfo_new_ret, {
                    Transparency = 1
                }):Play();
            elseif descendant:IsA("Decal") then
                TweenService:Create(descendant, TweenInfo_new_ret, {
                    Transparency = 1
                }):Play();
            end;
        end;

        local PrimaryPart = u3.PrimaryPart;
        local u4 = nil;

        if PrimaryPart then
            for _, child in pairs(game.ReplicatedStorage.Assets.Particles.FireParticles:GetChildren()) do
                local u5 = child:Clone();
                u5.Parent = PrimaryPart;

                if u5:IsA("Highlight") then
                    u4 = u5;
                    u5.Adornee = u3;
                    TweenService:Create(u4, TweenInfo_new_ret, {
                        FillTransparency = 1
                    }):Play();
                elseif u5:IsA("ParticleEmitter") then
                    task.delay(0.5, function() -- Line: 53
                        -- upvalues: u5 (copy)
                        u5.Enabled = false;
                    end);
                end;
            end;

            local Attachment = Instance.new("Attachment", PrimaryPart);
            local LinearVelocity = Instance.new("LinearVelocity");
            LinearVelocity.Attachment0 = Attachment;
            LinearVelocity.VectorVelocity = Vector3.new(0, 3, 0);
            LinearVelocity.MaxForce = (1 / 0);
            LinearVelocity.Parent = PrimaryPart;
            local AngularVelocity = Instance.new("AngularVelocity");
            AngularVelocity.Attachment0 = Attachment;
            AngularVelocity.MaxTorque = (1 / 0);
            AngularVelocity.Parent = PrimaryPart;
        end;

        task.delay(0.75, function() -- Line: 71
            -- upvalues: u4 (ref), u3 (copy)
            if u4 then
                u4.Adornee = nil;
                u4:Destroy();
            end;

            task.wait(4);
            u3:Destroy();
        end);
        u3.Parent = workspace.Particles;

        return function() -- Line: 81
            -- upvalues: u2 (copy)
            task.delay(1, function() -- Line: 82
                -- upvalues: u2 (ref)
                if u2.Parent then
                    u2:SetAttribute("Burning", nil);
                    u2.Parent = workspace.Items;
                end;
            end);
        end;
    end;
end;

v1.BurnItem = BurnItem;
Client.Events.LavaBurnItem:Connect(BurnItem);

function LavaAdded(u6)
    -- upvalues: LocalPlayer (copy), Client (copy)
    if u6:GetAttribute("NoItemBurning") then
        return;
    end;

    u6.Touched:Connect(function(p7) -- Line: 99
        -- upvalues: u6 (copy), LocalPlayer (ref), Client (ref)
        local Parent = p7.Parent;

        if not Parent then
            return;
        end;

        if Parent:HasTag("Obsidiron") then
            return;
        end;

        if Parent:GetAttribute("NotBurnable") then
            return;
        end;

        if u6:GetAttribute("Volcano") and (Parent == LocalPlayer.Character or Parent:GetAttribute("PlayerBody") == LocalPlayer.UserId) then
            print("is player body");
            BurnItem(Parent);
            Parent:Destroy();
            Client.Events.RequestLavaBurnItem:InvokeServer(Parent, u6);

            return;
        end;

        if Parent:GetAttribute("NotAttackable") then
            return;
        end;

        if not Parent:GetAttribute("InteractedWith") then
            return;
        end;

        if Parent.Parent ~= workspace.Items and Parent.Parent ~= workspace.Characters then
            return;
        end;

        local v8 = (Parent:GetAttribute("Owner") == nil or Parent:GetAttribute("Owner") == LocalPlayer.UserId) and (Parent:GetAttribute("Interaction") and BurnItem(Parent));

        if v8 then
            if Parent:GetAttribute("Owner") == LocalPlayer.UserId then
                Client.Sound.Play("BurnItem", {
                    Volume = 0.4,
                    Replicate = true,
                    ReplicationProperties = {
                        Volume = 0.3,
                        Instance = LocalPlayer.Character.Head
                    }
                });
            end;

            local v9 = Client.Events.RequestLavaBurnItem:InvokeServer(Parent, u6);

            if not (v9 and v9.Success) then
                v8();
            end;
        end;
    end);
end;

function v1.Init() -- Line: 161
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("OnFirePart", LavaAdded);
end;

return v1;