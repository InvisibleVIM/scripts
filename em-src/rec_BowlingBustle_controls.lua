-- Workspace.Bowling Bustle.RunMap.BowlerControls
-- Decompiled with Potassium's decompiler.

rs = game:GetService("RunService");
cas = game:GetService("ContextActionService");
ui = game:GetService("UserInputService");
promode = workspace.WorkspaceVals.isbonus.Value;
local u1 = nil;
local u2 = nil;
cam = workspace.CurrentCamera;
me = game.Players.LocalPlayer;
mH = me.Character.Humanoid;
local u3 = nil;

function Stop()
    -- upvalues: u3 (ref), u1 (ref)
    if u3 then
        return;
    end;

    u3 = true;
    cam.CameraType = Enum.CameraType.Custom;
    cam.CameraSubject = me.Character.Humanoid;
    cas:UnbindAction("bgFire");

    if u1 then
        u1:Destroy();
    end;

    script:Destroy();
end;

map = script:WaitForChild("Ref").Value;
map.AncestryChanged:connect(function() -- Line: 22
    Stop();
end);
ball = map.Ball;
ball.AncestryChanged:connect(function() -- Line: 27
    Stop();
end);
endPart = map.PlayerWalls.End;
rig = map.Rig;
snap = rig.PlayerSnap;
cfo = snap.CFrame;
cb = nil;
cf1 = nil;
cf2 = nil;

function setupLaunch()
    -- upvalues: u1 (ref), u2 (ref)
    cas:BindAction("bgFire", function(p4, p5, p6) -- Line: 37
        if p5 == Enum.UserInputState.Begin then
            script.Event:FireServer();
        end;
    end, true, Enum.PlayerActions.CharacterJump);
    game:GetService("UserInputService").InputBegan:connect(function(p7) -- Line: 43
        if p7.KeyCode == Enum.KeyCode.ButtonA then
            script.Event:FireServer();
        end;
    end);
    cas:SetImage("bgFire", "rbxassetid://2222315812");
    cas:SetPosition("bgFire", UDim2.new(0, 0, 0.5, 0));

    if ui.KeyboardEnabled and not ui.TouchEnabled then
        u1 = script.sb;
        u2 = u1.ImageLabel.TextLabel;

        if ui.KeyboardEnabled == false and ui.GamepadEnabled then
            u2.Text = "Press \'A\' to bowl";
        end;

        u1.Parent = me.PlayerGui;
    end;

    local map_Replicator = map.Replicator;
    spawn(function() -- Line: 60
        -- upvalues: map_Replicator (copy)
        local Vector3_new = Vector3.new;
        local math_min = math.min;
        local math_max = math.max;
        local v8 = 0;
        local v9;

        if promode then
            v9 = 1.2;
        else
            v9 = 1.5;
        end;

        while rs.RenderStepped:wait() do
            local X = mH.MoveDirection.X;

            if ball:IsGrounded() then
                v8 = math_min(10, (math_max(-10, v8 + -X * 0.25)));
                snap.CFrame = cfo * cfn(v8, 0, 0);
            elseif endPart.Position.Z > ball.Position.Z then
                ball.Velocity = Vector3_new(ball.Velocity.X + X / (v9 * 2), ball.Velocity.Y, ball.Velocity.Z);
            else
                v8 = v8 ~= 0 and 0 or v8;
            end;

            if cb then
                cam.CoordinateFrame = cfn(cb.Position + v1, cb.Position + v2);
            elseif cf1 and cf2 then
                cam.CoordinateFrame = cfn(cf1.Position, cf2.Position);
            end;

            map_Replicator:FireServer(v8);
        end;
    end);
end;

weld = rig.BallSnap.Snap;
weld:GetPropertyChangedSignal("Part1"):connect(function() -- Line: 93
    -- upvalues: u1 (ref)
    if not u1 then
        return;
    end;

    if weld.Part1 then
        u1.Enabled = true;

        return;
    end;

    u1.Enabled = false;
end);
event = rig.Controller;
mmin = math.min;
easing = require(game.ReplicatedStorage.Easing);

function tween(p10, p11, p12, p13)
    local v14 = p12 and p13 and cfn(p10.Position + p12, p10.Position + p13) or cfn(p10.Position, p10.Position + p10.CFrame.lookVector);
    local cam_CoordinateFrame = cam.CoordinateFrame;
    local v15 = v14.p - cam_CoordinateFrame.p;
    local v16 = 0;

    while v16 < 1 do
        v16 = mmin(1, v16 + 1 / ((p11 or 1) * 60) * (rs.RenderStepped:wait() / 0.016666666666666666));
        local easing_outQuart_ret = easing.outQuart(v16, cam_CoordinateFrame.p, v15, 1);
        local v17 = p12 and p13 and cfn(p10.Position + p12, p10.Position + p13) or cfn(p10.Position, p10.Position + p10.CFrame.lookVector);
        cam.CoordinateFrame = cam_CoordinateFrame:lerp(v17, (easing_outQuart_ret - cam_CoordinateFrame.p).magnitude / v15.magnitude);
    end;
end;

st = 0;
cfn = CFrame.new;
v1 = Vector3.new(0, 11, -17);
v2 = Vector3.new(0, 7, 0);
event.OnClientEvent:connect(function(p18) -- Line: 123
    st = p18;
    cb = nil;
    cf1 = nil;
    cf2 = nil;

    if st == 1 then
        cam.CameraType = Enum.CameraType.Scriptable;
        cf1 = rig.CameraFrameSnap;
        cf2 = rig.CameraFocusSnap;

        return;
    end;

    if st == 2 then
        cam.CameraType = Enum.CameraType.Scriptable;
        cb = ball;

        return;
    end;

    if st == 3 then
        cam.CameraType = Enum.CameraType.Scriptable;
        tween(map.CameraSnap);

        return;
    end;

    if st == 4 then
        cam.CameraType = Enum.CameraType.Attach;
        cam.CameraSubject = me.Character.Humanoid;
        st = 1;

        return;
    end;

    if st == 5 then
        cam.CameraType = Enum.CameraType.Scriptable;
        cam.CoordinateFrame = cfn(map.CameraSnap.Position, map.CameraSnap.Position + map.CameraSnap.CFrame.lookVector);

        return;
    end;

    if st ~= 6 then
        cam.CameraType = Enum.CameraType.Custom;
        cam.CameraSubject = me.Character.Humanoid;

        return;
    end;

    cam.CameraType = Enum.CameraType.Scriptable;
    tween(ball, 2, v1, v2);
    setupLaunch();
    cb = ball;
end);