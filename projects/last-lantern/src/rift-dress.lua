-- Dresses the rift for the theme of an opening: a painted floor, and set pieces round each room.
-- The pieces are only for show, so nothing here changes where anyone can walk.
RiftDress = {}
do
    local LOOKS = {
        ["the Scourge"] = { floor = "Adrd", props = {
            "Doodads\\lordaeronsummer\\props\\skullpile\\skullpile0.mdl",
            "Doodads\\lordaeronsummer\\props\\skullpile\\skullpile1.mdl",
            "Doodads\\lordaeronsummer\\props\\ribbones\\ribbones0.mdl",
            "Doodads\\lordaeronsummer\\props\\ribbones\\ribbones2.mdl",
            "Doodads\\northrend\\props\\northrendtombstone\\northrendtombstone0.mdl",
            "Doodads\\northrend\\props\\northrendtombstone\\northrendtombstone1.mdl",
            "Doodads\\cityscape\\props\\citygrave\\citygrave0.mdl",
        } },
        ["the Burning Legion"] = { floor = "Arck", props = {
            "Doodads\\cinematic\\demonfootprint\\demonfootprint0.mdl",
            "Doodads\\cinematic\\runesofguldan\\runesofguldan0.mdl",
            "Doodads\\cinematic\\runesofguldan\\runesofguldan2.mdl",
            "Doodads\\cinematic\\firerocksmall\\firerocksmall.mdl",
            "Doodads\\outland\\props\\altar\\altar.mdl",
        } },
        ["the Sunken Court of the naga"] = { floor = "Agrd", props = {
            "Doodads\\ruins\\water\\coral\\coral0.mdl",
            "Doodads\\ruins\\water\\coral\\coral3.mdl",
            "Doodads\\ruins\\water\\coral\\coral6.mdl",
            "Doodads\\ruins\\props\\ruins_nagacircle\\ruins_nagacircle.mdl",
            "Doodads\\ruins\\props\\ruinsobelisk\\ruinsobelisk0.mdl",
            "Doodads\\ruins\\props\\ruins_shells\\ruins_shells1.mdl",
        } },
        ["the Nerubian Deeps"] = { floor = "Adrt", props = {
            "Doodads\\dungeon\\terrain\\eggsack\\eggsack0.mdl",
            "Doodads\\dungeon\\terrain\\eggsack\\eggsack1.mdl",
            "Doodads\\northrend\\rocks\\north_webrocks\\north_webrocks0.mdl",
            "Doodads\\northrend\\rocks\\north_webrocks\\north_webrocks3.mdl",
            "Doodads\\icecrown\\props\\spiderstatue0\\spiderstatue0.mdl",
        } },
        ["the Blood Horde"] = { floor = "Adrt", props = {
            "Doodads\\lordaeronsummer\\props\\bannerorc\\bannerorc0.mdl",
            "Doodads\\lordaeronsummer\\props\\bannerorc\\bannerorc1.mdl",
            "Doodads\\lordaeronsummer\\props\\skullonstick\\skullonstick0.mdl",
            "Doodads\\lordaeronsummer\\props\\skullonstick\\skullonstick3.mdl",
            "Doodads\\barrens\\props\\taurentotem\\taurentotem0.mdl",
            "Buildings\\Other\\tent1\\tent1.mdl",
        } },
        ["the Frozen Waste"] = { floor = "Arck", props = {
            "Doodads\\icecrown\\rocks\\icecrown_crystal\\icecrown_crystal0.mdl",
            "Doodads\\icecrown\\rocks\\icecrown_crystal\\icecrown_crystal3.mdl",
            "Doodads\\icecrown\\rocks\\iceblock\\iceblock1.mdl",
            "Doodads\\icecrown\\props\\icetorch\\icetorch.mdl",
            "Doodads\\northrend\\rocks\\north_iceclaw\\north_iceclaw2.mdl",
        } },
        ["the Furnace"] = { floor = "Arck", props = {
            "Doodads\\dungeon\\props\\lavacracks\\lavacracks0.mdl",
            "Doodads\\dungeon\\props\\lavacracks\\lavacracks1.mdl",
            "Doodads\\dungeon\\props\\lavacracks\\lavacracks2.mdl",
            "Doodads\\cinematic\\firerocksmall\\firerocksmall.mdl",
            "Doodads\\cinematic\\firepillarmedium\\firepillarmedium.mdl",
        } },
        ["the Betrayed Glade"] = { floor = "Alvd", props = {
            "Doodads\\ruins\\plants\\ruins_shroom\\ruins_shroom0.mdl",
            "Doodads\\ruins\\plants\\ruins_shroom\\ruins_shroom2.mdl",
            "Doodads\\ashenvale\\props\\totem\\totem0.mdl",
            "Doodads\\ashenvale\\props\\totem\\totem1.mdl",
            "Doodads\\ashenvale\\structures\\pillarsruined\\pillarsruined.mdl",
        } },
        ["the Dreadlord's Parlour"] = { floor = "Adrd", props = {
            "Doodads\\ruins\\props\\ruinsbloodyaltar\\ruinsbloodyaltar0.mdl",
            "Doodads\\ruins\\props\\brazier\\brazier0.mdl",
            "Doodads\\ruins\\props\\statuebroken\\statuebroken0.mdl",
            "Doodads\\ruins\\props\\statuebroken\\statuebroken1.mdl",
            "Doodads\\lordaeronsummer\\props\\cauldronwithheads\\cauldronwithheads0.mdl",
        } },
        ["the Wild Hunt"] = { floor = "Agrs", props = {
            "Doodads\\barrens\\props\\barrens_bones\\barrens_bones0.mdl",
            "Doodads\\barrens\\props\\barrens_bones\\barrens_bones3.mdl",
            "Doodads\\barrens\\props\\barrens_bones\\barrens_bones6.mdl",
            "Doodads\\barrens\\props\\centaurtotem\\centaurtotem0.mdl",
            "Buildings\\Other\\centaurtent\\centaurtent.mdl",
        } },
        ["the Outlaw Hold"] = { floor = "Adrg", props = {
            "Buildings\\Other\\cratesunit\\cratesunit.mdl",
            "Buildings\\Other\\barrelsunit\\barrelsunit.mdl",
            "Buildings\\Other\\tent1\\tent1.mdl",
            "Doodads\\northrend\\props\\firepit\\firepit.mdl",
            "Doodads\\lordaeronsummer\\props\\cageempty\\cageempty.mdl",
        } },
        ["the Drowned Shoals"] = { floor = "Avin", props = {
            "Doodads\\ruins\\props\\ruins_shells\\ruins_shells0.mdl",
            "Doodads\\ruins\\props\\ruins_shells\\ruins_shells4.mdl",
            "Doodads\\ruins\\props\\ruins_shells\\ruins_shells7.mdl",
            "Doodads\\ruins\\water\\coral\\coral1.mdl",
            "Doodads\\ruins\\water\\coral\\coral5.mdl",
            "Doodads\\barrens\\props\\barrens_bones\\barrens_bones2.mdl",
        } },
    }
    local ROOMS = { "riftIn", "riftA", "riftB", "riftC", "riftD", "riftE", "riftThrone" }     -- in the order joined
    local STEP = 128
    local props, floor = {}, {}

    -- how far a point is from the straight line between two rooms
    local function apart(x, y, a, b)
        local dx, dy = b[1] - a[1], b[2] - a[2]
        local t = ((x - a[1]) * dx + (y - a[2]) * dy) / (dx * dx + dy * dy)
        t = math.max(0, math.min(1, t))
        local ex, ey = x - a[1] - t * dx, y - a[2] - t * dy
        return math.sqrt(ex * ex + ey * ey)
    end

    local function inTheWay(places, x, y)
        for i = 2, #ROOMS do
            if apart(x, y, places[ROOMS[i - 1]], places[ROOMS[i]]) < 330 then return true end
        end
        return false
    end

    local function paint(cx, cy, reach, tile)
        for i = -reach, reach, STEP do
            for j = -reach, reach, STEP do
                local x, y = cx + i, cy + j
                -- patchy, so the rock underneath still shows
                if i * i + j * j <= reach * reach and GetRandomInt(1, 100) <= 60 then
                    floor[#floor + 1] = { x = x, y = y, tile = GetTerrainType(x, y), look = GetTerrainVariance(x, y) }
                    SetTerrainType(x, y, tile, -1, 1, 0)
                end
            end
        end
    end

    local function set(places, cx, cy, reach, count, models)
        local level = GetTerrainCliffLevel(cx, cy)
        local turn = GetRandomReal(0, 6.28)
        for k = 1, count do
            local angle = turn + 6.28 * k / count + GetRandomReal(-0.15, 0.15)
            local far = reach * GetRandomReal(0.66, 0.82)
            local x, y = cx + far * math.cos(angle), cy + far * math.sin(angle)
            if GetTerrainCliffLevel(x, y) == level and not inTheWay(places, x, y) then
                local e = AddSpecialEffect(models[GetRandomInt(1, #models)], x, y)
                BlzSetSpecialEffectYaw(e, GetRandomReal(0, 6.28))
                props[#props + 1] = e
            end
        end
    end

    function RiftDress.off()
        for _, e in ipairs(props) do
            BlzSetSpecialEffectZ(e, -3000)     -- out of sight before any dying animation
            DestroyEffect(e)
        end
        -- newest first, so that where patches overlap the oldest ground wins
        for i = #floor, 1, -1 do
            local f = floor[i]
            SetTerrainType(f.x, f.y, f.tile, f.look, 1, 0)
        end
        props, floor = {}, {}
    end

    function RiftDress.on(places, theme)
        RiftDress.off()
        local look = LOOKS[theme]
        if not look then return end
        for i = 2, #ROOMS do     -- the entrance is left bare
            local p, last = places[ROOMS[i]], i == #ROOMS
            paint(p[1], p[2], last and 768 or 512, FourCC(look.floor))
            set(places, p[1], p[2], last and 1100 or 800, last and 16 or 11, look.props)
        end
    end
end
