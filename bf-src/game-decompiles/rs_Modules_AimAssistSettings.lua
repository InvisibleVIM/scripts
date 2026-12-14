-- Decompiled with Potassium's decompiler.

local v1 = {
    DefaultProfile = "PC",
    ReferenceViewportHeight = 1080,
    TargetTag = "AimAssistTarget",
    OwnerAttribute = "AimAssistOwner",
    Profiles = {
        PC = {
            Enabled = true,
            MaxDistance = 600,
            AssistRadiusPixels = 40,
            InnerRadiusPixels = 5
        }
    }
};
v1.Profiles.Mobile = v1.Profiles.PC;
v1.Profiles.Console = v1.Profiles.PC;

return v1;