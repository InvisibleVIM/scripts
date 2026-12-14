-- Decompiled with Potassium's decompiler.

local CollectionService = game:GetService("CollectionService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local UserInputService = game:GetService("UserInputService");
local Effect = require(game.ReplicatedStorage:WaitForChild("Effect"));
local u1;

if game.ReplicatedStorage.EffectContainer:FindFirstChild("Shared") and game.ReplicatedStorage.EffectContainer.Shared:FindFirstChild("Dodge") then
    u1 = Effect.new("Shared.Dodge");
else
    u1 = nil;
end;

local Global = require(game.ReplicatedStorage.Global);
local Util = require(game.ReplicatedStorage.Util);
local u2 = 35;
local u3 = 90;
local u4 = {
    LastAfter = 0,
    LastUse = 0
};
local u5 = 0;
local u6 = 100;
local u7 = 0;
local u8 = false;
local LocalPlayer = game.Players.LocalPlayer;
local Race = LocalPlayer:WaitForChild("Data"):WaitForChild("Race");
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui");
local Character = LocalPlayer.Character;
assert(Character, "bad character");
local Humanoid = Character:FindFirstChild("Humanoid");
assert(Humanoid, "bad humanoid");
local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart");
assert(HumanoidRootPart, "bad Root");
local UpperTorso = Character:FindFirstChild("UpperTorso");
assert(UpperTorso, "bad UpperTorso");
local Busy = Character:WaitForChild("Busy");
assert(Busy, "bad busy value");
local Stun = Character:WaitForChild("Stun");
assert(Stun, "bad stun value");
local Energy = Character:WaitForChild("Energy");
assert(Energy, "bad energy value");
local OnGeppoAttempt = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("OnGeppoAttempt");

local function jumped(u9) -- Line: 50
    -- upvalues: CollectionService (copy), Character (copy), Race (copy), OnGeppoAttempt (copy), u5 (ref), Global (copy), Humanoid (copy), Util (copy), HumanoidRootPart (copy), u2 (ref), u3 (ref), u4 (copy), Energy (copy), Busy (copy), Stun (copy), Effect (copy), UpperTorso (copy), u6 (ref), LocalPlayer (copy), u7 (ref), u8 (ref), u1 (copy)
    local v10 = CollectionService:HasTag(Character, "Geppo");
    local v11;

    if Race.Value == "Draco" then
        v11 = Race:FindFirstChild("Evolved") ~= nil;
    else
        v11 = false;
    end;

    if not (v10 or v11) then
        return;
    end;

    if v10 then
        OnGeppoAttempt:FireServer(false);
    end;

    local GeppoCount = Character:FindFirstChild("GeppoCount");
    local v12;

    if GeppoCount then
        v12 = GeppoCount.Value;
    else
        v12 = nil;
    end;

    task.spawn(function() -- Line: 67
        -- upvalues: Character (ref), u5 (ref)
        local Attribute = Character:GetAttribute("Lastfireflyshard");

        if Attribute and workspace:GetServerTimeNow() - Attribute <= 10 then
            u5 = 0;
        end;
    end);

    if Global.skyp and (Global.skyp.noflight and Global.skyp.Mode == 2) then
        Global.skyp.noflight = false;
        Global.skyp:SetFlight(0);
    end;

    if Global.skyp and Global.skyp.Mode == 1 then
        Global.skyp:SetFlight(0);
    end;

    local v13 = Humanoid.JumpPower ^ 2 / 392.4;
    local v14 = 4 + (Character:FindFirstChild("HydraRig") and 8 or 0);
    local Tagged = CollectionService:GetTagged("IgnoreForMovementGroundCheck");
    table.insert(Tagged, Character);

    if Util.Ray(HumanoidRootPart.Position, Vector3.new(0, -v13 - v14 - Humanoid.HipHeight - HumanoidRootPart.Size.Y / 2, 0), Tagged) then
        return;
    end;

    if Race.Value == "Skypiea" and Race:FindFirstChild("Evolved") then
        u2 = 15;
        u3 = 70;
    else
        u2 = 35;
        u3 = 85;
    end;

    if v12 then
        u2 = math.clamp(u3 - 5 * v12, u2, u3);
    elseif Character:GetAttribute("SkyjumpBoost") and Character:GetAttribute("SkyjumpBoost") > 0 then
        u3 = u3 + Character:GetAttribute("SkyjumpBoost") * 5;
    end;

    local v15 = tick();

    if v15 - u4.LastUse < 0.3 or Humanoid.Health <= 0 then
        return;
    end;

    if not Character:FindFirstChild("DoorMode") then
        if Character:FindFirstChild("Phoenix") or (HumanoidRootPart:FindFirstChild("MagnetEnableFlight") or (Character:FindFirstChild("GravityFlight") or (Character:FindFirstChild("FalconFlight") or Character:FindFirstChild("Dragon")))) then
            return;
        end;

        if Character:FindFirstChild("DisableMovement") and not Character:GetAttribute("NoDashing") then
            return;
        end;
    end;

    if tick() - (Global.mobilityCooldown or 0) < 0.1 then
        return;
    end;

    local Value = Energy.Value;
    local math_clamp_ret = math.clamp(u2 + u5, 0, u3);

    if Busy.Value and not Character:GetAttribute("NoTransform") or (Global.Swimming or (Global.Dodging or (Humanoid.Sit or Stun.Value > 0))) then
        return;
    end;

    local v16 = math_clamp_ret == 15 and 1.33 or 1;

    if v11 then
        local v17 = Character:GetAttribute("NoDashing") and true or (u3 <= math_clamp_ret and true or Value < math_clamp_ret);
        task.delay(v17 and 0 or 0.3, function() -- Line: 159
            -- upvalues: HumanoidRootPart (ref), Character (ref), Effect (ref), UpperTorso (ref), u6 (ref), LocalPlayer (ref), Util (ref), u9 (copy), Humanoid (ref), Busy (ref), Global (ref), Stun (ref)
            if not HumanoidRootPart:FindFirstChild("Buddha") and require(game.ReplicatedStorage.Util.IsTransformed)(Character, true, false) then
                return;
            end;

            local Folder = Instance.new("Folder");
            Folder.Name = "__DracoJetpack";
            Folder.Parent = Character;
            Effect.new("DracoRace.Jetpack"):play({
                Root = UpperTorso,
                Reference = Folder,
                Energy = u6,
                player = LocalPlayer
            });
            local v18 = Util.Anims:Get(Character, "SkyJumpJetpack");
            v18:Play(0.1);
            game.ReplicatedStorage.Remotes.CommE:FireServer("Jetpack", u6);
            local RaceTransformed = Character:FindFirstChild("RaceTransformed");
            local v19 = RaceTransformed and RaceTransformed.Value and 6 or 4;
            local v20 = tick();

            while u6 > 0 and u9.UserInputState ~= Enum.UserInputState.End do
                local task_wait_ret = task.wait();
                local v21 = workspace:GetRealPhysicsFPS() / 60;
                local math_max_ret = math.max(v21, 1);
                local v22 = (tick() - v20) / 0.016666666666666666;
                local math_max_ret2 = math.max(v22, math_max_ret);
                v20 = tick();
                local math_max_ret3 = math.max(Humanoid.JumpPower * ((u6 / 100) ^ 2 * 0.9 + 0.7) * 1.025, 0);

                if v19 > 4 then
                    math_max_ret3 = math_max_ret3 * 1.5;
                end;

                local v23 = math.max(HumanoidRootPart.AssemblyLinearVelocity.Y, 1) + math_max_ret3 / 10 * math_max_ret2;
                local X = HumanoidRootPart.AssemblyLinearVelocity.X;
                local math_min_ret = math.min(HumanoidRootPart.AssemblyLinearVelocity.Y + v23, math_max_ret3);
                HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(X, math_min_ret, HumanoidRootPart.AssemblyLinearVelocity.Z);
                u6 = u6 - task_wait_ret * 100 / v19;

                if Busy.Value and not Character:GetAttribute("NoTransform") or (Global.Swimming or (Global.Dodging or Stun.Value > 0)) then
                    break;
                end;
            end;

            v18:Stop();
            game.ReplicatedStorage.Remotes.CommE:FireServer("Jetpack", false);
            Folder:Destroy();
        end);
    end;

    if not v10 or Character:GetAttribute("NoDashing") then
        return;
    end;

    local v24 = Character:FindFirstChildOfClass("Tool");

    if v24 and v24:GetAttribute("State") == "StartCasting" then
        return;
    end;

    if Value < math_clamp_ret or u3 <= math_clamp_ret then
        return;
    end;

    local RaceTransformed = Character:FindFirstChild("RaceTransformed");

    if Race.Value == "Skypiea" and (LocalPlayer.Character and (RaceTransformed and RaceTransformed.Value)) then
        local A = Race:FindFirstChild("A");

        if A and A.Value >= 1 then
            u7 = os.clock();
            local u25 = u7;
            task.delay(0.3, function() -- Line: 248
                -- upvalues: u7 (ref), u25 (copy), Global (ref), Humanoid (ref), A (copy)
                if u7 ~= u25 then
                    return;
                end;

                assert(Global.skyp, "bad skyp");
                Global.skyp.noflight = true;
                local u26 = nil;
                u26 = Humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(function() -- Line: 253
                    -- upvalues: Humanoid (ref), Global (ref), u26 (ref)
                    if Humanoid.FloorMaterial and Humanoid.FloorMaterial ~= Enum.Material.Air then
                        if Global.skyp.Mode == 2 then
                            Global.skyp.noflight = false;
                            Global.skyp:SetFlight(0);
                        end;

                        u26:Disconnect();
                    end;
                end);
                local u27 = Humanoid.Health / Humanoid.MaxHealth;
                local u28 = nil;
                local u29 = nil;
                u28 = Humanoid:GetPropertyChangedSignal("Health"):Connect(function() -- Line: 264
                    -- upvalues: Humanoid (ref), u27 (ref), Global (ref), u28 (ref), u29 (ref)
                    local v30 = Humanoid.Health / Humanoid.MaxHealth;

                    if v30 < u27 and Global.skyp.Mode == 2 then
                        Global.skyp.noflight = false;
                        Global.skyp:SetFlight(0);
                    end;

                    u27 = v30;

                    if Global.skyp.Mode ~= 2 then
                        u28:Disconnect();
                        u29:Disconnect();
                    end;
                end);
                u29 = Humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function() -- Line: 278
                    -- upvalues: u27 (ref), Humanoid (ref)
                    u27 = Humanoid.Health / Humanoid.MaxHealth;
                end);
                Global.skyp:SetFlight(2, 1 + (A.Value - 1) * 0.275);
            end);
        end;
    end;

    u5 = u5 + 5;
    game.ReplicatedStorage.Remotes.CommE:FireServer("Dodge", "Geppo", math_clamp_ret, nil, workspace:GetServerTimeNow());
    game.ReplicatedStorage.PlayerSkyJumped:Fire();
    u8 = not u8;
    local v31 = "SkyJump" .. (u8 and "1" or "2");
    local v32 = 1.65;
    local FalconWings_Accessory = Character:FindFirstChild("FalconWings_Accessory");
    local MagnetArmFunctions = Character:FindFirstChild("MagnetArmFunctions");

    if Character:FindFirstChild("KitsuneTail3") then
        v31 = "KitsuneSkyJump";
        v32 = 1;
    elseif Character:FindFirstChild("PainTransformed") then
        v31 = u8 and "PainSkyJumpR" or "PainSkyJumpL";
    elseif Character:FindFirstChild("Dark Blade") or Character:FindFirstChild("Triple Dark Blade") then
        v31 = "DBSkyJump";
        v32 = 1.2;
    elseif FalconWings_Accessory then
        v31 = "EagleSkyHop";
    end;

    local u33 = Util.Anims:Get(Character, v31);

    if FalconWings_Accessory then
        u33 = Util.Anims:Get(Character, "EagleSkyHop");
        Util.Anims:Get(FalconWings_Accessory.FalconWings, "EagleSkyHop"):Play();
    end;

    local u34 = nil;
    u34 = Busy.Changed:Connect(function() -- Line: 321
        -- upvalues: Busy (ref), u34 (ref), u33 (ref)
        if Busy.Value then
            u34:Disconnect();

            if u33.IsPlaying then
                u33:Stop(0);
            end;
        end;
    end);

    if MagnetArmFunctions then
        local Folder = Instance.new("Folder");
        Folder.Name = "EnableBoost";
        Folder:SetAttribute("Jump", true);
        Folder.Parent = MagnetArmFunctions;
        Util.Debris:AddItem(Folder, 0.33);
    end;

    u33:Play(0.1, nil, v32);

    if u1 then
        u1:replicate({
            Direction = Vector3.new(0, 1, 0),
            Multiplier = v16 * 0.7,
            Duration = v16 * 0.17,
            HRP = HumanoidRootPart,
            Humanoid = Humanoid
        });
    end;

    u4.LastUse = v15;
    HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(HumanoidRootPart.AssemblyLinearVelocity.X, Humanoid.JumpPower * (Race.Value == "Skypiea" and 1.4 or 1.5) * v16, HumanoidRootPart.AssemblyLinearVelocity.Z);
    OnGeppoAttempt:FireServer(true);
    local v35 = Character:FindFirstChildOfClass("Humanoid");
    local HumanoidRootPart2 = Character:FindFirstChild("HumanoidRootPart");

    if v35 and HumanoidRootPart2 then
        if v35:GetState() ~= Enum.HumanoidStateType.Running then
            v35:ChangeState(Enum.HumanoidStateType.Running);
        end;

        task.spawn(function() -- Line: 365
            -- upvalues: Global (ref), HumanoidRootPart2 (copy), Character (ref)
            for i = 1, 5 do
                if Global.Shiftlock then
                    HumanoidRootPart2.AssemblyAngularVelocity = Vector3.new(0, 0, 0);
                    local Position = HumanoidRootPart2.Position;
                    local LookVector = HumanoidRootPart2.CFrame.LookVector;
                    local Vector3_new_ret = Vector3.new(LookVector.X, 0, LookVector.Z);
                    HumanoidRootPart2.CFrame = CFrame.lookAt(Position, Position + (Vector3_new_ret.Magnitude < 0.001 and Vector3.new(0, 0, -1) or Vector3_new_ret.Unit), Vector3.new(0, 1, 0));
                else
                    local UpVector = HumanoidRootPart2.CFrame.UpVector;
                    local v36 = UpVector:Cross(Vector3.new(0, 1, 0));
                    local Magnitude = v36.Magnitude;
                    local v37 = UpVector:Dot(Vector3.new(0, 1, 0));
                    local math_atan2_ret = math.atan2(Magnitude, v37);
                    HumanoidRootPart2.AssemblyAngularVelocity = v36.Magnitude <= 0 and Vector3.new(0, 0, 0) or v36.Unit * math_atan2_ret;
                end;

                task.wait(0.05);
                local Busy2 = Character:FindFirstChild("Busy");

                if Busy2 and Busy2.Value then
                    break;
                end;

                local _ = i;
            end;
        end);
    end;
end;

task.spawn(function() -- Line: 400
    -- upvalues: Global (copy)
    repeat
        task.wait();
    until Global.skyp;

    assert(Global.skyp, "bad skyp");
    Global.skyp.noflight = false;
end);
Humanoid.StateChanged:Connect(function(p38, p39) -- Line: 408
    -- upvalues: u5 (ref), u6 (ref)
    if p39 == Enum.HumanoidStateType.Landed then
        u5 = 0;
        u6 = 100;
    end;
end);
UserInputService.InputBegan:Connect(function(p40, p41) -- Line: 414
    -- upvalues: UserInputService (copy), jumped (copy)
    if p41 and not UserInputService.GamepadEnabled then
        return;
    end;

    if p40.KeyCode == Enum.KeyCode.Space or p40.KeyCode == Enum.KeyCode.ButtonA then
        jumped(p40);
    end;
end);
UserInputService.InputEnded:Connect(function(p42, p43) -- Line: 422
    -- upvalues: UserInputService (copy), u7 (ref)
    if p43 and not UserInputService.GamepadEnabled then
        return;
    end;

    if p42.KeyCode == Enum.KeyCode.Space or p42.KeyCode == Enum.KeyCode.ButtonA then
        u7 = 0;
    end;
end);
task.wait(1);
task.wait(0.5);

if UserInputService.TouchEnabled then
    local u44 = {
        UserInputState = Enum.UserInputState.None
    };
    local TouchGui = PlayerGui:WaitForChild("TouchGui", 10);

    if TouchGui then
        local JumpButton = TouchGui:WaitForChild("TouchControlFrame"):WaitForChild("JumpButton");
        JumpButton.MouseButton1Down:Connect(function(p45: number, p46: number) -- Line: 438
            -- upvalues: u44 (copy), jumped (copy)
            u44.UserInputState = Enum.UserInputState.Begin;
            jumped(u44);
        end);
        JumpButton.MouseButton1Up:Connect(function(p47: number, p48: number) -- Line: 442
            -- upvalues: u44 (copy), u7 (ref)
            u44.UserInputState = Enum.UserInputState.End;
            u7 = 0;
        end);
    end;
end;