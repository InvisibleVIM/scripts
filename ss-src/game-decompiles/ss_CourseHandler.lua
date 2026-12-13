-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
local CourseStart = ReplicatedStorage:WaitForChild("Events"):WaitForChild("CourseStart");
local CourseComplete = ReplicatedStorage:WaitForChild("Events"):WaitForChild("CourseComplete");
local taiko1 = script.Parent:WaitForChild("taiko1");
local taiko2 = script.Parent:WaitForChild("taiko2");
local Course = script.Parent:WaitForChild("Course");
local Start = Course:WaitForChild("Start");
local End = Course:WaitForChild("End");
CourseStart.OnClientEvent:Connect(function(p1) -- Line: 11
    -- upvalues: Start (copy), taiko1 (copy), Course (copy), taiko2 (copy)
    local v2 = " COURSE";

    if p1 == 1 then
        v2 = "FIRST" .. v2;
    elseif p1 == 2 then
        v2 = "SECOND" .. v2;
    elseif p1 == 3 then
        v2 = "THIRD" .. v2;
    elseif p1 == 4 then
        v2 = "FOURTH" .. v2;
    elseif p1 == 5 then
        v2 = "FIFTH" .. v2;
    end;

    Start:WaitForChild("TextLabel").Text = v2;
    taiko1:Play();
    task.wait(0.2);
    Start.Visible = true;
    Course.Enabled = true;
    task.wait(3);
    taiko2:Play();
    Course.Enabled = false;
    Start.Visible = false;
end);
CourseComplete.Event:Connect(function(p3) -- Line: 51
    -- upvalues: End (copy), taiko1 (copy), Course (copy), taiko2 (copy)
    local v4 = " COURSE COMPLETE";

    if p3 == 1 then
        v4 = "FIRST" .. v4;
    elseif p3 == 2 then
        v4 = "SECOND" .. v4;
    elseif p3 == 3 then
        v4 = "THIRD" .. v4;
    elseif p3 == 4 then
        v4 = "FOURTH" .. v4;
    elseif p3 == 5 then
        v4 = "FIFTH" .. v4;
    end;

    End:WaitForChild("TextLabel").Text = v4;
    taiko1:Play();
    task.wait(0.2);
    End.Visible = true;
    Course.Enabled = true;
    task.wait(3);
    taiko2:Play();
    Course.Enabled = false;
    End.Visible = false;
end);