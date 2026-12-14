-- Decompiled with Potassium's decompiler.

local u1 = 200;
local u2 = 15;
game:GetService("RunService");
game:GetService("ReplicatedStorage");
local CollectionService = game:GetService("CollectionService");
local Effect = require(game.ReplicatedStorage:WaitForChild("Effect"));
local u3;

if game.ReplicatedStorage.EffectContainer:FindFirstChild("Shared") and game.ReplicatedStorage.EffectContainer.Shared:FindFirstChild("Soru") then
    u3 = Effect.new("Shared.Soru");
else
    u3 = nil;
end;

local Util = require(game.ReplicatedStorage.Util);
local MobileUIController = require(game.ReplicatedStorage.Controllers.UI.MobileUIController);
local _ = workspace.CurrentCamera;
local u4 = {
    LastAfter = 0,
    LastUse = 0
};
require(game.ReplicatedStorage.Global).Dodging = false;
local ContextActionService = game:GetService("ContextActionService");
local UserInputService = game:GetService("UserInputService");
local LocalPlayer = game.Players.LocalPlayer;
local Character = LocalPlayer.Character;
local Mouse = LocalPlayer:GetMouse();
local TouchEnabled = UserInputService.TouchEnabled;
local u5 = false;

local function handleAction(p6, p7, p8) -- Line: 36
    -- upvalues: LocalPlayer (copy), u2 (ref), u1 (ref), Character (copy), TouchEnabled (copy), MobileUIController (copy), u5 (ref), UserInputService (copy), Mouse (copy), u4 (copy), Effect (copy), Util (copy), u3 (copy)
    local SeatUtil = require(game.ReplicatedStorage.Util.SeatUtil);
    local v9 = false;

    if LocalPlayer.Data.Race.Value == "Human" and LocalPlayer.Data.Race:FindFirstChild("Evolved") then
        u2 = 10;
        u1 = 350;
    else
        v9 = LocalPlayer.Data.Race.Value == "Skypiea" and (LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("RaceTransformed") and LocalPlayer.Character.RaceTransformed.Value)) and true or v9;
        u2 = 15;
        u1 = 200;
    end;

    local Attribute = Character:GetAttribute("FlashstepCooldown");

    if Attribute and Attribute > 0 then
        u2 = u2 * (1 - Attribute);
    end;

    local v10 = TouchEnabled and p8.KeyCode == Enum.KeyCode.Unknown;
    local v11;

    if p7 == Enum.UserInputState.Begin then
        v11 = p8.UserInputState == Enum.UserInputState.Begin;
    else
        v11 = false;
    end;

    local v12;

    if p7 == Enum.UserInputState.End then
        v12 = p8.UserInputState == Enum.UserInputState.End;
    else
        v12 = false;
    end;

    if v10 and v12 or not v10 and v11 then
        if not Character:HasTag("Soru") then
            return;
        end;

        local ContextButton = MobileUIController:GetContextButton(p6);
        local v13 = p8.UserInputType == Enum.UserInputType.MouseButton1;

        if v10 or v13 then
            if u5 then
                task.wait();
                u5 = false;
                require(game.ReplicatedStorage.Global).mobileSoru = false;

                if ContextButton then
                    ContextButton:SetAttribute("Selected", false);
                end;

                return;
            end;

            if ContextButton then
                ContextButton:SetAttribute("Selected", true);
            end;

            u5 = true;
            require(game.ReplicatedStorage.Global).mobileSoru = true;
            local v14 = tick();

            repeat
                task.wait();
            until tick() - v14 > 0.03333333333333333;

            if v13 then
                local u15 = true;
                local u16 = nil;
                u16 = UserInputService.InputBegan:Connect(function(p17, p18) -- Line: 93
                    -- upvalues: u16 (ref), u15 (ref)
                    if p17.UserInputType == Enum.UserInputType.MouseButton1 and not p18 then
                        u16:Disconnect();
                        u16 = nil;
                        u15 = false;
                    end;
                end);

                while u15 do
                    task.wait();
                end;
            else
                local v19;

                repeat
                    local v20;
                    v20, v19 = UserInputService.TouchTapInWorld:Wait();
                    _ = v20;
                until v19 == false;
            end;

            if u5 == false then
                if ContextButton then
                    ContextButton:SetAttribute("Selected", false);
                end;

                return;
            end;
        end;

        u5 = false;

        if ContextButton then
            ContextButton:SetAttribute("Selected", false);
        end;

        require(game.ReplicatedStorage.Global).mobileSoru = false;
        local Humanoid = Character.Humanoid;
        local HumanoidRootPart = Character.HumanoidRootPart;
        local p = Mouse.Hit.p;
        local v21 = tick();
        local v22 = Character:FindFirstChildOfClass("Tool");

        if v22 and v22:GetAttribute("State") == "StartCasting" then
            return;
        end;

        if LocalPlayer.Character.Humanoid.Health <= 0 or SeatUtil.isSeated(Character) then
            return;
        end;

        if u1 < (p - HumanoidRootPart.Position).magnitude then
            if not v9 then
                return;
            end;

            p = (CFrame.new(HumanoidRootPart.Position, p) * CFrame.new(0, 0, -u1)).Position;
        end;

        if Character.Busy.Value or (require(game.ReplicatedStorage.Global).Swimming or (HumanoidRootPart.Anchored or Character.Stun.Value > 0)) then
            return;
        end;

        if not Character:FindFirstChild("DoorMode") then
            if Character:FindFirstChild("Phoenix") or Character:FindFirstChild("Dragon") then
                return;
            end;

            if Character:FindFirstChild("DisableMovement") then
                return;
            end;
        end;

        if Character.Energy.Value < 10 then
            return;
        end;

        if v21 - u4.LastUse < u2 then
            local v23;

            if Character:FindFirstChild("Humanoid") and (Character.Humanoid:GetAttribute("SoruCharges") and Character.Humanoid:GetAttribute("SoruCharges") > 0) then
                Character.Humanoid:SetAttribute("SoruCharges", Character.Humanoid:GetAttribute("SoruCharges") - 1);
                v23 = true;
            else
                v23 = false;
            end;

            if not v23 then
                return;
            end;
        end;

        local CFrame2 = HumanoidRootPart.CFrame;
        local v24 = HumanoidRootPart.CFrame - HumanoidRootPart.CFrame.p + p + Vector3.new(0, HumanoidRootPart.Size.Y * 1.5, 0);
        local math_random_ret = math.random(1, 999999999);
        game.ReplicatedStorage.Remotes.CommE:FireServer("Soru", CFrame2, v24, workspace:GetServerTimeNow(), math_random_ret);
        local u25 = false;
        local v26 = false;
        local v27 = false;
        local v28 = Character:FindFirstChild("YetiRig") and true or false;

        if LocalPlayer.Data.Race.Value == "Human" and (LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("RaceTransformed") and LocalPlayer.Character.RaceTransformed.Value)) then
            if LocalPlayer.Data.Race:FindFirstChild("A") and LocalPlayer.Data.Race.A.Value >= 1 then
                u25 = LocalPlayer.Data.Race.A.Value;
            end;
        elseif LocalPlayer.Data.Race.Value == "Draco" and LocalPlayer.Data.Race:FindFirstChild("Evolved") then
            v26 = true;
        end;

        if Character:FindFirstChild("__Room") and true or false then
            local __Room = Character:FindFirstChild("__Room");

            if __Room then
                local Attribute2 = __Room:GetAttribute("CFrame");
                local Attribute3 = __Room:GetAttribute("Radius");
                v27 = Attribute2 and (Attribute3 and (v24.Position - Attribute2.Position).Magnitude <= Attribute3) and true or v27;
            end;
        end;

        local v29 = LocalPlayer.Data.DevilFruit.Value == "Gravity-Gravity" and true or false;

        if v28 and not LocalPlayer:GetAttribute("RedYeti") then
            Effect.new("Yeti.Transformed.FlashStep"):play({
                Stage = 1,
                Origin = HumanoidRootPart.Position,
                Root = HumanoidRootPart,
                StartCFrame = CFrame2,
                ID = math_random_ret
            });
        elseif v27 then
            local v30, v31, v32 = Util.Ray(v24.Position + Vector3.new(0, 1, 0), Vector3.new(-0, -10, -0), { workspace._WorldOrigin, workspace.Characters, workspace.Enemies });
            Effect.new("ControlRework.Dodge"):play({
                Stage = 3,
                Root = HumanoidRootPart,
                Character = Character,
                Humanoid = Humanoid,
                EndCF = v24,
                RaycastResult = v30 and {
                    Instance = v30,
                    Position = v31,
                    Normal = v32
                } or nil
            });
        elseif v29 then
            Effect.new("Gravity.Teleport"):play({
                Stage = 1,
                Origin = HumanoidRootPart.Position,
                Root = HumanoidRootPart,
                StartCFrame = CFrame2
            });
        elseif v26 then
            Effect.new("DracoRace.Step"):play({
                ID = 1,
                CFrame = CFrame2,
                Character = Character,
                player = LocalPlayer
            });
        elseif not u25 and u3 then
            u3:play({
                Mode = 1,
                CFrame = CFrame2,
                Character = Character,
                player = LocalPlayer
            });
        end;

        if SeatUtil.isSeated(Character) then
            return;
        end;

        u4.LastUse = v21;
        HumanoidRootPart.CFrame = v24;
        task.delay(1, function() -- Line: 266
            -- upvalues: u2 (ref), u25 (ref)
            if u2 - 1 <= 0 then
                return;
            end;

            game.ReplicatedStorage.Events.PlaySkillCooldownAnimation:Fire("BoundActionSoru", "none", u25 and 0 or u2 - 1);
        end);

        if not v27 then
            if v28 and not LocalPlayer:GetAttribute("RedYeti") then
                Effect.new("Yeti.Transformed.FlashStep"):play({
                    Stage = 2,
                    Origin = HumanoidRootPart.Position,
                    Root = HumanoidRootPart,
                    EndCFrame = v24
                });
            elseif v29 then
                HumanoidRootPart.Velocity = v24.LookVector * 100;
                Effect.new("Gravity.Teleport"):play({
                    Stage = 2,
                    Origin = HumanoidRootPart.Position,
                    Root = HumanoidRootPart,
                    EndCFrame = v24
                });
                Util.Anims:Get(Character, "GravityFlashstep"):Play();
            elseif v26 then
                if Util.Ray(v24.p, Vector3.new(0, 1, 0) * -(0.5 + HumanoidRootPart.Size.Y * 0.5 + Humanoid.HipHeight), { workspace.Characters, workspace.Enemies }) then
                    Util.Anims:Get(Character, "FlashStepDraco"):Play(0, nil, (math.clamp((HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).Magnitude / 16, 1.1, 3.3)));
                end;

                Effect.new("DracoRace.Step"):play({
                    ID = 2,
                    CFrame = HumanoidRootPart.CFrame,
                    Character = Character,
                    player = LocalPlayer
                });
            elseif u25 then
                Util.Anims:Get(Character, "FlashStepRegular"):Play(0, nil, (math.clamp((HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).Magnitude / 16, 1.1, 3.3)));
                Effect.new("RaceAwakenings.Human"):play({
                    Root = HumanoidRootPart,
                    originPos = CFrame2,
                    goalPos = v24,
                    level = u25
                });
            else
                Util.Anims:Get(Character, "FlashStepRegular"):Play(0, nil, (math.clamp((HumanoidRootPart.Velocity * Vector3.new(1, 0, 1)).Magnitude / 16, 1.1, 3.3)));

                if u3 then
                    u3:play({
                        Mode = 2,
                        CFrame = HumanoidRootPart.CFrame,
                        Character = Character
                    });
                end;
            end;
        end;
    end;
end;

MobileUIController:UnbindContextButton("BoundActionSoru");
ContextActionService:UnbindAction("BoundActionSoru");
local u33 = nil;

local function instanceAdded(p34) -- Line: 330
    -- upvalues: Character (copy), u33 (ref), MobileUIController (copy), handleAction (copy), ContextActionService (copy)
    if p34 == Character then
        if u33 then
            u33:Disconnect();
            u33 = nil;
        end;

        local v35 = MobileUIController:CreateContextButton("BoundActionSoru", handleAction, Enum.KeyCode.R, Enum.KeyCode.ButtonR3);

        if v35 then
            v35:SetAttribute("NonToolButton", true);

            return;
        end;

        ContextActionService:BindAction("BoundActionSoru", handleAction, false, Enum.KeyCode.R, Enum.KeyCode.ButtonR3);
    end;
end;

if Character:HasTag("Soru") then
    instanceAdded(Character);
else
    u33 = CollectionService:GetInstanceAddedSignal("Soru"):Connect(instanceAdded);
end;

game.Players.LocalPlayer.Character.ChildAdded:Connect(function(p36) -- Line: 352, Name: hook
    -- upvalues: LocalPlayer (copy), u4 (copy)
    if p36 and p36.Name == "RaceTransformed" then
        p36.Changed:Connect(function(p37) -- Line: 354
            -- upvalues: LocalPlayer (ref), u4 (ref)
            if p37 and LocalPlayer.Data.Race.Value == "Skypiea" then
                u4.LastUse = 0;
            end;
        end);
    end;
end);
local RaceTransformed = game.Players.LocalPlayer.Character:FindFirstChild("RaceTransformed");

if RaceTransformed and RaceTransformed.Name == "RaceTransformed" then
    RaceTransformed.Changed:Connect(function(p38) -- Line: 354
        -- upvalues: LocalPlayer (copy), u4 (copy)
        if p38 and LocalPlayer.Data.Race.Value == "Skypiea" then
            u4.LastUse = 0;
        end;
    end);
end;