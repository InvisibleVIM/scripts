-- Decompiled with Potassium's decompiler.

local TweenService = game:GetService("TweenService");
local Util = require(game.ReplicatedStorage.Util);
local script_Observation = require(script.Observation);
local script_ScreenEffects = require(script.ScreenEffects);
local u1 = {};
u1.__index = u1;
local _ = workspace:GetAttribute("MAP") == "Dungeons";
local u2 = {};
local u3 = nil;

local function destroyTarget(p4, p5) -- Line: 17
    -- upvalues: u2 (ref)
    local v6 = u2[p4];

    if v6 and (not p5 or v6 == p5) then
        v6:destroy();
        u2[p4] = nil;
    end;
end;

game:GetService("CollectionService"):GetInstanceAddedSignal("Ally" .. game.Players.LocalPlayer.Name):Connect(function(p7) -- Line: 27
    -- upvalues: u2 (ref)
    if p7.Character and u2[p7.Character] then
        u2[p7.Character].highlighter.color = Color3.new(0, 1);
    end;
end);
game:GetService("CollectionService"):GetInstanceRemovedSignal("Ally" .. game.Players.LocalPlayer.Name):Connect(function(p8) -- Line: 35
    -- upvalues: u2 (ref)
    if p8.Character and u2[p8.Character] then
        u2[p8.Character].highlighter.color = Color3.new(1, 1, 1);
    end;
end);
game:GetService("CollectionService"):GetInstanceAddedSignal("PvP" .. game.Players.LocalPlayer.Name):Connect(function(p9) -- Line: 43
    -- upvalues: u2 (ref)
    if p9.Character and u2[p9.Character] then
        u2[p9.Character].highlighter.color = Color3.new(1, 0, 0);
    end;
end);
game:GetService("CollectionService"):GetInstanceRemovedSignal("PvP" .. game.Players.LocalPlayer.Name):Connect(function(p10) -- Line: 51
    -- upvalues: u2 (ref)
    if p10.Character and u2[p10.Character] then
        u2[p10.Character].highlighter.color = Color3.new(1, 1, 1);
    end;
end);

function u1.getRoot(p11) -- Line: 57
    local player = p11.player;
    local v12 = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart");

    return v12;
end;

function u1.getCharacters(p13) -- Line: 62
    -- upvalues: u2 (ref)
    local v14 = {};

    for _, v in next, workspace.Enemies:GetChildren() do
        if not u2[v] and (v:FindFirstChildOfClass("Humanoid") and (v:FindFirstChild("HumanoidRootPart") and not (v.Name:find("Ghost ") or (v.Name:find("Longma ") or v.Name:find("Prop"))))) then
            table.insert(v14, {
                Model = v
            });
        end;
    end;

    for _, v in next, workspace.Characters:GetChildren() do
        if not u2[v] and (v:FindFirstChildOfClass("Humanoid") and v:FindFirstChild("HumanoidRootPart")) then
            table.insert(v14, {
                Model = v
            });
        end;
    end;

    for _, v in next, workspace._WorldOrigin.EnemySpawns:GetChildren() do
        if not u2[v] then
            table.insert(v14, {
                Model = v
            });
        end;
    end;

    for i, _ in next, u2 do
        table.insert(v14, {
            Model = i
        });
    end;

    return v14;
end;

function u1.refresh(p15) -- Line: 89
    if not (p15.active or p15.liteActive) then
        return;
    end;

    for _, v in next, p15:getCharacters() do
        p15:observe(v.Model);
    end;
end;

function u1.clear(p16) -- Line: 96
    -- upvalues: u2 (ref)
    for _, v in next, u2 do
        v:destroy();
    end;

    u2 = {};
end;

function u1.activate(p17) -- Line: 103
    -- upvalues: script_ScreenEffects (copy), Util (copy), TweenService (copy)
    if not p17.active then
        return;
    end;

    p17:refresh();
    script_ScreenEffects.setActive(true, game:GetService("CollectionService"):HasTag(p17.player.Character, "KenUpgrade"));
    Util.Sound:Play("Ken", p17:getRoot());
    local Main = p17.player.PlayerGui:FindFirstChild("Main");

    if Main then
        local v18 = math.max(Main.AbsoluteSize.X, Main.AbsoluteSize.Y) * 2;
        local ImageLabel = Instance.new("ImageLabel");
        Util.Debris:AddItem(ImageLabel, 2);
        ImageLabel.Image = "rbxassetid://989615068";
        ImageLabel.AnchorPoint = Vector2.new(0.5, 0.5);
        ImageLabel.Size = UDim2.new(0, 0, 0, 0);
        ImageLabel.Position = UDim2.new(0.5, 0, 0.5, 0);
        ImageLabel.ImageTransparency = 0.7;
        ImageLabel.BackgroundTransparency = 1;
        ImageLabel.ZIndex = -100;
        ImageLabel.Active = false;
        ImageLabel.Parent = Main;
        local u19 = TweenService:Create(ImageLabel, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {
            ImageTransparency = 1,
            Size = UDim2.new(0, v18, 0, v18)
        });
        u19.Completed:Connect(function() -- Line: 127
            -- upvalues: u19 (copy)
            u19:Destroy();
        end);
        u19:Play();
    end;
end;

function u1.deactivate(p20, p21) -- Line: 132
    -- upvalues: script_ScreenEffects (copy), Util (copy), TweenService (copy)
    script_ScreenEffects.setActive(false, false, not p21);

    if not p20.active then
        p20:clear();
    end;

    local v22 = p21 and p20.player.PlayerGui:FindFirstChild("Main");

    if v22 then
        local v23 = math.max(v22.AbsoluteSize.X, v22.AbsoluteSize.Y) * 2;
        local ImageLabel = Instance.new("ImageLabel");
        Util.Debris:AddItem(ImageLabel, 2);
        ImageLabel.Image = "rbxassetid://989615068";
        ImageLabel.AnchorPoint = Vector2.new(0.5, 0.5);
        ImageLabel.Size = UDim2.new(0, v23, 0, v23);
        ImageLabel.Position = UDim2.new(0.5, 0, 0.5, 0);
        ImageLabel.ImageTransparency = 0.7;
        ImageLabel.BackgroundTransparency = 1;
        ImageLabel.ZIndex = -100;
        ImageLabel.Active = false;
        ImageLabel.Parent = v22;
        local u24 = TweenService:Create(ImageLabel, TweenInfo.new(0.4, Enum.EasingStyle.Quad), {
            ImageTransparency = 1,
            Size = UDim2.new(0, 0, 0, 0)
        });
        u24.Completed:Connect(function() -- Line: 156
            -- upvalues: u24 (copy)
            u24:Destroy();
        end);
        u24:Play();
    end;
end;

function u1.setActive(p25, p26) -- Line: 162
    if p25._destroyed then
        return;
    end;

    local active = p25.active;
    p25.active = p26;

    if p26 then
        p25:activate();

        return;
    end;

    p25:deactivate(active);
end;

function u1.destroy(p27) -- Line: 173
    -- upvalues: u3 (ref), script_ScreenEffects (copy)
    if p27._destroyed then
        return;
    end;

    p27._destroyed = true;
    p27.active = false;
    p27.liteActive = false;
    p27.radius = 0;

    if u3 == p27 then
        script_ScreenEffects.setActive(false, false, true);
        u3 = nil;
    end;

    for _, v in p27._connections do
        v:Disconnect();
    end;

    table.clear(p27._connections);
    p27:clear();
end;

function u1.observe(p28, u29) -- Line: 190
    -- upvalues: u2 (ref), script_Observation (copy)
    if not (p28.active or p28.liteActive) then
        return;
    end;

    if u29:GetAttribute("DisguiserWorldProp") then
        local v30 = u2[u29];

        if v30 then
            v30:destroy();
            u2[u29] = nil;
        end;

        return;
    end;

    local PlayerFromCharacter = game.Players:GetPlayerFromCharacter(u29);
    local LocalPlayer = game.Players.LocalPlayer;
    local v31;

    if PlayerFromCharacter == LocalPlayer then
        v31 = true;
    elseif PlayerFromCharacter then
        v31 = game:GetService("CollectionService"):HasTag(PlayerFromCharacter, "Ally" .. LocalPlayer.Name) or game:GetService("CollectionService"):HasTag(LocalPlayer, "Ally" .. PlayerFromCharacter.Name);

        if not v31 then
            if PlayerFromCharacter.Team == game.Teams.Marines and LocalPlayer.Team == game.Teams.Marines then
                v31 = not PlayerFromCharacter:FindFirstChild("PvpSessionDirectorComponent");
            else
                v31 = false;
            end;
        end;
    else
        v31 = PlayerFromCharacter;
    end;

    if u29:GetAttribute("DogHouseFormM1") and not v31 then
        local v32 = u2[u29];

        if v32 then
            v32:destroy();
            u2[u29] = nil;
        end;

        return;
    end;

    local v33 = u29 and u29.Parent and (u29:IsDescendantOf(workspace) and u29:FindFirstChild("Humanoid")) and u29:FindFirstChild("HumanoidRootPart");
    local v34 = u29.Parent == workspace._WorldOrigin.EnemySpawns;

    if v34 then
        v33 = u29;
    end;

    if v33 and (u29:FindFirstChild("CharacterReady") or v34) and (p28:getRoot() and (v33.Position - p28:getRoot().Position).magnitude < p28.radius) then
        if not u2[u29] then
            local PlayerFromCharacter2 = game.Players:GetPlayerFromCharacter(u29);
            local v35;

            if PlayerFromCharacter2 then
                if game:GetService("CollectionService"):HasTag(PlayerFromCharacter2, "Ally" .. game.Players.LocalPlayer.Name) or (game:GetService("CollectionService"):HasTag(game.Players.LocalPlayer, "Ally" .. PlayerFromCharacter2.Name) or PlayerFromCharacter2.Team == game.Teams.Marines and (game.Players.LocalPlayer.Team == game.Teams.Marines and not PlayerFromCharacter2:FindFirstChild("PvpSessionDirectorComponent"))) then
                    v35 = Color3.new(0, 1);
                else
                    v35 = Color3.new(1, 1, 1);
                end;
            else
                v35 = Color3.new(1);
            end;

            local u36 = script_Observation.new(u29, v35);
            u2[u29] = u36;
            local connections = u36.connections;
            local AttributeChangedSignal = u29:GetAttributeChangedSignal("DisguiserWorldProp");
            table.insert(connections, AttributeChangedSignal:Connect(function() -- Line: 247
                -- upvalues: u29 (copy), u36 (copy), u2 (ref)
                if u29:GetAttribute("DisguiserWorldProp") then
                    local v37 = u29;
                    local v38 = u36;
                    local v39 = u2[v37];

                    if v39 and (not v38 or v39 == v38) then
                        v39:destroy();
                        u2[v37] = nil;
                    end;
                end;
            end));
            local connections2 = u36.connections;
            local AttributeChangedSignal2 = u29:GetAttributeChangedSignal("DogHouseFormM1");
            table.insert(connections2, AttributeChangedSignal2:Connect(function() -- Line: 252
                -- upvalues: u29 (copy), u2 (ref), u36 (copy)
                if not u29:GetAttribute("DogHouseFormM1") then
                    return;
                end;

                local PlayerFromCharacter3 = game.Players:GetPlayerFromCharacter(u29);
                local LocalPlayer2 = game.Players.LocalPlayer;
                local v40;

                if PlayerFromCharacter3 == LocalPlayer2 then
                    v40 = true;
                elseif PlayerFromCharacter3 then
                    v40 = game:GetService("CollectionService"):HasTag(PlayerFromCharacter3, "Ally" .. LocalPlayer2.Name) or game:GetService("CollectionService"):HasTag(LocalPlayer2, "Ally" .. PlayerFromCharacter3.Name);

                    if not v40 then
                        if PlayerFromCharacter3.Team == game.Teams.Marines and LocalPlayer2.Team == game.Teams.Marines then
                            v40 = not PlayerFromCharacter3:FindFirstChild("PvpSessionDirectorComponent");
                        else
                            v40 = false;
                        end;
                    end;
                else
                    v40 = PlayerFromCharacter3;
                end;

                if not v40 and u2[u29] == u36 then
                    local v41 = u29;
                    local v42 = u36;
                    local v43 = u2[v41];

                    if v43 and (not v42 or v43 == v42) then
                        v43:destroy();
                        u2[v41] = nil;
                    end;
                end;
            end));

            return u36;
        end;
    else
        local v44 = u2[u29] and u2[u29];

        if v44 then
            v44:destroy();
            u2[u29] = nil;
        end;
    end;
end;

function u1.new(p45) -- Line: 275
    -- upvalues: u3 (ref), script_ScreenEffects (copy), u1 (copy)
    if u3 then
        u3:destroy();
    end;

    script_ScreenEffects.setActive(false, false, true);
    local v46 = {
        radius = 0,
        active = false,
        liteActive = false,
        _destroyed = false,
        player = p45,
        _connections = {}
    };
    local u47 = setmetatable(v46, u1);
    u3 = u47;
    u47:clear();
    local Character = p45.Character;
    table.insert(v46._connections, p45.CharacterRemoving:Connect(function(p48) -- Line: 295
        -- upvalues: Character (copy), u47 (copy)
        if p48 == Character then
            u47:destroy();
        end;
    end));

    if Character then
        table.insert(v46._connections, Character.Destroying:Connect(function() -- Line: 301
            -- upvalues: u47 (copy)
            u47:destroy();
        end));
    end;

    if v46.liteActive then
        task.defer(u47.refresh, u47);
    end;

    return u47;
end;

workspace:WaitForChild("_WorldOrigin"):WaitForChild("EnemySpawns");

for _, child in pairs(workspace._WorldOrigin.EnemySpawns:GetChildren()) do
    child.Name = child:GetAttribute("DisplayName") or "";
    workspace.Enemies.ChildAdded:Connect(function(p49) -- Line: 321
        -- upvalues: child (copy)
        if p49:GetAttribute("ID") and (child:GetAttribute("ID") and child:GetAttribute("ID") == p49:GetAttribute("ID")) then
            child.Parent = nil;
        end;
    end);
    workspace.Enemies.ChildRemoved:Connect(function(p50) -- Line: 327
        -- upvalues: child (copy)
        if p50:GetAttribute("ID") and child:GetAttribute("ID") == p50:GetAttribute("ID") then
            child.Parent = workspace._WorldOrigin.EnemySpawns;
        end;
    end);
    child:GetAttributeChangedSignal("Active"):Connect(function() -- Line: 333
        -- upvalues: child (copy)
        if not child:GetAttribute("Active") then
            child.Parent = nil;

            return;
        end;

        for _, child2 in pairs(workspace.Enemies:GetChildren()) do
            if child2:GetAttribute("ID") == child:GetAttribute("ID") then
                child.Parent = nil;

                return;
            end;
        end;

        child.Parent = workspace._WorldOrigin.EnemySpawns;
    end);
    child:GetAttributeChangedSignal("ID"):Connect(function() -- Line: 347
        -- upvalues: child (copy)
        if not child:GetAttribute("Active") then
            child.Parent = nil;

            return;
        end;

        if child:GetAttribute("ID") then
            for _, child2 in pairs(workspace.Enemies:GetChildren()) do
                if child2:GetAttribute("ID") == child:GetAttribute("ID") then
                    child.Parent = nil;

                    return;
                end;
            end;
        end;

        child.Parent = workspace._WorldOrigin.EnemySpawns;
    end);
    local u51;

    if child:GetAttribute("Active") then
        local v52 = true;

        if child:GetAttribute("ID") then
            u51 = child;

            for _, child2 in pairs(workspace.Enemies:GetChildren()) do
                if child2:GetAttribute("ID") == u51:GetAttribute("ID") then
                    u51.Parent = nil;
                    v52 = false;
                    break;
                end;
            end;
        else
            u51 = child;
        end;

        if v52 then
            u51.Parent = workspace._WorldOrigin.EnemySpawns;
        end;
    else
        child.Parent = nil;
        u51 = child;
    end;

    u51:GetAttributeChangedSignal("DisplayName"):Connect(function() -- Line: 379
        -- upvalues: u51 (copy)
        u51.Name = u51:GetAttribute("DisplayName") or "";
    end);
end;

return u1;