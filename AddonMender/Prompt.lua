-- The import prompt: shows a received or pasted snippet in full before anything is saved. A new snippet gets
-- Save only / Save and enable / Cancel; one that would replace yours gets the changes line by line and
-- Replace only / Replace and enable / Keep mine, with a warning if you edited your copy. Other snippets you have
-- for the same mod are listed, so a duplicate shows.
local _, ns = ...

-- Line diff (longest common subsequence): a list of { "+"|"-"|" ", line }.
function ns.Diff(old, new)
    local a, b = {}, {}
    for l in (old .. "\n"):gmatch("(.-)\n") do a[#a + 1] = l end
    for l in (new .. "\n"):gmatch("(.-)\n") do b[#b + 1] = l end
    if #a * #b > 250000 then return { { "!", "too long to compare line by line" } } end
    local L = {}
    for i = #a + 1, 1, -1 do
        L[i] = {}
        for j = #b + 1, 1, -1 do
            if i > #a or j > #b then L[i][j] = 0
            elseif a[i] == b[j] then L[i][j] = L[i + 1][j + 1] + 1
            else L[i][j] = math.max(L[i + 1][j], L[i][j + 1]) end
        end
    end
    local out, i, j = {}, 1, 1
    while i <= #a or j <= #b do
        if i <= #a and j <= #b and a[i] == b[j] then out[#out + 1] = { " ", a[i] }; i, j = i + 1, j + 1
        elseif j <= #b and (i > #a or L[i][j + 1] >= L[i + 1][j]) then out[#out + 1] = { "+", b[j] }; j = j + 1
        else out[#out + 1] = { "-", a[i] }; i = i + 1 end
    end
    return out
end

local function Esc(t) return (tostring(t):gsub("|", "||")) end

-- The text the prompt shows: what it is, where from, what it would change. Also used by the tests.
function ns.ImportSummary(s, from)
    local kind, mine = ns.ImportKind(s)
    local lines = {
        ("|cffffd100%s|r  for |cffffd100%s|r"):format(Esc(s.title or s.id), Esc(s.target)),
        ("id %s, fingerprint %s, from %s"):format(Esc(s.id), ns.Hash(s.code), from and Esc(from) or "a pasted string"),
        "|cffff8040This is code that runs as part of your UI. Only enable code you've read or that comes from "
            .. "someone you trust.|r",
    }
    lines[#lines + 1] = ns.ScanLine(s) -- reads the code only; a hint, not a guarantee
    local others = {}
    for _, o in ipairs(ns.SnippetsFor(s.target)) do
        if o.id ~= s.id then others[#others + 1] = Esc(o.title or o.id) end
    end
    if #others > 0 then
        lines[#lines + 1] = ("You already have %d snippet(s) for %s: %s."):format(#others, Esc(s.target),
            table.concat(others, ", "))
    end
    if kind == "replace" then
        lines[#lines + 1] = ("|cffffd100This replaces your snippet '%s'%s.|r"):format(Esc(mine.title or mine.id),
            mine.enabled and " (switched on)" or "")
        if ns.EditedLocally(mine) then
            lines[#lines + 1] = "|cffff4040You edited your copy since you got it: replacing it loses your edits.|r"
        end
    end
    return table.concat(lines, "\n"), kind, mine
end

-- The code pane: the code, or for a replacement the changes (+ green, - red).
function ns.ImportBody(s, kind, mine)
    if kind ~= "replace" then return Esc(s.code) end
    local out = {}
    for _, d in ipairs(ns.Diff(mine.code, s.code)) do
        local color = d[1] == "+" and "|cff40ff40" or (d[1] == "-" and "|cffff6060" or "|cffaaaaaa")
        out[#out + 1] = color .. d[1] .. " " .. Esc(d[2]) .. "|r"
    end
    return table.concat(out, "\n")
end

local prompt
local function Build()
    prompt = CreateFrame("Frame", "AddonMenderImport", UIParent, "BasicFrameTemplateWithInset")
    prompt:SetSize(620, 500)
    prompt:SetPoint("CENTER")
    prompt:SetFrameStrata("DIALOG")
    ns.Marker(prompt)
    prompt:SetMovable(true)
    prompt:EnableMouse(true)
    prompt:RegisterForDrag("LeftButton")
    prompt:SetScript("OnDragStart", prompt.StartMoving)
    prompt:SetScript("OnDragStop", prompt.StopMovingOrSizing)
    prompt.TitleText = rawget(prompt, "TitleText") or prompt:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    prompt.TitleText:SetText("Addon Mender: import a fix")
    prompt.head = prompt:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    prompt.head:SetPoint("TOPLEFT", 14, -32)
    prompt.head:SetWidth(590)
    prompt.head:SetJustifyH("LEFT")
    local scroll = CreateFrame("ScrollFrame", nil, prompt, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", prompt.head, "BOTTOMLEFT", 0, -10) -- below however many header lines there are
    scroll:SetPoint("BOTTOMRIGHT", -32, 48)
    prompt.code = CreateFrame("EditBox", nil, scroll)
    prompt.code:SetMultiLine(true)
    prompt.code:SetMaxLetters(0)
    prompt.code:SetFontObject(ChatFontNormal)
    prompt.code:SetWidth(560)
    prompt.code:SetAutoFocus(false)
    prompt.code:SetScript("OnEscapePressed", function(e) e:ClearFocus() end)
    prompt.code:SetScript("OnTextChanged", function(e, user) if user then e:SetText(e.shown or "") end end) -- read-only
    scroll:SetScrollChild(prompt.code)
    prompt.buttons = {}
    for i = 1, 5 do
        local b = CreateFrame("Button", nil, prompt, "UIPanelButtonTemplate")
        b:SetSize(112, 24)
        b:SetPoint("BOTTOMLEFT", 14 + (i - 1) * 118, 14)
        prompt.buttons[i] = b
    end
    tinsert(UISpecialFrames, "AddonMenderImport") -- Escape closes it: skips this one and the rest
    prompt:SetScript("OnHide", function()
        if prompt.advancing then return end
        local left = #ns.importQueue - ns.importAt
        if left > 0 then ns.Print(("%d more shared fix(es) skipped."):format(left)) end
        ns.importQueue, ns.importAt = {}, 0
    end)
end

-- Fixes wait in a queue and show one at a time ("2 of 5"); Save all / Save all and enable take the rest.
ns.importQueue, ns.importAt = {}, 0
local function Save(item, enable)
    ns.SaveSnippet(item.s, enable, { from = item.from or "pasted" })
    ns.Print(item.s.title .. (enable and ": saved and switched on." or ": saved, switched off."))
end
local ShowAt
local function Advance()
    if ns.importAt < #ns.importQueue then
        ShowAt(ns.importAt + 1)
    else
        prompt.advancing = true
        prompt:Hide()
        prompt.advancing = nil
        ns.importQueue, ns.importAt = {}, 0
    end
    if ns.RefreshOptions then ns.RefreshOptions() end
end
local function SaveRest(enable)
    for k = ns.importAt, #ns.importQueue do
        local item = ns.importQueue[k]
        local kind, mine = ns.ImportKind(item.s)
        if kind == "same" then -- nothing to do
        elseif kind == "replace" and ns.EditedLocally(mine) then
            ns.Print(item.s.title .. ": kept yours (you edited it); import it on its own to replace it.")
        else
            Save(item, enable)
        end
    end
    ns.importAt = #ns.importQueue
    Advance()
end
ShowAt = function(k)
    ns.importAt = k
    local item = ns.importQueue[k]
    local s, from, n = item.s, item.from, #ns.importQueue
    local head, kind, mine = ns.ImportSummary(s, from)
    prompt.TitleText:SetText("Addon Mender: import a fix" .. (n > 1 and ("  (%d of %d)"):format(k, n) or ""))
    prompt.head:SetText(head)
    prompt.code.shown = ns.ImportBody(s, kind, mine)
    prompt.code:SetText(prompt.code.shown)
    local replace, batch = kind == "replace", n - k > 0
    local labels = replace and { "Replace only", "Replace and enable", "Keep mine" }
        or { "Save only", "Save and enable", batch and "Skip" or "Cancel" }
    labels[4], labels[5] = "Save all", "Save all and enable"
    local actions = {
        function() Save(item, false); Advance() end,
        function() Save(item, true); Advance() end,
        function() Advance() end,
        function() SaveRest(false) end,
        function() SaveRest(true) end,
    }
    local w, step = batch and 112 or 170, batch and 118 or 196 -- three buttons get room for "Replace and enable"
    for i, b in ipairs(prompt.buttons) do
        b:SetText(labels[i])
        b:SetShown(i <= 3 or batch)
        b:SetWidth(w)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", 14 + (i - 1) * step, 14)
        b:SetScript("OnClick", actions[i])
    end
    prompt:Show()
end

function ns.ShowImport(s, from)
    if not prompt then Build() end
    if not prompt:IsShown() then ns.importQueue, ns.importAt = {}, 0 end -- a closed prompt starts a new batch
    table.insert(ns.importQueue, { s = s, from = from })
    if ns.importAt == 0 then ShowAt(1) else ShowAt(ns.importAt) end -- refresh "k of n" and the all-buttons
end
