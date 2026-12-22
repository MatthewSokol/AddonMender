-- Snippets run when switched on and their target loads; off ones don't; version checks apply; errors are contained.
FAKE_TARGET("1.2.3")
AddonMenderDB = { chatLog = "basic", snippets = {
  SNIP("target-do", true),
  SNIP("off-one", false),
  SNIP("broken", true, "error('boom')"),
  SNIP("no-addfix", true, "local x = 1"),
} }
AddonMenderDB.snippets[2].code = SNIPPET_CODE:gsub("Target.hooked = 0", "Target.other = true")
local ns = LOGIN()
local f = FIX(ns, "target-do")
EXPECT("snippet registered its fix", f ~= nil)
EXPECT("snippet fix applied", f and f.status == "applied", f and f.status)
EXPECT("fix marked as snippet", f and f.source == "snippet")
EXPECT("id/target/title defaulted", f and f.target == "Target" and f.title == "Count Do")
Target:Do()
EXPECT("hook works", Target.hooked == 1 and Target.calls == 1)
EXPECT("switched-off snippet didn't run", Target.other == nil and FIX(ns, "off-one") == nil)
EXPECT("broken snippet warned", SAID(CHAT, "Count Do: error while loading"))
EXPECT("missing AddFix warned", SAID(CHAT, "didn't call AddonMender.AddFix"))
EXPECT("hash filled on load", AddonMenderDB.snippets[1].hash == ns.Hash(SNIPPET_CODE))
local said = SAY("test")
EXPECT("self-test passes the snippet", SAID(said, "1 passed, 0 failed"))
said = SAY("on off-one")
EXPECT("switching on runs it now", Target.other == true and FIX(ns, "off-one") ~= nil)
said = SAY("status")
EXPECT("status lists snippets", SAID(said, "(snippet)"))
EXPECT("hash is FNV-1a", ns.Hash("hello") == "4f9f2cab", ns.Hash("hello"))
