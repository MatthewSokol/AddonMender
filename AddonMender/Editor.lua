-- Windows for snippets: the editor (new or edit), the export string to copy, and the box to paste one into.
local _, ns = ...

local TEMPLATE = [[
-- id, target and title come from the fields above.
AddonMender.AddFix({
    versions = { "1.0.0" },      -- the target versions you tested ("1.0.*" matches a prefix)
    fits = function()            -- is the thing you hook still there?
        return type(SomeAddon) == "table" and type(SomeAddon.SomeFunction) == "function"
    end,
    apply = function(fix)
        hooksecurefunc(SomeAddon, "SomeFunction", function() end)
        return "applied"         -- or "notneeded" when the addon already does it
    end,
})
]]

local function Window(name, title, w, h)
    local f = CreateFrame("Frame", name, UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    ns.Marker(f)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f.TitleText = rawget(f, "TitleText") or f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.TitleText:SetText(title)
    tinsert(UISpecialFrames, name)
    return f
end

local function TextArea(parent, top, bottom)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, top)
    scroll:SetPoint("BOTTOMRIGHT", -32, bottom)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetMaxLetters(0) -- no limit: a shared snippet string can be several thousand characters
    box:SetFontObject(ChatFontNormal)
    box:SetWidth(parent:GetWidth() - 50)
    box:SetAutoFocus(false)
    box:SetScript("OnEscapePressed", function(e) e:ClearFocus() end)
    scroll:SetScrollChild(box)
    return box
end

local function Field(parent, label, x, y, w)
    local l = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    l:SetPoint("TOPLEFT", x, y)
    l:SetText(label)
    local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    e:SetSize(w, 20)
    e:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 4, -2)
    e:SetAutoFocus(false)
    return e
end

local function Button(parent, text, x, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(150, 24)
    b:SetPoint("BOTTOMLEFT", x, 14)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

-- Saves what the editor holds. Your own edits never prompt; taking another snippet's id is refused.
function ns.SaveFromEditor(editing, fields, enable)
    local s = { id = fields.id, target = fields.target, title = fields.title ~= "" and fields.title or fields.id,
        code = fields.code }
    local ok, why = ns.ValidSnippet(s)
    if not ok then return false, why end
    local other = ns.FindSnippet(s.id)
    if other and other ~= editing then
        return false, ("the id '%s' is taken by your snippet '%s'; pick another"):format(s.id, other.title or other.id)
    end
    local origin = editing and editing.origin
    if editing and editing.id ~= s.id then ns.DeleteSnippet(editing.id) end
    local keepOn = editing and editing.enabled
    local rec = ns.SaveSnippet(s, enable or keepOn, nil)
    rec.origin = origin -- kept, so a later replacement can tell you edited it
    return true, rec
end

local editor
function ns.OpenEditor(s)
    if not editor then
        editor = Window("AddonMenderEditor", "Addon Mender: snippet", 680, 520)
        editor.id = Field(editor, "Id (letters, digits, . _ -)", 16, -32, 180)
        editor.target = Field(editor, "Addon it fixes (folder name)", 220, -32, 200)
        editor.title = Field(editor, "Title", 444, -32, 210)
        editor.code = TextArea(editor, -84, 70)
        editor.err = editor:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
        editor.err:SetPoint("BOTTOMLEFT", 16, 44)
        local function Save(enable)
            local ok, res = ns.SaveFromEditor(editor.editing, { id = editor.id:GetText(),
                target = editor.target:GetText(), title = editor.title:GetText(), code = editor.code:GetText() }, enable)
            if not ok then editor.err:SetText(res); return end
            ns.Print(("%s: saved%s."):format(res.title, res.enabled and ", switched on" or ", switched off"))
            editor:Hide()
            if ns.RefreshOptions then ns.RefreshOptions() end
        end
        Button(editor, "Save", 14, function() Save(false) end)
        editor.enableBtn = Button(editor, "Save and enable", 174, function() Save(true) end)
        Button(editor, "Cancel", 334, function() editor:Hide() end)
        editor.shareBtn = Button(editor, "Share", 514, function(b)
            local s = editor.editing and ns.FindSnippet(editor.editing.id)
            if not s then return end
            if editor.code:GetText() ~= s.code or editor.title:GetText() ~= s.title then
                editor.err:SetText("Save first: Share sends the saved copy."); return
            end
            ns.ShareMenu(b, { s }, s.title)
        end)
    end
    editor.editing = s
    editor.id:SetText(s and s.id or "")
    editor.target:SetText(s and s.target or "")
    editor.title:SetText(s and s.title or "")
    editor.code:SetText(s and s.code or TEMPLATE)
    editor.err:SetText("")
    editor.enableBtn:SetShown(not (s and s.enabled))
    editor.shareBtn:SetShown(s ~= nil) -- a new snippet has nothing saved to share yet
    editor:Show()
end

local export
function ns.OpenExport(s)
    if not export then
        export = Window("AddonMenderExport", "Addon Mender: export", 520, 260)
        export.note = export:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        export.note:SetPoint("TOPLEFT", 16, -32)
        export.box = TextArea(export, -52, 48)
        Button(export, "Close", 14, function() export:Hide() end)
    end
    export.note:SetText(("%s: press Ctrl+C to copy, then paste it anywhere."):format(s.title))
    export.box:SetText(ns.Encode(s))
    export:Show()
    export.box:SetFocus()
    export.box:HighlightText()
end

local import
function ns.OpenImportBox()
    if not import then
        import = Window("AddonMenderImportBox", "Addon Mender: import", 520, 260)
        local note = import:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        note:SetPoint("TOPLEFT", 16, -32)
        note:SetText("Paste a snippet string (it starts with AMEND1:). You'll see the code before anything is saved.")
        import.box = TextArea(import, -52, 48)
        Button(import, "Import", 14, function()
            if ns.ImportString(import.box:GetText()) then import:Hide() end
        end)
        Button(import, "Cancel", 174, function() import:Hide() end)
    end
    import.box:SetText("")
    import:Show()
    import.box:SetFocus()
end
