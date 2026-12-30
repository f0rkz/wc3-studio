# Building maps

You need [Node.js](https://nodejs.org). After a fresh clone, run `npm install` once.

    node toolkit/build.js last-lantern             # checks, then writes projects/last-lantern/builds/
    node toolkit/build.js last-lantern --install   # also copies it to the Warcraft III Maps folder
    node toolkit/build.js last-lantern --check     # checks only

Change `version` in the project's `project.json` for every build that leaves your machine.

## A project
| File or folder | Holds |
|---|---|
| `project.json` | Name, version, script order and the routes the build checks |
| `src/` | The map's Lua, joined into one script |
| `map/` | Terrain, doodads and pathing |
| `base/` | The template map |
| `notes/` | Design notes |

## What the checks prove
The build checks block balance, Lua limits, undeclared names and that listed routes can be walked. It does not run
the game, so behaviour is only proven by playing.
