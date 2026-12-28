-- Stormwind Siege: the castle. Ten waves, 1 to 4 players.
-- Everyone picks a class. The town belongs to the City Guard: all players share
-- control of it and its treasury.
-- Hero: walk onto a circle to open a gate, use a portal or rebuild a building.
-- Chat: -ready (start the next wave now), -repair (rebuild gates for 200 gold).
do
    local GATE_HP, TROOP_CAP, SPAWN_EVERY = 6000, 16, 30
    -- out = direction away from the city; spawn = { left, right, bottom, top }
    local SIDES = {
        { name = "SOUTH", out = { 0, -1 }, spawn = { -400, 400, -8500, -7900 } },
        { name = "HARBOUR", out = { -1, 0 }, spawn = { -7000, -6450, -6800, -5400 } },
        { name = "EAST", out = { 1, 0 }, spawn = { 7400, 8000, -800, -350 } },
    }
    local WAVE_FRONTS = { 1, 1, 1, 1, 2, 1, 2, 2, 2, 3 }   -- gates attacked at once
    local fronts, enemySide = {}, {}

    local function inCity(x, y) return math.abs(x) < 6080 and math.abs(y) < 5440 end
    -- The three levels: -1 outside the walls, 0 lower city, 1 upper city, 2 citadel.
    local inner = {}      -- [1] the upper gate, [2] the citadel gate
    local function zoneAt(x, y)
        if not inCity(x, y) then return -1 end
        if math.abs(x) < 1792 and y > 2944 then return 2 end
        if math.abs(x) < 3584 and y > 512 then return 1 end
        return 0
    end
    local function zoneOf(u) return zoneAt(GetUnitX(u), GetUnitY(u)) end
    local PATROL = {
        [0] = { { 0, -3808 }, { -1400, -3808 }, { 1400, -3808 }, { 0, -608 }, { -1400, -608 },
            { 1400, -608 }, { 0, -2200 }, { 0, -4200 }, { -700, -3808 }, { 700, -3808 } },
        [1] = { { 1856, 1200 }, { 1856, 2304 }, { 0, 2304 }, { -1600, 2304 }, { -2900, 2304 },
            { 2900, 2304 }, { 0, 1400 }, { -960, 2304 } },
        [2] = { { -960, 3456 }, { -960, 4096 }, { 0, 4096 }, { -500, 4096 } },
    }
    local REBUILD_COST, REPAIR_COST = 300, 200

    local guard, militia, undead
    local lastGold, enemyState, underAttack = {}, {}, false
    local bosses, beat = {}, 0      -- boss units on the field, and a one-second counter
    local players, heroes, waiting = {}, {}, 0
    local savedTech = {}
    local gates, buildings, towers = {}, {}, {}
    local TOWER_SPOTS = {
        { -576, -5440 }, { 704, -5440 },        -- south
        { -6080, -2496 }, { -6080, -1216 },     -- harbour
        { 5984, -1216 }, { 6080, 64 },          -- east
        { 1216, 704 }, { 2496, 704 },           -- upper gate
        { -1600, 3136 }, { -320, 3136 },        -- citadel gate
    }
    local troops, enemies = nil, nil
    local rank, home = {}, {}
    local fallenInner = {}
    local phase, wave, pending, countdown, spawnClock, breached = "pick", 0, 0, 45, 0, false

    local function say(text)
        for _, p in ipairs(players) do DisplayTimedTextToPlayer(p, 0, 0, 8, text) end
    end

    local function alive(u)
        return u ~= nil and GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405
    end

    local function gold() return GetPlayerState(guard, PLAYER_STATE_RESOURCE_GOLD) end
    -- Everyone sees the treasury; spending or selling on one counter changes it for all.
    local function syncGold()
        local total = gold()
        for _, p in ipairs(players) do
            total = total + GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) - (lastGold[GetPlayerId(p)] or 0)
        end
        SetPlayerState(guard, PLAYER_STATE_RESOURCE_GOLD, total)
        for _, p in ipairs(players) do
            SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, gold())
            lastGold[GetPlayerId(p)] = gold()
        end
    end
    local function addGold(n)
        SetPlayerState(guard, PLAYER_STATE_RESOURCE_GOLD, gold() + n)
        syncGold()
    end

    local function heroOfUnit(u)
        for _, p in ipairs(players) do
            if heroes[GetPlayerId(p)] == u then return u end
        end
    end

    local function onEnter(x, y, action)
        local rect, region = Rect(x - 128, y - 128, x + 128, y + 128), CreateRegion()
        RegionAddRect(region, rect)
        local t = CreateTrigger()
        TriggerRegisterEnterRegion(t, region, nil)
        TriggerAddAction(t, function()
            local u = heroOfUnit(GetTriggerUnit())
            if u then action(u) end
        end)
    end

    local function circle(x, y)
        return CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("ncop"), x, y, 270)
    end

    local function floating(text, x, y)
        local tag = CreateTextTag()
        SetTextTagText(tag, text, 0.024)
        SetTextTagPos(tag, x - 120, y, 120)
        return tag
    end

    -- Pads work only for a hero who stops on one: walking across does nothing.
    local pads, HOLD = {}, 8      -- quarter seconds of standing still
    local function padTick()
        for _, pad in ipairs(pads) do
            local best = 0
            for _, p in ipairs(players) do
                local id = GetPlayerId(p)
                local hero = heroes[id]
                local on = hero and alive(hero)
                    and (GetUnitX(hero) - pad.x) ^ 2 + (GetUnitY(hero) - pad.y) ^ 2 < 120 ^ 2
                if not on then
                    pad.time[id], pad.used[id] = 0, false
                else
                    local order = GetUnitCurrentOrder(hero)
                    if pad.used[id] then pad.time[id] = 0
                    elseif order == 0 or order == OrderId("holdposition") then
                        pad.time[id] = (pad.time[id] or 0) + 1
                        if pad.time[id] >= HOLD then
                            pad.used[id], pad.time[id] = true, 0
                            pad.action(hero)
                        end
                    else pad.time[id] = 0 end
                    best = math.max(best, pad.time[id])
                end
            end
            if best ~= pad.shown then
                pad.shown = best
                local dots = string.rep(".", math.floor(best / 2))
                SetTextTagText(pad.tag, pad.text .. " " .. dots, 0.024)
            end
        end
    end

    local function onStand(x, y, text, action)
        if #pads == 0 then TimerStart(CreateTimer(), 0.25, true, padTick) end
        local tag = floating(text, x, y)
        pads[#pads + 1] = { x = x, y = y, text = text, tag = tag, action = action,
            time = {}, used = {}, shown = 0 }
    end

