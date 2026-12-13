-- Collection Contention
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

return function(u1) -- Line: 23
    local Easing = require(game.ReplicatedStorage.Easing);
    local TweenInfo_new_ret = TweenInfo.new(7.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
    local TweenInfo_new_ret2 = TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
    local TweenInfo_new_ret3 = TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
    local TweenInfo_new_ret4 = TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
    local TweenInfo_new_ret5 = TweenInfo.new(4.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
    local TweenInfo_new_ret6 = TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
    local TweenInfo_new_ret7 = TweenInfo.new(1.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
    local TweenInfo_new_ret8 = TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
    local uis_GamepadEnabled = uis.GamepadEnabled;
    local u2 = uis.AccelerometerEnabled or uis.TouchEnabled and not uis.KeyboardEnabled;
    local runService_RenderStepped = runService.RenderStepped;
    local Vector3_new = Vector3.new;
    local math_min = math.min;
    local math_max = math.max;
    local math_floor = math.floor;
    local math_cos = math.cos;
    local math_clamp = math.clamp;
    local math_random = math.random;
    local CFrame_new = CFrame.new;
    local CFrame_Angles = CFrame.Angles;
    local math_rad = math.rad;
    local _ = math.abs;

    local function inOutSine(p3, p4, p5, p6) -- Line: 51
        -- upvalues: math_cos (copy)
        return -p5 / 2 * (math_cos(3.141592653589793 * p3 / p6) - 1) + p4;
    end;

    local u7 = nil;
    local u8 = nil;
    local u9 = nil;
    local u10 = nil;
    local u11 = false;
    local u12 = 0;

    local function Shake(p13) -- Line: 59
        -- upvalues: u10 (ref), u8 (ref), u12 (ref), math_max (copy), u11 (ref), math_random (copy), Vector3_new (ref), runService_RenderStepped (copy)
        u10 = u10 or u8.CameraOffset;
        u12 = math_max(u12, p13);

        if not u11 then
            u11 = true;
            local v14 = math_random(20, 30) / 1000;
            local v15 = 1;

            while u12 > 0 do
                u12 = math_max(0, u12 - v14 * v15);
                u8.CameraOffset = u10 + Vector3_new(math_random() * u12, math_random() * u12, math_random() * u12);
                v15 = runService_RenderStepped:Wait() / 0.016666666666666666;
            end;

            u11 = false;
        end;
    end;

    u1:WaitForChild("CameraShake").OnClientEvent:connect(Shake);
    local isbonus_Value = isbonus.Value;
    local Area = u1:WaitForChild("Area");
    local Communicator = u1:WaitForChild("Communicator");
    local Drops = u1:WaitForChild("Drops");
    local CFrame_Angles_ret = CFrame.Angles(0, 3.12413936106985, 0);
    Drops.ChildAdded:Connect(function(u16) -- Line: 82
        -- upvalues: isbonus_Value (copy), TweenInfo_new_ret8 (copy), TweenInfo_new_ret7 (copy), CFrame_Angles_ret (copy), math_min (copy), math_floor (copy), runService_RenderStepped (copy), Vector3_new (ref), CFrame_Angles (copy), math_random (copy), math_rad (copy), u1 (copy), Area (copy), CFrame_new (copy), math_clamp (copy), math_cos (copy), math_max (copy), u7 (ref), u8 (ref), Communicator (copy), Easing (copy)
        if u16.Name ~= "Drop" then
            if u16.Name == "DroppingE" then
                local CFrame2 = u16.CFrame;
                local Value = u16:WaitForChild("origin").Value;
                local Value2 = u16:WaitForChild("d").Value;
                local Value3 = u16:WaitForChild("peak").Value;
                local Value4 = u16:WaitForChild("m").Value;
                local Value5 = u16:WaitForChild("dropped").Value;
                local v17 = CFrame2:Lerp(Value, 0.5) + Vector3_new(0, Value3, 0);
                local v18 = CFrame_Angles(math_rad((math_random(15, 15))), math_rad((math_random(0, 359))), (math_rad((math_random(15, 15)))));
                u16.Transparency = 0;
                local v19 = 0;
                local v20 = 0;

                while v19 < 1 and u16.Parent do
                    v19 = math_min(1, v19 + v20 / Value2);
                    local v21 = Value:lerp(v17, v19);
                    local v22 = v17:lerp(CFrame2, v19);
                    local v23 = v21:lerp(v22, v19);
                    u16.CFrame = v23:lerp(v22:lerp(v23, v19), v19) * v18;

                    if Value5 then
                        u16.Mesh.Scale = Value4.Scale * v19 * 1.3;
                    else
                        u16.Mesh.Scale = Value4.Scale * 1.3;
                    end;

                    v20 = runService_RenderStepped:Wait();
                end;

                if not u16.Parent then
                    return;
                end;

                u16.Name = "Drop";
                delay(math.random() * 0.1, function() -- Line: 149
                    -- upvalues: u16 (copy)
                    u16:WaitForChild("appear").Pitch = 2 + (math.random() - 0.5) * 0.2;
                    u16.appear.RollOffMaxDistance = 500;
                    u16:WaitForChild("appear"):Play();
                end);
                u16:WaitForChild("A_PE"):WaitForChild("Sparks"):Emit(10);
                u16:WaitForChild("A_PE"):WaitForChild("Aura").Enabled = true;
                coroutine.wrap(function() -- Line: 156
                    -- upvalues: u16 (copy), isbonus_Value (ref), TweenInfo_new_ret8 (ref), TweenInfo_new_ret7 (ref), CFrame_Angles_ret (ref)
                    while u16.Parent do
                        tweenservice:Create(u16, isbonus_Value and TweenInfo_new_ret8 or TweenInfo_new_ret7, {
                            CFrame = u16.CFrame * CFrame_Angles_ret
                        }):Play();
                        wait(0.7);
                    end;
                end)();
                wait(isbonus_Value and 4 or 5.5);
                local v24 = 0;
                local v25 = 0;

                while v24 < 1 and u16.Name == "Drop" do
                    v24 = math_min(1, v24 + v25 / 2);
                    local v26 = math_floor(v24 * 20) % 2;

                    if v26 == 0 then
                        u16.Transparency = 0;
                    elseif v26 == 1 then
                        u16.Transparency = 1;
                    end;

                    v25 = runService_RenderStepped:Wait();
                end;

                u16.Transparency = 1;

                if u16.Parent then
                    u16:WaitForChild("A_PE"):WaitForChild("Aura").Enabled = false;

                    return;
                end;
            else
                if u16.Name == "Dropping" then
                    delay(math.random() * 0.1, function() -- Line: 188
                        -- upvalues: u16 (copy)
                        u16:WaitForChild("appear").Pitch = 2 + (math.random() - 0.5) * 0.2;
                        u16.appear.RollOffMaxDistance = 500;
                        u16:WaitForChild("appear"):Play();
                    end);
                    u16:WaitForChild("A_PE"):WaitForChild("Sparks"):Emit(10);
                    u16:GetPropertyChangedSignal("Name"):Wait();
                    u16:WaitForChild("A_PE"):WaitForChild("Aura").Enabled = true;
                    coroutine.wrap(function() -- Line: 196
                        -- upvalues: u16 (copy), isbonus_Value (ref), TweenInfo_new_ret8 (ref), TweenInfo_new_ret7 (ref), CFrame_Angles_ret (ref)
                        while u16.Parent do
                            tweenservice:Create(u16, isbonus_Value and TweenInfo_new_ret8 or TweenInfo_new_ret7, {
                                CFrame = u16.CFrame * CFrame_Angles_ret
                            }):Play();
                            wait(0.7);
                        end;
                    end)();
                    wait(isbonus_Value and 4 or 5.5);
                    local v27 = 0;
                    local v28 = 0;

                    while v27 < 1 and u16.Name == "Drop" do
                        v27 = math_min(1, v27 + v28 / 2);
                        local v29 = math_floor(v27 * 20) % 2;

                        if v29 == 0 then
                            u16.Transparency = 0;
                        elseif v29 == 1 then
                            u16.Transparency = 1;
                        end;

                        v28 = runService_RenderStepped:Wait();
                    end;

                    u16.Transparency = 1;
                    u16:WaitForChild("A_PE"):WaitForChild("Aura").Enabled = false;

                    return;
                end;

                if u16.Name == "FlameShot" then
                    local firereadyaye = u16:WaitForChild("firereadyaye");
                    local target = u16:WaitForChild("target");
                    local FIREsmol = u16:WaitForChild("FIREsmol");
                    local FIRE = u16:WaitForChild("FIRE");
                    local Boom = u16:WaitForChild("Boom");
                    local shockwave = u16:WaitForChild("shockwave");
                    local CFrame2 = u16.CFrame;
                    local CFrame_new_ret = CFrame.new(target.Value);
                    local v30 = 0;
                    local v31 = 0;

                    while v30 < 1 do
                        v30 = math_min(1, v30 + v31 / 0.2);
                        u16.CFrame = CFrame2:Lerp(CFrame_new_ret, v30);
                        v31 = runService_RenderStepped:Wait();
                    end;

                    local Sound = Instance.new("Sound");
                    Sound.RollOffMaxDistance = 300;
                    Sound.Pitch = 1.5 + (math.random() - 0.5) * 0.2;
                    Sound.Volume = 0.4;
                    Sound.SoundId = "rbxassetid://1098158115";
                    Sound.Parent = u16;
                    Sound:Play();
                    local Sound2 = Instance.new("Sound");
                    Sound2.RollOffMaxDistance = 300;
                    Sound2.Pitch = 1 + (math.random() - 0.5) * 0.2;
                    Sound2.Volume = 0.3;
                    Sound2.SoundId = "rbxassetid://533636230";
                    Sound2.Parent = u16;
                    Sound2:Play();
                    u16.Anchored = true;
                    FIREsmol.Enabled = false;
                    Boom.Enabled = true;
                    task.delay(0.3, function() -- Line: 263
                        -- upvalues: Boom (copy), u16 (copy)
                        Boom.Enabled = false;
                        debris:AddItem(u16, 10);
                    end);
                    firereadyaye.Name = "KillEnabled";
                    local PointLight = Instance.new("PointLight");
                    PointLight.Color = Color3.new(0.5, 0, 1);
                    PointLight.Parent = firereadyaye;
                    local Attachment = Instance.new("Attachment", firereadyaye);
                    local u32 = FIRE:Clone();
                    u32.Enabled = true;
                    u32.Parent = Attachment;
                    local v33 = shockwave:Clone();
                    v33.Parent = Attachment;
                    v33:Emit(30);
                    task.delay(isbonus_Value and 3 or 5, function() -- Line: 282
                        -- upvalues: firereadyaye (copy), u32 (copy), PointLight (copy)
                        firereadyaye.Name = "a";
                        u32.Enabled = false;
                        PointLight.Enabled = false;
                        debris:AddItem(firereadyaye, 1);
                    end);

                    return;
                end;

                if u16.Name == "Ghoul" then
                    local HumanoidRootPart = u16:WaitForChild("HumanoidRootPart");
                    local LookVector = HumanoidRootPart.CFrame.LookVector;
                    local v34 = 0;
                    local v35;

                    if isbonus_Value then
                        v35 = 50;
                    else
                        v35 = 30;
                    end;

                    repeat
                        HumanoidRootPart.CFrame = HumanoidRootPart.CFrame + LookVector * v35 * v34;
                        v34 = runService_RenderStepped:Wait();
                    until not u16.Parent;
                else
                    if u16.Name == "gift" then
                        if u1.mapn.Value == "Halloween" then
                            local Part = u16:WaitForChild("Part");
                            local CFrame2 = Part.CFrame;
                            local Value = u16:WaitForChild("origin").Value;
                            local Value2 = u16:WaitForChild("d").Value;
                            local v36 = CFrame2:Lerp(Value, 0.5) + Vector3_new(0, 90, 0);
                            Part.Transparency = 0;
                            local v37 = 0;
                            local v38 = 0;

                            while v37 < 1 do
                                v37 = math_min(1, v37 + v38 / Value2);
                                local v39 = Value:lerp(v36, v37);
                                local v40 = v36:lerp(CFrame2, v37);
                                local v41 = v39:lerp(v40, v37);
                                local v42 = v41:lerp(v40:lerp(v41, v37), v37);
                                u16.PrimaryPart.CFrame = v42;
                                v38 = runService_RenderStepped:Wait();
                            end;

                            u16.Name = "Gift";
                            Part.A_PE.Appear:Emit(25);
                            Part.A_PE.Aura.Enabled = true;
                            Part.Sparks.Enabled = true;

                            return;
                        end;

                        local box = u16:WaitForChild("box");
                        local lid = u16:WaitForChild("lid");
                        local CFrame2 = box.CFrame;
                        local Value = u16:WaitForChild("origin").Value;
                        local Value2 = u16:WaitForChild("d").Value;
                        local v43 = CFrame2:Lerp(Value, 0.5) + Vector3_new(0, 90, 0);
                        box.Transparency = 0;
                        lid.Transparency = 0;
                        local v44 = 0;
                        local v45 = 0;

                        while v44 < 1 do
                            v44 = math_min(1, v44 + v45 / Value2);
                            local v46 = Value:lerp(v43, v44);
                            local v47 = v43:lerp(CFrame2, v44);
                            local v48 = v46:lerp(v47, v44);
                            local v49 = v48:lerp(v47:lerp(v48, v44), v44);
                            u16.PrimaryPart.CFrame = v49;
                            v45 = runService_RenderStepped:Wait();
                        end;

                        u16.Name = "Gift";
                        box.A_PE.Appear:Emit(25);
                        box.A_PE.Aura.Enabled = true;
                        box.Sparks.Enabled = true;

                        return;
                    end;

                    if u16.Name == "LifeEgg" then
                        local Mesh = u16:WaitForChild("Mesh");
                        local Attachment = u16:WaitForChild("Attachment");
                        local NumberValue = Instance.new("NumberValue");
                        NumberValue.Name = "sc";
                        NumberValue.Value = 7.1;
                        NumberValue.Parent = u16;
                        local _ = Mesh.Y;
                        local _ = Mesh.XZ;
                        local NumberValue2 = Instance.new("NumberValue");
                        NumberValue2.Name = "yd";
                        NumberValue2.Value = NumberValue.Value - Mesh.Scale.Y;
                        NumberValue2.Parent = u16;
                        local NumberValue3 = Instance.new("NumberValue");
                        NumberValue3.Name = "xzd";
                        NumberValue3.Value = NumberValue.Value - Mesh.Scale.X;
                        NumberValue3.Parent = u16;
                        local CFrameValue = Instance.new("CFrameValue");
                        CFrameValue.Name = "oCF";
                        CFrameValue.Value = u16.CFrame;
                        CFrameValue.Parent = u16;
                        local CFrameValue2 = Instance.new("CFrameValue");
                        CFrameValue2.Name = "oA";
                        CFrameValue2.Value = Attachment.CFrame;
                        CFrameValue2.Parent = u16;
                        local Vector3Value = Instance.new("Vector3Value");
                        Vector3Value.Name = "oSc";
                        Vector3Value.Value = Mesh.Scale;
                        Vector3Value.Parent = u16;
                        local NumberValue4 = Instance.new("NumberValue");
                        NumberValue4.Name = "n";
                        NumberValue4.Value = 9;
                        NumberValue4.Parent = u16;
                        local Sparks = u16:WaitForChild("Sparks");
                        local TweenInfo_new_ret9 = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.InOut);
                        Attachment.Position = Vector3.new();
                        u16.CFrame = u16.CFrame * CFrame.Angles(0, 1.5707963267948966, 0) - Vector3.new(0, 1.9, 0);
                        Mesh.Scale = Vector3.new();
                        tweenservice:Create(Mesh, TweenInfo_new_ret9, {
                            Scale = Vector3Value.Value
                        }):Play();
                        tweenservice:Create(u16, TweenInfo_new_ret9, {
                            CFrame = CFrameValue.Value
                        }):Play();
                        tweenservice:Create(Attachment, TweenInfo_new_ret9, {
                            CFrame = CFrameValue2.Value
                        }):Play();
                        wait(0.5);
                        Sparks.Enabled = true;
                        Attachment:WaitForChild("Aura").Enabled = true;
                        wait(0.1);
                        u16.Name = "LifeEggE";

                        return;
                    end;

                    if u16.Name == "MeteorE" then
                        u16:WaitForChild("Cast").Pitch = isbonus_Value and 0.2415 or 0.21466665;
                        u16.Cast.RollOffMaxDistance = 500;
                        u16.Cast:Play();
                        local Part = Instance.new("Part");
                        Part.Name = "Warn";
                        Part.Transparency = 1;
                        Part.Size = Vector3.new(40, 1.01, 40);
                        Part.CanCollide = false;
                        Part.Anchored = true;
                        Part.Color = Color3.new(1, 0, 0);
                        Instance.new("CylinderMesh", Part);
                        local u50 = u1.Shadow:Clone();
                        local I2 = u50.SurfaceGui.I2;
                        u50.CFrame = CFrame.new((Vector3.new(u16.Position.X, Area.Position.Y + Area.Size.Y / 2, u16.Position.Z)));
                        u50.Parent = u16;
                        local u51 = CFrame_new(u16.Position) * CFrame_Angles(0, math_rad((math_random(0, 360))), 0.17453292519943295);
                        u16.CFrame = u51 * CFrame_new(0, 600, 0);
                        coroutine.wrap(function() -- Line: 417
                            -- upvalues: isbonus_Value (ref), u16 (copy), math_min (ref), u51 (copy), math_clamp (ref), math_cos (ref), I2 (copy), math_max (ref), runService_RenderStepped (ref), u50 (copy)
                            local v52 = isbonus_Value and 4 or 4.5;
                            local CFrame2 = u16.CFrame;
                            local v53 = 0;
                            local v54 = 0;
                            local v55 = 0;
                            local v56 = 2;

                            while v53 < 1 do
                                v53 = math_min(1, v53 + v55 / v52);
                                u16.CFrame = CFrame2:Lerp(u51, v53 * v53);
                                v54 = v54 + v56 * v55;
                                local v57 = math_clamp(v54 % 2, 0, 2);

                                if v57 > 1 then
                                    v57 = 1 - (v57 - 1) or v57;
                                end;

                                local v58 = -0.5 * (math_cos(3.141592653589793 * v57 / 1) - 1) + 0;
                                I2.ImageTransparency = math_max(1 - v53 * 10, 0.7 - v58 * 0.7);
                                v56 = v53 * 18 * v53 + 2;
                                v55 = runService_RenderStepped:Wait();
                            end;

                            u50:Destroy();
                        end)();
                        task.wait(isbonus_Value and 4 or 4.5);

                        if not u16.Parent then
                            return;
                        end;

                        Part:Destroy();
                        u16.Transparency = 1;
                        u16.Boom.Fire.Enabled = false;
                        u16.Boom.Smoke.Enabled = false;
                        u16.Boom.fx.Enabled = false;

                        if u1.running.Value then
                            local Explosion = Instance.new("Explosion");
                            Explosion.BlastRadius = Explosion.BlastRadius * 4.5;
                            Explosion.BlastPressure = 0;
                            Explosion.Position = u16.Position;
                            Explosion.Hit:connect(function(p59) -- Line: 452
                                -- upvalues: u7 (ref), u8 (ref), Communicator (ref), u16 (copy)
                                if not (u7 and u8) then
                                    return;
                                end;

                                if p59.Parent == u7 and (u8.Health > 0 and p59.Name == "HumanoidRootPart") then
                                    Communicator:FireServer(u16);
                                end;
                            end);
                            Explosion.Parent = workspace;
                            u16.Explosion.RollOffMaxDistance = 500;
                            u16.Explosion:Play();

                            return;
                        end;
                    else
                        if u16.Name == "bun1" then
                            local outSine = Easing.outSine;
                            local Position = u1.Map.Boundaries.Ceil.Position;
                            local v60 = CFrame_new(0, 0, -30);
                            local Hare = u16:WaitForChild("Hare");
                            local Value = u16:WaitForChild("timestamp").Value;
                            u16:WaitForChild("original");
                            local os_time_ret = os.time();
                            task.wait(1 * (1 - (os_time_ret - Value)));
                            local bun2 = u16.Parent:WaitForChild("bun2");
                            local Hare2 = bun2:WaitForChild("Hare");
                            bun2:WaitForChild("original");
                            local Animator = u16:WaitForChild("AnimationController"):WaitForChild("Animator");
                            local Animator2 = bun2:WaitForChild("AnimationController"):WaitForChild("Animator");
                            local u61 = Animator:LoadAnimation(Animator:WaitForChild("yump"));
                            local v62 = Animator:LoadAnimation(Animator:WaitForChild("idle"));
                            local u63 = Animator2:LoadAnimation(Animator2:WaitForChild("yump"));
                            local v64 = Animator2:LoadAnimation(Animator2:WaitForChild("idle"));
                            local v66 = u61.KeyframeReached:Connect(function(p65) -- Line: 484
                                -- upvalues: u61 (copy)
                                if p65 == "peak" then
                                    u61:AdjustSpeed(0.001);

                                    return;
                                end;

                                if p65 == "End" then
                                    u61:Stop();
                                end;
                            end);
                            v62:Play(nil, nil, 0.4);
                            local v68 = u63.KeyframeReached:Connect(function(p67) -- Line: 492
                                -- upvalues: u63 (copy)
                                if p67 == "peak" then
                                    u63:AdjustSpeed(0.001);

                                    return;
                                end;

                                if p67 == "End" then
                                    u63:Stop();
                                end;
                            end);
                            v64:Play(nil, nil, 0.4);
                            local v69 = 0;

                            while u1.running.Value do
                                v69 = v69 + 1;
                                local Random_new_ret = Random.new(Value + v69);

                                if ((Hare.CFrame * v60).Position - Position).Magnitude > 85 then
                                    local v70 = CFrame_Angles(0, math_rad((Random_new_ret:NextInteger(1, 2) % 2 * 2 - 1) * Random_new_ret:NextInteger(7.5, 75)), 0);
                                    Hare.CFrame = CFrame_new(Hare.Position, Vector3_new(Area.Position.X, u16.original.Value.Y, Area.Position.Z)) * v70;
                                    Hare2.CFrame = CFrame_new(Hare2.Position, Vector3_new(Area.Position.X, bun2.original.Value.Y, Area.Position.Z)) * v70;
                                end;

                                local v71 = CFrame_Angles(0, v69 == 1 and (math_rad((Random_new_ret:NextInteger(1, 2) % 2 * 2 - 1) * Random_new_ret:NextInteger(10, 20)) or 0) or 0, 0);
                                Hare.CFrame = Hare.CFrame * v71;
                                Hare2.CFrame = Hare2.CFrame * v71;
                                local CFrame2 = Hare.CFrame;
                                local v72 = CFrame2 * v60;
                                local CFrame3 = Hare2.CFrame;
                                local v73 = CFrame3 * v60;
                                u61:Play(0, nil, 2);
                                Hare.bunJump.Pitch = 1 + (math_random() - 0.5) * 0.1;
                                Hare.bunJump.RollOffMaxDistance = 500;
                                Hare.bunJump:Play();
                                Hare.CanCollide = true;
                                u63:Play(0, nil, 2);
                                Hare2.bunJump.Pitch = 1 + (math_random() - 0.5) * 0.1;
                                Hare2.bunJump.RollOffMaxDistance = 500;
                                Hare2.bunJump:Play();
                                Hare2.CanCollide = true;
                                local v74 = isbonus_Value and 0.75 or 0.9;
                                local v75 = 0;
                                local v76 = 0;

                                while v75 < 1 do
                                    v75 = math_min(1, v75 + v76 / v74);
                                    local v77 = math_clamp(v75 * 2 % 2, 0, 2);

                                    if v77 > 1 then
                                        v77 = 1 - (v77 - 1) or v77;
                                    end;

                                    local v78 = Vector3_new(0, outSine(v77, 0, 1, 1) * 39, 0);
                                    Hare.CFrame = CFrame2:Lerp(v72, v75) + v78;
                                    Hare2.CFrame = CFrame3:Lerp(v73, v75) + v78;

                                    if v75 >= 0.95 then
                                        u61:Stop();
                                        u63:Stop();
                                    end;

                                    v76 = runService_RenderStepped:Wait();
                                end;

                                if not Hare.Parent then
                                    return;
                                end;

                                Hare.tip.Boom2:Emit(1);
                                Hare.tip.Steam:Emit(18);
                                Hare.bunLand.Pitch = 1 + (math_random() - 0.5) * 0.1;
                                Hare.bunLand.RollOffMaxDistance = 500;
                                Hare.bunLand:Play();
                                task.delay(0.08333333333333333, function() -- Line: 550
                                    -- upvalues: Hare (copy)
                                    Hare.CanCollide = true;
                                end);
                                task.spawn(function() -- Line: 553
                                    -- upvalues: u1 (ref), CFrame_new (ref), Hare (copy), CFrame_Angles (ref), Vector3_new (ref)
                                    local v79 = u1.sw:Clone();
                                    v79.Transparency = 0.667;
                                    v79.Size = v79.Size;
                                    v79.CFrame = CFrame_new(Hare.tip.WorldPosition + Vector3.new(0, v79.Size.Y / 2, 0));
                                    v79.Parent = u1;
                                    tweenservice:Create(v79, TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
                                        Transparency = 1,
                                        CFrame = v79.CFrame * CFrame_Angles(0, 0.7853981633974483, 0) + Vector3_new(0, v79.Size.Y * 6 / 2, 0),
                                        Size = v79.Size * 7
                                    }):Play();
                                    debris:AddItem(v79, 1);
                                end);
                                coroutine.wrap(function(p80) -- Line: 562
                                    -- upvalues: u8 (ref), Hare (copy), Vector3_new (ref), Communicator (ref)
                                    if u8 and (u8.Health > 0 and u8.RootPart) then
                                        local v81 = u8.RootPart.Position - Hare.Position;

                                        if v81.Magnitude < p80 then
                                            local u82 = Vector3_new(v81.X, 0, v81.Z);
                                            task.spawn(function() -- Line: 567
                                                -- upvalues: u8 (ref), u82 (ref)
                                                for i = 1, 5 do
                                                    u8.RootPart.Velocity = u82.Unit * 15;
                                                    task.wait(0.016666666666666666);
                                                    local _ = i;
                                                end;
                                            end);
                                            Communicator:FireServer(Hare);
                                        end;
                                    end;
                                end)(15);
                                Hare2.tip.Boom2:Emit(1);
                                Hare2.tip.Steam:Emit(18);
                                Hare2.bunLand.Pitch = 1 + (math.random() - 0.5) * 0.1;
                                Hare2.bunLand.RollOffMaxDistance = 500;
                                Hare2.bunLand:Play();
                                task.delay(0.08333333333333333, function() -- Line: 582
                                    -- upvalues: Hare2 (copy)
                                    Hare2.CanCollide = true;
                                end);
                                task.spawn(function() -- Line: 585
                                    -- upvalues: u1 (ref), Hare2 (copy), CFrame_Angles (ref), Vector3_new (ref)
                                    local v83 = u1.sw:Clone();
                                    v83.Transparency = 0.667;
                                    v83.Size = v83.Size;
                                    v83.CFrame = CFrame.new(Hare2.tip.WorldPosition + Vector3.new(0, v83.Size.Y / 2, 0));
                                    v83.Parent = workspace;
                                    tweenservice:Create(v83, TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
                                        Transparency = 1,
                                        CFrame = v83.CFrame * CFrame_Angles(0, 0.7853981633974483, 0) + Vector3_new(0, v83.Size.Y * 6 / 2, 0),
                                        Size = v83.Size * 7
                                    }):Play();
                                    debris:AddItem(v83, 1);
                                end);
                                coroutine.wrap(function(p84) -- Line: 594
                                    -- upvalues: u8 (ref), Hare2 (copy), Vector3_new (ref), Communicator (ref)
                                    if u8 and (u8.Health > 0 and u8.RootPart) then
                                        local v85 = u8.RootPart.Position - Hare2.Position;

                                        if v85.Magnitude < p84 then
                                            local u86 = Vector3_new(v85.X, 0, v85.Z);
                                            task.spawn(function() -- Line: 599
                                                -- upvalues: u8 (ref), u86 (ref)
                                                for i = 1, 5 do
                                                    u8.RootPart.Velocity = u86.Unit * 15;
                                                    task.wait(0.016666666666666666);
                                                    local _ = i;
                                                end;
                                            end);
                                            Communicator:FireServer(Hare2);
                                        end;
                                    end;
                                end)(15);
                                task.wait(isbonus_Value and 0.4 or 0.6);
                            end;

                            v66:Disconnect();
                            v68:Disconnect();

                            return;
                        end;

                        if u16.Name == "SkullBombE" then
                            local Handle = u16:WaitForChild("Handle");
                            local CFrame2 = Handle.CFrame;
                            local Part = Instance.new("Part");
                            Part.Name = "Warn";
                            Part.Transparency = 1;
                            Part.Size = Vector3.new(40, 1.01, 40);
                            Part.CanCollide = false;
                            Part.Anchored = true;
                            Part.Color = Color3.new(1, 0, 0);
                            Instance.new("CylinderMesh", Part);
                            local u87 = u1.Shadow:Clone();
                            local I2 = u87.SurfaceGui.I2;
                            u87.CFrame = CFrame.new((Vector3.new(CFrame2.Position.X, Area.Position.Y + Area.Size.Y / 2, CFrame2.Position.Z)));
                            u87.Parent = Handle;
                            local math_random_ret = math.random(1, 5);
                            Handle["Cry" .. math_random_ret].RollOffMaxDistance = 500;
                            Handle["Cry" .. math_random_ret]:Play();
                            local Value = u16:WaitForChild("d").Value;
                            coroutine.wrap(function() -- Line: 708
                                -- upvalues: Value (copy), math_min (ref), math_clamp (ref), math_cos (ref), I2 (copy), math_max (ref), runService_RenderStepped (ref), u87 (copy)
                                local v88 = 0;
                                local v89 = 0;
                                local v90 = 2;
                                local v91 = 0;

                                while v88 < 1 do
                                    v88 = math_min(1, v88 + v89 / Value);
                                    v91 = v91 + v90 * v89;
                                    local v92 = math_clamp(v91 % 2, 0, 2);

                                    if v92 > 1 then
                                        v92 = 1 - (v92 - 1) or v92;
                                    end;

                                    local v93 = -0.5 * (math_cos(3.141592653589793 * v92 / 1) - 1) + 0;
                                    I2.ImageTransparency = math_max(1 - v88 * 10, 0.7 - v93 * 0.7);
                                    v90 = v88 * 18 * v88 + 2;
                                    v89 = runService_RenderStepped:Wait();
                                end;

                                u87:Destroy();
                            end)();
                            local Value2 = u16:WaitForChild("origin").Value;
                            local v94 = CFrame2:Lerp(Value2, 0.5) + Vector3_new(0, 90, 0);
                            local v95 = 0;
                            local v96 = 0;

                            while v95 < 1 do
                                v95 = math_min(1, v95 + v96 / Value);
                                local v97 = Value2:lerp(v94, v95);
                                local v98 = v94:lerp(CFrame2, v95);
                                local v99 = v97:lerp(v98, v95);
                                local v100 = v99:lerp(v98:lerp(v99, v95), v95);
                                u16.PrimaryPart.CFrame = CFrame_new(v100.Position, v100.Position + (u16.PrimaryPart.Position - v100.Position).Unit);
                                v96 = runService_RenderStepped:Wait();
                            end;

                            Handle["Cry" .. math_random_ret]:Stop();
                            Part:Destroy();
                            Handle.Transparency = 1;
                            u16.Top.Transparency = 1;
                            u16.Bottom.Transparency = 1;

                            for _, v in next, Handle.Attachment:GetChildren() do
                                v.Enabled = false;
                            end;

                            if u1.running.Value then
                                local Explosion = Instance.new("Explosion");
                                Explosion.BlastRadius = Explosion.BlastRadius * 4.5;
                                Explosion.BlastPressure = 0;
                                Explosion.Position = Handle.Position;
                                Explosion.Hit:connect(function(p101) -- Line: 758
                                    -- upvalues: u7 (ref), u8 (ref), Communicator (ref), u16 (copy)
                                    if not (u7 and u8) then
                                        return;
                                    end;

                                    if p101.Parent == u7 and (u8.Health > 0 and p101.Name == "HumanoidRootPart") then
                                        Communicator:FireServer(u16);
                                    end;
                                end);
                                Explosion.Parent = workspace;
                                Handle.Sound.RollOffMaxDistance = 500;
                                Handle.Sound:Play();

                                return;
                            end;
                        elseif u16.Name == "BombE" then
                            local Handle = u16:WaitForChild("Handle");
                            local CFrame2 = Handle.CFrame;
                            local Value = u16:WaitForChild("origin").Value;
                            local Value2 = u16:WaitForChild("d").Value;
                            local v102 = CFrame2:Lerp(Value, 0.5) + Vector3_new(0, 90, 0);
                            Handle.Transparency = 0;
                            local v103 = 0;
                            local v104 = 0;

                            while v103 < 1 do
                                v103 = math_min(1, v103 + v104 / Value2);
                                local v105 = Value:lerp(v102, v103);
                                local v106 = v102:lerp(CFrame2, v103);
                                local v107 = v105:lerp(v106, v103);
                                local v108 = v107:lerp(v106:lerp(v107, v103), v103);
                                u16.PrimaryPart.CFrame = v108;
                                v104 = runService_RenderStepped:Wait();
                            end;

                            local Part = Instance.new("Part");
                            Part.Name = "Warn";
                            Part.Transparency = 1;
                            Part.Size = Vector3.new(40, 1.01, 40);
                            Part.CanCollide = false;
                            Part.Anchored = true;
                            Part.Color = Color3.new(1, 0, 0);
                            Instance.new("CylinderMesh", Part);
                            local u109 = u1.Shadow:Clone();
                            local I2 = u109.SurfaceGui.I2;
                            u109.CFrame = CFrame.new((Vector3.new(Handle.Position.X, Area.Position.Y + Area.Size.Y / 2, Handle.Position.Z)));
                            u109.Parent = Handle;
                            coroutine.wrap(function() -- Line: 806
                                -- upvalues: isbonus_Value (ref), math_min (ref), math_clamp (ref), math_cos (ref), I2 (copy), math_max (ref), runService_RenderStepped (ref), u109 (copy)
                                local v110 = 0;
                                local v111 = 0;
                                local v112 = 0;
                                local v113 = 2;
                                local v114;

                                if isbonus_Value then
                                    v114 = 4;
                                else
                                    v114 = 4.5;
                                end;

                                while v111 < 1 do
                                    v111 = math_min(1, v111 + v110 / v114);
                                    v112 = v112 + v113 * v110;
                                    local v115 = math_clamp(v112 % 2, 0, 2);

                                    if v115 > 1 then
                                        v115 = 1 - (v115 - 1) or v115;
                                    end;

                                    local v116 = -0.5 * (math_cos(3.141592653589793 * v115 / 1) - 1) + 0;
                                    I2.ImageTransparency = math_max(1 - v111 * 10, 0.7 - v116 * 0.7);
                                    v113 = v111 * 18 * v111 + 2;
                                    v110 = runService_RenderStepped:Wait();
                                end;

                                u109:Destroy();
                            end)();
                            wait(isbonus_Value and 4 or 4.5);
                            Part:Destroy();
                            Handle.Transparency = 1;
                            u16.Fuse.Flame.Enabled = false;
                            u16.Fuse.Sparks.Enabled = false;

                            if u1.running.Value then
                                local Explosion = Instance.new("Explosion");
                                Explosion.BlastRadius = Explosion.BlastRadius * 4.5;
                                Explosion.BlastPressure = 0;
                                Explosion.Position = Handle.Position;
                                Explosion.Hit:connect(function(p117) -- Line: 835
                                    -- upvalues: u7 (ref), u8 (ref), Communicator (ref), u16 (copy)
                                    if not (u7 and u8) then
                                        return;
                                    end;

                                    if p117.Parent == u7 and (u8.Health > 0 and p117.Name == "HumanoidRootPart") then
                                        Communicator:FireServer(u16);
                                    end;
                                end);
                                Explosion.Parent = workspace;
                                Handle.Sound.RollOffMaxDistance = 500;
                                Handle.Sound:Play();

                                return;
                            end;
                        elseif u16.Name == "Bomb" then
                            local Handle = u16:WaitForChild("Handle");
                            local Part = Instance.new("Part");
                            Part.Name = "Warn";
                            Part.Transparency = 1;
                            Part.Size = Vector3.new(40, 1.01, 40);
                            Part.CanCollide = false;
                            Part.Anchored = true;
                            Part.Color = Color3.new(1, 0, 0);
                            Instance.new("CylinderMesh", Part);
                            local u118 = u1.Shadow:Clone();
                            local I2 = u118.SurfaceGui.I2;
                            u118.CFrame = CFrame.new((Vector3.new(Handle.Position.X, Area.Position.Y + Area.Size.Y / 2, Handle.Position.Z)));
                            u118.Parent = Handle;
                            coroutine.wrap(function() -- Line: 866
                                -- upvalues: isbonus_Value (ref), math_min (ref), math_clamp (ref), math_cos (ref), I2 (copy), math_max (ref), runService_RenderStepped (ref), u118 (copy)
                                local v119 = 0;
                                local v120 = 0;
                                local v121 = 0;
                                local v122 = 2;
                                local v123;

                                if isbonus_Value then
                                    v123 = 4;
                                else
                                    v123 = 4.5;
                                end;

                                while v120 < 1 do
                                    v120 = math_min(1, v120 + v119 / v123);
                                    v121 = v121 + v122 * v119;
                                    local v124 = math_clamp(v121 % 2, 0, 2);

                                    if v124 > 1 then
                                        v124 = 1 - (v124 - 1) or v124;
                                    end;

                                    local v125 = -0.5 * (math_cos(3.141592653589793 * v124 / 1) - 1) + 0;
                                    I2.ImageTransparency = math_max(1 - v120 * 10, 0.7 - v125 * 0.7);
                                    v122 = v120 * 18 * v120 + 2;
                                    v119 = runService_RenderStepped:Wait();
                                end;

                                u118:Destroy();
                            end)();
                            wait(isbonus_Value and 4 or 4.5);
                            Part:Destroy();
                            Handle.Transparency = 1;
                            u16.Fuse.Flame.Enabled = false;
                            u16.Fuse.Sparks.Enabled = false;

                            if u1.running.Value then
                                local Explosion = Instance.new("Explosion");
                                Explosion.BlastRadius = Explosion.BlastRadius * 4.5;
                                Explosion.BlastPressure = 0;
                                Explosion.Position = Handle.Position;
                                Explosion.Hit:connect(function(p126) -- Line: 895
                                    -- upvalues: u7 (ref), u8 (ref), Communicator (ref), u16 (copy)
                                    if not (u7 and u8) then
                                        return;
                                    end;

                                    if p126.Parent == u7 and (u8.Health > 0 and p126.Name == "HumanoidRootPart") then
                                        Communicator:FireServer(u16);
                                    end;
                                end);
                                Explosion.Parent = workspace;
                                Handle.Sound.RollOffMaxDistance = 500;
                                Handle.Sound:Play();
                            end;
                        end;
                    end;
                end;
            end;

            return;
        end;

        u16:WaitForChild("appear").Pitch = 2 + (math.random() - 0.5) * 0.1;
        u16.appear.RollOffMaxDistance = 500;
        u16:WaitForChild("appear"):Play();
        u16:WaitForChild("A_PE"):WaitForChild("Appear"):Emit(10);
        u16:WaitForChild("A_PE"):WaitForChild("Aura").Enabled = true;
        coroutine.wrap(function() -- Line: 89
            -- upvalues: u16 (copy), isbonus_Value (ref), TweenInfo_new_ret8 (ref), TweenInfo_new_ret7 (ref), CFrame_Angles_ret (ref)
            while u16.Parent do
                tweenservice:Create(u16, isbonus_Value and TweenInfo_new_ret8 or TweenInfo_new_ret7, {
                    CFrame = u16.CFrame * CFrame_Angles_ret
                }):Play();
                wait(0.7);
            end;
        end)();
        wait(isbonus_Value and 4 or 5.5);
        local v127 = 0;
        local v128 = 0;

        while v127 < 1 and u16.Name == "Drop" do
            v127 = math_min(1, v127 + v128 / 2);
            local v129 = math_floor(v127 * 20) % 2;

            if v129 == 0 then
                u16.Transparency = 0;
            elseif v129 == 1 then
                u16.Transparency = 1;
            end;

            v128 = runService_RenderStepped:Wait();
        end;

        u16.Transparency = 1;
        u16:WaitForChild("A_PE"):WaitForChild("Aura").Enabled = false;
    end);
    spawn(function() -- Line: 909
        -- upvalues: u1 (copy)
        content:PreloadAsync({ u1 });
    end);
    local Meshes = u1:WaitForChild("Meshes");
    local u130 = {};

    local function getImageFromMesh(p131) -- Line: 915
        -- upvalues: u130 (copy), Meshes (copy)
        if u130[p131] then
            return u130[p131];
        end;

        for _, v in next, Meshes:GetChildren() do
            if v.Mesh.TextureId == p131 then
                u130[p131] = v.Decal.Texture;

                return v.Decal.Texture;
            end;
        end;
    end;

    local u132 = nil;
    local power = u1:WaitForChild("power");
    local Stuff = u1:WaitForChild("Stuff");
    local TweenInfo_new_ret9 = TweenInfo.new(0.2, Enum.EasingStyle.Sine);
    local TweenInfo_new_ret10 = TweenInfo.new(0.25, Enum.EasingStyle.Linear);
    local u133 = nil;
    local u134 = nil;
    local u135 = nil;
    local u136 = nil;
    local u137 = 0;
    Communicator.OnClientEvent:connect(function(p138, u139) -- Line: 935
        -- upvalues: u137 (ref), u136 (ref), u135 (ref), getImageFromMesh (copy), math_random (copy), math_min (copy), runService_RenderStepped (copy), TweenInfo_new_ret9 (copy), TweenInfo_new_ret10 (copy), u132 (ref), u1 (copy), Vector3_new (ref), isbonus_Value (copy), power (copy), TweenInfo_new_ret4 (copy), TweenInfo_new_ret3 (copy), TweenInfo_new_ret2 (copy), TweenInfo_new_ret (copy), Area (copy), TweenInfo_new_ret8 (copy), TweenInfo_new_ret7 (copy), TweenInfo_new_ret6 (copy), TweenInfo_new_ret5 (copy), u7 (ref), u8 (ref), u9 (ref), math_floor (copy), Stuff (copy)
        if p138 == "Update" then
            local v140 = u139.n - u137;
            u137 = u139.n;

            if u139.cf then
                local ImageLabel = u136.Count.ImageLabel;
                local v141 = ImageLabel.AbsolutePosition + ImageLabel.AbsoluteSize / 2;
                local v142 = workspace.CurrentCamera:WorldToScreenPoint(u139.cf.Position);
                local Vector2_new_ret = Vector2.new(v142.X, v142.Y);
                local UDim2_new_ret = UDim2.new(0, Vector2_new_ret.X, 0, Vector2_new_ret.Y);
                local UDim2_new_ret2 = UDim2.new(0, v141.X, 0, v141.Y);
                local v143 = u135.image:Clone();
                v143.Visible = true;
                v143.Position = UDim2_new_ret;
                v143.Image = getImageFromMesh(u139.m.TextureId);
                v143.Rotation = math_random() * 360;
                v143.Parent = u135;
                local v144 = (v141 - Vector2_new_ret).Magnitude / (u135.AbsoluteSize.Y * 1.45);
                local v145 = 0;
                local v146 = 0;

                while v145 < 1 do
                    v145 = math_min(1, v145 + v146 / v144);
                    v143.Position = UDim2_new_ret:Lerp(UDim2_new_ret2, v145);
                    v143.Rotation = v143.Rotation + v146 * 360;
                    v146 = runService_RenderStepped:Wait();
                end;

                local v147 = u135.Sound:Clone();
                v147.Name = "snd";
                v147.Pitch = 1.45 + math_random() * 0.1;
                v147.Parent = u135;
                v147.RollOffMaxDistance = 500;
                v147:Play();
                debris:AddItem(v147, 1);
                ImageLabel.Size = UDim2.new(0.875, 0, 0.875, 0);
                tweenservice:Create(ImageLabel, TweenInfo_new_ret9, {
                    Size = UDim2.new(0.8, 0, 0.8, 0)
                }):Play();
                local v148 = ImageLabel:Clone();
                v148.Name = "arimg";
                v148.ZIndex = 0;
                v148.ImageTransparency = 0.6;
                v148.Parent = ImageLabel.Parent;
                tweenservice:Create(v148, TweenInfo_new_ret10, {
                    ImageTransparency = 1,
                    Size = UDim2.new(1.1, 0, 1.1, 0)
                }):Play();
                debris:AddItem(v148, 0.5);
                v143:Destroy();
            end;

            u132.Text = tonumber(u132.Text) + v140;

            return;
        end;

        if p138 == "giftOpen" and u139.gift then
            if u1.mapn.Value == "Halloween" then
                local Part = u139.gift.Part;
                Part.Sparks.Enabled = false;
                Part.A_PE.Aura.Enabled = false;
                Part.A_PE.fx:Emit(40);
                Part.A_PE.FX:Emit(30);
                Part.Attachment.Bubble:Emit(1);
                tweenservice:Create(Part, TweenInfo.new(0.9, Enum.EasingStyle.Linear), {
                    Transparency = 1,
                    Size = Vector3_new(),
                    CFrame = Part.CFrame - Vector3_new(0, Part.Size.Y / 2, 0)
                }):Play();
                Part.open.Pitch = Part.open.Pitch + (math_random() - 0.5) * 0.1;
                Part.open.RollOffMaxDistance = 500;
                Part.open:Play();
                Part.Right.Pitch = Part.open.Pitch + (math_random() - 0.5) * 0.1;
                Part.Right.RollOffMaxDistance = 500;
                Part.Right:Play();

                return;
            end;

            local box = u139.gift.box;
            local lid = u139.gift.lid;
            box.Sparks.Enabled = false;
            box.A_PE.Aura.Enabled = false;
            box.A_PE.fx:Emit(40);
            box.A_PE.FX:Emit(30);
            box.Attachment.Bubble:Emit(1);
            lid.Anchored = true;
            lid.Weld.Part1 = nil;
            tweenservice:Create(box, TweenInfo.new(0.9, Enum.EasingStyle.Linear), {
                Transparency = 1,
                Size = Vector3_new(),
                CFrame = box.CFrame - Vector3_new(0, box.Size.Y / 2, 0)
            }):Play();
            tweenservice:Create(lid, TweenInfo.new(0.9, Enum.EasingStyle.Linear), {
                Transparency = 1,
                Size = Vector3_new(),
                CFrame = lid.CFrame + Vector3_new(0, 75, 0)
            }):Play();
            box.open.Pitch = box.open.Pitch + (math_random() - 0.5) * 0.1;
            box.open.RollOffMaxDistance = 500;
            box.open:Play();
            box.Right.Pitch = box.open.Pitch + (math_random() - 0.5) * 0.1;
            box.Right.RollOffMaxDistance = 500;
            box.Right:Play();

            return;
        end;

        if p138 ~= "treeGrow" or not u139.egg then
            if p138 ~= "dropItem" or not u139.object then
                if p138 == "dropBomb" and u139.object then
                    local Handle = u139.object:WaitForChild("Handle");
                    tweenservice:Create(Handle, isbonus_Value and TweenInfo_new_ret2 or TweenInfo_new_ret, {
                        CFrame = Handle.CFrame + Vector3.new(0, -u139.height, 0)
                    }):Play();
                    local Part = Instance.new("Part");
                    Part.Name = "Warn";
                    Part.Transparency = 1;
                    Part.Size = Vector3.new(19, 1.01, 19);
                    Part.CanCollide = false;
                    Part.Anchored = true;
                    Part.Color = Color3.new(1, 0, 0);
                    Instance.new("CylinderMesh", Part);
                    local v149 = u1.Shadow:Clone();
                    local I1 = v149.SurfaceGui.I1;
                    local I2 = v149.SurfaceGui.I2;
                    v149.CFrame = CFrame.new((Vector3.new(Handle.Position.X, Area.Position.Y, Handle.Position.Z)));
                    Part.CFrame = v149.CFrame;
                    v149.Parent = Handle;
                    Part.Parent = Handle;
                    tweenservice:Create(I1, isbonus_Value and TweenInfo_new_ret6 or TweenInfo_new_ret5, {
                        ImageTransparency = 0
                    }):Play();
                    tweenservice:Create(I2, isbonus_Value and TweenInfo_new_ret6 or TweenInfo_new_ret5, {
                        ImageTransparency = 0
                    }):Play();
                    delay(2, function() -- Line: 1088
                        -- upvalues: Part (copy), isbonus_Value (ref), TweenInfo_new_ret6 (ref), TweenInfo_new_ret5 (ref)
                        tweenservice:Create(Part, isbonus_Value and TweenInfo_new_ret6 or TweenInfo_new_ret5, {
                            Transparency = 0.8
                        }):Play();
                    end);
                    wait(isbonus_Value and 6 or 7.5);
                    v149:Destroy();
                    Part:Destroy();
                    Handle.Transparency = 1;
                    u139.object.Fuse.Flame.Enabled = false;
                    u139.object.Fuse.Sparks.Enabled = false;

                    if u1.running.Value then
                        local Explosion = Instance.new("Explosion");
                        Explosion.BlastRadius = Explosion.BlastRadius * 2;
                        Explosion.BlastPressure = 0;
                        Explosion.Position = Handle.Position;
                        Explosion.Hit:connect(function(p150) -- Line: 1100
                            -- upvalues: u7 (ref), u8 (ref), u9 (ref), Explosion (copy)
                            if not (u7 and u8) then
                                return;
                            end;

                            if p150.Parent == u7 and u8.Health > 0 then
                                u7:BreakJoints();
                                game:GetService("RunService").Stepped:wait();
                                u9.Hitbox.Velocity = (u9.Hitbox.Position - Explosion.Position).unit * 100;

                                for _, v in next, u7:GetChildren() do
                                    if v:IsA("BasePart") then
                                        v.Velocity = (v.Position - Explosion.Position).unit * 100;
                                    end;
                                end;
                            end;
                        end);
                        Explosion.Parent = workspace;
                        Handle.Sound.RollOffMaxDistance = 500;
                        Handle.Sound:Play();

                        return;
                    end;
                else
                    if p138 == "updateToys" then
                        local u151 = u1.mapn.Value == "Easter" and 15 or 10;
                        spawn(function() -- Line: 1119
                            -- upvalues: u139 (copy), u151 (copy), math_floor (ref), math_min (ref)
                            local Toys = u139.ref:FindFirstChild("Toys");

                            if Toys then
                                local v152 = u139.collector == player and 0 or 0.8;
                                local v153 = u139.points > 5 and math_min(u151, (math_floor(5 + (u139.points - 5) / 3))) or math_min(u151, u139.points);

                                for i = 1, v153 do
                                    Toys["t" .. i].Transparency = v152;
                                    local _ = i;
                                end;

                                if v153 < u151 then
                                    for i = v153, u151 do
                                        Toys["t" .. i].Transparency = 1;
                                        local _ = i;
                                    end;
                                end;
                            end;
                        end);

                        return;
                    end;

                    if p138 == "collectItem" and u139.object then
                        local u154 = u1.mapn.Value == "Easter" and 15 or 10;
                        spawn(function() -- Line: 1136
                            -- upvalues: u139 (copy), u154 (copy), math_floor (ref), math_min (ref)
                            local Toys = u139.ref:FindFirstChild("Toys");

                            if Toys then
                                local v155 = u139.collector == player and 0 or 0.8;
                                local v156 = u139.points > 5 and math_min(u154, (math_floor(5 + (u139.points - 5) / 3))) or math_min(u154, u139.points);

                                for i = 1, v156 do
                                    Toys["t" .. i].Transparency = v155;
                                    local _ = i;
                                end;

                                if v156 < u154 then
                                    for i = v156, u154 do
                                        Toys["t" .. i].Transparency = 1;
                                        local _ = i;
                                    end;
                                end;
                            end;
                        end);
                        local object = u139.object;

                        if u139.collector == player then
                            local v157 = object.Sound:clone();
                            v157.Pitch = v157.Pitch + (math.random() - 0.5) * 0.1;
                            v157.Parent = object;
                            v157.RollOffMaxDistance = 500;
                            v157:Play();
                        end;

                        object.Transparency = 1;
                        object.A_PE.Aura.Enabled = false;

                        if object.A_PE:FindFirstChild("Trail") then
                            object.A_PE.Trail.Enabled = false;
                        end;

                        object.A_PE.Sparks.Enabled = true;
                        wait(0.1);
                        object.A_PE.Sparks.Enabled = false;
                        wait(1.5);
                        object:Destroy();

                        return;
                    end;

                    if p138 == "Dash" and (u139.h and u139.h.RootPart) then
                        local v158 = Stuff.woosh:Clone();
                        v158.Volume = 0.15;
                        v158.Pitch = v158.Pitch + (math.random() - 0.5) * 0.2;
                        v158.RollOffMaxDistance = 500;
                        v158.Parent = u139.h.RootPart;
                        v158:Play();
                        debris:AddItem(v158, 2);

                        for _, v in next, u139.c:GetChildren() do
                            if v:IsA("BasePart") then
                                local u159 = Stuff.Steam:Clone();
                                u159.Acceleration = -u139.dir * 2;
                                u159.Enabled = true;
                                u159.Parent = v;
                                delay(0.25, function() -- Line: 1184
                                    -- upvalues: u159 (copy)
                                    u159.Enabled = false;
                                end);
                                debris:AddItem(u159, 2);
                            end;
                        end;

                        local u160 = Stuff.Trail:Clone();
                        local Attachment = Instance.new("Attachment", u139.h.RootPart);
                        Attachment.Position = Vector3.new(0, 1.5, 0);
                        local Attachment2 = Instance.new("Attachment", u139.h.RootPart);
                        Attachment2.Position = Vector3.new(0, -1.5, 0);
                        u160.Attachment0 = Attachment;
                        u160.Attachment1 = Attachment2;
                        u160.Enabled = true;
                        u160.Parent = u139.h.RootPart;
                        delay(0.5, function() -- Line: 1199
                            -- upvalues: u160 (copy)
                            u160.Enabled = false;
                            debris:AddItem(u160, 1);
                        end);
                        local v161 = Stuff.FXPart:Clone();
                        local Slice = v161.Attachment.Slice;
                        v161.CFrame = CFrame.new(u139.h.RootPart.Position, u139.h.RootPart.Position + u139.dir);
                        v161.Parent = u1;
                        Slice:Emit(1);
                        debris:AddItem(v161, 1);
                        local v162 = 0;
                        local v163 = 0;

                        while v162 < 1 do
                            v162 = math_min(1, v162 + v163 / 0.6);
                            u160.Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.0274, 1),
                                NumberSequenceKeypoint.new(0.0275, v162 * 0.5 * v162 + 0.5),
                                NumberSequenceKeypoint.new(0.975, 1),
                                NumberSequenceKeypoint.new(1, 1)
                            });
                            v163 = runService_RenderStepped:Wait();
                        end;
                    end;
                end;

                return;
            end;

            local object = u139.object;
            tweenservice:Create(object, power.Value == "speed" and (isbonus_Value and TweenInfo_new_ret4 or TweenInfo_new_ret3) or (isbonus_Value and TweenInfo_new_ret2 or TweenInfo_new_ret), {
                CFrame = object.CFrame + Vector3.new(0, -u139.height, 0)
            }):Play();
            local v164 = u1.Shadow:Clone();
            local I1 = v164.SurfaceGui.I1;
            local I2 = v164.SurfaceGui.I2;
            v164.CFrame = CFrame.new((Vector3.new(object.Position.X, Area.Position.Y, object.Position.Z)));
            v164.Parent = object;
            tweenservice:Create(I1, power.Value == "speed" and (isbonus_Value and TweenInfo_new_ret8 or TweenInfo_new_ret7) or (isbonus_Value and TweenInfo_new_ret6 or TweenInfo_new_ret5), {
                ImageTransparency = 0
            }):Play();
            tweenservice:Create(I2, power.Value == "speed" and (isbonus_Value and TweenInfo_new_ret8 or TweenInfo_new_ret7) or (isbonus_Value and TweenInfo_new_ret6 or TweenInfo_new_ret5), {
                ImageTransparency = 0
            }):Play();

            return;
        end;

        local egg = u139.egg;
        local Sparks = egg.Sparks;
        local Attachment = egg.Attachment;
        local A_PE = egg.A_PE;
        local Mesh = egg.Mesh;
        local v165 = tweenservice:Create(Mesh, TweenInfo.new(1.5, Enum.EasingStyle.Bounce, Enum.EasingDirection.InOut, -1, true), {
            VertexColor = Vector3_new(3, 4, 7)
        });
        v165:Play();
        local Y = Mesh.Y;
        local XZ = Mesh.XZ;
        local Value = egg.oSc.Value;
        local Value2 = egg.oCF.Value;
        local Value3 = egg.oA.Value;
        local Value4 = egg.n.Value;
        local Value5 = egg.yd.Value;
        local Value6 = egg.xzd.Value;
        Sparks.Enabled = false;
        A_PE.fx:Emit(40);
        A_PE.FX:Emit(30);
        Attachment.Bubble:Emit(1);
        local Cast = egg.Cast;
        Cast.Pitch = Cast.Pitch + (math_random() - 0.5) * 0.1;
        egg.Cast.RollOffMaxDistance = 500;
        egg.Cast:Play();
        local Right = egg.Right;
        Right.Pitch = Right.Pitch + (math_random() - 0.5) * 0.1;
        egg.Right.RollOffMaxDistance = 500;
        egg.Right:Play();
        runService:BindToRenderStep("eggtreescaletracking", Enum.RenderPriority.First.Value, function() -- Line: 1040
            -- upvalues: Mesh (copy), Value (copy), XZ (copy), Value6 (copy), Y (copy), Value5 (copy)
            Mesh.Scale = Value + Vector3.new(XZ.Value * Value6, Y.Value * Value5, XZ.Value * Value6);
        end);
        tweenservice:Create(Y, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.InOut), {
            Value = 1
        }):Play();
        tweenservice:Create(XZ, TweenInfo.new(0.6, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut), {
            Value = 1
        }):Play();
        tweenservice:Create(egg, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.InOut), {
            CFrame = Value2 * CFrame.new(0, Value4, 0) * CFrame.Angles(0, 3.141592653589793, 0)
        }):Play();
        tweenservice:Create(Attachment, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.InOut), {
            CFrame = Value3 * CFrame.Angles(0, 3.141592653589793, 0) - Vector3.new(0, Value4, 0)
        }):Play();
        wait(isbonus_Value and 5 or 4);
        Attachment.Aura.Enabled = false;
        tweenservice:Create(Y, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            Value = 0
        }):Play();
        tweenservice:Create(XZ, TweenInfo.new(0.4, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
            Value = 0
        }):Play();
        tweenservice:Create(egg, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            CFrame = Value2
        }):Play();
        tweenservice:Create(Attachment, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            CFrame = Value3
        }):Play();
        wait(0.4);
        egg.Transparency = 1;
        wait(0.6);
        runService:UnbindFromRenderStep("eggtreescaletracking");
        v165:Cancel();
    end);
    local u166 = nil;
    local runService_RenderStepped2 = runService.RenderStepped;
    power:GetPropertyChangedSignal("Value"):connect(function() -- Line: 1223
        -- upvalues: power (copy), u1 (copy), isbonus_Value (copy), u8 (ref), Vector3_new (ref), u9 (ref), u166 (ref), runService_RenderStepped2 (copy), u7 (ref)
        if power.Value ~= "ice" then
            if power.Value ~= "speed" then
                if power.Value == "bombs" then
                    if not inround.Value then
                        return;
                    end;

                    spawn(function() -- Line: 1355
                        -- upvalues: u1 (ref)
                        local v167 = u1.Popup:Clone();
                        v167.Top.Text = "Bomb Round!";
                        v167.Stroke.Text = "Bomb Round!";
                        v167.Top.TextColor3 = Color3.new(1, 0, 0);
                        v167.Parent = player.PlayerGui;
                        local TweenInfo_new_ret11 = TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true);
                        tweenservice:Create(v167.Top, TweenInfo_new_ret11, {
                            TextColor3 = Color3.new(1, 0.5, 0.5)
                        }):Play();
                        wait(5);
                        v167:Destroy();
                    end);
                end;

                return;
            end;

            if not inround.Value then
                return;
            end;

            repeat
                wait(0.1);
            until u8;

            local u168 = u1.PowerFX.FireFoot:Clone();
            local u169 = u1.PowerFX.FireFoot:Clone();

            if u8.RigType == Enum.HumanoidRigType.R6 then
                u168.Position = Vector3.new(0, -0.45, 0);
                u169.Position = Vector3.new(0, -0.45, 0);
                u168.Parent = u7["Left Leg"];
                u169.Parent = u7["Right Leg"];
            else
                u168.Parent = u7.LeftFoot;
                u169.Parent = u7.RightFoot;
            end;

            u166.AncestryChanged:connect(function() -- Line: 1349
                -- upvalues: u168 (copy), u169 (copy)
                u168:Destroy();
                u169:Destroy();
            end);

            return;
        end;

        spawn(function() -- Line: 1225
            -- upvalues: u1 (ref)
            if not inround.Value then
                return;
            end;

            local v170 = u1.Popup:Clone();
            v170.Top.Text = "Ice Round!";
            v170.Stroke.Text = "Ice Round!";
            v170.Top.TextColor3 = Color3.new(0.6235294117647059, 0.6784313725490196, 0.7529411764705882);
            v170.Parent = player.PlayerGui;
            local TweenInfo_new_ret11 = TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true);
            tweenservice:Create(v170.Top, TweenInfo_new_ret11, {
                TextColor3 = Color3.new(1, 1, 1)
            }):Play();
            wait(5);
            v170:Destroy();
        end);
        spawn(function() -- Line: 1237
            -- upvalues: u1 (ref)
            local v171 = u1.Area:Clone();
            v171.Name = "Glow";
            v171.Material = Enum.Material.Neon;
            v171.Color = Color3.new(1, 1, 1);
            v171.Parent = u1;

            for _, v in next, u1.IceRinkFX:GetChildren() do
                v.PE1.Enabled = true;
            end;

            delay(0.1, function() -- Line: 1246
                -- upvalues: u1 (ref)
                for _, v in next, u1.IceRinkFX:GetChildren() do
                    v.PE1.Enabled = false;
                end;
            end);
            local math_min2 = math.min;
            local v172 = 0;

            while v172 < 1 do
                v171.Transparency = v172;
                v172 = math_min2(1, v172 + wait(0.016666666666666666) / 0.016666666666666666 * 0.05);
            end;

            v171:Destroy();
        end);

        if not inround.Value then
            return;
        end;

        spd = isbonus_Value and 23 or 19;
        xd = u8.MoveDirection.X < 0 and -1 or (u8.MoveDirection.X > 0 and 1 or 0);
        x = xd;
        yd = u8.MoveDirection.Z < 0 and -1 or (u8.MoveDirection.Z > 0 and 1 or 0);
        y = yd;
        bv = Instance.new("BodyVelocity");
        bv.Name = "power";
        bv.MaxForce = Vector3.new(inf, 0, inf);
        bv.Velocity = Vector3.new();
        bv.Parent = u8.Torso;
        Vector3_new = Vector3.new;
        offset = CFrame.Angles(0, 1.5707963267948966, 0);
        lastbump = 0;
        u9.Hitbox.Touched:connect(function(p173) -- Line: 1278
            -- upvalues: u9 (ref), Vector3_new (ref), u1 (ref)
            if not p173.Parent then
                return;
            end;

            if (u9.Hitbox.Position - p173.Position).magnitude > 14 then
                return;
            end;

            local v174 = tick();

            if p173.Parent.Name ~= "Boundaries" then
                if p173.Parent.Name == "Gift" and v174 - lastbump > 0.05 then
                    lastbump = v174;
                    local v175 = (Vector3_new(p173.Position.X, 0, p173.Position.Z) - Vector3_new(u9.Hitbox.Position.X, 0, u9.Hitbox.Position.Z)).unit * (bv.Velocity.magnitude / spd + 0.35);
                    u1.Bump:FireServer(p173.Parent, v175, v174);
                    x = -v175.X;
                    y = -v175.Z;
                end;

                return;
            end;

            local v176 = (p173.CFrame * offset).lookVector / 3;
            x = v176.X;
            y = v176.Z;
        end);
        u1.Bump.OnClientEvent:connect(function(p177, p178) -- Line: 1295
            local v179 = tick();

            if v179 - p178 > 1 or v179 - lastbump > 0.05 then
                return;
            end;

            lastbump = v179;
            x = p177.X;
            y = p177.Z;
        end);
        u8:GetPropertyChangedSignal("MoveDirection"):connect(function() -- Line: 1303
            -- upvalues: u8 (ref)
            xd = u8.MoveDirection.X < 0 and -1 or (u8.MoveDirection.X > 0 and 1 or 0);
            yd = u8.MoveDirection.Z < 0 and -1 or (u8.MoveDirection.Z > 0 and 1 or 0);
        end);
        local math_min2 = math.min;
        local math_max2 = math.max;
        local v180 = 1;

        while true do
            if not u166.Parent then
                bv:Destroy();

                return;
            end;

            local v181 = (isbonus_Value and 0.008 or 0.012) * v180;
            local v182;

            if x == 0 or xd ~= 0 then
                v182 = x == 0 and xd == 0 and 0 or xd;
            elseif x > 0 then
                v182 = -1;
            elseif x < 0 then
                v182 = 1;
            else
                v182 = x == 0 and xd == 0 and 0 or xd;
            end;

            local v183;

            if y == 0 or yd ~= 0 then
                v183 = y == 0 and yd == 0 and 0 or yd;
            elseif y > 0 then
                v183 = -1;
            elseif y < 0 then
                v183 = 1;
            else
                v183 = y == 0 and yd == 0 and 0 or yd;
            end;

            x = xd == 0 and (v182 ~= 0 and x < 0) and math_min2(0, x + v181) or (xd == 0 and (v182 ~= 0 and x > 0) and math_max2(0, x - v181) or v182 == -1 and math_max2(-1, x - v181) or (v182 == 1 and math_min2(1, x + v181) or x));
            y = yd == 0 and (v183 ~= 0 and y < 0) and math_min2(0, y + v181) or (yd == 0 and (v183 ~= 0 and y > 0) and math_max2(0, y - v181) or v183 == -1 and math_max2(-1, y - v181) or (v183 == 1 and math_min2(1, y + v181) or y));
            bv.Velocity = Vector3_new(x * spd, 0, y * spd);
            v180 = runService_RenderStepped2:wait() / 0.016666666666666666;
        end;
    end);

    if not inround.Value then
        inround.Changed:wait();
    end;

    if not u1.Parent then
        return;
    end;

    u135 = u1.Collection:Clone();
    u136 = u2 and u135.Mobile or (uis_GamepadEnabled and u135.Gamepad or u135.PC);
    u136.Visible = true;
    u132 = u136.Count.Num;
    local _ = u136.JumpButton;
    local Note = u136.Note;
    local Frame = u136.Frame;
    u135.Parent = player.PlayerGui;
    delay(10, function() -- Line: 1384
        -- upvalues: Note (ref)
        Note.Visible = true;
    end);
    u7 = player.Character;
    u166 = u7:WaitForChild("Ref");

    if u166 then
        u9 = u166.Value;
    end;

    if u1.mapn.Value == "Easter" then
        u9.Body.Transparency = 0;
        u9.Lip.Transparency = 0;
    elseif u1.mapn.Value == "Halloween" then
        u9.Handle.Transparency = 0;
    else
        u9.Model.Transparency = 0;
    end;

    u8 = u7:WaitForChild("Humanoid");
    u8:UnequipTools();
    local RaycastParams_new_ret = RaycastParams.new();
    RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Whitelist;
    RaycastParams_new_ret.FilterDescendantsInstances = { u1:WaitForChild("Map"):WaitForChild("Boundaries") };
    local u184 = tick();
    local u200 = u8:GetPropertyChangedSignal("Jump"):Connect(function() -- Line: 1451
        -- upvalues: u184 (ref), u8 (ref), u2 (copy), Note (ref), u136 (ref), math_min (copy), Frame (ref), runService_RenderStepped (copy), Communicator (copy), u7 (ref), Stuff (copy), u1 (copy), u134 (ref), u133 (ref), Vector3_new (ref), RaycastParams_new_ret (copy)
        local v185 = tick();

        if v185 - u184 > 5 and u8.WalkSpeed > 0 then
            u184 = v185;

            if u2 then
                Note.Visible = false;
                u136.ImageLabel.Visible = true;
                coroutine.wrap(function() -- Line: 1458
                    -- upvalues: math_min (ref), Frame (ref), runService_RenderStepped (ref), u136 (ref)
                    local v186 = 0;
                    local v187 = 0;

                    while v186 < 1 do
                        v186 = math_min(1, v186 + v187 / 5);
                        Frame.Size = UDim2.new(0, 8, 0, v186 * 50);
                        v187 = runService_RenderStepped:Wait();
                    end;

                    Frame.Size = UDim2.new(0, 8, 0, 0);
                    u136.ImageLabel.Visible = false;
                end)();
            else
                Note.Visible = false;
                coroutine.wrap(function() -- Line: 1473
                    -- upvalues: math_min (ref), Frame (ref), runService_RenderStepped (ref)
                    local v188 = 0;
                    local v189 = 0;

                    while v188 < 1 do
                        v188 = math_min(1, v188 + v189 / 5);
                        Frame.Size = UDim2.new(0, v188 * 500, 0, 5);
                        v189 = runService_RenderStepped:Wait();
                    end;

                    Frame.Size = UDim2.new(0, 0, 0, 5);
                end)();
            end;

            local Vector3_new_ret = Vector3.new(u8.RootPart.CFrame.LookVector.X, 0, u8.RootPart.CFrame.LookVector.Z);
            Communicator:FireServer("Dash", {
                c = u7,
                h = u8,
                dir = Vector3_new_ret
            });
            local v190 = Stuff.woosh:Clone();
            v190.Pitch = v190.Pitch + (math.random() - 0.5) * 0.2;
            v190.Parent = u8.RootPart;
            v190.RollOffMaxDistance = 500;
            v190:Play();
            debris:AddItem(v190, 2);

            for _, v in next, u7:GetChildren() do
                if v:IsA("BasePart") then
                    local u191 = Stuff.Steam:Clone();
                    u191.Acceleration = -Vector3_new_ret * 2;
                    u191.Enabled = true;
                    u191.Parent = v;
                    delay(0.25, function() -- Line: 1500
                        -- upvalues: u191 (copy)
                        u191.Enabled = false;
                    end);
                    debris:AddItem(u191, 2);
                end;
            end;

            local u192 = Stuff.Trail:Clone();
            local Attachment = Instance.new("Attachment", u8.RootPart);
            Attachment.Position = Vector3.new(0, 1.5, 0);
            local Attachment2 = Instance.new("Attachment", u8.RootPart);
            Attachment2.Position = Vector3.new(0, -1.5, 0);
            u192.Attachment0 = Attachment;
            u192.Attachment1 = Attachment2;
            u192.Enabled = true;
            u192.Parent = u8.RootPart;
            delay(0.5, function() -- Line: 1515
                -- upvalues: u192 (copy)
                u192.Enabled = false;
                debris:AddItem(u192, 1);
            end);
            local v193 = Stuff.FXPart:Clone();
            local Slice = v193.Attachment.Slice;
            v193.CFrame = CFrame.new(u8.RootPart.Position, u8.RootPart.Position + Vector3_new_ret);
            v193.Parent = u1;
            Slice:Emit(1);
            debris:AddItem(v193, 1);
            u134 = Instance.new("Part");
            u134.Name = "f";
            u134.CanCollide = false;
            u134.Anchored = true;
            u134.Transparency = 1;
            u134.Size = Vector3.new();
            u134.CFrame = CFrame.new(u8.RootPart.Position, u8.RootPart.Position + Vector3_new_ret);
            u134.Parent = u1;
            local Attachment3 = Instance.new("Attachment", u134);
            local v194 = u8.RootPart:FindFirstChildOfClass("Attachment");
            u133 = Instance.new("AlignPosition");
            u133.Name = "power";
            u133.Attachment0 = v194;
            u133.Attachment1 = Attachment3;
            u133.MaxForce = 100000000;
            u133.MaxVelocity = (1 / 0);
            u133.Responsiveness = 25;
            u133.Parent = u8.RootPart;
            local v195 = 0;
            local v196 = 0;
            local v197 = 5;

            while v195 < 1 and u134.Parent do
                local CFrame2 = u8.RootPart.CFrame;
                local v198 = Vector3_new(CFrame2.LookVector.X, 0, CFrame2.LookVector.Z);
                local v199 = workspace:Raycast(CFrame2.Position, v198 * 5, RaycastParams_new_ret);

                if v199 and v199.Instance then
                    break;
                end;

                v195 = math_min(1, v195 + v196 / 0.6);
                v197 = v197 / 1.125;
                u134.CFrame = u134.CFrame + v198 * v197;
                u192.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.0274, 1),
                    NumberSequenceKeypoint.new(0.0275, v195 * 0.5 * v195 + 0.5),
                    NumberSequenceKeypoint.new(0.975, 1),
                    NumberSequenceKeypoint.new(1, 1)
                });
                v196 = runService_RenderStepped:Wait();
            end;

            if u134.Parent and u133.Parent then
                u133:Destroy();
                u134:Destroy();
            end;
        end;
    end);
    local u202 = u8.RootPart.Touched:connect(function(p201) -- Line: 1567
        -- upvalues: Communicator (copy)
        if not p201.Parent then
            return;
        end;

        if p201.Name == "Drop" or (p201.Name == "SpeedPU" or (p201.Name == "SnowBoulder" or (p201.Name == "KillEnabled" or p201.Name == "LifeEggE"))) then
            Communicator:FireServer(p201);

            return;
        end;

        if p201.Parent.Name == "Gift" or p201.Parent.Name == "Ghoul" then
            Communicator:FireServer(p201.Parent);
        end;
    end);
    local u208 = u7.ChildAdded:Connect(function(p203) -- Line: 1576
        -- upvalues: u7 (ref), math_min (copy), math_floor (copy), runService_RenderStepped (copy)
        if p203.Name == "immunity" then
            local v204 = {};

            for _, v in next, u7:GetDescendants() do
                if v:IsA("BasePart") then
                    v204[v] = v.Transparency;
                end;
            end;

            local v205 = 0;
            local v206 = 0;

            while v205 < 1 do
                v205 = math_min(1, v205 + v206 / 3);
                local v207 = math_floor(v205 * 30) % 2;

                if v207 == 0 then
                    for i, v in next, v204 do
                        i.Transparency = v;
                    end;
                elseif v207 == 1 then
                    for i, _ in next, v204 do
                        i.Transparency = 1;
                    end;
                end;

                v206 = runService_RenderStepped:Wait();
            end;

            for i, v in next, v204 do
                i.Transparency = v;
            end;
        end;
    end);
    delay(0, function() -- Line: 1607
        player = game.Players.LocalPlayer;
        local string_split_ret = string.split(player.hidebackpack.Value, ",");
        string_split_ret[1] = "1";
        player.hidebackpack.Value = table.concat(string_split_ret, ",");
    end);
    wait();
    local u209 = nil;
    u209 = inround:GetPropertyChangedSignal("Value"):connect(function() -- Line: 1618
        -- upvalues: u200 (copy), u209 (ref), u202 (ref), u208 (ref), u135 (ref)
        u200:Disconnect();
        u209:disconnect();
        u202:disconnect();
        u208:disconnect();
        u135:Destroy();
    end);
end;