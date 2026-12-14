-- Decompiled with Potassium's decompiler.

local AttributeCounter = require(game.ReplicatedStorage.Util.AttributeCounter);
local LocalPlayer = game:GetService("Players").LocalPlayer;
local table_freeze_ret = table.freeze({
    CORE_PLAYER_LIST_LOCK = "CORE_PLAYER_LIST_LOCK",
    NOTIFICATIONS_SCREEN_LOCK = "NOTIFICATIONS_SCREEN_LOCK",
    TOUCH_GUI_LOCK = "TOUCH_GUI_LOCK",
    HUD_LOCK = "MenuHidden",
    NPC_INTERACTION_LOCK = "NPC_INTERACTION_LOCK",
    HOT_BAR_LOCK = "HOT_BAR_LOCK"
});

local function connectBackpack() -- Line: 27
    -- upvalues: AttributeCounter (copy), LocalPlayer (copy), table_freeze_ret (copy)
    local Backpack = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Backpack");

    if Backpack and Backpack:IsA("ScreenGui") then
        local function update() -- Line: 31
            -- upvalues: AttributeCounter (ref), LocalPlayer (ref), table_freeze_ret (ref), Backpack (copy)
            Backpack.Enabled = AttributeCounter.get(LocalPlayer, table_freeze_ret.HOT_BAR_LOCK) <= 0;
        end;

        Backpack.Enabled = AttributeCounter.get(LocalPlayer, table_freeze_ret.HOT_BAR_LOCK) <= 0;
        AttributeCounter.connect(LocalPlayer, table_freeze_ret.HOT_BAR_LOCK, update);
        local Hotbar = Backpack:WaitForChild("Hotbar");

        local function updateHotbar() -- Line: 39
            -- upvalues: Hotbar (copy), AttributeCounter (ref), LocalPlayer (ref), table_freeze_ret (ref)
            Hotbar.Visible = AttributeCounter.get(LocalPlayer, table_freeze_ret.HUD_LOCK) == 0;
        end;

        Hotbar.Visible = AttributeCounter.get(LocalPlayer, table_freeze_ret.HUD_LOCK) == 0;
        AttributeCounter.connect(LocalPlayer, table_freeze_ret.HUD_LOCK, updateHotbar);
    end;
end;

local function connectNotifications() -- Line: 47
    -- upvalues: AttributeCounter (copy), LocalPlayer (copy), table_freeze_ret (copy)
    local Notifications = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Notifications");

    if Notifications and Notifications:IsA("ScreenGui") then
        local function v1() -- Line: 51
            -- upvalues: AttributeCounter (ref), LocalPlayer (ref), table_freeze_ret (ref), Notifications (copy)
            Notifications.Enabled = AttributeCounter.get(LocalPlayer, table_freeze_ret.NOTIFICATIONS_SCREEN_LOCK) <= 0;
        end;

        Notifications.Enabled = AttributeCounter.get(LocalPlayer, table_freeze_ret.NOTIFICATIONS_SCREEN_LOCK) <= 0;
        AttributeCounter.connect(LocalPlayer, table_freeze_ret.NOTIFICATIONS_SCREEN_LOCK, v1);
    end;
end;

local function connectTouchGUI() -- Line: 60
    -- upvalues: LocalPlayer (copy), AttributeCounter (copy), table_freeze_ret (copy)
    local function _() -- Line: 61
        -- upvalues: LocalPlayer (ref)
        local TouchGui = LocalPlayer.PlayerGui:FindFirstChild("TouchGui");

        if TouchGui and TouchGui:IsA("ScreenGui") then
            return TouchGui;
        end;

        return nil;
    end;

    local function v3() -- Line: 68
        -- upvalues: AttributeCounter (ref), LocalPlayer (ref), table_freeze_ret (ref)
        local v2 = AttributeCounter.get(LocalPlayer, table_freeze_ret.TOUCH_GUI_LOCK) > 0;
        local TouchGui = LocalPlayer.PlayerGui:FindFirstChild("TouchGui");

        if not (TouchGui and TouchGui:IsA("ScreenGui")) then
            TouchGui = nil;
        end;

        if TouchGui then
            TouchGui.Enabled = not v2;
            game:GetService("GuiService").TouchControlsEnabled = TouchGui.Enabled;
        end;
    end;

    local v4 = AttributeCounter.get(LocalPlayer, table_freeze_ret.TOUCH_GUI_LOCK) > 0;
    local TouchGui = LocalPlayer.PlayerGui:FindFirstChild("TouchGui");

    if not (TouchGui and TouchGui:IsA("ScreenGui")) then
        TouchGui = nil;
    end;

    if TouchGui then
        TouchGui.Enabled = not v4;
        game:GetService("GuiService").TouchControlsEnabled = TouchGui.Enabled;
    end;

    AttributeCounter.connect(LocalPlayer, table_freeze_ret.TOUCH_GUI_LOCK, v3);
end;

local function connectCoreGuiTypePlayerList() -- Line: 80
    -- upvalues: AttributeCounter (copy), LocalPlayer (copy), table_freeze_ret (copy)
    local function v6() -- Line: 81
        -- upvalues: AttributeCounter (ref), LocalPlayer (ref), table_freeze_ret (ref)
        local v5 = AttributeCounter.get(LocalPlayer, table_freeze_ret.CORE_PLAYER_LIST_LOCK) > 0;
        game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not v5);
    end;

    local v7 = AttributeCounter.get(LocalPlayer, table_freeze_ret.CORE_PLAYER_LIST_LOCK) > 0;
    game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not v7);
    AttributeCounter.connect(LocalPlayer, table_freeze_ret.CORE_PLAYER_LIST_LOCK, v6);
end;

return {
    Attributes = table_freeze_ret,
    SpinnerLock = AttributeCounter.extendedLock(LocalPlayer, {
        table_freeze_ret.CORE_PLAYER_LIST_LOCK,
        table_freeze_ret.HUD_LOCK,
        table_freeze_ret.TOUCH_GUI_LOCK,
        table_freeze_ret.NOTIFICATIONS_SCREEN_LOCK,
        table_freeze_ret.NPC_INTERACTION_LOCK,
        table_freeze_ret.HOT_BAR_LOCK
    }),
    SceneLock = AttributeCounter.extendedLock(LocalPlayer, {
        table_freeze_ret.HUD_LOCK,
        table_freeze_ret.TOUCH_GUI_LOCK,
        table_freeze_ret.NPC_INTERACTION_LOCK,
        table_freeze_ret.HOT_BAR_LOCK
    }),
    GachaWindowLock = AttributeCounter.extendedLock(LocalPlayer, { table_freeze_ret.CORE_PLAYER_LIST_LOCK, table_freeze_ret.NPC_INTERACTION_LOCK }),

    OnStart = function(p8) -- Line: 111, Name: OnStart
        -- upvalues: connectBackpack (copy), connectNotifications (copy), connectTouchGUI (copy), connectCoreGuiTypePlayerList (copy)
        task.spawn(connectBackpack);
        task.spawn(connectNotifications);
        task.spawn(connectTouchGUI);
        task.spawn(connectCoreGuiTypePlayerList);
    end
};