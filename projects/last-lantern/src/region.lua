-- The rest of the Hollowmere: Cairn Cross and the Barrow Downs, Witherwood, Greyfold and the Keeper's
-- Tower. Chat: -beacons lights the three outer beacons, for testing the tower.
Region = {}
do
    local GATE_TOWER = 5                        -- order of the gates in layout.json
    local BONES, HUSK = { "uske", 520, 22 }, { "ngh1", 560, 22 }
    local SHADE, HULK = { "ngh2", 950, 30 }, { "uabo", 1300, 34 }

    local game, kit
    local lit = {}                             -- downs, wood
    local crypts, opened = {}, 0
    local prints, followed = {}, 0
    local digger, camp = false, false
    local bosses = {}
    local towerOpen, ending = false, nil

    local function at(name)
        local p = game.places[name]
        return p[1], p[2]
    end

    function Region.crypts() return opened end
    function Region.prints() return followed end
    function Region.digger() return digger end
    function Region.camp() return camp end
    function Region.felled(key) return bosses[key] and bosses[key].dead end
    function Region.lit(key) return lit[key] == true end
    function Region.towerOpen() return towerOpen end
    function Region.ending() return ending end

    local function mob(x, y, kind, n, extra, extras)
        local units = {}
        for i = 1, n do
            units[#units + 1] = kit.creature(kind, x + math.fmod(i, 3) * 140 - 140, y + math.floor((i - 1) / 3) * 140)
        end
        for i = 1, extras or 0 do units[#units + 1] = kit.creature(extra, x + i * 160 - 240, y - 200) end
        return units
    end

    -- a boss waits until its test passes and a hero comes near; at half health it calls for help
    local function boss(key, name, id, scale, health, damage, place, ready, help, words)
        bosses[key] = { name = name, id = id, scale = scale, health = health, damage = damage,
            place = place, ready = ready, help = help, words = words, dead = false }
    end

    local function tickBosses()
        for _, b in pairs(bosses) do
            if not b.dead then
                local x, y = at(b.place)
                if not b.unit and b.ready() and kit.anyHero(x, y, 900) then
                    local n = #game.party
                    b.unit = kit.creature({ b.id, b.health + math.floor(b.health * 0.6) * n, b.damage + 4 * n }, x, y + 250)
                    Music.boss(b.unit, b.id == "ninf" and "sleeper" or "boss")
                    SetUnitScale(b.unit, b.scale, b.scale, b.scale)
                    BlzSetUnitName(b.unit, b.name)
                    b.called = false
                    Hazard.add(b.unit, 0.25, 13, "The ground splits under your feet. Move!")
                    game.say("|cffff8040" .. b.words .. "|r")
                elseif b.unit and not kit.alive(b.unit) then
                    b.unit, b.dead = nil, true
                    Chapter.reward(300)
                    game.say("|cffffcc00" .. b.name .. " is no more.|r")
                elseif b.unit and not b.called and GetWidgetLife(b.unit) < BlzGetUnitMaxHP(b.unit) / 2 then
                    b.called = true
                    mob(x, y - 150, b.help, #game.party + 2)
                    game.say(b.name .. " calls for help.")
                end
            end
        end
    end

    local function lightBeacon(x, y)
        Beacon.light(x, y, true)
        game.flare(x, y, 1500)
        game.standingTorch(x - 120, y)
        game.standingTorch(x + 120, y)
        game.setCheckpoint(x, y - 300)
        Chapter.reward(200)
    end

    local function checkTower()
        if towerOpen or not (Drowned.lit() and lit.downs and lit.wood) then return end
        towerOpen = true
        game.openGate(GATE_TOWER)
        game.say("|cffffcc00Three beacons burn. Beyond Greyfold, the Tower gate swings open.|r")
    end

    local beacons = {}
    local CAVE = "Doodads\\Dungeon\\Terrain\\CaveGate\\CaveGate.mdl"

    local function beacon(key, x, y, ready, line)
        local b = { x = x, y = y, ready = ready, tag = game.label(x, y + 130, "Dead beacon") }
        beacons[key] = b
        b.thing = Interact.add(x, y, function()
            if not ready() then game.say("The brazier will not take a flame yet.")
            elseif not game.carried() then game.say("The brazier needs the Spirit Flame.")
            else
                lit[key], b.thing.off = true, true
                Fog.clear(key)
                SetTextTagText(b.tag, "Lit beacon", 0.024)
                lightBeacon(x, y)
                game.say("|cffc8a2ff" .. line .. "|r")
            end
        end)
        b.thing.click = 420
    end

    local function finale(choice)
        if ending or not bosses.sleeper.dead then return end
        ending = choice
        Fog.clear()
        local x, y = at("tower")
        local last = choice == "light" and "Every lamp in the Hollowmere takes the flame at once. There will be no more night here."
            or "The lever falls. The dark is shut under the stone, and someone will have to watch it forever."
        if choice == "light" then
            lightBeacon(x, y + 1000)
            game.flare(x, y, 30000)
        end
        Cinema.play({
            { x = x, y = y, portrait = "nvl2", speaker = "Warden Isolde", seconds = 8, distance = 1900, text = last },
            { x = x, y = y - 600, portrait = "nvl2", speaker = "Warden Isolde", seconds = 7, distance = 1300,
              text = "Go home. Emberwatch is waiting, and the road is safe to walk." },
        })
        Music.hold("dawn", 120)
        Music.scene("dawn")
    end

    local function folk(id, x, y, name)
        local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(id), x, y, 270)
        SetUnitInvulnerable(u, true)
        BlzSetUnitName(u, name)
        return u
    end

    local function town(place, name, inn, buildings)
        local x, y = at(place)
        game.flare(x, y, 800)
        Inn.add(x - 512, y + 256, inn)
        for _, b in ipairs(buildings) do folk(b[1], x + b[2], y + b[3], b[4]) end
        for _, spot in ipairs({ { -300, 40 }, { 300, 60 }, { 0, -420 } }) do
            game.standingTorch(x + spot[1], y + spot[2])
        end
        game.label(x, y + 520, name)
    end

    function Region.tick()
        local x, y = at("cryptEast")
        if not digger and kit.anyHero(x + 150, y - 150, 220) then
            digger = true
            game.say("Behind the broken slab: a digger, alive and very glad of your light.")
        end
        x, y = at("hunter")
        if not camp and kit.anyHero(x - 150, y, 260) then
            camp = true
            game.say("The hunter's camp. The fire is long cold, and small bare prints circle it.")
        end
        tickBosses()
        checkTower()
        for _, key in ipairs({ "downs", "wood" }) do
            local b = beacons[key]
            if not lit[key] and not b.pinged and b.ready() then
                b.pinged = true
                PingMinimap(b.x, b.y, 8)
                game.say("|cffffcc00A cold brazier waits for your flame. It is marked on the minimap.|r")
            end
        end
    end

    function Region.pack()
        local list = {}
        for i, c in ipairs(crypts) do
            if c.thing.off then list[#list + 1] = "crypt" .. i end
        end
        for key, b in pairs(bosses) do
            if b.dead then list[#list + 1] = "boss_" .. key end
        end
        if lit.downs then list[#list + 1] = "downs" end
        if lit.wood then list[#list + 1] = "wood" end
        if ending then list[#list + 1] = "end_" .. ending end
        table.sort(list)      -- the same order on every machine
        return list
    end

    function Region.restore(set)
        for i, c in ipairs(crypts) do
            if set["crypt" .. i] and not c.thing.off then
                c.thing.off, opened = true, opened + 1
                SetTextTagText(c.tag, "Opened", 0.024)
            end
        end
        for _, key in ipairs({ "downs", "wood", "sleeper" }) do
            if set["boss_" .. key] then bosses[key].dead = true end
        end
        if set.wood or set.boss_wood then followed = 3 end
        for _, key in ipairs({ "downs", "wood" }) do
            if set[key] then
                local b = beacons[key]
                lit[key], b.thing.off, bosses[key].dead = true, true, true
                Fog.clear(key)
                SetTextTagText(b.tag, "Lit beacon", 0.024)
                Beacon.light(b.x, b.y)
                game.flare(b.x, b.y, 1500)
                game.standingTorch(b.x - 120, b.y)
                game.standingTorch(b.x + 120, b.y)
            end
        end
        checkTower()
        if set.end_light or set.end_seal then
            ending = set.end_light and "light" or "seal"
            bosses.sleeper.dead = true
            Fog.clear()
        end
    end

    function Region.reset()
        for _, b in pairs(bosses) do b.unit = nil end
    end

    function Region.start(context, helpers)
        game, kit = context, helpers

        -- ---- Cairn Cross and the Barrow Downs
        town("cairncross", "Cairn Cross", "The Cairn Arms",
            { { "hhou", 448, -256, "Cottage" }, { "hhou", 448, -640, "Cottage" }, { "hbla", 0, -640, "Mason's Yard" } })
        local x, y = at("cairncross")
        folk("nvlw", x + 100, y + 180, "Maren")
        folk("nvil", x - 160, y - 140, "Tobin")
        for i, name in ipairs({ "cryptNorth", "cryptEast", "cryptSouth" }) do
            local cx, cy = at(name)
            local mouth = AddSpecialEffect(CAVE, cx, cy + 100)
            BlzSetSpecialEffectScale(mouth, 0.6)
            BlzSetSpecialEffectYaw(mouth, 4.712)
            local c = { tag = game.label(cx, cy + 230, "Sealed crypt") }
            c.thing = Interact.add(cx, cy + 100, function()
                c.thing.off, opened = true, opened + 1
                SetTextTagText(c.tag, "Opened", 0.024)
                game.say("The crypt grinds open. " .. opened .. " of 3.")
                mob(cx, cy - 100, BONES, #game.party + 3, HULK, i == 3 and 1 or 0)
            end)
            c.number, crypts[i] = i, c
        end
        boss("downs", "The Unburied", "uabo", 2.0, 2600, 38, "downs", function() return opened == 3 end, BONES,
            "The Unburied drags itself upright among the mounds.")
        beacon("downs", 16300, 200, function() return Region.felled("downs") end,
            "Far off, a second lamp answers. The dead lie down and stay there.")
        kit.encounter(4200, -6600, 500, function(n) return mob(4200, -6500, BONES, n + 2) end)
        kit.encounter(12500, -1200, 600, function(n) return mob(12500, -1100, BONES, n + 2, SHADE, 1) end)
        kit.encounter(15500, 200, 600, function(n) return mob(15500, 100, BONES, n + 3, SHADE, 1) end)
        game.label(1300, -6100, "To Cairn Cross")

        -- ---- Witherwood
        folk("nvlw", -7640, -4160, "Ilsa")
        local spots = { { -10800, 2600 }, { -12800, 5200 }, { -14100, 6900 } }
        for i, s in ipairs(spots) do
            local p = { tag = game.label(s[1], s[2] + 120, "A small bare footprint") }
            p.thing = Interact.add(s[1], s[2], function()
                if followed ~= i - 1 then game.say("These prints make no sense yet. Find where they begin.") return end
                followed, p.thing.off = i, true
                SetTextTagText(p.tag, "", 0.024)
                game.say(i < 3 and "The prints lead deeper into the wood." or "The prints stop. Something is giggling.")
                mob(s[1], s[2] + 250, HUSK, #game.party + 2, SHADE, i - 1)
            end)
            prints[i] = p
        end
        boss("wood", "The Hollow Child", "uban", 1.6, 2400, 36, "witherwood", function() return followed == 3 end,
            HUSK, "The Hollow Child is wearing your Spirit Flame's colour.")
        beacon("wood", -14500, 8600, function() return Region.felled("wood") end,
            "The wood lamp catches, and the trees lean away from it.")
        kit.encounter(-9000, -600, 600, function(n) return mob(-9000, -500, HUSK, n + 2) end)
        kit.encounter(-16200, 5400, 500, function(n) return mob(-16200, 5500, HUSK, n + 1, SHADE, 1) end)

        -- ---- Greyfold and the Keeper's Tower
        town("greyfold", "Greyfold", "The Last Hearth",
            { { "hhou", 448, 320, "Cottage" }, { "hhou", 0, -512, "Cottage" }, { "halt", -448, -320, "Shrine" } })
        x, y = at("greyfold")
        folk("nvlw", x + 120, y + 170, "Warden Isolde")
        game.label(512, 14800, "The Tower gate")
        kit.encounter(9200, 3800, 600, function(n) return mob(9200, 3900, BONES, n + 2, SHADE, 1) end)
        kit.encounter(512, 16600, 600, function(n) return mob(512, 16700, HUSK, n + 3, SHADE, 2) end)
        boss("sleeper", "The Sleeper", "ninf", 2.2, 4200, 48, "tower", function() return towerOpen end, SHADE,
            "The floor of the valley opens its eye. The Sleeper is awake.")
        local tx, ty = at("tower")
        local lamp
        lamp = Interact.add(tx, ty + 1000, function()
            if not bosses.sleeper.dead then game.say("The great lamp will not light while the Sleeper stirs.")
            elseif not game.carried() then game.say("The great lamp needs the Spirit Flame.")
            else finale("light") end
        end)
        local seal = Interact.lever(tx + 450, ty + 700)
        Interact.add(tx + 450, ty + 700, function()
            if not bosses.sleeper.dead then game.say("The seal will not move while the Sleeper stirs.")
            elseif not ending then
                Interact.pull(seal)
                finale("seal")
            end
        end)
        game.label(tx, ty + 1150, "Light everything")
        game.label(tx + 450, ty + 830, "Seal the dark")

        local chat = CreateTrigger()
        for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(chat, p, "-beacons", true) end
        TriggerAddAction(chat, function()
            lit.downs, lit.wood = true, true
            if not towerOpen then
                towerOpen = true
                game.openGate(GATE_TOWER)
                game.say("Testing: the Tower gate is open.")
            end
        end)
    end
end
