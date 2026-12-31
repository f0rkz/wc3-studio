-- The Shrine of Return: the valley made anew. Heroes keep what they have earned; quests, dungeons and
-- beacons are undone. It saves that and ends the game, and the next one begins fresh at the party's level.
Return = {}
do
    local GATHER, ARMED = 700, 20
    local FOUNTAIN = "Doodads\\Ruins\\Props\\RuinFountain\\RuinFountain.mdl"

    function Return.start(game)
        local p = game.places.altar_reset
        local x, y = p[1], p[2]
        local font = AddSpecialEffect(FOUNTAIN, x, y + 80)
        BlzSetSpecialEffectScale(font, 1.3)
        game.label(x, y + 260, "|cff80d0ffShrine of Return|r")
        game.standingTorch(x - 220, y - 80)
        game.standingTorch(x + 220, y - 80)
        game.flare(x, y, 500)
        local armed = false
        Interact.add(x, y, function()
            for _, h in ipairs(game.party) do
                if not h.dead and not game.near(GetUnitX(h.unit), GetUnitY(h.unit), x, y, GATHER) then
                    game.say("Gather the whole party at the shrine first.")
                    return
                end
            end
            if armed then
                armed = false
                Save.reset()
                return
            end
            armed = true
            game.say("|cffffcc00This undoes every quest, dungeon and beacon. Heroes keep their levels, gear, gold, names "
                .. "and waystones. The game then ends: start the map again. Touch the shrine again within "
                .. ARMED .. " seconds to do it.|r")
            local timer = CreateTimer()
            TimerStart(timer, ARMED, false, function()
                armed = false
                DestroyTimer(timer)
            end)
        end).click = 260
    end
end
