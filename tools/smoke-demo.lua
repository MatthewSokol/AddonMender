-- The demo tour: made-up fixes in the real frames, markers, every step, nothing saved, sent or changed.
FAKE_TARGET("1.2.3")
AddonMenderDB = { chatLog = "off", snippets = { SNIP("target-do", true) } }
local ns = LOGIN()
local real = AddonMenderDB.snippets
local said = SAY("demo")
EXPECT("tour starts", ns.demo and ns.demo.step == 1)
EXPECT("tour lines print with logging off", SAID(said, "grouped by the addon they fix"))
EXPECT("demo snippets listed", #ns.Snippets() == 4 and ns.Snippets() ~= real)
EXPECT("demo fixes listed", #ns.Fixes() == 3 and ns.Fixes()[2].status == "nofit")
EXPECT("tour panel shows 1/7", _G.AddonMenderTour:IsShown() and _G.AddonMenderTour.count.__text == "1/7")
for _, step in ipairs({ "retest", "share", "import", "update", "write", "start" }) do
  said = SAY("demo next")
  EXPECT("step " .. step, ns.DEMO_STEPS[ns.demo.step][1] == step, ns.demo.step)
end
said = SAY("demo next")
EXPECT("next stops at the last step", ns.demo.step == 7)
SAY("demo update")
local head = ns.ImportSummary({ id = "autobar-poison-target", target = "AutoBar", title = "x",
  code = ns.Snippets()[1].code .. "x" }, "a guildmate")
EXPECT("update step warns about edits", head:find("loses your edits", 1, true) ~= nil)
EXPECT("update step shows Replace buttons", _G.AddonMenderImport.buttons[1].__text == "Replace only")
SAY("demo import")
EXPECT("import step shows Save buttons", _G.AddonMenderImport.buttons[2].__text == "Save and enable")
rawget(_G.AddonMenderImport.buttons[2], "__s_OnClick")()
EXPECT("saving in the demo stays in the demo", #ns.Snippets() == 5 and #real == 1)
EXPECT("demo snippet never runs", ns.FindSnippet("bagnon-sort-off") and FIX(ns, "bagnon-sort-off") == nil)
local marks = 0
for _, m in ipairs(ns.markers) do if m.__shown ~= false then marks = marks + 1 end end
EXPECT("DEMO markers on", #ns.markers >= 3)

SENT = {}
said = SAY("share auctiondb-graph-click guild")
RUN_TIMERS()
EXPECT("sharing refused", #SENT == 0 and SAID(said, "Not in demo mode"))
said = SAY("log verbose")
EXPECT("logging refused", AddonMenderDB.chatLog == "off" and SAID(said, "Not in demo mode"))
SAY("receive anyone")
EXPECT("receive refused", AddonMenderDB.receive == nil)
said = SAY("demo bogus")
EXPECT("unknown step answered", SAID(said, "Unknown demo step 'bogus'"))
said = SAY("demo shots")
EXPECT("shots mode on (dev build)", ns.demoShots == true)
SAY("demo shots")
EXPECT("shots is a toggle", ns.demoShots == false)

said = SAY("demo off")
EXPECT("tour ends", ns.demo == nil and SAID(said, "your own fixes are back"))
EXPECT("real snippets back", ns.Snippets() == real and #real == 1 and real[1].id == "target-do")
EXPECT("real fixes back", ns.Fixes() == ns.fixes and FIX(ns, "target-do").status == "applied")
EXPECT("panel hidden", not _G.AddonMenderTour:IsShown())
EXPECT("nothing new saved", AddonMenderDB.lastTest == nil and AddonMenderDB.fakeVersion.Target == nil)
SAY("demo retest")
EXPECT("retest step: Try it on the no-longer-fits row", SAID(CHAT, "Try it") and SAID(CHAT, "/amend try <id>"))
SAY("demo share")
EXPECT("share step: in game and who receives", SAID(CHAT, "whisper <name>") and SAID(CHAT, "Receive shared fixes"))
SAY("try autobar-poison-items")
EXPECT("try refused in the demo", SAID(CHAT, "demo"))
