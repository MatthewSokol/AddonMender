-- Welcome and What's new: once after a fresh install (welcome) or an upgrade (the highlights of each version since
-- the one last seen), after login settles and out of combat. Take the tour runs /amend demo. /amend whatsnew
-- shows it again. lastSeenVersion is saved when it closes.
local _, ns = ...

-- Newest first, at most three short lines a version, from CHANGELOG.md's bold leads.
ns.WhatsNew = {
    { v = "1.0.1",
        "A fix skipped after its addon updated now says \"untested version\": it may work, so Try it.",
        "\"No longer fits\" now only means a part the fix needs is gone.",
        "\"Not needed\" is now \"maybe not needed\": test without the fix before you delete it.",
    },
    { v = "1.0.0",
        "Fixes for the addons you use, run after they load: their updates can't wipe them.",
        "A fix the addon has outgrown says \"no longer fits\" instead of breaking quietly.",
        "Share fixes in game or as a string; you always see the code before it's saved.",
    },
}

local function Parts(v)
    local a, b, c = tostring(v or ""):match("(%d+)%.(%d+)%.(%d+)")
    if not a then return nil end
    return { tonumber(a), tonumber(b), tonumber(c) }
end
function ns.VersionLess(x, y) -- "1.2.0" < "1.10.0"; nil sorts first
    local a, b = Parts(x), Parts(y)
    if not a then return b ~= nil end
    if not b then return false end
    for i = 1, 3 do
        if a[i] ~= b[i] then return a[i] < b[i] end
    end
    return false
end
-- The X.Y.Z this build counts as: its own, or for an untagged dev build the newest entry.
function ns.RunningXYZ()
    local p = Parts(ns.Version())
    return p and table.concat(p, ".") or ns.WhatsNew[1].v
end

-- What to show: "welcome", "whatsnew" with the entries since lastSeen, or nil.
function ns.PopupKind(fresh, lastSeen)
    if fresh then return "welcome" end
    local running, list = ns.RunningXYZ(), {}
    for _, e in ipairs(ns.WhatsNew) do
        if ns.VersionLess(lastSeen, e.v) and not ns.VersionLess(running, e.v) then list[#list + 1] = e end
    end
    if #list == 0 then return nil end
    return "whatsnew", list
end

local frame
local function Build()
    frame = CreateFrame("Frame", "AddonMenderWhatsNew", UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(440, 250)
    frame:SetPoint("CENTER", 0, 120)
    frame:SetFrameStrata("DIALOG")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame.TitleText = rawget(frame, "TitleText") or frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    frame.text:SetPoint("TOPLEFT", 16, -34)
    frame.text:SetWidth(408)
    frame.text:SetJustifyH("LEFT")
    local tour = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    tour:SetSize(140, 24)
    tour:SetPoint("BOTTOMLEFT", 16, 14)
    tour:SetText("Take the tour")
    tour:SetScript("OnClick", function() frame:Hide(); ns.Demo("") end)
    local close = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    close:SetSize(100, 24)
    close:SetPoint("BOTTOMRIGHT", -16, 14)
    close:SetText("Close")
    close:SetScript("OnClick", function() frame:Hide() end)
    frame:SetScript("OnHide", function() AddonMenderDB.lastSeenVersion = ns.RunningXYZ() end)
    tinsert(UISpecialFrames, "AddonMenderWhatsNew")
end

function ns.ShowPopup(kind, list)
    if not frame then Build() end
    local lines
    if kind == "welcome" then
        frame.TitleText:SetText("Welcome to Addon Mender")
        lines = {
            "Small fixes for the addons you use, run after they load, so their updates can't wipe them. "
                .. "Write one with /amend new, paste one with /amend import, or share yours.",
            "",
            "|cffffd100/amend|r opens the settings. Take the tour to see it all with made-up fixes.",
        }
    else
        local title = list[1].v
        if ns.VersionLess(title, ns.RunningXYZ()) then title = ns.RunningXYZ() end
        frame.TitleText:SetText("What's new in Addon Mender " .. title)
        lines = {}
        for i, e in ipairs(list) do
            if i > 3 then lines[#lines + 1] = "And more: see the changelog."; break end
            lines[#lines + 1] = "|cffffd100" .. e.v .. "|r"
            for _, l in ipairs(e) do lines[#lines + 1] = "- " .. l end
        end
    end
    frame.text:SetText(table.concat(lines, "\n"))
    frame:Show()
end

local waiter = CreateFrame("Frame")
waiter:RegisterEvent("PLAYER_ENTERING_WORLD")
waiter:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(4, function()
            local kind, list = ns.PopupKind(ns.freshInstall, AddonMenderDB.lastSeenVersion)
            if not kind then AddonMenderDB.lastSeenVersion = ns.RunningXYZ(); return end
            if InCombatLockdown() then
                self.kind, self.list = kind, list
                self:RegisterEvent("PLAYER_REGEN_ENABLED")
            else
                ns.ShowPopup(kind, list)
            end
        end)
    else -- PLAYER_REGEN_ENABLED
        ns.ShowPopup(self.kind, self.list)
    end
end)
