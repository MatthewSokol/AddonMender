# Backlog

Levels: P0 fire, P1 blocker, P2 this cycle, P3 nice to have, P4 if it fits, P5+ probably not.

## Sharing scopes (beyond party, raid, guild, target, whisper)

1. P3 **Everyone using Addon Mender:** a shared custom channel (e.g. an `AddonMender` chat channel joined quietly)
   for "share with everyone". Check first: addon messages on custom channels on Forever, the channel limit,
   hiding it from chat, and spam control (receivers default to friends/guild/group, so most would ignore it;
   add a per-sender rate limit and a block list).
2. P3 **Instance:** battleground / LFG instance group (`INSTANCE_CHAT`); receiving already trusts it.
3. P3 **Officers:** guild officers only (`OFFICER`).
4. P4 **Online friends:** whisper every online friend who has Addon Mender (needs a "who has it" ping first).
5. P4 **Nearby:** players around you (`SAY` addon messages, if Forever allows them outside instances).
6. P5 **Zone / world (General, Trade):** Blizzard blocks or throttles addon messages there; not planned.

## Other

7. P3 **share.png** (the Share menu): at the next sitting, `/amend demo shots`, `/amend demo fixes`, click Share on a row.
   The 2026-12-31 shot showed the user's private fixes, so it isn't used. New update.png and settings.png from that
   sitting are in docs/screenshots; upload them to CurseForge with the release that has the new statuses.
8. P3 Scan: also list which addons' globals a fix touches besides its target.
9. P4 **Perf: a 305 ms frame charged to AddonMender** (once, 2026-12-21 16:27, LagLens snapshot #197; Perf Tuning's
   plan). Suspect: the private snippet autobar-least-first (hook on AutoBarButton:SetupAttributes reading bag
   tooltips per copy). Plan: time the hook with debugprofilestop and log calls over 20 ms; if it's the cause,
   cache per item ID whether a Charges line was ever seen and memoize per bag slot until BAG_UPDATE_DELAYED.
   Verify: craft and move bag items with AutoBar shown; no LagLens hitch charged to AddonMender, peak under
   about 20 ms. The snippet lives in the private repo AddonMender-fixes.

## Listing (from the CurseForge SEO audit, 2026-12-22)

10. P3 **Search rank:** once moderators approve the project, search CurseForge for "addon fix" and "fix addon
    errors" and note where Addon Mender ranks (today's top results are old one-off fixes).
11. P3 **"More by ViperXpyro" footer** in the README/description, linking LagLens (find the problem addon, then fix
    it). A CurseForge change: goes through the approval checklist.
12. P3 **GIF:** a short clip from the editor to "applied", for the description and gallery (next screenshot sitting).
13. P3 **Wago and WoWInterface listings** (categories already in docs/listing.md).
14. P3 Fingerprints at every login: Snippets.lua hashes every saved fix at load, an estimated 0.1 to 0.5 s with the new
   performance fixes in. Compute it only when the prompt, the list or an export needs it (Perf Tuning).
15. P4 Settings opened in a fight: OpenOptions doesn't check for combat; open it when the fight ends, and still return
   true, because Slash.lua and Demo.lua use the answer (Perf Tuning).
