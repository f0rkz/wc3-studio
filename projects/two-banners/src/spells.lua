
-- One effect for each purpose; each mirrored pair of spells shares one and differs in its looks.
Spells = {}
do
    local LOOK = {
        A0F1 = "Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl",
        A0F4 = "Abilities\\Spells\\NightElf\\BattleRoar\\RoarCaster.mdl",
        A0F2 = "Abilities\\Spells\\Human\\Thunderclap\\ThunderClapCaster.mdl",
        A0F5 = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl",
        A0F3 = "Abilities\\Spells\\Items\\AIhe\\AIheTarget.mdl",
        A0F6 = "Abilities\\Spells\\NightElf\\BattleRoar\\RoarCaster.mdl",
        A0H1 = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl",
        A0H4 = "Abilities\\Spells\\Orc\\HealingWave\\HealingWaveTarget.mdl",
        A0H2 = "Abilities\\Spells\\Human\\Heal\\HealTarget.mdl",
        A0H5 = "Abilities\\Spells\\Orc\\HealingWave\\HealingWaveTarget.mdl",
        A0H3 = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl",
        A0H6 = "Abilities\\Spells\\Other\\Silence\\SilenceAreaBirth.mdl",
        A0C1 = "Abilities\\Weapons\\FrostWyrmMissile\\FrostWyrmMissile.mdl",
        A0C4 = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl",
        A0C2 = "Abilities\\Spells\\Undead\\FrostNova\\FrostNovaTarget.mdl",
        A0C5 = "Abilities\\Spells\\Demon\\RainOfFire\\RainOfFireTarget.mdl",
        A0S1 = "Abilities\\Spells\\NightElf\\FaerieFire\\FaerieFireTarget.mdl",
        A0S4 = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl",
        A0S2 = "Abilities\\Spells\\Orc\\Ensnare\\ensnare_AirTarget.mdl",
        A0S5 = "Abilities\\Spells\\Orc\\Ensnare\\ensnare_AirTarget.mdl",
        A0S3 = "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl",
        A0S6 = "Abilities\\Spells\\Orc\\MirrorImage\\MirrorImageCaster.mdl",
    }
    local STUN = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
    local stunned, rooted, companions = {}, {}, {}

    -- an effect that can be saved against again at a quarter, half and three quarters of its time
    local function afflict(caster, target, kind, seconds, apply, release)
        if Dice.save(caster, target, kind) then return end
        local over = false
        local function finish()
            if over then return end
            over = true
            release()
        end
        apply()
        for i = 1, 3 do
            T.after(seconds * i / 4, function()
                if not over and T.alive(target) and Dice.save(caster, target, kind) then finish() end
            end)
        end
        T.after(seconds, finish)
    end

    local function stun(caster, target, kind, seconds)
        local e
        afflict(caster, target, kind, seconds, function()
            stunned[target] = (stunned[target] or 0) + 1
            BlzPauseUnitEx(target, true)
            e = AddSpecialEffectTarget(STUN, target, "overhead")
        end, function()
            stunned[target] = stunned[target] - 1
            BlzPauseUnitEx(target, false)
            DestroyEffect(e)
        end)
    end

    local function root(caster, target, seconds, model)
        local e
        afflict(caster, target, "ref", seconds, function()
            rooted[target] = (rooted[target] or 0) + 1
            SetUnitPropWindow(target, 0)
            e = AddSpecialEffectTarget(model, target, "origin")
        end, function()
            rooted[target] = rooted[target] - 1
            if rooted[target] == 0 then
                SetUnitPropWindow(target, GetUnitDefaultPropWindow(target) * 3.14159 / 180)
            end
            DestroyEffect(e)
        end)
    end

    local EFFECTS = {}

    function EFFECTS.taunt(caster, id)
        T.on(LOOK[id], caster)
        T.enemies(caster, GetUnitX(caster), GetUnitY(caster), 450, function(u)
            if Dice.save(caster, u, "will") then return end
            T.every(0.5, 8, function()
                if not T.alive(u) or not T.alive(caster) then return true end
                IssueTargetOrder(u, "attack", caster)
            end)
        end)
    end

    function EFFECTS.strike(caster, id, target)
        T.on(LOOK[id], target)
        local times = Dice.aim(caster, target)
        if not times then return end
        Dice.harm(caster, target, Dice.roll(2 * times, 10, Dice.bonus(caster) + 4 * GetHeroLevel(caster)))
        if T.alive(target) then stun(caster, target, "fort", 3) end
    end

    function EFFECTS.cheer(caster, id)
        T.on(LOOK[id], caster)
        T.allies(caster, GetUnitX(caster), GetUnitY(caster), 400, function(u)
            Dice.heal(u, Dice.roll(4, 10, Dice.bonus(caster) + 8 * GetHeroLevel(caster)))
        end)
    end

    function EFFECTS.mend(caster, id, target)
        T.on(LOOK[id], target)
        Dice.heal(target, Dice.roll(4, 10, Dice.bonus(caster) + 10 * GetHeroLevel(caster)))
    end

    function EFFECTS.circle(caster, id, _, x, y)
        T.every(1, 8, function()
            T.effect(LOOK[id], x, y)
            T.allies(caster, x, y, 300, function(u)
                if GetWidgetLife(u) < BlzGetUnitMaxHP(u) then Dice.heal(u, Dice.roll(1, 10, 5 + 2 * GetHeroLevel(caster))) end
            end)
        end)
    end

    function EFFECTS.rebuke(caster, id, target)
        T.on(LOOK[id], target)
        Dice.harm(caster, target, Dice.roll(2, 8, Dice.bonus(caster) + 4 * GetHeroLevel(caster)))
        if T.alive(target) then stun(caster, target, "will", 4) end
    end

    function EFFECTS.bolt(caster, id, target)
        T.on(LOOK[id], target)
        local times = Dice.aim(caster, target)
        if not times then return end
        Dice.harm(caster, target, Dice.roll(3 * times, 10, Dice.bonus(caster) + 6 * GetHeroLevel(caster)))
        if not T.alive(target) then return end
        if id == "A0C1" then
            -- frost slows
            SetUnitMoveSpeed(target, GetUnitDefaultMoveSpeed(target) / 2)
            T.after(4, function() SetUnitMoveSpeed(target, GetUnitDefaultMoveSpeed(target)) end)
        else
            -- shadow burns until a fortitude save ends it
            T.every(2, 4, function()
                if not T.alive(target) or Dice.save(caster, target, "fort") then return true end
                Dice.harm(caster, target, Dice.roll(1, 10, 2 * GetHeroLevel(caster)))
            end)
        end
    end

    function EFFECTS.storm(caster, id, _, x, y)
        T.every(1, 4, function()
            for _ = 1, 4 do
                T.effect(LOOK[id], x + GetRandomReal(-200, 200), y + GetRandomReal(-200, 200), 1)
            end
            T.enemies(caster, x, y, 300, function(u)
                local damage = Dice.roll(2, 8, 2 * GetHeroLevel(caster))
                if Dice.save(caster, u, "ref") then damage = math.floor(damage / 2) end
                Dice.harm(caster, u, damage)
            end)
        end)
    end

    function EFFECTS.companion(caster, id)
        if companions[caster] and T.alive(companions[caster]) then KillUnit(companions[caster]) end
        local water = id == "A0C3"
        local x, y = GetUnitX(caster) + 120, GetUnitY(caster)
        local u = CreateUnit(GetOwningPlayer(caster), FourCC(water and "hwat" or "nvdw"), x, y, GetUnitFacing(caster))
        companions[caster] = u
        BlzSetUnitMaxHP(u, (water and 300 or 500) + 60 * GetHeroLevel(caster))
        SetWidgetLife(u, BlzGetUnitMaxHP(u))
        Creatures.adopt(u, { ac = water and 12 or 15, bonus = Dice.bonus(caster), fort = water and 2 or 5, ref = 2, will = 2,
            count = water and 2 or 1, sides = 8, plus = (water and 6 or 4) + 2 * GetHeroLevel(caster) })
        UnitApplyTimedLife(u, FourCC("BTLF"), 60)
    end

    function EFFECTS.mark(_, id, target)
        Dice.marked[target] = (Dice.marked[target] or 0) + 1
        T.on(LOOK[id], target, 10, "overhead")
        T.after(10, function()
            Dice.marked[target] = Dice.marked[target] - 1
            if Dice.marked[target] == 0 then Dice.marked[target] = nil end
        end)
    end

    function EFFECTS.root(caster, id, _, x, y)
        T.effect(LOOK[id], x, y, 1)
        T.enemies(caster, x, y, 200, function(u) root(caster, u, 6, LOOK[id]) end)
    end

    function EFFECTS.step(caster, id, _, x, y)
        T.effect(LOOK[id], GetUnitX(caster), GetUnitY(caster))
        -- no leaping onto rock
        if not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY) then SetUnitPosition(caster, x, y) end
        T.on(LOOK[id], caster)
        UnitAddAbility(caster, FourCC("Apiv"))
        T.after(3, function() UnitRemoveAbility(caster, FourCC("Apiv")) end)
    end

    function Spells.dismiss(caster)
        if companions[caster] and T.alive(companions[caster]) then KillUnit(companions[caster]) end
        companions[caster] = nil
    end

    function Spells.start()
        local t = CreateTrigger()
        for id = 0, 7 do
            TriggerRegisterPlayerUnitEvent(t, Player(id), EVENT_PLAYER_UNIT_SPELL_EFFECT, nil)
        end
        TriggerAddAction(t, function()
            local caster, code = GetTriggerUnit(), GetSpellAbilityId()
            local h = Game.heroes[caster]
            if not h then return end
            for _, s in ipairs(h.kit.spells) do
                if FourCC(s.id) == code then
                    h.spentAt = 0
                    EFFECTS[s.purpose](caster, s.id, GetSpellTargetUnit(), GetSpellTargetX(), GetSpellTargetY())
                end
            end
        end)
    end
end
