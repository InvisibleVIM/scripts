-- Decompiled with Potassium's decompiler.

local Players = game:GetService("Players");
local Global = require(game.ReplicatedStorage.Global);
local v1 = {};
local u2 = setmetatable({}, {
    __mode = "k"
});

function v1.isGuiTouch(p3: userdata) -- Line: 7
    -- upvalues: u2 (copy), Players (copy)
    if p3.UserInputType ~= Enum.UserInputType.Touch then
        return false;
    end;

    local v4 = u2[p3];

    if v4 ~= nil then
        return v4;
    end;

    local v5 = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui");

    if v5 then
        local Position = p3.Position;

        for _, v in v5:GetGuiObjectsAtPosition(Position.X, Position.Y) do
            if v:IsA("GuiButton") then
                u2[p3] = true;

                return true;
            end;
        end;
    end;

    u2[p3] = false;

    return false;
end;

function v1.isM1Blocked() -- Line: 32
    -- upvalues: Global (copy)
    return Global.busy and true or false or (Global.mobileSelection ~= nil and Global.mobileSelection ~= "G" and true or (Global.mobileSoru == true and true or (Global.tapCooldown or 0) > os.clock()));
end;

return v1;