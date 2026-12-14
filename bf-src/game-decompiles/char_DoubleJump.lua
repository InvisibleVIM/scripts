-- Decompiled with Potassium's decompiler.

local u1 = 30;
game:GetService("RunService");
game:GetService("ReplicatedStorage");
local Effect = require(game.ReplicatedStorage:WaitForChild("Effect"));
local Util = require(game.ReplicatedStorage.Util);
local _ = workspace.CurrentCamera;
local UserInputService = game:GetService("UserInputService");
local LocalPlayer = game.Players.LocalPlayer;
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui");
local Character = LocalPlayer.Character;
local Humanoid = Character:WaitForChild("Humanoid");
local HumanoidRootPart = Character.HumanoidRootPart;
local u2 = false;
local u3 = false;
Humanoid.StateChanged:Connect(function(p4, p5) -- Line: 26
    -- upvalues: Humanoid (copy), u3 (ref), u2 (ref)
    if p5 ~= Enum.HumanoidStateType.Landed and (p5 ~= Enum.HumanoidStateType.Running or Humanoid.FloorMaterial == Enum.Material.Air) then
        if p5 == Enum.HumanoidStateType.Freefall or p5 == Enum.HumanoidStateType.Jumping then
            u3 = true;
        end;

        return;
    end;

    u3 = false;
    u2 = false;
end);
Humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(function() -- Line: 37
    -- upvalues: Humanoid (copy), u3 (ref), u2 (ref)
    if Humanoid.FloorMaterial == Enum.Material.Air then
        u3 = true;

        return;
    end;

    u3 = false;
    u2 = false;
end);

local function jumped() -- Line: 46
    -- upvalues: u3 (ref), u2 (ref), LocalPlayer (copy), Util (copy), HumanoidRootPart (copy), Humanoid (copy), Character (copy), u1 (ref), Effect (copy)
    game.ReplicatedStorage.PlayerJumpAttempted:Fire();

    if not u3 then
        return;
    end;

    if u2 then
        return;
    end;

    local v6;

    if LocalPlayer.Data.Race.Value == "Cyborg" and (LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("RaceTransformed") and (LocalPlayer.Character.RaceTransformed.Value and (LocalPlayer.Data.Race:FindFirstChild("A") and LocalPlayer.Data.Race.A.Value >= 1)))) then
        v6 = LocalPlayer.Data.Race.A.Value;
    else
        v6 = false;
    end;

    local v7 = Util.Ray(HumanoidRootPart.Position, Vector3.new(0, -HumanoidRootPart.Size.Y * 1.5 * 2 - 10), { workspace.Characters, workspace.Enemies }) and true or false;
    local v8 = v6 and v6 > 1 and 1 or 0.825;
    local v9 = false;

    if v6 and (require(game.ReplicatedStorage.Global).OM.active or v6 > 1) then
        v9 = v7 and tick() - (require(game.ReplicatedStorage.Global).lastCyborgJump or 0) > 1.666 and true or v9;
    end;

    local v10 = Humanoid.JumpPower ^ 2 / 392.4;
    local v11 = Character:FindFirstChild("HydraRig") and 8 or 0;
    local v12 = { Character };
    local v13 = Util.Ray(HumanoidRootPart.Position, Vector3.new(0, -v10 + (3 + v11) - Humanoid.HipHeight - HumanoidRootPart.Size.Y / 2, 0), v12);

    if v13 then
        local _ = v13.CanCollide;
    end;

    if LocalPlayer.Data.Race.Value == "Skypiea" and LocalPlayer.Data.Race:FindFirstChild("Evolved") then
        u1 = 10;
    else
        u1 = 30;
    end;

    if LocalPlayer.Character.Humanoid.Health <= 0 or Humanoid.Sit then
        return;
    end;

    if Character.Busy.Value and not Character:GetAttribute("NoTransform") then
        return;
    end;

    if require(game.ReplicatedStorage.Global).Swimming or (require(game.ReplicatedStorage.Global).Dodging or Character.Stun.Value > 0) then
        return;
    end;

    if not Character:FindFirstChild("DoorMode") and (Character:FindFirstChild("Phoenix") or (HumanoidRootPart:FindFirstChild("MagnetEnableFlight") or (Character:FindFirstChild("GravityFlight") or (Character:FindFirstChild("FalconFlight") or (Character:FindFirstChild("Dragon") or Character:FindFirstChild("Flamingo")))))) then
        return;
    end;

    if Character.Energy.Value < u1 then
        return;
    end;

    u2 = true;
    game.ReplicatedStorage.Remotes.CommE:FireServer("DoubleJump", v9);
    game.ReplicatedStorage.PlayerDoubleJumped:Fire();
    Util.Anims:Get(Character, "DoubleJump"):Play();

    if v9 then
        local v14 = Humanoid;
        v14.JumpPower = v14.JumpPower + v8 * 125;
        Effect.new("RaceAwakenings.CyborgJump"):replicate({
            ID = 1,
            CFrame = HumanoidRootPart.CFrame,
            RootPart = HumanoidRootPart,
            Strong = v6 > 1
        });
        require(game.ReplicatedStorage.Global).lastCyborgJump = tick();
        require(game.ReplicatedStorage.Global).mobilityCooldown = tick();
    end;

    HumanoidRootPart.Velocity = Vector3.new(HumanoidRootPart.Velocity.X, Humanoid.JumpPower * 1.4, HumanoidRootPart.Velocity.Z);

    if v9 then
        local v15 = Humanoid;
        v15.JumpPower = v15.JumpPower - v8 * 125;
    end;
end;

UserInputService.InputBegan:Connect(function(p16, p17) -- Line: 133
    -- upvalues: UserInputService (copy), jumped (copy)
    if p17 and not UserInputService.GamepadEnabled then
        return;
    end;

    if p16.KeyCode == Enum.KeyCode.Space or p16.KeyCode == Enum.KeyCode.ButtonA then
        jumped();
    end;
end);
wait(1);
wait(0.5);
local v18 = UserInputService.TouchEnabled and PlayerGui:WaitForChild("TouchGui", 10);

if v18 then
    v18:WaitForChild("TouchControlFrame"):WaitForChild("JumpButton").MouseButton1Down:connect(jumped);
end;