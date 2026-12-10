-- Decompiled with Potassium's decompiler.

return {
    Types = {
        Fish = { "Char", "Cooked Char", "Clownfish", "Cooked Clownfish", "Eel", "Cooked Eel", "Mackerel", "Cooked Mackerel", "Salmon", "Cooked Salmon", "Swordfish", "Cooked Swordfish", "Shark", "Cooked Shark", "Lava Eel", "Lionfish", "Cooked Lava Eel", "Cooked Lionfish" },
        Steak = { "Steak", "Cooked Steak" },
        Ribs = { "Ribs", "Cooked Ribs" }
    },
    ["Seafood Chowder"] = {
        ChefLevel = 1,
        Description = "+140 Hunger",
        Priority = 2,
        Ingredients = { "Fish", "Any", "Any" }
    },
    ["Steak Dinner"] = {
        ChefLevel = 1,
        Description = "+150 Hunger",
        Priority = 3,
        Ingredients = { "Steak", "Any", "Any" }
    },
    ["Pumpkin Soup"] = {
        ChefLevel = 1,
        Description = "Keeps you warm for 2 minutes",
        Priority = 4,
        Ingredients = { "Pumpkin", "Any", "Any" }
    },
    ["BBQ Ribs"] = {
        ChefLevel = 1,
        Description = "Restores lots of hunger and some health",
        Priority = 5,
        Ingredients = { "Ribs", "Any", "Any" }
    },
    ["Carrot Cake"] = {
        ChefLevel = 2,
        Description = "Great night vision for 5 minutes and +40 health",
        Priority = 6,
        Ingredients = { "Cake", "Carrot", "Carrot" }
    },
    ["Jar o\' Jelly"] = {
        ChefLevel = 3,
        Description = "Heal to full health and gain a 5 minute speed boost",
        Priority = 7,
        Ingredients = { "Jellyfish", "Any", "Any" }
    }
};