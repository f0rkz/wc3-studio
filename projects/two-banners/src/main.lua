
-- Setting the world up: alliances, the capitals and towns, then everything else.
do
    local function build(id, x, y)
        local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(id), x, y, 270)
        UnitAddAbility(u, FourCC("Avul"))
        return u
    end

    local function label(text, x, y)
        local t = CreateTextTag()
        SetTextTagText(t, text, 0.04)
        SetTextTagPos(t, x - 120, y, 120)
        SetTextTagPermanent(t, true)
    end

    -- capital: keep, then each building with where it stands from the middle
    local CAPITAL = {
        { { "hcas", 0, 500 }, { "halt", -700, 300 }, { "hbar", 700, 300 }, { "hbla", -750, -300 }, { "harm", 750, -300 },
            { "hgtw", -450, -800 }, { "hgtw", 450, -800 }, { "hgtw", -950, 750 }, { "hgtw", 950, 750 }, { "hhou", -350, 900 }, { "hhou", 350, 900 } },
        { { "ofrt", 0, 500 }, { "oalt", -700, 300 }, { "obar", 700, 300 }, { "ofor", -750, -300 }, { "ostr", 750, -300 },
            { "owtw", -450, -800 }, { "owtw", 450, -800 }, { "owtw", -950, 750 }, { "owtw", 950, 750 }, { "otrb", -350, 900 }, { "otrb", 350, 900 } },
    }
    local TOWN = {
        { { "htow", 0, 650 }, { "hhou", -550, 250 }, { "hhou", 550, 250 }, { "hwtw", 700, -350 } },
        { { "ogre", 0, 650 }, { "otrb", -550, 250 }, { "otrb", 550, 250 }, { "owtw", 700, -350 } },
    }
    local NAMES = {
        { "Highcrown", "Eagle's Rest", "Millbrook", "Stonewatch", "Ambergate", "Frosthollow", "Pinecrest", "Kingsford", "Southmere" },
        { "Gorehold", "Sunscar", "Drumrock", "Redfang", "Dustmoot", "Ashmaw", "Thornpit", "Bloodwell", "Boar's Hollow" },
    }

    local function world()
        for a = 0, 7 do
            for b = 0, 7 do
                if a ~= b and T.side(Player(a)) == T.side(Player(b)) then
                    SetPlayerAlliance(Player(a), Player(b), ALLIANCE_PASSIVE, true)
                    SetPlayerAlliance(Player(a), Player(b), ALLIANCE_HELP_RESPONSE, true)
                    SetPlayerAlliance(Player(a), Player(b), ALLIANCE_SHARED_VISION, true)
                end
            end
        end
        FogMaskEnable(false)
        SetTimeOfDay(12)
        SuspendTimeOfDay(true)
        for side, names in ipairs(NAMES) do
            for i, name in ipairs(names) do
                local p = LAYOUT.places[name]
                for _, b in ipairs((i == 1 and CAPITAL or TOWN)[side]) do build(b[1], p[1] + b[2], p[2] + b[3]) end
                label(name, p[1], p[2])
            end
        end
        for _, name in ipairs({ "North keep", "South keep", "The Pit" }) do
            local p = LAYOUT.places[name]
            label(name, p[1], p[2])
        end
    end

    local original = InitBlizzard
    function InitBlizzard()
        original()
        TimerStart(CreateTimer(), 0.5, false, function()
            DestroyTimer(GetExpiredTimer())
            world()
            Dice.start()
            Buffs.start()
            Spells.start()
            Quests.start()
            Creatures.start()
            Heroes.start()
        end)
    end
end
