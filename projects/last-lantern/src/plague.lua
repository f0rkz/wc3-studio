-- Wickmere, the town with the fever: its people, the herb meadows around it, the rats in its cellars and
-- the Rat King in the old cistern. quests.lua says when each part opens (Plague.begin) and is paid (finished).
Plague = {}
do
    local CAVE = "Doodads\\Dungeon\\Terrain\\CaveGate\\CaveGate.mdl"
    local SICK = "Abilities\\Weapons\\PoisonSting\\PoisonStingTarget.mdl"
    local MIASMA = "Abilities\\Spells\\Undead\\PlagueCloud\\PlagueCloudCaster.mdl"
    local RAT, SKIN = { "nkob", 110, 5 }, "nrat"
    local WOLF = { "nwlt", 260, 10 }
    local HERBS = {
        { name = "Marsh Sage", place = "herbMarsh", model = "Doodads\\Ruins\\Plants\\Ruins_Flower\\Ruins_Flower0.mdl" },
        { name = "Bitter Root", place = "herbThicket", model = "Doodads\\Ashenvale\\Plants\\AshenShrooms\\AshenShrooms0.mdl" },
        { name = "Grave Moss", place = "herbMeadow", model = "Doodads\\Felwood\\Plants\\FelwoodShrooms\\FelwoodShrooms0.mdl" },
    }
    -- hatch: where the door is, from the middle of the town
    local CELLARS = {
        { place = "cellar1", name = "the cooper's cellar", hatch = { -900, -1000 } },
        { place = "cellar2", name = "the chandler's cellar", hatch = { 900, -950 } },
        { place = "cellar3", name = "the miller's cellar", hatch = { 950, 620 } },
        { place = "cistern", name = "the old cistern", hatch = { 0, -450 }, king = true },
    }

    local game
    local open = {}                 -- herbs, rats, cure: true once taken
    local patches, meadows, cellars, sick, miasma = {}, {}, {}, {}, {}
    local cured = false

    local function at(name)
        local p = game.places[name]
        return p[1], p[2]
    end

    local function alive(u)
        return u ~= nil and GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405
    end

    local function anyHero(x, y, r)
        for _, h in ipairs(game.party) do
            if not h.dead and game.near(GetUnitX(h.unit), GetUnitY(h.unit), x, y, r) then return true end
        end
        return false
    end

    local function foe(kind, x, y, health, damage, boss)
        local u = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC(kind[1]), x, y, 270)
        Scale.foe(u, kind[1], health or kind[2], damage or kind[3], boss)
        Scale.mods[u].minor = not boss
        UnitAddSleep(u, false)
        SetUnitAcquireRange(u, 900)
        return u
    end

    local function rat(x, y)
        local u = foe(RAT, x, y)
        BlzSetUnitSkin(u, FourCC(SKIN))
        SetUnitScale(u, 1.8, 1.8, 1.8)
        BlzSetUnitName(u, "Plague Rat")
        return u
    end

    -- ---- herbs
    function Plague.herbs(i)
        local n = 0
        for _, p in ipairs(patches) do
            if p.kind == i and p.taken then n = n + 1 end
        end
        return n
    end

    local function pick(p, h)
        if p.taken then return end
        if not open.herbs then
            Notice.tell(h.owner, "You do not know what this is good for. Someone in Wickmere might.")
            return
        end
        p.taken, p.thing.off = true, true
        DestroyEffect(p.effect)
        SetTextTagText(p.tag, "", 0.024)
        game.say(HERBS[p.kind].name .. " gathered: " .. Plague.herbs(p.kind) .. " of 3.")
    end

    local function gathered(kind)
        for _, p in ipairs(patches) do
            if p.kind == kind and not p.taken then
                p.taken, p.thing.off = true, true
                DestroyEffect(p.effect)
                SetTextTagText(p.tag, "", 0.024)
            end
        end
    end

    -- ---- cellars
    function Plague.cleared(i) return cellars[i].cleared end

    local function empty(c)
        for _, u in ipairs(c.rats) do RemoveUnit(u) end
        for _, u in ipairs(c.nests) do RemoveUnit(u) end
        if c.king then RemoveUnit(c.king) end
        c.rats, c.nests, c.king, c.awake = {}, {}, nil, false
    end

    local function wake(c)
        local x, y = at(c.def.place)
        local n = #game.party
        c.awake = true
        if c.def.king then
            c.king = foe(RAT, x + 350, y, 1800 + 900 * n, 24 + 3 * n, true)
            BlzSetUnitSkin(c.king, FourCC(SKIN))
            SetUnitScale(c.king, 5, 5, 5)
            BlzSetUnitName(c.king, "The Rat King")
            Music.boss(c.king)
            Hazard.add(c.king, 0.2, 9, "The Rat King rears up. Get out from under it!")
            c.spawn = 6
            game.say("|cffff8040Something vast and many-tailed stirs in the dark water.|r")
            return
        end
        for _, dy in ipairs({ -260, 260 }) do
            local nest = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC("uzig"), x + 450, y + dy, 270)
            SetUnitScale(nest, 0.35, 0.35, 0.35)
            BlzSetUnitName(nest, "Rat Nest")
            BlzSetUnitMaxHP(nest, 250 + 90 * n)
            SetWidgetLife(nest, 250 + 90 * n)
            UnitRemoveAbility(nest, FourCC("Aatk"))
            c.nests[#c.nests + 1] = nest
        end
        for i = 1, 3 + n do c.rats[#c.rats + 1] = rat(x + 250, y - 250 + i * 80) end
        c.spawn = 5
        game.say("|cffff8040The floor is moving. Break the nests, or they will keep coming.|r")
    end

    local function tickCellar(c)
        local x, y = at(c.def.place)
        if c.cleared then return end
        if not anyHero(x, y, 1100) then return end
        if not c.awake then wake(c) end
        for i = #c.rats, 1, -1 do
            if not alive(c.rats[i]) then table.remove(c.rats, i) end
        end
        local nests = 0
        for _, u in ipairs(c.nests) do
            if alive(u) then nests = nests + 1 end
        end
        local source = c.def.king and alive(c.king)
        c.spawn = c.spawn - game.tick
        if c.spawn <= 0 and #c.rats < 4 + 2 * #game.party then
            if source then
                c.spawn = 6
                for i = 1, 2 do c.rats[#c.rats + 1] = rat(x + 250, y - 120 + i * 80) end
            else
                c.spawn = 5
                for _, u in ipairs(c.nests) do
                    if alive(u) then c.rats[#c.rats + 1] = rat(GetUnitX(u) - 120, GetUnitY(u)) end
                end
            end
        end
        if nests == 0 and not source and #c.rats == 0 then
            c.cleared = true
            SetTextTagText(c.tag, "Cleared", 0.024)
            game.say("|cffffcc00" .. (c.def.king and "The Rat King is dead, and the water runs clear."
                or "Nothing stirs in " .. c.def.name .. ".") .. "|r")
        end
    end

    local function down(c, h)
        local needed = c.def.king and "cure" or "rats"
        if not open[needed] then
            Notice.tell(h.owner, c.def.king and "The cistern grate is chained. The healer may know why."
                or "The door is barred. The reeve has the key.")
            return
        end
        local x, y = at(c.def.place)
        game.moveParty(x - 420, y)
    end

    local function up(c)
        local x, y = at("wickmere")
        x, y = x + c.def.hatch[1], y + c.def.hatch[2] - 220
        game.moveParty(x, y)
        game.setCheckpoint(x, y)
    end

    -- ---- the town
    local function folk(id, x, y, name)
        local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(id), x, y, 270)
        SetUnitInvulnerable(u, true)
        BlzSetUnitName(u, name)
        return u
    end

    local function cure(quiet)
        if cured then return end
        cured = true
        for _, s in ipairs(sick) do
            DestroyEffect(s.effect)
            SetUnitVertexColor(s.unit, 255, 255, 255, 255)
            BlzSetUnitName(s.unit, "Villager")
        end
        for _, e in ipairs(miasma) do DestroyEffect(e) end
        miasma = {}
        local x, y = at("wickmere")
        game.flare(x, y, 1900)
        if not quiet then
            game.say("|cff80ff80Mirela's brew goes from door to door. By nightfall Wickmere is breathing again.|r")
        end
    end

    function Plague.cured() return cured end

    -- a quest was taken
    function Plague.begin(key)
        open[key] = true
    end

    -- a quest was paid, now or in an earlier game
    function Plague.finished(key, quiet)
        open[key] = true
        if key == "herbs" then
            for kind = 1, #HERBS do gathered(kind) end
        elseif key == "rats" or key == "cure" then
            for _, c in ipairs(cellars) do
                if (c.def.king == true) == (key == "cure") and not c.cleared then
                    empty(c)
                    c.cleared = true
                    SetTextTagText(c.tag, "Cleared", 0.024)
                end
            end
        end
        if key == "cure" then cure(quiet) end
    end

    function Plague.tick()
        if Cinema.running then return end
        if open.herbs then
            for _, m in ipairs(meadows) do
                if not m.woken and anyHero(m.x, m.y, 650) then
                    m.woken = true
                    for i = 1, 2 + #game.party do foe(WOLF, m.x - 200 + i * 90, m.y + 250) end
                end
            end
        end
        for _, c in ipairs(cellars) do tickCellar(c) end
    end

    -- after a wipe the unfinished cellars start over
    function Plague.reset()
        for _, c in ipairs(cellars) do
            if not c.cleared then empty(c) end
        end
    end

    function Plague.start(context)
        game = context
        local x, y = at("wickmere")
        game.flare(x, y, 800)
        game.label(x, y + 1100, "Wickmere")
        Inn.add(x - 700, y + 380, "The Sallow Arms")
        for _, b in ipairs({ { "hhou", -900, -760, "Cooper's House" }, { "hhou", 900, -710, "Chandler's House" },
            { "hhou", 950, 860, "Miller's House" }, { "hhou", -1150, 250, "Shuttered House" },
            { "hhou", 1250, 120, "Shuttered House" }, { "hhou", -450, 1000, "Shuttered House" },
            { "hars", -850, -250, "Infirmary" }, { "hvlt", 450, -950, "Apothecary" } }) do
            folk(b[1], x + b[2], y + b[3], b[4])
        end
        folk("nvlw", x - 350, y - 150, "Healer Mirela")
        folk("nvl2", x + 380, y + 230, "Reeve Odile")
        for i, spot in ipairs({ { -620, -420 }, { -520, -520 }, { -700, -600 }, { 250, -600 }, { 620, -300 },
            { -250, 300 }, { 650, 600 }, { -1000, 40 } }) do
            local u = folk(math.fmod(i, 2) == 0 and "nvlw" or "nvil", x + spot[1], y + spot[2], "Sick Villager")
            SetUnitVertexColor(u, 150, 200, 130, 255)
            sick[#sick + 1] = { unit = u, effect = AddSpecialEffectTarget(SICK, u, "overhead") }
        end
        for _, spot in ipairs({ { -600, -200 }, { 500, -500 }, { -100, 700 } }) do
            miasma[#miasma + 1] = AddSpecialEffect(MIASMA, x + spot[1], y + spot[2])
        end
        for _, spot in ipairs({ { -300, 40 }, { 300, 60 }, { 0, -800 }, { -200, 800 } }) do
            game.standingTorch(x + spot[1], y + spot[2])
        end

        for kind, herb in ipairs(HERBS) do
            local mx, my = at(herb.place)
            game.label(mx, my + 420, herb.name .. " grows here")
            meadows[#meadows + 1] = { x = mx, y = my }
            for _, spot in ipairs({ { -300, 120 }, { 260, 200 }, { 40, -280 } }) do
                local p = { kind = kind, taken = false }
                p.effect = AddSpecialEffect(herb.model, mx + spot[1], my + spot[2])
                BlzSetSpecialEffectScale(p.effect, 1.6)
                p.tag = game.label(mx + spot[1], my + spot[2] + 70, "|cff80ff80" .. herb.name .. "|r")
                p.thing = Interact.add(mx + spot[1], my + spot[2], function(h) pick(p, h) end)
                patches[#patches + 1] = p
            end
        end

        for i, def in ipairs(CELLARS) do
            local hx, hy = x + def.hatch[1], y + def.hatch[2]
            local c = { def = def, rats = {}, nests = {}, cleared = false, awake = false }
            local mouth = AddSpecialEffect(CAVE, hx, hy + 40)
            BlzSetSpecialEffectScale(mouth, 0.35)
            BlzSetSpecialEffectYaw(mouth, 4.712)
            c.tag = game.label(hx, hy + 130, def.king and "Cistern grate" or "Cellar")
            Interact.add(hx, hy, function(h) down(c, h) end)
            local cx, cy = at(def.place)
            game.standingTorch(cx - 350, cy + 300)
            game.standingTorch(cx - 350, cy - 300)
            game.flare(cx, cy, 1300)
            game.label(cx - 620, cy + 90, "Stair up: right-click")
            Interact.add(cx - 620, cy, function() up(c) end)
            cellars[i] = c
        end
    end
end
