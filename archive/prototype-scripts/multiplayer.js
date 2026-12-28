const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function swap(a, b) { if (!s.includes(a)) throw new Error('missing: ' + a); s = s.split(a).join(b); }
function block(from, to, text) {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
}
swap(`-- Stormwind Siege: first playable slice (south gate, three waves).`,
`-- Stormwind Siege: first playable slice (south gate, three waves), 1 to 4 players.
-- Everyone picks a class. The town belongs to the City Guard: all players share
-- control of it and its treasury.`);
swap(`local hero, guard, undead, player`, `local guard, undead
    local players, heroes, waiting = {}, {}, 0
    local savedTech = {}`);
swap(`local phase, wave, pending, countdown, spawnClock, breached = "prep", 0, 0, 45, 0, false`,
     `local phase, wave, pending, countdown, spawnClock, breached = "pick", 0, 0, 45, 0, false`);
swap(`    local function say(text)
        DisplayTimedTextToPlayer(player, 0, 0, 8, text)
    end`, `    local function say(text)
        for _, p in ipairs(players) do DisplayTimedTextToPlayer(p, 0, 0, 8, text) end
    end`);
// the treasury is the guard's gold; every player's counter mirrors it
swap(`    local function gold() return GetPlayerState(player, PLAYER_STATE_RESOURCE_GOLD) end
    local function addGold(n) SetPlayerState(player, PLAYER_STATE_RESOURCE_GOLD, gold() + n) end`,
`    local function gold() return GetPlayerState(guard, PLAYER_STATE_RESOURCE_GOLD) end
    local function mirrorGold()
        for _, p in ipairs(players) do SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, gold()) end
    end
    local function addGold(n)
        SetPlayerState(guard, PLAYER_STATE_RESOURCE_GOLD, gold() + n)
        mirrorGold()
    end

    local function heroOfUnit(u)
        for _, p in ipairs(players) do
            if heroes[GetPlayerId(p)] == u then return u end
        end
    end`);
swap(`            if GetTriggerUnit() == hero then action() end`,
     `            local u = heroOfUnit(GetTriggerUnit())
            if u then action(u) end`);
swap(`        onEnter(fromX, fromY, function()
            SetUnitPosition(hero, toX, toY)
            IssueImmediateOrder(hero, "stop")
            if GetLocalPlayer() == player then PanCameraToTimed(toX, toY, 0.2) end
        end)`, `        onEnter(fromX, fromY, function(u)
            SetUnitPosition(u, toX, toY)
            IssueImmediateOrder(u, "stop")
            if GetLocalPlayer() == GetOwningPlayer(u) then PanCameraToTimed(toX, toY, 0.2) end
        end)`);
swap(`b.unit = CreateUnit(player, FourCC(b.id)`, `b.unit = CreateUnit(guard, FourCC(b.id)`);
block(`    -- Blacksmith upgrades apply`, `    -- ---------------- troops`,
`    -- Blacksmith upgrades are lost with the blacksmith and return when it is rebuilt.
    local UPGRADES = { FourCC("Rhme"), FourCC("Rhar"), FourCC("Rhra"), FourCC("Rhla") }
    local function loseUpgrades()
        for i, tech in ipairs(UPGRADES) do
            savedTech[i] = GetPlayerTechCount(guard, tech, true)
            if savedTech[i] > 0 then BlzDecPlayerTechResearched(guard, tech, savedTech[i]) end
        end
    end
    local function restoreUpgrades()
        for i, tech in ipairs(UPGRADES) do
            if (savedTech[i] or 0) > 0 then SetPlayerTechResearched(guard, tech, savedTech[i]) end
        end
        savedTech = {}
    end

`);
swap(`                place(b)
                say(b.name .. " rebuilt.")`, `                place(b)
                if b.key == "smith" then restoreUpgrades() end
                say(b.name .. " rebuilt.")`);
swap(`        for _, entry in ipairs(WAVES[wave]) do
            for _ = 1, entry[2] do queue[#queue + 1] = entry[1] end
        end`, `        local strength = 0.6 + 0.4 * #players     -- more heroes, more undead
        for _, entry in ipairs(WAVES[wave]) do
            local count = entry[2]
            if entry[1] ~= "Udre" then count = math.floor(count * strength + 0.5) end
            for _ = 1, count do queue[#queue + 1] = entry[1] end
        end`);
swap(`            CustomVictoryBJ(player, true, true)`,
     `            for _, p in ipairs(players) do CustomVictoryBJ(p, true, true) end`);
swap(`        syncUpgrades()
`, `        mirrorGold()
`);
block(`        elseif u == hero then`, `        else
            for _, b in ipairs(buildings) do`,
`        elseif heroOfUnit(u) then
            local timer = CreateTimer()
            TimerStart(timer, 10, false, function()
                DestroyTimer(timer)
                ReviveHero(u, 0, -3900, true)
            end)
`);
swap(`                        CustomDefeatBJ(player, "The keep has fallen.")`,
     `                        for _, p in ipairs(players) do CustomDefeatBJ(p, "The keep has fallen.") end`);
swap(`                    else
                        b.pad`, `                    else
                        if b.key == "smith" then loseUpgrades() end
                        b.pad`);
swap(`    local function onChat(message, action)
        local t = CreateTrigger()
        TriggerRegisterPlayerChatEvent(t, player, message, true)
        TriggerAddAction(t, action)
    end`, `    local function onChat(message, action)
        local t = CreateTrigger()
        for _, p in ipairs(players) do TriggerRegisterPlayerChatEvent(t, p, message, true) end
        TriggerAddAction(t, action)
    end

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
            phase, countdown = "prep", 45
            say("Defend the city! The first wave hits the south gate in 45 seconds (-ready to start).")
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
    end`);
swap(`        player, guard, undead = Player(0), Player(8), Player(11)`,
`        guard, undead = Player(8), Player(11)
        for i = 0, 3 do
            local p = Player(i)
            if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING
                and GetPlayerController(p) == MAP_CONTROL_USER then
                players[#players + 1] = p
            end
        end
        waiting = #players`);
swap(`        SetPlayerAllianceStateBJ(player, guard, bj_ALLIANCE_ALLIED_VISION)
        SetPlayerAllianceStateBJ(guard, player, bj_ALLIANCE_ALLIED_VISION)`,
`        for _, p in ipairs(players) do
            SetPlayerAllianceStateBJ(p, guard, bj_ALLIANCE_ALLIED_VISION)
            SetPlayerAllianceStateBJ(guard, p, bj_ALLIANCE_ALLIED_ADVUNITS)
            SetPlayerState(p, PLAYER_STATE_RESOURCE_LUMBER, 100000)
            for _, q in ipairs(players) do
                if p ~= q then SetPlayerAllianceStateBJ(p, q, bj_ALLIANCE_ALLIED_VISION) end
            end
        end`);
swap(`SetPlayerTechMaxAllowed(player, FourCC(id), 0)`, `SetPlayerTechMaxAllowed(guard, FourCC(id), 0)`);
swap(`        SetPlayerState(player, PLAYER_STATE_RESOURCE_GOLD, 500)
        SetPlayerState(player, PLAYER_STATE_RESOURCE_LUMBER, 100000)
        SetPlayerState(player, PLAYER_STATE_RESOURCE_FOOD_CAP, 100)`,
`        SetPlayerState(guard, PLAYER_STATE_RESOURCE_LUMBER, 100000)
        SetPlayerState(guard, PLAYER_STATE_RESOURCE_FOOD_CAP, 200)
        addGold(500 - gold())`);
block(`        hero = CreateUnit(player, FourCC("Hpal")`, `        local death = CreateTrigger()`, '');
swap(`        say("Defend the city! The first wave hits the south gate in 45 seconds (-ready to start).")
    end

    local originalInitBlizzard`, `        for _, p in ipairs(players) do askClass(p) end
    end

    local originalInitBlizzard`);
if (/\bplayer\b(?!s)/.test(s.replace(/--.*$/gm, '').replace(/"[^"]*"/g, ''))) throw new Error('stale "player" reference');
if (/\bhero\b/.test(s.slice(0, s.indexOf('local function choose')).replace(/--.*$/gm, '').replace(/"[^"]*"/g, ''))) throw new Error('stale "hero" reference');
if (s.includes('%')) throw new Error('percent sign crashes the editor');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('script updated', s.split('\n').length, 'lines');
