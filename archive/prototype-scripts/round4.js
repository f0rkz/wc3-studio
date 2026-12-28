const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function swap(a, b) { if (!s.includes(a)) throw new Error('missing: ' + a); s = s.replace(a, () => b); }
function block(from, to, text) {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0 || b < a) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
}
swap('south gate, ten waves, 1 to 4 players.', 'ten waves from random gates, 1 to 4 players.');
swap('    local GATE_X, GATE_Y = 64, -5440\n', `    -- out = direction away from the city; spawn = { left, right, bottom, top }
    local SIDES = {
        { name = "SOUTH", out = { 0, -1 }, spawn = { -400, 400, -8500, -7900 } },
        { name = "NORTH", out = { 0, 1 }, spawn = { -300, 300, 7000, 7700 } },
        { name = "HARBOUR", out = { -1, 0 }, spawn = { -6420, -6280, -6800, -5400 } },
        { name = "EAST", out = { 1, 0 }, spawn = { 7400, 8000, -800, -350 } },
    }
    local WAVE_FRONTS = { 1, 1, 1, 1, 2, 1, 2, 2, 2, 3 }   -- gates attacked at once
    local fronts, enemySide = {}, {}

    local function inCity(x, y) return math.abs(x) < 6080 and math.abs(y) < 5440 end
`);
swap('local gates, southGate, buildings = {}, nil, {}', 'local gates, buildings = {}, {}');
swap('if not southGate or y < GetDestructableY(southGate.gate) then southGate = g end', `local side = y < -5000 and 1 or y > 5000 and 2 or x < 0 and 3 or 4
        g.x, g.y = x, y
        SIDES[side].gate = g`);
swap('if GetUnitY(e) > GATE_Y then', 'if inCity(GetUnitX(e), GetUnitY(e)) then');

block('    local function orderEnemy(u, defenders)', '        elseif idle or enemyState[key] ~= "raid" then',
`    local function orderEnemy(u, defenders)
        local key, idle = GetHandleId(u), GetUnitCurrentOrder(u) == 0
        local side = SIDES[enemySide[key] or 1]
        local g, ox, oy = side.gate, side.out[1], side.out[2]
        local shut = standing(g) and not g.open
        local outside = not inCity(GetUnitX(u), GetUnitY(u))
        local reachable = {}
        for _, d in ipairs(defenders) do
            if alive(d) and (not shut or inCity(GetUnitX(d), GetUnitY(d)) ~= outside) then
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
            local dx, dy = GetUnitX(u) - g.x, GetUnitY(u) - g.y
            local close = math.abs(dx * ox + dy * oy) < 450 and math.abs(dx * oy - dy * ox) < 500
            local goal = close and "gate" or "march"
            if idle or enemyState[key] ~= goal then
                enemyState[key] = goal
                if close then IssueTargetOrder(u, "attack", g.gate)
                else IssuePointOrder(u, "attack", g.x + ox * 220, g.y + oy * 220) end
            end
`);

swap(`    local function spawnEnemy(id)
        local u = CreateUnit(undead, FourCC(id), GetRandomReal(-400, 400),
            GetRandomReal(-8500, -7900), 90)
        RemoveGuardPosition(u)`, `    local function spawnEnemy(id, front)
        local area = SIDES[front].spawn
        local u = CreateUnit(undead, FourCC(id), GetRandomReal(area[1], area[2]),
            GetRandomReal(area[3], area[4]), 90)
        enemySide[GetHandleId(u)] = front
        RemoveGuardPosition(u)`);
swap('    local function spawnBoss(def, major)\n        local u = spawnEnemy(def[1])',
     '    local function spawnBoss(def, major, front)\n        local u = spawnEnemy(def[1], front)');
swap('clock = 0 }', 'clock = 0, front = front }');
swap('local add = spawnEnemy(boss.adds)', 'local add = spawnEnemy(boss.adds, boss.front)');
swap(`if type(entry) == "string" then spawnEnemy(entry)
                    else spawnBoss(entry, entry == WAVES[wave].major) end`,
`-- troops split between the attacked gates; the major boss leads the first
                    local front = fronts[math.fmod(nextIndex, #fronts) + 1]
                    if type(entry) == "string" then spawnEnemy(entry, front)
                    else
                        local major = entry == WAVES[wave].major
                        spawnBoss(entry, major, major and fronts[1] or fronts[#fronts])
                    end`);

// choose and announce the gates during the break
swap('    local function startWave()', `    local function frontNames()
        local names = {}
        for i, f in ipairs(fronts) do names[i] = SIDES[f].name end
        return table.concat(names, " and ")
    end

    local function pickFronts()
        local open = { 1, 2, 3, 4 }
        fronts = {}
        for _ = 1, WAVE_FRONTS[wave + 1] do
            local f = table.remove(open, GetRandomInt(1, #open))
            fronts[#fronts + 1] = f
            PingMinimap(SIDES[f].gate.x, SIDES[f].gate.y, 8)
        end
        say("|cffff8000Scouts: the next attack comes from the " .. frontNames() .. "!|r")
    end

    local function startWave()`);
swap('is marching on the SOUTH gate!|r")', 'is marching on the " .. frontNames() .. "!|r")');
swap('.. " troops survived and grew stronger. Next wave in 45 seconds (-ready to start).")',
     '.. " troops survived and grew stronger. Next wave in 45 seconds (-ready to start).")\n        pickFronts()');
swap(`            if not breached and not standing(southGate) and not southGate.open then
                breached = true`, `            local fallen
            for _, side in ipairs(SIDES) do
                if not standing(side.gate) and not side.gate.open then fallen = side.name end
            end
            if not breached and fallen then
                breached = true`);
swap('The south gate has fallen!|r The inner barracks is mustering."', 'A gate has fallen: " .. fallen .. "!|r The inner barracks is mustering."');
swap('say("Defend the city! The first wave hits the south gate in 45 seconds (-ready to start).")',
     'say("Defend the city! The first wave arrives in 45 seconds (-ready to start).")\n            pickFronts()');
swap('say("Next wave set to " .. math.floor(n) .. ".")', 'say("Next wave set to " .. math.floor(n) .. ".")\n                pickFronts()');

// a portal pair at every gate
swap(`        portal(-512, -4960, 256, -6900, "Portal: outside")
        portal(-256, -7100, -512, -4700, "Portal: city")`,
`        -- { inside pad, arrive outside, return pad, arrive inside }
        for _, p in ipairs({
            { -512, -4960, 256, -6900, -256, -7100, -512, -4700 },     -- south
            { -384, 4960, 256, 6300, -256, 6300, -384, 4700 },         -- north
            { -5560, -2208, -6440, -2600, -6440, -1150, -5300, -2208 },-- harbour
            { 5560, -928, 6900, -900, 6900, -250, 5300, -928 },        -- east
        }) do
            portal(p[1], p[2], p[3], p[4], "Portal: outside")
            portal(p[5], p[6], p[7], p[8], "Portal: city")
        end`);
if (s.includes('%')) throw new Error('percent sign crashes the editor');
for (const stale of ['southGate', 'GATE_X', 'GATE_Y']) if (s.includes(stale)) throw new Error('stale ' + stale);
const at = n => s.indexOf('local function ' + n + '(');
for (const [a, b] of [['inCity','orderTroops'], ['standing','orderEnemy'], ['frontNames','startWave'], ['pickFronts','endWave'], ['pickFronts','setup'], ['pickFronts','choose']])
  if (at(a) < 0 || at(a) > at(b)) throw new Error('order: ' + a + ' must precede ' + b);
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('ok');
