-- Decompiled with Potassium's decompiler.

local v1 = require(game:GetService("ReplicatedStorage"):WaitForChild("rbxts_include"):WaitForChild("RuntimeLib")).import(script, game:GetService("ReplicatedStorage"), "TS", "asphalt", "generated", "images");
local v2 = {};
local v3 = setmetatable({}, {
    __index = v2
});
v3.GOLD = "gold";
v2.gold = "GOLD";
v3.SPECIAL = "special";
v2.special = "SPECIAL";
v3.DIAMOND = "diamond";
v2.diamond = "DIAMOND";
v3.IRON = "iron";
v2.iron = "IRON";
local u4 = {
    [v3.GOLD] = {
        name = "Gold",
        model = "fish_gold",
        icon = v1.ui.common.diamond_icon,
        color = Color3.fromRGB(247, 181, 44)
    },
    [v3.SPECIAL] = {
        name = "Special",
        model = "fish_special",
        icon = v1.ui.common.diamond_icon,
        color = Color3.fromRGB(220, 111, 127)
    },
    [v3.DIAMOND] = {
        name = "Diamond",
        model = "fish_diamond",
        icon = v1.ui.common.diamond_icon,
        color = Color3.fromRGB(2, 247, 247)
    },
    [v3.IRON] = {
        name = "Iron",
        model = "fish_iron",
        icon = v1.ui.common.diamond_icon,
        color = Color3.fromRGB(145, 140, 146)
    }
};

return {
    getFishMetadata = function(p5) -- Line: 45, Name: getFishMetadata
        -- upvalues: u4 (copy)
        return u4[p5];
    end,

    FishType = v3,
    FishMeta = u4
};