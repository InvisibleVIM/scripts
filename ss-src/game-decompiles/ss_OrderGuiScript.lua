-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
game:GetService("TweenService");
local CreateNewOrder = ReplicatedStorage:WaitForChild("Events"):WaitForChild("CreateNewOrder");
local FailOrder = ReplicatedStorage:WaitForChild("Events"):WaitForChild("FailOrder");
local CompleteOrder = ReplicatedStorage:WaitForChild("Events"):WaitForChild("CompleteOrder");
local TweenService = game:GetService("TweenService");
local OrderTemplate = script.Parent:WaitForChild("OrderTemplate");
local script_Parent = script.Parent;
local Slot1 = script.Parent:WaitForChild("Slot1");
local Slot1Close = script.Parent:WaitForChild("Slot1Close");
local Slot1Order = script.Parent:WaitForChild("Slot1Order");
local Slot1Taken = script.Parent:WaitForChild("Slot1Taken");
local Slot2 = script.Parent:WaitForChild("Slot2");
local Slot2Close = script.Parent:WaitForChild("Slot2Close");
local Slot2Order = script.Parent:WaitForChild("Slot2Order");
local Slot2Taken = script.Parent:WaitForChild("Slot2Taken");
local IngredientImages = script.Parent:WaitForChild("IngredientImages");

local function round(p1, p2) -- Line: 46
    local v3 = 10 ^ (p2 or 0);

    return math.floor(p1 * v3 + 0.5) / v3;
end;

CreateNewOrder.OnClientEvent:Connect(function(p4, p5, p6, p7, p8, u9, p10, p11, p12) -- Line: 51
    -- upvalues: OrderTemplate (copy), IngredientImages (copy), TweenService (copy), Slot1Taken (copy), Slot1Close (copy), Slot1 (copy), Slot1Order (copy), Slot2Close (copy), Slot2 (copy), Slot2Taken (copy), Slot2Order (copy), script_Parent (copy)
    local u13 = u9;
    local v14 = u9 - u9 / 3;
    local v15 = u9 - u9 / 3 * 2;
    local u16 = OrderTemplate:Clone();
    u16:WaitForChild("Ingredients"):WaitForChild("IngredientTemplate");
    local v17 = IngredientImages:WaitForChild(p10 == nil and "Maki" or p10):Clone();
    v17.Name = "DishImage";
    v17.Parent = u16;
    v17.Visible = true;
    u16:WaitForChild("Coins"):WaitForChild("Number").Text = "+" .. tostring(p12);

    if p4 == true then
        local v18 = IngredientImages:WaitForChild("RiceIngredient"):Clone();
        v18.Parent = u16:WaitForChild("Ingredients");
        v18.Visible = true;
    end;

    if p5 == true then
        local v19 = IngredientImages:WaitForChild("NoriIngredient"):Clone();
        v19.Parent = u16:WaitForChild("Ingredients");
        v19.Visible = true;
    end;

    if p6 == true then
        local v20 = IngredientImages:WaitForChild("Sludge"):Clone();
        v20.Parent = u16:WaitForChild("Ingredients");
        v20.Visible = true;
    end;

    if p7 ~= "None" then
        local v21 = IngredientImages:WaitForChild(p7):Clone();
        v21.Parent = u16:WaitForChild("Ingredients");
        v21.Visible = true;
    end;

    if p8 ~= "None" then
        local v22 = IngredientImages:WaitForChild(p8):Clone();
        v22.Parent = u16:WaitForChild("Ingredients");
        v22.Visible = true;
    end;

    local function updateTimeRemaining() -- Line: 110
        -- upvalues: u13 (ref), u16 (copy), u9 (copy), TweenService (ref)
        local math_floor_ret = math.floor(u13 / 60);
        local v23;

        if math_floor_ret < 10 then
            v23 = "0" .. tostring(math_floor_ret);
        else
            v23 = tostring(math_floor_ret);
        end;

        local v24 = u13 % 60;
        local v25;

        if v24 < 10 then
            v25 = "0" .. tostring(v24);
        else
            v25 = tostring(v24);
        end;

        u16:WaitForChild("Timer"):WaitForChild("TextLabel").Text = v23 .. ":" .. v25;
        local v26 = math.floor(u13 / u9 * 100 + 0.5) / 100;
        local TweenInfo_new_ret = TweenInfo.new(1, Enum.EasingStyle.Linear);
        TweenService:Create(u16:WaitForChild("Timer"):WaitForChild("TimeRemaining"), TweenInfo_new_ret, {
            Size = UDim2.new(v26, 0, u16:WaitForChild("Timer"):WaitForChild("TimeRemaining").Size.Y.Scale, 0)
        }):Play();
    end;

    updateTimeRemaining();
    local v27;

    if Slot1Taken.Value == false then
        u16.Position = Slot1Close.Position;
        v27 = TweenService:Create(u16, TweenInfo.new(2, Enum.EasingStyle.Elastic), {
            Position = Slot1.Position
        });
        Slot1Taken.Value = true;
        Slot1Order.Value = u16;
        u16:WaitForChild("SlotNumber").Value = 1;
    else
        u16.Position = Slot2Close.Position;
        v27 = TweenService:Create(u16, TweenInfo.new(2, Enum.EasingStyle.Elastic), {
            Position = Slot2.Position
        });
        Slot2Taken.Value = true;
        Slot2Order.Value = u16;
        u16:WaitForChild("SlotNumber").Value = 2;
    end;

    u16.Name = p11;
    u16.Visible = true;
    u16.Parent = script_Parent;
    script.Parent.Parent.Parent:WaitForChild("Bell"):Play();
    task.wait(0.2);
    v27:Play();

    while u13 > 0 do
        task.wait(1);
        u13 = u13 - 1;

        if not script_Parent:FindFirstChild(u16.Name) then
            break;
        end;

        updateTimeRemaining();

        if u13 <= v15 then
            u16:WaitForChild("Timer"):WaitForChild("TimeRemaining").BackgroundColor3 = Color3.new(1, 0.101961, 0.101961);
        elseif u13 <= v14 then
            u16:WaitForChild("Timer"):WaitForChild("TimeRemaining").BackgroundColor3 = Color3.new(1, 0.666667, 0);
        end;

        if u13 == 15 then
            u16:WaitForChild("Sounds"):WaitForChild("ClockTick"):Play();
        end;
    end;
end);
FailOrder.OnClientEvent:Connect(function(p28) -- Line: 202
    -- upvalues: script_Parent (copy), TweenService (copy), Slot1Close (copy), Slot1Taken (copy), Slot1Order (copy), Slot2Close (copy), Slot2Taken (copy), Slot2Order (copy)
    local v29 = script_Parent:FindFirstChild((tostring(p28)));

    if v29 then
        v29:WaitForChild("Ingredients").Visible = false;
        v29:WaitForChild("Timer").Visible = false;
        v29:WaitForChild("DishImage").Visible = false;
        v29:WaitForChild("TextLabel").Visible = false;
        v29:WaitForChild("Fail").Visible = true;
        v29:WaitForChild("Sounds"):WaitForChild("Fail"):Play();
        task.wait(3);

        if v29:WaitForChild("SlotNumber").Value == 1 then
            TweenService:Create(v29, TweenInfo.new(1, Enum.EasingStyle.Quint), {
                Position = Slot1Close.Position
            }):Play();
            Slot1Taken.Value = false;
            Slot1Order.Value = nil;
        else
            TweenService:Create(v29, TweenInfo.new(1, Enum.EasingStyle.Quint), {
                Position = Slot2Close.Position
            }):Play();
            Slot2Taken.Value = false;
            Slot2Order.Value = nil;
        end;

        task.wait(1);
        v29:Destroy();
    end;
end);
CompleteOrder.OnClientEvent:Connect(function(p30) -- Line: 243
    -- upvalues: script_Parent (copy), TweenService (copy), Slot1Close (copy), Slot1Taken (copy), Slot1Order (copy), Slot2Close (copy), Slot2Taken (copy), Slot2Order (copy)
    local v31 = script_Parent:FindFirstChild((tostring(p30)));

    if v31 then
        v31:WaitForChild("Ingredients").Visible = false;
        v31:WaitForChild("Timer").Visible = false;
        v31:WaitForChild("DishImage").Visible = false;
        v31:WaitForChild("TextLabel").Visible = false;
        v31:WaitForChild("Correct").Visible = true;
        v31:WaitForChild("Coins").Visible = true;
        v31:WaitForChild("Sounds"):WaitForChild("Correct"):Play();
        local v32;

        if v31:WaitForChild("SlotNumber").Value == 1 then
            v32 = TweenService:Create(v31, TweenInfo.new(1, Enum.EasingStyle.Quint), {
                Position = Slot1Close.Position
            });
            Slot1Taken.Value = false;
            Slot1Order.Value = nil;
        else
            v32 = TweenService:Create(v31, TweenInfo.new(1, Enum.EasingStyle.Quint), {
                Position = Slot2Close.Position
            });
            Slot2Taken.Value = false;
            Slot2Order.Value = nil;
        end;

        task.wait(3);
        v32:Play();
        task.wait(1);
        v31:Destroy();
    end;
end);
ReplicatedStorage:WaitForChild("Events"):WaitForChild("ClearOrders").OnClientEvent:Connect(function() -- Line: 286
    -- upvalues: Slot1Taken (copy), Slot1Order (copy), Slot2Taken (copy), Slot2Order (copy)
    for _, child in script.Parent:GetChildren() do
        if child:IsA("Frame") and child.Name ~= "OrderTemplate" then
            child:Destroy();
        end;
    end;

    Slot1Taken.Value = false;
    Slot1Order.Value = nil;
    Slot2Taken.Value = false;
    Slot2Order.Value = nil;
end);
script.Parent.Slot1Taken.Changed:Connect(function(p33) -- Line: 309
    -- upvalues: Slot2Taken (copy), Slot2Order (copy), Slot1Taken (copy), Slot1Order (copy), TweenService (copy), Slot1 (copy)
    if p33 == false and (Slot2Taken.Value == true and Slot2Order.Value ~= nil) then
        Slot1Taken.Value = true;
        Slot2Taken.Value = false;
        Slot1Order.Value = Slot2Order.Value;
        Slot2Order.Value = nil;
        Slot1Order.Value:WaitForChild("SlotNumber").Value = 1;
        local v34 = TweenService:Create(Slot1Order.Value, TweenInfo.new(2, Enum.EasingStyle.Elastic), {
            Position = Slot1.Position
        });
        task.wait(4);
        v34:Play();
    end;
end);