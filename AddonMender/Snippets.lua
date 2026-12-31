-- Snippets: fixes written as Lua text and kept in the saved settings (AddonMenderDB.snippets), one per fix,
-- grouped by the mod they fix. A snippet's code calls AddonMender.AddFix like a fix pack does. It runs only when
-- switched on, once its target has loaded, under pcall: a broken snippet reports an error and nothing else stops.
--
-- A snippet record: { id, target, title, code, enabled, hash, origin = { from, at, hash } | nil, added = time }
--   hash: of the code now; origin.hash: of the code as received (they differ once you edit it).
local _, ns = ...

-- A short fingerprint of the code (FNV-1a, 32 bits, as 8 hex digits): shown in prompts, compared on import.
-- Written with plain arithmetic that stays exact in doubles, so every client computes the same value.
local function Xor8(a, b)
    local r, bitv = 0, 1
    for _ = 1, 8 do
        if (a % 2) ~= (b % 2) then r = r + bitv end
        a, b, bitv = math.floor(a / 2), math.floor(b / 2), bitv * 2
    end
    return r
end
function ns.Hash(s)
    local h = 2166136261
    for i = 1, #s do
        local low = h % 256
        h = h - low + Xor8(low, s:byte(i))
        h = (((h % 256) * 16777216) + h * 403) % 4294967296 -- h * 16777619 mod 2^32, exactly
    end
    return ("%04x%04x"):format(math.floor(h / 65536), h % 65536) -- halves: some Lua VMs have 32-bit integers
end

function ns.Snippets()
    if ns.demo then return ns.demo.snippets end -- the demo's in-memory copies
    AddonMenderDB.snippets = type(AddonMenderDB.snippets) == "table" and AddonMenderDB.snippets or {}
    return AddonMenderDB.snippets
end
function ns.FindSnippet(id)
    for i, s in ipairs(ns.Snippets()) do
        if s.id == id then return s, i end
    end
end
-- Snippets of one mod, by title.
function ns.SnippetsFor(target)
    local list = {}
    for _, s in ipairs(ns.Snippets()) do
        if s.target == target then list[#list + 1] = s end
    end
    table.sort(list, function(a, b) return (a.title or a.id) < (b.title or b.id) end)
    return list
end

local ID = "^[%w%._%-]+$"
function ns.ValidSnippet(s)
    if type(s) ~= "table" then return false, "not a snippet" end
    if type(s.id) ~= "string" or not s.id:match(ID) then return false, "id: letters, digits, . _ - only" end
    if type(s.target) ~= "string" or s.target == "" then return false, "no target addon" end
    if type(s.code) ~= "string" or s.code == "" then return false, "no code" end
    if #s.code > 30000 then return false, "code over 30000 characters" end
    local fn, err = loadstring(s.code, "=snippet " .. s.id)
    if not fn then return false, "doesn't compile: " .. tostring(err) end
    return true
end

-- Saves a snippet (new or replacing the one with its id). enabled: true or false. origin: who sent it, or nil
-- for one written here. Returns the record. Running it waits for the next /reload if the game already ran it.
function ns.SaveSnippet(s, enabled, origin)
    local rec = ns.FindSnippet(s.id)
    if not rec then
        rec = { added = time() }
        table.insert(ns.Snippets(), rec)
    end
    rec.id, rec.target, rec.title, rec.code = s.id, s.target, s.title or s.id, s.code
    rec.hash = ns.Hash(s.code)
    rec.enabled = enabled and true or false
    if origin then rec.origin = { from = origin.from, at = time(), hash = rec.hash } end
    ns.RunSnippet(rec)
    return rec
end
function ns.DeleteSnippet(id)
    local _, i = ns.FindSnippet(id)
    if i then table.remove(ns.Snippets(), i) end
end
function ns.SetSnippetEnabled(id, on)
    local s = ns.FindSnippet(id)
    if not s then return false end
    s.enabled = on and true or false
    ns.RunSnippet(s)
    return true
end
-- Edited here since it was received: replacing it would lose those edits.
function ns.EditedLocally(s) return s.origin and s.origin.hash ~= s.hash end

local ran = {} -- snippet id -> the hash of the code that ran this session
ns.snippetProblem = {} -- snippet id -> why it added no fix this session

-- Runs the snippet's code if it's switched on, its target is loaded, and this code hasn't run this session.
-- Its AddFix call registers the fix (marked source = "snippet"); the fix then runs at once.
function ns.RunSnippet(s)
    if ns.demo then return end -- demo snippets are never run
    local fixOf = function()
        for _, f in ipairs(ns.fixes) do if f.id == s.id then return f end end
    end
    if not s.enabled then
        local f = fixOf()
        if f and not f.ran then f.disabled = true; ns.SetStatus(f, "off", "switched off") end
        return
    end
    if ran[s.id] then
        if ran[s.id] ~= s.hash then ns.Print(s.title .. ": changed; /reload to run the new code.") end
        return
    end
    if not ns.IsLoaded(s.target) then return end
    ran[s.id] = s.hash
    local fn, err = loadstring(s.code, "=snippet " .. s.id)
    local function Problem(msg) ns.snippetProblem[s.id] = msg; ns.Warn(s.title .. ": " .. msg) end
    if not fn then return Problem("doesn't compile: " .. tostring(err)) end
    ns.loadingSnippet = s
    local ok, e = pcall(fn)
    ns.loadingSnippet = nil
    if not ok then return Problem("error while loading: " .. tostring(e)) end
    local f = fixOf()
    if not f then
        Problem("its code didn't call AddonMender.AddFix (with id '" .. s.id .. "' or none)")
    elseif f.target ~= s.target then
        ns.Warn(s.title .. ": its fix targets " .. f.target .. ", the snippet says " .. s.target)
    end
end

local function RunAllFor(target)
    for _, s in ipairs(ns.Snippets()) do
        if target == nil or s.target == target then ns.RunSnippet(s) end
    end
end
table.insert(ns.onLoad, function()
    for _, s in ipairs(ns.Snippets()) do
        if type(s.code) == "string" then s.hash = ns.Hash(s.code) end -- saved by hand or an older build
        s.title = s.title or s.id
    end
    RunAllFor(nil)
end)
table.insert(ns.onTargetLoaded, RunAllFor)

-- Try a snippet that says "untested version" (its target updated, and what it hooks is still there): it runs on the target's current
-- version from the next /reload, saved in the snippet (not in its code, so it isn't shared or part of its hash).
function ns.TrySnippet(id)
    if ns.DemoRefuses() then return end
    local s = ns.FindSnippet(id)
    if not s then return ns.Print("no snippet '" .. tostring(id) .. "'. /amend list shows them.") end
    local fix
    for _, f in ipairs(ns.fixes) do if f.id == id then fix = f end end
    if not (fix and fix.versionMiss) then
        return ns.Print(s.title .. ": only a fix that says untested version, after " .. s.target
            .. " updated, can be tried. /amend status says why it didn't run.")
    end
    local v = ns.TargetVersion(s.target)
    s.triedOn = s.triedOn or {}
    s.triedOn[v] = true
    ns.Print(s.title .. ": will run on " .. s.target .. " " .. v .. ". /reload, then check it works (/amend status, /amend test). "
        .. "Not working? Switch it off and /reload.")
    return true
end

-- Keep it: a tried fix works on the new version, so write that version into its code's versions list. From the
-- next run it's an ordinary applied fix, and copies you share carry the version too.
function ns.KeepSnippet(id)
    if ns.DemoRefuses() then return end
    local s = ns.FindSnippet(id)
    local fix
    for _, f in ipairs(ns.fixes) do if f.id == id then fix = f end end
    if not (s and fix and fix.trial) then
        return ns.Print((s and s.title or tostring(id)) .. ": only a fix you're trying (Try it) can be kept.")
    end
    local v = fix.trial
    local code, n = s.code:gsub("(versions%s*=%s*{)", '%1 "' .. v .. '",', 1)
    if n ~= 1 or not loadstring(code) then
        return ns.Print(s.title .. ": couldn't find its versions list; add \"" .. v .. "\" to it in Edit.")
    end
    s.code, s.hash = code, ns.Hash(code)
    ran[s.id] = s.hash -- the running copy is this one, just with the version written in
    s.triedOn[v] = nil
    if next(s.triedOn) == nil then s.triedOn = nil end
    table.insert(fix.versions, 1, v)
    fix.trial = nil
    fix.why = (fix.why or ""):gsub("^trying it on [^:]*%(/amend try%):? ?", "")
    ns.Print(s.title .. ": kept. " .. v .. " is now in its versions.")
    return true
end
