-- Settings page (Esc > Options > AddOns > Addon Mender, or /amend): chat logging, who may send you snippets,
-- your snippets grouped by the addon they fix (on/off, edit, export, delete), and fixes from fix packs.
local _, ns = ...
local category, panel, list, rows, logDrop, recvDrop, otherDrop = nil, nil, nil, {}, nil, nil, nil

local function Esc(t) return (tostring(t):gsub("|", "||")) end

local function Tip(owner, title, text)
    owner:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 1, 1)
        GameTooltip:AddLine(text, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function LogChoices()
    local c = {
        { "off", "Off", "Only warnings and replies to your commands." },
        { "basic", "Basic", "Also one line per fix at login (applied, skipped)." },
    }
    if ns.IsDevBuild() or ns.ChatLevel() == "verbose" then
        c[3] = { "verbose", "Verbose", "For developers: everything basic shows, plus detail." }
    end
    return c
end
local RECV = {
    { "off", "Off", "Ignore snippets other players send you. Pasted strings still work." },
    { "trusted", "Friends, guild, group", "Accept offers from your party, raid, guild, or a friend's whisper." },
    { "anyone", "Anyone", "Accept offers from anyone. You still see the code and choose before anything is saved." },
}
local OTHER = {
    { "hide", "Hide", "Fixes sent to you for addons you don't have wait out of sight. /amend review shows them." },
    { "show", "Show", "Show every fix sent to you, also for addons you don't have." },
}

local function Dropdown(name, label, anchor, y, width, choices, get, set)
    local l = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    l:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
    l:SetText(label)
    local d = CreateFrame("Frame", name, panel, "UIDropDownMenuTemplate")
    d:SetPoint("LEFT", l, "RIGHT", -4, -2)
    UIDropDownMenu_SetWidth(d, width)
    UIDropDownMenu_Initialize(d, function()
        for _, c in ipairs(choices()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.checked = c[2], get() == c[1]
            info.tooltipTitle, info.tooltipText, info.tooltipOnButton = c[2], c[3], true
            info.func = function() if not ns.DemoRefuses() then set(c[1]) end ns.RefreshOptions() end
            UIDropDownMenu_AddButton(info)
        end
    end)
    d.choices, d.get = choices, get
    return l, d
end

local function FixOf(id)
    for _, f in ipairs(ns.Fixes()) do if f.id == id then return f end end
end
local function StatusText(fix)
    if not fix then return "|cffaaaaaa" .. "not run yet|r" end
    local color = ns.WARN[fix.status] and "|cffff8040" or (fix.status == "applied" and "|cff80ff80" or "|cffaaaaaa")
    return color .. (ns.STATUS_LABEL[fix.status] or fix.status) .. (fix.trial and " (trying)" or "") .. "|r"
end

StaticPopupDialogs.ADDONMENDER_DELETE = {
    text = "Delete the snippet '%s'? This can't be undone (export it first to keep a copy).",
    button1 = DELETE or "Delete", button2 = CANCEL or "Cancel",
    OnAccept = function(_, id) ns.DeleteSnippet(id); ns.Print("deleted; /reload to undo what it did."); ns.RefreshOptions() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

-- A row: a heading (an addon's name) or a snippet (on/off, title, status, Edit, Export, Delete) or a pack fix.
local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Frame", nil, list)
    r:SetSize(580, 24)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * 26)
    r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
    r.check:SetSize(24, 24)
    r.check:SetPoint("LEFT", 12, 0)
    r.text = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    r.text:SetPoint("LEFT", 40, 0)
    r.text:SetWidth(266)
    r.text:SetJustifyH("LEFT")
    r.buttons = {}
    for k, label in ipairs({ "Share", "Edit", "Export", "Delete" }) do
        local b = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
        b:SetSize(64, 20)
        b:SetPoint("LEFT", 310 + (k - 1) * 68, 0)
        b:SetText(label)
        r.buttons[k] = b
    end
    r.try = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
    r.try:SetSize(58, 20)
    r.try:SetPoint("LEFT", 248, 0)
    r.try:SetText("Try it")
    rows[i] = r
    return r
end

function ns.RefreshOptions()
    if not (panel and list) then return end
    for _, d in ipairs({ logDrop, recvDrop, otherDrop }) do
        for _, c in ipairs(d.choices()) do if c[1] == d.get() then UIDropDownMenu_SetText(d, c[2]) end end
    end
    local entries, targets, seen = {}, {}, {}
    for _, s in ipairs(ns.Snippets()) do
        if not seen[s.target] then seen[s.target] = true; targets[#targets + 1] = s.target end
    end
    table.sort(targets)
    for _, t in ipairs(targets) do
        entries[#entries + 1] = { head = t .. (ns.IsLoaded(t) and "" or " |cffaaaaaa(not loaded)|r") }
        for _, s in ipairs(ns.SnippetsFor(t)) do entries[#entries + 1] = { snippet = s } end
    end
    local packs = {}
    for _, f in ipairs(ns.Fixes()) do if f.source ~= "snippet" then packs[#packs + 1] = f end end
    if #packs > 0 then
        entries[#entries + 1] = { head = "From fix packs" }
        for _, f in ipairs(packs) do entries[#entries + 1] = { fix = f } end
    end
    if #entries == 0 then entries[1] = { head = "|cffaaaaaaNo snippets yet: New snippet writes one, Import pastes one.|r" } end
    for i, e in ipairs(entries) do
        local r = Row(i)
        r:Show()
        r.check:SetShown(e.snippet ~= nil)
        for _, b in ipairs(r.buttons) do b:SetShown(e.snippet ~= nil) end
        local f = e.snippet and e.snippet.enabled and FixOf(e.snippet.id)
        local miss = f and f.versionMiss and not f.trial and f
        local trying = f and f.trial and f.status == "applied" and f
        r.try:SetShown((miss or trying) and true or false)
        r.text:SetWidth((miss or trying) and 204 or 266)
        if miss then
            r.try:SetText("Try it")
            r.try:SetScript("OnClick", function() if ns.TrySnippet(e.snippet.id) then ns.RefreshOptions() end end)
            Tip(r.try, "Try it on " .. (miss.version or "this version"), miss.why .. "|n|nRun it on this version from the next /reload.")
        elseif trying then
            r.try:SetText("Keep it")
            r.try:SetScript("OnClick", function() if ns.KeepSnippet(e.snippet.id) then ns.RefreshOptions() end end)
            Tip(r.try, "Keep it on " .. trying.trial, "It works? Write " .. trying.trial .. " into its versions, so it's "
                .. "an ordinary applied fix and copies you share say so too.")
        end
        if e.head then
            r.text:SetPoint("LEFT", 4, 0)
            r.text:SetText("|cffffd100" .. e.head .. "|r")
        elseif e.fix then
            r.text:SetPoint("LEFT", 40, 0)
            r.text:SetText(Esc(e.fix.title) .. "  " .. StatusText(e.fix))
            Tip(r, e.fix.title, e.fix.why or "")
        else
            local s = e.snippet
            r.text:SetPoint("LEFT", 40, 0)
            r.text:SetText(Esc(s.title) .. "  " .. (s.enabled and StatusText(FixOf(s.id)) or "|cffaaaaaaswitched off|r"))
            r.check:SetChecked(s.enabled)
            r.check:SetScript("OnClick", function(c) ns.SetSnippetEnabled(s.id, c:GetChecked()); ns.RefreshOptions() end)
            Tip(r.check, "On / off", "Switching off takes effect fully after /reload.")
            local fix = FixOf(s.id)
            Tip(r, s.title, ("id %s, fingerprint %s%s\n%s"):format(s.id, s.hash,
                s.origin and (", from " .. tostring(s.origin.from)) or "", fix and fix.why or ""))
            r.buttons[1]:SetScript("OnClick", function(b) ns.ShareMenu(b, { s }, s.title) end)
            Tip(r.buttons[1], "Share", "Send this fix to your party, raid, guild, target or a player. They see the code "
                .. "before anything is saved.")
            r.buttons[2]:SetScript("OnClick", function() ns.OpenEditor(s) end)
            r.buttons[3]:SetScript("OnClick", function() ns.OpenExport(s) end)
            r.buttons[4]:SetScript("OnClick", function() StaticPopup_Show("ADDONMENDER_DELETE", s.title, nil, s.id) end)
        end
    end
    for i = #entries + 1, #rows do rows[i]:Hide() end
    list:SetHeight(math.max(1, #entries * 26))
end

local function Build()
    panel = CreateFrame("Frame")
    panel.name = "Addon Mender"
    ns.Marker(panel)
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Addon Mender")
    local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    note:SetText("Small fixes for other addons, run after they load. Share them as snippets.")
    local logLabel
    logLabel, logDrop = Dropdown("AddonMenderLogDropDown", "Chat logging", note, -20, 100, LogChoices, ns.ChatLevel,
        ns.SetChatLevel)
    local recvLabel
    recvLabel, recvDrop = Dropdown("AddonMenderRecvDropDown", "Receive shared fixes", logLabel, -18, 150,
        function() return RECV end, ns.ReceiveMode, function(v) AddonMenderDB.receive = v end)
    local otherLabel
    otherLabel, otherDrop = Dropdown("AddonMenderOtherDropDown", "Fixes for addons you don't have", recvLabel, -18, 90,
        function() return OTHER end, ns.OtherAddonsMode, function(v)
            AddonMenderDB.otherAddons = v
            if v == "show" and #ns.held > 0 then ns.ShowHeld() end
        end)

    local x = 0
    for _, b in ipairs({
        { "New snippet", "Write a fix as a snippet. Also /amend new.", function() ns.OpenEditor(nil) end },
        { "Import", "Paste a snippet string someone shared. Also /amend import.", function() ns.OpenImportBox() end },
        { "Run self-tests", "Each applied fix checks its effect is there. Also /amend test.", function() ns.SelfTest() end },
        { "Status in chat", "Every fix and what happened to it. Also /amend status.", function() ns.Status() end },
        { "Share all", "Send every snippet to your party, raid, guild, target or a player. Also /amend share all <to>.",
            function(b) ns.ShareMenu(b, ns.Snippets(), "all snippets") end },
    }) do
        local btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        btn:SetSize(112, 24)
        btn:SetPoint("TOPLEFT", otherLabel, "BOTTOMLEFT", x, -16)
        btn:SetText(b[1])
        btn:SetScript("OnClick", b[3])
        Tip(btn, b[1], b[2])
        x = x + 118
    end
    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", otherLabel, "BOTTOMLEFT", 0, -52)
    scroll:SetPoint("BOTTOMRIGHT", -30, 12)
    list = CreateFrame("Frame", nil, scroll)
    list:SetSize(580, 1)
    scroll:SetScrollChild(list)
    panel:SetScript("OnShow", ns.RefreshOptions)

    local Settings = rawget(_G, "Settings")
    if type(Settings) == "table" and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local ok, err = pcall(function()
            category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
            Settings.RegisterAddOnCategory(category)
        end)
        if not ok then ns.Log("verbose", "settings page: " .. tostring(err)) end
    end
end
table.insert(ns.onLoad, Build)

-- Returns true if the settings page opened.
function ns.OpenOptions()
    local Settings = rawget(_G, "Settings")
    if not (category and Settings and Settings.OpenToCategory) then return false end
    return pcall(Settings.OpenToCategory, category.GetID and category:GetID() or category) and true or false
end
