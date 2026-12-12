Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.TreeLightUpClient
-- Decompiled with Potassium's decompiler.

local u1 = {};
require(game.Players.LocalPlayer.PlayerScripts.Client);
local RunService = game:GetService("RunService");
local TweenService = game:GetService("TweenService");
local Debris = game:GetService("Debris");
local LightChain = game.ReplicatedStorage.Assets.LightChain;
local TweenInfo_new_ret = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
local TweenInfo_new_ret2 = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
local TweenInfo_new_ret3 = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);

function Emit(p2, p3)
    for _, child in pairs(p2:GetChildren()) do
        local v4 = child:IsA("ParticleEmitter") and child:GetAttribute("EmitCount");

        if v4 and (not p3 or child:GetAttribute("PunchyOnly")) then
            child:Emit(v4);
        end;
    end;
end;

function Orbit(p5, p6)
    local v7 = p5 ^ 1.16;
    local v8 = -1.04 + 19.163715186897736 * p5;
    local v9 = 7.95 * (1 - v7 ^ 1.62);
    local v10 = math.cos(v8) * v9;
    local math_lerp_ret = math.lerp(0.72, p6, v7);
    local v11 = math.sin(v8) * v9;

    return Vector3.new(v10, math_lerp_ret, v11);
end;

function SetBulb(p12, p13)
    -- upvalues: TweenService (copy), TweenInfo_new_ret2 (copy), TweenInfo_new_ret (copy)
    local v14 = p13 and p12.Color or p12.Color:Lerp(Color3.new(), 0.8);
    TweenService:Create(p12.Part, p13 and TweenInfo_new_ret2 or TweenInfo_new_ret, {
        Color = v14
    }):Play();
end;

function SetLights(p15, p16)
    -- upvalues: TweenService (copy), TweenInfo_new_ret2 (copy), TweenInfo_new_ret (copy)
    for _, v in pairs(p15.Bulbs) do
        SetBulb(v, p16);
    end;

    if p15.Cable then
        TweenService:Create(p15.Cable, p16 and TweenInfo_new_ret2 or TweenInfo_new_ret, {
            Brightness = p16 and p15.Brightness or 0
        }):Play();
    end;
end;

function GetLights(p17, p18, p19)
    local v20 = {
        Bulbs = {}
    };
    local TreeLights = p18:FindFirstChild("TreeLights");

    if not TreeLights then
        return v20;
    end;

    v20.Cable = TreeLights:FindFirstChildWhichIsA("PointLight", true);
    v20.Brightness = v20.Cable and v20.Cable.Brightness;

    for _, child in pairs(TreeLights:GetChildren()) do
        if child:IsA("BasePart") and child.Material == Enum.Material.Neon then
            local Attachment = Instance.new("Attachment");
            Attachment.Position = p17.CFrame:PointToObjectSpace(child.Position);
            local v21 = child;

            for _, child2 in pairs(p17["Bulb Pop"]:GetChildren()) do
                local v22 = child2:Clone();
                v22.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(v21.Color, 0.5), v21.Color);
                v22.Parent = Attachment;
            end;

            Attachment.Parent = p17;
            local math_clamp_ret = math.clamp((Attachment.Position.Y - 0.72) / (p19 - 0.72), 0, 1);
            table.insert(v20.Bulbs, {
                Part = v21,
                Color = v21.Color,
                Pop = Attachment,
                T = math_clamp_ret ^ 0.8620689655172414
            });
        end;
    end;

    table.sort(v20.Bulbs, function(p23, p24) -- Line: 80
        return p23.T < p24.T;
    end);

    return v20;
end;

function SetTrailing(p25, p26)
    for _, child in pairs(p25:GetChildren()) do
        if child:IsA("Trail") or child.Name == "Traveling Glitter" then
            child.Enabled = p26;
        end;
    end;
end;

function FlashScreen(p27, p28)
    -- upvalues: TweenService (copy), TweenInfo_new_ret3 (copy), Debris (copy)
    local workspace_CurrentCamera = workspace.CurrentCamera;
    local math_clamp_ret = math.clamp(1 - ((workspace_CurrentCamera.CFrame.Position - p27).Magnitude - 40) / 120, 0, 1);

    if math_clamp_ret <= 0 then
        return;
    end;

    local ColorCorrectionEffect = Instance.new("ColorCorrectionEffect");
    ColorCorrectionEffect.Name = "TreeLightUpFlash";
    ColorCorrectionEffect.Brightness = math_clamp_ret * 0.25;
    ColorCorrectionEffect.TintColor = Color3.new(1, 1, 1):Lerp(p28, math_clamp_ret);
    ColorCorrectionEffect.Parent = workspace_CurrentCamera;
    TweenService:Create(ColorCorrectionEffect, TweenInfo_new_ret3, {
        Brightness = 0,
        TintColor = Color3.new(1, 1, 1)
    }):Play();
    Debris:AddItem(ColorCorrectionEffect, TweenInfo_new_ret3.Time);
end;

function LightUp(p29, p30, p31)
    -- upvalues: LightChain (copy), RunService (copy), u1 (copy), Debris (copy)
    local v32 = LightChain.TreeLightUp:Clone();
    v32.CFrame = p29:GetPivot() * LightChain.TreeLightUp.CFrame;
    local v33 = v32["Trail Head"];
    local Y = v32.Twinkle.Position.Y;
    local v34 = GetLights(v32, p29, Y);
    v33.Position = Orbit(0, Y);
    local v35 = v33["Traveling Glitter"];
    v35.Rate = v35.Rate * 2.5;
    v32.Parent = workspace.Particles;
    SetLights(v34, false);
    Emit(v33, true);
    local os_clock_ret = os.clock();
    local v36 = false;
    local v37 = 1;

    while true do
        local v38 = (os.clock() - os_clock_ret - 0.09) / 1.6;

        if v38 >= 1 then
            break;
        end;

        v33.Position = Orbit(math.max(v38, 0), Y);

        if v38 >= 0 and not v36 then
            SetTrailing(v33, true);
            v36 = true;
        end;

        local v39 = v34.Bulbs[v37];

        while v39 and v39.T <= v38 do
            SetBulb(v39, true);
            Emit(v39.Pop);
            v37 = v37 + 1;
            v39 = v34.Bulbs[v37];
        end;

        RunService.PreRender:Wait();
    end;

    v33.Position = Orbit(1, Y);
    SetTrailing(v33, false);
    SetLights(v34, true);
    Emit(v32.Twinkle);
    Emit(v32["Flash Core"]);

    for _, v in pairs(v34.Bulbs) do
        Emit(v.Pop);
    end;

    if p31 then
        FlashScreen(v32.Position, v33["Gold Ribbon"].Color.Keypoints[1].Value);
    end;

    if p30 and p30.Parent then
        u1.AddGlow(p29, p30);
    end;

    Debris:AddItem(v32, 4);
end;

function u1.AddGlow(p40, p41) -- Line: 159
    -- upvalues: LightChain (copy)
    local v42 = LightChain.TreeGlow:Clone();
    v42.CFrame = p40:GetPivot() * LightChain.TreeGlow.CFrame;
    v42.Parent = p41;
end;

function u1.Play(p43, p44, p45) -- Line: 165
    -- upvalues: u1 (copy)
    if (workspace.CurrentCamera.CFrame.Position - p43:GetPivot().Position).Magnitude > 300 then
        if p44 then
            u1.AddGlow(p43, p44);
        end;

        return;
    end;

    task.spawn(LightUp, p43, p44, p45);
end;

return u1;