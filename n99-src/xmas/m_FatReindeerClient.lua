Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.FatReindeerClient
-- Decompiled with Potassium's decompiler.

local RunService = game:GetService("RunService");
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
Client.InteractionHandler.RegisterInteraction("TakeReindeerFoodCrate", function(p1: userdata) -- Line: 8
    -- upvalues: Client (copy)
    if p1:GetAttribute("CargoVisible") == false then
        return;
    end;

    local v2 = Client.InjuredReindeerClient.FindSled(p1, "Reindeer Food");

    if not v2 then
        Client.PopUpUI.AddPopUp("You need some way to transport this food crate", "christmas");

        return;
    end;

    if v2.Cargo["Reindeer Food"]:GetAttribute("CargoVisible") then
        Client.PopUpUI.AddPopUp("The sled already has a food crate on board", "christmas");

        return;
    end;

    Client.PopUpUI.AddPopUp("The food crate is loaded onto the sled", "christmas");
    Client.Events.LoadFoodCrateOnSled:FireServer(p1, v2);
end);
Client.InteractionHandler.RegisterInteraction("GiveReindeerFood", function(p3: userdata) -- Line: 25
    -- upvalues: Client (copy), RunService (copy)
    for _, child in p3.Parent:GetChildren() do
        if child.Name == "Reindeer Food" and child:GetAttribute("CargoVisible") then
            Client.PopUpUI.AddPopUp("The reindeer already has food", "christmas");

            return;
        end;
    end;

    local v4 = Client.InjuredReindeerClient.FindSled(p3, "Reindeer Food");
    local v5;

    if v4 then
        v5 = v4.Cargo["Reindeer Food"]:GetAttribute("CargoVisible");
    else
        v5 = v4;
    end;

    if not (v5 or RunService:IsStudio()) then
        Client.PopUpUI.AddPopUp("The reindeer is hungry. Bring it some food", "christmas");

        return;
    end;

    Client.PopUpUI.AddPopUp("The reindeer tucks into the food", "christmas");

    if not v5 then
        v4 = nil;
    end;

    Client.Events.GiveFoodToChubbyReindeer:FireServer(p3, v4);
end);

return {};