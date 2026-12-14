-- Decompiled with Potassium's decompiler.

local ContextActionService = game:GetService("ContextActionService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local AttributeCounter = require(ReplicatedStorage.Util.AttributeCounter);
local script_Parent = script.Parent;
local Humanoid = script_Parent:WaitForChild("Humanoid");
local u1 = nil;
local u2 = false;
local AutoRotate = Humanoid.AutoRotate;

local function setMovementDisabled(p3: boolean) -- Line: 17
    -- upvalues: u2 (ref), AutoRotate (ref), Humanoid (copy), script_Parent (copy), u1 (ref), ContextActionService (copy)
    if u2 == p3 then
        return;
    end;

    u2 = p3;

    if not p3 then
        ContextActionService:UnbindAction("AttributeCounterDisableMovement");

        if u1 then
            u1:Destroy();
            u1 = nil;
        end;

        if Humanoid.Parent then
            Humanoid.AutoRotate = AutoRotate;
        end;

        return;
    end;

    AutoRotate = Humanoid.AutoRotate;
    Humanoid.AutoRotate = false;
    local Folder = Instance.new("Folder");
    Folder.Name = "DisableMovement";
    Folder.Parent = script_Parent;
    u1 = Folder;
    ContextActionService:BindAction("AttributeCounterDisableMovement", function() -- Line: 30
        return Enum.ContextActionResult.Sink;
    end, false, table.unpack(Enum.PlayerActions:GetEnumItems()));
end;

local u5 = AttributeCounter.connect(script_Parent, "DisableMovement", function(p4) -- Line: 46
    -- upvalues: setMovementDisabled (copy)
    setMovementDisabled(p4 > 0);
end, true);
script.Destroying:Once(function() -- Line: 50
    -- upvalues: u5 (copy), u2 (ref), ContextActionService (copy), u1 (ref), Humanoid (copy), AutoRotate (ref)
    u5:Disconnect();

    if u2 == false then
        return;
    end;

    u2 = false;
    ContextActionService:UnbindAction("AttributeCounterDisableMovement");

    if u1 then
        u1:Destroy();
        u1 = nil;
    end;

    if Humanoid.Parent then
        Humanoid.AutoRotate = AutoRotate;
    end;
end);