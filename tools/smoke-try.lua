-- /amend try: a fix that missed only because its target updated runs on that version after /reload.
FAKE_TARGET("2.0.0")
AddonMenderDB = { chatLog = "basic", snippets = { SNIP("target-do", true) } }
local ns = LOGIN()
local f = FIX(ns, "target-do")
EXPECT("new target version: no longer fits", f and f.status == "nofit" and f.versionMiss, f and f.status)
SAY("try target-do")
local s = AddonMenderDB.snippets[1]
EXPECT("try saved on the snippet", s.triedOn and s.triedOn["2.0.0"])
EXPECT("not in its code: hash unchanged", s.hash == ns.Hash(s.code) and not s.code:find("2.0.0", 1, true))
EXPECT("try says /reload", SAID(CHAT, "/reload"))
local ns2 = LOGIN() -- /reload with the saved data
local f2 = FIX(ns2, "target-do")
EXPECT("after reload: applied", f2 and f2.status == "applied", f2 and f2.status)
EXPECT("marked as trying", f2 and f2.trial == "2.0.0" and f2.why:find("trying it on 2.0.0", 1, true))
SAY("try target-do")
EXPECT("try refuses a fix that runs", SAID(CHAT, "only a fix that says no longer fits"))
