-- Decompiled with Potassium's decompiler.

if require(game.ReplicatedStorage.Util.Realm).getCurrentRealmDifficultyAsync() < 3 then
    return;
end;

local v1 = Vector3.new(1, 1, 1) * (1 / 0);
local v2 = { { "Map", "Temple of Time", "NewStairs", "Step1" }, { "Map", "Temple of Time", "ClockRoomExit" }, { "_WorldOrigin", "LightingZones", "TempleOfTimeStairs" } };
local v3 = {};

while true do
    if not task.wait() then
        return;
    end;

    for i, v in pairs(v2) do
        if not (v3[i] and v3[i].Parent) then
            local l_workspace = workspace;

            for _, v4 in pairs(v) do
                l_workspace = l_workspace:FindFirstChild(v4);

                if not l_workspace then
                    break;
                end;
            end;

            if not l_workspace then
                break;
            end;

            v3[i] = l_workspace;
        end;
    end;

    local v4 = v3[1];
    local u5 = v3[2];
    local v6 = v3[3];
    local v7 = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart");

    if v4 and (u5 and (v6 and v7)) then
        if game.Players.LocalPlayer.Character:FindFirstChild("ValidClockRoom") then
            pcall(function() -- Line: 35
                -- upvalues: u5 (copy)
                u5.Transparency = 1;
                u5.CanCollide = false;
                u5.CanTouch = false;
                workspace._WorldOrigin.LightingZones.TempleOfTimeStairs:SetAttribute("Disabled", true);
            end);
        else
            pcall(function() -- Line: 40
                -- upvalues: u5 (copy)
                u5.Transparency = 0;
                u5.CanCollide = true;
                u5.CanTouch = true;
                workspace._WorldOrigin.LightingZones.TempleOfTimeStairs:SetAttribute("Disabled", false);
            end);
        end;

        if not workspace._WorldOrigin.LightingZones.TempleOfTimeStairs:GetAttribute("Disabled") then
            if v7.Position.Y >= v4.Position.Y - 20 and (v7.Position.Z >= v4.Position.Z - 47 and v7.Position.Z <= v4.Position.Z + 47) then
                if v7.Position.X > v1.X and v7.Position.X >= v4.Position.X + 176 then
                    v7.CFrame = v7.CFrame - Vector3.new(88, 49.544, 0);
                    wait(0.2);
                end;
            else
                wait(1);
            end;
        end;
    end;

    if v7 then
        v1 = v7.Position;
    end;
end;