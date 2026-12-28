    -- ---------------- the undead
    -- Numbers are for two players or so; they shrink or grow with the player count.
    local WAVES = {
        { { "ugho", 10 }, boss = { "ugho", "Gorefang", 700, 8, 1.6 } },
        { { "ugho", 14 }, { "ucry", 3 }, boss = { "ucry", "Skitterqueen", 1100, 10, 1.6 } },
        { { "ugho", 16 }, { "ucry", 5 }, { "uabo", 2 }, boss = { "uabo", "The Stitcher", 1800, 14, 1.5 } },
        { { "ugho", 18 }, { "ucry", 6 }, { "uabo", 3 }, { "umtw", 1 }, boss = { "ugho", "Rotclaw", 2000, 22, 2.0 } },
        { { "ugho", 20 }, { "ucry", 8 }, { "uabo", 4 }, { "umtw", 1 }, boss = { "ucry", "Venomfang", 2200, 20, 1.8 },
            major = { "Ucrl", "Anubrekh the Gatebreaker", 7000, 40, 1.8, "ucry" } },
        { { "ugho", 22 }, { "ucry", 8 }, { "uabo", 4 }, { "umtw", 2 }, boss = { "uabo", "Gutmaw", 3000, 28, 1.6 } },
        { { "ugho", 22 }, { "ucry", 10 }, { "uabo", 6 }, { "umtw", 2 }, boss = { "ucry", "Broodmother", 3400, 30, 1.9 } },
        { { "ugho", 26 }, { "ucry", 12 }, { "uabo", 7 }, { "umtw", 2 }, boss = { "ugho", "Ravager", 3800, 38, 2.2 } },
        { { "ugho", 28 }, { "ucry", 14 }, { "uabo", 8 }, { "umtw", 3 }, boss = { "uabo", "Patchwork Horror", 5000, 45, 1.8 } },
        { { "ugho", 30 }, { "ucry", 14 }, { "uabo", 10 }, { "umtw", 3 }, boss = { "uabo", "The Butcher", 5500, 48, 1.8 },
            major = { "Udea", "Lord Morthis, the Fallen", 16000, 70, 2.0, "uabo" } },
    }

