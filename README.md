# WC3 Studio

Projects, tools and AI workflows for building Warcraft III Reforged maps, scenarios and campaigns.

Contributions are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Licensed under [GPL-3.0](LICENSE); [NOTICE.md](NOTICE.md)
says what that does not cover.

## Build a map

    node toolkit/build.js stormwind-siege            # checks, then writes projects/<id>/builds/
    node toolkit/build.js stormwind-siege --install  # also copies it to the Warcraft III Maps folder
    node toolkit/build.js stormwind-siege --check    # checks only

Raise `version` in the project's `project.json` (MAJOR.MINOR.PATCH) for every build that leaves your machine.

## AI toolset

`.mcp.json` registers the `wc3-studio` MCP server for Claude sessions opened in this folder (approve it when asked).
Tools: `list_projects`, `get_project`, `check_project`, `build_project`, `preview_project`, `launch_map`, `stop_game`.
Set `WC3_PATH` if the game is not in its default folder. Playtesting (looking at and controlling the game) is not
part of the server. Test it with `node toolkit/test-mcp.js`.

After a fresh clone, run `npm install` once.

## Layout

| Folder | Holds |
|---|---|
| `core/` | Map archive, pathing and script-check libraries |
| `toolkit/` | Commands run by people or AI |
| `projects/<id>/` | One map: `project.json`, `src/` (Lua), `map/` (terrain, doodads, pathing), `base/` (template map), `notes/` |
| `library/` | Reusable catalogs (and, later, game systems) |
| `docs/` | What we have learned about the file formats and in-game testing |
| `guide/` | The published site: the studio first, then a section for each campaign (`guide/docs/<project>/`) |
| `archive/` | The prototype's one-off scripts |

## Roadmap

1. **Foundation** (done): tools, repository, Stormwind built from source.
2. **AI toolset** (first version done): check, build, preview and launch as an MCP server. Launching is untested.
3. **New projects**: a starter template and reusable systems taken from Stormwind.
4. **Campaigns**: linked maps with heroes carried between them. Untested: campaign files, custom units and items.
