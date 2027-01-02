-- Last Lantern
-- Expedition walk-through on the generated terrain, with the test room's lantern, the fog, reduced sight, a beacon and reviving.
-- Chat: -party (the other three heroes, yours to control), -foes (spawn fog creatures),
-- -fog (fog damage on or off), -gate (open the gate), -go place (jump there), -kill N (drop hero N), -reset, -where (what the game sees).
-- The fog lies only where something is wrong. Each patch of it lifts for good when its cause is dealt
-- with; towns, the castle and the roads between them are clear.
Fog = {}
do
    local AFFLICTED = {
        road = { { 200, 0, 4600 }, { -3900, -4000, 900 } },
        drowned = { { -11800, -3800, 3400 } },
        pit = { { -2800, -19000, 2600 } },
        downs = { { 15900, 800, 3600 } },
        wood = { { -13100, 5400, 4300 } },
        tower = { { 512, 18200, 4400 } },
        crypt = { { 13000, -26700, 4800 } },
        vault = { { -23616, -14720, 4900 } },
        roots = { { -23616, 11392, 4900 } },
        under = { { -9536, -26752, 4900 } },
        archive = { { -192, 26240, 4900 } },
    }
    -- the name of the afflicted area a point lies in, or false
    local function afflicted(x, y)
        for name, circles in pairs(AFFLICTED) do
            for _, c in ipairs(circles) do
                if (x - c[1]) * (x - c[1]) + (y - c[2]) * (y - c[2]) <= c[3] * c[3] then return name end
            end
        end
        return false
    end
    -- one area by name, or everything
    function Fog.clear(name)
        if name then AFFLICTED[name] = nil else AFFLICTED = {} end
        Fog.dirty = true      -- the patches are made afresh, so none linger
    end

    -- each dungeon's fog has its own colour: thick, then thin
    local TINT = { vault = { "FDbh", "FDbl" }, roots = { "FDgh", "FDgl" }, under = { "FDrh", "FDrl" } }

    local TICK = 0.25
    local LANTERN_ITEM = FourCC("kymn")     -- Moon Key: an item with no abilities, renamed
    local LIGHT, CAMP_LIGHT, BEACON_LIGHT = 650, 950, 750
    local GRACE, FIRST_DAMAGE, DAMAGE_RISE, DAMAGE_CAP = 4, 12, 4, 80   -- seconds, then per second
    local SIGHT_LIT, SIGHT_DARK = 1400, 450
    local REVIVE_REACH, REVIVE_TIME, PALADIN_TIME = 220, 4, 2
    local CAMP = { x = 0, y = -4700 }
    local BEACON = { x = LAYOUT.places.beacon[1], y = LAYOUT.places.beacon[2] }
    local ORDER = { "Hmkg", "Hpal", "Hjai", "Hvwd" }
    local FOE_SPOTS = { LAYOUT.places.glade, LAYOUT.places.crossroads, LAYOUT.places.cache, LAYOUT.places.arena }
    -- A real torch with its own light: no bubbles or rings, the game's lighting shows where it is safe.
    local TORCH = "Doodads\\LordaeronSummer\\Props\\TorchHumanOmni\\TorchHumanOmni0.mdl"
    local FLAME = "Doodads\\Cinematic\\FireRockSmall\\FireRockSmall.mdl"

    local players, party, foes = {}, {}, {}
    local openGate                    -- set up with the chat commands, used by the expedition
    local lantern, beaconTag = nil, nil
    local torch, torchHolder, torchX, torchY, torchScale = nil, nil, 0, 0, 0.8
    -- the torch model's own light is faint, so each torch also gets the game's orange omni light
    local OMNI = "Doodads\\Cinematic\\OmniLight\\OmniLightOrange.mdl"
    local omni, omniScale, omnis = nil, 3, {}
    local standing, torchSpeed = {}, 0      -- speed 0 holds the flame's light still
    -- fog banks: square patches of the game's own fog weather, switched off where there is light
    local FOG_REACH = 600      -- no patches deeper into the forest than this, to keep their number down
    local tile, FADE, THIN_FOG = 128, 400, "FDwl"     -- patch size, width of the thin band
    local FOG_TYPES = { "FDwh", "FDwl" }    -- thick white, thin white
    local fogType, hour = 1, 20
    local beaconLit, fogHurts, wiping = false, true, 0
    local flares, gatesOpen = {}, {}        -- lights thrown by spells, and gates already open
    local checkpoint = CAMP
    local lightX, lightY, seenX, seenY = 0, 0, nil, nil
    local seen = {}

    local GRAVE = "Doodads\\LordaeronSummer\\Props\\Grave\\Grave.mdl"
    local function tell(p, text) Notice.tell(p, text) end
    local function say(text) Notice.say(text) end

    local function alive(u)
        return u ~= nil and GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405
    end

    local function near(x1, y1, x2, y2, r)
        local dx, dy = x1 - x2, y1 - y2
        return dx * dx + dy * dy <= r * r
    end

    local function safe(x, y)
        if not afflicted(x, y) then return true end
        for f in pairs(flares) do
            if near(x, y, f.x, f.y, f.r) then return true end
        end
        return near(x, y, lightX, lightY, LIGHT) or near(x, y, CAMP.x, CAMP.y, CAMP_LIGHT)
            or (beaconLit and near(x, y, BEACON.x, BEACON.y, BEACON_LIGHT))
    end

    local bearer = nil      -- the hero with the Spirit Flame in their offhand

    local function carrier()
        if bearer and alive(bearer.unit) then return bearer end
        return nil
    end

    local function label(x, y, text)
        local tag = CreateTextTag()
        SetTextTagText(tag, text, 0.024)
        SetTextTagPos(tag, x - 60, y, 60)
        return tag
    end

    local function lightArea(x, y, radius)
        for _, p in ipairs(players) do
            FogModifierStart(CreateFogModifierRadius(p, FOG_OF_WAR_VISIBLE, x, y, radius, true, false))
        end
    end

    -- ---- torches
    local function standingTorch(x, y)
        local e = AddSpecialEffect(TORCH, x, y)
        BlzSetSpecialEffectTimeScale(e, torchSpeed)
        standing[#standing + 1] = e
        local light = AddSpecialEffect(OMNI, x, y)
        BlzSetSpecialEffectScale(light, omniScale)
        omnis[#omnis + 1] = light
    end

    -- The Spirit Flame is a captured spirit: it circles its bearer, restless, straining outward, rising and
    -- darting; set down, it turns in a tight ring over the spot. Its light stays with the bearer, steady.
    local SPIRIT = "Units\\NightElf\\Wisp\\Wisp.mdl"
    local ground, spot = nil, { x = 0, y = 0, age = 0, turn = 0 }

    local function drift()
        local x, y = torchX, torchY
        if torchHolder then x, y = GetUnitX(torchHolder), GetUnitY(torchHolder) end
        spot.age = spot.age + 0.03
        -- the middle of its circle lags a little; a leap or a waystone is not drifted across
        if near(x, y, spot.x, spot.y, 600) then
            spot.x, spot.y = spot.x + (x - spot.x) * 0.2, spot.y + (y - spot.y) * 0.2
        else
            spot.x, spot.y = x, y
        end
        -- never quite even: it hurries, hangs back and strains against the hold
        local t = spot.age
        spot.turn = spot.turn + 0.03 * (2.2 + 1.4 * math.sin(t * 0.9) + 0.6 * math.sin(t * 2.3))
        local r = 95 + 30 * math.sin(t * 1.7) + 15 * math.sin(t * 4.1)
        if not torchHolder then r = r * 0.35 end
        local fx, fy = spot.x + r * math.cos(spot.turn), spot.y + r * math.sin(spot.turn)
        MoveLocation(ground, fx, fy)
        BlzSetSpecialEffectPosition(torch, fx, fy, GetLocationZ(ground) + 110 + 30 * math.sin(t * 2.6))
        BlzSetSpecialEffectYaw(torch, spot.turn + 1.57)
        MoveLocation(ground, spot.x, spot.y)
        BlzSetSpecialEffectPosition(omni, spot.x, spot.y, GetLocationZ(ground))
    end

    local function showTorch(holder, x, y)
        torchHolder, torchX, torchY = holder, x, y
        if torch then return end
        spot.x, spot.y, ground = x, y, Location(x, y)
        torch = AddSpecialEffect(SPIRIT, x, y)
        omni = AddSpecialEffect(OMNI, x, y)
        BlzSetSpecialEffectScale(omni, omniScale)
        BlzSetSpecialEffectScale(torch, torchScale)
        BlzSetSpecialEffectColor(torch, 255, 170, 70)
        TimerStart(CreateTimer(), 0.03, true, drift)
        drift()
    end

    -- ---- fog
    -- How far a point is from open ground.
    local function openness(x, y)
        local best = 100000
        for _, s in ipairs(LAYOUT.open) do
            local dx, dy = s[3] - s[1], s[4] - s[2]
            local len = dx * dx + dy * dy
            local t = 0
            if len > 0 then t = math.max(0, math.min(1, ((x - s[1]) * dx + (y - s[2]) * dy) / len)) end
            local ex, ey = x - s[1] - t * dx, y - s[2] - t * dy
            best = math.min(best, math.sqrt(ex * ex + ey * ey) - s[5])
        end
        return best
    end

    -- Fog is made only around the party, so a large region costs no more than a small one.
    -- cells: every patch looked at so far, false where it is too deep in the forest to need fog
    local cells, live, fogAge = {}, {}, 0
    local AROUND = 2400

    -- switched off before it is removed, so that nothing is left drawing
    local function dropWeather(b)
        for _, w in pairs(b.weather) do
            EnableWeatherEffect(w, false)
            RemoveWeatherEffect(w)
        end
    end

    local function makeFog()
        for b in pairs(live) do dropWeather(b) end
        cells, live, fogAge = {}, {}, 0
    end

    local function bankAt(i, j)
        local key = i * 100000 + j
        local b = cells[key]
        if b == nil then
            local left, bottom = i * tile, j * tile
            local x, y = left + tile / 2, bottom + tile / 2
            b = openness(x, y) < FOG_REACH
                and { left = left, bottom = bottom, size = tile, x = x, y = y, weather = {}, level = 0 }
            cells[key] = b
        end
        return b
    end

    -- How far a point is past the edge of the nearest light; below zero means lit.
    local function darkness(x, y)
        if not afflicted(x, y) then return -1 end
        local function past(cx, cy, r)
            local dx, dy = x - cx, y - cy
            return math.sqrt(dx * dx + dy * dy) - r
        end
        local d = math.min(past(lightX, lightY, LIGHT), past(CAMP.x, CAMP.y, CAMP_LIGHT))
        if beaconLit then d = math.min(d, past(BEACON.x, BEACON.y, BEACON_LIGHT)) end
        for f in pairs(flares) do d = math.min(d, past(f.x, f.y, f.r)) end
        return d
    end

    -- 1 is thin, 2 is thick. A patch's weather is made the first time it is needed.
    local function showBank(b, level)
        if b.weather[b.level] then EnableWeatherEffect(b.weather[b.level], false) end
        b.level = level
        if level == 0 then return end
        if not b.weather[level] then
            local area = Rect(b.left, b.bottom, b.left + b.size, b.bottom + b.size)
            local tint = TINT[afflicted(b.x, b.y) or ""]
            local kind = tint and tint[level == 1 and 2 or 1] or (level == 1 and THIN_FOG or FOG_TYPES[fogType])
            b.weather[level] = AddWeatherEffect(area, FourCC(kind))
            RemoveRect(area)
        end
        EnableWeatherEffect(b.weather[level], true)
    end

    -- once a second, take in the patches near the Spirit Flame and each hero and drop the rest
    local function gatherBanks()
        local wanted = {}
        local function around(x, y)
            local r = math.floor(AROUND / tile)
            local ci, cj = math.floor(x / tile), math.floor(y / tile)
            for i = ci - r, ci + r do
                for j = cj - r, cj + r do
                    local b = bankAt(i, j)
                    if b then wanted[b] = true end
                end
            end
        end
        around(lightX, lightY)
        for _, h in ipairs(party) do around(GetUnitX(h.unit), GetUnitY(h.unit)) end
        for b in pairs(live) do
            if not wanted[b] then
                dropWeather(b)
                b.weather, b.level = {}, 0
            end
        end
        live = wanted
    end

    local function tickBanks()
        if Fog.dirty then
            Fog.dirty = false
            makeFog()
        end
        fogAge = fogAge - TICK
        if fogAge <= 0 then
            fogAge = 1
            gatherBanks()
        end
        for b in pairs(live) do
            local d = darkness(b.x, b.y)
            local level = 2
            if d < 80 then level = 0 elseif d < FADE then level = 1 end
            if level ~= b.level then showBank(b, level) end
        end
    end

    -- ---- the Spirit Flame
    -- on the ground it is an item to be picked up; borne, it is out of the item slots altogether
    local function placeLantern(x, y)
        if bearer then
            local h = bearer
            bearer = nil
            Gear.lantern(h, false)
        end
        SetItemPosition(lantern, x, y)
        SetItemVisible(lantern, true)
    end

    local function takeLantern(h)
        UnitRemoveItem(h.unit, lantern)
        SetItemVisible(lantern, false)
        bearer = h
        Gear.lantern(h, true)
        Notice.log(h.owner, Names.of(h.unit) .. " picked up the Spirit Flame.")
        Notice.tell(h.owner, "The Spirit Flame is in your offhand. Set it down with the button on the left.")
    end

    local function setDown(h)
        if bearer == h and not h.dead then placeLantern(GetUnitX(h.unit), GetUnitY(h.unit)) end
    end

    local function makeLantern(x, y)
        lantern = CreateItem(LANTERN_ITEM, x, y)
        BlzSetItemName(lantern, "The Last Lantern")
        BlzSetItemTooltip(lantern, "The Last Lantern")
        BlzSetItemExtendedTooltip(lantern, "Keeps the fog away from everyone close to it. Pick it up to bear it in your offhand.")
        BlzSetItemIconPath(lantern, "ReplaceableTextures\\CommandButtons\\BTNOrbOfFire.blp")
        SetItemInvulnerable(lantern, true)
        SetItemPawnable(lantern, false)
        SetItemDroppable(lantern, true)
    end

    local function moveLight()
        local h = carrier()
        if h then lightX, lightY = GetUnitX(h.unit), GetUnitY(h.unit)
        else lightX, lightY = GetItemX(lantern), GetItemY(lantern) end
        showTorch(h and h.unit, lightX, lightY)
        -- the map view follows the light; rebuilt only when it has moved a step
        if seenX and near(lightX, lightY, seenX, seenY, 96) then return end
        seenX, seenY = lightX, lightY
        for i, p in ipairs(players) do
            local old = seen[i]
            seen[i] = CreateFogModifierRadius(p, FOG_OF_WAR_VISIBLE, lightX, lightY, LIGHT, true, false)
            FogModifierStart(seen[i])
            if old then FogModifierStop(old) DestroyFogModifier(old) end
        end
    end

    -- ---- heroes
    local function addHero(p, slot)
        local x, y = CAMP.x - 300 + 150 * slot, CAMP.y - 100
        local u = CreateUnit(p, FourCC(ORDER[slot]), x, y, 90)
        SetHeroLevel(u, 3, false)
        BlzSetUnitName(u, ({ "Protector", "Paladin", "Mage", "Scout" })[slot])     -- the class, not the model's name
        if ORDER[slot] == "Hvwd" then BlzSetHeroProperName(u, "Sylvanas") end
        if ORDER[slot] == "Hjai" then SetUnitMoveSpeed(u, 320) BlzSetHeroProperName(u, "Jaina") end     -- Jaina walks slower than the others
        local h = { unit = u, owner = p, slot = slot, out = 0, dead = false, work = 0, lastX = x, lastY = y }
        party[#party + 1] = h
        Dice.add(h)
        Sheet.add(h)
        Spells.add(h)
        Gear.add(h)
        Save.restore(h)
        Names.add(h)
        if GetLocalPlayer() == p then
            PanCameraToTimed(x, y, 0)
            ClearSelection()
            SelectUnit(u, true)
        end
        return h
    end

    local function fall(h)
        h.dead, h.work, h.out = true, 0, 0
        h.x, h.y = GetUnitX(h.unit), GetUnitY(h.unit)
        if bearer == h then
            placeLantern(h.x, h.y)
            say("The Spirit Flame has fallen. It still burns where it lies.")
        end
        h.tag = label(h.x, h.y, "Fallen: stand here")
        h.grave = AddSpecialEffect(GRAVE, h.x, h.y)
        say(Names.of(h.unit) .. " has fallen. An ally must stand still beside the spot.")
    end

    local function rise(h, x, y)
        h.dead, h.work, h.out = false, 0, 0
        if h.tag then DestroyTextTag(h.tag) h.tag = nil end
        if h.grave then DestroyEffect(h.grave) h.grave = nil end
        ReviveHero(h.unit, x, y, true)
        SetUnitState(h.unit, UNIT_STATE_LIFE, GetUnitState(h.unit, UNIT_STATE_MAX_LIFE) * 0.5)
        h.lastX, h.lastY = x, y
    end

    local function clearFoes()
        for _, f in ipairs(foes) do RemoveUnit(f.unit) end
        foes = {}
    end

    -- the game hides a script error and drops whatever was left to do; say it once, and carry on
    local complained = {}
    local function safely(what, action)
        local ok, problem = pcall(action)
        if not ok and not complained[what] then
            complained[what] = true
            say("|cffff4040Script error in " .. what .. ": " .. tostring(problem) .. "|r")
        end
    end

    local function reset()
        wiping = 0
        safely("clearing creatures", clearFoes)
        safely("clearing hazards", Hazard.clear)
        safely("resetting fights", Quest.reset)
        for i, h in ipairs(party) do
            local x, y = checkpoint.x - 300 + 150 * i, checkpoint.y - 100
            if h.dead then rise(h, x, y)
            else
                SetUnitPosition(h.unit, x, y)
            end
            SetUnitState(h.unit, UNIT_STATE_LIFE, GetUnitState(h.unit, UNIT_STATE_MAX_LIFE))
            SetUnitState(h.unit, UNIT_STATE_MANA, GetUnitState(h.unit, UNIT_STATE_MAX_MANA))
            h.out = 0
            if GetLocalPlayer() == h.owner then
                PanCameraToTimed(x, y, 0)
                SelectUnit(h.unit, true)     -- dying drops the selection
            end
        end
        placeLantern(checkpoint.x, checkpoint.y + 100)
    end

    -- A living ally standing still beside a fallen hero brings them back.
    local function tickRevive(h)
        local best = nil
        for _, o in ipairs(party) do
            if not o.dead and o.still and near(GetUnitX(o.unit), GetUnitY(o.unit), h.x, h.y, REVIVE_REACH) then
                if not best or o.slot == 2 then best = o end
            end
        end
        if not best then
            if h.work > 0 then SetTextTagText(h.tag, "Fallen: stand here", 0.024) end
            h.work = 0
            return
        end
        local need = best.slot == 2 and PALADIN_TIME or REVIVE_TIME
        h.work = h.work + TICK
        SetTextTagText(h.tag, "Reviving " .. math.ceil(need - h.work), 0.024)
        if h.work >= need then
            rise(h, h.x, h.y)
            say(Names.of(h.unit) .. " is back on their feet.")
        end
    end

    local function tickFog(h)
        local x, y = GetUnitX(h.unit), GetUnitY(h.unit)
        local lit = safe(x, y)
        BlzSetUnitRealField(h.unit, UNIT_RF_SIGHT_RADIUS, lit and SIGHT_LIT or SIGHT_DARK)
        if lit then
            h.out = 0
            return
        end
        if h.out == 0 then tell(h.owner, "|cffff8040The fog closes around " .. Names.of(h.unit) .. ". Return to the light.|r") end
        h.out = h.out + TICK
        local grace, resolve = GRACE + h.spent.resolve, h.spent.resolve
        if h.out <= grace or not fogHurts then return end
        local rate = math.max(2, math.min(DAMAGE_CAP, FIRST_DAMAGE + DAMAGE_RISE * (h.out - grace)) - 2 * resolve)
        local life = GetWidgetLife(h.unit) - rate * TICK
        if life <= 0.5 then KillUnit(h.unit) else SetWidgetLife(h.unit, life) end
    end

    -- ---- fog creatures: unseen and tougher outside the light
    local function spawnFoes()
        clearFoes()
        for _, spot in ipairs(FOE_SPOTS) do
            for i = 1, 2 do
                local u = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC("ngh1"), spot[1] + i * 90, spot[2], 270)
                UnitAddSleep(u, false)
                foes[#foes + 1] = { unit = u, armor = BlzGetUnitArmor(u), damage = BlzGetUnitBaseDamage(u, 0), dark = false }
            end
        end
        say("Something stirs in the fog.")
    end

    local function tickFoes()
        for _, f in ipairs(foes) do
            if alive(f.unit) then
                local dark = not safe(GetUnitX(f.unit), GetUnitY(f.unit))
                -- only an untouched creature is unseen: one that has been struck stays in sight
                local hidden = dark and GetWidgetLife(f.unit) >= BlzGetUnitMaxHP(f.unit) - 0.5
                if hidden ~= f.hidden then
                    f.hidden = hidden
                    if hidden then UnitAddAbility(f.unit, FourCC("Apiv"))
                    else UnitRemoveAbility(f.unit, FourCC("Apiv")) end
                end
                if dark ~= f.dark then
                    f.dark = dark
                    BlzSetUnitArmor(f.unit, f.armor + (dark and 4 or 0))
                    BlzSetUnitBaseDamage(f.unit, f.damage + (dark and 8 or 0), 0)
                end
            end
        end
    end

    -- ---- the beacon: right-click its brazier while the Spirit Flame is carried
    local function useBeacon()
        if beaconLit then return end
        if not Quest.beaconReady() then say("The beacon will not take a flame while the Snuffer lives.") return end
        if not carrier() then say("The beacon needs the Spirit Flame.") return end
        beaconLit, checkpoint = true, BEACON
        Beacon.light(BEACON.x, BEACON.y, true)
        lightArea(BEACON.x, BEACON.y, BEACON_LIGHT)
        SetTextTagText(beaconTag, "Lit beacon", 0.024)
        standingTorch(BEACON.x - 110, BEACON.y)
        standingTorch(BEACON.x + 110, BEACON.y)
        Fog.clear("road")
        Quest.victory()
    end

    local function tick()
        if Cinema.running then     -- nothing moves on while a scene plays
            if Fog.dirty then tickBanks() end     -- but fog a beacon has just lifted goes at once
            return
        end
        moveLight()
        for _, h in ipairs(party) do
            if not h.dead and alive(h.unit) then
                local x, y = GetUnitX(h.unit), GetUnitY(h.unit)
                h.still = near(x, y, h.lastX, h.lastY, 4)
                h.lastX, h.lastY = x, y
                tickFog(h)
            end
        end
        for _, h in ipairs(party) do
            if h.dead then tickRevive(h) end
        end
        tickBanks()
        tickFoes()
        safely("quests", Quest.tick)
        safely("music", Music.tick)
        safely("character window", function() Sheet.tick(party) end)
        safely("spell window", function() Spells.tick(party) end)
        safely("camera", Camera.tick)
    end

    -- Falls and wipes run on a timer of their own: a fault anywhere else cannot leave the party dead.
    local function watchFallen()
        if Cinema.running then return end
        local standing = 0
        for _, h in ipairs(party) do
            if not h.dead and not alive(h.unit) then fall(h) end
            if not h.dead then standing = standing + 1 end
        end
        if standing > 0 or #party == 0 then wiping = 0 return end
        if wiping == 0 then say("All heroes have fallen. The light calls you back...") end
        wiping = wiping + TICK
        if wiping >= 4 then reset() end
    end

    -- the Paladin's Daybreak gets fallen heroes back up from a distance
    function Spells.raise(x, y, radius)
        for _, h in ipairs(party) do
            if h.dead and near(h.x, h.y, x, y, radius) then
                rise(h, h.x, h.y)
                say(Names.of(h.unit) .. " is back on their feet.")
            end
        end
    end

    function Spells.light(x, y, radius, seconds)
        local f = { x = x, y = y, r = radius }
        local glow = AddSpecialEffect(OMNI, x, y)
        BlzSetSpecialEffectScale(glow, 4)
        flares[f] = true
        local timer = CreateTimer()
        TimerStart(timer, seconds, false, function()
            flares[f] = nil
            DestroyEffect(glow)
            DestroyTimer(timer)
        end)
    end

    -- true when a shut gate lies between the two points
    function Spells.blocked(x1, y1, x2, y2)
        for i, g in ipairs(LAYOUT.gates) do
            if not gatesOpen[i] and (y1 - g[2]) * (y2 - g[2]) < 0 and math.abs((x1 + x2) / 2 - g[1]) < 600 then return true end
        end
        return false
    end

    -- ---- setup
    local function onChat(text, exact, action)
        local t = CreateTrigger()
        for _, p in ipairs(players) do TriggerRegisterPlayerChatEvent(t, p, text, exact) end
        TriggerAddAction(t, function() action(GetTriggerPlayer(), GetEventPlayerChatString()) end)
    end

    local function setup()
        for i = 0, 3 do
            local p = Player(i)
            if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING
                and GetPlayerController(p) == MAP_CONTROL_USER then
                players[#players + 1] = p
            end
        end
        -- everyone who plays is on one team: no harm can pass between them
        for _, a in ipairs(players) do
            SetPlayerTeam(a, 0)
            for _, b in ipairs(players) do
                if a ~= b then
                    for _, kind in ipairs({ ALLIANCE_PASSIVE, ALLIANCE_HELP_REQUEST, ALLIANCE_HELP_RESPONSE,
                        ALLIANCE_SHARED_XP, ALLIANCE_SHARED_SPELLS, ALLIANCE_SHARED_VISION }) do
                        SetPlayerAlliance(a, b, kind, true)
                    end
                end
            end
        end
        -- gates open only by their puzzles
        for _, g in ipairs(LAYOUT.gates) do
            local area = Rect(g[1] - 256, g[2] - 256, g[1] + 256, g[2] + 256)
            EnumDestructablesInRect(area, nil, function() SetDestructableInvulnerable(GetEnumDestructable(), true) end)
            RemoveRect(area)
        end
        Notice.start()
        Scale.start(party)
        Hazard.start(party)
        FogEnable(false)      -- no black war fog: only the grey banks hide things
        FogMaskEnable(false)
        SetTimeOfDay(hour)
        SuspendTimeOfDay(true)

        Dice.lit = safe
        Dice.start(players)
        lightX, lightY = CAMP.x, CAMP.y
        lightArea(CAMP.x, CAMP.y, CAMP_LIGHT)
        AddSpecialEffect(FLAME, CAMP.x, CAMP.y + 250)
        label(CAMP.x, CAMP.y + 300, "Emberwatch")
        beaconTag = label(BEACON.x, BEACON.y + 120, "Dead beacon")
        standingTorch(CAMP.x - 200, CAMP.y + 200)
        standingTorch(CAMP.x + 200, CAMP.y + 200)
        makeFog()
        makeLantern(CAMP.x, CAMP.y + 100)

        local function flare(x, y, radius)
            local f = { x = x, y = y, r = radius }
            flares[f] = true
            return f
        end
        for _, p in ipairs(players) do
            if GetLocalPlayer() == p then PanCameraToTimed(CAMP.x, CAMP.y, 0) end
        end
        local function dropLantern(h) setDown(h) end

        -- picking it up puts it in the offhand, a moment later so the pickup has finished
        local taken = CreateTrigger()
        for id = 0, 3 do TriggerRegisterPlayerUnitEvent(taken, Player(id), EVENT_PLAYER_UNIT_PICKUP_ITEM, nil) end
        TriggerAddAction(taken, function()
            local u, item = GetTriggerUnit(), GetManipulatedItem()
            if GetItemTypeId(item) ~= LANTERN_ITEM then return end
            local timer = CreateTimer()
            TimerStart(timer, 0, false, function()
                DestroyTimer(timer)
                for _, h in ipairs(party) do
                    if h.unit == u and not h.dead and UnitHasItem(u, lantern) then takeLantern(h) end
                end
            end)
        end)

        -- the first beacon, lit again from a save: its light without its ending
        local function relight()
            beaconLit = true
            Beacon.light(BEACON.x, BEACON.y)
            lightArea(BEACON.x, BEACON.y, BEACON_LIGHT)
            SetTextTagText(beaconTag, "Lit beacon", 0.024)
            standingTorch(BEACON.x - 110, BEACON.y)
            standingTorch(BEACON.x + 110, BEACON.y)
            Fog.clear("road")
        end

        local lost = {}
        local picked = CreateTrigger()
        for _, id in ipairs({ 9, PLAYER_NEUTRAL_AGGRESSIVE }) do
            TriggerRegisterPlayerUnitEvent(picked, Player(id), EVENT_PLAYER_UNIT_SELECTED, nil)
        end
        TriggerAddAction(picked, function()
            local p, u = GetTriggerPlayer(), GetTriggerUnit()
            if not lost[p] and IsUnitEnemy(u, p) then
                lost[p] = true
                Notice.tell(p, "An enemy is selected. Press F1 to select your hero and get your spells back.")
            end
        end)

        -- a player who leaves cannot come back to a running game, so their heroes are handed on
        local left = CreateTrigger()
        for _, p in ipairs(players) do TriggerRegisterPlayerEvent(left, p, EVENT_PLAYER_LEAVE) end
        TriggerAddAction(left, function()
            local gone = GetTriggerPlayer()
            local heir = nil
            for _, p in ipairs(players) do
                if p ~= gone and GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING and not heir then heir = p end
            end
            Quest.left(gone)
            if not heir then return end
            Travel.left(gone, heir)
            for _, h in ipairs(party) do
                if h.owner == gone then
                    h.owner = heir
                    SetUnitOwner(h.unit, heir, true)
                    say(GetPlayerName(gone) .. " has left. " .. GetPlayerName(heir) .. " now leads " .. Names.of(h.unit) .. ".")
                end
            end
            SetPlayerState(heir, PLAYER_STATE_RESOURCE_GOLD,
                GetPlayerState(heir, PLAYER_STATE_RESOURCE_GOLD) + GetPlayerState(gone, PLAYER_STATE_RESOURCE_GOLD))
            Save.now()
        end)

        Quest.start({
            players = players, dropLantern = dropLantern, setDown = setDown, relight = relight,
            saved = function(p, class, level) Quest.saved(p, class, level) end, party = party, places = LAYOUT.places, tick = TICK, LIGHT = LIGHT,
            near = near, say = say, addHero = addHero, label = label, standingTorch = standingTorch,
            openGate = function(i) openGate(i) end,
            -- takes, if given, says from which spots heroes are picked up; the rest stay where they are
            moveParty = function(x, y, takes)
                for i, h in ipairs(party) do
                    local px, py = h.x, h.y
                    if not h.dead then px, py = GetUnitX(h.unit), GetUnitY(h.unit) end
                    if not takes or takes(px, py) then
                        if h.dead then
                            h.x, h.y = x, y
                            SetTextTagPos(h.tag, x - 60, y, 60)
                            DestroyEffect(h.grave)
                            h.grave = AddSpecialEffect(GRAVE, x, y)
                        else SetUnitPosition(h.unit, x - 250 + 100 * i, y) end
                        if GetLocalPlayer() == h.owner then PanCameraToTimed(x, y, 0) end
                    end
                end
                if not carrier() then placeLantern(x, y + 100) end
            end,
            light = function() return lightX, lightY end,
            carried = function() return carrier() ~= nil end,
            -- the flame, if it lies somewhere, is brought to this spot
            recall = function(x, y) if not carrier() then placeLantern(x, y) end end,
            checkpoint = function() return checkpoint.x, checkpoint.y end,
            flare = flare,
            unflare = function(f) flares[f] = nil end,
            setLight = function(r) LIGHT = r end,
            setCheckpoint = function(x, y) checkpoint = { x = x, y = y } end,
            addFoe = function(u)
                foes[#foes + 1] = { unit = u, armor = BlzGetUnitArmor(u), damage = BlzGetUnitBaseDamage(u, 0), dark = false }
            end,
        })

        Interact.add(BEACON.x, BEACON.y, useBeacon).click = 420
        Music.start({ players = players, party = party, places = LAYOUT.places, tick = TICK, near = near })

        -- gates are numbered as layout.json lists them: 1 runes, 2 keepers, 3 back road, 4 flood, 5 tower, 6 crypt, 7 vault, 8 roots, 9 undercroft, 10 archive
        function openGate(i)
            local g = LAYOUT.gates[i]
            local area = Rect(g[1] - 256, g[2] - 256, g[1] + 256, g[2] + 256)
            EnumDestructablesInRect(area, nil, function()
                SetDestructableInvulnerable(GetEnumDestructable(), false)
                KillDestructable(GetEnumDestructable())
            end)
            RemoveRect(area)
            gatesOpen[i] = true
        end
        onChat("-gate", true, function() Quest.gateOpened() end)
        onChat("-win", true, Quest.win)
        onChat("-go ", false, function(p, text)
            local at = LAYOUT.places[string.sub(text, 5)]
            if not at then return end
            for _, h in ipairs(party) do
                if not h.dead then SetUnitPosition(h.unit, at[1], at[2]) end
            end
            PanCameraToTimedForPlayer(p, at[1], at[2], 0)
        end)
        onChat("-level", true, function(p)
            for _, h in ipairs(party) do
                if h.owner == p and not h.dead then SetHeroLevel(h.unit, GetHeroLevel(h.unit) + 1, true) end
            end
        end)
        onChat("-party", true, Quest.takeRest)
        onChat("-foes", true, spawnFoes)
        -- for trying spells: the creatures now out get far more health
        onChat("-tough", true, function()
            for _, f in ipairs(foes) do
                if alive(f.unit) then
                    BlzSetUnitMaxHP(f.unit, 6000)
                    SetWidgetLife(f.unit, 6000)
                end
            end
        end)
        onChat("-fog", true, function()
            fogHurts = not fogHurts
            say(fogHurts and "Fog damage is on." or "Fog damage is off.")
        end)
        onChat("-reset", true, reset)
        -- live tuning: -steady (stop or restart the flicker), -weather 1 or 2, -time 0 to 24
        onChat("-steady", true, function()
            torchSpeed = 1 - torchSpeed
            for _, e in ipairs(standing) do BlzSetSpecialEffectTimeScale(e, torchSpeed) end
            say(torchSpeed == 0 and "Flames held still." or "Flames moving.")
        end)
        onChat("-weather ", false, function(_, text)
            local n = tonumber(string.sub(text, 10))
            if n and FOG_TYPES[n] then fogType = n makeFog() end
        end)
        onChat("-time ", false, function(_, text)
            local n = tonumber(string.sub(text, 7))
            if n then hour = n SetTimeOfDay(n) end
        end)
        -- size of the fog patches: -tile 64 to 1024
        onChat("-tile ", false, function(_, text)
            local n = tonumber(string.sub(text, 7))
            if n and n >= 64 and n <= 1024 then tile = n makeFog() end
        end)
        -- strength of the light: -glow 0 to 10
        onChat("-glow ", false, function(_, text)
            local n = tonumber(string.sub(text, 7))
            if not n then return end
            omniScale = n
            for _, e in ipairs(omnis) do BlzSetSpecialEffectScale(e, n) end
            if omni then BlzSetSpecialEffectScale(omni, n) end
        end)
        -- size of the Spirit Flame: -size 0.8
        onChat("-size ", false, function(_, text)
            local n = tonumber(string.sub(text, 7))
            if n and n > 0 then
                torchScale = n
                if torch then BlzSetSpecialEffectScale(torch, n) end
            end
        end)
        onChat("-kill ", false, function(_, text)
            local slot = tonumber(string.sub(text, 7))
            for _, h in ipairs(party) do
                if h.slot == slot and not h.dead then KillUnit(h.unit) end
            end
        end)
        onChat("-where", true, function(p)
            local c = carrier()
            tell(p, "Spirit Flame " .. (c and "carried by " .. Names.of(c.unit) or "on the ground")
                .. " at " .. math.floor(lightX) .. ", " .. math.floor(lightY))
            for _, h in ipairs(party) do
                tell(p, h.slot .. " " .. Names.of(h.unit) .. ": "
                    .. (h.dead and "fallen" or (h.out > 0 and "in fog" or "lit"))
                    .. ", sight " .. math.floor(BlzGetUnitRealField(h.unit, UNIT_RF_SIGHT_RADIUS)))
            end
        end)

        TimerStart(CreateTimer(), TICK, true, tick)
        TimerStart(CreateTimer(), TICK, true, watchFallen)
        say("The Last Lantern v{VERSION}. Choose a hero, then pick up the Spirit Flame. K: character, B: spells, I: bag, F1: your hero. -name names your hero.")
    end

    local originalInitBlizzard = InitBlizzard
    function InitBlizzard()
        originalInitBlizzard()
        TimerStart(CreateTimer(), 0.5, false, function()
            DestroyTimer(GetExpiredTimer())
            local ok, err = pcall(setup)
            if not ok then
                DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "Setup failed: " .. tostring(err))
            end
        end)
    end
end
