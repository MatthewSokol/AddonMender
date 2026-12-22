# Addon Mender

Small fixes for the addons you use, for **World of Warcraft: Forever**, kept safe from their updates.

An addon you love has a bug, or misses one thing you need. Addon Mender runs a small fix right after that addon
loads, without touching its files, so updating the addon can't wipe your fix. When the addon updates to a version
the fix wasn't tested on, the fix is **skipped and you're told** ("no longer fits"), instead of quietly breaking
something. When the addon fixes the problem itself, the fix says "not needed", so you know it can go.

- **Snippets:** write a fix in game (`/amend new`), one per fix, grouped by the addon it fixes. Switch each on or off.
- **Share:** one fix or all of them, to your party, raid, guild, target or a whisper, or copy it as a string for
  Discord or a forum.
- **Safe to receive:** nothing you're sent runs by itself, and a scan flags code that sends, spends, trades,
  uses items or hides what it calls. Fixes for addons you don't have stay out of the way. You see the full code, who sent it and its fingerprint,
  then choose **Save only** or **Save and enable**. A new copy of one you have shows what changed, line by line,
  and warns if you'd lose your own edits. You choose who may send you snippets: nobody, friends/guild/group, or anyone.
- **Status and self-tests:** `/amend status`, `/amend test`.

![Your fixes, grouped by addon, each with its status](docs/screenshots/settings.png)

## Write fixes with Claude Code

Addon Mender is made for fixes written with an AI coding agent. Tell [Claude Code](https://claude.com/claude-code)
what's wrong in an addon you use; it reads that addon's code, finds where to hook it and writes a snippet you paste
in game. No Lua needed. The guide: [Writing fixes with Claude Code](docs/WRITING-SNIPPETS.md), with a ready
`CLAUDE.md` for your fixes folder and a script that turns a fix into a paste-in string.

![The snippet editor](docs/screenshots/editor.png)

## Sharing, safely

![A shared fix: the code, who sent it, its fingerprint, then Save only or Save and enable](docs/screenshots/import.png)

![A new copy of a fix you have: what changed, line by line, and a warning if you edited yours](docs/screenshots/update.png)

A snippet is code that runs as part of your UI. Only enable code you've read or that comes from someone you trust.

New here? Type `/amend demo` for a two-minute tour with made-up fixes (nothing is saved or run).

## How it differs from Patchwerk Forever

Patchwerk Forever is a family of one author's tools and fixes. Addon Mender is a small, neutral engine for
anyone's fixes: it applies them, checks each against the target's version and hook points, and lets players share them.

## Commands

`/amend` (settings), `/amend demo`, `/amend whatsnew`, `/amend status`, `/amend test`, `/amend new`, `/amend edit <id>`, `/amend import`,
`/amend export <id>`, `/amend share <id>|all party|raid|guild|target|whisper <name>`, `/amend review`, `/amend try <id>`, `/amend on|off <id>`,
`/amend receive off|trusted|anyone`, `/amend log off|basic|verbose`, `/amend help`.

For fix authors: [API.md](API.md). MIT License.
