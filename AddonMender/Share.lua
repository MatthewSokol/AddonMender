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
function ns.Offer(s, from)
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
function ns.SendSnippet(s, channel, target)
    if ns.DemoRefuses() then return end
    local str = ns.Encode(s)
    local parts = math.ceil(#str / CHUNK)
    nextId = nextId + 1
    local id = nextId % 1000
    for i = 1, parts do
        C_Timer.After((i - 1) * 0.15, function()
            Send(PREFIX, ("%d:%d/%d:%s"):format(id, i, parts, str:sub((i - 1) * CHUNK + 1, i * CHUNK)), channel, target)
        end)
    end
    ns.Print(("sent %s to %s (%d part(s))."):format(s.title or s.id, target or channel:lower(), parts))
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
