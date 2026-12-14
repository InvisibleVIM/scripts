-- Decompiled with Potassium's decompiler.

local RuntimeLib = require(game:GetService("ReplicatedStorage"):WaitForChild("rbxts_include"):WaitForChild("RuntimeLib"));
local KnitClient = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@easy-games", "knit", "src").KnitClient;
local v1 = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "rbxts_include", "node_modules", "@rbxts", "services");
local CollectionService = v1.CollectionService;
local RunService = v1.RunService;
local Workspace = v1.Workspace;
local KnitController = RuntimeLib.import(script, script.Parent.Parent.Parent.Parent.Parent, "lib", "knit", "knit-controller").KnitController;
local LasersWinterMinigame = RuntimeLib.import(script, game:GetService("ReplicatedStorage"), "TS", "minigame", "lasers").LasersWinterMinigame;
local Color3_fromRGB_ret = Color3.fromRGB(0, 255, 220);
local Color3_fromRGB_ret2 = Color3.fromRGB(200, 255, 248);
local u2 = setmetatable({}, {
    __tostring = function() -- Line: 18, Name: __tostring
        return "LasersMinigameController";
    end,

    __index = KnitController
});
u2.__index = u2;

function u2.new(...) -- Line: 24
    -- upvalues: u2 (ref)
    local v3 = setmetatable({}, u2);

    return v3:constructor(...) or v3;
end;

function u2.constructor(p4, ...) -- Line: 28
    -- upvalues: KnitController (copy)
    KnitController.constructor(p4, ...);
    p4.Name = "LasersMinigameController";
    p4.lasers = {};
end;

function u2.KnitStart(u5) -- Line: 33
    -- upvalues: KnitController (copy), CollectionService (copy), LasersWinterMinigame (copy), Workspace (copy)
    KnitController.KnitStart(u5);
    CollectionService:GetInstanceAddedSignal(LasersWinterMinigame.LASER_TAG):Connect(function(p6) -- Line: 36
        -- upvalues: u5 (copy)
        return u5:addLaser(p6);
    end);
    CollectionService:GetInstanceRemovedSignal(LasersWinterMinigame.LASER_TAG):Connect(function(p7) -- Line: 39
        -- upvalues: u5 (copy)
        return u5:removeLaser(p7);
    end);

    local function _(p8) -- Line: 43
        -- upvalues: u5 (copy)
        return u5:addLaser(p8);
    end;

    for i, v in CollectionService:GetTagged(LasersWinterMinigame.LASER_TAG) do
        local _ = i - 1;
        u5:addLaser(v);
    end;

    Workspace:GetAttributeChangedSignal(LasersWinterMinigame.RUNNING_ATTRIBUTE):Connect(function() -- Line: 50
        -- upvalues: u5 (copy)
        return u5:updateRound();
    end);
    u5:updateRound();
end;

function u2.updateRound(u9) -- Line: 55
    -- upvalues: Workspace (copy), LasersWinterMinigame (copy), RunService (copy)
    local v10 = Workspace:GetAttribute(LasersWinterMinigame.RUNNING_ATTRIBUTE) == true;

    if v10 and not u9.renderConnection then
        u9.renderConnection = RunService.RenderStepped:Connect(function() -- Line: 58
            -- upvalues: u9 (copy)
            return u9:render();
        end);

        return;
    end;

    if not v10 and u9.renderConnection then
        u9.renderConnection:Disconnect();
        u9.renderConnection = nil;
    end;
end;

function u2.render(u11) -- Line: 66
    -- upvalues: Workspace (copy), LasersWinterMinigame (copy)
    local ServerTimeNow = Workspace:GetServerTimeNow();
    local u12 = {};
    local u13 = {};
    local lasers = u11.lasers;

    local function v17(u14) -- Line: 71
        -- upvalues: LasersWinterMinigame (ref), ServerTimeNow (copy), u11 (copy), u12 (copy), u13 (copy)
        local Travel = LasersWinterMinigame.getTravel(u14.startTime, u14.speed, ServerTimeNow);
        u14.warning.Transparency = Travel >= -u14.halfLength and 1 or (math.sin(ServerTimeNow * 14) / 2 + 0.5) * 0.5 + 0.2;
        u14.glow.Transparency = math.sin(ServerTimeNow * 20) * 0.15 + 0.55;
        local LaserCFrame = u11:getLaserCFrame(u14.origin, u14.direction, u14.cross, Travel);

        local function _(p15, p16) -- Line: 79
            -- upvalues: u12 (ref), u14 (copy), LaserCFrame (copy), u13 (ref)
            table.insert(u12, p15);
            table.insert(u13, LaserCFrame * u14.offsets[p16 + 1]);
        end;

        for i, v in u14.movingParts do
            table.insert(u12, v);
            table.insert(u13, LaserCFrame * u14.offsets[i - 1 + 1]);
        end;
    end;

    for i, v in lasers do
        v17(v, i, lasers);
    end;

    Workspace:BulkMoveTo(u12, u13, Enum.BulkMoveMode.FireCFrameChanged);
end;

function u2.addLaser(p18, p19) -- Line: 95
    -- upvalues: LasersWinterMinigame (copy), Color3_fromRGB_ret2 (copy), Color3_fromRGB_ret (copy), Workspace (copy)
    local Attribute = p19:GetAttribute("Origin");
    local Attribute2 = p19:GetAttribute("Direction");
    local Attribute3 = p19:GetAttribute("Cross");
    local Attribute4 = p19:GetAttribute("Speed");
    local Attribute5 = p19:GetAttribute("StartTime");
    local Attribute6 = p19:GetAttribute("HalfLength");

    if not (Attribute and (Attribute2 and (Attribute3 and (Attribute4 ~= nil and (Attribute5 ~= nil and (Attribute6 ~= 0 and (Attribute6 == Attribute6 and Attribute6))))))) then
        return nil;
    end;

    local Model = Instance.new("Model");
    Model.Name = "Laser";
    local v20 = Attribute6 * 2;
    local u21 = {};
    local u22 = {};

    local function _(p23, p24) -- Line: 110
        -- upvalues: Model (copy), u21 (copy), u22 (copy)
        p23.Parent = Model;
        table.insert(u21, p23);
        table.insert(u22, p24);
    end;

    local CFrame_new_ret = CFrame.new(0, LasersWinterMinigame.LASER_HEIGHT, 0);
    local v25 = p18:createPart(Vector3.new(v20, LasersWinterMinigame.LASER_THICKNESS, LasersWinterMinigame.LASER_THICKNESS), Color3_fromRGB_ret2, 0);
    v25.Shape = Enum.PartType.Cylinder;
    v25.Parent = Model;
    table.insert(u21, v25);
    table.insert(u22, CFrame_new_ret);
    local v26 = p18:createPart(Vector3.new(v20, 1.5, 1.5), Color3_fromRGB_ret, 0.6);
    v26.Shape = Enum.PartType.Cylinder;
    v26.Parent = Model;
    table.insert(u21, v26);
    table.insert(u22, CFrame_new_ret);
    local ParticleEmitter = Instance.new("ParticleEmitter");
    ParticleEmitter.Texture = "rbxasset://textures/particles/sparkles_main.dds";
    ParticleEmitter.Color = ColorSequence.new(Color3_fromRGB_ret);
    ParticleEmitter.LightEmission = 1;
    ParticleEmitter.Shape = Enum.ParticleEmitterShape.Box;
    ParticleEmitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume;
    ParticleEmitter.Rate = v20 * 1.5;
    ParticleEmitter.Lifetime = NumberRange.new(0.2, 0.45);
    ParticleEmitter.Speed = NumberRange.new(1, 3);
    ParticleEmitter.SpreadAngle = Vector2.new(180, 180);
    ParticleEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) });
    ParticleEmitter.Parent = v26;
    local v27 = p18:createPart(Vector3.new(v20, 0.1, 1.2), Color3_fromRGB_ret, 0.7);
    local CFrame_new_ret2 = CFrame.new(0, 0.06, 0);
    v27.Parent = Model;
    table.insert(u21, v27);
    table.insert(u22, CFrame_new_ret2);
    local v28 = p18:createPart(Vector3.new(v20 * 0.4, 0.12, 2), Color3_fromRGB_ret, 0.3);
    v28.CFrame = p18:getLaserCFrame(Attribute, Attribute2, Attribute3, -Attribute6 + 1) * CFrame.new(0, 0.06, 0);
    v28.Parent = Model;
    local LaserCFrame = p18:getLaserCFrame(Attribute, Attribute2, Attribute3, LasersWinterMinigame.TRAVEL_START);

    local function _(p29, p30) -- Line: 148
        -- upvalues: u22 (copy), LaserCFrame (copy)
        p29.CFrame = LaserCFrame * u22[p30 + 1];

        return p29.CFrame;
    end;

    for i, v in u21 do
        v.CFrame = LaserCFrame * u22[i - 1 + 1];
        local _ = v.CFrame;
    end;

    Model.Parent = Workspace;
    p18.lasers[p19] = {
        model = Model,
        origin = Attribute,
        direction = Attribute2,
        cross = Attribute3,
        speed = Attribute4,
        startTime = Attribute5,
        halfLength = Attribute6,
        movingParts = u21,
        offsets = u22,
        glow = v26,
        warning = v28
    };
end;

function u2.createPart(p31, p32, p33, p34) -- Line: 174
    local Part = Instance.new("Part");
    Part.Anchored = true;
    Part.CanCollide = false;
    Part.CanQuery = false;
    Part.CanTouch = false;
    Part.CastShadow = false;
    Part.Size = p32;
    Part.Color = p33;
    Part.Material = Enum.Material.Neon;
    Part.Transparency = p34;
    Part.TopSurface = Enum.SurfaceType.Smooth;
    Part.BottomSurface = Enum.SurfaceType.Smooth;

    return Part;
end;

function u2.removeLaser(p35, p36) -- Line: 189
    local v37 = p35.lasers[p36];

    if v37 ~= nil then
        v37.model:Destroy();
    end;

    p35.lasers[p36] = nil;
end;

function u2.getLaserCFrame(p38, p39, p40, p41, p42) -- Line: 200
    local v43 = p40:Cross(p41).Unit * -1;

    return CFrame.fromMatrix(p39 + p40 * p42, p41, v43);
end;

KnitClient.CreateController(u2.new());

return nil;