# Addon Mender

WoW **Forever** addon (interface 16001), meant to go public (MIT): it runs small fixes for other people's
addons at runtime, after the target loads, and warns when a fix no longer fits the target's version. It ships
**no fixes**. Fixes come as **snippets** (Lua kept in `AddonMenderDB.snippets`, one per fix, grouped by the
addon they fix, shared in game or as `AMEND1:` strings) or from fix packs (addons calling `AddonMender.AddFix`).
The addon lives in `AddonMender/`. The user's own fixes live as snippets in the private repo `AddonMender-fixes`
(`snippets/`), not here.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Debug: `/amend status`, `/amend test` (self-tests),
`/amend fakever <addon> <version>|clear`; chat logging `/amend log off|basic|verbose` (default off).

- Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill. Versions come from the tag; changes go
  under `## [Unreleased]` in `CHANGELOG.md`.
- The API (`API.md`) is public: change it only compatibly, or bump `AddonMender.API_VERSION`.
- **Sharing safety is the product.** Nothing received runs by itself: the import prompt shows the code first
  (Save only / Save and enable / Cancel; Replace only / Replace and enable / Keep mine for a changed copy, with
  a line diff and a lost-edits warning). Never add auto-run, auto-update or unasked sending.
- Offline tests: `node tools/harness.js tools/smoke-*.lua` (fengari, 32-bit integers; `cd tools && npm install`).
- No character, player, guild or realm names anywhere in the repo, screenshots or listing. A snippet's
  sender name stays only in the player's own SavedVariables. Author: ViperXpyro (the user's public handle).
- **Snippets are meant to be written with Claude Code:** `docs/WRITING-SNIPPETS.md` is the guide, with the
  `CLAUDE.md` players put in their fixes folder. Keep it in step with API.md and the commands.
- Popups: `WhatsNew.lua` (add a version's highlights when its candidate is made).
- Live: public repo, CurseForge project 1893264 (`addon-mender`). Releases go out by pushing a `vX.Y.Z` tag
  (Release workflow; release type from the `CF_RELEASE_TYPE` repo variable). Every CurseForge page change goes
  through `docs/curseforge-audit.md`.

## Demo

`/amend demo` (Demo.lua): made-up snippets and fixes in the real frames via `ns.Snippets()` / `ns.Fixes()`; never
run, saved, sent or received; settings refuse changes (`ns.DemoRefuses`). `/amend demo shots` (DemoShots.lua,
`#@do-not-package@`, .pkgmeta ignore) hides the DEMO markers for screenshots.

| Step | Shows | Screenshot |
|---|---|---|
| fixes | settings page: snippets grouped by addon, one "no longer fits" | settings.jpg |
| retest | settings page: Try it on the no-longer-fits row, then Keep it | (none) |
| share | export string window; Share / Share all menu targets and who can receive | (none) |
| import | import prompt for a new snippet: code, sender, fingerprint, scan, Save only / Save and enable | import.jpg |
| update | replace prompt: line diff, lost-edits warning, Replace only / Replace and enable / Keep mine | update.jpg |
| write | snippet editor | editor.jpg |
| start | status lines in chat, how to start | (none) |
