const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
function sub(a, b) { if (s.split(a).length !== 2) throw new Error('not exactly once: ' + a); s = s.replace(a, () => b); }
sub('    -- ---------------- gates\n', `    -- Pads work only for a hero who stops on one: walking across does nothing.
    local pads, HOLD = {}, 8      -- quarter seconds of standing still
    local function padTick()
        for _, pad in ipairs(pads) do
            local best = 0
            for _, p in ipairs(players) do
                local id = GetPlayerId(p)
                local hero = heroes[id]
                local on = hero and alive(hero)
                    and (GetUnitX(hero) - pad.x) ^ 2 + (GetUnitY(hero) - pad.y) ^ 2 < 120 ^ 2
                if not on then
                    pad.time[id], pad.used[id] = 0, false
                else
                    local order = GetUnitCurrentOrder(hero)
                    if pad.used[id] then pad.time[id] = 0
                    elseif order == 0 or order == OrderId("holdposition") then
                        pad.time[id] = (pad.time[id] or 0) + 1
                        if pad.time[id] >= HOLD then
                            pad.used[id], pad.time[id] = true, 0
                            pad.action(hero)
                        end
                    else pad.time[id] = 0 end
                    best = math.max(best, pad.time[id])
                end
            end
            if best ~= pad.shown then
                pad.shown = best
                local dots = string.rep(".", math.floor(best / 2))
                SetTextTagText(pad.tag, pad.text .. " " .. dots, 0.024)
            end
        end
    end

    local function onStand(x, y, text, action)
        if #pads == 0 then TimerStart(CreateTimer(), 0.25, true, padTick) end
        local tag = floating(text, x, y)
        pads[#pads + 1] = { x = x, y = y, text = text, tag = tag, action = action,
            time = {}, used = {}, shown = 0 }
    end

    -- ---------------- gates
`);
sub(`        onEnter(sx, sy, function()
            if not g.ready then return end
            g.ready = false
            toggle(g)
            local timer = CreateTimer()
            TimerStart(timer, 2, false, function() g.ready = true; DestroyTimer(timer) end)
        end)
`, `        onStand(sx, sy, "Gate lever: stand still", function() toggle(g) end)
`);
sub(`        floating(text, fromX, fromY)
        onEnter(fromX, fromY, function(u)
`, `        onStand(fromX, fromY, text .. " (stand still)", function(u)
`);
if (s.includes('%')) throw new Error('percent sign crashes the editor');
const at = n => s.indexOf('function ' + n + '(');
for (const n of ['floating', 'alive', 'heroOfUnit']) if (at(n) < 0 || at(n) > at('padTick')) throw new Error('order ' + n);
for (const v of ['players', 'heroes']) if (!new RegExp('local [^\\n=]*\\b' + v + '\\b').test(s.slice(0, at('padTick')))) throw new Error('order ' + v);
if (at('onStand') > s.indexOf('onStand(sx, sy')) throw new Error('order onStand');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
console.log('ok');
