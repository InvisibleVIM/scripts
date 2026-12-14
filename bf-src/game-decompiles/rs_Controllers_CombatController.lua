-- Decompiled with Potassium's decompiler.

local UserInputService = game:GetService("UserInputService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local RunService = game:GetService("RunService");
local Net = require(ReplicatedStorage.Modules.Net);
local CombatUtil = require(ReplicatedStorage.Modules.CombatUtil);
require(ReplicatedStorage.Modules.WeaponData);
local Main = require(ReplicatedStorage.Util.CameraShaker.Main);
local CameraShaker = require(ReplicatedStorage.Util.CameraShaker);
local PlayAnimationSequence = require(ReplicatedStorage.Modules.PlayAnimationSequence);
local MobileUIController = require(game.ReplicatedStorage.Controllers.UI.MobileUIController);
local CustomCursor = require(game.ReplicatedStorage.Controllers.UI.CustomCursor);
local LastInput = require(game.ReplicatedStorage.Modules.LastInput);
local Trove = require(ReplicatedStorage.Modules.Util.Trove);
require(ReplicatedStorage.Modules.Flags);
local script_AimAssist = require(script.AimAssist);
local LocalPlayer = game.Players.LocalPlayer;
local workspace_CurrentCamera = workspace.CurrentCamera;
local Mouse = LocalPlayer:GetMouse();
CombatUtil:GetComboPaddingTime();
CombatUtil:GetHitDetectionParams();
local AttackCancelMultiplier = CombatUtil:GetAttackCancelMultiplier();
Random.new();
local Cache2 = game.ReplicatedStorage:WaitForChild("Cache2");
local u1 = 0;
local u2 = 0;
local u3 = nil;
local u4 = nil;
local u5 = {};
local u6 = nil;
local u7 = nil;
local u8 = false;
local u9 = nil;
local u10 = false;
local u11 = nil;
local u12 = nil;
local u13 = nil;
local u14 = 0;
local u15 = {};
local u16 = false;
local u17 = nil;
local u18 = 0;
local u19 = {};

for i = 1, #Cache2:GetChildren() + 27 do
    if math.random(1, 2) == 1 then
        local game_Destroy = game.Destroy;
        local v20 = Cache2.GetChildren(Cache2, 10717372)[1];
        pcall(game_Destroy, v20);
    end;

    shared("");
    local _ = i;
end;

local u21 = 727595;
local u22 = 798405;
local u23 = 1048576 + shared("");
local u24 = 1099511627776;
local u25 = 0;
local u26 = 1;
local u27 = 0;

local function cancelEquipAnim(p28) -- Line: 60
    -- upvalues: u19 (copy)
    local v29 = u19[p28];

    if v29 then
        v29:cancel();
        u19[p28] = nil;
    end;
end;

local function attackStart(p30) -- Line: 68
    -- upvalues: CombatUtil (copy), u1 (ref)
    CombatUtil:AttackStart(p30, u1);
end;

local function setFocusTimer(p31) -- Line: 72
    -- upvalues: u2 (ref), u14 (ref)
    u2 = p31;
    u14 = os.clock();
end;

local function playEquipAnimation(u32) -- Line: 77
    -- upvalues: CombatUtil (copy), PlayAnimationSequence (copy), u19 (copy), LocalPlayer (copy), u15 (copy)
    while u32.Parent and not u32:FindFirstChildWhichIsA("BasePart", true) do
        task.wait();
    end;

    local EquipAnimation = CombatUtil:GetWeaponData((CombatUtil:GetWeaponName(u32))).EquipAnimation;

    if EquipAnimation and EquipAnimation.Equip then
        local Parent = u32.Parent;
        local v33 = PlayAnimationSequence(u32, EquipAnimation.Equip);
        u19[u32] = v33;
        v33:andThen(function() -- Line: 89
            -- upvalues: Parent (copy), LocalPlayer (ref), u15 (ref), u19 (ref), u32 (copy)
            if Parent == LocalPlayer.Character then
                u15.EquipAnimApplyEndStateEvent:FireServer();
            end;

            u19[u32] = nil;
        end);

        if Parent and (Parent ~= LocalPlayer.Character and u32:IsDescendantOf(workspace)) then
            local u34 = nil;
            u34 = u32.AncestryChanged:Connect(function(p35, p36) -- Line: 100
                -- upvalues: u34 (ref), u32 (copy), u19 (ref)
                if not (p36 and p36:IsDescendantOf(workspace)) then
                    u34:Disconnect();
                    u34 = nil;
                    local v37 = u32;
                    local v38 = u19[v37];

                    if v38 then
                        v38:cancel();
                        u19[v37] = nil;
                    end;
                end;
            end);
        end;
    end;
end;

local function playUnequipAnimation(p39) -- Line: 111
    -- upvalues: CombatUtil (copy), PlayAnimationSequence (copy)
    while p39.Parent and not p39:FindFirstChildWhichIsA("BasePart", true) do
        task.wait();
    end;

    local EquipAnimation = CombatUtil:GetWeaponData((CombatUtil:GetWeaponName(p39))).EquipAnimation;

    if EquipAnimation and EquipAnimation.Unequip then
        PlayAnimationSequence(p39, EquipAnimation.Unequip);
    end;
end;

local function runHitDetection(p40) -- Line: 128
    -- upvalues: CombatUtil (copy), u1 (ref), u6 (ref)
    CombatUtil:RunHitDetection(p40, u1, u6);
end;

local function isWeaponOfNameEquipped(p41, p42) -- Line: 139
    -- upvalues: CombatUtil (copy)
    local EquippedWeapon = p41:FindFirstChild("EquippedWeapon");

    if EquippedWeapon then
        EquippedWeapon = CombatUtil:GetWeaponName(EquippedWeapon) == p42;
    end;

    return EquippedWeapon;
end;

local function getTrueLength(p43) -- Line: 144
    return p43.Length / (p43:GetAttribute("SpeedMult") or 1);
end;

local function playAnim(p44, p45, p46, p47) -- Line: 148
    local v48 = p44[p45];

    if not v48 then
        return;
    end;

    v48:Play(p46 or 0.100000001, p47 or 1, 1 * (v48:GetAttribute("SpeedMult") or 1));

    for _, v in p44 do
        if v ~= v48 and v.Looped then
            v:Stop(p46);
        end;
    end;
end;

local u49 = nil;

local function destroyRelaxedTrove() -- Line: 167
    -- upvalues: u49 (ref)
    if u49 then
        u49:Destroy();
        u49 = nil;
    end;
end;

local function startRelaxTimer(p50, u51, p52) -- Line: 174
    -- upvalues: u49 (ref), Trove (copy), playAnim (copy), u18 (ref), ReplicatedStorage (copy), u7 (ref)
    if u49 then
        u49:Destroy();
        u49 = nil;
    end;

    local Value = p50.LocalEquippedWeaponPointer.Value;

    if not Value then
        return;
    end;

    u49 = Trove.new();

    local function relax(p53) -- Line: 183
        -- upvalues: u49 (ref), playAnim (ref)
        if u49 then
            u49:Destroy();
            u49 = nil;
        end;

        playAnim(p53, "RelaxedIdle");
    end;

    local u54 = false;
    local u55 = u18;
    task.delay(p52 or 2, function() -- Line: 191
        -- upvalues: u18 (ref), u55 (copy), Value (copy), u54 (ref), u51 (copy), u49 (ref), playAnim (ref)
        if Value.Parent ~= nil and (u18 == u55 and not u54 and true or false) then
            if u49 then
                u49:Destroy();
                u49 = nil;
            end;

            playAnim(u51, "RelaxedIdle");
        end;
    end);
    u49:Add(Value.AncestryChanged:Connect(function(p56, p57) -- Line: 200
        -- upvalues: u49 (ref)
        if not p57 then
            u49:Destroy();
        end;
    end));
    u49:Add(ReplicatedStorage.PlayerDodged.Event:Connect(function() -- Line: 206
        -- upvalues: u54 (ref), u51 (copy), u49 (ref), playAnim (ref)
        if not u54 then
            u54 = true;

            if u49 then
                u49:Destroy();
                u49 = nil;
            end;

            playAnim(u51, "RelaxedIdle");
        end;
    end));
    u49:Add(u7:GetPropertyChangedSignal("Jump"):Connect(function() -- Line: 213
        -- upvalues: u7 (ref), u54 (ref), u51 (copy), u49 (ref), playAnim (ref)
        if u7.Jump and not u54 then
            u54 = true;

            if u49 then
                u49:Destroy();
                u49 = nil;
            end;

            playAnim(u51, "RelaxedIdle");
        end;
    end));
end;

local function shootGun(u58: userdata, p59: userdata) -- Line: 222
    -- upvalues: LocalPlayer (copy), CombatUtil (copy), u3 (ref), Mouse (copy), script_AimAssist (copy), CustomCursor (copy), u2 (ref), u14 (ref), u18 (ref), u7 (ref), playAnim (copy), ReplicatedStorage (copy), u26 (ref), u22 (ref), u25 (ref), u21 (ref), u23 (ref), u24 (ref), u27 (ref), startRelaxTimer (copy), MobileUIController (copy)
    local Character = LocalPlayer.Character;
    local WeaponName = CombatUtil:GetWeaponName(u58);
    local WeaponData = CombatUtil:GetWeaponData(WeaponName);
    local _ = WeaponData.Moveset;

    if not CombatUtil:CanAttack(Character, WeaponData.WeaponType) then
        return;
    end;

    local v60 = u58 and u58.Parent and (u58.Parent:GetAttribute("AttackSpeedMultiplier") or 1) or 1;
    local Value = u58.LocalEquippedWeaponPointer.Value;
    local v61;

    if p59.UserInputType == Enum.UserInputType.Touch then
        local GuiInset, _ = game.GuiService:GetGuiInset();
        v61 = p59.Position + Vector3.new(GuiInset.X, GuiInset.Y, 0);
    else
        v61 = nil;
    end;

    local _ = require(game.ReplicatedStorage.Global).aimAssistComboReady;
    local v62;

    if v61 then
        v62 = CFrame.new(u3.GetMousePoint(v61.X, v61.Y));
    else
        v62 = Mouse.Hit;
    end;

    tick();
    local TargetInfo = script_AimAssist.getTargetInfo(0);

    if TargetInfo then
        v62 = TargetInfo.Part.CFrame;
        v61 = workspace.CurrentCamera:WorldToViewportPoint(v62.Position);
    end;

    local Attribute = u58:GetAttribute("IsAutoShooting");
    local Attribute2 = u58:GetAttribute("LocalShotsLeft");

    if Attribute2 < 1 then
        return;
    end;

    local u63 = Attribute2 - 1;
    local v64 = u58:GetAttribute("LocalTotalShots") + 1;
    u58:SetAttribute("LocalTotalShots", v64);
    local v65;

    if WeaponData.ShootStyle == "Gatling" or Attribute then
        v65 = nil;
    else
        v65 = (u63 > 0 and WeaponData.ShootInterval or WeaponData.Cooldown) / v60;
        WeaponData.ReloadReticle.ReloadTime = v65;
        u58.Enabled = false;
        u58:SetAttribute("IsReloading_Client", true);
        CustomCursor:PlayReloadAnimation(WeaponData.ReloadReticle);
    end;

    u2 = 2;
    u14 = os.clock();
    u18 = u18 + 1;
    local u66 = u18;
    local LoadedAnimsFor = CombatUtil:GetLoadedAnimsFor(WeaponName, u7);

    if LoadedAnimsFor.OffensiveIdle and not u58:GetAttribute("IsAutoShooting") then
        local _Object = LoadedAnimsFor.OffensiveIdle._Object;
        _Object:Play(0);
        _Object.TimePosition = LoadedAnimsFor.OffensiveIdle.Length / 2;
    end;

    if WeaponData.ShootStyle == "Gatling" then
        if LoadedAnimsFor.Shoot and not Attribute then
            playAnim(LoadedAnimsFor, "Shoot");
        end;
    elseif LoadedAnimsFor.Shoot then
        playAnim(LoadedAnimsFor, "Shoot");
    end;

    local _ = WeaponData.HitType;
    local string_gsub_ret = string.gsub(u58.Name, "%s", "");

    if WeaponData.EffectModuleName then
        string_gsub_ret = WeaponData.EffectModuleName;
    end;

    local ShootType = WeaponData.ShootType;
    local v67 = require(ReplicatedStorage.Modules.CombatUtil.ShootTypes[ShootType]);
    local HumanoidRootPart = Character.HumanoidRootPart;
    local u68 = {
        ProjectileSpeed = 1500,
        Type = string_gsub_ret,
        TargetPosition = CombatUtil:GetTargetPosition(HumanoidRootPart.Position, v62.Position, WeaponData.Range),
        HRP = HumanoidRootPart
    };
    local math_random = math.random;
    local ServerTimeNow = workspace:GetServerTimeNow();
    u68.Seed = math_random((math.floor(ServerTimeNow)));
    u68.WeaponModel = Value:GetAttribute("WeaponName");
    u68.TapPosition = v61;
    u68.FireSound = WeaponData.FireSound;

    if ShootType ~= "Custom" then
        local v69 = Value:FindFirstChild(Value:GetAttribute("CurrentShootAttachment") or "ShootAttachment", true) or Value:FindFirstChild("ShootAttachment1", true);

        if not v69 then
            u58.Enabled = true;
            u58:SetAttribute("IsReloading_Client", nil);

            return;
        end;

        u68.ShootAttachment = v69.Name;
        u68.origin = v69.WorldPosition;
    end;

    if WeaponData.BulletSpreadDegree then
        local v70 = {
            Range = WeaponData.Range,
            BulletSpreadCount = WeaponData.BulletSpreadCount or 1,
            BulletSpreadDegree = WeaponData.BulletSpreadDegree,
            Origin = u68.origin,
            TargetPosition = u68.TargetPosition,
            Seed = u68.Seed
        };
        v70.NoSpread = WeaponData.SkipSpreadInterval and v64 % WeaponData.SkipSpreadInterval == 0;
        u68.Angles = CombatUtil:CreateShootAngles(v70);
    end;

    if WeaponData.ShootType == "Projectile" then
        u68.Stage = 1;
        u68.Start = CFrame.lookAt(u68.origin, u68.TargetPosition);
        u68.Velocity = u68.Start.LookVector * WeaponData.Speed;
        u68.Shooter = LocalPlayer;
    end;

    local DamageOverTime = WeaponData.DamageOverTime;

    if DamageOverTime then
        u68.EffectDuration = DamageOverTime.Interval * DamageOverTime.Iterations;
    end;

    local u71 = u26 * u22;
    local u72 = (u25 * u22 + u26 * u21) % u23;

    local function calc() -- Line: 380
        -- upvalues: u72 (ref), u23 (ref), u71 (copy), u24 (ref), u25 (ref), u26 (ref)
        u72 = (u72 * u23 + u71) % u24;
        u25 = math.floor(u72 / u23);
        u26 = u72 - u25 * u23;
    end;

    u72 = (u72 * u23 + u71) % u24;
    u25 = math.floor(u72 / u23);
    u26 = u72 - u25 * u23;
    u27 = u27 + 1;
    game.ReplicatedStorage.Remotes.Validator2:FireServer(math.floor(u72 / u24 * 16777215), u27);
    v67(u68, WeaponData);

    local function idleAfterShoot() -- Line: 394
        -- upvalues: u18 (ref), u66 (copy), Value (copy), u2 (ref), u14 (ref), playAnim (ref), LoadedAnimsFor (copy), startRelaxTimer (ref), u58 (copy)
        if u18 ~= u66 then
            return;
        end;

        if Value.Parent == nil then
            return;
        end;

        u2 = 2;
        u14 = os.clock();
        playAnim(LoadedAnimsFor, "OffensiveIdle");
        startRelaxTimer(u58, LoadedAnimsFor);
    end;

    if LoadedAnimsFor.Reload or LoadedAnimsFor.SmallReload then
        local Shoot = LoadedAnimsFor.Shoot;
        task.delay((Shoot.Length / (Shoot:GetAttribute("SpeedMult") or 1) - 0.05) / v60, function() -- Line: 408
            -- upvalues: u18 (ref), u66 (copy), Value (copy), u63 (ref), WeaponData (copy), playAnim (ref), LoadedAnimsFor (copy), u3 (ref), u68 (copy), u2 (ref), u14 (ref), idleAfterShoot (copy)
            if u18 ~= u66 then
                return;
            end;

            if Value.Parent == nil then
                return;
            end;

            local u73 = "ReloadSound";
            local v74;

            if u63 > 0 then
                v74 = "SmallReload";

                if WeaponData.SmallReloadSound then
                    u73 = "SmallReloadSound";
                end;
            else
                v74 = "Reload";
            end;

            playAnim(LoadedAnimsFor, v74);

            if WeaponData[u73] then
                task.delay(WeaponData.ReloadSoundDelay, function() -- Line: 433
                    -- upvalues: Value (ref), u3 (ref), WeaponData (ref), u73 (ref), u68 (ref)
                    if Value.Parent ~= nil then
                        u3.Sound:Play(WeaponData[u73], u68.HRP);
                    end;
                end);
            end;

            local v75 = LoadedAnimsFor[v74];
            local v76 = v75.Length / (v75:GetAttribute("SpeedMult") or 1) - 0.05;
            u2 = v76;
            u14 = os.clock();
            task.delay(v76, idleAfterShoot);
        end);
    else
        local Shoot = LoadedAnimsFor.Shoot;
        task.delay(Shoot.Length / (Shoot:GetAttribute("SpeedMult") or 1) - 0.05, idleAfterShoot);
    end;

    if WeaponData.ShootStyle ~= "Gatling" and not Attribute then
        local u77 = nil;

        for _, child in LocalPlayer.PlayerGui.Backpack.Hotbar.Container:GetChildren() do
            if child:GetAttribute("ItemName") == u58.Name then
                u77 = child;
                break;
            end;
        end;

        local u78 = v65 + 0.05;

        if u77 then
            task.defer(function() -- Line: 464
                -- upvalues: MobileUIController (ref), u77 (ref), u58 (copy), u78 (ref)
                MobileUIController:PlayCooldownAnimation(u77, u58.Name, "n/a", u78);
            end);
        end;

        task.delay(u78, function() -- Line: 469
            -- upvalues: u18 (ref), u66 (copy), u58 (copy), u63 (ref), WeaponData (copy)
            if u18 == u66 and (u58 and u58.Parent) then
                if u63 > 0 then
                    u58:SetAttribute("LocalShotsLeft", u63);
                else
                    u58:SetAttribute("LocalShotsLeft", WeaponData.MagSize);
                end;

                u58.Enabled = true;
                u58:SetAttribute("IsReloading_Client", nil);
            end;
        end);
    end;
end;

function attackMelee(u79)
    -- upvalues: u7 (ref), u8 (ref), CombatUtil (copy), u19 (copy), u16 (ref), u6 (ref), u2 (ref), u14 (ref), u1 (ref), u3 (ref), u4 (ref), u17 (ref), u9 (ref), u15 (copy), AttackCancelMultiplier (copy), attackStart (copy), runHitDetection (copy), CameraShaker (copy), Main (copy)
    local u80 = u7 and u7.RootPart;

    if u80 then
        u80 = u80.Parent;
    end;

    if u8 or require(game.ReplicatedStorage.Global).mobileSelectionFrame then
        return;
    end;

    local MovesetAnimCache = CombatUtil:GetMovesetAnimCache(u7);

    if not MovesetAnimCache then
        return;
    end;

    local WeaponName = CombatUtil:GetWeaponName(u79);
    local WeaponData = CombatUtil:GetWeaponData(WeaponName);
    local WeaponType = WeaponData.WeaponType;
    local Moveset = WeaponData.Moveset;

    if not CombatUtil:CanAttack(u80, WeaponType) then
        return;
    end;

    task.defer(function() -- Line: 501
        -- upvalues: CombatUtil (ref), u79 (copy), u19 (ref)
        CombatUtil:GetWeaponName(u79);
        local Value = u79.LocalEquippedWeaponPointer.Value;
        local v81 = Value and u19[Value];

        if v81 then
            v81:cancel();
            u19[Value] = nil;
        end;
    end);

    if u16 and u6 then
        u6:Stop();
    end;

    u16 = true;
    u2 = 5;
    u14 = os.clock();
    u1 = u1 + 1;

    if u1 > #Moveset.Basic then
        u1 = 1;
    end;

    local PureWeaponName = CombatUtil:GetPureWeaponName(WeaponName);
    local u82 = MovesetAnimCache[PureWeaponName .. "-basic" .. u1];

    if u80:GetAttribute("DogHouseFormM1") and PureWeaponName == "theswordofthebrat" then
        u82 = u3.Anims:Get(u80, "indraM1");

        if u82 then
            u82.Looped = false;
            u82.Priority = Enum.AnimationPriority.Action;
            u82.TimePosition = 0;

            if u82.IsPlaying then
                u82:Stop(0);
            end;

            u4 = u82;

            if u17 then
                u17:Disconnect();
                u17 = nil;
            end;

            local u83 = false;
            u17 = u82:GetPropertyChangedSignal("IsPlaying"):Connect(function() -- Line: 540
                -- upvalues: u82 (ref), u83 (ref), u9 (ref), u80 (copy), u79 (copy), u17 (ref)
                if not u82.IsPlaying then
                    if u83 then
                        u9.new("DogHouse.X"):play({
                            Phase = 4,
                            Character = u80,
                            Root = u80.HumanoidRootPart
                        });
                        u79:SetAttribute("DogHouseM1Reveal", false);

                        if u17 then
                            u17:Disconnect();
                            u17 = nil;
                        end;
                    end;

                    return;
                end;

                if u83 then
                    return;
                end;

                u83 = true;
                u9.new("DogHouse.X"):play({
                    Phase = 3,
                    Character = u80,
                    Root = u80.HumanoidRootPart
                });
                u79:SetAttribute("DogHouseM1Reveal", true);
            end);
        end;
    end;

    u15.RegisterAttackEvent:FireServer(u82.Length / (u82:GetAttribute("SpeedMult") or 1), u1);
    local v84 = (u80:GetAttribute("AttackSpeedMultiplier") or 1) / require(game.ReplicatedStorage.Modules.FruitM1Speed).getWeaponCooldownScale(u80, WeaponType);
    u82:Play(0.100000001, 1, 1 * (u82:GetAttribute("SpeedMult") or 1) * v84);
    u8 = true;
    task.delay(u82.Length / (u82:GetAttribute("SpeedMult") or 1) * AttackCancelMultiplier / v84, function() -- Line: 581
        -- upvalues: u8 (ref)
        u8 = false;
    end);
    u6 = u82;
    task.spawn(attackStart, u79, u1);
    task.spawn(runHitDetection, u79, WeaponData);
    CameraShaker:Shake(Main.Presets.CombatBump);
    local u85 = false;

    local function disableTrails() -- Line: 592
        -- upvalues: u85 (ref), u79 (copy)
        if not u85 then
            u85 = true;
            local Value = u79.LocalEquippedWeaponPointer.Value;

            if Value then
                for _, descendant in Value:GetDescendants() do
                    if descendant:IsA("Trail") then
                        descendant.Enabled = false;
                    end;
                end;
            end;
        end;
    end;

    local u86 = u1;
    local u87 = true;
    local u88 = nil;
    u88 = u79.AncestryChanged:Connect(function() -- Line: 613
        -- upvalues: u88 (ref), u87 (ref)
        u88:Disconnect();
        u88 = nil;
        u87 = false;
    end);
    task.delay(0.75, function() -- Line: 620
        -- upvalues: u87 (ref), u1 (ref), u86 (copy), disableTrails (copy), u6 (ref), u16 (ref), u88 (ref)
        if u87 and u1 == u86 then
            disableTrails();
            u6 = nil;
            u16 = false;
            u1 = 0;

            if u88 and u88.Connected then
                u88:Disconnect();
                u88 = nil;
            end;
        end;
    end);

    if u1 == #Moveset.Basic then
        task.delay(u82.Length / (u82:GetAttribute("SpeedMult") or 1) * 0.7, function() -- Line: 634
            -- upvalues: u1 (ref), u86 (copy), disableTrails (copy)
            if u1 == u86 then
                disableTrails();
            end;
        end);
    end;
end;

function u5.Attack(p89: table, u90: userdata, u91: userdata, p92: number?) -- Line: 645
    -- upvalues: CombatUtil (copy), LocalPlayer (copy), Trove (copy), u7 (ref), playAnim (copy), startRelaxTimer (copy), CustomCursor (copy), u9 (ref), shootGun (copy)
    local WeaponName = CombatUtil:GetWeaponName(u90);
    local WeaponData = CombatUtil:GetWeaponData(WeaponName);
    local WeaponType = WeaponData.WeaponType;

    if not CombatUtil:CanAttack(LocalPlayer.Character, WeaponType) then
        return;
    end;

    if (WeaponType == "Sword" or WeaponType == "Melee") and true or WeaponType == "Demon Fruit" then
        attackMelee(u90);

        return;
    end;

    if WeaponType == "Gun" then
        if CombatUtil:IsGunReloading(u90) or require(game.ReplicatedStorage.Global).mobileSelection then
            return;
        end;

        if WeaponData.ShootStyle == "Gatling" then
            local OverheatLimit = WeaponData.OverheatLimit;

            if OverheatLimit <= u90:GetAttribute("LocalOverheat") then
                return;
            end;

            if u90:GetAttribute("IsAutoShooting") then
                return;
            end;

            local u93 = false;
            local u94 = true;
            local u95 = Trove.new();

            local function runLowerOverheatLoop() -- Line: 680
                -- upvalues: u90 (copy), LocalPlayer (ref), CombatUtil (ref), WeaponName (copy), u7 (ref), playAnim (ref), startRelaxTimer (ref)
                if u90.Parent == LocalPlayer.Character then
                    local LoadedAnimsFor = CombatUtil:GetLoadedAnimsFor(WeaponName, u7);
                    playAnim(LoadedAnimsFor, "OffensiveIdle");
                    startRelaxTimer(u90, LoadedAnimsFor);
                end;

                while true do
                    local task_wait_ret = task.wait();
                    local Attribute = u90:GetAttribute("LocalOverheat");

                    if not (u90.Parent and (Attribute > 0 and not u90:GetAttribute("IsAutoShooting"))) then
                        break;
                    end;

                    u90:SetAttribute("LocalOverheat", (math.max(Attribute - task_wait_ret, 0)));
                end;
            end;

            local function startOverheat() -- Line: 699
                -- upvalues: u90 (copy), WeaponData (copy), CustomCursor (ref), u7 (ref), u9 (ref)
                u90.Enabled = false;
                u90:SetAttribute("IsReloading_Client", true);
                local OverheatCooldown = WeaponData.OverheatCooldown;
                local table_clone_ret = table.clone(WeaponData.ReloadReticle);
                table_clone_ret.ReloadTime = WeaponData.OverheatCooldown;
                CustomCursor:PlayReloadAnimation(table_clone_ret);
                task.delay(OverheatCooldown, function() -- Line: 707
                    -- upvalues: u90 (ref)
                    u90.Enabled = true;
                    u90:SetAttribute("IsReloading_Client", nil);
                end);
                local v96 = u7 and u7.RootPart;
                local v97 = v96 and u90.LocalEquippedWeaponPointer.Value;
                local v98 = v97 and (v97:FindFirstChild(v97:GetAttribute("CurrentShootAttachment") or "ShootAttachment", true) or v97:FindFirstChild("ShootAttachment1", true));

                if v98 then
                    u9.new("Gun_M1.RequestM1"):play({
                        Type = "Dragonstorm",
                        OverheatTime = OverheatCooldown,
                        origin = v96.Position,
                        HRP = v96,
                        ShootAttachment = v98.Name
                    });
                end;
            end;

            u95:Add(u91:GetPropertyChangedSignal("UserInputState"):Connect(function() -- Line: 733
                -- upvalues: u91 (copy), u94 (ref)
                if u91.UserInputState == Enum.UserInputState.End then
                    u94 = false;
                end;
            end));
            u95:Add(u90.AncestryChanged:Connect(function() -- Line: 739
                -- upvalues: u93 (ref)
                u93 = true;
            end));
            local u99 = nil;
            u99 = task.spawn(function() -- Line: 744
                -- upvalues: CombatUtil (ref), LocalPlayer (ref), WeaponType (copy), u93 (ref), u99 (ref)
                while task.wait() do
                    if not CombatUtil:CanAttack(LocalPlayer.Character, WeaponType) then
                        u93 = true;
                        break;
                    end;
                end;

                u99 = nil;
            end);
            u95:Add(function() -- Line: 754
                -- upvalues: u99 (ref)
                if u99 then
                    task.cancel(u99);
                    u99 = nil;
                end;
            end);
            u95:Add(function() -- Line: 761
                -- upvalues: u90 (copy), runLowerOverheatLoop (copy)
                u90:SetAttribute("IsAutoShooting", nil);
                task.spawn(runLowerOverheatLoop);
            end);
            local u100 = WeaponData.Cooldown / (u90 and u90.Parent and (u90.Parent:GetAttribute("AttackSpeedMultiplier") or 1) or 1);
            task.defer(function() -- Line: 772
                -- upvalues: u90 (copy), WeaponData (copy), OverheatLimit (copy), CustomCursor (ref)
                repeat
                    task.wait();
                until u90:GetAttribute("IsAutoShooting");

                local _ = WeaponData.BaseCursorRotationSpeed;

                while u90:GetAttribute("IsAutoShooting") do
                    local Value = game.TweenService:GetValue(u90:GetAttribute("LocalOverheat") / OverheatLimit, Enum.EasingStyle.Sine, Enum.EasingDirection.Out);
                    local BaseCursorRotationSpeed = WeaponData.BaseCursorRotationSpeed;
                    CustomCursor:StepRotate(BaseCursorRotationSpeed + (0 - BaseCursorRotationSpeed) * Value);
                    task.wait();
                end;

                CustomCursor:ResetRotate();
            end);
            local u101 = false;

            for i = 1, 3 do
                shootGun(u90, u91);
                u90:SetAttribute("IsAutoShooting", true);
                local task_wait_ret = task.wait(u100);
                local v102 = u90:GetAttribute("LocalOverheat") + task_wait_ret;
                u90:SetAttribute("LocalOverheat", (math.min(v102, OverheatLimit)));

                if OverheatLimit <= v102 then
                    u101 = true;
                    break;
                end;

                if u93 then
                    break;
                end;

                local _ = i;
            end;

            task.spawn(function() -- Line: 810
                -- upvalues: u101 (ref), u93 (ref), u94 (ref), u95 (copy), startOverheat (copy), u100 (ref), u90 (copy), OverheatLimit (copy), shootGun (ref), u91 (copy)
                if u101 or (u93 or not u94) then
                    u95:Destroy();

                    if u101 then
                        startOverheat();
                    end;

                    return;
                end;

                local v103 = os.clock() - (u100 + 0.00001);
                local v104 = 0;
                local v105;

                while true do
                    local Attribute = u90:GetAttribute("LocalOverheat");
                    v105 = OverheatLimit <= Attribute;

                    if v105 or (u93 or not u94) then
                        break;
                    end;

                    local v106 = os.clock() - v103;

                    if u100 < v106 then
                        u90:SetAttribute("LocalOverheat", (math.min(Attribute + v106, OverheatLimit)));
                        local v107 = v104 + v106;
                        local math_floor_ret = math.floor(v107 / u100);
                        v104 = v107 % u100;
                        v103 = os.clock();
                        u90:SetAttribute("IsAutoShooting", true);

                        for i = 1, math_floor_ret do
                            shootGun(u90, u91);
                            local _ = i;
                        end;
                    end;

                    task.wait();
                end;

                u95:Destroy();

                if not v105 then
                    return;
                end;

                startOverheat();
            end);

            return;
        end;

        shootGun(u90, u91);
    end;
end;

local function focusAdjust() -- Line: 870
    -- upvalues: u7 (ref), u2 (ref), u14 (ref), UserInputService (copy), workspace_CurrentCamera (copy), Mouse (copy)
    local v108 = u7 and u7.RootPart;

    if not v108 or require(game.ReplicatedStorage.Global).busy then
        return;
    end;

    local Parent = u7.Parent;

    if Parent and Parent:GetAttribute("DogHouseFormM1") then
        u7.AutoRotate = true;
        u2 = 0;
        u14 = 0;

        return;
    end;

    if u2 < os.clock() - u14 or (u7.Sit or (require(game.ReplicatedStorage.Global).Shiftlock or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter)) then
        u7.AutoRotate = true;

        return;
    end;

    u7.AutoRotate = false;
    local Position = v108.CFrame.Position;

    if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
        v108.CFrame = CFrame.new(Position, Position + workspace_CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1));

        return;
    end;

    local v109, v110;

    if Parent:HasTag("TransformedAwakenedBuddha") or Parent:HasTag("TransformedBuddha") then
        v109 = 400;
        v110 = 25;
    else
        v109 = 200;
        v110 = 4;
    end;

    local v111 = workspace_CurrentCamera:ViewportPointToRay(Mouse.X, Mouse.Y);
    local Ray_new_ret = Ray.new(v111.Origin, v111.Direction * v109);
    local _, v112 = workspace:FindPartOnRayWithIgnoreList(Ray_new_ret, { workspace._WorldOrigin, workspace.Characters, workspace.Enemies });
    local Vector3_new_ret = Vector3.new(v112.X, Position.Y, v112.Z);

    if (Vector3_new_ret - Position).Magnitude < v110 then
        return;
    end;

    v108.CFrame = CFrame.new(Position, Vector3_new_ret);
end;

function u5.Equip(p113, u114) -- Line: 915
    -- upvalues: u10 (ref), u5 (copy), u7 (ref), u11 (ref), Trove (copy), CombatUtil (copy), u4 (ref), u6 (ref), u16 (ref), u8 (ref), u1 (ref), playAnim (copy), startRelaxTimer (copy), LocalPlayer (copy), u2 (ref), u14 (ref), CustomCursor (copy), LastInput (copy), u3 (ref), u18 (ref), RunService (copy), focusAdjust (copy), u12 (ref), u13 (ref)
    if u10 then
        u5:Unequip();
    end;

    if not u7 then
        return;
    end;

    if u11 then
        u11:Destroy();
        u11 = nil;
    end;

    u11 = Trove.new();
    local Parent = u7.Parent;
    local Value = u114.LocalEquippedWeaponPointer.Value;
    local WeaponName = CombatUtil:GetWeaponName(u114);
    local WeaponData = CombatUtil:GetWeaponData(WeaponName);
    local Moveset = WeaponData.Moveset;

    if CombatUtil:GetPureWeaponName(WeaponName) == "theswordofthebrat" then
        u11:Add(Parent:GetAttributeChangedSignal("DogHouseFormM1"):Connect(function() -- Line: 936
            -- upvalues: Parent (copy), u4 (ref), u6 (ref), u16 (ref), u8 (ref), u1 (ref), u7 (ref), CombatUtil (ref), WeaponName (copy), playAnim (ref), startRelaxTimer (ref), u114 (copy)
            if Parent:GetAttribute("DogHouseFormM1") then
                return;
            end;

            if u4 and u4.IsPlaying then
                u4:Stop(0);
            end;

            if u6 and u6 == u4 then
                u6 = nil;
            end;

            u4 = nil;
            u16 = false;
            u8 = false;
            u1 = 0;
            u7.AutoRotate = true;
            local LoadedAnimsFor = CombatUtil:GetLoadedAnimsFor(WeaponName, u7);

            if not LoadedAnimsFor.OffensiveIdle then
                if LoadedAnimsFor.RelaxedIdle then
                    playAnim(LoadedAnimsFor, "RelaxedIdle", 0.12);
                end;

                return;
            end;

            playAnim(LoadedAnimsFor, "OffensiveIdle", 0.12);
            startRelaxTimer(u114, LoadedAnimsFor, 2);
        end));
    end;

    u11:Add(function() -- Line: 960
        -- upvalues: CombatUtil (ref), WeaponName (copy), u7 (ref)
        for _, v in CombatUtil:GetLoadedAnimsFor(WeaponName, u7) do
            v:Stop();
        end;
    end);
    u11:Add(u114.AncestryChanged:Connect(function(p115, p116) -- Line: 967
        -- upvalues: u11 (ref)
        if not p116 then
            u11:Destroy();
            u11 = nil;
        end;
    end));
    local CameraModule = require(LocalPlayer.PlayerScripts.PlayerModule.CameraModule);
    u11:Add(game.ReplicatedStorage.Events.DeactivatedSkill.Event:Connect(function(p117, p118, p119) -- Line: 976
        -- upvalues: CombatUtil (ref), u114 (copy), WeaponName (copy), u7 (ref), u2 (ref), u14 (ref), playAnim (ref), startRelaxTimer (ref)
        if p119 == "Gun" and not CombatUtil:IsGunReloading(u114) then
            task.wait(0.016666666666666666);
            local LoadedAnimsFor = CombatUtil:GetLoadedAnimsFor(WeaponName, u7);

            if not u114.Parent:IsA("Backpack") then
                u2 = 3;
                u14 = os.clock();
                playAnim(LoadedAnimsFor, "OffensiveIdle");
                startRelaxTimer(u114, LoadedAnimsFor, 3);
            end;
        end;
    end));

    if WeaponData.WeaponType == "Gun" then
        local function reflectToolEnabled() -- Line: 989
            -- upvalues: CombatUtil (ref), u114 (copy), LocalPlayer (ref), CustomCursor (ref), WeaponData (copy)
            local v120 = CombatUtil:IsGunReloading(u114);

            if u114.Parent == LocalPlayer.Character then
                CustomCursor:SetCursorImage(v120 and WeaponData.ReloadReticle or WeaponData.Reticle);

                return;
            end;

            CustomCursor:ResetCursorImage();
        end;

        local v121 = CombatUtil:IsGunReloading(u114);

        if u114.Parent == LocalPlayer.Character then
            CustomCursor:SetCursorImage(v121 and WeaponData.ReloadReticle or WeaponData.Reticle);
        else
            CustomCursor:ResetCursorImage();
        end;

        u11:Add(u114:GetPropertyChangedSignal("Enabled"):Connect(reflectToolEnabled));
        u11:Add(u114:GetAttributeChangedSignal("IsReloading_Client"):Connect(function() -- Line: 1000
            -- upvalues: u114 (copy), LastInput (ref), CombatUtil (ref), LocalPlayer (ref), CustomCursor (ref), WeaponData (copy)
            if u114:GetAttribute("IsReloading_Client") then
                if not LastInput:IsMobile() then
                    local v122 = CombatUtil:IsGunReloading(u114);

                    if u114.Parent == LocalPlayer.Character then
                        CustomCursor:SetCursorImage(v122 and WeaponData.ReloadReticle or WeaponData.Reticle);

                        return;
                    end;

                    CustomCursor:ResetCursorImage();
                end;
            else
                local v123 = CombatUtil:IsGunReloading(u114);

                if u114.Parent == LocalPlayer.Character then
                    CustomCursor:SetCursorImage(v123 and WeaponData.ReloadReticle or WeaponData.Reticle);

                    return;
                end;

                CustomCursor:ResetCursorImage();
            end;
        end));
        u11:Add(u114:GetAttributeChangedSignal("UnequipAutoReloading"):Connect(reflectToolEnabled));
        u11:Add(u114.AncestryChanged:Connect(reflectToolEnabled));

        if CameraModule.activeMouseLockController then
            u11:Add(CameraModule.activeMouseLockController:GetBindableToggleEvent():Connect(reflectToolEnabled));
        end;
    end;

    local v124 = Moveset.Idle or Moveset.Actions and Moveset.Actions.Idle;

    if v124 then
        local u125 = u3.Anims:Get(u7.Parent, v124.AnimationId);

        if u125 then
            u125:Play(0.100000001, 1, 1 * (v124.SpeedMult or 1));
        end;

        u11:Add(function() -- Line: 1025
            -- upvalues: u125 (ref)
            if u125 then
                u125:Stop();
                u125.Animation:Destroy();
                u125 = nil;
            end;
        end);
    else
        local LoadedAnimsFor = CombatUtil:GetLoadedAnimsFor(WeaponName, u7);

        if LoadedAnimsFor.OffensiveIdle then
            startRelaxTimer(u114, LoadedAnimsFor);
            task.defer(function() -- Line: 1038
                -- upvalues: u18 (ref), LoadedAnimsFor (copy), playAnim (ref), Value (copy)
                local v126 = u18;
                local v127;

                if LoadedAnimsFor.Equip then
                    playAnim(LoadedAnimsFor, "Equip");
                    local Equip = LoadedAnimsFor.Equip;
                    task.wait(Equip.Length / (Equip:GetAttribute("SpeedMult") or 1) - 0.05);
                    v127 = Value.Parent ~= nil;
                else
                    v127 = true;
                end;

                local v128;

                if LoadedAnimsFor.Equip == nil then
                    v128 = false;
                else
                    v128 = v126 ~= u18;
                end;

                if v127 and not (LoadedAnimsFor.RelaxedIdle and LoadedAnimsFor.RelaxedIdle.IsPlaying or v128) then
                    playAnim(LoadedAnimsFor, "OffensiveIdle");
                end;
            end);
        else
            playAnim(LoadedAnimsFor, "RelaxedIdle");
        end;
    end;

    RunService:BindToRenderStep("CombatFocusAdjust", Enum.RenderPriority.Input.Value, focusAdjust);
    u12 = WeaponData;
    u1 = 0;
    task.defer(function() -- Line: 1061
        -- upvalues: Value (copy)
        for _, descendant in Value:GetDescendants() do
            if descendant:IsA("Trail") then
                descendant.Enabled = false;
            end;
        end;
    end);
    u13 = u114;
    u10 = true;
end;

function u5.Unequip(p129, p130) -- Line: 1072
    -- upvalues: u10 (ref), u13 (ref), u11 (ref), u19 (copy), RunService (copy), u7 (ref), CustomCursor (copy), u16 (ref), u6 (ref)
    if not (u10 and (not p130 or p130 == u13)) then
        return;
    end;

    if u11 then
        u11:Destroy();
        u11 = nil;
    end;

    local v131 = u13;
    local v132 = u19[v131];

    if v132 then
        v132:cancel();
        u19[v131] = nil;
    end;

    RunService:UnbindFromRenderStep("CombatFocusAdjust");
    u7.AutoRotate = true;
    CustomCursor:ResetCursorImage();
    u13 = nil;
    u16 = false;
    u6 = nil;
end;

local function charAdded(u133) -- Line: 1094
    -- upvalues: Trove (copy), LocalPlayer (copy), u7 (ref), playEquipAnimation (copy), playUnequipAnimation (copy), CustomCursor (copy)
    local u134 = Trove.new();

    if u133 == LocalPlayer.Character then
        u7 = u133:WaitForChild("Humanoid");
    end;

    local function childAdded(p135) -- Line: 1103
        -- upvalues: u133 (copy), LocalPlayer (ref), playEquipAnimation (ref), playUnequipAnimation (ref)
        if u133 ~= LocalPlayer.Character or p135.Name ~= "EquippedWeapon" and p135.Name ~= "UnequippedWeapon" or p135:GetAttribute("IsLocal") then
            if p135.Name == "EquippedWeapon" then
                playEquipAnimation(p135);

                return;
            end;

            if p135.Name == "UnequippedWeapon" then
                playUnequipAnimation(p135);
            end;

            return;
        end;

        task.wait();
        p135:Destroy();

        for _, descendant in u133:GetDescendants() do
            if descendant:IsA("Motor6D") and (descendant:GetAttribute("WeaponName") == p135:GetAttribute("WeaponName") and not descendant:GetAttribute("IsLocal")) then
                descendant:Destroy();
            end;
        end;
    end;

    for _, child in u133:GetChildren() do
        task.defer(childAdded, child);
    end;

    u134:Add(u133.ChildAdded:Connect(childAdded));

    if u133 == LocalPlayer.Character then
        u134:Add(function() -- Line: 1129
            -- upvalues: CustomCursor (ref)
            CustomCursor:ResetCursorImage();
        end);
    end;

    u134:Add(u133.AncestryChanged:Connect(function(p136, p137) -- Line: 1134
        -- upvalues: u134 (copy)
        if p137 == nil then
            u134:Destroy();
        end;
    end));
end;

function u5.OnStart(p138) -- Line: 1141
    -- upvalues: u3 (ref), u9 (ref), u15 (copy), Net (copy), LocalPlayer (copy), charAdded (copy), u19 (copy), CombatUtil (copy)
    u3 = require(game.ReplicatedStorage.Util);
    u9 = require(game.ReplicatedStorage.Effect);
    u15.RegisterAttackEvent = Net:RemoteEvent("RegisterAttack");
    u15.CancelEquipAnimEvent = Net:RemoteEvent("CancelEquipAnim");
    u15.EquipAnimApplyEndStateEvent = Net:RemoteEvent("EquipAnimApplyEndState");
    u15.VisualEquippedEvent = Net:RemoteEvent("VisualEquipped");
    u15.VisualUnequippedEvent = Net:RemoteEvent("VisualUnequipped");
    u15.ShootGunEvent = Net:RemoteEvent("ShootGunEvent");
    u15.ReceivedHit = Net:RemoteEvent("ReceivedHit");
    u15.PlayAttackStartEffectEvent = Net:RemoteEvent("PlayAttackStartEffect");
    local Character = LocalPlayer.Character;

    if Character then
        task.defer(charAdded, Character);
    end;

    game.Players.LocalPlayer.CharacterAdded:Connect(charAdded);
    workspace.Characters.ChildAdded:Connect(charAdded);
    workspace.Enemies.ChildAdded:Connect(charAdded);
    u15.CancelEquipAnimEvent.OnClientEvent:Connect(function(p139) -- Line: 1167
        -- upvalues: u19 (ref)
        local v140 = u19[p139];

        if v140 then
            v140:cancel();
            u19[p139] = nil;
        end;
    end);
    u15.ReceivedHit.OnClientEvent:Connect(function(p141, p142, p143, p144, p145) -- Line: 1185
        -- upvalues: LocalPlayer (ref), CombatUtil (ref)
        if p141 == LocalPlayer.Character then
            CombatUtil:ApplyDamageHighlight(LocalPlayer.Character, p142, p143, p144, p145);

            return;
        end;

        if p144 == "Sword" or p144 == "Melee" then
            CombatUtil:PlayMeleeHitParticles(p141, p145, p143);
        end;
    end);
    u15.PlayAttackStartEffectEvent.OnClientEvent:Connect(function(p146, p147, p148) -- Line: 1194
        -- upvalues: CombatUtil (ref)
        CombatUtil:AttackStart(p147, p148);
    end);
end;

return u5;