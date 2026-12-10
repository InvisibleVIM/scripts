-- Decompiled with Potassium's decompiler.

Vector3.new();
local NumberValue = Instance.new("NumberValue");
NumberValue.Value = 80;
local NumberValue2 = Instance.new("NumberValue");
NumberValue2.Value = 0;
local NumberValue3 = Instance.new("NumberValue");
NumberValue3.Value = 0;
local NumberValue4 = Instance.new("NumberValue");
NumberValue4.Value = 0;
local Library = require(game.ReplicatedStorage:WaitForChild("Framework"):WaitForChild("Library"));
local u1 = 22;

while not Library.Loaded do
    game:GetService("RunService").Heartbeat:Wait();
end;

local Guns = game.ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Guns");
game.Players.LocalPlayer:GetMouse();
local u2 = Library.Player.Get();
local CurrentCamera = game.Workspace.CurrentCamera;
local Mobile = Library.GUI.Mobile;
local Scope = Library.GUI.Scope;
local Crosshair = Library.GUI.Crosshair;
local Controls = require(Library.Player.Get("Player"):WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls();
local Cameras = require(Library.Player.Get("Player"):WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetCameras();
local u3 = false;
local PlayerOrientationParts = game.Workspace:WaitForChild("__THINGS"):WaitForChild("PlayerOrientationParts");
local u4 = false;
local NumberValue5 = Instance.new("NumberValue");
NumberValue5.Value = 1;
local CFrameValue = Instance.new("CFrameValue");
CFrameValue.Value = CFrame.new();

function Equip(p5)
    -- upvalues: u4 (ref), Library (copy), u3 (ref), Mobile (copy), u2 (copy), Guns (copy), NumberValue2 (copy), NumberValue5 (copy), u1 (ref), CurrentCamera (copy), NumberValue3 (copy), NumberValue4 (copy), NumberValue (copy), Scope (copy), Controls (copy), CFrameValue (copy), PlayerOrientationParts (copy), Cameras (copy), Crosshair (copy)
    local u6 = tick();

    if u4 then
        repeat
            Library.Heartbeat();
        until not u4 or tick() - u6 >= 5;

        if tick() - u6 >= 5 then
            Library.Print("FPC Equip took too long!", true);

            return;
        end;
    end;

    Library.Print(string.format("Starting FPC, Equipped Gun: \'%s\'", p5));
    local u7 = {};
    local u8 = false;
    u3 = false;
    u4 = true;
    Library.GUI.ToggleCursor(false);

    if Library.Variables.Mobile then
        Library.GUI.Mobile.Gui.Enabled = true;
        Mobile.ADS.ImageLabel.ImageColor3 = Color3.fromRGB(0, 0, 0);
    else
        Library.GUI.Mobile.Gui.Enabled = false;
    end;

    local u9 = Library.Directory.Guns[p5];

    if not u9 then
        Library.Print("Could not the directory for that gun!", true);

        return;
    end;

    for _, child in pairs(game.Workspace:WaitForChild("__DEBRIS"):WaitForChild("Guns"):GetChildren()) do
        if child.Name == u2.Name then
            child:Destroy();
        end;
    end;

    local idle = u9.offsets.firstPerson.idle;
    local left = u9.offsets.firstPerson.left;
    local right = u9.offsets.firstPerson.right;
    local fire = u9.offsets.firstPerson.fire;
    local sprint = u9.offsets.firstPerson.sprint;
    local CFrame_new_ret = CFrame.new(0, 0, 0);
    local CFrame_new_ret2 = CFrame.new(0, 0, 0);
    local CFrameValue2 = Instance.new("CFrameValue");
    local CFrameValue3 = Instance.new("CFrameValue");
    CFrameValue3.Value = CFrame.new(0, 0.35, 0) * CFrame.Angles(0.2617993877991494, 0, 0);
    local CFrameValue4 = Instance.new("CFrameValue");
    CFrameValue4.Value = CFrame.new(0, 0, 0);
    local CFrame_new_ret3 = CFrame.new(0, 0, 0);
    local animatedTexture = u9.animatedTexture;
    local u10 = Guns:FindFirstChild(p5):Clone();
    u10:SetPrimaryPartCFrame(Library.Player.Get("Camera").CFrame);
    u10.Name = Library.Player.Get("Name");
    u10.Parent = game.Workspace.__DEBRIS.Guns;
    Library.CollectionService:AddTag(u10.PrimaryPart, "AntiHide");
    local u11 = idle;
    local u12 = false;

    for _, descendant in pairs(u10:GetDescendants()) do
        if descendant.Name == "highlights" then
            Library.GUIFX.Rainbow(descendant, "Color", 0.1);
        end;
    end;

    if u9.gunEffect then
        u9.gunEffect(u10);
    end;

    local Highlight = Instance.new("Highlight");
    Highlight.FillTransparency = 1;
    Highlight.OutlineTransparency = 0.8;
    Highlight.OutlineColor = Color3.fromRGB(37, 37, 37);
    Highlight.DepthMode = Enum.HighlightDepthMode.Occluded;
    Highlight.Adornee = u10;
    Highlight.Parent = u10;
    u10.PrimaryPart:WaitForChild("Right");
    u10.PrimaryPart:WaitForChild("Left");
    local Barrel = u10.PrimaryPart:WaitForChild("Barrel");
    local Barrel2 = u10.PrimaryPart:FindFirstChild("Barrel2");
    local u13 = false;
    Library.Functions.FastTween(CFrameValue3, {
        Value = CFrame.new()
    }, { 0.5, "Back", "Out" });
    Library.Audio.Play(u9.deploySound and (u9.deploySound or 4102527950) or 4102527950, script);
    local u14 = tick();
    local u15 = tick();
    tick();
    local u16 = Library.Player.Get("HumanoidRootPart");
    local u17 = Library.Player.Get("Character");

    local function isPlanted() -- Line: 190
        -- upvalues: u17 (copy), u16 (copy)
        local RaycastParams_new_ret = RaycastParams.new();
        RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Whitelist;
        RaycastParams_new_ret.FilterDescendantsInstances = { game.Workspace:WaitForChild("__MAP") };
        local ModelSize = u17:GetModelSize();
        local v18 = false;

        for i = -1, 1, 0.5 do
            local v19 = i;

            for i2 = -0.5, 0.5, 0.5 do
                local v20;

                if game.Workspace:Raycast(u16.Position, CFrame.new(u16.Position + Vector3.new(v19, 0, i2), u16.Position + Vector3.new(v19, -50, i2)).LookVector * (ModelSize.Y / 2 + 0.1), RaycastParams_new_ret) then
                    v20 = i2;
                    v18 = true;
                else
                    v20 = i2;
                end;
            end;
        end;

        return v18 and true or false;
    end;

    local function setSprintState(p21) -- Line: 219
        -- upvalues: Library (ref), NumberValue2 (ref), NumberValue5 (ref), u3 (ref), u14 (ref), u1 (ref), u9 (copy), u15 (ref)
        if Library.Player.Get("Humanoid").Health <= 0 then
            return;
        end;

        Library.Network.Fire("Change Sprint State", p21);

        if p21 then
            Library.Functions.FastTween(NumberValue2, {
                Value = 10
            }, { 0.1, "Quad", "Out" });
            Library.Functions.FastTween(NumberValue5, {
                Value = 1.25
            }, { 0.2, "Quad", "Out" });
            u3 = true;
            u14 = tick();
            Library.Signal.Fire("Change Max Walkspeed", u1 + (u9.additionalSpeed and u9.additionalSpeed or 0));

            return;
        end;

        Library.Functions.FastTween(NumberValue2, {
            Value = 0
        }, { 0.1, "Quad", "Out" });
        Library.Functions.FastTween(NumberValue5, {
            Value = 3
        }, { 0.1, "Quad", "Out" });
        u15 = tick();
        u3 = false;
        Library.Signal.Fire("Change Max Walkspeed", 17 + (u9.additionalSpeed and u9.additionalSpeed or 0));
    end;

    local u22 = 0;
    local u23 = false;
    local Random_new_ret = Random.new();

    local function Shoot(p24, p25) -- Line: 254
        -- upvalues: Library (ref), u8 (ref), u10 (copy), u12 (ref), u3 (ref), setSprintState (copy), u9 (copy), u22 (ref), u23 (ref), fire (copy), Random_new_ret (copy), CFrameValue2 (copy), idle (ref), Barrel2 (copy), Barrel (copy), CurrentCamera (ref)
        if Library.Player.Get("Humanoid").Health <= 0 or (Library.Variables.HideGun or u8) then
            return;
        end;

        if not u10 or not u10.Parent == game.Workspace.__DEBRIS.Guns then
            return;
        end;

        local RoundType = Library.Shared.getRoundType();

        if RoundType == "Intermission" or RoundType == "Voting" then
            return;
        end;

        if u12 then
            return;
        end;

        if u3 then
            setSprintState(false);
            Library.Heartbeat(5);
        end;

        Library.GUI.ToggleCursor(false);

        if p24 or u9.shotrate >= 0.35 then
            if not (p24 or (u9.shotrate < 0.35 or tick() - u22 >= u9.shotrate)) then
                return;
            end;
        elseif tick() - u22 < u9.shotrate and not u23 then
            u23 = true;
            local v26 = u9.shotrate - (tick() - u22);
            local v27 = tick();

            while tick() - v27 < v26 do
                Library.RenderStepped();
            end;
        elseif u23 then
            return;
        end;

        u22 = tick();
        u23 = false;
        Library.Audio.Play(u9.shootSound and u9.shootSound or 3545263252, script, math.random(95, 105) / 100, u9.shootSound and 0.55 or 0.5, 150);

        if u9.shootEffect then
            u9.shootEffect(u10);
        end;

        local v28 = fire * CFrame.new(0, 0, Random_new_ret:NextNumber(0.072, 0.108));
        local CFrame_Angles = CFrame.Angles;
        local v29 = Random_new_ret:NextNumber(-0.5, 1);
        local math_rad_ret = math.rad(v29);
        local v30 = Random_new_ret:NextNumber(-1, 1);
        local math_rad_ret2 = math.rad(v30);
        local v31 = Random_new_ret:NextNumber(-1, 1);
        local v32 = v28 * CFrame_Angles(math_rad_ret, math_rad_ret2, (math.rad(v31)));
        local v33 = v32:Lerp(CFrameValue2.Value * v32, 0.6);
        local u34 = math.clamp(u9.shotrate * 0.75, 0.12, 0.35) / 1.25;
        local v35 = Library.Functions.FastTween(CFrameValue2, {
            Value = v33
        }, { 0.04, "Linear", "Out" });
        local u36 = nil;
        u36 = v35.Completed:Connect(function(p37) -- Line: 321
            -- upvalues: u36 (ref), Library (ref), CFrameValue2 (ref), u34 (copy)
            u36:Disconnect();

            if p37 ~= Enum.PlaybackState.Completed then
                return;
            end;

            Library.Functions.FastTween(CFrameValue2, {
                Value = CFrame.new(0, 0, 0)
            }, { u34, "Quad", "Out" });
        end);
        local u38 = Library.Player.Get("Camera").CFrame * idle * (p25 and Barrel2 or Barrel).CFrame;
        coroutine.wrap(function() -- Line: 336
            -- upvalues: Library (ref), CurrentCamera (ref), u38 (copy)
            local v39 = Library.Functions.GenerateUID();
            local v40 = { game.Workspace:WaitForChild("__MAP") };
            local v41 = CurrentCamera:ViewportPointToRay(CurrentCamera.ViewportSize.X / 2, CurrentCamera.ViewportSize.Y / 2, 0);
            local Ray_new_ret = Ray.new(v41.Origin, v41.Direction * 2500);
            local _, v42 = game.Workspace:FindPartOnRayWithWhitelist(Ray_new_ret, v40);
            local CFrame_new_ret4 = CFrame.new(u38.p, v42);
            Library.Projectiles.Fire(Library.Player.Get("Player"), CFrame_new_ret4, v39, math.floor(game.Workspace.DistributedGameTime), true);
            Library.Network.Fire("New Projectile", u38, v39, (math.floor(game.Workspace.DistributedGameTime)));
        end)();
    end;

    local u43 = false;

    local function cleanup() -- Line: 364
        -- upvalues: u8 (ref), u43 (ref), u12 (ref), Library (ref), u7 (copy), u10 (copy), NumberValue2 (ref), NumberValue3 (ref), NumberValue4 (ref), NumberValue (ref), CurrentCamera (ref), u4 (ref), Scope (ref)
        u8 = true;
        u43 = false;

        if u12 then
            return;
        end;

        u12 = true;
        Library.RunService:UnbindFromRenderStep("UpdateGun");
        Library.Print(string.format("Cleaning up %s connections", (tostring(#u7))));
        Library.ContextActionService:UnbindAction("Sprint");

        for i, v in pairs(u7) do
            if v and v.Disconnect then
                v:Disconnect();
                u7[i] = nil;
            end;
        end;

        if #u7 == 0 then
            Library.Print("Successfully cleaned connections!");
        else
            Library.Print("Failed to clean connections!", true);
        end;

        if u10 then
            u10:Destroy();
        end;

        NumberValue2.Value = 0;
        NumberValue3.Value = 0;
        NumberValue4.Value = 0;
        NumberValue.Value = 80;
        CurrentCamera.FieldOfView = 80;
        u4 = false;
        Scope.Gui.Enabled = false;
    end;

    local u44 = 0;
    local u45 = tick();
    local _ = CurrentCamera.CFrame.p;
    local u46 = true;
    Library.RunService:BindToRenderStep("UpdateGun", Enum.RenderPriority.Camera.Value, function(p47) -- Line: 430
        -- upvalues: Library (ref), Controls (ref), u46 (ref), CFrameValue4 (copy), u10 (copy), idle (ref), CFrameValue3 (copy), CFrame_new_ret2 (ref), CFrame_new_ret (ref), CFrameValue2 (copy), CFrameValue (ref), CFrame_new_ret3 (ref), cleanup (copy), PlayerOrientationParts (ref), u2 (ref), CurrentCamera (ref), u3 (ref), sprint (copy), left (copy), right (copy), u11 (copy), NumberValue (ref), NumberValue2 (ref), NumberValue3 (ref), NumberValue4 (ref), u44 (ref), NumberValue5 (ref), u45 (ref), animatedTexture (copy), u6 (copy)
        local v48 = not Library.Variables.Console and Controls:GetMoveVector() or Library.Variables.ControllerMoveVector;
        local MouseDelta = Library.UserInputService:GetMouseDelta();

        if Library.Variables.HideGun then
            if u46 then
                u46 = false;
                Library.Functions.FastTween(CFrameValue4, {
                    Value = CFrame.new(0.15, -3.5, 2.5) * CFrame.Angles(0.4363323129985824, 0, 0)
                }, { 0.2, "Quad", "Out" });
            end;
        elseif not u46 then
            u46 = true;
            Library.Functions.FastTween(CFrameValue4, {
                Value = CFrame.new(0, 0, 0)
            }, { 0.15, "Sine", "Out" });
        end;

        u10:SetPrimaryPartCFrame(Library.Player.Get("Camera").CFrame * idle * CFrameValue3.Value * CFrame_new_ret2 * CFrame_new_ret * CFrameValue2.Value * CFrameValue.Value * CFrameValue4.Value * CFrame_new_ret3);
        CFrame_new_ret = CFrame_new_ret:Lerp(CFrame.new(math.clamp(MouseDelta.X / 100, -0.25, 0.25), 0, 0), 10 * p47);

        if Library.Player.Get("Humanoid").Health <= 0 then
            cleanup();

            return;
        end;

        if PlayerOrientationParts:FindFirstChild(u2.Name) then
            local v49, _, _ = CurrentCamera.CFrame:ToOrientation();
            game.Workspace.__THINGS.PlayerOrientationParts:FindFirstChild(u2.Name).CFrame = CFrame.Angles(v49, 0, 0);
        end;

        if u3 then
            idle = idle:Lerp(sprint, 10 * p47);
        elseif v48.X < -0.5 then
            idle = idle:Lerp(left, 10 * p47);
        elseif v48.X > 0.5 then
            idle = idle:Lerp(right, 10 * p47);
        else
            idle = idle:Lerp(u11, 10 * p47);
        end;

        CurrentCamera.FieldOfView = NumberValue.Value + NumberValue2.Value + NumberValue3.Value + NumberValue4.Value;

        if v48.Magnitude > 0.1 then
            CFrame_new_ret2 = CFrame.new(math.cos(u44 * 10) / 35 / NumberValue5.Value, math.cos(u44 * 20) / 35 / NumberValue5.Value, 0);
            u44 = u44 + p47;
        else
            CFrame_new_ret2 = CFrame_new_ret2:Lerp(CFrame.new(0, 0, 0), 25 * p47);
        end;

        if tick() - u45 >= 0.25 then
            u45 = tick();

            for _, v in pairs(game.Players:GetPlayers()) do
                if v ~= u2 and (v and (v.Character and (v.Character:FindFirstChild("HumanoidRootPart") and (v.Character:FindFirstChild("Head") and (v.Character.HumanoidRootPart.Size.Magnitude >= 5 or (v.Character.Head.Size.Magnitude >= 25 or v.Character:FindFirstChild("Hitbox") and v.Character.Hitbox.Size.Magnitude >= 25)))))) then
                    cleanup();
                end;
            end;
        end;

        if animatedTexture and u10:FindFirstChild("effect") then
            local v50 = tick() - u6;
            local math_max_ret = math.max(v50, 0.001);
            local math_sin_ret = math.sin(math_max_ret / 2);
            local math_clamp_ret = math.clamp(math_sin_ret, 0, 1);
            local math_sin_ret2 = math.sin(math_max_ret / 3);
            math.clamp(math_sin_ret2, 0, 1);

            for _, child in pairs(u10:GetChildren()) do
                if child.Name == "effect" then
                    local v51 = child;

                    for _, child2 in ipairs(child:GetChildren()) do
                        if child2.ClassName == "Texture" then
                            if child2.Name == "1" then
                                child2.OffsetStudsU = math_max_ret / 3.25;
                                child2.OffsetStudsV = -(math_max_ret / -3.5);
                                child2.Transparency = math_clamp_ret * 0.1 + 0.2;
                            elseif child2.Name == "2" then
                                child2.OffsetStudsU = -(math_max_ret / 1.35);
                                child2.OffsetStudsV = math_max_ret / 2.5;
                                child2.Transparency = math_clamp_ret * -0.2 + 0.35;
                            elseif child2.Name == "3" then
                                child2.OffsetStudsU = -(math_max_ret / 3);
                                child2.OffsetStudsV = math_max_ret / 5;
                                child2.Transparency = 0.9;
                            end;
                        end;
                    end;

                    if Library.Variables.Killstreak then
                        v51.Color = Color3.fromRGB(182, 34, 255):Lerp(Color3.fromRGB(243, 156, 18), (math.clamp(Library.Variables.Killstreak / 10, 0, 1)));
                    end;
                end;
            end;
        end;
    end);
    local u52 = false;
    local u53 = 1;
    table.insert(u7, Library.UserInputService.InputBegan:Connect(function(p54, p55) -- Line: 565
        -- upvalues: Library (ref), u52 (ref), u43 (ref), u9 (copy), Shoot (copy), u53 (ref), u3 (ref), NumberValue (ref), Cameras (ref), CFrame_new_ret3 (ref), Crosshair (ref), Scope (ref)
        if p55 then
            return;
        end;

        if Library.Variables.HideGun then
            return;
        end;

        if p54.UserInputType == Enum.UserInputType.MouseButton1 or p54.KeyCode == Enum.KeyCode.ButtonR2 then
            if u52 then
                return;
            end;

            u43 = true;

            if u9.burst then
                u52 = true;

                for i = 1, u9.burstAmount do
                    if u9.doubleShot then
                        Shoot(true);

                        if u9.doubleShotDelay then
                            Library.Functions.Wait(u9.doubleShotDelay);
                        end;

                        Shoot(true, true);
                    else
                        Shoot(true);
                    end;

                    Library.Functions.Wait(u9.shotrate);
                    local _ = i;
                end;

                Library.Functions.Wait(u9.shotrate);

                if u9.burstDelay then
                    Library.Functions.Wait(u9.burstDelay);
                end;

                u52 = false;
            elseif u9.automatic then
                u52 = true;

                repeat
                    if true then
                        if u9.doubleShot then
                            if u53 == 1 then
                                Shoot(true);
                                u53 = 2;
                            else
                                Shoot(true, true);
                                u53 = 1;
                            end;
                        else
                            Shoot(true);
                        end;
                    end;

                    Library.Functions.Wait(u9.shotrate);
                until not u43 or u3;

                u52 = false;
            else
                u52 = true;

                if u9.doubleShot then
                    if u53 == 1 then
                        Shoot(false);
                        u53 = 2;
                    else
                        Shoot(false, true);
                        u53 = 1;
                    end;
                else
                    Shoot();
                end;

                u52 = false;
            end;
        end;

        if (p54.UserInputType == Enum.UserInputType.MouseButton2 or (p54.KeyCode == Enum.KeyCode.Q or p54.KeyCode == Enum.KeyCode.ButtonL2)) and Library.Player.Get("Humanoid").Health > 0 then
            Library.Functions.FastTween(NumberValue, {
                Value = 55 / u9.zoomAmount
            }, { 0.1, "Quad", "Out" });
            Library.UserInputService.MouseDeltaSensitivity = 0.65 / u9.zoomAmount;

            if Library.Variables.Console and Cameras.activeCameraController then
                Cameras.activeCameraController.maxSpeed = 6 / (u9.zoomAmount * 2);
            end;

            if u9.zoomAmount >= 2 then
                Library.Audio.Play(5732455840, script, 1, 0.5);
                CFrame_new_ret3 = CFrame.new(0, 100, 0);
                Crosshair.Gui.Enabled = false;
                Scope.Gui.Enabled = true;
                Scope.Frame.blur.ImageTransparency = 0.65;
                Scope.Frame.Size = UDim2.new(1, 150, 1, 150);
                Library.Functions.FastTween(Scope.Frame, {
                    Size = UDim2.new(0.5, 150, 0.5, 150)
                }, { 0.13, "Sine", "Out" });
                Library.Functions.FastTween(Scope.Frame.blur, {
                    ImageTransparency = 1
                }, { 1, "Quad", "InOut" });

                for _, v in pairs(Library.Variables.ScopeUIToHide) do
                    local v56 = Library.GUI[v];

                    if v56 then
                        Library.Variables.ScopeUICache[v] = v56.Gui.Enabled;
                        v56.Gui.Enabled = false;
                    end;
                end;
            end;
        end;
    end));
    table.insert(u7, Library.UserInputService.InputEnded:Connect(function(p57, p58) -- Line: 691
        -- upvalues: u43 (ref), Library (ref), NumberValue (ref), Cameras (ref), u9 (copy), CFrame_new_ret3 (ref), Crosshair (ref), Scope (ref)
        if p58 then
            return;
        end;

        if p57.UserInputType == Enum.UserInputType.MouseButton1 or p57.KeyCode == Enum.KeyCode.ButtonR2 then
            u43 = false;
        end;

        if p57.UserInputType == Enum.UserInputType.MouseButton2 or (p57.KeyCode == Enum.KeyCode.Q or p57.KeyCode == Enum.KeyCode.ButtonL2) then
            Library.Functions.FastTween(NumberValue, {
                Value = 80
            }, { 0.15, "Linear", "Out" });
            Library.UserInputService.MouseDeltaSensitivity = 1;

            if Library.Variables.Console and Cameras.activeCameraController then
                Cameras.activeCameraController.maxSpeed = 6;
            end;

            if u9.zoomAmount >= 2 then
                Library.Audio.Play(5732456046, script, 1, 0.5);
                CFrame_new_ret3 = CFrame.new(0, 0, 0);
                Crosshair.Gui.Enabled = true;
                Scope.Gui.Enabled = false;

                for _, v in pairs(Library.Variables.ScopeUIToHide) do
                    local v59 = Library.GUI[v];

                    if v59 and Library.Variables.ScopeUICache[v] then
                        v59.Gui.Enabled = Library.Variables.ScopeUICache[v];
                    end;
                end;
            end;
        end;
    end));
    local u60 = false;
    table.insert(u7, Mobile.Shoot.MouseButton1Down:Connect(function() -- Line: 731
        -- upvalues: u52 (ref), u12 (ref), u60 (ref), u9 (copy), Shoot (copy), Library (ref), u53 (ref), u3 (ref)
        tick();

        if u52 then
            return;
        end;

        if u12 then
            return;
        end;

        u60 = true;

        if u52 then
            return;
        end;

        if u9.burst then
            u52 = true;

            for i = 1, u9.burstAmount do
                if u9.doubleShot then
                    Shoot(true);

                    if u9.doubleShotDelay then
                        Library.Functions.Wait(u9.doubleShotDelay);
                    end;

                    Shoot(true, true);
                else
                    Shoot(true);
                end;

                Library.Functions.Wait(u9.shotrate);
                local _ = i;
            end;

            Library.Functions.Wait(u9.shotrate);

            if u9.burstDelay then
                Library.Functions.Wait(u9.burstDelay);
            end;

            u52 = false;

            return;
        end;

        if u9.automatic then
            u52 = true;

            if u60 then
                repeat
                    if true then
                        if u9.doubleShot then
                            if u53 == 1 then
                                Shoot(true);
                                u53 = 2;
                            else
                                Shoot(true, true);
                                u53 = 1;
                            end;
                        else
                            Shoot(true);
                        end;
                    end;

                    Library.Functions.Wait(u9.shotrate);
                until not u60 or (u3 or u12);
            end;

            u52 = false;

            return;
        end;

        u52 = true;

        if u60 then
            repeat
                if true then
                    if u9.doubleShot then
                        if u53 == 1 then
                            Shoot(true);
                            u53 = 2;
                        else
                            Shoot(true, true);
                            u53 = 1;
                        end;
                    else
                        Shoot(true);
                    end;
                end;

                Library.Functions.Wait(u9.shotrate * 1.5);
            until not u60 or u3;
        end;

        u52 = false;
    end));
    table.insert(u7, Mobile.Shoot.MouseButton1Up:Connect(function() -- Line: 826
        -- upvalues: u60 (ref)
        u60 = false;
    end));
    table.insert(u7, Mobile.Shoot.MouseLeave:Connect(function() -- Line: 830
        -- upvalues: u60 (ref)
        u60 = false;
    end));
    local u61 = false;
    table.insert(u7, Mobile.ADS.MouseButton1Down:Connect(function() -- Line: 836
        -- upvalues: u61 (ref), Library (ref), NumberValue (ref), u9 (copy), Mobile (ref), CFrame_new_ret3 (ref), Crosshair (ref), Scope (ref)
        u61 = not u61;

        if u61 then
            Library.Functions.FastTween(NumberValue, {
                Value = 55 / u9.zoomAmount
            }, { 0.1, "Quad", "Out" });
            Library.UserInputService.MouseDeltaSensitivity = (Library.Variables.Console and 0.35 or 0.65) / u9.zoomAmount;
            Mobile.ADS.ImageLabel.ImageColor3 = Color3.fromRGB(255, 0, 0);

            if u9.zoomAmount >= 2 then
                Library.Audio.Play(5732455840, script, 1, 0.5);
                CFrame_new_ret3 = CFrame.new(0, 100, 0);
                Crosshair.Gui.Enabled = false;
                Scope.Gui.Enabled = true;
                Scope.Frame.blur.ImageTransparency = 0.65;
                Scope.Frame.Size = UDim2.new(1, 150, 1, 150);
                Library.Functions.FastTween(Scope.Frame, {
                    Size = UDim2.new(0.5, 150, 0.5, 150)
                }, { 0.13, "Sine", "Out" });
                Library.Functions.FastTween(Scope.Frame.blur, {
                    ImageTransparency = 1
                }, { 1, "Quad", "InOut" });

                for _, v in pairs(Library.Variables.ScopeUIToHide) do
                    local v62 = Library.GUI[v];

                    if v62 then
                        Library.Variables.ScopeUICache[v] = v62.Gui.Enabled;
                        v62.Gui.Enabled = false;
                    end;
                end;
            end;
        else
            Library.Functions.FastTween(NumberValue, {
                Value = 80
            }, { 0.15, "Linear", "Out" });
            Library.UserInputService.MouseDeltaSensitivity = Library.Variables.Console and 0.5 or 1;
            Mobile.ADS.ImageLabel.ImageColor3 = Color3.fromRGB(0, 0, 0);

            if u9.zoomAmount >= 2 then
                Library.Audio.Play(5732456046, script, 1, 0.5);
                CFrame_new_ret3 = CFrame.new(0, 0, 0);
                Crosshair.Gui.Enabled = true;
                Scope.Gui.Enabled = false;

                for _, v in pairs(Library.Variables.ScopeUIToHide) do
                    local v63 = Library.GUI[v];

                    if v63 and Library.Variables.ScopeUICache[v] then
                        v63.Gui.Enabled = Library.Variables.ScopeUICache[v];
                    end;
                end;
            end;
        end;
    end));
    Library.ContextActionService:BindAction("Sprint", function(p64, p65, p66) -- Line: 897
        -- upvalues: setSprintState (copy), u3 (ref), u13 (ref)
        if p66.KeyCode == Enum.KeyCode.ButtonL3 then
            if p65 == Enum.UserInputState.Begin then
                setSprintState(not u3);
            end;

            return;
        end;

        if p65 ~= Enum.UserInputState.Begin then
            if p65 == Enum.UserInputState.End then
                setSprintState(false);
                u13 = false;
            end;

            return;
        end;

        setSprintState(true);
        u13 = true;
    end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonL3);
    table.insert(u7, u2.CharacterRemoving:Connect(function() -- Line: 917
        -- upvalues: cleanup (copy)
        cleanup();
    end));
    table.insert(u7, u2.CharacterAdded:Connect(function() -- Line: 921
        -- upvalues: cleanup (copy)
        cleanup();
    end));
    local Died = Library.Player.Get("Humanoid").Died;
    table.insert(u7, Died:Connect(function() -- Line: 925
        -- upvalues: cleanup (copy)
        cleanup();
    end));
    local v67 = Library.Signal.Fired("Stop Sprinting");
    table.insert(u7, v67:Connect(function() -- Line: 929
        -- upvalues: Library (ref), setSprintState (copy)
        if not Library.Variables.Mobile then
            setSprintState(false);
        end;
    end));
    local v68 = Library.Signal.Fired("Do Dash");
    table.insert(u7, v68:Connect(function() -- Line: 935
        -- upvalues: cleanup (copy)
        cleanup();
    end));
    Library.Signal.Fire("Gun Equipped", u2, p5);
    Library.Network.Fire("Check If Player Owns Gun", p5);

    if u2.Name == "Player1" or u2.Name == "Player2" then
        u1 = 75;
    end;

    if Library.Variables.Mobile then
        Library.Signal.Fire("Change Max Walkspeed", u1 + (u9.additionalSpeed and u9.additionalSpeed or 0));
    else
        Library.Signal.Fire("Change Max Walkspeed", 17 + (u9.additionalSpeed and u9.additionalSpeed or 0));
    end;

    Library.Functions.FastTween(NumberValue, {
        Value = 80
    }, { 0.05, "Linear", "Out" });
    Library.UserInputService.MouseDeltaSensitivity = 1;

    if Library.Variables.Console then
        Library.UserInputService.MouseIconEnabled = false;
    end;
end;

Library.Signal.Fired("Change Boost FOV"):Connect(function(p69, p70) -- Line: 969
    -- upvalues: Library (copy), NumberValue3 (copy)
    if p69 then
        Library.Functions.FastTween(NumberValue3, {
            Value = p70
        }, { 0.30000000000000004, "Quad", "Out" });

        return;
    end;

    Library.Functions.FastTween(NumberValue3, {
        Value = 0
    }, { 0.6000000000000001, "Quad", "Out" });
end);
Library.Signal.Fired("Change Hop Boost FOV"):Connect(function(p71, p72) -- Line: 978
    -- upvalues: Library (copy), NumberValue4 (copy)
    if p71 then
        Library.Functions.FastTween(NumberValue4, {
            Value = p72
        }, { 0.30000000000000004, "Quad", "Out" });

        return;
    end;

    Library.Functions.FastTween(NumberValue4, {
        Value = 0
    }, { 0.6000000000000001, "Quad", "Out" });
end);
Library.Signal.Fired("Bhop Gun Animation"):Connect(function(p73) -- Line: 987
    -- upvalues: Library (copy), CFrameValue (copy)
    local v74 = p73 or 0.25;
    local v75 = 0.1 + v74 / 50;
    Library.Functions.FastTween(CFrameValue, {
        Value = CFrame.new(0, -v74, 0)
    }, { v75, "Quad", "Out" });
    Library.Functions.Wait(v75);
    Library.Functions.FastTween(CFrameValue, {
        Value = CFrame.new(0, 0, 0)
    }, { 1, "Quad", "Out" });
end);
local u76 = false;

function DoesOwnGun(p77)
    -- upvalues: Library (copy)
    local v78 = Library.Save.Get();

    if v78 and v78.Guns then
        for _, v in pairs(v78.Guns) do
            if v.n == p77 then
                return true;
            end;
        end;

        return false;
    end;

    Library.Print("Failed to get stats", true);
end;

Library.Signal.Fired("Equip Gun"):Connect(function(p79) -- Line: 1025
    -- upvalues: u76 (ref), Library (copy)
    if u76 then
        return;
    end;

    local v80 = not DoesOwnGun(p79) and "1" or p79;
    u76 = true;
    Equip(v80);
    Library.Functions.Wait(1);
    u76 = false;
end);