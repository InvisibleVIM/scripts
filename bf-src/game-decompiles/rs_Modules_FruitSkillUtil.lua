-- Decompiled with Potassium's decompiler.

local RunService = game:GetService("RunService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local ServerStorage = game:GetService("ServerStorage");
local TableUtil = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("TableUtil"));
local GlobalUtil = require(game.ReplicatedStorage.GlobalUtil);
local u1 = {
    ["Blox Fruit"] = true,
    Gun = true,
    Melee = true,
    Sword = true
};
local u2 = { "Light-Light", "Sand-Sand", "Magma-Magma", "Flame-Flame", "Eagle-Eagle", "Phoenix-Phoenix", "Dragon-Dragon", "Love-Love", "Spider-Spider", "Ghost-Ghost", "Smoke-Smoke", "Spin-Spin", "Blade-Blade", "Gravity-Gravity", "Shadow-Shadow", "Venom-Venom", "Spirit-Spirit", "Blizzard-Blizzard", "Sound-Sound", "Gas-Gas", "Rocket-Rocket" };

function getItemsFolder()
    -- upvalues: RunService (copy), GlobalUtil (copy), ServerStorage (copy)
    if not RunService:IsRunning() or (GlobalUtil.FFlags.IsUnitTest or GlobalUtil.FFlags.IsSandboxed) then
        return ServerStorage:WaitForChild("Items");
    end;

    if RunService:IsServer() then
        return ServerStorage:WaitForChild("Items");
    end;

    return nil;
end;

function assembleServerData()
    -- upvalues: u1 (copy), TableUtil (copy)
    local v3 = getItemsFolder();

    if not v3 then
        error("bad folder");
    end;

    local Movesets = require(game.ServerScriptService.Movesets);
    local v4 = {};

    for _, child in ipairs(v3:GetChildren()) do
        if child:IsA("Tool") and u1[child.ToolTip] then
            local LegacyData = Movesets.getLegacyData(child.Name);
            local v5 = TableUtil.deepCopy(LegacyData);
            TableUtil.deepFreeze(v5);
            v4[child.Name] = v5;
        end;
    end;

    table.freeze(v4);

    return v4;
end;

local u13 = {
    getFruitDataAsync = function() -- Line: 91, Name: getFruitDataAsync
        -- upvalues: RunService (copy), GlobalUtil (copy), ReplicatedStorage (copy)
        if not RunService:IsRunning() or (GlobalUtil.FFlags.IsUnitTest or GlobalUtil.FFlags.IsSandboxed) then
            return assembleServerData();
        end;

        if RunService:IsServer() then
            return assembleServerData();
        end;

        local GetFruitData = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GetFruitData");
        assert(GetFruitData:IsA("RemoteFunction"));

        return GetFruitData:InvokeServer();
    end,

    MobileM1ButtonActivated = function(p6) -- Line: 106, Name: MobileM1ButtonActivated
        local HeldTool = p6.HeldTool;
        local InputObject = p6.InputObject;
        local TapHoldButton = p6.TapHoldButton;

        if HeldTool.Name == "Dragon-Dragon" then
            require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse = nil;
            local u7 = nil;
            u7 = InputObject.Changed:Connect(function(p8) -- Line: 114
                -- upvalues: InputObject (copy), u7 (ref), HeldTool (copy), TapHoldButton (copy)
                if p8 == "UserInputState" and InputObject.UserInputState == Enum.UserInputState.End then
                    u7:Disconnect();
                    HeldTool:Deactivate();

                    if TapHoldButton and require(game.ReplicatedStorage.Global).mobileSelectionFrame == TapHoldButton then
                        require(game.ReplicatedStorage.Global).mobileSelectionFrame.BackgroundColor3 = Color3.new();
                        require(game.ReplicatedStorage.Global).mobileSelectionFrame = nil;
                        require(game.ReplicatedStorage.Global).mobileSelection = nil;
                    end;

                    task.defer(function() -- Line: 123
                        require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse = nil;
                    end);
                end;
            end);
            HeldTool:Activate();

            return;
        end;

        require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse = InputObject;
        require(game.ReplicatedStorage.Global).updateMouseWrapper(InputObject);
        InputObject.KeyCode = Enum.KeyCode.G;
        local u9 = nil;
        u9 = InputObject.Changed:Connect(function(p10) -- Line: 135
            -- upvalues: InputObject (copy), u9 (ref), TapHoldButton (copy)
            if p10 == "UserInputState" and InputObject.UserInputState == Enum.UserInputState.End then
                u9:Disconnect();

                if TapHoldButton and require(game.ReplicatedStorage.Global).mobileSelectionFrame == TapHoldButton then
                    require(game.ReplicatedStorage.Global).mobileSelectionFrame.BackgroundColor3 = Color3.new();
                    require(game.ReplicatedStorage.Global).mobileSelectionFrame = nil;
                    require(game.ReplicatedStorage.Global).mobileSelection = nil;
                end;

                InputObject.KeyCode = Enum.KeyCode.G;
                require(game.ReplicatedStorage.Global).TestGamePrint("end from here");
                require(game.ReplicatedStorage.Global).casFunc("DevilFruit", Enum.UserInputState.End, InputObject, Enum.KeyCode.G);
                task.defer(function() -- Line: 151
                    require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse = nil;
                end);
            end;
        end);
        task.defer(function() -- Line: 158
            -- upvalues: InputObject (copy)
            require(game.ReplicatedStorage.Global).TestGamePrint("cast from here");
            require(game.ReplicatedStorage.Global).casFunc("DevilFruit", Enum.UserInputState.Begin, InputObject, Enum.KeyCode.G);
        end);
    end,

    isToolSkillDisabled = function(p11: userdata, p12: string) -- Line: 169, Name: isToolSkillDisabled
        return p11:GetAttribute("DisabledSkill" .. p12) == true;
    end
};

function u13.IsSkillBlocked(p14: userdata, p15: userdata, p16: string) -- Line: 173
    -- upvalues: u13 (copy), u2 (copy)
    if u13.isToolSkillDisabled(p15, p16) then
        return true;
    end;

    if p16 == "F" and (p14.Character and (p14.Character:HasTag("TargetEggOwner") and table.find(u2, p15.Name))) then
        local v17 = { "Magma-Magma" };
        local v18 = {};
        local AwakenedMoves = p15:FindFirstChild("AwakenedMoves");

        if AwakenedMoves then
            AwakenedMoves = AwakenedMoves:FindFirstChild(p16);
        end;

        if table.find(v17, p15.Name) then
            if AwakenedMoves then
                return true, "<Color=Red>You can\'t use this skill while holding the Target Egg!<Color=/>";
            end;
        else
            if not table.find(v18, p15.Name) then
                return true, "<Color=Red>You can\'t use this skill while holding the Target Egg!<Color=/>";
            end;

            if not AwakenedMoves then
                return true, "<Color=Red>You can\'t use this skill while holding the Target Egg!<Color=/>";
            end;
        end;
    end;

    return false;
end;

return u13;