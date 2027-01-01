# Writing fixes with Claude Code

Addon Mender is built for fixes written with an AI coding agent: you describe what's wrong in an addon you use,
and [Claude Code](https://claude.com/claude-code) reads that addon's code, finds where to hook it, and writes a
small snippet you paste into the game. You don't need to know Lua; you do need to read what you paste, roughly
(see "Before you enable it").

These are rough guidelines, not a framework. They're what worked for the fixes Addon Mender was built around.

## 1. Set up once

1. Install [Claude Code](https://claude.com/claude-code) (the desktop app or the `claude` command line).
2. Make a folder for your fixes, for example `Documents\My WoW fixes`. Keep each fix there as `<id>.lua`; it's
   your copy, versioned however you like (a private git repo works well).
3. Copy [`tools/snippet-string.js`](../tools/snippet-string.js) into that folder. It turns a snippet file into
   the `AMEND1:` string you paste in game. It needs [Node.js](https://nodejs.org).
4. Save the block in section 5 as `CLAUDE.md` in that folder. Claude Code reads it in every session there.
5. Open Claude Code in that folder and give it read access to your AddOns folder, for example
   `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns`. It only needs to read there.

## 2. Ask for a fix

Start a session in your fixes folder and describe the problem the way you'd tell a friend:

> AutoBar's poison buttons don't put the poison on my weapon: clicking just picks it up. Fix it so left-click
> applies it to the main hand and right-click to the off hand.

Good requests say:

- **which addon** (its folder name if you know it) and what you see in game;
- **what you want instead;**
- anything you already know: an error from BugSack, when it started (after an update?), which version.

## 3. What Claude should come back with

- a short **explanation of the cause**, with the file and function in the addon;
- **one snippet file** (`<id>.lua`): a single `AddonMender.AddFix({ ... })` call, with `id`, `target`,
  `title`, the `versions` it was written against (from the addon's `.toc`), `fits`, `apply` and `verify`;
- the **`AMEND1:` string**, from `node snippet-string.js <id>.lua`;
- how to see it working in game.

## 4. Try it in game

1. `/amend import`, paste the string, read the code in the window, then **Save and enable**.
2. `/reload`. `/amend status` shows the fix as **applied** (or **maybe not needed**, or why it didn't run).
3. Check the problem is gone. `/amend test` runs the fix's own check.
4. Something wrong? Copy the status line and any BugSack error back to Claude. **Not working at all?** Switch it
   off in `/amend` and `/reload`: nothing of it runs.
5. To see what happens after the addon updates: `/amend fakever <Addon> 9.9.9`, `/reload`, and the fix should
   say **untested version** instead of running. `/amend fakever <Addon> clear` undoes it.

When the addon updates and your fix says **untested version**, you can retest it right away: **Try it** on its row
in `/amend` (or `/amend try <id>`), `/reload`, and check it still does its job. If it does, **Keep it** (same
spot, or `/amend keep <id>`) writes the version into the fix. Or ask Claude to check the fix against the new
version first; if it still works, Claude adds the version to `versions`; if the addon fixed the problem itself, the fix can
report **maybe not needed**: test the addon without the fix, then delete it. **No longer fits** means a part the fix
needs is gone: it has to be updated first.

## 5. CLAUDE.md for your fixes folder

```markdown
# My WoW fixes (Addon Mender snippets)

Each file here is one Addon Mender snippet: Lua the player pastes into the game, which runs after the addon it
fixes has loaded. Addon Mender's API: AddonMender.AddFix({ id, target, title, versions, fits, apply, verify })
(https://github.com/MatthewSokol/AddonMender/blob/main/API.md). The game's AddOns folder is readable; never write there.

## Writing a fix

- Read the target addon's code first and explain the cause before writing anything. Cite the file and function.
- One fix per file, named <id>.lua. The file is a single AddonMender.AddFix call; helpers are locals above it.
  Write id, target and title as plain strings (snippet-string.js reads them).
- versions: the exact version in the target's .toc, or a prefix like "1.60.*" only if you checked those versions.
- fits(): return false, "why" unless every global, table and function the fix touches exists with the shape
  you expect. Never assume. It also runs on versions you didn't list, so it only looks and changes nothing.
- apply(fix): hook, don't replace. Prefer hooksecurefunc on the addon's own tables (a post-hook). Wrap a
  function only when you must change what it does, and keep the original callable. Return "applied", or
  "notneeded" only when you checked the behaviour itself (not a version number) and the addon already does it. For work that finishes later
  (the addon builds things at login), hook that moment, return nil and call AddonMender.SetStatus(fix, ...).
- verify(fix): a cheap check that the effect is in place, returning ok, "detail".
- Keep it small: tens of lines, not hundreds. Never copy large parts of the addon's code (its license is its
  author's), never edit the addon's files.

## Never

- Touch Blizzard's secure code: don't replace Blizzard functions or frames, don't change secure attributes in
  combat (check InCombatLockdown()), don't call protected functions. That causes taint and blocked actions.
- Automate gameplay or spending: no buying, selling, casting, looting, mailing, trading or chat sent for the
  player. A fix changes how an addon behaves when the player acts; it never acts for them.
- Send anything: no chat, whispers, addon messages, mail or saving other addons' data unless the fix is about
  that data.
- Put character, guild, realm or player names in a snippet. Snippets get shared.

## Hand-off

Give the player: the cause in two sentences, the file, the AMEND1: string (node snippet-string.js <id>.lua),
and how to check it in game (/amend import, Save and enable, /reload, /amend status, /amend test).
```

## Before you enable it

A snippet is code that runs as part of your UI, whoever wrote it, Claude included. You don't need to follow
every line, but check:

- it only names the addon you asked about (and Blizzard functions it reads);
- nothing sends chat, whispers or mail (`SendChatMessage`, `SendAddonMessage`, `SendMail`) or buys, sells or
  uses items;
- it's short enough to skim.

Snippets other players send you deserve the same look: the import window shows the full code before anything is
saved, and **Save only** keeps it switched off until you're sure.

## Sharing a fix

**Share** on a fix (in `/amend` or the editor) or **Share all**, then Party, Raid, Guild, your Target or
Whisper (also `/amend share <id>|all guild`). Or **Export** to copy the string for Discord or a forum. The other
player sees the code, with a scan of what it calls, and chooses. Who may send *you* fixes is the **Receive shared
fixes** setting; fixes for addons you don't have are held unless you ask (`/amend review`).
