-- Decompiled with Potassium's decompiler.

storage = game:GetService("ReplicatedStorage");
uis = game:GetService("UserInputService");
content = game:GetService("ContentProvider");
runService = game:GetService("RunService");
startergui = game:GetService("StarterGui");
players = game:GetService("Players");
tweenservice = game:GetService("TweenService");
debris = game:GetService("Debris");
player = players.LocalPlayer;
myname = player.Name;
inround = player:WaitForChild("inround");
music = workspace:WaitForChild("Music");
nextms = workspace:WaitForChild("nextms");
cammname = workspace:WaitForChild("WorkspaceVals"):WaitForChild("cammname");
isbonus = workspace:WaitForChild("WorkspaceVals"):WaitForChild("isbonus");
sendtows = storage:WaitForChild("sendtows");
minigamestuff = storage:WaitForChild("minigamestuff");

return function(p1) -- Line: 23
    local runService_RenderStepped = runService.RenderStepped;
    local _ = uis.GyroscopeEnabled;
    local Comms = p1:WaitForChild("Comms");
    Comms.OnClientEvent:connect(function(p2, p3, p4) -- Line: 32
        if p2 == player then
            return;
        end;

        if p3 == "Update" then
            if p4.Motor and p4.MV then
                p4.Motor.MaxVelocity = p4.MV;
            end;

            if p4.Sound and p4.Volume then
                p4.Sound.Volume = p4.Volume;
            end;
        end;
    end);
    p1:WaitForChild("FXFolder").ChildAdded:connect(function(p5) -- Line: 44
        if p5:WaitForChild("PE", 2) then
            wait(0.1);
            p5.PE.Enabled = false;
        end;
    end);

    if not inround.Value then
        inround.Changed:wait();
    end;

    if not p1.Parent then
        return;
    end;

    local player_Character = player.Character;
    local Humanoid = player_Character:WaitForChild("Humanoid");
    local v6 = Humanoid.RigType == Enum.HumanoidRigType.R15;
    local v7 = v6 and (Humanoid.HipHeight + Humanoid.BodyHeightScale.Value or 3) or 3;
    local v8 = p1:WaitForChild("Mowers"):WaitForChild(player.Name);
    local Motor = v8:WaitForChild("Spinner"):WaitForChild("Motor");
    local MaxVelocity = Motor.MaxVelocity;
    local Sound = v8:WaitForChild("Hitbox"):WaitForChild("Sound");
    local Volume = Sound.Volume;
    Sound.Volume = 0;
    local v9 = v6 and Humanoid:LoadAnimation(p1:WaitForChild("R15Animation")) or Humanoid:LoadAnimation(p1:WaitForChild("R6Animation"));
    v9:Play();
    Humanoid.AutoRotate = false;
    Humanoid:UnequipTools();
    delay(0, function() -- Line: 104
        player = game.Players.LocalPlayer;
        local string_split_ret = string.split(player.hidebackpack.Value, ",");
        string_split_ret[1] = "1";
        player.hidebackpack.Value = table.concat(string_split_ret, ",");
    end);
    local A = p1.A;
    local A_A = A.A_A;
    local v10 = A_A:Clone();
    v10.Name = "A_B";
    v10.Parent = player_Character:WaitForChild("HumanoidRootPart");
    local AlignOrientation = Instance.new("AlignOrientation");
    AlignOrientation.Name = "power";
    AlignOrientation.RigidityEnabled = true;
    AlignOrientation.ReactionTorqueEnabled = true;
    AlignOrientation.Parent = player_Character.HumanoidRootPart;
    AlignOrientation.Attachment0 = A_A;
    AlignOrientation.Attachment1 = v10;
    local BodyVelocity = Instance.new("BodyVelocity");
    BodyVelocity.Name = "power";
    BodyVelocity.MaxForce = Vector3.new(500000, 0, 500000);
    BodyVelocity.Velocity = Vector3.new();
    BodyVelocity.Parent = player_Character.HumanoidRootPart;
    local BodyPosition = Instance.new("BodyPosition");
    BodyPosition.Name = "power";
    BodyPosition.D = 250;
    BodyPosition.P = 25000;
    BodyPosition.MaxForce = Vector3.new(0, inf, 0);
    BodyPosition.Position = Vector3.new(0, A.Position.Y + v7, 0);
    BodyPosition.Parent = player_Character.HumanoidRootPart;
    local CFrame_new = CFrame.new;
    local _ = CFrame.Angles;
    A.CFrame = CFrame_new(A.Position, A.Position + Vector3.new(Humanoid.Torso.CFrame.lookVector.X, 0, Humanoid.Torso.CFrame.lookVector.Z));
    local CFrame2 = A.CFrame;
    local u11 = false;
    local u12 = false;
    local u13 = false;
    local u14 = false;
    local Vector3_new_ret = Vector3.new();
    local u15 = 1;
    local u16 = 1;
    uis.InputBegan:connect(function(p17, p18) -- Line: 149
        -- upvalues: u11 (ref), u15 (ref), u12 (ref), u13 (ref), u16 (ref), u14 (ref)
        if p17.KeyCode == Enum.KeyCode.A or (p17.KeyCode == Enum.KeyCode.DPadLeft or p17.KeyCode == Enum.KeyCode.Left) then
            u11 = true;
            u15 = -1;

            return;
        end;

        if p17.KeyCode == Enum.KeyCode.D or (p17.KeyCode == Enum.KeyCode.DPadRight or p17.KeyCode == Enum.KeyCode.Right) then
            u12 = true;
            u15 = 1;

            return;
        end;

        if p17.KeyCode ~= Enum.KeyCode.W and (p17.KeyCode ~= Enum.KeyCode.DPadUp and p17.KeyCode ~= Enum.KeyCode.Up) then
            if p17.KeyCode == Enum.KeyCode.S or (p17.KeyCode == Enum.KeyCode.DPadDown or p17.KeyCode == Enum.KeyCode.Down) then
                u14 = true;
                u16 = -1;
            end;

            return;
        end;

        u13 = true;
        u16 = 1;
    end);
    uis.InputEnded:connect(function(p19, p20) -- Line: 164
        -- upvalues: u11 (ref), u12 (ref), u13 (ref), u14 (ref)
        if p19.KeyCode == Enum.KeyCode.A or (p19.KeyCode == Enum.KeyCode.DPadLeft or p19.KeyCode == Enum.KeyCode.Left) then
            u11 = false;

            return;
        end;

        if p19.KeyCode == Enum.KeyCode.D or (p19.KeyCode == Enum.KeyCode.DPadRight or p19.KeyCode == Enum.KeyCode.Right) then
            u12 = false;

            return;
        end;

        if p19.KeyCode == Enum.KeyCode.W or (p19.KeyCode == Enum.KeyCode.DPadUp or p19.KeyCode == Enum.KeyCode.Up) then
            u13 = false;

            return;
        end;

        if p19.KeyCode == Enum.KeyCode.S or (p19.KeyCode == Enum.KeyCode.DPadDown or p19.KeyCode == Enum.KeyCode.Down) then
            u14 = false;
        end;
    end);
    uis.InputChanged:connect(function(p21, p22) -- Line: 175
        -- upvalues: u11 (ref), u15 (ref), u12 (ref), u14 (ref), u16 (ref), u13 (ref)
        if p21.KeyCode == Enum.KeyCode.Thumbstick1 then
            if p21.Position.X <= -0.5 then
                u11 = true;
                u15 = -1;
            elseif p21.Position.X >= 0.5 then
                u12 = true;
                u15 = 1;
            else
                u11 = false;
                u12 = false;
            end;

            if p21.Position.Y <= -0.5 then
                u14 = true;
                u16 = -1;

                return;
            end;

            if p21.Position.Y >= 0.5 then
                u13 = true;
                u16 = 1;

                return;
            end;

            u14 = false;
            u13 = false;
        end;
    end);
    local _ = math.abs;
    local math_clamp = math.clamp;
    local running = p1:WaitForChild("running");
    local v23 = 0;
    local v24 = 1;
    local v25 = 0;
    local v26 = {
        MV = 0,
        Volume = 0,
        Motor = Motor,
        Sound = Sound
    };

    while inround.Value and running.Parent do
        local v27;

        if running.Value then
            v27 = Humanoid.MoveDirection or Vector3_new_ret;
        else
            v27 = Vector3_new_ret;
        end;

        v25 = math_clamp(v25 + (v27.magnitude > 0 and 1 or -1) * 0.05 * v24, 0, 1);

        if v27.magnitude > 0 then
            A.CFrame = A.CFrame:lerp(CFrame_new(CFrame2.p, CFrame2.p + v27 + A.CFrame.lookVector), v24 * 0.1);
        end;

        BodyVelocity.Velocity = A.CFrame.lookVector * v25 * 7.5;
        Sound.Volume = Volume * v25;
        Motor.MaxVelocity = MaxVelocity * v25;
        v9:AdjustSpeed(v25 * 2.333);
        local v28 = tick();

        if v28 - v23 >= 0.06666666666666667 and (Motor.MaxVelocity ~= v26.MV and Sound.Volume ~= v26.Volume) then
            v26.MV = Motor.MaxVelocity;
            v26.Volume = Sound.Volume;
            Comms:FireServer("Update", v26);
        else
            v28 = v23;
        end;

        v24 = runService_RenderStepped:wait() / 0.016666666666666666;
        v23 = v28;
    end;

    v9:Stop();
    v10:Destroy();
    AlignOrientation:Destroy();
    BodyVelocity:Destroy();
    BodyPosition:Destroy();
    Humanoid.AutoRotate = true;
    player = game.Players.LocalPlayer;
    local string_split_ret = string.split(player.hidebackpack.Value, ",");
    string_split_ret[1] = "0";
    player.hidebackpack.Value = table.concat(string_split_ret, ",");
end;