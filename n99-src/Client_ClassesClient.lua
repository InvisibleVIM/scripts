-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
local StarterGui = game:GetService("StarterGui");
local TweenService = game:GetService("TweenService");
local GuiService = game:GetService("GuiService");
game:GetService("ContentProvider");
local ContextActionService = game:GetService("ContextActionService");
local GamepadService = game:GetService("GamepadService");
game:GetService("RunService");
local PolicyService = game:GetService("PolicyService");
local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local LagfreeEmit = require(ReplicatedStorage.Modules.LagfreeEmit);
local UtilityAlec = require(ReplicatedStorage.Modules.UtilityAlec);
local u2 = nil;
local u3 = nil;
local u4 = nil;
local u5 = nil;
local u6 = nil;
local u7 = nil;
local u8 = nil;
local u9 = {};
local u10 = false;
local u11 = false;
local u12 = { { 1, 0 }, { 2, 0 }, { 3, 0 }, { 2, 2 }, { 3, 2 }, { 3, 3 } };
local u13 = { "rbxassetid://85976899994521", "rbxassetid://72386155172607", "rbxassetid://137298260746126", "rbxassetid://73360427342099", "rbxassetid://79344395917161", "rbxassetid://100770777655448", "rbxassetid://100706963988842", "rbxassetid://88059202685833", "rbxassetid://108100308918358", "rbxassetid://75563048029322", "rbxassetid://109931699936376", "rbxassetid://92841010285361", "rbxassetid://83510659355760", "rbxassetid://81109513621024" };
local u14 = { 20, 100, 250, 700 };
local u15 = nil;
local u16 = nil;
local u17 = {};

function ClassesRerolledNotification()
    -- upvalues: Client (copy), u4 (ref), TweenService (copy)
    local Exclaim = Client.Interface.LeftButtons.Shop.Exclaim;

    if not u4.Visible then
        task.spawn(function() -- Line: 106
            -- upvalues: TweenService (ref), Exclaim (copy), u4 (ref)
            local TweenInfo_new_ret = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0);
            TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0);
            TweenService:Create(Exclaim, TweenInfo_new_ret, {
                Size = UDim2.new(1, 0, 1, 0)
            }):Play();
            task.wait(0.5);

            if not Exclaim.Visible then
                return;
            end;

            TweenService:Create(Exclaim, TweenInfo_new_ret, {
                Size = UDim2.new(0.75, 0, 0.75, 0)
            }):Play();
            task.wait(0.5);

            if not Exclaim.Visible or u4.Visible then
                return;
            end;

            ClassesRerolledNotification();
        end);
    end;
end;

function IsInStock(p18)
    -- upvalues: LocalPlayer (copy)
    local Attribute = p18:GetAttribute("InStock");
    local Attribute2 = p18:GetAttribute("InStock" .. LocalPlayer.UserId);

    if Attribute2 ~= nil then
        Attribute = Attribute2;
    end;

    return Attribute;
end;

function GetDiscount(p19)
    return p19:GetAttribute("Discount") or 0;
end;

function GetDiscountedPrice(p20, p21)
    if p21 > 0 then
        local math_round_ret = math.round(p20 - p20 * (p21 / 100));
        p20 = math.max(math_round_ret, 1);
    end;

    return p20;
end;

function SortButtons()
    -- upvalues: u15 (ref), u2 (ref), u9 (copy), u3 (ref), LocalPlayer (copy)
    u15 = nil;

    local function sortButton(p22, p23) -- Line: 151
        -- upvalues: u2 (ref), u9 (ref)
        local Attribute = p22:GetAttribute("ClassName");

        if p22 and (Attribute and (u2.ClassList[Attribute] and u9[p22])) then
            u9[p22].LayoutOrder = p23;
        end;
    end;

    local function sortFolders(p24, p25) -- Line: 161
        -- upvalues: u2 (ref)
        local v26 = p24:GetAttribute("Stars") or 1;
        local v27 = p25:GetAttribute("Stars") or 1;

        if v26 ~= v27 then
            return v26 < v27;
        end;

        local v28 = u2.ClassList[p24:GetAttribute("ClassName")];
        local v29 = u2.ClassList[p25:GetAttribute("ClassName")];

        if v28 and (v29 and v28.Price == v29.Price) then
            return p24:GetAttribute("ClassName") < p25:GetAttribute("ClassName");
        end;

        return v28.Price < v29.Price;
    end;

    local v30 = {};
    local v31 = {};
    local v32 = {};
    local v33 = nil;

    for _, child in pairs(u3:GetChildren()) do
        if IsEquipped(child) then
            v33 = child;
        elseif IsInStock(child) then
            table.insert(v30, child);
        elseif child:GetAttribute("EventClass") then
            table.insert(v31, child);
        else
            table.insert(v32, child);
        end;
    end;

    table.sort(v30, sortFolders);
    table.sort(v32, sortFolders);
    local v34 = 1;

    if v33 then
        local Attribute = v33:GetAttribute("ClassName");

        if v33 and (Attribute and (u2.ClassList[Attribute] and u9[v33])) then
            u9[v33].LayoutOrder = v34;
        end;

        local _ = v34 + 1;
        u15 = v33;
    end;

    local v35 = 2;

    for _, v in pairs(v31) do
        if LocalPlayer:FindFirstChild("ClassProgress") and LocalPlayer.ClassProgress:FindFirstChild(v.Name) then
            local Attribute = v:GetAttribute("ClassName");

            if v and (Attribute and (u2.ClassList[Attribute] and u9[v])) then
                u9[v].LayoutOrder = v35;
            end;

            v35 = v35 + 1;

            if not u15 then
                u15 = v;
            end;
        end;
    end;

    local v36 = 10;

    for _, v in pairs(v30) do
        local Attribute = v:GetAttribute("ClassName");

        if v and (Attribute and (u2.ClassList[Attribute] and u9[v])) then
            u9[v].LayoutOrder = v36;
        end;

        v36 = v36 + 1;

        if not u15 then
            u15 = v;
        end;
    end;

    local v37 = 100;

    for _, v in pairs(v32) do
        local Attribute = v:GetAttribute("ClassName");

        if v and (Attribute and (u2.ClassList[Attribute] and u9[v])) then
            u9[v].LayoutOrder = v37;
        end;

        v37 = v37 + 1;
    end;
end;

function AttemptPurchase(p38)
    -- upvalues: u2 (ref), LocalPlayer (copy), Client (copy), u14 (copy)
    if not p38 then
        return;
    end;

    local Attribute = p38:GetAttribute("ClassName");
    local v39 = u2.ClassList[Attribute];

    if not v39 then
        return;
    end;

    local Price = v39.Price;
    local v40 = GetDiscount(p38);
    local Attribute2 = LocalPlayer:GetAttribute("Diamonds");

    if v40 > 0 then
        local math_round_ret = math.round(Price - Price * (v40 / 100));
        Price = math.max(math_round_ret, 1);
    end;

    if Price <= Attribute2 or LocalPlayer:GetAttribute("ContentCreator") then
        Client.Events.RequestPurchaseClass:FireServer(Attribute);

        return;
    end;

    local v41 = Price - Attribute2;

    for i, v in pairs(u14) do
        if v41 < v or i == #u14 then
            Client.Events.RequestPurchaseDevProduct:FireServer("Diamonds" .. v);

            return;
        end;
    end;
end;

local u42 = {
    OneStar = 1,
    TwoStar = 2,
    ThreeStar = 3,
    FourStar = 4,
    FiveStar = 5
};
local u43 = 0;
local u44 = { { 0, 1 }, { 0, 2 }, { 0, 3 }, { 2, 2 }, { 2, 3 } };

function UpdateTalent(p45: userdata)
    -- upvalues: u43 (ref), u6 (ref), u2 (ref), u42 (copy), u13 (copy), u44 (copy)
    u43 = u43 + 1;
    local u46 = u43;
    local Talent = u6.Talent;
    local v47 = p45:GetAttribute("TalentId") ~= nil;
    Talent.LockedMain.Visible = not v47;
    Talent.UnlockedMain.Visible = v47;
    Talent.HelpMain.Visible = false;
    Talent.AreYouSure.Visible = false;

    if v47 then
        local Attribute = p45:GetAttribute("TalentClass");
        local Attribute2 = p45:GetAttribute("TalentDesc");
        Talent.UnlockedMain:FindFirstChild("ClassName").Text = Attribute .. ":";
        Talent.UnlockedMain.PerkInfo.TextLabel.Text = Attribute2;

        if p45:GetAttribute("LastTalentId") then
            Talent.UnlockedMain.Revert.Visible = true;
        else
            Talent.UnlockedMain.Revert.Visible = false;
        end;

        local v48 = u2.ClassList[Attribute];
        local u49 = u42[p45:GetAttribute("TalentStars")] or 1;
        local RareBackground = Talent.UnlockedMain.RareBackground;
        task.spawn(function() -- Line: 312
            -- upvalues: u49 (copy), RareBackground (copy), u46 (copy), u43 (ref), u13 (ref)
            if u49 >= 4 then
                RareBackground.Visible = true;
                RareBackground.ImageTransparency = 0;
                RareBackground.ImageColor3 = Color3.fromRGB(255, 140, 0);

                if u49 == 6 then
                    RareBackground.ImageColor3 = Color3.fromRGB(247, 0, 255);
                end;

                if u49 == 5 then
                    RareBackground.ImageColor3 = Color3.fromRGB(128, 0, 255);
                end;

                while u46 == u43 do
                    for i = 1, #u13 do
                        RareBackground.Image = u13[i];
                        wait(0.08);
                        local _ = i;
                    end;
                end;
            else
                RareBackground.ImageTransparency = 1;
                RareBackground.Visible = false;
            end;
        end);

        for i = 1, 3 do
            local v50;

            if i <= u44[u49][1] then
                Talent.UnlockedMain.Stars1:FindFirstChild(i).Visible = true;
                v50 = i;
            else
                Talent.UnlockedMain.Stars1:FindFirstChild(i).Visible = false;
                v50 = i;
            end;
        end;

        for i = 1, 3 do
            local v51;

            if i <= u44[u49][2] then
                Talent.UnlockedMain.Stars2:FindFirstChild(i).Visible = true;
                v51 = i;
            else
                Talent.UnlockedMain.Stars2:FindFirstChild(i).Visible = false;
                v51 = i;
            end;
        end;

        Talent.UnlockedMain.Class.Image = v48.Icon or u2.DefaultNoClassIcon;
        Talent.UnlockedMain.Class.Border.Image = u2.StarLevelBorders[math.clamp(u49, 1, 5)] or "";
    else
        local v52 = u2.ClassList[p45.Name];

        if v52 then
            Talent.LockedMain.BuyButton.TextLabel.Text = v52.TalentUnlockPrice;
        end;
    end;

    Talent.Visible = true;
end;

function AttemptPurchaseTalent(p53: userdata)
    -- upvalues: u2 (ref), LocalPlayer (copy), Client (copy), u14 (copy)
    if not p53 then
        return;
    end;

    if p53:GetAttribute("TalentId") then
        return;
    end;

    local Attribute = p53:GetAttribute("ClassName");
    local v54 = u2.ClassList[Attribute];

    if not v54 then
        return;
    end;

    local TalentUnlockPrice = v54.TalentUnlockPrice;
    local Attribute2 = LocalPlayer:GetAttribute("Diamonds");

    if TalentUnlockPrice <= Attribute2 then
        Client.Events.RequestUnlockTalent:FireServer(Attribute);

        return;
    end;

    local v55 = TalentUnlockPrice - Attribute2;

    for i, v in pairs(u14) do
        if v55 < v or i == #u14 then
            Client.Events.RequestPurchaseDevProduct:FireServer("Diamonds" .. v);

            return;
        end;
    end;
end;

function AttemptRerollTalent(p56: userdata)
    -- upvalues: u2 (ref), LocalPlayer (copy), Client (copy), u14 (copy)
    if not p56 then
        return;
    end;

    local Attribute = p56:GetAttribute("ClassName");
    local v57 = u2.ClassList[Attribute];

    if not v57 then
        return;
    end;

    local TalentRollPrice = v57.TalentRollPrice;
    local Attribute2 = LocalPlayer:GetAttribute("Diamonds");

    if TalentRollPrice <= Attribute2 then
        Client.Events.RequestRerollTalent:FireServer(Attribute);

        return;
    end;

    local v58 = TalentRollPrice - Attribute2;

    for i, v in pairs(u14) do
        if v58 < v or i == #u14 then
            Client.Events.RequestPurchaseDevProduct:FireServer("Diamonds" .. v);

            return;
        end;
    end;
end;

function AttemptRevertTalent(p59: userdata)
    -- upvalues: u2 (ref), Client (copy)
    if not p59 then
        return;
    end;

    local Attribute = p59:GetAttribute("ClassName");

    if not u2.ClassList[Attribute] then
        return;
    end;

    Client.Events.RequestRevertTalent:FireServer(Attribute);
end;

function IsOwned(p60)
    -- upvalues: LocalPlayer (copy)
    if LocalPlayer:FindFirstChild("ClassProgress") then
        if p60:IsA("Folder") then
            p60 = p60.Name;
        end;

        return LocalPlayer.ClassProgress:FindFirstChild(p60);
    end;
end;

function IsEquipped(p61)
    -- upvalues: LocalPlayer (copy)
    if not (LocalPlayer:FindFirstChild("ClassProgress") and p61) then
        return;
    end;

    if p61:IsA("Folder") then
        p61 = p61:GetAttribute("ClassName");
    end;

    local v62 = LocalPlayer.ClassProgress:FindFirstChild(p61);

    if v62 then
        return v62:GetAttribute("Equipped");
    end;
end;

function CanLevelUp(p63)
    local v64 = IsOwned(p63);
    local v65;

    if v64 == nil then
        v65 = false;
    else
        v65 = v64:GetAttribute("CanLevelUp") == true;
    end;

    return v65;
end;

function SetEquipped(p66, p67)
    -- upvalues: LocalPlayer (copy)
    if not LocalPlayer:FindFirstChild("ClassProgress") then
        return;
    end;

    local v68 = p66 or "None";

    if v68:IsA("Folder") then
        v68 = v68:GetAttribute("ClassName");
    end;

    local v69 = LocalPlayer.ClassProgress:FindFirstChild(v68);

    if v69 then
        v69:SetAttribute("Equipped", p67);
    end;
end;

function EquipClass(p70)
    -- upvalues: u3 (ref), Client (copy), u5 (ref)
    if p70 and not IsOwned(p70) then
        return;
    end;

    for _, child in pairs(u3:GetChildren()) do
        if IsEquipped(p70) and (not p70 or child:GetAttribute("ClassName") ~= p70:GetAttribute("ClassName")) then
            SetEquipped(child, false);
        elseif p70 and child:GetAttribute("ClassName") == p70:GetAttribute("ClassName") then
            SetEquipped(child, true);
        end;
    end;

    if p70 then
        Client.Events.UpdateEquipped:FireServer(p70:GetAttribute("ClassName"));
    else
        Client.Events.UpdateEquipped:FireServer("None");
    end;

    u5.Frame.ScrollingFrame.CanvasPosition = Vector2.new(0, 0);
    CreatePreview(GetSelected());
    RefreshAll();
end;

Client.Events.RejectEquip:Connect(function() -- Line: 499
    EquipClass();
end);
Client.Events.RejectPurchase:Connect(function(p71) -- Line: 502
    -- upvalues: LocalPlayer (copy)
    LocalPlayer:SetAttribute("Diamonds", p71 or 0);
end);

function GetEquipped()
    -- upvalues: u3 (ref)
    for _, child in pairs(u3:GetChildren()) do
        if IsEquipped(child) then
            return child;
        end;
    end;
end;

function ResetCamera()
    workspace.CurrentCamera.CameraType = camType or Enum.CameraType.Custom;
end;

function UpdateClassSign(p72)
    local SurfaceGui = workspace.ClassFolder.ClassSign.Sign.SurfaceGui;

    if p72 and p72 ~= "None" then
        SurfaceGui.Enabled = true;
        SurfaceGui.Frame.TextLabel.Text = p72:upper();
        SurfaceGui.Frame.TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255);
        SurfaceGui.Frame.TextLabel.UIStroke.Enabled = false;

        return;
    end;

    SurfaceGui.Enabled = true;
    SurfaceGui.Frame.TextLabel.Text = "CLASSES";
    SurfaceGui.Frame.TextLabel.TextColor3 = Color3.fromRGB(255, 242, 144);
    SurfaceGui.Frame.TextLabel.UIStroke.Enabled = true;
end;

function DoLevelUp(p73)
    -- upvalues: Client (copy), LagfreeEmit (copy), u6 (ref)
    Client.Sound.Play("LevelUp");
    local v74 = GetSelected();

    if not v74 then
        return;
    end;

    if v74:GetAttribute("ClassName") ~= p73.Name then
        return;
    end;

    local Children = workspace.ClassFolder:FindFirstChild("HRPpos").Particles:GetChildren();

    for _, v in pairs(Children) do
        print("EMITING!");
        LagfreeEmit.Emit(v, 5, 0.5, false);
    end;

    local v75 = u6.Levels.Main["Level" .. tostring(p73:GetAttribute("Level"))];

    if v75 then
        Client.UIEffects.PopDropUI(v75.PadUnlocked);
    end;
end;

function UpdateLevelProgress(p76, p77)
    -- upvalues: u8 (ref), u2 (ref), u7 (ref), u17 (copy), u6 (ref)
    local v78 = u8:FindFirstChild(p76);
    local v79;

    if v78 then
        v79 = v78:GetAttribute("CanLevelUp") or false;
    else
        v79 = false;
    end;

    local v80 = u2.ClassList[p76];

    if p77 == 3 then
        u7.MaxFrame.Visible = true;
        u7.Header2.Visible = false;
        u7.Header.CurrentFrame.Visible = false;
        u7.Header.GoalFrame.Visible = false;
        u7.ProgressBar.Visible = false;
        u7.Header.MaxFrame.Visible = true;

        for _, child in pairs(u6.Levels.Main:GetChildren()) do
            if child:IsA("Frame") then
                local SkipButton = child:FindFirstChild("SkipButton");

                if SkipButton then
                    SkipButton.Visible = false;
                end;
            end;
        end;
    else
        u7.MaxFrame.Visible = false;
        u7.Header2.Visible = true;
        u7.Header2.Title.TextLabel.Text = "Level " .. tostring(p77 + 1) .. " Requirements:";
        u7.Header.CurrentFrame.Visible = true;
        u7.Header.GoalFrame.Visible = true;
        u7.ProgressBar.Visible = true;
        u7.Header.MaxFrame.Visible = false;
        u7.Header.CurrentFrame.TextLabel.Text = "Lvl. " .. tostring(p77);
        u7.Header.GoalFrame.TextLabel.Text = "Lvl. " .. tostring(p77 + 1);
        local v81 = v80.LevelUp["Level" .. tostring(p77 + 1)];
        local v82 = 0;
        local v83 = 0;

        for i, v in pairs(v81) do
            local v84 = v78 and (v78:GetAttribute(i) or 0) or 0;
            local v85 = u7.Main.Template:Clone();
            local math_clamp_ret = math.clamp(v84, 0, v);
            v85.Task.Text = u2.QuestDescriptions[i] .. ":" or "error";
            v85.Count.Text = tostring(math_clamp_ret) .. " / " .. tostring(v);

            if v <= v84 then
                v85.Completed.Visible = true;
                v85.Count.Visible = false;
            else
                v85.Completed.Visible = false;
            end;

            v85.Parent = u7.Main;
            v85.Visible = true;
            v85.Name = i;
            table.insert(u17, v85);
            v82 = v82 + math_clamp_ret / v;
            v83 = v83 + 1;
        end;

        local v86 = v82 / v83;
        local Container = u7.ProgressBar.Container;
        Container.Progress.Size = UDim2.new(v86, 0, 1, 0);
        Container.Progress.Inner.Size = UDim2.new(1 / v86, 0, 1, 0);
    end;

    if v79 then
        for _, child in pairs(u6.Levels.Main:GetChildren()) do
            if child:IsA("Frame") then
                if child.Name:sub(-1) == tostring(p77 + 1) and (p76 and IsOwned(u8:FindFirstChild(p76))) then
                    child.LevelUp.Visible = true;
                    child.SkipButton.Visible = false;
                    child:GetAttribute("isFlashing");
                else
                    if child:FindFirstChild("LevelUp") then
                        child.LevelUp.Visible = false;
                        child.SkipButton.Visible = false;
                    end;

                    child:SetAttribute("isFlashing", false);
                end;
            end;
        end;

        return;
    end;

    for _, child in pairs(u6.Levels.Main:GetChildren()) do
        if child:IsA("Frame") and child.Name:sub(1, 5) == "Level" then
            if child:FindFirstChild("LevelUp") then
                child.LevelUp.Visible = false;

                if child.Name:sub(-1) == tostring(p77 + 1) and (p76 and IsOwned(u8:FindFirstChild(p76))) then
                    child.SkipButton.Visible = true;
                else
                    child.SkipButton.Visible = false;
                end;
            end;

            child:SetAttribute("isFlashing", false);
        end;
    end;
end;

function LoadClassModel(p87)
    -- upvalues: ReplicatedStorage (copy), LocalPlayer (copy), u16 (ref)
    if not ReplicatedStorage.Assets.Classes:FindFirstChild(p87) and p87 ~= "None" then
        return;
    end;

    workspace.ClassFolder:WaitForChild("HRPpos");

    if p87 == "None" then
        LocalPlayer.Character.Archivable = true;
        u16 = LocalPlayer.Character:Clone();
        u16.Name = "PlayerCharacter";
        LocalPlayer.Character.Archivable = false;
        local HumanoidRootPart = u16:FindFirstChild("HumanoidRootPart");
        u16.PrimaryPart = HumanoidRootPart;
        u16:ScaleTo(1.2);
        u16:FindFirstChild("Humanoid").DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None;
        HumanoidRootPart.Anchored = true;
        local v88 = u16.HumanoidRootPart:FindFirstChildOfClass("BillboardGui");

        if v88 then
            v88:Destroy();
        end;

        ReplicatedStorage.Assets.Classes.Lumberjack.Idle:Clone().Parent = u16;
    else
        u16 = ReplicatedStorage.Assets.Classes:FindFirstChild(p87):Clone();
    end;

    local Highlight = Instance.new("Highlight");
    Highlight.DepthMode = Enum.HighlightDepthMode.Occluded;
    Highlight.OutlineTransparency = 0.25;
    Highlight.FillTransparency = 1;
    Highlight.OutlineColor = Color3.new(1, 1, 1);
    Highlight.Parent = u16;
    u16.Parent = workspace:FindFirstChild("ClassFolder");
    u16:PivotTo(workspace.ClassFolder:WaitForChild("HRPpos").CFrame);
    local Idle = u16:FindFirstChild("Idle");

    if not Idle then
        return;
    end;

    u16.Humanoid.Animator:LoadAnimation(Idle):Play(0, 100, not Idle:GetAttribute("PlaybackSpeed") and 1 or Idle:GetAttribute("PlaybackSpeed"));

    for _, child in game.Workspace.ClassFolder.HRPpos.ChangeParticles:GetChildren() do
        child:Emit(child:GetAttribute("EmitCount"));
    end;
end;

function ResetModelOnClose()
    -- upvalues: u16 (ref), u17 (copy)
    if u16 then
        u16:Destroy();
        u16 = nil;
    end;

    for _, v in pairs(u17) do
        v:Destroy();
    end;

    UpdateClassSign("None");
end;

local TextService = game:GetService("TextService");

function CreatePreviewFrameGui()
    -- upvalues: u16 (ref), u4 (ref), u6 (ref), u7 (ref), StarterGui (copy), u17 (copy), u2 (ref), u8 (ref), Client (copy), TextService (copy)
    local v89 = GetSelected();
    local v90 = false;

    if u16 and (v89 and v89:GetAttribute("ClassName") ~= u16.Name) then
        u16:Destroy();
    else
        v90 = v89 and (u16 and v89:GetAttribute("ClassName") == u16.Name) and true or v90;
    end;

    if not u4.Visible then
        return;
    end;

    if not (v89 and (not v89 or v89 ~= "None")) then
        u6.Visible = false;
        u7.Visible = false;
        local ClassFolder = workspace:FindFirstChild("ClassFolder");

        if not ClassFolder then
            return;
        end;

        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false);
        LoadClassModel("None");

        if u4.Visible then
            workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable;
            workspace.CurrentCamera.FieldOfView = 55;
            local HRPpos = ClassFolder:FindFirstChild("HRPpos");
            workspace.CurrentCamera.CFrame = CFrame.lookAt(HRPpos.CamPos.WorldPosition, HRPpos.Attachment.WorldPosition);
        end;

        for _, v in pairs(u17) do
            v:Destroy();
        end;

        UpdateClassSign();

        return;
    end;

    if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
        camType = workspace.CurrentCamera.CameraType;
    end;

    local ClassFolder = workspace:FindFirstChild("ClassFolder");

    if not ClassFolder then
        return;
    end;

    local Attribute = v89:GetAttribute("ClassName");
    UpdateClassSign(Attribute);
    local v91 = u2.ClassList[Attribute];

    if not (Attribute and v91) then
        return;
    end;

    local v92 = u8:FindFirstChild(Attribute);
    local v93 = v92 and (v92:GetAttribute("Level") or 1) or 1;
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false);

    if not v90 then
        LoadClassModel(Attribute);
    end;

    if u4.Visible then
        Client.DailyQuestsClient.ForceCloseScreen();
        workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable;
        workspace.CurrentCamera.FieldOfView = 55;
        local HRPpos = ClassFolder:FindFirstChild("HRPpos");
        workspace.CurrentCamera.CFrame = CFrame.lookAt(HRPpos.CamPos.WorldPosition, HRPpos.Attachment.WorldPosition);
    end;

    for _, v in pairs(u17) do
        v:Destroy();
    end;

    for i, v in pairs(v91.StarterItems[v93]) do
        local v94 = u2.IconDatabase[i] or u2.IconDatabase.Gems;
        local v95 = u6.ClassItems.Main.Template:Clone();
        v95.Amount.TextLabel.Text = "x" .. tostring(v);
        v95.ImageLabel.Image = v94.assetid;
        v95.ItemName.Text = v94.name;
        v95.Name = i;
        v95.Visible = true;
        v95.Parent = u6.ClassItems.Main;
        table.insert(u17, v95);
    end;

    if v92 then
        UpdateTalent(v92);
    end;

    local Perks = v91.Perks;
    local u96 = {};

    for i = 1, 3 do
        local v97 = u6.Levels.Main["Level" .. tostring(i)];
        local v98 = #Perks[i];
        local v99 = i;

        for i2, v in pairs(Perks[i]) do
            local v100 = v97.Main.Template:Clone();

            if v:sub(1, 1) == "-" then
                v100.PerkText.Text = v;
            else
                v100.PerkText.Text = " <b>+</b> " .. v;
            end;

            v100.Name = "Perk" .. i2;
            v100.Visible = true;
            v100.Parent = v97.Main;
            v100.Size = UDim2.new(1, 0, 1 / v98, 0);

            if v99 <= v93 or v99 == 1 then
                v100.PerkText.TextColor3 = Color3.fromRGB(255, 255, 255);
            else
                v100.PerkText.TextColor3 = Color3.fromRGB(128, 137, 158);
            end;

            table.insert(u17, v100);
            table.insert(u96, v100);
        end;

        if v99 <= v93 or v99 == 1 then
            v97.Main.Image = "rbxassetid://117797258748846";
            v97.Main.ImageColor3 = Color3.fromRGB(255, 255, 255);
            v97.Header.BackgroundColor3 = Color3.fromRGB(232, 238, 255);
            v97.Padlock.Visible = false;
        else
            v97.Main.Image = "rbxassetid://96749637556509";
            v97.Main.ImageColor3 = Color3.fromRGB(88, 94, 145);
            v97.Header.BackgroundColor3 = Color3.fromRGB(47, 63, 106);
            v97.Padlock.Visible = true;
        end;
    end;

    u6.Visible = true;
    task.spawn(function() -- Line: 890
        -- upvalues: u96 (copy), TextService (ref)
        local u101 = nil;

        if not (pcall(function() -- Line: 893
            -- upvalues: u96 (ref), u101 (ref), TextService (ref)
            for _, v in pairs(u96) do
                if not u101 then
                    u101 = math.ceil(v.Parent.AbsoluteSize.Y / 3);
                end;

                local AbsoluteSize = v.PerkText.AbsoluteSize;
                local v102 = v;

                while u101 > 6 do
                    local GetTextBoundsParams = Instance.new("GetTextBoundsParams");
                    GetTextBoundsParams.Text = v102.PerkText.Text;
                    GetTextBoundsParams.Font = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Regular);
                    GetTextBoundsParams.Size = u101;
                    GetTextBoundsParams.Width = AbsoluteSize.X;
                    GetTextBoundsParams.RichText = true;
                    local TextBoundsAsync = TextService:GetTextBoundsAsync(GetTextBoundsParams);

                    if TextBoundsAsync.X < AbsoluteSize.X and TextBoundsAsync.Y < AbsoluteSize.Y then
                        break;
                    end;

                    u101 = u101 - 2;
                end;
            end;
        end) and (u101 and u101 > 6)) then
            return;
        end;

        for _, v in pairs(u96) do
            v.PerkText.TextSize = u101;
            v.PerkText.TextScaled = false;
            v.PerkText.TextWrapped = true;
        end;
    end);
end;

function CreatePreview(p103)
    -- upvalues: u2 (ref), u4 (ref), TweenService (copy), u8 (ref), u7 (ref), u6 (ref)
    if not p103 then
        return;
    end;

    local Attribute = p103:GetAttribute("ClassName");
    local u104 = u2.ClassList[Attribute];

    if not u104 and p103 ~= "None" then
        return;
    end;

    local v105 = IsOwned(p103);
    local v106 = IsEquipped(p103);
    local v107 = IsInStock(p103);
    local u108 = GetDiscount(p103);
    local u109 = u104.Price or 50;

    if u108 > 0 then
        local math_round_ret = math.round(u109 - u109 * (u108 / 100));
        u109 = math.max(math_round_ret, 1);
    end;

    local u110 = { "BuyButton", "EquipButton", "UnequipButton", "NoStockButton" };

    local function chooseButton(p111) -- Line: 960
        -- upvalues: u4 (ref), u110 (copy), u109 (ref), u108 (copy), u104 (copy), TweenService (ref)
        local v112 = u4:FindFirstChild(p111);

        for _, v in pairs(u110) do
            local v113 = u4:FindFirstChild(v);
            v113.Visible = p111 == v113.Name;
        end;

        if v112 and v112.Name == "BuyButton" then
            v112.TextLabel.Text = u109;

            if u108 > 0 then
                v112.Discount.Visible = true;
                v112.OldPrice.Visible = true;
                v112.OldPrice.Text = u104.Price;
                v112.TextLabel.Position = UDim2.new(0.5, 0, 0.55, 0);
            else
                v112.Discount.Visible = false;
                v112.OldPrice.Visible = false;
                v112.TextLabel.Position = UDim2.new(0.5, 0, 0.5, 0);
            end;
        end;

        if v112 then
            v112.Position = UDim2.new(0.5, 0, 0.775, 0);
            TweenService:Create(v112, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                Position = UDim2.new(0.5, 0, 0.823, 0)
            }):Play();
        end;
    end;

    if v106 then
        chooseButton("UnequipButton");
    elseif v105 then
        chooseButton("EquipButton");
    elseif p103 == "None" then
        chooseButton();
    elseif v107 then
        chooseButton("BuyButton");
    else
        chooseButton("NoStockButton");
    end;

    local v114 = u8:FindFirstChild(Attribute);
    local v115 = v114 and (v114:GetAttribute("Level") or 1) or 1;
    CreatePreviewFrameGui();

    if IsOwned(p103) then
        UpdateLevelProgress(Attribute, v115);
    else
        u7.Header2.Visible = false;
        u7.Header.Visible = false;
        u7.MaxFrame.Visible = false;
        u7.ProgressBar.Visible = false;
        u6.Levels.Main.Level2.SkipButton.Visible = false;
        u6.Levels.Main.Level3.SkipButton.Visible = false;
        u6.Levels.Main.Level2.LevelUp.Visible = false;
        u6.Levels.Main.Level3.LevelUp.Visible = false;
        u6.Talent.Visible = false;
    end;
end;

function GetSelected()
    -- upvalues: u3 (ref)
    for _, child in pairs(u3:GetChildren()) do
        if child:GetAttribute("Selected") then
            return child;
        end;
    end;
end;

function ChangeSelected(p116)
    -- upvalues: u3 (ref)
    if not (p116 and (not GetSelected() or GetSelected() ~= p116)) then
        return;
    end;

    for _, child in pairs(u3:GetChildren()) do
        child:SetAttribute("Selected", child == p116);
    end;

    CreatePreview(p116);
end;

local u117 = nil;
local u118 = nil;
local u119 = nil;

local function UpdateCanvasSize() -- Line: 1048
    -- upvalues: u5 (ref), u117 (ref), u118 (ref), u119 (ref)
    local ScrollingFrame = u5.Frame.ScrollingFrame;
    local UIGridLayout = ScrollingFrame.UIGridLayout;

    if not u117 then
        u117 = UIGridLayout.CellSize;
        u118 = UIGridLayout.CellPadding;
        u119 = ScrollingFrame.CanvasSize;
    end;

    local v120 = u119.Y.Scale * ScrollingFrame.Parent.AbsoluteSize.Y + u119.Y.Offset;
    local math_round_ret = math.round(u117.Y.Scale * v120 + u117.Y.Offset);
    local math_round_ret2 = math.round(u118.Y.Scale * v120 + u118.Y.Offset);
    local v121 = 0;

    for _, child in ipairs(ScrollingFrame:GetChildren()) do
        if child:IsA("ImageButton") and child.Visible then
            v121 = v121 + 1;
        end;
    end;

    UIGridLayout.CellSize = UDim2.new(u117.X.Scale, u117.X.Offset, 0, math_round_ret);
    UIGridLayout.CellPadding = UDim2.new(u118.X.Scale, u118.X.Offset, 0, math_round_ret2);
    local v122 = v121 / math.max(UIGridLayout.FillDirectionMaxCells, 1);
    local math_ceil_ret = math.ceil(v122);
    ScrollingFrame.CanvasSize = UDim2.new(0, 0, 0, math_ceil_ret * math_round_ret + (math_ceil_ret - 1) * math_round_ret2 + math_round_ret);
end;

task.spawn(function() -- Line: 1111
    -- upvalues: UpdateCanvasSize (copy)
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() -- Line: 1112
        -- upvalues: UpdateCanvasSize (ref)
        UpdateCanvasSize();
    end);
end);
local u123 = nil;
local u124 = 0;

function RenderButton(u125)
    -- upvalues: u2 (ref), u5 (ref), u9 (copy), u12 (copy), u124 (ref), Client (copy), u13 (copy), u123 (ref), TweenService (copy), u10 (ref), UpdateCanvasSize (copy)
    local Attribute = u125:GetAttribute("ClassName");

    if not Attribute then
        return;
    end;

    local v126 = u2.ClassList[Attribute];

    if not v126 then
        return;
    end;

    local v127 = v126.Stars or 1;
    local v128 = IsOwned(u125);
    local v129 = IsEquipped(u125);
    local v130 = IsInStock(u125);
    local v131 = GetDiscount(u125);
    local Attribute2 = u125:GetAttribute("Selected");
    local Attribute3 = u125:GetAttribute("New");
    local Attribute4 = u125:GetAttribute("HiddenFromShop");
    local Attribute5 = u125:GetAttribute("EventClass");
    local ScrollingFrame = u5.Frame.ScrollingFrame;
    local u132 = u9[u125];

    if not u132 then
        u132 = ScrollingFrame.Template:Clone();
        u132.ImageLabel.Image = v126.Icon or u2.DefaultNoClassIcon;
        u132.ImageLabel.Border.Image = u2.StarLevelBorders[math.clamp(v127, 1, 5)] or "";
        u132.NameHolder.NameLabel.RichText = true;
        u132.RareBackground.ImageTransparency = 0;

        if v127 == 6 then
            u132.RareBackground.ImageColor3 = Color3.fromRGB(247, 0, 255);
        end;

        for i = 1, u12[v127][1] do
            u132.Stars1:FindFirstChild(i).Visible = true;
            local _ = i;
        end;

        if u12[v127][2] > 0 then
            for i = 1, u12[v127][2] do
                u132.Stars2:FindFirstChild(i).Visible = true;
                local _ = i;
            end;
        end;

        local Center = Enum.HorizontalAlignment.Center;

        if v127 == 1 or (v127 == 2 or v127 == 4) then
            Center = Enum.HorizontalAlignment.Left;
        end;

        u132.Stars1.UIGridLayout.HorizontalAlignment = Center;
        u132.Stars2.UIGridLayout.HorizontalAlignment = Center;
        u9[u125] = u132;
        u132.Activated:Connect(function() -- Line: 1172
            -- upvalues: u124 (ref), Client (ref), u125 (copy)
            if os.clock() - u124 < 0.1 then
                return;
            end;

            Client.Sound.Play("SelectClass");
            ChangeSelected(u125);
        end);
        u132.Name = Attribute;
    end;

    u132.Price.Amount.Text = GetDiscountedPrice(v126.Price or 50, v131);

    if Attribute == "Engineer" then
        u132.NameHolder.NameLabel.Text = Attribute;
    elseif Attribute3 and not v128 then
        u132.NameHolder.NameLabel.Text = "<font color=\"#FFFF00\">(NEW)</font> " .. Attribute;
    elseif Attribute5 then
        u132.NameHolder.NameLabel.Text = "(EVENT) " .. Attribute;
    else
        u132.NameHolder.NameLabel.Text = Attribute;
    end;

    if v130 or Attribute4 and v128 then
        u132.Stock.Visible = false;
        u132.ImageColor3 = Color3.fromRGB(255, 255, 255);
        u132.NameHolder.NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255);
        u132.ImageLabel.ImageColor3 = Color3.fromRGB(255, 255, 255);
        u132.ImageLabel.Border.ImageColor3 = Color3.fromRGB(255, 255, 255);

        if v128 or not Attribute3 then
            u132.Exclaim.Visible = false;
        else
            u132.Exclaim.Visible = true;
        end;
    else
        u132.Exclaim.Visible = false;

        if v128 then
            u132.Stock.Visible = false;
            u132.OWNED.Visible = true;
        else
            u132.OWNED.Visible = false;
            u132.Price.Visible = true;
            u132.Tick.Visible = false;
            u132.ImageColor3 = Color3.fromRGB(140, 140, 140);
            u132.NameHolder.NameLabel.TextColor3 = Color3.fromRGB(161, 161, 161);
            u132.ImageLabel.ImageColor3 = Color3.fromRGB(143, 143, 143);
            u132.ImageLabel.Border.ImageColor3 = Color3.fromRGB(143, 143, 143);
        end;
    end;

    if v128 or v129 then
        u132.OWNED.Visible = true;
        u132.Price.Visible = false;
        u132.Tick.Visible = true;
        u132.ImageColor3 = Color3.fromRGB(255, 255, 255);

        if not v130 and Attribute3 then
            u132.NameHolder.NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255);
        end;

        u132.ImageLabel.ImageColor3 = Color3.fromRGB(255, 255, 255);
        u132.ImageLabel.Border.ImageColor3 = Color3.fromRGB(255, 255, 255);
    else
        u132.OWNED.Visible = false;
        u132.Price.Visible = true;
        u132.Tick.Visible = false;
    end;

    local v133;

    if v131 > 0 then
        v133 = not u132.Tick.Visible and v130;
    else
        v133 = false;
    end;

    u132.SaleFrame.Visible = v133;

    if v131 > 0 and v130 then
        u132.SaleFrame.Stock.Text = "-" .. v131 .. "%";
    end;

    if CanLevelUp(u125) then
        u132.Exclaim.Visible = true;
        u132.Exclaim.ImageColor3 = Color3.fromRGB(255, 0, 0);
        u132.Tick.Visible = false;
    else
        u132.Exclaim.ImageColor3 = ScrollingFrame.Template.Exclaim.ImageColor3;

        if u132.Tick.Visible then
            u132.Exclaim.Visible = false;
        end;
    end;

    if v127 < 5 or not u132.SaleFrame.Visible then
        u132.RareBackground.Visible = false;
    elseif not u132.RareBackground.Visible then
        u132.RareBackground.Visible = true;
        task.spawn(function() -- Line: 1282
            -- upvalues: u132 (ref), u9 (ref), u125 (copy), u13 (ref)
            local v134 = 0;

            while u132.RareBackground.Visible and u9[u125] == u132 do
                v134 = v134 % #u13 + 1;
                u132.RareBackground.Image = u13[v134];
                task.wait(0.08);
            end;
        end);
    end;

    if v129 then
        u132.Image = "rbxassetid://133132683075713";
        u132.BehindText.ImageColor3 = Color3.fromRGB(28, 113, 0);
        u132.ImageColor3 = Color3.fromRGB(255, 255, 255);
        u132.OWNED.Amount.Text = "EQUIPPED";
    else
        u132.Image = ScrollingFrame.Template.Image;
        u132.BehindText.ImageColor3 = ScrollingFrame.Template.BehindText.ImageColor3;
        u132.OWNED.Amount.Text = ScrollingFrame.Template.OWNED.Amount.Text;
    end;

    u132.Stock.Visible = false;

    if Attribute2 then
        CreatePreview(u125);

        if not u132.SelectedStroke.Enabled then
            if u123 then
                u123:Cancel();
            end;

            u132.SelectedStroke.Transparency = 0;
            u132.SelectedStroke.Enabled = true;
            u123 = TweenService:Create(u132.SelectedStroke, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
                Transparency = 0.7
            });
            u123:Play();
        end;

        if v129 then
            u132.Stock.LastStocked.Visible = false;
        end;
    else
        u132.SelectedStroke.Enabled = false;
        u132.Stock.LastStocked.Visible = false;
    end;

    if v126.Hidden or u10 and not v128 then
        u132.Visible = false;
    elseif Attribute4 and not v128 then
        u132.Visible = false;
    else
        u132.Visible = true;
    end;

    SortButtons();
    UpdateCanvasSize();
    u132.Parent = ScrollingFrame;
end;

function RefreshAll()
    -- upvalues: u3 (ref)
    for _, child in pairs(u3:GetChildren()) do
        if child:IsA("Folder") then
            RenderButton(child);
        end;
    end;
end;

local function FolderAttributeChanged(u135) -- Line: 1350
    u135.AttributeChanged:Connect(function(p136) -- Line: 1351
        -- upvalues: u135 (copy)
        RenderButton(u135);
    end);
end;

function SetTimerGui()
    -- upvalues: u3 (ref)
    local Attribute = u3:GetAttribute("RotateTime");

    if not Attribute then
        return "";
    end;

    local v137 = Attribute - workspace:GetServerTimeNow();

    if v137 <= 0 then
        return "0 hours 0 minutes";
    end;

    local math_floor_ret = math.floor(v137 / 3600);
    local math_floor_ret2 = math.floor(v137 % 3600 / 60);
    local math_floor_ret3 = math.floor(v137 % 60 + 0.1);

    if math_floor_ret == 0 and math_floor_ret2 < 5 then
        return string.format("%d %s %d %s", math_floor_ret2, math_floor_ret2 == 1 and "minute" or "minutes", math_floor_ret3, math_floor_ret3 == 1 and "second" or "seconds");
    end;

    return string.format("%d %s %d %s", math_floor_ret, math_floor_ret == 1 and "hour" or "hours", math_floor_ret2, math_floor_ret2 == 1 and "minute" or "minutes");
end;

function InitializeClassList()
    -- upvalues: u3 (ref), u9 (copy), ReplicatedStorage (copy), u2 (ref), u5 (ref), u4 (ref), TweenService (copy), u124 (ref), UpdateCanvasSize (copy)
    for _, child in pairs(u3:GetChildren()) do
        if child:IsA("Folder") then
            RenderButton(child);
            child.AttributeChanged:Connect(function(p138) -- Line: 1351
                -- upvalues: child (copy)
                RenderButton(child);
            end);
        end;
    end;

    u3.ChildAdded:Connect(function(u139) -- Line: 1394
        if u139:IsA("Folder") then
            RenderButton(u139);
            u139.AttributeChanged:Connect(function(p140) -- Line: 1351
                -- upvalues: u139 (copy)
                RenderButton(u139);
            end);
        end;
    end);
    u3.ChildRemoved:Connect(function(p141) -- Line: 1401
        -- upvalues: u9 (ref)
        if p141:IsA("Folder") and u9[p141] then
            u9[p141]:Destroy();
            u9[p141] = nil;
        end;
    end);
    ReplicatedStorage.Shop.Classes.ChildAdded:Connect(function(p142) -- Line: 1410
        -- upvalues: u2 (ref)
        if p142.Name == "ClassesDatabase" then
            u2 = require(p142);
            RefreshAll();
        end;
    end);
    task.spawn(function() -- Line: 1417
        -- upvalues: u5 (ref), u3 (ref)
        while true do
            while true do
                u5.Header.Timer.Text = SetTimerGui();
                local Attribute = u3:GetAttribute("RotateTime");

                if not Attribute then
                    break;
                end;

                local v143 = Attribute - workspace:GetServerTimeNow();
                local v144 = v143 - math.floor(v143);
                local math_max_ret = math.max(v144, 0);
                task.wait(math_max_ret);
            end;

            task.wait(1);
        end;
    end);
    task.spawn(function() -- Line: 1434
        -- upvalues: u9 (ref), u4 (ref), u5 (ref), TweenService (ref)
        while true do
            task.wait(2);

            for i, v in pairs(u9) do
                if u4.Visible and CanLevelUp(i) then
                    local Rotation = u5.Frame.ScrollingFrame.Template.Exclaim.Rotation;
                    v.Exclaim.Rotation = Rotation + 15;
                    TweenService:Create(v.Exclaim, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
                        Rotation = Rotation
                    }):Play();
                end;
            end;
        end;
    end);
    u5.Frame.ScrollingFrame:GetPropertyChangedSignal("CanvasPosition"):Connect(function() -- Line: 1447
        -- upvalues: u124 (ref)
        u124 = os.clock();
    end);
    UpdateCanvasSize();
end;

function v1.CloseGui() -- Line: 1454
    CloseGui();
end;

Client.Events.CantRerollNow:Connect(function() -- Line: 1458
    -- upvalues: Client (copy)
    Client.PopUpUI.AddPopUp("can\'t reroll this close to shop refresh", "warning");
end);

function CloseGui()
    -- upvalues: Client (copy), GuiService (copy), u4 (ref), StarterGui (copy)
    Client.Sound.Play("CloseButton");
    GuiService.TouchControlsEnabled = true;
    u4.Visible = false;
    Client.Interface.LeftButtons.Visible = true;
    Client.Interface.RightButtons.Visible = true;
    ToggleOverheadPrices(true);
    workspace.CurrentCamera.FieldOfView = 70;
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true);
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true);
    ResetCamera();
    ResetModelOnClose();
end;

function OpenGui()
    -- upvalues: LocalPlayer (copy), Client (copy), UpdateCanvasSize (copy), GuiService (copy), u4 (ref), u11 (ref), StarterGui (copy)
    if not LocalPlayer:GetAttribute("DataHasLoaded") then
        Client.PopUpUI.AddPopUp("Data has not finished loading, please wait", "warning");

        return;
    end;

    UpdateCanvasSize();
    GuiService.TouchControlsEnabled = false;
    Client.Sound.Play("CloseButton");
    u4.Visible = true;
    Client.Interface.Badges.Visible = false;
    Client.Interface.LeftButtons.Shop.Exclaim.Visible = false;
    Client.Interface.LeftButtons.Visible = false;
    Client.Interface.RightButtons.Visible = false;
    ToggleOverheadPrices(false);
    task.spawn(function() -- Line: 1493
        -- upvalues: u11 (ref)
        u11 = true;
        task.wait(0.5);
        u11 = false;
    end);
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false);
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false);
    RefreshAll();
    CreatePreview(GetSelected());
end;

function TalentCycleFX()
    -- upvalues: u6 (ref), u2 (ref), Client (copy)
    local LockedMain = u6.Talent.LockedMain;
    u2 = Client.Databases.ClassesDatabase;
    local u145 = "";

    local function PickRandom() -- Line: 1512
        -- upvalues: u2 (ref), u145 (ref)
        local v146 = {};
        local v147 = {};

        for _, v in pairs(u2.ClassList) do
            if v.Icon then
                table.insert(v146, v.Icon);

                if u145 ~= v.Icon then
                    table.insert(v147, v.Icon);
                end;
            end;
        end;

        local v148 = #v147 == 0 and v146 and v146 or v147;

        if #v148 <= 0 then
            return "";
        end;

        local v149 = v148[math.random(1, #v148)];
        u145 = v149;

        return v149;
    end;

    while true do
        LockedMain.Class.Image = PickRandom();
        task.wait(1);
    end;
end;

Client.Events.BoughtTalent:Connect(function(p150) -- Line: 1541
    -- upvalues: Client (copy)
    local v151 = Client.Databases.ClassesDatabase.ClassList[p150];

    if not v151 then
        return;
    end;

    if v151.Stars >= 3 then
        Client.Sound.Play("RollTalentRare");

        return;
    end;

    Client.Sound.Play("RollTalent");
end);
local u152 = false;

function UnlockFX(p153)
    -- upvalues: u5 (ref), Client (copy)
    local v154 = u5.Frame.ScrollingFrame:FindFirstChild(p153);

    if not v154 then
        print("RETURNING" .. p153);

        return;
    end;

    local PadUnlocked = v154:FindFirstChild("PadUnlocked");
    Client.Sound.Play("Unlock");

    if PadUnlocked then
        print("FOUND ICON!");
        Client.UIEffects.PopDropUI(PadUnlocked);
    end;
end;

function OnPurchased(p155)
    -- upvalues: u4 (ref)
    if u4.Visible == true then
        UnlockFX(p155);
    end;
end;

Client.Events.ClassPurchased:Connect(OnPurchased);
Client.Events.OnRerolled:Connect(function() -- Line: 1578
    -- upvalues: Client (copy)
    Client.Sound.Play("ClassReroll");
end);
local u156 = false;
local u157 = false;
Client.Events.PopulateTalentList:Connect(function(p158, p159, p160, p161, p162, p163) -- Line: 1585
    -- upvalues: u157 (ref), u6 (ref), Client (copy)
    if u157 then
        return;
    end;

    u157 = true;
    local ScrollingFrame = u6.Talent.TalentList.ScrollingFrame;
    local v164 = 0;
    local v165 = {
        p158,
        p159,
        p160,
        p161,
        p162,
        p163
    };

    for i = 1, 5 do
        local v166 = ScrollingFrame.StarsTemplate:Clone();

        for i2 = 1, i do
            v166:FindFirstChild("star" .. i2).Visible = true;
            local _ = i2;
        end;

        v166.Parent = ScrollingFrame;
        v166.LayoutOrder = v164;
        v166.Visible = true;
        v164 = v164 + 1;

        for _, v in pairs(v165[i]) do
            local v167 = ScrollingFrame.Template:Clone();
            v167.LayoutOrder = v164;
            v167.TextLabel.Text = v.Description;
            v167.Visible = true;

            if v.Class and Client.Databases.ClassesDatabase.ClassList[v.Class] then
                v167.ImageLabel.Image = Client.Databases.ClassesDatabase.ClassList[v.Class].Icon or "";
            else
                v167.ImageLabel.Image = " ";
            end;

            v167.Parent = ScrollingFrame;
            v164 = v164 + 1;
        end;
    end;
end);
Client.Events.ClassShopUpdated:Connect(function() -- Line: 1622
    PopulateStoreWindow();
end);

function PopulateStoreWindow()
    -- upvalues: u2 (ref), LocalPlayer (copy), ReplicatedStorage (copy), u4 (ref)
    if not u2 then
        return;
    end;

    local UserId = LocalPlayer.UserId;

    for _, child in pairs(workspace.ClassFolder.ViewModels.Characters:GetChildren()) do
        child:Destroy();
    end;

    local Children = ReplicatedStorage.Shop.Classes:GetChildren();
    local v168 = {};

    for _, v in pairs(Children) do
        local Attribute = v:GetAttribute("InStock" .. UserId);
        local Attribute2 = v:GetAttribute("InStock");
        local v169 = false;
        local v170;

        if Attribute == true then
            v170 = true;
        elseif Attribute2 == true and Attribute == false then
            v170 = false;
        else
            v170 = Attribute2 == true and Attribute == nil and true or v169;
        end;

        local v171 = GetDiscount(v);

        if v170 and (v171 > 0 and not v:GetAttribute("HiddenFromShop")) then
            local v172 = u2.ClassList[v.Name].Price or 50;
            local v173 = GetDiscountedPrice(v172, v171);
            table.insert(v168, {
                name = v.Name,
                price = v172,
                salePrice = v173
            });
        end;
    end;

    table.sort(v168, function(p174, p175) -- Line: 1659
        return p174.price > p175.price;
    end);

    for i = 1, 6 do
        local v176;

        if v168[i] then
            local v177 = v168[i];
            local v178 = workspace.ClassFolder.ViewModels.HRPs:FindFirstChild((tostring(i)));
            local v179 = ReplicatedStorage.Assets.Classes:FindFirstChild(v168[i].name);

            if v178 and v179 then
                local v180 = v179:Clone();
                v180.Parent = workspace.ClassFolder.ViewModels.Characters;
                v180:PivotTo(v178.CFrame);
                local v181 = workspace.ClassFolder.ViewModels.ClassPriceOverhead:Clone();
                v181.Parent = v180:FindFirstChild("Head") or v180:FindFirstChild("HumanoidRootPart");
                v181.Price.Amount.Text = v177.salePrice;
                v181.Price.OldPrice.Text = v177.price;
                v181.Enabled = not u4.Visible;
                local Idle = v180:FindFirstChild("Idle");
                v180.Humanoid.Animator:LoadAnimation(Idle):Play(0, 100, not Idle:GetAttribute("PlaybackSpeed") and 1 or Idle:GetAttribute("PlaybackSpeed"));
                v176 = i;
            else
                v176 = i;
            end;
        else
            v176 = i;
        end;
    end;
end;

function ToggleOverheadPrices(p182: boolean)
    for _, child in pairs(workspace.ClassFolder.ViewModels.Characters:GetChildren()) do
        if child:FindFirstChild("Head") and child.Head:FindFirstChild("ClassPriceOverhead") then
            child.Head.ClassPriceOverhead.Enabled = p182;
        end;
    end;
end;

local function ResizeTalentWindow() -- Line: 1699
    -- upvalues: u6 (ref)
    local ScrollingFrame = u6.Talent.TalentList.ScrollingFrame;
    local v183 = ScrollingFrame.AbsoluteSize.X * 0.11;
    local v184 = 0;

    for _, child in ipairs(ScrollingFrame:GetChildren()) do
        if child:IsA("Frame") and child.Visible then
            v184 = v184 + 1;
        end;
    end;

    ScrollingFrame.UIGridLayout.CellSize = UDim2.new(1, 0, 0, v183);
    ScrollingFrame.UIGridLayout.CellPadding = UDim2.new(0, 0, 0, 0);
    ScrollingFrame.CanvasSize = UDim2.new(0, 0, 0, v184 * v183 + (v184 - 1) * 0 + v183);
end;

function InitializeButtons()
    -- upvalues: u5 (ref), Client (copy), u10 (ref), LocalPlayer (copy), u4 (ref), ContextActionService (copy), GamepadService (copy), u152 (ref), u6 (ref), u8 (ref), u156 (ref), u157 (ref), ResizeTalentWindow (copy)
    u5.OwnedToggle.MouseButton1Down:Connect(function() -- Line: 1724
        -- upvalues: Client (ref), u10 (ref), u5 (ref)
        Client.Sound.Play("KeyPress");
        u10 = not u10;
        u5.OwnedToggle.ImageLabel.Visible = u10;
        RefreshAll();
    end);
    local u185 = false;
    u5.RerollButton.Activated:Connect(function() -- Line: 1731
        -- upvalues: u185 (ref), u5 (ref), Client (ref)
        if not u185 then
            u185 = true;
            u5.RerollButton.ImageColor3 = Color3.fromRGB(111, 125, 167);
            Client.Sound.Play("CloseButton");
            Client.Events.RerollShop:FireServer();
            task.wait(1);
            u5.RerollButton.ImageColor3 = Color3.new(1, 1, 1);
            u185 = false;
        end;
    end);

    local function UpdateRerollPrice() -- Line: 1742
        -- upvalues: LocalPlayer (ref), u5 (ref)
        local v186 = LocalPlayer:GetAttribute("RerollPrice") or 99;

        if v186 == 0 then
            u5.RerollButton.PriceLabel.Text = "Free!";

            return;
        end;

        u5.RerollButton.PriceLabel.Text = v186;
    end;

    LocalPlayer:GetAttributeChangedSignal("RerollPrice"):Connect(UpdateRerollPrice);
    local v187 = LocalPlayer:GetAttribute("RerollPrice") or 99;

    if v187 == 0 then
        u5.RerollButton.PriceLabel.Text = "Free!";
    else
        u5.RerollButton.PriceLabel.Text = v187;
    end;

    u4.EquipButton.MouseButton1Down:Connect(function() -- Line: 1753
        -- upvalues: Client (ref)
        Client.Sound.Play("KeyPress");
        EquipClass(GetSelected());
        Client.Sound.Play("EquipClass");
    end);
    u4.UnequipButton.MouseButton1Down:Connect(function() -- Line: 1758
        -- upvalues: Client (ref)
        Client.Sound.Play("KeyPress");
        EquipClass();
    end);
    u4.CloseButton.MouseButton1Down:Connect(function() -- Line: 1762
        -- upvalues: Client (ref)
        Client.Sound.Play("CloseButton");
        CloseGui();
    end);
    Client.Interface.LeftButtons.Shop.Activated:Connect(function() -- Line: 1767
        -- upvalues: u4 (ref)
        if u4.Visible then
            CloseGui();

            return;
        end;

        OpenGui();
    end);
    ContextActionService:BindActionAtPriority("ToggleClassShop", function(p188, p189, p190) -- Line: 1774
        -- upvalues: u4 (ref), GamepadService (ref)
        if p189 ~= Enum.UserInputState.Begin then
            return Enum.ContextActionResult.Pass;
        end;

        if u4.Visible then
            CloseGui();
            GamepadService:DisableGamepadCursor();
        else
            OpenGui();
            GamepadService:EnableGamepadCursor(u4);
        end;

        return Enum.ContextActionResult.Sink;
    end, false, Enum.ContextActionPriority.High.Value + 1, unpack(Client.XboxControlsClient.OpenWindowButtons.Classes));
    u4.BuyButton.MouseButton1Down:Connect(function() -- Line: 1789
        -- upvalues: Client (ref), u152 (ref)
        Client.Sound.Play("KeyPress");

        if u152 then
            return;
        end;

        u152 = true;
        local v191 = GetSelected();

        if v191 and not IsOwned(v191) then
            Client.Sound.Play("BuyClass");
            AttemptPurchase(v191);
        end;

        task.spawn(function() -- Line: 1800
            -- upvalues: u152 (ref)
            wait(0.55);
            u152 = false;
        end);
    end);

    for _, v in pairs({ u6.Levels.Main.Level2.SkipButton, u6.Levels.Main.Level3.SkipButton }) do
        v.Activated:Connect(function() -- Line: 1811
            -- upvalues: LocalPlayer (ref), Client (ref)
            if LocalPlayer:GetAttribute("SkipClassPurchaseOpen") then
                return;
            end;

            local v192 = GetSelected();

            if not v192 then
                return;
            end;

            Client.Sound.Play("KeyPress");
            print(v192:GetAttribute("ClassName"));
            Client.Events.RequestLevelSkipClass:FireServer(v192:GetAttribute("ClassName"));
        end);
    end;

    local v193 = { u6.Levels.Main.Level2.LevelUp, u6.Levels.Main.Level3.LevelUp };
    local Mouse = LocalPlayer:GetMouse();

    for _, v in pairs(v193) do
        v.Activated:Connect(function(p194: userdata) -- Line: 1833
            -- upvalues: Client (ref), Mouse (copy), v (copy)
            local v195 = GetSelected();

            if not v195 then
                return;
            end;

            Client.Sound.Play("KeyPress");
            local Color3_fromRGB_ret = Color3.fromRGB(255, 243, 181);
            local Vector2_new_ret = Vector2.new(Mouse.X, Mouse.Y);
            Client.UIEffects.RippleAtCursor(Color3_fromRGB_ret, 4, 2, 3, Vector2_new_ret);
            v.Visible = false;
            Client.Events.RequestLevelUpClass:FireServer(v195:GetAttribute("ClassName"));
        end);
    end;

    local Talent = u6.Talent;
    Talent.LockedMain.BuyButton.Activated:Connect(function(p196: userdata) -- Line: 1860
        -- upvalues: Client (ref), u152 (ref)
        Client.Sound.Play("KeyPress");

        if u152 then
            return;
        end;

        u152 = true;
        local v197 = GetSelected();

        if v197 and IsOwned(v197) then
            Client.Sound.Play("BuyClass");
            AttemptPurchaseTalent(v197);
        end;

        task.spawn(function() -- Line: 1872
            -- upvalues: u152 (ref)
            wait(0.55);
            u152 = false;
        end);
    end);
    Talent.AreYouSure.Yes.Activated:Connect(function() -- Line: 1878
        -- upvalues: Client (ref), Talent (copy)
        local v198 = GetSelected();

        if v198 and IsOwned(v198) then
            Client.Sound.Play("BuyClass");
            AttemptRerollTalent(v198);
        end;

        Talent.AreYouSure.Visible = false;
        Talent.UnlockedMain.Visible = true;
    end);
    Talent.AreYouSure.No.Activated:Connect(function() -- Line: 1888
        -- upvalues: Client (ref), Talent (copy)
        GetSelected();
        Client.Sound.Play("CloseButton");
        Talent.AreYouSure.Visible = false;
        Talent.UnlockedMain.Visible = true;
    end);
    Talent.UnlockedMain.BuyButton.Activated:Connect(function(p199: userdata) -- Line: 1896
        -- upvalues: Client (ref), u152 (ref), Talent (copy), u8 (ref)
        Client.Sound.Play("KeyPress");

        if u152 then
            return;
        end;

        u152 = true;
        Talent.UnlockedMain.BuyButton.ImageColor3 = Color3.fromRGB(46, 126, 127);
        u8:FindFirstChild(GetSelected().Name);
        Talent.AreYouSure.Visible = true;
        Talent.UnlockedMain.Visible = false;
        task.spawn(function() -- Line: 1918
            -- upvalues: Talent (ref), u152 (ref)
            task.wait(1);
            Talent.UnlockedMain.BuyButton.ImageColor3 = Color3.fromRGB(92, 252, 255);
            u152 = false;
        end);
    end);
    Talent.UnlockedMain.Revert.Activated:Connect(function(p200: userdata) -- Line: 1926
        -- upvalues: Client (ref), u152 (ref), Talent (copy)
        Client.Sound.Play("KeyPress");

        if u152 then
            return;
        end;

        u152 = true;
        Talent.UnlockedMain.Revert.ImageColor3 = Color3.fromRGB(139, 64, 127);
        local v201 = GetSelected();

        if v201 and IsOwned(v201) then
            AttemptRevertTalent(v201);
        end;

        task.spawn(function() -- Line: 1938
            -- upvalues: Talent (ref), u152 (ref)
            wait(1.5);
            Talent.UnlockedMain.Revert.ImageColor3 = Color3.fromRGB(255, 117, 233);
            u152 = false;
        end);
    end);
    Talent.UnlockedMain.Help.Activated:Connect(function(p202: userdata) -- Line: 1946
        -- upvalues: Client (ref), Talent (copy)
        Client.Sound.Play("KeyPress");
        Talent.HelpMain.Visible = true;
        Talent.UnlockedMain.Visible = false;
    end);
    Talent.HelpMain.Close.Activated:Connect(function(p203: userdata) -- Line: 1952
        -- upvalues: Client (ref), Talent (copy)
        Client.Sound.Play("KeyPress");
        Talent.HelpMain.Visible = false;
        Talent.UnlockedMain.Visible = true;
        Talent.TalentList.Visible = false;
    end);
    Talent.HelpMain.List.Activated:Connect(function(p204: userdata) -- Line: 1959
        -- upvalues: Client (ref), u156 (ref), u157 (ref), Talent (copy), ResizeTalentWindow (ref)
        Client.Sound.Play("KeyPress");

        if not u156 then
            Client.Events.PopulateTalentList:FireServer();
            u156 = true;
        end;

        task.spawn(function() -- Line: 1965
            -- upvalues: u157 (ref), Talent (ref), ResizeTalentWindow (ref)
            repeat
                wait(0.1);
            until u157;

            Talent.TalentList.Visible = true;
            ResizeTalentWindow();
        end);
    end);
    Talent.TalentList.Close.Activated:Connect(function(p205: userdata) -- Line: 1973
        -- upvalues: Client (ref), Talent (copy)
        Client.Sound.Play("KeyPress");
        Talent.TalentList.Visible = false;
    end);
    task.spawn(function() -- Line: 1978
        -- upvalues: Client (ref), Talent (copy)
        for i, v in Client.Events.GetTalentRollOdds:InvokeServer() do
            local v206 = Talent.HelpMain.Odds:FindFirstChild(i);

            if v206 then
                v206.Odds.Text = v .. "%";
            end;
        end;
    end);
end;

function InitiateClassNPC(u207)
    -- upvalues: u3 (ref)
    task.spawn(function() -- Line: 2002
        -- upvalues: u207 (copy), u3 (ref)
        local v208 = u207:IsDescendantOf(workspace) and u207:WaitForChild("HumanoidRootPart"):WaitForChild("Attachment"):WaitForChild("ProximityPrompt");

        if v208 then
            v208.Triggered:Connect(function() -- Line: 2006
                -- upvalues: u207 (ref), u3 (ref)
                local Attribute = u207:GetAttribute("Class");
                local v209 = nil;

                for _, child in pairs(u3:GetChildren()) do
                    if child:GetAttribute("ClassName") == Attribute then
                        v209 = child;
                    end;
                end;

                if v209 then
                    ChangeSelected(v209);
                    OpenGui();
                end;
            end);
        end;
    end);
end;

function InitiateClassShopButton()
    task.spawn(function() -- Line: 2025
        workspace:WaitForChild("ClassFolder"):WaitForChild("ClassShopButton"):WaitForChild("Part"):WaitForChild("Attachment"):WaitForChild("ProximityPrompt").Triggered:Connect(function() -- Line: 2027
            OpenGui();
        end);
    end);
end;

function UpdateClassesIndicator()
    -- upvalues: u8 (ref), Client (copy)
    local v210 = false;

    for _, child in pairs(u8:GetChildren()) do
        if child:GetAttribute("CanLevelUp") and child:GetAttribute("CanLevelUp") == true then
            v210 = true;
            break;
        end;
    end;

    local CanLevelIndicator = Client.Interface.LeftButtons.Shop.CanLevelIndicator;

    if not v210 then
        if CanLevelIndicator.Visible == true then
            CanLevelIndicator.Visible = false;
        end;

        return;
    end;

    if CanLevelIndicator.Visible == true then
        return;
    end;

    CanLevelIndicator.Visible = true;
end;

function SetupClassListener(u211)
    -- upvalues: u3 (ref)
    local u212 = nil;

    for _, child in pairs(u3:GetChildren()) do
        if u211.Name == child:GetAttribute("ClassName") then
            u212 = child;
        end;
    end;

    if u212 then
        RenderButton(u212);
    end;

    u211.AttributeChanged:Connect(function(p213: string) -- Line: 2068
        -- upvalues: u211 (copy), u212 (ref)
        if p213 == "Level" then
            DoLevelUp(u211);

            if u212 then
                RenderButton(u212);
            end;
        else
            if p213 == "CanLevelUp" then
                if u212 then
                    RenderButton(u212);
                end;

                UpdateClassesIndicator();

                return;
            end;

            if p213 == "Equipped" then
                if u212 then
                    RenderButton(u212);
                end;
            elseif p213 == "Owned" then
                if u212 then
                    RenderButton(u212);
                end;
            elseif p213 == "HiddenFromShop" then
                if u212 then
                    RenderButton(u212);
                end;
            elseif p213 == "TalentId" then
                local v214 = GetSelected();

                if v214 and v214:GetAttribute("ClassName") == u211.Name then
                    UpdateTalent(u211);
                end;
            end;
        end;
    end);
    UpdateClassesIndicator();
end;

function InitializeClassListeners()
    -- upvalues: u8 (ref), u4 (ref)
    for _, child in pairs(u8:GetChildren()) do
        SetupClassListener(child);
    end;

    u8.ChildAdded:Connect(function(p215) -- Line: 2105
        -- upvalues: u4 (ref)
        SetupClassListener(p215);

        if u4.Visible == true and (p215:GetAttribute("Level") and p215:GetAttribute("Level") == 2) then
            DoLevelUp(p215);
        end;
    end);
end;

function CheckRerollsDisabled()
    -- upvalues: Client (copy), PolicyService (copy), LocalPlayer (copy)
    local RerollButton = Client.Interface.Classes.RotatingShop.RerollButton;

    if PolicyService:GetPolicyInfoForPlayerAsync(LocalPlayer).ArePaidRandomItemsRestricted then
        RerollButton.Visible = false;
    end;
end;

function v1.Init() -- Line: 2123
    -- upvalues: u3 (ref), ReplicatedStorage (copy), u4 (ref), Client (copy), u5 (ref), u6 (ref), u7 (ref), u8 (ref), LocalPlayer (copy), u2 (ref), u15 (ref), UtilityAlec (copy), u13 (copy)
    task.spawn(function() -- Line: 2125
        local StarterGui2 = game:GetService("StarterGui");
        local v216;

        repeat
            v216 = pcall(function() -- Line: 2128
                -- upvalues: StarterGui2 (copy)
                StarterGui2:SetCore("ResetButtonCallback", false);
            end);
            task.wait(1);
        until v216;
    end);
    task.spawn(function() -- Line: 2135
        CheckRerollsDisabled();
    end);
    task.spawn(function() -- Line: 2139
        local v217 = {
            { Color3.fromRGB(238, 40, 40), Color3.fromRGB(238, 71, 65) },
            { Color3.fromRGB(15, 179, 255), Color3.fromRGB(93, 185, 255) },
            { Color3.fromRGB(255, 85, 0), Color3.fromRGB(255, 127, 41) },
            { Color3.fromRGB(12, 255, 48), Color3.fromRGB(66, 255, 72) },
            { Color3.fromRGB(255, 227, 16), Color3.fromRGB(255, 233, 70) },
            { Color3.fromRGB(255, 51, 238), Color3.fromRGB(255, 97, 234) },
            { Color3.fromRGB(171, 37, 255), Color3.fromRGB(189, 84, 255) }
        };
        local v218 = workspace:WaitForChild("ClassFolder"):WaitForChild("Daily Shop Sign");
        local v219 = 0;

        while true do
            task.wait(1);
            local v220;

            repeat
                v220 = math.random(1, #v217);
            until v220 ~= v219;

            local v221 = v217[v220];

            for _, child in pairs(v218.Bulbs:GetChildren()) do
                local v222 = tonumber(child.Name) % 2;
                child["Meshes/lightbulb_Cylinder"].Color = v221[v222 + 1];
            end;

            v218.Sign.PointLight.Color = v221[1];
            v219 = v220;
        end;
    end);
    task.spawn(function() -- Line: 2165
        -- upvalues: u3 (ref), ReplicatedStorage (ref), u4 (ref), Client (ref), u5 (ref), u6 (ref), u7 (ref), u8 (ref), LocalPlayer (ref), u2 (ref), u15 (ref), UtilityAlec (ref), u13 (ref)
        u3 = ReplicatedStorage:WaitForChild("Shop"):WaitForChild("Classes");
        u4 = Client.Interface.Classes;
        u5 = u4.RotatingShop;
        u6 = u4.Preview;
        u7 = u4.LevelProgress;
        u8 = LocalPlayer:WaitForChild("ClassProgress");
        u2 = Client.Databases.ClassesDatabase;
        InitializeClassList();
        InitializeButtons();
        InitializeClassListeners();
        PopulateStoreWindow();
        ChangeSelected(GetEquipped() or u15);
        Client.Utility.ForAllTagged("ClassNPC", InitiateClassNPC);
        InitiateClassShopButton();
        task.spawn(TalentCycleFX);
        UtilityAlec.preload(u2.StarLevelBorders);
        local v223 = {};

        for _, v in pairs(u2.ClassList) do
            if v.Icon then
                table.insert(v223, v.Icon);
            end;
        end;

        UtilityAlec.preload(v223);
        UtilityAlec.preload({ "rbxassetid://98958684607286", "rbxassetid://117797258748846", "rbxassetid://96749637556509", "rbxassetid://78052963050319", "rbxassetid://114038934407743", "rbxassetid://135776975028238", "rbxassetid://126911117841282", "rbxassetid://133132683075713", "rbxassetid://119356282986009", "rbxassetid://99451554500960", "rbxassetid://80107038900030" });
        task.spawn(function() -- Line: 2214
            -- upvalues: UtilityAlec (ref), u13 (ref)
            wait(6);
            UtilityAlec.preload(u13);
        end);
    end);
end;

return v1;