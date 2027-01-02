-- Buffs and debuffs with their time left, in a row above the panel, for whichever unit is selected.
-- The effects are the script's own, so it keeps their clocks: the game does not report a buff's time.
Buffs = {}
do
    local STEP, SLOTS = 0.1, 8
    local LEFT, BOTTOM, CELL, ICON = 0.22, 0.142, 0.029, 0.027
    local RED = "ReplaceableTextures\\TeamColor\\TeamColor00.blp"
    local GREEN = "ReplaceableTextures\\TeamColor\\TeamColor06.blp"

    local entries, slots = {}, {}

    -- spell gives the name and icon; saves is how often a save is repeated, for effects that allow it.
    -- Returns a function that takes the effect off early.
    function Buffs.add(u, spell, seconds, text, debuff, saves)
        local e = { unit = u, spell = spell, left = seconds, text = text, debuff = debuff, saves = saves }
        entries[#entries + 1] = e
        return function() e.left = 0 end
    end

    local function run()
        for i = #entries, 1, -1 do
            local e = entries[i]
            e.left = e.left - STEP
            if e.left <= 0.001 or not T.alive(e.unit) then table.remove(entries, i) end
        end
    end

    -- the effects on the unit this player has selected, one for each spell, the longest of each
    local function selected()
        local unit
        local mine = Game.byPlayer[GetPlayerId(GetLocalPlayer())]
        for _, e in ipairs(entries) do
            if IsUnitSelected(e.unit, GetLocalPlayer()) then
                if not unit or (mine and e.unit == mine.unit) then unit = e.unit end
            end
        end
        local list, at = {}, {}
        for _, e in ipairs(entries) do
            if e.unit == unit then
                local i = at[e.spell]
                if not i then
                    i = #list + 1
                    at[e.spell] = i
                    list[i] = e
                elseif e.left > list[i].left then
                    list[i] = e
                end
            end
        end
        return list
    end

    local function draw()
        local list = selected()
        for i, s in ipairs(slots) do
            local e = list[i]
            BlzFrameSetVisible(s.border, e ~= nil)
            BlzFrameSetVisible(s.icon, e ~= nil)
            BlzFrameSetVisible(s.clock, e ~= nil)
            BlzFrameSetVisible(s.hover, e ~= nil)
            if e then
                local code = FourCC(e.spell)
                local seconds = math.ceil(e.left - 0.001)
                local about = (e.debuff and "|cffff6060" or "|cff60ff60") .. GetObjectName(code) .. "|r|n" .. e.text
                    .. "|n|cffffcc00" .. tostring(seconds) .. " seconds left|r"
                if e.saves and e.left > e.saves then
                    about = about .. "|n|cffb0b0b0Save again in " .. tostring(math.ceil(math.fmod(e.left, e.saves))) .. "|r"
                end
                BlzFrameSetTexture(s.border, e.debuff and RED or GREEN, 0, true)
                BlzFrameSetTexture(s.icon, BlzGetAbilityIcon(code), 0, true)
                BlzFrameSetText(s.clock, tostring(seconds))
                BlzFrameSetText(s.about, about)
            end
        end
    end

    -- every player makes the same frames; only what is shown differs
    local function frames()
        local ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
        local function put(f, x, y, width, height)
            BlzFrameSetAbsPoint(f, FRAMEPOINT_BOTTOMLEFT, x, y)
            BlzFrameSetSize(f, width, height)
            BlzFrameSetEnable(f, false)
            BlzFrameSetVisible(f, false)
            return f
        end
        for i = 0, SLOTS - 1 do
            local x = LEFT + CELL * i
            local s = {}
            s.border = put(BlzCreateFrameByType("BACKDROP", "tbBuffBorder", ui, "", i), x, BOTTOM, ICON, ICON)
            s.icon = put(BlzCreateFrameByType("BACKDROP", "tbBuffIcon", ui, "", i), x + 0.0015, BOTTOM + 0.0015, ICON - 0.003, ICON - 0.003)
            s.clock = put(BlzCreateFrameByType("TEXT", "tbBuffClock", ui, "", i), x, BOTTOM, ICON, ICON)
            BlzFrameSetTextAlignment(s.clock, TEXT_JUSTIFY_BOTTOM, TEXT_JUSTIFY_CENTER)
            -- only a button feels the mouse; the game shows its box while it is pointed at
            s.hover = put(BlzCreateFrameByType("BUTTON", "tbBuffHover", ui, "", i), x, BOTTOM, ICON, ICON)
            BlzFrameSetEnable(s.hover, true)
            local box = BlzCreateFrameByType("BACKDROP", "tbBuffBox", ui, "", i)
            BlzFrameSetAbsPoint(box, FRAMEPOINT_BOTTOMLEFT, LEFT, BOTTOM + ICON + 0.004)
            BlzFrameSetSize(box, 0.2, 0.068)
            BlzFrameSetTexture(box, "UI\\Widgets\\ToolTips\\Human\\human-tooltip-background.blp", 0, true)
            s.about = BlzCreateFrameByType("TEXT", "tbBuffAbout", box, "", i)
            BlzFrameSetPoint(s.about, FRAMEPOINT_TOPLEFT, box, FRAMEPOINT_TOPLEFT, 0.007, -0.007)
            BlzFrameSetSize(s.about, 0.186, 0.054)
            BlzFrameSetEnable(s.about, false)
            BlzFrameSetTooltip(s.hover, box)
            -- a clicked button keeps the keyboard until it is turned off and on
            local clicked = CreateTrigger()
            BlzTriggerRegisterFrameEvent(clicked, s.hover, FRAMEEVENT_CONTROL_CLICK)
            TriggerAddAction(clicked, function()
                BlzFrameSetEnable(s.hover, false)
                BlzFrameSetEnable(s.hover, true)
            end)
            slots[i + 1] = s
        end
    end

    function Buffs.start()
        frames()
        TimerStart(CreateTimer(), STEP, true, function()
            run()
            draw()
        end)
        -- for testing: -buffs puts some effects on your own hero
        for id = 0, 7 do
            local chat = CreateTrigger()
            TriggerRegisterPlayerChatEvent(chat, Player(id), "-buffs", true)
            TriggerAddAction(chat, function()
                local h = Game.byPlayer[id]
                if not h then return end
                for i, s in ipairs(h.kit.spells) do
                    Buffs.add(h.unit, s.id, 4 + 8 * i, "A test effect.", i == 2, i == 2 and 5 or nil)
                end
            end)
        end
    end
end
