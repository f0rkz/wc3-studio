-- Short in-game scenes: black bars, the camera on the speaker, a portrait and a line at a time.
-- Every call runs for every player, so all see the same scene. Esc skips it for everyone.
Cinema = { running = false }
do
    local shots, step, timer, finished, skip

    local function stop()
        if not Cinema.running then return end
        Cinema.running = false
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
        PanCameraToTimed(s.x, s.y, 1.5)
        SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, s.distance or 1100, 2.5)
        SetCinematicScene(FourCC(s.portrait), GetPlayerColor(Player(0)), s.speaker, s.text, s.seconds, s.seconds)
        TimerStart(timer, s.seconds, false, nextShot)
    end

    -- shots: { x, y, portrait (unit type), speaker, text, seconds, distance }
    function Cinema.play(list, done)
        if not skip then
            timer = CreateTimer()
            skip = CreateTrigger()
            for id = 0, 3 do TriggerRegisterPlayerEvent(skip, Player(id), EVENT_PLAYER_END_CINEMATIC) end
            TriggerAddAction(skip, stop)
        end
        shots, step, finished = list, 0, done
        Cinema.running = true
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
