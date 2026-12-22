-- Share all goes out through one paced queue; received fixes for addons you don't have are held; several
-- fixes at once queue in the prompt ("k of n") with Save all; every prompt shows the scan.
FAKE_TARGET("1.2.3")
AddonMenderDB = { snippets = { SNIP("target-do", true), SNIP("target-two", false) } }
local ns = LOGIN()

-- Share menu choices: party/raid/guild greyed out unless you're in one; Target only for a friendly player.
local function Choice(text)
  for _, c in ipairs(ns.ShareChoices()) do if c.text:find(text, 1, true) then return c end end
end
EXPECT("party greyed when alone", Choice("Party").disabled)
IN_GUILD = true
EXPECT("guild on in a guild", not Choice("Guild").disabled)
EXPECT("target greyed with no target", Choice("Target").disabled)
TARGET = "Friendly"
EXPECT("target whispers the target", Choice("Target: Friendly") and Choice("Target: Friendly").target == "Friendly")

-- Share all: every snippet, one part per tick.
SENT = {}
SAY("share all guild")
EXPECT("share all: first part sent at once", #SENT == 1)
RUN_TIMERS()
EXPECT("share all: both snippets sent, paced", #SENT >= 2 and SENT[#SENT][3] == "GUILD")
EXPECT("share all said so", SAID(CHAT, "sent 2 fixes to guild"))
SENT = {}
SAY("share target-do target")
RUN_TIMERS()
EXPECT("share to target whispers it", #SENT >= 1 and SENT[1][3] == "WHISPER" and SENT[1][4] == "Friendly")

-- Receiving three at once: two for installed addons (one Target, one Other), one for a missing addon.
LOADED.Other = true
local function Receive(s, from)
  SENT = {}
  ns.SendSnippet(s, "GUILD"); RUN_TIMERS()
  for _, m in ipairs(SENT) do ns.OnAddonMessage(m[1], m[2], "GUILD", from) end
end
local function S(id, target)
  return { id = id, target = target, title = id, code = 'AddonMender.AddFix({ versions = {"1"}, fits = function() return true end, apply = function() return "applied" end }) -- ' .. target }
end
Receive(S("new-one", "Target"), "Mate")
Receive(S("missing-one", "NotInstalled"), "Mate")
Receive(S("new-two", "Other"), "Mate")
RUN_TIMERS()
local p = _G.AddonMenderImport
EXPECT("prompt shows 1 of 2 (missing one held)", p:IsShown() and p.TitleText.__text:find("(1 of 2)", 1, true), p.TitleText.__text)
EXPECT("held for a missing addon", #ns.held == 1 and ns.held[1].s.id == "missing-one")
EXPECT("held said once", SAID(CHAT, "1 shared fix(es) held"))
EXPECT("prompt shows the scan", p.head.__text:find("Scan: nothing unusual", 1, true))
EXPECT("batch: Save all shown", p.buttons[4]:IsShown() and p.buttons[4].__text == "Save all")
EXPECT("batch: Skip instead of Cancel", p.buttons[3].__text == "Skip")
rawget(p.buttons[5], "__s_OnClick")() -- Save all and enable
EXPECT("save all saved both, switched on", ns.FindSnippet("new-one") and ns.FindSnippet("new-one").enabled
  and ns.FindSnippet("new-two") and ns.FindSnippet("new-two").enabled)
EXPECT("missing one not saved", ns.FindSnippet("missing-one") == nil)
EXPECT("prompt closed", not p:IsShown())

-- Review the held one.
SAY("review")
EXPECT("review shows the held fix", p:IsShown() and p.head.__text:find("missing-one", 1, true) and #ns.held == 0)
EXPECT("single: no Save all", not p.buttons[4]:IsShown() and p.buttons[3].__text == "Cancel")
rawget(p.buttons[3], "__s_OnClick")()

-- Setting Show: no holding.
AddonMenderDB.otherAddons = "show"
Receive(S("missing-two", "NotInstalled"), "Mate")
RUN_TIMERS()
EXPECT("show: offered at once", p:IsShown() and p.head.__text:find("missing-two", 1, true))

-- A risky snippet is flagged.
local line, worst = ns.ScanLine({ target = "Target", code = 'AddonMender.AddFix({ apply = function() SendChatMessage("x") end }) -- Target' })
EXPECT("scan flags chat sending", worst == "warn" and line:find("sends chat as you", 1, true))
local _, w2 = ns.ScanLine({ target = "Target", code = '-- SendChatMessage only in a comment\nAddonMender.AddFix({}) -- Target' })
EXPECT("scan ignores comments", w2 == "ok")
