const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function sub(a, b) { if (s.split(a).length !== 2) throw new Error('not exactly once: ' + a); s = s.replace(a, () => b); }
sub('            enemyState[GetHandleId(u)] = nil\n', '            enemyState[GetHandleId(u)] = nil\n            raiders[GetHandleId(u)] = nil\n');
sub('    local function orderEnemy(u, defenders)\n', `    -- ---------------- raiders: they run past the soldiers to sack one district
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

    local function orderEnemy(u, defenders)
`);
sub(`        local outer, mine = side.gate, zoneOf(u)\n`, `        local outer, mine = side.gate, zoneOf(u)
        if raiders[key] and (mine >= 0 or passable(outer)) and raid(u, key, idle, mine, outer) then return end
`);
sub(`                    if type(entry) == "string" then spawnEnemy(entry, front)
`, `                    if type(entry) == "string" then
                        local u = spawnEnemy(entry, front)
                        if math.fmod(nextIndex, 3) == 0 then      -- every third one is a raider
                            raiders[GetHandleId(u)] = {}
                            enemyState[GetHandleId(u)] = nil
                            orderEnemy(u, {})
                        end
`);
sub(`        spawnAll()
    end

    local function endWave()`, `        raidTarget = pickRaidTarget(SIDES[fronts[1]].gate)
        if raidTarget then
            say("|cffff8000Raiders are making for the " .. raidTarget.name .. "!|r")
            PingMinimap(raidTarget.cx, raidTarget.cy, 8)
        end
        spawnAll()
    end

    local function endWave()`);
if (s.includes('%')) throw new Error('percent sign crashes the editor');
const at = n => s.indexOf('function ' + n + '(');
for (const n of ['within', 'connected', 'zoneOf', 'zoneAt', 'listOf', 'passable']) if (at(n) < 0 || at(n) > at('homesIn')) throw new Error('order ' + n);
if (at('say') > at('startWave') || s.indexOf('local raiders') > at('onDeath')) throw new Error('order');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('ok');
