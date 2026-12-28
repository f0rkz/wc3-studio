const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
const a = s.indexOf('    local function vendors()'), b = s.indexOf('    local function frontNames()');
if (a < 0 || b < a) throw new Error('markers');
s = s.slice(0, a) + `    local function vendors()
        -- blank buildings given a shop ability: a goblin merchant's own goods cannot be removed
        local function vendor(x, y, text, items)
            floating(text, x, y)
            local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("ngwr"), x, y, 270)
            BlzSetUnitSkin(u, FourCC("ngme"))
            BlzSetUnitName(u, text)
            SetUnitInvulnerable(u, true)
            for _, ability in ipairs({ "Aneu", "Asid", "Apit" }) do UnitAddAbility(u, FourCC(ability)) end
            SetItemTypeSlots(u, 11)
            for _, id in ipairs(items) do AddItemToStock(u, FourCC(id), 1, 1) end
        end
        vendor(-480, -1000, "Quartermaster", { "phea", "pman", "pnvl", "shea", "sman", "spro", "stwp", "pinv" })
        vendor(480, -1000, "Armorer", { "rat9", "rde4", "rlif", "brac", "ciri", "bgst", "belv", "rwiz", "evtl" })
    end

` + s.slice(b);
if (s.includes('%')) throw new Error('percent sign crashes the editor');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('vendors ok');
