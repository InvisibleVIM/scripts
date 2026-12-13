-- Decompiled with Potassium's decompiler.

local TweenService = game:GetService("TweenService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local CollectionService = game:GetService("CollectionService");
local GuiService = game:GetService("GuiService");
local Players = game:GetService("Players");
local LocalPlayer = Players.LocalPlayer;
local string_sub_ret = string.sub(LocalPlayer.LocaleId, 1, 2);
local Lighting = game:GetService("Lighting");
local VoidFishRoom = workspace:WaitForChild("SecondFloor"):WaitForChild("VoidFishRoom");
local Room1TouchPart = VoidFishRoom:WaitForChild("Room1TouchPart");
local _ = LocalPlayer.Character;
local Children = VoidFishRoom:WaitForChild("Screens"):GetChildren();
local VoidFishDoor = workspace:WaitForChild("Doors"):WaitForChild("VoidFishDoor");
local EggRoom = workspace:WaitForChild("SecondFloor"):WaitForChild("EggRoom");
local TestingRoom = workspace:WaitForChild("SecondFloor"):WaitForChild("TestingRoom");
local u1 = false;
local TestEater = TestingRoom:WaitForChild("TestEater");
local Animations = script.Parent:WaitForChild("Animations");
local TesterEating = Animations:WaitForChild("TesterEating");
local u2 = TestEater:WaitForChild("Humanoid"):LoadAnimation(TesterEating);
local SpeechBubble = TestEater:WaitForChild("Head"):WaitForChild("SpeechBubble");
local TextLabel = SpeechBubble:WaitForChild("Frame"):WaitForChild("TextLabel");
local Children2 = TestEater:WaitForChild("Chopsticks"):WaitForChild("Maki"):GetChildren();
local Children3 = TestingRoom:WaitForChild("PlateBlank"):WaitForChild("Maki1"):GetChildren();
local Children4 = TestingRoom:WaitForChild("PlateBlank"):WaitForChild("Maki2"):GetChildren();
local Children5 = TestingRoom:WaitForChild("PlateBlank"):WaitForChild("Maki3"):GetChildren();
local Children6 = TestingRoom:WaitForChild("PlateBlank"):WaitForChild("Maki4"):GetChildren();
local Lab = workspace:WaitForChild("SecondFloor"):WaitForChild("Lab");
local Screen = Lab:WaitForChild("Screen");
local SurfaceGui = Screen:WaitForChild("Screen"):WaitForChild("SurfaceGui");
local Tagged = CollectionService:GetTagged("LabLights");
local Tagged2 = CollectionService:GetTagged("Portal1");
local Tagged3 = CollectionService:GetTagged("Portal2");
local Tagged4 = CollectionService:GetTagged("Portal3");
local Tagged5 = CollectionService:GetTagged("Portal4");
local Tagged6 = CollectionService:GetTagged("Portal5");
local Tagged7 = CollectionService:GetTagged("Portal6");
local Tagged8 = CollectionService:GetTagged("Portal7");
local Tagged9 = CollectionService:GetTagged("PortalLights");
local PortalRoom = workspace:WaitForChild("SecondFloor"):WaitForChild("PortalRoom");
local Tagged10 = CollectionService:GetTagged("FallingWalkways");
local KimuraHolding = Lab:WaitForChild("KimuraHolding");
local Kimura = KimuraHolding:WaitForChild("Kimura");
local Kimura2 = Animations:WaitForChild("Kimura");
local u3 = Kimura:WaitForChild("Humanoid"):LoadAnimation(Kimura2);
local u4 = TweenService:Create(PortalRoom:WaitForChild("PortalDoorLeft"), TweenInfo.new(2.5, Enum.EasingStyle.Sine), {
    CFrame = PortalRoom:WaitForChild("PortalDoorLeftOpen").CFrame
});
local u5 = TweenService:Create(PortalRoom:WaitForChild("PortalDoorRight"), TweenInfo.new(2.5, Enum.EasingStyle.Sine), {
    CFrame = PortalRoom:WaitForChild("PortalDoorRightOpen").CFrame
});
local u6 = TweenService:Create(PortalRoom:WaitForChild("PortalDoorLeft"), TweenInfo.new(0.1, Enum.EasingStyle.Sine), {
    CFrame = PortalRoom:WaitForChild("PortalDoorLeftClosed").CFrame
});
local u7 = TweenService:Create(PortalRoom:WaitForChild("PortalDoorRight"), TweenInfo.new(0.1, Enum.EasingStyle.Sine), {
    CFrame = PortalRoom:WaitForChild("PortalDoorRightClosed").CFrame
});
local u8 = TweenService:Create(KimuraHolding:WaitForChild("KimuraDoor"), TweenInfo.new(30, Enum.EasingStyle.Sine), {
    CFrame = KimuraHolding:WaitForChild("KimuraDoorOpen").CFrame
});
local u9 = TweenService:Create(KimuraHolding:WaitForChild("KimuraDoor"), TweenInfo.new(1, Enum.EasingStyle.Sine), {
    CFrame = KimuraHolding:WaitForChild("KimuraDoorCollision").CFrame
});
local u10 = TweenService:Create(workspace:WaitForChild("ElevatorRoom"):WaitForChild("Elevator"):WaitForChild("CeilingLight"):WaitForChild("Music"), TweenInfo.new(2, Enum.EasingStyle.Sine), {
    Volume = 0
});
local u11 = false;
local u12 = false;

local function makeVisible() -- Line: 64
    -- upvalues: LocalPlayer (copy)
    for _, descendant in LocalPlayer.Character:GetDescendants() do
        if descendant:IsA("MeshPart") then
            descendant.LocalTransparencyModifier = 0;
        end;
    end;
end;

local function typewrite(p13, p14) -- Line: 81
    -- upvalues: string_sub_ret (copy)
    local v15 = 0;

    for i = 1, #p14 do
        p13.Text = string.sub(p14, 1, i);
        local v16;

        if string_sub_ret == "en" then
            task.wait(0.05);
            v16 = i;
        else
            v15 = v15 + 0.05;
            v16 = i;
        end;
    end;

    if string_sub_ret ~= "en" then
        task.wait(v15);
    end;
end;

Room1TouchPart.Touched:Connect(function(p17) -- Line: 109
    -- upvalues: LocalPlayer (copy), u1 (ref), u10 (copy), Children (copy), typewrite (copy), Players (copy), TweenService (copy), VoidFishRoom (copy), VoidFishDoor (copy)
    local Frame = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("SubtitlesTop"):WaitForChild("Frame");
    local TextLabel2 = Frame:WaitForChild("TextLabel");

    if p17.Parent and (p17.Parent.Name == LocalPlayer.Name and u1 == false) then
        u1 = true;
        task.wait(3);
        u10:Play();

        for _, v in Children do
            v:WaitForChild("Screen"):WaitForChild("Static"):Play();
            v:WaitForChild("Screen"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):WaitForChild("Yomoto").Visible = true;
        end;

        Frame.Visible = true;
        typewrite(TextLabel2, "You\'re probably wondering what this place is hmm . . .");
        task.wait(2);
        Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Lacrimosa"):Play();
        typewrite(TextLabel2, "We won best sushi restaurant for 15 straight years.");
        task.wait(2);
        typewrite(TextLabel2, "Until one year, the critics decided traditional sushi was boring.");
        task.wait(2);
        typewrite(TextLabel2, "They said we couldn\'t make anything new or interesting.");
        task.wait(2);
        typewrite(TextLabel2, "They stripped us of our title and gave it to some \'fusion\' restaurant.");
        task.wait(2);
        typewrite(TextLabel2, "I vowed to prove them wrong by finding a radically new ingredient.");
        task.wait(2);
        typewrite(TextLabel2, "And I found it, in the depths of the ocean . . .");
        local v18 = TweenService:Create(VoidFishRoom:WaitForChild("TankDoorBottom"), TweenInfo.new(30, Enum.EasingStyle.Sine), {
            CFrame = VoidFishRoom:WaitForChild("TankDoorBottomOpen").CFrame
        });
        local v19 = TweenService:Create(VoidFishRoom:WaitForChild("TankDoorTop"), TweenInfo.new(30, Enum.EasingStyle.Sine), {
            CFrame = VoidFishRoom:WaitForChild("TankDoorTopOpen").CFrame
        });
        local v20 = TweenService:Create(VoidFishRoom:WaitForChild("VoidFish"):WaitForChild("HumanoidRootPart"), TweenInfo.new(40, Enum.EasingStyle.Sine), {
            CFrame = VoidFishRoom:WaitForChild("VoidFishMark").CFrame
        });
        VoidFishRoom:WaitForChild("TankDoorBottomOpen"):WaitForChild("TankOpen"):Play();
        task.wait(2);
        Frame.Visible = false;
        task.wait(3);
        v20:Play();
        v18:Play();
        v19:Play();
        task.wait(8);
        VoidFishRoom:WaitForChild("VoidFish"):WaitForChild("Head"):WaitForChild("Song"):Play();
        Frame.Visible = true;
        typewrite(TextLabel2, "It\'s the only known creature of its kind.");
        task.wait(3);
        typewrite(TextLabel2, "Its DNA is completely different than anything else on Earth");
        task.wait(3);
        typewrite(TextLabel2, "Luckily, it produces an immense amount of eggs");
        task.wait(3);
        typewrite(TextLabel2, "These eggs are the greatest culinary miracle of our lifetime");
        task.wait(3);
        Frame.Visible = false;

        for _, child in VoidFishDoor:GetChildren() do
            if child.Name == "StatusLight" then
                child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
            end;
        end;

        local v21 = {
            CFrame = VoidFishDoor.CFrame * CFrame.new(VoidFishDoor.Size.X, 0, 0)
        };
        local v22 = TweenService:Create(VoidFishDoor, TweenInfo.new(5, Enum.EasingStyle.Sine), v21);
        VoidFishDoor:WaitForChild("Beep"):Play();
        task.wait(0.5);
        v22:Play();
        VoidFishDoor:WaitForChild("Open"):Play();
    end;
end);
local u23 = false;
EggRoom:WaitForChild("EggRoom3Touch").Touched:Connect(function(p24) -- Line: 198
    -- upvalues: LocalPlayer (copy), u23 (ref), TweenService (copy)
    LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("SubtitlesTop"):WaitForChild("Frame"):WaitForChild("TextLabel");

    if p24.Parent and (p24.Parent.Name == LocalPlayer.Name and u23 == false) then
        u23 = true;
        local EggDoor = workspace:WaitForChild("Doors"):WaitForChild("EggDoor");

        for _, child in EggDoor:GetChildren() do
            if child.Name == "StatusLight" then
                child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
            end;
        end;

        local v25 = {
            CFrame = EggDoor.CFrame * CFrame.new(EggDoor.Size.X, 0, 0)
        };
        local v26 = TweenService:Create(EggDoor, TweenInfo.new(5, Enum.EasingStyle.Sine), v25);
        EggDoor:WaitForChild("Beep"):Play();
        task.wait(0.5);
        v26:Play();
        EggDoor:WaitForChild("Open"):Play();
    end;
end);
local u27 = false;
TestingRoom:WaitForChild("TestingRoomTouch").Touched:Connect(function(p28) -- Line: 237
    -- upvalues: LocalPlayer (copy), u27 (ref), TestingRoom (copy), typewrite (copy), u2 (copy), SpeechBubble (copy), TextLabel (copy), TestEater (copy), ReplicatedStorage (copy), Animations (copy), TweenService (copy)
    local Frame = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("SubtitlesTop"):WaitForChild("Frame");
    local TextLabel2 = Frame:WaitForChild("TextLabel");

    if p28.Parent and (p28.Parent.Name == LocalPlayer.Name and u27 == false) then
        u27 = true;
        task.wait(2);
        Frame.Visible = true;
        TestingRoom:WaitForChild("Screen1"):WaitForChild("Screen"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):WaitForChild("Yomoto").Visible = true;
        TestingRoom:WaitForChild("Screen2"):WaitForChild("Screen"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):WaitForChild("Yomoto").Visible = true;
        typewrite(TextLabel2, "What makes these eggs so special?");
        task.wait(2);
        u2:Play();
        TestingRoom:WaitForChild("Glass").BrickColor = BrickColor.new("Fog");
        TestingRoom:WaitForChild("Glass").Transparency = 0.65;
        TestingRoom:WaitForChild("Glass").Material = Enum.Material.SmoothPlastic;
        TestingRoom:WaitForChild("Ceiling Light1"):WaitForChild("Light Part"):WaitForChild("On"):Play();
        SpeechBubble.Enabled = true;
        task.wait(1);
        Frame.Visible = false;
        task.wait(3);
        TextLabel.Text = "This place looked different in the reviews.";
        task.wait(4);
        TextLabel.Text = "Oh well! Let\'s eat!";
        task.wait(2);
        SpeechBubble.Enabled = false;
        Frame.Visible = true;
        typewrite(TextLabel2, "Its toxins evoke the taste and memory of your favorite meal");
        task.wait(2);
        SpeechBubble.Enabled = true;
        TextLabel.Text = "Oh wow.";
        task.wait(1);
        Frame.Visible = false;
        task.wait(1);
        TextLabel.Text = "This tastes like . . .";
        task.wait(2);
        TextLabel.Text = "Apple pie . . .";
        task.wait(2);
        TextLabel.Text = "Grandma\'s apple pie!";
        task.wait(2);
        TextLabel.Text = "Waiter! Give me more!";
        Frame.Visible = true;
        typewrite(TextLabel2, "There are some unfortunate side effects when the moon is out though . . .");
        task.wait(1);
        TestingRoom:WaitForChild("Glass").BrickColor = BrickColor.new("Really black");
        TestingRoom:WaitForChild("Glass").Transparency = 0;
        TestingRoom:WaitForChild("Glass").Material = Enum.Material.Concrete;
        TestingRoom:WaitForChild("Ceiling Light1"):WaitForChild("Light Part"):WaitForChild("Off"):Play();
        task.wait();
        TestEater:Destroy();
        local v29 = ReplicatedStorage:WaitForChild("BlobLocal"):Clone();
        v29:WaitForChild("HumanoidRootPart").CFrame = TestingRoom:WaitForChild("BlobSpawn").CFrame;
        v29.Parent = TestingRoom:WaitForChild("Blob");
        local BlobWalk = Animations:WaitForChild("BlobWalk");
        v29:WaitForChild("Humanoid"):LoadAnimation(BlobWalk):Play();
        task.wait(0.5);
        Frame.Visible = false;
        TestingRoom:WaitForChild("Glass").BrickColor = BrickColor.new("Fog");
        TestingRoom:WaitForChild("Glass").Transparency = 0.65;
        TestingRoom:WaitForChild("Glass").Material = Enum.Material.SmoothPlastic;
        TestingRoom:WaitForChild("Ceiling Light1"):WaitForChild("Light Part"):WaitForChild("On"):Play();
        task.wait(2);
        Frame.Visible = true;
        typewrite(TextLabel2, "But once you\'ve had it, you never want to eat anything else . . .");
        TestingRoom:WaitForChild("Screen1"):WaitForChild("Screen"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):WaitForChild("Yomoto").Visible = false;
        TestingRoom:WaitForChild("Screen2"):WaitForChild("Screen"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):WaitForChild("Yomoto").Visible = false;
        task.wait(2);
        typewrite(TextLabel2, "Except for maybe a human or two.");
        task.wait(3);
        Frame.Visible = false;
        TestingRoom:WaitForChild("Glass").BrickColor = BrickColor.new("Really black");
        TestingRoom:WaitForChild("Glass").Transparency = 0;
        TestingRoom:WaitForChild("Glass").Material = Enum.Material.Concrete;
        TestingRoom:WaitForChild("Ceiling Light1"):WaitForChild("Light Part"):WaitForChild("Off"):Play();
        v29:Destroy();
        local TestingDoor = workspace:WaitForChild("Doors"):WaitForChild("TestingDoor");

        for _, child in TestingDoor:GetChildren() do
            if child.Name == "StatusLight" then
                child:WaitForChild("Light").Color = Color3.fromRGB(106, 255, 89);
            end;
        end;

        local v30 = {
            CFrame = TestingDoor.CFrame * CFrame.new(TestingDoor.Size.X, 0, 0)
        };
        local v31 = TweenService:Create(TestingDoor, TweenInfo.new(5, Enum.EasingStyle.Sine), v30);
        TestingDoor:WaitForChild("Beep"):Play();
        task.wait(0.5);
        v31:Play();
        TestingDoor:WaitForChild("Open"):Play();
    end;
end);
workspace:WaitForChild("SecondFloor"):WaitForChild("TestingRoom"):WaitForChild("Blob").ChildAdded:Connect(function(p32) -- Line: 352
    -- upvalues: TestingRoom (copy), TweenService (copy)
    local TargetPart = TestingRoom:WaitForChild("TargetPart");
    local TargetWaypoint1 = TestingRoom:WaitForChild("TargetWaypoint1");
    local TargetWaypoint2 = TestingRoom:WaitForChild("TargetWaypoint2");
    local v33 = TweenService:Create(TargetPart, TweenInfo.new(5, Enum.EasingStyle.Sine), {
        CFrame = TargetWaypoint1.CFrame
    });
    local v34 = TweenService:Create(TargetPart, TweenInfo.new(5, Enum.EasingStyle.Sine), {
        CFrame = TargetWaypoint2.CFrame
    });

    while true do
        v33:Play();
        task.wait(5);
        v34:Play();
        task.wait(5);
    end;
end);
u2:GetMarkerReachedSignal("Sushi1"):Connect(function() -- Line: 374
    -- upvalues: Children3 (copy), Children2 (copy)
    for _, v in Children3 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 1;
        end;
    end;

    for _, v in Children2 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 0;
        end;
    end;
end);
u2:GetMarkerReachedSignal("Sushi1Eat"):Connect(function() -- Line: 401
    -- upvalues: Children2 (copy)
    for _, v in Children2 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 1;
        end;
    end;
end);
u2:GetMarkerReachedSignal("Sushi2"):Connect(function() -- Line: 415
    -- upvalues: Children4 (copy), Children2 (copy)
    for _, v in Children4 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 1;
        end;
    end;

    for _, v in Children2 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 0;
        end;
    end;
end);
u2:GetMarkerReachedSignal("Sushi2Eat"):Connect(function() -- Line: 442
    -- upvalues: Children2 (copy)
    for _, v in Children2 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 1;
        end;
    end;
end);
u2:GetMarkerReachedSignal("Sushi3"):Connect(function() -- Line: 456
    -- upvalues: Children5 (copy), Children2 (copy)
    for _, v in Children5 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 1;
        end;
    end;

    for _, v in Children2 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 0;
        end;
    end;
end);
u2:GetMarkerReachedSignal("Sushi3Eat"):Connect(function() -- Line: 483
    -- upvalues: Children2 (copy)
    for _, v in Children2 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 1;
        end;
    end;
end);
u2:GetMarkerReachedSignal("Sushi4"):Connect(function() -- Line: 497
    -- upvalues: Children6 (copy), Children2 (copy)
    for _, v in Children6 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 1;
        end;
    end;

    for _, v in Children2 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 0;
        end;
    end;
end);
u2:GetMarkerReachedSignal("Sushi4Eat"):Connect(function() -- Line: 524
    -- upvalues: Children2 (copy)
    for _, v in Children2 do
        if v:IsA("BasePart") or v:IsA("UnionOperation") then
            v.Transparency = 1;
        end;
    end;
end);
local u35 = false;
local u36 = false;
workspace:WaitForChild("SecondFloor"):WaitForChild("Lab"):WaitForChild("LabTouch").Touched:Connect(function(p37) -- Line: 541
    -- upvalues: LocalPlayer (copy), u35 (ref), TweenService (copy), u36 (ref), SurfaceGui (copy), typewrite (copy), u3 (copy), Lighting (copy), Lab (copy), Tagged (copy), Screen (copy), KimuraHolding (copy), u8 (copy), GuiService (copy), makeVisible (copy), PortalRoom (copy), u4 (copy), u5 (copy), Tagged2 (copy), Tagged3 (copy), Tagged4 (copy), Tagged5 (copy), Tagged6 (copy), Tagged7 (copy), Tagged8 (copy), Tagged9 (copy), u12 (ref)
    local Frame = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("SubtitlesTop"):WaitForChild("Frame");
    local TextLabel2 = Frame:WaitForChild("TextLabel");

    if p37.Parent and (p37.Parent.Name == LocalPlayer.Name and u35 == false) then
        u35 = true;
        TweenService:Create(LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Lacrimosa"), TweenInfo.new(10, Enum.EasingStyle.Sine), {
            Volume = 0
        }):Play();

        if u36 == false then
            u36 = true;
            local v38 = TweenService:Create(LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("secondFloorTheme"), TweenInfo.new(10, Enum.EasingStyle.Sine), {
                Volume = 0.5
            });
            LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("secondFloorTheme"):Play();
            v38:Play();
            workspace:WaitForChild("Doors"):WaitForChild("TestingClosed").CanCollide = true;
            local TestingDoor = workspace:WaitForChild("Doors"):WaitForChild("TestingDoor");

            for _, child in TestingDoor:GetChildren() do
                if child.Name == "StatusLight" then
                    child:WaitForChild("Light").Color = Color3.fromRGB(255, 0, 0);
                end;
            end;

            local v39 = {
                CFrame = workspace:WaitForChild("Doors"):WaitForChild("TestingClosed").CFrame
            };
            local v40 = TweenService:Create(TestingDoor, TweenInfo.new(5, Enum.EasingStyle.Sine), v39);
            TestingDoor:WaitForChild("Beep"):Play();
            task.wait(0.5);
            v40:Play();
            TestingDoor:WaitForChild("Open"):Play();
            task.wait(1);
            Frame.Visible = true;
            SurfaceGui:WaitForChild("Presentation"):WaitForChild("Fish").Visible = true;
            typewrite(TextLabel2, "This strange creature is not from this world, it\'s not even from this dimension");
            task.wait(3);
            SurfaceGui:WaitForChild("Presentation"):WaitForChild("timespace").Visible = true;
            typewrite(TextLabel2, "It’s from an in between realm we call the Void");
            task.wait(3);
            SurfaceGui:WaitForChild("Presentation"):WaitForChild("Fish").Visible = false;
            SurfaceGui:WaitForChild("Presentation"):WaitForChild("timespace").Visible = false;
            SurfaceGui:WaitForChild("Presentation"):WaitForChild("Yomoto").Visible = true;
            typewrite(TextLabel2, "How it got to our world, we still don’t know.");
            task.wait(3);
            typewrite(TextLabel2, "But . . . we have figured out how to get there");
            task.wait(3);
            SurfaceGui:WaitForChild("Presentation"):WaitForChild("Portal").Visible = true;
            typewrite(TextLabel2, "We are in the final testing phases on a portal directly to the Void!");
            task.wait(3);
            typewrite(TextLabel2, "Imagine what other delectable ingredients await us there!");
            task.wait(3);
            SurfaceGui:WaitForChild("Presentation"):WaitForChild("Portal").Visible = false;
            typewrite(TextLabel2, "Unfortunately you won’t be able to find out");
            task.wait(3);
        end;

        Frame.Visible = true;
        SurfaceGui:WaitForChild("Presentation"):WaitForChild("Yomoto").Visible = true;
        typewrite(TextLabel2, "I\'m coming for you myself.");
        task.wait(2);
        u3:Play();
        task.wait(1);
        u3:AdjustSpeed(1);
        Lighting.Ambient = Color3.fromRGB(37, 36, 61);
        Frame.Visible = false;
        SurfaceGui:WaitForChild("Presentation"):WaitForChild("Portal").Visible = false;
        SurfaceGui:WaitForChild("Presentation").Visible = false;
        Lab:WaitForChild("TestChamber"):WaitForChild("Sound"):WaitForChild("Shut It Down"):Play();
        LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("secondFloorTheme"):Stop();

        for _, v in Tagged do
            v.Enabled = false;
            v.Parent.Color = Color3.fromRGB(0, 0, 0);
        end;

        SurfaceGui.Enabled = false;
        Screen:WaitForChild("Display").Color = Color3.fromRGB(0, 0, 0);
        task.wait(2);
        KimuraHolding:WaitForChild("KimuraDoor"):WaitForChild("gate_open"):Play();
        u8:Play();
        KimuraHolding:WaitForChild("KimuraLight").Color = Color3.new(1, 1, 1);
        KimuraHolding:WaitForChild("KimuraLight"):WaitForChild("SurfaceLight").Enabled = true;
        task.wait(7);
        SurfaceGui.Enabled = true;
        local workspace_CurrentCamera = workspace.CurrentCamera;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Scriptable;
        LocalPlayer.Character:WaitForChild("Humanoid").WalkSpeed = 0;
        GuiService.TouchControlsEnabled = false;
        makeVisible();
        workspace_CurrentCamera.CFrame = Lab:WaitForChild("Camera"):WaitForChild("C3").CFrame;
        local v41 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(10), {
            CFrame = Lab:WaitForChild("Camera"):WaitForChild("C4").CFrame
        });
        v41:Play();
        Screen:WaitForChild("Display").Color = Color3.fromRGB(255, 255, 255);
        Lab:WaitForChild("Ceiling LightNK"):WaitForChild("Light Part"):WaitForChild("SpotLight").Enabled = true;
        LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("Boom"):Play();
        Frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255);
        TextLabel2.TextColor3 = Color3.fromRGB(0, 0, 0);
        Frame.Visible = true;
        SurfaceGui:WaitForChild("NightKeeperLogo"):WaitForChild("TextLabel").Visible = true;
        typewrite(TextLabel2, "Us again.");
        SurfaceGui:WaitForChild("NightKeeperLogo"):WaitForChild("TextLabel").Visible = false;
        task.wait(0.5);
        SurfaceGui:WaitForChild("NightKeeperLogo"):WaitForChild("TextLabel").Visible = true;
        task.wait(0.5);
        SurfaceGui:WaitForChild("NightKeeperLogo"):WaitForChild("TextLabel").Visible = false;
        task.wait(0.5);
        SurfaceGui:WaitForChild("NightKeeperLogo"):WaitForChild("TextLabel").Visible = true;
        typewrite(TextLabel2, "It\'s time to get you out of here.");
        u3:AdjustSpeed(0.9);
        task.wait(2);
        Lab:WaitForChild("TestChamber"):WaitForChild("Sound"):WaitForChild("PortalStart"):Play();
        LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("dubstepTheme"):Play();
        Screen:WaitForChild("Display").Color = Color3.fromRGB(255, 0, 0);

        for _, v in Tagged do
            v.Enabled = true;
            v.Color = Color3.fromRGB(209, 0, 0);
            v.Parent.Color = Color3.fromRGB(209, 0, 0);
        end;

        SurfaceGui:WaitForChild("NightKeeperLogo"):WaitForChild("TextLabel").Text = "ACTIVATING VOID PORTAL";
        typewrite(TextLabel2, "Activating the Void portal!");
        task.wait(2);
        u3:AdjustSpeed(0.3);
        v41:Cancel();
        TweenService:Create(workspace_CurrentCamera, TweenInfo.new(1), {
            CFrame = Lab:WaitForChild("Camera"):WaitForChild("C7").CFrame
        }):Play();
        LocalPlayer.Character:WaitForChild("HumanoidRootPart").CFrame = Lab:WaitForChild("Camera"):WaitForChild("ChaseSpawn").CFrame;
        typewrite(TextLabel2, "No time to think. Go before Kimura gets you.");
        task.wait(1);
        u3:AdjustSpeed(0.3);
        local v42 = TweenService:Create(workspace_CurrentCamera, TweenInfo.new(3), {
            CFrame = Lab:WaitForChild("Camera"):WaitForChild("C8").CFrame
        });
        v42:Play();
        Frame.Visible = true;
        KimuraHolding:WaitForChild("WarningSign"):WaitForChild("SurfaceGui").Enabled = true;
        PortalRoom:WaitForChild("PortalLight").Color = Color3.fromRGB(255, 0, 0);
        PortalRoom:WaitForChild("PortalLight"):WaitForChild("SurfaceLight").Enabled = true;
        task.wait(0.5);
        u3:AdjustSpeed(0);
        PortalRoom:WaitForChild("PortalLight").Color = Color3.fromRGB(0, 0, 0);
        PortalRoom:WaitForChild("PortalLight"):WaitForChild("SurfaceLight").Enabled = false;
        task.wait(0.5);
        PortalRoom:WaitForChild("PortalLight").Color = Color3.fromRGB(255, 0, 0);
        PortalRoom:WaitForChild("PortalLight"):WaitForChild("SurfaceLight").Enabled = true;
        task.wait(0.5);
        PortalRoom:WaitForChild("PortalLight").Color = Color3.fromRGB(0, 0, 0);
        PortalRoom:WaitForChild("PortalLight"):WaitForChild("SurfaceLight").Enabled = false;
        task.wait(0.5);
        PortalRoom:WaitForChild("PortalLight").Color = Color3.fromRGB(255, 0, 0);
        PortalRoom:WaitForChild("PortalLight"):WaitForChild("SurfaceLight").Enabled = true;
        task.wait(0.5);
        v42:Cancel();
        TweenService:Create(workspace_CurrentCamera, TweenInfo.new(1), {
            CFrame = Lab:WaitForChild("Camera"):WaitForChild("C9").CFrame
        }):Play();
        task.wait(0.5);
        GuiService.TouchControlsEnabled = true;
        PortalRoom:WaitForChild("PortalLight").Color = Color3.fromRGB(255, 0, 0);
        PortalRoom:WaitForChild("PortalLight"):WaitForChild("SurfaceLight").Enabled = true;
        task.wait(0.5);
        u4:Play();
        u5:Play();
        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Custom;
        u3:AdjustSpeed(0.9);
        typewrite(TextLabel2, "RUN!!!");
        LocalPlayer.Character:WaitForChild("Humanoid").WalkSpeed = 40;
        PortalRoom:WaitForChild("SoundPart1"):WaitForChild("lightPower"):Play();

        for _, v in Tagged2 do
            v.Enabled = true;
            v.Parent.Color = Color3.fromRGB(255, 255, 255);
        end;

        task.wait(0.2);
        PortalRoom:WaitForChild("SoundPart2"):WaitForChild("lightPower"):Play();

        for _, v in Tagged3 do
            v.Enabled = true;
            v.Parent.Color = Color3.fromRGB(255, 255, 255);
        end;

        task.wait(0.2);
        PortalRoom:WaitForChild("SoundPart3"):WaitForChild("lightPower"):Play();

        for _, v in Tagged4 do
            v.Enabled = true;
            v.Parent.Color = Color3.fromRGB(255, 255, 255);
        end;

        task.wait(0.2);
        KimuraHolding:WaitForChild("Kimura"):WaitForChild("Abdomen"):WaitForChild("Roar"):Play();
        PortalRoom:WaitForChild("SoundPart4"):WaitForChild("lightPower"):Play();

        for _, v in Tagged5 do
            v.Enabled = true;
            v.Parent.Color = Color3.fromRGB(255, 255, 255);
        end;

        task.wait(0.2);
        PortalRoom:WaitForChild("SoundPart5"):WaitForChild("lightPower"):Play();

        for _, v in Tagged6 do
            v.Enabled = true;
            v.Parent.Color = Color3.fromRGB(255, 255, 255);
        end;

        task.wait(0.2);
        PortalRoom:WaitForChild("SoundPart6"):WaitForChild("lightPower"):Play();

        for _, v in Tagged7 do
            v.Enabled = true;
            v.Parent.Color = Color3.fromRGB(255, 255, 255);
        end;

        task.wait(0.2);
        PortalRoom:WaitForChild("SoundPart7"):WaitForChild("lightPower"):Play();

        for _, v in Tagged8 do
            v.Enabled = true;
            v.Parent.Color = Color3.fromRGB(255, 255, 255);
        end;

        task.wait(0.2);

        for _, v in Tagged9 do
            v.Color = Color3.fromRGB(209, 0, 0);
            v.Parent.Color = Color3.fromRGB(209, 0, 0);
        end;

        Frame.Visible = false;
        PortalRoom:WaitForChild("Ceiling LightEnd"):WaitForChild("Light Part"):WaitForChild("SpotLight").Enabled = true;
        PortalRoom:WaitForChild("Portal"):WaitForChild("PortalEffects"):WaitForChild("Fire").Enabled = true;
        PortalRoom:WaitForChild("KimuraLighting"):WaitForChild("SurfaceLight").Enabled = true;

        while u12 == false do
            for _, v in Tagged2 do
                v.Enabled = true;
                v.Parent.Color = Color3.fromRGB(255, 255, 255);
            end;

            task.wait(0.1);

            for _, v in Tagged2 do
                v.Color = Color3.fromRGB(209, 0, 0);
                v.Parent.Color = Color3.fromRGB(209, 0, 0);
            end;

            for _, v in Tagged3 do
                v.Enabled = true;
                v.Parent.Color = Color3.fromRGB(255, 255, 255);
            end;

            task.wait(0.1);

            for _, v in Tagged3 do
                v.Color = Color3.fromRGB(209, 0, 0);
                v.Parent.Color = Color3.fromRGB(209, 0, 0);
            end;

            for _, v in Tagged4 do
                v.Enabled = true;
                v.Parent.Color = Color3.fromRGB(255, 255, 255);
            end;

            task.wait(0.1);

            for _, v in Tagged4 do
                v.Color = Color3.fromRGB(209, 0, 0);
                v.Parent.Color = Color3.fromRGB(209, 0, 0);
            end;

            for _, v in Tagged5 do
                v.Enabled = true;
                v.Parent.Color = Color3.fromRGB(255, 255, 255);
            end;

            task.wait(0.1);

            for _, v in Tagged5 do
                v.Color = Color3.fromRGB(209, 0, 0);
                v.Parent.Color = Color3.fromRGB(209, 0, 0);
            end;

            for _, v in Tagged6 do
                v.Enabled = true;
                v.Parent.Color = Color3.fromRGB(255, 255, 255);
            end;

            task.wait(0.1);

            for _, v in Tagged6 do
                v.Color = Color3.fromRGB(209, 0, 0);
                v.Parent.Color = Color3.fromRGB(209, 0, 0);
            end;

            for _, v in Tagged7 do
                v.Enabled = true;
                v.Parent.Color = Color3.fromRGB(255, 255, 255);
            end;

            task.wait(0.1);

            for _, v in Tagged7 do
                v.Color = Color3.fromRGB(209, 0, 0);
                v.Parent.Color = Color3.fromRGB(209, 0, 0);
            end;

            for _, v in Tagged8 do
                v.Enabled = true;
                v.Parent.Color = Color3.fromRGB(255, 255, 255);
            end;

            task.wait(0.1);

            for _, v in Tagged8 do
                v.Enabled = true;
                v.Parent.Color = Color3.fromRGB(209, 0, 0);
            end;
        end;
    end;
end);
local u43 = false;
PortalRoom:WaitForChild("PortalTouch").Touched:Connect(function(p44) -- Line: 936
    -- upvalues: LocalPlayer (copy), u43 (ref), u12 (ref), u11 (ref), TweenService (copy), PortalRoom (copy), ReplicatedStorage (copy)
    local EndScreen = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("EndScreen");

    if p44.Parent and (p44.Parent.Name == LocalPlayer.Name and (u43 == false and u12 == false)) then
        u43 = true;
        u11 = true;
        TweenService:Create(PortalRoom:WaitForChild("Catwalk28"):WaitForChild("Center"), TweenInfo.new(8, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C28Mark").CFrame
        }):Play();
        local v45 = TweenService:Create(LocalPlayer.Character:WaitForChild("HumanoidRootPart"), TweenInfo.new(8, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("PortalMarker").CFrame
        });
        local v46 = TweenService:Create(LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("dubstepTheme"), TweenInfo.new(5, Enum.EasingStyle.Sine), {
            Volume = 0
        });
        local v47 = TweenService:Create(EndScreen:WaitForChild("Frame"), TweenInfo.new(2, Enum.EasingStyle.Cubic), {
            BackgroundTransparency = 0
        });
        EndScreen:WaitForChild("PortalWoosh"):Play();
        v46:Play();
        v47:Play();
        v45:Play();
        v45.Completed:Connect(function() -- Line: 955
        end);
        LocalPlayer.Character:WaitForChild("Humanoid").WalkSpeed = 0;
        LocalPlayer.Character:WaitForChild("Humanoid").JumpPower = 0;
        task.wait(3);
        EndScreen:WaitForChild("Frame").BackgroundColor3 = Color3.fromRGB(0, 0, 0);
        EndScreen:WaitForChild("PortalWoosh").PlaybackSpeed = 0.4;
        LocalPlayer.Character:WaitForChild("HumanoidRootPart").CFrame = workspace:WaitForChild("DeathRoom"):WaitForChild("DeathSpawn").CFrame;
        local HumanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart");
        v45:Cancel();

        if HumanoidRootPart then
            HumanoidRootPart.CFrame = workspace:WaitForChild("EndRoom"):FindFirstChild("Spawn").CFrame;
            task.wait(3);
            HumanoidRootPart.Anchored = true;
        end;

        task.wait(5);
        EndScreen:WaitForChild("EndSong"):Play();
        task.wait(0.3);
        EndScreen:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = true;
        task.wait(6);
        EndScreen:WaitForChild("Frame"):WaitForChild("TextLabel").Visible = false;
        task.wait(3);
        EndScreen:WaitForChild("Frame"):WaitForChild("Title").Visible = true;
        task.wait(5);
        EndScreen:WaitForChild("Frame"):WaitForChild("Title").Visible = false;
        task.wait(2);
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("ShowResults"):Fire();
    end;
end);

function resetEndScene()
    -- upvalues: Tagged (copy), KimuraHolding (copy), PortalRoom (copy), Screen (copy), SurfaceGui (copy), u9 (copy), u6 (copy), u7 (copy), Tagged2 (copy), Tagged3 (copy), Tagged4 (copy), Tagged5 (copy), Tagged6 (copy), Tagged7 (copy), Tagged8 (copy), u35 (ref), u12 (ref), Tagged10 (copy), TweenService (copy)
    for _, v in Tagged do
        v.Enabled = true;
        v.Color = Color3.fromRGB(255, 255, 255);
        v.Parent.Color = Color3.fromRGB(255, 255, 255);
    end;

    KimuraHolding:WaitForChild("KimuraLight").Color = Color3.fromRGB(17, 17, 17);
    KimuraHolding:WaitForChild("KimuraLight"):WaitForChild("SurfaceLight").Enabled = false;
    PortalRoom:WaitForChild("PortalLight").Color = Color3.fromRGB(17, 17, 17);
    PortalRoom:WaitForChild("PortalLight"):WaitForChild("SurfaceLight").Enabled = false;
    Screen:WaitForChild("Display").Color = Color3.fromRGB(255, 255, 255);
    SurfaceGui:WaitForChild("Presentation").Visible = true;
    SurfaceGui:WaitForChild("Presentation"):WaitForChild("Yomoto").Visible = false;
    u9:Play();
    u6:Play();
    u7:Play();

    for _, v in Tagged2 do
        v.Enabled = false;
        v.Color = Color3.fromRGB(255, 255, 255);
        v.Parent.Color = Color3.fromRGB(0, 0, 0);
    end;

    for _, v in Tagged3 do
        v.Enabled = false;
        v.Color = Color3.fromRGB(255, 255, 255);
        v.Parent.Color = Color3.fromRGB(0, 0, 0);
    end;

    for _, v in Tagged4 do
        v.Enabled = false;
        v.Color = Color3.fromRGB(255, 255, 255);
        v.Parent.Color = Color3.fromRGB(0, 0, 0);
    end;

    for _, v in Tagged5 do
        v.Enabled = false;
        v.Color = Color3.fromRGB(255, 255, 255);
        v.Parent.Color = Color3.fromRGB(0, 0, 0);
    end;

    for _, v in Tagged6 do
        v.Enabled = false;
        v.Color = Color3.fromRGB(255, 255, 255);
        v.Parent.Color = Color3.fromRGB(0, 0, 0);
    end;

    for _, v in Tagged7 do
        v.Enabled = false;
        v.Color = Color3.fromRGB(255, 255, 255);
        v.Parent.Color = Color3.fromRGB(0, 0, 0);
    end;

    for _, v in Tagged8 do
        v.Enabled = false;
        v.Color = Color3.fromRGB(255, 255, 255);
        v.Parent.Color = Color3.fromRGB(0, 0, 0);
    end;

    PortalRoom:WaitForChild("Ceiling LightEnd"):WaitForChild("Light Part"):WaitForChild("SpotLight").Enabled = false;
    PortalRoom:WaitForChild("Portal"):WaitForChild("PortalEffects"):WaitForChild("Fire").Enabled = false;
    PortalRoom:WaitForChild("KimuraLighting"):WaitForChild("SurfaceLight").Enabled = false;
    KimuraHolding:WaitForChild("WarningSign"):WaitForChild("SurfaceGui").Enabled = false;
    u35 = false;
    u12 = false;

    for _, v in Tagged10 do
        TweenService:Create(v, TweenInfo.new(0.1), {
            CFrame = v.Parent:WaitForChild("StartPosition").CFrame
        }):Play();
    end;
end;

local KimuraJumpscare = Animations:WaitForChild("KimuraJumpscare");
local KimuraJumpScare = Lab:WaitForChild("KimuraJumpScare"):WaitForChild("KimuraJumpScare");
local u48 = KimuraJumpScare:WaitForChild("Humanoid"):LoadAnimation(KimuraJumpscare);
Kimura:WaitForChild("HitBox").Touched:Connect(function(p49) -- Line: 1108
    -- upvalues: LocalPlayer (copy), u11 (ref), u12 (ref), ReplicatedStorage (copy), Lab (copy), KimuraJumpScare (copy), u48 (copy)
    if p49.Parent and (p49.Parent.Name == LocalPlayer.Name and u11 == false) then
        u12 = true;
        ReplicatedStorage:WaitForChild("Events"):WaitForChild("Killed"):FireServer("Kimura");
        LocalPlayer.Character.Humanoid.WalkSpeed = 0;
        local workspace_CurrentCamera = workspace.CurrentCamera;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Scriptable;
        workspace_CurrentCamera.CFrame = Lab:WaitForChild("KimuraJumpScare"):WaitForChild("Camera").CFrame;
        KimuraJumpScare:WaitForChild("Abdomen"):WaitForChild("Roar"):Play();
        LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("dubstepTheme"):Stop();
        task.wait();
        u48:Play();
        task.wait(1);
        LocalPlayer.Character.Humanoid.Health = 0;
        LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("DeathScreen"):WaitForChild("Frame").BackgroundTransparency = 0;
        task.wait(1);
        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson;
        workspace_CurrentCamera.CameraType = Enum.CameraType.Custom;
        resetEndScene();
    end;
end);
PortalRoom:WaitForChild("Event1").Touched:Connect(function(p50) -- Line: 1137
    -- upvalues: LocalPlayer (copy), TweenService (copy), PortalRoom (copy)
    if p50.Parent and p50.Parent.Name == LocalPlayer.Name then
        task.wait(0.1);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk2"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C2Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk2"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(1);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk5"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C5Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk5"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(0.5);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk6"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C6Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk6"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(1);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk8"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C8Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk8"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        TweenService:Create(PortalRoom:WaitForChild("Catwalk9"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C9Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk9"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(1);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk11"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C11Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk11"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(0.5);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk12"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C12Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk12"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(0.3);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk14"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C14Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk14"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(1);
    end;
end);
PortalRoom:WaitForChild("Event2").Touched:Connect(function(p51) -- Line: 1180
    -- upvalues: LocalPlayer (copy), TweenService (copy), PortalRoom (copy)
    if p51.Parent and p51.Parent.Name == LocalPlayer.Name then
        TweenService:Create(PortalRoom:WaitForChild("Catwalk16"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C16Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk16"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(0.4);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk18"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C18Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk18"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(0.1);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk19"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C19Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk19"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(0.5);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk21"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C21Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk21"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(0.5);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk22"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C22Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk22"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(1);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk24"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C24Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk24"):WaitForChild("Center"):WaitForChild("Crash"):Play();
        task.wait(0.5);
        TweenService:Create(PortalRoom:WaitForChild("Catwalk26"):WaitForChild("Center"), TweenInfo.new(10, Enum.EasingStyle.Quint), {
            CFrame = PortalRoom:WaitForChild("C26Mark").CFrame
        }):Play();
        PortalRoom:WaitForChild("Catwalk26"):WaitForChild("Center"):WaitForChild("Crash"):Play();
    end;
end);
PortalRoom:WaitForChild("KillBrick").Touched:Connect(function(p52) -- Line: 1216
    -- upvalues: LocalPlayer (copy), u11 (ref), TweenService (copy), u12 (ref)
    if p52.Parent and (p52.Parent.Name == LocalPlayer.Name and u11 == false) then
        TweenService:Create(LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("DeathScreen"):WaitForChild("Frame"), TweenInfo.new(3, Enum.EasingStyle.Sine), {
            BackgroundTransparency = 0
        }):Play();
        TweenService:Create(LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("dubstepTheme"), TweenInfo.new(3, Enum.EasingStyle.Sine), {
            Volume = 0
        }):Play();
        task.wait(1);

        if u11 == false then
            u12 = true;
        end;

        task.wait(3);
        resetEndScene();
        LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("dubstepTheme"):Stop();
        LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("NightKeepers"):WaitForChild("dubstepTheme").Volume = 0.5;
    end;
end);