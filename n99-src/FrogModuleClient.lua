-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
game:GetService("RunService");

function PullPlayer(p2, p3, p4)
    -- upvalues: LocalPlayer (copy)
    local HumanoidRootPart = p2.Character.HumanoidRootPart;
    local Humanoid = LocalPlayer.Character.Humanoid;
    local _ = HumanoidRootPart.AssemblyMass;

    if Humanoid:GetState() ~= Enum.HumanoidStateType.Running then
        return;
    end;

    local v5 = (p3 * Vector3.new(1, 0, 1)).Unit * 500 + Vector3.new(0, 250, 0);
    Humanoid:ChangeState(Enum.HumanoidStateType.Flying);

    for _, child in pairs(LocalPlayer.Character:GetChildren()) do
        if child:IsA("BasePart") then
            child.Velocity = Vector3.new(0, 0, 0);
        end;
    end;

    HumanoidRootPart.AssemblyLinearVelocity = Vector3.new();
    HumanoidRootPart:ApplyImpulse(v5);
end;

function RunFrogAttackAnimation(u6, u7, p8)
    -- upvalues: LocalPlayer (copy), Client (copy)
    local v9 = p8 or {};
    print("attack anim", u7);

    if not u6.Parent then
        return;
    end;

    if not u7.Character and u7.Character:FindFirstChild("HumanoidRootPart") then
        return;
    end;

    local u10 = game.ReplicatedStorage.Assets.NpcAssets.FrogTongues:FindFirstChild(u6.Name):Clone();
    local Tongue = u10.Tongue;
    local TongueEnd = u10:FindFirstChild("TongueEnd");

    if v9.Poison then
        for _, descendant in pairs(u10:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Color = Color3.fromRGB(97, 255, 62);
            end;
        end;
    end;

    local v11 = u6.NPC.Animator:LoadAnimation(u6.Animations.FrogAttack);
    local Tongue2 = u6.Tongue;
    local HumanoidRootPart = u7.Character.HumanoidRootPart;
    local Attribute = u6:GetAttribute("TonguePullForce");
    local u12 = false;
    v11:Play();

    local function setTongueLength(p13, p14, p15) -- Line: 71
        -- upvalues: u10 (copy), HumanoidRootPart (copy), Tongue2 (copy), Tongue (copy), TongueEnd (copy), u6 (copy), u7 (copy), LocalPlayer (ref), Attribute (copy), u12 (ref)
        if not u10.Parent then
            return true;
        end;

        local v16 = p14 or HumanoidRootPart.Position;
        local v17 = v16 - Tongue2.Position;
        local v18 = v17.Magnitude * p13;
        local Unit = v17.Unit;
        local CFrame_lookAt_ret = CFrame.lookAt(Tongue2.Position, v16);
        local v19 = CFrame_lookAt_ret * CFrame.new(0, 0, -v18);
        Tongue.Size = Vector3.new(Tongue.Size.X, Tongue.Size.Y, v18);
        Tongue.CFrame = CFrame_lookAt_ret * CFrame.new(0, 0, -v18 / 2);

        if TongueEnd then
            TongueEnd:PivotTo(v19);
        end;

        u10.Parent = u6;

        if u7 == LocalPlayer and (p15 and Attribute) then
            if 1 - p13 < Attribute then
                local v20 = -Unit * 40;
                HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(v20.X, HumanoidRootPart.AssemblyLinearVelocity.Y, v20.Z);
                u12 = true;

                return;
            end;

            if u12 then
                HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 30, 0);
                u12 = false;
            end;
        end;
    end;

    u10.Parent = u6;
    Client.TweenModule.new(function(p21) -- Line: 115
        -- upvalues: setTongueLength (copy)
        setTongueLength(p21);
    end, 0.15):Play();
    task.wait(0.15);
    local Position = HumanoidRootPart.Position;
    Client.TweenModule.new(function(p22) -- Line: 122
        -- upvalues: setTongueLength (copy), Position (copy)
        setTongueLength(1 - p22, Position, true);
    end, 0.15):Play();
    task.wait(0.15);
    u10:Destroy();
    v11:Stop();
end;

function Preload()
    -- upvalues: Client (copy)
    local Animation = Instance.new("Animation");
    Animation.AnimationId = "rbxassetid://101155170229514";
    Client.UtilityAlec.preload({ Animation });
end;

Client.Events.NPCAttackAnimation:Connect(function(p23, ...) -- Line: 181
    if p23:GetAttribute("NPCType") == "Frog" then
        RunFrogAttackAnimation(p23, ...);
    end;
end);

function v1.Init() -- Line: 187
    task.spawn(function() -- Line: 188
        Preload();
    end);
end;

return v1;