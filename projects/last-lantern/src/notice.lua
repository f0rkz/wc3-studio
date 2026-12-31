-- Notices in the top right instead of chat, and letters for what must not be missed.
-- The frames exist on every machine; what they show is each player's own.
Notice = {}
do
    local SHOWN, LASTS, TICK = 5, 11, 0.25
    local WIDTH, TOP, RIGHT = 0.24, 0.545, 0.8
    local toasts, letters = {}, {}            -- this machine's
    local rows, letter = {}, nil
    local ready, hidden = false, false

    local function plain(text)
        return (string.gsub(string.gsub(string.gsub(text, "|c[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]", ""), "|r", ""), "|n", "\n"))
    end

    local function draw()
        if not ready then return end
        local y = TOP
        for i, row in ipairs(rows) do
            local t = toasts[i]
            BlzFrameSetVisible(row.back, t ~= nil and not hidden)
            if t then
                local height = 0.014 + math.ceil(string.len(plain(t.text)) / 40) * 0.0125
                BlzFrameSetSize(row.back, WIDTH, height)
                BlzFrameSetAbsPoint(row.back, FRAMEPOINT_TOPRIGHT, RIGHT, y)
                BlzFrameSetText(row.text, t.text)
                y = y - height - 0.004
            end
        end
        local l = letters[1]
        BlzFrameSetVisible(letter.page, l ~= nil and not hidden)
        if l then
            BlzFrameSetText(letter.title, "|cff5a1a0a" .. l.title .. "|r")
            BlzFrameSetText(letter.body, "|cff2e210f" .. l.body .. "|r")
        end
    end

    local function textFrame(parent, x, y, width, height)
        local f = BlzCreateFrameByType("TEXT", "NoticeText", parent, "", 0)
        BlzFrameSetPoint(f, FRAMEPOINT_TOPLEFT, parent, FRAMEPOINT_TOPLEFT, x, -y)
        BlzFrameSetSize(f, width, height)
        BlzFrameSetEnable(f, false)
        return f
    end

    local function backdrop(parent, texture, alpha)
        local f = BlzCreateFrameByType("BACKDROP", "NoticeBack", parent, "", 0)
        BlzFrameSetTexture(f, texture, 0, true)
        BlzFrameSetAlpha(f, alpha)
        return f
    end

    local function make()
        if ready then return end
        local root = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
        for i = 1, SHOWN do
            local back = backdrop(root, "Textures\\Black32.blp", 205)
            local text = textFrame(back, 0.008, 0.007, WIDTH - 0.016, 0)
            BlzFrameSetVisible(back, false)
            rows[i] = { back = back, text = text }
        end
        -- the letter: a dark edge with a sheet of parchment on it
        local page = backdrop(root, "Textures\\Black32.blp", 255)
        BlzFrameSetSize(page, 0.34, 0.30)
        BlzFrameSetAbsPoint(page, FRAMEPOINT_CENTER, 0.4, 0.35)
        local sheet = backdrop(page, "ReplaceableTextures\\CameraMasks\\White_mask.blp", 255)
        BlzFrameSetPoint(sheet, FRAMEPOINT_TOPLEFT, page, FRAMEPOINT_TOPLEFT, 0.006, -0.006)
        BlzFrameSetPoint(sheet, FRAMEPOINT_BOTTOMRIGHT, page, FRAMEPOINT_BOTTOMRIGHT, -0.006, 0.006)
        BlzFrameSetVertexColor(sheet, BlzConvertColor(255, 222, 203, 160))
        letter = { page = page, title = textFrame(page, 0.03, 0.028, 0.28, 0.02),
            body = textFrame(page, 0.03, 0.058, 0.28, 0.19) }
        local close = BlzCreateFrame("ScriptDialogButton", page, 0, 0)
        BlzFrameSetSize(close, 0.13, 0.032)
        BlzFrameSetText(close, "Fold it away")
        BlzFrameSetPoint(close, FRAMEPOINT_BOTTOM, page, FRAMEPOINT_BOTTOM, 0, 0.018)
        local clicked = CreateTrigger()
        BlzTriggerRegisterFrameEvent(clicked, close, FRAMEEVENT_CONTROL_CLICK)
        TriggerAddAction(clicked, function()
            if GetTriggerPlayer() == GetLocalPlayer() then
                table.remove(letters, 1)
                BlzFrameSetEnable(close, false)
                BlzFrameSetEnable(close, true)
                draw()
            end
        end)
        BlzFrameSetVisible(page, false)
        ready = true
        TimerStart(CreateTimer(), TICK, true, function()
            for i = #toasts, 1, -1 do
                toasts[i].left = toasts[i].left - TICK
                if toasts[i].left <= 0 then table.remove(toasts, i) end
            end
            draw()
        end)
    end

    -- the frames are made at the start, on every machine alike
    Notice.start = make

    function Notice.tell(p, text, seconds)
        make()
        if GetLocalPlayer() ~= p then return end
        toasts[#toasts + 1] = { text = text, left = seconds or LASTS }
        while #toasts > SHOWN do table.remove(toasts, 1) end
        draw()
    end

    function Notice.say(text, seconds)
        make()
        Notice.tell(GetLocalPlayer(), text, seconds)
    end

    -- into the game's message log (F12), where it stays after the notice has faded
    function Notice.log(p, text)
        DisplayTimedTextToPlayer(p, 0, 0, 6, text)
    end

    -- for everyone; each player folds their own away
    function Notice.letter(title, body)
        make()
        letters[#letters + 1] = { title = title, body = body }
        draw()
    end

    function Notice.hide(on)
        hidden = on
        draw()
    end
end
