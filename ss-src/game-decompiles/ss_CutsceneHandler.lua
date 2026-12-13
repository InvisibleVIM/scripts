-- Decompiled with Potassium's decompiler.

local TweenService = game:GetService("TweenService");
local Players = game:GetService("Players");
local LocalPlayer = Players.LocalPlayer;
local ReplicatedStorage = game:GetService("ReplicatedStorage");
game:GetService("RunService");
script.Parent:WaitForChild("Animations");
local NightKeepers = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers");
local PlayCutscene1 = ReplicatedStorage:WaitForChild("Events"):WaitForChild("PlayCutscene1");
local GuiService = game:GetService("GuiService");
local string_sub_ret = string.sub(LocalPlayer.LocaleId, 1, 2);
local TurnOnSkipButton = ReplicatedStorage:WaitForChild("Events"):WaitForChild("TurnOnSkipButton");
local LocalPlayer2 = Players.LocalPlayer;

if not game.Players.LocalPlayer.Character then
    game.Players.LocalPlayer.CharacterAdded:wait();
end;

local u1 = false;
local Cutscene = workspace:WaitForChild("Cutscene");
local Cutscene1 = Cutscene:WaitForChild("Cutscene1");
local Cutscene2 = Cutscene:WaitForChild("Cutscene2");
local Cutscene3 = Cutscene:WaitForChild("Cutscene3");
local Cutscene4 = Cutscene:WaitForChild("Cutscene4");
Cutscene:WaitForChild("Cutscene5");
local Frame = workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui"):WaitForChild("Frame");
local Course = workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui"):WaitForChild("Course");
local workspace_CurrentCamera = workspace.CurrentCamera;
local u2 = workspace:WaitForChild("NoriMonster"):Clone();
u2:WaitForChild("Humanoid").WalkSpeed = 10;
u2.Parent = workspace;
u2:WaitForChild("HumanoidRootPart").CFrame = workspace:WaitForChild("Cutscene1StartMarker").CFrame;
local Animations = script.Parent:WaitForChild("Animations");
local Walk = Animations:WaitForChild("Walk");
u2:WaitForChild("Humanoid"):LoadAnimation(Walk):Play();

local function typewrite(p3, p4) -- Line: 45
    -- upvalues: u1 (ref), string_sub_ret (copy)
    local v5 = 0;

    for i = 1, #p4 do
        local v6;

        if u1 == false then
            p3.Text = string.sub(p4, 1, i);

            if string_sub_ret == "en" then
                task.wait(0.05);
                v6 = i;
            else
                v5 = v5 + 0.05;
                v6 = i;
            end;
        else
            v6 = i;
        end;
    end;

    if u1 == false and string_sub_ret ~= "en" then
        task.wait(v5);
    end;
end;

local function makeVisible() -- Line: 78
    -- upvalues: LocalPlayer2 (copy)
    for _, descendant in LocalPlayer2.Character:GetDescendants() do
        if descendant:IsA("MeshPart") then
            descendant.LocalTransparencyModifier = 0;
        end;
    end;
end;

local u7 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
    CFrame = Cutscene1:WaitForChild("P2").CFrame
});
local TweenInfo_new_ret = TweenInfo.new(25, Enum.EasingStyle.Linear);
local u8 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret, {
    CFrame = Cutscene1:WaitForChild("P16").CFrame
});
local u9 = false;
PlayCutscene1.OnClientEvent:Connect(function() -- Line: 106
    -- upvalues: LocalPlayer2 (copy), u9 (ref), TweenService (copy), workspace_CurrentCamera (copy), Cutscene1 (copy), TweenInfo_new_ret (copy), typewrite (copy), TurnOnSkipButton (copy), Frame (copy), Course (copy), u8 (copy), u2 (copy), ReplicatedStorage (copy), u1 (ref), GuiService (copy)
    local Frame2 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("Subtitles"):WaitForChild("Frame");
    LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("FeedbackBox"):WaitForChild("Frame");
    LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2");
    LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("OrdersTutorial");
    local TextLabel = Frame2:WaitForChild("TextLabel");
    local Waiting = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("Loading"):WaitForChild("Waiting");

    if u9 == false then
        LocalPlayer2.Character:WaitForChild("Humanoid").WalkSpeed = 0;
        local u10 = false;
        local v11 = TweenService:Create(LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2"), TweenInfo.new(2.5, Enum.EasingStyle.Sine), {
            Volume = 0
        });
        local u12 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            CFrame = Cutscene1:WaitForChild("P2").CFrame
        });
        local TweenInfo_new_ret2 = TweenInfo.new(10, Enum.EasingStyle.Linear);
        local u13 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret2, {
            CFrame = Cutscene1:WaitForChild("P4").CFrame
        });
        local u14 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(8, Enum.EasingStyle.Linear), {
            CFrame = Cutscene1:WaitForChild("P6").CFrame
        });
        local TweenInfo_new_ret3 = TweenInfo.new(6, Enum.EasingStyle.Linear);
        local u15 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret2, {
            CFrame = Cutscene1:WaitForChild("P8").CFrame
        });
        local u16 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret2, {
            CFrame = Cutscene1:WaitForChild("P10").CFrame
        });
        local u17 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Linear), {
            CFrame = Cutscene1:WaitForChild("P12").CFrame
        });
        local u18 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret3, {
            CFrame = Cutscene1:WaitForChild("P14").CFrame
        });
        local u19 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret, {
            CFrame = Cutscene1:WaitForChild("P18").CFrame
        });
        local u20 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret2, {
            CFrame = Cutscene1:WaitForChild("P20").CFrame
        });
        local u21 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret3, {
            CFrame = Cutscene1:WaitForChild("P21B").CFrame
        });
        local TweenInfo_new_ret4 = TweenInfo.new(10, Enum.EasingStyle.Linear);
        local u22 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret4, {
            CFrame = Cutscene1:WaitForChild("P23").CFrame
        });
        TweenInfo.new(4, Enum.EasingStyle.Sine);
        local u23 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret3, {
            CFrame = Cutscene1:WaitForChild("P24").CFrame
        });
        local u24 = TweenService:Create(workspace_CurrentCamera, TweenInfo_new_ret, {
            CFrame = Cutscene1:WaitForChild("P26").CFrame
        });
        local coroutine_create_ret = coroutine.create(function() -- Line: 143
            -- upvalues: u9 (ref), workspace_CurrentCamera (ref), TweenService (ref), Waiting (copy), LocalPlayer2 (ref), TweenInfo_new_ret4 (copy), Cutscene1 (ref), Frame2 (copy), typewrite (ref), TextLabel (copy), TurnOnSkipButton (ref), u12 (copy), Frame (ref), u17 (copy), u18 (copy), Course (ref), u8 (ref), u24 (copy), u2 (ref), u10 (ref)
            u9 = true;
            workspace_CurrentCamera.CameraType = Enum.CameraType.Scriptable;
            local TweenInfo_new_ret5 = TweenInfo.new(1, Enum.EasingStyle.Linear);
            local v25 = TweenService:Create(Waiting:WaitForChild("Waiting"), TweenInfo_new_ret5, {
                TextTransparency = 1
            });
            local v26 = TweenService:Create(Waiting:WaitForChild("Players"), TweenInfo_new_ret5, {
                TextTransparency = 1
            });
            local v27 = TweenService:Create(Waiting:WaitForChild("Tip"), TweenInfo_new_ret5, {
                BackgroundTransparency = 1
            });
            local v28 = TweenService:Create(Waiting:WaitForChild("Tip"):WaitForChild("TextLabel"), TweenInfo_new_ret5, {
                TextTransparency = 1
            });
            local Children = Waiting:WaitForChild("Dots"):GetChildren();
            TweenInfo.new(12, Enum.EasingStyle.Sine);
            local v29 = TweenService:Create(LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2"), TweenInfo.new(50, Enum.EasingStyle.Sine), {
                PlaybackSpeed = 0
            });
            local v30 = TweenService:Create(LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("drone1"), TweenInfo_new_ret4, {
                Volume = 0.2
            });
            local v31 = TweenService:Create(LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2"), TweenInfo.new(2.5, Enum.EasingStyle.Sine), {
                Volume = 0
            });
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P1").CFrame;
            v25:Play();
            v26:Play();
            v27:Play();
            v28:Play();

            for _, v in Children do
                TweenService:Create(v, TweenInfo_new_ret5, {
                    ImageTransparency = 1
                }):Play();
            end;

            task.wait(1.5);
            Frame2.Visible = true;
            task.wait();
            typewrite(TextLabel, "Hello chefs.");
            task.wait(1.5);
            TextLabel.Text = "";
            task.wait(0.5);
            typewrite(TextLabel, "Welcome to your group interview.");
            task.wait(1.5);
            TextLabel.Text = "";
            Waiting.Parent:WaitForChild("Active").Value = false;
            Waiting.Parent.Enabled = false;
            Frame2.Visible = false;

            if LocalPlayer2:WaitForChild("NewPlayer").Value == false then
                TurnOnSkipButton:Fire(1);
            end;

            LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2"):Play();
            u12:Play();
            task.wait(1.5);
            Frame:WaitForChild("TextLabel").Visible = false;
            Frame:WaitForChild("Yomoto").Visible = true;
            Frame2.Visible = true;
            typewrite(TextLabel, "I am Hiroshi Kimura.");
            task.wait(1.5);
            typewrite(TextLabel, "I started Moonlight Sushi 15 years ago.");
            task.wait(1.5);
            u12:Pause();
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P11").CFrame;
            u17:Play();
            Frame2.Visible = true;
            typewrite(TextLabel, "You\'re all here to interview for a coveted Chef position");
            task.wait(2);
            typewrite(TextLabel, "But we only hire the very best chefs.");
            task.wait(2);
            u17:Cancel();
            Frame2.Visible = false;
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P1").CFrame;
            u12:Play();
            task.wait(0.5);
            Frame2.Visible = true;
            typewrite(TextLabel, "To get the job, you\'ll need to successfully cook a 4 course meal");
            task.wait(2.5);
            Frame2.Visible = false;
            task.wait(0.5);
            u12:Cancel();
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P13").CFrame;
            u18:Play();
            Frame2.Visible = true;
            typewrite(TextLabel, "We have some special guests waiting to try your food in the dining room.");
            task.wait(2);
            Frame2.Visible = false;
            Frame2.Visible = true;
            Course.Visible = true;
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P15").CFrame;
            u8:Play();
            task.wait(0.5);
            Frame2.Visible = true;
            Course.Visible = true;
            typewrite(TextLabel, "For our first course, we\'re going to focus on the basics -- rice and nori!");
            Course:WaitForChild("1"):WaitForChild("Nori").Visible = true;
            Course:WaitForChild("1"):WaitForChild("Rice").Visible = true;
            task.wait(2);
            Course.Visible = false;
            typewrite(TextLabel, "Before we begin . . .");
            task.wait(1.5);
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P25").CFrame;
            v29:Play();
            u24:Play();
            Frame2.Visible = true;
            typewrite(TextLabel, "Our janitor has been feeling unwell.");
            LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("drone1"):Play();
            v30:Play();
            task.wait(2);
            typewrite(TextLabel, "So if you see him wandering the halls, stay away.");
            task.wait(3.7);
            Frame2.Visible = false;
            u2.Humanoid:MoveTo(workspace.Cutscene1NoriMarker.Position);
            v31:Play();
            task.wait(2.5);
            u24:Pause();
            u10 = true;
        end);
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkipCutscene").OnClientEvent:Connect(function(p32) -- Line: 313
            -- upvalues: u12 (copy), u13 (copy), u14 (copy), u15 (copy), u16 (copy), u17 (copy), u18 (copy), u8 (ref), u19 (copy), u20 (copy), u21 (copy), u22 (copy), u23 (copy), u24 (copy), u10 (ref), u1 (ref), Frame2 (copy), coroutine_create_ret (copy)
            if p32 == 1 then
                task.wait(1);
                u12:Cancel();
                u13:Cancel();
                u14:Cancel();
                u15:Cancel();
                u16:Cancel();
                u17:Cancel();
                u18:Cancel();
                u8:Cancel();
                u19:Cancel();
                u20:Cancel();
                u21:Cancel();
                u22:Cancel();
                u23:Cancel();
                u24:Cancel();
                u10 = true;
                u1 = true;
                Frame2.Visible = false;
                coroutine.close(coroutine_create_ret);
            end;
        end);
        coroutine.resume(coroutine_create_ret);

        while u10 == false do
            task.wait(0.1);
        end;

        u1 = false;
        v11:Play();
        workspace_CurrentCamera.CFrame = CFrame.lookAt(LocalPlayer2.Character:WaitForChild("HumanoidRootPart").Position, workspace:WaitForChild("Kitchen"):WaitForChild("Screen").Position);
        LocalPlayer2.CameraMode = Enum.CameraMode.LockFirstPerson;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Custom;
        TurnOnSkipButton:Fire(0);
        Frame2.Visible = true;

        if not game.Players.LocalPlayer.Character then
            game.Players.LocalPlayer.CharacterAdded:wait();
        end;

        GuiService.TouchControlsEnabled = true;
        LocalPlayer2.Character:WaitForChild("Humanoid").WalkSpeed = 21;
        typewrite(TextLabel, "Good luck chefs, let’s start the first course!");
        task.wait(2);
        Frame2.Visible = false;
        u2:Destroy();
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui").Enabled = false;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("TargetOrders").Enabled = true;
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("FinishedCutscene"):FireServer(1);
        Course:WaitForChild("1"):WaitForChild("Nori").Visible = false;
        Course:WaitForChild("1"):WaitForChild("Rice").Visible = false;
    end;
end);
local RoomOpenStart = Cutscene2:WaitForChild("RoomOpenStart");
local RoomOpenEnd = Cutscene2:WaitForChild("RoomOpenEnd");
local u33 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
    CFrame = RoomOpenEnd.CFrame
});
local Children = workspace:WaitForChild("Doors"):WaitForChild("FishFarm"):GetChildren();
local OscarTentacleCutscene = workspace:WaitForChild("FishFarm"):WaitForChild("OscarTentacles"):WaitForChild("OscarTentacleCutscene");
local OscarCutscene = Animations:WaitForChild("OscarCutscene");
local u34 = OscarTentacleCutscene:WaitForChild("Humanoid"):LoadAnimation(OscarCutscene);
local u35 = false;
ReplicatedStorage:WaitForChild("Events"):WaitForChild("PlayCutscene2").OnClientEvent:Connect(function() -- Line: 394
    -- upvalues: u1 (ref), u35 (ref), LocalPlayer2 (copy), TweenService (copy), Course (copy), workspace_CurrentCamera (copy), Cutscene2 (copy), makeVisible (copy), ReplicatedStorage (copy), GuiService (copy), Frame (copy), TurnOnSkipButton (copy), Cutscene1 (copy), u7 (copy), typewrite (copy), NightKeepers (copy), RoomOpenStart (copy), u33 (copy), Children (copy), u8 (copy), u34 (copy)
    u1 = false;

    if u35 == false then
        local u36 = false;
        local u37 = false;
        u35 = true;
        LocalPlayer2.Character:WaitForChild("Humanoid").WalkSpeed = 0;
        local u38 = TweenService:Create(LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2"), TweenInfo.new(2.5, Enum.EasingStyle.Sine), {
            Volume = 0
        });
        local Frame2 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("Subtitles"):WaitForChild("Frame");
        local Frame3 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("FeedbackBox"):WaitForChild("Frame");
        local menuMusic2 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2");
        LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("OrdersTutorial");
        local TextLabel = Frame2:WaitForChild("TextLabel");
        LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("Loading"):WaitForChild("Waiting");
        local Children2 = Course:WaitForChild("2"):GetChildren();
        local u39 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            CFrame = Cutscene2:WaitForChild("OctaviaEnd").CFrame
        });
        local v40 = TweenService:Create(menuMusic2, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            Volume = 0.5
        });
        makeVisible();
        Frame3.Visible = false;
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("CourseComplete"):Fire(1);
        GuiService.TouchControlsEnabled = false;
        LocalPlayer2.CameraMode = Enum.CameraMode.LockFirstPerson;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Scriptable;
        task.wait(1);
        workspace_CurrentCamera.CFrame = Cutscene2:WaitForChild("LeaderboardPosition").CFrame;
        task.wait(5);
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui").Enabled = true;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("TargetOrders").Enabled = false;
        Frame:WaitForChild("Yomoto").Visible = true;
        menuMusic2:Stop();
        menuMusic2.PlaybackSpeed = 0.875;
        menuMusic2.Volume = 0;
        menuMusic2:Play();
        v40:Play();
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("LeaderboardOpen"):Fire(1);
        task.wait(12.5);
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("LeaderboardClose"):Fire();
        task.wait(2);

        if LocalPlayer2:WaitForChild("NewPlayer").Value == false then
            TurnOnSkipButton:Fire(1);
        end;

        local coroutine_create_ret = coroutine.create(function() -- Line: 457
            -- upvalues: workspace_CurrentCamera (ref), Cutscene1 (ref), u7 (ref), Frame2 (copy), typewrite (ref), TextLabel (copy), NightKeepers (ref), menuMusic2 (copy), Course (ref), Children2 (copy), RoomOpenStart (ref), u33 (ref), Children (ref), TweenService (ref), u37 (ref), LocalPlayer2 (ref), u8 (ref), Cutscene2 (ref), u39 (copy), u38 (copy), u34 (ref), u36 (ref)
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P1").CFrame;
            u7:Play();
            Frame2.Visible = true;
            typewrite(TextLabel, "Well done chefs.");
            task.wait(2);
            u7:Cancel();
            Frame2.Visible = false;
            NightKeepers.Enabled = true;
            menuMusic2:Pause();
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("Active").Value = true;
            NightKeepers:WaitForChild("Boom"):Play();
            NightKeepers:WaitForChild("Theme"):Play();
            NightKeepers:WaitForChild("RadioStatic"):Play();
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Text").Visible = true;
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "Hello, we are the Night Keepers");
            task.wait(2);
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "You’re in serious danger.");
            task.wait(2);
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "There’s not much time to explain –");
            task.wait(1);
            NightKeepers:WaitForChild("RadioStatic").Volume = 0.6;
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 40;
            NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel").Text = "[WEAK SIGNAL]";
            task.wait(2);
            NightKeepers:WaitForChild("RadioStatic").Volume = 0.2;
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "You’re in the middle of an interdimensional –-");
            NightKeepers:WaitForChild("RadioStatic").Volume = 1;
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 0;
            task.wait(0.5);
            NightKeepers.Enabled = false;
            NightKeepers:WaitForChild("Text").Visible = false;
            NightKeepers:WaitForChild("RadioStatic"):Stop();
            NightKeepers:WaitForChild("Theme"):Stop();
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;
            menuMusic2:Resume();
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P1").CFrame;
            u7:Play();
            task.wait(0.5);
            task.wait(1);
            Course:WaitForChild("TextLabel").Text = "COURSE 2";

            for _, v in Children2 do
                v.Visible = true;
            end;

            Course.Visible = true;
            Frame2.Visible = true;
            typewrite(TextLabel, "For our second course, we want to see how you prepare fish.");
            task.wait(2);
            workspace_CurrentCamera.CFrame = RoomOpenStart.CFrame;
            u33:Play();

            for _, v in Children do
                local v41 = v;

                for _, child in v:GetChildren() do
                    if child.Name == "StatusLight" then
                        child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
                    end;
                end;

                local v42 = {
                    CFrame = v41.CFrame * CFrame.new(v41.Size.X, 0, 0)
                };
                local v43 = TweenService:Create(v41, TweenInfo.new(5, Enum.EasingStyle.Sine), v42);
                v41:WaitForChild("Beep"):Play();
                task.wait(0.5);
                v43:Play();
                v41:WaitForChild("Open"):Play();
            end;

            u37 = true;
            Course.Visible = false;
            typewrite(TextLabel, "You can find all the fish you need in our Fish Farm");
            task.wait(2);
            typewrite(TextLabel, "Its doors are now open.");
            task.wait(2);

            if LocalPlayer2:WaitForChild("Difficulty").Value == "Hard" then
                workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P15").CFrame;
                u8:Play();
                task.wait(0.5);
                typewrite(TextLabel, "We\'ll also be testing your time management skills.");
                task.wait(2);
                typewrite(TextLabel, "From now on, you may have multiple orders at once.");
                task.wait(3);
                typewrite(TextLabel, "Oh! One more thing about the Fish Farm...");
                task.wait(2);
                u8:Cancel();
            end;

            workspace_CurrentCamera.CFrame = Cutscene2:WaitForChild("OctaviaStart").CFrame;
            u39:Play();
            typewrite(TextLabel, "It\'s undergoing a...renovation");
            task.wait(2);
            typewrite(TextLabel, "Just don\'t touch the water . . .");
            task.wait(3);
            u38:Play();
            Frame2.Visible = false;
            u34:Play();
            task.wait(1);
            u36 = true;
        end);
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkipCutscene").OnClientEvent:Connect(function(p44) -- Line: 611
            -- upvalues: u7 (ref), u33 (ref), u8 (ref), u39 (copy), u38 (copy), Frame2 (copy), NightKeepers (ref), u37 (ref), Children (ref), TweenService (ref), u36 (ref), u1 (ref), coroutine_create_ret (copy)
            if p44 == 2 then
                task.wait(1);
                u7:Cancel();
                u33:Cancel();
                u8:Cancel();
                u39:Cancel();
                u38:Play();
                Frame2.Visible = false;
                NightKeepers.Enabled = false;
                NightKeepers:WaitForChild("Text").Visible = false;
                NightKeepers:WaitForChild("RadioStatic"):Stop();
                NightKeepers:WaitForChild("Theme"):Stop();
                NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;

                if u37 == false then
                    for _, v in Children do
                        local v45 = v;

                        for _, child in v:GetChildren() do
                            if child.Name == "StatusLight" then
                                child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
                            end;
                        end;

                        local v46 = {
                            CFrame = v45.CFrame * CFrame.new(v45.Size.X, 0, 0)
                        };
                        TweenService:Create(v45, TweenInfo.new(5, Enum.EasingStyle.Sine), v46):Play();
                    end;
                end;

                u36 = true;
                u1 = true;
                Frame2.Visible = false;
                coroutine.close(coroutine_create_ret);
            end;
        end);
        coroutine.resume(coroutine_create_ret);

        while u36 == false do
            task.wait(0.1);
        end;

        if not game.Players.LocalPlayer.Character then
            game.Players.LocalPlayer.CharacterAdded:wait();
        end;

        GuiService.TouchControlsEnabled = true;
        LocalPlayer2.Character:WaitForChild("Humanoid").WalkSpeed = 21;
        TurnOnSkipButton:Fire(0);
        workspace_CurrentCamera.CFrame = CFrame.lookAt(LocalPlayer2.Character:WaitForChild("HumanoidRootPart").Position, workspace:WaitForChild("Kitchen"):WaitForChild("Screen").Position);
        LocalPlayer2.CameraMode = Enum.CameraMode.LockFirstPerson;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Custom;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui").Enabled = false;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("TargetOrders").Enabled = true;
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("FinishedCutscene"):FireServer(2);

        for _, v in Children2 do
            v.Visible = false;
        end;
    end;
end);
local Children2 = workspace:WaitForChild("Doors"):WaitForChild("Garden"):GetChildren();
local Ivy = workspace:WaitForChild("Garden"):WaitForChild("Rooms"):WaitForChild("Room1"):WaitForChild("OldSpawner"):WaitForChild("Ivy");
local IvyReveal = Animations:WaitForChild("IvyReveal");
local u47 = Ivy:WaitForChild("Humanoid"):LoadAnimation(IvyReveal);
local u48 = false;
ReplicatedStorage:WaitForChild("Events"):WaitForChild("PlayCutscene3").OnClientEvent:Connect(function() -- Line: 707
    -- upvalues: u48 (ref), u1 (ref), LocalPlayer2 (copy), TweenService (copy), workspace_CurrentCamera (copy), Cutscene3 (copy), Course (copy), makeVisible (copy), ReplicatedStorage (copy), GuiService (copy), Frame (copy), TurnOnSkipButton (copy), Cutscene1 (copy), u7 (copy), typewrite (copy), Children2 (copy), NightKeepers (copy), u47 (copy)
    if u48 == false then
        u1 = false;
        u48 = true;
        LocalPlayer2.Character:WaitForChild("Humanoid").WalkSpeed = 0;
        local u49 = false;
        local u50 = false;
        local Frame2 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("Subtitles"):WaitForChild("Frame");
        local Frame3 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("FeedbackBox"):WaitForChild("Frame");
        local menuMusic2 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2");
        LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("OrdersTutorial");
        local TextLabel = Frame2:WaitForChild("TextLabel");
        LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("Loading"):WaitForChild("Waiting");
        local u51 = TweenService:Create(LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2"), TweenInfo.new(2.5, Enum.EasingStyle.Sine), {
            Volume = 0
        });
        local u52 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(5, Enum.EasingStyle.Sine), {
            CFrame = Cutscene3:WaitForChild("RotationBoardEnd").CFrame
        });
        local u53 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            CFrame = Cutscene3:WaitForChild("RoomOpenEnd").CFrame
        });
        local u54 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(20, Enum.EasingStyle.Sine), {
            CFrame = Cutscene3:WaitForChild("SparrowReveal").CFrame
        });
        local SlidingDoor = workspace:WaitForChild("Garden"):WaitForChild("Rooms"):WaitForChild("Room1"):WaitForChild("SlidingDoor");
        local Children3 = Course:WaitForChild("3"):GetChildren();
        local SlidingDoorClosed = workspace:WaitForChild("Garden"):WaitForChild("Rooms"):WaitForChild("Room1"):WaitForChild("SlidingDoorClosed");
        local u55 = TweenService:Create(SlidingDoor, TweenInfo.new(0.5, Enum.EasingStyle.Sine), {
            CFrame = SlidingDoorClosed.CFrame
        });
        makeVisible();
        Frame3.Visible = false;
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("CourseComplete"):Fire(2);
        GuiService.TouchControlsEnabled = false;
        LocalPlayer2.CameraMode = Enum.CameraMode.Classic;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Scriptable;
        task.wait(1);
        workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("LeaderboardCamera").CFrame;
        task.wait(5);
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui").Enabled = true;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("TargetOrders").Enabled = false;
        Frame:WaitForChild("Yomoto").Visible = true;
        menuMusic2:Stop();
        menuMusic2.PlaybackSpeed = 0.75;
        menuMusic2.Volume = 0;
        local v56 = TweenService:Create(menuMusic2, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            Volume = 0.5
        });
        menuMusic2:Play();
        v56:Play();
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("LeaderboardOpen"):Fire(2);
        task.wait(12.5);
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("LeaderboardClose"):Fire();
        task.wait(2);
        local coroutine_create_ret = coroutine.create(function() -- Line: 770
            -- upvalues: LocalPlayer2 (ref), TurnOnSkipButton (ref), workspace_CurrentCamera (ref), Cutscene1 (ref), u7 (ref), Frame2 (copy), typewrite (ref), TextLabel (copy), Course (ref), Children3 (copy), Cutscene3 (ref), u53 (copy), Children2 (ref), TweenService (ref), u50 (ref), u52 (copy), NightKeepers (ref), menuMusic2 (copy), u54 (copy), SlidingDoor (copy), u51 (copy), u47 (ref), u49 (ref)
            if LocalPlayer2:WaitForChild("NewPlayer").Value == false then
                TurnOnSkipButton:Fire(1);
            end;

            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P1").CFrame;
            u7:Play();
            Frame2.Visible = true;
            typewrite(TextLabel, "Another course complete, good work.");
            task.wait(2);
            task.wait(0.5);
            Course:WaitForChild("TextLabel").Text = "COURSE 3";

            for _, v in Children3 do
                v.Visible = true;
            end;

            Course.Visible = true;
            typewrite(TextLabel, "For our third course, we want to add vegetables");
            task.wait(2);
            typewrite(TextLabel, "Luckily, we have our own vegetable garden too");
            workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("RoomOpenStart").CFrame;
            Course.Visible = false;
            u53:Play();

            for _, v in Children2 do
                local v57 = v;

                for _, child in v:GetChildren() do
                    if child.Name == "StatusLight" then
                        child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
                    end;
                end;

                local v58 = {
                    CFrame = v57.CFrame * CFrame.new(v57.Size.X, 0, 0)
                };
                local v59 = TweenService:Create(v57, TweenInfo.new(5, Enum.EasingStyle.Sine), v58);
                v57:WaitForChild("Beep"):Play();
                task.wait(0.5);
                v59:Play();
                v57:WaitForChild("Open"):Play();
            end;

            u50 = true;
            task.wait(2);
            typewrite(TextLabel, "Which you can now access");
            task.wait(2);
            u53:Cancel();
            local OldSpawner = workspace:WaitForChild("Garden"):WaitForChild("Rooms"):WaitForChild("Room2"):WaitForChild("OldSpawner");
            workspace:WaitForChild("Garden"):WaitForChild("Sign"):WaitForChild("FrontSign"):WaitForChild("Frame"):WaitForChild("RotationTimer"):WaitForChild("Time").Text = "00:10";
            workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("RotationBoardStart").CFrame;
            u52:Play();
            typewrite(TextLabel, "We rotate our plants through 4 stations.");
            workspace:WaitForChild("Garden"):WaitForChild("Sign"):WaitForChild("FrontSign"):WaitForChild("Frame"):WaitForChild("RotationTimer"):WaitForChild("Time").Text = "00:09";
            task.wait(0.5);
            workspace:WaitForChild("Garden"):WaitForChild("Sign"):WaitForChild("FrontSign"):WaitForChild("Frame"):WaitForChild("RotationTimer"):WaitForChild("Time").Text = "00:08";
            u52:Cancel();
            workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("Station1").CFrame;
            task.wait(0.5);
            workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("Station2").CFrame;
            task.wait(0.5);
            workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("Station3").CFrame;
            task.wait(0.5);
            workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("Station4").CFrame;
            task.wait(0.5);
            workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("SunRoom").CFrame;
            task.wait(0.5);
            local v60 = TweenService:Create(OldSpawner, TweenInfo.new(5, Enum.EasingStyle.Sine), {
                CFrame = OldSpawner.Parent:WaitForChild("Position2").CFrame
            });
            local u61 = TweenService:Create(OldSpawner, TweenInfo.new(5, Enum.EasingStyle.Sine), {
                CFrame = OldSpawner.Parent:WaitForChild("Position4").CFrame
            });
            v60:Play();
            typewrite(TextLabel, "This state of the art tech ensures we grow the happiest plants possible.");
            v60.Completed:Connect(function() -- Line: 865
                -- upvalues: u61 (copy)
                u61:Play();
            end);
            task.wait(1);
            Frame2.Visible = false;
            NightKeepers.Enabled = true;
            menuMusic2:Pause();
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("Active").Value = true;
            NightKeepers:WaitForChild("Boom"):Play();
            NightKeepers:WaitForChild("Theme"):Play();
            NightKeepers:WaitForChild("RadioStatic"):Play();
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Text").Visible = true;
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "Kimura is not who he appears to be.");
            task.wait(2);
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "He\'s harvesting and selling mutant--");
            task.wait(0.2);
            NightKeepers:WaitForChild("RadioStatic").Volume = 0.6;
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 20;
            NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel").Text = "[WEAK SIGNAL]";
            task.wait(2);
            NightKeepers:WaitForChild("RadioStatic").Volume = 0.6;
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 20;
            NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel").Text = "[WEAK SIGNAL]";
            task.wait(1);
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "You need to get out of there");
            NightKeepers:WaitForChild("RadioStatic").Volume = 1;
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 0;
            task.wait(0.5);
            NightKeepers.Enabled = false;
            NightKeepers:WaitForChild("Text").Visible = false;
            NightKeepers:WaitForChild("RadioStatic"):Stop();
            NightKeepers:WaitForChild("Theme"):Stop();
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;
            menuMusic2:Resume();
            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P1").CFrame;
            u7:Play();
            Frame2.Visible = true;
            typewrite(TextLabel, "A couple of PSAs before we begin.");
            task.wait(2);
            typewrite(TextLabel, "We seem to have some leaky pipes.");
            task.wait(2);
            typewrite(TextLabel, "So watch where you step.");
            task.wait(2);
            typewrite(TextLabel, "Finally...");
            task.wait(0.5);
            workspace_CurrentCamera.CFrame = Cutscene3:WaitForChild("Station1").CFrame;
            u54:Play();
            typewrite(TextLabel, "Keep an eye out for our horticulturist.");
            task.wait(2);
            typewrite(TextLabel, "She loves radishes, maybe a little too much...");
            task.wait(2);
            typewrite(TextLabel, "Avoid the radishes and you should be fine.");
            local SlidingDoorOpen = workspace:WaitForChild("Garden"):WaitForChild("Rooms"):WaitForChild("Room1"):WaitForChild("SlidingDoorOpen");
            TweenService:Create(SlidingDoor, TweenInfo.new(5, Enum.EasingStyle.Sine), {
                CFrame = SlidingDoorOpen.CFrame
            }):Play();
            u51:Play();
            task.wait(0.8);
            u47:Play();
            task.wait(2);
            u49 = true;
        end);
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkipCutscene").OnClientEvent:Connect(function(p62) -- Line: 965
            -- upvalues: u7 (ref), u53 (copy), u52 (copy), u54 (copy), u51 (copy), Frame2 (copy), NightKeepers (ref), u50 (ref), Children2 (ref), TweenService (ref), u55 (copy), u49 (ref), u1 (ref), coroutine_create_ret (copy)
            if p62 == 3 then
                task.wait(1);
                u7:Cancel();
                u53:Cancel();
                u52:Cancel();
                u54:Cancel();
                u51:Play();
                Frame2.Visible = false;
                NightKeepers.Enabled = false;
                NightKeepers:WaitForChild("Text").Visible = false;
                NightKeepers:WaitForChild("RadioStatic"):Stop();
                NightKeepers:WaitForChild("Theme"):Stop();
                NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;

                if u50 == false then
                    for _, v in Children2 do
                        local v63 = v;

                        for _, child in v:GetChildren() do
                            if child.Name == "StatusLight" then
                                child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
                            end;
                        end;

                        local v64 = {
                            CFrame = v63.CFrame * CFrame.new(v63.Size.X, 0, 0)
                        };
                        TweenService:Create(v63, TweenInfo.new(5, Enum.EasingStyle.Sine), v64):Play();
                    end;
                end;

                u55:Play();
                u49 = true;
                u1 = true;
                Frame2.Visible = false;
                coroutine.close(coroutine_create_ret);
            end;
        end);
        coroutine.resume(coroutine_create_ret);

        while u49 == false do
            task.wait(0.1);
        end;

        TurnOnSkipButton:Fire(0);
        Frame2.Visible = false;

        if not game.Players.LocalPlayer.Character then
            game.Players.LocalPlayer.CharacterAdded:wait();
        end;

        LocalPlayer2.Character:WaitForChild("Humanoid").WalkSpeed = 21;
        GuiService.TouchControlsEnabled = true;
        workspace_CurrentCamera.CFrame = CFrame.lookAt(LocalPlayer2.Character:WaitForChild("HumanoidRootPart").Position, workspace:WaitForChild("Kitchen"):WaitForChild("Screen").Position);
        LocalPlayer2.CameraMode = Enum.CameraMode.LockFirstPerson;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Custom;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui").Enabled = false;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("TargetOrders").Enabled = true;
        u54:Cancel();
        task.wait();
        SlidingDoor.CFrame = workspace:WaitForChild("Garden"):WaitForChild("Rooms"):WaitForChild("Room1"):WaitForChild("SlidingDoorClosed").CFrame;
        u55:Play();
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("FinishedCutscene"):FireServer(3);

        for _, v in Children3 do
            v.Visible = false;
        end;
    end;
end);
local Children3 = workspace:WaitForChild("Doors"):WaitForChild("SludgeRoom"):GetChildren();
local u65 = false;
ReplicatedStorage:WaitForChild("Events"):WaitForChild("PlayCutscene4").OnClientEvent:Connect(function() -- Line: 1068
    -- upvalues: u65 (ref), u1 (ref), LocalPlayer2 (copy), TweenService (copy), workspace_CurrentCamera (copy), Cutscene4 (copy), makeVisible (copy), ReplicatedStorage (copy), GuiService (copy), Frame (copy), TurnOnSkipButton (copy), Cutscene1 (copy), u7 (copy), typewrite (copy), Course (copy), Children3 (copy), NightKeepers (copy)
    if u65 == false then
        u65 = true;
        u1 = false;
        LocalPlayer2.Character:WaitForChild("Humanoid").WalkSpeed = 0;
        local u66 = false;
        local Frame2 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("Subtitles"):WaitForChild("Frame");
        local Frame3 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("FeedbackBox"):WaitForChild("Frame");
        local menuMusic2 = LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2");
        LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("OrdersTutorial");
        local TextLabel = Frame2:WaitForChild("TextLabel");
        LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("Loading"):WaitForChild("Waiting");
        local u67 = TweenService:Create(LocalPlayer2:WaitForChild("PlayerGui"):WaitForChild("menuMusic2"), TweenInfo.new(2.5, Enum.EasingStyle.Sine), {
            Volume = 0
        });
        local u68 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(12, Enum.EasingStyle.Sine), {
            CFrame = Cutscene4:WaitForChild("ProcessingEnd").CFrame
        });
        local u69 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            CFrame = Cutscene4:WaitForChild("ObservationEnd").CFrame
        });
        local u70 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(15, Enum.EasingStyle.Sine), {
            CFrame = Cutscene4:WaitForChild("BarrelsEnd").CFrame
        });
        local u71 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            CFrame = Cutscene4:WaitForChild("MachineEnd").CFrame
        });
        local u72 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            CFrame = Cutscene4:WaitForChild("LeverEnd").CFrame
        });
        local u73 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            CFrame = Cutscene4:WaitForChild("FlyEnd").CFrame
        });
        local FlyBlob = workspace:WaitForChild("Chase"):WaitForChild("FlyBlob");
        local Descendants = FlyBlob:GetDescendants();
        local FlyElevator = script.Parent:WaitForChild("Animations"):WaitForChild("FlyElevator");
        local u74 = FlyBlob:WaitForChild("Humanoid"):LoadAnimation(FlyElevator);
        local u75 = TweenService:Create(FlyBlob:WaitForChild("HumanoidRootPart"):WaitForChild("Chant"), TweenInfo.new(2, Enum.EasingStyle.Sine), {
            Volume = 0
        });
        local u76 = false;
        makeVisible();
        Frame3.Visible = false;
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("CourseComplete"):Fire(3);
        GuiService.TouchControlsEnabled = false;
        LocalPlayer2.CameraMode = Enum.CameraMode.Classic;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Scriptable;
        task.wait(1);
        workspace_CurrentCamera.CFrame = Cutscene4:WaitForChild("LeaderboardCamera").CFrame;
        task.wait(5);
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui").Enabled = true;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("TargetOrders").Enabled = false;
        Frame:WaitForChild("Yomoto").Visible = true;
        menuMusic2:Stop();
        menuMusic2.PlaybackSpeed = 0.55;
        menuMusic2.Volume = 0;
        local v77 = TweenService:Create(menuMusic2, TweenInfo.new(10, Enum.EasingStyle.Sine), {
            Volume = 0.5
        });
        menuMusic2:Play();
        v77:Play();
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("LeaderboardOpen"):Fire(3);
        task.wait(12.5);
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("LeaderboardClose"):Fire();
        task.wait(2);
        local coroutine_create_ret = coroutine.create(function() -- Line: 1131
            -- upvalues: LocalPlayer2 (ref), TurnOnSkipButton (ref), workspace_CurrentCamera (ref), Cutscene1 (ref), u7 (ref), Frame2 (copy), typewrite (ref), TextLabel (copy), Course (ref), Cutscene4 (ref), u68 (copy), Children3 (ref), TweenService (ref), u76 (ref), u69 (copy), u70 (copy), NightKeepers (ref), menuMusic2 (copy), u71 (copy), u72 (copy), Descendants (copy), u73 (copy), u74 (copy), FlyBlob (copy), u67 (copy), u75 (copy), u66 (ref)
            if LocalPlayer2:WaitForChild("NewPlayer").Value == false then
                TurnOnSkipButton:Fire(1);
            end;

            workspace_CurrentCamera.CFrame = Cutscene1:WaitForChild("P1").CFrame;
            u7:Play();
            Frame2.Visible = true;
            typewrite(TextLabel, "Three courses down, one left.");
            task.wait(2);
            Course:WaitForChild("TextLabel").Text = "COURSE 4";
            local Children4 = Course:WaitForChild("4"):GetChildren();
            Course.Visible = true;
            typewrite(TextLabel, "For our fourth course, we are going to add our secret ingredient.");

            for _, v in Children4 do
                v.Visible = true;
            end;

            task.wait(3);
            workspace_CurrentCamera.CFrame = Cutscene4:WaitForChild("ProcessingStart").CFrame;
            u68:Play();

            for _, v in Children3 do
                local v78 = v;

                for _, child in v:GetChildren() do
                    if child.Name == "StatusLight" then
                        child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
                    end;
                end;

                local v79 = {
                    CFrame = v78.CFrame * CFrame.new(v78.Size.X, 0, 0)
                };
                local v80 = TweenService:Create(v78, TweenInfo.new(5, Enum.EasingStyle.Sine), v79);
                v78:WaitForChild("Beep"):Play();
                task.wait(0.5);
                v80:Play();
                v78:WaitForChild("Open"):Play();
            end;

            u76 = true;
            typewrite(TextLabel, "You can find it in our Processing room.");
            task.wait(4);
            u68:Cancel();
            workspace_CurrentCamera.CFrame = Cutscene4:WaitForChild("ObservationStart").CFrame;
            u69:Play();
            typewrite(TextLabel, "It’s the most delicious ingredient on the planet. ");
            task.wait(3);

            for _, child in Cutscene4:WaitForChild("Lights"):GetChildren() do
                child:WaitForChild("SpotLight").Enabled = true;
            end;

            task.wait(0.15);
            workspace_CurrentCamera.CFrame = Cutscene4:WaitForChild("BarrelsStart").CFrame;
            u70:Play();
            typewrite(TextLabel, "It\'s so good, we sell hundreds of barrels of it every month.");
            task.wait(2);
            Frame2.Visible = false;
            NightKeepers.Enabled = true;
            NightKeepers:WaitForChild("RadioStatic").Volume = 0.2;
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;
            menuMusic2:Pause();
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("Active").Value = true;
            NightKeepers:WaitForChild("Boom"):Play();
            NightKeepers:WaitForChild("Theme"):Play();
            NightKeepers:WaitForChild("RadioStatic"):Play();
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
            task.wait(0.5);
            NightKeepers:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
            task.wait(0.5);
            NightKeepers:WaitForChild("Text").Visible = true;
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "We’ve gotten limited access to the Moonlight Sushi systems");
            task.wait(2);
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "We’re attempting to find you an escape route");
            task.wait(2);
            typewrite(NightKeepers:WaitForChild("Text"):WaitForChild("TextLabel"), "Stay alive until we figure it out.");
            task.wait(1);
            NightKeepers:WaitForChild("RadioStatic").Volume = 1;
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 0;
            task.wait(0.5);
            NightKeepers.Enabled = false;
            NightKeepers:WaitForChild("Text").Visible = false;
            NightKeepers:WaitForChild("RadioStatic"):Stop();
            NightKeepers:WaitForChild("Theme"):Stop();
            NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;
            menuMusic2:Resume();
            workspace_CurrentCamera.CFrame = Cutscene4:WaitForChild("MachineStart").CFrame;
            u71:Play();
            Frame2.Visible = true;
            typewrite(TextLabel, "We process it using this one of a kind machine");
            task.wait(3);
            workspace_CurrentCamera.CFrame = Cutscene4:WaitForChild("LeverStart").CFrame;

            for _, child in Cutscene4:WaitForChild("Lights"):GetChildren() do
                child:WaitForChild("SpotLight").Enabled = false;
            end;

            u72:Play();
            typewrite(TextLabel, "To produce our special ingredient, pull this lever.");
            task.wait(2);
            typewrite(TextLabel, "Once it\'s processed, just put it on your plate.");
            task.wait(2);

            for _, v in Descendants do
                if (v:IsA("BasePart") or v:IsA("MeshPart")) and v.Name ~= "HumanoidRootPart" then
                    v.Transparency = 0;
                end;
            end;

            workspace_CurrentCamera.CFrame = Cutscene4:WaitForChild("FlyStart").CFrame;
            u73:Play();
            typewrite(TextLabel, "Don\'t let our security team see you though.");
            u74:Play();
            u74:AdjustSpeed(2);
            FlyBlob:WaitForChild("HumanoidRootPart"):WaitForChild("Chant"):Play();
            task.wait(2);
            u67:Play();
            u75:Play();
            task.wait(1);
            u66 = true;
        end);
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkipCutscene").OnClientEvent:Connect(function(p81) -- Line: 1301
            -- upvalues: u7 (ref), u68 (copy), u69 (copy), u70 (copy), u71 (copy), u72 (copy), u73 (copy), u67 (copy), u75 (copy), Frame2 (copy), NightKeepers (ref), u76 (ref), Children3 (ref), TweenService (ref), u66 (ref), u1 (ref), coroutine_create_ret (copy)
            if p81 == 4 then
                task.wait(1);
                u7:Cancel();
                u68:Cancel();
                u69:Cancel();
                u70:Cancel();
                u71:Cancel();
                u72:Cancel();
                u73:Cancel();
                u67:Play();
                u75:Play();
                Frame2.Visible = false;
                NightKeepers.Enabled = false;
                NightKeepers:WaitForChild("Text").Visible = false;
                NightKeepers:WaitForChild("RadioStatic"):Stop();
                NightKeepers:WaitForChild("Theme"):Stop();
                NightKeepers:WaitForChild("Static"):WaitForChild("Static"):WaitForChild("MinTransparency").Value = 90;

                if u76 == false then
                    for _, v in Children3 do
                        local v82 = v;

                        for _, child in v:GetChildren() do
                            if child.Name == "StatusLight" then
                                child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
                            end;
                        end;

                        local v83 = {
                            CFrame = v82.CFrame * CFrame.new(v82.Size.X, 0, 0)
                        };
                        TweenService:Create(v82, TweenInfo.new(1, Enum.EasingStyle.Sine), v83):Play();
                    end;
                end;

                u66 = true;
                u1 = true;
                Frame2.Visible = false;
                coroutine.close(coroutine_create_ret);
            end;
        end);
        coroutine.resume(coroutine_create_ret);

        while u66 == false do
            task.wait(0.1);
        end;

        TurnOnSkipButton:Fire(0);
        u73:Cancel();
        u74:Stop();
        Frame2.Visible = false;

        if not game.Players.LocalPlayer.Character then
            game.Players.LocalPlayer.CharacterAdded:wait();
        end;

        LocalPlayer2.Character:WaitForChild("Humanoid").WalkSpeed = 21;
        GuiService.TouchControlsEnabled = true;
        workspace_CurrentCamera.CFrame = CFrame.lookAt(LocalPlayer2.Character:WaitForChild("HumanoidRootPart").Position, workspace:WaitForChild("Kitchen"):WaitForChild("Screen").Position);
        LocalPlayer2.CameraMode = Enum.CameraMode.LockFirstPerson;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Custom;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("OrientationGui").Enabled = false;
        workspace:WaitForChild("Kitchen"):WaitForChild("Screen"):WaitForChild("TargetOrders").Enabled = true;
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("FinishedCutscene"):FireServer(4);

        for _, v in Descendants do
            if (v:IsA("BasePart") or v:IsA("MeshPart")) and v.Name ~= "HumanoidRootPart" then
                v.Transparency = 1;
            end;
        end;

        FlyBlob:WaitForChild("HumanoidRootPart").CFrame = workspace:WaitForChild("Chase"):WaitForChild("FlyStartMark").CFrame;
        task.wait(1);
        FlyBlob:WaitForChild("HumanoidRootPart"):WaitForChild("Chant"):Stop();
        FlyBlob:WaitForChild("HumanoidRootPart"):WaitForChild("Chant").Volume = 3;
    end;
end);