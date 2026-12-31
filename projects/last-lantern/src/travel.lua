-- Villages: a waystone statue to travel between them, the way home, and somewhere to spend gold on
-- hired hands, supplies and sealed chests. Walk up to open the window.
Travel = {}
do
    local TICK, REACH, VILLAGE, MOST = 0.5, 230, 900, 3
    local CALL = 1500                           -- an ordered soldier stays put until their hero is this far off
    local STATUE = "Doodads\\Cityscape\\Props\\City_Statue\\City_Statue.mdl"
    local FLASH = "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdl"

    -- stone: where the statue stands, from the village centre. camp: where the sellers stand.
    local VILLAGES = {
        { place = "camp", name = "Emberwatch", stone = { 1600, -584 }, camp = { -300, -780 } },
        { place = "landing", name = "Ferry Landing", stone = { 440, 796 }, camp = { -580, -200 },
            hire = { { "earc", "Archer", 400 }, { "edry", "Dryad", 900 } } },
        { place = "castle", name = "Emberfast", stone = { -568, 2312 }, camp = { -600, 500 },
            hire = { { "hfoo", "Footman", 350 }, { "hrif", "Rifleman", 500 }, { "hkni", "Knight", 1200 },
                { "hmpr", "Priest", 700 } } },
        { place = "cairncross", name = "Cairn Cross", stone = { -732, 760 }, camp = { -530, -350 },
            hire = { { "ohun", "Headhunter", 500 }, { "ogru", "Grunt", 600 }, { "otau", "Tauren", 1800 } } },
        { place = "greyfold", name = "Greyfold", stone = { 508, 848 }, camp = { 380, -260 },
            hire = { { "hsor", "Sorceress", 700 }, { "edoc", "Druid of the Claw", 1400 } } },
        { place = "wickmere", name = "Wickmere", stone = { -552, 1544 }, camp = { 700, -330 },
            hire = { { "nass", "Assassin", 800 }, { "hmpr", "Priest", 700 } } },
    }
    local DEFAULT_HIRE = { { "hfoo", "Footman", 350 }, { "hrif", "Rifleman", 500 } }
    local SUPPLIES = { { "health", "Healing Draught", 120 }, { "mana", "Mana Draught", 120 },
        { "scroll", "Scroll of Homecoming", 250 } }
    local CHEST, PLAIN = 1500, 300

    local game
    local windows, hired = {}, {}
    local ordering = false                      -- true while the map itself gives a soldier an order
    local attuned = {}

    local function alive(u) return GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405 end

    local function at(v)
        local p = game.places[v.place]
        return p[1], p[2]
    end

    local function stoneAt(v)
        local x, y = at(v)
        return x + v.stone[1], y + v.stone[2]
    end

    local function gold(p) return GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) end

    local function spend(p, cost)
        if gold(p) < cost then
            Notice.tell(p, "That costs " .. cost .. " gold.")
            return false
        end
        SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, gold(p) - cost)
        return true
    end

    local function move(h, x, y)
        DestroyEffect(AddSpecialEffect(FLASH, GetUnitX(h.unit), GetUnitY(h.unit)))
        -- the Spirit Flame stays with those who are left in the fog
        if #game.party > 1 then game.dropLantern(h) end
        SetUnitPosition(h.unit, x, y)
        IssueImmediateOrder(h.unit, "stop")
        DestroyEffect(AddSpecialEffect(FLASH, x, y))
        if GetLocalPlayer() == h.owner then PanCameraToTimed(x, y, 0) end
    end

    -- the Scroll of Homecoming; false keeps the scroll
    function Travel.home(h)
        if h.dead then return false end
        local v = h.home or VILLAGES[1]
        local x, y = stoneAt(v)
        move(h, x, y - 150)
        Notice.tell(h.owner, "Home to " .. v.name .. ".")
        return true
    end

    -- ---- hired hands
    local function count(p)
        local n = 0
        for _, m in ipairs(hired) do
            if m.owner == p and alive(m.unit) then n = n + 1 end
        end
        return n
    end

    local function hire(p, v, offer)
        local h = Sheet.current(GetPlayerId(p))
        if not h or h.dead then return end
        if count(p) >= MOST then Notice.tell(p, "No more than " .. MOST .. " will follow you.") return end
        if not spend(p, offer[3]) then return end
        local x, y = at(v)
        local u = CreateUnit(p, FourCC(offer[1]), x + v.camp[1], y + v.camp[2], 270)
        local grow = 1 + 0.12 * math.max(0, Scale.level() - 3)
        BlzSetUnitMaxHP(u, math.floor(BlzGetUnitMaxHP(u) * grow))
        SetWidgetLife(u, BlzGetUnitMaxHP(u))
        BlzSetUnitBaseDamage(u, math.floor(BlzGetUnitBaseDamage(u, 0) * grow), 0)
        SetUnitUseFood(u, false)
        BlzSetUnitName(u, offer[2] .. " of " .. GetPlayerName(p))
        hired[#hired + 1] = { unit = u, owner = p }
        game.say(offer[2] .. " hired. They follow " .. Names.of(h.unit) .. " and take your orders.")
    end

    local function hero(p)
        local h = Sheet.current(GetPlayerId(p))
        if h and not h.dead then return h end
        for _, o in ipairs(game.party) do
            if o.owner == p and not o.dead then return o end
        end
        return nil
    end

    function Travel.hired(u)
        for _, m in ipairs(hired) do
            if m.unit == u then return true end
        end
        return false
    end

    -- a leaver's soldiers pass on with their heroes
    function Travel.left(gone, heir)
        for _, m in ipairs(hired) do
            if m.owner == gone then
                m.owner = heir
                SetUnitOwner(m.unit, heir, true)
            end
        end
    end

    -- what a player orders; a soldier's own casting does not count
    local COMMANDS = { "smart", "move", "attack", "patrol", "stop", "holdposition" }

    local function ordered()
        if ordering then return end
        local given, mine = GetIssuedOrderId(), false
        for _, o in ipairs(COMMANDS) do
            if given == OrderId(o) then mine = true end
        end
        if not mine then return end
        local u = GetTriggerUnit()
        for _, m in ipairs(hired) do
            if m.unit == u then m.told = true end
        end
    end

    local function send(u, order, x, y)
        ordering = true
        IssuePointOrder(u, order, x, y)
        ordering = false
    end

    local function follow()
        for i = #hired, 1, -1 do
            local m = hired[i]
            if not alive(m.unit) then
                table.remove(hired, i)
            else
                local h = hero(m.owner)
                if h then
                    local hx, hy = GetUnitX(h.unit), GetUnitY(h.unit)
                    local dx, dy = GetUnitX(m.unit) - hx, GetUnitY(m.unit) - hy
                    local far = dx * dx + dy * dy
                    local order = GetUnitCurrentOrder(m.unit)
                    if far > CALL * CALL then m.told = false end
                    if far > 2200 * 2200 then SetUnitPosition(m.unit, hx - 120, hy - 120)
                    elseif m.told then
                        -- left to the player's own order
                    elseif far > 750 * 750 then send(m.unit, "move", hx, hy)
                    elseif far > 250 * 250 and order ~= OrderId("attack") then send(m.unit, "attack", hx, hy) end
                end
            end
        end
    end

    -- ---- the window
    local ROWS = 9

    local function close(w)
        w.kind, w.village = nil, nil
        BlzFrameSetVisible(w.panel, false)
    end

    local function choices(p, kind, v)
        local list = {}
        if kind == "stone" then
            for _, o in ipairs(VILLAGES) do
                if o ~= v and attuned[o.place] then
                    list[#list + 1] = { "Travel to " .. o.name, function()
                        local h = hero(p)
                        if not h then return end
                        local x, y = stoneAt(o)
                        move(h, x, y - 150)
                        h.home = o
                    end }
                end
            end
        else
            for _, offer in ipairs(v.hire or DEFAULT_HIRE) do
                list[#list + 1] = { "Hire " .. offer[2] .. "  " .. offer[3], function() hire(p, v, offer) end }
            end
            for _, s in ipairs(SUPPLIES) do
                list[#list + 1] = { s[2] .. "  " .. s[3], function()
                    local h = hero(p)
                    if h and spend(p, s[3]) then Gear.supply(h, s[1], 1) end
                end }
            end
            list[#list + 1] = { "Plain gear  " .. PLAIN, function()
                local h = hero(p)
                if h and spend(p, PLAIN) then
                    local e = Gear.roll(h, 1)
                    e.rarity, e.affix = 1, ""
                    Gear.give(h, e)
                end
            end }
            list[#list + 1] = { "Sealed chest  " .. CHEST, function()
                local h = hero(p)
                if h and spend(p, CHEST) then
                    Gear.give(h, Gear.roll(h, GetRandomInt(1, 100) <= 20 and 4 or 3))
                end
            end }
        end
        return list
    end

    local function show(w, p, kind, v)
        w.kind, w.village, w.list = kind, v, choices(p, kind, v)
        BlzFrameSetText(w.title, "|cffffcc00" .. v.name .. (kind == "stone" and " waystone" or " traders") .. "|r"
            .. ((kind == "stone" and #w.list == 0) and "|nNo other village is attuned yet." or ""))
        for i = 1, ROWS do
            local c = w.list[i]
            BlzFrameSetVisible(w.buttons[i], c ~= nil)
            if c then BlzFrameSetText(w.buttons[i], c[1]) end
        end
        BlzFrameSetSize(w.panel, 0.27, 0.11 + math.max(1, #w.list) * 0.032)
        BlzFrameSetVisible(w.panel, GetLocalPlayer() == p and not Cinema.running)
    end

    local function makeWindow(p)
        local w = { buttons = {}, shut = false }
        w.panel = Sheet.panel(0.27, 0.30)
        w.title = Sheet.text(w.panel, 0.03, 0.025, 0.21, "")
        for i = 1, ROWS do
            local b = Sheet.button(w.panel, 0.21, 0.03, "", function(who)
                if who == p and w.list and w.list[i] then w.list[i][2]() end
            end)
            BlzFrameSetPoint(b, FRAMEPOINT_TOPLEFT, w.panel, FRAMEPOINT_TOPLEFT, 0.03, -0.062 - (i - 1) * 0.032)
            w.buttons[i] = b
        end
        local shut = Sheet.button(w.panel, 0.09, 0.028, "Close", function(who)
            if who == p then BlzFrameSetVisible(w.panel, false) end
        end)
        BlzFrameSetPoint(shut, FRAMEPOINT_BOTTOM, w.panel, FRAMEPOINT_BOTTOM, 0, 0.018)
        BlzFrameSetVisible(w.panel, false)
        windows[GetPlayerId(p)] = w
    end

    local function attune(v, quiet)
        if attuned[v.place] then return end
        attuned[v.place] = true
        if not quiet then game.say("|cffffcc00The " .. v.name .. " waystone wakes. You can travel here from any other.|r") end
    end

    local function tick()
        if Cinema.running then return end
        follow()
        for _, h in ipairs(game.party) do
            if not h.dead then
                for _, v in ipairs(VILLAGES) do
                    local x, y = at(v)
                    local sx, sy = stoneAt(v)
                    if game.near(GetUnitX(h.unit), GetUnitY(h.unit), x, y, VILLAGE)
                        or game.near(GetUnitX(h.unit), GetUnitY(h.unit), sx, sy, REACH) then
                        h.home = v
                        attune(v)
                    end
                end
            end
        end
        -- the window opens on arriving, and again only after walking away
        for _, p in ipairs(game.players) do
            local w = windows[GetPlayerId(p)]
            local kind, village = nil, nil
            for _, h in ipairs(game.party) do
                if h.owner == p and not h.dead then
                    local x, y = GetUnitX(h.unit), GetUnitY(h.unit)
                    for _, v in ipairs(VILLAGES) do
                        local sx, sy = stoneAt(v)
                        local cx, cy = at(v)
                        if game.near(x, y, sx, sy, REACH) then kind, village = "stone", v
                        elseif game.near(x, y, cx + v.camp[1], cy + v.camp[2], REACH) then kind, village = "camp", v end
                    end
                end
            end
            if kind and (w.kind ~= kind or w.village ~= village) then show(w, p, kind, village)
            elseif not kind and w.kind then close(w) end
        end
    end

    function Travel.hide()
        for _, w in pairs(windows) do BlzFrameSetVisible(w.panel, false) end
    end

    function Travel.pack()
        local list = {}
        for _, v in ipairs(VILLAGES) do
            if attuned[v.place] then list[#list + 1] = v.place end
        end
        return list
    end

    function Travel.restore(set)
        for _, v in ipairs(VILLAGES) do
            if set["way." .. v.place] then attune(v, true) end
        end
    end

    function Travel.start(context)
        game = context
        local orders = CreateTrigger()
        for _, p in ipairs(game.players) do
            TriggerRegisterPlayerUnitEvent(orders, p, EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, nil)
            TriggerRegisterPlayerUnitEvent(orders, p, EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, nil)
            TriggerRegisterPlayerUnitEvent(orders, p, EVENT_PLAYER_UNIT_ISSUED_ORDER, nil)
            makeWindow(p)
        end
        TriggerAddAction(orders, ordered)
        for _, v in ipairs(VILLAGES) do
            local x, y = stoneAt(v)
            local e = AddSpecialEffect(STATUE, x, y)
            BlzSetSpecialEffectScale(e, 0.9)
            BlzSetSpecialEffectYaw(e, 4.712)
            game.label(x, y + 40, "|cff80d0ffWaystone|r")
            game.standingTorch(x - 128, y - 160)
            game.standingTorch(x + 128, y - 160)
            local cx, cy = at(v)
            local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("nvil"), cx + v.camp[1], cy + v.camp[2], 270)
            SetUnitInvulnerable(u, true)
            BlzSetUnitName(u, v.name .. " Quartermaster")
            game.label(cx + v.camp[1], cy + v.camp[2] + 110, "|cffffcc00Traders|r")
        end
        TimerStart(CreateTimer(), TICK, true, tick)
    end
end
