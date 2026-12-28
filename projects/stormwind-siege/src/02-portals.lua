    -- ---------------- portals (heroes only, so nothing can follow you through)
    local function portal(fromX, fromY, toX, toY, text)
        circle(fromX, fromY)
        onStand(fromX, fromY, text .. " (stand still)", function(u)
            SetUnitPosition(u, toX, toY)
            IssueImmediateOrder(u, "stop")
            if GetLocalPlayer() == GetOwningPlayer(u) then PanCameraToTimed(toX, toY, 0.2) end
        end)
    end

    -- Blacksmith upgrades are lost with the blacksmith and return when it is rebuilt.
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

