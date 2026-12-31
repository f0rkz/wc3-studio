-- Inns: every town can have one. A hero at the door is offered a full rest: health and mana back,
-- cooldowns cleared, and Well Rested for a while (+1 to attack rolls and spell saves).
Inn = {}
do
    local REACH, RESTED = 260, 600      -- seconds of Well Rested
    local game
    local inns, windows = {}, {}

    local function close(w)
        w.inn = nil
        BlzFrameSetVisible(w.panel, false)
    end

    local function rest(p)
        for _, h in ipairs(game.party) do
            if h.owner == p and not h.dead then
                local u = h.unit
                SetUnitState(u, UNIT_STATE_LIFE, GetUnitState(u, UNIT_STATE_MAX_LIFE))
                SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MAX_MANA))
                UnitResetCooldown(u)
                Dice.set(u, "rested", true, RESTED)
            end
        end
        local w = windows[GetPlayerId(p)]
        w.told = false
        TimerStart(w.timer, RESTED, false, function()
            Notice.tell(p, "Your rest has worn off. The inn will take you again.")
        end)
        Notice.tell(p, "|cffffcc00You sleep soundly and wake restored. Well Rested: "
            .. "+1 to attack rolls and spell saves for 10 minutes.|r")
    end

    local function makeWindow(p)
        local w = { inn = nil, timer = CreateTimer() }
        w.panel = Sheet.panel(0.38, 0.20)
        w.title = Sheet.text(w.panel, 0.035, 0.035, 0.31, "")
        Sheet.text(w.panel, 0.035, 0.068, 0.31,
            "Take a full rest? Health and mana are restored, and you wake Well Rested.")
        local yes = Sheet.button(w.panel, 0.13, 0.035, "Rest", function(who)
            if who ~= p or not w.inn then return end
            rest(p)
            close(w)
        end)
        BlzFrameSetPoint(yes, FRAMEPOINT_BOTTOMLEFT, w.panel, FRAMEPOINT_BOTTOMLEFT, 0.045, 0.025)
        local no = Sheet.button(w.panel, 0.13, 0.035, "Not now", function(who)
            if who == p then BlzFrameSetVisible(w.panel, false) end
        end)
        BlzFrameSetPoint(no, FRAMEPOINT_BOTTOMRIGHT, w.panel, FRAMEPOINT_BOTTOMRIGHT, -0.045, 0.025)
        BlzFrameSetVisible(w.panel, false)
        windows[GetPlayerId(p)] = w
    end

    -- an inn at a place; the building is the door heroes walk up to
    function Inn.add(x, y, name)
        local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("hhou"), x, y, 270)
        SetUnitInvulnerable(u, true)
        BlzSetUnitName(u, name)
        SetUnitScale(u, 1.7, 1.7, 1.7)
        game.label(x, y + 170, "|cffffcc00" .. name .. "|r")
        inns[#inns + 1] = { x = x, y = y, name = name }
    end

    -- the offer shows on arriving, and again only after walking away
    function Inn.tick()
        for _, p in ipairs(game.players) do
            local w = windows[GetPlayerId(p)]
            local at, rested = nil, false
            for _, inn in ipairs(inns) do
                for _, h in ipairs(game.party) do
                    if h.owner == p and not h.dead and game.near(GetUnitX(h.unit), GetUnitY(h.unit), inn.x, inn.y, REACH) then
                        -- no second rest while the first still holds
                        if Dice.has(h.unit, "rested") then rested = true else at = inn end
                    end
                end
            end
            -- said once for each visit to the door
            if not rested then w.told = false
            elseif not at and not w.told then
                w.told = true
                local left = math.ceil(TimerGetRemaining(w.timer))
                local seconds = math.floor(math.fmod(left, 60))
                Notice.tell(p, "You are still well rested. The next rest is ready in " .. math.floor(left / 60) .. ":"
                    .. (seconds < 10 and "0" or "") .. seconds .. ".")
            end
            if at and w.inn ~= at then
                w.inn = at
                BlzFrameSetText(w.title, "|cffffcc00" .. at.name .. "|r")
                BlzFrameSetVisible(w.panel, GetLocalPlayer() == p and not Cinema.running)
            elseif not at and w.inn then
                close(w)
            end
        end
    end

    function Inn.start(context)
        game = context
        for _, p in ipairs(game.players) do makeWindow(p) end
    end
end
