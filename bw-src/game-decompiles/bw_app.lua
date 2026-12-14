-- Decompiled with Potassium's decompiler.

local RuntimeLib = require(game:GetService("ReplicatedStorage"):WaitForChild("rbxts_include"):WaitForChild("RuntimeLib"));
local v1 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@easy-games", "game-core", "out");
local AudioCategory = v1.AudioCategory;
local AudioManager = v1.AudioManager;
local ColorUtil = v1.ColorUtil;
local DeviceUtil = v1.DeviceUtil;
local Empty = v1.Empty;
local ExpireList = v1.ExpireList;
local UIUtil = v1.UIUtil;
local KnitClient = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@easy-games", "knit", "src").KnitClient;
local u2 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "maid", "Maid");
local u3 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "roact", "src");
local v4 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "roact-hooks", "src");
local v5 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "services");
local ContextActionService = v5.ContextActionService;
local Players = v5.Players;
local RunService = v5.RunService;
local TweenService = v5.TweenService;
local ClientSyncEvents = RuntimeLib.import(script, script.Parent.Parent.Parent.Parent.Parent.Parent, "client-sync-events").ClientSyncEvents;
local u6 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "asphalt", "generated", "images");
local BedwarsKitSkinMeta = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "games", "bedwars", "kit-skin", "bedwars-kit-skin-meta").BedwarsKitSkinMeta;
local FishermanUtil = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "games", "bedwars", "kit", "kits", "fisherman", "fisherman-util").FishermanUtil;
local BedwarsImageId = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "image", "image-id").BedwarsImageId;
local GameSound = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "sound", "game-sound").GameSound;
local FishermanMinigameCountdown = RuntimeLib.import(script, script.Parent, "fisherman-minigame-countdown").FishermanMinigameCountdown;
local u7 = ExpireList.new(3);

return {
    FishermanMinigameApp = v4.new(u3)(function(u8, p9) -- Line: 30
        -- upvalues: KnitClient (copy), Players (copy), BedwarsKitSkinMeta (copy), AudioManager (copy), GameSound (copy), u2 (copy), ContextActionService (copy), AudioCategory (copy), FishermanUtil (copy), RuntimeLib (copy), RunService (copy), u7 (copy), DeviceUtil (copy), ClientSyncEvents (copy), TweenService (copy), u3 (copy), UIUtil (copy), Empty (copy), ColorUtil (copy), BedwarsImageId (copy), FishermanMinigameCountdown (copy), u6 (copy)
        local useState = p9.useState;
        local useEffect = p9.useEffect;
        local u10, u11 = useState(false);
        local u12, u13 = useState(false);
        local u14, u15 = useState(25);
        local u16 = nil;
        local u17 = nil;
        local u18 = nil;
        local u19 = nil;
        local u20 = nil;
        local u21 = nil;
        useEffect(function() -- Line: 37
            -- upvalues: KnitClient (ref), Players (ref), BedwarsKitSkinMeta (ref), AudioManager (ref), GameSound (ref), u2 (ref), ContextActionService (ref), AudioCategory (ref), u16 (ref), FishermanUtil (ref), RuntimeLib (ref), u17 (ref), RunService (ref), u7 (ref), u18 (ref), u19 (ref), u20 (ref), u21 (ref)
            local fisherman = BedwarsKitSkinMeta[KnitClient.Controllers.KitSkinController:getKitSkin(Players.LocalPlayer)].fisherman;
            local v22;

            if fisherman == nil then
                v22 = fisherman;
            else
                v22 = fisherman.mini_game_start_sound;
            end;

            if v22 == nil then
                v22 = GameSound.FISHERMAN_GAME_START;
            end;

            local u23 = AudioManager:playAudio(v22);
            local u24 = false;
            local u25 = u2.new();
            ContextActionService:BindActionAtPriority("fishing-click", function(p26, p27, p28) -- Line: 53
                -- upvalues: u25 (copy), u24 (ref), AudioManager (ref), fisherman (copy), GameSound (ref), AudioCategory (ref), u16 (ref), FishermanUtil (ref), RuntimeLib (ref), u17 (ref)
                if p27 == Enum.UserInputState.Begin then
                    u25:DoCleaning();
                    u24 = true;
                    u25:GiveTask(function() -- Line: 57
                        -- upvalues: u24 (ref)
                        u24 = false;
                    end);
                    local v29 = 0;
                    local v30 = fisherman;

                    if v30 ~= nil then
                        v30 = v30.minigame_pull_sound;
                    end;

                    if v30 == nil then
                        v30 = GameSound.FISHERMAN_GAME_PULLING_LOOP;
                    end;

                    local v31 = AudioManager:playAudio(v30, {
                        looped = true,
                        category = AudioCategory.UI
                    });

                    if v31 then
                        u25:GiveTask(v31);
                    end;

                    while u24 do
                        u16(FishermanUtil.startingMarkerIncrementSpeed - v29);
                        v29 = v29 + 0.01;
                        RuntimeLib.Promise.delay(0.05):await();
                    end;
                elseif p27 == Enum.UserInputState.End or p27 == Enum.UserInputState.Cancel then
                    u25:DoCleaning();
                    u17();
                end;
            end, false, Enum.ContextActionPriority.High.Value, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2, Enum.UserInputType.Touch);
            local u32 = nil;
            local u33 = 0;
            local u38 = RunService.Heartbeat:Connect(function(p34) -- Line: 90
                -- upvalues: u33 (ref), FishermanUtil (ref), u7 (ref), u18 (ref), u19 (ref), u32 (ref), AudioManager (ref), fisherman (copy), GameSound (ref), u20 (ref), u21 (ref)
                local v35 = math.round(u33 * 10) / 10;

                if v35 ~= 0 and (v35 % FishermanUtil.fishZoneMoveCooldown == 0 and not u7:has("moveFishZone")) then
                    u18();
                    u7:add("moveFishZone");
                end;

                if u19(p34) then
                    if not u32 then
                        local v36 = fisherman;

                        if v36 ~= nil then
                            v36 = v36.minigame_progress_sound;
                        end;

                        if v36 == nil then
                            v36 = GameSound.FISHERMAN_GAME_PROGRESS_INCREASE;
                        end;

                        u32 = AudioManager:playAudio(v36, {
                            looped = true
                        });
                    end;
                else
                    local v37 = u32;

                    if v37 ~= nil then
                        v37:Destroy();
                    end;

                    u32 = nil;
                end;

                if u20() then
                    u21();
                end;

                u33 = u33 + p34;
            end);

            if fisherman ~= nil then
                fisherman = fisherman.minigame_progress_sound;
            end;

            if fisherman == nil then
                fisherman = GameSound.FISHERMAN_GAME_LOOP;
            end;

            local u39 = AudioManager:playAudio(fisherman, {
                looped = true,
                category = AudioCategory.UI
            });

            return function() -- Line: 139
                -- upvalues: u23 (copy), u32 (ref), u39 (copy), u25 (copy), ContextActionService (ref), u38 (copy)
                local v40 = u23;

                if v40 ~= nil then
                    v40:Destroy();
                end;

                local v41 = u32;

                if v41 ~= nil then
                    v41:Destroy();
                end;

                local v42 = u39;

                if v42 ~= nil then
                    v42:Destroy();
                end;

                u25:DoCleaning();
                ContextActionService:UnbindAction("fishing-click");

                if u38 then
                    u38:Disconnect();
                end;
            end;
        end, {});
        useEffect(function() -- Line: 159
            -- upvalues: u10 (copy), u21 (ref), DeviceUtil (ref), KnitClient (ref)
            if not u10 then
                return nil;
            end;

            u21();

            if not DeviceUtil.isHoarceKat() then
                KnitClient.Controllers.FishingMinigameController:closeFishingMinigameApp();
            end;
        end, { u10 });

        u21 = function() -- Line: 168
            -- upvalues: u10 (copy), ClientSyncEvents (ref), u12 (copy), u14 (copy)
            if not u10 then
                return nil;
            end;

            ClientSyncEvents.FishermanMinigameEnd:fire(u10, u12, u14);
        end;

        local u43 = nil;

        u16 = function(p44) -- Line: 176
            -- upvalues: u43 (ref), u10 (copy), FishermanUtil (ref), TweenService (ref)
            local Value = u43:getValue();

            if u10 or not Value then
                return nil;
            end;

            TweenService:Create(Value, TweenInfo.new(math.max(p44, FishermanUtil.holdMinimumMarkerIncrementSpeed), Enum.EasingStyle.Linear), {
                Position = UDim2.new(math.min(Value.Position.X.Scale + FishermanUtil.markerIncrementAmount, 1 - Value.Size.X.Scale), 0, 0.5, 0)
            }):Play();
        end;

        u17 = function() -- Line: 188
            -- upvalues: u43 (ref), u10 (copy), FishermanUtil (ref), TweenService (ref)
            local Value = u43:getValue();

            if u10 or not Value then
                return nil;
            end;

            TweenService:Create(Value, TweenInfo.new(FishermanUtil.totalDecaySpeedSec * (Value.Position.X.Scale + Value.Size.X.Scale), Enum.EasingStyle.Linear), {
                Position = UDim2.new(0, 2, 0.5, 0)
            }):Play();
        end;

        local u45 = nil;

        u18 = function() -- Line: 202
            -- upvalues: u45 (ref), u10 (copy), AudioManager (ref), GameSound (ref), AudioCategory (ref), FishermanUtil (ref), TweenService (ref)
            local Value = u45:getValue();

            if u10 or not Value then
                return nil;
            end;

            AudioManager:playAudio(GameSound.FISHERMAN_GAME_FISH_MOVE, {
                category = AudioCategory.UI
            });
            local X = Value.Position.X;
            local MinMoveDistance = FishermanUtil.MinMoveDistance;
            local MaxMoveDistance = FishermanUtil.MaxMoveDistance;
            local v46 = { math.max(X.Scale - MaxMoveDistance, 0 + MinMoveDistance), (math.min(X.Scale + MaxMoveDistance, 1 - MinMoveDistance)) };
            local v47 = Random.new(os.time()):NextNumber(v46[1], v46[2]) + MinMoveDistance / 2;
            local v48 = FishermanUtil.fishZoneSpeedMultiplier * math.abs(Value.Position.X.Scale - v47);
            TweenService:Create(Value, TweenInfo.new(v48, Enum.EasingStyle.Linear), {
                Position = UDim2.new(v47, 0, 0.5, 0)
            }):Play();
        end;

        local u49 = nil;

        u19 = function(p50) -- Line: 225
            -- upvalues: u43 (ref), u10 (copy), u45 (ref), u49 (ref)
            local v51 = false;
            local Value = u43:getValue();

            if u10 or not Value then
                return nil;
            end;

            local Value2 = u45:getValue();

            if Value2.AbsolutePosition.X < Value.AbsolutePosition.X or Value2.AbsolutePosition.X + Value2.AbsoluteSize.X > Value.AbsolutePosition.X + Value.AbsoluteSize.X then
                u49(v51, p50);

                return v51;
            end;

            local v52 = true;
            u49(v52, p50);

            return v52;
        end;

        local u53 = nil;

        u49 = function(p54, p55) -- Line: 246
            -- upvalues: u53 (ref), FishermanUtil (ref), u8 (copy)
            local Value = u53:getValue();
            local v56 = 60 * p55;

            if p54 then
                Value.Size = UDim2.new(math.min(Value.Size.X.Scale + FishermanUtil.fillAmount * v56, 1), 0, 1, 0);

                return;
            end;

            local decaySpeedMultiplier = u8.decaySpeedMultiplier;
            Value.Size = UDim2.new(math.max(Value.Size.X.Scale - FishermanUtil.drainAmount * (decaySpeedMultiplier == nil and 1 or decaySpeedMultiplier) * v56, 0), 0, 1, 0);
        end;

        u20 = function() -- Line: 262
            -- upvalues: u53 (ref), u10 (copy), u13 (copy), u11 (copy)
            local Value = u53:getValue();

            if u10 or not Value then
                return nil;
            end;

            if Value.Size.X.Scale ~= 1 then
                return false;
            end;

            u13(true);
            u11(true);

            return true;
        end;

        local function v58(p57) -- Line: 276
            -- upvalues: u10 (copy), u15 (copy), u13 (copy), u11 (copy)
            if u10 then
                return nil;
            end;

            u15(p57);
            u13(false);
            u11(true);
        end;

        u43 = u3.createRef();
        u45 = u3.createRef();
        u53 = u3.createRef();
        local Color3_fromRGB_ret = Color3.fromRGB(0, 255, 56);
        local fishType = u8.fishType;

        if fishType == "fish_diamond" then
            Color3_fromRGB_ret = Color3.fromRGB(2, 247, 247);
        elseif fishType == "fish_gold" then
            Color3_fromRGB_ret = Color3.fromRGB(247, 181, 44);
        elseif fishType == "fish_iron" then
            Color3_fromRGB_ret = Color3.fromRGB(145, 140, 146);
        elseif fishType == "fish_special" then
            Color3_fromRGB_ret = Color3.fromRGB(220, 111, 127);
        elseif fishType == "shark" then
            Color3_fromRGB_ret = Color3.fromRGB(250, 0, 255);
        end;

        local v59 = {};
        local size = u8.size;

        if size == nil then
            size = DeviceUtil.isHoarceKat();
        end;

        local v60;

        if size then
            v60 = UDim2.fromScale(0.3, 0.3);
        else
            v60 = UDim2.fromScale(1, 1);
        end;

        v59.Size = v60;
        v59.SizeConstraint = "RelativeXX";
        local position = u8.position;

        if position == nil then
            position = DeviceUtil.isHoarceKat();
        end;

        local v61;

        if position then
            v61 = UIUtil:getActionBarPosition();
        else
            v61 = nil;
        end;

        v59.Position = v61;
        v59.AnchorPoint = u8.anchorPoint or Vector2.new(0.5, 0.5);
        local v62 = { u3.createElement("UIAspectRatioConstraint", {
                AspectRatio = 6.3
            }) };
        local v63 = #v62;
        local v64 = not u10;

        if v64 then
            local createFragment = u3.createFragment;
            local v65 = {};
            local v66 = u3.createElement("UIListLayout", {
                FillDirection = "Vertical",
                HorizontalAlignment = "Center",
                VerticalAlignment = "Center",
                SortOrder = "LayoutOrder",
                Padding = UDim.new(0.2, 0)
            });
            local createElement = u3.createElement;
            local v67 = {
                Size = UDim2.fromScale(1, 0.2)
            };
            local v68 = {};
            local createElement2 = u3.createElement;
            local v69 = {
                Size = UDim2.fromScale(0.6, 1)
            };
            local v70 = {
                Instructions = u3.createElement("TextLabel", {
                    AutomaticSize = "X",
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    TextScaled = true,
                    LayoutOrder = 1,
                    Size = UDim2.fromScale(0, 1),
                    TextColor3 = ColorUtil.WHITE,
                    FontFace = Font.fromName("Roboto", Enum.FontWeight.Bold),
                    Text = (DeviceUtil.isMobileControls() and "Tap" or "Click") .. " & Hold"
                }, { u3.createElement("UIStroke", {
                        Transparency = 0.2,
                        Thickness = 1,
                        Color = ColorUtil.BLACK
                    }) })
            };
            local createElement3 = u3.createElement;
            local v71 = {
                SizeConstraint = "RelativeYY",
                ScaleType = "Fit",
                BackgroundTransparency = 1,
                ZIndex = 4,
                Position = UDim2.fromScale(0, 0),
                AnchorPoint = Vector2.new(0, 1),
                Size = UDim2.fromScale(1, 0.8)
            };
            local v72;

            if DeviceUtil.isMobileControls() then
                v72 = BedwarsImageId.MOUSE;
            else
                v72 = BedwarsImageId.TOUCH;
            end;

            v71.Image = v72;
            v70[1] = createElement3("ImageLabel", v71);
            v68[1], v68[2] = createElement2(Empty, v69, v70), u3.createElement(Empty, {
    Size = UDim2.fromScale(0.4, 1.1),
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.fromScale(1, 0)
}, { u3.createElement(FishermanMinigameCountdown, {
        HandleRanOutOfTime = v58,
        GameOver = u10,
        Duration = u8.duration
    }) });
            v65[1], v65[2], v65[3] = v66, createElement(Empty, v67, v68), u3.createElement(Empty, {
    LayoutOrder = 2,
    Size = UDim2.fromScale(1, 0.6)
}, {
    u3.createElement("UIListLayout", {
        FillDirection = "Vertical",
        HorizontalAlignment = "Center",
        VerticalAlignment = "Center",
        Padding = UDim.new(0.3, 0)
    }),
    Minigame = u3.createElement("Frame", {
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 0.5)
    }, {
        u3.createElement("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(87, 154, 253)), ColorSequenceKeypoint.new(1, Color3.fromRGB(155, 195, 255)) }),
            Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.7) })
        }),
        u3.createElement("UICorner", {
            CornerRadius = UDim.new(0, 3)
        }),
        u3.createElement("UIStroke", {
            Thickness = 2,
            Transparency = 0.3,
            Color = ColorUtil.BLACK
        }),
        Marker = u3.createElement("Frame", {
            Size = UDim2.new(FishermanUtil.markerSize.X.Scale, -4, FishermanUtil.markerSize.Y.Scale, -4),
            Position = UDim2.new(0, 2, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = FishermanUtil.markerColor,
            [u3.Ref] = u43,
            ZIndex = 3
        }, { u3.createElement("UIStroke", {
                Thickness = 1,
                Transparency = 0.7,
                Color = Color3.fromRGB(0, 0, 0)
            }), u3.createElement("UICorner", {
                CornerRadius = UDim.new(0, 3)
            }) }),
        FishZone = u3.createElement(Empty, {
            Size = UDim2.new(FishermanUtil.fishZoneSize.X.Scale, -4, FishermanUtil.fishZoneSize.Y.Scale + 0.2, -4),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0, 0.5),
            [u3.Ref] = u45,
            ZIndex = 4
        }, {
            u3.createElement("ImageLabel", {
                SizeConstraint = "RelativeYY",
                Rotation = -20,
                ScaleType = "Fit",
                BackgroundTransparency = 1,
                ZIndex = 4,
                Position = UDim2.fromScale(0.5, -0.03),
                AnchorPoint = Vector2.new(0.5, 1),
                Size = UDim2.fromScale(1.5, 1),
                Image = u6.ui.common.diamond_icon
            }),
            FishZone = u3.createElement("Frame", {
                BorderSizePixel = 0,
                ZIndex = 4,
                Size = UDim2.new(1, 0, FishermanUtil.fishZoneSize.Y.Scale, -4),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Color3_fromRGB_ret
            }, { u3.createElement("UICorner", {
                    CornerRadius = UDim.new(0.5, 0)
                }), u3.createElement("UIStroke", {
                    Thickness = 1,
                    Color = ColorUtil.darken(Color3_fromRGB_ret, 0.7)
                }) })
        })
    }),
    ProgressBar = u3.createElement("Frame", {
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(0.65, 0.2),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    }, { u3.createElement("UIStroke", {
            Thickness = 1,
            Transparency = 0.3,
            Color = Color3.fromRGB(0, 0, 0)
        }), u3.createElement("Frame", {
            Size = UDim2.fromScale(0, 0),
            [u3.Ref] = u53,
            BackgroundColor3 = ColorUtil.WHITE,
            BorderSizePixel = 0
        }, { u3.createElement("UIGradient", {
                Rotation = 90,
                Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(47, 243, 86)), ColorSequenceKeypoint.new(1, FishermanUtil.markerColor) })
            }) }) })
});
            v64 = createFragment(v65);
        end;

        if v64 then
            v62[v63 + 1] = v64;
        end;

        return u3.createFragment({
            FishingMinigameApp = u3.createElement(Empty, v59, v62)
        });
    end)
};