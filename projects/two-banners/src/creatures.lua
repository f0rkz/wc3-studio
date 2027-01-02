
-- Creatures: their dice, the road camps that return stronger or weaker, and the hunting grounds.
Creatures = {}
do
    local FOE = {
        grunt = { health = 130, ac = 11, bonus = 3, fort = 2, ref = 2, will = 0, count = 1, sides = 6, plus = 5, xp = 30 },
        brute = { health = 300, ac = 13, bonus = 4, fort = 4, ref = 1, will = 1, count = 2, sides = 8, plus = 9, xp = 70 },
        boss = { health = 750, ac = 14, bonus = 6, fort = 5, ref = 3, will = 3, count = 3, sides = 8, plus = 14, xp = 260 },
    }
    -- by side: what walks the road
    local ROAD = {
        { grunt = { "nban", "nrog", "ngna" }, brute = { "ngnb", "nenf" }, boss = { "nbld", "Bandit Lord" } },
        { grunt = { "ncea", "nqbh", "nkob" }, brute = { "nqb2", "nkot" }, boss = { "ncnk", "Centaur Khan" } },
    }
    -- ground creatures only: melee heroes cannot strike what flies
    local HUNT = { { "ngna", "ngno" }, { "nqbh", "nqb1" } }
    -- chance of a small force, then a larger one; the rest is a mini boss
    local ODDS = { near = { 80, 98 }, road = { 65, 93 } }

    local stats = {}      -- unit -> its line
    local home = {}       -- unit -> its camp

    function Creatures.stats(u) return stats[u] end
    function Creatures.adopt(u, line) stats[u] = line end

    local function spawn(camp, code, rank, x, y)
        local u = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC(code), x + GetRandomReal(-180, 180), y + GetRandomReal(-180, 180), GetRandomReal(0, 360))
        local f = FOE[rank]
        BlzSetUnitMaxHP(u, f.health)
        SetWidgetLife(u, f.health)
        SetUnitAcquireRange(u, 500)
        RemoveGuardPosition(u)
        stats[u], home[u] = f, camp
        camp.units[#camp.units + 1] = u
        return u
    end

    local function fill(camp)
        camp.units, camp.quiet = {}, 0
        if camp.kind == "hunt" then
            for i = 1, 3 do spawn(camp, HUNT[camp.side][math.fmod(i, 2) + 1], "grunt", camp.x, camp.y) end
            return
        end
        local road = ROAD[camp.side]
        local function grunt() return road.grunt[GetRandomInt(1, #road.grunt)] end
        local odds, roll = ODDS[camp.kind], GetRandomInt(1, 100)
        if roll <= odds[1] then
            for _ = 1, 3 do spawn(camp, grunt(), "grunt", camp.x, camp.y) end
        elseif roll <= odds[2] then
            for _ = 1, 3 do spawn(camp, grunt(), "grunt", camp.x, camp.y) end
            for _ = 1, 2 do spawn(camp, road.brute[GetRandomInt(1, #road.brute)], "brute", camp.x, camp.y) end
        else
            for _ = 1, 3 do spawn(camp, grunt(), "grunt", camp.x, camp.y) end
            spawn(camp, road.boss[1], "boss", camp.x, camp.y)
            T.tellSide(camp.side, "|cffff8040Word from the road: a " .. road.boss[2] .. " has made camp.|r")
        end
    end

    local camps = {}

    local function heroNear(x, y, r)
        for _, h in pairs(Game.byPlayer) do
            if T.alive(h.unit) and T.near(h.unit, x, y, r) then return true end
        end
        return false
    end

    -- called every two seconds: pull strays home, and bring cleared camps back when no one is watching
    local function tend()
        for _, camp in ipairs(camps) do
            local living = 0
            for _, u in ipairs(camp.units) do
                if T.alive(u) then
                    living = living + 1
                    if not T.near(u, camp.x, camp.y, 1500) then IssuePointOrder(u, "move", camp.x, camp.y) end
                end
            end
            if living == 0 then
                camp.quiet = camp.quiet + 2
                if camp.quiet >= (camp.kind == "hunt" and 40 or 120) and not heroNear(camp.x, camp.y, 2000) then fill(camp) end
            end
        end
    end

    local function onDeath()
        local u = GetTriggerUnit()
        local line, camp = stats[u], home[u]
        if not camp then return end
        stats[u], home[u] = nil, nil
        local killer = GetKillingUnit()
        if not killer then return end
        local side = T.side(GetOwningPlayer(killer))
        for _, h in pairs(Game.byPlayer) do
            if h.kit.side == side and T.alive(h.unit) and T.near(h.unit, GetUnitX(u), GetUnitY(u), 1500) then
                AddHeroXP(h.unit, line.xp, true)
                AdjustPlayerStateBJ(line.xp // 5, h.owner, PLAYER_STATE_RESOURCE_GOLD)
            end
        end
        if camp.kind == "hunt" then Quests.killed(side) end
    end

    function Creatures.start()
        for _, c in ipairs(LAYOUT.camps) do
            camps[#camps + 1] = { side = c.side, kind = c.kind, x = c.x, y = c.y }
        end
        for side, name in ipairs({ "Eagle's Rest area", "Sunscar area" }) do
            local p = LAYOUT.places[name]
            camps[#camps + 1] = { side = side, kind = "hunt", x = p[1] - 800, y = p[2] }
            camps[#camps + 1] = { side = side, kind = "hunt", x = p[1] + 800, y = p[2] }
        end
        for _, camp in ipairs(camps) do fill(camp) end
        local t = CreateTrigger()
        TriggerRegisterPlayerUnitEvent(t, Player(PLAYER_NEUTRAL_AGGRESSIVE), EVENT_PLAYER_UNIT_DEATH, nil)
        TriggerAddAction(t, onDeath)
        TimerStart(CreateTimer(), 2, true, tend)
    end
end
