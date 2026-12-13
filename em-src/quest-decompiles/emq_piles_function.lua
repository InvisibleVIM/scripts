-- Decompiled with Potassium's decompiler.

http = game:GetService("HttpService");
min = math.min;
qid = "xmas2026_a";
step = 1;

return {
    Server = function(p1, p2, p3) -- Line: 7, Name: Server
    end,

    Client = function(p4, p5, p6) -- Line: 10, Name: Client
        local v7 = http:JSONDecode(p6.Value);

        if v7 and (v7[qid] and (v7[qid][1] == step and v7[qid][2] == 0)) then
            p5.Enabled = false;
            local PilesTaken = script.Parent.PilesTaken;
            PilesTaken.Value = PilesTaken.Value + 1;

            if script.Parent.PilesTaken.Value >= #script.Parent:GetChildren() - 2 then
                workspace.REs.extraStuff:FireServer("completeQuest", "CrazedElfCandyCanes420");
            end;

            for _, child in pairs(p5.Parent.Parent:GetChildren()) do
                if child:IsA("BasePart") then
                    child.Transparency = 1;
                    child.CanCollide = false;
                end;
            end;

            p5.Parent.Take:Play();
        end;
    end
};