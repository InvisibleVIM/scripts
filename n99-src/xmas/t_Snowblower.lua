-- Decompiled with Potassium's decompiler.

local UserInputService = game:GetService("UserInputService");
local CollectionService = game:GetService("CollectionService");
local ContextActionService = game:GetService("ContextActionService");
local TweenService = game:GetService("TweenService");
local u1 = {};
u1.__index = u1;
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local Mouse = LocalPlayer:GetMouse();
local u2 = {
    Vacuum = "VacuumVFX",
    Shoot = "ShootVFX"
};
local u3 = {
    Vacuum = "VacuumButton",
    Shoot = "ShootButton"
};
local Color3_fromRGB_ret = Color3.fromRGB(70, 175, 255);
local TweenInfo_new_ret = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true);
local Color3_fromRGB_ret2 = Color3.fromRGB(40, 140, 255);
local NumberRange_new_ret = NumberRange.new(3, 5);
local NumberRange_new_ret2 = NumberRange.new(0.35, 0.6);
local NumberRange_new_ret3 = NumberRange.new(0.35, 0.55);
local Random_new_ret = Random.new();
local u4 = { "Vacuum", "Clods", "Blower" };

local function SetLoopSounds(p5: userdata?, p6: any) -- Line: 60
    -- upvalues: u4 (copy)
    local v7 = p5 and p5:IsA("Model") and p5.PrimaryPart;

    if not v7 then
        return;
    end;

    for _, v in u4 do
        local v8 = v7:FindFirstChild(v);

        if v8 and v8:IsA("Sound") then
            v8.Playing = p6[v] == true;
        end;
    end;
end;

Client.Events.SnowblowerSounds:Connect(function(p9, p10, p11) -- Line: 73
    -- upvalues: SetLoopSounds (copy)
    local v12 = p9.Character and p9.Character:FindFirstChild("ToolHandle");
    local v13;

    if v12 then
        v13 = v12:FindFirstChild("OriginalItem");
    else
        v13 = v12;
    end;

    if v13 and (v13.Value == p10 and type(p11) == "table") then
        SetLoopSounds(v12, p11);
    end;
end);

local function UpdateScale(p14: userdata) -- Line: 81
    local AbsoluteSize = p14.Parent.AbsoluteSize;
    p14.UIScale.Scale = math.min(AbsoluteSize.X, AbsoluteSize.Y) <= 500 and 1 or 0.7142857142857143;
end;

local function GetAimRay(p15: string?) -- Line: 86
    -- upvalues: UserInputService (copy), Client (copy), Mouse (copy)
    if p15 ~= "MobileButton" and not (UserInputService.TouchEnabled and Client.FirstPersonModule.IsVisible()) then
        return Mouse.UnitRay;
    end;

    local ViewportSize = workspace.CurrentCamera.ViewportSize;
    local GuiInset = game:GetService("GuiService"):GetGuiInset();
    Client.Interface.MobileCursor.Visible = true;

    return workspace.CurrentCamera:ScreenPointToRay(ViewportSize.X / 2, ViewportSize.Y / 2 - GuiInset.Y);
end;

local function GetAimPosition(p16: string?) -- Line: 96
    -- upvalues: GetAimRay (copy), Client (copy)
    local v17 = GetAimRay(p16);
    local v18 = workspace:Raycast(v17.Origin, v17.Direction * 500, Client.CollisionUtility.ProjectileParams);

    if v18 then
        return v18.Position, v18.Instance;
    end;

    return v17.Origin + v17.Direction * 500, nil;
end;

local function DistanceToCore(p19: userdata, p20: vector) -- Line: 105
    local v21 = p19.Size.Y / 2;
    local math_clamp_ret = math.clamp(p20.Y, p19.Position.Y - v21, p19.Position.Y + v21);

    return (p20 - Vector3.new(p19.Position.X, math_clamp_ret, p19.Position.Z)).Magnitude;
end;

local function IsSnowPart(p22: userdata?) -- Line: 111
    local v23;

    if p22 == nil or p22 == workspace.Terrain then
        v23 = false;
    else
        v23 = p22.Material == Enum.Material.Snow;
    end;

    return v23;
end;

local function GetEnemy(p24: userdata?) -- Line: 115
    if p24 then
        p24 = p24:FindFirstAncestorOfClass("Model");
    end;

    while p24 and not p24:HasTag("NPC") do
        p24 = p24:FindFirstAncestorOfClass("Model");
    end;

    if p24 and not (p24:GetAttribute("Dead") or (p24:GetAttribute("Tamed") or (p24:GetAttribute("NotAttackable") or p24:GetAttribute("NotDamageable")))) then
        return p24;
    end;

    return nil;
end;

local function PickFlowersInBeam(p25: vector, p26: vector) -- Line: 126
    -- upvalues: CollectionService (copy), Client (copy)
    local v27 = p26 - p25;
    local math_min_ret = math.min(v27.Magnitude, 25);

    if math_min_ret < 0.001 then
        return;
    end;

    local Unit = v27.Unit;

    for _, v in CollectionService:GetTagged("Flower") do
        local v28 = v:IsA("Model") and v.PrimaryPart;

        if v28 and (v:HasTag("Interaction") and v:IsDescendantOf(workspace)) then
            local v29 = (v28.Position - p25):Dot(Unit);
            local math_clamp_ret = math.clamp(v29, 0, math_min_ret);

            if math_clamp_ret * 2.5 / math_min_ret + 1.5 >= (v28.Position - (p25 + Unit * math_clamp_ret)).Magnitude then
                Client.InteractionHandler.CheckCollectCurrency(v, "Snowblower");
            end;
        end;
    end;
end;

local function UpdateSnowBar(p30: number) -- Line: 145
    -- upvalues: Client (copy)
    Client.Interface.SnowblowerFrame.ReserveBar.Fill.Position = UDim2.fromScale(0, 1 - math.clamp(p30 / 100, 0, 1) * 1.75);
end;

local function AimVFX(p31: userdata, p32: vector) -- Line: 150
    local v33 = p31:FindFirstChildOfClass("Weld");
    local v34;

    if v33 then
        v34 = v33:GetAttribute("BaseC0");
    else
        v34 = v33;
    end;

    if not (v34 and v33.Part0) then
        return;
    end;

    local Position = (v33.Part0.CFrame * v34).Position;
    local v35 = p32 - Position;

    if v35.Magnitude < 0.001 then
        return;
    end;

    v33.C0 = v33.Part0.CFrame:Inverse() * CFrame.lookAlong(Position, -v35.Unit);
end;

local function ParticleReach(p36: number, p37: number, p38: number) -- Line: 164
    if p37 > 0 then
        return p36 / (p37 * 0.6931471805599453) * (1 - 2 ^ (-p37 * p38));
    end;

    return p36 * p38;
end;

local function StretchVFX(p39: userdata, p40: number, p41: number, p42: boolean?) -- Line: 171
    local Start = p39:FindFirstChild("Start");
    local End = p39:FindFirstChild("End");

    if not (Start and End) then
        return;
    end;

    local v43 = Start:GetAttribute("BasePosition") or Start.Position;
    local v44 = End:GetAttribute("BasePosition") or End.Position;
    local Z = v43.Z;
    local Z2 = v44.Z;
    local v45 = (p40 - Z) / (Z2 - Z);
    local v46;

    if p42 then
        v46 = math.max(v45, 0.1);
    else
        v46 = math.max(v45, 1);
    end;

    local v47 = p39:GetAttribute("Stretch") or 1;

    if not p42 and v47 > v46 then
        local v48 = v46 + (v47 - v46) * math.exp(p41 * -6);

        if v48 - v46 >= 0.01 then
            v46 = v48;
        end;
    end;

    local v49 = p39:GetAttribute("SnowActive") == true;

    if p39:GetAttribute("Stretch") == v46 and p39:GetAttribute("StretchActive") == v49 then
        return;
    end;

    p39:SetAttribute("Stretch", v46);
    p39:SetAttribute("StretchActive", v49);
    local v50 = Z + (Z2 - Z) * v46;

    for _, descendant in p39:GetDescendants() do
        if descendant:IsA("ParticleEmitter") and descendant.Parent == p39 then
            local Attribute = descendant:GetAttribute("BaseSpeed");

            if not Attribute then
                Attribute = descendant.Speed;
                descendant:SetAttribute("BaseSpeed", Attribute);
            end;

            local Max = Attribute.Max;
            local Drag = descendant.Drag;
            local Max2 = descendant.Lifetime.Max;
            local v51;

            if Drag > 0 then
                v51 = Max / (Drag * 0.6931471805599453) * (1 - 2 ^ (-Drag * Max2));
            else
                v51 = Max * Max2;
            end;

            local v52 = v51 <= 0 and 1 or v50 / v51;
            descendant.Speed = NumberRange.new(Attribute.Min * v52, Attribute.Max * v52);
        elseif descendant:IsA("ParticleEmitter") then
            local Attribute = descendant:GetAttribute("BaseLifetime");

            if not Attribute then
                Attribute = descendant.Lifetime;
                descendant:SetAttribute("BaseLifetime", Attribute);
            end;

            descendant.Lifetime = NumberRange.new(Attribute.Min * v46, Attribute.Max * v46);
        elseif descendant:IsA("Attachment") then
            local Attribute = descendant:GetAttribute("BasePosition");

            if not Attribute then
                Attribute = descendant.Position;
                descendant:SetAttribute("BasePosition", Attribute);
            end;

            if v49 then
                Attribute = descendant:GetAttribute("ActivePosition") or Attribute;
            end;

            if Z < Attribute.Z then
                Attribute = Vector3.new(Attribute.X, Attribute.Y, Z + (Attribute.Z - Z) * v46);
            end;

            descendant.Position = Attribute;
        elseif descendant:IsA("Beam") then
            local Attribute = descendant:GetAttribute("BaseWidth0");

            if not Attribute then
                Attribute = descendant.Width0;
                descendant:SetAttribute("BaseWidth0", Attribute);
            end;

            local Attribute2 = descendant:GetAttribute("BaseWidth1");

            if not Attribute2 then
                Attribute2 = descendant.Width1;
                descendant:SetAttribute("BaseWidth1", Attribute2);
            end;

            if v49 then
                Attribute = descendant:GetAttribute("ActiveWidth0") or Attribute;
                Attribute2 = descendant:GetAttribute("ActiveWidth1") or Attribute2;
            end;

            descendant.Width0 = Attribute;
            descendant.Width1 = Attribute + (Attribute2 - Attribute) * math.min(v46, 1);
        end;
    end;
end;

local function IsSnowflakes(p53: userdata) -- Line: 246
    return p53.Name:sub(1, 10) == "Snowflakes";
end;

local function SetBeamSnowColour(p54: userdata, p55: boolean) -- Line: 250
    -- upvalues: Color3_fromRGB_ret2 (copy)
    local Attribute = p54:GetAttribute("BaseColor");
    local Attribute2 = p54:GetAttribute("BaseLightEmission");
    local Attribute3 = p54:GetAttribute("BaseBrightness");

    if Attribute == nil then
        Attribute = p54.Color;
        Attribute2 = p54.LightEmission;
        Attribute3 = p54.Brightness;
        p54:SetAttribute("BaseColor", Attribute);
        p54:SetAttribute("BaseLightEmission", Attribute2);
        p54:SetAttribute("BaseBrightness", Attribute3);
    end;

    if p55 then
        Attribute = ColorSequence.new(Color3_fromRGB_ret2);
    end;

    p54.Color = Attribute;
    p54.LightEmission = p55 and 0.5 or Attribute2;
    p54.Brightness = p55 and 3 or Attribute3;
    local Attribute4 = p54:GetAttribute("BaseTextureSpeed");

    if Attribute4 == nil then
        Attribute4 = p54.TextureSpeed;
        p54:SetAttribute("BaseTextureSpeed", Attribute4);
    end;

    if p55 then
        Attribute4 = p54:GetAttribute("ActiveTextureSpeed") or Attribute4;
    end;

    p54.TextureSpeed = Attribute4;
end;

local function SetVFXEnabled(p56: userdata, p57: string, p58: boolean, p59: boolean?) -- Line: 271
    -- upvalues: u2 (copy), SetBeamSnowColour (copy)
    local v60 = p56:FindFirstChild(p57, true);

    if not v60 then
        return;
    end;

    local v61;

    if p58 then
        v61 = p59 == true;
    else
        v61 = p58;
    end;

    v60:SetAttribute("SnowActive", v61);

    for _, descendant in v60:GetDescendants() do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") then
            local v62 = descendant.Name:sub(1, 10) == "Snowflakes";

            if not v62 then
                if p57 == u2.Vacuum then
                    v62 = descendant:IsA("ParticleEmitter");
                else
                    v62 = false;
                end;
            end;

            local v63;

            if p58 then
                v63 = p59 or not v62;
            else
                v63 = p58;
            end;

            descendant.Enabled = v63;

            if descendant:IsA("Beam") then
                local v64;

                if p58 then
                    v64 = p59 == true;
                else
                    v64 = p58;
                end;

                SetBeamSnowColour(descendant, v64);
            end;
        end;
    end;
end;

local function RestoreVFXWelds(p65: userdata, p66: userdata) -- Line: 288
    -- upvalues: u2 (copy)
    for _, v in u2 do
        local v67 = p65:FindFirstChild(v, true);
        local v68 = p66:FindFirstChild(v, true);

        if v68 then
            v68 = v68:FindFirstChildOfClass("Weld");
        end;

        if v67 and (v67:IsA("BasePart") and (v68 and (v68.Part0 and not v67:FindFirstChildOfClass("Weld")))) then
            local v69 = p65:FindFirstChild(v68.Part0.Name, true);

            if v69 and v69:IsA("BasePart") then
                local Weld = Instance.new("Weld");
                Weld.C0 = v68:GetAttribute("BaseC0") or v68.C0;
                Weld.C1 = v68.C1;
                Weld:SetAttribute("BaseC0", Weld.C0);
                Weld.Part0 = v69;
                Weld.Part1 = v67;
                Weld.Parent = v67;
            end;
        end;
    end;
end;

local RaycastParams_new_ret = RaycastParams.new();
RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Include;
RaycastParams_new_ret.FilterDescendantsInstances = { workspace.Terrain };

local function MeasurePile(p70: userdata) -- Line: 317
    -- upvalues: RaycastParams_new_ret (copy)
    local u71 = p70.Position.Y - p70.Size.Y / 2;
    local Position = p70.Position;
    local u72 = u71 + p70.Size.Y * 1.2 + 10;

    local function SurfaceHeight(p73: number, p74: number) -- Line: 321
        -- upvalues: u72 (copy), u71 (copy), RaycastParams_new_ret (ref)
        local v75 = workspace:Raycast(Vector3.new(p73, u72, p74), Vector3.new(0, u71 - 1 - u72, 0), RaycastParams_new_ret);

        if v75 then
            v75 = v75.Position.Y - u71;
        end;

        return v75;
    end;

    local v76 = workspace:Raycast(Vector3.new(Position.X, u72, Position.Z), Vector3.new(0, u71 - 1 - u72, 0), RaycastParams_new_ret);

    if v76 then
        v76 = v76.Position.Y - u71;
    end;

    if not v76 or v76 < 0.5 then
        return nil, nil;
    end;

    local v77 = p70.Size.Y * 0.55 + 8;
    local v78 = {};

    for i = 1, 8 do
        local v79 = (i - 1) / 8 * 2 * 3.141592653589793;
        local math_cos_ret = math.cos(v79);
        local math_sin_ret = math.sin(v79);
        local _ = i;

        for i2 = 0.5, v77, 0.5 do
            local v80 = workspace:Raycast(Vector3.new(Position.X + math_cos_ret * i2, u72, Position.Z + math_sin_ret * i2), Vector3.new(0, u71 - 1 - u72, 0), RaycastParams_new_ret);

            if v80 then
                v80 = v80.Position.Y - u71;
            end;

            if not v80 or v80 <= 0 then
                table.insert(v78, i2 - 0.25);
                break;
            end;

            local v81;

            if v80 < v76 * 0.9 then
                local v82 = i2 / math.sqrt(1 - v80 / v76);
                table.insert(v78, v82);
                v81 = i2;
            else
                v81 = i2;
            end;
        end;
    end;

    table.sort(v78);

    return v76, v78[math.ceil(#v78 / 2)];
end;

local function CanSeePile(p83: vector, p84: vector, p85: vector, p86: userdata) -- Line: 349
    local v87 = CFrame.lookAt(p83, p84).RightVector * p85.X * 0.4;
    local v88 = p84 + Vector3.new(0, p85.Y * 0.6, 0);

    for _, v in { p84 + Vector3.new(0, p85.Y, 0), v88 + v87, v88 - v87 } do
        if not workspace:Raycast(p83, v - p83, p86) then
            return true;
        end;
    end;

    return false;
end;

local function SuckSnowPiece(u89: userdata, p90: vector) -- Line: 360
    -- upvalues: Random_new_ret (copy), NumberRange_new_ret2 (copy), Client (copy), NumberRange_new_ret3 (copy)
    local u91 = game.ReplicatedStorage.Assets.Christmas.SnowPiece:Clone();
    local u92 = u91.Size * Random_new_ret:NextNumber(NumberRange_new_ret2.Min, NumberRange_new_ret2.Max);
    local u93 = p90 + Random_new_ret:NextUnitVector() * Random_new_ret:NextNumber() * Vector3.new(2.5, 1, 2.5);
    local v94 = Random_new_ret:NextNumber(0.5, 1.5);
    local Vector3_new_ret = Vector3.new(0, v94, 0);
    local u95 = Random_new_ret:NextUnitVector();
    local u96 = Random_new_ret:NextNumber(3.141592653589793, 9.42477796076938);
    u91.Size = u92;
    u91.Position = u93;
    u91.Anchored = true;
    u91.CanCollide = false;
    u91.CanQuery = false;
    u91.CanTouch = false;
    u91.CastShadow = false;
    u91.Parent = workspace.Particles;
    local v99 = Client.TweenModule.new(function(p97) -- Line: 374
        -- upvalues: u89 (copy), u93 (copy), Vector3_new_ret (copy), u91 (copy), u95 (copy), u96 (copy), u92 (copy)
        if not u89:IsDescendantOf(workspace) then
            return true;
        end;

        local v98 = u93:Lerp(u89.Position, p97) + Vector3_new_ret * math.sin(p97 * 3.141592653589793);
        u91.CFrame = CFrame.new(v98) * CFrame.fromAxisAngle(u95, u96 * p97);
        u91.Size = u92 * (1 - 0.75 * p97);
    end, Random_new_ret:NextNumber(NumberRange_new_ret3.Min, NumberRange_new_ret3.Max), "Quad", "In");
    v99:BindToComplete(function() -- Line: 382
        -- upvalues: u91 (copy)
        u91:Destroy();
    end);
    v99:Play();
end;

function u1.new(p100, p101) -- Line: 388
    -- upvalues: u1 (copy)
    local v102 = setmetatable({}, u1);
    v102.Model = p100;
    v102.RealModel = p101;

    for i, v in pairs(v102.RealModel:GetAttributes()) do
        v102[i] = v;
    end;

    return v102;
end;

function u1.Break(p103) -- Line: 401
    -- upvalues: Client (copy)
    p103.Broken = true;
    Client.InventoryHandler.ClearItemFromInventory(p103.RealModel);
end;

function u1.ShowVFX(p104: table, p105: userdata?, p106: string?, p107: boolean?) -- Line: 406
    -- upvalues: SetVFXEnabled (copy)
    if p104.VFXModel == p105 and (p104.VFXName == p106 and p104.VFXSnowflakes == p107) then
        return;
    end;

    if p104.VFXModel and (p104.VFXName and (p104.VFXModel ~= p105 or p104.VFXName ~= p106)) then
        SetVFXEnabled(p104.VFXModel, p104.VFXName, false);
    end;

    p104.VFXModel = p105;
    p104.VFXName = p106;
    p104.VFXSnowflakes = p107;

    if p105 and p106 then
        SetVFXEnabled(p105, p106, true, p107);
    end;
end;

function u1.GetVisibleModel(p108) -- Line: 419
    -- upvalues: Client (copy), RestoreVFXWelds (copy)
    if not Client.FirstPersonModule.IsVisible() then
        return p108.Model;
    end;

    local Tool = Client.FirstPersonModule.GetTool();

    if Tool then
        RestoreVFXWelds(Tool, p108.RealModel);
    end;

    return Tool;
end;

function u1.EmitDryBurst(p109: table, p110: vector) -- Line: 430
    -- upvalues: u2 (copy), AimVFX (copy)
    local VisibleModel = p109:GetVisibleModel();

    if VisibleModel then
        VisibleModel = VisibleModel:FindFirstChild(u2.Shoot, true);
    end;

    if not VisibleModel then
        return;
    end;

    AimVFX(VisibleModel, p110);

    for _, descendant in VisibleModel:GetDescendants() do
        if descendant:IsA("ParticleEmitter") and descendant.Name:find("Steam") then
            descendant:Emit(descendant:GetAttribute("EmitCount") or 1);
        end;
    end;
end;

function u1.SuckSnowPieces(p111: table, p112: vector) -- Line: 444
    -- upvalues: u2 (copy), Random_new_ret (copy), NumberRange_new_ret (copy), SuckSnowPiece (copy)
    local VisibleModel = p111:GetVisibleModel();

    if VisibleModel then
        VisibleModel = VisibleModel:FindFirstChild(u2.Vacuum, true);
    end;

    if not VisibleModel then
        return;
    end;

    local RaycastParams_new_ret2 = RaycastParams.new();
    RaycastParams_new_ret2.FilterType = Enum.RaycastFilterType.Include;
    RaycastParams_new_ret2.FilterDescendantsInstances = { workspace.Terrain };
    local v113 = workspace:Raycast(p112 + Vector3.new(0, 25, 0), Vector3.new(0, -25, 0), RaycastParams_new_ret2);

    if v113 then
        p112 = v113.Position;
    end;

    for i = 1, Random_new_ret:NextInteger(NumberRange_new_ret.Min, NumberRange_new_ret.Max) do
        task.delay(Random_new_ret:NextNumber(0, 0.2), SuckSnowPiece, VisibleModel, p112);
        local _ = i;
    end;
end;

function u1.UpdateVFX(p114: table, p115: number, p116: vector) -- Line: 460
    -- upvalues: u2 (copy), AimVFX (copy), StretchVFX (copy)
    local LockTarget = p114.LockTarget;
    local v117;

    if p114.Mode == "Vacuum" and (p114.SnowActive == true and LockTarget ~= nil) then
        v117 = LockTarget:IsDescendantOf(workspace);
    else
        v117 = false;
    end;

    local VisibleModel = p114:GetVisibleModel();
    local v118 = u2[p114.Mode];

    if p114.Mode == "Shoot" and (p114.RealModel:GetAttribute("Snow") or 0) <= 0 then
        v118 = nil;
    end;

    p114:ShowVFX(VisibleModel, v118, p114.SnowActive == true);
    local v119 = VisibleModel and p114.VFXName and VisibleModel:FindFirstChild(p114.VFXName, true);

    if v119 then
        AimVFX(v119, p116);

        if v117 then
            p116 = LockTarget.Position;
        end;

        local v120 = not v119:IsA("BasePart") and 0 or (p116 - v119.Position).Magnitude;

        if p114.Mode == "Shoot" then
            StretchVFX(v119, math.min(v120, 25), p115, true);

            return;
        end;

        StretchVFX(v119, not p114.SnowActive and 0 or v120, p115, v117);
    end;
end;

function u1.CheckPhysics(p121: table, p122: vector, p123: userdata?) -- Line: 482
    -- upvalues: LocalPlayer (copy), u2 (copy), PickFlowersInBeam (copy), Client (copy), GetEnemy (copy), CollectionService (copy)
    local v124 = p121.RealModel:GetAttribute("Snow") or 0;
    p121.SnowActive = false;
    p121.LockTarget = nil;
    local v125;

    if p121.Mode == "Vacuum" then
        v125 = "RequestVacuumSnow";
    else
        if p121.Mode ~= "Shoot" or v124 <= 0 then
            return;
        end;

        v125 = "RequestShootSnow";
    end;

    local v126 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart");

    if not v126 then
        return;
    end;

    if v125 == "RequestVacuumSnow" then
        local VisibleModel = p121:GetVisibleModel();

        if VisibleModel then
            VisibleModel = VisibleModel:FindFirstChild(u2.Vacuum, true);
        end;

        local v127;

        if VisibleModel and VisibleModel:IsA("BasePart") then
            v127 = VisibleModel.Position;
        else
            v127 = v126.Position;
        end;

        PickFlowersInBeam(v127, p122);
    end;

    if v125 == "RequestVacuumSnow" and p121.RealModel:GetAttribute("CanVacuumSnowParts") then
        local v128;

        if p123 == nil or p123 == workspace.Terrain then
            v128 = false;
        else
            v128 = p123.Material == Enum.Material.Snow;
        end;

        if v128 and (p122 - v126.Position).Magnitude <= 25 then
            p121.SnowActive = v124 < 100;
            local v129;

            if p123.Size.Magnitude <= 20 then
                v129 = p123;
            else
                v129 = nil;
            end;

            p121.LockTarget = v129;
            Client.Events.RequestVacuumSnowPart:FireServer(p123, p121.RealModel);

            return;
        end;
    end;

    if v125 == "RequestShootSnow" and (p122 - v126.Position).Magnitude <= 25 then
        local v130 = GetEnemy(p123);

        if v130 then
            p121.SnowActive = true;
            Client.Events.RequestShootSnowEnemy:FireServer(v130, p121.RealModel);

            return;
        end;

        if p123 and p123:HasTag("SnowblowerTarget") then
            p121.SnowActive = true;
            Client.Events.RequestShootSnowTarget:FireServer(p123, p122, p121.RealModel);

            return;
        end;
    end;

    local v131 = v125 == "RequestShootSnow" and 1 or 4;
    local v132 = nil;

    for _, v in CollectionService:GetTagged("SnowPile") do
        if v:IsA("BasePart") and v:IsDescendantOf(workspace) then
            local v133 = v:GetAttribute("PileRadius") or 0;
            local v134 = v.Size.Y / 2;
            local math_clamp_ret = math.clamp(p122.Y, v.Position.Y - v134, v.Position.Y + v134);
            local v135 = (p122 - Vector3.new(v.Position.X, math_clamp_ret, v.Position.Z)).Magnitude - v133;

            if v135 <= v131 then
                local Position = v126.Position;
                local v136 = v.Size.Y / 2;
                local math_clamp_ret2 = math.clamp(Position.Y, v.Position.Y - v136, v.Position.Y + v136);

                if (Position - Vector3.new(v.Position.X, math_clamp_ret2, v.Position.Z)).Magnitude - v133 <= 25 then
                    v132 = v;
                    v131 = v135;
                end;
            end;
        end;
    end;

    if not v132 then
        if v125 == "RequestShootSnow" then
            local v137;

            if p123 == nil or p123 == workspace.Terrain then
                v137 = false;
            else
                v137 = p123.Material == Enum.Material.Snow;
            end;

            if (v137 or p123 and p123.Material == Enum.Material.Ice) and (p122 - v126.Position).Magnitude <= 25 then
                p121.SnowActive = true;
                Client.Events.RequestCreateSnowPile:FireServer(p122, p121.RealModel);
            end;
        end;

        return;
    end;

    p121.SnowActive = v125 == "RequestVacuumSnow" and true or v132.Size.Y < 25;
    local v138;

    if v125 == "RequestVacuumSnow" then
        v138 = v132;
    else
        v138 = nil;
    end;

    p121.LockTarget = v138;
    Client.Events[v125]:FireServer(v132, p121.RealModel);
end;

function u1.PlayStall(p139) -- Line: 542
    -- upvalues: Client (copy)
    local v140 = p139.Model.PrimaryPart and p139.Model.PrimaryPart:FindFirstChild("BlowerStall");

    if v140 then
        Client.ToolModule.PlayToolSound(p139, v140);
    end;
end;

function u1.UpdateSounds(p141: table, p142: boolean) -- Line: 549
    -- upvalues: SetLoopSounds (copy), Client (copy)
    local v143 = p141.RealModel:GetAttribute("Snow") or 0;
    local v144 = {};
    local v145;

    if p142 then
        v145 = p141.Mode == "Vacuum";
    else
        v145 = p142;
    end;

    v144.Vacuum = v145;
    local v146;

    if p142 then
        if p141.Mode == "Vacuum" then
            v146 = p141.SnowActive == true;
        else
            v146 = false;
        end;
    else
        v146 = p142;
    end;

    v144.Clods = v146;
    local v147;

    if p142 then
        if p141.Mode == "Shoot" then
            v147 = v143 > 0;
        else
            v147 = false;
        end;
    else
        v147 = p142;
    end;

    v144.Blower = v147;
    local v148 = p141.SoundState or {
        Vacuum = false,
        Clods = false,
        Blower = false
    };

    if v148.Blower and not (v144.Blower or (not p142 or p141.Mode ~= "Shoot")) then
        p141:PlayStall();
    end;

    if v148.Vacuum == v144.Vacuum and (v148.Clods == v144.Clods and v148.Blower == v144.Blower) then
        return;
    end;

    p141.SoundState = v144;
    SetLoopSounds(p141.Model, v144);
    Client.Events.SnowblowerSounds:FireOtherClients(p141.RealModel, v144);
end;

function u1.FindAutoTarget(p149) -- Line: 568
    -- upvalues: LocalPlayer (copy), Client (copy), CollectionService (copy), CanSeePile (copy)
    local v150 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart");

    if not v150 then
        return nil;
    end;

    local Position = v150.Position;
    local Unit = (v150.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit;
    local FilterDescendantsInstances = Client.CollisionUtility.ProjectileParams.FilterDescendantsInstances;
    table.insert(FilterDescendantsInstances, workspace.Terrain);
    table.insert(FilterDescendantsInstances, workspace.Characters);
    table.insert(FilterDescendantsInstances, LocalPlayer.Character);
    local RaycastParams_new_ret2 = RaycastParams.new();
    RaycastParams_new_ret2.FilterType = Enum.RaycastFilterType.Exclude;
    RaycastParams_new_ret2.FilterDescendantsInstances = FilterDescendantsInstances;

    local function IsInFront(p151: vector) -- Line: 583
        -- upvalues: Position (copy), Unit (copy)
        local v152 = (p151 - Position) * Vector3.new(1, 0, 1);

        return v152.Magnitude < 1 and true or v152.Unit:Dot(Unit) >= 0.7071067811865476;
    end;

    local v153 = 25;
    local v154 = nil;

    for _, v in CollectionService:GetTagged("SnowPile") do
        if v:IsA("BasePart") and v:IsDescendantOf(workspace) then
            local v155 = v:GetAttribute("PileRadius") or 0;
            local v156 = v.Size.Y / 2;
            local math_clamp_ret = math.clamp(Position.Y, v.Position.Y - v156, v.Position.Y + v156);
            local v157 = (Position - Vector3.new(v.Position.X, math_clamp_ret, v.Position.Z)).Magnitude - v155;

            if v157 <= v153 then
                local v158 = (v.Position - Position) * Vector3.new(1, 0, 1);

                if (v158.Magnitude < 1 and true or v158.Unit:Dot(Unit) >= 0.7071067811865476) and CanSeePile(Position, v.Position - Vector3.new(0, v.Size.Y / 2, 0), Vector3.new(v155 * 2, v.Size.Y, v155 * 2), RaycastParams_new_ret2) then
                    v154 = v;
                    v153 = v157;
                end;
            end;
        end;
    end;

    for _, v in CollectionService:GetTagged("Flower") do
        local v159 = v:IsA("Model") and v.PrimaryPart;

        if v159 and (v:HasTag("Interaction") and (not v:GetAttribute("QueuedToTake") and v:IsDescendantOf(workspace))) then
            local Magnitude = (v159.Position - Position).Magnitude;

            if Magnitude <= v153 then
                local v160 = (v159.Position - Position) * Vector3.new(1, 0, 1);

                if v160.Magnitude < 1 and true or v160.Unit:Dot(Unit) >= 0.7071067811865476 then
                    local v161 = workspace:Raycast(Position, v159.Position - Position, RaycastParams_new_ret2);

                    if not v161 or v161.Instance:IsDescendantOf(v) then
                        v154 = v159;
                        v153 = Magnitude;
                    end;
                end;
            end;
        end;
    end;

    return v154;
end;

function u1.ToggleAutoFire(u162) -- Line: 616
    -- upvalues: Client (copy)
    u162.AutoFire = not u162.AutoFire;
    Client.GuiButtonHandler.RefreshButtonStyles();
    local u163 = (u162.AutoFireCount or 0) + 1;
    u162.AutoFireCount = u163;

    if u162.AutoFire then
        task.spawn(function() -- Line: 627
            -- upvalues: u162 (copy), u163 (copy)
            while u162.Equipped and u162.AutoFireCount == u163 do
                local v164;

                if u162.Mode == "Vacuum" then
                    v164 = u162:FindAutoTarget();
                else
                    v164 = nil;
                end;

                u162.AutoTarget = v164;

                if u162.AutoTarget and not u162.ActiveSource then
                    u162:Activate(nil, "AutoFire");
                elseif not u162.AutoTarget and u162.ActiveSource == "AutoFire" then
                    u162:Deactivate();
                end;

                task.wait(0.2);
            end;
        end);

        return;
    end;

    if u162.ActiveSource == "AutoFire" then
        u162:Deactivate();
    end;
end;

function u1.GetAim(p165: table, p166: string?) -- Line: 640
    -- upvalues: GetAimPosition (copy)
    if p166 == "AutoFire" and p165.AutoTarget then
        return p165.AutoTarget.Position, p165.AutoTarget;
    end;

    return GetAimPosition(p166);
end;

function u1.Activate(u167: table, p168, u169: string?) -- Line: 647
    -- upvalues: Client (copy), GetAimPosition (copy)
    if u167.Automatic and (u169 ~= "MobileButton" and (u169 ~= "AutoFire" and Client.GuiButtonHandler.GetCurrentPlatform() == "Touch")) then
        return;
    end;

    local u170 = (u167.ActiveCount or 0) + 1;
    u167.ActiveCount = u170;
    u167.ActiveSource = u169 or "Manual";

    if u167.Mode == "Shoot" and (u167.RealModel:GetAttribute("Snow") or 0) <= 0 then
        u167:EmitDryBurst(GetAimPosition(u169));
        u167:PlayStall();
    end;

    task.spawn(function() -- Line: 661
        -- upvalues: u167 (copy), u170 (copy), u169 (copy)
        while u167.ActiveCount == u170 do
            local task_wait_ret = task.wait();

            if u167.ActiveCount ~= u170 then
                break;
            end;

            u167:UpdateVFX(task_wait_ret, u167:GetAim(u169));
        end;
    end);
    task.spawn(function() -- Line: 671
        -- upvalues: u167 (copy), u170 (copy), u169 (copy)
        while u167.ActiveCount == u170 do
            u167:CheckPhysics(u167:GetAim(u169));
            u167:UpdateSounds(true);
            task.wait(0.2);
        end;
    end);
end;

function u1.Deactivate(p171) -- Line: 680
    p171.ActiveCount = (p171.ActiveCount or 0) + 1;
    p171.ActiveSource = nil;
    p171.SnowActive = false;
    p171.LockTarget = nil;
    p171:ShowVFX(nil, nil);
    p171:UpdateSounds(false);
end;

function u1.SetMode(p172: table, p173: string) -- Line: 689
    -- upvalues: Client (copy), u3 (copy)
    if p172.ActiveSource == "AutoFire" then
        p172:Deactivate();
    end;

    p172.Mode = p173;

    if p173 == "Vacuum" and Client.GuiButtonHandler.GetCurrentPlatform() == "Touch" then
        Client.GuiButtonHandler.ShowButton("Auto Fire", 7);
    else
        Client.GuiButtonHandler.HideButton("Auto Fire");
    end;

    p172.RealModel:SetAttribute("Mode", p173);
    local SnowblowerFrame = Client.Interface.SnowblowerFrame;

    for i, v in u3 do
        SnowblowerFrame[v].Image = i == p173 and "rbxassetid://76410060433113" or "rbxassetid://111421143798639";
        SnowblowerFrame[v].ImageColor3 = Color3.new(1, 1, 1);
    end;
end;

function u1.SwitchMode(p174: table, p175: string) -- Line: 707
    -- upvalues: Client (copy)
    if p175 == p174.Mode then
        return;
    end;

    p174:SetMode(p175);
    local v176 = p174.Model.PrimaryPart and p174.Model.PrimaryPart:FindFirstChild("ModeSwitch");

    if v176 then
        Client.ToolModule.PlayToolSound(p174, v176);
    end;
end;

function u1.ToggleMode(p177) -- Line: 718
    p177:SwitchMode(p177.Mode == "Vacuum" and "Shoot" or "Vacuum");
end;

function u1.UpdatePileHighlights(p178: table, p179: userdata, p180: any, p181: any, p182: userdata) -- Line: 722
    -- upvalues: LocalPlayer (copy), CollectionService (copy), MeasurePile (copy), CanSeePile (copy)
    local v183 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart");
    local v184 = {};
    local v185 = {};

    if v183 then
        local Tagged = CollectionService:GetTagged("SnowPile");
        local table_clone_ret = table.clone(Tagged);
        table.insert(table_clone_ret, LocalPlayer.Character);
        table.insert(table_clone_ret, workspace.Particles);
        table.insert(table_clone_ret, workspace.Terrain);
        local RaycastParams_new_ret2 = RaycastParams.new();
        RaycastParams_new_ret2.FilterType = Enum.RaycastFilterType.Exclude;
        RaycastParams_new_ret2.FilterDescendantsInstances = table_clone_ret;
        local Position = workspace.CurrentCamera.CFrame.Position;

        for _, v in Tagged do
            if v:IsA("BasePart") and v:IsDescendantOf(workspace) then
                local Position2 = v183.Position;
                local v186 = v.Size.Y / 2;
                local math_clamp_ret = math.clamp(Position2.Y, v.Position.Y - v186, v.Position.Y + v186);

                if (Position2 - Vector3.new(v.Position.X, math_clamp_ret, v.Position.Z)).Magnitude <= 60 then
                    v185[v] = true;
                    local v187 = v.Position - Vector3.new(0, v.Size.Y / 2, 0);
                    local v188 = p181[v];

                    if not v188 or v188.Height ~= v.Size.Y then
                        v188 = {
                            Height = v.Size.Y,
                            ChangedAt = os.clock()
                        };
                        p181[v] = v188;
                    end;

                    if not v188.Size or os.clock() - v188.ChangedAt < 2 then
                        local v189, v190 = MeasurePile(v);

                        if v189 and v190 then
                            local math_max_ret = math.max(v190 - 0.25, 0.5);
                            local math_max_ret2 = math.max(v189 - 0.25, 0.5);
                            v188.Size = Vector3.new(math_max_ret * 2, math_max_ret2, math_max_ret * 2);
                        end;
                    end;

                    local Size = v188.Size;

                    if Size and CanSeePile(Position, v187, Size, RaycastParams_new_ret2) then
                        v184[v] = true;
                        local v191 = p180[v];

                        if not v191 then
                            v191 = p182:Clone();
                            v191.Color = workspace.Terrain:GetMaterialColor(Enum.Material.Snow);
                            p180[v] = v191;
                        end;

                        if v191.Size ~= Size then
                            v191.Size = Size;
                        end;

                        v191.CFrame = CFrame.new(v187 + Vector3.new(0, Size.Y / 2, 0));
                        v191.Parent = p179;
                    end;
                end;
            end;
        end;
    end;

    for i, v in p180 do
        if not v184[i] then
            v:Destroy();
            p180[i] = nil;
        end;
    end;

    for i in p181 do
        if not v185[i] then
            p181[i] = nil;
        end;
    end;
end;

function u1.StartPileHighlights(u192) -- Line: 782
    -- upvalues: Color3_fromRGB_ret (copy), TweenService (copy), TweenInfo_new_ret (copy)
    local SnowPileOutline = game.ReplicatedStorage.Assets.Christmas:FindFirstChild("SnowPileOutline");

    if not SnowPileOutline then
        return;
    end;

    local Model = Instance.new("Model");
    Model.Name = "SnowPileHighlights";
    local Highlight = Instance.new("Highlight");
    Highlight.FillColor = Color3_fromRGB_ret;
    Highlight.OutlineColor = Color3_fromRGB_ret;
    Highlight.FillTransparency = 0.75;
    Highlight.OutlineTransparency = 0;
    Highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop;
    Highlight.Parent = Model;
    Model.Parent = workspace.Particles;
    u192.HighlightModel = Model;
    u192.HighlightTween = TweenService:Create(Highlight, TweenInfo_new_ret, {
        FillTransparency = 0.35
    });
    u192.HighlightTween:Play();
    local u193 = {};
    local u194 = {};
    task.spawn(function() -- Line: 801
        -- upvalues: u192 (copy), Model (copy), u193 (copy), u194 (copy), SnowPileOutline (copy)
        while u192.HighlightModel == Model do
            u192:UpdatePileHighlights(Model, u193, u194, SnowPileOutline);
            task.wait(0.25);
        end;
    end);
end;

function u1.StopPileHighlights(p195) -- Line: 809
    if p195.HighlightTween then
        p195.HighlightTween:Cancel();
        p195.HighlightTween = nil;
    end;

    if p195.HighlightModel then
        p195.HighlightModel:Destroy();
        p195.HighlightModel = nil;
    end;
end;

function u1.OnEquip(u196) -- Line: 820
    -- upvalues: Client (copy), u3 (copy), RestoreVFXWelds (copy), ContextActionService (copy)
    u196.Equipped = true;
    Client.GuiButtonHandler.ShowButton("Shoot");
    local SnowblowerFrame = Client.Interface.SnowblowerFrame;
    local AbsoluteSize = SnowblowerFrame.Parent.AbsoluteSize;
    SnowblowerFrame.UIScale.Scale = math.min(AbsoluteSize.X, AbsoluteSize.Y) <= 500 and 1 or 0.7142857142857143;
    u196.ScaleConnection = SnowblowerFrame.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() -- Line: 825
        -- upvalues: SnowblowerFrame (copy)
        local v197 = SnowblowerFrame;
        local AbsoluteSize2 = v197.Parent.AbsoluteSize;
        v197.UIScale.Scale = math.min(AbsoluteSize2.X, AbsoluteSize2.Y) <= 500 and 1 or 0.7142857142857143;
    end);
    u196:SetMode(u196.Mode or "Vacuum");
    local v198 = u196.RealModel:GetAttribute("Snow") or 0;
    Client.Interface.SnowblowerFrame.ReserveBar.Fill.Position = UDim2.fromScale(0, 1 - math.clamp(v198 / 100, 0, 1) * 1.75);
    u196.SnowConnection = u196.RealModel:GetAttributeChangedSignal("Snow"):Connect(function() -- Line: 830
        -- upvalues: u196 (copy), Client (ref)
        local v199 = u196.RealModel:GetAttribute("Snow") or 0;
        Client.Interface.SnowblowerFrame.ReserveBar.Fill.Position = UDim2.fromScale(0, 1 - math.clamp(v199 / 100, 0, 1) * 1.75);
    end);
    u196.ButtonConnections = {};

    for i, v in u3 do
        table.insert(u196.ButtonConnections, SnowblowerFrame[v].Activated:Connect(function() -- Line: 835
            -- upvalues: u196 (copy), i (copy)
            u196:SwitchMode(i);
        end));
    end;

    table.insert(u196.ButtonConnections, Client.Events.RequestReloadWeapon:Connect(function() -- Line: 839
        -- upvalues: u196 (copy)
        u196:ToggleMode();
    end));
    table.insert(u196.ButtonConnections, Client.Events.SnowPileVacuumed:Connect(function(p200) -- Line: 842
        -- upvalues: u196 (copy)
        u196:SuckSnowPieces(p200);
    end));
    table.insert(u196.ButtonConnections, Client.Events.FirstPersonToggled:Connect(function() -- Line: 845
        -- upvalues: Client (ref), RestoreVFXWelds (ref), u196 (copy)
        local Tool = Client.FirstPersonModule.GetTool();

        if Tool then
            RestoreVFXWelds(Tool, u196.RealModel);
        end;
    end));
    ContextActionService:BindActionAtPriority("SnowblowerMode", function(p201, p202) -- Line: 851
        -- upvalues: Client (ref), u196 (copy)
        if not Client.PlayerHandler.Alive then
            return Enum.ContextActionResult.Pass;
        end;

        if p202 ~= Enum.UserInputState.Begin then
            return Enum.ContextActionResult.Pass;
        end;

        u196:ToggleMode();

        return Enum.ContextActionResult.Sink;
    end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.R, Enum.KeyCode.ButtonY);
    Client.GuiButtonHandler.ShowButton("Swap Mode");
    SnowblowerFrame.Visible = true;
    u196:StartPileHighlights();
end;

function u1.OnUnequip(p203) -- Line: 866
    -- upvalues: Client (copy), ContextActionService (copy)
    p203.Equipped = false;
    p203.ActiveCount = (p203.ActiveCount or 0) + 1;
    p203.LockTarget = nil;
    p203:ShowVFX(nil, nil);
    p203:UpdateSounds(false);
    p203:StopPileHighlights();
    Client.GuiButtonHandler.HideButton("Shoot");
    Client.GuiButtonHandler.HideButton("Swap Mode");
    Client.GuiButtonHandler.HideButton("Auto Fire");
    ContextActionService:UnbindAction("SnowblowerMode");

    if p203.ScaleConnection then
        p203.ScaleConnection:Disconnect();
        p203.ScaleConnection = nil;
    end;

    if p203.ButtonConnections then
        for _, v in p203.ButtonConnections do
            v:Disconnect();
        end;

        p203.ButtonConnections = nil;
    end;

    if p203.SnowConnection then
        p203.SnowConnection:Disconnect();
        p203.SnowConnection = nil;
    end;

    Client.Interface.SnowblowerFrame.Visible = false;
end;

return u1;