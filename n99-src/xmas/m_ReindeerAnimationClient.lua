Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.ReindeerAnimationClient
-- Decompiled with Potassium's decompiler.

local RunService = game:GetService("RunService");
local TweenService = game:GetService("TweenService");
local v1 = {};
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);

local function FlightPosition(p2, p3: number) -- Line: 34
    local Unit = (p2.LookVector * Vector3.new(1, 0, 1)).Unit;
    local v4 = Unit:Cross(Vector3.new(0, 1, 0));
    local v5 = p3 * 1.5 * 2 * 3.141592653589793;

    return p2.Position + v4 * 30 + (Unit * math.sin(v5) - v4 * math.cos(v5)) * ((p3 + 1) * 30) + Vector3.new(0, 120, 0) * p3;
end;

local function FlySparkle(u6: vector, u7: vector, u8: vector, p9: number) -- Line: 43
    -- upvalues: Client (copy), TweenService (copy)
    local u10 = game.ReplicatedStorage.Assets.Christmas.SparkleTrail:Clone();
    u10.Position = u6;
    u10.Parent = workspace.Particles;
    local v11 = p9 - workspace:GetServerTimeNow();
    local math_max_ret = math.max(v11, 0.5);
    local v14 = Client.TweenModule.new(function(p12) -- Line: 49
        -- upvalues: TweenService (ref), u10 (copy), u6 (copy), u8 (copy), u7 (copy)
        local Value = TweenService:GetValue(p12 ^ 1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut);
        local v13 = 1 - Value;
        u10.Position = u6 * v13 ^ 3 + (u6 + u8) * 3 * v13 ^ 2 * Value + (u7 + u8) * 3 * v13 * Value ^ 2 + u7 * Value ^ 3;
    end, math_max_ret, "Linear");
    v14:BindToComplete(function() -- Line: 54
        -- upvalues: u10 (copy)
        for _, child in u10:GetChildren() do
            if child:IsA("ParticleEmitter") then
                child.Enabled = false;
            end;
        end;

        task.delay(5, function() -- Line: 60
            -- upvalues: u10 (ref)
            u10:Destroy();
        end);
    end);
    v14:Play();
end;

local function SendSparkles(p15: userdata, p16: number, p17: vector) -- Line: 68
    -- upvalues: FlySparkle (copy), Client (copy)
    local LeftAntler = p15:FindFirstChild("LeftAntler", true);
    local RightAntler = p15:FindFirstChild("RightAntler", true);

    if not (LeftAntler and RightAntler) then
        return;
    end;

    local WorldPosition = LeftAntler.WorldPosition;
    local u18 = p17 + Vector3.new(0, 3.4, 0);
    local v19 = (u18 - WorldPosition) * Vector3.new(1, 0, 1);
    local v20 = v19.Magnitude <= 0.1 and Vector3.new(1, 0, 0) or v19.Unit:Cross(Vector3.new(0, 1, 0));

    if (WorldPosition - RightAntler.WorldPosition):Dot(v20) < 0 then
        v20 = -v20;
    end;

    FlySparkle(WorldPosition, u18, Vector3.new(0, 12, 0) + v20 * 6, p16);
    FlySparkle(RightAntler.WorldPosition, u18, Vector3.new(0, 12, 0) - v20 * 6, p16);
    local task_delay = task.delay;
    local v21 = p16 - 1.1 - workspace:GetServerTimeNow();
    task_delay(math.max(v21, 0), function() -- Line: 84
        -- upvalues: Client (ref), u18 (copy)
        Client.Sound.Play("ReindeerSparkles", {
            Position = u18
        });
    end);
end;

local function PlayBow(p22: userdata, p23: userdata, p24: number, p25: function) -- Line: 90
    local v26 = p22:LoadAnimation(p23);
    v26.Looped = false;
    v26.Priority = Enum.AnimationPriority.Action4;
    v26:Play(p24, 1, 0.6);
    local os_clock_ret = os.clock();

    while v26.Length == 0 and os.clock() - os_clock_ret < 2 do
        task.wait();
    end;

    local v27 = v26.Length / 0.6;
    task.delay(v27 * 0.16666666666666666, p25);
    task.wait((math.max(v27 - 1.3, 0)));
    v26:Stop(1.3);
end;

local function AnimateReindeerFlight(u28: userdata, u29: number?, u30: vector?, p31: number?) -- Line: 105
    -- upvalues: PlayBow (copy), SendSparkles (copy), Client (copy), RunService (copy), TweenService (copy)
    if not (u28 and u28.Parent) then
        return;
    end;

    local v32 = p31 or 0.5;

    for _, descendant in u28:GetDescendants() do
        if descendant:IsA("BasePart") then
            descendant.CanCollide = false;
            descendant.CanQuery = false;
            descendant.CanTouch = false;
        end;
    end;

    local Animations = u28:FindFirstChild("Animations");
    local v33;

    if Animations then
        v33 = Animations:FindFirstChild("Run");
    else
        v33 = Animations;
    end;

    if Animations then
        Animations = Animations:FindFirstChild("Bow");
    end;

    local v34 = u28:FindFirstChildWhichIsA("Animator", true);

    if v34 then
        for _, v in v34:GetPlayingAnimationTracks() do
            v:Stop(v32);
        end;
    end;

    local v35 = 0.3;

    if v34 and Animations then
        task.wait(0);
        PlayBow(v34, Animations, v32, function() -- Line: 132
            -- upvalues: u29 (copy), u30 (copy), SendSparkles (ref), u28 (copy)
            if u29 and u30 then
                SendSparkles(u28, u29, u30);
            end;
        end);
        v35 = 1.3;
    else
        task.wait(v32);
    end;

    if not u28.Parent then
        return;
    end;

    if v33 and v34 then
        local v36 = v34:LoadAnimation(v33);
        v36.Looped = true;
        v36.Priority = Enum.AnimationPriority.Action4;
        v36:Play(v35);
    end;

    task.wait(v35 - 0.3);

    if not u28.Parent then
        return;
    end;

    local PrimaryPart = u28.PrimaryPart;

    if PrimaryPart then
        for _, child in game.ReplicatedStorage.Assets.Christmas.ReindeerParticles:GetChildren() do
            child:Clone().Parent = PrimaryPart;
        end;

        Client.Sound.Play("ReindeerFlight", {
            Instance = PrimaryPart
        });
    end;

    local Pivot = u28:GetPivot();
    local u37 = 0;
    local u38 = nil;
    u38 = RunService.Heartbeat:Connect(function(p39) -- Line: 166
        -- upvalues: u28 (copy), u38 (ref), u37 (ref), TweenService (ref), Pivot (copy)
        if not u28.Parent then
            u38:Disconnect();

            return;
        end;

        u37 = u37 + p39;
        local math_min_ret = math.min(u37 / 8, 1);
        local Value = TweenService:GetValue(math_min_ret, Enum.EasingStyle.Sine, Enum.EasingDirection.In);
        local v40 = Pivot;
        local Unit = (v40.LookVector * Vector3.new(1, 0, 1)).Unit;
        local v41 = Unit:Cross(Vector3.new(0, 1, 0));
        local v42 = Value * 1.5 * 2 * 3.141592653589793;
        local v43 = v40.Position + v41 * 30 + (Unit * math.sin(v42) - v41 * math.cos(v42)) * ((Value + 1) * 30) + Vector3.new(0, 120, 0) * Value;
        local v44 = Pivot;
        local v45 = Value + 0.01;
        local Unit2 = (v44.LookVector * Vector3.new(1, 0, 1)).Unit;
        local v46 = Unit2:Cross(Vector3.new(0, 1, 0));
        local v47 = v45 * 1.5 * 2 * 3.141592653589793;
        local v48 = v44.Position + v46 * 30 + (Unit2 * math.sin(v47) - v46 * math.cos(v47)) * ((v45 + 1) * 30) + Vector3.new(0, 120, 0) * v45 - v43;
        local Value2 = TweenService:GetValue(math.min(u37 / 1.5, 1), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut);
        u28:PivotTo(Pivot.Rotation:Lerp(CFrame.lookAlong(Vector3.new(0, 0, 0), v48), Value2) + v43);

        if math_min_ret >= 1 then
            u38:Disconnect();
            u28:Destroy();
        end;
    end);
end;

local function AnimateReindeerBow(u49: userdata, u50: number, u51: vector, p52: number) -- Line: 187
    -- upvalues: PlayBow (copy), SendSparkles (copy)
    local v53;

    if u49 then
        v53 = u49:FindFirstChildWhichIsA("Animator", true);
    else
        v53 = u49;
    end;

    local v54 = v53 and u49:FindFirstChild("Animations") and u49.Animations:FindFirstChild("Bow");

    if not v54 then
        return;
    end;

    PlayBow(v53, v54, p52, function() -- Line: 193
        -- upvalues: SendSparkles (ref), u49 (copy), u50 (copy), u51 (copy)
        SendSparkles(u49, u50, u51);
    end);
end;

function v1.Init() -- Line: 198
    -- upvalues: Client (copy), AnimateReindeerFlight (copy), AnimateReindeerBow (copy)
    Client.Events.ReindeerLeaving:Connect(AnimateReindeerFlight);
    Client.Events.ReindeerBowing:Connect(AnimateReindeerBow);
end;

return v1;