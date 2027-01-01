-- The demo tour: /amend demo stages made-up fixes and snippets in the real frames and walks through each feature.
-- It works on in-memory copies only (ns.demo): nothing is saved, run, sent or received while it's on, and the
-- settings refuse changes (ns.DemoRefuses). /amend demo off, /reload or logging out end it.
local _, ns = ...

-- Made-up but realistic: fixes a player could really write, for real addons. Never run.
local CODE_TARGET = [[
-- AutoBar's poison buttons use the poison with no weapon chosen, so it never lands.
-- Mark both poison categories weapon-targeted: left-click main hand, right-click off hand.
AddonMender.AddFix({
    versions = { "1.60.1.*" },
    fits = function()
        return type(AutoBar) == "table" and type(AutoBar.Initialize) == "function"
    end,
    apply = function()
        hooksecurefunc(AutoBar, "Initialize", function()
            for _, key in ipairs({ "Muffin.Poison.Lethal", "Muffin.Poison.Nonlethal" }) do
                AutoBarCategoryList[key]:SetTargeted("WEAPON")
            end
        end)
        return "applied"
    end,
})
]]
local CODE_GRAPH = [[
-- AuctionDB: Alt-clicking an item opens its price graph. Keep the graph for /ahdb graph only.
AddonMender.AddFix({
    versions = { "v2.8.*" },
    fits = function() return type(AuctionDB) == "table" and type(AuctionDB.ShowItem) == "function" end,
    apply = function()
        local show = AuctionDB.ShowItem
        AuctionDB.ShowItem = function(self, ...)
            if IsAltKeyDown() then return end
            return show(self, ...)
        end
        return "applied"
    end,
})
]]
local CODE_MECH = [[
-- Mechanic opens its window at every login. Close it then; /mech still opens it.
AddonMender.AddFix({
    versions = { "1.4.*" },
    fits = function() return LibStub("AceAddon-3.0"):GetAddon("Mechanic", true) ~= nil end,
    apply = function()
        local M = LibStub("AceAddon-3.0"):GetAddon("Mechanic")
        hooksecurefunc(M, "OnEnable", function() if M.frame then M.frame:Hide() end end)
        return "applied"
    end,
})
]]
local CODE_ITEMS = CODE_TARGET:gsub("1%.60%.1%.%*", "1.60.1.04")

local function Snip(id, target, title, code, enabled, from)
    return { id = id, target = target, title = title, code = code, enabled = enabled, hash = ns.Hash(code),
        origin = from and { from = from, hash = ns.Hash(code) } or nil }
end
local function Fix(id, target, title, status, version, why)
    return { id = id, target = target, title = title, status = status, version = version, why = why,
        source = "snippet", ran = true, versionMiss = status == "untested" or nil }
end

local function Stage()
    local edited = Snip("autobar-poison-target", "AutoBar", "Poisons on weapons", CODE_TARGET, true, "a guildmate")
    edited.code = edited.code .. "-- my note: test on the off hand too\n"
    edited.hash = ns.Hash(edited.code)
    return {
        snippets = {
            edited,
            Snip("autobar-poison-items", "AutoBar", "Classic poisons on the poison buttons", CODE_ITEMS, true),
            Snip("auctiondb-graph-click", "AuctionDB", "No graph on Alt-click", CODE_GRAPH, true),
            Snip("mechanic-login-closed", "Mechanic", "Window closed at login", CODE_MECH, false),
        },
        fixes = {
            Fix("autobar-poison-target", "AutoBar", "Poisons on weapons", "applied", "1.60.1.04",
                "left-click: main hand, right-click: off hand"),
            Fix("autobar-poison-items", "AutoBar", "Classic poisons on the poison buttons", "untested", "1.61.0",
                "AutoBar 1.61.0 isn't a version this fix was tested on (1.60.1.04); not applied. What it hooks is "
                    .. "still there, so it may well work: Try it"),
            Fix("auctiondb-graph-click", "AuctionDB", "No graph on Alt-click", "applied", "v2.8.3",
                "Alt-click no longer opens the graph"),
        },
    }
end

-- A snippet someone sends: new (not in the list), and an update of one you have.
local function Incoming()
    return { id = "bagnon-sort-off", target = "Bagnon", title = "No sort on bag open", code = [[
-- Bagnon sorts the bags each time they open. Turn that off, keep the sort button.
AddonMender.AddFix({
    versions = { "10.2.*" },
    fits = function() return type(Bagnon) == "table" and type(Bagnon.Sorting) == "table" end,
    apply = function()
        Bagnon.Sorting.Start = function() end
        return "applied"
    end,
})
]] }
end
local function Update()
    return { id = "autobar-poison-target", target = "AutoBar", title = "Poisons on weapons",
        code = CODE_TARGET:gsub('"1%.60%.1%.%*"', '"1.60.1.*", "1.61.*"') }
end

-- The tour panel: the step's lines, Back / Next / End tour and the count, beside the frame the step shows.
local panel
local function Panel()
    if panel then return panel end
    panel = CreateFrame("Frame", "AddonMenderTour", UIParent, "BasicFrameTemplateWithInset")
    panel:SetSize(300, 170)
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel.TitleText = rawget(panel, "TitleText") or panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    panel.TitleText:SetText("Addon Mender tour")
    panel.text = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    panel.text:SetPoint("TOPLEFT", 12, -30)
    panel.text:SetWidth(276)
    panel.text:SetJustifyH("LEFT")
    panel.count = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    panel.count:SetPoint("BOTTOMRIGHT", -12, 40)
    local x = 10
    for _, b in ipairs({ { "Back", function() ns.Demo("back") end }, { "Next", function() ns.Demo("next") end },
        { "End tour", function() ns.Demo("off") end } }) do
        local btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        btn:SetSize(90, 22)
        btn:SetPoint("BOTTOMLEFT", x, 10)
        btn:SetText(b[1])
        btn:SetScript("OnClick", b[2])
        x = x + 94
    end
    panel:SetScript("OnHide", function() if ns.demo and not ns.demo.ending then ns.Demo("off") end end)
    return panel
end

local function HideFrames()
    for _, name in ipairs({ "AddonMenderImport", "AddonMenderEditor", "AddonMenderExport", "AddonMenderImportBox" }) do
        local f = rawget(_G, name)
        if f then f:Hide() end
    end
end

-- Each step: its scenario name, what it opens (returns the frame to sit beside, or nil), and its lines.
local STEPS = {
    { "fixes", function() if ns.OpenOptions() then return rawget(_G, "SettingsPanel") end end, {
        "Your fixes, grouped by the addon they fix, each switched on or off on its own.",
        "AutoBar updated to 1.61.0, which the poison-items fix wasn't tested on: it shows |cffff8040untested version|r "
            .. "and isn't applied, so nothing breaks quietly. |cffff8040No longer fits|r means a part it needs is gone.",
    } },
    { "retest", function() if ns.OpenOptions() then return rawget(_G, "SettingsPanel") end end, {
        "To retest it on the new version: |cffffd100Try it|r on its row (or /amend try <id>), then /reload.",
        "It runs on that version: |cff80ff80applied|r means it ran. Check the fix still does its job; if not, "
            .. "switch it off and /reload.",
        "It works? |cffffd100Keep it|r (same spot, or /amend keep <id>) writes the version into the fix, so it's an "
            .. "ordinary applied fix again and copies you share carry it.",
    } },
    { "share", function() HideFrames(); ns.OpenExport(ns.demo.snippets[3]); return rawget(_G, "AddonMenderExport") end, {
        "Two ways to share a fix. Export copies it as a string to paste anywhere: Discord, a forum, a mail.",
        "Or send it in game: |cffffd100Share|r on a fix (in the list or the editor), or |cffffd100Share all|r at the "
            .. "top, then pick Party, Raid, Guild, your Target or Whisper. Also /amend share <id>||all <where>.",
        "They need Addon Mender; its Receive shared fixes setting decides who they take fixes from. They see the "
            .. "code before anything is saved: next step. (The menu opens in the demo too, but sends nothing.)",
    } },
    { "import", function() HideFrames(); ns.ShowImport(Incoming(), "a guildmate"); return rawget(_G, "AddonMenderImport") end, {
        "A fix someone sent you. Nothing runs by itself: you see all its code, who sent it and its fingerprint.",
        "The |cffffd100Scan|r line reads the code for you: chat, mail, buying, trading, items, macros, or code that "
            .. "hides what it calls. It's a hint, not a guarantee: still only enable what you trust.",
        "Save only keeps it switched off; Save and enable turns it on. Several at once show as 1 of 5, with Save all.",
        "Fixes for addons you don't have are held, not shown: /amend review, or the setting Fixes for addons you "
            .. "don't have.",
    } },
    { "update", function() HideFrames(); ns.ShowImport(Update(), "a guildmate"); return rawget(_G, "AddonMenderImport") end, {
        "A new copy of a fix you have: you see what changed, line by line (green added, red removed).",
        "You edited yours, so it warns you'd lose your edits. Keep mine changes nothing.",
    } },
    { "write", function() HideFrames(); ns.OpenEditor(ns.demo.snippets[4]); return rawget(_G, "AddonMenderEditor") end, {
        "Write your own: a few lines of Lua that hook the addon after it loads. List the versions you tested.",
        "A fix can check whether the addon now does it itself: it says |cff80ff80maybe not needed|r. Test the addon without "
            .. "it before you delete it.",
    } },
    { "start", function() HideFrames(); ns.Status(); return nil end, {
        "That's the tour. Start with /amend new to write a fix, or /amend import to paste one.",
        "/amend status lists every fix; /amend demo replays this tour.",
    } },
}

local function Show(i)
    local step = STEPS[i]
    ns.demo.step = i
    local ok, anchor = pcall(step[2])
    if not ok then ns.Warn("demo: " .. tostring(anchor)); anchor = nil end
    local p = Panel()
    p:ClearAllPoints()
    if anchor then p:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 8, 0) else p:SetPoint("TOP", UIParent, "TOP", 0, -120) end
    p.text:SetText(table.concat(step[3], "\n\n"))
    p:SetHeight(math.max(170, (p.text:GetStringHeight() or 0) + 100)) -- room for the longer steps
    p.count:SetText(("%d/%d"):format(i, #STEPS))
    p:Show()
    for _, line in ipairs(step[3]) do ns.Print(line) end -- tour lines always print, whatever the logging setting
    if ns.RefreshOptions then ns.RefreshOptions() end
end

function ns.Demo(arg)
    arg = (arg or ""):lower()
    if arg == "off" then
        if not ns.demo then ns.Print("the tour isn't running."); return end
        ns.demo.ending = true
        HideFrames()
        if panel then panel:Hide() end
        ns.demo = nil
        ns.UpdateMarkers()
        if ns.RefreshOptions then ns.RefreshOptions() end
        ns.Print("tour ended: your own fixes are back.")
        return
    end
    if arg == "shots" then
        if not ns.ShotsAllowed then ns.Print("Unknown demo step 'shots'."); return end
        ns.demoShots = not ns.demoShots
        ns.UpdateMarkers()
        ns.Print("screenshot mode " .. (ns.demoShots and "on: DEMO markers hidden" or "off"))
        return
    end
    if not ns.demo then
        ns.demo = Stage()
        ns.UpdateMarkers()
    end
    local i = ns.demo.step or 0
    if arg == "" then i = 1
    elseif arg == "next" then i = math.min(i + 1, #STEPS)
    elseif arg == "back" then i = math.max(i - 1, 1)
    elseif arg == "list" then
        local names = {}
        for k, s in ipairs(STEPS) do names[k] = s[1] end
        ns.Print("demo steps: " .. table.concat(names, ", ") .. ". /amend demo <step>, next, back, off.")
        return
    else
        i = nil
        for k, s in ipairs(STEPS) do if s[1] == arg then i = k end end
        if not i then ns.Print(("Unknown demo step '%s': /amend demo list."):format(arg:gsub("|", "||"))); return end
    end
    Show(i)
end
ns.DEMO_STEPS = STEPS
