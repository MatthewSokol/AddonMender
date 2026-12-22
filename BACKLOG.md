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

7. P3 update.png retake: "Replace and enable" overflowed its button (fixed in code); retake at the next sitting.
8. P3 Scan: also list which addons' globals a fix touches besides its target.
9. P4 **Perf: a 305 ms frame charged to AddonMender** (once, 2026-12-21 16:27, LagLens snapshot #197; Perf Tuning's
   plan). Suspect: the private snippet autobar-least-first (hook on AutoBarButton:SetupAttributes reading bag
   tooltips per copy). Plan: time the hook with debugprofilestop and log calls over 20 ms; if it's the cause,
   cache per item ID whether a Charges line was ever seen and memoize per bag slot until BAG_UPDATE_DELAYED.
   Verify: craft and move bag items with AutoBar shown; no LagLens hitch charged to AddonMender, peak under
   about 20 ms. Waits for the private snippets' new home (Patchwork is archived).
