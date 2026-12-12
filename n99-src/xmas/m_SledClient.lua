Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.SledClient
-- Decompiled with Potassium's decompiler.

local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local UserInputService = game:GetService("UserInputService");
local u2 = nil;
local u3 = {};

local function SetReindeerLookForward(p4: userdata, p5: boolean) -- Line: 11
    -- upvalues: u3 (copy)
    local v6 = u3[p4];

    if not p5 then
        if v6 then
            v6:Stop();
            u3[p4] = nil;
        end;

        return;
    end;

    if v6 then
        return;
    end;

    local v7 = p4:FindFirstChild("Cargo") and p4.Cargo:FindFirstChild("Reindeer");
    local v8 = v7 and v7:FindFirstChild("Animations") and v7.Animations:FindFirstChild("LookForward");

    if v7 then
        v7 = v7:FindFirstChildWhichIsA("Animator", true);
    end;

    if v8 and v7 then
        local v9 = v7:LoadAnimation(v8);
        v9.Looped = true;
        v9:Play();
        u3[p4] = v9;
    end;
end;

Client.InteractionHandler.RegisterInteraction("Sled", function(p10: userdata) -- Line: 34
    -- upvalues: u1 (copy)
    u1.RequestEnterSled(p10);
end);

function IsNaN(p11)
    return p11 ~= p11;
end;

function u1.IsSledding() -- Line: 42
    -- upvalues: u2 (ref)
    return u2 ~= nil;
end;

function StartDrivingSled()
    -- upvalues: u2 (ref), LocalPlayer (copy), Client (copy), u1 (copy)
    local u12 = u2;
    local PrimaryPart = u12.PrimaryPart;
    local HumanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart");
    local Humanoid = LocalPlayer.Character:FindFirstChild("Humanoid");
    LocalPlayer.Character:FindFirstChild("Torso");
    local Part = Instance.new("Part");
    Part.Size = Vector3.new(5, 2, 8);
    Part.Transparency = 1;
    Part.Massless = true;
    Part.CFrame = HumanoidRootPart.CFrame * CFrame.new(0, 0.5, -(Part.Size.Z / 2));
    Part.Name = "SledZone";
    Part.CollisionGroup = "Vehicles";
    local Attachment = Instance.new("Attachment", Part);
    local LinearVelocity = Instance.new("LinearVelocity");
    LinearVelocity.Attachment0 = Attachment;
    LinearVelocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis;
    LinearVelocity.MaxAxesForce = Vector3.new(100000, 0, 100000);
    LinearVelocity.Parent = Part;
    local AlignOrientation = Instance.new("AlignOrientation");
    AlignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment;
    AlignOrientation.Attachment0 = Attachment;
    AlignOrientation.RigidityEnabled = true;
    AlignOrientation.Parent = Part;
    AlignOrientation.CFrame = CFrame.lookAlong(Vector3.new(), (HumanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit);
    local WeldConstraint = Instance.new("WeldConstraint");
    WeldConstraint.Part0 = Part;
    WeldConstraint.Part1 = HumanoidRootPart;
    WeldConstraint.Parent = Part;
    Part.Parent = workspace.Particles;
    Client.WalkspeedController.SetOverallSpeed("Sled", 0, "Vehicle");
    Humanoid.AutoRotate = false;
    Vector3.new();
    local u13, u14, u15;

    if u12.Name == "Admin Sled" then
        u13 = 150;
        u14 = 500;
        u15 = 1;
    else
        u13 = 50;
        u14 = 25;
        u15 = 2;
    end;

    local u16 = false;
    local u17 = 0;
    local u18 = nil;
    task.spawn(function() -- Line: 113
        -- upvalues: u18 (ref), u16 (ref), Client (ref), HumanoidRootPart (copy), u2 (ref), u12 (copy), Humanoid (copy), LinearVelocity (copy), u14 (ref), u15 (ref), u13 (ref), AlignOrientation (copy), LocalPlayer (ref), Part (copy), u17 (ref), PrimaryPart (copy), u1 (ref)
        u18 = game:GetService("RunService").Stepped:Connect(function() -- Line: 114
        end);

        while true do
            if not Client.PlayerHandler.Alive then
                Part:Destroy();
                Client.Events.StopAnimation:Fire("SledSit");
                u18:Disconnect();

                if u2 == u12 then
                    u1.RequestExitSled();
                end;

                return;
            end;

            local task_wait_ret = task.wait();

            if not HumanoidRootPart.Parent or u2 ~= u12 then
                break;
            end;

            local MoveDirection = Humanoid.MoveDirection;
            local VectorVelocity = LinearVelocity.VectorVelocity;
            local v19 = HumanoidRootPart.AssemblyLinearVelocity * Vector3.new(1, 0, 1);

            if IsNaN(VectorVelocity) then
                VectorVelocity = Vector3.new();
            end;

            local v20 = u16;

            if v20 then
                if MoveDirection.Magnitude > 0.1 and VectorVelocity.Magnitude > 0.1 then
                    v20 = MoveDirection.Unit:Dot(VectorVelocity.Unit) < -0.5;
                else
                    v20 = false;
                end;
            end;

            local v21;

            if u16 then
                v21 = Vector3.new();
            else
                v21 = MoveDirection;
            end;

            local v22 = v21 * u14 * task_wait_ret;

            if v21.Magnitude < 0.1 then
                local v23 = not u16 and 35 or (MoveDirection.Magnitude < 0.1 and 10 or (v20 and 45 or u15));

                if VectorVelocity.Magnitude > v23 * task_wait_ret then
                    v22 = -VectorVelocity.Unit * v23 * task_wait_ret;
                else
                    v22 = -VectorVelocity;
                end;
            end;

            local v24 = VectorVelocity + v22;
            local v25 = u13;

            if v25 < v24.Magnitude then
                v24 = v24.Unit * v25;
            end;

            if v19.Magnitude > 5 and v24.Magnitude > v19.Magnitude * 3 then
                v24 = v24.Unit * v19.Magnitude;
            end;

            local v26 = math.clamp(v24.Magnitude / v25, 0, 1) * 220;
            local LookVector = AlignOrientation.CFrame.LookVector;
            local Unit = v24.Unit;
            local AngleBetweenVectors = Client.Utility.GetAngleBetweenVectors(Unit, HumanoidRootPart.CFrame.LookVector);

            if math.deg(AngleBetweenVectors) > 160 then
                Unit = -Unit;
            end;

            if u16 then
                if v20 then
                    Unit = LookVector;
                elseif MoveDirection.Magnitude > 0.1 then
                    Unit = (MoveDirection * Vector3.new(1, 0, 1)).Unit;
                else
                    Unit = (HumanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit;
                end;
            end;

            local AngleBetweenVectors2, v27 = Client.Utility.GetAngleBetweenVectors(LookVector, Unit);
            local v28 = math.rad(v26) * task_wait_ret;
            local v29 = math.min(AngleBetweenVectors2, v28) * v27;

            if v24.Magnitude >= u13 - 1 and not u16 then
                local math_abs_ret = math.abs(AngleBetweenVectors2);

                if math.deg(math_abs_ret) < 45 then
                    print("Start skating");
                    u16 = true;
                    Client.Sound.Play("SledPushing");
                    LocalPlayer:SetAttribute("Sledding", true);
                    Client.Events.PlayAnimation:Fire("SledSit");
                elseif (v24.Magnitude < 25 or v19.Magnitude < 25) and u16 then
                    print("Stop skating");
                    Client.Events.StopSound:Fire("SledPushing", {
                        FadeTime = 0.2
                    });
                    u16 = false;
                    LocalPlayer:SetAttribute("Sledding", nil);
                    Client.Events.StopAnimation:Fire("SledSit");
                    v24 = v24.Unit * 25;
                end;
            elseif (v24.Magnitude < 25 or v19.Magnitude < 25) and u16 then
                print("Stop skating");
                Client.Events.StopSound:Fire("SledPushing", {
                    FadeTime = 0.2
                });
                u16 = false;
                LocalPlayer:SetAttribute("Sledding", nil);
                Client.Events.StopAnimation:Fire("SledSit");
                v24 = v24.Unit * 25;
            end;

            if u16 then
                if math.abs(v29) < v28 then
                    AlignOrientation.CFrame = CFrame.lookAlong(AlignOrientation.CFrame.Position, Unit);
                else
                    AlignOrientation.CFrame = AlignOrientation.CFrame * CFrame.Angles(0, v29, 0);
                end;

                LinearVelocity.VectorVelocity = AlignOrientation.CFrame.LookVector * v24.Magnitude;
            else
                LinearVelocity.VectorVelocity = v24;

                if math.abs(v29) < v28 then
                    AlignOrientation.CFrame = CFrame.lookAlong(AlignOrientation.CFrame.Position, Unit);
                else
                    AlignOrientation.CFrame = AlignOrientation.CFrame * CFrame.Angles(0, v29, 0);
                end;
            end;

            local Size = Part.Size;
            local v30 = HumanoidRootPart.Position.Y - 2;
            local v31 = Part.CFrame * CFrame.new(-Size.X / 2, 0, -Size.Z / 2);
            local v32 = Part.CFrame * CFrame.new(Size.X / 2, 0, -Size.Z / 2);
            local v33 = Part.CFrame * CFrame.new(-Size.X / 2, 0, Size.Z / 2);
            local v34 = Part.CFrame * CFrame.new(Size.X / 2, 0, Size.Z / 2);
            local GroundPosition = Client.CollisionUtility.GetGroundPosition(v31.Position);
            local GroundPosition2 = Client.CollisionUtility.GetGroundPosition(v32.Position);
            local GroundPosition3 = Client.CollisionUtility.GetGroundPosition(v33.Position);
            local GroundPosition4 = Client.CollisionUtility.GetGroundPosition(v34.Position);

            if GroundPosition then
                GroundPosition = GroundPosition.Y;
            end;

            if GroundPosition2 then
                GroundPosition2 = GroundPosition2.Y;
            end;

            if GroundPosition3 then
                local _ = GroundPosition3.Y;
            end;

            if GroundPosition4 then
                local _ = GroundPosition4.Y;
            end;

            local v35;

            if GroundPosition and GroundPosition2 then
                v35 = math.max(GroundPosition, GroundPosition2);
            else
                v35 = GroundPosition or (GroundPosition2 or v30);
            end;

            local math_clamp_ret = math.clamp(v35, v30 - 2, v30 + 1);
            local v36 = HumanoidRootPart.Position.Y - 2.4;
            local v37 = CFrame.lookAlong(HumanoidRootPart.Position, (HumanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit) * CFrame.new(0, 0, -4.5);
            local v38 = v37 + Vector3.new(0, (math_clamp_ret + v36) / 2 - v37.Y + 0.25, 0);
            local Z = Part.Size.Z;
            local v39 = math_clamp_ret - v36;
            u17 = u17 + ((math.abs(v39) <= 0.01 and 0 or math.asin(v39 / Z)) - u17) * 8 * task_wait_ret;
            local v40 = v38 * CFrame.Angles(u17, 0, 0);
            PrimaryPart.AlignPosition.Position = v40.Position;
            PrimaryPart.AlignOrientation.CFrame = v40;
            PrimaryPart.AlignPosition.Enabled = true;
            PrimaryPart.AlignOrientation.Enabled = true;
            u12:PivotTo(v40);
        end;
    end);
end;

LocalPlayer.CharacterAdded:Connect(function() -- Line: 331
    -- upvalues: u1 (copy)
    u1.RequestExitSled();
end);

function u1.RequestEnterSled(u41: userdata) -- Line: 335
    -- upvalues: u2 (ref), Client (copy), LocalPlayer (copy)
    if u2 then
        return;
    end;

    if not Client.PlayerHandler.Alive then
        return;
    end;

    if u41:GetAttribute("Driver") then
        return;
    end;

    if not LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        return;
    end;

    if Client.IceSkatingModule.IsSlipping() then
        return;
    end;

    if Client.IceSkatingModule.IsIceSkating() then
        Client.IceSkatingModule.StopSkating();
    end;

    Client.Events.StopDraggingItem:Fire();
    Client.Events.PlayAnimation:Fire("SledPush");
    u41:SetAttribute("LocalDriver", LocalPlayer.UserId);
    task.delay(1.5, function() -- Line: 359
        -- upvalues: u41 (copy)
        u41:SetAttribute("LocalDriver", nil);
    end);
    Client.Events.RequestEnterSled:FireServer(u41);
    u2 = u41;

    for _, descendant in pairs(u2:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.CanCollide = false;
            descendant.CanQuery = false;
            descendant.CanTouch = false;
        end;
    end;

    local Pivot = u41:GetPivot();
    local _ = Pivot - Pivot.Position + LocalPlayer.Character:GetPivot().Position;
    StartDrivingSled();
end;

function u1.RequestExitSled() -- Line: 382
    -- upvalues: u2 (ref), Client (copy), LocalPlayer (copy), u3 (copy)
    if not u2 then
        return;
    end;

    print("Exit sled");
    Client.Events.StopSound:Fire("SledPushing", {
        FadeTime = 0.2
    });
    Client.Events.StopAnimation:Fire("SledPush");
    LocalPlayer:SetAttribute("Sledding", nil);
    local Cargo = u2:FindFirstChild("Cargo");

    for _, descendant in pairs(u2:GetDescendants()) do
        if descendant:IsA("BasePart") then
            local v42, v43;

            if Cargo and descendant:IsDescendantOf(Cargo) then
                v42 = descendant;
                local v44 = v42;
                local v45 = v42;
                v42 = v44;
                v45 = v44;

                while v44.Parent ~= Cargo do
                    v44 = v44.Parent;
                end;

                if v44:GetAttribute("CargoVisible") == true then
                    v43 = v42:GetAttribute("CargoCollide") == true;
                else
                    v43 = false;
                end;
            else
                v42 = descendant;
                v43 = true;
            end;

            v42.CanCollide = v43;
            v42.CanQuery = v43;
            v42.CanTouch = v43;
        end;
    end;

    u2.Engine.AlignPosition.Enabled = false;
    u2.Engine.AlignOrientation.Enabled = false;
    local v46 = u2;
    local v47 = u3[v46];

    if v47 then
        v47:Stop();
        u3[v46] = nil;
    end;

    Client.Events.RequestExitSled:FireServer(u2);
    Client.WalkspeedController.RemoveSpeedChange("Sled");
    local v48 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid");

    if v48 then
        v48.AutoRotate = true;
    end;

    u2 = nil;
end;

function SledAdded(u49: userdata)
    -- upvalues: u2 (ref), LocalPlayer (copy), u1 (copy), SetReindeerLookForward (copy)
    local function updateAvailable() -- Line: 427
        -- upvalues: u49 (copy), u2 (ref), LocalPlayer (ref), u1 (ref), SetReindeerLookForward (ref)
        if u49 == u2 and (u49:GetAttribute("Driver") and u49:GetAttribute("Driver") ~= LocalPlayer.UserId) then
            u1.RequestExitSled();
        end;

        SetReindeerLookForward(u49, u49:GetAttribute("Driver") == LocalPlayer.UserId);
        local ProximityInteraction = u49:WaitForChild("Engine"):WaitForChild("ProximityAttachment"):WaitForChild("ProximityInteraction");

        if u49:GetAttribute("Driver") or u49:GetAttribute("LocalDriver") then
            ProximityInteraction.Enabled = false;
            u49:RemoveTag("Interaction");

            return;
        end;

        ProximityInteraction.Enabled = true;
        u49:AddTag("Interaction");
    end;

    u49:GetAttributeChangedSignal("Driver"):Connect(updateAvailable);
    u49:GetAttributeChangedSignal("LocalDriver"):Connect(updateAvailable);
    updateAvailable();
end;

UserInputService.JumpRequest:Connect(function() -- Line: 448
    -- upvalues: u2 (ref), u1 (copy)
    if u2 then
        u1.RequestExitSled();
    end;
end);

function u1.Init() -- Line: 454
    -- upvalues: Client (copy)
    task.spawn(function() -- Line: 455
        -- upvalues: Client (ref)
        Client.Utility.ForAllTagged("Sled", SledAdded);
    end);
end;

return u1;