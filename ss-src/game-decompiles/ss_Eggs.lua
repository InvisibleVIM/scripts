-- Decompiled with Potassium's decompiler.

local TweenService = game:GetService("TweenService");
local EggExaminationMachine = workspace:WaitForChild("SecondFloor"):WaitForChild("EggRoom"):WaitForChild("EggExaminationMachine");
local Laser = EggExaminationMachine:WaitForChild("Laser");
local TextLabel = EggExaminationMachine:WaitForChild("DefectiveScreen"):WaitForChild("Screen"):WaitForChild("SurfaceGui"):WaitForChild("Frame"):WaitForChild("TextLabel");
local TrapDoorLeft = EggExaminationMachine:WaitForChild("TrapDoorLeft");
local TrapDoorRight = EggExaminationMachine:WaitForChild("TrapDoorRight");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local u1 = TweenService:Create(TrapDoorLeft, TweenInfo.new(1, Enum.EasingStyle.Sine), {
    CFrame = EggExaminationMachine:WaitForChild("TrapDoorLeftDown").CFrame
});
local u2 = TweenService:Create(TrapDoorLeft, TweenInfo.new(1, Enum.EasingStyle.Sine), {
    CFrame = EggExaminationMachine:WaitForChild("TrapDoorLeftUp").CFrame
});
local u3 = TweenService:Create(TrapDoorRight, TweenInfo.new(1, Enum.EasingStyle.Sine), {
    CFrame = EggExaminationMachine:WaitForChild("TrapDoorRightDown").CFrame
});
local u4 = TweenService:Create(TrapDoorRight, TweenInfo.new(1, Enum.EasingStyle.Sine), {
    CFrame = EggExaminationMachine:WaitForChild("TrapDoorRightUp").CFrame
});
local u5 = false;
ReplicatedStorage:WaitForChild("Events"):WaitForChild("ReleaseTheBlobs").OnClientEvent:Connect(function() -- Line: 17
    -- upvalues: u5 (ref), ReplicatedStorage (copy), EggExaminationMachine (copy)
    if u5 ~= false then
        return;
    end;

    u5 = true;
    local VoidFishEggBig = ReplicatedStorage:WaitForChild("VoidFishEggBig");

    while true do
        local v6 = VoidFishEggBig:Clone();
        v6.Name = "Egg";
        v6.CFrame = EggExaminationMachine:WaitForChild("EggSpawner").CFrame;
        v6.Parent = EggExaminationMachine:WaitForChild("EggSpawner");
        task.wait(8);
    end;
end);
Laser.Touched:Connect(function(p7) -- Line: 42
    -- upvalues: TextLabel (copy), u1 (copy), u3 (copy), u2 (copy), u4 (copy)
    if p7.Name == "Egg" then
        TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255);
        TextLabel.Text = "PROCESSING...";
        local math_random_ret = math.random(0, 3);
        task.wait(2);

        if math_random_ret < 3 then
            TextLabel.TextColor3 = Color3.fromRGB(61, 255, 61);
            TextLabel.Text = "PASS";
            task.wait(1.5);
            TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255);
            TextLabel.Text = "SANITIZING";

            return;
        end;

        TextLabel.TextColor3 = Color3.fromRGB(255, 61, 64);
        TextLabel.Text = "FAIL";
        u1:Play();
        u3:Play();
        task.wait(1);
        u2:Play();
        u4:Play();
    end;
end);
EggExaminationMachine:WaitForChild("HolderTouch").Touched:Connect(function(p8) -- Line: 87
    -- upvalues: EggExaminationMachine (copy), TweenService (copy)
    if p8.Name == "Egg" then
        local u9 = EggExaminationMachine:WaitForChild("EggHolder"):Clone();
        u9.CFrame = EggExaminationMachine:WaitForChild("EggHolder").CFrame;
        u9.CanCollide = true;
        u9.Parent = EggExaminationMachine;
        u9.TouchPart.Touched:Connect(function(p10) -- Line: 100
            -- upvalues: u9 (copy)
            if p10.Name == "Egg" then
                local WeldConstraint = Instance.new("WeldConstraint");
                WeldConstraint.Parent = p10;
                WeldConstraint.Part0 = p10;
                WeldConstraint.Part1 = u9;
            end;
        end);
        local v11 = TweenService:Create(u9, TweenInfo.new(5, Enum.EasingStyle.Linear), {
            CFrame = EggExaminationMachine:WaitForChild("EggHolderTop").CFrame
        });
        v11:Play();
        v11.Completed:Connect(function() -- Line: 117
            -- upvalues: u9 (copy)
            u9:Destroy();
        end);
    end;
end);
EggExaminationMachine:WaitForChild("EggDestroyer1").Touched:Connect(function(p12) -- Line: 131
    if p12.Name == "Egg" then
        p12:Destroy();
    end;
end);
EggExaminationMachine:WaitForChild("EggDestoryer2").Touched:Connect(function(p13) -- Line: 144
    if p13.Name == "Egg" then
        p13:Destroy();
    end;
end);