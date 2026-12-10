-- Decompiled with Potassium's decompiler.

local v1 = {};
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
local RunService = game:GetService("RunService");

function SinkFoliage(u2, p3, u4, u5)
    -- upvalues: RunService (copy), Client (copy)
    task.delay(p3 / 2, function() -- Line: 9
        -- upvalues: u2 (copy), u4 (ref), RunService (ref), Client (ref), u5 (copy)
        if u2.Parent == nil then
            return;
        end;

        u4 = u4;
        local Pivot = u2:GetPivot();
        local _, v6 = u2:GetBoundingBox();
        local _ = v6.Y + 1;
        local v7 = 0;

        while v7 < u4 do
            v7 = v7 + RunService.Heartbeat:Wait();

            if u2.Parent == nil then
                return;
            end;

            local v8 = (math.min(v7 / u4, 1) * 0.7 + 0.3) * 0.06981317007977318;
            u2:PivotTo(Pivot * CFrame.Angles(math.sin(v7 * 15) * v8, 0, math.cos(v7 * 11) * v8));
        end;

        Client.Events.DestroyObject:Fire(u2, CFrame.new(u5), nil, true);
    end);
end;

Client.Events.SinkJungleFoliage:Connect(function(p9, p10, p11) -- Line: 56
    for _, v in pairs(p9) do
        if v.Model then
            SinkFoliage(v.Model, v.Delay, p10, p11);
        end;
    end;
end);

function v1.Init() -- Line: 64
end;

return v1;