const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function swap(a, b) { if (!s.includes(a)) throw new Error('missing: ' + a); s = s.replace(a, () => b); }
function block(from, to, text) {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0 || b < a) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
}
swap('first playable slice (south gate, three waves), 1 to 4 players.', 'south gate, ten waves, 1 to 4 players.');
swap('local lastGold, enemyState, underAttack = {}, {}, false', `local lastGold, enemyState, underAttack = {}, {}, false
    local bosses, beat = {}, 0      -- boss units on the field, and a one-second counter`);

block('    local WAVES = {', '    local function orderEnemy(u, defenders)',
`    -- Numbers are for two players or so; they shrink or grow with the player count.
    local WAVES = {
        { { "ugho", 10 }, boss = { "ugho", "Gorefang", 700, 8, 1.6 } },
        { { "ugho", 14 }, { "ucry", 3 }, boss = { "ucry", "Skitterqueen", 1100, 10, 1.6 } },
        { { "ugho", 16 }, { "ucry", 5 }, { "uabo", 2 }, boss = { "uabo", "The Stitcher", 1800, 14, 1.5 } },
        { { "ugho", 18 }, { "ucry", 6 }, { "uabo", 3 }, { "umtw", 1 }, boss = { "ugho", "Rotclaw", 2000, 22, 2.0 } },
        { { "ugho", 20 }, { "ucry", 8 }, { "uabo", 4 }, { "umtw", 1 }, boss = { "ucry", "Venomfang", 2200, 20, 1.8 },
            major = { "Ucrl", "Anubrekh the Gatebreaker", 7000, 40, 1.8, "ucry" } },
        { { "ugho", 22 }, { "ucry", 8 }, { "uabo", 4 }, { "umtw", 2 }, boss = { "uabo", "Gutmaw", 3000, 28, 1.6 } },
        { { "ugho", 22 }, { "ucry", 10 }, { "uabo", 6 }, { "umtw", 2 }, boss = { "ucry", "Broodmother", 3400, 30, 1.9 } },
        { { "ugho", 26 }, { "ucry", 12 }, { "uabo", 7 }, { "umtw", 2 }, boss = { "ugho", "Ravager", 3800, 38, 2.2 } },
        { { "ugho", 28 }, { "ucry", 14 }, { "uabo", 8 }, { "umtw", 3 }, boss = { "uabo", "Patchwork Horror", 5000, 45, 1.8 } },
        { { "ugho", 30 }, { "ucry", 14 }, { "uabo", 10 }, { "umtw", 3 }, boss = { "uabo", "The Butcher", 5500, 48, 1.8 },
            major = { "Udea", "Lord Morthis, the Fallen", 16000, 70, 2.0, "uabo" } },
    }

`);

// spawning, bosses and their powers
block('    local function spawnEnemy(id)', '    -- ---------------- loot',
`    local function spawnEnemy(id)
        local u = CreateUnit(undead, FourCC(id), GetRandomReal(-400, 400),
            GetRandomReal(-8500, -7900), 90)
        RemoveGuardPosition(u)
        -- the rank and file toughen a little every wave
        local hp = math.floor(BlzGetUnitMaxHP(u) * (1 + 0.05 * (wave - 1)))
        BlzSetUnitMaxHP(u, hp)
        SetWidgetLife(u, hp)
        GroupAddUnit(enemies, u)
        orderEnemy(u, {})
        return u
    end

    local function spawnBoss(def, major)
        local u = spawnEnemy(def[1])
        local strength = 0.6 + 0.2 * #players
        local hp = math.floor(def[3] * strength)
        if IsUnitType(u, UNIT_TYPE_HERO) then
            SetHeroLevel(u, wave, false)
            BlzSetHeroProperName(u, def[2])
        else
            BlzSetUnitName(u, def[2])
        end
        BlzSetUnitMaxHP(u, hp)
        SetWidgetLife(u, hp)
        BlzSetUnitBaseDamage(u, BlzGetUnitBaseDamage(u, 0) + def[4], 0)
        SetUnitScale(u, def[5], def[5], def[5])
        SetUnitVertexColor(u, 255, major and 90 or 170, major and 90 or 90, 255)
        bosses[#bosses + 1] = { unit = u, name = def[2], major = major, adds = def[6], clock = 0 }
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
                        "Abilities\\\\Spells\\\\Human\\\\ThunderClap\\\\ThunderClapCaster.mdl", x, y))
                    local victims = listOf(troops)
                    for _, p in ipairs(players) do victims[#victims + 1] = heroes[GetPlayerId(p)] end
                    for _, v in ipairs(victims) do
                        if alive(v) and (GetUnitX(v) - x) ^ 2 + (GetUnitY(v) - y) ^ 2 < 400 ^ 2 then
                            UnitDamageTarget(u, v, 90 + 15 * wave, false, false,
                                ATTACK_TYPE_NORMAL, DAMAGE_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS)
                        end
                    end
                end
                if math.fmod(boss.clock, 20) == 0 then
                    for _ = 1, 3 do
                        local add = spawnEnemy(boss.adds)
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

`);

// loot and rewards for bosses
swap(`        if GetUnitTypeId(u) == FourCC("Udre") then
            drop("epic", x, y)
            drop("rare", x, y)
            return
        end`, `        local boss = bossOf(u)
        if boss then
            if boss.major then
                for _ = 1, #players do drop("epic", x, y) end
                drop("rare", x, y)
            else
                drop(wave < 4 and "uncommon" or "rare", x, y)
                drop("common", x, y)
            end
            return
        end`);
swap('addGold(GetUnitTypeId(u) == FourCC("Udre") and 200 or 8)',
  `local boss = bossOf(u)
            if boss then
                addGold(boss.major and 500 or 60 + 15 * wave)
                say(boss.name .. " has been slain!")
            else
                addGold(8)
            end`);

// wave queue: troops first, then the bosses
swap('local count = entry[2]\n            if entry[1] ~= "Udre" then count = math.floor(count * strength + 0.5) end',
  'local count = math.floor(entry[2] * strength + 0.5)');
swap('pending = #queue', `queue[#queue + 1] = WAVES[wave].boss
        if WAVES[wave].major then queue[#queue + 1] = WAVES[wave].major end
        pending = #queue
        bosses = {}`);
swap('spawnEnemy(queue[nextIndex])', `local entry = queue[nextIndex]
                    if type(entry) == "string" then spawnEnemy(entry)
                    else spawnBoss(entry, entry == WAVES[wave].major) end`);
swap(`        if phase ~= "over" then orderTroops() end`, `        beat = beat + 1
        if phase ~= "over" and math.fmod(beat, 2) == 0 then orderTroops() end`);
swap('            orderEnemies()\n', '            orderEnemies()\n            bossPowers()\n');
swap('        onChat("-ready",', `        -- testing aid: -wave 5 makes wave 5 the next one
        local skip = CreateTrigger()
        for _, p in ipairs(players) do TriggerRegisterPlayerChatEvent(skip, p, "-wave ", false) end
        TriggerAddAction(skip, function()
            local n = tonumber(string.sub(GetEventPlayerChatString(), 7))
            if phase == "prep" and n and WAVES[n] then
                wave = math.floor(n) - 1
                say("Next wave set to " .. math.floor(n) .. ".")
            end
        end)
        onChat("-ready",`);
if (s.includes('%')) throw new Error('percent sign crashes the editor');
if (s.includes('Udre')) throw new Error('stale boss reference');
// locals must be declared before the functions that use them
const at = n => s.indexOf('local function ' + n + '(');
for (const [a, b] of [['listOf','bossPowers'], ['nearest','orderEnemy'], ['orderEnemy','spawnEnemy'], ['spawnEnemy','spawnBoss'],
  ['bossOf','lootFrom'], ['lootFrom','onDeath'], ['bossPowers','tick'], ['vendors','setup'], ['syncGold','addGold'], ['syncUpgrades','tick']])
  if (at(a) < 0 || at(b) < 0 || at(a) > at(b)) throw new Error('order: ' + a + ' must precede ' + b);
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('ok', s.split('\n').length, 'lines');
