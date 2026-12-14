-- Decompiled with Potassium's decompiler.

local u1 = 360;
local u2 = game:GetService("RunService"):IsServer();
require(game.ReplicatedStorage.Util.Signal2);
local Maid = require(game.ReplicatedStorage.Util.Maid);
local u3 = {};
local u4 = os.clock() + 0.02857142857142857;

local function computeNeckRotation(p5, p6, p7) -- Line: 14
    local v8 = p5:VectorToObjectSpace(p6 - p5.Position);
    local X = v8.X;
    local Y = v8.Y;
    local Z = v8.Z;

    if not p7 then
        local v9 = -math.atan2(X, -Z);
        local math_clamp_ret = math.clamp(v9, -1.5707963267948966, 1.5707963267948966);

        return math_clamp_ret, v9 - math_clamp_ret;
    end;

    local math_sqrt_ret = math.sqrt(X * X + Z * Z);
    local math_max_ret = math.max(math_sqrt_ret, 50);
    local math_atan2_ret = math.atan2(Y, math_max_ret);
    local math_clamp_ret = math.clamp(math_atan2_ret, -1.5707963267948966, 1.5707963267948966);

    return math_clamp_ret, math_atan2_ret - math_clamp_ret;
end;

local u10 = {};
u10.__index = u10;

function u10.new(p11, u12) -- Line: 42
    -- upvalues: u3 (copy), u10 (copy), u2 (copy), Maid (copy)
    if u3[u12] then
        return u3[u12];
    end;

    local u13 = setmetatable({}, u10);
    local v14;

    if u2 then
        v14 = false;
    else
        v14 = p11 == game.Players.LocalPlayer.Character;
    end;

    u13.LocalCharacter = v14;
    u13.Character = p11;
    u13.Player = game.Players:GetPlayerFromCharacter(p11);
    u13.Rig = u12;
    u13.Bones = {};

    for i = 9, 0, -1 do
        local u15 = u12:FindFirstChild("Neck" .. (i <= 0 and 10 or i), true);

        if not u15 then
            local coroutine_running_ret = coroutine.running();
            local u16 = nil;
            u16 = u12.DescendantAdded:Connect(function(p17) -- Line: 72
                -- upvalues: i (copy), u15 (ref), u16 (ref), coroutine_running_ret (copy)
                if p17.Name == "Neck" .. (i <= 0 and 10 or i) then
                    u15 = p17;
                    u16:Disconnect();
                    coroutine.resume(coroutine_running_ret);
                end;
            end);
            coroutine.yield();
        end;

        table.insert(u13.Bones, u15);
        local _ = i;
    end;

    u13.Maid = Maid.new();
    u13.Root = u12:FindFirstChild("Controller", true);
    u13.Head = u12:FindFirstChild("Head Controller", true);
    u13.LastAngles = { 0, 0 };

    if not u13.LocalCharacter then
        local u18 = script:WaitForChild(u13.Character.Name, 5);

        if not u18 then
            return;
        end;

        u13.Maid:GiveTask(u18:GetAttributeChangedSignal("Target"):Connect(function() -- Line: 97
            -- upvalues: u13 (copy), u18 (copy)
            u13:SetTarget(u18:GetAttribute("Target"));
        end));
        u13.Maid:GiveTask(u18:GetAttributeChangedSignal("Enabled"):Connect(function() -- Line: 101
            -- upvalues: u13 (copy), u18 (copy)
            u13:Toggle(u18:GetAttribute("Enabled"));
        end));
        u13.Maid:GiveTask(u18.AncestryChanged:Connect(function(p19, p20) -- Line: 105
            -- upvalues: u13 (copy)
            if not p20 then
                u13.Maid:DoCleaning();
            end;
        end));
        u13:Update(u18:GetAttribute("Target"));
        u13:Toggle(u18:GetAttribute("Enabled"));
    end;

    u13.Maid:GiveTask(u12.AncestryChanged:Connect(function(p21, p22) -- Line: 115
        -- upvalues: u13 (copy)
        if not p22 then
            u13.Maid:DoCleaning();
        end;
    end));
    u13.Maid:GiveTask(function() -- Line: 121
        -- upvalues: u3 (ref), u12 (copy), u13 (copy)
        u3[u12] = nil;
        u13.Destroyed = true;
    end);
    u3[u12] = u13;

    return u13;
end;

function u10.SetTarget(p23, p24) -- Line: 131
    p23.Target = p24;
end;

function u10.Toggle(p25, p26) -- Line: 135
    if p25.Destroyed then
        return;
    end;

    if p25.Enabled ~= p26 then
        if p26 then
            p25.LastAngles = { 0, 0 };
            p25.Rig.Rig.HeadProxy.Weld.C0 = p25.Rig.Rig.HeadProxy1.CFrame:ToObjectSpace(p25.Head.TransformedWorldCFrame * CFrame.Angles(-1.5707963267948966, 0, 0) * CFrame.new(0, 0, -10));
        end;

        p25.Enabled = p26;

        if not p26 then
            p25.Rig.Rig.HeadProxy.Weld.Part0 = p25.Rig.Rig.HeadProxy1;
            p25.LastOn = os.clock();
            p25.LastAngles = { 0, 0, p25.LastAngles[3] };
        end;
    end;
end;

function u10.HasAnimation(p27) -- Line: 152
    return #p27.Rig:FindFirstChild("Animator", true):GetPlayingAnimationTracks() > 0;
end;

function u10.Update(u28, u29) -- Line: 156
    -- upvalues: u1 (ref), computeNeckRotation (copy), u2 (copy)
    if u28.Destroyed then
        return;
    end;

    if not u28.Rig:FindFirstChild("Rig") then
        return;
    end;

    local Bones = u28.Bones;
    local Head = u28.Head;
    local Root = u28.Root;
    local LastAngles = u28.LastAngles;

    local function AlignHead(u30) -- Line: 165
        -- upvalues: Bones (copy), Head (copy)
        local u31 = Bones[#Bones].TransformedWorldCFrame:ToObjectSpace(Head.TransformedWorldCFrame);

        return {
            Set = function(p32, p33) -- Line: 169, Name: Set
                -- upvalues: Bones (ref), u31 (copy), Head (ref)
                local v34 = (Bones[#Bones].TransformedWorldCFrame * u31):ToObjectSpace(Head.WorldCFrame):Inverse();

                if p33 then
                    Head.Transform = v34 * p33;

                    return;
                end;

                Head.Transform = v34;
            end,

            Get = function() -- Line: 177, Name: Get
                -- upvalues: u30 (copy), Bones (ref), u31 (copy), Head (ref)
                local v35;

                if u30 then
                    v35 = u30[4];
                else
                    v35 = Bones[#Bones].TransformedWorldCFrame;
                end;

                local v36 = (v35 * u31):ToObjectSpace(Head.WorldCFrame):Inverse();

                return Head.WorldCFrame * v36;
            end
        };
    end;

    if not u28.Enabled then
        if u28.LastOn then
            local v37 = (os.clock() - u28.LastOn) / 0.15;
            local math_min_ret = math.min(v37, 1);

            if LastAngles[3] then
                local v38 = AlignHead();

                for i, v in pairs(LastAngles[3]) do
                    Bones[i].Transform = v:Lerp(Bones[i].Transform, math_min_ret);
                end;

                v38:Set();
            end;

            if math_min_ret >= 1 then
                u28.LastAngles = { 0, 0 };
                u28.Rig.Rig.HeadProxy.Weld.C0 = u28.Rig.Rig.HeadProxy1.CFrame:ToObjectSpace(Head.TransformedWorldCFrame * CFrame.Angles(-1.5707963267948966, 0, 0) * CFrame.new(0, 0, -10));
                u28.LastOn = nil;
            end;
        end;

        u28.Rig.Rig.HeadProxy.Weld.C0 = u28.Rig.Rig.HeadProxy1.CFrame:ToObjectSpace(Head.TransformedWorldCFrame * CFrame.Angles(-1.5707963267948966, 0, 0) * CFrame.new(0, 0, -10));

        return;
    end;

    if not u28.Target then
        return;
    end;

    local u39 = not u28.LocalCharacter and 100000 or u1;

    if not u28:HasAnimation() then
        for _, v in pairs(Bones) do
            v.Transform = CFrame.new();
        end;

        Head.Transform = CFrame.new();
    end;

    local u40 = {
        0,
        0,
        {},
        Bones[#Bones].TransformedWorldCFrame
    };

    for _, v in pairs(Bones) do
        table.insert(u40[3], v.Transform);
    end;

    local u41 = AlignHead(u40);

    local function Update(p42, p43) -- Line: 237
        -- upvalues: computeNeckRotation (ref), u41 (copy), u28 (copy), LastAngles (copy), u39 (ref), u29 (copy), u40 (copy), Bones (copy), Root (copy)
        for i = 2, 1, -1 do
            local v44 = i;

            for i2 = 1, p42 do
                local v45, _ = computeNeckRotation(u41:Get() * CFrame.Angles(-1.5707963267948966, 0, 0), u28.Target, v44 == 2);
                local v46 = { math.clamp(LastAngles[v44] - u39 * u29, -90, 90), (math.clamp(LastAngles[v44] + u39 * u29, -90, 90)) };
                local v47 = u40[v44] + math.deg(v45);
                local math_clamp_ret = math.clamp(v47, v46[1], v46[2]);
                local math_rad_ret = math.rad(math_clamp_ret - u40[v44]);

                if math.abs(math_rad_ret) <= math.rad(p43) then
                    break;
                end;

                u40[v44] = math_clamp_ret;
                local math_deg_ret = math.deg(math_rad_ret);
                local TransformedWorldCFrame = Bones[1].Parent.TransformedWorldCFrame;
                local _ = i2;

                for i3 = 1, #Bones do
                    local v48 = TransformedWorldCFrame * Bones[i3].CFrame;
                    TransformedWorldCFrame = v48 * u40[3][i3];

                    if v44 == 1 and i3 <= 6 then
                        local v49 = (CFrame.new(TransformedWorldCFrame.Position) * CFrame.fromAxisAngle(Root.TransformedWorldCFrame.UpVector, (math.rad(math_deg_ret / 6))) * TransformedWorldCFrame.Rotation):ToObjectSpace(v48):Inverse();
                        u40[3][i3] = v49;
                        TransformedWorldCFrame = v48 * v49;
                    elseif v44 == 2 and i3 > 6 then
                        local v50 = u40[3][i3] * CFrame.Angles(math.rad(math_deg_ret / (#Bones - 6)), 0, 0);
                        u40[3][i3] = v50;
                        TransformedWorldCFrame = v48 * v50;
                    end;

                    if i3 == #Bones then
                        u40[4] = TransformedWorldCFrame;
                    end;

                    local _ = i3;
                end;
            end;
        end;
    end;

    Update(2, 2);
    Update(2, 0.5);
    Update(2, 0.01);
    u28.LastAngles = { u40[1], u40[2], u40[3] };

    if u2 then
        local v51 = u41:Get();
        local HeadProxy = u28.Rig.Rig.HeadProxy;
        HeadProxy.Weld.C0 = u28.Rig.Rig.HeadProxy1.CFrame:ToObjectSpace(v51 * CFrame.Angles(-1.5707963267948966, 0, 0) * CFrame.new(0, 0, -10));
        HeadProxy.Weld.C1 = CFrame.new();
    else
        for i, v in pairs(u40[3]) do
            Bones[i].Transform = v;
        end;

        u41:Set();

        if not pcall(function() -- Line: 296
            -- upvalues: u28 (copy), Head (copy)
            u28.Rig.Rig.HeadProxy.Weld.C0 = u28.Rig.Rig.HeadProxy1.CFrame:ToObjectSpace(Head.TransformedWorldCFrame * CFrame.Angles(-1.5707963267948966, 0, 0) * CFrame.new(0, 0, -10));
            u28.Rig.Rig.HeadProxy.Weld.C1 = CFrame.new();
        end) then
            print("LastUpdateWas", u29);
            print(u28.Rig.Rig:FindFirstChild("HeadProxy1"), u28.Rig.Rig:FindFirstChild("HeadProxy"), Head.TransformedWorldCFrame);
            error("HeadProxy missing error");
        end;
    end;
end;

if not u2 then
    local u52 = nil;

    local function childAdded(u53) -- Line: 448
        -- upvalues: u10 (copy), u52 (ref)
        if not u53:IsA("ObjectValue") then
            return;
        end;

        while u53.Parent == script and not u53.Value do
            task.wait();
        end;

        if u53.Parent ~= script or not u53.Value then
            return;
        end;

        local Value = u53.Value;
        local Rig = Value:WaitForChild("Rig", 5);

        if not Rig then
            return;
        end;

        if not require(game.ReplicatedStorage.Util.WaitForExpectedDescendants)(Rig, 5) then
            warn("Failed to wait for WesternDragonRig: 2");

            return;
        end;

        if u53.Parent ~= script or (u53.Value ~= Value or not Value.Parent) then
            return;
        end;

        local u54 = u10.new(Value.Parent, Value);

        if not u54 then
            return;
        end;

        if u54.LocalCharacter then
            u52 = u54;

            return;
        end;

        u53:GetAttributeChangedSignal("Target"):Connect(function() -- Line: 482
            -- upvalues: u54 (copy), u53 (copy)
            u54:SetTarget(u53:GetAttribute("Target"));
        end);
        u53:GetAttributeChangedSignal("Enabled"):Connect(function() -- Line: 486
            -- upvalues: u54 (copy), u53 (copy)
            u54:Toggle(u53:GetAttribute("Enabled"));
        end);
    end;

    script.ChildAdded:Connect(childAdded);

    for _, child in pairs(script:GetChildren()) do
        if child:IsA("ObjectValue") then
            task.spawn(childAdded, child);
        end;
    end;

    local Mouse = require(game.ReplicatedStorage.Mouse);
    game:GetService("RunService"):BindToRenderStep("WesternDragonAiming", Enum.RenderPriority.First.Value, function(p55) -- Line: 499
        -- upvalues: u3 (copy), Mouse (copy), u4 (ref)
        for _, v in pairs(u3) do
            if v.LocalCharacter then
                v:SetTarget(Mouse.Hit.Position);
                v:Update(p55);

                if u4 < os.clock() then
                    if v.Enabled or v.LastOn then
                        script.RemoteEvent:FireServer((v.Head.TransformedWorldCFrame * CFrame.Angles(-1.5707963267948966, 0, 0) * CFrame.new(0, 0, -2000)).Position);
                    else
                        script.RemoteEvent:FireServer(false);
                    end;

                    u4 = os.clock() + 0.02857142857142857;
                end;
            else
                v:Update(p55);
            end;
        end;
    end);
    script.RemoteEvent.OnClientEvent:Connect(function(p56) -- Line: 520
        -- upvalues: u52 (ref)
        if u52 then
            u52:Toggle(p56);
        end;
    end);
    local u57 = u1;

    return function(p58: boolean, p59: number) -- Line: 527
        -- upvalues: u57 (copy), u1 (ref), u52 (ref)
        u1 = p59 or u57;

        if u52 then
            u52:Toggle(p58);
        end;
    end;
end;

local function playerAdded(u60) -- Line: 319
    -- upvalues: Maid (copy)
    local u61 = Maid.new();

    local function characteradded(u62) -- Line: 322
        -- upvalues: u61 (copy)
        u61:DoCleaning();

        local function registerRig(p63) -- Line: 325
            -- upvalues: u62 (copy), u61 (ref)
            if p63.Name == "WesternDragonRig" then
                if not p63:WaitForChild("Rig"):GetAttribute("Loaded") then
                    p63:WaitForChild("Rig"):GetAttributeChangedSignal("Loaded"):Wait();
                end;

                if p63.Parent ~= u62 then
                    return;
                end;

                local v64 = script:FindFirstChild(u62.Name);

                if v64 and (v64:IsA("ObjectValue") and v64.Value == p63) then
                    return;
                end;

                local ObjectValue = Instance.new("ObjectValue");
                ObjectValue.Name = u62.Name;
                ObjectValue.Value = p63;
                ObjectValue.Parent = script;
                u61:GiveTask(ObjectValue);
                p63.AncestryChanged:Connect(function(p65, p66) -- Line: 346
                    -- upvalues: ObjectValue (copy)
                    if not p66 then
                        ObjectValue:Destroy();
                    end;
                end);
            end;
        end;

        u61:GiveTask(u62.ChildAdded:Connect(registerRig));
        local WesternDragonRig = u62:FindFirstChild("WesternDragonRig");

        if WesternDragonRig then
            task.spawn(registerRig, WesternDragonRig);
        end;
    end;

    local u67 = u60.CharacterAdded:Connect(characteradded);

    if u60.Character then
        task.spawn(function() -- Line: 364
            -- upvalues: characteradded (copy), u60 (copy)
            characteradded(u60.Character);
        end);
    end;

    local u68 = nil;
    u68 = game.Players.PlayerRemoving:Connect(function(p69) -- Line: 369
        -- upvalues: u60 (copy), u61 (copy), u67 (ref), u68 (ref)
        if p69 == u60 then
            u61:DoCleaning();
            u67:Disconnect();
            u68:Disconnect();
        end;
    end);
end;

game.Players.PlayerAdded:Connect(playerAdded);

for _, v in pairs(game.Players:GetPlayers()) do
    task.spawn(playerAdded, v);
end;

script.RemoteEvent.OnServerEvent:Connect(function(p70, p71) -- Line: 382
    if typeof(p71) ~= "Vector3" and p71 ~= false then
        return;
    end;

    local v72 = p70.Character:FindFirstChild("WesternDragonRig") and (p70.Character:FindFirstChild("HumanoidRootPart") and script:FindFirstChild(p70.Character.Name));

    if v72 then
        if p71 == false then
            v72:SetAttribute("Enabled", false);

            return;
        end;

        v72:SetAttribute("Target", p71);
        v72:SetAttribute("Enabled", true);
    end;
end);
local u73 = nil;

local function v76(u74) -- Line: 400
    -- upvalues: u10 (copy), u73 (ref)
    local u75 = u10.new(u74.Value.Parent, u74.Value);

    if u75.LocalCharacter then
        u73 = u75;

        return;
    end;

    u74:GetAttributeChangedSignal("Target"):Connect(function() -- Line: 407
        -- upvalues: u75 (copy), u74 (copy)
        u75:SetTarget(u74:GetAttribute("Target"));
    end);
    u74:GetAttributeChangedSignal("Enabled"):Connect(function() -- Line: 411
        -- upvalues: u75 (copy), u74 (copy)
        u75:Toggle(u74:GetAttribute("Enabled"));
    end);
end;

script.ChildAdded:Connect(v76);

for _, child in pairs(script:GetChildren()) do
    if child:IsA("ObjectValue") then
        task.spawn(v76, child);
    end;
end;

local function _(p77) -- Line: 423
    p77();
end;

task.spawn(function() -- Line: 427
    -- upvalues: u3 (copy)
    local function Loop() -- Line: 428
        -- upvalues: u3 (ref)
        while task.wait(0.016666666666666666) do
            for _, v in pairs(u3) do
                local function _() -- Line: 431
                    -- upvalues: v (copy)
                    v:Update(0.016666666666666666);
                end;

                v:Update(0.016666666666666666);
            end;
        end;
    end;

    while task.wait() do
        Loop();
    end;
end);

return function(p78, p79) -- Line: 442
    script.RemoteEvent:FireClient(p78, p79);
end;