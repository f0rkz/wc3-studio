-- Progress kept between games. Each player's heroes are written to their own computer
-- (Documents\Warcraft III\CustomMapData), one file a class, read at the start and shared with everyone.
-- The world takes the furthest progress of anyone in the party. It saves by itself; -fresh ignores saves.
Save = {}
do
    local FOLDER = "WC3Studio\\lantern-"
    local CLASSES = { "Hmkg", "Hpal", "Hjai", "Hvwd" }
    -- abilities whose tooltips carry the text out of a file, one piece each
    local CARRIERS = { "Amls", "Aroc", "Amic", "Amil", "Aclf", "Acmg", "Adef", "Adis" }
    local PIECE, EVERY, LOOK = 180, 20, 2     -- seconds: a save regardless, a look for changes
    local seen = {}                    -- by hero: what was last looked at
    local game
    local saves, pieces = {}, {}       -- by player id, then class
    local fresh = {}                   -- by player id: start over
    local world = {}                   -- flags the party's saves have brought in
    local waiting = 0
    -- which telling of the valley the story flags belong to; the Shrine of Return starts the next
    local cycle, wiped = 0, false

    local function classOf(u)
        for _, c in ipairs(CLASSES) do
            if GetUnitTypeId(u) == FourCC(c) then return c end
        end
        return nil
    end

    local function checksum(s)
        local h = 7
        for i = 1, string.len(s) do h = math.fmod(h * 31 + string.byte(s, i), 1000003) end
        return h
    end

    -- what is done now, and what a save brought that is still to be given back
    local function progress()
        local set, list = {}, {}
        for _, flag in ipairs(Quest.pack()) do set[flag] = true end
        for flag in pairs(world) do set[flag] = true end
        for flag in pairs(set) do
            if not wiped or string.sub(flag, 1, 4) == "way." then list[#list + 1] = flag end
        end
        if cycle > 0 then list[#list + 1] = "cycle." .. cycle end
        table.sort(list)
        return list
    end

    -- fields are split by "/", an empty one is written "-"
    local function encode(h, p)
        local ranks = {}
        for _, spell in ipairs(Spells.kits[classOf(h.unit)]) do
            local r = h.book.ranks[spell.id]
            if r then ranks[#ranks + 1] = spell.id .. "." .. r end
        end
        local worn, bag = Gear.pack(h)
        local fields = { "L2", classOf(h.unit), GetHeroLevel(h.unit), GetHeroXP(h.unit),
            GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD), h.points,
            h.spent.str, h.spent.agi, h.spent.int, h.spent.resolve, h.book.points,
            table.concat(ranks, ","), worn, bag, table.concat(progress(), ","),
            Names.pack(h.unit) }
        for i, v in ipairs(fields) do
            if v == "" then fields[i] = "-" end
        end
        local body = table.concat(fields, "/")
        return body .. "/" .. checksum(body)
    end

    local function decode(data)
        local f = {}
        for part in string.gmatch(data, "[^/]+") do f[#f + 1] = part end
        -- L1 is from before heroes could be named
        if not (f[1] == "L1" and #f == 16 or f[1] == "L2" and #f == 17) then return nil end
        local sum = table.remove(f)
        if tostring(checksum(table.concat(f, "/"))) ~= sum then return nil end
        for i, v in ipairs(f) do
            if v == "-" then f[i] = "" end
        end
        return f
    end

    local function write(h)
        local p = h.saver
        local class = classOf(h.unit)
        if not class then return end
        local data = encode(h, p)
        if GetLocalPlayer() ~= p then return end
        PreloadGenClear()
        PreloadGenStart()
        for i, carrier in ipairs(CARRIERS) do
            local piece = string.sub(data, (i - 1) * PIECE + 1, i * PIECE)
            if piece == "" then piece = "-" end
            Preload("\" )\ncall BlzSetAbilityTooltip(" .. FourCC(carrier) .. ", \"" .. piece .. "\", 0)\n//")
        end
        PreloadGenEnd(FOLDER .. class .. ".pld")
    end

    -- each player keeps their own heroes; one handed on by a leaver is not saved again
    function Save.now()
        for _, h in ipairs(game.party) do
            if h.saver == h.owner and h.restored then write(h) end
        end
    end

    -- Saves as soon as something worth keeping changes: a level, gear, supplies, spells or the story.
    -- Gold and experience ride along, and the timed save catches them between times. The first look
    -- only takes note, so choosing a hero never writes over a save before anything has happened.
    local function watch()
        local story = table.concat(progress(), ",")
        for _, h in ipairs(game.party) do
            if h.saver == h.owner and h.restored then
                local worn, bag = Gear.pack(h)
                local level = GetHeroLevel(h.unit)
                local kit = table.concat({ worn, bag, h.points, h.book.points, Names.pack(h.unit) }, "/")
                local was = seen[h]
                seen[h] = { story = story, level = level, kit = kit }
                if was and (was.story ~= story or was.level ~= level or was.kit ~= kit) then
                    write(h)
                    -- said for the big moments only
                    if was.story ~= story or was.level ~= level then Notice.tell(h.saver, "Progress saved.") end
                end
            end
        end
    end

    -- the game keeps a file as first read until the map ends, so this happens once
    local function readOwn()
        local found = {}
        for _, class in ipairs(CLASSES) do
            for _, carrier in ipairs(CARRIERS) do BlzSetAbilityTooltip(FourCC(carrier), "-", 0) end
            Preloader(FOLDER .. class .. ".pld")
            local data = ""
            for _, carrier in ipairs(CARRIERS) do
                local piece = BlzGetAbilityTooltip(FourCC(carrier), 0)
                if piece == "-" then break end
                data = data .. piece
            end
            if data ~= "" then
                local total = math.ceil(string.len(data) / PIECE)
                for i = 1, total do
                    found[#found + 1] = class .. "/" .. i .. "/" .. total .. "/" .. string.sub(data, (i - 1) * PIECE + 1, i * PIECE)
                end
            end
        end
        for _, message in ipairs(found) do BlzSendSyncData("lantern", message) end
    end

    local function received()
        local id = GetPlayerId(GetTriggerPlayer())
        local class, i, total, piece = string.match(BlzGetTriggerSyncData(), "^(\37a+)/(\37d+)/(\37d+)/(.*)$")
        if not class then return end
        local key = id .. class
        pieces[key] = pieces[key] or {}
        pieces[key][tonumber(i)] = piece
        for k = 1, tonumber(total) do
            if not pieces[key][k] then return end
        end
        local f = decode(table.concat(pieces[key], "", 1, tonumber(total)))
        pieces[key] = nil
        if not f then
            Notice.tell(Player(id), "A saved hero could not be read. It may have been changed.")
            return
        end
        saves[id] = saves[id] or {}
        saves[id][class] = f
        game.saved(Player(id), class, tonumber(f[3]))
    end

    -- called as a hero joins: gives back what was saved for that class
    function Save.restore(h)
        local p, class = h.owner, classOf(h.unit)
        local f = not fresh[GetPlayerId(p)] and saves[GetPlayerId(p)] and saves[GetPlayerId(p)][class]
        h.restored, h.saver = true, p
        if not f then return end
        local u = h.unit
        SetHeroXP(u, tonumber(f[4]), false)
        if GetHeroLevel(u) < tonumber(f[3]) then SetHeroLevel(u, tonumber(f[3]), false) end
        SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, tonumber(f[5]))
        h.points, h.level = tonumber(f[6]), GetHeroLevel(u)
        h.spent = { str = tonumber(f[7]), agi = tonumber(f[8]), int = tonumber(f[9]), resolve = tonumber(f[10]) }
        SetHeroStr(u, GetHeroStr(u, false) + 3 * h.spent.str, true)
        SetHeroAgi(u, GetHeroAgi(u, false) + 3 * h.spent.agi, true)
        SetHeroInt(u, GetHeroInt(u, false) + 3 * h.spent.int, true)
        h.book.points, h.book.level = tonumber(f[11]), GetHeroLevel(u)
        for id, rank in string.gmatch(f[12], "(\37w+)\37.(\37d+)") do
            local code = FourCC(id)
            h.book.ranks[id] = tonumber(rank)
            UnitAddAbility(u, code)
            UnitMakeAbilityPermanent(u, true, code)
            SetUnitAbilityLevel(u, code, tonumber(rank))
        end
        Gear.unpack(h, f[13], f[14])
        if f[16] then Names.unpack(u, f[16]) end
        -- a later telling replaces an earlier one; waystones are kept through all of them
        local theirs = tonumber(string.match(f[15], "cycle\37.(\37d+)")) or 0
        if theirs > cycle then
            cycle = theirs
            local kept = {}
            for flag in pairs(world) do
                if string.sub(flag, 1, 4) == "way." then kept[flag] = true end
            end
            world = kept
        end
        for flag in string.gmatch(f[15], "[^,]+") do
            if string.sub(flag, 1, 6) ~= "cycle." and (theirs == cycle or string.sub(flag, 1, 4) == "way.") then
                world[flag] = true
            end
        end
        SetUnitState(u, UNIT_STATE_LIFE, GetUnitState(u, UNIT_STATE_MAX_LIFE))
        SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MAX_MANA))
        game.say(Names.of(u) .. " returns at level " .. GetHeroLevel(u) .. ".")
    end

    -- once everyone has chosen: true when there was progress to bring back
    function Save.world()
        if next(world) == nil then return false end
        Quest.restore(world)
        local story = false
        for flag in pairs(world) do
            if string.sub(flag, 1, 4) ~= "way." then story = true end
        end
        if story then game.say("|cffffcc00The valley is as you left it.|r")
        elseif cycle > 0 then
            game.say("|cffffcc00The valley has been made anew: its quests and beacons wait again. Your waystones still answer.|r")
        else game.say("|cffffcc00Your waystones still answer.|r") end
        return true
    end

    -- the story is undone and every hero written without it, then the game ends
    function Save.reset()
        wiped, cycle = true, cycle + 1
        Save.now()
        game.say("|cffffcc00The valley is unmade. Your heroes are saved. Start the map again to begin anew.|r")
        TimerStart(CreateTimer(), 8, false, function()
            DestroyTimer(GetExpiredTimer())
            for _, p in ipairs(game.players) do CustomVictoryBJ(p, true, true) end
        end)
    end

    function Save.start(context)
        game = context
        local sync, save, start = CreateTrigger(), CreateTrigger(), CreateTrigger()
        for _, p in ipairs(game.players) do
            BlzTriggerRegisterPlayerSyncEvent(sync, p, "lantern", false)
            TriggerRegisterPlayerChatEvent(save, p, "-save", true)
            TriggerRegisterPlayerChatEvent(start, p, "-fresh", true)
        end
        TriggerAddAction(sync, received)
        TriggerAddAction(save, function()
            Save.now()
            Notice.tell(GetTriggerPlayer(), "Progress saved.")
        end)
        TriggerAddAction(start, function()
            local p = GetTriggerPlayer()
            fresh[GetPlayerId(p)] = true
            Notice.tell(p, "Saved heroes are ignored this game. Picking a class will replace its save.")
        end)
        TimerStart(CreateTimer(), EVERY, true, Save.now)
        TimerStart(CreateTimer(), LOOK, true, watch)
        readOwn()
    end
end
