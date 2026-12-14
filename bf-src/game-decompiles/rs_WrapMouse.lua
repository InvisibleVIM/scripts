-- Decompiled with Potassium's decompiler.

local LocalPlayer = game.Players.LocalPlayer;
local workspace_CurrentCamera = workspace.CurrentCamera;
local UserInputService = game:GetService("UserInputService");
LocalPlayer:GetMouse().TargetFilter = workspace._WorldOrigin;

local function mobile() -- Line: 9
    -- upvalues: UserInputService (copy)
    return UserInputService.TouchEnabled and not UserInputService.MouseEnabled;
end;

local CFrame_Angles_ret = CFrame.Angles(0, 3.141592653589793, 0);

return function(u1) -- Line: 15, Name: WrapMouse
    -- upvalues: workspace_CurrentCamera (copy), LocalPlayer (copy), CFrame_Angles_ret (copy), UserInputService (copy)
    local ViewportSize = workspace_CurrentCamera.ViewportSize;
    local u2 = {
        Target = nil,
        X = ViewportSize.X / 2,
        Y = ViewportSize.Y / 2,
        Hit = CFrame.new(),
        TargetFilter = { LocalPlayer.Character, workspace._WorldOrigin }
    };

    local function GetRayFromMousePoint(p3, p4, p5) -- Line: 22
        -- upvalues: workspace_CurrentCamera (ref)
        local v6 = workspace_CurrentCamera:ViewportPointToRay(p4, p5, p3);

        return Ray.new(workspace_CurrentCamera.CoordinateFrame.p, v6.Origin + v6.Direction - workspace_CurrentCamera.CoordinateFrame.p);
    end;

    local function onChange(p7) -- Line: 29
        -- upvalues: u2 (copy), workspace_CurrentCamera (ref), CFrame_Angles_ret (ref)
        if require(game.ReplicatedStorage.Global).Shiftlock then
            u2.X = workspace_CurrentCamera.ViewportSize.X / 2;
            u2.Y = workspace_CurrentCamera.ViewportSize.Y / 2 - 36;
        elseif typeof(p7) == "Vector2" then
            u2.X = p7.X;
            u2.Y = p7.Y;
        else
            u2.X = p7.Position.X;
            u2.Y = p7.Position.Y;
        end;

        local v8 = workspace_CurrentCamera:ViewportPointToRay(u2.X, u2.Y, 999);
        local Ray_new_ret = Ray.new(workspace_CurrentCamera.CoordinateFrame.p, v8.Origin + v8.Direction - workspace_CurrentCamera.CoordinateFrame.p);
        local v9, v10, _ = game.Workspace:FindPartOnRayWithIgnoreList(Ray_new_ret, u2.TargetFilter);
        u2.Hit = CFrame.new(v10, workspace_CurrentCamera.CoordinateFrame.p) * CFrame_Angles_ret;
        u2.Target = v9;
    end;

    local u11 = nil;

    if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
        u11 = u1.Changed:Connect(function(p12) -- Line: 53
            -- upvalues: u1 (copy), u11 (ref), onChange (copy)
            if u1.UserInputState ~= Enum.UserInputState.End and u1.UserInputState ~= Enum.UserInputState.Cancel then
                if p12 == "Position" then
                    onChange(u1);
                end;

                return;
            end;

            u11:Disconnect();
            u11 = nil;
        end);
        onChange(u1);
    else
        u11 = UserInputService.InputChanged:Connect(function(p13) -- Line: 67
            -- upvalues: u1 (copy), u11 (ref), onChange (copy), UserInputService (ref)
            if u1.UserInputState ~= Enum.UserInputState.End then
                if p13.Position then
                    onChange(UserInputService:GetMouseLocation());
                end;

                return;
            end;

            u11:Disconnect();
            u11 = nil;
        end);
        onChange(UserInputService:GetMouseLocation());
    end;

    return u2, function() -- Line: 82
        -- upvalues: u11 (ref)
        if not u11 then
            return;
        end;

        u11:Disconnect();
        u11 = nil;
    end, function() -- Line: 86
        -- upvalues: onChange (copy), UserInputService (ref)
        onChange(UserInputService:GetMouseLocation());
    end;
end;