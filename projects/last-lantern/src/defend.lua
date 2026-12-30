-- Defence quests: hold a point against waves. The point is someone channelling, or a building, and the
-- defence fails if it is destroyed (or the whole party falls). A new one is a new entry in SITES, plus a
-- quest in quests.lua that names it.
Defend = {}
do
    local RISEN, HOLDER = 9, 8                  -- the same player slots the castle uses
    local PREPARE, BETWEEN, BREATHER, RETRY = 12, 40, 6, 30
    -- creature type, health, damage
    local GHOUL, SKELETON = { "ugho", 260, 9 }, { "nska", 220, 11 }
    local ZOMBIE, HULK = { "nzom", 460, 17 }, { "uabo", 1500, 30 }
    local CHANNEL = "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTo.mdl"
    local DOOR = "Doodads\\Dungeon\\Terrain\\CaveGate\\CaveGate.mdl"

    local SITES = {
        tomb = {
            x = 15100, y = 1900, id = "hmpr", name = "Sister Ansa", health = 1600, perHero = 500, channel = true,
            from = { { 15350, 2550 }, { 17200, 1150 }, { 13900, -300 } },
            waves = { { SKELETON, SKELETON, GHOUL }, { SKELETON, GHOUL, GHOUL }, { SKELETON, ZOMBIE, GHOUL },
                { ZOMBIE, ZOMBIE, SKELETON }, { ZOMBIE, SKELETON, GHOUL } },
            champion = "The Tomb Warden",
            start = "Sister Ansa kneels and begins to sing the seal open. Keep them off her!",
            won = "The seal cracks and the old door grinds aside.",
            lost = "Sister Ansa falls back, hurt, and the seal holds.",
        },
        village = {
            x = 9850, y = -2800, id = "htow", name = "Cairn Cross Hall", health = 3200, perHero = 900,
            from = { { 9450, -1650 }, { 8450, -4050 }, { 10650, -2200 } },
            waves = { { GHOUL, GHOUL, SKELETON }, { GHOUL, SKELETON, SKELETON }, { GHOUL, ZOMBIE, SKELETON },
                { ZOMBIE, GHOUL, GHOUL }, { ZOMBIE, ZOMBIE, SKELETON } },
            champion = "The Dark's Own",
            start = "The dark is coming down all three roads. Hold the hall!",
            won = "The last of them breaks on the doorstep. Cairn Cross still stands.",
            lost = "The hall comes down, and the village scatters into the night.",
        },
    }

    local game
    local KEYS = { "tomb", "village" }        -- a fixed order, so every machine does the same
    local state = {}            -- key -> { unit, tag, door, wave, clock, foes, running, won, rest, done }

    local function alive(u)
        return u ~= nil and GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405
    end

    local function raise(key)
        local site, s = SITES[key], state[key]
        if s.unit then RemoveUnit(s.unit) end
        local u = CreateUnit(Player(HOLDER), FourCC(site.id), site.x, site.y, 270)
        BlzSetUnitName(u, site.name)
        SetUnitInvulnerable(u, true)            -- only while a defence runs can it be hurt
        if site.channel then
            SetUnitAcquireRange(u, 0)
            UnitRemoveAbility(u, FourCC("Aatk"))
            UnitRemoveAbility(u, FourCC("Amov"))
        end
        s.unit = u
    end

    local function clear(s)
        for _, u in ipairs(s.foes) do
            Scale.mods[u] = nil
            RemoveUnit(u)
        end
        s.foes = {}
    end

    local function finish(key, won)
        local site, s = SITES[key], state[key]
        s.running = false
        game.unflare(s.light)
        SetTextTagText(s.tag, "", 0.024)
        if s.glow then DestroyEffect(s.glow) s.glow = nil end
        if won then
            s.won = true
            SetUnitInvulnerable(s.unit, true)
            if s.door then
                BlzSetSpecialEffectColor(s.door, 255, 220, 140)
                game.flare(site.x, site.y, 700)
            end
            for _, h in ipairs(game.party) do
                Gear.drop(h, Gear.roll(h, 3), site.x, site.y - 220)
            end
            game.say("|cffffcc00" .. site.won .. "|r")
        else
            clear(s)
            s.rest = RETRY
            RemoveUnit(s.unit)
            s.unit = nil
            game.say("|cffff4040" .. site.lost .. "|r")
        end
        s.done(won)
    end

    local function foe(key, kind, from, i)
        local site, s = SITES[key], state[key]
        local x, y = from[1] + math.fmod(i, 3) * 110 - 110, from[2] + math.floor(i / 3) * 110
        local u = CreateUnit(Player(RISEN), FourCC(kind[1]), x, y, 270)
        Scale.foe(u, kind[1], kind[2], kind[3], kind == HULK)
        Scale.mods[u].minor = kind ~= HULK
        UnitAddSleep(u, false)
        SetUnitAcquireRange(u, 600)
        s.foes[#s.foes + 1] = u
        -- every third one goes straight for what you are guarding, whoever stands in the way
        if math.fmod(i, 3) == 0 then IssueTargetOrder(u, "attack", s.unit)
        else IssuePointOrder(u, "attack", site.x, site.y) end
        return u
    end

    local function spawn(key)
        local site, s = SITES[key], state[key]
        s.wave = s.wave + 1
        local kinds, count = site.waves[s.wave], 2 + s.wave + #game.party
        for i = 1, count do
            foe(key, kinds[1 + math.fmod(i, #kinds)], site.from[1 + math.fmod(i, #site.from)], i)
        end
        if s.wave == #site.waves then
            local boss = foe(key, HULK, site.from[1], 1)
            SetUnitScale(boss, 1.5, 1.5, 1.5)
            BlzSetUnitName(boss, site.champion)
            Music.boss(boss)
        end
        PingMinimap(site.from[1][1], site.from[1][2], 3)
        game.say("|cffff8040Wave " .. s.wave .. " of " .. #site.waves .. "!|r")
    end

    -- done(won) is called once, when the defence is decided
    function Defend.begin(key, done)
        local site, s = SITES[key], state[key]
        if not s or s.running or s.won or s.rest > 0 then return false end
        if not alive(s.unit) then raise(key) end
        local health = site.health + site.perHero * #game.party
        health = math.floor(health * (1 + 0.08 * math.max(0, Scale.level() - 8)))
        BlzSetUnitMaxHP(s.unit, health)
        SetWidgetLife(s.unit, health)
        SetUnitInvulnerable(s.unit, false)
        s.running, s.wave, s.clock, s.foes, s.done = true, 0, PREPARE, {}, done
        s.warned, s.order = 100, 0
        s.light = game.flare(site.x, site.y, 1500)
        game.setCheckpoint(site.x, site.y - 450)
        if site.channel then s.glow = AddSpecialEffect(CHANNEL, site.x, site.y) end
        PingMinimap(site.x, site.y, 6)
        game.say("|cffffcc00" .. site.start .. "|r")
        return true
    end

    local function run(key)
        local site, s = SITES[key], state[key]
        if not alive(s.unit) then return finish(key, false) end
        local standing = false
        for _, h in ipairs(game.party) do
            if not h.dead then standing = true end
        end
        if not standing then return finish(key, false) end

        for i = #s.foes, 1, -1 do
            if not alive(s.foes[i]) then table.remove(s.foes, i) end
        end
        if s.wave == #site.waves and #s.foes == 0 then return finish(key, true) end

        -- a cleared field brings the next wave sooner
        if #s.foes == 0 and s.wave > 0 and s.clock > BREATHER then s.clock = BREATHER end
        s.clock = s.clock - game.tick
        if s.clock <= 0 and s.wave < #site.waves then
            s.clock = BETWEEN
            spawn(key)
        end

        -- any that have stopped are sent on their way again
        s.order = s.order - game.tick
        if s.order <= 0 then
            s.order = 3
            for _, u in ipairs(s.foes) do
                if GetUnitCurrentOrder(u) ~= OrderId("attack") then IssuePointOrder(u, "attack", site.x, site.y) end
            end
            if site.channel then SetUnitAnimation(s.unit, "spell") end
        end

        local left = math.ceil(100 * GetWidgetLife(s.unit) / BlzGetUnitMaxHP(s.unit))
        SetTextTagText(s.tag, site.name .. ": " .. left .. " of 100   wave " .. s.wave .. " of " .. #site.waves, 0.024)
        for _, mark in ipairs({ 66, 33 }) do
            if left <= mark and s.warned > mark then
                s.warned = mark
                PingMinimap(site.x, site.y, 4)
                game.say("|cffff4040" .. site.name .. " is under attack!|r")
            end
        end
    end

    function Defend.tick()
        if Cinema.running then return end
        for _, key in ipairs(KEYS) do
            local s = state[key]
            if s.running then run(key)
            elseif s.rest > 0 then
                s.rest = s.rest - game.tick
                if s.rest <= 0 then raise(key) end
            end
        end
    end

    function Defend.running(key) return state[key].running end
    function Defend.won(key) return state[key].won == true end
    function Defend.ready(key) return not state[key].running and state[key].rest <= 0 end
    function Defend.wave(key) return state[key].wave .. " of " .. #SITES[key].waves end
    function Defend.site(key) return SITES[key] and SITES[key].x, SITES[key] and SITES[key].y end

    -- so that healing spells reach what is being defended
    function Defend.isPoint(u)
        for _, s in pairs(state) do
            if s.unit == u then return true end
        end
        return false
    end

    -- won in an earlier game
    function Defend.restore(key)
        local s = state[key]
        s.won = true
        if s.door then BlzSetSpecialEffectColor(s.door, 255, 220, 140) end
    end

    function Defend.start(context)
        game = context
        SetPlayerName(Player(RISEN), "The Risen")
        for _, p in ipairs(game.players) do
            SetPlayerAlliance(Player(HOLDER), p, ALLIANCE_PASSIVE, true)
            SetPlayerAlliance(p, Player(HOLDER), ALLIANCE_PASSIVE, true)
        end
        for _, key in ipairs(KEYS) do
            local site = SITES[key]
            state[key] = { rest = 0, foes = {}, wave = 0, tag = game.label(site.x, site.y + 190, "") }
            if site.channel then
                state[key].door = AddSpecialEffect(DOOR, site.x, site.y + 260)
                BlzSetSpecialEffectScale(state[key].door, 0.7)
                BlzSetSpecialEffectYaw(state[key].door, 4.712)
                game.label(site.x, site.y + 420, "The Sealed Tomb")
            end
            raise(key)
        end
    end
end
