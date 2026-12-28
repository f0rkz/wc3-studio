    -- ---------------- the town: homes, citizens and districts
    -- { x, y, building, doorstep x, doorstep y }; written by the map generator
    local HOMES = {
        {-320,-4384,"ncbb",-130,-4384}, {-320,-3424,"ncbb",-130,-3424}, {-320,-3104,"ncbb",-130,-3104}, {-320,-2400,"ncba",-130,-2400},
        {-320,-2080,"ncba",-130,-2080}, {320,-4320,"ncba",130,-4320}, {320,-3424,"ncba",130,-3424}, {320,-3104,"ncba",130,-3104},
        {320,-2400,"ncba",130,-2400}, {320,-2080,"ncba",130,-2080}, {-5440,-928,"ncb5",-5440,-738}, {-5120,-928,"ncb5",-5120,-738},
        {-4416,-928,"ncb5",-4416,-738}, {-3584,-928,"ncb5",-3584,-738}, {-3264,-928,"ncb5",-3264,-738}, {-1312,-928,"ncb5",-1312,-738},
        {-992,-928,"ncb5",-992,-738}, {864,-928,"ncb5",864,-738}, {1184,-928,"ncb5",1184,-738}, {3040,-928,"ncb3",3040,-738},
        {3360,-928,"ncb3",3360,-738}, {4352,-928,"ncb3",4352,-738}, {4672,-928,"ncb3",4672,-738}, {4992,-928,"ncb3",4992,-738},
        {-5440,-288,"ncb5",-5440,-478}, {-5120,-288,"ncb5",-5120,-478}, {-4416,-288,"ncb5",-4416,-478}, {-3584,-288,"ncb5",-3584,-478},
        {-3264,-288,"ncb5",-3264,-478}, {-1312,-288,"ncb4",-1312,-478}, {-992,-288,"ncb4",-992,-478}, {640,-288,"ncb4",640,-478},
        {960,-288,"ncb4",960,-478}, {1280,-288,"ncb4",1280,-478}, {3040,-288,"ncb4",3040,-478}, {3360,-288,"ncb4",3360,-478},
        {4352,-288,"ncb4",4352,-478}, {4672,-288,"ncb4",4672,-478}, {-5540,-4128,"ncb5",-5540,-3938}, {-5220,-4128,"ncb5",-5220,-3938},
        {-4516,-4128,"ncb5",-4516,-3938}, {-3588,-4128,"ncb5",-3588,-3938}, {-3268,-4128,"ncb5",-3268,-3938}, {-1316,-4128,"ncb4",-1316,-3938},
        {-996,-4128,"ncb4",-996,-3938}, {604,-4128,"ncb5",604,-3938}, {924,-4128,"ncb5",924,-3938}, {1244,-4128,"ncb5",1244,-3938},
        {3036,-4128,"ncb4",3036,-3938}, {3356,-4128,"ncb4",3356,-3938}, {4348,-4128,"ncb3",4348,-3938}, {4668,-4128,"ncb3",4668,-3938},
        {4988,-4128,"ncb3",4988,-3938}, {-5540,-3488,"ncb5",-5540,-3678}, {-5220,-3488,"ncb5",-5220,-3678}, {-4900,-3488,"ncb5",-4900,-3678},
        {-3588,-3488,"ncb5",-3588,-3678}, {-3268,-3488,"ncb5",-3268,-3678}, {-1316,-3488,"ncb5",-1316,-3678}, {-996,-3488,"ncb5",-996,-3678},
        {-676,-3488,"ncb5",-676,-3678}, {604,-3488,"ncb4",604,-3678}, {924,-3488,"ncb4",924,-3678}, {1244,-3488,"ncb4",1244,-3678},
        {3036,-3488,"ncb3",3036,-3678}, {3356,-3488,"ncb3",3356,-3678}, {4348,-3488,"ncb4",4348,-3678}, {4668,-3488,"ncb4",4668,-3678},
        {4988,-3488,"ncb4",4988,-3678}, {-5040,2880,"ncb5",-5040,3070}, {-4720,2880,"ncb5",-4720,3070}, {-5040,3520,"ncb5",-5040,3330},
        {-4720,3520,"ncb5",-4720,3330}, {-4400,3520,"ncb5",-4400,3330}, {4352,2880,"ncb3",4352,3070}, {4672,2880,"ncb3",4672,3070},
        {4992,2880,"ncb3",4992,3070}, {4352,3520,"ncb4",4352,3330}, {4672,3520,"ncb4",4672,3330}, {-4288,-4840,"ncbb",-4098,-4840},
        {-4288,-4520,"ncbb",-4098,-4520}, {-4288,-3432,"ncbb",-4098,-3432}, {-4288,-3112,"ncbb",-4098,-3112}, {-4288,-1800,"ncbb",-4098,-1800},
        {-4288,-1480,"ncbb",-4098,-1480}, {-4288,-8,"ncbb",-4098,-8}, {-4288,312,"ncbb",-4098,312}, {-4288,632,"ncbb",-4098,632},
        {-4288,1336,"ncbb",-4098,1336}, {-4288,1656,"ncbb",-4098,1656}, {-4288,1976,"ncbb",-4098,1976}, {-4288,2680,"ncb9",-4098,2680},
        {-4288,3800,"ncbb",-4098,3800}, {-4288,4120,"ncbb",-4098,4120}, {-3648,-4840,"ncbb",-3838,-4840}, {-3648,-4520,"ncbb",-3838,-4520},
        {-3648,-3208,"ncbb",-3838,-3208}, {-3648,-2888,"ncbb",-3838,-2888}, {-3648,-2568,"ncbb",-3838,-2568}, {-3648,-1864,"ncbb",-3838,-1864},
        {-3648,-1544,"ncbb",-3838,-1544}, {-3648,-8,"ncbb",-3838,-8}, {3648,-4640,"ncb9",3838,-4640}, {3648,-4320,"ncb9",3838,-4320},
        {3648,-3424,"ncb9",3838,-3424}, {3648,-3104,"ncb9",3838,-3104}, {3648,-2400,"ncba",3838,-2400}, {3648,-2080,"ncba",3838,-2080},
        {3648,-1376,"ncba",3838,-1376}, {3648,-1056,"ncba",3838,-1056}, {3648,-224,"ncb9",3838,-224}, {4288,-4640,"ncba",4098,-4640},
        {4288,-3232,"ncba",4098,-3232}, {4288,-2912,"ncba",4098,-2912}, {4288,-2208,"ncb9",4098,-2208}, {4288,-1888,"ncb9",4098,-1888},
        {4288,-1568,"ncb9",4098,-1568}, {4288,-32,"ncb9",4098,-32}, {4288,288,"ncb9",4098,288}, {4288,608,"ncb9",4098,608},
        {4288,1312,"ncba",4098,1312}, {4288,1632,"ncba",4098,1632}, {4288,2336,"ncba",4098,2336}, {4288,3776,"ncb9",4098,3776},
        {4288,4096,"ncb9",4098,4096}, {1536,1568,"ncba",1726,1568}, {1536,1888,"ncba",1726,1888}, {2176,1568,"ncba",1986,1568},
        {2176,1888,"ncba",1986,1888}, {-2272,1984,"ncb3",-2272,2174}, {-1952,1984,"ncb3",-1952,2174}, {-1248,1984,"ncb5",-1248,2174},
        {-928,1984,"ncb5",-928,2174}, {-224,1984,"ncb5",-224,2174}, {96,1984,"ncb5",96,2174}, {416,1984,"ncb5",416,2174},
        {1120,1984,"ncb4",1120,2174}, {2432,1984,"ncb3",2432,2174}, {2752,1984,"ncb3",2752,2174}, {-2976,2624,"ncb5",-2976,2434},
        {-2656,2624,"ncb5",-2656,2434}, {-416,3776,"ncb3",-416,3966}, {-800,4416,"ncb5",-800,4226}, {-480,4416,"ncb5",-480,4226},
    }
    -- x1, y1, x2, y2 = area; cx, cy = where a hero stands to win it back
    local DISTRICTS = {
        { name = "South Market", x1 = -2176, y1 = -5440, x2 = 2176, y2 = -3808, cx = 0, cy = -4350 },
        { name = "Trade Square", x1 = -2176, y1 = -3808, x2 = 2176, y2 = 512, cx = 0, cy = -900 },
        { name = "Mage Quarter", x1 = -6080, y1 = -5440, x2 = -2176, y2 = -608, cx = -3968, cy = -2200 },
        { name = "Old Town", x1 = 2176, y1 = -5440, x2 = 6080, y2 = -608, cx = 3968, cy = -2200 },
        { name = "Harbour Ward", x1 = -6080, y1 = -608, x2 = -3584, y2 = 5440, cx = -3968, cy = 2000 },
        { name = "Dwarf Ward", x1 = 3584, y1 = -608, x2 = 6080, y2 = 5440, cx = 3968, cy = 2000 },
        { name = "Cathedral District", x1 = -3584, y1 = 512, x2 = 0, y2 = 5440, cx = -1600, cy = 2304 },
        { name = "Crown District", x1 = 0, y1 = 512, x2 = 3584, y2 = 5440, cx = 1856, cy = 2304 },
    }
    local townsfolk
    local homeList, homesTotal, homesLeft = {}, 0, 0
    local citizens, citizensTotal, holdouts, board = nil, 0, nil, nil

    local function within(d, x, y)
        return x >= d.x1 and x < d.x2 and y >= d.y1 and y < d.y2 and zoneAt(x, y) < 2
    end

    local function count(list, d)
        local n = 0
        for _, u in ipairs(list) do
            if alive(u) and within(d, GetUnitX(u), GetUnitY(u)) then n = n + 1 end
        end
        return n
    end

    local function defendersNow()
        local list = listOf(troops)
        for _, p in ipairs(players) do
            local hero = heroes[GetPlayerId(p)]
            if hero and alive(hero) then list[#list + 1] = hero end
        end
        return list
    end

    local function updateBoard()
        local lost = 0
        for _, d in ipairs(DISTRICTS) do
            if d.overrun then lost = lost + 1 end
        end
        local lines = {
            "Citizens: " .. CountUnitsInGroup(citizens) .. " of " .. citizensTotal,
            "Homes: " .. homesLeft .. " of " .. homesTotal,
            "Districts overrun: " .. lost .. " of " .. #DISTRICTS,
        }
        for i, text in ipairs(lines) do
            local item = MultiboardGetItem(board, i - 1, 0)
            MultiboardSetItemValue(item, text)
            MultiboardReleaseItem(item)
        end
    end

    local function raiseTown()
        townsfolk = Player(10)
        citizens, holdouts = CreateGroup(), CreateGroup()
        SetPlayerName(townsfolk, "Townsfolk")
        SetPlayerColor(townsfolk, PLAYER_COLOR_YELLOW)
        for _, p in ipairs({ guard, militia, players[1], players[2], players[3], players[4] }) do
            SetPlayerAllianceStateBJ(townsfolk, p, bj_ALLIANCE_ALLIED_VISION)
            SetPlayerAllianceStateBJ(p, townsfolk, bj_ALLIANCE_ALLIED_VISION)
        end
        local folk = { "nvil", "nvlw", "nvlk", "nvl2" }
        for i, h in ipairs(HOMES) do
            local u = CreateUnit(townsfolk, FourCC(h[3]), h[1], h[2], 270)
            BlzSetUnitMaxHP(u, 600)
            SetWidgetLife(u, 600)
            homeList[#homeList + 1] = { unit = u, x = h[1], y = h[2], fx = h[4], fy = h[5] }
            if math.fmod(i, 2) == 0 then
                local c = CreateUnit(townsfolk, FourCC(folk[math.fmod(i, 8) / 2 + 1]), h[4], h[5], 270)
                GroupAddUnit(citizens, c)
                citizensTotal = citizensTotal + 1
            end
        end
        homesTotal, homesLeft = #homeList, #homeList
        for _, d in ipairs(DISTRICTS) do
            d.threat, d.progress, d.fires = 0, 0, {}
            circle(d.cx, d.cy)
            d.tag = floating(d.name, d.cx, d.cy)
        end
        board = CreateMultiboard()
        MultiboardSetRowCount(board, 3)
        MultiboardSetColumnCount(board, 1)
        MultiboardSetTitleText(board, "Stormwind")
        for i = 0, 2 do
            local item = MultiboardGetItem(board, i, 0)
            MultiboardSetItemStyle(item, true, false)
            MultiboardSetItemWidth(item, 0.19)
            MultiboardReleaseItem(item)
        end
        MultiboardDisplay(board, true)
        updateBoard()
    end

    local function paint(d, blighted)
        local rect = Rect(d.x1 + 128, d.y1 + 128, d.x2 - 128, d.y2 - 128)
        SetBlightRect(undead, rect, blighted)
        RemoveRect(rect)
    end

    local function overrun(d)
        d.overrun, d.progress = true, 0
        paint(d, true)
        for _, h in ipairs(homeList) do
            if #d.fires < 6 and within(d, h.x, h.y) then
                d.fires[#d.fires + 1] = AddSpecialEffect(
                    "Environment\\LargeBuildingFire\\LargeBuildingFire1.mdl", h.x, h.y)
            end
        end
        -- a few undead stay behind to hold the ground
        for i = 1, 6 do
            local u = CreateUnit(undead, FourCC(i > 4 and "ucry" or "ugho"),
                d.cx + GetRandomReal(-250, 250), d.cy + GetRandomReal(-250, 250), 270)
            GroupAddUnit(holdouts, u)
        end
        PingMinimap(d.cx, d.cy, 8)
        say("|cffb040ffThe " .. d.name .. " is overrun!|r Kill its holders and stand in the circle to retake it.")
    end

    local function retake(d)
        d.overrun, d.progress, d.threat = false, 0, 0
        paint(d, false)
        for _, effect in ipairs(d.fires) do DestroyEffect(effect) end
        d.fires = {}
        SetTextTagText(d.tag, d.name, 0.024)
        say("|cff40ff40The " .. d.name .. " has been retaken!|r")
    end

    local function flee(undeadNear)
        for _, c in ipairs(listOf(citizens)) do
            local enemy = nearest(c, undeadNear, 700)
            local x, y = GetUnitX(c), GetUnitY(c)
            if enemy then
                local dx, dy = x - GetUnitX(enemy), y - GetUnitY(enemy)
                local length = math.sqrt(dx * dx + dy * dy) + 1
                IssuePointOrder(c, "move", x + dx / length * 700, y + dy / length * 700)
            elseif GetUnitCurrentOrder(c) == 0 and GetRandomInt(1, 12) == 1 then
                IssuePointOrder(c, "move", x + GetRandomReal(-300, 300), y + GetRandomReal(-300, 300))
            end
        end
    end

    local function townTick()
        local foes, holders, friends = listOf(enemies), listOf(holdouts), defendersNow()
        local all = {}
        for _, u in ipairs(foes) do all[#all + 1] = u end
        for _, u in ipairs(holders) do all[#all + 1] = u end
        flee(all)
        local deep = {}      -- undead well inside the walls, not just through a gate
        for _, u in ipairs(foes) do
            local near = false
            for _, side in ipairs(SIDES) do
                if (GetUnitX(u) - side.gate.x) ^ 2 + (GetUnitY(u) - side.gate.y) ^ 2 < 1000 ^ 2 then near = true end
            end
            if not near then deep[#deep + 1] = u end
        end
        for _, d in ipairs(DISTRICTS) do
            if d.overrun then
                local mine = 0
                for _, p in ipairs(players) do
                    local hero = heroes[GetPlayerId(p)]
                    if hero and alive(hero) and (GetUnitX(hero) - d.cx) ^ 2 + (GetUnitY(hero) - d.cy) ^ 2 < 350 ^ 2 then
                        mine = mine + 1
                    end
                end
                if mine > 0 and count(all, d) == 0 then d.progress = d.progress + 1
                elseif d.progress > 0 then d.progress = d.progress - 1 end
                if d.progress >= 10 then retake(d)
                else SetTextTagText(d.tag, d.name .. " (overrun) " .. d.progress .. "/10", 0.024) end
            else
                if count(deep, d) >= 5 and count(friends, d) == 0 then d.threat = d.threat + 1
                else d.threat = 0 end
                if d.threat == 6 then
                    say("|cffff8000The " .. d.name .. " is under threat!|r")
                    PingMinimap(d.cx, d.cy, 6)
                end
                if d.threat >= 20 then overrun(d) end
            end
        end
        updateBoard()
    end

