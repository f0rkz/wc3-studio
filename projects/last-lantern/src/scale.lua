-- Creatures grow with the party, and marked ground: the slam that bosses share.
Scale = { mods = {} }
do
    -- the hero level each creature was tuned for
    local BASE = { ngh1 = 4, ngh2 = 5, uske = 5, nska = 4, ugho = 4, nzom = 6, nmrl = 6, uabo = 7,
        unec = 8, nmrm = 7, uban = 8, nskg = 8, uzig = 6, ninf = 11 }
    local party = {}

    function Scale.start(heroes) party = heroes end

    function Scale.level()
        if #party == 0 then return 3 end
        local total = 0
        for _, h in ipairs(party) do total = total + GetHeroLevel(h.unit) end
        return math.floor(total / #party + 0.5)
    end

    -- health and damage are the untouched values; kind is the four letter unit type
    function Scale.foe(u, kind, health, damage, boss, base)
        local over = math.max(0, Scale.level() - (base or BASE[kind] or 5))
        local toughness = 1 + (boss and 0.18 or 0.12) * over
        local force = 1 + (boss and 0.07 or 0.09) * over
        local hp = math.floor(health * toughness)
        BlzSetUnitMaxHP(u, hp)
        SetWidgetLife(u, hp)
        BlzSetUnitBaseDamage(u, math.floor(damage * force), 0)
        Scale.mods[u] = { damage = force, bonus = math.min(5, math.floor(over / 3)), boss = boss }
    end
end

Hazard = {}
do
    local TICK, RADIUS = 0.25, 240
    local MARK = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrikeTarget.mdl"
    local CLAP = "Abilities\\Spells\\Human\\ThunderClap\\ThunderClapCaster.mdl"
    local pending, casters = {}, {}
    local party = {}
    -- pools: ground that stays dangerous
    local POOL_RADIUS, POOL_WARNING, POOL_LASTS, POOL_SHARE = 220, 2, 14, 0.08
    local SPLASH = "Abilities\\Spells\\Other\\CrushingWave\\CrushingWaveDamage.mdl"
    local pools = {}

    local function alive(u) return GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405 end

    local function burst(h)
        DestroyEffect(h.mark)
        DestroyEffect(AddSpecialEffect(CLAP, h.x, h.y))
        for _, p in ipairs(party) do
            local dx, dy = GetUnitX(p.unit) - h.x, GetUnitY(p.unit) - h.y
            if not p.dead and not h.hit[p] and dx * dx + dy * dy <= RADIUS * RADIUS then
                h.hit[p] = true
                -- a share of the hero's own health, so it hurts the same at any level
                local life = GetWidgetLife(p.unit) - h.share * BlzGetUnitMaxHP(p.unit)
                if life <= 0.5 then KillUnit(p.unit) else SetWidgetLife(p.unit, life) end
            end
        end
    end

    local function dry(p)
        DestroyEffect(p.mark)
        if p.image then DestroyImage(p.image) end
    end

    local function flood(p)
        p.image = CreateImage("ReplaceableTextures\\Selection\\SelectionCircleLarge.blp",
            POOL_RADIUS * 2, POOL_RADIUS * 2, 0, p.x - POOL_RADIUS, p.y - POOL_RADIUS, 0, 0, 0, 0, 2)
        SetImageRenderAlways(p.image, true)
        SetImageColor(p.image, 40, 110, 255, 255)
        ShowImage(p.image, true)
    end

    -- warned first, then wet: a hero in the water loses a share of their health each second,
    -- once however many pools lie over one another
    local wet = 0
    local function soaked(x, y)
        for _, p in ipairs(pools) do
            local dx, dy = x - p.x, y - p.y
            if p.image and dx * dx + dy * dy <= POOL_RADIUS * POOL_RADIUS then return true end
        end
        return false
    end

    local function tickPools()
        for i = #pools, 1, -1 do
            local p = pools[i]
            p.age = p.age + TICK
            if not p.image and p.age >= POOL_WARNING then flood(p) end
            if p.age >= POOL_WARNING + POOL_LASTS then
                table.remove(pools, i)
                dry(p)
            end
        end
        wet = wet + TICK
        if wet < 1 then return end
        wet = 0
        for _, p in ipairs(pools) do
            if p.image then DestroyEffect(AddSpecialEffect(SPLASH, p.x, p.y)) end
        end
        for _, h in ipairs(party) do
            if not h.dead and soaked(GetUnitX(h.unit), GetUnitY(h.unit)) then
                local life = GetWidgetLife(h.unit) - POOL_SHARE * BlzGetUnitMaxHP(h.unit)
                if life <= 0.5 then KillUnit(h.unit) else SetWidgetLife(h.unit, life) end
            end
        end
    end

    local function tick()
        if Cinema.running then return end
        tickPools()
        for i = #pending, 1, -1 do
            local h = pending[i]
            h.left = h.left - TICK
            if h.left <= 0 then
                table.remove(pending, i)
                burst(h)
            end
        end
        for k = #casters, 1, -1 do
            local c = casters[k]
            local u = c.unit
            if not alive(u) then
                table.remove(casters, k)
                -- the water drains away with whatever raised it
                if c.pool then
                    for _, p in ipairs(pools) do dry(p) end
                    pools = {}
                end
            else
                c.wait = c.wait - TICK
                if c.wait <= 0 then
                    c.wait = c.every
                    local near, hit = false, {}
                    for _, p in ipairs(party) do
                        local x, y = GetUnitX(p.unit), GetUnitY(p.unit)
                        local dx, dy = x - GetUnitX(u), y - GetUnitY(u)
                        if not p.dead and dx * dx + dy * dy <= 1100 * 1100 then
                            near = true
                            if c.pool then
                                pools[#pools + 1] = { x = x, y = y, age = 0, mark = AddSpecialEffect(MARK, x, y) }
                            else
                                pending[#pending + 1] = { x = x, y = y, left = 2.5, share = c.share, hit = hit,
                                    mark = AddSpecialEffect(MARK, x, y) }
                            end
                        end
                    end
                    if near then Notice.say("|cffff8040" .. c.words .. "|r", 4) end
                end
            end
        end
    end

    -- every few seconds u marks the ground under each nearby hero; share is of their full health
    function Hazard.add(u, share, every, words)
        casters[#casters + 1] = { unit = u, share = share, every = every, wait = 6, words = words }
    end

    -- every few seconds u leaves a pool under each nearby hero, so the fight has to keep moving
    function Hazard.pools(u, every, words)
        casters[#casters + 1] = { unit = u, pool = true, every = every, wait = 11, words = words }
    end

    function Hazard.clear()
        for _, p in ipairs(pools) do dry(p) end
        pools = {}
        for _, h in ipairs(pending) do DestroyEffect(h.mark) end
        pending, casters = {}, {}
    end

    function Hazard.start(heroes)
        party = heroes
        TimerStart(CreateTimer(), TICK, true, tick)
    end
end
