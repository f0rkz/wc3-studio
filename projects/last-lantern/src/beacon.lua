-- The beacons are tall obelisks, set in the terrain. Lighting one makes its top erupt and burn.
Beacon = {}
do
    local TOP, FULL = 520, 3.5       -- how high the flame sits on an obelisk at its full size
    local FIRE = "Environment\\LargeBuildingFire\\LargeBuildingFire1.mdl"
    local BURST = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrike1.mdl"
    local GLOW = "Doodads\\Cinematic\\OmniLight\\OmniLightOrange.mdl"
    local burning = {}
    local ground

    local function atop(model, x, y, scale, height)
        ground = ground or Location(x, y)
        MoveLocation(ground, x, y)
        local e = AddSpecialEffect(model, x, y)
        BlzSetSpecialEffectPosition(e, x, y, GetLocationZ(ground) + height)
        BlzSetSpecialEffectScale(e, scale)
        return e
    end

    -- eruption: the burst when it is lit by hand, not when a save brings it back.
    -- size: the obelisk's scale, for the small ones
    function Beacon.light(x, y, eruption, size)
        local k = (size or FULL) / FULL
        local height = TOP * k
        local key = math.floor(x) .. "," .. math.floor(y)
        if burning[key] then return end
        burning[key] = { atop(FIRE, x, y, 1.6 * k, height), atop(GLOW, x, y, 6 * k, height) }
        if eruption then
            DestroyEffect(atop(BURST, x, y, 1.5 * k, height))
            local foot = AddSpecialEffect(BURST, x, y)
            BlzSetSpecialEffectScale(foot, k)
            DestroyEffect(foot)
        end
    end
end
