    -- ---------------- class choice
    local CLASSES = {
        { "Paladin (tank and healer)", "Hpal" },
        { "Archmage (ranged caster)", "Hamg" },
        { "Mountain King (brawler)", "Hmkg" },
        { "Blademaster (duelist)", "Obla" },
    }

    local function choose(p, id)
        local slot = GetPlayerId(p)
        if heroes[slot] then return end
        local hero = CreateUnit(p, FourCC(id), -300 + 200 * slot, -3900, 270)
        heroes[slot] = hero
        SetHeroLevel(hero, 3, false)
        if GetLocalPlayer() == p then
            PanCameraToTimed(0, -4200, 0)
            ClearSelection()
            SelectUnit(hero, true)
        end
        waiting = waiting - 1
        if waiting == 0 then
            phase, countdown = "prep", 60
            say("Stormwind Siege v{VERSION}. Defend the city! The first wave arrives in 60 seconds (-ready to start).")
            pickFronts()
        else
            DisplayTimedTextToPlayer(p, 0, 0, 30, "Waiting for the other players to choose.")
        end
    end

    local function askClass(p)
        local dialog, trigger, buttons = DialogCreate(), CreateTrigger(), {}
        DialogSetMessage(dialog, "Choose your class")
        for i, class in ipairs(CLASSES) do buttons[i] = DialogAddButton(dialog, class[1], 0) end
        TriggerRegisterDialogEvent(trigger, dialog)
        TriggerAddAction(trigger, function()
            for i, class in ipairs(CLASSES) do
                if GetClickedButton() == buttons[i] then choose(p, class[2]) end
            end
        end)
        DialogDisplay(p, dialog, true)
        local timer = CreateTimer()
        TimerStart(timer, 60, false, function()
            DestroyTimer(timer)
            if not heroes[GetPlayerId(p)] then
                DialogDisplay(p, dialog, false)
                choose(p, "Hpal")
            end
        end)
    end

    local function setup()
        guard, militia, undead = Player(8), Player(9), Player(11)
        for i = 0, 3 do
            local p = Player(i)
            if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING
                and GetPlayerController(p) == MAP_CONTROL_USER then
                players[#players + 1] = p
            end
        end
        waiting = #players
        troops, enemies = CreateGroup(), CreateGroup()
        FogEnable(false)
        FogMaskEnable(false)
        SetPlayerName(guard, "City Guard")
        SetPlayerName(undead, "The Scourge")
        SetPlayerName(militia, "City Militia")
        SetPlayerColor(militia, PLAYER_COLOR_LIGHT_BLUE)
        SetPlayerAllianceStateBJ(guard, militia, bj_ALLIANCE_ALLIED_VISION)
        SetPlayerAllianceStateBJ(militia, guard, bj_ALLIANCE_ALLIED_VISION)
        SetPlayerColor(guard, PLAYER_COLOR_BLUE)
        for _, p in ipairs(players) do
            SetPlayerAllianceStateBJ(p, guard, bj_ALLIANCE_ALLIED_VISION)
            SetPlayerAllianceStateBJ(p, militia, bj_ALLIANCE_ALLIED_VISION)
            SetPlayerAllianceStateBJ(militia, p, bj_ALLIANCE_ALLIED_VISION)
            SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, 0)
            SetPlayerAllianceStateBJ(guard, p, bj_ALLIANCE_ALLIED_ADVUNITS)
            SetPlayerState(p, PLAYER_STATE_RESOURCE_LUMBER, 100000)
            for _, q in ipairs(players) do
                if p ~= q then SetPlayerAllianceStateBJ(p, q, bj_ALLIANCE_ALLIED_VISION) end
            end
        end
        for _, id in ipairs({ "hpea", "hfoo", "hrif", "hkni", "hgyr", "hmtm", "hmtt",
                              "hmpr", "hsor", "hspt", "hcas" }) do
            SetPlayerTechMaxAllowed(guard, FourCC(id), 0)
        end
        SetPlayerState(guard, PLAYER_STATE_RESOURCE_LUMBER, 100000)
        SetPlayerState(guard, PLAYER_STATE_RESOURCE_FOOD_CAP, 200)
        SetPlayerState(guard, PLAYER_STATE_RESOURCE_GOLD, 500)
        syncGold()
        TimerStart(CreateTimer(), 0.25, true, syncGold)
        vendors()
        raiseTown()

        EnumDestructablesInRect(GetWorldBounds(), nil, function()
            addGate(GetEnumDestructable())
        end)

        for _, spot in ipairs(TOWER_SPOTS) do towers[#towers + 1] = { x = spot[1], y = spot[2] } end
        raiseTowers()
        addBuilding("mill", "hlum", "lumber mill", -960, -2208)
        addBuilding("keep", "hkee", "keep", 0, 4608)
        addBuilding("smith", "hbla", "blacksmith", 2688, 2688)
        addBuilding("church", "hars", "church", -2688, 1664)
        addBuilding("workshop", "harm", "workshop", 960, -2800)
        addBuilding("west", "hbar", "west barracks", -960, -4544, true)
        addBuilding("east", "hbar", "east barracks", 960, -4544, true)
        addBuilding("upper", "hbar", "upper barracks", -192, 1536, true)
        addBuilding("royal", "hbar", "royal barracks", 768, 3712, true)

        -- { inside pad, arrive outside, return pad, arrive inside }
        for _, p in ipairs({
            { -512, -4960, 256, -6900, -256, -7100, -512, -4700 },     -- south
            { -5560, -2208, -6440, -2600, -6440, -1150, -5300, -2208 },-- harbour
            { 5560, -928, 6900, -900, 6900, -250, 5300, -928 },        -- east
        }) do
            portal(p[1], p[2], p[3], p[4], "Portal: outside")
            portal(p[5], p[6], p[7], p[8], "Portal: city")
        end
        portal(1216, 128, 1216, 1344, "Portal: upper city")
        portal(1216, 1088, 1216, -128, "Portal: lower city")
        portal(-1600, 2496, -1344, 3776, "Portal: citadel")
        portal(-1344, 3520, -1600, 2240, "Portal: upper city")

        local death = CreateTrigger()
        TriggerRegisterAnyUnitEventBJ(death, EVENT_PLAYER_UNIT_DEATH)
        TriggerAddAction(death, onDeath)
        -- testing aid: -wave 5 makes wave 5 the next one
        local skip = CreateTrigger()
        for _, p in ipairs(players) do TriggerRegisterPlayerChatEvent(skip, p, "-wave ", false) end
        TriggerAddAction(skip, function()
            local n = tonumber(string.sub(GetEventPlayerChatString(), 7))
            if phase == "prep" and n and WAVES[n] then
                wave = math.floor(n) - 1
                say("Next wave set to " .. math.floor(n) .. ".")
                pickFronts()
            end
        end)
        onChat("-ready", function() if phase == "prep" then countdown = 0 end end)
        onChat("-repair", function()
            if phase ~= "prep" then say("You can only repair between waves.")
            elseif gold() < REPAIR_COST then say("Repairs cost " .. REPAIR_COST .. " gold.")
            else
                addGold(-REPAIR_COST)
                for _, g in ipairs(gates) do
                    DestructableRestoreLife(g.gate, GATE_HP, true)
                    ModifyGateBJ(bj_GATEOPERATION_CLOSE, g.gate)
                    g.open, g.hp = false, GATE_HP
                    label(g)
                end
                breached, fallenInner = false, {}
                say("Gates repaired.")
            end
        end)
        TimerStart(CreateTimer(), 1, true, tick)
        for _, p in ipairs(players) do askClass(p) end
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
