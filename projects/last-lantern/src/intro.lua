-- Before anyone chooses a hero: a tour of the valley with the theme playing, then a title card saying what
-- the game is and how it is played. Esc skips the tour for everyone. The scene holds every unit that was
-- there when it began, so the fighters it brings on are free to fight, and are taken away afterwards.
Intro = {}
do
    local NARRATOR = "nvl2"
    local HOW = "A co-op adventure for one to four heroes. The fog has taken the Hollowmere valley, and you"
        .. " carry the last Spirit Flame, which holds it back.|n|n"
        .. "|cffffcc00Stay in the light.|r Whoever holds the Spirit Flame bears it in their offhand. Stray and the fog hurts.|n"
        .. "|cffffcc00Move out of marked ground.|r Bosses strike where the circles and black water show.|n"
        .. "|cffffcc00Light the beacons,|r follow the Journal, and take work from the folk of each village.|n"
        .. "|cffffcc00Gear and supplies|r go to your bag. Put draughts on the hot bar to use them quickly.|n"
        .. "|cffffcc00Progress is saved|r on your own computer, for each class.|n|n"
        .. "Keys: |cffffcc00K|r character, |cffffcc00B|r spells, |cffffcc00I|r bag, |cffffcc00L|r camera. Right-click to talk and use."

    -- each stop: where, what is said, and who is fighting there { unit type, dx, dy, on our side }
    local STOPS = {
        { place = "camp", seconds = 7, distance = 2100,
          text = "Emberwatch, the last village of the Hollowmere valley to hold the fog back.  (Esc skips)" },
        { place = "glade", seconds = 7, text = "The roads are not empty. Things walk in the grey that were buried long ago.",
          fight = { { "hfoo", -150, -60, true }, { "hfoo", -150, 90, true }, { "hrif", -300, 0, true },
              { "ngh1", 150, -90 }, { "ngh1", 170, 60 }, { "ngh2", 260, 0 } } },
        { place = "landing", seconds = 7, text = "At Ferry Landing the water gives back its drowned.",
          fight = { { "hfoo", -120, -80, true }, { "hrif", -260, 60, true }, { "nmrl", 140, -90 },
              { "nzom", 160, 60 }, { "nzom", 260, -10 } } },
        { place = "field", seconds = 7, distance = 2100, text = "Emberfast still stands, and every night the dead try its walls.",
          fight = { { "hkni", -200, 0, true }, { "hfoo", -200, 160, true }, { "hfoo", -200, -160, true },
              { "hrif", -380, 60, true }, { "uske", 180, -150 }, { "uske", 190, 0 }, { "uske", 180, 150 },
              { "ugho", 300, -70 }, { "uabo", 340, 90 } } },
        { place = "downs", seconds = 7, text = "In the Barrow Downs an old king will not stay in the ground.",
          fight = { { "hfoo", -140, 0, true }, { "hsor", -300, 80, true }, { "uske", 160, -80 },
              { "uske", 170, 80 }, { "uabo", 300, 0 } } },
        { place = "greyfold", seconds = 7, distance = 2100,
          text = "And far to the north, something vast is turning over in its sleep." },
        { place = "camp", seconds = 6, text = "Four answer the call. One of them must carry the light." },
    }

    local actors = {}

    local function clear()
        for _, u in ipairs(actors) do RemoveUnit(u) end
        actors = {}
    end

    -- nobody falls in a tour: each has health to spare for a few seconds of blows
    local function stage(x, y, list)
        clear()
        local ours, theirs = {}, {}
        for i, a in ipairs(list or {}) do
            local owner = a[4] and Player(10) or Player(PLAYER_NEUTRAL_AGGRESSIVE)
            local u = CreateUnit(owner, FourCC(a[1]), x + a[2], y + a[3], a[4] and 0 or 180)
            BlzSetUnitMaxHP(u, 5000)
            SetWidgetLife(u, 5000)
            actors[i] = u
            if a[4] then ours[#ours + 1] = u else theirs[#theirs + 1] = u end
        end
        for _, u in ipairs(ours) do IssuePointOrder(u, "attack", x + 150, y) end
        for _, u in ipairs(theirs) do IssuePointOrder(u, "attack", x - 150, y) end
    end

    -- game: the quest context. ready(p) is called when that player closes the title card.
    function Intro.start(game, ready)
        local cards = {}
        for _, p in ipairs(game.players) do
            local card = Sheet.panel(0.52, 0.40)
            Sheet.text(card, 0.04, 0.03, 0.44, "|cffffcc00THE LAST LANTERN|r|n|cffa0a0a0version {VERSION}|r")
            Sheet.text(card, 0.04, 0.085, 0.44, HOW)
            local go = Sheet.button(card, 0.12, 0.036, "Choose a hero", function(who)
                if who ~= p then return end
                if GetLocalPlayer() == p then BlzFrameSetVisible(card, false) end
                ready(p)
            end)
            BlzFrameSetPoint(go, FRAMEPOINT_TOPLEFT, card, FRAMEPOINT_TOPLEFT, 0.20, -0.335)
            BlzFrameSetVisible(card, false)      -- not until the tour is over
            cards[#cards + 1] = { owner = p, card = card }
        end

        local shots = {}
        for i, s in ipairs(STOPS) do
            local at = game.places[s.place]
            shots[i] = { x = at[1], y = at[2], portrait = NARRATOR, speaker = "The Last Lantern", text = s.text,
                seconds = s.seconds, distance = s.distance or 1500, cut = true, dy = 250,
                enter = function() stage(at[1], at[2], s.fight) end }
        end
        Cinema.play(shots, function()
            clear()
            for _, c in ipairs(cards) do
                BlzFrameSetVisible(c.card, GetLocalPlayer() == c.owner)
            end
        end)
        Music.scene("theme")
    end
end
