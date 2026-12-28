# WC3 Studio

Projects, tools and AI workflows for building Warcraft III Reforged maps, scenarios and campaigns.

## Build a map

    node toolkit/build.js stormwind-siege            # checks, then writes projects/<id>/builds/
    node toolkit/build.js stormwind-siege --install  # also copies it to the Warcraft III Maps folder
    node toolkit/build.js stormwind-siege --check    # checks only

Change `version` in the project's `project.json` for every build that leaves your machine.

## Layout

| Folder | Holds |
|---|---|
| `core/` | Map archive, pathing and script-check libraries |
| `toolkit/` | Commands run by people or AI |
| `projects/<id>/` | One map: `project.json`, `src/` (Lua), `map/` (terrain, doodads, pathing), `base/` (template map), `notes/` |
| `library/` | Reusable catalogs (and, later, game systems) |
| `docs/` | What we have learned about the file formats and in-game testing |
| `archive/` | The prototype's one-off scripts |

## Roadmap

1. **Foundation** (done): tools, repository, Stormwind built from source.
2. **AI toolset**: the tools as an MCP server (build, validate, preview, launch, playtest).
3. **New projects**: a starter template and reusable systems taken from Stormwind.
4. **Campaigns**: linked maps with heroes carried between them. Untested: campaign files, custom units and items.
