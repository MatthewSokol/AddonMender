-- Minimal WoW Forever (16001) API stubs: enough to load Addon Mender, fire login and addon events, receive
-- addon messages and run slash commands. Scripts set up META / LOADED, then call LOGIN().

KNOWN_EVENTS = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_LOGOUT = true, CHAT_MSG_ADDON = true, PLAYER_REGEN_ENABLED = true }

CHAT = {}
local realPrint = print
print = function(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
  CHAT[#CHAT + 1] = table.concat(parts, " ")
  realPrint(...)
end

local frames = {}
local function stub(name)
  return setmetatable({ __name = name }, { __index = function(t, k)
    return function(self, ...)
      local a = { ... }
      if k == "CreateTexture" or k == "CreateFontString" then return stub(name .. "." .. k) end
      if k == "SetText" then rawset(t, "__text", a[1]); return end
      if k == "GetText" then return rawget(t, "__text") end
      if k == "GetWidth" or k == "GetHeight" then return 400 end
      if k == "Show" then rawset(t, "__shown", true); return end
      if k == "Hide" then
        local was = rawget(t, "__shown"); rawset(t, "__shown", false)
        local h = rawget(t, "__s_OnHide"); if was and h then h(t) end
        return
      end
      if k == "SetShown" then
        if a[1] then self:Show() else self:Hide() end
        return
      end
      if k == "IsShown" then return rawget(t, "__shown") or false end
      if k == "SetScript" then rawset(t, "__s_" .. a[1], a[2]); return end
      if k == "RegisterEvent" then
        if not KNOWN_EVENTS[a[1]] then error("Frame:RegisterEvent(): Attempt to register unknown event \"" .. tostring(a[1]) .. "\"", 2) end
        local ev = rawget(t, "__ev") or {}; ev[a[1]] = true; rawset(t, "__ev", ev); return
      end
      if k == "UnregisterEvent" then local ev = rawget(t, "__ev"); if ev then ev[a[1]] = nil end return end
      return nil
    end
  end })
end
function CreateFrame(kind, name)
  local f = stub(name or kind)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
function hooksecurefunc(t, name, fn)
  local orig = t[name]
  rawset(t, name, function(...)
    local r = { orig(...) }
    fn(...)
    return table.unpack(r)
  end)
end
function FIRE(event, ...)
  for _, f in ipairs(frames) do
    local ev, fn = rawget(f, "__ev"), rawget(f, "__s_OnEvent")
    if ev and ev[event] and fn then
      local ok, err = xpcall(fn, debug.traceback, f, event, ...)
      if not ok then print("ERROR in " .. event .. ": " .. err) end
    end
  end
end
function EXPECT(label, cond, detail)
  print((cond and "ok    " or "FAIL  ") .. label .. ((not cond and detail) and (": " .. tostring(detail)) or ""))
end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
function RUN_TIMERS()
  while #timers > 0 do
    local ok, err = xpcall(table.remove(timers, 1), debug.traceback)
    if not ok then print("ERROR in timer: " .. err) end
  end
end
UIParent = CreateFrame("Frame", "UIParent")
GameTooltip = CreateFrame("GameTooltip", "GameTooltip")
SlashCmdList = {}
UIDropDownMenu_SetWidth, UIDropDownMenu_Initialize, UIDropDownMenu_SetText = function() end, function() end, function() end
UIDropDownMenu_CreateInfo, UIDropDownMenu_AddButton = function() return {} end, function() end

UISpecialFrames, StaticPopupDialogs = {}, {}
IN_COMBAT = false
InCombatLockdown = function() return IN_COMBAT end
tinsert = table.insert
loadstring = function(src, name) return load(src, name) end
NOW = 1000000
time = function() return NOW end
ME = "Tester"
UnitName = function(u) if u == "target" then return TARGET end return ME end
TARGET, IN_GROUP, IN_RAID, IN_GUILD = nil, false, false, false
UnitIsPlayer = function(u) return u == "target" and TARGET ~= nil end
UnitIsUnit = function(a, b) return a == b end
UnitIsFriend = function() return true end
IsInGroup = function() return IN_GROUP end
IsInRaid = function() return IN_RAID end
IsInGuild = function() return IN_GUILD end
strtrim = strtrim or function(x) return (x:gsub("^%s+", ""):gsub("%s+$", "")) end
ToggleDropDownMenu = function(_, _, menu) MENU_OPENED = menu end
FRIENDS = {}
C_FriendList = { IsFriend = function(n) return FRIENDS[n] or false end }
SENT = {}
C_ChatInfo = {
  RegisterAddonMessagePrefix = function(p) PREFIXES = PREFIXES or {}; PREFIXES[p] = true end,
  SendAddonMessage = function(prefix, text, channel, target) SENT[#SENT + 1] = { prefix, text, channel, target } end,
}
StaticPopup_Show = function(which, a, b, data) POPUP = { which = which, data = data } end

META = { AddonMender = { Version = "v1.0.0-1-gabc1234" } }
LOADED = { AddonMender = true }
INSTALLED = {}
C_AddOns = {
  GetAddOnMetadata = function(addon, key) return META[addon] and META[addon][key] end,
  IsAddOnLoaded = function(addon) return LOADED[addon] or false end,
  GetAddOnInfo = function(addon)
    if LOADED[addon] or INSTALLED[addon] then return addon, addon, "", true, nil end
    return nil, nil, nil, false, "MISSING"
  end,
}

function LOAD_ADDON()
  local ns = {}
  for _, f in ipairs(ADDON_FILES) do
    local chunk, err = load(f.src, "@" .. f.name)
    if not chunk then print("COMPILE ERROR " .. err)
    else
      local ok, e = xpcall(chunk, debug.traceback, ADDON_NAME, ns)
      if not ok then print("LOAD ERROR " .. f.name .. ": " .. e) end
    end
  end
  return ns
end

-- LOGIN(): Addon Mender loads, then the login events. Addons in LATE load after it (as without OptionalDeps).
LATE = {}
function LOGIN()
  local ns = LOAD_ADDON()
  FIRE("ADDON_LOADED", ADDON_NAME)
  for _, a in ipairs(LATE) do LOADED[a] = true; FIRE("ADDON_LOADED", a) end
  FIRE("PLAYER_LOGIN")
  FIRE("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS()
  return ns
end

function SAY(msg)
  local before = #CHAT
  local ok, err = xpcall(SlashCmdList.ADDONMENDER, debug.traceback, msg)
  if not ok then print("ERROR /amend " .. msg .. ": " .. err) end
  local said = {}
  for i = before + 1, #CHAT do said[#said + 1] = CHAT[i] end
  return said
end
function SAID(lines, pattern)
  for _, l in ipairs(lines) do if l:find(pattern, 1, true) then return true end end
  return false
end
function FIX(ns, id)
  for _, f in ipairs(ns.fixes) do if f.id == id then return f end end
end

-- A fake target addon "Target" with a function to hook.
function FAKE_TARGET(version)
  META.Target = { Version = version or "1.2.3" }
  LOADED.Target = true
  Target = { calls = 0, Do = function(self) self.calls = self.calls + 1 end }
end
-- A snippet's code: hooks Target.Do so every call also counts in Target.hooked.
SNIPPET_CODE = [[
AddonMender.AddFix({
    versions = { "1.2.*" },
    fits = function() return type(Target) == "table" and type(Target.Do) == "function" end,
    apply = function()
        Target.hooked = 0
        hooksecurefunc(Target, "Do", function(self) self.hooked = self.hooked + 1 end)
        return "applied"
    end,
    verify = function() return Target.hooked ~= nil, "hook in place" end,
})
]]
function SNIP(id, enabled, code)
  return { id = id or "target-do", target = "Target", title = "Count Do", code = code or SNIPPET_CODE, enabled = enabled }
end
