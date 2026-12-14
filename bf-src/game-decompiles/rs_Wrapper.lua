-- Decompiled with Potassium's decompiler.

local string_byte = string.byte;
local string_char = string.char;
local string_sub = string.sub;
local table_concat = table.concat;
local _ = table.insert;
local math_ldexp = math.ldexp;
local v1 = getfenv or function() -- Line: 1
    return _ENV;
end;
local l_setmetatable = setmetatable;
local l_select = select;
local u2 = unpack or table.unpack;
local l_tonumber = tonumber;
local u13 = (function(u3) -- Line: 1, Name: u
    -- upvalues: string_char (copy), string_sub (copy), l_tonumber (copy)
    local v4 = 256;
    local v5 = {};
    local v6 = {};

    for i = 0, v4 - 1 do
        v5[i] = string_char(i);
        local _ = i;
    end;

    local u7 = 1;

    local function a() -- Line: 1
        -- upvalues: u3 (copy), u7 (ref), string_sub (ref), l_tonumber (ref)
        local v8 = l_tonumber(string_sub(u3, u7, u7), 36);
        u7 = u7 + 1;
        local v9 = l_tonumber(string_sub(u3, u7, u7 + v8 - 1), 36);
        u7 = u7 + v8;

        return v9;
    end;

    local v10 = string_char(a());
    v6[1] = v10;

    while u7 < #u3 do
        local v11 = a();
        local v12;

        if v5[v11] then
            v12 = v5[v11];
        else
            v12 = v10 .. string_sub(v10, 1, 1);
        end;

        v5[v4] = v10 .. string_sub(v12, 1, 1);
        v4 = v4 + 1;
        v6[#v6 + 1] = v12;
        v10 = v12;
    end;

    return table.concat(v6);
end)("21M21N27521L21Q27521N22G22B22M22G22827827623F27927J2151S2792742752151W27N27J1L27921L27J1627S27527O21N27W27V27G21N22322G22I22F22F2112791T1021N27427827427421R21H27928I21N28E28221N28O28K28M27528O21N1H21N21K27J27521B29028G27921P21J29521G29628U27929B27427Q21N21R28R27521P1728S27S27O1927Z2751U29I28R27829829V29F29628L29E29621N2942912812A529V28129H27828321N29M2AF29C29K29R2752912792AK29V27921F29O27W27421P21C29V27R2812A22752AY2751A29O2921529O2A81Z2B52792B021N2122A41G2BB27927U2AD27X29S2AE2BO2AM21N23622023E21L21D27923D22I22022M22W22G22122A22322721P27J2182922751R2CB29G27629K2CB2AE2CB2CK2A42CB2942AL2CL21L21O27922K22M22722L22M22D22521L21E2792242C422722M22L22A22F22M21L2992752CU22722G22C22D22022722I22D22722027727922N22M22H22622K2BQ27925N1421L29J27522E22I22722B21L2C82752212DM22N22C22E2DX21N23F22Q23F2EG21N22A23F2E12CT22I22E2DB21627922X22M22322F22A2882D622N22W22722C2EB2CU2CR2EV22M22E22C2D62DP2D227523128922A22N2E52F62BV27923H22A2212C122M2212252FU2BQ26325G25G22C2BU2E221N22B2DV2DB2BW2FH2FJ2FL2F5221192DQ2752232C42DN2EG23724Z23F23A2792151Q29S2BE2AI27P27R27W2CJ2B42EL1O28R2GY2B32962AE2AV29623G2CM2BD2HA27O1B2CH29L29927W1Y2AI2BD2HK2741R1N28R27429129Y2HJ2HL28V21N2HN21N2HP2HR29V2H827W2152HB2HX2I629D2752HZ2I12AT29O2I421N2HD2BC2HX2II2ID2962782IM27W29J2IG2II2752HC2A42942CJ275142I227P2CG2E921N2I62952CS2CC2CP2912AR2J629J2FG2J528W21N2G927J2912BL2JD2AH2IU2CG1329629H2C82AW2CC112AH2C82992CD2JY21N21I2I029L2AH28M2K12C82C829B2J62AR2172GQ2752D22J82K521N2D22D22EU2792KM2CB2C82D22CF2AH2JV2KK2KA21N2K02K62C82K42K92AH2I62L42KB2JG21N2KE2KG2KL21N2KJ2K12KQ2KO2KH2LD2922KS2A11V28R2H227O2IX2CM21N21A2J12L927W2142CB2A72CB2G42J92B82952L428K2KK2CS28H2JO2CS23C2HW2792ME2IA21N23I2962I12MA29O2MM2LE2AP21028R2MN2BD23B2ML1M2LL21N21H1T2A92IE2IU2HX2IE2MV2A12N62A427Y2802CL291");
local u21 = bit and bit.bxor or function(p14, p15) -- Line: 1
    local v16 = 1;
    local v17 = 0;

    while p14 > 0 and p15 > 0 do
        local v18 = p14 % 2;
        local v19 = p15 % 2;

        if v18 ~= v19 then
            v17 = v17 + v16;
        end;

        p14 = (p14 - v18) / 2;
        p15 = (p15 - v19) / 2;
        v16 = v16 * 2;
    end;

    if p14 >= p15 then
        p15 = p14;
    end;

    while p15 > 0 do
        local v20 = p15 % 2;

        if v20 > 0 then
            v17 = v17 + v16;
        end;

        p15 = (p15 - v20) / 2;
        v16 = v16 * 2;
    end;

    return v17;
end;

local function n(p22, p23, p24) -- Line: 1
    if p24 then
        local v25 = p22 / 2 ^ (p23 - 1) % 2 ^ (p24 - 1 - (p23 - 1) + 1);

        return v25 - v25 % 1;
    end;

    local v26 = 2 ^ (p23 - 1);

    return v26 <= p22 % (v26 + v26) and 1 or 0;
end;

local u27 = 1;

local function l() -- Line: 1
    -- upvalues: u13 (copy), u27 (ref), string_byte (copy), u21 (copy)
    local v28, v29, v30, v31 = string_byte(u13, u27, u27 + 3);
    local v32 = u21(v28, 59);
    local v33 = u21(v29, 59);
    local v34 = u21(v30, 59);
    local v35 = u21(v31, 59);
    u27 = u27 + 4;

    return v35 * 16777216 + v34 * 65536 + v33 * 256 + v32;
end;

local function d() -- Line: 1
    -- upvalues: u21 (copy), u13 (copy), u27 (ref), string_byte (copy)
    local v36 = u21(string_byte(u13, u27, u27), 59);
    u27 = u27 + 1;

    return v36;
end;

local function i() -- Line: 1
    -- upvalues: u13 (copy), u27 (ref), string_byte (copy), u21 (copy)
    local v37, v38 = string_byte(u13, u27, u27 + 2);
    local v39 = u21(v37, 59);
    local v40 = u21(v38, 59);
    u27 = u27 + 2;

    return v40 * 256 + v39;
end;

local function B() -- Line: 1
    -- upvalues: l (copy), n (copy), math_ldexp (copy)
    local v41 = l();
    local v42 = l();
    local v43 = 1;
    local v44 = n(v42, 1, 20) * 4294967296 + v41;
    local v45 = n(v42, 21, 31);
    local v46 = (-1) ^ n(v42, 32);

    if v45 == 0 then
        if v44 == 0 then
            return v46 * 0;
        end;

        v45 = 1;
        v43 = 0;
    elseif v45 == 2047 then
        return v44 == 0 and v46 * (1 / 0) or v46 * (0 / 0);
    end;

    return math_ldexp(v46, v45 - 1023) * (v43 + v44 / 4503599627370496);
end;

local function N(p47) -- Line: 1
    -- upvalues: l (copy), u13 (copy), u27 (ref), string_sub (copy), u21 (copy), string_byte (copy), string_char (copy), table_concat (copy)
    if not p47 then
        p47 = l();

        if p47 == 0 then
            return "";
        end;
    end;

    local v48 = string_sub(u13, u27, u27 + p47 - 1);
    u27 = u27 + p47;
    local v49 = {};

    for i2 = 1, #v48 do
        v49[i2] = string_char(u21(string_byte((string_sub(v48, i2, i2))), 59));
        local _ = i2;
    end;

    return table_concat(v49);
end;

local function s(...) -- Line: 1
    -- upvalues: l_select (copy)
    return { ... }, l_select("#", ...);
end;

local function u() -- Line: 1
    -- upvalues: l (copy), d (copy), B (copy), N (copy), n (copy), i (copy), u (copy)
    local v50 = {};
    local v51 = {};
    local v52 = {};
    local v53 = {
        v50,
        v51,
        nil,
        {}
    };

    for i2 = 1, l() do
        local v54 = d();
        local v55 = nil;

        if v54 == 1 then
            v55 = d() ~= 0;
        elseif v54 == 3 then
            v55 = B();
        elseif v54 == 2 then
            v55 = N();
        end;

        v52[i2] = v55;
        local _ = i2;
    end;

    for i2 = 1, l() do
        local v56 = d();
        local v57;

        if n(v56, 1, 1) == 0 then
            local v58 = n(v56, 2, 3);
            local v59 = n(v56, 4, 6);
            local v60 = {
                i(),
                i(),
                nil,
                nil
            };

            if v58 == 0 then
                v60[3] = i();
                v60[4] = i();
            elseif v58 == 1 then
                v60[3] = l();
            elseif v58 == 2 then
                v60[3] = l() - 65536;
            elseif v58 == 3 then
                v60[3] = l() - 65536;
                v60[4] = i();
            end;

            if n(v59, 1, 1) == 1 then
                v60[2] = v52[v60[2]];
            end;

            if n(v59, 2, 2) == 1 then
                v60[3] = v52[v60[3]];
            end;

            if n(v59, 3, 3) == 1 then
                v60[4] = v52[v60[4]];
            end;

            v50[i2] = v60;
            v57 = i2;
        else
            v57 = i2;
        end;
    end;

    for i2 = 1, l() do
        v51[i2 - 1] = u();
        local _ = i2;
    end;

    v53[3] = d();

    return v53;
end;

local function f(p61, u62, u63) -- Line: 1
    -- upvalues: s (copy), l_select (copy), u2 (copy), l_setmetatable (copy), f (copy)
    local u64 = p61[1];
    local u65 = p61[2];
    local u66 = p61[3];

    return function(...) -- Line: 1
        -- upvalues: u64 (copy), u65 (copy), u66 (copy), s (ref), l_select (ref), u62 (copy), u63 (copy), u2 (ref), l_setmetatable (ref), f (ref)
        local v67 = u64;
        local v68 = u65;
        local v69 = u66;
        local v70 = l_select("#", ...) - 1;
        local v71 = { ... };
        local v72 = {};
        local v73 = {};
        local v74 = 1;
        local v75 = {};

        for i2 = 0, v70 do
            local v76;

            if v69 <= i2 then
                v72[i2 - v69] = v71[i2 + 1];
                v76 = i2;
            else
                v73[i2] = v71[i2 + 1];
                v76 = i2;
            end;
        end;

        local _ = v70 - v69 + 1;

        while true do
            local v77 = v67[v74];
            local v78 = v77[1];

            if v78 <= 34 then
                if v78 <= 16 then
                    if v78 <= 7 then
                        if v78 <= 3 then
                            if v78 <= 1 then
                                if v78 > 0 then
                                    v74 = v77[3];
                                elseif v73[v77[2]] then
                                    v74 = v77[3];
                                else
                                    v74 = v74 + 1;
                                end;
                            elseif v78 > 2 then
                                v73[v77[2]] = -v73[v77[3]];
                            elseif v73[v77[2]] == v77[4] then
                                v74 = v77[3];
                            else
                                v74 = v74 + 1;
                            end;
                        elseif v78 <= 5 then
                            if v78 > 4 then
                                v73[v77[2]] = -v73[v77[3]];
                            elseif v73[v77[2]] then
                                v74 = v74 + 1;
                            else
                                v74 = v77[3];
                            end;
                        else
                            if v78 > 6 then
                                return;
                            end;

                            v73[v77[2]] = {};
                        end;
                    elseif v78 <= 11 then
                        if v78 <= 9 then
                            if v78 == 8 then
                                local v79 = v77[2];
                                v73[v79](v73[v79 + 1]);
                            else
                                v73[v77[2]] = u62[v77[3]];
                            end;
                        elseif v78 == 10 then
                            v73[v77[2]] = u63[v77[3]];
                        elseif v73[v77[2]] then
                            v74 = v74 + 1;
                        else
                            v74 = v77[3];
                        end;
                    elseif v78 <= 13 then
                        if v78 == 12 then
                            if v73[v77[2]] then
                                v74 = v77[3];
                            else
                                v74 = v74 + 1;
                            end;
                        else
                            local v80 = v77[2];
                            v73[v80](u2(v73, v80 + 1, v77[3]));
                        end;
                    elseif v78 <= 14 then
                        v74 = v77[3];
                    elseif v78 > 15 then
                        v73[v77[2]] = v77[3] ~= 0;
                        v74 = v74 + 1;
                    else
                        local v81 = v68[v77[3]];
                        local u82 = {};
                        local v90 = l_setmetatable({}, {
                            __index = function(p83, p84) -- Line: 1, Name: __index
                                -- upvalues: u82 (copy)
                                local v85 = u82[p84];

                                return v85[1][v85[2]];
                            end,

                            __newindex = function(p86, p87, p88) -- Line: 1, Name: __newindex
                                -- upvalues: u82 (copy)
                                local v89 = u82[p87];
                                v89[1][v89[2]] = p88;
                            end
                        });

                        for i2 = 1, v77[4] do
                            v74 = v74 + 1;
                            local v91 = v67[v74];

                            if v91[1] == 50 then
                                u82[i2 - 1] = { v73, v91[3] };
                            else
                                u82[i2 - 1] = { u62, v91[3] };
                            end;

                            v75[#v75 + 1] = u82;
                            local _ = i2;
                        end;

                        v73[v77[2]] = f(v81, v90, u63);
                    end;
                elseif v78 <= 25 then
                    if v78 <= 20 then
                        if v78 <= 18 then
                            if v78 == 17 then
                                u62[v77[3]] = v73[v77[2]];
                            else
                                local v92 = v77[2];
                                local v93 = v73[v92 + 2];
                                local v94 = v73[v92] + v93;
                                v73[v92] = v94;

                                if v93 > 0 then
                                    if v94 <= v73[v92 + 1] then
                                        v74 = v77[3];
                                        v73[v92 + 3] = v94;
                                    end;
                                elseif v73[v92 + 1] <= v94 then
                                    v74 = v77[3];
                                    v73[v92 + 3] = v94;
                                end;
                            end;
                        elseif v78 > 19 then
                            v73[v77[2]] = v77[3] ~= 0;
                        else
                            for i2 = v77[2], v77[3] do
                                v73[i2] = nil;
                                local _ = i2;
                            end;
                        end;
                    elseif v78 <= 22 then
                        if v78 == 21 then
                            u62[v77[3]] = v73[v77[2]];
                            local v95 = v74 + 1;
                            local v96 = v67[v95];
                            v73[v96[2]] = u63[v96[3]];
                            local v97 = v95 + 1;
                            local v98 = v67[v97];
                            v73[v98[2]] = v73[v98[3]];
                            local v99 = v97 + 1;
                            local v100 = v67[v99];
                            v73[v100[2]] = u62[v100[3]];
                            local v101 = v99 + 1;
                            local v102 = v67[v101];
                            v73[v102[2]] = v73[v102[3]][v102[4]];
                            local v103 = v101 + 1;
                            local v104 = v67[v103];
                            v73[v104[2]] = v73[v104[3]][v104[4]];
                            local v105 = v103 + 1;
                            local v106 = v67[v105];
                            v73[v106[2]] = v73[v106[3]][v106[4]];
                            local v107 = v105 + 1;
                            local v108 = v67[v107];

                            if v73[v108[2]] then
                                v74 = v108[3];
                            else
                                v74 = v107 + 1;
                            end;
                        else
                            v73[v77[2]] = v77[3] ~= 0;
                        end;
                    else
                        if v78 <= 23 then
                            v73[v77[2]] = u62[v77[3]];
                            local v109 = v74 + 1;
                            local v110 = v67[v109];
                            local v111 = v110[2];
                            local v112 = v73[v110[3]];
                            v73[v111 + 1] = v112;
                            v73[v111] = v112[v110[4]];
                            local v113 = v109 + 1;
                            local v114 = v67[v113];
                            v73[v114[2]] = v114[3];
                            local v115 = v67[v113 + 1];
                            local v116 = v115[2];

                            return v73[v116](u2(v73, v116 + 1, v115[3]));
                        end;

                        if v78 <= 24 then
                            return u2(v73, v77[2], -1);
                        end;

                        local v117 = v77[2];
                        v73[v117] = v73[v117](v73[v117 + 1]);
                    end;
                elseif v78 <= 29 then
                    if v78 <= 27 then
                        if v78 == 26 then
                            local v118 = v77[2];

                            return v73[v118](u2(v73, v118 + 1, v77[3]));
                        end;

                        v73[v77[2]] = u63[v77[3]];
                    elseif v78 == 28 then
                        if v77[2] < v73[v77[4]] then
                            v74 = v74 + 1;
                        else
                            v74 = v77[3];
                        end;
                    else
                        for i2 = v77[2], v77[3] do
                            v73[i2] = nil;
                            local _ = i2;
                        end;
                    end;
                elseif v78 <= 31 then
                    if v78 > 30 then
                        local v119 = v77[2];
                        v73[v119](u2(v73, v119 + 1, v77[3]));
                    else
                        v73[v77[2]] = v73[v77[3]][v77[4]];
                    end;
                elseif v78 <= 32 then
                    v73[v77[2]] = v77[3];
                else
                    if v78 > 33 then
                        return v73[v77[2]]();
                    end;

                    v73[v77[2]] = v77[3];
                end;
            elseif v78 <= 51 then
                if v78 <= 42 then
                    if v78 <= 38 then
                        if v78 <= 36 then
                            if v78 == 35 then
                                local v120 = v77[2];
                                v73[v120] = v73[v120](v73[v120 + 1]);
                            else
                                local v121 = v77[2];
                                local v122 = v73[v121 + 2];
                                local v123 = v73[v121] + v122;
                                v73[v121] = v123;

                                if v122 > 0 then
                                    if v123 <= v73[v121 + 1] then
                                        v74 = v77[3];
                                        v73[v121 + 3] = v123;
                                    end;
                                elseif v73[v121 + 1] <= v123 then
                                    v74 = v77[3];
                                    v73[v121 + 3] = v123;
                                end;
                            end;
                        elseif v78 == 37 then
                            local v124 = v77[2];
                            local v125 = { v73[v124](v73[v124 + 1]) };
                            local v126 = 0;

                            for i2 = v124, v77[4] do
                                v126 = v126 + 1;
                                v73[i2] = v125[v126];
                                local _ = i2;
                            end;
                        elseif v77[2] < v73[v77[4]] then
                            v74 = v74 + 1;
                        else
                            v74 = v77[3];
                        end;
                    elseif v78 <= 40 then
                        if v78 == 39 then
                            u63[v77[3]] = v73[v77[2]];
                        else
                            local v127 = v77[2];
                            local v128 = { v73[v127](v73[v127 + 1]) };
                            local v129 = 0;

                            for i2 = v127, v77[4] do
                                v129 = v129 + 1;
                                v73[i2] = v128[v129];
                                local _ = i2;
                            end;
                        end;
                    elseif v78 > 41 then
                        v73[v77[2]] = v77[3] ~= 0;
                        v74 = v74 + 1;
                    else
                        v73[v77[2]] = f(v68[v77[3]], nil, u63);
                    end;
                elseif v78 <= 46 then
                    if v78 <= 44 then
                        if v78 > 43 then
                            v73[v77[2]] = v73[v77[3]][v77[4]];
                        else
                            v73[v77[2]] = {};
                        end;
                    else
                        if v78 ~= 45 then
                            return v73[v77[2]];
                        end;

                        v73[v77[2]] = v73[v77[3]] + v77[4];
                    end;
                elseif v78 <= 48 then
                    if v78 <= 47 then
                        return v73[v77[2]];
                    end;

                    v73[v77[2]] = u62[v77[3]];
                elseif v78 <= 49 then
                    v73[v77[2]] = v73[v77[3]];
                else
                    if v78 > 50 then
                        local v130 = v77[2];

                        return v73[v130](u2(v73, v130 + 1, v77[3]));
                    end;

                    v73[v77[2]] = v73[v77[3]];
                end;
            elseif v78 <= 60 then
                if v78 <= 55 then
                    if v78 <= 53 then
                        if v78 == 52 then
                            return u2(v73, v77[2], -1);
                        end;

                        u62[v77[3]] = v73[v77[2]];
                    elseif v78 > 54 then
                        v73[v77[2]] = v73[v77[3]] + v77[4];
                    else
                        local v131 = v77[2];
                        local v132 = v73[v131];

                        if v73[v131 + 2] > 0 then
                            if v73[v131 + 1] < v132 then
                                v74 = v77[3];
                            else
                                v73[v131 + 3] = v132;
                            end;
                        elseif v132 < v73[v131 + 1] then
                            v74 = v77[3];
                        else
                            v73[v131 + 3] = v132;
                        end;
                    end;
                elseif v78 <= 57 then
                    if v78 == 56 then
                        local v133 = v77[2];
                        v73[v133](v73[v133 + 1]);
                    else
                        local v134 = v77[2];
                        local v135 = v73[v77[3]];
                        v73[v134 + 1] = v135;
                        v73[v134] = v135[v77[4]];
                    end;
                elseif v78 <= 58 then
                    v73[v77[2]] = v73[v77[3]][v77[4]];
                    local v136 = v74 + 1;
                    local v137 = v67[v136];
                    v73[v137[2]] = v73[v137[3]][v137[4]];
                    local v138 = v136 + 1;
                    local v139 = v67[v138];
                    v73[v139[2]] = v73[v139[3]][v139[4]];
                    local v140 = v138 + 1;
                    local v141 = v67[v140];
                    local v142 = v141[2];
                    local v143 = v73[v141[3]];
                    v73[v142 + 1] = v143;
                    v73[v142] = v143[v141[4]];
                    local v144 = v140 + 1;
                    local v145 = v67[v144];
                    v73[v145[2]] = v145[3];
                    local v146 = v144 + 1;
                    local v147 = v67[v146];
                    v73[v147[2]] = u63[v147[3]];
                    local v148 = v146 + 1;
                    local v149 = v67[v148];
                    v73[v149[2]] = v73[v149[3]][v149[4]];
                    local v150 = v148 + 1;
                    local v151 = v67[v150];
                    v73[v151[2]] = -v73[v151[3]];
                    local v152 = v150 + 1;
                    local v153 = v67[v152];
                    local v154 = v153[2];
                    v73[v154](u2(v73, v154 + 1, v153[3]));
                    local v155 = v152 + 1;
                    local v156 = v67[v155];
                    v73[v156[2]] = u63[v156[3]];
                    local v157 = v155 + 1;
                    local v158 = v67[v157];
                    v73[v158[2]] = v73[v158[3]][v158[4]];
                    local v159 = v157 + 1;
                    local v160 = v67[v159];
                    v73[v160[2]] = v73[v160[3]][v160[4]];
                    local v161 = v159 + 1;
                    local v162 = v67[v161];
                    v73[v162[2]] = v73[v162[3]][v162[4]];
                    local v163 = v161 + 1;
                    local v164 = v67[v163];
                    local v165 = v164[2];
                    local v166 = v73[v164[3]];
                    v73[v165 + 1] = v166;
                    v73[v165] = v166[v164[4]];
                    local v167 = v163 + 1;
                    local v168 = v67[v167];
                    v73[v168[2]] = v168[3];
                    local v169 = v167 + 1;
                    local v170 = v67[v169];
                    v73[v170[2]] = u63[v170[3]];
                    local v171 = v169 + 1;
                    local v172 = v67[v171];
                    v73[v172[2]] = v73[v172[3]][v172[4]];
                    local v173 = v171 + 1;
                    local v174 = v67[v173];
                    v73[v174[2]] = -v73[v174[3]];
                    v74 = v173 + 1;
                    local v175 = v67[v74];
                    local v176 = v175[2];
                    v73[v176](u2(v73, v176 + 1, v175[3]));
                elseif v78 > 59 then
                    local v177 = v68[v77[3]];
                    local u178 = {};
                    local v186 = l_setmetatable({}, {
                        __index = function(p179, p180) -- Line: 1, Name: __index
                            -- upvalues: u178 (copy)
                            local v181 = u178[p180];

                            return v181[1][v181[2]];
                        end,

                        __newindex = function(p182, p183, p184) -- Line: 1, Name: __newindex
                            -- upvalues: u178 (copy)
                            local v185 = u178[p183];
                            v185[1][v185[2]] = p184;
                        end
                    });

                    for i2 = 1, v77[4] do
                        v74 = v74 + 1;
                        local v187 = v67[v74];

                        if v187[1] == 50 then
                            u178[i2 - 1] = { v73, v187[3] };
                        else
                            u178[i2 - 1] = { u62, v187[3] };
                        end;

                        v75[#v75 + 1] = u178;
                        local _ = i2;
                    end;

                    v73[v77[2]] = f(v177, v186, u63);
                elseif v73[v77[2]] == v77[4] then
                    v74 = v77[3];
                else
                    v74 = v74 + 1;
                end;
            elseif v78 <= 64 then
                if v78 <= 62 then
                    if v78 ~= 61 then
                        return v73[v77[2]]();
                    end;

                    return;
                end;

                if v78 == 63 then
                    u62[v77[3]] = v73[v77[2]];
                    local v188 = v74 + 1;
                    local v189 = v67[v188];
                    v73[v189[2]] = v189[3];
                    local v190 = v188 + 1;
                    local v191 = v67[v190];
                    v73[v191[2]] = u63[v191[3]];
                    local v192 = v190 + 1;
                    local v193 = v67[v192];
                    v73[v193[2]] = v73[v193[3]][v193[4]];
                    local v194 = v192 + 1;
                    local v195 = v67[v194];
                    v73[v195[2]] = v195[3];
                    local v196 = v194 + 1;
                    local v197 = v67[v196];
                    v73[v197[2]] = v197[3];
                    local v198 = v196 + 1;
                    local v199 = v67[v198];
                    local v200 = v199[2];
                    v73[v200] = v73[v200](u2(v73, v200 + 1, v199[3]));
                    local v201 = v198 + 1;
                    local v202 = v67[v201];
                    v73[v202[2]] = v202[3];
                    v74 = v201 + 1;
                    local v203 = v67[v74];
                    local v204 = v203[2];
                    local v205 = v73[v204];

                    if v73[v204 + 2] > 0 then
                        if v73[v204 + 1] < v205 then
                            v74 = v203[3];
                        else
                            v73[v204 + 3] = v205;
                        end;
                    elseif v205 < v73[v204 + 1] then
                        v74 = v203[3];
                    else
                        v73[v204 + 3] = v205;
                    end;
                else
                    v73[v77[2]] = f(v68[v77[3]], nil, u63);
                end;
            elseif v78 <= 66 then
                if v78 == 65 then
                    local v206 = v77[2];
                    local v207 = v73[v77[3]];
                    v73[v206 + 1] = v207;
                    v73[v206] = v207[v77[4]];
                else
                    local v208 = v77[2];
                    local v209 = v73[v208];

                    if v73[v208 + 2] > 0 then
                        if v73[v208 + 1] < v209 then
                            v74 = v77[3];
                        else
                            v73[v208 + 3] = v209;
                        end;
                    elseif v209 < v73[v208 + 1] then
                        v74 = v77[3];
                    else
                        v73[v208 + 3] = v209;
                    end;
                end;
            elseif v78 <= 67 then
                local v210 = v77[2];
                v73[v210] = v73[v210](u2(v73, v210 + 1, v77[3]));
            elseif v78 == 68 then
                u63[v77[3]] = v73[v77[2]];
            else
                local v211 = v77[2];
                v73[v211] = v73[v211](u2(v73, v211 + 1, v77[3]));
            end;

            v74 = v74 + 1;
        end;
    end;
end;

return f(u(), {}, v1())();