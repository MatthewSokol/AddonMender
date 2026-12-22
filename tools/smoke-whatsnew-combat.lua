-- Not in combat: an upgrade's popup waits for PLAYER_REGEN_ENABLED.
AddonMenderDB = { chatLog = "basic" }
IN_COMBAT = true
local ns = LOGIN()
EXPECT("in combat: not shown", not (_G.AddonMenderWhatsNew and _G.AddonMenderWhatsNew:IsShown()))
IN_COMBAT = false
FIRE("PLAYER_REGEN_ENABLED")
EXPECT("after combat: what's new", _G.AddonMenderWhatsNew and _G.AddonMenderWhatsNew:IsShown()
  and _G.AddonMenderWhatsNew.TitleText.__text == "What's new in Addon Mender 1.0.0", _G.AddonMenderWhatsNew and _G.AddonMenderWhatsNew.TitleText.__text)
