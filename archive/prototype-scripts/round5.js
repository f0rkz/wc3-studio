const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function swap(a, b) { if (!s.includes(a)) throw new Error('missing: ' + a); s = s.replace(a, () => b); }
// ---- balance: a bigger, tougher guard and smaller waves
swap('local GATE_HP, TROOP_CAP, SPAWN_EVERY = 4000, 12, 30', 'local GATE_HP, TROOP_CAP, SPAWN_EVERY = 6000, 22, 25');
swap(`        local squad = { "hfoo" }
        if has("church") and math.fmod(b.squads, 3) == 0 then squad[2] = "hmpr"
        elseif has("workshop") then squad[2] = "hrif" end`, `        local squad = { "hfoo", "hfoo" }
        if has("workshop") then squad[#squad + 1] = "hrif" end
        if has("church") and math.fmod(b.squads, 2) == 0 then squad[#squad + 1] = "hmpr" end`);
swap(`            BlzSetUnitMaxHP(u, math.floor(BlzGetUnitMaxHP(u) * 0.75))
            SetWidgetLife(u, BlzGetUnitMaxHP(u))
`, '');
swap('if level and level < 2 then', 'if level and level < 3 then');
swap('local strength = 0.6 + 0.4 * #players     -- more heroes, more undead', 'local strength = 0.4 + 0.25 * #players    -- more heroes, more undead');
swap('local hp = math.floor(def[3] * strength)', 'local hp = math.floor(def[3] * 0.7 * strength)');
swap('BlzGetUnitBaseDamage(u, 0) + def[4], 0)', 'BlzGetUnitBaseDamage(u, 0) + math.floor(def[4] * 0.6), 0)');
swap('(1 + 0.05 * (wave - 1))', '(1 + 0.03 * (wave - 1))');
swap('90 + 15 * wave', '60 + 10 * wave');
swap('math.fmod(boss.clock, 20) == 0', 'math.fmod(boss.clock, 25) == 0');
swap('for _ = 1, 3 do\n                        local add', 'for _ = 1, 2 do\n                        local add');
s = s.split('countdown = "pick", 0, 0, 45').join('countdown = "pick", 0, 0, 60');
s = s.split('phase, countdown = "prep", 45').join('phase, countdown = "prep", 60');
s = s.split('45 seconds').join('60 seconds');

// ---- watchtowers on the wall beside every gate, upgraded from their own menu
swap('local gates, buildings = {}, {}', `local gates, buildings, towers = {}, {}, {}
    local TOWER_SPOTS = {
        { -576, -5440 }, { 704, -5440 },        -- south
        { -576, 5440 }, { 704, 5440 },          -- north
        { -6080, -2496 }, { -6080, -1216 },     -- harbour
        { 5984, -1216 }, { 6080, 64 },          -- east
    }`);
swap('    -- ---------------- portals', `    -- Fallen towers come back as bare scout towers in the next break.
    local function raiseTowers()
        for _, t in ipairs(towers) do
            if not alive(t.unit) then
                t.unit = CreateUnit(guard, FourCC("hwtw"), t.x, t.y, 270)
                BlzSetUnitMaxHP(t.unit, 900)
                SetWidgetLife(t.unit, 900)
            end
        end
    end

    -- ---------------- portals`);
swap('        phase, countdown = "prep", 60\n        addGold(150)', '        phase, countdown = "prep", 60\n        raiseTowers()\n        addGold(250)');
swap('        addBuilding("keep"', `        for _, spot in ipairs(TOWER_SPOTS) do towers[#towers + 1] = { x = spot[1], y = spot[2] } end
        raiseTowers()
        addBuilding("mill", "hlum", "lumber mill", -960, -2208)
        addBuilding("keep"`);
if (s.includes('%')) throw new Error('percent sign crashes the editor');
const at = n => s.indexOf('function ' + n + '(');
if (at('raiseTowers') > at('endWave') || at('alive') > at('raiseTowers')) throw new Error('order');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('ok');
