-- Music. Each player hears what suits their own hero: a boss near, the siege, a fight, a dungeon, a town
-- or the road. Everything is worked out on every machine alike; only the sound itself is local.
-- Chat: -music says what is playing, -music boss (any track name) holds one, -music off, -music auto.
Music = {}
do
    local NAMES = { "theme", "village", "road", "fight", "boss", "castle", "dungeon", "vault", "roots",
        "archive", "sleeper", "dawn" }
    local STEP, FADE_OUT, FADE_IN = 0.1, 1.2, 1.5      -- seconds
    local EVERY = 1                       -- seconds between looks
    local FOE_REACH, BOSS_REACH, LINGER = 800, 1600, 8
    local TOWN_IN, TOWN_OUT = 1600, 2100
    local TOWNS = { "camp", "landing", "cairncross", "greyfold", "wickmere" }
    local SIEGE_REACH, KEEP_REACH = 5500, 2300
    local DEPTH = 4900                    -- the dungeons lie far apart, each in a circle this wide
    local DUNGEONS = {
        { x = 13000, y = -26700, track = "dungeon" }, { x = 25856, y = -512, track = "dungeon" }, { x = 1024, y = -27264, track = "dungeon" }, { x = -9536, y = -26752, track = "dungeon" },
        { x = -23616, y = -14720, track = "vault" }, { x = -23616, y = 11392, track = "roots" },
        { x = -192, y = 26240, track = "archive" },
    }

    local game, group
    local clock, age = 0, 0
    local bosses = {}                     -- by handle id: the track that boss calls for
    local ears = {}                       -- by player id: what that player hears
    local scene, held, heldFor = nil, nil, 0

    local function file(name) return "war3mapImported\\ll_" .. name .. ".mp3" end

    local function play(_, ear, name)
        ear.playing = name       -- what should be heard; the fading below brings it about
    end

    -- the old track sinks away, the new one rises. Only the volume and the sound itself are local.
    local function fade()
        for _, p in ipairs(game.players) do
            local ear = ears[GetPlayerId(p)]
            local level = ear.level
            if ear.heard ~= ear.playing then
                ear.level = math.max(0, ear.level - STEP / FADE_OUT)
                if ear.level == 0 then
                    if GetLocalPlayer() == p then VolumeGroupSetVolume(SOUND_VOLUMEGROUP_MUSIC, 0) end
                    ear.heard = ear.playing
                    if GetLocalPlayer() == p then
                        StopMusic(false)
                        if ear.heard ~= "off" then PlayMusic(file(ear.heard)) end
                    end
                end
            elseif ear.level < 1 then
                ear.level = math.min(1, ear.level + STEP / FADE_IN)
            end
            if ear.level ~= level and GetLocalPlayer() == p then
                VolumeGroupSetVolume(SOUND_VOLUMEGROUP_MUSIC, ear.level)
            end
        end
    end

    local function heroOf(p)
        local any = nil
        for _, h in ipairs(game.party) do
            if h.owner == p then
                if not h.dead then return h end
                any = any or h
            end
        end
        return any
    end

    -- the boss track and whether anything hostile is close
    local function enemies(x, y)
        local boss, near = nil, false
        GroupEnumUnitsInRange(group, x, y, BOSS_REACH, nil)
        ForGroup(group, function()
            local u = GetEnumUnit()
            local owner = GetPlayerId(GetOwningPlayer(u))
            if (owner == PLAYER_NEUTRAL_AGGRESSIVE or owner == 9) and GetWidgetLife(u) > 0.405 then
                local track = bosses[GetHandleId(u)]
                if track then boss = track
                elseif game.near(GetUnitX(u), GetUnitY(u), x, y, FOE_REACH) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) then
                    near = true
                end
            end
        end)
        GroupClear(group)
        return boss, near
    end

    local function within(place, x, y, r)
        local at = game.places[place]
        return game.near(x, y, at[1], at[2], r)
    end

    local function place(ear, x, y)
        for _, d in ipairs(DUNGEONS) do
            if game.near(x, y, d.x, d.y, DEPTH) then return d.track end
        end
        local reach = ear.place == "village" and TOWN_OUT or TOWN_IN
        for _, town in ipairs(TOWNS) do
            if within(town, x, y, reach) then return "village" end
        end
        if within("castle", x, y, KEEP_REACH) then return "village" end
        return "road"
    end

    local function choose(p, ear)
        if ear.forced then return ear.forced end
        if scene then return scene end
        if held then return held end
        local h = heroOf(p)
        if not h then return "theme" end
        local x, y = GetUnitX(h.unit), GetUnitY(h.unit)
        ear.place = place(ear, x, y)
        local boss, near = enemies(x, y)
        if boss then
            ear.battle, ear.till = boss, clock + LINGER
            return boss
        end
        if not Castle.silenced() and within("castle", x, y, SIEGE_REACH) then return "castle" end
        if near then
            ear.battle, ear.till = "fight", clock + LINGER
        end
        if ear.battle and clock < ear.till then return ear.battle end
        ear.battle = nil
        return ear.place
    end

    local function update()
        for _, p in ipairs(game.players) do
            local ear = ears[GetPlayerId(p)]
            play(p, ear, choose(p, ear))
        end
    end

    -- a unit whose presence calls for its own track
    function Music.boss(u, track) bosses[GetHandleId(u)] = track or "boss" end

    -- a track for as long as a scene lasts; nil when it ends
    function Music.scene(name)
        if not game then return end
        scene = name
        if name then update() end
    end

    -- a track for a set time, whatever else happens
    function Music.hold(name, seconds)
        held, heldFor = name, seconds
    end

    function Music.tick()
        clock = clock + game.tick
        if held then
            heldFor = heldFor - game.tick
            if heldFor <= 0 then held = nil end
        end
        age = age - game.tick
        if age > 0 then return end
        age = EVERY
        update()
    end

    function Music.start(context)
        game, group = context, CreateGroup()
        ClearMapMusic()
        local t = CreateTrigger()
        for _, p in ipairs(game.players) do
            ears[GetPlayerId(p)] = { level = 0 }
            TriggerRegisterPlayerChatEvent(t, p, "-music", false)
        end
        TriggerAddAction(t, function()
            local p = GetTriggerPlayer()
            local ear = ears[GetPlayerId(p)]
            local word = string.sub(GetEventPlayerChatString(), 8)
            if word == "auto" then ear.forced = nil
            elseif word == "off" then ear.forced = "off"
            else
                for _, name in ipairs(NAMES) do
                    if word == name then ear.forced = name end
                end
            end
            play(p, ear, choose(p, ear))
            Notice.tell(p, "Music: " .. ear.playing)
        end)
        update()
        TimerStart(CreateTimer(), STEP, true, fade)
    end
end
