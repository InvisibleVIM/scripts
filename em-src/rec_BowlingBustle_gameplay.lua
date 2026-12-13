-- Players.VeiledVIM.PlayerGui.LocalGameplay
-- Decompiled with Potassium's decompiler.

local LocalPlayer = game.Players.LocalPlayer;
local UserInputService = game:GetService("UserInputService");
game:GetService("TweenService");
local RunService = game:GetService("RunService");
local v1 = workspace:WaitForChild("Wave Race");
local Jetskis = v1:WaitForChild("Jetskis");
local Y = v1:WaitForChild("Y");
local AccelerometerEnabled = UserInputService.AccelerometerEnabled;
local u2 = UserInputService.GamepadEnabled and LocalPlayer.lastinputtype.Value ~= "pc";

if u2 == false then
    local _ = AccelerometerEnabled == false;
end;

local u3 = nil;
local u4 = nil;
local u5 = false;
local u6 = false;
local u7 = false;
local u8 = false;
local u9 = 0;
local u10 = 0;
local u11 = 0;
local u12 = nil;
local u13 = nil;
local u14 = nil;
local u15 = false;
local u16 = nil;
local u17 = nil;
local u18 = nil;
local u19 = AccelerometerEnabled and 2.5 or 1.4;
local u20 = 0;

local function ResetInputValues() -- Line: 40
    -- upvalues: u5 (ref), u6 (ref), u7 (ref), u8 (ref), u9 (ref), u10 (ref), u11 (ref)
    u5 = false;
    u6 = false;
    u7 = false;
    u8 = false;
    u9 = 0;
    u10 = 0;
    u11 = 0;
end;

local function ClearOccupiedJetSki() -- Line: 50
    -- upvalues: u16 (ref), u17 (ref), u18 (ref)
    u16 = nil;
    u17 = nil;
    u18 = nil;
end;

local function GetAssignedJetSki() -- Line: 56
    -- upvalues: LocalPlayer (copy), Jetskis (copy)
    local playernum = LocalPlayer:FindFirstChild("playernum");

    if playernum then
        return Jetskis:FindFirstChild((tostring(playernum.Value)));
    end;

    return nil;
end;

local function IsAssignedJetSki(p21) -- Line: 65
    -- upvalues: LocalPlayer (copy), Jetskis (copy)
    local v22;

    if p21 == nil then
        v22 = false;
    else
        local playernum = LocalPlayer:FindFirstChild("playernum");
        local v23;

        if playernum then
            v23 = Jetskis:FindFirstChild((tostring(playernum.Value)));
        else
            v23 = nil;
        end;

        v22 = p21 == v23;
    end;

    return v22;
end;

local function GetJetSki(p24) -- Line: 69
    -- upvalues: Jetskis (copy)
    local playernum = p24:FindFirstChild("playernum");

    if playernum then
        return Jetskis:FindFirstChild((tostring(playernum.Value)));
    end;

    return nil;
end;

local function RefreshOwnedJetski() -- Line: 78
    -- upvalues: u3 (ref), LocalPlayer (copy), Jetskis (copy), u4 (ref)
    local playernum = LocalPlayer:FindFirstChild("playernum");
    local v25;

    if playernum then
        v25 = Jetskis:FindFirstChild((tostring(playernum.Value)));
    else
        v25 = nil;
    end;

    u3 = v25;
    u4 = nil;

    if u3 then
        u4 = u3:FindFirstChild("event") or u3:WaitForChild("event", 5);
    end;
end;

local function GetFlatUnit(p26) -- Line: 87
    local Vector3_new_ret = Vector3.new(p26.X, 0, p26.Z);

    return Vector3_new_ret.Magnitude > 0.001 and Vector3_new_ret.Unit or nil;
end;

local function GetDriveInputValues() -- Line: 92
    -- upvalues: u5 (ref), u6 (ref), u8 (ref), u7 (ref), u10 (ref), u11 (ref), u9 (ref), AccelerometerEnabled (copy), LocalPlayer (copy), u17 (ref)
    local v27 = 0;
    local v28 = 0;

    if u5 then
        v27 = v27 + 1;
    end;

    if u6 then
        v27 = v27 - 1;
    end;

    if u8 then
        v28 = v28 - 1;
    end;

    if u7 then
        v28 = v28 + 1;
    end;

    local v29 = v27 + u10 - u11;
    local v30 = v28 - u9;

    if AccelerometerEnabled then
        local v31 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") or nil;
        local v32 = v31 and v31.MoveDirection or Vector3.new(0, 0, 0);

        if v32.Magnitude > 0.01 and u17 then
            local LookVector = u17.CFrame.LookVector;
            local Vector3_new_ret = Vector3.new(LookVector.X, 0, LookVector.Z);
            local v33 = Vector3_new_ret.Magnitude > 0.001 and Vector3_new_ret.Unit or nil;
            local RightVector = u17.CFrame.RightVector;
            local Vector3_new_ret2 = Vector3.new(RightVector.X, 0, RightVector.Z);
            local v34 = Vector3_new_ret2.Magnitude > 0.001 and Vector3_new_ret2.Unit or nil;
            local Vector3_new_ret3 = Vector3.new(v32.X, 0, v32.Z);
            local v35 = Vector3_new_ret3.Magnitude > 0.001 and Vector3_new_ret3.Unit or nil;

            if v33 and (v34 and v35) then
                v29 = v29 + v33:Dot(v35);
                v30 = v30 - v34:Dot(v35);
            end;
        end;
    end;

    return math.clamp(v29, -1, 1), math.clamp(v30, -1, 1);
end;

local function StartDriving(p36) -- Line: 134
    -- upvalues: LocalPlayer (copy), Jetskis (copy), u12 (ref), u13 (ref), u14 (ref), u15 (ref)
    local v37;

    if p36 == nil then
        v37 = false;
    else
        local playernum = LocalPlayer:FindFirstChild("playernum");
        local v38;

        if playernum then
            v38 = Jetskis:FindFirstChild((tostring(playernum.Value)));
        else
            v38 = nil;
        end;

        v37 = p36 == v38;
    end;

    if not v37 then
        return;
    end;

    local ppart = p36:FindFirstChild("ppart");
    local driverseat = p36:FindFirstChild("driverseat");

    if ppart and driverseat then
        u12 = p36;
        u13 = ppart;
        u14 = driverseat;
        u15 = true;
    end;
end;

local function StopDriving() -- Line: 150
    -- upvalues: u12 (ref), u15 (ref), u13 (ref), u14 (ref), u20 (ref), u5 (ref), u6 (ref), u7 (ref), u8 (ref), u9 (ref), u10 (ref), u11 (ref), LocalPlayer (copy)
    if u12 then
        local primary = u12:FindFirstChild("primary");
        local secondary = u12:FindFirstChild("secondary");

        if primary and primary:IsA("BasePart") then
            primary.AssemblyAngularVelocity = Vector3.new(0, 0, 0);
            primary.AssemblyLinearVelocity = Vector3.new(0, 0, 0);
        end;

        if secondary and secondary:IsA("BasePart") then
            secondary.AssemblyAngularVelocity = Vector3.new(0, 0, 0);
            secondary.AssemblyLinearVelocity = Vector3.new(0, 0, 0);
        end;
    end;

    u15 = false;
    u12 = nil;
    u13 = nil;
    u14 = nil;
    u20 = 0;
    u5 = false;
    u6 = false;
    u7 = false;
    u8 = false;
    u9 = 0;
    u10 = 0;
    u11 = 0;
    local v39 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") or nil;

    if v39 then
        v39 = v39.Parent;
    end;

    if v39 then
        v39 = v39:FindFirstChild("HumanoidRootPart");
    end;

    if v39 then
        v39.AssemblyLinearVelocity = Vector3.new(0, 0, 0);
        v39.AssemblyAngularVelocity = Vector3.new(0, 0, 0);
    end;
end;

local playernum = LocalPlayer:FindFirstChild("playernum");
local v40;

if playernum then
    v40 = Jetskis:FindFirstChild((tostring(playernum.Value)));
else
    v40 = nil;
end;

u3 = v40;
u4 = nil;

if u3 then
    u4 = u3:FindFirstChild("event") or u3:WaitForChild("event", 5);
end;

Jetskis.ChildAdded:Connect(function(p41) -- Line: 185
    -- upvalues: LocalPlayer (copy), u3 (ref), Jetskis (copy), u4 (ref)
    local playernum2 = LocalPlayer:FindFirstChild("playernum");

    if playernum2 and p41.Name == tostring(playernum2.Value) then
        local playernum3 = LocalPlayer:FindFirstChild("playernum");
        local v42;

        if playernum3 then
            v42 = Jetskis:FindFirstChild((tostring(playernum3.Value)));
        else
            v42 = nil;
        end;

        u3 = v42;
        u4 = nil;

        if u3 then
            u4 = u3:FindFirstChild("event") or u3:WaitForChild("event", 5);
        end;
    end;
end);
Jetskis.ChildRemoved:Connect(function(p43) -- Line: 192
    -- upvalues: u3 (ref), u15 (ref), StopDriving (copy), u16 (ref), u17 (ref), u18 (ref), LocalPlayer (copy), Jetskis (copy), u4 (ref)
    if p43 == u3 then
        if u15 then
            StopDriving();
        end;

        u16 = nil;
        u17 = nil;
        u18 = nil;
        local playernum2 = LocalPlayer:FindFirstChild("playernum");
        local v44;

        if playernum2 then
            v44 = Jetskis:FindFirstChild((tostring(playernum2.Value)));
        else
            v44 = nil;
        end;

        u3 = v44;
        u4 = nil;

        if u3 then
            u4 = u3:FindFirstChild("event") or u3:WaitForChild("event", 5);
        end;
    end;
end);

local function UpdateThumbstick(p45) -- Line: 203
    -- upvalues: u9 (ref), u10 (ref), u11 (ref)
    local X = p45.Position.X;
    local Y2 = p45.Position.Y;
    local v46 = math.abs(X) < 0.15 and 0 or X;
    local v47 = math.abs(Y2) < 0.15 and 0 or Y2;
    u9 = math.clamp(v46, -1, 1);
    u10 = math.clamp(v47, 0, 1);
    u11 = math.clamp(-v47, 0, 1);
end;

local function ReadGamepadThumbstick() -- Line: 219
    -- upvalues: UserInputService (copy), u9 (ref), u10 (ref), u11 (ref)
    local GamepadState = UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1);

    for _, v in ipairs(GamepadState) do
        if v.KeyCode == Enum.KeyCode.Thumbstick1 then
            local X = v.Position.X;
            local Y2 = v.Position.Y;
            local v48 = math.abs(X) < 0.15 and 0 or X;
            local v49 = math.abs(Y2) < 0.15 and 0 or Y2;
            u9 = math.clamp(v48, -1, 1);
            u10 = math.clamp(v49, 0, 1);
            u11 = math.clamp(-v49, 0, 1);

            return;
        end;
    end;

    u9 = 0;
    u10 = 0;
    u11 = 0;
end;

UserInputService.InputBegan:Connect(function(p50, p51) -- Line: 235
    -- upvalues: UserInputService (copy), u5 (ref), u6 (ref), u7 (ref), u8 (ref)
    if p51 or UserInputService:GetFocusedTextBox() then
        return;
    end;

    if p50.UserInputType == Enum.UserInputType.Keyboard then
        if p50.KeyCode == Enum.KeyCode.W or p50.KeyCode == Enum.KeyCode.Up then
            u5 = true;

            return;
        end;

        if p50.KeyCode == Enum.KeyCode.S or p50.KeyCode == Enum.KeyCode.Down then
            u6 = true;

            return;
        end;

        if p50.KeyCode == Enum.KeyCode.A or p50.KeyCode == Enum.KeyCode.Left then
            u7 = true;

            return;
        end;

        if p50.KeyCode == Enum.KeyCode.D or p50.KeyCode == Enum.KeyCode.Right then
            u8 = true;
        end;
    end;
end);
UserInputService.InputEnded:Connect(function(p52) -- Line: 253
    -- upvalues: u5 (ref), u6 (ref), u7 (ref), u8 (ref), u9 (ref), u10 (ref), u11 (ref)
    if p52.UserInputType == Enum.UserInputType.Keyboard then
        if p52.KeyCode == Enum.KeyCode.W or p52.KeyCode == Enum.KeyCode.Up then
            u5 = false;

            return;
        end;

        if p52.KeyCode == Enum.KeyCode.S or p52.KeyCode == Enum.KeyCode.Down then
            u6 = false;

            return;
        end;

        if p52.KeyCode == Enum.KeyCode.A or p52.KeyCode == Enum.KeyCode.Left then
            u7 = false;

            return;
        end;

        if p52.KeyCode == Enum.KeyCode.D or p52.KeyCode == Enum.KeyCode.Right then
            u8 = false;
        end;
    elseif p52.UserInputType == Enum.UserInputType.Gamepad1 and p52.KeyCode == Enum.KeyCode.Thumbstick1 then
        u9 = 0;
        u10 = 0;
        u11 = 0;
    end;
end);
RunService.Heartbeat:Connect(function(p53) -- Line: 273
    -- upvalues: u2 (copy), ReadGamepadThumbstick (copy), LocalPlayer (copy), Jetskis (copy), u15 (ref), StopDriving (copy), u16 (ref), u17 (ref), u18 (ref), u12 (ref), u13 (ref), u14 (ref), GetDriveInputValues (copy), Y (copy), u19 (copy), u20 (ref)
    if u2 then
        ReadGamepadThumbstick();
    end;

    local playernum2 = LocalPlayer:FindFirstChild("playernum");
    local v54;

    if playernum2 then
        v54 = Jetskis:FindFirstChild((tostring(playernum2.Value)));
    else
        v54 = nil;
    end;

    if not v54 then
        if u15 then
            StopDriving();
        end;

        u16 = nil;
        u17 = nil;
        u18 = nil;

        return;
    end;

    local Character = LocalPlayer.Character;

    if not Character then
        if u15 then
            StopDriving();
        end;

        u16 = nil;
        u17 = nil;
        u18 = nil;

        return;
    end;

    local Humanoid = Character:FindFirstChild("Humanoid");
    local v55 = Humanoid and Humanoid.SeatPart or nil;
    local v56 = nil;
    local v57 = false;
    local v58;

    if v55 and (v55.Parent and v55.Name == "driverseat") then
        v58 = v55.Parent;

        if v58 == v54 and v58:FindFirstChild("ppart") then
            v57 = true;
        else
            v58 = v56;
        end;
    else
        v58 = v56;
    end;

    if v58 then
        local v59 = u18 ~= v55 and v58:FindFirstChild("ppart");

        if v59 then
            u16 = v58;
            u17 = v59;
            u18 = v55;
        end;

        if v57 then
            local v60;

            if v58 == nil then
                v60 = false;
            else
                local playernum3 = LocalPlayer:FindFirstChild("playernum");
                local v61;

                if playernum3 then
                    v61 = Jetskis:FindFirstChild((tostring(playernum3.Value)));
                else
                    v61 = nil;
                end;

                v60 = v58 == v61;
            end;

            if v60 then
                local ppart = v58:FindFirstChild("ppart");
                local driverseat = v58:FindFirstChild("driverseat");

                if ppart and driverseat then
                    u12 = v58;
                    u13 = ppart;
                    u14 = driverseat;
                    u15 = true;
                end;
            end;
        elseif u15 then
            StopDriving();
        end;
    else
        if u15 then
            StopDriving();
        end;

        u16 = nil;
        u17 = nil;
        u18 = nil;
    end;

    if not (u17 and u17.Parent) then
        return;
    end;

    if u16 ~= v54 then
        if u15 then
            StopDriving();
        end;

        u16 = nil;
        u17 = nil;
        u18 = nil;

        return;
    end;

    local v62, v63;

    if u15 then
        v62, v63 = GetDriveInputValues();
    else
        v62 = 0;
        v63 = 0;
    end;

    local AssemblyLinearVelocity = u17.AssemblyLinearVelocity;
    local Vector3_new_ret = Vector3.new(AssemblyLinearVelocity.X, 0, AssemblyLinearVelocity.Z);
    local v64 = Y.Position.Y + 2;
    local v65;

    if v62 == 0 then
        v65 = Vector3.new(0, 0, 0);
    else
        local Vector3_new_ret2 = Vector3.new(u17.CFrame.LookVector.X, 0, u17.CFrame.LookVector.Z);
        v65 = (Vector3_new_ret2.Magnitude > 0.001 and Vector3_new_ret2.Unit or Vector3.new(0, 0, -1)) * (v62 * (v62 < 0 and 45 or 90));
    end;

    local math_clamp_ret = math.clamp(Vector3_new_ret.Magnitude / 90, 0, 1);
    local v66;

    if v62 > 0 then
        v66 = math.clamp(p53 * 2.2 * ((1 - math_clamp_ret) * 0.65 + 0.35), 0, 1);
    elseif v62 < 0 then
        local v67 = (1 - math.clamp(Vector3_new_ret.Magnitude / 45, 0, 1)) * 0.4 + 0.6;
        v66 = math.clamp(p53 * 2.2 * v67, 0, 1);
    else
        v66 = math.clamp(p53 * 2.4 * (math_clamp_ret * 0.45 + 0.55), 0, 1);
    end;

    local v68 = Vector3_new_ret:Lerp(v65, v66);

    if v62 == 0 and v68.Magnitude < 2 then
        v68 = v68 * 0.8;
    end;

    u17.AssemblyLinearVelocity = Vector3.new(v68.X, 0, v68.Z);
    local Vector3_new_ret2 = Vector3.new(u17.CFrame.LookVector.X, 0, u17.CFrame.LookVector.Z);
    local v69 = Vector3_new_ret2.Magnitude > 0.001 and Vector3_new_ret2.Unit or Vector3.new(0, 0, -1);
    local v70 = v69:Dot(v68);
    local v71;

    if v70 < -1 then
        v71 = -v63;
    else
        v71 = v63;
    end;

    local v72 = math.abs(v70) / 90;
    local v73 = math.clamp(v72, 0, 1) ^ 1.6;
    local v74 = v71 * u19 * p53 * math.max(v73, 0.02);
    local v75 = math.abs(v70) < 3 and 0 or v74;

    if v75 ~= 0 then
        local Position = (CFrame.fromAxisAngle(Vector3.new(0, 1, 0), v75) * CFrame.new(v69)).Position;
        v69 = Vector3.new(Position.X, 0, Position.Z).Unit;
    end;

    local Position = u17.Position;
    local Vector3_new_ret3 = Vector3.new(Position.X, v64, Position.Z);
    local v76 = math.abs(v70) - 3;
    local v77 = math.max(0, v76) / 90;
    local math_clamp_ret2 = math.clamp(v77, 0, 1);
    u20 = u20 + (-v63 * 0.3141592653589793 * math_clamp_ret2 - u20) * math.clamp(p53 * 4, 0, 1);
    local Unit = (CFrame.fromAxisAngle(v69, u20) * CFrame.new(Vector3.new(0, 1, 0))).Position.Unit;
    local CFrame_lookAt_ret = CFrame.lookAt(Vector3_new_ret3, Vector3_new_ret3 + v69, Unit);

    if u16 and u16.Parent then
        u16:PivotTo(CFrame_lookAt_ret);
    end;

    u17.AssemblyAngularVelocity = Vector3.new(0, 0, 0);
end);
LocalPlayer.CharacterAdded:Connect(function() -- Line: 428
    -- upvalues: u15 (ref), StopDriving (copy), u16 (ref), u17 (ref), u18 (ref)
    task.defer(function() -- Line: 429
        -- upvalues: u15 (ref), StopDriving (ref), u16 (ref), u17 (ref), u18 (ref)
        if u15 then
            StopDriving();
        end;

        u16 = nil;
        u17 = nil;
        u18 = nil;
    end);
end);