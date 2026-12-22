<!-- Generated from README.md by tools/cf-description.js: paste everything below this line into CurseForge
     (project ?, Description, Markdown). Regenerate after a README change; don't edit by hand. -->

Fix bugs in the addons you use with small snippets that survive their updates, check them against each new
version, and share them with friends. For **World of Warcraft: Forever**.

![Your fixes, grouped by the addon they fix, each with its status](https://raw.githubusercontent.com/MatthewSokol/AddonMender/main/docs/screenshots/settings.png)

An addon you love has a bug, or misses one thing you need. Addon Mender runs a small fix right after that addon
loads, without touching its files, so updating the addon can't wipe your fix.

## What makes Addon Mender different

- **Your fix outlives the addon's updates**, because it never edits the addon's files.
- **It knows when a fix is out of date.** A fix lists the versions it was tested on. On a new version it's
  skipped and you're told (`no longer fits`), and **Try it** / **Keep it** let you check it and carry it over.
- **It knows when a fix is done.** When the addon fixes the problem itself, the fix says `not needed`.
- **Sharing fixes is safe by design.** Nothing you're sent runs by itself: you see the whole code, who sent it, its
  fingerprint and a scan of what it calls, then choose. A new copy of a fix shows what changed, line by line.
- **Made for fixes written with an AI agent:** a guide and a ready `CLAUDE.md` let Claude Code read the broken addon
  and write the fix for you.

## Features

- **Snippets:** write a fix in game (`/amend new`), one per fix, grouped by the addon it fixes. Switch each on or off.
- **Share:** one fix or all of them, to your party, raid, guild, target or a whisper, or copy it as a string for
  Discord or a forum.
- **Safe to receive:** you choose who may send you fixes (nobody, friends/guild/group, or anyone). Fixes for
  addons you don't have stay out of the way. **Save only** keeps a fix switched off until you're sure.
- **Try it / Keep it:** retest a fix on an addon's new version, then keep it.
- **Status and self-tests:** `/amend status`, `/amend test`.
- **Tour:** `/amend demo` shows every feature with made-up fixes; nothing is saved, run or sent.

## Write fixes with Claude Code

Addon Mender is made for fixes written with an AI coding agent. Tell [Claude Code](https://claude.com/claude-code)
what's wrong in an addon you use; it reads that addon's code, finds where to hook it and writes a snippet you paste
in game. No Lua needed. The guide: [Writing fixes with Claude Code](https://github.com/MatthewSokol/AddonMender/blob/main/docs/WRITING-SNIPPETS.md), with a ready
`CLAUDE.md` for your fixes folder and a script that turns a fix into a paste-in string.

![The snippet editor](https://raw.githubusercontent.com/MatthewSokol/AddonMender/main/docs/screenshots/editor.png)

## Sharing, safely

![A shared fix: the code, who sent it, its fingerprint, then Save only or Save and enable](https://raw.githubusercontent.com/MatthewSokol/AddonMender/main/docs/screenshots/import.png)

![A new copy of a fix you have: what changed, line by line, and a warning if you edited yours](https://raw.githubusercontent.com/MatthewSokol/AddonMender/main/docs/screenshots/update.png)

A snippet is code that runs as part of your UI. Only enable code you've read or that comes from someone you trust.

## How to use it

Type `/amend` to open its page in Options > AddOns. New here? `/amend demo` is a two-minute tour.

## Game versions

World of Warcraft: Forever (interface 16001).

## Commands

`/amend` (settings), `/amend demo`, `/amend whatsnew`, `/amend status`, `/amend test`, `/amend new`, `/amend edit <id>`, `/amend import`,
`/amend export <id>`, `/amend share <id>|all party|raid|guild|target|whisper <name>`, `/amend review`, `/amend try <id>`, `/amend on|off <id>`,
`/amend receive off|trusted|anyone`, `/amend log off|basic|verbose`, `/amend help`.

<!-- feature-status:start -->
## Feature status

### In development

Done, not released yet.

- **Fixes for other addons:** runs small fixes right after the addon they fix loads, with version and fit checks: `no longer fits` on an untested version, `not needed` once the addon fixes it itself.
- **Snippets:** write fixes in game (`/amend new`), one per fix, grouped by the addon they fix; switch each on or off.
- **Share buttons:** Share on each fix and in the editor, and Share all, to party, raid, guild, your target or a whisper; or copy a fix as a string.
- **Safe import:** nothing received runs by itself. You see the code, who sent it and its fingerprint, then Save only or Save and enable; a changed copy shows what changed and warns if you'd lose your edits.
- **Scan:** the import window flags code that sends, spends, trades, uses items, changes macros or settings, or hides what it calls. Several fixes at once show one by one ("2 of 5") with Save all.
- **Who can send you fixes:** off, friends/guild/group (default) or anyone; fixes for addons you don't have are held (`/amend review`).
- **Try it / Keep it:** retest a fix that no longer fits on its addon's new version (`/amend try`), then write that version into it (`/amend keep`).
- **Status and self-tests:** `/amend status`, `/amend test`.
- **Demo tour:** `/amend demo` shows every feature with made-up fixes; nothing is saved, run or sent.
- **Welcome and What's new:** a popup on a fresh install or an upgrade (`/amend whatsnew`), with Take the tour.

<!-- feature-status:end -->

## Support

Bugs and ideas: a comment on the CurseForge page, or [GitHub issues](https://github.com/MatthewSokol/AddonMender/issues).
For fix authors:
[API.md](https://github.com/MatthewSokol/AddonMender/blob/main/API.md). MIT License.
