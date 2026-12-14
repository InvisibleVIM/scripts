-- Decompiled with Potassium's decompiler.

require(game.ReplicatedStorage.MovesetTypes);
local HttpService = game:GetService("HttpService");
local l_require = require;
local u1 = {
    Z = Enum.KeyCode.Z,
    X = Enum.KeyCode.X,
    C = Enum.KeyCode.C,
    V = Enum.KeyCode.V,
    F = Enum.KeyCode.F,
    TAP = Enum.KeyCode.G
};

local function isAwakenedSet(p2: userdata) -- Line: 35
    return string.match(p2.Name, "%(Awakened%)$") ~= nil;
end;

local ContextActionService = game:GetService("ContextActionService");
local GuiService = game:GetService("GuiService");
local UserInputService = game:GetService("UserInputService");
local Display = require(game.ReplicatedStorage.Packages.Display);
local MobileUIController = require(game.ReplicatedStorage.Controllers.UI.MobileUIController);
local InputTelemetryController = require(game.ReplicatedStorage.Controllers.InputTelemetryController);
local LastInput = require(game.ReplicatedStorage.Modules.LastInput);
local spawnFunction = require(game.ReplicatedStorage.Util.spawnFunction);
local Global = require(game.ReplicatedStorage.Global);
local Inventory = require(game.ReplicatedStorage.Controllers.UI.Inventory);
local AttributeCounter = require(game.ReplicatedStorage.Util.AttributeCounter);
local Notification = require(game.ReplicatedStorage.Notification);
local GamepadConversion = require(game.ReplicatedStorage.GamepadConversion);
local FruitSkills = require(game.ReplicatedStorage.FruitSkills);
local Mouse = require(game.ReplicatedStorage.Mouse);
local FruitSkillUtil = require(game.ReplicatedStorage.Modules.FruitSkillUtil);
local u7 = require(game.ReplicatedStorage.Util.LoggerBuilder).new():tag("Fruit"):display(Display.JSON.new():setOverride(function(p3, p4, p5, p6) -- Line: 63
    -- upvalues: Global (copy)
    return p3 == Global and "_G*" or (p3 == shared and "shared*" or nil);
end):build()):traceback():build();
local u8 = {};

for i, v in u1 do
    u8[v] = i;
end;

local function triggerFor(p9) -- Line: 101
    -- upvalues: u8 (copy)
    return u8[p9] or string.upper((string.char(p9.Value)));
end;

local function fruitName(p10: string) -- Line: 109
    return string.match(p10, "(((%u)%-?)([^-.]+))$") or p10;
end;

local function isAwakenedMovesetName(p11: string) -- Line: 118
    return string.match(p11, "%(Awakened%)$") ~= nil;
end;

local function normalizeMovesetEntry(p12: string, p13: any) -- Line: 122
    if type(p13) == "string" then
        return p13, p12;
    end;

    if type(p13) ~= "table" then
        return nil, nil;
    end;

    local v14 = p13.moveset or (p13.Moveset or p13[1]);
    local v15 = p13.move or p13.Move or (p13.key or p13.Key or (p13[2] or p12));

    if type(v14) == "string" and type(v15) == "string" then
        return v14, v15;
    end;

    return nil, nil;
end;

local function getFruitSkillName(p16: string, p17: string) -- Line: 140
    -- upvalues: FruitSkills (copy)
    local v18 = string.match(p16, "%(Awakened%)$") ~= nil;

    if v18 then
        p16 = string.gsub(p16, " %(Awakened%)$", "");
    end;

    local v19 = FruitSkills[p16];

    if v19 then
        v19 = v19[v18 and 2 or 1];
    end;

    if type(v19) ~= "table" then
        return nil;
    end;

    for _, v in v19 do
        if v[1] == p17 and type(v[3]) == "string" then
            return v[3];
        end;
    end;

    return nil;
end;

local function getToolMoveset(p20: userdata) -- Line: 162
    local Moveset = p20:FindFirstChild("Moveset");

    if not (Moveset and Moveset:IsA("ModuleScript")) then
        return nil;
    end;

    local success, result = pcall(require, Moveset);

    if not success then
        warn((`failed to read Moveset for "{p20.Name}": {result}`));

        return nil;
    end;

    if type(result) == "table" then
        return result;
    end;

    warn((`bad Moveset module for "{p20.Name}"`));

    return nil;
end;

local function getToolMovesetSkillName(p21: userdata, p22: string, p23: boolean) -- Line: 182
    -- upvalues: getToolMoveset (copy), normalizeMovesetEntry (copy), getFruitSkillName (copy)
    local v24 = getToolMoveset(p21);

    if not v24 then
        return nil;
    end;

    local v25;

    if type(v24.Awakened) == "table" then
        v25 = v24.Awakened;
    else
        v25 = nil;
    end;

    local v26;

    if p23 then
        if v25 then
            v26 = v25[p22] ~= nil;
        else
            v26 = v25;
        end;
    else
        v26 = p23;
    end;

    local v27;

    if v26 then
        v27 = v25[p22];
    else
        v27 = v24[p22];
    end;

    local v28, v29 = normalizeMovesetEntry(p22, v27);

    if not (v28 and v29) then
        return nil;
    end;

    if p23 and not v26 and string.match(v28, "%(Awakened%)$") == nil then
        v28 = `{v28} (Awakened)`;
    end;

    return getFruitSkillName(v28, v29);
end;

local function getStreamedBindingSkillName(p30: userdata, u31: string, p32: boolean) -- Line: 205
    -- upvalues: getFruitSkillName (copy)
    local LocalPlayer = game.Players.LocalPlayer;

    if LocalPlayer then
        LocalPlayer = LocalPlayer:FindFirstChildOfClass("PlayerGui");
    end;

    if LocalPlayer then
        LocalPlayer = LocalPlayer:FindFirstChild("MovesetModules");
    end;

    if LocalPlayer then
        LocalPlayer = LocalPlayer:FindFirstChild(p30.Name);
    end;

    if LocalPlayer then
        LocalPlayer = LocalPlayer:FindFirstChild("Bindings");
    end;

    if LocalPlayer then
        LocalPlayer = LocalPlayer:FindFirstChild(u31);
    end;

    if not LocalPlayer then
        return nil;
    end;

    local function nameFor(p33: boolean) -- Line: 215
        -- upvalues: LocalPlayer (copy), u31 (copy), getFruitSkillName (ref)
        local Attribute = LocalPlayer:GetAttribute(p33 and "AwakenedMoveset" or "Moveset");

        if type(Attribute) ~= "string" then
            return nil;
        end;

        local Attribute2 = LocalPlayer:GetAttribute(p33 and "AwakenedMove" or "Move");

        if type(Attribute2) ~= "string" then
            Attribute2 = u31;
        end;

        return getFruitSkillName(Attribute, Attribute2);
    end;

    if p32 then
        local Attribute = LocalPlayer:GetAttribute("AwakenedMoveset");
        local v34;

        if type(Attribute) == "string" then
            local Attribute2 = LocalPlayer:GetAttribute("AwakenedMove");

            if type(Attribute2) ~= "string" then
                Attribute2 = u31;
            end;

            v34 = getFruitSkillName(Attribute, Attribute2);
        else
            v34 = nil;
        end;

        if v34 then
            return v34;
        end;
    end;

    local Attribute = LocalPlayer:GetAttribute("Moveset");

    if type(Attribute) ~= "string" then
        return nil;
    end;

    local Attribute2 = LocalPlayer:GetAttribute("Move");

    if type(Attribute2) == "string" then
        u31 = Attribute2;
    end;

    return getFruitSkillName(Attribute, u31);
end;

local function createFruitClient(u35: userdata, u36: any, p37: any) -- Line: 237
    -- upvalues: u7 (copy), Global (copy), u8 (copy), GamepadConversion (copy), InputTelemetryController (copy), LastInput (copy), Notification (copy), FruitSkillUtil (copy), AttributeCounter (copy), Inventory (copy), Mouse (copy), getStreamedBindingSkillName (copy), getToolMovesetSkillName (copy), FruitSkills (copy), MobileUIController (copy), spawnFunction (copy), ContextActionService (copy), UserInputService (copy), GuiService (copy)
    local MobileCombatInput = require(game.ReplicatedStorage.Modules.MobileCombatInput);
    local u38 = u7.extend((`"{u35.Parent and u35.Parent.Name}" script`));
    u38.info((`fn called: (script={u35})`));
    u38.trace(function() -- Line: 241
        -- upvalues: u36 (copy)
        return "env", u36;
    end);
    local u39 = tick();
    local Parent = u35.Parent;
    local v40 = `FruitClient requires moveset data for {Parent.Name}`;
    local u41 = assert(p37, v40);

    local function getCooldownScale(p42: string) -- Line: 252
        -- upvalues: Parent (copy)
        return Parent:GetAttribute("Cooldown" .. p42) or 1;
    end;

    local function isKeyAwakened(p43: string) -- Line: 259
        -- upvalues: Parent (copy), u41 (copy)
        local AwakenedMoves = Parent:FindFirstChild("AwakenedMoves");

        if not (AwakenedMoves and AwakenedMoves:FindFirstChild(p43)) then
            return false;
        end;

        local Awakening = u41.Awakening;
        local v44;

        if Awakening == nil then
            v44 = false;
        else
            v44 = Awakening.Cost[p43] ~= nil and true or Awakening.Cooldown[p43] ~= nil;
        end;

        return v44;
    end;

    u38.trace(function() -- Line: 267
        -- upvalues: u41 (copy)
        return "data", u41;
    end);

    if not Parent.Parent then
        u38.trace("returning early because no tool parent");

        return;
    end;

    if not Parent.Parent:IsA("Model") then
        repeat
            Parent.AncestryChanged:Wait();
        until Parent.Parent:IsA("Model");
    end;

    if not Parent:FindFirstChild("RemoteEvent") then
        repeat
            task.wait();
        until Parent:FindFirstChild("RemoteEvent");
    end;

    local u45 = nil;
    Parent.ChildAdded:Connect(function(p46) -- Line: 287
        -- upvalues: u45 (ref)
        if p46:GetAttribute("Legacy") and p46:IsA("RemoteEvent") then
            u45 = p46;
            u45.Name = "LegacyRemoteEvent";
        end;
    end);

    for _, child in Parent:GetChildren() do
        if child:GetAttribute("Legacy") and child:IsA("RemoteEvent") then
            u45 = child;
            u45.Name = "LegacyRemoteEvent";
            break;
        end;
    end;

    local u47 = Parent:FindFirstChild("MousePos") or Parent:FindFirstChild("Mouse");
    local Holding = Parent:FindFirstChild("Holding");

    if u47 and Holding then
        local u48 = {};
        local u49 = Global[""](u35, u36);
        u7.trace(function() -- Line: 311
            -- upvalues: u49 (copy)
            return "xyz", u49;
        end);
        local LocalPlayer = game.Players.LocalPlayer;
        LocalPlayer:GetMouse();
        local Character = LocalPlayer.Character;
        assert(Character, "bad char");
        local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart");
        assert(HumanoidRootPart, "bad hrp");
        local u50 = Character:FindFirstChildOfClass("Humanoid");
        assert(u50, "bad humanoid");
        local u51 = false;
        local u52 = {};
        local u53 = {};

        local function getSpeed(p54: string?) -- Line: 328
            -- upvalues: Parent (copy), Character (copy), LocalPlayer (copy)
            local v55 = Parent.ToolTip or "poasjdghjoisadhjg";
            local v56 = v55 == "Blox Fruit" and "Fruit" or v55;
            local v57 = Character:GetAttribute(v56 .. "Cooldown") or 0;
            local v58 = Character:GetAttribute("AllCooldown") or 0;
            assert(v57 and v58, "bad cds");
            local v59;

            if p54 then
                v59 = Character:GetAttribute(v56 .. tostring(p54) .. "Cooldown") or 0;

                if p54 == "TAP" then
                    v57 = 0;
                    v58 = 0;
                end;
            else
                v59 = 0;
            end;

            return (1 - (v57 + v58 + v59)) * (LocalPlayer:GetAttribute("NSUNS") and 0 or 1);
        end;

        local u60 = {
            MainCheck = {},
            OtherCheck = {}
        };

        local function animateCooldown(p61: any, p62: number?, p63: number?, p64: boolean?, u65: number?) -- Line: 366
            -- upvalues: u38 (copy), u8 (ref), Parent (copy), u7 (ref), getSpeed (copy), u41 (copy), Parent (copy), u52 (copy), u60 (copy)
            local v66 = u38.extend("animateCooldown");
            v66.info((`fn called: (input={p61}, f={p62}, fast={p63})`));
            local u67 = u8[p61] or string.upper((string.char(p61.Value)));

            if u67 == "TAP" then
                return;
            end;

            local v68 = game.Players.LocalPlayer.PlayerGui.Main.Skills:WaitForChild(Parent.Name, 0.1);

            if not v68 then
                u7.warn((`failed to find skills gui for {Parent.Name}`));

                return;
            end;

            local v69 = v68:FindFirstChild(u67);

            if v69 then
                if v69 then
                    local u70 = p63 or 0;
                    assert(u70, "bad fast");
                    local v71 = getSpeed(u67);
                    local Cooldown = v69:FindFirstChild("Cooldown");
                    Cooldown = Cooldown;
                    local v72;

                    if Cooldown then
                        v72 = Cooldown:IsA("GuiObject");
                    else
                        v72 = Cooldown;
                    end;

                    assert(v72, "bad frame at \"Cooldown\"");

                    if u65 ~= nil then
                        local math_clamp_ret = math.clamp(Cooldown.Size.X.Scale, 0, 1);
                        u70 = u65 <= 0 and 1 or (math_clamp_ret <= 0 and 0 or 1 - math_clamp_ret);
                    end;

                    Cooldown.Size = UDim2.new(1 - u70, 0, 1, -1);
                    Cooldown:TweenSize(UDim2.new(1 - u70, 0, 1, -1), Enum.EasingDirection.Out, Enum.EasingStyle.Linear, 0, true);

                    if p62 == 0 then
                        local v73 = u41.Cooldown[u67];

                        if type(v73) == "function" then
                            v73 = v73(Parent);
                        end;

                        local u74 = (v73 or 1) * (Parent:GetAttribute("Cooldown" .. u67) or 1);
                        local AwakenedMoves = Parent:FindFirstChild("AwakenedMoves");
                        local v75;

                        if AwakenedMoves and AwakenedMoves:FindFirstChild(u67) then
                            local Awakening = u41.Awakening;

                            if Awakening == nil then
                                v75 = false;
                            else
                                v75 = Awakening.Cost[u67] ~= nil and true or Awakening.Cooldown[u67] ~= nil;
                            end;
                        else
                            v75 = false;
                        end;

                        if v75 then
                            if not u41.Awakening then
                                v66.fatal(function() -- Line: 412
                                    -- upvalues: u41 (ref)
                                    return "no awakening set for", u41;
                                end);
                            end;

                            assert(u41.Awakening, "no awakening set for data");
                            local v76 = u41.Awakening.Cooldown[u67];

                            if type(v76) == "function" then
                                v76 = v76(Parent);
                            end;

                            u74 = (v76 or 1) * (Parent:GetAttribute("Cooldown" .. u67) or 1);
                        end;

                        local v77 = u65 or u74 * v71 * 1.5 * (1 - u70);
                        game.ReplicatedStorage.Events.PlaySkillCooldownAnimation:Fire(Parent.Name, u67, v77);
                        Cooldown:TweenSize(UDim2.new(0, 0, 1, -1), Enum.EasingDirection.Out, Enum.EasingStyle.Linear, v77, true);
                        u52[u67] = false;

                        local function loop(p78: number, p79: string) -- Line: 437
                            -- upvalues: u60 (ref), u67 (copy), getSpeed (ref), u65 (copy), u74 (ref), u70 (ref), Cooldown (copy)
                            u60[p79][u67] = (u60[p79][u67] or 0) + 1;
                            local v80 = u60[p79][u67];
                            local v81 = p78 or 1;
                            assert(v81, "bad alpha");
                            local v82 = tick();
                            local v83 = false;

                            while true do
                                local v84 = tick() - v82;

                                if v80 ~= u60[p79][u67] then
                                    v83 = true;
                                    break;
                                end;

                                local v85 = getSpeed(u67);

                                if v85 == 0 then
                                    break;
                                end;

                                local v86 = (u65 or u74 * v85 * 1.5 * (1 - u70)) * v81;

                                if v86 ~= v86 then
                                    break;
                                end;

                                if v86 <= v84 then
                                    if v81 == 1 then
                                        pcall(function() -- Line: 469
                                            -- upvalues: Cooldown (ref)
                                            Cooldown:TweenSize(UDim2.new(0, 0, 1, -1), Enum.EasingDirection.Out, Enum.EasingStyle.Linear, 0, true);
                                        end);
                                    end;

                                    break;
                                end;

                                task.wait();
                            end;

                            return not v83;
                        end;

                        if p64 == false then
                            u60.OtherCheck[u67] = (u60.OtherCheck[u67] or 0) + 1;
                        else
                            coroutine.resume(coroutine.create(function() -- Line: 489
                                -- upvalues: loop (copy), u52 (ref), u67 (copy)
                                if loop(0.6, "OtherCheck") then
                                    u52[u67] = true;
                                end;
                            end));
                        end;

                        if loop(1, "MainCheck") then
                            u52[u67] = false;
                        end;
                    elseif p62 == 1 then
                        Cooldown.Size = UDim2.new(0, 0, 1, -1);
                        Cooldown:TweenSize(UDim2.new(0, 0, 1, -1), Enum.EasingDirection.Out, Enum.EasingStyle.Linear, 0, true);
                    end;
                end;

                return;
            end;

            u7.warn((`failed to find skills gui key for {u67}`));
        end;

        local u87 = {};

        function u87.add(u88, p89, p90) -- Line: 520
            -- upvalues: u38 (copy), u87 (copy), u8 (ref), u41 (copy), u53 (copy), Parent (copy), Parent (copy), animateCooldown (copy), u39 (copy), getSpeed (copy), Character (copy)
            local v91 = u38.extend((`add-{u88}`));
            v91.info((`called fn: (key={u88}, func={p89}, funcAwakening={p90})`));
            u87[u88] = {
                p89,
                true,
                false,
                p90
            };
            v91.trace(function() -- Line: 524
                -- upvalues: u87 (ref)
                return "current attacks", u87;
            end);
            local u92 = u8[u88] or string.upper((string.char(u88.Value)));

            if u88 == Enum.KeyCode.V then
                if u41.Lvl and u41.Lvl[u92] then
                    u87[u88][2] = false;
                    task.spawn(function() -- Line: 531
                        -- upvalues: u53 (ref), u88 (copy), Parent (ref), u41 (ref), u92 (copy), Parent (ref), animateCooldown (ref), u39 (ref), getSpeed (ref), u87 (ref)
                        u53[u88] = (u53[u88] or 0) + 1;
                        local v93 = u53[u88];
                        local Level = Parent:WaitForChild("Level", 10);
                        assert(Level, "no tool level found");
                        local v94 = u41.Lvl[u92];
                        assert(v94, "bad data level");

                        if v94 <= Level.Value then
                            local v95 = u92;
                            local AwakenedMoves = Parent:FindFirstChild("AwakenedMoves");
                            local v96;

                            if AwakenedMoves and AwakenedMoves:FindFirstChild(v95) then
                                local Awakening = u41.Awakening;

                                if Awakening == nil then
                                    v96 = false;
                                else
                                    v96 = Awakening.Cost[v95] ~= nil and true or Awakening.Cooldown[v95] ~= nil;
                                end;
                            else
                                v96 = false;
                            end;

                            local v97 = u41.Cooldown[u92];

                            if type(v97) == "function" then
                                v97 = v97(Parent);
                            end;

                            local v98 = (v97 or 1) * (Parent:GetAttribute("Cooldown" .. u92) or 1);

                            if v96 then
                                local Awakening = u41.Awakening;
                                assert(Awakening, "bad awakening data");
                                local v99 = Awakening.Cooldown[u92];

                                if type(v99) == "function" then
                                    v99 = v99(Parent);
                                end;

                                v98 = (v99 or 1) * (Parent:GetAttribute("Cooldown" .. u92) or 1);
                            end;

                            animateCooldown(u88, 0, (tick() - u39) / (v98 * 1.5 * getSpeed(u88) * 0.5));
                        end;

                        if v93 == u53[u88] then
                            u87[u88][2] = true;
                        end;
                    end);
                end;
            else
                local v100 = u92 .. string.gsub(Parent.ToolTip, " ", "") .. "CooldownClient";
                local Attribute = Character:GetAttribute(v100);

                if not Attribute then
                    v91.trace((`returning early, character lacks value for attribute key "{v100}"`));

                    return;
                end;

                u87[u88][2] = false;
                task.spawn(function() -- Line: 575
                    -- upvalues: u53 (ref), u92 (copy), Parent (ref), u41 (ref), Parent (ref), getSpeed (ref), u88 (copy), Attribute (copy), animateCooldown (ref), u87 (ref)
                    local v101 = u53[u92];
                    local v102 = u92;
                    local AwakenedMoves = Parent:FindFirstChild("AwakenedMoves");
                    local v103;

                    if AwakenedMoves and AwakenedMoves:FindFirstChild(v102) then
                        local Awakening = u41.Awakening;

                        if Awakening == nil then
                            v103 = false;
                        else
                            v103 = Awakening.Cost[v102] ~= nil and true or Awakening.Cooldown[v102] ~= nil;
                        end;
                    else
                        v103 = false;
                    end;

                    local v104 = u41.Cooldown[u92];

                    if type(v104) == "function" then
                        v104 = v104(Parent);
                    end;

                    local v105 = (v104 or 1) * (Parent:GetAttribute("Cooldown" .. u92) or 1);

                    if v103 then
                        local Awakening = u41.Awakening;
                        assert(Awakening, "bad awakening data");
                        local v106 = Awakening.Cooldown[u92];

                        if type(v106) == "function" then
                            v106 = v106(Parent);
                        end;

                        v105 = (v106 or 1) * (Parent:GetAttribute("Cooldown" .. u92) or 1);
                    end;

                    local v107 = v105 * 1.5 * getSpeed(u88);
                    animateCooldown(u88, 0, v107 <= 0 and 1 or (tick() - Attribute) / v107);
                    local v108 = Attribute + v107 - tick();

                    if v108 > 0 then
                        task.wait(v108);
                    end;

                    if u53[u92] == v101 then
                        u87[u88][2] = true;
                    end;
                end);
            end;
        end;

        function u87.setCooldown(u109: any, u110: number) -- Line: 613
            -- upvalues: u87 (copy), u8 (ref), u53 (copy), u41 (copy), Parent (copy), Parent (copy), getSpeed (copy), Character (copy), HumanoidRootPart (copy), animateCooldown (copy)
            local u111 = u87[u109];

            if not u111 then
                return;
            end;

            local u112 = u8[u109] or string.upper((string.char(u109.Value)));
            u53[u112] = (u53[u112] or 0) + 1;
            local u113 = u53[u112];
            local v114 = u41.Cooldown[u112];
            local AwakenedMoves = Parent:FindFirstChild("AwakenedMoves");
            local v115;

            if AwakenedMoves and AwakenedMoves:FindFirstChild(u112) then
                local Awakening = u41.Awakening;

                if Awakening == nil then
                    v115 = false;
                else
                    v115 = Awakening.Cost[u112] ~= nil and true or Awakening.Cooldown[u112] ~= nil;
                end;
            else
                v115 = false;
            end;

            if v115 and u41.Awakening then
                v114 = u41.Awakening.Cooldown[u112];
            end;

            if type(v114) == "function" then
                v114 = v114(Parent);
            end;

            local v116 = (v114 or 1) * (Parent:GetAttribute("Cooldown" .. u112) or 1) * 1.5 * getSpeed(u112);
            local v117 = v116 <= 0 and 1 or math.clamp(1 - u110 / v116, 0, 1);
            Character:SetAttribute(u112 .. string.gsub(Parent.ToolTip, " ", "") .. "CooldownClient", tick() - v116 * v117);
            local u118 = tick() + math.max(0, u110);
            local u119 = HumanoidRootPart:FindFirstChild("Heightened Senses") == nil;
            u111[2] = false;
            task.spawn(function() -- Line: 637
                -- upvalues: animateCooldown (ref), u109 (copy), u119 (copy), u110 (copy), u118 (copy), u53 (ref), u112 (copy), u113 (copy), u111 (copy)
                animateCooldown(u109, 0, nil, u119, (math.max(0, u110)));
                local v120 = u118 - tick();

                if v120 > 0 then
                    task.wait(v120);
                end;

                if u53[u112] == u113 then
                    u111[2] = true;
                end;
            end);
        end;

        if Parent.Name == "Dragon (Classic)-Dragon (Classic)" then
            if Parent:GetAttribute("ClassicEnabled") == nil then
                Parent:GetAttributeChangedSignal("ClassicEnabled"):Wait();
            end;

            if not Parent:GetAttribute("ClassicEnabled") then
                Parent:SetAttribute("ImageColor3", Color3.fromRGB(75, 75, 75));
            end;

            Parent:GetAttributeChangedSignal("ClassicEnabled"):Connect(function() -- Line: 656
                -- upvalues: Parent (copy)
                if Parent:GetAttribute("ClassicEnabled") then
                    Parent:SetAttribute("ImageColor3", Color3.fromRGB(255, 255, 255));

                    return;
                end;

                Parent:SetAttribute("ImageColor3", Color3.fromRGB(75, 75, 75));
            end);
        end;

        local u121 = false;

        local function casFunc(u122: string, u123: any, u124: any, p125: any) -- Line: 666
            -- upvalues: Parent (copy), Character (copy), LocalPlayer (copy), Global (ref), GamepadConversion (ref), u8 (ref), InputTelemetryController (ref), LastInput (ref), MobileCombatInput (copy), u41 (copy), Notification (ref), FruitSkillUtil (ref), u121 (ref), u50 (copy), Holding (copy), u87 (copy), HumanoidRootPart (copy), u52 (copy), AttributeCounter (ref), Inventory (ref), u45 (ref), u35 (copy), u47 (copy), Mouse (ref), getStreamedBindingSkillName (ref), getToolMovesetSkillName (ref), FruitSkills (ref), MobileUIController (ref), u51 (ref), u53 (copy), animateCooldown (copy), spawnFunction (ref), u48 (copy), getSpeed (copy)
            if Parent.Parent ~= Character and not Parent:IsDescendantOf(LocalPlayer) then
                return;
            end;

            if Global.fruitSwapTimeLockout and Global.fruitSwapTimeLockout > tick() then
                return;
            end;

            if Global.CurrentlyStoringItem == Parent.Name then
                Global.TestGameWarn("trying to use ability from storing item");

                return;
            end;

            if u124.UserInputState == Enum.UserInputState.Begin and (Parent.Name == "Dragon (Classic)-Dragon (Classic)" and not Parent:GetAttribute("ClassicEnabled")) then
                return;
            end;

            if p125 and (typeof(p125) ~= "EnumItem" and p125.EnumType ~= Enum.KeyCode) then
                p125 = nil;
            end;

            if not game.Players.LocalPlayer.PlayerGui.Main.Skills:WaitForChild(Parent.Name, 0.1) then
                Global.TestGameWarn("failed to find key");

                return;
            end;

            local v126 = p125 or u124.KeyCode;
            local u129 = LocalPlayer:GetAttribute("AAIM") and function() -- Line: 706
                local LocalPlayer2 = game.Players.LocalPlayer;
                assert(LocalPlayer2.Character, "bad character");
                local Position = LocalPlayer2.Character:GetPivot().Position;
                local v127 = (1 / 0);
                local v128 = nil;

                for _, v in pairs(game.Players:GetPlayers()) do
                    if v ~= LocalPlayer2 then
                        assert(v.Character, "bad character");
                        local Position2 = v.Character:GetPivot().Position;

                        if v.Character and (Position2 - Position).Magnitude < v127 then
                            v128 = Position2;
                        end;
                    end;
                end;

                return v128;
            end or nil;
            local Attribute = Parent:GetAttribute("IgnoreCooldowns");
            local Attribute2 = LocalPlayer:GetAttribute("GANKS");
            local Attribute3 = LocalPlayer:GetAttribute("GANKSvolley");
            local _, v130 = GamepadConversion.changeBtns(v126);
            local u131 = v130 or v126;
            local u132 = u8[u131] or string.upper((string.char(u131.Value)));

            if u124.UserInputState == Enum.UserInputState.Begin then
                InputTelemetryController.recordAbilityIntent(u132, u124);
            end;

            local v133;

            if u132 == "X" and Parent:GetAttribute("IsBratSlayerSkin") == true then
                v133 = Character:GetAttribute("DogSlayerForm") ~= true;
            else
                v133 = false;
            end;

            if u132 == "TAP" and not Attribute3 then
                if LastInput.IsMobile() and MobileCombatInput.isM1Blocked() then
                    return;
                end;

                if (Global.tapCooldown or 0) > os.clock() then
                    Global.TestGameWarn("tapCooldown");

                    return;
                end;

                if Global.mobileSoru then
                    return Global.TestGameWarn("mobileSoru");
                end;
            end;

            local v134 = u41.Cost[u132];
            local v135 = u41.Lvl[u132];
            local AwakenedMoves = Parent:FindFirstChild("AwakenedMoves");
            local v136;

            if AwakenedMoves and AwakenedMoves:FindFirstChild(u132) then
                local Awakening = u41.Awakening;

                if Awakening == nil then
                    v136 = false;
                else
                    v136 = Awakening.Cost[u132] ~= nil and true or Awakening.Cooldown[u132] ~= nil;
                end;
            else
                v136 = false;
            end;

            if v136 then
                assert(u41.Awakening, "bad awakening");
                v134 = u41.Awakening.Cost[u132];
            end;

            if not v134 then
                return;
            end;

            local ToolTip = Parent.ToolTip;
            local v137 = (Character:GetAttribute("MasterpieceAll") or Character:GetAttribute("Masterpiece" .. (ToolTip == "Blox Fruit" and "Fruit" or ToolTip))) and 0 or v134;

            if u124.UserInputState ~= Enum.UserInputState.Begin then
                return;
            end;

            local Level = Parent:FindFirstChild("Level");
            assert(Level, "bad tool level value");
            assert(v135, "bad level");

            if Level.Value < v135 then
                Notification.new("Skill locked! Mastery Lv. " .. v135 .. " required."):Display();

                return;
            end;

            local Energy = Character:FindFirstChild("Energy");
            assert(Energy, "bad char energy value");

            if Energy.Value < v137 then
                Notification.new("<Color=Red>Low energy!<Color=/> <Color=Blue>" .. v137 .. " Energy<Color=/> required."):Display();

                return;
            end;

            if LocalPlayer.UserId ~= 3095250 and LocalPlayer.UserId ~= 45124586 then
                if Character:FindFirstChild("Dragon") and not Parent.Name:find("-Dragon") then
                    return;
                end;

                if Character:FindFirstChild("GasRig") and (Parent.Name ~= "Gas-Gas" and Parent.Name ~= "Hellfire (Gas)-Hellfire (Gas)") then
                    return;
                end;

                if Character:FindFirstChild("HydraRig") and Parent.Name ~= "Venom-Venom" then
                    return;
                end;

                if Character:FindFirstChild("TigerRig") and (Parent.Name ~= "Tiger-Tiger" and Parent.Name ~= "Werewolf (Tiger)-Werewolf (Tiger)") then
                    return;
                end;

                if Character:FindFirstChild("YetiRig") and (Parent.Name ~= "Yeti-Yeti" and Parent.Name ~= "Fiend (Yeti)-Fiend (Yeti)") then
                    return;
                end;

                if Character:FindFirstChild("Mammoth") and Parent.Name ~= "Mammoth-Mammoth" then
                    return;
                end;

                if Character:FindFirstChild("Kitsune") and (Parent.Name ~= "Kitsune-Kitsune" and Parent.Name ~= "Empyrean (Kitsune)-Empyrean (Kitsune)") then
                    return;
                end;

                if Character:FindFirstChild("TRex") and Parent.Name ~= "T-Rex-T-Rex" then
                    return;
                end;

                if Character:FindFirstChild("Phoenix") and not (game.Players.LocalPlayer.Backpack:FindFirstChild("Portal-Portal") or Character:FindFirstChild("Portal-Portal")) then
                    if Parent.Name ~= "Phoenix-Phoenix" then
                        return;
                    end;

                    local AwakenedMoves2 = Parent:FindFirstChild("AwakenedMoves");

                    if AwakenedMoves2 then
                        AwakenedMoves2 = AwakenedMoves2:FindFirstChild(u132);
                    end;

                    if u132 == "F" and not AwakenedMoves2 then
                        return;
                    end;
                end;
            end;

            if tick() - (Global.equipTimer or 0) < 0.1 or tick() - (Global.castTimer or 0) < 0 then
                Global.TestGameWarn("invalid tick");

                return;
            end;

            local success, result = pcall(function() -- Line: 862
                -- upvalues: FruitSkillUtil (ref), LocalPlayer (ref), Parent (ref), u132 (copy), u124 (copy), Notification (ref)
                local v138, v139 = FruitSkillUtil.IsSkillBlocked(LocalPlayer, Parent, u132);

                if v138 and (v139 and u124.UserInputState == Enum.UserInputState.Begin) then
                    Notification.new(v139):Display();
                end;

                return v138;
            end);

            if success then
                if result == true then
                    return;
                end;
            else
                warn(result);
            end;

            local Busy = Character:FindFirstChild("Busy");
            assert(Busy, "bad Busy value");
            local Stun = Character:FindFirstChild("Stun");
            assert(Stun, "bad Stun value");

            if u121 == false and (u50.Sit == false and (Holding.Value == false and (u50.Health > 0 and (Busy.Value == false and (Stun.Value == 0 and (u87[u131] and u124.UserInputState == Enum.UserInputState.Begin)))))) then
                Global.TestGameWarn("go");

                if HumanoidRootPart:FindFirstChild("Heightened Senses") and u52[u132] then
                    u87[u131][2] = true;
                    u52[u132] = false;
                end;

                if not (u87[u131][2] or Attribute) then
                    Global.TestGameWarn("on cooldown", u87);

                    return;
                end;

                local u140 = AttributeCounter.destroyable(u50, "BlockSit");
                local u141 = {
                    ["Love-Love"] = true
                };
                Inventory:Close();

                if u132 ~= "TAP" then
                    Global.tapCooldown = os.clock() + 10;
                end;

                Global.castTimer = os.clock() + 30;
                Global.busy = Parent.Name;

                if u45 then
                    u45:FireServer(true);
                else
                    local Parent2 = u35.Parent;
                    assert(Parent2, "bad script parent");
                    local RemoteEvent = Parent2:FindFirstChild("RemoteEvent");
                    assert(RemoteEvent, "bad remote event");
                    RemoteEvent:FireServer(true);
                end;

                local function sendMouse() -- Line: 926
                    -- upvalues: u141 (copy), Parent (ref), u47 (ref), u45 (ref), u129 (ref), Mouse (ref), u35 (ref)
                    if not u141[Parent.Name] then
                        if u47:IsA("Vector3Value") then
                            if u45 then
                                if u129 then
                                    u45:FireServer(u129());

                                    return;
                                end;

                                u45:FireServer(Mouse.Hit.Position);

                                return;
                            end;

                            local Parent2 = u35.Parent;
                            assert(Parent2, "bad script parent");
                            local RemoteEvent = Parent2:FindFirstChild("RemoteEvent");
                            assert(RemoteEvent, "bad remote event");

                            if u129 then
                                RemoteEvent:FireServer(u129());

                                return;
                            end;

                            RemoteEvent:FireServer(Mouse.Hit.Position);

                            return;
                        end;

                        local Parent2 = u35.Parent;
                        assert(Parent2, "bad script parent");
                        local RemoteEvent = Parent2:FindFirstChild("RemoteEvent");
                        assert(RemoteEvent, "bad remote event");

                        if u129 then
                            RemoteEvent:FireServer(CFrame.new(u129()));

                            return;
                        end;

                        RemoteEvent:FireServer(Mouse.Hit);
                    end;
                end;

                sendMouse();
                Holding.Value = true;

                if u129 then
                    task.spawn(function() -- Line: 966
                        -- upvalues: LocalPlayer (ref), u129 (ref), Holding (ref)
                        local function v143() -- Line: 967
                            -- upvalues: LocalPlayer (ref), u129 (ref)
                            local Character2 = LocalPlayer.Character;
                            assert(Character2, "bad character");
                            local Position = Character2:GetPivot().Position;
                            local v142 = u129();
                            local CFrame_new_ret = CFrame.new(v142 + (Position - v142).Unit * 15, v142);

                            for _, descendant in Character2:GetDescendants() do
                                if descendant:IsA("BodyGyro") then
                                    descendant.MaxTorque = Vector3.new(0, 0, 0);
                                elseif descendant:IsA("BodyMover") then
                                    descendant.MaxForce = Vector3.new(0, 0, 0);
                                end;
                            end;

                            local PrimaryPart = Character2.PrimaryPart;
                            assert(PrimaryPart, "bad hrp");
                            PrimaryPart.CFrame = CFrame_new_ret;
                            Character2:PivotTo(CFrame_new_ret);
                        end;

                        v143();

                        if Holding and Holding.Value then
                            Holding.Changed:Wait();
                        end;

                        v143();
                    end);
                end;

                local math_random_ret = math.random(99999999);
                Global.mobileId = math_random_ret;

                local function cancel() -- Line: 995
                    -- upvalues: math_random_ret (copy), Global (ref)
                    if math_random_ret ~= Global.mobileId then
                        return;
                    end;

                    Global.mobileSelection = nil;

                    if Global.mobileSelectionFrame then
                        Global.mobileSelectionFrame.BackgroundColor3 = Color3.new();
                        Global.mobileSelectionFrame = nil;
                    end;
                end;

                local AwakenedMoves2 = Parent:FindFirstChild("AwakenedMoves");
                local v144;

                if AwakenedMoves2 and AwakenedMoves2:FindFirstChild(u132) then
                    local Awakening = u41.Awakening;

                    if Awakening == nil then
                        v144 = false;
                    else
                        v144 = Awakening.Cost[u132] ~= nil and true or Awakening.Cooldown[u132] ~= nil;
                    end;
                else
                    v144 = false;
                end;

                local u145 = getStreamedBindingSkillName(Parent, u132, v144) or getToolMovesetSkillName(Parent, u132, v144);

                if not u145 then
                    for _, v in FruitSkills[Parent.Name][v144 and 2 or 1] do
                        if v[1] == u132 then
                            u145 = v[3];
                            break;
                        end;
                    end;
                end;

                local u146 = nil;
                local u147 = false;

                local function stopMove() -- Line: 1024
                    -- upvalues: u147 (ref), u140 (copy), u146 (ref), Parent (ref), u145 (ref), MobileUIController (ref), u132 (copy), u51 (ref), Global (ref), u141 (copy), u47 (ref), u45 (ref), u129 (ref), Mouse (ref), u35 (ref), Holding (ref), math_random_ret (copy)
                    if u147 then
                        return;
                    end;

                    u140:Destroy();

                    if u146 then
                        game.ReplicatedStorage.Events.SetMobileMouseLockMode:Fire(u146);
                    end;

                    game.ReplicatedStorage.Events.DeactivatedSkill:Fire(Parent.Name, u145, Parent:GetAttribute("WeaponType"));
                    local ContextButton = MobileUIController:GetContextButton("Skill_" .. u132);

                    if ContextButton then
                        ContextButton.GroupColor3 = Color3.fromRGB(255, 255, 255);
                    end;

                    if u51 then
                        Global.TestGameWarn("dead");

                        return;
                    end;

                    if not u141[Parent.Name] then
                        if u47:IsA("Vector3Value") then
                            if u45 then
                                if u129 then
                                    u45:FireServer(u129());
                                else
                                    u45:FireServer(Mouse.Hit.Position);
                                end;
                            else
                                local Parent2 = u35.Parent;
                                assert(Parent2, "bad script parent");
                                local RemoteEvent = Parent2:FindFirstChild("RemoteEvent");
                                assert(RemoteEvent, "bad remote event");

                                if u129 then
                                    RemoteEvent:FireServer(u129());
                                else
                                    RemoteEvent:FireServer(Mouse.Hit.Position);
                                end;
                            end;
                        else
                            local Parent2 = u35.Parent;
                            assert(Parent2, "bad script parent");
                            local RemoteEvent = Parent2:FindFirstChild("RemoteEvent");
                            assert(RemoteEvent, "bad remote event");

                            if u129 then
                                RemoteEvent:FireServer(CFrame.new(u129()));
                            else
                                RemoteEvent:FireServer(Mouse.Hit);
                            end;
                        end;
                    end;

                    if u45 then
                        u45:FireServer(false);
                    else
                        local Parent2 = u35.Parent;
                        assert(Parent2, "bad script parent");
                        local RemoteEvent = Parent2:FindFirstChild("RemoteEvent");
                        assert(RemoteEvent, "bad remote event");
                        RemoteEvent:FireServer(false);
                    end;

                    Global.TestGameWarn("stopmove");
                    Holding.Value = false;

                    if math_random_ret ~= Global.mobileId then
                        return;
                    end;

                    Global.mobileSelection = nil;

                    if Global.mobileSelectionFrame then
                        Global.mobileSelectionFrame.BackgroundColor3 = Color3.new();
                        Global.mobileSelectionFrame = nil;
                    end;
                end;

                local u148 = nil;
                local u149 = nil;
                local u150 = nil;
                local u151 = nil;
                local u152 = nil;

                local function disconnect() -- Line: 1107
                    -- upvalues: u152 (ref), u151 (ref), u150 (ref), u149 (ref), u148 (ref)
                    if u152 then
                        u152:Disconnect();
                    end;

                    u152 = nil;

                    if u151 then
                        u151:Disconnect();
                    end;

                    u151 = nil;

                    if u150 then
                        u150:Disconnect();
                    end;

                    u150 = nil;

                    if u149 then
                        u149:Disconnect();
                    end;

                    u149 = nil;

                    if u148 then
                        u148:Disconnect();
                    end;

                    u148 = nil;
                end;

                u152 = u124.Changed:Connect(function(p153: string) -- Line: 1129
                    -- upvalues: u124 (copy), disconnect (copy), stopMove (copy)
                    local v154 = u124.UserInputState == Enum.UserInputState.End;
                    game:GetService("RunService").RenderStepped:Wait();

                    if v154 or u124.UserInputState == Enum.UserInputState.End then
                        disconnect();
                        stopMove();
                    end;
                end);
                u151 = Parent.Unequipped:Connect(function() -- Line: 1137
                    -- upvalues: disconnect (copy), stopMove (copy)
                    disconnect();
                    stopMove();
                end);
                local Health = u50.Health;
                local v155 = false;
                local u156;

                if Character:FindFirstChild("Mammoth") and u132 == "F" or Character:FindFirstChild("MagnetRig") and (u132 == "X" or u132 == "C") then
                    u156 = true;
                elseif Character:FindFirstChild("MagnetArms") and u132 == "C" then
                    local MagnetArmFunctions = Character:FindFirstChild("MagnetArmFunctions");
                    u156 = MagnetArmFunctions and MagnetArmFunctions:GetAttribute("CurrentTier") == 3 and true or v155;
                else
                    u156 = LocalPlayer:GetAttribute("RedYeti") and (Character:FindFirstChild("YetiRig") and u132 == "Z") and true or v155;
                end;

                local u157 = tick();

                local function _(p158) -- Line: 1157
                    -- upvalues: u157 (copy), Character (ref)
                    if tick() - u157 > 2 then
                        return false;
                    end;

                    return Character:GetAttribute("Unbreakable" .. p158);
                end;

                u150 = u50.HealthChanged:Connect(function(p159) -- Line: 1163
                    -- upvalues: Character (ref), Parent (ref), Health (ref), u156 (ref), u157 (copy), disconnect (copy), stopMove (copy), u50 (ref)
                    if Character:FindFirstChild("PainTransformed") then
                        return;
                    end;

                    local ToolTip2 = Parent.ToolTip;
                    local v160 = ToolTip2 == "Blox Fruit" and "Fruit" or ToolTip2;

                    if p159 < Health and (Character:FindFirstChild("Dragon") == nil and (u156 == false and not Character:GetAttribute("UnbreakableAll"))) then
                        local v161;

                        if tick() - u157 > 2 then
                            v161 = false;
                        else
                            v161 = Character:GetAttribute("Unbreakable" .. v160);
                        end;

                        if not v161 then
                            disconnect();
                            stopMove();

                            return;
                        end;
                    end;

                    Health = u50.Health;
                end);
                local Stun2 = Character:FindFirstChild("Stun");
                assert(Stun2, "bad Stun");
                local Value = Stun2.Value;
                u149 = Stun2:GetPropertyChangedSignal("Value"):Connect(function() -- Line: 1189
                    -- upvalues: Parent (ref), Stun2 (copy), Value (ref), Character (ref), u156 (ref), u157 (copy), disconnect (copy), stopMove (copy)
                    local ToolTip2 = Parent.ToolTip;
                    local v162 = ToolTip2 == "Blox Fruit" and "Fruit" or ToolTip2;

                    if Value <= Stun2.Value and (Character:FindFirstChild("Dragon") == nil and (u156 == false and not Character:GetAttribute("UnbreakableAll"))) then
                        local v163;

                        if tick() - u157 > 2 then
                            v163 = false;
                        else
                            v163 = Character:GetAttribute("Unbreakable" .. v162);
                        end;

                        if not v163 then
                            disconnect();
                            stopMove();

                            return;
                        end;
                    end;

                    Value = Stun2.Value;
                end);
                u148 = u50:GetPropertyChangedSignal("Sit"):Connect(function() -- Line: 1208
                    -- upvalues: u50 (ref), disconnect (copy), stopMove (copy)
                    if u50.Sit then
                        disconnect();
                        stopMove();
                    end;
                end);

                if u132 == ({
                    ["Bomb-Bomb"] = "V",
                    ["Magma-Magma"] = "F"
                })[Parent.Name] and (u150 and u149) then
                    u150:Disconnect();
                    u149:Disconnect();
                    u150 = nil;
                    u149 = nil;
                end;

                u121 = true;
                local v164;

                if Attribute then
                    v164 = nil;
                else
                    u87[u131][2] = false;
                    u53[u132] = (u53[u132] or 0) + 1;
                    v164 = u53[u132];

                    if u132 ~= "TAP" then
                        animateCooldown(u131);
                    end;
                end;

                game:GetService("RunService").RenderStepped:Wait();
                sendMouse();

                if MobileUIController:GetMobileSkillMode() == 1 then
                    u146 = game.ReplicatedStorage.Events.GetCurrentMobileMouseLockMode:Invoke();
                    game.ReplicatedStorage.Events.SetMobileMouseLockMode:Fire(3);
                end;

                game.ReplicatedStorage.Events.ActivatedSkill:Fire(u145, u132);

                local function run() -- Line: 1253
                    -- upvalues: u132 (copy), Parent (ref), u41 (ref), spawnFunction (ref), u87 (ref), u131 (copy), u122 (copy), u123 (copy), u124 (copy)
                    local u165 = nil;
                    local u166 = nil;
                    local u167 = nil;
                    local coroutine_running_ret = coroutine.running();
                    local u168 = false;
                    local v169 = u132;
                    local AwakenedMoves3 = Parent:FindFirstChild("AwakenedMoves");
                    local u170;

                    if AwakenedMoves3 and AwakenedMoves3:FindFirstChild(v169) then
                        local Awakening = u41.Awakening;

                        if Awakening == nil then
                            u170 = false;
                        else
                            u170 = Awakening.Cost[v169] ~= nil and true or Awakening.Cooldown[v169] ~= nil;
                        end;
                    else
                        u170 = false;
                    end;

                    spawnFunction(function() -- Line: 1258
                        -- upvalues: u166 (ref), u167 (ref), u87 (ref), u131 (ref), u170 (copy), u165 (ref), u122 (ref), u123 (ref), u124 (ref), u168 (ref), coroutine_running_ret (copy)
                        local success2, result2 = pcall(function() -- Line: 1259
                            -- upvalues: u87 (ref), u131 (ref), u170 (ref), u165 (ref), u122 (ref), u123 (ref), u124 (ref)
                            u165 = (u87[u131][u170 and 4 or 1] or u87[u131][1])(u122, u123, u124);
                        end);
                        u166 = success2;
                        u167 = result2;
                        u168 = true;
                        coroutine.resume(coroutine_running_ret);
                    end);

                    if not u168 then
                        coroutine.yield();
                    end;

                    return u165, u166, u167;
                end;

                local v171 = nil;
                local v172 = nil;
                local v173;

                if Attribute2 then
                    task.spawn(run);
                    v173 = true;
                elseif Attribute3 == 2 then
                    task.spawn(function() -- Line: 1281
                        -- upvalues: Global (ref), u47 (ref), u45 (ref), Mouse (ref), u35 (ref)
                        while Global.busy do
                            for i = 1, 1000 do
                                if u47:IsA("Vector3Value") then
                                    if u45 then
                                        u45:FireServer(Mouse.Hit.Position);
                                    else
                                        local Parent2 = u35.Parent;
                                        assert(Parent2, "bad script parent");
                                        local RemoteEvent = Parent2:FindFirstChild("RemoteEvent");
                                        assert(RemoteEvent, "bad remote event");
                                        RemoteEvent:FireServer(Mouse.Hit.Position);
                                    end;
                                else
                                    local Parent2 = u35.Parent;
                                    assert(Parent2, "bad script parent");
                                    local RemoteEvent = Parent2:FindFirstChild("RemoteEvent");
                                    assert(RemoteEvent, "bad remote event");
                                    RemoteEvent:FireServer(Mouse.Hit);
                                end;

                                task.wait();
                                local _ = i;
                            end;
                        end;
                    end);
                    run();
                    v173 = true;
                else
                    v171, v173, v172 = run();
                end;

                Global.castTimer = tick();
                Global.busy = false;

                if u132 ~= "TAP" then
                    local v174 = tick();

                    if not u48[u132] or v174 - u48[u132] > 5 then
                        u48[u132] = v174;
                        Global.aimAssistComboReady = v174;
                    end;

                    Global.tapCooldown = os.clock() + 0.03333333333333333;
                end;

                if not v173 then
                    local Name = Parent.Name;
                    warn("[SKILL ERROR] " .. (string.match(Name, "(((%u)%-?)([^-.]+))$") or Name) .. " " .. tostring(v172));
                end;

                disconnect();
                stopMove();
                u147 = true;
                u121 = false;

                if not (Attribute or (v133 or u53[u132] ~= v164)) then
                    Character:SetAttribute(u132 .. string.gsub(Parent.ToolTip, " ", "") .. "CooldownClient", tick());
                end;

                if u132 == "TAP" then
                    local TAP = u41.Cooldown.TAP;
                    local AwakenedMoves3 = Parent:FindFirstChild("AwakenedMoves");
                    local v175;

                    if AwakenedMoves3 and AwakenedMoves3:FindFirstChild("TAP") then
                        local Awakening = u41.Awakening;

                        if Awakening == nil then
                            v175 = false;
                        else
                            v175 = Awakening.Cost.TAP ~= nil and true or Awakening.Cooldown.TAP ~= nil;
                        end;
                    else
                        v175 = false;
                    end;

                    if v175 then
                        local Awakening = u41.Awakening;
                        assert(Awakening, "bad awakening in data");
                        TAP = Awakening.Cooldown.TAP;
                    end;

                    local v176 = getSpeed(u132);
                    assert(TAP, "bad cd");
                    task.wait(TAP * v176 * 1.5 * (1 - (v171 == nil and 0 or 1)));
                elseif not (Global.SUPER_COOL_CONTROL_HACK and u132 == "F" or (Attribute or (v133 or u53[u132] ~= v164))) then
                    animateCooldown(u131, v171 == nil and 0 or 1);
                end;

                if u53[u132] == v164 and (v164 and (not Global.SUPER_COOL_CONTROL_HACK or u132 ~= "F")) then
                    u87[u131][2] = true;
                end;
            end;
        end;

        local u177 = nil;
        local u178 = nil;

        local function onEquipped() -- Line: 1372
            -- upvalues: Parent (copy), Character (copy), u7 (ref), ContextActionService (ref), casFunc (copy), UserInputService (ref), GamepadConversion (ref), Global (ref), u177 (ref), u178 (ref), u121 (ref), MobileCombatInput (copy)
            if Parent.Parent ~= Character then
                return;
            end;

            u7.extend("Tool.Equipped").info("event fired");
            ContextActionService:BindAction("DevilFruit", casFunc, false, Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.F);

            if UserInputService.GamepadEnabled then
                ContextActionService:BindAction("DevilFruit2", casFunc, false, unpack(GamepadConversion.getButtons()));
            end;

            Global.CurrentTouchObjectForMouse = nil;
            Global.casFunc = casFunc;
            local u179 = 0;
            local Attribute = Parent:GetAttribute("MobileM1Hold");
            local Attribute2 = Parent:GetAttribute("MobileM1Button");

            if u177 then
                u177:Disconnect();
                u177 = nil;
            end;

            if u178 then
                u178:Disconnect();
                u178 = nil;
            end;

            local u180 = 0;
            local u181 = nil;
            u177 = UserInputService.InputBegan:Connect(function(u182: userdata, p183: any) -- Line: 1420
                -- upvalues: u121 (ref), MobileCombatInput (ref), Global (ref), Parent (ref), Attribute (copy), u179 (ref), Character (ref), Attribute2 (copy), u181 (ref), u180 (ref), casFunc (ref)
                if p183 or (u121 or MobileCombatInput.isGuiTouch(u182)) then
                    return;
                end;

                if Global.mobileSelection ~= nil then
                    if u182.UserInputType == Enum.UserInputType.Touch and u182.UserInputState == Enum.UserInputState.Begin then
                        if Global.mobileSelection == "G" and Attribute2 then
                            return;
                        end;

                        Global.CurrentTouchObjectForMouse = u182;
                        Global.updateMouseWrapper();
                        local v184 = Enum.KeyCode[string.upper(Global.mobileSelection)];
                        u182.KeyCode = v184;
                        u182.Changed:Connect(function(p185) -- Line: 1495
                            -- upvalues: u182 (copy), Global (ref)
                            if p185 == "UserInputState" and (u182.UserInputState == Enum.UserInputState.End and Global.CurrentTouchObjectForMouse == u182) then
                                Global.CurrentTouchObjectForMouse = nil;
                            end;
                        end);
                        casFunc("DevilFruit", Enum.UserInputState.Begin, u182, v184);
                    end;

                    return;
                end;

                if Parent.Name == "Dragon-Dragon" then
                    return;
                end;

                if Attribute then
                    if u182.UserInputType == Enum.UserInputType.Touch then
                        u179 = tick();
                        local u186 = false;
                        u182.Changed:Connect(function(p187) -- Line: 1433
                            -- upvalues: u182 (copy), u186 (ref), Parent (ref)
                            if p187 == "UserInputState" and u182.UserInputState == Enum.UserInputState.End then
                                if u186 then
                                    Parent:Deactivate();
                                end;

                                u186 = nil;
                            end;
                        end);
                        local u188 = u179;
                        local Position = u182.Position;
                        task.delay(0.2, function() -- Line: 1444
                            -- upvalues: u179 (ref), u188 (copy), u186 (ref), Parent (ref), Character (ref), u121 (ref), MobileCombatInput (ref), Position (copy), u182 (copy)
                            if u179 == u188 and (u186 ~= nil and (Parent.Parent == Character and not (u121 or (MobileCombatInput.isM1Blocked() or (Position - u182.Position).Magnitude >= 20)))) then
                                u186 = true;
                                Parent:Activate();
                            end;
                        end);
                    end;
                elseif Attribute2 then
                    if u182.UserInputType ~= Enum.UserInputType.Touch then
                        return;
                    end;

                    if u181 and tick() - u180 < 0.2 then
                        if (u181 - u182.Position).Magnitude < 20 then
                            Global.CurrentTouchObjectForMouse = u182;
                            Global.updateMouseWrapper();
                            u182.Changed:Connect(function(p189) -- Line: 1469
                                -- upvalues: u182 (copy), Global (ref), casFunc (ref)
                                if p189 == "UserInputState" and u182.UserInputState == Enum.UserInputState.End then
                                    if Global.CurrentTouchObjectForMouse == u182 then
                                        Global.CurrentTouchObjectForMouse = nil;
                                    end;

                                    casFunc("DevilFruit", Enum.UserInputState.End, u182, Enum.KeyCode.G);
                                end;
                            end);
                            casFunc("DevilFruit", Enum.UserInputState.Begin, u182, Enum.KeyCode.G);
                        end;
                    else
                        u180 = tick();
                        u181 = u182.Position;
                    end;
                end;
            end);
        end;

        Parent.Equipped:Connect(onEquipped);

        if Parent.Parent == Character then
            task.defer(onEquipped);
        end;

        Parent.Activated:Connect(function() -- Line: 1511
            -- upvalues: u121 (ref), LastInput (ref), MobileCombatInput (copy), Parent (copy), Global (ref), UserInputService (ref), GuiService (ref), casFunc (copy)
            if u121 or LastInput.IsMobile() and MobileCombatInput.isM1Blocked() then
                return;
            end;

            if Parent:GetAttribute("MobileM1Button") and (LastInput:IsMobile() and Parent.Name ~= "Dragon-Dragon") then
                return;
            end;

            if Global.CurrentTouchObjectForMouse then
                return;
            end;

            if Global.mobileSoru == true then
                return;
            end;

            local u190 = {
                KeyCode = Enum.KeyCode.G,
                UserInputState = Enum.UserInputState.Begin,
                Changed = Parent.Deactivated,
                Position = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
            };
            local u191 = nil;
            u191 = Parent.Deactivated:Connect(function() -- Line: 1537
                -- upvalues: u191 (ref), u190 (copy), UserInputService (ref), GuiService (ref)
                assert(u191, "bad connection");
                u191:Disconnect();
                u191 = nil;
                assert(u190, "bad tab");
                u190.Position = UserInputService:GetMouseLocation() - GuiService:GetGuiInset();
                u190.UserInputState = Enum.UserInputState.End;
            end);
            casFunc("DevilFruit", Enum.UserInputState.Begin, Global.CurrentTouchObjectForMouse or u190, Enum.KeyCode.G);
        end);
        Parent.Unequipped:Connect(function() -- Line: 1549
            -- upvalues: Global (ref), ContextActionService (ref), u177 (ref), u178 (ref)
            if Global.stopGunAnims then
                Global.stopGunAnims();
            end;

            ContextActionService:UnbindAction("DevilFruit");
            ContextActionService:UnbindAction("DevilFruit2");

            if u177 then
                u177:Disconnect();
                u177 = nil;
            end;

            if u178 then
                u178:Disconnect();
                u178 = nil;
            end;
        end);

        local function died() -- Line: 1567
            -- upvalues: u51 (ref), Global (ref), u177 (ref), u178 (ref)
            u51 = true;
            Global.busy = nil;

            if u177 then
                u177:Disconnect();
                u177 = nil;
            end;

            if u178 then
                u178:Disconnect();
                u178 = nil;
            end;
        end;

        u50.Died:Connect(died);
        Character.AncestryChanged:Connect(died);
        u87.animateCooldown = animateCooldown;

        return u87;
    end;
end;

return function(p192: userdata) -- Line: 1587
    -- upvalues: l_require (copy), HttpService (copy), createFruitClient (copy), Mouse (copy), u1 (copy)
    local v193 = {
        script = p192
    };
    local Parent = p192.Parent;
    local LocalPlayer = game.Players.LocalPlayer;
    local MovesetModules = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("MovesetModules");

    local function findContainer() -- Line: 1596
        -- upvalues: Parent (copy), MovesetModules (copy)
        local Attribute = Parent:GetAttribute("MovesetToolUid");
        local v194 = MovesetModules:FindFirstChild(Parent.Name);

        if Attribute == nil or (not v194 or v194:GetAttribute("MovesetToolUid") ~= Attribute) then
            return nil;
        end;

        return v194;
    end;

    local Attribute = Parent:GetAttribute("MovesetToolUid");
    local u195 = MovesetModules:FindFirstChild(Parent.Name);

    if Attribute == nil or (not u195 or u195:GetAttribute("MovesetToolUid") ~= Attribute) then
        u195 = nil;
    end;

    while not u195 do
        task.wait();
        local Attribute2 = Parent:GetAttribute("MovesetToolUid");
        u195 = MovesetModules:FindFirstChild(Parent.Name);

        if Attribute2 == nil or (not u195 or u195:GetAttribute("MovesetToolUid") ~= Attribute2) then
            u195 = nil;
        end;
    end;

    local u196 = l_require((u195:WaitForChild("LegacyDataAggregate")));
    local u197 = {
        event = Parent:WaitForChild("RemoteEvent"),
        func = Parent:WaitForChild("RemoteFunction")
    };

    local function readStringAttribute(p198: userdata, p199: string) -- Line: 1618
        local Attribute2 = p198:GetAttribute(p199);

        if type(Attribute2) == "string" then
            return Attribute2;
        end;

        return nil;
    end;

    local function deepCopy(p200) -- Line: 1623
        -- upvalues: deepCopy (copy)
        if type(p200) ~= "table" then
            return p200;
        end;

        local v201 = {};

        for i, v in p200 do
            v201[i] = deepCopy(v);
        end;

        return v201;
    end;

    local function deepMerge(p202, p203) -- Line: 1635
        -- upvalues: deepMerge (copy), deepCopy (copy)
        if type(p202) ~= "table" or type(p203) ~= "table" then
            return p202;
        end;

        for i, v in p203 do
            if type(v) == "table" and type(p202[i]) == "table" then
                deepMerge(p202[i], v);
            else
                p202[i] = deepCopy(v);
            end;
        end;

        return p202;
    end;

    local function readOverrides(p204: userdata, p205: string) -- Line: 1651
        -- upvalues: HttpService (ref)
        local Attribute2 = p204:GetAttribute(p205);

        if type(Attribute2) ~= "string" then
            Attribute2 = nil;
        end;

        if not Attribute2 then
            return nil;
        end;

        local v206 = HttpService:JSONDecode(Attribute2);

        if type(v206) == "table" then
            return v206;
        end;

        return nil;
    end;

    local function applyOverrides(p207, p208) -- Line: 1660
        -- upvalues: deepMerge (copy), deepCopy (copy)
        if p207 and type(p208) == "table" then
            return deepMerge(deepCopy(p207), p208);
        end;

        return p207;
    end;

    local function findMoveFolder(p209: string?, p210: string?) -- Line: 1667
        -- upvalues: u195 (ref)
        if not (p209 and p210) then
            return nil, nil;
        end;

        local v211 = u195:FindFirstChild(p209);
        local v212;

        if v211 then
            v212 = v211:FindFirstChild(p210);
        else
            v212 = v211;
        end;

        if not (v211 and v211:IsA("Folder")) then
            return nil, nil;
        end;

        if v212 and v212:IsA("Folder") then
            return v211, v212;
        end;

        return v211, nil;
    end;

    local function parseBindingFolder(p213: userdata) -- Line: 1682
        -- upvalues: HttpService (ref)
        if not p213:IsA("Folder") then
            return nil;
        end;

        local Attribute2 = p213:GetAttribute("Moveset");

        if type(Attribute2) ~= "string" then
            Attribute2 = nil;
        end;

        local Attribute3 = p213:GetAttribute("Move");

        if type(Attribute3) ~= "string" then
            Attribute3 = nil;
        end;

        local v214 = Attribute3 or p213.Name;

        if not Attribute2 then
            return nil;
        end;

        local v215 = {
            key = p213.Name,
            moveset = Attribute2,
            move = v214
        };
        local Attribute4 = p213:GetAttribute("SharedOverrides");

        if type(Attribute4) ~= "string" then
            Attribute4 = nil;
        end;

        local v216;

        if Attribute4 then
            v216 = HttpService:JSONDecode(Attribute4);

            if type(v216) ~= "table" then
                v216 = nil;
            end;
        else
            v216 = nil;
        end;

        v215.sharedOverrides = v216;
        local Attribute5 = p213:GetAttribute("AwakenedMoveset");

        if type(Attribute5) ~= "string" then
            Attribute5 = nil;
        end;

        v215.awakenedMoveset = Attribute5;
        local Attribute6 = p213:GetAttribute("AwakenedMove");

        if type(Attribute6) ~= "string" then
            Attribute6 = nil;
        end;

        v215.awakenedMove = Attribute6 or v214;
        local Attribute7 = p213:GetAttribute("AwakenedSharedOverrides");

        if type(Attribute7) ~= "string" then
            Attribute7 = nil;
        end;

        local v217;

        if Attribute7 then
            v217 = HttpService:JSONDecode(Attribute7);

            if type(v217) ~= "table" then
                v217 = nil;
            end;
        else
            v217 = nil;
        end;

        v215.awakenedSharedOverrides = v217;

        return v215;
    end;

    local function readBindings() -- Line: 1702
        -- upvalues: u195 (ref), parseBindingFolder (copy)
        local Bindings = u195:FindFirstChild("Bindings");

        if Bindings and Bindings:IsA("Folder") then
            local v218 = {};

            for _, child in Bindings:GetChildren() do
                local v219 = parseBindingFolder(child);

                if v219 then
                    table.insert(v218, v219);
                end;
            end;

            return v218;
        end;

        local v220 = {};

        for _, child in u195:GetChildren() do
            if child:IsA("Folder") then
                local v221 = child;

                for _, child2 in child:GetChildren() do
                    if child2:IsA("Folder") then
                        local Name = child2.Name;
                        local v222 = v220[Name];

                        if not v222 then
                            v222 = {
                                moveset = "",
                                key = Name,
                                move = Name
                            };
                            v220[Name] = v222;
                        end;

                        if string.match(v221.Name, "%(Awakened%)$") ~= nil then
                            v222.awakenedMoveset = v221.Name;
                            v222.awakenedMove = Name;
                        else
                            v222.moveset = v221.Name;
                            v222.move = Name;
                        end;
                    end;
                end;
            end;
        end;

        local v223 = {};

        for _, v in v220 do
            table.insert(v223, v);
        end;

        return v223;
    end;

    local u224 = createFruitClient(p192, v193, u196);

    if not u224 then
        return;
    end;

    local Character = LocalPlayer.Character;
    local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart");
    local Humanoid = Character:WaitForChild("Humanoid");
    local Holding = Parent:WaitForChild("Holding");
    local u225 = Parent:FindFirstChild("MousePos") or Parent:WaitForChild("Mouse");

    local function remotesFor(u226: string, u227: string) -- Line: 1765
        -- upvalues: u197 (copy)
        return u226 ~= u227 and {
            event = u197.event,
            func = {
                InvokeServer = function(p228, p229, ...) -- Line: 1773, Name: InvokeServer
                    -- upvalues: u227 (copy), u226 (copy), u197 (ref)
                    if p229 == u227 then
                        p229 = u226;
                    end;

                    return u197.func:InvokeServer(p229, ...);
                end
            }
        } or u197;
    end;

    local function buildCtx(p230: userdata, p231: userdata?, p232: any, p233: any) -- Line: 1783
        -- upvalues: LocalPlayer (copy), Character (copy), Humanoid (copy), HumanoidRootPart (copy), Parent (copy), Mouse (ref), Holding (copy), u225 (copy), u197 (copy), l_require (ref), deepMerge (copy), deepCopy (copy), u196 (copy)
        local v234 = {
            player = LocalPlayer,
            character = Character,
            humanoid = Humanoid,
            rootPart = HumanoidRootPart,
            tool = Parent,
            camera = workspace.CurrentCamera,
            mouse = Mouse,
            holdingInstance = Holding,
            mousePosInstance = u225,
            remotes = p232 or u197
        };
        local v235;

        if p231 then
            v235 = l_require((p231:WaitForChild("Shared")));

            if v235 and type(p233) == "table" then
                v235 = deepMerge(deepCopy(v235), p233);
            end;
        else
            v235 = nil;
        end;

        v234.shared = v235;
        v234.movesetShared = l_require((p230:WaitForChild("Shared")));
        v234.data = u196;

        function v234.aim(p236) -- Line: 1805
            -- upvalues: Mouse (ref)
            return Mouse.Hit.Position;
        end;

        return v234;
    end;

    local function handlerFor(p237: userdata, p238: userdata, p239: string, p240: string, p241: any) -- Line: 1811
        -- upvalues: l_require (ref), buildCtx (copy), remotesFor (copy)
        local u242 = l_require((p238:WaitForChild("Client")));
        local u243 = buildCtx(p237, p238, remotesFor(p239, p240), p241);

        return function(p244: string, p245: any, p246: userdata) -- Line: 1820
            -- upvalues: u242 (copy), u243 (copy)
            return u242.onInput(u243, p244, p245, p246);
        end;
    end;

    local function runMovesetSetup(p247: userdata) -- Line: 1829
        -- upvalues: l_require (ref), buildCtx (copy)
        if p247:IsA("Folder") and p247.Name ~= "Bindings" then
            local Client = p247:FindFirstChild("Client");
            local v248;

            if Client then
                v248 = l_require(Client);
            else
                v248 = nil;
            end;

            if v248 and v248.setup then
                v248.setup((buildCtx(p247, nil)));
            end;
        end;
    end;

    for _, child in u195:GetChildren() do
        runMovesetSetup(child);
    end;

    u195.ChildAdded:Connect(runMovesetSetup);
    local u249 = {};

    local function registerBinding(p250: table) -- Line: 1846
        -- upvalues: u1 (ref), findMoveFolder (copy), handlerFor (copy), u249 (copy), u224 (copy)
        local v251 = u1[p250.key];

        if not v251 then
            return false;
        end;

        local v252, v253 = findMoveFolder(p250.moveset, p250.move);
        local v254;

        if v252 and v253 then
            v254 = handlerFor(v252, v253, p250.key, p250.move, p250.sharedOverrides);
        else
            v254 = nil;
        end;

        local v255, v256 = findMoveFolder(p250.awakenedMoveset, p250.awakenedMove);
        local v257;

        if v255 and v256 then
            v257 = handlerFor(v255, v256, p250.key, p250.awakenedMove, p250.awakenedSharedOverrides);
        else
            v257 = nil;
        end;

        if not (v254 or v257) then
            return false;
        end;

        u249[p250.key] = true;
        u224.add(v251, v254, v257);

        return true;
    end;

    for _, v in readBindings() do
        if not u249[v.key] then
            registerBinding(v);
        end;
    end;

    local Bindings = u195:FindFirstChild("Bindings");

    if Bindings and Bindings:IsA("Folder") then
        local function watchBinding(u258: userdata) -- Line: 1896
            -- upvalues: parseBindingFolder (copy), registerBinding (copy)
            if not u258:IsA("Folder") then
                return;
            end;

            local u259 = false;
            u258.AttributeChanged:Connect(function() -- Line: 1901
                -- upvalues: u259 (ref), u258 (copy), parseBindingFolder (ref), registerBinding (ref)
                if u259 then
                    return;
                end;

                u259 = true;
                task.defer(function() -- Line: 1906
                    -- upvalues: u259 (ref), u258 (ref), parseBindingFolder (ref), registerBinding (ref)
                    u259 = false;
                    local v260 = parseBindingFolder(u258);

                    if v260 then
                        registerBinding(v260);
                    end;
                end);
            end);
        end;

        local function refreshBinding(p261: userdata) -- Line: 1890
            -- upvalues: parseBindingFolder (copy), registerBinding (copy)
            local v262 = parseBindingFolder(p261);

            if v262 then
                registerBinding(v262);
            end;
        end;

        for _, child in Bindings:GetChildren() do
            if child:IsA("Folder") then
                local u263 = false;
                child.AttributeChanged:Connect(function() -- Line: 1901
                    -- upvalues: u263 (ref), child (copy), parseBindingFolder (copy), registerBinding (copy)
                    if u263 then
                        return;
                    end;

                    u263 = true;
                    task.defer(function() -- Line: 1906
                        -- upvalues: u263 (ref), child (ref), parseBindingFolder (ref), registerBinding (ref)
                        u263 = false;
                        local v264 = parseBindingFolder(child);

                        if v264 then
                            registerBinding(v264);
                        end;
                    end);
                end);
            end;
        end;

        Bindings.ChildAdded:Connect(function(u265) -- Line: 1915
            -- upvalues: parseBindingFolder (copy), registerBinding (copy), refreshBinding (copy)
            if u265:IsA("Folder") then
                local u266 = false;
                u265.AttributeChanged:Connect(function() -- Line: 1901
                    -- upvalues: u266 (ref), u265 (copy), parseBindingFolder (ref), registerBinding (ref)
                    if u266 then
                        return;
                    end;

                    u266 = true;
                    task.defer(function() -- Line: 1906
                        -- upvalues: u266 (ref), u265 (ref), parseBindingFolder (ref), registerBinding (ref)
                        u266 = false;
                        local v267 = parseBindingFolder(u265);

                        if v267 then
                            registerBinding(v267);
                        end;
                    end);
                end);
            end;

            task.defer(refreshBinding, u265);
        end);
    end;

    u197.event.OnClientEvent:Connect(function(p268, p269, p270) -- Line: 1924
        -- upvalues: u1 (ref), u224 (copy)
        if p268 == "SetCooldown" and (type(p269) == "string" and type(p270) == "number") then
            local v271 = u1[p269];

            if v271 and u224.setCooldown then
                u224.setCooldown(v271, p270);
            end;
        end;
    end);
end;