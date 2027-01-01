-- The Share menu opens in the demo, names no one, and its entries send nothing, during the demo or after it.
FAKE_TARGET("1.2.3")
UnitName = function() return "Someone" end
UnitIsPlayer = function() return true end
UnitIsUnit = function() return false end
AddonMenderDB = { snippets = { SNIP("target-do", true) } }
local items
UIDropDownMenu_Initialize = function(_, fn) items = {}; fn(nil, 1) end
UIDropDownMenu_AddButton = function(info) items[#items + 1] = info end
ToggleDropDownMenu = function() end
local asked = 0
StaticPopup_Show = function() asked = asked + 1 end
local ns = LOGIN()
SAY("demo share")
SENT = {}
ns.ShareMenu(UIParent, ns.Snippets(), "all snippets")
EXPECT("it opens in the demo with every way to share", items and #items == 6, items and #items)
local texts = {}
for _, i in ipairs(items) do texts[#texts + 1] = i.text end
EXPECT("the target's name isn't shown", not table.concat(texts, " "):find("Someone", 1, true), table.concat(texts, " "))
local function ClickAll() for _, i in ipairs(items) do if i.func then i.func() end end; RUN_TIMERS() end
ClickAll()
EXPECT("nothing is sent", #SENT == 0 and asked == 0, #SENT)
SAY("demo off")
ClickAll()
EXPECT("nor from a menu still open after the demo", #SENT == 0 and asked == 0, #SENT)
ns.ShareMenu(UIParent, ns.Snippets(), "all snippets")
EXPECT("outside the demo the target is named again", items[5].text == "Target: Someone", items[5].text)
