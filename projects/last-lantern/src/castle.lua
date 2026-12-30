-- Emberfast, the fortress in the southern forest: its guards, the waves of lesser undead at the south
-- gate, and their source in the bone pit (three totems and the Bonecaller). The guards cannot be worn
-- down, so the castle never falls. Chat: -pit ends the undead, for testing.
Castle = {}
do
    local GUARDS = 8                       -- a spare player slot that fights beside the heroes
    local RISEN = 9                        -- and one for the waves: wild creeps would turn back for home
    local WAVE_EVERY, MOST_OUT, NOTICE = 30, 16, 7000
    local LESSER = { { "ugho", 130, 5 }, { "nska", 110, 6 } }

    local game, kit
    local posts, wave, totems = {}, {}, {}
    local clock, mend, rally = 8, 0, 0
    local kills, reached, ended = 0, false, false
    local caller, callerDead, called = nil, false, false

    local function at(name)
        local p = game.places[name]
        return p[1], p[2]
    end

    function Castle.kills() return kills end
    function Castle.reached() return reached end
    function Castle.broken()
        local n = 0
        for _, t in ipairs(totems) do
            if not kit.alive(t) then n = n + 1 end
        end
        return n
    end
    function Castle.callerDead() return callerDead end
    function Castle.silenced() return ended end

    local function friendly(id, x, y, facing, name)
        local u = CreateUnit(Player(GUARDS), FourCC(id), x, y, facing)
        if name then BlzSetUnitName(u, name) end
        return u
    end

    local function scenery(id, x, y, name)
        local u = friendly(id, x, y, 270, name)
        SetUnitInvulnerable(u, true)
        return u
    end

    local function spawnWave()
        local out = #wave
        if out >= MOST_OUT then return end
        for i = 1, math.min(6 + #game.party, MOST_OUT - out) do
            local kind = LESSER[1 + math.fmod(i, 2)]
            local x, y = 550 + math.fmod(i, 5) * 220, -17300 - math.floor(i / 5) * 170
            local u = CreateUnit(Player(RISEN), FourCC(kind[1]), x, y, 90)
            Scale.foe(u, kind[1], kind[2], kind[3])
            Scale.mods[u].minor = true
            UnitAddSleep(u, false)          -- they rise at night and must not doze
            SetUnitAcquireRange(u, 700)
            IssuePointOrder(u, "attack", 1000, -13700)
            wave[#wave + 1] = u
        end
    end

    -- the nearest of the dead that has come within reach of the south gate
    local function atTheGate(guard)
        local best, far = nil, 0
        for _, u in ipairs(wave) do
            local x, y = GetUnitX(u), GetUnitY(u)
            if kit.alive(u) and y > -15200 and y < -13300 and x > 100 and x < 1900 then
                local dx, dy = x - GetUnitX(guard), y - GetUnitY(guard)
                local d = dx * dx + dy * dy
                if not best or d < far then best, far = u, d end
            end
        end
        return best
    end

    local function endUndead()
        if ended then return end
        ended = true
        Fog.clear("pit")
        for _, u in ipairs(wave) do
            if kit.alive(u) then KillUnit(u) end
        end
        Chapter.reward(500)
        game.say("|cffffcc00The bone pit falls silent. Every risen thing at the gate drops where it stands.|r")
    end

    function Castle.tick()
        for i = #wave, 1, -1 do
            if not kit.alive(wave[i]) then
                table.remove(wave, i)
                if not ended then kills = kills + 1 end
            end
        end

        -- any of the dead that have stopped are sent at the guard line again
        rally = rally - game.tick
        if rally <= 0 then
            rally = 2
            for _, u in ipairs(wave) do
                if GetUnitCurrentOrder(u) ~= OrderId("attack") then IssuePointOrder(u, "attack", 1000, -13700) end
            end
        end

        -- the guards mend. Every one of them goes for anything that reaches the gate, and returns after
        mend = mend - game.tick
        if mend <= 0 then
            mend = 1
            for _, g in ipairs(posts) do
                if kit.alive(g.unit) then
                    SetWidgetLife(g.unit, BlzGetUnitMaxHP(g.unit))
                    local foe = atTheGate(g.unit)
                    if foe then
                        if GetUnitCurrentOrder(g.unit) ~= OrderId("attack") then IssueTargetOrder(g.unit, "attack", foe) end
                    elseif not game.near(GetUnitX(g.unit), GetUnitY(g.unit), g.x, g.y, 120) then
                        IssuePointOrder(g.unit, "move", g.x, g.y)
                    end
                end
            end
        end

        local cx, cy = at("castle")
        if kit.anyHero(cx, -11500, 900) then
            if not reached then
                reached = true
                game.setCheckpoint(cx, cy + 600)
                game.say("|cffffcc00Emberfast. Captain Rhosyn holds the south gate, and the dead keep coming.|r")
            end
        end

        if not ended and kit.anyHero(cx, cy, NOTICE) then
            clock = clock - game.tick
            if clock <= 0 then
                clock = WAVE_EVERY
                spawnWave()
            end
        end

        local px, py = at("pit")
        if not callerDead then
            if not caller and kit.anyHero(px, py, 900) then
                local n = #game.party
                caller = kit.creature({ "unec", 1800 + 1200 * n, 26 + 4 * n }, px, py - 200)
                Music.boss(caller)
                SetUnitScale(caller, 1.8, 1.8, 1.8)
                BlzSetUnitName(caller, "The Bonecaller")
                called = false
                game.say("|cffff8040The Bonecaller looks up from its pit. Break the totems, and end it.|r")
            elseif caller and not kit.alive(caller) then
                caller, callerDead = nil, true
                game.say("The Bonecaller comes apart.")
            elseif caller and not called and GetWidgetLife(caller) < BlzGetUnitMaxHP(caller) / 2 then
                called = true
                for i = 1, 6 do kit.creature(LESSER[1], px - 400 + i * 120, py + 100) end
                game.say("The pit gives up more of its dead.")
            end
        end
        if callerDead and Castle.broken() == #totems then endUndead() end
    end

    function Castle.pack()
        return ended and { "pit" } or {}
    end

    function Castle.restore(set)
        if not set.pit then return end
        ended, callerDead = true, true
        for _, t in ipairs(totems) do RemoveUnit(t) end
        Fog.clear("pit")
    end

    function Castle.reset()
        caller = nil
    end

    function Castle.start(context, helpers)
        game, kit = context, helpers
        local guard = Player(GUARDS)
        SetPlayerName(guard, "Castle Guard")
        SetPlayerName(Player(RISEN), "The Risen")
        for _, p in ipairs(game.players) do
            SetPlayerAlliance(guard, p, ALLIANCE_PASSIVE, true)
            SetPlayerAlliance(p, guard, ALLIANCE_PASSIVE, true)
        end

        local cx, cy = at("castle")
        -- the walls are terrain; these stand inside them
        scenery("hcas", cx - 700, cy + 100, "Emberfast Keep")
        scenery("hbar", cx + 1200, cy + 500, "Barracks")
        scenery("hbla", cx + 1250, cy - 500, "Armoury")
        scenery("hars", cx - 1700, cy - 700, "Chantry")
        Inn.add(cx - 1550, cy + 800, "The Gatehouse Inn")
        for _, corner in ipairs({ { -1850, 1250 }, { 1850, 1250 }, { -1850, -1250 }, { 1850, -1250 },
            { -620, -1250 }, { 620, -1250 }, { -620, 1250 }, { 620, 1250 } }) do
            friendly("hgtw", cx + corner[1], cy + corner[2], 270, "Watchtower")
        end
        local captain = scenery("hkni", cx - 100, cy - 900, "Captain Rhosyn")
        SetUnitPosition(captain, cx - 100, cy - 500)
        SetUnitAcquireRange(captain, 0)
        for i = 0, 11 do
            local x, y = 640 + math.fmod(i, 4) * 240, -14250 + math.floor(i / 4) * 170
            local u = friendly(i < 8 and "hfoo" or "hrif", x, y, 270, "Castle Guard")
            BlzSetUnitMaxHP(u, 3000)
            SetWidgetLife(u, 3000)
            BlzSetUnitBaseDamage(u, 30, 0)
            posts[#posts + 1] = { unit = u, x = x, y = y }
        end
        for _, spot in ipairs({ { -350, 1400 }, { 350, 1400 }, { -350, -1400 }, { 350, -1400 }, { -900, 0 },
            { 700, 0 } }) do
            game.standingTorch(cx + spot[1], cy + spot[2])
        end
        game.flare(cx, cy, 2300)               -- the castle keeps its own lamps, out to the field
        game.flare(cx, -15600, 1500)
        game.label(cx, -11300, "Emberfast")
        game.label(-500, -6500, "To Emberfast")

        -- the waves claw up out of a graveyard gone bad
        for _, x in ipairs({ 560, 1440 }) do
            local yard = scenery("ugrv", x, -17900, "Corrupted Graveyard")
            SetUnitVertexColor(yard, 140, 190, 120, 255)
        end
        for row = 0, 2 do
            for i = 0, 5 do
                AddSpecialEffect("Doodads\\LordaeronSummer\\Props\\Grave\\Grave.mdl", 500 + i * 200, -17300 - row * 190)
            end
        end
        game.label(1000, -17700, "The Fouled Graves")

        local px, py = at("pit")
        for _, spot in ipairs({ { -550, -100 }, { 550, -100 }, { 0, -700 } }) do
            local t = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC("uzig"), px + spot[1], py + spot[2], 270)
            BlzSetUnitName(t, "Bone Totem")
            SetUnitScale(t, 0.8, 0.8, 0.8)
            BlzSetUnitMaxHP(t, 900)
            SetWidgetLife(t, 900)
            BlzSetUnitBaseDamage(t, 0, 0)
            totems[#totems + 1] = t
        end
        game.label(px, py + 650, "The Bone Pit")

        local chat = CreateTrigger()
        for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(chat, p, "-pit", true) end
        TriggerAddAction(chat, function()
            for _, t in ipairs(totems) do KillUnit(t) end
            if caller then KillUnit(caller) end
            caller, callerDead = nil, true
        end)
    end
end
