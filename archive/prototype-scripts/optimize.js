const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function sub(a, b) { if (s.split(a).length !== 2) throw new Error('not exactly once: ' + a); s = s.replace(a, () => b); }
// levers sit beside each gate, clear of the street where the fighting is
sub(`        local sx, sy
        if id == FourCC("LTg1") then sx, sy = x, y + (y < 0 and 500 or -500)
        else sx, sy = x + (x < 0 and 500 or -500), y end
`, `        local sx, sy = 5630, 554                              -- east
        if y < -5000 then sx, sy = -872, -4990                -- south
        elseif x < 0 then sx, sy = -5630, -1206 end           -- harbour
`);
// tougher waves against a smaller guard
sub('GATE_HP, TROOP_CAP, SPAWN_EVERY = 6000, 22, 25', 'GATE_HP, TROOP_CAP, SPAWN_EVERY = 6000, 16, 30');
sub('local strength = 0.4 + 0.25 * #players', 'local strength = 0.5 + 0.3 * #players');
// districts fall more slowly, warn first, and ignore undead still crowding a gate
sub(`                if count(foes, d) >= 4 and count(friends, d) == 0 then d.threat = d.threat + 1
                else d.threat = 0 end
                if d.threat >= 10 then overrun(d) end`, `                if count(deep, d) >= 5 and count(friends, d) == 0 then d.threat = d.threat + 1
                else d.threat = 0 end
                if d.threat == 6 then
                    say("|cffff8000The " .. d.name .. " is under threat!|r")
                    PingMinimap(d.cx, d.cy, 6)
                end
                if d.threat >= 20 then overrun(d) end`);
sub(`        flee(all)
`, `        flee(all)
        local deep = {}      -- undead well inside the walls, not just through a gate
        for _, u in ipairs(foes) do
            local near = false
            for _, side in ipairs(SIDES) do
                if (GetUnitX(u) - side.gate.x) ^ 2 + (GetUnitY(u) - side.gate.y) ^ 2 < 1000 ^ 2 then near = true end
            end
            if not near then deep[#deep + 1] = u end
        end
`);
// clear both of the merchant's possible default stocks before adding ours
sub('{ "stwp", "bspd", "dust", "tret", "prvt", "cnob", "stel", "pnvl", "shea", "spro", "pinv" }',
    '{ "stwp", "bspd", "dust", "tret", "prvt", "cnob", "stel", "pnvl", "shea", "spro", "pinv",\n            "phea", "pman", "wneg", "gemt" }');
if (s.includes('%')) throw new Error('percent sign crashes the editor');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('script ok');
