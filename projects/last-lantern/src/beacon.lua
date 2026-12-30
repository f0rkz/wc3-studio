-- The beacons are tall obelisks, set in the terrain. Lighting one makes its top erupt and burn.
Beacon = {}
do
    local TOP = 520                  -- how high the flame sits: the obelisk at three and a half times its size
    local FIRE = "Environment\\LargeBuildingFire\\LargeBuildingFire1.mdl"
    local BURST = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrike1.mdl"
    local GLOW = "Doodads\\Cinematic\\OmniLight\\OmniLightOrange.mdl"
    local burning = {}
    local ground

    local function atop(model, x, y, scale)
        ground = ground or Location(x, y)
        MoveLocation(ground, x, y)
        local e = AddSpecialEffect(model, x, y)
        BlzSetSpecialEffectPosition(e, x, y, GetLocationZ(ground) + TOP)
        BlzSetSpecialEffectScale(e, scale)
        return e
    end

    -- eruption: the burst when it is lit by hand, not when a save brings it back
    function Beacon.light(x, y, eruption)
        local key = math.floor(x) .. "," .. math.floor(y)
        if burning[key] then return end
        burning[key] = { atop(FIRE, x, y, 1.6), atop(GLOW, x, y, 6) }
        if eruption then
            DestroyEffect(atop(BURST, x, y, 1.5))
            DestroyEffect(AddSpecialEffect(BURST, x, y))
        end
    end
end
