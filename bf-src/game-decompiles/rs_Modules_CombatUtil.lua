-- Decompiled with Potassium's decompiler.

game:GetService("ReplicatedStorage");
local TweenService = game:GetService("TweenService");
local RunService = game:GetService("RunService");
local Players = game:GetService("Players");
require(game.ReplicatedStorage.Modules.AnimationUtil);
local WeaponData = require(game.ReplicatedStorage.Modules.WeaponData);
local Flags = require(game.ReplicatedStorage.Modules.Flags);
local Net = require(game.ReplicatedStorage.Modules.Net);
local GetBoundingBoxCustom = require(game.ReplicatedStorage.Modules.Part.GetBoundingBoxCustom);
local GetCornersOfPart = require(game.ReplicatedStorage.Modules.Part.GetCornersOfPart);
local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local workspace_Enemies = workspace.Enemies;
local workspace_Characters = workspace.Characters;
local WrapHighlight = require(game.ReplicatedStorage.Util.WrapHighlight);
local HighlightAdornee = require(game.ReplicatedStorage.Util.HighlightAdornee);
local u2 = RunService:IsServer();
local u3 = {};
local u4 = setmetatable({}, {
    __mode = "k"
});
local u5 = nil;
local u6 = nil;
task.defer(function() -- Line: 23
    -- upvalues: u5 (ref), u6 (ref), u3 (copy), Net (copy)
    u5 = require(game.ReplicatedStorage.Util);
    u6 = require(script.Particle);
    u3.RegisterHitEvent = Net:RemoteEvent("RegisterHit", true);
    u3.ReceivedHit = Net:RemoteEvent("ReceivedHit");
end);

function u1.GetPureWeaponName(p7, p8) -- Line: 30
    return string.lower(string.gsub(p8, "%s", ""));
end;

function u1.GetComboPaddingTime(p9) -- Line: 41
    return 0.3;
end;

function u1.GetDefaultAOEDelay(p10) -- Line: 46
    return 0.35;
end;

function u1.GetAttackCancelMultiplier(p11) -- Line: 53
    return 0.8;
end;

local IsTransformed = require(game.ReplicatedStorage.Util.IsTransformed);

function u1.HasRigEquipped(p12, p13) -- Line: 59
    -- upvalues: IsTransformed (copy)
    if p13:FindFirstChild("HumanoidRootPart") and p13.HumanoidRootPart:FindFirstChild("Buddha") then
        return false;
    end;

    if p13:FindFirstChild("DogHouseForm") then
        return false;
    end;

    return IsTransformed(p13, false, false);
end;

function u1.CanAttack(p14, p15, p16) -- Line: 79
    -- upvalues: u1 (copy)
    if (require(game.ReplicatedStorage.Global).tapCooldown or 0) > os.clock() then
        return;
    end;

    local v17;

    if p15 then
        v17 = p15:FindFirstChildWhichIsA("Humanoid");
    else
        v17 = p15;
    end;

    if not v17 or v17.Health <= 0 then
        return;
    end;

    local Stun = p15:FindFirstChild("Stun");
    local Busy = p15:FindFirstChild("Busy");

    if v17.Sit and (p16 == "Sword" or (p16 == "Melee" or p16 == "Gun")) then
        return;
    end;

    if Stun and Stun.Value > 0 or Busy and Busy.Value then
        return;
    end;

    if not u1:HasRigEquipped(p15) then
        return true;
    end;
end;

function u1.IsVulnerable(p18, p19) -- Line: 94
    -- upvalues: RunService (copy), Players (copy)
    if p19 then
        local v20;

        if p19 then
            v20 = p19:FindFirstChildWhichIsA("Humanoid");
        else
            v20 = p19;
        end;

        local v21 = v20.Health > 0;

        if RunService:IsServer() then
            local WrappedPlayer = require(game.ReplicatedStorage.Global).getWrappedPlayer(Players:GetPlayerFromCharacter(p19));

            if WrappedPlayer and WrappedPlayer:dodging() then
                return false;
            end;
        end;

        return v21;
    end;
end;

function u1.GetRigOfHitPart(p22, p23) -- Line: 110
    -- upvalues: workspace_Enemies (copy), workspace_Characters (copy)
    local v24 = p23:FindFirstAncestorWhichIsA("Tool");

    if v24 then
        return v24.Parent;
    end;

    for _, v in { workspace_Enemies, workspace_Characters } do
        for _, child in v:GetChildren() do
            if p23:IsDescendantOf(child) then
                return child;
            end;
        end;
    end;
end;

local u25 = {};
local u26 = false;
local u27 = nil;

for _, v in { "RightUpperArm", "RightLowerArm", "RightHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "UpperTorso", "LowerTorso", "Head", "ModelHitbox" } do
    u25[v] = true;
end;

function removeFromTableBackwards(p28, p29)
    while true do
        local table_find_ret = table.find(p28, p29);

        if table_find_ret then
            table.remove(p28, table_find_ret);
        end;

        if not table_find_ret then
            return;
        end;
    end;
end;

function u1.GetHitDetectionParams(p30) -- Line: 159
    -- upvalues: u26 (ref), u27 (ref)
    if u26 then
        return u27;
    end;

    u27 = OverlapParams.new();
    u26 = true;

    return u27;
end;

local u31 = {};

function u1.ToggleLoadMovesetAnims(p32, p33, p34, p35) -- Line: 177
    -- upvalues: u1 (copy), u31 (copy), u5 (ref)
    for i, v in p34.WeaponType == "Gun" and p34.Moveset or p34.Moveset.Basic do
        local v36;

        if p34.Moveset.Basic then
            v36 = u1:GetPureWeaponName(p34.Name) .. "-basic" .. i;
        else
            v36 = u1:GetPureWeaponName(p34.Name) .. "-" .. i;
        end;

        if p35 then
            if not u31[p33] then
                u31[p33] = {};
            end;

            local Looped = v.Looped;
            local v37 = u5.Anims:Get(p33.Parent, v.AnimationId);

            if v37 then
                v37._Object.Name = v36;

                if string.match(v36, "Idle") then
                    v37._Object.Looped = true;
                else
                    v37._Object.Looped = Looped;
                    v37._Object.Priority = Enum.AnimationPriority.Action;
                    v37._Object:SetAttribute("SpeedMult", v.SpeedMult);
                end;

                u31[p33][v36] = v37;
            end;
        elseif u31[p33] then
            local v38 = u31[p33][v36];

            if v38 then
                v38:Stop();

                if typeof(v38) == "Instance" then
                    v38:Destroy();
                else
                    v38.Animation:Destroy();
                end;
            end;

            u31[p33][v36] = nil;

            if not next(u31[p33]) then
                u31[p33] = nil;
            end;
        end;
    end;
end;

function u1.GetMovesetAnimCache(p39, p40) -- Line: 256
    -- upvalues: u31 (copy)
    return u31[p40];
end;

function u1.GetLoadedAnimsFor(p41, p42, p43) -- Line: 260
    -- upvalues: u1 (copy)
    local PureWeaponName = u1:GetPureWeaponName(p42);
    local v44 = {};
    local MovesetAnimCache = u1:GetMovesetAnimCache(p43);

    if MovesetAnimCache then
        for i, v in MovesetAnimCache do
            local string_match_ret, v45 = string.match(i, "(.+)-(.+)");

            if string_match_ret == PureWeaponName then
                v44[v45] = v;
            end;
        end;
    end;

    return v44;
end;

function u1.AttackStart(p46, p47, u48) -- Line: 279
    -- upvalues: u1 (copy), workspace_Enemies (copy), LocalPlayer (copy), u5 (ref)
    if not (p47 and p47.Parent) then
        return;
    end;

    local Humanoid = p47.Parent:FindFirstChild("Humanoid");
    local u49;

    if Humanoid then
        u49 = Humanoid.RootPart;
    else
        u49 = Humanoid;
    end;

    local u50;

    if u49 then
        u50 = u49.Parent;
    else
        u50 = u49;
    end;

    if not u50 then
        return;
    end;

    local Effect = require(game.ReplicatedStorage.Effect);
    local EquippedWeapon = u50:FindFirstChild("EquippedWeapon");
    local WeaponName = u1:GetWeaponName(EquippedWeapon or p47);
    local PureWeaponName = u1:GetPureWeaponName(WeaponName);
    local WeaponData2 = u1:GetWeaponData(WeaponName);
    local Moveset = WeaponData2.Moveset;
    local Basic = Moveset.Basic;
    local v51 = `Couldn't find the 'Basic' moveset for {WeaponName}`;
    assert(Basic, v51);
    local u52 = Moveset.Basic[u48];
    local v53 = WeaponData2.VFXDelay or u52.VFXDelay;
    local v54 = u50:IsDescendantOf(workspace_Enemies);

    if EquippedWeapon then
        for _, descendant in EquippedWeapon:GetDescendants() do
            if descendant:IsA("Trail") and PureWeaponName ~= "dragontalon" then
                descendant.Enabled = true;
            elseif descendant.Name == "HitEffect" and descendant:IsA("ParticleEmitter") then
                task.delay(v53 or 0.25, function() -- Line: 312
                    -- upvalues: descendant (copy)
                    descendant:Emit(descendant:GetAttribute("EmitCount") or 1);
                end);
            end;
        end;

        if v54 or LocalPlayer and u50 ~= LocalPlayer.Character then
            task.delay(0.75, function() -- Line: 320
                -- upvalues: EquippedWeapon (copy)
                for _, descendant in EquippedWeapon:GetDescendants() do
                    if descendant:IsA("Trail") then
                        descendant.Enabled = false;
                    end;
                end;
            end);
        end;
    end;

    if PureWeaponName == "superhuman" or PureWeaponName == "godhuman" then
        task.delay(0.25, function() -- Line: 331
            -- upvalues: Effect (copy), u50 (copy), PureWeaponName (copy)
            Effect.new("Chop.Punch"):play({
                Character = u50,
                God = PureWeaponName == "godhuman"
            });
        end);
    elseif PureWeaponName == "divineart" then
        task.defer(function() -- Line: 338
            -- upvalues: Effect (copy), u49 (copy), u48 (copy)
            Effect.new("Angel.M1"):play({
                hrp = u49,
                index = u48
            });
        end);
    elseif PureWeaponName == "flail" then
        task.delay(0.3, function() -- Line: 345
            -- upvalues: Effect (copy), u50 (copy)
            Effect.new("Chop.Punch"):play({
                God = true,
                Character = u50
            });
        end);
    elseif PureWeaponName == "dragontalon" then
        task.defer(function() -- Line: 352
            -- upvalues: Effect (copy), u49 (copy), u48 (copy)
            task.delay(0.25, function() -- Line: 353
                -- upvalues: Effect (ref), u49 (ref), u48 (ref)
                Effect.new("DragonTalon.M1"):play({
                    Root = u49,
                    Index = u48
                });
            end);
        end);
    elseif PureWeaponName == "sanguineart" then
        task.defer(function() -- Line: 361
            -- upvalues: Effect (copy), u49 (copy), u48 (copy)
            Effect.new("Ghoul.M1"):play({
                Root = u49,
                Combo = u48
            });
        end);
    elseif PureWeaponName == "sharkmankarate" then
        task.defer(function() -- Line: 368
            -- upvalues: Effect (copy), u50 (copy), Humanoid (copy), u48 (copy)
            Effect.new("Sharkman2.M1"):play({
                Character = u50,
                Humanoid = Humanoid,
                Combo = u48
            });
        end);
    elseif PureWeaponName == "fishmankarate" then
        task.defer(function() -- Line: 376
            -- upvalues: Effect (copy), u50 (copy), Humanoid (copy), u48 (copy)
            Effect.new("WaterKungfu.M1"):play({
                Character = u50,
                Humanoid = Humanoid,
                Combo = u48
            });
        end);
    elseif PureWeaponName == "anchor" then
        task.defer(function() -- Line: 384
            -- upvalues: EquippedWeapon (copy), u48 (copy), u5 (ref), u50 (copy), LocalPlayer (ref)
            local Animation = Instance.new("Animation");
            Animation.AnimationId = "rbxassetid://14798724768";
            local Animation2 = Instance.new("Animation");
            Animation2.AnimationId = "rbxassetid://14798726082";
            local Animation3 = Instance.new("Animation");
            Animation3.AnimationId = "rbxassetid://14798728487";
            local Animation4 = Instance.new("Animation");
            Animation4.AnimationId = "rbxassetid://14798729807";
            EquippedWeapon.Right.Anchor.AnimationController:LoadAnimation(({
                Animation,
                Animation2,
                Animation3,
                Animation4
            })[u48]):Play();
            task.delay(0.2, function() -- Line: 396
                -- upvalues: u5 (ref), u50 (ref)
                u5.Sound:Play("SwordSwing", u50.HumanoidRootPart);
            end);

            if u48 == 4 and u50 == LocalPlayer.Character then
                task.delay(0.2, function() -- Line: 402
                    -- upvalues: u5 (ref), u50 (ref)
                    u5.BodyMover.new(u50):Create("BodyVelocity", {
                        Duration = 0.15,
                        Velocity = u50.HumanoidRootPart.CFrame.lookVector * 100
                    });
                end);
            end;
        end);
    end;

    local PushDelay = u52.PushDelay;
    local PushForce = u52.PushForce;

    if PushDelay or PushForce then
        task.delay(PushDelay or 0.2, function() -- Line: 413
            -- upvalues: u5 (ref), u50 (copy), u49 (copy), PushForce (copy)
            u5.BodyMover.new(u50):Create("BodyVelocity", {
                Duration = 0.15,
                Velocity = u49.CFrame.LookVector * PushForce
            });
        end);
    end;

    task.delay(PushDelay or 0.2, function() -- Line: 419
        -- upvalues: u5 (ref), WeaponData2 (copy), u49 (copy)
        u5.Sound:Play(WeaponData2.SwingSound or "SwordSwing", u49);
    end);
    local AOEDelay = u52.AOEDelay;
    local AOEDistanceFromCharacter = u52.AOEDistanceFromCharacter;

    if (AOEDelay or AOEDistanceFromCharacter) and not u52.CustomAOEVFX then
        task.delay(AOEDelay or u1:GetDefaultAOEDelay(), function() -- Line: 426
            -- upvalues: u5 (ref), u49 (copy), AOEDistanceFromCharacter (copy), workspace_Enemies (ref), u52 (copy), Effect (copy), u50 (copy)
            local v55, v56 = u5.Ray(u49.CFrame * Vector3.new(0, 0, -(AOEDistanceFromCharacter or 7.5)), Vector3.new(0, -4, 0), { workspace.Characters, workspace_Enemies });

            if v55 and not u52.CustomAOEEffect then
                Effect.new("Rubber.Transformed.Axe"):play({
                    PreviousPosition = nil,
                    Character = u50,
                    Position = v56
                });
            end;
        end);
    end;
end;

function u1.CanCharacterMeleeAoe(p57, p58) -- Line: 439
    if p58 then
        p58 = p58:FindFirstChild("HumanoidRootPart");
    end;

    if p58 then
        p58 = p58:FindFirstChild("Buddha");
    end;

    return p58 and 10 or 1;
end;

local coroutine_create_ret = coroutine.create(function() -- Line: 454
    -- upvalues: u3 (copy)
    local success, result = pcall(function() -- Line: 455
        -- upvalues: u3 (ref)
        repeat
            task.wait();
        until u3.RegisterHitEvent;

        local v59 = tostring(game.Players.LocalPlayer.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15);
        u3.RegisterHitEvent:FireServer(v59);

        while true do
            local coroutine_yield_ret, v60 = coroutine.yield();
            u3.RegisterHitEvent:FireServer(coroutine_yield_ret, v60, nil, v59);
        end;
    end);

    if not success then
        warn(result);
    end;
end);

if not u2 then
    require(game.ReplicatedStorage.Global).checkHits = function() -- Line: 472
    end;

    require(game.ReplicatedStorage.Global).SendHitsToServer = function(...) -- Line: 475
        -- upvalues: coroutine_create_ret (copy)
        require(game.ReplicatedStorage.Global).checkHits(...);
        coroutine.resume(coroutine_create_ret, ...);
    end;

    coroutine.resume(coroutine_create_ret);
end;

local u61 = {};

local function registerHit(p62, p63, p64, p65, p66) -- Line: 483
    -- upvalues: u2 (copy), u61 (copy), Flags (copy), coroutine_create_ret (copy), u3 (copy), u1 (copy)
    if u2 then
        require(game.ServerScriptService.Services.CombatService):RegisterHit(p62, p64);

        return;
    end;

    if p66 then
        for _, v in pairs(p66) do
            table.insert(u61, v);
        end;

        table.insert(u61, { p63, p64 });
    end;

    if p62 == true then
        if #u61 > 0 then
            if Flags.COMBAT_REMOTE_THREAD then
                coroutine.resume(coroutine_create_ret, table.remove(u61, 1)[2], u61);
            else
                u3.RegisterHitEvent:FireServer(table.remove(u61, 1)[2], u61);
            end;
        end;

        table.clear(u61);
    end;

    if p62 ~= true then
        u1:ApplyDamageHighlight(p63, p62, p65.Name, p65.WeaponType, p64);
    end;
end;

function u1.GetAttackAngle(p67, p68, p69) -- Line: 516
    local v70 = p68.HumanoidRootPart.CFrame.LookVector:Dot((p69.HumanoidRootPart.Position - p68.HumanoidRootPart.Position).unit);

    return math.acos(v70);
end;

function u1.RunHitDetection(p71, p72, p73, p74) -- Line: 522
    -- upvalues: Players (copy), u1 (copy), workspace_Enemies (copy), workspace_Characters (copy), u27 (ref), RunService (copy), u3 (copy), u4 (copy), u25 (copy), registerHit (copy), Flags (copy), GetBoundingBoxCustom (copy), GetCornersOfPart (copy), u2 (copy)
    local Parent = p72.Parent;
    local PlayerFromCharacter = Players:GetPlayerFromCharacter(Parent);
    local HumanoidRootPart = Parent.HumanoidRootPart;
    local UpperTorso = Parent.UpperTorso;
    local RightFoot = Parent.RightFoot;
    local Humanoid = Parent.Humanoid;
    local v75 = Parent:FindFirstChild("EquippedWeapon") or u1:GetEquippedWeaponTool(Parent);
    local WeaponName = u1:GetWeaponName(v75);
    local WeaponData2 = u1:GetWeaponData(WeaponName);
    local v76 = WeaponData2.WeaponType == "Melee";
    local u77 = v75:IsDescendantOf(workspace_Enemies) and not Parent:FindFirstChild("Summoner");
    local Summoner = Parent:FindFirstChild("Summoner");
    local Basic = WeaponData2.Moveset.Basic;
    local v78 = `Couldn't find the 'Basic' moveset for {WeaponName}`;
    assert(Basic, v78);

    if Basic[p73].AOEDelay ~= nil then
        return;
    end;

    local v79 = {};

    if v76 then
        for _, child in Parent:GetChildren() do
            if child:HasTag("WeaponHitbox") or child:HasTag("Blade") then
                table.insert(v79, child);
            end;
        end;
    end;

    for _, descendant in v75:GetDescendants() do
        if descendant:HasTag("WeaponHitbox") or descendant:HasTag("Blade") then
            table.insert(v79, descendant);
        end;
    end;

    if PlayerFromCharacter then
        local Tagged = game.CollectionService:GetTagged("M1HitRegistry");
        table.insert(Tagged, workspace_Characters);
        table.insert(Tagged, workspace_Enemies);
        u27.IncludeInstances = Tagged;
    else
        u27.IncludeInstances = { workspace_Characters, workspace_Enemies };
    end;

    local u80 = {};
    local u81 = {};
    local u82 = {};
    local u83 = u1:CanCharacterMeleeAoe(Parent);

    local function tryToRegisterHit(p84) -- Line: 579
        -- upvalues: u1 (ref), RunService (ref), u82 (copy), u3 (ref), u4 (ref), u25 (ref), Parent (copy), PlayerFromCharacter (copy), WeaponData2 (copy), HumanoidRootPart (copy), u77 (copy), u81 (copy), u83 (copy), u80 (copy), registerHit (ref)
        local v85 = nil;
        local v86 = nil;

        for _, v in p84 do
            local RigOfHitPart = u1:GetRigOfHitPart(v);

            if RigOfHitPart then
                if u25[v.Name] then
                    local Summoner2 = RigOfHitPart:FindFirstChild("Summoner");
                    local Summoner3 = Parent:FindFirstChild("Summoner");

                    if not (Summoner3 and RigOfHitPart == Summoner3.Value.Character or PlayerFromCharacter and (Summoner2 and Summoner2.Value == PlayerFromCharacter)) then
                        if WeaponData2.ValidateFrontHits then
                            local _ = HumanoidRootPart.CFrame.Position;
                            local _ = RigOfHitPart.PrimaryPart.CFrame.Position;

                            if u1:GetAttackAngle(Parent, RigOfHitPart) <= 1.3 then
                                if not (u77 and (RigOfHitPart:IsDescendantOf(workspace.Enemies) and not (Summoner3 or Summoner2)) or (RigOfHitPart == Parent or not u1:IsVulnerable(RigOfHitPart))) then
                                    if v85 then
                                        if u83 > #u81 and (v.Parent ~= v85 and not table.find(u81, v.Parent)) then
                                            table.insert(u80, { RigOfHitPart, v });
                                            table.insert(u81, RigOfHitPart);
                                        end;
                                    else
                                        table.insert(u81, RigOfHitPart);
                                        v86 = v;
                                        v85 = RigOfHitPart;
                                    end;
                                end;
                            end;
                        elseif not (u77 and (RigOfHitPart:IsDescendantOf(workspace.Enemies) and not (Summoner3 or Summoner2)) or (RigOfHitPart == Parent or not u1:IsVulnerable(RigOfHitPart))) then
                            if v85 then
                                if u83 > #u81 and (v.Parent ~= v85 and not table.find(u81, v.Parent)) then
                                    table.insert(u80, { RigOfHitPart, v });
                                    table.insert(u81, RigOfHitPart);
                                end;
                            else
                                table.insert(u81, RigOfHitPart);
                                v86 = v;
                                v85 = RigOfHitPart;
                            end;
                        end;
                    end;
                end;
            elseif v:HasTag("M1HitRegistry") and RunService:IsClient() then
                if not u82[v] then
                    u82[v] = true;
                    u3.RegisterHitEvent:FireServer(v);
                end;
            elseif not u4[v] then
                u4[v] = true;
                warn("No rig found for hit part:", v);
            end;
        end;

        if v85 then
            registerHit(Parent, v85, v86, WeaponData2, u80);
        end;

        return v85, v86;
    end;

    local u87 = nil;
    local u88;

    if Flags.NEW_COMBAT_SYSTEM_VISUALIZE_HITBOXES then
        u88 = Instance.new("Part");
        u88.Name = "BroadphaseHitboxPart";
        u88.BrickColor = BrickColor.new("Bright red");
        u88.Transparency = 0.8;
        u88.CanCollide = false;
        u88.CanTouch = false;
        u88.CanQuery = false;
        u88.Anchored = true;
        u88.Parent = workspace;
    else
        u88 = nil;
    end;

    local Buddha2 = Parent.HumanoidRootPart:FindFirstChild("Buddha2");
    local v89 = (Buddha2 or Parent.HumanoidRootPart:FindFirstChild("Buddha")) and true or false;
    local v90 = HumanoidRootPart.Size.Y * 0.5 + Humanoid.HipHeight + 0.5;
    local Length = p74._Object.Length;
    local v91 = 0;
    local v92 = nil;
    local v93 = {};

    while v91 < Length and (p74._Object.IsPlaying and not v92) do
        v91 = v91 + task.wait();

        if v75 and not v75:IsDescendantOf(workspace) then
            break;
        end;

        if v91 >= 0.13 then
            local CFrame2 = HumanoidRootPart.CFrame;
            local Position = CFrame2.Position;
            local v94 = CFrame2 * Vector3.new(UpperTorso.Size.X, 0, 0);
            local math_clamp_ret = math.clamp(v91 / Length, 0, 1);
            local _ = math_clamp_ret * v90;
            local v95 = RightFoot.Position - Vector3.new(0, RightFoot.Size.Y * 0.5, 0);
            local v96 = v94:Lerp(Vector3.new(Position.X, v95.Y, Position.Z), math_clamp_ret);
            local v97, v98 = GetBoundingBoxCustom(v79);
            local v99 = GetCornersOfPart({
                CFrame = v97,
                Size = v98
            });
            local v100 = { v94, v96, unpack(v99) };

            for i = #v93, #v93 + 1 - 30, -1 do
                local v101 = v93[i];
                local v102;

                if v101 then
                    v102 = i;

                    for _, v in v101 do
                        table.insert(v100, CFrame2 * v);
                    end;
                else
                    v102 = i;
                end;
            end;

            local v103 = {};

            for _, v in v99 do
                table.insert(v103, CFrame2:ToObjectSpace(v));
            end;

            table.insert(v93, v103);
            local v104, v105 = GetBoundingBoxCustom(v100);
            local v106 = v104 * (CFrame2 - Position);
            local v107 = HumanoidRootPart:GetAttribute("CharacterSizeScaleNumber") or 1;
            local v108 = v105 * (1 / math.clamp(v107, 1, 999));
            local v109;

            if u77 then
                v109 = not Summoner;
            else
                v109 = u77;
            end;

            if v109 then
                v108 = v108 * 0.5;
            end;

            local v110 = HumanoidRootPart.Size * (HumanoidRootPart:GetAttribute("HrpSizeScale") or 1);

            if v89 then
                if v76 then
                    v108 = Vector3.new(10.625, 7.5, 10) * v110.Y / 2;
                    local HitboxMagnitude = WeaponData2.HitboxMagnitude;

                    if HitboxMagnitude then
                        v108 = v108 * (1 + (HitboxMagnitude - 2) * 0.1);
                    end;

                    if Buddha2 then
                        v108 = v108 * Vector3.new(1, 1, 0.875);
                    end;

                    v106 = HumanoidRootPart.CFrame * CFrame.new(0, -v108.Y * 0.125, -v108.Z / 3.25);
                else
                    local X = v108.X;
                    local math_max_ret = math.max(v110.Y * 4, v108.Y);
                    v108 = Vector3.new(X, math_max_ret, v108.Z);
                end;
            end;

            if u88 then
                u88.CFrame = v106;
                u88.Size = v108;
            end;

            local PartBoundsInBox = workspace:GetPartBoundsInBox(v106, v108, u27);

            if v89 and v76 == false then
                local v111 = Vector3.new(10.625, 7.5, 10) * v110.Y / 2;
                local HitboxMagnitude = WeaponData2.HitboxMagnitude;

                if HitboxMagnitude then
                    v111 = v111 * (1 + (HitboxMagnitude - 2) * 0.1);
                end;

                if Buddha2 then
                    v111 = v111 * Vector3.new(1, 1, 0.875);
                end;

                local v112 = HumanoidRootPart.CFrame * CFrame.new(0, -v111.Y * 0.125, -v111.Z / 3.25);

                if Flags.NEW_COMBAT_SYSTEM_VISUALIZE_HITBOXES and not u87 then
                    u87 = Instance.new("Part");
                    u87.Name = "BroadphaseHitboxPart";
                    u87.BrickColor = BrickColor.new("Bright red");
                    u87.Transparency = 0.8;
                    u87.CanCollide = false;
                    u87.CanTouch = false;
                    u87.CanQuery = false;
                    u87.Anchored = true;
                    u87.CFrame = v112;
                    u87.Size = v111;
                    u87.Parent = workspace;
                end;

                if u87 then
                    u87.CFrame = v112;
                    u87.Size = v111;
                end;

                for _, v in pairs(workspace:GetPartBoundsInBox(v112, v111, u27)) do
                    table.insert(PartBoundsInBox, v);
                end;
            end;

            local v113;
            v92, v113 = tryToRegisterHit(PartBoundsInBox);

            if v92 then
                local PlayerFromCharacter2 = Players:GetPlayerFromCharacter(v92);

                if u2 and PlayerFromCharacter2 then
                    local Position2 = v113.Position;

                    for _, v in Players:GetPlayers() do
                        local Character = v.Character;

                        if v ~= PlayerFromCharacter and (Character and (Character:GetPivot().Position - Position2).Magnitude <= 300) then
                            u3.ReceivedHit:FireClient(PlayerFromCharacter2, v92, Character, WeaponData2.Name, WeaponData2.WeaponType, v113);
                        end;
                    end;
                end;
            end;

            if not v89 or v76 == false then
                for _, v in v79 do
                    local Size = v.Size;
                    local v114;

                    if v109 then
                        v114 = Size * 0.5;
                    else
                        local HitboxMagnitude = WeaponData2.HitboxMagnitude;

                        if HitboxMagnitude then
                            Size = Size + Vector3.new(1, 1, 1) * HitboxMagnitude;
                        end;

                        if v76 then
                            Size = Size + Vector3.new(2, 2, 2);
                        end;

                        if Parent.HumanoidRootPart:FindFirstChild("Buddha2") then
                            Size = Size * 1.5;
                        elseif Parent.HumanoidRootPart:FindFirstChild("Buddha") then
                            Size = Size * 1.2;
                        end;

                        local math_max_ret = math.max(3, Size.X);
                        local math_max_ret2 = math.max(3, Size.Y);
                        local math_max_ret3 = math.max(3, Size.Z);
                        v114 = Vector3.new(math_max_ret, math_max_ret2, math_max_ret3);
                    end;

                    if Flags.NEW_COMBAT_SYSTEM_VISUALIZE_HITBOXES then
                        local Part = Instance.new("Part");
                        Part.BrickColor = BrickColor.new("Bright red");
                        Part.Transparency = 0.5;
                        Part.CanCollide = false;
                        Part.CanTouch = false;
                        Part.CanQuery = false;
                        Part.Anchored = true;
                        Part.CFrame = v.CFrame;
                        Part.Size = v114;
                        Part.Parent = workspace;
                        task.delay(0, function() -- Line: 865
                            -- upvalues: Part (copy)
                            Part:Destroy();
                        end);
                    end;

                    local v115;
                    v92, v115 = tryToRegisterHit((workspace:GetPartBoundsInBox(v.CFrame, v114, u27)));

                    if v92 then
                        local PlayerFromCharacter2 = Players:GetPlayerFromCharacter(v92);

                        if u2 and PlayerFromCharacter2 then
                            local Position2 = v115.Position;

                            for _, v2 in Players:GetPlayers() do
                                local Character = v2.Character;

                                if v2 ~= PlayerFromCharacter and (Character and (Character:GetPivot().Position - Position2).Magnitude <= 300) then
                                    u3.ReceivedHit:FireClient(PlayerFromCharacter2, v92, Character, WeaponData2.Name, WeaponData2.WeaponType, v115);
                                end;
                            end;
                        end;

                        break;
                    end;
                end;
            end;
        end;
    end;

    if PlayerFromCharacter == game.Players.LocalPlayer then
        registerHit(true);
    end;

    if Flags.NEW_COMBAT_SYSTEM_VISUALIZE_HITBOXES then
        task.delay(0.1, function() -- Line: 900
            -- upvalues: u88 (ref)
            u88:Destroy();
        end);

        if u87 then
            task.delay(0.1, function() -- Line: 904
                -- upvalues: u87 (ref)
                u87:Destroy();
            end);
        end;
    end;
end;

local function toCamelCase(p116) -- Line: 916
    return string.lower(p116:sub(1, 1)) .. p116:sub(2, #p116);
end;

local function toPascalCase(p117) -- Line: 920
    return string.upper(p117:sub(1, 1)) .. p117:sub(2, #p117);
end;

local function removeSpaces(p118) -- Line: 924
    return string.gsub(p118, "%s", "");
end;

function u1.GetWeaponData(p119, p120) -- Line: 928
    -- upvalues: u1 (copy), WeaponData (copy)
    for _, v in {
        p120,
        u1:GetPureWeaponName(p120),
        string.gsub(p120, "%s", ""),
        string.lower(p120),
        string.lower(p120:sub(1, 1)) .. p120:sub(2, #p120),
        string.upper(p120:sub(1, 1)) .. p120:sub(2, #p120)
    } do
        local v121 = WeaponData[v];

        if v121 then
            return v121;
        end;
    end;
end;

function u1.GetWeaponName(p122: table, p123: userdata) -- Line: 946
    return p123:GetAttribute("WeaponName") or p123.Name;
end;

function u1.GetWeaponModel(p124, p125, p126) -- Line: 950
    -- upvalues: u1 (copy)
    local PureWeaponName = u1:GetPureWeaponName(p126);

    for _, child in p125:GetChildren() do
        if u1:GetPureWeaponName(child.Name) == PureWeaponName then
            return child;
        end;
    end;
end;

function u1.GetEquippedWeaponTool(p127, p128) -- Line: 959
    for _, child in p128:GetChildren() do
        if child:IsA("Tool") and (child:HasTag("MeleeTool") or child:HasTag("GunTool")) then
            return child;
        end;
    end;
end;

function u1.CreateShootAngles(p129, p130) -- Line: 967
    if p130.NoSpread then
        return {
            {
                Angle = CFrame.Angles(0, 0, 0)
            }
        };
    end;

    local u131 = {};
    local Random_new_ret = Random.new(p130.Seed);
    local v132 = p130.BulletSpreadCount or 7;
    local u133 = p130.BulletSpreadDegree or 12;

    local function addAngle() -- Line: 978
        -- upvalues: Random_new_ret (copy), u133 (copy), u131 (copy)
        local v134 = Random_new_ret:NextNumber(-u133 / 2, u133 / 2);
        local math_rad_ret = math.rad(v134);
        local v135 = Random_new_ret:NextNumber(-u133 / 2, u133 / 2);
        local math_rad_ret2 = math.rad(v135);
        local v136 = Random_new_ret:NextNumber(-u133 / 2, u133 / 2);
        local math_rad_ret3 = math.rad(v136);
        local v137 = {
            Angle = CFrame.Angles(math_rad_ret, math_rad_ret2, math_rad_ret3)
        };
        table.insert(u131, v137);
    end;

    if p130.BulletSpreadCount == 1 then
        addAngle();

        return u131;
    end;

    local v138 = {
        Angle = CFrame.Angles(0, 0, 0)
    };
    table.insert(u131, v138);

    for i = 1, v132 - 1 do
        addAngle();
        local _ = i;
    end;

    return u131;
end;

function u1.GetToolOfWeaponType(p139, p140, p141) -- Line: 1001
    -- upvalues: Players (copy)
    local PlayerFromCharacter = Players:GetPlayerFromCharacter(p140);

    if PlayerFromCharacter then
        for _, child in PlayerFromCharacter.Backpack:GetChildren() do
            if child:IsA("Tool") and child:GetAttribute("WeaponType") == p141 then
                return child;
            end;
        end;
    end;

    local v142 = p140:FindFirstChildWhichIsA("Tool");

    if v142 and v142:GetAttribute("WeaponType") == p141 then
        return v142;
    end;
end;

function u1.PlayMeleeHitParticles(p143, u144, u145, u146) -- Line: 1018
    -- upvalues: u1 (copy), u6 (ref)
    task.defer(function() -- Line: 1019
        -- upvalues: u145 (copy), u144 (copy), u1 (ref), u146 (copy), u6 (ref)
        local v147 = u145 and u145.Position or u144:GetPivot().Position;
        local WeaponData2 = u1:GetWeaponData(u146);
        u6.play("Hit", v147, WeaponData2);
    end);
end;

function u1.ApplyDamageHighlight(p148, p149, p150, p151, p152, p153, p154) -- Line: 1027
    -- upvalues: u1 (copy), Players (copy), workspace_Enemies (copy), TweenService (copy), WrapHighlight (copy), HighlightAdornee (copy)
    if u1:HasRigEquipped(p149) then
        return;
    end;

    local PlayerFromCharacter = Players:GetPlayerFromCharacter(p149);
    local PlayerFromCharacter2 = Players:GetPlayerFromCharacter(p150);

    if not (PlayerFromCharacter or PlayerFromCharacter2) then
        return;
    end;

    if PlayerFromCharacter and (PlayerFromCharacter2 and require(game.ReplicatedStorage.Global).InSafeZone) then
        return;
    end;

    if PlayerFromCharacter then
        if PlayerFromCharacter:GetAttribute("PvpDisabled") then
            return;
        end;

        if PlayerFromCharacter:GetAttribute("KenActive") then
            local v155 = PlayerFromCharacter:GetAttribute("KenDodgesLeft") or 0;
            local v156 = PlayerFromCharacter:GetAttribute("LastKenDodge") or 0;
            local v157 = tick() - v156 <= 0.4;

            if v155 > 0 or v157 then
                return;
            end;
        end;
    end;

    local v158;

    if p150 and p150:IsDescendantOf(workspace_Enemies) then
        v158 = p150;
    else
        v158 = nil;
    end;

    local v159;

    if p149 and p149:IsDescendantOf(workspace_Enemies) then
        v159 = p149;
    else
        v159 = nil;
    end;

    local v160 = v158 and v158:GetAttribute("Level");

    if not v160 then
        if v159 then
            v160 = v159:GetAttribute("Level");
        else
            v160 = v159;
        end;
    end;

    local v161 = v158 and v158:GetAttribute("IsBoss");

    if not v161 then
        if v159 then
            v161 = v159:GetAttribute("IsBoss");
        else
            v161 = v159;
        end;
    end;

    local v162;

    if PlayerFromCharacter2 then
        v162 = PlayerFromCharacter2:FindFirstChild("Data");
    else
        v162 = PlayerFromCharacter2;
    end;

    local v163;

    if PlayerFromCharacter then
        v163 = PlayerFromCharacter:FindFirstChild("Data");
    else
        v163 = PlayerFromCharacter;
    end;

    local v164 = v163 and v163.Level.Value or v159 and v160;
    local v165 = math.floor(((v162 and v162.Level.Value or (v158 and v160 and v160 or 1)) / 175) ^ 1.5) * 2;
    local v166 = nil;

    if PlayerFromCharacter2 then
        local ToolOfWeaponType = u1:GetToolOfWeaponType(p150, "Melee");

        if ToolOfWeaponType then
            v166 = ToolOfWeaponType:GetAttribute("WeaponName");
        end;
    elseif v158 then
        v166 = v158:GetAttribute("WeaponName");
    end;

    local ToolOfWeaponType = u1:GetToolOfWeaponType(p149, "Demon Fruit");

    if p152 == "Melee" or (p152 == "Sword" or p152 == "Gun") then
        if ToolOfWeaponType and (ToolOfWeaponType.Name == "Rubber-Rubber" and (p152 == "Melee" and (v162 and v166 == "Electro"))) then
            return;
        end;

        if ToolOfWeaponType and (ToolOfWeaponType.Name == "Blade-Blade" and p152 == "Sword") and not ((not v158 or v161) and v158) then
            if not ((not v158 or v160 > v164 - v165) and v158) then
                return;
            end;
        elseif ToolOfWeaponType and (ToolOfWeaponType.Name == "Rubber-Rubber" and p152 == "Gun") and not ((not v158 or v161) and v158) then
            if not ((not v158 or v160 > v164 - v165) and v158) then
                return;
            end;
        elseif ToolOfWeaponType and (ToolOfWeaponType:FindFirstChild("Logia") and not p150:GetAttribute("BusoEnabled")) then
            if not ((not v158 or v160 > v164 - v165) and v158) then
                return;
            end;
        elseif ToolOfWeaponType and (ToolOfWeaponType:FindFirstChild("LogiaDough") and (PlayerFromCharacter and (PlayerFromCharacter:GetAttribute("KenActive") and not p150:GetAttribute("BusoEnabled")))) and not ((not v158 or v160 > v164 - v165) and v158) then
            return;
        end;
    end;

    if PlayerFromCharacter or (p149:GetAttribute("FruitType") ~= "Logia" or p150:GetAttribute("BusoEnabled")) then
        if p152 ~= "Gun" then
            u1:PlayMeleeHitParticles(p149, p153, p151);
        end;

        local u167 = p149:FindFirstChildOfClass("Highlight");

        if u167 then
            if u167:GetAttribute("__FillColor") then
                local Color3_fromRGB_ret = Color3.fromRGB(138, 0, 0);
                TweenService:Create(u167, TweenInfo.new(0.2), {
                    FillColor = Color3_fromRGB_ret
                }):Play();
                task.delay(0.2, function() -- Line: 1124
                    -- upvalues: TweenService (ref), u167 (copy)
                    TweenService:Create(u167, TweenInfo.new(0.2), {
                        FillColor = u167:GetAttribute("__FillColor")
                    }):Play();
                end);
            end;

            return true;
        end;

        local u168 = WrapHighlight(script.DamageHighlight):Clone();
        u168.Adornee = HighlightAdornee(p149);
        u168.Parent = p149;
        TweenService:Create(u168, TweenInfo.new(0.2), {
            FillTransparency = 0.5
        }):Play();
        task.delay(0.2, function() -- Line: 1138
            -- upvalues: TweenService (ref), u168 (copy)
            TweenService:Create(u168, TweenInfo.new(0.2), {
                FillTransparency = 1
            }):Play();
            task.wait(0.2);
            u168:Destroy();
        end);

        return true;
    end;
end;

function u1.IsGunReloading(p169, p170) -- Line: 1147
    -- upvalues: u2 (copy)
    if u2 then
        return not p170.Enabled or (p170:GetAttribute("IsReloading") or p170:GetAttribute("UnequipAutoReloading"));
    end;

    return not p170.Enabled or (p170:GetAttribute("IsReloading_Client") or p170:GetAttribute("UnequipAutoReloading"));
end;

local RaycastParams_new_ret = RaycastParams.new();
RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Exclude;
RaycastParams_new_ret.FilterDescendantsInstances = { workspace._WorldOrigin, workspace.Characters, workspace_Enemies };
local RaycastParams_new_ret2 = RaycastParams.new();
RaycastParams_new_ret2.FilterType = Enum.RaycastFilterType.Exclude;

function u1.GetTargetPosition(p171, p172, p173, p174, p175) -- Line: 1163
    -- upvalues: RaycastParams_new_ret2 (copy), RaycastParams_new_ret (copy)
    debug.profilebegin("GetTargetPosition");
    local v176 = p174 or (1 / 0);
    local v177 = p173 - p172;

    if v176 < v177.Magnitude then
        p173 = p172 + v177.Unit * v176;
    end;

    if p175 then
        RaycastParams_new_ret2.FilterDescendantsInstances = { workspace._WorldOrigin, p175 };
    end;

    local v178 = workspace:Raycast(p172, p173 - p172, p175 and RaycastParams_new_ret2 or RaycastParams_new_ret);

    if v178 then
        p173 = v178.Position;
    end;

    debug.profileend();

    return p173;
end;

return u1;