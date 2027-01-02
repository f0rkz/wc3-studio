-- The Rift: a run of sealed rooms bought a token at a time, far from the region on the grid. Each room's
-- pack wakes when the one before is dead, and one of several masters waits at the end. A wipe or an empty
-- rift closes it. Chat: -rift opens one straight away, for testing.
Rift = {}
do
    local COST, GATHER = 1000, 700
    local GOLD, EXPERIENCE = 2500, 900
    local GATE = "Buildings\\Demon\\DemonGate\\DemonGate.mdl"
    local FLASH = "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdl"
    local AREA = { 22784, 12288, 29184, 24576 }         -- the dungeon rect in layout.json
    local ROOMS = { "riftA", "riftB", "riftC", "riftD", "riftE" }

    -- health and damage go by weight, so that no theme is the easy one
    local WEIGHTS = { grunt = { health = 650, damage = 32 }, brute = { health = 1200, damage = 42 },
        champion = { health = 1300, damage = 46 } }
    -- every opening is one faction, with a master of its own
    local THEMES = {
        { name = "the Scourge",
            grunt = { "ugho", "uske", "nska", "nzom", "ucry", "unec" },
            brute = { "uabo", "nskg" }, champion = { "uabo", "nskg", "nrvd" },
            boss = { id = "Uear", name = "Arthas, the Fallen Prince", health = 4000, damage = 52, scale = 1.7, slam = 0.3,
                words = "'You are late,' says the prince. 'They are already mine.'" } },
        { name = "the Burning Legion",
            grunt = { "nfel", "npfl", "ndqn", "nerw", "ners", "nvdl" },
            brute = { "nfgu", "nvdg" }, champion = { "nbal", "ninf", "nfgu" },
            boss = { id = "Uwar", name = "Archimonde", health = 4000, damage = 52, scale = 1.2, slam = 0.34, pools = true,
                words = "The sky that is not there turns green. Archimonde looks down." } },
        { name = "the Sunken Court of the naga",
            grunt = { "nmyr", "nnsw", "nmpe", "nnmg", "nmsc" },
            brute = { "nnrg", "nsel" }, champion = { "nnrg", "nsel", "nsnp" },
            boss = { id = "Hvsh", name = "Lady Vashj", health = 4000, damage = 52, scale = 1.7, slam = 0.26, pools = true,
                words = "'Intruders,' says Vashj. 'The deep will have you.'" } },
        { name = "the Nerubian Deeps",
            grunt = { "nnwa", "nnwl", "nnwr", "nspr", "nspd", "ucry" },
            brute = { "nnws", "nsgt" }, champion = { "nnws", "nnwq", "nsgt" },
            boss = { id = "Uanb", name = "Anub'arak", health = 4000, damage = 52, scale = 1.7, slam = 0.34,
                words = "Something vast unfolds its legs. Anub'arak was waiting." } },
        { name = "the Blood Horde",
            grunt = { "nchg", "nchw", "ogru", "otbk" },
            brute = { "nogl", "ogru" }, champion = { "nogl", "nsoc" },
            boss = { id = "Opgh", name = "Grom, the Blood-Cursed", health = 4000, damage = 52, scale = 1.7, slam = 0.3,
                words = "Grom lifts his axe, and his eyes are burning." } },
        { name = "the Frozen Waste",
            grunt = { "nitr", "nits", "nitt", "nith", "nrvi" },
            brute = { "nwnr", "nrvs" }, champion = { "nwna", "nrvs", "nitw" },
            boss = { id = "Uktl", name = "Kel'Thuzad", health = 4000, damage = 52, scale = 1.7, slam = 0.26, pools = true,
                words = "'Cold,' says the lich. 'You will grow used to it.'" } },
        { name = "the Furnace",
            grunt = { "nrvf", "nbdw", "ngrk", "ngst", "nwzr" },
            brute = { "nggr", "nwrg" }, champion = { "nggr", "nrvf", "nwrg" },
            boss = { id = "Nfir", name = "The Firelord", health = 4000, damage = 52, scale = 1.8, slam = 0.3, pools = true,
                words = "The floor melts into a face. The Firelord rises out of it." } },
        { name = "the Betrayed Glade",
            grunt = { "nsty", "nsts", "nstl", "nsth", "nsat" },
            brute = { "nfra", "nsth" }, champion = { "nfra", "nwen" },
            boss = { id = "Eevi", name = "Illidan the Betrayer", health = 4000, damage = 52, scale = 1.7, slam = 0.28,
                words = "'You are not prepared to be here,' says the Betrayer." } },
        { name = "the Dreadlord's Parlour",
            grunt = { "nzom", "ngh1", "ngh2", "uban", "nrvd" },
            brute = { "uabo", "nfgb" }, champion = { "nfgb", "nrvd", "nfgl" },
            boss = { id = "Uvar", name = "Varimathras", health = 4000, damage = 52, scale = 1.7, slam = 0.28, pools = true,
                words = "'Do sit down,' says Varimathras. 'Nobody leaves hungry. Nobody leaves.'" } },
        { name = "the Wild Hunt",
            grunt = { "nwlg", "nqb1", "nqb2", "nrzt", "nqbh" },
            brute = { "nowk", "nqb4" }, champion = { "nowk", "nqb4", "ncnk" },
            boss = { id = "Orex", name = "Rexxar", health = 4000, damage = 52, scale = 1.7, slam = 0.3,
                words = "Rexxar whistles, and the whole wood answers." } },
        { name = "the Outlaw Hold",
            grunt = { "nban", "nrog", "nass", "nenf", "ngna" },
            brute = { "nbld", "ngnb" }, champion = { "nbld", "nenf", "ngnv" },
            boss = { id = "Hlgr", name = "Lord Garithos", health = 4000, damage = 52, scale = 1.7, slam = 0.3,
                words = "'Filth in my hall,' says Garithos. 'Kill them.'" } },
        { name = "the Drowned Shoals",
            grunt = { "nmrl", "nmrr", "nmfs", "nlpd", "nlsn", "nlpr" },
            brute = { "nmrm", "nlkl" }, champion = { "nmrm", "nlkl", "nsnp" },
            boss = { id = "Nngs", name = "The Sea Witch", health = 4000, damage = 52, scale = 1.7, slam = 0.26, pools = true,
                words = "The water stands up, and there is a woman in it." } },
    }

    local game, kit
    local token = false
    local run                    -- nil while no rift is open
    local way                    -- the way out that opens when the master falls

    local function at(name)
        local p = game.places[name]
        return p[1], p[2]
    end

    local function inside(x, y)
        return x >= AREA[1] and x <= AREA[3] and y >= AREA[2] and y <= AREA[4]
    end

    -- leaving: only those still in the rift are waited for, not anyone who has gone home
    local function gathered(x, y, leaving)
        for _, h in ipairs(game.party) do
            local hx, hy = GetUnitX(h.unit), GetUnitY(h.unit)
            if not h.dead and (not leaving or inside(hx, hy)) and not game.near(hx, hy, x, y, GATHER) then
                return false
            end
        end
        return true
    end

    local function take(x, y, takes)
        DestroyEffect(AddSpecialEffect(FLASH, x, y))
        game.moveParty(x, y, takes)
        DestroyEffect(AddSpecialEffect(FLASH, x, y))
    end

    local function home()
        local x, y = at("camp")
        take(x, y - 200, inside)
    end

    local function enter()
        local x, y = at("camp")
        game.setCheckpoint(x, y)        -- a wipe wakes the party at Emberwatch
        -- no fog down there, so nobody need give up an offhand to the flame: it is left by the entrance
        for _, h in ipairs(game.party) do
            if h.lantern then game.setDown(h) end
        end
        x, y = at("riftIn")
        take(x, y)
    end

    local function close(words)
        if not run then return end
        for _, u in ipairs(run.units) do RemoveUnit(u) end
        run, way.off = nil, true
        RiftDress.off()
        -- never left behind in a closed rift
        local x, y = at("camp")
        local sx, sy = at("altar_rift")
        Gear.gather(AREA[1], AREA[2], AREA[3], AREA[4], sx, sy - 250)
        game.recall(x, y + 100)
        if words then game.say(words) end
    end

    local deck, last = {}, nil    -- themes not yet seen this time round

    -- no theme, and so no master, comes back until all have had their turn
    local function deal()
        if #deck == 0 then
            for i = 1, #THEMES do
                if i ~= last then deck[#deck + 1] = i end
            end
        end
        last = table.remove(deck, GetRandomInt(1, #deck))
        return THEMES[last]
    end

    local function draw(theme, weight)
        local pool = theme[weight]
        return { id = pool[GetRandomInt(1, #pool)], weight = weight }
    end

    -- who stands in each room, rolled as the rift is opened
    local function muster(theme)
        local rooms = {}
        for i = 1, #ROOMS do
            local room = {}
            for k = 1, 3 + #game.party + math.floor(i / 2) do
                room[k] = draw(theme, math.fmod(k, 3) == 0 and "brute" or "grunt")
            end
            room.champion = draw(theme, "champion")
            rooms[i] = room
        end
        return rooms
    end

    local function open()
        close()
        local theme = deal()
        run = { room = 1, units = {}, pack = nil, boss = nil, theme = theme, master = theme.boss,
            done = false, calls = 0, rooms = muster(theme) }
        RiftDress.on(game.places, theme.name)
        enter()
        game.say("|cffff4040The rift takes you to " .. theme.name .. ". Fall here and it closes.|r")
    end

    -- the kind goes in as a table, so that a tough one of the rank and file is not treated as a boss
    local function spawn(mob, x, y, health, damage)
        local pool = WEIGHTS[mob.weight]
        local u = kit.creature({ mob.id, math.floor(pool.health * health), math.floor(pool.damage * damage) }, x, y)
        run.units[#run.units + 1] = u
        return u
    end

    -- deeper rooms are harder, and every hero brings more to fight
    local function wake(i)
        local x, y = at(ROOMS[i])
        local hard = 1.2 + 0.15 * (i - 1)
        local pack = {}
        for k, mob in ipairs(run.rooms[i]) do
            pack[#pack + 1] = spawn(mob, x - 360 + 180 * math.fmod(k, 5), y - 180 + 180 * math.floor((k - 1) / 5),
                hard, 1.2)
        end
        local champion = spawn(run.rooms[i].champion, x, y + 320, hard * 2.5, 1.5)
        SetUnitScale(champion, 1.5, 1.5, 1.5)
        BlzSetUnitName(champion, "Rift Champion")
        if i >= 3 then Hazard.add(champion, 0.22, 12, "The champion brings its weight down. Move!") end
        pack[#pack + 1] = champion
        run.pack = pack
    end

    local function reward()
        run.done, way.off = true, false
        Chapter.reward(EXPERIENCE)
        for _, p in ipairs(game.players) do
            SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + GOLD)
        end
        for _, h in ipairs(game.party) do
            Gear.give(h, Gear.roll(h, 4))
            Gear.give(h, Gear.roll(h, 3))
        end
        game.say("|cffffcc00" .. run.master.name .. " is destroyed. The rift pays out: " .. GOLD
            .. " gold each, and two pieces for every hero. A way home has opened.|r")
    end

    local function tickBoss()
        local b = run.master
        local x, y = at("riftThrone")
        if not run.boss then
            if not kit.anyHero(x, y, 900) then return end
            local n = #game.party
            run.boss = kit.creature({ b.id, b.health, b.damage }, x, y + 250,
                b.health + 1800 * n, b.damage + 6 * n, 8)
            run.units[#run.units + 1] = run.boss
            Music.boss(run.boss)
            SetUnitScale(run.boss, b.scale, b.scale, b.scale)
            BlzSetUnitName(run.boss, b.name)
            BlzSetHeroProperName(run.boss, b.name)
            Hazard.add(run.boss, b.slam, 11, "The ground splits under your feet. Move!")
            if b.pools then Hazard.pools(run.boss, 13, "The floor floods under you. Keep moving!") end
            game.say("|cffff4040" .. b.words .. "|r")
        elseif not kit.alive(run.boss) then
            reward()
        else
            -- help arrives at two thirds and one third, and the last third quickens it
            local share = GetWidgetLife(run.boss) / BlzGetUnitMaxHP(run.boss)
            if run.calls < 2 and share < (run.calls == 0 and 0.66 or 0.33) then
                run.calls = run.calls + 1
                for k = 1, #game.party + 3 do spawn(draw(run.theme, "grunt"), x - 450 + k * 130, y - 300, 1.5, 1.3) end
                game.say(b.name .. " calls for help.")
                if run.calls == 2 then
                    SetUnitMoveSpeed(run.boss, GetUnitDefaultMoveSpeed(run.boss) + 80)
                    Hazard.add(run.boss, 0.2, 7, "It is in a fury. Do not stand still!")
                end
            end
        end
    end

    function Rift.tick()
        if not run then return end
        local living, within = false, false
        for _, h in ipairs(game.party) do
            if h.dead then
                within = within or inside(h.x, h.y)
            else
                living = true
                within = within or inside(GetUnitX(h.unit), GetUnitY(h.unit))
            end
        end
        -- with no one left standing the wipe deals with it
        if living and not within then
            close(not run.done and "The rift has closed behind you. Another token is needed." or nil)
            return
        end
        if run.done then return end
        local i = run.room
        if i > #ROOMS then tickBoss() return end
        if not run.pack then
            local x, y = at(ROOMS[i])
            if kit.anyHero(x, y, 900) then wake(i) end
            return
        end
        for _, u in ipairs(run.pack) do
            if kit.alive(u) then return end
        end
        run.room, run.pack = i + 1, nil
        game.say(i < #ROOMS and "The room is clear. " .. (#ROOMS - i) .. " to go."
            or "|cffff8040The last room is clear. Its master waits.|r")
    end

    -- after a wipe
    function Rift.reset()
        close("The rift has thrown you out. Another token is needed.")
    end

    function Rift.start(context, helpers)
        game, kit = context, helpers

        local x, y = at("altar_rift")
        local gate = AddSpecialEffect(GATE, x, y + 120)
        BlzSetSpecialEffectScale(gate, 0.55)
        BlzSetSpecialEffectYaw(gate, 4.712)
        game.label(x, y + 300, "|cffff4040Rift shrine|r")
        game.standingTorch(x - 260, y - 80)
        game.standingTorch(x + 260, y - 80)
        game.flare(x, y, 500)
        Interact.add(x, y, function(h)
            if run and not run.done then
                if gathered(x, y) then enter() else game.say("Gather the whole party at the shrine first.") end
            elseif not token then
                Notice.tell(h.owner, "The gate will not wake without a summoning token. The acolyte sells them.")
            elseif not gathered(x, y) then
                game.say("Gather the whole party at the shrine first.")
            else
                token = false
                open()
            end
        end).click = 320

        -- tokens come from the acolyte beside the gate; a second visit confirms the price
        local ax, ay = x + 370, y + 40
        local acolyte = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("uaco"), ax, ay, 210)
        SetUnitInvulnerable(acolyte, true)
        BlzSetUnitName(acolyte, "Acolyte of the Rift")
        game.label(ax, ay + 110, "|cffffcc00Summoning tokens|r")
        local asked = {}             -- by player id
        Interact.add(ax, ay, function(h)
            local id = GetPlayerId(h.owner)
            local gold = GetPlayerState(h.owner, PLAYER_STATE_RESOURCE_GOLD)
            if token then
                Notice.tell(h.owner, "The party already holds a token. Take it to the gate.")
            elseif gold < COST then
                Notice.tell(h.owner, "A summoning token costs " .. COST .. " gold.")
            elseif not asked[id] then
                asked[id] = true
                Notice.tell(h.owner, "A token costs " .. COST .. " gold. Right-click the acolyte again to buy it.")
            else
                asked[id] = nil
                SetPlayerState(h.owner, PLAYER_STATE_RESOURCE_GOLD, gold - COST)
                token = true
                game.say("A summoning token is bought. Gather the party and right-click the gate to open the rift.")
            end
        end).unit = acolyte

        for _, name in ipairs(ROOMS) do
            local rx, ry = at(name)
            game.standingTorch(rx - 420, ry + 420)
            game.standingTorch(rx + 420, ry + 420)
        end
        local ix, iy = at("riftIn")
        game.flare(ix, iy, 500)
        game.standingTorch(ix - 300, iy)
        game.standingTorch(ix + 300, iy)
        game.label(ix, iy - 260, "Flee the rift")
        Interact.add(ix, iy - 380, function()
            if not gathered(ix, iy - 380, true) then game.say("Gather the whole party before fleeing.") return end
            home()
        end)
        local tx, ty = at("riftThrone")
        game.standingTorch(tx - 600, ty + 500)
        game.standingTorch(tx + 600, ty + 500)
        way = Interact.add(tx, ty + 600, function() home() end)
        way.off = true
        game.label(tx, ty + 700, "The way home")

        local chat = CreateTrigger()
        for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(chat, p, "-rift", true) end
        TriggerAddAction(chat, open)
    end
end
