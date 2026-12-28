const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function sub(a, b) { if (!s.includes(a)) throw new Error('missing: ' + a); s = s.replace(a, () => b); }
const homes = JSON.parse(fs.readFileSync('map/homes.list.json'));
const rows = [];
for (let i = 0; i < homes.length; i += 4)
  rows.push('        ' + homes.slice(i, i + 4).map(([x, y, id, fx, fy]) => `{${x},${y},"${id}",${fx},${fy}}`).join(', ') + ',');

sub('    -- ---------------- the undead\n', `    -- ---------------- the town: homes, citizens and districts
    -- { x, y, building, doorstep x, doorstep y }; written by the map generator
    local HOMES = {
${rows.join('\n')}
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
                    "Environment\\\\LargeBuildingFire\\\\LargeBuildingFire1.mdl", h.x, h.y)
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
                if count(foes, d) >= 4 and count(friends, d) == 0 then d.threat = d.threat + 1
                else d.threat = 0 end
                if d.threat >= 10 then overrun(d) end
            end
        end
        updateBoard()
    end

    -- ---------------- the undead
`);

// the undead tear into homes and citizens they pass
sub('        -- the highest level that lies open from here\n', `        -- wreck any home or catch any citizen close by
        local prey, preyDistance = nil, 650 * 650
        if mine >= 0 then
            for _, h in ipairs(homeList) do
                if alive(h.unit) then
                    local d = (h.x - GetUnitX(u)) ^ 2 + (h.y - GetUnitY(u)) ^ 2
                    if d < preyDistance and zoneAt(h.x, h.y) == mine then prey, preyDistance = h.unit, d end
                end
            end
        end
        if prey then
            if idle or enemyState[key] ~= prey then
                enemyState[key] = prey
                IssueTargetOrder(u, "attack", prey)
            end
            return
        end
        -- the highest level that lies open from here
`);
sub('            wardens()\n', '            wardens()\n');
sub('        beat = beat + 1\n', '        beat = beat + 1\n        if phase ~= "over" and phase ~= "pick" then townTick() end\n');
// deaths
sub('        if IsUnitInGroup(u, enemies) then\n', `        if IsUnitInGroup(u, holdouts) then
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
`);
// pay for what is still standing
sub('        addGold(250)', `        local held = 0
        for _, d in ipairs(DISTRICTS) do
            if not d.overrun then held = held + 1 end
        end
        addGold(50 + 25 * held)`);
sub('        vendors()\n', '        vendors()\n        raiseTown()\n');
if (s.includes('%')) throw new Error('percent sign crashes the editor');
const at = n => s.indexOf('function ' + n + '(');
for (const [a, b] of [['zoneAt','within'], ['listOf','townTick'], ['nearest','flee'], ['circle','raiseTown'], ['floating','raiseTown'], ['updateBoard','raiseTown'],
  ['raiseTown','setup'], ['townTick','tick'], ['lootFrom','onDeath'], ['say','retake']])
  if (at(a) < 0 || at(a) > at(b)) throw new Error('order: ' + a + ' before ' + b);
if (s.indexOf('local homeList') > at('orderEnemy')) throw new Error('local order');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('script', s.split('\n').length, 'lines');
