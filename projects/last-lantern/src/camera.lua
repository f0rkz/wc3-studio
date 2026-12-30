-- The camera stays on each player's own hero, at a fixed height. L (or -camera) lets it go and takes it back.
-- Camera calls only ever touch the local player, so this cannot put players out of step.
Camera = {}
do
    local DISTANCE = 1650
    local locked, ready, was = {}, false, {}

    local function release(id)
        if GetLocalPlayer() == Player(id) then ResetToGameCamera(0.3) end
    end

    local function toggle()
        local id = GetPlayerId(GetTriggerPlayer())
        locked[id] = not locked[id]
        if not locked[id] then release(id) end
        DisplayTimedTextToPlayer(Player(id), 0, 0, 5,
            locked[id] and "Camera follows your hero." or "Camera is free. L to follow again.")
    end

    local function setup()
        ready = true
        for id = 0, 3 do
            locked[id] = true
            local keys = CreateTrigger()
            BlzTriggerRegisterPlayerKeyEvent(keys, Player(id), OSKEY_L, 0, true)
            TriggerAddAction(keys, toggle)
            local chat = CreateTrigger()
            TriggerRegisterPlayerChatEvent(chat, Player(id), "-camera", true)
            TriggerAddAction(chat, toggle)
        end
    end

    -- follows the hero the player has selected (their own, unless testing with several)
    function Camera.tick()
        if not ready then setup() end
        for id = 0, 3 do
            local h = Sheet.current(id)
            if h and locked[id] and GetLocalPlayer() == Player(id) then
                SetCameraTargetController(h.unit, 0, 0, false)
                SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, DISTANCE, was[id] == h.unit and 0.2 or 0)
                was[id] = h.unit
            end
        end
    end

    -- a scene needs the camera to itself; the next tick after it takes hold again
    function Camera.hold()
        for id = 0, 3 do release(id) end
    end
end
