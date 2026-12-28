---
name: wc3-ingame-testing
description: "How Claude can launch and playtest the WC3 map itself, and check the Lua without an interpreter"
metadata:
  node_type: memory
  type: reference
  originSessionId: 96cf7ca5-60a4-4fbe-9a79-a06ad664aacc
  modified: 2026-12-28T00:29:23.654Z
---

- Launch: `_retail_\x86_64\Warcraft III.exe -launch -windowmode windowed -loadfile "<map>"`; computer-use grant name is `warcraft iii.exe`.
- The game pauses (black screen) unless focused, so full-screen control is needed; wait ~30-60 s, then click to pass "press any key". Minimap clicks move the camera; chat `-ready` / `-wave N` drive waves.
- To find script errors, make a debug copy that wraps `setup()` in `pcall` and prints progress (`wc3-tools/debugmap.js`; define `note` before `setup`).
- Before writing a map run `wc3-tools/luacheck.js` (block balance) and compare `wc3-tools/luaglobals.js` output with the last working script: a new non-native name means a missing function (this happened with `raiseTowers`).

Related: [[wc3-map-file-tooling]]
