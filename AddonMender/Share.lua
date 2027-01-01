-- Sharing snippets: an export string to copy anywhere (Discord, a forum), and sending to another player of Addon
-- Mender over addon messages. Either way the receiver gets the import prompt (Prompt.lua) and nothing runs until
-- they choose. Who may send you snippets is the "Receive shared fixes" setting: off, trusted (friends, guild,
-- group) or anyone.
local _, ns = ...

local PREFIX = "AMEND"
local HEAD = "AMEND1:"

-- Base64, so the string survives edit boxes ("|" is an escape there) and addon messages.
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function Enc64(s)
    local out = {}
    for i = 1, #s, 3 do
        local a, b, c = s:byte(i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local q = { math.floor(n / 262144) % 64, math.floor(n / 4096) % 64, math.floor(n / 64) % 64, n % 64 }
        out[#out + 1] = B64:sub(q[1] + 1, q[1] + 1) .. B64:sub(q[2] + 1, q[2] + 1)
            .. (b and B64:sub(q[3] + 1, q[3] + 1) or "=") .. (c and B64:sub(q[4] + 1, q[4] + 1) or "=")
    end
    return table.concat(out)
end
local DEC = {}
for i = 1, 64 do DEC[B64:sub(i, i)] = i - 1 end
local function Dec64(s)
    s = s:gsub("[^%w%+/=]", "")
    if #s % 4 ~= 0 then return nil end
    local out = {}
    for i = 1, #s, 4 do
        local c = { s:byte(i, i + 3) }
        local v = {}
        for k = 1, 4 do
            local ch = string.char(c[k])
            if ch == "=" then v[k] = nil elseif DEC[ch] then v[k] = DEC[ch] else return nil end
        end
        if not (v[1] and v[2]) then return nil end
        local n = v[1] * 262144 + v[2] * 4096 + (v[3] or 0) * 64 + (v[4] or 0)
        out[#out + 1] = string.char(math.floor(n / 65536) % 256)
        if v[3] then out[#out + 1] = string.char(math.floor(n / 256) % 256) end
        if v[4] then out[#out + 1] = string.char(n % 256) end
    end
    return table.concat(out)
end

-- Fields as length-prefixed strings: "<len>:<text>" for id, target, title, code; then the code's hash.
local FIELDS = { "id", "target", "title", "code" }
function ns.Encode(s)
    local parts = {}
    for _, f in ipairs(FIELDS) do
        local v = tostring(s[f] or "")
        parts[#parts + 1] = #v .. ":" .. v
    end
    parts[#parts + 1] = ns.Hash(s.code)
    return HEAD .. Enc64(table.concat(parts))
end
function ns.Decode(str)
    str = (str or ""):match("^%s*(.-)%s*$")
    if str:sub(1, #HEAD) ~= HEAD then return nil, "not an Addon Mender string (it starts with " .. HEAD .. ")" end
    local raw = Dec64(str:sub(#HEAD + 1))
    if not raw then return nil, "the string is damaged (copy it again, all of it)" end
    local s, pos = {}, 1
    for _, f in ipairs(FIELDS) do
        local len = raw:match("^(%d+):", pos)
        if not len then return nil, "the string is damaged" end
        pos = pos + #len + 1
        s[f] = raw:sub(pos, pos + tonumber(len) - 1)
        pos = pos + tonumber(len)
    end
    if raw:sub(pos) ~= ns.Hash(s.code) then return nil, "the string is damaged (its fingerprint doesn't match)" end
    local ok, why = ns.ValidSnippet(s)
    if not ok then return nil, why end
    return s
end

-- What importing s would do: "new", "same" (identical code already here) or "replace" (same id, other code).
function ns.ImportKind(s)
    local mine = ns.FindSnippet(s.id)
    if not mine then return "new" end
    return mine.hash == ns.Hash(s.code) and "same" or "replace", mine
end

-- A snippet arrives (pasted string or a message). from: the sender's name, or nil for a paste.
-- Is an addon installed (loaded or not)?
local GetInfo = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
function ns.IsInstalled(name)
    if ns.IsLoaded(name) then return true end
    if not GetInfo then return true end
    local ok, n, _, _, _, reason = pcall(GetInfo, name)
    return ok and n ~= nil and reason ~= "MISSING"
end
-- Fixes received for addons you don't have are held (this session only) unless the setting says show them.
ns.held = {}
function ns.OtherAddonsMode() return AddonMenderDB.otherAddons == "show" and "show" or "hide" end
local heldNote
function ns.ShowHeld()
    local list = ns.held
    ns.held = {}
    for _, h in ipairs(list) do ns.Offer(h.s, h.from, true) end
    if #list == 0 then ns.Print("no held fixes: none came in for addons you don't have.") end
end

function ns.Offer(s, from, review)
    if from and not review and ns.OtherAddonsMode() == "hide" and not ns.IsInstalled(s.target) then
        table.insert(ns.held, { s = s, from = from })
        if not heldNote then -- one line per burst, not one per fix
            heldNote = true
            C_Timer.After(2, function()
                heldNote = nil
                ns.Print(("%d shared fix(es) held: for addons you don't have. /amend review shows them."):format(#ns.held))
            end)
        end
        return
    end
    local kind = ns.ImportKind(s)
    if kind == "same" then
        ns.Print(("%s: you already have this snippet, unchanged."):format(s.title or s.id))
        return
    end
    if ns.ShowImport then ns.ShowImport(s, from) end
end
function ns.ImportString(str)
    local s, why = ns.Decode(str)
    if not s then ns.Print("can't import: " .. why); return false end
    ns.Offer(s, nil)
    return true
end

-- Addon messages: "<msgid>:<part>/<parts>:<chunk>" of the export string, 200 characters a part, paced.
local CHUNK = 200
local Send = C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
local nextId = 0
-- One outbox, one part every 0.15 s, so Share all doesn't flood the channel (or get you throttled).
local outbox, sending = {}, false
local function Pump()
    local m = table.remove(outbox, 1)
    if not m then sending = false; return end
    Send(PREFIX, m[1], m[2], m[3])
    C_Timer.After(0.15, Pump)
end
function ns.SendSnippets(list, channel, target)
    if ns.DemoRefuses() or #list == 0 then return end
    local total = 0
    for _, s in ipairs(list) do
        local str = ns.Encode(s)
        local parts = math.ceil(#str / CHUNK)
        nextId = nextId + 1
        local id = nextId % 1000
        for i = 1, parts do
            outbox[#outbox + 1] = { ("%d:%d/%d:%s"):format(id, i, parts, str:sub((i - 1) * CHUNK + 1, i * CHUNK)), channel, target }
        end
        total = total + parts
    end
    local what = #list == 1 and (list[1].title or list[1].id) or ("%d fixes"):format(#list)
    ns.Print(("sent %s to %s (%d part(s))."):format(what, target or channel:lower(), total))
    if not sending then sending = true; Pump() end
end
function ns.SendSnippet(s, channel, target) return ns.SendSnippets({ s }, channel, target) end

-- Where a share can go right now: the share menu and its tests. Each: { text, disabled, channel, target }.
function ns.ShareChoices()
    if ns.demo then -- every way at once, and never a real name
        return { { text = "Party" }, { text = "Raid" }, { text = "Guild" }, { text = "Target (a friendly player)" },
            { text = "Whisper..." } }
    end
    local inGroup = IsInGroup and IsInGroup() or (GetNumPartyMembers and GetNumPartyMembers() > 0)
    local inRaid = IsInRaid and IsInRaid() or (GetNumRaidMembers and GetNumRaidMembers() > 0)
    local inGuild = IsInGuild and IsInGuild()
    local t = {
        { text = "Party", disabled = not inGroup, channel = "PARTY" },
        { text = "Raid", disabled = not inRaid, channel = "RAID" },
        { text = "Guild", disabled = not inGuild, channel = "GUILD" },
    }
    local name, realm = UnitName("target")
    local player = name and UnitIsPlayer and UnitIsPlayer("target") and not UnitIsUnit("target", "player")
        and (not UnitIsFriend or UnitIsFriend("player", "target"))
    local full = name and (realm and realm ~= "" and (name .. "-" .. realm) or name)
    t[#t + 1] = { text = player and ("Target: " .. full) or "Target (a friendly player)", disabled = not player,
        channel = "WHISPER", target = player and full or nil }
    t[#t + 1] = { text = "Whisper...", channel = "WHISPER" } -- asks for a name
    return t
end

StaticPopupDialogs.ADDONMENDER_WHISPER = {
    text = "Send %s to which player?", hasEditBox = true,
    button1 = "Send", button2 = CANCEL or "Cancel",
    OnAccept = function(self, list)
        local box = self.editBox or self.EditBox
        local who = box and strtrim(box:GetText() or "") or ""
        if who ~= "" then ns.SendSnippets(list, "WHISPER", who) end
    end,
    EditBoxOnEnterPressed = function(box)
        local p = box:GetParent()
        StaticPopupDialogs.ADDONMENDER_WHISPER.OnAccept(p, p.data)
        p:Hide()
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

-- The Share button's menu: list is the snippets to send, label names them in the menu's title.
local menu
function ns.ShareMenu(anchor, list, label)
    if #list == 0 then ns.Print("no snippets to share."); return end
    local demo = ns.demo ~= nil -- the menu opens in the demo, but its made-up fixes are never sent, not even after it
    menu = menu or CreateFrame("Frame", "AddonMenderShareMenu", UIParent, "UIDropDownMenuTemplate")
    UIDropDownMenu_Initialize(menu, function(_, level)
        local info = UIDropDownMenu_CreateInfo()
        info.text, info.isTitle, info.notCheckable = "Share " .. label, true, true
        UIDropDownMenu_AddButton(info, level)
        for _, c in ipairs(ns.ShareChoices()) do
            info = UIDropDownMenu_CreateInfo()
            info.text, info.disabled, info.notCheckable = c.text, c.disabled, true
            info.func = function()
                if demo then
                    ns.Print("Not in demo mode: nothing is sent.")
                elseif c.channel == "WHISPER" and not c.target then
                    StaticPopup_Show("ADDONMENDER_WHISPER", label, nil, list)
                else
                    ns.SendSnippets(list, c.channel, c.target)
                end
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end, "MENU")
    ToggleDropDownMenu(1, nil, menu, anchor, 0, 0)
end

-- Receiving: allowed by the setting? Group and guild channels are trusted; a whisper is trusted from a friend.
function ns.ReceiveMode()
    local v = AddonMenderDB.receive
    return (v == "off" or v == "trusted" or v == "anyone") and v or "trusted"
end
local function Trusted(channel, sender)
    if channel == "PARTY" or channel == "RAID" or channel == "GUILD" or channel == "INSTANCE_CHAT" then return true end
    local short = sender and sender:match("^([^%-]+)") or sender
    local FL = rawget(_G, "C_FriendList")
    if FL and FL.IsFriend then
        local ok, yes = pcall(FL.IsFriend, short)
        if ok and yes then return true end
    end
    return false
end
local pending = {} -- sender .. msgid -> { parts = n, got = { [i] = chunk }, count }
function ns.OnAddonMessage(prefix, text, channel, sender)
    if prefix ~= PREFIX or ns.demo then return end
    local me = UnitName("player")
    if sender == me or (sender and sender:match("^([^%-]+)") == me) then return end -- our own, echoed back
    local mode = ns.ReceiveMode()
    if mode == "off" or (mode == "trusted" and not Trusted(channel, sender)) then return end
    local id, i, n, chunk = text:match("^(%d+):(%d+)/(%d+):(.*)$")
    i, n = tonumber(i), tonumber(n)
    if not (id and i and n and n >= 1 and n <= 200 and i >= 1 and i <= n) then return end
    local key = tostring(sender) .. "#" .. id
    local p = pending[key] or { parts = n, got = {}, count = 0 }
    pending[key] = p
    if not p.got[i] then p.got[i], p.count = chunk, p.count + 1 end
    if p.count < p.parts then return end
    pending[key] = nil
    local s, why = ns.Decode(table.concat(p.got))
    if not s then ns.Print(("a snippet from %s couldn't be read: %s"):format(tostring(sender), why)); return end
    ns.Offer(s, sender)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:SetScript("OnEvent", function(_, _, ...) ns.OnAddonMessage(...) end)
table.insert(ns.onLoad, function()
    local reg = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
    if reg then reg(PREFIX) end
end)
