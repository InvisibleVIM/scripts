-- Decompiled with Potassium's decompiler.

local RuntimeLib = require(game:GetService("ReplicatedStorage"):WaitForChild("rbxts_include"):WaitForChild("RuntimeLib"));
local DeviceUtil = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@easy-games", "game-core", "out").DeviceUtil;
local u1 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "roact", "src");
local v2 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "roact-hooks", "src");
local Players = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "services").Players;
local v3 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "minigame", "minigame-meta");
local getMinigameMeta = v3.getMinigameMeta;
local MinigameType = v3.MinigameType;
local MinigameUtil = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "minigame", "minigame-util").MinigameUtil;
local default = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "remotes").default;
local MinigameScoreBar = RuntimeLib.import(script, script.Parent, "minigame-team-score-hud").MinigameScoreBar;

return {
    IceFishingHUD = v2.new(u1)(function(p4, p5) -- Line: 13
        -- upvalues: DeviceUtil (copy), MinigameUtil (copy), Players (copy), getMinigameMeta (copy), MinigameType (copy), default (copy), u1 (copy), MinigameScoreBar (copy)
        local useEffect = p5.useEffect;
        local useState = p5.useState;
        local v6;

        if DeviceUtil.isHoarceKat() then
            v6 = nil;
        else
            v6 = MinigameUtil:getMinigameTeamIdByPlayer(Players.LocalPlayer);
        end;

        local v7, u8 = useState({});
        local os_time_ret = os.time();
        local duration = getMinigameMeta(MinigameType.ICE_FISHING).duration;
        local v9, _ = useState(os_time_ret + (duration == nil and 90 or duration));
        useEffect(function() -- Line: 24
            -- upvalues: DeviceUtil (ref), default (ref), u8 (copy)
            if DeviceUtil.isHoarceKat() then
                return nil;
            end;

            local u11 = default.Client:Get("IceFishingScoreUpdated"):Connect(function(p10) -- Line: 29
                -- upvalues: u8 (ref)
                u8(p10.scoreUpdate);
            end);

            return function() -- Line: 32
                -- upvalues: u11 (copy)
                u11:Disconnect();
            end;
        end, {});

        return u1.createFragment({
            IceFishingHud = u1.createElement("ScreenGui", {
                ResetOnSpawn = false,
                DisplayOrder = 99,
                IgnoreGuiInset = true
            }, { u1.createElement(MinigameScoreBar, {
                    ScoreIcon = "🐟",
                    Scores = v7,
                    MyTeam = v6,
                    EndTime = v9
                }) })
        });
    end)
};