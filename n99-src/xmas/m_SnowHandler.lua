Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.SnowHandler
-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local TweenService = game:GetService("TweenService");
local u2 = false;

function PlaceFootprint(p3, p4)
    -- upvalues: Client (copy)
    local v5 = p3.CFrame * CFrame.new(p4 and 0.5 or -0.5, 0, 0);
    Client.Events.PlaceSnowFootprint:FireAllClients(v5);
end;

function CreateFootprint(p6)
    -- upvalues: Client (copy), TweenService (copy)
    local GroundPosition, v7 = Client.CollisionUtility.GetGroundPosition(p6.Position);

    if GroundPosition and (v7 and (v7.Material == Enum.Material.Snow and (v7.Instance.Name == "Grass" or v7.Instance.Name == "Snow"))) then
        local Instance = v7.Instance;
        local u8 = game.ReplicatedStorage.Assets.Christmas.SnowFootprint:Clone();
        local u9 = nil;
        u9 = Instance.AncestryChanged:Connect(function() -- Line: 31
            -- upvalues: u8 (copy), u9 (ref)
            if u8.Parent then
                u8:Destroy();
            end;

            u9:Disconnect();
        end);
        task.delay(30, function() -- Line: 38
            -- upvalues: u8 (copy), TweenService (ref), u9 (ref)
            local TweenInfo_new_ret = TweenInfo.new(2);

            for _, child in pairs(u8:GetChildren()) do
                if child:IsA("BasePart") and child.Transparency < 1 then
                    TweenService:Create(child, TweenInfo_new_ret, {
                        Transparency = 1
                    }):Play();
                end;
            end;

            task.wait(2.5);
            u8:Destroy();
            u9:Disconnect();
        end);
        u8:PivotTo(p6 - p6.Position + GroundPosition + Vector3.new(0, -u8.PrimaryPart.Size.Y / 2 + 0.05, 0));
        u8.Parent = workspace.Particles;
    end;
end;

Client.Events.PlaceSnowFootprint:Connect(function(p10: userdata, p11) -- Line: 60
    CreateFootprint(p11);
end);

function StartMoving(p12, p13)
    -- upvalues: u2 (ref), LocalPlayer (copy)
    local _ = p12.Position;
    local v14 = 0;
    local v15 = nil;
    u2 = true;
    PlaceFootprint(p12, true);

    while true do
        if not (p12.Parent and (p13.Parent and (p13.MoveDirection.Magnitude > 0.1 and (u2 and p13.FloorMaterial == Enum.Material.Snow)))) then
            u2 = false;

            return;
        end;

        if v15 and not v15.IsPlaying then
            v15 = nil;
        end;

        if v15 == nil then
            local PlayingAnimationTracks = p13:GetPlayingAnimationTracks();

            for _, v in pairs(PlayingAnimationTracks) do
                if v.Animation.Name == "WalkAnim" and (v15 == nil or v15 ~= v) then
                    v14 = v.TimePosition;
                    v15 = v;
                    break;
                end;
            end;
        end;

        local v16;

        if v15 then
            v16 = v15.TimePosition;

            if p13.FloorMaterial == Enum.Material.Snow and LocalPlayer:GetAttribute("Sledding") == nil then
                if v14 < 0.2 and v16 > 0.2 then
                    PlaceFootprint(p12, true);
                elseif v14 < 0.5 and v16 > 0.5 then
                    PlaceFootprint(p12, false);
                end;
            end;

            task.wait();
        else
            task.wait();
            v16 = v14;
        end;

        v14 = v16;
    end;
end;

function CharacterAdded(p17)
    -- upvalues: u2 (ref)
    local Humanoid = p17:WaitForChild("Humanoid");
    local HumanoidRootPart = p17:WaitForChild("HumanoidRootPart");
    local Running = HumanoidRootPart:WaitForChild("Running");
    u2 = false;

    local function update() -- Line: 123
        -- upvalues: Humanoid (copy), Running (copy)
        if Humanoid.FloorMaterial == Enum.Material.Snow then
            Humanoid.HipHeight = -0.4;
            Running.SoundId = "rbxassetid://117188087959039";
            Running.Volume = 0.15;

            return;
        end;

        Humanoid.HipHeight = 0;
        Running.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3";
        Running.Volume = 0.65;
    end;

    Humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(function() -- Line: 135
        -- upvalues: Humanoid (copy), Running (copy), u2 (ref), HumanoidRootPart (copy)
        if Humanoid.FloorMaterial == Enum.Material.Snow then
            Humanoid.HipHeight = -0.4;
            Running.SoundId = "rbxassetid://117188087959039";
            Running.Volume = 0.15;
        else
            Humanoid.HipHeight = 0;
            Running.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3";
            Running.Volume = 0.65;
        end;

        if Humanoid.MoveDirection.Magnitude > 0.1 and (not u2 and Humanoid.FloorMaterial == Enum.Material.Snow) then
            StartMoving(HumanoidRootPart, Humanoid);
        end;
    end);

    if Humanoid.FloorMaterial == Enum.Material.Snow then
        Humanoid.HipHeight = -0.4;
        Running.SoundId = "rbxassetid://117188087959039";
        Running.Volume = 0.15;
    else
        Humanoid.HipHeight = 0;
        Running.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3";
        Running.Volume = 0.65;
    end;

    Humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function() -- Line: 144
        -- upvalues: Humanoid (copy), u2 (ref), HumanoidRootPart (copy)
        if Humanoid.MoveDirection.Magnitude > 0.1 and (not u2 and Humanoid.FloorMaterial == Enum.Material.Snow) then
            StartMoving(HumanoidRootPart, Humanoid);
        end;
    end);
end;

function v1.Init() -- Line: 151
    -- upvalues: LocalPlayer (copy)
    task.spawn(function() -- Line: 158
        -- upvalues: LocalPlayer (ref)
        LocalPlayer.CharacterAdded:Connect(CharacterAdded);

        if LocalPlayer.Character then
            CharacterAdded(LocalPlayer.Character);
        end;
    end);
end;

return v1;