// Writes a diagnostic copy of a map: setup progress and errors go to CustomMapData/siege/log.txt
const fs = require('fs');
let lua = fs.readFileSync('map/now/war3map.lua', 'utf8').replace(/\r/g, '');
function sub(a, b) { if (!lua.includes(a)) throw new Error('missing: ' + a); lua = lua.replace(a, () => b); }
sub(`    local originalInitBlizzard = InitBlizzard`, `    local trace = {}
    local function note(text)
        trace[#trace + 1] = string.sub(tostring(text), 1, 250)
        PreloadGenClear()
        PreloadGenStart()
        for _, line in ipairs(trace) do Preload(line) end
        PreloadGenEnd("siege\\\\log.txt")
        DisplayTimedTextToPlayer(Player(0), 0, 0, 60, tostring(text))
    end

    local originalInitBlizzard = InitBlizzard`);
sub(`            DestroyTimer(GetExpiredTimer())
            setup()`, `            DestroyTimer(GetExpiredTimer())
            note("setup starting")
            local ok, err = pcall(setup)
            note(ok and "setup finished" or ("setup failed: " .. tostring(err)))`);
for (const name of ['syncGold', 'vendors', 'raiseTown']) sub(`        ${name}()\n`, `        note("before ${name}")\n        ${name}()\n`);
sub(`        EnumDestructablesInRect`, `        note("before gates")\n        EnumDestructablesInRect`);
sub(`        addBuilding("mill"`, `        note("before buildings, gates " .. #gates)\n        addBuilding("mill"`);
sub(`        for _, p in ipairs(players) do askClass(p) end`, `        note("asking classes, players " .. #players)\n        for _, p in ipairs(players) do askClass(p) end`);
fs.writeFileSync('map/debug.lua', lua.replace(/\n/g, '\r\n'));
// note() must be defined before setup() for setup to see it
const from = lua.indexOf('    local trace = {}'), to = lua.indexOf('    local originalInitBlizzard = InitBlizzard');
const def = lua.slice(from, to);
lua = lua.slice(0, from) + lua.slice(to);
lua = lua.replace(/^do\n/m, () => 'do\n' + def);
fs.writeFileSync('map/debug.lua', lua.replace(/\n/g, '\r\n'));
