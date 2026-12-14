-- Decompiled with Potassium's decompiler.

local RunService = game:GetService("RunService");
local Players = game:GetService("Players");
local Maid = require(game.ReplicatedStorage.Util.Maid);
local AttributeCounter = require(game.ReplicatedStorage.Util.AttributeCounter);
local script_Animations = require(script.Animations);
local script_CameraTarget = require(script.CameraTarget);
require(script.Types);
local Global = require(game.ReplicatedStorage.Global);
local u1 = {};
u1.__index = u1;
local u2 = Enum.RenderPriority.Camera.Value + 1;
local u3 = {};
local u4 = 0;
local u5 = nil;

local function clampWeight(p6: number) -- Line: 33
    return math.clamp(p6, 0, 1);
end;

local function getControllerBlendCFrame(p7) -- Line: 37
    return p7._fadeOutCFrame or p7._currentCFrame;
end;

local function applyFieldOfView(p8: table) -- Line: 41
    local v9 = false;

    for _, v in p8.Controllers do
        if v._currentFieldOfView ~= nil and v._weight > 0.0001 then
            v9 = true;
            break;
        end;
    end;

    local Camera = p8.Camera;

    if not v9 then
        if not p8.IsFieldOfViewControlled then
            p8.PreviousFieldOfView = Camera.FieldOfView;

            return;
        end;

        Camera.FieldOfView = p8.PreviousFieldOfView;
        p8.IsFieldOfViewControlled = false;

        return;
    end;

    if not p8.IsFieldOfViewControlled then
        p8.PreviousFieldOfView = Camera.FieldOfView;
        p8.IsFieldOfViewControlled = true;
    end;

    local PreviousFieldOfView = p8.PreviousFieldOfView;

    for _, v in p8.Controllers do
        local _currentFieldOfView = v._currentFieldOfView;

        if _currentFieldOfView ~= nil and v._weight > 0.0001 then
            local _weight = v._weight;

            if _weight >= 0.9999 then
                PreviousFieldOfView = _currentFieldOfView;
            else
                PreviousFieldOfView = PreviousFieldOfView + (_currentFieldOfView - PreviousFieldOfView) * _weight;
            end;
        end;
    end;

    Camera.FieldOfView = PreviousFieldOfView;
end;

local function syncCameraOwnership(p10: table) -- Line: 79
    local Camera = p10.Camera;
    local v11 = false;

    for _, v in p10.Controllers do
        if not v._allowsPlayerRotation and v._weight > 0.0001 then
            v11 = true;
            break;
        end;
    end;

    if v11 then
        if Camera.CameraType ~= Enum.CameraType.Scriptable then
            p10.PreviousCameraType = Camera.CameraType;
        end;

        if not p10.IsScriptable or Camera.CameraType ~= Enum.CameraType.Scriptable then
            Camera.CameraType = Enum.CameraType.Scriptable;
            p10.IsScriptable = true;
        end;
    else
        if p10.IsScriptable then
            Camera.CameraType = p10.PreviousCameraType;
            p10.IsScriptable = false;

            return;
        end;

        if Camera.CameraType ~= Enum.CameraType.Scriptable then
            p10.PreviousCameraType = Camera.CameraType;
        end;
    end;
end;

local function getStackState(p12: userdata) -- Line: 106
    -- upvalues: u3 (copy), u4 (ref), RunService (copy), u2 (copy), u5 (ref)
    local v13 = u3[p12];

    if v13 then
        return v13;
    end;

    u4 = u4 + 1;
    local v14 = `CameraControllerStack_{u4}`;
    local u15 = {
        IsFieldOfViewControlled = false,
        IsScriptable = false,
        Camera = p12,
        Controllers = {},
        RenderStepName = v14,
        PreviousCameraType = p12.CameraType,
        PreviousFieldOfView = p12.FieldOfView
    };
    RunService:BindToRenderStep(v14, u2, function(p16: number) -- Line: 123
        -- upvalues: u5 (ref), u15 (ref)
        u5(u15, p16);
    end);
    u3[p12] = u15;

    return u15;
end;

local function updateWeight(p17: any, p18: number) -- Line: 131
    if not p17._blending then
        return false;
    end;

    local _blendTime = p17._blendTime;

    if _blendTime <= 0 then
        p17._weight = p17._targetWeight;
    else
        p17._blendElapsed = p17._blendElapsed + p18;
        local math_clamp_ret = math.clamp(p17._blendElapsed / _blendTime, 0, 1);
        p17._weight = p17._blendStartWeight + (p17._targetWeight - p17._blendStartWeight) * math_clamp_ret;
    end;

    if _blendTime > p17._blendElapsed then
        return false;
    end;

    p17._weight = p17._targetWeight;
    p17._blending = false;

    return p17._destroyOnBlendComplete and p17._weight <= 0.0001;
end;

local function startWeightBlend(p19: any, p20: number, p21: number?, p22: boolean) -- Line: 155
    -- upvalues: u3 (copy), syncCameraOwnership (copy)
    if p19._destroyed then
        return;
    end;

    local math_clamp_ret = math.clamp(p20, 0, 1);
    local math_max_ret = math.max(p21 or 0, 0);
    local v23;

    if p22 then
        v23 = math_clamp_ret <= 0.0001;
    else
        v23 = p22;
    end;

    if not v23 then
        p19._fadeOutCFrame = nil;
    end;

    p19._targetWeight = math_clamp_ret;
    p19._blendStartWeight = p19._weight;
    p19._blendElapsed = 0;
    p19._blendTime = math_max_ret;
    p19._destroyOnBlendComplete = p22;

    if math_max_ret <= 0 then
        p19._weight = math_clamp_ret;
        p19._blending = false;

        if p22 and math_clamp_ret <= 0.0001 then
            p19:Destroy();
        end;
    else
        p19._blending = true;
    end;

    local v24 = u3[p19._camera];

    if v24 then
        syncCameraOwnership(v24);
    end;
end;

u5 = function(p25: table, p26: number) -- Line: 194
    -- upvalues: updateWeight (copy), syncCameraOwnership (copy), applyFieldOfView (copy)
    local Camera = p25.Camera;
    local CFrame = Camera.CFrame;
    local v27 = nil;

    for _, v in p25.Controllers do
        local v28 = updateWeight(v, p26);
        local _cameraTarget = v._cameraTarget;

        if _cameraTarget then
            _cameraTarget:Update(p26);
        end;

        v.Animations:Update(p26);
        local _weight = v._weight;

        if _weight > 0.0001 then
            local v29 = v._fadeOutCFrame or v._currentCFrame;

            if _weight >= 0.9999 then
                CFrame = v29;
            else
                CFrame = CFrame:Lerp(v29, _weight);
            end;
        end;

        if v28 then
            v27 = v27 or {};
            table.insert(v27, v);
        end;
    end;

    syncCameraOwnership(p25);
    Camera.CFrame = CFrame;
    applyFieldOfView(p25);

    if v27 then
        for _, v in v27 do
            v:Destroy();
        end;
    end;
end;

function u1.hasActiveControllers(p30: userdata) -- Line: 236
    -- upvalues: u3 (copy)
    local v31 = u3[p30];
    local v32;

    if v31 == nil then
        v32 = false;
    else
        v32 = #v31.Controllers > 0;
    end;

    return v32;
end;

function u1.bindRespawnRecovery() -- Line: 241
    -- upvalues: u1 (copy)
    require(script.RespawnRecovery).bind(u1);
end;

function u1.new(p33: userdata?, p34: number?, p35: number?) -- Line: 245
    -- upvalues: Players (copy), Maid (copy), Global (copy), u1 (copy), script_Animations (copy), getStackState (copy), syncCameraOwnership (copy), AttributeCounter (copy)
    local v36 = p33 or workspace.CurrentCamera;
    local math_clamp_ret = math.clamp(p34 or 1, 0, 1);
    local math_max_ret = math.max(p35 or 0, 0);
    local LocalPlayer = Players.LocalPlayer;
    local v37 = {
        _blendStartWeight = 0,
        _blendElapsed = 0,
        _destroyOnBlendComplete = false,
        _fadeOutCFrame = nil,
        _currentFieldOfView = nil,
        _allowsPlayerRotation = false,
        _npcInteractionLock = nil,
        _destroyed = false,
        _uid = game:GetService("HttpService"):GenerateGUID(false):sub(1, 5),
        _maid = Maid.new(),
        _camera = v36,
        _weight = math_max_ret > 0 and 0 or math_clamp_ret,
        _targetWeight = math_clamp_ret,
        _blendTime = math_max_ret
    };
    local v38;

    if math_max_ret > 0 then
        v38 = math_clamp_ret > 0;
    else
        v38 = false;
    end;

    v37._blending = v38;
    v37._areAnimationsInstant = Global.REDUCE_MOTION;
    local v39 = setmetatable(v37, u1);
    v39._currentCFrame = v39._camera.CFrame;
    v39.Animations = script_Animations.new(v39);
    v39._maid:GiveTask(v39.Animations);
    local v40 = getStackState(v39._camera);
    v39._previousCameraType = v40.PreviousCameraType;
    table.insert(v40.Controllers, v39);
    syncCameraOwnership(v40);

    if LocalPlayer then
        local v41 = AttributeCounter.destroyable(LocalPlayer, "NPC_INTERACTION_LOCK");
        v39._npcInteractionLock = v41;
        v39._maid:GiveTask(v41);
        require(script.CharacterLifetime).bind(v39, LocalPlayer);
    end;

    return v39;
end;

function u1.GetCFrame(p42) -- Line: 288
    return p42._currentCFrame;
end;

function u1.GetWeight(p43) -- Line: 292
    return p43._weight;
end;

function u1.SetWeight(p44: any, p45: number, p46: number?) -- Line: 296
    -- upvalues: u3 (copy), syncCameraOwnership (copy)
    if p44._destroyed then
        return;
    end;

    local math_clamp_ret = math.clamp(p45, 0, 1);
    local math_max_ret = math.max(p46 or 0, 0);
    p44._fadeOutCFrame = nil;
    p44._targetWeight = math_clamp_ret;
    p44._blendStartWeight = p44._weight;
    p44._blendElapsed = 0;
    p44._blendTime = math_max_ret;
    p44._destroyOnBlendComplete = false;

    if math_max_ret <= 0 then
        p44._weight = math_clamp_ret;
        p44._blending = false;
    else
        p44._blending = true;
    end;

    local v47 = u3[p44._camera];

    if v47 then
        syncCameraOwnership(v47);
    end;
end;

function u1.AdjustWeight(p48: any, p49: number, p50: number?) -- Line: 300
    p48:SetWeight(p49, p50);
end;

function u1.GetAllowsPlayerRotation(p51) -- Line: 304
    return p51._allowsPlayerRotation;
end;

function u1.SetAllowsPlayerRotation(p52: any, p53: boolean) -- Line: 308
    -- upvalues: u3 (copy), syncCameraOwnership (copy)
    p52._allowsPlayerRotation = p53;
    local v54 = u3[p52._camera];

    if v54 then
        syncCameraOwnership(v54);
    end;
end;

function u1.SetAreAnimationsInstant(p55: any, p56: boolean) -- Line: 317
    -- upvalues: startWeightBlend (copy)
    p55._areAnimationsInstant = p56;

    if p56 then
        p55.Animations:SkipToGoal();

        if p55._cameraTarget then
            p55._cameraTarget:SkipToGoal();
        end;

        if p55._blending then
            startWeightBlend(p55, p55._targetWeight, 0, p55._destroyOnBlendComplete);
        end;
    end;
end;

function u1.FadeOut(p57: any, p58: number?) -- Line: 331
    -- upvalues: startWeightBlend (copy)
    p57._fadeOutCFrame = p57._camera.CFrame;
    p57.Animations:_stopFieldOfView();
    p57:SetAllowsPlayerRotation(true);
    startWeightBlend(p57, 0, p57._areAnimationsInstant and 0 or p58, true);
end;

function u1.TeleportTo(p59: any, p60) -- Line: 338
    p59:SetCFrame(p60);
    p59._fadeOutCFrame = nil;
    p59._camera.CFrame = p60;
end;

function u1.TeleportBack(p61: any, p62) -- Line: 344
    -- upvalues: startWeightBlend (copy)
    p61:TeleportTo(p62);
    p61.Animations:_stopFieldOfView();
    p61:SetAllowsPlayerRotation(true);
    startWeightBlend(p61, 0, 0, true);
end;

function u1.SetCFrame(p63: any, p64) -- Line: 352
    p63:ClearCameraTarget();
    p63.Animations:Stop();
    p63._currentCFrame = p64;
end;

function u1.SetCameraTarget(p65, p66) -- Line: 362
    -- upvalues: script_CameraTarget (copy)
    p65.Animations:Stop();

    if p65._cameraTarget then
        p65._cameraTarget:Destroy();
    end;

    local v67 = script_CameraTarget.new(p65, p66);
    p65._cameraTarget = v67;

    return v67;
end;

function u1.ClearCameraTarget(p68) -- Line: 373
    if p68._cameraTarget then
        p68._cameraTarget:Destroy();
    end;
end;

function u1.Destroy(p69) -- Line: 379
    -- upvalues: u3 (copy), RunService (copy), syncCameraOwnership (copy), applyFieldOfView (copy)
    if p69._destroyed then
        return;
    end;

    p69._destroyed = true;
    p69:ClearCameraTarget();
    local v70 = u3[p69._camera];
    local v71 = v70 and table.find(v70.Controllers, p69);

    if v71 then
        table.remove(v70.Controllers, v71);
    end;

    if v70 and #v70.Controllers == 0 then
        RunService:UnbindFromRenderStep(v70.RenderStepName);
        p69._camera.CameraType = v70.PreviousCameraType;

        if v70.IsFieldOfViewControlled then
            p69._camera.FieldOfView = v70.PreviousFieldOfView;
        end;

        u3[p69._camera] = nil;
    elseif v70 then
        syncCameraOwnership(v70);
        applyFieldOfView(v70);
    end;

    p69._maid:DoCleaning();
end;

return u1;