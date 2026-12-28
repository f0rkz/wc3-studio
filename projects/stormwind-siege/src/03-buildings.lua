    -- ---------------- buildings
    local function place(b)
        b.unit = CreateUnit(guard, FourCC(b.id), b.x, b.y, 270)
        if b.pad then RemoveUnit(b.pad); b.pad = nil end
    end

    local function addBuilding(key, id, name, x, y, barracks, rx, ry)
        local b = { key = key, id = id, name = name, x = x, y = y,
            barracks = barracks, rx = rx, ry = ry }
        buildings[#buildings + 1] = b
        place(b)
        onEnter(x, y, function()
            if alive(b.unit) then return end
            if phase ~= "prep" then say("You can only rebuild between waves.")
            elseif gold() < REBUILD_COST then say("Rebuilding costs " .. REBUILD_COST .. " gold.")
            else
                addGold(-REBUILD_COST)
                place(b)
                if b.key == "smith" then restoreUpgrades() end
                say(b.name .. " rebuilt.")
            end
        end)
        return b
    end

    local function has(key)
        for _, b in ipairs(buildings) do
            if b.key == key then return alive(b.unit) end
        end
        return false
    end

