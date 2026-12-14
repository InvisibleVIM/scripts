-- Decompiled with Potassium's decompiler.

local u1 = 90;
local u2 = 0.475;
local u3 = 30;
local _ = {
    [tostring(Vector3.new(0, 0, -1))] = 1,
    [tostring(Vector3.new(0, 0, 1))] = 0.66,
    [tostring(Vector3.new(-1, 0, 0))] = 0.88,
    [tostring(Vector3.new(1, 0, 0))] = 0.88
};
local RunService = game:GetService("RunService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local CollectionService = game:GetService("CollectionService");
local Effect = require(game.ReplicatedStorage:WaitForChild("Effect"));
local u4;

if game.ReplicatedStorage.EffectContainer:FindFirstChild("Shared") and game.ReplicatedStorage.EffectContainer.Shared:FindFirstChild("Dodge") then
    u4 = Effect.new("Shared.Dodge");
else
    u4 = nil;
end;

local Util = require(game.ReplicatedStorage.Util);
local MobileUIController = require(game.ReplicatedStorage.Controllers.UI.MobileUIController);
local LastInput = require(game.ReplicatedStorage.Modules.LastInput);
local IsMobile = require(game.ReplicatedStorage.Modules.LastInput).IsMobile;
local workspace_CurrentCamera = workspace.CurrentCamera;
local u5 = false;
require(game.ReplicatedStorage.Global).Dodging = u5;
local ContextActionService = game:GetService("ContextActionService");
local UserInputService = game:GetService("UserInputService");
local LocalPlayer = game.Players.LocalPlayer;
local Character = LocalPlayer.Character;
local u6 = {
    LastAfter = 0,
    LastUse = 0
};
local u7 = {
    IsDown = false,
    DownAt = 0,
    ReleaseToDash = false
};

repeat
    wait(0.1);
until Character:FindFirstChild("CharacterReady");

LocalPlayer:GetMouse();

local function checkVector(p8) -- Line: 59
    return (p8.Magnitude < 0.05 or p8 ~= p8) and true or math.abs(p8.Y) > 10;
end;

local function withinCone(p9, ...) -- Line: 62
    if p9 then
        local v10, v11, v12, v13, v14 = ...;
        local v15 = p9 - v10;
        local v16 = v15:Dot(v11);
        local v17;

        if v16 <= v13 then
            v17 = v16 >= 0;
        else
            v17 = false;
        end;

        local v18 = v16 / v13 * v12;
        local Magnitude = (v15 - v11 * v16).Magnitude;

        if v17 then
            v17 = Magnitude <= v18;
        end;

        if v14 then
            local u19 = game.ReplicatedStorage["Ope-Ope"].Effects.Cone:Clone();
            u19.CFrame = CFrame.new(v10, v10 + v11) * CFrame.new(0, 0, -v13 / 2) * CFrame.Angles(1.5707963267948966, 0, 0);
            u19.Color = v17 and Color3.new(0, 1, 0) or Color3.new(1, 0, 0);
            u19.Transparency = 0.5;
            u19.Mesh.Scale = Vector3.new(2 * v12, v13, 2 * v12) / 50;
            u19.Parent = workspace._WorldOrigin;
            delay(1, function() -- Line: 86
                -- upvalues: u19 (copy)
                u19:Destroy();
            end);
        end;

        if v17 then
            v17 = workspace:FindPartOnRayWithWhitelist(Ray.new(v10, v15), { workspace.Map }) == nil;
        end;

        return v17;
    end;
end;

local SkyMovement = require(ReplicatedStorage:WaitForChild("SkyMovement"));
SkyMovement:SetCharacter(Character);
require(game.ReplicatedStorage.Global).skyp = SkyMovement;

function toggleGlide()
end;

local u20 = false;
local u21 = 0;
local u22 = 0;

local function handleAction(p23, p24, p25) -- Line: 106
    -- upvalues: LocalPlayer (copy), u7 (copy), u22 (ref), LastInput (copy), SkyMovement (copy), workspace_CurrentCamera (copy), u6 (copy), u2 (ref), u3 (ref), u5 (ref), ReplicatedStorage (copy), u1 (ref), withinCone (copy), Util (copy), u4 (copy), UserInputService (copy), u20 (ref), u21 (ref), Effect (copy), RunService (copy)
    local v26 = LocalPlayer.Data.Race.Value == "Skypiea" and (LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("RaceTransformed") and (LocalPlayer.Character.RaceTransformed.Value and (LocalPlayer.Data.Race:FindFirstChild("A") and LocalPlayer.Data.Race.A.Value >= 1)))) and true or false;
    local u27;

    if v26 or (LocalPlayer.Data.Race.Value ~= "Mink" or not (LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("RaceTransformed") and (LocalPlayer.Character.RaceTransformed.Value and (LocalPlayer.Data.Race:FindFirstChild("A") and LocalPlayer.Data.Race.A.Value >= 1))))) then
        u27 = false;
    else
        u27 = LocalPlayer.Data.Race.A.Value;
    end;

    local u28;

    if u27 or (v26 or (LocalPlayer.Data.Race.Value ~= "Cyborg" or not (LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("RaceTransformed") and (LocalPlayer.Character.RaceTransformed.Value and (LocalPlayer.Data.Race:FindFirstChild("A") and LocalPlayer.Data.Race.A.Value >= 1)))))) then
        u28 = false;
    else
        u28 = LocalPlayer.Data.Race.A.Value;
    end;

    local v29;

    if u28 or (u27 or (v26 or (LocalPlayer.Data.Race.Value ~= "Ghoul" or not (LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("RaceTransformed") and (LocalPlayer.Character.RaceTransformed.Value and (LocalPlayer.Data.Race:FindFirstChild("B") and LocalPlayer.Data.Race.B.Value >= 1))))))) then
        v29 = false;
    else
        v29 = LocalPlayer.Data.Race.B.Value;
    end;

    local Character2 = LocalPlayer.Character;

    if not Character2 then
        return;
    end;

    local v30;

    if p24 == Enum.UserInputState.Begin then
        v30 = true;
    elseif p25 then
        v30 = p25.UserInputState == Enum.UserInputState.Begin;
    else
        v30 = p25;
    end;

    local v31 = false;
    local DodgeInputChanged = script:WaitForChild("DodgeInputChanged");

    if v30 then
        u7.IsDown = true;
        u7.DownAt = os.clock();
        DodgeInputChanged:Fire(true, u7.DownAt, p25);
    else
        if p24 ~= Enum.UserInputState.End then
            return;
        end;

        u7.IsDown = false;
        u22 = 0;
        local PlayerFromCharacter = game:GetService("Players"):GetPlayerFromCharacter(Character2);

        if PlayerFromCharacter and (PlayerFromCharacter:GetAttribute("RedYeti") and (Character2:FindFirstChild("YetiRig") and (LastInput:Get() == "Gamepad" and Character2:GetAttribute("CanFiendSuperDash")))) and true or false then
            task.delay(1, function() -- Line: 190
                -- upvalues: DodgeInputChanged (copy)
                DodgeInputChanged:Fire(false, os.clock());
            end);
        else
            DodgeInputChanged:Fire(false, os.clock(), p25);
        end;

        if not u7.ReleaseToDash then
            return;
        end;

        u7.ReleaseToDash = false;
        v31 = true;
    end;

    local function fixHumanoidState() -- Line: 210
        -- upvalues: Character2 (copy)
        local v32 = Character2:FindFirstChildOfClass("Humanoid");
        local HumanoidRootPart = Character2:FindFirstChild("HumanoidRootPart");

        if v32 and HumanoidRootPart then
            if v32:GetState() ~= Enum.HumanoidStateType.Running then
                v32:ChangeState(Enum.HumanoidStateType.Running);
            end;

            local UpVector = HumanoidRootPart.CFrame.UpVector;
            local v33 = UpVector:Cross(Vector3.new(0, 1, 0));
            local Magnitude = v33.Magnitude;
            local v34 = UpVector:Dot(Vector3.new(0, 1, 0));
            local math_atan2_ret = math.atan2(Magnitude, v34);
            HumanoidRootPart.AssemblyAngularVelocity = v33.Magnitude <= 0 and Vector3.new(0, 0, 0) or v33.Unit * math_atan2_ret;
        end;
    end;

    if require(game.ReplicatedStorage.Global).skyp and (require(game.ReplicatedStorage.Global).skyp.noflight and require(game.ReplicatedStorage.Global).skyp.Mode == 2) then
        require(game.ReplicatedStorage.Global).skyp.noflight = false;
        require(game.ReplicatedStorage.Global).skyp:SetFlight(0);
    end;

    if require(game.ReplicatedStorage.Global).skyp and require(game.ReplicatedStorage.Global).skyp.Mode == 1 then
        require(game.ReplicatedStorage.Global).skyp:SetFlight(0);
    end;

    local u35 = false;

    if v26 and not v31 then
        u22 = os.clock();
        local u36 = u22;
        task.delay(0.3, function() -- Line: 241
            -- upvalues: u22 (ref), u36 (copy), u35 (ref), SkyMovement (ref), LocalPlayer (ref)
            if u22 ~= u36 then
                return;
            end;

            u35 = true;

            if SkyMovement.Mode == 1 then
                SkyMovement:SetFlight(0);

                return;
            end;

            SkyMovement:SetFlight(1, 1 + (LocalPlayer.Data.Race.A.Value - 1) * 0.275);
        end);
    end;

    if SkyMovement and (SkyMovement.Mode and SkyMovement.Mode ~= 0) then
        return;
    end;

    local Character3 = LocalPlayer.Character;
    local Humanoid = Character3.Humanoid;
    local HumanoidRootPart = Character3.HumanoidRootPart;
    local u37 = Humanoid.MoveDirection * Vector3.new(1, 0, 1);
    local v38;

    if u37.Magnitude < 0.05 then
        u37 = (workspace_CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit;
        v38 = true;
    else
        v38 = false;
    end;

    local v39 = tick();

    if v39 - u6.LastUse > u2 - 0.125 then
        local v40 = u2 - (v39 - u6.LastUse);

        if v40 > 0 then
            task.wait(v40 + 0.008333333333333333);
            v39 = tick();
        end;
    end;

    if v39 - u6.LastUse < u2 or (LocalPlayer.Character.Humanoid.Health <= 0 or Humanoid.Sit) then
        return;
    end;

    if Character3.Busy.Value and not Character3:GetAttribute("NoTransform") or (require(game.ReplicatedStorage.Global).Swimming or Character3.Stun.Value > 0) then
        return;
    end;

    if not Character3:FindFirstChild("DoorMode") then
        if Character3:FindFirstChild("Phoenix") or (HumanoidRootPart:FindFirstChild("MagnetEnableFlight") or (Character3:FindFirstChild("GravityFlight") or (Character3:FindFirstChild("FalconFlight") or Character3:FindFirstChild("Dragon")))) then
            return;
        end;

        if Character3:FindFirstChild("DisableMovement") then
            return;
        end;
    end;

    if (u37.Magnitude < 0.05 or u37 ~= u37) and true or math.abs(u37.Y) > 10 then
        return;
    end;

    if tick() - (require(game.ReplicatedStorage.Global).mobilityCooldown or 0) < 0.1 then
        return;
    end;

    local _ = v39 - u6.LastUse;

    if Character3.Energy.Value < u3 then
        return;
    end;

    u5 = true;
    require(game.ReplicatedStorage.Global).Dodging = true;
    ReplicatedStorage.PlayerDodged:Fire();
    local v41 = game.Lighting.ClockTime > 18 and true or game.Lighting.ClockTime < 6 or v29;

    if LocalPlayer.Data.Race.Value == "Mink" and LocalPlayer.Data.Race:FindFirstChild("Evolved") then
        u1 = 112.5;
        u3 = 20;
        u2 = 0.4;

        if HumanoidRootPart:FindFirstChild("Agility") then
            u1 = 120;
            u2 = 0.32999999999999996;
        end;

        if Character3:FindFirstChild("Kitsune") then
            u1 = u1 - 7.5;
        end;
    elseif LocalPlayer.Data.Race.Value == "Ghoul" and (LocalPlayer.Data.Race:FindFirstChild("Evolved") and v41) then
        u1 = 107.5;
        u3 = 30;
        u2 = 0.4;

        if Character3:FindFirstChild("Kitsune") then
            u1 = u1 - 5;
        end;
    else
        u1 = 92.5;
        u3 = 30;
        u2 = 0.4;
    end;

    if HumanoidRootPart:FindFirstChild("Heightened Senses") then
        u1 = 117.5;

        if Character3:FindFirstChild("Kitsune") then
            u1 = u1 - 5;
        end;
    end;

    if Character3:FindFirstChild("LeopardRig") then
        u1 = u1 + 10;
    end;

    if Character3:FindFirstChild("LeopardBoost") then
        u1 = u1 + 25;
    end;

    if Character3:FindFirstChild("KitsuneTail3") then
        local math_max_ret = math.max(u1, 120);
        u1 = math.min(u1 + 15, math_max_ret);
    end;

    if Character3:GetAttribute("DashLength") then
        u1 = u1 + Character3:GetAttribute("DashLength");
    end;

    local v42 = (not Character3:GetAttribute("DashLengthAir") or Character3:GetAttribute("DashLengthAir") <= 1) and 0 or Character3:GetAttribute("DashLengthAir");
    local v43 = (not Character3:GetAttribute("DashLengthGround") or Character3:GetAttribute("DashLengthGround") <= 1) and 0 or Character3:GetAttribute("DashLengthGround");

    if Character3:FindFirstChild("Mammoth") then
        u1 = 132;
    end;

    local v44 = 0;

    if Character3:GetAttribute("FishmanDebuff1b") then
        local Attribute = Character3:GetAttribute("FishmanDebuff1a");

        if Character3:GetAttribute("FishmanDebuff1b") > workspace:GetServerTimeNow() then
            v44 = Attribute * 4;
        end;
    end;

    if Character3:GetAttribute("FishmanDebuff2b") then
        local Attribute = Character3:GetAttribute("FishmanDebuff2a");

        if Character3:GetAttribute("FishmanDebuff2b") > workspace:GetServerTimeNow() then
            v44 = Attribute * 8;
        end;
    end;

    if Character3:FindFirstChild("Mammoth") then
        v44 = v44 / 2;
    end;

    local CFrame2 = workspace.CurrentCamera.CFrame;
    local Magnitude = workspace.CurrentCamera.ViewportSize.Magnitude;
    local v45 = false;
    local v46 = false;

    if require(game.ReplicatedStorage.Global).OM and (require(game.ReplicatedStorage.Global).OM.active and (game:GetService("CollectionService"):HasTag(LocalPlayer.Character, "KenUpgrade") and u37:Dot(CFrame2.LookVector) > 0.5)) then
        local l_next = next;
        local Children, v47 = workspace.Characters:GetChildren();
        local v48 = false;

        for _, v in l_next, Children, v47 do
            if v ~= Character3 and (v:FindFirstChild("HumanoidRootPart") and (v:GetAttribute("InCombat") and (v.HumanoidRootPart.CFrame.LookVector:Dot(CFrame2.LookVector) > 0 and withinCone(v.HumanoidRootPart.Position, HumanoidRootPart.Position, CFrame2.LookVector, Magnitude * 0.2, 350)))) then
                v48 = true;
                break;
            end;
        end;

        if v48 then
            v46 = true;
        end;
    end;

    local function GetFloorList(...) -- Line: 424
        local Tagged = game:GetService("CollectionService"):GetTagged("IgnoreForMovementGroundCheck");

        for _, v in pairs({ ... }) do
            table.insert(Tagged, v);
        end;

        return Tagged;
    end;

    local v49 = false;

    if Util.Ray(HumanoidRootPart.Position, Vector3.new(0, -HumanoidRootPart.Size.Y * 1.5 * 2 - 1), GetFloorList(workspace.Characters, workspace.Enemies)) then
        v45 = true;

        if LocalPlayer.Data.Race:FindFirstChild("Evolved") then
            v49 = true;
        end;
    end;

    if v45 and v43 > 0 then
        u1 = u1 + v43;
    elseif not v45 and v42 > 0 then
        u1 = u1 + v42;
    end;

    u1 = math.max(u1 - v44, 40);

    if v46 then
        u1 = u1 * 1.5;

        if u28 then
            u1 = u1 * (1 + u28 * 0.25);
        end;
    end;

    game.ReplicatedStorage.Remotes.CommE:FireServer("Dodge", nil, u3, v45, workspace:GetServerTimeNow());

    if u4 then
        u4:replicate({
            Multiplier = 0.7,
            Duration = 0.3,
            HRP = Character3.HumanoidRootPart,
            Humanoid = Character3.Humanoid,
            Mink = u27,
            Ground = v45
        });
    end;

    u6.LastUse = v39;

    local function PlayAnimation() -- Line: 479
        -- upvalues: Humanoid (copy), UserInputService (ref), workspace_CurrentCamera (ref), Character3 (copy), u20 (ref), Util (ref)
        local v50 = "Forward";
        local v51;

        if Humanoid.MoveDirection.Magnitude > 0.01 then
            v51 = Humanoid.MoveDirection * Vector3.new(1, 0, 1);
        else
            v51 = false;
        end;

        if v51 and (require(game.ReplicatedStorage.Global).Shiftlock or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter) then
            local v52 = v51:Dot((workspace_CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)).unit);
            local v53 = v51:Dot((workspace_CurrentCamera.CFrame.RightVector * Vector3.new(1, 0, 1)).unit);
            v50 = v52 > 0.5 and "Forward" or (v53 > 0.5 and "Right" or (v53 < -0.5 and "Left" or (v52 < -0.5 and "Backward" or v50)));
        end;

        local v54 = 1.65;
        local v55 = Character3:FindFirstChildWhichIsA("Tool") and Character3:FindFirstChildWhichIsA("Tool").ToolTip == "Gun";

        if v50 == "Forward" or v55 and v50 == "Backward" then
            u20 = not u20;
            v50 = v50 .. (u20 and "2" or "");
        end;

        local v56 = "";

        if v55 then
            v50 = v50 .. "Gun";
            v54 = 1;
        elseif Character3:FindFirstChild("KitsuneTail3") then
            v56 = "Kitsune";
            v54 = 1;

            if v50 == "Forward2" then
                v50 = "Forward";
            end;
        else
            if Character3:FindFirstChild("PainTransformed") then
                return;
            end;

            if Character3:FindFirstChild("__Room") and Character3:GetAttribute("AuraActive") then
                return;
            end;

            if Character3:FindFirstChild("Dark Blade") or Character3:FindFirstChild("Triple Dark Blade") then
                v56 = "DB";
                v54 = 1.6;

                if v50 == "Left" or v50 == "Right" then
                    v54 = 1;
                elseif v50 == "Backward" then
                    v54 = 1.45;
                end;
            end;
        end;

        local v57 = Util.Anims:Get(Character3, v56 .. "Dash" .. v50);

        if v55 then
            v57._Object.Priority = Enum.AnimationPriority.Movement;
        end;

        v57:Play(0.1, nil, v54);

        return v57;
    end;

    local v58 = PlayAnimation();
    local v59, u60;

    if v49 and not require(game.ReplicatedStorage.Global).InSafeZone then
        v59 = 0.5;
        u60 = 2.4;
    else
        v59 = 0.333;
        u60 = 2;
    end;

    local u61 = not Character3:FindFirstChild("LeopardRig");
    local Attribute = Character3:GetAttribute("ControlDisassemble");

    if u27 and (u27 > 1 and (u7.IsDown and not v31)) then
        u22 = os.clock();
        local u62 = u22;
        task.delay(0.3, function() -- Line: 573
            -- upvalues: u22 (ref), u62 (copy), u21 (ref), u35 (ref), Util (ref), Character3 (copy), Effect (ref), u5 (ref), u27 (ref), u4 (ref), Humanoid (copy), u37 (ref), HumanoidRootPart (copy), GetFloorList (copy), u60 (ref), Attribute (copy), UserInputService (ref), u61 (ref), workspace_CurrentCamera (ref), RunService (ref), PlayAnimation (copy), u6 (ref), fixHumanoidState (copy)
            if u22 ~= u62 or tick() - u21 <= 0.666 then
                return;
            end;

            u35 = true;
            local v63 = Util.BodyMover.new(Character3):Create("BodyPosition", {
                Duration = 2,
                Priority = 1000,
                Position = Character3.HumanoidRootPart.Position
            });
            local os_clock_ret = os.clock();
            local Folder = Instance.new("Folder", Character3);
            Effect.new("RaceAwakenings.Mink"):replicate({
                index = 2,
                root = Character3.HumanoidRootPart,
                reference = Folder
            });
            game.ReplicatedStorage.Remotes.CommE:FireServer("MinkHold", "Start", os.clock());
            local v64 = Util.Anims:Get(Character3, "SuperhumanV2Z");
            v64:Play(0.1);

            repeat
                task.wait();
                v64:AdjustSpeed(0);
                v64.TimePosition = 0.2;
                u5 = true;
                require(game.ReplicatedStorage.Global).Dodging = true;
            until u22 ~= u62 or Character3.Stun.Value > 0 and not Character3.Busy.Value or os.clock() - os_clock_ret >= 0.45;

            Folder:Destroy();
            v63:Destroy();
            v64:Stop();

            if u22 == u62 and (Character3.Stun.Value <= 0 and (not Character3.Busy.Value and (Character3:FindFirstChild("RaceTransformed") and Character3.RaceTransformed.Value))) then
                game.ReplicatedStorage.Remotes.CommE:FireServer("MinkHold", "Fire", 0.26249999999999996);
                local _ = workspace.CurrentCamera.CFrame.LookVector;
                local v65 = tick();
                local v66 = tick();
                local v67 = (493.75 + (u27 - 1) * 75) * 1.45;
                local v68 = false;

                if u4 then
                    u4:replicate({
                        Multiplier = 0.7,
                        Duration = 0.26249999999999996,
                        Super = true,
                        HRP = Character3.HumanoidRootPart,
                        Humanoid = Character3.Humanoid
                    });
                end;

                while tick() - v65 < 0.26249999999999996 do
                    local v69 = tick() - v66;
                    local v70 = tick() - v65;
                    local v71 = math.clamp(v70, 0, 0.26249999999999996) - 0.03333333333333333;
                    local v72 = Humanoid.MoveDirection * Vector3.new(1, 0, 1);

                    if (v72.Magnitude < 0.05 or v72 ~= v72) and true or math.abs(v72.Y) > 10 then
                        v72 = u37;
                    else
                        u37 = v72;
                    end;

                    if Util.Ray(HumanoidRootPart.Position, HumanoidRootPart.Velocity * v69 * 3, GetFloorList(Character3, workspace._WorldOrigin)) or Character3.Busy.Value and not Character3:GetAttribute("NoTransform") or (require(game.ReplicatedStorage.Global).Swimming or Humanoid.Sit) then
                        break;
                    end;

                    local v73 = Util.Ray(HumanoidRootPart.Position, Vector3.new(0, -HumanoidRootPart.Size.Y * 1.5 * 2 - 1), GetFloorList(workspace.Characters, workspace.Enemies));
                    local v74 = v72 * v67 * (u60 * math.max(0.2, 1 - v71 / 0.26249999999999996 * 0.8) ^ 1.5);
                    local v75 = v73 and HumanoidRootPart.Velocity.Y or math.min(0, HumanoidRootPart.Velocity.Y + 1200 * v69 - workspace.Gravity * v69);
                    local v76 = v74 + Vector3.new(0, v75, 0);

                    if not Attribute then
                        if u61 and not (Character3:FindFirstChild("MagnetArms") and (require(game.ReplicatedStorage.Global).Shiftlock or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter)) then
                            HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.CFrame.p + v72);
                        else
                            HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.CFrame.p + workspace_CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1));
                        end;
                    end;

                    if Util.Ray(HumanoidRootPart.Position - Vector3.new(0, HumanoidRootPart.Size.Y * 1.75 - 0.2, 0), v76 * Vector3.new(1, 0, 1) * v69, GetFloorList(workspace.Characters, workspace.Enemies)) then
                        local v77 = v72 * v67 * 0.6 * (u60 * math.max(0.2, 1 - v71 / 0.26249999999999996 * 0.8) ^ 1.7);
                        local v78 = v73 and HumanoidRootPart.Velocity.Y or math.min(0, HumanoidRootPart.Velocity.Y + 1200 * v69 - workspace.Gravity * v69);
                        v76 = v77 + Vector3.new(0, v78, 0);
                    end;

                    HumanoidRootPart.Velocity = v76;
                    v66 = tick();
                    RunService.RenderStepped:wait();

                    if not v68 then
                        PlayAnimation();
                        v68 = true;
                    end;
                end;

                HumanoidRootPart.Velocity = HumanoidRootPart.Velocity * Vector3.new(0.33, 1, 0.33);
            else
                game.ReplicatedStorage.Remotes.CommE:FireServer("MinkHold", "Cancel");
            end;

            u21 = tick();
            u5 = false;
            require(game.ReplicatedStorage.Global).Dodging = false;
            u6.LastAfter = tick();
            fixHumanoidState();
        end);
    end;

    local u79 = u28 and u28 > 1 and 1 or 0.825;
    local v80;

    if u28 and (require(game.ReplicatedStorage.Global).OM.active or u28 > 1) and (v45 and tick() - (require(game.ReplicatedStorage.Global).lastCyborgJump or 0) > 1.666) then
        Humanoid.JumpPower = Humanoid.JumpPower + u79 * 130;
        local u81 = false;
        v80 = Humanoid.Jumping:Connect(function() -- Line: 705
            -- upvalues: u81 (ref), Util (ref), HumanoidRootPart (copy), GetFloorList (copy), u1 (ref), u79 (ref), Effect (ref), u28 (ref)
            if u81 then
                return;
            end;

            if not Util.Ray(HumanoidRootPart.Position, Vector3.new(0, -HumanoidRootPart.Size.Y * 1.5 * 2 - 1), GetFloorList(workspace.Characters, workspace.Enemies)) then
                return;
            end;

            u81 = true;
            u1 = u1 + u79 * 110;
            require(game.ReplicatedStorage.Global).lastCyborgJump = tick();
            game.ReplicatedStorage.Remotes.CommE:FireServer("CyborgJump");
            Effect.new("RaceAwakenings.CyborgJump"):replicate({
                ID = 1,
                CFrame = HumanoidRootPart.CFrame,
                RootPart = HumanoidRootPart,
                Strong = u28 > 1
            });
        end);
    else
        v80 = false;
    end;

    local v82 = v39;

    while tick() - v39 < 0.3 and not u35 do
        local v83 = tick() - v82;
        local v84 = tick() - v39;
        local v85 = math.clamp(v84, 0, 0.3) - 0.03333333333333333;
        local v86 = Humanoid.MoveDirection * Vector3.new(1, 0, 1);

        if v38 and v86.Magnitude < 0.05 then
            v86 = (workspace_CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit;
        end;

        if (v86.Magnitude < 0.05 or v86 ~= v86) and true or math.abs(v86.Y) > 10 then
            v86 = u37;
        else
            u37 = v86;
        end;

        if Util.Ray(HumanoidRootPart.Position, HumanoidRootPart.Velocity * v83 * 3, GetFloorList(Character3, workspace._WorldOrigin)) or Character3.Busy.Value and not Character3:GetAttribute("NoTransform") or (require(game.ReplicatedStorage.Global).Swimming or Humanoid.Sit) then
            break;
        end;

        local v87 = v45 or Util.Ray(HumanoidRootPart.Position, Vector3.new(0, -HumanoidRootPart.Size.Y * 1.5 * 2 - 1), GetFloorList(workspace.Characters, workspace.Enemies));
        local v88 = u37 * u1 * (u60 * math.max(v45 and v59 and v59 or 0.1, 1 - v85 / 0.3 * (v45 and (1 - v59 or 1) or 1)) ^ 1.3);
        local v89 = v87 and HumanoidRootPart.Velocity.Y or math.min(0, HumanoidRootPart.Velocity.Y + 1200 * v83 - workspace.Gravity * v83);
        local v90 = v88 + Vector3.new(0, v89, 0);

        if not Attribute then
            if u61 and not (Character3:FindFirstChild("MagnetArms") and (require(game.ReplicatedStorage.Global).Shiftlock or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter)) then
                HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.CFrame.p + u37);
            else
                HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.CFrame.p + workspace_CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1));
            end;
        end;

        HumanoidRootPart.Velocity = v90;
        v82 = tick();
        RunService.RenderStepped:wait();
        u37 = v86;
    end;

    if v80 then
        Humanoid.JumpPower = Humanoid.JumpPower - u79 * 130;
        v80:Disconnect();
    end;

    if Character3.Busy.Value and v58 then
        v58:Stop();
    end;

    require(game.ReplicatedStorage.Global).SetRunning(true);
    fixHumanoidState();
    u6.LastAfter = tick();
    u5 = false;
    require(game.ReplicatedStorage.Global).Dodging = false;
end;

local u91 = tick();
local u92 = tick();
local u93 = 0;
local Vector2_new_ret = Vector2.new(0, 0);

function checkFlick(p94, p95)
    return p95.X + 0.2 > p94.X and (p95.X - 0.2 < p94.X and (p95.Y + 0.2 > p94.Y and p95.Y - 0.2 < p94.Y));
end;

function xboxDash(p96, p97)
    -- upvalues: UserInputService (copy), u91 (ref), u92 (ref), u93 (ref), Vector2_new_ret (ref), handleAction (copy)
    if UserInputService.GamepadEnabled and p96.UserInputType == Enum.UserInputType.Gamepad1 then
        if game:GetService("GuiService").SelectedObject then
            return;
        end;

        if p96.KeyCode == Enum.KeyCode.Thumbstick1 then
            if math.abs(p96.Position.X) < 0.74 and math.abs(p96.Position.Y) < 0.74 then
                u91 = tick();

                if tick() - u92 <= 0.15 then
                    u92 = 0;
                    u93 = tick();
                end;
            end;

            if (math.sqrt(p96.Position.X ^ 2 + p96.Position.Y ^ 2) >= 0.76 or (math.abs(p96.Position.X) >= 0.76 or math.abs(p96.Position.Y) >= 0.76)) and tick() - u91 <= 0.15 then
                u91 = 0;
                u92 = tick();
                local Vector2_new_ret2 = Vector2.new(p96.Position.X, p96.Position.Y);

                if tick() - u93 <= 0.15 and checkFlick(Vector2_new_ret2, Vector2_new_ret) then
                    u93 = 0;
                    handleAction("BoundActionDodge", Enum.UserInputState.Begin, nil);
                    task.defer(function() -- Line: 828
                        -- upvalues: handleAction (ref)
                        handleAction("BoundActionDodge", Enum.UserInputState.End, nil);
                    end);

                    return;
                end;

                Vector2_new_ret = Vector2_new_ret2;
            end;
        end;
    end;
end;

UserInputService.InputChanged:connect(xboxDash);
MobileUIController:UnbindContextButton("BoundActionDodge");
ContextActionService:UnbindAction("BoundActionDodge");

if IsMobile() then
    if not MobileUIController:CreateContextButton("BoundActionDodge", handleAction) then
        ContextActionService:BindAction("BoundActionDodge", handleAction, false, Enum.KeyCode.Q);
    end;
else
    local function reflectIsFlashstepOwned() -- Line: 856
        -- upvalues: Character (copy), MobileUIController (copy), ContextActionService (copy), handleAction (copy)
        if not Character:HasTag("Soru") then
            MobileUIController:CreateContextButton("BoundActionDodge", handleAction, Enum.KeyCode.Q);

            return;
        end;

        if MobileUIController:GetContextButton("BoundActionDodge") then
            MobileUIController:UnbindContextButton("BoundActionDodge");
        end;

        ContextActionService:BindAction("BoundActionDodge", handleAction, false, Enum.KeyCode.Q);
    end;

    reflectIsFlashstepOwned();
    local u98 = nil;

    local function instanceAdded(p99) -- Line: 871
        -- upvalues: Character (copy), u98 (ref), reflectIsFlashstepOwned (copy)
        if p99 == Character then
            if u98 then
                u98:Disconnect();
                u98 = nil;
            end;

            reflectIsFlashstepOwned();
        end;
    end;

    if Character:HasTag("Soru") then
        if Character == Character then
            if u98 then
                u98:Disconnect();
                u98 = nil;
            end;

            reflectIsFlashstepOwned();
        end;
    else
        u98 = CollectionService:GetInstanceAddedSignal("Soru"):Connect(instanceAdded);
    end;
end;