-- Things to find along the road. Each tells a little of who put the beacon out; walking up to one
-- reads it to everyone. J (or -journal) opens a window to read back what has been found. -clue 1 to 6 jumps there (testing).
Lore = {}
do
    local SPOTS = {
        { x = -520, y = -3650, label = "A dead lantern", title = "The first lantern",
          text = "The glass is whole and the oil is full. The wick has been cut, clean and level, too short to take a flame." },
        { x = -1550, y = -1500, label = "Old graves", title = "The keepers' graves",
          text = "Every keeper of the beacons lies here. The last grave is open, newly dug, and empty." },
        { x = 1150, y = -80, label = "A broken stone", title = "The broken stone",
          text = "Old letters, half scraped away: 'WHILE ONE KEEPER TENDS, THE SLEEPER DOES NOT WAKE.'" },
        { x = 3960, y = -180, label = "A torn page", title = "A page from a journal",
          text = "'Tamsin asks me to climb again tonight. The fog does not frighten me. The asking does.'" },
        { x = 360, y = 650, label = "A fallen lantern", title = "The third lantern",
          text = "Cut like the first. Beside it, small bare footprints lead north. None lead back." },
        { x = -520, y = 2900, label = "A keeper's satchel", title = "The last keeper's satchel",
          text = "A knife, its edge black with lamp soot. The name stitched on the strap is Tamsin." },
    }
    local game, found, count = nil, {}, 0
    local ROAD = #SPOTS                 -- the clues on the road; dungeon pages are added after them
    local ENTRIES = 6

    local function read(i)
        local s = SPOTS[i]
        game.say("|cffc8a2ff" .. s.title .. "|r  " .. s.text)
    end

    -- the journal window: found entries on the left, the chosen one's words on the right
    local windows = {}        -- by player id

    local function refresh(w)
        local mine = GetLocalPlayer() == w.owner and not Cinema.running
        BlzFrameSetVisible(w.open, mine and not Gear.covers(GetPlayerId(w.owner)))
        BlzFrameSetVisible(w.panel, mine and w.shown)
        if not w.shown then return end
        local quests = w.tab == "quests"
        local list
        if quests then list = Tasks.list()
        else
            list = {}
            for n, spot in ipairs(SPOTS) do
                if found[n] then
                    list[#list + 1] = { label = spot.label, body = "|cffc8a2ff" .. spot.title .. "|r|n|n" .. spot.text }
                end
            end
        end
        local offset = w.offset or 0
        if offset >= #list then offset = 0 end
        for i = 1, ENTRIES do
            local entry = list[offset + i]
            BlzFrameSetText(w.entries[i], entry and entry.label or "")
            BlzFrameSetEnable(w.entries[i], entry ~= nil)
            BlzFrameSetVisible(w.entries[i], mine and entry ~= nil)
        end
        local shown = list[offset + (w.page or 1)] or list[1]
        BlzFrameSetText(w.body, shown and shown.body
            or (quests and "No quests yet. Look for a |cffffcc00!|r in the village."
                or "Nothing found yet. Walk up to what you see along the road."))
        BlzFrameSetVisible(w.more, mine and #list > ENTRIES)
        BlzFrameSetText(w.total, quests and "|cffffcc00Journal|r  -  quests"
            or "|cffffcc00Journal|r  -  " .. count .. " of " .. #SPOTS .. " finds")
    end

    local function toggle(p)
        local w = windows[GetPlayerId(p)]
        if not w then return end
        w.shown = not w.shown
        if w.shown then
            Sheet.close(GetPlayerId(p))
            Spells.close(GetPlayerId(p))
            Gear.close(GetPlayerId(p))
        end
        refresh(w)
    end

    local function makeWindow(p)
        local w = { owner = p, shown = false, entries = {}, tab = "quests" }
        w.open = Sheet.button(BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), 0.11, 0.03, "Journal (J)", toggle)
        BlzFrameSetAbsPoint(w.open, FRAMEPOINT_TOPLEFT, 0.0, 0.37)
        w.panel = Sheet.panel(0.52, 0.40)
        w.total = Sheet.text(w.panel, 0.035, 0.035, 0.20, "")
        w.more = Sheet.button(w.panel, 0.09, 0.028, "More", function(who)
            if who ~= p then return end
            w.offset = (w.offset or 0) + ENTRIES
            if w.offset >= (w.tab == "quests" and #Tasks.list() or count) then w.offset = 0 end
            w.page = nil
            refresh(w)
        end)
        BlzFrameSetPoint(w.more, FRAMEPOINT_TOPLEFT, w.panel, FRAMEPOINT_TOPLEFT, 0.035, -0.31)
        for k, tab in ipairs({ { "quests", "Quests" }, { "finds", "Finds" } }) do
            local button = Sheet.button(w.panel, 0.09, 0.028, tab[2], function(who)
                if who ~= p then return end
                w.tab, w.page, w.offset = tab[1], nil, 0
                refresh(w)
            end)
            BlzFrameSetPoint(button, FRAMEPOINT_TOPLEFT, w.panel, FRAMEPOINT_TOPLEFT, 0.28 + (k - 1) * 0.095, -0.028)
        end
        for i = 1, ENTRIES do
            w.entries[i] = Sheet.button(w.panel, 0.17, 0.032, "???", function(who)
                if who ~= p then return end
                w.page = i
                refresh(w)
            end)
            BlzFrameSetPoint(w.entries[i], FRAMEPOINT_TOPLEFT, w.panel, FRAMEPOINT_TOPLEFT, 0.03,
                -0.072 - (i - 1) * 0.038)
        end
        w.body = Sheet.text(w.panel, 0.215, 0.075, 0.27, "")
        local close = Sheet.button(w.panel, 0.09, 0.03, "Close", toggle)
        BlzFrameSetPoint(close, FRAMEPOINT_BOTTOM, w.panel, FRAMEPOINT_BOTTOM, 0, 0.022)
        windows[GetPlayerId(p)] = w
        refresh(w)

        local keys = CreateTrigger()
        BlzTriggerRegisterPlayerKeyEvent(keys, p, OSKEY_J, 0, true)
        TriggerAddAction(keys, function() toggle(GetTriggerPlayer()) end)
        local chat = CreateTrigger()
        TriggerRegisterPlayerChatEvent(chat, p, "-journal", true)
        TriggerAddAction(chat, function() toggle(GetTriggerPlayer()) end)
    end

    local function refreshAll()
        for id = 0, 3 do
            if windows[id] then refresh(windows[id]) end
        end
    end

    function Lore.update(id)
        if windows[id] then refresh(windows[id]) end
    end

    function Lore.close(id)
        local w = windows[id]
        if w and w.shown then
            w.shown = false
            refresh(w)
        end
    end

    function Lore.hide()
        for _, w in pairs(windows) do
            w.shown = false
            BlzFrameSetVisible(w.open, false)
            BlzFrameSetVisible(w.panel, false)
        end
    end

    function Lore.start(context)
        game = context
        for _, s in ipairs(SPOTS) do s.tag = game.label(s.x, s.y + 60, "|cffc8a2ff" .. s.label .. "|r") end
        for _, p in ipairs(game.players) do makeWindow(p) end
        for id = 0, 3 do
            local jump = CreateTrigger()
            TriggerRegisterPlayerChatEvent(jump, Player(id), "-clue ", false)
            TriggerAddAction(jump, function()
                local s = SPOTS[S2I(string.sub(GetEventPlayerChatString(), 7))]
                if not s then return end
                for _, h in ipairs(game.party) do SetUnitPosition(h.unit, s.x, s.y - 100) end
            end)
        end
    end

    function Lore.tick()
        refreshAll()
        for i, s in ipairs(SPOTS) do
            if not found[i] then
                for _, h in ipairs(game.party) do
                    if not h.dead and game.near(GetUnitX(h.unit), GetUnitY(h.unit), s.x, s.y, 240) then
                        found[i], count = true, count + 1
                        SetTextTagText(s.tag, "", 0.024)
                        read(i)
                        game.say("Found " .. count .. " of " .. #SPOTS .. ". (J opens your journal)")
                        break
                    end
                end
            end
        end
    end

    -- road clues only: the ending counts these
    function Lore.count()
        local n = 0
        for i = 1, ROAD do
            if found[i] then n = n + 1 end
        end
        return n
    end

    function Lore.add(x, y, label, title, text)
        SPOTS[#SPOTS + 1] = { x = x, y = y, label = label, title = title, text = text,
            tag = game.label(x, y + 60, "|cffc8a2ff" .. label .. "|r") }
    end
    function Lore.knowsKnife() return found[6] == true end
end
