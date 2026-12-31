-- Things a hero uses: right-click a lever, plate or brazier, walk up, and it triggers. The order is
-- remembered by where it points, so scenery that cannot be targeted works the same as a lever.
Interact = {}
do
    local CLICK, REACH = 180, 200      -- how near the click must land, and how near the hero must come
    local game
    local things, wanted = {}, {}      -- wanted: hero unit -> the thing it was sent to

    -- use(hero) is called on arrival; thing.off stops further use
    function Interact.add(x, y, use)
        local thing = { x = x, y = y, use = use }
        things[#things + 1] = thing
        return thing
    end

    function Interact.remove(thing)
        for i, t in ipairs(things) do
            if t == thing then
                table.remove(things, i)
                break
            end
        end
        for u, t in pairs(wanted) do
            if t == thing then wanted[u] = nil end
        end
    end

    function Interact.lever(x, y)
        local lever = CreateDestructable(FourCC("DTlv"), x, y, 270, 1.4, 0)
        SetDestructableInvulnerable(lever, true)
        return lever
    end

    function Interact.pull(lever) SetDestructableAnimation(lever, "death") end
    function Interact.restore(lever) SetDestructableAnimation(lever, "stand") end

    local function ordered(u)
        wanted[u] = nil
        local order = GetIssuedOrderId()
        if order ~= OrderId("smart") and order ~= OrderId("move") then return end
        -- a thing may be a unit to talk to: thing.unit
        local person = GetOrderTargetUnit()
        if person then
            for _, thing in ipairs(things) do
                if thing.unit == person and not thing.off then
                    wanted[u] = thing
                    return
                end
            end
            return
        end
        local x, y
        local target = GetOrderTargetDestructable()
        if target then x, y = GetDestructableX(target), GetDestructableY(target)
        elseif GetOrderTargetItem() then return
        else x, y = GetOrderPointX(), GetOrderPointY() end
        local best, nearest = nil, 0
        for _, thing in ipairs(things) do
            if not thing.off and (not thing.can or thing.can(u)) then
                -- the thing itself, or the name over it, which the camera shows as further north
                local dx, dy = x - thing.x, y - thing.y
                local far = dx * dx + dy * dy
                if thing.name then far = math.min(far, dx * dx + (dy - thing.name) * (dy - thing.name)) end
                local reach = thing.click or CLICK
                if far <= reach * reach and (not best or far < nearest) then best, nearest = thing, far end
            end
        end
        wanted[u] = best
    end

    function Interact.tick()
        for _, h in ipairs(game.party) do
            local thing = wanted[h.unit]
            if thing and not h.dead and game.near(GetUnitX(h.unit), GetUnitY(h.unit), thing.x, thing.y, thing.reach or REACH) then
                wanted[h.unit] = nil
                if not thing.off then thing.use(h) end
            end
        end
    end

    function Interact.start(context)
        game = context
        local t = CreateTrigger()
        for _, p in ipairs(game.players) do
            TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, nil)
            TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, nil)
            TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_ORDER, nil)
        end
        TriggerAddAction(t, function() ordered(GetTriggerUnit()) end)
    end
end
