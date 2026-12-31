-- The middle of chapter one: the drowned mill, Bram's walk home, the camp and its vote, and the barrow
-- under the empty grave. Steps run in order: mill, escort, camp, barrow, done. The expedition passes in
-- its creature helpers as "kit".
Chapter = {}
do
    local GATE_KEEPERS, GATE_BACKROAD = 2, 3     -- order of the gates in layout.json
    -- the rhyme on the mill gives the order: falls, runs, sleeps
    local SLUICES = {
        { x = 2450, y = -3300, name = "Still sluice", order = 3 },
        { x = 3200, y = -3550, name = "Running sluice", order = 2 },
        { x = 2750, y = -3900, name = "Falling sluice", order = 1 },
    }
    local STIRRED_MOST = 3     -- wrong levers stop raising more once this many waves' worth stand
    local RHYME = "Wake the water that falls, then the water that runs. Leave what sleeps for last."

    local game, kit
    local stage, turned = "mill", 0
    local heard = false
    local bram, bramTimer = nil, 0
    local choice, votes, panels = nil, {}, {}
    local graveTag, gateTag
    local inside, skeletons, warden, raised = false, nil, nil, false
    local stirred = {}         -- what the sluices have raised
    local mouth = nil

    -- a crypt door over the empty grave, once the story has opened it
    local function openGrave()
        if not mouth then
            local x, y = game.places.grave[1], game.places.grave[2]
            mouth = AddSpecialEffect("Doodads\\Dungeon\\Terrain\\CaveGate\\CaveGate.mdl", x, y + 40)
            BlzSetSpecialEffectScale(mouth, 0.6)
            BlzSetSpecialEffectYaw(mouth, 4.712)
        end
        SetTextTagText(graveTag, "The open grave: right-click", 0.024)
    end

    local function at(name)
        local p = game.places[name]
        return p[1], p[2]
    end

    local function scene(speaker, portrait, x, y, lines, done)
        local shots = {}
        for _, line in ipairs(lines) do
            shots[#shots + 1] = { x = x, y = y, portrait = line[3] or portrait, speaker = line[2] or speaker,
                seconds = 7, text = line[1] }
        end
        Cinema.play(shots, done)
    end

    local function reward(gold)
        for _, p in ipairs(game.players) do
            SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + gold)
        end
    end
    Chapter.reward = reward

    function Chapter.choice() return choice end
    function Chapter.stage() return stage end

    function Chapter.pack()
        local list = {}
        if stage ~= "mill" then list[#list + 1] = "mill" end
        if stage == "barrow" or stage == "done" then
            list[#list + 1] = "camp"
            list[#list + 1] = choice or "confront"
        end
        if stage == "done" then list[#list + 1] = "barrow" end
        return list
    end

    function Chapter.restore(set)
        if not (set.mill or set.camp or set.barrow) then return end
        stage, turned = "escort", #SLUICES
        for _, s in ipairs(SLUICES) do
            s.turned = true
            Interact.pull(s.lever)
            SetTextTagText(s.tag, "Open", 0.024)
        end
        game.openGate(GATE_BACKROAD)
        if not (set.camp or set.barrow) then return end
        stage, choice = "barrow", set.watch and "watch" or "confront"
        local x, y = at("camp")
        SetUnitPosition(bram, x - 260, y)
        openGrave()
        if set.barrow then
            stage = "done"
            game.openGate(GATE_KEEPERS)
            SetTextTagText(gateTag, "", 0.024)
            SetTextTagText(graveTag, "", 0.024)
        end
    end

    -- ---- the sluices
    local function drain()
        if stage ~= "mill" then return end
        stage, turned = "escort", #SLUICES
        for _, s in ipairs(SLUICES) do SetTextTagText(s.tag, "Open", 0.024) end
        game.openGate(GATE_BACKROAD)
        local gate = LAYOUT.gates[GATE_BACKROAD]
        PingMinimap(gate[1], gate[2], 8)
        game.say("|cffffcc00The back road is open, west of the mill: a short way home to Emberwatch. It is marked on the minimap.|r")
        local mx, my = at("mill")
        game.setCheckpoint(mx, my)
        game.standingTorch(mx - 100, my)
        kit.encounter(2112, -4500, 600, function(n) return kit.group(2112, -4650, n + 1, 1) end)
        scene("Bram", "nvil", GetUnitX(bram), GetUnitY(bram), {
            { "The back road's draining. Three nights I've sat here watching it drown." },
            { "Walk me home to Emberwatch. Keep me near your light and I'll tell what I saw." },
        })
    end

    local function stir(x, y, wanted)
        local standing = {}
        for _, u in ipairs(stirred) do
            if kit.alive(u) then standing[#standing + 1] = u end
        end
        stirred = standing
        local room = STIRRED_MOST * (#game.party + 1) - #stirred
        if room <= 0 then return end
        for _, u in ipairs(kit.group(x, y, math.min(wanted, room), 0)) do stirred[#stirred + 1] = u end
    end

    -- a lever pulled out of order springs back with the others
    local function pullSluice(s)
        if stage ~= "mill" or s.turned then return end
        local n = #game.party
        if s.order == turned + 1 then
            turned, s.turned = turned + 1, true
            Interact.pull(s.lever)
            SetTextTagText(s.tag, "Open", 0.024)
            game.say("The sluice groans open. " .. turned .. " of " .. #SLUICES .. ".")
            if turned == #SLUICES then drain() return end
            stir(s.x, s.y + 250, n)
        else
            turned = 0
            for _, o in ipairs(SLUICES) do
                o.turned = false
                Interact.restore(o.lever)
                SetTextTagText(o.tag, o.name, 0.024)
            end
            game.say("|cffff8040Wrong water. The levers spring back, and the fog stirs.|r  " .. RHYME)
            stir(s.x, s.y + 250, n + 1)
        end
    end

    -- ---- Bram follows the Spirit Flame home
    local function enterBarrowStep()
        stage = "barrow"
        openGrave()
        game.say("|cffffcc00Objective: go down into the empty grave beside the first fight's glade.|r")
    end

    local function decide(result)
        if stage ~= "camp" or choice then return end
        choice = result
        for _, panel in pairs(panels) do BlzFrameSetVisible(panel, false) end
        local x, y = at("camp")
        if result == "confront" then
            for _, h in ipairs(game.party) do SetHeroLevel(h.unit, GetHeroLevel(h.unit) + 1, true) end
            scene("Old Tamsin", "nvl2", x + 260, y, {
                { "Yes. My knife. Light that beacon and what sleeps under this valley turns over." },
                { "You will go anyway. Then find the Keeper's Flame in the grave, and go knowing." },
            }, enterBarrowStep)
        else
            reward(250)
            scene("Old Tamsin", "nvl2", x + 260, y, {
                { "Poor Bram. Here, take coin for the road, and think no more about it." },
                { "Watch Tamsin's hands. We go to the grave, and we say nothing.", "Bram", "nvil" },
            }, enterBarrowStep)
        end
    end

    local function count()
        local confront, watch, waiting = 0, 0, 0
        for i, p in ipairs(game.players) do
            if votes[i] == "confront" then confront = confront + 1
            elseif votes[i] == "watch" then watch = watch + 1
            elseif GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then waiting = waiting + 1 end
        end
        if waiting > 0 then return end
        if confront == watch then decide(votes[1] or "confront")
        else decide(confront > watch and "confront" or "watch") end
    end

    local function askVote()
        for i, p in ipairs(game.players) do
            local panel = Sheet.panel(0.34, 0.20)
            panels[i] = panel
            Sheet.text(panel, 0.035, 0.035, 0.27, "|cffffcc00Bram names Tamsin. What do you do?|r")
            local options = { { "confront", "Confront Tamsin" }, { "watch", "Watch in secret" } }
            for k, o in ipairs(options) do
                local button = Sheet.button(panel, 0.20, 0.038, o[2], function(who)
                    if who ~= p or votes[i] then return end
                    votes[i] = o[1]
                    if GetLocalPlayer() == p then BlzFrameSetVisible(panel, false) end
                    game.say(GetPlayerName(p) .. " votes: " .. o[2] .. ".")
                    count()
                end)
                BlzFrameSetPoint(button, FRAMEPOINT_TOPLEFT, panel, FRAMEPOINT_TOPLEFT, 0.07, -0.072 - (k - 1) * 0.046)
            end
            BlzFrameSetVisible(panel, GetLocalPlayer() == p)
        end
    end

    local function arrive()
        stage = "camp"
        local x, y = at("camp")
        SetUnitPosition(bram, x - 260, y)
        game.setCheckpoint(x, y)
        reward(100)
        scene("Bram", "nvil", x - 260, y, {
            { "I saw Tamsin at the north lamp with a knife out. I ran, and the water rose behind me." },
            { "Three nights alone in the fog. Ask yourselves what the boy really saw.", "Old Tamsin", "nvl2" },
            { "Then ask why the last keeper's grave is empty. There's something under it." },
        }, function()
            game.say("The traders south of the fire will take your coin.")
            askVote()
        end)
    end

    local function tickEscort()
        local x, y = at("camp")
        local lx, ly = game.light()
        -- Bram goes only beside a hero who is carrying the Spirit Flame
        local led = game.carried() and game.near(GetUnitX(bram), GetUnitY(bram), lx, ly, 900)
        if led and game.near(GetUnitX(bram), GetUnitY(bram), x, y, 700) then
            arrive()
            return
        end
        bramTimer = bramTimer - game.tick
        if bramTimer > 0 then return end
        bramTimer = 1
        if not led then
            IssueImmediateOrder(bram, "stop")
            if kit.anyHero(GetUnitX(bram), GetUnitY(bram), 500) then
                kit.once("lantern", "Bram won't take a step into the fog unless the Spirit Flame is carried beside him.")
            end
        elseif not game.near(GetUnitX(bram), GetUnitY(bram), lx, ly, 220) then IssuePointOrder(bram, "move", lx, ly) end
    end

    -- ---- the barrow
    local function descend()
        inside = true
        local x, y = at("barrow")
        SetTextTagText(graveTag, "", 0.024)
        game.moveParty(x, y - 850)
        game.setCheckpoint(x, y - 850)
        game.say("|cffc8a2ffThe barrow. Old lamps still burn down here, and something keeps them company.|r")
    end

    local function takeFlame()
        stage, inside = "done", false
        local x, y = at("barrow")
        scene("Old keeper's voice", "uske", x, y, {
            { "One keeper tends, and the sleeper does not wake. Take the Flame. Choose well what you light with it." },
        }, function()
            local cx, cy = at("crossroads")
            if Gear.gather(x - 1600, y - 1600, x + 1600, y + 1600, cx, cy - 250) > 0 then
                game.say("What was left lying in the barrow has come up with you.")
            end
            game.moveParty(cx, cy)
            game.setCheckpoint(cx, cy)
            game.openGate(GATE_KEEPERS)
            SetTextTagText(gateTag, "", 0.024)
            game.say("|cffffcc00You carry the Keeper's Flame. The Keepers' gate swings wide on the north road.|r")
        end)
    end

    -- the whole party goes down together; anyone who came back up can follow the others in again
    local function useGrave(h)
        if stage == "barrow" and not inside then
            descend()
        elseif stage == "barrow" then
            local x, y = at("barrow")
            SetUnitPosition(h.unit, x, y - 850)
            IssueImmediateOrder(h.unit, "stop")
            if GetLocalPlayer() == h.owner then PanCameraToTimed(x, y - 850, 0) end
        else
            Notice.tell(h.owner, stage == "done" and "The barrow is quiet now." or "The earth here has not been opened.")
        end
    end

    local function tickBarrow()
        local x, y = at("barrow")
        if not inside then return end      -- the way down is the grave itself: see useGrave
        local n = #game.party
        if not skeletons then
            skeletons = {}
            for i = 1, n + 3 do
                skeletons[i] = kit.creature({ "uske", 300, 14 }, x - 250 + math.fmod(i, 4) * 160, y + 100 + math.floor(i / 4) * 130)
            end
        elseif not warden then
            for _, u in ipairs(skeletons) do
                if kit.alive(u) then return end
            end
            warden, raised = kit.creature({ "uabo", 1500 + 900 * n, 28 + 4 * n }, x, y + 300), false
            Scale.mods[warden].boss = true     -- for its loot alone; its strength is as it was
            Music.boss(warden)
            SetUnitScale(warden, 1.6, 1.6, 1.6)
            BlzSetUnitName(warden, "The Grave Warden")
            game.say("|cffff8040The Grave Warden heaves up from the dark, the Flame at its back.|r")
        elseif not kit.alive(warden) then
            reward(200)
            takeFlame()
        elseif not raised and GetWidgetLife(warden) < BlzGetUnitMaxHP(warden) / 2 then
            raised = true
            for i = 1, n + 1 do kit.creature({ "uske", 300, 14 }, x - 300 + i * 120, y - 50) end
            game.say("The Warden stamps, and the dead stand up again.")
        end
    end

    -- after a wipe the barrow fight starts over and Bram waits where the party returns
    function Chapter.reset(x, y)
        skeletons, warden = nil, nil
        if stage == "escort" then SetUnitPosition(bram, x, y + 150) end
    end

    -- true when there was a warden to finish off
    function Chapter.win()
        if warden and kit.alive(warden) then
            KillUnit(warden)
            return true
        end
        return false
    end

    -- for testing: finish the current step
    local function skip()
        local x, y = at("camp")
        if stage == "mill" then drain()
        elseif stage == "escort" then
            game.moveParty(x, y)
            arrive()
        elseif stage == "camp" then decide("confront")
        elseif stage == "barrow" then
            if not inside then descend()
            elseif warden then Chapter.win()
            elseif skeletons then
                for _, u in ipairs(skeletons) do KillUnit(u) end
            end
        end
    end

    function Chapter.tick()
        local cx, cy = at("crossroads")
        if stage == "mill" then
            if kit.anyHero(cx, cy, 450) then
                kit.once("crossroads", "The Keepers' gate is shut across the north road. East, over the water, the old mill still turns.")
            end
            local mx, my = at("mill")
            if kit.anyHero(mx, my, 650) then
                if not heard then
                    heard = true
                    game.say("Three sluices, and a rhyme cut over the mill door:")
                    game.say("|cffc8a2ff" .. RHYME .. "|r")
                end
            end
        elseif stage == "escort" then tickEscort()
        elseif stage == "barrow" then tickBarrow() end
    end

    function Chapter.start(context, helpers)
        game, kit = context, helpers
        local mx, my = at("mill")
        local mill = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("hlum"), mx, my + 300, 270)
        SetUnitInvulnerable(mill, true)
        BlzSetUnitName(mill, "The Drowned Mill")
        for _, s in ipairs(SLUICES) do
            s.lever = Interact.lever(s.x, s.y)
            s.tag = game.label(s.x, s.y + 120, s.name)
            Interact.add(s.x, s.y, function() pullSluice(s) end)
        end
        bram = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("nvil"), mx + 260, my + 100, 200)
        SetUnitInvulnerable(bram, true)
        BlzSetUnitName(bram, "Bram")

        local tx, ty = at("camp")
        -- the tavern is a landmark; buying is done with the traders, into the bag
        local tavern = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("hhou"), tx - 704, ty - 64, 270)
        SetUnitInvulnerable(tavern, true)
        BlzSetUnitSkin(tavern, FourCC("ntav"))
        BlzSetUnitName(tavern, "Emberwatch Tavern")

        -- Emberwatch village: homes and people around the fire, clear of both roads
        local function settle(id, x, y, name)
            local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(id), x, y, 270)
            SetUnitInvulnerable(u, true)
            if name then BlzSetUnitName(u, name) end
        end
        Inn.add(tx - 704, ty + 320, "The Lantern's Rest")
        settle("hhou", tx - 896, ty - 384, "Cottage")
        settle("hhou", tx + 64, ty - 768, "Cottage")
        settle("hhou", tx + 768, ty - 512, "Cottage")
        settle("hbla", tx + 576, ty + 448, "Smithy")
        settle("nvil", tx - 290, ty + 120, "Oren")
        settle("nvlw", tx + 380, ty + 140, "Maud")
        settle("nvlw", tx - 420, ty - 330, "Elsbet")
        settle("nvk2", tx + 480, ty - 360, "Pip")
        settle("hwtw", tx + 192, ty + 640, "The Ember Watch")
        settle("halt", tx + 640, ty + 128, "Keepers' Shrine")
        for _, beast in ipairs({ { "nshe", -760, -160 }, { "nshe", -820, -300 }, { "npig", 250, -720 } }) do
            settle(beast[1], tx + beast[2], ty + beast[3])
        end
        game.standingTorch(tx - 576, ty + 64)
        game.standingTorch(tx + 384, ty - 448)
        game.standingTorch(tx - 384, ty + 320)
        game.standingTorch(tx + 384, ty + 256)

        game.label(1000, -520, "To the old mill")
        game.label(1420, -2170, "Ford: the way to the mill")
        game.label(2112, -4096, "Back road to Emberwatch")
        gateTag = game.label(576, 420, "The Keepers' gate")
        local gx, gy = at("grave")
        graveTag = game.label(gx, gy, "")
        Interact.add(gx, gy, useGrave)
        for _, spot in ipairs({ "barrow" }) do
            local x, y = at(spot)
            game.standingTorch(x - 250, y - 250)
            game.standingTorch(x + 250, y - 250)
            game.standingTorch(x, y + 350)
        end

        local t = CreateTrigger()
        for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(t, p, "-skip", true) end
        TriggerAddAction(t, skip)
    end
end
