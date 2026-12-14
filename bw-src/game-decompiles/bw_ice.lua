-- Decompiled with Potassium's decompiler.

local RuntimeLib = require(game:GetService("ReplicatedStorage"):WaitForChild("rbxts_include"):WaitForChild("RuntimeLib"));
local v1 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@easy-games", "game-core", "out");
local AudioManager = v1.AudioManager;
local UIUtil = v1.UIUtil;
local v2 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@easy-games", "knit", "src");
local KnitClient = v2.KnitClient;
local KnitClient2 = v2.KnitClient;
local v3 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "services");
local CollectionService = v3.CollectionService;
local Players = v3.Players;
local TweenService = v3.TweenService;
local KnitController = RuntimeLib.import(script, script.Parent.Parent.Parent.Parent.Parent, "lib", "knit", "knit-controller").KnitController;
local AnimationType = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "animation", "animation-type").AnimationType;
local GameAnimationUtil = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "animation", "animation-util").GameAnimationUtil;
local IceFishingUtil = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "games", "winter-event", "ice-fishing-fish").IceFishingUtil;
local MinigameType = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "minigame", "minigame-meta").MinigameType;
local default = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "remotes").default;
local GameSound = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "sound", "game-sound").GameSound;
local u4 = setmetatable({}, {
    __tostring = function() -- Line: 24, Name: __tostring
        return "IceFishingMinigameController";
    end,

    __index = KnitController
});
u4.__index = u4;

function u4.new(...) -- Line: 30
    -- upvalues: u4 (ref)
    local v5 = setmetatable({}, u4);

    return v5:constructor(...) or v5;
end;

function u4.constructor(p6) -- Line: 34
    -- upvalues: KnitController (copy)
    KnitController.constructor(p6);
    p6.Name = "IceFishingMinigameController";
end;

function u4.KnitStart(u7) -- Line: 38
    -- upvalues: KnitController (copy), default (copy), MinigameType (copy), TweenService (copy), CollectionService (copy), KnitClient2 (copy), IceFishingUtil (copy), GameAnimationUtil (copy), Players (copy), AnimationType (copy), KnitClient (copy), AudioManager (copy), GameSound (copy), UIUtil (copy)
    KnitController.KnitStart(u7);
    default.Client:WaitFor("MinigameStarted"):expect():Connect(function(p8) -- Line: 41
        -- upvalues: MinigameType (ref), u7 (copy)
        if p8.minigame.type == MinigameType.ICE_FISHING then
            u7:onMinigameStart();
        end;
    end);
    default.Client:WaitFor("MinigameEnded"):expect():Connect(function(p9) -- Line: 47
        -- upvalues: MinigameType (ref), u7 (copy)
        if p9.minigame.type == MinigameType.ICE_FISHING then
            u7:onMinigameEnded();
        end;
    end);
    default.Client:OnEvent("IceFishingFishSpotUpdate", function(u10) -- Line: 53
        -- upvalues: TweenService (ref)
        local TweenInfo_new_ret = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In);

        if u10.open then
            u10.spot.Transparency = 0;
            u10.spot.Color = u10.effectColor;
            TweenService:Create(u10.spot, TweenInfo_new_ret, {
                Size = Vector3.new(2.863, 11.65, 11.65)
            }):Play();

            if u10.showEffect then
                local Descendants = u10.spot:GetDescendants();

                local function v12(p11) -- Line: 65
                    -- upvalues: u10 (copy)
                    if p11:IsA("ParticleEmitter") then
                        p11.Enabled = true;
                        p11.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, u10.effectColor), ColorSequenceKeypoint.new(1, u10.effectColor) });
                    end;
                end;

                for i, v in Descendants do
                    v12(v, i - 1, Descendants);
                end;
            end;
        else
            TweenService:Create(u10.spot, TweenInfo_new_ret, {
                Size = Vector3.new(2.863, 0, 0)
            }):Play();

            local function _(p13) -- Line: 80
                if p13:IsA("ParticleEmitter") then
                    p13.Enabled = false;
                end;
            end;

            for i, descendant in u10.spot:GetDescendants() do
                local _ = i - 1;

                if descendant:IsA("ParticleEmitter") then
                    descendant.Enabled = false;
                end;
            end;

            task.delay(0.5, function() -- Line: 88
                -- upvalues: u10 (copy)
                u10.spot.Transparency = 1;
            end);
        end;
    end);
    CollectionService:GetInstanceAddedSignal("ice-fishing-spot"):Connect(function(u14) -- Line: 94
        -- upvalues: KnitClient2 (ref), u7 (copy), IceFishingUtil (ref), GameAnimationUtil (ref), Players (ref), AnimationType (ref), KnitClient (ref), AudioManager (ref), GameSound (ref), default (ref), UIUtil (ref)
        local v15 = KnitClient2.Controllers.ProximityPromptController:createProximityPrompt({
            Name = "IceFishingPrompt",
            HoldDuration = 0.01,
            RequiresLineOfSight = false,
            MaxActivationDistance = 10,
            ActionText = "Catch Fish",
            ClickablePrompt = false,
            Enabled = true,
            Parent = u14
        });
        v15:AddTag("FishingPrompt");
        v15.Triggered:Connect(function(u16) -- Line: 106
            -- upvalues: u7 (ref), u14 (copy), IceFishingUtil (ref), GameAnimationUtil (ref), Players (ref), AnimationType (ref), KnitClient (ref), AudioManager (ref), GameSound (ref), default (ref), UIUtil (ref)
            u7:disableFishingPrompts();
            local Attribute = u14:GetAttribute("FishType");
            local v17;

            if Attribute then
                v17 = IceFishingUtil.getFishMetadata(Attribute);
            else
                v17 = nil;
            end;

            local u18 = GameAnimationUtil:playAnimation(Players.LocalPlayer, AnimationType.FISHING_ROD_PULLING, {
                looped = true
            });
            local FishingMinigameController = KnitClient.Controllers.FishingMinigameController;
            local v19 = {
                id = "ice_fishing_fish",
                drops = {}
            };
            local v20;

            if v17 == nil then
                v20 = v17;
            else
                v20 = v17.rarity;
            end;

            v19.weight = (v20 == 0 or (v20 ~= v20 or not v20)) and 1 or v17.rarity / 100;

            if v17 ~= nil then
                v17 = v17.fishModel;
            end;

            v19.fishModel = v17 == nil and "fish_iron" or v17;
            FishingMinigameController:startMinigame(v19, function(p21) -- Line: 139
                -- upvalues: u18 (copy), GameAnimationUtil (ref), Players (ref), AnimationType (ref), AudioManager (ref), GameSound (ref), u16 (copy), default (ref), u14 (ref), u7 (ref)
                local v22 = u18;

                if v22 ~= nil then
                    v22:Stop();
                end;

                local v23;

                if p21.win then
                    v23 = AnimationType.FISHING_ROD_CATCH_SUCCESS;
                else
                    v23 = AnimationType.FISHING_ROD_CATCH_FAIL;
                end;

                GameAnimationUtil:playAnimation(Players.LocalPlayer, v23, {
                    looped = false
                });

                if p21.win then
                    local FISHERMAN_GAME_FISH_MOVE = GameSound.FISHERMAN_GAME_FISH_MOVE;
                    local v24 = {};
                    local v25;

                    if Players.LocalPlayer.Character == u16.Character then
                        v25 = nil;
                    else
                        v25 = u16.Character;

                        if v25 ~= nil then
                            v25 = v25:GetPivot().Position;
                        end;
                    end;

                    v24.position = v25;
                    v24.volumeMultiplier = 5;
                    AudioManager:playAudio(FISHERMAN_GAME_FISH_MOVE, v24);
                    default.Client:Get("IceFishingFishCaught"):SendToServer({
                        player = u16,
                        spot = u14
                    });
                end;

                u7:enableFishingPrompts();
            end, {
                interactionRangeLimit = 15,
                customUI = {
                    size = UDim2.fromScale(0.3, 0.3),
                    position = UIUtil:getActionBarPosition(),
                    anchorPoint = Vector2.new(0.5, 1)
                }
            });
        end);
        v15.Triggered:Connect(function(u26) -- Line: 181
            -- upvalues: AudioManager (ref), GameSound (ref), Players (ref)
            local FISHING_ROD_CAST = GameSound.FISHING_ROD_CAST;
            local v27 = {};
            local v28;

            if Players.LocalPlayer.Character == u26.Character then
                v28 = nil;
            else
                v28 = u26.Character;

                if v28 ~= nil then
                    v28 = v28:GetPivot().Position;
                end;
            end;

            v27.position = v28;
            v27.volumeMultiplier = 1.75;
            local AudioPlayer = AudioManager:playAudio(FISHING_ROD_CAST, v27):getAudioPlayer();

            if AudioPlayer ~= nil then
                AudioPlayer.Ended:Once(function() -- Line: 201
                    -- upvalues: AudioManager (ref), GameSound (ref), Players (ref), u26 (copy)
                    local FISHING_ROD_SPLASH = GameSound.FISHING_ROD_SPLASH;
                    local v29 = {};
                    local v30;

                    if Players.LocalPlayer.Character == u26.Character then
                        v30 = nil;
                    else
                        v30 = u26.Character;

                        if v30 ~= nil then
                            v30 = v30:GetPivot().Position;
                        end;
                    end;

                    v29.position = v30;
                    v29.volumeMultiplier = 2;
                    AudioManager:playAudio(FISHING_ROD_SPLASH, v29);
                end);
            end;
        end);
    end);
    CollectionService:GetInstanceRemovedSignal("ice-fishing-spot"):Connect(function(p31) -- Line: 224
        local function _(p32) -- Line: 226
            if p32:IsA("ProximityPrompt") then
                p32:Destroy();
            end;
        end;

        for i, descendant in p31:GetDescendants() do
            local _ = i - 1;

            if descendant:IsA("ProximityPrompt") then
                descendant:Destroy();
            end;
        end;
    end);
end;

function u4.disableFishingPrompts(p33) -- Line: 236
    -- upvalues: CollectionService (copy)
    local function _(p34) -- Line: 238
        if p34:IsA("ProximityPrompt") then
            p34.Enabled = false;
        end;
    end;

    for i, v in CollectionService:GetTagged("FishingPrompt") do
        local _ = i - 1;

        if v:IsA("ProximityPrompt") then
            v.Enabled = false;
        end;
    end;
end;

function u4.enableFishingPrompts(p35) -- Line: 247
    -- upvalues: CollectionService (copy)
    local function _(p36) -- Line: 249
        if p36:IsA("ProximityPrompt") then
            p36.Enabled = true;
        end;
    end;

    for i, v in CollectionService:GetTagged("FishingPrompt") do
        local _ = i - 1;

        if v:IsA("ProximityPrompt") then
            v.Enabled = true;
        end;
    end;
end;

function u4.onMinigameStart(p37) -- Line: 258
end;

function u4.onMinigameEnded(p38) -- Line: 260
end;

KnitClient.CreateController(u4.new());

return nil;