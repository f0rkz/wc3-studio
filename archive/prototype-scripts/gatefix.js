const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function sub(a, b) { if (s.split(a).length !== 2) throw new Error('not exactly once: ' + a); s = s.replace(a, () => b); }
sub('    local function orderEnemy(u, defenders)\n', `    local stalled = {}      -- where each undead outside was last seen, and for how long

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
`);
sub(`        local outer, mine = side.gate, zoneOf(u)\n`, `        local outer, mine = side.gate, zoneOf(u)
        if mine == -1 and passable(outer) then
            enter(u, key, idle, outer, side.out, defenders)
            return
        end
`);
sub('            raiders[GetHandleId(u)] = nil\n', '            raiders[GetHandleId(u)] = nil\n            stalled[GetHandleId(u)] = nil\n');
if (s.includes('%')) throw new Error('percent sign crashes the editor');
const at = n => s.indexOf('function ' + n + '(');
for (const n of ['nearest', 'zoneOf', 'passable']) if (at(n) < 0 || at(n) > at('enter')) throw new Error('order ' + n);
if (s.indexOf('local stalled') > s.indexOf('stalled[GetHandleId(u)]')) throw new Error('order stalled');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('ok');
