-- Decompiled with Potassium's decompiler.

workspace.Gravity = 196.2;
require(game.ReplicatedStorage.DragonAim);
local script_Parent = script.Parent;
local Busy = script_Parent:WaitForChild("Busy");
local Stun = script_Parent:WaitForChild("Stun");
local FX = require(game.ReplicatedStorage.FX);
local HumanoidRootPart = script_Parent:WaitForChild("HumanoidRootPart");
local Humanoid = script_Parent:WaitForChild("Humanoid");
local UserInputService = game:GetService("UserInputService");
task.spawn(function() -- Line: 20
    -- upvalues: HumanoidRootPart (copy)
    local Died = HumanoidRootPart:WaitForChild("Died", 10);

    if Died then
        Died.Volume = 0;
    end;
end);
local LocalPlayer = game.Players.LocalPlayer;
local Data = LocalPlayer:WaitForChild("Data");
local DevilFruit = Data:WaitForChild("DevilFruit");
local Race = Data:WaitForChild("Race");
local Global = require(game.ReplicatedStorage.Global);
Global.Swimming = false;
local u1 = 0;
local u2 = false;
UserInputService.JumpRequest:Connect(function() -- Line: 39
    -- upvalues: u1 (ref), HumanoidRootPart (copy), u2 (ref)
    if tick() - u1 < 0.5 or HumanoidRootPart.Position.Y > -HumanoidRootPart.Size.Y - 0.5 then
        return;
    end;

    u2 = true;
    u1 = tick();
end);
Humanoid:GetPropertyChangedSignal("Jump"):Connect(function() -- Line: 45
    -- upvalues: HumanoidRootPart (copy), Humanoid (copy)
    if HumanoidRootPart:FindFirstChild("BodyPosition") then
        Humanoid.Jump = false;
    end;
end);
local v3 = workspace.Map:FindFirstChild("WaterBase-Plane");

if not v3 then
    v3 = Instance.new("Part");
    v3.Size = Vector3.new(1000, 80, 1000);
    v3.CFrame = CFrame.new(0, -10000, 0);
    v3.Material = "Neon";
    v3.Transparency = 1;
    v3.Anchored = true;
    v3.CanCollide = true;
    v3.CanTouch = false;
    v3.Name = "WaterBase-Plane";
    v3.Parent = workspace.Map;
end;

local Effect = require(game.ReplicatedStorage.Effect);
local v4 = {
    ["Ice-Ice"] = true,
    ["Magma-Magma"] = true,
    ["Yeti-Yeti"] = "YetiRig",
    ["Fiend (Yeti)-Fiend (Yeti)"] = "YetiRig",
    ["Control-Control"] = true
};
local Util = require(game.ReplicatedStorage.Util);
local v5 = 0;
local v6 = 0;
local v7 = 0;
local v8 = 0;
local v9 = 0;
local v10 = 1;
local Swimming = Global.Swimming;
local v11 = tick();
local v12 = 0;
local v13 = Util.Anims:Get(script_Parent, "FallLand");
local SwimSurface = require(game.ReplicatedStorage.Util.SwimSurface);
local v14 = 0;
local JumpPower = Humanoid.JumpPower;
local WalkSpeed = Humanoid.WalkSpeed;
Humanoid:GetPropertyChangedSignal("JumpPower"):Connect(function() -- Line: 101
    -- upvalues: JumpPower (ref), Humanoid (copy)
    JumpPower = Humanoid.JumpPower;
end);
Humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function() -- Line: 104
    -- upvalues: WalkSpeed (ref), Humanoid (copy)
    WalkSpeed = Humanoid.WalkSpeed;
end);

while game:GetService("RunService").RenderStepped:Wait() and Humanoid.Health > 0 do
    if JumpPower ~= Humanoid.JumpPower then
        Humanoid.JumpPower = JumpPower;
    end;

    if WalkSpeed ~= Humanoid.WalkSpeed then
        Humanoid.WalkSpeed = WalkSpeed;
    end;

    local v15 = tick();
    local v16 = v15 - v11;
    v5 = v5 + v16;
    local Kitsune = script_Parent:FindFirstChild("Kitsune");
    local TigerRig = script_Parent:FindFirstChild("TigerRig");
    local Mammoth = script_Parent:FindFirstChild("Mammoth");
    local WesternDragonRig = script_Parent:FindFirstChild("WesternDragonRig");
    local v17, v18, _, v19, v20 = SwimSurface.get(script_Parent, HumanoidRootPart.Position);
    local v21 = not v20;
    local v22 = Race:FindFirstChild("Evolved") and not Global.InSafeZone;

    if Global.Swimming and u2 then
        u2 = false;
        Humanoid.WalkSpeed = 16;
        initialSplash = false;
        Global.Swimming = false;
        HumanoidRootPart.Velocity = HumanoidRootPart.Velocity + Vector3.new(0, Humanoid.JumpPower * 1.65, 0);
        HumanoidRootPart.CFrame = HumanoidRootPart.CFrame + Vector3.new(0, 0.25, 0);
        Effect.new("Water.Splash"):replicate({
            Duration = 0.8,
            CFrame = CFrame.new(HumanoidRootPart.Position.X, v17, HumanoidRootPart.Position.Z),
            Scale = HumanoidRootPart.Size.Y * 1.5
        });
        v9 = v15;
    elseif v15 - u1 > 0.3 then
        local v23 = v4[DevilFruit.Value];

        if v23 and (typeof(v23) == "string" and not script_Parent:FindFirstChild(v23)) then
            v23 = false;
        end;

        local v24;

        if v23 or not script_Parent:GetAttribute("WaterWalking") then
            v24 = false;
        else
            v23 = true;
            v24 = true;
        end;

        local v25 = (DevilFruit.Value == "Yeti-Yeti" or DevilFruit.Value == "Fiend (Yeti)-Fiend (Yeti)") and 15 or 0;
        local v26, v27;

        if v23 then
            v26, v27 = Util.Ray(HumanoidRootPart.Position + ((HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).magnitude > 0.5 and (HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).unit * v16 * 3 or HumanoidRootPart.CFrame.LookVector * 2), Vector3.new(0, -25, 0), { workspace.Characters, workspace.Enemies });
        else
            v26 = nil;
            v27 = Vector3.new(0, 10.069, 0);
        end;

        if v23 and (HumanoidRootPart.Position.Y < -HumanoidRootPart.Size.Y + (v17 + 15) + v25 and (HumanoidRootPart.Position.Y > v17 + 3 and (script_Parent.Energy.Value >= 4 and (v26 == nil or v27.Y < v17)))) then
            local X = v27.X;
            local math_max_ret = math.max(v17, v27.Y);
            local Vector3_new_ret = Vector3.new(X, math_max_ret, v27.Z);
            local v28 = LocalPlayer.Backpack:FindFirstChild(DevilFruit.Value) or LocalPlayer.Character:FindFirstChild(DevilFruit.Value);

            if v28 or v24 then
                local v29;

                if v28 then
                    v29 = v28:FindFirstChild("AwakenedMoves");
                else
                    v29 = nil;
                end;

                local v30 = nil;

                if v29 then
                    local v31 = {
                        "Z",
                        "X",
                        "C",
                        "V",
                        "F",
                        v29:FindFirstChild("TAP") and "TAP"
                    };
                    local v32 = {};
                    local v33 = 0;

                    for _, v in pairs(v31) do
                        if v29:FindFirstChild(v) then
                            v32[v] = true;
                            v33 = v33 + 1;
                        end;
                    end;

                    v30 = v33 > 0 and true or v30;
                    local _ = #v31 <= v33;
                    local _ = v32.F;
                end;

                local Position = HumanoidRootPart.Position;
                local v34 = v18 and true or nil;

                if v18 then
                    Position = HumanoidRootPart.Position * Vector3.new(1, 0, 1) + Vector3.new(0, 1, 0) * (v17 + 0.3);
                end;

                if DevilFruit.Value == "Ice-Ice" then
                    game.ReplicatedStorage.Remotes.CommE:FireServer("IceWalk", HumanoidRootPart.CFrame, v34);
                    Effect.new("Ice1.Waterwalk", true):replicate({
                        CFrame = CFrame.new(Position),
                        RespectHeight = v34
                    });
                elseif DevilFruit.Value == "Yeti-Yeti" or DevilFruit.Value == "Fiend (Yeti)-Fiend (Yeti)" then
                    game.ReplicatedStorage.Remotes.CommE:FireServer("YetiIceWalk", CFrame.lookAt(Vector3.new(0, 0, 0), HumanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)) + Vector3_new_ret);
                    Effect.new("Yeti.Transformed.Waterwalk"):play({
                        CFrame = CFrame.lookAt(Vector3.new(0, 0, 0), HumanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)) + Vector3_new_ret,
                        RespectHeight = v34,
                        player = game.Players.LocalPlayer
                    });
                    v14 = v15;
                elseif DevilFruit.Value == "Magma-Magma" then
                    if v30 then
                        game.ReplicatedStorage.Remotes.CommE:FireServer("MagmaWalk", HumanoidRootPart.CFrame.p, v34);
                        Effect.new("Shared.MagmaWalk", true):replicate({
                            Type = "AwakenedBlob",
                            Position = Position,
                            Duration = script_Parent.Busy.Value and 0.6,
                            RespectHeight = v34
                        });
                    end;
                elseif DevilFruit.Value == "Control-Control" then
                    game.ReplicatedStorage.Remotes.CommE:FireServer("ControlWalk", HumanoidRootPart.CFrame.p, v34);
                    Effect.new("Shared.ControlWalk", true):replicate({
                        Position = Position,
                        Duration = script_Parent.Busy.Value and 0.6,
                        RespectHeight = v34,
                        HumanoidRootPart = HumanoidRootPart
                    });
                elseif v24 then
                    game.ReplicatedStorage.Remotes.CommE:FireServer("WaterWalkingStat", CFrame.lookAt(Vector3.new(0, 0, 0), HumanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)) + Vector3_new_ret);
                    Effect.new("Ice1.Waterwalk", true):replicate({
                        CFrame = CFrame.new(HumanoidRootPart.Position)
                    });
                end;
            end;
        elseif HumanoidRootPart.Position.Y < v17 and (v15 - v9 > 0.3 and not v21) then
            v14 = 0;

            if not WesternDragonRig then
                if Race.Value == "Fishman" then
                    Humanoid.WalkSpeed = v22 and 100 or 60;
                elseif DevilFruit.Value ~= "" then
                    Humanoid.WalkSpeed = v22 and 26 or 16;
                end;

                local v35 = Humanoid.MoveDirection * Vector3.new(1, 0, 1);

                if v35.Magnitude > 0.01 then
                    v35 = v35.unit;
                end;

                HumanoidRootPart.Velocity = v35 * Humanoid.WalkSpeed;
                Global.Swimming = true;
            end;

            HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position.X, v17 + SwimSurface.ROOT_OFFSET, HumanoidRootPart.Position.Z) * (HumanoidRootPart.CFrame - HumanoidRootPart.CFrame.p);

            if not initialSplash then
                Effect.new("Water.AcuteSplash"):replicate({
                    Duration = 0.8,
                    CFrame = CFrame.new(HumanoidRootPart.Position.X, v17, HumanoidRootPart.Position.Z),
                    Scale = HumanoidRootPart.Size.Y
                });
                initialSplash = true;
            end;
        elseif Global.Swimming and (v21 or HumanoidRootPart.Position.Y > v17 + 0.25) then
            if not u2 then
                initialSplash = false;
            end;

            Humanoid.WalkSpeed = 16;
            Global.Swimming = false;
            v9 = v15;
        end;
    end;

    local v36 = 0;
    local v37 = 0;
    local v38;

    if Race.Value == "Ghoul" then
        v38 = v22 and 1.4 or 1.2;

        if game.Lighting.ClockTime > 18 or (game.Lighting.ClockTime < 6 or script_Parent:FindFirstChild("RaceTransformed") and (script_Parent.RaceTransformed.Value and (Race:FindFirstChild("B") and Race.B.Value >= 1))) then
            v38 = v38 * 1.25;
        end;
    else
        v38 = Race.Value == "Mink" and (v22 and 1.95 or 1.45) or (v22 and 1.325 or 1);
    end;

    if script_Parent:GetAttribute("SpeedMultiplier") then
        v36 = v36 + script_Parent:GetAttribute("SpeedMultiplier") - 1;
    end;

    if script_Parent:GetAttribute("FishmanDebuff1b") then
        local Attribute = script_Parent:GetAttribute("FishmanDebuff1a");

        if script_Parent:GetAttribute("FishmanDebuff1b") > workspace:GetServerTimeNow() then
            v37 = -1.5 * Attribute;
        end;
    end;

    if script_Parent:GetAttribute("FishmanDebuff2b") then
        local Attribute = script_Parent:GetAttribute("FishmanDebuff2a");

        if script_Parent:GetAttribute("FishmanDebuff2b") > workspace:GetServerTimeNow() then
            v37 = -3 * Attribute;
        end;
    end;

    if script_Parent:FindFirstChild("LeopardRig") then
        v36 = v36 + 0.75;
    end;

    if script_Parent:FindFirstChild("KitsuneTail3") then
        v36 = v36 + 0.875;
    end;

    if script_Parent:FindFirstChild("LeopardBoost") then
        v36 = v36 + 1.5;
    end;

    if HumanoidRootPart:FindFirstChild("Agility") then
        v36 = v36 + 2;
    elseif HumanoidRootPart:FindFirstChild("Heightened Senses") then
        v36 = v36 + 1.15;
    end;

    if Mammoth then
        v36 = v36 / 4;
        v37 = v37 / 2;
        v38 = 1.25;
    end;

    local v39 = WesternDragonRig and 64 or (Kitsune and 32 or (TigerRig and 30 or 18));
    local v40;

    if Kitsune then
        v40 = (v36 * 0.25 + 1) * 36 + v37;
    elseif TigerRig then
        v40 = (v36 * 0.5 + 1) * 40 + v37;
    elseif WesternDragonRig then
        v40 = (v36 * 0.0135 + 1) * 64 + v37 / 2;
    else
        v40 = 36 * (HumanoidRootPart:FindFirstChild("Buddha") and v36 * 0.25 + 1.15 or v38 + v36) + v37;
    end;

    if script_Parent:FindFirstChild("MagnetLanding") then
        v40 = 0;
        v39 = 0;
    end;

    if not Global.Running then
        v40 = math.min(v40, v39);
    end;

    if not ((Global.Swimming ~= false or Busy.Value ~= false) and v40 >= Humanoid.WalkSpeed or script_Parent:GetAttribute("IgnoreWalkSpeed")) then
        Humanoid.WalkSpeed = v40;
    end;

    if Global.Swimming then
        if Swimming ~= Global.Swimming then
            Swimming = Global.Swimming;
            Humanoid:SetStateEnabled("Running", false);
            Humanoid:SetStateEnabled("RunningNoPhysics", false);
            Humanoid:SetStateEnabled("Climbing", false);
            Humanoid:SetStateEnabled("GettingUp", false);
            workspace.Gravity = 1.962;
            Humanoid:SetStateEnabled("Swimming", true);
        end;

        Humanoid:ChangeState("Swimming");

        if (HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).Magnitude > 0.2 then
            if v15 - v6 > 0.45 then
                local Magnitude = (HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).Magnitude;
                local v41 = Util.Misc.AlignCFrame(CFrame.new(Vector3.new(), Humanoid.MoveDirection) + HumanoidRootPart.Position) * CFrame.new((v10 == 1 and 1 or -1) * HumanoidRootPart.Size.X * 1.3, 0, 0) * CFrame.new(0, 0, -Magnitude * 2 * v16);
                Effect.new("Water.Swim.Splash"):replicate({
                    Duration = 0.9,
                    CFrame = v41 - v41.p + (v41.p * Vector3.new(1, 0, 1) + Vector3.new(0, v17, 0)),
                    Scale = HumanoidRootPart.Size.X
                });
                v10 = v10 % 2 + 1;
                v6 = v15;
            end;
        elseif v15 - v7 > 1.5 then
            local Vector3_new_ret = Vector3.new(HumanoidRootPart.Position.X, v17, HumanoidRootPart.Position.Z);
            Effect.new("Water.Swim.Idle"):replicate({
                Duration = 1.65,
                CFrame = CFrame.new(Vector3_new_ret),
                Scale = HumanoidRootPart.Size.Y
            });
            v7 = v15;
        end;
    elseif not Global.Swimming and Swimming ~= Global.Swimming then
        Swimming = Global.Swimming;
        Humanoid:SetStateEnabled("Running", true);
        Humanoid:SetStateEnabled("RunningNoPhysics", true);
        Humanoid:SetStateEnabled("Climbing", true);
        Humanoid:SetStateEnabled("GettingUp", true);
        Humanoid:SetStateEnabled("Swimming", false);
        workspace.Gravity = 196.2;
    end;

    if v19 and not (Global.Swimming or (HumanoidRootPart.Position.Y >= v17 or (v15 - v8 <= 0.35 or (HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).Magnitude <= 2))) then
        Effect.new("Water.Swim.Splash"):replicate({
            Duration = 0.7,
            CFrame = CFrame.new(HumanoidRootPart.Position.X, v17, HumanoidRootPart.Position.Z),
            Scale = HumanoidRootPart.Size.X
        });
        v8 = v15;
    end;

    local v42 = Kitsune and (HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).Magnitude > 5 and 16 or 0;

    if v18 and not v19 then
        v42 = v42 + v17;
    end;

    local workspace_CurrentCamera = workspace.CurrentCamera;

    if workspace_CurrentCamera and workspace_CurrentCamera.CFrame.Y < v17 then
        if v3.Parent ~= workspace._WorldOrigin then
            v3.Parent = workspace._WorldOrigin;
            v3.CFrame = CFrame.new(HumanoidRootPart.Position.X, v42 + -60, HumanoidRootPart.Position.Z);
        end;
    elseif v3.Parent ~= workspace.Map then
        v3.Parent = workspace.Map;
        v3.CFrame = CFrame.new(HumanoidRootPart.Position.X, v42 + -60, HumanoidRootPart.Position.Z);
    end;

    if (Kitsune and 0.125 or 0.3) <= v5 then
        v5 = 0;
        v3.CFrame = CFrame.new(HumanoidRootPart.Position.X, v42 + -60, HumanoidRootPart.Position.Z);

        if Kitsune and (HumanoidRootPart.Position.Y < 5 and v42 > 0) then
            local CFrame2 = HumanoidRootPart.CFrame;
            Effect.new("Water.Swim.Splash"):replicate({
                Duration = 0.4,
                Volume = 0.025,
                TimeInfluence = 0.6,
                CFrame = CFrame2 - CFrame2.p + (CFrame2.p * Vector3.new(1, 0, 1) + Vector3.new(0, v17, 0)),
                Scale = HumanoidRootPart.Size.Y,
                Root = HumanoidRootPart
            });
        end;

        if not (game.Lighting:FindFirstChild("LightingLayers") and game.Lighting.LightingLayers:FindFirstChild("LeviathanFog")) then
            local _, v43 = Util.Ray(HumanoidRootPart.Position, Vector3.new(0, -800, 0), { workspace.Characters, workspace.Enemies });
            local v44 = (HumanoidRootPart.Position - v43).Magnitude / 800;

            if v44 > 0.6 then
                local v45 = 196.2 * (1 + (v44 - 0.6) / 0.4);

                if workspace.Gravity < v45 then
                    workspace.Gravity = workspace.Gravity + (v45 - workspace.Gravity) * 0.03;
                else
                    workspace.Gravity = v45;
                end;
            else
                workspace.Gravity = 196.2;
            end;
        end;
    end;

    if v13.IsPlaying then
        if Humanoid.FloorMaterial == Enum.Material.Air then
            v13:Stop();
        end;
    elseif v12 < -(Humanoid.HipHeight + 20 + Humanoid.JumpPower ^ 2 / 392.4 * 5) and (v12 < HumanoidRootPart.Velocity.Y and (Busy.Value == false and (Stun.Value <= 0 and not (script_Parent:FindFirstChild("__Room") and script_Parent:GetAttribute("AuraActive"))))) and Humanoid.FloorMaterial ~= Enum.Material.Air then
        v13:Play();
        local v46, v47, _ = Util.Ray(HumanoidRootPart.Position, Vector3.new(0, 1, 0) * -(0.1 + HumanoidRootPart.Size.Y * 0.5 + Humanoid.HipHeight), { workspace.Characters, workspace.Enemies });

        if v46 and v46.Transparency == 0 then
            local v48 = FX:WaitForChild("Attachments").GroundLand:Clone();
            v48.dust.Color = ColorSequence.new(v46.Color);
            v48.rocks.Color = ColorSequence.new(v46.Color);
            v48.Position = v47;
            v48.Parent = workspace.Terrain;
            v48.rocks:Emit(6);
            v48.dust:Emit(9);
            Util.Debris:AddItem(v48, 1.5);
        end;
    end;

    local v49 = HumanoidRootPart.Position.Y - (HumanoidRootPart.Size.Y * 0.5 + Humanoid.HipHeight);
    local v50;

    if DevilFruit.Value == "Yeti-Yeti" or DevilFruit.Value == "Fiend (Yeti)-Fiend (Yeti)" then
        v50 = script_Parent:FindFirstChild("YetiRig") ~= nil;
    else
        v50 = false;
    end;

    local v51 = math.abs(v49 - v17) <= 1.5;

    if v50 and (not Global.Swimming and v51) then
        if v15 - v14 <= 1 then
            v14 = v15;
        end;
    end;

    local v52 = v50 and not Global.Swimming and v15 - v14 <= 0.35;

    if script_Parent:GetAttribute("YetiOnWater") ~= v52 then
        script_Parent:SetAttribute("YetiOnWater", v52);

        if script.YetiOnWaterRemote.Value and script.YetiOnWaterRemote.Value:IsDescendantOf(game) then
            script.YetiOnWaterRemote.Value:FireServer(script_Parent, v52);
        end;
    end;

    v12 = HumanoidRootPart.Velocity.Y;
    v11 = v15;
end;

while script.Parent do
    task.wait(0.1);

    if Humanoid.Health > 0 then
        game.ReplicatedStorage:WaitForChild("Effect"):WaitForChild("Bindable"):Fire(function() -- Line: 656
            script.Enabled = false;
            task.wait();
            script.Enabled = true;
        end);

        return;
    end;
end;

workspace.Gravity = 196.2;