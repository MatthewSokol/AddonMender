-- Export strings round-trip; damage is caught; import prompt kinds; addon messages are reassembled and trusted.
FAKE_TARGET("1.2.3")
AddonMenderDB = { snippets = {} }
local ns = LOGIN()
local s = SNIP("target-do", nil, SNIPPET_CODE .. "\n-- a | pipe, \"quotes\" and ünïcode\n")
local str = ns.Encode(s)
EXPECT("export string has the header", str:sub(1, 7) == "AMEND1:")
EXPECT("export string has no pipes", not str:find("|", 1, true))
local back = ns.Decode(str)
EXPECT("round trip", back and back.code == s.code and back.id == s.id and back.target == "Target" and back.title == s.title)
EXPECT("damage caught", ns.Decode(str:sub(1, -5) .. "AAAA") == nil)
EXPECT("not ours", select(2, ns.Decode("hello")):find("not an Addon Mender string") ~= nil)
EXPECT("bad code refused", ns.Decode(ns.Encode(SNIP("x", nil, "this is not lua"))) == nil)
EXPECT("bad id refused", ns.Decode(ns.Encode(SNIP("bad id!"))) == nil)

-- Import: new -> prompt with Save only / Save and enable.
SHOWN = nil
local realShow = ns.ShowImport
ns.ShowImport = function(x, from) SHOWN = { s = x, from = from }; realShow(x, from) end
EXPECT("import string accepted", ns.ImportString(str))
EXPECT("prompt shown for a new snippet", SHOWN and ns.ImportKind(SHOWN.s) == "new")
EXPECT("nothing saved before choosing", #ns.Snippets() == 0)
local head = ns.ImportSummary(s, nil)
EXPECT("prompt warns it is code", head:find("runs as part of your UI", 1, true) ~= nil)
EXPECT("prompt shows fingerprint", head:find(ns.Hash(s.code), 1, true) ~= nil)
local b = _G.AddonMenderImport.buttons
EXPECT("buttons: Save only / Save and enable / Cancel",
  b[1].__text == "Save only" and b[2].__text == "Save and enable" and b[3].__text == "Cancel")
rawget(b[1], "__s_OnClick")()
EXPECT("Save only saves switched off", #ns.Snippets() == 1 and ns.Snippets()[1].enabled == false)
EXPECT("not run", Target.hooked == nil)

-- Same again: nothing to do.
SHOWN = nil
ns.ImportString(str)
EXPECT("identical import: no prompt", SHOWN == nil and SAID(CHAT, "you already have this snippet, unchanged"))

-- A changed version: replace prompt with a diff; edited copy warns.
local s2 = SNIP("target-do", nil, s.code:gsub("1%.2%.%*", "1.2.3"))
ns.Snippets()[1].code = ns.Snippets()[1].code .. "\n-- my edit"
ns.Snippets()[1].hash = ns.Hash(ns.Snippets()[1].code)
ns.ImportString(ns.Encode(s2))
EXPECT("replace prompt", SHOWN and ns.ImportKind(s2) == "replace")
EXPECT("replace buttons", b[1].__text == "Replace only" and b[2].__text == "Replace and enable" and b[3].__text == "Keep mine")
head = ns.ImportSummary(s2, "Friend")
EXPECT("edited copy warns", head:find("replacing it loses your edits", 1, true) ~= nil)
local body = ns.ImportBody(s2, ns.ImportKind(s2))
EXPECT("diff shows + and -", body:find("+ ", 1, true) and body:find("- ", 1, true), body)
rawget(b[3], "__s_OnClick")()
EXPECT("Keep mine keeps it", ns.Snippets()[1].code:find("my edit", 1, true) ~= nil)
ns.ImportString(ns.Encode(s2))
rawget(b[2], "__s_OnClick")()
EXPECT("Replace and enable", ns.Snippets()[1].code == s2.code and ns.Snippets()[1].enabled == true)
EXPECT("replaced snippet runs", Target.hooked == 0)

-- Other snippets for the same mod are listed.
local s3 = SNIP("target-two")
EXPECT("same-mod list", ns.ImportSummary(s3):find("You already have 1 snippet(s) for Target", 1, true) ~= nil)

-- Addon messages: chunks, out of order, trust.
SENT = {}
ns.SendSnippet(s3, "GUILD")
RUN_TIMERS()
EXPECT("sent in chunks", #SENT >= 2, #SENT)
local function deliver(channel, sender, reverse)
  SHOWN = nil
  local n = #SENT
  for i = 1, n do
    local m = SENT[reverse and (n - i + 1) or i]
    ns.OnAddonMessage(m[1], m[2], channel, sender)
  end
  return SHOWN
end
EXPECT("guild message, out of order: prompt", deliver("GUILD", "Guildie", true) ~= nil)
EXPECT("sender shown", SHOWN and SHOWN.from == "Guildie")
EXPECT("whisper from a stranger ignored (trusted)", deliver("WHISPER", "Stranger") == nil)
FRIENDS.Pal = true
EXPECT("whisper from a friend accepted", deliver("WHISPER", "Pal-Realm") ~= nil)
AddonMenderDB.receive = "anyone"
EXPECT("anyone: stranger accepted", deliver("WHISPER", "Stranger") ~= nil)
AddonMenderDB.receive = "off"
EXPECT("off: guild ignored", deliver("GUILD", "Guildie") == nil)
AddonMenderDB.receive = "anyone"
EXPECT("own echo ignored", deliver("GUILD", ME) == nil)
EXPECT("nothing saved by receiving", ns.FindSnippet("target-two") == nil)
