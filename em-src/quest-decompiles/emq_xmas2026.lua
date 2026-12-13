-- Decompiled with Potassium's decompiler.

http = game:GetService("HttpService");
tweenservice = game:GetService("TweenService");
runservice = game:GetService("RunService");
debris = game:GetService("Debris");
step = runservice.RenderStepped;
player = game.Players.LocalPlayer;
lobbyQuestStuff = workspace.Lobby.QuestStuff;
storageQuestStuff = game.ReplicatedStorage.questStuff;
utl = require(storageQuestStuff:WaitForChild("Utl"));
inventory = require(game.ReplicatedStorage.Inventory);

return {
    Title = "Sprucing Up the Tree",
    LevelRequirement = 0,
    Module = script:WaitForChild("stuff"),

    StartingFunc = function(...) -- Line: 18, Name: StartingFunc
        local NPC = lobbyQuestStuff.NPCs:WaitForChild("Snow Gentleman"):WaitForChild("NPC");
        Instance.new("Animator", NPC);
        NPC.RootPart:FindFirstChildOfClass("ProximityPrompt").Enabled = true;
        localother = workspace.Lobby:WaitForChild("localother");
        task.spawn(function() -- Line: 27
            game:GetService("ContentProvider"):PreloadAsync(script:WaitForChild("stuff"):GetChildren());
        end);
        local u1 = nil;
        local multifunction = script.stuff.multifunction;
        local roomRemote = script.stuff.roomRemote;
        multifunction.OnClientEvent:Connect(function(p2, u3) -- Line: 35
            -- upvalues: u1 (ref), multifunction (copy)
            if p2 ~= "createPortal" then
                if p2 == "clearPortal" and u1 then
                    for _, descendant in pairs(lobbyQuestStuff.Sets:WaitForChild("shopPortal"):GetDescendants()) do
                        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") and descendant.Name ~= "Beam" then
                            descendant.Enabled = false;
                        end;
                    end;

                    for _, descendant in pairs(lobbyQuestStuff.Sets:WaitForChild("icePortal"):GetDescendants()) do
                        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") and descendant.Name ~= "Beam" then
                            descendant.Enabled = false;
                        end;
                    end;
                end;

                return;
            end;

            local v4 = lobbyQuestStuff.Sets:WaitForChild(u3.id .. "Portal");
            u1 = v4;
            local PrimaryPart = v4.PrimaryPart;

            for _, descendant in pairs(v4:GetDescendants()) do
                if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") and descendant.Name ~= "Beam" then
                    descendant.Enabled = true;
                end;
            end;

            local touchpart = v4.touchpart;
            local _ = touchpart.destination.Value;
            PrimaryPart.CFrame:ToObjectSpace(touchpart.CFrame);
            local u5 = nil;
            touchpart.Touched:Connect(function(p6) -- Line: 56
                -- upvalues: u5 (ref), multifunction (ref), u3 (copy)
                if not u5 and (player.Character and p6:IsDescendantOf(player.Character)) then
                    u5 = true;
                    multifunction:FireServer("portal", u3.id);
                    task.wait(1);
                    u5 = false;
                end;
            end);
        end);

        function roomRemote.OnClientInvoke(p7, p8) -- Line: 96
            if p7 == "runRoom" then
                local player_Character = player.Character;
                local tag = p8.tag;

                return require(p8.module)(player, player_Character, tag);
            end;
        end;

        local IceRoom = lobbyQuestStuff:WaitForChild("Sets"):WaitForChild("IceRoom");

        for _, descendant in ipairs(IceRoom:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant.Transparency < 1 then
                descendant:SetAttribute("OriginalTransparency", descendant.Transparency);
                descendant.Transparency = 1;
            end;
        end;

        local WorkshopRoom = lobbyQuestStuff:WaitForChild("Sets"):WaitForChild("WorkshopRoom");

        for _, descendant in ipairs(WorkshopRoom:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant.Transparency < 1 then
                descendant:SetAttribute("OriginalTransparency", descendant.Transparency);
                descendant.Transparency = 1;
            end;
        end;

        local function Minigame(p9) -- Line: 119
            local baubleLocation = p9:WaitForChild("baubleLocation", 10);

            if baubleLocation then
                baubleLocation:WaitForChild("remote").OnClientEvent:Connect(function() -- Line: 123
                    -- upvalues: baubleLocation (copy)
                    baubleLocation.Attachment.glow.Enabled = false;
                    baubleLocation.Attachment.star.Enabled = false;

                    if baubleLocation:FindFirstChild("ffx") then
                        baubleLocation.ffx:Destroy();
                    end;
                end);
            end;
        end;

        workspace.ChildAdded:Connect(function(p10) -- Line: 132
            local u11 = p10.Name == workspace.WorkspaceVals.mname.Value and p10:WaitForChild("baubleLocation", 10);

            if u11 then
                u11:WaitForChild("remote").OnClientEvent:Connect(function() -- Line: 123
                    -- upvalues: u11 (copy)
                    u11.Attachment.glow.Enabled = false;
                    u11.Attachment.star.Enabled = false;

                    if u11:FindFirstChild("ffx") then
                        u11.ffx:Destroy();
                    end;
                end);
            end;
        end);
        local v12 = workspace:FindFirstChild(workspace.WorkspaceVals.mname.Value);
        local u13 = v12 and v12:WaitForChild("baubleLocation", 10);

        if u13 then
            u13:WaitForChild("remote").OnClientEvent:Connect(function() -- Line: 123
                -- upvalues: u13 (copy)
                u13.Attachment.glow.Enabled = false;
                u13.Attachment.star.Enabled = false;

                if u13:FindFirstChild("ffx") then
                    u13.ffx:Destroy();
                end;
            end);
        end;

        local baubles = workspace.Lobby:WaitForChild("baubles");

        for _, v in next, baubles:GetChildren() do
            v.ChildAdded:Connect(function(p14) -- Line: 144
                -- upvalues: v (copy)
                if p14.Name == player.Name then
                    local u15 = game.ReplicatedStorage.Creatures.baubleLocation:Clone();
                    u15.CFrame = v.CFrame;
                    u15.Parent = workspace.Stuff;
                    p14.AncestryChanged:Connect(function(p16, p17) -- Line: 149
                        -- upvalues: u15 (copy)
                        if not p17 then
                            u15:Destroy();
                        end;
                    end);
                end;
            end);
        end;

        local v18 = http:JSONDecode(player.Misc:WaitForChild("quests").Value);
        local BigChristmasTree = lobbyQuestStuff:WaitForChild("Sets"):WaitForChild("BigChristmasTree");

        if not v18[script.Name] or v18[script.Name] and (v18[script.Name][1] < 7 or v18[script.Name][1] == 7 and v18[script.Name][2] ~= -1) then
            BigChristmasTree.Garland1.Transparency = 1;
            BigChristmasTree.Garland2.Transparency = 1;

            for _, child in pairs(BigChristmasTree.Lights:GetChildren()) do
                child.Transparency = 1;
                child.PointLight.Enabled = false;
            end;

            for _, child in pairs(BigChristmasTree.CandyCanes:GetChildren()) do
                child.Transparency = 1;
            end;

            for _, child in pairs(BigChristmasTree.Toys:GetChildren()) do
                child.Transparency = 1;
            end;

            for _, child in pairs(BigChristmasTree.Presents:GetChildren()) do
                for _, child2 in pairs(child:GetChildren()) do
                    child2.Transparency = 1;
                    child2.CanCollide = false;
                end;
            end;

            BigChristmasTree.Star.Transparency = 1;
            BigChristmasTree.Star.CanCollide = false;
            BigChristmasTree.Star.Shine.Enabled = false;
        end;

        for _, child in pairs(BigChristmasTree.Baubles:GetChildren()) do
            child.Transparency = 1;
        end;

        if not v18[script.Name] or v18[script.Name] and (v18[script.Name][1] ~= 7 or v18[script.Name][1] == 7 and v18[script.Name][2] ~= -1) then
            for _, descendant in pairs(lobbyQuestStuff.Sets.shopPortal:GetDescendants()) do
                if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") and descendant.Name ~= "Beam" then
                    descendant.Enabled = false;
                end;
            end;

            for _, descendant in pairs(lobbyQuestStuff.Sets.icePortal:GetDescendants()) do
                if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") and descendant.Name ~= "Beam" then
                    descendant.Enabled = false;
                end;
            end;
        end;
    end,

    Items = {
        itemname = "imageid"
    },
    Steps = {
        {
            npc = "Snow Gentleman",
            data = "ItemChecklist,treedecor,Obtain 3 Tree Decorations in minigames,3",
            reward = "points,150",
            hint = "Play some minigames and find the 3 tree decorations",
            dialogue = {
                start = { "Oh no! This is a Christmas tragedy! Whatever shall we do without the grand tree fully decorated?", "You there, will you please help me get this tree in the festive spirit?", "Splendid! Go retrieve some Christmas tree lights, as well as red and yellow garlands to begin decorating the tree. You can find them within minigames." },
                mid = { "Retrieve the Christmas tree lights, as well as red and yellow garlands within minigames to start the tree decorating." },
                finish = { "Wonderful! I knew you could do it." }
            },

            trigger = function(p19, p20) -- Line: 226, Name: trigger
                if p20[1] > 1 or p20[1] == 1 and p20[2] == -1 then
                    local BigChristmasTree = lobbyQuestStuff:WaitForChild("Sets"):WaitForChild("BigChristmasTree");

                    if p19 then
                        BigChristmasTree.Garland1.Transparency = 0;
                        BigChristmasTree.Garland2.Transparency = 0;
                    else
                        tweenservice:Create(BigChristmasTree.Garland1, TweenInfo.new(0.5), {
                            Transparency = 0
                        }):Play();
                        tweenservice:Create(BigChristmasTree.Garland2, TweenInfo.new(0.5), {
                            Transparency = 0
                        }):Play();
                    end;

                    for _, child in pairs(BigChristmasTree.Lights:GetChildren()) do
                        if p19 then
                            child.Transparency = 0;
                        else
                            tweenservice:Create(child, TweenInfo.new(0.5), {
                                Transparency = 0
                            }):Play();
                        end;

                        child.PointLight.Enabled = true;
                    end;
                end;
            end
        },
        {
            npc = "Snow Gentleman",
            data = "Interaction,bauble,Obtain candy canes from Crazed Elf,1",
            reward = "item,Candy Cane",
            hint = "Talk to Crazed Elf to obtain candy canes",
            dialogue = {
                start = { "The tree is off to a good start! Next we will need some candy canes, but it seems that Crazed Elf over there took all the candy canes that we need.", "Go talk to him and see if you can convince him to let us have some candy canes from his stash." },
                mid = { "Go talk to the Crazed Elf and get some candy canes for the tree." },
                finish = { "Magnificent! Hoping that wasn\'t too much trouble for you." }
            },

            triggerStart = function(p21) -- Line: 264, Name: triggerStart
                if not http:JSONDecode(player.Misc:WaitForChild("quests").Value).xmas2026_a then
                    script.stuff:WaitForChild("CrazedElfFXFloor"):Clone().Parent = lobbyQuestStuff;
                end;
            end,

            trigger = function(p22, p23) -- Line: 271, Name: trigger
                if p23[1] > 2 or p23[1] == 2 and p23[2] == -1 then
                    local BigChristmasTree = lobbyQuestStuff:WaitForChild("Sets"):WaitForChild("BigChristmasTree");

                    for _, child in pairs(BigChristmasTree.CandyCanes:GetChildren()) do
                        if p22 then
                            child.Transparency = 0;
                        else
                            tweenservice:Create(child, TweenInfo.new(0.5), {
                                Transparency = 0
                            }):Play();
                        end;
                    end;
                end;
            end
        },
        {
            npc = "Snow Gentleman",
            data = "Interaction,bauble,Collect 30 Toys in Collection Contention,1",
            reward = "item,Happy Holiday Bird",
            hint = "Collect 30 toys in a single round of Collection Contention",
            dialogue = {
                start = { "A Christmas tree isn\'t a Christmas tree without the presents stowed underneath!", "Go collect 30 toys in the minigame Collection Contention so that we have some presents for the ones on the nice list this year." },
                mid = { "Go collect 30 toys in the minigame Collection Contention." },
                finish = { "Great picks for those toys, I\'m sure they will be loved." }
            },

            triggerStart = function(p24) -- Line: 301, Name: triggerStart
            end,

            trigger = function(p25, p26) -- Line: 304, Name: trigger
                if p26[1] > 3 or p26[1] == 3 and p26[2] == -1 then
                    local BigChristmasTree = lobbyQuestStuff:WaitForChild("Sets"):WaitForChild("BigChristmasTree");

                    for _, child in pairs(BigChristmasTree.Toys:GetChildren()) do
                        if p25 then
                            child.Transparency = 0;
                        else
                            tweenservice:Create(child, TweenInfo.new(0.5), {
                                Transparency = 0
                            }):Play();
                        end;
                    end;

                    for _, child in pairs(BigChristmasTree.Presents:GetChildren()) do
                        for _, child2 in pairs(child:GetChildren()) do
                            if p25 then
                                child2.Transparency = 0;
                            else
                                tweenservice:Create(child2, TweenInfo.new(0.5), {
                                    Transparency = 0
                                }):Play();
                            end;

                            child2.CanCollide = true;
                        end;
                    end;
                end;
            end
        },
        {
            npc = "Snow Gentleman",
            data = "Interaction,Bauble Staff,Pick up the Bauble Staff,1",
            reward = "item,Bauble Staff",
            hint = "Pick up the Bauble Staff near Snow Gentleman",
            dialogue = {
                start = { "Since you have proven yourself capable of completing these tasks, I would like to award you my Bauble Staff." },
                start2 = { "Since you have proven yourself capable of completing these tasks, I would like to award you my Bauble Staff.", "It seems like you already have one from someone else, but you might as well take another." },
                mid = { "It\'s right there, pick it up!" },
                finish = { "Now you are ready to obtain the final decorations for the tree." }
            },

            serverTriggerStart = function(p27, p28, p29) -- Line: 347, Name: serverTriggerStart
                if p28[1] == 4 and p28[2] == 0 then
                    game.ServerStorage.SpawnItem:Fire(p27.Name, "Bauble Staff", "quest", "big", {
                        attachment = nil,
                        position = lobbyQuestStuff.Objects.locater.Position,
                        requirements = {
                            step = 4,
                            max = 1,
                            qid = script.Name
                        }
                    });
                end;
            end,

            alternativeStartCondition = function(p30) -- Line: 353, Name: alternativeStartCondition
                return inventory.get(p30, "Bauble Staff");
            end
        },
        {
            npc = "Snow Gentleman",
            data = "InteractionConditional,bauble,Collect 20 Bauble Charges,20",
            reward = "points,200",
            hint = "Find glowing stars in minigames and use the Bauble Staff to extract Baubles from them",
            dialogue = {
                start = { "Now that you have the staff, you can use it to collect Baubles and charge the portals where the fragments of the tree star reside.", "Have you noticed any glowing stars appearing sometimes? Those are where baubles can be found.", "When you find a glowing star, use the Bauble staff when you\'re near it, and it will extract a bauble.", "Some baubles are more powerful than others and will charge the staff with even more power!", "Gather 20 charges and that should be enough to power both of the portals." },
                mid = { "Found enough Baubles yet?" },
                finish = { "You have enough charges! Yay!" }
            }
        },
        {
            npc = "Snow Gentleman",
            data = "InteractionConditional,sleighCharge,Charge the Portals,2",
            reward = "item,Snowlight",
            hint = "Use the Bauble Staff near the portals to charge them up",
            dialogue = {
                start = { "Now go to the portals by the art hall and charge them using your Bauble Staff. They should need about 10 baubles each to be charged up.", "Once charged up, come talk to me and I\'ll finish activating them, and then they can be entered to obtain the star for the tree." },
                mid = { "Go charge the portals by the art hall." },
                finish = { "Wonderful! I\'ll activate those portals for you." }
            },

            triggerStart = function(p31) -- Line: 395, Name: triggerStart
                local u32 = http:JSONDecode(player.Misc:WaitForChild("quests").Value);

                if u32[script.Name][1] == 6 then
                    if u32[script.Name][2] == -1 or u32[script.Name][2] == 2 then
                        lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.Attachment.Bubble.Enabled = true;
                        lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.Attachment.Bubble.Enabled = true;
                    else
                        task.wait(1);
                        local u33 = http:JSONDecode(u32[script.Name][3]);

                        if u33.shopPortal < 10 then
                            lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.baubleCounter.counter.Enabled = true;
                            lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.baubleCounter.counter.label.Text = 10 - u33.shopPortal;
                        else
                            lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.Attachment.Bubble.Enabled = true;
                        end;

                        if u33.icePortal < 10 then
                            lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.baubleCounter.counter.Enabled = true;
                            lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.baubleCounter.counter.label.Text = 10 - u33.icePortal;
                        else
                            lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.Attachment.Bubble.Enabled = true;
                        end;

                        local function updatePortalCounters() -- Line: 416
                            -- upvalues: u33 (ref), u32 (ref)
                            if u33.shopPortal < 10 then
                                lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.baubleCounter.counter.Enabled = true;
                                lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.baubleCounter.counter.label.Text = 10 - u33.shopPortal;
                                local v34 = lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.ping:Clone();
                                v34.Name = "snd";
                                v34.PlaybackSpeed = 0.7 + u32[script.Name][2] / 2 * 1.1 + (math.random() - 0.5) * 0.05;
                                v34.Playing = true;
                                v34.Parent = lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart;
                                game:GetService("Debris"):AddItem(v34, 2);
                            elseif lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.baubleCounter.counter.Enabled then
                                lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.baubleCounter.counter.Enabled = false;
                                lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.baubleCounter.counter.label.Text = 10;
                                local Sound = Instance.new("Sound");
                                Sound.SoundId = "rbxassetid://3997124966";
                                Sound.PlaybackSpeed = 3;
                                Sound.RollOffMaxDistance = 200;
                                Sound.Playing = true;
                                game:GetService("Debris"):AddItem(Sound, 2);
                                Sound.Parent = lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart;
                                lobbyQuestStuff.Sets:WaitForChild("shopPortal").floorPart.Attachment.Bubble.Enabled = true;
                            end;

                            if u33.icePortal >= 10 then
                                if lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.baubleCounter.counter.Enabled then
                                    lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.baubleCounter.counter.Enabled = false;
                                    lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.baubleCounter.counter.label.Text = 10;
                                    local Sound = Instance.new("Sound");
                                    Sound.SoundId = "rbxassetid://3997124966";
                                    Sound.PlaybackSpeed = 3;
                                    Sound.RollOffMaxDistance = 200;
                                    Sound.Playing = true;
                                    game:GetService("Debris"):AddItem(Sound, 2);
                                    Sound.Parent = lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart;
                                    lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.Attachment.Bubble.Enabled = true;
                                end;

                                return;
                            end;

                            lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.baubleCounter.counter.Enabled = true;
                            lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.baubleCounter.counter.label.Text = 10 - u33.icePortal;
                            local v35 = lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart.ping:Clone();
                            v35.Name = "snd";
                            v35.PlaybackSpeed = 0.7 + u32[script.Name][2] / 2 * 1.1 + (math.random() - 0.5) * 0.05;
                            v35.Playing = true;
                            v35.Parent = lobbyQuestStuff.Sets:WaitForChild("icePortal").floorPart;
                            game:GetService("Debris"):AddItem(v35, 2);
                        end;

                        local u36 = nil;
                        u36 = player.Misc.quests:GetPropertyChangedSignal("Value"):Connect(function() -- Line: 465
                            -- upvalues: u32 (ref), u33 (ref), u36 (ref), updatePortalCounters (copy)
                            u32 = http:JSONDecode(player.Misc.quests.Value);
                            u33 = http:JSONDecode(u32[script.Name][3]);

                            if u32[script.Name][1] == 6 then
                                updatePortalCounters();

                                return;
                            end;

                            u36:Disconnect();
                            u36 = nil;
                        end);
                    end;
                end;
            end,

            serverTriggerStart = function(p37, p38, p39) -- Line: 478, Name: serverTriggerStart
                local v40 = http:JSONDecode(p38[3]);

                if p38[1] == 6 then
                    if not v40.shopPortal then
                        v40.shopPortal = 0;
                    end;

                    if not v40.icePortal then
                        v40.icePortal = 0;
                    end;

                    p38[3] = http:JSONEncode(v40);
                    local v41 = http:JSONDecode(p37.Misc.quests.Value);
                    v41[script.Name] = p38;
                    p37.Misc.quests.Value = http:JSONEncode(v41);
                end;
            end
        },
        {
            npc = "Snow Gentleman",
            data = "ItemChecklist,starfragments,Collect 5 Star Fragments,5",
            reward = "item,Epic Cookie",
            hint = "Collect 5 fragments of the star across the workshop and ice rooms. Travel through the portals to play them.",
            dialogue = {
                start = { "The star for the top of the tree was split into 5 fragments and got lost when it was being put in storage last year.", "One of the fragments was found and I have placed it at the top of the tree for you. The other 4 are inside the portals.", "2 of the fragments are in the Workshop Room, and the other 2 are in the Glacial Caves. I wish you good luck in retrieving them." },
                mid = { "One of the star fragments is on the tree, 2 are in the Workshop Room, and the other 2 are in the Glacial Caves. Go find them all." },
                finish = { "This is magnificent! The star is whole again!" }
            },

            trigger = function(p42, p43) -- Line: 512, Name: trigger
                local BigChristmasTree = lobbyQuestStuff:WaitForChild("Sets"):WaitForChild("BigChristmasTree");
                local PrizePresent = lobbyQuestStuff:WaitForChild("Sets"):WaitForChild("PrizePresent");
                local sackcharge26 = player.Misc.sackcharge26;
                local sackitems26 = player.Misc.sackitems26;
                local items = require(PrizePresent.items);
                local NextItem = items.getNextItem(player, sackitems26.Value);

                if p42 then
                    if NextItem then
                        PrizePresent.Sides.Front:PivotTo(PrizePresent.Sides.Front:GetPivot() * CFrame.Angles(math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.X), math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.Y), (math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.Z))));
                        PrizePresent.Sides.Front.OpenOrientation.Value = Vector3.new(PrizePresent.Sides.Front.OpenOrientation.Value.X * -1, PrizePresent.Sides.Front.OpenOrientation.Value.Y * -1, PrizePresent.Sides.Front.OpenOrientation.Value.Z * -1);
                        PrizePresent.Ribbons.Front:PivotTo(PrizePresent.Ribbons.Front:GetPivot() * CFrame.Angles(math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.X), math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.Y), (math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.Z))));
                        PrizePresent.Ribbons.Front.OpenOrientation.Value = Vector3.new(PrizePresent.Ribbons.Front.OpenOrientation.Value.X * -1, PrizePresent.Ribbons.Front.OpenOrientation.Value.Y * -1, PrizePresent.Ribbons.Front.OpenOrientation.Value.Z * -1);
                        PrizePresent.BoxCollision.effect.Enabled = true;
                    end;
                else
                    task.spawn(function() -- Line: 522
                        -- upvalues: PrizePresent (copy), PrizePresent (copy)
                        local function easeOutCubic(p44: number) -- Line: 523
                            return 1 - math.pow(1 - p44, 3);
                        end;

                        coroutine.wrap(function() -- Line: 527
                            -- upvalues: PrizePresent (ref)
                            local Pivot = PrizePresent.Sides.Front:GetPivot();
                            local Pivot2 = PrizePresent.Ribbons.Front:GetPivot();
                            local v45 = Pivot * CFrame.Angles(math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.X), math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.Y), (math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.Z)));
                            local v46 = Pivot2 * CFrame.Angles(math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.X), math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.Y), (math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.Z)));
                            local u47 = 0;

                            while u47 < 0.5833333333333334 do
                                local math_clamp_ret = math.clamp(u47 / 35 * 60, 0, 1);
                                local u48 = nil;
                                u48 = game:GetService("RunService").Heartbeat:Connect(function(p49) -- Line: 540
                                    -- upvalues: u47 (ref), PrizePresent (ref), Pivot (copy), math_clamp_ret (copy), Pivot2 (copy), u48 (ref)
                                    u47 = u47 + p49;
                                    local Front = PrizePresent.Sides.Front;
                                    local CFrame_Angles = CFrame.Angles;
                                    local v50 = PrizePresent.Sides.Front.OpenOrientation.Value.X * (1 - math.pow(1 - math_clamp_ret, 3));
                                    local math_rad_ret = math.rad(v50);
                                    local v51 = PrizePresent.Sides.Front.OpenOrientation.Value.Y * (1 - math.pow(1 - math_clamp_ret, 3));
                                    local math_rad_ret2 = math.rad(v51);
                                    local v52 = PrizePresent.Sides.Front.OpenOrientation.Value.Z * (1 - math.pow(1 - math_clamp_ret, 3));
                                    Front:PivotTo(Pivot * CFrame_Angles(math_rad_ret, math_rad_ret2, (math.rad(v52))));
                                    local Front2 = PrizePresent.Ribbons.Front;
                                    local CFrame_Angles2 = CFrame.Angles;
                                    local v53 = PrizePresent.Ribbons.Front.OpenOrientation.Value.X * (1 - math.pow(1 - math_clamp_ret, 3));
                                    local math_rad_ret3 = math.rad(v53);
                                    local v54 = PrizePresent.Ribbons.Front.OpenOrientation.Value.Y * (1 - math.pow(1 - math_clamp_ret, 3));
                                    local math_rad_ret4 = math.rad(v54);
                                    local v55 = PrizePresent.Ribbons.Front.OpenOrientation.Value.Z * (1 - math.pow(1 - math_clamp_ret, 3));
                                    Front2:PivotTo(Pivot2 * CFrame_Angles2(math_rad_ret3, math_rad_ret4, (math.rad(v55))));
                                    u48:Disconnect();
                                end);
                                task.wait();
                            end;

                            PrizePresent.Sides.Front:PivotTo(v45);
                            PrizePresent.Ribbons.Front:PivotTo(v46);
                        end)();
                        PrizePresent.BoxCollision.effect.Enabled = true;
                        local Sound = Instance.new("Sound");
                        Sound.SoundId = "rbxassetid://3997124966";
                        Sound.PlaybackSpeed = 3;
                        Sound.RollOffMaxDistance = 200;
                        Sound.Playing = true;
                        Sound.Parent = PrizePresent.PrimaryPart;
                        game:GetService("Debris"):AddItem(Sound, 2);
                    end);
                end;

                if NextItem then
                    PrizePresent.PrimaryPart.baubleCounter.counter.Enabled = sackitems26.Value >= 0;
                    PrizePresent.PrimaryPart.baubleCounter.counter.label.Text = NextItem[2] == 2500 and "???" or NextItem[2] - sackcharge26.Value;

                    local function updateGift() -- Line: 577
                        -- upvalues: NextItem (ref), items (copy), sackitems26 (copy), sackcharge26 (copy), PrizePresent (copy), PrizePresent (copy), BigChristmasTree (copy)
                        NextItem = items.getNextItem(player, sackitems26.Value);

                        if NextItem and (sackcharge26.Value ~= NextItem[2] and sackitems26.Value >= 0) then
                            PrizePresent.PrimaryPart.itemPoint.counter.Enabled = sackitems26.Value >= 0;
                            PrizePresent.PrimaryPart.itemPoint.VFX.Enabled = sackitems26.Value >= 0;

                            if NextItem then
                                local v56 = workspace.WorkspaceVals.catalog[NextItem[1]];
                                PrizePresent.PrimaryPart.itemPoint.counter.Enabled = true;
                                local title = PrizePresent.PrimaryPart.itemPoint.counter:FindFirstChild("title");

                                if title then
                                    title:Destroy();
                                end;

                                if NextItem[1] == "Baubillionaire" then
                                    PrizePresent.PrimaryPart.itemPoint.counter.ImageLabel.Image = "";
                                    PrizePresent.PrimaryPart.itemPoint.counter.label.Visible = true;
                                elseif v56.cat.Value == "title" then
                                    PrizePresent.PrimaryPart.itemPoint.counter.ImageLabel.Image = "";
                                    PrizePresent.PrimaryPart.itemPoint.counter.label.Visible = false;
                                    game.ReplicatedStorage.titles[NextItem[1]].title:Clone().Parent = PrizePresent.PrimaryPart.itemPoint.counter;
                                    PrizePresent.PrimaryPart.itemPoint.counter.title.Size = UDim2.new(0.5, 0, 0.5, 0);
                                    PrizePresent.PrimaryPart.itemPoint.counter.title.Position = UDim2.new(0.5, 0, 0.5, 0);

                                    if NextItem[1] == "Gingerbread" or NextItem[1] == "Peppermint" then
                                        PrizePresent.PrimaryPart.itemPoint.counter.title.AnchorPoint = Vector2.new(0.5, 1);
                                    else
                                        PrizePresent.PrimaryPart.itemPoint.counter.title.AnchorPoint = Vector2.new(0.5, 0.5);
                                    end;
                                else
                                    PrizePresent.PrimaryPart.itemPoint.counter.ImageLabel.Image = "rbxassetid://" .. v56.pic.Value;
                                    PrizePresent.PrimaryPart.itemPoint.counter.label.Visible = false;
                                end;

                                PrizePresent.PrimaryPart.baubleCounter.counter.label.Text = NextItem[2] == 2500 and "???" or NextItem[2] - sackcharge26.Value;
                                local v57 = PrizePresent.PrimaryPart.ping:Clone();
                                v57.Name = "snd";
                                v57.PlaybackSpeed = 0.7 + sackcharge26.Value / NextItem[2] * 1.1 + (math.random() - 0.5) * 0.05;
                                v57.Playing = true;
                                v57.Parent = PrizePresent.PrimaryPart;
                                game:GetService("Debris"):AddItem(v57, 2);
                                PrizePresent.PrimaryPart.baubleCounter.counter.Enabled = true;
                                local Children = BigChristmasTree:WaitForChild("Baubles"):GetChildren();
                                local math_ceil_ret = math.ceil(sackcharge26.Value / NextItem[2] * #Children);

                                for i = 1, #Children - 1 do
                                    local math_random_ret = math.random(i, #Children);
                                    local v58 = Children[i];
                                    Children[i] = Children[math_random_ret];
                                    Children[math_random_ret] = v58;
                                    local _ = i;
                                end;

                                local v59 = 0;
                                local v60 = {};

                                if math_ceil_ret > 0 then
                                    table.insert(v60, "blueBauble");
                                end;

                                if math_ceil_ret > 5 then
                                    table.insert(v60, "redBauble");
                                end;

                                if math_ceil_ret > 10 then
                                    table.insert(v60, "goldBauble");
                                end;

                                if math_ceil_ret > 10 then
                                    math_ceil_ret = math_ceil_ret - 10;
                                elseif math_ceil_ret > 5 then
                                    math_ceil_ret = math_ceil_ret - 5;
                                end;

                                for _, v in pairs(Children) do
                                    if table.find(v60, v.Name) then
                                        if v.Name == v60[#v60] and v59 < math_ceil_ret then
                                            v59 = v59 + 1;

                                            if v.Transparency ~= 0 then
                                                v.Transparency = 0;
                                                v.Attachment.fx:Emit(50);
                                            end;
                                        elseif v.Name ~= v60[#v60] and v.Transparency ~= 0 then
                                            v.Transparency = 0;
                                            v.Attachment.fx:Emit(50);
                                        end;
                                    else
                                        v.Transparency = 1;
                                    end;
                                end;
                            end;

                            PrizePresent.PrimaryPart.itemPoint.counter.Enabled = NextItem ~= nil;

                            return;
                        end;

                        PrizePresent.PrimaryPart.baubleCounter.counter.Enabled = false;

                        if sackitems26.Value < 0 then
                            local Sound = Instance.new("Sound");
                            Sound.SoundId = "rbxassetid://3997124966";
                            Sound.PlaybackSpeed = 3;
                            Sound.RollOffMaxDistance = 200;
                            Sound.Playing = true;
                            Sound.Parent = PrizePresent.PrimaryPart;
                            game:GetService("Debris"):AddItem(Sound, 2);
                            PrizePresent.PrimaryPart.itemPoint.fx:Emit(50);
                            PrizePresent.PrimaryPart.itemPoint.Bubble:Emit(5);

                            if not NextItem then
                                PrizePresent.BoxCollision.effect.Enabled = false;

                                local function _(p61: number) -- Line: 593
                                    return 1 - math.pow(1 - p61, 3);
                                end;

                                coroutine.wrap(function() -- Line: 597
                                    -- upvalues: PrizePresent (ref)
                                    local Pivot = PrizePresent.Sides.Front:GetPivot();
                                    local Pivot2 = PrizePresent.Ribbons.Front:GetPivot();
                                    local v62 = Pivot * CFrame.Angles(math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.X), math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.Y), (math.rad(PrizePresent.Sides.Front.OpenOrientation.Value.Z)));
                                    local v63 = Pivot2 * CFrame.Angles(math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.X), math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.Y), (math.rad(PrizePresent.Ribbons.Front.OpenOrientation.Value.Z)));
                                    local u64 = 0;

                                    while u64 < 0.5833333333333334 do
                                        local math_clamp_ret = math.clamp(u64 / 35 * 60, 0, 1);
                                        local u65 = nil;
                                        u65 = game:GetService("RunService").Heartbeat:Connect(function(p66) -- Line: 613
                                            -- upvalues: u64 (ref), PrizePresent (ref), Pivot (copy), math_clamp_ret (copy), Pivot2 (copy), u65 (ref)
                                            u64 = u64 + p66;
                                            local Front = PrizePresent.Sides.Front;
                                            local CFrame_Angles = CFrame.Angles;
                                            local v67 = PrizePresent.Sides.Front.OpenOrientation.Value.X * (1 - math.pow(1 - math_clamp_ret, 3));
                                            local math_rad_ret = math.rad(v67);
                                            local v68 = PrizePresent.Sides.Front.OpenOrientation.Value.Y * (1 - math.pow(1 - math_clamp_ret, 3));
                                            local math_rad_ret2 = math.rad(v68);
                                            local v69 = PrizePresent.Sides.Front.OpenOrientation.Value.Z * (1 - math.pow(1 - math_clamp_ret, 3));
                                            Front:PivotTo(Pivot * CFrame_Angles(math_rad_ret, math_rad_ret2, (math.rad(v69))));
                                            local Front2 = PrizePresent.Ribbons.Front;
                                            local CFrame_Angles2 = CFrame.Angles;
                                            local v70 = PrizePresent.Ribbons.Front.OpenOrientation.Value.X * (1 - math.pow(1 - math_clamp_ret, 3));
                                            local math_rad_ret3 = math.rad(v70);
                                            local v71 = PrizePresent.Ribbons.Front.OpenOrientation.Value.Y * (1 - math.pow(1 - math_clamp_ret, 3));
                                            local math_rad_ret4 = math.rad(v71);
                                            local v72 = PrizePresent.Ribbons.Front.OpenOrientation.Value.Z * (1 - math.pow(1 - math_clamp_ret, 3));
                                            Front2:PivotTo(Pivot2 * CFrame_Angles2(math_rad_ret3, math_rad_ret4, (math.rad(v72))));
                                            u65:Disconnect();
                                        end);
                                        task.wait();
                                    end;

                                    PrizePresent.Sides.Front:PivotTo(v62);
                                    PrizePresent.Ribbons.Front:PivotTo(v63);
                                end)();
                            end;
                        end;

                        PrizePresent.PrimaryPart.itemPoint.counter.Enabled = sackitems26.Value >= 0;
                        PrizePresent.PrimaryPart.itemPoint.VFX.Enabled = sackitems26.Value >= 0;
                    end;

                    updateGift();
                    sackcharge26:GetPropertyChangedSignal("Value"):Connect(function() -- Line: 714
                        -- upvalues: updateGift (copy)
                        updateGift();
                    end);
                end;

                if p43[1] > 7 or p43[1] == 7 and p43[2] == -1 then
                    BigChristmasTree.Star.Transparency = 0;
                    BigChristmasTree.Star.CanCollide = true;
                    BigChristmasTree.Star.Shine.Enabled = true;

                    if not p42 then
                        BigChristmasTree.Star.Attachment.Bubble:Emit(5);
                    end;
                end;
            end,

            serverTriggerStart = function(p73, p74, p75) -- Line: 727, Name: serverTriggerStart
                if p74[1] > 7 or p74[1] == 7 and p74[2] ~= -1 then
                    task.wait();
                    script.stuff.spawnPortal:Fire(p73, "create", "shop");
                    script.stuff.spawnPortal:Fire(p73, "create", "ice");
                    local starLocs = lobbyQuestStuff.Objects.starLocs;
                    local v76 = http:JSONDecode(p74[3]);

                    if p74[2] > -1 and p74[2] < 5 then
                        for i, v in ipairs(v76) do
                            if not v.Completed then
                                game.ServerStorage.SpawnItem:Fire(p73.Name, "StarFragment" .. i, "checklist", "big", {
                                    attachment = nil,
                                    position = starLocs["l" .. i].Position,
                                    endpos = starLocs["l" .. i].Position,
                                    requirements = {
                                        step = 7,
                                        max = 5,
                                        qid = script.Name,
                                        iid = i
                                    }
                                });
                            end;
                        end;
                    end;
                end;
            end,

            triggerServerEnd = function(p77, p78, p79) -- Line: 743, Name: triggerServerEnd
            end
        },
        {
            npc = "Snow Gentleman",
            data = "InteractionConditional,bauble,Charge 5 baubles onto the Christmas tree,1",
            reward = "choice,1",
            hint = "Collect 5 baubles and charge them onto the Christmas tree for a reward from the Prize Present",
            dialogue = {
                start = { "The tree looks so great this year! Thank you for your help. But a Christmas tree isn\'t complete without some baubles!", "Go collect some more baubles in minigames, and use your Bauble Staff on the Christmas tree to hang them.", "The more baubles you hang on the tree, the more rewards you will get from the Prize Present behind me. Go collect 5 baubles to collect the first prize." },
                mid = { "Found enough Baubles yet?" },
                finish = { "Splendid! I hope you had some fun decorating the tree, and thank you so much for your help.", "Keep charging the Christmas tree with baubles for more prizes from the Prize Present as you please.", "If you need some more baubles quickly, that Elf behind me seems to be giving out quests every day in exchange for baubles and other rewards.", "Merry Christmas!" }
            },

            trigger = function(p80, p81) -- Line: 768, Name: trigger
                if p81[1] == 8 and p81[2] == -1 then
                    lobbyQuestStuff.NPCs:WaitForChild("Snow Gentleman"):WaitForChild("NPC").RootPart:FindFirstChildOfClass("ProximityPrompt").Enabled = false;
                end;
            end
        }
    }
};