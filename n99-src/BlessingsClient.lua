-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local Mouse = LocalPlayer:GetMouse();
local RunService = game:GetService("RunService");
local ContextActionService = game:GetService("ContextActionService");
local UserInputService = game:GetService("UserInputService");
local TweenService = game:GetService("TweenService");
local BlessingStatueHighlight = workspace.Highlights.BlessingStatueHighlight;
local BlessingFrame = Client.Interface.BlessingFrame;
local u2 = nil;
local u3 = nil;
local u4 = 0;
local u5 = { "I", "II", "III", "IV", "V", "VI", "VII" };

function CheckStatueUnderMouse(p6)
    -- upvalues: Mouse (copy)
    if p6 == nil then
        p6 = Mouse.UnitRay;
    end;

    local v7 = workspace:Raycast(p6.Origin, p6.Direction * 100);

    if not v7 then
        return;
    end;

    local Instance2 = v7.Instance;
    local v8 = Instance2.Parent:GetAttribute("BlessingStatue") and Instance2.Parent or Instance2.Parent.Parent;

    if v8 and v8:GetAttribute("BlessingStatue") then
        if v8.Parent.Parent:GetAttribute("BlessingSelected") then
            return nil;
        end;

        return v8;
    end;
end;

function SelectStatue(p9: userdata)
    -- upvalues: u3 (ref), Client (copy)
    u3 = p9;
    Client.Sound.Play("BlessingSelectHead");
end;

UserInputService.TouchTapInWorld:Connect(function(p10, p11) -- Line: 52
    -- upvalues: u2 (ref)
    if p11 then
        return;
    end;

    if not u2 then
        return;
    end;

    local v12 = workspace.CurrentCamera:ViewportPointToRay(p10.X, p10.Y);
    local v13 = CheckStatueUnderMouse(v12);

    if v13 then
        SelectStatue(v13);
    end;
end);
ContextActionService:BindActionAtPriority("ClickBlessingStatue", function(p14, p15) -- Line: 68
    -- upvalues: u2 (ref)
    if not u2 then
        return Enum.ContextActionResult.Pass;
    end;

    if p15 ~= Enum.UserInputState.Begin then
        return Enum.ContextActionResult.Pass;
    end;

    local v16 = CheckStatueUnderMouse();

    if v16 then
        SelectStatue(v16);
    end;

    return Enum.ContextActionResult.Sink;
end, false, Enum.ContextActionPriority.High.Value + 15, Enum.UserInputType.MouseButton1);
local u17 = {};
local u18 = {};

function FlashStatues(u19)
    -- upvalues: u17 (copy), u18 (copy), u2 (ref), u3 (ref), TweenService (copy)
    if u17[u19] then
        return;
    end;

    u17[u19] = true;

    if not u18[u19] then
        local Highlight = Instance.new("Highlight");
        Highlight.FillTransparency = 1;
        Highlight.FillColor = Color3.fromRGB(255, 255, 255);
        Highlight.OutlineTransparency = 0.3;
        Highlight.Parent = u19;
        u18[u19] = Highlight;
    end;

    task.spawn(function() -- Line: 102
        -- upvalues: u18 (ref), u19 (copy), u2 (ref), u3 (ref), TweenService (ref), u17 (ref)
        local function checkStillViewing() -- Line: 103
            -- upvalues: u18 (ref), u19 (ref), u2 (ref), u3 (ref)
            return u18[u19] and (u2 and (u2 == u19 and not (u3 or u19:GetAttribute("BlessingSelected")))) and true or false;
        end;

        while u18[u19] and (u2 and (u2 == u19 and not (u3 or u19:GetAttribute("BlessingSelected")))) and true or false do
            TweenService:Create(u18[u19], TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                FillTransparency = 0.79
            }):Play();
            wait(0.85);

            if not (u18[u19] and (u2 and (u2 == u19 and not (u3 or u19:GetAttribute("BlessingSelected"))))) then
                break;
            end;

            TweenService:Create(u18[u19], TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                FillTransparency = 1
            }):Play();
            wait(0.85);
        end;

        u17[u19] = false;

        if u18[u19] then
            u18[u19].Adornee = nil;
            u18[u19]:Destroy();
            u18[u19] = nil;
        end;
    end);
end;

local u20 = {};
local u21 = {};

function CompressButton(p22, u23)
    -- upvalues: u21 (copy), u20 (copy), TweenService (copy)
    if not p22 then
        return;
    end;

    local Button = p22.Parent:FindFirstChild("Button");

    if not Button or Button:GetAttribute("Activated") then
        return;
    end;

    if u23 then
        Button:SetAttribute("Activated", true);
    end;

    if Button and Button:FindFirstChild("Mover") then
        if not u21[Button] then
            u21[Button] = 0;
        end;

        local v24 = u21;
        v24[Button] = v24[Button] + 1;
        local u25 = u21[Button];
        local Mover = Button.Mover;

        if not u20[Button] then
            u20[Button] = {};
            u20[Button][1] = Mover.Main:GetPivot();
            u20[Button][2] = Mover.Inner:GetPivot();
        end;

        TweenService:Create(Mover.Main, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
            Position = u20[Button][1] * CFrame.new(0, -1, 0).Position
        }):Play();
        TweenService:Create(Mover.Inner, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
            Position = (u20[Button][2] * CFrame.new(0, -1, 0)).Position
        }):Play();
        task.spawn(function() -- Line: 158
            -- upvalues: u25 (copy), u21 (ref), Button (copy), u23 (copy), TweenService (ref), Mover (copy), u20 (ref)
            wait(0.4);

            if u25 == u21[Button] and not u23 then
                TweenService:Create(Mover.Main, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                    Position = u20[Button][1].Position
                }):Play();
                TweenService:Create(Mover.Inner, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                    Position = u20[Button][2].Position
                }):Play();
            end;
        end);
    end;
end;

Client.Events.BlessingCompressButton:Connect(function(p26, p27) -- Line: 168
    -- upvalues: LocalPlayer (copy)
    if p26 == LocalPlayer then
        return;
    end;

    CompressButton(p27);
end);
UserInputService.InputChanged:Connect(function(p28: userdata, p29: boolean) -- Line: 175
    -- upvalues: u4 (ref)
    if p28.KeyCode == Enum.KeyCode.Thumbstick1 then
        u4 = p28.Position.X;
    end;
end);

function v1.ViewStatues(u30: userdata) -- Line: 181
    -- upvalues: u2 (ref), Client (copy), LocalPlayer (copy), BlessingFrame (copy), u4 (ref), u3 (ref), RunService (copy), Mouse (copy)
    if u2 then
        return;
    end;

    if not u30.Parent:GetAttribute("Unlocked") then
        print("cave area not unlocked");

        return;
    end;

    CompressButton(u30);
    Client.Sound.Play("StoneButton", {
        Volume = 0.5,
        Replicate = true,
        ReplicationProperties = {
            Volume = 0.4,
            Instance = LocalPlayer.Character.Head
        }
    });
    Client.Events.BlessingCompressButton:FireServer(u30);
    BlessingFrame.CloseButton.Visible = true;
    BlessingFrame.SelectFrame.Visible = false;
    BlessingFrame.Visible = true;

    if u30:FindFirstChild("BlessingInteract") then
        u30.BlessingInteract.PrimaryPart.ProximityAttachment.ProximityInteraction.Enabled = false;
    end;

    local u31 = true;
    local CFrame2 = u30.CameraCF.CFrame;
    local CFrame3 = workspace.CurrentCamera.CFrame;
    u4 = 0;
    local v32 = u30:GetAttributeChangedSignal("BlessingSelected"):Connect(function() -- Line: 216
        -- upvalues: u30 (copy), u31 (ref)
        if u30:GetAttribute("BlessingSelected") then
            HideInterface();
            task.delay(3, function() -- Line: 219
                -- upvalues: u31 (ref)
                u31 = false;
            end);
        end;
    end);
    u3 = nil;
    local v33 = nil;
    local v34 = nil;
    u2 = u30;
    workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable;
    local u35 = 0;
    local u36 = 70;
    Client.TweenModule.new(function(p37) -- Line: 237
        -- upvalues: u35 (ref)
        u35 = p37;
    end, 4, "Expo"):Play();
    task.delay(0, function() -- Line: 242
        -- upvalues: Client (ref), u36 (ref)
        Client.TweenModule.new(function(p38) -- Line: 243
            -- upvalues: u36 (ref)
            u36 = 70 - 30 * p38;
        end, 2.5, "Quad", "InOut"):Play();
    end);
    local v39 = 0;
    local v40 = 0;

    while LocalPlayer.Character and (u31 and u2) do
        local v41 = RunService.RenderStepped:Wait();

        if u30:GetAttribute("BlessingSelected") == nil then
            if u4 < -0.8 and v34 ~= "Left" then
                v34 = "Left";
                local v42 = u2.Statue1:FindFirstChildOfClass("Model");

                if u3 ~= v42 then
                    u3 = v42;
                    Client.Sound.Play("BlessingSelectHead");
                end;
            elseif u4 > 0.8 and v34 ~= "Right" then
                v34 = "Right";
                local v43 = u2.Statue2:FindFirstChildOfClass("Model");

                if u3 ~= v43 then
                    u3 = v43;
                    Client.Sound.Play("BlessingSelectHead");
                end;
            end;
        end;

        local v44 = CFrame3:Lerp(CFrame2, u35);
        local v45 = (Mouse.X / workspace.CurrentCamera.ViewportSize.X - 0.5) * 2 * 5;
        local v46 = (Mouse.Y / workspace.CurrentCamera.ViewportSize.Y - 0.5) * 2 * 5;

        if u3 then
            if u3.Parent.Name == "Statue1" then
                v46 = 0;
                v45 = -8;
            else
                v46 = 0;
                v45 = 8;
            end;
        end;

        if not u3 then
            FlashStatues(u30);
            v33 = nil;
        end;

        if v33 ~= u3 then
            v33 = u3;

            if v33 then
                ShowInterfaceForStatue(v33);
            else
                HideInterface();
            end;
        end;

        v39 = v39 + (v45 - v39) * 0.9 * v41;
        v40 = v40 + (v46 - v40) * 0.9 * v41;
        local v47 = v44 * CFrame.Angles(math.rad(-v40), math.rad(-v39), 0);
        workspace.CurrentCamera.CFrame = v47;
        workspace.CurrentCamera.FieldOfView = u36;
    end;

    if v32 then
        v32:Disconnect();
    end;

    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom;
    workspace.CurrentCamera.FieldOfView = 70;
    task.delay(1, function() -- Line: 322
        -- upvalues: u30 (copy)
        if u30:FindFirstChild("BlessingInteract") then
            u30.BlessingInteract.PrimaryPart.ProximityAttachment.ProximityInteraction.Enabled = true;
        end;
    end);
    u2 = nil;
    HideInterface();
end;

function ExitView()
    -- upvalues: u2 (ref)
    HideInterface();
    u2 = nil;
end;

ContextActionService:BindActionAtPriority("CloseBlessingSelect", function(p48, p49, p50) -- Line: 336
    -- upvalues: u2 (ref)
    if not u2 then
        return Enum.ContextActionResult.Pass;
    end;

    ExitView();

    return Enum.ContextActionResult.Sink;
end, false, Enum.ContextActionPriority.High.Value + 5, Enum.KeyCode.ButtonB);
ContextActionService:BindActionAtPriority("SelectBlessingSelect", function(p51, p52, p53) -- Line: 345
    -- upvalues: u2 (ref), u3 (ref), Client (copy)
    if not (u2 and u3) then
        return Enum.ContextActionResult.Pass;
    end;

    Client.Events.RequestSelectBlessing:FireServer(u3);
    task.delay(6, function() -- Line: 349
        ExitView();
    end);
    BlessingSelectedParticles(u3);
    HideInterface();

    return Enum.ContextActionResult.Sink;
end, false, Enum.ContextActionPriority.High.Value + 5, Enum.KeyCode.ButtonA);
BlessingFrame.CloseButton.MouseButton1Click:Connect(function() -- Line: 361
    ExitView();
end);
BlessingFrame.SelectFrame.CloseButton.MouseButton1Click:Connect(function() -- Line: 365
    -- upvalues: u3 (ref), BlessingFrame (copy), BlessingStatueHighlight (copy)
    u3 = nil;
    BlessingFrame.CloseButton.Visible = true;
    BlessingFrame.SelectFrame.Visible = false;
    BlessingFrame.Visible = true;
    BlessingStatueHighlight.Adornee = nil;
    BlessingStatueHighlight.Enabled = false;
end);

function AnimateOtherStatue()
    -- upvalues: u3 (ref), TweenService (copy)
    if not (u3 and (u3.Parent and u3.Parent.Parent)) then
        return;
    end;

    local Parent = u3.Parent;
    local Parent2 = u3.Parent.Parent;
    local Statue1 = Parent2:FindFirstChild("Statue1");
    local Statue2 = Parent2:FindFirstChild("Statue2");

    if Parent.Name ~= Statue1.Name then
        Statue2 = Statue1;
    end;

    for _, descendant in pairs(Statue2:GetDescendants()) do
        if descendant:isA("BasePart") then
            TweenService:Create(descendant, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                Color = Color3.fromRGB(0, 0, 0)
            }):Play();
        end;
    end;
end;

BlessingFrame.SelectFrame.SelectButton.MouseButton1Click:Connect(function() -- Line: 395
    -- upvalues: u3 (ref), Client (copy)
    if not u3 then
        ExitView();

        return;
    end;

    Client.Events.RequestSelectBlessing:FireServer(u3);
    task.delay(6, function() -- Line: 399
        ExitView();
    end);
    BlessingSelectedParticles(u3);
    HideInterface();
end);

function ActivateParticles(p54)
    for _, descendant in pairs(p54:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") and string.sub(descendant.Name, 1, 4) == "Acti" then
            descendant:Emit(descendant:GetAttribute("EmitCount") or 1);
        end;
    end;
end;

function BlessingSelectedParticles(u55: userdata)
    -- upvalues: Client (copy), TweenService (copy)
    if u55:GetAttribute("ParticlesDone") then
        return;
    end;

    u55:SetAttribute("ParticlesDone", true);
    AnimateOtherStatue();

    if u55 and u55.Parent:FindFirstChild("Main") then
        u55.Parent.Main.OnSelected:Play();
    end;

    task.spawn(function() -- Line: 431
        -- upvalues: Client (ref), u55 (copy)
        wait(5);
        Client.CamShake.ShakeOnce(3, 20, 2, 4);
        Client.Utility.SpawnParticles("RocksRaining", CFrame.new(u55:GetPivot().Position) * CFrame.new(0, 4, 0), {
            Duration = 4
        });
        wait(0.5);
        wait(1);
        Client.Sound.Play("BlessingSelected");
    end);

    if u55 then
        ActivateParticles(u55);
        CompressButton(u55.Parent.Parent, true);
    end;

    TweenService:Create(u55.Statue.Eyes, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
        Color = Color3.fromRGB(47, 255, 0)
    }):Play();
end;

Client.Events.BlessingSelectedParticles:Connect(function(p56: userdata) -- Line: 448
    BlessingSelectedParticles(p56);
end);

function ShowInterfaceForStatue(p57: userdata)
    -- upvalues: BlessingStatueHighlight (copy), TweenService (copy), u3 (ref), BlessingFrame (copy), u5 (copy)
    BlessingStatueHighlight.FillTransparency = 1;
    TweenService:Create(BlessingStatueHighlight, TweenInfo.new(0.5), {
        FillTransparency = 0.7
    }):Play();
    local _ = p57.Parent.Name == "Statue1";
    local v58 = "Blessing" .. u3.Name;
    local _ = workspace:GetAttribute(v58) or 1;
    BlessingFrame.SelectFrame.TitleLabel.Text = `Blessing of the {u3.Name} {workspace:GetAttribute(v58) and u5[workspace:GetAttribute(v58) + 1] or u5[1]}`;
    BlessingFrame.SelectFrame.InfoLabel.Text = p57:GetAttribute("Description");
    BlessingFrame.CloseButton.Visible = false;
    BlessingFrame.SelectFrame.Visible = true;
    BlessingStatueHighlight.Adornee = p57;
    BlessingStatueHighlight.Enabled = true;
end;

function HideInterface()
    -- upvalues: BlessingStatueHighlight (copy), BlessingFrame (copy)
    BlessingStatueHighlight.Adornee = nil;
    BlessingStatueHighlight.Enabled = false;
    BlessingFrame.Visible = false;
    BlessingFrame.SelectFrame.TitleLabel.Text = " ";
    BlessingFrame.SelectFrame.InfoLabel.Text = " ";
end;

return v1;