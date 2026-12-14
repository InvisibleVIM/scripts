-- Decompiled with Potassium's decompiler.

local UserInputService = game:GetService("UserInputService");
local u1 = {
    Changed = require(game.ReplicatedStorage.Util.Signal2).new()
};
local u2 = nil;
local u3 = nil;

local function lastInputTypeChanged(p4) -- Line: 17
    -- upvalues: u3 (ref), u2 (ref), UserInputService (copy), u1 (copy)
    u3 = u2;

    if game:GetService("RunService"):IsStudio() and UserInputService.TouchEnabled then
        u2 = "Touch";
    elseif UserInputService.TouchEnabled and not (UserInputService.KeyboardEnabled or UserInputService.MouseEnabled) and not UserInputService.GamepadEnabled then
        u2 = "Touch";
    elseif string.match(p4.Name, "Gamepad") then
        u2 = "Gamepad";
    elseif p4.Name == "Keyboard" or string.match(p4.Name, "Mouse") then
        u2 = "MouseKeyboard";
    elseif p4.Name == "Touch" then
        u2 = "Touch";
    end;

    if u3 ~= u2 then
        u1.Changed:Fire(u2, u3);
    end;
end;

function u1.GetControllerType(p5) -- Line: 45
    -- upvalues: UserInputService (copy)
    local StringForKeyCode = UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA);

    return StringForKeyCode == "ButtonA" and "Xbox" or (StringForKeyCode == "ButtonCross" and "PlayStation" or nil);
end;

function u1.GetScaleForPlatform(p6) -- Line: 58
    -- upvalues: u1 (copy)
    local v7 = u1:Get();

    return v7 == "MouseKeyboard" and 0.9 or (v7 == "Gamepad" and 1.2 or (v7 == "Touch" and 0.7 or 1));
end;

function u1.Get(p8) -- Line: 72
    -- upvalues: u2 (ref), u3 (ref)
    return u2, u3;
end;

function u1.IsMobile() -- Line: 76
    -- upvalues: u2 (ref)
    return u2 == "Touch";
end;

lastInputTypeChanged(UserInputService:GetLastInputType());
UserInputService.LastInputTypeChanged:Connect(lastInputTypeChanged);

return u1;