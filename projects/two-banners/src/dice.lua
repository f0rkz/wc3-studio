
-- d20 rules. Weapon blows and aimed spells roll against armor class; other spells are saved against.
-- A natural 20 doubles the dice, a natural 1 misses. -rolls lists every roll.
Dice = { log = false, marked = {}, blessed = {}, wake = {}, guard = {} }
do
    function Dice.roll(count, sides, plus)
        local total = plus or 0
        for _ = 1, count do total = total + GetRandomInt(1, sides) end
        return total
    end

    local function proficiency(level)
        if level >= 5 then return 3 end
        return 2
    end

    -- the attack bonus and casting modifier of a hero
    function Dice.bonus(u)
        return proficiency(GetHeroLevel(u)) + 3
    end

    local function armor(u)
        local h = Game.heroes[u]
        if h then return h.kit.ac end
        local f = Creatures.stats(u)
        return f and f.ac or 12
    end

    local function note(text)
        if Dice.log then T.tell(GetLocalPlayer(), text) end
    end

    -- a save of one kind against a caster: true when the target gets free of it
    function Dice.save(caster, target, kind)
        local h, bonus = Game.heroes[target], 0
        if h then
            bonus = h.kit.strong == kind and 5 or 1
        else
            local f = Creatures.stats(target)
            bonus = f and f[kind] or 1
        end
        local dc = 8 + (Game.heroes[caster] and Dice.bonus(caster) or 4)
        local roll = GetRandomInt(1, 20)
        local saved = roll == 20 or (roll ~= 1 and roll + bonus >= dc)
        note(kind .. " save: d20 " .. roll .. " + " .. bonus .. " vs " .. dc)
        T.float(target, (saved and "|cff909090Saved " or "|cffc8a2ffFailed ") .. (roll + bonus) .. " vs " .. dc .. "|r")
        return saved
    end

    -- an aimed spell: nil on a miss, else the multiplier for its dice (2 on a natural 20)
    local function blessing(u)
        return Dice.blessed[u] and GetRandomInt(1, 4) or 0
    end

    function Dice.aim(caster, target, advantage)
        local roll, bonus, ac = GetRandomInt(1, 20), Dice.bonus(caster) + blessing(caster), armor(target)
        if advantage then roll = math.max(roll, GetRandomInt(1, 20)) end
        note("spell attack: d20 " .. roll .. " + " .. bonus .. " vs " .. ac)
        if roll ~= 20 and (roll == 1 or roll + bonus < ac) then
            T.float(target, "|cff909090Miss (" .. (roll + bonus) .. " vs " .. ac .. ")|r")
            return nil
        end
        return roll == 20 and 2 or 1
    end

    local dealing = false

    -- harm that the rules have already settled
    function Dice.harm(caster, target, amount)
        if not T.alive(target) or not T.alive(caster) then return end
        dealing = true
        UnitDamageTarget(caster, target, amount, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
        dealing = false
    end

    function Dice.heal(target, amount)
        if not T.alive(target) then return end
        SetWidgetLife(target, math.min(BlzGetUnitMaxHP(target), GetWidgetLife(target) + amount))
        T.float(target, "|cff60ff60+" .. amount .. "|r")
    end

    local redirecting = false

    -- harm has reached its target: it wakes a sleeper, and a guardian takes it instead
    local function land(attacker, target, amount)
        local wake = Dice.wake[target]
        if wake then
            Dice.wake[target] = nil
            T.after(0, wake)
        end
        local guardian = Dice.guard[target]
        if redirecting or not guardian or not T.alive(guardian) or not T.near(guardian, GetUnitX(target), GetUnitY(target), 700) then
            return amount
        end
        T.after(0, function()
            redirecting = true
            Dice.harm(attacker, guardian, amount)
            redirecting = false
        end)
        return 0
    end

    local function onDamage()
        local attacker, target = GetEventDamageSource(), BlzGetEventDamageTarget()
        if not attacker or GetEventDamage() <= 0 then return end
        if not BlzGetEventIsAttack() then
            if Dice.marked[target] then BlzSetEventDamage(GetEventDamage() * 1.34) end
            if dealing then T.float(target, "|cffffcc00" .. math.floor(GetEventDamage()) .. "|r") end
            BlzSetEventDamage(land(attacker, target, GetEventDamage()))
            return
        end
        local h = Game.heroes[attacker]
        local a = h and h.kit or Creatures.stats(attacker)
        if not a or not (Game.heroes[target] or Creatures.stats(target)) then return end
        local bonus = (h and Dice.bonus(attacker) or a.bonus) + blessing(attacker)
        local roll, ac = GetRandomInt(1, 20), armor(target)
        note("attack: d20 " .. roll .. " + " .. bonus .. " vs " .. ac)
        local damage = 0
        if roll == 20 or (roll ~= 1 and roll + bonus >= ac) then
            local extra = h and 3 * (GetHeroLevel(attacker) - 1) or 0
            damage = Dice.roll(a.count * (roll == 20 and 2 or 1), a.sides, a.plus + extra)
            if Dice.marked[target] then damage = math.floor(damage * 1.34) end
            T.float(target, roll == 20 and ("|cffffcc00CRIT " .. damage .. "|r") or (damage .. " |cffb0b0b0(" .. (roll + bonus) .. ")|r"))
            Heroes.blow(attacker, target)
        else
            T.float(target, "|cff909090Miss (" .. (roll + bonus) .. " vs " .. ac .. ")|r")
        end
        BlzSetEventAttackType(ATTACK_TYPE_NORMAL)
        BlzSetEventDamageType(DAMAGE_TYPE_UNIVERSAL)
        if damage > 0 then damage = land(attacker, target, damage) end
        BlzSetEventDamage(damage)
    end

    function Dice.start()
        local t = CreateTrigger()
        for id = 0, bj_MAX_PLAYER_SLOTS - 1 do
            TriggerRegisterPlayerUnitEvent(t, Player(id), EVENT_PLAYER_UNIT_DAMAGING, nil)
        end
        TriggerAddAction(t, onDamage)
        for id = 0, 7 do
            local chat = CreateTrigger()
            TriggerRegisterPlayerChatEvent(chat, Player(id), "-rolls", true)
            TriggerAddAction(chat, function()
                Dice.log = not Dice.log
                T.tell(GetLocalPlayer(), Dice.log and "Roll list is on." or "Roll list is off.")
            end)
        end
    end
end
