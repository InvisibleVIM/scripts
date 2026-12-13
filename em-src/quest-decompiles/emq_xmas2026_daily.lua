-- Decompiled with Potassium's decompiler.

http = game:GetService("HttpService");
tweenservice = game:GetService("TweenService");
runservice = game:GetService("RunService");
debris = game:GetService("Debris");
step = runservice.RenderStepped;
player = game.Players.LocalPlayer;
lobbyQuestStuff = workspace.Lobby.QuestStuff;
storageQuestStuff = game.ReplicatedStorage.questStuff;
utl = require(storageQuestStuff:WaitForChild("Utl"));
whitelist = whitelist or {};
g = math.abs(workspace.Gravity);

function fireBullet(p1, p2, p3, p4)
    local RaycastParams_new_ret = RaycastParams.new();
    RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Include;
    RaycastParams_new_ret.FilterDescendantsInstances = whitelist;
    local Vector3_new_ret = Vector3.new(0, p4 or g, 0);
    local v5 = tick();

    while tick() - v5 < 10 do
        local v6 = step:Wait();
        local v7 = workspace:Raycast(p2, p3 * v6, RaycastParams_new_ret);

        if v7 and v7.Instance then
            p1.CFrame = CFrame.new(v7.Position, v7.Position + p3);

            return v7;
        end;

        p2 = p2 + p3 * v6;
        p1.CFrame = CFrame.new(p2, p2 + p3);
        p3 = p3 - Vector3_new_ret * v6;
    end;
end;

local u8 = { "19326853", "19326880", "19326891" };
local u9 = { "19003948", "19003957", "19003971", "19003978", "19003982", "19003990", "19003998" };
local u10 = { "19323823", "19323854" };

function Snowface(p11)
    -- upvalues: u10 (copy), u9 (copy)
    local inround = p11:FindFirstChild("inround");

    if not inround then
        return;
    end;

    if not (inround.Value or p11.PlayerGui:FindFirstChild("GuiMain")) then
        local GuiMain = Instance.new("GuiMain");
        GuiMain.DisplayOrder = -10;
        GuiMain.Parent = p11.PlayerGui;
        local Frame = Instance.new("Frame");
        Frame.Name = "SnowfaceEffect";
        Frame.Position = UDim2.new(0, 0, 0, 0);
        Frame.Size = UDim2.new(1, 0, 1, 0);
        Frame.BackgroundColor = BrickColor.new(1, 1, 1);
        Frame.Transparency = 1;
        Frame.BorderColor = BrickColor.new(1, 1, 1);
        Frame.Parent = GuiMain;
        debris:AddItem(GuiMain, 10);
        local ImageLabel = Instance.new("ImageLabel");
        local v12 = math.random() * 0.2 + 0.5;
        ImageLabel.Size = UDim2.new(v12, 0, v12, 0);
        ImageLabel.Position = UDim2.new(math.random() - v12 / 2, 0, math.random() - v12 / 2, 0);
        ImageLabel.SizeConstraint = Enum.SizeConstraint.RelativeXX;
        ImageLabel.Transparency = 1;
        ImageLabel.Image = "http://www.roblox.com/asset/?id=" .. u10[math.random(1, #u10)];
        ImageLabel.Parent = Frame;
        debris:AddItem(ImageLabel, 5 + math.random() * 2);

        for i = 1, 20 do
            local ImageLabel2 = Instance.new("ImageLabel");
            local v13 = math.random() * 0.05 + 0.05;
            ImageLabel2.Size = UDim2.new(v13, 0, v13, 0);
            ImageLabel2.Position = UDim2.new(math.random() - v13 / 2, 0, math.random() - v13 / 2, 0);
            ImageLabel2.SizeConstraint = Enum.SizeConstraint.RelativeXX;
            ImageLabel2.Transparency = 1;
            ImageLabel2.Image = "http://www.roblox.com/asset/?id=" .. u9[math.random(1, #u9)];
            ImageLabel2.Parent = Frame;
            debris:AddItem(ImageLabel2, 3 + math.random() * 6);
            local _ = i;
        end;
    end;
end;

local Value = game.Workspace.WorkspaceVals:WaitForChild("dailyletterstartday").Value;
NPC = "Elf";

return {
    Title = "Letter of the Day",
    LevelRequirement = 0,
    Module = script:WaitForChild("stuff"),

    StartingFunc = function(u14) -- Line: 106, Name: StartingFunc
        -- upvalues: u8 (copy), Value (copy)
        local NPC2 = lobbyQuestStuff.NPCs:WaitForChild(NPC):WaitForChild("NPC");
        Instance.new("Animator", NPC2);
        local u15 = NPC2.RootPart:FindFirstChildOfClass("ProximityPrompt");
        localother = workspace.Lobby:WaitForChild("localother");
        task.spawn(function() -- Line: 115
            game:GetService("ContentProvider"):PreloadAsync(script:WaitForChild("stuff"):GetChildren());
        end);

        for _, v in next, workspace.Lobby:GetDescendants() do
            if v:IsA("BasePart") and (v.CanCollide or v.CanQuery) then
                whitelist[#whitelist + 1] = v;
            end;
        end;

        task.spawn(function() -- Line: 124
            local l_next = next;
            local Children, v16 = game:GetService("Players"):GetChildren();

            local function handlePlrChr(p17) -- Line: 125
                local Humanoid = p17:WaitForChild("Humanoid", 3);

                if Humanoid and Humanoid.Health > 0 then
                    if Humanoid.RigType == Enum.HumanoidRigType.R15 then
                        for _, v in next, { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" } do
                            local v18 = p17:WaitForChild(v, 3);

                            if v18 then
                                whitelist[#whitelist + 1] = v18;
                            end;
                        end;

                        return;
                    end;

                    for _, v in next, { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
                        local v19 = p17:WaitForChild(v, 3);

                        if v19 then
                            whitelist[#whitelist + 1] = v19;
                        end;
                    end;
                end;
            end;

            for _, v in l_next, Children, v16 do
                v.CharacterAdded:Connect(handlePlrChr);

                if v.Character then
                    handlePlrChr(v.Character);
                end;
            end;

            game.Players.ChildAdded:Connect(function(p20) -- Line: 152
                -- upvalues: handlePlrChr (copy)
                p20.CharacterAdded:Connect(handlePlrChr);
            end);
        end);
        baubleProjectilesFolder = workspace:WaitForChild("BaubleProjectiles");
        baubleProjectilesFolder.ChildAdded:Connect(function(p21) -- Line: 158
            -- upvalues: u8 (ref)
            if p21.Name == "Snowball" then
                local Attribute = p21:GetAttribute("Velocity");
                local v22 = fireBullet(p21, p21.Position, Attribute, p21:GetAttribute("Gravity"));

                if v22 then
                    local Parent = v22.Instance.Parent;
                    local Humanoid = Parent:FindFirstChild("Humanoid");
                    local u23 = game:GetService("Players"):FindFirstChild(Parent.Name);

                    if Humanoid and u23 then
                        local thrower = p21:FindFirstChild("thrower");

                        if thrower and thrower.Value then
                            local Head = thrower.Value:FindFirstChild("Head");

                            if Head and Head:FindFirstChild("Laugh") then
                                local v24 = Head.Laugh:Clone();
                                v24.Name = "a";
                                v24.PlaybackSpeed = v24.PlaybackSpeed + (math.random() - 0.5) * 0.1;
                                v24.Playing = true;
                                v24.Parent = Head;
                                debris:AddItem(v24, 2);
                            else
                                local RootPart = Humanoid.RootPart;
                                RootPart.AssemblyLinearVelocity = RootPart.AssemblyLinearVelocity + (Attribute / 5 + Vector3.new(0, 10, 0));
                            end;

                            pcall(function() -- Line: 186
                                -- upvalues: thrower (copy), u23 (copy)
                                local attackers = thrower.Value:FindFirstChild("attackers");

                                if u23 == player and (attackers and attackers:FindFirstChild(u23.Name)) then
                                    Snowface(u23);
                                end;
                            end);
                        end;
                    end;
                end;

                local Sound = Instance.new("Sound");
                Sound.RollOffMaxDistance = 300;
                Sound.SoundId = "rbxassetid://" .. u8[math.random(1, #u8)];
                Sound.Playing = true;
                Sound.Volume = 0.5;
                Sound.Parent = p21;
                p21.Transparency = 1;
                p21.splash:Emit(12);
                p21.AFX.VFX.Enabled = false;
                debris:AddItem(p21, 0.6);

                return;
            end;

            if p21.Name == "homingBauble" then
                local hit1 = p21:WaitForChild("hit1", 3);
                local hit2 = p21:WaitForChild("hit2", 3);
                local Highlight = p21:WaitForChild("Highlight", 3);
                local PointLight = p21:WaitForChild("PointLight", 3);
                local VFX = p21:WaitForChild("VFX", 3);
                local Attachment = p21:WaitForChild("Attachment", 3);
                local Plode = Attachment:WaitForChild("Plode", 3);
                local Trail = Attachment:WaitForChild("Trail", 3);
                local Mesh = p21:WaitForChild("Mesh", 3);
                local RaigSnowman = workspace.Lobby.Souls:FindFirstChild("RaigSnowman");
                local target = p21:WaitForChild("target", 3);

                if RaigSnowman and (target and target.Value) then
                    local Value2 = target.Value;

                    if workspace.WorkspaceVals.is36.Value and Value2.Parent.Name ~= player.Name then
                        debris:AddItem(p21, 0);

                        return;
                    end;

                    local hv = RaigSnowman:FindFirstChild("hv");

                    if not hv or hv.Value <= 0 then
                        debris:AddItem(p21, 0);

                        return;
                    end;

                    tweenservice:Create(Mesh, TweenInfo.new(1), {
                        Scale = Vector3.new(1, 1, 1)
                    }):Play();
                    local CFrame_Angles_ret = CFrame.Angles(1.5707963267948966, 0, 0);
                    local Position = p21.Position;
                    local Magnitude = (Value2.Position - Position).Magnitude;
                    local v25 = math.clamp(Magnitude / 2, 35, 140) * 2;
                    local Unit = (Value2.Position - Position).Unit;
                    local v26 = tick();
                    local _ = Ray.new;
                    local v27 = {};

                    for _, v in next, Value2.Parent:GetChildren() do
                        if v:IsA("BasePart") then
                            v27[#v27 + 1] = v;
                        end;
                    end;

                    local RaycastParams_new_ret = RaycastParams.new();
                    RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Include;
                    RaycastParams_new_ret.FilterDescendantsInstances = v27;
                    local v28 = 0;
                    local v29 = nil;
                    local v30 = 0;
                    local v31 = 0;

                    while Value2.Parent and (p21.Parent and (tick() - v26 < 8 and (v30 < Magnitude + 20 and hv.Value > 0))) do
                        local Position2 = p21.Position;
                        Unit = Unit:lerp((Value2.Position - Position).Unit * v25 * v28, 0.035);
                        v29 = workspace:Spherecast(Position2, 3, Unit, RaycastParams_new_ret);

                        if v29 then
                            break;
                        end;

                        p21.CFrame = CFrame.new(Position2 + Unit, Position2 + Unit * 2) * CFrame_Angles_ret * CFrame.Angles(0, v31, 0);
                        v30 = (p21.Position - Position).Magnitude;
                        v31 = v31 + v28 * 3.141592653589793 * 2;
                        v28 = step:Wait();
                    end;

                    if v29 and (v29.Instance and v29.Instance.Parent) then
                        local Humanoid = v29.Instance.Parent:FindFirstChild("Humanoid");

                        if v29.Instance.Parent.Name == player.Name and (Humanoid and (Humanoid.RootPart and Humanoid.Health > 0)) then
                            if Humanoid.RootPart:FindFirstChild("power") then
                                Humanoid.RootPart.power.Enabled = false;
                            end;

                            Humanoid:ChangeState(Enum.HumanoidStateType.FallingDown);
                            Humanoid.RootPart.AssemblyLinearVelocity = ((Vector3.new(Humanoid.RootPart.Position.X, 0, Humanoid.RootPart.Position.Z) - Vector3.new(Position.X, 0, Position.Z)).Unit + Vector3.new(0, 0.8, 0)) * (100 + math.random(-50, 50) / 20);
                            local RootPart = Humanoid.RootPart;
                            local math_random_ret = math.random(-15, 15);
                            local math_random_ret2 = math.random(-15, 15);
                            RootPart.AssemblyAngularVelocity = Vector3.new(math_random_ret, math_random_ret2, math.random(-15, 15));
                        end;
                    end;

                    hit1:Stop();
                    hit2:Play();
                    p21.Transparency = 1;
                    Highlight.Enabled = false;
                    VFX.Enabled = false;
                    PointLight.Enabled = false;
                    Trail.Enabled = false;
                    Plode:Emit(20);
                    debris:AddItem(p21, 2);

                    return;
                end;

                debris:AddItem(p21, 0);
            end;
        end);

        local function Minigame(p32) -- Line: 299
            -- upvalues: u14 (ref)
            local IceBlock = p32:WaitForChild("IceBlock", 10);

            if IceBlock and IceBlock:FindFirstChild("FrozenNoob") then
                local quests = player.Misc:WaitForChild("quests", 5);
                u14 = http:JSONDecode(quests.Value);

                if u14[script.Name] and (u14[script.Name][1] == 6 and (u14[script.Name][2] < 3 and u14[script.Name][2] ~= -1)) then
                    IceBlock.PrimaryPart.promptInteract.Enabled = true;

                    return;
                end;

                IceBlock:Destroy();
            end;
        end;

        workspace.ChildAdded:Connect(function(p33) -- Line: 311
            -- upvalues: Minigame (copy)
            if p33.Name == workspace.WorkspaceVals.mname.Value then
                Minigame(p33);
            end;
        end);
        local v34 = workspace:FindFirstChild(workspace.WorkspaceVals.mname.Value);

        if v34 then
            Minigame(v34);
        end;

        local Children = lobbyQuestStuff.Sets:WaitForChild("LetterBoard"):WaitForChild("board"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):GetChildren();
        local Frame = lobbyQuestStuff.Sets:WaitForChild("RewardBoard"):WaitForChild("board"):WaitForChild("SurfaceGui"):WaitForChild("Frame");
        local datetoday = game.Workspace.WorkspaceVals:WaitForChild("datetoday");

        if datetoday.year.Value == 0 then
            repeat
                wait(3);
            until datetoday.year.Value ~= 0;
        end;

        task.wait(1);

        for _, v in pairs(Children) do
            if v:IsA("ImageButton") then
                local u35 = {};
                local u36 = true;

                local function handleTweens(p37) -- Line: 339
                    -- upvalues: u35 (copy), v (copy)
                    if #u35 > 0 then
                        for _, v2 in pairs(u35) do
                            v2:Cancel();
                        end;

                        table.clear(u35);
                    end;

                    if p37 then
                        local l_tweenservice = tweenservice;
                        local robux = v.purchase.robux;
                        local TweenInfo_new_ret = TweenInfo.new(0.1);
                        local v38 = {
                            TextColor3 = Color3.new(0, 0.501961, 0)
                        };
                        table.insert(u35, l_tweenservice:Create(robux, TweenInfo_new_ret, v38));
                        local l_tweenservice2 = tweenservice;
                        local price = v.purchase.price;
                        local TweenInfo_new_ret2 = TweenInfo.new(0.1);
                        local v39 = {
                            TextColor3 = Color3.new(0, 0.501961, 0)
                        };
                        table.insert(u35, l_tweenservice2:Create(price, TweenInfo_new_ret2, v39));
                        local l_tweenservice3 = tweenservice;
                        local bauble = v.purchase.bauble;
                        local TweenInfo_new_ret3 = TweenInfo.new(0.1);
                        local v40 = {
                            ImageColor3 = Color3.new(0.74902, 0.74902, 0.74902)
                        };
                        table.insert(u35, l_tweenservice3:Create(bauble, TweenInfo_new_ret3, v40));
                        local l_tweenservice4 = tweenservice;
                        local reward = v.purchase.reward;
                        local TweenInfo_new_ret4 = TweenInfo.new(0.1);
                        local v41 = {
                            TextColor3 = Color3.new(0.74902, 0.74902, 0.74902)
                        };
                        table.insert(u35, l_tweenservice4:Create(reward, TweenInfo_new_ret4, v41));
                    else
                        local l_tweenservice = tweenservice;
                        local robux = v.purchase.robux;
                        local TweenInfo_new_ret = TweenInfo.new(0.1);
                        local v42 = {
                            TextColor3 = Color3.new(0, 0.666667, 0)
                        };
                        table.insert(u35, l_tweenservice:Create(robux, TweenInfo_new_ret, v42));
                        local l_tweenservice2 = tweenservice;
                        local price = v.purchase.price;
                        local TweenInfo_new_ret2 = TweenInfo.new(0.1);
                        local v43 = {
                            TextColor3 = Color3.new(0, 0.666667, 0)
                        };
                        table.insert(u35, l_tweenservice2:Create(price, TweenInfo_new_ret2, v43));
                        local l_tweenservice3 = tweenservice;
                        local bauble = v.purchase.bauble;
                        local TweenInfo_new_ret3 = TweenInfo.new(0.1);
                        local v44 = {
                            ImageColor3 = Color3.new(1, 1, 1)
                        };
                        table.insert(u35, l_tweenservice3:Create(bauble, TweenInfo_new_ret3, v44));
                        local l_tweenservice4 = tweenservice;
                        local reward = v.purchase.reward;
                        local TweenInfo_new_ret4 = TweenInfo.new(0.1);
                        local v45 = {
                            TextColor3 = Color3.new(1, 1, 1)
                        };
                        table.insert(u35, l_tweenservice4:Create(reward, TweenInfo_new_ret4, v45));
                    end;

                    coroutine.wrap(function() -- Line: 358
                        -- upvalues: u35 (ref)
                        for _, v2 in pairs(u35) do
                            v2:Play();
                        end;

                        task.wait(0.2);

                        for _, v2 in pairs(u35) do
                            v2:Cancel();
                        end;

                        table.clear(u35);
                    end)();
                end;

                v.MouseEnter:Connect(function() -- Line: 371
                    -- upvalues: v (copy), handleTweens (copy)
                    if v.purchase.Visible then
                        handleTweens(true);
                    end;
                end);
                v.MouseLeave:Connect(function() -- Line: 376
                    -- upvalues: v (copy), handleTweens (copy)
                    if v.purchase.Visible then
                        handleTweens(false);
                    end;
                end);
                v.MouseButton1Click:Connect(function() -- Line: 381
                    -- upvalues: v (copy), u36 (ref), handleTweens (copy)
                    if v.purchase.Visible then
                        local Value2 = player:WaitForChild("Misc"):WaitForChild("dailyletters26").Value;
                        local string_sub_ret = string.sub(v.Name, 4);
                        local v46 = tonumber(string_sub_ret);
                        local string_sub_ret2 = string.sub(v.Name, 4);
                        local v47 = tonumber(string_sub_ret2);

                        if string.sub(Value2, v46, v47) == "0" and u36 then
                            u36 = false;
                            handleTweens(false);
                            local extraStuff = workspace.REs.extraStuff;
                            local string_sub_ret3 = string.sub(v.Name, 4);
                            extraStuff:FireServer("purchaseletter", (tonumber(string_sub_ret3)));
                            task.wait(1);
                            u36 = true;
                        end;
                    end;
                end);
            end;
        end;

        local function updatePromptEligibility() -- Line: 393
            -- upvalues: u14 (ref), u15 (copy), datetoday (copy), Value (ref)
            u14 = http:JSONDecode(player.Misc.quests.Value);

            if not (u14 and u14[script.Name]) then
                local v48;

                if Value <= datetoday.day.Value then
                    v48 = datetoday.day.Value < Value + 12;
                else
                    v48 = false;
                end;

                u15.Enabled = v48;

                return;
            end;

            u14 = u14[script.Name];
            local v49;

            if Value <= datetoday.day.Value and datetoday.day.Value < Value + 12 then
                if u14[1] == datetoday.day.Value - Value and u14[2] == -1 then
                    v49 = true;
                elseif u14[1] == datetoday.day.Value - Value + 1 then
                    v49 = u14[2] ~= -1;
                else
                    v49 = false;
                end;
            else
                v49 = false;
            end;

            u15.Enabled = v49;
        end;

        local function updateLetterBoard() -- Line: 403
            -- upvalues: datetoday (copy), Value (ref), Children (copy)
            local Value2 = game.Workspace.WorkspaceVals.secstiltom.Value;
            local v50 = datetoday.day.Value - Value + 1;

            for _, v in pairs(Children) do
                if v:IsA("ImageButton") then
                    local string_sub_ret = string.sub(v.Name, 4);

                    if v50 < tonumber(string_sub_ret) then
                        local string_sub_ret2 = string.sub(v.Name, 4);

                        if tonumber(string_sub_ret2) == v50 + 1 then
                            local Value3 = player:WaitForChild("Misc"):WaitForChild("dailyletters26").Value;

                            if string.sub(Value3, v50 + 1, v50 + 1) == "0" then
                                v.check.Visible = false;
                                v.purchase.Visible = false;
                                v.release.bigtimer.Visible = false;
                                v.release.countdown.Text = string.format("%02d:%02d:%02d", math.floor(Value2 / 3600), math.floor(Value2 / 60) % 60, Value2 % 60);
                                v.release.countdown.Visible = true;
                                v.release.timer.Visible = true;
                                v.release.Visible = true;
                                v.ImageColor3 = Color3.new(0.501961, 0.501961, 0.501961);
                            else
                                v.purchase.Visible = false;
                                v.release.Visible = false;
                                v.release.bigtimer.Visible = false;
                                v.release.countdown.Text = "00:00:00";
                                v.release.countdown.Visible = true;
                                v.release.timer.Visible = true;
                                local Value4 = player:WaitForChild("Misc"):WaitForChild("dailyletters26").Value;

                                if string.sub(Value4, v50 + 1, v50 + 1) == "2" then
                                    v.check.ImageColor3 = Color3.new(0, 0.666667, 0);
                                else
                                    v.check.ImageColor3 = Color3.new(1, 0.882353, 0);
                                end;

                                v.check.Visible = true;
                                v.ImageColor3 = Color3.new(1, 1, 1);
                            end;
                        else
                            v.check.Visible = false;
                            v.purchase.Visible = false;
                            v.release.countdown.Visible = false;
                            v.release.countdown.Text = "00:00:00";
                            v.release.timer.Visible = false;
                            v.release.bigtimer.Visible = true;
                            v.release.Visible = true;
                            v.ImageColor3 = Color3.new(0.501961, 0.501961, 0.501961);
                        end;
                    else
                        local string_sub_ret2 = string.sub(v.Name, 4);
                        local Value3 = player:WaitForChild("Misc"):WaitForChild("dailyletters26").Value;

                        if string.sub(Value3, string_sub_ret2, string_sub_ret2) == "0" then
                            if tonumber(string_sub_ret2) == v50 then
                                v.check.Visible = false;
                                v.purchase.Visible = false;
                                v.release.Visible = false;
                                v.ImageColor3 = Color3.new(1, 1, 1);
                            else
                                v.check.Visible = false;
                                v.release.Visible = false;
                                v.purchase.Visible = true;
                                v.ImageColor3 = Color3.new(0.501961, 0.501961, 0.501961);
                            end;
                        else
                            v.purchase.Visible = false;
                            v.release.Visible = false;
                            local Value4 = player:WaitForChild("Misc"):WaitForChild("dailyletters26").Value;

                            if string.sub(Value4, string_sub_ret2, string_sub_ret2) == "2" then
                                v.check.ImageColor3 = Color3.new(0, 0.666667, 0);
                            else
                                v.check.ImageColor3 = Color3.new(1, 0.882353, 0);
                            end;

                            v.check.Visible = true;
                            v.ImageColor3 = Color3.new(1, 1, 1);
                        end;
                    end;
                end;
            end;
        end;

        local function updateRewardBoard() -- Line: 474
            -- upvalues: Frame (copy)
            local v51 = 0;

            for i = 1, 12 do
                local Value2 = player.Misc:WaitForChild("dailyletters26").Value;
                local v52;

                if string.sub(Value2, i, i) ~= "0" then
                    v51 = v51 + 1;
                    v52 = i;
                else
                    v52 = i;
                end;
            end;

            tweenservice:Create(Frame.Progress.ProgressGradient, TweenInfo.new(0.5), {
                Offset = Vector2.new(0, 0.5 - v51 / 12)
            }):Play();

            if Frame.Item1.ImageColor3 == Color3.new(0, 0, 0) and v51 >= 3 then
                tweenservice:Create(Frame.Item1, TweenInfo.new(0.5), {
                    ImageColor3 = Color3.new(1, 1, 1)
                }):Play();
            end;

            if Frame.Item2.ImageColor3 == Color3.new(0, 0, 0) and v51 >= 6 then
                tweenservice:Create(Frame.Item2, TweenInfo.new(0.5), {
                    ImageColor3 = Color3.new(1, 1, 1)
                }):Play();
            end;

            if Frame.Item3.ImageColor3 == Color3.new(0, 0, 0) and v51 >= 9 then
                tweenservice:Create(Frame.Item3, TweenInfo.new(0.5), {
                    ImageColor3 = Color3.new(1, 1, 1)
                }):Play();
            end;

            if Frame.Item4.ImageColor3 == Color3.new(0, 0, 0) and v51 == 12 then
                tweenservice:Create(Frame.Item4, TweenInfo.new(0.5), {
                    ImageColor3 = Color3.new(1, 1, 1)
                }):Play();
            end;
        end;

        local function updateQuestCompletionVisuals() -- Line: 497
            local completedLetterStuff = script:WaitForChild("stuff"):WaitForChild("completedLetterStuff");
            local v53 = {};

            for i = 1, string.len(player.Misc.dailyletters26.Value) do
                v53[i] = string.sub(player.Misc.dailyletters26.Value, i, i) ~= "0";
                local _ = i;
            end;

            if v53[1] and not game.Workspace.Lobby.QuestStuff:FindFirstChild("Snowman") then
                local v54 = completedLetterStuff:WaitForChild("Snowman"):Clone();
                v54.Parent = lobbyQuestStuff;
                v54.lowerbulb.Attachment.ParticleEmitter:Emit(40);
            end;

            local _ = v53[2];
            local _ = v53[3];
            local _ = v53[4];

            if v53[5] and not game.Workspace.Lobby.QuestStuff:FindFirstChild("RedElf") then
                local v55 = completedLetterStuff:WaitForChild("RedElf"):Clone();
                v55.Parent = lobbyQuestStuff;
                v55.tinsel:Emit(10);
            end;

            local _ = v53[6];
            local _ = v53[7];
            local _ = v53[8];
            local _ = v53[9];
            local _ = v53[10];
            local _ = v53[11];
            local _ = v53[12];
        end;

        updatePromptEligibility();
        updateRewardBoard();
        updateQuestCompletionVisuals();
        player.Misc:WaitForChild("quests"):GetPropertyChangedSignal("Value"):Connect(function() -- Line: 554
            -- upvalues: updatePromptEligibility (copy)
            updatePromptEligibility();
        end);
        player.Misc:WaitForChild("dailyletters26"):GetPropertyChangedSignal("Value"):Connect(function() -- Line: 557
            -- upvalues: updateLetterBoard (copy), updateRewardBoard (copy), updateQuestCompletionVisuals (copy)
            updateLetterBoard();
            updateRewardBoard();
            updateQuestCompletionVisuals();
        end);
        game.Workspace.WorkspaceVals:WaitForChild("secstiltom"):GetPropertyChangedSignal("Value"):Connect(function() -- Line: 562
            -- upvalues: updateLetterBoard (copy)
            updateLetterBoard();
        end);
    end,

    joinServerFunc = function(u56) -- Line: 566, Name: joinServerFunc
        -- upvalues: Value (copy)
        local Inventory = require(game.ReplicatedStorage.Inventory);
        local MiniModule = require(game.ServerScriptService:WaitForChild("MiniModule"));

        if not u56:WaitForChild("leaderstats", 5) then
            return;
        end;

        local Misc = u56:WaitForChild("Misc", 5);

        if not Misc then
            return;
        end;

        local quests = Misc:WaitForChild("quests", 5);

        if not quests then
            return;
        end;

        local checkloaded = u56:WaitForChild("checkloaded");

        repeat
            wait(0.1);
        until checkloaded.Value or not checkloaded.Parent;

        if not checkloaded.Parent then
            repeat
                wait(3);
            until checkloaded.Value or not checkloaded.Parent;
        end;

        local u57 = http:JSONDecode(quests.Value);
        local _ = u57[script.Name];
        local datetoday = game.Workspace.WorkspaceVals:WaitForChild("datetoday");

        if datetoday.year.Value == 0 then
            repeat
                wait(3);
            until datetoday.year.Value ~= 0;
        end;

        local function updateDailyLetter() -- Line: 596
            -- upvalues: u57 (ref), quests (copy), datetoday (copy), Value (ref)
            u57 = http:JSONDecode(quests.Value);

            if datetoday.year.Value == 2026 and (datetoday.month.Value == 12 and (Value <= datetoday.day.Value and datetoday.day.Value < Value + 12)) then
                if u57[script.Name] then
                    if u57[script.Name][1] ~= datetoday.day.Value - Value + 1 and datetoday.day.Value ~= Value then
                        u57[script.Name][1] = datetoday.day.Value - Value;
                        u57[script.Name][2] = -1;
                        u57[script.Name][3] = "[]";
                    end;
                elseif datetoday.day.Value == Value then
                    u57[script.Name] = nil;
                else
                    u57[script.Name] = { datetoday.day.Value - Value, -1, "[]" };
                end;
            elseif datetoday.day.Value < Value then
                u57[script.Name] = nil;
            elseif datetoday.day.Value >= Value + 12 then
                if u57[script.Name] then
                    u57[script.Name][1] = 12;
                    u57[script.Name][2] = -1;
                    u57[script.Name][3] = "[]";
                else
                    u57[script.Name] = { 12, -1, "[]" };
                end;
            end;

            quests.Value = http:JSONEncode(u57);
            u57 = http:JSONDecode(quests.Value);
        end;

        updateDailyLetter();
        datetoday.day:GetPropertyChangedSignal("Value"):Connect(function() -- Line: 632
            -- upvalues: updateDailyLetter (copy)
            updateDailyLetter();
        end);
        u56.Misc:WaitForChild("dailyletters26"):GetPropertyChangedSignal("Value"):Connect(function() -- Line: 636
            -- upvalues: u56 (copy), Inventory (copy), MiniModule (copy)
            local v58 = {};

            for i = 1, string.len(u56.Misc.dailyletters26.Value) do
                v58[i] = string.sub(u56.Misc.dailyletters26.Value, i, i);
                local _ = i;
            end;

            local v59 = 0;

            for _, v in pairs(v58) do
                if v ~= "0" then
                    v59 = v59 + 1;
                end;
            end;

            local v60 = {};

            if v59 >= 3 then
                table.insert(v60, "Christmas Letters");
            end;

            if v59 >= 6 then
                table.insert(v60, "Snowy Ferret");
            end;

            if v59 >= 9 then
                table.insert(v60, "Hot Chocolate Launcher");
            end;

            if v59 == 12 then
                table.insert(v60, "Melty");
            end;

            if #v60 > 0 then
                for _, v in pairs(v60) do
                    if not Inventory.getawarded(u56, v) then
                        local v61 = game.Workspace.WorkspaceVals.catalog[v];

                        if v61.cat.Value == "gear" then
                            Inventory.set(u56, v61.Name, "owned");
                        else
                            Inventory.set(u56, v61.Name, true);
                        end;

                        MiniModule.ObtainItem(u56, v61.Name);

                        if Inventory.getamount(u56, v61.Name) == 1 then
                            u56.Misc.alerto.Value = true;
                            game.ReplicatedStorage.newitem:FireClient(u56, v61.Name);
                        end;
                    end;
                end;
            end;

            local v62 = true;

            for _, v in pairs(v58) do
                if v ~= "1" then
                    v62 = false;
                    break;
                end;
            end;

            if v62 then
                Inventory.setbadge(u56, "The Twelve Letters of Christmas");
            end;
        end);
    end,

    Steps = {
        {
            data = "ItemChecklist,snowmanparts,Rebuild the snowman,3",
            reward = "baubles,50",
            hint = "Find 3 segments of the snowman around the lobby",
            npc = NPC,
            dialogue = {
                start = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "Today\'s letter is a request to spread Christmas cheer throughout the lobby by building a classic snowman, a simple task to start you off." } },
                mid = { { "Keep looking for the parts of the snowman, they are scattered throughout the lobby. Bring them back to me once you find them." } },
                finish = { { "That snowman looks wonderful! Great job." }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p63, p64) -- Line: 714, Name: trigger
            end,

            serverTriggerStart = function(p65, p66) -- Line: 719, Name: serverTriggerStart
                local Day1 = lobbyQuestStuff.Objects.letterLocs.Day1;
                local v67 = http:JSONDecode(p66[3]);

                if p66[1] == 1 and (p66[2] > -1 and p66[2] < 3) then
                    for i, v in ipairs(v67) do
                        if not v.Completed then
                            game.ServerStorage.SpawnItem:Fire(p65.Name, "Snowman Segment" .. i, "checklist", "big", {
                                attachment = nil,
                                position = Day1["l" .. i].Position,
                                endpos = Day1["l" .. i].Position,
                                requirements = {
                                    step = 1,
                                    max = 3,
                                    qid = script.Name,
                                    iid = i
                                }
                            });
                        end;
                    end;
                end;
            end
        },
        {
            data = "ItemMinigameCustom,Rotten Pumpkin,5",
            reward = "baubles,50",
            hint = "Find 5 Rotten Pumpkins in Minigames",
            npc = NPC,
            dialogue = {
                start = { { "Today\'s letter is a request to clean up some rotten pumpkins in minigames that were left over from Halloween. Clean up 5 of them." } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "Today\'s letter is a request to clean up some rotten pumpkins in minigames that were left over from Halloween. Go clean up 5 of them." } },
                mid = { { "Go clean up 5 rotten pumpkins in minigames." } },
                finish = { { "Blegh! Those pumpkins are foul! Thanks." }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p68, p69) -- Line: 754, Name: trigger
            end,

            alternativeStartCondition = function(p70) -- Line: 759, Name: alternativeStartCondition
                return p70:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,Hit 15 players with Snowballs,15",
            reward = "baubles,50",
            hint = "Hit 15 players using the Snowball gear in the Coin Shop",
            npc = NPC,
            dialogue = {
                start = { { "Today\'s letter is an attempt to get others involved into some Christmas festivities. Go and have a snowball fight with 15 people." } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "Today\'s letter is an attempt to get others involved into some Christmas festivities. Go and have a snowball fight with 15 people." } },
                mid = { { "Go hit 15 people with snowballs." } },
                finish = { { "Wow, you nailed some of those suckers! Great job!" }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p71, p72) -- Line: 786, Name: trigger
            end,

            alternativeStartCondition = function(p73) -- Line: 791, Name: alternativeStartCondition
                return p73:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,Win a Christmas map,1",
            reward = "baubles,50",
            hint = "Win any Christmas themed map",
            npc = NPC,
            dialogue = {
                start = { { "Today\'s letter involves getting yourself into the Christmas spirit, because you are important too! Go win any limited time Christmas map." } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "Today\'s letter involves getting yourself into the Christmas spirit, because you are important too! Go win any limited time Christmas map." } },
                mid = { { "Go win a limited time Christmas map. They are marked with a Christmas tree on their thumbnail." } },
                finish = { { "Hope you had some fun. You did great!" }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p74, p75) -- Line: 818, Name: trigger
            end,

            alternativeStartCondition = function(p76) -- Line: 823, Name: alternativeStartCondition
                return p76:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,Capture the lobby elf,1",
            reward = "baubles,50",
            hint = "Capture the Elf hiding around the lobby",
            npc = NPC,
            dialogue = {
                start = { { "Today\'s letter involves you capturing a mischevious little elf that has been causing chaos around the lobby recently. Go catch him." } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "Today\'s letter involves you capturing a mischevious little elf that has been causing chaos around the lobby recently. Go catch him." } },
                mid = { { "Go catch the lobby elf. He will keep trying to fly away when you find him but you will eventually tire him out." } },
                finish = { { "Great job hunting for that elf. I knew you wouldn\'t give up!" }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p77, p78) -- Line: 850, Name: trigger
            end,

            triggerStart = function(p79) -- Line: 855, Name: triggerStart
                if not (game.Workspace.Lobby.QuestStuff.Objects:FindFirstChild("RedElf") or (p79[1] ~= 5 or p79[2] == -1)) then
                    local u80 = script.stuff:WaitForChild("letterStuff"):WaitForChild("RedElf"):Clone();
                    local u81 = {};

                    for i = 1, 10 do
                        table.insert(u81, game.Workspace.Lobby.QuestStuff.Objects.letterLocs.Day5["l" .. i]);
                        local _ = i;
                    end;

                    u80.Parent = game.Workspace.Lobby.QuestStuff.Objects;
                    u80.FirstHint.FlashCircle.Enabled = true;
                    local v82 = u81[math.random(1, 4)];
                    u80.CFrame = v82.CFrame;
                    u80.tinsel:Emit(10);
                    table.remove(u81, table.find(u81, v82));
                    local u83 = 0;
                    local u84 = true;
                    u80.Touched:Connect(function(p85) -- Line: 875
                        -- upvalues: u84 (ref), u83 (ref), u80 (copy), u81 (copy)
                        if p85:IsDescendantOf(player.Character) and (player.Character.Humanoid.Health > 0 and (u84 and u83 < 4)) then
                            u84 = false;
                            u83 = u83 + 1;
                            u80.FirstHint.FlashCircle.Enabled = false;
                            u80.tinsel.Enabled = true;
                            local v86 = u80["Found" .. math.random(1, 3)];
                            v86:Play();
                            tweenservice:Create(u80, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                                CFrame = CFrame.new(u80.Position + Vector3.new(0, 5, 0), game.Workspace.Lobby.QuestStuff.Objects.letterLocs.Day5.lMid.Position)
                            }):Play();
                            task.wait(v86.TimeLength + 1);
                            local u87 = true;
                            coroutine.wrap(function() -- Line: 886
                                -- upvalues: u87 (ref), u80 (ref)
                                while u87 do
                                    local v88 = u80["Travel" .. math.random(1, 2)];
                                    v88:Play();
                                    task.wait(v88.TimeLength + math.random(1, 5) / 10);
                                end;
                            end)();
                            local v89 = (u80.Position - game.Workspace.Lobby.QuestStuff.Objects.letterLocs.Day5.lMid.Position).Magnitude / 25;
                            tweenservice:Create(u80, TweenInfo.new(v89, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                                Position = game.Workspace.Lobby.QuestStuff.Objects.letterLocs.Day5.lMid.Position
                            }):Play();
                            task.wait(v89);
                            local v90 = u81[math.random(1, #u81)];

                            if u83 >= 4 then
                                v90 = game.Workspace.Lobby.QuestStuff.Objects.letterLocs.Day5.lEnd;
                            end;

                            tweenservice:Create(u80, TweenInfo.new(0.5), {
                                CFrame = CFrame.new(u80.Position, v90.Position)
                            }):Play();
                            task.wait(0.5);
                            local v91 = (u80.Position - v90.Position).Magnitude / 25;
                            tweenservice:Create(u80, TweenInfo.new(v91, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                                Position = v90.Position
                            }):Play();
                            task.wait(v91);
                            tweenservice:Create(u80, TweenInfo.new(0.5), {
                                CFrame = v90.CFrame
                            }):Play();
                            u87 = false;
                            table.remove(u81, table.find(u81, v90));

                            if u83 >= 4 then
                                workspace.REs.extraStuff:FireServer("completeQuest", "ElfLetter1337");
                            end;

                            u80.tinsel.Enabled = false;
                            u84 = true;
                        end;
                    end);
                end;
            end,

            alternativeStartCondition = function(p92) -- Line: 921, Name: alternativeStartCondition
                return p92:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,Free 3 frozen noobs in Minigames,3",
            reward = "baubles,50",
            hint = "Free 3 frozen noobs in Minigames",
            npc = NPC,
            dialogue = {
                start = { { "Today\'s letter is a rescue mission. I need you to bring a fiery gear into minigames to free 3 frozen noobs encased in ice within minigames." } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "Today\'s letter is a rescue mission. I need you to bring a fiery gear into minigames to free 3 frozen noobs encased in ice within minigames." } },
                mid = { { "Free 3 frozen noobs in minigames. Make sure you bring something fiery with you to free them." } },
                finish = { { "You\'re a hero! I bet those noobs are very thankful." }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p93, p94) -- Line: 948, Name: trigger
            end,

            alternativeStartCondition = function(p95) -- Line: 953, Name: alternativeStartCondition
                return p95:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,X,1",
            reward = "baubles,50",
            hint = "X",
            npc = NPC,
            dialogue = {
                start = { { "X" } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "X" } },
                mid = { { "X" } },
                finish = { { "X" }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p96, p97) -- Line: 980, Name: trigger
            end,

            alternativeStartCondition = function(p98) -- Line: 985, Name: alternativeStartCondition
                return p98:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,X,1",
            reward = "baubles,50",
            hint = "X",
            npc = NPC,
            dialogue = {
                start = { { "X" } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "X" } },
                mid = { { "X" } },
                finish = { { "X" }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p99, p100) -- Line: 1012, Name: trigger
            end,

            alternativeStartCondition = function(p101) -- Line: 1017, Name: alternativeStartCondition
                return p101:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,X,1",
            reward = "baubles,50",
            hint = "X",
            npc = NPC,
            dialogue = {
                start = { { "X" } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "X" } },
                mid = { { "X" } },
                finish = { { "X" }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p102, p103) -- Line: 1044, Name: trigger
            end,

            alternativeStartCondition = function(p104) -- Line: 1049, Name: alternativeStartCondition
                return p104:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,X,1",
            reward = "baubles,50",
            hint = "X",
            npc = NPC,
            dialogue = {
                start = { { "X" } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "X" } },
                mid = { { "X" } },
                finish = { { "X" }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p105, p106) -- Line: 1076, Name: trigger
            end,

            alternativeStartCondition = function(p107) -- Line: 1081, Name: alternativeStartCondition
                return p107:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,X,1",
            reward = "baubles,50",
            hint = "X",
            npc = NPC,
            dialogue = {
                start = { { "X" } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "X" } },
                mid = { { "X" } },
                finish = { { "X" }, { "Come back tomorrow for the next letter!" } }
            },

            trigger = function(p108, p109) -- Line: 1108, Name: trigger
            end,

            alternativeStartCondition = function(p110) -- Line: 1113, Name: alternativeStartCondition
                return p110:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        },
        {
            data = "Interaction,bauble,X,1",
            reward = "baubles,50",
            hint = "X",
            npc = NPC,
            dialogue = {
                start = { { "X" } },
                start2 = { { "Greetings! The elves at the North Pole have taken on the initiative to fulfill holiday themed requests around the world to keep holiday spirit up." }, { "We are looking for help from others in order to complete the requests on these letters as quick as possible." }, { "Each day there will be 1 new letter posted that needs to be completed, please complete it before the day is over." }, { "X" } },
                mid = { { "X" } },
                finish = { { "X" } }
            },

            trigger = function(p111, p112) -- Line: 1139, Name: trigger
            end,

            alternativeStartCondition = function(p113) -- Line: 1144, Name: alternativeStartCondition
                return p113:WaitForChild("Misc"):WaitForChild("dailyletters26").Value == "000000000000";
            end
        }
    }
};