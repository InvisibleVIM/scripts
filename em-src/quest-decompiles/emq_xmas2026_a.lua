-- Decompiled with Potassium's decompiler.

http = game:GetService("HttpService");
tweenservice = game:GetService("TweenService");
runservice = game:GetService("RunService");
step = runservice.RenderStepped;
player = game.Players.LocalPlayer;
lobbyQuestStuff = workspace.Lobby.QuestStuff;
storageQuestStuff = game.ReplicatedStorage.questStuff;
utl = require(storageQuestStuff:WaitForChild("Utl"));
inventory = require(game.ReplicatedStorage.Inventory);
mrandom = math.random;
parentQid = "xmas2026";

return {
    Title = "Candy Cane Craze",
    QuestRequirement = { parentQid, 1 },
    Module = script:WaitForChild("stuff"),

    StartingFunc = function(p1) -- Line: 20, Name: StartingFunc
        local quests = player.Misc.quests;
        local u2 = http:JSONDecode(quests.Value);
        local u3 = u2[parentQid];
        local u4 = lobbyQuestStuff.NPCs:WaitForChild("Crazed Elf"):WaitForChild("NPC").RootPart:FindFirstChildOfClass("ProximityPrompt");

        if u3 and u3[1] >= 2 then
            u4.Enabled = true;
        else
            local u5 = nil;
            u5 = quests:GetPropertyChangedSignal("Value"):Connect(function() -- Line: 30
                -- upvalues: u2 (ref), quests (copy), u3 (ref), u5 (ref), u4 (copy)
                u2 = http:JSONDecode(quests.Value);
                u3 = u2[parentQid];

                if u3 and u3[1] >= 2 then
                    u5:Disconnect();
                    u4.Enabled = true;
                end;
            end);
        end;

        local v6 = ((not p1 or p1[2] ~= -1) and true or false) and lobbyQuestStuff:WaitForChild("Sets"):FindFirstChild("FakeCandyCanePiles");

        if v6 then
            for _, child in pairs(v6:GetChildren()) do
                for _, child2 in pairs(child:GetChildren()) do
                    if child2:IsA("BasePart") then
                        child2.Transparency = 1;
                        child2.CanCollide = false;
                    end;
                end;
            end;
        end;
    end,

    Steps = {
        {
            npc = "Crazed Elf",
            data = "Interaction,bauble,Retrieve Crazed Elf\'s candy canes,1",
            reward = "choice,1",
            hint = "Retrieve Crazed Elf\'s candy canes in the igloo in the Lobby",
            dialogue = {
                start = { "CANDY CANES GONE! GONE CANDY CANES! USED CANDY CANES TO COPE WITH PANIC ISSUES!", "ATE TOO MUCH CANDY CANES?! NO! MAYBE! TOO MUCH PANIC! NEED HELP NOW!", "CANDY CANES LEFT INSIDE IGLOO OVERNIGHT!! IGLOO FROZEN OVER! HELP HELP HELP!" },
                mid = { "RETRIEVE CANDY CANES INSIDE FROZEN IGLOO BOOGALOO!" },
                finish = { "YOU GOT MY CANDY CANES BACK HOORAY!! YOU SMART COOKIE! EVER THANKS!", "NOM NOM NOM!", "YOU CAN HAVE SOME CANE CANDY IF YOU WANTS IT! ENJOY!!" }
            },

            triggerStart = function(p7) -- Line: 76, Name: triggerStart
                if lobbyQuestStuff:FindFirstChild("CrazedElfFXFloor") then
                    lobbyQuestStuff.CrazedElfFXFloor:Destroy();
                end;

                if lobbyQuestStuff:WaitForChild("Sets"):FindFirstChild("IglooIceBlock") then
                    lobbyQuestStuff.Sets.IglooIceBlock.promptInteract.Enabled = true;
                end;

                if p7[1] == 1 and p7[2] ~= 0 then
                    local IglooIceBlock = lobbyQuestStuff:WaitForChild("Sets"):FindFirstChild("IglooIceBlock");
                    local CandyCanePiles = lobbyQuestStuff:WaitForChild("Sets"):FindFirstChild("CandyCanePiles");

                    if IglooIceBlock then
                        IglooIceBlock:Destroy();
                    end;

                    if CandyCanePiles then
                        for _, child in pairs(CandyCanePiles:GetChildren()) do
                            if child:IsA("Model") then
                                for _, child2 in pairs(child:GetChildren()) do
                                    if child2:IsA("BasePart") then
                                        child2.Transparency = 1;
                                        child2.CanCollide = false;
                                    end;
                                end;
                            end;
                        end;
                    end;
                end;
            end,

            trigger = function(p8, p9) -- Line: 103, Name: trigger
                if p9[1] == 1 and p9[2] == -1 then
                    local FakeCandyCanePiles = lobbyQuestStuff:WaitForChild("Sets"):FindFirstChild("FakeCandyCanePiles");

                    if FakeCandyCanePiles then
                        for _, child in pairs(FakeCandyCanePiles:GetChildren()) do
                            local v10 = child;

                            for _, child2 in pairs(child:GetChildren()) do
                                if child2:IsA("BasePart") and child2.Name ~= "effectPart" then
                                    child2.Transparency = 0;
                                    child2.CanCollide = true;
                                end;
                            end;

                            if not p8 then
                                v10.effectPart.Place:Play();

                                for _, child2 in pairs(game.ReplicatedStorage.minigamestuff.AppearParticles:GetChildren()) do
                                    if child2.Name == "Puff" then
                                        local v11 = child2:clone();
                                        v11.Parent = v10.effectPart;
                                        v11:Emit(child2.Rate * 2);
                                        game:GetService("Debris"):AddItem(v11, 1);
                                    end;
                                end;

                                task.wait();
                            end;
                        end;
                    end;

                    lobbyQuestStuff.NPCs:WaitForChild("Crazed Elf"):WaitForChild("NPC").RootPart:FindFirstChildOfClass("ProximityPrompt").Enabled = false;
                end;
            end,

            triggerServerEnd = function(u12, p13, p14) -- Line: 134, Name: triggerServerEnd
                if p14 then
                    local Misc = u12:FindFirstChild("Misc");
                    local v15 = Misc and Misc:FindFirstChild("quests");

                    if v15 then
                        local v16 = http:JSONDecode(v15.Value);
                        local v17 = v16[parentQid];

                        if v17 and (v17[1] == 2 and (v17[2] > -1 and v17[2] < 1)) then
                            v17[2] = v17[2] + 1;
                            v15.Value = http:JSONEncode(v16);
                        end;
                    end;
                else
                    task.delay(1, function() -- Line: 149
                        -- upvalues: u12 (copy)
                        local Misc = u12:FindFirstChild("Misc");
                        local v18 = Misc and Misc:FindFirstChild("quests");

                        if v18 then
                            local v19 = http:JSONDecode(v18.Value);
                            local v20 = v19[parentQid];

                            if v20 and (v20[1] == 2 and (v20[2] > -1 and v20[2] < 1)) then
                                v20[2] = v20[2] + 1;
                                v18.Value = http:JSONEncode(v19);
                            end;
                        end;
                    end);
                end;
            end
        }
    }
};