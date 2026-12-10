-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local u2 = false;
local u3 = false;

function ExitFrogCave()
    -- upvalues: Client (copy), LocalPlayer (copy)
    print("exit frog cave");
    Client.TeleportingClient.Teleport("FrogWhirlpoolCF", 1, {
        CoverType = "Forest"
    });
    task.wait(1.2);
    Client.Sound.Play("Splash", {
        Volume = 0.6,
        Replicate = true,
        Duplicate = true,
        ReplicationProperties = {
            Volume = 0.5,
            Instance = LocalPlayer.Character.Head
        }
    });
    Client.Events.FrogCaveTeleportDone:FireServer();
end;

v1.ExitFrogCave = ExitFrogCave;

function RunWhirlpoolTeleportAnim()
    -- upvalues: Client (copy), LocalPlayer (copy), u3 (ref)
    Client.Sound.Play("Whirlpool", {
        Volume = 0.6,
        Replicate = true,
        Duplicate = true,
        ReplicationProperties = {
            Volume = 0.5,
            Instance = LocalPlayer.Character.Head
        }
    });
    task.spawn(function() -- Line: 70
        -- upvalues: Client (ref), u3 (ref)
        local FieldOfView = workspace.CurrentCamera.FieldOfView;
        local v5 = Client.TweenModule.new(function(p4) -- Line: 72
            -- upvalues: u3 (ref), FieldOfView (copy)
            if not u3 then
                return true;
            end;

            workspace.CurrentCamera.FieldOfView = FieldOfView + p4 * 50;
        end, 1, "Quad", "Out");
        v5:BindToComplete(function() -- Line: 78
            -- upvalues: FieldOfView (copy)
            workspace.CurrentCamera.FieldOfView = FieldOfView;
        end);
        v5:Play();
    end);
    task.spawn(function() -- Line: 86
        -- upvalues: u3 (ref), Client (ref), LocalPlayer (ref)
        local v6 = 0;

        while u3 do
            local task_wait_ret = task.wait();
            v6 = v6 + task_wait_ret;

            if not u3 then
                break;
            end;

            workspace.CurrentCamera.CFrame = workspace.CurrentCamera.CFrame * CFrame.Angles(math.rad(200 * task_wait_ret), math.rad(-300 * task_wait_ret), 0);
        end;

        Client.Sound.Play("EnteredFrogCave", {
            Volume = 0.6,
            Replicate = true,
            Duplicate = true,
            ReplicationProperties = {
                Volume = 0.5,
                Instance = LocalPlayer.Character.Head
            }
        });
    end);
end;

function ConnectTouchZone(p7)
    -- upvalues: u2 (ref), u3 (ref), Client (copy), LocalPlayer (copy)
    local function teleport() -- Line: 151
        -- upvalues: u2 (ref), u3 (ref), Client (ref), LocalPlayer (ref)
        if u2 then
            return;
        end;

        u2 = true;
        task.delay(2, function() -- Line: 156
            -- upvalues: u2 (ref)
            u2 = false;
        end);
        u3 = true;
        RunWhirlpoolTeleportAnim();
        Client.TeleportingClient.Teleport("FrogCaveCF", 1.44, {
            CoverType = "Frog Cave",
            FadeDelay = 0.25,
            FadeDuration = 1
        });
        task.spawn(function() -- Line: 169
            -- upvalues: u3 (ref), LocalPlayer (ref), Client (ref)
            task.wait(1.44);
            u3 = false;
            workspace.CurrentCamera.CFrame = LocalPlayer.Character:GetPivot() * CFrame.new(0.5235987755982988, 0, 0) * CFrame.new(0, 0, 10);
            Client.Events.FrogCaveTeleportDone:FireServer();
        end);
    end;

    p7.Parent = workspace.Particles;

    for _, child in pairs(p7:GetChildren()) do
        child.Touched:Connect(function(p8) -- Line: 182
            -- upvalues: LocalPlayer (ref), teleport (copy)
            if not LocalPlayer.Character then
                return;
            end;

            if p8 and p8 == LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                teleport();
            end;
        end);
    end;
end;

function WhirlpoolAdded(u9)
    local Whirlpool = u9:WaitForChild("Whirlpool"):WaitForChild("Whirlpool");
    local Pivot = Whirlpool:GetPivot();
    local TouchZone = u9:WaitForChild("Whirlpool"):WaitForChild("TouchZone");
    ConnectTouchZone(TouchZone);
    task.spawn(function() -- Line: 201
        -- upvalues: u9 (copy)
        u9:WaitForChild("Whirlpool"):WaitForChild("Whirlpool"):WaitForChild("SoundMesh"):WaitForChild("Sound"):Play();
    end);
    task.spawn(function() -- Line: 206
        -- upvalues: Pivot (copy), Whirlpool (copy)
        local v10 = 0;

        while true do
            v10 = v10 + task.wait();
            Whirlpool:PivotTo(Pivot * CFrame.Angles(0, math.rad(v10 * -400), 0));
        end;
    end);
end;

function v1.Init() -- Line: 217
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("FrogWhirlpool", WhirlpoolAdded);
end;

return v1;