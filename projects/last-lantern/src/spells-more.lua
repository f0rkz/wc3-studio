-- The second row of spells (Z X C V), built on the dice: saves, conditions, advantage and armor class.
-- Z, X and C open at level 4, V at level 8. Effects are run(caster, rank, target, x, y) like the first row.
do
    local help = Spells.help
    local show, burst, alive, after, every = help.show, help.burst, help.alive, help.after, help.every
    local enemies, allies, heal, hurt = help.enemies, help.allies, help.heal, help.hurt

    local ROAR = "Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl"
    local CLAP = "Abilities\\Spells\\Human\\Thunderclap\\ThunderClapCaster.mdl"
    local WARD = "Abilities\\Spells\\Human\\Defend\\DefendCaster.mdl"
    local HOLY = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
    local HEAL = "Abilities\\Spells\\Human\\Heal\\HealTarget.mdl"
    local BLESS = "Abilities\\Spells\\Human\\InnerFire\\InnerFireTarget.mdl"
    local SLEEP = "Abilities\\Spells\\Undead\\Sleep\\SleepTarget.mdl"
    local FEAR = "Abilities\\Spells\\Undead\\Curse\\CurseTarget.mdl"
    local BLINK = "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl"
    local BOLT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
    local ARROW = "Abilities\\Weapons\\MoonPriestessMissile\\MoonPriestessMissile.mdl"
    local GLOW = "Doodads\\Cinematic\\OmniLight\\OmniLightOrange.mdl"

    local guarding = {}      -- guarded unit -> the protector
    local asleep = {}        -- unit -> its z effect

    -- an effect that stays on a unit for as long as a condition lasts
    local function wear(u, name, value, seconds, art, finish)
        local e = art and AddSpecialEffectTarget(art, u, "overhead")
        if e then after(seconds, function() DestroyEffect(e) end) end
        Dice.set(u, name, value, seconds, finish)
    end

    local function wake(u)
        if not asleep[u] then return end
        DestroyEffect(asleep[u])
        asleep[u] = nil
        BlzPauseUnitEx(u, false)
        Dice.clear(u, "asleep")
    end

    -- push a unit, unless a shut gate is in the way
    local function push(u, x, y)
        if Spells.blocked and Spells.blocked(GetUnitX(u), GetUnitY(u), x, y) then return end
        SetUnitPosition(u, x, y)
    end

    -- drive a creature toward a spot, stopping short of any wall, drop or unwalkable ground
    local function shove(u, x, y)
        local fx, fy = GetUnitX(u), GetUnitY(u)
        local level = GetTerrainCliffLevel(fx, fy)
        local dx, dy = x - fx, y - fy
        local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dy * dy) / 32))
        local tx, ty = fx, fy
        for i = 1, steps do
            local nx, ny = fx + dx * i / steps, fy + dy * i / steps
            -- the native answers true where the ground can NOT be walked
            if GetTerrainCliffLevel(nx, ny) ~= level or IsTerrainPathable(nx, ny, PATHING_TYPE_WALKABILITY) then break end
            tx, ty = nx, ny
        end
        if tx == fx and ty == fy then return end
        push(u, tx, ty)
        -- beside a wall the game may still pick a free spot on top of it
        if GetTerrainCliffLevel(GetUnitX(u), GetUnitY(u)) ~= level then SetUnitPosition(u, fx, fy) end
    end

    local function away(u, fx, fy, distance)
        local dx, dy = GetUnitX(u) - fx, GetUnitY(u) - fy
        local len = math.max(1, math.sqrt(dx * dx + dy * dy))
        return GetUnitX(u) + dx / len * distance, GetUnitY(u) + dy / len * distance
    end

    -- called once a blow's size is settled: guards take it, Last Stand stops it, sleepers wake
    function Spells.after(u)
        local damage = GetEventDamage()
        if damage <= 0 then return end
        local guard = Dice.has(u, "guard") and guarding[u]
        if guard and alive(guard) then
            BlzSetEventDamage(0)
            if Dice.has(guard, "stand") then SetWidgetLife(guard, math.max(1, GetWidgetLife(guard) - damage))
            elseif GetWidgetLife(guard) - damage <= 0.5 then KillUnit(guard)
            else SetWidgetLife(guard, GetWidgetLife(guard) - damage) end
            return
        end
        if Dice.has(u, "stand") then BlzSetEventDamage(math.min(damage, math.max(0, GetWidgetLife(u) - 1))) end
        wake(u)
    end

    local function add(code, spells)
        for _, s in ipairs(spells) do table.insert(Spells.kits[code], s) end
    end

    add("Hmkg", {
        { id = "A0K5", name = "Shove", ranks = 3, need = 4, about = "Level 4: knock back and prone",
          run = function(caster, rank, target)
              show(CLAP, target)
              if Dice.save(caster, target, "fort") then return end
              local x, y = away(target, GetUnitX(caster), GetUnitY(caster), 100 + 50 * rank)
              shove(target, x, y)
              BlzPauseUnitEx(target, true)
              Dice.set(target, "prone", true, 1.5 + 0.5 * rank)
              after(1.5 + 0.5 * rank, function() BlzPauseUnitEx(target, false) end)
          end },
        { id = "A0K6", name = "Guard", ranks = 3, need = 4, about = "Level 4: take an ally's blows",
          run = function(caster, rank, target)
              guarding[target] = caster
              wear(target, "guard", true, 6 + 2 * rank, WARD)
          end },
        { id = "A0K7", name = "War Cry", ranks = 3, need = 4, about = "Level 4: allies have advantage",
          run = function(caster, rank)
              show(ROAR, caster)
              allies(caster, GetUnitX(caster), GetUnitY(caster), 600, function(u)
                  wear(u, "warcry", true, 4 + 2 * rank, BLESS)
              end)
          end },
        { id = "A0K8", name = "Last Stand", ranks = 1, need = 8, about = "Level 8: you cannot be felled",
          run = function(caster) wear(caster, "stand", true, 8, WARD) end },
    })

    add("Hpal", {
        { id = "A0M5", name = "Greater Mend", ranks = 3, need = 4, about = "Level 4: a great heal: 450 / 700 / 950",
          run = function(_, rank, target)
              heal(target, 200 + 250 * rank, HEAL)
          end },
        { id = "A0M6", name = "Blessing", ranks = 3, need = 4, about = "Level 4: +1d4 to attack rolls",
          run = function(_, rank, target) wear(target, "bless", true, 10 + 5 * rank, BLESS) end },
        { id = "A0M7", name = "Turn the Restless", ranks = 3, need = 4, about = "Level 4: creatures flee",
          run = function(caster, rank)
              show(HOLY, caster)
              enemies(caster, GetUnitX(caster), GetUnitY(caster), 450, function(u)
                  if Dice.save(caster, u, "will") then return end
                  wear(u, "frightened", true, 3 + rank, FEAR, function() IssueImmediateOrder(u, "stop") end)
                  every(0.5, (3 + rank) * 2, function()
                      if not alive(u) or not alive(caster) then return true end
                      local x, y = away(u, GetUnitX(caster), GetUnitY(caster), 300)
                      IssuePointOrder(u, "move", x, y)
                      return false
                  end)
              end)
          end },
        { id = "A0M8", name = "Dawnward", ranks = 1, need = 8, about = "Level 8: a circle they cannot enter",
          run = function(caster, _, _, x, y)
              local ring = {}
              for i = 0, 11 do
                  local a = i * 0.5236
                  ring[#ring + 1] = AddSpecialEffect(GLOW, x + 300 * math.cos(a), y + 300 * math.sin(a))
              end
              every(0.25, 48, function()
                  enemies(caster, x, y, 300, function(u)
                      local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
                      local len = math.max(1, math.sqrt(dx * dx + dy * dy))
                      shove(u, x + dx / len * 330, y + dy / len * 330)
                  end)
              end)
              after(12, function()
                  for _, e in ipairs(ring) do DestroyEffect(e) end
              end)
          end },
    })

    add("Hjai", {
        { id = "A0J5", name = "Misty Step", ranks = 3, need = 4, about = "Level 4: a short blink",
          run = function(caster, _, _, x, y)
              burst(BLINK, GetUnitX(caster), GetUnitY(caster))
              push(caster, x, y)
              show(BLINK, caster)
          end },
        { id = "A0J6", name = "Slumber", ranks = 3, need = 4, about = "Level 4: put an area to sleep",
          run = function(caster, rank, _, x, y)
              enemies(caster, x, y, 250, function(u)
                  if asleep[u] or Dice.save(caster, u, "will") then return end
                  local z = AddSpecialEffectTarget(SLEEP, u, "overhead")
                  asleep[u] = z
                  BlzPauseUnitEx(u, true)
                  Dice.set(u, "asleep", true, 4 + 2 * rank, function() wake(u) end)
              end)
          end },
        { id = "A0J7", name = "Ward", ranks = 3, need = 4, about = "Level 4: +4 armor class",
          run = function(_, rank, target) wear(target, "ward", true, 10 + 5 * rank, WARD) end },
        { id = "A0J8", name = "Chain Lightning", ranks = 1, need = 8, about = "Level 8: leaps between five",
          run = function(caster, _, target)
              local struck, current, jumps = {}, target, 0
              every(0.2, 5, function()
                  if not current or not alive(current) then return true end
                  struck[current] = true
                  show(BOLT, current)
                  local x, y = GetUnitX(current), GetUnitY(current)
                  hurt(caster, current, Dice.save(caster, current, "ref") and 110 or 220)
                  jumps = jumps + 1
                  current = nil
                  enemies(caster, x, y, 500, function(u)
                      if not struck[u] and not current then current = u end
                  end)
                  return jumps >= 5 or not current
              end)
          end },
    })

    add("Hvwd", {
        { id = "A0B5", name = "Aimed Shot", ranks = 3, need = 4, about = "Level 4: advantage, double dice",
          run = function(caster, _, target)
              show(ARROW, target)
              local damage = Dice.aim(caster, target)
              if damage > 0 then hurt(caster, target, damage) end
          end },
        { id = "A0B6", name = "Volley", ranks = 3, need = 4, about = "Level 4: a fan of arrows",
          run = function(caster, rank, _, x, y)
              local cx, cy = GetUnitX(caster), GetUnitY(caster)
              local ax, ay = x - cx, y - cy
              local aim = math.max(1, math.sqrt(ax * ax + ay * ay))
              enemies(caster, cx, cy, 600, function(u)
                  local dx, dy = GetUnitX(u) - cx, GetUnitY(u) - cy
                  local len = math.max(1, math.sqrt(dx * dx + dy * dy))
                  if (dx * ax + dy * ay) / (len * aim) < 0.8 then return end
                  show(ARROW, u)
                  local damage = 30 + 50 * rank
                  if Dice.save(caster, u, "ref") then damage = damage / 2 end
                  hurt(caster, u, damage)
              end)
          end },
        { id = "A0B7", name = "Raven", ranks = 3, need = 4, about = "Level 4: light a distant spot",
          run = function(_, rank, _, x, y)
              if Spells.light then Spells.light(x, y, 500, 5 + 3 * rank) end
          end },
        { id = "A0B8", name = "Moonlit Hunt", ranks = 1, need = 8, about = "Level 8: marked foes always crit",
          run = function(caster) wear(caster, "hunt", true, 12, BLESS) end },
    })
end
