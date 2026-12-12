Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.ReindeerIceRaceClient
-- Decompiled with Potassium's decompiler.

local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
Client.Events.IceSkatingLapsComplete:Connect(function(p1: userdata) -- Line: 6
    -- upvalues: Client (copy)
    for _, child in p1:GetChildren() do
        if child:HasTag("RefereeReindeer") then
            Client.Sound.Play("ChristmasHit1");
            Client.Events.ReindeerIceRaceComplete:FireServer(p1);

            return;
        end;
    end;
end);
Client.InteractionHandler.RegisterInteraction("RefereeReindeer", function() -- Line: 16
    -- upvalues: Client (copy)
    Client.PopUpUI.AddPopUp("This reindeer seems to be judging your skating", "christmas");
end);

return {};