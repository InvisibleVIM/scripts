Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.ReindeerScannerClient
-- Decompiled with Potassium's decompiler.

local u1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local RunService = game:GetService("RunService");
local u2 = nil;
local u3 = nil;
local u4 = nil;
local u5 = nil;
local u6 = nil;
local u7 = {};
local u8 = {};

function SyncFolder(p9, p10)
    local Children = p10:GetChildren();

    for i, child in pairs(p9:GetChildren()) do
        local v11 = Children[i] or child:Clone();
        v11.Size = child.Size;
        v11.Position = child.Position;
        v11.AnchorPoint = child.AnchorPoint;
        v11.ZIndex = child.ZIndex;
        v11.BackgroundColor3 = child.BackgroundColor3;
        v11.Parent = p10;
        Children[i] = nil;
    end;

    for _, v in pairs(Children) do
        v:Destroy();
    end;
end;

function ClearIcons()
    -- upvalues: u7 (ref)
    for _, v in pairs(u7) do
        v:Destroy();
    end;

    u7 = {};
end;

function UpdateIcons(p12)
    -- upvalues: Client (copy), u3 (ref), u4 (ref), u7 (ref), u2 (ref), u8 (copy)
    local v13, v14 = Client.Events.RequestReindeerPositions:InvokeServer(u3);

    if p12 ~= u4 then
        return;
    end;

    local v15 = v13 or {};

    for i = 1, math.max(#v15, #u7) do
        local v16 = v15[i];
        local v17 = u7[i];

        if v16 and not v17 then
            v17 = u2.Map.Reindeer.Template:Clone();
            v17.ImageTransparency = 1;
            v17.Visible = true;
            v17.Parent = u2.Map.Reindeer;
            u7[i] = v17;
        end;

        local v18;

        if v16 then
            local v19, v20 = Client.MapDrawClient.WorldToScale(v16.X, v16.Z);
            v17.Position = UDim2.new(v19, 0, v20, 0);
            local math_atan2_ret = math.atan2(v19 - 0.5, 0.5 - v20);
            u8[i] = math.deg(math_atan2_ret) % 360;
            v18 = i;
        else
            v17:Destroy();
            u7[i] = nil;
            v18 = i;
        end;
    end;

    local SantaSack = u2.Map.SantaSack;
    SantaSack.Visible = v14 ~= nil;

    if v14 then
        local v21, v22 = Client.MapDrawClient.WorldToScale(v14.X, v14.Z);
        SantaSack.Position = UDim2.new(v21, 0, v22, 0);
    end;
end;

function Step()
    -- upvalues: LocalPlayer (copy), u3 (ref), u1 (copy), u2 (ref), u4 (ref), u5 (ref), Client (copy), u7 (ref), u8 (copy)
    local Character = LocalPlayer.Character;

    if Character then
        Character = Character:GetPivot().Position;
    end;

    if not (Character and (u3:IsDescendantOf(workspace) and (Character - u3:GetPivot().Position).Magnitude <= 30)) then
        u1.Close();

        return;
    end;

    local Map = u2.Map;
    local v23 = (os.clock() - u4) / 7.6 * 360;
    local math_floor_ret = math.floor(v23 / 360);

    if math_floor_ret ~= u5 then
        u5 = math_floor_ret;
        SyncFolder(Client.MapDrawClient.GetMapFrame().Tiles, Map.Tiles);
        task.spawn(UpdateIcons, u4);
    end;

    Map.Sweep.Rotation = v23 % 360;

    for i, v in pairs(u7) do
        v.ImageTransparency = v23 < u8[i] and 1 or math.min((v23 - u8[i]) % 360 / 360 * 7.6 / 3, 1);
    end;

    local v24, v25 = Client.MapDrawClient.WorldToScale(Character.X, Character.Z);
    local LookVector = workspace.CurrentCamera.CFrame.LookVector;
    Map.PlayerIcon.Position = UDim2.new(v24, 0, v25, 0);
    local PlayerIcon = Map.PlayerIcon;
    local math_atan2_ret = math.atan2(LookVector.X, -LookVector.Z);
    PlayerIcon.Rotation = math.deg(math_atan2_ret);
end;

function u1.Open(p26) -- Line: 109
    -- upvalues: Client (copy), u4 (ref), u3 (ref), u5 (ref), u2 (ref), u6 (ref), RunService (copy)
    local MapFrame = Client.MapDrawClient.GetMapFrame();

    if u4 or not MapFrame then
        return;
    end;

    if Client.Interface.MapHolder.Visible or Client.Interface.CaveMapHolder.Visible then
        Client.MapDrawClient.CloseMap();
    end;

    u3 = p26;
    u4 = os.clock();
    u5 = nil;
    SyncFolder(MapFrame.Background, u2.Map.Background);
    u2.Visible = true;
    Client.Sound.Play("PosterOpen");
    u6 = RunService.RenderStepped:Connect(Step);
end;

function u1.Close() -- Line: 127
    -- upvalues: u4 (ref), u6 (ref), u2 (ref), Client (copy)
    if not u4 then
        return;
    end;

    u4 = nil;
    u6:Disconnect();
    u2.Visible = false;
    ClearIcons();
    Client.Sound.Play("CloseButton");
end;

function u1.Init() -- Line: 139
    -- upvalues: u2 (ref), Client (copy), u1 (copy)
    u2 = Client.Interface.ReindeerMapHolder;
    Client.UtilityAlec.preload({ u2.ScannerFrame.Image, u2.Map.Overlay.Image });
    u2.CloseButton.MouseButton1Down:Connect(u1.Close);
    Client.Events.CloseMap:Connect(u1.Close);
    Client.InteractionHandler.RegisterInteraction("ReindeerScanner", u1.Open);

    for _, v in pairs({ Client.Interface.MapHolder, Client.Interface.CaveMapHolder }) do
        v:GetPropertyChangedSignal("Visible"):Connect(function() -- Line: 147
            -- upvalues: v (copy), u1 (ref)
            if v.Visible then
                u1.Close();
            end;
        end);
    end;
end;

return u1;