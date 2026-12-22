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

-- Keep it: the version goes into the code; no more "trying".
SAY("keep target-do")
local k = AddonMenderDB.snippets[1]
EXPECT("keep wrote the version into its code", k.code:find('versions = { "2.0.0",', 1, true), k.code:sub(1, 200))
EXPECT("keep: still compiles, hash updated", loadstring(k.code) and k.hash == ns2.Hash(k.code))
EXPECT("keep: no longer trying", k.triedOn == nil and f2.trial == nil)
EXPECT("keep said so", SAID(CHAT, "kept. 2.0.0 is now in its versions"))
local ns3 = LOGIN() -- /reload: an ordinary applied fix
local f3 = FIX(ns3, "target-do")
EXPECT("after keep and reload: applied, not trying", f3 and f3.status == "applied" and not f3.trial, f3 and f3.why)
SAY("keep target-do")
EXPECT("keep refuses a fix not on trial", SAID(CHAT, "only a fix you're trying"))
