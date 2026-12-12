Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.LightChainClient
-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local RunService = game:GetService("RunService");
local CollectionService = game:GetService("CollectionService");
local LightChain = game.ReplicatedStorage.Assets.LightChain;
local u2 = {};
local u3 = {};
local u4 = {};
local u5 = nil;
local u6 = false;
local u7 = nil;
local u8 = 0;
local u9 = 0;
local X = LightChain.Socket.Size.X;
local Z = LightChain.Bulb.Size.Z;
local CFrame_Angles_ret = CFrame.Angles(0, 1.5707963267948966, 0);
local RaycastParams_new_ret = RaycastParams.new();
RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Exclude;
RaycastParams_new_ret.RespectCanCollide = true;

function Setting(p10)
    -- upvalues: LightChain (copy)
    return LightChain:GetAttribute(p10);
end;

function PlaySound(p11, p12, p13)
    -- upvalues: Client (copy)
    local v14 = Setting(p11);

    if v14 and v14 ~= "" then
        Client.Sound.Play(v14, {
            Position = p12,
            Replicate = p13
        });
    end;
end;

function ParsePoints(p15)
    local v16 = {};

    for i, v, v2 in string.gmatch(p15 or "", "([^,;]+),([^,;]+),([^,;]+)") do
        local v17 = tonumber(i);
        local v18 = tonumber(v);
        local v19 = tonumber(v2);
        local Vector3_new_ret = Vector3.new(v17, v18, v19);
        table.insert(v16, Vector3_new_ret);
    end;

    return v16;
end;

function Measure(p20)
    local v21 = 0;
    local v22 = nil;
    local v23 = 0;

    for i = 2, #p20 do
        local v24 = p20[i] - p20[i - 1];
        v21 = v21 + v24.Magnitude;
        local v25;

        if v24.Magnitude > 0.5 then
            if v22 then
                local v26 = v22:Dot(v24.Unit);
                local math_clamp_ret = math.clamp(v26, -1, 1);
                local math_acos_ret = math.acos(math_clamp_ret);
                v23 = v23 + math.deg(math_acos_ret);
            end;

            v22 = v24.Unit;
            v25 = i;
        else
            v25 = i;
        end;
    end;

    return v21, v23;
end;

function Along(p27, p28)
    local v29 = math.abs(p28.Y) > 0.99 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0);

    return CFrame.lookAt(p27, p27 + p28, v29);
end;

function GetAnchor(p30)
    return p30:GetPivot() * (Setting("AnchorOffset") * p30:GetScale());
end;

function SceneSetting(p31, p32)
    return p31:GetAttribute(p32) or (p31.Parent:GetAttribute(p32) or Setting(p32));
end;

function MaxRange(p33)
    return p33.Config:GetAttribute("MaxRange") or Setting("MaxRange");
end;

function IsNextTree(p34)
    local Parent = p34.Parent;

    if not Parent:GetAttribute("LightsInOrder") then
        return true;
    end;

    local v35 = 0;

    for _, child in pairs(Parent:GetChildren()) do
        if child:GetAttribute("LightOrder") and child:GetAttribute("Lit") then
            v35 = v35 + 1;
        end;
    end;

    return p34:GetAttribute("LightOrder") == v35 + 1;
end;

function FindTree(p36)
    -- upvalues: CollectionService (copy)
    for _, v in pairs(CollectionService:GetTagged("ChristmasLightTree")) do
        if v:IsDescendantOf(workspace) and (GetAnchor(v) - p36).Magnitude < 1 then
            return v;
        end;
    end;

    return nil;
end;

function IsLastTree(p37)
    -- upvalues: u2 (copy)
    for _, v in pairs(u2) do
        if (v.Points[1] - p37).Magnitude < 1 then
            return false;
        end;
    end;

    return true;
end;

function CelebrateTree(u38, p39, p40)
    -- upvalues: Client (copy)
    local u41 = FindTree(p39);

    if not u41 then
        return;
    end;

    if not p40 then
        Client.TreeLightUpClient.AddGlow(u41, u38.Folder);

        return;
    end;

    local u42 = IsLastTree(p39);
    task.delay(p40, function() -- Line: 123
        -- upvalues: u38 (copy), Client (ref), u41 (copy), u42 (copy)
        if u38.Folder.Parent then
            Client.TreeLightUpClient.Play(u41, u38.Folder, u42);
        end;
    end);
end;

function Cast(p43, p44)
    -- upvalues: RaycastParams_new_ret (copy)
    return workspace:Raycast(p43, p44 - p43, RaycastParams_new_ret);
end;

function BendPositions(p45)
    local v46 = {};

    for _, v in pairs(p45.Bends) do
        table.insert(v46, v.Position);
    end;

    return v46;
end;

function HeldPoints(p47, p48)
    -- upvalues: u5 (ref)
    local table_clone_ret = table.clone(p47.Points);

    if p47 == u5 then
        table_clone_ret = BendPositions(p47);
        table.insert(table_clone_ret, 1, p47.Points[1]);
    end;

    table.insert(table_clone_ret, p48);

    return table_clone_ret;
end;

function GetWireEnd(p49)
    -- upvalues: LocalPlayer (copy), Client (copy)
    local Character = p49.Character;
    local v50;

    if Character then
        v50 = Character:FindFirstChild("ToolHandle");
    else
        v50 = Character;
    end;

    if p49 == LocalPlayer and Client.FirstPersonModule.IsVisible() then
        v50 = Client.FirstPersonModule.GetTool() or v50;
    end;

    local v51 = v50 and v50.PrimaryPart;

    if v51 then
        Character = v51;
    elseif Character then
        Character = Character.PrimaryPart;
    end;

    if Character then
        Character = Character.Position;
    end;

    return Character;
end;

function RefreshWorld()
    -- upvalues: Client (copy), CollectionService (copy), u5 (ref), RaycastParams_new_ret (copy)
    local FilterDescendantsInstances = Client.CollisionUtility.DefaultParams.FilterDescendantsInstances;

    for _, v in pairs(CollectionService:GetTagged("ChristmasLightTree")) do
        local v52 = v.PrimaryPart and v.PrimaryPart:FindFirstChild("ProximityAttachment");

        if v52 then
            v52 = v52:FindFirstChild("ProximityInteraction");
        end;

        if v52 then
            v52.MaxActivationDistance = u5 and (not v:GetAttribute("Lit") and IsNextTree(v)) and (SceneSetting(v, "TreePromptDistance") or 0) or 0;
        end;

        if u5 and (GetAnchor(v) - u5.Points[1]).Magnitude < 1 then
            table.insert(FilterDescendantsInstances, v);
        end;
    end;

    RaycastParams_new_ret.FilterDescendantsInstances = FilterDescendantsInstances;
end;

function SetCord(p53, p54, p55, p56)
    -- upvalues: LightChain (copy), CFrame_Angles_ret (copy)
    local v57 = p53.Cords[p54];

    if not v57 then
        v57 = LightChain.Cord:Clone();
        p53.Cords[p54] = v57;
    end;

    local Magnitude = (p56 - p55).Magnitude;

    if Magnitude < 0.01 then
        v57.Parent = nil;

        return;
    end;

    v57.Size = Vector3.new(Magnitude, v57.Size.Y, v57.Size.Z);
    v57.CFrame = Along((p55 + p56) / 2, (p56 - p55) / Magnitude) * CFrame_Angles_ret;
    v57.Parent = p53.Folder;
end;

function SetBulb(p58, p59, p60, p61, p62, p63)
    -- upvalues: LightChain (copy), X (copy), CFrame_Angles_ret (copy), Z (copy)
    local v64 = p58.Bulbs[p59];

    if not v64 then
        local v65 = Setting("BulbColor" .. (p59 - 1) % 4 + 1);
        v64 = {
            Lit = false,
            Glass = LightChain.Bulb:Clone(),
            Socket = LightChain.Socket:Clone(),
            Color = v65
        };
        v64.Glass.Color = v65:Lerp(Color3.new(), 0.45);
        p58.Bulbs[p59] = v64;
    end;

    if p63 and not v64.Lit then
        v64.Lit = true;
        v64.Glass.Material = Enum.Material.Neon;
        v64.Glass.Color = v64.Color;

        if p59 % Setting("GlowEvery") == 0 then
            LightChain.Glow:Clone().Parent = v64.Glass;
        end;
    end;

    local v66 = math.rad(p59 * 97 % 160 - 80) * (1 - 0.6 * p58.Sag);
    local v67 = CFrame.fromAxisAngle(p61, v66):VectorToWorldSpace(p62);
    v64.Socket.CFrame = Along(p60 + v67 * (X / 2), v67) * CFrame_Angles_ret;
    v64.Glass.CFrame = Along(p60 + v67 * (X + Z / 2 - 0.1), v67);
    v64.Socket.Parent = p58.Folder;
    v64.Glass.Parent = p58.Folder;
end;

function Draw(p68, p69, u70, p71, u72, u73)
    local v74 = Setting("BulbSpacing");
    local v75 = p68.Power * (u70 + p71);
    local v76 = math.floor(p71 / v74 + 0.5) + 1;
    local os_clock_ret = os.clock();
    local v77 = v76;
    local u78 = 0;
    local v79 = 0;

    for i = 1, #p69 - 1 do
        local u80 = p69[i];
        local u81 = p69[i + 1];
        local Magnitude = (u81 - u80).Magnitude;

        if u70 <= u78 then
            break;
        end;

        local v82;

        if Magnitude > 0.01 then
            local v83 = (u81 - u80) / Magnitude;
            local v84 = Vector3.new(0, -1, 0) + v83 * v83.Y;
            local u85 = v84.Magnitude > 0.1 and v84.Unit or v83:Cross(Vector3.new(1, 0, 0)).Unit;
            local u86 = v83:Cross(u85);
            local u87 = p68.Sag * (p68.Depths and (p68.Depths[i] or 0) or 0);
            local math_min_ret = math.min(u78 + Magnitude, u70);

            local function place(p88) -- Line: 238
                -- upvalues: u78 (ref), Magnitude (copy), u80 (copy), u81 (copy), u87 (copy), u72 (copy), u86 (copy), u70 (copy), os_clock_ret (copy), u85 (ref), u73 (copy)
                local v89 = (p88 - u78) / Magnitude;
                local v90 = u80:Lerp(u81, v89) - Vector3.new(0, 4 * u87 * v89 * (1 - v89), 0);

                if u72 then
                    v90 = v90 + u86 * (math.max(1 - (u70 - p88) / 8, 0) * 0.7 * math.sin(os_clock_ret * 40 - p88));
                end;

                return v90 + (u86 * (math.random() - 0.5) + u85 * (math.random() - 0.5)) * u73;
            end;

            local v91 = place(u78);
            v82 = i;

            while true do
                local v92 = (v77 - 0.5) * v74 - p71;
                local v93 = v92 < math_min_ret;
                local v94 = place(v93 and v92 and v92 or math_min_ret);
                v79 = v79 + 1;
                SetCord(p68, v79, v91, v94);

                if not v93 then
                    break;
                end;

                SetBulb(p68, v77, v94, v83, u85, v92 + p71 <= v75);
                v77 = v77 + 1;
                v91 = v94;
            end;

            u78 = u78 + Magnitude;
        else
            v82 = i;
        end;
    end;

    for i = v79 + 1, #p68.Cords do
        p68.Cords[i].Parent = nil;
        local _ = i;
    end;

    for i, v in pairs(p68.Bulbs) do
        if i < v76 or v77 <= i then
            v.Glass.Parent = nil;
            v.Socket.Parent = nil;
        end;
    end;
end;

function SetDepths(p95)
    -- upvalues: RaycastParams_new_ret (copy)
    RefreshWorld();
    p95.Depths = {};

    for i = 1, #p95.Points - 1 do
        local v96 = p95.Points[i];
        local v97 = p95.Points[i + 1];
        local v98 = (v97 - v96).Magnitude * Setting("SagRatio");
        local math_min_ret = math.min(v98, Setting("MaxSag"));
        local v99 = workspace:Raycast(v96:Lerp(v97, 0.5), Vector3.new(0, -math_min_ret - 1, 0), RaycastParams_new_ret);
        local Depths = p95.Depths;

        if v99 then
            math_min_ret = math.max(v99.Distance - 1, 0) or math_min_ret;
        end;

        Depths[i] = math_min_ret;
        local _ = i;
    end;
end;

function StepWire(p100, p101)
    local Bends = p100.Bends;
    local v102 = p100.Points[1];

    while #Bends > 0 do
        local v103 = Bends[#Bends];
        local v104;

        if #Bends > 1 then
            v104 = Bends[#Bends - 1].Position or v102;
        else
            v104 = v102;
        end;

        if (v103.Position - v104):Cross(p101 - v103.Position):Dot(v103.Axis) > 0 or Cast(v104, p101) then
            break;
        end;

        table.remove(Bends);
        p100.ClearEnd = p101;
        p100.Dirty = true;
    end;

    for i = 1, 3 do
        local v105;

        if #Bends > 0 then
            v105 = Bends[#Bends].Position or v102;
        else
            v105 = v102;
        end;

        local v106 = Cast(v105, p101);

        if not v106 then
            p100.ClearEnd = p101;

            return;
        end;

        local ClearEnd = p100.ClearEnd;

        if not ClearEnd or Cast(v105, ClearEnd) then
            break;
        end;

        local v107 = p101;
        local _ = i;

        while (p101 - ClearEnd).Magnitude > 0.02 do
            local v108 = ClearEnd:Lerp(p101, 0.5);
            local v109 = Cast(v105, v108);

            if v109 then
                v106 = v109;
                p101 = v108;
                v108 = ClearEnd;
            end;

            ClearEnd = v108;
        end;

        local Unit = (p101 - v105).Unit;
        local v110 = ClearEnd - p101;
        local v111 = v110 - Unit * v110:Dot(Unit);
        local v112 = v106.Position + v106.Normal * 0.2;

        if v111.Magnitude < 0.001 or (v112 - v105).Magnitude < 0.4 then
            break;
        end;

        local v113 = {
            Position = v112 + v111.Unit * 0.4,
            Axis = v111.Unit:Cross(Unit).Unit
        };
        table.insert(Bends, v113);
        p100.ClearEnd = ClearEnd;
        p100.Dirty = true;
        p101 = v107;
    end;
end;

function MoveWire(p114, p115)
    local v116 = p114.SimEnd or p115;
    local math_ceil_ret = math.ceil((p115 - v116).Magnitude / 0.5);
    local math_clamp_ret = math.clamp(math_ceil_ret, 1, 40);

    for i = 1, math_clamp_ret do
        StepWire(p114, v116:Lerp(p115, i / math_clamp_ret));
        local _ = i;
    end;

    p114.SimEnd = p115;
end;

function StartRecoil(p117)
    p117.Path = p117.Path or p117.Points;
    local v118 = Measure(p117.Path);
    p117.Recoil = {
        Start = os.clock(),
        Length = v118,
        Duration = 0.25 + v118 / Setting("RecoilSpeed")
    };

    if v118 > 1 then
        PlaySound("RecoilSound", p117.Path[1]);
    end;
end;

function DropWire(p119)
    -- upvalues: u5 (ref), Client (copy)
    StartRecoil(u5);
    u5 = nil;
    RefreshWorld();
    Client.Events.DropLightWire:FireServer();

    if p119 then
        Client.PopUpUI.AddPopUp(p119, "warning");
    end;
end;

function UpdateMyWire(p120, p121)
    -- upvalues: LocalPlayer (copy), u9 (ref), u8 (ref), Client (copy)
    local v122 = LocalPlayer.Character and LocalPlayer.Character.PrimaryPart;

    if not v122 then
        DropWire();

        return;
    end;

    if p121 - u9 > 1 then
        u9 = p121;
        RefreshWorld();
    end;

    local Position = v122.Position;
    MoveWire(p120, Position);
    local v123, v124 = Measure(HeldPoints(p120, Position));

    if MaxRange(p120) < v123 then
        DropWire("The lights won\'t stretch any further");

        return;
    end;

    if Setting("MaxBendDegrees") < v124 or #p120.Bends > Setting("MaxBends") then
        DropWire("The lights got too tangled");

        return;
    end;

    if p120.Dirty and p121 - u8 > 0.1 then
        p120.Dirty = false;
        u8 = p121;
        Client.Events.UpdateLightWire:FireServer(p120.Config, BendPositions(p120));
    end;
end;

function UpdateLink(p125, p126)
    -- upvalues: u2 (copy)
    local Recoil = p125.Recoil;

    if Recoil then
        local math_min_ret = math.min((p126 - Recoil.Start) / Recoil.Duration, 1);
        Draw(p125, p125.Path, Recoil.Length * (1 - math_min_ret * math_min_ret), Recoil.Length * math_min_ret * math_min_ret, true, 0);

        if math_min_ret >= 1 and not p125.Config.Parent then
            p125.Folder:Destroy();
            u2[p125.Config] = nil;
        end;

        return;
    end;

    local Points = p125.Points;
    local v127 = 0;

    if p125.Holder then
        Points = HeldPoints(p125, GetWireEnd(p125.Holder));
        local v128 = Measure(Points) / MaxRange(p125) - 0.85;
        v127 = math.clamp(v128, 0, 0.15) * 0.8;
    elseif p125.Toss then
        local math_min_ret = math.min((p126 - p125.Toss.Start) / 0.25, 1);
        Points = table.clone(Points);
        Points[#Points] = p125.Toss.From:Lerp(Points[#Points], math_min_ret);

        if math_min_ret >= 1 then
            p125.Toss = nil;
        end;
    elseif p125.PowerStart then
        local v129 = p126 - p125.PowerStart;

        if v129 < 0 then
            return;
        end;

        if not p125.Depths then
            SetDepths(p125);
            PlaySound("PowerSound", Points[1]:Lerp(Points[#Points], 0.5));
        end;

        local v130 = math.min(v129 / 0.7, 1) - 1;
        p125.Sag = v130 ^ 3 * 2.7 + 1 + v130 ^ 2 * 1.7;
        p125.Power = math.clamp((v129 - 0.2) / 0.7, 0, 1);

        if v129 >= 0.9 then
            p125.PowerStart = nil;
        end;
    elseif not p125.Redraw then
        return;
    end;

    local v131 = Measure(Points);
    p125.Redraw = false;
    p125.Path = Points;
    Draw(p125, Points, v131, 0, false, v127);
end;

function ReadLink(p132, p133)
    -- upvalues: Client (copy), LocalPlayer (copy), u5 (ref)
    local Config = p132.Config;
    local Attribute = Config:GetAttribute("Holder");
    p132.Points = ParsePoints(Config:GetAttribute("Points"));
    local v134;

    if Attribute then
        v134 = game.Players:GetPlayerByUserId(Attribute);
    else
        v134 = Attribute;
    end;

    p132.Holder = v134;
    p132.Redraw = true;

    if p132.HolderId and not Attribute then
        local v135 = p132.Points[#p132.Points];
        p132.Recoil = nil;
        p132.Toss = p132.Path and {
            From = p132.Path[#p132.Path],
            Start = os.clock()
        };
        PlaySound("HangSound", v135);
        PlaySound("GrabSound", v135);
        Client.Utility.SpawnParticles("LightChristmasTree", CFrame.new(v135 + Vector3.new(0, 8, 0)));
    end;

    p132.HolderId = Attribute;

    if p132.Holder == LocalPlayer and not p132.Recoil then
        if u5 ~= p132 then
            u5 = p132;
            p132.Bends = {};
            RefreshWorld();
        end;
    elseif u5 == p132 then
        u5 = nil;
        RefreshWorld();
    end;

    if Config:GetAttribute("Powered") and not p132.Powered then
        p132.Powered = true;
        local v136 = Config:GetAttribute("Order") or 1;
        local v137 = nil;

        if p133 then
            p132.Sag = 1;
            p132.Power = 1;
            SetDepths(p132);
        else
            v137 = 0.5 + (v136 - 1) * 0.4;
            p132.PowerStart = os.clock() + v137;
        end;

        if v136 == 1 then
            CelebrateTree(p132, p132.Points[1], v137);
        end;

        if v137 then
            v137 = v137 + 0.9;
        end;

        CelebrateTree(p132, p132.Points[#p132.Points], v137);
    end;
end;

function AddLink(p138, p139)
    -- upvalues: u7 (ref), u2 (copy)
    local u140 = {
        Sag = 0,
        Power = 0,
        Config = p138,
        Cords = {},
        Bulbs = {},
        Folder = Instance.new("Folder")
    };
    u140.Folder.Name = "Link";
    u140.Folder.Parent = u7;
    u2[p138] = u140;
    ReadLink(u140, p139);
    p138.AttributeChanged:Connect(function() -- Line: 490
        -- upvalues: u140 (copy)
        ReadLink(u140);
    end);
end;

function RemoveLink(p141)
    -- upvalues: u2 (copy), u5 (ref)
    local v142 = u2[p141];

    if not v142 then
        return;
    end;

    if u5 == v142 then
        u5 = nil;
        RefreshWorld();
    end;

    if not v142.Recoil then
        StartRecoil(v142);
    end;
end;

function Update()
    -- upvalues: u5 (ref), u2 (copy), u3 (copy)
    local os_clock_ret = os.clock();

    if u5 then
        UpdateMyWire(u5, os_clock_ret);
    end;

    UpdateOutlines(os_clock_ret);

    for _, v in pairs(u2) do
        UpdateLink(v, os_clock_ret);
    end;

    for i, v in pairs(u3) do
        local Dangle = i:FindFirstChild("Dangle");

        if Dangle then
            local v143 = os_clock_ret - v;
            local v144 = math.exp(-v143 * 1.5) * 0.4363323129985824 + 0.05235987755982989;
            Dangle:PivotTo(i:GetPivot() * CFrame.Angles(v144 * math.sin(v143 * 2.7), 0, v144 * 0.6 * math.sin(v143 * 2.2 + 1)));
        end;
    end;
end;

function IsHolding(p145)
    local v146;

    if p145 == nil then
        v146 = false;
    else
        v146 = p145.Name == Setting("ToolName");
    end;

    return v146;
end;

function ShouldOutline(p147, p148)
    -- upvalues: u5 (ref), u3 (copy)
    if (p147:GetPivot().Position - p148).Magnitude > SceneSetting(p147, "HighlightRange") then
        return false;
    end;

    if u5 then
        return not p147:GetAttribute("Lit");
    end;

    local LightPlug = p147:FindFirstChild("LightPlug");
    local v149;

    if LightPlug == nil then
        v149 = false;
    else
        v149 = u3[LightPlug] ~= nil;
    end;

    return v149;
end;

function UpdateOutlines(p150)
    -- upvalues: LocalPlayer (copy), CollectionService (copy), u6 (ref), u4 (copy), LightChain (copy), u7 (ref)
    local v151 = LocalPlayer.Character and LocalPlayer.Character.PrimaryPart;
    local v152 = p150 / Setting("HighlightFlashTime");
    local v153 = math.floor(v152) % 2 == 0 and Setting("HighlightColor1") or Setting("HighlightColor2");

    for _, v in pairs(CollectionService:GetTagged("ChristmasLightTree")) do
        local v154 = u6;

        if v154 then
            if v151 == nil then
                v154 = false;
            else
                v154 = v:IsDescendantOf(workspace) and ShouldOutline(v, v151.Position);
            end;
        end;

        local v155 = u4[v];

        if v154 and not v155 then
            v155 = LightChain.TreeOutline:Clone();
            v155.Adornee = v;
            v155.Parent = u7;
            u4[v] = v155;
        end;

        if v155 then
            v155.Enabled = v154;
            v155.OutlineColor = v153;
        end;
    end;
end;

function UpdatePlug(p156, p157)
    local ProximityInteraction = p156:FindFirstChild("ProximityInteraction", true);

    if ProximityInteraction then
        ProximityInteraction.MaxActivationDistance = SceneSetting(p156.Parent, IsHolding(p157) and "HeldPlugPromptDistance" or "PlugPromptDistance");
    end;
end;

Client.InteractionHandler.RegisterInteraction("ChristmasLightPlug", function(p158) -- Line: 569
    -- upvalues: Client (copy)
    local CurrentlyEquipped = Client.InventoryHandler.GetCurrentlyEquipped();

    if not CurrentlyEquipped or CurrentlyEquipped.Name ~= Setting("ToolName") then
        Client.PopUpUI.AddPopUp("Hold a " .. Setting("ToolName") .. " to connect the lights", "warning");

        return;
    end;

    Client.Events.RequestGrabLightPlug:FireServer(p158);
    PlaySound("GrabSound", p158:GetPivot().Position, true);
end);
Client.InteractionHandler.RegisterInteraction("ChristmasLightTree", function(p159) -- Line: 579
    -- upvalues: u5 (ref), RaycastParams_new_ret (copy), Client (copy)
    if u5 then
        local FilterDescendantsInstances = RaycastParams_new_ret.FilterDescendantsInstances;
        table.insert(FilterDescendantsInstances, p159);
        RaycastParams_new_ret.FilterDescendantsInstances = FilterDescendantsInstances;
        MoveWire(u5, GetAnchor(p159));
        Client.Events.RequestHangLights:FireServer(p159, u5.Config, BendPositions(u5));
    end;
end);
Client.Events.EquippedItemChanged:Connect(function(p160) -- Line: 589
    -- upvalues: u6 (ref), u3 (copy), u5 (ref)
    u6 = IsHolding(p160);

    for i in pairs(u3) do
        UpdatePlug(i, p160);
    end;

    if u5 and not u6 then
        DropWire();
    end;
end);

function v1.Init() -- Line: 599
    -- upvalues: u7 (ref), u6 (ref), Client (copy), u3 (copy), RunService (copy)
    u7 = Instance.new("Folder");
    u7.Name = "LightChain";
    u7.Parent = workspace.Particles;
    u6 = IsHolding(Client.InventoryHandler.GetCurrentlyEquipped());
    Client.Utility.ForAllTagged("ChristmasLightPlug", function(p161) -- Line: 605
        -- upvalues: u3 (ref), Client (ref)
        if p161:IsDescendantOf(workspace) then
            u3[p161] = os.clock();
            UpdatePlug(p161, Client.InventoryHandler.GetCurrentlyEquipped());
        end;
    end, function(p162) -- Line: 610
        -- upvalues: u3 (ref)
        u3[p162] = nil;
    end);
    task.spawn(function() -- Line: 614
        -- upvalues: RunService (ref)
        local LightChainState = game.ReplicatedStorage:WaitForChild("LightChainState");
        LightChainState.ChildAdded:Connect(AddLink);
        LightChainState.ChildRemoved:Connect(RemoveLink);

        for _, child in pairs(LightChainState:GetChildren()) do
            AddLink(child, true);
        end;

        RunService:BindToRenderStep("LightChain", Enum.RenderPriority.Last.Value, Update);
    end);
end;

return v1;