-- Names players give their heroes: "-name Hal" names the hero whose sheet is open (the selected one).
-- Typed before a hero is chosen, the name waits for them. The name is saved with the hero.
Names = {}
do
    local LONGEST = 24      -- bytes, so an accented letter counts for more than one
    local custom = {}       -- by unit
    local waiting = {}      -- by player id: typed before their hero existed
    local game

    -- what messages call a unit: the given name, or else its own
    function Names.of(u)
        return custom[u] or GetUnitName(u)
    end

    -- the given name, or nil
    function Names.given(u)
        return custom[u]
    end

    function Names.set(u, name)
        custom[u] = name
        BlzSetHeroProperName(u, name)
    end

    -- the save file holds only digits, so no name can break it
    function Names.pack(u)
        local name, bytes = custom[u], {}
        if not name then return "" end
        for i = 1, string.len(name) do bytes[#bytes + 1] = string.byte(name, i) end
        return table.concat(bytes, ".")
    end

    function Names.unpack(u, data)
        local chars = {}
        for n in string.gmatch(data, "\37d+") do chars[#chars + 1] = string.char(tonumber(n)) end
        if #chars > 0 then Names.set(u, table.concat(chars)) end
    end

    -- called once a hero has joined and been given back what was saved
    function Names.add(h)
        local id = GetPlayerId(h.owner)
        if waiting[id] then
            Names.set(h.unit, waiting[id])
            waiting[id] = nil
        elseif not custom[h.unit] then
            Notice.tell(h.owner, "Type -name and a name to name your hero.")
        end
    end

    local function typed()
        local p, text = GetTriggerPlayer(), GetEventPlayerChatString()
        if string.sub(text, 1, 6) ~= "-name " then return end
        local name = string.match(string.sub(text, 7), "^\37s*(.-)\37s*$")
        -- "|" starts the game's colour codes
        if name == "" or string.len(name) > LONGEST or string.find(name, "|", 1, true) then
            Notice.tell(p, "A name is up to " .. LONGEST .. " letters, without the | sign.")
            return
        end
        local h = Sheet.current(GetPlayerId(p))
        if not h then
            waiting[GetPlayerId(p)] = name
            Notice.tell(p, "Your hero will be called " .. name .. ".")
            return
        end
        if h.owner ~= p then return end
        local before = Names.of(h.unit)
        Names.set(h.unit, name)
        game.say(before .. " is now called " .. name .. ".")
        Save.now()
    end

    function Names.start(context)
        game = context
        local t = CreateTrigger()
        for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(t, p, "-name ", false) end
        TriggerAddAction(t, typed)
    end
end
