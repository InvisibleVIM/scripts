-- Decompiled with Potassium's decompiler.

local v1 = {
    [500000] = { 4, 3 },
    [1000000] = { 3, 2 },
    [1500000] = { 3, 2 }
};

for i = 2000000, 4500000, 500000 do
    v1[i] = { 1.5, 1 };
    local _ = i;
end;

for i = 5000000, 20000000, 1000000 do
    v1[i] = { 1, 0.6 };
    local _ = i;
end;

for _, v in pairs(v1) do
    v[1] = v[1] / 100;
    v[2] = v[2] / 100;
end;

return v1;