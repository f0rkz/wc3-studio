    -- ---------------- gates
    local function standing(g) return GetDestructableLife(g.gate) > 0.405 end

    local function label(g)
        local text = "Destroyed"
        if g.open then
            text = "Open  " .. math.floor(g.hp) .. " HP"
        elseif standing(g) then
            text = "Closed  " .. math.floor(GetDestructableLife(g.gate)) .. " HP"
        end
        SetTextTagText(g.tag, text, 0.024)
    end

    local function toggle(g)
        if g.open then
            ModifyGateBJ(bj_GATEOPERATION_CLOSE, g.gate)
            SetDestructableLife(g.gate, g.hp)
            g.open = false
        elseif standing(g) then
            g.hp = GetDestructableLife(g.gate)
            ModifyGateBJ(bj_GATEOPERATION_OPEN, g.gate)
            g.open = true
        end
        label(g)
    end

    local function addGate(d)
        local id = GetDestructableTypeId(d)
        if id == FourCC("YT20") or id == FourCC("YT22") then
            SetDestructableInvulnerable(d, true)
            return
        end
        if id ~= FourCC("LTg1") and id ~= FourCC("LTg3") then return end
        local x, y = GetDestructableX(d), GetDestructableY(d)
        local g = { gate = d, open = false, hp = GATE_HP, ready = true }
        SetDestructableInvulnerable(d, false)
        SetDestructableMaxLife(d, GATE_HP)
        SetDestructableLife(d, GATE_HP)
        g.tag = floating("", x, y)
        label(g)

        gates[#gates + 1] = g
        g.x, g.y = x, y
        if math.abs(x) < 4000 and y > 0 then          -- an inner gate, worked by its wardens
            local level = y < 2000 and 1 or 2
            g.level, g.name = level, level == 1 and "upper gate" or "citadel gate"
            inner[level] = g
            return
        end
        local sx, sy = 5630, 554                              -- east
        if y < -5000 then sx, sy = -872, -4990                -- south
        elseif x < 0 then sx, sy = -5630, -1206 end           -- harbour
        circle(sx, sy)
        onStand(sx, sy, "Gate lever: stand still", function() toggle(g) end)
        SIDES[y < -5000 and 1 or x < 0 and 2 or 3].gate = g
    end

    local function passable(g) return g.open or not standing(g) end

    -- Can one walk between two levels? `outer` is the outer gate in question, if any.
    local function connected(a, b, outer)
        for level = math.min(a, b), math.max(a, b) - 1 do
            local g = level == -1 and outer or inner[level]
            if g and not passable(g) then return false end
        end
        return true
    end

    -- Fallen towers come back as bare scout towers in the next break.
    local function raiseTowers()
        for _, t in ipairs(towers) do
            if not alive(t.unit) then
                t.unit = CreateUnit(guard, FourCC("hwtw"), t.x, t.y, 270)
                BlzSetUnitMaxHP(t.unit, 900)
                SetWidgetLife(t.unit, 900)
            end
        end
    end

