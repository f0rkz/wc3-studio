    -- ---------------- militia (nobody controls them)
    local function syncUpgrades()
        for _, tech in ipairs(UPGRADES) do
            local want = GetPlayerTechCount(guard, tech, true)
            local have = GetPlayerTechCount(militia, tech, true)
            if want > have then SetPlayerTechResearched(militia, tech, want)
            elseif want < have then BlzDecPlayerTechResearched(militia, tech, have - want) end
        end
    end

    local function patrol(u)
        local points = PATROL[home[GetHandleId(u)] or 0]
        local p = points[GetRandomInt(1, #points)]
        IssuePointOrder(u, "attack", p[1], p[2])
    end

    local function spawnSquad(b)
        b.squads = (b.squads or 0) + 1
        local squad = { "hfoo", "hfoo" }
        if b.key == "royal" then squad[#squad + 1] = "hkni" end
        if has("workshop") then squad[#squad + 1] = "hrif" end
        if has("church") and math.fmod(b.squads, 2) == 0 then squad[#squad + 1] = "hmpr" end
        for _, id in ipairs(squad) do
            if CountUnitsInGroup(troops) >= TROOP_CAP then return end
            local u = CreateUnit(militia, FourCC(id), b.x, b.y - 260, 270)
            RemoveGuardPosition(u)
            GroupAddUnit(troops, u)
            rank[GetHandleId(u)] = 0
            home[GetHandleId(u)] = zoneAt(b.x, b.y)
            if id == "hmpr" then IssueImmediateOrder(u, "healon") end
            patrol(u)
        end
    end

    local function mustered(b)
        if b.key == "upper" then return breached end
        if b.key == "royal" then return fallenInner[1] end
        return true
    end

    local function spawnAll()
        for _, b in ipairs(buildings) do
            if b.barracks and alive(b.unit) and mustered(b) then spawnSquad(b) end
        end
    end

    local function listOf(group)
        local list = {}
        ForGroup(group, function() list[#list + 1] = GetEnumUnit() end)
        return list
    end

    local function nearest(u, list, limit)
        local best, bestDistance = nil, limit * limit
        for _, other in ipairs(list) do
            local d = (GetUnitX(other) - GetUnitX(u)) ^ 2 + (GetUnitY(other) - GetUnitY(u)) ^ 2
            if d < bestDistance then best, bestDistance = other, d end
        end
        return best
    end

    -- Troops rush to undead inside the walls, and patrol the streets otherwise.
    local function orderTroops()
        local threats = {}
        for _, e in ipairs(listOf(enemies)) do
            if inCity(GetUnitX(e), GetUnitY(e)) then threats[#threats + 1] = e end
        end
        if #threats > 0 and not underAttack then
            say("|cffff8000The city is under attack!|r")
            PingMinimap(GetUnitX(threats[1]), GetUnitY(threats[1]), 6)
        end
        underAttack = #threats > 0
        for _, u in ipairs(listOf(troops)) do
            local reachable, mine = {}, zoneOf(u)
            for _, e in ipairs(threats) do
                if connected(mine, zoneOf(e)) then reachable[#reachable + 1] = e end
            end
            local threat = nearest(u, reachable, 30000)
            if threat then
                if not nearest(u, reachable, 600) then
                    IssuePointOrder(u, "attack", GetUnitX(threat), GetUnitY(threat))
                end
            elseif GetUnitCurrentOrder(u) == 0 then
                patrol(u)
            end
        end
    end

    local function promote()
        for _, u in ipairs(listOf(troops)) do
            local level = rank[GetHandleId(u)]
            if level and level < 3 then
                rank[GetHandleId(u)] = level + 1
                BlzSetUnitMaxHP(u, BlzGetUnitMaxHP(u) + 40)
                BlzSetUnitBaseDamage(u, BlzGetUnitBaseDamage(u, 0) + 2, 0)
                local scale = 1 + 0.08 * (level + 1)
                SetUnitScale(u, scale, scale, scale)
            end
            SetWidgetLife(u, BlzGetUnitMaxHP(u))
        end
    end

