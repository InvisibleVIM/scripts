-- Decompiled with Potassium's decompiler.

local RunService = game:GetService("RunService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local Effect = require(ReplicatedStorage.Effect);
local Util = require(ReplicatedStorage.Util);
local _ = Util.Anims;

local function lerp(p1, p2, p3) -- Line: 19
    return p1 + (p2 - p1) * p3;
end;

local u4 = {
    FlightType = {
        None = 0,
        Glide = 1,
        Free = 2
    }
};
local u5 = {
    CharacterReady = false,
    HasJumped = false,
    Mode = u4.FlightType.None,
    Forces = {
        BV = nil,
        BG = nil
    },
    User = {
        Character = nil,
        Humanoid = nil,
        RootPart = nil
    }
};

local function canRun() -- Line: 60
    -- upvalues: u5 (copy), u4 (copy), Util (copy)
    local v6 = true;

    for _, v in u5.User do
        if v == nil or not v:IsDescendantOf(workspace) then
            v6 = false;
        end;
    end;

    for _, v in u5.Forces do
        if v == nil or v.Parent == nil then
            v6 = false;
        end;
    end;

    if u5.User.Humanoid.Health <= 0 or (u5.User.Humanoid.Sit == true or (u5.Mode == u4.FlightType.None or not (u5.User.Transformed and u5.User.Transformed.Value))) then
        v6 = false;
    end;

    if u5.Mode == u4.FlightType.Glide and Util.Ray(u5.User.RootPart.Position, CFrame.new(u5.User.RootPart.Position).UpVector.Unit * -u5.User.Humanoid.HipHeight, { workspace.Characters, workspace.Enemies }) then
        v6 = false;
    end;

    return v6;
end;

local function cancelFlight() -- Line: 88
    -- upvalues: u5 (copy), u4 (copy), Effect (copy)
    u5.Mode = u4.FlightType.None;

    if u5.Forces.BV ~= nil then
        u5.Forces.BV:Destroy();
    end;

    if u5.Forces.BG ~= nil then
        u5.Forces.BG:Destroy();
    end;

    u5.User.Humanoid.PlatformStand = false;
    u5.User.Humanoid.AutoRotate = true;
    u5.User.Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp);
    Effect.new("RaceAwakenings.Skypiean"):replicate({
        Index = 3,
        Operation = 0,
        Root = u5.User.RootPart
    });
end;

local function getAnimation(p7) -- Line: 107
    local UpperTorso = p7:FindFirstChild("UpperTorso");

    if not UpperTorso then
        return;
    end;

    local v8, v9, v10;
    v8, v9, v10 = pairs(workspace._WorldOrigin.PlayerAccessoriesProxy:GetChildren());
    local v11;

    while true do
        local v11;
        local v12 = 0;

        while true do
            if v12 == 0 then
                v12 = -1;
                local v13;
                v13, v11 = v8(v9, v10);

                if v13 == nil then
                    v12 = -2;
                    break;
                end;

                v10 = v13;
                v12 = 1;
                continue;
            elseif v12 == 1 then
                v12 = -1;
                local RootPart = v11:FindFirstChild("RootPart");

                if not RootPart then
                    v12 = -3;
                    break;
                end;

                local Motor6D = RootPart:FindFirstChild("Motor6D");

                if not (Motor6D and (Motor6D.Part0 == UpperTorso and (v11:FindFirstChild("AnimationController") and v11.AnimationController:FindFirstChild("Animator")))) then
                    v12 = -3;
                    break;
                end;

                v12 = -2;
                break;
            else
                break;
            end;
        end;

        if v12 == -2 then
            break;
        end;

        if v12 == -3 then
            continue;
        end;
    end;

    local v14, v15, v16;
    v14, v15, v16 = pairs(v11.AnimationController.Animator:GetPlayingAnimationTracks());
    local v17, v18, v19;

    if type(v14) == "function" then
        v17, v18 = v14(v15, v19);
    else
        v17, v18 = next(v14, v19);
    end;

    v19 = v17;
end;

function u5.SetCharacter(p20: table, p21: userdata) -- Line: 130
    -- upvalues: u4 (copy)
    if p21 == nil then
        warn("[SkyMovement]", "Attempted to reference character, but it does not exist");

        return;
    end;

    p20.User.Character = p21;
    local HumanoidRootPart = p21:FindFirstChild("HumanoidRootPart");
    local Humanoid = p21:FindFirstChild("Humanoid");

    if HumanoidRootPart == nil or Humanoid == nil then
        warn("[SkyMovement]", "Character found, but RootPart or Humanoid was missing");

        return;
    end;

    p20.User.RootPart = HumanoidRootPart;
    p20.User.Humanoid = Humanoid;
    p20.User.Transformed = p21:FindFirstChild("RaceTransformed");
    p20.CharacterReady = true;
    p20.Mode = u4.FlightType.None;
end;

local function _(p22) -- Line: 149
    return require(game.ReplicatedStorage.Util.IsTransformed)(p22, false, false);
end;

function u5.SetFlight(u23, p24, p25) -- Line: 180
    -- upvalues: cancelFlight (copy), u4 (copy), Effect (copy), Util (copy), canRun (copy), RunService (copy)
    local u26 = p25 or 1;

    if u23.CharacterReady == true then
        cancelFlight();
        local Character = u23.User.Character;

        if require(game.ReplicatedStorage.Util.IsTransformed)(Character, false, false) then
            return;
        end;

        if p24 ~= u23.Mode then
            game.ReplicatedStorage.Remotes.CommE:FireServer("SkypieaFlight", p24);

            if p24 ~= u4.FlightType.None then
                if p24 == u4.FlightType.Glide then
                    u23.Mode = p24;
                    Effect.new("RaceAwakenings.Skypiean"):replicate({
                        Index = 3,
                        Operation = 1,
                        Root = u23.User.RootPart,
                        MaxGlideSpeed = 250 * u26
                    });
                    u23.User.Humanoid.AutoRotate = false;
                    u23.User.Humanoid.PlatformStand = true;
                    u23.Forces.BV = Util.BodyMover.new(u23.User.Character):Create("BodyVelocity", {
                        Priority = (-1 / 0),
                        Velocity = Vector3.new(0, 0, 0)
                    });
                    u23.Forces.BG = Util.BodyMover.new(u23.User.Character):Create("BodyGyro", {
                        Priority = (-1 / 0),
                        D = 2000,
                        P = 55000,
                        CFrame = workspace.CurrentCamera.CFrame
                    });
                    local u27 = 250 * u26;
                    local u28 = 150 * u26;
                    local u29 = Vector3.new(0, 0, 0);
                    local Velocity = u23.User.RootPart.Velocity;

                    if Velocity.Y < 0 then
                        local v30 = (Vector3.new(0, -1, 0)):Dot(workspace.CurrentCamera.CFrame.LookVector) * math.abs(Velocity.Y);
                        u28 = math.min(u27, v30);

                        if u28 < 150 * u26 then
                            u28 = 150 * u26;
                        end;
                    end;

                    task.spawn(function() -- Line: 222
                        -- upvalues: u23 (copy), canRun (ref), u28 (ref), u26 (ref), u27 (copy), Velocity (copy), u29 (ref), RunService (ref), cancelFlight (ref)
                        local Animation = Instance.new("Animation");
                        Animation.AnimationId = "rbxassetid://11459423126";
                        local v31 = u23.User.Humanoid:LoadAnimation(Animation);
                        v31:Play();
                        Animation:Destroy();
                        local v32 = 0;

                        while canRun() and (not u23.User.Character.Busy.Value and u23.User.Character.Stun.Value <= 0) do
                            local Character2 = u23.User.Character;

                            if require(game.ReplicatedStorage.Util.IsTransformed)(Character2, false, false) then
                                break;
                            end;

                            local LookVector = workspace.CurrentCamera.CFrame.LookVector;
                            local v33 = (Vector3.new(0, -1, 0)):Dot(workspace.CurrentCamera.CFrame.LookVector);
                            u28 = math.clamp(u28 + v33 * 2 - v32 * 15, 150 * u26, u27);
                            local v34 = u28 >= 0 and 4 + 4 * (u28 / u27) or 4;

                            if u28 < 0 then
                                if v33 > 0 then
                                    local v35 = (Vector3.new(0, -1, 0)):Dot(workspace.CurrentCamera.CFrame.LookVector) * math.abs(Velocity.Y);
                                    u28 = math.min(u27, v35);
                                end;

                                u29 = u29:Lerp((Vector3.new(0, -1, 0)).Unit * math.abs(u28) + Vector3.new(0, -v34, 0), 0.05);
                            else
                                u29 = u29:Lerp(LookVector.Unit * u28 + Vector3.new(0, -v34, 0), 0.05);
                            end;

                            u23.Forces.BV:Set(u29);
                            u23.Forces.BG:Set(workspace.CurrentCamera.CFrame);
                            v32 = RunService.RenderStepped:Wait();
                        end;

                        if v31 then
                            v31:Stop();
                        end;

                        cancelFlight();
                    end);
                elseif p24 == u4.FlightType.Free then
                    u23.Mode = p24;
                    u23.User.Humanoid.AutoRotate = false;
                    u23.User.Humanoid.PlatformStand = true;
                    u23.Forces.BV = Util.BodyMover.new(u23.User.Character):Create("BodyVelocity", {
                        Priority = (-1 / 0),
                        Velocity = Vector3.new(0, 0, 0)
                    });
                    u23.Forces.BG = Util.BodyMover.new(u23.User.Character):Create("BodyGyro", {
                        Priority = (-1 / 0),
                        D = 1000,
                        P = 55000,
                        CFrame = workspace.CurrentCamera.CFrame
                    });
                    task.spawn(function() -- Line: 279
                        -- upvalues: u23 (copy), canRun (ref), u26 (ref), RunService (ref), cancelFlight (ref)
                        local Animation = Instance.new("Animation");
                        Animation.AnimationId = "rbxassetid://11459428581";
                        local v36 = u23.User.Humanoid:LoadAnimation(Animation);
                        v36:Play();
                        Animation:Destroy();

                        while canRun() do
                            local Character2 = u23.User.Character;

                            if require(game.ReplicatedStorage.Util.IsTransformed)(Character2, false, false) then
                                break;
                            end;

                            local v37 = u23.User.Humanoid.MoveDirection.magnitude > 0.03;
                            local v38 = workspace.CurrentCamera.CFrame:VectorToObjectSpace(v37 and u23.User.Humanoid.MoveDirection or Vector3.new());
                            local v39 = v38.magnitude > 0.03 and v38 and v38 or Vector3.new();
                            local v40 = ((v39.magnitude > 0.03 and workspace.CurrentCamera.CFrame:VectorToWorldSpace(v39) or u23.User.RootPart.CFrame.LookVector) + Vector3.new(0, -v39.Y, 0)).unit * (120 * u26);
                            u23.Forces.BV:Set(v40 * (v37 and 1 or 0));
                            u23.Forces.BG:Set(workspace.CurrentCamera.CFrame);
                            RunService.RenderStepped:Wait();
                        end;

                        if v36 then
                            v36:Stop();
                        end;

                        cancelFlight();
                    end);
                end;
            end;
        end;
    else
        warn("[SkyMovement]", "SetFlight was called before character was defined");
    end;
end;

return u5;