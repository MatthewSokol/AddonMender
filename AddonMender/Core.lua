-- Addon Mender: runs fixes for other people's addons at runtime, after the addon they fix loads, and reports
-- what happened to each. It ships no fixes: they come from fix packs (addons that call AddonMender.AddFix) and
-- from snippets (Lua kept in the settings, Snippets.lua). Nothing edits another addon's files, so updating the
-- target can't wipe a fix, and a fix written for another version is skipped with a warning, not applied.
local ADDON_NAME, ns = ...
ns.ADDON_NAME = ADDON_NAME
ns.fixes = {}

local API = { API_VERSION = 1 }
_G.AddonMender = API
ns.API = API

function ns.Print(msg) print("|cff6fc3dfAddon Mender|r: " .. msg) end
function ns.Warn(msg) print("|cff6fc3dfAddon Mender|r: |cffff8040" .. msg .. "|r") end

-- Chat logging: off (the default on every build), basic or verbose. It limits routine lines only: warnings,
-- errors and replies to commands always print. Only an explicit choice is saved, and it's never reset.
local LOG_LEVEL = { off = 0, basic = 1, verbose = 2 }
function ns.ChatLevel()
    local v = AddonMenderDB and AddonMenderDB.chatLog
    return LOG_LEVEL[v] and v or "off"
end
function ns.SetChatLevel(level)
    if not LOG_LEVEL[level] then return false end
    AddonMenderDB.chatLog = level
    return true
end
function ns.Log(level, msg)
    if LOG_LEVEL[ns.ChatLevel()] >= LOG_LEVEL[level] then ns.Print(msg) end
end

local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local IsLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
function ns.Version() return GetMeta(ADDON_NAME, "Version") or "" end
function ns.IsDevBuild(v)
    v = v or ns.Version()
    return v:match("^v?%d+%.%d+%.%d+$") == nil
end
ns.GetMeta, ns.IsLoaded = GetMeta, IsLoaded

-- The target's version, or the one /amend fakever set for testing (it wins until cleared).
function ns.TargetVersion(target)
    local fake = AddonMenderDB and AddonMenderDB.fakeVersion and AddonMenderDB.fakeVersion[target]
    if fake then return fake, true end
    return GetMeta(target, "Version") or "", false
end

-- A tested version matches exactly, or by prefix when it ends in "*" ("1.60.1.*").
function ns.VersionListed(list, v)
    for _, x in ipairs(list or {}) do
        if x == v or (x:sub(-1) == "*" and v:sub(1, #x - 1) == x:sub(1, -2)) then return true end
    end
    return false
end

-- Status: applied, notneeded, notloaded, untested, nofit, error. The last three are warnings. Each says only what is
-- known: untested = the target's version isn't in the fix's list, nothing more; nofit = something it hooks is gone;
-- notneeded = the fix's own check says so, which can be wrong, hence "maybe".
ns.WARN = { untested = true, nofit = true, error = true }
ns.STATUS_LABEL = { applied = "applied", notneeded = "maybe not needed", notloaded = "skipped",
    untested = "untested version", nofit = "no longer fits", error = "error", waiting = "waiting", off = "switched off" }

local ready = false -- the saved settings are loaded; fixes added from now on run at once

function ns.SetStatus(fix, status, why)
    if status == "notneeded" then
        why = (why and why .. ". " or "") .. "That's the fix's own check, on this character "
            .. "and for now: test without it before you delete it"
    end
    fix.status, fix.why = status, why
end

function ns.Run(fix)
    if fix.ran or fix.disabled then return end
    if not IsLoaded(fix.target) then return ns.SetStatus(fix, "notloaded", fix.target .. " isn't loaded") end
    fix.ran = true
    local v, fake = ns.TargetVersion(fix.target)
    fix.version = v .. (fake and " (faked)" or "")
    if fix.triedOn and fix.triedOn[v] then
        fix.trial = v -- the player chose to try it on this version (/amend try)
    elseif not ns.VersionListed(fix.versions, v) then
        local miss = ("%s %s isn't a version this fix was tested on (%s); not applied. "):format(
            fix.target, fix.version, table.concat(fix.versions or {}, ", "))
        local ran, good, reason = pcall(fix.fits) -- it only looks, so ask it: is what the fix hooks still there?
        if ran and good then
            fix.versionMiss = true -- can be tried
            return ns.SetStatus(fix, "untested", miss .. "What it hooks is still there, so it may well work: Try it")
        end
        return ns.SetStatus(fix, "nofit", miss .. "It needs an update: "
            .. (ran and (reason or "the hook point is missing") or "its check failed: " .. tostring(good)))
    end
    local ok, fits, why = pcall(fix.fits)
    if not ok then return ns.SetStatus(fix, "error", "check failed: " .. tostring(fits)) end
    if not fits then return ns.SetStatus(fix, "nofit", (why or "the hook point is missing") .. "; not applied") end
    local ok2, res, detail = pcall(fix.apply, fix)
    if not ok2 then return ns.SetStatus(fix, "error", tostring(res)) end
    if res == nil then return end -- the fix keeps its own status (it finishes later, from a hook)
    ns.SetStatus(fix, res == "notneeded" and "notneeded" or "applied", detail)
    if fix.trial then fix.why = "trying it on " .. fix.trial .. " (/amend try)" .. (fix.why and ": " .. fix.why or "") end
end

-- AddonMender.AddFix(spec): see API.md. Returns the fix, or nil and why.
function API.AddFix(spec)
    if type(spec) ~= "table" then return nil, "a fix is a table" end
    local snip = ns.loadingSnippet -- inside a snippet, id, target and title default to the snippet's
    if snip then
        spec.id, spec.target, spec.title = spec.id or snip.id, spec.target or snip.target, spec.title or snip.title
        spec.triedOn = snip.triedOn -- versions the player chose to try it on
    end
    if type(spec.id) ~= "string" or type(spec.target) ~= "string" then return nil, "a fix needs an id and a target" end
    if type(spec.fits) ~= "function" or type(spec.apply) ~= "function" then return nil, spec.id .. ": fits and apply" end
    if type(spec.versions) ~= "table" or #spec.versions == 0 then return nil, spec.id .. ": versions" end
    for _, fix in ipairs(ns.fixes) do
        if fix.id == spec.id then return nil, spec.id .. " is already added" end
    end
    local fix = spec
    fix.title = fix.title or fix.id
    fix.source = snip and "snippet" or (fix.source or "pack")
    fix.status, fix.why = "waiting", "not run yet"
    ns.fixes[#ns.fixes + 1] = fix
    if ready then ns.Run(fix) end
    return fix
end
function API.SetStatus(fix, status, why) ns.SetStatus(fix, status, why) end
function API.Log(level, msg) ns.Log(level, msg) end
function API.Warn(msg) ns.Warn(msg) end
function API.GetOption(fix, key)
    local saved = AddonMenderDB and AddonMenderDB.options and AddonMenderDB.options[fix.id]
    if saved and saved[key] ~= nil then return saved[key] end
    for _, o in ipairs(fix.options or {}) do
        if o.key == key then return o.default end
    end
end

function ns.Line(fix)
    return ("%s%s: %s%s"):format(fix.title, fix.version and (" (" .. fix.target .. " " .. fix.version .. ")") or "",
        ns.STATUS_LABEL[fix.status] or fix.status, fix.why and (" - " .. fix.why) or "")
end

-- One line per fix after login: routine ones at basic, warnings always.
function ns.Report()
    for _, fix in ipairs(ns.fixes) do
        if ns.WARN[fix.status] then ns.Warn(ns.Line(fix)) else ns.Log("basic", ns.Line(fix)) end
    end
end

ns.onLoad, ns.onTargetLoaded = {}, {}
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent(event)
        C_Timer.After(3, ns.Report) -- after the targets' own login work, so late results count
        return
    end
    if name == ADDON_NAME then
        ns.freshInstall = AddonMenderDB == nil -- no saved data at all: the welcome popup
        AddonMenderDB = AddonMenderDB or {}
        local db = AddonMenderDB
        db.fakeVersion = type(db.fakeVersion) == "table" and db.fakeVersion or {}
        db.options = type(db.options) == "table" and db.options or {}
        ready = true
        for _, fn in ipairs(ns.onLoad) do fn() end
        for _, fix in ipairs(ns.fixes) do ns.Run(fix) end
    elseif ready then
        for _, fn in ipairs(ns.onTargetLoaded) do fn(name) end
        for _, fix in ipairs(ns.fixes) do
            if fix.target == name then ns.Run(fix) end
        end
    end
end)

-- The demo (Demo.lua) swaps in made-up fixes and snippets: everything that lists them reads through here.
function ns.Fixes() return ns.demo and ns.demo.fixes or ns.fixes end
-- Settings, sending and anything other players see refuse while the demo runs. Returns true if refused.
function ns.DemoRefuses()
    if not ns.demo then return false end
    ns.Print("Not in demo mode: /amend demo off ends the tour.")
    return true
end

-- DEMO markers: a red label on every Addon Mender frame while the demo runs (hidden by the dev-only shots mode).
ns.markers = {}
function ns.Marker(frame)
    local m = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    m:SetPoint("TOPRIGHT", -30, -6)
    m:SetText("|cffff3030DEMO|r")
    m:SetShown(ns.demo ~= nil and not ns.demoShots)
    ns.markers[#ns.markers + 1] = m
end
function ns.UpdateMarkers()
    for _, m in ipairs(ns.markers) do m:SetShown(ns.demo ~= nil and not ns.demoShots) end
end
