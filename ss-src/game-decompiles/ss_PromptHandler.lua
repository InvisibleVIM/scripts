-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
local ItemEquipped = ReplicatedStorage:WaitForChild("Events"):WaitForChild("ItemEquipped");
local Players = game:GetService("Players");
Players.LocalPlayer:WaitForChild("ItemStatus");
local CollectionService = game:GetService("CollectionService");
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false);
ItemEquipped.OnClientEvent:Connect(function(p1) -- Line: 9
    -- upvalues: CollectionService (copy), Players (copy)
    local Tagged = CollectionService:GetTagged("PickupPlate");
    local Tagged2 = CollectionService:GetTagged("CuttingBoard");
    local Tagged3 = CollectionService:GetTagged("Plate");
    local Tagged4 = CollectionService:GetTagged("Trash");
    local Tagged5 = CollectionService:GetTagged("Place");
    local Tagged6 = CollectionService:GetTagged("Delivery");
    local Tagged7 = CollectionService:GetTagged("NoriMachine");
    local Tagged8 = CollectionService:GetTagged("RicePot");

    if p1 == "RawFish" or p1 == "RawVegetable" then
        for _, v in Tagged2 do
            if v.Parent.isActive.Value == false and (v.Parent.isReady.Value == false and v:GetAttribute("Owner") == Players.LocalPlayer.Name) then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged3 do
            if v:GetAttribute("Owner") == Players.LocalPlayer.Name then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged4 do
            v.Enabled = true;
        end;

        for _, v in Tagged5 do
            if v.Parent.isActive.Value == false and v:GetAttribute("Owner") == Players.LocalPlayer.Name then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged6 do
            v.Enabled = false;
        end;

        for _, v in Tagged7 do
            v.Enabled = false;
        end;

        for _, v in Tagged8 do
            v.Enabled = false;
        end;

        for _, v in Tagged do
            v.Enabled = false;
        end;

        return;
    end;

    if p1 == "RawNori" then
        for _, v in Tagged2 do
            v.Enabled = false;
        end;

        for _, v in Tagged3 do
            if v:GetAttribute("Owner") == Players.LocalPlayer.Name then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged4 do
            v.Enabled = true;
        end;

        for _, v in Tagged5 do
            if v.Parent.isActive.Value == false and v:GetAttribute("Owner") == Players.LocalPlayer.Name then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged6 do
            v.Enabled = false;
        end;

        for _, v in Tagged7 do
            if v.Parent.Parent.isActive.Value == false and (v.Parent.Parent.isReady.Value == false and v:GetAttribute("Owner") == Players.LocalPlayer.Name) then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged8 do
            v.Enabled = false;
        end;

        for _, v in Tagged do
            v.Enabled = false;
        end;

        return;
    end;

    if p1 == "Rice" then
        for _, v in Tagged2 do
            v.Enabled = false;
        end;

        for _, v in Tagged3 do
            if v:GetAttribute("Owner") == Players.LocalPlayer.Name then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged4 do
            v.Enabled = true;
        end;

        for _, v in Tagged5 do
            if v.Parent.isActive.Value == false and v:GetAttribute("Owner") == Players.LocalPlayer.Name then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged6 do
            v.Enabled = false;
        end;

        for _, v in Tagged7 do
            v.Enabled = false;
        end;

        for _, v in Tagged8 do
            if v.Parent.isCooking.Value == false and (v.Parent.isReady.Value == false and v:GetAttribute("Owner") == Players.LocalPlayer.Name) then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged do
            v.Enabled = false;
        end;

        return;
    end;

    if p1 == "CookedVegetable" or (p1 == "CookedFish" or (p1 == "CookedRice" or (p1 == "CookedNori" or p1 == "CookedSludge"))) then
        for _, v in Tagged2 do
            v.Enabled = false;
        end;

        for _, v in Tagged3 do
            if v:GetAttribute("Owner") == Players.LocalPlayer.Name then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged4 do
            v.Enabled = true;
        end;

        for _, v in Tagged5 do
            if v.Parent.isActive.Value == false and v:GetAttribute("Owner") == Players.LocalPlayer.Name then
                v.Enabled = true;
            else
                v.Enabled = false;
            end;
        end;

        for _, v in Tagged6 do
            v.Enabled = false;
        end;

        for _, v in Tagged7 do
            v.Enabled = false;
        end;

        for _, v in Tagged8 do
            v.Enabled = false;
        end;

        for _, v in Tagged do
            v.Enabled = false;
        end;

        return;
    end;

    if p1 ~= "Plate" then
        if p1 == "None" then
            for _, v in Tagged2 do
                v.Enabled = false;
            end;

            for _, v in Tagged3 do
                v.Enabled = false;
            end;

            for _, v in Tagged4 do
                v.Enabled = false;
            end;

            for _, v in Tagged5 do
                v.Enabled = false;
            end;

            for _, v in Tagged6 do
                v.Enabled = false;
            end;

            for _, v in Tagged7 do
                v.Enabled = false;
            end;

            for _, v in Tagged8 do
                v.Enabled = false;
            end;

            for _, v in Tagged do
                if v:GetAttribute("Owner") == Players.LocalPlayer.Name and v.Parent:GetAttribute("FoodAdded") == true then
                    v.Enabled = true;
                else
                    v.Enabled = false;
                end;
            end;
        end;

        return;
    end;

    for _, v in Tagged2 do
        v.Enabled = false;
    end;

    for _, v in Tagged3 do
        v.Enabled = false;
    end;

    for _, v in Tagged4 do
        v.Enabled = true;
    end;

    for _, v in Tagged5 do
        if v.Parent.isActive.Value == false and v:GetAttribute("Owner") == Players.LocalPlayer.Name then
            v.Enabled = true;
        else
            v.Enabled = false;
        end;
    end;

    for _, v in Tagged6 do
        v.Enabled = true;
    end;

    for _, v in Tagged7 do
        v.Enabled = false;
    end;

    for _, v in Tagged8 do
        v.Enabled = false;
    end;

    for _, v in Tagged do
        v.Enabled = false;
    end;
end);
ReplicatedStorage:WaitForChild("Events"):WaitForChild("ActivatePrompt").OnClientEvent:Connect(function(p2, p3) -- Line: 442
    if p3 == true then
        p2.Enabled = true;

        return;
    end;

    p2.Enabled = false;
end);