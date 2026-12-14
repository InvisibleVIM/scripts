-- Decompiled with Potassium's decompiler.

local Type = require(game.ReplicatedStorage.Packages.Type);
require(game.ReplicatedStorage.Packages.Option);
require(game.ReplicatedStorage.Packages.Future);
require(game.ReplicatedStorage.Packages.Result);
require(game.ReplicatedStorage.Packages.Error);
local Global = require(game.ReplicatedStorage.Global);
local u1 = {};
local u2 = {
    TestGame = Type.boolean,
    IsUnitTest = Type.boolean,
    IsSandboxed = Type.boolean,
    TestGamePrint = Type.boolean,
    TestGameWarn = Type.boolean,
    __REACT_MICROPROFILER_LEVEL = Type.optional(Type.integer),
    __DEV__ = Type.boolean
};
u1.FFlags = setmetatable({}, {
    __index = function(p3: any, p4: string) -- Line: 44, Name: __index
        -- upvalues: Global (copy), u2 (copy), Type (copy)
        if p4 == "IsUnitTest" and workspace:HasTag("ENABLE_UNIT_TEST") then
            Global[p4] = true;
        end;

        local v5 = u2[p4];

        if v5 == nil then
            error((`unsupported fflag: {p4}`));
        end;

        if Type.boolean == v5 and Global[p4] == nil then
            Global[p4] = false;
        end;

        local v6 = Global[p4];
        local v7, v8 = v5(v6);

        if v7 then
            return v6;
        end;

        warn((`Global["{p4}"] doesn't match expected type: {v8}`));

        return v6;
    end,

    __newindex = function(p9: any, p10: string, p11: any) -- Line: 68, Name: __newindex
        -- upvalues: u2 (copy), Global (copy)
        local v12 = u2[p10];

        if v12 == nil then
            error((`unsupported fflag: {p10}`));
        end;

        local v13, v14 = v12(p11);
        local v15 = `fflag set failed for {p10}: {v14}`;
        assert(v13, v15);
        Global[p10] = p11;
    end
});

function u1.setCurrentlyStoringItem(p16: string?) -- Line: 87
    -- upvalues: Global (copy)
    Global.CurrentlyStoringItem = p16;
end;

function u1.tryGetCurrentlyStoringItem() -- Line: 91
    -- upvalues: Global (copy)
    return Global.CurrentlyStoringItem;
end;

function u1.testPrintAsync(...) -- Line: 94
    -- upvalues: u1 (copy), Global (copy)
    if u1.FFlags.IsSandboxed then
        print(...);

        return;
    end;

    while not u1.FFlags.TestGamePrint do
        task.wait();
    end;

    Global.TestGamePrint(...);
end;

function u1.testWarnAsync(...) -- Line: 105
    -- upvalues: u1 (copy), Global (copy)
    if u1.FFlags.IsSandboxed then
        warn(...);

        return;
    end;

    while not u1.FFlags.TestGameWarn do
        task.wait();
    end;

    Global.TestGameWarn(...);
end;

return u1;