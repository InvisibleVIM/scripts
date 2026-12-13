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
    local Scale = u1:GetScale();
    local workspace_CurrentCamera = workspace.CurrentCamera;
    local runService_RenderStepped = runService.RenderStepped;
    local Vector3_new = Vector3.new;
    local CFrame_Angles = CFrame.Angles;
    local CFrame_new = CFrame.new;
    local math_rad = math.rad;
    local math_random = math.random;
    local math_min = math.min;
    local math_clamp = math.clamp;
    local math_abs = math.abs;
    local Ray_new = Ray.new;
    local Replicator = u1:WaitForChild("Replicator");
    local running = u1:WaitForChild("running");
    local timereached = u1:WaitForChild("timereached");
    local Value = workspace.WorkspaceVals.isbonus.Value;
    local u2 = 0;
    local Fish = u1:WaitForChild("Fish");
    wait(3);
    spawn(function() -- Line: 48
        -- upvalues: u1 (copy)
        game:GetService("ContentProvider"):PreloadAsync({ u1.Preload });
    end);

    local function PlaySound(p3, p4, p5) -- Line: 50
        -- upvalues: u1 (copy), math_random (copy)
        local v6 = u1:FindFirstChild("Sound" .. p3) or Instance.new("Sound");
        v6.Name = "Sound" .. p3;
        v6.SoundId = "rbxassetid://" .. p3;
        v6.Volume = p5 or v6.Volume;
        v6.Pitch = p4 or 0.9 + math_random() * 0.2;
        v6.Parent = u1;
        v6:Play();
    end;

    local u7 = CFrame_new(0, 0, -135 * Scale);
    Replicator.OnClientEvent:Connect(function(p8, p9) -- Line: 61
        -- upvalues: CFrame_Angles (copy), math_rad (copy), u7 (copy)
        if p8 == player.Name then
            return;
        end;

        if p9.NewShark then
            local u10 = p9.Fish:Clone();
            u10.Name = "Shark" .. p9.Name;
            local v11 = CFrame_Angles(0, -math_rad(p9.Fish.AngleOffset.Value), 0);
            local TweenInfo_new_ret = TweenInfo.new(p9.Duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
            u10.CFrame = p9.CFrame * v11;
            u10.Parent = p9.FishFolder;
            local u12 = tweenservice:Create(u10, TweenInfo_new_ret, {
                CFrame = p9.CFrame * u7 * v11
            });
            u12:Play();
            u10:GetPropertyChangedSignal("Anchored"):Connect(function() -- Line: 72
                -- upvalues: u12 (copy)
                u12:Cancel();
            end);
            delay(p9.Duration, function() -- Line: 75
                -- upvalues: u10 (copy)
                if u10.Anchored then
                    u10:Destroy();
                end;
            end);

            return;
        end;

        if not p9.NewFish then
            if p9.CatchShark and p9.FishFolder:FindFirstChild(p9.Name) then
                if p9.Spot.Hook.Joint.Part1 then
                    p9.Spot.Hook.Joint.Part1:Destroy();
                end;

                p9.Spot.Hook.Joint.C1 = p9.FishFolder[p9.Name].FishHook_B.CFrame;
                p9.Spot.Hook.Joint.Part1 = p9.FishFolder[p9.Name];

                return;
            end;

            if p9.CatchFish and p9.FishFolder:FindFirstChild(p9.Name) then
                p9.FishFolder[p9.Name].Anchored = false;
                p9.Spot.Hook.Joint.C1 = p9.FishFolder[p9.Name].FishHook_B.CFrame;
                p9.Spot.Hook.Joint.Part1 = p9.FishFolder[p9.Name];

                return;
            end;

            if not (p9.CaughtFish and p9.FishFolder:FindFirstChild(p9.Name)) then
                if p9.HookUpdate then
                    p9.Hook.Anchored = true;
                    p9.Hook.CFrame = p9.HookCFrame;
                    p9.Floater.CFrame = p9.FloaterCFrame;
                end;

                return;
            end;

            p9.Spot.Sign.Canvas.SurfaceGui.TextLabel.Text = p9.Catches;
            p9.FishFolder[p9.Name]:Destroy();

            return;
        end;

        local u13 = p9.Fish:Clone();
        u13.Name = "Fish" .. p9.Name;
        local v14 = CFrame_Angles(0, -math_rad(p9.Fish.AngleOffset.Value), 0);
        local TweenInfo_new_ret = TweenInfo.new(p9.Duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
        u13.CFrame = p9.CFrame * v14;
        u13.Parent = p9.FishFolder;
        local u15 = tweenservice:Create(u13, TweenInfo_new_ret, {
            CFrame = p9.CFrame * u7 * v14
        });
        u15:Play();
        u13:GetPropertyChangedSignal("Anchored"):Connect(function() -- Line: 89
            -- upvalues: u15 (copy)
            u15:Cancel();
        end);
        delay(p9.Duration, function() -- Line: 92
            -- upvalues: u13 (copy)
            if u13.Anchored then
                u13:Destroy();
            end;
        end);
    end);

    if not inround.Value then
        inround.Changed:wait();
    end;

    if not u1.Parent then
        return;
    end;

    wait();
    delay(0, function() -- Line: 135
        player = game.Players.LocalPlayer;
        local string_split_ret = string.split(player.hidebackpack.Value, ",");
        string_split_ret[1] = "1";
        player.hidebackpack.Value = table.concat(string_split_ret, ",");
    end);
    player.Character.Humanoid:UnequipTools();
    local u16;

    if uis.TouchEnabled then
        u16 = u1.MobileControls;
        local fing = u16.fing;
        u16.Parent = player.PlayerGui;
        tweenservice:Create(fing, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
            Position = UDim2.new(0.85, 0, 0.65, 0)
        }):Play();
    else
        u16 = nil;
    end;

    local BillboardGui = Instance.new("BillboardGui");
    BillboardGui.AlwaysOnTop = true;
    BillboardGui.LightInfluence = 0;
    BillboardGui.Size = UDim2.new(3 * Scale, 0, 1.5 * Scale, 0);
    BillboardGui.ExtentsOffsetWorldSpace = Vector3.new(0, 2, 0);
    local ImageLabel = Instance.new("ImageLabel", BillboardGui);
    ImageLabel.Position = UDim2.new(-0.125, 0, -0.25, 0);
    ImageLabel.Size = UDim2.new(0.75, 0, 1.5, 0);
    ImageLabel.BorderSizePixel = 0;
    ImageLabel.BackgroundTransparency = 1;
    ImageLabel.Image = "rbxassetid://3128688610";
    local TextLabel = Instance.new("TextLabel", BillboardGui);
    TextLabel.Size = UDim2.new(0.5, 0, 1, 0);
    TextLabel.Position = UDim2.new(0.6, 0, 0, 0);
    TextLabel.BorderSizePixel = 0;
    TextLabel.BackgroundTransparency = 1;
    TextLabel.TextColor3 = Color3.new(1, 1, 1);
    TextLabel.TextStrokeTransparency = 0;
    TextLabel.Font = Enum.Font.SourceSansBold;
    TextLabel.TextScaled = true;
    TextLabel.Text = "+1";
    local u17 = BillboardGui:Clone();
    u17.TextLabel.Text = "+3";
    u17.TextLabel.TextColor3 = Color3.new(1, 1, 0.5);
    u17.TextLabel.TextStrokeColor3 = Color3.new(0.333, 0.333, 0.166);
    local TweenInfo_new_ret = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
    local u18 = CFrame_new(0, -1 * Scale, 5.5 * Scale);

    local function popup(p19, p20) -- Line: 180
        -- upvalues: Scale (copy), u18 (copy), u17 (copy), BillboardGui (copy), u1 (copy), TweenInfo_new_ret (copy)
        local Part = Instance.new("Part");
        Part.Locked = true;
        Part.Anchored = true;
        Part.CanCollide = false;
        Part.Size = Vector3.new(2, 1, 2) * Scale;
        Part.Transparency = 1;
        Part.CFrame = p19 * u18;
        local v21 = p20 and u17:Clone() or BillboardGui:Clone();
        v21.Parent = Part;
        Part.Parent = u1;
        debris:AddItem(Part, 0.75);
        tweenservice:Create(v21, TweenInfo_new_ret, {
            ExtentsOffsetWorldSpace = Vector3.new(0, 7, 0)
        }):Play();
    end;

    if not player.Character:FindFirstChild("HumanoidRootPart") then
        return;
    end;

    u1:WaitForChild("starting", 30):WaitForChild("starts", 30);
    local u22 = u1.Spots["Spot" .. player.playernum.Value];
    local LiveFish = u22.LiveFish;
    local TextLabel2 = u22.Sign.Canvas.SurfaceGui.TextLabel;
    local Children = u22.Spawns:GetChildren();
    local v23 = #Children;
    workspace_CurrentCamera.CameraType = Enum.CameraType.Scriptable;
    workspace_CurrentCamera.CFrame = u22.campart.CFrame;
    workspace_CurrentCamera.FieldOfView = 5;
    task.spawn(function() -- Line: 212
        -- upvalues: workspace_CurrentCamera (copy)
        for i = 1, 120 do
            if not inround.Value then
                break;
            end;

            workspace_CurrentCamera.FieldOfView = 5;
            task.wait(0);
            local _ = i;
        end;
    end);
    local u24 = 0;
    local u25 = false;
    local u27 = uis.InputChanged:Connect(function(p26) -- Line: 225
        -- upvalues: u25 (ref), math_abs (copy), u24 (ref)
        if p26.KeyCode == Enum.KeyCode.Thumbstick1 then
            u25 = true;

            if math_abs(p26.Position.Y) > 0.2 then
                u24 = p26.Position.Y;

                return;
            end;

            u24 = 0;
        end;
    end);
    local Mouse = player:GetMouse();
    local u28 = nil;
    local u31 = uis.InputBegan:Connect(function(p29, p30) -- Line: 237
        -- upvalues: u28 (ref), u16 (ref)
        if p30 then
            return;
        end;

        if p29.UserInputType == Enum.UserInputType.Touch then
            u28 = true;

            if u16 then
                u16:Destroy();
            end;
        end;
    end);
    local u32 = Mouse.Move:Connect(function() -- Line: 246
        -- upvalues: u25 (ref), u16 (ref), u28 (ref)
        u25 = false;

        if u16 and u28 then
            u16:Destroy();
        end;
    end);
    inround:GetPropertyChangedSignal("Value"):Connect(function() -- Line: 253
        -- upvalues: u16 (ref), u31 (ref), u27 (ref), u32 (ref)
        if u16 then
            u16:Destroy();
        end;

        u31:Disconnect();
        u27:Disconnect();
        u32:Disconnect();
        player = game.Players.LocalPlayer;
        local string_split_ret = string.split(player.hidebackpack.Value, ",");
        string_split_ret[1] = "0";
        player.hidebackpack.Value = table.concat(string_split_ret, ",");
    end);
    local Floater = u22.Floater;
    local _ = Floater.Position;
    local HookPositioner = u22.HookPositioner;
    local Hook = u22.Hook;
    Hook.AlignPosition.Responsiveness = 40;
    local Hooked = Hook.Hooked;
    local Joint = Hook.Joint;
    local Position = Hook.Position;
    local u33 = CFrame_Angles(1.5707963267948966, 0, 1.5707963267948966);
    local u34 = CFrame_Angles(1.5707963267948966, 0, 0);
    local u35 = nil;
    local StringBase = u22.StringBase;
    local u36 = StringBase.Position.Y - 3 * Scale;
    local u37 = u36 - 30 * Scale;
    local u38 = u36 - 7.15 * Scale;
    local u39 = u36 - 5 * Scale;
    local u40 = u36 - 0.5 * Scale;
    local Attachment_A = StringBase.Attachment_A;
    local Attachment_B = Hook.Attachment_B;
    local u41 = { u1.Baseplate };
    local u42 = Vector3.new(0, 0.425, 0) * Scale;
    local u43 = true;
    local u44 = 0;
    local u45 = 0;
    spawn(function() -- Line: 294
        -- upvalues: runService_RenderStepped (copy), u44 (ref), timereached (copy), u36 (copy), u25 (ref), u24 (ref), u37 (copy), math_clamp (copy), Mouse (copy), Hook (copy), Hooked (copy), u35 (ref), u40 (copy), Replicator (copy), LiveFish (copy), u22 (copy), u43 (ref), u1 (copy), math_random (copy), popup (copy), CFrame_new (copy), u2 (ref), TextLabel2 (copy), u39 (copy), HookPositioner (copy), Position (copy), math_min (copy), Vector3_new (copy), u33 (copy), Attachment_B (copy), Attachment_A (copy), Ray_new (copy), u41 (copy), Floater (copy), u38 (copy), u34 (copy), u42 (copy), u45 (ref)
        while runService_RenderStepped:wait() and inround.Value do
            local v46 = tick();
            u44 = timereached.Value and u36 or (u25 and math_clamp(u44 + u24 * 0.95, u37, u36) or Mouse.Hit.Y);
            local Y = Hook.Position.Y;

            if Hooked.Value and (u35 and not timereached.Value) then
                if u40 < Y then
                    Replicator:FireServer({
                        CaughtFish = true,
                        Name = u35.ID.Value,
                        FishFolder = LiveFish,
                        Spot = u22,
                        isGold = u35.Name == "FishGold"
                    });

                    if u43 then
                        local v47 = u1:FindFirstChild("Sound3135436234") or Instance.new("Sound");
                        v47.Name = "Sound3135436234";
                        v47.SoundId = "rbxassetid://3135436234";
                        v47.Volume = v47.Volume;
                        v47.Pitch = 0.9 + math_random() * 0.2;
                        v47.Parent = u1;
                        v47:Play();
                    else
                        local v48 = u1:FindFirstChild("Sound3135436503") or Instance.new("Sound");
                        v48.Name = "Sound3135436503";
                        v48.SoundId = "rbxassetid://3135436503";
                        v48.Volume = v48.Volume;
                        v48.Pitch = 0.9 + math_random() * 0.2;
                        v48.Parent = u1;
                        v48:Play();
                    end;

                    u43 = not u43;

                    if u35.Name == "FishGold" then
                        popup(CFrame_new(Hook.Position), true);
                        u2 = u2 + 3;
                        local v49 = u1:FindFirstChild("Sound3135917138") or Instance.new("Sound");
                        v49.Name = "Sound3135917138";
                        v49.SoundId = "rbxassetid://3135917138";
                        v49.Volume = v49.Volume;
                        v49.Pitch = 0.9 + math_random() * 0.2;
                        v49.Parent = u1;
                        v49:Play();
                    else
                        popup(CFrame_new(Hook.Position));
                        u2 = u2 + 1;
                    end;

                    TextLabel2.Text = u2;
                    u35:Destroy();
                    Hooked.Value = false;
                elseif u39 < Y then
                    u44 = u36;
                end;
            end;

            HookPositioner.CFrame = CFrame_new((Vector3_new(Position.X, math_min(u36, u44), Position.Z))) * u33;
            local v50 = Attachment_B.WorldPosition - Attachment_A.WorldPosition;
            local _, v51 = workspace:FindPartOnRayWithWhitelist(Ray_new(Attachment_A.WorldPosition, v50.Unit * v50.Magnitude), u41);
            Floater.CFrame = Y < u38 and CFrame_new(v51, v51 + v50.Unit) * u34 or CFrame_new(Attachment_B.WorldPosition + u42);

            if v46 - u45 >= 0.06666666666666667 then
                u45 = v46;
                Replicator:FireServer({
                    HookUpdate = true,
                    Hook = Hook,
                    HookCFrame = Hook.CFrame,
                    Floater = Floater,
                    FloaterCFrame = Floater.CFrame
                });
            end;
        end;
    end);
    local u52 = false;
    Hook.Touched:connect(function(p53) -- Line: 334
        -- upvalues: timereached (copy), Hooked (copy), Replicator (copy), LiveFish (copy), u22 (copy), u35 (ref), Joint (copy), u1 (copy), math_random (copy), u52 (ref), Hook (copy), HookPositioner (copy)
        if p53.Name == "HookPart" and p53.Parent then
            if timereached.Value then
                return;
            end;

            local Parent = p53.Parent;

            if not (Parent.Name ~= "Fish" and Parent.Name ~= "FishGold" or Hooked.Value) then
                Replicator:FireServer({
                    CatchFish = true,
                    Name = Parent.ID.Value,
                    FishFolder = LiveFish,
                    Spot = u22
                });
                Hooked.Value = true;
                u35 = Parent;
                p53.Parent.Anchored = false;
                Joint.C1 = Parent.FishHook_B.CFrame;
                Joint.Part1 = Parent;
                local v54 = u1:FindFirstChild("Sound3135435920") or Instance.new("Sound");
                v54.Name = "Sound3135435920";
                v54.SoundId = "rbxassetid://3135435920";
                v54.Volume = v54.Volume;
                v54.Pitch = 0.9 + math_random() * 0.2;
                v54.Parent = u1;
                v54:Play();

                return;
            end;

            if Parent.Name == "Shark" and (not Hooked.Value or u35.Name ~= "Sharks") then
                Replicator:FireServer({
                    CatchShark = true,
                    Name = Parent.ID.Value,
                    FishFolder = LiveFish,
                    Spot = u22
                });

                if Hooked.Value and u35.Name ~= "Sharks" then
                    u35:Destroy();
                end;

                Hooked.Value = true;
                u35 = Parent;
                local v55 = u1:FindFirstChild("Sound3135917585") or Instance.new("Sound");
                v55.Name = "Sound3135917585";
                v55.SoundId = "rbxassetid://3135917585";
                v55.Volume = v55.Volume;
                v55.Pitch = 0.9 + math_random() * 0.2;
                v55.Parent = u1;
                v55:Play();
                local v56 = u1:FindFirstChild("Sound3135920368") or Instance.new("Sound");
                v56.Name = "Sound3135920368";
                v56.SoundId = "rbxassetid://3135920368";
                v56.Volume = 0.2;
                v56.Pitch = 0.8;
                v56.Parent = u1;
                v56:Play();
                Joint.C1 = Parent.FishHook_B.CFrame;
                Joint.Part1 = Parent;
                u52 = true;
                u35.AncestryChanged:Wait();
                Joint.Part1 = nil;
                Hook.CFrame = HookPositioner.CFrame;
                Hooked.Value = false;
                u35 = nil;
                u52 = false;
            end;
        end;
    end);
    local Fish2 = Fish.Fish;
    local FishGold = Fish.FishGold;
    local v57 = tick();
    local Shark = Fish.Shark;
    local v58 = {
        math_random(10, 16),
        math_random(6, 14),
        math_random(5, 13),
        math_random(9, 12),
        999
    };
    local v59 = 1;
    local v60 = 0;
    local v61 = 0;

    while task.wait(math_random(50, 150) / 100) and inround.Value do
        if not u52 and running.Value then
            local v62 = tick();
            local v63 = math_random(1, 20);
            local v64;

            if v62 - v57 > v58[v59] then
                v59 = v59 + 1;
                v57 = v62;
                v64 = FishGold;
            elseif v63 <= (Value and 10 or 15) then
                v64 = Fish2;
            elseif (Value and 1 or 4) < v62 - v61 then
                v61 = v62;
                v64 = Shark;
            else
                v64 = Fish2;
            end;

            local v65 = v64 == Shark;
            local CFrame2 = Children[math_random(1, v23)].CFrame;

            if v65 then
                CFrame2 = CFrame2 + Vector3.new(-3, 0, 0) * Scale;
            end;

            local v66 = CFrame2 + Vector3_new(0, math_random(-125, 125) / 100, 0) * Scale;
            local v67 = Value and 0.75 or 1;
            local v68 = v65 and 7.5 * v67 or (v57 == v62 and math_random(350, 550) / 100 * v67 or math_random(650, 1000) / 100 * v67);
            v60 = v60 + 1;
            Replicator:FireServer({
                NewFish = true,
                Fish = v64,
                Name = v60,
                Duration = v68,
                CFrame = v66,
                FishFolder = LiveFish,
                NewShark = v64 == Shark
            });
            local u69 = v64:Clone();
            local StringValue = Instance.new("StringValue");
            StringValue.Name = "ID";
            StringValue.Value = (v65 and "Shark" or "Fish") .. v60;
            StringValue.Parent = u69;
            local v70 = CFrame_Angles(0, -math_rad(u69.AngleOffset.Value), 0);
            local TweenInfo_new_ret2 = TweenInfo.new(v68, Enum.EasingStyle.Linear, Enum.EasingDirection.Out);
            u69.CFrame = v66 * v70;
            u69.Parent = LiveFish;
            local u71 = tweenservice:Create(u69, TweenInfo_new_ret2, {
                CFrame = v66 * u7 * v70
            });
            u71:Play();
            u69:GetPropertyChangedSignal("Anchored"):Connect(function() -- Line: 422
                -- upvalues: u71 (copy)
                u71:Cancel();
            end);
            delay(v68, function() -- Line: 425
                -- upvalues: u69 (ref)
                if u69.Anchored then
                    u69:Destroy();
                end;
            end);
        end;
    end;
end;