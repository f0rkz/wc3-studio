# Contributing

Contributions are welcome: bug reports, playtest notes, fixes, new quests and new campaigns.

## Reporting a problem
[Open an issue](https://github.com/f0rkz/wc3-studio/issues) with the map and its version, what you did, what you
expected and what happened. A screenshot helps.

## Making a change
1. Fork the repository and branch from `main`. Nobody pushes to `main` directly.
2. Run `npm install` once, then change the project's sources. Never edit a built map.
3. Check it: `node toolkit/build.js <project> --check`. The checks cannot run the game, so play your change and say
   in the pull request what you saw.
4. Raise the version if you changed a map (see below) and add to its patch notes, if it has them.
5. Open a pull request into `main`.

Never put `%` in map Lua: the World Editor crashes when it saves.

## Versions
Each map has its own [semantic version](https://semver.org), `MAJOR.MINOR.PATCH`, in its `project.json`.

| Raise | When | Example |
|---|---|---|
| PATCH | A fix that changes nothing players must learn | 0.89.0 to 0.89.1 |
| MINOR | New content or features | 0.89.1 to 0.90.0 |
| MAJOR | Saved progress stops working, or a finished release (1.0.0) | 0.90.0 to 1.0.0 |

A pull request that changes a map's files must raise its version. Documents and notes do not count.

## Pull request titles
Titles follow [Conventional Commits](https://www.conventionalcommits.org): a type, an optional scope and a summary.

    feat(last-lantern): add the Wickmere fever
    fix: stack draughts with a message
    docs: explain how saving works

Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`.

## What happens next
Checks run for the title, the versions, the map builds and the guide. A maintainer reviews the change. Merging to
`main` publishes new map releases and the site.

## License
By contributing you agree that your contribution is licensed under [GPL-3.0](LICENSE). Only send work you have the
right to share. See [NOTICE.md](NOTICE.md) for what the license does not cover.
