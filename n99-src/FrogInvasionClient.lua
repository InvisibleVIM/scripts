-- Decompiled with Potassium's decompiler.

local v1 = {};
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
local u2 = false;
Client.Events.StartFrogInvasion:Connect(function() -- Line: 8
    -- upvalues: u2 (ref), Client (copy)
    u2 = true;
    task.spawn(function() -- Line: 11
        -- upvalues: Client (ref)
        Client.PopUpUI.AddPopUp("something is emerging from the ponds..", "alien");
        Client.Sound.Play("FrogEvent");
    end);
end);

function v1.Init() -- Line: 18
end;

return v1;