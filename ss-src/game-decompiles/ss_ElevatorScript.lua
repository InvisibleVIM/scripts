-- Decompiled with Potassium's decompiler.

local TweenService = game:GetService("TweenService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local LocalPlayer = game:GetService("Players").LocalPlayer;
local Chase = workspace:WaitForChild("Chase");
local ElevatorRoom = workspace:WaitForChild("ElevatorRoom");
local Elevator = ElevatorRoom:WaitForChild("Elevator");
local Floor = Elevator:WaitForChild("Floor");
local ElevatorStop = Elevator:WaitForChild("ElevatorStop");
local Children = Elevator:WaitForChild("ElevatorDoors"):GetChildren();
local TextLabel = Elevator:WaitForChild("ElevatorScreenOutside"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):WaitForChild("TextLabel");
local TextLabel2 = Elevator:WaitForChild("ElevatorScreenInside"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):WaitForChild("TextLabel");
Chase:WaitForChild("FlyBlob"):WaitForChild("HumanoidRootPart");
local Descendants = Chase:WaitForChild("FlyBlob"):GetDescendants();
local GlassBreak = ElevatorRoom:WaitForChild("ElevatorGlass"):WaitForChild("SurfaceGui"):WaitForChild("GlassBreak");
local u1 = TweenService:Create(Floor, TweenInfo.new(20, Enum.EasingStyle.Sine), {
    CFrame = ElevatorStop.CFrame
});
local FlyElevator = script.Parent:WaitForChild("Animations"):WaitForChild("FlyElevator");
local u2 = Chase:WaitForChild("FlyBlob"):WaitForChild("Humanoid"):LoadAnimation(FlyElevator);
local u3 = false;
local u4 = true;
Elevator:WaitForChild("InElevatorTouch").Touched:Connect(function(p5) -- Line: 26
    -- upvalues: LocalPlayer (copy), u4 (ref)
    if p5.Parent and p5.Parent.Name == LocalPlayer.Name then
        u4 = true;
    end;
end);
Elevator:WaitForChild("InElevatorTouch").TouchEnded:Connect(function(p6) -- Line: 36
    -- upvalues: LocalPlayer (copy), u4 (ref)
    if p6.Parent and p6.Parent.Name == LocalPlayer.Name then
        u4 = false;
    end;
end);
Chase:WaitForChild("ElevatorTouch").Touched:Connect(function(p7) -- Line: 46
    -- upvalues: LocalPlayer (copy), u3 (ref)
    if p7.Parent and p7.Parent.Name == LocalPlayer.Name then
        u3 = true;
    end;
end);
ReplicatedStorage:WaitForChild("Events"):WaitForChild("ActivateElevator").Event:Connect(function(p8) -- Line: 56
    -- upvalues: TextLabel2 (copy), TextLabel (copy), Children (copy), TweenService (copy), Elevator (copy), LocalPlayer (copy), u3 (ref), Descendants (copy), ReplicatedStorage (copy), u4 (ref), u2 (copy), Chase (copy), Floor (copy), u1 (copy), GlassBreak (copy)
    TextLabel2.Text = "ACTIVATED";
    TextLabel.Text = "ACTIVATED";
    TextLabel2.TextColor3 = Color3.fromRGB(94, 255, 105);
    TextLabel.TextColor3 = Color3.fromRGB(94, 255, 105);

    for _, v in Children do
        TweenService:Create(v, TweenInfo.new(5, Enum.EasingStyle.Sine), {
            CFrame = Elevator:WaitForChild("ElevatorDoorsOpen"):FindFirstChild(v.Name).CFrame
        }):Play();
    end;

    local u9 = false;
    LocalPlayer.Character:WaitForChild("Humanoid").Died:Connect(function() -- Line: 76
        -- upvalues: u9 (ref)
        u9 = true;
    end);
    u3 = false;

    while p8 >= 0 do
        if p8 > 59 then
            local v10 = p8 - 60;

            if v10 > 9 then
                TextLabel2.Text = "01:" .. tostring(v10);
                TextLabel.Text = "01:" .. tostring(v10);
            else
                TextLabel2.Text = "01:0" .. tostring(v10);
                TextLabel.Text = "01:0" .. tostring(v10);
            end;
        elseif p8 > 9 then
            TextLabel2.Text = "00:" .. tostring(p8);
            TextLabel.Text = "00:" .. tostring(p8);
        else
            TextLabel2.Text = "00:0" .. tostring(p8);
            TextLabel.Text = "00:0" .. tostring(p8);
        end;

        if p8 == 30 then
            Elevator:WaitForChild("CeilingLight"):WaitForChild("Music"):Play();
        end;

        task.wait(1);
        p8 = p8 - 1;
    end;

    task.wait();

    if u9 == true then
        return;
    end;

    TextLabel2.Text = "CLOSING";
    TextLabel.Text = "CLOSING";
    Elevator:WaitForChild("ElevatorDoorsClose"):WaitForChild("DoorLeft"):WaitForChild("ElevatorOpen"):Play();

    for _, v in Children do
        TweenService:Create(v, TweenInfo.new(5, Enum.EasingStyle.Sine), {
            CFrame = Elevator:WaitForChild("ElevatorDoorsClose"):FindFirstChild(v.Name).CFrame
        }):Play();
    end;

    for _, v in Descendants do
        if (v:IsA("BasePart") or v:IsA("MeshPart")) and v.Name ~= "HumanoidRootPart" then
            v.Transparency = 0;
        end;
    end;

    task.wait(4);

    if u3 == false then
        if u9 == false then
            task.wait(3);
            local Humanoid = LocalPlayer.Character:FindFirstChild("Humanoid");

            if Humanoid and Humanoid.Health > 0 then
                Humanoid.Health = 0;
                ReplicatedStorage:WaitForChild("Events"):WaitForChild("Killed"):FireServer("Elevator");
            end;
        end;
    else
        if u4 == false and (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")) then
            LocalPlayer.Character:WaitForChild("HumanoidRootPart").CFrame = Elevator:WaitForChild("ElevatorSpawn").CFrame;
        end;

        u2:Play();
        Chase:WaitForChild("FlyBlob"):WaitForChild("HumanoidRootPart"):WaitForChild("Chant").Volume = 3;
        Chase:WaitForChild("FlyBlob"):WaitForChild("HumanoidRootPart"):WaitForChild("Chant"):Play();
        task.wait(1);

        for _, v in Children do
            local WeldConstraint = Instance.new("WeldConstraint");
            WeldConstraint.Name = "Weld";
            WeldConstraint.Part0 = v;
            WeldConstraint.Part1 = Floor;
            WeldConstraint.Parent = v;
            v.Anchored = false;
        end;

        TextLabel2.Text = "GOING UP";
        TextLabel.Text = "GOING UP";
        u1:Play();
        task.wait(8);
        Chase:WaitForChild("FlyBlob"):WaitForChild("HumanoidRootPart"):WaitForChild("Attack"):Play();
        task.wait(1.5);
        GlassBreak.Visible = true;
        Elevator:WaitForChild("CeilingLight"):WaitForChild("Break"):Play();
        task.wait(0.5);
        Elevator:WaitForChild("CeilingLight"):WaitForChild("Break"):Play();
        task.wait(0.5);
        Elevator:WaitForChild("CeilingLight"):WaitForChild("Break"):Play();
        task.wait(0.5);
        Elevator:WaitForChild("CeilingLight"):WaitForChild("Break"):Play();
        task.wait(0.5);
        Elevator:WaitForChild("CeilingLight"):WaitForChild("Break"):Play();
        TweenService:Create(Chase:WaitForChild("FlyBlob"):WaitForChild("HumanoidRootPart"):WaitForChild("Chant"), TweenInfo.new(2, Enum.EasingStyle.Sine), {
            Volume = 0
        }):Play();
        u1.Completed:Connect(function() -- Line: 234
            -- upvalues: u4 (ref), LocalPlayer (ref), Elevator (ref), TextLabel2 (ref), Children (ref), TweenService (ref)
            if u4 == false and (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")) then
                LocalPlayer.Character:WaitForChild("HumanoidRootPart").CFrame = Elevator:WaitForChild("TopFloorSpawn").CFrame;
            end;

            TextLabel2.Text = "WELCOME";

            for _, v in Children do
                v.Anchored = true;

                if v:FindFirstChild("Weld") then
                    v:WaitForChild("Weld"):Destroy();
                end;

                TweenService:Create(v, TweenInfo.new(5, Enum.EasingStyle.Sine), {
                    CFrame = Elevator:WaitForChild("ElevatorDoorsOpen"):FindFirstChild(v.Name).CFrame
                }):Play();
            end;

            for _, child in workspace:WaitForChild("Chase"):WaitForChild("Blobs"):GetChildren() do
                child:Destroy();
            end;
        end);
    end;
end);