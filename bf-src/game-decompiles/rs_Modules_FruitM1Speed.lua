-- Decompiled with Potassium's decompiler.

local u3 = {
    getCooldownScale = function(p1: userdata?) -- Line: 4, Name: getCooldownScale
        local v2;

        if p1 then
            v2 = p1:GetAttribute("FruitTAPCooldown");
        else
            v2 = nil;
        end;

        return math.clamp(1 - (v2 or 0), 0.05, 1);
    end
};

function u3.getWeaponCooldownScale(p4: userdata?, p5: string?) -- Line: 9
    -- upvalues: u3 (copy)
    return p5 ~= "Demon Fruit" and 1 or u3.getCooldownScale(p4);
end;

return u3;