-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local u2 = { "Stew", "Berry", "Chilli", "Hearty Stew", "Shark", "Seafood Chowder", "Steak Dinner", "Pumpkin Soup", "BBQ Ribs", "Carrot Cake", "Jar o\' Jelly", "Candy Apple", "Cotton Candy", "Pumpkin Pie", "Candy Corn", "Turkey Legs", "Casserole", "Berry Juice", "Roast Turkey", "Corn on the Cob", "Stuffed Peppers", "Stuffing Bowl", "Sweet Potato Pie", "Spicy Swordfish", "Candied Yams", "Cranberry Swordfish", "BBQ Ribs", "Hearty Thanksgiving Meal", "Strawberry", "Candied Meat", "Meat? Sandwich", "Giant Lollypop", "Rock Cake" };
local u3 = { "Berry", "Chilli", "Strawberry" };

function AddCrockpot(u4)
    -- upvalues: u2 (copy), Client (copy), u3 (copy), LocalPlayer (copy)
    u4:WaitForChild("TouchZone").Touched:Connect(function(p5) -- Line: 16
        -- upvalues: u4 (copy), u2 (ref), Client (ref), u3 (ref), LocalPlayer (ref)
        local Parent = p5.Parent;

        if Parent:GetAttribute("CrockPotBanned") or (Parent:GetAttribute("PreparedMeal") or (Parent:GetAttribute("ToolName") == "Consumable" or string.find(Parent.Name, "Shark"))) then
            return;
        end;

        if u4:GetAttribute("Ingredients") >= 3 then
            return;
        end;

        if u4:GetAttribute("Cooking") then
            return;
        end;

        if p5:GetAttribute("Crockpot") then
            return;
        end;

        if u4:GetAttribute("CanTake") then
            return;
        end;

        if table.find(u2, Parent.Name) and not (Client.Utility.IsFlameActive("Thanksgiving Flame") and table.find(u3, Parent.Name)) then
            return;
        end;

        if Parent and (Parent.Parent and (Parent:GetAttribute("RestoreHunger") or Parent:GetAttribute("CrockpotIngredient"))) then
            local Attribute = Parent:GetAttribute("Owner");

            if Attribute == nil or Attribute == LocalPlayer.UserId then
                local Parent2 = Parent.Parent;
                task.spawn(function() -- Line: 42
                end);
                Parent.Parent = nil;
                local v6 = Client.Events.RequestCrockpotItem:InvokeServer(u4, Parent);

                if not (v6 and v6.Success) then
                    Parent.Parent = Parent2;

                    return;
                end;

                Client.Sound.Play("AddCrockpot", {
                    Duplicate = true
                });
            end;
        end;
    end);
end;

function v1.Init() -- Line: 60
    task.spawn(function() -- Line: 61
    end);
end;

Client.Utility.ForAllTagged("Crockpot", AddCrockpot);

return v1;