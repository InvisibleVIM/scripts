-- Decompiled with Potassium's decompiler.

local v1 = {};
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
game:GetService("TweenService");

function GrowLavaAdded(u2)
    -- upvalues: Client (copy)
    local Z = u2.Size.Z;
    Client.TweenModule.new(function(p3) -- Line: 11
        -- upvalues: Z (copy), u2 (copy)
        local v4 = (0.5 + 0.5 * p3) * Z;
        u2.Size = Vector3.new(0.2, v4, v4);
    end, 1, "Quad"):Play();
end;

function v1.Init() -- Line: 24
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("GrowLava", GrowLavaAdded);
end;

return v1;