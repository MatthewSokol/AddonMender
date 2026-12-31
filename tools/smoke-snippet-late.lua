-- A snippet whose target loads after Addon Mender runs then; one for a target not installed waits; nofit warns.
META.Target = { Version = "1.3.0" }
Target = { calls = 0, Do = function(self) self.calls = self.calls + 1 end }
LATE = { "Target" }
AddonMenderDB = { snippets = { SNIP("target-do", true), { id = "other", target = "Missing", code = "local x", enabled = true } } }
local ns = LOGIN()
local f = FIX(ns, "target-do")
EXPECT("late target: fix ran", f ~= nil and f.ran)
EXPECT("1.3.0 isn't 1.2.*: untested", f and f.status == "untested", f and f.status)
EXPECT("untested warned in chat even with logging off", SAID(CHAT, "untested version"))
EXPECT("hook not installed", Target.hooked == nil)
EXPECT("missing target: not run", FIX(ns, "other") == nil)
local said = SAY("status")
EXPECT("status shows waiting", SAID(said, "waiting for Missing"))
AddonMenderDB.fakeVersion.Target = "1.2.9"
EXPECT("fakever stored", AddonMenderDB.fakeVersion.Target == "1.2.9")
