-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
local u1 = false;

local function turnOn() -- Line: 5
    -- upvalues: u1 (ref)
    script.Parent:WaitForChild("Skip").Text = "VOTE TO SKIP";
    script.Parent:WaitForChild("Number").Visible = false;
    script.Parent:WaitForChild("Skip").Visible = true;
    script.Parent.Visible = true;
    script.Parent.Active = true;
    u1 = false;
end;

local function turnOff() -- Line: 15
    -- upvalues: u1 (ref)
    script.Parent.Visible = false;
    script.Parent:WaitForChild("Skip").Text = "VOTE TO SKIP";
    script.Parent:WaitForChild("Number").Visible = false;
    script.Parent:WaitForChild("Skip").Visible = true;
    u1 = false;
end;

script.Parent.Activated:Connect(function() -- Line: 24
    -- upvalues: u1 (ref), ReplicatedStorage (copy)
    if u1 == false then
        u1 = true;
        local v2, v3 = ReplicatedStorage:WaitForChild("Events"):WaitForChild("VoteSkipCutscene"):InvokeServer();

        if v2 and v3 then
            script.Parent:WaitForChild("Number").Text = tostring(v2) .. "/" .. tostring(v3);
            script.Parent:WaitForChild("Skip").Visible = false;
            script.Parent:WaitForChild("Number").Visible = true;
            script.Parent.Active = false;
        end;
    end;
end);
ReplicatedStorage:WaitForChild("Events"):WaitForChild("SkipCutscene").OnClientEvent:Connect(function() -- Line: 44
    script.Parent:WaitForChild("Skip").Text = "SKIPPING . . .";
    script.Parent:WaitForChild("Skip").Visible = true;
    script.Parent:WaitForChild("Number").Visible = false;
    task.wait(2);
    script.Parent.Visible = false;
    script.Parent:WaitForChild("Skip").Visible = true;
    script.Parent:WaitForChild("Number").Visible = false;
end);
ReplicatedStorage:WaitForChild("Events"):WaitForChild("PlayerVotedToSkip").OnClientEvent:Connect(function(p4, p5) -- Line: 55
    -- upvalues: u1 (ref)
    if p4 and (p5 and u1 == true) then
        script.Parent:WaitForChild("Number").Text = tostring(p4) .. "/" .. tostring(p5);
        script.Parent:WaitForChild("Skip").Visible = false;
        script.Parent:WaitForChild("Number").Visible = true;
    end;
end);
ReplicatedStorage:WaitForChild("Events"):WaitForChild("TurnOnSkipButton").Event:Connect(function(p6) -- Line: 69
    -- upvalues: turnOn (copy), turnOff (copy)
    if p6 == 1 then
        turnOn();

        return;
    end;

    turnOff();
end);