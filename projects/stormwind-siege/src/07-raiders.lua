    -- ---------------- raiders: they run past the soldiers to sack one district
    local raiders, raidTarget = {}, nil

    local function homesIn(d)
        local list = {}
        for _, h in ipairs(homeList) do
            if alive(h.unit) and within(d, h.x, h.y) then list[#list + 1] = h end
        end
        return list
    end

    -- one of the three districts nearest the attacked gate that still has homes to sack
    local function pickRaidTarget(gate)
        local choices = {}
        for _, d in ipairs(DISTRICTS) do
            if not d.overrun and #homesIn(d) > 0 then
                d.range = (d.cx - gate.x) ^ 2 + (d.cy - gate.y) ^ 2
                choices[#choices + 1] = d
            end
        end
        table.sort(choices, function(a, b) return a.range < b.range end)
        if #choices == 0 then return nil end
        return choices[GetRandomInt(1, math.min(3, #choices))]
    end

    local function raid(u, key, idle, mine, outer)
        local function attack(victim)
            if idle or enemyState[key] ~= victim then
                enemyState[key] = victim
                IssueTargetOrder(u, "attack", victim)
            end
            return true
        end
        for _, c in ipairs(listOf(citizens)) do
            if (GetUnitX(c) - GetUnitX(u)) ^ 2 + (GetUnitY(c) - GetUnitY(u)) ^ 2 < 400 ^ 2
                and connected(mine, zoneOf(c), outer) then return attack(c) end
        end
        if not raidTarget or raidTarget.overrun then raidTarget = pickRaidTarget(outer) end
        if not raidTarget then return false end
        local h = raiders[key].home
        if not (h and alive(h.unit) and within(raidTarget, h.x, h.y)) then
            local open = {}
            for _, other in ipairs(homesIn(raidTarget)) do
                if connected(mine, zoneAt(other.x, other.y), outer) then open[#open + 1] = other end
            end
            if #open == 0 then return false end
            h = open[GetRandomInt(1, #open)]
            raiders[key].home = h
        end
        if (h.x - GetUnitX(u)) ^ 2 + (h.y - GetUnitY(u)) ^ 2 < 550 ^ 2 then return attack(h.unit) end
        -- a move order, so they do not stop to fight on the way
        if idle or enemyState[key] ~= h then
            enemyState[key] = h
            IssuePointOrder(u, "move", h.fx, h.fy)
        end
        return true
    end

    local stalled = {}      -- where each undead outside was last seen, and for how long

    -- Outside a fallen or open gate: walk through the opening before picking anything inside.
    local function enter(u, key, idle, outer, out, defenders)
        local x, y = GetUnitX(u), GetUnitY(u)
        local outside = {}
        for _, d in ipairs(defenders) do
            if alive(d) and zoneOf(d) == -1 then outside[#outside + 1] = d end
        end
        local target = nearest(u, outside, 600)
        if target then
            if idle or enemyState[key] ~= target then
                enemyState[key] = target
                IssueTargetOrder(u, "attack", target)
            end
            return
        end
        local seen = stalled[key]
        if not seen or (x - seen.x) ^ 2 + (y - seen.y) ^ 2 > 100 ^ 2 then
            seen = { x = x, y = y, time = 0 }
            stalled[key] = seen
        else
            seen.time = seen.time + 1
        end
        -- line up in front of the opening first, so nothing drifts along the wall
        local across = math.abs((x - outer.x) * out[2] - (y - outer.y) * out[1])
        local step = across > 200 and 300 or -450
        local goal = step > 0 and "lineup" or "through"
        if seen.time >= 6 then        -- stuck: give a fresh plain move
            seen.time = 0
            IssuePointOrder(u, "move", outer.x + out[1] * step, outer.y + out[2] * step)
            enemyState[key] = goal
        elseif idle or enemyState[key] ~= goal then
            enemyState[key] = goal
            IssuePointOrder(u, "move", outer.x + out[1] * step, outer.y + out[2] * step)
        end
    end

    local function orderEnemy(u, defenders)
        local key, idle = GetHandleId(u), GetUnitCurrentOrder(u) == 0
        local side = SIDES[enemySide[key] or 1]
        local outer, mine = side.gate, zoneOf(u)
        if mine == -1 and passable(outer) then
            enter(u, key, idle, outer, side.out, defenders)
            return
        end
        if raiders[key] and (mine >= 0 or passable(outer)) and raid(u, key, idle, mine, outer) then return end
        local reachable = {}
        for _, d in ipairs(defenders) do
            if alive(d) and connected(mine, zoneOf(d), outer) then reachable[#reachable + 1] = d end
        end
        local target = nearest(u, reachable, 600)
        if target then
            if idle or enemyState[key] ~= target then
                enemyState[key] = target
                if not IssueTargetOrder(u, "attack", target) then
                    IssuePointOrder(u, "attack", GetUnitX(target), GetUnitY(target))
                end
            end
            return
        end
        -- batter a gate from the side given by (ox, oy)
        local function siege(g, ox, oy)
            local dx, dy = GetUnitX(u) - g.x, GetUnitY(u) - g.y
            local close = math.abs(dx * ox + dy * oy) < 450 and math.abs(dx * oy - dy * ox) < 500
            local goal = (close and "gate" or "march") .. (g.level or 0)
            if idle or enemyState[key] ~= goal then
                enemyState[key] = goal
                if close then IssueTargetOrder(u, "attack", g.gate)
                else IssuePointOrder(u, "attack", g.x + ox * 300, g.y + oy * 300) end
            end
        end
        if mine == -1 and not passable(outer) then
            siege(outer, side.out[1], side.out[2])
            return
        end
        -- wreck any home or catch any citizen close by
        local prey, preyDistance = nil, 650 * 650
        if mine >= 0 then
            for _, h in ipairs(homeList) do
                if alive(h.unit) then
                    local d = (h.x - GetUnitX(u)) ^ 2 + (h.y - GetUnitY(u)) ^ 2
                    if d < preyDistance and zoneAt(h.x, h.y) == mine then prey, preyDistance = h.unit, d end
                end
            end
        end
        if prey then
            if idle or enemyState[key] ~= prey then
                enemyState[key] = prey
                IssueTargetOrder(u, "attack", prey)
            end
            return
        end
        -- the highest level that lies open from here
        local top = math.max(mine, 0)
        while top < 2 and inner[top + 1] and passable(inner[top + 1]) do top = top + 1 end
        local best, bestDistance
        for _, b in ipairs(buildings) do
            if alive(b.unit) and zoneAt(b.x, b.y) <= top then
                local d = (b.x - GetUnitX(u)) ^ 2 + (b.y - GetUnitY(u)) ^ 2
                if not best or d < bestDistance then best, bestDistance = b, d end
            end
        end
        if best then
            if idle or enemyState[key] ~= best.key then
                enemyState[key] = best.key
                IssuePointOrder(u, "attack", best.x, best.y)
            end
        elseif inner[top + 1] then
            siege(inner[top + 1], 0, -1)
        end
    end

    -- The inner gates stay open until the undead come near, then slam shut.
    local function wardens()
        local list = listOf(enemies)
        for level = 1, 2 do
            local g = inner[level]
            if g and standing(g) or g and g.open then
                local threatened = false
                for _, e in ipairs(list) do
                    if zoneOf(e) < level and (GetUnitX(e) - g.x) ^ 2 + (GetUnitY(e) - g.y) ^ 2 < 1400 ^ 2 then
                        threatened = true
                    end
                end
                if threatened == g.open then
                    toggle(g)
                    if threatened then say("The " .. g.name .. " is barred!") end
                end
            elseif g and not fallenInner[level] then
                fallenInner[level] = true
                say("|cffff4040The " .. g.name .. " has fallen!|r")
                if level == 1 then say("The royal barracks is mustering.") end
                spawnAll()
            end
        end
    end

    local function orderEnemies()
        local defenders = listOf(troops)
        for _, p in ipairs(players) do
            local hero = heroes[GetPlayerId(p)]
            if hero and alive(hero) then defenders[#defenders + 1] = hero end
        end
        for _, u in ipairs(listOf(enemies)) do orderEnemy(u, defenders) end
    end

    local function spawnEnemy(id, front)
        local area = SIDES[front].spawn
        local u = CreateUnit(undead, FourCC(id), GetRandomReal(area[1], area[2]),
            GetRandomReal(area[3], area[4]), 90)
        enemySide[GetHandleId(u)] = front
        RemoveGuardPosition(u)
        -- the rank and file toughen a little every wave
        local hp = math.floor(BlzGetUnitMaxHP(u) * (1 + 0.03 * (wave - 1)))
        BlzSetUnitMaxHP(u, hp)
        SetWidgetLife(u, hp)
        GroupAddUnit(enemies, u)
        orderEnemy(u, {})
        return u
    end

    local function spawnBoss(def, major, front)
        local u = spawnEnemy(def[1], front)
        local strength = 0.6 + 0.2 * #players
        local hp = math.floor(def[3] * 0.7 * strength)
        if IsUnitType(u, UNIT_TYPE_HERO) then
            SetHeroLevel(u, wave, false)
            BlzSetHeroProperName(u, def[2])
        else
            BlzSetUnitName(u, def[2])
        end
        BlzSetUnitMaxHP(u, hp)
        SetWidgetLife(u, hp)
        BlzSetUnitBaseDamage(u, BlzGetUnitBaseDamage(u, 0) + math.floor(def[4] * 0.6), 0)
        SetUnitScale(u, def[5], def[5], def[5])
        SetUnitVertexColor(u, 255, major and 90 or 170, major and 90 or 90, 255)
        bosses[#bosses + 1] = { unit = u, name = def[2], major = major, adds = def[6], clock = 0, front = front }
        say((major and "|cffff2020MAJOR BOSS: " or "|cffff8000Boss: ") .. def[2] .. "|r")
    end

    -- Major bosses slam everyone near them and call reinforcements.
    local function bossPowers()
        for _, boss in ipairs(bosses) do
            local u = boss.unit
            if boss.major and alive(u) then
                boss.clock = boss.clock + 1
                local x, y = GetUnitX(u), GetUnitY(u)
                if math.fmod(boss.clock, 9) == 0 then
                    DestroyEffect(AddSpecialEffect(
                        "Abilities\\Spells\\Human\\ThunderClap\\ThunderClapCaster.mdl", x, y))
                    local victims = listOf(troops)
                    for _, p in ipairs(players) do victims[#victims + 1] = heroes[GetPlayerId(p)] end
                    for _, v in ipairs(victims) do
                        if alive(v) and (GetUnitX(v) - x) ^ 2 + (GetUnitY(v) - y) ^ 2 < 400 ^ 2 then
                            UnitDamageTarget(u, v, 60 + 10 * wave, false, false,
                                ATTACK_TYPE_NORMAL, DAMAGE_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS)
                        end
                    end
                end
                if math.fmod(boss.clock, 25) == 0 then
                    for _ = 1, 2 do
                        local add = spawnEnemy(boss.adds, boss.front)
                        SetUnitPosition(add, x + GetRandomReal(-200, 200), y - 150)
                        enemyState[GetHandleId(add)] = nil
                    end
                    say(boss.name .. " calls for reinforcements!")
                end
            end
        end
    end

    local function bossOf(u)
        for _, boss in ipairs(bosses) do
            if boss.unit == u then return boss end
        end
    end

