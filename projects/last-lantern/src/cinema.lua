-- Short in-game scenes: black bars, the camera on the speaker, a portrait and a line at a time.
-- Every call runs for every player, so all see the same scene. Esc skips it for everyone.
Cinema = { running = false }
do
    local shots, step, timer, finished, skip
    local frozen = {}

    -- every unit holds still, and heroes cannot be hurt, until the scene ends
    local function freeze()
        local g, world = CreateGroup(), GetWorldBounds()
        GroupEnumUnitsInRect(g, world, nil)
        ForGroup(g, function()
            local u = GetEnumUnit()
            local hero = IsUnitType(u, UNIT_TYPE_HERO)
            frozen[#frozen + 1] = { unit = u, hero = hero }
            BlzPauseUnitEx(u, true)
            if hero then SetUnitInvulnerable(u, true) end
        end)
        DestroyGroup(g)
        RemoveRect(world)
    end

    local function thaw()
        for _, f in ipairs(frozen) do
            BlzPauseUnitEx(f.unit, false)
            if f.hero then SetUnitInvulnerable(f.unit, false) end
        end
        frozen = {}
    end

    local function stop()
        if not Cinema.running then return end
        Cinema.running = false
        Music.scene(nil)
        thaw()
        Notice.hide(false)
        PauseTimer(timer)
        EndCinematicScene()
        ResetToGameCamera(0.6)
        ShowInterface(true, 0.6)
        EnableUserControl(true)
        if finished then finished() end
    end

    local function nextShot()
        step = step + 1
        local s = shots[step]
        if not s then
            stop()
            return
        end
        if s.enter then s.enter() end
        if s.cut then
            -- jump there, then drift
            PanCameraToTimed(s.x, s.y, 0)
            SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, s.distance or 1100, 0)
            PanCameraToTimed(s.x, s.y + (s.dy or 0), s.seconds)
        else
            PanCameraToTimed(s.x, s.y, 1.5)
            SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, s.distance or 1100, 2.5)
        end
        SetCinematicScene(FourCC(s.portrait), GetPlayerColor(Player(0)), s.speaker, s.text, s.seconds, s.seconds)
        TimerStart(timer, s.seconds, false, nextShot)
    end

    -- shots: { x, y, portrait (unit type), speaker, text, seconds, distance, cut, dy, enter }
    function Cinema.play(list, done)
        if not skip then
            timer = CreateTimer()
            skip = CreateTrigger()
            for id = 0, 3 do TriggerRegisterPlayerEvent(skip, Player(id), EVENT_PLAYER_END_CINEMATIC) end
            TriggerAddAction(skip, stop)
        end
        shots, step, finished = list, 0, done
        if not Cinema.running then freeze() end
        Cinema.running = true
        Notice.hide(true)
        Gear.hide()
        Travel.hide()
        Sheet.hide()
        Spells.hide()
        Lore.hide()
        Camera.hold()
        ClearTextMessages()
        EnableUserControl(false)
        ShowInterface(false, 0.6)
        nextShot()
    end
end
