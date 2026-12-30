-- The Drowned Village, west of Emberwatch: Ferry Landing and its inn, two winches that drain the chapel
-- ward, survivors, a sunken bell, the Ferryman and the chapel beacon. Chat: -drown finishes the next step.
Drowned = {}
do
    local GATE_FLOOD = 4                       -- order of the gates in layout.json
    local DEAD = { "nzom", 560, 22 }
    local LURKER = { "nmrl", 640, 26 }

    local game, kit
    local winches, survivors = {}, {}
    local drained, beaconLit, reached = false, false, false
    local found, bellRaised = 0, false
    local bellTag, beaconTag
    local boss, bossDead = nil, false

    local function at(name)
        local p = game.places[name]
        return p[1], p[2]
    end

    function Drowned.drained() return drained end
    function Drowned.bossDead() return bossDead end
    function Drowned.lit() return beaconLit end
    function Drowned.found() return found end
    function Drowned.bell() return bellRaised end

    function Drowned.pack()
        local list = {}
        if drained then list[#list + 1] = "drown" end
        if bossDead then list[#list + 1] = "ferry" end
        if beaconLit then list[#list + 1] = "chapel" end
        return list
    end

    function Drowned.restore(set)
        if not (set.drown or set.chapel) then return end
        drained = true
        for _, w in ipairs(winches) do
            w.turned, w.thing.off = true, true
            Interact.pull(w.lever)
            SetTextTagText(w.tag, "Turned", 0.024)
        end
        game.openGate(GATE_FLOOD)
        bossDead = set.ferry or set.chapel or false
        if not set.chapel then return end
        beaconLit = true
        Fog.clear("drowned")
        local x, y = at("chapel")
        SetTextTagText(beaconTag, "Lit beacon", 0.024)
        Beacon.light(x, y + 450)
        game.flare(x, y + 450, 1500)
        game.standingTorch(x - 120, y + 450)
        game.standingTorch(x + 120, y + 450)
    end

    local function mob(x, y, dead, lurkers)
        local units = {}
        for i = 1, dead do
            units[#units + 1] = kit.creature(DEAD, x + math.fmod(i, 3) * 130 - 130, y + math.floor((i - 1) / 3) * 130)
        end
        for i = 1, lurkers do units[#units + 1] = kit.creature(LURKER, x + i * 140 - 210, y - 180) end
        return units
    end

    local function turn(w)
        w.turned = true
        w.thing.off = true
        Interact.pull(w.lever)
        SetTextTagText(w.tag, "Turned", 0.024)
        local left = 0
        for _, o in ipairs(winches) do
            if not o.turned then left = left + 1 end
        end
        if left > 0 then
            game.say("The winch screams and holds. Somewhere the water moves. One more.")
            return
        end
        drained = true
        game.openGate(GATE_FLOOD)
        game.say("|cffffcc00The flood gate drops open. The way north to the chapel is clear.|r")
    end

    local function rescue(s)
        s.found = true
        found = found + 1
        local x, y = at("landing")
        SetUnitPosition(s.unit, x - 250 + 200 * found, y - 320)
        SetTextTagText(s.tag, "", 0.024)
        game.say(s.name .. " runs for the ferry landing. " .. found .. " of " .. #survivors .. ".")
    end

    local function raiseBell()
        bellRaised = true
        SetTextTagText(bellTag, "The bell, raised", 0.024)
        game.say("|cffc8a2ffThe bell breaks the surface and tolls once. Things answer it.|r")
        local x, y = at("bell")
        mob(x + 250, y, #game.party + 2, 1)
    end

    local function light()
        beaconLit = true
        Fog.clear("drowned")
        local x, y = at("chapel")
        y = y + 450
        SetTextTagText(beaconTag, "Lit beacon", 0.024)
        Beacon.light(x, y, true)
        game.flare(x, y, 1500)
        game.standingTorch(x - 120, y)
        game.standingTorch(x + 120, y)
        game.setCheckpoint(x, y - 300)
        Chapter.reward(200)
        Cinema.play({
            { x = x, y = y, portrait = "nvl2", speaker = "Brother Aldo", seconds = 7, distance = 1700,
              text = "The chapel lamp. I had given up on ever seeing it burn." },
            { x = x, y = y - 300, portrait = "nvl2", speaker = "Brother Aldo", seconds = 7, distance = 1300,
              text = "The Ferryman took no coin from the drowned. He was holding them down there for something." },
        })
    end

    function Drowned.tick()
        local lx, ly = at("landing")
        if not reached and kit.anyHero(lx, ly, 700) then
            reached = true
            game.setCheckpoint(lx, ly - 100)
            game.say("|cffffcc00Ferry Landing. The Ferry Rest has beds, and Hesta has work for you.|r")
        end
        for _, s in ipairs(survivors) do
            if not s.found and kit.anyHero(GetUnitX(s.unit), GetUnitY(s.unit), 260) then rescue(s) end
        end
        local x, y = at("chapel")
        if drained and not bossDead then
            if not boss and kit.anyHero(x, y, 700) then
                local n = #game.party
                boss = kit.creature({ "nmrm", 2200 + 1300 * n, 36 + 4 * n }, x, y + 150)
                Music.boss(boss)
                SetUnitScale(boss, 2.4, 2.4, 2.4)
                BlzSetUnitName(boss, "The Ferryman")
                Hazard.add(boss, 0.25, 10, "The water heaves under your feet. Move!")
                Hazard.pools(boss, 12, "Black water wells up where you stand. Get out of it and stay out!")
                boss = { unit = boss, called = false, again = false }
                game.say("|cffff8040Something hauls itself out of the chapel pool. The Ferryman wants his fare.|r")
            elseif boss and not kit.alive(boss.unit) then
                boss, bossDead = nil, true
                Chapter.reward(300)
                game.say("|cffffcc00The Ferryman sinks. Right-click the chapel brazier while someone carries the Spirit Flame.|r")
            elseif boss and not boss.called and GetWidgetLife(boss.unit) < BlzGetUnitMaxHP(boss.unit) / 2 then
                boss.called = true
                mob(x, y - 200, #game.party + 1, 0)
                game.say("The Ferryman calls his passengers up.")
            elseif boss and boss.called and not boss.again and GetWidgetLife(boss.unit) < BlzGetUnitMaxHP(boss.unit) / 4 then
                boss.again = true
                mob(x, y - 200, #game.party, 2)
                game.say("The deep ones answer the Ferryman.")
            end
        end
    end

    -- after a wipe the Ferryman goes back under
    function Drowned.reset()
        boss = nil
    end

    local function skip()
        if not drained then
            for _, w in ipairs(winches) do
                if not w.turned then turn(w) return end
            end
        elseif not bossDead then
            if boss then KillUnit(boss.unit) else bossDead = true end
        elseif not beaconLit then light() end
    end

    function Drowned.start(context, helpers)
        game, kit = context, helpers
        local function folk(id, x, y, name)
            local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(id), x, y, 270)
            SetUnitInvulnerable(u, true)
            BlzSetUnitName(u, name)
            return u
        end

        local lx, ly = at("landing")
        game.flare(lx, ly, 750)                 -- the landing keeps its own lamps lit
        Inn.add(lx - 448, ly + 320, "The Ferry Rest")
        folk("hhou", lx + 448, ly + 320, "Boathouse")
        folk("hhou", lx + 192, ly - 512, "Net Shed")
        folk("nvlw", lx + 120, ly + 180, "Hesta")
        folk("nvl2", lx - 150, ly - 150, "Brother Aldo")
        for _, spot in ipairs({ { -320, 80 }, { 320, 40 }, { 0, -420 } }) do
            game.standingTorch(lx + spot[1], ly + spot[2])
        end
        game.label(lx, ly + 460, "Ferry Landing")
        game.label(-1100, -5300, "To Ferry Landing")

        local dx, dy = at("drowned")
        for _, spot in ipairs({ { -576, 576 }, { 0, 576 }, { 576, 576 }, { -576, -576 }, { 576, -576 } }) do
            local u = folk("hhou", dx + spot[1], dy + spot[2], "Drowned House")
            SetUnitVertexColor(u, 110, 140, 160, 255)
        end
        game.label(dx, dy + 700, "The Drowned Village")

        for i, name in ipairs({ "winchNorth", "winchSouth" }) do
            local x, y = at(name)
            local w = { turned = false, lever = Interact.lever(x, y), tag = game.label(x, y + 130, "Winch lever") }
            w.thing = Interact.add(x, y, function() turn(w) end)
            winches[i] = w
            kit.encounter(x, y, 650, function(n) return mob(x, y - 150, n + 1, i) end)
        end
        for _, s in ipairs({ { "Wenna", "nvlw", -700, 720 }, { "Old Perrin", "nvil", 720, -640 },
            { "Little Sef", "nvk2", -820, -620 } }) do
            local u = folk(s[2], dx + s[3], dy + s[4], s[1])
            survivors[#survivors + 1] = { unit = u, name = s[1], found = false,
                tag = game.label(dx + s[3], dy + s[4] + 100, "Help!") }
        end
        kit.encounter(dx, dy, 800, function(n) return mob(dx, dy, n + 2, 1) end)
        kit.encounter(-9300, -4700, 420, function(n) return mob(-9400, -4700, n + 1, 0) end)

        local bx, by = at("bell")
        bellTag = game.label(bx, by + 120, "Something under the water")
        local rope
        rope = Interact.add(bx, by, function()
            rope.off = true
            raiseBell()
        end)
        local cx, cy = at("chapel")
        folk("halt", cx - 420, cy + 350, "Drowned Chapel")
        Interact.add(cx, cy + 450, function(h)
            if beaconLit then return end
            if not bossDead then game.say("The chapel brazier will not take a flame while the Ferryman lives.")
            elseif not game.carried() then game.say("The brazier needs the Spirit Flame.")
            else light() end
        end).click = 420
        beaconTag = game.label(cx, cy + 580, "Dead beacon")
        game.label(-12800, -2850, "The flood gate")

        local t = CreateTrigger()
        for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(t, p, "-drown", true) end
        TriggerAddAction(t, skip)
    end
end
