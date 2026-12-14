-- Decompiled with Potassium's decompiler.

local RuntimeLib = require(game:GetService("ReplicatedStorage"):WaitForChild("rbxts_include"):WaitForChild("RuntimeLib"));
local v1 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@easy-games", "knit", "src");
local KnitClient = v1.KnitClient;
local KnitClient2 = v1.KnitClient;
local u2 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "maid", "Maid");
local Players = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "services").Players;
local ClientSyncEvents = RuntimeLib.import(script, script.Parent.Parent.Parent.Parent.Parent.Parent.Parent, "client-sync-events").ClientSyncEvents;
local ProjectileSourceController = RuntimeLib.import(script, script.Parent.Parent.Parent.Parent.Parent.Parent, "global", "combat", "projectile", "projectile-source-controller").ProjectileSourceController;
local AnimationType = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "animation", "animation-type").AnimationType;
local GameAnimationUtil = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "animation", "animation-util").GameAnimationUtil;
local ItemType = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "item", "item-type").ItemType;
local default = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "remotes").default;
local u3 = setmetatable({}, {
    __tostring = function() -- Line: 18, Name: __tostring
        return "FishingRodController";
    end,

    __index = ProjectileSourceController
});
u3.__index = u3;

function u3.new(...) -- Line: 24
    -- upvalues: u3 (ref)
    local v4 = setmetatable({}, u3);

    return v4:constructor(...) or v4;
end;

function u3.constructor(p5) -- Line: 28
    -- upvalues: ProjectileSourceController (copy), u2 (copy)
    ProjectileSourceController.constructor(p5);
    p5.Name = "FishingRodController";
    p5.animationMaid = u2.new();
    p5.activeFishing = false;
end;

function u3.KnitStart(u6) -- Line: 34
    -- upvalues: ProjectileSourceController (copy), ClientSyncEvents (copy), Players (copy), default (copy), GameAnimationUtil (copy), AnimationType (copy)
    ProjectileSourceController.KnitStart(u6);
    ClientSyncEvents.BeginProjectileTargeting:connect(function(p7) -- Line: 36
        -- upvalues: u6 (copy)
        if u6.activeFishing then
            p7:setCancelled(true);
        end;
    end);
    ClientSyncEvents.ProjectileDestroy:connect(function(p8) -- Line: 41
        -- upvalues: Players (ref), default (ref)
        if p8.projectileType ~= "fisherman_bobber" then
            return nil;
        end;

        if p8.projectile:GetAttribute("ProjectileShooter") ~= Players.LocalPlayer.UserId then
            return nil;
        end;

        default.Client:Get("PullFishingRod"):SendToServer({
            success = false
        });
    end);
    ClientSyncEvents.ProjectileLaunched:connect(function(p9) -- Line: 52
        -- upvalues: u6 (copy), GameAnimationUtil (ref), Players (ref), AnimationType (ref)
        if p9:isLocalShooter() and p9.projectileType == "fisherman_bobber" then
            u6.animationMaid:DoCleaning();
            u6.idleAnimation = GameAnimationUtil:playAnimation(Players.LocalPlayer, AnimationType.FISHING_ROD_IDLE, {
                looped = true
            });

            if u6.idleAnimation then
                u6.animationMaid:GiveTask(function() -- Line: 59
                    -- upvalues: u6 (ref)
                    local idleAnimation = u6.idleAnimation;

                    if idleAnimation ~= nil then
                        idleAnimation = idleAnimation:Stop();
                    end;

                    return idleAnimation;
                end);
            end;

            local u10 = GameAnimationUtil:playAnimation(Players.LocalPlayer, AnimationType.FISHING_ROD_CAST, {
                looped = false
            });

            if u10 then
                u6.animationMaid:GiveTask(function() -- Line: 71
                    -- upvalues: u10 (copy)
                    return u10:Stop();
                end);
            end;

            if u10 ~= nil then
                u10:GetMarkerReachedSignal("cast"):Wait();
            end;
        end;
    end);
end;

function u3.onEnable(u11, p12, u13) -- Line: 82
    -- upvalues: ClientSyncEvents (copy), Players (copy), default (copy), GameAnimationUtil (copy), AnimationType (copy), KnitClient2 (copy)
    u11.maid:GiveTask(ClientSyncEvents.ProjectileLaunched:connect(function(p14) -- Line: 84
        -- upvalues: Players (ref), u11 (copy)
        if p14.projectileType ~= "fisherman_bobber" then
            return nil;
        end;

        if p14.projectile:GetAttribute("ProjectileShooter") ~= Players.LocalPlayer.UserId then
            return nil;
        end;

        u11.activeFishing = true;
    end));
    u11.maid:GiveTask(ClientSyncEvents.ProjectileDestroy:connect(function(p15) -- Line: 94
        -- upvalues: Players (ref), u11 (copy)
        if p15.projectileType ~= "fisherman_bobber" then
            return nil;
        end;

        if p15.projectile:GetAttribute("ProjectileShooter") ~= Players.LocalPlayer.UserId then
            return nil;
        end;

        u11.animationMaid:DoCleaning();
        u11.activeFishing = false;
    end));
    u11.maid:GiveTask(function() -- Line: 105
        -- upvalues: u11 (copy), default (ref)
        u11.activeFishing = false;
        task.spawn(function() -- Line: 107
            -- upvalues: default (ref)
            default.Client:Get("PullFishingRod"):SendToServer({
                success = false
            });
        end);
    end);
    u11.animationMaid:DoCleaning();
    u11.maid:GiveTask(u11.animationMaid);
    task.spawn(function() -- Line: 115
        -- upvalues: u11 (copy), default (ref), u13 (copy), GameAnimationUtil (ref), Players (ref), AnimationType (ref), KnitClient2 (ref)
        u11.maid:GiveTask(default.Client:WaitFor("FishFound"):expect():Connect(function(p16) -- Line: 116
            -- upvalues: u13 (ref), u11 (ref), GameAnimationUtil (ref), Players (ref), AnimationType (ref), KnitClient2 (ref), default (ref)
            if not u13() then
                return nil;
            end;

            local idleAnimation = u11.idleAnimation;

            if idleAnimation ~= nil then
                idleAnimation:Stop();
            end;

            u11.idleAnimation = GameAnimationUtil:playAnimation(Players.LocalPlayer, AnimationType.FISHING_ROD_PULLING, {
                looped = true
            });

            if u11.idleAnimation then
                u11.animationMaid:GiveTask(function() -- Line: 128
                    -- upvalues: u11 (ref)
                    local idleAnimation2 = u11.idleAnimation;

                    if idleAnimation2 ~= nil then
                        idleAnimation2 = idleAnimation2:Stop();
                    end;

                    return idleAnimation2;
                end);
            end;

            KnitClient2.Controllers.FishingMinigameController:startMinigame(p16.dropData, function(p17) -- Line: 136
                -- upvalues: GameAnimationUtil (ref), Players (ref), AnimationType (ref), default (ref), u11 (ref)
                local v18;

                if p17.win then
                    v18 = GameAnimationUtil:playAnimation(Players.LocalPlayer, AnimationType.FISHING_ROD_CATCH_SUCCESS, {
                        looped = false
                    });
                    default.Client:Get("PullFishingRod"):SendToServer({
                        success = true
                    });
                else
                    v18 = GameAnimationUtil:playAnimation(Players.LocalPlayer, AnimationType.FISHING_ROD_CATCH_FAIL, {
                        looped = false
                    });
                    default.Client:Get("PullFishingRod"):SendToServer({
                        success = false
                    });
                end;

                if v18 then
                    u11.animationMaid:GiveTask(v18);
                end;

                local idleAnimation2 = u11.idleAnimation;

                if idleAnimation2 ~= nil then
                    idleAnimation2:Stop();
                end;
            end);
        end));
    end);
end;

function u3.canLaunch(p19) -- Line: 165
    return not p19.activeFishing;
end;

function u3.onStartCharging(p20) -- Line: 168
end;

function u3.onStopCharging(p21) -- Line: 170
end;

function u3.onLaunch(p22, p23) -- Line: 172
    return p23() and true or false;
end;

function u3.onStartReload(p24, p25) -- Line: 178
end;

function u3.isRelevantItem(p26, p27) -- Line: 180
    -- upvalues: ItemType (copy)
    return (p27.itemType == ItemType.FISHING_ROD or (p27.itemType == ItemType.FISHING_ROD_1 or p27.itemType == ItemType.FISHING_ROD_2)) and true or p27.itemType == ItemType.FISHING_ROD_3;
end;

KnitClient.CreateController(u3.new());

return nil;