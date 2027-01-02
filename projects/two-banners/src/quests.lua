
-- Two quests in each faction's first town, shared by the whole faction. Walk up to the giver to take
-- one and to claim the reward.
Quests = {}
do
    local REWARD_XP, REWARD_GOLD = 250, 100
    local ITEM = "Objects\\InventoryItems\\TreasureChest\\treasurechest.mdl"
    local SIDES = {
        { town = "Eagle's Rest",
            { giver = "nvlw", name = "Raiders at the Nests", need = 8, kind = "kill",
                ask = "Gnolls are raiding the gryphon nests. Put down eight of them.", goal = "Gnolls slain" },
            { giver = "nvil", name = "The Stolen Eggs", need = 4, kind = "gather",
                ask = "They have stashed gryphon eggs among the crags. Bring back four.", goal = "Eggs recovered" } },
        { town = "Sunscar",
            { giver = "ogru", name = "Thieves at the Spires", need = 8, kind = "kill",
                ask = "Quilboar have overrun the spires. Cut down eight of them.", goal = "Quilboar slain" },
            { giver = "opeo", name = "Stolen Totems", need = 4, kind = "gather",
                ask = "Those pigs dragged our totems to the spires. Bring back four.", goal = "Totems recovered" } },
    }
    local frame

    local function refresh()
        local side = T.side(GetLocalPlayer())
        if not SIDES[side] or not frame then return end
        local lines = {}
        for _, q in ipairs(SIDES[side]) do
            if q.state == "taken" then
                lines[#lines + 1] = "|cffffcc00" .. q.name .. "|r|n " .. q.goal .. ": " .. q.have .. " / " .. q.need
            elseif q.state == "ready" then
                lines[#lines + 1] = "|cffffcc00" .. q.name .. "|r|n Return to " .. SIDES[side].town
            end
        end
        BlzFrameSetText(frame, table.concat(lines, "|n"))
    end

    local function mark(q)
        local text = q.state == "new" and "|cffffcc00!|r" or q.state == "ready" and "|cffffcc00?|r" or ""
        SetTextTagText(q.tag, text, 0.045)
    end

    local function progress(side, q)
        q.have = q.have + 1
        if q.have >= q.need then
            q.state = "ready"
            T.tellSide(side, "|cffffcc00" .. q.name .. "|r is done. Return to " .. SIDES[side].town .. ".")
        end
        mark(q)
        refresh()
    end

    function Quests.killed(side)
        for _, q in ipairs(SIDES[side] or {}) do
            if q.kind == "kill" and q.state == "taken" then progress(side, q) end
        end
    end

    local function scatter(side, q)
        local p = LAYOUT.places[SIDES[side].town .. " area"]
        for i = 1, q.need do
            local angle = i * 6.283 / q.need
            local x, y = p[1] + 650 * math.cos(angle), p[2] + 450 * math.sin(angle)
            local e = AddSpecialEffect(ITEM, x, y)
            T.every(0.3, 0, function()
                for _, h in pairs(Game.byPlayer) do
                    if h.kit.side == side and T.alive(h.unit) and T.near(h.unit, x, y, 150) then
                        DestroyEffect(e)
                        progress(side, q)
                        return true
                    end
                end
            end)
        end
    end

    local function reward(side, q)
        q.state = "done"
        mark(q)
        for _, h in pairs(Game.byPlayer) do
            if h.kit.side == side then
                AddHeroXP(h.unit, REWARD_XP, true)
                AdjustPlayerStateBJ(REWARD_GOLD, h.owner, PLAYER_STATE_RESOURCE_GOLD)
            end
        end
        T.tellSide(side, "|cff60ff60Quest complete: " .. q.name .. "|r (" .. REWARD_XP .. " experience, " .. REWARD_GOLD .. " gold)")
        refresh()
    end

    local function visit()
        for side, list in ipairs(SIDES) do
            for _, q in ipairs(list) do
                if q.state == "new" or q.state == "ready" then
                    for _, h in pairs(Game.byPlayer) do
                        if h.kit.side == side and T.alive(h.unit) and T.near(h.unit, q.x, q.y, 220) then
                            if q.state == "ready" then
                                reward(side, q)
                            else
                                q.state, q.have = "taken", 0
                                T.tellSide(side, "|cffffcc00" .. q.name .. "|r: " .. q.ask)
                                mark(q)
                                if q.kind == "gather" then scatter(side, q) end
                                refresh()
                            end
                            break
                        end
                    end
                end
            end
        end
    end

    function Quests.greet(p)
        local side = SIDES[T.side(p)]
        if side then
            T.tell(p, "Seek out |cffffcc00" .. side.town .. "|r, north along the road from your capital. Work waits there.")
        end
        refresh()
    end

    function Quests.start()
        for _, list in ipairs(SIDES) do
            local p = LAYOUT.places[list.town]
            for i, q in ipairs(list) do
                q.x, q.y = p[1] + (i == 1 and -300 or 300), p[2]
                q.state, q.have = "new", 0
                local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(q.giver), q.x, q.y, 270)
                UnitAddAbility(u, FourCC("Avul"))
                SetUnitMoveSpeed(u, 0)
                q.tag = CreateTextTag()
                SetTextTagPos(q.tag, q.x - 15, q.y, 190)
                SetTextTagPermanent(q.tag, true)
                mark(q)
            end
        end
        frame = BlzCreateFrameByType("TEXT", "QuestTracker", BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), "", 0)
        BlzFrameSetAbsPoint(frame, FRAMEPOINT_TOPLEFT, 0.01, 0.52)
        BlzFrameSetSize(frame, 0.26, 0.12)
        BlzFrameSetEnable(frame, false)
        TimerStart(CreateTimer(), 0.5, true, visit)
    end
end
