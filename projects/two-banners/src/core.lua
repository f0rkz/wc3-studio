-- Two Banners
-- Shared helpers. Players 0-3 are the Alliance (side 1), players 4-7 the Horde (side 2).
T = {}
Game = { version = "{VERSION}", heroes = {}, byPlayer = {} }

function T.after(seconds, fn)
    local timer = CreateTimer()
    TimerStart(timer, seconds, false, function()
        DestroyTimer(timer)
        fn()
    end)
end

-- fn returning true stops it
function T.every(seconds, times, fn)
    local timer, done = CreateTimer(), 0
    TimerStart(timer, seconds, true, function()
        done = done + 1
        if fn() or (times > 0 and done >= times) then DestroyTimer(timer) end
    end)
end

function T.alive(u)
    return u ~= nil and GetUnitTypeId(u) ~= 0 and GetWidgetLife(u) > 0.405
end

function T.side(p)
    local id = GetPlayerId(p)
    if id < 4 then return 1 elseif id < 8 then return 2 end
    return 0
end

function T.near(u, x, y, r)
    local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
    return dx * dx + dy * dy <= r * r
end

local group = CreateGroup()
local function each(x, y, r, want, fn)
    local found = {}
    GroupEnumUnitsInRange(group, x, y, r, nil)
    ForGroup(group, function()
        local u = GetEnumUnit()
        if T.alive(u) and want(u) then found[#found + 1] = u end
    end)
    for _, u in ipairs(found) do fn(u) end
end

function T.enemies(of, x, y, r, fn)
    local p = GetOwningPlayer(of)
    each(x, y, r, function(u) return IsUnitEnemy(u, p) and GetUnitAbilityLevel(u, FourCC("Avul")) == 0 end, fn)
end

function T.allies(of, x, y, r, fn)
    local p = GetOwningPlayer(of)
    each(x, y, r, function(u) return IsUnitAlly(u, p) and GetUnitAbilityLevel(u, FourCC("Avul")) == 0 end, fn)
end

function T.tell(p, text)
    DisplayTimedTextToPlayer(p, 0, 0, 12, text)
end

function T.tellSide(side, text)
    for id = 0, 7 do
        if T.side(Player(id)) == side then T.tell(Player(id), text) end
    end
end

function T.float(u, text)
    local tag = CreateTextTag()
    SetTextTagText(tag, text, 0.022)
    SetTextTagPos(tag, GetUnitX(u) - 40, GetUnitY(u), 90)
    SetTextTagVelocity(tag, 0, 0.03)
    SetTextTagPermanent(tag, false)
    SetTextTagLifespan(tag, 1.6)
    SetTextTagFadepoint(tag, 0.8)
end

function T.effect(model, x, y, seconds)
    local e = AddSpecialEffect(model, x, y)
    if seconds then T.after(seconds, function() DestroyEffect(e) end) else DestroyEffect(e) end
end

function T.on(model, u, seconds, point)
    local e = AddSpecialEffectTarget(model, u, point or "origin")
    if seconds then T.after(seconds, function() DestroyEffect(e) end) else DestroyEffect(e) end
end
