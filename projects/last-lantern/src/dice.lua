-- d20 combat (prototype): each weapon hit rolls d20 + bonus against armor class, then damage dice.
-- A natural 20 doubles the dice, a natural 1 misses. Spell damage is left as it was for now.
-- -dice switches the rolls off and on; -rolls also lists every roll in the chat.
Dice = { on = true, log = false }
do
    -- dice are count d sides + plus
    local CLASSES = {
        Hmkg = { ac = 17, key = "str", count = 5, sides = 10, plus = 18 },
        Hpal = { ac = 16, key = "str", count = 5, sides = 10, plus = 14 },
        Hjai = { ac = 12, key = "int", count = 4, sides = 10, plus = 10 },
        Hvwd = { ac = 14, key = "agi", count = 4, sides = 10, plus = 12 },
    }
    local FOES = {
        ngh1 = { ac = 12, bonus = 3, fort = 1, ref = 4, will = 2, count = 3, sides = 8, plus = 10 },
        uske = { ac = 13, bonus = 3, fort = 2, ref = 2, will = 0, count = 3, sides = 8, plus = 10 },
        ngh2 = { ac = 14, bonus = 5, fort = 4, ref = 3, will = 5, count = 5, sides = 8, plus = 18 },
        uabo = { ac = 15, bonus = 6, fort = 7, ref = 0, will = 3, count = 6, sides = 10, plus = 20 },
        nzom = { ac = 12, bonus = 5, fort = 5, ref = 0, will = 1, count = 3, sides = 8, plus = 16 },
        nmrl = { ac = 14, bonus = 5, fort = 3, ref = 4, will = 2, count = 3, sides = 8, plus = 18 },
        nmrm = { ac = 15, bonus = 7, fort = 7, ref = 3, will = 4, count = 6, sides = 10, plus = 24 },
        ugho = { ac = 10, bonus = 2, fort = 1, ref = 2, will = 0, count = 1, sides = 8, plus = 4 },
        nska = { ac = 10, bonus = 2, fort = 0, ref = 2, will = 0, count = 1, sides = 8, plus = 4 },
        unec = { ac = 14, bonus = 6, fort = 3, ref = 3, will = 7, count = 5, sides = 8, plus = 20 },
        uban = { ac = 16, bonus = 7, fort = 3, ref = 7, will = 6, count = 5, sides = 8, plus = 24 },
        ninf = { ac = 17, bonus = 8, fort = 8, ref = 3, will = 6, count = 6, sides = 10, plus = 30 },
        nskg = { ac = 16, bonus = 7, fort = 7, ref = 3, will = 4, count = 5, sides = 8, plus = 24 },
    }
    -- what a creature with no line of its own is taken to be; its blows keep the game's own damage
    local ANY_FOE = { ac = 14, bonus = 5, fort = 4, ref = 3, will = 3 }
    local heroes = {}      -- unit -> the party entry
    local kinds = {}       -- unit type number -> class or foe table

    for id, c in pairs(CLASSES) do kinds[FourCC(id)] = c end
    for id, f in pairs(FOES) do kinds[FourCC(id)] = f end

    function Dice.add(h) heroes[h.unit] = h end

    local function proficiency(level)
        if level >= 9 then return 4 elseif level >= 5 then return 3 end
        return 2
    end

    local function attackBonus(h)
        local c = kinds[GetUnitTypeId(h.unit)]
        return proficiency(GetHeroLevel(h.unit)) + 3 + math.floor(h.spent[c.key] / 2)
    end

    -- for the character sheet
    function Dice.describe(h)
        return "Armor class " .. (kinds[GetUnitTypeId(h.unit)].ac + (h.gearArmor or 0)) .. ", attack +" .. attackBonus(h) .. (Dice.has(h.unit, "rested") and " (rested +1)" or "")
    end

    local function show(u, text)
        local tag = CreateTextTag()
        SetTextTagText(tag, text, 0.022)
        SetTextTagPos(tag, GetUnitX(u) - 40, GetUnitY(u), 90)
        SetTextTagVelocity(tag, 0, 0.03)
        SetTextTagPermanent(tag, false)
        SetTextTagLifespan(tag, 1.6)
        SetTextTagFadepoint(tag, 0.8)
    end

    -- numbers over a head, for whatever else rolls
    Dice.float = show

    local function lit(u)
        return Dice.lit(GetUnitX(u), GetUnitY(u))
    end

    -- ---- conditions: a named effect on a unit, ending by itself
    local states = {}      -- unit -> name -> { value }

    function Dice.has(u, name)
        local s = states[u]
        return s and s[name] and s[name].value
    end

    function Dice.clear(u, name)
        if states[u] then states[u][name] = nil end
    end

    -- setting it again restarts its time; finish runs only when this setting is the one that ends
    function Dice.set(u, name, value, seconds, finish)
        states[u] = states[u] or {}
        local mine = { value = value }
        states[u][name] = mine
        local timer = CreateTimer()
        TimerStart(timer, seconds, false, function()
            DestroyTimer(timer)
            if states[u][name] ~= mine then return end
            states[u][name] = nil
            if finish then finish() end
        end)
    end

    -- a creature's save against a hero's spell: d20 + its bonus against 8 + proficiency + modifier
    function Dice.save(caster, target, kind)
        local h, f = heroes[caster], kinds[GetUnitTypeId(target)]
        if not h or not f or not f[kind] then return false end
        local dc = 8 + attackBonus(h) + (Dice.has(caster, "rested") and 1 or 0)
        local roll = GetRandomInt(1, 20)
        local saved = roll == 20 or (roll ~= 1 and roll + f[kind] >= dc)
        show(target, (saved and "|cff909090Saved " or "|cffc8a2ffFailed ") .. (roll + f[kind]) .. " vs " .. dc .. "|r")
        return saved
    end

    -- an aimed shot: rolled twice keeping the better, with twice the weapon dice
    function Dice.aim(caster, target)
        local h, t = heroes[caster], kinds[GetUnitTypeId(target)] or ANY_FOE
        if not h then return 0 end
        local c = kinds[GetUnitTypeId(caster)]
        local roll = math.max(GetRandomInt(1, 20), GetRandomInt(1, 20))
        if roll == 1 or (roll < 20 and roll + attackBonus(h) < t.ac) then
            show(target, "|cff909090Miss|r")
            return 0
        end
        local damage = c.plus + 2 * math.max(0, GetHeroLevel(caster) - 3) + 2 * h.spent[c.key] + (h.gearDamage or 0)
        for _ = 1, c.count * (roll == 20 and 4 or 2) do damage = damage + GetRandomInt(1, c.sides) end
        show(target, "|cffffcc00" .. damage .. "|r")
        return damage
    end

    -- called for every damage event, before marks and shields change the amount
    function Dice.apply()
        if not Dice.on or not BlzGetEventIsAttack() then return end
        local attacker, target = GetEventDamageSource(), BlzGetEventDamageTarget()
        local a, t = kinds[GetUnitTypeId(attacker)], kinds[GetUnitTypeId(target)]
        local h = heroes[attacker]
        if not t and Scale.mods[target] then t = ANY_FOE end
        if not a and Scale.mods[attacker] then a = ANY_FOE end
        if not a or not t then return end

        local bonus, ac = 0, t.ac
        local mine, theirs = Scale.mods[attacker], Scale.mods[target]
        if h then bonus = attackBonus(h) else bonus = a.bonus + (mine and mine.bonus or 0) end
        if theirs then ac = ac + theirs.bonus end
        if heroes[target] then ac = ac + (heroes[target].gearArmor or 0) end
        -- fog creatures are harder to hit out in the dark
        if not heroes[target] and not lit(target) then ac = ac + 2 end

        if Dice.has(target, "ward") then ac = ac + 4 end

        -- the Spirit Flame: a hero striking from the fog rolls twice and keeps the worse;
        -- a creature striking a hero who is in the fog keeps the better
        local worse = h and not lit(attacker)
        local better = (not h and heroes[target] and not lit(target))
            or Dice.has(attacker, "warcry") or Dice.has(target, "prone")
        local roll, note = GetRandomInt(1, 20), ""
        if worse and not better then
            roll, note = math.min(roll, GetRandomInt(1, 20)), " dis"
        elseif better and not worse then
            roll, note = math.max(roll, GetRandomInt(1, 20)), " adv"
        end
        if Dice.has(attacker, "rested") then bonus = bonus + 1 end
        if Dice.has(attacker, "bless") then bonus = bonus + GetRandomInt(1, 4) end

        local total = roll + bonus
        local detail = "d20 " .. roll .. " + " .. bonus .. note .. " vs " .. ac
        local damage = 0
        if roll == 20 or (roll ~= 1 and total >= ac) then
            if Dice.has(attacker, "hunt") and Dice.has(target, "marked") then roll = 20 end
            local dice = (a.count or 0) * (roll == 20 and 2 or 1)
            damage = a.plus or math.floor(GetEventDamage()) * (roll == 20 and 2 or 1)
            if h then
                damage = damage + 2 * math.max(0, GetHeroLevel(attacker) - 3) + 2 * h.spent[a.key] + (h.gearDamage or 0)
            end
            for _ = 1, dice do damage = damage + GetRandomInt(1, a.sides) end
            -- the game's own damage has already been scaled
            if mine and a.count then damage = math.floor(damage * mine.damage) end
            if h then damage = Gear.strike(h, target, damage) end
            if heroes[target] then damage = Gear.defend(heroes[target], attacker, damage) end
            if roll == 20 then show(target, "|cffffcc00CRIT " .. damage .. "|r")
            else show(target, damage .. " |cffb0b0b0(" .. total .. note .. ")|r") end
        else
            show(target, "|cff909090Miss (" .. total .. note .. " vs " .. ac .. ")|r")
        end
        -- armor class has already had its say, so the game's own armor is passed by
        BlzSetEventAttackType(ATTACK_TYPE_NORMAL)
        BlzSetEventDamageType(DAMAGE_TYPE_UNIVERSAL)
        BlzSetEventDamage(damage)
        if Dice.log then
            Notice.tell(GetLocalPlayer(), Names.of(attacker) .. " > "
                .. Names.of(target) .. ": " .. detail .. ", " .. damage)
        end
    end

    function Dice.start(players)
        local toggle, log = CreateTrigger(), CreateTrigger()
        for _, p in ipairs(players) do
            TriggerRegisterPlayerChatEvent(toggle, p, "-dice", true)
            TriggerRegisterPlayerChatEvent(log, p, "-rolls", true)
        end
        TriggerAddAction(toggle, function()
            Dice.on = not Dice.on
            Notice.tell(GetLocalPlayer(), Dice.on and "Dice combat is on." or "Dice combat is off.")
        end)
        TriggerAddAction(log, function()
            Dice.log = not Dice.log
            Notice.tell(GetLocalPlayer(), Dice.log and "Roll list is on." or "Roll list is off.")
        end)
    end
end
