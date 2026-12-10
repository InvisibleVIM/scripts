-- Decompiled with Potassium's decompiler.

local v1 = {};
local LocalPlayer = game.Players.LocalPlayer;
local Client = require(LocalPlayer.PlayerScripts.Client);
local UserInputService = game:GetService("UserInputService");
local Mouse = LocalPlayer:GetMouse();

function GetEasterEggTarget(p2)
    -- upvalues: LocalPlayer (copy), Client (copy)
    local RaycastParams_new_ret = RaycastParams.new();
    RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Exclude;
    RaycastParams_new_ret.FilterDescendantsInstances = { LocalPlayer.Character };
    local v3 = workspace:Raycast(p2.Origin, p2.Direction * 100, RaycastParams_new_ret);

    if not v3 then
        return nil;
    end;

    local Instance = v3.Instance;
    local v4 = Instance:FindFirstAncestor("Jail Cellar1");

    if not v4 then
        return nil;
    end;

    local Functional = v4:FindFirstChild("Functional");

    if not Functional then
        return nil;
    end;

    local v5 = v4:GetAttribute("DinoEasterEggStage") or 0;

    if v5 == 0 and Instance == Functional:FindFirstChild("Dino") then
        return Instance;
    end;

    local Book = Functional:FindFirstChild("Book");

    if v5 ~= 1 or not (Book and Instance:IsDescendantOf(Book)) then
        return nil;
    end;

    task.spawn(function() -- Line: 42
        -- upvalues: Client (ref), LocalPlayer (ref)
        Client.Sound.Play("DinoRoomBookPull", {
            Volume = 0.4,
            Replicate = true,
            ReplicationProperties = {
                Volume = 0.4,
                Instance = LocalPlayer.Character.Head
            }
        });
        wait(1);
        Client.Sound.Play("DinoRoomHatch", {
            Volume = 0.3,
            Replicate = true,
            ReplicationProperties = {
                Volume = 0.4,
                Instance = LocalPlayer.Character.Head
            }
        });
    end);

    return Book;
end;

function CheckEasterEggClick(p6)
    -- upvalues: Client (copy)
    local v7 = GetEasterEggTarget(p6);

    if v7 then
        Client.Events.DinoEasterEggClick:FireServer(v7);
    end;
end;

UserInputService.InputBegan:Connect(function(p8, p9) -- Line: 74
    -- upvalues: Mouse (copy)
    if p9 then
        return;
    end;

    if p8.UserInputType == Enum.UserInputType.MouseButton1 then
        CheckEasterEggClick(Mouse.UnitRay);
    end;
end);
UserInputService.TouchTapInWorld:Connect(function(p10, p11) -- Line: 83
    if p11 then
        return;
    end;

    CheckEasterEggClick(workspace.CurrentCamera:ViewportPointToRay(p10.X, p10.Y));
end);

function v1.Init() -- Line: 90
end;

return v1;