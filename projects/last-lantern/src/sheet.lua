-- Character sheet: a window per player, and attribute points spent on the player's hero.
-- Frames are made for every player on every machine and only shown to their owner, and clicks and
-- keys arrive for everyone, so the stat changes stay in step.
Sheet = {}
do
    local PER_LEVEL, START_POINTS = 2, 2
    local ATTRIBUTES = {
        { key = "str", name = "Might", about = "+3 Strength: health and regeneration" },
        { key = "agi", name = "Finesse", about = "+3 Agility: armour and attack speed" },
        { key = "int", name = "Insight", about = "+3 Intelligence: mana" },
        { key = "resolve", name = "Resolve", about = "In fog: 1 second more grace, 2 less harm" },
    }
    local windows = {}        -- by player id

    local function text(panel, x, y, width, value)
        local f = BlzCreateFrameByType("TEXT", "SheetText", panel, "", 0)
        BlzFrameSetPoint(f, FRAMEPOINT_TOPLEFT, panel, FRAMEPOINT_TOPLEFT, x, -y)
        BlzFrameSetSize(f, width, 0)
        BlzFrameSetEnable(f, false)
        BlzFrameSetText(f, value)
        return f
    end

    -- A click leaves the keyboard on the button; switching it off and on hands the keys back.
    local function button(parent, width, height, value, action)
        local f = BlzCreateFrame("ScriptDialogButton", parent, 0, 0)
        BlzFrameSetSize(f, width, height)
        BlzFrameSetText(f, value)
        local t = CreateTrigger()
        BlzTriggerRegisterFrameEvent(t, f, FRAMEEVENT_CONTROL_CLICK)
        TriggerAddAction(t, function()
            BlzFrameSetEnable(f, false)
            BlzFrameSetEnable(f, true)
            action(GetTriggerPlayer())
        end)
        return f
    end

    local function panel(width, height)
        local f = BlzCreateFrame("EscMenuBackdrop", BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), 0, 0)
        BlzFrameSetSize(f, width, height)
        BlzFrameSetAbsPoint(f, FRAMEPOINT_CENTER, 0.4, 0.36)
        -- the game's border is see-through in the middle; made first so the text lies on top
        local fill = BlzCreateFrameByType("BACKDROP", "SheetFill", f, "", 0)
        BlzFrameSetPoint(fill, FRAMEPOINT_TOPLEFT, f, FRAMEPOINT_TOPLEFT, 0.012, -0.012)
        BlzFrameSetPoint(fill, FRAMEPOINT_BOTTOMRIGHT, f, FRAMEPOINT_BOTTOMRIGHT, -0.012, 0.012)
        BlzFrameSetTexture(fill, "Textures\\Black32.blp", 0, true)
        BlzFrameSetAlpha(fill, 225)
        return f
    end

    local function refresh(w)
        local h = w.hero
        if not h then return end
        local mine = GetLocalPlayer() == w.owner
        BlzFrameSetVisible(w.open, mine and not Cinema.running and not Gear.covers(GetPlayerId(w.owner)))
        BlzFrameSetVisible(w.panel, mine and w.shown and not Cinema.running)
        BlzFrameSetText(w.open, h.points > 0 and "|cffffcc00Character (K) +|r" or "Character (K)")
        if not w.shown then return end
        local u = h.unit
        BlzFrameSetText(w.title, "|cffffcc00" .. GetHeroProperName(u) .. "|r  -  level "
            .. GetHeroLevel(u) .. " " .. GetUnitName(u))
        BlzFrameSetText(w.stats, "Strength " .. GetHeroStr(u, true)
            .. "    Agility " .. GetHeroAgi(u, true)
            .. "    Intelligence " .. GetHeroInt(u, true)
            .. "|nHealth " .. math.floor(GetUnitState(u, UNIT_STATE_MAX_LIFE))
            .. "    Mana " .. math.floor(GetUnitState(u, UNIT_STATE_MAX_MANA)))
        BlzFrameSetText(w.points, "Points to spend: " .. h.points .. "     " .. Dice.describe(h))
        for i, a in ipairs(ATTRIBUTES) do
            BlzFrameSetText(w.rows[i], "|cffffcc00" .. a.name .. "  " .. h.spent[a.key] .. "|r|n" .. a.about)
            BlzFrameSetVisible(w.plus[i], h.points > 0)
        end
    end

    local function spend(w, key)
        local h = w.hero
        if not h or h.points < 1 then return end
        h.points = h.points - 1
        h.spent[key] = h.spent[key] + 1
        local u = h.unit
        if key == "str" then SetHeroStr(u, GetHeroStr(u, false) + 3, true)
        elseif key == "agi" then SetHeroAgi(u, GetHeroAgi(u, false) + 3, true)
        elseif key == "int" then SetHeroInt(u, GetHeroInt(u, false) + 3, true) end
        refresh(w)
    end

    local function toggle(p)
        local w = windows[GetPlayerId(p)]
        if not w then return end
        w.shown = not w.shown
        if w.shown then
            Spells.close(GetPlayerId(p))
            Gear.close(GetPlayerId(p))
            Lore.close(GetPlayerId(p))
        end
        refresh(w)
    end

    -- the spellbook shares the look, the selected hero and the screen space
    Sheet.text, Sheet.button, Sheet.panel = text, button, panel
    function Sheet.current(id)
        return windows[id] and windows[id].hero
    end

    function Sheet.update(id)
        if windows[id] then refresh(windows[id]) end
    end

    function Sheet.close(id)
        local w = windows[id]
        if w and w.shown then
            w.shown = false
            refresh(w)
        end
    end

    local function makeWindow(p)
        local root = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
        local w = { owner = p, shown = false, rows = {}, plus = {} }
        w.open = button(root, 0.11, 0.03, "Character (K)", toggle)
        BlzFrameSetAbsPoint(w.open, FRAMEPOINT_TOPLEFT, 0.0, 0.44)
        w.panel = panel(0.36, 0.34)
        w.title = text(w.panel, 0.035, 0.035, 0.29, "")
        w.stats = text(w.panel, 0.035, 0.062, 0.29, "")
        w.points = text(w.panel, 0.035, 0.103, 0.29, "")
        for i, a in ipairs(ATTRIBUTES) do
            local y = 0.130 + (i - 1) * 0.037
            w.rows[i] = text(w.panel, 0.035, y, 0.25, "")
            w.plus[i] = button(w.panel, 0.032, 0.032, "+", function() spend(w, a.key) end)
            BlzFrameSetPoint(w.plus[i], FRAMEPOINT_TOPRIGHT, w.panel, FRAMEPOINT_TOPRIGHT, -0.035, -y)
        end
        local close = button(w.panel, 0.09, 0.03, "Close", toggle)
        BlzFrameSetPoint(close, FRAMEPOINT_BOTTOM, w.panel, FRAMEPOINT_BOTTOM, 0, 0.025)
        BlzFrameSetVisible(w.open, false)
        BlzFrameSetVisible(w.panel, false)
        windows[GetPlayerId(p)] = w

        local keys = CreateTrigger()
        BlzTriggerRegisterPlayerKeyEvent(keys, p, OSKEY_K, 0, true)
        TriggerAddAction(keys, function() toggle(GetTriggerPlayer()) end)
        local chat = CreateTrigger()
        TriggerRegisterPlayerChatEvent(chat, p, "-sheet", true)
        TriggerAddAction(chat, function() toggle(GetTriggerPlayer()) end)
    end

    -- A new hero: the window shows the player's first one until they select another of theirs.
    function Sheet.add(h)
        h.points, h.level, h.spent = START_POINTS, GetHeroLevel(h.unit), {}
        for _, a in ipairs(ATTRIBUTES) do h.spent[a.key] = 0 end
        local id = GetPlayerId(h.owner)
        if not windows[id] then makeWindow(h.owner) end
        local w = windows[id]
        w.hero = w.hero or h
        local t = CreateTrigger()
        TriggerRegisterUnitEvent(t, h.unit, EVENT_UNIT_SELECTED)
        TriggerAddAction(t, function()
            local w = windows[GetPlayerId(h.owner)]
            if w and GetTriggerPlayer() == h.owner then
                w.hero = h
                refresh(w)
            end
        end)
        refresh(w)
    end

    -- Called every tick: hands out points for new levels and keeps open windows current.
    function Sheet.tick(party)
        for _, h in ipairs(party) do
            local level = GetHeroLevel(h.unit)
            if level > h.level then
                h.points = h.points + PER_LEVEL * (level - h.level)
                h.level = level
                Notice.tell(h.owner, "|cffffcc00" .. Names.of(h.unit)
                    .. " reached level " .. level .. ". Press K to spend your points.|r")
            end
        end
        for id = 0, 3 do
            if windows[id] then refresh(windows[id]) end
        end
    end

    function Sheet.hide()
        for _, w in pairs(windows) do
            w.shown = false
            BlzFrameSetVisible(w.open, false)
            BlzFrameSetVisible(w.panel, false)
        end
    end
end
