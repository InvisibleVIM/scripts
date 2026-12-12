Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.IceSkatingModule
-- Decompiled with Potassium's decompiler.

local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local u2 = false;
local u3 = nil;
local u4 = nil;

function u1.IsIceSkating() -- Line: 10
    -- upvalues: u2 (ref)
    return u2;
end;

function u1.IsSlipping() -- Line: 14
    return SlippingOnIce == true;
end;

function u1.StartSkating() -- Line: 18
    -- upvalues: Client (copy), u2 (ref), LocalPlayer (copy), u4 (ref), u3 (ref), u1 (copy)
    Client.WalkspeedController.SetOverallSpeed("IceSkating", 0, "Vehicle");

    if Client.SledClient.IsSledding() then
        Client.SledClient.RequestExitSled();
    end;

    Client.Sound.Play("IceSkating");
    u2 = true;
    local HumanoidRootPart = LocalPlayer.Character:WaitForChild("HumanoidRootPart");
    local Humanoid = LocalPlayer.Character:WaitForChild("Humanoid");
    Humanoid.HipHeight = 0.4;
    u4 = Humanoid:LoadAnimation(game.ReplicatedStorage.Core.Animations.Character.IceSkate);
    u4:Play();
    local LinearVelocity = Instance.new("LinearVelocity");
    LinearVelocity.Attachment0 = HumanoidRootPart.RootAttachment;
    LinearVelocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis;
    LinearVelocity.MaxAxesForce = Vector3.new(100000, 0, 100000);
    LinearVelocity.Parent = HumanoidRootPart;
    u3 = LinearVelocity;
    LinearVelocity.VectorVelocity = HumanoidRootPart.Velocity * Vector3.new(1, 0, 1);
    local AlignOrientation = Instance.new("AlignOrientation");
    AlignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment;
    AlignOrientation.Attachment0 = HumanoidRootPart.RootAttachment;
    AlignOrientation.RigidityEnabled = false;
    AlignOrientation.Responsiveness = 50;
    AlignOrientation.Parent = HumanoidRootPart;
    local Attachment = Instance.new("Attachment");
    Attachment.Position = Vector3.new(-0.6, -3.39, -0.5);
    Attachment.Parent = HumanoidRootPart;
    local Attachment2 = Instance.new("Attachment");
    Attachment2.Position = Vector3.new(-0.65, -3.39, -0.5);
    Attachment2.Parent = HumanoidRootPart;
    local Trail = Instance.new("Trail");
    Trail.Attachment0 = Attachment;
    Trail.Attachment1 = Attachment2;
    Trail.Lifetime = 10;
    Trail.Brightness = 5;
    Trail.LightEmission = 1;
    Trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) });
    Trail.Parent = HumanoidRootPart;
    local Attachment3 = Instance.new("Attachment");
    Attachment3.Position = Vector3.new(0.6, -3.39, -0.5);
    Attachment3.Parent = HumanoidRootPart;
    local Attachment4 = Instance.new("Attachment");
    Attachment4.Position = Vector3.new(0.65, -3.39, -0.5);
    Attachment4.Parent = HumanoidRootPart;
    local u5 = Trail:Clone();
    u5.Attachment0 = Attachment3;
    u5.Attachment1 = Attachment4;
    u5.Parent = HumanoidRootPart;
    local v6 = false;
    local v7 = true;
    Trail.Enabled = false;
    u5.Enabled = false;
    Vector3.new();
    local v8 = 0;
    local u9 = nil;
    local u10 = 0;

    local function touchIceGate(u11: userdata) -- Line: 110
        -- upvalues: u9 (ref), u10 (ref), Client (ref)
        u11.BrickColor = BrickColor.new("Sea green");
        task.delay(2, function() -- Line: 112
            -- upvalues: u11 (copy)
            u11.Color = Color3.fromRGB(255, 152, 220);
        end);
        local Attribute = u11:GetAttribute("GateNumber");

        if Attribute ~= 1 then
            if u9 and Attribute == u9 + 1 then
                u9 = Attribute;
            end;

            return;
        end;

        local v12 = false;

        if u9 == u11.Parent:GetAttribute("NumberGates") then
            u10 = u10 + 1;
            local Parent = u11.Parent.Parent;

            if u10 >= 3 and Parent:GetAttribute("LapsComplete") == nil then
                Client.Events.IceSkatingLapsComplete:Fire(Parent);
                v12 = true;
            end;
        end;

        if v12 then
            Client.Interface.LapCounterLabel.Text = "Challenge complete!";
            Client.Interface.LapCounterLabel.Visible = true;
        else
            Client.Interface.LapCounterLabel.Text = "Laps: " .. u10;
            Client.Interface.LapCounterLabel.Visible = true;
        end;

        u9 = 1;
    end;

    local v14 = HumanoidRootPart.Touched:Connect(function(p13) -- Line: 146
        -- upvalues: touchIceGate (copy)
        if p13.Name == "IceRaceGate" then
            touchIceGate(p13);
        end;
    end);

    while Client.PlayerHandler.Alive do
        local task_wait_ret = task.wait();

        if not LinearVelocity.Parent then
            break;
        end;

        local v15 = workspace:Raycast(HumanoidRootPart.Position, Vector3.new(0, -20, 0), Client.CollisionUtility.DefaultParams);

        if v15 == nil then
            break;
        end;

        local Magnitude = (v15.Position - HumanoidRootPart.Position).Magnitude;

        if Magnitude < 3.41 and v15.Material ~= Enum.Material.Ice then
            break;
        end;

        local MoveDirection = Humanoid.MoveDirection;
        Humanoid.HipHeight = 0.4;
        local VectorVelocity = LinearVelocity.VectorVelocity;
        local _ = HumanoidRootPart.AssemblyLinearVelocity * Vector3.new(1, 0, 1);

        if IsNaN(VectorVelocity) then
            VectorVelocity = Vector3.new();
        end;

        local v16 = MoveDirection * 25 * task_wait_ret;

        if MoveDirection.Magnitude < 0.1 then
            if VectorVelocity.Magnitude > 35 * task_wait_ret then
                v16 = -VectorVelocity.Unit * 35 * task_wait_ret;
            else
                v16 = -VectorVelocity;
            end;
        end;

        local v17 = VectorVelocity + v16;
        local v18 = Client.WalkspeedController.IsSprinting() and 50 or 30;

        if v18 < v17.Magnitude then
            v17 = v17.Unit * v18;
        end;

        local AngleBetweenVectors, v19 = Client.Utility.GetAngleBetweenVectors(v17.Unit, MoveDirection);
        local v20 = 1.2217304763960306 * task_wait_ret;
        local v21 = math.min(AngleBetweenVectors, v20) * v19;

        if MoveDirection.Magnitude > 0.1 then
            if math.abs(v21) < v20 then
                v17 = CFrame.lookAlong(HumanoidRootPart.Position, MoveDirection).LookVector * v17.Magnitude;
            else
                v17 = (CFrame.lookAlong(HumanoidRootPart.Position, v17.Unit) * CFrame.Angles(0, v21, 0)).LookVector * v17.Magnitude;
            end;
        end;

        LinearVelocity.VectorVelocity = v17;

        if not IsNaN(v17.Unit) then
            AlignOrientation.CFrame = CFrame.lookAlong(HumanoidRootPart.Position, v17.Unit);
        end;

        local TimePosition = u4.TimePosition;

        if v8 < 0.4 and TimePosition > 0.4 then
            v6 = true;
            v7 = false;
        elseif v8 < 1.15 and TimePosition > 1.15 then
            v6 = false;
            v7 = true;
        end;

        if Magnitude > 3.41 then
            u5.Enabled = false;
            Trail.Enabled = false;
        else
            u5.Enabled = v6;
            Trail.Enabled = v7;
        end;

        local math_clamp_ret = math.clamp(v17.Magnitude / 30, 0.2, 2);
        u4:AdjustSpeed(Magnitude > 3.41 and 0.4 or math_clamp_ret);
        v8 = TimePosition;
    end;

    Humanoid.HipHeight = 0;
    u1.StopSkating();
    Client.Interface.LapCounterLabel.Visible = false;
    v14:Disconnect();
    local WorldCFrame = Attachment.WorldCFrame;
    local WorldCFrame2 = Attachment2.WorldCFrame;
    Attachment.Parent = workspace.Terrain;
    Attachment2.Parent = workspace.Terrain;
    Attachment.WorldCFrame = WorldCFrame;
    Attachment2.WorldCFrame = WorldCFrame2;
    local WorldCFrame3 = Attachment3.WorldCFrame;
    local WorldCFrame4 = Attachment4.WorldCFrame;
    Attachment3.Parent = workspace.Terrain;
    Attachment4.Parent = workspace.Terrain;
    Attachment3.WorldCFrame = WorldCFrame3;
    Attachment4.WorldCFrame = WorldCFrame4;
    AlignOrientation:Destroy();
    task.delay(11, function() -- Line: 293
        -- upvalues: Attachment (copy), Attachment2 (copy), Trail (copy), Attachment3 (copy), Attachment4 (copy), u5 (copy)
        Attachment:Destroy();
        Attachment2:Destroy();
        Trail:Destroy();
        Attachment3:Destroy();
        Attachment4:Destroy();
        u5:Destroy();
    end);
end;

LocalPlayer.CharacterAdded:Connect(function() -- Line: 303
    -- upvalues: u2 (ref), u1 (copy)
    if u2 then
        u1.StopSkating();
    end;
end);

function u1.StopSkating() -- Line: 309
    -- upvalues: u2 (ref), Client (copy), u3 (ref), u4 (ref)
    u2 = false;
    Client.Events.StopSound:Fire("IceSkating", {
        FadeTime = 0.2
    });

    if u3 then
        u3:Destroy();
        u3 = nil;
    end;

    if u4 then
        u4:Stop();
        u4 = nil;
    end;

    Client.WalkspeedController.RemoveSpeedChange("IceSkating");
end;

function TrackSlippingOnIce(p22)
    -- upvalues: LocalPlayer (copy), Client (copy)
    WalkingOnIce = true;
    local HumanoidRootPart = LocalPlayer.Character:WaitForChild("HumanoidRootPart");
    local Humanoid = LocalPlayer.Character:WaitForChild("Humanoid");
    local v23 = 0;

    if p22 and p22:GetAttribute("VerySlippery") then
        print("VERY SLIPPERY");
    end;

    local Position = HumanoidRootPart.Position;

    while Client.PlayerHandler.Alive do
        local task_wait_ret = task.wait();
        local Position2 = HumanoidRootPart.Position;
        local v24 = workspace:Raycast(Position2, Vector3.new(0, -20, 0), Client.CollisionUtility.DefaultParams);

        if v24 == nil or v24.Material ~= Enum.Material.Ice then
            break;
        end;

        local Magnitude = (v24.Position - HumanoidRootPart.Position).Magnitude;
        local _ = ((Position2 - Position) * Vector3.new(1, 0, 1)).Magnitude;
        local v25 = Humanoid.MoveDirection.Magnitude * Humanoid.WalkSpeed;

        if Client.SledClient.IsSledding() then
            v25 = (HumanoidRootPart.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude;
        end;

        v23 = v23 + v25 * task_wait_ret;

        if Magnitude < 3.01 and (v24.Material == Enum.Material.Ice and v23 >= 16) then
            SlipOnIce();
            break;
        end;
    end;

    WalkingOnIce = false;
end;

function SlipOnIce()
    -- upvalues: Client (copy)
    SlippingOnIce = true;

    if Client.SledClient.IsSledding() then
        Client.SledClient.RequestExitSled();
    end;

    Client.Sound.Play("SlipIce");
    Client.Events.PlayAnimation:Fire("SlipOnIce");
    Client.Events.PlayerSlippedOnIce:FireServer();
    Client.WalkspeedController.SetOverallSpeed("SlipOnIce", 0, "Vehicle");
    task.delay(3.5, function() -- Line: 382
        -- upvalues: Client (ref)
        Client.WalkspeedController.RemoveSpeedChange("SlipOnIce");
        SlippingOnIce = false;
    end);
end;

function IsNaN(p26)
    return p26 ~= p26;
end;

function CharacterAdded(u27)
    -- upvalues: Client (copy), LocalPlayer (copy), u2 (ref), u1 (copy)
    local Humanoid = u27:WaitForChild("Humanoid");
    local HumanoidRootPart = u27:WaitForChild("HumanoidRootPart");
    Humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(function() -- Line: 396
        -- upvalues: Client (ref), Humanoid (copy), LocalPlayer (ref), u27 (copy), HumanoidRootPart (copy), u2 (ref), u1 (ref)
        if not Client.PlayerHandler.Alive then
            return;
        end;

        if Humanoid.FloorMaterial == Enum.Material.Ice then
            while Client.PlayerHandler.Alive and (LocalPlayer.Character == u27 and Humanoid.FloorMaterial == Enum.Material.Ice) do
                local v28 = workspace:Raycast(HumanoidRootPart.Position, Vector3.new(0, -5, 0), Client.CollisionUtility.DefaultParams);
                local v29;

                if v28 then
                    v29 = (v28.Position - HumanoidRootPart.Position).Magnitude;
                else
                    v29 = v28;
                end;

                if v28 and (v29 < 3.01 and (v28.Instance.Name == "Ice" and not (u2 or (SlippingOnIce or WalkingOnIce)))) then
                    if LocalPlayer:GetAttribute("IceSkates") then
                        if not Client.SledClient.IsSledding() then
                            u1.StartSkating();
                        end;
                    else
                        TrackSlippingOnIce(v28.Instance);
                    end;
                end;

                task.wait();
            end;
        end;
    end);
end;

function u1.Init() -- Line: 437
    -- upvalues: LocalPlayer (copy)
    LocalPlayer.CharacterAdded:Connect(CharacterAdded);

    if LocalPlayer.Character then
        CharacterAdded(LocalPlayer.Character);
    end;
end;

return u1;