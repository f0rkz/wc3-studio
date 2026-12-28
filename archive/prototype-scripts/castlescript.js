const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function sub(a, b) { if (!s.includes(a)) throw new Error('missing: ' + a); s = s.replace(a, () => b); }
function block(from, to, text) {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0 || b < a) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
}
sub('ten waves from random gates, 1 to 4 players.', 'the castle. Ten waves, 1 to 4 players.');
sub(`        { name = "NORTH", out = { 0, 1 }, spawn = { -300, 300, 7000, 7700 } },\n`, '');
sub('local function inCity(x, y) return math.abs(x) < 6080 and math.abs(y) < 5440 end', `local function inCity(x, y) return math.abs(x) < 6080 and math.abs(y) < 5440 end
    -- The three levels: -1 outside the walls, 0 lower city, 1 upper city, 2 citadel.
    local inner = {}      -- [1] the upper gate, [2] the citadel gate
    local function zoneAt(x, y)
        if not inCity(x, y) then return -1 end
        if math.abs(x) < 1792 and y > 2944 then return 2 end
        if math.abs(x) < 3584 and y > 512 then return 1 end
        return 0
    end
    local function zoneOf(u) return zoneAt(GetUnitX(u), GetUnitY(u)) end`);
// patrols per level
block('    local PATROL = {', '    local REBUILD_COST', `    local PATROL = {
        [0] = { { 0, -3808 }, { -1400, -3808 }, { 1400, -3808 }, { 0, -608 }, { -1400, -608 },
            { 1400, -608 }, { 0, -2200 }, { 0, -4200 }, { -700, -3808 }, { 700, -3808 } },
        [1] = { { 1856, 1200 }, { 1856, 2304 }, { 0, 2304 }, { -1600, 2304 }, { -2900, 2304 },
            { 2900, 2304 }, { 0, 1400 }, { -960, 2304 } },
        [2] = { { -960, 3456 }, { -960, 4096 }, { 0, 4096 }, { -500, 4096 } },
    }
`);
// towers: outer gates and both inner gates
block('    local TOWER_SPOTS = {', '\n    local troops, enemies', `    local TOWER_SPOTS = {
        { -576, -5440 }, { 704, -5440 },        -- south
        { -6080, -2496 }, { -6080, -1216 },     -- harbour
        { 5984, -1216 }, { 6080, 64 },          -- east
        { 1216, 704 }, { 2496, 704 },           -- upper gate
        { -1600, 3136 }, { -320, 3136 },        -- citadel gate
    }`);
// gate registration: inner gates open and close themselves
block(`        local sx, sy
        if id == FourCC("LTg1")`, '    -- ---------------- portals', `        gates[#gates + 1] = g
        g.x, g.y = x, y
        if math.abs(x) < 4000 and y > 0 then          -- an inner gate, worked by its wardens
            local level = y < 2000 and 1 or 2
            g.level, g.name = level, level == 1 and "upper gate" or "citadel gate"
            inner[level] = g
            return
        end
        local sx, sy
        if id == FourCC("LTg1") then sx, sy = x, y + (y < 0 and 500 or -500)
        else sx, sy = x + (x < 0 and 500 or -500), y end
        circle(sx, sy)
        onEnter(sx, sy, function()
            if not g.ready then return end
            g.ready = false
            toggle(g)
            local timer = CreateTimer()
            TimerStart(timer, 2, false, function() g.ready = true; DestroyTimer(timer) end)
        end)
        SIDES[y < -5000 and 1 or x < 0 and 2 or 3].gate = g
    end

    local function passable(g) return g.open or not standing(g) end

    -- Can one walk between two levels? \`outer\` is the outer gate in question, if any.
    local function connected(a, b, outer)
        for level = math.min(a, b), math.max(a, b) - 1 do
            local g = level == -1 and outer or inner[level]
            if g and not passable(g) then return false end
        end
        return true
    end

`);
// squads by barracks
sub(`        local squad = { "hfoo", "hfoo" }
        if has("workshop") then squad[#squad + 1] = "hrif" end
        if has("church") and math.fmod(b.squads, 2) == 0 then squad[#squad + 1] = "hmpr" end`,
`        local squad = { "hfoo", "hfoo" }
        if b.key == "royal" then squad[#squad + 1] = "hkni" end
        if has("workshop") then squad[#squad + 1] = "hrif" end
        if has("church") and math.fmod(b.squads, 2) == 0 then squad[#squad + 1] = "hmpr" end`);
sub('rank[GetHandleId(u)] = 0\n', 'rank[GetHandleId(u)] = 0\n            home[GetHandleId(u)] = zoneAt(b.x, b.y)\n');
sub('local rank = {}', 'local rank, home = {}, {}\n    local fallenInner = {}');
sub(`            patrol(u)
        end
    end

    local function spawnAll()`, `            patrol(u)
        end
    end

    local function mustered(b)
        if b.key == "upper" then return breached end
        if b.key == "royal" then return fallenInner[1] end
        return true
    end

    local function spawnAll()`);
sub(`b.barracks and alive(b.unit) and (b.key ~= "inner" or breached)`, `b.barracks and alive(b.unit) and mustered(b)`);
sub(`        local p = PATROL[GetRandomInt(1, #PATROL)]`, `        local points = PATROL[home[GetHandleId(u)] or 0]
        local p = points[GetRandomInt(1, #points)]`);
// troops only chase what they can walk to
sub(`            local threat = nearest(u, threats, 30000)
            if threat then`, `            local reachable, mine = {}, zoneOf(u)
            for _, e in ipairs(threats) do
                if connected(mine, zoneOf(e)) then reachable[#reachable + 1] = e end
            end
            local threat = nearest(u, reachable, 30000)
            if threat then`);
sub('if not nearest(u, threats, 600) then', 'if not nearest(u, reachable, 600) then');
// enemy orders, level by level
block('    local function orderEnemy(u, defenders)', '    local function orderEnemies()',
`    local function orderEnemy(u, defenders)
        local key, idle = GetHandleId(u), GetUnitCurrentOrder(u) == 0
        local side = SIDES[enemySide[key] or 1]
        local outer, mine = side.gate, zoneOf(u)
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

`);
sub('            orderEnemies()\n', '            wardens()\n            orderEnemies()\n');
sub('for _, side in ipairs(SIDES) do\n                if', 'for _, side in ipairs(SIDES) do\n                if');
sub('The inner barracks is mustering."', 'The upper barracks is mustering."');
sub('local open = { 1, 2, 3, 4 }', 'local open = { 1, 2, 3 }');
// buildings
block('        addBuilding("mill"', '        -- { inside pad', `        addBuilding("mill", "hlum", "lumber mill", -960, -2208)
        addBuilding("keep", "hkee", "keep", 0, 4608)
        addBuilding("smith", "hbla", "blacksmith", 2688, 2688)
        addBuilding("church", "hars", "church", -2688, 1664)
        addBuilding("workshop", "harm", "workshop", 960, -2800)
        addBuilding("west", "hbar", "west barracks", -960, -4544, true)
        addBuilding("east", "hbar", "east barracks", 960, -4544, true)
        addBuilding("upper", "hbar", "upper barracks", -192, 1536, true)
        addBuilding("royal", "hbar", "royal barracks", 768, 3712, true)

`);
// portals: no north gate; a pair between each level
sub(`            { -384, 4960, 256, 6300, -256, 6100, -384, 4700 },         -- north\n`, '');
sub(`            portal(p[5], p[6], p[7], p[8], "Portal: city")
        end`, `            portal(p[5], p[6], p[7], p[8], "Portal: city")
        end
        portal(1216, 128, 1216, 1344, "Portal: upper city")
        portal(1216, 1088, 1216, -128, "Portal: lower city")
        portal(-1600, 2496, -1344, 3776, "Portal: citadel")
        portal(-1344, 3520, -1600, 2240, "Portal: upper city")`);
// repairs bring the inner gates back too
sub('                breached = false\n', '                breached, fallenInner = false, {}\n');
if (s.includes('%')) throw new Error('percent sign crashes the editor');
for (const stale of ['SIDES[4]', '"inner"', 'PATROL[GetRandomInt']) if (s.includes(stale)) throw new Error('stale ' + stale);
const at = n => s.indexOf('function ' + n + '(');
const order = [['zoneAt','zoneOf'], ['zoneOf','orderTroops'], ['standing','passable'], ['passable','connected'], ['connected','orderTroops'],
  ['toggle','wardens'], ['listOf','wardens'], ['spawnAll','wardens'], ['wardens','tick'], ['mustered','spawnAll'], ['patrol','spawnSquad']];
for (const [a, b] of order) if (at(a) < 0 || at(a) > at(b)) throw new Error('order: ' + a + ' before ' + b);
if (s.indexOf('local rank, home') > at('patrol') || s.indexOf('local fallenInner') > at('mustered')) throw new Error('local order');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('script updated');
