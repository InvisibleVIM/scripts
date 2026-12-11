-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local TweenService = game:GetService("TweenService");
local u2 = {};
local u3 = {};
Client.Events.AnimateGemMerge:Connect(function(p4) -- Line: 11
    AnimateGemMerge(p4);
end);

function AnimateGemMerge(u5)
    -- upvalues: u3 (copy)
    if u3[u5] then
        return;
    end;

    u3[u5] = true;
    task.delay(10, function() -- Line: 21
        -- upvalues: u3 (ref), u5 (copy)
        u3[u5] = nil;
    end);
    task.spawn(function() -- Line: 25
        -- upvalues: u5 (copy)
        for _, child in pairs(u5.PrimaryPart.DraggingAttachment:GetChildren()) do
            task.spawn(function() -- Line: 28
                -- upvalues: child (copy)
                if child:GetAttribute("EmitDelay") then
                    task.wait(child:GetAttribute("EmitDelay"));
                end;

                child:Emit(child:GetAttribute("EmitCount") or 10);
            end);
        end;
    end);
end;

function FlashHighlight(u6)
    -- upvalues: TweenService (copy)
    task.spawn(function() -- Line: 39
        -- upvalues: u6 (copy), TweenService (ref)
        local Highlight = Instance.new("Highlight");
        Highlight.FillColor = Color3.fromRGB(255, 255, 255);
        Highlight.FillTransparency = 1;
        Highlight.Adornee = u6;
        Highlight.Parent = u6;
        TweenService:Create(Highlight, TweenInfo.new(0.06), {
            FillTransparency = 0.3
        }):Play();
        task.wait(0.1);
        TweenService:Create(Highlight, TweenInfo.new(0.12), {
            FillTransparency = 1
        }):Play();
        task.wait(0.2);
        Highlight.Adornee = nil;
        Highlight:Destroy();
    end);
end;

function AttemptCombineGems(p7, u8)
    -- upvalues: LocalPlayer (copy), u2 (copy), Client (copy)
    if p7:GetAttribute("Destroyed") or u8:GetAttribute("Destroyed") then
        print("already destroyed");

        return;
    end;

    if not (p7:HasTag("GreenGemPiece") and u8:HasTag("GreenGemPiece")) then
        print("not gem piece");

        return;
    end;

    if p7:GetAttribute("NumberPieces") == nil or u8:GetAttribute("NumberPieces") == nil then
        return;
    end;

    if p7:GetAttribute("NumberPieces") >= 4 or u8:GetAttribute("NumberPieces") >= 4 then
        print("already full pieces");

        return;
    end;

    if p7:GetAttribute("Owner") ~= LocalPlayer.UserId or u8:GetAttribute("Owner") ~= nil then
        local v9 = u8;
        u8 = p7;
        p7 = v9;
    end;

    if p7:GetAttribute("NumberPieces") <= u8:GetAttribute("NumberPieces") then
        local v10 = p7;
        p7 = u8;
        u8 = v10;
    end;

    u2[u8] = true;
    u2[p7] = true;
    local v11 = p7:GetAttribute("NumberPieces") + u8:GetAttribute("NumberPieces");
    local math_clamp_ret = math.clamp(v11, 1, 4);
    local v12 = v11 - math_clamp_ret;
    p7:SetAttribute("LocalPieces", math_clamp_ret);

    if v12 == 0 then
        u8.Parent = game.ReplicatedStorage.TempStorage;
    else
        u8:SetAttribute("LocalPieces", v12);
    end;

    if math_clamp_ret == 4 then
        AnimateGemMerge(p7);
    end;

    FlashHighlight(p7);
    Client.Sound.Play("GemClink", {
        Volume = 0.4,
        VarySpeed = 0.05,
        Position = p7:GetPivot().Position
    });
    local v13 = Client.Events.RequestMergeGems:InvokeServer(p7, u8);

    if not (v13 and v13.Success) then
        p7:SetAttribute("LocalPieces", nil);
        u8:SetAttribute("LocalPieces", nil);
        task.delay(1, function() -- Line: 116
            -- upvalues: u8 (ref)
            u8.Parent = workspace.Items;
        end);
    end;

    u2[u8] = nil;
    u2[p7] = nil;
end;

function LoadTouchZone(u14)
    -- upvalues: u2 (copy)
    u14:WaitForChild("TouchZone").Touched:Connect(function(p15) -- Line: 127
        -- upvalues: u14 (copy), u2 (ref)
        if not p15.Parent then
            return;
        end;

        if u14:HasTag("IceBlock") then
            return;
        end;

        local v16 = p15.Parent.Name == "Gem of the Forest Fragment" and p15.Parent or p15.Parent.Parent;

        if v16.Name ~= "Gem of the Forest Fragment" then
            return;
        end;

        if v16 == u14 then
            return;
        end;

        if u2[v16] or u2[u14] then
            return;
        end;

        print("two gems collide");
        AttemptCombineGems(v16, u14);
    end);
end;

function LoadGemPieces(u17: userdata)
    local function update() -- Line: 153
        -- upvalues: u17 (copy)
        local v18 = u17:GetAttribute("LocalPieces") or u17:GetAttribute("NumberPieces") or 1;

        for i = 1, 4 do
            local v19 = i;

            for _, child in pairs(u17["Quarter" .. i]:GetChildren()) do
                if child:IsA("BasePart") then
                    if v19 <= v18 then
                        if child.Name == "MetalPiece" then
                            child.Transparency = 0;
                            child.Material = Enum.Material.Metal;
                        elseif child.Name == "GlassPiece" then
                            child.Transparency = 0;
                            child.Material = Enum.Material.Glass;
                        elseif child.Name == "Main" then
                            child.Transparency = 0.2;
                            child.Material = Enum.Material.Glass;
                        end;
                    else
                        child.Transparency = 1;
                        child.Material = Enum.Material.SmoothPlastic;
                    end;
                end;
            end;
        end;
    end;

    update();
    u17:GetAttributeChangedSignal("NumberPieces"):Connect(update);
    u17:GetAttributeChangedSignal("LocalPieces"):Connect(update);
end;

function GemPieceAdded(p20)
    LoadTouchZone(p20);
    LoadGemPieces(p20);
end;

function v1.Init() -- Line: 189
    -- upvalues: Client (copy)
    Client.Utility.ForAllTagged("GreenGemPiece", GemPieceAdded);
end;

return v1;