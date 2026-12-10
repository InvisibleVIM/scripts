-- Decompiled with Potassium's decompiler.

local v1 = {};
local u2 = 0.005;
local u3 = 0.035;
local u4 = nil;
coroutine.wrap(function() -- Line: 58
    -- upvalues: u4 (ref)
    u4 = require(game.ReplicatedStorage:WaitForChild("Framework"):WaitForChild("Library"));
end)();
local __DEBRIS = game.Workspace:WaitForChild("__DEBRIS");
local CurrentCamera = game.Workspace.CurrentCamera;
local Assets = game.ReplicatedStorage:WaitForChild("Assets");
Assets:WaitForChild("PaintDrop");
Assets:WaitForChild("TracerTrail");
local UserGameSettings = UserSettings():GetService("UserGameSettings");
u4.RunService:IsStudio();
local u5 = {};

local function foundHumanoid(p6) -- Line: 78
    if p6 and (p6.Parent and p6.Parent.Parent) then
        return p6.Parent:FindFirstChildOfClass("Humanoid") or p6.Parent.Parent:FindFirstChildOfClass("Humanoid");
    end;
end;

local function foundSentry(p7) -- Line: 85
    if p7 and (p7.Parent and (p7.Parent.Parent and (p7.Parent.Parent.Parent and (p7.Parent.Parent == game.Workspace.__THINGS.Sentries or p7.Parent.Parent.Parent == game.Workspace.__THINGS.Sentries)))) then
        local v8 = p7.Parent.Parent == game.Workspace.__THINGS.Sentries and p7.Parent;

        if not v8 then
            if p7.Parent.Parent.Parent == game.Workspace.__THINGS.Sentries then
                v8 = p7.Parent.Parent;
            else
                v8 = false;
            end;
        end;

        return v8;
    end;
end;

local function foundMiniSentry(p9) -- Line: 91
    if p9 ~= nil and (p9.Parent ~= nil and (p9.Parent.Parent ~= nil and (p9.Parent.Parent.Parent ~= nil and (p9.Parent.Parent == game.Workspace.__THINGS["Mini Sentries"] or p9.Parent.Parent.Parent == game.Workspace.__THINGS["Mini Sentries"])))) then
        local v10 = p9.Parent.Parent == game.Workspace.__THINGS["Mini Sentries"] and p9.Parent;

        if not v10 then
            if p9.Parent.Parent.Parent == game.Workspace.__THINGS["Mini Sentries"] then
                v10 = p9.Parent.Parent;
            else
                v10 = false;
            end;
        end;

        return v10;
    end;
end;

local function foundArmoredSentry(p11) -- Line: 97
    if p11 ~= nil and (p11.Parent ~= nil and (p11.Parent.Parent ~= nil and (p11.Parent.Parent.Parent ~= nil and (p11.Parent.Parent == game.Workspace.__THINGS["Armored Sentries"] or p11.Parent.Parent.Parent == game.Workspace.__THINGS["Armored Sentries"])))) then
        local v12 = p11.Parent.Parent == game.Workspace.__THINGS["Armored Sentries"] and p11.Parent;

        if not v12 then
            if p11.Parent.Parent.Parent == game.Workspace.__THINGS["Armored Sentries"] then
                v12 = p11.Parent.Parent;
            else
                v12 = false;
            end;
        end;

        return v12;
    end;
end;

local function foundDarkMatterSentry(p13) -- Line: 103
    if p13 ~= nil and (p13.Parent ~= nil and (p13.Parent.Parent ~= nil and (p13.Parent.Parent.Parent ~= nil and (p13.Parent.Parent == game.Workspace.__THINGS["Dark Matter Sentries"] or p13.Parent.Parent.Parent == game.Workspace.__THINGS["Dark Matter Sentries"])))) then
        local v14 = p13.Parent.Parent == game.Workspace.__THINGS["Dark Matter Sentries"] and p13.Parent;

        if not v14 then
            if p13.Parent.Parent.Parent == game.Workspace.__THINGS["Dark Matter Sentries"] then
                v14 = p13.Parent.Parent;
            else
                v14 = false;
            end;
        end;

        return v14;
    end;
end;

local function foundDrone(p15) -- Line: 109
    if p15 and (p15.Parent and (p15.Parent.Parent and (p15.Parent.Parent.Parent and (p15.Parent.Parent == game.Workspace.__THINGS.Drones or p15.Parent.Parent.Parent == game.Workspace.__THINGS.Drones)))) then
        local v16 = p15.Parent.Parent == game.Workspace.__THINGS.Drones and p15.Parent;

        if not v16 then
            if p15.Parent.Parent.Parent == game.Workspace.__THINGS.Drones then
                v16 = p15.Parent.Parent;
            else
                v16 = false;
            end;
        end;

        return v16;
    end;
end;

local function renderShotPosition(u17, p18, p19, p20, p21, p22) -- Line: 115
    -- upvalues: u4 (ref)
    local v23 = u17.BrickColor == BrickColor.new("Institutional white");
    local _ = u17.Material == Enum.Material.Neon;
    u17.CFrame = CFrame.new(p19);
    u17.Size = Vector3.new(0.2, 0.2, 0.2);
    u17.Shape = Enum.PartType.Ball;
    u17.Transparency = -99999999;

    if p20 and (p20.Parent and p20.Anchored == false) then
        u17.Anchored = false;
        u4.Functions.Weld(u17, p20);
    end;

    u4.Audio.Play(v23 and 4537510732 or 3701092266, p19, math.random(85, 115) / 100, p18 and 0.1 or 0.15);
    local v24 = math.random(-15, 15) / 100;
    u4.Functions.FastTween(u17, {
        Size = Vector3.new(0.5 + v24, 0.5 + v24, 0.5 + v24),
        CFrame = CFrame.new(p19)
    }, { 0.15, "Back", "Out" });

    if p21 then
        p21(u17, p19, p20);
    end;

    coroutine.wrap(function() -- Line: 142
        -- upvalues: u17 (copy)
        wait(6);
        u17:Destroy();
    end)();
end;

function v1.Fire(u25, u26, u27, p28, u29, u30, u31) -- Line: 148
    -- upvalues: __DEBRIS (copy), UserGameSettings (copy), u4 (ref), u2 (ref), u3 (ref), CurrentCamera (copy), renderShotPosition (copy), foundSentry (copy), foundMiniSentry (copy), foundDarkMatterSentry (copy), foundDrone (copy), u5 (copy), foundArmoredSentry (copy)
    local u32 = u25 == game.Players.LocalPlayer;

    if not u32 and #__DEBRIS.Projectiles:GetChildren() >= math.clamp(100 * UserGameSettings.SavedQualityLevel.Value, 250, 1000) then
        u4.Print("Too many projectiles in world!");

        return;
    end;

    if u4.Variables.Console or (u4.Variables.Mobile or UserGameSettings.SavedQualityLevel.Value <= 1) then
        u2 = 0.015;
        u3 = 0.1;
    end;

    local _, u33 = u4.GunCmds.GetEquipped(u25);
    local u34 = u4.Entity.Get(u25);
    local _ = u26.Position;

    if u29 then
        u4.Signal.Fire("Do Third Person Shoot", u25);
    end;

    (function() -- Line: 176, Name: Projectile
        -- upvalues: u26 (copy), u25 (copy), u4 (ref), u34 (copy), u33 (copy), __DEBRIS (ref), u29 (copy), u30 (copy), u32 (copy), CurrentCamera (ref), renderShotPosition (ref), foundSentry (ref), foundMiniSentry (ref), foundDarkMatterSentry (ref), foundDrone (ref), u27 (copy), u31 (copy), u5 (ref), foundArmoredSentry (ref)
        local u35 = tick();
        local u36 = u26;
        local Part = Instance.new("Part");
        Part.Anchored = true;
        Part.CanCollide = false;
        Part.Size = Vector3.new(0.12, 0.12, 6);

        if u25.Team == nil or u4.Shared.isFFA() then
            if u25 == nil or not (u34 and u34.Color) then
                Part.BrickColor = BrickColor.Random();
            else
                Part.Color = Color3.new(unpack(u34.Color)):Lerp(Color3.new(1, 1, 1), 0.25);
            end;
        else
            Part.Color = u25.TeamColor.Color:Lerp(Color3.new(1, 1, 1), 0.25);
        end;

        Part.CFrame = u26;
        Part.TopSurface = Enum.SurfaceType.Smooth;
        Part.BottomSurface = Enum.SurfaceType.Smooth;
        Part.Material = Enum.Material.ForceField;
        Part.Transparency = -99999999;
        Part.CastShadow = false;

        if u33.tracerEffect then
            coroutine.wrap(function() -- Line: 210
                -- upvalues: u33 (ref), Part (copy)
                u33.tracerEffect(Part);
            end)();
        end;

        Part.Parent = __DEBRIS.Projectiles;
        local u37 = u4.Functions.GenerateUID();
        local u38 = { game.Workspace:WaitForChild("__MAP") };

        for _, v in pairs(game.Players:GetPlayers()) do
            if v.Character and (v:FindFirstChild("__SPAWNED") and (v ~= u25 and (v.Team ~= u25.Team or u4.Shared.isFFA()))) then
                for _, child in pairs(v.Character:GetChildren()) do
                    if child:IsA("BasePart") then
                        table.insert(u38, child);
                    end;
                end;
            end;
        end;

        for _, child in pairs(game.Workspace:WaitForChild("__THINGS"):WaitForChild("Sentries"):GetChildren()) do
            local v39 = game.Players:FindFirstChild(child.Name);

            if child.Name ~= u25.Name and (v39 and (v39.Team ~= u25.Team or u4.Shared.isFFA())) then
                table.insert(u38, child);
            end;
        end;

        for _, child in pairs(game.Workspace:WaitForChild("__THINGS"):WaitForChild("Mini Sentries"):GetChildren()) do
            local v40 = game.Players:FindFirstChild(child.Name);

            if child.Name ~= u25.Name and (v40 and (v40.Team ~= u25.Team or u4.Shared.isFFA())) then
                table.insert(u38, child);
            end;
        end;

        for _, child in pairs(game.Workspace:WaitForChild("__THINGS"):WaitForChild("Armored Sentries"):GetChildren()) do
            local v41 = game.Players:FindFirstChild(child.Name);

            if child.Name ~= u25.Name and (v41 and (v41.Team ~= u25.Team or u4.Shared.isFFA())) then
                table.insert(u38, child);
            end;
        end;

        for _, child in pairs(game.Workspace:WaitForChild("__THINGS"):WaitForChild("Dark Matter Sentries"):GetChildren()) do
            local v42 = game.Players:FindFirstChild(child.Name);

            if child.Name ~= u25.Name and (v42 and (v42.Team ~= u25.Team or u4.Shared.isFFA())) then
                table.insert(u38, child);
            end;
        end;

        for _, child in pairs(game.Workspace:WaitForChild("__THINGS"):WaitForChild("Drones"):GetChildren()) do
            local v43 = game.Players:FindFirstChild(child.Name);

            if child.Name ~= u25.Name and (v43 and (v43.Team ~= u25.Team or u4.Shared.isFFA())) then
                table.insert(u38, child);
            end;
        end;

        for _, child in pairs(game.Workspace:WaitForChild("__THINGS"):WaitForChild("Shields"):GetChildren()) do
            table.insert(u38, child);
        end;

        local u44;

        if u29 then
            u44 = u33.velocity;
        else
            u44 = u30 and u30 == "DarkMatterSentry" and 400 or 175;
        end;

        tick();
        tick();
        local u45, u46;

        if u29 and u32 then
            local p = CurrentCamera.CFrame.p;
            local Ray_new_ret = Ray.new(p, u26.p - p);
            u45, u46 = game.Workspace:FindPartOnRayWithWhitelist(Ray_new_ret, u38);
        else
            u45 = nil;
            u46 = nil;
        end;

        if not u45 then
            local u47, u48, _ = u26:toOrientation();
            local p = u26.p;
            local u49 = 0;
            local u50 = 0;

            if u32 then
                u4.RunService:BindToRenderStep("Update Bullet" .. u37, Enum.RenderPriority.Camera.Value - 1, function() -- Line: 416
                    -- upvalues: u32 (ref), u50 (ref), u44 (copy), u35 (copy), u47 (copy), u26 (ref), u48 (copy), Part (copy), u36 (ref), u49 (ref), p (ref), u38 (ref), u45 (ref), u4 (ref), u37 (copy), renderShotPosition (ref), u46 (ref), u29 (ref), u33 (ref), foundSentry (ref), foundMiniSentry (ref), foundArmoredSentry (ref), foundDarkMatterSentry (ref), foundDrone (ref), u25 (ref), u27 (ref), u31 (ref), u30 (ref)
                    if not u32 and tick() - u50 <= 0.004 then
                        return;
                    end;

                    u50 = tick();
                    local v51 = u44;
                    local v52 = tick() - u35;
                    local v53 = v51 * math.cos(u47);
                    local v54 = v51 * math.sin(u47) * v52 - 23.099999999999994 * v52 ^ 2;
                    local v55 = CFrame.new(u26.p) * CFrame.fromOrientation(0, u48, 0) * CFrame.new(0, v54, -(v53 * v52));
                    Part.CFrame = CFrame.new(u36.p, v55.p) * CFrame.new(0, 0, -Part.Size.Z / 2);
                    u36 = v55;

                    if not u32 and tick() - u49 <= 0.08 then
                        return;
                    end;

                    local Ray_new_ret = Ray.new(p, v55.p - p);
                    local v56, v57 = game.Workspace:FindPartOnRayWithWhitelist(Ray_new_ret, u38);
                    p = v55.p;
                    u49 = tick();

                    if v52 < 10 and not (v56 or u45) then
                        return;
                    end;

                    u4.RunService:UnbindFromRenderStep("Update Bullet" .. u37);

                    if u45 then
                        v57 = u46 or v57;
                    end;

                    renderShotPosition(Part, u32, v57, u45 or v56, u29 and u33 and u33.projectileHitEffect);
                    local u58;

                    if v56 and (v56.Parent and v56.Parent.Parent) then
                        u58 = v56.Parent:FindFirstChildOfClass("Humanoid") or v56.Parent.Parent:FindFirstChildOfClass("Humanoid");
                    else
                        u58 = nil;
                    end;

                    local u59 = foundSentry(v56);
                    local u60 = foundMiniSentry(v56);
                    local u61 = foundArmoredSentry(v56);
                    local u62 = foundDarkMatterSentry(v56);
                    local u63 = foundDrone(v56);

                    if u58 then
                        local PlayerFromCharacter = game.Players:GetPlayerFromCharacter(u58.Parent);

                        if not (u29 and (u58.Health <= 0 or (u25.Character.Humanoid.Health <= 0 or PlayerFromCharacter == u25))) and u32 then
                            coroutine.wrap(function() -- Line: 471
                                -- upvalues: u4 (ref), u58 (copy), u27 (ref), u33 (ref), u29 (ref), u31 (ref), u30 (ref)
                                u4.Network.Fire("Do Damage", u58, u27, u33.velocity, u58.Parent.HumanoidRootPart.Position, not u29, u31, u30);
                            end)();
                        end;

                        Part:Destroy();
                    elseif u59 then
                        if u32 and (u59.Name ~= u25.Name and (not u59:FindFirstChild("Health") or u59.Health.Value > 0)) then
                            coroutine.wrap(function() -- Line: 482
                                -- upvalues: u4 (ref), u59 (copy), u33 (ref), u27 (ref)
                                u4.Network.Fire("Do Sentry Damage", u59, u33.velocity / 25, u27);
                            end)();
                        end;

                        Part:Destroy();
                    elseif u60 then
                        if u32 and (u60.Name ~= u25.Name and (not u60:FindFirstChild("Health") or u60.Health.Value > 0)) then
                            coroutine.wrap(function() -- Line: 493
                                -- upvalues: u4 (ref), u60 (copy), u33 (ref), u27 (ref)
                                u4.Network.Fire("Do Mini Sentry Damage", u60, u33.velocity / 25, u27);
                            end)();
                        end;

                        Part:Destroy();
                    elseif u61 then
                        if u32 and (u61.Name ~= u25.Name and (not u61:FindFirstChild("Health") or u61.Health.Value > 0)) then
                            coroutine.wrap(function() -- Line: 504
                                -- upvalues: u4 (ref), u61 (copy), u33 (ref), u27 (ref)
                                u4.Network.Fire("Do Armored Sentry Damage", u61, u33.velocity / 25, u27);
                            end)();
                        end;

                        Part:Destroy();
                    elseif u62 then
                        if u32 and (u62.Name ~= u25.Name and (not u62:FindFirstChild("Health") or u62.Health.Value > 0)) then
                            coroutine.wrap(function() -- Line: 515
                                -- upvalues: u4 (ref), u62 (copy), u33 (ref), u27 (ref)
                                u4.Network.Fire("Do Dark Matter Sentry Damage", u62, u33.velocity / 25, u27);
                            end)();
                        end;

                        Part:Destroy();
                    elseif u63 then
                        if u32 and (u63.Name ~= u25.Name and (not u63:FindFirstChild("Health") or u63.Health.Value > 0)) then
                            coroutine.wrap(function() -- Line: 526
                                -- upvalues: u4 (ref), u63 (copy), u33 (ref), u27 (ref)
                                u4.Network.Fire("Do Drone Damage", u63, u33.velocity / 25, u27);
                            end)();
                        end;

                        Part:Destroy();
                    end;

                    coroutine.wrap(function() -- Line: 536
                        -- upvalues: Part (ref), u38 (ref)
                        wait(4);
                        Part:Destroy();
                        u38 = {};
                    end)();
                end);

                return;
            end;

            u5[Part] = {
                c = tick(),
                s = u26,
                p = u25,
                u = u27,
                l = u36,
                v = u44,
                rx = u47,
                ry = u48,
                lrT = tick(),
                lrP = p,
                wl = u38
            };

            return;
        end;

        renderShotPosition(Part, u32, u46, u45, u29 and u33 and u33.projectileHitEffect);
        local v64 = u45;
        local u65;

        if v64 and (v64.Parent and v64.Parent.Parent) then
            u65 = v64.Parent:FindFirstChildOfClass("Humanoid") or v64.Parent.Parent:FindFirstChildOfClass("Humanoid");
        else
            u65 = nil;
        end;

        local u66 = foundSentry(u45);
        local u67 = foundMiniSentry(u45);
        local u68 = foundMiniSentry(u45);
        local u69 = foundDarkMatterSentry(u45);
        local u70 = foundDrone(u45);

        if u65 then
            local PlayerFromCharacter = game.Players:GetPlayerFromCharacter(u65.Parent);
            local Parent = u65.Parent;

            if not (u29 and (PlayerFromCharacter == nil or not (Parent:FindFirstChild("HumanoidRootPart") and (u65.Health > 0 and (u25.Character.Humanoid.Health > 0 and PlayerFromCharacter ~= u25))))) and u32 then
                coroutine.wrap(function() -- Line: 319
                    -- upvalues: u4 (ref), u65 (copy), u27 (ref), u33 (ref), Parent (copy), u29 (ref), u31 (ref), u30 (ref)
                    u4.Network.Fire("Do Damage", u65, u27, u33.velocity, Parent.HumanoidRootPart.Position, not u29, u31, u30);
                end)();
            end;

            Part:Destroy();
        elseif u66 then
            if u32 and (u66.Name ~= u25.Name and (not u66:FindFirstChild("Health") or u66.Health.Value > 0)) then
                coroutine.wrap(function() -- Line: 330
                    -- upvalues: u4 (ref), u66 (copy), u33 (ref), u27 (ref)
                    u4.Network.Fire("Do Sentry Damage", u66, u33.velocity / 25, u27);
                end)();
            end;

            Part:Destroy();
        elseif u67 then
            if u32 and (u67.Name ~= u25.Name and (not u67:FindFirstChild("Health") or u67.Health.Value > 0)) then
                coroutine.wrap(function() -- Line: 341
                    -- upvalues: u4 (ref), u67 (copy), u33 (ref), u27 (ref)
                    u4.Network.Fire("Do Mini Sentry Damage", u67, u33.velocity / 25, u27);
                end)();
            end;

            Part:Destroy();
        elseif u68 then
            if u32 and (u68.Name ~= u25.Name and (not u68:FindFirstChild("Health") or u68.Health.Value > 0)) then
                coroutine.wrap(function() -- Line: 352
                    -- upvalues: u4 (ref), u68 (copy), u33 (ref), u27 (ref)
                    u4.Network.Fire("Do Armored Sentry Damage", u68, u33.velocity / 25, u27);
                end)();
            end;

            Part:Destroy();
        elseif u69 then
            if u32 and (u69.Name ~= u25.Name and (not u69:FindFirstChild("Health") or u69.Health.Value > 0)) then
                coroutine.wrap(function() -- Line: 363
                    -- upvalues: u4 (ref), u69 (copy), u33 (ref), u27 (ref)
                    u4.Network.Fire("Do Dark Matter Sentry Damage", u69, u33.velocity / 25, u27);
                end)();
            end;

            Part:Destroy();
        elseif u70 then
            if u32 and (u66.Name ~= u25.Name and (u67.Name ~= u25.Name and (not u70:FindFirstChild("Health") or u70.Health.Value > 0))) then
                coroutine.wrap(function() -- Line: 374
                    -- upvalues: u4 (ref), u70 (copy), u33 (ref), u27 (ref)
                    u4.Network.Fire("Do Drone Damage", u70, u33.velocity / 25, u27);
                end)();
            end;

            Part:Destroy();
        end;
    end)();
end;

local u71 = tick();
u4.RunService:BindToRenderStep("Update Other Bullets", Enum.RenderPriority.Last.Value + 1, function() -- Line: 553
    -- upvalues: u71 (copy), u2 (ref), u5 (copy), u3 (ref), renderShotPosition (copy), foundSentry (copy), foundMiniSentry (copy), foundArmoredSentry (copy), foundDarkMatterSentry (copy), foundDrone (copy)
    if tick() - u71 <= u2 then
        return;
    end;

    debug.profilebegin("update other projectiles");
    local v72 = {};
    local v73 = {};

    for i, v in pairs(u5) do
        local v2 = v.v;
        local v74 = tick() - v.c;
        local v75 = v2 * math.cos(v.rx);
        local v76 = v2 * math.sin(v.rx) * v74 - 23.099999999999994 * v74 ^ 2;
        local v77 = CFrame.new(v.s.p) * CFrame.fromOrientation(0, v.ry, 0) * CFrame.new(0, v76, -(v75 * v74));
        table.insert(v72, i);
        local v78 = CFrame.new(v.l.p, v77.p) * CFrame.new(0, 0, -i.Size.Z / 2);
        table.insert(v73, v78);
        v.l = v77;

        if u3 <= tick() - v.lrT then
            local Ray_new_ret = Ray.new(v.lrP, v77.p - v.lrP);
            local v79, u80 = game.Workspace:FindPartOnRayWithWhitelist(Ray_new_ret, v.wl);
            v.lrP = v77.p;
            v.lrT = tick();

            if v74 >= 5 or v79 then
                renderShotPosition(i, false, u80, v79);
                local v81;

                if v79 and (v79.Parent and v79.Parent.Parent) then
                    v81 = v79.Parent:FindFirstChildOfClass("Humanoid") or v79.Parent.Parent:FindFirstChildOfClass("Humanoid");
                else
                    v81 = nil;
                end;

                if v81 or (foundSentry(v79) or (foundMiniSentry(v79) or (foundArmoredSentry(v79) or (foundDarkMatterSentry(v79) or foundDrone(v79))))) then
                    i:Destroy();
                end;

                u5[i] = nil;
                coroutine.wrap(function() -- Line: 611
                    -- upvalues: u80 (copy), i (copy)
                    if game.Players.LocalPlayer:DistanceFromCharacter(u80) > 125 then
                        i:Destroy();

                        return;
                    end;

                    wait(3);
                    i.Transparency = 1;
                    wait(0.1);
                    i:Destroy();
                end)();
            end;
        end;
    end;

    game.Workspace:BulkMoveTo(v72, v73);
    debug.profileend();
end);
table.freeze(v1);

return v1;