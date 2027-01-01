# Changelog

## [Unreleased]

## [1.0.1] - 2027-01-01

### Changed

- **Statuses say only what's known:** a fix skipped because its addon updated now says `untested version`, and whether
  what it hooks is still there. `No longer fits` is kept for fixes that need a part that's gone. `Not needed` is now
  `maybe not needed`, with a reminder to test the addon without the fix before you delete it.
- **The Share menu opens in the demo**, so you can see who you can send a fix to. Nothing is sent.

### Known issues

- The Share menu in the demo passes its tests but hasn't been tried in the game yet.

## [1.0.0] - 2026-12-22

### Added

- **Fixes for other addons:** runs small fixes right after the addon they fix loads, with version and fit
  checks: `no longer fits` on an untested version, `not needed` once the addon fixes it itself.
- **Snippets:** write fixes in game (`/amend new`), one per fix, grouped by the addon they fix; switch each on or off.
- **Share buttons:** Share on each fix and in the editor, and Share all, to party, raid, guild, your target or a
  whisper; or copy a fix as a string.
- **Safe import:** nothing received runs by itself. You see the code, who sent it and its fingerprint, then Save
  only or Save and enable; a changed copy shows what changed and warns if you'd lose your edits.
- **Scan:** the import window flags code that sends, spends, trades, uses items, changes macros or settings, or
  hides what it calls. Several fixes at once show one by one ("2 of 5") with Save all.
- **Who can send you fixes:** off, friends/guild/group (default) or anyone; fixes for addons you don't have are
  held (`/amend review`).
- **Try it / Keep it:** retest a fix that no longer fits on its addon's new version (`/amend try`), then write
  that version into it (`/amend keep`).
- **Status and self-tests:** `/amend status`, `/amend test`.
- **Demo tour:** `/amend demo` shows every feature with made-up fixes; nothing is saved, run or sent.
- **Welcome and What's new:** a popup on a fresh install or an upgrade (`/amend whatsnew`), with Take the tour.

### Docs

- Writing fixes with Claude Code (`docs/WRITING-SNIPPETS.md`), with `tools/snippet-string.js` to make the
  paste-in string.
