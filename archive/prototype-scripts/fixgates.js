// WC3 opens a gate by killing it, so "open" must be tracked separately from "destroyed".
const fs = require('fs');
let s = fs.readFileSync('../gates.lua', 'utf8').replace(/\r/g, '');
function swap(from, to) { if (!s.includes(from)) throw new Error('not found: ' + from); s = s.replace(from, to); }
swap(`        local text = "Destroyed"
        if alive(g) then
            text = (g.open and "Open  " or "Closed  ")
                .. math.floor(GetDestructableLife(g.gate)) .. " HP"
        end`, `        local text = "Destroyed"
        if g.open then
            text = "Open  " .. math.floor(g.hp) .. " HP"
        elseif alive(g) then
            text = "Closed  " .. math.floor(GetDestructableLife(g.gate)) .. " HP"
        end`);
swap(`        if not alive(g) then return end
        g.open = not g.open
        ModifyGateBJ(g.open and bj_GATEOPERATION_OPEN or bj_GATEOPERATION_CLOSE, g.gate)
        label(g)`, `        if g.open then
            -- closing restores full health, so put the old damage back
            ModifyGateBJ(bj_GATEOPERATION_CLOSE, g.gate)
            SetDestructableLife(g.gate, g.hp)
            g.open = false
        elseif alive(g) then
            g.hp = GetDestructableLife(g.gate)
            ModifyGateBJ(bj_GATEOPERATION_OPEN, g.gate)
            g.open = true
        end
        label(g)`);
fs.writeFileSync('../gates.lua', s.replace(/\n/g, '\r\n'));
