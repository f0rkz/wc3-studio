-- The first expedition: hero pick, the fights along the way, the two plates, the Snuffer and the
-- first beacon. The map script passes in what it may touch as "game".
Quest = {}
do
    local HEROES = {
        { name = "Protector", role = "Holds the front" },
        { name = "Paladin", role = "Keeps others standing" },
        { name = "Mage", role = "Damage and control" },
        { name = "Scout", role = "Traps and marks" },
    }
    -- creature type, health and damage
    local GHOST = { "ngh1", 380, 14 }
    local WRAITH = { "ngh2", 850, 26 }

    local game
    local windows, taken = {}, {}
    local encounters = {}
    local hallFight
    local plates, braziers = {}, {}
    local solved, boss, bossDead, snuff, clock, won = false, nil, false, 0, 0, false
    local told = {}

    local function at(name)
        local p = game.places[name]
        return p[1], p[2]
    end

    local function anyHero(x, y, r)
        for _, h in ipairs(game.party) do
            if not h.dead and game.near(GetUnitX(h.unit), GetUnitY(h.unit), x, y, r) then return h end
        end
        return nil
    end

    local function once(key, text)
        if told[key] then return end
        told[key] = true
        game.say(text)
    end

    local function alive(u)
        return u ~= nil and GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405
    end

    local function creature(kind, x, y, health, damage, base)
        local u = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC(kind[1]), x, y, 270)
        Scale.foe(u, kind[1], health or kind[2], damage or kind[3], health ~= nil and health >= 1400, base)
        UnitAddSleep(u, false)
        game.addFoe(u)
        return u
    end

    -- ---- story scenes
    local ELDER = "nvl2"
    local opened = false

    local function heroTypes()
        local h = game.party[1]
        local u = h.unit
        return u, string.sub("HmkgHpalHjaiHvwd", h.slot * 4 - 3, h.slot * 4)
    end

    local function opening()
        local x, y = at("camp")
        Cinema.play({
            { x = x, y = y + 100, portrait = ELDER, speaker = "Old Tamsin", seconds = 7, distance = 1500,
              text = "Emberwatch. The last village in the Hollowmere valley that still holds the fog back." },
            { x = x + 230, y = y - 20, portrait = ELDER, speaker = "Old Tamsin", seconds = 7,
              text = "Three nights ago the north beacon went dark. Nobody who went to look has come home." },
            { x = x, y = y - 100, portrait = ELDER, speaker = "Old Tamsin", seconds = 7,
              text = "This is the last Spirit Flame. One of you carries it. Stray from its light and the fog will have you." },
            { x = x, y = y + 100, portrait = ELDER, speaker = "Old Tamsin", seconds = 7,
              text = "And Bram the woodsman went east to the old mill. If he lives, bring him home." },
            { x = x, y = y + 700, portrait = ELDER, speaker = "Old Tamsin", seconds = 6, distance = 1900,
              text = "Follow the road north. Light the beacon. And come back to us." },
        })
        Music.scene("theme")
    end

    local function ending()
        local x, y = at("beacon")
        local u, portrait = heroTypes()
        local watching = Chapter.choice() == "watch"
        local shots = {
            { x = x, y = y, portrait = portrait, speaker = Names.of(u), seconds = 6, distance = 1900,
              text = "It's lit. Look, the fog is drawing back down the whole valley." },
            { x = x, y = y, portrait = portrait, speaker = Names.of(u), seconds = 7, distance = 900,
              text = "Wait. Far under the valley. Something just turned over in its sleep." },
            { x = x, y = y + 600, portrait = ELDER, speaker = "Old Tamsin", seconds = 7, distance = 1700,
              text = watching and "How bright it is. Come home, children. You must be so very tired."
                  or "You hear it now. I told you. Come home, and help me decide what we do." },
        }
        -- what was found on the road, and how the vote went, change the last word
        if watching then
            shots[#shots + 1] = { x = x, y = y, portrait = portrait, speaker = Names.of(u), seconds = 8, distance = 900,
                text = Lore.knowsKnife() and "We have your knife, Tamsin, and you don't know it yet. Smile. Walk home."
                    or "Tamsin is smiling. Say nothing, and don't stop watching." }
        end
        Cinema.play(shots, function()
            Tasks.beacon()
            local minutes, seconds = math.floor(clock / 60), math.floor(math.fmod(clock, 60))
            game.say("|cffffcc00Expedition complete in " .. minutes .. " min " .. seconds .. " s. Clues found: "
                .. Lore.count() .. " of 6.|r")
            game.say("Thank you for playing. What was fun, what was annoying, and did the Spirit Flame matter?")
            Notice.letter("The road goes on", "The north road is lit, but the valley is not safe yet."
                .. "|n|nEach village keeps a waystone and traders who will sell you help. Your progress is saved on your own computer.")
            Save.now()
        end)
    end

    -- the opening plays once, when every player has chosen
    local function allChosen()
        for _, w in pairs(windows) do
            if not w.done then return false end
        end
        return true
    end

    -- ---- hero pick
    local function showPick()
        for _, w in pairs(windows) do
            local mine = GetLocalPlayer() == w.owner
            BlzFrameSetVisible(w.panel, mine and w.ready == true and not w.done)
            for slot = 1, 4 do BlzFrameSetEnable(w.pick[slot], not taken[slot]) end
        end
    end

    local function begin()
        opened = true
        if not Save.world() then opening() end
    end

    function Quest.saved(p, class, level)
        local w = windows[GetPlayerId(p)]
        local slot = ({ Hmkg = 1, Hpal = 2, Hjai = 3, Hvwd = 4 })[class]
        if w and GetLocalPlayer() == p then BlzFrameSetText(w.pick[slot], HEROES[slot].name .. " (lv " .. level .. ")") end
    end

    -- a player who left is no longer waited for
    function Quest.left(p)
        local w = windows[GetPlayerId(p)]
        if not w or w.done then return end
        w.done = true
        BlzFrameSetVisible(w.panel, false)
        if not opened and #game.party > 0 and allChosen() then begin() end
    end

    local function choose(p, slot)
        local w = windows[GetPlayerId(p)]
        if not w or w.done or taken[slot] then return end
        w.done, taken[slot] = true, true
        game.addHero(p, slot)
        game.say(HEROES[slot].name .. " joins the expedition.")
        showPick()
        if not opened and allChosen() then begin() end
    end

    local function makePick(p)
        local w = { owner = p, done = false, pick = {} }
        w.panel = Sheet.panel(0.36, 0.30)
        Sheet.text(w.panel, 0.035, 0.035, 0.29, "|cffffcc00Choose your hero|r")
        for slot = 1, 4 do
            local y = 0.065 + (slot - 1) * 0.052
            w.pick[slot] = Sheet.button(w.panel, 0.13, 0.038, HEROES[slot].name, function(who) choose(who, slot) end)
            BlzFrameSetPoint(w.pick[slot], FRAMEPOINT_TOPLEFT, w.panel, FRAMEPOINT_TOPLEFT, 0.03, -y)
            Sheet.text(w.panel, 0.175, y + 0.012, 0.17, HEROES[slot].role)
        end
        windows[GetPlayerId(p)] = w
    end

    -- -party hands the testing player every hero not yet taken
    function Quest.takeRest(p)
        local w = windows[GetPlayerId(p)]
        if w then w.done = true end
        for slot = 1, 4 do
            if not taken[slot] then
                taken[slot] = true
                game.addHero(p, slot)
            end
        end
        showPick()
        if not opened then
            opened = true
            Save.world()
        end
    end

    -- ---- fights: each starts when a hero comes near and stays won once cleared
    local function encounter(x, y, reach, build, won_)
        encounters[#encounters + 1] = { x = x, y = y, reach = reach, build = build, won = won_, units = nil }
    end

    local function group(x, y, ghosts, wraiths)
        local units = {}
        for i = 1, ghosts do
            units[#units + 1] = creature(GHOST, x + math.fmod(i, 3) * 120 - 120, y + math.floor((i - 1) / 3) * 120)
        end
        for i = 1, wraiths do units[#units + 1] = creature(WRAITH, x + i * 140 - 140, y + 200) end
        return units
    end

    local function tickEncounters()
        for _, e in ipairs(encounters) do
            if not e.done and not e.units and anyHero(e.x, e.y, e.reach) then
                e.units = e.build(#game.party)
            elseif not e.done and e.units then
                local left = 0
                for _, u in ipairs(e.units) do
                    if alive(u) then left = left + 1 end
                end
                if left == 0 then
                    e.done = true
                    Chapter.reward(100)
                    if e.won then e.won() end
                end
            end
        end
    end

    -- ---- the two plates
    local function openWay()
        if solved then return end
        solved = true
        game.openGate(1)
        -- the hall becomes where the fallen return, so its fight must not wait there for them
        if hallFight and not hallFight.done then
            hallFight.done = true
            for _, u in ipairs(hallFight.units or {}) do
                if alive(u) then RemoveUnit(u) end
            end
        end
        for _, plate in ipairs(plates) do SetTextTagText(plate.tag, "Locked down", 0.024) end
        local x, y = at("hall")
        game.flare(x, y, 500)
        game.standingTorch(x - 100, y)
        game.standingTorch(x + 100, y)
        game.setCheckpoint(x, y)
        for _, h in ipairs(game.party) do
            SetHeroLevel(h.unit, math.max(GetHeroLevel(h.unit) + 1, 6), true)
        end
        game.say("|cffffcc00The gate grinds open. Power returns to you: your greatest spells can be learned. (B)|r")
        Notice.letter("A note pinned inside the gate", "Something puts out lamps in the arena beyond. It will draw in your Spirit Flame's light."
            .. "|n|nTwo small beacons stand dark there. Carry the fight to them and right-click each one: their light cannot be taken."
            .. "|n|nWhen the thing is dead, right-click the beacon with the Spirit Flame carried.")
    end

    -- the hall levers hold only while their hero stays beside them
    local function tickPlates()
        if solved then return end
        local held = 0
        for _, plate in ipairs(plates) do
            if plate.holder and (plate.holder.dead
                or not game.near(GetUnitX(plate.holder.unit), GetUnitY(plate.holder.unit), plate.x, plate.y, 220)) then
                plate.holder = nil
                Interact.restore(plate.lever)
                game.unflare(plate.light)
                plate.light = nil
            end
            if plate.holder then held = held + 1 end
        end
        -- a lone hero cannot stand in two places, so visiting both is enough
        if held == 2 or (#game.party == 1 and plates[1].visited and plates[2].visited) then openWay() end
    end

    local function holdLever(plate, h)
        if solved or plate.holder then return end
        plate.holder, plate.visited = h, true
        Interact.pull(plate.lever)
        plate.light = game.flare(plate.x, plate.y, 220)
        once("plate", "The lever holds back the fog while you stay by it. Another like it lies across the clearing.")
    end

    -- ---- braziers in the arena
    local function lightBrazier(b)
        if b.lit then return end
        b.lit, b.thing.off = true, true
        game.flare(b.x, b.y, 420)
        Beacon.light(b.x, b.y, true, 1.2)     -- the size set for it in layout.json
        SetTextTagText(b.tag, "", 0.024)
        game.say("A small beacon catches. The fog shrinks from it.")
    end

    -- ---- the Snuffer
    local function tickBoss()
        local x, y = at("arena")
        if not boss and not bossDead and solved and anyHero(x, y, 800) then
            local n = #game.party
            boss = { unit = creature(WRAITH, x, y + 300, 1400 + 1100 * n, 30 + 4 * n), called = false }
            Music.boss(boss.unit)
            SetUnitScale(boss.unit, 2, 2, 2)
            BlzSetUnitName(boss.unit, "The Snuffer")
            snuff = 12
            game.say("|cffff8040Something vast turns toward your light. The Snuffer! Light the small beacons.|r")
        end
        if not boss then return end
        if not alive(boss.unit) then
            boss, bossDead = nil, true
            game.setLight(game.LIGHT)
            game.say("|cffffcc00The Snuffer comes apart into mist. The beacon waits: right-click it while someone carries the Spirit Flame.|r")
            return
        end
        snuff = snuff - game.tick
        if snuff <= 0 then
            if snuff > -game.tick then
                game.say("|cffff8040The Snuffer draws in the Spirit Flame's light! Close up, or get to a lit beacon.|r")
                game.setLight(230)
            end
            if snuff <= -7 then
                snuff = 16
                game.setLight(game.LIGHT)
            end
        end
        if not boss.called and GetWidgetLife(boss.unit) < BlzGetUnitMaxHP(boss.unit) / 2 then
            boss.called = true
            local bx, by = GetUnitX(boss.unit), GetUnitY(boss.unit)
            for i = 1, #game.party do creature(GHOST, bx + i * 100 - 250, by - 150) end
            game.say("The Snuffer calls more shapes out of the fog.")
        end
    end

    -- whether the nth road fight has been won (1 trail, 2 glade, 3 crossroads)
    function Quest.cleared(n)
        return encounters[n] ~= nil and encounters[n].done == true
    end

    function Quest.beaconReady()
        return bossDead
    end

    function Quest.victory()
        won = true
        ending()
    end

    -- for testing: skip the boss
    function Quest.win()
        if Chapter.win() then return end
        if boss then KillUnit(boss.unit) else bossDead = true end
    end

    -- after a wipe the unwon fights start over
    function Quest.reset()
        Plague.reset()
        for _, e in ipairs(encounters) do
            if not e.done then e.units = nil end
        end
        boss = nil
        game.setLight(game.LIGHT)
        Drowned.reset()
        Castle.reset()
        Region.reset()
        Dungeons.reset()
        Rift.reset()
        Chapter.reset(game.checkpoint())
    end

    function Quest.tick()
        if #game.party == 0 then return end
        if not won then clock = clock + game.tick end
        if anyHero(-300, -3600, 500) then
            once("trail", "The Spirit Flame holds the fog off. Stay near whoever carries it.")
        end
        tickEncounters()
        Lore.tick()
        Chapter.tick()
        Drowned.tick()
        Castle.tick()
        Region.tick()
        Dungeons.tick()
        Rift.tick()
        Tasks.tick()
        Inn.tick()
        Interact.tick()
        tickPlates()
        tickBoss()
    end

    function Quest.gateOpened()
        openWay()
    end

    -- ---- progress, for the save
    function Quest.pack()
        local list = {}
        local function add(more)
            for _, flag in ipairs(more) do list[#list + 1] = flag end
        end
        if solved then add({ "hall" }) end
        if won then add({ "road" }) end
        add(Chapter.pack())
        add(Drowned.pack())
        add(Castle.pack())
        add(Region.pack())
        add(Dungeons.pack())
        add(Tasks.pack())
        for _, place in ipairs(Travel.pack()) do add({ "way." .. place }) end
        return list
    end

    function Quest.restore(set)
        if set.hall or set.road then
            solved = true
            game.openGate(1)
            if hallFight then hallFight.done = true end
            for _, plate in ipairs(plates) do SetTextTagText(plate.tag, "Locked down", 0.024) end
            local x, y = at("hall")
            game.flare(x, y, 500)
            game.standingTorch(x - 100, y)
            game.standingTorch(x + 100, y)
        end
        if set.road then
            won, bossDead = true, true
            game.relight()
        end
        Chapter.restore(set)
        Drowned.restore(set)
        Castle.restore(set)
        Region.restore(set)
        Dungeons.restore(set)
        Tasks.restore(set)
        Travel.restore(set)
    end

    function Quest.start(context)
        game = context
        Lore.start(context)
        Interact.start(context)
        local tx, ty = at("camp")
        local elder = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(ELDER), tx + 260, ty, 200)
        SetUnitInvulnerable(elder, true)
        BlzSetUnitName(elder, "Old Tamsin")
        for _, p in ipairs(game.players) do makePick(p) end
        showPick()
        -- the tour and title card come first; a moment's wait so that everything has been set up
        TimerStart(CreateTimer(), 0.1, false, function()
            DestroyTimer(GetExpiredTimer())
            Intro.start(game, function(p)
                windows[GetPlayerId(p)].ready = true
                showPick()
            end)
        end)
        Tasks.start(context)
        Inn.start(context)
        Plague.start(context)          -- after the inns: the town has one
        Gear.start(context)
        Travel.start(context)
        Save.start(context)
        Names.start(context)
        Chapter.start(context, { creature = creature, group = group, encounter = encounter,
            anyHero = anyHero, alive = alive, once = once })
        local helpers = { creature = creature, encounter = encounter, anyHero = anyHero, alive = alive }
        Drowned.start(context, helpers)
        Castle.start(context, helpers)
        Region.start(context, helpers)
        Dungeons.start(context, helpers)
        Rift.start(context, helpers)
        Return.start(context)

        encounter(-700, -3200, 420, function(n) return group(-900, -3050, n, 0) end)
        local gx, gy = at("glade")
        encounter(gx, gy, 700, function(n) return group(gx, gy + 150, n + 2, 0) end)
        local cx, cy = at("crossroads")
        encounter(cx, cy, 600, function(n) return group(cx, cy + 100, n, 1) end)
        local kx, ky = at("cache")
        encounter(kx, ky, 800, function(n) return group(kx - 150, ky, n, n > 2 and 2 or 1) end, function()
            local finder = anyHero(kx, ky, 1500) or game.party[1]
            game.say("|cffffcc00Among the roots lies the last keeper's plate.|r")
            Gear.reward(finder, "prvt")
        end)
        local hx, hy = at("hall")
        encounter(hx, hy, 600, function(n) return group(hx, hy + 250, n + 1, 1) end)
        hallFight = encounters[#encounters]

        for _, name in ipairs({ "westPlate", "eastPlate" }) do
            local x, y = at(name)
            local plate = { x = x, y = y, lever = Interact.lever(x, y), tag = game.label(x, y + 130, "An old lever") }
            Interact.add(x, y, function(h) holdLever(plate, h) end)
            plates[#plates + 1] = plate
        end
        local ax, ay = at("arena")
        for _, spot in ipairs({ { ax - 450, ay - 150 }, { ax + 450, ay + 50 } }) do
            local b = { x = spot[1], y = spot[2], tag = game.label(spot[1], spot[2] + 100, "Dark beacon: right-click") }
            b.thing = Interact.add(b.x, b.y, function() lightBrazier(b) end)
            braziers[#braziers + 1] = b
        end
    end
end
