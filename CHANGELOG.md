# Changelog

## [Unreleased]

- First version: runs fixes for other addons after they load, with version and fit checks, status and
  self-tests (`/amend status`, `/amend test`).
- Snippets: write fixes in game (`/amend new`), one per fix, grouped by the addon they fix; switch each on or off.
- Sharing: send a snippet to your party, raid, guild or a friend, or copy it as a string. Nothing received runs
  by itself: you see the code first, then Save only or Save and enable. A changed copy shows what changed and
  warns if you'd lose your own edits.
- Demo tour: `/amend demo` shows every feature with made-up fixes; nothing is saved, run or sent.
- **Try it:** a fix that says "no longer fits" after its addon updated can be retested on the new version (`/amend try <id>`); **Keep it** (`/amend keep <id>`) writes the version into
  the fix once it works.
- The import window's code box sits below its header, however many lines the header has.
- Welcome popup on a fresh install, What's new after an upgrade (`/amend whatsnew`), each with Take the tour.
- Guide: writing fixes with Claude Code (`docs/WRITING-SNIPPETS.md`), with `tools/snippet-string.js` to make the
  paste-in string.
- **Share buttons:** Share on each fix and in the editor, Share all, to party, raid, guild, your target or a
  whisper; sends are paced.
- **Scan:** the import window reads a shared fix and flags sending, spending, trading, items, macros, settings
  and code that hides what it calls. Several fixes at once show one by one ("2 of 5") with Save all.
- Fixes sent to you for addons you don't have are held (`/amend review`; setting "Fixes for addons you don't have").
- "Receive shared fixes" setting: off, friends/guild/group (default) or anyone.
