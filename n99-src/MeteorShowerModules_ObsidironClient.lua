-- Decompiled with Potassium's decompiler.

local v1 = {};
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
local RunService = game:GetService("RunService");
local Random_new_ret = Random.new();
local u2 = {
    Encased = "Raw",
    Raw = "Scalding Obsidiron Ingot",
    ["Scalding Obsidiron Ingot"] = "Obsidiron Ingot",
    ["Obsidiron Ingot"] = "Charged Obsidiron"
};
local u3 = {
    Encased = "ObsidianRockCrack",
    Raw = "ObsidironSmelt",
    Scalding_Obsidiron_Ingot = "ObsidironSizzle"
};
local u9 = {
    Encased = function(u4) -- Line: 25
        -- upvalues: Random_new_ret (copy)
        task.spawn(function() -- Line: 26
            -- upvalues: u4 (copy), Random_new_ret (ref)
            local Stone = u4.Ore.Stone;

            for i = 1, 6 do
                local u5 = Stone:Clone();
                task.spawn(function() -- Line: 31
                    -- upvalues: Random_new_ret (ref), u5 (copy)
                    task.wait(2 + Random_new_ret:NextNumber() * 0.5);
                    u5:Destroy();
                end);
                u5.WeldConstraint:Destroy();
                u5.Size = u5.Size * (0.3 + Random_new_ret:NextNumber() * 0.3);
                local CFrame = Stone.CFrame;
                local v6 = Random_new_ret:NextNumber() - 0.5;
                local v7 = Random_new_ret:NextNumber() - 0.5;
                local v8 = Random_new_ret:NextNumber() - 0.5;
                u5.CFrame = CFrame + Vector3.new(v6, v7, v8);
                u5.CanCollide = true;
                u5.Parent = workspace.Particles;
                local _ = i;
            end;
        end);
    end
};

function AnimateStateChange(p10, p11)
    -- upvalues: u9 (copy), u3 (copy), Client (copy)
    local string_gsub_ret = string.gsub(p11, " ", "_");

    if p10:GetAttribute("Animated_" .. string_gsub_ret) then
        return;
    end;

    p10:SetAttribute("Animated_" .. string_gsub_ret, true);

    if u9[string_gsub_ret] then
        u9[string_gsub_ret](p10);
    end;

    if u3[string_gsub_ret] then
        Client.Sound.Play(u3[string_gsub_ret], {
            Volume = 0.6,
            Instance = p10.PrimaryPart
        });
    end;

    if p10:FindFirstChild("Transformation") then
        for _, child in pairs(p10.Transformation:GetChildren()) do
            if child:IsA("ParticleEmitter") then
                child:Emit(child:GetAttribute("EmitCount") or 2);
            end;
        end;
    end;
end;

function ProgressOre(u12, p13, p14)
    -- upvalues: u2 (copy), Client (copy)
    if u12:GetAttribute("LocalOreState") then
        return;
    end;

    local Attribute = u12:GetAttribute("OreState");

    if p13 ~= Attribute then
        return;
    end;

    u12:SetAttribute("LocalOreState", u2[Attribute]);
    AnimateStateChange(u12, p13);
    task.spawn(function() -- Line: 90
        -- upvalues: u12 (copy)
        for i = 0, 2, 0.1 do
            task.wait(0.1);
            local _ = i;
        end;

        u12:SetAttribute("LocalOreState", nil);
    end);
    Client.Events.RequestProgressObsidiron:InvokeServer(u12, p13, p14);
end;

function UpdateModel(p15)
    local v16 = p15:GetAttribute("LocalOreState") or p15:GetAttribute("OreState");

    for _, descendant in pairs(p15:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Transparency = 1;

            if descendant.Material == Enum.Material.Glass then
                descendant.Material = Enum.Material.SmoothPlastic;
            end;
        elseif descendant:IsA("PointLight") then
            descendant.Enabled = false;
        elseif descendant:IsA("ParticleEmitter") then
            descendant.Enabled = false;
        end;
    end;

    if v16 == "Encased" then
        for _, descendant in pairs(p15.Ore:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Transparency = 0;
            end;
        end;

        return;
    end;

    if v16 == "Raw" then
        for _, descendant in pairs(p15.Ore:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Transparency = descendant.Name == "Stone" and 1 or 0;
            elseif descendant:IsA("ParticleEmitter") then
                descendant.Enabled = true;
            end;
        end;

        return;
    end;

    if v16 == "Charged Obsidiron" then
        for _, descendant in pairs(p15.Ore:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant.Name ~= "Main" then
                descendant.Transparency = 0;
            elseif descendant:IsA("ParticleEmitter") or descendant:IsA("PointLight") then
                descendant.Enabled = true;
            end;
        end;

        return;
    end;

    local v17 = p15:FindFirstChild(v16);

    if v17 then
        for _, descendant in pairs(v17:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant.Name ~= "Main" then
                descendant.Transparency = 0;
            elseif descendant:IsA("PointLight") then
                descendant.Enabled = true;
            end;
        end;
    end;
end;

function ObsidironAdded(u18)
    -- upvalues: RunService (copy)
    local u19 = nil;
    local u20 = nil;

    local function updateState() -- Line: 159
        -- upvalues: u18 (copy), u20 (ref), u19 (ref), RunService (ref)
        UpdateModel(u18);
        local Attribute = u18:GetAttribute("OreState");

        if u20 == Attribute then
            return;
        end;

        if u20 then
            AnimateStateChange(u18, u20);
        end;

        u20 = Attribute;

        if u19 then
            u19:Disconnect();
        end;

        if Attribute == "Encased" then
            local u21 = nil;
            u19 = RunService.Stepped:Connect(function() -- Line: 178
                -- upvalues: u18 (ref), u21 (ref)
                local AssemblyLinearVelocity = u18.PrimaryPart.AssemblyLinearVelocity;

                if u21 then
                    local Magnitude = AssemblyLinearVelocity.Magnitude;
                    local Magnitude2 = u21.Magnitude;
                    local Magnitude3 = (u21 - AssemblyLinearVelocity).Magnitude;
                    u18.PrimaryPart:GetTouchingParts();

                    if Magnitude < 30 and (Magnitude2 > 50 and Magnitude3 > 70) then
                        ProgressOre(u18, "Encased");
                    end;
                end;

                u21 = AssemblyLinearVelocity;
            end);
        end;
    end;

    u18:GetAttributeChangedSignal("LocalOreState"):Connect(function() -- Line: 199
        -- upvalues: updateState (copy)
        updateState();
    end);
    u18:GetAttributeChangedSignal("OreState"):Connect(function() -- Line: 202
        -- upvalues: updateState (copy)
        updateState();
    end);
    updateState();
    u18:WaitForChild("TouchZone").Touched:Connect(function(p22) -- Line: 208
        -- upvalues: u18 (copy)
        if u18:GetAttribute("LocalOreState") then
            return;
        end;

        if p22:GetAttribute("IsLava") and u18:GetAttribute("OreState") == "Raw" then
            ProgressOre(u18, "Raw", p22);

            return;
        end;

        if p22:HasTag("Water") and (not p22:GetAttribute("IsLava") and u18:GetAttribute("OreState") == "Scalding Obsidiron Ingot") then
            ProgressOre(u18, "Scalding Obsidiron Ingot", p22);
        end;
    end);
end;

function v1.Init() -- Line: 227
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("Obsidiron", ObsidironAdded);
end;

return v1;