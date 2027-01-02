
-- One effect for each purpose; each mirrored pair of spells shares one and differs in its looks.
Spells = {}
do
    -- every spell has an effect of its own
    local LOOK = {
        A0F1 = "Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl",  -- Challenge
        A0F2 = "Abilities\\Spells\\Human\\Thunderclap\\ThunderClapCaster.mdl",  -- Shield Slam
        A0F3 = "Abilities\\Spells\\Items\\AIhe\\AIheTarget.mdl",  -- Hearth Ale
        A1F1 = "Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl",  -- Shove
        A1F2 = "Abilities\\Spells\\Human\\Defend\\DefendCaster.mdl",  -- Guard
        A0F4 = "Abilities\\Spells\\NightElf\\BattleRoar\\RoarCaster.mdl",  -- Bellow
        A0F5 = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl",  -- Totem Smash
        A0F6 = "Abilities\\Spells\\Orc\\CommandAura\\CommandAura.mdl",  -- Tribal Drum
        A1F3 = "Abilities\\Spells\\Undead\\Impale\\ImpaleHitTarget.mdl",  -- Gore
        A1F4 = "Abilities\\Spells\\Orc\\SpiritLink\\SpiritLinkZapTarget.mdl",  -- Blood Bond
        A0H1 = "Abilities\\Spells\\Human\\Heal\\HealTarget.mdl",  -- Mend
        A0H2 = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl",  -- Vigil
        A0H3 = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl",  -- Rebuke
        A1H1 = "Abilities\\Spells\\Human\\Resurrect\\ResurrectTarget.mdl",  -- Greater Mend
        A1H2 = "Abilities\\Spells\\Human\\InnerFire\\InnerFireTarget.mdl",  -- Blessing
        A0H4 = "Abilities\\Spells\\Orc\\HealingWave\\HealingWaveTarget.mdl",  -- Healing Wave
        A0H5 = "Abilities\\Spells\\NightElf\\Rejuvenation\\RejuvenationTarget.mdl",  -- Healing Ward
        A0H6 = "Abilities\\Spells\\Other\\Silence\\SilenceAreaBirth.mdl",  -- Jinx
        A1H3 = "Abilities\\Spells\\NightElf\\Tranquility\\TranquilityTarget.mdl",  -- Spirit Surge
        A1H4 = "Abilities\\Spells\\Orc\\Voodoo\\VoodooAura.mdl",  -- Loa's Favor
        A0C1 = "Abilities\\Weapons\\FrostWyrmMissile\\FrostWyrmMissile.mdl",  -- Frostbolt
        A0C2 = "Abilities\\Spells\\Human\\Blizzard\\BlizzardTarget.mdl",  -- Blizzard
        A0C3 = "Abilities\\Spells\\Other\\CrushingWave\\CrushingWaveDamage.mdl",  -- Water Elemental
        A1C1 = "Abilities\\Spells\\Human\\Polymorph\\PolyMorphTarget.mdl",  -- Polymorph
        A1C2 = "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl",  -- Blink
        A0C4 = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl",  -- Shadow Bolt
        A0C5 = "Abilities\\Spells\\Demon\\RainOfFire\\RainOfFireTarget.mdl",  -- Rain of Fire
        A0C6 = "Abilities\\Spells\\Undead\\RaiseSkeletonWarrior\\RaiseSkeleton.mdl",  -- Voidwalker
        A1C3 = "Abilities\\Spells\\Other\\HowlOfTerror\\HowlCaster.mdl",  -- Fear
        A1C4 = "Abilities\\Spells\\Undead\\DarkSummoning\\DarkSummonTarget.mdl",  -- Demon Gate
        A0S1 = "Abilities\\Spells\\NightElf\\FaerieFire\\FaerieFireTarget.mdl",  -- Marked Prey
        A0S2 = "Abilities\\Spells\\NightElf\\EntanglingRoots\\EntanglingRootsTarget.mdl",  -- Snare
        A0S3 = "Abilities\\Spells\\NightElf\\shadowstrike\\ShadowStrikeMissile.mdl",  -- Shadow Step
        A1S1 = "Abilities\\Weapons\\Arrow\\ArrowMissile.mdl",  -- Aimed Shot
        A1S2 = "Abilities\\Spells\\NightElf\\FanOfKnives\\FanOfKnivesCaster.mdl",  -- Volley
        A0S4 = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl",  -- Blood Brand
        A0S5 = "Abilities\\Spells\\Orc\\Ensnare\\ensnare_AirTarget.mdl",  -- Bolas
        A0S6 = "Abilities\\Spells\\Orc\\MirrorImage\\MirrorImageCaster.mdl",  -- Wind Walk
        A1S3 = "Objects\\Spawnmodels\\Orc\\Orcblood\\OrcBloodGrunt.mdl",  -- Mortal Strike
        A1S4 = "Abilities\\Spells\\Orc\\Shockwave\\ShockwaveMissile.mdl",  -- Cleave
    }
    -- and a casting animation with a movement, never the same pair twice for one hero
    local CAST = {
        A0F1 = { "stand victory" },  -- Challenge
        A0F2 = { "attack slam" },  -- Shield Slam
        A0F3 = { "spell", "slow" },  -- Hearth Ale
        A1F1 = { "attack", "hop" },  -- Shove
        A1F2 = { "spell", "swell" },  -- Guard
        A0F4 = { "stand victory", "swell" },  -- Bellow
        A0F5 = { "attack slam", "hop" },  -- Totem Smash
        A0F6 = { "spell", "rise" },  -- Tribal Drum
        A1F3 = { "attack", "fast" },  -- Gore
        A1F4 = { "spell" },  -- Blood Bond
        A0H1 = { "spell" },  -- Mend
        A0H2 = { "stand victory" },  -- Vigil
        A0H3 = { "attack slam" },  -- Rebuke
        A1H1 = { "spell", "rise" },  -- Greater Mend
        A1H2 = { "stand victory", "swell" },  -- Blessing
        A0H4 = { "spell" },  -- Healing Wave
        A0H5 = { "attack slam" },  -- Healing Ward
        A0H6 = { "attack", "slow" },  -- Jinx
        A1H3 = { "spell", "rise" },  -- Spirit Surge
        A1H4 = { "stand victory", "spin" },  -- Loa's Favor
        A0C1 = { "attack" },  -- Frostbolt
        A0C2 = { "spell", "rise" },  -- Blizzard
        A0C3 = { "stand victory" },  -- Water Elemental
        A1C1 = { "spell" },  -- Polymorph
        A1C2 = { "attack", "spin" },  -- Blink
        A0C4 = { "attack" },  -- Shadow Bolt
        A0C5 = { "stand victory", "rise" },  -- Rain of Fire
        A0C6 = { "spell", "slow" },  -- Voidwalker
        A1C3 = { "spell", "swell" },  -- Fear
        A1C4 = { "attack slam", "spin" },  -- Demon Gate
        A0S1 = { "spell" },  -- Marked Prey
        A0S2 = { "attack", "slow" },  -- Snare
        A0S3 = { "spell", "spin" },  -- Shadow Step
        A1S1 = { "attack", "swell" },  -- Aimed Shot
        A1S2 = { "attack", "fast" },  -- Volley
        A0S4 = { "stand victory" },  -- Blood Brand
        A0S5 = { "attack", "hop" },  -- Bolas
        A0S6 = { "spell", "spin" },  -- Wind Walk
        A1S3 = { "attack slam" },  -- Mortal Strike
        A1S4 = { "attack", "spin" },  -- Cleave
    }
    -- effects that loop are taken away after this long
    local HOLD = { A0F6 = 2.5, A1H4 = 2.5, A1H3 = 2.5, A1H2 = 2, A0H5 = 2, A0S4 = 10, A0S1 = 10, A0C1 = 0.6, A1C1 = 1.5 }

    local function flash(id, u, point)
        T.on(LOOK[id], u, HOLD[id], point)
    end

    local function steps(count, fn)
        local i = 0
        T.every(0.03, count, function()
            i = i + 1
            if not T.alive(fn.unit) then return true end
            fn.run(i / count)
        end)
    end

    local MOVES = {}
    function MOVES.hop(u, height, count)
        UnitAddAbility(u, FourCC("Amrf"))
        UnitRemoveAbility(u, FourCC("Amrf"))
        steps(count or 14, { unit = u, run = function(t)
            SetUnitFlyHeight(u, GetUnitDefaultFlyHeight(u) + (height or 140) * math.sin(t * bj_PI), 0)
        end })
    end
    function MOVES.rise(u) MOVES.hop(u, 80, 32) end
    function MOVES.spin(u)
        local facing = GetUnitFacing(u)
        steps(12, { unit = u, run = function(t) BlzSetUnitFacingEx(u, facing + 360 * t) end })
    end
    function MOVES.swell(u)
        local size = BlzGetUnitRealField(u, UNIT_RF_SCALING_VALUE)
        steps(20, { unit = u, run = function(t)
            local now = size * (1 + 0.4 * math.sin(t * bj_PI))
            SetUnitScale(u, now, now, now)
        end })
    end
    function MOVES.slow(u)
        SetUnitTimeScale(u, 0.5)
        T.after(1.2, function() SetUnitTimeScale(u, 1) end)
    end
    function MOVES.fast(u)
        SetUnitTimeScale(u, 2.2)
        T.after(0.8, function() SetUnitTimeScale(u, 1) end)
    end

    local function perform(caster, id)
        local c = CAST[id]
        -- after the game's own cast has set its pose
        T.after(0.01, function()
            if not T.alive(caster) then return end
            SetUnitAnimation(caster, c[1])
            QueueUnitAnimation(caster, "stand")
            if c[2] then MOVES[c[2]](caster) end
        end)
    end

    local STUN = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
    local stunned, rooted, companions = {}, {}, {}
    local sheep, marks = {}, {}

    -- an effect that can be saved against again at a quarter, half and three quarters of its time
    local function afflict(caster, target, kind, seconds, spell, text, apply, release)
        if Dice.save(caster, target, kind) then return end
        local over, clear = false, nil
        local function finish()
            if over then return end
            over = true
            release()
            clear()
        end
        apply()
        clear = Buffs.add(target, spell, seconds, text, true, seconds / 4)
        -- death ends it at once, so a hero does not rise still held
        T.every(0.1, 0, function()
            if not over and not T.alive(target) then finish() end
            return over
        end)
        for i = 1, 3 do
            T.after(seconds * i / 4, function()
                if not over and T.alive(target) and Dice.save(caster, target, kind) then finish() end
            end)
        end
        T.after(seconds, finish)
        return finish
    end

    local function stun(caster, target, kind, seconds, spell)
        local e
        afflict(caster, target, kind, seconds, spell, "Stunned: unable to act.", function()
            stunned[target] = (stunned[target] or 0) + 1
            BlzPauseUnitEx(target, true)
            e = AddSpecialEffectTarget(STUN, target, "overhead")
        end, function()
            stunned[target] = stunned[target] - 1
            BlzPauseUnitEx(target, false)
            DestroyEffect(e)
        end)
    end

    local function root(caster, target, seconds, model, spell)
        local e
        afflict(caster, target, "ref", seconds, spell, "Rooted: unable to move.", function()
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
        flash(id, caster)
        T.enemies(caster, GetUnitX(caster), GetUnitY(caster), 450, function(u)
            if Dice.save(caster, u, "will") then return end
            Buffs.add(u, id, 4, "Taunted: must attack the caster.", true)
            T.every(0.5, 8, function()
                if not T.alive(u) or not T.alive(caster) then return true end
                IssueTargetOrder(u, "attack", caster)
            end)
        end)
    end

    function EFFECTS.strike(caster, id, target)
        flash(id, target)
        local times = Dice.aim(caster, target)
        if not times then return end
        Dice.harm(caster, target, Dice.roll(2 * times, 10, Dice.bonus(caster) + 4 * GetHeroLevel(caster)))
        if T.alive(target) then stun(caster, target, "fort", 3, id) end
    end

    function EFFECTS.cheer(caster, id)
        flash(id, caster)
        T.allies(caster, GetUnitX(caster), GetUnitY(caster), 400, function(u)
            Dice.heal(u, Dice.roll(4, 10, Dice.bonus(caster) + 8 * GetHeroLevel(caster)))
        end)
    end

    function EFFECTS.mend(caster, id, target)
        flash(id, target)
        Dice.heal(target, Dice.roll(4, 10, Dice.bonus(caster) + 10 * GetHeroLevel(caster)))
    end

    function EFFECTS.circle(caster, id, _, x, y)
        T.every(1, 8, function()
            T.effect(LOOK[id], x, y)
            T.allies(caster, x, y, 300, function(u)
                Buffs.add(u, id, 1.1, "Standing in the circle: healed each second.")
                if GetWidgetLife(u) < BlzGetUnitMaxHP(u) then Dice.heal(u, Dice.roll(1, 10, 5 + 2 * GetHeroLevel(caster))) end
            end)
        end)
    end

    function EFFECTS.rebuke(caster, id, target)
        flash(id, target)
        Dice.harm(caster, target, Dice.roll(2, 8, Dice.bonus(caster) + 4 * GetHeroLevel(caster)))
        if T.alive(target) then stun(caster, target, "will", 4, id) end
    end

    -- the speed a unit goes back to when a slow ends
    local function pace(u)
        local h = Game.heroes[u]
        return h and h.kit.speed or GetUnitDefaultMoveSpeed(u)
    end

    function EFFECTS.bolt(caster, id, target)
        flash(id, target)
        local times = Dice.aim(caster, target)
        if not times then return end
        Dice.harm(caster, target, Dice.roll(3 * times, 10, Dice.bonus(caster) + 6 * GetHeroLevel(caster)))
        if not T.alive(target) then return end
        if id == "A0C1" then
            -- frost slows
            SetUnitMoveSpeed(target, pace(target) / 2)
            Buffs.add(target, id, 4, "Movement speed halved.", true)
            T.after(4, function() SetUnitMoveSpeed(target, pace(target)) end)
        else
            -- shadow burns until a fortitude save ends it
            local clear = Buffs.add(target, id, 8, "Burning: harmed every 2 seconds. Fortitude ends it.", true, 2)
            T.every(2, 4, function()
                if not T.alive(target) or Dice.save(caster, target, "fort") then
                    clear()
                    return true
                end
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
        flash(id, u)
        BlzSetUnitMaxHP(u, (water and 300 or 500) + 60 * GetHeroLevel(caster))
        SetWidgetLife(u, BlzGetUnitMaxHP(u))
        Creatures.adopt(u, { ac = water and 12 or 15, bonus = Dice.bonus(caster), fort = water and 2 or 5, ref = 2, will = 2,
            count = water and 2 or 1, sides = 8, plus = (water and 6 or 4) + 2 * GetHeroLevel(caster) })
        UnitApplyTimedLife(u, FourCC("BTLF"), 60)
        Buffs.add(caster, id, 60, "Your companion is with you.")
    end

    function EFFECTS.mark(_, id, target)
        Buffs.add(target, id, 10, "Takes a third more harm.", true)
        Dice.marked[target] = (Dice.marked[target] or 0) + 1
        flash(id, target, "overhead")
        T.after(10, function()
            Dice.marked[target] = Dice.marked[target] - 1
            if Dice.marked[target] == 0 then Dice.marked[target] = nil end
        end)
    end

    function EFFECTS.root(caster, id, _, x, y)
        T.effect(LOOK[id], x, y, 1)
        T.enemies(caster, x, y, 200, function(u) root(caster, u, 6, LOOK[id], id) end)
    end

    function EFFECTS.step(caster, id, _, x, y)
        T.effect(LOOK[id], GetUnitX(caster), GetUnitY(caster))
        -- no leaping onto rock
        if not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY) then SetUnitPosition(caster, x, y) end
        flash(id, caster)
        UnitAddAbility(caster, FourCC("Apiv"))
        Buffs.add(caster, id, 3, "Unseen by enemies.")
        T.after(3, function() UnitRemoveAbility(caster, FourCC("Apiv")) end)
    end

    -- level 4

    local function walkable(x, y)
        return not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY)
    end

    function EFFECTS.polymorph(caster, id, target)
        local finish = afflict(caster, target, "will", 8, id, "A sheep: unable to act. Any harm breaks it.", function()
            sheep[target] = (sheep[target] or 0) + 1
            BlzPauseUnitEx(target, true)
            BlzSetUnitSkin(target, FourCC("nshe"))
        end, function()
            sheep[target] = sheep[target] - 1
            BlzPauseUnitEx(target, false)
            if sheep[target] == 0 then
                BlzSetUnitSkin(target, GetUnitTypeId(target))
                Dice.wake[target] = nil
            end
        end)
        flash(id, target)
        if finish then Dice.wake[target] = finish end
    end

    function EFFECTS.fear(caster, id, target)
        flash(id, target)
        local fromX, fromY = GetUnitX(caster), GetUnitY(caster)
        local timer = CreateTimer()
        afflict(caster, target, "will", 6, id, "Fleeing in terror: unable to act.", function()
            BlzPauseUnitEx(target, true)
            SetUnitAnimation(target, "walk")
            TimerStart(timer, 0.05, true, function()
                local x, y = GetUnitX(target), GetUnitY(target)
                local angle = math.atan(y - fromY, x - fromX)
                local nx, ny = x + 11 * math.cos(angle), y + 11 * math.sin(angle)
                BlzSetUnitFacingEx(target, angle * bj_RADTODEG)
                if walkable(nx, ny) then
                    SetUnitX(target, nx)
                    SetUnitY(target, ny)
                end
            end)
        end, function()
            DestroyTimer(timer)
            BlzPauseUnitEx(target, false)
            ResetUnitAnimation(target)
        end)
    end

    local function jump(caster, id, x, y)
        T.effect(LOOK[id], GetUnitX(caster), GetUnitY(caster))
        SetUnitPosition(caster, x, y)
        flash(id, caster)
    end

    function EFFECTS.blink(caster, id, _, x, y)
        if walkable(x, y) then jump(caster, id, x, y) end
    end

    function EFFECTS.gate(caster, id)
        local mark = marks[caster]
        if mark then
            marks[caster] = nil
            DestroyEffect(mark.effect)
            mark.clear()
            jump(caster, id, mark.x, mark.y)
            return
        end
        local x, y = GetUnitX(caster), GetUnitY(caster)
        mark = { x = x, y = y, effect = AddSpecialEffect(LOOK[id], x, y) }
        mark.clear = Buffs.add(caster, id, 60, "Your mark is set. Cast again to return to it.")
        marks[caster] = mark
        T.after(60, function()
            if marks[caster] == mark then
                marks[caster] = nil
                DestroyEffect(mark.effect)
            end
        end)
        -- setting the mark is free, so the way back is ready
        T.after(0.05, function()
            local code = FourCC(id)
            BlzEndUnitAbilityCooldown(caster, code)
            SetUnitState(caster, UNIT_STATE_MANA, GetUnitState(caster, UNIT_STATE_MANA) + BlzGetUnitAbilityManaCost(caster, code, 0))
        end)
    end

    function EFFECTS.shove(caster, id, target)
        flash(id, target)
        if Dice.save(caster, target, "fort") then return end
        local angle = math.atan(GetUnitY(target) - GetUnitY(caster), GetUnitX(target) - GetUnitX(caster))
        IssueImmediateOrder(target, "stop")
        T.every(0.03, 10, function()
            local x, y = GetUnitX(target) + 30 * math.cos(angle), GetUnitY(target) + 30 * math.sin(angle)
            if not T.alive(target) or not walkable(x, y) then return true end
            SetUnitX(target, x)
            SetUnitY(target, y)
        end)
    end

    function EFFECTS.guard(caster, id, target)
        Dice.guard[target] = caster
        flash(id, target, "overhead")
        Buffs.add(target, id, 10, "A guardian takes your blows while near.")
        T.after(10, function()
            if Dice.guard[target] == caster then Dice.guard[target] = nil end
        end)
    end

    function EFFECTS.greatheal(caster, id, target)
        flash(id, target)
        Dice.heal(target, Dice.roll(8, 10, Dice.bonus(caster) + 20 * GetHeroLevel(caster)))
    end

    function EFFECTS.bless(caster, id)
        T.allies(caster, GetUnitX(caster), GetUnitY(caster), 450, function(u)
            Dice.blessed[u] = (Dice.blessed[u] or 0) + 1
            flash(id, u, "overhead")
            Buffs.add(u, id, 20, "Adds 1d4 to attack rolls.")
            T.after(20, function()
                Dice.blessed[u] = Dice.blessed[u] - 1
                if Dice.blessed[u] == 0 then Dice.blessed[u] = nil end
            end)
        end)
    end

    local function heavy(caster, id, target)
        flash(id, target)
        local times = Dice.aim(caster, target, true)
        if times then Dice.harm(caster, target, Dice.roll(4 * times, 10, Dice.bonus(caster) + 8 * GetHeroLevel(caster))) end
    end
    function EFFECTS.aimed(caster, id, target) heavy(caster, id, target) end
    function EFFECTS.mortal(caster, id, target) heavy(caster, id, target) end

    local function sweep(caster, id, x, y)
        T.effect(LOOK[id], x, y, 1)
        T.enemies(caster, x, y, 250, function(u)
            flash(id, u)
            local times = Dice.aim(caster, u)
            if times then Dice.harm(caster, u, Dice.roll(2 * times, 10, Dice.bonus(caster) + 4 * GetHeroLevel(caster))) end
        end)
    end
    function EFFECTS.volley(caster, id, _, x, y) sweep(caster, id, x, y) end
    function EFFECTS.cleave(caster, id) sweep(caster, id, GetUnitX(caster), GetUnitY(caster)) end

    function Spells.dismiss(caster)
        if marks[caster] then DestroyEffect(marks[caster].effect) end
        marks[caster] = nil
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
                    perform(caster, s.id)
                    EFFECTS[s.purpose](caster, s.id, GetSpellTargetUnit(), GetSpellTargetX(), GetSpellTargetY())
                end
            end
        end)
    end
end
