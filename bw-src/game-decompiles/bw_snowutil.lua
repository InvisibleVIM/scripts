-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = require(game:GetService("ReplicatedStorage"):WaitForChild("rbxts_include"):WaitForChild("RuntimeLib")).import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "services").ReplicatedStorage;
local v1 = {};
local v2 = {};
local v3 = setmetatable({}, {
    __index = v2
});
v3.Straight = 0;
v2[0] = "Straight";
v3.LeftTurn = 1;
v2[1] = "LeftTurn";
v3.RightTurn = 2;
v2[2] = "RightTurn";
v1.LevelPieceType = v3;
v1.LevelPieceMeta = {
    [v3.Straight] = {
        modelAsset = ReplicatedStorage.Assets.Misc.SnowboardingLevelPiece_Straight
    },
    [v3.LeftTurn] = {
        modelAsset = ReplicatedStorage.Assets.Misc.SnowboardingLevelPiece_LeftTurn
    },
    [v3.RightTurn] = {
        modelAsset = ReplicatedStorage.Assets.Misc.SnowboardingLevelPiece_RightTurn
    }
};
local v4 = {};
local v5 = setmetatable({}, {
    __index = v4
});
v5.Log = 0;
v4[0] = "Log";
v5.Rock = 1;
v4[1] = "Rock";
v5.Tree = 2;
v4[2] = "Tree";
v1.ObstacleType = v5;

return {
    SnowboardingMinigameUtil = v1
};