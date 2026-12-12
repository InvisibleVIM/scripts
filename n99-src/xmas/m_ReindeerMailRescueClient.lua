Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.ReindeerMailRescueClient
-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local Players = game:GetService("Players");
local RunService = game:GetService("RunService");
local TweenService = game:GetService("TweenService");
local u2 = {};
local u3 = {};
local u4 = {};
local u5 = {};
local u6 = {};
local u7 = {
    Sticker = true,
    ["Sticker (Sticky)"] = true
};
local u8 = {
    Head = true,
    LowerJaw = true,
    Nose = true,
    Tongue = true,
    TongueTip = true
};

local function ShowWarning(p9, p10) -- Line: 34
    -- upvalues: u3 (copy), Client (copy)
    if u3[p9] and time() - u3[p9] < 3 then
        return;
    end;

    u3[p9] = time();
    Client.PopUpUI.AddPopUp(p10, "warning");
end;

local function Request(p11, p12, ...) -- Line: 42
    -- upvalues: u4 (copy), Client (copy)
    if not u4[p11] then
        u4[p11] = true;
        local v13 = Client.Events[p12]:InvokeServer(...);
        u4[p11] = nil;

        return v13;
    end;
end;

local function ViewPoints(p14) -- Line: 52
    local v15 = { p14 };
    local v16 = p14 - workspace.CurrentCamera.CFrame.Position;

    if v16.Magnitude < 0.1 then
        return v15;
    end;

    local Unit = v16.Unit;

    for i = 0.5, 4, 0.5 do
        table.insert(v15, p14 + Unit * i);
        table.insert(v15, p14 - Unit * i);
        local _ = i;
    end;

    return v15;
end;

local function NearMouth(p17, p18) -- Line: 66
    -- upvalues: u8 (copy)
    local Functional = p17:FindFirstChild("Functional");

    if Functional then
        Functional = Functional:FindFirstChild("Reindeer");
    end;

    if not Functional then
        return false;
    end;

    for _, descendant in Functional:GetDescendants() do
        if u8[descendant.Name] and descendant:IsA("BasePart") then
            local v19 = descendant.Size.Magnitude / 2 + 2;
            local v20 = descendant;

            for _, v in p18 do
                if (v20.Position - v).Magnitude <= v19 then
                    return true;
                end;
            end;
        end;
    end;

    return false;
end;

local function InBox(p21, p22, p23) -- Line: 85
    for _, v in p23 do
        local v24 = p21:PointToObjectSpace(v);

        if math.abs(v24.X) <= p22.X and (math.abs(v24.Y) <= p22.Y and math.abs(v24.Z) <= p22.Z) then
            return true;
        end;
    end;

    return false;
end;

local function InZone(p25, p26) -- Line: 95
    -- upvalues: InBox (copy)
    return InBox(p25.CFrame, p25.Size / 2, p26);
end;

local function PostEnvelope(p27, p28) -- Line: 99
    -- upvalues: Request (copy), u3 (copy), Client (copy)
    if p28:GetAttribute("Stamped") then
        Request(p28, "RequestPostMailEnvelope", p27, p28);

        return;
    end;

    if u3.Unstamped and time() - u3.Unstamped < 3 then
        return;
    end;

    u3.Unstamped = time();
    Client.PopUpUI.AddPopUp("unstamped envelopes won\'t get delivered to santa", "warning");
end;

local function StampAtTable(p29, p30) -- Line: 107
    -- upvalues: Request (copy), u3 (copy), Client (copy)
    if p30:GetAttribute("Licked") then
        Request(p30, "RequestStampTableSticker", p29, p30);

        return;
    end;

    if u3.Lick and time() - u3.Lick < 3 then
        return;
    end;

    u3.Lick = time();
    Client.PopUpUI.AddPopUp("it won\'t stick, you need to do something else", "warning");
end;

local function ItemInZone(p31, p32) -- Line: 115
    -- upvalues: u2 (copy), Request (copy), u3 (copy), Client (copy), u7 (copy)
    local Parent = p31.Parent;

    if not u2[Parent] or Parent:GetAttribute("Rescued") then
        return;
    end;

    if p31.Name == "MailZone" then
        if p32.Name == "Envelope" then
            if p32:GetAttribute("Stamped") then
                Request(p32, "RequestPostMailEnvelope", Parent, p32);

                return;
            end;

            if u3.Unstamped and time() - u3.Unstamped < 3 then
                return;
            end;

            u3.Unstamped = time();
            Client.PopUpUI.AddPopUp("unstamped envelopes won\'t get delivered to santa", "warning");

            return;
        end;

        if u7[p32.Name] then
            if u3.StickerInMailbox and time() - u3.StickerInMailbox < 3 then
                return;
            end;

            u3.StickerInMailbox = time();
            Client.PopUpUI.AddPopUp("this needs to go on an envelope", "warning");
        end;
    elseif p31.Name == "StampTableZone" and u7[p32.Name] then
        if p32:GetAttribute("Licked") then
            Request(p32, "RequestStampTableSticker", Parent, p32);

            return;
        end;

        if u3.Lick and time() - u3.Lick < 3 then
            return;
        end;

        u3.Lick = time();
        Client.PopUpUI.AddPopUp("it won\'t stick, you need to do something else", "warning");
    end;
end;

local function CheckSticker(p33, p34) -- Line: 131
    -- upvalues: u2 (copy), NearMouth (copy), Request (copy), InBox (copy), u3 (copy), Client (copy), ItemInZone (copy)
    if not p33:GetAttribute("Licked") then
        for i in u2 do
            if not i:GetAttribute("Rescued") and NearMouth(i, p34) then
                Request(p33, "RequestLickMailSticker", i, p33);

                return;
            end;
        end;
    end;

    for _, child in workspace.Items:GetChildren() do
        if child.Name == "Envelope" and not (child:GetAttribute("Stamped") or (child:GetAttribute("Destroyed") or not InBox(child:GetPivot() * CFrame.new(0, 1, 0), Vector3.new(2.2, 2.5, 1.9), p34))) then
            if p33:GetAttribute("Licked") then
                Request(p33, "RequestStickMailSticker", p33, child);

                return;
            end;

            if u3.Lick and time() - u3.Lick < 3 then
                return;
            end;

            u3.Lick = time();
            Client.PopUpUI.AddPopUp("it won\'t stick, you need to do something else", "warning");

            return;
        end;
    end;

    for i in u2 do
        local v35 = i;

        for _, v in { "StampTableZone", "MailZone" } do
            local v36 = v35:FindFirstChild(v);

            if v36 and InBox(v36.CFrame, v36.Size / 2, p34) then
                ItemInZone(v36, p33);

                return;
            end;
        end;
    end;
end;

local function CheckEnvelope(p37, p38) -- Line: 165
    -- upvalues: u2 (copy), InBox (copy), ItemInZone (copy)
    for i in u2 do
        local MailZone = i:FindFirstChild("MailZone");

        if MailZone and InBox(MailZone.CFrame, MailZone.Size / 2, p38) then
            ItemInZone(MailZone, p37);

            return;
        end;
    end;
end;

local function LiftHead(p39) -- Line: 175
    -- upvalues: Client (copy), RunService (copy)
    local Reindeer = p39.Functional:FindFirstChild("Reindeer");

    if not Reindeer then
        return;
    end;

    local TongueTip = Reindeer:FindFirstChild("TongueTip", true);
    Client.Sound.Play("Slurp", {
        Position = (TongueTip or Reindeer.PrimaryPart).Position
    });
    local u40 = Reindeer:FindFirstChild("Torso2") and Reindeer.Torso2:FindFirstChild("Neck");
    local u41 = Reindeer:FindFirstChild("Neck") and Reindeer.Neck:FindFirstChild("Head");

    if not (u40 and u41) then
        return;
    end;

    local u42 = time();
    local u43 = nil;
    u43 = RunService.RenderStepped:Connect(function() -- Line: 191
        -- upvalues: u42 (copy), u40 (copy), u41 (copy), u43 (ref)
        local v44 = (time() - u42) / 0.9;

        if v44 >= 1 or not u40.Parent then
            u40.Transform = CFrame.identity;
            u41.Transform = CFrame.identity;
            u43:Disconnect();

            return;
        end;

        local math_sin_ret = math.sin(v44 * 3.141592653589793);
        u40.Transform = CFrame.Angles(math_sin_ret * 0.20943951023931956, 0, 0);
        u41.Transform = CFrame.Angles(math_sin_ret * 0.2617993877991494, 0, 0);
    end);
end;

local function GetHatchClosedCFrames(p45) -- Line: 205
    local HatchLower = p45.HatchLower;
    local v46 = HatchLower.CFrame * CFrame.new(0, -HatchLower.Size.Y / 2, 0);
    local CFrame_Angles = CFrame.Angles;
    local v47 = p45:GetAttribute("OpenAngle") or 95;
    local v48 = v46 * CFrame_Angles(0, 0, -math.rad(v47));
    local v49 = {};

    for _, child in p45:GetChildren() do
        if child:IsA("BasePart") then
            v49[child] = v48 * v46:ToObjectSpace(child.CFrame);
        end;
    end;

    return v49;
end;

local function ShutHatch(p50) -- Line: 218
    -- upvalues: GetHatchClosedCFrames (copy), TweenService (copy), Client (copy)
    local Hatch = p50.Mailbox.Top.Hatch;
    local TweenInfo_new_ret = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In);

    for i, v in GetHatchClosedCFrames(Hatch) do
        TweenService:Create(i, TweenInfo_new_ret, {
            CFrame = v
        }):Play();
    end;

    task.delay(0.25, function() -- Line: 224
        -- upvalues: Client (ref), Hatch (copy)
        Client.Sound.Play("DoorToggleMetal", {
            Position = Hatch.HatchLower.Position
        });
    end);
end;

local function FlapWind(p51, p52) -- Line: 230
    local v53 = math.noise(p52 * 0.12, 0.37) * 1.6 + 0.45;
    local math_clamp_ret = math.clamp(v53, 0.15, 1);

    return 0.06981317007977318 * (math.sin(p52 * 1.7) * 0.5 + math.sin(p52 * 3.3 + 1.3) * 0.2 + math.noise(p52 * 0.9, 4.1) * 0.6) + p51.WindDirection * 0.20943951023931956 * math_clamp_ret * (math.sin(p52 * 4.1) * 0.3 + 0.7);
end;

local function CollideFlap(p54, p55) -- Line: 237
    -- upvalues: Players (copy)
    for _, v in Players:GetPlayers() do
        local Character = v.Character;
        local v56;

        if Character then
            v56 = Character:FindFirstChild("HumanoidRootPart");
        else
            v56 = Character;
        end;

        local v57;

        if Character then
            v57 = Character:FindFirstChild("Head");
        else
            v57 = Character;
        end;

        local v58;

        if Character then
            v58 = Character:FindFirstChildOfClass("Humanoid");
        else
            v58 = Character;
        end;

        if v56 and (v57 and v58) then
            local v59 = p54.Hinge:PointToObjectSpace(v56.Position);
            local v60 = math.min(v56.Size.X, v56.Size.Z) / 2 + 0.1;
            local v61 = -(p54.Hinge:PointToObjectSpace(v57.Position).Y + v57.Size.Y / 2);
            local v62 = v59.Y - v56.Size.Y / 2 - v58.HipHeight;

            if math.abs(v59.Z) > p54.HalfWidth + v60 or (math.abs(v59.X) > p54.Length + v60 or (v62 > 0 or p54.Length < v61)) then
                p54.LastLift[Character] = nil;
            else
                local v63;

                if v60 <= math.abs(v59.X) then
                    v63 = math.sign(v59.X);
                    p54.EntrySide[Character] = v63;
                else
                    v63 = -(p54.EntrySide[Character] or math.sign(v59.X));
                end;

                local v64 = v63 * v59.X - v60;
                local v65 = v63 * v59.X + v60;
                local v66;

                if v61 > 0 then
                    local math_acos_ret = math.acos(v61 / p54.Length);
                    local math_atan2_ret = math.atan2(v65, v61);
                    v66 = math.min(math_acos_ret, math_atan2_ret, 1.3962634015954636);
                else
                    v66 = 1.3962634015954636;
                end;

                local v67;

                if v64 > 0 then
                    local math_min_ret = math.min(v64 / p54.Length, 1);
                    v67 = math.asin(math_min_ret) or -1;
                else
                    v67 = -1;
                end;

                local v68 = p54.Angle * v63;

                if v66 <= v67 then
                    p54.LastLift[Character] = nil;
                elseif v64 <= 0 or (v67 + v66) / 2 < v68 then
                    if v68 < v66 then
                        local v69 = (v66 - (p54.LastLift[Character] or v68)) / p55;
                        p54.Angle = v63 * v66;
                        p54.Velocity = v63 * math.clamp(v69, 0, 8);
                    end;

                    p54.LastLift[Character] = v66;
                else
                    if v67 < v68 then
                        p54.Angle = v63 * v67;
                        p54.Velocity = 0;
                    end;

                    p54.LastLift[Character] = nil;
                end;
            end;
        end;
    end;
end;

local function UpdateFlaps(p70) -- Line: 292
    -- upvalues: u6 (copy), FlapWind (copy), CollideFlap (copy)
    if not next(u6) then
        return;
    end;

    local Position = workspace.CurrentCamera.CFrame.Position;
    local ServerTimeNow = workspace:GetServerTimeNow();
    local math_min_ret = math.min(p70, 0.03333333333333333);

    for _, v in u6 do
        if v.Anchor then
            v.Hinge = v.Anchor.CFrame * v.HingeOffset;
        end;

        if (Position - v.Hinge.Position).Magnitude <= 150 then
            local v71 = FlapWind(v, ServerTimeNow);
            v.Velocity = v.Velocity + (math.sin(v.Angle - v71) * -80 - 3 * v.Velocity) * math_min_ret;
            v.Angle = v.Angle + v.Velocity * math_min_ret;
            CollideFlap(v, math_min_ret);

            if math.abs(v.Angle) > 1.3962634015954636 then
                v.Angle = math.sign(v.Angle) * 1.3962634015954636;
                v.Velocity = v.Velocity * -0.3;
            end;

            v.Model:PivotTo(v.Hinge * CFrame.Angles(0, 0, v.Angle));
        end;
    end;
end;

local function AddCatFlap(p72) -- Line: 320
    -- upvalues: u6 (copy)
    local Flap = p72:WaitForChild("Flap");
    local Hinge = p72:WaitForChild("Hinge", 5);

    if Hinge then
        Hinge = Hinge:WaitForChild("Part", 5);
    end;

    local Pivot = Flap:GetPivot();
    local v73 = {
        Angle = 0,
        Velocity = 0,
        Model = Flap,
        Hinge = Pivot,
        Anchor = Hinge
    };

    if Hinge then
        Hinge = Hinge.CFrame:ToObjectSpace(Pivot);
    end;

    v73.HingeOffset = Hinge;
    v73.Length = p72:GetAttribute("FlapLength") or 1.6;
    v73.HalfWidth = p72:GetAttribute("FlapHalfWidth") or 1;
    v73.WindDirection = p72:GetAttribute("WindDirection") or -1;
    v73.EntrySide = setmetatable({}, {
        __mode = "k"
    });
    v73.LastLift = setmetatable({}, {
        __mode = "k"
    });
    u6[p72] = v73;
end;

local function RaiseFlag(p74) -- Line: 340
    -- upvalues: RunService (copy), TweenService (copy)
    local Flag = p74.Mailbox.Top:FindFirstChild("Flag");
    local u75;

    if Flag then
        u75 = Flag:FindFirstChild("FlagPivot");
    else
        u75 = Flag;
    end;

    if not u75 then
        return;
    end;

    task.delay(0.25, function() -- Line: 346
        -- upvalues: Flag (copy), u75 (copy), RunService (ref), TweenService (ref)
        local CFrame2 = Flag.CFrame;
        local WorldPosition = u75.WorldPosition;
        local LookVector = CFrame2.LookVector;
        local v76 = Flag:GetAttribute("RaiseAngle") or -90;
        local math_rad_ret = math.rad(v76);
        local u77 = time();
        local u78 = nil;
        u78 = RunService.RenderStepped:Connect(function() -- Line: 353
            -- upvalues: u77 (copy), TweenService (ref), Flag (ref), WorldPosition (copy), LookVector (copy), math_rad_ret (copy), CFrame2 (copy), u78 (ref)
            local v79 = (time() - u77) / 0.45;
            local math_min_ret = math.min(v79, 1);
            local Value = TweenService:GetValue(math_min_ret, Enum.EasingStyle.Back, Enum.EasingDirection.Out);
            Flag.CFrame = CFrame.new(WorldPosition) * CFrame.fromAxisAngle(LookVector, math_rad_ret * Value) * CFrame.new(-WorldPosition) * CFrame2;

            if math_min_ret >= 1 then
                u78:Disconnect();
            end;
        end);
    end);
end;

Client.Events.ReindeerMailLicked:Connect(function(p80) -- Line: 364
    -- upvalues: LiftHead (copy)
    LiftHead(p80);
end);
Client.Events.ReindeerMailStamped:Connect(function(p81) -- Line: 368
    -- upvalues: Client (copy)
    if p81.Parent then
        Client.Sound.Play("Paper", {
            Position = p81:GetPivot().Position
        });
    end;
end);
Client.Events.ReindeerMailPosted:Connect(function(p82, p83) -- Line: 374
    -- upvalues: Client (copy), ShutHatch (copy), RaiseFlag (copy)
    Client.Sound.Play("Paper", {
        Position = p82.MailZone.Position
    });

    if p83 then
        ShutHatch(p82);
        RaiseFlag(p82);
    end;
end);
Client.Events.StartDraggingItem:Connect(function(u84) -- Line: 382
    -- upvalues: CheckSticker (copy), CheckEnvelope (copy), Client (copy), u5 (copy), ViewPoints (copy)
    if not u84:GetAttribute("MailRescueId") then
        return;
    end;

    local u85 = (u84.Name == "Sticker" and true or u84.Name == "Sticker (Sticky)") and CheckSticker;

    if not u85 then
        if u84.Name == "Envelope" then
            u85 = CheckEnvelope;
        else
            u85 = false;
        end;
    end;

    if not u85 then
        return;
    end;

    local u86 = true;
    local u87 = nil;
    u87 = Client.Events.ItemDraggingEnded:Connect(function(p88) -- Line: 394
        -- upvalues: u84 (copy), u86 (ref), u87 (ref)
        if p88 == u84 then
            u86 = false;
            u87:Disconnect();
        end;
    end);
    local u89 = {};
    u5[u84] = u89;
    task.spawn(function() -- Line: 403
        -- upvalues: u5 (ref), u84 (copy), u89 (copy), u86 (ref), u85 (copy), ViewPoints (ref)
        local v90 = nil;

        while u5[u84] == u89 and u84.Parent == workspace.Items do
            local Position = u84:GetPivot().Position;

            if u86 then
                u85(u84, (ViewPoints(Position)));
            else
                v90 = v90 or time() + 1.5;

                if v90 < time() then
                    break;
                end;

                u85(u84, { Position });
            end;

            task.wait(0.1);
        end;

        if u5[u84] == u89 then
            u5[u84] = nil;
        end;
    end);
end);

function v1.Init() -- Line: 424
    -- upvalues: Client (copy), u2 (copy), AddCatFlap (copy), u6 (copy), RunService (copy), UpdateFlaps (copy), LocalPlayer (copy), ItemInZone (copy)
    Client.Utility.ForAllTagged("ReindeerMailRescue", function(p91) -- Line: 425
        -- upvalues: u2 (ref)
        u2[p91] = true;
    end, function(p92) -- Line: 427
        -- upvalues: u2 (ref)
        u2[p92] = nil;
    end);
    Client.Utility.ForAllTagged("CatFlap", function(p93) -- Line: 431
        -- upvalues: AddCatFlap (ref)
        task.spawn(AddCatFlap, p93);
    end, function(p94) -- Line: 433
        -- upvalues: u6 (ref)
        u6[p94] = nil;
    end);
    RunService.Heartbeat:Connect(UpdateFlaps);
    Client.Utility.ForAllTagged("MailRescueZone", function(u95) -- Line: 438
        -- upvalues: LocalPlayer (ref), ItemInZone (ref)
        u95.Touched:Connect(function(p96) -- Line: 439
            -- upvalues: LocalPlayer (ref), ItemInZone (ref), u95 (copy)
            while p96 and p96.Parent ~= workspace.Items do
                p96 = p96.Parent;
            end;

            if not (p96 and p96:GetAttribute("MailRescueId")) then
                return;
            end;

            local v97 = p96:GetAttribute("Owner") or p96:GetAttribute("LastOwner");

            if v97 and v97 ~= LocalPlayer.UserId then
                return;
            end;

            ItemInZone(u95, p96);
        end);
    end);
end;

return v1;