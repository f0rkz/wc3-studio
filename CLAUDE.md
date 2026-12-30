# WC3 Studio

- Build and check with `node toolkit/build.js <project>`. The `wc3-studio` MCP server offers the same. Never patch a built map; change the project's sources.
- `projects/<id>/src/*.lua` are joined in the order given in `project.json` into one script, so locals are shared
  across files. `{VERSION}` is replaced at build time.
- Never put `%` in map Lua (the World Editor crashes on save). There is no Lua interpreter: the build checks
  block balance, Lua limits and undeclared names, not behaviour. Behaviour is only proven in game.
- The World Editor does not recalculate pathing for tool-made terrain. The build derives cliff blocking and
  checks the routes listed in `project.json`; update them when the layout changes.
- A map saved from the World Editor does not flow back into the sources by itself. To keep editor work, extract
  the changed files into `map/` (or replace `base/base.w3m`) before the next build.
- The build replaces files that already exist in the base map; it cannot add new ones yet.
- `main` takes pull requests only. Titles are Conventional Commits, and a changed map needs a higher
  MAJOR.MINOR.PATCH `version` (see `CONTRIBUTING.md`).
- Read `docs/` before changing map file code or launching the game, and the project's `notes/` before design changes.
