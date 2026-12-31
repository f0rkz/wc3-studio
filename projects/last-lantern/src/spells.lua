-- Spellbook: spell points spent in a window; a learned spell is an ordinary ability button.
-- The abilities are in abilities.json; what they do when cast is written here.
Spells = { casters = {} }
do
    local KITS          -- the four kits, further down
    local PER_LEVEL, ROWS = 1, 8
    -- points past a spell's top rank: each makes its harm and healing stronger and readies it sooner
    local MASTERY, MASTERY_POWER, MASTERY_HASTE = 5, 0.10, 4
    local CRIT_FROM = 19             -- a heal is doubled on this roll or better, on a d20
    local windows = {}        -- by player id
    local listening = false

    local function kitOf(u)
        for code, kit in pairs(KITS) do
            if GetUnitTypeId(u) == FourCC(code) then return kit end
        end
        return nil
    end

    local function refresh(w)
        local id = GetPlayerId(w.owner)
        local h = Sheet.current(id)
        if not h then return end
        local mine = GetLocalPlayer() == w.owner
        local points = h.book.points
        BlzFrameSetVisible(w.open, mine and not Cinema.running and not Gear.covers(id))
        BlzFrameSetVisible(w.panel, mine and w.shown and not Cinema.running)
        local kit = kitOf(h.unit)
        BlzFrameSetText(w.open, (kit and points > 0) and "|cffffcc00Spells (B) +|r" or "Spells (B)")
        if not w.shown then return end
        BlzFrameSetText(w.title, "|cffffcc00Spellbook|r  -  " .. Names.of(h.unit))
        BlzFrameSetText(w.points, kit and ("Spell points: " .. points)
            or "These spells are not written yet; this hero keeps the usual abilities.")
        for i = 1, ROWS do
            local s = kit and kit[i]
            local rank = s and (h.book.ranks[s.id] or 0)
            if s then
                local over = math.max(0, rank - s.ranks)
                BlzFrameSetText(w.rows[i], "|cffffcc00" .. s.name .. "  " .. math.min(rank, s.ranks) .. "/" .. s.ranks
                    .. "|r" .. (over > 0 and "  |cffc8a2ffmastery " .. over .. "/" .. MASTERY .. "|r" or "")
                    .. "|n" .. s.about)
            else
                BlzFrameSetText(w.rows[i], "")
            end
            BlzFrameSetVisible(w.plus[i], s ~= nil and points > 0 and rank < s.ranks + MASTERY
                and GetHeroLevel(h.unit) >= (s.need or 1))
        end
    end

    local function learn(w, i)
        local h = Sheet.current(GetPlayerId(w.owner))
        local kit = h and kitOf(h.unit)
        local s = kit and kit[i]
        if not s or h.book.points < 1 then return end
        local rank = h.book.ranks[s.id] or 0
        if rank >= s.ranks + MASTERY or GetHeroLevel(h.unit) < (s.need or 1) then return end
        h.book.points, h.book.ranks[s.id] = h.book.points - 1, rank + 1
        local code = FourCC(s.id)
        if rank == 0 then
            UnitAddAbility(h.unit, code)
            UnitMakeAbilityPermanent(h.unit, true, code)
        end
        SetUnitAbilityLevel(h.unit, code, rank + 1)
        refresh(w)
    end

    function Spells.update(id)
        if windows[id] then refresh(windows[id]) end
    end

    function Spells.close(id)
        local w = windows[id]
        if w and w.shown then
            w.shown = false
            refresh(w)
        end
    end

    local function toggle(p)
        local w = windows[GetPlayerId(p)]
        if not w then return end
        w.shown = not w.shown
        if w.shown then
            Sheet.close(GetPlayerId(p))
            Gear.close(GetPlayerId(p))
            Lore.close(GetPlayerId(p))
        end
        refresh(w)
    end

    local function makeWindow(p)
        local w = { owner = p, shown = false, rows = {}, plus = {} }
        w.open = Sheet.button(BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), 0.11, 0.03, "Spells (B)", toggle)
        BlzFrameSetAbsPoint(w.open, FRAMEPOINT_TOPLEFT, 0.0, 0.405)
        w.panel = Sheet.panel(0.66, 0.30)
        w.title = Sheet.text(w.panel, 0.035, 0.035, 0.59, "")
        w.points = Sheet.text(w.panel, 0.035, 0.062, 0.59, "")
        for i = 1, ROWS do
            -- two columns, matching the two rows of the command card
            local column = math.floor((i - 1) / 4)
            local x, y = 0.035 + column * 0.31, 0.095 + (i - 1 - column * 4) * 0.037
            w.rows[i] = Sheet.text(w.panel, x, y, 0.235, "")
            w.plus[i] = Sheet.button(w.panel, 0.032, 0.032, "+", function() learn(w, i) end)
            BlzFrameSetPoint(w.plus[i], FRAMEPOINT_TOPLEFT, w.panel, FRAMEPOINT_TOPLEFT, x + 0.245, -y)
        end
        local close = Sheet.button(w.panel, 0.09, 0.03, "Close", toggle)
        BlzFrameSetPoint(close, FRAMEPOINT_BOTTOM, w.panel, FRAMEPOINT_BOTTOM, 0, 0.025)
        BlzFrameSetVisible(w.open, false)
        BlzFrameSetVisible(w.panel, false)
        windows[GetPlayerId(p)] = w

        local keys = CreateTrigger()
        BlzTriggerRegisterPlayerKeyEvent(keys, p, OSKEY_B, 0, true)
        TriggerAddAction(keys, function() toggle(GetTriggerPlayer()) end)
    end

    -- ---- what the spells are made of
    local shield, mark, held = {}, {}, {}      -- running effects, by unit

    local function show(art, u)
        DestroyEffect(AddSpecialEffectTarget(art, u, "origin"))
    end

    local function burst(art, x, y)
        DestroyEffect(AddSpecialEffect(art, x, y))
    end

    local function alive(u)
        return GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405
    end

    local acting = nil      -- the hero whose spell is being worked out
    local boost = 1         -- and what mastery of that spell adds to it

    local function after(seconds, action)
        local timer, who, with = CreateTimer(), acting, boost
        TimerStart(timer, seconds, false, function()
            DestroyTimer(timer)
            acting, boost = who, with
            action()
            acting, boost = nil, 1
        end)
    end

    local function every(period, times, action)
        local timer, left, who, with = CreateTimer(), times, acting, boost
        TimerStart(timer, period, true, function()
            left = left - 1
            acting, boost = who, with
            if action() or left <= 0 then DestroyTimer(timer) end
            acting, boost = nil, 1
        end)
    end

    local function mastery(caster, spell)
        for _, h in ipairs(Spells.casters) do
            if h.unit == caster then return math.max(0, (h.book.ranks[spell.id] or 0) - spell.ranks) end
        end
        return 0
    end

    -- An effect that is left to play. Destroying one at once skips to its ending, which for some
    -- models (the flame strike, the rain of fire) leaves nothing to see.
    local function linger(art, x, y, seconds)
        local e = AddSpecialEffect(art, x, y)
        after(seconds, function() DestroyEffect(e) end)
    end

    -- An effect on a unit that a later cast of the same kind extends instead of cutting short.
    local function lasting(store, u, value, seconds, finish)
        local mine = { value = value }
        store[u] = mine
        after(seconds, function()
            if store[u] ~= mine then return end
            store[u] = nil
            if finish then finish() end
        end)
    end

    local function around(x, y, radius, wanted, action)
        local g = CreateGroup()
        GroupEnumUnitsInRange(g, x, y, radius, nil)
        ForGroup(g, function()
            local u = GetEnumUnit()
            if alive(u) and wanted(u) then action(u) end
        end)
        DestroyGroup(g)
    end

    local function enemies(caster, x, y, radius, action)
        around(x, y, radius, function(u) return IsUnitEnemy(u, GetOwningPlayer(caster)) end, action)
    end

    local function allies(caster, x, y, radius, action)
        around(x, y, radius, function(u)
            return IsUnitAlly(u, GetOwningPlayer(caster))
                and (IsUnitType(u, UNIT_TYPE_HERO) or Travel.hired(u)     -- hired soldiers too
                    or Defend.isPoint(u))
        end, action)
    end

    local function undead(u) return IsUnitType(u, UNIT_TYPE_UNDEAD) end

    -- a gold circle painted on the ground, with lights around its edge
    local function circle(x, y, radius, seconds)
        local image = CreateImage("ReplaceableTextures\\Selection\\SelectionCircleLarge.blp",
            radius * 2, radius * 2, 0, x - radius, y - radius, 0, 0, 0, 0, 2)
        SetImageRenderAlways(image, true)
        SetImageColor(image, 255, 215, 90, 255)
        ShowImage(image, true)
        local lights = {}
        for i = 0, 15 do
            local a = i * 0.3927
            local e = AddSpecialEffect("Doodads\\Cinematic\\OmniLight\\OmniLightOrange.mdl",
                x + radius * math.cos(a), y + radius * math.sin(a))
            lights[#lights + 1] = e
        end
        after(seconds, function()
            DestroyImage(image)
            for _, e in ipairs(lights) do DestroyEffect(e) end
        end)
    end

    -- every heal is rolled: a high one is a critical and doubles it
    local function heal(u, amount, art)
        if acting then amount = amount * Gear.spells(acting) * boost end
        local crit = Dice.on and GetRandomInt(1, 20) >= CRIT_FROM
        if crit then amount = amount * 2 end
        amount = math.floor(amount)
        SetWidgetLife(u, GetWidgetLife(u) + amount)
        show(art, u)
        Dice.float(u, crit and "|cffffcc00CRIT +" .. amount .. "|r" or "|cff40ff40+" .. amount .. "|r")
    end

    local function hurt(caster, u, amount)
        amount = amount * Gear.spells(caster) * boost
        UnitDamageTarget(caster, u, amount, false, true, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, WEAPON_TYPE_WHOKNOWS)
    end

    local function stun(u, seconds)
        if not alive(u) then return end
        BlzPauseUnitEx(u, true)
        after(seconds, function() BlzPauseUnitEx(u, false) end)
    end

    local HOLY = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
    local HEAL = "Abilities\\Spells\\Human\\Heal\\HealTarget.mdl"
    local CLAP = "Abilities\\Spells\\Human\\Thunderclap\\ThunderClapCaster.mdl"
    local RISE = "Abilities\\Spells\\Human\\Resurrect\\ResurrectTarget.mdl"
    local ROAR = "Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl"
    local WARD = "Abilities\\Spells\\Human\\Defend\\DefendCaster.mdl"
    local FIRE = "Abilities\\Spells\\Other\\Incinerate\\FireLordDeathExplode.mdl"
    local FLAMES = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrike1.mdl"
    local RAIN = "Abilities\\Spells\\Demon\\RainOfFire\\RainOfFireTarget.mdl"
    local FROST = "Abilities\\Spells\\Undead\\FrostNova\\FrostNovaTarget.mdl"
    local BLINK = "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl"
    local CURSE = "Abilities\\Spells\\Undead\\Curse\\CurseTarget.mdl"
    local NET = "Abilities\\Spells\\Orc\\Ensnare\\ensnareTarget.mdl"
    local ARROW = "Abilities\\Weapons\\MoonPriestessMissile\\MoonPriestessMissile.mdl"

    -- ---- the kits: each spell's effect is run(caster, rank, target, x, y)
    KITS = {
        Hmkg = {
            { id = "A0K1", name = "Challenge", ranks = 3, about = "Creatures must attack you: 4 / 5 / 6 s",
              run = function(caster, rank)
                  show(ROAR, caster)
                  local function order()
                      if not alive(caster) then return true end
                      enemies(caster, GetUnitX(caster), GetUnitY(caster), 450, function(u)
                          UnitRemoveAbility(u, FourCC("Apiv"))
                          IssueTargetOrder(u, "attack", caster)
                      end)
                      return false
                  end
                  order()
                  every(0.5, (rank + 3) * 2, order)
              end },
            { id = "A0K2", name = "Shield Slam", ranks = 3, about = "Hurt and stun: 2 / 2.5 / 3 s",
              run = function(caster, rank, target)
                  hurt(caster, target, 20 + 40 * rank)
                  show(CLAP, target)
                  stun(target, 1.5 + 0.5 * rank)
              end },
            { id = "A0K3", name = "Hearth Ale", ranks = 3, about = "Heal those beside you: 120 / 200 / 280",
              run = function(caster, rank)
                  allies(caster, GetUnitX(caster), GetUnitY(caster), 350, function(u) heal(u, 40 + 80 * rank, HEAL) end)
              end },
            { id = "A0K4", name = "Unbroken", ranks = 1, need = 6, about = "Level 6: allies take far less damage",
              run = function(caster)
                  allies(caster, GetUnitX(caster), GetUnitY(caster), 600, function(u)
                      lasting(shield, u, 0.4, 10)
                      local e = AddSpecialEffectTarget(WARD, u, "origin")
                      after(10, function() DestroyEffect(e) end)
                  end)
              end },
        },
        Hpal = {
            { id = "A0M1", name = "Mend", ranks = 3, about = "Heal one ally: 150 / 250 / 350",
              run = function(caster, rank, target)
                  if IsUnitEnemy(target, GetOwningPlayer(caster)) then
                      if not undead(target) then return end
                      show(HOLY, target)
                      hurt(caster, target, 50 + 100 * rank)
                  else heal(target, 50 + 100 * rank, HOLY) end
              end },
            { id = "A0M2", name = "Vigil", ranks = 3, about = "Healing circle: 25 / 40 / 55 a second",
              run = function(caster, rank, _, x, y)
                  circle(x, y, 300, 8)
                  every(1, 8, function()
                      burst(HEAL, x, y)
                      allies(caster, x, y, 300, function(u) heal(u, 10 + 15 * rank, HEAL) end)
                      enemies(caster, x, y, 300, function(u)
                          if undead(u) then hurt(caster, u, 10 + 15 * rank) end
                      end)
                  end)
              end },
            { id = "A0M3", name = "Rebuke", ranks = 3, about = "Hurt and stun: 100 / 175 / 250",
              run = function(caster, rank, target)
                  hurt(caster, target, 25 + 75 * rank)
                  show(CLAP, target)
                  stun(target, 1 + 0.5 * rank)
              end },
            { id = "A0M4", name = "Daybreak", ranks = 1, need = 6, about = "Level 6: great heal, raises the fallen",
              run = function(caster, _, _, x, y)
                  allies(caster, x, y, 450, function(u) heal(u, 500, RISE) end)
                  enemies(caster, x, y, 450, function(u)
                      if undead(u) then
                          show(HOLY, u)
                          hurt(caster, u, 400)
                      end
                  end)
                  if Spells.raise then Spells.raise(x, y, 450) end
              end },
        },
        Hjai = {
            { id = "A0J1", name = "Firebolt", ranks = 3, about = "One creature: 150 / 250 / 350",
              run = function(caster, rank, target)
                  show(FIRE, target)
                  hurt(caster, target, 50 + 100 * rank)
              end },
            { id = "A0J2", name = "Frost Ring", ranks = 3, about = "Hurt and slow a circle: 4 / 5 / 6 s",
              run = function(caster, rank, _, x, y)
                  enemies(caster, x, y, 250, function(u)
                      show(FROST, u)
                      hurt(caster, u, 20 + 40 * rank)
                      SetUnitMoveSpeed(u, GetUnitDefaultMoveSpeed(u) / 2)
                      lasting(held, u, "slow", 3 + rank, function()
                          if not Dice.has(u, "chilled") then SetUnitMoveSpeed(u, GetUnitDefaultMoveSpeed(u)) end
                      end)
                  end)
              end },
            { id = "A0J3", name = "Flare", ranks = 3, about = "Light in the fog: 6 / 8 / 10 s",
              run = function(_, rank, _, x, y)
                  if Spells.light then Spells.light(x, y, 450, 4 + 2 * rank) end
              end },
            { id = "A0J4", name = "Firestorm", ranks = 1, need = 6, about = "Level 6: burn a wide area",
              run = function(caster, _, _, x, y)
                  -- a moment later, or the finished cast puts her straight back to standing
                  after(0, function()
                      if not alive(caster) then return end
                      SetUnitAnimation(caster, "spell")
                      QueueUnitAnimation(caster, "stand")
                  end)
                  local function rain()
                      for _ = 1, 5 do
                          linger(RAIN, x + GetRandomReal(-250, 250), y + GetRandomReal(-250, 250), 3)
                      end
                  end
                  linger(FLAMES, x, y, 6)     -- the pillar of fire at the heart of it
                  rain()
                  every(1, 6, function()
                      rain()
                      enemies(caster, x, y, 350, function(u) hurt(caster, u, 90) end)
                  end)
              end },
        },
        Hvwd = {
            { id = "A0B1", name = "Shadow Step", ranks = 3, about = "Leap and hide; ready in 14 / 11 / 8 s",
              run = function(caster, _, _, x, y)
                  -- a shut gate cannot be leapt; the leap is simply lost
                  if Spells.blocked and Spells.blocked(GetUnitX(caster), GetUnitY(caster), x, y) then return end
                  burst(BLINK, GetUnitX(caster), GetUnitY(caster))
                  SetUnitPosition(caster, x, y)
                  show(BLINK, caster)
                  UnitAddAbility(caster, FourCC("Apiv"))
                  lasting(held, caster, "unseen", 3, function() UnitRemoveAbility(caster, FourCC("Apiv")) end)
              end },
            { id = "A0B2", name = "Marked Prey", ranks = 3, about = "Target takes more: 30 / 50 / 70",
              run = function(_, rank, target)
                  local e = AddSpecialEffectTarget(CURSE, target, "overhead")
                  lasting(mark, target, 1.1 + 0.2 * rank, 10)
                  Dice.set(target, "marked", true, 10)
                  after(10, function() DestroyEffect(e) end)
              end },
            { id = "A0B3", name = "Snare", ranks = 3, about = "A trap that roots: 3 / 4 / 5 s",
              run = function(caster, rank, _, x, y)
                  local trap = AddSpecialEffect(NET, x, y)
                  every(0.25, 120, function()
                      local caught = nil
                      enemies(caster, x, y, 150, function(u) caught = caught or u end)
                      if not caught then return false end
                      DestroyEffect(trap)
                      local net = AddSpecialEffectTarget(NET, caught, "origin")
                      SetUnitPropWindow(caught, 0)
                      lasting(held, caught, "root", 2 + rank, function()
                          SetUnitPropWindow(caught, GetUnitDefaultPropWindow(caught) * 3.14159 / 180)
                      end)
                      after(2 + rank, function() DestroyEffect(net) end)
                      return true
                  end)
                  after(30, function() DestroyEffect(trap) end)
              end },
            { id = "A0B4", name = "Arrow Storm", ranks = 1, need = 6, about = "Level 6: arrows rain on foes near you",
              run = function(caster)
                  local turn = 0
                  every(0.25, 9, function()
                      turn = turn + 1
                      local x, y = GetUnitX(caster), GetUnitY(caster)
                      local found = {}
                      enemies(caster, x, y, 700, function(u) found[#found + 1] = u end)
                      if turn > 8 or #found == 0 or not alive(caster) then return true end
                      local u = found[math.fmod(turn, #found) + 1]
                      show(ARROW, u)
                      hurt(caster, u, 150)
                      return false
                  end)
              end },
        },
    }

    Spells.kits = KITS
    Spells.help = { show = show, burst = burst, alive = alive, after = after, every = every,
        enemies = enemies, allies = allies, heal = heal, hurt = hurt }

    -- marked creatures take more from every blow and spell, shielded heroes less
    local function onDamage()
        local u = BlzGetEventDamageTarget()
        Dice.apply()     -- first, so marks and shields act on what the dice dealt
        if mark[u] then BlzSetEventDamage(GetEventDamage() * mark[u].value) end
        if shield[u] then BlzSetEventDamage(GetEventDamage() * shield[u].value) end
        Spells.after(u)
    end

    local function onCast()
        local code, caster = GetSpellAbilityId(), GetTriggerUnit()
        for _, kit in pairs(KITS) do
            for _, spell in ipairs(kit) do
                if code == FourCC(spell.id) then
                    local over = mastery(caster, spell)
                    acting, boost = caster, 1 + MASTERY_POWER * over
                    spell.run(caster, GetUnitAbilityLevel(caster, code), GetSpellTargetUnit(),
                        GetSpellTargetX(), GetSpellTargetY())
                    acting, boost = nil, 1
                end
            end
        end
    end

    -- A hero with a written kit loses the standard skill points, so only the spellbook teaches.
    local function takeSkillPoints(h)
        if kitOf(h.unit) and GetHeroSkillPoints(h.unit) > 0 then
            UnitModifySkillPoints(h.unit, -GetHeroSkillPoints(h.unit))
        end
    end

    function Spells.add(h)
        h.book = { points = PER_LEVEL * GetHeroLevel(h.unit), level = GetHeroLevel(h.unit), ranks = {} }
        takeSkillPoints(h)
        Spells.casters[#Spells.casters + 1] = h
        if not listening then
            listening = true
            local t = CreateTrigger()
            for id = 0, 3 do
                TriggerRegisterPlayerUnitEvent(t, Player(id), EVENT_PLAYER_UNIT_SPELL_EFFECT, nil)
            end
            TriggerAddAction(t, onCast)
            local d = CreateTrigger()
            for id = 0, 3 do
                TriggerRegisterPlayerUnitEvent(d, Player(id), EVENT_PLAYER_UNIT_DAMAGING, nil)
            end
            TriggerRegisterPlayerUnitEvent(d, Player(PLAYER_NEUTRAL_AGGRESSIVE), EVENT_PLAYER_UNIT_DAMAGING, nil)
            TriggerRegisterPlayerUnitEvent(d, Player(9), EVENT_PLAYER_UNIT_DAMAGING, nil)     -- the risen dead
            TriggerAddAction(d, onDamage)
        end
        local id = GetPlayerId(h.owner)
        if not windows[id] then makeWindow(h.owner) end
        refresh(windows[id])
    end

    -- Haste from gear is set on each ability ahead of time. Ending a cooldown and starting a shorter
    -- one after the cast left buttons looking ready before they were.
    local function quicken(h)
        local kit = kitOf(h.unit)
        if not kit then return end
        local _, haste = Gear.spells(h.unit)
        for _, s in ipairs(kit) do
            local code = FourCC(s.id)
            local level = GetUnitAbilityLevel(h.unit, code) - 1
            if level >= 0 then
                local wanted = BlzGetAbilityCooldown(code, level) * (100 - haste) / 100
                    * (100 - MASTERY_HASTE * mastery(h.unit, s)) / 100
                if math.abs(BlzGetUnitAbilityCooldown(h.unit, code, level) - wanted) > 0.05 then
                    BlzSetUnitAbilityCooldown(h.unit, code, level, wanted)
                end
            end
        end
    end

    function Spells.slowed(u)
        return held[u] ~= nil and held[u].value == "slow"
    end

    function Spells.tick(party)
        for _, h in ipairs(party) do
            local level = GetHeroLevel(h.unit)
            if level > h.book.level then
                h.book.points = h.book.points + PER_LEVEL * (level - h.book.level)
                h.book.level = level
            end
            takeSkillPoints(h)
            quicken(h)
        end
        for id = 0, 3 do
            if windows[id] then refresh(windows[id]) end
        end
    end

    function Spells.hide()
        for _, w in pairs(windows) do
            w.shown = false
            BlzFrameSetVisible(w.open, false)
            BlzFrameSetVisible(w.panel, false)
        end
    end
end
