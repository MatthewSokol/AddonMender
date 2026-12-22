-- A quick scan of a snippet's code before the import prompt shows it: does it compile, does it call AddFix for the
-- addon it says it fixes, and does it use anything a fix rarely needs (sending, spending, acting, hiding what it
-- calls). It reads the text only: nothing is run. It's a hint, not a guarantee; the prompt says so.
local _, ns = ...

-- Lua patterns (matched on the code with comments and strings blanked) -> what it means.
-- Names a fix rarely needs (matched as whole words, outside comments) -> what calling them does.
local RISKS = {
    { "SendChatMessage", "sends chat as you" },
    { "SendAddonMessage", "sends addon messages" },
    { "BNSendWhisper", "sends Battle.net whispers" },
    { "SendMail", "sends mail" },
    { "PlaceAuctionBid", "bids on auctions" },
    { "PostAuction", "posts auctions" },
    { "StartAuction", "posts auctions" },
    { "CancelAuction", "cancels auctions" },
    { "C_AuctionHouse.PlaceBid", "bids on auctions" },
    { "C_AuctionHouse.PostItem", "posts auctions" },
    { "C_AuctionHouse.PostCommodity", "posts auctions" },
    { "C_AuctionHouse.ConfirmCommoditiesPurchase", "buys from the auction house" },
    { "BuyMerchantItem", "buys from vendors" },
    { "SellCursorItem", "sells items" },
    { "UseContainerItem", "uses items from your bags" },
    { "PickupContainerItem", "picks up items from your bags" },
    { "DeleteCursorItem", "destroys items" },
    { "SplitContainerItem", "moves items" },
    { "AcceptTrade", "accepts trades" },
    { "InitiateTrade", "opens trades" },
    { "SetTradeMoney", "puts gold in trades" },
    { "PickupPlayerMoney", "moves gold" },
    { "GuildDisband", "disbands a guild" },
    { "GuildUninvite", "removes guild members" },
    { "CastSpellByName", "casts spells" },
    { "CastSpellByID", "casts spells" },
    { "RunMacro", "runs macros" },
    { "RunMacroText", "runs macros" },
    { "EditMacro", "changes your macros" },
    { "CreateMacro", "creates macros" },
    { "DeleteMacro", "deletes macros" },
    { "SetBinding", "changes your key bindings" },
    { "SetCVar", "changes game settings" },
    { "Logout", "logs you out" },
    { "Quit", "quits the game" },
    { "AcceptGroup", "accepts invites" },
    { "InviteUnit", "invites players" },
    { "RunScript", "runs code from a string" },
    { "loadstring", "runs code from a string" },
    { "setfenv", "changes what code can see" },
    { "getfenv", "reads hidden code state" },
    { "AddonMenderDB", "changes Addon Mender's saved data" },
}
-- Ways to hide what code calls.
local HIDING = {
    { "_G%s*%[", "looks up globals by a computed name" },
    { "string%.char", "builds text from character codes" },
    { "\\%d", "has escaped characters in its text" },
}

-- Blank comments, so "-- don't SendChatMessage" doesn't count but calls do.
local function Blank(code)
    local out = code:gsub("%-%-%[(=*)%[.-%]%1%]", " ") -- long comments
    out = out:gsub("%-%-[^\n]*", " ")
    return out
end

-- Returns a list of lines: { ok = true|false, text }, and the worst level ("ok", "note", "warn").
function ns.Scan(s)
    local res, worst = {}, "ok"
    local function Add(level, text)
        res[#res + 1] = { level = level, text = text }
        if level == "warn" or (level == "note" and worst == "ok") then worst = level end
    end
    local fn, err = loadstring(s.code or "", "=scan")
    if not fn then Add("warn", "doesn't compile: " .. tostring(err)) end
    local code = Blank(s.code or "")
    if not code:find("AddonMender%.AddFix") then Add("warn", "never calls AddonMender.AddFix, so it isn't a fix") end
    local seen = {}
    for _, r in ipairs(RISKS) do
        local pat = "%f[%w_]" .. r[1]:gsub("%.", "%%.") .. "%f[^%w_]"
        if code:find(pat) and not seen[r[2]] then
            seen[r[2]] = true
            Add("warn", r[2] .. " (" .. r[1] .. ")")
        end
    end
    for _, r in ipairs(HIDING) do
        if code:find(r[1]) then Add("warn", r[2] .. ": it can hide what it calls") end
    end
    local target = s.target or ""
    if target ~= "" and not (s.code or ""):find(target, 1, true) then
        Add("note", "never names " .. target .. ", the addon it says it fixes")
    end
    if #(s.code or "") > 6000 then Add("note", ("long for a fix: %d characters"):format(#s.code)) end
    if #res == 0 then Add("ok", "nothing unusual: no sending, spending, item, trade or macro calls") end
    return res, worst
end

-- One line for the prompt's header.
function ns.ScanLine(s)
    local res, worst = ns.Scan(s)
    local texts = {}
    for _, r in ipairs(res) do texts[#texts + 1] = r.text end
    local color = worst == "warn" and "|cffff4040" or (worst == "note" and "|cffffd100" or "|cff80ff80")
    return color .. "Scan: " .. table.concat(texts, "; ") .. ".|r", worst
end
