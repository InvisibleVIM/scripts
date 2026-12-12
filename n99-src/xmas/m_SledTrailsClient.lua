Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.SledTrailsClient
-- Decompiled with Potassium's decompiler.

local v1 = {};
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
local RunService = game:GetService("RunService");
local Color3_fromRGB_ret = Color3.fromRGB(160, 182, 194);
local RaycastParams_new_ret = RaycastParams.new();
RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Exclude;
RaycastParams_new_ret.RespectCanCollide = true;
local u2 = {};

function CreateRunnerTrail(p3)
    -- upvalues: Color3_fromRGB_ret (copy)
    local Attachment = Instance.new("Attachment");
    local Attachment2 = Instance.new("Attachment");
    local Trail = Instance.new("Trail");
    Trail.Attachment0 = Attachment;
    Trail.Attachment1 = Attachment2;
    Trail.FaceCamera = false;
    Trail.Lifetime = 15;
    Trail.MinLength = 0.5;
    Trail.LightInfluence = 1;
    Trail.Color = ColorSequence.new(Color3_fromRGB_ret);
    Trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.67, 0.15), NumberSequenceKeypoint.new(1, 1) });
    Trail.Enabled = false;
    Trail.Parent = Attachment;
    Attachment.Parent = workspace.Terrain;
    Attachment2.Parent = workspace.Terrain;

    return {
        Offset = p3,
        Attachment0 = Attachment,
        Attachment1 = Attachment2,
        Trail = Trail
    };
end;

function GetRunnerOffsets(p4, p5)
    local v6 = {};

    for _, child in pairs(p4:GetChildren()) do
        if child:IsA("Model") and (child.Name == "Runner" or child.Name == "Rail") then
            local BoundingBox = child:GetBoundingBox();
            local X = p5.CFrame:PointToObjectSpace(BoundingBox.Position).X;
            table.insert(v6, X);
        end;
    end;

    return #v6 < 2 and { -1.9, 1.9 } or v6;
end;

function DisableTrails(p7)
    p7.LastPosition = nil;

    if not p7.Runners then
        return;
    end;

    for _, v in pairs(p7.Runners) do
        v.Trail.Enabled = false;
    end;
end;

function UpdateTrails(p8, p9, p10)
    -- upvalues: RaycastParams_new_ret (copy)
    if not p9.Runners then
        p9.Runners = {};

        for _, v in pairs(GetRunnerOffsets(p8, p10)) do
            table.insert(p9.Runners, CreateRunnerTrail(v));
        end;
    end;

    local CFrame = p10.CFrame;
    local v11 = p9.LastPosition == nil and true or (CFrame.Position - p9.LastPosition).Magnitude > 15;
    p9.LastPosition = CFrame.Position;

    for _, v in pairs(p9.Runners) do
        local v12 = CFrame * Vector3.new(v.Offset, 0, 0);
        local v13 = workspace:Raycast(v12 + Vector3.new(0, 2, 0), Vector3.new(0, -6, 0), RaycastParams_new_ret);
        local v14;

        if v13 == nil or v13.Material ~= Enum.Material.Snow then
            v14 = false;
        else
            v14 = v13.Normal.Y > 0.6;
        end;

        local v15;

        if v14 then
            v12 = v13.Position + v13.Normal * 0.05;
            v15 = v13.Normal;
        else
            v15 = Vector3.new(0, 1, 0);
        end;

        local v16 = (CFrame.RightVector - v15 * CFrame.RightVector:Dot(v15)).Unit * 0.225;
        v.Attachment0.WorldPosition = v12 - v16;
        v.Attachment1.WorldPosition = v12 + v16;

        if v14 then
            v14 = not v11;
        end;

        v.Trail.Enabled = v14;
    end;
end;

function Update()
    -- upvalues: u2 (copy)
    local Position = workspace.CurrentCamera.CFrame.Position;

    for i, v in pairs(u2) do
        local Engine = i:FindFirstChild("Engine");

        if Engine and (i:GetAttribute("Driver") and (Engine.Position - Position).Magnitude < 300) then
            UpdateTrails(i, v, Engine);
        else
            DisableTrails(v);
        end;
    end;
end;

function SledAdded(p17)
    -- upvalues: u2 (copy)
    if not u2[p17] then
        u2[p17] = {};
    end;
end;

function SledRemoved(p18)
    -- upvalues: u2 (copy)
    local u19 = u2[p18];
    u2[p18] = nil;

    if not (u19 and u19.Runners) then
        return;
    end;

    DisableTrails(u19);
    task.delay(15, function() -- Line: 127
        -- upvalues: u19 (copy)
        for _, v in pairs(u19.Runners) do
            v.Attachment0:Destroy();
            v.Attachment1:Destroy();
        end;
    end);
end;

function v1.Init() -- Line: 135
    -- upvalues: RaycastParams_new_ret (copy), Client (copy), RunService (copy)
    RaycastParams_new_ret.FilterDescendantsInstances = {
        workspace.Structures,
        workspace.Characters,
        workspace.Items,
        workspace.Particles,
        workspace.Map.Blockers,
        workspace.Map.Water
    };
    task.spawn(function() -- Line: 138
        -- upvalues: Client (ref)
        Client.Utility.ForAllTagged("Sled", SledAdded, SledRemoved);
    end);
    RunService.Heartbeat:Connect(Update);
end;

return v1;