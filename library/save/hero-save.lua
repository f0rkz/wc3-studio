-- Carry a hero between maps, co-op safe. Each player's hero is saved to a file on their own computer
-- (Documents\Warcraft III\CustomMapData) and, on load, read there and synced to everyone.
-- Read the file once per map: after that the game returns what it first read (seen in 3.0.1).
-- A project sets `local CHAPTER = n` in a file before this one.
do
    local PATH = "WC3Studio\\save-test.pld"
    local CARRIER = FourCC("Amls")          -- ability whose tooltip carries the text out of the file
    local CARRIER_ID = 1097690227           -- the same id, as the file needs it written
    local CLASSES = {
        Hpal = { name = "Paladin", skills = { "AHhb", "AHds", "AHad", "AHre" } },
        Hamg = { name = "Archmage", skills = { "AHbz", "AHwe", "AHab", "AHmt" } },
        Hmkg = { name = "Mountain King", skills = { "AHtb", "AHtc", "AHbh", "AHav" } },
        Obla = { name = "Blademaster", skills = { "AOwk", "AOcr", "AOmi", "AOww" } },
    }
    local ORDER = { "Hpal", "Hamg", "Hmkg", "Obla" }
    local players, heroes, classOf, saves = {}, {}, {}, {}
    local fileRead = false

    local function tell(p, text) DisplayTimedTextToPlayer(p, 0, 0, 30, text) end

    local function checksum(s)
        local h = 7
        for i = 1, string.len(s) do h = math.fmod(h * 31 + string.byte(s, i), 1000003) end
        return h
    end

    local function idText(n)
        return string.char(math.floor(n / 16777216), math.fmod(math.floor(n / 65536), 256),
            math.fmod(math.floor(n / 256), 256), math.fmod(n, 256))
    end

    local function encode(p)
        local slot = GetPlayerId(p)
        local hero, class = heroes[slot], classOf[slot]
        local fields = { "1", saves[slot], class, GetHeroXP(hero), GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) }
        for _, skill in ipairs(CLASSES[class].skills) do
            fields[#fields + 1] = GetUnitAbilityLevel(hero, FourCC(skill))
        end
        for i = 0, 5 do
            local item = UnitItemInSlot(hero, i)
            fields[#fields + 1] = item and idText(GetItemTypeId(item)) or "none"
            fields[#fields + 1] = item and GetItemCharges(item) or 0
        end
        local body = table.concat(fields, ";")
        return body .. ";" .. checksum(body)
    end

    -- Returns the fields of a save, or nil when there is none or it was altered.
    local function decode(data)
        local f = {}
        for part in string.gmatch(data, "[^;]+") do f[#f + 1] = part end
        if #f ~= 22 or f[1] ~= "1" or not CLASSES[f[3]] then return nil end
        local sum = table.remove(f)
        if tostring(checksum(table.concat(f, ";"))) ~= sum then return nil end
        return f
    end

    local function show(p, verb)
        local slot = GetPlayerId(p)
        local hero, count = heroes[slot], 0
        for i = 0, 5 do if UnitItemInSlot(hero, i) then count = count + 1 end end
        tell(p, verb .. ": level " .. GetHeroLevel(hero) .. " " .. CLASSES[classOf[slot]].name .. ", "
            .. GetHeroXP(hero) .. " experience, " .. GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) .. " gold, "
            .. count .. " items (save number " .. saves[slot] .. ").")
    end

    local function spawn(p, class)
        local slot = GetPlayerId(p)
        if heroes[slot] then RemoveUnit(heroes[slot]) end
        local hero = CreateUnit(p, FourCC(class), -300 + 200 * slot, -3900, 270)
        heroes[slot], classOf[slot] = hero, class
        if GetLocalPlayer() == p then
            PanCameraToTimed(-300 + 200 * slot, -3900, 0)
            ClearSelection()
            SelectUnit(hero, true)
        end
        return hero
    end

    local function restore(p, f)
        local slot = GetPlayerId(p)
        local hero = spawn(p, f[3])
        saves[slot] = tonumber(f[2])
        SetHeroXP(hero, tonumber(f[4]), false)
        SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, tonumber(f[5]))
        for i, skill in ipairs(CLASSES[f[3]].skills) do
            for _ = 1, tonumber(f[5 + i]) do SelectHeroSkill(hero, FourCC(skill)) end
        end
        for i = 0, 5 do
            local id, charges = f[10 + i * 2], tonumber(f[11 + i * 2])
            if id ~= "none" then
                local item = CreateItem(FourCC(id), GetUnitX(hero), GetUnitY(hero))
                SetItemCharges(item, charges)
                UnitAddItem(hero, item)
                UnitDropItemSlot(hero, item, i)
            end
        end
        show(p, "Loaded")
    end

    local function save(p)
        local slot = GetPlayerId(p)
        if not heroes[slot] then return end
        saves[slot] = saves[slot] + 1
        local data = encode(p)
        if GetLocalPlayer() == p then
            PreloadGenClear()
            PreloadGenStart()
            Preload("\" )\ncall BlzSetAbilityTooltip(" .. CARRIER_ID .. ", \"" .. data .. "\", 0)\n//")
            PreloadGenEnd(PATH)
        end
        show(p, "Saved")
    end

    -- Runs on every computer; each one reads its own file and sends what it found.
    -- The game keeps a file as first read until the map ends, so a second read would return old data.
    local function load()
        if fileRead then return end
        fileRead = true
        BlzSetAbilityTooltip(CARRIER, "nosave", 0)
        Preloader(PATH)
        BlzSendSyncData("save", BlzGetAbilityTooltip(CARRIER, 0))
    end

    local function onChat(text, action)
        local t = CreateTrigger()
        for _, p in ipairs(players) do TriggerRegisterPlayerChatEvent(t, p, text, true) end
        TriggerAddAction(t, function() action(GetTriggerPlayer()) end)
    end

    local function setup()
        for i = 0, 3 do
            local p = Player(i)
            if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING
                and GetPlayerController(p) == MAP_CONTROL_USER then
                players[#players + 1] = p
                saves[i] = 0
            end
        end
        FogEnable(false)
        FogMaskEnable(false)

        local received = CreateTrigger()
        for _, p in ipairs(players) do BlzTriggerRegisterPlayerSyncEvent(received, p, "save", false) end
        TriggerAddAction(received, function()
            local p, data = GetTriggerPlayer(), BlzGetTriggerSyncData()
            local f = decode(data)
            if f then restore(p, f)
            elseif data == "nosave" then tell(p, "No save found on your computer.")
            else tell(p, "Your save file could not be read. It may have been changed.") end
        end)

        onChat("-save", save)
        -- every computer must run load() together, so any player may ask and all reload
        onChat("-load", function(p)
            if fileRead then tell(p, "Your save can only be read once per map. It loads again in your next game.")
            else load() end
        end)
        onChat("-boost", function(p)
            local hero = heroes[GetPlayerId(p)]
            if not hero then return end
            AddHeroXP(hero, 900, true)
            SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + 250)
            for _, id in ipairs({ "rat9", "rde4", "phea" }) do UnitAddItem(hero, CreateItem(FourCC(id), GetUnitX(hero), GetUnitY(hero))) end
            show(p, "Boosted")
        end)

        for _, p in ipairs(players) do
            if CHAPTER == 1 then
                spawn(p, ORDER[GetPlayerId(p) + 1])
                tell(p, "Save test v{VERSION}, chapter 1. Type -boost, spend your skill points, then -save.")
            else
                tell(p, "Save test v{VERSION}, chapter 2. Loading your hero from chapter 1...")
            end
        end
        if CHAPTER ~= 1 then load() end
    end

    local originalInitBlizzard = InitBlizzard
    function InitBlizzard()
        originalInitBlizzard()
        TimerStart(CreateTimer(), 0.5, false, function()
            DestroyTimer(GetExpiredTimer())
            setup()
        end)
    end
end
