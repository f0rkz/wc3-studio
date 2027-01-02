-- The dungeons: sealed levels of the same map, far from the region on the grid. The whole party takes
-- a stair down together, solves the way to the throne gate, and ends what waits there. Each pays gold,
-- a relic, a boon (attribute and spell points) and pages for the journal.
-- Chat: -crypt, -vault, -roots, -under, -archive take the party straight down, for testing.
Dungeons = {}
do
    local GATHER = 700                          -- how close everyone must stand to use a stair
    local BOON_POINTS, BOON_SPELLS = 2, 1
    local TOGETHER = 45                         -- seconds the second winch allows

    local game, kit
    local back                                  -- the surface checkpoint while the party is below
    local below = false
    local fading
    local state = {}                            -- by dungeon key
    local CAVE = "Doodads\\Dungeon\\Terrain\\CaveGate\\CaveGate.mdl"

    local BONES, ARCHER = { "uske", 520, 22 }, { "nska", 360, 18 }
    local DROWNED, LURKER = { "nzom", 650, 24 }, { "nmrl", 750, 28 }
    local HUSK, SHADE = { "ngh1", 700, 28 }, { "ngh2", 1000, 34 }
    local GHOUL, BRUTE = { "ugho", 450, 26 }, { "uabo", 1400, 38 }

    -- order: the order of this dungeon's gate in layout.json; area: its sealed rect there
    local DUNGEONS = {
        {
            key = "crypt", name = "The Barrow Crypt", order = 6, rooms = "crypt",
            area = { 7232, -30336, 18688, -22272 },
            welcome = "Cold air, old bones, and something awake below.",
            stair = { "cryptNorth", 230, -120 },
            locked = function() return Region.crypts() < 1 end,
            lockedWords = "The stair is choked with stone. Open a crypt on the Downs first.",
            puzzle = "both", spots = { "LeverA", "LeverB" }, labels = { "Bone lever", "Bone lever" },
            minion = BONES, second = ARCHER, gold = 300, relic = "bgst", cache = { "rlif", "rat6" },
            boss = { id = "nskg", name = "The Barrow King", health = 2400, damage = 34, scale = 1.9,
                words = "The Barrow King rises from his seat, and the flames bend toward him.", dead = "The Barrow King is dust." },
            pages = {
                { at = "Hall", label = "A cut inscription", title = "The king under the hill",
                  text = "'He took the valley before there were lamps. The first keepers buried him with his household, and lit a flame to keep them sleeping.'" },
            },
        },
        {
            key = "vault", name = "The Sunken Vault", order = 7,
            area = { -28544, -18176, -18688, -11136 },
            welcome = "Black water to the ankle. The drowned keepers stored their records here.",
            stair = { "chapel", 420, -600 },
            puzzle = "order", spots = { "B", "A", "Cache" }, labels = { "High west chain", "Low chain", "High east chain" },
            minion = DROWNED, second = LURKER, gold = 400, relic = "prvt", cache = { "rde2", "rlif" },
            boss = { id = "nmrm", name = "The Drowned Abbot", health = 2800, damage = 36, scale = 1.9, summons = true,
                words = "The Drowned Abbot stands up out of the water, still clutching his keys.", dead = "The Drowned Abbot sinks for good." },
            pages = {
                { at = "Hall", label = "A waterlogged ledger", title = "The sluice-master's rule",
                  text = "'Let the tide in by the high western chain, then the low chain, then the high eastern. Any other way and they all fall slack.'" },
                { at = "Cache", label = "A sealed tube", title = "The abbot's letter",
                  text = "'The warden ordered the gates shut with the village still below. She says one lamp matters more than forty souls. God help me, I rang the bell and then I obeyed.'" },
            },
        },
        {
            key = "roots", name = "The Hollow Roots", order = 8,
            area = { -28544, 7936, -18688, 14976 },
            welcome = "The wood goes down further than it goes up. Small footprints in the soil.",
            stair = { "witherwood", 600, -200 },
            puzzle = "flame", spots = { "A", "B", "Cache" }, labels = { "Cold brazier", "Cold brazier", "Cold brazier" },
            minion = HUSK, second = SHADE, gold = 500, relic = "ciri", cache = { "gcel", "rat6" },
            boss = { id = "uban", name = "The Rootmother", health = 3600, damage = 40, scale = 1.9, dims = true, summons = true,
                words = "The Rootmother unfolds. 'You have something of my child's,' she says, and looks at the Spirit Flame.",
                dead = "The Rootmother comes apart into leaf mould." },
            pages = {
                { at = "Hall", label = "A child's drawing", title = "Charcoal on bark",
                  text = "A tall woman with a lantern, holding a small hand. Underneath, in careful letters: TAMSIN SAYS I CAN CARRY IT WHEN I AM BIG." },
                { at = "Cache", label = "A small grave", title = "The apprentice",
                  text = "'Her name was Lise. She climbed to the lamp alone one night, to surprise me. I will not lose another to the fog. I will put it all out before I let it take one more.' Signed, T." },
            },
        },
        {
            key = "under", name = "The Undercroft", order = 9,
            area = { -14464, -30208, -4608, -23168 },
            welcome = "Below Emberfast, a tunnel nobody dug from this side.",
            stair = { "castle", 450, 750 },
            puzzle = "together", spots = { "A", "B" }, labels = { "East winch", "West winch" },
            minion = GHOUL, second = BRUTE, gold = 500, relic = "belv", cache = { "rde2", "gcel" },
            boss = { id = "uabo", name = "The Tunnel Warden", health = 4400, damage = 46, scale = 1.8, slams = true,
                words = "The thing that dug the tunnel turns to see who is using it.", dead = "The Tunnel Warden falls, and the roof holds." },
            pages = {
                { at = "Hall", label = "A guard's tally", title = "Scratched on the winch house",
                  text = "'Two winches, one gate. They will not hold alone: pull the second before the first runs down.'" },
                { at = "Cache", label = "A surveyor's map", title = "Where the tunnels go",
                  text = "Every tunnel from the bone pit bends the same way: not toward the castle, but north, under the valley, toward the Tower." },
            },
        },
        {
            key = "archive", name = "The Keeper's Archive", order = 10,
            area = { -5120, 22784, 4736, 29824 },
            welcome = "Shelves to the ceiling, and every lamp still trimmed.",
            stair = { "tower", -700, -300 },
            puzzle = "order", spots = { "A", "B", "Cache" }, labels = { "Tend", "Watch", "Rest" },
            minion = SHADE, second = BRUTE, gold = 700, relic = "cnob", cache = { "bgst", "ciri" },
            boss = { id = "unec", name = "The First Keeper", health = 5600, damage = 52, scale = 2.0, dims = true, slams = true,
                summons = true, words = "The First Keeper closes the book. 'You tend nothing,' it says. 'Show me.'",
                dead = "The First Keeper bows, and is gone." },
            pages = {
                { at = "Hall", label = "An open book", title = "The keepers' oath",
                  text = "'First we tend the flame. Then we watch the dark. Only then may we rest.'" },
                { at = "Cache", label = "A locked folio", title = "What the lamps are for",
                  text = "'The lamps do not keep the Sleeper out. They keep it asleep. Put them out one by one, slowly, and it wakes hungry. Seal it, and someone must stay with the seal.'" },
            },
        },
    }

    local function at(name)
        local p = game.places[name]
        return p[1], p[2]
    end

    local function room(d, name) return at((d.rooms or d.key) .. name) end

    function Dungeons.entered(key) return state[key] ~= nil and state[key].entered end
    function Dungeons.open(key) return state[key] ~= nil and state[key].open end
    function Dungeons.done(key) return state[key] ~= nil and state[key].dead end

    local function stairTop(d)
        local x, y = at(d.stair[1])
        return x + d.stair[2], y + d.stair[3]
    end

    -- the screen goes black, the party moves, and the light comes back
    local function fade(from, to, seconds)
        SetCineFilterTexture("ReplaceableTextures\\CameraMasks\\Black_mask.blp")
        SetCineFilterBlendMode(BLEND_MODE_BLEND)
        SetCineFilterTexMapFlags(TEXMAP_FLAG_NONE)
        SetCineFilterStartUV(0, 0, 1, 1)
        SetCineFilterEndUV(0, 0, 1, 1)
        SetCineFilterStartColor(0, 0, 0, from)
        SetCineFilterEndColor(0, 0, 0, to)
        SetCineFilterDuration(seconds)
        DisplayCineFilter(true)
    end

    local function within(area, x, y)
        return x >= area[1] and x <= area[3] and y >= area[2] and y <= area[4]
    end

    -- takes: which spots the move picks heroes up from; nil takes everyone
    local function travel(x, y, line, arrive, takes)
        if fading then return end
        fading = CreateTimer()
        fade(0, 255, 0.8)
        TimerStart(fading, 0.9, false, function()
            game.moveParty(x, y, takes)
            arrive()
            game.say("|cffffcc00" .. line .. "|r")
            fade(255, 0, 1.2)
            TimerStart(fading, 1.3, false, function()
                DisplayCineFilter(false)
                DestroyTimer(fading)
                fading = nil
            end)
        end)
    end

    local function down(d)
        local x, y = room(d, "In")
        local bx, by = game.checkpoint()
        travel(x, y, d.name .. ". " .. d.welcome, function()
            if not below then back = { x = bx, y = by } end
            below, state[d.key].entered = true, true
            game.setCheckpoint(x, y)
        end)
    end

    local function up(d)
        local x, y = stairTop(d)
        travel(x, y - 150, "Sky again.", function()
            below = false
            if back then game.setCheckpoint(back.x, back.y) end
        end, function(px, py) return within(d.area, px, py) end)
    end

    -- area: on the way out only those still down there are waited for, not anyone who has gone home
    local function gathered(x, y, area)
        for _, h in ipairs(game.party) do
            local hx, hy = GetUnitX(h.unit), GetUnitY(h.unit)
            if not h.dead and (not area or within(area, hx, hy)) and not game.near(hx, hy, x, y, GATHER) then
                return false
            end
        end
        return true
    end

    -- a stair down takes everyone or no one; a stair up, given its area, everyone still below
    local function stair(x, y, text, go, area)
        game.label(x, y + 130, text)
        local mouth = AddSpecialEffect(CAVE, x, y + 40)
        BlzSetSpecialEffectScale(mouth, 0.6)
        BlzSetSpecialEffectYaw(mouth, 4.712)
        Interact.add(x, y, function()
            if not gathered(x, y, area) then game.say("Gather the whole party at the stair first.")
            else go() end
        end)
    end

    -- ---- the ways to the throne
    local function solved(d)
        local s = state[d.key]
        if s.open then return end
        s.open = true
        for _, p in ipairs(s.parts) do p.thing.off = true end
        game.openGate(d.order)
        game.say("|cffffcc00Chains run. The throne gate is open.|r")
    end

    local function restore(part)
        part.thing.off, part.done = false, false
        if part.lever then Interact.restore(part.lever) end
    end

    local function used(d, i)
        local s, part = state[d.key], state[d.key].parts[i]
        if s.open then return end
        if d.puzzle == "flame" and not game.carried() then
            game.say("The brazier needs the Spirit Flame.")
            return
        end
        if d.puzzle == "order" and i ~= s.count + 1 then
            for _, p in ipairs(s.parts) do restore(p) end
            s.count = 0
            game.say("Something slips. Everything falls back as it was.")
            return
        end
        part.done, part.thing.off, s.count = true, true, s.count + 1
        if part.lever then Interact.pull(part.lever)
        else game.standingTorch(part.x, part.y) end
        if s.count == #s.parts then solved(d) return end
        if d.puzzle == "together" then
            s.left = TOGETHER
            game.say("The winch holds, but it is running down. Reach the other one!")
        else game.say("That is " .. s.count .. " of " .. #s.parts .. ".") end
    end

    local function makePuzzle(d)
        local s = state[d.key]
        for i, spot in ipairs(d.spots) do
            local x, y = room(d, spot)
            y = y + 90
            local part = { x = x, y = y }
            if d.puzzle ~= "flame" then part.lever = Interact.lever(x, y) end
            game.label(x, y + 130, d.labels[i])
            part.thing = Interact.add(x, y, function() used(d, i) end)
            s.parts[i] = part
        end
    end

    -- ---- fights
    local function guards(d, name, n, extra)
        local x, y = room(d, name)
        kit.encounter(x, y, name == "Hall" and 620 or 420, function(heroes)
            local units = {}
            for i = 1, n + heroes do
                local kind = i <= extra and d.second or d.minion
                units[#units + 1] = kit.creature(kind, x + math.fmod(i, 3) * 150 - 150, y + math.floor((i - 1) / 3) * 120 - 60)
            end
            return units
        end)
    end

    local function fight(d)
        local s, b = state[d.key], d.boss
        local u = s.boss
        if b.dims then
            s.dim = s.dim - game.tick
            if s.dim <= 0 and not s.dimmed then
                s.dimmed, s.dim = true, 6
                game.setLight(230)
                game.say("|cffff8040" .. b.name .. " draws in the Spirit Flame's light! Stay close to it.|r")
            elseif s.dim <= 0 then
                s.dimmed, s.dim = false, 18
                game.setLight(game.LIGHT)
            end
        end
    end

    local function reward(d)
        local s = state[d.key]
        Fog.clear(d.key)
        Chapter.reward(400 + d.order * 50)
        for _, p in ipairs(game.players) do
            SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + d.gold)
        end
        for _, h in ipairs(game.party) do
            h.points = h.points + BOON_POINTS
            if h.book then h.book.points = h.book.points + BOON_SPELLS end
            Gear.reward(h, d.relic)
        end
        s.dead = true
        game.say("|cffffcc00" .. d.boss.dead .. " Keeper's boon: " .. BOON_POINTS .. " attribute points and "
            .. BOON_SPELLS .. " spell point (K and B). A stair leads back to the sky.|r")
        local x, y = room(d, "Throne")
        stair(x, y + 420, "Stair up", function() up(d) end, d.area)
    end

    local function tickBoss(d)
        local s, b = state[d.key], d.boss
        if s.dead or not s.open then return end
        local x, y = room(d, "Throne")
        if not s.boss then
            if not kit.anyHero(x, y, 750) then return end
            local n = #game.party
            s.boss = kit.creature({ b.id, b.health + math.floor(b.health * 0.55) * n, b.damage + 4 * n }, x, y + 250,
                nil, nil, d.order + 2)
            Music.boss(s.boss)
            SetUnitScale(s.boss, b.scale, b.scale, b.scale)
            BlzSetUnitName(s.boss, b.name)
            s.called, s.dim, s.dimmed = false, 12, false
            if b.slams then Hazard.add(s.boss, 0.28, 14, "The ground splits under your feet. Move!") end
            game.say("|cffff8040" .. b.words .. "|r")
        elseif not kit.alive(s.boss) then
            s.boss = nil
            game.setLight(game.LIGHT)
            reward(d)
        else
            fight(d)
            if not s.called and GetWidgetLife(s.boss) < BlzGetUnitMaxHP(s.boss) / 2 then
                s.called = true
                for i = 1, #game.party + 3 do
                    kit.creature(i <= 2 and d.second or d.minion, x - 450 + i * 130, y - 250)
                end
                game.say(b.name .. " calls for help.")
            end
        end
    end

    function Dungeons.tick()
        for _, d in ipairs(DUNGEONS) do
            local s = state[d.key]
            if s.left and not s.open then
                s.left = s.left - game.tick
                if s.left <= 0 then
                    s.left = nil
                    for _, p in ipairs(s.parts) do restore(p) end
                    s.count = 0
                    game.say("The winch runs down with a crash.")
                end
            end
            tickBoss(d)
        end
    end

    function Dungeons.pack()
        local list = {}
        for _, d in ipairs(DUNGEONS) do
            if state[d.key].dead then list[#list + 1] = "d_" .. d.key end
        end
        return list
    end

    function Dungeons.restore(set)
        for _, d in ipairs(DUNGEONS) do
            local s = state[d.key]
            if set["d_" .. d.key] and not s.dead then
                s.entered, s.open, s.dead = true, true, true
                for _, p in ipairs(s.parts) do p.thing.off = true end
                game.openGate(d.order)
                Fog.clear(d.key)
                local x, y = room(d, "Throne")
                stair(x, y + 420, "Stair up", function() up(d) end, d.area)
            end
        end
    end

    function Dungeons.reset()
        for _, s in pairs(state) do s.boss = nil end
        game.setLight(game.LIGHT)
    end

    function Dungeons.start(context, helpers)
        game, kit = context, helpers
        for _, d in ipairs(DUNGEONS) do
            local s = { parts = {}, count = 0, entered = false, open = false, dead = false }
            state[d.key] = s

            local tx, ty = stairTop(d)
            stair(tx, ty, d.name, function()
                if d.locked and d.locked() then game.say(d.lockedWords)
                else down(d) end
            end)
            local ix, iy = room(d, "In")
            stair(ix, iy - 330, "Stair up", function() up(d) end, d.area)
            game.flare(ix, iy, 420)
            game.standingTorch(ix, iy + 320)

            makePuzzle(d)
            guards(d, "Hall", 4, 2)
            -- the crypt's side rooms are named for its levers
            guards(d, d.key == "crypt" and "LeverA" or "A", 2, 0)
            guards(d, d.key == "crypt" and "LeverB" or "B", 2, 2)

            for _, page in ipairs(d.pages) do
                local x, y = room(d, page.at)
                -- the crypt has no side chamber, so its page lies in the hall
                Lore.add(x - 260, y - 260, page.label, page.title, page.text)
            end
            if d.key ~= "crypt" then
                local cx, cy = room(d, "Cache")
                local chest = { tag = game.label(cx + 220, cy - 60, "An iron chest") }
                chest.thing = Interact.add(cx + 220, cy - 180, function()
                    chest.thing.off = true
                    Interact.pull(chest.lever)
                    SetTextTagText(chest.tag, "Emptied", 0.024)
                    for i, h in ipairs(game.party) do
                        Gear.reward(h, d.cache[math.fmod(i, #d.cache) + 1])
                    end
                    game.say("The chest gives up something for each of you.")
                end)
                chest.lever = Interact.lever(cx + 220, cy - 180)
                guards(d, "Cache", 1, 1)
            end

            local chat = CreateTrigger()
            for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(chat, p, "-" .. d.key, true) end
            TriggerAddAction(chat, function() down(d) end)
        end
    end
end
