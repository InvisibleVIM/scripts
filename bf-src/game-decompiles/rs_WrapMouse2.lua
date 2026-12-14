-- Decompiled with Potassium's decompiler.

local Players = game:GetService("Players");
local UserInputService = game:GetService("UserInputService");
local RunService = game:GetService("RunService");
local _ = Players.LocalPlayer;
local workspace_CurrentCamera = workspace.CurrentCamera;
local CFrame_Angles_ret = CFrame.Angles(0, 3.141592653589793, 0);

return function() -- Line: 10, Name: WrapMouse
    -- upvalues: workspace_CurrentCamera (copy), UserInputService (copy), CFrame_Angles_ret (copy), RunService (copy)
    local ViewportSize = workspace_CurrentCamera.ViewportSize;
    local u1 = {
        Target = nil,
        X = ViewportSize.X / 2,
        Y = ViewportSize.Y / 2,
        Hit = CFrame.new(),
        TargetFilter = { workspace.Map }
    };

    local function GetRayFromScreenPoint(p2, p3, p4) -- Line: 21
        -- upvalues: workspace_CurrentCamera (ref)
        local v5 = workspace_CurrentCamera:ViewportPointToRay(p3, p4, p2);

        return Ray.new(workspace_CurrentCamera.CFrame.Position, v5.Origin + v5.Direction - workspace_CurrentCamera.CFrame.Position);
    end;

    local function computeXYFromState() -- Line: 27
        -- upvalues: u1 (copy), workspace_CurrentCamera (ref), UserInputService (ref)
        if require(game.ReplicatedStorage.Global).Shiftlock then
            u1.X = workspace_CurrentCamera.ViewportSize.X / 2;
            u1.Y = workspace_CurrentCamera.ViewportSize.Y / 2 - 36;

            return;
        end;

        if UserInputService.TouchEnabled and (not UserInputService.MouseEnabled and u1._lastTouchPos) then
            u1.X = u1._lastTouchPos.X;
            u1.Y = u1._lastTouchPos.Y;

            return;
        end;

        if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
            local ViewportSize2 = workspace_CurrentCamera.ViewportSize;
            u1.X = ViewportSize2.X * 0.5;
            u1.Y = ViewportSize2.Y * 0.5;

            return;
        end;

        local MouseLocation = UserInputService:GetMouseLocation();
        u1.X = MouseLocation.X;
        u1.Y = MouseLocation.Y;
    end;

    local function updateRay() -- Line: 57
        -- upvalues: computeXYFromState (copy), u1 (copy), workspace_CurrentCamera (ref), CFrame_Angles_ret (ref)
        computeXYFromState();
        local v6 = workspace_CurrentCamera:ViewportPointToRay(u1.X, u1.Y, 999);
        local Ray_new_ret = Ray.new(workspace_CurrentCamera.CFrame.Position, v6.Origin + v6.Direction - workspace_CurrentCamera.CFrame.Position);
        local v7, v8 = workspace:FindPartOnRayWithWhitelist(Ray_new_ret, u1.TargetFilter);
        u1.Target = v7;
        u1.Hit = CFrame.new(v8, workspace_CurrentCamera.CFrame.Position) * CFrame_Angles_ret;
    end;

    local u24 = {
        [#u24 + 1] = UserInputService.TouchStarted:Connect(function(p9) -- Line: 70
            -- upvalues: u1 (copy), computeXYFromState (copy), workspace_CurrentCamera (ref), CFrame_Angles_ret (ref)
            u1._lastTouchPos = p9.Position;
            computeXYFromState();
            local v10 = workspace_CurrentCamera:ViewportPointToRay(u1.X, u1.Y, 999);
            local Ray_new_ret = Ray.new(workspace_CurrentCamera.CFrame.Position, v10.Origin + v10.Direction - workspace_CurrentCamera.CFrame.Position);
            local v11, v12 = workspace:FindPartOnRayWithWhitelist(Ray_new_ret, u1.TargetFilter);
            u1.Target = v11;
            u1.Hit = CFrame.new(v12, workspace_CurrentCamera.CFrame.Position) * CFrame_Angles_ret;
        end),
        [#u24 + 1] = UserInputService.TouchMoved:Connect(function(p13) -- Line: 75
            -- upvalues: u1 (copy), computeXYFromState (copy), workspace_CurrentCamera (ref), CFrame_Angles_ret (ref)
            u1._lastTouchPos = p13.Position;
            computeXYFromState();
            local v14 = workspace_CurrentCamera:ViewportPointToRay(u1.X, u1.Y, 999);
            local Ray_new_ret = Ray.new(workspace_CurrentCamera.CFrame.Position, v14.Origin + v14.Direction - workspace_CurrentCamera.CFrame.Position);
            local v15, v16 = workspace:FindPartOnRayWithWhitelist(Ray_new_ret, u1.TargetFilter);
            u1.Target = v15;
            u1.Hit = CFrame.new(v16, workspace_CurrentCamera.CFrame.Position) * CFrame_Angles_ret;
        end),
        [#u24 + 1] = UserInputService.InputChanged:Connect(function(p17) -- Line: 81
            -- upvalues: computeXYFromState (copy), u1 (copy), workspace_CurrentCamera (ref), CFrame_Angles_ret (ref)
            if p17.UserInputType == Enum.UserInputType.MouseMovement then
                computeXYFromState();
                local v18 = workspace_CurrentCamera:ViewportPointToRay(u1.X, u1.Y, 999);
                local Ray_new_ret = Ray.new(workspace_CurrentCamera.CFrame.Position, v18.Origin + v18.Direction - workspace_CurrentCamera.CFrame.Position);
                local v19, v20 = workspace:FindPartOnRayWithWhitelist(Ray_new_ret, u1.TargetFilter);
                u1.Target = v19;
                u1.Hit = CFrame.new(v20, workspace_CurrentCamera.CFrame.Position) * CFrame_Angles_ret;
            end;
        end),
        [#u24 + 1] = RunService.RenderStepped:Connect(function() -- Line: 88
            -- upvalues: UserInputService (ref), computeXYFromState (copy), u1 (copy), workspace_CurrentCamera (ref), CFrame_Angles_ret (ref)
            if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
                computeXYFromState();
                local v21 = workspace_CurrentCamera:ViewportPointToRay(u1.X, u1.Y, 999);
                local Ray_new_ret = Ray.new(workspace_CurrentCamera.CFrame.Position, v21.Origin + v21.Direction - workspace_CurrentCamera.CFrame.Position);
                local v22, v23 = workspace:FindPartOnRayWithWhitelist(Ray_new_ret, u1.TargetFilter);
                u1.Target = v22;
                u1.Hit = CFrame.new(v23, workspace_CurrentCamera.CFrame.Position) * CFrame_Angles_ret;
            end;
        end)
    };
    computeXYFromState();
    local v25 = workspace_CurrentCamera:ViewportPointToRay(u1.X, u1.Y, 999);
    local Ray_new_ret = Ray.new(workspace_CurrentCamera.CFrame.Position, v25.Origin + v25.Direction - workspace_CurrentCamera.CFrame.Position);
    local v26, v27 = workspace:FindPartOnRayWithWhitelist(Ray_new_ret, u1.TargetFilter);
    u1.Target = v26;
    u1.Hit = CFrame.new(v27, workspace_CurrentCamera.CFrame.Position) * CFrame_Angles_ret;

    return u1, function() -- Line: 97, Name: Destroy
        -- upvalues: u24 (copy)
        for _, v in u24 do
            v:Disconnect();
        end;

        table.clear(u24);
    end, updateRay;
end;