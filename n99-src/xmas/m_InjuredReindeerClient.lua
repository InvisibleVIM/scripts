Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.InjuredReindeerClient
-- Decompiled with Potassium's decompiler.

local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local CollectionService = game:GetService("CollectionService");

function u1.FindSled(p2: userdata, p3: string) -- Line: 10
    -- upvalues: CollectionService (copy), LocalPlayer (copy)
    local Position = p2:GetPivot().Position;
    local v4 = 30;
    local v5 = nil;

    for _, v in CollectionService:GetTagged("Sled") do
        if v:IsDescendantOf(workspace.Structures) then
            local Attribute = v:GetAttribute("Driver");

            if not Attribute or Attribute == LocalPlayer.UserId then
                local v6 = v:FindFirstChild("Cargo") and v.Cargo:FindFirstChild(p3);

                if v6 then
                    local Magnitude = (v:GetPivot().Position - Position).Magnitude;

                    if Magnitude <= 30 then
                        if Attribute == LocalPlayer.UserId or v:GetAttribute("LocalDriver") == LocalPlayer.UserId then
                            return v;
                        end;

                        if Magnitude <= v4 then
                            v5 = v;
                            v4 = Magnitude;
                        end;
                    end;
                end;
            end;
        end;
    end;

    return v5;
end;

Client.InteractionHandler.RegisterInteraction("HelpInjuredReindeer", function(p7: userdata) -- Line: 39
    -- upvalues: u1 (copy), Client (copy)
    local v8 = u1.FindSled(p7, "Reindeer");

    if not v8 then
        Client.PopUpUI.AddPopUp("You need to find some way to move the reindeer", "christmas");

        return;
    end;

    if v8.Cargo.Reindeer:GetAttribute("CargoVisible") then
        Client.PopUpUI.AddPopUp("The sled already has a reindeer on board", "christmas");

        return;
    end;

    Client.PopUpUI.AddPopUp("The reindeer climbs on board", "christmas");
    Client.Events.LoadReindeerOnSled:FireServer(p7, v8);
end);

return u1;