-- Decompiled with Potassium's decompiler.

local RuntimeLib = require(game:GetService("ReplicatedStorage"):WaitForChild("rbxts_include"):WaitForChild("RuntimeLib"));
local KnitClient = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@easy-games", "knit", "src").KnitClient;
local v1 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "services");
local Players = v1.Players;
local ReplicatedStorage = v1.ReplicatedStorage;
local RunService = v1.RunService;
local Workspace = v1.Workspace;
local AnimationType = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "animation", "animation-type").AnimationType;
local BedwarsKitSkinMeta = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "games", "bedwars", "kit-skin", "bedwars-kit-skin-meta").BedwarsKitSkinMeta;
local BedwarsKit = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "games", "bedwars", "kit", "bedwars-kit").BedwarsKit;
local FishGroup = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "kit", "fisherman", "fisherman-drops").FishGroup;
local default = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "remotes").default;
local BaseKitController = RuntimeLib.import(script, script.Parent.Parent, "kit", "base-kit-controller").BaseKitController;
local u2 = setmetatable({}, {
    __tostring = function() -- Line: 19, Name: __tostring
        return "FishermanKitController";
    end,

    __index = BaseKitController
});
u2.__index = u2;

function u2.new(...) -- Line: 25
    -- upvalues: u2 (ref)
    local v3 = setmetatable({}, u2);

    return v3:constructor(...) or v3;
end;

function u2.constructor(p4) -- Line: 29
    -- upvalues: BaseKitController (copy), BedwarsKit (copy), AnimationType (copy)
    BaseKitController.constructor(p4, BedwarsKit.FISHERMAN, {
        animations = {
            AnimationType.FISHING_ROD_CAST,
            AnimationType.FISHING_ROD_CATCH_FAIL,
            AnimationType.FISHING_ROD_CATCH_SUCCESS,
            AnimationType.FISHING_ROD_IDLE,
            AnimationType.FISHING_ROD_PULLING
        }
    });
    p4.Name = "FishermanKitController";
    p4.groupMap = {};
end;

function u2.KnitStart(u5) -- Line: 36
    -- upvalues: BaseKitController (copy), default (copy)
    BaseKitController.KnitStart(u5);
    default.Client:Get("FishGroupSpawn"):Connect(function(p6) -- Line: 38
        -- upvalues: u5 (copy)
        u5:createFishGroupVisual(p6.position, p6.tier);
    end);
    default.Client:Get("FishGroupDespawn"):Connect(function(p7) -- Line: 41
        -- upvalues: u5 (copy)
        local v8 = u5.groupMap[p7.position];

        if v8 ~= nil then
            v8:Destroy();
        end;

        u5.groupMap[p7.position] = nil;
    end);
end;

function u2.onKitLocalActivated(p9, p10) -- Line: 54
end;

function u2.onKitLocalDeactivated(p11) -- Line: 56
end;

function u2.onKitReplicationActivated(p12, p13) -- Line: 58
end;

function u2.onKitReplicationDeactivated(p14) -- Line: 60
end;

function u2.onInnateAbilityEnabled(p15, p16, p17) -- Line: 62
end;

function u2.onAbilityUsed(p18, p19, p20) -- Line: 64
end;

function u2.createFishGroupVisual(p21, p22, p23) -- Line: 66
    -- upvalues: ReplicatedStorage (copy), KnitClient (copy), Players (copy), BedwarsKitSkinMeta (copy), FishGroup (copy), Workspace (copy)
    local FishPondOne = ReplicatedStorage.Assets.Effects.FishPondOne;
    local fisherman = BedwarsKitSkinMeta[KnitClient.Controllers.KitController:getKitSkin(Players.LocalPlayer)].fisherman;
    local v24;

    if fisherman == nil then
        v24 = fisherman;
    else
        v24 = fisherman.tier_one_pond;
    end;

    if v24 then
        if fisherman == nil then
            FishPondOne = fisherman;
        else
            FishPondOne = fisherman.tier_one_pond;
        end;
    end;

    if p23 == FishGroup.PURPLE then
        local v25;

        if fisherman == nil then
            v25 = fisherman;
        else
            v25 = fisherman.tier_two_pond;
        end;

        if v25 then
            FishPondOne = fisherman.tier_two_pond;
        else
            FishPondOne = ReplicatedStorage.Assets.Effects.FishPondTwo;
        end;
    end;

    local v26 = FishPondOne:Clone();
    v26:PivotTo(CFrame.new(p22) * CFrame.Angles(0, 0, 1.5707963267948966));
    v26.Parent = Workspace;
    local PrimaryPart = v26.PrimaryPart;
    p21.groupMap[p22] = v26;
    p21:spawnSwimmingFish(PrimaryPart, p23);
end;

function u2.getRandomPointInCylinder(p27, p28) -- Line: 104
    local v29 = p28.Y / 2;
    local math_max_ret = math.max(1, p28.X - 4);
    local math_max_ret2 = math.max(1, v29 - 2);
    local v30 = (math.random() - 0.5) * math_max_ret;
    local math_random_ret = math.random();
    local v31 = math_max_ret2 * math.sqrt(math_random_ret);
    local v32 = math.random() * 3.141592653589793 * 2;
    local v33 = v31 * math.cos(v32);
    local v34 = v31 * math.sin(v32);

    return Vector3.new(v30, v33, v34);
end;

function u2.spawnSwimmingFish(u35, u36, p37) -- Line: 122
    -- upvalues: ReplicatedStorage (copy), FishGroup (copy), RunService (copy)
    local Fisherman = ReplicatedStorage.Assets.Misc.Fisherman;
    local Children = Fisherman:GetChildren();

    if #Children == 0 then
        return nil;
    end;

    local function _(p38) -- Line: 129
        return p38.Name ~= "shark";
    end;

    local v39 = 0;
    local v40 = {};

    for i, v in Children do
        local _ = i - 1;

        if v.Name ~= "shark" == true then
            v39 = v39 + 1;
            v40[v39] = v;
        end;
    end;

    local math_random_ret = math.random(4, 8);
    local v41 = false;
    local v42 = 0;
    local u43 = {};

    while true do
        if v41 then
            v42 = v42 + 1;
        else
            v41 = true;
        end;

        if v42 >= math_random_ret then
            local v44 = p37 == FishGroup.PURPLE and Fisherman:FindFirstChild("shark");

            if v44 then
                local v45 = v44:Clone();
                v45.PivotOffset = CFrame.Angles(0, -1.5707963267948966, 0);
                v45.Anchored = true;
                v45.CanCollide = false;
                v45.Parent = u36;
                local v46 = {
                    part = v45,
                    currentLocalPos = u35:getRandomPointInCylinder(u36.Size),
                    targetLocalPos = u35:getRandomPointInCylinder(u36.Size),
                    speed = math.random(40, 80) / 10,
                    turnSpeed = math.random(15, 30) / 10
                };
                table.insert(u43, v46);
            end;

            local u47 = nil;
            u47 = RunService.Heartbeat:Connect(function(p48) -- Line: 196
                -- upvalues: u36 (copy), u47 (ref), u43 (copy), u35 (copy)
                if not u36.Parent then
                    u47:Disconnect();

                    return nil;
                end;

                for _, v in u43 do
                    if (v.targetLocalPos - v.currentLocalPos).Magnitude < 2 then
                        v.targetLocalPos = u35:getRandomPointInCylinder(u36.Size);
                        v.speed = math.random(40, 80) / 10;
                    end;

                    local Unit = (v.targetLocalPos - v.currentLocalPos).Unit;
                    v.currentLocalPos = v.currentLocalPos + Unit * (v.speed * p48);
                    local v49 = u36.CFrame:PointToWorldSpace(v.currentLocalPos);
                    local v50 = u36.CFrame:PointToWorldSpace(v.currentLocalPos + Unit);
                    local CFrame_new_ret = CFrame.new(v49, v50);
                    v.part:PivotTo(CFrame_new_ret);
                end;
            end);

            return;
        end;

        local v51 = v40[math.random(0, #v40 - 1) + 1]:Clone();
        v51.PivotOffset = CFrame.Angles(0, 1.5707963267948966, 0);
        v51.Anchored = true;
        v51.CanCollide = false;
        v51.Parent = u36;
        local v52 = {
            part = v51,
            currentLocalPos = u35:getRandomPointInCylinder(u36.Size),
            targetLocalPos = u35:getRandomPointInCylinder(u36.Size),
            speed = math.random(40, 80) / 10,
            turnSpeed = math.random(15, 30) / 10
        };
        table.insert(u43, v52);
    end;
end;

KnitClient.CreateController(u2.new());

return nil;