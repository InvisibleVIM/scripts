-- Decompiled with Potassium's decompiler.

local RunService = game:GetService("RunService");
local v1 = RunService:IsServer();
local l_pcall = pcall;
local u2 = nil;
local u3 = {};
local u4 = nil;
local bit32_bxor = bit32.bxor;
local u5 = nil;
local Flags = require(game.ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Flags"));
local u6;

if RunService:IsServer() and RunService:IsRunning() then
    u6 = require(game.ServerScriptService:WaitForChild("NetServer"));
else
    u6 = nil;
end;

local u7 = false;

if RunService:IsRunning() then
    if v1 then
        u4 = tostring(math.random(-9999999, 9999999));

        function script.seed.OnServerInvoke() -- Line: 13
            -- upvalues: u4 (ref)
            return u4;
        end;
    else
        local v8, v9 = script.seed:InvokeServer();
        u4 = v8;
        u7 = v9;

        function script.seed.OnClientInvoke(p10, p11) -- Line: 18
            -- upvalues: u7 (ref), u4 (ref), u5 (ref)
            local _ = p10 == "LoadModule";
            u7 = p10;
            u4 = p11;
            u5 = u4 * 2;
        end;
    end;

    u5 = u4 * 2;
end;

local u12 = require(script.netutil)()["1"]();

if RunService:IsRunning() then
    if RunService:IsServer() then
        function u6.cb(p13) -- Line: 34
            -- upvalues: u2 (ref)
            u2 = p13;
        end;

        u6.getname = u12;
        u6.set({
            IDBASE = 909090,
            key = u5,
            seed = u4,
            virtualEvents = u3,
            script = script
        });
    else
        repeat
            task.wait();
            l_pcall(function() -- Line: 41
                -- upvalues: u2 (ref)
                local v14 = nil;

                for _, child in pairs(script:GetChildren()) do
                    if child:GetAttribute("Id") ~= nil then
                        v14 = child;
                        break;
                    end;
                end;

                u2 = v14;
            end);
        until u2;

        local game_ReplicatedStorage = game.ReplicatedStorage;
        local u15 = {
            game_ReplicatedStorage.Util,
            game_ReplicatedStorage.Remotes,
            game_ReplicatedStorage.Assets,
            game_ReplicatedStorage.Common,
            game_ReplicatedStorage.FX
        };

        local function sp(p16) -- Line: 52
            -- upvalues: u15 (copy)
            p16.Parent = u15[math.random(#u15)];
        end;

        u2.Parent = u15[math.random(#u15)];
        script.ChildAdded:Connect(function(p17) -- Line: 56
            -- upvalues: u2 (ref), u15 (copy)
            if p17:GetAttribute("Id") then
                u2 = p17;
                task.defer(function() -- Line: 59
                    -- upvalues: u2 (ref), u15 (ref)
                    u2.Parent = u15[math.random(#u15)];
                end);
            end;
        end);
    end;
end;

local function u30(u18) -- Line: 68
    -- upvalues: u3 (copy), u6 (copy), u7 (ref), u2 (ref), u12 (copy), u5 (ref), bit32_bxor (copy)
    if u3[u18] then
        return u3[u18];
    end;

    local u19 = script:WaitForChild(u18, 99);
    local u20 = {
        __OnServerEvent = {},
        __OnClientEvent = {}
    };
    u20.OnServerEvent = {
        Connect = function(p21, p22) -- Line: 74, Name: Connect
            -- upvalues: u20 (copy), u6 (ref), u19 (copy)
            table.insert(u20.__OnServerEvent, p22);
            u6.connectOrganic(u19, p22);
        end
    };
    u20.OnClientEvent = {
        Connect = function(p23, u24) -- Line: 80, Name: Connect
            -- upvalues: u19 (copy)
            u19.OnClientEvent:Connect(function(...) -- Line: 82
                -- upvalues: u24 (copy)
                u24(...);
            end);
        end
    };
    local v25 = `failed to find event {u18}`;
    assert(v25);

    function u20.FireServer(p26, ...) -- Line: 89
        -- upvalues: u7 (ref), u2 (ref), u12 (ref), u18 (copy), u5 (ref), bit32_bxor (ref), u19 (copy)
        if u7 then
            u2:FireServer(u12(u18), bit32_bxor(u2:GetAttribute("Id") + 909090, u5), ...);

            return;
        end;

        u19:FireServer(...);
    end;

    function u20.FireClient(p27, p28, ...) -- Line: 96
        -- upvalues: u19 (copy)
        u19:FireClient(p28, ...);
    end;

    function u20.FireAllClients(p29, ...) -- Line: 99
        -- upvalues: u19 (copy)
        u19:FireAllClients(...);
    end;

    u3[u18] = u20;

    return u20;
end;

local function get(p31: any, p32: any, p33: boolean?) -- Line: 107
    -- upvalues: RunService (copy), Flags (copy), u30 (copy)
    local v34 = (p32 == "RemoteEvent" and "RE/" or "RF/") .. p31;

    if RunService:IsServer() or not RunService:IsRunning() then
        local v35 = script:FindFirstChild(v34);

        if not v35 then
            v35 = Instance.new(p32);
            v35.Name = v34;
            v35.Parent = script;

            if p33 and Flags.ALLOW_VIRTUAL_REMOTES then
                v35:SetAttribute("Virtual", true);
            end;
        end;

        if v35:GetAttribute("Virtual") and Flags.ALLOW_VIRTUAL_REMOTES then
            return u30(v34);
        end;

        return v35;
    end;

    local v36 = script:WaitForChild(v34, 99);

    if not v36 then
        error(string.format("Failed to find %s: %s", p32, v34));
    end;

    if v36:GetAttribute("Virtual") and Flags.ALLOW_VIRTUAL_REMOTES then
        return u30(v34);
    end;

    return v36;
end;

return {
    RemoteEvent = function(p37: table, p38: string, p39: boolean?) -- Line: 158, Name: RemoteEvent
        -- upvalues: get (copy)
        return get(p38, "RemoteEvent", p39);
    end,

    RemoteFunction = function(p40: table, p41: string) -- Line: 162, Name: RemoteFunction
        -- upvalues: get (copy)
        return get(p41, "RemoteFunction");
    end
};