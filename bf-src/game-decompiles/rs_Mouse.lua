-- Decompiled with Potassium's decompiler.

local LocalPlayer = game.Players.LocalPlayer;
local workspace_CurrentCamera = workspace.CurrentCamera;
local u1;

if LocalPlayer then
    u1 = LocalPlayer:GetMouse() or nil;
else
    u1 = nil;
end;

if u1 then
    u1.TargetFilter = workspace._WorldOrigin;
end;

local UserInputService = game:GetService("UserInputService");

local function mobile() -- Line: 29
    -- upvalues: UserInputService (copy)
    return UserInputService.TouchEnabled and not UserInputService.MouseEnabled;
end;

local CFrame_Angles_ret = CFrame.Angles(0, 3.141592653589793, 0);
local u2;

if LocalPlayer then
    u2 = UserInputService.TouchEnabled and not UserInputService.MouseEnabled;
else
    u2 = false;
end;

local u3;

if LocalPlayer then
    local ViewportSize = workspace_CurrentCamera.ViewportSize;
    u3 = {
        Target = nil,
        IsUsingGamepad = false,
        X = ViewportSize.X / 2,
        Y = ViewportSize.Y / 2 - 75,
        Hit = CFrame.new(),
        TargetFilter = { LocalPlayer.Character, workspace._WorldOrigin },
        isMobile = u2
    };
    local Gamepad1 = Enum.UserInputType.Gamepad1;
    local Gamepad2 = Enum.UserInputType.Gamepad2;
    local Gamepad3 = Enum.UserInputType.Gamepad3;
    UserInputService.InputBegan:Connect(function(p4) -- Line: 50
        -- upvalues: Gamepad1 (copy), Gamepad2 (copy), Gamepad3 (copy), u3 (ref)
        local UserInputType = p4.UserInputType;

        if UserInputType == Gamepad1 or (UserInputType == Gamepad2 or UserInputType == Gamepad3) then
            u3.IsUsingGamepad = UserInputType;

            return;
        end;

        u3.IsUsingGamepad = false;
    end);
    LocalPlayer.CharacterAdded:Connect(function(p5) -- Line: 58
        -- upvalues: u3 (ref)
        u3.TargetFilter = { p5, workspace._WorldOrigin };
    end);

    local function onChange(p6) -- Line: 61
        -- upvalues: u2 (copy), u3 (ref), workspace_CurrentCamera (copy)
        if u2 then
            if require(game.ReplicatedStorage.Global).Shiftlock then
                u3.X = workspace_CurrentCamera.ViewportSize.X / 2;
                u3.Y = workspace_CurrentCamera.ViewportSize.Y / 2 - 75;

                return;
            end;

            if p6 then
                if typeof(p6) == "Vector2" then
                    u3.X = p6.X;
                    u3.Y = p6.Y;

                    return;
                end;

                u3.X = p6.Position.X;
                u3.Y = p6.Position.Y;
            end;
        end;
    end;

    setmetatable(u3, {
        __index = function(p7, p8) -- Line: 79, Name: __index
            -- upvalues: onChange (copy), u3 (ref), u1 (copy)
            if p8 == "X" then
                if require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse then
                    onChange(require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse);
                end;

                return rawget(u3, p8);
            end;

            local u9 = u1[p8];

            return typeof(u9) == "function" and function(p10, ...) -- Line: 89
                -- upvalues: u9 (copy), u1 (ref)
                return u9(u1, ...);
            end or u9;
        end
    });
    local u15 = u2 and function(p11) -- Line: 100, Name: GetRayFromMousePoint
        -- upvalues: workspace_CurrentCamera (copy), u3 (ref)
        local v12 = workspace_CurrentCamera:ScreenPointToRay(u3.X, u3.Y, p11);

        return Ray.new(workspace_CurrentCamera.CoordinateFrame.p, v12.Origin + v12.Direction - workspace_CurrentCamera.CoordinateFrame.p);
    end or function(p13) -- Line: 106, Name: GetRayFromMousePoint
        -- upvalues: workspace_CurrentCamera (copy), u1 (copy)
        local v14 = workspace_CurrentCamera:ScreenPointToRay(u1.X, u1.Y, p13);

        return Ray.new(workspace_CurrentCamera.CoordinateFrame.p, v14.Origin + v14.Direction - workspace_CurrentCamera.CoordinateFrame.p);
    end;
    local u16 = nil;
    local u17 = nil;
    game:GetService("UserInputService").InputBegan:connect(function(u18, p19) -- Line: 118
        -- upvalues: u16 (ref), u17 (ref), onChange (copy)
        if require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse or p19 then
            return;
        end;

        if u16 and (u17.UserInputState == Enum.UserInputState.End or u17.UserInputState == Enum.UserInputState.Cancel) then
            u16:Disconnect();
            u16 = nil;
        end;

        if p19 or u16 then
            return;
        end;

        if u18.UserInputType == Enum.UserInputType.Touch then
            u17 = u18;
            u16 = u18.Changed:Connect(function(p20) -- Line: 139
                -- upvalues: u18 (copy), u16 (ref), onChange (ref)
                if require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse then
                    return;
                end;

                if u18.UserInputState ~= Enum.UserInputState.End and u18.UserInputState ~= Enum.UserInputState.Cancel then
                    if p20 == "Position" then
                        onChange(u18);
                    end;

                    return;
                end;

                u16:Disconnect();
                u16 = nil;
            end);
            onChange(u18);
        end;
    end);

    local function u25() -- Line: 165
        -- upvalues: LocalPlayer (copy)
        local v21 = LocalPlayer;
        local Position = v21.Character:GetPivot().Position;
        local v22 = (1 / 0);
        local v23 = nil;
        local v24 = nil;

        for _, v in pairs(game.Players:GetPlayers()) do
            if v ~= v21 then
                local Position2 = v.Character:GetPivot().Position;

                if v.Character and (Position2 - Position).Magnitude < v22 then
                    v24 = v.Character.HumanoidRootPart;
                    v23 = Position2;
                end;
            end;
        end;

        return v23, v24;
    end;

    local function updateMouse() -- Line: 182
        -- upvalues: LocalPlayer (copy), u25 (copy), u3 (ref), workspace_CurrentCamera (copy), CFrame_Angles_ret (copy), u15 (ref)
        if LocalPlayer:GetAttribute("AAIM") then
            local _ = LocalPlayer.Character:GetPivot().Position;
            local v26, v27 = u25();
            u3.Hit = CFrame.new(v26, workspace_CurrentCamera.CoordinateFrame.p) * CFrame_Angles_ret;
            u3.Target = v27;

            return;
        end;

        local v28 = u15(9999);
        local v29, v30, _ = workspace:FindPartOnRayWithIgnoreList(v28, u3.TargetFilter);
        u3.Hit = CFrame.new(v30, workspace_CurrentCamera.CoordinateFrame.p) * CFrame_Angles_ret;

        if v29 then
            local Parent = v29.Parent;

            if Parent.Parent.Name == "DragonHitboxesClient" then
                local Value = Parent.Object.Value;

                if Value and Value.Character then
                    v29 = Value.Character:FindFirstChild("HumanoidRootPart");
                end;
            end;
        end;

        u3.Target = v29;
    end;

    if not u2 then
        u1.Move:Connect(function() -- Line: 212
            -- upvalues: updateMouse (copy)
            updateMouse();
        end);
    end;

    local function _() -- Line: 217
        -- upvalues: u2 (copy), onChange (copy), UserInputService (copy), u1 (copy), updateMouse (copy)
        local success, result = pcall(function() -- Line: 218
            -- upvalues: u2 (ref), onChange (ref), UserInputService (ref), u1 (ref), updateMouse (ref)
            while task.wait() do
                if u2 then
                    local CurrentTouchObjectForMouse = require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse;

                    if CurrentTouchObjectForMouse then
                        onChange(CurrentTouchObjectForMouse);
                    else
                        local v31 = UserInputService.MouseEnabled and Vector2.new(u1.X, u1.Y);
                        onChange(v31);
                    end;
                end;

                updateMouse();
            end;
        end);

        if not success then
            print(result);
        end;
    end;

    require(game.ReplicatedStorage.Global).updateMouseWrapper = function() -- Line: 236
        -- upvalues: u2 (copy), onChange (copy), UserInputService (copy), u1 (copy), updateMouse (copy)
        if u2 then
            local CurrentTouchObjectForMouse = require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse;

            if CurrentTouchObjectForMouse then
                onChange(CurrentTouchObjectForMouse);
            else
                local v32 = UserInputService.MouseEnabled and Vector2.new(u1.X, u1.Y);
                onChange(v32);
            end;
        end;

        updateMouse();
    end;

    task.spawn(function() -- Line: 248
        -- upvalues: u2 (copy), onChange (copy), UserInputService (copy), u1 (copy), updateMouse (copy)
        while true do
            local success, result = pcall(function() -- Line: 218
                -- upvalues: u2 (ref), onChange (ref), UserInputService (ref), u1 (ref), updateMouse (ref)
                while task.wait() do
                    if u2 then
                        local CurrentTouchObjectForMouse = require(game.ReplicatedStorage.Global).CurrentTouchObjectForMouse;

                        if CurrentTouchObjectForMouse then
                            onChange(CurrentTouchObjectForMouse);
                        else
                            local v33 = UserInputService.MouseEnabled and Vector2.new(u1.X, u1.Y);
                            onChange(v33);
                        end;
                    end;

                    updateMouse();
                end;
            end);

            if not success then
                print(result);
            end;

            task.wait();
        end;
    end);
end;

return u3;