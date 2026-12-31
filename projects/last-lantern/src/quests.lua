-- Quests: villagers offer them to a hero who walks up, the journal tracks them, and every player who
-- helped is rewarded. A quest is shared: one acceptance takes it for the whole party.
-- An objective is met when its test says so. A player has helped if one of their heroes was close by when
-- the quest was taken or a step was met (steps with no place count for everyone).
Tasks = {}
do
    local NEAR_GIVER, NEAR_STEP = 230, 1500
    local HORSE = { x = 1900, y = -900 }
    local game, offers = nil, {}       -- offers: per player id, the offer window
    local horseFound, horseTag = false, nil
    local beaconLit = false

    local function stageAtLeast(wanted)
        local order = { mill = 1, escort = 2, camp = 3, barrow = 4, done = 5 }
        return order[Chapter.stage()] >= order[wanted]
    end

    -- x, y are offsets from the village centre
    local QUESTS = {
        {
            name = "The Dark Road", giver = "Old Tamsin", main = true,
            about = "The north beacon is dark. Bring Bram home if he lives, and light it again.",
            gold = 300, xp = 500,
            steps = {
                { text = "Open the sluices at the drowned mill", spot = "mill",
                  test = function() return stageAtLeast("escort") end },
                { text = "Walk Bram home to Emberwatch", spot = "camp",
                  test = function() return stageAtLeast("camp") end },
                { text = "Take the Keeper's Flame from the barrow under the empty grave", spot = "grave", test = function() return stageAtLeast("done") end },
                { text = "Light the north beacon", test = function() return beaconLit end },
            },
        },
        {
            name = "Quiet Graves", giver = "Oren", x = -290, y = 120,
            about = "My father lies with the keepers, and the road past them crawls. Clear it, will you?",
            gold = 150, xp = 250, item = "rst1", itemName = "Studded Grips",
            steps = {
                { text = "Clear the shapes from the glade by the graves", spot = "glade",
                  test = function() return Quest.cleared(2) end },
                { text = "Clear the crossroads", spot = "crossroads",
                  test = function() return Quest.cleared(3) end },
            },
        },
        {
            name = "Cut Wicks", giver = "Elsbet", x = -420, y = -330,
            about = "Lamps don't put themselves out. Start with the dead one by the road north of the fire, and tell me what you find.",
            gold = 150, xp = 250, item = "phea", itemName = "Healing Draught",
            steps = {
                { text = "Find 3 clues along the road", test = function() return Lore.count() >= 3 end,
                  progress = function() return math.min(3, Lore.count()) .. " of 3" end },
            },
        },
        {
            name = "Pip's Wooden Horse", giver = "Pip", x = 480, y = -360,
            about = "I dropped my horse on the hidden path, east of the crossroads. I'm not allowed there.",
            gold = 100, xp = 200, item = "rde1", itemName = "Ringmail",
            steps = {
                { text = "Find the wooden horse on the hidden path", spot = HORSE,
                  test = function() return horseFound end },
            },
        },
        {
            name = "The Drowned Beacon", giver = "Hesta", town = "Ferry Landing", at = { -7680, -4520 },
            about = "The chapel lamp went under with the village. Open the flood gate and light it, if the Ferryman lets you.",
            gold = 400, xp = 700, item = "rin1", itemName = "Oiled Mantle",
            steps = {
                { text = "Turn both sluice winches", spot = "drowned", test = function() return Drowned.drained() end },
                { text = "Put down the Ferryman", spot = "chapel", test = function() return Drowned.bossDead() end },
                { text = "Light the chapel beacon", spot = "chapel", test = function() return Drowned.lit() end },
            },
        },
        {
            name = "Still Out There", giver = "Hesta", town = "Ferry Landing", at = { -7680, -4520 },
            about = "Three of ours never made the boats. If you hear them calling, send them to me.",
            gold = 200, xp = 350, item = "phea", itemName = "Healing Draught",
            steps = {
                { text = "Find the three survivors", spot = "drowned", test = function() return Drowned.found() >= 3 end,
                  progress = function() return Drowned.found() .. " of 3" end },
            },
        },
        {
            name = "The Sunken Bell", giver = "Brother Aldo", town = "Ferry Landing", at = { -7950, -4850 },
            about = "Our bell lies in the water south-west of the houses. Raise it, so the drowned know the hour.",
            gold = 200, xp = 350, item = "rag1", itemName = "Marching Greaves",
            steps = {
                { text = "Raise the sunken bell", spot = "bell", test = function() return Drowned.bell() end },
            },
        },
        {
            name = "The Bone Tide", giver = "Captain Rhosyn", town = "Emberfast", at = { 900, -13800 },
            about = "The dead walk at my gate every hour. My soldiers can hold them, not end them. Find where they rise.",
            gold = 500, xp = 900, item = "rin1", itemName = "Oiled Mantle",
            steps = {
                { text = "Find the source of the dead, south-west of the field", spot = "pit", test = function() return Castle.broken() > 0 or Castle.callerDead() end },
                { text = "Break the three bone totems", spot = "pit", test = function() return Castle.broken() >= 3 end,
                  progress = function() return Castle.broken() .. " of 3" end },
                { text = "Destroy the Bonecaller", spot = "pit", test = function() return Castle.callerDead() end },
            },
        },
        {
            name = "Hold the Gate", giver = "Captain Rhosyn", town = "Emberfast", at = { 900, -13800 },
            about = "While you are here, stand with my soldiers at the south gate and thin them out.",
            gold = 200, xp = 350, item = "phea", itemName = "Healing Draught",
            steps = {
                { text = "Put down 30 of the risen dead", spot = "field", test = function() return Castle.kills() >= 30 end,
                  progress = function() return math.min(30, Castle.kills()) .. " of 30" end },
            },
        },
        {
            name = "The Unburied", giver = "Maren", town = "Cairn Cross", at = { 9600, -2820 },
            about = "Three crypts are sealed on the Downs and something walks between them. Open them, end it, light our lamp.",
            gold = 400, xp = 800, item = "rst1", itemName = "Studded Grips",
            steps = {
                { text = "Open the three crypts", spot = "downs", test = function() return Region.crypts() >= 3 end,
                  progress = function() return Region.crypts() .. " of 3" end },
                { text = "Put down the Unburied", spot = "downs", test = function() return Region.felled("downs") end },
                { text = "Light the Downs beacon", spot = "downs", test = function() return Region.lit("downs") end },
            },
        },
        {
            name = "The Lost Digger", giver = "Tobin", town = "Cairn Cross", at = { 9340, -3140 },
            about = "My brother dug at the eastern crypt and has not come back.",
            gold = 150, xp = 300, item = "rde1", itemName = "Ringmail",
            steps = {
                { text = "Find the digger by the eastern crypt", spot = "cryptEast", test = function() return Region.digger() end },
            },
        },
        {
            name = "Bare Footprints", giver = "Ilsa", town = "Ferry Landing", at = { -7640, -4160 },
            about = "Small bare feet, in frost, going north into Witherwood. Nobody follows them. Will you?",
            gold = 400, xp = 800, item = "rag1", itemName = "Marching Greaves",
            steps = {
                { text = "Follow the three footprints, in order", spot = "witherwood", test = function() return Region.prints() >= 3 end,
                  progress = function() return Region.prints() .. " of 3" end },
                { text = "End the Hollow Child", spot = "witherwood", test = function() return Region.felled("wood") end },
                { text = "Light the Witherwood beacon", spot = "witherwood", test = function() return Region.lit("wood") end },
            },
        },
        {
            name = "The Hunter's Trail", giver = "Ilsa", town = "Ferry Landing", at = { -7640, -4160 },
            about = "A hunter made camp west of the wood road. I have his dog but not him.",
            gold = 150, xp = 300, item = "pman", itemName = "Mana Draught",
            steps = {
                { text = "Find the hunter's camp", spot = "hunter", test = function() return Region.camp() end },
            },
        },
        {
            name = "The Sleeper", giver = "Warden Isolde", town = "Greyfold", at = { 1020, 10970 },
            about = "Light the three outer beacons and the Tower will open. Then finish what the keepers could not.",
            gold = 1000, xp = 1500, item = "rin1", itemName = "Oiled Mantle",
            steps = {
                { text = "Light three beacons to open the Tower", spot = "gatecourt", test = function() return Region.towerOpen() end },
                { text = "Put down the Sleeper", spot = "tower", test = function() return Region.felled("sleeper") end },
                { text = "Light everything, or seal the dark", spot = "tower", test = function() return Region.ending() ~= nil end },
            },
        },
        {
            name = "The Barrow King", giver = "Maren", town = "Cairn Cross", at = { 9600, -2820 },
            about = "Open a crypt and you will find a stair under it. What sleeps at the bottom woke the others.",
            gold = 600, xp = 1000, item = "rst1", itemName = "Studded Grips",
            steps = {
                { text = "Take the party down into the Barrow Crypt", spot = "cryptNorth", test = function() return Dungeons.entered("crypt") end },
                { text = "Pull both bone levers", spot = "cryptHall", test = function() return Dungeons.open("crypt") end },
                { text = "End the Barrow King", spot = "cryptThrone", test = function() return Dungeons.done("crypt") end },
            },
        },
        {
            name = "The Abbot's Keys", giver = "Brother Aldo", town = "Ferry Landing", at = { -7950, -4850 },
            about = "My order kept its records under the chapel. The water took the abbot with them. Bring me the truth, whatever it is.",
            gold = 600, xp = 1100, item = "rde1", itemName = "Ringmail",
            steps = {
                { text = "Take the party down into the Sunken Vault by the chapel", spot = "chapel", test = function() return Dungeons.entered("vault") end },
                { text = "Work the chains in the right order", spot = "vaultHall", test = function() return Dungeons.open("vault") end },
                { text = "Put the Drowned Abbot to rest", spot = "vaultThrone", test = function() return Dungeons.done("vault") end },
            },
        },
        {
            name = "What the Child Carried", giver = "Ilsa", town = "Ferry Landing", at = { -7640, -4160 },
            about = "The prints do not end in the wood. They go under it.",
            gold = 700, xp = 1300, item = "rag1", itemName = "Marching Greaves",
            steps = {
                { text = "Take the party down into the Hollow Roots in Witherwood", spot = "witherwood", test = function() return Dungeons.entered("roots") end },
                { text = "Light the three root braziers with the Spirit Flame", spot = "rootsHall", test = function() return Dungeons.open("roots") end },
                { text = "End the Rootmother", spot = "rootsThrone", test = function() return Dungeons.done("roots") end },
            },
        },
        {
            name = "Under the Walls", giver = "Captain Rhosyn", town = "Emberfast", at = { 900, -13800 },
            about = "My sentries hear digging beneath the keep. Go and look, and take the whole party.",
            gold = 800, xp = 1400, item = "rin1", itemName = "Oiled Mantle",
            steps = {
                { text = "Take the party down into the Undercroft inside Emberfast", spot = "castle", test = function() return Dungeons.entered("under") end },
                { text = "Hold both winches together", spot = "underHall", test = function() return Dungeons.open("under") end },
                { text = "Kill the Tunnel Warden", spot = "underThrone", test = function() return Dungeons.done("under") end },
            },
        },
        {
            name = "The Oath", giver = "Warden Isolde", town = "Greyfold", at = { 1020, 10970 },
            about = "Once the Tower is open, its archive will be too. Read what I was never brave enough to.",
            gold = 1000, xp = 2000, item = "rin1", itemName = "Oiled Mantle",
            steps = {
                { text = "Take the party down into the Keeper's Archive at the Tower", spot = "tower", test = function() return Dungeons.entered("archive") end },
                { text = "Speak the oath in its order", spot = "archiveHall", test = function() return Dungeons.open("archive") end },
                { text = "Satisfy the First Keeper", spot = "archiveThrone", test = function() return Dungeons.done("archive") end },
            },
        },
        -- defences: accepting starts the waves, holding out completes them there and then
        {
            name = "The Sealed Tomb", giver = "Sister Ansa", town = "the Barrow Downs", at = { 15100, 1900 }, defend = "tomb",
            about = "I can sing this seal open, but not while I fight. Stand around me until the song is done. If I fall, it stays shut.",
            gold = 500, xp = 900,
            steps = {
                { text = "Keep Sister Ansa alive while she opens the tomb", test = function() return Defend.won("tomb") end,
                  progress = function() return "wave " .. Defend.wave("tomb") end },
            },
        },
        {
            name = "Cairn Cross Holds", giver = "Elder Wynn", town = "Cairn Cross", at = { 9950, -2500 }, defend = "village",
            about = "The dark means to take us tonight. Say the word when you are ready, and do not let the hall fall.",
            gold = 600, xp = 1000,
            steps = {
                { text = "Defend Cairn Cross Hall from the waves", test = function() return Defend.won("village") end,
                  progress = function() return "wave " .. Defend.wave("village") end },
            },
        },
        -- Wickmere: herbs and cellars first, then the cistern under it all
        {
            name = "Fever in Wickmere", giver = "Healer Mirela", town = "Wickmere", at = { 8650, -13150 }, plague = "herbs",
            about = "Half the town burns with it. I can brew against it, if someone braves the meadows for what I need.",
            gold = 300, xp = 600, item = "pman", itemName = "Mana Draught",
            steps = {
                { text = "Gather Marsh Sage, south-west of town", spot = "herbMarsh", test = function() return Plague.herbs(1) >= 3 end,
                  progress = function() return Plague.herbs(1) .. " of 3" end },
                { text = "Gather Bitter Root, north-east of town", spot = "herbThicket", test = function() return Plague.herbs(2) >= 3 end,
                  progress = function() return Plague.herbs(2) .. " of 3" end },
                { text = "Gather Grave Moss, south-east of town", spot = "herbMeadow", test = function() return Plague.herbs(3) >= 3 end,
                  progress = function() return Plague.herbs(3) .. " of 3" end },
            },
        },
        {
            name = "Rats Below", giver = "Reeve Odile", town = "Wickmere", at = { 9380, -12770 }, plague = "rats",
            about = "Rats in every cellar, fat and bold. Break their nests. The doors are by the cooper's, the chandler's and the miller's.",
            gold = 400, xp = 700, item = "rst1", itemName = "Studded Grips",
            steps = {
                { text = "Clear the cooper's cellar", spot = "cellar1", test = function() return Plague.cleared(1) end },
                { text = "Clear the chandler's cellar", spot = "cellar2", test = function() return Plague.cleared(2) end },
                { text = "Clear the miller's cellar", spot = "cellar3", test = function() return Plague.cleared(3) end },
            },
        },
        {
            name = "The Source", giver = "Healer Mirela", town = "Wickmere", at = { 8650, -13150 }, plague = "cure",
            after = { "Fever in Wickmere", "Rats Below" },
            about = "The brew holds it off, and still they sicken. It is the water. Something is living in the cistern.",
            gold = 800, xp = 1500, item = "rin1", itemName = "Oiled Mantle",
            steps = {
                { text = "Go down the cistern by the well and end the Rat King", spot = "cistern", test = function() return Plague.cleared(4) end },
            },
        },
    }

    local function where(spot)
        if type(spot) == "table" then return spot.x, spot.y end
        local p = game.places[spot]
        return p[1], p[2]
    end

    local function mark(q, spot)
        for _, h in ipairs(game.party) do
            if not spot then q.helpers[h.owner] = true
            else
                local x, y = where(spot)
                if game.near(GetUnitX(h.unit), GetUnitY(h.unit), x, y, NEAR_STEP) then q.helpers[h.owner] = true end
            end
        end
    end

    local function ready(q)
        for _, s in ipairs(q.steps) do
            if not s.met then return false end
        end
        return true
    end

    local function rewardLine(q)
        local line = q.gold .. " gold and " .. q.xp .. " experience"
        if q.itemName then line = line .. ", " .. q.itemName end
        return line
    end

    -- a quest may wait on others
    local function unlocked(q)
        for _, name in ipairs(q.after or {}) do
            for _, other in ipairs(QUESTS) do
                if other.name == name and other.state ~= "done" then return false end
            end
        end
        return true
    end

    local function finish(q)
        q.state = "done"
        if q.plague then Plague.finished(q.plague) end
        game.say("|cffffcc00Quest complete: " .. q.name .. "|r")
        for _, p in ipairs(game.players) do
            if q.helpers[p] then
                SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + q.gold)
                for _, h in ipairs(game.party) do
                    if h.owner == p then
                        AddHeroXP(h.unit, q.xp, true)
                        if q.item then Gear.reward(h, q.item) end
                    end
                end
                Notice.tell(p, "You receive " .. rewardLine(q) .. ".")
            end
        end
    end

    -- a defence was decided: holding out completes its quest there and then
    local function decided(q, won)
        if not won then
            q.state, q.helpers = "new", {}
            game.say("Quest failed: " .. q.name .. ". " .. q.giver .. " will ask again shortly.")
            return
        end
        for _, s in ipairs(q.steps) do s.met = true end
        local x, y = Defend.site(q.defend)
        for _, h in ipairs(game.party) do
            if game.near(GetUnitX(h.unit), GetUnitY(h.unit), x, y, NEAR_STEP) then q.helpers[h.owner] = true end
        end
        finish(q)
    end

    local function accept(q, p)
        if q.state ~= "new" then return end
        if q.defend and not Defend.begin(q.defend, function(won) decided(q, won) end) then return end
        q.state = "active"
        q.helpers[p] = true
        if q.plague then Plague.begin(q.plague) end
        for _, h in ipairs(game.party) do
            if game.near(GetUnitX(h.unit), GetUnitY(h.unit), q.wx, q.wy, NEAR_STEP) then q.helpers[h.owner] = true end
        end
        game.say("|cffffcc00New quest: " .. q.name .. "|r  (J to read it)")
    end

    local function close(w)
        w.quest = nil
        BlzFrameSetVisible(w.panel, false)
    end

    local function makeOffer(p)
        local w = { quest = nil, passed = {} }
        w.panel = Sheet.panel(0.40, 0.26)
        w.title = Sheet.text(w.panel, 0.035, 0.035, 0.33, "")
        w.body = Sheet.text(w.panel, 0.035, 0.068, 0.33, "")
        w.reward = Sheet.text(w.panel, 0.035, 0.150, 0.33, "")
        local yes = Sheet.button(w.panel, 0.13, 0.035, "Accept", function(who)
            if who ~= p or not w.quest then return end
            accept(w.quest, p)
            close(w)
        end)
        BlzFrameSetPoint(yes, FRAMEPOINT_BOTTOMLEFT, w.panel, FRAMEPOINT_BOTTOMLEFT, 0.05, 0.025)
        local no = Sheet.button(w.panel, 0.13, 0.035, "Not now", function(who)
            if who ~= p or not w.quest then return end
            w.passed[w.quest] = true
            close(w)
        end)
        BlzFrameSetPoint(no, FRAMEPOINT_BOTTOMRIGHT, w.panel, FRAMEPOINT_BOTTOMRIGHT, -0.05, 0.025)
        BlzFrameSetVisible(w.panel, false)
        offers[GetPlayerId(p)] = w
    end

    local function offer(w, p, q)
        w.quest = q
        BlzFrameSetText(w.title, "|cffffcc00" .. q.giver .. "|r  -  " .. q.name)
        BlzFrameSetText(w.body, q.about)
        BlzFrameSetText(w.reward, "Reward: " .. rewardLine(q))
        BlzFrameSetVisible(w.panel, GetLocalPlayer() == p)
    end

    -- the mark over a giver: ! has a quest, ? is waiting to pay out
    local function flag(q)
        local mark_ = ""
        if q.state == "new" and unlocked(q) then mark_ = "|cffffcc00!|r"
        elseif q.state == "active" and ready(q) then mark_ = "|cffffcc00?|r" end
        if q.shown ~= mark_ then
            q.shown = mark_
            SetTextTagText(q.tag, mark_, 0.045)
        end
    end

    local function tickGivers()
        for _, p in ipairs(game.players) do
            local w = offers[GetPlayerId(p)]
            for _, q in ipairs(QUESTS) do
                if not q.main then
                    local close_ = false
                    for _, h in ipairs(game.party) do
                        if h.owner == p and not h.dead
                            and game.near(GetUnitX(h.unit), GetUnitY(h.unit), q.wx, q.wy, NEAR_GIVER) then
                            close_ = true
                        end
                    end
                    if close_ and q.state == "new" and not w.quest and not w.passed[q]
                        and unlocked(q)
                        and (not q.defend or Defend.ready(q.defend)) then offer(w, p, q) end
                    if close_ and q.state == "active" and ready(q) and not q.defend then
                        q.helpers[p] = true
                        finish(q)
                    end
                    if not close_ then
                        w.passed[q] = nil
                        if w.quest == q then close(w) end
                    end
                    if w.quest == q and q.state ~= "new" then close(w) end
                end
            end
        end
    end

    function Tasks.tick()
        Defend.tick()
        Plague.tick()
        if not horseFound then
            for _, h in ipairs(game.party) do
                if not h.dead and game.near(GetUnitX(h.unit), GetUnitY(h.unit), HORSE.x, HORSE.y, 220) then
                    horseFound = true
                    SetTextTagText(horseTag, "", 0.024)
                    game.say("A small wooden horse lies in the grass, one leg chipped. You pocket it.")
                    Notice.log(h.owner, Names.of(h.unit) .. " picked up a wooden horse.")
                    break
                end
            end
        end
        for _, q in ipairs(QUESTS) do
            for _, s in ipairs(q.steps) do
                if not s.met and s.test() then
                    s.met = true
                    mark(q, s.spot)
                    if q.state == "active" then
                        game.say("|cffffcc00" .. q.name .. "|r: " .. s.text .. " - done.")
                        if ready(q) and not q.main then game.say("Return to " .. q.giver .. " at " .. (q.town or "Emberwatch") .. ".") end
                    end
                end
            end
        end
        tickGivers()
        for _, q in ipairs(QUESTS) do
            if not q.main then flag(q) end
        end
    end

    function Tasks.pack()
        local list = {}
        for i, q in ipairs(QUESTS) do
            if q.state == "done" then list[#list + 1] = "q_" .. i
            elseif q.state == "active" and not q.main and not q.defend then list[#list + 1] = "qa_" .. i end
        end
        return list
    end

    function Tasks.restore(set)
        if set.road then beaconLit = true end
        for i, q in ipairs(QUESTS) do
            if set["q_" .. i] then
                q.state = "done"
                if q.defend then Defend.restore(q.defend) end
                if q.plague then Plague.finished(q.plague, true) end
                for _, s in ipairs(q.steps) do s.met = true end
            elseif set["qa_" .. i] then
                q.state = "active"
                for _, p in ipairs(game.players) do q.helpers[p] = true end
                if q.plague then Plague.begin(q.plague) end
            end
        end
    end

    -- called once the beacon scene is over
    function Tasks.beacon()
        beaconLit = true
        Tasks.tick()
        local main = QUESTS[1]
        if main.state == "active" then
            mark(main, nil)
            finish(main)
        end
    end

    -- ---- what the journal shows: quests taken or finished, in order
    function Tasks.list()
        local list, finished = {}, {}
        for _, q in ipairs(QUESTS) do
            if q.state ~= "new" then
                local body = "|cffffcc00" .. q.name .. "|r|n" .. q.giver .. (q.state == "done" and "  (complete)" or "")
                    .. "|n|n" .. q.about .. "|n"
                for _, s in ipairs(q.steps) do
                    body = body .. "|n" .. (s.met and "|cff80ff80[done]|r " or "[  ] ") .. s.text
                    if s.progress and not s.met then body = body .. " (" .. s.progress() .. ")" end
                end
                if q.state == "active" and ready(q) and not q.main then
                    body = body .. "|n|nReturn to " .. q.giver .. "."
                end
                body = body .. "|n|nReward: " .. rewardLine(q)
                local into = q.state == "done" and finished or list
                into[#into + 1] = { label = (q.state == "done" and "|cff909090" .. q.name .. "|r" or q.name), body = body }
            end
        end
        for _, entry in ipairs(finished) do list[#list + 1] = entry end
        return list
    end

    function Tasks.start(context)
        game = context
        Defend.start(context)
        -- for testing: "-defend tomb" or "-defend village" goes there and begins
        local trial = CreateTrigger()
        for _, p in ipairs(game.players) do TriggerRegisterPlayerChatEvent(trial, p, "-defend ", false) end
        TriggerAddAction(trial, function()
            local key = string.sub(GetEventPlayerChatString(), 9)
            for _, q in ipairs(QUESTS) do
                if q.defend == key and q.state == "new" then
                    local x, y = Defend.site(key)
                    for i, h in ipairs(game.party) do
                        if not h.dead then SetUnitPosition(h.unit, x - 200 + 100 * i, y - 350) end
                    end
                    PanCameraToTimedForPlayer(GetTriggerPlayer(), x, y, 0)
                    accept(q, GetTriggerPlayer())
                end
            end
        end)
        local cx, cy = game.places.camp[1], game.places.camp[2]
        for _, q in ipairs(QUESTS) do
            q.state, q.helpers = "new", {}
            if q.main then
                q.state = "active"
            else
                if q.at then q.wx, q.wy = q.at[1], q.at[2]
                else q.wx, q.wy = cx + q.x, cy + q.y end
                q.tag = game.label(q.wx + 40, q.wy + 60, "")
            end
        end
        horseTag = game.label(HORSE.x, HORSE.y + 60, "Something in the grass")
        for _, p in ipairs(game.players) do makeOffer(p) end
    end
end
