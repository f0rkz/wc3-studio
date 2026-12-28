    -- ---------------- vendors (heroes buy here and sell loot here)
    local function vendors()
        -- blank buildings given a shop ability: a goblin merchant's own goods cannot be removed
        local function vendor(x, y, text, items)
            floating(text, x, y)
            local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("ngwr"), x, y, 270)
            BlzSetUnitSkin(u, FourCC("ngme"))
            BlzSetUnitName(u, text)
            SetUnitInvulnerable(u, true)
            for _, ability in ipairs({ "Aneu", "Asid", "Apit" }) do UnitAddAbility(u, FourCC(ability)) end
            SetItemTypeSlots(u, 11)
            for _, id in ipairs(items) do AddItemToStock(u, FourCC(id), 1, 1) end
        end
        vendor(-480, -1000, "Quartermaster", { "phea", "pman", "pnvl", "shea", "sman", "spro", "stwp", "pinv" })
        vendor(480, -1000, "Armorer", { "rat9", "rde4", "rlif", "brac", "ciri", "bgst", "belv", "rwiz", "evtl" })
    end

    local function frontNames()
        local names = {}
        for i, f in ipairs(fronts) do names[i] = SIDES[f].name end
        return table.concat(names, " and ")
    end

    local function pickFronts()
        local open = { 1, 2, 3 }
        fronts = {}
        for _ = 1, WAVE_FRONTS[wave + 1] do
            local f = table.remove(open, GetRandomInt(1, #open))
            fronts[#fronts + 1] = f
            PingMinimap(SIDES[f].gate.x, SIDES[f].gate.y, 8)
        end
        say("|cffff8000Scouts: the next attack comes from the " .. frontNames() .. "!|r")
    end

    local function startWave()
        wave, phase, spawnClock = wave + 1, "fight", 0
        local queue = {}
        local strength = 0.5 + 0.3 * #players    -- more heroes, more undead
        for _, entry in ipairs(WAVES[wave]) do
            local count = math.floor(entry[2] * strength + 0.5)
            for _ = 1, count do queue[#queue + 1] = entry[1] end
        end
        queue[#queue + 1] = WAVES[wave].boss
        if WAVES[wave].major then queue[#queue + 1] = WAVES[wave].major end
        pending = #queue
        bosses = {}
        local nextIndex, timer = 1, CreateTimer()
        TimerStart(timer, 1.5, true, function()
            for _ = 1, 4 do
                if nextIndex <= #queue then
                    local entry = queue[nextIndex]
                    -- troops split between the attacked gates; the major boss leads the first
                    local front = fronts[math.fmod(nextIndex, #fronts) + 1]
                    if type(entry) == "string" then
                        local u = spawnEnemy(entry, front)
                        if math.fmod(nextIndex, 3) == 0 then      -- every third one is a raider
                            raiders[GetHandleId(u)] = {}
                            enemyState[GetHandleId(u)] = nil
                            orderEnemy(u, {})
                        end
                    else
                        local major = entry == WAVES[wave].major
                        spawnBoss(entry, major, major and fronts[1] or fronts[#fronts])
                    end
                    nextIndex, pending = nextIndex + 1, pending - 1
                end
            end
            if nextIndex > #queue then DestroyTimer(timer) end
        end)
        say("|cffff4040Wave " .. wave .. " of " .. #WAVES .. " is marching on the " .. frontNames() .. "!|r")
        raidTarget = pickRaidTarget(SIDES[fronts[1]].gate)
        if raidTarget then
            say("|cffff8000Raiders are making for the " .. raidTarget.name .. "!|r")
            PingMinimap(raidTarget.cx, raidTarget.cy, 8)
        end
        spawnAll()
    end

    local function endWave()
        if wave >= #WAVES then
            phase = "over"
            for _, p in ipairs(players) do CustomVictoryBJ(p, true, true) end
            return
        end
        phase, countdown = "prep", 60
        raiseTowers()
        local held = 0
        for _, d in ipairs(DISTRICTS) do
            if not d.overrun then held = held + 1 end
        end
        addGold(50 + 25 * held)
        promote()
        orderTroops()
        say("Wave cleared. " .. CountUnitsInGroup(troops)
            .. " troops survived and grew stronger. Next wave in 60 seconds (-ready to start).")
        pickFronts()
    end

    local function tick()
        if phase == "prep" then
            countdown = countdown - 1
            if countdown <= 0 then startWave() end
        elseif phase == "fight" then
            spawnClock = spawnClock + 1
            if math.fmod(spawnClock, SPAWN_EVERY) == 0 then spawnAll() end
            local fallen
            for _, side in ipairs(SIDES) do
                if not standing(side.gate) and not side.gate.open then fallen = side.name end
            end
            if not breached and fallen then
                breached = true
                say("|cffff4040A gate has fallen: " .. fallen .. "!|r The upper barracks is mustering.")
                spawnAll()
            end
            wardens()
            orderEnemies()
            bossPowers()
            if pending == 0 and CountUnitsInGroup(enemies) == 0 then endWave() end
        end
        beat = beat + 1
        if phase ~= "over" and phase ~= "pick" then townTick() end
        if phase ~= "over" and math.fmod(beat, 2) == 0 then orderTroops() end
        syncUpgrades()
        for _, g in ipairs(gates) do label(g) end
    end

    local function onDeath()
        local u = GetTriggerUnit()
        if IsUnitInGroup(u, holdouts) then
            GroupRemoveUnit(holdouts, u)
            addGold(8)
            lootFrom(u)
        elseif IsUnitInGroup(u, citizens) then
            GroupRemoveUnit(citizens, u)
        elseif GetOwningPlayer(u) == townsfolk then
            for _, h in ipairs(homeList) do
                if h.unit == u then homesLeft = homesLeft - 1 end
            end
        elseif IsUnitInGroup(u, enemies) then
            GroupRemoveUnit(enemies, u)
            enemyState[GetHandleId(u)] = nil
            raiders[GetHandleId(u)] = nil
            stalled[GetHandleId(u)] = nil
            lootFrom(u)
            local boss = bossOf(u)
            if boss then
                addGold(boss.major and 500 or 60 + 15 * wave)
                say(boss.name .. " has been slain!")
            else
                addGold(8)
            end
        elseif IsUnitInGroup(u, troops) then
            GroupRemoveUnit(troops, u)
            rank[GetHandleId(u)] = nil
        elseif heroOfUnit(u) then
            local timer = CreateTimer()
            TimerStart(timer, 10, false, function()
                DestroyTimer(timer)
                ReviveHero(u, 0, -3900, true)
                local owner = GetOwningPlayer(u)
                if GetLocalPlayer() == owner then
                    PanCameraToTimed(GetUnitX(u), GetUnitY(u), 0.3)
                    ClearSelection()
                    SelectUnit(u, true)
                end
            end)
        else
            for _, b in ipairs(buildings) do
                if u == b.unit then
                    if b.key == "keep" then
                        phase = "over"
                        for _, p in ipairs(players) do CustomDefeatBJ(p, "The keep has fallen.") end
                    else
                        if b.key == "smith" then loseUpgrades() end
                        b.pad = circle(b.x, b.y)
                        say("|cffff4040The " .. b.name .. " has been destroyed!|r")
                    end
                end
            end
        end
    end

    local function onChat(message, action)
        local t = CreateTrigger()
        for _, p in ipairs(players) do TriggerRegisterPlayerChatEvent(t, p, message, true) end
        TriggerAddAction(t, action)
    end

