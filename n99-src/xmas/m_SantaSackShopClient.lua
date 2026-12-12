Players.VeiledVIM.PlayerScripts.Client.ChristmasModules.SantaSackShopClient
-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
game:GetService("StarterPlayer");
local TweenService = game:GetService("TweenService");
game:GetService("CollectionService");
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local v1 = {};
local SantaSack = Client.Interface.SantaSack;
local u2 = {
    ["Ice Skates"] = "IceSkates",
    ["Light Bundle"] = "LightBundle"
};
local UDim2_fromScale_ret = UDim2.fromScale(0, 0.10344827586206896);
local u3 = {};

function v1.OpenShop() -- Line: 22
    -- upvalues: SantaSack (copy), Client (copy)
    ShowInfo(nil);
    SantaSack.Visible = true;
    Client.Sound.Play("ChristmasHit2");
end;

local function BobWithPress(u4) -- Line: 28
    -- upvalues: UDim2_fromScale_ret (copy)
    local u5 = {};

    for _, child in ipairs(u4:GetChildren()) do
        if child:IsA("GuiObject") then
            u5[child] = child.Position;
        end;
    end;

    u4:GetPropertyChangedSignal("GuiState"):Connect(function() -- Line: 35
        -- upvalues: u4 (copy), u5 (copy), UDim2_fromScale_ret (ref)
        local v6 = u4.GuiState == Enum.GuiState.Press;

        for i, v in pairs(u5) do
            local v7;

            if v6 then
                v7 = v + UDim2_fromScale_ret or v;
            else
                v7 = v;
            end;

            i.Position = v7;
        end;
    end);
end;

local function FlickerImage(p8) -- Line: 43
    -- upvalues: u3 (copy)
    local ImageLabel = p8:FindFirstChild("ImageLabel");

    if not ImageLabel then
        return;
    end;

    local u9 = (u3[ImageLabel] or 0) + 1;
    u3[ImageLabel] = u9;
    ImageLabel.Visible = false;
    task.delay(0.1, function() -- Line: 51
        -- upvalues: u3 (ref), ImageLabel (copy), u9 (copy)
        if u3[ImageLabel] == u9 then
            ImageLabel.Visible = true;
        end;
    end);
end;

function ShowInfo(p10)
    -- upvalues: SantaSack (copy)
    SantaSack.InfoPage.Visible = p10 ~= nil;
    SantaSack.ButtonHolder.Visible = p10 == nil;

    if p10 then
        SantaSack.InfoPage.Picture.Image = p10:GetAttribute("InfoImage") or "";
        SantaSack.InfoPage.Description.Text = p10:GetAttribute("InfoText") or "";
    end;
end;

function BuyItem(p11)
    -- upvalues: LocalPlayer (copy), Client (copy), FlickerImage (copy), TweenService (copy)
    local v12 = LocalPlayer:GetAttribute("Coins") or 0;
    local Name = p11.Name;

    if not p11:FindFirstChild("BuyButton") then
        return;
    end;

    if Name == "Ice Skates" and LocalPlayer:GetAttribute("IceSkates") then
        Client.PopUpUI.AddPopUp("you already have ice skates equipped", "warning");

        return;
    end;

    if Name == "Snowblower" and LocalPlayer.Inventory:FindFirstChild("Snowblower") then
        Client.PopUpUI.AddPopUp("you already have a snowblower", "warning");

        return;
    end;

    local v13 = tonumber(p11.BuyButton.PriceLabel.Text);

    if v12 < v13 then
        Client.PopUpUI.AddPopUp("not enough coins", "warning");

        return;
    end;

    Client.Events.RequestBuySantaSack:FireServer(Name);
    Client.Sound.Play("ChristmasHit1", {
        Duplicate = true
    });
    Client.PopUpUI.AddPopUp("purchased " .. p11.Name);
    FlickerImage(p11);
    p11.BuyButton.ImageColor3 = Color3.fromRGB(255, 255, 255);

    if v12 - v13 < v13 then
        TweenService:Create(p11.BuyButton, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
            ImageColor3 = Color3.fromRGB(145, 145, 145)
        }):Play();

        return;
    end;

    TweenService:Create(p11.BuyButton, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
        ImageColor3 = Color3.fromRGB(255, 191, 0)
    }):Play();
end;

function InitializeButtons()
    -- upvalues: SantaSack (copy), Client (copy), BobWithPress (copy), LocalPlayer (copy)
    SantaSack.CloseButton.Activated:Connect(function() -- Line: 99
        -- upvalues: SantaSack (ref), Client (ref)
        SantaSack.Visible = false;
        Client.Sound.Play("CloseButton");
    end);
    SantaSack.InfoPage.BackButton.Activated:Connect(function() -- Line: 103
        -- upvalues: Client (ref)
        Client.Sound.Play("CloseButton");
        ShowInfo(nil);
    end);
    BobWithPress(SantaSack.InfoPage.BackButton);

    for _, child in pairs(SantaSack.ButtonHolder:GetChildren()) do
        if child:IsA("ImageButton") then
            if LocalPlayer:GetAttribute("Class") == "Santa\'s Helper" then
                local _ = (LocalPlayer:GetAttribute("ClassLevel") or 1) >= 2;
            end;

            child.BuyButton.Activated:Connect(function() -- Line: 116
                -- upvalues: child (copy)
                BuyItem(child);
            end);
            BobWithPress(child.BuyButton);
            child.QuestionMarkButton.Activated:Connect(function() -- Line: 120
                -- upvalues: Client (ref), child (copy)
                Client.Sound.Play("KeyPress");
                ShowInfo(child);
            end);
        end;
    end;
end;

function UpdateBuyButtons()
    -- upvalues: LocalPlayer (copy), SantaSack (copy), ReplicatedStorage (copy), u2 (copy)
    local v14 = LocalPlayer:GetAttribute("Coins") or 0;

    for _, child in pairs(SantaSack.ButtonHolder:GetChildren()) do
        if child:IsA("ImageButton") then
            local Name = child.Name;
            local Attribute = ReplicatedStorage.Shops.SantaSack:GetAttribute(u2[Name] or Name);

            if LocalPlayer:GetAttribute("Class") == "Santa\'s Helper" and (LocalPlayer:GetAttribute("ClassLevel") or 1) >= 2 then
                local v15 = u2[Name] or Name;
                Attribute = ReplicatedStorage.Shops.SantaSack:GetAttribute(v15 .. "Sale");
                ReplicatedStorage.Shops.SantaSack:SetAttribute(v15, Attribute);
            end;

            if LocalPlayer:GetAttribute("Class") == "Reindeer Wrangler" and (LocalPlayer:GetAttribute("ClassLevel") or 1) >= 2 then
                local v16 = u2[Name] or Name;
                Attribute = ReplicatedStorage.Shops.SantaSack:GetAttribute(v16 .. "Sale");
                ReplicatedStorage.Shops.SantaSack:SetAttribute(v16, Attribute);
            end;

            local v17 = Attribute or 20;
            child.BuyButton.PriceLabel.Text = v17;

            if v17 < v14 then
                child.BuyButton.ImageColor3 = Color3.fromRGB(255, 191, 0);
            else
                child.BuyButton.ImageColor3 = Color3.fromRGB(145, 145, 145);
            end;
        end;
    end;
end;

function v1.Init() -- Line: 159
    -- upvalues: SantaSack (copy), LocalPlayer (copy)
    InitializeButtons();

    local function setCoins(p18) -- Line: 162
        -- upvalues: SantaSack (ref)
        SantaSack.Frame.CoinAmount.PriceLabel.Text = p18 or 0;
        UpdateBuyButtons();
    end;

    local v19 = LocalPlayer:GetAttribute("Coins") or 0;
    SantaSack.Frame.CoinAmount.PriceLabel.Text = v19 or 0;
    UpdateBuyButtons();
    LocalPlayer:GetAttributeChangedSignal("Coins"):Connect(function() -- Line: 170
        -- upvalues: LocalPlayer (ref), SantaSack (ref)
        local v20 = LocalPlayer:GetAttribute("Coins") or 0;
        SantaSack.Frame.CoinAmount.PriceLabel.Text = v20 or 0;
        UpdateBuyButtons();
    end);
end;

return v1;