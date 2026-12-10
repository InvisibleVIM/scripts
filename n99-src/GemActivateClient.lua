-- Decompiled with Potassium's decompiler.

local v1 = {};
local Client = require(game.Players.LocalPlayer.PlayerScripts.Client);
local u2 = nil;
local u3 = 0;
local u4 = nil;
local u9 = {
    ["Weather Machine"] = function(p5) -- Line: 14
        -- upvalues: Client (copy)
        if os.time() - Client.WeatherMachineClient.LastScan < Client.WeatherMachineClient.TimeBetweenScans then
            return;
        end;

        local v6 = Client.Events.RequestClearWeather:InvokeServer(p5);

        if v6 and v6.Success then
            Client.WeatherMachineClient.LastScan = os.time();
            Client.WeatherMachineClient.onScanSuccess(p5);
        end;
    end,

    ["Respawn Capsule"] = function(p7) -- Line: 28
        -- upvalues: Client (copy)
        Client.Events.RequestRechargeRespawnBeacon:FireServer(p7);
        Client.RespawnBeaconClient.PlayGemAddedParticles(p7);
    end,

    ["Temporal Accelerometer"] = function(p8) -- Line: 33
        -- upvalues: Client (copy)
        Client.Events.RequestActivateNightSkipMachine:FireServer(p8);
    end
};
local u10 = true;

function DoErrorMessage(u11, p12)
    -- upvalues: u10 (ref), Client (copy)
    if u10 then
        Client.PopUpUI.AddPopUp(p12, "warning");
        u10 = false;
        task.spawn(function() -- Line: 46
            -- upvalues: u11 (copy)
            for i = 1, 3 do
                u11.TextColor3 = Color3.fromRGB(255, 0, 0);
                wait(0.3);
                u11.TextColor3 = Color3.fromRGB(255, 255, 255);
                wait(0.3);
                local _ = i;
            end;

            u11.TextColor3 = Color3.fromRGB(255, 0, 0);
        end);
        task.spawn(function() -- Line: 56
            -- upvalues: u11 (copy), u10 (ref)
            wait(2.1);
            u11.TextColor3 = Color3.fromRGB(255, 255, 255);
            u10 = true;
        end);
    end;
end;

function AttemptPurchase(p13, p14)
    -- upvalues: u9 (copy), u2 (ref)
    local Attribute = workspace.Map.Campground:GetAttribute("TotalGems");

    if p14 > Attribute then
        DoErrorMessage(u2.Amount.GemAmount, "not enough gems");

        return;
    end;

    workspace.Map.Campground:SetAttribute("TotalGems", Attribute - p14);
    u9[p13.Name](p13);
    CloseWindow();
end;

function CloseWindow()
    -- upvalues: u2 (ref), u4 (ref)
    u2.Visible = false;

    if u4 then
        u4:Disconnect();
    end;
end;

function v1.OpenMenu(u15, p16) -- Line: 84
    -- upvalues: u2 (ref), u4 (ref), Client (copy)
    u2.Visible = true;
    local u17 = u15:GetAttribute("GemPrice") or u15:GetAttribute("RechargeCost") or (u15:GetAttribute("UseCost") or (p16 or 1));
    u2.Amount.Frame.BuyButton.PriceLabel.Text = u17 == 1 and "( " .. u17 .. " gem )" or "( " .. u17 .. " gems )";

    if u4 then
        u4:Disconnect();
    end;

    u4 = u2.Amount.Frame.BuyButton.MouseButton1Down:Connect(function() -- Line: 91
        -- upvalues: Client (ref), u15 (copy), u17 (copy)
        Client.Sound.Play("KeyPress", {
            Duplicate = true
        });
        AttemptPurchase(u15, u17);
    end);
end;

Client.Events.DeclineGem:Connect(function(p18) -- Line: 97
    workspace.Map.Campground:SetAttribute("TotalGems", p18);
end);

function v1.Init() -- Line: 101
    -- upvalues: u2 (ref), Client (copy), u3 (ref)
    task.spawn(function() -- Line: 102
        -- upvalues: u2 (ref), Client (ref), u3 (ref)
        u2 = Client.Interface.GemActivateMenu;
        workspace.Map.Campground:GetAttributeChangedSignal("TotalGems"):Connect(function() -- Line: 104
            -- upvalues: u2 (ref)
            u2.Amount.GemAmount.Text = workspace.Map.Campground:GetAttribute("TotalGems");
        end);
        u3 = workspace.Map.Campground:GetAttribute("TotalGems") or 0;
        u2.Amount.GemAmount.Text = u3;
        u2.CloseButton.MouseButton1Down:Connect(function() -- Line: 109
            -- upvalues: Client (ref)
            Client.Sound.Play("CloseButton", {
                Duplicate = true
            });
            CloseWindow();
        end);
    end);
end;

return v1;