-- Slash commands: /addonmender and /amend.
local _, ns = ...
local Print = ns.Print

local function Esc(t) return (tostring(t):gsub("|", "||")) end

function ns.Status()
    local fixes = ns.Fixes()
    if #fixes == 0 and #ns.Snippets() == 0 then
        Print("no fixes yet. Add a snippet in /amend settings, or install a fix pack.")
        return
    end
    Print(("%d fix(es):"):format(#fixes))
    for _, fix in ipairs(fixes) do
        local color = ns.WARN[fix.status] and "|cffff8040" or (fix.status == "applied" and "|cff80ff80" or "|cffaaaaaa")
        print("  " .. color .. Esc(ns.Line(fix)) .. "|r" .. (fix.source == "snippet" and " |cff888888(snippet)|r" or ""))
    end
    for _, s in ipairs(ns.Snippets()) do
        local known = false
        for _, f in ipairs(fixes) do if f.id == s.id then known = true end end
        if not known then
            print(("  |cffaaaaaa%s (%s): %s|r |cff888888(snippet)|r"):format(Esc(s.title), Esc(s.target),
                not s.enabled and "switched off" or (ns.snippetProblem[s.id] and ("|cffff8040" .. Esc(ns.snippetProblem[s.id]) .. "|r")
                or "waiting for " .. Esc(s.target))))
        end
    end
end

-- Self-tests: each fix that ran checks its effect is really there. Saved as lastTest for tools to read.
function ns.SelfTest()
    local pass, fail, skip, results = 0, 0, 0, {}
    Print("self-tests:")
    for _, fix in ipairs(ns.Fixes()) do
        local ok, msg
        if fix.status == "notloaded" or fix.status == "off" or fix.status == "untested" then
            ok, msg = nil, "skipped: " .. (fix.why or "") -- it didn't run, so nothing passed or failed
        elseif ns.WARN[fix.status] then
            ok, msg = false, ns.STATUS_LABEL[fix.status] .. ": " .. (fix.why or "")
        elseif fix.verify then
            local good, res, detail = pcall(fix.verify, fix)
            if good then ok, msg = res and true or false, detail else ok, msg = false, "verify failed: " .. tostring(res) end
        else
            ok, msg = true, ns.STATUS_LABEL[fix.status] or fix.status
        end
        if ok == nil then skip = skip + 1 elseif ok then pass = pass + 1 else fail = fail + 1 end
        results[fix.id] = ok == nil and "skip" or (ok and "pass" or "fail")
        local tag = ok == nil and "|cffaaaaaaSKIP|r" or (ok and "|cff80ff80PASS|r" or "|cffff4040FAIL|r")
        print(("  %s %s: %s"):format(tag, Esc(fix.title), Esc(msg or "")))
    end
    if not ns.demo then AddonMenderDB.lastTest = { build = ns.Version(), results = results } end
    Print(("%d passed, %d failed, %d skipped."):format(pass, fail, skip))
    return fail == 0
end

local function FakeVersion(arg)
    if ns.DemoRefuses() then return end
    local target, v = arg:match("^(%S+)%s*(.-)$")
    local fakes = AddonMenderDB.fakeVersion
    if not target then
        local any = false
        for t, fv in pairs(fakes) do Print(("%s is faked as %s."):format(t, fv)); any = true end
        if not any then Print("no faked versions. Usage: /amend fakever <addon> <version> (or clear)") end
        return
    end
    if v == "" then Print("usage: /amend fakever <addon> <version> || /amend fakever <addon> clear"); return end
    fakes[target] = (v:lower() ~= "clear") and v or nil
    Print(("%s %s. /reload to run the fixes again."):format(target,
        fakes[target] and ("will look like version " .. v) or "shows its real version again"))
end

-- /amend share <snippet id>||all <party||raid||guild||target||whisper name>
local USAGE = "usage: /amend share <snippet id>||all party || raid || guild || target || whisper <name>"
local function Share(arg)
    local id, to, who = arg:match("^(%S+)%s+(%S+)%s*(%S*)")
    local list = {}
    if id == "all" then
        for _, s in ipairs(ns.Snippets()) do list[#list + 1] = s end
    else
        list[1] = id and ns.FindSnippet(id)
    end
    if not to or #list == 0 then Print(USAGE); return end
    to = to:upper()
    if to == "TARGET" then
        for _, c in ipairs(ns.ShareChoices()) do
            if c.channel == "WHISPER" and c.target then to, who = "WHISPER", c.target end
        end
        if to == "TARGET" then Print("target a friendly player first."); return end
    end
    if to == "WHISPER" and who == "" then Print("whisper to whom? /amend share " .. id .. " whisper <name>"); return end
    if to ~= "PARTY" and to ~= "RAID" and to ~= "GUILD" and to ~= "WHISPER" then Print(USAGE); return end
    ns.SendSnippets(list, to, to == "WHISPER" and who or nil)
end

local function Help()
    Print("commands (/addonmender or /amend; /amend alone opens the settings):")
    print("  /amend demo  - a short tour of every feature, with made-up fixes (nothing is saved)")
    print("  /amend whatsnew  - what's new in this version (also /amend welcome)")
    print("  /amend status  - every fix and snippet, and what happened to it (also /amend list)")
    print("  /amend test  - self-tests: each applied fix checks its effect is there")
    print("  /amend new  - write a new snippet; /amend edit <id> - edit one")
    print("  /amend import  - paste a shared snippet string; /amend export <id> - copy one as a string")
    print("  /amend share <id>||all party || raid || guild || target || whisper <name>  - send snippets to players")
    print("  /amend review  - show shared fixes held because you don't have their addon")
    print("  /amend on <id> || off <id>  - switch a snippet on or off")
    print("  /amend receive off || trusted || anyone  - who may send you snippets (trusted: friends, guild, group)")
    print("  /amend try <id>  - a fix says untested version after its addon updated: run it on the new version")
    print("  /amend keep <id>  - it works on the new version: write the version into the fix (after try)")
    print("  /amend fakever <addon> <version> || clear  - testing: pretend an addon has another version (after /reload)")
    print("  /amend log off || basic || verbose  - chat logging; /amend log shows it")
end

SLASH_ADDONMENDER1 = "/addonmender"
SLASH_ADDONMENDER2 = "/amend"
SlashCmdList.ADDONMENDER = function(msg)
    if not AddonMenderDB then return end
    local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    if cmd == "" or cmd == "settings" or cmd == "options" or cmd == "config" then
        if ns.OpenOptions and ns.OpenOptions() then return end
        ns.Status()
    elseif cmd == "help" or cmd == "?" then Help()
    elseif cmd == "status" or cmd == "list" then ns.Status()
    elseif cmd == "test" then ns.SelfTest()
    elseif cmd == "fakever" then FakeVersion(arg)
    elseif cmd == "review" then ns.ShowHeld()
    elseif cmd == "keep" then if ns.KeepSnippet(arg) then ns.RefreshOptions() end
    elseif cmd == "try" then if ns.TrySnippet(arg) then ns.RefreshOptions() end
    elseif cmd == "new" then ns.OpenEditor(nil)
    elseif cmd == "edit" or cmd == "export" or cmd == "on" or cmd == "off" then
        local s = ns.FindSnippet(arg)
        if not s then Print(("no snippet '%s'. /amend status lists them."):format(Esc(arg))); return end
        if cmd == "edit" then ns.OpenEditor(s)
        elseif cmd == "export" then ns.OpenExport(s)
        else
            ns.SetSnippetEnabled(s.id, cmd == "on")
            Print(("%s: switched %s%s."):format(Esc(s.title), cmd, cmd == "off" and " (fully undone after /reload)" or ""))
        end
    elseif cmd == "demo" then ns.Demo(arg)
    elseif cmd == "whatsnew" or cmd == "welcome" then
        local kind, list = ns.PopupKind(cmd == "welcome", "0.0.0")
        ns.ShowPopup(kind or "welcome", list)
    elseif cmd == "import" then ns.OpenImportBox()
    elseif cmd == "share" then Share(arg)
    elseif cmd == "receive" then
        local v = arg:lower()
        if v ~= "" and not ns.DemoRefuses() then
            if v ~= "off" and v ~= "trusted" and v ~= "anyone" then Print("usage: /amend receive off || trusted || anyone"); return end
            AddonMenderDB.receive = v
        end
        Print("receive shared fixes: " .. ns.ReceiveMode() .. ".")
    elseif cmd == "log" then
        if arg ~= "" and ns.DemoRefuses() then return end
        if arg ~= "" and not ns.SetChatLevel(arg:lower()) then Print("usage: /amend log off || basic || verbose"); return end
        Print("chat log: " .. ns.ChatLevel() .. ".")
    else
        Print("Unknown command '" .. Esc(cmd) .. "': /amend help lists them.")
    end
end
