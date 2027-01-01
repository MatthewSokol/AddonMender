-- Welcome on a fresh install, What's new after an upgrade, nothing when seen; the table is well formed.
local ns = LOGIN() -- AddonMenderDB nil: fresh
EXPECT("fresh install: welcome", _G.AddonMenderWhatsNew and _G.AddonMenderWhatsNew:IsShown()
  and _G.AddonMenderWhatsNew.TitleText.__text == "Welcome to Addon Mender")
rawget(_G.AddonMenderWhatsNew, "__s_OnHide")()
EXPECT("closing saves lastSeenVersion", AddonMenderDB.lastSeenVersion == "1.0.0", AddonMenderDB.lastSeenVersion)
EXPECT("seen: nothing", ns.PopupKind(false, "1.0.0") == nil)
local kind, list = ns.PopupKind(false, nil)
EXPECT("upgrade from before 1.0.0: what's new", kind == "whatsnew" and list[1].v == "1.0.0")
EXPECT("versions compare as numbers", ns.VersionLess("1.2.0", "1.10.0") and not ns.VersionLess("1.10.0", "1.2.0"))
local prev
for _, e in ipairs(ns.WhatsNew) do
  EXPECT("entry " .. e.v .. " is X.Y.Z", e.v:match("^%d+%.%d+%.%d+$") ~= nil)
  if prev then EXPECT("newest first: " .. e.v, ns.VersionLess(e.v, prev)) end
  EXPECT(e.v .. ": at most 3 lines", #e >= 1 and #e <= 3)
  for _, l in ipairs(e) do EXPECT(e.v .. " line under 90", #l <= 90, #l) end
  prev = e.v
end
local said = SAY("whatsnew")
EXPECT("/amend whatsnew shows it", _G.AddonMenderWhatsNew:IsShown() and _G.AddonMenderWhatsNew.TitleText.__text:find("What's new", 1, true))
IN_COMBAT = true
AddonMenderDB = nil
-- An upgrade from 1.0.0 to 1.0.1 shows 1.0.1's highlights only.
META.AddonMender.Version = "v1.0.1"
kind, list = ns.PopupKind(false, "1.0.0")
EXPECT("1.0.0 to 1.0.1: only 1.0.1's highlights", kind == "whatsnew" and #list == 1 and list[1].v == "1.0.1", kind)
