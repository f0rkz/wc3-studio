const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function swap(a, b) { if (!s.includes(a)) throw new Error('missing: ' + a); s = s.replace(a, () => b); }
function block(from, to, text) {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0 || b < a) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
}
swap('local GATE_HP, TROOP_CAP, SPAWN_EVERY = 4000, 24, 20', `local GATE_HP, TROOP_CAP, SPAWN_EVERY = 4000, 12, 30
    local GATE_X, GATE_Y = 64, -5440
    local PATROL = { { 0, -3808 }, { -1400, -3808 }, { 1400, -3808 }, { 0, -608 }, { -1400, -608 },
        { 1400, -608 }, { 0, -2200 }, { 0, -4200 }, { -700, -3808 }, { 700, -3808 } }`);
swap('local guard, undead\n', 'local guard, militia, undead\n    local lastGold, enemyState, underAttack = {}, {}, false\n');

// ---- shared treasury that also accepts shop sales and purchases
block('    local function mirrorGold()', '    local function heroOfUnit(u)',
`    -- Everyone sees the treasury; spending or selling on one counter changes it for all.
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

`);
swap(`        if b.barracks then
            IssuePointOrder(b.unit, "setrally", b.rx, b.ry)
        end
`, '');

// ---- defenders: their own uncontrollable owner, patrols, and alarm response
block('    -- ---------------- troops', '    -- ---------------- the undead',
`    -- ---------------- militia (nobody controls them)
    local function syncUpgrades()
        for _, tech in ipairs(UPGRADES) do
            local want = GetPlayerTechCount(guard, tech, true)
            local have = GetPlayerTechCount(militia, tech, true)
            if want > have then SetPlayerTechResearched(militia, tech, want)
            elseif want < have then BlzDecPlayerTechResearched(militia, tech, have - want) end
        end
    end

    local function patrol(u)
        local p = PATROL[GetRandomInt(1, #PATROL)]
        IssuePointOrder(u, "attack", p[1], p[2])
    end

    local function spawnSquad(b)
        b.squads = (b.squads or 0) + 1
        local squad = { "hfoo" }
        if has("church") and math.fmod(b.squads, 3) == 0 then squad[2] = "hmpr"
        elseif has("workshop") then squad[2] = "hrif" end
        for _, id in ipairs(squad) do
            if CountUnitsInGroup(troops) >= TROOP_CAP then return end
            local u = CreateUnit(militia, FourCC(id), b.x, b.y - 260, 270)
            BlzSetUnitMaxHP(u, math.floor(BlzGetUnitMaxHP(u) * 0.75))
            SetWidgetLife(u, BlzGetUnitMaxHP(u))
            RemoveGuardPosition(u)
            GroupAddUnit(troops, u)
            rank[GetHandleId(u)] = 0
            if id == "hmpr" then IssueImmediateOrder(u, "healon") end
            patrol(u)
        end
    end

    local function spawnAll()
        for _, b in ipairs(buildings) do
            if b.barracks and alive(b.unit) and (b.key ~= "inner" or breached) then spawnSquad(b) end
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
            if GetUnitY(e) > GATE_Y then threats[#threats + 1] = e end
        end
        if #threats > 0 and not underAttack then
            say("|cffff8000The city is under attack!|r")
            PingMinimap(GetUnitX(threats[1]), GetUnitY(threats[1]), 6)
        end
        underAttack = #threats > 0
        for _, u in ipairs(listOf(troops)) do
            local threat = nearest(u, threats, 30000)
            if threat then
                if not nearest(u, threats, 600) then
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
            if level and level < 2 then
                rank[GetHandleId(u)] = level + 1
                BlzSetUnitMaxHP(u, BlzGetUnitMaxHP(u) + 40)
                BlzSetUnitBaseDamage(u, BlzGetUnitBaseDamage(u, 0) + 2, 0)
                local scale = 1 + 0.08 * (level + 1)
                SetUnitScale(u, scale, scale, scale)
            end
            SetWidgetLife(u, BlzGetUnitMaxHP(u))
        end
    end

`);

// ---- enemies fight whoever is in reach before the gate or the buildings
block('    -- While the gate holds', '    local function startWave()',
`    local function orderEnemy(u, defenders)
        local key, idle = GetHandleId(u), GetUnitCurrentOrder(u) == 0
        local shut = standing(southGate) and not southGate.open
        local outside = GetUnitY(u) < GATE_Y
        local reachable = {}
        for _, d in ipairs(defenders) do
            if alive(d) and (not shut or (GetUnitY(d) < GATE_Y) == outside) then
                reachable[#reachable + 1] = d
            end
        end
        local target = nearest(u, reachable, 600)
        if target then
            if idle or enemyState[key] ~= target then
                enemyState[key] = target
                if not IssueTargetOrder(u, "attack", target) then
                    IssuePointOrder(u, "attack", GetUnitX(target), GetUnitY(target))
                end
            end
        elseif shut and outside then
            local close = math.abs(GetUnitY(u) - GATE_Y) < 450 and math.abs(GetUnitX(u) - GATE_X) < 500
            local goal = close and "gate" or "march"
            if idle or enemyState[key] ~= goal then
                enemyState[key] = goal
                if close then IssueTargetOrder(u, "attack", southGate.gate)
                else IssuePointOrder(u, "attack", GATE_X, GATE_Y - 220) end
            end
        elseif idle or enemyState[key] ~= "raid" then
            local best, bestDistance
            for _, b in ipairs(buildings) do
                if alive(b.unit) then
                    local d = (b.x - GetUnitX(u)) ^ 2 + (b.y - GetUnitY(u)) ^ 2
                    if not best or d < bestDistance then best, bestDistance = b, d end
                end
            end
            if best then
                enemyState[key] = "raid"
                IssuePointOrder(u, "attack", best.x, best.y)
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

    local function spawnEnemy(id)
        local u = CreateUnit(undead, FourCC(id), GetRandomReal(-400, 400),
            GetRandomReal(-8500, -7900), 90)
        RemoveGuardPosition(u)
        if id == "Udre" then SetHeroLevel(u, 4, false) end
        GroupAddUnit(enemies, u)
        orderEnemy(u, {})
    end

    -- ---------------- loot
    local LOOT = {
        common = { color = "|cffffffff", "pghe", "pgma", "rin1", "rag1", "rst1", "clsd", "rnsp", "gcel", "rat6", "rde2" },
        uncommon = { color = "|cff1eff00", "rde4", "evtl", "penr", "prvt", "rat9", "rlif", "cnob" },
        rare = { color = "|cff3090ff", "belv", "bgst", "ciri", "lhst", "afac", "sbch", "brac", "rwiz", "hcun", "hval", "mcou" },
        epic = { color = "|cffc050ff", "ratc", "kpin", "lgdh", "war2", "odef", "pmna", "spsh", "ratf", "desc", "ofro", "ckng", "modt" },
    }
    local DROP_CHANCE = { ugho = 6, ucry = 12, uabo = 30 }

    local function drop(tier, x, y)
        local pool = LOOT[tier]
        local item = CreateItem(FourCC(pool[GetRandomInt(1, #pool)]), x + GetRandomReal(-40, 40), y)
        local name = pool.color .. GetItemName(item) .. "|r"
        BlzSetItemName(item, name)
        local tag = CreateTextTag()
        SetTextTagText(tag, name, 0.022)
        SetTextTagPos(tag, x - 90, y, 60)
        SetTextTagPermanent(tag, false)
        SetTextTagLifespan(tag, 10)
        SetTextTagFadepoint(tag, 7)
        if tier == "rare" or tier == "epic" then say("Loot dropped: " .. name) end
    end

    local function lootFrom(u)
        local x, y = GetUnitX(u), GetUnitY(u)
        if GetUnitTypeId(u) == FourCC("Udre") then
            drop("epic", x, y)
            drop("rare", x, y)
            return
        end
        for id, chance in pairs({}) do end
        local chance = 0
        if GetUnitTypeId(u) == FourCC("ugho") then chance = DROP_CHANCE.ugho
        elseif GetUnitTypeId(u) == FourCC("ucry") then chance = DROP_CHANCE.ucry
        elseif GetUnitTypeId(u) == FourCC("uabo") then chance = DROP_CHANCE.uabo end
        if GetRandomInt(1, 100) > chance then return end
        local roll = GetRandomInt(1, 100)
        drop(roll <= 60 and "common" or roll <= 87 and "uncommon" or roll <= 97 and "rare" or "epic", x, y)
    end

    -- ---------------- vendors (heroes buy here and sell loot here)
    local function vendors()
        local function vendor(x, y, text)
            floating(text, x, y)
            return CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("ngme"), x, y, 270)
        end
        vendor(-480, -1000, "Quartermaster")
        local armorer = vendor(480, -1000, "Armorer")
        for _, id in ipairs({ "stwp", "bspd", "dust", "tret", "prvt", "cnob", "stel", "pnvl", "shea", "spro", "pinv" }) do
            RemoveItemFromStock(armorer, FourCC(id))
        end
        for _, id in ipairs({ "rat9", "rde4", "rlif", "brac", "ciri", "bgst", "belv", "rwiz", "evtl" }) do
            AddItemToStock(armorer, FourCC(id), 1, 1)
        end
    end

`);
s = s.replace('        for id, chance in pairs({}) do end\n', '');

// ---- wiring
swap(`            spawnClock = spawnClock + 1
`, `            spawnClock = spawnClock + 1
`);
swap(`            ForGroup(enemies, function()
                local u = GetEnumUnit()
                if GetUnitCurrentOrder(u) == 0 then orderEnemy(u) end
            end)`, `            orderEnemies()`);
swap('        mirrorGold()\n', '        syncUpgrades()\n');
swap(`            GroupRemoveUnit(enemies, u)
`, `            GroupRemoveUnit(enemies, u)
            enemyState[GetHandleId(u)] = nil
            lootFrom(u)
`);
swap('guard, undead = Player(8), Player(11)', 'guard, militia, undead = Player(8), Player(9), Player(11)');
swap('        SetPlayerName(undead, "The Scourge")', `        SetPlayerName(undead, "The Scourge")
        SetPlayerName(militia, "City Militia")
        SetPlayerColor(militia, PLAYER_COLOR_LIGHT_BLUE)
        SetPlayerAllianceStateBJ(guard, militia, bj_ALLIANCE_ALLIED_VISION)
        SetPlayerAllianceStateBJ(militia, guard, bj_ALLIANCE_ALLIED_VISION)`);
swap('            SetPlayerAllianceStateBJ(p, guard, bj_ALLIANCE_ALLIED_VISION)\n', `            SetPlayerAllianceStateBJ(p, guard, bj_ALLIANCE_ALLIED_VISION)
            SetPlayerAllianceStateBJ(p, militia, bj_ALLIANCE_ALLIED_VISION)
            SetPlayerAllianceStateBJ(militia, p, bj_ALLIANCE_ALLIED_VISION)
            SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, 0)
`);
swap('        addGold(500 - gold())', `        SetPlayerState(guard, PLAYER_STATE_RESOURCE_GOLD, 500)
        syncGold()
        TimerStart(CreateTimer(), 0.25, true, syncGold)
        vendors()`);
swap('if phase ~= "over" then orderTroops() end', 'if phase ~= "over" and math.fmod(GetRandomInt(1, 100), 1) == 0 then orderTroops() end');
s = s.replace('if phase ~= "over" and math.fmod(GetRandomInt(1, 100), 1) == 0 then orderTroops() end', 'if phase ~= "over" then orderTroops() end');
if (s.includes('%')) throw new Error('percent sign crashes the editor');
for (const stale of ['info.home', 'rallyOf', 'syncUpgrades()\n    local', 'mirrorGold'])
  if (s.includes(stale)) throw new Error('stale: ' + stale);
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
