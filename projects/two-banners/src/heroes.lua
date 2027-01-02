
-- Choosing a hero, rage and stamina, falling and rising again, and the camera.
Heroes = {}
do
    local TICK = 0.1
    local DISTANCE = 1650
    local dialogs, locked, following = {}, {}, {}

    local function capital(side)
        local p = LAYOUT.places[side == 1 and "Highcrown" or "Gorehold"]
        return p[1], p[2] - 512
    end

    local function create(p, kit)
        local id = GetPlayerId(p)
        local old = Game.byPlayer[id]
        local level, xp = 1, 0
        if old then
            level, xp = GetHeroLevel(old.unit), GetHeroXP(old.unit)
            Game.heroes[old.unit] = nil
            Spells.dismiss(old.unit)
            RemoveUnit(old.unit)
        end
        local x, y = capital(kit.side)
        local u = CreateUnit(p, FourCC(kit.unit), x + GetRandomReal(-150, 150), y, 270)
        BlzSetUnitName(u, kit.name)
        if kit.speed then SetUnitMoveSpeed(u, kit.speed) end
        if xp > 0 then SetHeroXP(u, xp, false) end
        for _, s in ipairs(kit.spells) do
            if s.level == 1 then
                UnitAddAbility(u, FourCC(s.id))
                UnitMakeAbilityPermanent(u, true, FourCC(s.id))
            end
        end
        local h = { unit = u, kit = kit, owner = p, spentAt = 10, foughtAt = 10, value = 0, level = level }
        if kit.resource == "rage" then
            BlzSetUnitMaxMana(u, 100)
            SetUnitState(u, UNIT_STATE_MANA, 0)
        elseif kit.resource == "stamina" then
            BlzSetUnitMaxMana(u, 100)
            SetUnitState(u, UNIT_STATE_MANA, 100)
            h.value = 100
        else
            SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MAX_MANA))
        end
        Game.heroes[u], Game.byPlayer[id] = h, h
        if GetLocalPlayer() == p then
            ClearSelection()
            SelectUnit(u, true)
            SetCameraPosition(x, y)
        end
        local words = { mana = "mana", rage = "rage, which builds as you fight", stamina = "stamina, which returns faster while you hold back" }
        T.tell(p, "You are the |cffffcc00" .. kit.name .. "|r. Spells are on Q, W and E and use " .. words[kit.resource] .. ".")
        Quests.greet(p)
    end

    local function choose(p)
        local id = GetPlayerId(p)
        local d, buttons = DialogCreate(), {}
        local t = CreateTrigger()
        TriggerRegisterDialogEvent(t, d)
        DialogSetMessage(d, T.side(p) == 1 and "Fight for the Alliance" or "Fight for the Horde")
        for _, kit in ipairs(KITS) do
            if kit.side == T.side(p) then buttons[DialogAddButton(d, kit.name, 0)] = kit end
        end
        TriggerAddAction(t, function() create(p, buttons[GetClickedButton()]) end)
        DialogDisplay(p, d, true)
        dialogs[id] = d
    end

    -- called for every weapon hit that lands
    function Heroes.blow(attacker, target)
        local a, b = Game.heroes[attacker], Game.heroes[target]
        if a then
            a.foughtAt = 0
            if a.kit.resource == "rage" then a.value = math.min(100, a.value + 5) end
        end
        if b then
            b.foughtAt = 0
            if b.kit.resource == "rage" then b.value = math.min(100, b.value + 8) end
        end
    end

    local function resources(h)
        h.spentAt, h.foughtAt = h.spentAt + TICK, h.foughtAt + TICK
        if h.kit.resource == "mana" then return end
        local u = h.unit
        local now = GetUnitState(u, UNIT_STATE_MANA)
        BlzSetUnitMaxMana(u, 100)
        -- a spell has taken its price; anything the game itself gave back is ignored
        if h.spentAt <= 0.25 and now < h.value then h.value = now end
        local gain
        if h.kit.resource == "rage" then
            gain = h.foughtAt < 6 and 3 or -5
        else
            gain = h.spentAt > 6 and 20 or h.spentAt > 3 and 10 or 5
        end
        h.value = math.max(0, math.min(100, h.value + gain * TICK))
        SetUnitState(u, UNIT_STATE_MANA, h.value)
    end

    local function learn(h)
        if h.four or GetHeroLevel(h.unit) < 4 then return end
        h.four = true
        local names = {}
        for _, s in ipairs(h.kit.spells) do
            if s.level == 4 then
                UnitAddAbility(h.unit, FourCC(s.id))
                UnitMakeAbilityPermanent(h.unit, true, FourCC(s.id))
                names[#names + 1] = s.name
            end
        end
        T.tell(h.owner, "Level 4: you learn |cffffcc00" .. names[1] .. "|r (R) and |cffffcc00" .. names[2] .. "|r (F).")
    end

    local function tick()
        for id = 0, 7 do
            local h = Game.byPlayer[id]
            if h and T.alive(h.unit) then
                learn(h)
                resources(h)
                if locked[id] and GetLocalPlayer() == Player(id) then
                    SetCameraTargetController(h.unit, 0, 0, false)
                    SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, DISTANCE, following[id] == h.unit and 0.2 or 0)
                    following[id] = h.unit
                end
            end
        end
    end

    -- wounds close quickly inside your own capital
    local function fountains()
        for _, h in pairs(Game.byPlayer) do
            local x, y = capital(h.kit.side)
            if T.alive(h.unit) and T.near(h.unit, x, y, 1200) then
                local u = h.unit
                SetWidgetLife(u, math.min(BlzGetUnitMaxHP(u), GetWidgetLife(u) + BlzGetUnitMaxHP(u) * 0.08))
                if h.kit.resource == "mana" then
                    SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MANA) + GetUnitState(u, UNIT_STATE_MAX_MANA) * 0.08)
                end
            end
        end
    end

    local function fallen()
        local h = Game.heroes[GetTriggerUnit()]
        if not h then return end
        local wait = 8 + 2 * GetHeroLevel(h.unit)
        local killer = GetKillingUnit()
        if killer and Game.heroes[killer] then
            T.tellSide(1, Game.heroes[killer].kit.name .. " has slain the " .. h.kit.name .. ".")
            T.tellSide(2, Game.heroes[killer].kit.name .. " has slain the " .. h.kit.name .. ".")
        end
        T.tell(h.owner, "You have fallen. You rise at your capital in " .. wait .. " seconds.")
        T.after(wait, function()
            if Game.heroes[h.unit] ~= h then return end
            local x, y = capital(h.kit.side)
            ReviveHero(h.unit, x, y, true)
            if h.kit.resource == "rage" then h.value = 0 elseif h.kit.resource == "stamina" then h.value = 100 end
            if GetLocalPlayer() == h.owner then SelectUnit(h.unit, true) end
        end)
    end

    local function chat(id)
        local p = Player(id)
        local function on(text, exact, fn)
            local t = CreateTrigger()
            TriggerRegisterPlayerChatEvent(t, p, text, exact)
            TriggerAddAction(t, fn)
        end
        local function toggle()
            locked[id] = not locked[id]
            if not locked[id] and GetLocalPlayer() == p then ResetToGameCamera(0.3) end
            T.tell(p, locked[id] and "Camera follows your hero." or "Camera is free. L to follow again.")
        end
        locked[id] = true
        on("-camera", true, toggle)
        local key = CreateTrigger()
        BlzTriggerRegisterPlayerKeyEvent(key, p, OSKEY_L, 0, true)
        TriggerAddAction(key, toggle)
        -- for testing: -class 1 to 8, -level n, -go place
        on("-class ", false, function()
            local kit = KITS[S2I(SubString(GetEventPlayerChatString(), 7, 9))]
            if kit then create(p, kit) end
        end)
        on("-level ", false, function()
            local h = Game.byPlayer[id]
            if h then SetHeroLevel(h.unit, math.min(5, S2I(SubString(GetEventPlayerChatString(), 7, 9))), true) end
        end)
        on("-go ", false, function()
            local h, want = Game.byPlayer[id], StringCase(SubString(GetEventPlayerChatString(), 4, 40), false)
            if not h then return end
            if SubString(want, 0, 5) == "camp " then
                local c = LAYOUT.camps[S2I(SubString(want, 5, 9))]
                if c then SetUnitPosition(h.unit, c.x, c.y - 500) end
            end
            for name, at in pairs(LAYOUT.places) do
                if StringCase(name, false) == want then SetUnitPosition(h.unit, at[1], at[2] - 300) end
            end
        end)
    end

    function Heroes.start()
        local t = CreateTrigger()
        for id = 0, 7 do
            local p = Player(id)
            TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_DEATH, nil)
            if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(p) == MAP_CONTROL_USER then
                chat(id)
                choose(p)
            end
        end
        TriggerAddAction(t, fallen)
        TimerStart(CreateTimer(), TICK, true, tick)
        TimerStart(CreateTimer(), 1, true, fountains)
    end
end
