-- Workspace.Sweeping Singe.LocalGameplay.Rotation
-- Decompiled with Potassium's decompiler.

local Value = script.RotationVal.Value;
local Value2 = script.CurrentSpin.Value;
local Pivot = script.PivotCentre.Value:GetPivot();

while task.wait() do
    if Value.Value ~= 0 then
        for _, child in pairs(Value2:GetChildren()) do
            if child:IsA("Model") then
                child:PivotTo(Pivot * CFrame.Angles(0, math.rad(Value.Value), 0));
            end;
        end;
    end;
end;