-- Statuses say only what's known: untested version, no longer fits and maybe not needed are different things.
FAKE_TARGET("2.0.0")
local applied = 0
local function Code(id, versions, fits, result)
    return { id = id, target = "Target", title = id, enabled = true, hash = "x", code = ([[
AddonMender.AddFix({ versions = { %q }, fits = function() %s end, apply = function() APPLIED(%q) return %s end })
]]):format(versions, fits, id, result) }
end
function APPLIED() applied = applied + 1 end
AddonMenderDB = { snippets = {
    Code("fits-old", "1.0", "return true", '"applied"'),
    Code("gone-old", "1.0", 'return false, "Target.Do is gone"', '"applied"'),
    Code("throws-old", "1.0", "error('boom')", '"applied"'),
    Code("gone-new", "2.0.0", 'return false, "Target.Do is gone"', '"applied"'),
    Code("done-new", "2.0.0", "return true", '"notneeded", "Target does it"'),
} }
local ns = LOGIN()
local function S(id) local f = FIX(ns, id); return f.status, f.why, f end
local st, why, f = S("fits-old")
EXPECT("unlisted version, hooks there: untested", st == "untested" and why:find("may well work", 1, true) and f.versionMiss, why)
st, why, f = S("gone-old")
EXPECT("unlisted version, hook gone: no longer fits, says why", st == "nofit" and why:find("Target.Do is gone", 1, true), why)
EXPECT("and can't be tried", not f.versionMiss)
st, why = S("throws-old")
EXPECT("unlisted version, check errors: no longer fits, no Lua error", st == "nofit" and why:find("boom", 1, true), why)
EXPECT("listed version, hook gone: no longer fits", (S("gone-new")) == "nofit")
st, why, f = S("done-new")
EXPECT("notneeded says maybe", st == "notneeded" and ns.Line(f):find("maybe not needed", 1, true), ns.Line(f))
EXPECT("and to test without it first", why:find("Target does it. ", 1, true) and why:find("test Target without it", 1, true), why)
EXPECT("only the listed, fitting fix ran", applied == 1, applied)
local said = SAY("test")
EXPECT("/amend test skips the untested one", SAID(said, "SKIP") and AddonMenderDB.lastTest.results["fits-old"] == "skip")
