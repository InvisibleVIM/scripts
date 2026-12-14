-- Decompiled with Potassium's decompiler.

storage = game:GetService("ReplicatedStorage");
uis = game:GetService("UserInputService");
content = game:GetService("ContentProvider");
runService = game:GetService("RunService");
startergui = game:GetService("StarterGui");
players = game:GetService("Players");
tweenservice = game:GetService("TweenService");
debris = game:GetService("Debris");
player = players.LocalPlayer;
myname = player.Name;
inround = player:WaitForChild("inround");
music = workspace:WaitForChild("Music");
nextms = workspace:WaitForChild("nextms");
cammname = workspace:WaitForChild("WorkspaceVals"):WaitForChild("cammname");
isbonus = workspace:WaitForChild("WorkspaceVals"):WaitForChild("isbonus");
sendtows = storage:WaitForChild("sendtows");
minigamestuff = storage:WaitForChild("minigamestuff");

return function(u1) -- Line: 23
    local platformevent = u1:WaitForChild("platformevent");
    local math_min = math.min;
    local Heartbeat = game:GetService("RunService").Heartbeat;
    local Tiles = u1.Tiles;
    local os_date_ret = os.date("!*t", os.time());
    local Sound = Instance.new("Sound", Tiles);
    Sound.SoundId = "rbxassetid://156286438";
    Sound.TimePosition = 0.1;
    Sound.Volume = 0.3;

    local function Tween(p2, p3, p4) -- Line: 40
        -- upvalues: math_min (copy), Heartbeat (copy)
        local CFrame2 = p2.PrimaryPart.CFrame;
        local v5 = 0.016666666666666666 / p4;
        local v6 = 0;
        local v7 = 1;

        while v6 < 1 do
            v6 = math_min(1, v6 + v5 * v7);
            p2:SetPrimaryPartCFrame(CFrame2:lerp(p3, v6));
            v7 = Heartbeat:Wait() / 0.016666666666666666;
        end;
    end;

    local function flicker(p8, p9) -- Line: 51
        -- upvalues: u1 (copy), Sound (copy)
        for i = 1, 3 do
            p8.circlepart.Color = u1.mapn.Value == "" and Color3.fromRGB(196, 40, 28) or (u1.mapn.Value == "Honeycomb" and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(170, 85, 0));

            if player.inround.Value or player.viewinground.Value then
                Sound:Play();
            end;

            wait(p9);
            p8.circlepart.Color = u1.mapn.Value == "" and Color3.fromRGB(60, 62, 70) or Color3.fromRGB(27, 42, 53);

            if player.inround.Value or player.viewinground.Value then
                Sound:Play();
            end;

            wait(p9);
            local _ = i;
        end;
    end;

    local function droptile(u10, u11) -- Line: 67
        -- upvalues: u1 (copy), Tween (copy)
        local u12 = u1.mapn.Value == "Ignis" and 20 or 15;
        coroutine.wrap(function() -- Line: 69
            -- upvalues: Tween (ref), u10 (copy), u12 (copy), u11 (copy)
            Tween(u10, u10.PrimaryPart.CFrame * CFrame.new(0, -u12, 0), u11);
        end)();
    end;

    local function raisetile(u13, u14) -- Line: 74
        -- upvalues: u1 (copy), Tween (copy)
        local u15 = u1.mapn.Value == "Ignis" and 20 or 15;
        coroutine.wrap(function() -- Line: 76
            -- upvalues: Tween (ref), u13 (copy), u15 (copy), u14 (copy)
            Tween(u13, u13.PrimaryPart.CFrame * CFrame.new(0, u15, 0), u14);
        end)();
    end;

    platformevent.OnClientEvent:Connect(function(p16, p17, u18, u19, p20) -- Line: 81
        -- upvalues: u1 (copy), os_date_ret (copy), flicker (copy), Tween (copy)
        if u1.going.Value then
            local v21 = {};

            if os_date_ret.month == 4 and os_date_ret.day == 1 then
                for i = 1, #u1.Tiles:GetChildren() do
                    local v22 = i;
                    local v23 = false;

                    for _, v in next, p17 do
                        if v.Name == tostring(v22) then
                            v23 = true;
                            break;
                        end;
                    end;

                    if not v23 then
                        local v24 = p17[1].Parent[tostring(v22)];
                        table.insert(v21, v24);
                    end;
                end;
            else
                v21 = p17;
            end;

            for _, v in next, p17 do
                coroutine.wrap(function() -- Line: 103
                    -- upvalues: flicker (ref), v (copy), u19 (copy)
                    flicker(v, u19);
                end)();
            end;

            wait(p20 - 0.07);

            for _, v in next, v21 do
                coroutine.wrap(function() -- Line: 107
                    -- upvalues: v (copy), u18 (copy), u1 (ref), Tween (ref)
                    local u25 = v;
                    local u26 = u18;
                    local u27 = u1.mapn.Value == "Ignis" and 20 or 15;
                    coroutine.wrap(function() -- Line: 69
                        -- upvalues: Tween (ref), u25 (copy), u27 (copy), u26 (copy)
                        Tween(u25, u25.PrimaryPart.CFrame * CFrame.new(0, -u27, 0), u26);
                    end)();
                end)();
            end;

            wait(p20);

            for _, v in next, v21 do
                coroutine.wrap(function() -- Line: 121
                    -- upvalues: v (copy), u18 (copy), u1 (ref), Tween (ref)
                    local u28 = v;
                    local u29 = u18;
                    local u30 = u1.mapn.Value == "Ignis" and 20 or 15;
                    coroutine.wrap(function() -- Line: 76
                        -- upvalues: Tween (ref), u28 (copy), u30 (copy), u29 (copy)
                        Tween(u28, u28.PrimaryPart.CFrame * CFrame.new(0, u30, 0), u29);
                    end)();
                end)();
            end;
        end;
    end);
end;