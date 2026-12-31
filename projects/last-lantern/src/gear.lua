-- Equipment and the bag (I): eleven slots, a grid of 24, five rarities with random bonuses, and drops. Everything a hero owns
-- is in the bag. The game's six item slots are a hot bar: supplies are put there from the bag to be
-- used quickly. Only the Spirit Flame is an item in its own right.
Gear = {}
do
    local CELLS, COLUMNS = 24, 6
    -- the places to wear things, and the kinds of gear: two places each take a ring or a trinket
    local SLOTS = { "head", "chest", "gloves", "legs", "cloak", "ring1", "ring2", "trinket1", "trinket2",
        "weapon", "offhand" }
    local GEAR_KINDS = { "head", "chest", "gloves", "legs", "cloak", "weapon", "offhand", "ring", "trinket" }
    local WORN_AS = { ring1 = "ring", ring2 = "ring", trinket1 = "trinket", trinket2 = "trinket" }
    local PAIRS = { ring = { "ring1", "ring2" }, trinket = { "trinket1", "trinket2" } }
    local SLOT_NAMES = { head = "Head", chest = "Chest", gloves = "Gloves", legs = "Legs and boots",
        cloak = "Cloak", weapon = "Weapon", offhand = "Offhand", ring = "Ring", trinket = "Trinket" }
    local CLASSES = { "Hmkg", "Hpal", "Hjai", "Hvwd" }
    local CLASS_NAMES = { Hmkg = "Protector", Hpal = "Paladin", Hjai = "Mage", Hvwd = "Scout" }
    local RARITY = {
        { name = "Common", color = "|cffffffff", sell = 25 },
        { name = "Uncommon", color = "|cff40d040", sell = 75 },
        { name = "Rare", color = "|cff50a0ff", sell = 200 },
        { name = "Epic", color = "|cffc060ff", sell = 600 },
        { name = "Legendary", color = "|cffff8000", sell = 1500 },
    }
    -- random bonuses: how many a piece carries goes by its rarity
    local BONUSES = { 0, 1, 2, 2, 3 }
    -- { letter in the save, ending for the name, field, amount by rarity r and item level l }
    local AFFIXES = {
        { "a", "of Vigor", "hp", function(r, l) return 20 * r + 2 * l end },
        { "b", "of Clarity", "mana", function(r, l) return 15 * r + l end },
        { "c", "of Might", "str", function(r, l) return r + math.floor(l / 6) end },
        { "d", "of Grace", "agi", function(r, l) return r + math.floor(l / 6) end },
        { "e", "of Wits", "int", function(r, l) return r + math.floor(l / 6) end },
        { "f", "of Ruin", "damage", function(r, l) return 2 * r + math.floor(l / 4) end },
        { "g", "of the Guard", "armor", function(r) return r >= 4 and 2 or 1 end },
        { "h", "of the Bulwark", "block", function(r) return 3 * r end },
        { "i", "of Thorns", "thorns", function(r, l) return 6 * r + l end },
        { "j", "of Sorcery", "spell", function(r, l) return 2 * r + math.floor(l / 5) end },
        { "k", "of Haste", "haste", function(r) return 2 * r end },
        { "l", "of Mending", "regen", function(r, l) return r + math.floor(l / 5) end },
        { "m", "of Insight", "mregen", function(r) return math.floor((r + 1) / 2) end },
        { "n", "of Swiftness", "speed", function(r) return 8 * r end },
        { "o", "of Leeching", "leech", function(r, l) return 2 * r + math.floor(l / 4) end },
        { "p", "of Fortune", "gold", function(r) return 3 * r end },
    }
    local BYLETTER = {}
    for _, a in ipairs(AFFIXES) do BYLETTER[a[1]] = a end
    local ARMOR_NAMES = {
        head = { "Leather Cap", "Iron Helm", "Keeper's Hood", "Crown of Embers", "Crown of the First Keeper" },
        chest = { "Padded Jerkin", "Ringmail", "Warden's Plate", "Beaconplate", "Heart of the Beacon" },
        gloves = { "Work Gloves", "Studded Grips", "Keeper's Gauntlets", "Hands of the Flame", "Wickbinder's Grasp" },
        legs = { "Worn Boots", "Marching Greaves", "Fogwalker Boots", "Stride of the Dawn", "Treads of the Last Road" },
        cloak = { "Wool Cloak", "Oiled Mantle", "Mistweave Cloak", "Mantle of the Last Light", "Shroud of the Sleeper" },
        ring = { "Copper Band", "Iron Signet", "Keeper's Ring", "Ember Loop", "Ring of the First Flame" },
        trinket = { "Lucky Tooth", "Bone Charm", "Wardstone", "Lantern Shard", "Eye of the Sleeper" },
    }
    local CLASS_ITEMS = {
        weapon = {
            Hmkg = { "Smith's Hammer", "Iron Maul", "Gatebreaker", "Hammer of the Hill King", "Oathkeeper's Anvil" },
            Hpal = { "Chapel Mace", "Blessed Flail", "Dawnstar", "Sunfall", "Morningwarden" },
            Hjai = { "Ash Rod", "Tidewood Staff", "Stormglass Staff", "Staff of the First Keeper", "Rod of the Drowned Moon" },
            Hvwd = { "Hunting Bow", "Yew Longbow", "Moonstring", "Silence of the Wood", "Whisper of the First Frost" },
        },
        offhand = {
            -- for the offhand the three are kinds, not ranks
            Hmkg = { "Kite Shield", "Tower Shield", "Spiked Shield" },
            Hpal = { "Chapel Shield", "Libram", "Reliquary" },
            Hjai = { "Glass Orb", "Tide Orb", "Frost Orb" },
            Hvwd = { "Flame Arrows", "Frost Arrows", "Silver Arrows" },
        },
    }
    -- by name: armor by its rank, and so are weapons; an offhand by its kind
    local ICONS = {
        head = { "BTNshoddycap", "BTNguardsmanhelmet", "BTNhoodofcunning", "BTNshatteredscourgelordscrown", "BTNcrownoftheresolutemonarch" },
        chest = { "BTNfrailleatherarmor", "BTNsteelarmor", "BTNblackrocksteelplate", "BTNsanctifiedchestplate", "BTNdiamondadornedchestplate" },
        gloves = { "BTNdeerskingloves", "BTNirongripgauntlets", "BTNcrusadersgauntlets", "BTNglovesoftheflamewalker", "BTNglovesofthespellbinder" },
        legs = { "BTNwornthievesboots", "BTNrustyplatedboots", "BTNblightweaverboots", "BTNcitrineadornedboots", "BTNdeathbringersboots" },
        cloak = { "BTNcloak", "BTNmantle", "BTNmantleofintelligence", "BTNmantleofthehighborne", "BTNdecrepitsorcerersmantle" },
        ring = { "BTNgoldring", "BTNringlionhead", "BTNringofsacredmagic", "BTNringofthefirelands", "BTNringofholyfire" },
        trinket = { "BTNcharm", "BTNinfectiousghoulcharm", "BTNenchantedgemstone", "BTNmoonstone", "BTNtwilightopalorb" },
    }
    local CLASS_ICONS = {
        weapon = {
            Hmkg = { "BTNhammer", "BTNhammer", "BTNstormhammer", "BTNstormhammer", "BTNhammerofthesilverhand" },
            Hpal = { "BTNmonasterymace2", "BTNhugeflail", "BTNmonasterymace2", "BTNhugeflail", "BTNhammerofthesilverhand" },
            Hjai = { "BTNwandoftheapprentice", "BTNstaffofpreservation", "BTNdalarandiamondstaff", "BTNstaffofjordan", "BTNstaffofarcanehunger" },
            Hvwd = { "BTNimprovedbows", "BTNskeletalbow", "BTNdeathseekerbow", "BTNforsakenplaguebow", "BTNcoldbringersreach" },
        },
        offhand = {
            Hmkg = { "BTNphalanxshield", "BTNdesecratedtowershield", "BTNthornshield" },
            Hpal = { "BTNshieldofthescarletcrusade", "BTNmanual", "BTNperiapt1" },
            Hjai = { "BTNcrystalball", "BTNorbofslowness", "BTNorboffrost" },
            Hvwd = { "BTNflamingarrows", "BTNcoldarrows", "BTNrainofarrows" },
        },
    }
    local ATTR = { "Strength", "Agility", "Intelligence" }
    local GRADE = { "Crude", "Fine", "Keeper's", "Dawnforged", "Beaconwrought" }
    -- item is what stands for the supply on the hot bar
    local SUPPLIES = {
        health = { name = "Healing Draught", icon = "BTNPotionGreenSmall", about = "Restores half your health.",
            item = "phea" },
        mana = { name = "Mana Draught", icon = "BTNPotionBlueSmall", about = "Restores half your mana.",
            item = "pman" },
        scroll = { name = "Scroll of Homecoming", icon = "BTNScrollOfTownPortal",
            about = "Returns you to the last village you visited.", item = "shas" },
    }
    local KINDS = { "health", "mana", "scroll" }
    local LANTERN = "kymn"
    local ours = {}              -- hot bar items the script made, by item
    -- what quests, chests and bosses used to hand over as items
    local REWARDS = {
        phea = { supply = "health" }, pman = { supply = "mana" },
        rst1 = { "gloves", 2, 1 }, rag1 = { "legs", 2, 2 }, rin1 = { "cloak", 2, 3 }, rde1 = { "chest", 2, 1 },
        rde2 = { "chest", 3, 1 }, rat6 = { "gloves", 3, 1 }, gcel = { "gloves", 3, 2 }, rlif = { "cloak", 3, 1 },
        prvt = { "chest", 3, 1 }, bgst = { "legs", 3, 1 }, belv = { "legs", 3, 2 }, ciri = { "cloak", 3, 3 },
        cnob = { "head", 4, 1 },
    }

    -- armor can also come made for one class, for its spells: kind 1 power, kind 2 haste
    local FOCUS = {
        Hmkg = { "Warcry", "Drillmaster's" }, Hpal = { "Dawnsworn", "Vigilant" },
        Hjai = { "Emberwoven", "Quickthought" }, Hvwd = { "Huntmaster's", "Fleetfoot" },
    }
    local FOCUS_SLOTS = { head = true, chest = true, gloves = true, cloak = true }
    local POWER_CAP, HASTE_CAP = 60, 40    -- in 100, from everything worn

    local game
    local windows, heroes = {}, {}       -- windows by player id, heroes in join order

    local function classOf(u)
        for _, c in ipairs(CLASSES) do
            if GetUnitTypeId(u) == FourCC(c) then return c end
        end
        return nil
    end

    -- an entry is gear { slot, class, rarity, level, attr } or a stack of supplies { supply, count }
    local function name(e)
        if e.supply then return SUPPLIES[e.supply].name end
        local ending = ""
        if e.affix and e.affix ~= "" and e.rarity < 5 and not e.focus then
            ending = " " .. BYLETTER[string.sub(e.affix, 1, 1)][2]
        end
        if e.slot == "offhand" then return GRADE[e.rarity] .. " " .. CLASS_ITEMS.offhand[e.class][e.attr] .. ending end
        if e.focus then return FOCUS[e.class][e.focus] .. " " .. ARMOR_NAMES[e.slot][e.rarity] end
        local list = e.class and CLASS_ITEMS[e.slot][e.class] or ARMOR_NAMES[e.slot]
        return list[e.rarity] .. ending
    end

    local function icon(e)
        local file
        if e.supply then file = SUPPLIES[e.supply].icon
        elseif e.slot == "offhand" then file = CLASS_ICONS.offhand[e.class][e.attr]
        elseif e.slot == "weapon" then file = CLASS_ICONS.weapon[e.class][e.rarity]
        else file = ICONS[e.slot][e.rarity] end
        return "ReplaceableTextures\\CommandButtons\\" .. file .. ".blp"
    end

    local function stats(e)
        local r, l = e.rarity, e.level
        local s = { hp = 0, mana = 0, attr = 0, damage = 0, armor = 0, block = 0, thorns = 0, kind = e.attr, power = 0, haste = 0,
            str = 0, agi = 0, int = 0, spell = 0, regen = 0, mregen = 0, speed = 0, leech = 0, gold = 0 }
        local points = r + math.floor(l / 4)
        if e.slot == "weapon" then
            s.damage, s.attr = 5 * r + 2 * l, r - 1
        elseif e.slot == "offhand" then
            local shield = (r >= 3 and 2 or 1)
            if e.class == "Hmkg" then
                if e.attr == 1 then s.armor, s.hp = shield, 30 * r + 3 * l
                elseif e.attr == 2 then s.block, s.hp = 5 * r, 20 * r
                else s.thorns, s.armor = 10 * r + l, 1 end
            elseif e.class == "Hpal" then
                if e.attr == 1 then s.armor, s.hp, s.block = shield, 25 * r + 3 * l, 3 * r
                elseif e.attr == 2 then s.attr, s.mana, s.kind = points, 25 * r, 3
                else s.attr, s.hp, s.kind = points, 25 * r, 1 end
            elseif e.class == "Hjai" then
                s.attr, s.damage, s.mana, s.kind = points, 2 * r, 20 * r, 3
            else
                s.arrow, s.power, s.damage, s.kind = e.attr, r, r, 2
                s.attr = r
            end
        elseif e.slot == "ring" then
            s.attr, s.damage = points, r
        elseif e.slot == "trinket" then
            s.hp, s.mana = 20 * r + 2 * l, 15 * r
        else
            s.attr = points
            s.hp = (e.slot == "chest" and 60 or 25) * r + 3 * l
            if e.slot == "chest" and r >= 3 then s.armor = 1 end
            if e.slot == "cloak" then s.mana = 25 * r end
            if e.focus then
                -- a focus gives up some body for what it does to spells
                s.attr, s.hp, s.armor = math.floor(points / 2), math.floor(s.hp / 2), 0
                if e.focus == 1 then s.power = 4 * r + math.floor(l / 3)
                else s.haste = 3 * r + 2 end
            end
        end
        for letter in string.gmatch(e.affix or "", ".") do
            local a = BYLETTER[letter]
            s[a[3]] = s[a[3]] + a[4](r, l)
        end
        return s
    end

    -- where a piece goes: a ring or trinket takes an empty place, else the one last chosen
    local function placeFor(h, e, aim)
        local two = PAIRS[e.slot]
        if not two then return e.slot end
        if not h.gear[two[1]] then return two[1] end
        if not h.gear[two[2]] then return two[2] end
        return WORN_AS[aim] == e.slot and aim or two[1]
    end

    -- "\37" is the percent sign, which a script may not hold as itself
    local PCT = "\37"
    local GOOD, BAD, MIXED, DIM = "|cff40ff40", "|cffff5050", "|cffffcc00", "|cffa0a0a0"
    -- every number gear can give, in the order it is shown, with what a player is told it does
    local STATS = {
        { "damage", "damage (attacks and spells)" },
        { "armor", "armor class" },
        { "hp", "health" },
        { "mana", "mana" },
        { "str", "Strength" },
        { "agi", "Agility" },
        { "int", "Intelligence" },
        { "spell", PCT .. " spell damage and healing" },
        { "haste", PCT .. " shorter spell cooldowns" },
        { "regen", "health regained a second" },
        { "mregen", "mana regained a second" },
        { "leech", "health healed by each hit" },
        { "block", PCT .. " less damage taken", 50 },
        { "thorns", "damage back to attackers" },
        { "speed", "movement speed", 60 },
        { "gold", "gold from each kill" },
        { "burn", "splash damage on each hit" },
        { "slow", "seconds that hits slow" },
        { "undead", PCT .. " more damage to the undead" },
    }
    local ATTR_KEYS = { "str", "agi", "int" }

    -- what a set of worn pieces adds up to
    local function totals(gear)
        local t = {}
        for _, stat in ipairs(STATS) do t[stat[1]] = 0 end
        for _, e in pairs(gear) do
            local s = stats(e)
            for _, key in ipairs({ "damage", "armor", "hp", "mana", "str", "agi", "int", "spell", "haste", "regen",
                "mregen", "leech", "block", "thorns", "speed", "gold" }) do
                t[key] = t[key] + s[key]
            end
            t[ATTR_KEYS[s.kind]] = t[ATTR_KEYS[s.kind]] + s.attr
            if s.arrow == 1 then t.burn = t.burn + 12 * s.power
            elseif s.arrow == 2 then t.slow = t.slow + 1 + s.power
            elseif s.arrow == 3 then t.undead = t.undead + 10 + 8 * s.power
            else t.spell = t.spell + s.power end
        end
        t.spell, t.haste = math.min(POWER_CAP, t.spell), math.min(HASTE_CAP, t.haste)
        for _, stat in ipairs(STATS) do
            if stat[3] then t[stat[1]] = math.min(stat[3], t[stat[1]]) end
        end
        return t
    end

    local function amount(stat, n)
        local space = string.sub(stat[2], 1, 1) == PCT and "" or " "
        return (n > 0 and "+" or "") .. n .. space .. stat[2]
    end

    local function describe(e)
        if e.supply then return "|cffffcc00" .. name(e) .. "|r x" .. e.count .. "|n" .. SUPPLIES[e.supply].about end
        local r = RARITY[e.rarity]
        local text = r.color .. name(e) .. "|r|n" .. r.name .. " " .. SLOT_NAMES[e.slot] .. ", item level " .. e.level
        if e.class then text = text .. " (" .. CLASS_NAMES[e.class] .. " only)" end
        local t = totals({ e })
        for _, stat in ipairs(STATS) do
            if t[stat[1]] ~= 0 then text = text .. "|n" .. amount(stat, t[stat[1]]) end
        end
        return text
    end

    -- what would change if e took this place: a line for each number, and whether it is all to the good
    local function changes(h, e, slot)
        local trial = {}
        for key, worn in pairs(h.gear) do trial[key] = worn end
        trial[slot] = e
        local before, after = totals(h.gear), totals(trial)
        local lines, up, down = "", false, false
        for _, stat in ipairs(STATS) do
            local n = after[stat[1]] - before[stat[1]]
            if n > 0 then lines, up = lines .. "|n" .. GOOD .. amount(stat, n) .. "|r", true end
            if n < 0 then lines, down = lines .. "|n" .. BAD .. amount(stat, n) .. "|r", true end
        end
        return lines, up, down
    end

    -- the places a piece could go, the one Equip would use first
    local function places(h, e, aim)
        local two = PAIRS[e.slot]
        if not two then return { e.slot } end
        local first = placeFor(h, e, aim)
        if not h.gear[first] then return { first } end
        return { first, first == two[1] and two[2] or two[1] }
    end

    local function usable(h, e)
        return not e.class or e.class == classOf(h.unit)
    end

    local function comparison(h, e, aim)
        if not usable(h, e) then return "|n|n" .. BAD .. "Only a " .. CLASS_NAMES[e.class] .. " can use this.|r" end
        local text = ""
        for _, slot in ipairs(places(h, e, aim)) do
            local worn = h.gear[slot]
            local lines, up, down = changes(h, e, slot)
            local head = worn and ("In place of " .. RARITY[worn.rarity].color .. name(worn) .. "|r:")
                or ("Nothing worn there now:")
            local verdict = up and down and (MIXED .. "Better in some ways, worse in others|r")
                or up and (GOOD .. "Better all round|r")
                or down and (BAD .. "Worse all round|r")
                or (DIM .. "No difference|r")
            text = text .. "|n|n" .. head .. "|n" .. verdict .. lines
        end
        if e.slot == "offhand" and h.lantern then
            text = text .. "|n|n" .. DIM .. "Your offhand counts once the flame is set down.|r"
        end
        return text
    end

    -- the sign in a bag cell's corner: whether there is somewhere this piece would help
    local function sign(h, e)
        if not usable(h, e) then return DIM .. "x|r" end
        local mixed, worse = false, false
        for _, slot in ipairs(places(h, e)) do
            local _, up, down = changes(h, e, slot)
            if up and not down then return GOOD .. "+|r" end
            mixed, worse = mixed or (up and down), worse or (down and not up)
        end
        return mixed and (MIXED .. "+/-|r") or worse and (BAD .. "-|r") or ""
    end

    -- take back what was last given, then give what is worn now
    local function apply(h)
        local u, old = h.unit, h.worn or { hp = 0, mana = 0, str = 0, agi = 0, int = 0, damage = 0, armor = 0 }
        local new = { hp = 0, mana = 0, str = 0, agi = 0, int = 0, damage = 0, armor = 0 }
        local keys = { "str", "agi", "int" }
        local fx = { block = 0, thorns = 0, power = 0, spell = 0, haste = 0, regen = 0, mregen = 0, speed = 0, leech = 0,
            gold = 0 }
        for slot, e in pairs(h.gear) do
            -- the Spirit Flame takes the offhand: whatever was there waits
            if not (slot == "offhand" and h.lantern) then
                local s = stats(e)
                new.hp, new.mana = new.hp + s.hp, new.mana + s.mana
                new.damage, new.armor = new.damage + s.damage, new.armor + s.armor
                new[keys[s.kind]] = new[keys[s.kind]] + s.attr
                for _, key in ipairs(keys) do new[key] = new[key] + s[key] end
                for _, key in ipairs({ "regen", "mregen", "speed", "leech", "gold" }) do fx[key] = fx[key] + s[key] end
                fx.spell = math.min(POWER_CAP, fx.spell + s.spell)
                fx.block, fx.thorns = fx.block + s.block, fx.thorns + s.thorns
                fx.haste = math.min(HASTE_CAP, fx.haste + s.haste)
                if s.arrow then fx.arrow, fx.power = s.arrow, s.power
                else fx.spell = math.min(POWER_CAP, fx.spell + s.power) end
            end
        end
        h.fx = fx
        fx.speed = math.min(60, fx.speed)
        SetUnitMoveSpeed(u, GetUnitDefaultMoveSpeed(u) + fx.speed)
        SetHeroStr(u, GetHeroStr(u, false) + new.str - old.str, true)
        SetHeroAgi(u, GetHeroAgi(u, false) + new.agi - old.agi, true)
        SetHeroInt(u, GetHeroInt(u, false) + new.int - old.int, true)
        BlzSetUnitMaxHP(u, BlzGetUnitMaxHP(u) + new.hp - old.hp)
        BlzSetUnitMaxMana(u, BlzGetUnitMaxMana(u) + new.mana - old.mana)
        h.worn, h.gearDamage, h.gearArmor = new, new.damage, new.armor
    end

    local function current(w)
        return Sheet.current(GetPlayerId(w.owner))
    end

    local function refresh(w)
        local mine = GetLocalPlayer() == w.owner
        local h = current(w)
        BlzFrameSetVisible(w.open, mine and h ~= nil and not Cinema.running)
        BlzFrameSetVisible(w.panel, mine and w.shown and h ~= nil and not Cinema.running)
        BlzFrameSetVisible(w.down, mine and h ~= nil and h.lantern == true and not w.shown and not Cinema.running)
        -- the bag is wide enough to lie under the other windows' buttons, so they step aside
        local id = GetPlayerId(w.owner)
        Sheet.update(id)
        Spells.update(id)
        Lore.update(id)
        if not (w.shown and h) then return end
        BlzFrameSetText(w.title, "|cffffcc00Bag and gear|r  -  " .. Names.of(h.unit))
        for _, slot in ipairs(SLOTS) do
            local e = h.gear[slot]
            local worn = e and (RARITY[e.rarity].color .. name(e) .. "|r")
                or "|cff606060" .. SLOT_NAMES[WORN_AS[slot] or slot] .. ": empty|r"
            if slot == "offhand" and h.lantern then worn = "|cffff9030The Last Lantern|r" end
            BlzFrameSetText(w.slotText[slot], worn)
        end
        for i = 1, CELLS do
            local e = h.bag[i]
            BlzFrameSetVisible(w.icons[i], e ~= nil)
            BlzFrameSetText(w.marks[i], "")
            BlzFrameSetText(w.signs[i], "")
            if e then
                BlzFrameSetTexture(w.icons[i], icon(e), 0, true)
                BlzFrameSetText(w.marks[i], e.supply and ("|cffffffff" .. e.count .. "|r")
                    or (RARITY[e.rarity].color .. string.sub(RARITY[e.rarity].name, 1, 1) .. "|r"))
                if not e.supply then BlzFrameSetText(w.signs[i], sign(h, e)) end
            end
        end
        local e = w.slot and h.gear[w.slot] or w.cell and h.bag[w.cell]
        local held = w.slot == "offhand" and h.lantern
        local about = "Choose an item to see it."
        if held then
            about = "|cffff9030The Last Lantern|r|nHolds back the fog. While you carry it, your offhand "
                .. (e and ("(" .. name(e) .. ") ") or "") .. "does nothing."
        elseif e then
            about = describe(e)
            if w.cell and not e.supply then about = about .. comparison(h, e, w.aim) end
        end
        BlzFrameSetText(w.detail, about)
        BlzFrameSetVisible(w.use, held or e ~= nil)
        if held then BlzFrameSetText(w.use, "Set down")
        elseif e then
            BlzFrameSetText(w.use, w.slot and "Unequip" or (e.supply and "Use" or "Equip"))
        end
        BlzFrameSetVisible(w.sell, e ~= nil and w.cell ~= nil)
        BlzFrameSetVisible(w.drop, e ~= nil and w.cell ~= nil)
        if e and w.cell then
            BlzFrameSetText(w.sell, e.supply and "To hot bar" or "Sell " .. RARITY[e.rarity].sell)
        end
    end

    local function refreshAll()
        for id = 0, 3 do
            if windows[id] then refresh(windows[id]) end
        end
    end

    -- the hot bar item standing for a supply, or nil once it is used up
    local function hot(h, kind)
        local item = h.hot[kind]
        if item and not UnitHasItem(h.unit, item) then h.hot[kind], item = nil, nil end
        return item
    end

    local function free(h)
        for i = 1, CELLS do
            if not h.bag[i] then return i end
        end
        return nil
    end

    local function pay(p, gold)
        SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + gold)
    end

    local function record(h, e)
        local label = e.supply and "|cffffcc00" .. SUPPLIES[e.supply].name or RARITY[e.rarity].color .. name(e)
        Notice.log(h.owner, Names.of(h.unit) .. " received " .. label .. "|r")
    end

    -- into the bag; a full bag turns gear into its price
    function Gear.give(h, e, quiet)
        if e.supply then
            local item = hot(h, e.supply)
            if item then
                SetItemCharges(item, GetItemCharges(item) + e.count)
                if not quiet then
                    record(h, e)
                    Notice.tell(h.owner, Names.of(h.unit) .. " found |cffffcc00" .. SUPPLIES[e.supply].name .. "|r")
                end
                return true
            end
            for i = 1, CELLS do
                if h.bag[i] and h.bag[i].supply == e.supply then
                    h.bag[i].count = h.bag[i].count + e.count
                    if not quiet then
                        record(h, e)
                        Notice.tell(h.owner, Names.of(h.unit) .. " found |cffffcc00" .. SUPPLIES[e.supply].name
                            .. "|r  (" .. h.bag[i].count .. " in the bag)")
                    end
                    refreshAll()
                    return true
                end
            end
        end
        local i = free(h)
        if not i then
            if not e.supply then
                pay(h.owner, RARITY[e.rarity].sell)
                Notice.tell(h.owner, "Your bag is full. " .. name(e) .. " was sold.")
            end
            return false
        end
        h.bag[i] = e
        if not quiet then
            record(h, e)
            local color = e.supply and "|cffffcc00" or RARITY[e.rarity].color
            Notice.tell(h.owner, Names.of(h.unit) .. " found " .. color .. name(e) .. "|r  (I)")
        end
        refreshAll()
        return true
    end

    function Gear.supply(h, kind, count, quiet)
        return Gear.give(h, { supply = kind, count = count }, quiet)
    end

    -- a new piece; floor is the lowest rarity it may be
    -- different bonuses, as many as the rarity allows, as their letters
    local function bonuses(rarity)
        local left, letters = {}, ""
        for i, a in ipairs(AFFIXES) do left[i] = a[1] end
        for _ = 1, BONUSES[rarity] do
            letters = letters .. table.remove(left, GetRandomInt(1, #left))
        end
        return letters
    end

    function Gear.roll(h, floor)
        local roll = GetRandomInt(1, 100)
        local rarity = roll <= 57 and 1 or roll <= 85 and 2 or roll <= 96 and 3 or roll <= 99 and 4 or 5
        rarity = math.max(rarity, floor or 1)
        local slot = GEAR_KINDS[GetRandomInt(1, #GEAR_KINDS)]
        local e = { slot = slot, rarity = rarity, level = Scale.level(), attr = GetRandomInt(1, 3) }
        if CLASS_ITEMS[slot] then e.class = classOf(h.unit)
        elseif FOCUS_SLOTS[slot] and GetRandomInt(1, 100) <= 45 then
            e.class, e.focus = classOf(h.unit), GetRandomInt(1, 2)
        end
        e.affix = bonuses(rarity)
        return e
    end

    -- what a hero's gear does for their spells: how much more, and how much sooner
    function Gear.spells(u)
        for _, h in ipairs(heroes) do
            if h.unit == u and h.fx then return (100 + h.fx.spell) / 100, h.fx.haste end
        end
        return 1, 0
    end

    -- move a stack from the bag to an item slot
    local function stage(h, i)
        local e = h.bag[i]
        local s = SUPPLIES[e.supply]
        local item = CreateItem(FourCC(s.item), GetUnitX(h.unit), GetUnitY(h.unit))
        BlzSetItemName(item, s.name)
        BlzSetItemTooltip(item, s.name)
        BlzSetItemExtendedTooltip(item, s.about)
        BlzSetItemIconPath(item, icon(e))
        SetItemCharges(item, e.count)
        SetItemDroppable(item, false)
        SetItemPawnable(item, false)
        ours[item] = true
        if UnitAddItem(h.unit, item) and UnitHasItem(h.unit, item) then
            h.hot[e.supply], h.bag[i] = item, nil
            return true
        end
        RemoveItem(item)
        Notice.tell(h.owner, "Your item slots are full.")
        return false
    end

    -- everything on the hot bar goes back into the bag
    local function unstage(h)
        for _, kind in ipairs(KINDS) do
            local item = hot(h, kind)
            if item then
                local count = math.max(1, GetItemCharges(item))
                if free(h) then
                    UnitRemoveItem(h.unit, item)
                    RemoveItem(item)
                    h.hot[kind] = nil
                    Gear.give(h, { supply = kind, count = count }, true)
                else
                    Notice.tell(h.owner, "Your bag is full.")
                end
            end
        end
    end

    -- a quest, chest or boss reward that used to be an item
    function Gear.reward(h, code, quiet)
        local r = REWARDS[code]
        if not r then return end
        if r.supply then
            Gear.supply(h, r.supply, 1, quiet)
        else
            local e = { slot = r[1], rarity = r[2], attr = r[3], level = Scale.level(), affix = bonuses(r[2]) }
            Gear.give(h, e, quiet)
        end
    end

    local function drink(h, e)
        local u = h.unit
        if h.dead then return false end
        if e.supply == "health" then
            SetWidgetLife(u, GetWidgetLife(u) + BlzGetUnitMaxHP(u) * 0.5)
        elseif e.supply == "mana" then
            SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MANA) + GetUnitState(u, UNIT_STATE_MAX_MANA) * 0.5)
        else
            return Travel.home(h)
        end
        DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\Heal\\HealTarget.mdl", u, "origin"))
        return true
    end

    local function use(w)
        local h = current(w)
        if not h then return end
        if w.slot == "offhand" and h.lantern then
            game.setDown(h)
        elseif w.slot then
            local e, i = h.gear[w.slot], free(h)
            if not e then return end
            if not i then Notice.tell(w.owner, "Your bag is full.") return end
            h.bag[i], h.gear[w.slot], w.slot = e, nil, nil
            apply(h)
        else
            local e = w.cell and h.bag[w.cell]
            if not e then return end
            if e.supply then
                if drink(h, e) then
                    e.count = e.count - 1
                    if e.count <= 0 then h.bag[w.cell], w.cell = nil, nil end
                end
            else
                if e.class and e.class ~= classOf(h.unit) then
                    Notice.tell(w.owner, "Only a " .. CLASS_NAMES[e.class] .. " can use that.")
                    return
                end
                local slot = placeFor(h, e, w.aim)
                h.bag[w.cell], h.gear[slot] = h.gear[slot], e
                apply(h)
            end
        end
        refresh(w)
    end

    local function sell(w)
        local h = current(w)
        local e = h and w.cell and h.bag[w.cell]
        if not e then return end
        if e.supply then
            if h.dead or not stage(h, w.cell) then return end
            w.cell = nil
        else
            h.bag[w.cell], w.cell = nil, nil
            pay(w.owner, RARITY[e.rarity].sell)
        end
        refresh(w)
    end

    function Gear.covers(id)
        local w = windows[id]
        return w ~= nil and w.shown
    end

    function Gear.close(id)
        local w = windows[id]
        if w and w.shown then
            w.shown = false
            refresh(w)
        end
    end

    local function toggle(p)
        local w = windows[GetPlayerId(p)]
        if not w or Cinema.running then return end
        w.shown = not w.shown
        if w.shown then
            local id = GetPlayerId(p)
            Sheet.close(id)
            Spells.close(id)
            Lore.close(id)
        end
        refresh(w)
    end

    local function makeWindow(p)
        local w = { owner = p, shown = false, slotText = {}, icons = {}, marks = {}, signs = {} }
        w.open = Sheet.button(BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), 0.11, 0.03, "Bag (I)", toggle)
        BlzFrameSetAbsPoint(w.open, FRAMEPOINT_TOPLEFT, 0.0, 0.335)
        w.down = Sheet.button(BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), 0.11, 0.03, "Set flame", function(who)
            local h = who == p and current(w)
            if h and h.lantern then
                game.setDown(h)
                refresh(w)
            end
        end)
        BlzFrameSetAbsPoint(w.down, FRAMEPOINT_TOPLEFT, 0.0, 0.30)
        BlzFrameSetVisible(w.down, false)
        w.panel = Sheet.panel(0.74, 0.42)
        w.title = Sheet.text(w.panel, 0.03, 0.025, 0.5, "")
        local function place(f, x, y)
            BlzFrameSetPoint(f, FRAMEPOINT_TOPLEFT, w.panel, FRAMEPOINT_TOPLEFT, x, -y)
        end
        for i, slot in ipairs(SLOTS) do
            local y = 0.050 + (i - 1) * 0.0285
            local b = Sheet.button(w.panel, 0.032, 0.028, ">", function(who)
                if who ~= p then return end
                w.slot, w.cell, w.aim = slot, nil, slot
                refresh(w)
            end)
            place(b, 0.03, y)
            w.slotText[slot] = Sheet.text(w.panel, 0.066, y + 0.008, 0.21, "")
        end
        for i = 1, CELLS do
            local x = 0.28 + math.fmod(i - 1, COLUMNS) * 0.042
            local y = 0.052 + math.floor((i - 1) / COLUMNS) * 0.042
            local b = Sheet.button(w.panel, 0.04, 0.04, "", function(who)
                if who ~= p then return end
                w.cell, w.slot = i, nil
                refresh(w)
            end)
            place(b, x, y)
            local picture = BlzCreateFrameByType("BACKDROP", "BagIcon", b, "", 0)
            BlzFrameSetPoint(picture, FRAMEPOINT_TOPLEFT, b, FRAMEPOINT_TOPLEFT, 0.004, -0.004)
            BlzFrameSetPoint(picture, FRAMEPOINT_BOTTOMRIGHT, b, FRAMEPOINT_BOTTOMRIGHT, -0.004, 0.004)
            w.icons[i] = picture
            local mark = BlzCreateFrameByType("TEXT", "BagMark", picture, "", 0)
            BlzFrameSetPoint(mark, FRAMEPOINT_BOTTOMRIGHT, picture, FRAMEPOINT_BOTTOMRIGHT, -0.002, 0.002)
            BlzFrameSetEnable(mark, false)
            w.marks[i] = mark
            local corner = BlzCreateFrameByType("TEXT", "BagSign", picture, "", 0)
            BlzFrameSetPoint(corner, FRAMEPOINT_TOPLEFT, picture, FRAMEPOINT_TOPLEFT, 0.001, -0.001)
            BlzFrameSetEnable(corner, false)
            w.signs[i] = corner
        end
        Sheet.text(w.panel, 0.28, 0.232, 0.25, "Compared with what you wear:|n" .. GOOD .. "+|r better all round|n"
            .. MIXED .. "+/-|r better and worse|n" .. BAD .. "-|r worse all round|n" .. DIM .. "x|r another class")
        w.detail = Sheet.text(w.panel, 0.54, 0.028, 0.175, "")
        w.use = Sheet.button(w.panel, 0.09, 0.03, "Equip", function(who) if who == p then use(w) end end)
        place(w.use, 0.28, 0.372)
        w.sell = Sheet.button(w.panel, 0.09, 0.03, "Sell", function(who) if who == p then sell(w) end end)
        place(w.sell, 0.375, 0.372)
        w.drop = Sheet.button(w.panel, 0.08, 0.03, "Drop", function(who)
            local h = who == p and current(w)
            if not h or not w.cell or not h.bag[w.cell] then return end
            Gear.putDown(h, w.cell)
            w.cell = nil
            refresh(w)
        end)
        place(w.drop, 0.18, 0.372)
        local function clearBar(who)
            local h = who == p and current(w)
            if not h or h.dead then return end
            unstage(h)
            refresh(w)
        end
        local clear = Sheet.button(w.panel, 0.13, 0.03, "Clear hot bar", clearBar)
        place(clear, 0.03, 0.372)
        local close = Sheet.button(w.panel, 0.08, 0.03, "Close", toggle)
        place(close, 0.63, 0.372)
        BlzFrameSetVisible(w.open, false)
        BlzFrameSetVisible(w.panel, false)
        windows[GetPlayerId(p)] = w
        local keys = CreateTrigger()
        BlzTriggerRegisterPlayerKeyEvent(keys, p, OSKEY_I, 0, true)
        TriggerAddAction(keys, function() toggle(GetTriggerPlayer()) end)
        local chat = CreateTrigger()
        TriggerRegisterPlayerChatEvent(chat, p, "-bag", true)
        TriggerAddAction(chat, function() toggle(GetTriggerPlayer()) end)
    end

    function Gear.add(h)
        h.gear, h.bag, h.hot, h.gearDamage, h.gearArmor = {}, {}, {}, 0, 0
        heroes[#heroes + 1] = h
        Gear.supply(h, "scroll", 1, true)
        Gear.supply(h, "health", 2, true)
    end

    function Gear.lantern(h, on)
        h.lantern = on
        apply(h)
        refreshAll()
    end

    -- a hero's blow lands: what their arrows add
    function Gear.strike(h, target, damage)
        local fx = h.fx
        if fx and fx.leech > 0 then
            SetWidgetLife(h.unit, GetWidgetLife(h.unit) + fx.leech)
        end
        if not fx or not fx.arrow then return damage end
        if fx.arrow == 2 then
            SetUnitMoveSpeed(target, GetUnitDefaultMoveSpeed(target) / 2)
            Dice.set(target, "chilled", true, 1 + fx.power, function()
                if not Spells.slowed(target) then SetUnitMoveSpeed(target, GetUnitDefaultMoveSpeed(target)) end
            end)
        elseif fx.arrow == 3 then
            if IsUnitType(target, UNIT_TYPE_UNDEAD) then
                damage = math.floor(damage * (1.1 + 0.08 * fx.power))
            end
        else
            -- a moment later, outside the damage event
            local x, y, amount = GetUnitX(target), GetUnitY(target), 12 * fx.power
            local timer = CreateTimer()
            TimerStart(timer, 0, false, function()
                DestroyTimer(timer)
                DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Other\\Incinerate\\FireLordDeathExplode.mdl", x, y))
                local g = CreateGroup()
                GroupEnumUnitsInRange(g, x, y, 180, nil)
                ForGroup(g, function()
                    local u = GetEnumUnit()
                    if u ~= target and GetWidgetLife(u) > 0.405 and IsUnitEnemy(u, h.owner) then
                        UnitDamageTarget(h.unit, u, amount, false, true, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC,
                            WEAPON_TYPE_WHOKNOWS)
                    end
                end)
                DestroyGroup(g)
            end)
        end
        return damage
    end

    -- a blow lands on a hero: what their shield turns and returns
    function Gear.defend(h, attacker, damage)
        local fx = h.fx
        if not fx then return damage end
        if fx.thorns > 0 then
            local timer, amount = CreateTimer(), fx.thorns
            TimerStart(timer, 0, false, function()
                DestroyTimer(timer)
                if GetWidgetLife(attacker) > 0.405 then
                    UnitDamageTarget(h.unit, attacker, amount, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC,
                        WEAPON_TYPE_WHOKNOWS)
                end
            end)
        end
        return math.floor(damage * (100 - math.min(50, fx.block)) / 100)
    end

    function Gear.hide()
        for _, w in pairs(windows) do
            w.shown = false
            BlzFrameSetVisible(w.open, false)
            BlzFrameSetVisible(w.down, false)
            BlzFrameSetVisible(w.panel, false)
        end
    end

    -- ---- for the save: "slot.rarity.level.attr" entries, and "supply.count"
    local function write(e)
        if e.supply then return e.supply .. "." .. e.count end
        local text = e.slot .. "." .. e.rarity .. "." .. e.level .. "." .. e.attr
        local affix = e.affix or ""
        if e.focus or affix ~= "" then text = text .. "." .. (e.focus or 0) end
        if affix ~= "" then text = text .. "." .. affix end
        return text
    end

    local function read(h, text)
        local f = {}
        for part in string.gmatch(text, "[^.]+") do f[#f + 1] = part end
        if SUPPLIES[f[1]] then return { supply = f[1], count = tonumber(f[2]) or 1 } end
        if not SLOT_NAMES[f[1]] or #f < 4 then return nil end
        local e = { slot = f[1], rarity = math.floor(tonumber(f[2]) or 1), level = math.floor(tonumber(f[3]) or 1),
            attr = math.floor(tonumber(f[4]) or 1) }
        if not RARITY[e.rarity] or not ATTR[e.attr] then return nil end
        if CLASS_ITEMS[e.slot] then e.class = classOf(h.unit)
        elseif FOCUS_SLOTS[e.slot] and (f[5] == "1" or f[5] == "2") then
            e.class, e.focus = classOf(h.unit), tonumber(f[5])
        end
        e.affix = ""
        for letter in string.gmatch(f[6] or "", ".") do
            if BYLETTER[letter] then e.affix = e.affix .. letter end
        end
        return e
    end

    function Gear.pack(h)
        local worn, bag = {}, {}
        for _, slot in ipairs(SLOTS) do
            if h.gear[slot] then worn[#worn + 1] = write(h.gear[slot]) end
        end
        for i = 1, CELLS do
            if h.bag[i] then bag[#bag + 1] = write(h.bag[i]) end
        end
        for _, kind in ipairs(KINDS) do
            local item = hot(h, kind)
            if item then bag[#bag + 1] = write({ supply = kind, count = math.max(1, GetItemCharges(item)) }) end
        end
        return table.concat(worn, ","), table.concat(bag, ",")
    end

    function Gear.unpack(h, worn, bag)
        h.gear, h.bag = {}, {}
        for text in string.gmatch(worn, "[^,]+") do
            local e = read(h, text)
            if e and not e.supply then h.gear[placeFor(h, e)] = e end
        end
        for text in string.gmatch(bag, "[^,]+") do
            local e = read(h, text)
            local i = free(h)
            if e and i then h.bag[i] = e end
        end
        apply(h)
        refreshAll()
    end

    -- ---- drops: now and then from the rank and file, always from a boss
    local function bossRarity()
        local roll = GetRandomInt(1, 100)
        return roll <= 6 and 5 or roll <= 28 and 4 or 3
    end

    -- ---- loot on the ground: a model and a name, taken by right-clicking it. It needs no free item slot.
    -- What falls from a creature is one player's: only they see it or can take it. What a player puts down
    -- from their bag is anyone's.
    local GEAR_MODELS = { head = "ItemHelmet", chest = "ItemChest", gloves = "ItemGloves", legs = "ItemBoots",
        cloak = "ItemTrinket", weapon = "ItemWeapon", offhand = "ItemOffhand", ring = "ItemRing",
        trinket = "ItemTrinket" }
    local ITEMS = "Objects\\InventoryItems\\"
    local CHEST_MODEL = ITEMS .. "TreasureChest\\treasurechest.mdl"
    local ARMS_MODEL = "Doodads\\LordaeronSummer\\Props\\Weapons\\Weapons.mdl"
    local SUPPLY_MODEL = ITEMS .. "runicobject\\runicobject.mdl"
    local TINT = { health = { 255, 60, 60 }, mana = { 80, 120, 255 }, scroll = { 255, 230, 120 } }
    local CLICK_REACH, NAME_NORTH, ARRIVE, MOST = 140, 90, 260, 40
    local RING = "ReplaceableTextures\\Selection\\SelectionCircleLarge.blp"
    local RING_SIZE = 70                  -- radius of the ring under an item
    local shown = {}                      -- by player id: told how to pick up
    local loot = {}
    local classic = {}           -- by player id: the older models, for graphics settings without the gear ones

    -- the newest graphics have a model for each kind and quality; -loot swaps them out for one player
    local function model(e)
        if e.supply then return SUPPLY_MODEL end
        if classic[GetPlayerId(GetLocalPlayer())] then
            return e.slot == "weapon" and ARMS_MODEL or CHEST_MODEL
        end
        local kind = GEAR_MODELS[e.slot]
        return ITEMS .. kind .. "\\" .. kind .. (e.rarity - 1) .. ".mdl"
    end

    local function fits(h, e)
        return e.supply or not e.class or e.class == classOf(h.unit)
    end

    local function room(h, e)
        if free(h) then return true end
        if not e.supply then return false end
        if hot(h, e.supply) then return true end
        for i = 1, CELLS do
            if h.bag[i] and h.bag[i].supply == e.supply then return true end
        end
        return false
    end

    -- whose it is follows the hero, so a leaver's loot passes on with the hero
    local function mine(l, p)
        return not l.owner or l.owner.owner == p
    end

    local function lift(l)
        for i, other in ipairs(loot) do
            if other == l then
                table.remove(loot, i)
                Interact.remove(l.thing)
                DestroyEffect(l.effect)
                DestroyImage(l.ring)
                DestroyTextTag(l.tag)
                return
            end
        end
    end

    local function take(l, h)
        if not mine(l, h.owner) then return end
        if not fits(h, l.entry) then
            Notice.tell(h.owner, "Only a " .. CLASS_NAMES[l.entry.class] .. " can use that.")
        elseif not room(h, l.entry) then
            Notice.tell(h.owner, "Your bag is full.")
        else
            lift(l)
            Gear.give(h, l.entry)
        end
    end

    -- shared: put down by a player, for anyone to take
    local function lay(h, e, x, y, shared)
        -- the oldest goes to its owner rather than let the ground fill up
        if #loot >= MOST then
            local old = loot[1]
            lift(old)
            if old.owner then Gear.give(old.owner, old.entry) end
        end
        local l = { entry = e, x = x, y = y }
        if not shared then l.owner = h end
        -- each machine draws only its own player's loot: an empty model is nothing to see
        local seen = mine(l, GetLocalPlayer())
        l.effect = AddSpecialEffect(seen and model(e) or "", x, y)
        if e.supply then
            local c = TINT[e.supply]
            BlzSetSpecialEffectColor(l.effect, c[1], c[2], c[3])
        end
        -- a ring on the ground in the quality's colour marks where the item really lies
        local color = e.supply and "|cffffcc00" or RARITY[e.rarity].color
        l.ring = CreateImage(RING, RING_SIZE * 2, RING_SIZE * 2, 0, x - RING_SIZE, y - RING_SIZE, 0, 0, 0, 0, 2)
        SetImageRenderAlways(l.ring, true)
        SetImageColor(l.ring, tonumber(string.sub(color, 5, 6), 16), tonumber(string.sub(color, 7, 8), 16),
            tonumber(string.sub(color, 9, 10), 16), 255)
        ShowImage(l.ring, seen)
        l.tag = CreateTextTag()
        SetTextTagText(l.tag, color .. name(e) .. "|r", 0.025)
        SetTextTagPos(l.tag, x - 60, y, 70)
        SetTextTagPermanent(l.tag, true)
        SetTextTagVisibility(l.tag, seen)
        l.thing = Interact.add(x, y, function(who)
            for _, one in ipairs(heroes) do
                if one.unit == who.unit then take(l, one) end
            end
        end)
        l.thing.click, l.thing.name, l.thing.reach = CLICK_REACH, NAME_NORTH, ARRIVE
        l.thing.can = function(u)
            return mine(l, GetOwningPlayer(u))
        end
        loot[#loot + 1] = l
        for _, p in ipairs(game.players) do
            if mine(l, p) and not shown[GetPlayerId(p)] then
                shown[GetPlayerId(p)] = true
                Notice.tell(p, "Something lies on a coloured ring. Right-click the ring or its name to pick it up.")
            end
        end
    end

    -- a place for loot where its name will not sit on another's
    local function clear(x, y)
        for _ = 1, 6 do
            local taken = false
            for _, l in ipairs(loot) do
                if math.abs(l.x - x) < 170 and math.abs(l.y - y) < 90 then taken = true end
            end
            if not taken then break end
            y = y - 100
        end
        return x, y
    end

    -- loot lying in a place the party is leaving for good goes with them
    function Gear.gather(left, bottom, right, top, x, y)
        local found = {}
        for _, l in ipairs(loot) do
            if l.x >= left and l.x <= right and l.y >= bottom and l.y <= top then found[#found + 1] = l end
        end
        for _, l in ipairs(found) do
            lift(l)
            local tx, ty = clear(x, y)
            lay(l.owner, l.entry, tx, ty, not l.owner)
        end
        return #found
    end

    function Gear.drop(h, e, x, y)
        local tx, ty = clear(x + GetRandomReal(-60, 60), y + GetRandomReal(-60, 60))
        lay(h, e, tx, ty)
        if not e.supply and e.rarity == 5 then
            Notice.tell(h.owner, "|cffff8000Something Legendary has dropped!|r")
        end
    end

    -- from the bag to the ground, a step in front of the hero
    function Gear.putDown(h, i)
        local e = h.bag[i]
        if not e or h.dead then return end
        h.bag[i] = nil
        local facing = math.rad(GetUnitFacing(h.unit))
        lay(h, e, GetUnitX(h.unit) + 140 * math.cos(facing), GetUnitY(h.unit) + 140 * math.sin(facing), true)
    end

    local function dropped()
        local u = GetTriggerUnit()
        local mod = Scale.mods[u]
        if not mod or #heroes == 0 then return end
        Scale.mods[u] = nil
        for _, h in ipairs(heroes) do
            if h.fx and h.fx.gold > 0 then
                SetPlayerState(h.owner, PLAYER_STATE_RESOURCE_GOLD,
                    GetPlayerState(h.owner, PLAYER_STATE_RESOURCE_GOLD) + h.fx.gold)
            end
        end
        local x, y = GetUnitX(u), GetUnitY(u)
        if mod.boss then
            for _, h in ipairs(heroes) do
                Gear.drop(h, Gear.roll(h, bossRarity()), x, y)
                Gear.drop(h, { supply = "health", count = 1 }, x, y)
            end
            return
        end
        local h = heroes[GetRandomInt(1, #heroes)]
        local roll = GetRandomInt(1, 100)
        if mod.minor then roll = roll * 5 end
        if roll <= 14 then Gear.drop(h, Gear.roll(h), x, y)
        elseif roll <= 24 then Gear.drop(h, { supply = roll <= 20 and "health" or "mana", count = 1 }, x, y) end
    end

    local function heroOf(u)
        for _, h in ipairs(heroes) do
            if h.unit == u then return h end
        end
        return nil
    end

    -- the draughts do their own healing; this tops it up to half. The scroll takes its reader home.
    local function used()
        local h, item = heroOf(GetTriggerUnit()), GetManipulatedItem()
        if not h or not ours[item] then return end
        local u = h.unit
        if GetItemTypeId(item) == FourCC(SUPPLIES.health.item) then
            SetWidgetLife(u, GetWidgetLife(u) + math.max(0, BlzGetUnitMaxHP(u) * 0.5 - 250))
        elseif GetItemTypeId(item) == FourCC(SUPPLIES.mana.item) then
            SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MANA)
                + math.max(0, GetUnitState(u, UNIT_STATE_MAX_MANA) * 0.5 - 150))
        elseif GetItemTypeId(item) == FourCC(SUPPLIES.scroll.item) then
            Travel.home(h)
        end
    end

    -- an item from anywhere else has no place in the slots: it becomes its bag equivalent
    local function picked()
        local h, item = heroOf(GetTriggerUnit()), GetManipulatedItem()
        if not h or ours[item] or GetItemTypeId(item) == FourCC(LANTERN) then return end
        for code in pairs(REWARDS) do
            if GetItemTypeId(item) == FourCC(code) then
                RemoveItem(item)
                Gear.reward(h, code)
                return
            end
        end
    end

    function Gear.start(context)
        game = context
        for _, p in ipairs(game.players) do makeWindow(p) end
        local t = CreateTrigger()
        TriggerRegisterPlayerUnitEvent(t, Player(PLAYER_NEUTRAL_AGGRESSIVE), EVENT_PLAYER_UNIT_DEATH, nil)
        TriggerRegisterPlayerUnitEvent(t, Player(9), EVENT_PLAYER_UNIT_DEATH, nil)
        TriggerAddAction(t, dropped)
        local use, pick = CreateTrigger(), CreateTrigger()
        for id = 0, 3 do
            TriggerRegisterPlayerUnitEvent(use, Player(id), EVENT_PLAYER_UNIT_USE_ITEM, nil)
            TriggerRegisterPlayerUnitEvent(pick, Player(id), EVENT_PLAYER_UNIT_PICKUP_ITEM, nil)
        end
        TriggerAddAction(use, used)
        local looks = CreateTrigger()
        for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(looks, p, "-loot", true) end
        TriggerAddAction(looks, function()
            local p = GetTriggerPlayer()
            local id = GetPlayerId(p)
            classic[id] = not classic[id]
            Notice.tell(p, classic[id] and "Loot uses the classic models from now on."
                or "Loot uses the gear models from now on.")
        end)
        -- health and mana regained from gear
        TimerStart(CreateTimer(), 1, true, function()
            for _, h in ipairs(heroes) do
                if h.fx and not h.dead and not Cinema.running then
                    if h.fx.regen > 0 then SetWidgetLife(h.unit, GetWidgetLife(h.unit) + h.fx.regen) end
                    if h.fx.mregen > 0 then
                        SetUnitState(h.unit, UNIT_STATE_MANA, GetUnitState(h.unit, UNIT_STATE_MANA) + h.fx.mregen)
                    end
                end
            end
        end)
        TriggerAddAction(pick, picked)
        TimerStart(CreateTimer(), 0.5, true, refreshAll)
    end
end
