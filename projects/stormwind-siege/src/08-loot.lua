    -- ---------------- loot
    local LOOT = {
        common = { color = "|cffffffff", "pghe", "pgma", "rin1", "rag1", "rst1", "clsd", "rnsp", "gcel", "rat6", "rde2" },
        uncommon = { color = "|cff1eff00", "rde4", "evtl", "penr", "prvt", "rat9", "rlif", "cnob" },
        rare = { color = "|cff3090ff", "belv", "bgst", "ciri", "lhst", "afac", "sbch", "brac", "rwiz", "hcun", "hval", "mcou" },
        epic = { color = "|cffc050ff", "ratc", "kpin", "lgdh", "war2", "odef", "pmna", "spsh", "ratf", "desc", "ofro", "ckng", "modt" },
    }
    local DROP_CHANCE = { ugho = 6, ucry = 12, uabo = 30 }

    local function drop(tier, x, y)
        local pool = LOOT[tier]
        local item = CreateItem(FourCC(pool[GetRandomInt(1, #pool)]), x + GetRandomReal(-40, 40), y)
        local name = pool.color .. GetItemName(item) .. "|r"
        BlzSetItemName(item, name)
        local tag = CreateTextTag()
        SetTextTagText(tag, name, 0.022)
        SetTextTagPos(tag, x - 90, y, 60)
        SetTextTagPermanent(tag, false)
        SetTextTagLifespan(tag, 10)
        SetTextTagFadepoint(tag, 7)
        if tier == "rare" or tier == "epic" then say("Loot dropped: " .. name) end
    end

    local function lootFrom(u)
        local x, y = GetUnitX(u), GetUnitY(u)
        local boss = bossOf(u)
        if boss then
            if boss.major then
                for _ = 1, #players do drop("epic", x, y) end
                drop("rare", x, y)
            else
                drop(wave < 4 and "uncommon" or "rare", x, y)
                drop("common", x, y)
            end
            return
        end
        local chance = 0
        if GetUnitTypeId(u) == FourCC("ugho") then chance = DROP_CHANCE.ugho
        elseif GetUnitTypeId(u) == FourCC("ucry") then chance = DROP_CHANCE.ucry
        elseif GetUnitTypeId(u) == FourCC("uabo") then chance = DROP_CHANCE.uabo end
        if GetRandomInt(1, 100) > chance then return end
        local roll = GetRandomInt(1, 100)
        drop(roll <= 60 and "common" or roll <= 87 and "uncommon" or roll <= 97 and "rare" or "epic", x, y)
    end

